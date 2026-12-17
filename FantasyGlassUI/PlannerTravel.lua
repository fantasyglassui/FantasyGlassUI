local _, ns = ...

------------------------------------------------------------------------------------------
-- Planner travel: how long it takes to get from one place to another, by running, by a known
-- flight, by the hearthstone, or by boat/zeppelin. Flight points are learned at the flight master
-- (per character), flight and crossing times are recorded from real trips (per account).
------------------------------------------------------------------------------------------
ns.PLANNER_SPEED = { run = 7, mount = 11.2, fastMount = 14, flight = 32 }   -- yards per second
ns.PLANNER_HEARTH_SECONDS = 30

local pcall, type, pairs, ipairs, tonumber = pcall, type, pairs, ipairs, tonumber
local sqrt, huge = math.sqrt, math.huge

------------------------------------------------------------------------------------------
-- Crossings. Boats and zeppelins between the towns. The map ids, coordinates and dock areas below are
-- from memory and MUST be checked in the game before release; the seconds are a ride plus an average
-- wait (270 boats, 240 zeppelins) until a real crossing has been recorded. `area`: the dock's area
-- (its name, from C_Map.GetAreaInfo, on the step); `ship`: what you take.
------------------------------------------------------------------------------------------
local MENETHIL, THERAMORE = { map = 1437, x = 4.9, y = 62.0, area = 150 }, { map = 1445, x = 71.5, y = 56.5, area = 513 }
local AUBERDINE, RUTHERAN = { map = 1439, x = 33.0, y = 40.0, area = 442 }, { map = 1438, x = 55.0, y = 93.5, area = 702 }
local BOOTYBAY, RATCHET = { map = 1434, x = 26.0, y = 73.0, area = 35 }, { map = 1413, x = 63.5, y = 38.5, area = 392 }
local ORGRIMMAR, UNDERCITY = { map = 1411, x = 50.9, y = 13.8, area = 1637 }, { map = 1458, x = 60.5, y = 58.5, area = 1497 }
local GROMGOL = { map = 1434, x = 31.5, y = 29.5, area = 117 }
ns.PLANNER_CROSSINGS = {
    { id = "menethil-theramore", a = MENETHIL, b = THERAMORE, faction = "Alliance", seconds = 270, ship = "boat" },
    { id = "menethil-auberdine", a = MENETHIL, b = AUBERDINE, faction = "Alliance", seconds = 270, ship = "boat" },
    { id = "auberdine-rutheran", a = AUBERDINE, b = RUTHERAN, faction = "Alliance", seconds = 270, ship = "boat" },
    { id = "bootybay-ratchet", a = BOOTYBAY, b = RATCHET, seconds = 270, ship = "boat" },
    { id = "orgrimmar-undercity", a = ORGRIMMAR, b = UNDERCITY, faction = "Horde", seconds = 240, ship = "zeppelin" },
    { id = "orgrimmar-gromgol", a = ORGRIMMAR, b = GROMGOL, faction = "Horde", seconds = 240, ship = "zeppelin" },
    { id = "undercity-gromgol", a = UNDERCITY, b = GROMGOL, faction = "Horde", seconds = 240, ship = "zeppelin" },
}

------------------------------------------------------------------------------------------
-- Positions
------------------------------------------------------------------------------------------
-- continent, worldX, worldY (yards) of a map position (x and y in percent), or nil.
function ns.PlannerWorldPos(map, x, y)
    if not (C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D) then return nil end
    map, x, y = tonumber(map), tonumber(x), tonumber(y)
    if not (map and x and y) then return nil end
    local ok, continent, p = pcall(C_Map.GetWorldPosFromMapPos, map, CreateVector2D(x / 100, y / 100))
    if not ok or continent == nil or type(p) ~= "table" then return nil end
    local wx, wy = p.x, p.y
    if wx == nil and p.GetXY then
        local ok2, a, b = pcall(p.GetXY, p)
        if ok2 then wx, wy = a, b end
    end
    wx, wy = tonumber(wx), tonumber(wy)
    if not (wx and wy) then return nil end
    return continent, wx, wy
end
local WorldPos = ns.PlannerWorldPos

