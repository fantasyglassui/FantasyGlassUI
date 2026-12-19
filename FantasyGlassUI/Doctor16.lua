local _, ns = ...

------------------------------------------------------------------------------------------
-- (16.0, batch A) Reliability:
--   /fgui doctor      the self-check, the version check and the conflict check in one go, and what to do, in order:
--                     the most pressing first. Nothing is changed: each fix is a thing to do or a command to type.
--   dataSizeWatch16   (off as it comes) a line when one part of the saved data grows past a size you set
--                     (dataSizeLimit16, in MB), with [Tidy up], which lists old records and removes them only when
--                     you confirm (/fgui data tidy). Measured once a session, out of a fight, in small slices.
------------------------------------------------------------------------------------------
local format, type, ipairs, pairs, pcall, tostring = format, type, ipairs, pairs, pcall, tostring
local function Tr(s) return ns:Tr(s) end

-- The facts the doctor reads (each read guarded; a missing piece is left out).
function ns.DoctorFacts16()
    local f = { failed = {}, stepped = {}, clashes = {}, healthOff = {}, packs = {} }
    f.safeMode = ns.safeMode and true or false
    f.safeNext = (type(ns.root) == "table" and ns.root.safeMode and not ns.safeMode) and true or false
    for k in pairs(ns.healthOff or {}) do if type(k) == "string" then f.healthOff[#f.healthOff + 1] = k end end
    table.sort(f.healthOff)
    for k in pairs(ns.initializationFailures or {}) do if type(k) == "string" then f.failed[#f.failed + 1] = k end end
    table.sort(f.failed)
    if ns.SelfTestNotRunning then
        local ok, s = pcall(ns.SelfTestNotRunning)
        if ok and type(s) == "string" and s ~= "" then f.notRunning = (s:gsub("^not running: ", "")) end
    end
    for key, addon in pairs(ns.steppedAside or {}) do
        if type(key) == "string" and type(addon) == "string" then f.stepped[#f.stepped + 1] = { key = key, addon = addon } end
    end
    table.sort(f.stepped, function(a, b) return a.key < b.key end)
    if ns.SettingClashes then
        local ok, found = pcall(ns.SettingClashes, ns.db)
        if ok and type(found) == "table" then
            for _, c in ipairs(found) do if type(c) == "table" and not c.note then f.clashes[#f.clashes + 1] = c end end
        end
    end
    f.errors = math.max(#(ns.errors or {}), (ns.errorGroups and tonumber(ns.errorGroups.total)) or 0)
    if ns.AddonMissing then
        f.optionsMissing = ns:AddonMissing("FantasyGlassUI_Options") and true or false
        f.localesMissing = ns:AddonMissing("FantasyGlassUI_Locales") and true or false
    end
    if ns.PackVersionProblems16 and ns.PackStatuses16 then f.packs = ns.PackVersionProblems16(ns.version, ns.PackStatuses16()) end
    return f
end

-- What to do, in order (pure, given the facts): { text } translated, the most pressing first.
function ns.DoctorFixes16(f, checkMissing)
    local out = {}
    local function Add(text) out[#out + 1] = text end
    if type(f) ~= "table" then return out end
    if f.safeMode then Add(Tr("Safe mode is on: switch off what went wrong in /fgui, then type /fgui safe to leave it.")) end
    if f.safeNext then Add(Tr("Safe mode is set for the next start: type /reload, or /fgui safe off to cancel it.")) end
    if f.optionsMissing then Add(Tr("The settings folder, FantasyGlassUI_Options, is missing: install the add-on again.")) end
    if f.localesMissing then Add(Tr("The translations folder, FantasyGlassUI_Locales, is missing: install the add-on again.")) end
    for _, problem in ipairs(f.packs or {}) do
        if ns.PackVersionText16 then Add(ns.PackVersionText16(problem, ns.version)) end
    end
    if #(f.healthOff or {}) > 0 then
        Add(format(Tr("Left off after the game's update: %s. Update Fantasy Glass UI when a new version is out; /fgui health says why."), table.concat(f.healthOff, ", ")))
    end
    if #(f.failed or {}) > 0 then
        Add(format(Tr("Could not start: %s. /fgui errors shows why; switch it off in /fgui and type /reload if it keeps failing."), table.concat(f.failed, ", ")))
    end
    if type(f.notRunning) == "string" and f.notRunning ~= "" then
        Add(format(Tr("Switched on but not running yet: %s. Type /reload to start them."), f.notRunning))
    end
    for _, s in ipairs(f.stepped or {}) do
        local name = ns.SettingRowName and ns.SettingRowName(s.key) or s.key
        Add(format(Tr("%s is left to %s, which does the same job. Switch one of them off, or type /fgui conflicts off to run both."), name, s.addon))
    end
    for _, c in ipairs(f.clashes or {}) do
        if type(c.text) == "string" then Add(c.text .. " " .. Tr("(/fgui settingcheck opens it)")) end
    end
    if type(checkMissing) == "number" and checkMissing > 0 then
        Add(format(Tr("The self-check found %d missing pieces: /fgui check lists them."), checkMissing))
    end
    if type(f.errors) == "number" and f.errors > 0 then
        Add(format(Tr("%d errors this session: /fgui errors lists them, and Report a problem gathers them to send."), f.errors))
    end
    return out
end

-- How many lines of the self-check say something is missing.
function ns.DoctorCountMissing16(lines)
    local n = 0
    for _, line in ipairs(type(lines) == "table" and lines or {}) do
        if type(line) == "string" and (line:find("MISSING", 1, true) or line:find("NOT LOADING", 1, true)) then n = n + 1 end
    end
    return n
end

function ns:Doctor16()
    if ns.Yes and ns.Yes(InCombatLockdown()) then ns:Print("Not during a fight."); return nil end
    local missing = 0
    if ns.LoadOptions and ns:LoadOptions() and ns.SelfCheck then
        local ok, lines = pcall(ns.SelfCheck, ns, true)
        if ok then missing = ns.DoctorCountMissing16(lines) end
    end
    local fixes = ns.DoctorFixes16(ns.DoctorFacts16(), missing)
    if #fixes == 0 then
        ns:Print("Doctor: the self-check, the version check and the conflict check found nothing to fix.")
        return fixes
    end
    ns:Print("Doctor: %d things to fix, the most pressing first:", #fixes)
    for i, text in ipairs(fixes) do ns:PrintRaw(format("%d. %s", i, text)) end
    return fixes
end

------------------------------------------------------------------------------------------
-- Saved-data size watch (idea 14)
------------------------------------------------------------------------------------------
ns.DATA_WATCH_LINK16 = "addon:FantasyGlassUITidy16:open"
ns.DATA_WATCH_DELAY16 = 45
-- The parts over the limit (pure): { { id, label, bytes } }, biggest first.
function ns.DataOverLimit16(sizes, limitMB)
    local out = {}
    local limit = (tonumber(limitMB) or 5) * 1048576
    if type(sizes) ~= "table" or limit <= 0 then return out end
    for _, p in ipairs(ns.DATA_PARTS or {}) do
        local b = sizes[p.id]
        if type(b) == "number" and b > limit then out[#out + 1] = { id = p.id, label = p.label, bytes = b } end
    end
    table.sort(out, function(a, b) return a.bytes > b.bytes end)
    return out
end
function ns.DataWatchText16(over, limitMB)
    return format(Tr("Saved data: %s keeps %s, over your limit of %d MB."), Tr(over.label), ns.DataSizeText and ns.DataSizeText(over.bytes) or tostring(over.bytes),
        tonumber(limitMB) or 5) .. "  |cff9aa4b4|H" .. ns.DATA_WATCH_LINK16 .. "|h[" .. Tr("Tidy up") .. "]|h|r"
end
local told = {}
function ns:DataWatchReport16(sizes)
    local limit = type(ns.db) == "table" and tonumber(ns.db.dataSizeLimit16) or 5
    local n = 0
    for _, over in ipairs(ns.DataOverLimit16(sizes, limit)) do
        if not told[over.id] then
            told[over.id] = true
            ns:PrintRaw(ns.DataWatchText16(over, limit))
            n = n + 1
        end
    end
    return n
end
function ns.DataWatchReset16() told = {} end      -- (the tests: a new session)
function ns.DataWatchLink16(link)
    if link ~= ns.DATA_WATCH_LINK16 then return false end
    if ns.Yes and ns.Yes(InCombatLockdown()) then ns:Print("Not during a fight."); return true end
    if ns.DataCommand then ns:DataCommand("tidy") end     -- (it lists, and removes nothing until you click twice)
    return true
end
function ns:DataWatchRun16()
    if not (type(ns.db) == "table" and ns.db.dataSizeWatch16) then return false end
    if ns.Yes and ns.Yes(InCombatLockdown()) then
        if ns.AfterFight then ns:AfterFight("DataWatch16", function() ns:DataWatchRun16() end, true) end
        return false
    end
    if not (ns.GoldJob and ns.DataSizes) then return false end
    ns.GoldJob(function()
        local sizes = ns.DataSizes(ns.root)
        ns:DataWatchReport16(sizes)
    end, "data size watch")
    return true
end
ns:NewModule("dataSizeWatch16", function()
    local function OnLink(link) if type(link) == "string" and not ns:IsSecret(link) then ns.DataWatchLink16(link) end end
    if type(SetItemRef) == "function" and ns.SecureHook then
        ns:SecureHook("Saved data watch", nil, "SetItemRef", OnLink)
    elseif EventRegistry and EventRegistry.RegisterCallback then
        pcall(EventRegistry.RegisterCallback, EventRegistry, "SetItemRef", function(_, link) OnLink(link) end, ns.DATA_PARTS)
    end
    ns:After(ns.DATA_WATCH_DELAY16, function() pcall(ns.DataWatchRun16, ns) end)
end)

if type(ns.toolCommands) == "table" then
    ns.toolCommands.doctor = function() return ns:Doctor16() end
end
if type(ns.toolCommands) == "table" then
    ns.toolCommands.changed = function() if ns:LoadOptions() and ns.ShowCompareDefaults16 then return ns:ShowCompareDefaults16() end end
end
