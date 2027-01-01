local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
------------------------------------------------------------------------------------------
-- (15.0) Levelling, part two: your pace (ideas A3, A6, A11, A19). All of it reads the day book the main add-on keeps
-- (PlannerDays15.lua: seconds, experience and levels by day and zone, and where you went today and yesterday).
--   * Experience forecast (/fgui guide forecast [level]): when you reach the next level, five more, a level you
--     choose and the highest, at your pace this week (else your recent levels' pace). With a level chosen, the panel
--     says "Level 40 in about 6 h of play" and keeps it up to date as you play.
--   * Weekly summary (/fgui guide week): levels, hours and experience this week, the best zones by experience an hour,
--     and against last week.
--   * Mount savings: the planner window's riding line, and the week page, say when you will have the gold, at what
--     your gold ledger says you saved an hour of play this week.
--   * Route replay (/fgui guide replay [today]): yesterday's path zone by zone, and where time was lost (ten minutes
--     or more with no experience); "Show on the world map" draws the path and marks those places.
------------------------------------------------------------------------------------------
local format, floor, max, min = string.format, math.floor, math.max, math.min
local ipairs, pairs, type, tonumber, pcall = ipairs, pairs, type, tonumber, pcall

local Num = ns.PlannerReadNumber
local function Read(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, ...)
    return ok and Num(v) or nil
end
local function Rec(create) return ns.PlannerCharRecord and ns.PlannerCharRecord(create) or nil end
local function Big(n)
    n = floor((tonumber(n) or 0) + 0.5)
    local ok, text = pcall(BreakUpLargeNumbers or tostring, n)
    return (ok and type(text) == "string") and text or tostring(n)
