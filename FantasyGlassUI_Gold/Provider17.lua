local ns = _G.FantasyGlassUI
if type(ns) ~= "table" then return end
------------------------------------------------------------------------------------------
-- (17.0) The Gold pack as 17.0's "Gold" provider (FantasyGlassUI_Remastered/Integration/Providers.lua).
-- 17.0's studio pages (Quote history, Market review, Supplies, Merchant basket, Batch costs, the Ledger's prices)
-- ask it for unit prices. A price is the player's own manual quote (/fgui gold quote ID COPPER, kept here for this
-- character, the last eight per item) while it is under a day old, and otherwise the price 16.x already keeps:
-- a vendor's asking price seen by the Gold pack, or the auction house price from your own browsing and scans
-- (ns.PriceEntry). Only arithmetic and the player's own notes: nothing is bought, sold or posted.
-- Data: FantasyGlassUI17Gold27DB.characters[character] = { [itemID] = { { cost = unit copper, at = epoch }, ... } }.
-- (The store is declared in FantasyGlassUI_Remastered.toc, so 17.0 reads it before this pack loads.)
------------------------------------------------------------------------------------------
local F = _G.FantasyGlassUI17

local G = {}
local DAY = 86400
local KEEP, ITEMS = 8, 200                        -- quotes kept per item, items kept
local floor, max, min, abs = math.floor, math.max, math.min, math.abs

local function old() local ns = _G.FantasyGlassUI return type(ns) == "table" and ns or nil end
local function finite(v) return type(v) == "number" and v == v and v > -math.huge and v < math.huge end
local function integer(v, lo, hi) return finite(v) and v >= lo and v <= hi and v % 1 == 0 end
local function now() local C = F.client local t = C and C.number and C.number(time) if integer(t, 1, 1e11) then return t end end
local function ask(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c = pcall(fn, ...)
    if ok then return a, b, c end
end
local function copper(n) return string.format("%.0f", n) end

function G.valid(t)
    if type(t) ~= "table" or getmetatable(t) then return false end
    local n = 0
    for id, list in pairs(t) do
        n = n + 1
        if n > ITEMS or not integer(id, 1, 2147483647) or type(list) ~= "table" or getmetatable(list) then return false end
        local count = 0
        for i, q in pairs(list) do
            count = count + 1
            if not integer(i, 1, KEEP) or type(q) ~= "table" or getmetatable(q) or not integer(q.cost, 0, 1e11)
                or not integer(q.at, 1, 1e11) then return false end
            for k in pairs(q) do if k ~= "cost" and k ~= "at" then return false end end
        end
        if count == 0 or count ~= #list then return false end
    end
    return true
end

-- The player's own quotes for this character (read only).
local function book()
    local t = F.providers.data("Gold")
    if t and G.valid(t) then return t end
    return {}
end
local function latest(list) return type(list) == "table" and list[#list] or nil end

-- 16.x's price for buying one: a vendor's (Gold pack, 180 days) or the auction house's (today's lowest, else the usual).
local function market(id)
    local ns = old()
    if not ns then return end
    local vendor = ask(ns.GoldVendorBuy, id)
    if not (finite(vendor) and vendor > 0) then vendor = nil end
    local e = ask(ns.PriceEntry, id)
    local ah, day
    if type(e) == "table" then
        local today = ask(ns.Today)
        ah = e.price
        if e.day ~= today then ah = ask(ns.AuctionUsual, e) or e.price end
        if not (finite(ah) and ah > 0) then ah = nil end
        day = integer(e.day, 1, 99991231) and e.day or nil
    end
    if vendor and (not ah or vendor <= ah) then return floor(vendor), "vendor price" end
    if ah then return floor(ah), "auction price" .. (day and (" " .. day) or ""), day end
end

-- One unit: copper, where it came from, and until when (epoch) that stays so.
local function unit(id, t, at)
    at = at or now()
    local q = latest((t or book())[id])
    if q and at and at >= q.at and at - q.at <= DAY then return q.cost, "manual quote", q.at + DAY end
    local price, source = market(id)
    if price then return price, source, at and at + 3600 end
end

-- msg, total copper (nil when unknown) for `qty` of item `id`.
function G.price(id, qty)
    qty = qty or 1
    if not integer(id, 1, 2147483647) or not integer(qty, 0, 1e9) then return "Enter an item ID and a whole quantity.", nil end
    local each, source = unit(id)
    if not each then return "No recent price for item " .. id .. ". Use /fgui gold quote " .. id .. " COPPER.", nil end
    local total = each * qty
    if total >= 9e15 then return "Total exceeds the supported range.", nil end
    return string.format("%d × %s = %s copper   (%s)", qty, copper(each), copper(total), source), total
end

-- A price function for the Workbench and the studio: price(id, qty) -> msg, total; why; and age() -> from, until.
function G.estimator()
    local t, first, deadline = book(), now(), nil
    local function price(id, qty)
        qty = qty or 1
        if not integer(id, 1, 2147483647) or not integer(qty, 0, 1e9) then return "Invalid request.", nil end
        local each, source, untilTime = unit(id, t, first)
        if not each then return "No recent price for item " .. id .. ".", nil end
        if untilTime then deadline = deadline and min(deadline, untilTime) or untilTime end
        local total = each * qty
        if total >= 9e15 then return "Total exceeds the supported range.", nil end
        return string.format("%s copper   (%s)", copper(total), source), total
    end
    local function age() return first, deadline or (first and first + 3600) end
    return price, nil, age
end

function G.series(list)
    local out = {}
    for i, q in ipairs(type(list) == "table" and list or {}) do out[i] = { cost = q.cost, at = q.at } end
    return out
end

-- A merchant's total (Market review's bundle: { packs, units, surplus, cost }) against the price for `missing`.
function G.compareOffer(id, missing, total)
    local msg, quote = G.price(id, missing)
    if not quote then return msg end
    if type(total) ~= "table" or not finite(total.cost) then return "Price   " .. msg end
    local d = quote - total.cost
    return string.format("Price %s copper  /  merchant %s copper  /  %s", copper(quote), copper(total.cost),
        d > 0 and ("merchant " .. copper(d) .. " cheaper") or d < 0 and ("merchant " .. copper(-d) .. " dearer") or "same")
