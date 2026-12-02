-- Part of Fantasy Glass UI's options folder (see Config.lua): the live preview at the foot of Frames and bars >
-- Starcut (14.0). A bar, a thin bar, three buttons, a diamond with its stars and a small window, drawn with the
-- same pieces as the real ones, on the theme's own ground (the settings window wears a look of its own, so the
-- stage is taken out of it). Whatever a slider or switch on the page changes shows here at once.
local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.FeatureExtras) ~= "table" then return end
local SC = ns.MEDIA .. "starcut\\"

-- What the preview says under its title: why nothing is cut, when that is so.
function ns.StarcutPreviewNote()
    if (ns.db.ufStyle or "STARCUT") == "CLASSIC" then return "The frame style is Classic, so nothing wears Starcut. Choose Starcut under Your frames." end
    if not ns.StarcutFrames() then return "Starcut is not worn right now (see Wear Starcut above)." end
    if ns.db.starcutFramesOnly then return "Starcut on frames only is on: only the diamond and the frames' bars wear it." end
    return ""
end

ns.FeatureExtras.starcutPreview = function(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(736, 150)
    local title = f:CreateFontString(nil, "OVERLAY")
    ns:Font(title, 12, true)
    title:SetPoint("TOPLEFT", 0, 0)
    title:SetText(ns:Tr("Preview"))
    ns:Paint(title, "SetTextColor", "@accent")
    local note = f:CreateFontString(nil, "OVERLAY")
    ns:Font(note, 12)
    -- (14.0) one line after the title, however long the title is in your language ("Предпросмотр"): a note too
    -- long for it is cut short with "...", and the whole of it is on the mouse (a second line ran into the stage)
    note:SetPoint("LEFT", title, "RIGHT", 12, 0)
    local O = ns.optUI
    note:SetWidth(736 - 12 - ((O and O.TextWidth) and math.max(48, O.TextWidth(f, ns:Tr("Preview"), 13)) or 68))
    note:SetJustifyH("LEFT")
    if note.SetWordWrap then note:SetWordWrap(false) end
    ns:Paint(note, "SetTextColor", "dim")
    local noteTip = CreateFrame("Frame", nil, f)
    noteTip:SetAllPoints(note)
    if noteTip.EnableMouse then noteTip:EnableMouse(true) end
    noteTip:SetScript("OnEnter", function(self)
        local text = note:GetText()
        if type(text) ~= "string" or text == "" then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(text, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    noteTip:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local stage = CreateFrame("Frame", nil, f, ns.template)
    ns:SetLook(stage, "theme")                                -- (no such look: what is on the stage wears the theme itself)
    stage:SetPoint("TOPLEFT", 0, -22)
    stage:SetSize(736, 124)
    stage:SetBackdrop(ns.BACKDROP)
    ns:Paint(stage, "SetBackdropColor", "@bg", 1)
    ns:Paint(stage, "SetBackdropBorderColor", "@border", 1)

    -- the diamond: its ground, inner shadow, the family's highlight, its ring, and the three stars
    local d = CreateFrame("Frame", nil, stage)
    d:SetSize(72, 72)
    d:SetPoint("LEFT", 30, 0)
    local function Tex(layer, sub, file, role, alpha)
        local t = d:CreateTexture(nil, layer, nil, sub)
        if file then t:SetTexture(file) end
        t:SetAllPoints(d)
        ns:Paint(t, "SetVertexColor", role, alpha or 1)
        return t
    end
    Tex("BACKGROUND", -7, SC .. "diamond", "bg", 0.95)
    Tex("OVERLAY", 3, SC .. "ring_shade", "@scShade", 1)
    local shine = Tex("OVERLAY", 4, nil, "@scShine", 1)
    Tex("OVERLAY", 5, SC .. "ring", "@scRing", 1)
    local stars = {}
    for i, at in ipairs({ { "TOP", 0, 1 }, { "BOTTOM", 0, -1 }, { "LEFT", -1, 0 } }) do
        local s = stage:CreateTexture(nil, "OVERLAY", nil, 6)
        s:SetTexture(SC .. "star")
        s:SetPoint("CENTER", d, at[1], at[2], at[3])
        ns:Paint(s, "SetVertexColor", "@scRing", 1)
        stars[i] = s
    end

    -- two bars, as a frame's health and power
    local health = ns:NewStatusBar(stage, true)
    health:SetSize(230, 20)
    health:SetPoint("TOPLEFT", d, "TOPRIGHT", 14, -12)
    health:SetValue(0.72)
    health:SetStatusBarColor(0.25, 0.78, 0.42)
    health.scFrame = true                                      -- (a frame's bar: cut with "frames only" too)
    ns:StarcutStyleBar(health, true)
    local power = ns:NewStatusBar(stage, true)
    power:SetSize(198, 9)
    power:SetPoint("TOPLEFT", health, "BOTTOMLEFT", 16, -8)
    power:SetValue(0.55)
    power:SetStatusBarColor(0.30, 0.52, 0.95)
    ns:StarcutStyleBar(power, true)

    -- three buttons, cut like the action buttons
    local ICONS = { "Interface\\Icons\\INV_Misc_Gem_Diamond_01", "Interface\\Icons\\Spell_Nature_StarFall", "Interface\\Icons\\INV_Misc_QuestionMark" }
    for i, icon in ipairs(ICONS) do
        local b = CreateFrame("Frame", nil, stage, ns.template)
        b:SetSize(38, 38)
        b:SetPoint("LEFT", stage, "LEFT", 372 + (i - 1) * 46, 0)
        local tex = b:CreateTexture(nil, "ARTWORK")
        tex:SetAllPoints()
        tex:SetTexture(icon)
        tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        ns:AddBorder(b, 0, 0, 0, 1)
        ns:StarcutFacet(b, { icon = tex })
    end

    -- a small window
    local win = CreateFrame("Frame", nil, stage, ns.template)
    win:SetSize(180, 92)
    win:SetPoint("RIGHT", -18, 0)
    win:SetBackdrop(ns.BACKDROP)
    ns:Paint(win, "SetBackdropColor", "window", 1)
    ns:Paint(win, "SetBackdropBorderColor", "@border", 1)
    local caption = win:CreateFontString(nil, "OVERLAY")
    ns:Font(caption, 12, true)
    caption:SetPoint("TOP", 0, -10)
    caption:SetText(ns:Tr("Window"))
    ns:Paint(caption, "SetTextColor", "@accent")
    pcall(ns.StarcutWindow, win)

    f.stage, f.diamond, f.stars, f.health, f.power, f.window = stage, d, stars, health, power, win
    f.Refresh = function()
        local on = ns.StarcutFrames()
        d:SetShown(on)
        for _, s in ipairs(stars) do s:SetSize(ns.StarcutGem(11), ns.StarcutGem(11)); s:SetShown(on) end
        local file = ns.StarcutLive().file
        if f.shineFile ~= file then f.shineFile = file; shine:SetTexture(SC .. file) end
        note:SetText(ns:Tr(ns.StarcutPreviewNote()))
    end
    ns:OnFrameStyle(function() if f:IsShown() then pcall(f.Refresh) end end)
    ns:OnTheme(function() if f:IsShown() then pcall(f.Refresh) end end)
    ns.starcutPreview = f
    return f, 150
end
