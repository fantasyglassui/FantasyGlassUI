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
    if n == 0 then driver:SetScript("OnUpdate", nil) end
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
function ns:Every(seconds, label, fn)
    -- 0 means every frame; callers that ignore the new cancel handle are unchanged.
    assert(type(seconds) == "number" and seconds >= 0 and seconds < math.huge and type(fn) == "function", "invalid periodic callback")
    local j = { every = seconds, due = clock + seconds, fn = ns:Guard(label, fn), active = true }
    jobs[#jobs + 1] = j
    if j.due < nextDue then nextDue = j.due end
    if #jobs == 1 then driver:SetScript("OnUpdate", tick) end
    local function cancel()
        if not j.active then return false end
        j.active = false
        needsCompact = true
        if not ticking then compact() end
        return true
    end
    if ns.TrackStartupResource then ns:TrackStartupResource(function() if j.active then cancel() end; return true end) end
    return cancel
end
function ns.LegacyTimerCount()
    local n = 0
    for _, j in ipairs(jobs) do if j.active then n = n + 1 end end
    return n
end
