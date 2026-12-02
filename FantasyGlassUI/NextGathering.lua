-- (14.0) Fishing statistics, kept only while you ask (/fgui fishing start): the loot windows you see, never
-- a cast or a click. The gathering records the add-on already keeps are read, never copied.
local _, ns = ...
local R = ns.nextRuntime
local G = {}
ns.nextGathering = G
local live, enabled, off = nil, false, {}
local function root()
    if type(ns.root) ~= "table" then return nil end
    local s = ns.root.nextFishing
    if ns.integrationData then
        s = ns.integrationData.section(ns.root, "nextFishing", "version", 1, true)
        if not s then return nil end
    elseif s == nil then
        s = { version = 1, maps = {}, sessions = {} }
        ns.root.nextFishing = s
    end
    if not R.readable(s) or type(s) ~= "table" or s.version ~= 1 then return nil end
    if s.maps == nil then s.maps = {} end
    if s.sessions == nil then s.sessions = {} end
    if type(s.maps) ~= "table" or type(s.sessions) ~= "table" then return nil end
    return s
end
local function count(t)
    local n = 0
    for _ in pairs(t) do n = n + 1 end
    return n
end
local function inc(t, k, n, cap)
    if not R.number(t[k]) and count(t) >= cap then return end
    t[k] = (R.number(t[k]) or 0) + n
end
local function record()
    if not live or live.window or R.inCombat() then return end
    local fishing = R.ask(IsFishingLoot)
    if R.copy(fishing) ~= true then return end
    local s = root()
    if not s then return end
    live.window = true
    live.windows = live.windows + 1
    local map, x, y = R.position()
    map = map or 0
    local m = s.maps[map]
    if m == nil and count(s.maps) < 256 then
        m = { windows = 0, items = {}, cells = {} }
        s.maps[map] = m
    end
    if type(m) ~= "table" then m = nil end
    if m then
        m.windows = (R.number(m.windows) or 0) + 1
        if m.items == nil then m.items = {} end
        if m.cells == nil then m.cells = {} end
        if x and y and type(m.cells) == "table" then
            inc(m.cells, math.min(19, math.floor(x * 20)) .. ":" .. math.min(19, math.floor(y * 20)), 1, 400)
        end
    end
    local n = R.number(R.ask(GetNumLootItems)) or 0
    for slot = 1, math.min(100, n) do
        local link = R.string(R.ask(GetLootSlotLink, slot))
        local id = link and tonumber(link:match("item:(%d+)"))
        local _, _, q = R.ask(GetLootSlotInfo, slot)
        q = R.number(q)
        if id and q and q > 0 then
            inc(live.items, id, q, 512)
            if m and type(m.items) == "table" then inc(m.items, id, q, 512) end
        end
    end
end
function G.start()
    if live then return false, "session already running" end
    if not R.capabilities().fishingLoot then return false, "IsFishingLoot unavailable" end
    if not root() then return false, "saved data unavailable or newer schema" end
    local ok, why = G.enable()
    if not ok then return false, why end
    live = { started = R.now(), windows = 0, items = {} }
    return true
end
function G.stop()
    if not live then return nil end
    local out = G.session()
    live = nil
    local s = root()
    if s then
        s.sessions[#s.sessions + 1] = out
        while #s.sessions > 60 do table.remove(s.sessions, 1) end
    end
    return out
end
function G.session()
    if not live then return nil end
    local out = R.copy(live)
    out.seconds = math.max(0, R.now() - live.started)
    out.window = nil
    out.windowsPerHour = out.seconds > 0 and out.windows * 3600 / out.seconds or 0
    return out
end
function G.enable()
    if enabled then return true end
    local a, why = R.subscribe("fishing:open", "LOOT_OPENED", record)
    if not a then return false, why end
    local b, err = R.subscribe("fishing:close", "LOOT_CLOSED", function()
        if live then live.window = nil end
    end)
    if not b then
        a()
        return false, err
    end
    local c = R.subscribe("fishing:logout", "PLAYER_LOGOUT", G.stop)
    off = { a, b, c }
    enabled = true
    return true
end
function G.disable()
    G.stop()
    for _, f in ipairs(off) do f() end
    off = {}
    enabled = false
end
function G.history()
    local s = root()
    return s and R.copy(s.sessions) or {}
end
function G.fishingMaps()
    local s = root()
    return s and R.copy(s.maps) or {}
end
function G.gatherMap(map)
    map = R.number(map)
    local r = ns.root
    if not map or type(r) ~= "table" then return nil end
    local g = type(r.goldGather) == "table" and r.goldGather[map]
    local out = type(g) == "table" and R.copy(g) or { items = {} }
    out.nodes = {}
    local nodes = type(r.plannerNodesSeen) == "table" and r.plannerNodesSeen[map]
    if type(nodes) == "table" then
        for i = 1, math.min(#nodes, 300) do
            local n = nodes[i]
            if type(n) == "table" then
                local x, y = R.number(n.x), R.number(n.y)
                if x and y and x >= 0 and y >= 0 and x <= 100 and y <= 100 then
                    local key = math.min(19, math.floor(x / 5)) .. ":" .. math.min(19, math.floor(y / 5))
                    inc(out.nodes, key, 1, 400)
                end
            end
        end
    end
    return out
end
