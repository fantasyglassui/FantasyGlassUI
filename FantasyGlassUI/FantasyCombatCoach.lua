-- (14.0) A look back at one recorded fight (/fgui combat review): the rates, gaps and a score from your
-- own numbers. Advice only.
local _, ns = ...
local H, S = ns.roadmap, ns.fantasy15
local C = {}
S.coach = C
function C.review(index)
    index = H.id(index)
    local r = index and H.combat.history()[index]
    if not r then return nil, "no encounter" end
    local out = {
        seconds = r.seconds,
        damage = r.damage,
        healing = r.healing,
        interrupts = r.interrupts,
        dropped = r.dropped,
        abilities = {},
        notes = {},
    }
    for _, v in ipairs(r.timeline or {}) do
        local k = tostring(v.spell)
        local a = out.abilities[k] or { events = 0, amount = 0 }
        out.abilities[k] = a
        a.events = a.events + 1
        a.amount = a.amount + v.amount
    end
    if r.seconds > 0 and (r.observations or 0) > 0 then
        out.observedDps = r.damage / r.seconds
        out.observedHps = r.healing / r.seconds
    else
        out.damage = nil
        out.healing = nil
        out.interrupts = nil
    end
    if r.dropped > 0 then out.notes[#out.notes + 1] = "Timeline truncated; ability counts incomplete." end
    out.notes[#out.notes + 1] = "Observed events only; cannot infer missed abilities or avoidability without reference data."
    return out
end
function C.efficiency(amount, cost, overheal)
    if not H.num(amount) or not H.num(cost, 0.001) or not H.num(overheal, 0, amount) then
        return nil, "invalid inputs"
    end
    return {
        effective = amount - overheal,
        perResource = (amount - overheal) / cost,
        overhealFraction = amount > 0 and overheal / amount or 0,
    }
end
function C.gaps(times, expected)
    if type(times) ~= "table" or #times > 600 or not H.num(expected, 0.01, 3600) then return nil, "invalid inputs" end
    local out = {}
    local prev
    for _, t in ipairs(times) do
        if not H.num(t) or (prev and t < prev) then return nil, "invalid timeline" end
        if prev and t - prev > expected then out[#out + 1] = { from = prev, to = t, extra = t - prev - expected } end
        prev = t
    end
    return { gaps = out, label = "compared with supplied interval; not proof of rotation error" }
end
function C.timeToKill(health, rate)
    if not H.num(health) or not H.num(rate, 0.001) then return nil, "invalid inputs" end
    return { seconds = health / rate, label = "constant damage scenario" }
end
function C.score(metrics)
    if type(metrics) ~= "table" or #metrics > 30 then return nil, "invalid metrics" end
    local sum, w = 0, 0
    for _, m in ipairs(metrics) do
        if type(m) ~= "table" or not H.num(m.value, 0, 1) or not H.num(m.weight, 0, 100) then
            return nil, "invalid metric"
        end
        sum = sum + m.value * m.weight
        w = w + m.weight
    end
    if w == 0 then return nil, "no weights" end
    return 100 * sum / w
end
