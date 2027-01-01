local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
------------------------------------------------------------------------------------------
-- (15.5) Levelling and the route, part two (ideas 30, 33, 36, 37, 39, 40):
--   * Quest items (30; /fgui guide items): for each item still to collect in your log, the monsters that drop it, the
--     nearest place they stand, and about how many kills it takes: at the rate you have looted it so far (kills
--     counted while you are where they drop, while the planner is loaded), else a guess of one in two.
--   * Riding savings (33; /fgui guide riding): what riding and a mount cost at level 40, what to put aside each level
--     until then, and how much to have at each level on the way.
--   * Levelling diary (36; /fgui guide diary [note <words>]): a line for each day played: time, levels, quests,
--     deaths, the best zone, the levels you reached and where, and your own notes; Copy as text.
--   * Careful mode (37; ns.db.plannerCareful, the planner window, off as it comes): before you pull, a warning in the
--     middle of the screen when you target an elite, a monster three or more levels above you, a skull, or anything
--     while your health is low; switching it on raises the Safety slider. Patrols: the game and Questie don't say
--     where they walk, so there is no warning for them.
--   * The other faction (39; /fgui guide otherfaction): for a second character there, the built-in guides' zones
--     level by level, the shared zones where this character has levelled and at what pace, and what carries over.
--   * Level 60 checklist (40; /fgui guide cap): talents, riding, professions, reputations worth starting, gear and
--     gold, each ticked when done, each with the page that helps.
-- Advice only: nothing here buys, trains, attacks or travels for you.
------------------------------------------------------------------------------------------
local format, floor, max, min, ceil = string.format, math.floor, math.max, math.min, math.ceil
local ipairs, pairs, type, tonumber, tostring, pcall = ipairs, pairs, type, tonumber, tostring, pcall

local Num = ns.PlannerReadNumber
local function Clean(s)
    if type(s) ~= "string" or ns:IsSecret(s) then return nil end
    s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("[|\r\n]", " "):gsub("^%s+", ""):gsub("%s+$", "")
    return s ~= "" and s or nil
end
local function Read(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, ...)
    return ok and Num(v) or nil
