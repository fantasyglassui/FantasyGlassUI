local _, ns = ...

-- (14.0) The themes' finer character, the second half of the 200 theme ideas: an accent pair designed
-- together (53), signals fitted to the theme (58), shadows and gradients in the theme's own tint (54, 55),
-- metal rims, title plates, wax seals, stained and crystal glass and icon edges (62-64, 69, 70, 76; one
-- switch, themeDetails), shooting stars by theme (66), text shadows (73), our minimap buttons per family
-- (77), an emblem per theme (79), words to search themes by (82), the accent a reworked theme wore before
-- (97), the accent from your gear or your mount (92, 93), notes on any theme
-- (88) and theme packs (100, Profiles.lua). The sums are pure helpers on ns; the drawing hangs off them.
local type, ipairs, pairs, pcall, math, tostring = type, ipairs, pairs, pcall, math, tostring

local Mix = ns.ThemeMix
local Lum, Contrast = ns.ThemeLuminance, ns.ThemeLooksContrast
ns.LooksContrast = Contrast
local function ThemeKey() return ns.db and ns.CelestialFor and ns.CelestialFor(ns.db.theme or "SMOKE") or "SMOKE" end
local function Details() return not (ns.db and ns.db.themeDetails == false) end
ns.ThemeDetailsOn = Details

-- 53: a second accent designed with the first. Each accent has a partner that sits well beside it (near in
-- brightness, apart in hue); a theme whose own words name two colors keeps its pair. Your own color and
-- your class color get a partner turned round the color wheel.
ns.ACCENT_PAIR = {
    MIDNIGHT = "GOLD", AZURE = "AMBER", FROST = "PLATINUM", ICE = "LAVENDER", TURQUOISE = "CORAL", TEAL = "PEACH",
    MINT = "BLUSH", EMERALD = "GOLD", VERDANT = "BRONZE", FEL = "VIOLET", CHARTREUSE = "TEAL", OLIVE = "PEACH",
    GOLD = "AZURE", AMBER = "TEAL", BRONZE = "TURQUOISE", PEACH = "LAVENDER", CORAL = "TURQUOISE", EMBER = "GOLD",
    SCARLET = "GOLD", CRIMSON = "BONE", ROSE = "LAVENDER", BLUSH = "MINT", MAGENTA = "ICE", ORCHID = "GOLD",
    LAVENDER = "PEACH", VIOLET = "AMBER", INDIGO = "ROSE", ARCANE = "ICE", BONE = "BRONZE", PLATINUM = "AZURE",
}
local THEME_PAIR = { FROSTFIRE = "EMBER", TIDAL = "CORAL", DREAM = "GOLD", JUNGLE = "AMBER", DRAGON = "SCARLET", ROYAL = "ORCHID",
                     ALLIANCE = "AZURE", HORDE = "BRONZE", TITAN = "BRONZE", STORMCALLER = "ICE", WINE = "CRIMSON", NOIR = "PLATINUM",
                     VOID = "PLATINUM", BOLD = "PLATINUM", ONYX = "PLATINUM", ASHEN = "PLATINUM", AHNQIRAJ = "GOLD", ZULGURUB = "GOLD" }
-- A color turned round the wheel by `deg`, its lightness and strength kept.
function ns.TurnHue(c, deg)
    local r, g, b = c[1], c[2], c[3]
    local hi, lo = math.max(r, g, b), math.min(r, g, b)
    local l = (hi + lo) / 2
    if hi - lo < 0.02 then return { r, g, b } end
    local d = hi - lo
    local s = (l > 0.5) and d / (2 - hi - lo) or d / (hi + lo)
    local h
    if hi == r then h = ((g - b) / d) % 6 elseif hi == g then h = (b - r) / d + 2 else h = (r - g) / d + 4 end
    h = ((h * 60 + deg) % 360) / 360
    local q = (l < 0.5) and l * (1 + s) or (l + s - l * s)
    local p = 2 * l - q
    local function one(t)
        t = t % 1
        if t < 1 / 6 then return p + (q - p) * 6 * t end
        if t < 1 / 2 then return q end
        if t < 2 / 3 then return p + (q - p) * (2 / 3 - t) * 6 end
        return p
    end
    return { one(h + 1 / 3), one(h), one(h - 1 / 3) }
end
-- The partner's key for a theme and an accent ("CUSTOM", "CLASS" and unknown ones: nil).
function ns.Accent2Key(themeKey, accentKey)
    local sig = ns.SignatureTheme and ns.SignatureTheme(themeKey)
    if sig and sig.accent == accentKey and ns.accents[sig.secondary] and sig.secondary ~= accentKey then return sig.secondary end
    local own = THEME_PAIR[themeKey or ""]
    if own and own ~= accentKey then return own end
    return ns.ACCENT_PAIR[accentKey or ""]
end
function ns.Accent2Color(themeKey, accentKey, accent)
    local k = ns.Accent2Key(themeKey, accentKey)
    local c = k and ns.accents[k]
    if type(c) == "table" then return { c[1], c[2], c[3] } end
    return ns.TurnHue(accent or { 0.36, 0.72, 1 }, 150)