end
-- A length of play: "3 h 5 min", "12 min" (the add-on's own way of writing a time).
function ns.PlannerLvSpan(seconds)
    seconds = max(0, floor(tonumber(seconds) or 0))
    local h, m = floor(seconds / 3600), floor(seconds % 3600 / 60)
    if h >= 48 then return format(ns:Tr("%d d %d h"), floor(h / 24), h % 24) end
    if h > 0 then return format(ns:Tr("%d h %d min"), h, m) end
    return format(ns:Tr("%d min"), max(1, m))
end
local Span = ns.PlannerLvSpan
local function Zone(map) return map and ns.PlannerMapName and ns.PlannerMapName(map) or "?" end

------------------------------------------------------------------------------------------
-- A3: the experience forecast
------------------------------------------------------------------------------------------
-- The experience each level takes (Classic's table; the game's own number is used for the level you are on).
-- CHECK IN GAME for WoW: Forever.
ns.PLANNER_XP_TABLE = { 400, 900, 1400, 2100, 2800, 3600, 4500, 5400, 6500, 7600, 8800, 10100, 11400, 12900, 14400, 16000, 17700,
    19400, 21300, 23200, 25200, 27300, 29400, 31700, 34000, 36400, 38900, 41400, 44300, 47400, 50800, 54500, 58600, 62800, 67100,
    71600, 76100, 80800, 85700, 90700, 95800, 101000, 106300, 111800, 117500, 123200, 129100, 135100, 141200, 147500, 153900,
    160400, 167100, 173900, 180800, 187900, 195000, 202300, 209800 }
ns.PLANNER_PACE_MIN_SECONDS = 1800      -- this week's pace needs this much play; else your recent levels'
ns.PLANNER_PACE_LEVELS = 5              -- recent whole levels averaged

-- Experience from (level, xp into it, its size) to the start of `target`. nil when the table does not reach.
function ns.PlannerXPToLevel(level, xp, xpMax, target, tbl)
    level, target = tonumber(level), tonumber(target)
    tbl = type(tbl) == "table" and tbl or ns.PLANNER_XP_TABLE
    if not (level and target) or target <= level then return 0 end
    local need = max(0, (tonumber(xpMax) or tbl[level] or 0) - (tonumber(xp) or 0))
    for l = level + 1, target - 1 do
        local size = tonumber(tbl[l])
        if not size then return nil end
        need = need + size
    end
    return need
end

-- Sums of the days book from `fromAgo` to `toAgo` days before `today` (0 is today): seconds, xp, levels, days played,
-- and by zone { [map] = { s, xp } }.
function ns.PlannerDaysSum(days, today, fromAgo, toAgo)
    local out = { s = 0, xp = 0, lv = 0, played = 0, z = {} }
    for day, d in pairs(type(days) == "table" and days or {}) do
        local ago = type(day) == "number" and type(d) == "table" and ns.DaysBetween(day, today) or nil
        if ago and ago >= fromAgo and ago <= toAgo then
            local s = tonumber(d.s) or 0
            out.s, out.xp, out.lv = out.s + s, out.xp + (tonumber(d.xp) or 0), out.lv + (tonumber(d.lv) or 0)
            if s > 0 then out.played = out.played + 1 end
            for map, z in pairs(type(d.z) == "table" and d.z or {}) do
                if type(z) == "table" then
                    local t = out.z[map] or { 0, 0 }
                    out.z[map] = t
                    t[1], t[2] = t[1] + (tonumber(z[1]) or 0), t[2] + (tonumber(z[2]) or 0)
                end
            end
        end
    end
    return out
end

-- Your pace: experience an hour this week (with enough play), else the average of your recent whole levels.
-- Returns xph and where it came from ("week" or "levels"), or nil.
function ns.PlannerPaceXPH(days, levels, today)
    local wk = ns.PlannerDaysSum(days, today, 0, 6)
    if wk.s >= ns.PLANNER_PACE_MIN_SECONDS and wk.xp > 0 then return wk.xp * 3600 / wk.s, "week" end
    local list = {}
    for level, e in pairs(type(levels) == "table" and levels or {}) do
        if type(level) == "number" and type(e) == "table" and not e.partial and (tonumber(e.xph) or 0) > 0 then list[#list + 1] = level end
    end
    table.sort(list, function(a, b) return a > b end)
    local sum, n = 0, 0
    for i = 1, min(#list, ns.PLANNER_PACE_LEVELS) do sum, n = sum + levels[list[i]].xph, n + 1 end
    if n > 0 then return sum / n, "levels" end
    return nil
end

local function Now()
    local level, xp, xpMax = Read(UnitLevel, "player"), Read(UnitXP, "player"), Read(UnitXPMax, "player")
    return level, xp, xpMax
end
local function MyPace()
    local root = ns.root
    local levels = type(root) == "table" and type(root.plannerLevels) == "table" and root.plannerLevels[ns:CharKey()] or nil
    return ns.PlannerPaceXPH(ns.PlannerDaysOf and ns.PlannerDaysOf() or nil, levels, ns.Today())
end
local function TopLevel(level)
    for l = level, level + 100 do if ns.PlannerMaxLevel and ns.PlannerMaxLevel(l) then return l end end
    return #ns.PLANNER_XP_TABLE + 1
end
-- Seconds of play to `target` at your pace (and the pace), or nil.
function ns.PlannerForecast(target)
    local level, xp, xpMax = Now()
    local xph = MyPace()
    if not (level and xph and xph > 0) then return nil end
    local need = ns.PlannerXPToLevel(level, xp, xpMax, target)
    if not need then return nil end
    return need * 3600 / xph, xph
end
function ns.PlannerForecastTarget()
    local rec = Rec(false)
    local t = rec and tonumber(rec.forecastTarget)
    local level = Read(UnitLevel, "player")
    if t and level and t > level then return t end
    return nil
end

-- The panel's line, with a level chosen.
function ns.PlannerForecastLine()
    local target = ns.PlannerForecastTarget()
    if not target then return nil end
    local secs = ns.PlannerForecast(target)
    if not secs then return nil end
    return format(ns:Tr("Level %d in about %s of play at your pace."), target, Span(secs))
end
do
    local cache, cacheAt
    ns.GuideRegisterLine("forecast15", function()
        local ok, now = pcall(GetTime)
        now = ok and Num(now) or 0
        if not cacheAt or now - cacheAt > 10 then cacheAt, cache = now, ns.PlannerForecastLine() end   -- (worked out every 10 s at most)
        return cache
    end)
end

function ns.PlannerForecastLines()
    local lines = {}
    local level, xp, xpMax = Now()
    local xph, from = MyPace()
    if not level then return { { left = ns:Tr("The game does not say your experience just now."), tone = "dim" } } end
    if ns.PlannerMaxLevel and ns.PlannerMaxLevel(level) then return { { left = ns:Tr("You are at the highest level."), tone = "dim" } } end
    if not xph then
        return { { left = ns:Tr("Play a little longer: your pace is worked out from half an hour of play, or a whole level."), tone = "dim", wrap = true } }
    end
    lines[#lines + 1] = { left = format(ns:Tr(from == "week" and "Your pace this week: %s xp an hour" or "Your pace over your last levels: %s xp an hour"), Big(xph)) }
    local wk = ns.PlannerDaysSum(ns.PlannerDaysOf and ns.PlannerDaysOf() or nil, ns.Today(), 0, 6)
    local perDay = wk.played > 0 and wk.s / wk.played or nil
    local top = TopLevel(level)
    local targets, seen = {}, {}
    for _, t in ipairs({ level + 1, level + 5, ns.PlannerForecastTarget(), top }) do
        t = tonumber(t)
        if t and t > level and t <= top and not seen[t] then seen[t] = true; targets[#targets + 1] = t end
    end
    table.sort(targets)
    for _, t in ipairs(targets) do
        local need = ns.PlannerXPToLevel(level, xp, xpMax, t)
        if need then
            local secs = need * 3600 / xph
            local right = perDay and perDay >= 600 and format(ns:TrN(max(1, math.ceil(secs / perDay)), "about 1 day", "about %d days"), max(1, math.ceil(secs / perDay))) or nil
            lines[#lines + 1] = { left = format(ns:Tr("Level %d: about %s of play"), t, Span(secs)), right = right,
                bar = t == ns.PlannerForecastTarget() and 1 or nil }
        end
    end
    if perDay and perDay >= 600 then
        lines[#lines + 1] = { left = format(ns:Tr("Days at what you play a day this week (%s)."), Span(perDay)), tone = "faint" }
    end
    return lines
end
function ns:PlannerForecastPage(rest)
    local n = tonumber(type(rest) == "string" and rest:match("(%d+)") or nil)
    if n then
        local rec = Rec(true)
        local level = Read(UnitLevel, "player") or 1
        if rec then rec.forecastTarget = (n > level) and n or nil end
        if n > level then ns:Print("The panel now says when you reach level %d.", n) end
        if ns.GuideRedraw then ns:GuideRedraw() end
    elseif type(rest) == "string" and rest:lower():match("off") then
        local rec = Rec(false)
        if rec then rec.forecastTarget = nil end
        if ns.GuideRedraw then ns:GuideRedraw() end
    end
    return ns:ShowList("PlanForecast", "Experience forecast", ns.PlannerForecastLines(),
        "/fgui guide forecast 40 puts level 40 on the panel; forecast off takes it away.", 480, 280)
end
ns.GuideRegisterCommand("forecast", function(rest) return ns:PlannerForecastPage(rest) and true or false end)

------------------------------------------------------------------------------------------
-- A11: mount savings. Gold saved an hour of play this week (the gold ledger's earned less spent, over the day
-- book's play), and the time that leaves to the riding goal.
------------------------------------------------------------------------------------------
-- Seconds of play to save `short` copper at `net` copper saved over `seconds` of play; nil when you are not saving.
function ns.PlannerSavingsETA(short, net, seconds)
    short, net, seconds = tonumber(short), tonumber(net), tonumber(seconds)
    if not (short and net and seconds) or short <= 0 or net <= 0 or seconds < 600 then return nil end
    return short * seconds / net
end
function ns.PlannerSavingsRate()
    local days = ns.LedgerDays and ns.LedgerDays(false) or nil
    if not (days and ns.LedgerTotals) then return nil end
    local _, earned, spent = ns.LedgerTotals(days, ns.Today(), 7)
    local wk = ns.PlannerDaysSum(ns.PlannerDaysOf and ns.PlannerDaysOf() or nil, ns.Today(), 0, 6)
    return (tonumber(earned) or 0) - (tonumber(spent) or 0), wk.s
end
-- The riding words: "about 4 h 10 min of play at your rate", or nil.
function ns.PlannerRidingETA(short)
    local net, seconds = ns.PlannerSavingsRate()
    local secs = ns.PlannerSavingsETA(short, net, seconds)
    if not secs then return nil end
    return format(ns:Tr("about %s of play at this week's rate"), Span(secs))
end

------------------------------------------------------------------------------------------
-- A19: the weekly summary
------------------------------------------------------------------------------------------
ns.PLANNER_WEEK_ZONE_MIN = 600          -- seconds in a zone before it is ranked

-- { s, xp, lv, played, zones = { { map, s, xp, xph } best first }, last = last week's sums }
function ns.PlannerWeekSummary(days, today)
    local wk = ns.PlannerDaysSum(days, today, 0, 6)
    local zones = {}
    for map, z in pairs(wk.z) do
        if z[1] >= ns.PLANNER_WEEK_ZONE_MIN and z[2] > 0 then zones[#zones + 1] = { map = map, s = z[1], xp = z[2], xph = z[2] * 3600 / z[1] } end
    end
    table.sort(zones, function(a, b)
        if a.xph ~= b.xph then return a.xph > b.xph end
        return a.map < b.map
    end)
    wk.zones = zones
    wk.last = ns.PlannerDaysSum(days, today, 7, 13)
    return wk
end
function ns.PlannerWeekLines(wk)
    local lines = {}
    if type(wk) ~= "table" or wk.s <= 0 then return { { left = ns:Tr("Nothing played this week yet."), tone = "dim" } } end
    lines[#lines + 1] = { left = format(ns:TrN(wk.played, "Played %s on 1 day", "Played %s over %d days"), Span(wk.s), wk.played) }
    lines[#lines + 1] = { left = format(ns:TrN(wk.lv, "1 level gained", "%d levels gained"), wk.lv), right = format(ns:Tr("%s xp"), Big(wk.xp)) }
    local xph = wk.xp * 3600 / wk.s
    local cmp
    if wk.last.s >= ns.PLANNER_PACE_MIN_SECONDS and wk.last.xp > 0 then
        local before = wk.last.xp * 3600 / wk.last.s
        local change = floor((xph / before - 1) * 100 + 0.5)
        cmp = change >= 0 and format(ns:Tr("%d%% faster than last week"), change) or format(ns:Tr("%d%% slower than last week"), -change)
    end
    lines[#lines + 1] = { left = format(ns:Tr("%s xp an hour"), Big(xph)), right = cmp }
    if #wk.zones > 0 then
        lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("Best zones") .. "|r" }
        local best = wk.zones[1].xph
        for i, z in ipairs(wk.zones) do
            if i > 5 then break end
            lines[#lines + 1] = { left = format("%s  (%s)", Zone(z.map), Span(z.s)), right = format(ns:Tr("%s xp an hour"), Big(z.xph)), indent = 14, bar = best > 0 and z.xph / best or nil }
        end
    end
    local level = Read(UnitLevel, "player")
    local r = level and ns.PlannerRiding and ns.PlannerRiding(level)
    if type(r) == "table" and Num(r.short) and r.short > 0 then
        local eta = ns.PlannerRidingETA(r.short)
        lines[#lines + 1] = { left = format(ns:Tr("Riding: %s to go"), ns.PlannerGoldText(r.short)) .. (eta and ("; " .. eta) or ""), tone = "dim", wrap = true }
    end
    return lines
end
function ns:PlannerWeekPage()
    local wk = ns.PlannerWeekSummary(ns.PlannerDaysOf and ns.PlannerDaysOf() or nil, ns.Today())
    return ns:ShowList("PlanWeek", "This week's levelling", ns.PlannerWeekLines(wk), "The last seven days, this character.", 500, 330)
end
ns.GuideRegisterCommand("week", function() return ns:PlannerWeekPage() and true or false end)

------------------------------------------------------------------------------------------
-- A6: the route replay
------------------------------------------------------------------------------------------
ns.PLANNER_REPLAY_STALL = 600           -- seconds with no experience that count as time lost
ns.PLANNER_REPLAY_GAP = 420             -- a gap between two points longer than this: you were away (logged out)

-- From a day's points { map, x, y, t, xp }: the zones in order { { map, s, xp } }, the stalls { { map, x, y, s, t } }
-- (stretches of ns.PLANNER_REPLAY_STALL or more with no experience, where you mostly stood), and the time played.
function ns.PlannerReplay(points)
    local zones, stalls, played = {}, {}, 0
    if type(points) ~= "table" then return { zones = zones, stalls = stalls, s = 0 } end
    local run                                          -- the stretch with no experience so far: { from = i, s }
    local function EndRun(i)
        if run and run.s >= ns.PLANNER_REPLAY_STALL then
            local p = points[run.from]
            stalls[#stalls + 1] = { map = p[1], x = p[2], y = p[3], s = run.s, t = p[4] }
        end
        run = nil
    end
    for i = 2, #points do
        local a, b = points[i - 1], points[i]
        if type(a) == "table" and type(b) == "table" then
            local dt = (tonumber(b[4]) or 0) - (tonumber(a[4]) or 0)
            if dt > 0 and dt <= ns.PLANNER_REPLAY_GAP then
                played = played + dt
                local gained = (tonumber(b[5]) or 0) - (tonumber(a[5]) or 0)
                local last = zones[#zones]
                if not last or last.map ~= a[1] then last = { map = a[1], s = 0, xp = 0 }; zones[#zones + 1] = last end
                last.s, last.xp = last.s + dt, last.xp + max(0, gained)
                if gained > 0 then EndRun(i) else
                    run = run or { from = i - 1, s = 0 }
                    run.s = run.s + dt
                end
            else
                EndRun(i)
            end
        end
    end
    EndRun(#points)
    return { zones = zones, stalls = stalls, s = played }
end

-- The day shown: yesterday (or the last day before today with a path), or today.
local function ReplayDay(today)
    local trail = ns.PlannerTrailOf and ns.PlannerTrailOf() or nil
    if type(trail) ~= "table" then return nil end
    local now = ns.Today()
    if today then return type(trail[now]) == "table" and now or nil end
    local best
    for day, pts in pairs(trail) do
        if type(day) == "number" and day < now and type(pts) == "table" and #pts > 1 and (not best or day > best) then best = day end
    end
    return best
end
ns.plannerReplayDay = nil                -- the day drawn on the world map, or nil

function ns.PlannerReplayLines(r, day)
    if type(r) ~= "table" or r.s <= 0 then return { { left = ns:Tr("No path kept for that day yet: it is kept as you play."), tone = "dim" } } end
    local lines = {}
    local lost = 0
    for _, s in ipairs(r.stalls) do lost = lost + s.s end
    lines[#lines + 1] = { left = format(ns:Tr("Played %s; %s of it with no experience for ten minutes or more."), Span(r.s), Span(lost)), wrap = true }
    lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("Where you went") .. "|r" }
    for i, z in ipairs(r.zones) do
        if i > 12 then break end
        lines[#lines + 1] = { left = Zone(z.map), right = format("%s, %s xp", Span(z.s), Big(z.xp)), indent = 14 }
    end
    if #r.stalls > 0 then
        lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("Where time was lost") .. "|r" }
        table.sort(r.stalls, function(a, b) return a.s > b.s end)
        for i, s in ipairs(r.stalls) do
            if i > 6 then break end
            lines[#lines + 1] = { left = format(ns:Tr("%s near %d, %d"), Zone(s.map), floor(tonumber(s.x) or 0), floor(tonumber(s.y) or 0)), right = Span(s.s), indent = 14 }
        end
    end
    local on = ns.plannerReplayDay ~= nil and ns.plannerReplayDay == day
    lines[#lines + 1] = { left = ns:Tr(on and "Take the path off the world map" or "Show on the world map"), action = true, click = function()
        ns.plannerReplayDay = (not on) and day or nil
        if ns.PlannerReplayDraw then ns.PlannerReplayDraw() end
        ns:PlannerReplayPage(day == ns.Today() and "today" or nil)
    end }
    return lines
end
function ns:PlannerReplayPage(rest)
    local today = type(rest) == "string" and rest:lower():match("today") ~= nil
    local day = ReplayDay(today)
    local trail = ns.PlannerTrailOf and ns.PlannerTrailOf() or nil
    local r = ns.PlannerReplay(day and trail and trail[day] or nil)
    local title = today and "Route replay: today" or "Route replay: yesterday"
    return ns:ShowList("PlanReplay", title, ns.PlannerReplayLines(r, day), "Your path is kept for today and yesterday, on this computer.", 500, 380)
end
ns.GuideRegisterCommand("replay", function(rest) return ns:PlannerReplayPage(rest) and true or false end)

-- The path on the world map: a faint line through the day's points on the map shown, a dot where time was lost.
do
    local holder, holderCanvas, lines, dots = nil, nil, {}, {}
    local function Canvas()
        local map = _G.WorldMapFrame
        local canvas = type(map) == "table" and ((map.ScrollContainer and map.ScrollContainer.Child) or (map.GetCanvas and map:GetCanvas()))
        if type(canvas) ~= "table" or not canvas.GetWidth then return nil end
        return canvas, map
    end
    local function Holder(canvas)
        if holder and holderCanvas == canvas then return holder end
        if holder then holder:Hide() end
        holder, holderCanvas, lines, dots = CreateFrame("Frame", nil, canvas), canvas, {}, {}
        holder:SetSize(1, 1)
        holder:SetPoint("TOPLEFT", canvas, "TOPLEFT", 0, 0)
        holder:SetFrameLevel((tonumber(canvas:GetFrameLevel()) or 1) + 16)
        return holder
    end
    local function Line(i)
        if not lines[i] then
            local l = holder:CreateLine(nil, "OVERLAY")
            l:SetThickness(2)
            l:SetTexture(ns.FLAT)
            ns:Paint(l, "SetVertexColor", "@light", 0.55)
            lines[i] = l
        end
        return lines[i]
    end
    local function Dot(i)
        if not dots[i] then
            local d = holder:CreateTexture(nil, "OVERLAY")
            d:SetTexture(ns.MEDIA .. "dot.tga")
            ns:Paint(d, "SetVertexColor", "@accent", 0.9)
            dots[i] = d
        end
        return dots[i]
    end
    local drawn
    function ns.PlannerReplayDraw()
        local nl, nd = 0, 0
        local canvas, map = Canvas()
        local day = ns.plannerReplayDay
        local trail = day and ns.PlannerTrailOf and ns.PlannerTrailOf() or nil
        local pts = trail and trail[day]
        local id = map and map.GetMapID and map:GetMapID()
        if canvas and type(pts) == "table" and type(id) == "number" and not ns:IsSecret(id) and not (InCombatLockdown and InCombatLockdown()) then
            local w, h = canvas:GetWidth(), canvas:GetHeight()
            if Num(w) and Num(h) then
                Holder(canvas)
                local scale = canvas.GetScale and canvas:GetScale() or 1
                local size = (Num(scale) and scale > 0) and (1 / scale) or 1
                holder:SetScale(size)
                holder:Show()
                local function At(x, y) return ns.MapDotOffset(x / 100, y / 100, w, h, size) end
                local prev
                for i, p in ipairs(pts) do
                    if i % 4 == 1 or i == #pts then                                  -- (every fourth point is enough for a path)
                        if type(p) == "table" and p[1] == id and prev and prev[1] == id and nl < 400 then
                            nl = nl + 1
                            local l = Line(nl)
                            local ax, ay = At(prev[2], prev[3])
                            local bx, by = At(p[2], p[3])
                            l:SetStartPoint("TOPLEFT", holder, ax, ay)
                            l:SetEndPoint("TOPLEFT", holder, bx, by)
                            l:Show()
                        end
                        prev = p
                    end
                end
                for _, s in ipairs(ns.PlannerReplay(pts).stalls) do
                    if s.map == id and nd < 30 then
                        nd = nd + 1
                        local d = Dot(nd)
                        d:SetSize(12, 12)
                        d:ClearAllPoints()
                        d:SetPoint("CENTER", holder, "TOPLEFT", At(s.x, s.y))
                        d:Show()
                    end
                end
            end
        end
        for i = nl + 1, #lines do lines[i]:Hide() end
        for i = nd + 1, #dots do dots[i]:Hide() end
        drawn = (nl > 0 or nd > 0) and tostring(id) .. ":" .. tostring(day) or nil
        return nl, nd
    end
    local lastKey
    ns:Every(0.5, "Planner replay", function()
        if not ns.plannerReplayDay and not drawn then return end
        local canvas, map = Canvas()
        if not (canvas and map.IsShown and ns.Yes(map:IsShown())) then lastKey = nil; return end
        local id = map.GetMapID and map:GetMapID()
        local scale = canvas.GetScale and canvas:GetScale()
        local key = tostring(Num(id)) .. ":" .. tostring(Num(scale)) .. ":" .. tostring(ns.plannerReplayDay)
        if key ~= lastKey then lastKey = key; ns.PlannerReplayDraw() end
    end)
end

ns.FolderFileDone("planner", "Planner15LvPace.lua")
