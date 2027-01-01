-- Part of Fantasy Glass UI (loaded with the settings window).
local ns = _G.FantasyGlassUI
if type(ns) ~= "table" then return end
local O = ns.optUI
if type(O) ~= "table" then return end

------------------------------------------------------------------------------------------
-- (17.0) The welcome: once per account, the first time 17.0 logs in. Three steps with a live preview beside
-- them: Design (Astral, Royal Sovereign or Glacier, or keep what you wear), Layout (the portrait frame's
-- shape and a round minimap in the slim ring) and Role. A player coming from 16.x is told everything came
-- along; "Skip: keep everything as it was" closes it and puts back anything it changed. Nothing is pressed,
-- bought or sent; a change of theme family finishes when the player types /reload.
------------------------------------------------------------------------------------------
local W, H, SIDE = 900, 520, 330
local DESIGNS = { { key = "SIG_ASTRAL", name = "Astral", family = "Celestial", folder = "astral" },
                  { key = "SIG_ROYAL_SOVEREIGN", name = "Royal Sovereign", family = "Fantasy", folder = "royal_sovereign" },
                  { key = "SIG_GLACIER", name = "Glacier", family = "Glass", folder = "glacier" } }
ns.WELCOME17_DESIGNS = DESIGNS
local STEPS = { "Design", "Layout", "Role" }
local frame, step, before, needReload, layoutApplied = nil, 1, nil, false, false

local function Mark(b, on)
    b.picked = on
    ns:Paint(b, "SetBackdropBorderColor", on and "@accent" or "@border", 1)
end

local function Apply(fn)
    fn()
    if ns.Retheme and not ns:Retheme() then needReload = true end
    if ns.RefreshUnitFrames then pcall(ns.RefreshUnitFrames, ns) end
    if ns.ApplyMinimapShape then pcall(ns.ApplyMinimapShape, ns) end
    if frame then frame.Refresh() end
end

local function PickDesign(key)
    local t = ns.themes and ns.themes[key]
    if not t then return end
    Apply(function()
        ns.db.theme = key
        ns.db.accent = t.accent or ns.db.accent
        if ns.NoteRecentTheme then ns.NoteRecentTheme(key) end
    end)
end

local function Close(keep)
    if not frame then return end
    if not keep and layoutApplied and ns.db.layout17 then ns:ApplyLayout17(true) end      -- (Skip: the panels go back too)
    layoutApplied = false
    if not keep and before and ns.Welcome17Restore(ns.db, before) then
        if ns.Retheme and not ns:Retheme() then needReload = true end
        if ns.RefreshUnitFrames then pcall(ns.RefreshUnitFrames, ns) end
        if ns.ApplyMinimapShape then pcall(ns.ApplyMinimapShape, ns) end
    end
    if type(ns.root) == "table" then ns.root.welcome17Seen = true end
    frame:Hide()
    if needReload then
        ns:Print("Type |cffffff00/reload|r to finish the new look.")
    elseif keep then
        ns:Print("Welcome to 17.0. Everything is in |cffffff00/fgui|r whenever you want to change it.")
    end
end

function ns:CloseWelcome17(keep) Close(keep) end        -- (Skip is Close(false); Done and Escape keep what was picked)

local function Card(parent, w, h)
    local b = CreateFrame("Button", nil, parent, ns.template)
    b:SetSize(w, h)
    b:SetBackdrop(ns.BACKDROP)
    ns:Paint(b, "SetBackdropColor", "bg2", 0.6)
    ns:Paint(b, "SetBackdropBorderColor", "@border", 1)
    return b
end

local function Text(parent, size, color)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    ns:Font(fs, size)
    ns:Paint(fs, "SetTextColor", color or "text")
    return fs
end

