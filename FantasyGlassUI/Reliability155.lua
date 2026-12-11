local _, ns = ...

------------------------------------------------------------------------------------------
-- Reliability and help (15.5, group J):
--   * which parts switched themselves off this week, and why (idea 181): /fgui stopped;
--   * a quiet check after each new version, with one line only when something is missing (idea 182);
--   * a reminder to copy the saved data before a big update (idea 185);
--   * a safe-mode line in the errors window (idea 186, SafetyNet.lua draws it);
--   * a short feedback form to paste on Discord (idea 189): /fgui feedback;
--   * the known issues of this version (idea 190): /fgui issues, the list written at release time.
-- Nothing here is ever sent anywhere: what is kept stays in the saved file on this computer.
------------------------------------------------------------------------------------------
local format = string.format

local function Tr(s) return ns.Tr and ns:Tr(s) or s end
local function Now() local ok, t = pcall(time); return (ok and type(t) == "number") and t or 0 end
local function Plain(v) return v ~= nil and not (ns.IsSecret and ns:IsSecret(v)) end

-- Parts that switched themselves off (idea 181) ---------------------------------------------------
-- Each time a feature stops itself after its errors, or cannot start at all, one entry goes into root.stopLog
-- (account-wide): when, which feature, why (the error, scrubbed of names as crash reports are, and cut short), the
-- version. Kept seven days, at most 40 entries.
ns.STOPLOG_DAYS = 7
ns.STOPLOG_MAX = 40
ns.STOPLOG_WHY_MAX = 160

local function Why(err)
    if not Plain(err) then return "<hidden>" end
    local s = ns.ErrorText and ns.ErrorText(err) or tostring(err)
    if ns.CrashScrub then
        local ok, clean = pcall(ns.CrashScrub, s)
        s = (ok and type(clean) == "string") and clean or "<unreadable error>"
    end
    if #s > ns.STOPLOG_WHY_MAX then s = s:sub(1, ns.STOPLOG_WHY_MAX - 3) .. "..." end
    return s
end

