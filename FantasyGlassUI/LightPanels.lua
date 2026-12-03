local _, ns = ...

------------------------------------------------------------------------------------------
-- (14.0, theme ideas 67 and 68) Light themes: pale panels with dark lettering.
-- A theme whose panel is pale (ns.IsPalePanel, the same measure as the picker's "Light only") has dark
-- text, dim and faint roles, so everything the add-on letters by role reads on its own pale panes.
-- The game's own windows, tooltips and chat letter their words in white and gold whatever the theme, so
-- they never take the pale panel: everything under one of the game's frames (one the add-on painted as
-- the game's, ns:MarkGameFrame, or one whose name is not ours; Skin.lua) is painted from ns.gameLook, a
-- dark palette made from the theme (ns.GamePalette), with pale words. On a dark theme ns.gameLook is nil
-- and nothing at all changes. tests/theme_quality.py checks white and gold on every light theme's game panel.
------------------------------------------------------------------------------------------

local Lum, Contrast = ns.ThemeLuminance, ns.ThemeLooksContrast
local Mix = ns.ThemeMix
local function Scaled(c, f) return { math.min(1, c[1] * f), math.min(1, c[2] * f), math.min(1, c[3] * f) } end
local WHITE = { 1, 1, 1 }

-- A pale panel: lighter than 0.18 (relative luminance), as ns.ThemeShade says "light".
function ns.IsPalePanel(bg)
    return type(bg) == "table" and type(bg[1]) == "number" and type(bg[2]) == "number" and type(bg[3]) == "number" and Lum(bg) > 0.18
end

-- The dark palette the game's windows wear under a light theme `t` (its bg, border and light): ink made
-- from the theme's rim, words in its paper lifted toward white, a rim between the two. Every role the
-- palette and the "@" roles know; the accent stays the theme's. (tests/theme_quality.py does the same sums.)
function ns.GamePalette(t)
    local bd, bg = t.border, t.bg
    local ink = { 0.035 + bd[1] * 0.13, 0.035 + bd[2] * 0.13, 0.035 + bd[3] * 0.13 }
    local words = Mix(bg, WHITE, 0.35)
    local edge = Mix(bd, bg, 0.45)
    local plate = Mix(ink, edge, 0.18)
    local hover = Mix(plate, edge, 0.25)
    local dim, faint = Mix(words, ink, 0.25), Mix(words, ink, 0.42)
    return {
        bg = ink, bg2 = Scaled(ink, 0.80), bg3 = Scaled(ink, 0.67), bg4 = Scaled(ink, 0.53), window = ink,
        inset = Scaled(ink, 0.55), field = Scaled(ink, 1.45), trough = Scaled(ink, 1.30), card = Scaled(ink, 0.80),
        plate = plate, plate2 = Scaled(plate, 0.82), plateHover = hover, select = hover, track = plate,
        border = edge, rule = edge, text = words, dim = dim, sub = dim, faint = faint,
        ["@bg"] = ink, ["@border"] = edge, ["@rim"] = { 0, 0, 0 }, ["@btn"] = words, ["@light"] = t.light or WHITE,
    }
end
-- A role the palette above does not name: a dark color on the light theme is lettering (pale on the game's
-- panel), a pale one is a panel (the ink). The accent and Starcut's own colors stay the theme's.
local KEEP = { ["@accent"] = true, ["@accent2"] = true, ["@scRim"] = true, ["@scRing"] = true, ["@scShade"] = true, ["@scShine"] = true }
local Guess = { __index = function(pal, role)
    if type(role) ~= "string" or KEEP[role] then return nil end
    local c = ns.colors and ns.colors[role]
    if type(c) ~= "table" or type(c[1]) ~= "number" then return nil end
    return Lum(c) > 0.18 and rawget(pal, "bg") or rawget(pal, "text")
end }

-- BuildPalette calls this last: is the theme light, and the game's windows' palette if it is.
function ns.LightPalette()
    local C, th = ns.colors, ns.theme
    local pale = C and th and ns.IsPalePanel(C.bg) or false
    ns.themeLight = pale
    if pale then
        ns.gameLook = setmetatable(ns.GamePalette({ bg = C.bg, border = th.border, light = th.light }), Guess)
    else
        ns.gameLook = nil
    end
end

-- ApplyAccent calls this: on a light theme the accent is deepened until it stands out from the pale panel
-- (3:1, as a heading or a line needs), its hue kept. Nothing on a dark theme.
function ns.LightAccent(a)
    if not (ns.themeLight and type(a) == "table" and ns.colors and ns.colors.bg) then return end
    local bg = ns.colors.bg
    for _ = 1, 24 do
        if Contrast(a, bg) >= 3 then return end
        a[1], a[2], a[3] = a[1] * 0.92, a[2] * 0.92, a[3] * 0.92
    end
end

-- The shadow under a font string: on a light theme, the add-on's own dark words get a soft pale shadow,
-- like a print on paper. Pale words (over an icon, or under one of the game's windows) keep the family's
-- dark one. Skin.lua asks when a font is set, when a role colors its words and when the theme changes.
local function DarkWords(fs)
    if type(fs) ~= "table" or not fs.GetTextColor then return false end
    local ok, r, g, b = pcall(fs.GetTextColor, fs)
    if not ok or type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" or ns:IsSecret(r) or ns:IsSecret(g) or ns:IsSecret(b) then return false end
    return r * 0.30 + g * 0.59 + b * 0.11 < 0.45
end
function ns.ShadowFor(fs)
    local r, g, b, a, x, y = 0, 0, 0, 0.9, 1, -1
    if ns.TextShadow then r, g, b, a, x, y = ns.TextShadow() end
    if ns.themeLight and fs and not ns:GameShadeOf(fs) and DarkWords(fs) then
        local bg = (ns.colors and ns.colors.bg) or WHITE
        return math.min(1, bg[1] * 1.08), math.min(1, bg[2] * 1.08), math.min(1, bg[3] * 1.08), 0.5, x or 1, y or -1
    end
    return r, g, b, a, x, y
end

-- Plain words the add-on letters itself without a role (names and numbers over its own bars): white on
-- a dark theme, the theme's text on a light one (white still under one of the game's windows, or on words
-- with fs.suiOverWorld: drawn over the game world, with no panel under them).
-- `gold`: the yellow of a level number, deepened on a light theme.
function ns.PlainTextRGB(gold, fs)
    local away = type(fs) == "table" and (rawget(fs, "suiOverWorld") or ns:GameShadeOf(fs))      -- (over the world, or a game window)
    if ns.themeLight and ns.colors and ns.colors.text and not away then
        if gold then return 0.55, 0.38, 0 end
        local c = ns.colors.text
        return c[1], c[2], c[3]
    end
    if gold then return 1, 0.82, 0 end
    return 1, 1, 1
end
-- The same as a color code for words in a line of text: "|cffffffff" (white) on a dark theme, the theme's
-- text on a light one; `gold`: "|cffffd100", deepened on a light theme.
function ns.WordsHex(gold)
    local r, g, b = ns.PlainTextRGB(gold)
    return format("|cff%02x%02x%02x", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
end

-- A color of its own (a class or an item quality) for words on the add-on's panel: on a light theme it is
-- deepened, hue kept, until it reads on the pale panel (4.5:1); as it is on a dark theme or under a game window.
function ns.ReadableRGB(r, g, b, fs)
    if not (ns.themeLight and type(r) == "number" and type(g) == "number" and type(b) == "number" and ns.colors and ns.colors.bg) then return r, g, b end
    if fs and ns:GameShadeOf(fs) then return r, g, b end
    local c, bg = { r, g, b }, ns.colors.bg
    for _ = 1, 30 do
        if Contrast(c, bg) >= 4.5 then break end
        c[1], c[2], c[3] = c[1] * 0.9, c[2] * 0.9, c[3] * 0.9
    end
    return c[1], c[2], c[3]
end

-- (14.5, idea 22) Words on a colored fill (the cast bar in your accent, an interrupted cast in the warning red): the
-- plain words when they read on it (4.5:1), else dark words; on a mid-tone fill where neither does, black or white,
-- whichever reads better (one of the two always reaches 4.58:1). Returns r, g, b and whether the words are dark; nil
-- for a fill the game hides.
local DARK_WORDS = { 0.08, 0.07, 0.06 }
function ns.TextOnFill(r, g, b, fs)
    if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then return nil end
    if ns:IsSecret(r) or ns:IsSecret(g) or ns:IsSecret(b) then return nil end
    local fill = { r, g, b }
    local pr, pg, pb = ns.PlainTextRGB(false, fs)
    if Contrast({ pr, pg, pb }, fill) >= 4.5 then return pr, pg, pb, Lum({ pr, pg, pb }) < Lum(fill) end
    if Contrast(DARK_WORDS, fill) >= 4.5 then return DARK_WORDS[1], DARK_WORDS[2], DARK_WORDS[3], true end
    if Contrast({ 1, 1, 1 }, fill) >= Contrast({ 0, 0, 0 }, fill) then return 1, 1, 1, false end
    return 0, 0, 0, true
end

-- A font string lettered with ns.PlainTextRGB, kept in step when the theme changes (only while it still
-- shows the plain color: a class color or a warning set since is left alone).
local plain = setmetatable({}, { __mode = "k" })
function ns.PlainText(fs, gold)
    if type(fs) ~= "table" or not fs.SetTextColor then return end
    local r, g, b = ns.PlainTextRGB(gold, fs)
    pcall(fs.SetTextColor, fs, r, g, b)
    local w = plain[fs]
    if w then w[1], w[2], w[3], w[4] = r, g, b, gold and true or false else plain[fs] = { r, g, b, gold and true or false } end
    if ns.FollowShadow then ns.FollowShadow(fs) end
end
-- (14.0) The firm shadow under plain words on a bar (the power text, the XP and reputation text): black on a dark
-- theme, readable on any bar color; on a light theme the one ns.ShadowFor gives (pale under dark words). Kept in
-- step when the theme changes, as the words' color is, so a switch to or from a light theme needs no /reload.
local firm = setmetatable({}, { __mode = "k" })
function ns.PlainShadow(fs)
    if type(fs) ~= "table" or not (fs.SetShadowOffset and fs.SetShadowColor) then return end
    firm[fs] = true
    local r, g, b, a, x, y = 0, 0, 0, 1, 1, -1
    if ns.themeLight then r, g, b, a, x, y = ns.ShadowFor(fs) end
    pcall(fs.SetShadowOffset, fs, x or 1, y or -1)
    pcall(fs.SetShadowColor, fs, r, g, b, a)
end
ns:OnTheme(function()
    local function Near(x, y) return type(x) == "number" and not ns:IsSecret(x) and math.abs(x - y) < 0.01 end
    for fs, was in pairs(plain) do
        local ok, r, g, b = pcall(fs.GetTextColor, fs)
        if ok and Near(r, was[1]) and Near(g, was[2]) and Near(b, was[3]) then
            local nr, ng, nb = ns.PlainTextRGB(was[4], fs)
            pcall(fs.SetTextColor, fs, nr, ng, nb)
            was[1], was[2], was[3] = nr, ng, nb
            if ns.FollowShadow then ns.FollowShadow(fs) end
        end
    end
    for fs in pairs(firm) do ns.PlainShadow(fs) end          -- (14.0: after the words' color, which the shadow follows)
end)
