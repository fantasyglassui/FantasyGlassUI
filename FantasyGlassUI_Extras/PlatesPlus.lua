local ns = _G.FantasyGlassUI
if type(ns) ~= "table" then return end
------------------------------------------------------------------------------------------
-- (17.0 in Fantasy Glass UI: nameplate extras) Four switches for 16.x's nameplates (Nameplates.lua), each off as it
-- comes, the same while following the 17.0 design (Plates17.lua dresses the same bars):
--   plateThreat16: hostile plates in threat colours for the role you play now, read from your spec and group role the
--     way 17.0's role profiles read it (Configuration/RoleProfiles.lua), else 16.x's own role. A tank: holding it good,
--     slipping (threat status 2, or a party member close to pulling it) warn, lost (status 0-1 while it fights) bad.
--     Anyone else: pulling it (1-2) warn, on you (3) bad. The designer's threat colours stay as they were without it.
--   plateCastTarget16: under an enemy's cast, who it is aimed at, in their class colour; "You" for you.
--   plateImportant16: a glow in the warning colour round a cast to interrupt: it can be interrupted (read plainly) and
--     is on the short list below, on 17.0's watched spells, or comes from an elite, a rare elite or a boss.
--   plateInterrupt16: your own interrupt's icon on an interruptible cast, bright when ready, grey while it cools. With
--     the 17.0 build loaded its readiness (Gameplay/Encounter.lua E.myInterrupt, E.interruptReady) is used, and its
--     interruptMark switch turns this on too; without it, the 16.x copy of the same table and logic below.
-- Information only: nothing is cast, pressed or targeted. Only our own regions on 16.x's own cast bar change, made once
-- per bar and reused as the game recycles plates. A secret answer is never compared: a name goes straight to SetText,
-- anything else unreadable is skipped.
------------------------------------------------------------------------------------------
local type, pcall, pairs, ipairs, rawget, setmetatable, next = type, pcall, pairs, ipairs, rawget, setmetatable, next

local function Secret(v) return ns.IsSecret and ns:IsSecret(v) or false end
local function On(k) return type(ns.db) == "table" and ns.db[k] == true end
local function Plain(v) return not Secret(v) and type(v) == "number" end
local function Call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c = pcall(fn, ...)
    if ok then return a, b, c end
end
local function F17() return ns.Remastered17 and ns.Remastered17() or nil end
local function Current17()
    local F = F17()
    return type(F) == "table" and type(F.current) == "table" and F.current or nil
end
local function Now() return (GetTime and GetTime()) or 0 end

-- Casts worth stopping: heals, crowd control and big damage that monsters cast. Data only; spell IDs.
ns.PLATE_IMPORTANT16 = {
    [2054] = true, [2055] = true, [2060] = true, [2061] = true,      -- Heal, Greater Heal, Flash Heal
    [331] = true, [332] = true, [8004] = true, [1064] = true,        -- Healing Wave, Lesser Healing Wave, Chain Heal
    [5185] = true, [8936] = true, [635] = true, [19750] = true,      -- Healing Touch, Regrowth, Holy Light, Flash of Light
    [118] = true, [5782] = true, [605] = true, [51514] = true,       -- Polymorph, Fear, Mind Control, Hex
    [6358] = true, [421] = true,                                     -- Seduction, Chain Lightning
}
-- The 16.x copy of 17.0's interrupt table (Encounter.lua E.interrupts), used when the 17.0 build is not loaded.
ns.PLATE_KICKS16 = {
    ROGUE = { 1766, 1767, 1768, 1769 }, MAGE = { 2139 }, WARRIOR = { 6552, 6554, 72, 1671, 1672 },
    SHAMAN = { 57994, 8042, 8044, 8045, 8046, 10412, 10413, 10414 }, PALADIN = { 96231 }, DEATHKNIGHT = { 47528 },
    DRUID = { 106839, 78675, 16979 }, HUNTER = { 147362, 187707 }, MONK = { 116705 }, PRIEST = { 15487 },
    DEMONHUNTER = { 183752 }, EVOKER = { 351338 }, WARLOCK = { 119910, 132409, 19647, 19244 },
}

function ns.PlateThreatOn16() return On("plateThreat16") end
function ns.PlateInterruptOn16()
    if On("plateInterrupt16") then return true end
    local v = Current17()
    return v ~= nil and v.interruptMark == true
end

