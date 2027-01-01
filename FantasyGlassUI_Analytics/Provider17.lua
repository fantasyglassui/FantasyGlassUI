------------------------------------------------------------------------------------------
-- (17.0) The Analytics pack as 17.0's "Analytics" provider (FantasyGlassUI_Remastered/Integration/Providers.lua).
-- 17.0's pages (Ledger, Interval trends, Session goals, Session groups, Group notices, Profiler, Benchmarks,
-- Project funding) read manual intervals: /fgui analytics start, then stop, records how long it ran and how much
-- your carried copper changed. The gold ledger 16.x already keeps (EconomyLedger.lua: where your gold went, by
-- day and kind) is shown beside them, so there is one record of your gold. It only watches: it never takes, buys
-- or sells anything, and starting or stopping is refused during combat (Providers.lua).
-- Data: FantasyGlassUI17Analytics27DB.characters[character] = { { at = epoch, duration = seconds, net = copper|nil }, ... }
-- (oldest first, the newest 20 kept).
-- (The store is declared in FantasyGlassUI_Remastered.toc, so 17.0 reads it before this pack loads.)
------------------------------------------------------------------------------------------
local F = _G.FantasyGlassUI17
if type(F) ~= "table" or type(F.providers) ~= "table" or type(F.providers.register) ~= "function" then return end

local A = { generation = 0 }
local KEEP = 20
local floor, max, abs = math.floor, math.max, math.abs
local live                                              -- the interval running now: { at, clock, money }, this session only

