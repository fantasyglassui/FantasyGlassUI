-- (14.0) The last pieces: the support report (/fgui support), history compaction (/fgui data compact),
-- settings undo and redo, and the checks that keep them safe.
local _, ns = ...
local R, D, H, I, A = ns.nextRuntime, ns.integrationData, ns.roadmap, ns.integration, ns.api
local F = { version = 1 }
ns.finalIntegration = F
local function T(s) return ns.Tr and ns:Tr(s) or s end
local function say(s)
    if ns.PrintRaw then ns:PrintRaw(T(s)) end
end
local function num(v) return R.number(v) end
-- Only aggregate metrics leave the support report. No names, raw errors, chat, item IDs,
-- settings values, routes, coordinates, or plugin identifiers. Nothing transmits automatically.
function F.support()
    local life = R.lifecycle()
    local modules = {}
    local events = R.eventCounts()
    local eventTotal = 0
    for _, v in pairs(events) do eventTotal = eventTotal + (num(v) or 0) end
    for _, v in pairs(H.modules()) do
        local state = ({ on = true, off = true, failed = true, ["cleanup-failed"] = true, starting = true })[v.state] and v.state or "unknown"
        modules[state] = (modules[state] or 0) + 1
    end
    local stat = R.stats() or {}
    local errors = {}
    local groups = 0
    for _, v in pairs(stat) do
        if v.errors and v.errors > 0 then
            -- Fingerprint the error internally; export only group sizes, not even the hash.
            local fingerprint = D.digest((R.string(v.lastError) or "unavailable"):sub(1, 512))
            if fingerprint then
                if not errors[fingerprint] then
                    groups = groups + 1
                    errors[fingerprint] = 0
                end
                errors[fingerprint] = errors[fingerprint] + v.errors
            end
        end
    end
    local sizes = {}
    for _, r in ipairs(D.report()) do
        sizes[r.name] = { records = r.count, nodes = r.nodes, textBytes = r.textBytes, healthy = r.healthy }
    end
    local pools = ns.ListPoolStats and ns.ListPoolStats() or {}
    local _, build = R.ask(GetBuildInfo)
    local out = {
        version = ns.version,
        clientBuild = R.string(build),
        mode = H.performance().mode,
        lifecycle = life,
        eventsObserved = eventTotal,
        legacyTimers = ns.LegacyTimerCount and ns.LegacyTimerCount() or nil,
        modules = modules,
        errorGroups = groups,
        listPools = pools,
        mainPalette = ns.MainPaletteStats and ns.MainPaletteStats() or nil,
        storage = sizes,
        scope = "aggregate local diagnostics only",
    }
    return D.copy(out)
