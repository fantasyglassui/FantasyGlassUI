local _, ns = ...

------------------------------------------------------------------------------------------
-- (15.0) The planner's day book, in the main add-on with the other recorders (PlannerRecorders.lua): what each
-- day of play gave, kept while the planner's folder is not loaded. Read by the planner's levelling pages
-- (FantasyGlassUI_Planner/Planner15Lv*.lua): the experience forecast, the weekly summary and the route replay.
--   * ns.root.plannerDays[char][yyyymmdd] = { s = seconds played, xp = experience gained, lv = levels gained,
--     z = { [map] = { s, xp } } }: the last ns.PLANNER_DAYS_KEEP days.
--   * ns.root.plannerTrail[char][yyyymmdd] = { { map, x, y, t, xp }, ... }: where you were, every half minute you
--     moved (today and yesterday only; t is time(), xp the day's experience so far).
-- It only watches: nothing here acts for you. Nothing is read in a fight that the game hides.
------------------------------------------------------------------------------------------
local floor, min, abs = math.floor, math.min, math.abs
local type, pairs, ipairs, tonumber, pcall = type, pairs, ipairs, tonumber, pcall

ns.PLANNER_DAYS_KEEP = 21               -- days kept per character
ns.PLANNER_TRAIL_DAYS = 2               -- trail days kept (today and yesterday)
ns.PLANNER_TRAIL_MAX = 900              -- points a day at most
ns.PLANNER_TRAIL_EVERY = 30             -- seconds between points
ns.PLANNER_TRAIL_STILL = 300            -- a point even when you have not moved, this often (the replay's waits)
local TICK, TICK_MAX = 10, 30

local function Num(v) if type(v) == "number" and not ns:IsSecret(v) and v == v and math.abs(v) < math.huge then return v end end
local function Numeric(v)
    if ns:IsSecret(v) or (type(v) ~= "number" and type(v) ~= "string") then return nil end
    return Num(tonumber(v))
end
local function Read(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, ...)
    return ok and Num(v) or nil
end

-- Keep the newest `keep` number keys of a table.
local function Trim(t, keep)
    local keys = {}
    for k in pairs(t) do if type(k) == "number" then keys[#keys + 1] = k end end
    if #keys <= keep then return end
    table.sort(keys)
    for i = 1, #keys - keep do t[keys[i]] = nil end
end

local function Book(name, create)
    local root = ns.root
    if type(root) ~= "table" then return nil end
    if type(root[name]) ~= "table" then
        if not create then return nil end
        root[name] = {}
    end
    local key = ns:CharKey()
    if type(root[name][key]) ~= "table" then
        if not create then return nil end
        root[name][key] = {}
    end
    return root[name][key]
end
-- This character's days, or another's by key (nil when none).
function ns.PlannerDaysOf(charKey)
    local root = ns.root
    local all = type(root) == "table" and type(root.plannerDays) == "table" and root.plannerDays or nil
    local days = all and all[charKey or ns:CharKey()]
    return type(days) == "table" and days or nil
end
function ns.PlannerTrailOf(charKey)
    local root = ns.root
    local all = type(root) == "table" and type(root.plannerTrail) == "table" and root.plannerTrail or nil
    local t = all and all[charKey or ns:CharKey()]
    return type(t) == "table" and t or nil
end

local function Day(day, create)
    local book = Book("plannerDays", create)
    if not book then return nil end
    local d = book[day]
    if type(d) ~= "table" then
        if not create then return nil end
        d = { s = 0, xp = 0, lv = 0, z = {} }
        book[day] = d
        Trim(book, ns.PLANNER_DAYS_KEEP)
    end
    if type(d.z) ~= "table" then d.z = {} end
    return d
end

-- Add to one day (and its zone `map`, when known): seconds, experience, levels. Pure on `days` (the tests).
function ns.PlannerDaysAdd(days, day, map, seconds, xp, levels)
    if type(days) ~= "table" or not Num(day) then return false end
    local d = days[day]
    if type(d) ~= "table" then d = { s = 0, xp = 0, lv = 0, z = {} }; days[day] = d end
    if type(d.z) ~= "table" then d.z = {} end
    seconds, xp, levels = math.max(0, Numeric(seconds) or 0), math.max(0, Numeric(xp) or 0), math.max(0, Numeric(levels) or 0)
    d.s, d.xp, d.lv = (Numeric(d.s) or 0) + seconds, (Numeric(d.xp) or 0) + xp, (Numeric(d.lv) or 0) + levels
    map = Numeric(map)
    if map and (seconds > 0 or xp > 0) then
        local z = d.z[map]
        if type(z) ~= "table" then z = { 0, 0 }; d.z[map] = z end
        z[1], z[2] = (Numeric(z[1]) or 0) + seconds, (Numeric(z[2]) or 0) + xp
    end
    return true
end

-- The experience between two readings { level, xp, max }: within a level the difference; over a level-up the rest of
-- the old level and what the new one has (levels in between count a whole level each, when their size is not known:
-- nothing for them). Returns experience, levels gained.
function ns.PlannerDaysXPDelta(was, now)
    if type(was) ~= "table" or type(now) ~= "table" then return 0, 0 end
    local lw, ln, xw, xn = Numeric(was.level), Numeric(now.level), Numeric(was.xp), Numeric(now.xp)
    if not (lw and ln and xw and xn) then return 0, 0 end
    if ln == lw then return math.max(0, xn - xw), 0 end
    if ln > lw then
        local mw = Numeric(was.max) or xw
        return math.max(0, mw - xw) + xn, ln - lw
    end
    return 0, 0
end

local function Reading()
    local level, xp, xpMax = Read(UnitLevel, "player"), Read(UnitXP, "player"), Read(UnitXPMax, "player")
    if not (level and xp and xpMax) then return nil end
    return { level = level, xp = xp, max = xpMax }
end
local function Here()
    if not ns.GuideHere then return nil end
    local ok, map, x, y = pcall(ns.GuideHere)
    if not ok then return nil end
    return Num(map), Num(x), Num(y)
end

-- (15.5) The levelling diary's moments, on the same day record: q = quests handed in, d = deaths, m = the levels
-- reached ({ { level, map } }, at most ns.PLANNER_DAYS_MOMENTS), notes = your own lines (/fgui guide diary note ...).
-- Pure on `days` (the tests). kind: "quest", "death" or "level" (with the level reached and the map).
ns.PLANNER_DAYS_MOMENTS = 10
function ns.PlannerDaysMoment(days, day, kind, level, map)
    if type(days) ~= "table" or type(day) ~= "number" then return false end
    local d = days[day]
    if type(d) ~= "table" then d = { s = 0, xp = 0, lv = 0, z = {} }; days[day] = d end
    if kind == "quest" then d.q = (tonumber(d.q) or 0) + 1
    elseif kind == "death" then d.d = (tonumber(d.d) or 0) + 1
    elseif kind == "level" and tonumber(level) then
        if type(d.m) ~= "table" then d.m = {} end
        if #d.m >= ns.PLANNER_DAYS_MOMENTS then return false end
        d.m[#d.m + 1] = { tonumber(level), tonumber(map) }
    else return false end
    return true
end
-- Today's record (made when `create`), for the diary's own notes.
function ns.PlannerDaysDay(day, create) return Day(day or ns.Today(), create) end

local last                                -- the last experience reading
local function XPChanged()
    local now = Reading()
    if not now then return end
    if last then
        local gained, levels = ns.PlannerDaysXPDelta(last, now)
        local book = (gained > 0 or levels > 0) and Book("plannerDays", true)
        if book then
            if type(book[ns.Today()]) ~= "table" then Day(ns.Today(), true) end
            ns.PlannerDaysAdd(book, ns.Today(), (Here()), 0, gained, levels)
        end
    end
    last = now
end

-- A trail point: when you moved since the last one (more than half a map unit), or ns.PLANNER_TRAIL_STILL after it.
function ns.PlannerTrailWants(prev, map, x, y, t)
    if not (map and x and y and t) then return false end
    if type(prev) ~= "table" then return true end
    if prev[1] ~= map then return true end
    if abs((tonumber(prev[2]) or 0) - x) + abs((tonumber(prev[3]) or 0) - y) > 0.5 then return true end
    return t - (tonumber(prev[4]) or 0) >= ns.PLANNER_TRAIL_STILL
end

local trailWait = 0
local function TrailPoint(elapsed)
    trailWait = trailWait + elapsed
    if trailWait < ns.PLANNER_TRAIL_EVERY then return end
    trailWait = 0
    if InCombatLockdown and InCombatLockdown() then return end
    local map, x, y = Here()
    local t = Read(time)
    if not (map and x and y and t) then return end
    local book = Book("plannerTrail", true)
    if not book then return end
    local day = ns.Today()
    local pts = book[day]
    if type(pts) ~= "table" then pts = {}; book[day] = pts; Trim(book, ns.PLANNER_TRAIL_DAYS) end
    if #pts >= ns.PLANNER_TRAIL_MAX then return end
    if not ns.PlannerTrailWants(pts[#pts], map, x, y, t) then return end
    local d = Day(day, false)
    pts[#pts + 1] = { map, x, y, t, d and floor(tonumber(d.xp) or 0) or 0 }
end

local function Tick(elapsed)
    elapsed = min(TICK_MAX, math.max(0, tonumber(elapsed) or 0))
    if elapsed <= 0 then return end
    local okA, afk = pcall(UnitIsAFK, "player")
    if okA and ns.Is(afk, true) then return end           -- (away: not played)
    local book = Book("plannerDays", true)
    if not book then return end
    if type(book[ns.Today()]) ~= "table" then Day(ns.Today(), true) end
    ns.PlannerDaysAdd(book, ns.Today(), (Here()), elapsed, 0, 0)
    TrailPoint(elapsed)
end
ns.PlannerDaysTick = Tick                  -- (the tests)
function ns.PlannerDaysReset() last, trailWait = nil, 0 end

if ns:ReforgedRecorderWanted("FantasyGlassUI_Planner") then
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_XP_UPDATE", "PLAYER_LEVEL_UP", "PLAYER_ENTERING_WORLD", "QUEST_TURNED_IN", "PLAYER_DEAD" }) do pcall(ev.RegisterEvent, ev, e) end   -- (15.5: the last two, the diary)
    ev:SetScript("OnEvent", ns:Guard("Planner days", function(_, event, a)
        if event == "PLAYER_ENTERING_WORLD" then last = Reading(); return end
        if event == "QUEST_TURNED_IN" or event == "PLAYER_DEAD" then                  -- (15.5) the diary's counts
            local book = Book("plannerDays", true)
            if book then
                if type(book[ns.Today()]) ~= "table" then Day(ns.Today(), true) end
                ns.PlannerDaysMoment(book, ns.Today(), event == "PLAYER_DEAD" and "death" or "quest")
            end
            if event == "PLAYER_DEAD" then return end
        end
        if event == "PLAYER_LEVEL_UP" and Num(a) then                                  -- (15.5) the level reached, and where
            local book = Book("plannerDays", true)
            if book then
                if type(book[ns.Today()]) ~= "table" then Day(ns.Today(), true) end
                ns.PlannerDaysMoment(book, ns.Today(), "level", a, (Here()))
            end
        end
        XPChanged()
    end))
    local before
    ns:Every(TICK, "Planner days", function()
        local now = Read(GetTime)
        if not now then return end
        local gap = before and (now - before) or 0      -- (the first tick after a login or a reload adds nothing)
        before = now
        Tick(gap)
    end)
end