local function old() local ns = _G.FantasyGlassUI return type(ns) == "table" and ns or nil end
local function finite(v) return type(v) == "number" and v == v and v > -math.huge and v < math.huge end
local function integer(v, lo, hi) return finite(v) and v >= lo and v <= hi and v % 1 == 0 end
local function read(fn) local C = F.client return C and C.number and C.number(fn) end
local function money() local m = read(GetMoney) if integer(m, 0, 9e15) then return m end end
local function signed(n) return n and string.format("%+.0f", n) or "?" end
local function ask(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c = pcall(fn, ...)
    if ok then return a, b, c end
end

function A.valid(t)
    if type(t) ~= "table" or getmetatable(t) then return false end
    local n = 0
    for i, r in pairs(t) do
        n = n + 1
        if not integer(i, 1, KEEP) or type(r) ~= "table" or getmetatable(r) or not integer(r.at, 1, 1e11)
            or not (finite(r.duration) and r.duration >= 0 and r.duration <= 1e7)
            or r.net ~= nil and not integer(r.net, -9e15, 9e15) then return false end
        for k in pairs(r) do if k ~= "at" and k ~= "duration" and k ~= "net" then return false end end
    end
    return n == #t
end
function A.cancel() live = nil A.generation = A.generation + 1 end

-- Sums over rows first..last: seconds and net over the rows with both, the rate per hour, and the counts.
local function sums(t, first, last)
    local w = { first = first, count = 0, used = 0, seconds = 0, net = 0, missing = 0, zero = 0 }
    for i = first, last do
        local r = t[i]
        if r then
            w.count = w.count + 1
            if r.net == nil then w.missing = w.missing + 1
            elseif r.duration <= 0 then w.zero = w.zero + 1
            else w.used, w.seconds, w.net = w.used + 1, w.seconds + r.duration, w.net + r.net end
        end
    end
    if w.seconds > 0 then w.rate = w.net * 3600 / w.seconds end
    return w
end

function A.rate(t)
    local w = sums(t, 1, #t)
    local parts = { w.rate and (signed(w.rate) .. " copper / hour over " .. w.used .. (w.used == 1 and " interval" or " intervals"))
        or "No timed interval yet" }
    local ns = old()
    local days = ns and ask(ns.LedgerDays, false)
    if type(days) == "table" then
        local _, earned, spent = ask(ns.LedgerTotals, days, ask(ns.Today), 7)
        if finite(earned) and finite(spent) then parts[#parts + 1] = "Gold ledger, 7 days   +" .. floor(earned) .. "  -" .. floor(spent) end   -- (17.0 harness fix: a plain minus; the game fonts have no U+2212)
    end
    return table.concat(parts, "   /   ")
end

-- Interval trends: the last n against the n before them.
function A.windows(t, n)
    n = integer(n, 1, KEEP) and n or 3
    local last = #t
    local recent = sums(t, max(1, last - n + 1), last)
    local prior = sums(t, max(1, last - 2 * n + 1), max(0, last - n))
    recent.first = max(1, last - n + 1)
    prior.first = max(1, last - 2 * n + 1)
    if last - n < 1 then prior.first = last + 1 end
    return { recent = recent, prior = prior, n = n }
end
function A.changeText(r)
    if not r or not r.recent.rate then return "No timed recent intervals." end
    if not r.prior.rate then return "Recent   " .. signed(r.recent.rate) .. " copper / hour   /   no earlier intervals to compare." end
    return string.format("Recent against prior   %s copper / hour", signed(r.recent.rate - r.prior.rate))
end

-- Session goals: each of the last n intervals against an hourly goal (0: off).
function A.goal(t, n, goal)
    if not A.valid(t) then return nil, "Records unavailable. Earlier data preserved." end
    n = integer(n, 1, KEEP) and n or 5
    goal = finite(goal) and goal > 0 and goal or 0
    local first = max(1, #t - n + 1)
    local w = sums(t, first, #t)
    local r = { rows = {}, count = w.count, used = w.used, seconds = w.seconds, rate = w.rate, missing = w.missing,
        zero = w.zero, met = 0, peak = 1, goal = goal }
    r.delta = w.rate and (w.rate - goal) or nil
    for i = first, #t do
        local s = t[i]
        local row = { index = i, duration = s.duration, net = s.net }
        if s.net and s.duration > 0 then
            row.rate = s.net * 3600 / s.duration
            row.value = goal > 0 and row.rate - goal or row.rate
            if goal > 0 and row.rate >= goal then r.met = r.met + 1 end
            r.peak = max(r.peak, abs(row.value))
        end
        r.rows[#r.rows + 1] = row
    end
    return r
end

-- Session groups: intervals split where the break between them is longer than `gap` seconds (0: every interval).
function A.runs(t, gap)
    if not A.valid(t) then return nil, "Records unavailable. Earlier data preserved." end
    gap = finite(gap) and gap >= 0 and gap or 900
    local groups, g = {}, nil
    for i, r in ipairs(t) do
        local prev = t[i - 1]
        local pause = prev and (r.at - (prev.at + prev.duration)) or 0
        local overlap = prev and pause < 0
        if not g or overlap or pause > gap then
            g = { first = i, last = i, rows = {}, pause = 0, elapsed = 0, overlap = overlap or nil, start = r.at }
            groups[#groups + 1] = g
            pause = 0
        else g.pause = g.pause + pause end
        g.last = i
        g.elapsed = g.elapsed + r.duration
        g.span = max(0, r.at + r.duration - g.start)
        g.rows[#g.rows + 1] = { index = i, gap = max(0, pause), duration = r.duration, amount = r.net,
            rate = r.net and r.duration > 0 and r.net * 3600 / r.duration or nil }
    end
    for _, x in ipairs(groups) do
        local w = sums(t, x.first, x.last)
        x.stats = { seconds = w.seconds, net = w.net, rate = w.rate, used = w.used, count = w.count }
        x.start = nil
    end
    return groups
end

-- Group notices: the busiest of the ten-second intervals F.signals keeps in memory.
function A.activity(h)
    if type(h) ~= "table" then return nil end
    local r = { total = 0, active = 0, peak = 0 }
    for i, row in ipairs(h) do
        local n = type(row) == "table" and row.total
        if finite(n) and n > 0 then
            r.total, r.active = r.total + n, r.active + 1
            if n > r.peak then r.peak, r.index = n, i end
        end
    end
    return r
end

-- Profiler and Benchmarks: two finished recordings of F.profiler (A.last, A.previous).
local function frames(x) return type(x) == "table" and finite(x.frames) and x.frames > 0 end
function A.profileDelta(last, previous)
    if not frames(last) or not frames(previous) then return nil, "Finish two recordings to compare." end
    local d = { over = 100 * ((last.over or 0) / last.frames - (previous.over or 0) / previous.frames) }
    if finite(last.total) and finite(previous.total) and (last.timed or 0) > 0 and (previous.timed or 0) > 0 then
        d.cost = last.total / last.frames - previous.total / previous.frames
    end
    return d
end
function A.ownerComparison(last, previous)
    local d, why = A.profileDelta(last, previous)
    if not d then return nil, why end
    local by, rows = {}, {}
    local function add(sample, key)
        for _, r in ipairs(type(sample.rows) == "table" and sample.rows or {}) do
            if type(r) == "table" and type(r.name) == "string" then
                local row = by[r.name]
                if not row then row = { name = r.name } by[r.name] = row rows[#rows + 1] = row end
                local timed = (r.count or 0) > (r.unknown or 0)
                row[key] = { rate = timed and (r.total or 0) / sample.frames or nil, events = (r.delivered or 0) / sample.frames }
            end
        end
    end
    add(previous, "before")
    add(last, "now")
    for _, row in ipairs(rows) do
        local a, b = row.before, row.now
        if a and b then
            if a.rate and b.rate then row.change = b.rate - a.rate end
            row.events = b.events - a.events
        end
    end
    table.sort(rows, function(a, b)
        local x, y = abs(a.change or 0), abs(b.change or 0)
        if x ~= y then return x > y end
        return a.name < b.name
    end)
    return { rows = rows, over = d.over, cost = d.cost }
end

local function describe(r, i)
    return string.format("#%d   %.0f s   %s copper", i, r.duration, signed(r.net))
end

-- /fgui analytics: start, stop, cancel, status, last, compare, ledger, clear confirm.
function A.run(args, t)
    args = type(args) == "string" and args:lower():gsub("^%s+", ""):gsub("%s+$", "") or ""
    local clock, at = read(GetTime), read(time)
    if args == "start" then
        if live then return "An interval is already running. Stop or cancel it first." end
        if not finite(clock) or not integer(at, 1, 1e11) then return "Clock unavailable. Nothing started." end
        live = { clock = clock, at = at, money = money() }
        A.generation = A.generation + 1
        return "Interval started. Use /fgui analytics stop to record it."
    elseif args == "stop" then
        if not live then return "No interval running. Use /fgui analytics start." end
        if not finite(clock) or clock < live.clock then return "Clock unavailable. The interval keeps running." end
        local m = money()
        local row = { at = live.at, duration = floor((clock - live.clock) * 10 + .5) / 10, net = live.money and m and m - live.money or nil }
        t[#t + 1] = row
        while #t > KEEP do table.remove(t, 1) end
        return "Interval recorded   /   " .. describe(row, #t), t
    elseif args == "cancel" then
        if not live then return "No interval running." end
        A.cancel()
        return "Interval cancelled. Nothing recorded."
    elseif args == "clear confirm" then
        return "Intervals cleared.", {}
    elseif args == "clear" then
        return "Forget every saved interval? Use /fgui analytics clear confirm."
    elseif args == "last" then
        local r = t[#t]
        return r and describe(r, #t) or "No intervals recorded."
    elseif args == "compare" then
        local a, b = t[#t], t[#t - 1]
        if not (a and b) then return "Record two intervals to compare." end
        local x = a.net and a.duration > 0 and a.net * 3600 / a.duration
        local y = b.net and b.duration > 0 and b.net * 3600 / b.duration
        if not (x and y) then return "Both intervals need a timed balance." end
        return string.format("Last %s / h   ·   previous %s / h   ·   change %s / h", signed(x), signed(y), signed(x - y))
    elseif args == "ledger" then
        return A.rate(t)
    elseif args == "" or args == "status" then
        if live then
            local m = money()
            return string.format("Interval running   %.0f s", finite(clock) and clock - live.clock or 0) ..
                (live.money and m and ("   /   " .. signed(m - live.money) .. " copper") or "") .. "   /   " .. #t .. " saved"
        end
        return "No interval running   /   " .. #t .. (#t == 1 and " saved" or " saved")
    end
    return "/fgui analytics start   ·   stop   ·   cancel   ·   status   ·   last   ·   compare   ·   ledger   ·   clear confirm"
end

F.providers.register("Analytics", F.version, A)
