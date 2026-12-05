local _, ns = ...
-- One driver; registration order, no catch-up bursts. Cancel is idempotent. During
-- a tick, mark canceled jobs and compact afterwards so callbacks can cancel peers safely.
local jobs, clock, nextDue, ticking = {}, 0, math.huge, false
local driver = CreateFrame("Frame")
local needsCompact = false
local function compact()
    local n = 0
    needsCompact = false
    nextDue = math.huge
    for i = 1, #jobs do
        local j = jobs[i]
        if j.active then
            n = n + 1; jobs[n] = j
            if j.due < nextDue then nextDue = j.due end
        end
    end
    for i = #jobs, n + 1, -1 do jobs[i] = nil end
    if n == 0 then pcall(driver.SetScript, driver, "OnUpdate", nil) end
end
local function tick(_, elapsed)
    if ticking or type(elapsed) ~= "number" or elapsed < 0 or elapsed ~= elapsed or elapsed == math.huge then return end
    clock = clock + elapsed
    if clock < nextDue then return end
    nextDue, ticking = math.huge, true
    local n = #jobs
    for i = 1, n do
        local j = jobs[i]
        if j.active and clock >= j.due then
            j.due = clock + j.every
            local ok = pcall(j.fn, j.every)
            if not ok then
                j.active, needsCompact = false, true
                if ns.PrintRaw then pcall(ns.PrintRaw, ns, "Periodic callback disabled after a wrapper failure.") end
            end
        end
        if j.active and j.due < nextDue then nextDue = j.due end
    end
    ticking = false
    if needsCompact then compact() end
end
local function register(self, seconds, label, fn, guarded)
    -- 0 means every frame; callers that ignore the new cancel handle are unchanged.
    assert(type(seconds) == "number" and seconds >= 0 and seconds < math.huge and type(fn) == "function", "invalid periodic callback")
    local j = { every = seconds, due = clock + seconds, fn = guarded and fn or self:Guard(label, fn), active = true }
    -- Arm the driver before publishing the first job. A registration failure is
    -- retryable and does not leave an invisible job occupying the scheduler.
    if #jobs == 0 then
        local ok, accepted = pcall(driver.SetScript, driver, "OnUpdate", tick)
        if not ok or (ns.IsSecret and ns:IsSecret(accepted)) or accepted == false then error("periodic driver unavailable") end
    end
    jobs[#jobs + 1] = j
    if j.due < nextDue then nextDue = j.due end
    local function cancel()
        if not j.active then return false end
        j.active = false
        needsCompact = true
        if not ticking then compact() end
        return true
    end
    if not guarded and ns.TrackStartupResource then ns:TrackStartupResource(function() if j.active then cancel() end; return true end) end
    return cancel, function() return j.active end
end
function ns:Every(seconds, label, fn)
    local cancel = register(self, seconds, label, fn, false)
    return cancel
end
function ns.LegacyTimerCount()
    local n = 0
    for _, j in ipairs(jobs) do if j.active then n = n + 1 end end
    return n
end

-- Explicit lifetime for addon-owned windows and temporary operations.
-- Capture the feature owner while constructing the controller, not on a later UI event.
function ns:ScopedEvery(seconds, label, fn)
    local guarded = self:Guard(label, fn)
    local owner, cancel, active = self.startingModule, nil, nil
    local function stop()
        if not cancel then return false end
        local release = cancel
        local ok, removed = pcall(release)
        if not ok then return false end
        cancel, active = nil, nil
        return removed ~= false
    end
    local function start()
        if cancel and active and active() then return true end
        cancel, active = nil, nil
        if owner and self.featureStopped and self.featureStopped[owner] then return false end
        local ok, release, isActive = pcall(register, self, seconds, label, guarded, true)
        if not ok or type(release) ~= "function" then return false end
        cancel, active = release, isActive
        return true
    end
    if self.TrackStartupResource then self:TrackStartupResource(function()
        if not cancel or (active and not active()) then return true end
        return stop()
    end) end
    return start, stop
end

-- Only use on already-created, usable windows. If a hook cannot be installed,
-- preserve the previous polling path rather than silently losing the feature.
function ns:VisibleEvery(frame, seconds, label, fn, onHide)
    local enabled, alive, visible = false, true, false
    local owner = self.startingModule
    local start, stop = self:ScopedEvery(seconds, label, fn)
    local generation, attempts = 0, 0
    local pending
    local function invalidate()
        generation, attempts, pending = generation + 1, 0, nil
    end
    local function retry()
        if not enabled or not alive or not visible or pending then return end
        if owner and self.featureStopped and self.featureStopped[owner] then return end
        if start() then attempts = 0; return end
        -- The shared driver itself may be unavailable; use independent delayed work.
        -- One outstanding attempt per visibility generation; no endless idle polling.
        if attempts >= 5 or type(self.After) ~= "function" then return end
        attempts = attempts + 1
        local token, epoch = {}, generation
        pending = token
        local ok, accepted = pcall(self.After, self, 0.25 * 2 ^ (attempts - 1), function()
            if pending ~= token or generation ~= epoch then return end
            pending = nil
            retry()
        end)
        if not ok or (self.IsSecret and self:IsSecret(accepted)) or accepted == false then
            if pending == token then pending = nil end
        end
    end
    local function hidden()
        if not enabled or not alive then return end
        visible = false; invalidate(); stop()
        if onHide then onHide() end
    end
    local function shown()
        if not enabled or not alive or visible then return end
        visible = true; invalidate(); retry()
    end
    -- Create guards while the module owner is still known, even if the stock
    -- frame is not constructed until later (e.g. Blizzard_InspectUI).
    local hideGuard = self:Guard(label .. " OnHide", hidden)
    local showGuard = self:Guard(label .. " OnShow", shown)
    local function attach(target)
        if self.IsSecret and self:IsSecret(target) then return false end
        if type(target) ~= "table" or not self.SafeBool then return false end
        local ok, hookMethod = pcall(function() return target.HookScript end)
        if not ok or (self.IsSecret and self:IsSecret(hookMethod)) or type(hookMethod) ~= "function" then return false end
        local function hook(event, callback)
            local success, result = pcall(hookMethod, target, event, callback)
            return success and not (self.IsSecret and self:IsSecret(result)) and result ~= false
        end
        if not (hook("OnHide", hideGuard) and hook("OnShow", showGuard)) then return false end
        local initial = self.SafeBool(target, "IsShown")
        if initial == true then
            local read, visibility = pcall(function() return target.IsVisible end)
            if not read or (self.IsSecret and self:IsSecret(visibility)) then return false end
            if type(visibility) == "function" then initial = self.SafeBool(target, "IsVisible") end
        end
        if initial == nil then return false end
        enabled = true
        if initial then shown() end
        return true
    end
    if self.TrackStartupResource then self:TrackStartupResource(function()
        alive = false; visible = false; invalidate(); stop(); return true
    end) end
    local globalName = type(frame) == "string" and frame or nil
    local target = globalName and _G[globalName] or frame
    if attach(target) then return true end
    if globalName and _G[globalName] == nil then
        -- Discovery uses the original polling cadence until the stock window
        -- exists. After one successful attachment it never polls closed windows.
        local discovery, attempted
        discovery = self:Every(seconds, label, function(...)
            if not alive then return end
            local candidate = _G[globalName]
            if not attempted and candidate ~= nil then
                attempted = true
                if attach(candidate) then discovery(); return end
            end
            fn(...)
        end)
        return false -- discovery/fallback, not attached yet
    end
    alive = false
    self:Every(seconds, label, fn)
    return false
end
