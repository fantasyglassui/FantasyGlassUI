-- (14.0) World observations you record (/fgui world observe) and routes to share as text. No spawn places
-- are made up, and nothing moves your character.
local _, ns = ...
local H, R = ns.roadmap, ns.nextRuntime
local W = {}
H.world = W
local kinds = { rare = true, treasure = true, herb = true, ore = true, fish = true, event = true, explore = true }
function W.observe(kind, id, map, x, y, label, at)
    id, map = H.id(id), H.id(map)
    x, y = H.num(x, 0, 1), H.num(y, 0, 1)
    label = H.str(label, 100)
    at = H.num(at, 1) or H.epoch()
    if not kinds[kind] or not (id and map and x and y and label and at) then return nil, "invalid observation" end
    local s = H.store("world")
    if not s then return nil, "storage unavailable" end
    s.records = s.records or {}
    local key = kind .. ":" .. id .. ":" .. map .. ":" .. math.floor(x * 100) .. ":" .. math.floor(y * 100)
    local e = s.records[key]
    if not e then
        if H.count(s.records) >= 1500 then return nil, "observation limit" end
        e = { kind = kind, id = id, map = map, x = x, y = y, label = label, times = {} }
        s.records[key] = e
    end
    local last = e.times[#e.times]
    if last and at <= last + 30 then return nil, "duplicate or out of order" end
    H.push(e.times, at, 30)
    e.last = at
    return key
end
function W.here(kind, id, label)
    local map, x, y = R.position()
    return W.observe(kind, id, map, x, y, label)
end
function W.list(map, kind)
    local s = H.store("world")
    local out = {}
    for key, e in pairs(s and s.records or {}) do
        if (not map or e.map == map) and (not kind or e.kind == kind) then
            local row = R.copy(e)
            row.key = key
            out[#out + 1] = row
        end
    end
    table.sort(out, function(a, b) return a.last > b.last end)
    return out
end
function W.interval(key)
    local s = H.store("world")
    local e = s and s.records and s.records[key]
    if not e then return nil, "unknown observation" end
    local gaps = {}
    for i = 2, #e.times do gaps[#gaps + 1] = e.times[i] - e.times[i - 1] end
    if #gaps < 3 then return nil, "need four separated observations" end
    return {
        medianSeconds = H.median(gaps),
        samples = #gaps,
        label = "interval between sightings, NOT a respawn timer",
    }
end
function W.route(name, map, points)
    name, map = H.key(name), H.id(map)
    if not name or not map or type(points) ~= "table" or #points < 1 or #points > 200 then
        return nil, "invalid route"
    end
    local clean = {}
    for _, p in ipairs(points) do
        if type(p) ~= "table" then return nil, "invalid point" end
        local x, y = H.num(p.x, 0, 1), H.num(p.y, 0, 1)
        if not (x and y) then return nil, "invalid coordinates" end
        clean[#clean + 1] = { x = x, y = y }
    end
    local s = H.store("routes")
    if not s or (not s[name] and H.count(s) >= 64) then return nil, "route limit or storage unavailable" end
    s[name] = { map = map, points = clean }
    return true
end
function W.import(text)
    text = H.str(text, 8192)
    if not text then return nil, "invalid route text" end
    local name, map, body = text:match("^FG14;([%w_%-]+);(%d+);(.+)$")
    if not name then return nil, "expected FG14;name;map;x,y;x,y" end
    local points = {}
    for part in (body .. ";"):gmatch("(.-);") do
        local x, y = part:match("^(%d+%.?%d*),(%d+%.?%d*)$")
        if not x then return nil, "invalid point text" end
        points[#points + 1] = { x = tonumber(x), y = tonumber(y) }
        if #points > 200 then return nil, "route too long" end
    end
    return W.route(name, tonumber(map), points)
end
function W.export(name)
    local s = H.store("routes")
    local route = s and s[name]
    if not route then return nil, "unknown route" end
    local out = { "FG14", name, tostring(route.map) }
    for _, p in ipairs(route.points) do out[#out + 1] = string.format("%.5f,%.5f", p.x, p.y) end
    return table.concat(out, ";")
end
local function dist(a, b) return math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
function W.optimize(name, x, y)
    local s = H.store("routes")
    local r = s and s[name]
    x, y = H.num(x, 0, 1), H.num(y, 0, 1)
    if not (r and x and y) then return nil, "route or start missing" end
    local pool = R.copy(r.points)
    local out, cur, length = {}, { x = x, y = y }, 0
    while #pool > 0 do
        local best, d = 1, dist(cur, pool[1])
        for i = 2, #pool do
            local a = dist(cur, pool[i])
            if a < d then best, d = i, a end
        end
        cur = table.remove(pool, best)
        out[#out + 1] = cur
        length = length + d
    end
    return {
        map = r.map,
        points = out,
        normalizedDistance = length,
        method = "nearest neighbor; not terrain-aware",
    }
end
function W.travel(distance, speed, fee)
    distance, speed, fee = H.num(distance), H.num(speed, 0.001), H.num(fee)
    if not (distance and speed and fee) then return nil, "invalid travel inputs" end
    return { seconds = distance / speed, copper = fee }
end
function W.reputation(current, target, perRun, minutes)
    current, target, perRun, minutes = H.num(current), H.num(target), H.num(perRun, 1), H.num(minutes, 0.01)
    if not (current and target and perRun and minutes) then return nil, "invalid reputation inputs" end
    local n = math.ceil(math.max(0, target - current) / perRun)
    return { runs = n, minutes = n * minutes }
end