end
-- Put on with the accent (Core.lua's ApplyAccent): ns.theme.accent2, the "@accent2" role.
local signalCache = {}
function ns.ApplyAccent2()
    local th = ns.theme
    if not (th and th.accent) then return end
    local c = ns.Accent2Color(ThemeKey(), ns.db and ns.db.accent, th.accent)
    th.accent2 = th.accent2 or { 0, 0, 0, 1 }
    th.accent2[1], th.accent2[2], th.accent2[3] = c[1], c[2], c[3]
    signalCache = {}
    if ns.ApplyAccentRolesNow then pcall(ns.ApplyAccentRolesNow) end     -- (14.0) "@second", the header band, windows' lent themes (ThemeAccentRoles.lua)
end

-- 58: good, caution and bad fitted to the theme. Each keeps its hue (red is still bad); Fantasy deepens
-- them a little, Celestial lifts them toward starlight, every family takes a touch of the accent, and each
-- is brightened until it reads on the theme's panel (3:1 at least). The color-blind palettes are kept
-- exactly as they are (Core.lua asks here only without them).
local SIGNAL = { good = { 0.30, 0.90, 0.40 }, bad = { 1.00, 0.25, 0.25 }, warn = { 1.00, 0.85, 0.20 } }
local SIGNAL_LEAN = { FANTASY = { 0.06, 0.94, 0 }, CELESTIAL = { 0.06, 1, 0.08 }, GLASS = { 0.05, 1, 0 } }
function ns.FitSignalColor(base, style, accent, bg)
    local lean = SIGNAL_LEAN[style or "GLASS"] or SIGNAL_LEAN.GLASS
    local c = Mix(base, accent or base, lean[1])
    for i = 1, 3 do c[i] = c[i] * lean[2]; c[i] = c[i] + (1 - c[i]) * lean[3] end
    if bg then
        for _ = 1, 12 do
            if Contrast(c, bg) >= 3 then break end
            c = Mix(c, { 1, 1, 1 }, 0.12)
        end
    end
    return c
end
function ns.FitSignal(kind)
    local base = SIGNAL[kind] or SIGNAL.warn
    local th = ns.theme
    if not (th and th.accent and th.bg) then return base[1], base[2], base[3] end
    local c = signalCache[kind]
    if not c then
        local ok, v = pcall(ns.FitSignalColor, base, ns.style, th.accent, th.bg)
        c = ok and v or base
        signalCache[kind] = c
    end
    return c[1], c[2], c[3]
end

-- 54: a shadow in the theme's own dark: the panel's color, much darker, rather than plain black.
function ns.ShadowTint(bg)
    bg = bg or (ns.theme and ns.theme.bg) or { 0, 0, 0 }
    return bg[1] * 0.35, bg[2] * 0.35, bg[3] * 0.35
end

-- 55: the light along a panel's top and the shade toward its foot, per theme: the light takes a little of
-- the accent, the shade is the theme's own rim. Returns top r, g, b, a and bottom r, g, b, a.
-- kind: "sheen" (Glass), "light" and "shade" (Fantasy).
function ns.ThemeGradient(kind, th)
    th = th or ns.theme
    local lt, a, rim = th.light or { 1, 1, 1 }, th.accent or { 1, 1, 1 }, th.rim or { 0, 0, 0 }
    if kind == "shade" then
        return rim[1], rim[2], rim[3], 0, rim[1], rim[2], rim[3], 0.32
    end
    local c = Mix(lt, a, kind == "sheen" and 0.18 or 0.12)
    local strength = 0.10
    if Lum(a) > 0.55 then strength = strength * 1.15 end              -- (a bright accent lights a little more)
    return c[1], c[2], c[3], strength, c[1], c[2], c[3], 0
end
local gradTex = setmetatable({}, { __mode = "k" })
function ns.PaintGradient(t, kind)
    if type(t) ~= "table" or not (t.SetGradient and CreateColor) then return false end
    gradTex[t] = kind
    local tr, tg, tb, ta, br, bg, bb, ba = ns.ThemeGradient(kind)
    pcall(t.SetGradient, t, "VERTICAL", CreateColor(br, bg, bb, ba), CreateColor(tr, tg, tb, ta))
    return true
end

-- 62: a metal finish for each Fantasy theme's rim, from its material and its accent: gold, bronze,
-- copper, iron or silver.
local FINISH = { gold = { 1.00, 0.84, 0.50 }, bronze = { 0.82, 0.58, 0.34 }, copper = { 0.86, 0.52, 0.38 },
                 iron = { 0.62, 0.64, 0.68 }, silver = { 0.84, 0.87, 0.92 } }
ns.METAL_FINISH = FINISH
function ns.MetalFinish(key)
    key = key or ThemeKey()
    local t = ns.themes and ns.themes[key]
    local material = ns.MaterialArt and select(2, ns.MaterialArt(key))
    if material == "stone" or material == "metal" then
        local hue = ns.HueGroup((ns:ThemeColors(key) or {}).accent)
        if hue == "gold" or hue == "orange" then return "bronze", FINISH.bronze end
        return "iron", FINISH.iron
    end
    local c = ns:ThemeColors(key)
    local hue = ns.HueGroup(c and c.accent)
    if hue == "gold" then return "gold", FINISH.gold end
    if hue == "orange" then return "bronze", FINISH.bronze end
    if hue == "red" or hue == "pink" then return "copper", FINISH.copper end
    if t and t.accent == "BONE" then return "gold", FINISH.gold end
    return "silver", FINISH.silver
end

-- Every detail drawn, so a theme change (or the switch) redraws it: [texture] = how it is painted.
local details = setmetatable({}, { __mode = "k" })
local function Detail(t, how) details[t] = how; t.sui = true; return t end
local function PaintDetail(t, how)
    local on = Details() and (not how.when or how.when())
    t:SetShown(on)
    if not on then return end
    if how.paint then pcall(how.paint, t) end
end
function ns:ApplyThemeDetails()
    for t, how in pairs(details) do pcall(PaintDetail, t, how) end
    for t, kind in pairs(gradTex) do ns.PaintGradient(t, kind) end
    if ns.RefreshSignatureSky then pcall(ns.RefreshSignatureSky, ns) end
    if ns.RefreshSignatureDividers then pcall(ns.RefreshSignatureDividers) end
    if ns.RefreshSignatureMeterHeaders then pcall(ns.RefreshSignatureMeterHeaders) end
end
ns:OnTheme(function() ns:ApplyThemeDetails() end)

-- A bevel inside a Fantasy panel's rim in its metal: lit along the top and left, darker along the foot.
function ns:MetalRim(frame)
    if ns.style ~= "FANTASY" or type(frame) ~= "table" or not frame.CreateTexture or rawget(frame, "suiMetal") then return end
    local lines = {}
    for i, side in ipairs({ "TOP", "LEFT", "BOTTOM", "RIGHT" }) do
        local t = frame:CreateTexture(nil, "BORDER", nil, 2)
        t:SetTexture(ns.FLAT)
        if side == "TOP" or side == "BOTTOM" then
            t:SetHeight(1); t:SetPoint(side .. "LEFT", 2, side == "TOP" and -2 or 2); t:SetPoint(side .. "RIGHT", -2, side == "TOP" and -2 or 2)
        else
            t:SetWidth(1); t:SetPoint("TOP" .. side, side == "LEFT" and 2 or -2, -2); t:SetPoint("BOTTOM" .. side, side == "LEFT" and 2 or -2, 2)
        end
        local lit = i <= 2
        Detail(t, { paint = function(tex)
            local _, c = ns.MetalFinish()
            local k = lit and 1 or 0.45
            tex:SetVertexColor(c[1] * k, c[2] * k, c[3] * k, lit and 0.55 or 0.5)
        end })
        PaintDetail(t, details[t])
        lines[i] = t
    end
    frame.suiMetal = lines
    return lines
end

-- 63: a title plate across the top of one of our windows: engraved on Fantasy (a darker plate with a
-- groove under it), a frosted strip on Glass. Celestial keeps its open sky.
function ns:TitlePlate(frame, height)
    if type(frame) ~= "table" or not frame.CreateTexture or rawget(frame, "suiPlate") then return end
    height = height or 34
    if ns.HeaderBand then ns:HeaderBand(frame, height + 1) end         -- (14.0) a lighter header band, every family (headerLift)
    local style = ns.style
    if style ~= "FANTASY" and style ~= "GLASS" then return end
    local plate = frame:CreateTexture(nil, "BACKGROUND", nil, 3)
    plate:SetTexture(ns.FLAT)
    plate:SetPoint("TOPLEFT", 2, -2); plate:SetPoint("TOPRIGHT", -2, -2); plate:SetHeight(height)
    local groove = frame:CreateTexture(nil, "BORDER", nil, 1)
    groove:SetTexture(ns.FLAT); groove:SetHeight(1)
    groove:SetPoint("TOPLEFT", plate, "BOTTOMLEFT", 6, 0); groove:SetPoint("TOPRIGHT", plate, "BOTTOMRIGHT", -6, 0)
    local edge = frame:CreateTexture(nil, "BORDER", nil, 1)
    edge:SetTexture(ns.FLAT); edge:SetHeight(1)
    edge:SetPoint("TOPLEFT", groove, "BOTTOMLEFT", 0, 0); edge:SetPoint("TOPRIGHT", groove, "BOTTOMRIGHT", 0, 0)
    if style == "FANTASY" then
        Detail(plate, { paint = function(t)                   -- (with the lighter header band the plate is not darkened: the groove still shows)
            local r = ns.theme.rim; t:SetVertexColor(r[1], r[2], r[3], (ns.HeaderLiftOn and ns.HeaderLiftOn()) and 0 or 0.45)
        end })
        Detail(groove, { paint = function(t) t:SetVertexColor(0, 0, 0, 0.7) end })
        Detail(edge, { paint = function(t) local _, c = ns.MetalFinish(); t:SetVertexColor(c[1], c[2], c[3], 0.35) end })
    else
        Detail(plate, { paint = function(t)
            local lt = ns.theme.light
            if t.SetGradient and CreateColor then
                pcall(t.SetGradient, t, "VERTICAL", CreateColor(lt[1], lt[2], lt[3], 0.03), CreateColor(lt[1], lt[2], lt[3], 0.09))
            else t:SetVertexColor(lt[1], lt[2], lt[3], 0.06) end
        end })
        Detail(groove, { paint = function(t) local lt = ns.theme.light; t:SetVertexColor(lt[1], lt[2], lt[3], 0.16) end })
        Detail(edge, { paint = function(t) t:SetVertexColor(0, 0, 0, 0.25) end })
    end
    for _, t in ipairs({ plate, groove, edge }) do PaintDetail(t, details[t]) end
    frame.suiPlate = { plate, groove, edge }
    return frame.suiPlate
end

-- 69, 70: two Glass sub-styles: stained glass (lead lines round faintly colored panes) and crystal (cut
-- facets with a glint), laid lightly over the pane of a few Glass themes.
ns.GLASS_SUBSTYLE = {
    stained = { "HOLYLIGHT", "RUBY", "SAPPHIRE", "ORCHID", "CRIMSON", "S_LOVE", "BLOSSOM" },
    crystal = { "GLACIER", "MARAUDON", "TOPAZ", "PEARL", "MOONWELL", "WINTERSPRING", "FROSTED", "DUNMOROGH" },
}
local subOf = {}
for s, keys in pairs(ns.GLASS_SUBSTYLE) do for _, k in ipairs(keys) do subOf[k] = s end end
function ns.GlassSubStyle(key)
    key = key or ThemeKey()
    local t = ns.themes and ns.themes[key]
    if not (t and t.style == "GLASS") then return nil end
    return subOf[key]
end
function ns:GlassPane(frame)
    if ns.style ~= "GLASS" or type(frame) ~= "table" or not frame.CreateTexture or rawget(frame, "suiPane") then return end
    local t = frame:CreateTexture(nil, "BACKGROUND", nil, 2)
    t:SetPoint("TOPLEFT", 1, -1); t:SetPoint("BOTTOMRIGHT", -1, 1)
    local function signature()
        return ns.SignatureTexturePath and ns.SignatureTexturePath(ThemeKey(), "pane", "windows")
    end
    local function Fit(_, w, h)
        if t.suiRetired then return end
        if signature() then t:SetTexCoord(0, 1, 0, 1); return end
        w, h = tonumber(w), tonumber(h)
        if not w or not h or ns:IsSecret(w) or ns:IsSecret(h) or w <= 0 or h <= 0 then return end
        pcall(t.SetTexCoord, t, 0, w / 256, 0, h / 256)
    end
    Detail(t, { when = function() return signature() ~= nil or ns.GlassSubStyle() ~= nil end, paint = function(tex)
        local asset = signature()
        if asset then
            tex:SetTexture(ns.MEDIA .. "starcut\\" .. asset)
            tex:SetTexCoord(0, 1, 0, 1)
            if tex.SetBlendMode then tex:SetBlendMode("BLEND") end
            local c = ns.theme.light
            tex:SetVertexColor(c[1], c[2], c[3], 0.80)
            return
        end
        local sub = ns.GlassSubStyle()
        local file = ns.MEDIA .. (sub == "crystal" and "glass_crystal.tga" or "glass_stained.tga")
        if not pcall(tex.SetTexture, tex, file, "REPEAT", "REPEAT") then tex:SetTexture(file) end
        if tex.SetBlendMode then tex:SetBlendMode(sub == "crystal" and "ADD" or "BLEND") end
        local c = sub == "crystal" and ns.theme.light or ns.theme.accent
        tex:SetVertexColor(c[1], c[2], c[3], sub == "crystal" and 0.16 or 0.10)
        local okW, w = pcall(frame.GetWidth, frame)
        local okH, h = pcall(frame.GetHeight, frame)
        Fit(nil, okW and w, okH and h)
    end })
    PaintDetail(t, details[t])
    if frame.HookScript then pcall(frame.HookScript, frame, "OnSizeChanged", Fit) end
    frame.suiPane = t
    return t
end

-- 64: a wax seal with its ribbons on the game's quest window and on letters, on Fantasy themes. It sits
-- over the window's right edge, below the close button, outside the window's own text, and takes no clicks.
function ns:WaxSeal(frame)
    if type(frame) ~= "table" or not frame.CreateTexture or rawget(frame, "suiSeal") then return rawget(frame or {}, "suiSeal") end
    local ok, holder = pcall(CreateFrame, "Frame", nil, frame)
    if not ok or type(holder) ~= "table" then return nil end
    holder:SetSize(40, 40)
    holder:SetPoint("CENTER", frame, "TOPRIGHT", 6, -70)
    if holder.EnableMouse then holder:EnableMouse(false) end
    if holder.SetFrameLevel and frame.GetFrameLevel then pcall(holder.SetFrameLevel, holder, (tonumber(frame:GetFrameLevel()) or 1) + 20) end
    local function Ribbon(x, y)
        local r = holder:CreateTexture(nil, "ARTWORK")
        r:SetTexture(ns.MEDIA .. "ribbon.tga")
        r:SetSize(11, 44)
        r:SetPoint("TOP", holder, "CENTER", x, y)
        return Detail(r, { when = function() return ns.style == "FANTASY" end, paint = function(t)
            local c = ns.theme.accent2 or ns.theme.accent
            t:SetVertexColor(c[1] * 0.7, c[2] * 0.7, c[3] * 0.7, 1)
        end })
    end
    local r1, r2 = Ribbon(-5, -4), Ribbon(5, -8)
    local seal = holder:CreateTexture(nil, "OVERLAY")
    seal:SetTexture(ns.MEDIA .. "wax_seal.tga")
    seal:SetAllPoints()
    Detail(seal, { when = function() return ns.style == "FANTASY" end, paint = function(t)
        local a = ns.theme.accent
        t:SetVertexColor(a[1] * 0.78, a[2] * 0.78, a[3] * 0.78, 1)
    end })
    for _, t in ipairs({ r1, r2, seal }) do PaintDetail(t, details[t]) end
    frame.suiSeal = { holder = holder, seal = seal, ribbons = { r1, r2 } }
    return frame.suiSeal
end
ns.SEAL_FRAMES = { "QuestFrame", "OpenMailFrame", "ItemTextFrame" }
local function SealWatch()
    for _, name in ipairs(ns.SEAL_FRAMES) do
        local f = _G[name]
        if type(f) == "table" and f.HookScript and not rawget(f, "suiSealHooked") then
            f.suiSealHooked = true
            pcall(f.HookScript, f, "OnShow", function(self)
                if ns.style == "FANTASY" and Details() then pcall(ns.WaxSeal, ns, self) end
            end)
        end
    end
end

-- 76: the edge of an action button, per family: four small studs at the corners on Fantasy, a line of
-- light along the top on Glass, a small star in the top corner on Celestial. Drawn on the button's rim, so
-- it goes with the rim (Starcut puts the rim away).
function ns:IconEdge(btn)
    local rim = type(btn) == "table" and btn.suiBorder
    if type(rim) ~= "table" or not rim.CreateTexture then return end
    -- (15.0, idea 134) the action bar skin may choose another family's edge: each family's edge is made once and
    -- shown only while it is the one chosen
    -- (15.5, idea 150) a bag slot asks its own skin (suiEdgeStyle: ns.BagEdgeStyle, "NONE" for no edge)
    local function StyleNow()
        local own = rawget(btn, "suiEdgeStyle")
        if type(own) == "function" then return own() end
        return ns.ButtonEdgeStyle and ns.ButtonEdgeStyle() or ns.style
    end
    local style = StyleNow()
    local all = rawget(btn, "suiIconEdges") or {}
    btn.suiIconEdges = all
    if all[style] then btn.suiIconEdge = all[style]; return all[style] end
    local function Mine() return StyleNow() == style end
    local made = {}
    if style == "FANTASY" then
        for _, p in ipairs({ "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }) do
            local d = rim:CreateTexture(nil, "OVERLAY")
            d:SetTexture(ns.MEDIA .. "dot.tga")
            d:SetSize(4, 4)
            d:SetPoint("CENTER", rim, p, 0, 0)
            made[#made + 1] = Detail(d, { when = Mine, paint = function(t) local _, c = ns.MetalFinish(); t:SetVertexColor(c[1], c[2], c[3], 0.9) end })
        end
    elseif style == "GLASS" then
        local g = rim:CreateTexture(nil, "OVERLAY")
        g:SetTexture(ns.FLAT); g:SetHeight(1)
        g:SetPoint("TOPLEFT", 1, -1); g:SetPoint("TOPRIGHT", -1, -1)
        made[1] = Detail(g, { when = Mine, paint = function(t) local lt = ns.theme.light; t:SetVertexColor(lt[1], lt[2], lt[3], 0.35) end })
    elseif style == "CELESTIAL" then
        local s = rim:CreateTexture(nil, "OVERLAY")
        s:SetTexture(ns.MEDIA .. "sparkle.tga"); s:SetSize(9, 9)
        s:SetPoint("CENTER", rim, "TOPLEFT", 1, -1)
        if s.SetBlendMode then s:SetBlendMode("ADD") end
        made[1] = Detail(s, { when = Mine, paint = function(t) local a = ns.theme.accent; t:SetVertexColor(a[1], a[2], a[3], 0.9) end })
    end
    for _, t in ipairs(made) do PaintDetail(t, details[t]) end
    all[style] = made
    btn.suiIconEdge = made
    return made
end

-- 77: our minimap buttons (the launcher, the planner's and the gold window's) drawn per family: rounded
-- glass, small corner pieces on Fantasy, lit from inside with a star on Celestial.
function ns:MinimapButtonLook(btn)
    if type(btn) ~= "table" or not btn.CreateTexture or rawget(btn, "suiFamilyLook") then return end
    btn.suiFamilyLook = ns.style or "FANTASY"
    if ns.style == "GLASS" then
        if ns:CanRound() then pcall(ns.Round, ns, btn) end
    elseif ns.style == "CELESTIAL" then
        pcall(ns.CelestialButtonEdge, ns, btn)
        local s = btn:CreateTexture(nil, "OVERLAY")
        s:SetTexture(ns.MEDIA .. "sparkle.tga"); s:SetSize(10, 10)
        s:SetPoint("CENTER", btn, "TOPRIGHT", -1, -1)
        if s.SetBlendMode then s:SetBlendMode("ADD") end
        Detail(s, { paint = function(t) local a = ns.theme.accent; t:SetVertexColor(a[1], a[2], a[3], 1) end })
        PaintDetail(s, details[s])
    else
        local ok, made = pcall(ns.Corners, ns, btn, btn, 9, 0)
        if ok and type(made) == "table" then
            for _, t in ipairs(made) do Detail(t, { paint = function(tex) ns:Paint(tex, "SetVertexColor", "@accent", 1) end }); PaintDetail(t, details[t]) end
        end
    end
end

-- 66: shooting stars by theme: a streak nearly white, taking the accent on themes whose sky has a color of
-- its own (aurora, fel, blood moon, winter), and more often on a comet's or a star storm's sky.
local SHOOT_WORDS = {
    { { "comet", "starstorm", "star storm", "meteor" }, 0.30, 3 },
    { { "aurora", "fel", "blood", "red planet", "winter", "spirit", "emerald", "nebula", "arcane" }, 0.45, 9 },
}
function ns.ShootingStyle(key)
    key = key or ThemeKey()
    local t = ns.themes and ns.themes[key]
    local name = (t and type(t.name) == "string") and t.name:gsub("^[^:]*:%s*", ""):lower() or ""
    local tint, gap = 0.15, 9
    for _, row in ipairs(SHOOT_WORDS) do
        for _, w in ipairs(row[1]) do if name:find(w, 1, true) then tint, gap = row[2], row[3] break end end
        if gap ~= 9 or tint ~= 0.15 then break end
    end
    local lt, a = (ns.theme and ns.theme.light) or { 1, 1, 1 }, (ns.theme and ns.theme.accent) or { 1, 1, 1 }
    local base = { lt[1] * 0.3 + 0.7, lt[2] * 0.3 + 0.7, lt[3] * 0.3 + 0.7 }
    return { color = Mix(base, a, tint), gap = gap, angle = -18 - (#name % 3) * 6 }
end

-- 73: the shadow under the lettering, per family: soft black on Glass, the theme's own deep rim on
-- Fantasy, the night's deep blue on Celestial. Returns r, g, b, a and the offset.
function ns.TextShadow(style, th)
    style, th = style or ns.style, th or ns.theme
    if style == "FANTASY" and th and th.rim then
        local r = th.rim
        return r[1] * 0.6, r[2] * 0.6, r[3] * 0.6, 0.95, 1, -1
    elseif style == "CELESTIAL" and th and th.bg then
        local b = th.bg
        return b[1] * 0.4, b[2] * 0.4, b[3] * 0.4 + 0.02, 0.9, 1, -1
    end
    return 0, 0, 0, 0.85, 1, -1
end

-- 79: a small emblem per theme, from sixteen (emblems.tga, 4 by 4): by the theme's own words, otherwise
-- by its accent's hue.
ns.EMBLEMS = { "sun", "moon", "star", "leaf", "flame", "wave", "snowflake", "crown", "skull", "rune", "gear", "crystal", "shield", "feather", "eye", "heart" }
local EMBLEM_WORDS = {
    { 0, { "sun", "dawn", "solstice", "desert", "holy light", "midsummer", "tanaris", "gilded", "honey", "harvest", "sand", "westfall" } },
    { 1, { "moon", "night", "dusk", "lunar", "twilight", "evening", "shadow", "nightsilver" } },
    { 4, { "fire", "ember", "forge", "molten", "blackrock", "dragon", "flame", "lava", "burning", "stratholme", "campfire", "hearth" } },
    { 5, { "sea", "ocean", "tide", "tidal", "water", "lagoon", "abyss", "coral", "river", "deep", "wailing", "blackfathom", "zephras" } },
    { 6, { "frost", "ice", "snow", "winter", "glacier", "tundra", "cold", "dun morogh" } },
    { 3, { "forest", "nature", "leaf", "jungle", "grove", "elwynn", "oak", "emerald", "mint", "dream", "feralas", "hinterlands", "un'goro", "ashenvale", "moonglade" } },
    { 7, { "royal", "king", "alliance", "gold", "imperial", "lightforged", "sunwell" } },
    { 8, { "bone", "plague", "undead", "naxx", "scholomance", "death", "ashen", "deadmines" } },
    { 9, { "arcane", "rune", "library", "void", "nether", "shen'dralas", "troll", "zul'gurub" } },
    { 10, { "gnome", "steel", "iron", "titan", "uldaman", "gnomeregan", "graphite", "dwarf" } },
    { 11, { "crystal", "maraudon", "amethyst", "sapphire", "ruby", "topaz", "pearl", "jade", "obsidian", "onyx", "opal", "astrolabe" } },
    { 12, { "horde", "orc", "human", "scarlet", "blood", "crimson", "war", "storm" } },
    { 13, { "sky", "air", "zephyr", "skyborne", "calm", "lavender", "blossom" } },
    { 14, { "fel", "eye", "ahn'qiraj", "spirit", "blasted", "felwood" } },
    { 15, { "love", "rose", "blush", "cosy", "wine", "brewfest", "darkmoon" } },
    { 2, { "star", "celestial", "polaris", "comet", "zenith", "nebula", "aurora" } },
}
local EMBLEM_HUE = { red = 12, orange = 4, gold = 0, green = 3, teal = 5, blue = 6, violet = 9, pink = 15, neutral = 2 }
function ns.ThemeEmblem(key)
    key = key or ThemeKey()
    local t = ns.themes and ns.themes[key]
    if not t then return 2 end
    local name = tostring(t.custom and t.customName or t.name or ""):gsub("^[^:]*:%s*", ""):lower()
    for _, row in ipairs(EMBLEM_WORDS) do
        for _, w in ipairs(row[2]) do if name:find(w, 1, true) then return row[1] end end
    end
    return EMBLEM_HUE[ns:ThemeHue(key)] or 2
end
function ns.SetEmblem(tex, key)
    local n = ns.ThemeEmblem(key)
    tex:SetTexture(ns.MEDIA .. "emblems.tga")
    tex:SetTexCoord((n % 4) * 0.25, (n % 4) * 0.25 + 0.25, math.floor(n / 4) * 0.25, math.floor(n / 4) * 0.25 + 0.25)
    return n
end

-- 82: more words a theme is found by in the picker's search: its color, light or dark, warm or cool, its
-- material, corner pieces, sky, holiday, emblem and your note on it (in English and in your language).
local WARM = { red = true, orange = true, gold = true, pink = true }
function ns:ThemeWords(key)
    local t = ns.themes and ns.themes[key]
    if not t then return "" end
    local c = ns:ThemeColors(key)
    local words = {}
    local function add(w) if type(w) == "string" and w ~= "" then words[#words + 1] = w; words[#words + 1] = ns:Tr(w) end end
    local sig = ns.SignatureTheme and ns.SignatureTheme(key)
    if sig then add(sig.description); add(sig.family:lower()); add("Signature") end
    local hue = ns.HueGroup(c and c.accent)
    add(ns.hueNames[hue] or hue)
    if c and c.bg then add(Lum(c.bg) > 0.18 and "light" or "dark") end
    add(WARM[hue] and "warm" or (hue ~= "neutral" and "cool" or nil))
    if t.style == "FANTASY" or t.style == nil then
        local _, m = ns.MaterialArt(key); add(m)
        local _, art = ns.CornerArt(key); add(art)
        add((ns.MetalFinish(key)))
    elseif t.style == "GLASS" then
        add(ns.GlassSubStyle(key) and (ns.GlassSubStyle(key) == "crystal" and "crystal" or "stained glass"))
    elseif t.style == "CELESTIAL" then
        local sky = ns.SkyFeature and ns.SkyFeature(key)
        add(sky and ({ [0] = "moon", "aurora", "nebula", "sun" })[sky] or nil)
    end
    if ns.ThemeMood then local okM, mood = pcall(ns.ThemeMood, ns, key); if okM then add(mood) end end     -- (ThemeRules.lua's calm, cosy, bold)
    if t.season then add("seasonal"); add(t.yearSeason and "season" or "holiday"); add(tostring(t.season):lower()) end     -- (15.0: a season of the year is no holiday)
    add(ns.EMBLEMS[ns.ThemeEmblem(key) + 1])
    add(ns.ThemeUserNote(key))
    return table.concat(words, " "):lower()
end

-- 88: your own note on any theme (built-in ones too), shown in the picker and found by its search.
function ns.ThemeUserNote(key)
    local notes = ns.db and ns.db.themeNotes
    local n = type(notes) == "table" and notes[key]
    return type(n) == "string" and n ~= "" and n or nil
end
function ns.SetThemeUserNote(key, text)
    if not (ns.db and type(key) == "string" and ns.themes[key]) then return nil end
    if type(ns.db.themeNotes) ~= "table" then ns.db.themeNotes = {} end
    local clean = ns.CleanThemeWords and ns.CleanThemeWords(text, 80) or nil
    ns.db.themeNotes[key] = clean
    return clean
end

-- 97: a reworked favorite kept as it was: the accent each theme wore before 14.0 changed it.
ns.CLASSIC_ACCENT = { DARK = "GOLD", FROSTFIRE = "EMBER", DREAM = "GOLD", JUNGLE = "AMBER", TIDAL = "CORAL", OAK = "AMBER" }
function ns.ClassicAccent(key) return ns.CLASSIC_ACCENT[key or ""] end
function ns:UseClassicTheme(key)
    local a = ns.ClassicAccent(key)
    if not a then return nil end
    return ns:UseTheme(key, a)
end

-- 92, 93: the accent from your gear (the quality color of your best equipped item) or from your mount
-- (a color its name says: "Swift Blue Raptor", "Black Stallion"), with accentFrom = "gear" or "mount".
-- Otherwise, and on foot, the theme's own accent. The game tells add-ons no colors of a mount or an item
-- beyond these, so a mount whose name has no color leaves the accent as it is.
ns.QUALITY_ACCENT = { [2] = "EMERALD", [3] = "AZURE", [4] = "ORCHID", [5] = "EMBER", [6] = "GOLD", [7] = "ICE", [8] = "ICE" }
function ns.BestQualityAccent(qualities)
    local best
    for _, q in pairs(qualities or {}) do
        if type(q) == "number" and (not best or q > best) then best = q end
    end
    return best and ns.QUALITY_ACCENT[best] or nil, best
end
ns.MOUNT_COLORS = {
    { "SCARLET", { "red", "crimson", "scarlet", "rot", "rouge", "rojo", "vermelh", "ross", "красн" } },
    { "AZURE", { "blue", "azure", "blau", "bleu", "azul", "blu", "син" } },
    { "EMERALD", { "green", "emerald", "grün", "vert", "verde", "зелен" } },
    { "ICE", { "white", "snow", "frost", "ivory", "weiß", "blanc", "blanco", "branco", "bianc", "бел" } },
    { "PLATINUM", { "black", "gray", "grey", "silver", "schwarz", "grau", "noir", "gris", "negro", "preto", "nero", "черн", "сер" } },
    { "GOLD", { "gold", "golden", "palomino", "dorad", "dourad", "dorat", "золот" } },
    { "BRONZE", { "brown", "chestnut", "bay", "pinto", "dun", "braun", "brun", "marrón", "marrom", "marron", "коричн" } },
    { "VIOLET", { "purple", "violet", "lila", "violett", "morado", "roxo", "viola", "фиолет" } },
    { "EMBER", { "orange", "fiery", "flame" } },
    { "AMBER", { "yellow", "gelb", "jaune", "amarill", "amarel", "giall", "желт" } },
    { "TURQUOISE", { "teal", "turquoise", "türkis", "turquesa", "turchese" } },
    { "ROSE", { "pink", "rosa", "rose" } },
    { "MINT", { "spectral", "ghost" } },
    { "FEL", { "fel", "venom" } },
}
function ns.MountAccent(name)
    if type(name) ~= "string" or ns:IsSecret(name) then return nil end
    local lower = " " .. name:lower():gsub("[%p]", " ") .. " "
    for _, row in ipairs(ns.MOUNT_COLORS) do
        for _, w in ipairs(row[2]) do
            if lower:find(w, 1, true) and (#w > 3 or lower:find("%s" .. w .. "%s")) then return row[1] end
        end
    end
    return nil
end
local function MountName()
    if not ns.Yes(IsMounted and IsMounted()) then return nil end
    local read = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    if not read then return nil end
    local MJ = C_MountJournal
    for i = 1, 40 do
        local ok, a = pcall(read, "player", i, "HELPFUL")
        if not ok or type(a) ~= "table" then break end
        local id = a.spellId
        if type(id) == "number" and not ns:IsSecret(id) and MJ and MJ.GetMountFromSpell then
            local okM, mount = pcall(MJ.GetMountFromSpell, id)
            if okM and type(mount) == "number" and not ns:IsSecret(mount) and MJ.GetMountInfoByID then
                local okN, name = pcall(MJ.GetMountInfoByID, mount)
                if okN and type(name) == "string" and not ns:IsSecret(name) then return name end
            end
        end
    end
    return nil
end
local SLOTS = { 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18 }      -- (not the shirt or the tabard)
local function GearAccent()
    if not GetInventoryItemQuality then return nil end
    local qs = {}
    for _, s in ipairs(SLOTS) do
        local ok, q = pcall(GetInventoryItemQuality, "player", s)
        if ok and type(q) == "number" and not ns:IsSecret(q) then qs[#qs + 1] = q end
    end
    return (ns.BestQualityAccent(qs))
end
-- The accent wanted now, or nil for the theme's own.
function ns.AccentFromNow(source)
    if source == "gear" then return GearAccent() end
    if source == "mount" then return ns.MountAccent(MountName()) end
    return nil
end
function ns:ApplyAccentFrom()
    local db = ns.db
    if type(db) ~= "table" or ns.accentFromBusy then return false end
    local source = db.accentFrom
    local t = ns.themes[db.theme or ""]
    local own = t and t.accent or db.accent
    local want
    if source == "gear" or source == "mount" then want = ns.AccentFromNow(source) or own
    elseif db.accentFromWas then want = own end                      -- (switched back: the theme's own accent)
    db.accentFromWas = (source == "gear" or source == "mount") or nil
    if not want or want == db.accent then return false end
    if (source == "gear" or source == "mount") and ns.ThemeRaidLocked and ns:ThemeRaidLocked() then return false end   -- (14.0) Theme lock in raids
    if ns.Yes(InCombatLockdown and InCombatLockdown()) then ns.accentPending = true; return false end
    ns.accentPending = nil
    ns.accentFromBusy = true
    db.accent = want
    pcall(ns.Retheme, ns)
    ns.accentFromBusy = nil
    return true
end

-- (a theme put on brings its own accent: yours from the gear or the mount comes back after it)
ns:OnTheme(function()
    local src = ns.db and ns.db.accentFrom
    if (src == "gear" or src == "mount") and not ns.accentFromBusy and ns.After then
        ns:After(0.1, function() pcall(ns.ApplyAccentFrom, ns) end)
    end
end)

-- The events: gear, mount, the end of a fight; and the game's windows that take a seal.
do
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_MOUNT_DISPLAY_CHANGED",
                         "PLAYER_REGEN_ENABLED", "ADDON_LOADED" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Theme looks", function(_, event)
        if not ns.db then return end
        if event == "ADDON_LOADED" or event == "PLAYER_ENTERING_WORLD" then SealWatch() end
        if event == "ADDON_LOADED" then return end
        if event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_EQUIPMENT_CHANGED" or event == "PLAYER_MOUNT_DISPLAY_CHANGED"
            or (event == "PLAYER_REGEN_ENABLED" and ns.accentPending) then
            ns:After(0.3, function() pcall(ns.ApplyAccentFrom, ns) end)
        end
    end))
end
