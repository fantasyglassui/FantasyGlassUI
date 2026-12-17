-- Part of Fantasy Glass UI, kept in a second folder that the game loads only when it is needed (the
-- first time the options, the setup or the self-check is asked for). The main add-on shares its
-- table as the global FantasyGlassUI; everything here hangs off that.
local ns = _G.FantasyGlassUI
if type(ns) ~= "table" then return end

-- (15.0, idea 157) The setup in three questions: how much the add-on does, your role, and glass, fantasy or
-- celestial. It opens at the first login (/fgui quicksetup any time); each answer applies as you click, Done
-- finishes, and "Show me more" opens the whole setup (Setup.lua), where everything chosen here is already
-- marked. Nothing is reloaded for you: what needs a /reload says so.
ns.QUICK_SETUP = {
    { id = "much", label = "How much should Fantasy Glass UI do?", choices = {
        { "STANDARD", "The whole interface" }, { "RESTYLE", "Just restyle the game's own" }, { "MINIMAL", "Minimal" } } },
    { id = "role", label = "Your role", choices = {
        { "TANK", "Tank" }, { "HEALER", "Healer" }, { "DAMAGE", "Damage" }, { "NONE", "No role" } } },
    { id = "look", label = "Your look", choices = {
        { "GLASS", "Glass" }, { "FANTASY", "Fantasy" }, { "CELESTIAL", "Celestial" } } },
}
local needReload = false
local function Family(key)
    local t = ns.themes and ns.themes[key]
    if type(t) ~= "table" or t.custom then return nil end
    return (t.style == "GLASS") and "GLASS" or (t.style == "CELESTIAL") and "CELESTIAL" or "FANTASY"
end
-- The first theme of a family, in the order the picker lists them.
function ns.QuickSetupTheme(family)
    for _, key in ipairs(ns.themeOrder or {}) do
        if Family(key) == family then return key end
    end
end
-- What a question's answer is now (nil: none of its choices).
function ns:QuickSetupCurrent(q)
    if q == "much" then return ns.CurrentPreset and ns:CurrentPreset() or nil end
    if q == "role" then return ns.db.role end
    if q == "look" then return Family(ns.db.theme or "SMOKE") end
end
-- Answer a question. Returns how many settings changed.
function ns:QuickSetupPick(q, value)
    local valid = false
    for _, question in ipairs(ns.QUICK_SETUP) do
        if question.id == q then for _, choice in ipairs(question.choices) do if choice[1] == value then valid = true end end end
    end
    if not valid then return 0 end
    local changed = 0
    if q == "much" then
        changed = ns.ApplyPreset and ns:ApplyPreset(value) or 0
        if changed > 0 then needReload = true end
    elseif q == "role" then
        local old = ns.db.role
        if old == value then return 0 end
        -- Role selection in focused onboarding selects the role, not a bundle of unrelated tools.
        ns:SetRole(value)
        changed = 1
    elseif q == "look" then
        if Family(ns.db.theme or "SMOKE") == value then return 0 end
        local key = ns.QuickSetupTheme(value)
        local t = key and ns.themes[key]
        if not t then return 0 end
        ns.db.theme = key
        ns.db.accent = t.accent or ns.db.accent
        if ns.NoteRecentTheme then pcall(ns.NoteRecentTheme, key) end
        local ok, done = pcall(ns.Retheme, ns)
        if not (ok and done) then needReload = true end            -- (glass <-> fantasy finishes at the reload)
        changed = 1
    end
    return changed
end
function ns.QuickSetupNeedsReload() return needReload end
-- Done (or closed): never asked again at login; what needs a /reload says so.
function ns:QuickSetupDone()
    if not ns.db.role then ns:SetRole("NONE") end
    ns.db.setupDone = true
    if needReload then
        needReload = false
        if type(ns.root) == "table" then ns.root.setupJustFinished = true end     -- (the tour, after the reload)
        ns:Print("Setup done. Type |cffffff00/reload|r to put all of it in place.")
        return true
    end
    ns:Print("Setup done. Everything is in |cffffff00/fgui|r whenever you want to change it.")
    if ns.StartTour and not ns.db.tourDone and not ns.Yes(InCombatLockdown()) then ns:After(1, function() ns:StartTour() end) end
    return false
end

local frame
local marks = {}
local function MarkAll()
    for _, m in ipairs(marks) do pcall(m) end