-- The log's entries of the last seven days (older ones are dropped from `log`), newest first.
function ns.StopLogWeek(log, now)
    if type(log) ~= "table" then return {} end
    now = tonumber(now) or Now()
    local keep = {}
    for _, e in ipairs(log) do
        local at = type(e) == "table" and tonumber(e.at)
        if at and type(e.key) == "string" and now - at <= ns.STOPLOG_DAYS * 86400 and at <= now + 60 then keep[#keep + 1] = e end
    end
    for i = #log, 1, -1 do log[i] = nil end
    for i, e in ipairs(keep) do log[i] = e end
    local out = {}
    for i = #keep, 1, -1 do out[#out + 1] = keep[i] end
    return out
end

-- One feature stopped: kind is "errors" (it stopped itself) or "start" (it could not start). Returns the entry.
function ns.StopLogNote(key, err, kind, now)
    if type(key) ~= "string" or type(ns.root) ~= "table" then return nil end
    now = tonumber(now) or Now()
    local log = ns.root.stopLog
    if type(log) ~= "table" then log = {}; ns.root.stopLog = log end
    ns.StopLogWeek(log, now)
    local e = { at = now, key = key:sub(1, 64), kind = kind == "start" and "start" or "errors", why = Why(err),
                v = type(ns.version) == "string" and ns.version or nil }
    log[#log + 1] = e
    while #log > ns.STOPLOG_MAX do table.remove(log, 1) end
    return e
end

local function When(at)
    local ok, s = pcall(date, "%a %H:%M", at)
    return ok and type(s) == "string" and s or "?"
end

-- The window's lines: the error-free count first, then each stop with its reason.
function ns.StopLogLines(now)
    local lines = {}
    if ns.SessionLine then lines[1] = { left = Tr(ns.SessionLine()), tone = "dim" } end
    local week = ns.StopLogWeek(type(ns.root) == "table" and ns.root.stopLog or nil, now)
    for _, e in ipairs(week) do
        local stoppedNow = ns.featureStopped and ns.featureStopped[e.key] and not (ns.initializationFailures and ns.initializationFailures[e.key])
        local left = format(e.kind == "start" and Tr("%s could not start") or Tr("%s switched itself off"), e.key)
        lines[#lines + 1] = { left = left, right = When(e.at),
            tip = { left, Tr("Why") .. ": " .. tostring(e.why or "?"), Tr("Version") .. " " .. tostring(e.v or "?"),
                    stoppedNow and Tr("Click to turn it back on.") or nil },
            action = stoppedNow and true or nil,
            click = stoppedNow and function() ns:ReviveCommand(e.key) end or nil }
    end
    if #week == 0 then lines[#lines + 1] = { left = Tr("No part switched itself off in the last seven days."), tone = "dim" } end
    return lines, #week
end

-- /fgui stopped
function ns:ShowStopLog()
    local lines = ns.StopLogLines()
    return ns:ShowList("StopLog", "Switched off this week", lines,
        "Parts of the add-on that stopped themselves after errors, or could not start, in the last seven days. Point at one for why. Kept on this computer only.", 520, 340)
end

if ns.AddReportSection then
    ns.AddReportSection("stoplog155", function()
        local week = ns.StopLogWeek(type(ns.root) == "table" and ns.root.stopLog or nil)
        if #week == 0 then return {} end
        local out = { "SWITCHED OFF THIS WEEK (15.5)" }
        for _, e in ipairs(week) do
            out[#out + 1] = format("  %s  %s (%s, %s): %s", When(e.at), e.key, e.kind, tostring(e.v or "?"), tostring(e.why or "?"))
        end
        return out
    end)
end

-- The check after an update (idea 182) --------------------------------------------------------------
-- At the first login on a new version (root.seenVersion is the one before), a moment after the loading screen and
-- never in a fight: is every folder there and of this version, did every part start, is each part switched on
-- running. One line only when something is wrong; nothing when all is well. /fgui selftest looks closer.
ns.UPDATE_CHECK_DELAY = 20

-- The problems in `facts` (pure): { folders = { { label, missing, version } }, version, failed = { keys },
-- notRunning = "a, b" or nil }. A list of short phrases, translated.
function ns.UpdateCheckProblems(facts)
    local out = {}
    if type(facts) ~= "table" then return out end
    for _, f in ipairs(facts.folders or {}) do
        if f.missing then
            out[#out + 1] = format(Tr("the %s folder is missing"), Tr(f.label))
        elseif type(f.version) == "string" and type(facts.version) == "string" and f.version ~= facts.version then
            out[#out + 1] = format(Tr("the %s folder is still version %s"), Tr(f.label), f.version)
        end
    end
    if type(facts.failed) == "table" and #facts.failed > 0 then
        out[#out + 1] = format(Tr("could not start: %s"), table.concat(facts.failed, ", "))
    end
    if type(facts.notRunning) == "string" and facts.notRunning ~= "" then
        out[#out + 1] = format(Tr("switched on but not running: %s"), facts.notRunning)
    end
    return out
end

-- What the game says now, for ns.UpdateCheckProblems.
function ns.UpdateCheckFacts()
    local facts = { folders = {}, version = ns.version, failed = {} }
    local api = C_AddOns
    for _, p in ipairs(ns.MEMORY_PARTS or {}) do
        if p.key ~= "core" and type(api) == "table" then
            local f = { label = p.label }
            if type(api.GetAddOnInfo) == "function" then
                local ok, _, _, _, _, reason = pcall(api.GetAddOnInfo, p.addon)
                if ok and Plain(reason) and reason == "MISSING" then f.missing = true end
            end
            if not f.missing and type(api.GetAddOnMetadata) == "function" then
                local ok, v = pcall(api.GetAddOnMetadata, p.addon, "Version")
                if ok and Plain(v) and type(v) == "string" and v ~= "" then f.version = v end
            end
            facts.folders[#facts.folders + 1] = f
        end
    end
    for k in pairs(ns.initializationFailures or {}) do if type(k) == "string" then facts.failed[#facts.failed + 1] = k end end
    table.sort(facts.failed)
    if ns.SelfTestNotRunning then
        local ok, s = pcall(ns.SelfTestNotRunning)
        if ok and type(s) == "string" then facts.notRunning = (s:gsub("^not running: ", "")) end
    end
    return facts
end

-- Runs the check (once per version: root.updateCheckFor is cleared). Returns the problems.
function ns:UpdateCheckRun()
    if type(ns.root) ~= "table" or ns.root.updateCheckFor ~= ns.version then return nil end
    if ns.Yes and ns.Yes(InCombatLockdown()) then
        ns:AfterFight("UpdateCheck155", function() ns:UpdateCheckRun() end, true)
        return nil
    end
    ns.root.updateCheckFor = nil
    local problems = ns.UpdateCheckProblems(ns.UpdateCheckFacts())
    ns.updateCheckResult = { version = ns.version, problems = problems }
    if #problems > 0 then
        ns:PrintRaw("|cffffd100" .. format(Tr("Checked after the update to %s:"), tostring(ns.version)) .. "|r "
            .. table.concat(problems, "; ") .. ". " .. Tr("/fgui selftest looks closer; installing the add-on again puts missing folders back."))
    end
    return problems
end

-- At login: an update since the last session marks this version for the check (kept through a reload).
function ns.UpdateCheckLogin()
    local root = ns.root or (type(FantasyGlassUIDB) == "table" and FantasyGlassUIDB) or nil
    if type(root) ~= "table" or ns.safeMode then return false end
    local seen = root.seenVersion
    if type(seen) == "string" and seen ~= ns.version then root.updateCheckFor = ns.version end
    if root.updateCheckFor ~= ns.version then return false end
    ns:After(ns.UPDATE_CHECK_DELAY, function() pcall(ns.UpdateCheckRun, ns) end)
    return true
end
do
    local f = CreateFrame("Frame")
    pcall(f.RegisterEvent, f, "PLAYER_LOGIN")
    f:SetScript("OnEvent", ns:Guard("Update check", function() ns.UpdateCheckLogin() end))
end

if ns.AddReportSection then
    ns.AddReportSection("updatecheck155", function()
        local r = ns.updateCheckResult
        if type(r) ~= "table" then return {} end
        local out = { "CHECK AFTER THE UPDATE (15.5)" }
        if #r.problems == 0 then out[2] = "  all folders there, every part started"
        else for _, p in ipairs(r.problems) do out[#out + 1] = "  " .. p end end
        return out
    end)
end

-- A backup before a big update (idea 185) ------------------------------------------------------------
-- Hearing of a newer version (Tell me when an update is out, Helpers.lua) whose first or second number is new: one
-- line, once for that version, to copy the WTF folder first. The add-on's own backups live in that same saved file.
function ns.IsBigUpdate(from, to)
    if type(from) ~= "string" or type(to) ~= "string" then return false end
    local a1, a2 = from:match("^(%d+)%.(%d+)")
    local b1, b2 = to:match("^(%d+)%.(%d+)")
    if not (a1 and b1) then return false end
    a1, a2, b1, b2 = tonumber(a1), tonumber(a2), tonumber(b1), tonumber(b2)
    return b1 > a1 or (b1 == a1 and b2 > a2)
end
function ns:BackupReminder(version)
    if type(ns.root) ~= "table" or not ns.IsBigUpdate(ns.version, version) or ns.root.backupToldFor == version then return false end
    ns.root.backupToldFor = version
    ns:Print("Before you update to %s, a big update: copy the WTF folder in World of Warcraft/_forever_ somewhere safe. It holds your settings, guides, routes and gold records, and the add-on's own backups (/fgui backup) live inside it too.", version)
    return true
end

-- Safe mode from the errors window (idea 186) ----------------------------------------------------------
-- A line to click twice: safe mode for the next start. The add-on never reloads the game: the player types /reload.
function ns.SafeModeLine(redraw)
    if ns.safeMode then
        return { left = Tr("Safe mode is on: every feature is off. /fgui safe leaves it."), tone = "dim" }
    end
    if type(ns.root) == "table" and ns.root.safeMode then
        return { left = Tr("Safe mode is set: type /reload and only the core starts."), tone = "warn" }
    end
    local line
    line = ns.ConfirmLine(Tr("Start in safe mode next time (every feature off)"), Tr("Click again to set safe mode"), function()
        if ns:SetSafeMode(true) then ns:Print("Safe mode is on: type /reload and only the core starts, with every feature off.") end
        if type(ns.root) == "table" and ns.root.safeMode then           -- (the line says so now; redraw shows it)
            line.left, line.tone, line.action, line.click, line.tip = Tr("Safe mode is set: type /reload and only the core starts."), "warn", nil, nil, nil
        end
    end, redraw)
    line.tip = { Tr("Safe mode"), Tr("For when something has gone wrong: at the next /reload only the core starts, so you can switch off what caused it in the options. /fgui safe leaves it.") }
    return line
end

-- Feedback for Discord (idea 189) --------------------------------------------------------------------
-- A short form to copy (Discord's Markdown): what the add-on needs to know (version, game build and language, look, how many errors this
-- session) and three questions to answer. Never a character, realm or guild name.
function ns.FeedbackForm()
    local build, loc = "?", "?"
    local ok, _, b = pcall(GetBuildInfo)
    if ok and Plain(b) and (type(b) == "string" or type(b) == "number") then build = tostring(b) end
    local ok2, l = pcall(GetLocale)
    if ok2 and Plain(l) and type(l) == "string" then loc = l end
    local theme = type(ns.db) == "table" and type(ns.db.theme) == "string" and ns.db.theme or "?"
    local style = type(ns.style) == "string" and ns.style or "?"
    local errors = math.max(#(ns.errors or {}), (ns.errorGroups and tonumber(ns.errorGroups.total)) or 0)   -- (most errors are in both)
    local out = {
        "**Fantasy Glass UI feedback**",
        format("Version %s, game build %s, %s", tostring(ns.version), build, loc),
        format("Look: %s (%s). Errors this session: %d.", theme, style, errors),
        "",
        "**" .. Tr("What I like:") .. "**",
        "",
        "**" .. Tr("What I would change:") .. "**",
        "",
        "**" .. Tr("What went wrong (if anything), and what I did just before:") .. "**",
        "",
    }
    return table.concat(out, "\n")
end
-- /fgui feedback
function ns:ShowFeedback()
    local text = ns.FeedbackForm()
    if ns.ShowTextWindow then ns:ShowTextWindow(Tr("Feedback for Discord"), text) end
    ns:Print("Copy the form (Ctrl+A, then Ctrl+C), answer its three questions and post it on our Discord. /fgui discord gives the invite.")
    return text
end

-- Known issues (idea 190) -----------------------------------------------------------------------------
-- The open problems we know about when this version was made, from the website's Known issues page (GitHub issues
-- labelled known-issue, and those reported on Discord). The block below is written by
-- site-src/tools/known_issues_addon.py at release time; the issues' own words are in English.
-- BEGIN generated by site-src/tools/known_issues_addon.py (do not edit by hand)
ns.KNOWN_ISSUES_FETCHED = "2026-12-11"
ns.KNOWN_ISSUES = {
}
-- END generated
ns.KNOWN_ISSUES_PAGE = "https://fantasyglassui.com/known-issues/"

function ns.KnownIssuesLines(list)
    list = type(list) == "table" and list or ns.KNOWN_ISSUES
    local lines = {}
    for _, i in ipairs(list) do
        if type(i) == "table" and type(i.title) == "string" then
            local tip = { i.title }
            if type(i.workaround) == "string" and i.workaround ~= "" then tip[#tip + 1] = Tr("Until it is fixed") .. ": " .. i.workaround
            else tip[#tip + 1] = Tr("No way round it yet.") end
            if type(i.since) == "string" then tip[#tip + 1] = Tr("Known since") .. " " .. i.since end
            lines[#lines + 1] = { left = i.title, right = i.workaround and i.workaround ~= "" and Tr("way round it") or nil, tip = tip }
        end
    end
    if #lines == 0 then lines[1] = { left = Tr("No known issues when this version was made."), tone = "dim" } end
    return lines
end
-- /fgui issues
function ns:ShowKnownIssues()
    local note = format(Tr("As known on %s. Point at one for the way round it. The live list: %s"), tostring(ns.KNOWN_ISSUES_FETCHED or "?"), ns.KNOWN_ISSUES_PAGE)
    return ns:ShowList("KnownIssues", Tr("Known issues in this version"), ns.KnownIssuesLines(), note, 520, 320, { rawTitle = true, rawNote = true })
end
