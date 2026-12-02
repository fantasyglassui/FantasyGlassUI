local _, ns = ...
-- Keep one frame and the old callback contract: fn(interval), no catch-up bursts.
-- Skip the job scan when none is due, and preserve registration order.
local jobs, clock, nextDue = {}, 0, math.huge
local driver = CreateFrame("Frame")
local function tick(_, elapsed)
    clock = clock + elapsed
    if clock < nextDue then return end
    nextDue = math.huge
    local n = #jobs
    for i = 1, n do
        local j = jobs[i]
        if clock >= j.due then
            j.due = clock + j.every
            j.fn(j.every)
        end
        if j.due < nextDue then nextDue = j.due end
    end
    -- Jobs added by a callback update nextDue in Every itself.
end
function ns:Every(seconds, label, fn)
    -- (0 seconds: every frame, as the old timer did; the planner's own tick asks for that)
    assert(type(seconds) == "number" and seconds >= 0 and seconds < math.huge and type(fn) == "function", "invalid periodic callback")
    local j = { every = seconds, due = clock + seconds, fn = ns:Guard(label, fn) }
    jobs[#jobs + 1] = j
    if j.due < nextDue then nextDue = j.due end
    if #jobs == 1 then driver:SetScript("OnUpdate", tick) end
end
