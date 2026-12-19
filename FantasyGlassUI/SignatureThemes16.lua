local _, ns = ...
------------------------------------------------------------------------------------------
-- (16.0) The Signature collection, part two (batch B):
--   3   five more designs a family, each a recolour of artwork that is already there: the folder it borrows
--       (folder = an existing design's art), its own colours, accent, finish and lettering. No new pictures.
--   5   a day version of every Signature design (light panels, dark words), worn by the game's clock when
--       "Day and night pairs" is on (Signature16.lua swaps the palette; the design you chose stays chosen).
--   15  a high-contrast version of every Signature design: the same shapes, black panels, white words.
--   2   designs you mix yourself: rims from one design, bars from another, corners from a third and the
--       colours of any theme, kept in the profile (db.sigMixes16) and listed with your own themes.
-- The rows below keep SignatureThemes.lua's form, so tests/theme_quality.py measures them the same way.
------------------------------------------------------------------------------------------
local C = ns.SignatureColor
if type(C) ~= "table" or type(ns.SIGNATURE_THEMES) ~= "table" then return end
local rgb, scaled, mix, luminance, readable = C.rgb, C.scaled, C.mix, C.luminance, C.readable

local specs = {
    -- id, name, family, accent, backdrop hex, rim hex, plate hex, artwork, material, corner, font, folder
    {"AMETHYST", "Amethyst", "GLASS", "VIOLET", "1E1530", "9A7BC9", "3A2B55", "FROST", nil, nil, "ELEGANT", "sapphire"},
    {"JADE", "Jade", "GLASS", "MINT", "0F2621", "6FB59B", "23463C", "FROST", nil, nil, "CLEAN", "glacier"},
    {"SMOKED_TOPAZ", "Smoked Topaz", "GLASS", "AMBER", "241C14", "B89262", "46372A", "COMPETITIVE", nil, nil, "GLASS", "platinum"},
    {"RUBY", "Ruby", "GLASS", "CRIMSON", "2A1216", "C26372", "52262E", "ROYAL", nil, nil, "ELEGANT", "rose_quartz"},
    {"MOONSTONE", "Moonstone", "GLASS", "ICE", "161B24", "9FB4CC", "2E3747", "MINIMAL", nil, nil, "GLASS", "obsidian"},
    {"ARCANE_LIBRARY", "Arcane Library", "FANTASY", "ARCANE", "1D1830", "9C86C9", "3B3058", "ROYAL", "wood", "rune", "CHRONICLE", "royal_sovereign"},
    {"FROSTFORGE", "Frostforge", "FANTASY", "ICE", "18222A", "8FA8B8", "32414C", "COMPETITIVE", "metal", "rivet", "QUANTICO", "ironforge"},
    {"SUNFORGED", "Sunforged", "FANTASY", "GOLD", "2B2213", "D0A858", "524122", "ROYAL", "metal", "rune", "IMPERIAL", "dragonfire"},
    {"BLOODTHORN", "Bloodthorn", "FANTASY", "SCARLET", "2A1414", "A85A4E", "4E2622", "OBSIDIAN", "bark", "leaf", "WARBAND", "emerald_grove"},
    {"DROWNED_RELIC", "Drowned Relic", "FANTASY", "TURQUOISE", "122624", "7FA89A", "274440", "ROYAL", "stone", "crystal", "ROMAN", "ancient_relic"},
    {"COMET", "Comet", "CELESTIAL", "CORAL", "1E1622", "C88B86", "3E2C3A", "CELESTIAL", nil, nil, "SCHOLAR", "eclipse"},
    {"MOONRISE", "Moonrise", "CELESTIAL", "PLATINUM", "14182A", "AEB4CC", "2C3350", "FROST", nil, nil, "SCHOLAR", "astral"},
    {"ZODIAC", "Zodiac", "CELESTIAL", "MAGENTA", "22122A", "B781B8", "43284C", "CELESTIAL", nil, nil, "ELEGANT", "nebula"},
    {"TWILIGHT_TIDE", "Twilight Tide", "CELESTIAL", "AZURE", "0E1A2C", "6F9BC8", "213656", "FROST", nil, nil, "CHRONICLE", "aurora"},
    {"FOREST_STARS", "Forest Stars", "CELESTIAL", "VERDANT", "102218", "86B08A", "22402E", "ROYAL", nil, nil, "SCHOLAR", "starlight"},
}
-- Signature-only finishing palettes: secondary accent, highlight, short visual description.
local finish = {
    AMETHYST={"ORCHID", "EADCFF", "Violet glass with cut-gem facets."},
    JADE={"TEAL", "D6F5E9", "Green jade glass with soft milky light."},
    SMOKED_TOPAZ={"PEACH", "FFE9CC", "Smoky amber glass with warm polished edges."},
    RUBY={"ROSE", "FFD9DF", "Deep red glass with jewel-bright edges."},
    MOONSTONE={"LAVENDER", "E4ECF7", "Pale grey-blue glass with a moonlit sheen."},
    ARCANE_LIBRARY={"GOLD", "F2E6FF", "Violet-bound tomes, oak shelves and rune-carved brass."},
    FROSTFORGE={"PLATINUM", "E3F0F7", "Frost-rimed steel with cold rivets."},
    SUNFORGED={"AMBER", "FFEFC8", "Burnished gold plate with sun-etched runes."},
    BLOODTHORN={"EMBER", "FFDCD2", "Dark red bark with thorned leaf carvings."},
    DROWNED_RELIC={"BONE", "DDF3EC", "Sea-worn stone with green inlay."},
    COMET={"PEACH", "FFE3DC", "A dusky sky crossed by a bright-tailed comet."},
    MOONRISE={"ICE", "ECEFFA", "A silver moon rising over a calm night."},
    ZODIAC={"LAVENDER", "FBE0FA", "A magenta night ringed with the signs of the sky."},
    TWILIGHT_TIDE={"TEAL", "D8ECFF", "Blue dusk over the sea with rippling light."},
    FOREST_STARS={"MINT", "E0F6E2", "A green night sky over quiet forests."},
}
-- A few words for the picker, as the first fifteen have theirs (ThemeStories.lua reads ns.SIGNATURE_WORDS16).
ns.SIGNATURE_WORDS16 = {
    SIG_AMETHYST = "violet glass, gem facets", SIG_JADE = "green jade, milky light", SIG_SMOKED_TOPAZ = "smoky amber glass",
    SIG_RUBY = "deep red glass, bright edges", SIG_MOONSTONE = "grey-blue glass, moonlit sheen",
    SIG_ARCANE_LIBRARY = "violet tomes and brass runes", SIG_FROSTFORGE = "frosted steel and rivets",
    SIG_SUNFORGED = "burnished gold, sun runes", SIG_BLOODTHORN = "dark red bark, thorns", SIG_DROWNED_RELIC = "sea-worn stone, green inlay",
    SIG_COMET = "dusky sky, bright comet", SIG_MOONRISE = "silver moon, calm night", SIG_ZODIAC = "magenta night, star signs",
    SIG_TWILIGHT_TIDE = "blue dusk over the sea", SIG_FOREST_STARS = "green night over forests",
}

ns.SIGNATURE_ORDER16 = {}
local at = #ns.SIGNATURE_ORDER
for _, s in ipairs(specs) do
    local key = "SIG_" .. s[1]
    local bg, border, plate = rgb(s[5]), rgb(s[6]), rgb(s[7])
    local f = finish[s[1]]
    local highlight = rgb(f[2])
    ns.SIGNATURE_THEMES[key] = { key=key, name=s[2], family=s[3], art=s[8], material=s[9], corner=s[10], accent=s[4],
        secondary=f[1], description=f[3], folder=s[12], added16=true }
    ns.SIGNATURE_ORDER16[#ns.SIGNATURE_ORDER16 + 1] = key
    ns.themes[key] = {
        name = "Signature: " .. s[2],
        style=s[3], accent=s[4], font=s[11], signature=true,
        bg=bg, border=border, rim=scaled(bg,.42),
        grain={border[1],border[2],border[3],s[3]=="FANTASY" and .12 or 0},
        light=highlight, plate=plate,
        text=readable(mix({.98,.98,.98},highlight,.36),plate,bg),
        dim=readable(mix({.80,.81,.83},highlight,.18),plate,bg),
        faint=readable(mix({.68,.70,.72},highlight,.12),plate,bg),
        btn=readable(mix({.96,.96,.97},highlight,.25),plate,bg),
    }
    -- after the first fifteen, before every older theme
    at = at + 1
    table.insert(ns.themeOrder, at, key)
end

------------------------------------------------------------------------------------------
-- 5 and 15: the day and high-contrast versions. Worked out from each design's own colours, so each keeps its
-- hue; never listed in the picker (the design you chose stays chosen), only worn in its place.
------------------------------------------------------------------------------------------
local function contrast(a, b)
    local x, y = luminance(a), luminance(b)
    if x < y then x, y = y, x end
    return (x + .05) / (y + .05)
end
ns.SignatureContrast16 = contrast
-- Toward black until it reads `ratio`:1 on every ground listed (dark words on light panels).
local function darkUntil(c, grounds, ratio)
    for i = 0, 20 do
        local v = mix(c, {0,0,0}, i * .05)
        local ok = true
        for _, g in ipairs(grounds) do if contrast(v, g) < ratio then ok = false; break end end
        if ok then return v end
    end
    return {0,0,0}
end
local function lightUntil(c, grounds, ratio)
    for i = 0, 20 do
        local v = mix(c, {1,1,1}, i * .05)
        local ok = true
        for _, g in ipairs(grounds) do if contrast(v, g) < ratio then ok = false; break end end
        if ok then return v end
    end
    return {1,1,1}
end
-- The day version: the design's highlight as a pale panel, its rim deepened, words dark in its own hue.
function ns.SignatureDayColors(t)
    local hl, border, bg0 = t.light, t.border, t.bg
    local bg = mix(hl, border, .16)
    if luminance(bg) < .45 then bg = mix(bg, {1,1,1}, .4) end
    local plate = mix(bg, border, .14)
    local band = mix(bg, bg0, .10)                       -- (as dark as the header band can come: ThemeAccentRoles.lua)
    local grounds = { bg, plate, band }
    local text = darkUntil(mix(bg0, {0,0,0}, .25), grounds, 7.5)
    local rim = darkUntil(border, { bg }, 3)
    return {
        bg = bg, plate = plate, border = rim, rim = scaled(rim, .55), light = {1,1,1},
        grain = { rim[1], rim[2], rim[3], t.style == "FANTASY" and .07 or 0 },
        text = text, btn = text,
        dim = darkUntil(mix(text, rim, .45), grounds, 4.8),
        faint = darkUntil(mix(text, bg, .45), grounds, 3.2),
    }
end
-- The high-contrast version: near-black panels in the design's hue, a bright rim, white words.
function ns.SignatureContrastColors(t)
    local bg = scaled(t.bg, .38)
    local plate = mix(bg, t.border, .10)
    local rim = lightUntil(mix(t.border, t.light, .3), { bg, plate }, 5)
    return {
        bg = bg, plate = plate, border = rim, rim = {0,0,0}, light = {1,1,1}, grain = {0,0,0,0},
        text = {1,1,1}, btn = {1,1,1}, dim = lightUntil({.90,.90,.92}, { bg, plate }, 12), faint = lightUntil({.80,.81,.84}, { bg, plate }, 8),
    }
end
ns.SIGNATURE_VARIANTS16 = {}                             -- [design key] = { DAY = key, HC = key }
local function Variant(base, kind, make)
    local t, meta = ns.themes[base], ns.SIGNATURE_THEMES[base]
    local c = make(t)
    local key = base .. "_" .. kind .. "16"
    local v = { name = t.name .. (kind == "DAY" and " (day)" or " (high contrast)"), style = t.style, accent = t.accent, font = t.font,
                signature = true, variant16 = kind, variantOf16 = base }
    for k, val in pairs(c) do v[k] = val end
    ns.themes[key] = v
    local m = {}
    for k, val in pairs(meta) do m[k] = val end
    m.key, m.folder, m.variant16, m.variantOf16 = key, ns.SignatureFolder(meta), kind, base
    ns.SIGNATURE_THEMES[key] = m
    ns.SIGNATURE_VARIANTS16[base] = ns.SIGNATURE_VARIANTS16[base] or {}
    ns.SIGNATURE_VARIANTS16[base][kind] = key
    return key
end
function ns.SignatureDesignList16()
    local out = {}
    for _, k in ipairs(ns.SIGNATURE_ORDER) do out[#out + 1] = k end
    for _, k in ipairs(ns.SIGNATURE_ORDER16) do out[#out + 1] = k end
    return out
end
for _, key in ipairs(ns.SignatureDesignList16()) do
    Variant(key, "DAY", ns.SignatureDayColors)
    Variant(key, "HC", ns.SignatureContrastColors)
end
-- The design a variant (or a design) belongs to.
function ns.SignatureBase16(key)
    local m = ns.SignatureTheme and ns.SignatureTheme(key)
    return m and (m.variantOf16 or m.key) or nil
end

------------------------------------------------------------------------------------------
-- 2: the design mixer. db.sigMixes16[name] = { rims = design, bars = design, corners = design, colors = theme }.
-- Each is registered as "M16:<name>": a Signature design whose artwork comes part by part from the designs
-- chosen (SignatureThemes.lua ArtSource) and whose colours are copied from the theme chosen.
------------------------------------------------------------------------------------------
ns.MIX_PARTS16 = { "rims", "bars", "corners" }
local function Copy(c) if type(c) ~= "table" then return c end local o = {}; for i, v in pairs(c) do o[i] = v end; return o end
local function Design(k) local m = ns.SIGNATURE_THEMES[k or ""]; return m and not m.parts and not m.variant16 and m or nil end
-- A mix as it can be kept: every part a real design, the colours a theme that is not one of your own; or nil.
function ns.CleanMix16(mix16)
    if type(mix16) ~= "table" then return nil end
    local out = {}
    for _, p in ipairs(ns.MIX_PARTS16) do
        if not Design(mix16[p]) then return nil end
        out[p] = mix16[p]
    end
    local ct = ns.themes[mix16.colors or ""]
    if not ct or ct.custom or ct.mix16 or ct.variant16 or not ct.bg or (ct.accent == "CUSTOM") or (ct.accent == "CLASS") then return nil end
    out.colors = mix16.colors
    return out
end
function ns.CleanMixName16(name)
    if type(name) ~= "string" or (ns.IsSecret and ns:IsSecret(name)) then return nil end
    name = name:gsub("[%c|:]", ""):gsub("^%s+", ""):gsub("%s+$", "")
    if name == "" or #name > 32 then return nil end
    return name
end
function ns.MixTheme16(name, m)
    local ct, rims, corners = ns.themes[m.colors], Design(m.rims), Design(m.corners)
    local t = { name = name, style = ct.style or "FANTASY", accent = ct.accent, font = ct.font or (ns.themes[m.rims] or {}).font,
                signature = true, mix16 = true, mixName16 = name }
    for _, k in ipairs({ "bg", "border", "rim", "grain", "light", "plate", "text", "dim", "faint", "btn" }) do t[k] = Copy(ct[k]) end
    local meta = { key = "M16:" .. name, name = name, family = t.style, art = rims.art, material = corners.material,
                   corner = corners.corner, accent = ct.accent, secondary = (ns.SIGNATURE_THEMES[m.colors] or {}).secondary,
                   description = "Your own mix of Signature designs.",
                   parts = { rims = m.rims, bars = m.bars, corners = m.corners } }
    return t, meta
end
function ns:RegisterSignatureMixes16()
    local mine = ns.db and ns.db.sigMixes16
    if type(mine) ~= "table" then mine = {} end
    for i = #ns.themeOrder, 1, -1 do                       -- (a mix deleted, or another profile's: gone from the list)
        local key = ns.themeOrder[i]
        local t = ns.themes[key]
        if t and t.mix16 and not ns.CleanMix16(mine[t.mixName16]) then
            ns.themes[key], ns.SIGNATURE_THEMES[key] = nil, nil
            table.remove(ns.themeOrder, i)
        end
    end
    local names = {}
    for name in pairs(mine) do if ns.CleanMixName16(name) == name then names[#names + 1] = name end end
    table.sort(names)
    for _, name in ipairs(names) do
        local m = ns.CleanMix16(mine[name])
        if m then
            local key = "M16:" .. name
            local t, meta = ns.MixTheme16(name, m)
            if not ns.themes[key] then ns.themeOrder[#ns.themeOrder + 1] = key end
            ns.themes[key], ns.SIGNATURE_THEMES[key] = t, meta
        end
    end
end
function ns:SaveSignatureMix16(name, m)
    name, m = ns.CleanMixName16(name), ns.CleanMix16(m)
    if not (name and m and ns.db) then return nil end
    if type(ns.db.sigMixes16) ~= "table" then ns.db.sigMixes16 = {} end
    ns.db.sigMixes16[name] = m
    ns:RegisterSignatureMixes16()
    return "M16:" .. name
end
function ns:DeleteSignatureMix16(name)
    if not (ns.db and type(ns.db.sigMixes16) == "table" and type(name) == "string") then return false end
    local had = ns.db.sigMixes16[name] ~= nil
    ns.db.sigMixes16[name] = nil
    if had and ns.db.theme == "M16:" .. name then ns.db.theme = (ns.ThemeBefore and ns:ThemeBefore()) or "SIG_OBSIDIAN" end
    ns:RegisterSignatureMixes16()
    return had
end
do
    local register = ns.RegisterCustomThemes
    if type(register) == "function" then
        function ns:RegisterCustomThemes(...)
            local r = register(self, ...)
            pcall(ns.RegisterSignatureMixes16, ns)
            return r
        end
    end
end