local function Build()
    frame = CreateFrame("Frame", "FantasyGlassUIWelcome17", UIParent, ns.template)
    frame:SetSize(W, H)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:SetBackdrop(ns.BACKDROP)
    ns:Paint(frame, "SetBackdropColor", "window", 0.97)
    ns:Paint(frame, "SetBackdropBorderColor", "@accent", 1)
    ns:Dress(frame)
    frame:EnableMouse(true); frame:SetMovable(true); frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving); frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    if frame.SetClampedToScreen then frame:SetClampedToScreen(true) end
    if type(UISpecialFrames) == "table" then ns.GameInsert(UISpecialFrames, "UISpecialFrames", "FantasyGlassUIWelcome17") end   -- Escape closes it (and keeps what you picked)

    local eyebrow = Text(frame, 10, "dim")
    eyebrow:SetPoint("TOPLEFT", 28, -24)
    eyebrow:SetText("FANTASY GLASS UI 17.0")                -- (the name: never translated)
    local title = Text(frame, 24)
    title:SetPoint("TOPLEFT", eyebrow, "BOTTOMLEFT", 0, -6)
    frame.title = title

    -- the steps, top right
    frame.dots = {}
    for i, name in ipairs(STEPS) do
        local t = Text(frame, 12, "dim")
        t:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -28 - (#STEPS - i) * 96, -34)
        t:SetText(i .. "  " .. ns:Tr(name))
        frame.dots[i] = t
    end

    -- the note: what came along (a player from 16.x) or hello (a new one)
    local note = Text(frame, 12)
    note:SetPoint("TOPLEFT", 28, -92)
    note:SetWidth(W - 56)
    note:SetJustifyH("LEFT")
    frame.note = note

    -- the pages, left; the preview, right
    local area = CreateFrame("Frame", nil, frame)
    area:SetPoint("TOPLEFT", 28, -128)
    area:SetSize(W - SIDE - 70, H - 200)
    local side = CreateFrame("Frame", nil, frame, ns.template)
    side:SetPoint("TOPRIGHT", -28, -128)
    side:SetSize(SIDE, H - 200)
    side:SetBackdrop(ns.BACKDROP)
    ns:Paint(side, "SetBackdropColor", "bg", 0.5)
    ns:Paint(side, "SetBackdropBorderColor", "@border", 1)
    local sideHead = Text(side, 10, "dim")
    sideHead:SetPoint("TOPLEFT", 14, -12)
    sideHead:SetText(ns:Tr("Live preview"))
    frame.look = O.MakeLookPreview17(side, 40)

    frame.pages = {}
    -- 1: Design
    local p1 = CreateFrame("Frame", nil, area); p1:SetAllPoints()
    local h1 = Text(p1, 15); h1:SetPoint("TOPLEFT"); h1:SetText(ns:Tr("Pick your design"))
    p1.cards = {}
    for i, d in ipairs(DESIGNS) do
        local c = Card(p1, 150, 130)
        c:SetPoint("TOPLEFT", (i - 1) * 160, -28)
        local crest = c:CreateTexture(nil, "ARTWORK")
        crest:SetTexture(ns.MEDIA .. "starcut\\signature\\" .. d.folder .. "\\crest.tga")
        crest:SetSize(56, 56); crest:SetPoint("TOP", 0, -12)
        local n = Text(c, 14); n:SetPoint("TOP", crest, "BOTTOM", 0, -8); n:SetText(d.name)
        local f = Text(c, 10, "dim"); f:SetPoint("TOP", n, "BOTTOM", 0, -2); f:SetText(ns:Tr(d.family))
        c:SetScript("OnClick", function() PickDesign(d.key) end)
        c.key = d.key
        p1.cards[i] = c
    end
    local more = ns:CreateButton(p1, "All Signature designs", 170, 24, function() Close(true); ns:ToggleConfig("look") end)
    more:SetPoint("TOPLEFT", 0, -172)
    local keep = ns:CreateButton(p1, "Keep my theme", 140, 24, function()
        if before then Apply(function() ns.db.theme, ns.db.accent = before.theme, before.accent end) end
    end)
    keep:SetPoint("LEFT", more, "RIGHT", 8, 0)
    frame.pages[1] = p1

    -- 2: Layout
    local p2 = CreateFrame("Frame", nil, area); p2:SetAllPoints()
    local h2 = Text(p2, 15); h2:SetPoint("TOPLEFT"); h2:SetText(ns:Tr("Portrait frame shape"))
    local s2 = Text(p2, 11, "dim"); s2:SetPoint("TOPLEFT", h2, "BOTTOMLEFT", 0, -4); s2:SetWidth(W - SIDE - 70); s2:SetJustifyH("LEFT")
    s2:SetText(ns:Tr("The frame round your portrait, in your design's own art."))
    p2.shapes = {}
    local names = { DIAMOND = "Diamond", ROUNDED = "Rounded", CLIPPED = "Clipped", SQUARE = "Square" }
    for i, shape in ipairs(ns.PORTRAIT_SHAPES17 or {}) do
        local b = ns:CreateButton(p2, names[shape] or shape, 100, 26, function() Apply(function() ns.db.portraitShape17 = shape end) end)
        b:SetPoint("TOPLEFT", (i - 1) * 106, -48)
        b.shape = shape
        p2.shapes[i] = b
    end
    local h2b = Text(p2, 15); h2b:SetPoint("TOPLEFT", 0, -100); h2b:SetText(ns:Tr("Layout"))
    local s2b = Text(p2, 11, "dim"); s2b:SetPoint("TOPLEFT", h2b, "BOTTOMLEFT", 0, -4); s2b:SetWidth(W - SIDE - 70); s2b:SetJustifyH("LEFT")
    s2b:SetText(ns:Tr("The 17.0 layout puts every panel where the new look has it, sized for your screen: your frame and your target's facing each other, one big action bar, the round minimap in its ring. /fgui layout17 back puts your panels back."))
    p2.round = ns:CreateButton(p2, "The 17.0 layout", 190, 26, function()
        if not ns.db.layout17 then layoutApplied = true; Apply(function() ns:ApplyLayout17() end) end
    end)
    p2.round:SetPoint("TOPLEFT", 0, -160)
    p2.square = ns:CreateButton(p2, "Keep my layout", 160, 26, function()
        if layoutApplied and ns.db.layout17 then layoutApplied = false; Apply(function() ns:ApplyLayout17(true) end) end
    end)
    p2.square:SetPoint("LEFT", p2.round, "RIGHT", 8, 0)
    frame.pages[2] = p2

    -- 3: Role
    local p3 = CreateFrame("Frame", nil, area); p3:SetAllPoints()
    local h3 = Text(p3, 15); h3:SetPoint("TOPLEFT"); h3:SetText(ns:Tr("How do you play?"))
    p3.roles = {}
    for i, key in ipairs(ns.roleOrder or {}) do
        local r = ns.roles[key]
        local c = Card(p3, 150, 124)
        c:SetPoint("TOPLEFT", (i - 1) * 160, -28)
        local n = Text(c, 15); n:SetPoint("TOP", 0, -14); n:SetText(ns:Tr(r.label)); n:SetTextColor(r.color[1], r.color[2], r.color[3])
        local d = Text(c, 10, "dim"); d:SetPoint("TOPLEFT", 10, -40); d:SetPoint("TOPRIGHT", -10, -40); d:SetJustifyH("LEFT")
        d:SetText(ns:Tr(r.desc))
        c:SetScript("OnClick", function() ns.db.role = key; if ns.RefreshRoleHUD then pcall(ns.RefreshRoleHUD) end; frame.Refresh() end)
        c.key = key
        p3.roles[i] = c
    end
    local setup = ns:CreateButton(p3, "The full setup", 150, 24, function() Close(true); if ns.ShowSetup then ns:ShowSetup() end end)
    setup:SetPoint("TOPLEFT", 0, -170)
    frame.pages[3] = p3

    -- the foot: skip, back, continue
    local skip = CreateFrame("Button", nil, frame)
    skip:SetSize(260, 20)
    skip:SetPoint("BOTTOMLEFT", 28, 24)
    local skipText = Text(skip, 12, "dim"); skipText:SetPoint("LEFT"); skipText:SetText(ns:Tr("Skip: keep everything as it was"))
    skip:SetScript("OnClick", function() Close(false) end)
    frame.skip = skip
    local nextB = ns:CreateButton(frame, "Continue", 120, 30, function()
        if step < #STEPS then step = step + 1; frame.Refresh() else Close(true) end
    end)
    nextB:SetPoint("BOTTOMRIGHT", -28, 20)
    local back = ns:CreateButton(frame, "Back", 90, 30, function() if step > 1 then step = step - 1; frame.Refresh() end end)
    back:SetPoint("RIGHT", nextB, "LEFT", -8, 0)
    frame.next, frame.back = nextB, back
    local reload = Text(frame, 11, "dim")
    reload:SetPoint("RIGHT", back, "LEFT", -14, 0)
    frame.reload = reload

    function frame.Refresh()
        local db = ns.db
        for i, p in ipairs(frame.pages) do p:SetShown(i == step) end
        for i, t in ipairs(frame.dots) do ns:Paint(t, "SetTextColor", i == step and "@accent" or "dim") end
        for _, c in ipairs(p1.cards) do Mark(c, db.theme == c.key) end
        for _, b in ipairs(p2.shapes) do Mark(b, (db.portraitShape17 or "DIAMOND") == b.shape) end
        Mark(p2.round, db.layout17 == true)
        for _, c in ipairs(p3.roles) do Mark(c, db.role == c.key) end
        back:SetShown(step > 1)
        nextB.text:SetText(ns:Tr(step < #STEPS and "Continue" or "Done"))
        reload:SetText(needReload and ns:Tr("Type /reload to finish the new look.") or "")
        frame.look:Refresh()
    end
end

function ns:ShowWelcome17()
    if InCombatLockdown and InCombatLockdown() then return false end
    ns:InitDB()
    if not frame then Build() end
    before = ns.Welcome17Snapshot(ns.db)
    needReload, step, layoutApplied = false, 1, false
    local who = UnitName and UnitName("player")
    who = (type(who) == "string" and not ns:IsSecret(who)) and who or ""
    if ns.freshInstall then
        frame.title:SetText(ns:Tr("Welcome to Fantasy Glass UI"))
        frame.note:SetText(ns:Tr("Pick a look, a layout and how you play. You can change any of it later in /fgui."))
    else
        frame.title:SetText(format(ns:Tr("Welcome back, %s"), who))
        frame.note:SetText(ns:Tr("Your settings came along: your switches, layout, packs and commands are exactly as you left them. Pick a new look, or keep yours."))
    end
    frame.Refresh()
    frame:Show()
    return true
end
