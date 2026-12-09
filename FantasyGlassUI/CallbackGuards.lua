local _, ns = ...
local pcall, xpcall, type, math = pcall, xpcall, type, math

-- One error disables the wrapped function (prints once) instead of spamming.
-- (13.5) While Keep crash reports is on (Crashes.lua), Safe and Guard call through xpcall instead, so
-- the handler can note where it happened, and every failure is kept, not only the first. The game's
-- xpcall hands the arguments on (ns.CRASH_XPCALL_ARGS), so nothing is made per call; where it would not,
-- a closure is made, on the wrapper's own line, so a call stack shows the two as one place (ns.guardAt,
-- which Blocked.lua steps over). While it is off, the call is the plain pcall it always was.
do
    local ok, v = xpcall(function(a) return a end, function(e) return e end, true)
    ns.CRASH_XPCALL_ARGS = ok and v == true
end
-- (14.5) Each wrapper remembers the feature that was starting when it was made (ns.startingModule): three errors from
-- one feature in a session stop it until /fgui revive (SafetyNet.lua: ns.NoteFeatureError), and every error is counted
-- in its group, so the same error from three places is one line with its count. The chat line says what happened in
-- plain words first, the technical text after it, dimmed (ns.FriendlyError).
local stopped = {}
ns.featureStopped = stopped
local startup
ns.startupStatus = {}
-- Only explicitly registered resources are rolled back. Arbitrary game hooks, frames and
-- secure mutations are not reversible; a failed initializer still requires reload.
function ns:TrackStartupResource(cancel)
    if startup and type(cancel) == "function" then startup[#startup + 1] = cancel end
    return cancel
end
-- A feature key may intentionally have several initializers. Keep their reversible
-- resources until startup finishes so a later sibling failure isolates the whole group.
local startupGroups, startupDeps, startupOrder = {}, {}, {}
local function rollbackGroup(key, resources)
    stopped[key] = true
    ns.loaded[key] = nil
    local failed = 0
    for i = #resources, 1, -1 do
        local success, result = pcall(resources[i])
        if not success or (ns.IsSecret and ns:IsSecret(result)) or result == false then failed = failed + 1 end
    end
    startupGroups[key] = nil
    return failed
end
function ns:FinishFeatureStartup()
    -- A provider may fail in a later sibling initializer, after its dependents ran.
    -- Mark the transitive closure first, then unwind in reverse startup order.
    local invalid, removed = {}, {}
    local changed = true
    while changed do
        changed = false
        for key, deps in pairs(startupDeps) do
            if not invalid[key] and startupGroups[key] then
                for dependency in pairs(deps) do
                    if invalid[dependency] or stopped[dependency] or not self.loaded[dependency] then
                        invalid[key], changed = dependency, true
                        break
                    end
                end
            end
        end
    end
    for i = #startupOrder, 1, -1 do
        local key = startupOrder[i]
        if invalid[key] and startupGroups[key] then
            local failed = rollbackGroup(key, startupGroups[key])
            self.startupStatus[key] = { state = "dependency", dependency = invalid[key], cleanupFailures = failed }
            removed[#removed + 1] = key
        end
    end
    startupGroups, startupDeps, startupOrder = {}, {}, {}
    return removed
end
-- Inspect the actual registered graph without starting a module or changing settings.
-- The startup loop intentionally uses TOC order; a dependency must already have a provider.
function ns:ModuleDependencyAudit()
    local first, groups, edges, issues, optionalEdges = {}, {}, {}, {}, {}
    for i, m in ipairs(self.modules or {}) do
        if type(m) == "table" and type(m.key) == "string" and m.key ~= "" and type(m.fn) == "function" then
            first[m.key] = first[m.key] or i
            groups[m.key] = (groups[m.key] or 0) + 1
        else
            issues[#issues + 1] = "invalid initializer at " .. i
        end
    end
    local function deps(values, key, kind)
        if values == nil then return {} end
        if type(values) ~= "table" or getmetatable(values) then
            issues[#issues + 1] = key .. ": malformed " .. kind
            return {}
        end
        local count = 0
        for k in pairs(values) do
            if type(k) ~= "number" or k < 1 or k > #values or k ~= math.floor(k) then
                issues[#issues + 1] = key .. ": malformed " .. kind
                return {}
            end
            count = count + 1
        end
        if count ~= #values then issues[#issues + 1] = key .. ": sparse " .. kind; return {} end
        return values
    end
    for i, m in ipairs(self.modules or {}) do
        if type(m) == "table" and type(m.key) == "string" then
            local seen = {}
            for _, dep in ipairs(deps(m.requires, m.key, "dependencies")) do
                if type(dep) ~= "string" or dep == "" or dep == m.key or seen[dep] then
                    issues[#issues + 1] = m.key .. ": invalid dependency"
                else
                    seen[dep] = true
                    edges[#edges + 1] = { consumer = m.key, provider = dep, initializer = i }
                    if not first[dep] then issues[#issues + 1] = m.key .. ": missing " .. dep
                    elseif first[dep] >= i then issues[#issues + 1] = m.key .. ": provider not initialized before consumer: " .. dep end
                end
            end
            for _, dep in ipairs(deps(m.optional, m.key, "optional dependencies")) do
                if type(dep) ~= "string" or dep == "" or dep == m.key or seen[dep] then
                    issues[#issues + 1] = m.key .. ": invalid optional dependency"
                else
                    seen[dep] = true
                    optionalEdges[#optionalEdges + 1] = { consumer = m.key, provider = dep, initializer = i }
                    if not first[dep] then issues[#issues + 1] = m.key .. ": unknown optional provider " .. dep end
                end
            end
        end
    end
    -- Detect cycles between groups even when a provider has multiple initializers.
    local graph, visiting, done = {}, {}, {}
    for _, edge in ipairs(edges) do
        local g = graph[edge.consumer] or {}; graph[edge.consumer] = g; g[edge.provider] = true
    end
    local function visit(key)
        if visiting[key] then issues[#issues + 1] = "dependency cycle: " .. key; return end
        if done[key] then return end
        visiting[key] = true
        for dep in pairs(graph[key] or {}) do visit(dep) end
        visiting[key], done[key] = nil, true
    end
    for key in pairs(groups) do visit(key) end
    table.sort(issues)
    return { groups = groups, edges = edges, optional = optionalEdges, issues = issues }
end
function ns:StartFeature(m)
    if startup then return false, "nested startup" end
    local key = m.key
    local previousStatus = self.startupStatus[key]
    if previousStatus and previousStatus.state ~= "loaded" then return false, "feature startup already failed" end
    local resources = startupGroups[key] or {}
    for _, dependency in ipairs(m.requires or {}) do
        if not self.loaded[dependency] or stopped[dependency] then
            local failed = rollbackGroup(key, resources)
            self.startupStatus[key] = { state = "dependency", dependency = dependency, cleanupFailures = failed }
            return false, "dependency unavailable: " .. dependency
        end
    end
    local previous = self.startingModule
    self.startingModule, startup = key, resources
    local ok, err = pcall(m.fn)
    startup, self.startingModule = nil, previous
    if ok then
        if not startupGroups[key] then startupOrder[#startupOrder + 1] = key end
        startupGroups[key] = resources
        local deps = startupDeps[key] or {}
        for _, dependency in ipairs(m.requires or {}) do deps[dependency] = true end
        startupDeps[key] = deps
        self.startupStatus[key] = { state = "loaded" }
        return true
    end
    local failed = rollbackGroup(key, resources)
    self.startupStatus[key] = { state = "failed", cleanupFailures = failed }
    return false, err
end
-- (15.0) A required feature that is switched off, left off after a game update, or left to another add-on: the
-- dependent one is not started and says nothing (a choice, not a failure). Returns that feature's key, or nil.
function ns.FeatureNeedOff(m, db, healthOff, conflict)
    for _, dependency in ipairs(type(m) == "table" and m.requires or {}) do
        if not (db and db[dependency]) or (healthOff and healthOff[dependency]) or (conflict and conflict(dependency)) then return dependency end
    end
end
-- Reversible theme and preview hooks are owned by the initializer that registered them.
local function IgnoreHook() end
function ns:TrackFeatureHook(list, fn)
    assert(type(fn) == "function", "invalid feature hook")
    local index = #list + 1
    local owner = self.startingModule
    local entry = fn
    if owner then entry = function(...) if not stopped[owner] then return fn(...) end end end
    list[index] = entry
    local function cancel()
        if list[index] ~= entry then return false end
        list[index] = IgnoreHook
        return true
    end
    self:TrackStartupResource(function()
        if list[index] == entry then cancel() end
        return true
    end)
    return cancel
end
-- Generation counters reset wrappers lazily, without retaining callback closures.
local generations = {}
function ns.ResetFeatureCallbacks(owner)
    if type(owner) == "string" then generations[owner] = (generations[owner] or 0) + 1 end
end
-- Diagnostic failures must never change whether a feature callback executes.
local function CrashSetting() return ns.CrashOn() == true end
local function CrashEnabled()
    if not ns.CrashOn then return false end
    local ok, value = pcall(CrashSetting)
    return ok and value == true and type(ns.CrashHandler) == "function"
end
local function CrashHandler(err)
    local ok, result = pcall(ns.CrashHandler, err)
    if ok then return result end
    ns.crashStack = nil
    return err
end
-- One protected boundary covers the read, secret check and arithmetic.
local function ReadDiagnosticClock(fn, ...)
    local value = fn(...)
    if type(value) ~= "number" or (ns.IsSecret and ns:IsSecret(value) ~= false) then return nil end
    if value == value and value >= 0 and value < math.huge then return value end
end
function ns.DiagnosticClock(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, value = pcall(ReadDiagnosticClock, fn, ...)
    if ok then return value end
end
local function PerfStart()
    if type(ns.PerfAdd) == "function" and type(debugprofilestop) == "function" then
        local ok, value = pcall(ReadDiagnosticClock, debugprofilestop)
        if ok then return value end
    end
end
local function PerfEnd(label, start)
    if not start then return end
    local ok, finish = pcall(ReadDiagnosticClock, debugprofilestop)
    if ok and finish and finish >= start then pcall(ns.PerfAdd, ns, label, finish - start) end
end
local function Told(label, err, off)
    if ns.FriendlyError then
        local ok, line = pcall(ns.FriendlyError, label, err, off)
        if ok and type(line) == "string" then return line end
    end
    return "|cffff4444" .. label .. (off and " disabled after an error:|r " or ":|r ") .. tostring(err)
end
local function ErrorMessage(err)
    if ns.IsSecret then
        local ok, hidden = pcall(ns.IsSecret, ns, err)
        if not ok or hidden ~= false then return "<hidden>" end
    end
    local ok, text = pcall(tostring, err)
    return ok and text:sub(1, 2048) or "<unreadable error>"
end
ns.DiagnosticErrorText = ErrorMessage
local function Report(label, err, off)
    local suffix = off and " (switched off): " or ": "
    if type(ns.errors) == "table" and #ns.errors < 60 then
        rawset(ns.errors, #ns.errors + 1, label .. suffix .. ErrorMessage(err))
    end
    if ns.PrintRaw then pcall(ns.PrintRaw, ns, Told(label, ErrorMessage(err), off)) end
end
local function Count(owner, label, err, off)
    if ns.NoteFeatureError then pcall(ns.NoteFeatureError, owner, label, err, off) end
end
function ns:Safe(label, fn)
    local failed = false
    local owner = ns.startingModule
    local generation = owner and generations[owner]
    return function(...)
        if owner and generation ~= generations[owner] then generation, failed = generations[owner], false end
        if failed or (owner and stopped[owner]) then return end local on, call = CrashEnabled(), nil; if on and not ns.CRASH_XPCALL_ARGS then local args, n = { ... }, select("#", ...); call = function() return fn(unpack(args, 1, n)) end end
        if on then
            local ok, err
            if call then ok, err = xpcall(call, CrashHandler) else ok, err = xpcall(fn, CrashHandler, ...) end
            if not ok then
                failed = true
                pcall(ns.CrashKeep, label, err, ns.crashStack)
                ns.crashStack = nil
                pcall(Report, label, err, true)
                Count(owner, label, ErrorMessage(err), true)
            end
            return
        end
        local ok, err = pcall(fn, ...)
        if not ok then
            failed = true
            pcall(Report, label, err, true)
            Count(owner, label, ErrorMessage(err), true)
        end
    end
end

-- Some of the game's frames are "forbidden": an add-on may not call anything on them at all (doing
-- so raises an error), except to ask whether they are forbidden. So anything that walks through
-- frames it did not create - the screen's children, whatever is under the mouse - asks this first.
function ns:Usable(f)
    if type(f) ~= "table" or (ns.IsSecret and ns:IsSecret(f)) then return false end
    local check = f.IsForbidden
    if check then
        local ok, forbidden = pcall(check, f)
        if not ok or (ns.IsSecret and ns:IsSecret(forbidden)) or forbidden ~= false then return false end
    end
    return true
end

-- Like Safe, but keeps running: reports the first error only.
-- (13.5.9) An OnUpdate that runs `fn` (guarded, timed by /fgui perf) only every `every` seconds: the time is
-- counted outside the guard, so the frames in between cost one addition, not a protected call each.
-- fn gets (frame, seconds since it last ran).
function ns:Throttle(label, every, fn)
    local guarded, acc = ns:Guard(label, fn), 0
    return function(self, e)
        if type(e) ~= "number" or e < 0 or e ~= e or e == math.huge then return end
        acc = acc + e
        if acc < every then return end
        local spent = acc
        acc = 0
        guarded(self, spent)
    end
end
function ns:Guard(label, fn)
    local told = false
    local owner = ns.startingModule
    local generation = owner and generations[owner]
    return function(...)
        if owner and generation ~= generations[owner] then generation, told = generations[owner], false end
        if owner and stopped[owner] then return end local on, call = CrashEnabled(), nil; if on and not ns.CRASH_XPCALL_ARGS then local args, n = { ... }, select("#", ...); call = function() return fn(unpack(args, 1, n)) end end
        local ok, err
        if on then                                           -- (13.5: Keep crash reports is on; see ns:Safe)
            local t0 = ns.perfOn and PerfStart()
            if call then ok, err = xpcall(call, CrashHandler) else ok, err = xpcall(fn, CrashHandler, ...) end
            if t0 then PerfEnd(label, t0) end
            if not ok then
                pcall(ns.CrashKeep, label, err, ns.crashStack)
                ns.crashStack = nil
                if not told then
                    told = true
                    pcall(Report, label, err)
                end
                Count(owner, label, ErrorMessage(err))
            end
            return
        end
        local t0 = ns.perfOn and PerfStart()
        ok, err = pcall(fn, ...)
        if t0 then PerfEnd(label, t0) end
        if not ok then
            if not told then
                told = true
                pcall(Report, label, err)
            end
            Count(owner, label, ErrorMessage(err))
        end
    end
end
-- Where ns:Guard's wrapper is defined ("Skin.lua:299"), read from a call stack taken inside a
-- guarded function: the first function of this add-on there is that function, the next different
-- one is the wrapper. Blocked.lua steps over it to name the line that really asked.
function ns.GuardFrameOf(stack)
    if type(stack) ~= "string" then return nil end
    local inner
    for line in stack:gmatch("[^\n]+") do
        local file, def = line:match("in function <[^>]-FantasyGlassUI[%w_]*[/\\]([%w_]+%.lua):(%d+)>")
        if file then
            local at = file .. ":" .. def
            if not inner then inner = at elseif at ~= inner then return at end
        end
    end
    return nil
end
do
    local ok, stack
    ns:Guard("probe", function() ok, stack = pcall(debugstack, 1, 6, 0) end)()
    ns.guardAt = ok and ns.GuardFrameOf(stack) or nil
end