------------------------------------------------------------------------------------------
-- The role you play now: 17.0's reading (spec, then group role) when it is loaded, else the same reading here, else
-- 16.x's own saved role. Looked at again at most once a second, and at once when roles or specs change.
------------------------------------------------------------------------------------------
local ROLE16 = { TANK = "TANK", HEALER = "HEALER", DAMAGER = "DAMAGER", DAMAGE = "DAMAGER" }
local roleAt, roleNow
local function Plainly(r) if type(r) == "string" and not Secret(r) and ROLE16[r] then return ROLE16[r] end end
local function ReadRole()
    local F = F17()
    local A = type(F) == "table" and type(F.roleProfiles) == "table" and F.roleProfiles
    if A and type(A.role) == "function" then
        local okS, i = pcall(function() return type(A.spec) == "function" and A.spec() or nil end)
        local r = Plainly(Call(A.role, okS and i or nil))
        if r then return r end
    end
    local spec = rawget(_G, "C_SpecializationInfo")
    local get = type(spec) == "table" and spec.GetSpecialization
    local i = Call(get)
    if Plain(i) and i >= 1 then
        local r = Plainly(Call(rawget(_G, "GetSpecializationRole"), i))
        if r then return r end
    end
    local r = Plainly(Call(UnitGroupRolesAssigned, "player"))
    if r then return r end
    return Plainly(type(ns.db) == "table" and ns.db.role or nil)
end
function ns.PlateRole16()
    local now = Now()
    if roleAt and now - roleAt < 1 then return roleNow end
    roleAt, roleNow = now, ReadRole()
    return roleNow
end
function ns.PlateRoleReset16() roleAt = nil end

-- The threat level for a status: "good", "warn", "bad" or nil (no colour).
function ns.PlateThreatLevel16(status, tank, close)
    if not Plain(status) then return nil end
    if tank then
        if status >= 3 then return close and "warn" or "good" end
        if status == 2 then return "warn" end
        return "bad"
    end
    if status >= 3 then return "bad" end
    if status >= 1 then return "warn" end
    return nil
end
-- A party member close to pulling it from you (their threat at 80% of what pulls it or more). Not in a raid: there
-- status 2 already says it, and forty looks per plate would cost too much.
local function Close(unit)
    if not (IsInGroup and ns.Yes(Call(IsInGroup))) or ns.Yes(IsInRaid and Call(IsInRaid)) then return false end
    local count = Call(GetNumGroupMembers)
    if not Plain(count) then return false end
    for i = 1, math.min(4, count - 1) do
        local _, _, pct = Call(UnitDetailedThreatSituation, ns.PARTY_UNITS16[i], unit)
        if Plain(pct) and pct >= 80 then return true end
    end
    return false
end
ns.PARTY_UNITS16 = { "party1", "party2", "party3", "party4" }
-- For a hostile plate's unit: level, status, tank. nil when the game will not say, or it is not fighting.
function ns.PlateThreat16(unit)
    if type(unit) ~= "string" or Secret(unit) or type(UnitThreatSituation) ~= "function" then return nil end
    local s = Call(UnitThreatSituation, "player", unit)
    if not Plain(s) then return nil end
    local tank = ns.PlateRole16() == "TANK"
    if tank and s <= 1 then
        local fighting = Call(UnitAffectingCombat, unit)
        if Secret(fighting) or fighting ~= true then return nil end      -- (lost only while it fights)
    end
    local level = ns.PlateThreatLevel16(s, tank, tank and s >= 3 and Close(unit))
    if not level then return nil end
    return level, s, tank
end

------------------------------------------------------------------------------------------
-- Cast bar extras. x is 16.x's extras frame on a plate (x.unit, x.cast); the regions hang on x.cast.
------------------------------------------------------------------------------------------
local WARN17 = { 1, 0.46, 0.25 }                          -- 17.0's warning colour on a cast (Encounter.lua)
local function Warn()
    if ns.Follow17On and ns.Follow17On() then return WARN17[1], WARN17[2], WARN17[3] end
    return ns:Signal("warn")
end
local function TargetUnit(x)
    local unit = x.unit
    if type(unit) ~= "string" or Secret(unit) then return nil end
    if rawget(x, "suiTUOf") ~= unit then x.suiTUOf, x.suiTU = unit, unit .. "target" end
    return x.suiTU
end

