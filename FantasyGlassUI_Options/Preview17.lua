-- Part of Fantasy Glass UI (loaded with the settings window).
local ns = _G.FantasyGlassUI
if type(ns) ~= "table" then return end
local O = ns.optUI
if type(O) ~= "table" then return end

------------------------------------------------------------------------------------------
-- (17.0) The live preview beside the settings window. While "Look and themes" or "Frames and bars" is open,
-- a glass pane at the window's right edge shows your minimap's ring and your own portrait in its bezel, with
-- your health and power bars, in the look you are choosing. It follows every change at once; Undo puts back
-- the last one. Only our own textures: the real frames change by themselves, as they always have.
------------------------------------------------------------------------------------------
local PANE_W = 250
local SHOW_ON = { look = true, frames = true }
local pane

function ns.Preview17Wanted(catId) return SHOW_ON[catId or ""] == true end

-- A small picture of the look: the minimap in its ring, and your portrait in its bezel with your name and
-- two bars. Built into `parent` with its top middle at `top` pixels down; the settings pane and the welcome
-- both use it. Returns the picture; :Refresh() redraws it from the settings as they are now.
function O.MakeLookPreview17(parent, top)
    local v = {}
    local map = parent:CreateTexture(nil, "ARTWORK")
    map:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask")
    map:SetSize(120, 120)
    map:SetPoint("TOP", parent, "TOP", 0, -top)
    ns:Paint(map, "SetVertexColor", "bg", 1)
    local ring = parent:CreateTexture(nil, "OVERLAY")
    ring:SetTexture(ns.MapRingArt17 and ns.MapRingArt17() or (ns.MEDIA .. "starcut\\map_ring17"))
    ring:SetSize(120 * 115 / 83, 120 * 115 / 83)
    ring:SetPoint("CENTER", map, "CENTER", 0, 0)
    ns:Paint(ring, "SetVertexColor", "@accent", 1)
    local S = 64
    local holder = CreateFrame("Frame", nil, parent)
    holder:SetSize(S, S)
    holder:SetPoint("TOP", map, "BOTTOM", -70, -56)
    local face = holder:CreateTexture(nil, "ARTWORK")
    face:SetAllPoints()
    local bezel = holder:CreateTexture(nil, "OVERLAY")
    bezel:SetPoint("CENTER")
    local mask
    if holder.CreateMaskTexture then
        local ok, m = pcall(holder.CreateMaskTexture, holder)
        if ok and m then mask = m; mask:SetPoint("CENTER"); if face.AddMaskTexture then pcall(face.AddMaskTexture, face, mask) end end
    end
    local name = parent:CreateFontString(nil, "OVERLAY")
    ns:Font(name, 14)
    name:SetPoint("BOTTOMLEFT", holder, "RIGHT", 14, 6)
    name:SetShadowOffset(1, -1); name:SetShadowColor(0, 0, 0, 0.9)
    local hp = ns:NewStatusBar(parent, nil, nil, 1)
    hp:SetSize(120, 12)
    hp:SetPoint("TOPLEFT", holder, "RIGHT", 14, 0)
    hp:SetMinMaxValues(0, 1); hp:SetValue(0.8)
    local mp = ns:NewStatusBar(parent, nil, nil, 1)
    mp:SetSize(120, 6)
    mp:SetPoint("TOPLEFT", hp, "BOTTOMLEFT", 0, -4)
    mp:SetMinMaxValues(0, 1); mp:SetValue(0.6)
    v.map, v.ring, v.holder, v.face, v.bezel, v.mask, v.name, v.hp, v.mp, v.S = map, ring, holder, face, bezel, mask, name, hp, mp, S
    function v:Refresh(shape)
        local db = ns.db or {}
        shape = shape or db.portraitShape17
        local art = ns.BezelArt17 and ns.BezelArt17(db.theme, shape)
        if SetPortraitTexture then pcall(SetPortraitTexture, face, "player") end
        local file, size
        if art and db.portraitBezel17 ~= false then
            local maskFile
            size, maskFile = ns.BezelGeometry17(shape, S)
            bezel:SetTexture(art); bezel:SetSize(size, size); bezel:Show()
            file = ns.MEDIA .. "starcut\\" .. maskFile
        else
            bezel:Hide()
            size, file = S, ns.MEDIA .. "starcut\\diamond"
        end
        if mask then mask:SetTexture(file, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE"); mask:SetSize(size, size) end
        ring:SetShown(db.minimapRing17 ~= false)
        local who = UnitName and UnitName("player")
        name:SetText((type(who) == "string" and not (ns.IsSecret and ns:IsSecret(who))) and who or "")
        local ok, r, g, b = pcall(ns.ClassColor, ns, "player")
        if ok and r then hp:SetStatusBarColor(r, g, b) end
        mp:SetStatusBarColor(0.31, 0.49, 1)
        return art ~= nil
    end
    return v
end

local function Build()
    pane = CreateFrame("Frame", nil, O.frame, ns.template)
    pane:SetWidth(PANE_W)
    pane:SetPoint("TOPLEFT", O.frame, "TOPRIGHT", 8, 0)
    pane:SetPoint("BOTTOMLEFT", O.frame, "BOTTOMRIGHT", 8, 0)
    if pane.SetBackdrop and ns.BACKDROP then
        pane:SetBackdrop(ns.BACKDROP)
        ns:Paint(pane, "SetBackdropColor", "window", 0.92)
        ns:Paint(pane, "SetBackdropBorderColor", "@border", 1)
    end
    if ns.Dress then ns:Dress(pane) end
    local head = pane:CreateFontString(nil, "OVERLAY")
    ns:Font(head, 11)
    head:SetPoint("TOPLEFT", 18, -18)
    head:SetText(ns:Tr("Preview"))
    ns:Paint(head, "SetTextColor", "dim")
    pane.look = O.MakeLookPreview17(pane, 64)
    local note = pane:CreateFontString(nil, "OVERLAY")
    ns:Font(note, 11)
    note:SetPoint("TOP", pane.look.holder, "BOTTOM", 70, -28)
    note:SetWidth(PANE_W - 36)
    note:SetJustifyH("CENTER")
    note:SetText(ns:Tr("What you change here shows on your real frames at once. Undo puts back the last change."))
    ns:Paint(note, "SetTextColor", "dim")
    local undo = ns:CreateButton(pane, "Undo last change", 150, 26, function() if O.Undo then O.Undo() end end)
    undo:SetPoint("TOP", note, "BOTTOM", 0, -14)
    pane.undo = undo
end

function ns:RefreshPreview17()
    if not pane then return false end
    pane.look:Refresh()
    local real = O.frame and O.frame.undoButton
    if pane.undo and real then pane.undo:SetAlpha(real:GetAlpha() or 1) end
    return true
end

local function Place()
    if not (O.frame and O.frame:IsShown()) then return end
    local cat = O.current and (O.current.home and "home" or (O.current.category and O.current.category.id) or O.current.id)
    local want = ns.Preview17Wanted(cat)
    if want and not pane then Build() end
    if pane then pane:SetShown(want); if want then ns:RefreshPreview17() end end
end
ns.PlacePreview17 = Place

-- Hooked in the first time the window is built: after each page change and each change of a setting.
local hooked
local toggle = ns.ToggleConfig
function ns:ToggleConfig(...)
    toggle(self, ...)
    if not hooked and O.frame then
        hooked = true
        local draw = O.DrawSidebar
        if draw then O.DrawSidebar = function(...) local r = draw(...); Place(); return r end end
        local undo = O.DrawUndo
        if undo then O.DrawUndo = function(...) local r = undo(...); if pane and pane:IsShown() then ns:RefreshPreview17() end; return r end end
        if ns.HookScriptOn then ns:HookScriptOn("settings preview", O.frame, "OnShow", Place) end
        if ns.OnTheme then ns:OnTheme(function() if pane and pane:IsShown() then ns:RefreshPreview17() end end) end
    end
    Place()
end