end
function F.showSupport()
    if R.inCombat() then return end
    local x = F.support()
    if not x then
        say("Unavailable")
        return
    end
    local rows = {}
    local function put(label, v) rows[#rows + 1] = { left = T(label), right = tostring(v or "—") } end
    put("Client build", x.clientBuild)
    put("Active jobs", x.lifecycle.jobs)
    put("Event subscriptions", x.lifecycle.subscriptions)
    put("Observed events", x.eventsObserved)
    put("Callback error groups", x.errorGroups)
    put("Pooled rows", x.listPools.pooledRows)
    for _, k in ipairs({ "on", "off", "failed", "cleanup-failed" }) do
        put("Modules" .. " / " .. k, x.modules[k] or 0)
    end
    rows[#rows + 1] = {
        left = T("Copy sanitized report"),
        action = true,
        click = function()
            if not R.inCombat() then
                local report = F.support()
                if report then ns:ShowCopyBox(ns.ShareEncode(report), T("Support report")) end
            end
        end,
    }
    rows[#rows + 1] = { left = T("Performance"), click = function() ns.toolsRegistry.openCommand("fgrelease") end }
    rows[#rows + 1] = { left = T("Gameplay history"), click = I.showData }
    return ns:ShowList("FGFinalSupport", "Support report", rows, "Aggregate diagnostics only. Review before sharing.", 540, 400)
end
-- Compare actual historical endpoints; never invent missing measurements.
function F.progression(id)
    local a = I.characterHistory(id)
    local out = { samples = 0, metrics = {} }
    for _, r in ipairs(a) do
        if type(r) == "table" and num(r.at) then
            out.samples = out.samples + 1
            for _, k in ipairs({ "level", "ilvl", "gold", "rested" }) do
                local v = num(r[k])
                if v then
                    local m = out.metrics[k]
                    if not m then
                        m = { first = v, last = v, firstAt = r.at, lastAt = r.at, n = 1 }
                        out.metrics[k] = m
                    else
                        m.last = v
                        m.lastAt = r.at
                        m.n = m.n + 1
                    end
                end
            end
        end
    end
    for _, m in pairs(out.metrics) do
        if m.n >= 2 and m.lastAt > m.firstAt then m.delta = m.last - m.first end
    end
    return out
end
-- Prerequisite hints are sourced only from a loaded, contract-checked planner source.
-- A missing source or missing quest record is unknown, not a satisfied prerequisite.
function F.guidePrerequisites(guide, source, done)
    local g = D.copy(guide)
    if not g or type(g.steps) ~= "table" or #g.steps > 2000 then return nil, "invalid guide" end
    if R.inCombat() then return nil, "outside combat only" end
    if not source then source = R.ask(ns.PlannerSource) end
    if not R.readable(source) or type(source) ~= "table" or R.field(source, "kind") ~= "questie" or type(R.field(source, "quest")) ~= "function" then
        return { checked = 0, unknown = 0, unavailable = true, rows = {} }
    end
    done = done or ns.PlannerQuestDone
    local completed, checked = {}, {}
    local out = { checked = 0, unknown = 0, rows = {} }
    local function isDone(id) return completed[id] or R.boolean(R.ask(done, id)) == true end
    for i, s in ipairs(g.steps) do
        local id = type(s) == "table" and num(s.quest)
        if id and id >= 1 and id == math.floor(id) then
            -- Conditional guide steps cannot establish unconditional completion.
            if s.kind == "turnin" and not s.only and not s.dungeonMarked then completed[id] = true end
            if s.kind == "accept" and not checked[id] then
                checked[id] = true
                if out.checked + out.unknown >= 25 then
                    out.truncated = true
                    break
                end
                local rec = D.copy(R.ask(source.quest, id))
                if type(rec) ~= "table" or type(rec.pre) ~= "table" or type(rec.preAny) ~= "table" then
                    out.unknown = out.unknown + 1
                else
                    out.checked = out.checked + 1
                    for _, pre in ipairs(rec.pre) do
                        if num(pre) and pre > 0 and not isDone(pre) then
                            out.rows[#out.rows + 1] = { step = i, quest = id, required = pre }
                        end
                    end
                    local any = #rec.preAny == 0
                    for _, pre in ipairs(rec.preAny) do
                        if num(pre) and pre > 0 and isDone(pre) then any = true end
                    end
                    if not any then out.rows[#out.rows + 1] = { step = i, quest = id, alternative = true } end
                end
            end
        end
    end
    return out
end
-- Shared-plugin negotiation: declared version range, not a Lua security sandbox.
function F.negotiate(min, max)
    min, max = num(min), num(max)
    if not min or not max or min ~= math.floor(min) or max ~= math.floor(max) or min > max or min > 1 or max < 1 then
        return nil, "incompatible extension version"
    end
    return {
        version = 1,
        maxPluginHandles = 32,
        maxSharedSubscriptions = 512,
        maxEventKinds = 128,
        registrationBurst = 64,
        registrationsPerSecond = 8,
    }
end
function F.showData()
    if R.inCombat() then return end
    local id = ns:CharKey()
    local rows = {}
    local v = F.progression(id)
    for _, k in ipairs({ "level", "ilvl", "gold", "rested" }) do
        local m = v.metrics[k]
        if m then
            rows[#rows + 1] = {
                left = T(({
                    level = "Level",
                    ilvl = "Item level",
                    gold = "Gold change (copper)",
                    rested = "Rested experience",
                })[k]),
                right = m.delta and ("%+.2f"):format(m.delta) or T("Unavailable"),
            }
        end
    end
    for week, w in pairs(D.weekly(id)) do
        if type(w) == "table" and num(w.samples) then
            rows[#rows + 1] = {
                left = T("Archived week") .. " " .. week,
                right = tostring(w.samples) .. " " .. T("Sample count"),
            }
        end
    end
    rows[#rows + 1] = {
        left = T("Preview history compaction"),
        action = true,
        click = function()
            local p = D.compactPreview(id, 7)
            if not p then
                say("Unavailable")
                return
            end
            local confirm = ns.ConfirmLine(T("Apply compaction"), T("Click again to confirm"), function()
                local ok = D.compactCharacter(id, 7, p.token)
                say(ok and "Saved" or "Unavailable")
                F.showData()
            end)
            ns:ShowList("FGCompactPreview", "Preview history compaction", {
                { left = T("Daily records to summarize"), right = tostring(p.removed) },
                { left = T("Daily records retained"), right = tostring(p.retained) },
                { left = T("Archived week"), right = tostring(p.weeks) },
                confirm,
            }, "Only the selected character; one undo record per character is kept.", 520, 280)
        end,
    }
    rows[#rows + 1] = { left = T("Undo last compaction"), right = T(D.hasCompactionUndo(id) and "Available" or "Unavailable"), click = function() say("Use /fgui data compact undo CONFIRM") end }
    return ns:ShowList("FGProgressionSummary", "Character progression", rows, "Observed daily snapshots only.", 520, 380)
end
A.RegisterCommand("fgsupport", F.showSupport, "Sanitized aggregate support report")
A.RegisterCommand("fgcompact", function(arg)
    if R.inCombat() then return end
    local op, n, token = (arg or ""):match("^%s*(%S*)%s*(%S*)%s*(%S*)")
    local id = ns:CharKey()
    if op == "undo" then
        say(D.undoCompaction(n, id) and "Saved" or "Unavailable")
    elseif op == "preview" then
        local p = D.compactPreview(id, tonumber(n))
        if p then
            say(("/fgui data compact apply %d %s"):format(tonumber(n), p.token))
        else
            say("Unavailable")
        end
    elseif op == "apply" then
        say(D.compactCharacter(id, tonumber(n), token) and "Saved" or "Unavailable")
    else
        F.showData()
    end
end, "Preview or apply bounded character history compaction")
A.RegisterCommand("profilemergegroups", function(arg)
    local a, b, c, keys = (arg or ""):match("^%s*([^|]+)%|([^|]+)%|([^|]+)%|([^|]+)$")
    if not a then
        say("Invalid input")
        return
    end
    local sel = {}
    for k in keys:gmatch("[^,]+") do sel[#sel + 1] = ns.Trim(k) end
    say(I.mergeNestedProfile(ns.Trim(a), ns.Trim(b), ns.Trim(c), sel) and "Saved" or "Invalid input")
end, "Create a new profile by merging selected setting groups")
A.RegisterToolWindow("Support report", F.showSupport, { id = "fgui:finalsupport", category = "The add-on itself" })
A.RegisterToolWindow("Character progression summary", F.showData, { id = "fgui:progression-summary", category = "Your characters" })
if A.Extensions then A.Extensions.Negotiate = F.negotiate end
