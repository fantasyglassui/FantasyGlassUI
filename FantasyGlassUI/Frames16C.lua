local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (16.0, batch C) Frames you read in a fight.
--   totCompact16     (idea 4)  the target's target as one line under the target frame, in place of its frame
--   rangeFade16      (idea 5)  party and raid frames fade while that player is out of range, by rangeFadeAlpha16,
--                              with a test that fades them for a few seconds
--   rangeDotPlace16  (idea 6)  where the range dot sits: where you put it, beside the target frame, under the
--                              middle of the screen, or hidden
--   auraRole16       (idea 7)  buffs and debuffs ordered by your role: a healer sees what they can remove first, a
--                              tank their defensive buffs first
--   raidClassRim16   (idea 12) a thin rim in the player's class color round each party and raid frame
--   roleCorner16     (idea 12) the role letter on the raid frames in the corner you choose
--   raidSort "class" (idea 12) raid frames ordered by class (outside a fight, as the other orders)
-- Alpha and the words and rims we drew ourselves are all that change in a fight; nothing here moves, sizes or
-- shows a protected frame then.
------------------------------------------------------------------------------------------
local function On(key) return type(ns.db) == "table" and ns.db[key] == true end
local function Plain(v, kind) return v ~= nil and not Secret(v) and type(v) == (kind or "number") end
local function Now() return GetTime and GetTime() or 0 end
local function Fighting() return InCombatLockdown and InCombatLockdown() and true or false end

------------------------------------------------------------------------------------------
-- 4. The target's target in one line: "> Name 85%", in the class or reaction color; your own name in the
-- warning color, since then it is you it is after. It sits where the target's cast bar shows, and gives way to it
-- while the target casts. A name the game hides in a fight is shown as the game gives it, never worked out here.
------------------------------------------------------------------------------------------
function ns.ToTLineText(name, pct, isYou)
    if not Plain(name, "string") or name == "" then return nil end
    local text = "> " .. (isYou and ns:Tr("You") or name)
    if Plain(pct) and pct >= 0 and pct <= 100 then text = text .. "  " .. math.floor(pct + 0.5) .. "%" end
    return text
