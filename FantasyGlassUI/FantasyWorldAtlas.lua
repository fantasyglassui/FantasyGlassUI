-- (14.0) The world atlas: places you mark (deaths are marked by themselves while it is on), a grid of where
-- they happened and how risky a route is. Off until /fgui world enable.
local _, ns = ...
local H, R, S = ns.roadmap, ns.nextRuntime, ns.fantasy15
local W = {}
S.atlas = W
local kinds = {
    death = true,
    enemy = true,
    competition = true,
    discovery = true,
    bookmark = true,
    hazard = true,
    resource = true,
}
function W.observe(kind, map, x, y, label)
    if not kinds[kind] or not H.id(map) or not H.num(x, 0, 1) or not H.num(y, 0, 1) or not H.str(label, 120) then
        return nil, "invalid observation"
    end
    local t = S.store("atlas")
    if not t then return nil, "no storage" end
    H.push(t, { kind = kind, map = map, x = x, y = y, label = label, at = H.epoch() or 0 }, 1500)
    return true
end
function W.here(kind, label)
    local m, x, y = R.position()
    return W.observe(kind, m, x, y, label)
end
function W.list(map, kind)
    local a = {}
    for _, v in ipairs(S.store("atlas") or {}) do
        if type(v) == "table" and (not map or v.map == map) and (not kind or v.kind == kind) then
            a[#a + 1] = R.copy(v)
        end
    end
    return a
end
function W.grid(map, kind, cells)
    cells = H.num(cells, 2, 50)
    if not H.id(map) or not kinds[kind] or not cells then return nil, "invalid grid" end
    cells = math.floor(cells)
    local out = {}
    for _, v in ipairs(W.list(map, kind)) do
        local x = math.min(cells - 1, math.floor(v.x * cells))
        local y = math.min(cells - 1, math.floor(v.y * cells))
        local k = x .. ":" .. y
        out[k] = (out[k] or 0) + 1
    end
    return { cells = cells, counts = out, label = "recorded observations; not absolute density" }
end
function W.routeRisk(map, points, radius)
    if not H.id(map) or type(points) ~= "table" or #points > 100 or not H.num(radius, 0.001, 1) then
        return nil, "invalid route"
    end
    for _, p in ipairs(points) do
        if type(p) ~= "table" or not H.num(p.x, 0, 1) or not H.num(p.y, 0, 1) then return nil, "invalid point" end
    end
    local hazards = W.list(map, "death")
    for _, v in ipairs(W.list(map, "hazard")) do hazards[#hazards + 1] = v end
    local score = 0
    for _, h in ipairs(hazards) do
        for _, p in ipairs(points) do
            if (h.x - p.x) ^ 2 + (h.y - p.y) ^ 2 <= radius ^ 2 then
                score = score + 1
                break
            end
        end
    end
    return {
        nearbyObservations = score,
        samples = #hazards,
        label = "recorded hazards near waypoints; not safety guarantee",
    }
end
H.register("fg15atlas", {
    start = function(own)
        local cancel = R.subscribe("fg15:death", "PLAYER_DEAD", function()
            if S.flag("atlas") then W.here("death", "Observed player death") end
        end)
        if not cancel then return false end
        own(cancel)
        return true
    end,
})
-- (14.0) After a reload, an atlas the player switched on earlier starts again (once out of a fight).
local stopLogin, stopCalm
local function resume()
    if R.inCombat() then return end
    S.resume("atlas")
    if stopLogin then
        stopLogin()
        stopLogin = nil
    end
    if stopCalm then
        stopCalm()
        stopCalm = nil
    end
end
stopLogin = R.subscribe("fg15atlas:login", "PLAYER_ENTERING_WORLD", resume)
stopCalm = R.subscribe("fg15atlas:calm", "PLAYER_REGEN_ENABLED", resume)
