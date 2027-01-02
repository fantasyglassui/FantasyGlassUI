local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (15.5, ideas 4-17 and 20) Finishing and polishing 15.0:
--   4   the 15.0 extras in one searchable window, grouped by goal (/fgui extras [word])
--   5   a picker: each extra still off, with a reason to turn it on (/fgui extras pick, offered once in chat)
--   6   /fgui status also lists every extra that is switched on
--   7   small windows with the same job folded into tabs of one window (settings help, startup and memory,
--       bag clear-out)
--   8   every list window has the resize grip, and a list holding only its "nothing here" line shows the
--       family's empty picture
--   9   shorter names for the newer commands, and "did you mean" knows every command
--   10  suggest better wording for a translated line (/fgui wording), kept on this computer to copy
--   12  the tidy-up also offers to shrink history kept for windows you have not opened in 30 days
--   16  list windows on a light theme: the fixed greys, golds and greens in their lines read on the pale panel
--   20  list titles and headings in the accent deepened until they read on a pale panel, as the bubble gems are
-- Nothing here reloads the interface or acts for you.
------------------------------------------------------------------------------------------
local type, pairs, ipairs, pcall, tostring, tonumber, rawget, format = type, pairs, ipairs, pcall, tostring, tonumber, rawget, format
local floor, max, min = math.floor, math.max, math.min
local function Str(v) return type(v) == "string" and not Secret(v) and v or nil end
local function Lower(s) return (Str(s) or ""):lower() end
local function Fight()
    local R = ns.nextRuntime
    if R and R.inCombat then return R.inCombat() and true or false end
    if type(InCombatLockdown) ~= "function" then return false end
    local ok, v = pcall(InCombatLockdown)
    return not ok or Secret(v) or v ~= false
end
local function Today() return ns.Today and ns.Today() or 0 end

------------------------------------------------------------------------------------------
-- 4, 5, 14: the 15.0 extras, each with its goal and a sentence on when to use it (the settings' own
-- description says what it does).
------------------------------------------------------------------------------------------
ns.EXTRA_GOALS155 = {
    { id = "route",  label = "Levelling and the route" },
    { id = "runs",   label = "Dungeons and raids" },
    { id = "fights", label = "Fights and classes" },
    { id = "gold",   label = "Gold, bags and trade" },
    { id = "people", label = "Groups, chat and PvP" },
    { id = "look",   label = "Look and themes" },
    { id = "help",   label = "Access and help" },
}
ns.EXTRAS155 = {
    { key = "shareRoute",        goal = "route",  why = "When you lead a party that levels together, so they can follow your step. It sends a hidden add-on message to your party." },
    { key = "followLeaderRoute", goal = "route",  why = "When you level in a party whose leader shares the route." },
    { key = "runSummary15",      goal = "runs",   why = "If you like a short record of each dungeon run." },
    { key = "roleWarn15",        goal = "runs",   why = "If you often make groups yourself." },
    { key = "raidSizeLayouts15", goal = "runs",   why = "If you raid in groups of different sizes and want the frames laid out for each." },
    { key = "healAssign",        goal = "runs",   why = "If you heal in raids and are given tanks to watch." },
    { key = "ufBossCompact",     goal = "runs",   why = "If you fight bosses that come in twos and threes." },
    { key = "lootRulesNote",     goal = "runs",   why = "If you often join groups of strangers." },
    { key = "bossNoteSpeak",     goal = "runs",   why = "If you write boss notes and want them read out at the pull." },
    { key = "rotationHelper",    goal = "fights", why = "While you learn a class, or if you like a reminder of what to press next." },
    { key = "procAlerts",        goal = "fights", why = "If you miss your procs among the other icons." },
    { key = "procAlertSound",    goal = "fights", why = "If you would rather hear a proc than look for it." },
    { key = "powerTicks",        goal = "fights", why = "For rogues, cat druids and casters who time their energy or mana." },
    { key = "comboPlanner",      goal = "fights", why = "For rogues and cat druids who want to know when a finisher is worth it." },
    { key = "rangeDot",          goal = "fights", why = "For casters and hunters who often stand just out of range." },
    { key = "castLatency",       goal = "fights", why = "If you cast one spell after another and play with some lag." },
    { key = "fightLog",          goal = "fights", why = "If you want to look back at your last fights." },
    { key = "interruptLine",     goal = "fights", why = "If interrupting is your job in groups." },
    { key = "aggroByRole",       goal = "fights", why = "If you play more than one role." },
    { key = "combatCues",        goal = "fights", why = "If you would rather hear low health, aggro and a cast to interrupt than watch for them." },
    { key = "goldBuybackWarn",   goal = "gold",   why = "If you sell in a hurry and sometimes sell the wrong thing." },
    { key = "goldLogoutLine",    goal = "gold",   why = "If you like to know what a session earned." },
    { key = "bagQualityTint",    goal = "gold",   why = "If you find things in your bags by eye." },
    { key = "reagentBars",       goal = "gold",   why = "For classes that need arrows, bullets, soul shards or reagents." },
    { key = "partyQuestShare",   goal = "people", why = "When you quest with friends who have the add-on. It sends a hidden add-on message to your party." },
    { key = "spamSuggest",       goal = "people", why = "If trade and general chat are full of gold sellers where you play." },
    { key = "whisperKeep",       goal = "people", why = "If you want yesterday's whispers still there today." },
    { key = "bgPanel",           goal = "people", why = "If you play battlegrounds and want each base's timer at a glance." },
    { key = "pvpNearWarn",       goal = "people", why = "On a PvP realm, or when you are flagged for PvP out in the world." },
    { key = "yearSeasonThemes",  goal = "look",   why = "If you like your interface to change with the seasons." },
    { key = "zoneThemes",        goal = "look",   why = "With Theme by place on, if you want every zone to wear its own colors." },
    { key = "plateThreatClear",  goal = "look",   why = "If you tank and watch threat on the nameplates." },
    { key = "borderShimmer",     goal = "look",   why = "If you like a little life on the windows' borders." },
    { key = "weatherSky",        goal = "look",   why = "With a Celestial theme, if you like the sky to follow the weather." },
    { key = "dayLight",          goal = "look",   why = "If you play at all hours and want warmer panels at dawn and dusk." },
    { key = "themeHoverLive",    goal = "look",   why = "While you choose a theme, to see it on your whole screen first." },
    { key = "showcaseFrame",     goal = "look",   why = "If you take screenshots in screenshot mode." },
    { key = "starcutContrast",   goal = "look",   why = "If Starcut's fine rims are hard to see." },
    { key = "dailyTip",          goal = "help",   why = "If you want to learn the add-on a little at a time." },
    { key = "coach",             goal = "help",   why = "In your first week with the add-on." },
    { key = "screenReader",      goal = "help",   why = "If you use text to speech to read the screen." },
    { key = "readingRuler",      goal = "help",   why = "If you lose your place in long lists." },
    { key = "dyslexiaSpacing",   goal = "help",   why = "If lines of text run together for you." },
    { key = "captionsMore",      goal = "help",   why = "If you play with the sound low or off." },
    { key = "questSteps",        goal = "help",   why = "If a long quest text is hard to take in at once." },
    { key = "memoryBudgetWarn",  goal = "help",   why = "If you want to hear early when something grows too large." },
}
local EXTRA_BY_KEY = {}
for _, e in ipairs(ns.EXTRAS155) do EXTRA_BY_KEY[e.key] = e end
function ns.Extra155(key) return EXTRA_BY_KEY[key] end

