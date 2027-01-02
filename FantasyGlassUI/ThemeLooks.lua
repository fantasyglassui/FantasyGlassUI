local _, ns = ...

-- 14.0 (theme overhaul, ideas 14-45): the smaller pieces round the themes. A frost along a glass pane's sides,
-- lettering by theme, moods, themes for your class, color-blind-safe accents, a brightness per theme, night
-- mode, a gentle motion per family, a heavier rim on metal and stone, item quality colors fitted to the
-- theme, a theme of the week and a theme kept for one character. Each is a small helper here; Core.lua and
-- Skin.lua call them where the palette is built and the panels are dressed.

local function Clamp(x) return math.max(0, math.min(1, tonumber(x) or 0)) end
function ns.ThemeMix(a, b, k) return { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k } end
local function Scaled(c, f) return { Clamp(c[1] * f), Clamp(c[2] * f), Clamp(c[3] * f) } end
local function Lum(c)                                         -- (as tests/theme_quality.py measures it)
    local function f(x) if x <= 0.03928 then return x / 12.92 end return ((x + 0.055) / 1.055) ^ 2.4 end
    return 0.2126 * f(c[1]) + 0.7152 * f(c[2]) + 0.0722 * f(c[3])
end
local function Contrast(a, b)
    local x, y = Lum(a), Lum(b)
    if x < y then x, y = y, x end
    return (x + 0.05) / (y + 0.05)
end
ns.ThemeLuminance = Lum
ns.ThemeLooksContrast = Contrast                             -- (ThemeEditor.lua has ns.ThemeContrast)

------------------------------------------------------------------------------------------------------------
-- Idea 18: moods inside each family. Worked out from the theme's colors: a near-black sky with a faint rim
-- is dark; a soft, gray-ish accent is calm; a strong accent with a strong rim is bold; the rest warm or cool
-- by the accent's hue. A few themes are named for their mood and say so themselves.
------------------------------------------------------------------------------------------------------------
ns.moodOrder = { "bold", "warm", "cool", "calm", "dark" }
ns.moodNames = { bold = "Bold", warm = "Warm", cool = "Cool", calm = "Calm", dark = "Dark" }
local MOOD_OF = { CALM = "calm", BOLD = "bold", COSY = "warm", C_CAMPFIRE = "warm" }
local WARM_HUES = { red = true, orange = true, gold = true, pink = true }
function ns.ThemeFeel(key)
    local t = key and ns.themes[key]
    if not t then return nil end
    if type(t.mood) == "string" and ns.moodNames[t.mood] then return t.mood end
    if MOOD_OF[key] then return MOOD_OF[key] end
    if tostring(key):find("CONTRAST", 1, true) then return "bold" end
    local c = ns:ThemeColors(key)
    if not c then return "calm" end
    local a, bg, bd = c.accent, c.bg, c.border
    local edge = Contrast(bd, bg)
    if Lum(bg) < 0.0035 and edge < 2.8 then return "dark" end
    local chroma = math.max(a[1], a[2], a[3]) - math.min(a[1], a[2], a[3])
    local hue = ns.HueGroup(a)
    if chroma < 0.45 or hue == "neutral" then return "calm" end
    if chroma >= 0.7 and edge >= 3.0 then return "bold" end
    return WARM_HUES[hue] and "warm" or "cool"
