-- (14.0) The gold ledger you keep by hand (/fgui gold record, /fgui gold ledger): income, spending,
-- break-even and a cautious forecast.
local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
local H, S = ns.roadmap, ns.fantasy15
local M = {}
S.market = M
local types = { income = true, expense = true, buy = true, sell = true }
function M.record(kind, copper, item, qty, note)
    if not types[kind] or not H.num(copper, 0, 1e12) or copper ~= math.floor(copper) or not H.str(note or "Manual entry", 120) or ((kind == "buy" or kind == "sell") and (not H.id(item) or not H.id(qty))) then
        return nil, "invalid transaction"
    end
    local a = S.store("ledger")
    if not a then return nil, "storage unavailable" end
    if #a >= 5000 then return nil, "ledger full; export/archive before continuing" end
    a[#a + 1] = {
        kind = kind,
        copper = copper,
        item = item,
        qty = qty,
        note = note or "Manual entry",
        at = H.epoch() or 0,
    }
    return true
end
function M.statement()
    local income, expense, realized, unmatched = 0, 0, 0, 0
    local lots = {}
    for _, v in ipairs(S.store("ledger") or {}) do
        if v.kind == "income" or v.kind == "sell" then
            income = income + v.copper
        else
            expense = expense + v.copper
        end
        if v.kind == "buy" then
            local l = lots[v.item] or { qty = 0, cost = 0 }
            lots[v.item] = l
            l.qty = l.qty + v.qty
            l.cost = l.cost + v.copper
        elseif v.kind == "sell" then
            local l = lots[v.item]
            local q = math.min(v.qty, l and l.qty or 0)
            if q > 0 then
                local basis = l.cost * q / l.qty
                realized = realized + v.copper * q / v.qty - basis
                l.qty = l.qty - q
                l.cost = l.cost - basis
            end
            unmatched = unmatched + v.qty - q
        end
    end
    return {
        income = income,
        expenses = expense,
        cashFlow = income - expense,
        realizedMatchedProfit = realized,
        unmatchedSoldUnits = unmatched,
        holdings = lots,
        label = "manual ledger; weighted average cost; sales entered net of fees",
    }
end
function M.breakEven(cost, qty, fee, deposit)
    if not H.num(cost) or not H.id(qty) or not H.num(fee, 0, 0.99) or not H.num(deposit) then
        return nil, "invalid inputs"
    end
    return math.ceil((cost + deposit) / (qty * (1 - fee)))
end
function M.risk(samples, age, volatility)
    if not H.num(samples, 0, 100000) or not H.num(age, 0, 3650) or not H.num(volatility, 0, 10) then
        return nil, "invalid inputs"
    end
    return {
        confidence = math.min(1, samples / 30) * math.exp(-age / 7) / (1 + volatility),
        label = "heuristic data quality score, not probability of sale",
    }
end
function M.forecast(hourly, hours, cost)
    if not H.num(hourly) or not H.num(hours, 0, 720) or not H.num(cost) then return nil, "invalid inputs" end
    return { net = hourly * hours - cost, label = "user-supplied scenario; not guaranteed earnings" }
end

if ns.api and ns.api.Fantasy15 then
    ns.api.Fantasy15.Market = { Statement = M.statement, BreakEven = M.breakEven }
end
if ns.commandRegistry then ns.commandRegistry.changed() end
