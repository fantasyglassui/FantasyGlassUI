local _, ns = ...

------------------------------------------------------------------------------------------
-- Speed and saved data (14.5): a budget for each feature in /fgui perf, the time the add-on took
-- to start shown once after an update, and old daily records summarized by week before the
-- retention would drop them, with an undo.
------------------------------------------------------------------------------------------

-- A budget per feature (14.5, idea 221) -------------------------------------------------------
-- What one feature may take, in milliseconds each second, while you play as usual. /fgui perf marks the
-- ones above it.
ns.PERF_BUDGET_MS = 0.5
-- Which rows (from ns.PerfRows) are over the budget: a list of their labels, heaviest first.
function ns.PerfOverBudget(rows, budget)
    budget = tonumber(budget) or ns.PERF_BUDGET_MS
    local out = {}
    for _, r in ipairs(rows or {}) do
        if type(r) == "table" and type(r.perSec) == "number" and r.perSec > budget then out[#out + 1] = r.label end
    end
    return out
end

-- Startup time once after an update (14.5, idea 224) ------------------------------------------
-- The time every feature took to start (ns.moduleCost, measured at login), and the slowest.
function ns.StartupSummary(costs)
    local total, worstKey, worstMs, n = 0, nil, -1, 0
    for key, c in pairs(costs or {}) do
        local ms = type(c) == "table" and tonumber(c.ms) or nil
        if ms then
            total, n = total + ms, n + 1
            if ms > worstMs or (ms == worstMs and worstKey and key < worstKey) then worstKey, worstMs = key, ms end
        end
    end
    if n == 0 then return nil end
    return { ms = total, count = n, worst = worstKey, worstMs = worstMs }
end
-- Said once per version (not on a first install, where nothing is updated).
function ns:StartupNote()
    local root = ns.root
    if type(root) ~= "table" or ns.freshInstall or (ns.db and ns.db.loginLine == false) then return nil end
    if root.startupNoted == ns.version then return nil end
    local s = ns.StartupSummary(ns.moduleCost)
    if not s then return nil end
    root.startupNoted = ns.version
    local label = s.worst
    if ns.featureLabels and ns.featureLabels[s.worst] then label = ns:Tr(ns.featureLabels[s.worst]) end
    ns:Print("After the update, your %d features took %d ms to start; the slowest was %s (%d ms). /fgui perf load lists each one.",
        s.count, math.floor(s.ms + 0.5), tostring(label), math.floor(s.worstMs + 0.5))
    return s
end

-- Old records summarized, not dropped (14.5, idea 223) -----------------------------------------
-- A character's daily records are kept for the retention you chose (30 days unless set); past it the
-- oldest went. With autoCompact on, once a day, when the history is full, its oldest week is summarized
-- into the weekly archive first (as /fgui data compact does), and the last one can be undone with
-- /fgui data compact undo CONFIRM on that character until its next compaction or history change.
ns.AUTO_COMPACT_DAYS = 7
-- How many daily records to keep, or nil: not yet (history `n` records, retention `cap`).
function ns.AutoCompactKeep(n, cap)
    n, cap = tonumber(n), tonumber(cap)
    if not (n and cap) or cap < 2 or n < cap then return nil end
    return math.max(1, math.min(60, cap - ns.AUTO_COMPACT_DAYS))
end
function ns:AutoCompact(now, id, atCapacity)
    if not (ns.db and ns.db.autoCompact) or type(ns.root) ~= "table" then return nil end
    if InCombatLockdown and InCombatLockdown() then return nil end
    local D = ns.integrationData
    if type(D) ~= "table" or type(D.compactPreview) ~= "function" or type(D.compactCharacter) ~= "function" then return nil end
    now = now or (time and time()) or 0
    if type(now) ~= "number" or now ~= now or now <= 0 or now == math.huge then return nil end
    id = id or ns:CharKey()
    if type(id) ~= "string" or id == "" then return nil end
    local stamps = ns.root.autoCompactByCharacter
    if stamps ~= nil and type(stamps) ~= "table" then return nil end
    local last = stamps and tonumber(stamps[id])
    if not atCapacity and last and now >= last and now - last < 86400 then return nil end
    local okH, history = pcall(D.history, "characters", id)
    local okC, cap = pcall(D.retention, "characters")
    if not (okH and okC and type(history) == "table") then return nil end
    local keep = ns.AutoCompactKeep(#history, cap)
    if not keep then return nil end
    local okP, p = pcall(D.compactPreview, id, keep)
    if not (okP and type(p) == "table" and p.token) then return nil end
    local okA, done = pcall(D.compactCharacter, id, keep, p.token)
    if not (okA and done) then return nil end
    stamps = stamps or {}
    ns.root.autoCompactByCharacter = stamps
    stamps[id] = now
    local n = tonumber(p.removed) or 0
    if atCapacity then
        ns:Print(n == 1 and "Saved data: %d old daily record summarized by week before saving a new snapshot."
            or "Saved data: %d old daily records summarized by week before saving a new snapshot.", n)
    else
        ns:Print(n == 1 and "Saved data: %d old daily record summarized by week. Undo before history changes: /fgui data compact undo CONFIRM"
            or "Saved data: %d old daily records summarized by week. Undo before history changes: /fgui data compact undo CONFIRM", n)
    end
    return p
end

do
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_LOGIN")
    ev:SetScript("OnEvent", ns:Guard("Speed and saved data", function(self)
        self:UnregisterAllEvents()
        ns:After(6, function() pcall(ns.StartupNote, ns) end)
        ns:After(30, function() pcall(ns.AutoCompact, ns) end)
        ns:Every(300, "Automatic history compaction", function() ns:AutoCompact() end)
    end))
end
