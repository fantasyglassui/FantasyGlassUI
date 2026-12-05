-- (14.0) What other add-ons may call, added to the API (version 1 clients keep working): read-only values
-- and registrations that can be taken back. Nothing here takes a protected action.
local _, ns = ...
local API = assert(ns.api, "load after API.lua")
local R, G, E = ns.nextRuntime, ns.nextGathering, ns.nextEconomy
local X = { version = 1 }
API.Extensions = X
local plugins = {}
local MAX = 64
local function valid(s) return R.string(s) ~= nil and #s <= 64 and s:match("^[%w_%-]+$") end
function X.RegisterPlugin(id, version, options)
    if not valid(id) or not R.string(version) or #version > 64 then return nil, "invalid plugin" end
    if not R.readable(options) then return nil, "invalid options" end
    if options ~= nil then
        if type(options) ~= "table" or getmetatable(options) then
            return nil, "invalid options"
        end
        local min, max = R.number(R.field(options, "minAPI")), R.number(R.field(options, "maxAPI"))
        if not min or not max or min ~= math.floor(min) or max ~= math.floor(max) or min > 1 or max < 1 then
            return nil, "incompatible extension version"
        end
    end
    local dependencies = {}
    if options then
        local requires = R.field(options, "requires")
        if not R.readable(rawget(options, "requires")) then return nil, "invalid dependencies" end
        if requires ~= nil then
            if type(requires) ~= "table" or getmetatable(requires) then return nil, "invalid dependencies" end
            local n, seen = 0, {}
            for k, dep in pairs(requires) do
                if not R.number(k) or k < 1 or k > 16 or k ~= math.floor(k) or not valid(dep) or dep == id or seen[dep] then return nil, "invalid dependencies" end
                if not plugins[dep] or not plugins[dep].active then return nil, "dependency unavailable: " .. dep end
                seen[dep], n = true, n + 1
            end
            for i = 1, n do
                if not valid(rawget(requires, i)) then return nil, "sparse dependencies" end
                dependencies[i] = requires[i]
            end
        end
    end
    if plugins[id] then return nil, "already registered" end
    local n = 0
    for _ in pairs(plugins) do n = n + 1 end
    if n >= MAX then return nil, "plugin limit" end
    local p = {
        id = id,
        version = version,
        active = true,
        dependencies = dependencies,
        handles = {},
        pending = 0,
        keys = {},
        credits = 64,
        refill = R.now(),
    }
    plugins[id] = p
    local h = {}
    local function reserve(key)
        if not p.active or not valid(key) or p.keys[key] or #p.handles + p.pending >= 32 then return nil end
        local now = R.now()
        p.credits = math.min(64, p.credits + math.max(0, now - p.refill) * 8)
        p.refill = now
        if p.credits < 1 then return nil end
        p.credits = p.credits - 1
        p.keys[key] = true
        p.pending = p.pending + 1
        return "plugin:" .. id .. ":" .. key
    end
    local function own(key, cancel)
        p.pending = p.pending - 1
        if not R.readable(cancel) or type(cancel) ~= "function" then
            p.keys[key] = nil
            return nil, "registration failed"
        end
        local entry = { cancel = cancel, key = key }
        p.handles[#p.handles + 1] = entry
        return function()
            if p.disposing or entry.canceling or not entry.cancel then return false end
            local f = entry.cancel
            entry.canceling = true
            local ok, removed = pcall(f)
            entry.canceling = nil
            if not ok or not R.readable(removed) or removed == false then return false end
            entry.cancel = nil
            p.keys[key] = nil
            for i, v in ipairs(p.handles) do
                if v == entry then
                    table.remove(p.handles, i)
                    break
                end
            end
            return true
        end
    end
    function h.Subscribe(key, event, fn)
        if not R.readable(fn) or type(fn) ~= "function" then return nil, "invalid callback" end
        local full = reserve(key)
        if not full then return nil, "invalid or duplicate key" end
        local ok, cancel = pcall(R.subscribe, full, event, function(ev, ...) if p.active then return fn(ev, R.pluginArgs(...)) end end)
        if not ok then cancel = nil end
        return own(key, cancel)
    end
    function h.Every(key, seconds, fn, opts)
        if not R.readable(fn) or type(fn) ~= "function" or not R.number(seconds) or seconds < 0.05 or seconds > 86400 then
            return nil, "invalid callback or interval"
        end
        local full = reserve(key)
        if not full then return nil, "invalid key or quota" end
        local ok, cancel = pcall(R.every, full, seconds, function(...) if p.active then return fn(...) end end, R.boolean(R.field(opts, "allowCombat")) ~= true)
        if not ok then cancel = nil end
        return own(key, cancel)
    end
    -- Namespaced slash commands share the plugin's existing handle and rate budgets.
    function h.RegisterCommand(name, fn, help)
        if not ns.commandRegistry or R.inCombat() or not R.readable(fn) or type(fn) ~= "function" or not valid(name) then
            return nil, "command unavailable"
        end
        local k = "cmd-" .. name
        local full = reserve(k)
        if not full then return nil, "invalid key or quota" end
        local ok, cancel, why = pcall(ns.commandRegistry.registerPlugin, id, name, function(...) if p.active then return fn(...) end; return false end, help)
        if not ok or not R.readable(cancel) or type(cancel) ~= "function" then
            p.pending = p.pending - 1
            p.keys[k] = nil
            return nil, R.string(why) or "registration failed"
        end
        return own(k, cancel)
    end
    function h.Reset(key)
        if p.active and valid(key) and p.keys[key] then return R.reset("plugin:" .. id .. ":" .. key) end
    end
    function h.Dispose()
        if plugins[id] ~= p or p.disposing or p.pending > 0 then return false end
        for _, entry in ipairs(p.handles) do if entry.canceling then return false end end
        for _, other in pairs(plugins) do
            if other ~= p then
                for _, dep in ipairs(other.dependencies) do
                    if dep == id then return false, "required by " .. other.id end
                end
            end
        end
        p.active, p.disposing = false, true
        local failed = {}
        for i = #p.handles, 1, -1 do
            local entry = p.handles[i]
            if entry.cancel then
                local ok, removed = pcall(entry.cancel)
                if ok and R.readable(removed) and removed ~= false then
                    entry.cancel = nil
                    p.keys[entry.key] = nil
                else
                    failed[#failed + 1] = entry
                end
            end
        end
        -- Keep original registration order for a subsequent reverse-order retry.
        for i = 1, math.floor(#failed / 2) do
            local j = #failed - i + 1
            failed[i], failed[j] = failed[j], failed[i]
        end
        p.handles, p.disposing = failed, nil
        if #failed > 0 then return false end
        p.keys = {}
        plugins[id] = nil
        return true
    end
    if ns.TrackStartupResource then ns:TrackStartupResource(function() if plugins[id] ~= p then return true end; return h.Dispose() end) end
    return h
end
function X.Contract()
    return { version = X.version, minAPI = 1, maxAPI = 1, disposal = "reverse-retryable",
        dependencyPolicy = "active-before-registration", legacyAPI = "supported", deprecated = {} }
end
function X.DescribePlugin(id)
    if not valid(id) or not plugins[id] then return nil end
    local p = plugins[id]
    return { id = p.id, version = p.version, active = p.active, handles = #p.handles, requires = R.copy(p.dependencies) }
end
function X.ListPlugins()
    local a = {}
    for id, p in pairs(plugins) do a[#a + 1] = { id = id, version = p.version } end
    table.sort(a, function(a, b) return a.id < b.id end)
    return a
end
X.Capabilities = R.capabilities
X.Diagnostics = R.stats
X.GetFishingSession = G.session
X.GetFishingHistory = G.history
X.GetFishingMaps = G.fishingMaps
X.GetGatherMap = G.gatherMap
X.GetPriceAnalysis = E.price
X.EstimateSale = E.scenario
X.EstimateCraft = E.craft
X.ValueItems = E.value
X.GetGatherRanking = E.gatherRanking
