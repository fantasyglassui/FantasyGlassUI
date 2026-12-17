-- (14.0) Developer tools: the modules behind /fgui dev, /fgui market, /fgui world and the rest, each off
-- until started, started and stopped as one, with saved data of its own. Load after NextTools.lua.
local _, ns = ...
local R = assert(ns.nextRuntime, "Apply the first developer package before this one")
local A = assert(ns.api)
local H = { version = 1 }
ns.roadmap = H
function H.num(v, min, max)
    v = R.number(v)
    if v and v >= (min or 0) and v <= (max or 1e12) then return v end
end
function H.id(v)
    v = H.num(v, 1, 2147483647)
    if v and v == math.floor(v) then return v end
end
function H.str(v, cap)
    v = R.string(v)
    if v and #v > 0 and #v <= (cap or 100) and not v:find("[%c|]") then return v end
end
function H.key(v)
    v = H.str(v, 64)
    if v and v:match("^[%w_%-]+$") then return v end
end
function H.epoch() return H.num(R.ask(time), 1) or nil end
function H.count(t)
    local n = 0
    for _ in pairs(t or {}) do n = n + 1 end
    return n
end
function H.push(t, v, cap)
    t[#t + 1] = v
    while #t > cap do table.remove(t, 1) end
end
function H.store(name)
    if ns.integrationData then
        local s, e = ns.integrationData.section(ns.root, "roadmap14", "version", 1, true)
        if not s then return nil, e end
        return ns.integrationData.section(s, name, nil, nil, true)
    end
    if type(ns.root) ~= "table" then return nil, "saved data not ready" end
    local s = ns.root.roadmap14
    if s == nil then
        s = { version = 1 }
        ns.root.roadmap14 = s
    end
    if not R.readable(s) or type(s) ~= "table" or s.version ~= 1 then return nil, "unsupported storage schema" end
    if s[name] == nil then s[name] = {} end
    if type(s[name]) ~= "table" then return nil, "invalid storage section" end
    return s[name]
end
function H.median(a) return ns.nextEconomy.median(a) end
function H.say(s)
    if ns.PrintRaw then ns:PrintRaw(tostring(s)) end
end
function H.alert(title, text)
    if A.Toast then pcall(A.Toast, title, text) end
end
local mods, jobs, providers = {}, {}, {}
local recovery = false
local recoveryState = {}
local mode = "normal"
local interval = { normal = 1, light = 3, adaptive = 1 }
local factor = 1
-- Only decorative work uses this multiplier; combat data and core updates keep their cadence.
function ns.VisualUpdateFactor() return math.max(1, math.min(3, factor)) end
-- Only active during an explicitly started release benchmark. Fixed call-site names,
-- no player data, no per-call history, no permanent profiling overhead.
local visualStats
function H.visualProfileStart()
    visualStats = {}
    ns.VisualProfileBegin = function() return R.number(R.ask(debugprofilestop)) end
    ns.VisualProfileEnd = function(key, started)
        if not started then return end
        local now = R.number(R.ask(debugprofilestop))
        if not now or now < started then return end
        local v = visualStats[key] or { calls = 0, ms = 0, maxMS = 0 }
        visualStats[key] = v
        local elapsed = now - started
        v.calls, v.ms, v.maxMS = v.calls + 1, v.ms + elapsed, math.max(v.maxMS, elapsed)
    end
end
function H.visualProfileStop()
    ns.VisualProfileBegin, ns.VisualProfileEnd = nil, nil
    local result = visualStats
    visualStats = nil
    return result or {}
end
function H.recovery(enabled)
    if enabled ~= nil then recovery = enabled == true end
    return recovery
end
function H.conflicts()
    local out = {}
    if type(ns.ConflictFor) ~= "function" then return out end
    for k, on in pairs(ns.db or {}) do
        if on == true and type(k) == "string" then
            local other = R.string(R.ask(ns.ConflictFor, ns, k))
            if other then out[#out + 1] = { feature = k, addon = other } end
        end
    end
    table.sort(out, function(a, b) return a.feature < b.feature end)
    return out
end
function H.memory()
    if R.inCombat() then return nil, "outside combat only" end
    local update = UpdateAddOnMemoryUsage
    local get = GetAddOnMemoryUsage
    if type(update) ~= "function" or type(get) ~= "function" then return nil, "memory API unavailable" end
    if not pcall(update) then return nil, "memory update unavailable" end
    local kb = H.num(R.ask(get, "FantasyGlassUI"))
    if not kb then return nil, "memory unavailable" end
    return { addonKB = kb, label = "addon total; Lua cannot reliably attribute shared allocations to modules" }
end
function H.performance(m)
    if m then
        if not interval[m] then return nil, "unknown mode" end
        mode = m
        factor = interval[m]
        local s = H.store("settings")
        if s then s.mode = m end
    end
    return {
        mode = mode,
        factor = factor,
        fps = H.num(R.ask(GetFramerate), 0, 1000),
        callbacks = R.stats(),
        modules = H.modules(),
    }
end
-- Preflight the entire graph before starting anything. Roll back only modules started
-- by this transaction; existing active features are never stopped by a failed start.
local startingTransaction = false
local function cleanup(m)
    local failed = {}
    for i = #m.clean, 1, -1 do
        local fn = m.clean[i]
        local ok, result = pcall(fn)
        if not ok or not R.readable(result) or R.boolean(result) == false then
            table.insert(failed, 1, fn) -- preserve original registration order for retry
        end
    end
    m.clean = failed
    return #failed == 0
end
function H.register(id, def)
    if not H.key(id) or mods[id] or H.count(mods) >= 64 or not R.readable(def) or type(def) ~= "table" or getmetatable(def) or type(def.start) ~= "function" then
        return nil, "invalid module"
    end
    local deps, seen = {}, {}
    if not R.readable(def.requires) or (def.requires ~= nil and (type(def.requires) ~= "table" or getmetatable(def.requires))) then
        return nil, "invalid dependency list"
    end
    local size = 0
    for k in pairs(def.requires or {}) do
        if not R.number(k) or k < 1 or k > 16 or k ~= math.floor(k) then return nil, "invalid dependency list" end
        size = size + 1
    end
    for _, v in ipairs(def.requires or {}) do
        if not H.key(v) or seen[v] or #deps >= 16 then return nil, "invalid dependency" end
        seen[v] = true
        deps[#deps + 1] = v
    end
    if size ~= #deps then return nil, "sparse dependency list" end
    mods[id] = { start = def.start, deps = deps, state = "off", clean = {}, starts = 0, startMS = 0 }
    return true
end
function H.preflight(id)
    local trail, visited, order = {}, {}, {}
    local function visit(k)
        if not H.key(k) then return nil, "invalid dependency" end
        local m = mods[k]
        if not m then return nil, "unknown dependency " .. k end
        if trail[k] then return nil, "dependency cycle" end
        if visited[k] then return true end
        if m.state == "starting" or m.state == "cleanup-failed" then return nil, "module unavailable: " .. k end
        trail[k] = true
        for _, d in ipairs(m.deps) do
            local ok, e = visit(d)
            if not ok then return nil, e end
        end
        trail[k] = nil
        visited[k] = true
        order[#order + 1] = k
        return true
    end
    local ok, e = visit(id)
    if not ok then return nil, e end
    return order
end
-- Failed cleanup can leave live resources using a provider. Retain the provider
-- until every such consumer has been successfully cleaned up.
local function requiredBy(id)
    for k,v in pairs(mods) do
        if v.state == "on" or v.state == "cleanup-failed" or v.state == "starting" then
            for _,d in ipairs(v.deps) do if d == id then return k end end
        end
    end
end
function H.enable(id)
    if startingTransaction or R.inCombat() then return nil, "outside combat only or transaction active" end
    local order, e = H.preflight(id)
    if not order then return nil, e end
    startingTransaction = true
    local started = {}
    for _, key in ipairs(order) do
        local m = mods[key]
        if m.state ~= "on" then
            local function own(fn)
                if type(fn) ~= "function" then error("invalid cleanup") end
                if #m.clean >= 128 then
                    pcall(fn)
                    error("module cleanup capacity")
                end
                m.clean[#m.clean + 1] = fn
                return fn
            end
            m.state = "starting"
            local before = R.number(R.ask(debugprofilestop))
            local ok, result = pcall(m.start, own)
            local after = R.number(R.ask(debugprofilestop))
            m.starts = m.starts + 1
            if before and after then m.startMS = m.startMS + math.max(0, after - before) end
            if not ok or not R.readable(result) or R.boolean(result) == false then
                m.error = R.string(result) or "module start failed"
                m.state = cleanup(m) and "failed" or "cleanup-failed"
                for i = #started, 1, -1 do
                    local k = started[i]
                    local v = mods[k]
                    if not requiredBy(k) then v.state = cleanup(v) and "off" or "cleanup-failed" end
                end
                startingTransaction = false
                return nil, m.error
            end
            m.state = "on"
            m.error = nil
            started[#started + 1] = key
        end
    end
    startingTransaction = false
    return true
end
function H.disable(id)
    local m = H.key(id) and mods[id]
    if not m then return nil, "unknown module" end
    if startingTransaction or R.inCombat() then return nil, "outside combat only or transaction active" end
    local consumer = requiredBy(id)
    if consumer then return nil, "required by " .. consumer end
    startingTransaction = true
    local ok = cleanup(m)
    startingTransaction = false
    m.state = ok and "off" or "cleanup-failed"
    if ok then m.error = nil end
    return ok or nil, not ok and "cleanup failed; retry disable" or nil
end
function H.modules()
    local out = {}
    for k, v in pairs(mods) do
        out[k] = {
            state = v.state,
            error = v.error,
            requires = R.copy(v.deps),
            starts = v.starts,
            startMS = v.startMS,
        }
    end
    return out
end
local jobsDirty = true
function H.job(key, seconds, fn, essential)
    if not H.key(key) or jobs[key] or H.count(jobs) >= 64 or not H.num(seconds, 0.25, 86400) or type(fn) ~= "function" then
        return nil, "invalid job"
    end
    local j = { seconds = seconds, due = R.now() + seconds, fn = fn, essential = essential }
    jobs[key] = j
    jobsDirty = true
    return function()
        if jobs[key] == j then
            jobs[key] = nil
            recoveryState[key] = nil
            jobsDirty = true
            if R.forget then R.forget("roadmap:" .. key) end
            return true
        end
    end
end
local lastAdapt = 0
local nextRecovery = 0
local cursor = 0
local order = {}
function H.tick(now)
    if now - lastAdapt >= 5 then
        lastAdapt = now
        local fps = H.num(R.ask(GetFramerate), 0, 1000)
        if mode == "adaptive" and fps then
            if fps < 30 then
                factor = math.min(8, factor + 1)
            elseif fps > 55 then
                factor = math.max(1, factor - 1)
            end
        end
    end
    if recovery and now >= nextRecovery and not R.inCombat() then
        nextRecovery = now + 10
        local stats = R.stats()
        for key in pairs(jobs) do
            local st = stats["roadmap:" .. key]
            if st and st.disabled then
                local rs = recoveryState[key] or { since = now, attempted = false }
                recoveryState[key] = rs
                if not rs.attempted and now - rs.since >= 60 then
                    rs.attempted = true
                    R.reset("roadmap:" .. key)
                end
            end
        end
    end
    if jobsDirty then
        order = {}
        for k in pairs(jobs) do order[#order + 1] = k end
        table.sort(order)
        jobsDirty = false
    end
    if #order == 0 then return end
    local start = R.number(R.ask(debugprofilestop))
    local cap = math.min(#order, 8)
    for _ = 1, cap do
        if start then
            local t = R.number(R.ask(debugprofilestop))
            if t and t - start > 2 then break end
        end
        cursor = cursor % #order + 1
        local key = order[cursor]
        local j = jobs[key]
        if j and now >= j.due and (j.essential or not R.inCombat()) then
            j.due = now + j.seconds * (j.essential and 1 or factor)
            R.invoke("roadmap:" .. key, j.fn, now)
        end
    end
end
function H.recover(key)
    if not H.key(key) or not jobs[key] or R.inCombat() then return nil, "unknown job or combat" end
    recoveryState[key] = nil
    return R.reset("roadmap:" .. key)
end
function H.provider(key, fn)
    if not H.key(key) or type(fn) ~= "function" or providers[key] or H.count(providers) >= 64 then
        return nil, "invalid provider"
    end
    providers[key] = fn
    return function()
        if providers[key] == fn then
            providers[key] = nil
            if R.forget then R.forget("roadmap:provider:" .. key) end
            return true
        end
    end
end
function H.read(key, ...)
    local fn = providers[key]
    if not fn then return nil, "unknown provider" end
    local ok, v = R.invoke("roadmap:provider:" .. key, fn, ...)
    if ok then return R.copy(v) end
    return nil, v
end
function H.providers()
    local out = {}
    for k in pairs(providers) do out[#out + 1] = k end
    table.sort(out)
    return out
end
local stop
function H.start()
    if stop then return true end
    if R.inCombat() then return nil, "outside combat only" end
    local s = H.store("settings")
    if s and interval[s.mode] then
        mode = s.mode
        factor = interval[mode]
    end
    stop = R.every("roadmap:clock", 0.5, H.tick, false)
    return true
end
function H.stop()
    if stop then
        stop()
        stop = nil
    end
end
-- Backups are scoped to this layer. Never overwrite core profile data.
function H.backup()
    local s = H.store("settings")
    if not s then return nil end
    local b = R.copy(s)
    b.backup = nil
    s.backup = b
    return true
end
function H.restore()
    if R.inCombat() then return nil, "outside combat only" end
    local s = H.store("settings")
    if not s or type(s.backup) ~= "table" then return nil, "no backup" end
    local b = R.copy(s.backup)
    for k in pairs(s) do
        if k ~= "backup" then s[k] = nil end
    end
    for k, v in pairs(b) do s[k] = v end
    if interval[s.mode] then
        mode = s.mode
        factor = interval[mode]
    end
    return true
end
