local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (16.0, batch C) Reading a fight.
--   castSchool16     (idea 8)  your cast bar in the color of the spell's school (fire orange, frost pale blue...)
--   plateStack16     (idea 9)  nameplates overlap, stack or spread out, by the kind of place you are in
--   combatClean16    (idea 10) chosen panels out of sight in a fight
--   lowHealthEdge16  (idea 11) a thin, steady edge round the screen while your health is under 30%
--   cueLowHealth16, cueAggro16, cueKickReady16 (idea 14) the game's own sounds for low health, aggro and your
--                    interrupt coming ready, each on its own switch
-- None of these presses anything. Game settings (the nameplate ones) change only out of a fight.
------------------------------------------------------------------------------------------
local function On(key) return type(ns.db) == "table" and ns.db[key] == true end
local function Plain(v, kind) return v ~= nil and not Secret(v) and type(v) == (kind or "number") end
local function Now() return GetTime and GetTime() or 0 end
local function Fighting() return InCombatLockdown and InCombatLockdown() and true or false end
local function CVar(name, value)
    local get = (C_CVar and C_CVar.GetCVar) or GetCVar
    local set = (C_CVar and C_CVar.SetCVar) or SetCVar
    if value == nil then
        if type(get) ~= "function" then return nil end
        local ok, v = pcall(get, name)
        return (ok and type(v) == "string" and not Secret(v)) and v or nil
    end
    if type(set) ~= "function" then return false end
    return pcall(set, name, value)
end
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

------------------------------------------------------------------------------------------
-- 8. Spell school colors on your cast bar. This game keeps its combat log from add-ons, so the school comes from
-- a list of the spells that have a cast time (every rank, by name); a spell not on it keeps the theme's color.
-- The colors are the game's own school colors, kept readable as the cast bar's accent is (ns.CastReadableColor).
------------------------------------------------------------------------------------------
ns.SCHOOL_COLORS16 = {
    holy = { 1.00, 0.90, 0.50 }, fire = { 1.00, 0.50, 0.00 }, nature = { 0.30, 1.00, 0.30 },
    frost = { 0.50, 1.00, 1.00 }, shadow = { 0.50, 0.50, 1.00 }, arcane = { 1.00, 0.50, 1.00 }, physical = { 1.00, 0.82, 0.45 },
}
ns.SPELL_SCHOOLS16 = {
    fire = { 133, 11366, 2120, 2948, 348, 5676, 6353, 1949, 5740, 1535 },                -- Fireball, Pyroblast, Flamestrike, Scorch, Immolate, Searing Pain, Soul Fire, Hellfire, Rain of Fire, Fire Nova
    frost = { 116, 10 },                                                                  -- Frostbolt, Blizzard
    arcane = { 5143, 118, 2912, 12051 },                                                  -- Arcane Missiles, Polymorph, Starfire, Evocation
    shadow = { 686, 689, 1120, 5138, 5782, 8092, 15407, 8129, 605, 6215, 710, 1714, 18265 },   -- Shadow Bolt, Drain Life/Soul/Mana, Fear, Mind Blast, Mind Flay, Mana Burn, Mind Control, Fear, Banish, Curse of Tongues, Siphon Life
    holy = { 585, 14914, 2054, 2061, 2060, 2050, 596, 2006, 635, 19750, 7328, 24275, 879 },    -- Smite, Holy Fire, Heal, Flash Heal, Greater Heal, Lesser Heal, Prayer of Healing, Resurrection, Holy Light, Flash of Light, Redemption, Hammer of Wrath, Exorcism
    nature = { 403, 421, 331, 8004, 1064, 2008, 5176, 5185, 8936, 339, 2637, 740, 16914, 20484, 50769 },   -- Lightning Bolt, Chain Lightning, Healing Wave, Lesser Healing Wave, Chain Heal, Ancestral Spirit, Wrath, Healing Touch, Regrowth, Entangling Roots, Hibernate, Tranquility, Hurricane, Rebirth, Revive
    physical = { 19434, 2643, 75 },                                                       -- Aimed Shot, Multi-Shot, Auto Shot
}
local schoolOf
function ns.SpellSchool16(spell)
    if not schoolOf then
        schoolOf = {}
        for school, ids in pairs(ns.SPELL_SCHOOLS16) do
            for _, id in ipairs(ids) do
                if not schoolOf[id] then schoolOf[id] = school end
                local n = SpellName(id)
                if n and not schoolOf[n] then schoolOf[n] = school end
            end
        end
    end
    if Secret(spell) or spell == nil then return nil end
    return schoolOf[spell]
