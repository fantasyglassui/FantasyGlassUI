-- (14.0) Estimated inventory value (/fgui inventory): your bags read through the game's container calls,
-- priced from the prices already kept (the info bar shows the free bag slots on its own).
local _, ns = ...
local H, R, S = ns.roadmap, ns.nextRuntime, ns.fantasy15
local I = {}
S.inventory = I
function I.capture(items, free)
    if type(items) ~= "table" or #items > 500 or not H.num(free, 0, 1000) then return nil, "invalid snapshot" end
    local rows = {}
    local seen = {}
    for _, v in ipairs(items) do
        if type(v) ~= "table" or not H.id(v.id) or not H.id(v.qty) or seen[v.id] then
            return nil, "invalid or duplicate item"
        end
        seen[v.id] = true
        rows[#rows + 1] = { id = v.id, qty = v.qty }
    end
    local t = S.store("inventory")
    if not t then return nil, "no storage" end
    H.push(t, { items = rows, free = free, at = H.epoch() or 0 }, 30)
    return true
end
function I.scan()
    if R.inCombat() then return nil, "outside combat only" end
    local c = C_Container
    local slots = c and c.GetContainerNumSlots
    local free = c and c.GetContainerNumFreeSlots
    local info = c and c.GetContainerItemInfo
    if type(info) ~= "function" or type(slots) ~= "function" or type(free) ~= "function" then
        return nil, "container info API unavailable"
    end
    local counts, total = {}, 0
    for bag = 0, 4 do
        local n = H.num(R.ask(slots, bag), 0, 100)
        local f = H.num(R.ask(free, bag), 0, 100)
        if not (n and f) then return nil, "bag data unavailable" end
        total = total + f
        for slot = 1, n do
            local ok, v = pcall(info, bag, slot)
            if not ok then return nil, "bag item read failed" end
            if not R.readable(v) then return nil, "restricted bag data" end
            if v ~= nil and type(v) ~= "table" then return nil, "invalid bag data" end
            if type(v) == "table" then
                local id, q = H.id(R.field(v, "itemID")), H.id(R.field(v, "stackCount"))
                if not (id and q) then return nil, "restricted or incomplete item data" end
                counts[id] = (counts[id] or 0) + q
            end
        end
    end
    local a = {}
    for id, qty in pairs(counts) do a[#a + 1] = { id = id, qty = qty } end
    return I.capture(a, total)
end
function I.summary()
    local t = S.store("inventory") or {}
    local last = t[#t]
    if type(last) ~= "table" or type(last.items) ~= "table" or not H.num(last.free) then
        return nil, "invalid or missing snapshot"
    end
    local value, unknown = 0, 0
    for _, v in ipairs(last.items) do
        if type(v) ~= "table" or not H.id(v.id) or not H.num(v.qty, 1) then return nil, "invalid snapshot row" end
        local p = ns.nextEconomy.price(v.id)
        if p and H.num(p.latest) and H.num(p.ageDays, 0, 2) then
            value = value + p.latest * v.qty
        else
            unknown = unknown + v.qty
        end
    end
    return {
        estimatedValue = value,
        unpricedUnits = unknown,
        free = last.free,
        label = "current observed auction listings, not realized value",
    }
end
function I.reserve(id, qty)
    if not H.id(id) or not H.num(qty, 0, 100000) or qty ~= math.floor(qty) then return nil, "invalid reservation" end
    return S.put("reservations", "i" .. id, qty, 500)
end
function I.restock(id, target, owned)
    if not H.id(id) or not H.num(target) or not H.num(owned) then return nil, "invalid quantities" end
    return { needed = math.max(0, target - owned) }
end
function I.capacity(free, slotsPerHour)
    if not H.num(free) or not H.num(slotsPerHour, 0.001) then return nil, "invalid inputs" end
    return free / slotsPerHour
end
function I.allocate(stock, recipes)
    if not H.num(stock, 0, 100000) or type(recipes) ~= "table" or #recipes > 50 then return nil, "invalid inputs" end
    local a = {}
    for _, r in ipairs(recipes) do
        if type(r) ~= "table" or not H.key(r.id) or not H.id(r.units) or not H.num(r.profit) or not H.id(r.max) then
            return nil, "invalid recipe"
        end
        a[#a + 1] = R.copy(r)
    end
    table.sort(a, function(x, y) return x.profit / x.units > y.profit / y.units end)
    local out = {}
    for _, r in ipairs(a) do
        local n = math.min(r.max, math.floor(stock / r.units))
        if n > 0 then
            out[#out + 1] = { id = r.id, crafts = n }
            stock = stock - n * r.units
        end
    end
    return { plan = out, remaining = stock, label = "greedy single-material estimate; not globally optimal" }
end
