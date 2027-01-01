local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
------------------------------------------------------------------------------------------
-- (15.0) Route from any level. Plan my route has always planned from your level, where you stand and your quest
-- log, never from a guide's first step. "Start from" (ns.db.plannerFromLog, the planner window) chooses how:
--   * Best experience near you (off, as before): the quests in your log are candidates like any other;
--   * My quest log first (on): the quests already in your log come first.
--       - the zone: the one whose hubs hold a quest from your log nearest you (the map's Plan from here and the
--         zone goal still win: their hooks come first);
--       - the rounds: a hub (or a dungeon run) holding a quest from your log is taken before any other, the best
--         of them first; the plan takes up to PLANNER_FROM_LOG_ROUNDS more rounds for them, then Plan ahead's own
--         number, and ends there;
--       - summary.fromLog = { taken, total }: how many of your log's quests the route takes.
-- The planner window's summary says where a plan starts from (ns.PlannerStartLine) and, on a plan made this way,
-- how much of your log it takes (ns.PlannerFromLogLine).
------------------------------------------------------------------------------------------
local format, min, huge = string.format, math.min, math.huge
local ipairs, type, tonumber, pcall = ipairs, type, tonumber, pcall

ns.PLANNER_FROM_LOG_FIRST = 2.2         -- a log hub's `first`: above a hub's own (1, 2), below a lead-in (2.5) and Plan from here (3)
ns.PLANNER_FROM_LOG_ROUNDS = 10         -- at most this many rounds more for the log's hubs

local function Num(v) if type(v) == "number" and not ns:IsSecret(v) and v == v then return v end end
local function Plain(s) if type(s) == "string" and not ns:IsSecret(s) and s ~= "" then return s end end
function ns.PlannerFromLogOn() return type(ns.db) == "table" and ns.db.plannerFromLog == true end

-- How many quests of `hub` are in your log (a dungeon run: its hand-ins of quests in your log). Asked once a quest a
-- plan (c.fromLogSeen).
function ns.PlannerLoggedIn(hub, c)
    if type(hub) ~= "table" or type(c) ~= "table" or type(c.onQuest) ~= "function" then return 0 end
    local n = 0
    if hub.dungeon ~= nil and type(hub.turnins) == "table" then
        for _, e in ipairs(hub.turnins) do if type(e) == "table" and e.logged then n = n + 1 end end
        return n
    end
    c.fromLogSeen = type(c.fromLogSeen) == "table" and c.fromLogSeen or {}
    local seen = c.fromLogSeen
    for _, r in ipairs(type(hub.quests) == "table" and hub.quests or {}) do
        local id = type(r) == "table" and r.id
        if id ~= nil then
            if seen[id] == nil then seen[id] = c.onQuest(id) and true or false end
            if seen[id] then n = n + 1 end
        end
    end
    return n
end
local Logged = ns.PlannerLoggedIn

-- "context": the choice, and the rounds the log may take on top of Plan ahead's (or the time limit's).
ns.PlannerHook("context", "fromLog15", function(ctx)
    if type(ctx) ~= "table" or not ns.PlannerFromLogOn() then return end
    ctx.fromLog = true
    local base = tonumber(ctx.horizon) or (ns.PlannerAheadHubs and ns.PlannerAheadHubs(ctx.planAhead)) or 2
    local n = tonumber(ctx.logCount) or 0
    if n > 0 then ctx.horizon, ctx.fromLogBase = base + min(n, ns.PLANNER_FROM_LOG_ROUNDS), base end   -- (an empty log: the plan as before)
end)

-- "zone": the map whose hub holding a quest from your log is quickest to reach.
ns.PlannerHook("zone", "fromLog15", function(maps, order, c)
    if not (type(c) == "table" and c.fromLog and type(maps) == "table") then return nil end
    local here = type(c.here) == "table" and c.here.map and c.here or nil
    local best, bestT
    for _, m in ipairs(type(order) == "table" and order or {}) do
        for _, h in ipairs(type(maps[m]) == "table" and maps[m] or {}) do
            ns.PlannerYield()
            if Logged(h, c) > 0 then
                local t = (here and ns.PlannerTravel) and tonumber((ns.PlannerTravel(here, h, c))) or 0
                if t < huge and (not bestT or t < bestT) then best, bestT = m, t end
            end
        end
    end
    return best
end)