end
ns:NewModule("totCompact16", function()
    local target = _G.FantasyGlassUI_Target
    if type(target) ~= "table" then return end
    local tot = _G.FantasyGlassUI_TargetTarget
    local function Retire()                                       -- (the small frame stands down; never in a fight)
        if type(tot) ~= "table" then return true end
        if Fighting() then return false end
        if UnregisterUnitWatch then pcall(UnregisterUnitWatch, tot) end
        pcall(tot.Hide, tot)
        return true
    end
    if not Retire() then ns:AfterFight("Target's target line", Retire, true) end
    local line = CreateFrame("Frame", "FantasyGlassUIToTLine", target)
    line:SetSize(200, 14)
    line:SetPoint("TOPRIGHT", target, "BOTTOMRIGHT", 0, -6)      -- (in the target cast bar's slot: it gives way while the target casts)
    local text = ns:NewText(line, 11, "RIGHT")
    text:SetAllPoints()
    if text.SetShadowOffset then text:SetShadowOffset(1, -1); text:SetShadowColor(0, 0, 0, 1) end
    line:Hide()
    local preview = false
    local function Update()
        if preview then
            text:SetText(ns.ToTLineText(ns:Tr("Target's target"), 85, false)); text:SetTextColor(1, 1, 1); line:Show(); return "preview"
        end
        local cast = rawget(target, "cast")
        if type(cast) == "table" and cast.IsShown and ns.Yes(cast:IsShown()) then line:Hide(); return "casting" end
        local ok, exists = pcall(UnitExists, "targettarget")
        if not (ok and ns.Yes(exists)) then line:Hide(); return "none" end
        local okN, name = pcall(UnitName, "targettarget")
        if not okN or name == nil then line:Hide(); return "none" end
        if Secret(name) then                                       -- (the game hides it: shown as it comes)
            pcall(text.SetText, text, name); text:SetTextColor(1, 1, 1); line:Show(); return "hidden"
        end
        local okU, isYou = pcall(UnitIsUnit, "targettarget", "player")
        isYou = okU and ns.Is(isYou, true)
        local pct
        local okH, hp, max = pcall(function() return UnitHealth("targettarget"), UnitHealthMax("targettarget") end)
        if okH and Plain(hp) and Plain(max) and max > 0 then pct = hp / max * 100 end
        text:SetText(ns.ToTLineText(name, pct, isYou))
        if isYou then text:SetTextColor(ns:Signal("warn"))
        else
            local r, g, b = ns:ClassColor("targettarget")
            if not r and UnitReaction then
                local okR, re = pcall(UnitReaction, "targettarget", "player")
                if okR and Plain(re) then
                    if re <= 3 then r, g, b = ns:Signal("bad") elseif re == 4 then r, g, b = ns:Signal("warn") else r, g, b = ns:Signal("good") end
                end
            end
            text:SetTextColor(r or 1, g or 1, b or 1)
        end
        line:Show()
        return isYou and "you" or "shown"
    end
    ns.ToTLineUpdate = Update
    ns:Every(0.25, "Target's target line", Update)
    ns:RegisterPreview(function(on) preview = on and true or false; Update() end)
end, { "unitFrames" })

------------------------------------------------------------------------------------------
-- 5. Out-of-range fade. Party and raid frames fade to rangeFadeAlpha16 (percent) while that player is too far for
-- your spells to reach; the game's own answer, set as the frame's alpha by the game when it is hidden from us.
-- "Test the fade" fades every party and raid frame for RANGE_FADE_TEST seconds, so the strength can be judged.
------------------------------------------------------------------------------------------
ns.RANGE_FADE_TEST = 4
local testUntil = 0
function ns.RangeFadeAlpha()
    if not On("rangeFade16") then return 0.45 end                    -- (the raid frames' own fade, as before)
    local v = ns.db.rangeFadeAlpha16
    if Secret(v) then return 0.45 end
    v = tonumber(v) or 45
    return math.max(10, math.min(90, math.floor(v + 0.5))) / 100
end
function ns.RangeFadeTesting() return Now() < testUntil end
function ns:RangeFadeTest16()
    testUntil = Now() + ns.RANGE_FADE_TEST
    ns:Print("Party and raid frames fade for %d seconds, as if out of range.", ns.RANGE_FADE_TEST)
    if ns.RangeFadeTick16 then pcall(ns.RangeFadeTick16) end
    return testUntil
end
-- What alpha a frame takes: `inRange`/`checked` as UnitInRange gives them (plain values only).
function ns.RangeFadeWant(inRange, checked, testing, faded)
    if testing then return faded end
    if checked and not inRange then return faded end
    return 1
end
ns:NewModule("rangeFade16", function()
    local function PartyFrames()
        local out = {}
        for i = 1, 4 do
            local f = _G["FantasyGlassUI_Party" .. i]
            if type(f) == "table" then out[#out + 1] = f end
        end
        return out
    end
    local function Tick()
        local faded, testing = ns.RangeFadeAlpha(), ns.RangeFadeTesting()
        for _, f in ipairs(PartyFrames()) do
            local u = f.unit
            if type(u) == "string" and f.IsShown and ns.Yes(f:IsShown()) then
                local ok, inRange, checked = pcall(UnitInRange, u)
                if ok and (Secret(inRange) or Secret(checked)) and not testing then
                    f.suiFade16 = nil
                    if not (f.SetAlphaFromBoolean and pcall(f.SetAlphaFromBoolean, f, inRange, 1, faded)) then f:SetAlpha(1) end
                else
                    local a = ns.RangeFadeWant(ok and inRange, ok and checked, testing, faded)
                    if f.suiFade16 ~= a then f:SetAlpha(a); f.suiFade16 = a end
                end
            end
        end
        if testing and ns.raidHeader and ns.raidHeader.GetChildren then         -- (the raid frames' own tick follows by itself)
            for _, b in ipairs({ ns.raidHeader:GetChildren() }) do
                if type(b) == "table" and b.unit and b.SetAlpha then b:SetAlpha(faded); b.suiRangeAlpha = faded end
            end
        end
    end
    ns.RangeFadeTick16 = Tick
    ns:Every(0.25, "Range fade", Tick)
end, { "unitFrames" })                                  -- (17.0 in Fantasy Glass UI: with no 16.x party frames it stays off)

------------------------------------------------------------------------------------------
-- 6. Where the range dot sits (rangeDotPlace16): "MOVE" (where move mode put it), "TARGET" (just right of the
-- target frame), "CENTER" (under the middle of the screen) or "HIDDEN" (it keeps working, unseen: for the sound
-- or another add-on reading it). The dot is not a protected frame, so this may change at any time.
------------------------------------------------------------------------------------------
ns.RANGE_DOT_PLACES = { "MOVE", "TARGET", "CENTER", "HIDDEN" }
function ns.RangeDotPlaceNow()
    local v = ns.db and ns.db.rangeDotPlace16
    for _, p in ipairs(ns.RANGE_DOT_PLACES) do if v == p then return p end end
    return "MOVE"
end
local dotHome
function ns:ApplyRangeDotPlace16()
    local dot = _G.FantasyGlassUIRangeDot
    if type(dot) ~= "table" or not dot.SetPoint then return false end
    local place = ns.RangeDotPlaceNow()
    if not dotHome then
        local ok, p, rel, rp, x, y = pcall(dot.GetPoint, dot, 1)
        if ok and type(p) == "string" then dotHome = { p, rel or UIParent, rp or p, x or 0, y or 0 } end
    end
    dot:SetAlpha(place == "HIDDEN" and 0 or 1)
    if place == "TARGET" then
        local target = _G.FantasyGlassUI_Target or _G.TargetFrame
        if type(target) ~= "table" then return false end
        dot:ClearAllPoints(); dot:SetPoint("LEFT", target, "RIGHT", 8, 0)
    elseif place == "CENTER" then
        dot:ClearAllPoints(); dot:SetPoint("CENTER", UIParent, "CENTER", 0, -70)
    elseif dotHome and place == "MOVE" then
        dot:ClearAllPoints(); pcall(dot.SetPoint, dot, dotHome[1], dotHome[2], dotHome[3], dotHome[4], dotHome[5])
    end
    return place
end
do
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "PLAYER_ENTERING_WORLD")
    ev:SetScript("OnEvent", ns:Guard("Range dot place", function(self)
        pcall(self.UnregisterAllEvents, self)
        ns:After(1, function() if ns.RangeDotPlaceNow() ~= "MOVE" then pcall(ns.ApplyRangeDotPlace16, ns) end end)
    end))
end

------------------------------------------------------------------------------------------
-- 7. Auras by role (auraRole16). On our unit frames a healer's debuff row starts with what they can remove (the
-- game's own "RAID" filter says which), and the raid frames' debuff icon shows one of those first; a tank's buff
-- row starts with their defensive buffs (ns.DEFENSIVE_AURAS16, by name, every rank). Otherwise the game's order.
-- A name the game hides is left where it is.
------------------------------------------------------------------------------------------
ns.DEFENSIVE_AURAS16 = {
    871, 12975, 2565, 23920, 20230,             -- Shield Wall, Last Stand, Shield Block, Spell Reflection, Retaliation
    22812, 22842, 61336,                        -- Barkskin, Frenzied Regeneration, Survival Instincts
    498, 642, 1022, 1044, 6940, 20925,          -- Divine Protection, Divine Shield, Blessing of Protection, of Freedom, of Sacrifice, Holy Shield
    17, 33206, 47585,                           -- Power Word: Shield, Pain Suppression, Dispersion
    5277, 31224, 1966,                          -- Evasion, Cloak of Shadows, Feint
    11426, 1463, 45438,                         -- Ice Barrier, Mana Shield, Ice Block
    19263, 5384,                                -- Deterrence, Feign Death
    17540, 3169, 23725, 13455,                  -- Greater Stoneshield, Limited Invulnerability, Gift of Life, Greater Stoneshield (item)
}
local defensiveNames
local function SpellName(id)
    if C_Spell and type(C_Spell.GetSpellName) == "function" then
        local ok, n = pcall(C_Spell.GetSpellName, id)
        if ok and Plain(n, "string") then return n end
    end
    if C_Spell and type(C_Spell.GetSpellInfo) == "function" then
        local ok, info = pcall(C_Spell.GetSpellInfo, id)
        if ok and type(info) == "table" and Plain(info.name, "string") then return info.name end
    end
end
function ns.DefensiveAura16(a)
    if type(a) ~= "table" then return false end
    if not defensiveNames then
        defensiveNames = {}
        for _, id in ipairs(ns.DEFENSIVE_AURAS16) do
            defensiveNames[id] = true
            local n = SpellName(id)
            if n then defensiveNames[n] = true end
        end
    end
    if Plain(a.spellId) and defensiveNames[a.spellId] then return true end
    return Plain(a.name, "string") and defensiveNames[a.name] == true
end
local function AuraKey(a)
    if type(a) ~= "table" then return nil end
    if Plain(a.auraInstanceID) then return "id" .. a.auraInstanceID end
    if Plain(a.name, "string") then return a.name .. "|" .. tostring(Plain(a.icon) and a.icon or "") end
end
-- The auras on `unit` you can remove (the game's "RAID" filter), as a set of AuraKey.
function ns.DispellableSet16(unit, get)
    local out = {}
    if type(get) ~= "function" then return out end
    for i = 1, 40 do
        local ok, a = pcall(get, unit, i, "HARMFUL|RAID")
        if not ok or not a then break end
        local k = AuraKey(a)
        if k then out[k] = true end
    end
    return out
end
-- How soon an aura comes: 0 first, 1 after. `role` "HEALER" or "TANK"; `dispel` the set above.
function ns.AuraRoleRank16(a, debuff, role, dispel)
    if role == "HEALER" and debuff then
        local k = AuraKey(a)
        return (k and dispel and dispel[k]) and 0 or 1
    end
    if role == "TANK" and not debuff then return ns.DefensiveAura16(a) and 0 or 1 end
    return 1
end
-- Order `list` ({ index, aura } pairs, in the game's order) for your role, in place; the game's order kept within
-- each part. Returns the list.
function ns.AuraRoleSort(list, debuff, unit, get)
    if not On("auraRole16") or type(list) ~= "table" or #list < 2 then return list end
    local role = ns.db.role
    if role ~= "HEALER" and role ~= "TANK" then return list end
    if (role == "HEALER") ~= (debuff and true or false) then return list end
    local dispel = (role == "HEALER") and ns.DispellableSet16(unit, get or ns.GetAura) or nil
    local rank = {}
    for n, e in ipairs(list) do rank[e] = ns.AuraRoleRank16(e[2], debuff, role, dispel) * 1000 + n end
    table.sort(list, function(x, y) return rank[x] < rank[y] end)
    return list
end
-- The raid frames' one debuff icon: for a healer, one they can remove first.
do
    local first = ns.RaidFirstVisibleDebuff
    if type(first) == "function" then
        ns.RaidFirstVisibleDebuff = function(unit, get)
            if On("auraRole16") and ns.db.role == "HEALER" and type(get) == "function" then
                for i = 1, 40 do
                    local ok, a = pcall(get, unit, i, "HARMFUL|RAID")
                    if not ok or not a then break end
                    if not (ns.AuraBlocked and ns.AuraBlocked(a.name)) then return a end
                end
            end
            return first(unit, get)
        end
    end
end

------------------------------------------------------------------------------------------
-- 12. Class rims and role corners on party and raid frames, and raid frames by class.
-- raidClassRim16: a thin rim of our own (four lines over the frame's edge) in the player's class color; a pet or a
-- player whose class is hidden keeps none. roleCorner16: the raid frames' role letter in that corner. Both are
-- our own textures and words, so they follow a new player in the slot at once, even in a fight.
------------------------------------------------------------------------------------------
ns.ROLE_CORNERS = { "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }
local CORNER_XY = { TOPLEFT = { 3, -2 }, TOPRIGHT = { -3, -2 }, BOTTOMLEFT = { 3, 7 }, BOTTOMRIGHT = { -3, 7 } }
function ns.RoleCornerNow()
    local v = ns.db and ns.db.roleCorner16
    for _, c in ipairs(ns.ROLE_CORNERS) do if v == c then return c end end
    return "TOPLEFT"
end
function ns.RoleCornerPoint(corner)
    local xy = CORNER_XY[corner] or CORNER_XY.TOPLEFT
    return corner, xy[1], xy[2]
end
local function Rim(f)
    local rim = rawget(f, "suiClassRim16")
    if rim then return rim end
    if Fighting() then return nil end                            -- (made out of a fight: its layer is anchored to a protected frame)
    rim = {}
    local host = f
    if f.GetFrameLevel and CreateFrame then                      -- (a layer of its own above the bars, which are frames of their own)
        local ok, layer = pcall(CreateFrame, "Frame", nil, f)
        if ok and type(layer) == "table" then
            pcall(layer.SetAllPoints, layer, f)
            local okL, lv = pcall(f.GetFrameLevel, f)
            if okL and Plain(lv) then pcall(layer.SetFrameLevel, layer, lv + 8) end
            host = layer
        end
    end
    for i, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
        local t = host:CreateTexture(nil, "OVERLAY", nil, 6)
        t:SetTexture(ns.FLAT)
        if side == "TOP" or side == "BOTTOM" then
            t:SetHeight(1); t:SetPoint(side .. "LEFT", f, side .. "LEFT", 0, 0); t:SetPoint(side .. "RIGHT", f, side .. "RIGHT", 0, 0)
        else
            t:SetWidth(1); t:SetPoint("TOP" .. side, f, "TOP" .. side, 0, 0); t:SetPoint("BOTTOM" .. side, f, "BOTTOM" .. side, 0, 0)
        end
        t:Hide()
        rim[i] = t
    end
    rawset(f, "suiClassRim16", rim)
    return rim
end
-- The rim's color for `unit`, or nil (no rim).
function ns.ClassRimColor(unit)
    if not Plain(unit, "string") then return nil end
    local ok, exists = pcall(UnitExists, unit)
    if not (ok and ns.Yes(exists)) then return nil end
    return ns:ClassColor(unit)
end
local function PaintRim(f, unit)
    local r, g, b = nil, nil, nil
    if On("raidClassRim16") then r, g, b = ns.ClassRimColor(unit) end
    local rim = (r or rawget(f, "suiClassRim16")) and Rim(f) or nil
    if not rim then return end
    for _, t in ipairs(rim) do
        if r then t:SetVertexColor(r, g, b, 0.95); t:Show() else t:Hide() end
    end
end
local function PlaceRole(b)
    if not (b.role and b.role.SetPoint) or Fighting() then return end
    local corner = ns.RoleCornerNow()
    if rawget(b, "suiRoleCorner16") == corner then return end
    local p, x, y = ns.RoleCornerPoint(corner)
    local parent = b.role.GetParent and b.role:GetParent() or b      -- (its own layer, as RaidFrames.lua placed it)
    b.role:ClearAllPoints()
    b.role:SetPoint(p, parent, p, x, y)
    if b.role.SetJustifyH then b.role:SetJustifyH(p:find("RIGHT") and "RIGHT" or "LEFT") end
    rawset(b, "suiRoleCorner16", corner)
end
function ns:ApplyGroupRims16()
    local n = 0
    for i = 1, 4 do
        local f = _G["FantasyGlassUI_Party" .. i]
        if type(f) == "table" and f.CreateTexture then PaintRim(f, f.unit); n = n + 1 end
    end
    local header = ns.raidHeader
    if type(header) == "table" and header.GetChildren then
        for _, b in ipairs({ header:GetChildren() }) do
            if type(b) == "table" and b.CreateTexture and rawget(b, "suiStyled") then
                local u = b.unit
                if not Plain(u, "string") and b.GetAttribute then
                    local ok, a = pcall(b.GetAttribute, b, "unit")
                    u = ok and a or nil
                end
                PaintRim(b, u)
                PlaceRole(b)
                n = n + 1
            end
        end
    end
    return n
end
do
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "GROUP_ROSTER_UPDATE" }) do pcall(ev.RegisterEvent, ev, e) end
    local started = false
    ev:SetScript("OnEvent", ns:Guard("Class rims", function()
        if not (On("raidClassRim16") or ns.RoleCornerNow() ~= "TOPLEFT") then return end
        ns:After(0.3, function() pcall(ns.ApplyGroupRims16, ns) end)
        if not started then
            started = true
            ns:Every(1, "Class rims", function()
                if On("raidClassRim16") or ns.RoleCornerNow() ~= "TOPLEFT" then pcall(ns.ApplyGroupRims16, ns) end
            end)
        end
    end))
end

-- Raid frames by class (a fourth order beside group, role and name: /fgui raidsort class).
ns.RAID_CLASS_ORDER = "WARRIOR,PALADIN,DRUID,PRIEST,SHAMAN,ROGUE,HUNTER,MAGE,WARLOCK"
if type(ns.raidSorts) == "table" and not ns.raidSorts.class then
    ns.raidSorts.class = { groupBy = "CLASS", groupingOrder = ns.RAID_CLASS_ORDER, sortMethod = "NAME" }
end
