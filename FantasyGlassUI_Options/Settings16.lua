-- Part of Fantasy Glass UI, kept in a second folder that the game loads only when it is needed (the
-- first time the options, the setup or the self-check is asked for). The main add-on shares its
-- table as the global FantasyGlassUI; everything here hangs off that.
local ns = _G.FantasyGlassUI
if type(ns) ~= "table" then return end
local O = ns.optUI

------------------------------------------------------------------------------------------
-- (16.0, batch A) Settings:
--   /fgui changed          only the settings that differ from how they came, each with "reset this one" (click twice)
--   /fgui setup layout     the setup again for layout and features; "Your look" is skipped and the look kept
--   Setup, How you play    the packs that fit your choices, as text, with the pack manager a click away
--   settingsShortTree16    (off as it comes) the settings list with its rarely used sections under "More"
--   the search             also names the switches of packs that are not installed (ns.PackSearchHits16)
------------------------------------------------------------------------------------------
local format, type, ipairs, pairs, pcall, tostring = format, type, ipairs, pairs, pcall, tostring
local function Tr(s) return ns:Tr(s) end
local function Fighting() return ns.Yes and ns.Yes(InCombatLockdown()) end

------------------------------------------------------------------------------------------
-- Compare with defaults (idea 9)
------------------------------------------------------------------------------------------
-- Put one setting back as it comes. Returns true when it changed.
function ns:ResetOneSetting16(key)
    if Fighting() then ns:Print("Not during a fight."); return false end
    local want = ns.defaults[key]
    local def = ns.settingRows and ns.settingRows[key]
    if want == nil and type(def) == "table" then want = def.default end
    if want == nil or type(want) == "table" or ns.db[key] == want then return false end
    if O then O.applying = "reset" end
    if type(def) == "table" and type(def.set) == "function" then pcall(def.set, want) else ns.db[key] = want end
    if type(def) == "table" and type(def.apply) == "function" then pcall(def.apply, want) end
    if O then O.applying = nil end
    local reload = ns.featureLabels and ns.featureLabels[key] and not (ns.featureInstant and ns.featureInstant[key])
    if reload and O and O.NeedReload then O.NeedReload(key) end
    if ns.ApplyInstant then pcall(ns.ApplyInstant, ns) end
    if not (ns.featureLabels and ns.featureLabels[key]) and ns.Retheme then pcall(ns.Retheme, ns) end
    if O and O.RefreshAll then pcall(O.RefreshAll) end
    if ns.NoteSettingChanges then pcall(ns.NoteSettingChanges, ns) end      -- (the settings history notes it, with its undo)
    local name = ns.SettingRowName and ns.SettingRowName(key) or key
    if reload then ns:Print("%s is back as it came. Type /reload to finish.", name)
    else ns:Print("%s is back as it came.", name) end
    return true