end
function ns.SchoolColor16(school)
    local c = school and ns.SCHOOL_COLORS16[school]
    if not c then return nil end
    if ns.CastReadableColor then return ns.CastReadableColor(c[1], c[2], c[3]) end
    return c[1], c[2], c[3]
end
ns:NewModule("castSchool16", function()
    local bar = ns.playerCastBar
    if type(bar) ~= "table" then return end
    local function Color(isChannel)
        if not bar.IsShown or not ns.Yes(bar:IsShown()) then return nil end
        local ok, name, id
        if isChannel then ok, name, id = pcall(function() local n, _, _, _, _, _, _, s = UnitChannelInfo("player"); return n, s end)
        else ok, name, id = pcall(function() local n, _, _, _, _, _, _, _, s = UnitCastingInfo("player"); return n, s end) end
        if not ok then return nil end
        local school = ns.SpellSchool16(Plain(id) and id or nil) or ns.SpellSchool16(Plain(name, "string") and name or nil)
        local r, g, b = ns.SchoolColor16(school)
        if not r then return nil end
        ns:Unpaint(bar, "SetStatusBarColor")             -- (the next cast paints the theme's color again, then this)
        bar:SetStatusBarColor(r, g, b)
        return school
    end
    ns.CastSchoolColor16 = Color
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterUnitEvent, ev, "UNIT_SPELLCAST_START", "player")
    pcall(ev.RegisterUnitEvent, ev, "UNIT_SPELLCAST_CHANNEL_START", "player")
    ev:SetScript("OnEvent", ns:Guard("Cast bar school colors", function(_, event)
        local channel = event == "UNIT_SPELLCAST_CHANNEL_START"
        ns:After(0, function() pcall(Color, channel) end)            -- (after the cast bar has painted its own)
    end))
end, { "playerCast" })