end
local function Build()
    local S = math.max(1, tonumber(ns.fontScale) or 1)                 -- (15.5) larger text: the window grows with its words
    local function Z(v) return math.floor(v * S + 0.5) end
    local W = math.floor(560 * math.min(S, 1.4) + 0.5)
    frame = CreateFrame("Frame", "FantasyGlassUIQuickSetup", UIParent, ns.template)
    frame:SetSize(W, Z(330))
    frame:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
    frame:SetFrameStrata("DIALOG")
    frame:SetBackdrop(ns.BACKDROP)
    ns:Paint(frame, "SetBackdropColor", "window", 0.97)
    ns:Paint(frame, "SetBackdropBorderColor", "@border", 1)
    ns:Dress(frame)
    frame:EnableMouse(true)
    frame:SetMovable(true); if frame.SetClampedToScreen then frame:SetClampedToScreen(true) end
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    ns.GameInsert(UISpecialFrames, "UISpecialFrames", "FantasyGlassUIQuickSetup")
    if ns.StarcutWindow then pcall(ns.StarcutWindow, frame) end

    local title = frame:CreateFontString(nil, "OVERLAY")
    ns:Font(title, 18, true)
    title:SetPoint("TOPLEFT", 24, -18)
    title:SetText(ns:Tr("Welcome to Fantasy Glass UI"))
    ns:Paint(title, "SetTextColor", "@accent")
    local sub = frame:CreateFontString(nil, "OVERLAY")
    ns:Font(sub, 12)
    sub:SetPoint("TOPLEFT", 24, -(18 + Z(26)))
    sub:SetWidth(W - 48)
    sub:SetJustifyH("LEFT")
    sub:SetText(ns:Tr("Three questions. Each answer applies as you click, and all of it can be changed later in /fgui."))
    ns:Paint(sub, "SetTextColor", "dim")
    local close = ns:CreateButton(frame, "X", 22, 22, function() frame:Hide() end)
    close:SetPoint("TOPRIGHT", -10, -10)
    close.suiNavLabel, close.suiNavLast = ns:Tr("Close"), true          -- (15.5) the keys reach the answers first, Close last

    local y = -Z(78)
    for _, q in ipairs(ns.QUICK_SETUP) do
        local label = frame:CreateFontString(nil, "OVERLAY")
        ns:Font(label, 13, true)
        label:SetPoint("TOPLEFT", 24, y)
        label:SetText(ns:Tr(q.label))
        ns:Paint(label, "SetTextColor", "@accent")
        local n = #q.choices
        local bw = math.floor((W - 48 - (n - 1) * 8) / n)
        local buttons = {}
        local function Mark()
            local now = ns:QuickSetupCurrent(q.id)
            for key, b in pairs(buttons) do
                b.picked = (key == now)
                if b.picked then ns:Paint(b, "SetBackdropBorderColor", "@accent", 1) else ns:Paint(b, "SetBackdropBorderColor", "@border", 1) end
            end
        end
        for i, c in ipairs(q.choices) do
            local b = ns:CreateButton(frame, c[2], bw, Z(28), function()
                ns:QuickSetupPick(q.id, c[1])
                MarkAll()
            end)
            b:SetPoint("TOPLEFT", 24 + (i - 1) * (bw + 8), y - Z(22))
            ns:HookScriptOn("Quick setup", b, "OnLeave", function(self) if self.picked then ns:Paint(self, "SetBackdropBorderColor", "@accent", 1) end end)
            local role = ns.roles[c[1]]
            if role and b.text then
                b.suiTextColor = role.color  -- existing button renderer preserves this on hover and repaint
                ns:Unpaint(b.text,"SetTextColor");b.text:SetTextColor(role.color[1], role.color[2], role.color[3])
            elseif q.id == "look" then
                local family=c[1]
                b.suiTip=function()
                    local key=Family(ns.db.theme)==family and ns.db.theme or ns.QuickSetupTheme(family)
                    return key and ns:ThemeName(key,"plain") or ns:Tr(c[2])
                end
            end
            buttons[c[1]] = b
        end
        marks[#marks + 1] = Mark
        y = y - Z(70)
    end

    local note = frame:CreateFontString(nil, "OVERLAY")
    ns:Font(note, 11)
    note:SetPoint("BOTTOMLEFT", 24, 22 + Z(30))
    note:SetWidth(W - 48)
    note:SetJustifyH("LEFT")
    note:SetText(ns:Tr("Language, what you enjoy, comfort and where your frames go are in the whole setup: Show me more."))
    ns:Paint(note, "SetTextColor", "faint")
    local more = ns:CreateButton(frame, "Show me more", Z(160), Z(26), function()
        frame.toFull = true
        frame:Hide()
        ns:ShowSetup(1)
    end)
    more:SetPoint("BOTTOMLEFT", 24, 16)
    local done = ns:CreateButton(frame, "Done", Z(160), Z(26), function() frame:Hide() end)
    done:SetPoint("BOTTOMRIGHT", -24, 16)
    frame:Hide()
    frame:SetScript("OnHide", function(self)
        if rawget(self, "toFull") then self.toFull = nil; return end         -- (the whole setup carries on from here)
        ns:QuickSetupDone()
    end)
end
function ns:QuickSetupShow()
    ns:InitDB()
    if ns.Yes(InCombatLockdown()) then ns:Print("Not during a fight."); return false end
    if not frame then Build() end
    MarkAll()
    frame:Show()
    return frame
end
