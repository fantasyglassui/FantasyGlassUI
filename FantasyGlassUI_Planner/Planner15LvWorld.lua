local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
------------------------------------------------------------------------------------------
-- (15.0) Levelling, part three: the world around the route (ideas A4, A5, A7, A13, A15, A17, A20).
--   * Grind spots (/fgui guide grind): the best places to grind at your level on your continent, the experience an
--     hour each gives at your kill rate, and whether there are enough monsters to keep going while they come back.
--   * Hearthstone planner (/fgui guide hearth): the inn nearest where the rest of your route goes, and whether your
--     hearthstone is set there. Said once in chat when you open the game menu to log out (with "Suggest an inn when
--     you stop" on), when the stone is set somewhere else.
--   * Zone completion (/fgui guide zones): for each zone you are in, have been in this week or the route goes to,
--     quests done, left and worth doing now, with a bar; a click makes finishing that zone the goal.
--   * Flight points to learn (/fgui guide flights): flight masters you have not met that the route passes close to.
--   * Breadcrumbs (/fgui guide leads): quests you can take here that are handed in in the zone your route goes to next.
--   * Safety for my class (the planner window): the Safety slider set for how well your class does alone.
--   * Route checkpoints (/fgui guide checkpoint, the panel's "..." menu): save the point you are at, go off on a
--     detour, then go back to it: the route you saved comes back and is not planned again until you get there.
------------------------------------------------------------------------------------------
local format, floor, max, min = string.format, math.floor, math.max, math.min
local ipairs, pairs, type, tonumber, pcall = ipairs, pairs, type, tonumber, pcall

local Num = ns.PlannerReadNumber
local Planned = ns.PlannerIsPlanned
local function Clean(s)
    if type(s) ~= "string" or ns:IsSecret(s) then return nil end
    s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("[|\r\n]", " "):gsub("^%s+", ""):gsub("%s+$", "")
    return s ~= "" and s or nil
end
local function Rec(create) return ns.PlannerCharRecord and ns.PlannerCharRecord(create) or nil end
local function Zone(map) return map and ns.PlannerMapName and ns.PlannerMapName(map) or "?" end
-- The zone a map belongs to (a city or a cave goes up to its zone).
local function ZoneOf(map, x, y)
    map = tonumber(map)
    if not map then return nil end
    local z = ns.PlannerZoneAt and ns.PlannerZoneAt(map, x, y)
    if z then return z end
    local chain = ns.PlannerZoneMaps and ns.PlannerZoneMaps(map) or { map }
    return chain[#chain]
end
-- The planned route's steps from the one you are on: steps, at (nil when you follow no plan).
local function RouteSteps()
    local st = ns.GuideState and ns.GuideState()
    if not Planned(st) then return nil end
    local guide = ns:GuideGet(st.name)
    if type(guide) ~= "table" or type(guide.steps) ~= "table" then return nil end
    return guide.steps, tonumber(st.at) or 1, st
end
local function Yards(a, b)
    if not (ns.PlannerWorldPos and type(a) == "table" and type(b) == "table") then return math.huge end
    local ca, ax, ay = ns.PlannerWorldPos(a.map, a.x, a.y)
    local cb, bx, by = ns.PlannerWorldPos(b.map, b.x, b.y)
    if not ca or ca ~= cb then return math.huge end
    return ((ax - bx) ^ 2 + (ay - by) ^ 2) ^ 0.5
end

------------------------------------------------------------------------------------------
-- A4: grind spots
------------------------------------------------------------------------------------------
ns.PLANNER_RESPAWN_SECONDS = 300        -- most monsters out in the world come back in about five minutes (check in game)

-- Is there room to keep killing at `count` monsters while they come back? (Kills an hour, the respawn time.)
function ns.PlannerGrindNote(count, killsPerHour)
    count, killsPerHour = tonumber(count) or 0, tonumber(killsPerHour) or ns.PLANNER_GRIND_KILLS or 60
    local need = math.ceil(killsPerHour * ns.PLANNER_RESPAWN_SECONDS / 3600)
    if count >= need * 2 then return format(ns:Tr("Plenty of monsters: they come back in about %d min, long before you run out."), floor(ns.PLANNER_RESPAWN_SECONDS / 60)) end
    if count >= need then return format(ns:Tr("Enough monsters to keep going while they come back (about %d min)."), floor(ns.PLANNER_RESPAWN_SECONDS / 60)) end
    return format(ns:Tr("Only %d monsters: they come back in about %d min, so you will wait, or share them."), count, floor(ns.PLANNER_RESPAWN_SECONDS / 60))
end
-- Experience an hour at a spot: your kill rate (measured, else ns.PLANNER_GRIND_KILLS), at the spot's monster level.
function ns.PlannerGrindXPH(level, mobLevel, killsPerHour)
    level, mobLevel = tonumber(level) or 1, tonumber(mobLevel) or tonumber(level) or 1
    killsPerHour = tonumber(killsPerHour) or ns.PLANNER_GRIND_KILLS or 60
    local ratio = ns.PlannerKillRatio and ns.PlannerKillRatio(mobLevel - level) or 1
    return floor(killsPerHour * ns.PlannerKillXP(level, mobLevel) * ratio + 0.5)
end
local function GrindWork()
    local ctx = ns.PlannerContext and ns.PlannerContext()
    local src = type(ctx) == "table" and ctx.source
    if type(src) ~= "table" or type(src.grindSpots) ~= "function" then return false end
    local level = tonumber(ctx.level) or 1
    local d = Rec(false)
    local kph = type(d) == "table" and Num(d.killsPerHour) and d.killsPerHour > 0 and d.killsPerHour or nil
    local out = { kph = kph, spots = {} }
    for _, s in ipairs(src.grindSpots(level) or {}) do
        if type(s) == "table" and Num(s.count) then
            local secs = type(ctx.here) == "table" and ns.PlannerTravel and ns.PlannerTravel(ctx.here, s, ctx) or nil
            out.spots[#out.spots + 1] = { name = Clean(s.name) or "?", map = s.map, x = s.x, y = s.y, count = s.count, mobLevel = s.mobLevel,
                xph = ns.PlannerGrindXPH(level, s.mobLevel, kph), travel = (type(secs) == "number" and secs < math.huge) and secs or nil }
        end
    end
    return out
end
function ns.PlannerGrindLines(r)
    if type(r) ~= "table" then return { { left = ns:Tr("Grind spots need Questie's monster data."), tone = "dim" } } end
    if #r.spots == 0 then return { { left = ns:Tr("No grind spot found on this continent at your level."), tone = "dim" } } end
    local lines = {}
    for _, s in ipairs(r.spots) do
        lines[#lines + 1] = { left = format(ns:Tr("%s (level %d) in %s, %d, %d"), s.name, tonumber(s.mobLevel) or 0, Zone(s.map), floor(tonumber(s.x) or 0), floor(tonumber(s.y) or 0)),
            right = format(ns:Tr("%s xp an hour"), tostring(s.xph)), click = function()
                if ns.SetWaypoint then pcall(ns.SetWaypoint, ns, tonumber(s.x) or 0, tonumber(s.y) or 0, s.name, tonumber(s.map), true) end
            end }
        local more = ns.PlannerGrindNote(s.count, r.kph)
        if s.travel then more = format(ns:Tr("%d min away."), max(1, math.ceil(s.travel / 60))) .. " " .. more end
        lines[#lines + 1] = { left = more, tone = "dim", indent = 14, wrap = true }
    end
    lines[#lines + 1] = { left = r.kph and format(ns:Tr("At your %d kills an hour."), floor(r.kph + 0.5))
        or format(ns:Tr("At %d kills an hour, until yours is measured."), ns.PLANNER_GRIND_KILLS or 60), tone = "faint" }
    return lines
end
local GRIND = { key = "PlanGrind", title = "Grind spots", note = "Monsters up to two levels above you, not elite.", work = GrindWork,
    lines = function(r) return ns.PlannerGrindLines(r) end, keep = 300, width = 540 }
function ns:PlannerGrindPage() return ns.PlannerLvPage(GRIND) end
ns.GuideRegisterCommand("grind", function() return ns:PlannerGrindPage() and true or false end)

------------------------------------------------------------------------------------------
-- A5: the hearthstone planner
------------------------------------------------------------------------------------------
ns.PLANNER_HEARTH_STEPS = 40            -- route steps looked at for where tomorrow goes
-- Where the rest of the route mostly goes: the zone with the most placed steps from `at` on, and the middle of them.
function ns.PlannerRouteCentre(steps, at)
    if type(steps) ~= "table" then return nil end
    local by, order = {}, {}
    for i = tonumber(at) or 1, min(#steps, (tonumber(at) or 1) + ns.PLANNER_HEARTH_STEPS) do
        local s = steps[i]
        if type(s) == "table" and s.quest and s.map and s.x and s.y then
            local z = ZoneOf(s.map, s.x, s.y) or s.map
            local e = by[z]
            if not e then e = { zone = z, n = 0, list = {} }; by[z] = e; order[#order + 1] = e end
            e.n = e.n + 1
            e.list[#e.list + 1] = s
        end
    end
    local best
    for _, e in ipairs(order) do if not best or e.n > best.n then best = e end end
    if not best then return nil end
    local mid = best.list[floor((#best.list + 1) / 2)]
    return { zone = best.zone, map = mid.map, x = mid.x, y = mid.y, n = best.n }
end
-- The advice: { inn = place, zone, already = true when the stone is set there } or nil.
function ns.PlannerHearthAdvice(centre, inns, bindSpot)
    if type(centre) ~= "table" or type(inns) ~= "table" then return nil end
    local best, bestD
    for _, p in ipairs(inns) do
        ns.PlannerYield()
        local d = Yards(centre, p)
        if d < math.huge and (not bestD or d < bestD) then best, bestD = p, d end
    end
    if not best then return nil end
    local already = type(bindSpot) == "table" and Yards(bindSpot, best) <= (ns.PLANNER_HUB_YARDS or 150)
    return { inn = best, zone = centre.zone, yards = bestD, already = already and true or false }
end
local function HearthWork()
    local steps, at = RouteSteps()
    if not steps then return { none = true } end
    local ctx = ns.PlannerContext and ns.PlannerContext()
    if type(ctx) ~= "table" then return false end
    local centre = ns.PlannerRouteCentre(steps, at)
    if not centre then return { none = true } end
    local a = ns.PlannerHearthAdvice(centre, ns.PlannerPlaces(ctx, "innkeeper"), ctx.bindSpot)
    if not a then return { noInn = true, zone = centre.zone } end
    a.bind = ctx.bind
    a.name = Clean(a.inn.name) or ns:Tr("an inn")
    a.innZone = ZoneOf(a.inn.map, a.inn.x, a.inn.y) or a.inn.map
    return a
end
function ns.PlannerHearthLines(a)
    if type(a) ~= "table" then return { { left = ns:Tr("The planner can't work this out just now."), tone = "dim" } } end
    if a.none then return { { left = ns:Tr("Plan your route first: the hearthstone goes where the route goes next."), tone = "dim" } } end
    if a.noInn then return { { left = format(ns:Tr("No inn known near %s."), Zone(a.zone)), tone = "dim" } } end
    local lines = {}
    lines[#lines + 1] = { left = format(ns:Tr("Your route goes on in %s."), Zone(a.zone)) }
    if a.already then
        lines[#lines + 1] = { left = format(ns:Tr("Your hearthstone is set at %s: good for tomorrow."), a.name), tone = "good" }
    else
        lines[#lines + 1] = { left = format(ns:Tr("Set your hearthstone at %s in %s before you log out."), a.name, Zone(a.innZone)), tone = "warn", wrap = true }
        if a.bind then lines[#lines + 1] = { left = format(ns:Tr("It is set at %s now."), a.bind), tone = "dim" } end
        lines[#lines + 1] = { left = ns:Tr("Point the arrow there"), action = true, click = function()
            if ns.SetWaypoint then pcall(ns.SetWaypoint, ns, tonumber(a.inn.x) or 0, tonumber(a.inn.y) or 0, a.name, tonumber(a.inn.map), true) end
        end }
    end
    return lines
end
local HEARTH = { key = "PlanHearth", title = "Hearthstone for tomorrow", work = HearthWork, lines = function(r) return ns.PlannerHearthLines(r) end, width = 480, height = 220 }
function ns:PlannerHearthPage() return ns.PlannerLvPage(HEARTH, true) end
ns.GuideRegisterCommand("hearth", function() return ns:PlannerHearthPage() and true or false end)
-- The game menu opened (as you log out; PlannerAdvice.lua's hook): said once a session per inn, when the stone is set elsewhere.
do
    local said = {}
    local function Say()
        if not (ns.db and ns.db.plannerInn ~= false) or not RouteSteps() then return end
        if InCombatLockdown and InCombatLockdown() then return end
        ns.PlannerJob(function()
            local a = HearthWork()
            if type(a) == "table" and a.inn and not a.already then
                local k = tostring(a.inn.map) .. ":" .. tostring(a.inn.x) .. ":" .. tostring(a.inn.y)
                if not said[k] then
                    said[k] = true
                    ns:Print("For tomorrow's route, set your hearthstone at %s in %s.", a.name, Zone(a.innZone))
                end
            end
            return true
        end, "hearth15")
    end
    ns.PlannerHearthSay = Say                 -- (called from the game menu's OnShow hook in PlannerAdvice.lua)
end

------------------------------------------------------------------------------------------
-- A7: zone completion
------------------------------------------------------------------------------------------
-- One zone's count from its quests: done, left (could still take or are in your log), worth (left and in your level window).
-- quests = { { done, open, level, minLevel, repeatable } }.
function ns.PlannerZoneCount(quests, level)
    level = tonumber(level) or 1
    local c = { done = 0, left = 0, worth = 0 }
    for _, q in ipairs(type(quests) == "table" and quests or {}) do
        if not q.repeatable then
            if q.done then c.done = c.done + 1
            elseif q.open then
                c.left = c.left + 1
                local lv = tonumber(q.level) or 0
                if (tonumber(q.minLevel) or 1) <= level and lv >= level - 4 and lv <= level + 2 then c.worth = c.worth + 1 end
            end
        end
    end
    c.total = c.done + c.left
    return c
end
local function ZonesWork()
    local ctx = ns.PlannerContext and ns.PlannerContext()
    local src = type(ctx) == "table" and ctx.source
    if type(src) ~= "table" or type(src.mapQuests) ~= "function" or src.kind ~= "questie" then return false end
    local zones, order = {}, {}
    local function Add(map, x, y)
        local z = ZoneOf(map, x, y)
        if z and not zones[z] then zones[z] = true; order[#order + 1] = z end
    end
    if type(ctx.here) == "table" then Add(ctx.here.map, ctx.here.x, ctx.here.y) end
    local steps, at = RouteSteps()
    for i = at or 1, steps and #steps or 0 do
        local s = steps[i]
        if type(s) == "table" and s.map then Add(s.map, s.x, s.y) end
    end
    local wk = ns.PlannerDaysSum and ns.PlannerDaysSum(ns.PlannerDaysOf and ns.PlannerDaysOf() or nil, ns.Today(), 0, 6)
    for map in pairs(type(wk) == "table" and wk.z or {}) do Add(map) end
    local out = {}
    for i, z in ipairs(order) do
        if i > 10 then break end
        local qs = {}
        for _, id in ipairs(src.mapQuests(z) or {}) do
            ns.PlannerYield()
            local done = ctx.done(id)
            local rec = src.quest(id)
            if type(rec) == "table" then
                qs[#qs + 1] = { done = done, open = not done and (rec.doable or ctx.onQuest(id)), level = rec.level, minLevel = rec.minLevel, repeatable = rec.repeatable }
            end
        end
        local c = ns.PlannerZoneCount(qs, ctx.level)
        if c.total > 0 then c.map = z; out[#out + 1] = c end
    end
    return out
end
function ns.PlannerZonesLines(list)
    if type(list) ~= "table" then return { { left = ns:Tr("Zone completion needs Questie's quest data."), tone = "dim" } } end
    if #list == 0 then return { { left = ns:Tr("No zones with quests to show yet."), tone = "dim" } } end
    local lines = {}
    for _, c in ipairs(list) do
        lines[#lines + 1] = { left = Zone(c.map), right = format(ns:Tr("%d of %d done"), c.done, c.total), bar = c.total > 0 and c.done / c.total or nil,
            click = function()
                if ns.PlannerSetZoneGoal then ns.PlannerSetZoneGoal(c.map); ns:Print("Goal: Finish %s", Zone(c.map)) end
            end }
        lines[#lines + 1] = { left = format(ns:Tr("%d left, %d worth doing at your level"), c.left, c.worth), tone = "dim", indent = 14 }
    end
    lines[#lines + 1] = { left = ns:Tr("Click a zone to make finishing it your goal."), tone = "faint" }
    return lines
end
local ZONES = { key = "PlanZones", title = "Zone completion", work = ZonesWork, lines = function(r) return ns.PlannerZonesLines(r) end, keep = 60 }
function ns:PlannerZonesPage() return ns.PlannerLvPage(ZONES) end
ns.GuideRegisterCommand("zones", function() return ns:PlannerZonesPage() and true or false end)

------------------------------------------------------------------------------------------
-- A13: flight points the route passes
------------------------------------------------------------------------------------------
ns.PLANNER_FLIGHT_NEAR = 600            -- yards from a step of the route

-- The unknown flight points within reach of the route: { { node, name, map, x, y, yards, step } } nearest first.
function ns.PlannerFlightsOnRoute(flights, steps, at)
    local out = {}
    if type(flights) ~= "table" or type(steps) ~= "table" then return out end
    for _, f in ipairs(flights) do
        if type(f) == "table" and not f.known and f.map then
            local best, bestStep
            for i = tonumber(at) or 1, #steps do
                local s = steps[i]
                if type(s) == "table" and s.map and s.x and s.y then
                    if s.kind == "learnflight" and s.node == f.node then best, bestStep = 0, i; break end
                    local d = Yards(f, s)
                    if d <= ns.PLANNER_FLIGHT_NEAR and (not best or d < best) then best, bestStep = d, i end
                end
            end
            if best then out[#out + 1] = { node = f.node, name = Clean(f.name), map = f.map, x = f.x, y = f.y, yards = best, step = bestStep } end
        end
    end
    table.sort(out, function(a, b) if a.step ~= b.step then return a.step < b.step end return tostring(a.node) < tostring(b.node) end)
    return out
end
function ns.PlannerFlightsLines(list, any)
    if not any then return { { left = ns:Tr("Open a flight master's map once, on any character, so the planner knows the flight points."), tone = "dim", wrap = true } } end
    if type(list) ~= "table" then return { { left = ns:Tr("Plan your route first."), tone = "dim" } } end
    if #list == 0 then return { { left = ns:Tr("You know every flight point your route passes."), tone = "good" } } end
    local lines = {}
    for _, f in ipairs(list) do
        lines[#lines + 1] = { left = format("%s (%s)", f.name or ns:Tr("Flight master"), Zone(f.map)),
            right = f.yards == 0 and ns:Tr("on the route") or format(ns:Tr("near step %d"), f.step) }
    end
    if ns.db and ns.db.plannerLearnFlights == false then
        lines[#lines + 1] = { left = ns:Tr("\"Learn new flight points on the way\" is off: the route does not stop at them."), tone = "faint", wrap = true }
    end
    return lines
end
function ns:PlannerFlightsPage()
    local steps, at = RouteSteps()
    local flights = ns.PlannerFlightPoints and ns.PlannerFlightPoints() or {}
    local list = steps and ns.PlannerFlightsOnRoute(flights, steps, at) or nil
    return ns:ShowList("PlanFlights", "Flight points to learn", ns.PlannerFlightsLines(list, #flights > 0), "Flight masters you have not met, close to your route.", 480, 300)
end
ns.GuideRegisterCommand("flights", function() return ns:PlannerFlightsPage() and true or false end)

------------------------------------------------------------------------------------------
-- A15: breadcrumbs into the next zone
------------------------------------------------------------------------------------------
-- The zone the route goes to next: the first placed step in another zone than `here`'s.
function ns.PlannerNextZone(steps, at, hereZone)
    if type(steps) ~= "table" then return nil end
    for i = tonumber(at) or 1, #steps do
        local s = steps[i]
        if type(s) == "table" and s.map and s.x and s.y then
            local z = ZoneOf(s.map, s.x, s.y)
            if z and z ~= hereZone then return z end
        end
    end
    return nil
end
-- Is this quest a lead into `zone`: taken in `fromZone`, handed in in `zone`? (zoneOf(spot) -> zone)
function ns.PlannerLeadsInto(rec, fromZone, zone, zoneOf)
    if type(rec) ~= "table" or not zone then return false end
    local s, e = type(rec.starts) == "table" and rec.starts[1], type(rec.ends) == "table" and rec.ends[1]
    if type(e) ~= "table" or zoneOf(e) ~= zone then return false end
    return type(s) == "table" and zoneOf(s) == fromZone
end
local function LeadsWork()
    local ctx = ns.PlannerContext and ns.PlannerContext()
    local src = type(ctx) == "table" and ctx.source
    if type(src) ~= "table" or type(src.ids) ~= "function" or type(ctx.here) ~= "table" then return false end
    local here = ZoneOf(ctx.here.map, ctx.here.x, ctx.here.y)
    local steps, at = RouteSteps()
    local nextZone = steps and ns.PlannerNextZone(steps, at, here) or nil
    if not nextZone then return { here = here } end
    local cache = {}
    local function Of(s)
        local k = tostring(s.map) .. ":" .. floor((tonumber(s.x) or 0) / 5) .. ":" .. floor((tonumber(s.y) or 0) / 5)
        if cache[k] == nil then cache[k] = ZoneOf(s.map, s.x, s.y) or false end
        return cache[k] or nil
    end
    local level = tonumber(ctx.level) or 1
    local take, carry = {}, {}
    for _, id in ipairs(src.ids()) do
        ns.PlannerYield()
        local logged = ctx.onQuest(id)
        if logged or not src.inRange or src.inRange(id, level, level - 8, level + 3) then
            local rec = src.quest(id)
            if type(rec) == "table" and not rec.repeatable then
                local e = type(rec.ends) == "table" and rec.ends[1]
                if logged then
                    if type(e) == "table" and Of(e) == nextZone then carry[#carry + 1] = Clean(rec.name) or ("#" .. id) end
                elseif rec.doable and not ctx.done(id) and (tonumber(rec.minLevel) or 1) <= level and ns.PlannerLeadsInto(rec, here, nextZone, Of) then
                    take[#take + 1] = { name = Clean(rec.name) or ("#" .. id), xp = tonumber(rec.xp) or 0, start = rec.starts[1] }
                end
            end
        end
    end
    table.sort(take, function(a, b) if a.xp ~= b.xp then return a.xp > b.xp end return a.name < b.name end)
    table.sort(carry)
    return { here = here, nextZone = nextZone, take = take, carry = carry }
end
function ns.PlannerLeadsLines(r)
    if type(r) ~= "table" then return { { left = ns:Tr("The planner can't work this out just now."), tone = "dim" } } end
    if not r.nextZone then return { { left = format(ns:Tr("Your route stays in %s for now."), Zone(r.here)), tone = "dim" } } end
    local lines = { { left = format(ns:Tr("Next zone on your route: %s"), Zone(r.nextZone)) } }
    if #r.take == 0 and #r.carry == 0 then
        lines[#lines + 1] = { left = format(ns:Tr("No quest here leads into %s."), Zone(r.nextZone)), tone = "dim" }
        return lines
    end
    if #r.take > 0 then
        lines[#lines + 1] = { left = ns:AccentHex() .. format(ns:Tr("Take these in %s before you go"), Zone(r.here)) .. "|r" }
        for i, q in ipairs(r.take) do
            if i > 10 then break end
            local s = q.start
            lines[#lines + 1] = { left = q.name, right = q.xp > 0 and format(ns:Tr("%d xp"), q.xp) or nil, indent = 14, click = function()
                if s and ns.SetWaypoint then pcall(ns.SetWaypoint, ns, tonumber(s.x) or 0, tonumber(s.y) or 0, q.name, tonumber(s.map), true) end
            end }
        end
    end
    if #r.carry > 0 then
        lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("In your log, handed in there") .. "|r" }
        for i, name in ipairs(r.carry) do
            if i > 10 then break end
            lines[#lines + 1] = { left = name, indent = 14 }
        end
    end
    return lines
end
local LEADS = { key = "PlanLeads", title = "Quests that lead on", work = LeadsWork, lines = function(r) return ns.PlannerLeadsLines(r) end, keep = 120 }
function ns:PlannerLeadsPage() return ns.PlannerLvPage(LEADS) end
ns.GuideRegisterCommand("leads", function() return ns:PlannerLeadsPage() and true or false end)

------------------------------------------------------------------------------------------
-- A17: Safety for my class. How well each class does alone, as a Safety for the slider (more for those who
-- struggle alone, none for those who solo well).
------------------------------------------------------------------------------------------
ns.PLANNER_CLASS_SAFETY = { WARRIOR = 40, ROGUE = 30, PRIEST = 30, MAGE = 30, DRUID = 20, SHAMAN = 20, PALADIN = 10, HUNTER = 0, WARLOCK = 0 }
function ns.PlannerClassSafety(class)
    return ns.PLANNER_CLASS_SAFETY[class] or 20
end
function ns.PlannerApplyClassSafety()
    local class = ns.PlannerClassToken and ns.PlannerClassToken()
    if not (class and ns.PlannerSetWeight) then return false end
    local v = ns.PlannerClassSafety(class)
    ns:Print("Safety set to %d for your class. Move the slider to change it.", v)
    return ns.PlannerSetWeight("safety", v)                                -- (it plans again)
end

------------------------------------------------------------------------------------------
-- A20: route checkpoints
------------------------------------------------------------------------------------------
local function Copy(v, depth)
    if type(v) ~= "table" then return (type(v) == "function") and nil or v end
    if (depth or 0) > 6 then return nil end
    local out = {}
    for k, x in pairs(v) do
        if type(k) ~= "table" and type(x) ~= "function" then out[k] = Copy(x, (depth or 0) + 1) end
    end
    return out
end
ns.PlannerCheckpointCopy = Copy
local hold                                -- the saved step to reach before the route is planned again (memory only)

function ns.PlannerCheckpoint() local r = Rec(false); return r and type(r.checkpoint) == "table" and r.checkpoint or nil end
-- Save the point you are at on the planned route.
function ns.PlannerCheckpointSave()
    local steps, at, st = RouteSteps()
    if not steps or type(st.plan) ~= "table" then return false end
    local r = Rec(true)
    if not r then return false end
    local step = steps[at]
    local okT, text = pcall(ns.GuideStepBase, step)
    local okN, now = pcall(time)
    r.checkpoint = { plan = Copy(st.plan), at = at, ticked = Copy(st.ticked or {}), text = okT and Clean(text) or nil, t = okN and Num(now) or nil }
    ns:Print("Saved this point in the route: step %d. \"Back to the saved point\" in the panel's menu returns to it.", at)
    if ns.GuideRedraw then ns:GuideRedraw() end
    return true
end
-- Go back to it: the saved route, at the saved step; no new plan until you have done that step.
function ns.PlannerCheckpointBack()
    local cp = ns.PlannerCheckpoint()
    if not (cp and type(cp.plan) == "table" and type(cp.plan.steps) == "table" and ns.GuideSetPlan) then return false end
    local st = ns.GuideState and ns.GuideState()
    ns:GuideSetPlan(Copy(cp.plan), type(st) == "table" and st.summary or nil)
    st = ns.GuideState and ns.GuideState()
    if type(st) ~= "table" then return false end
    st.at, st.ticked = tonumber(cp.at) or 1, Copy(cp.ticked or {})
    hold = st.at
    if ns.GuideAdvance then ns:GuideAdvance() end
    ns:Print("Back to the saved point: %s", cp.text or ("" .. tostring(cp.at)))
    return true
end
function ns.PlannerCheckpointClear()
    local r = Rec(false)
    if r then r.checkpoint = nil end
    hold = nil
    if ns.GuideRedraw then ns:GuideRedraw() end
    return true
end
function ns.PlannerCheckpointHold() return hold end
-- While on the way back, only Plan my route, Plan again and a changed setting make a new plan.
ns.PlannerHook("replan", "checkpoint15", function(reason)
    if hold and reason ~= "again" and reason ~= "start" and reason ~= "settings" then
        local _, at = RouteSteps()
        if at and at <= hold then return false end
        hold = nil
    end
    return nil
end)
ns.GuideRegisterAdvance("checkpoint15", function(st, _, _, at)
    if hold and (not Planned(st) or (tonumber(at) or 0) > hold) then hold = nil end
end)
ns.GuideRegisterAction("panel", "checkpointSave15", "Save this point in the route", function() ns.PlannerCheckpointSave() end,
    function() return RouteSteps() ~= nil end)
ns.GuideRegisterAction("panel", "checkpointBack15", "Back to the saved point", function() ns.PlannerCheckpointBack() end,
    function() return ns.PlannerCheckpoint() ~= nil end)
ns.GuideRegisterLine("checkpoint15", function(st)
    if hold and Planned(st) then return format(ns:Tr("On the way back to the saved point (step %d)."), hold) end
    return nil
end)
ns.GuideRegisterCommand("checkpoint", function(rest)
    rest = type(rest) == "string" and rest:lower() or ""
    if rest:match("back") then return ns.PlannerCheckpointBack() end
    if rest:match("clear") then ns.PlannerCheckpointClear(); ns:Print("The saved point is cleared."); return true end
    return ns.PlannerCheckpointSave()
end)

ns.FolderFileDone("planner", "Planner15LvWorld.lua")
