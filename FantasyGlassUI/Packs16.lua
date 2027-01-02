local _, ns = ...

------------------------------------------------------------------------------------------
-- (16.0, batch A) The optional packs, from the core: Planner, Gold, Analytics and Workbench.
--   /fgui packs        the pack manager: each pack, installed or not, its version, what it adds, where to get it
--                      (a link to copy), and a way to switch an installed one off (or on) from the next login.
--   packVersionLine16  (off as it comes) one line at login when a pack's version is not the core's, once per pair.
--   ns.PackSearchHits16  the settings search finds the switches of packs that are not there, and names the pack.
--   ns.PackPicks16       the setup suggests the packs that fit how you play (text and links only).
--   Report a problem     the theme, the packs and their versions, and the last five settings changed.
--   /fgui perf packs     the time and memory at login: the core, then each pack.
-- Nothing here downloads, installs or loads a pack. Switching one off or on writes the game's AddOns list for the
-- next login only (C_AddOns.DisableAddOn / EnableAddOn); the player types /reload.
------------------------------------------------------------------------------------------
local format, type, ipairs, pairs, pcall, tostring, tonumber = format, type, ipairs, pairs, pcall, tostring, tonumber

local function Tr(s) return ns:Tr(s) end
local function Plain(v) return not ns:IsSecret(v) end

ns.PACKS16 = {
    { id = "planner", addon = "FantasyGlassUI_Planner", label = "Planner",
      what = "The quest route planner: levelling routes, the guide's travel steps and the planner window.",
      link = "https://www.curseforge.com/wow/addons/fantasy-glass-ui-planner",
      keys = { "questGuide", "minimapPlanner", "shareRoute", "followLeaderRoute" },
      words = { "planner", "route", "levelling", "leveling", "quest guide" } },
    { id = "gold", addon = "FantasyGlassUI_Gold", label = "Gold",
      what = "Ways to make gold: auction house hints, crafting and farming ideas, and the gold window.",
      link = "https://www.curseforge.com/wow/addons/fantasy-glass-ui-gold",
      keys = { "minimapGold" },
      words = { "gold", "auction", "crafting", "farming ideas", "make gold" } },
    { id = "analytics", addon = "FantasyGlassUI_Analytics", label = "Analytics",
      what = "Fight history, farming sessions, the gold ledger, lifetime stats, wipe review, the weekly recap and the login briefing.",
      link = "https://www.curseforge.com/wow/addons/fantasy-glass-ui-analytics",
      keys = { "fightLog", "fightDetails", "goldActivity", "goldLedger", "farming", "lifetimeStats", "wipeReview", "weeklyRecap", "loginBriefing", "milestones", "interruptLine" },
      words = { "fight history", "ledger", "lifetime", "recap", "briefing", "wipe" } },
    { id = "workbench", addon = "FantasyGlassUI_Workbench", label = "Workbench",
      what = "Nexus planning, marketplace codes and older combat review.",
      link = "https://www.curseforge.com/wow/addons/fantasy-glass-ui-workbench",
      keys = {},
      words = { "workbench", "nexus", "marketplace", "market codes" } },
}
function ns.PackByID16(id)
    for _, p in ipairs(ns.PACKS16) do if p.id == id or p.addon == id then return p end end
    return nil
end

-- What the game says about a pack: { installed = true/false/nil (nil: the game would not say), loaded, enabled
-- (true/false/nil), version, pending = "on"/"off" (switched here this session, for the next login) }.
local pendingState = {}
local function Ask(fn, ...)
    if type(fn) ~= "function" then return false end
    return pcall(fn, ...)
