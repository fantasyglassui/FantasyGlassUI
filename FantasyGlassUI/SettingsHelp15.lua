local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (15.0) Settings, onboarding and help (ideas 157 to 170): settings by goal, a tour of the main windows,
-- a profile for each kind of character, layouts read from other bar and frame add-ons, a tip a day, a
-- check for settings that fight each other, one part reset on its own, every key in one window and the
-- switches at a glance. Nothing here reloads the interface: when a change needs it, the player is told
-- to type /reload.
------------------------------------------------------------------------------------------
local SEP = " \226\128\186 "                                 -- " › ", as the settings write a section's place
local function Bool(v) return v and true or false end
local function Copy(v) if ns.DeepCopy then return ns.DeepCopy(v) end return v end
local function Lower(s) return (tostring(s or ""):gsub("[A-Z]", function(c) return string.char(c:byte() + 32) end)) end
local function Word(t) return Lower(ns.Trim and ns.Trim(t or "") or t):match("^(%S*)") end

-- A setting's name as the settings show it (a switch's label, or a row's).
local function RowName(key)
    if ns.featureLabels and ns.featureLabels[key] then return ns:Tr(ns.featureLabels[key]) end
    local row = ns.settingRows and ns.settingRows[key]
    if type(row) == "table" and type(row.label) == "string" then return ns:Tr(row.label) end
    return tostring(key)
end
ns.SettingRowName = RowName
-- Open the settings where a row is (a switch, a slider or a choice).
function ns:OpenSettingRow(key)
    if not (ns.LoadOptions and ns:LoadOptions()) then return false end
    local sec = ns.SectionOfRow and ns:SectionOfRow(key)
    if type(sec) == "table" and sec.id then pcall(ns.ToggleConfig, ns, sec.id); return sec.id end
    return ns.ShowSwitch and ns:ShowSwitch(key) or false
end
local function Value(v)
    if v == true then return ns:Tr("on") elseif v == false then return ns:Tr("off") end
    return tostring(v)
end

------------------------------------------------------------------------------------------
-- (15.0, idea 158) Settings by goal: "less clutter", "more information", "a calmer screen", "lighter on a
-- slow computer". One click each changes only the settings that goal is about; what they were is kept
-- (db.goalBefore), so Back puts every one of them back. /fgui want, or /fgui want less.
------------------------------------------------------------------------------------------
ns.SETTING_GOALS = {
    { id = "less", label = "Less clutter", desc = "Fewer pop-ups, notices and extras on screen. Your frames, bars, bags and windows stay as they are.",
      off = { "toasts", "milestones", "combatAlert", "cooldownPulse", "versionNotice", "themeOfWeek", "starcutLoginTip", "upgradePrompt",
              "bubbleEmoteIcons", "starcutGems", "starcutGemsMore", "minimapGemsRow", "groupNotices", "guildNotices", "chatButtons",
              "loginBriefing", "dailyTip" },
      on = { "trackerCompact", "quietErrors", "threatCompact", "idleFade" } },
    { id = "more", label = "More information", desc = "Numbers, item IDs, counts, coordinates and forecasts wherever the add-on has them.",
      on = { "tooltipIDs", "itemCounts", "tooltipExtras", "healthNumbers", "powerText", "xpNumbers", "mapCoords", "minimapZoneLevels",
             "questRewards", "upgradeArrows", "inspectLevels", "bagBoE", "bagBindMarks", "ufForecast", "repairForecast", "lootBossTip",
             "infobarExtras" } },
    { id = "calm", label = "A calmer screen", desc = "No decorative motion, softer flashes and one notice at a time.",
      on = { "reduceMotion", "safeFlash", "calmMode", "quietErrors", "stillSky", "starcutCalmFights" },
      off = { "themeMotion", "starcutMotion", "bubbleMotion", "barReadyFlash", "cooldownPulse", "emblemAnim", "chatNameSound" } },
    { id = "light", label = "Lighter on a slow computer", desc = "The glows, frost, stars and animations left out, and the costly graphics turned down in raids.",
      on = { "raidGraphics" },
      off = { "themeMotion", "starcutMotion", "glassFrost", "starcutFacetLight", "emblemAnim", "bubbleMotion", "bubblePortraits" },
      set = { starcutQuality = "LOW" } },
    -- (15.5, idea 169) simple mode: a small set of features for a new or younger player; Back puts the rest back
    { id = "simple", label = "Simple mode", desc = "A small set of features for a new or younger player: the guide, the quest helpers and clear frames stay; meters, timers, gold tools and extra notices go.",
      off = { "damageMeter", "threatMeter", "enemyCDs", "roleHUD", "cooldownPulse", "lootBossTip", "lifetimeStats", "milestones", "weeklyRecap",
              "goldActivity", "goldScanRemind", "goldLogoutLine", "auctionScan", "sellHints", "bossGuide", "rareAlert", "infobarExtras",
              "tooltipExtras", "versionNotice", "loginBriefing", "dailyTip", "starcutGems", "bubbleEmoteIcons", "bubbleMood", "pullTimerBar" },
      on = { "questGuide", "guideSound", "guideMobArrow", "questRewards", "upgradeArrows", "vendorKnown", "coach", "quietErrors", "trackerCompact" } },
}
function ns.SettingGoal(id)
    for _, g in ipairs(ns.SETTING_GOALS) do if g.id == id then return g end end