-- Who the cast is aimed at (also on UNIT_TARGET, while it casts).
function ns.PlateCastTarget16(x)
    local bar = type(x) == "table" and x.cast
    if type(bar) ~= "table" then return false end
    local t = rawget(bar, "suiTarget")
    local tu = On("plateCastTarget16") and bar.active and TargetUnit(x)
    if not tu then if t then t:Hide() end return false end
    local name = Call(UnitName, tu)
    if not Secret(name) and (type(name) ~= "string" or name == "") then if t then t:Hide() end return false end
    if not t then
        t = ns:NewText(bar, 8, "CENTER")
        t:SetPoint("TOP", bar.text or bar, "BOTTOM", 0, -1)
        bar.suiTarget = t
    end
    local me = Call(UnitIsUnit, tu, "player")
    if not Secret(me) and me == true then
        t:SetText(ns:Tr("You"))
        t:SetTextColor(Warn())
    else
        t:SetText(name)                                      -- (a secret name too: straight to the font string)
        local r, g, b = ns:ClassColor(tu)
        if Plain(r) and Plain(g) and Plain(b) then t:SetTextColor(r, g, b) else t:SetTextColor(0.9, 0.9, 0.9) end
    end
    t:Show()
    return true
end

local ELITE = { elite = true, rareelite = true, worldboss = true }
-- A cast the player should stop: listed, watched in 17.0, or from an elite or a boss. Unreadable: no.
function ns.PlateImportant16(unit, spellID)
    if Plain(spellID) then
        if ns.PLATE_IMPORTANT16[spellID] then return true end
        local v = Current17()
        local list = v and v.watchMode and v.watchMode ~= "Off" and v.watchSpells
        if type(list) == "string" and list ~= "" and ("," .. list .. ","):find("," .. spellID .. ",", 1, true) then return true end
    end
    if type(unit) ~= "string" or Secret(unit) then return false end
    local c = Call(UnitClassification, unit)
    if type(c) == "string" and not Secret(c) and ELITE[c] then return true end
    local lv = Call(UnitLevel, unit)
    return Plain(lv) and lv == -1
end
local function Glow(bar, on)
    local g = rawget(bar, "suiImportant")
    if not on then if g then g:Hide() end return end
    local spec = ns.Plate17Spec and ns.Plate17Spec() or nil
    if not g then
        g = bar:CreateTexture(nil, "BACKGROUND", nil, -8)
        if g.SetBlendMode then g:SetBlendMode("ADD") end
        bar.suiImportant = g
    end
    local file = type(spec) == "table" and spec.glow or ns.FLAT
    if g.file16 ~= file then
        g:SetTexture(file)
        g:ClearAllPoints()
        local pad = file == ns.FLAT and 2 or 6
        g:SetPoint("TOPLEFT", bar, "TOPLEFT", -pad, pad)
        g:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", pad, -pad)
        g.file16 = file
    end
    local r, gg, b = Warn()
    g:SetVertexColor(r, gg, b, file == ns.FLAT and 0.85 or 0.7)
    g:Show()
end

-- Your interrupt and whether it is ready: id, true / false / nil (the game will not say).
local kickID
local function Known(id)
    local book = rawget(_G, "C_SpellBook")
    if type(book) ~= "table" then return false end
    local enum = rawget(_G, "Enum")
    local pet = type(enum) == "table" and type(enum.SpellBookSpellBank) == "table" and enum.SpellBookSpellBank.Pet or nil
    for _, name in ipairs({ "IsSpellKnownOrInSpellBook", "IsSpellKnown", "IsSpellInSpellBook" }) do
        local fn = book[name]
        if type(fn) == "function" then
            local yes = Call(fn, id)
            if not Secret(yes) and yes == true then return true end
            if pet ~= nil then
                local p = Call(fn, id, pet)
                if not Secret(p) and p == true then return true end
            end
        end
    end
    return false
end
local function Parts(cd) return cd.startTime, cd.duration, cd.isActive, cd.isOnGCD, cd.isEnabled end
local function Ready16(id)
    local api = rawget(_G, "C_Spell")
    local cd = Call(type(api) == "table" and api.GetSpellCooldown, id)
    if type(cd) ~= "table" then return nil end
    local ok, start, duration, active, gcd, enabled = pcall(Parts, cd)
    if not ok then return nil end
    if not Secret(enabled) and enabled == false then return false end
    if not Secret(gcd) and gcd == true then return true end
    if Plain(start) and Plain(duration) then return start <= 0 or duration <= 1.5 end
    if not Secret(active) and type(active) == "boolean" then return not active end
    return nil
