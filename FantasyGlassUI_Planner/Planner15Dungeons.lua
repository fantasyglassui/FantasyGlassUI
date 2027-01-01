local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
------------------------------------------------------------------------------------------
-- (15.0) Dungeons for my level (/fgui guide dungeons, the planner window's "Dungeons for my level"): the dungeons
-- that fit your level now (their level range, ns.PLANNER_DUNGEONS or Questie's src.dungeons) and the ones you reach
-- within PLANNER_FINDER_SOON levels; for each, its quests in your log, the ones to collect first and where they
-- start, whether your gear is ready for it, and how far its entrance is. "Put in my route" keeps that dungeon wanted
-- (the character's record, dungeonWant) and plans again: the run goes in the route where it falls on the way, with
-- its quests picked up before it (PlannerDungeons.lua's pseudo-hub). Without Questie the page lists the dungeons and
-- your gear only, and a wanted run goes in without quests.
-- The list is worked out as a planner job (a slice a frame, never in a fight); the page shows when it is ready.
------------------------------------------------------------------------------------------
local format, floor, max, huge = string.format, math.floor, math.max, math.huge
local ipairs, pairs, type, tonumber, pcall, sort = ipairs, pairs, type, tonumber, pcall, table.sort

ns.PLANNER_FINDER_SOON = 3              -- a dungeon this many levels above you is listed as "soon"
ns.PLANNER_FINDER_SHOWN = 4             -- quests to collect named for each dungeon (then "and N more")
ns.PLANNER_GEAR_LOW = 6                 -- item levels under the dungeon's lowest level that are still "a little low"
ns.PLANNER_REPAIR_BELOW = 0.5           -- gear worn below this: repair first
ns.PLANNER_WANT_FIRST = 1.5             -- a wanted run's `first` once it is on the way: above a class quest's hub (1), below an item's (2)
local WANT_FIRST = ns.PLANNER_WANT_FIRST

local function Num(v) if type(v) == "number" and not ns:IsSecret(v) and v == v and math.abs(v) < math.huge then return v end end
local function Clean(s)
    if type(s) ~= "string" or ns:IsSecret(s) then return nil end
    s = s:gsub("|", "")
    return s ~= "" and s or nil
end
local function DungeonsOn() return not (type(ns.db) == "table" and ns.db.plannerDungeons == false) end

------------------------------------------------------------------------------------------
-- The wanted dungeon (by its area id, kept in the character's record until it is run, skipped or taken out)
------------------------------------------------------------------------------------------
function ns.PlannerDungeonWanted()
    local rec = ns.PlannerCharRecord and ns.PlannerCharRecord(false)
    local zone = type(rec) == "table" and rec.dungeonWant or nil
    return Num(zone)
end
function ns.PlannerDungeonWant(zone)
    local rec = ns.PlannerCharRecord and ns.PlannerCharRecord(zone ~= nil)
    if type(rec) == "table" then rec.dungeonWant = Num(zone) end
end

-- The dungeons: the source's (Questie's entrances), else copies of the table.
local function List(src)
    if type(src) == "table" and type(src.dungeons) == "function" then
        local ok, list = pcall(src.dungeons)
        if ok and type(list) == "table" then return list end
    end
    local out = {}
    for _, d in ipairs(type(ns.PLANNER_DUNGEONS) == "table" and ns.PLANNER_DUNGEONS or {}) do
        local e = {}
        for k, v in pairs(d) do e[k] = v end
        out[#out + 1] = e
    end
    return out
end
local function ByZone(src, zone)
    for _, d in ipairs(List(src)) do if type(d) == "table" and d.zone == zone then return d end end
end

------------------------------------------------------------------------------------------
-- Pure helpers (the tests use them)
------------------------------------------------------------------------------------------
-- How the dungeon `d` fits `level`: "now" (in its range), "soon" (within PLANNER_FINDER_SOON below it), "past" or "far".
function ns.PlannerDungeonFit(d, level)
    level = Num(level)
    local lo, hi = type(d) == "table" and Num(tonumber(d.minLevel)), type(d) == "table" and Num(tonumber(d.maxLevel))
    if not (level and lo and hi) then return nil end
    if level >= lo and level <= hi then return "now" end
    if level < lo and lo - level <= ns.PLANNER_FINDER_SOON then return "soon" end
    return level > hi and "past" or "far"
end

-- Your gear for `d`: "ready" (worn item level at its lowest level or above), "low" (up to PLANNER_GEAR_LOW under it),
-- "under" (more), nil when the item level can't be read; and true when your gear is worn below PLANNER_REPAIR_BELOW.
-- (Classic gear's item level is about its wearer's level: a dungeon's first bosses expect gear near its lowest level.
-- CHECK IN GAME: the thresholds on Forever.)
function ns.PlannerDungeonGearFit(ilvl, durability, d)
    ilvl, durability = Num(ilvl), Num(durability)
    local lo = type(d) == "table" and Num(tonumber(d.minLevel)) or nil
    local fit
    if ilvl and lo and ilvl > 0 then
        if ilvl >= lo then fit = "ready" elseif lo - ilvl <= ns.PLANNER_GEAR_LOW then fit = "low" else fit = "under" end
    end
    return fit, (durability ~= nil and durability < ns.PLANNER_REPAIR_BELOW) or false
end

-- The item level you wear (the add-on's own reader, else the game's average of what is equipped), or nil.
function ns.PlannerWornLevel()
    local v = ns.GearLevelOf and select(2, pcall(ns.GearLevelOf, "player")) or nil
    v = Num(v)
    if not v and type(GetAverageItemLevel) == "function" then
        local ok, _, worn = pcall(GetAverageItemLevel)
        v = ok and Num(worn) or nil
    end
    return v and floor(v + 0.5) or nil
end

------------------------------------------------------------------------------------------
-- The list (in a planner job: it yields)
------------------------------------------------------------------------------------------
local function MapName(map)
    if not Num(map) then return nil end
    local name = ns.PlannerMapName and ns.PlannerMapName(map)
    if type(name) == "string" and name ~= tostring(map) then return Clean(name) end
end
local function Done(ctx, q)
    local done = type(ctx.done) == "function" and ctx.done or nil
    return done ~= nil and done(type(q) == "number" and math.abs(q) or q) == true
end
local function AllDone(ctx, list) for _, q in ipairs(type(list) == "table" and list or {}) do if not Done(ctx, q) then return false end end return true end
local function AnyDone(ctx, list)
    if type(list) ~= "table" or #list == 0 then return true end
    for _, q in ipairs(list) do if Done(ctx, q) then return true end end
    return false
end

-- One dungeon's quests: logged = { { id, name, ready } }, open = { { id, name, zone } } (to collect first, the nearest
-- giver's zone), later = how many need an earlier quest first. Nil when the source has no list of a dungeon's quests.
function ns.PlannerDungeonQuests(d, ctx)
    local src = type(ctx) == "table" and ctx.source
    if type(src) ~= "table" or type(src.zoneQuests) ~= "function" or type(src.quest) ~= "function" or type(d) ~= "table" then return nil end
    local level = Num(ctx.level) or 1
    local onQuest = type(ctx.onQuest) == "function" and ctx.onQuest or function() return false end
    local ready = type(ctx.ready) == "function" and ctx.ready or function() return false end
    local never = type(ctx.skip) == "table" and ctx.skip or {}
    local out = { logged = {}, open = {}, later = 0 }
    local openRecs = {}
    for _, id in ipairs(src.zoneQuests(d.zone) or {}) do
        ns.PlannerYield()
        if not never[id] then
            if onQuest(id) then
                local rec = src.quest(id)
                out.logged[#out.logged + 1] = { id = id, name = type(rec) == "table" and Clean(rec.name) or ("#" .. tostring(id)), ready = ready(id) == true }
            elseif not Done(ctx, id) then
                local rec = src.quest(id)
                if type(rec) == "table" and rec.doable and not rec.repeatable then
                    if (tonumber(rec.minLevel) or 1) <= level and AllDone(ctx, rec.pre) and AnyDone(ctx, rec.preAny) then
                        openRecs[#openRecs + 1] = rec
                    else
                        out.later = out.later + 1
                    end
                end
            end
        end
    end
    local keep = ns.PlannerExclusiveKeep and #openRecs > 1 and ns.PlannerExclusiveKeep(openRecs, ctx) or nil   -- (one of quests that exclude each other)
    for _, rec in ipairs(openRecs) do
        if not keep or keep[rec.id] then
            local sp = type(rec.starts) == "table" and rec.starts[1] or nil
            out.open[#out.open + 1] = { id = rec.id, name = Clean(rec.name) or ("#" .. tostring(rec.id)), zone = type(sp) == "table" and MapName(sp.map) or nil }
        end
    end
    sort(out.open, function(a, b)
        if (a.zone or "") ~= (b.zone or "") then return (a.zone or "~") < (b.zone or "~") end
        return a.name < b.name
    end)
    return out
end

-- Every dungeon that fits now or soon (or one whose quests are in your log), each { d, name, fit, quests, seconds,
-- ran, wanted, gear, repair }; "now" first, then by level. `ctx`: ns.PlannerContext's.
function ns.PlannerDungeonFinder(ctx)
    ctx = type(ctx) == "table" and ctx or {}
    local level = Num(ctx.level) or 1
    local ilvl, worn = ns.PlannerWornLevel(), ns.PlannerLowestDurability and ns.PlannerLowestDurability() or nil
    local wanted = ns.PlannerDungeonWanted()
    local here = type(ctx.here) == "table" and ctx.here.map and ctx.here or nil
    local out = {}
    for _, d in ipairs(List(ctx.source)) do
        ns.PlannerYield()
        local fit = type(d) == "table" and ns.PlannerDungeonFit(d, level)
        if fit then
            local quests = (fit == "now" or fit == "soon" or fit == "past") and ns.PlannerDungeonQuests(d, ctx) or nil
            local logged = quests and #quests.logged > 0
            if fit == "now" or fit == "soon" or logged then
                local e = { d = d, name = Clean(d.name) or "?", fit = fit, quests = quests, zone = d.zone,
                            ran = ns.PlannerDungeonRan and ns.PlannerDungeonRan(d.zone) or false,
                            skipped = ns.PlannerDungeonSkipped and ns.PlannerDungeonSkipped(d.zone) or false, wanted = wanted ~= nil and wanted == d.zone }
                e.gear, e.repair = ns.PlannerDungeonGearFit(ilvl, worn, d)
                e.ilvl = ilvl
                if here and ns.PlannerTravel and Num(d.map) and Num(d.x) and Num(d.y) then
                    local t = tonumber((ns.PlannerTravel(here, { map = d.map, x = d.x, y = d.y }, ctx)))
                    if t and t < huge then e.seconds = t end
                end
                out[#out + 1] = e
            end
        end
    end
    local RANK = { now = 1, soon = 2, past = 3 }
    sort(out, function(a, b)
        if a.wanted ~= b.wanted then return a.wanted end
        local ra, rb = RANK[a.fit] or 4, RANK[b.fit] or 4
        if ra ~= rb then return ra < rb end
        local la, lb = tonumber(a.d.minLevel) or 0, tonumber(b.d.minLevel) or 0
        if la ~= lb then return la < lb end
        return a.name < b.name
    end)
    return out
end

------------------------------------------------------------------------------------------
-- The page
------------------------------------------------------------------------------------------
local GEAR_WORDS = { ready = "ready", low = "a little low for it", under = "low for it: take care" }
local GEAR_TONE = { ready = "good", low = "warn", under = "bad" }

-- The page's lines for `list` (ns.PlannerDungeonFinder's). info = { level, questie (a source with dungeon quests),
-- on (dungeon runs switched on), pick(e), drop(e), turnOn() }: the clicks.
function ns.PlannerDungeonFinderLines(list, info)
    info = type(info) == "table" and info or {}
    local lines = {}
    if Num(info.level) then
        lines[#lines + 1] = { left = format(ns:Tr("Level %d: the dungeons that fit you now, and soon"), info.level), tone = "dim" }
    end
    if not info.questie then
        lines[#lines + 1] = { left = ns:Tr("With Questie, each dungeon's quests and where they start are shown too."), tone = "faint", wrap = true }
    end
    if info.on == false then
        lines[#lines + 1] = { left = ns:Tr("Dungeon runs in my route are off: turn them on"), action = true, click = info.turnOn }
    end
    if type(list) ~= "table" or #list == 0 then
        lines[#lines + 1] = { left = ns:Tr("No dungeon fits your level just now."), tone = "dim" }
        return lines
    end
    for _, e in ipairs(list) do
        local d = e.d or {}
        lines[#lines + 1] = { left = "" }
        local range = format("%s-%s", tostring(d.minLevel or "?"), tostring(d.maxLevel or "?"))
        local right
        if e.fit == "now" then right = ns:Tr("for your level")
        elseif e.fit == "soon" then
            local n = max(1, (tonumber(d.minLevel) or 0) - (Num(info.level) or 0))
            right = format(ns:TrN(n, "in 1 level", "in %d levels"), n)
        else right = ns:Tr("below your level") end
        lines[#lines + 1] = { left = format("%s  (%s)", e.name, range), right = right, tone = e.fit == "now" and "good" or nil }
        local q = e.quests
        if q then
            local parts = {}
            if #q.logged > 0 then parts[#parts + 1] = format(ns:TrN(#q.logged, "1 in your log", "%d in your log"), #q.logged) end
            if #q.open > 0 then parts[#parts + 1] = format(ns:TrN(#q.open, "1 to collect first", "%d to collect first"), #q.open) end
            if q.later > 0 then parts[#parts + 1] = format(ns:TrN(q.later, "1 needs an earlier quest", "%d need an earlier quest"), q.later) end
            lines[#lines + 1] = { left = #parts > 0 and (ns:Tr("Quests:") .. " " .. table.concat(parts, ", ")) or ns:Tr("No open quests for it"), tone = "dim", indent = 14 }
            for _, l in ipairs(q.logged) do
                lines[#lines + 1] = { left = format(ns:Tr(l.ready and "In your log, ready to hand in: %s" or "In your log: %s"), l.name), tone = "faint", indent = 28, wrap = true }
            end
            for i, o in ipairs(q.open) do
                if i > ns.PLANNER_FINDER_SHOWN then
                    lines[#lines + 1] = { left = format(ns:Tr("and %d more"), #q.open - ns.PLANNER_FINDER_SHOWN), tone = "faint", indent = 28 }
                    break
                end
                lines[#lines + 1] = { left = o.zone and format(ns:Tr("Collect: %s (starts in %s)"), o.name, o.zone) or format(ns:Tr("Collect: %s"), o.name), tone = "faint", indent = 28, wrap = true }
            end
        end
        local gear = {}
        if e.gear and Num(e.ilvl) then gear[#gear + 1] = format(ns:Tr("Your gear: item level %d, %s"), e.ilvl, ns:Tr(GEAR_WORDS[e.gear])) end
        if e.repair then gear[#gear + 1] = ns:Tr("repair first") end
        if #gear > 0 then lines[#lines + 1] = { left = table.concat(gear, "; "), tone = GEAR_TONE[e.repair and "under" or e.gear] or "dim", indent = 14 } end
        if Num(e.seconds) then
            lines[#lines + 1] = { left = format(ns:Tr("About %d min to its entrance"), max(1, floor(e.seconds / 60 + 0.5))), tone = "dim", indent = 14 }
        end
        if e.ran then
            lines[#lines + 1] = { left = ns:Tr("Run this session"), tone = "dim", indent = 14 }
        elseif e.skipped then
            lines[#lines + 1] = { left = ns:Tr("Skipped this session"), tone = "dim", indent = 14 }
        elseif e.wanted then
            lines[#lines + 1] = { left = ns:Tr("In your route: take it out"), action = true, indent = 14, click = function() if info.drop then info.drop(e) end end }
        elseif e.fit ~= "past" then
            lines[#lines + 1] = { left = ns:Tr("Put in my route"), action = true, indent = 14, click = function() if info.pick then info.pick(e) end end }
        end
    end
    return lines
end

local finderWindow, finding
local NOTE = "Level ranges are the usual ones for each dungeon. Put in my route plans again, with the dungeon's quests picked up on the way."

local function Following()
    local st = ns.GuideState and ns.GuideState()
    return type(st) == "table" and st.name == ns.GUIDE_PLANNED
end
-- Plan with (or without) the wanted dungeon: again while you follow the plan, else from scratch.
local function PlanNow()
    if Following() then ns:PlannerReplan("again") elseif ns.PlannerStart then ns:PlannerStart() end
end

local Show
local function Info(level, questie)
    return {
        level = level, questie = questie, on = DungeonsOn(),
        pick = function(e)
            ns.PlannerDungeonWant(e.zone)
            ns:Print("%s goes in your route.", e.name)
            PlanNow()
            ns:PlannerDungeonsPage()
        end,
        drop = function()
            ns.PlannerDungeonWant(nil)
            PlanNow()
            ns:PlannerDungeonsPage()
        end,
        turnOn = function()
            if type(ns.db) == "table" then ns.db.plannerDungeons = true end
            if ns.PlannerWindowRefresh then ns.PlannerWindowRefresh() end
            ns:PlannerDungeonsPage()
        end,
    }
end
Show = function(lines)
    finderWindow = ns:ShowList("PlanDungeons", "Dungeons for my level", lines, NOTE, 540, 440)
    return finderWindow
end

function ns:PlannerDungeonsPage()
    if not (ns.PlannerJob and ns.PlannerContext) then return nil end
    local w = Show({ { left = ns:Tr("Looking at the dungeons..."), tone = "faint" } })
    if finding then return w end
    finding = true
    local queued = ns.PlannerJob(function()
        finding = false                                      -- (an error ends the job: the next open asks again)
        local ctx = ns.PlannerContext()
        local list = ns.PlannerDungeonFinder(ctx)
        local src = ctx.source
        local questie = type(src) == "table" and type(src.zoneQuests) == "function"
        local lines = ns.PlannerDungeonFinderLines(list, Info(Num(ctx.level), questie))
        if finderWindow and finderWindow.IsShown and finderWindow:IsShown() then Show(lines) end
        return true
    end, "dungeonFinder15")
    if not queued then finding = false end
    return w
end
ns.GuideRegisterCommand("dungeons", function() return ns:PlannerDungeonsPage() and true or false end)

------------------------------------------------------------------------------------------
-- The wanted run in the route
------------------------------------------------------------------------------------------
-- "extra": the wanted dungeon as a pseudo-hub (its quests picked up first), from PLANNER_FINDER_SOON levels below
-- its range. A dungeon run this session, or skipped, is no longer wanted.
ns.PlannerHook("extra", "dungeonWant15", function(c, state)
    if type(c) ~= "table" or not DungeonsOn() then return nil end
    local zone = ns.PlannerDungeonWanted()
    if not zone then return nil end
    if (ns.PlannerDungeonRan and ns.PlannerDungeonRan(zone)) or (ns.PlannerDungeonSkipped and ns.PlannerDungeonSkipped(zone)) then
        ns.PlannerDungeonWant(nil)
        return nil
    end
    local d = ByZone(c.source, zone)
    local fit = d and ns.PlannerDungeonFit(d, c.level)
    if not (fit == "now" or fit == "soon") or not ns.PlannerDungeonHub then return nil end
    local hub = ns.PlannerDungeonHub(d, c, state)
    if type(hub) ~= "table" then return nil end
    hub.wanted, c.dungeonWantZone = true, zone              -- (the rank hook leaves the usual hook's run of it out, every round)
    return { hub }
end)

-- "rank": the wanted run once it is the nearest place on the way (or the last round, or one zone hub is left); the
-- same dungeon offered by the usual dungeon hook is left out, in every round (one run of it).
ns.PlannerHook("rank", "dungeonWant15", function(ranked, c, info)
    if type(ranked) ~= "table" or type(c) ~= "table" or c.dungeonWantZone == nil then return end
    local zone, want = c.dungeonWantZone, nil
    for _, e in ipairs(ranked) do
        local d = type(e.hub) == "table" and e.hub.dungeon
        if e.hub and e.hub.wanted then want = e
        elseif e.extra and type(d) == "table" and d.zone == zone then e.score = -1 end
    end
    if not want then return end
    local nearest, others = true, 0
    for _, e in ipairs(ranked) do
        if e ~= want and (tonumber(e.score) or -1) >= 0 then
            if not e.extra then others = others + 1 end
            if (tonumber(e.travel) or huge) < (tonumber(want.travel) or huge) then nearest = false end
        end
    end
    if (tonumber(want.score) or -1) < 0 and (tonumber(want.travel) or huge) < huge then want.score = 0 end   -- (no experience to speak of: wanted all the same)
    local last = type(info) == "table" and tonumber(info.round) and tonumber(info.horizon) and info.round >= info.horizon
    if nearest or last or others <= 1 then
        if (tonumber(want.first) or 0) < WANT_FIRST then want.first = WANT_FIRST end
    end
end)

ns.FolderFileDone("planner", "Planner15Dungeons.lua")
