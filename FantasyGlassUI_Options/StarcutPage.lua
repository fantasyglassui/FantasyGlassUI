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
    local ring = Tex("OVERLAY", 5, SC .. "ring", "@scRing", 1)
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
        ring:SetTexture(SC .. ns.StarcutArt("ring"))
        for _, star in ipairs(stars) do star:SetTexture(SC .. ns.StarcutArt("star")) end
        local file = ns.StarcutArt("ring_shine", ns.StarcutLive().file)
        if f.shineFile ~= file then f.shineFile = file; shine:SetTexture(SC .. file) end
        note:SetText(ns:Tr(ns.StarcutPreviewNote()))
    end
    ns:OnFrameStyle(function() if f:IsShown() then pcall(f.Refresh) end end)
    ns:OnTheme(function() if f:IsShown() then pcall(f.Refresh) end end)
    f:HookScript("OnShow", function() pcall(f.Refresh) end)
    pcall(f.Refresh)
    ns.starcutPreview = f
    return f, 150
end

-- Renaissance Studio: static, isolated samples from the shipped art and the actual candidate palette.
-- Do not temporarily change the live db, call Repaint, create live unit frames or animate a sample.
local DESIGN_NAMES = {
    LEGACY="Starcut Legacy", MINIMAL="Starcut Minimal", ROYAL="Starcut Royal",
    CELESTIAL="Starcut Celestial", OBSIDIAN="Starcut Obsidian", FROST="Starcut Frost", COMPETITIVE="Starcut Competitive",
}
local function DesignName(name) return ns:Tr(DESIGN_NAMES[name] or DESIGN_NAMES.LEGACY) end
local COMPONENT_NAMES = {
    portraits="Portraits", bars="Health and resource bars", buttons="Action bars", windows="Windows",
    minimap="Minimap", auras="Buffs and debuffs", groups="Party and raid frames",
}
local function SamplePalette(name)
    local th = ns.theme
    return ns.StarcutPalette(ns.style, th.bg, th.border, th.light, th.accent,
        ns.ColorVision and ns:ColorVision() or nil, ns:IsHighContrast(), nil, name)
end
local function SetSampleArt(tex, role, design, fallback, color, alpha)
    local file = ns.StarcutArt(role, fallback, design)
    if tex.scArtFile ~= file then tex:SetTexture(SC .. file); tex.scArtFile = file end
    tex:SetVertexColor(color[1], color[2], color[3], math.min(1, alpha or color[4] or 1))
end