------------------------------------------------------------------------------------------
-- 9. Nameplate stacking by place. For the open world, dungeons, raids and battlegrounds (arenas count as
-- battlegrounds) you choose: "GAME" (leave the game's setting), "OVERLAP" (plates lie where their units stand),
-- "STACK" (they move apart so none covers another) or "SPREAD" (stacked, with more room between). Set as you
-- arrive, never in a fight (then just after it). What the settings were before is kept and put back when the
-- switch goes off.
------------------------------------------------------------------------------------------
ns.PLATE_STACK_MODES = { "GAME", "OVERLAP", "STACK", "SPREAD" }
ns.PLATE_STACK_KEYS = { world = "plateStackWorld16", party = "plateStackDungeon16", raid = "plateStackRaid16", pvp = "plateStackPvP16" }
ns.PLATE_STACK_CVARS = { OVERLAP = { motion = "0" }, STACK = { motion = "1", overlapV = "1.1" }, SPREAD = { motion = "1", overlapV = "1.6" } }
-- The kind of place (IsInInstance's second answer) -> "world", "party", "raid" or "pvp".
function ns.PlateStackPlace(kind)
    if kind == "party" or kind == "raid" then return kind end
    if kind == "pvp" or kind == "arena" then return "pvp" end
    return "world"
end
function ns.PlateStackMode(place)
    local key = ns.PLATE_STACK_KEYS[place or "world"] or ns.PLATE_STACK_KEYS.world
    local v = ns.db and ns.db[key]
    for _, m in ipairs(ns.PLATE_STACK_MODES) do if v == m then return m end end
    return "GAME"
end
local stackPending = false
local function Before()
    if type(ns.root) ~= "table" then return nil end
    if type(ns.root.plateStackBefore16) ~= "table" then ns.root.plateStackBefore16 = {} end
    return ns.root.plateStackBefore16
end
function ns:ApplyPlateStack16()
    if Fighting() then stackPending = true; return false, "in a fight" end
    stackPending = false
    local before = Before()
    if not before then return false end
    if not On("plateStack16") then                              -- (off: what was there before, back)
        if before.motion then CVar("nameplateMotion", before.motion) end
        if before.overlapV then CVar("nameplateOverlapV", before.overlapV) end
        before.motion, before.overlapV = nil, nil
        return "off"
    end
    local kind
    if type(IsInInstance) == "function" then
        local ok, _, k = pcall(IsInInstance)
        if ok and Plain(k, "string") then kind = k end
    end
    -- (16.0) one owner for the game's stacking setting: this switch takes over from Game settings' "Stacking nameplates"
    -- (its switch goes off, without putting its old value back, so the two never fight over nameplateMotion)
    if ns.db.tweakPlateStack then ns.db.tweakPlateStack = false end
    local mode = ns.PlateStackMode(ns.PlateStackPlace(kind))
    local want = ns.PLATE_STACK_CVARS[mode]
    if not want then return mode end
    local motion, overlap = CVar("nameplateMotion"), CVar("nameplateOverlapV")
    if motion and before.motion == nil then before.motion = motion end
    if overlap and before.overlapV == nil then before.overlapV = overlap end
    if motion and want.motion and motion ~= want.motion then CVar("nameplateMotion", want.motion) end
    if overlap and want.overlapV and overlap ~= want.overlapV then CVar("nameplateOverlapV", want.overlapV) end
    return mode
end
do
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PLAYER_REGEN_ENABLED" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Nameplate stacking", function(_, event)
        if not ns.db then return end
        if event == "PLAYER_REGEN_ENABLED" and not stackPending then return end
        local before = type(ns.root) == "table" and ns.root.plateStackBefore16
        if not On("plateStack16") and not (type(before) == "table" and (before.motion or before.overlapV)) then return end
        ns:After(0.5, function() pcall(ns.ApplyPlateStack16, ns) end)
    end))
end

------------------------------------------------------------------------------------------
-- 10. A clean screen in fights (combatClean16). The panels you set to "Show: only out of combat" in move mode
-- already go in a fight; with this on, the panels on ns.COMBAT_CLEAN_PANELS16 go too, unless you gave one a rule
-- of its own. Move mode's own rule does the hiding: a protected panel only fades, nothing is hidden or shown in a
-- fight's lockdown.
------------------------------------------------------------------------------------------
ns.COMBAT_CLEAN_PANELS16 = { "infobar", "brokers", "tracker", "xpBar", "goals", "buttonBag", "questGuide", "travel", "storage", "openAll", "waypoint", "flight" }
local merged, mergedFrom, mergedAt = nil, nil, -1
function ns.PanelRulesNow16(own)
    own = type(own) == "table" and own or ((ns.db and type(ns.db.panelShow) == "table") and ns.db.panelShow or {})
    if not On("combatClean16") then return own end
    local t = Now()
    if merged and mergedFrom == own and t - mergedAt < 1 then return merged end     -- (asked five times a second: made again once a second)
    local out = {}
    for k, v in pairs(own) do out[k] = v end
    for _, key in ipairs(ns.COMBAT_CLEAN_PANELS16) do
        if out[key] == nil then out[key] = "NOCOMBAT" end
    end
    merged, mergedFrom, mergedAt = out, own, t
    return out
end

------------------------------------------------------------------------------------------
-- 11. Low health edge. A thin line round the edge of the screen while your health is under 30%, in the "bad"
-- signal color (which the color vision modes change to one you tell apart), with a soft band inside it. It
-- never flashes: it only grows a little stronger, in steps, as health falls. Health the game hides is not read.
------------------------------------------------------------------------------------------
ns.LOW_EDGE = { at = 0.30, thin = 3, band = 14, low = 0.35, high = 0.85 }
-- How strong the edge is at `share` of health (0 to 1): 0 above LOW_EDGE.at, then up to LOW_EDGE.high, in twentieths.
function ns.LowEdgeAlpha(share)
    local E = ns.LOW_EDGE
    if not Plain(share) or share ~= share or share <= 0 or share >= E.at then return 0 end
    local a = E.low + (E.high - E.low) * (1 - share / E.at)
    return math.floor(a * 20 + 0.5) / 20
