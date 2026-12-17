local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (15.0) Looking back at fights, section E of the 15.0 plan.
--   fightLog      (ideas 94 and 96) after each fight, your own damage and healing by ability and your interrupts,
--                 kept for the last ten fights (/fgui fights); interruptLine says in chat how your interrupts went
--   death replay  (idea 99) /fgui death replay: the last minute before your death, step by step
--   class tips    (idea 100) /fgui classtips: short tips for your class at your level, written for this game
-- This client keeps the combat log from add-ons, so the numbers are the game's own damage meter (C_DamageMeter),
-- read once the fight is over. A value the game still hides then is left out, never worked out.
------------------------------------------------------------------------------------------

local function Plain(v, kind)
    if Secret(v) or type(v) ~= (kind or "number") then return false end
    return type(v) ~= "number" or (v == v and math.abs(v) < math.huge)
end
local function Num(n)
    if type(BreakUpLargeNumbers) == "function" then local ok, s = pcall(BreakUpLargeNumbers, n); if ok and type(s) == "string" then return s end end
    return tostring(n)
end

------------------------------------------------------------------------------------------
-- 99. Death replay (/fgui death replay): what your own frame saw in the last minute before you died, oldest first,
-- one step at a time. A hit the game's own recap also lists (the same amount) says who or what dealt it and, where
-- the game keeps it, your health after it. Earlier and Later step through; any line jumps to that step.
------------------------------------------------------------------------------------------
-- d: the recap of a death (Raid.lua). -> steps, oldest first: { ago, kind, amount, crit, school, source, spell, hp }
function ns.DeathReplaySteps(d)
    local steps = {}
    if type(d) ~= "table" or type(d.at) ~= "number" then return steps end
    local game, used = type(d.allHits) == "table" and d.allHits or {}, {}
    for _, e in ipairs(type(d.replay) == "table" and d.replay or {}) do
        local s = { ago = math.max(0, d.at - (tonumber(e.t) or d.at)), kind = e.kind, amount = e.amount, crit = e.crit, school = e.school }
        if e.kind == "Hit" and Plain(e.amount) then
            for i, h in ipairs(game) do
                if not used[i] and Plain(h.amount) and h.amount == e.amount then
                    used[i] = true
                    s.source, s.spell, s.hp = h.source, h.spell, h.hp
                    break
                end
            end
        end
        steps[#steps + 1] = s
    end
    if #steps == 0 then                                         -- (nothing seen by your frame: the game's own list)
        for i = #game, 1, -1 do
            local h = game[i]
            steps[#steps + 1] = { ago = h.ago, kind = "Hit", amount = h.amount, crit = h.crit, school = h.school, source = h.source, spell = h.spell, hp = h.hp }
        end
    end
    return steps
end
local function StepWords(s)
    local what = ns:Tr(s.kind or "Hit")
    if s.spell then what = what .. ": " .. s.spell end
    if s.source then what = format(ns:Tr("%s from %s"), what, s.source) end
    if s.school then what = what .. " (" .. s.school .. ")" end
    if s.crit then what = what .. " |cffffd100" .. ns:Tr("critical") .. "|r" end
    return what
end
local function Amount(line, amount)
    if Secret(amount) then line.secretRight, line.hasSecret = amount, true
    elseif Plain(amount) and amount > 0 then line.right = Num(amount) end
    return line
end
function ns.DeathReplayLines(steps, at, maxHealth, go)
    local lines = {}
    local n = #steps
    if n == 0 then return { { left = ns:Tr("Nothing was seen in the last minute before your death.") } } end
    at = math.max(1, math.min(n, at or n))
    local s = steps[at]
    lines[#lines + 1] = { left = ns:AccentHex() .. format(ns:Tr("Step %d of %d"), at, n) .. "|r",
                          right = type(s.ago) == "number" and format(ns:Tr("%.1fs before death"), s.ago) or "" }
    local detail = Amount({ left = StepWords(s), color = (s.kind == "Heal") and { 0.4, 1, 0.5 } or { 1, 0.8, 0.75 } }, s.amount)
    lines[#lines + 1] = detail
    if Plain(s.hp) and Plain(maxHealth) and maxHealth > 0 then
        local share = math.max(0, math.min(1, s.hp / maxHealth))
        lines[#lines + 1] = { left = format(ns:Tr("Health after it: %d%%"), math.floor(share * 100 + 0.5)), bar = share }
    end
    if go then
        lines[#lines + 1] = { left = (at > 1 and "" or ns:ToneHex("dim")) .. "< " .. ns:Tr("Earlier"), action = true, click = at > 1 and function() go(at - 1) end or nil }
        lines[#lines + 1] = { left = (at < n and "" or ns:ToneHex("dim")) .. ns:Tr("Later") .. " >", action = true, click = at < n and function() go(at + 1) end or nil }
    end
    lines[#lines + 1] = { left = " " }
    for i, e in ipairs(steps) do
        local mark = (i == at) and (ns:AccentHex() .. "> ") or "   "
        local line = Amount({ left = mark .. (type(e.ago) == "number" and format("-%.1fs  ", e.ago) or "") .. StepWords(e) .. ((i == at) and "|r" or ""),
                              color = (e.kind == "Heal") and { 0.4, 1, 0.5 } or nil }, e.amount)
        if go then line.click = function() go(i) end end
        lines[#lines + 1] = line
    end
    return lines
end
function ns:ShowDeathReplay(at)
    local d = ns.deathRecap and ns.deathRecap.last
    if not d then ns:Print("Nothing to show yet: you have not died this session."); return false end
    local steps = ns.DeathReplaySteps(d)
    local function Go(i)
        ns:ShowList("DeathReplay15", "The last minute", ns.DeathReplayLines(steps, i, d.maxHealth, Go),
            "Step by step, oldest first, from what your own frame saw. Click a line to go to it.", 460, 420)
    end
    Go(at or 1)
    return #steps
end

------------------------------------------------------------------------------------------
-- 100. Class tips (/fgui classtips): a few short tips for your class at your level, written for this game's world
-- (level 60 at the most, the old talents, trainers and class quests). Other levels' tips are under them, dimmed.
------------------------------------------------------------------------------------------
ns.CLASS_TIPS = {
    WARRIOR = {
        { 1, 19, "Keep Battle Shout up and open with Charge: the rage it gives starts the fight.", "Rend lasts long enough to matter on anything that lives more than a few seconds; skip it on quick kills." },
        { 20, 39, "Learn Defensive Stance at level 10 from the class quest and use it with a shield when two or more monsters hit you.", "Overpower lights up after a dodge: it is cheap and hits hard, so press it whenever it shows." },
        { 40, 60, "Whirlwind (Arms) or Bloodthirst (Fury) are worth building toward; Execute from 20% health spends your spare rage well.", "Carry a stack of healing potions and bandages: a warrior has no healing of their own." },
    },
    PALADIN = {
        { 1, 19, "Seal of Righteousness and Judgement on cooldown is your steady damage; keep a Blessing on yourself.", "You can heal yourself between fights instead of eating: Holy Light costs only mana." },
        { 20, 39, "Seal of the Crusader then Judgement, then Seal of Command or Righteousness, is a strong opening.", "Divine Protection (later Divine Shield) saves a fight gone wrong; Hearthstone afterwards if needed." },
        { 40, 60, "In groups, give each class the Blessing it wants most: Might for melee, Wisdom for casters, Kings if you have it.", "Learn your class mount quest at level 40: it is far cheaper than buying a horse." },
    },
    HUNTER = {
        { 1, 19, "Tame your first pet at level 10 from the class quest; keep it fed so it stays happy and deals full damage.", "Stay at range: Arcane Shot and Serpent Sting from afar, and let the pet hold the monster." },
        { 20, 39, "Learn Feign Death at 30 and Aspect of the Cheetah at 20; buy arrows or bullets in stacks before you leave town.", "Beast Training lets your pet learn new ranks: tame a monster that knows one, then teach it back." },
        { 40, 60, "Multi-Shot and Volley clear groups; Freezing Trap holds one monster out of the fight.", "Keep your quiver full and your pet's food in a bag of its own." },
    },
    ROGUE = {
        { 1, 19, "Open from Stealth with Ambush (dagger) or Cheap Shot, build five combo points and finish with Eviscerate.", "Pick Pocket humanoids before you open: the coin adds up." },
        { 20, 39, "Learn poisons at level 20 from the class quest and keep them on both weapons.", "Sap a second monster before you fight the first, and Gouge to bandage mid-fight." },
        { 40, 60, "Slice and Dice before Eviscerate raises your damage in longer fights.", "Vanish and Sprint get you out of a pull gone wrong; keep Flash Powder for Vanish." },
    },
    PRIEST = {
        { 1, 19, "Wand between spells once you have one: it costs no mana and is most of your damage early on.", "Power Word: Shield before a pull takes the first hits; Renew keeps you topped up while you fight." },
        { 20, 39, "Drink between fights and stay out of the five-second rule: mana comes back much faster when you have not cast for five seconds.", "Mind Blast and Shadow Word: Pain open a fight; Psychic Scream is your way out." },
        { 40, 60, "In groups, keep Power Word: Fortitude on everyone and Fear Ward on the tank where your race has it.", "Use the lowest rank of a heal that does the job: it costs far less mana." },
    },
    SHAMAN = {
        { 1, 19, "Get your Earth totem at level 4 and Fire at 10 from the class quests; drop Stoneskin or Strength of Earth before a pull.", "Lightning Bolt to open, then Earth Shock to finish or to interrupt a caster." },
        { 20, 39, "Keep a weapon imbue on (Rockbiter, then Windfury or Flametongue) and walk back to your totems: they reach only so far.", "Ghost Wolf at 20 makes the road shorter between quests." },
        { 40, 60, "Mana Spring and Windfury totems are what groups want from you; Tremor totem stops fear.", "Carry the four totems and your reagents (Ankh) in your bags at all times." },
    },
    MAGE = {
        { 1, 19, "Conjure water and food before you go: it saves your gold and your time.", "Frostbolt slows; step back while the monster walks to you and cast again." },
        { 20, 39, "Frost Nova and step away, then cast: the monster can't reach you while it is frozen.", "Learn the teleports and portals to the capitals: other players will pay for a portal." },
        { 40, 60, "Polymorph one monster before a pull and fight the rest; Evocation refills your mana.", "Arcane Intellect on the group and Remove Lesser Curse on curses keep a dungeon running." },
    },
    WARLOCK = {
        { 1, 19, "Your Imp comes at level 1 and the Voidwalker at 10 from the class quest: let the Voidwalker take the hits.", "Corruption and Curse of Agony on everything; Life Tap turns spare health into mana." },
        { 20, 39, "Drain Soul as a monster dies gives a Soul Shard: keep a few for Healthstones and Soulstone.", "Fear sends a monster running; Death Coil (40) and Howl of Terror help when many come." },
        { 40, 60, "Summon your mount from the class quest at level 40; the Succubus and Felhunter come from their own quests.", "Keep a Soulstone on a healer in groups." },
    },
    DRUID = {
        { 1, 19, "Moonfire and Wrath from range, Healing Touch and Rejuvenation between fights.", "Bear Form from the class quest at level 10 is your shield when a fight turns." },
        { 20, 39, "Cat Form at 20: open with Prowl and Ravage, build combo points and finish with Ferocious Bite.", "Travel Form at 30 and Aquatic Form from its quest save a lot of walking." },
        { 40, 60, "You can tank, heal or deal damage: tell the group which one you will do before the pull.", "Innervate on a healer short of mana, and Rebirth on a fallen one in a fight." },
    },
}
-- The tips for a class at a level: those for the level first, then the others. -> { { text, here } ... }
function ns.ClassTipsFor(class, level)
    local out = {}
    local bands = ns.CLASS_TIPS[class]
    if type(bands) ~= "table" then return out end
    level = tonumber(level) or 1
    for pass = 1, 2 do
        for _, band in ipairs(bands) do
            local here = level >= band[1] and level <= band[2]
            if (pass == 1) == here then
                for i = 3, #band do out[#out + 1] = { text = band[i], here = here, from = band[1], to = band[2] } end
            end
        end
    end
    return out
end
function ns:ShowClassTips(text)
    local want = ns.Trim and ns.Trim(text or ""):upper():gsub("%s", "") or ""
    local _, class = UnitClass("player")
    if want ~= "" then
        if not ns.CLASS_TIPS[want] then ns:Print("Class tips: no class called \"%s\". Try warrior, paladin, hunter, rogue, priest, shaman, mage, warlock or druid.", text); return false end
        class = want
    end
    local okL, level = pcall(UnitLevel, "player")
    level = (okL and Plain(level)) and level or 1
    local lines, band = {}, nil
    for _, t in ipairs(ns.ClassTipsFor(class, level)) do
        local key = t.from .. "-" .. t.to
        if key ~= band then
            band = key
            if #lines > 0 then lines[#lines + 1] = { left = " " } end
            lines[#lines + 1] = { left = (t.here and ns:AccentHex() or ns:ToneHex("dim")) .. format(ns:Tr("Levels %d to %d"), t.from, t.to) .. "|r" }
        end
        lines[#lines + 1] = { left = (t.here and "" or ns:ToneHex("dim")) .. ns:Tr(t.text) .. (t.here and "" or "|r"), wrap = true }
    end
    local name = (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class]) or class
    ns:ShowList("ClassTips15", format(ns:Tr("Tips for a %s"), name), lines, "Your level's tips first. Written for this game; nothing is done for you.", 480, 400, { rawTitle = true })
    return #lines
end