end
local readyAt, readyID, readyNow
function ns.PlateKickReady16()
    local now = Now()
    if readyAt == now then return readyID, readyNow end
    local F = F17()
    local E = type(F) == "table" and type(F.encounter) == "table" and F.encounter
    local id, ready
    if E and type(E.myInterrupt) == "function" and type(E.interruptReady) == "function" then
        id = Call(E.myInterrupt)
        if id then ready = Call(E.interruptReady, id) end
    else
        if kickID == nil then
            kickID = false
            local _, class = Call(UnitClass, "player")
            if type(class) == "string" and not Secret(class) then
                for _, k in ipairs(ns.PLATE_KICKS16[class] or {}) do
                    if Known(k) then kickID = k break end
                end
            end
        end
        id = kickID
        if id then ready = Ready16(id) end
    end
    if not id then id = nil end
    readyAt, readyID, readyNow = now, id, ready
    return id, ready
end
function ns.PlateKickReset16() kickID, readyAt = nil, nil end

local kickBars = setmetatable({}, { __mode = "k" })       -- cast bars that want the mark now
local function Kick(bar, want)
    local k = rawget(bar, "suiKick")
    bar.suiKickOn = want or nil
    kickBars[bar] = want or nil
    bar.suiKickAt = Now()
    local id, ready
    if want then id, ready = ns.PlateKickReady16() end
    if not id or ready == nil then if k then k:Hide() end return end
    if not k then
        k = bar:CreateTexture(nil, "OVERLAY", nil, 6)
        k:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        k:SetSize(12, 12)
        k:SetPoint("LEFT", bar, "RIGHT", 3, 0)
        bar.suiKick = k
    end
    if k.spell16 ~= id then
        local api = rawget(_G, "C_Spell")
        k:SetTexture(Call(type(api) == "table" and api.GetSpellTexture, id) or "Interface\\Icons\\INV_Misc_QuestionMark")
        k.spell16 = id
    end
    k:SetDesaturated(not ready)
    k:SetAlpha(ready and 1 or 0.45)
    k:Show()
end
-- From the cast bar's OnUpdate (Nameplates.lua): the mark looked at again four times a second at most.
function ns.PlateKickTick16(bar, now)
    if rawget(bar, "suiKickOn") and now - (rawget(bar, "suiKickAt") or 0) >= 0.25 then Kick(bar, true) end
end
-- A cooldown started or ended: every mark shown again.
function ns.PlateKickRefresh16()
    readyAt = nil
    for bar in pairs(kickBars) do
        if bar.active then Kick(bar, true) else Kick(bar, false) end
    end
end

-- Called by Nameplates.lua (PlateCast) as a hostile plate's cast starts or changes.
function ns.PlateCastExtras16(x, spellID, locked)
    local bar = type(x) == "table" and x.cast
    if type(bar) ~= "table" then return end
    ns.PlateCastTarget16(x)
    local open = not Secret(locked) and locked ~= true     -- (interruptible, read plainly)
    local hostile = type(x.unit) == "string"
    Glow(bar, open and hostile and On("plateImportant16") and ns.PlateImportant16(x.unit, spellID))
    Kick(bar, open and hostile and ns.PlateInterruptOn16() or false)
end
-- Called by Nameplates.lua when the cast ends or the plate is handed back: everything of ours comes off.
function ns.PlateCastClear16(x)
    local bar = type(x) == "table" and x.cast
    if type(bar) ~= "table" then return end
    local t = rawget(bar, "suiTarget")
    if t then t:Hide() end
    Glow(bar, false)
    Kick(bar, false)
end

if CreateFrame then
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "SPELL_UPDATE_COOLDOWN", "SPELLS_CHANGED", "UNIT_PET", "PLAYER_ROLES_ASSIGNED", "GROUP_ROSTER_UPDATE",
                         "PLAYER_SPECIALIZATION_CHANGED" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    ev:SetScript("OnEvent", function(_, event)
        if event == "SPELL_UPDATE_COOLDOWN" then
            if next(kickBars) then pcall(ns.PlateKickRefresh16) end
        elseif event == "SPELLS_CHANGED" or event == "UNIT_PET" then
            ns.PlateKickReset16()
            if next(kickBars) then pcall(ns.PlateKickRefresh16) end
        else
            ns.PlateRoleReset16()
        end
    end)
end
ns.FolderFileDone("extras", "PlatesPlus.lua")