end
-- What a goal would change: { { key, from, to } }, leaving out what is already so.
function ns.SettingGoalChanges(id, db)
    db = db or ns.db
    local g, out = ns.SettingGoal(id), {}
    if not g or type(db) ~= "table" then return out end
    local function Want(key, v)
        if ns.defaults[key] == nil then return end
        local now = db[key]
        if now == nil then now = ns.defaults[key] end
        if type(v) == "boolean" then now = Bool(now) end
        if now ~= v then out[#out + 1] = { key = key, from = now, to = v } end
    end
    for _, k in ipairs(g.on or {}) do Want(k, true) end
    for _, k in ipairs(g.off or {}) do Want(k, false) end
    local set = {}
    for k in pairs(g.set or {}) do set[#set + 1] = k end
    table.sort(set)
    for _, k in ipairs(set) do Want(k, g.set[k]) end
    return out
end
-- Take a goal. Returns how many settings changed (false: no such goal) and the changes.
function ns:ApplySettingGoal(id)
    if not ns.SettingGoal(id) then return false end
    local changes = ns.SettingGoalChanges(id)
    if #changes == 0 then return 0, changes end
    local before = type(ns.db.goalBefore) == "table" and ns.db.goalBefore or {}
    before.values = type(before.values) == "table" and before.values or {}
    before.goals = type(before.goals) == "table" and before.goals or {}
    for _, c in ipairs(changes) do
        if before.values[c.key] == nil then before.values[c.key] = c.from end      -- (the first value kept: Back is to yours)
        ns.db[c.key] = c.to
    end
    before.goals[#before.goals + 1] = id
    ns.db.goalBefore = before
    if ns.ApplyInstant then pcall(ns.ApplyInstant, ns) end
    return #changes, changes
end
function ns:SettingGoalBack()
    local b = ns.db and ns.db.goalBefore
    if type(b) ~= "table" or type(b.values) ~= "table" then return 0 end
    local n = 0
    for k, v in pairs(b.values) do
        if ns.db[k] ~= v then ns.db[k] = v; n = n + 1 end
    end
    ns.db.goalBefore = nil
    if ns.ApplyInstant then pcall(ns.ApplyInstant, ns) end
    return n
end
local function GoalSay(g, n)
    if n == 0 then ns:Print("%s: already so, nothing to change.", ns:Tr(g.label)); return end
    ns:Print("%s: %d settings changed. Some show after a |cffffff00/reload|r; |cffffff00/fgui want back|r puts them as they were.", ns:Tr(g.label), n)
end
function ns:ShowSettingGoals()
    if ns.LoadOptions then pcall(ns.LoadOptions, ns) end          -- (the settings' names live with the options)
    local lines = {}
    for _, g in ipairs(ns.SETTING_GOALS) do
        local changes = ns.SettingGoalChanges(g.id)
        local tip = { ns:Tr(g.label), ns:Tr(g.desc) }
        for i, c in ipairs(changes) do
            if i > 14 then tip[#tip + 1] = format(ns:Tr("and %d more"), #changes - 14); break end
            tip[#tip + 1] = "|cff9aa4b4" .. RowName(c.key) .. ":|r " .. Value(c.from) .. " > " .. Value(c.to)
        end
        lines[#lines + 1] = {
            left = ns:Tr(g.label), action = #changes > 0, tone = #changes == 0 and "dim" or nil,
            right = #changes > 0 and format(ns:TrN(#changes, "%d change", "%d changes"), #changes) or ns:Tr("already so"),
            tip = tip,
            click = function() GoalSay(g, (ns:ApplySettingGoal(g.id))); ns:ShowSettingGoals() end,
        }
    end
    local b = ns.db.goalBefore
    if type(b) == "table" and type(b.values) == "table" and next(b.values) then
        lines[#lines + 1] = { left = ns:Tr("Back: every setting as it was before"), action = true,
            click = function() ns:Print("%d settings put back. Some show after a |cffffff00/reload|r.", ns:SettingGoalBack()); ns:ShowSettingGoals() end }
    end
    return ns:ShowList("SettingGoals", "Settings by goal", lines, "One click each. Point at one to see what it changes; Back puts them all as they were.", 440, 230)
end
function ns:WantCommand(text)
    local w = Word(text)
    if w == "back" then
        ns:Print("%d settings put back. Some show after a |cffffff00/reload|r.", ns:SettingGoalBack())
        return
    end
    local g = ns.SettingGoal(w)
    if g then GoalSay(g, (ns:ApplySettingGoal(g.id))); return end
    ns:ShowSettingGoals()
end

------------------------------------------------------------------------------------------
-- (15.0, idea 159) The tour of the main windows (/fgui tour windows): the settings, their search, Tools,
-- every command, your characters, gold and what is new, each opened in turn with a card beside it. The
-- first tour (Insight.lua) points at what is on screen; its last card now leads here.
------------------------------------------------------------------------------------------
ns.TOUR_WINDOWS = {
    { title = "Settings", frame = "FantasyGlassUIConfig", open = function() ns:ToggleConfig("home") end,
      text = "Type /fgui for the settings. Home has the quick switches and the guide; the list on the left has every category." },
    { title = "Find any setting", frame = "FantasyGlassUIConfig", open = function() ns:ToggleConfig("home") end,
      text = "Type a word in the search at the top, such as bags or bigger, and every setting that matches is listed. Ask the guide on Home answers questions in plain words." },
    { title = "Tools", frame = "FantasyGlassUIConfig", open = function() ns:ToggleConfig("tools") end,
      text = "Every window the add-on has, in groups. Right-click a tool to keep it as a favorite on Home. Shift-click the minimap button for the small Tools menu." },
    { title = "Every command", open = function() return ns:ShowHelp() end, list = "Help",
      text = "/fgui help lists every command, and you can search it. Click a command to put it in the chat box." },
    { title = "Your characters", frame = "FantasyGlassUIAlts", open = function() if ns.ShowCharacters then ns:ShowCharacters() end end,
      text = "All your characters with their level, gold and when you last played them. /fgui alts opens it again." },
    { title = "Gold", open = function() return ns:ShowGold() end,
      text = "Your gold day by day. /fgui ledger shows where it went, and the Guide category of the settings has the ways to make more." },
    { title = "What's new", frame = "FantasyGlassUIPatchNotes", open = function() if ns.ShowPatchNotes then return ns:ShowPatchNotes(ns:PatchNoteEntries(nil, true), 0) end end,
      text = "Each version's changes. A line that names a command has a Try it button that puts it in the chat box. /fgui new opens it again." },
    { title = "Your settings, your way", open = function() return ns:ShowSettingGoals() end,
      text = "Less clutter or more information in one click (/fgui want). /fgui switches shows what is on, /fgui settingcheck finds settings that fight, /fgui shortcuts lists every key." },
}
local tourShown                                                -- the window the last card opened
local function TourHide()
    if tourShown then pcall(tourShown.Hide, tourShown) end
    tourShown = nil
end
function ns:WindowTourStep(i)
    local c = ns.TourCallout and ns.TourCallout()
    local steps = ns.TOUR_WINDOWS
    if not c then return false end
    if not i or i < 1 or i > #steps then c:Hide(); c.ring:Hide(); TourHide(); ns.windowTourAt = nil; return false end
    if ns.Yes(InCombatLockdown()) then
        c:Hide(); c.ring:Hide(); TourHide(); ns.windowTourAt = nil
        ns:Print("The tour waits until the fight is over.")
        return false
    end
    if not ns:LoadOptions() then return false end
    local s = steps[i]
    local ok, got = pcall(s.open)
    local win = ok and type(got) == "table" and got.IsVisible and got or (s.frame and _G[s.frame]) or nil
    if tourShown and tourShown ~= win then TourHide() end
    tourShown = win
    ns.windowTourAt = i
    c.step:SetText(format("%d / %d", i, #steps))
    c.title:SetText(ns:Tr(s.title))
    c.text:SetText(ns:Tr(s.text))
    c:SetHeight(math.max(130, 76 + (c.text:GetStringHeight() or 40)))
    c.next.text:SetText(ns:Tr(i < #steps and "Next" or "Done"))
    c.back:SetShown(i > 1)
    c.onNext = function() ns:WindowTourStep(i + 1) end
    c.onBack = function() ns:WindowTourStep(i - 1) end
    c.onClose = function() ns:WindowTourStep(nil) end
    c:ClearAllPoints(); c.ring:Hide()
    local okV, shown = pcall(function() return win and win:IsVisible() end)
    if okV and ns.Yes(shown) then
        if win.Raise then pcall(win.Raise, win) end
        c:SetPoint("TOPLEFT", win, "TOPRIGHT", 12, -40)          -- (the card is held on screen: Insight.lua)
    else
        c:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
    end
    c:Show()
    return i
end
function ns:StartWindowTour() return ns:WindowTourStep(1) end
function ns:TourCommand(text)
    if Word(text) == "windows" then return ns:StartWindowTour() end
    return ns:StartTour()
end
if type(ns.TOUR) == "table" then                               -- the first tour's last card: the windows come next
    ns.TOUR[#ns.TOUR + 1] = { title = "The main windows", text = "Type /fgui tour windows for a walk through the settings, Tools, the command list, your characters, gold and what is new." }
end

------------------------------------------------------------------------------------------
-- (15.0, idea 162) A profile for each kind of character: main, alt or bank. /fgui chartype bank makes this
-- character a bank character; every bank character shares one profile (made the first time, from your
-- main's, with the fight panels off and the bag, mail and auction helpers on). Alts share one too, and your
-- main keeps its own. The new profile takes over at the next /reload.
------------------------------------------------------------------------------------------
ns.CHAR_TYPE_ORDER = { "MAIN", "ALT", "BANK" }
ns.CHAR_TYPES = {
    MAIN = { label = "Main", profile = "Main", desc = "Your main keeps its own profile, and new characters copy it." },
    ALT  = { label = "Alt", profile = "Alts", desc = "Every alt shares one profile, a copy of your main's." },
    BANK = { label = "Bank", profile = "Bank characters", desc = "Every bank character shares one profile: the fight panels off, the bag, mail and auction helpers on." },
}
ns.BANK_OFF = { "cdTimeline", "cooldownPulse", "roleHUD", "threatMeter", "damageMeter", "bossTimer", "swingTimer", "combatTimer",
                "aggroWarn", "executeLine", "buffAlerts", "buffMissing", "deathRecap", "raidFrames", "ufBoss", "ufArena", "questTracker", "xpBar",
                "focusCastAlert", "imbueReminder", "pullCheck" }
ns.BANK_ON = { "storage", "itemCounts", "mailTools", "mailAlts", "auctionMemory", "auctionScan", "sellHints", "auctionHelper", "goldLedger", "tradeLog" }
-- The profile a kind of character uses, while it is still there.
function ns.CharTypeProfile(root, kind)
    local name = type(root) == "table" and type(root.typeProfiles) == "table" and root.typeProfiles[kind]
    if type(name) == "string" and type(root.profiles) == "table" and type(root.profiles[name]) == "table" then return name end
    return nil
end
-- Make a kind's profile from `source` (a profile's settings). Returns its name.
function ns.MakeCharTypeProfile(root, kind, source)
    local def = ns.CHAR_TYPES[kind]
    local base = ns:Tr(def.profile)
    local name, n = base, 2
    while root.profiles[name] do name = base .. " " .. n; n = n + 1 end
    local db = Copy(source or {})
    if kind == "BANK" then
        for _, k in ipairs(ns.BANK_OFF) do if ns.defaults[k] ~= nil then db[k] = false end end
        for _, k in ipairs(ns.BANK_ON) do if ns.defaults[k] ~= nil then db[k] = true end end
    end
    root.profiles[name] = db
    root.typeProfiles = type(root.typeProfiles) == "table" and root.typeProfiles or {}
    root.typeProfiles[kind] = name
    return name
end
-- This character becomes `kind` (nil: no kind). Returns the profile it uses now and whether that changed.
function ns:SetCharType(kind)
    local root, me = ns.root, ns:CharKey()
    if type(root) ~= "table" or type(root.profiles) ~= "table" then return nil end
    root.charTypes = type(root.charTypes) == "table" and root.charTypes or {}
    root.chars = type(root.chars) == "table" and root.chars or {}
    if kind == nil then root.charTypes[me] = nil; return ns.profile, false end
    if not ns.CHAR_TYPES[kind] then return nil end
    root.charTypes[me] = kind
    local name = ns.CharTypeProfile(root, kind)
    if not name then
        if kind == "MAIN" then
            name = ns.profile                                  -- (your main's own profile becomes the main profile)
            root.typeProfiles = type(root.typeProfiles) == "table" and root.typeProfiles or {}
            root.typeProfiles.MAIN = name
        else
            local main = ns.CharTypeProfile(root, "MAIN")
            name = ns.MakeCharTypeProfile(root, kind, main and root.profiles[main] or ns.db)
        end
    end
    if kind == "MAIN" then root.mainChar = me end
    local changed = name ~= ns.profile
    root.chars[me] = name
    return name, changed
end
function ns:CharTypeOf(char)
    local t = type(ns.root) == "table" and type(ns.root.charTypes) == "table" and ns.root.charTypes[char or ns:CharKey()]
    return ns.CHAR_TYPES[t] and t or nil
end
local function CharTypeSay(kind)
    local name, changed = ns:SetCharType(kind)
    if not name then return end
    if not kind then ns:Print("This character has no kind now; it keeps the profile \"%s\".", name); return end
    if changed then
        ns:Print("%s: a %s character, using the profile \"%s\". Type |cffffff00/reload|r to switch to it.", (ns:CharKey():gsub(" %- .*$", "")), ns:Tr(ns.CHAR_TYPES[kind].label), name)
    else
        ns:Print("%s: a %s character, using the profile \"%s\".", (ns:CharKey():gsub(" %- .*$", "")), ns:Tr(ns.CHAR_TYPES[kind].label), name)
    end
end
function ns:ShowCharTypes()
    local root = ns.root or {}
    local lines, mine = {}, ns:CharTypeOf()
    lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("This character") .. "|r", right = mine and ns:Tr(ns.CHAR_TYPES[mine].label) or ns:Tr("no kind") }
    for _, kind in ipairs(ns.CHAR_TYPE_ORDER) do
        local def, members = ns.CHAR_TYPES[kind], {}
        for char, t in pairs(type(root.charTypes) == "table" and root.charTypes or {}) do
            if t == kind then members[#members + 1] = (tostring(char):gsub(" %- .*$", "")) end
        end
        table.sort(members)
        local profile = ns.CharTypeProfile(root, kind)
        lines[#lines + 1] = {
            left = format(ns:Tr("Make it a %s character"), ns:Tr(def.label)), action = mine ~= kind, tone = mine == kind and "dim" or nil,
            right = profile and ("|cff9aa4b4" .. profile .. "|r") or ("|cff9aa4b4" .. ns:Tr("profile made when first chosen") .. "|r"),
            tip = { ns:Tr(def.label), ns:Tr(def.desc), #members > 0 and (ns:Tr("Characters") .. ": " .. table.concat(members, ", ")) or nil },
            click = function() CharTypeSay(kind); ns:ShowCharTypes() end,
        }
    end
    if mine then lines[#lines + 1] = { left = ns:Tr("No kind for this character"), action = true, click = function() CharTypeSay(nil); ns:ShowCharTypes() end } end
    return ns:ShowList("CharTypes", "Main, alt or bank", lines, "Characters of one kind share a profile. It takes over at the next /reload.", 460, 200)
end
function ns:CharTypeCommand(text)
    local w = Word(text)
    if w == "main" or w == "alt" or w == "bank" then CharTypeSay(w:upper())
    elseif w == "off" or w == "none" then CharTypeSay(nil)
    else ns:ShowCharTypes() end
end

------------------------------------------------------------------------------------------
-- (15.0, idea 163) Layouts from other add-ons: where Bartender4 or Dominos put the action bars, and where
-- ElvUI or Shadowed Unit Frames put your unit frames. Their saved settings can only be read while that
-- add-on is loaded, so this is done with it still on: /fgui importbars <name>, then switch that add-on off
-- in the add-on list and /reload. One /fgui undo takes the whole layout back.
------------------------------------------------------------------------------------------
ns.IMPORT_PAGE_BAR = { [1] = 1, [6] = 2, [5] = 3, [3] = 4, [4] = 5, [13] = 6, [14] = 7, [15] = 8 }   -- action page: our bar (BarEngine.lua)
ns.IMPORT_GAME_BARS = { "MainActionBar", "MultiBarBottomLeft", "MultiBarBottomRight", "MultiBarRight", "MultiBarLeft", "MultiBar5", "MultiBar6", "MultiBar7" }
ns.IMPORT_UNITS = { player = "ufPlayer", target = "ufTarget", targettarget = "ufToT", focus = "ufFocus", pet = "ufPet" }
ns.IMPORT_ELV = { ElvUF_PlayerMover = "ufPlayer", ElvUF_TargetMover = "ufTarget", ElvUF_TargetTargetMover = "ufToT",
                  ElvUF_FocusMover = "ufFocus", ElvUF_PetMover = "ufPet", ElvAB_1 = 1 }
local POINTS = { TOPLEFT = true, TOP = true, TOPRIGHT = true, LEFT = true, CENTER = true, RIGHT = true, BOTTOMLEFT = true, BOTTOM = true, BOTTOMRIGHT = true }
local function Num(v) return type(v) == "number" and not Secret(v) and v == v and v > -10000 and v < 10000 end
-- An AceDB-style table's profile for a character: its own, else "Default".
local function AceProfile(db, char)
    local name = type(db.profileKeys) == "table" and db.profileKeys[char]
    return type(name) == "string" and name or "Default"
end
-- Bartender4: its bars by action page, with their place in screen units.
function ns.ImportReadBartender(db, char)
    local out = {}
    if type(db) ~= "table" then return out end
    local space = type(db.namespaces) == "table" and db.namespaces.ActionBars
    local p = type(space) == "table" and type(space.profiles) == "table" and space.profiles[AceProfile(db, char)]
    local bars = type(p) == "table" and p.actionbars
    for id, cfg in pairs(type(bars) == "table" and bars or {}) do
        local pos = type(cfg) == "table" and cfg.position
        if type(id) == "number" and type(pos) == "table" and Num(pos.x) and Num(pos.y) and cfg.enabled ~= false then
            local point = POINTS[pos.point] and pos.point or "CENTER"
            out[#out + 1] = { page = id, point = point, x = pos.x, y = pos.y }          -- (Bartender keeps them unscaled)
        end
    end
    table.sort(out, function(a, b) return a.page < b.page end)
    return out
end
-- Dominos: the same, its offsets kept in the bar's own scale.
function ns.ImportReadDominos(db, char)
    local out = {}
    if type(db) ~= "table" or type(db.profiles) ~= "table" then return out end
    local p = db.profiles[AceProfile(db, char)]
    for id, cfg in pairs(type(p) == "table" and type(p.frames) == "table" and p.frames or {}) do
        local page = tonumber(id)
        if page and type(cfg) == "table" and Num(cfg.x) and Num(cfg.y) and not cfg.hidden then
            local s = Num(cfg.scale) and cfg.scale > 0 and cfg.scale or 1
            out[#out + 1] = { page = page, point = POINTS[cfg.point] and cfg.point or "CENTER", x = cfg.x * s, y = cfg.y * s }
        end
    end
    table.sort(out, function(a, b) return a.page < b.page end)
    return out
end
-- Shadowed Unit Frames: each unit's place, when it is held by the screen (not by another frame).
function ns.ImportReadShadowed(db, char)
    local out = {}
    if type(db) ~= "table" or type(db.profiles) ~= "table" then return out end
    local p = db.profiles[AceProfile(db, char)]
    for unit, pos in pairs(type(p) == "table" and type(p.positions) == "table" and p.positions or {}) do
        local key = ns.IMPORT_UNITS[unit]
        if key and type(pos) == "table" and Num(pos.x) and Num(pos.y) and (pos.anchorTo == nil or pos.anchorTo == "UIParent")
            and (pos.anchorPoint == nil or pos.anchorPoint == "") and POINTS[pos.point] then
            out[#out + 1] = { key = key, point = pos.point, rel = POINTS[pos.relativePoint] and pos.relativePoint or pos.point, x = pos.x, y = pos.y }
        end
    end
    table.sort(out, function(a, b) return a.key < b.key end)
    return out
end
-- ElvUI: its movers ("BOTTOM,ElvUIParent,BOTTOM,-278,110") for the unit frames and the first bar.
function ns.ImportReadElv(db, char)
    local out = {}
    if type(db) ~= "table" or type(db.profiles) ~= "table" then return out end
    local p = db.profiles[AceProfile(db, char)]
    for mover, s in pairs(type(p) == "table" and type(p.movers) == "table" and p.movers or {}) do
        local target = ns.IMPORT_ELV[mover]
        if target and type(s) == "string" and not Secret(s) then
            local point, anchor, rel, x, y = s:match("^(%u+),([%w_]+),(%u+),(%-?[%d%.]+),(%-?[%d%.]+)$")
            x, y = tonumber(x), tonumber(y)
            if POINTS[point] and POINTS[rel] and (anchor == "ElvUIParent" or anchor == "UIParent") and Num(x) and Num(y) then
                if type(target) == "number" then out[#out + 1] = { page = target, point = point, rel = rel, x = x, y = y }
                else out[#out + 1] = { key = target, point = point, rel = rel, x = x, y = y } end
            end
        end
    end
    table.sort(out, function(a, b) return tostring(a.key or a.page) < tostring(b.key or b.page) end)
    return out
end
ns.IMPORT_SOURCES = {
    { id = "bartender", label = "Bartender4", addon = "Bartender4", db = "Bartender4DB", read = function(d, c) return ns.ImportReadBartender(d, c) end },
    { id = "dominos", label = "Dominos", addon = "Dominos", db = "DominosDB", read = function(d, c) return ns.ImportReadDominos(d, c) end },
    { id = "elvui", label = "ElvUI", addon = "ElvUI", db = "ElvDB", read = function(d, c) return ns.ImportReadElv(d, c) end },
    { id = "shadowed", label = "Shadowed Unit Frames", addon = "ShadowedUnitFrames", db = "ShadowedUFDB", read = function(d, c) return ns.ImportReadShadowed(d, c) end },
}
-- The panel key a bar of page `page` has here: our own bars, or the game's own bars we hold.
function ns.ImportBarKey(page, engine)
    local n = ns.IMPORT_PAGE_BAR[page]
    if not n then return nil end
    if engine then return "fgbar" .. n end
    return "bar_" .. ns.IMPORT_GAME_BARS[n]
end
-- What the panel's scale here will be, to turn screen units into its own.
local function PanelScale(key)
    for _, m in ipairs(ns.movables or {}) do
        if m.key == key then
            local ok, s = pcall(m.frame.GetScale, m.frame)
            if ok and Num(s) and s > 0 then return s end
        end
    end
    local s = tonumber(ns.db.scale and ns.db.scale[key])
    return (s and s > 0) and s or 1
end
-- A source's places as ours: { { key, pos = { point, relPoint, x, y } } }.
function ns.ImportPlan(items, engine, scaleOf)
    scaleOf = scaleOf or PanelScale
    local out, seen = {}, {}
    local allowed = {}
    for _, k in pairs(ns.IMPORT_UNITS) do allowed[k] = true end
    for page in pairs(ns.IMPORT_PAGE_BAR) do allowed[ns.ImportBarKey(page, engine)] = true end
    for _, it in ipairs(type(items) == "table" and items or {}) do
        if type(it) == "table" and not Secret(it) and not Secret(it.key) and not Secret(it.page)
            and not Secret(it.point) and not Secret(it.rel) and POINTS[it.point] and (it.rel == nil or POINTS[it.rel]) and Num(it.x) and Num(it.y) then
            local key = it.key or (it.page and ns.ImportBarKey(it.page, engine))
            if key and allowed[key] and not seen[key] then
                local ok, scale = pcall(scaleOf, key)
                if ok and Num(scale) and scale > 0 and Num(it.x / scale) and Num(it.y / scale) then
                    seen[key] = true
                    out[#out + 1] = { key = key, pos = { it.point, it.rel or it.point, math.floor(it.x / scale * 10 + 0.5) / 10, math.floor(it.y / scale * 10 + 0.5) / 10 } }
                end
            end
        end
    end
    return out
end
-- Which of the sources are loaded now, with their saved settings to read.
function ns.ImportSourcesHere()
    local here = {}
    local isLoaded = C_AddOns and C_AddOns.IsAddOnLoaded
    for _, src in ipairs(ns.IMPORT_SOURCES) do
        local ok, loaded = false, false
        if isLoaded then ok, loaded = pcall(isLoaded, src.addon) end
        if ok and not Secret(loaded) and loaded == true and not Secret(_G[src.db]) and type(_G[src.db]) == "table" then here[#here + 1] = src end
    end
    return here
end
function ns:ImportLayoutFrom(id)
    local src
    for _, s in ipairs(ns.ImportSourcesHere()) do if s.id == id then src = s end end
    if not src then return false, "not loaded" end
    local combatOK, combat = pcall(InCombatLockdown)
    if not combatOK or Secret(combat) or combat ~= false then return false, "fight" end
    local ok, items = pcall(src.read, _G[src.db], ns:CharKey())
    if not ok or type(items) ~= "table" then return false, "unreadable" end
    local planned, plan = pcall(ns.ImportPlan, items, ns.db.barEngine)
    if not planned then return false, "unreadable" end
    if #plan == 0 then return 0 end
    local keys = {}
    for _, p in ipairs(plan) do keys[#keys + 1] = p.key end
    if ns.PushUndo then ns:PushUndo(keys, nil, format(ns:Tr("the layout from %s"), src.label)) end
    ns.db.pos = type(ns.db.pos) == "table" and ns.db.pos or {}
    for _, p in ipairs(plan) do
        ns.db.pos[p.key] = p.pos
        for _, m in ipairs(ns.movables or {}) do
            if m.key == p.key then
                pcall(m.frame.ClearAllPoints, m.frame)
                pcall(m.frame.SetPoint, m.frame, p.pos[1], UIParent, p.pos[2], p.pos[3], p.pos[4])
                if m.onMoved then pcall(m.onMoved) end
            end
        end
    end
    return #plan, src
end
function ns:ImportBarsCommand(text)
    local w = Word(text)
    local here = ns.ImportSourcesHere()
    if w == "" then
        if #here == 0 then
            ns:Print("None of Bartender4, Dominos, ElvUI or Shadowed Unit Frames is loaded. Their layouts can only be read while they are on: switch one on, /reload, and try again.")
            return 0
        end
        local names = {}
        for _, s in ipairs(here) do names[#names + 1] = "|cffffff00/fgui importbars " .. s.id .. "|r" end
        ns:Print("Read a layout from: %s", table.concat(names, ", "))
        return #here
    end
    local n, why = ns:ImportLayoutFrom(w)
    if n == false and why == "fight" then ns:Print("Not during a fight.")
    elseif n == false then ns:Print("That add-on is not loaded, so its layout can't be read. Switch it on, /reload, and try again.")
    elseif n == 0 then ns:Print("Nothing in it this add-on can place: only action bars and your own, target, focus and pet frames are read.")
    else
        ns:Print("%d panels placed where %s had them. Now switch %s off in the add-on list and type |cffffff00/reload|r. |cffffff00/fgui undo|r takes the layout back.", n, why.label, why.label)
    end
    return n
end

------------------------------------------------------------------------------------------
-- (15.0, idea 165) A tip a day: one line in chat after the login line, at most once a day, about something
-- the add-on can do. Its [Tips off] link switches them off (dailyTip); /fgui dailytip shows one now.
------------------------------------------------------------------------------------------
ns.DAILY_TIPS = {
    "/fgui move lets you drag any panel; right-click one there for its own scale.",
    "/fgui undo puts back the last panel move, and /fgui history undoes any one setting.",
    "/fgui ask how do I make the bars bigger answers in plain words and takes you there.",
    "/fgui whatsthis: point at any panel to see which setting made it.",
    "/fgui want less clears away pop-ups and extras in one click; /fgui want back undoes it.",
    "/fgui switches shows every switch that is on and off, section by section.",
    "/fgui settingcheck finds settings that fight each other.",
    "/fgui shortcuts lists every key the add-on has, and which you have set.",
    "/fgui keys shows every action bar with its keys.",
    "/fgui theme <name> wears a theme; /fgui theme back takes it off again.",
    "/fgui main makes this character your main: new characters copy its setup.",
    "/fgui chartype bank gives every bank character one profile of their own.",
    "/fgui resetpart bars puts only the action bars back as they came.",
    "/fgui backup lists the backups made before each update and once a day.",
    "/fgui briefing shows what is waiting: crafts, mail, lockouts and rested experience.",
    "/fgui ledger shows where your gold went, day by day.",
    "/fgui craftqueue lists the materials still to buy for the crafts you want.",
    "/fgui help bags lists only the commands about bags.",
    "/fgui tour windows walks you through the main windows.",
    "Shift-click the minimap button for the Tools menu.",
    "Esc closes every window the add-on opens.",
    "/fgui quiet hides chat, names and the info bar for a screenshot; again to bring them back.",
    "/fgui new shows what is new; each line that names a command can be tried at once.",
    "/fgui check new tries each new feature and says what works.",
}
ns.DAILY_TIP_LINK = "addon:FantasyGlassUITips:off"
function ns.DailyTipDue(db, root, today)
    if type(db) ~= "table" or db.dailyTip == false or db.loginLine == false then return false end
    if type(root) ~= "table" then return false end
    return tonumber(root.dailyTipDay) ~= tonumber(today)
end
function ns.DailyTipPick(n)
    local list = ns.DAILY_TIPS
    n = math.floor(tonumber(n) or 1)
    if n < 1 then n = 1 end
    return list[((n - 1) % #list) + 1], ((n % #list) + 1)
end
function ns.DailyTipText(tip)
    return format(ns:Tr("Tip: %s"), ns:Tr(tip)) .. "  |cff9aa4b4|H" .. ns.DAILY_TIP_LINK .. "|h[" .. ns:Tr("Tips off") .. "]|h|r"
end
function ns:DailyTip(force)
    local root = type(ns.root) == "table" and ns.root or nil
    local today = ns.Today and ns.Today() or 0
    if not root or (not force and not ns.DailyTipDue(ns.db, root, today)) then return false end
    if not force then root.dailyTipDay = today end
    local tip, nextN = ns.DailyTipPick(root.dailyTipNext)
    root.dailyTipNext = nextN
    ns:Print("%s", ns.DailyTipText(tip))
    return tip
end
-- A click on [Tips off].
function ns.DailyTipLink(link)
    if link ~= ns.DAILY_TIP_LINK or type(ns.db) ~= "table" then return false end
    ns.db.dailyTip = false
    ns:Print("Daily tips are off. |cffffff00/fgui dailytip on|r brings them back.")
    return true
end
function ns:DailyTipCommand(text)
    local w = Word(text)
    if w == "off" then ns.db.dailyTip = false; ns:Print("Daily tips are off. |cffffff00/fgui dailytip on|r brings them back.")
    elseif w == "on" then ns.db.dailyTip = true; ns:Print("Daily tips are on: one at login, once a day.")
    else ns:DailyTip(true) end
end
do
    local function OnLink(link) if type(link) == "string" and not Secret(link) then ns.DailyTipLink(link) end end
    if type(SetItemRef) == "function" then
        ns:SecureHook("Daily tip", nil, "SetItemRef", OnLink)
    elseif EventRegistry and EventRegistry.RegisterCallback then
        pcall(EventRegistry.RegisterCallback, EventRegistry, "SetItemRef", function(_, link) OnLink(link) end, ns.DAILY_TIPS)
    end
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:SetScript("OnEvent", ns:Guard("Daily tip", function(self)
        self:UnregisterAllEvents()
        ns:After(7, function()
            if not ns.db or ns.db.role == nil or ns.Yes(InCombatLockdown()) then return end      -- (not before the first setup)
            if ns.CoachActive and ns.CoachActive(ns.root and ns.root.firstWeekCoach, ns.db.coach, time and time() or 0) then return end   -- (the first-week coach has the first days)
            ns:DailyTip()
        end)
    end))
end

------------------------------------------------------------------------------------------
-- (15.0, idea 166) Settings that fight each other: two that cannot both have their way, or one that does
-- nothing because of another. /fgui settingcheck lists them; a click opens the setting.
------------------------------------------------------------------------------------------
local MOTION = { "starcutMotion", "themeMotion", "bubbleMotion" }
local FRAMES_ONLY = { "starcutBars", "starcutButtons", "starcutWindows", "starcutTips" }
local STARCUT_SWITCHES = { "starcutMotion", "starcutAuras", "starcutControls", "starcutGems", "starcutMinimap", "starcutFramesOnly" }
local function Names(db, keys, want)
    local out = {}
    for _, k in ipairs(keys) do if Bool(db[k]) == want then out[#out + 1] = RowName(k) end end
    return out
end
ns.SETTING_CLASHES = {
    { id = "minimapShape", open = "minimapRound", test = function(db) return db.minimapRound and db.minimapDiamond end,
      text = function() return ns:Tr("Round minimap and Diamond minimap are both on. The diamond takes the place of the round one, so Round minimap does nothing.") end },
    { id = "fastLoot", open = "tweakAutoLoot", test = function(db, env) return db.fastLoot and not db.tweakAutoLoot and env.autoLoot == false end,
      text = function() return ns:Tr("Fast loot works only while auto-loot is on, and the game's auto-loot is off: it works only while you hold the auto-loot key.") end },
    { id = "inviteAll", open = "whisperInvite", test = function(db) return db.whisperInviteAll and not db.whisperInvite end,
      text = function() return ns:Tr("Inviting anyone who whispers the word is on, but Invite by whisper is off, so nobody is invited.") end },
    { id = "editTop", open = "chat", test = function(db) return db.chatEditTop and db.chat == false end,
      text = function() return ns:Tr("The typing bar above the chat needs Chat improvements, which is off.") end },
    { id = "meterAuto", open = "meterDock", test = function(db) return db.meterAuto and db.meterDock == false and db.damageMeter ~= false end,
      text = function() return ns:Tr("The damage meter coming out by itself needs its drawer on the chat box, which is off.") end },
    { id = "motion", open = "reduceMotion", test = function(db) return db.reduceMotion and #Names(db, MOTION, true) > 0 end,
      text = function(db) return format(ns:Tr("Reduce motion is on, so these stay still anyway: %s."), table.concat(Names(db, MOTION, true), ", ")) end },
    { id = "framesOnly", open = "starcutFramesOnly", test = function(db) return db.starcutFramesOnly and #Names(db, FRAMES_ONLY, true) > 0 end,
      text = function(db) return format(ns:Tr("Starcut on frames only is on, so these do nothing: %s."), table.concat(Names(db, FRAMES_ONLY, true), ", ")) end },
    { id = "classic", open = "starcutFramesOnly", test = function(db) return db.ufStyle == "CLASSIC" and #Names(db, STARCUT_SWITCHES, true) > 0 end,
      text = function(db) return format(ns:Tr("Your frame style is Classic, so Starcut is off everywhere and these do nothing: %s."), table.concat(Names(db, STARCUT_SWITCHES, true), ", ")) end },
    { id = "themes", open = "themeRules", note = true, test = function(db) return db.themeRules and db.themeByPlace end,
      text = function() return ns:Tr("Theme rules and Theme by place both change your theme as you play: while a rule holds, its theme wins; the place's comes back when none does.") end },
}
-- What fights, in `db`: { { id, text, open, note } }. `env.autoLoot`: the game's auto-loot (nil: not known);
-- `env.conflict(key)`: the add-on another feature is left to.
function ns.SettingClashes(db, env)
    db, env = db or ns.db, env or {}
    local out = {}
    if type(db) ~= "table" then return out end
    for _, c in ipairs(ns.SETTING_CLASHES) do
        local ok, hit = pcall(c.test, db, env)
        if ok and hit then
            local okT, text = pcall(c.text, db)
            out[#out + 1] = { id = c.id, text = okT and text or c.id, open = c.open, note = c.note }
        end
    end
    if type(env.conflict) == "function" then
        local keys = {}
        for key in pairs(ns.featureLabels or {}) do keys[#keys + 1] = key end
        table.sort(keys)
        for _, key in ipairs(keys) do
            local addon = db[key] and env.conflict(key)
            if type(addon) == "string" then
                out[#out + 1] = { id = "addon:" .. key, open = key, note = true,
                    text = format(ns:Tr("%s is on, but %s does that job, so it is left to it. /fgui conflicts off makes both run."), RowName(key), addon) }
            end
        end
    end
    return out
end
local function ClashEnv()
    local env = {}
    if type(GetCVarBool) == "function" then
        local ok, v = pcall(GetCVarBool, "autoLootDefault")
        if ok and not Secret(v) then env.autoLoot = Bool(v) end
    end
    if ns.ConflictFor then env.conflict = function(key) return ns:ConflictFor(key) end end
    return env
end
function ns:ShowSettingsCheck()
    if ns.LoadOptions then pcall(ns.LoadOptions, ns) end
    local found = ns.SettingClashes(ns.db, ClashEnv())
    local fights = 0
    for _, f in ipairs(found) do if not f.note then fights = fights + 1 end end
    local lines = {}
    lines[1] = { left = fights == 0 and ns:Tr("No settings fight each other.") or format(ns:TrN(fights, "%d setting fights another.", "%d settings fight each other."), fights),
                 tone = fights == 0 and "good" or "warn" }
    for _, f in ipairs(found) do
        lines[#lines + 1] = { left = f.text, wrap = true, indent = 8, tone = f.note and "dim" or nil, action = not f.note,
            tip = { RowName(f.open), ns:Tr("Click to open this setting.") }, click = function() ns:OpenSettingRow(f.open) end }
    end
    local w = ns:ShowList("SettingsCheck", "Settings check", lines, "Settings that cannot both have their way. Grey lines are only notes.", 560, math.min(420, 90 + #lines * 36))
    return fights, found, w
end

------------------------------------------------------------------------------------------
-- (15.0, idea 167) Reset one part: only the action bars, only the unit frames or only the bags go back to
-- how they came: their switches, their settings and where their panels are. Typed (or clicked) twice;
-- /fgui resetpart back puts the settings back, /fgui undo the panels.
------------------------------------------------------------------------------------------
ns.RESET_PART_ORDER = { "bars", "frames", "bags" }
ns.RESET_PARTS = {
    bars   = { label = "Action bars", sections = { "frames:Action bars" }, keys = { "bars", "barFade", "barScale" },
               panels = { "^fgbar%d+$", "^bar_", "^fgstance$", "^menu$" } },
    frames = { label = "Unit frames", sections = { "frames:Your frames", "frames:Party, boss and arena", "frames:Raid frames", "frames:Numbers on frames" },
               keys = { "ufW", "partyW", "raidSort" }, panels = { "^uf", "^raid$" } },
    bags   = { label = "Bags", sections = { "items:Bags and bank", "items:Bag sections" }, keys = { "bagSortBy", "bagSlotsShown", "bankSlotsShown" },
               panels = { "^bags$", "^bank$" } },
}
-- The settings a part puts back: its sections' switches and rows that are settings, and its own list.
function ns:ResetPartKeys(part)
    local def = ns.RESET_PARTS[part]
    if not def then return {} end
    local keys, seen = {}, {}
    local function Add(k) if type(k) == "string" and ns.defaults[k] ~= nil and not seen[k] then seen[k] = true; keys[#keys + 1] = k end end
    if ns.LoadOptions and ns:LoadOptions() and ns.SettingsSection then
        for _, id in ipairs(def.sections) do
            local sec = ns:SettingsSection(id)
            if type(sec) == "table" then
                for _, k in ipairs(sec.keys or {}) do Add(k) end
                for _, k in ipairs(sec.rows or {}) do Add(k) end
            end
        end
    end
    for _, k in ipairs(def.keys) do Add(k) end
    table.sort(keys)
    return keys
end
-- The panels a part holds: every key it has a place, size or "show" for, and every such panel on screen.
function ns.ResetPartPanels(part, db, movables)
    local def = ns.RESET_PARTS[part]
    local out, seen = {}, {}
    if not def then return out end
    local function Take(k)
        if type(k) ~= "string" or seen[k] then return end
        for _, pat in ipairs(def.panels) do if k:find(pat) then seen[k] = true; out[#out + 1] = k; return end end
    end
    for _, t in ipairs({ db.pos, db.scale, db.panelShow }) do
        if type(t) == "table" then for k in pairs(t) do Take(k) end end
    end
    for _, m in ipairs(movables or {}) do Take(m.key) end
    table.sort(out)
    return out
end
local resetAsked = {}
function ns:ResetPart(part, now)
    local def = ns.RESET_PARTS[part]
    if not def then return false end
    if ns.Yes(InCombatLockdown()) then ns:Print("Not during a fight."); return false end
    now = now or GetTime()
    if resetAsked.part ~= part or now - (resetAsked.at or 0) > 10 then
        resetAsked.part, resetAsked.at = part, now
        ns:Print("This puts %s back to how they came: their switches, settings and places. Type |cffffff00/fgui resetpart %s|r again within ten seconds to do it.", ns:Tr(def.label), part)
        return false
    end
    resetAsked.part, resetAsked.at = nil, nil
    return ns:ResetPartNow(part)
end
function ns:ResetPartNow(part)
    local def = ns.RESET_PARTS[part]
    if not def then return false end
    if ns.Yes(InCombatLockdown()) then ns:Print("Not during a fight."); return false end
    local keys, panels = ns:ResetPartKeys(part), ns.ResetPartPanels(part, ns.db, ns.movables)
    local values = {}
    for _, k in ipairs(keys) do
        values[k] = Copy(ns.db[k])
        ns.db[k] = Copy(ns.defaults[k])
    end
    ns.db.partResetBefore = { part = part, values = values, when = time and time() or 0 }
    if #panels > 0 and ns.PushUndo then ns:PushUndo(panels, nil, format(ns:Tr("reset %s"), ns:Tr(def.label))) end
    for _, k in ipairs(panels) do
        if type(ns.db.pos) == "table" then ns.db.pos[k] = nil end
        if type(ns.db.scale) == "table" then ns.db.scale[k] = nil end
        if type(ns.db.panelShow) == "table" then ns.db.panelShow[k] = nil end
        for _, m in ipairs(ns.movables or {}) do
            if m.key == k then
                pcall(m.frame.SetScale, m.frame, 1)
                if m.onReset then pcall(m.onReset)
                elseif m.home then
                    pcall(m.frame.ClearAllPoints, m.frame)
                    pcall(m.frame.SetPoint, m.frame, m.home[1], UIParent, m.home[2], m.home[3], m.home[4])
                end
            end
        end
    end
    ns:Print("%s are back as they came (%d settings, %d panels). Type |cffffff00/reload|r to finish. |cffffff00/fgui resetpart back|r puts the settings back, |cffffff00/fgui undo|r the panels.", ns:Tr(def.label), #keys, #panels)
    return #keys, #panels
end
function ns:ResetPartBack()
    local b = ns.db and ns.db.partResetBefore
    if type(b) ~= "table" or type(b.values) ~= "table" then ns:Print("Nothing to put back."); return 0 end
    local n = 0
    for k, v in pairs(b.values) do ns.db[k] = Copy(v); n = n + 1 end
    ns.db.partResetBefore = nil
    ns:Print("%d settings put back. Type |cffffff00/reload|r to finish.", n)
    return n
end
function ns:ShowResetParts()
    local lines, redraw = {}, nil
    for _, part in ipairs(ns.RESET_PART_ORDER) do
        local def = ns.RESET_PARTS[part]
        local label = format(ns:Tr("Reset %s"), ns:Tr(def.label))
        local line = ns.ConfirmLine(label, ns:Tr("Click again to reset"), function()
            ns:ResetPartNow(part)                                    -- (the line asked twice already)
        end, function() if redraw then redraw() end end)
        line.tip = { label, format(ns:Tr("%d settings and every %s panel back to how they came."), #ns:ResetPartKeys(part), ns:Tr(def.label)) }
        lines[#lines + 1] = line
    end
    local w
    redraw = function() if w and w.SetLines then w:SetLines(lines) end end
    w = ns:ShowList("ResetParts", "Reset one part", lines, "Click twice. Everything else stays as it is.", 380, 160)
    return w
end
function ns:ResetPartCommand(text)
    local w = Word(text)
    if w == "back" then return ns:ResetPartBack() end
    if ns.RESET_PARTS[w] then return ns:ResetPart(w) end
    return ns:ShowResetParts()
end

------------------------------------------------------------------------------------------
-- (15.0, idea 168) Every key in one window (/fgui shortcuts): the add-on's key bindings and what each is
-- set to, then the keys and clicks that are always there.
------------------------------------------------------------------------------------------
ns.FIXED_SHORTCUTS = {
    { "Esc", "closes every window the add-on opens" },
    { "Ctrl+Z", "in move mode: puts back the last move, nudge, resize or reset" },
    { "Shift", "while dragging a panel in move mode: place it freely, off the grid" },
    { "Tab, Shift+Tab, Enter", "with a talk, quest, vendor or mailbox window open: go through its buttons and press one (keyboard control of windows)" },
    { "Left-click the minimap button", "the settings" },
    { "Right-click the minimap button", "move your panels" },
    { "Shift-click the minimap button", "the Tools menu" },
    { "Ctrl-click the minimap button", "ways to make gold" },
    { "Alt-click a name in chat", "invite that player" },
    { "Right-click in the bag window", "sell, store, trade or use the item, as the game's own bags do" },
}
-- The add-on's key bindings: { { command, name, keys = { "CTRL-F" } } }.
function ns.ShortcutBindings(getN, get)
    getN, get = getN or GetNumBindings, get or GetBinding
    local out = {}
    if type(getN) ~= "function" or type(get) ~= "function" then return out end
    local okN, n = pcall(getN)
    if not okN or type(n) ~= "number" or Secret(n) then return out end
    for i = 1, math.min(n, 2000) do
        local ok, cmd, _, k1, k2 = pcall(get, i)
        if ok and type(cmd) == "string" and not Secret(cmd) and (cmd:find("^FANTASYGLASSUI") or cmd:find("^CLICK FantasyGlassUI")) then
            local name = _G["BINDING_NAME_" .. cmd]
            local keys = {}
            for _, k in ipairs({ k1, k2 }) do if type(k) == "string" and not Secret(k) and k ~= "" then keys[#keys + 1] = k end end
            out[#out + 1] = { command = cmd, name = type(name) == "string" and name or cmd, keys = keys }
        end
    end
    return out
end
local function KeyText(k)
    if type(GetBindingText) == "function" then
        local ok, t = pcall(GetBindingText, k, "KEY_", true)
        if ok and type(t) == "string" and not Secret(t) and t ~= "" then return t end
    end
    return k
end
function ns.ShortcutLines()
    local lines, set = {}, 0
    local binds = ns.ShortcutBindings()
    lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("Key bindings") .. "|r", right = "|cff9aa4b4" .. ns:Tr("Esc > Key Bindings > AddOns") .. "|r" }
    for _, b in ipairs(binds) do
        local keys = {}
        for _, k in ipairs(b.keys) do keys[#keys + 1] = KeyText(k) end
        if #keys > 0 then set = set + 1 end
        lines[#lines + 1] = { left = ns:Tr(b.name), indent = 8, tone = #keys == 0 and "dim" or nil,
            right = #keys > 0 and ("|cffffd100" .. table.concat(keys, ", ") .. "|r") or ("|cff9aa4b4" .. ns:Tr("not set") .. "|r"),
            tip = { ns:Tr(b.name), ns:Tr("Set it in the game's menu: Esc, Key Bindings, AddOns, Fantasy Glass UI.") } }
    end
    if #binds == 0 then lines[#lines + 1] = { left = ns:Tr("The game did not list the key bindings."), tone = "dim", indent = 8 } end
    lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("Always there") .. "|r" }
    for _, s in ipairs(ns.FIXED_SHORTCUTS) do
        lines[#lines + 1] = { left = "|cffffd100" .. ns:Tr(s[1]) .. "|r  " .. ns:Tr(s[2]), wrap = true, indent = 8 }
    end
    return lines, set, #binds
end
function ns:ShowShortcuts()
    local lines, set, total = ns.ShortcutLines()
    return ns:ShowList("Shortcuts", "Keys and shortcuts", lines, format(ns:Tr("%d of %d key bindings set. /fgui keys shows your action bars' keys."), set, total), 560, 440)
end

------------------------------------------------------------------------------------------
-- (15.0, idea 169) The switches at a glance (/fgui switches): how many are on in each section, which ones
-- (point at a line), and those not running yet: waiting for a /reload, left to another add-on, or stopped
-- after an error.
------------------------------------------------------------------------------------------
function ns.SwitchSummary(db)
    db = db or ns.db
    local out = { sections = {}, on = 0, total = 0, waiting = {} }
    for _, cat in ipairs(ns.settingsCategories or {}) do
        for _, sec in ipairs(cat.sections or {}) do
            local s = { id = sec.id, title = ns:Tr(cat.title) .. SEP .. ns:Tr(sec.title), on = {}, off = {} }
            for _, k in ipairs(sec.keys or {}) do
                if not (ns.FeatureHidden and ns:FeatureHidden(k)) then
                    if db[k] then s.on[#s.on + 1] = k else s.off[#s.off + 1] = k end
                end
            end
            if #s.on + #s.off > 0 then
                out.sections[#out.sections + 1] = s
                out.on, out.total = out.on + #s.on, out.total + #s.on + #s.off
            end
        end
    end
    -- a switch that has a section of its own rather than a row (Theme by place): under "Other switches"
    local counted, other = {}, { title = ns:Tr("Other switches"), on = {}, off = {} }
    for _, s in ipairs(out.sections) do
        for _, k in ipairs(s.on) do counted[k] = true end
        for _, k in ipairs(s.off) do counted[k] = true end
    end
    for _, group in ipairs(ns.featureGroups or {}) do
        for _, opt in ipairs(group[2] or {}) do
            local k = opt[1]
            if not counted[k] and not (ns.FeatureHidden and ns:FeatureHidden(k)) then
                counted[k] = true
                if db[k] then other.on[#other.on + 1] = k else other.off[#other.off + 1] = k end
                other.open = other.open or k
            end
        end
    end
    if #other.on + #other.off > 0 then
        out.sections[#out.sections + 1] = other
        out.on, out.total = out.on + #other.on, out.total + #other.on + #other.off
    end
    if not ns.safeMode then
        local seen = {}
        for _, m in ipairs(ns.modules or {}) do
            local k = m.key
            if k and not seen[k] and ns.featureLabels and ns.featureLabels[k] and not (ns.featureInstant and ns.featureInstant[k]) then
                seen[k] = true
                local want, running = Bool(db[k]), Bool(ns.loaded and ns.loaded[k])
                if want ~= running then
                    local addon = want and ns.ConflictFor and ns:ConflictFor(k)
                    local stopped = want and ((ns.featureStopped and ns.featureStopped[k]) or (ns.initializationFailures and ns.initializationFailures[k]))
                    out.waiting[#out.waiting + 1] = { key = k, want = want, why = addon and "addon" or stopped and "stopped" or "reload", addon = addon }
                end
            end
        end
        table.sort(out.waiting, function(a, b) return a.key < b.key end)
    end
    return out
end
function ns:ShowSwitchSummary()
    if not (ns.LoadOptions and ns:LoadOptions()) then return false end
    local sum = ns.SwitchSummary()
    local lines = {}
    lines[1] = { left = format(ns:Tr("%d of %d switches on"), sum.on, sum.total), tone = "@accent" }
    for _, w in ipairs(sum.waiting) do
        local why = w.why == "addon" and format(ns:Tr("left to %s"), w.addon) or w.why == "stopped" and ns:Tr("stopped after an error (/fgui errors)")
            or (w.want and ns:Tr("on after a /reload") or ns:Tr("off after a /reload"))
        lines[#lines + 1] = { left = RowName(w.key), right = "|cff9aa4b4" .. why .. "|r", tone = "warn", indent = 8 }
    end
    for _, s in ipairs(sum.sections) do
        local onNames, offNames = {}, {}
        for _, k in ipairs(s.on) do onNames[#onNames + 1] = RowName(k) end
        for _, k in ipairs(s.off) do offNames[#offNames + 1] = RowName(k) end
        local tip = { s.title }
        if #onNames > 0 then tip[#tip + 1] = "|cff33ff66" .. ns:Tr("On") .. ":|r " .. table.concat(onNames, ", ") end
        if #offNames > 0 then tip[#tip + 1] = "|cff9aa4b4" .. ns:Tr("Off") .. ":|r " .. table.concat(offNames, ", ") end
        lines[#lines + 1] = { left = s.title, right = format("%d / %d", #s.on, #s.on + #s.off), tone = #s.on == 0 and "dim" or nil,
            tip = tip, click = function() if s.id then pcall(ns.ToggleConfig, ns, s.id) elseif s.open then ns:OpenSettingRow(s.open) end end }
    end
    return ns:ShowList("SwitchSummary", "Switches at a glance", lines, "Point at a section for its switches; click to open it.", 520, 440)
end

------------------------------------------------------------------------------------------
-- (15.0, idea 157) The quick setup (three questions, with "Show me more" for the whole setup) lives with
-- the options (SetupQuick15.lua); this opens it from here.
------------------------------------------------------------------------------------------
function ns:ShowQuickSetup()
    if ns.LoadOptions and ns:LoadOptions() and ns.QuickSetupShow then return ns:QuickSetupShow() end
    return false
end

------------------------------------------------------------------------------------------
-- (15.0, idea 170) The patch notes' "Try it": the command a note line names (its first /fgui one that
-- is a real command, as long as it is), to put in the chat box.
------------------------------------------------------------------------------------------
local known, knownN
function ns.KnownCommands()
    local list = ns.commandRegistry and ns.commandRegistry.helpLines and ns.commandRegistry.helpLines() or ns.helpLines or {}
    if known and knownN == #list then return known end
    known, knownN = {}, #list
    for _, line in ipairs(list) do
        if type(line) == "table" and type(line[1]) == "string" then
            for part in line[1]:gmatch("[^,]+") do                -- ("/fgui a, /fgui b": each)
                local cmd = ns.Trim(part):gsub("%s*[%[<].*$", "")
                if cmd:find("^/fgui ") then known[cmd] = true end
            end
        end
    end
    return known
end
function ns.PatchNoteCommand(text, have)
    if type(text) ~= "string" or Secret(text) then return nil end
    have = have or ns.KnownCommands()
    local at = text:find("/fgui ", 1, true)
    while at do
        local words = {}
        for word in text:sub(at + 6):gmatch("%S+") do
            local clean = word:match("^([%l%d]+)")
            if not clean or #words >= 3 then break end
            words[#words + 1] = clean
            if clean ~= word then break end                       -- (a comma or a bracket ends it)
        end
        for n = #words, 1, -1 do
            local cmd = "/fgui " .. table.concat(words, " ", 1, n)
            if have[cmd] then return cmd end
        end
        at = text:find("/fgui ", at + 6, true)
    end
    return nil
end
function ns.PatchNoteTry(cmd)
    if type(cmd) ~= "string" then return false end
    if ChatFrameUtil and type(ChatFrameUtil.OpenChat) == "function" then return (pcall(ChatFrameUtil.OpenChat, cmd .. " ")) end
    return false
end
