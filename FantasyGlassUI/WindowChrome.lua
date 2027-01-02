local _, ns = ...

------------------------------------------------------------------------------------------
-- (14.0) Window chrome by family (theme ideas 131-150): the small things round our windows that differ
-- between Glass, Fantasy and Celestial.
--   131, 150  one corner radius per theme: Glass by its mood (bold 4, calm 12, else 8), Celestial softer
--             (8, 10 or 12, its windows rounded too when Starcut does not cut them), Fantasy square (its
--             corner pieces carry the shape). Follows "Rounded corners".
--   132, 133  the list windows' spacing and their title's place: Glass tight and to the left, Fantasy wider
--             with the title in the middle of its plate, Celestial airy with the title under its star
--   135       the game's panel tabs: a lit underline on Glass, a raised plate on Fantasy, a star on Celestial
--   137       an empty list shows a picture of the family: an empty pane, an unrolled scroll, a crescent moon
--   138       a window closed from its X fades out (with "Windows fade in"; never in a fight)
--   140       a drag handle in the accent at the top of a window that can be moved
--   141       "Dim the screen behind questions" (modalTint, off at first): the game's confirmation boxes
--             and our copy box lay a tint of the theme over the screen, never in a fight
--   146       selected text in our text boxes in the accent (the caret is drawn by the game in the
--             lettering's color: it cannot be colored by itself)
--   149       scroll shadows: a soft shade at the top and foot of a list when there is more beyond
-- Everything but the radius, the fade and the tint follows "Window chrome by family" (themeChrome).
-- Art: tools/window_chrome.py.
------------------------------------------------------------------------------------------
local type, pairs, ipairs, pcall, math, tonumber, rawget = type, pairs, ipairs, pcall, math, tonumber, rawget
local ART = ns.MEDIA .. "chrome\\"
local function On() return not (ns.db and ns.db.themeChrome == false) end
ns.WindowChromeOn = On
local function Weak() return setmetatable({}, { __mode = "k" }) end
local function ThemeKey() return ns.db and ns.CelestialFor and ns.CelestialFor(ns.db.theme or "SMOKE") or "SMOKE" end
local function Num(v) return type(v) == "number" and not ns:IsSecret(v) and v or nil end
local function Call(obj, method, ...)
    if type(obj) ~= "table" or type(obj[method]) ~= "function" then return nil end
    local ok, v = pcall(obj[method], obj, ...)
    if ok then return v end
    return nil
end

------------------------------------------------------------------------------------------
-- 131, 150: one corner radius per theme.
------------------------------------------------------------------------------------------
ns.CHROME_RADII = { 4, 8, 10, 12 }
local function Follow17() return ns.Follow17Panels and ns.Follow17Panels() and ns.PANEL17 or nil end
function ns.ThemeRadius(key, style)
    local p17 = key == nil and style == nil and Follow17()      -- (17.0, while following: square, its corner art carries the shape)
    if p17 then return p17.radius end
    key = key or ThemeKey()
    local t = ns.themes and ns.themes[key]
    style = style or (t and (t.style or "FANTASY")) or ns.style       -- (15.7: a theme with no style is Fantasy, not the one in use)
    if t and tonumber(t.radius) then return tonumber(t.radius) end
    if style == "FANTASY" then return 0 end
    local mood = ns.ThemeFeel and ns.ThemeFeel(key)
    if style == "CELESTIAL" then return (mood == "bold" and 8) or (mood == "calm" and 12) or 10 end
    return (mood == "bold" and 4) or (mood == "calm" and 12) or 8
end
-- The fill and rim pictures of a radius, and the slice margin (radius 8 is the round.tga Glass always had).
function ns.RoundArt(r)
    r = tonumber(r) or 8
    if r ~= 4 and r ~= 10 and r ~= 12 then return ns.MEDIA .. "round.tga", ns.MEDIA .. "round_edge.tga", 8 end
    return ART .. "round" .. r .. ".tga", ART .. "round" .. r .. "_edge.tga", r
end
-- A control (a button) keeps at most 8, so a large radius never turns it into a pill.
function ns.ControlRadius(r, isButton) r = tonumber(r) or 8; if isButton and r > 8 then return 8 end return r end
local function Slice(tex, file, m)
    pcall(tex.SetTexture, tex, file)
    if tex.SetTextureSliceMargins then pcall(tex.SetTextureSliceMargins, tex, m, m, m, m) end
end
-- From ns:Round (Skin.lua): a rounded Glass piece takes the theme's radius, and again on a theme change.
local rounds = Weak()
local function RoundApply(frame, r)
    local p = rounds[frame]
    if not p then return end
    r = ns.ControlRadius(r or ns.ThemeRadius(), Call(frame, "GetObjectType") == "Button")
    if r <= 0 then r = 4 end                                  -- (a rounded piece seen on a square theme: the smallest)
    if p.r == r then return end
    p.r = r
    local fill, edge, m = ns.RoundArt(r)
    Slice(p.fill, fill, m); Slice(p.edge, edge, m)
end
function ns.ChromeRound(frame, fill, edge)
    if type(frame) ~= "table" or type(fill) ~= "table" or type(edge) ~= "table" then return end
    rounds[frame] = { fill = fill, edge = edge, r = 8 }
    RoundApply(frame)
end

-- Celestial windows: rounded by a mask when Starcut does not cut them (the same way Starcut cuts).
local softs = Weak()
function ns.SoftCornersWanted(style, rounded, canSlice, cut, r)
    return style == "CELESTIAL" and rounded and canSlice and not cut and (tonumber(r) or 0) > 0 and true or false
end
local function SoftApply(frame)
    local s = softs[frame]
    if not s then return end
    local r = ns.ThemeRadius()
    local on = ns.SoftCornersWanted(ns.style, ns.db and ns.db.rounded, ns.roundOK, rawget(frame, "scCut"), r)
    if on and not s.mask then
        local ok, m = pcall(frame.CreateMaskTexture, frame)
        if not ok or type(m) ~= "table" or type(m.SetTextureSliceMargins) ~= "function" then softs[frame] = nil; return end
        m:SetPoint("TOPLEFT", -1, 1); m:SetPoint("BOTTOMRIGHT", 1, -1)
        local e = frame:CreateTexture(nil, "BORDER", nil, 7)
        e:SetPoint("TOPLEFT", -1, 1); e:SetPoint("BOTTOMRIGHT", 1, -1)
        e.sui, e.scCutPiece = true, true                      -- (never cut by Starcut's mask nor by this one)
        ns:Paint(e, "SetVertexColor", "@border", 1)
        s.mask, s.edge, s.masked = m, e, {}
    end
    if not s.mask then return end
    if on and s.r ~= r then
        s.r = r
        local _, edge, m = ns.RoundArt(r)
        local fill = ns.RoundArt(r)
        pcall(s.mask.SetTexture, s.mask, fill, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        pcall(s.mask.SetTextureSliceMargins, s.mask, m, m, m, m)
        if s.mask.SetTextureSliceMode then pcall(s.mask.SetTextureSliceMode, s.mask, 0) end
        Slice(s.edge, edge, m)
    end
    if on then
        for _, t in ipairs({ frame:GetRegions() }) do
            if not s.masked[t] and t ~= s.edge and Call(t, "GetObjectType") == "Texture" and rawget(t, "scCutLine") ~= true and rawget(t, "scCutPiece") ~= true then
                local layer = Call(t, "GetDrawLayer")
                if (layer == "BACKGROUND" or layer == "BORDER") and pcall(t.AddMaskTexture, t, s.mask) then s.masked[t] = true end
            end
        end
        s.regions = Call(frame, "GetNumRegions")
    else
        for t in pairs(s.masked) do pcall(t.RemoveMaskTexture, t, s.mask) end
        s.masked, s.regions = {}, nil
    end
    s.edge:SetShown(on)
    s.on = on
end
ns.chromeSoftTest = { State = function(f) return softs[f] end, Apply = SoftApply }

------------------------------------------------------------------------------------------
-- 140: a drag handle at the top of a window that can be moved. One row of handle.tga for each family.
------------------------------------------------------------------------------------------
local HANDLE_ROW = { GLASS = 0, FANTASY = 1, CELESTIAL = 2 }
function ns.ChromeHandleSpec(style)
    local row = HANDLE_ROW[style] or 0
    -- texture coords, and how far below the top edge its middle sits (Celestial: round the window's own star)
    return { row * 0.25, row * 0.25 + 0.25 }, style == "CELESTIAL" and 0 or -5
end
local handles = Weak()
local function HandleApply(frame)
    local t = handles[frame]
    if not t then return end
    local rows, y = ns.ChromeHandleSpec(ns.style)
    t:SetTexCoord(0, 1, rows[1], rows[2])
    t:ClearAllPoints()
    t:SetPoint("CENTER", frame, "TOP", 0, y)
    t:SetShown(On())
end
local function Handle(frame)
    if handles[frame] or Call(frame, "IsMovable") ~= true then return end
    local t = frame:CreateTexture(nil, "OVERLAY", nil, 5)
    t:SetTexture(ART .. "handle.tga")
    t:SetSize(48, 12)
    t.sui = true
    ns:Paint(t, "SetVertexColor", "@accent", 0.55)
    handles[frame] = t
    HandleApply(frame)
    return t
end

------------------------------------------------------------------------------------------
-- From ns:Dress, once a window is dressed (after Starcut has looked at it).
------------------------------------------------------------------------------------------
function ns.ChromeDress(frame, plain)
    if type(frame) ~= "table" or plain or not frame.CreateTexture or not frame.GetRegions then return end
    if not softs[frame] then
        softs[frame] = {}
        SoftApply(frame)
        if frame.HookScript then                                -- (pieces added later: masked as it shows)
            pcall(frame.HookScript, frame, "OnShow", function(self)
                local s = softs[self]
                if s and s.on and s.regions ~= Call(self, "GetNumRegions") then pcall(SoftApply, self) end
            end)
        end
    end
    if not rawget(frame, "suiNoRound") then Handle(frame) end  -- (our own windows only)
end

------------------------------------------------------------------------------------------
-- 132, 133: spacing and the title's place, by family (the list windows: Lists.lua).
------------------------------------------------------------------------------------------
ns.CHROME_SPACING = {
    GLASS     = { pad = 12, top = 38, titleY = -11, align = "LEFT" },
    FANTASY   = { pad = 18, top = 44, titleY = -14, align = "CENTER" },
    CELESTIAL = { pad = 16, top = 44, titleY = -16, align = "CENTER" },
}
local PLAIN_SPACING = { pad = 14, top = 40, titleY = -12, align = "LEFT" }   -- (as before 14.0, chrome off)
function ns.ChromeSpacing(style, on)
    local p17 = style == nil and on ~= false and Follow17()      -- (17.0, while following: its padding on the 4 px grid)
    if p17 then return p17 end
    if on == nil then on = On() end
    if not on then return PLAIN_SPACING end
    return ns.CHROME_SPACING[style or ns.style] or PLAIN_SPACING
end
local listWins = Weak()
local TITLE_RESERVE = 38                                       -- (the close button and its gap: a centred title keeps as much on the left)
function ns.ChromeLayoutList(w)
    if type(w) ~= "table" or type(w.title) ~= "table" or type(w.area) ~= "table" then return end
    listWins[w] = true
    local sp = ns.ChromeSpacing()
    local width = Num(Call(w, "GetWidth")) or 380
    w.title:SetPoint("TOPLEFT", sp.align == "CENTER" and TITLE_RESERVE or sp.pad, sp.titleY)
    if w.title.SetJustifyH then w.title:SetJustifyH(sp.align) end
    w.area:ClearAllPoints()
    w.area:SetPoint("TOPLEFT", sp.pad, -sp.top)
    w.area:SetWidth(math.max(40, width - 2 * sp.pad))
    w.rowWidth = math.max(40, width - 2 * sp.pad - 6)
    if type(w.note) == "table" then
        w.note:SetPoint("BOTTOMLEFT", sp.pad, sp.note or 9)
        w.note:SetPoint("BOTTOMRIGHT", -sp.pad, sp.note or 9)
    end
    w.chromeTop = sp.top
end

------------------------------------------------------------------------------------------
-- 137: an empty list's picture (empty.tga, one cell of four for each family).
------------------------------------------------------------------------------------------
local EMPTY_CELL = { GLASS = 0, FANTASY = 1, CELESTIAL = 2 }
function ns.ChromeEmptyCell(style) return EMPTY_CELL[style] or 0 end
local empties = Weak()
local function EmptyApply(w)
    local t = rawget(w, "chromeEmpty")
    if not t then return end
    local c = ns.ChromeEmptyCell(ns.style)
    t:SetTexCoord(c * 0.25, c * 0.25 + 0.25, 0, 1)
    t:SetShown(On() and empties[w] == true)
end
function ns.ChromeEmpty(w, empty)
    if type(w) ~= "table" or not w.CreateTexture then return end
    if empty and not rawget(w, "chromeEmpty") then
        local t = w:CreateTexture(nil, "ARTWORK")
        t:SetTexture(ART .. "empty.tga")
        t:SetSize(72, 72)
        t:SetPoint("CENTER", w.area or w, "CENTER", 0, -6)
        t.sui = true
        ns:Paint(t, "SetVertexColor", "@accent", 0.32)
        w.chromeEmpty = t
    end
    empties[w] = empty and true or false
    EmptyApply(w)
end

------------------------------------------------------------------------------------------
-- 135: the game's panel tabs by family (Skin.lua marks the selected one; this adds the family's touch).
------------------------------------------------------------------------------------------
function ns.ChromeTabLook(style, selected, on)
    if on == false then style = "FANTASY" end                 -- (chrome off: the plate every family had)
    if style == "GLASS" then
        return { role = selected and "@accent" or "plate", alpha = selected and 0.22 or 0.55, line = selected, bevel = false, star = false }
    elseif style == "CELESTIAL" then
        return { role = selected and "@accent" or "plate", alpha = selected and 0.2 or 0.3, line = false, bevel = false, star = selected }
    end
    return { role = selected and "@accent" or "plate", alpha = selected and 0.45 or 1, line = false, bevel = on ~= false, star = false }
end
local tabs = Weak()
function ns.ChromeTabMade(tab)
    if type(tab) ~= "table" or not tab.CreateTexture or tabs[tab] then return end
    local m = {}
    m.line = tab:CreateTexture(nil, "ARTWORK", nil, 2)       -- Glass: a lit underline
    m.line:SetTexture(ns.FLAT); m.line:SetHeight(2)
    m.line:SetPoint("BOTTOMLEFT", 6, 4); m.line:SetPoint("BOTTOMRIGHT", -6, 4)
    ns:Paint(m.line, "SetVertexColor", "@accent", 0.95)
    m.bevel = tab:CreateTexture(nil, "ARTWORK", nil, 1)      -- Fantasy: the plate's lit top edge
    m.bevel:SetTexture(ns.FLAT); m.bevel:SetHeight(1)
    m.bevel:SetPoint("TOPLEFT", 5, -4); m.bevel:SetPoint("TOPRIGHT", -5, -4)
    ns:Paint(m.bevel, "SetVertexColor", "@light", 0.3)
    m.star = tab:CreateTexture(nil, "OVERLAY", nil, 3)       -- Celestial: a small star over the open tab
    m.star:SetTexture(ns.MEDIA .. "sparkle.tga"); m.star:SetSize(12, 12)
    m.star:SetPoint("CENTER", tab, "TOP", 0, -4)
    if m.star.SetBlendMode then m.star:SetBlendMode("ADD") end
    ns:Paint(m.star, "SetVertexColor", "@accent", 1)
    for _, t in pairs(m) do t.sui = true; t:Hide() end
    tabs[tab] = m
end
function ns.ChromeTab(tab, selected)
    local m = tabs[tab]
    if not m then return end
    local look = ns.ChromeTabLook(ns.style, selected, On())
    local fill = rawget(tab, "suiFill")
    if type(fill) == "table" then ns:Paint(fill, "SetVertexColor", look.role, look.alpha) end
    m.line:SetShown(look.line and true or false)
    m.bevel:SetShown(look.bevel and true or false)
    m.star:SetShown(look.star and true or false)
end

------------------------------------------------------------------------------------------
-- 149: scroll shadows on ns:ScrollArea. Gives back a function (offset, least, most) the area calls as it moves.
------------------------------------------------------------------------------------------
function ns.ScrollShadowShown(offset, least, most)
    offset, least, most = tonumber(offset) or 0, tonumber(least) or 0, tonumber(most) or 0
    return offset > least + 0.5, offset < most - 0.5
end
local shades = Weak()
local function ShadeColor(t, top)
    if not (t.SetGradient and CreateColor) then return end
    local r, g, b = 0, 0, 0
    if ns.ShadowTint then r, g, b = ns.ShadowTint() end
    local dark, clear = CreateColor(r, g, b, 0.55), CreateColor(r, g, b, 0)
    if top then pcall(t.SetGradient, t, "VERTICAL", clear, dark) else pcall(t.SetGradient, t, "VERTICAL", dark, clear) end
end
function ns.ChromeScrollShadow(area)
    if type(area) ~= "table" or not CreateFrame or not CreateColor then return nil end
    local over = CreateFrame("Frame", nil, area)
    over:SetAllPoints(area)
    local lvl = Num(Call(area, "GetFrameLevel"))
    if lvl then over:SetFrameLevel(lvl + 12) end
    if over.EnableMouse then over:EnableMouse(false) end
    local top, foot = over:CreateTexture(nil, "OVERLAY"), over:CreateTexture(nil, "OVERLAY")
    for _, t in ipairs({ top, foot }) do t:SetTexture(ns.FLAT); t:SetHeight(10); t.sui = true; t:Hide() end
    top:SetPoint("TOPLEFT"); top:SetPoint("TOPRIGHT")
    foot:SetPoint("BOTTOMLEFT"); foot:SetPoint("BOTTOMRIGHT")
    ShadeColor(top, true); ShadeColor(foot, false)
    shades[top], shades[foot] = true, false
    return function(offset, least, most)
        local up, down = ns.ScrollShadowShown(offset, least, most)
        top:SetShown(On() and up); foot:SetShown(On() and down)
    end
end

------------------------------------------------------------------------------------------
-- 146: our text boxes: selected text in the accent.
------------------------------------------------------------------------------------------
local boxes = Weak()
local function BoxApply(eb)
    local a = ns.theme and ns.theme.accent
    if type(a) == "table" and eb.SetHighlightColor then pcall(eb.SetHighlightColor, eb, a[1], a[2], a[3], 0.4) end
end
function ns.ChromeEditBox(eb)
    if type(eb) ~= "table" then return end
    boxes[eb] = true
    BoxApply(eb)
end

------------------------------------------------------------------------------------------
-- 138: a window closed from its own X fades out first (ns:FadeClose). Escape and the game's own ways of
-- closing still hide it at once: those run through the game's code, and a window's Hide is never replaced
-- (that would carry the add-on into the game's Escape handling). No fade with "Windows fade in" off,
-- reduced motion, in a fight, for a window not on screen, or when the fade does not really start.
------------------------------------------------------------------------------------------
function ns.ChromeCloseWanted(frame)
    if not (ns.db and ns.db.fades ~= false and ns:Motion()) then return false end
    if InCombatLockdown and InCombatLockdown() then return false end
    return Call(frame, "IsVisible") == true and Call(frame, "IsProtected") == false
end
function ns:FadeClose(frame)
    if type(frame) ~= "table" or not frame.Hide then return end
    local g = rawget(frame, "suiCloseFade")
    if g and Call(g, "IsPlaying") == true then return end       -- (already closing)
    if not ns.ChromeCloseWanted(frame) or not frame.CreateAnimationGroup then frame:Hide(); return end
    if not g then
        g = frame:CreateAnimationGroup()
        local a = g:CreateAnimation("Alpha")
        a:SetFromAlpha(1); a:SetToAlpha(0); a:SetDuration(0.12)
        if a.SetSmoothing then a:SetSmoothing("IN") end
        if g.SetToFinalAlpha then g:SetToFinalAlpha(true) end
        g:SetScript("OnFinished", function() frame:Hide(); frame:SetAlpha(1) end)
        if frame.HookScript then                               -- (shown again: whole at once)
            pcall(frame.HookScript, frame, "OnShow", function() if Call(g, "IsPlaying") == true then pcall(g.Stop, g) end; frame:SetAlpha(1) end)
        end
        frame.suiCloseFade = g
    end
    local open = rawget(frame, "suiFade")
    if type(open) == "table" and open.Stop then pcall(open.Stop, open) end
    g:Play()
    if Call(g, "IsPlaying") ~= true then pcall(g.Stop, g); frame:SetAlpha(1); frame:Hide() end   -- (the fade did not start)
end

------------------------------------------------------------------------------------------
-- 141: a tint over the screen behind the game's confirmation boxes and our copy box (modalTint).
------------------------------------------------------------------------------------------
function ns.ModalTintWanted(open, fighting, on)
    return on == true and not fighting and (tonumber(open) or 0) > 0
end
local MODALS = { "StaticPopup1", "StaticPopup2", "StaticPopup3", "StaticPopup4", "FantasyGlassUICopyBox" }
local tint, hooked = nil, {}
local function TintUpdate()
    local open = 0
    for _, name in ipairs(MODALS) do
        local f = _G[name]
        if type(f) == "table" and Call(f, "IsShown") == true then open = open + 1 end
    end
    local want = ns.ModalTintWanted(open, InCombatLockdown and InCombatLockdown(), ns.db and ns.db.modalTint == true)
    if want and not tint then
        tint = CreateFrame("Frame", nil, UIParent)
        tint:SetFrameStrata("DIALOG")
        tint:SetFrameLevel(0)
        tint:SetAllPoints(UIParent)
        if tint.EnableMouse then tint:EnableMouse(false) end
        local t = tint:CreateTexture(nil, "BACKGROUND")
        t:SetAllPoints()
        t:SetTexture(ns.FLAT)
        t.sui = true
        ns:Paint(t, "SetVertexColor", "@bg", 0.45)
        tint:Hide()
    end
    if tint then tint:SetShown(want) end
end
function ns.ModalTintHook()
    for _, name in ipairs(MODALS) do
        local f = _G[name]
        if type(f) == "table" and not hooked[name] and f.HookScript then
            hooked[name] = true
            pcall(f.HookScript, f, "OnShow", TintUpdate)
            pcall(f.HookScript, f, "OnHide", TintUpdate)
        end
    end
end
ns.ModalTintUpdate = TintUpdate
do
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_LOGIN")
    ev:RegisterEvent("PLAYER_REGEN_DISABLED")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED")
    ev:SetScript("OnEvent", ns:Guard("Window chrome", function(_, event)
        if event == "PLAYER_LOGIN" then ns.ModalTintHook() end
        TintUpdate()
    end))
end

------------------------------------------------------------------------------------------
-- A theme change, Starcut switched, or a window's Starcut cut changed: everything again.
------------------------------------------------------------------------------------------
function ns:ApplyWindowChrome()
    for f in pairs(rounds) do pcall(RoundApply, f) end
    for f in pairs(softs) do pcall(SoftApply, f) end
    for f in pairs(handles) do pcall(HandleApply, f) end
    for w in pairs(listWins) do
        pcall(ns.ChromeLayoutList, w)
        if Call(w, "IsShown") == true and type(w.lines) == "table" and w.SetLines then pcall(w.SetLines, w, w.lines) end
    end
    for w in pairs(empties) do pcall(EmptyApply, w) end
    for tab in pairs(tabs) do pcall(ns.ChromeTab, tab, rawget(tab, "suiSelected") == true) end
    for t, top in pairs(shades) do pcall(ShadeColor, t, top) end
    for eb in pairs(boxes) do pcall(BoxApply, eb) end
    if ns.ModalTintHook then pcall(ns.ModalTintHook) end
    pcall(TintUpdate)
end
ns:OnTheme(function() ns:ApplyWindowChrome() end)
if ns.OnFrameStyle then ns:OnFrameStyle(function() for f in pairs(softs) do pcall(SoftApply, f) end end) end
if hooksecurefunc and type(ns.ApplyStarcutWindows) == "function" then
    hooksecurefunc(ns, "ApplyStarcutWindows", function() for f in pairs(softs) do pcall(SoftApply, f) end end)
end
