local _, ns = ...

------------------------------------------------------------------------------------------
-- Reliability (15.0): a memory budget for each part of the add-on (idea 175), and the error-free sessions counted
-- per version, as a code a player may choose to share (idea 181).
------------------------------------------------------------------------------------------
local format = string.format

-- A memory budget per part (15.0, idea 175) ------------------------------------------------
-- The game tells each add-on folder's memory, so the parts are the five folders. A part's budget is three times
-- what it held once settled (two minutes after it was first seen; Lua keeps garbage a while before it collects it,
-- so twice is ordinary), and never less than its floor. Past it, once a session, a line in chat says so: a part
-- that keeps growing is leaking. Read every five minutes, never in a fight.
ns.MEMORY_PARTS = {
    { key = "core", addon = "FantasyGlassUI", label = "Core", floorKB = 32768 },
    { key = "options", addon = "FantasyGlassUI_Options", label = "Settings window", floorKB = 16384 },
    { key = "planner", addon = "FantasyGlassUI_Planner", label = "Route planner", floorKB = 16384 },
    { key = "gold", addon = "FantasyGlassUI_Gold", label = "Gold advisor", floorKB = 16384 },
    { key = "locales", addon = "FantasyGlassUI_Locales", label = "Translations", floorKB = 8192 },
}
ns.MEMORY_GROWTH = 3
ns.MEMORY_SETTLE = 120
ns.MEMORY_EVERY = 300
ns.memoryBudget = ns.memoryBudget or {}             -- [part key] = { firstAt, settled, last, warned }

local function Kilobytes(v)
    if type(v) ~= "number" or (ns.IsSecret and ns:IsSecret(v)) or v ~= v or v < 0 or v >= 1e9 then return nil end
    return v
end

-- The budget of a part (an entry of ns.MEMORY_PARTS) whose settled size is settledKB (nil: not settled yet).
function ns.MemoryBudgetKB(part, settledKB)
    local floor = type(part) == "table" and tonumber(part.floorKB) or 0
    settledKB = Kilobytes(settledKB)
    if not settledKB then return floor end
    return math.max(floor, settledKB * ns.MEMORY_GROWTH)
end