end
local function Rec(create) return ns.PlannerCharRecord and ns.PlannerCharRecord(create) or nil end
local function Zone(map) return map and ns.PlannerMapName and ns.PlannerMapName(map) or "?" end
local function ZoneOf(map, x, y)
    map = tonumber(map)
    if not map then return nil end
    local z = ns.PlannerZoneAt and ns.PlannerZoneAt(map, x, y)
    if z then return z end
    local chain = ns.PlannerZoneMaps and ns.PlannerZoneMaps(map) or { map }
    return chain[#chain]
end
local function Big(n)
    n = floor((tonumber(n) or 0) + 0.5)
    local ok, text = pcall(BreakUpLargeNumbers or tostring, n)
    return (ok and type(text) == "string") and text or tostring(n)
end
local function Span(s) return ns.PlannerLvSpan and ns.PlannerLvSpan(s) or format("%d min", floor((tonumber(s) or 0) / 60)) end
local function Here()
    if not ns.GuideHere then return nil end
    local ok, map, x, y = pcall(ns.GuideHere)
    if not ok or not (Num(map) and Num(x) and Num(y)) then return nil end
    return { map = map, x = x, y = y }
end
local function Point(name, spot)
    if type(spot) == "table" and ns.SetWaypoint then pcall(ns.SetWaypoint, ns, tonumber(spot.x) or 0, tonumber(spot.y) or 0, name, tonumber(spot.map), true) end
end
local function Yards(a, b)
    if not (ns.PlannerWorldPos and type(a) == "table" and type(b) == "table") then return math.huge end
    local ca, ax, ay = ns.PlannerWorldPos(a.map, a.x, a.y)
    local cb, bx, by = ns.PlannerWorldPos(b.map, b.x, b.y)
    if not ca or ca ~= cb then return math.huge end
    return ((ax - bx) ^ 2 + (ay - by) ^ 2) ^ 0.5
end
local function Fighting() return InCombatLockdown ~= nil and InCombatLockdown() == true end
local function Tool(word, rest)                     -- (a /fgui command of the main add-on, by its word)
    local f = type(ns.toolCommands) == "table" and ns.toolCommands[word]
    if type(f) == "function" then pcall(f, rest or "") end
end
local function Done(yes) return yes and (ns:SignalHex("good") .. ns:Tr("done") .. "|r") or (ns:SignalHex("warn") .. ns:Tr("to do") .. "|r") end

------------------------------------------------------------------------------------------
-- 30: quest items, who drops them and about how many kills
------------------------------------------------------------------------------------------
ns.PLANNER_DROP_GUESS = 0.5             -- one in two: the guess until your own loot says otherwise
ns.PLANNER_DROP_MIN_KILLS = 5           -- kills counted before your own rate is used

-- Kills for `left` more items at the rate you have seen (got items in kills kills), else the guess.
-- Returns kills, rate, measured.
function ns.PlannerDropKills(left, kills, got)
    left = tonumber(left) or 0
    if left <= 0 then return 0, nil, false end
    kills, got = tonumber(kills) or 0, tonumber(got) or 0
    local rate, measured = ns.PLANNER_DROP_GUESS, false
    if kills >= ns.PLANNER_DROP_MIN_KILLS and got > 0 then rate, measured = min(1, got / kills), true end
    return ceil(left / rate - 1e-9), rate, measured
end
-- An item objective's words ("Gnoll Paw: 3/8") without its count: the item's name.
function ns.PlannerDropItemName(text)
    text = Clean(text)
    if not text then return nil end
    local name = text:gsub("%s*:?%s*%d+%s*/%s*%d+%s*$", ""):gsub("^%s*%d+%s*/%s*%d+%s*", "")
    return name ~= "" and name or nil
end
-- The game's item objectives of a quest in your log that are not finished: { { i, name, have, need } }.
local function ItemObjectives(id)
    local QL = C_QuestLog
    if type(QL) ~= "table" or type(QL.GetQuestObjectives) ~= "function" then return {} end
    local ok, list = pcall(QL.GetQuestObjectives, id)
    local out = {}
    if not ok or type(list) ~= "table" or ns:IsSecret(list) then return out end
    for i, o in ipairs(list) do
        if type(o) == "table" and not ns:IsSecret(o.type) and o.type == "item" then
            local have, need = Num(o.numFulfilled), Num(o.numRequired)
            if have and need and need > 0 and have < need then
                out[#out + 1] = { i = i, name = ns.PlannerDropItemName(o.text), have = have, need = need }
            end
        end
    end
    return out
end
local targetCache = {}                  -- quest -> its Questie targets (false: none), this session
local function Targets(id)
    if targetCache[id] == nil then
        local t = ns.PlannerQuestTargets and ns.PlannerQuestTargets(id)
        targetCache[id] = type(t) == "table" and t or false
    end
    return targetCache[id] or nil
end
-- Who drops an item: the Questie item target whose name is the objective's, its spawns grouped by monster.
-- Returns { { name, spots = { { map, x, y } } } }.
function ns.PlannerDropDroppers(targets, itemName)
    local out = {}
    if type(targets) ~= "table" or type(itemName) ~= "string" then return out end
    local want = itemName:lower()
    for _, t in ipairs(targets) do
        local tn = type(t) == "table" and t.kind == "item" and type(t.name) == "string" and t.name:lower() or nil
        if tn and (tn == want or want:find(tn, 1, true)) then
            local by = {}
            for _, s in ipairs(type(t.spawns) == "table" and t.spawns or {}) do
                local who = type(s.name) == "string" and s.name or "?"
                if not by[who] then by[who] = { name = who, spots = {} }; out[#out + 1] = by[who] end
                if #by[who].spots < 200 then by[who].spots[#by[who].spots + 1] = { map = s.map, x = s.x, y = s.y } end
            end
            break
        end
    end
    return out
end
-- Tracking: rec.drops155["quest:objective"] = { k = kills, g = items got, n = items had at the last look }.
local active = {}                       -- keys whose droppers stand in the zone you are in (kills count for them)
local function DropBook(create)
    local r = Rec(create)
    if not r then return nil end
    if type(r.drops155) ~= "table" then
        if not create then return nil end
        r.drops155 = {}
    end
    return r.drops155
end
-- One look at the log: items gained since the last look, the objectives in this zone, and the rest forgotten.
function ns.PlannerDropRefresh()
    if Fighting() then return false end
    local logq = ns.PlannerLvLogQuests and ns.PlannerLvLogQuests() or {}
    local book = DropBook(#logq > 0)
    if not book then return false end
    local here = Here()
    local hereZone = here and ZoneOf(here.map, here.x, here.y)
    local keep = {}
    active = {}
    for _, q in ipairs(logq) do
        for _, o in ipairs(ItemObjectives(q.id)) do
            local key = tostring(q.id) .. ":" .. tostring(o.i)
            keep[key] = true
            local e = type(book[key]) == "table" and book[key] or { k = 0, g = 0 }
            if tonumber(e.n) and o.have > e.n then e.g = (tonumber(e.g) or 0) + (o.have - e.n) end
            e.n = o.have
            book[key] = e
            if hereZone and o.name then
                for _, d in ipairs(ns.PlannerDropDroppers(Targets(q.id), o.name)) do
                    for _, s in ipairs(d.spots) do
                        if s.map == here.map or ZoneOf(s.map, s.x, s.y) == hereZone then active[key] = true; break end
                    end
                    if active[key] then break end
                end
            end
        end
    end
    for key in pairs(book) do if not keep[key] then book[key] = nil end end
    return true
end
function ns.PlannerDropKill()
    local book = next(active) and DropBook(false)
    if not book then return end
    for key in pairs(active) do
        local e = book[key]
        if type(e) == "table" then e.k = (tonumber(e.k) or 0) + 1 end
    end
end
do
    local ev, pending = CreateFrame("Frame"), false
    for _, e in ipairs({ "QUEST_LOG_UPDATE", "ZONE_CHANGED_NEW_AREA", "CHAT_MSG_COMBAT_XP_GAIN", "PLAYER_REGEN_ENABLED" }) do pcall(ev.RegisterEvent, ev, e) end
    local refresh = ns:Guard("Planner quest items", function() pending = false; ns.PlannerDropRefresh() end)
    ev:SetScript("OnEvent", ns:Guard("Planner quest items", function(_, event)
        if event == "CHAT_MSG_COMBAT_XP_GAIN" then ns.PlannerDropKill(); return end   -- (one per kill: only counted, never read)
        if pending then return end
        pending = true
        if not (C_Timer and C_Timer.After and pcall(C_Timer.After, 1, refresh)) then refresh() end
    end))
end
local function ItemsWork()
    ns.PlannerDropRefresh()
    local book = DropBook(false) or {}
    local here = Here()
    local out = {}
    for _, q in ipairs(ns.PlannerLvLogQuests and ns.PlannerLvLogQuests() or {}) do
        ns.PlannerYield()
        for _, o in ipairs(ItemObjectives(q.id)) do
            local e = book[tostring(q.id) .. ":" .. tostring(o.i)] or {}
            local kills, rate, measured = ns.PlannerDropKills(o.need - o.have, e.k, e.g)
            local droppers = {}
            for _, d in ipairs(o.name and ns.PlannerDropDroppers(Targets(q.id), o.name) or {}) do
                local best, bestD
                for _, s in ipairs(d.spots) do
                    local yd = here and Yards(here, s) or math.huge
                    if not best or yd < bestD then best, bestD = s, yd end
                end
                droppers[#droppers + 1] = { name = d.name, spot = best, yards = bestD }
            end
            table.sort(droppers, function(a, b) return (a.yards or math.huge) < (b.yards or math.huge) end)
            out[#out + 1] = { quest = q.name, item = o.name or "?", have = o.have, need = o.need, kills = kills, rate = rate, measured = measured,
                seen = tonumber(e.k) or 0, droppers = droppers }
        end
    end
    return out
end
function ns.PlannerItemsLines(list)
    if type(list) ~= "table" then return { { left = ns:Tr("The planner can't work this out just now."), tone = "dim" } } end
    if #list == 0 then return { { left = ns:Tr("No quest in your log asks for items you still need."), tone = "good" } } end
    local lines = {}
    for _, e in ipairs(list) do
        lines[#lines + 1] = { left = ns:AccentHex() .. format("%s: %s", e.quest, e.item) .. "|r", right = format("%d/%d", e.have, e.need), wrap = true }
        local how = e.measured and format(ns:Tr("About %d kills (you get one in %d)"), e.kills, max(1, floor(1 / e.rate + 0.5)))
            or format(ns:Tr("About %d kills (a guess: one in two until you have looted some)"), e.kills)
        lines[#lines + 1] = { left = how, tone = "dim", indent = 14, wrap = true }
        if #e.droppers == 0 then
            lines[#lines + 1] = { left = ns:Tr("Questie does not say who drops it."), tone = "faint", indent = 14 }
        end
        for i, d in ipairs(e.droppers) do
            if i > 3 then break end
            local spot = d.spot
            lines[#lines + 1] = { left = d.name, right = spot and format("%s %d, %d", Zone(spot.map), floor(tonumber(spot.x) or 0), floor(tonumber(spot.y) or 0)) or nil,
                indent = 14, click = function() Point(d.name, spot) end }
        end
    end
    lines[#lines + 1] = { left = ns:Tr("Click a monster to point the arrow at the nearest place it stands."), tone = "faint" }
    return lines
end
local ITEMS = { key = "PlanItems155", title = "Quest items", note = "The items your quests still ask for, who drops them, and about how many kills.",
    work = ItemsWork, lines = function(r) return ns.PlannerItemsLines(r) end, keep = 0, width = 540, height = 400 }
function ns:PlannerItemsPage() return ns.PlannerLvPage(ITEMS, true) end
ns.GuideRegisterCommand("items", function() return ns:PlannerItemsPage() and true or false end)

------------------------------------------------------------------------------------------
-- 33: saving for riding
------------------------------------------------------------------------------------------
local NO_VENDOR_MOUNT = { PALADIN = true, WARLOCK = true }       -- (their mount comes from a class quest)
-- The plan: { need, short, levels, perLevel, steps = { { level, have } } }. need: copper riding (and the mount) costs.
function ns.PlannerRidingSavings(level, money, need, atLevel)
    level, money, need, atLevel = tonumber(level) or 1, tonumber(money) or 0, tonumber(need) or 0, tonumber(atLevel) or 40
    local out = { need = need, short = max(0, need - money), levels = max(0, atLevel - level), steps = {} }
    if out.short <= 0 or out.levels <= 0 then return out end
    out.perLevel = ceil(out.short / out.levels)
    local every = out.levels > 10 and 2 or 1
    for l = level + every, atLevel, every do
        out.steps[#out.steps + 1] = { level = l, have = min(need, money + out.perLevel * (l - level)) }
    end
    if out.steps[#out.steps] and out.steps[#out.steps].level ~= atLevel then out.steps[#out.steps + 1] = { level = atLevel, have = need } end
    return out
end
function ns.PlannerRidingLines()
    local level = Read(UnitLevel, "player")
    local money = Read(GetMoney)
    local atLevel = ns.PLANNER_RIDING_LEVEL or 40
    if ns.PlannerRidingKnown and ns.PlannerRidingKnown(ns.PlannerProfessions and ns.PlannerProfessions() or nil) == true then
        return { { left = ns:Tr("You ride already."), tone = "good" } }
    end
    if not (level and money) then return { { left = ns:Tr("The game can't say your level or gold just now."), tone = "dim" } } end
    local class = ns.PlannerClassToken and ns.PlannerClassToken()
    local mount = not (class and NO_VENDOR_MOUNT[class])
    local need = (ns.PLANNER_RIDING_COPPER or 0) + (mount and (ns.PLANNER_MOUNT_COPPER or 0) or 0)
    local p = ns.PlannerRidingSavings(level, money, need, atLevel)
    local lines = {}
    lines[#lines + 1] = { left = mount and format(ns:Tr("Riding at level %d: %s, with a mount from the vendor"), atLevel, ns.PlannerGoldText(need))
        or format(ns:Tr("Riding at level %d: %s (your mount comes from a class quest)"), atLevel, ns.PlannerGoldText(need)), wrap = true }
    lines[#lines + 1] = { left = format(ns:Tr("You have %s."), ns.PlannerGoldText(money)), tone = "dim" }
    if p.short <= 0 then
        lines[#lines + 1] = { left = level >= atLevel and ns:Tr("You can afford it now: visit the riding trainer.") or ns:Tr("You have enough already: keep it until then."), tone = "good" }
        return lines
    end
    if p.levels <= 0 then
        lines[#lines + 1] = { left = format(ns:Tr("%s still to find."), ns.PlannerGoldText(p.short)), tone = "warn" }
    else
        lines[#lines + 1] = { left = format(ns:Tr("Put aside about %s each level until level %d."), ns.PlannerGoldText(p.perLevel), atLevel), tone = "warn", wrap = true }
        for _, s in ipairs(p.steps) do
            lines[#lines + 1] = { left = format(ns:Tr("Level %d"), s.level), right = format(ns:Tr("have %s"), ns.PlannerGoldText(s.have)), indent = 14 }
        end
    end
    local eta = ns.PlannerRidingETA and ns.PlannerRidingETA(p.short)
    if eta then lines[#lines + 1] = { left = format(ns:Tr("At your saving rate: %s"), eta), tone = "dim", wrap = true } end
    lines[#lines + 1] = { left = ns:Tr("Ways to make gold"), action = true, click = function() if ns.GoldOpen then ns:GoldOpen() end end }
    return lines
end
function ns:PlannerRidingPage()
    return ns:ShowList("PlanRiding155", "Saving for riding", ns.PlannerRidingLines(), "What to put aside each level so riding is paid for on time.", 460, 380)
end
ns.GuideRegisterCommand("riding", function() return ns:PlannerRidingPage() and true or false end)

------------------------------------------------------------------------------------------
-- 36: the levelling diary (the day book: PlannerDays15.lua)
------------------------------------------------------------------------------------------
ns.PLANNER_DIARY_DAYS = 14              -- days shown
ns.PLANNER_DIARY_NOTES = 5              -- your own notes a day, at most
ns.PLANNER_DIARY_NOTE_LEN = 120

function ns.PlannerDiaryDate(day)
    day = tonumber(day) or 0
    return format("%04d-%02d-%02d", floor(day / 10000), floor(day / 100) % 100, day % 100)
end
-- The days to show, newest first: { { day, s, xp, lv, q, d, m, notes, best = { map, xph } } }.
function ns.PlannerDiaryDays(days, keep)
    local out = {}
    if type(days) ~= "table" then return out end
    for day, d in pairs(days) do
        if type(day) == "number" and type(d) == "table" and ((tonumber(d.s) or 0) > 0 or (tonumber(d.xp) or 0) > 0 or type(d.notes) == "table") then
            local best
            for map, z in pairs(type(d.z) == "table" and d.z or {}) do
                local s, xp = type(z) == "table" and tonumber(z[1]) or 0, type(z) == "table" and tonumber(z[2]) or 0
                if s >= 300 and xp > 0 then
                    local xph = xp * 3600 / s
                    if not best or xph > best.xph then best = { map = map, xph = xph } end
                end
            end
            out[#out + 1] = { day = day, s = tonumber(d.s) or 0, xp = tonumber(d.xp) or 0, lv = tonumber(d.lv) or 0, q = tonumber(d.q) or 0,
                d = tonumber(d.d) or 0, m = type(d.m) == "table" and d.m or {}, notes = type(d.notes) == "table" and d.notes or {}, best = best }
        end
    end
    table.sort(out, function(a, b) return a.day > b.day end)
    while #out > (tonumber(keep) or ns.PLANNER_DIARY_DAYS) do out[#out] = nil end
    return out
end
-- One day's summary line: "2 h 10 min, 2 levels, 18 quests, 1 death".
function ns.PlannerDiarySummary(e)
    local bits = { Span(e.s) }
    if e.lv > 0 then bits[#bits + 1] = format(ns:TrN(e.lv, "%d level", "%d levels"), e.lv) end
    if e.q > 0 then bits[#bits + 1] = format(ns:TrN(e.q, "%d quest", "%d quests"), e.q) end
    if e.d > 0 then bits[#bits + 1] = format(ns:TrN(e.d, "%d death", "%d deaths"), e.d) end
    return table.concat(bits, ", ")
end
function ns.PlannerDiaryMoments(e, mapName)
    local out = {}
    if e.best then out[#out + 1] = format(ns:Tr("Best zone: %s, %s xp an hour"), mapName(e.best.map) or "?", Big(e.best.xph)) end
    for _, m in ipairs(e.m) do
        if type(m) == "table" and tonumber(m[1]) then
            out[#out + 1] = m[2] and format(ns:Tr("Level %d in %s"), m[1], mapName(m[2]) or "?") or format(ns:Tr("Level %d"), m[1])
        end
    end
    for _, n in ipairs(e.notes) do if type(n) == "string" then out[#out + 1] = "\"" .. n .. "\"" end end
    return out
end
function ns.PlannerDiaryText(entries, mapName)
    local out = { ns:Tr("Levelling diary") }
    for _, e in ipairs(entries) do
        out[#out + 1] = ""
        out[#out + 1] = ns.PlannerDiaryDate(e.day) .. ": " .. ns.PlannerDiarySummary(e)
        for _, m in ipairs(ns.PlannerDiaryMoments(e, mapName)) do out[#out + 1] = "  " .. m end
    end
    return table.concat(out, "\n")
end
local function ZoneName(map) return Zone(map) end
function ns.PlannerDiaryLines(entries)
    if #entries == 0 then return { { left = ns:Tr("Nothing written yet: the diary fills as you play."), tone = "dim" } } end
    local lines = {}
    for _, e in ipairs(entries) do
        lines[#lines + 1] = { left = ns:AccentHex() .. ns.PlannerDiaryDate(e.day) .. "|r", right = ns.PlannerDiarySummary(e) }
        for _, m in ipairs(ns.PlannerDiaryMoments(e, ZoneName)) do lines[#lines + 1] = { left = m, tone = "dim", indent = 14, wrap = true } end
    end
    lines[#lines + 1] = { left = ns:Tr("Copy as text"), action = true, click = function()
        if ns.ShowTextWindow then ns:ShowTextWindow(ns:Tr("Levelling diary"), ns.PlannerDiaryText(entries, ZoneName)) end
    end }
    return lines
end
-- A note of your own on today: kept short, without the game's escapes.
function ns.PlannerDiaryNote(text)
    text = Clean(text)
    if not text then return false end
    if #text > ns.PLANNER_DIARY_NOTE_LEN then text = text:sub(1, ns.PLANNER_DIARY_NOTE_LEN) end
    local d = ns.PlannerDaysDay and ns.PlannerDaysDay(nil, true)
    if type(d) ~= "table" then return false end
    if type(d.notes) ~= "table" then d.notes = {} end
    if #d.notes >= ns.PLANNER_DIARY_NOTES then table.remove(d.notes, 1) end
    d.notes[#d.notes + 1] = text
    return true
end
function ns:PlannerDiaryPage()
    local entries = ns.PlannerDiaryDays(ns.PlannerDaysOf and ns.PlannerDaysOf() or nil, ns.PLANNER_DIARY_DAYS)
    return ns:ShowList("PlanDiary155", "Levelling diary", ns.PlannerDiaryLines(entries), "Each day you played. /fgui guide diary note <words> adds a line of your own to today.", 520, 420)
end
ns.GuideRegisterCommand("diary", function(rest)
    rest = type(rest) == "string" and rest or ""
    local note = rest:match("^%s*[Nn][Oo][Tt][Ee]%s+(.+)$")
    if note then
        if ns.PlannerDiaryNote(note) then ns:Print("Added to today's diary.") else return false end
    end
    return ns:PlannerDiaryPage() and true or false
end)

------------------------------------------------------------------------------------------
-- 37: careful mode (ns.db.plannerCareful)
------------------------------------------------------------------------------------------
ns.PLANNER_CAREFUL_ABOVE = 3            -- a monster this many levels above you is named
ns.PLANNER_CAREFUL_HEALTH = 0.5         -- your health under this share: rest first
ns.PLANNER_CAREFUL_AGAIN = 10           -- seconds before the same warning is shown again
local function CarefulOn() return type(ns.db) == "table" and ns.db.plannerCareful == true end
-- The warning for a unit you target, or nil. u = { attackable, dead, player, level, class (the game's word), health = your
-- share 0..1 }; me = your level. Any value the game hid is left out (nil) by the caller.
function ns.PlannerCarefulText(u, me)
    if type(u) ~= "table" or not u.attackable or u.dead then return nil end
    local lv, me2 = tonumber(u.level), tonumber(me)
    if lv == -1 then return ns:Tr("Skull level: far too strong for you. Leave it.") end
    local class = u.class
    if class == "worldboss" then return ns:Tr("A boss: leave it.") end
    if class == "elite" or class == "rareelite" then
        return lv and format(ns:Tr("Elite, level %d: take friends, or leave it."), lv) or ns:Tr("Elite: take friends, or leave it.")
    end
    if lv and me2 and lv - me2 >= ns.PLANNER_CAREFUL_ABOVE then
        return format(ns:Tr("Level %d, %d above you: careful."), lv, lv - me2)
    end
    if u.player and lv and me2 and lv > me2 then return format(ns:Tr("A player of level %d: careful."), lv) end
    local h = tonumber(u.health)
    if h and h < ns.PLANNER_CAREFUL_HEALTH then return ns:Tr("Your health is low: rest before you pull.") end
    return nil
end
local function Unit(fn, unit)
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, unit)
    if not ok or v == nil or ns:IsSecret(v) then return nil end
    return v
end
function ns.PlannerCarefulRead(unit)
    local u = { attackable = Unit(UnitCanAttack and function(x) return UnitCanAttack("player", x) end, unit) == true,
        dead = Unit(UnitIsDead, unit) == true, player = Unit(UnitIsPlayer, unit) == true,
        level = Num(Unit(UnitLevel, unit)), class = Unit(UnitClassification, unit) }
    if type(u.class) ~= "string" then u.class = nil end
    local hp, hpMax = Num(Unit(UnitHealth, "player")), Num(Unit(UnitHealthMax, "player"))
    if hp and hpMax and hpMax > 0 then u.health = hp / hpMax end
    return u
end
local lastText, lastAt
function ns.PlannerCarefulCheck()
    if not CarefulOn() or Fighting() then return nil end
    local text = ns.PlannerCarefulText(ns.PlannerCarefulRead("target"), Num(Unit(UnitLevel, "player")))
    if not text then return nil end
    local okT, now = pcall(GetTime)
    now = okT and Num(now) or 0
    if text == lastText and lastAt and now - lastAt < ns.PLANNER_CAREFUL_AGAIN then return nil end
    lastText, lastAt = text, now
    if ns.Flash then
        local r, g, b = ns:Signal("bad")
        ns:Flash(text, r, g, b)
    end
    return text
end
do
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "PLAYER_TARGET_CHANGED")
    ev:SetScript("OnEvent", ns:Guard("Planner careful", function() ns.PlannerCarefulCheck() end))
end
-- Switched on: the Safety slider goes up to "Plan a safer way"'s (when it is lower).
function ns.PlannerCarefulSet(on)
    if type(ns.db) ~= "table" then return false end
    ns.db.plannerCareful = on and true or false
    if on and ns.PlannerWeights and ns.PlannerSetWeight then
        local _, safety = ns.PlannerWeights()
        if (tonumber(safety) or 0) < (ns.PLANNER_SAFER or 60) then ns.PlannerSetWeight("safety", ns.PLANNER_SAFER or 60) end
    end
    return true
end

------------------------------------------------------------------------------------------
-- 39: a second character on the other faction
------------------------------------------------------------------------------------------
ns.PLANNER_PATH_MIN_STEPS = 4           -- a zone's run of guide steps shorter than this is passed over
-- The zones of a guide's steps in order, each { zone, from, to } (levels), from the guide's level steps.
-- zoneOf(step) -> zone or nil; start: the level the guide starts at.
function ns.PlannerGuideZones(steps, zoneOf, start)
    local runs, level = {}, tonumber(start) or 1
    for _, s in ipairs(type(steps) == "table" and steps or {}) do
        if type(s) == "table" then
            if s.kind == "level" and tonumber(s.level) then level = max(level, tonumber(s.level)) end
            local z = s.map and zoneOf(s) or nil
            if z then
                local last = runs[#runs]
                if last and last.zone == z then last.n, last.to = last.n + 1, level
                else runs[#runs + 1] = { zone = z, from = level, to = level, n = 1 } end
            end
        end
    end
    local out = {}
    for _, r in ipairs(runs) do
        if r.n >= ns.PLANNER_PATH_MIN_STEPS then
            local last = out[#out]
            if last and last.zone == r.zone then last.to = max(last.to, r.to) else out[#out + 1] = { zone = r.zone, from = r.from, to = r.to } end
        end
    end
    return out
end
local function OtherWork()
    local okF, mine = pcall(UnitFactionGroup, "player")
    if not okF or ns:IsSecret(mine) or (mine ~= "Alliance" and mine ~= "Horde") then return { unknown = true } end
    local other = mine == "Alliance" and "Horde" or "Alliance"
    local names = {}
    for name, g in pairs(ns.builtinGuides or {}) do
        if type(g) == "table" and rawget(g, "faction") == other then names[#names + 1] = name end
    end
    table.sort(names)
    local cache = {}
    local function Of(s)
        local k = tostring(s.map) .. ":" .. floor((tonumber(s.x) or 0) / 10) .. ":" .. floor((tonumber(s.y) or 0) / 10)
        if cache[k] == nil then ns.PlannerYield(); cache[k] = ZoneOf(s.map, s.x, s.y) or false end
        return cache[k] or nil
    end
    local out = { other = other, guides = {}, known = {} }
    local seen = {}
    for _, name in ipairs(names) do
        local g = ns:GuideGet(name)
        local steps = type(g) == "table" and g.steps or nil              -- (parsed the first time it is looked at)
        ns.PlannerYield()
        local zones = ns.PlannerGuideZones(steps, Of, tonumber(name:match("(%d+)%s*%-%s*%d+")) or 1)
        out.guides[#out.guides + 1] = { name = name, zones = zones }
        for _, z in ipairs(zones) do seen[z.zone] = true end
    end
    -- the zones of their road where this character has levelled: time and experience from the day book
    local sums = {}
    for _, d in pairs(ns.PlannerDaysOf and ns.PlannerDaysOf() or {}) do
        for map, z in pairs(type(d) == "table" and type(d.z) == "table" and d.z or {}) do
            local zone = ZoneOf(map) or map
            if seen[zone] and type(z) == "table" then
                local e = sums[zone] or { s = 0, xp = 0 }
                e.s, e.xp = e.s + (tonumber(z[1]) or 0), e.xp + (tonumber(z[2]) or 0)
                sums[zone] = e
            end
        end
    end
    for zone, e in pairs(sums) do
        if e.s >= 600 and e.xp > 0 then out.known[#out.known + 1] = { zone = zone, xph = e.xp * 3600 / e.s } end
    end
    table.sort(out.known, function(a, b) return a.xph > b.xph end)
    return out
end
function ns.PlannerOtherLines(r)
    if type(r) ~= "table" then return { { left = ns:Tr("The planner can't work this out just now."), tone = "dim" } } end
    if r.unknown then return { { left = ns:Tr("The game can't say your faction just now."), tone = "dim" } } end
    local lines = { { left = format(ns:Tr("A %s character's road, from the built-in guides"), ns:Tr(r.other)), wrap = true } }
    for _, g in ipairs(r.guides) do
        lines[#lines + 1] = { left = ns:AccentHex() .. g.name .. "|r" }
        for i, z in ipairs(g.zones) do
            if i > 20 then break end
            lines[#lines + 1] = { left = Zone(z.zone), right = z.from == z.to and format(ns:Tr("level %d"), z.from) or format(ns:Tr("levels %d-%d"), z.from, z.to), indent = 14 }
        end
    end
    if #r.known > 0 then
        lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("Zones on their road you know already") .. "|r" }
        for i, k in ipairs(r.known) do
            if i > 6 then break end
            lines[#lines + 1] = { left = Zone(k.zone), right = format(ns:Tr("%s xp an hour"), Big(k.xph)), indent = 14 }
        end
    end
    lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("What carries over") .. "|r" }
    lines[#lines + 1] = { left = ns:Tr("Gold and items cross only through the neutral auction houses (Booty Bay, Gadgetzan, Everlook), which take a cut."), tone = "dim", indent = 14, wrap = true }
    lines[#lines + 1] = { left = ns:Tr("Your settings, themes and your own guides are there on every character; /fgui chartype alt gives it the alt profile."), tone = "dim", indent = 14, wrap = true }
    lines[#lines + 1] = { left = ns:Tr("The route planner plans for that character's own faction once you log in there."), tone = "dim", indent = 14, wrap = true }
    return lines
end
local OTHER = { key = "PlanOther155", title = "The other faction", note = "For a second character on the other side: where its built-in guides go.",
    work = OtherWork, lines = function(r) return ns.PlannerOtherLines(r) end, keep = 600, width = 520, height = 440 }
function ns:PlannerOtherPage() return ns.PlannerLvPage(OTHER) end
ns.GuideRegisterCommand("otherfaction", function() return ns:PlannerOtherPage() and true or false end)

------------------------------------------------------------------------------------------
-- 40: the level 60 checklist
------------------------------------------------------------------------------------------
-- Reputations worth starting at the cap (the game's ids): Argent Dawn, Timbermaw Hold, Thorium Brotherhood.
ns.PLANNER_CAP_REPS = { 529, 576, 59 }
ns.PLANNER_CAP_REP_NAMES = { [529] = "Argent Dawn", [576] = "Timbermaw Hold", [59] = "Thorium Brotherhood" }
-- The checklist from what the game says: { { key, text, done (nil: a page to read, no tick), tool } }. s = { level, cap, talents (unspent), riding
-- (true/false/nil), profs = { { name, rank, maxRank } }, goals = { [faction] = standing }, logged (quests in your log) }.
function ns.PlannerCapList(s)
    s = type(s) == "table" and s or {}
    local out = {}
    local function Add(key, text, done, tool) out[#out + 1] = { key = key, text = text, done = done, tool = tool } end
    local talents = tonumber(s.talents)
    local talentsDone, ridingDone                         -- (nil when the game can't say: no tick)
    if talents then talentsDone = talents <= 0 end
    if s.riding == true or s.riding == false then ridingDone = s.riding end
    Add("talents", talents and talents > 0 and format(ns:TrN(talents, "Spend your %d talent point", "Spend your %d talent points"), talents) or ns:Tr("Spend your talent points"),
        talentsDone)
    Add("riding", ns:Tr("Learn riding and get a mount"), ridingDone, "riding")
    for _, p in ipairs(type(s.profs) == "table" and s.profs or {}) do
        if not (p.line and p.line == ns.PLANNER_RIDING_LINE) and type(p.name) == "string" then
            local rank, top = tonumber(p.rank) or 0, tonumber(p.maxRank) or 0
            Add("prof:" .. p.name, format(ns:Tr("Raise %s (%d of %d)"), p.name, rank, top), top >= 300 and rank >= top, "profplan")
        end
    end
    for _, id in ipairs(ns.PLANNER_CAP_REPS) do
        local name = (s.repNames and s.repNames[id]) or ns:Tr(ns.PLANNER_CAP_REP_NAMES[id] or tostring(id))
        Add("rep:" .. id, format(ns:Tr("Start %s: a goal of Honored"), name), type(s.goals) == "table" and s.goals[id] ~= nil, "rep:" .. id)
    end
    Add("gear", ns:Tr("Dungeon gear for your role"), nil, "preraid")              -- (nil: nothing to tick, a page to read)
    Add("dungeons", ns:Tr("The dungeons for your level and their quests"), nil, "dungeons")
    Add("gold", ns:Tr("Ways to make gold"), nil, "gold")
    local logged = tonumber(s.logged) or 0
    Add("log", format(ns:Tr("Tidy your quest log (%d quests)"), logged), logged <= 5, "cleanup")
    return out
end
local function CapState()
    local level = Read(UnitLevel, "player") or 1
    local cap = Read(GetMaxPlayerLevel) or 60
    local riding = ns.PlannerRidingKnown and ns.PlannerRidingKnown(ns.PlannerProfessions and ns.PlannerProfessions() or nil)
    local names = {}
    for _, id in ipairs(ns.PLANNER_CAP_REPS) do names[id] = ns.PlannerRepName and ns.PlannerRepName(id) or nil end
    return { level = level, cap = cap, talents = ns.PlannerUnspentTalents and ns.PlannerUnspentTalents() or nil, riding = riding,
        profs = ns.PlannerProfessions and ns.PlannerProfessions() or {}, goals = ns.PlannerRepGoals and ns.PlannerRepGoals() or {},
        repNames = names, logged = #(ns.PlannerLvLogQuests and ns.PlannerLvLogQuests() or {}) }
end
local function RunTool(tool)
    if tool == "riding" then return ns:PlannerRidingPage() end
    if tool == "dungeons" then return ns.PlannerDungeonsPage and ns:PlannerDungeonsPage() end
    if tool == "cleanup" then return ns.PlannerCleanupPage and ns:PlannerCleanupPage() end
    if tool == "gold" then return ns.GoldOpen and ns:GoldOpen() end
    local rep = type(tool) == "string" and tonumber(tool:match("^rep:(%d+)$"))
    if rep then
        if ns.PlannerSetRepGoal then ns.PlannerSetRepGoal(rep, 6) end
        ns:Print("Reputation goal set: Honored.")
        return ns:PlannerCapPage()
    end
    if tool then Tool(tool) end
end
function ns.PlannerCapLines(state)
    local lines = {}
    if state.level >= state.cap then lines[#lines + 1] = { left = format(ns:Tr("Level %d: well done. What to do now:"), state.cap), tone = "good" }
    else lines[#lines + 1] = { left = format(ns:Tr("When you reach level %d (%d to go):"), state.cap, state.cap - state.level) } end
    for _, e in ipairs(ns.PlannerCapList(state)) do
        lines[#lines + 1] = { left = e.text, right = e.done ~= nil and Done(e.done) or nil, indent = 8, wrap = true, click = e.tool and function() RunTool(e.tool) end or nil }
    end
    lines[#lines + 1] = { left = ns:Tr("Click a line for the page that helps."), tone = "faint" }
    return lines
end
function ns:PlannerCapPage()
    return ns:ShowList("PlanCap155", "Level 60 checklist", ns.PlannerCapLines(CapState()), "What to do the day you reach the top level.", 480, 400)
end
ns.GuideRegisterCommand("cap", function() return ns:PlannerCapPage() and true or false end)

ns.FolderFileDone("planner", "Planner155Goals.lua")