local function RowName(key)
    if ns.SettingRowName then return ns.SettingRowName(key) end
    return tostring(key)
end
local function RowDesc(key)
    local row = ns.settingRows and ns.settingRows[key]
    local d = type(row) == "table" and row.desc or (ns.featureDesc and ns.featureDesc[key])
    return type(d) == "string" and ns:Tr(d) or ""
end
local function IsOn(db, key) return db[key] and true or false end

-- The extras that match `query` (in their name, description or reason, any case), by goal:
-- { { goal, label, items = { { key, on, default, why } } } }. `pick`: only those that come switched off.
function ns.ExtrasByGoal155(db, query, pick)
    db = db or ns.db or {}
    local q = Lower(ns.Trim and ns.Trim(query or "") or query)
    local out = {}
    for _, g in ipairs(ns.EXTRA_GOALS155) do
        local group = { goal = g.id, label = g.label, items = {} }
        for _, e in ipairs(ns.EXTRAS155) do
            local default = ns.defaults and ns.defaults[e.key]
            if e.goal == g.id and type(default) == "boolean" and not (pick and default) then
                local hit = q == ""
                if not hit then
                    for _, s in ipairs({ RowName(e.key), RowDesc(e.key), ns:Tr(e.why), e.key }) do
                        if Lower(s):find(q, 1, true) then hit = true; break end
                    end
                end
                if hit then group.items[#group.items + 1] = { key = e.key, on = IsOn(db, e.key), default = default, why = e.why } end
            end
        end
        if #group.items > 0 then out[#out + 1] = group end
    end
    return out
end

-- Does switching it show only after a /reload? (a feature with its own start, not one that changes at once)
function ns.ExtraNeedsReload155(key)
    if ns.featureInstant and ns.featureInstant[key] then return false end
    if ns.EXTRAS16_MODULES and ns.EXTRAS16_MODULES[key] then return true end   -- (17.0) its start is in the extras folder (Folders.lua)
    for _, m in ipairs(ns.modules or {}) do if m.key == key then return true end end
    return false
end
-- Switch an extra. Returns its new value and whether a /reload finishes it (nil: not an extra, or in a fight).
function ns:ExtraToggle155(key)
    local default = ns.defaults and ns.defaults[key]
    if not EXTRA_BY_KEY[key] or type(default) ~= "boolean" or type(ns.db) ~= "table" then return nil end
    if Fight() then ns:Print("Not during a fight."); return nil end
    local v = not IsOn(ns.db, key)
    ns.db[key] = v
    local row = ns.settingRows and ns.settingRows[key]
    if type(row) == "table" and type(row.apply) == "function" then pcall(row.apply, v) end
    if ns.ApplyInstant then pcall(ns.ApplyInstant, ns) end
    if ns.optUI and ns.optUI.RefreshAll then pcall(ns.optUI.RefreshAll) end
    return v, ns.ExtraNeedsReload155(key)
end

local extrasQuery = ""
local function OnOff(on)
    return on and (ns:SignalHex("good") .. ns:Tr("On") .. "|r") or (ns:ToneHex("dim") .. ns:Tr("Off") .. "|r")
end
-- The lines of the extras window (`pick`: the picker, with each reason under its name).
function ns.ExtrasLines155(db, query, pick, redraw)
    local lines, groups = {}, ns.ExtrasByGoal155(db, query, pick)
    for _, g in ipairs(groups) do
        lines[#lines + 1] = { left = ns:Tr(g.label), tone = "@accent" }
        for _, it in ipairs(g.items) do
            local key = it.key
            local tip = { RowName(key) }
            local desc = RowDesc(key)
            if desc ~= "" then tip[#tip + 1] = desc end
            tip[#tip + 1] = format(ns:Tr("When to use it: %s"), ns:Tr(it.why))
            tip[#tip + 1] = ns:Tr(it.on and "Click to switch it off." or "Click to switch it on.")
            lines[#lines + 1] = { left = RowName(key), right = OnOff(it.on), indent = 8, action = true, tip = tip, extraKey = key,
                click = function()
                    local v, reload = ns:ExtraToggle155(key)
                    if v == nil then return end
                    ns:Print(v and "%s: on.%s" or "%s: off.%s", RowName(key), reload and (" " .. ns:Tr("Type /reload to finish.")) or "")
                    if redraw then redraw() end
                end }
            if pick then lines[#lines + 1] = { left = ns:Tr(it.why), indent = 20, tone = "dim", wrap = true } end
        end
    end
    if #lines == 0 then
        lines = { { left = format(ns:Tr("No extra mentions \"%s\"."), Str(query) or ""), tone = "dim" } }
        lines.suiEmpty = true
    end
    return lines
end

function ns:ShowExtras155(query, pick)
    if ns.LoadOptions then pcall(ns.LoadOptions, ns) end          -- (the switches' names and descriptions live with the options)
    if query ~= nil then extrasQuery = ns.Trim and ns.Trim(Str(query) or "") or "" end
    local key = pick and "ExtrasPick155" or "Extras155"
    local w
    local function Redraw() ns:ShowExtras155(nil, pick) end
    local lines = ns.ExtrasLines155(ns.db, extrasQuery, pick, Redraw)
    local on, total = 0, 0
    for _, e in ipairs(ns.EXTRAS155) do
        if type(ns.defaults[e.key]) == "boolean" and not (pick and ns.defaults[e.key]) then
            total = total + 1
            if IsOn(ns.db, e.key) then on = on + 1 end
        end
    end
    if pick then
        w = ns:ShowList(key, "Choose your extras", lines, format(ns:Tr("These come switched off. %d of %d are on. Click one to switch it; some take effect after a /reload."), on, total), 560, 440, { rawNote = true })
    else
        w = ns:ShowList(key, "The 15.0 extras", lines, format(ns:Tr("%d of %d on. Point at one for what it does and when to use it; click to switch it."), on, total), 560, 440, { rawNote = true })
    end
    -- the search box (as /fgui find has): Enter searches
    if w and ns.CreateEditBox and not rawget(w, "suiExtrasBox") then
        local box = ns:CreateEditBox(w, 150, 20, "Search")
        local help = rawget(w, "help")                            -- (left of the window's "?", where it has one)
        if type(help) == "table" then box:SetPoint("RIGHT", help, "LEFT", -6, 0) else box:SetPoint("TOPRIGHT", w, "TOPRIGHT", -36, -9) end
        w.title:SetPoint("RIGHT", box, "LEFT", -8, 0)
        box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        box:SetScript("OnEnterPressed", function(self)
            local t = Str(self:GetText()) or ""
            ns:ShowExtras155(t, rawget(w, "suiExtrasPick") == true)
        end)
        w.suiExtrasBox = box
    end
    if w then
        w.suiExtrasPick = pick and true or false
        local box = rawget(w, "suiExtrasBox")
        if box and Str(box:GetText()) ~= extrasQuery then pcall(box.SetText, box, extrasQuery) end
    end
    return w
end
function ns:ExtrasCommand155(text)
    local t = ns.Trim and ns.Trim(Str(text) or "") or ""
    local word = Lower(t):match("^(%S*)")
    if word == "pick" or word == "choose" then return ns:ShowExtras155(t:gsub("^%S+%s*", ""), true) end
    return ns:ShowExtras155(t, false)
end

-- 5: offered once per account, a while after login, never in a fight.
function ns.ExtrasPickDue155(root)
    return type(root) == "table" and not root.extrasPickNoted155
end
do
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "PLAYER_LOGIN")
    ev:SetScript("OnEvent", ns:Guard("Extras", function()
        if ns.safeMode or not ns.ExtrasPickDue155(ns.root) then return end
        ns:After(12, function()
            if ns.safeMode or Fight() or not ns.ExtrasPickDue155(ns.root) then return end
            ns.root.extrasPickNoted155 = true
            ns:Print("Most of the 15.0 extras come switched off. |cffffff00/fgui extras pick|r lists each with a reason, to choose which to turn on.")
        end)
    end))
end

------------------------------------------------------------------------------------------
-- 6: /fgui status: the extras that are on, after the parts that loaded.
------------------------------------------------------------------------------------------
function ns.ExtrasOn155(db)
    db = db or ns.db or {}
    local on, total = {}, 0
    for _, e in ipairs(ns.EXTRAS155) do
        if type(ns.defaults and ns.defaults[e.key]) == "boolean" then
            total = total + 1
            if IsOn(db, e.key) then on[#on + 1] = e.key end
        end
    end
    return on, total
end
function ns.ExtrasStatusLines155(db, perLine)
    if ns.LoadOptions then pcall(ns.LoadOptions, ns) end
    local on, total = ns.ExtrasOn155(db)
    local lines = { format(ns:Tr("15.0 extras switched on: %d of %d"), #on, total) }
    perLine = perLine or 5
    local row = {}
    for i, key in ipairs(on) do
        row[#row + 1] = RowName(key)
        if #row == perLine or i == #on then lines[#lines + 1] = "  " .. table.concat(row, ", "); row = {} end
    end
    return lines
end

------------------------------------------------------------------------------------------
-- 7: windows with the same job, folded into tabs of one window. Each tab opens its own list as before (same
-- command, same lines); the fold only gives them one window and the tabs.
------------------------------------------------------------------------------------------
ns.LIST_FOLDS155 = {
    { key = "FoldSettings155", width = 580, height = 460, tabs = {
        { list = "Extras155", label = "Extras", open = function() return ns:ShowExtras155() end },
        { list = "ExtrasPick155", label = "Choose", open = function() return ns:ShowExtras155(nil, true) end },
        { list = "SwitchSummary", label = "At a glance", open = function() return ns:ShowSwitchSummary() end },
        { list = "SettingGoals", label = "By goal", open = function() return ns:ShowSettingGoals() end },
        { list = "SettingsCheck", label = "Check", open = function() return ns:ShowSettingsCheck() end },
    } },
    { key = "FoldPerf155", width = 500, height = 420, tabs = {
        { list = "StartupTimes", label = "Startup", open = function() return ns:ShowStartupTimes() end },
        { list = "MemoryBudget", label = "Memory", open = function() return ns:ShowMemoryBudget() end },
    } },
    { key = "FoldBagClear155", width = 500, height = 440, tabs = {
        { list = "Clutter15", label = "Soulbound gear", open = function() return ns:ShowClutter15() end },
        { list = "ItemAge15", label = "Unused longest", open = function() return ns:ShowItemAge15() end },
        { list = "QuestClean15", label = "Quest items", open = function() return ns:ShowQuestClean15() end },
    } },
}
-- The fold a list belongs to, and its tab: fold, tab (nil when it stands alone).
function ns.ListFold155(key)
    for _, f in ipairs(ns.LIST_FOLDS155) do
        for _, t in ipairs(f.tabs) do if t.list == key then return f, t end end
    end
end

local function Scale() return max(1, tonumber(ns.fontScale) or 1) end
local function TabRowHeight() return floor(22 * Scale() + 0.5) + 8 end
-- Put the list under the tab row (after the family's layout has set it).
local function TabShift(w)
    local bar = rawget(w, "suiFoldBar")
    if not bar then return end
    local sp = ns.ChromeSpacing and ns.ChromeSpacing() or { pad = 14, top = 40 }
    local pad, top = tonumber(sp.pad) or 14, tonumber(sp.top) or 40
    local h = TabRowHeight()
    local okW, width = pcall(w.GetWidth, w)
    width = (okW and type(width) == "number" and not Secret(width)) and width or 380
    local n, gap = #bar, 6
    local bw = floor((width - 2 * pad - (n - 1) * gap) / n)
    for i, b in ipairs(bar) do
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", w, "TOPLEFT", pad + (i - 1) * (bw + gap), -top + 2)
        b:SetSize(bw, h - 8)
    end
    w.area:ClearAllPoints()
    w.area:SetPoint("TOPLEFT", pad, -(top + h))
    w.chromeTop = top + h
end
ns.ListFoldShift155 = TabShift
if type(ns.ChromeLayoutList) == "function" then
    local base = ns.ChromeLayoutList
    ns.ChromeLayoutList = function(w)
        base(w)
        if type(w) == "table" and rawget(w, "suiFoldBar") then pcall(TabShift, w) end
    end
end
local function MarkTabs(w, current)
    for _, b in ipairs(rawget(w, "suiFoldBar") or {}) do
        local on = rawget(b, "suiFoldList") == current
        b.suiSelected = on
        b.suiNavState = on and ns:Tr("selected") or nil
        ns:Paint(b, "SetBackdropBorderColor", on and "@accent" or "@border", 1)
    end
end
local function FoldTabs(w, fold, tab)
    if not rawget(w, "suiFoldBar") then
        local bar = {}
        for i, t in ipairs(fold.tabs) do
            local b = ns:CreateButton(w, t.label, 90, 20, function()
                if rawget(w, "suiFoldNow") == t.list then return end
                local ok = pcall(t.open)
                if not ok then MarkTabs(w, rawget(w, "suiFoldNow")) end
            end)
            b.suiFoldList = t.list
            if ns.HookScriptOn then                                   -- (the lit tab stays lit after the mouse leaves it)
                ns:HookScriptOn("Folded tabs", b, "OnLeave", function(self) if rawget(self, "suiSelected") then ns:Paint(self, "SetBackdropBorderColor", "@accent", 1) end end)
            end
            bar[i] = b
        end
        w.suiFoldBar = bar
        TabShift(w)
        -- the list's height, now that the tab row takes room (ns:ListWindow sets it on every later show)
        local ok, h = pcall(w.area.GetHeight, w.area)
        if ok and type(h) == "number" and not Secret(h) then w.area:SetHeight(max(40, h - TabRowHeight())) end
        if w.SetLines then w:SetLines(w.lines) end
    end
    w.suiFoldNow = tab.list
    MarkTabs(w, tab.list)
    local box = rawget(w, "suiExtrasBox")                      -- (the extras' search box: on their tabs only)
    if box then box:SetShown(tab.list == "Extras155" or tab.list == "ExtrasPick155") end
end

------------------------------------------------------------------------------------------
-- 8 and 12: every list window: the resize grip (as the studio gave it), the empty picture for a list
-- holding only its "nothing here" line, and the day each was last opened (for the tidy-up).
------------------------------------------------------------------------------------------
-- A list of one dim line that does nothing is that list's "nothing here" line.
function ns.ListLooksEmpty155(lines)
    if type(lines) ~= "table" or #lines ~= 1 then return false end
    local l = lines[1]
    return type(l) == "table" and l.click == nil and not l.action and (l.tone == "dim" or l.tone == "faint") and true or false
end
local USED_MAX = 400
function ns.ListUsed155(root, key, today)
    if type(root) ~= "table" or type(key) ~= "string" then return end
    if key == "DataTidy" then return end                      -- (15.5) the tidy-up changes nothing it shows until you confirm
    today = tonumber(today) or Today()
    if today <= 0 then return end
    if type(root.toolUsed155) ~= "table" then root.toolUsed155 = {} end
    if not tonumber(root.toolUsedSince155) then root.toolUsedSince155 = today end
    local t = root.toolUsed155
    if t[key] == nil then
        local n = 0
        for _ in pairs(t) do n = n + 1 end
        if n >= USED_MAX then return end
    end
    t[key] = today
end
local gripped = setmetatable({}, { __mode = "k" })
if type(ns.ShowList) == "function" then
    local baseShowList = ns.ShowList
    function ns:ShowList(key, title, lines, note, width, height, opts)
        pcall(ns.ListUsed155, ns.root, key)
        if ns.ListLooksEmpty155(lines) then lines.suiEmpty = true end
        local fold, tab = ns.ListFold155(key)
        local wkey = fold and fold.key or key
        local w = baseShowList(self, wkey, title, lines, note, fold and fold.width or width, fold and fold.height or height, opts)
        if type(w) ~= "table" then return w end
        if fold then pcall(FoldTabs, w, fold, tab) end
        if not gripped[w] and not rawget(w, "studioGrip") and ns.EditListWindow and wkey ~= "SelfTest" then
            local ok, done = pcall(ns.EditListWindow, ns, wkey)
            if ok and done then gripped[w] = true end
        end
        return w
    end
end

------------------------------------------------------------------------------------------
-- 16 and 20: words in a list on a light theme. The accent as words is deepened until it reads at 4.5:1 on
-- the pane under it (on a dark theme, or under a game window, it is the accent as it is). In a line's text,
-- the fixed grey, gold, green, yellow and white the older windows use become the theme's dim, gold and good.
------------------------------------------------------------------------------------------
local accentMemo = {}
function ns.AccentTextRGB155(ar, ag, ab, gr, gg, gb)
    local Lum, Contrast, Pale = ns.ThemeLuminance, ns.ThemeLooksContrast, ns.IsPalePanel
    for _, v in ipairs({ ar, ag, ab, gr, gg, gb }) do
        if type(v) ~= "number" or Secret(v) or v ~= v then return ar, ag, ab end
    end
    if not (Lum and Contrast) then return ar, ag, ab end
    local m = accentMemo
    if m[1] == ar and m[2] == ag and m[3] == ab and m[4] == gr and m[5] == gg and m[6] == gb then return m[7], m[8], m[9] end
    local c, ground = { ar, ag, ab }, { gr, gg, gb }
    local pale = Pale and Pale(ground) or Lum(ground) > 0.18
    if pale then
        for _ = 1, 30 do
            if Contrast(c, ground) >= 4.5 then break end
            c[1], c[2], c[3] = c[1] * 0.88, c[2] * 0.88, c[3] * 0.88
        end
    end
    m[1], m[2], m[3], m[4], m[5], m[6], m[7], m[8], m[9] = ar, ag, ab, gr, gg, gb, c[1], c[2], c[3]
    return c[1], c[2], c[3]
end
-- The "@accentText" role (Skin.lua asks here): the accent, readable as words on `obj`'s pane.
function ns.AccentTextRole155(obj, alpha)
    local ar, ag, ab = ns:Role("@accent", nil, obj)
    local ok, gr, gg, gb = pcall(ns.Role, ns, "window", nil, obj)
    local r, g, b = ar, ag, ab
    if ok then r, g, b = ns.AccentTextRGB155(ar, ag, ab, gr, gg, gb) end
    if alpha ~= nil then return r, g, b, alpha end
    return r, g, b
end

local function Hex(r, g, b)
    local function byte(v) return floor(max(0, min(1, tonumber(v) or 1)) * 255 + 0.5) end
    return format("|cff%02x%02x%02x", byte(r), byte(g), byte(b))
end
local codeMap, codeMapFor
local function CodeMap()
    local th = ns.theme
    local a = th and th.accent
    local sig = a and (tostring(ns.themeLight) .. ":" .. tostring(a[1]) .. tostring(a[2]) .. tostring(a[3]) .. tostring(ns.db and ns.db.theme)) or ""
    if codeMap and codeMapFor == sig then return codeMap end
    local map = {}
    if ns.themeLight and ns.colors and ns.colors.bg then
        local dim = ns:ToneHex("dim"):lower()
        local gold = (ns.WordsHex and ns.WordsHex(true) or "|cff8c6100"):lower()
        local words = (ns.WordsHex and ns.WordsHex(false) or dim):lower()
        local good = ns:SignalHex("good"):lower()
        local bg = ns.colors.bg
        local accent = ns:AccentHex():lower()
        map["|cff9aa4b4"], map["|cff999999"], map["|cff808080"] = dim, dim, dim
        map["|cffffd100"], map["|cffffff00"], map["|cffffd24d"] = gold, gold, gold
        map["|cffffffff"] = words
        map["|cff33ff66"], map["|cff40c040"], map["|cff33ff55"] = good, good, good
        if a then map[accent] = Hex(ns.AccentTextRGB155(a[1], a[2], a[3], bg[1], bg[2], bg[3])):lower() end
    end
    codeMap, codeMapFor = map, sig
    return map
end
if ns.OnTheme then ns:OnTheme(function() codeMap = nil end) end
-- A list line's text as it is drawn (Lists.lua): on a light theme, its fixed color codes swapped for the theme's.
function ns.ListLineText155(text)
    if not ns.themeLight or type(text) ~= "string" or Secret(text) or not text:find("|c", 1, true) then return text end
    local map = CodeMap()
    if not next(map) then return text end
    return (text:gsub("|c(%x%x%x%x%x%x%x%x)", function(code)
        local swap = map["|c" .. code:lower()]
        return swap or ("|c" .. code)
    end))
end

------------------------------------------------------------------------------------------
-- 9: shorter names for the newer commands (never one that is taken), and "did you mean" over every command.
------------------------------------------------------------------------------------------
ns.COMMAND_ALIASES155 = {
    dq = "dungeonquests", qs = "quicksetup", maker = "thememaker", profit = "profprofit", reagents = "reagentplan",
    nodes = "nodetimers", presets = "postpresets", enchants = "enchantlist", tips = "classtips",
}
function ns.AddCommandAliases155(cmds, reserved)
    local added = 0
    if type(cmds) ~= "table" then return added end
    for short, long in pairs(ns.COMMAND_ALIASES155) do
        if cmds[short] == nil and type(cmds[long]) == "function" and not (reserved and reserved(short)) then
            cmds[short] = function(t) return cmds[long](t) end
            added = added + 1
        end
    end
    return added
end
if type(ns.toolCommands) == "table" then
    ns.toolCommands.extras = function(t) return ns:ExtrasCommand155(t) end
    ns.toolCommands.wording = function(t) return ns:WordingCommand155(t) end
    local C = ns.commandRegistry
    ns.AddCommandAliases155(ns.toolCommands, C and C.reservedWord and function(w) return C.reservedWord(w) and true or false end)
end
-- The Levenshtein distance, as Core's "did you mean" counts it.
local function Distance(a, b)
    if a == b then return 0 end
    local prev = {}
    for j = 0, #b do prev[j] = j end
    for i = 1, #a do
        local cur = { [0] = i }
        for j = 1, #b do
            local cost = (a:sub(i, i) == b:sub(j, j)) and 0 or 1
            cur[j] = min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost)
        end
        prev = cur
    end
    return prev[#b]
end
-- A command not in /fgui help's list (a newer one, or a short name) is found too.
function ns.ClosestAnyCommand155(word, names)
    word = Lower(word):match("^(%S+)") or ""
    if word == "" then return nil end
    local best, bestD
    local list = {}
    for name in pairs(names or ns.toolCommands or {}) do if type(name) == "string" then list[#list + 1] = name end end
    table.sort(list)
    for _, w in ipairs(list) do
        local d = Distance(word, w)
        if d > 0 and d <= min(2, floor(#w / 3)) and (not bestD or d < bestD) then best, bestD = w, d end
    end
    return best
end
if type(ns.ClosestCommand) == "function" then
    local base = ns.ClosestCommand
    ns.ClosestCommand = function(word, lines)
        local near = base(word, lines)
        if near or lines then return near end
        return ns.ClosestAnyCommand155(word)
    end
end

------------------------------------------------------------------------------------------
-- 10: better wording for a translated line. The lines shown this session, searched in English or in your
-- language; click one, type your wording in the box, Enter keeps it. Kept on this computer only
-- (root.wording155[language][english]); "Copy my suggestions" gives them as text to post. Nothing is sent.
------------------------------------------------------------------------------------------
ns.WORDING_MAX = 300
function ns.WordingFind155(seen, L, query, limit)
    local q = Lower(ns.Trim and ns.Trim(query or "") or query)
    local out = {}
    if q == "" or type(seen) ~= "table" then return out end
    for en in pairs(seen) do
        if type(en) == "string" and not Secret(en) and #en > 1 then
            local now = type(L) == "table" and rawget(L, en) or nil
            now = type(now) == "string" and now or nil
            if en:lower():find(q, 1, true) or (now and now:lower():find(q, 1, true)) then out[#out + 1] = { en = en, now = now } end
        end
    end
    table.sort(out, function(a, b) return a.en < b.en end)
    limit = limit or 60
    for i = #out, limit + 1, -1 do out[i] = nil end
    return out
end
local function WordingStore(create)
    local root = ns.root
    if type(root) ~= "table" then return nil end
    if type(root.wording155) ~= "table" then
        if not create then return nil end
        root.wording155 = {}
    end
    local lang = ns.activeLocale or "enUS"
    if type(root.wording155[lang]) ~= "table" then
        if not create then return nil end
        root.wording155[lang] = {}
    end
    return root.wording155[lang], lang
end
-- Keep (or with empty text, forget) a suggestion. Returns true when kept.
function ns.WordingKeep155(store, en, text)
    if type(store) ~= "table" or type(en) ~= "string" then return false end
    text = Str(text)
    text = text and (ns.Trim and ns.Trim(text) or text) or ""
    if text == "" then store[en] = nil; return false end
    if #text > ns.WORDING_MAX then text = text:sub(1, ns.WORDING_MAX) end
    store[en] = text
    return true
end
-- Every suggestion as text to post: one block per language.
function ns.WordingText155(all)
    local out = { "Fantasy Glass UI " .. tostring(ns.version) .. ": wording suggestions" }
    local langs = {}
    for lang in pairs(type(all) == "table" and all or {}) do langs[#langs + 1] = lang end
    table.sort(langs)
    local n = 0
    for _, lang in ipairs(langs) do
        local keys = {}
        for en, v in pairs(all[lang]) do if type(en) == "string" and type(v) == "string" then keys[#keys + 1] = en end end
        table.sort(keys)
        if #keys > 0 then
            out[#out + 1] = ""
            out[#out + 1] = "[" .. lang .. "]"
            for _, en in ipairs(keys) do
                out[#out + 1] = en .. "  =>  " .. all[lang][en]
                n = n + 1
            end
        end
    end
    return table.concat(out, "\n"), n
end
local wordingQuery, wordingPick = "", nil
function ns:ShowWording155(query)
    local lang = ns.activeLocale or "enUS"
    if lang == "enUS" or lang == "enGB" then
        ns:Print("The add-on speaks English here. Choose your language first (/fgui language), then /fgui wording.")
        return nil
    end
    if query ~= nil then wordingQuery = ns.Trim and ns.Trim(Str(query) or "") or ""; wordingPick = nil end
    local store = WordingStore(false) or {}
    local w
    local lines = {}
    local mine = 0
    for _ in pairs(store) do mine = mine + 1 end
    if mine > 0 then
        lines[#lines + 1] = { left = format(ns:Tr("Copy my suggestions (%d)"), mine), action = true, click = function()
            local text = ns.WordingText155(ns.root and ns.root.wording155)
            ns:ShowCopyBox(text, ns:Tr("Your wording suggestions: Ctrl+C to copy, then post them in the Discord's translations channel."))
        end }
    end
    local found = ns.WordingFind155(ns.seenStrings, ns.L, wordingQuery)
    if wordingQuery == "" then
        lines[#lines + 1] = { left = ns:Tr("Type a few words of the line you want to improve in the box above, then Enter. Lines you have seen this session are found."), tone = "dim", wrap = true }
    elseif #found == 0 then
        lines[#lines + 1] = { left = format(ns:Tr("No line seen this session mentions \"%s\"."), wordingQuery), tone = "dim" }
    end
    for _, f in ipairs(found) do
        local yours = store[f.en]
        local picked = wordingPick == f.en
        lines[#lines + 1] = { left = f.now or f.en, right = yours and (ns:SignalHex("good") .. ns:Tr("suggested") .. "|r") or (not f.now and (ns:ToneHex("dim") .. ns:Tr("not translated") .. "|r")) or nil,
            action = true, tone = picked and "@accent" or nil,
            tip = { f.en, f.now and format(ns:Tr("Now: %s"), f.now) or ns:Tr("Not translated yet."), yours and format(ns:Tr("Yours: %s"), yours) or ns:Tr("Click, then type your wording in the box and press Enter.") },
            click = function()
                wordingPick = f.en
                local box = w and rawget(w, "suiWordBox")
                if box then pcall(box.SetText, box, yours or f.now or f.en); pcall(box.SetFocus, box) end
                ns:ShowWording155()
            end }
        if picked then lines[#lines + 1] = { left = f.en, indent = 16, tone = "dim", wrap = true } end
    end
    local title = format(ns:Tr("Better wording: %s"), ns:LanguageName(lang))
    w = ns:ShowList("Wording155", title, lines, "Kept on this computer only. Nothing is sent: copy them and post them for the translators.", 560, 440, { rawTitle = true })
    if w and ns.CreateEditBox and not rawget(w, "suiWordBox") then
        local box = ns:CreateEditBox(w, 200, 20, "Search, or your wording")
        local help = rawget(w, "help")                            -- (left of the window's "?", where it has one)
        if type(help) == "table" then box:SetPoint("RIGHT", help, "LEFT", -6, 0) else box:SetPoint("TOPRIGHT", w, "TOPRIGHT", -36, -9) end
        w.title:SetPoint("RIGHT", box, "LEFT", -8, 0)
        box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        box:SetScript("OnEnterPressed", function(self)
            local t = Str(self:GetText()) or ""
            if wordingPick then
                local s = WordingStore(true)
                local kept = s and ns.WordingKeep155(s, wordingPick, t)
                ns:Print(kept and "Your wording is kept. Copy my suggestions gives them all." or "Suggestion removed.")
                wordingPick = nil
                pcall(self.SetText, self, wordingQuery)
                ns:ShowWording155()
            else
                ns:ShowWording155(t)
            end
        end)
        w.suiWordBox = box
    end
    return w
end
function ns:WordingCommand155(text) return ns:ShowWording155(Str(text) or "") end
if ns.AddReportSection then
    ns.AddReportSection("wording155", function()
        local text, n = ns.WordingText155(ns.root and ns.root.wording155)
        if n == 0 then return { "WORDING SUGGESTIONS", "  none" } end
        local lines = {}
        for line in text:gmatch("[^\n]+") do lines[#lines + 1] = line end
        lines[1] = "WORDING SUGGESTIONS"
        return lines
    end)
end

------------------------------------------------------------------------------------------
-- 12: history kept for windows not opened in 30 days, shrunk in the tidy-up (it lists them and asks twice
-- first, as for everything else it removes). Counted only once the add-on has noted opened windows for 30 days.
------------------------------------------------------------------------------------------
ns.DATA_UNUSED_DAYS = 30
ns.DATA_UNUSED155 = {
    { store = "plannerTrail", windows = { "PlanReplay" }, label = "Route replay: where you walked",
      size = function(t) return ns.DataSize and ns.DataSize(t) or 0 end,
      shrink = function(root) if root.plannerTrail ~= nil then root.plannerTrail = nil; return 1 end return 0 end },
    { store = "auctionHistory", windows = { "ProfessionProfit", "SellWell" }, label = "Auction sales and purchases: the newest 100 kept at each house", keep = 100,
      size = function(t, keep)
          local n = 0
          for _, list in pairs(t) do if type(list) == "table" and #list > keep then n = n + (#list - keep) * 60 end end
          return n
      end,
      shrink = function(root, keep)
          local n = 0
          for _, list in pairs(type(root.auctionHistory) == "table" and root.auctionHistory or {}) do
              if type(list) == "table" then
                  while #list > keep do table.remove(list, 1); n = n + 1 end        -- (the list is oldest first)
              end
          end
          return n
      end },
}
-- How many days since any of `windows` was opened (nil: not known long enough to tell).
function ns.DataUnusedDays155(root, windows, today)
    if type(root) ~= "table" or not tonumber(root.toolUsedSince155) or not ns.DaysBetween then return nil end
    today = tonumber(today) or Today()
    if ns.DaysBetween(root.toolUsedSince155, today) < ns.DATA_UNUSED_DAYS then return nil end
    local used = type(root.toolUsed155) == "table" and root.toolUsed155 or {}
    local last = tonumber(root.toolUsedSince155)
    for _, k in ipairs(windows) do
        local d = tonumber(used[k])
        if d and d > last then last = d end
    end
    return ns.DaysBetween(last, today)
end
function ns.DataUnusedFind155(root, today)
    local out = {}
    for _, u in ipairs(ns.DATA_UNUSED155) do
        local t = type(root) == "table" and root[u.store]
        local days = type(t) == "table" and next(t) ~= nil and ns.DataUnusedDays155(root, u.windows, today)
        if days and days >= ns.DATA_UNUSED_DAYS then
            local bytes = u.size(t, u.keep)
            if bytes > 0 then
                out[#out + 1] = { kind = "unused155", key = u.store, bytes = bytes, count = 1, days = days,
                    label = format(ns:Tr("%s (not opened for %d days)"), ns:Tr(u.label), days) }
            end
        end
    end
    return out
end
if type(ns.DataTidyFind) == "function" and type(ns.DataTidyRemove) == "function" then
    local baseFind, baseRemove = ns.DataTidyFind, ns.DataTidyRemove
    ns.DataTidyFind = function(root, now, today, me, opts)
        local finds = baseFind(root, now, today, me, opts)
        if type(finds) == "table" and not finds.clockWrong and type(root) == "table" then
            for _, f in ipairs(ns.DataUnusedFind155(root, today)) do finds[#finds + 1] = f end
        end
        return finds
    end
    ns.DataTidyRemove = function(root, finds, now, today, clockWrong)
        local removed = baseRemove(root, finds, now, today, clockWrong)
        if type(root) ~= "table" or type(finds) ~= "table" or finds.clockWrong or clockWrong or finds.previewRoot ~= root then return removed end
        for _, f in ipairs(finds) do
            if type(f) == "table" and f.kind == "unused155" then
                for _, u in ipairs(ns.DATA_UNUSED155) do
                    local days = u.store == f.key and ns.DataUnusedDays155(root, u.windows, today)
                    if days and days >= ns.DATA_UNUSED_DAYS then removed = removed + (u.shrink(root, u.keep) or 0) end
                end
            end
        end
        return removed
    end
end
