local _, ns = ...

------------------------------------------------------------------------------------------
-- (14.5) The safety net, after the 14.0 reports (group A of the 14.5 plan):
--   * errors grouped: the same error from three places is one line with its count and its places (idea 16);
--   * the chat line for an error says what happened in plain words first, the technical text after it (idea 19);
--   * a feature that errors three times in a session stops itself, with one line, until /fgui revive (idea 25);
--   * an opt-in count of sessions with no error, kept on this computer only (idea 12);
--   * the bank, mail, merchant and auction windows checked once each the first time each is opened (idea 13);
--   * a skin pass on a game window that failed is tried once more out of a fight (idea 17).
-- ns:Guard and ns:Safe (CallbackGuards.lua) call ns.NoteFeatureError for each error they catch.
------------------------------------------------------------------------------------------
ns.FEATURE_STOP_AFTER = 3              -- errors from one feature in one session before it stops itself
local GROUPS_MAX = 100

local function Tr(s) return ns.Tr and ns:Tr(s) or s end
local function Plain(v) return not ns:IsSecret(v) and v ~= nil end

-- An error's message cut to the add-on's own file ("Tooltip.lua:12: attempt to ..."), and its group key: the same with
-- every other number made "#", so "got 12" and "got 13" from one line are one error.
function ns.ErrorText(err)
    if not Plain(err) then return "<hidden>" end
    local ok, s = pcall(tostring, err)
    if not ok or type(s) ~= "string" then return "<unreadable error>" end
    s = s:sub(1, 2048)
    s = s:gsub("^[^\n]-([%w_]+%.lua:%d+:)", "%1")
    return s
end
function ns.ErrorGroupKey(err)
    local s = ns.ErrorText(err)
    local head, rest = s:match("^([%w_]+%.lua:%d+:)(.*)$")
    if head then return head .. rest:gsub("%d+", "#") end
    return (s:gsub("%d+", "#"))
end

