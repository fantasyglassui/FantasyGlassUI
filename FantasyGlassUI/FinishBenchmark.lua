-- (14.0) The performance test (/fgui perf benchmark): thirty seconds of frame rate and the cost of each
-- callback, started by you, out of a fight.
local _, ns = ...
local H, R, S, A = ns.roadmap, ns.nextRuntime, ns.fantasy15, ns.api
local B = {}
S.benchmark = B
local function T(s) return ns.Tr and ns:Tr(s) or s end
local active, cancel, latest, panel, output
function B.result() return R.copy(latest) end
function B.stop()
    if not active then return nil end
    if cancel then
        cancel()
        cancel = nil
    end
    local now = R.now()
    local x = active
    active = nil
    latest = {
        seconds = math.max(0, now - x.start),
        samples = x.n,
        averageFPS = x.n > 0 and x.sum / x.n or nil,
        minimumFPS = x.min,
        callbacks = {},
    }
    for key, s in pairs(R.stats()) do
        local before = x.callbacks[key] or {}
        local calls = s.calls - (before.calls or 0)
        local ms = s.ms - (before.ms or 0)
        if calls > 0 and ms >= 0 then
            latest.callbacks[key] = { calls = calls, ms = ms, mean = ms / calls, errors = s.errors - (before.errors or 0) }
        end
    end
    if output then
        output:SetText(T("Completed") .. "\n" .. T("Sample count") .. ": " .. latest.samples .. "\n" .. T("Average FPS") .. ": " .. (latest.averageFPS and ("%.1f"):format(latest.averageFPS) or T("Unavailable")) .. "\n" .. T("Minimum FPS") .. ": " .. (latest.minimumFPS and ("%.1f"):format(latest.minimumFPS) or T("Unavailable")) .. "\n" .. T("Elapsed seconds") .. ": " .. ("%.1f"):format(latest.seconds))
    end
    return B.result()
end
function B.start(seconds)
    if active or R.inCombat() then return nil, "Outside combat only" end
    seconds = H.num(seconds, 5, 120)
    if not seconds then return nil, "Unavailable" end
    active = { start = R.now(), seconds = seconds, n = 0, sum = 0, callbacks = R.stats() }
    cancel = R.every("benchmark:sample", 1, function(now)
        if not active then return end
        local f = H.num(R.ask(GetFramerate), 0, 10000)
        if f then
            active.n = active.n + 1
            active.sum = active.sum + f
            active.min = active.min and math.min(active.min, f) or f
        end
        if now - active.start >= active.seconds then B.stop() end
    end, false)
    if output then output:SetText(T("Test running")) end
    return true
end
function B.show()
    if R.inCombat() then return end
    if not panel then
        local K = R.kit
        panel = K.window("PerformanceTest", 370, 240, "Performance test")     -- (14.0) the add-on's own window
        output = K.text(panel, 12)
        output:SetPoint("TOPLEFT", 16, -50)
        output:SetPoint("RIGHT", -16, 0)
        output:SetWordWrap(true)
        local function button(t, x, fn)
            local b = K.button(panel, t, 160, 26, function() fn() end)
            b:SetPoint("BOTTOMLEFT", x, 16)
        end
        button("Start test", 16, function() B.start(30) end)
        button("Stop test", 194, B.stop)
    end
    if not latest and not active then
        output:SetText(T("Start test") .. " (30s)")
    elseif active then
        output:SetText(T("Test running"))
    end
    panel:Show()
end
A.RegisterCommand("fgbench", B.show, "Performance test")
A.RegisterToolWindow("Performance test", B.show, { id = "fgui:benchmark", category = "The add-on itself" })
A.Workbench = {
    version = 1,
    GetLayout = function() return R.copy(S.workbench.load()) end,
    GetAnimation = function() return R.copy(S.workbench.animation()) end,
    GetOverlayPoints = S.overlay.points,
    AvailableSessions = function(...)
        local service = S.sessions
        if not service or type(service.available) ~= "function" then return nil, "Unavailable" end
        return service.available(...)
    end,
    CaptureSession = function(...)
        local service = S.sessions
        if not service or type(service.capture) ~= "function" then return nil, "Unavailable" end
        return service.capture(...)
    end,
    CompareSessions = function(...)
        local service = S.sessions
        if not service or type(service.compare) ~= "function" then return nil, "Unavailable" end
        return service.compare(...)
    end,
    Encode = function(...)
        local service = S.exchange
        if not service or type(service.encode) ~= "function" then return nil, "Unavailable" end
        return service.encode(...)
    end,
    Decode = function(...)
        local service = S.exchange
        if not service or type(service.decode) ~= "function" then return nil, "Unavailable" end
        return service.decode(...)
    end,
    GetBenchmark = B.result,
}