end
ns:NewModule("lowHealthEdge16", function()
    local holder = CreateFrame("Frame", "FantasyGlassUILowHealthEdge", UIParent)
    holder:SetAllPoints(UIParent)
    holder:SetFrameStrata("BACKGROUND")
    holder:EnableMouse(false)
    holder:SetAlpha(0)
    local parts = {}
    local function Side(side, size, alpha)
        local t = holder:CreateTexture(nil, "ARTWORK")
        t:SetTexture(ns.FLAT)
        if side == "TOP" or side == "BOTTOM" then
            t:SetHeight(size); t:SetPoint(side .. "LEFT"); t:SetPoint(side .. "RIGHT")
        else
            t:SetWidth(size); t:SetPoint("TOP" .. side); t:SetPoint("BOTTOM" .. side)
        end
        parts[#parts + 1] = { t, alpha }
    end
    for _, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
        Side(side, ns.LOW_EDGE.band, 0.25)
        Side(side, ns.LOW_EDGE.thin, 1)
    end
    local function Paint()
        local r, g, b = ns:Signal("bad")
        for _, p in ipairs(parts) do p[1]:SetVertexColor(r, g, b, p[2]) end
    end
    Paint()
    ns:OnTheme(Paint)
    local preview = false
    local function Update()
        if preview then holder:SetAlpha(0.6); return 0.6 end
        local okD, dead = pcall(UnitIsDeadOrGhost, "player")
        if okD and ns.Yes(dead) then holder:SetAlpha(0); return 0 end
        local ok, hp, max = pcall(function() return UnitHealth("player"), UnitHealthMax("player") end)
        if not ok or not Plain(hp) or not Plain(max) or max <= 0 then holder:SetAlpha(0); return 0 end
        local a = ns.LowEdgeAlpha(hp / max)
        if holder.suiEdge ~= a then holder:SetAlpha(a); holder.suiEdge = a end
        return a
    end
    ns.LowEdgeUpdate = Update
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterUnitEvent, ev, "UNIT_HEALTH", "player")
    pcall(ev.RegisterUnitEvent, ev, "UNIT_MAXHEALTH", "player")
    pcall(ev.RegisterEvent, ev, "PLAYER_ENTERING_WORLD")
    ev:SetScript("OnEvent", ns:Guard("Low health edge", function() Update() end))
    ns:RegisterPreview(function(on) preview = on and true or false; Update() end)
    Update()
end)

------------------------------------------------------------------------------------------
-- 14. Sound cues from the game's own sounds, each on its own switch: low health (once as it falls under 35%,
-- again only after it has been back over half), aggro (a monster turns on you in a group; for a tank, one slips
-- away), and your interrupt ready again in a fight. With "Sounds for low health, aggro and interrupts"
-- (combatCues) on, its own low health and aggro sounds play instead of these two.
------------------------------------------------------------------------------------------
ns.SOUND_CUES16 = {
    low = { "RAID_WARNING", 8959 },
    aggro = { "ALARM_CLOCK_WARNING_3", 12889 },
    kick = { "MAP_PING", 3175 },
}
ns.INTERRUPTS16 = { WARRIOR = { 6552, 72 }, ROGUE = { 1766 }, MAGE = { 2139 }, SHAMAN = { 8042 }, PRIEST = { 15487 }, PALADIN = {}, HUNTER = {}, WARLOCK = {}, DRUID = {} }
local cueAt = {}
function ns.PlaySoundCue16(kind, force)
    local def = ns.SOUND_CUES16[kind]
    if not def or type(PlaySound) ~= "function" then return false end
    local t = Now()
    if not force and cueAt[kind] and t - cueAt[kind] < 1 then return false end
    cueAt[kind] = t
    local kit = (type(SOUNDKIT) == "table" and SOUNDKIT[def[1]]) or def[2]
    local ok = pcall(PlaySound, kit, "Master")
    return ok