-- "rank": a hub holding a quest from your log goes first. Once none is left, Plan ahead's rounds, then the end.
ns.PlannerHook("rank", "fromLog15", function(ranked, c, info)
    if not (type(c) == "table" and c.fromLog and type(ranked) == "table") then return end
    local any = false
    for _, e in ipairs(ranked) do
        ns.PlannerYield()
        if (tonumber(e.score) or -1) >= 0 and Logged(e.hub, c) > 0 then
            any = true
            if (tonumber(e.first) or 0) < ns.PLANNER_FROM_LOG_FIRST then e.first, e.fromLog = ns.PLANNER_FROM_LOG_FIRST, true end
        end
    end
    if any then c.fromLogRounds = (tonumber(c.fromLogRounds) or 0) + 1; return end
    local base = tonumber(c.fromLogBase)
    if base and type(info) == "table" and (tonumber(info.round) or 0) > base + (tonumber(c.fromLogRounds) or 0) then
        for _, e in ipairs(ranked) do e.score = -1 end
    end
end)

-- "route": how many of your log's quests the route takes.
ns.PlannerHook("route", "fromLog15", function(guide, summary, ctx)
    if not (type(ctx) == "table" and ctx.fromLog and type(summary) == "table" and type(ctx.onQuest) == "function") then return end
    local planned, taken = {}, 0
    for _, st in ipairs(type(guide) == "table" and type(guide.steps) == "table" and guide.steps or {}) do
        ns.PlannerYield()
        local q = type(st) == "table" and st.quest
        if type(q) == "number" and not planned[q] then
            planned[q] = true
            if ctx.onQuest(q) then taken = taken + 1 end
        end
    end
    local total = tonumber(ctx.logCount) or taken
    summary.fromLog = { taken = taken, total = total > taken and total or taken }
end)

------------------------------------------------------------------------------------------
-- The planner window's lines
------------------------------------------------------------------------------------------
-- The quests in your log (headers left out), or nil when the game can't say.
function ns.PlannerLogQuestCount()
    local QL = C_QuestLog
    if type(QL) ~= "table" or type(QL.GetNumQuestLogEntries) ~= "function" or type(QL.GetInfo) ~= "function" then return nil end
    local ok, num = pcall(QL.GetNumQuestLogEntries)
    num = ok and Num(num) or nil
    if not num then return nil end
    local n = 0
    for i = 1, min(num, 100) do
        local okI, info = pcall(QL.GetInfo, i)
        if okI and type(info) == "table" and not ns.Yes(info.isHeader) and Num(info.questID) then n = n + 1 end
    end
    return n
end

-- Where a plan starts from: "Plans from where you are: level 23 in Westfall, with 12 quests in your log". `level`,
-- `zone` and `count` may be given (the tests); else read from the game.
function ns.PlannerStartText(level, zone, count, fromLog)
    level, count = Num(level), Num(count)
    zone = Plain(zone)
    if not level then return nil end
    local where = zone and format(ns:Tr("level %d in %s"), level, zone) or format(ns:Tr("level %d"), level)
    local text = format(ns:Tr("Plans from where you are: %s"), where)
    if count and count > 0 then
        text = text .. ", " .. format(ns:TrN(count, fromLog and "your 1 quest in the log first" or "with 1 quest in your log",
            fromLog and "your %d quests in the log first" or "with %d quests in your log"), count)
    end
    return text
end
local cached, cachedAt
function ns.PlannerStartLine()
    local now = type(GetTime) == "function" and Num(GetTime()) or 0
    if cached and cachedAt and now - cachedAt < 5 and now >= cachedAt then return cached end
    local okL, level = pcall(UnitLevel, "player")
    local zone
    local map = C_Map and C_Map.GetBestMapForUnit and select(2, pcall(C_Map.GetBestMapForUnit, "player"))
    map = Num(map)
    if map and ns.PlannerMapName then
        local name = ns.PlannerMapName(map)
        if name ~= tostring(map) then zone = name end
    end
    cached, cachedAt = ns.PlannerStartText(okL and level or nil, zone, ns.PlannerLogQuestCount(), ns.PlannerFromLogOn()), now
    return cached
end

-- On a plan made with My quest log first: "From your quest log: 7 of 12 quests in this route".
function ns.PlannerFromLogLine(summary)
    local f = type(summary) == "table" and summary.fromLog
    if type(f) ~= "table" then return nil end
    local taken, total = Num(f.taken), Num(f.total)
    if not (taken and total and total > 0) then return nil end
    return format(ns:Tr("From your quest log: %d of %d quests in this route"), taken, total)
end

ns.FolderFileDone("planner", "Planner15Log.lua")