end
function ns:ShowCompareDefaults16()
    local lines, w = {}, nil
    local function Redraw() if w and w.SetLines then w:SetLines(lines) end end
    local function Build()
        for i = #lines, 1, -1 do lines[i] = nil end
        local list = (O and O.ChangedSettings) and O.ChangedSettings() or {}
        if #list == 0 then lines[1] = { left = Tr("Every setting is as Fantasy Glass UI comes."), tone = "good" } end
        for _, c in ipairs(list) do
            local label = format(Tr("%s: %s (as it comes: %s)"), c.label, tostring(c.now or "?"), tostring(c.was or "?"))
            local line = ns.ConfirmLine(label, format(Tr("Click again to reset %s"), c.label), function()
                ns:ResetOneSetting16(c.key)
                Build(); Redraw()
            end, Redraw)
            line.wrap = true
            line.tip = { c.label, Tr("Click twice to put this one setting back as it comes. The settings history (/fgui history) can undo it.") }
            lines[#lines + 1] = line
        end
    end
    Build()
    w = ns:ShowList("CompareDefaults16", "Settings not as they came", lines, "Only the settings that differ from how they came. Click one twice to reset just that one.", 560, 420)
    return lines
end

------------------------------------------------------------------------------------------
-- Setup again, keep my look (idea 8)
------------------------------------------------------------------------------------------
ns.SETUP_LOOK_KEYS16 = { "theme", "accent", "fontStyle", "fontScale", "ufStyle" }
function ns.SetupLookSnapshot16(db)
    local snap = {}
    for _, k in ipairs(ns.SETUP_LOOK_KEYS16) do snap[k] = { v = db[k] } end
    return snap
end
-- Put the look back (pure on the table). Returns how many changed.
function ns.SetupLookRestore16(db, snap)
    local n = 0
    if type(snap) ~= "table" then return n end
    for k, e in pairs(snap) do
        if type(e) == "table" and db[k] ~= e.v then db[k] = e.v; n = n + 1 end
    end
    return n
end
function ns:SetupKeepLook16()
    local snap = ns.SetupLookSnapshot16(ns.db)
    ns:ShowSetup(2, snap)
    local frame = ns.setupFrame
    if frame and not frame.suiKeepLook16 then
        frame.suiKeepLook16 = true
        local function Restore()
            local kept = ns.setupKeepLook16
            if type(kept) ~= "table" then return end
            if ns.SetupLookRestore16(ns.db, kept) > 0 and ns.Retheme then pcall(ns.Retheme, ns) end
        end
        ns:HookScriptOn("Setup again", frame, "OnHide", function() Restore(); ns.setupKeepLook16 = nil end)
        if frame.finish then ns:HookScriptOn("Setup again", frame.finish, "PreClick", Restore) end
    end
    ns:Print("The setup again, for your layout and features: your theme, accent and lettering stay as they are.")
    return snap
end

------------------------------------------------------------------------------------------
-- Pack picks in the setup (idea 4): under "How you play", the packs that fit, text and a button only.
------------------------------------------------------------------------------------------
local function ChosenStyles()
    local out = {}
    for style in pairs(ns.playStyles or {}) do if ns.PlayStyleOn and ns:PlayStyleOn(style) then out[style] = true end end
    return out
end
function ns.SetupPackText16(picks)
    if type(picks) ~= "table" or #picks == 0 then return "" end
    local names = {}
    for _, pick in ipairs(picks) do
        names[#names + 1] = Tr(pick.pack.label) .. (pick.status and pick.status.installed and (" (" .. Tr("switched off") .. ")") or "")
    end
    return format(Tr("Packs that fit what you chose: %s. They are separate downloads; See packs has the links."), table.concat(names, ", "))
end
local packNote, packButton
local function DrawPackNote()
    if not packNote then return end
    local picks = ns.PackPicks16 and ns.PackPicks16(ChosenStyles()) or {}
    local text = ns.SetupPackText16(picks)
    packNote:SetText(text)
    if text == "" then packNote:Hide(); packButton:Hide() else packNote:Show(); packButton:Show() end
end
local function AddPackNote()
    local page = ns.setupPlayPage
    if packNote or type(page) ~= "table" or not page.CreateFontString then return end
    packNote = page:CreateFontString(nil, "OVERLAY")
    ns:Font(packNote, 11)
    packNote:SetPoint("TOPLEFT", 0, -372)
    packNote:SetWidth(440)
    packNote:SetJustifyH("LEFT")
    ns:Paint(packNote, "SetTextColor", "dim")
    packButton = ns:CreateButton(page, "See packs", 120, 22, function() if ns.ShowPacks16 then ns:ShowPacks16() end end)
    packButton:SetPoint("TOPLEFT", 456, -370)
    ns:HookScriptOn("Setup packs", page, "OnShow", DrawPackNote)
    DrawPackNote()
end
do
    local ShowSetup = ns.ShowSetup
    function ns:ShowSetup(startAt, keepLook)
        local r = ShowSetup(self, startAt, keepLook)
        pcall(AddPackNote)
        return r
    end
    local SetPlayStyle = ns.SetPlayStyle
    if type(SetPlayStyle) == "function" then
        function ns:SetPlayStyle(...)
            local r = SetPlayStyle(self, ...)
            pcall(DrawPackNote)
            return r
        end
    end
end

------------------------------------------------------------------------------------------
-- A shorter settings tree (idea 12): with settingsShortTree16 on, the full list keeps its categories but the
-- sections few people open wait under one "More" entry at the end. The sections keep their ids, so links,
-- the search, bookmarks and resets work as before.
------------------------------------------------------------------------------------------
ns.SHORT_TREE_MORE16 = { "look:Your own theme", "look:Theme by place", "look:Theme rules", "look:Class colors", "look:Away and screenshots",
    "access:Share", "combat:Against other players", "auto:Around the game", "auto:Game settings", "tools:Commands" }
local shortNav, shortByID, shortBySection
function ns.ShortNavigation16()
    if shortNav then return shortNav end
    local rare = {}
    for _, id in ipairs(ns.SHORT_TREE_MORE16) do rare[id] = true end
    shortNav, shortByID, shortBySection = {}, {}, {}
    local more = { id = "short:more", title = "More", desc = "The sections few people open.", sections = {}, icon = "caticons\\tools.tga" }
    for _, cat in ipairs(ns.settingsCategories or {}) do
        if cat.home then
            shortNav[#shortNav + 1] = cat
        else
            local group = { id = cat.id, title = cat.title, desc = cat.desc, icon = cat.icon, guide = cat.guide, allOnly = cat.allOnly, sections = {} }
            for _, sec in ipairs(cat.sections or {}) do
                if rare[sec.id] then more.sections[#more.sections + 1] = sec; shortBySection[sec.id] = more
                else group.sections[#group.sections + 1] = sec; shortBySection[sec.id] = group end
            end
            if #group.sections > 0 then shortNav[#shortNav + 1] = group; shortByID[group.id] = group end
        end
    end
    if #more.sections > 0 then shortNav[#shortNav + 1] = more; shortByID[more.id] = more end
    return shortNav
end
function ns.ShortNavOn16() return type(ns.db) == "table" and ns.db.settingsShortTree16 == true and not ns:SettingsSimple() end
function ns.ShortNavGroup16(sec)
    ns.ShortNavigation16()
    return type(sec) == "table" and shortBySection[sec.id] or nil
end
function ns.ShortNavByID16(id)
    ns.ShortNavigation16()
    return shortByID[id]
end

------------------------------------------------------------------------------------------
-- The search's pack hits (idea 3): ns.PackSearchHits16 (Packs16.lua) with this window's names.
------------------------------------------------------------------------------------------
function ns.SettingsPackHits16(q, limit)
    if not ns.PackSearchHits16 then return {} end
    local ok, hits = pcall(ns.PackSearchHits16, q, limit or 2, ns.featureLabels)
    return ok and hits or {}
end
