local ns = _G.FantasyGlassUI
if type(ns) ~= "table" then return end
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (15.5) Combat, classes and frames, section F of the 15.5 plan. Everything here shows something; nothing
-- casts, presses, buys or sends anything for you.
--   fightDetails     (ideas 101, 102, 103, 114) more in /fgui fights: what you pressed and what on your rotation
--                    list you did not, time spent with full energy, rage or mana, when your cooldowns went, and
--                    the healing you received
--   dummy runs       (idea 116) /fgui dummy 60: damage per second over a set time, with a bell when it is up
--   death export     (idea 115) /fgui death export: the death recap as plain text to copy and paste yourself
--   castWatch        (idea 111) your own list of enemy spells worth interrupting: a warning when one begins
--   myAggroRim       (idea 110) in a group, your own frame's rim lights while monsters attack you
--   groupLowSound    (idea 108) a sound you choose when a party or raid member's health runs low (raidLowHealth,
--                    the red wash on raid cells, is in RaidFrames.lua; party frames had it already)
--   talent plan      (idea 117) /fgui talentplan: your own notes per level, said when you reach it (a plan only)
--   class guide      (idea 118) /fgui classguide: a page for your class written for WoW: Forever
--   leaveTownCheck   (ideas 119, 120) as you leave a town: ammo and pet food, soul shards, poisons running low
-- (Party pets, idea 106, are in UnitFrames.lua.) A value the game hides in a fight is left out, never worked out.
------------------------------------------------------------------------------------------

local function Plain(v, kind)
    if Secret(v) or type(v) ~= (kind or "number") then return false end
    return type(v) ~= "number" or (v == v and math.abs(v) < math.huge)
end
local function Num(n)
    if type(BreakUpLargeNumbers) == "function" then local ok, s = pcall(BreakUpLargeNumbers, n); if ok and type(s) == "string" then return s end end
    return tostring(n)
end
local function Trim(s) return ns.Trim and ns.Trim(s or "") or (s or "") end
local function SpellName(id)
    if not (Plain(id) and C_Spell and C_Spell.GetSpellName) then return nil end
    local ok, n = pcall(C_Spell.GetSpellName, id)
    if ok and Plain(n, "string") and n ~= "" then return n end
end
local function MyClass()
    local ok, _, class = pcall(UnitClass, "player")
    if ok and Plain(class, "string") then return class end
end
local function MyLevel()
    local ok, level = pcall(UnitLevel, "player")
    return (ok and Plain(level)) and level or 1
end
-- Words a player typed, safe to keep and show: no game codes, one line, at most `most` letters.
local function Clean(text, most)
    if not Plain(text, "string") then return "" end
    text = text:gsub("|", ""):gsub("[\r\n]+", " ")
    text = Trim(text)
    if #text > (most or 120) then text = text:sub(1, most or 120) end
    return text
end

local KnownByName
do
    local cache = {}
    local ev
    function KnownByName(name)
        if not ev then
            ev = CreateFrame("Frame")
            pcall(ev.RegisterEvent, ev, "SPELLS_CHANGED")
            ev:SetScript("OnEvent", function() for k in pairs(cache) do cache[k] = nil end end)
        end
        if cache[name] ~= nil then return cache[name] end
        local found = false
        if C_Spell and C_Spell.GetSpellInfo then
            local ok, info = pcall(C_Spell.GetSpellInfo, name)
            local sid = ok and type(info) == "table" and not Secret(info) and rawget(info, "spellID") or nil
            if Plain(sid) then
                for _, fn in ipairs({ C_SpellBook and C_SpellBook.IsSpellKnown, C_SpellBook and C_SpellBook.IsSpellInSpellBook }) do
                    if type(fn) == "function" then
                        local okK, v = pcall(fn, sid)
                        if okK and ns.Is(v, true) then found = true; break end
                    end
                end
            end
        end
        cache[name] = found
        return found
    end
end
ns.CombatKnownByName = KnownByName

------------------------------------------------------------------------------------------
-- 115. The death recap as text to copy (/fgui death export): the hits with who dealt them, then what your own frame
-- saw. Copy it and paste it where you like; nothing is sent to anyone.
------------------------------------------------------------------------------------------
local function Amount(v)
    if Plain(v) and v > 0 then return Num(v) end
    return Secret(v) and "?" or ""