end
function ns.PackStatus16(p, api)
    api = api or C_AddOns
    local s = { installed = nil }
    if type(p) ~= "table" or type(api) ~= "table" then return s end
    local ok, exists = Ask(api.DoesAddOnExist, p.addon)
    if ok and Plain(exists) and type(exists) == "boolean" then s.installed = exists end
    local okI, _, _, _, loadable, reason = Ask(api.GetAddOnInfo, p.addon)
    if okI and Plain(reason) and Plain(loadable) then
        if reason == "MISSING" then s.installed = false
        elseif s.installed == nil and (reason ~= nil or loadable ~= nil) then s.installed = true end
        if reason == "DISABLED" then s.enabled = false
        elseif loadable == true then s.enabled = true end
    end
    local okL, loaded = Ask(api.IsAddOnLoaded, p.addon)
    if okL and Plain(loaded) and loaded == true then s.loaded, s.installed = true, true; if s.enabled == nil then s.enabled = true end end
    if s.enabled == nil and s.installed then
        local who = nil
        if type(UnitName) == "function" then local okN, n = pcall(UnitName, "player"); if okN and Plain(n) and type(n) == "string" then who = n end end
        local okE, state = Ask(api.GetAddOnEnableState, p.addon, who)
        if okE and Plain(state) and type(state) == "number" then s.enabled = state > 0 end
    end
    if s.installed then
        local okV, v = Ask(api.GetAddOnMetadata, p.addon, "Version")
        if okV and Plain(v) and type(v) == "string" and v ~= "" and #v < 40 then s.version = v end
    end
    s.pending = pendingState[p.addon]
    return s
end