ns.FeatureExtras.starcutStudio = function(parent)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(736, 630)
    local selected, active, owner, message, staged, liveComponents
    local filter = 1
    local storage = ns.nexusStorage
    local function CurrentOwner() return storage and storage.captureOwner and storage.captureOwner() end
    local function OwnerValid() return owner and storage and storage.sameOwner and storage.sameOwner(owner) end
    local function Visible() return f:IsVisible() end
    local function Label(host, text, x, y, width, size, role)
        local l = host:CreateFontString(nil, "OVERLAY")
        ns:Font(l, size or 12, role == "@accent")
        l:SetPoint("TOPLEFT", x, y); l:SetWidth(width or 736)
        l:SetJustifyH("LEFT"); l:SetText(ns:Tr(text))
        if l.SetWordWrap then l:SetWordWrap(false) end
        ns:Paint(l, "SetTextColor", role or "text")
        return l
    end
    local function Picture(host, layer, file, x, y, w, h, r, g, b, a, sub)
        local t = host:CreateTexture(nil, layer, nil, sub or 0)
        t:SetPoint("TOPLEFT", x, y); t:SetSize(w, h)
        t:SetTexture(file); t:SetVertexColor(r or 1, g or 1, b or 1, a or 1)
        return t
    end
    local function Square(host, file, x, y, w, h, r, g, b, a, sub)
        return Picture(host, "ARTWORK", SC .. file, x, y, w, h, r, g, b, a, sub)
    end
    Label(f, "Design gallery", 0, 0, 736, 16, "@accent")
    Label(f, "Select a design to preview. Apply changes the live interface.", 0, -24, 485, 12, "dim")
    local collections = { "All designs", "Understated designs", "Decorative designs" }
    local understated = { LEGACY=true, MINIMAL=true, COMPETITIVE=true }
    local galleryFilter = ns:CreateButton(f, collections[filter], 238, 26, function()
        if not Visible() or not OwnerValid() then return end
        filter = filter % #collections + 1
        f.Refresh()
    end)
    galleryFilter:SetPoint("TOPLEFT",498,-13)
    local cards = {}
    local function Select(name)
        if not Visible() or not OwnerValid() then return false end
        if not DESIGN_NAMES[name] then return false end
        selected, message = name, nil
        f.Refresh()
        return true
    end
    for i, design in ipairs(ns.STARCUT_DESIGN_ORDER) do
        local name = design
        local card = ns:CreateButton(f, DESIGN_NAMES[name], 100, 88, function() Select(name) end)
        card:SetPoint("TOPLEFT", (i-1)*106, -48)
        card.text:ClearAllPoints(); card.text:SetPoint("BOTTOM", card, "BOTTOM", 0, 8)
        card.ground = Square(card, "diamond", 26, -6, 48, 48, .08, .09, .12, 1)
        card.ring = Square(card, "ring", 26, -6, 48, 48)
        card.gem = Picture(card, "OVERLAY", SC .. "star", 44, -3, 12, 12)
        cards[name] = card
    end
    -- The example stage shows real packaged assets, not live character or target data.
    local stage = CreateFrame("Frame", nil, f, ns.template)
    stage:SetPoint("TOPLEFT", 0, -146); stage:SetSize(736, 174)
    stage:SetBackdrop(ns.BACKDROP)
    ns:Paint(stage, "SetBackdropColor", "bg", 1); ns:Paint(stage, "SetBackdropBorderColor", "@border", 1)
    Label(stage, "Static preview", 12, -8, 330, 12, "dim")
    local portrait = CreateFrame("Frame", nil, stage)
    portrait:SetPoint("CENTER", stage, "TOPLEFT", 63, -91); portrait:SetSize(78, 78)
    local ground = portrait:CreateTexture(nil, "BACKGROUND"); ground:SetAllPoints(); ground:SetTexture(SC .. "diamond"); ground:SetVertexColor(.08,.09,.12,1)
    local face = portrait:CreateTexture(nil, "ARTWORK"); face:SetPoint("CENTER"); face:SetSize(40,40); face:SetTexture("Interface\\Icons\\INV_Misc_Gem_Diamond_01")
    local ring = portrait:CreateTexture(nil, "OVERLAY", nil, 2); ring:SetAllPoints()
    local shine = portrait:CreateTexture(nil, "OVERLAY", nil, 1); shine:SetAllPoints()
    local gem = portrait:CreateTexture(nil, "OVERLAY", nil, 3); gem:SetPoint("CENTER", portrait, "TOP"); gem:SetSize(12,12)
    Label(stage, "Health", 116, -30, 175, 11, "dim")
    Label(stage, "Power", 116, -80, 175, 11, "dim")
    local healthGlow = Square(stage, "bar_glow", 104, -43, 202, 36, 1,1,1,1,-2)
    local powerGlow = Square(stage, "bar_glow", 104, -93, 202, 28, 1,1,1,1,-2)
    local healthEdge = Square(stage, "bar_mask", 116, -50, 180, 20)
    local powerEdge = Square(stage, "bar_mask", 116, -98, 180, 12)
    Square(stage, "bar_mask", 117, -51, 178, 18, .09,.13,.12,1,1)
    Square(stage, "bar_mask", 117, -51, 131, 18, .20,.75,.40,1,2)
    Square(stage, "bar_mask", 117, -99, 178, 10, .08,.10,.17,1,1)
    Square(stage, "bar_mask", 117, -99, 98, 10, .28,.49,.94,1,2)
    Label(stage, "Action bars", 116, -119, 184, 11, "dim")
    local actionRims = {}
    for i, icon in ipairs({"Spell_Nature_StarFall", "Spell_Holy_Renew", "INV_Misc_Gem_Diamond_01"}) do
        local x = 116 + (i-1)*37
        Picture(stage,"ARTWORK","Interface\\Icons\\" .. icon,x+3,-139,24,24)
        actionRims[i] = Picture(stage,"OVERLAY",SC .. "facet_ring",x,-136,30,30)
    end
    Label(stage, "Minimap", 316, -8, 128, 12, "dim")
    local map = Square(stage, "map_cut", 319, -31, 104, 104, .15,.19,.23,1)
    local mapRim = Picture(stage, "OVERLAY", SC .. "map_cut_ring", 319, -31, 104, 104)
    local mapGems = {}
    for i=1,3 do
        local x = 339 + (i-1)*24
        Square(stage, "gem", x, -143, 13, 13, .25,.70,.88,1)
        mapGems[i] = Picture(stage,"OVERLAY",SC .. "gem_ring",x,-143,13,13)
    end
    Label(stage, "Buffs and debuffs", 450, -8, 270, 12, "dim")
    local auras = {}
    for i, icon in ipairs({"Spell_Nature_StarFall", "Spell_Holy_Renew", "Spell_Shadow_CurseOfTounges"}) do
        local x = 451 + (i-1)*42
        Picture(stage,"ARTWORK","Interface\\Icons\\" .. icon,x+3,-34,30,30)
        auras[i] = Picture(stage,"OVERLAY",SC .. "facet_ring",x,-31,36,36)
    end
    Label(stage, "Party and raid frames", 450, -78, 270, 12, "dim")
    local group = {}
    for i=1,4 do
        local x = 450 + ((i-1)%2)*135
        local y = -100 - math.floor((i-1)/2)*23
        group[i] = Square(stage,"bar_mask",x,y,126,16)
        Square(stage,"bar_mask",x+1,y-1,124,14,.09,.14,.12,1,1)
        Square(stage,"bar_mask",x+1,y-1,({111,77,92,59})[i],14,.24,.72,.41,1,2)
    end
    -- Isolated window swatch: use the window renderer's cut family/depth and shipped edge art.
    local window = CreateFrame("Frame", nil, f, ns.template)
    window:SetPoint("TOPLEFT", 486, -492); window:SetSize(250, 123)
    window:SetBackdrop(ns.BACKDROP)
    ns:Paint(window,"SetBackdropColor","bg",1)
    ns:Paint(window,"SetBackdropBorderColor","@border",1)
    Label(window,"Window",16,-12,210,13,"@accent")
    Label(window,"Static preview",16,-36,210,11,"dim")
    local windowStar = Picture(window,"OVERLAY",SC.."star",214,-16,18,18)
    local windowCorner = Picture(window,"OVERLAY",SC.."window_cut",195,-73,32,32)
    local status = Label(f, "", 0, -329, 736, 12, "@accent")
    local previewStatus = Label(f, "", 0, -350, 736, 12, "text")
    local result = Label(f, "", 0, -375, 736, 11, "dim")
    local function SyncRows() if ns.SyncStarcutRows then pcall(ns.SyncStarcutRows) end end
    local function LoadComponents()
        local result = {}
        for _, part in ipairs(ns.STARCUT_COMPONENTS) do result[part] = ns.StarcutComponentOverride(part) end
        return result
    end
    local function ComponentsCurrent()
        for _, part in ipairs(ns.STARCUT_COMPONENTS) do
            if liveComponents[part] ~= ns.StarcutComponentOverride(part) then return false end
        end
        return true
    end
    local function Dirty()
        if selected ~= ns.StarcutDesignNow() then return true end
        for _, part in ipairs(ns.STARCUT_COMPONENTS) do
            if staged[part] ~= ns.StarcutComponentOverride(part) then return true end
        end
        return false
    end
    local apply = ns:CreateButton(f, "Apply design", 230, 26, function()
        if not Visible() or not OwnerValid() or InCombatLockdown() then return end
        if not selected or not staged or not Dirty() then return end
        if active ~= ns.StarcutDesignNow() or not ComponentsCurrent() then f.Refresh(); return end
        if ns:SelectStarcutDesign(selected, staged) then message = "Design applied"; SyncRows()
        else message = "Design unavailable" end
        f.Refresh()
    end)
    apply:SetPoint("TOPLEFT", 0, -397)
    local cancel = ns:CreateButton(f, "Cancel preview", 230, 26, function()
        if not Visible() or not OwnerValid() then return end
        selected, message, staged = ns.StarcutDesignNow(), nil, LoadComponents(); f.Refresh()
    end)
    cancel:SetPoint("TOPLEFT", 243, -397)
    local settings = ns:CreateButton(f, "Starcut settings", 250, 26, function()
        if Visible() and OwnerValid() and not InCombatLockdown() then ns:ToggleConfig("frames:Starcut") end
    end)
    settings:SetPoint("TOPLEFT", 486, -397)
    local motion, speed
    motion = ns:CreateButton(f, "Design animations", 230, 26, function()
        if not Visible() or not OwnerValid() or InCombatLockdown() or selected ~= ns.StarcutDesignNow() then return end
        local enabled, pct = ns.StarcutDesignMotionPrefs(selected)
        if enabled ~= nil then ns:SetStarcutDesignMotion(selected, not enabled, pct); f.Refresh() end
    end)
    motion:SetPoint("TOPLEFT", 0, -431)
    speed = ns:CreateButton(f, "Design animation speed", 230, 26, function()
        if not Visible() or not OwnerValid() or InCombatLockdown() or selected ~= ns.StarcutDesignNow() then return end
        local enabled, pct = ns.StarcutDesignMotionPrefs(selected)
        if enabled ~= nil then ns:SetStarcutDesignMotion(selected, enabled, pct==100 and 75 or (pct==75 and 50 or 100)); f.Refresh() end
    end)
    speed:SetPoint("TOPLEFT", 243, -431)
    Label(f, "Global motion settings still apply.", 486, -437, 250, 11, "dim")
    Label(f, "Component artwork", 0, -468, 465, 13, "@accent")
    local partButtons = {}
    for i, part in ipairs(ns.STARCUT_COMPONENTS) do
        local key = part
        local b = ns:CreateButton(f, COMPONENT_NAMES[key], 230, 26, function()
            if not Visible() or not OwnerValid() or not staged then return end
            local index = 0
            for j, design in ipairs(ns.STARCUT_DESIGN_ORDER) do if staged[key] == design then index=j; break end end
            staged[key], message = ns.STARCUT_DESIGN_ORDER[index+1], nil
            f.Refresh()
        end)
        b:SetPoint("TOPLEFT", ((i-1)%2)*243, -492-math.floor((i-1)/2)*32)
        partButtons[key] = b
    end
    local clear = ns:CreateButton(f,"Clear component overrides",230,26,function()
        if not Visible() or not OwnerValid() then return end
        staged, message = {}, nil; f.Refresh()
    end)
    clear:SetPoint("TOPLEFT",243,-588)
    local function Enable(b, yes) if b.SetEnabled then b:SetEnabled(yes and true or false) end end
    f.Refresh = function()
        local now = ns.StarcutDesignNow()
        if not OwnerValid() or active ~= now or not selected or not ComponentsCurrent() then
            owner, selected, active, message = CurrentOwner(), now, now, nil
            staged, liveComponents = LoadComponents(), LoadComponents()
        end
        galleryFilter.text:SetText(ns:Tr(collections[filter]))
        local col = 0
        for _, name in ipairs(ns.STARCUT_DESIGN_ORDER) do
            local card = cards[name]
            local show = filter == 1 or (filter == 2 and understated[name]) or (filter == 3 and not understated[name])
            card:SetShown(show and true or false)
            if show then
                card:ClearAllPoints(); card:SetPoint("TOPLEFT", col*106, -48); col = col + 1
                local p = SamplePalette(name)
                SetSampleArt(card.ring,"ring",name,nil,p.ring,1)
                SetSampleArt(card.gem,"star",name,nil,p.ring,1)
                ns:Paint(card,"SetBackdropBorderColor",name==selected and "@accent" or "@border",1)
            end
        end
        local p = SamplePalette(selected)
        local portraitDesign, barDesign = staged.portraits or selected, staged.bars or selected
        local mapDesign, auraDesign = staged.minimap or selected, staged.auras or selected
        local windowDesign, buttonDesign = staged.windows or selected, staged.buttons or selected
        local groupDesign = staged.groups or selected
        local v = ns.StarcutDesignPreview(selected)
        local valid = v ~= nil
        v = v or {starcutDiamond=100,starcutGem=100,starcutStrength=100,starcutQuality="HIGH",starcutCut=12}
        local intensity = v.starcutStrength/100
        portrait:SetSize(78*v.starcutDiamond/100,78*v.starcutDiamond/100)
        gem:SetSize(12*v.starcutGem/100,12*v.starcutGem/100)
        SetSampleArt(ring,"ring",portraitDesign,nil,p.ring,p.ring[4]*intensity)
        SetSampleArt(shine,"ring_shine",portraitDesign,p.file,p.shine,p.shine[4]*intensity)
        shine:SetShown(v.starcutQuality=="HIGH" or v.starcutQuality=="AUTO")
        SetSampleArt(gem,"star",portraitDesign,nil,p.ring,1)
        SetSampleArt(healthGlow,"bar_glow",barDesign,nil,{.20,.75,.40},.60*intensity)
        SetSampleArt(powerGlow,"bar_glow",barDesign,nil,{.28,.49,.94},.60*intensity)
        SetSampleArt(healthEdge,"bar_edge",barDesign,"bar_mask",p.rim,p.rim[4]*intensity)
        SetSampleArt(powerEdge,"bar_edge",barDesign,"bar_mask",p.rim,p.rim[4]*intensity)
        healthGlow:SetShown(v.starcutQuality~="LOW"); powerGlow:SetShown(v.starcutQuality~="LOW")
        for _, t in ipairs(actionRims) do SetSampleArt(t,"facet_ring",buttonDesign,nil,p.rim,1) end
        SetSampleArt(mapRim,"map_cut_ring",mapDesign,nil,p.ring,1)
        for _, t in ipairs(mapGems) do SetSampleArt(t,"gem_ring",mapDesign,nil,p.ring,1) end
        for i,t in ipairs(auras) do SetSampleArt(t,"aura_ring",auraDesign,"facet_ring",i==3 and {.65,.36,.95} or p.rim,1) end
        for i,t in ipairs(group) do
            -- Top row samples party edges; raid edges stay flat and compact.
            SetSampleArt(t,i <= 2 and "bar_edge" or "bar_mask",groupDesign,"bar_mask",p.rim,1)
        end
        SetSampleArt(windowStar,"star",windowDesign,nil,p.ring,1)
        if ns.StarcutCutLook then
            local shape, depth = ns.StarcutCutLook(ns.style,"window",250,123,v.starcutCut,windowDesign)
            local file = SC .. "cut\\" .. shape .. depth .. "_edge"
            if windowCorner.scArtFile ~= file then windowCorner:SetTexture(file); windowCorner.scArtFile=file end
        end
        windowCorner:SetVertexColor(p.rim[1],p.rim[2],p.rim[3],1)
        for part, b in pairs(partButtons) do
            b.text:SetText(ns:Tr(COMPONENT_NAMES[part]) .. ": " .. (staged[part] and DesignName(staged[part]) or ns:Tr("Follow base")))
            Enable(b, OwnerValid())
        end
        Enable(clear, OwnerValid() and next(staged) ~= nil)
        status:SetText(ns:Tr("Active design") .. ": " .. DesignName(now))
        previewStatus:SetText(ns:Tr("Preview design") .. ": " .. DesignName(selected))
        local fighting = InCombatLockdown()
        local blocked = fighting and "Switch outside combat" or (not valid and "Design unavailable" or message)
        result:SetText(blocked and ns:Tr(blocked) or "")
        local editable = not fighting and valid and OwnerValid()
        local pending = Dirty()
        Enable(apply, editable and pending); Enable(cancel, pending); Enable(settings, not fighting and OwnerValid())
        local enabled,pct = ns.StarcutDesignMotionPrefs(now)
        motion.text:SetText(ns:Tr("Design animations") .. ": " .. ns:Tr(enabled==nil and "Design unavailable" or (enabled and "On" or "Off")))
        speed.text:SetText(ns:Tr("Design animation speed") .. ": " .. (pct and tostring(pct).."%" or "—"))
        Enable(motion, editable and selected==now and enabled~=nil); Enable(speed, editable and selected==now and pct~=nil)
    end
    f.cards, f.apply, f.cancel, f.motion, f.speed, f.status, f.result = cards, apply, cancel, motion, speed, status, result
    f.previewStatus = previewStatus
    f.sampleRing, f.sampleMapRim, f.sampleAuras = ring, mapRim, auras
    f.partButtons, f.clearParts, f.sampleWindow, f.galleryFilter = partButtons, clear, windowStar, galleryFilter
    f:HookScript("OnHide", function() selected, active, owner, message, staged, liveComponents = nil,nil,nil,nil,nil,nil end)
    f:HookScript("OnShow", f.Refresh)
    ns:OnTheme(function() if f:IsVisible() then pcall(f.Refresh) end end)
    ns:OnFrameStyle(function() if f:IsVisible() then pcall(f.Refresh) end end)
    f.Refresh()
    return f, 630
end
