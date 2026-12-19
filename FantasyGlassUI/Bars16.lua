local _, ns = ...

------------------------------------------------------------------------------------------
-- (16.0, batch D) Action bars, a little more of the design:
--   * barCdStyle16    the cooldown numbers outlined, at a size of your choice (barCdSize16), and none on a
--                     cooldown shorter than barCdMin16 seconds (the game's own countdown, only restyled)
--   * barIdleFade16   out of a fight, bars that are always shown dim to barIdleAlpha16 percent; they come back
--                     the moment you point at one, start a fight or pick something up (alpha only: combat safe)
--   * /fgui barpages  what each page and each stance or form page of your bars holds (read only)
-- Nothing here presses, moves or binds anything; sizes and places are left to the bars themselves.
------------------------------------------------------------------------------------------

-- Cooldown numbers ------------------------------------------------------------------------------
function ns.CooldownSize16(v)
    v = tonumber(v)
    if not v or v ~= v then return 15 end
    return math.max(10, math.min(24, math.floor(v + 0.5)))
end
-- The shortest cooldown that still shows its numbers, in milliseconds (0: every one).
function ns.CooldownMinMs16(v)
    v = tonumber(v)
    if not v or v ~= v or v <= 0 then return 0 end
    return math.floor(math.min(30, v) * 1000 + 0.5)
end
local function CooldownOn() return type(ns.db) == "table" and ns.db.barCdStyle16 == true end
local cdPending
function ns:ApplyCooldownStyle16()
    if type(ns.db) ~= "table" then return 0 end
    local on = CooldownOn()
    local font = _G.FantasyGlassUICooldownFont                  -- (made by ActionBars.lua for every button's countdown)
    if type(font) == "table" and font.SetFont then
        rawset(font, "suiHalo", on or nil)                     -- (ns:Font outlines a font marked so)
        pcall(ns.Font, ns, font, on and ns.CooldownSize16(ns.db.barCdSize16) or 15, true)
    end
    if InCombatLockdown() then                                 -- (the buttons' own cooldowns: after the fight)
        if not cdPending then
            cdPending = CreateFrame("Frame")
            cdPending:RegisterEvent("PLAYER_REGEN_ENABLED")
            cdPending:SetScript("OnEvent", function(self) self:UnregisterAllEvents(); cdPending = nil; pcall(ns.ApplyCooldownStyle16, ns) end)
        end
        return 0
    end
    local ms, n = on and ns.CooldownMinMs16(ns.db.barCdMin16) or 0, 0
    for _, rec in pairs(ns.buttonLooks or {}) do
        local cd = type(rec) == "table" and rec.cd
        if type(cd) == "table" and type(cd.SetMinimumCountdownDuration) == "function" then
            if rawget(cd, "sui16Min") ~= ms then
                if pcall(cd.SetMinimumCountdownDuration, cd, ms) then rawset(cd, "sui16Min", ms); n = n + 1 end
            end
        end
    end
    return n
end
ns:NewModule("barCdStyle16", function()
    ns:After(1, function() pcall(ns.ApplyCooldownStyle16, ns) end)
    ns:OnTheme(function() pcall(ns.ApplyCooldownStyle16, ns) end)
    ns:Every(15, "Cooldown numbers", function() pcall(ns.ApplyCooldownStyle16, ns) end)   -- (buttons made later: the add-on's own bars)
end, { "actionBars" })

-- Bars dim out of a fight ----------------------------------------------------------------------
function ns.BarIdleAlpha16(v)
    v = tonumber(v)
    if not v or v ~= v then return 0.4 end
    return math.max(0.05, math.min(1, v / 100))
end
-- How much of a bar's own strength it keeps now: 1, or the idle strength while nothing calls for it.
-- `over` and `combat` can be handed in (the tests); otherwise they are asked of the game.
function ns.BarIdleFactor16(info, over, combat)
    if type(ns.db) ~= "table" or ns.db.barIdleFade16 ~= true then return 1 end
    if ns.moving or ns.keybinding or ns.previewing then return 1 end
    if combat == nil then combat = InCombatLockdown() and true or false end
    if combat then return 1 end
    if GetCursorInfo then
        local ok, what = pcall(GetCursorInfo)
        if ok and what and not ns:IsSecret(what) then return 1 end           -- (dragging a spell or item to a bar)
    end
    if over == nil and type(info) == "table" then
        over = false
        for _, f in ipairs({ info.holder, info.bar }) do
            if type(f) == "table" and f.IsMouseOver then
                local ok, yes = pcall(f.IsMouseOver, f)
                if ok and ns.Yes(yes) then over = true end
            end
        end
    end
    if over then return 1 end
    return ns.BarIdleAlpha16(ns.db.barIdleAlpha16)
end

-- What each page holds -------------------------------------------------------------------------
local function ActionTexture(slot)
    local get = (C_ActionBar and C_ActionBar.GetActionTexture) or _G.GetActionTexture
    if type(get) ~= "function" then return nil end
    local ok, tex = pcall(get, slot)
    if not ok or ns:IsSecret(tex) then return nil end
    if type(tex) == "number" or type(tex) == "string" then return tex end
    return nil
end
local function SpellName(id)
    local get = (C_Spell and C_Spell.GetSpellName) or nil
    local ok, name
    if type(get) == "function" then ok, name = pcall(get, id)
    elseif type(_G.GetSpellInfo) == "function" then ok, name = pcall(_G.GetSpellInfo, id) end
    if ok and type(name) == "string" and not ns:IsSecret(name) and name ~= "" then return name end
    return nil
end
-- The pages the game swaps the main bar to, by class: [bonus bar] = the spell that brings it.
ns.BAR_FORM_PAGES16 = {
    WARRIOR = { 2457, 71, 2458 },                -- Battle, Defensive, Berserker Stance
    DRUID   = { 768, 5215, 5487, 24858 },        -- Cat Form, Prowl, Bear Form, Moonkin Form
    ROGUE   = { 1784 },                          -- Stealth
    PRIEST  = { 15473 },                         -- Shadowform
}
-- One page of twelve: its icons and how many slots hold something. `tex` can be handed in (the tests).
function ns.BarPageLine16(first, tex)
    tex = tex or ActionTexture
    local icons, used = {}, 0
    for slot = first, first + 11 do
        local t = tex(slot)
        if t then used = used + 1; icons[#icons + 1] = "|T" .. tostring(t) .. ":16:16:0:0:64:64:5:59:5:59|t"
        else icons[#icons + 1] = "|TInterface\\Buttons\\UI-EmptySlot-Disabled:16:16|t" end
    end
    return table.concat(icons, " "), used
end
function ns.BarPageLines16(class, current, bonus, tex)
    local lines = {}
    local accent = ns.AccentHex and ns:AccentHex() or "|cffffd166"
    for page = 1, 6 do
        local icons, used = ns.BarPageLine16((page - 1) * 12 + 1, tex)
        local name = format(ns:Tr("Page %d"), page)
        if page == current and (bonus or 0) == 0 then name = accent .. name .. "|r  " .. ns:Tr("(now)") end
        lines[#lines + 1] = { left = name, right = format(ns:Tr("%d of 12 slots used"), used) }
        lines[#lines + 1] = { left = icons, tone = (used == 0) and "dim" or nil }
    end
    local forms = ns.BAR_FORM_PAGES16[class or ""]
    if forms then
        lines[#lines + 1] = { left = accent .. ns:Tr("Stance and form pages") .. "|r" }
        for i, spell in ipairs(forms) do
            local icons, used = ns.BarPageLine16(72 + (i - 1) * 12 + 1, tex)
            local name = SpellName(spell) or format(ns:Tr("Form page %d"), i)
            if bonus == i then name = accent .. name .. "|r  " .. ns:Tr("(now)") end
            lines[#lines + 1] = { left = name, right = format(ns:Tr("%d of 12 slots used"), used) }
            lines[#lines + 1] = { left = icons, tone = (used == 0) and "dim" or nil }
        end
    end
    return lines
end
function ns:ShowBarPages16()
    local _, class = UnitClass("player")
    if ns:IsSecret(class) then class = nil end
    local current, bonus = 1, 0
    if C_ActionBar and type(C_ActionBar.GetActionBarPage) == "function" then
        local ok, p = pcall(C_ActionBar.GetActionBarPage)
        if ok and type(p) == "number" and not ns:IsSecret(p) then current = p end
    end
    if C_ActionBar and type(C_ActionBar.GetBonusBarOffset) == "function" then
        local ok, b = pcall(C_ActionBar.GetBonusBarOffset)
        if ok and type(b) == "number" and not ns:IsSecret(b) then bonus = b end
    end
    return ns:ShowList("barPages16", "Bar pages", ns.BarPageLines16(class, current, bonus),
        "What each page of your main bar holds. Shift and the paging keys swap pages; stances and forms swap them by themselves.", 520, 460)
end
if ns.api and ns.api.RegisterCommand then
    pcall(ns.api.RegisterCommand, "barpages", function() ns:ShowBarPages16() end, "what each page and each stance or form page of your action bars holds")
end