-- "15.7.1" against "15.10": -1, 0 or 1 (nil when either is not a version).
function ns.PackVersionCompare16(a, b)
    if type(a) ~= "string" or type(b) ~= "string" then return nil end
    local pa, pb = {}, {}
    for n in a:gmatch("%d+") do pa[#pa + 1] = tonumber(n) end
    for n in b:gmatch("%d+") do pb[#pb + 1] = tonumber(n) end
    if #pa == 0 or #pb == 0 then return nil end
    for i = 1, math.max(#pa, #pb) do
        local x, y = pa[i] or 0, pb[i] or 0
        if x < y then return -1 elseif x > y then return 1 end
    end
    return 0
end

-- The packs whose version is not the core's: { { pack, version, older = "pack" or "core" } } (pure, given statuses).
function ns.PackVersionProblems16(core, statuses)
    local out = {}
    for _, p in ipairs(ns.PACKS16) do
        local s = statuses and statuses[p.id]
        if type(s) == "table" and s.installed and type(s.version) == "string" and s.version ~= core then
            local c = ns.PackVersionCompare16(s.version, core)
            if c ~= nil and c ~= 0 then out[#out + 1] = { pack = p, version = s.version, older = (c < 0) and "pack" or "core" } end
        end
    end
    return out
end
function ns.PackStatuses16(api)
    local out = {}
    for _, p in ipairs(ns.PACKS16) do out[p.id] = ns.PackStatus16(p, api) end
    return out
end

-- The line for one problem (translated).
function ns.PackVersionText16(problem, core)
    local name = Tr(problem.pack.label)
    if problem.older == "pack" then
        return format(Tr("The %s pack is version %s and the core is %s: update the %s pack."), name, problem.version, tostring(core), name)
    end
    return format(Tr("The %s pack is version %s and the core is %s: update Fantasy Glass UI (the core)."), name, problem.version, tostring(core))
end

-- (idea 2) At login, once for each pair of versions: one plain line per pack that does not match.
function ns:PackVersionLine16(root)
    root = root or ns.root
    if type(root) ~= "table" then return 0 end
    root.packVersionTold16 = type(root.packVersionTold16) == "table" and root.packVersionTold16 or {}
    local n = 0
    for _, problem in ipairs(ns.PackVersionProblems16(ns.version, ns.PackStatuses16())) do
        local pair = problem.pack.addon .. ":" .. problem.version .. ">" .. tostring(ns.version)
        if not root.packVersionTold16[pair] then
            root.packVersionTold16[pair] = true
            ns:PrintRaw(ns.PackVersionText16(problem, ns.version))
            n = n + 1
        end
    end
    return n
end
ns:NewModule("packVersionLine16", function()
    ns:After(6, function() pcall(ns.PackVersionLine16, ns) end)
end)

-- (idea 5) Switch an installed pack off or on from the next login. Returns true when the game took it.
function ns:SetPackEnabled16(id, on, api)
    api = api or C_AddOns
    local p = ns.PackByID16(id)
    if not p or type(api) ~= "table" then return false end
    local fn = on and api.EnableAddOn or api.DisableAddOn
    if type(fn) ~= "function" then
        ns:Print("This game client cannot switch add-ons from here. Use the AddOns button on the character screen.")
        return false
    end
    local ok, result = pcall(fn, p.addon)
    if not ok and type(UnitName) == "function" then                 -- (an older form wants the character too)
        local okN, who = pcall(UnitName, "player")
        if okN and Plain(who) and type(who) == "string" then ok, result = pcall(fn, p.addon, who) end
    end
    if not ok or not Plain(result) or result == false then
        ns:Print("The game would not switch %s. Use the AddOns button on the character screen.", Tr(p.label))
        return false
    end
    if type(api.SaveAddOns) == "function" then pcall(api.SaveAddOns) end
    pendingState[p.addon] = on and "on" or "off"
    if on then
        ns:Print("The %s pack is switched on from your next login. Type /reload to start it now.", Tr(p.label))
    else
        ns:Print("The %s pack is switched off from your next login. It stays installed, with its settings kept. Type /reload to stop it now.", Tr(p.label))
    end
    return true
end

-- The words for a pack's state.
function ns.PackStateText16(s)
    if s.pending == "off" then return Tr("off after /reload"), "warn" end
    if s.pending == "on" then return Tr("on after /reload"), "warn" end
    if s.installed == false then return Tr("not installed"), "dim" end
    if s.installed == nil then return Tr("not known"), "dim" end
    if s.enabled == false then return Tr("switched off"), "dim" end
    if s.loaded then return Tr("running"), "good" end
    return Tr("installed, loads when used"), nil
end

-- (idea 1) The pack manager.
function ns:ShowPacks16(focus)
    local lines, w = {}, nil
    local function Redraw() if w and w.SetLines then w:SetLines(lines) end end
    local function Build()
        for i = #lines, 1, -1 do lines[i] = nil end
        local statuses = ns.PackStatuses16()
        lines[#lines + 1] = { left = format(Tr("Core: Fantasy Glass UI %s"), tostring(ns.version)), tone = "@accent" }
        for _, p in ipairs(ns.PACKS16) do
            local s = statuses[p.id]
            local state, tone = ns.PackStateText16(s)
            local head = Tr(p.label) .. (s.version and ("  |cff9aa4b4" .. s.version .. "|r") or "")
            if focus and (focus == p.id or focus == p.addon) then head = ns:AccentHex() .. "> |r" .. head end
            lines[#lines + 1] = { left = head, right = state, tone = tone }
            lines[#lines + 1] = { left = Tr(p.what), wrap = true, indent = 12, tone = "dim" }
            if s.installed and s.version and s.version ~= ns.version then
                local c = ns.PackVersionCompare16(s.version, ns.version)
                if c and c ~= 0 then
                    lines[#lines + 1] = { left = ns.PackVersionText16({ pack = p, version = s.version, older = c < 0 and "pack" or "core" }, ns.version), wrap = true, indent = 12, tone = "warn" }
                end
            end
            if s.installed == false then
                lines[#lines + 1] = { left = Tr("Get it on CurseForge (click for a link to copy)"), indent = 12, action = true,
                    tip = { Tr(p.label), p.link },
                    click = function() ns:ShowCopyBox(p.link, format(Tr("The %s pack on CurseForge: Ctrl+C to copy, then paste it in your browser."), Tr(p.label))) end }
            elseif s.installed then
                local on = (s.pending == "on") or (s.pending == nil and s.enabled ~= false)
                local label = on and Tr("Switch off from the next login (click twice)") or Tr("Switch on from the next login (click twice)")
                local line = ns.ConfirmLine(label, Tr("Click again to confirm"), function()
                    ns:SetPackEnabled16(p.id, not on)
                    Build(); Redraw()
                end, Redraw)
                line.indent = 12
                line.tip = { label, Tr("The pack stays installed and keeps its settings. The change takes effect after /reload.") }
                lines[#lines + 1] = line
            end
        end
    end
    Build()
    w = ns:ShowList("Packs16", "Packs", lines, "Optional packs for Fantasy Glass UI. Changes to the AddOns list take effect after /reload.", 520, 420)
    return lines
end

-- (idea 3) The settings search: the switches of packs that are missing or off, by their name or the pack's words.
-- { { label, packID, packWhere } }, at most `limit`. `labels`: [key] = English name (the options' ns.featureLabels).
function ns.PackSearchHits16(q, limit, labels, statuses)
    local out = {}
    if type(q) ~= "string" or ns:IsSecret(q) then return out end
    q = q:lower():gsub("^%s+", ""):gsub("%s+$", "")
    if #q < 2 then return out end
    limit, labels = limit or 3, labels or ns.featureLabels or {}
    local function Has(text) return type(text) == "string" and text:lower():find(q, 1, true) ~= nil end
    for _, p in ipairs(ns.PACKS16) do
        if #out >= limit then break end
        -- Test the text first. Unrelated searches need no AddOns API reads at all.
        local matches = {}
        for _, key in ipairs(p.keys) do
            local name = labels[key]
            if name and (Has(name) or Has(Tr(name))) then matches[#matches + 1] = Tr(name) end
        end
        if #matches == 0 then
            local hit = Has(p.label) or Has(Tr(p.label))
            for _, word in ipairs(p.words) do if Has(word) or Has(Tr(word)) then hit = true end end
            if hit then matches[1] = format(Tr("The %s pack"), Tr(p.label)) end
        end
        if #matches > 0 then
            local s = statuses and (statuses[p.id] or {}) or ns.PackStatus16(p)
            if not s.loaded and (s.installed == false or s.enabled == false) then
                local where = s.installed == false and format(Tr("In the %s pack, which is not installed: click to see how to get it"), Tr(p.label))
                    or format(Tr("In the %s pack, which is switched off: click to switch it on"), Tr(p.label))
                for _, label in ipairs(matches) do
                    if #out >= limit then break end
                    out[#out + 1] = { label = label, packID = p.id, packWhere = where }
                end
            end
        end
    end
    return out
end

-- (idea 4) The packs that fit how you play: { { pack, why, status } }, missing or off ones only.
ns.PACK_PICKS16 = {
    QUESTING = { "planner", "Questing and leveling: the route planner plans your levelling." },
    COLLECT  = { "gold", "Collecting and crafting: ways to make gold and auction house hints." },
    GROUPS   = { "analytics", "Dungeons and raids: fight history and wipe review." },
    PVP      = { "analytics", "PvP: fight history to look back on." },
}
function ns.PackPicks16(styles, statuses)
    local out, seen = {}, {}
    statuses = statuses or ns.PackStatuses16()
    for _, style in ipairs({ "QUESTING", "COLLECT", "GROUPS", "PVP" }) do
        local pick = ns.PACK_PICKS16[style]
        if pick and type(styles) == "table" and styles[style] and not seen[pick[1]] then
            local p = ns.PackByID16(pick[1])
            local s = p and statuses[p.id] or {}
            if p and not s.loaded and (s.installed == false or s.enabled == false)
               and not (ns.ClientOff and ns:ClientOff(p.id)) then          -- (17.0) never a pack made for WoW: Forever alone, on retail
                seen[p.id] = true
                out[#out + 1] = { pack = p, why = pick[2], status = s }
            end
        end
    end
    return out
end

-- (idea 13) Report a problem: the theme, the packs and their versions, the last five settings changed (English, for the maintainer).
function ns.LastSettingChanges16(n, root, profile)
    root, profile = root or ns.root, profile or ns.profile
    local out = {}
    local h = type(root) == "table" and type(root.history) == "table" and root.history[profile]
    local list = type(h) == "table" and type(h.changes) == "table" and h.changes or {}
    for i = 1, math.min(n or 5, #list) do
        local d = list[i]
        if type(d) == "table" then
            local when = (type(d.t) == "number" and type(date) == "function") and date("%Y-%m-%d %H:%M", d.t) or "?"
            if d.bulk then out[#out + 1] = format("%s  %s", when, tostring(d.path))
            else out[#out + 1] = format("%s  %s: %s > %s", when, tostring(d.path), tostring(d.old), tostring(d.new)) end
        end
    end
    return out
end
function ns.PackReportLines16()
    local out = { "THEME, PACKS AND RECENT CHANGES (16.0)" }
    local db = type(ns.db) == "table" and ns.db or {}
    out[#out + 1] = format("  theme %s, accent %s, lettering %s, style %s", tostring(db.theme), tostring(db.accent), tostring(db.fontStyle), tostring(ns.style))
    local statuses = ns.PackStatuses16()
    for _, p in ipairs(ns.PACKS16) do
        local s = statuses[p.id]
        local state = s.installed == false and "not installed" or s.installed == nil and "unknown"
            or (s.loaded and "loaded" or (s.enabled == false and "disabled" or "installed"))
        out[#out + 1] = format("  %-26s %-14s %s%s", p.addon, state, tostring(s.version or "-"),
            (s.version and s.version ~= ns.version) and ("  (core " .. tostring(ns.version) .. ")") or "")
    end
    local changes = ns.LastSettingChanges16(5)
    out[#out + 1] = "  last settings changed:" .. (#changes == 0 and " none noted" or "")
    for _, line in ipairs(changes) do out[#out + 1] = "    " .. line end
    return out
end
if ns.AddReportSection then ns.AddReportSection("packs16", function() return ns.PackReportLines16() end) end

-- (idea 15) The login's cost by folder. Each module is put down to the folder its file is in (the stack when it is
-- registered); a load-on-demand folder's own load is timed as the game loads it.
ns.moduleFolder16 = ns.moduleFolder16 or {}
ns.folderLoadMs16 = ns.folderLoadMs16 or {}
function ns.FolderOfStack16(stack)
    if type(stack) ~= "string" or ns:IsSecret(stack) then return nil end
    for folder, file in stack:gmatch("(FantasyGlassUI[%w_]*)[\\/]([%w_]+%.lua)") do
        if not (folder == "FantasyGlassUI" and (file == "Core.lua" or file == "Packs16.lua")) then return folder end
    end
    return nil
end
-- (called by ns:NewModule, Core.lua, as it registers a module)
function ns.NoteModuleFolder16(key)
    if type(key) ~= "string" or type(debugstack) ~= "function" then return nil end
    local ok, stack = pcall(debugstack, 2, 4, 0)
    local folder = ok and ns.FolderOfStack16(stack) or nil
    if folder then ns.moduleFolder16[key] = folder end
    return folder
end
do
    local TryLoadAddon = ns.TryLoadAddon
    function ns:TryLoadAddon(name, ...)
        local t0 = ns.DiagnosticClock and ns.DiagnosticClock(debugprofilestop)
        local loaded, reason = TryLoadAddon(self, name, ...)
        local t1 = ns.DiagnosticClock and ns.DiagnosticClock(debugprofilestop)
        if loaded and type(name) == "string" and t0 and t1 and t1 >= t0 and not ns.folderLoadMs16[name] then ns.folderLoadMs16[name] = t1 - t0 end
        return loaded, reason
    end
end
-- { { addon, label, ms, modules, kb } } with the core first (pure, given the costs and the folders).
function ns.PackStartupRows16(costs, folders, loads, memory)
    local rows, by = {}, {}
    local function Row(addon, label)
        if not by[addon] then by[addon] = { addon = addon, label = label, ms = 0, modules = 0 }; rows[#rows + 1] = by[addon] end
        return by[addon]
    end
    Row("FantasyGlassUI", "Core")
    for _, p in ipairs(ns.PACKS16) do Row(p.addon, p.label) end
    for key, c in pairs(type(costs) == "table" and costs or {}) do
        local addon = (type(folders) == "table" and folders[key]) or (ns.reforgedAnalyticsKeys and ns.reforgedAnalyticsKeys[key] and "FantasyGlassUI_Analytics") or "FantasyGlassUI"
        local r = by[addon] or Row(addon, addon)
        if type(c) == "table" and type(c.ms) == "number" then r.ms, r.modules = r.ms + c.ms, r.modules + 1 end
    end
    for addon, ms in pairs(type(loads) == "table" and loads or {}) do
        local r = by[addon]
        if r and type(ms) == "number" then r.ms, r.loadMs = r.ms + ms, ms end
    end
    for _, r in ipairs(rows) do
        local kb = type(memory) == "table" and memory[r.addon]
        if type(kb) == "number" then r.kb = kb end
    end
    return rows
end
-- Short lines for /fgui perf startup: the core and each loaded pack, set in a little.
function ns.PackStartupLines16()
    local out = {}
    local statuses = ns.PackStatuses16()
    for _, r in ipairs(ns.PackStartupRows16(ns.moduleCost, ns.moduleFolder16, ns.folderLoadMs16)) do
        local p = ns.PackByID16(r.addon)
        if not p or (statuses[p.id] and statuses[p.id].loaded) then
            out[#out + 1] = { left = Tr(r.label), right = format("%.0f ms", r.ms), indent = 12, tone = "dim" }
        end
    end
    return out
end
function ns:ShowPackStartup16()
    local memory = {}
    if type(UpdateAddOnMemoryUsage) == "function" and type(GetAddOnMemoryUsage) == "function" and ns:CanColdLoadAddon() then
        pcall(UpdateAddOnMemoryUsage)
        for _, addon in ipairs({ "FantasyGlassUI", "FantasyGlassUI_Planner", "FantasyGlassUI_Gold", "FantasyGlassUI_Analytics", "FantasyGlassUI_Workbench", "FantasyGlassUI_Extras" }) do
            local ok, kb = pcall(GetAddOnMemoryUsage, addon)
            if ok and Plain(kb) and type(kb) == "number" and kb > 0 then memory[addon] = kb end
        end
    end
    local rows = ns.PackStartupRows16(ns.moduleCost, ns.moduleFolder16, ns.folderLoadMs16, memory)
    local statuses = ns.PackStatuses16()
    local total = 0
    for _, r in ipairs(rows) do total = total + r.ms end
    local lines = { { left = ns:AccentHex() .. Tr("At login, in all") .. "|r", right = format("%.0f ms", total) } }
    for _, r in ipairs(rows) do
        local p = ns.PackByID16(r.addon)
        local s = p and statuses[p.id]
        local right
        if s and not s.loaded then right = "|cff9aa4b4" .. (s.installed == false and Tr("not installed") or Tr("not loaded")) .. "|r"
        else right = format("%.1f ms", r.ms) .. (r.kb and format("  |cff9aa4b4%.1f MB|r", r.kb / 1024) or "") end
        local tip = { Tr(r.label) }
        if r.modules > 0 then tip[#tip + 1] = format(Tr("%d features started at login."), r.modules) end
        if r.loadMs then tip[#tip + 1] = format(Tr("Loading the folder took %.1f ms."), r.loadMs) end
        lines[#lines + 1] = { left = Tr(r.label), right = right, bar = total > 0 and r.ms / total or 0, tip = tip }
    end
    ns:ShowList("PackStartup16", "Login time by pack", lines, "How long the core and each pack took to start this session. /fgui perf startup lists each feature.", 440, 240)
    return rows
end

-- Wordings the tests and the doctor share.
ns.PACKS_COMMAND16 = "/fgui packs"
if type(ns.toolCommands) == "table" then
    ns.toolCommands.packs = function(t) ns:ShowPacks16(ns.Trim and ns.Trim(t or "") or t) end
end