end
-- Your interrupt: the first on your class's list that you know.
function ns.MyInterrupt16(class, known)
    for _, id in ipairs(ns.INTERRUPTS16[class or ""] or {}) do
        if known(id) then return id end
    end
end
local function Known(id)
    local book = type(C_SpellBook) == "table" and C_SpellBook or {}
    for _, fn in ipairs({ book.IsSpellKnown, book.IsSpellInSpellBook }) do
        if type(fn) == "function" then
            local ok, yes = pcall(fn, id)
            if ok and yes == true then return true end
        end
    end
    return false
end
-- Is the spell cooling down (past the global cooldown)? true, false, or nil when the game will not say.
local function Cooling(id)
    local start, duration
    if C_Spell and type(C_Spell.GetSpellCooldown) == "function" then
        local ok, cd = pcall(C_Spell.GetSpellCooldown, id)
        if ok and type(cd) == "table" then start, duration = cd.startTime, cd.duration end
    end
    if not Plain(start) or not Plain(duration) then return nil end
    return start > 0 and duration > 1.5
end
-- One look at the interrupt: was it cooling, is it now; does the sound play?
function ns.KickReadyStep(was, now, fighting)
    if now == nil then return false, was end
    return (was == true and now == false and fighting) and true or false, now
end
do
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterUnitEvent, ev, "UNIT_HEALTH", "player")
    pcall(ev.RegisterUnitEvent, ev, "UNIT_THREAT_SITUATION_UPDATE", "player")
    pcall(ev.RegisterEvent, ev, "SPELL_UPDATE_COOLDOWN")
    pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_ENABLED")
    local armed, threatWas, kickWas, kickID, watching = true, 0, nil, nil, false
    local function KickLook()
        if not On("cueKickReady16") then return end
        if not kickID then
            local _, class = UnitClass("player")
            kickID = ns.MyInterrupt16(class, Known) or false
        end
        if not kickID then return end
        local fire
        fire, kickWas = ns.KickReadyStep(kickWas, Cooling(kickID), Fighting() or ns.Yes(UnitAffectingCombat and UnitAffectingCombat("player")))
        if fire then ns.PlaySoundCue16("kick") end
        if kickWas and not watching then                        -- (cooling: look again until it is ready)
            watching = true
            local function Again()
                KickLook()
                if kickWas then ns:After(0.2, Again) else watching = false end
            end
            ns:After(0.2, Again)
        end
    end
    ev:SetScript("OnEvent", ns:Guard("Sound cues", function(_, event)
        if not ns.db then return end
        if event == "UNIT_HEALTH" then
            if not On("cueLowHealth16") or On("combatCues") then return end
            if ns.Yes(UnitIsDeadOrGhost("player")) then armed = true; return end
            local hp, max = UnitHealth("player"), UnitHealthMax("player")
            if not Plain(hp) or not Plain(max) or max <= 0 or not ns.CueLowHealthStep then return end
            local fire
            fire, armed = ns.CueLowHealthStep(hp / max, armed)
            if fire then ns.PlaySoundCue16("low") end
        elseif event == "UNIT_THREAT_SITUATION_UPDATE" then
            if not On("cueAggro16") or On("combatCues") or not ns.CueAggroStep then return end
            local ok, s = pcall(UnitThreatSituation, "player")
            if not ok or Secret(s) then return end
            s = tonumber(s) or 0
            if ns.Yes(IsInGroup and IsInGroup()) and Fighting() and ns.CueAggroStep(threatWas, s, ns.db.role == "TANK") then
                ns.PlaySoundCue16("aggro")
            end
            threatWas = s
        elseif event == "SPELL_UPDATE_COOLDOWN" then
            KickLook()
        elseif event == "PLAYER_REGEN_ENABLED" then
            threatWas, kickID = 0, nil                         -- (a new talent or rank learned since: looked for again)
        end
    end))
end
function ns:HearSoundCues16()
    ns.PlaySoundCue16("low", true)
    ns:After(1.2, function() ns.PlaySoundCue16("aggro", true) end)
    ns:After(2.4, function() ns.PlaySoundCue16("kick", true) end)
end