end

local function balanceText(total)
    local money = F.client and F.client.number and F.client.number(GetMoney)
    if not integer(money, 0, 9e15) or not total then return "" end
    return "   ·   " .. (money >= total and "Balance covers it" or ("Short " .. copper(total - money)))
end

-- Merchant basket: each row's cost at these prices (row.cost), and the sums beside the merchant's (`totals.known`).
function G.basket(list, totals)
    if type(list) ~= "table" then return nil, "No basket." end
    local price, _, age = G.estimator()
    local q = { total = 0, priced = 0, short = 0 }
    for _, r in ipairs(list) do
        r.cost = nil
        if r.missing == 0 then r.cost = 0
        elseif integer(r.missing, 1, 1e9) then
            q.short = q.short + 1
            local _, cost = price(r.id, r.missing)
            r.cost = cost
            if cost then q.priced = q.priced + 1 end
        end
        if q.total and r.cost then q.total = q.total + r.cost elseif r.missing ~= 0 then q.total = nil end
    end
    if q.total and type(totals) == "table" and finite(totals.known) then q.difference = totals.known - q.total end
    q.balance = balanceText(q.total)
    q.at, q.untilTime = age()
    return q
end

-- Quote history: one row per item, by mode ("Newest", "Movers", "Stale", "Project" with Workbench's lines).
function G.notebook(t, at, mode, lines)
    if not G.valid(t) then return nil, "Quotes unreadable. Earlier data preserved." end
    if not integer(at, 1, 1e11) then return nil, "Clock unavailable." end
    local expiry
    local function row(id)
        local list = t[id]
        local r = { id = id, series = G.series(list) }
        local q, p = latest(list), list and list[#list - 1]
        if q then
            r.cost, r.fresh = q.cost, at >= q.at and at - q.at <= DAY
            if r.fresh then expiry = expiry and min(expiry, q.at + DAY) or q.at + DAY end
            if p and p.cost > 0 then r.delta = q.cost - p.cost r.percent = 100 * r.delta / p.cost end
        end
        return r
    end
    local out = {}
    if mode == "Project" then
        for _, line in ipairs(type(lines) == "table" and lines or {}) do
            local r = row(line.id)
            r.missing = line.missing
            if r.fresh and line.missing then r.estimate = r.cost * line.missing end
            out[#out + 1] = r
        end
        return out, nil, expiry
    end
    for id in pairs(t) do
        local r = row(id)
        if mode == "Movers" and r.percent or mode == "Stale" and not r.fresh or mode ~= "Movers" and mode ~= "Stale" then
            out[#out + 1] = r
        end
    end
    table.sort(out, function(a, b)
        if mode == "Movers" and abs(a.percent) ~= abs(b.percent) then return abs(a.percent) > abs(b.percent) end
        local x, y = latest(t[a.id]).at, latest(t[b.id]).at
        if x ~= y then return x > y end
        return a.id < b.id
    end)
    return out, nil, expiry
end

-- The change in cost of `qty` against the quote before the latest (Project budget), or nil.
function G.change(id, qty)
    local list = book()[id]
    local q, p = latest(list), list and list[#list - 1]
    if not (q and p and integer(qty, 0, 1e9)) then return nil end
    return (q.cost - p.cost) * qty
end

local function history(id)
    local list = book()[id]
    local parts = {}
    if list then parts[#parts + 1] = #list .. (#list == 1 and " manual quote" or " manual quotes") end
    local ns = old()
    local e = ns and ask(ns.PriceEntry, id)
    if type(e) == "table" then
        local n, low, high = 0, nil, nil
        for _, p in pairs(type(e.hist) == "table" and e.hist or {}) do
            if finite(p) and p > 0 then n = n + 1 low = low and min(low, p) or p high = high and max(high, p) or p end
        end
        if n > 0 then parts[#parts + 1] = string.format("auction %d days, %s – %s", n, copper(low), copper(high))
        elseif finite(e.price) then parts[#parts + 1] = "auction " .. copper(e.price) end
    end
    return #parts > 0 and table.concat(parts, "   /   ") or "No price history."
end

local function id(text) local n = tonumber(text) if integer(n, 1, 2147483647) then return n end end

-- /fgui gold ...: quote ID COPPER, show ID, history ID, forget ID, clear confirm; "" is the status.
function G.run(args, t)
    args = type(args) == "string" and args:lower():gsub("^%s+", ""):gsub("%s+$", "") or ""
    local cmd, rest = args:match("^(%S*)%s*(.-)$")
    if cmd == "quote" then
        local a, b = rest:match("^(%d+)%s+(%d+)$")
        local item, cost = id(a), tonumber(b)
        if not item or not integer(cost, 0, 1e11) then return "Use /fgui gold quote ITEM_ID UNIT_COPPER." end
        local at = now()
        if not at then return "Clock unavailable. Quote not saved." end
        local n = 0
        for _ in pairs(t) do n = n + 1 end
        if not t[item] and n >= ITEMS then return "Quote limit reached. Forget an item first." end
        local list = t[item] or {}
        list[#list + 1] = { cost = cost, at = at }
        while #list > KEEP do table.remove(list, 1) end
        t[item] = list
        return "Quote saved   /   item " .. item .. "   /   " .. copper(cost) .. " copper each.", t
    elseif cmd == "show" or cmd == "price" then
        local item = id(rest)
        if not item then return "Use /fgui gold show ITEM_ID." end
        return G.price(item, 1)
    elseif cmd == "history" then
        local item = id(rest)
        if not item then return "Use /fgui gold history ITEM_ID." end
        return history(item)
    elseif cmd == "forget" then
        local item = id(rest)
        if not item or not t[item] then return "No quotes saved for that item." end
        t[item] = nil
        return "Quotes for item " .. item .. " forgotten.", t
    elseif cmd == "clear" then
        if rest ~= "confirm" then return "Forget every manual quote? Use /fgui gold clear confirm." end
        return "Manual quotes cleared.", {}
    elseif cmd == "" or cmd == "status" then
        local n = 0
        for _ in pairs(t) do n = n + 1 end
        return n .. (n == 1 and " item quoted" or " items quoted") .. "   /   older quotes fall back to vendor and auction prices."
    end
    return "/fgui gold quote ID COPPER   ·   show ID   ·   history ID   ·   forget ID   ·   clear confirm"
end

if type(F) == "table" and type(F.providers) == "table" and type(F.providers.register) == "function" then
    F.providers.register("Gold", F.version, G)
end
ns.FolderFileDone("gold", "Provider17.lua")
