-- (14.0) Estimates from the prices the add-on already keeps for your faction and realm: medians, change,
-- value per hour of gathering. All amounts in copper.
local _, ns = ...
local R = ns.nextRuntime
local E = {}
ns.nextEconomy = E
local function nonnegative(v)
    v = R.number(v)
    if v and v >= 0 then return v end
end
function E.median(a)
    if #a == 0 then return nil end
    local b = {}
    for i, v in ipairs(a) do b[i] = v end
    table.sort(b)
    local i = math.floor((#b + 1) / 2)
    return #b % 2 == 1 and b[i] or (b[i] + b[i + 1]) / 2
end
local median = E.median
function E.price(id)
    id = R.number(id)
    if not id or id <= 0 then return nil, "invalid item" end
    local e = R.copy(R.ask(ns.PriceEntry, id))
    if type(e) ~= "table" then return nil, "no price" end
    local rows, values = {}, {}
    if type(e.hist) == "table" then
        for d, p in pairs(e.hist) do
            if R.number(d) and nonnegative(p) and p > 0 then rows[#rows + 1] = { day = d, price = p } end
        end
    end
    table.sort(rows, function(a, b) return a.day < b.day end)
    for _, r in ipairs(rows) do values[#values + 1] = r.price end
    local mid = median(values)
    local dev = {}
    if mid then
        for _, p in ipairs(values) do dev[#dev + 1] = math.abs(p - mid) end
    end
    local latest = nonnegative(e.price)
    local age
    if R.number(e.day) and ns.Today and ns.DaysBetween then
        age = R.number(R.ask(ns.DaysBetween, e.day, R.ask(ns.Today)))
    end
    local change = #rows >= 2 and (rows[#rows].price / rows[1].price - 1) * 100 or nil
    return {
        item = id,
        house = R.string(R.ask(ns.PriceHouseKey)),
        latest = latest,
        day = R.number(e.day),
        ageDays = age,
        median = mid,
        mad = median(dev),
        samples = #rows,
        changePct = change,
        listed = nonnegative(e.listed),
        listedDay = R.number(e.listedDay),
        history = rows,
    }
end
-- Expected proceeds include sale probability, fee on successful sale, and lost deposit on failure.
-- Unsold inventory is not valued; result is cash-flow expectation, not accounting profit.
function E.scenario(cost, sale, probability, fee, deposit)
    cost, sale, probability, fee, deposit = nonnegative(cost), nonnegative(sale), nonnegative(probability), nonnegative(fee), nonnegative(deposit)
    if not (cost and sale and probability and fee and deposit) or probability > 1 or fee > 1 then
        return nil, "invalid scenario"
    end
    local net = sale * (1 - fee)
    local expected = probability * net - (1 - probability) * deposit - cost
    return {
        expected = expected,
        profitIfSold = net - cost,
        lossIfUnsold = -cost - deposit,
        breakEvenProbability = (net + deposit) > 0 and (cost + deposit) / (net + deposit) or nil,
        returnPct = cost > 0 and expected / cost * 100 or nil,
    }
end
function E.craft(reagents, outputs, probability, fee, deposit)
    if not R.readable(reagents) or not R.readable(outputs) or type(reagents) ~= "table" or type(outputs) ~= "table" or #reagents == 0 or #outputs == 0 then
        return nil, "recipe required"
    end
    local cost, sale = 0, 0
    for _, r in ipairs(reagents) do
        local q, p = nonnegative(R.field(r, "quantity")), nonnegative(R.field(r, "unitCost"))
        if not q or q <= 0 or not p then return nil, "unpriced reagent" end
        cost = cost + q * p
    end
    for _, r in ipairs(outputs) do
        local q, p = nonnegative(R.field(r, "quantity")), nonnegative(R.field(r, "unitPrice"))
        if not q or q <= 0 or not p then return nil, "unpriced output" end
        sale = sale + q * p
    end
    local result, why = E.scenario(cost, sale, probability, fee, deposit)
    if result then
        result.cost = cost
        result.sale = sale
    end
    return result, why
end
function E.value(items)
    local total, unknown = 0, 0
    local oldest
    if not R.readable(items) then return { estimatedCopper = 0, unpricedUnits = 0, unavailable = true } end
    for id, q in pairs(type(items) == "table" and items or {}) do
        if R.number(id) and nonnegative(q) then
            local price, source, day = R.ask(ns.GoldItemValue, id)
            if nonnegative(price) and source then
                total = total + price * q
                if R.number(day) and (not oldest or day < oldest) then oldest = day end
            else
                unknown = unknown + q
            end
        end
    end
    return { estimatedCopper = total, unpricedUnits = unknown, oldestAuctionDay = oldest }
end
function E.gatherRanking()
    local out = {}
    local r = ns.root
    local maps = type(r) == "table" and r.goldGather
    if type(maps) ~= "table" then return out end
    for map, g in pairs(maps) do
        if R.number(map) and type(g) == "table" and nonnegative(g.secs) and g.secs > 0 then
            local v = E.value(g.items)
            v.map = map
            v.seconds = g.secs
            v.observations = nonnegative(g.n) or 0
            v.copperPerHour = v.estimatedCopper * 3600 / g.secs
            out[#out + 1] = v
        end
    end
    table.sort(out, function(a, b) return a.copperPerHour > b.copperPerHour end)
    return out
end