-- One reading: samples = { [part key] = KB } (parts not loaded are absent), at time now. Keeps what it learns in
-- state and returns the parts newly past their budget: { key, label, kb, budget }. Each part is named once.
function ns.MemoryBudgetStep(state, samples, now)
    local over = {}
    if type(state) ~= "table" or type(samples) ~= "table" or type(now) ~= "number" then return over end
    for _, p in ipairs(ns.MEMORY_PARTS) do
        local kb = Kilobytes(samples[p.key])
        if kb then
            local s = state[p.key]
            if type(s) ~= "table" then s = { firstAt = now }; state[p.key] = s end
            s.last = kb
            if not s.settled and now - (tonumber(s.firstAt) or now) >= ns.MEMORY_SETTLE then s.settled = kb end
            if s.settled and not s.warned then
                local budget = ns.MemoryBudgetKB(p, s.settled)
                if kb > budget then
                    s.warned = true
                    over[#over + 1] = { key = p.key, label = p.label, kb = kb, budget = budget }
                end
            end
        end
    end
    return over
end

-- Each loaded part's memory now, in KB, or nil (in a fight, or a client that does not tell).
function ns.MemorySample()
    if InCombatLockdown and ns.Yes(InCombatLockdown()) then return nil end
    local update, get = UpdateAddOnMemoryUsage, GetAddOnMemoryUsage
    local loaded = C_AddOns and C_AddOns.IsAddOnLoaded
    if type(update) ~= "function" or type(get) ~= "function" or type(loaded) ~= "function" then return nil end
    if not pcall(update) then return nil end
    local out = {}
    for _, p in ipairs(ns.MEMORY_PARTS) do
        local okL, isLoaded = pcall(loaded, p.addon)
        if okL and ns.Yes(isLoaded) then
            local ok, kb = pcall(get, p.addon)
            out[p.key] = ok and Kilobytes(kb) or nil
        end
    end
    return out
end

local function Size(kb) return ns.Memory and ns.Memory(kb) or format("%.0f KB", kb) end

function ns.MemoryBudgetWarn(over)
    for _, o in ipairs(over or {}) do
        ns:Print("%s has grown to %s, past its memory budget of %s. /fgui perf memory lists each part.", ns:Tr(o.label), Size(o.kb), Size(o.budget))
    end
end

local nextAt = 0
function ns.MemoryBudgetTick(now)
    if not (ns.db and ns.db.memoryBudgetWarn) then return nil end
    now = now or (GetTime and GetTime()) or 0
    if type(now) ~= "number" or now < nextAt then return nil end
    local samples = ns.MemorySample()
    if not samples then return nil end
    -- (soon after login, then every five minutes once each loaded part is settled)
    local settling = false
    for key in pairs(samples) do
        local s = ns.memoryBudget[key]
        if not (type(s) == "table" and s.settled) then settling = true end
    end
    nextAt = now + (settling and ns.MEMORY_SETTLE or ns.MEMORY_EVERY)
    local over = ns.MemoryBudgetStep(ns.memoryBudget, samples, now)
    ns.MemoryBudgetWarn(over)
    return over
end

-- /fgui perf memory: each part, its memory now and its budget.
function ns:ShowMemoryBudget()
    local samples = ns.MemorySample()
    if not samples then ns:Print("Memory can be read outside a fight only, on a client that tells it."); return nil end
    local now = (GetTime and GetTime()) or 0
    ns.MemoryBudgetStep(ns.memoryBudget, samples, now)
    local lines = {}
    for _, p in ipairs(ns.MEMORY_PARTS) do
        local kb = samples[p.key]
        if kb then
            local s = ns.memoryBudget[p.key] or {}
            local budget = ns.MemoryBudgetKB(p, s.settled)
            local over = kb > budget
            lines[#lines + 1] = { left = ns:Tr(p.label), right = format("%s / %s", Size(kb), Size(budget)), bar = budget > 0 and math.min(1, kb / budget) or 0,
                tone = over and "bad" or nil,
                tip = { ns:Tr(p.label), s.settled and format(ns:Tr("Settled at %s; the budget is three times that, at least %s."), Size(s.settled), Size(p.floorKB))
                    or format(ns:Tr("Not settled yet: the budget is %s until two minutes after it loaded."), Size(p.floorKB)) } }
        else
            lines[#lines + 1] = { left = ns:Tr(p.label), right = ns:Tr("not loaded"), tone = "dim" }
        end
    end
    return ns:ShowList("MemoryBudget", "Memory by part", lines, "Each part's memory now and its budget. Past it, a line in chat says so once a session.", 420, 260)
end

-- Error-free sessions per version (15.0, idea 181) -------------------------------------------
-- With Count error-free sessions on (SafetyNet.lua), each finished session is also counted under the version it ran,
-- in root.safetySessions.byVersion[version] = { t = finished, c = error-free }. The code below carries only those
-- counts (no names, no errors), for a player who chooses to send it: the website shows them added up by version.
ns.SESSIONS_CODE_HEADER = "FGS1!"
ns.SESSIONS_VERSIONS_KEPT = 6

-- Count a finished session (last = the session record) under its version, keeping the newest few versions.
function ns.SessionsCountVersion(s, last)
    if type(s) ~= "table" or type(last) ~= "table" or not last.ended then return nil end
    local v = last.v
    if type(v) ~= "string" or v == "" or #v > 24 then return nil end
    local by = s.byVersion
    if type(by) ~= "table" then by = {}; s.byVersion = by end
    local row = by[v]
    if type(row) ~= "table" then row = { t = 0, c = 0 }; by[v] = row end
    row.t = (tonumber(row.t) or 0) + 1
    if (tonumber(last.errors) or 0) == 0 then row.c = (tonumber(row.c) or 0) + 1 end
    local names = {}
    for k in pairs(by) do names[#names + 1] = k end
    if #names > ns.SESSIONS_VERSIONS_KEPT then
        table.sort(names, function(a, b) return ns.VersionNewer(a, b) end)
        for i = ns.SESSIONS_VERSIONS_KEPT + 1, #names do by[names[i]] = nil end
    end
    return row
end

-- Is version a newer than b ("15.0.0" > "15.0.0-beta.2" > "14.6.0")?
function ns.VersionNewer(a, b)
    local function parts(v)                                   -- (a beta comes before its release; anything else after both)
        local x, y, z, rest = tostring(v):match("^(%d+)%.(%d+)%.(%d+)(.*)$")
        local beta = rest and rest:match("^%-beta%.(%d+)$")
        return tonumber(x) or 0, tonumber(y) or 0, tonumber(z) or 0, beta and tonumber(beta) or (rest == "" and math.huge or -1)
    end
    local a1, a2, a3, a4 = parts(a)
    local b1, b2, b3, b4 = parts(b)
    if a1 ~= b1 then return a1 > b1 end
    if a2 ~= b2 then return a2 > b2 end
    if a3 ~= b3 then return a3 > b3 end
    if a4 ~= b4 then return a4 > b4 end
    return tostring(a) > tostring(b)
end

-- The code to share, or nil when nothing is counted (or counting is off).
function ns.SessionsCode()
    if not (type(ns.db) == "table" and ns.db.crashFreeCount == true and type(ns.root) == "table") then return nil end
    local s = ns.root.safetySessions
    local by = type(s) == "table" and s.byVersion
    if type(by) ~= "table" then return nil end
    local out, n = {}, 0
    for v, row in pairs(by) do
        local t, c = type(row) == "table" and tonumber(row.t), type(row) == "table" and tonumber(row.c)
        if type(v) == "string" and t and c and t > 0 and c >= 0 and c <= t then
            out[v] = { t = math.floor(t), c = math.floor(c) }
            n = n + 1
        end
    end
    if n == 0 or not ns.ShareEncode then return nil end
    return ns.SESSIONS_CODE_HEADER .. ns.ShareEncode(out)
end

-- The lines for Report a problem and /fgui support status: each version's count, and the code.
function ns.SessionsByVersionLines()
    local s = type(ns.root) == "table" and ns.root.safetySessions
    local by = type(s) == "table" and type(s.byVersion) == "table" and s.byVersion or nil
    if not (ns.db and ns.db.crashFreeCount == true) or not by then return {} end
    local names = {}
    for v, row in pairs(by) do if type(v) == "string" and type(row) == "table" then names[#names + 1] = v end end
    table.sort(names, function(a, b) return ns.VersionNewer(a, b) end)
    local out = {}
    for _, v in ipairs(names) do
        local t, c = tonumber(by[v].t) or 0, tonumber(by[v].c) or 0
        if t > 0 then out[#out + 1] = format("%s: %d of %d sessions error-free (%d%%)", v, c, t, math.floor(c * 100 / t + 0.5)) end
    end
    return out
end

if ns.AddReportSection then
    ns.AddReportSection("sessions15", function()
        local lines = ns.SessionsByVersionLines()
        if #lines == 0 then return {} end
        local out = { "ERROR-FREE SESSIONS BY VERSION (15.0)" }
        for _, l in ipairs(lines) do out[#out + 1] = "  " .. l end
        local code = ns.SessionsCode()
        if code then
            out[#out + 1] = "  " .. ns:Tr("Only these counts, no names or errors. Send the code if you want them added to the website's figures:")
            out[#out + 1] = "  " .. code
        end
        return out
    end)
end

do
    local f = CreateFrame("Frame")
    pcall(f.RegisterEvent, f, "PLAYER_LOGIN")
    f:SetScript("OnEvent", function()
        if ns.Every then pcall(ns.Every, ns, 30, "Memory budget", function() ns.MemoryBudgetTick() end) end
    end)
end
