local _, ns = ...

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
function ns:StartFeature(m)
    if startup then return false, "nested startup" end
    local key = m.key
    for _, dependency in ipairs(m.requires or {}) do
        if not self.loaded[dependency] then
            self.startupStatus[key] = { state = "dependency", dependency = dependency }
            stopped[key] = true
            return false, "dependency unavailable: " .. dependency
        end
    end
    local previous = self.startingModule
    self.startingModule, startup = key, {}
    local ok, err = pcall(m.fn)
    local resources = startup
    startup, self.startingModule = nil, previous
    if ok then self.startupStatus[key] = { state = "loaded" }; return true end
    stopped[key] = true
    local failed = 0
    for i = #resources, 1, -1 do
        local success, result = pcall(resources[i])
        if not success or result == false then failed = failed + 1 end
    end
    self.startupStatus[key] = { state = "failed", cleanupFailures = failed }
    return false, err
end
-- Generation counters reset wrappers lazily, without retaining callback closures.
local generations = {}
function ns.ResetFeatureCallbacks(owner)
    if type(owner) == "string" then generations[owner] = (generations[owner] or 0) + 1 end
end
local function Told(label, err, off)
    if ns.FriendlyError then
        local ok, line = pcall(ns.FriendlyError, label, err, off)
        if ok and type(line) == "string" then return line end
    end
    return "|cffff4444" .. label .. (off and " disabled after an error:|r " or ":|r ") .. tostring(err)
end
local function ErrorMessage(err)
    if ns.IsSecret and ns:IsSecret(err) then return "<hidden>" end
    local ok, text = pcall(tostring, err)
    return ok and text:sub(1, 2048) or "<unreadable error>"
end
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
        if failed or (owner and stopped[owner]) then return end local on, call = ns.CrashOn and ns.CrashOn(), nil; if on and not ns.CRASH_XPCALL_ARGS then local args, n = { ... }, select("#", ...); call = function() return fn(unpack(args, 1, n)) end end
        if on then
            local ok, err
            if call then ok, err = xpcall(call, ns.CrashHandler) else ok, err = xpcall(fn, ns.CrashHandler, ...) end
            if not ok then
                failed = true
                pcall(ns.CrashKeep, label, err, ns.crashStack)
                ns.crashStack = nil
                Report(label, err, true)
                Count(owner, label, ErrorMessage(err), true)
            end
            return
        end
        local ok, err = pcall(fn, ...)
        if not ok then
            failed = true
            Report(label, err, true)
            Count(owner, label, ErrorMessage(err), true)
        end
    end
end

-- Some of the game's frames are "forbidden": an add-on may not call anything on them at all (doing
-- so raises an error), except to ask whether they are forbidden. So anything that walks through
-- frames it did not create - the screen's children, whatever is under the mouse - asks this first.
function ns:Usable(f)
    if type(f) ~= "table" then return false end
    local check = f.IsForbidden
    if check then
        local ok, forbidden = pcall(check, f)
        if not ok or forbidden then return false end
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
        acc = acc + (e or 0)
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
        if owner and stopped[owner] then return end local on, call = ns.CrashOn and ns.CrashOn(), nil; if on and not ns.CRASH_XPCALL_ARGS then local args, n = { ... }, select("#", ...); call = function() return fn(unpack(args, 1, n)) end end
        local ok, err
        if on then                                           -- (13.5: Keep crash reports is on; see ns:Safe)
            local t0 = ns.perfOn and debugprofilestop()
            if call then ok, err = xpcall(call, ns.CrashHandler) else ok, err = xpcall(fn, ns.CrashHandler, ...) end
            if t0 then ns:PerfAdd(label, debugprofilestop() - t0) end
            if not ok then
                pcall(ns.CrashKeep, label, err, ns.crashStack)
                ns.crashStack = nil
                if not told then
                    told = true
                    Report(label, err)
                end
                Count(owner, label, ErrorMessage(err))
            end
            return
        end
        if ns.perfOn then                                    -- /fgui perf is measuring: time this call
            local t0 = debugprofilestop()
            ok, err = pcall(fn, ...)
            ns:PerfAdd(label, debugprofilestop() - t0)
        else
            ok, err = pcall(fn, ...)
        end
        if not ok then
            if not told then
                told = true
                Report(label, err)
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
