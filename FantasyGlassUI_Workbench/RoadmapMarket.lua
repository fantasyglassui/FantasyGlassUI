-- (14.0) Market tools on the prices already kept: alerts at a price (/fgui market watch), trends, a chart
-- in text, supply, and the arithmetic of a flip, a craft or a vendor sale.
local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
local H, R, E = ns.roadmap, ns.nextRuntime, ns.nextEconomy
local M = {}
H.market = M
local function house()
    local key = R.string(R.ask(ns.PriceHouseKey))
    if not key or #key > 128 then return nil, "no auction house" end
    local s = H.store("markets")
    if not s then return nil, "storage unavailable" end
    if not s[key] then
        if H.count(s) >= 16 then return nil, "house limit" end
        s[key] = { watch = {}, snapshots = {} }
    end
    return s[key]
end
function M.watch(id, below, above)
    id = H.id(id)
    below, above = H.num(below), H.num(above)
    if not id or not (below or above) or (below and above and below >= above) then return nil, "invalid thresholds" end
    local s = house()
    if not s or (not s.watch[id] and H.count(s.watch) >= 100) then return nil, "watch limit or no house" end
    s.watch[id] = { below = below, above = above }
    return true
end
function M.unwatch(id)
    id = H.id(id)
    if not id then return nil, "invalid item" end
    local s = house()
    if s then
        s.watch[id] = nil
        s.snapshots[id] = nil
        return true
    end
end
function M.snapshot()
    local s = house()
    local t = H.epoch()
    if not (s and t) then return nil, "no house or clock" end
    for id, w in pairs(s.watch) do
        local p = E.price(id)
        if p and p.latest and p.ageDays and p.ageDays >= 0 and p.ageDays <= 2 then
            local rows = s.snapshots[id] or {}
            s.snapshots[id] = rows
            local last = rows[#rows]
            if not last or (t - last.at >= 3600 and (last.price ~= p.latest or last.listed ~= p.listed or t - last.at >= 86400)) then
                H.push(rows, { at = t, price = p.latest, listed = p.listed, day = p.day }, 60)
            end
            local hit = w.below and p.latest <= w.below and "below" or w.above and p.latest >= w.above and "above" or "normal"
            if hit ~= "normal" and w.last ~= hit then
                H.alert("Market watch", string.format("Item %d: %s threshold (%d copper)", id, hit, p.latest))
            end
            w.last = hit
        end
    end
    return true
end
function M.history(id)
    local s = house()
    return R.copy(s and id and s.snapshots[id] or {})
end
function M.chart(id)
    local p = E.price(id)
    if not p or #p.history == 0 then return nil, "no recorded prices" end
    local lo, hi = math.huge, 0
    for _, v in ipairs(p.history) do
        lo = math.min(lo, v.price)
        hi = math.max(hi, v.price)
    end
    local rows = {}
    for i = math.max(1, #p.history - 29), #p.history do
        local v = p.history[i]
        local n = hi == lo and 10 or math.floor((v.price - lo) / (hi - lo) * 20 + 0.5)
        rows[#rows + 1] = string.format("%s %s %d copper", v.day, string.rep("#", n + 1), v.price)
    end
    return { rows = rows, min = lo, max = hi, label = "relative recorded asking prices; not completed sales" }
end
function M.trend(id, days)
    days = H.num(days, 1, 30)
    local p = E.price(id)
    if not days or not p or #p.history < 3 or not p.ageDays or p.ageDays < 0 or p.ageDays > 7 then
        return nil, "need fresh dated price history"
    end
    local first = p.history[1]
    local n, sx, sy, sxx, sxy = 0, 0, 0, 0, 0
    for _, v in ipairs(p.history) do
        local x = R.number(R.ask(ns.DaysBetween, first.day, v.day))
        if x then
            local y = v.price
            n = n + 1
            sx = sx + x
            sy = sy + y
            sxx = sxx + x * x
            sxy = sxy + x * y
        end
    end
    local den = n * sxx - sx * sx
    if n < 3 or den <= 0 then return nil, "insufficient distinct dates" end
    local slope = (n * sxy - sx * sy) / den
    local intercept = (sy - slope * sx) / n
    local last = R.number(R.ask(ns.DaysBetween, first.day, p.history[#p.history].day))
    if not last then return nil, "date conversion failed" end
    return {
        samples = n,
        slopePerDay = slope,
        projected = math.max(0, intercept + slope * (last + days)),
        horizonDays = days,
        label = "linear asking-price scenario, not demand or guaranteed sale",
    }
end
function M.flip(id, cost, probability, fee, deposit)
    local p = E.price(id)
    if not p or not p.median or p.samples < 3 or not p.ageDays or p.ageDays < 0 or p.ageDays > 2 then
        return nil, "insufficient fresh history"
    end
    return E.scenario(cost, p.median, probability, fee, deposit)
end
function M.vendor(auction, probability, fee, deposit, vendor)
    vendor = H.num(vendor)
    if not vendor then return nil, "vendor value required" end
    local r, err = E.scenario(0, auction, probability, fee, deposit)
    if not r then return nil, err end
    return {
        auctionExpected = r.expected,
        vendor = vendor,
        preferred = r.expected > vendor and "auction scenario" or "vendor",
    }
end
function M.source(quantity, offers)
    quantity = H.num(quantity, 1, 1e7)
    if not quantity or type(offers) ~= "table" or #offers > 200 then return nil, "invalid offers" end
    local rows = {}
    for _, o in ipairs(offers) do
        if type(o) ~= "table" then return nil, "invalid offer" end
        local q, c = H.num(o.quantity, 1, 1e7), H.num(o.unitCost)
        local label = H.str(o.label)
        if not (q and c and label) then return nil, "invalid offer" end
        rows[#rows + 1] = { quantity = q, unitCost = c, label = label }
    end
    table.sort(rows, function(a, b) return a.unitCost < b.unitCost end)
    local remaining, total, picks = quantity, 0, {}
    for _, o in ipairs(rows) do
        local n = math.min(remaining, o.quantity)
        if n > 0 then
            picks[#picks + 1] = { label = o.label, quantity = n, unitCost = o.unitCost }
            total = total + n * o.unitCost
            remaining = remaining - n
        end
    end
    return { cost = total, missing = remaining, picks = picks, complete = remaining == 0 }
end
function M.roi(investment, netPerCraft)
    investment, netPerCraft = H.num(investment), H.num(netPerCraft, 0.01)
    if not (investment and netPerCraft) then return nil, "positive profit required" end
    return { breakEvenCrafts = math.ceil(investment / netPerCraft) }
end
function M.supply(id)
    local rows = M.history(id)
    local a = {}
    for _, r in ipairs(rows) do
        if H.num(r.listed) then a[#a + 1] = r.listed end
    end
    local latest = a[#a]
    local mid = H.median(a)
    if #a < 3 or not mid or mid == 0 then return nil, "insufficient listing snapshots" end
    return {
        samples = #a,
        latest = latest,
        median = mid,
        ratio = latest / mid,
        label = "listing pressure proxy; sales and demand unknown",
    }
end
H.register("market", { start = function(own) own(assert(H.job("marketwatch", 60, M.snapshot))) end })

-- Workbench is an optional startup addon, loaded after the Core SDK and UI.
if ns.api and ns.api.Roadmap then ns.api.Roadmap.Market = M end
if H.ui and H.ui.widget then
    H.ui.widget("market", "Market", function() return "Use /fgui market watch ITEM LOW HIGH or /fgui market trend ITEM DAYS" end)
end
if ns.commandRegistry then ns.commandRegistry.changed() end