end
-- The list in mood groups (ns.moodOrder), each in the order it came; and each tile's group.
function ns.ByMood(list)
    local buckets = {}
    for _, key in ipairs(list or {}) do
        local m = ns.ThemeFeel(key) or "calm"
        buckets[m] = buckets[m] or {}
        table.insert(buckets[m], key)
    end
    local out, groups = {}, {}
    for _, m in ipairs(ns.moodOrder) do
        for _, key in ipairs(buckets[m] or {}) do out[#out + 1] = key; groups[#out] = m end
    end
    return out, groups
end

------------------------------------------------------------------------------------------------------------
-- Idea 20: themes suggested for your class. Your class color's own three first (one per family), then a
-- few that suit the class, in every family.
------------------------------------------------------------------------------------------------------------
ns.CLASS_THEMES = {
    WARRIOR     = { "BLOOD", "STEEL", "FORGE", "IRONFORGE", "CRIMSON", "C_BLOODMOON", "C_COMET" },
    PALADIN     = { "LIGHTFORGED", "HOLYLIGHT", "ROYAL", "SUNWELL", "GILDED", "C_HARVEST", "C_ZENITH" },
    HUNTER      = { "FOREST", "JUNGLE", "OAK", "STRANGLETHORN", "EMERALD", "C_GROVE", "C_HARVEST" },
    ROGUE       = { "ONYX", "SHADOW", "DEADMINES", "NOIR", "GRAPHITE", "C_ECLIPSE", "C_DUSKWOOD" },
    PRIEST      = { "BONE", "SUNWELL", "MOON", "PEARL", "HOLYLIGHT", "C_PEARLMOON", "C_MOON" },
    SHAMAN      = { "STORMCALLER", "TIDAL", "TAUREN", "E_EARTH", "E_WATER", "C_STARSTORM", "C_TIDES" },
    MAGE        = { "ARCANE", "COLD", "FROSTFIRE", "LIBRARY", "GLACIER", "C_ARCANE", "C_CRYSTAL" },
    WARLOCK     = { "FEL", "NETHER", "PLAGUE", "SHADOW", "VOID", "C_FELSKY", "C_VOID" },
    DRUID       = { "DREAM", "AUTUMN", "NATURE", "MOONWELL", "ELWYNN", "C_MOONGLADE", "C_EMERALD" },
    DEATHKNIGHT = { "TUNDRA", "PLAGUE", "STEEL", "SCHOLOMANCE", "FROSTED", "C_NAXX", "C_WINTER" },
}
ns.CLASS_COLOR_THEMES = { "GCLASS", "CLASS", "CCLASS" }
function ns.ClassThemes(class)
    if not class then
        local ok, _, token = pcall(UnitClass, "player")
        class = ok and token or nil
    end
    local out, seen = {}, {}
    local function add(k) if ns.themes[k] and not seen[k] then seen[k] = true; out[#out + 1] = k end end
    for _, k in ipairs(ns.CLASS_COLOR_THEMES) do add(k) end
    for _, k in ipairs(ns.CLASS_THEMES[class or ""] or {}) do add(k) end
    return out
end

------------------------------------------------------------------------------------------------------------
-- Idea 16: lettering by theme (themeFonts). Each theme names a lettering of its own family's kind: Glass
-- the modern faces, Fantasy the book and carved ones (by its material and its people), Celestial the
-- scholarly ones. Never over a lettering made for reading (Readable, Dyslexia-friendly), and never on the
-- high-contrast themes, which keep what you chose.
------------------------------------------------------------------------------------------------------------
local FONT_OF = {
    NOIR = "TITILLIUM", GRAPHITE = "TITILLIUM", OBSIDIAN = "TITILLIUM", STEELBLUE = "TITILLIUM", STORM = "TITILLIUM",
    VOID = "TOMORROW", NEBULA = "TOMORROW", INDIGO = "TOMORROW", MIDNIGHT = "TOMORROW", GNOME = "CHAKRA",
    BLOSSOM = "BAI", BLUSH = "BAI", LAVENDER = "BAI", PEARL = "BAI", CALM = "BAI", MINTLEAF = "BAI", ORCHID = "BAI",
    BOLD = "POSTER", E_FIRE = "RAJDHANI", E_WATER = "RAJDHANI", E_EARTH = "RAJDHANI", E_AIR = "RAJDHANI",
    HOLYLIGHT = "SCHOLAR", NATURE = "BARLOW",
    ALLIANCE = "IMPERIAL", HUMAN = "IMPERIAL", LIGHTFORGED = "IMPERIAL", ROYAL = "IMPERIAL", SUNWELL = "IMPERIAL", SCARLETMON = "IMPERIAL",
    HORDE = "WARBAND", ORC = "WARBAND", TROLL = "WARBAND", BLACKROCK = "WARBAND", BLOOD = "WARBAND", ZULGURUB = "WARBAND",
    LIBRARY = "SCHOLAR", SCHOLOMANCE = "SCHOLAR", BONE = "CAUDEX", DWARF = "SLAB", IRONFORGE = "SLAB", GNOMEREGAN = "SLAB",
    S_HALLOW = "PIRATA", S_DARKMOON = "FONDA", S_LOVE = "FONDA", S_WINTERVEIL = "STORYBOOK", S_BREWFEST = "SLAB",
    Y_WINTER = "BAI", Y_SPRING = "FONDA", Y_SUMMER = "ELEGANT", Y_AUTUMN = "STORYBOOK",     -- (15.0, idea 120)
    C_ARCANE = "SCHOLAR", C_ASTROLABE = "SCHOLAR", C_SHENDRALAS = "SCHOLAR",
    C_DEEPSPACE = "TOMORROW", C_REDPLANET = "TOMORROW", C_COMET = "TOMORROW", C_NEBULA = "TOMORROW", C_VOID = "TOMORROW",
    C_NIGHTELF = "ELEGANT", C_MOON = "ELEGANT", C_MOONGLADE = "ELEGANT", C_ASHENVALE = "ELEGANT", C_LUNAR = "ELEGANT", C_HYJAL = "ELEGANT",
    C_UNDEAD = "PIRATA", C_SHADOWFANG = "PIRATA", C_DUSKWOOD = "PIRATA",
}
local FONT_BY_MATERIAL = { metal = "KNIGHTLY", stone = "ROMAN", wood = "MEDIEVAL", bark = "UNCIAL", vellum = "CAUDEX", leather = "STORYBOOK" }
local FAMILY_FONT = { GLASS = "GLASS", CELESTIAL = "CHRONICLE", FANTASY = "STORYBOOK" }
local KEEP_FONT = { CONTRAST = true, FCONTRAST = true, C_CONTRAST = true }
local READING = { READABLE = true, DYSLEXIC = true }
-- The lettering a theme suggests (whether or not themeFonts is on), or nil where it keeps yours.
function ns.ThemeFont(key)
    local t = key and ns.themes[key]
    if not t or KEEP_FONT[key] or t.custom then return nil end
    if type(t.font) == "string" and ns.fontStyles[t.font] then return t.font end
    if FONT_OF[key] and ns.fontStyles[FONT_OF[key]] then return FONT_OF[key] end
    local style = t.style or "FANTASY"
    if style == "FANTASY" and key ~= "CLASS" and ns.MaterialArt then
        local _, material = ns.MaterialArt(key)
        if FONT_BY_MATERIAL[material] then return FONT_BY_MATERIAL[material] end
    end
    return FAMILY_FONT[style] or "GLASS"
end
-- With themeFonts on: the lettering to use now (ApplyTheme asks), else nil.
function ns.ThemeFontStyle()
    local db = ns.db
    if not (db and db.themeFonts) or READING[db.fontStyle or ""] then return nil end
    return ns.ThemeFont(ns.CelestialFor and ns.CelestialFor(db.theme) or db.theme)
end

------------------------------------------------------------------------------------------------------------
-- Ideas 29 and 30: a brightness per theme (themeBright: { [theme] = percent }, 70 to 130) for the panels,
-- and night mode (nightMode) which dims the brightest parts: the words, the light along the panes, the
-- buttons' lettering, the rims and the accent. BuildPalette and ApplyAccent call these last.
------------------------------------------------------------------------------------------------------------
local PANEL_ROLES = { "bg", "bg2", "bg3", "bg4", "window", "inset", "field", "trough", "plate", "plate2" }
function ns.ThemeBrightness(key)
    local db = ns.db
    key = key or (db and db.theme)
    local list = db and db.themeBright
    local v = type(list) == "table" and key and tonumber(list[key]) or nil
    if not v then return 100 end
    return math.max(70, math.min(130, math.floor(v + 0.5)))
end
function ns.SetThemeBrightness(v, key)
    local db = ns.db
    if not db then return nil end
    key = key or db.theme or "SMOKE"
    if type(db.themeBright) ~= "table" then db.themeBright = {} end
    v = math.max(70, math.min(130, math.floor((tonumber(v) or 100) + 0.5)))
    db.themeBright[key] = (v ~= 100) and v or nil                -- (100 is the theme as made: nothing kept)
    return v
end
local NIGHT = { text = 0.84, light = 0.7, btn = 0.86, border = 0.88, accent = 0.85 }
ns.NIGHT = NIGHT
function ns.AdjustPaletteValues(th, C, edge, f, night)
    if f == 1 and not night then return edge end
    local edgeF = (1 + (f - 1) * 0.6) * (night and NIGHT.border or 1)
    if f ~= 1 then
        for _, role in ipairs(PANEL_ROLES) do if C[role] then C[role] = Scaled(C[role], f) end end
        for i = 1, 3 do th.bg[i] = Clamp(th.bg[i] * f) end
    end
    for i = 1, 3 do th.border[i] = Clamp(th.border[i] * edgeF) end
    C.border = { th.border[1], th.border[2], th.border[3] }
    if edge then edge = Scaled(edge, edgeF) end
    if night then
        for _, role in ipairs({ "text", "dim", "faint" }) do if C[role] then C[role] = Scaled(C[role], NIGHT.text) end end
        if th.light then th.light = Scaled(th.light, NIGHT.light) end
        if th.btn then th.btn = Scaled(th.btn, NIGHT.btn) end
    end
    return edge
end
function ns.AdjustPalette()
    local db, th, C = ns.db, ns.theme, ns.colors
    if not (db and th and C and C.bg) then return end
    local f = ns.ThemeBrightness(ns.CelestialFor and ns.CelestialFor(db.theme) or db.theme) / 100
    ns.celestialEdge = ns.AdjustPaletteValues(th, C, ns.celestialEdge, f, db.nightMode and true or false)
end

------------------------------------------------------------------------------------------------------------
-- Idea 28: color-blind-safe accents (colorblindAccent, with the color-blind switch on). An accent in a hue
-- that kind of color vision mixes up is moved to one it tells apart, keeping its lightness: for red-green,
-- greens go to a sky blue and reds to a pink-magenta; for blue-yellow, teals and blues go to a clear blue
-- and violets to a rose. With no color at all the hue stays. In every case the accent is kept bright
-- enough to stand out on the panels by brightness alone.
------------------------------------------------------------------------------------------------------------
local SAFE = {
    redgreen   = { green = { 0.30, 0.74, 1.00 }, red = { 1.00, 0.42, 0.80 } },
    blueyellow = { teal = { 0.36, 0.58, 1.00 }, violet = { 1.00, 0.46, 0.62 } },
}
function ns.SafeAccent(r, g, b, vision)
    local swap = SAFE[vision or ""]
    local hue = ns.HueGroup({ r, g, b })
    local to = swap and swap[hue]
    if to then
        local was = math.max(r, g, b)
        local top = math.max(to[1], to[2], to[3])
        local k = (top > 0) and (was / top) or 1
        r, g, b = Clamp(to[1] * k), Clamp(to[2] * k), Clamp(to[3] * k)
    end
    local seen = 0.299 * r + 0.587 * g + 0.114 * b
    if seen < 0.62 then                                      -- (lifted toward white until it reads by brightness)
        local t = (0.62 - seen) / math.max(0.01, 1 - seen)
        r, g, b = r + (1 - r) * t, g + (1 - g) * t, b + (1 - b) * t
    end
    return r, g, b
end
function ns.AdjustAccent()
    local db, th = ns.db, ns.theme
    local a = th and th.accent
    if not (db and a) then return end
    local vision = db.colorblind and db.colorblindAccent ~= false and ns.ColorVision and ns:ColorVision() or nil
    if vision then a[1], a[2], a[3] = ns.SafeAccent(a[1], a[2], a[3], vision) end
    if db.nightMode then for i = 1, 3 do a[i] = Clamp(a[i] * NIGHT.accent) end end
end

------------------------------------------------------------------------------------------------------------
-- Idea 41: item quality colors that sit well on the theme, meaning kept (themeQuality). Purple stays
-- purple: Fantasy deepens it a touch toward the panel, Celestial lifts it toward starlight, Glass takes a
-- hint of the accent. Gray and white items are left alone.
------------------------------------------------------------------------------------------------------------
local QUALITY_LEAN = { FANTASY = { 0.08, 0.93, 0 }, CELESTIAL = { 0.06, 1, 0.08 }, GLASS = { 0.06, 1, 0 } }
function ns.ThemeQuality(r, g, b)
    local db, th = ns.db, ns.theme
    if not (db and db.themeQuality ~= false and th and th.accent) then return r, g, b end
    if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then return r, g, b end
    local lean = QUALITY_LEAN[ns.style] or QUALITY_LEAN.GLASS
    local a, t, deep, lift = th.accent, lean[1], lean[2], lean[3]
    local function one(c, ac) c = (c * (1 - t) + ac * t) * deep; return Clamp(c + (1 - c) * lift) end
    return one(r, a[1]), one(g, a[2]), one(b, a[3])
end

------------------------------------------------------------------------------------------------------------
-- Idea 36: frame thickness per theme. Fantasy themes of metal and stone (and those with rivets in their
-- corners) wear a heavier rim: a second line inside the edge. Glass and Celestial keep their fine line.
------------------------------------------------------------------------------------------------------------
function ns.ThemeEdgeWeight(key)
    if key == nil and ns.Follow17Panels and ns.Follow17Panels() and ns.PANEL17 then return ns.PANEL17.border end   -- (17.0: one line)
    key = key or (ns.db and ns.db.theme)
    local t = key and ns.themes[key]
    if not t or (t.style or "FANTASY") ~= "FANTASY" then return 1 end
    local material, corner
    if ns.MaterialArt then material = select(2, ns.MaterialArt(key)) end   -- (the `and` form kept only the first value)
    if ns.CornerArt then corner = select(2, ns.CornerArt(key)) end
    if material == "metal" or material == "stone" or corner == "rivet" then return 2 end
    return 1
end
local heavyRims = setmetatable({}, { __mode = "k" })
function ns.HeavyRim(frame)
    if type(frame) ~= "table" or not frame.CreateTexture or rawget(frame, "suiHeavyRim") then return nil end
    local lines = {}
    for i, side in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
        local t = frame:CreateTexture(nil, "BORDER", nil, -1)
        t:SetTexture(ns.FLAT)
        if i <= 2 then
            t:SetHeight(1)
            t:SetPoint(side .. "LEFT", frame, side .. "LEFT", 1, (side == "TOP") and -1 or 1)
            t:SetPoint(side .. "RIGHT", frame, side .. "RIGHT", -1, (side == "TOP") and -1 or 1)
        else
            t:SetWidth(1)
            t:SetPoint("TOP" .. side, frame, "TOP" .. side, (side == "LEFT") and 1 or -1, -1)
            t:SetPoint("BOTTOM" .. side, frame, "BOTTOM" .. side, (side == "LEFT") and 1 or -1, 1)
        end
        ns:Paint(t, "SetVertexColor", "@border", 0.55)
        t.sui = true
        lines[i] = t
    end
    frame.suiHeavyRim = lines
    heavyRims[frame] = true
    local on = ns.ThemeEdgeWeight() >= 2
    for _, t in ipairs(lines) do t:SetShown(on) end
    return lines
end

------------------------------------------------------------------------------------------------------------
-- Idea 14: a frosted edge on Glass (glassFrost). The pane's two sides catch the light at the top and the
-- frost fades out going down, so it never draws a box round the pane: no line along the foot.
------------------------------------------------------------------------------------------------------------
local frosts = setmetatable({}, { __mode = "k" })
-- (14.5, idea 200) softer on a small window: the frost's strength, as a share, for a pane w by h (its shorter
-- side under 120: half; from 240 up: all of it; between, in step). nil sizes (or ones the game hides): all of it.
function ns.FrostSoftness(w, h)
    w, h = tonumber(w), tonumber(h)
    if not w or not h or ns:IsSecret(w) or ns:IsSecret(h) or w <= 0 or h <= 0 then return 1 end
    local m = math.min(w, h)
    if m >= 240 then return 1 end
    if m <= 120 then return 0.5 end
    return 0.5 + 0.5 * (m - 120) / 120
end
local function FrostColor(t)
    local lt = ns.theme and ns.theme.light or { 1, 1, 1 }
    local a = (t.suiFrostA or 0.3) * (t.suiFrostK or 1)
    if t.SetGradient and CreateColor then
        t:SetGradient("VERTICAL", CreateColor(lt[1], lt[2], lt[3], 0), CreateColor(lt[1], lt[2], lt[3], a))
    else
        t:SetVertexColor(lt[1], lt[2], lt[3], a * 0.4)
    end
end
function ns.GlassFrost(frame, side)
    if type(frame) ~= "table" or not frame.CreateTexture or rawget(frame, "suiFrost") then return nil end
    side = tonumber(side) or 1
    local made = {}
    for _, point in ipairs({ "LEFT", "RIGHT" }) do
        local x = (point == "LEFT") and 1 or -1
        for k, def in ipairs({ { 1, 0.30 }, { 4, 0.07 } }) do            -- a bright line, and a soft haze inside it
            local t = frame:CreateTexture(nil, "BORDER", nil, -2)
            t:SetTexture(ns.FLAT)
            t:SetWidth(def[1])
            t:SetPoint("TOP" .. point, frame, "TOP" .. point, x * ((k == 1) and 1 or 2), -(side + 1))
            t:SetPoint("BOTTOM" .. point, frame, "BOTTOM" .. point, x * ((k == 1) and 1 or 2), side + 1)
            t.suiFrostA = def[2]
            t.suiGradient = true
            t.sui = true
            FrostColor(t)
            made[#made + 1] = t
        end
    end
    frame.suiFrost = made
    frosts[frame] = true
    local function Soften(_, w, h)                            -- (14.5, idea 200) softer on a small window, the haze narrower
        if w == nil then
            local okW, fw = pcall(frame.GetWidth, frame)
            local okH, fh = pcall(frame.GetHeight, frame)
            w, h = okW and fw, okH and fh
        end
        local k = ns.FrostSoftness(w, h)
        for i, t in ipairs(made) do
            if t.suiFrostK ~= k then
                t.suiFrostK = k
                if i % 2 == 0 then t:SetWidth(k < 1 and 2 or 4) end
                FrostColor(t)
            end
        end
    end
    Soften()
    if frame.HookScript then pcall(frame.HookScript, frame, "OnSizeChanged", Soften) end
    local on = not (ns.db and ns.db.glassFrost == false)
    for _, t in ipairs(made) do t:SetShown(on) end
    return made
end

------------------------------------------------------------------------------------------------------------
-- Idea 37: gentle motion by family (themeMotion). Celestial has had its stars for long (Still sky holds
-- them). Glass: now and then a glint of light runs along the top edge of one large window. Fantasy: the
-- corner pieces flicker softly, like candlelight. All of it the game's own animation, held still by Reduce
-- motion, in a fight, or with the switch off.
------------------------------------------------------------------------------------------------------------
local motionLoops, glassWindows = {}, setmetatable({}, { __mode = "k" })
local inFight = false
function ns.ThemeMotionOn()
    return (ns.db and ns.db.themeMotion ~= false) and ns:Motion() and not inFight or false
end
local motionWatch
local function WatchMotion()
    if motionWatch or not ns.Every then return end
    motionWatch = true
    local was = ns.ThemeMotionOn()
    local function Apply()
        local now = ns.ThemeMotionOn()
        if now == was then return end
        was = now
        for _, g in ipairs(motionLoops) do
            if now then pcall(g.Play, g) else pcall(g.Stop, g) end
        end
    end
    ns.ApplyThemeMotion = Apply
    ns:Every(2, "Theme motion", Apply)
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_DISABLED")
    pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_ENABLED")
    ev:SetScript("OnEvent", ns:Guard("Theme motion", function(_, event)
        inFight = event == "PLAYER_REGEN_DISABLED"
        Apply()
    end))
end
-- Fantasy: each corner piece's own soft flicker, out of step with the others.
function ns.CornerFlicker(corners)
    if type(corners) ~= "table" then return 0 end
    local n = 0
    for i, t in ipairs(corners) do
        if type(t) == "table" and t.CreateAnimationGroup and not rawget(t, "suiFlicker") then
            local g = t:CreateAnimationGroup()
            if g.SetLooping then g:SetLooping("BOUNCE") end
            local a = g:CreateAnimation("Alpha")
            a:SetFromAlpha(1)
            a:SetToAlpha(0.72)
            a:SetDuration(1.7 + (i % 4) * 0.45)
            if a.SetSmoothing then a:SetSmoothing("IN_OUT") end
            t.suiFlicker = g
            motionLoops[#motionLoops + 1] = g
            if ns.ThemeMotionOn() and g.Play then g:Play() end
            n = n + 1
        end
    end
    WatchMotion()
    return n
end
-- Glass: the glint along a window's top edge (made the first time it is needed).
local function Glint(frame)
    local s = rawget(frame, "suiGlint")
    if not s then
        s = frame:CreateTexture(nil, "BORDER", nil, 3)
        s.ignoreInLayout = true                                        -- (14.0.3: never sizes a box the game lays out)
        s:SetTexture(ns.MEDIA .. "line.tga")
        s:SetSize(90, 5)
        if s.SetBlendMode then s:SetBlendMode("ADD") end
        local lt = ns.theme.light
        s:SetVertexColor(lt[1], lt[2], lt[3], 0.8)
        s:SetAlpha(0)
        s.sui = true
        local g = s.CreateAnimationGroup and s:CreateAnimationGroup()
        if g then
            local fadeIn = g:CreateAnimation("Alpha"); fadeIn:SetFromAlpha(0); fadeIn:SetToAlpha(1); fadeIn:SetDuration(0.4)
            local move = g:CreateAnimation("Translation"); move:SetDuration(1.6)
            local fadeOut = g:CreateAnimation("Alpha"); fadeOut:SetFromAlpha(1); fadeOut:SetToAlpha(0); fadeOut:SetDuration(0.5)
            if fadeOut.SetStartDelay then fadeOut:SetStartDelay(1.1) end
            s.run, s.move = g, move
        end
        frame.suiGlint = s
    end
    local ok, w = pcall(frame.GetWidth, frame)
    if not (ok and type(w) == "number") or ns:IsSecret(w) or w < 160 then return false end
    s:ClearAllPoints()
    s:SetPoint("CENTER", frame, "TOPLEFT", 50, -1)
    if s.move then s.move:SetOffset(w - 100, 0) end
    if s.run then s.run:Stop(); s.run:Play() end
    return true
end
ns.GlassGlint = Glint
local nextGlint = 0
function ns.GlintTick()
    if not ns.ThemeMotionOn() or ns.style ~= "GLASS" then return nil end
    local now = GetTime()
    if now < nextGlint then return nil end
    nextGlint = now + 9 + math.random() * 9                     -- (one every quarter of a minute or so, somewhere)
    local shown = {}
    for f in pairs(glassWindows) do
        local ok, v = pcall(f.IsVisible, f)
        if ok and v then shown[#shown + 1] = f end
    end
    if #shown == 0 then return nil end
    local f = shown[math.random(#shown)]
    ns.lastGlint = f
    Glint(f)
    return f
end
function ns.GlassMotion(frame)
    if type(frame) ~= "table" then return end
    glassWindows[frame] = true
    if not ns.glintWatch and ns.Every then ns.glintWatch = true; ns:Every(1, "Glass glint", ns.GlintTick) end
    WatchMotion()
end

-- A theme switch: the frost takes the new light, the heavy rim follows the new theme's weight.
ns:OnTheme(function()
    local frostOn = not (ns.db and ns.db.glassFrost == false)
    for f in pairs(frosts) do
        for _, t in ipairs(rawget(f, "suiFrost") or {}) do FrostColor(t); t:SetShown(frostOn) end
    end
    local heavy = ns.ThemeEdgeWeight() >= 2
    for f in pairs(heavyRims) do
        for _, t in ipairs(rawget(f, "suiHeavyRim") or {}) do t:SetShown(heavy) end
    end
end)

------------------------------------------------------------------------------------------------------------
-- (14.0, theme idea 15) Glass tinting the world behind it (glassWorldTint, off at first). The game lets no
-- add-on blur or recolor the world itself, but a glass pane is see-through: a faint wash of the theme's light
-- and accent laid in the pane, under its words and its sheen, colors what shows through it, deeper at the
-- foot like tinted glass. The more see-through the panes (Layout), the more it shows; a light theme takes
-- half as much. Glass only. Still: no motion.
------------------------------------------------------------------------------------------------------------
local tints = setmetatable({}, { __mode = "k" })
-- The wash for a theme: its color (the light, half way to the accent) and the alpha at the top and the foot.
function ns.GlassTintColor(light, accent, see, pale)
    light = type(light) == "table" and light or { 1, 1, 1 }
    accent = type(accent) == "table" and accent or light
    local c = { Clamp((light[1] + accent[1]) / 2), Clamp((light[2] + accent[2]) / 2), Clamp((light[3] + accent[3]) / 2) }
    local foot = 0.05 + 0.2 * Clamp(1 - (tonumber(see) or 0.78))
    if pale then foot = foot / 2 end
    return c, foot * 0.3, foot
end
function ns.GlassTintOn()
    return ns.db ~= nil and ns.db.glassWorldTint == true and ns.style == "GLASS"
end
local function TintColor(t)
    local th = ns.theme or {}
    local c, top, foot = ns.GlassTintColor(th.light, th.accent, ns.panelAlpha, ns.IsPalePanel and ns.IsPalePanel(th.bg))
    if t.SetGradient and CreateColor then
        t:SetGradient("VERTICAL", CreateColor(c[1], c[2], c[3], foot), CreateColor(c[1], c[2], c[3], top))
    else
        t:SetVertexColor(c[1], c[2], c[3], (top + foot) / 2)
    end
end
function ns.GlassTint(frame)
    if type(frame) ~= "table" or not frame.CreateTexture or rawget(frame, "suiWorldTint") then return nil end
    local t = frame:CreateTexture(nil, "BACKGROUND", nil, -6)        -- (over the pane's fill at -8, under the sheen)
    t:SetPoint("TOPLEFT", 1, -1)
    t:SetPoint("BOTTOMRIGHT", -1, 1)
    t:SetTexture(ns.FLAT)
    t.sui = true
    t.suiGradient = true
    frame.suiWorldTint = t
    tints[frame] = true
    TintColor(t)
    t:SetShown(ns.GlassTintOn())
    return t
end
ns:OnTheme(function()
    local on = ns.GlassTintOn()
    for f in pairs(tints) do
        local t = rawget(f, "suiWorldTint")
        if t then TintColor(t); t:SetShown(on) end
    end
end)

------------------------------------------------------------------------------------------------------------
-- (14.0, theme idea 74) Headings in capitals (headingCaps, off at first). The game draws no small caps and
-- has no letter spacing (a font string only spaces its lines), so this is what can be done: the headings of
-- the add-on's own windows (what ns:Font letters as a title, in the theme's heading face) are shown in
-- capitals. The words kept are your own: switched off, they come back as written. Latin letters with
-- accents and Cyrillic are put in capitals too; Korean and Chinese have none and stay as they are. The
-- game's windows keep their headings. Color codes, links and icons in a heading are left alone.
------------------------------------------------------------------------------------------------------------
local CAPS_PAIR = { [197] = { [147] = 146 } }                 -- (oe: the one French letter outside Latin-1)
local function CharLen(b)
    if b >= 240 then return 4 elseif b >= 224 then return 3 elseif b >= 192 then return 2 end
    return 1
end
local ESC_END = { T = "|t", A = "|a", H = "|h", K = "|k" }
function ns.UpperHeading(text)
    if type(text) ~= "string" or text == "" then return text end
    local out, i, n = {}, 1, #text
    while i <= n do
        local b = text:byte(i)
        if b == 124 then                                         -- "|": a code, copied as it is
            local kind = text:sub(i + 1, i + 1)
            local j
            if kind == "c" then j = i + 9
            elseif ESC_END[kind] then j = (text:find(ESC_END[kind], i + 2, true) or n) + 1
            else j = i + 1 end
            out[#out + 1] = text:sub(i, j)
            i = j + 1
        elseif b < 128 then
            out[#out + 1] = string.upper(string.char(b))
            i = i + 1
        else
            local b2 = text:byte(i + 1) or 0
            if b == 195 and b2 >= 160 and b2 <= 190 and b2 ~= 183 then out[#out + 1] = string.char(195, b2 - 32)    -- a-grave .. thorn
            elseif b == 208 and b2 >= 176 and b2 <= 191 then out[#out + 1] = string.char(208, b2 - 32)            -- Cyrillic a .. pe
            elseif b == 209 and b2 >= 128 and b2 <= 143 then out[#out + 1] = string.char(208, b2 + 32)            -- Cyrillic er .. ya
            elseif b == 209 and b2 == 145 then out[#out + 1] = string.char(208, 129)                              -- yo
            elseif CAPS_PAIR[b] and CAPS_PAIR[b][b2] then out[#out + 1] = string.char(b, CAPS_PAIR[b][b2])
            else
                local len = CharLen(b)
                out[#out + 1] = text:sub(i, i + len - 1)
                i = i + len - 2
            end
            i = i + 2
        end
    end
    return table.concat(out)
end
function ns.HeadingCapsOn() return ns.db ~= nil and ns.db.headingCaps == true end
local capsFonts = setmetatable({}, { __mode = "k" })
-- A heading of ours: its SetText keeps the words as written and shows them in capitals while the switch is on.
function ns.HeadingCapsHook(fs)
    if type(fs) ~= "table" or capsFonts[fs] ~= nil or type(fs.SetText) ~= "function" then return false end
    if ns.UnderGameFrame and ns.UnderGameFrame(fs) then capsFonts[fs] = false; return false end
    local set = fs.SetText
    capsFonts[fs] = true
    local ok, now = pcall(fs.GetText, fs)
    if ok and type(now) == "string" and not ns:IsSecret(now) then fs.suiCapsText = now end
    fs.SetText = function(self, text, ...)
        self.suiCapsText = text
        if type(text) == "string" and ns.HeadingCapsOn() then text = ns.UpperHeading(text) end
        return set(self, text, ...)
    end
    if ns.HeadingCapsOn() and type(fs.suiCapsText) == "string" then pcall(fs.SetText, fs, fs.suiCapsText) end
    return true
end
-- The switch changed (or the theme): every heading shows its words again, in capitals or as written.
ns:OnTheme(function()
    local on = ns.HeadingCapsOn()
    if ns.headingCapsWas == on then return end
    ns.headingCapsWas = on
    for fs, hooked in pairs(capsFonts) do
        local text = hooked and rawget(fs, "suiCapsText")
        if type(text) == "string" then pcall(fs.SetText, fs, text) end
    end
end)

------------------------------------------------------------------------------------------------------------
-- Idea 34: a theme of the week (themeOfWeek). The same one for everybody that week, from the built-in
-- themes (not the holiday, class-color or high-contrast ones). At login, once a week, a line says which;
-- /fgui theme week puts it on (and /fgui theme back takes it off again).
------------------------------------------------------------------------------------------------------------
function ns.WeekNumber(now)
    now = tonumber(now) or (time and time()) or 0
    return math.floor((now + 3 * 86400) / 604800)               -- (weeks counted from a Monday)
end
function ns.ThemeOfWeek(now)
    local pool = {}
    for _, key in ipairs(ns.themeOrder or {}) do
        local t = ns.themes[key]
        if t and not t.custom and not t.season and t.accent ~= "CLASS" and not key:find("CONTRAST", 1, true) and key:sub(1, 2) ~= "U:" then
            pool[#pool + 1] = key
        end
    end
    if #pool == 0 then return nil end
    local week = ns.WeekNumber(now)
    return pool[(week * 37) % #pool + 1], week
end
function ns:ThemeWeekNote(now)
    local db = ns.db
    if not (db and db.themeOfWeek) then return nil end
    local key, week = ns.ThemeOfWeek(now)
    if not key or db.themeWeekSeen == week then return nil end
    db.themeWeekSeen = week
    ns:Print("Theme of the week: %s. |cffffff00/fgui theme week|r puts it on.", ns:ThemeName(key, "plain"))
    return key
end

------------------------------------------------------------------------------------------------------------
-- Idea 45: a theme for one character. Settings live in profiles that characters can share; a character
-- can keep a theme of its own all the same (FantasyGlassUIDB.charThemes["Name - Realm"] = { theme, accent }).
-- At login it is put on and the profile's own is kept aside; at logout (and before a /reload) the profile
-- gets its own back, so the other characters on it see theirs. The picker says when the theme is this
-- character's own.
------------------------------------------------------------------------------------------------------------
function ns:CharTheme()
    local root = ns.root
    local list = type(root) == "table" and root.charThemes
    local mine = type(list) == "table" and list[ns:CharKey()]
    if type(mine) == "table" and type(mine[1]) == "string" and ns.themes[mine[1]] then return mine end
    return nil
end
-- At login, before the holiday check (ApplyTheme): this character's own theme on, the profile's aside.
function ns.CharThemeLogin()
    local mine = ns:CharTheme()
    local db = ns.db
    if not (mine and db) or ns.charThemeShared then return nil end
    -- (14.0) the profile's own pair goes aside, never a holiday's or a rule's worn over it, and their notes are
    -- cleared: a holiday or a rule worn now remembers this character's theme under it, never writing it into the
    -- profile's (fixed: a holiday at login kept this character's theme as the profile's one to come back to)
    local key, accent = ns.OwnThemePair(db)
    ns.charThemeShared = { key, accent, db.themeHome, db.themeHomeAccent }
    db.theme = mine[1]
    db.accent = type(mine[2]) == "string" and mine[2] or (ns.themes[mine[1]].accent or db.accent)
    if db.themeHome ~= nil then db.themeHome, db.themeHomeAccent = mine[1], db.accent end
    db.themeBeforeRule, db.themeRuleWorn, db.themeBeforeSeason, db.accentBeforeSeason = nil, nil, nil, nil
    if ns.NoteThemeSource then ns:NoteThemeSource("char") end          -- (14.0) ThemeReason.lua
    return mine[1]
end
-- A theme picked while this character has its own: that becomes its own.
function ns.NoteCharTheme()
    local mine = ns:CharTheme()
    local db = ns.db
    if not (mine and db) or ns.placeSwitching then return end
    mine[1], mine[2] = db.theme, db.accent
end
-- The theme this character would come back to (not a holiday's, not a rule's, not a place's).
-- Resolve the permanent pair without persisting an automatic override. (14.0: ThemeReason.lua asks this too;
-- fixed: logging out while a rule held made the rule's theme this character's)
function ns.OwnThemePair(db)
    db = db or ns.db
    local key, accent = db.theme, db.accent
    local function take(k, a)
        if type(k) == "string" and ns.themes[k] then key, accent = k, a or ns.themes[k].accent or accent end
    end
    local t = key and ns.themes[key]
    if t and t.season then take(db.themeBeforeSeason, db.accentBeforeSeason) end
    local before = db.themeBeforeRule
    if key == db.themeRuleWorn and type(before) == "table" then take(before[1], before[2]) end
    if db.themeByPlace then take(db.themeHome, db.themeHomeAccent or (db.themeHome == key and accent or nil)) end
    return key, accent
end
-- (14.0) The other way round: a permanent pair put back under the holiday's, rule's or place's theme worn now,
-- so that one keeps its place (ns.THEME_SOURCES). Returns false when nothing automatic is worn: wear it.
function ns.SetOwnThemePair(db, key, accent)
    local t = ns.themes[db.theme or ""]
    if t and t.season and type(db.themeBeforeSeason) == "string" then
        db.themeBeforeSeason, db.accentBeforeSeason = key, accent
    elseif db.themeRuleWorn and db.themeRuleWorn == db.theme and type(db.themeBeforeRule) == "table" then
        db.themeBeforeRule = { key, accent }
    elseif db.themeByPlace and type(db.themeHome) == "string" and db.themeHome ~= db.theme then
        db.themeHome, db.themeHomeAccent = key, accent
    else
        return false
    end
    return true
end
-- Logging out (or /reload): the profile's own theme back, this character's kept for next time.
function ns.CharThemeLogout()
    local mine = ns:CharTheme()
    local shared = ns.charThemeShared
    local db = ns.db
    if not (mine and shared and db) then return false end
    local key, accent = ns.OwnThemePair(db)
    mine[1], mine[2] = key or mine[1], accent or mine[2]
    db.theme, db.accent, db.themeHome, db.themeHomeAccent = shared[1], shared[2], shared[3], shared[4]
    db.themeBeforeRule, db.themeRuleWorn, db.themeBeforeSeason, db.accentBeforeSeason = nil, nil, nil, nil
    ns.charThemeShared = nil
    return true
end
-- On or off. On: the theme in use now becomes this character's own. Off: back to the profile's theme.
-- Returns true when it is on now, and what Retheme returned (false: a /reload is needed).
function ns:ToggleCharTheme()
    local root, db = ns.root, ns.db
    if type(root) ~= "table" or not db then return nil end
    if type(root.charThemes) ~= "table" then root.charThemes = {} end
    local me = ns:CharKey()
    if ns:CharTheme() then
        root.charThemes[me] = nil
        local shared = ns.charThemeShared
        ns.charThemeShared = nil
        if shared and type(shared[1]) == "string" and ns.themes[shared[1]] then
            if ns.SetOwnThemePair(db, shared[1], shared[2]) then return false end   -- (14.0: a holiday, rule or place keeps its theme on)
            if shared[1] ~= db.theme or shared[2] ~= db.accent then return false, ns:UseTheme(shared[1], shared[2]) end
        end
        return false
    end
    local key, accent = ns.OwnThemePair(db)
    root.charThemes[me] = { key or db.theme or "SMOKE", accent }
    ns.charThemeShared = { key, accent, db.themeHome, db.themeHomeAccent }
    return true
end
do
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "PLAYER_LOGOUT")
    pcall(ev.RegisterEvent, ev, "PLAYER_LOGIN")
    ev:SetScript("OnEvent", ns:Guard("Theme looks", function(_, event)
        if event == "PLAYER_LOGOUT" then ns.CharThemeLogout(); return end
        if ns.ThemeLooksState then ns.lastThemeLooks = ns.ThemeLooksState() end
        if ns.After then ns:After(8, function() pcall(ns.ThemeWeekNote, ns) end) end    -- (after the login lines)
    end))
end

------------------------------------------------------------------------------------------------------------
-- A switch above was changed in the settings: redraw what it changes.
------------------------------------------------------------------------------------------------------------
-- (Every instant switch calls this, so it redraws only when one of these has changed since it last looked.)
local EXTRA_KEYS = { "glassFrost", "glassWorldTint", "headingCaps", "themeMotion", "themeFonts", "themeNumbers", "themeQuality", "nightMode", "colorblindAccent", "colorblind", "colorVision" }
function ns.ThemeLooksState()
    local db, out = ns.db or {}, {}
    for i, k in ipairs(EXTRA_KEYS) do out[i] = tostring(db[k]) end
    return table.concat(out, ",")
end
function ns:ApplyThemeLooks()
    local now = ns.ThemeLooksState()
    if now == ns.lastThemeLooks then return false end
    ns.lastThemeLooks = now
    if ns.Retheme then pcall(ns.Retheme, ns) end               -- (the palette, the accent, the lettering, the frost and the rims)
    if ns.ApplyThemeMotion then pcall(ns.ApplyThemeMotion) end
    if ns.RefreshBagWindow then pcall(ns.RefreshBagWindow, ns) end      -- (quality colors)
    return true
end
