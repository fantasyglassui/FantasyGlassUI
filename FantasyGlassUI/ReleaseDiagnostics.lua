-- (14.0) Longer diagnostics you start (/fgui perf session start), the saved data and add-on conflicts
-- (/fgui support storage, conflicts). Never forces a memory collection or loads another add-on.
local _, ns = ...
local R, H, A = ns.nextRuntime, ns.roadmap, ns.api
local D = { version = 1 }
ns.releaseDiagnostics = D
local folders = {
    "FantasyGlassUI",
    "FantasyGlassUI_Options",
    "FantasyGlassUI_Locales",
    "FantasyGlassUI_Planner",
    "FantasyGlassUI_Gold",
    "FantasyGlassUI_Analytics",
    "FantasyGlassUI_Workbench",
    "FantasyGlassUI_Extras",                -- (17.0: the extras that come switched off, load on demand)
}
local run, latest, cancel
local function say(s)
    if ns.PrintRaw then ns:PrintRaw(s) end
end
local function bounded(n, lo, hi) return H.num(n, lo, hi) end
function D.addons()
    local api = C_AddOns
    if type(api) ~= "table" then return nil, "addon API unavailable" end
    local n = bounded(R.ask(api.GetNumAddOns), 0, 5000)
    if not n then return nil, "addon count unavailable" end
    local out = {}
    local unknown = 0
    for i = 1, n do
        local name = R.string(R.ask(api.GetAddOnInfo, i))
        local loaded = R.boolean(R.ask(api.IsAddOnLoaded, i))
        if name and loaded == true then
            out[#out + 1] = name
        elseif not name or loaded == nil then
            unknown = unknown + 1
        end
    end
    table.sort(out)
    return { loaded = out, unknown = unknown, knownConflicts = H.conflicts() }
end
function D.memory()
    if R.inCombat() then return nil, "memory sampling skipped in combat" end
    if type(UpdateAddOnMemoryUsage) ~= "function" or type(GetAddOnMemoryUsage) ~= "function" then
        return nil, "memory API unavailable"
    end
    if not pcall(UpdateAddOnMemoryUsage) then return nil, "memory update failed" end
    local out = {}
    local sum, n = 0, 0
    for _, name in ipairs(folders) do
        local loaded = R.boolean(R.ask(C_AddOns and C_AddOns.IsAddOnLoaded, name))
        if loaded == true then
            local k = bounded(R.ask(GetAddOnMemoryUsage, name), 0, 1e9)
            if k then
                out[name] = k
                sum = sum + k
                n = n + 1
            end
        end
    end
    if n == 0 then return nil, "no readable memory samples" end
    out.totalMeasuredKB = sum
    out.measuredFolders = n
    return out
end
-- CPU profiling is opt-in via the client's existing profiling setting. Never change it.
function D.cpu()
    if R.inCombat() then return nil, "CPU sampling skipped in combat" end
    local profile = R.ask(GetCVar, "scriptProfile")
    if R.string(profile) ~= "1" and R.boolean(profile) ~= true then return nil, "script profiling disabled or unavailable" end
    if type(UpdateAddOnCPUUsage) ~= "function" or type(GetAddOnCPUUsage) ~= "function" then return nil, "CPU API unavailable" end
    if not pcall(UpdateAddOnCPUUsage) then return nil, "CPU update failed" end
    local out, sum, n = {}, 0, 0
    for _, name in ipairs(folders) do
        if R.boolean(R.ask(C_AddOns and C_AddOns.IsAddOnLoaded, name)) == true then
            local ms = bounded(R.ask(GetAddOnCPUUsage, name), 0, 1e12)
            if ms then out[name] = ms; sum = sum + ms; n = n + 1 end
        end
    end
    if n == 0 then return nil, "no readable CPU samples" end
    out.totalMeasuredMS, out.measuredFolders = sum, n
    return out
end

-- Report loaded folder identity without forcing optional folders to load.
function D.builds()
    local out = {}
    for _, name in ipairs(folders) do
        local enabled = R.boolean(R.ask(C_AddOns and C_AddOns.IsAddOnLoaded, name))
        local build = R.string(R.ask(C_AddOns and C_AddOns.GetAddOnMetadata, name, "X-FGUI-Build"))
        out[name] = { loaded = enabled, build = build,
            status = build and (build == ns.reforgedBuild and "matching" or "mismatch") or "unverified" }
    end
    return out
end
-- Inspect only the new extension roots; no recursive copy of a large saved database.
function D.storage()
    local root = ns.root
    local out = {}
    if type(root) ~= "table" then return { root = "unavailable" } end
    local function schema(s, key)
        if s == nil then return "absent" end
        if type(s) ~= "table" or not R.readable(s) then return "invalid" end
        local v = R.field(s, key)
        if v == 1 then
            return "current"
        elseif v == nil then
            return "unversioned"
        end
        return "unsupported"
    end
    local fish, road = root.nextFishing, root.roadmap14
    out.fishing = schema(fish, "version")
    out.roadmap = schema(road, "version")
    if out.fishing == "current" then
        for _, k in ipairs({ "maps", "sessions" }) do
            if fish[k] ~= nil and type(fish[k]) ~= "table" then out.fishing = "invalid " .. k end
        end
    end
    if out.roadmap == "current" then out.fantasy = schema(road.fantasy15, "schema") end
    out.integration = schema(root.integration, "schema")
    out.toolPreferences = schema(root.toolPreferences, "version")
    out.commandPreferences = schema(root.commandPreferences, "schema")
    out.profiles = type(root.profiles) == "table" and "present" or "missing or invalid"
    out.recovery = (root.damagedProfiles ~= nil or root.damagedChars ~= nil or root.damagedDefaultProfile ~= nil) and "damaged profile data retained" or "none"
    return out
end
-- Bounded counts, not serialized bytes. Stop at the cap instead of walking huge histories.
local function counts()
    local out = {}
    if type(ns.root) ~= "table" then return out end
    local function count(name, t)
        if type(t) ~= "table" or not R.readable(t) then return end
        local n = 0
        for _ in pairs(t) do
            n = n + 1
            if n >= 10000 then break end
        end
        out[name] = n
    end
    local d = ns.root.integration
    if type(d) == "table" then
        count("characterHistoryKeys", d.characters)
        count("guideRevisionKeys", d.guideVersions)
    end
    local f = ns.root.nextFishing
    local r = ns.root.roadmap14
    if type(f) == "table" then
        count("fishingMaps", f.maps)
        count("fishingSessions", f.sessions)
    end
    if type(r) == "table" then
        local s = r.fantasy15
        if type(s) == "table" then
            for _, k in ipairs({ "atlas", "inventory", "ledger", "rules", "logs", "backups" }) do count(k, s[k]) end
        end
    end
    return out
end
local function metric(t, key, v)
    if v == nil then return end
    local x = t[key]
    if not x then
        x = { count = 0, sum = 0, first = v, min = v, max = v }
        t[key] = x
    end
    x.count = x.count + 1
    x.sum = x.sum + v
    x.last = v
    x.min = math.min(x.min, v)
    x.max = math.max(x.max, v)
end
local function sample(now)
    if not run then return end
    local m = run.metrics
    run.samples = run.samples + 1
    metric(m, "fps", bounded(R.ask(GetFramerate), 0, 10000))
    local mem = D.memory()
    if mem then
        for k, v in pairs(mem) do
            if k ~= "measuredFolders" then metric(m, "memory:" .. k, v) end
        end
        metric(m, "measuredFolders", mem.measuredFolders)
    else
        run.memorySkipped = run.memorySkipped + 1
    end
    local cpu, reason = D.cpu()
    if cpu then
        for k, v in pairs(cpu) do
            if k ~= "measuredFolders" then
                metric(m, "CPU cumulative ms:" .. k, v)
            end
        end
        metric(m, "CPU measuredFolders", cpu.measuredFolders)
    else
        run.cpuSkipped = run.cpuSkipped + 1
        run.cpuReason = reason
    end
    local lc = R.lifecycle()
    for _, k in ipairs({ "jobs", "events", "subscriptions", "callbackRecords", "capacityDenials" }) do
        metric(m, k, lc[k])
    end
    if ns.LegacyTimerCount then metric(m, "legacyTimers", R.number(R.ask(ns.LegacyTimerCount))) end
    if ns.blocked then metric(m, "blocked", R.number(ns.blocked.total)) end
    if now - run.started >= run.duration then D.stop() end
end
function D.start(seconds, interval)
    if run or R.inCombat() then return nil, "start outside combat; stop existing session first" end
    seconds = bounded(seconds, 30, 14400)
    interval = bounded(interval, 5, 60)
    if not seconds or not interval then return nil, "seconds 30-14400; interval 5-60" end
    local version, build, _, interface = R.ask(GetBuildInfo)
    local x = {
        started = R.now(),
        addonVersion = R.string(ns.version),
        addonBuild = R.string(ns.reforgedBuild),
        addonBuilds = D.builds(),
        cpuSkipped = 0,
        duration = seconds,
        interval = interval,
        samples = 0,
        memorySkipped = 0,
        metrics = {},
        baseline = R.lifecycle(),
        build = R.string(build),
        clientVersion = R.string(version),
        interface = R.number(interface),
        locale = R.string(R.ask(GetLocale)),
        addons = D.addons(),
        storageStart = counts(),
    }
    local ok, handle = pcall(R.every, "release:sample", interval, sample, false)
    if not ok or not handle then return nil, "scheduler unavailable" end
    run = x
    cancel = handle
    if H.visualProfileStart then H.visualProfileStart() end
    sample(R.now())
    return true
end
function D.stop()
    if not run then return nil, "no active test" end
    local x = run
    run = nil
    x.visual = H.visualProfileStop and H.visualProfileStop() or nil
    if cancel then
        cancel()
        cancel = nil
    end
    x.buildsEnd = D.builds()
    x.elapsed = math.max(0, R.now() - x.started)
    x.storageEnd = counts()
    local final = R.lifecycle()
    x.callbackCalls = final.calls - x.baseline.calls
    x.callbackMS = final.ms - x.baseline.ms
    x.callbackErrors = final.errors - x.baseline.errors
    for _, v in pairs(x.metrics) do
        v.mean = v.sum / v.count
        v.change = v.last - v.first
        v.sum = nil
    end
    latest = x
    return R.copy(latest)
end
function D.result() return R.copy(latest) end
function D.reportLines()
    local x = D.result()
    if not x then return nil end
    local lines = {}
    local function say(s) lines[#lines + 1] = s end
    say("Fantasy Glass UI " .. (x.addonVersion or "?") .. " / " .. (x.addonBuild or "?") .. "; sampling interval " .. x.interval .. "s")
    say("CPU samples skipped: " .. x.cpuSkipped .. (x.cpuReason and ("; " .. x.cpuReason) or ""))
    for _, folder in ipairs(folders) do
        local b = x.addonBuilds[folder]
        local e = x.buildsEnd[folder]
        say(folder .. ": " .. (b.build or "unknown build") .. " [" .. b.status .. "]; loaded " .. tostring(b.loaded) .. " -> " .. tostring(e.loaded))
    end
    say("CPU metrics are cumulative client counters, not per-frame CPU; compare deltas only when load sets and profiling state match.")
    say(("Release sample: %.1fs, %d samples, %d memory samples skipped; build %s"):format(x.elapsed, x.samples, x.memorySkipped, x.build or "?"))
    say(("Shared-runtime callbacks: %d; %.2f ms; %d errors (not total addon CPU)"):format(x.callbackCalls, x.callbackMS, x.callbackErrors))
    local keys = {}
    for k in pairs(x.metrics) do keys[#keys + 1] = k end
    table.sort(keys)
    for _, k in ipairs(keys) do
        local v = x.metrics[k]
        say(("%s n=%d first=%.2f last=%.2f min=%.2f max=%.2f mean=%.2f delta=%.2f"):format(k, v.count, v.first, v.last, v.min, v.max, v.mean, v.change))
    end
    local storageKeys = {}
    for k in pairs(x.storageEnd) do storageKeys[#storageKeys + 1] = k end
    table.sort(storageKeys)
    for _, k in ipairs(storageKeys) do
        local v = x.storageEnd[k]
        if x.storageStart[k] ~= nil then
            say(("Saved entries %s: %d -> %d (count capped at 10000)"):format(k, x.storageStart[k], v))
        end
    end
    local visualKeys = {}
    for key in pairs(x.visual or {}) do visualKeys[#visualKeys + 1] = key end
    table.sort(visualKeys)
    for _, key in ipairs(visualKeys) do
        local v = x.visual[key]
        say(("Visual %s: %d calls, %.2f ms total, %.3f ms max (inclusive Lua time)"):format(key, v.calls, v.ms, v.maxMS))
    end
    say("Memory growth is not proof of a leak. Compare matching load states and repeated cycles.")
    return lines
end
function D.report()
    local lines = D.reportLines()
    if not lines then say(run and "Release benchmark running." or "No completed release benchmark."); return end
    for _, line in ipairs(lines) do say(line) end
end
function D.export()
    if R.inCombat() or not ns.ShowCopyBox then return false end
    local lines = D.reportLines()
    if not lines then return false end
    ns:ShowCopyBox(table.concat(lines, "\n"), ns:Tr("Performance test"))
    return true
end
A.RegisterCommand("fgrelease", function(arg)
    local cmd, rest = (arg or ""):match("^%s*(%S*)%s*(.-)%s*$")
    if cmd == "start" then
        local a, b = rest:match("^(%d+)%s+(%d+)$")
        local ok, e = D.start(tonumber(a), tonumber(b))
        say(ok and "Release benchmark started." or e)
    elseif cmd == "stop" then
        local x, e = D.stop()
        if x then
            D.report()
        else
            say(e)
        end
    elseif cmd == "report" then
        D.report()
    elseif cmd == "export" then
        if not D.export() then say("Unavailable") end
    elseif cmd == "storage" then
        for k, v in pairs(D.storage()) do say(k .. ": " .. v) end
    elseif cmd == "conflicts" then
        local a, e = D.addons()
        if not a then
            say(e)
            return
        end
        say("Loaded addons: " .. table.concat(a.loaded, ", "))
        say("Unreadable addon records: " .. a.unknown)
        for _, r in ipairs(a.knownConflicts) do say(r.feature .. " : " .. r.addon) end
        say("Known overlap only; absence of a warning is not compatibility certification.")
    else
        say("/fgui perf session start <seconds> <interval> | stop | report; /fgui support storage | conflicts")
    end
end, "Local release diagnostics and long-session benchmark")
A.ReleaseDiagnostics = {
    version = 1,
    GetResult = D.result,
    GetReportLines = D.reportLines,
    GetStorageStatus = D.storage,
    GetLifecycle = R.lifecycle,
    GetLoadedAddons = D.addons,
}