ns.errorGroups = { list = {}, byKey = {}, total = 0 }
ns.featureErrors = {}
function ns.NoteErrorGroup(label, err, owner)
    local g = ns.errorGroups
    g.total = g.total + 1
    local key = ns.ErrorGroupKey(err)
    local e = g.byKey[key]
    if not e then
        if #g.list >= GROUPS_MAX then return nil end
        e = { key = key, msg = ns.ErrorText(err), count = 0, places = {}, placeList = {}, owner = owner }
        g.byKey[key] = e
        g.list[#g.list + 1] = e
    end
    e.count = e.count + 1
    label = tostring(label or "?")
    if not e.places[label] and #e.placeList < 64 then e.places[label] = true; e.placeList[#e.placeList + 1] = label end
    return e
end

-- Every error ns:Guard and ns:Safe catch. `owner` is the feature that was starting when the wrapper was made.
function ns.NoteFeatureError(owner, label, err, off)
    ns.NoteErrorGroup(label, err, owner)
    if ns.SessionNoteError then ns.SessionNoteError() end
    if type(owner) ~= "string" then return false end
    if off and ns.StopLogNote and ns.initializationFailures and ns.initializationFailures[owner] then pcall(ns.StopLogNote, owner, err, "start") end   -- (15.5) kept a week: /fgui stopped
    local n = (ns.featureErrors[owner] or 0) + 1
    ns.featureErrors[owner] = n
    local stopped = ns.featureStopped
    if n >= ns.FEATURE_STOP_AFTER and type(stopped) == "table" and not stopped[owner] then
        stopped[owner] = true
        if ns.StopLogNote then pcall(ns.StopLogNote, owner, err, "errors") end     -- (15.5) kept a week: /fgui stopped
        ns:PrintRaw("|cffff4444" .. format(Tr("%s stopped itself after %d errors this session."), owner, n) .. "|r "
            .. format(Tr("/fgui revive %s turns it back on."), owner))
        return true
    end
    return false
end

-- /fgui revive [feature]: one stopped feature back on (its count starts again), or the list of stopped ones.
function ns:ReviveFeature(key)
    local stopped = ns.featureStopped or {}
    if type(key) ~= "string" or not stopped[key] or (ns.initializationFailures and ns.initializationFailures[key]) then return false end
    stopped[key] = nil
    ns.featureErrors[key] = 0
    if ns.ResetFeatureCallbacks then ns.ResetFeatureCallbacks(key) end
    return true
end
function ns.StoppedFeatures()
    local out = {}
    for k in pairs(ns.featureStopped or {}) do out[#out + 1] = k end
    table.sort(out)
    return out
end
function ns:ReviveCommand(text)
    local key = ns.Trim and ns.Trim(text or "") or tostring(text or "")
    local list = ns.StoppedFeatures()
    if key ~= "" and ns.initializationFailures and ns.initializationFailures[key] then
        ns:PrintRaw(Tr("Unavailable") .. " — " .. Tr("Reload UI"))
        return false
    end
    if key ~= "" and ns:ReviveFeature(key) then
        ns:Print("%s is back on. If it goes wrong again, /fgui report gives a report to send.", key)
        return true
    end
    if #list == 0 then ns:Print("No feature has stopped itself this session."); return false end
    if key ~= "" and key:lower() ~= "all" then ns:Print("%s has not stopped. Stopped this session: %s.", key, table.concat(list, ", ")); return false end
    if key:lower() == "all" then
        local revived = {}
        for _, k in ipairs(list) do if ns:ReviveFeature(k) then revived[#revived + 1] = k end end
        if #revived == 0 then ns:Print("Unavailable"); return false end
        ns:Print("Back on: %s.", table.concat(revived, ", "))
        return true
    end
    ns:Print("Stopped this session after errors: %s. /fgui revive <name> turns one back on; /fgui revive all, every one.", table.concat(list, ", "))
    return false
end

-- The chat line for a caught error (idea 19): plain words first, then the technical text, dimmed and cut short.
-- (The whole text is kept: /fgui errors and Report a problem show it.)
function ns.FriendlyError(label, err, off)
    local text = ns.ErrorText(err)
    if #text > 160 then text = text:sub(1, 157) .. "..." end
    local first = off and Tr("%s ran into a problem and is off until you reload.")
                  or Tr("%s ran into a problem; the rest carries on.")
    return "|cffff4444" .. format(first, tostring(label)) .. "|r |cff9d9d9d(" .. text .. "; " .. Tr("/fgui errors for more") .. ")|r"
end

-- The groups, the most frequent first, with what ns.errors holds that no guard counted (a folder that did not load...).
function ns.ErrorGroups()
    local out = {}
    for i, e in ipairs(ns.errorGroups.list) do out[i] = e end
    local seen = {}
    for _, e in ipairs(out) do seen[e.key] = true end
    for _, line in ipairs(ns.errors or {}) do
        local part, msg = "add-on", tostring(line)
        if ns.CrashPartOf then part, msg = ns.CrashPartOf(line) end
        part = tostring(part):gsub(" %(switched off%)$", "")
        local key = ns.ErrorGroupKey(msg)
        if not seen[key] then
            seen[key] = true
            out[#out + 1] = { key = key, msg = ns.ErrorText(msg), count = 1, places = { [part] = true }, placeList = { part } }
        end
    end
    table.sort(out, function(a, b) if a.count ~= b.count then return a.count > b.count end return a.key < b.key end)
    return out
end
function ns.ErrorGroupLines(limit)
    local out = {}
    for i, e in ipairs(ns.ErrorGroups()) do
        if limit and i > limit then out[#out + 1] = "  ... and more: /fgui errors"; break end
        out[#out + 1] = format("  %4d x  %s   (from %d %s: %s)", e.count, e.msg, #e.placeList, #e.placeList == 1 and "place" or "places",
            table.concat(e.placeList, ", ", 1, math.min(#e.placeList, 4)) .. (#e.placeList > 4 and ", ..." or ""))
    end
    local stopped = ns.StoppedFeatures()
    if #stopped > 0 then out[#out + 1] = "  Stopped after " .. ns.FEATURE_STOP_AFTER .. " errors (/fgui revive): " .. table.concat(stopped, ", ") end
    return out
end
-- /fgui errors: each group on a line in plain words; pointing at one unfolds the technical text.
function ns:ShowErrorGroups()
    local lines = {}
    for _, e in ipairs(ns.ErrorGroups()) do
        local where = e.placeList[1] or "?"
        lines[#lines + 1] = { left = format(Tr("%s ran into a problem"), where) .. (#e.placeList > 1 and format(ns:TrN(#e.placeList - 1, " (and %d more place)", " (and %d more places)"), #e.placeList - 1) or ""),
            right = "x" .. e.count, tip = { Tr("What happened"), e.msg, Tr("From") .. ": " .. table.concat(e.placeList, ", ") } }
    end
    for _, k in ipairs(ns.StoppedFeatures()) do
        if ns.initializationFailures and ns.initializationFailures[k] then
            local status = ns.startupStatus and ns.startupStatus[k]
            local tip = { Tr("Reload UI") }
            if status and status.dependency then tip[#tip + 1] = "Dependency: " .. status.dependency end
            if status and status.cleanupFailures then tip[#tip + 1] = "Cleanup failures: " .. status.cleanupFailures end
            lines[#lines + 1] = { left = k, right = Tr("Reload UI"), tone = "warn", tip = tip }
        else
            lines[#lines + 1] = { left = format(Tr("%s stopped itself: click to turn it back on"), k), action = true, click = function() ns:ReviveCommand(k) end }
        end
    end
    if #lines == 0 then lines[1] = { left = Tr("No errors this session."), tone = "dim" } end
    local w
    if ns.SafeModeLine and (#ns.ErrorGroups() > 0 or #ns.StoppedFeatures() > 0) then     -- (15.5) a way back, when something went wrong
        lines[#lines + 1] = ns.SafeModeLine(function() if w and w.SetLines then w:SetLines(lines) end end)
    end
    w = ns:ShowList("ErrorGroups", "Errors this session", lines, "Point at a line for the technical text. /fgui report gives everything to send.", 560, 380)
    return w
end

------------------------------------------------------------------------------------------
-- Sessions with no error (idea 12): off unless Count error-free sessions is on (Help and problems). Kept with your
-- settings on this computer only, never sent; turning it off forgets the count. A session ends at a logout or a
-- reload; one that never ended (the game closed or crashed) is counted apart, not as one with errors.
------------------------------------------------------------------------------------------
local function SessionsOn() return type(ns.db) == "table" and ns.db.crashFreeCount == true and type(ns.root) == "table" end
local function Now() local ok, t = pcall(time); return (ok and type(t) == "number") and t or 0 end
function ns.SessionsLogin()
    if not ns.db and ns.InitDB then pcall(ns.InitDB, ns) end
    if not SessionsOn() then if type(ns.root) == "table" then ns.root.safetySessions = nil end return nil end
    local s = ns.root.safetySessions
    if type(s) ~= "table" then s = { total = 0, clean = 0, unended = 0, since = Now() }; ns.root.safetySessions = s end
    local last = s.now
    if type(last) == "table" then
        if last.ended then
            s.total = (tonumber(s.total) or 0) + 1
            if (tonumber(last.errors) or 0) == 0 then s.clean = (tonumber(s.clean) or 0) + 1 end
            if ns.SessionsCountVersion then pcall(ns.SessionsCountVersion, s, last) end   -- (15.0) and per version (Reliability15.lua)
        else
            s.unended = (tonumber(s.unended) or 0) + 1
        end
    end
    s.now = { errors = 0, at = Now(), v = type(ns.version) == "string" and ns.version or nil }
    return s
end
function ns.SessionNoteError()
    if not SessionsOn() then return end
    local s = ns.root.safetySessions
    if type(s) == "table" and type(s.now) == "table" then s.now.errors = (tonumber(s.now.errors) or 0) + 1 end
end
function ns.SessionsLogout()
    if not SessionsOn() then return end
    local s = ns.root.safetySessions
    if type(s) ~= "table" or type(s.now) ~= "table" then return end
    if #(ns.errors or {}) > (tonumber(s.now.errors) or 0) then s.now.errors = #ns.errors end
    s.now.ended = true
end
function ns.SessionLine()
    if not SessionsOn() then return "Error-free sessions: not counted (Help and problems: Count error-free sessions)." end
    local s = ns.root.safetySessions
    if type(s) ~= "table" then return "Error-free sessions: counting from the next login." end
    local total, clean = tonumber(s.total) or 0, tonumber(s.clean) or 0
    local now = type(s.now) == "table" and (tonumber(s.now.errors) or 0) or 0
    local line = total == 0 and "Error-free sessions: none finished yet since counting began."
        or format("Error-free sessions: %d of %d (%d%%).", clean, total, math.floor(clean * 100 / total + 0.5))
    if (tonumber(s.unended) or 0) > 0 then line = line .. format(" %d ended without a logout or reload (not counted).", s.unended) end
    return line .. (now == 0 and " This session: no errors so far." or format(now == 1 and " This session: %d error so far." or " This session: %d errors so far.", now))
end

------------------------------------------------------------------------------------------
-- The windows checked when first opened (idea 13): a short moment after the bank, the mailbox, a merchant or the
-- auction house opens, once each per session and never in a fight, did any error come, did the game refuse
-- anything, and is the window styled when Restyled windows is on. /fgui selftest and the self-check list the result.
------------------------------------------------------------------------------------------
ns.WINDOW_CHECKS = {
    { kind = "bank", event = "BANKFRAME_OPENED", frame = "BankFrame", label = "Bank" },
    { kind = "mail", event = "MAIL_SHOW", frame = "MailFrame", label = "Mailbox" },
    { kind = "merchant", event = "MERCHANT_SHOW", frame = "MerchantFrame", label = "Merchant" },
    { kind = "auction", event = "AUCTION_HOUSE_SHOW", frame = "AuctionHouseFrame", label = "Auction house" },
}
ns.windowChecks = {}
local function ErrorTotal() return (ns.errorGroups.total or 0) + #(ns.errors or {}) end
local function BlockedTotal() return type(ns.blocked) == "table" and tonumber(ns.blocked.total) or 0 end
-- What was seen, as one result: { ok, why }. `before` is { errors, blocked } at the open.
function ns.WindowCheckResult(def, before)
    local problems = {}
    local errs = ErrorTotal() - (before.errors or 0)
    if errs > 0 then
        local first = ns.ErrorGroups()[1]
        problems[#problems + 1] = format(errs == 1 and "%d error while it opened%s" or "%d errors while it opened%s", errs, first and (": " .. first.msg) or "")
    end
    local refused = BlockedTotal() - (before.blocked or 0)
    if refused > 0 then problems[#problems + 1] = format(refused == 1 and "the game refused %d action (/fgui blocked)" or "the game refused %d actions (/fgui blocked)", refused) end
    local f = _G[def.frame]
    if type(f) == "table" and ns:Usable(f) and ns.loaded and ns.loaded.windows and ns.db and ns.db.windows ~= false then
        local shown = ns.SafeBool and ns.SafeBool(f, "IsShown")
        if shown and rawget(f, "suiWindow") ~= true then problems[#problems + 1] = "the window is not styled" end
    end
    return #problems == 0, #problems > 0 and table.concat(problems, "; ") or nil
end
local pending = {}
local function Check(def)
    local before = pending[def.kind]
    pending[def.kind] = nil
    if not before then return end
    local ok, combat = pcall(InCombatLockdown)
    if not ok or ns:IsSecret(combat) or combat then return end      -- (a fight: tried again the next time it opens)
    local good, why = ns.WindowCheckResult(def, before)
    ns.windowChecks[def.kind] = { ok = good, why = why, at = Now() }
end
function ns.WindowCheckOpened(kind)
    for _, def in ipairs(ns.WINDOW_CHECKS) do
        if def.kind == kind and not ns.windowChecks[kind] and not pending[kind] then
            pending[kind] = { errors = ErrorTotal(), blocked = BlockedTotal() }
            if ns.After then ns:After(2, function() pcall(Check, def) end) end
            return true
        end
    end
    return false
end
ns.WindowCheckNow = function(kind) for _, def in ipairs(ns.WINDOW_CHECKS) do if def.kind == kind then return Check(def) end end end
-- The steps /fgui selftest adds: one per window, failing only on a check that found something.
function ns.WindowCheckSteps()
    local steps = {}
    for _, def in ipairs(ns.WINDOW_CHECKS) do
        local r = ns.windowChecks[def.kind]
        local name = format(Tr("Window when opened: %s"), Tr(def.label)) .. (r and "" or (" (" .. Tr("not opened yet this session") .. ")"))
        steps[#steps + 1] = { name = name, fn = function() if r and not r.ok then error(r.why or "a problem", 0) end end }
    end
    return steps
end
function ns.WindowCheckLine()
    local parts = {}
    for _, def in ipairs(ns.WINDOW_CHECKS) do
        local r = ns.windowChecks[def.kind]
        parts[#parts + 1] = def.kind .. " " .. (r and (r.ok and "ok" or ("PROBLEM: " .. tostring(r.why))) or "not opened yet")
    end
    return "Windows checked when first opened: " .. table.concat(parts, "; ")
end

------------------------------------------------------------------------------------------
-- A skin pass on a game window that failed (idea 17) is tried once more: as soon as a fight is over, or in a moment
-- when there is none, so a window is not left half styled. Each failure is tried again once only.
------------------------------------------------------------------------------------------
ns.skinRetries = {}
local retrySeq = 0
function ns.SkinRetry(label, fn, err)
    if type(fn) ~= "function" or #ns.skinRetries >= 40 then return false end
    local r = { label = tostring(label or "a window"), err = ns.ErrorText(err), state = "waiting" }
    ns.skinRetries[#ns.skinRetries + 1] = r
    local function Again()
        local ok, e = pcall(fn)
        r.state = ok and "styled on the second try" or ("failed again: " .. ns.ErrorText(e))
    end
    retrySeq = retrySeq + 1
    if not (ns.AfterFight and ns:AfterFight("Skin retry " .. retrySeq, Again, true)) and ns.After then ns:After(1, Again) end
    return true
end
-- Run a skin step; on an error, queue it once for later. True when it ran clean now.
function ns.SkinStep(label, fn, ...)
    local ok, err = pcall(fn, ...)
    if ok then return true end
    local args, n = { ... }, select("#", ...)
    ns.SkinRetry(label, function() return fn(unpack(args, 1, n)) end, err)
    return false, err
end
function ns.SkinRetryLines()
    local out = {}
    for _, r in ipairs(ns.skinRetries) do out[#out + 1] = format("  %s: %s (first: %s)", r.label, r.state, r.err) end
    return out
end

------------------------------------------------------------------------------------------
-- /fgui support taint (and /fgui taint): our writes to the game's tables since login, and our hooks (TaintLedger.lua).
-- /fgui support status: the lines below, then the module health it always gave.
------------------------------------------------------------------------------------------
function ns:ShowGameWrites()
    local out = {}
    for _, l in ipairs(ns.GameWriteLines and ns.GameWriteLines() or {}) do out[#out + 1] = l end
    out[#out + 1] = ""
    for _, l in ipairs(ns.GameHookLines and ns.GameHookLines() or {}) do out[#out + 1] = l end
    if ns.ShowTextWindow then ns:ShowTextWindow("Writes to the game's tables", table.concat(out, "\n")) end
    return out
end
function ns.SafetyStatusLines()
    local stopped = ns.StoppedFeatures()
    local out = { ns.SessionLine(),
        format(#ns.ErrorGroups() == 1 and "Errors this session: %d in %d group." or "Errors this session: %d in %d groups.", ns.errorGroups.total + 0, #ns.ErrorGroups()) .. (#stopped > 0 and (" Stopped: " .. table.concat(stopped, ", ") .. " (/fgui revive).") or ""),
        format(#ns.gameWrites.list == 1 and "Writes to the game's tables: %d place (/fgui support taint)." or "Writes to the game's tables: %d places (/fgui support taint).", #ns.gameWrites.list),
        ns.WindowCheckLine() }
    return out
end
function ns:PrintSafetyStatus()
    for _, l in ipairs(ns.SafetyStatusLines()) do ns:PrintRaw(l) end          -- (data lines, in English like the report)
end

if ns.AddReportSection then
    ns.AddReportSection("safety", function()
        local out = { "SAFETY (14.5)", "  " .. ns.SessionLine(), "  " .. ns.WindowCheckLine() }
        local retries = ns.SkinRetryLines()
        if #retries > 0 then out[#out + 1] = "  Window styling tried again:"; for _, l in ipairs(retries) do out[#out + 1] = "  " .. l end end
        for _, l in ipairs(ns.GameWriteLines()) do out[#out + 1] = "  " .. l end
        for _, l in ipairs(ns.GameHookLines()) do out[#out + 1] = "  " .. l end
        return out
    end)
end

do
    local f = CreateFrame("Frame")
    local byEvent = {}
    for _, def in ipairs(ns.WINDOW_CHECKS) do byEvent[def.event] = def.kind; pcall(f.RegisterEvent, f, def.event) end
    pcall(f.RegisterEvent, f, "PLAYER_LOGIN")
    pcall(f.RegisterEvent, f, "PLAYER_LOGOUT")
    f:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_LOGIN" then pcall(ns.SessionsLogin)
        elseif event == "PLAYER_LOGOUT" then pcall(ns.SessionsLogout)
        elseif byEvent[event] then pcall(ns.WindowCheckOpened, byEvent[event]) end
    end)
end
