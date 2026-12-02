-- (14.0) The activity planner (/fgui tools plan) and the search over what the add-on knows (/fgui tools
-- search). Estimates come from your own records.
local _, ns = ...
local H, R = ns.roadmap, ns.nextRuntime
local P = {}
H.planner = P
local types = {
    item = true,
    npc = true,
    quest = true,
    recipe = true,
    location = true,
    vendor = true,
    travel = true,
    resource = true,
    setting = true,
    command = true,
}
function P.learn(kind, id, label, description)
    id = H.key(tostring(id))
    label, description = H.str(label, 100), H.str(description, 500)
    if not (types[kind] and id and label and description) then return nil, "invalid knowledge entry" end
    local s = H.store("knowledge")
    if not s then return nil, "storage unavailable" end
    local key = kind .. ":" .. id
    if not s[key] and H.count(s) >= 2000 then return nil, "knowledge limit" end
    s[key] = { kind = kind, id = id, label = label, description = description, source = "user/plugin supplied" }
    return true
end
function P.search(query)
    query = H.str(query, 100)
    if not query then return {} end
    query = query:lower()
    local out = {}
    local function add(row)
        if (row.label .. " " .. row.kind .. " " .. row.description):lower():find(query, 1, true) then
            out[#out + 1] = row
        end
    end
    local s = H.store("knowledge")
    for _, v in pairs(s or {}) do add(R.copy(v)) end
    if ns.commandRegistry then
        for _, r in ipairs(ns.commandRegistry.search(query)) do
            add({
                kind = "command",
                id = r.path,
                label = "/fgui " .. r.path,
                description = r.label,
                source = "FantasyGlassUI",
            })
        end
    end
    for key in pairs(ns.toolCommands or {}) do
        if type(key) == "string" then
            add({
                kind = "command",
                id = key,
                label = "/fgui " .. key,
                description = "Registered addon command",
                source = "FantasyGlassUI",
            })
        end
    end
    for _, r in ipairs(H.world.list()) do
        add({
            kind = r.kind,
            id = tostring(r.id),
            label = r.label,
            description = "Observed on map " .. r.map,
            source = "local observation",
        })
    end
    table.sort(out, function(a, b)
        if a.label == b.label then return a.kind < b.kind end
        return a.label < b.label
    end)
    while #out > 50 do table.remove(out) end
    return out
end
-- Bounded 0/1 knapsack over user-supplied activity estimates. Each candidate selected at most once.
function P.plan(minutes, activities, goal)
    minutes = H.num(minutes, 1, 720)
    if not minutes or type(activities) ~= "table" or #activities > 80 or (goal ~= "gold" and goal ~= "progress" and goal ~= "balanced") then
        return nil, "invalid planner inputs"
    end
    minutes = math.floor(minutes)
    local rows, seen = {}, {}
    for _, a in ipairs(activities) do
        if type(a) ~= "table" then return nil, "invalid activity" end
        local id, label, t, g, p = H.key(a.id), H.str(a.label), H.num(a.minutes, 1, 720), H.num(a.gold), H.num(a.progress, 0, 100)
        if not (id and label and t and g and p) or seen[id] then return nil, "invalid or duplicate activity" end
        seen[id] = true
        rows[#rows + 1] = { id = id, label = label, minutes = math.ceil(t), gold = g, progress = p }
    end
    local dp = { [0] = { score = 0, chosen = {} } }
    local scale = 1
    for _, a in ipairs(rows) do scale = math.max(scale, a.gold) end
    for i, a in ipairs(rows) do
        local value = goal == "gold" and a.gold or goal == "progress" and a.progress or a.gold / scale * 100 + a.progress
        for t = minutes, a.minutes, -1 do
            local prev = dp[t - a.minutes]
            if prev then
                local score = prev.score + value
                if not dp[t] or score > dp[t].score then
                    local chosen = {}
                    for k, v in ipairs(prev.chosen) do chosen[k] = v end
                    chosen[#chosen + 1] = i
                    dp[t] = { score = score, chosen = chosen }
                end
            end
        end
    end
    local best, time = dp[0], 0
    for t = 1, minutes do
        if dp[t] and dp[t].score > best.score then best, time = dp[t], t end
    end
    local out = {
        minutes = time,
        remaining = minutes - time,
        gold = 0,
        progress = 0,
        activities = {},
        goal = goal,
        label = "estimate based on supplied durations and values; travel must be included",
    }
    for _, i in ipairs(best.chosen) do
        local a = rows[i]
        out.activities[#out.activities + 1] = a
        out.gold = out.gold + a.gold
        out.progress = out.progress + a.progress
    end
    return out
end
function P.recommend(minutes, goal)
    minutes = H.num(minutes, 1, 720)
    if not minutes then return nil, "invalid duration" end
    local candidates = {}
    for _, r in ipairs(ns.nextEconomy.gatherRanking()) do
        if #candidates < 20 and r.observations >= 3 and r.unpricedUnits == 0 and r.seconds >= 60 then
            local t = math.min(30, math.floor(minutes))
            if t >= 1 then
                candidates[#candidates + 1] = {
                    id = "gather" .. r.map,
                    label = "Gather on map " .. r.map,
                    minutes = t,
                    gold = r.copperPerHour * t / 60,
                    progress = 0,
                }
            end
        end
    end
    return P.plan(minutes, candidates, goal or "gold")
end