-- The world position of a spot table ({ map, x, y }), kept beside it (a weak table: nothing is written into the
-- spot, which may be saved) for as long as the spot lives and its map, x and y stay the same. Flight points,
-- docks, records' spots and saved deaths are worked out once, not on every distance. A new C_Map or
-- CreateVector2D (the tests swap them) starts afresh.
local spotPos = setmetatable({}, { __mode = "k" })
local posApi, posVec
local function SpotPos(s)
    if type(s) ~= "table" then return nil end
    local api, vec = C_Map and C_Map.GetWorldPosFromMapPos, CreateVector2D
    if api ~= posApi or vec ~= posVec then spotPos, posApi, posVec = setmetatable({}, { __mode = "k" }), api, vec end
    local e = spotPos[s]
    if not e or e[1] ~= s.map or e[2] ~= s.x or e[3] ~= s.y then
        local c, wx, wy = WorldPos(s.map, s.x, s.y)
        e = { s.map, s.x, s.y, c or false, wx, wy }
        spotPos[s] = e
    end
    if e[4] then return e[4], e[5], e[6] end
end
ns.PlannerSpotPos = SpotPos
-- (a copy of a spot shares its original's position: the same map, x and y)
local function SamePos(copy, of)
    SpotPos(of)
    local e = spotPos[of]
    if e then spotPos[copy] = e end
end

-- Where the player stands: map, x, y in percent; nil when it can't be told.
local function PlayerSpot()
    if not (C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition) then return nil end
    local ok, map = pcall(C_Map.GetBestMapForUnit, "player")
    if not ok or type(map) ~= "number" then return nil end
    local ok2, p = pcall(C_Map.GetPlayerMapPosition, map, "player")
    if not ok2 or type(p) ~= "table" or not p.GetXY then return nil end
    local ok3, x, y = pcall(p.GetXY, p)
    x, y = tonumber(x), tonumber(y)
    if not (ok3 and x and y) then return nil end
    return map, x * 100, y * 100
end

local function Dist(c1, x1, y1, c2, x2, y2)
    if c1 ~= c2 then return huge end
    local dx, dy = x1 - x2, y1 - y2
    return sqrt(dx * dx + dy * dy)
end

------------------------------------------------------------------------------------------
-- Saved data (created when first needed; ns.root may be absent early)
------------------------------------------------------------------------------------------
-- Saved tables: read without creating (nil when absent); create = true only when writing. Your own record is
-- the planner's (ns.PlannerCharRecord, Planner.lua: loaded after this file, so looked up when called).
local function CharData(create)
    local rec = ns.PlannerCharRecord
    if type(rec) ~= "function" then return nil end
    local ok, d = pcall(rec, create)
    return (ok and type(d) == "table") and d or nil
end

local function Account(name, create)
    if type(ns.root) ~= "table" then return nil end
    if type(ns.root[name]) ~= "table" then
        if not create then return nil end
        ns.root[name] = {}
    end
    return ns.root[name]
end

-- A time for a route: the average of the last 5 recordings, so one odd trip can't spoil it.
local function RecordTime(tableName, key, secs)
    local times, samples = Account(tableName, true), Account("plannerTimeSamples", true)
    if not (times and samples) then return end
    local id = tableName .. ":" .. key
    local list = type(samples[id]) == "table" and samples[id] or {}
    list[#list + 1] = secs
    while #list > 5 do table.remove(list, 1) end
    samples[id] = list
    local sum = 0
    for _, v in ipairs(list) do sum = sum + v end
    times[key] = sum / #list
    -- (13.5: each trip kept for Share my times too, while that switch is on)
    local kind = (tableName == "plannerFlightTimes" and "flight") or (tableName == "plannerCrossTimes" and "boat") or nil
    if kind and ns.PlannerLearnNote then ns.PlannerLearnNote(kind, key, secs) end
end
ns.plannerTravelTest = { RecordTime = RecordTime }

function ns.PlannerKnownFlight(node)
    local d = CharData()
    return d ~= nil and type(d.flights) == "table" and d.flights[node] == true
end

local landed, crossed

function ns.PlannerLandedAt(node) return landed ~= nil and landed == node end
function ns.PlannerCrossed(id) return crossed ~= nil and crossed == id end

-- Every flight point seen so far: { node, map, x, y, known } for the planner's ctx.flights.
function ns.PlannerFlightPoints()
    local out, nodes = {}, Account("plannerNodes")
    if not nodes then return out end
    for node, n in pairs(nodes) do
        if type(n) == "table" and n.map then
            local f = { node = node, map = n.map, x = n.x, y = n.y, known = ns.PlannerKnownFlight(node), name = n.name }
            SamePos(f, n)
            out[#out + 1] = f
        end
    end
    return out
end

-- The known flight point nearest to a map position, or nil.
local NEAR = 300   -- yards
local function NearestKnown(map, x, y)
    local c, wx, wy = WorldPos(map, x, y)
    local nodes = Account("plannerNodes")
    if not (c and nodes) then return nil end
    local best, bestD
    for node, n in pairs(nodes) do
        if type(n) == "table" and n.map and ns.PlannerKnownFlight(node) then
            local c2, x2, y2 = SpotPos(n)
            local d = c2 and Dist(c, wx, wy, c2, x2, y2) or huge
            if d <= NEAR and (not bestD or d < bestD or (d == bestD and tostring(node) < tostring(best))) then best, bestD = node, d end
        end
    end
    return best
end

-- The flight master's map was opened: every point we can fly from or to is known now.
local function LearnFlights()
    if not (C_TaxiMap and C_TaxiMap.GetAllTaxiNodes and TaxiNodeGetType) then return end
    local map = (GetTaxiMapID and GetTaxiMapID()) or (C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player"))
    local ok, list = pcall(C_TaxiMap.GetAllTaxiNodes, map)
    if not ok or type(list) ~= "table" then return end
    local data, nodes = CharData(true), Account("plannerNodes", true)
    if not data or not nodes then return end
    data.flights = type(data.flights) == "table" and data.flights or {}
    local learned = false
    local function Plain(v, kind) if type(v) == kind and not ns:IsSecret(v) then return v end end
    map = Plain(map, "number")
    for i, n in ipairs(list) do
        local id = type(n) == "table" and Plain(n.nodeID, "number")
        if id then                                               -- (every value is checked before it is saved)
            local pos = Plain(n.position, "table")
            local px, py = pos and Plain(pos.x, "number"), pos and Plain(pos.y, "number")
            if map and px and py then
                local name = Plain(n.name, "string")
                nodes[id] = { map = map, x = px * 100, y = py * 100, name = name and name ~= "" and name or nil }
            end
            local okT, t = pcall(TaxiNodeGetType, Plain(n.slotIndex, "number") or i)
            t = okT and Plain(t, "string") or nil
            if (t == "REACHABLE" or t == "CURRENT") and not data.flights[id] then
                data.flights[id] = true
                learned = true
            end
        end
    end
    if learned and ns.PlannerReplan then ns.PlannerReplan(ns, "flight") end
end

------------------------------------------------------------------------------------------
-- Recording trips
------------------------------------------------------------------------------------------
local takeoff, dock

local function NearDock(c, wx, wy, d, radius)
    local c2, x2, y2 = SpotPos(d)                        -- (the docks never move: worked out once)
    return c ~= nil and c2 ~= nil and Dist(c, wx, wy, c2, x2, y2) <= radius
end

local function ControlLost()
    if not (UnitOnTaxi and UnitOnTaxi("player")) then takeoff = nil; return end   -- (a stun or a fear: no flight from here)
    local map, x, y = PlayerSpot()
    takeoff = { node = map and NearestKnown(map, x, y) or nil, time = GetTime() }
end

local function ControlGained()
    local from = takeoff
    takeoff = nil
    if not from then return end                          -- a stun or a fear, not a flight
    local map, x, y = PlayerSpot()
    local node = map and NearestKnown(map, x, y)
    if not node then return end
    landed = node
    if from.node and from.node ~= node then
        local secs = GetTime() - from.time
        if secs > 0 then RecordTime("plannerFlightTimes", from.node .. "-" .. node, secs) end
    end
end

-- Every couple of seconds (and when a loading screen ends): which docks are we standing at? A crossing is timed
-- from the FIRST look within NEAR of one of its docks (of one stay there: a look away from every dock and back
-- starts the stay again) to the first look within NEAR of its other dock, when that is at least a minute and at
-- most PLANNER_CROSS_MOST seconds (reaching the far dock counts as crossed either way). So the time holds the wait at the dock, as the defaults in PLANNER_CROSSINGS
-- do. A loading screen on the way is allowed, never needed (Auberdine to Rut'theran has none), and a dock that
-- several crossings share keeps all of them in mind.
ns.PLANNER_CROSS_MOST = 900
local function DockTick()
    if InCombatLockdown and InCombatLockdown() then return end   -- (no crossing starts in a fight)
    local map, x, y = PlayerSpot()
    if not map then return end
    local hc, hx, hy = WorldPos(map, x, y)
    if not hc then return end
    local at, now = nil, GetTime()
    for _, c in ipairs(ns.PLANNER_CROSSINGS) do
        for side = 1, 2 do
            if NearDock(hc, hx, hy, side == 1 and c.a or c.b, NEAR) then
                at = at or {}
                at[c.id] = side
            end
        end
    end
    if not at then                                       -- (away from every dock: the stay at the last one is kept)
        if dock then dock.left = true end
        return
    end
    if dock and not dock.left then                       -- (still at the same docks: the stay goes on)
        local same = true
        for id, side in pairs(at) do if dock.ids[id] ~= side then same = false end end
        for id, side in pairs(dock.ids) do if at[id] ~= side then same = false end end
        if same then return end
    end
    if dock then
        local secs = now - dock.time
        for id, side in pairs(at) do
            if dock.ids[id] and dock.ids[id] ~= side then
                crossed = id                                     -- (the far dock reached: crossed, however long it took)
                if secs >= 60 and secs <= ns.PLANNER_CROSS_MOST then RecordTime("plannerCrossTimes", id, secs) end
            end
        end
    end
    dock = { ids = at, time = now }
end
ns.PlannerDockTick = DockTick

do
    local plannerWanted = ns:ReforgedRecorderWanted("FantasyGlassUI_Planner")
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "TAXIMAP_OPENED", "PLAYER_CONTROL_LOST", "PLAYER_CONTROL_GAINED", "PLAYER_ENTERING_WORLD" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Planner travel", function(_, event)
        if event == "TAXIMAP_OPENED" then LearnFlights()
        elseif event == "PLAYER_CONTROL_LOST" then ControlLost()
        elseif event == "PLAYER_CONTROL_GAINED" then ControlGained()
        elseif event == "PLAYER_ENTERING_WORLD" and plannerWanted then DockTick() end
    end))
    if plannerWanted and ns.Every then ns:Every(2, "Planner docks", DockTick) end
end

-- A new character knows no flight point and no bind place until the game shows them:
-- a plan made while it did not know says how to teach it (summary.noFlights, summary.noBind: Planner.lua),
-- until it knows.
local function Summary(st)
    if not (type(st) == "table" and st.name == ns.GUIDE_PLANNED) then return nil end
    return type(st.summary) == "table" and st.summary or nil
end
ns.GuideRegisterLine("travelFlights", function(st)
    local s = Summary(st)
    if not (s and s.noFlights) then return nil end
    local d = CharData(false)
    if d and type(d.flights) == "table" then return nil end
    return ns:Tr("Open any flight master's map once so the planner knows your flight paths")
end)
ns.GuideRegisterLine("travelBind", function(st)
    local s = Summary(st)
    if not (s and s.noBind) then return nil end
    local d = CharData(false)
    if d and type(d.bindAt) == "table" then return nil end
    return ns:Tr("Set your hearthstone once so the planner can use it")
end)

------------------------------------------------------------------------------------------
-- Travel time
------------------------------------------------------------------------------------------
local function Spot(p) return { map = p.map, x = p.x, y = p.y } end

local function FlightSeconds(ctx, a, b, d)
    local t = ctx.flightTime and ctx.flightTime(a, b)
    if type(t) ~= "number" or t <= 0 then t = d / ns.PLANNER_SPEED.flight end
    return t
end

-- The cheapest way on one continent: running, run-fly-run, or the hearthstone and a run.
local function Local(from, to, ctx, hearth)
    local c1, x1, y1 = SpotPos(from)
    local c2, x2, y2 = SpotPos(to)
    if not c2 then return huge end
    local speed = ctx.speed or ns.PLANNER_SPEED.run
    local best, legs = huge, {}
    local pts = {}
    if c1 == c2 then
        best = Dist(c1, x1, y1, c2, x2, y2) / speed
        legs = { { kind = "run", to = Spot(to), seconds = best } }
    end
    for _, f in ipairs(ctx.flights or {}) do
        if f.known and c1 == c2 then
            local c, x, y = SpotPos(f)
            if c == c1 then pts[#pts + 1] = { f = f, x = x, y = y } end
        end
    end
    for _, a in ipairs(pts) do
        local toA = Dist(c1, x1, y1, c1, a.x, a.y) / speed
        if toA < best then
            for _, b in ipairs(pts) do
                if a ~= b then
                    local fly = FlightSeconds(ctx, a.f.node, b.f.node, Dist(c1, a.x, a.y, c1, b.x, b.y))
                    local fromB = Dist(c1, b.x, b.y, c1, x2, y2) / speed
                    local total = toA + fly + fromB
                    if total < best then
                        best = total
                        legs = { { kind = "run", to = { map = a.f.map, x = a.f.x, y = a.f.y }, node = a.f.node, seconds = toA },
                                 { kind = "fly", to = { map = b.f.map, x = b.f.x, y = b.f.y }, node = b.f.node, seconds = fly },
                                 { kind = "run", to = Spot(to), seconds = fromB } }
                    end
                end
            end
        end
    end
    if hearth then
        local c, hx, hy = SpotPos(hearth)
        if c == c2 then
            local run = Dist(c, hx, hy, c2, x2, y2) / speed
            local total = ns.PLANNER_HEARTH_SECONDS + run
            if total < best then
                best = total
                legs = { { kind = "hearth", to = Spot(hearth), seconds = ns.PLANNER_HEARTH_SECONDS },
                         { kind = "run", to = Spot(to), seconds = run } }
            end
        end
    end
    return best, legs
end

-- seconds, legs. math.huge when there is no way.
function ns.PlannerTravel(from, to, ctx)
    if type(from) ~= "table" or type(to) ~= "table" or type(ctx) ~= "table" then return huge, {} end
    local best, legs = Local(from, to, ctx, ctx.hearth)
    local cross = Account("plannerCrossTimes")
    for _, c in ipairs(ctx.crossings or {}) do
        if ns.PlannerYield then ns.PlannerYield() end    -- (nothing on the main thread: the arrow asks here too; the planner's folder may not be loaded)
        if c.faction == nil or c.faction == ctx.faction then
            -- your own crossings first, then what players shared (the planner's folder, 13.5), then the crossing's own guess
            local secs = cross and tonumber(cross[c.id]) or (ns.PlannerSharedTime and ns.PlannerSharedTime("boat", c.id)) or c.seconds or 270
            for dir = 1, 2 do
                local p, q = c.a, c.b
                if dir == 2 then p, q = c.b, c.a end
                -- the ride is only a candidate when it changes the continent, or shortens the way
                local t1, l1 = Local(from, p, ctx, ctx.hearth)
                if t1 < best then
                    local t2, l2 = Local(q, to, ctx, nil)
                    if t1 + secs + t2 < best then
                        best = t1 + secs + t2
                        legs = {}
                        for _, l in ipairs(l1) do legs[#legs + 1] = l end
                        legs[#legs + 1] = { kind = "sail", to = Spot(q), crossing = c.id, seconds = secs, from = p, at = q, ship = c.ship }   -- (from, at: the two docks)
                        for _, l in ipairs(l2) do legs[#legs + 1] = l end
                    end
                end
            end
        end
    end
    if best == huge then return huge, {} end
    local speed, kept = ctx.speed or ns.PLANNER_SPEED.run, {}
    for _, l in ipairs(legs) do
        if l.kind ~= "run" or l.seconds * speed >= 1 then kept[#kept + 1] = l end   -- no zero-length runs
    end
    return best, kept
end
