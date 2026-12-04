local ns = _G.FantasyGlassUI
if type(ns) ~= "table" then return end
------------------------------------------------------------------------------------------
-- (14.5) Danger on the route. After a route is made (a "route" hook), each step that leads somewhere risky is
-- marked: step.danger = { elite = true, above = levels, died = true, zone = "contested" | "hostile" }:
--   * elite: the quest is an elite one (its pick-up and its objectives);
--   * above: a kill objective of the quest is that many levels above you (ns.PLANNER_DANGER_LEVELS or more);
--   * died: you died within a hub's reach of the step at this level or the one before (the planner's own deaths);
--   * zone: the first step in a zone where the other faction's players are about (contested) or that is
--     their land (hostile): the kind the game named when you were there (PlannerRecords' zone kinds), else
--     the classic zones whose kind never changes.
-- The panel says it in one faint line, for the step you are on or the next marked one, and "Plan a safer way"
-- (the step's menu and the panel's) raises the Safety slider to ns.PLANNER_SAFER and plans again: the route then
-- keeps away from such hubs (ns.PlannerDanger, PlannerPace.lua). Nothing is avoided by itself: the marks only say.
-- The switch: plannerDanger (the planner window, "Time, style and sliders").
------------------------------------------------------------------------------------------
local ipairs, type, tonumber, pairs = ipairs, type, tonumber, pairs
local format, max, min = string.format, math.max, math.min

ns.PLANNER_SAFER = 60                   -- the Safety a "Plan a safer way" asks for (when yours is lower)
ns.PLANNER_DANGER_AHEAD = 4             -- the panel looks this many steps ahead for a marked one
ns.PLANNER_DANGER_ZONE_SCORE = 0.5      -- what a contested or hostile hub adds to its danger (ns.PlannerDanger)

-- The classic zones whose kind is the same on every realm (uiMap ids): fought over by both sides, and each
-- side's own lands. A zone you have been in goes by what the game said there instead.
ns.PLANNER_CONTESTED_MAPS = {
    [1416] = true, [1417] = true, [1418] = true, [1419] = true, [1422] = true, [1423] = true, [1424] = true, [1425] = true,
    [1427] = true, [1428] = true, [1430] = true, [1434] = true, [1435] = true, [1440] = true, [1441] = true, [1442] = true,
    [1443] = true, [1444] = true, [1445] = true, [1446] = true, [1447] = true, [1448] = true, [1449] = true, [1451] = true,
    [1452] = true,
}
ns.PLANNER_FACTION_MAPS = {
    Alliance = { [1426] = true, [1429] = true, [1432] = true, [1436] = true, [1438] = true, [1439] = true, [1453] = true, [1455] = true, [1457] = true },
    Horde = { [1411] = true, [1412] = true, [1413] = true, [1420] = true, [1421] = true, [1454] = true, [1456] = true, [1458] = true },
}

local function On() return not (ns.db and ns.db.plannerDanger == false) end
local function Num(v) if type(v) == "number" and not ns:IsSecret(v) then return v end end

-- "contested", "hostile" or nil for a zone map, to someone of `faction` ("Alliance" or "Horde").
function ns.PlannerZoneDanger(zone, faction)
    zone = tonumber(zone)
    if not zone then return nil end
    local learned = type(ns.root) == "table" and type(ns.root.plannerZonePvP) == "table" and ns.root.plannerZonePvP[zone] or nil
    if learned == "contested" or learned == "hostile" then return learned end
    if learned ~= nil then return nil end                    -- (the game said friendly, a sanctuary...: so it is)
    if ns.PLANNER_CONTESTED_MAPS[zone] then return "contested" end
    for side, maps in pairs(ns.PLANNER_FACTION_MAPS) do
        if maps[zone] and faction ~= nil and side ~= faction then return "hostile" end
    end
    return nil
end

-- What a hub's own zone adds to its danger: ns.PLANNER_DANGER_ZONE_SCORE in a contested or hostile zone, else 0.
-- (Its zone is looked up once a plan per map: ctx.zoneDanger.)
function ns.PlannerHubZoneDanger(hub, ctx)
    if not On() or type(hub) ~= "table" or type(ctx) ~= "table" or not tonumber(hub.map) then return 0 end
    ctx.zoneDanger = type(ctx.zoneDanger) == "table" and ctx.zoneDanger or {}
    local k = hub.map
    if ctx.zoneDanger[k] == nil then
        local zone = ns.PlannerZoneAt and ns.PlannerZoneAt(hub.map, hub.x, hub.y) or hub.map
        ctx.zoneDanger[k] = ns.PlannerZoneDanger(zone, ctx.faction) or false
    end
    return ctx.zoneDanger[k] and ns.PLANNER_DANGER_ZONE_SCORE or 0
end

-- The marks of one step: a table, or nil when there is nothing to say. `rec`: its quest's record, or nil.
function ns.PlannerStepDanger(step, rec, ctx)
    if type(step) ~= "table" or type(ctx) ~= "table" then return nil end
    local level = tonumber(ctx.level) or 1
    local d, any = {}, false
    if type(rec) == "table" and (step.kind == "accept" or step.kind == "do") then
        if rec.elite and not rec.dungeon then d.elite, any = true, true end
        if step.kind == "do" then
            local top
            for _, o in ipairs(type(rec.objectives) == "table" and rec.objectives or {}) do
                local ml = type(o) == "table" and tonumber(o.mobLevel)
                if ml and o.kind == "kill" and ml and ml >= level + (ns.PLANNER_DANGER_LEVELS or 3) then top = max(top or 0, ml - level) end
            end
            if top then d.above, any = top, true end
        end
    end
    if type(ctx.deaths) == "table" and step.map and step.x and step.y and ns.PlannerSpotPos then
        local sc, sx, sy = ns.PlannerSpotPos(step)
        local reach = ns.PLANNER_HUB_YARDS or 150
        for _, death in ipairs(sc and ctx.deaths or {}) do
            ns.PlannerYield()
            local dl = type(death) == "table" and tonumber(death.level) or nil
            if dl and dl <= level and dl >= level - (ns.PLANNER_DEATH_LEVELS or 1) then
                local dc, dx, dy = ns.PlannerSpotPos(death)
                if dc == sc and (dx - sx) ^ 2 + (dy - sy) ^ 2 <= reach * reach then d.died, any = true, true; break end
            end
        end
    end
    return any and d or nil
end

-- "route": mark the steps. The zone mark goes on the first placed step in each new contested or hostile zone.
local function RouteDanger(guide, summary, ctx, c)
    if not On() or type(guide) ~= "table" or type(guide.steps) ~= "table" then return end
    c = type(c) == "table" and c or ctx
    local Candidate = type(c.candidate) == "function" and c.candidate or function() return nil end
    local zoneOf, last, marked = {}, nil, 0
    local function Zone(s)
        local k = tostring(s.map) .. ":" .. tostring(s.x) .. ":" .. tostring(s.y)
        if zoneOf[k] == nil then zoneOf[k] = (ns.PlannerZoneAt and ns.PlannerZoneAt(s.map, s.x, s.y)) or tonumber(s.map) or false end
        return zoneOf[k] or nil
    end
    local here = type(ctx.here) == "table" and ctx.here or nil
    if here and here.map then last = Zone(here) end
    for _, s in ipairs(guide.steps) do
        ns.PlannerYield()
        if type(s) == "table" then
            local d = ns.PlannerStepDanger(s, type(s.quest) == "number" and Candidate(s.quest) or nil, c)
            if s.map and s.x and s.y then
                local zone = Zone(s)
                if zone and zone ~= last then
                    local kind = ns.PlannerZoneDanger(zone, ctx.faction)
                    if kind then d = d or {}; d.zone = kind end
                    last = zone
                end
            end
            s.danger = d
            if d then marked = marked + 1 end
        end
    end
    if type(summary) == "table" then summary.danger = marked > 0 and marked or nil end
end
ns.PlannerHook("route", "danger14_5", RouteDanger)

-- The words for a step's marks: "an elite quest; monsters 4 levels above you", or nil.
function ns.PlannerDangerText(d)
    if type(d) ~= "table" then return nil end
    local parts = {}
    if d.elite then parts[#parts + 1] = ns:Tr("an elite quest") end
    local above = tonumber(d.above)
    if above and above > 0 then parts[#parts + 1] = format(ns:TrN(above, "monsters 1 level above you", "monsters %d levels above you"), above) end
    if d.died then parts[#parts + 1] = ns:Tr("you died here before") end
    if d.zone == "contested" then parts[#parts + 1] = ns:Tr("a contested zone: the other faction's players are about")
    elseif d.zone == "hostile" then parts[#parts + 1] = ns:Tr("the other faction's land") end
    return #parts > 0 and table.concat(parts, "; ") or nil
end

local function Planned(st) return type(st) == "table" and st.name ~= nil and st.name == ns.GUIDE_PLANNED end

-- The panel's line: the step you are on, or the next marked one within ns.PLANNER_DANGER_AHEAD steps.
function ns.PlannerDangerLine(st, steps, at)
    if not On() or not Planned(st) or type(steps) ~= "table" then return nil end
    at = tonumber(at) or 1
    for i = at, min(#steps, at + ns.PLANNER_DANGER_AHEAD) do
        local s = steps[i]
        local text = type(s) == "table" and ns.PlannerDangerText(s.danger) or nil
        if text then
            if i == at then return format(ns:Tr("Careful here: %s"), text) end
            return format(ns:Tr("Careful ahead (step %d): %s"), i, text)
        end
    end
    return nil
end
ns.GuideRegisterLine("danger14_5", function(st, steps, at) return ns.PlannerDangerLine(st, steps, at) end)

-- "Plan a safer way": shown on a marked step while Safety is below ns.PLANNER_SAFER.
function ns.PlannerSaferShown(step)
    if not On() or type(step) ~= "table" or type(step.danger) ~= "table" then return false end
    if not Planned(ns.GuideState and ns.GuideState()) then return false end
    if not ns.PlannerWeights then return false end
    local _, safety = ns.PlannerWeights()
    return (Num(safety) or 0) < ns.PLANNER_SAFER
end
function ns.PlannerSafer()
    if not ns.PlannerSetWeight then return false end
    local _, safety = ns.PlannerWeights()
    if (Num(safety) or 0) >= ns.PLANNER_SAFER then return false end
    ns:Print("Safety is now %d: the route keeps away from elites, strong monsters and places where you died.", ns.PLANNER_SAFER)
    return ns.PlannerSetWeight("safety", ns.PLANNER_SAFER)        -- (it plans again)
end
ns.GuideRegisterAction("panel", "safer14_5", "Plan a safer way", function() ns.PlannerSafer() end, function(step) return ns.PlannerSaferShown(step) end)
ns.GuideRegisterAction("step", "safer14_5", "Plan a safer way", function() ns.PlannerSafer() end, function(step) return ns.PlannerSaferShown(step) end)
ns.FolderFileDone("planner", "Planner14_5Danger.lua")
