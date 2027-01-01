local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
------------------------------------------------------------------------------------------
-- (14.5) The rested experience planner, and which character to play today.
--   * Where to log out: a plan cut by the time you can play ends at an inn when one is in reach (PlannerPace's
--     stop place asks ns.PlannerStopAtInn), and at that stop, a step that sets the hearthstone or the inn
--     suggestion, the panel says how much rest you will have when you come back.
--   * The page (/fgui guide rested, the planner window's "Rested experience"): what you have now, what you will
--     have after 8 hours, a day and three days in an inn or out in the world, when it is full, your hearthstone,
--     and the nearest inn (looked for as a planner job: a slice a frame, never in a fight).
--   * Which character today (/fgui guide today, the planner window): each of your characters with its rest now
--     (worked out from what it had when it logged out, and whether it was resting), its lockouts and the next
--     step of its route, the one with the most to gain first.
-- The rest itself (how it grows, what each character kept): the main add-on's RestedRecords.lua.
------------------------------------------------------------------------------------------
local format, floor, max = string.format, math.floor, math.max
local ipairs, pairs, type, tonumber = ipairs, pairs, type, tonumber

local STOP_KEY = "pace:stop"            -- (PlannerPace.lua's stop place and its note)
ns.PLANNER_REST_SHOWN = { 8 * 3600, 86400, 3 * 86400 }   -- the times the page says what you will have after

local function Num(v) if type(v) == "number" and not ns:IsSecret(v) and v == v then return v end end
local function Plain(s)
    if type(s) ~= "string" or ns:IsSecret(s) then return nil end
    s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|", ""):gsub("^%s+", ""):gsub("%s+$", "")
    return s ~= "" and s or nil
end
local function InnOn() return not (ns.db and ns.db.plannerInn == false) end
local function Now()
    local ok, t = pcall(time)
    return ok and Num(t) or 0
end
local function Pct(share) return floor((tonumber(share) or 0) * 100 + 0.5) end

-- "6 days", "1 day", "14 hours", "1 hour" (at least an hour).
function ns.PlannerRestSpan(seconds)
    seconds = max(0, tonumber(seconds) or 0)
    local days = floor(seconds / 86400 + 0.5)
    if seconds >= 86400 then return format(ns:TrN(days, "1 day", "%d days"), days) end
    local hours = max(1, floor(seconds / 3600 + 0.5))
    return format(ns:TrN(hours, "1 hour", "%d hours"), hours)
end

-- Does the plan's stop place go to an inn first? The inn suggestion on, and rest still to gain at this level.
function ns.PlannerStopAtInn()
    if not InnOn() or not ns.PlannerRestedNow then return false end
    local pool, xpMax, _, level = ns.PlannerRestedNow()
    if not pool or (ns.PlannerMaxLevel and ns.PlannerMaxLevel(level)) then return false end
    return pool < xpMax * ns.PLANNER_RESTED_CAP
end

-- One line: what you come back to after `seconds` away (8 hours unless said), logging out in an inn (or a city).
-- `resting`: you stand where you rest now. Nil when there is nothing to gain.
function ns.PlannerRestedLine(pool, xpMax, resting, seconds)
    pool, xpMax = tonumber(pool), tonumber(xpMax)
    if not (pool and xpMax and xpMax > 0) or pool >= xpMax * ns.PLANNER_RESTED_CAP then return nil end
    seconds = tonumber(seconds) or ns.PLANNER_REST_SHOWN[1]
    local after = ns.PlannerRestedForecast(pool, xpMax, seconds, true)
    local full = ns.PlannerRestedFullIn(pool, xpMax, true)
    local head = resting and ns:Tr("You are resting here") or ns:Tr("Log out at an inn")
    return format(ns:Tr("%s: back in %s with %d%% of a level rested (full in %s)"), head, ns.PlannerRestSpan(seconds), Pct(after / xpMax), ns.PlannerRestSpan(full))
end

-- The panel's line: at the plan's stop place, on a step that sets the hearthstone, at the end of the plan, or while
-- the inn suggestion is up.
local Planned = ns.PlannerIsPlanned
function ns.PlannerRestedPanelLine(st, steps, at)
    if not InnOn() or not Planned(st) or type(steps) ~= "table" then return nil end
    at = tonumber(at) or 1
    local step = steps[at]
    local due = at > #steps or (type(step) == "table" and (step.stopKey == STOP_KEY or step.kind == "bind"))
        or type(ns.plannerInnLine) == "table"
    if not due then return nil end
    local pool, xpMax, resting, level = ns.PlannerRestedNow()
    if not pool or (ns.PlannerMaxLevel and ns.PlannerMaxLevel(level)) then return nil end
    return ns.PlannerRestedLine(pool, xpMax, resting)
end
ns.GuideRegisterLine("rested14_5", function(st, steps, at) return ns.PlannerRestedPanelLine(st, steps, at) end)

------------------------------------------------------------------------------------------
-- The page
------------------------------------------------------------------------------------------
local restedWindow
local nearest                            -- { text, t }: the nearest inn the last search found (kept for a minute)
local NEAREST_KEEP = 60

-- The nearest innkeeper by travel (the few nearest in a straight line are asked the travel planner): { name, seconds }.
local function NearestInn()
    if not (ns.PlannerContext and ns.PlannerPlaces and ns.PlannerTravel and ns.PlannerWorldPos) then return nil end
    local ctx = ns.PlannerContext()
    local here = type(ctx) == "table" and ctx.here
    if type(here) ~= "table" then return nil end
    local hc, hx, hy = ns.PlannerWorldPos(here.map, here.x, here.y)
    if not hc then return nil end
    local list = {}
    for _, p in ipairs(ns.PlannerPlaces(ctx, "innkeeper")) do
        ns.PlannerYield()
        local c, x, y = ns.PlannerWorldPos(p.map, p.x, p.y)
        if c == hc then list[#list + 1] = { p = p, d = (x - hx) ^ 2 + (y - hy) ^ 2 } end
    end
    table.sort(list, function(a, b) return a.d < b.d end)
    local best, bestT
    for i = 1, math.min(4, #list) do
        ns.PlannerYield()
        local t = ns.PlannerTravel(here, list[i].p, ctx)
        if type(t) == "number" and t < math.huge and (not bestT or t < bestT) then best, bestT = list[i].p, t end
    end
    if not best then return nil end
    return { name = Plain(best.name) or Plain(best.zone) or ns:Tr("an inn"), seconds = bestT }
end

local function RestedLines()
    local lines = {}
    local pool, xpMax, resting, level = ns.PlannerRestedNow()
    if not pool then
        lines[1] = { left = ns:Tr("The game does not say how rested you are just now."), tone = "dim" }
        return lines
    end
    if ns.PlannerMaxLevel(level) then
        lines[1] = { left = ns:Tr("At the highest level, rested experience gives nothing more."), tone = "dim" }
        return lines
    end
    local cap = xpMax * ns.PLANNER_RESTED_CAP
    if pool >= cap then
        lines[#lines + 1] = { left = format(ns:Tr("Rested now: %d%% of a level, as much as you can have"), Pct(pool / xpMax)), tone = "good" }
    else
        lines[#lines + 1] = { left = format(ns:Tr("Rested now: %d%% of a level"), Pct(pool / xpMax)) }
    end
    lines[#lines + 1] = { left = resting and ns:Tr("You are resting here (an inn or a city).")
        or ns:Tr("You are not resting here: an inn or a city rests you four times as fast."), tone = "dim", wrap = true }
    if pool < cap then
        for _, where in ipairs({ { true, "In an inn or a city" }, { false, "Out in the world" } }) do
            local parts = {}
            for _, secs in ipairs(ns.PLANNER_REST_SHOWN) do
                parts[#parts + 1] = format(ns:Tr("%s: %d%%"), ns.PlannerRestSpan(secs), Pct(ns.PlannerRestedForecast(pool, xpMax, secs, where[1]) / xpMax))
            end
            lines[#lines + 1] = { left = ns:Tr(where[2]), right = table.concat(parts, ",  ") }
        end
        lines[#lines + 1] = { left = format(ns:Tr("Full (a level and a half) after %s in an inn, %s out in the world"),
            ns.PlannerRestSpan(ns.PlannerRestedFullIn(pool, xpMax, true)), ns.PlannerRestSpan(ns.PlannerRestedFullIn(pool, xpMax, false))), tone = "dim", wrap = true }
    end
    local okB, bind = pcall(GetBindLocation)
    bind = okB and Plain(bind) or nil
    if bind then lines[#lines + 1] = { left = format(ns:Tr("Your hearthstone is set at %s"), bind), tone = "dim" } end
    local n = nearest
    if n and Now() - n.t <= NEAREST_KEEP then
        lines[#lines + 1] = { left = n.text }
    elseif not resting then
        lines[#lines + 1] = { left = ns:Tr("Looking for the nearest inn..."), tone = "faint" }
    end
    return lines
end

local function ShowRested()
    local lines = RestedLines()
    lines[#lines + 1] = { left = ns:Tr("Which character today?"), action = true, click = function() ns:PlannerTodayPage() end }
    restedWindow = ns:ShowList("PlanRested", "Rested experience", lines, nil, 500, 300)
    return restedWindow
end

function ns:PlannerRestedPage()
    local w = ShowRested()
    local pool, _, resting = ns.PlannerRestedNow()
    local fresh = nearest and Now() - nearest.t <= NEAREST_KEEP
    if pool and not resting and not fresh and ns.PlannerJob then      -- (the nearest inn: a job, then the page again while it is open)
        ns.PlannerJob(function()
            local found = NearestInn()
            nearest = { t = Now(), text = found and format(ns:Tr("Nearest inn: %s, about %d min away"), found.name, max(1, math.ceil(found.seconds / 60)))
                or ns:Tr("No inn found close by.") }
            if restedWindow and restedWindow.IsShown and restedWindow:IsShown() then ShowRested() end
            return true
        end, "rested14_5")
    end
    return w
end
ns.GuideRegisterCommand("rested", function() return ns:PlannerRestedPage() and true or false end)

------------------------------------------------------------------------------------------
-- Which character today?
------------------------------------------------------------------------------------------
-- Every character the add-on knows (its list of characters, /fgui alts), with what the planner kept:
-- { key, name, class, level, current, rested (share of a level now, or nil), max (highest level), lockouts, next }.
function ns.PlannerTodayList(now)
    now = tonumber(now) or Now()
    local root = type(ns.root) == "table" and ns.root or {}
    local alts = type(root.alts) == "table" and root.alts or {}
    local planner = type(root.planner) == "table" and root.planner or {}
    local states = type(root.guideState) == "table" and root.guideState or {}
    local mine = ns:CharKey()
    local out = {}
    for key, e in pairs(alts) do
        if type(e) == "table" and type(e.name) == "string" then
            local c = { key = key, name = e.name, class = e.class, level = tonumber(e.level), current = key == mine }
            local rec = type(planner[key]) == "table" and planner[key] or nil
            if c.current and ns.PlannerRestedNow then
                local pool, xpMax, _, level = ns.PlannerRestedNow()
                if pool then c.rested, c.level = pool / xpMax, level or c.level end
            elseif rec and type(rec.rest) == "table" then
                c.rested = ns.PlannerRestedShareOf(rec.rest, now)
                c.level = tonumber(rec.rest.level) or c.level
            elseif tonumber(e.rested) then                    -- (only what the list of characters kept: counted as away from an inn)
                c.rested = ns.PlannerRestedForecast(tonumber(e.rested) / 100, 1, now - (tonumber(e.at) or now), false)
            end
            c.max = ns.PlannerMaxLevel(c.level) or nil
            local locked = 0
            for _, l in ipairs(type(e.lockouts) == "table" and e.lockouts or {}) do
                if type(l) == "table" and (tonumber(l.ends) or 0) > now then locked = locked + 1 end
            end
            c.lockouts = locked
            local st = states[key]
            if type(st) == "table" and st.name == ns.GUIDE_PLANNED and type(st.plan) == "table" and type(st.plan.steps) == "table" then
                local step = st.plan.steps[tonumber(st.at) or 1]
                if type(step) == "table" and ns.GuideStepBase then
                    local ok, text = pcall(ns.GuideStepBase, step)
                    c.next = ok and Plain(text) or nil
                end
            end
            out[#out + 1] = c
        end
    end
    -- the most to gain first: a character still levelling with the most rest; then the highest level, then the name
    table.sort(out, function(a, b)
        local ga = (not a.max and a.rested) or -1
        local gb = (not b.max and b.rested) or -1
        if ga ~= gb then return ga > gb end
        if (a.level or 0) ~= (b.level or 0) then return (a.level or 0) > (b.level or 0) end
        return a.name < b.name
    end)
    return out
end

function ns.PlannerTodayLines(list)
    local lines = {}
    local best = list[1]
    if best and not best.max and (best.rested or 0) > 0 then
        lines[#lines + 1] = { left = format(ns:Tr("Most to gain today: %s, %d%% of a level rested"), best.name, Pct(best.rested)), tone = "good", wrap = true }
    end
    for _, c in ipairs(list) do
        local right
        if c.max then right = ns:Tr("highest level")
        elseif c.rested then right = format(ns:Tr("%d%% rested"), Pct(c.rested)) end
        lines[#lines + 1] = { left = c.name .. (c.current and "  *" or "") .. (c.level and ("  " .. format(ns:Tr("level %d"), c.level)) or ""), right = right }
        local more = {}
        if c.lockouts > 0 then more[#more + 1] = format(ns:TrN(c.lockouts, "1 lockout", "%d lockouts"), c.lockouts) end
        if c.next then more[#more + 1] = format(ns:Tr("next: %s"), c.next) end
        if #more > 0 then lines[#lines + 1] = { left = table.concat(more, "; "), tone = "dim", indent = 14, wrap = true } end
    end
    return lines
end

function ns:PlannerTodayPage()
    if ns.PlannerRestedSave then ns.PlannerRestedSave() end      -- (this character as it is now)
    if ns.RecordCharacter then pcall(ns.RecordCharacter, ns) end
    local lines = ns.PlannerTodayLines(ns.PlannerTodayList())
    return ns:ShowList("PlanToday", "Which character today?", lines, "Rest is worked out from when each character logged out.", 520, 360)
end
ns.GuideRegisterCommand("today", function() return ns:PlannerTodayPage() and true or false end)
ns.FolderFileDone("planner", "Planner14_5Rested.lua")