end
function ns.DeathExportText(d, who, when)
    if type(d) ~= "table" then return nil end
    local out = { format(ns:Tr("Death log: %s, %s"), who or "?", when or "") }
    if type(d.hits) == "table" and #d.hits > 0 then
        out[#out + 1] = ns:Tr("The last hits, newest first:")
        for _, h in ipairs(d.hits) do
            local what = h.spell or ns:Tr("Hit")
            if h.source then what = format(ns:Tr("%s from %s"), what, h.source) end
            local row = format("  -%.1fs  %s  %s", tonumber(h.ago) or 0, what, Amount(h.amount))
            if h.school then row = row .. " (" .. h.school .. ")" end
            if h.crit then row = row .. " " .. ns:Tr("critical") end
            out[#out + 1] = row
        end
    end
    if type(d.events) == "table" and #d.events > 0 and type(d.at) == "number" then
        out[#out + 1] = ns:Tr("What my frame saw, oldest first:")
        local taken = 0
        for _, e in ipairs(d.events) do
            local row = format("  -%.1fs  %s  %s", math.max(0, d.at - (tonumber(e.t) or d.at)), ns:Tr(e.kind or "Hit"), Amount(e.amount))
            if e.school then row = row .. " (" .. e.school .. ")" end
            if e.crit then row = row .. " " .. ns:Tr("critical") end
            out[#out + 1] = row
            if e.kind == "Hit" and Plain(e.amount) then taken = taken + e.amount end
        end
        if taken > 0 then out[#out + 1] = format(ns:Tr("Damage taken in these seconds: %s"), Num(taken)) end
    end
    if #out == 1 then out[#out + 1] = ns:Tr("Nothing was seen before this death.") end
    return table.concat(out, "\n")
end
function ns:ShowDeathExport()
    local d = ns.deathRecap and ns.deathRecap.last
    if not d then ns:Print("Nothing to show yet: you have not died this session."); return false end
    local okN, me = pcall(UnitName, "player")
    local okD, when = pcall(date, "%Y-%m-%d %H:%M")
    local text = ns.DeathExportText(d, (okN and Plain(me, "string")) and me or nil, (okD and type(when) == "string") and when or "")
    if ns.ShowTextWindow then ns:ShowTextWindow("Death log", text) end
    return text
end

------------------------------------------------------------------------------------------
-- 111. Cast watch (castWatch, off as it comes): enemy spells worth interrupting, from your own list
-- (/fgui castwatch Shadow Bolt Volley = kick it or step out of sight). When your target, focus or an enemy with a
-- nameplate begins one, its name and your note show in the middle of the screen with a sound. Where the game hides
-- a cast's name (boss fights), nothing can be compared, so nothing is said there.
------------------------------------------------------------------------------------------
-- "Spell name = note" -> name, note (or nil when there is no name)
function ns.CastWatchParse(text)
    text = Clean(text, 160)
    local name, note = text:match("^(.-)%s*=%s*(.*)$")
    name = Trim(name or text)
    if name == "" then return nil end
    note = Trim(note or "")
    return name:sub(1, 60), note ~= "" and note:sub(1, 80) or nil
end
function ns.CastWatchFind(list, name)
    if not Plain(name, "string") or type(list) ~= "table" then return nil end
    local low = name:lower()
    for i, e in ipairs(list) do
        if type(e) == "table" and type(e.name) == "string" and e.name:lower() == low then return e, i end
    end
    return nil
end
function ns.CastWatchUnit(unit)
    if not Plain(unit, "string") then return false end
    return unit == "target" or unit == "focus" or unit:match("^nameplate%d+$") ~= nil
end
local function CastList() return ns:SavedList("castWatch155", true) end
function ns:CastWatchCommand(text)
    local list = CastList()
    local raw = Trim(text)
    local verb, rest = raw:match("^(%S+)%s*(.*)$")
    verb = verb and verb:lower()
    if raw == "" then
        local lines = {}
        for _, e in ipairs(list) do lines[#lines + 1] = { left = e.name, right = e.note or "" } end
        ns:ShowList("CastWatch155", "Casts to interrupt", lines,
            "/fgui castwatch <spell> = <note> adds one; /fgui castwatch remove <spell> takes it off. Needs Cast watch on.", 420, 320)
        return #list
    end
    if verb == "remove" then
        local e, i = ns.CastWatchFind(list, Trim(rest))
        if not i then ns:Print("Cast watch: \"%s\" is not on the list.", Trim(rest)); return false end
        table.remove(list, i)
        ns:Print("Cast watch: removed \"%s\".", e.name)
        return true
    end
    local name, note = ns.CastWatchParse(raw)
    if not name then return false end
    local e = ns.CastWatchFind(list, name)
    if e then e.note = note
    elseif #list >= 60 then ns:Print("Cast watch: the list is full (60)."); return false
    else list[#list + 1] = { name = name, note = note } end
    ns:Print("Cast watch: \"%s\" added.", name)
    if not ns.db.castWatch then ns:Print("Switch on \"Cast watch\" in Combat for the warnings.") end
    return true
end
ns:NewModule("castWatch", function()
    local said = {}
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_CHANNEL_START" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Cast watch", function(_, event, unit)
        if not ns.CastWatchUnit(unit) or #CastList() == 0 then return end
        if not ns.Yes(UnitCanAttack("player", unit)) then return end
        local ok, name = pcall(event == "UNIT_SPELLCAST_START" and UnitCastingInfo or UnitChannelInfo, unit)
        if not ok or not Plain(name, "string") then return end           -- (hidden by the game: nothing to compare)
        local e = ns.CastWatchFind(CastList(), name)
        if not e then return end
        local now = GetTime()
        if said[e.name] and now - said[e.name] < 2 then return end
        said[e.name] = now
        local r, g, b = ns:Signal("warn")
        ns:Flash(format(ns:Tr("Interrupt: %s"), e.name) .. (e.note and (" - " .. e.note) or ""), r, g, b)
        if not (ns.PlayCombatCue and ns.PlayCombatCue("kick", true)) and PlaySound and SOUNDKIT then pcall(PlaySound, SOUNDKIT.RAID_WARNING or 8959, "Master") end
    end))
end)

------------------------------------------------------------------------------------------
-- 110. Your own frame's rim while monsters attack you (myAggroRim, off as it comes): only in a group, where it
-- means something. The warning color as you are about to pull them, the danger color with aggro; a tank's is the
-- good color. A threat the game hides in a fight shows nothing.
------------------------------------------------------------------------------------------
function ns.MyAggroTone(status, inGroup, tank)
    if not inGroup or not Plain(status) or status < 2 then return nil end
    if tank then return "good" end
    return status >= 3 and "bad" or "warn"
end
ns:NewModule("myAggroRim", function()
    local function Update()
        local f = ns.ufStarcutMain and ns.ufStarcutMain.player
        if type(f) ~= "table" or type(f.health) ~= "table" or not ns.FrameRim then return end
        local ok, s = pcall(UnitThreatSituation, "player")
        local tone = ns.MyAggroTone(ok and s or nil, ns.Yes(IsInGroup and IsInGroup()), ns.db.role == "TANK")
        if tone then
            local r, g, b = ns:Signal(tone)
            ns.FrameRim(f, f.health, "threat", r, g, b)
        else
            ns.FrameRim(f, f.health, "threat")
        end
        return tone
    end
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterUnitEvent, ev, "UNIT_THREAT_SITUATION_UPDATE", "player")
    for _, e in ipairs({ "PLAYER_REGEN_ENABLED", "GROUP_ROSTER_UPDATE" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Aggro rim", function() Update() end))
    ns.myAggroRimTest = { Update = Update }
end, nil, { "unitFrames" })

------------------------------------------------------------------------------------------
-- 108. A sound you choose (groupLowSoundPick) when someone in your party or raid falls low in a fight
-- (groupLowSound, off as it comes): once as they fall under a third of their health, again only after they are
-- back over half. Health the game hides (boss fights) is not read, so it stays quiet there.
------------------------------------------------------------------------------------------
ns.GROUP_LOW_SOUNDS = { cue = true, warning = true, bell = true, theme = true }
-- The sound to play: "file", path or "kit", id.
function ns.GroupLowSoundFor(pick, style)
    if pick == "warning" then return "kit", (SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959 end
    if pick == "bell" then return "kit", (SOUNDKIT and SOUNDKIT.ALARM_CLOCK_WARNING_3) or 12889 end
    if pick == "theme" then return "file", ns.MEDIA .. "sounds\\" .. (type(style) == "string" and style:lower() or "glass") .. "_warn.ogg" end
    return "file", ns.MEDIA .. "sounds\\cue_lowhealth.ogg"
end
function ns.PlayGroupLowSound()
    local pick = ns.db and ns.db.groupLowSoundPick
    local how, what = ns.GroupLowSoundFor(ns.GROUP_LOW_SOUNDS[pick] and pick or "cue", ns.style)
    if how == "kit" then return PlaySound and pcall(PlaySound, what, "Master") end
    return PlaySoundFile and pcall(PlaySoundFile, what, "Master")
end
function ns.GroupLowUnit(unit)
    if not Plain(unit, "string") then return false end
    return unit:match("^party%d$") ~= nil or unit:match("^raid%d+$") ~= nil
end
ns:NewModule("groupLowSound", function()
    local armed, last = {}, 0
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "UNIT_HEALTH", "PLAYER_REGEN_ENABLED" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Group low health sound", function(_, event, unit)
        if event == "PLAYER_REGEN_ENABLED" then armed = {}; return end
        if not ns.GroupLowUnit(unit) or not InCombatLockdown() then return end
        if ns.Yes(UnitIsUnit(unit, "player")) or ns.Yes(UnitIsDeadOrGhost(unit)) then return end
        local hp, max = UnitHealth(unit), UnitHealthMax(unit)
        if not (Plain(hp) and Plain(max)) or max <= 0 then return end
        local fire
        fire, armed[unit] = ns.CueLowHealthStep(hp / max, armed[unit])
        local now = GetTime()
        if fire and now - last >= 2 then last = now; ns.PlayGroupLowSound() end
    end))
end)

------------------------------------------------------------------------------------------
-- 117. Talent plan (/fgui talentplan): your own notes for the levels ahead ("12 Improved Rend"), kept for this
-- character and said in chat as you reach each level. A plan only: your talents are yours to choose in the game.
------------------------------------------------------------------------------------------
ns.TALENT_PLAN = { first = 10, last = 60 }
local function PlanStore()
    if type(ns.root) ~= "table" then return {} end
    if type(ns.root.talentPlan155) ~= "table" then ns.root.talentPlan155 = {} end
    local me = ns:CharKey()
    if type(ns.root.talentPlan155[me]) ~= "table" then ns.root.talentPlan155[me] = {} end
    return ns.root.talentPlan155[me]
end
ns.TalentPlanStore = PlanStore
-- "12 Improved Rend" -> 12, "Improved Rend"; "12" -> 12, "" (take it off); else nil
function ns.TalentPlanParse(text)
    local level, note = Trim(text):match("^(%d+)%s*(.*)$")
    level = tonumber(level or "")
    if not level or level < ns.TALENT_PLAN.first or level > ns.TALENT_PLAN.last then return nil end
    return level, Clean(note, 120)
end
function ns.TalentPlanLines(plan, level)
    local lines = {}
    for lv = ns.TALENT_PLAN.first, ns.TALENT_PLAN.last do
        local note = type(plan) == "table" and plan[lv]
        if type(note) == "string" and note ~= "" then
            local tone = (lv <= (level or 0)) and ns:ToneHex("dim") or (lv == (level or 0) + 1 and ns:AccentHex() or "")
            lines[#lines + 1] = { left = tone .. format(ns:Tr("Level %d"), lv) .. (tone ~= "" and "|r" or ""), right = note }
        end
    end
    return lines
end
function ns:TalentPlanCommand(text)
    local plan = PlanStore()
    local raw = Trim(text)
    if raw == "" then
        return ns:ShowList("TalentPlan155", "Your talent plan", ns.TalentPlanLines(plan, MyLevel()),
            "/fgui talentplan <level> <note> writes one; the level alone takes it off. Your next level is lit. A plan only: nothing is learned for you.", 440, 360)
    end
    if raw:lower() == "clear" then
        for k in pairs(plan) do plan[k] = nil end
        ns:Print("Talent plan cleared.")
        return true
    end
    local level, note = ns.TalentPlanParse(raw)
    if not level then ns:Print("Talent plan: start with a level from %d to %d, as /fgui talentplan 12 Improved Rend.", ns.TALENT_PLAN.first, ns.TALENT_PLAN.last); return false end
    if note == "" then plan[level] = nil; ns:Print("Talent plan: level %d taken off.", level)
    else plan[level] = note; ns:Print("Talent plan: level %d, %s.", level, note) end
    return true
end
do
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "PLAYER_LEVEL_UP")
    ev:SetScript("OnEvent", ns:Guard("Talent plan", function(_, _, level)
        if not Plain(level) or type(ns.root) ~= "table" or type(ns.root.talentPlan155) ~= "table" then return end
        local note = PlanStore()[level]
        if type(note) == "string" and note ~= "" then ns:Print("Your talent plan for level %d: %s", level, note) end
    end))
end

------------------------------------------------------------------------------------------
-- 118. Class guide (/fgui classguide [class]): one page for a class, written for WoW: Forever. What the class does,
-- its main abilities (the rotation helper's list, by the game's own names), its class quests from the built-in
-- guides of your faction, and the class tips (/fgui classtips) for every level.
------------------------------------------------------------------------------------------
ns.CLASS_GUIDE = {
    WARRIOR = { roles = "Tank or melee damage.", power = "Rage: it comes from hitting and being hit, and drains away out of a fight.",
                more = { "Three stances: Battle to open, Defensive with a shield to tank, Berserker (level 30 quest) for damage.", "No healing of your own: carry food, bandages and potions." } },
    PALADIN = { roles = "Healer, tank or melee damage.", power = "Mana.",
                more = { "Seals and Judgement are your damage; Blessings and Auras help the whole group.", "You can heal yourself between fights and bring the dead back." } },
    HUNTER = { roles = "Ranged damage, with a pet.", power = "Mana; arrows or bullets for every shot.",
               more = { "Tame your pet at level 10 and keep it fed: an unhappy pet deals less damage.", "Stay out of melee reach: Wing Clip and traps keep monsters away." } },
    ROGUE = { roles = "Melee damage.", power = "Energy, and combo points on your target spent by finishers.",
              more = { "Open from Stealth; keep poisons on your weapons from level 20.", "Sap, Gouge and Blind take monsters out of a fight; Vanish saves a bad pull." } },
    PRIEST = { roles = "Healer, or ranged damage in Shadowform.", power = "Mana.",
               more = { "Power Word: Fortitude for everyone and Shield on whoever takes the hits.", "A wand is your damage early on and costs no mana." } },
    SHAMAN = { roles = "Healer, melee damage or ranged damage.", power = "Mana.",
               more = { "Totems from your class quests: place them before a pull and stay near.", "Weapon imbues and shocks are your quick damage; Ghost Wolf from level 20." } },
    MAGE = { roles = "Ranged damage.", power = "Mana.",
             more = { "Conjure food and water, and frost spells to keep monsters away.", "Polymorph takes one monster out; Counterspell interrupts casters." } },
    WARLOCK = { roles = "Ranged damage, with a demon.", power = "Mana, Life Tap for more; soul shards for some spells.",
                more = { "Demons from class quests: Imp at 1, Voidwalker at 10, Succubus at 20, Felhunter at 30.", "Damage over time on several monsters at once; Drain Soul as one dies gives a shard." } },
    DRUID = { roles = "Healer, tank (Bear) or damage (Cat, or Moonkin at range).", power = "Mana; rage as a Bear, energy as a Cat.",
              more = { "Bear Form (level 10) and Aquatic Form (16) come from class quests; Cat Form (20) and Travel Form (30) from your trainer.", "Innervate and Rebirth help a group as much as any heal." } },
}
-- Class quest notes from guide steps ("[ROGUE] note Class quests: X (level 10)") -> { { name, level } } by level.
function ns.ClassGuideQuests(steps, class)
    local out, seen = {}, {}
    for _, s in ipairs(type(steps) == "table" and steps or {}) do
        if type(s) == "table" and s.kind == "note" and type(s.only) == "table" and s.only[class] and type(s.text) == "string" then
            local name, level = s.text:match("^Class quests: (.-) %(level (%d+)%)$")
            if name and not seen[name] then
                seen[name] = true
                out[#out + 1] = { name = name, level = tonumber(level) }
            end
        end
    end
    table.sort(out, function(a, b) if a.level ~= b.level then return a.level < b.level end return a.name < b.name end)
    return out
end
local questCache = {}
local function FactionQuests(class)
    if questCache[class] then return questCache[class] end
    local okF, faction = pcall(UnitFactionGroup, "player")
    faction = (okF and Plain(faction, "string")) and faction or nil
    local all, seen = {}, {}
    for _, g in pairs(type(ns.builtinGuides) == "table" and ns.builtinGuides or {}) do
        if type(g) == "table" and (not faction or rawget(g, "faction") == faction) then
            local okS, steps = pcall(function() return g.steps end)
            for _, q in ipairs(okS and ns.ClassGuideQuests(steps, class) or {}) do
                if not seen[q.name] then seen[q.name] = true; all[#all + 1] = q end
            end
        end
    end
    table.sort(all, function(a, b) if a.level ~= b.level then return a.level < b.level end return a.name < b.name end)
    questCache[class] = all
    return all
end
function ns.ClassGuideLines(class, level, quests, abilities)
    local g = ns.CLASS_GUIDE[class]
    local lines = {}
    if not g then return lines end
    local acc, dim = ns:AccentHex(), ns:ToneHex("dim")
    local function Head(text) if #lines > 0 then lines[#lines + 1] = { left = " " } end; lines[#lines + 1] = { left = acc .. ns:Tr(text) .. "|r" } end
    Head("What it does")
    lines[#lines + 1] = { left = ns:Tr(g.roles), wrap = true }
    lines[#lines + 1] = { left = ns:Tr(g.power), wrap = true }
    for _, t in ipairs(g.more) do lines[#lines + 1] = { left = ns:Tr(t), wrap = true } end
    if type(abilities) == "table" and #abilities > 0 then
        Head("Main abilities, most important first")
        for _, a in ipairs(abilities) do
            lines[#lines + 1] = { left = (a.known and "" or dim) .. a.name .. (a.known and "" or "|r"), right = a.known and ns:Tr("learned") or (dim .. ns:Tr("not yet") .. "|r") }
        end
    end
    if type(quests) == "table" and #quests > 0 then
        Head("Class quests on your way")
        for _, q in ipairs(quests) do
            local soon = q.level <= (level or 0)
            lines[#lines + 1] = { left = (soon and "" or dim) .. q.name .. (soon and "" or "|r"), right = format(ns:Tr("level %d"), q.level) }
        end
    end
    Head("Tips")
    for _, t in ipairs(ns.ClassTipsFor and ns.ClassTipsFor(class, level) or {}) do
        lines[#lines + 1] = { left = (t.here and "" or dim) .. format("%d-%d  ", t.from, t.to) .. ns:Tr(t.text) .. (t.here and "" or "|r"), wrap = true }
    end
    Head("More")
    lines[#lines + 1] = { left = ns:Tr("/fgui rotation: the rotation helper's list. /fgui talentplan: your talent notes. /fgui fights: your last fights."), wrap = true }
    return lines
end
function ns:ShowClassGuide(text)
    local want = Trim(text):upper():gsub("%s", "")
    local mine = MyClass()
    local class = want ~= "" and want or mine
    if not class or not ns.CLASS_GUIDE[class] then
        ns:Print("Class guide: no class called \"%s\". Try warrior, paladin, hunter, rogue, priest, shaman, mage, warlock or druid.", Trim(text))
        return false
    end
    local abilities = {}
    for _, e in ipairs(ns.ROTATION_DEFAULTS and ns.ROTATION_DEFAULTS[class] or {}) do
        local n = SpellName(e.id)
        if n then
            local dup = false
            for _, a in ipairs(abilities) do if a.name == n then dup = true end end
            if not dup then abilities[#abilities + 1] = { name = n, known = class == mine and KnownByName(n) or false } end
        end
    end
    local quests = InCombatLockdown() and {} or FactionQuests(class)       -- (the guides are read out of a fight only)
    local lines = ns.ClassGuideLines(class, class == mine and MyLevel() or 0, quests, abilities)
    local name = (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class]) or class
    ns:ShowList("ClassGuide155", format(ns:Tr("Class guide: %s"), name), lines,
        "Written for WoW: Forever. Ability names come from the game; nothing is done for you.", 500, 460, { rawTitle = true })
    return #lines
end

------------------------------------------------------------------------------------------
-- 119 and 120. Leaving town (leaveTownCheck, off as it comes): as you leave a resting place, one line in chat when
-- something your class needs is low: a hunter's arrows or bullets and pet food, a warlock's soul shards, a rogue's
-- poisons. At most once every ten minutes, never in a fight. Buying stays yours to do.
------------------------------------------------------------------------------------------
ns.LEAVE_TOWN = { ammo = 400, food = 10, shards = 3, poisons = 5, every = 600 }
ns.ROGUE_POISONS = { 6947, 6949, 6950, 8926, 8927, 8928, 2892, 2893, 8984, 8985, 20844, 3775, 3776, 5237, 6951, 9186, 10918, 10920, 10921, 10922 }
-- What is low: class, level, have = { ammo, food, pet, shards, poisons } (nil: unknown) -> { words }
function ns.LeaveTownNeeds(class, level, have)
    local out, L = {}, ns.LEAVE_TOWN
    have = type(have) == "table" and have or {}
    if class == "HUNTER" then
        if type(have.ammo) == "number" and have.ammo < L.ammo then out[#out + 1] = format(ns:Tr("arrows or bullets: %d"), have.ammo) end
        if have.pet and type(have.food) == "number" and have.food < L.food then
            out[#out + 1] = have.food == 0 and ns:Tr("no food your pet eats") or format(ns:Tr("pet food: %d"), have.food)
        end
    elseif class == "WARLOCK" then
        if type(have.shards) == "number" and have.shards < L.shards and (level or 0) >= 10 then out[#out + 1] = format(ns:Tr("soul shards: %d"), have.shards) end
    elseif class == "ROGUE" then
        if type(have.poisons) == "number" and have.poisons < L.poisons and (level or 0) >= 20 then out[#out + 1] = format(ns:Tr("poisons: %d"), have.poisons) end
    end
    return out
end
local function Count(id)
    local ok, n = pcall(C_Item.GetItemCount, id)
    return (ok and Plain(n)) and n or nil
end
local function Have(class)
    local have = {}
    if class == "HUNTER" then
        local ammo, kinds = 0, {}
        for bag = 0, 4 do
            local okN, slots = pcall(C_Container.GetContainerNumSlots, bag)
            for slot = 1, (okN and Plain(slots)) and slots or 0 do
                local ok, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
                local id = ok and type(info) == "table" and info.itemID
                if Plain(id) then
                    if kinds[id] == nil then
                        local okI, _, _, _, _, _, classID = pcall(C_Item.GetItemInfoInstant, id)
                        kinds[id] = (okI and Plain(classID)) and classID or false
                    end
                    if kinds[id] == 6 and Plain(info.stackCount) then ammo = ammo + info.stackCount end
                end
            end
        end
        have.ammo = ammo
        have.pet = ns.Yes(UnitExists("pet"))
        local food = ns.Goals14PetFood and ns.Goals14PetFood()
        if type(food) == "table" then
            local n = 0
            for _, f in ipairs(food) do n = n + (tonumber(f.n) or 0) end
            have.food = n
        end
    elseif class == "WARLOCK" then
        have.shards = Count(6265)
    elseif class == "ROGUE" then
        local n, known = 0, false
        for _, id in ipairs(ns.ROGUE_POISONS) do local c = Count(id); if c then known = true; n = n + c end end
        have.poisons = known and n or nil
    end
    return have
end
ns:NewModule("leaveTownCheck", function()
    local class = MyClass()
    if class ~= "HUNTER" and class ~= "WARLOCK" and class ~= "ROGUE" then return end
    local resting, lastSaid = ns.Yes(IsResting and IsResting()), nil
    local function Check()
        local now = ns.Yes(IsResting and IsResting())
        local left = resting and not now
        resting = now
        if not left or InCombatLockdown() or ns.Yes(UnitIsDeadOrGhost("player")) then return nil end
        if lastSaid and GetTime() - lastSaid < ns.LEAVE_TOWN.every then return nil end
        local need = ns.LeaveTownNeeds(class, MyLevel(), Have(class))
        if #need == 0 then return need end
        lastSaid = GetTime()
        ns:Print("Before you leave town: %s.", table.concat(need, ", "))
        return need
    end
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "PLAYER_UPDATE_RESTING")
    ev:SetScript("OnEvent", ns:Guard("Leaving town", function() Check() end))
    ns.leaveTownTest = { Check = Check, Have = Have, Set = function(v) resting = v; lastSaid = nil end }
end)
ns.FolderFileDone("extras", "CombatSecF155.lua")
