-- (14.0) The theme maker's workings (Look and themes › Your own theme): how readable a theme of your own
-- is and the smallest change that makes it readable, lighter and darker, a palette from one color,
-- a copy of a built-in theme to change, a lock, "as it was when opened", and which themes are new.
-- Everything here works on a definition (panel, rim, accent, style and a few words) and draws nothing:
-- the Look page (FantasyGlassUI_Options/LookPage.lua) is the only caller, and the tests.
local _, ns = ...

-- Themes that came with this version: the picker marks them "new". (Replaced with each version's own.)
ns.NEW_THEMES_VERSION = "14.0"
ns.NEW_THEMES = {}
for key in ("AHNQIRAJ BLACKROCK C_ASHENVALE C_FELWOOD C_HYJAL C_LUNAR C_MIDSUMMER C_NAXX C_SHENDRALAS DRAGONSCALE ELWYNN IRONFORGE "
    .. "MOLTENCORE MOONWELL ONYXIA RIVERGLADES STRANGLETHORN S_BREWFEST S_DARKMOON S_HALLOW S_LOVE S_WINTERVEIL TANARIS UNGORO "
    .. "WINTERSPRING ZEPHRAS ZULGURUB "
    .. "ALLIANCE AZSHARA BLACKFATHOM BOLD CALM COSY C_BLASTED C_CAMPFIRE C_DARKSHORE C_DUSKWOOD C_MOONGLADE C_NIGHTELF "
    .. "C_SHADOWFANG C_SKYBORNE C_UNDEAD DEADMINES DUNMOROGH DUSTWALLOW DWARF E_AIR E_EARTH E_FIRE E_WATER "
    .. "FERALAS GNOME GNOMEREGAN HINTERLANDS HOLYLIGHT HORDE HUMAN LIBRARY MARAUDON NATURE ORC SCARLETMON "
    .. "SCHOLOMANCE STRATHOLME TAUREN TROLL ULDAMAN WAILING WESTFALL "
    .. "PORCELAIN LINEN MORNINGMIST PARCHMENT BIRCHWOOD MARBLEHALL C_DAYBREAK C_DAYMOON FROSTLIGHT MIDNIGHTLIGHT WARMLIGHT "
    .. "Y_WINTER Y_SPRING Y_SUMMER Y_AUTUMN"):gmatch("%S+") do ns.NEW_THEMES[key] = true end
function ns:IsNewTheme(key)
    return type(key) == "string" and ns.NEW_THEMES[key] == true and ns.themes[key] ~= nil
end

-- How readable: the same sums as tests/theme_quality.py (and the web's contrast rule).
ns.ThemeContrast = ns.ThemeLooksContrast
ns.THEME_NEEDS = { text = 7, dim = 4.5, border = 2.5 }      -- words, quieter words, the rim: each against the panel

-- What is hard to see in a definition: a list of { kind = "text" | "dim" | "border", ratio =, need = },
-- empty when all is well. The lettering follows the panel (dark on pale, pale on dark) unless you chose it (def.text).
function ns:ThemeDefProblems(def)
    def = ns:CleanThemeDef(def)
    local t = ns.ThemeFromDef("?", def)
    local out = {}
    for _, kind in ipairs({ "text", "dim", "border" }) do
        local ratio = ns.ThemeContrast(t[kind], t.bg)
        if ratio < ns.THEME_NEEDS[kind] then out[#out + 1] = { kind = kind, ratio = ratio, need = ns.THEME_NEEDS[kind] } end
    end
    return out
end
local function Has(problems, kind)
    for _, p in ipairs(problems) do if p.kind == kind or (kind == "words" and p.kind ~= "border") then return true end end
    return false
end
local function Mix(c, to, k) return { c[1] + (to - c[1]) * k, c[2] + (to - c[2]) * k, c[3] + (to - c[3]) * k } end

-- "Fix it": the smallest step that makes a definition readable. The panel goes towards black or towards
-- white, whichever is nearer, until the words can be read on it; then the rim the same way until it
-- shows. Returns a new definition and how many of the two colors changed (0: it was fine already).
-- which: nil for both, "panel" or "rim" for one.
function ns:ThemeDefFix(def, which)
    local d = ns:CleanThemeDef(def)
    local changed = 0
    local function Search(part, kind)
        local from = d[part]
        for k = 1, 100 do
            for _, to in ipairs({ 0, 1 }) do
                d[part] = Mix(from, to, k / 100)
                if not Has(ns:ThemeDefProblems(d), kind) then return true end
            end
        end
        d[part] = from
        return false
    end
    -- (14.0) lettering you chose moves first, so the panel you chose stays; then the panel, as before
    if which ~= "rim" and d.text and Has(ns:ThemeDefProblems(d), "words") and Search("text", "words") then changed = changed + 1 end
    if which ~= "rim" and Has(ns:ThemeDefProblems(d), "words") and Search("panel", "words") then changed = changed + 1 end
    if which ~= "panel" and Has(ns:ThemeDefProblems(d), "border") and Search("rim", "border") then changed = changed + 1 end
    return ns:CleanThemeDef(d), changed
end

-- "Make lighter" (way > 0) and "Make darker" (way < 0): the panel and the rim a step that way. A theme
-- that was readable stays so: the panel steps on past the grays no lettering shows on (so a dark theme,
-- made lighter often enough, comes out as a light one), and the rim follows if it stopped showing.
function ns:ThemeDefShade(def, way)
    local d = ns:CleanThemeDef(def)
    local to = (way and way > 0) and 1 or 0
    local fine = #ns:ThemeDefProblems(d) == 0
    d.panel, d.rim = Mix(d.panel, to, 0.10), Mix(d.rim, to, 0.06)
    if fine then
        for _ = 1, 40 do
            if not Has(ns:ThemeDefProblems(d), "words") then break end
            d.panel = Mix(d.panel, to, 0.10)
        end
        d = ns:ThemeDefFix(d)                                -- (the far end: nothing lighter than white is left to step to)
    end
    return ns:CleanThemeDef(d)
end

-- "Match these to my accent": a panel and a rim made from one color, the way the class themes make
-- theirs (a deep tint for the panel, a muted one for the rim); pale = true makes a light theme of it.
function ns:ThemeDefFromAccent(accent, style, pale)
    local a = ns:CleanThemeDef({ accent = accent }).accent
    local d = { accent = a, style = style }
    if pale then
        d.panel = { a[1] * 0.10 + 0.86, a[2] * 0.10 + 0.86, a[3] * 0.10 + 0.86 }
        d.rim = { a[1] * 0.40 + 0.06, a[2] * 0.40 + 0.06, a[3] * 0.40 + 0.06 }
    else
        d.panel = { a[1] * 0.07 + 0.02, a[2] * 0.07 + 0.02, a[3] * 0.07 + 0.02 }
        d.rim = { a[1] * 0.55 + 0.05, a[2] * 0.55 + 0.05, a[3] * 0.55 + 0.05 }
    end
    return (ns:ThemeDefFix(d))
end
function ns.ThemeDefPale(def)
    local p = def and def.panel
    return type(p) == "table" and (p[1] * 0.30 + p[2] * 0.59 + p[3] * 0.11) > 0.55 or false
end
-- Your class color, as the accent to build from (the game tells add-ons this; an item's or a mount's
-- colors it does not).
function ns:ClassAccent()
    local _, class = UnitClass("player")
    local r, g, b = ns:ClassRGB(class)
    if type(r) ~= "number" or ns:IsSecret(r) then return nil end
    return { r, g, b }
end

-- Tags: typed as "dark, warm, raid"; kept as a short list (five at most, see CleanThemeDef).
function ns.ThemeTagsFromText(text)
    local list = {}
    for w in tostring(text or ""):gmatch("[^,;]+") do list[#list + 1] = w end
    return ns:CleanThemeDef({ tags = list }).tags
end
function ns.ThemeTagsText(def)
    return (type(def) == "table" and type(def.tags) == "table") and table.concat(def.tags, ", ") or ""
end

-- One of your own themes by its name, and whether it is locked against changes.
local function Mine(name)
    local mine = ns.db and ns.db.customThemes
    local def = type(mine) == "table" and type(name) == "string" and mine[name] or nil
    return type(def) == "table" and def or nil
end
function ns:ThemeLocked(name)
    local def = Mine(name)
    return (def and def.locked == true) or false
end
function ns:SetThemeLocked(name, on)
    local def = Mine(name)
    if not def or name == "*" then return false end
    def.locked = on and true or nil
    ns:RegisterCustomThemes()
    return true
end

-- As it was when opened: the first time a theme of yours is about to change in a session, it is put by.
ns.themeOpened = {}
function ns:ThemeOpened(name)
    local def = Mine(name)
    if def and not ns.themeOpened[name] then ns.themeOpened[name] = ns:CleanThemeDef(def) end
    return ns.themeOpened[name]
end
local function Same(a, b)
    for _, part in ipairs({ "panel", "rim", "accent" }) do
        for i = 1, 3 do if math.abs(a[part][i] - b[part][i]) > 0.0005 then return false end end
    end
    if (a.text == nil) ~= (b.text == nil) then return false end          -- (14.0: the lettering, when chosen)
    if a.text then for i = 1, 3 do if math.abs(a.text[i] - b.text[i]) > 0.0005 then return false end end end
    return a.style == b.style and a.desc == b.desc and a.author == b.author and ns.ThemeTagsText(a) == ns.ThemeTagsText(b)
end
-- Has it changed since it was opened?
function ns:ThemeChanged(name)
    local def, was = Mine(name), ns.themeOpened[name]
    return (def and was and not Same(ns:CleanThemeDef(def), was)) or false
end
-- Every change the theme maker makes goes through here: nothing happens to a locked theme (false),
-- otherwise the theme is put by, fn(def) changes it, and it is cleaned and registered again (true).
function ns:ThemeChange(name, fn)
    local def = Mine(name)
    if not def or def.locked then return false end
    ns:ThemeOpened(name)
    local got = fn(def)
    if type(got) == "table" then                             -- (a whole new definition: its colors and family are taken, the words stay)
        def.panel, def.rim, def.accent, def.style = got.panel, got.rim, got.accent, got.style or def.style
        def.text = got.text                                  -- (14.0: a palette made anew brings its own lettering)
    end
    ns.db.customThemes[name] = ns:CleanThemeDef(def)
    ns:RegisterCustomThemes()
    return true
end
-- "Reset": back to how it was when opened. False when it is locked, was never changed, or is the same.
function ns:ThemeReset(name)
    local was = ns.themeOpened[name]
    if not was or not ns:ThemeChanged(name) or ns:ThemeLocked(name) then return false end
    local rev = Mine(name).rev
    ns.db.customThemes[name] = ns:CleanThemeDef(was)
    ns.db.customThemes[name].rev = rev                       -- (a version number never goes back)
    ns:RegisterCustomThemes()
    return true
end

-- A name nobody of yours has yet: "Smoke", then "Smoke 2", "Smoke 3" (as an import does it).
-- (14.0) Nor a built-in theme's own name: a copy of Smoke is "Smoke 2", so /fgui theme smoke still means Smoke.
local function BuiltInNamed(name)
    local low = name:lower()
    for _, key in ipairs(ns.themeOrder) do
        local t = ns.themes[key]
        if t and not t.custom and (ns:ThemeName(key, "short"):lower() == low or key:lower() == low) then return true end
    end
    return false
end
function ns:FreeThemeName(name)
    name = type(name) == "string" and ns.CleanThemeWords(name, 24) or nil
    if not name or name == "*" then name = "Theme" end
    local base, n = name, 1
    while ns.db.customThemes[name] or BuiltInNamed(name) do
        n = n + 1
        name = (ns.CleanThemeWords(base, 21) or "Theme") .. " " .. n
    end
    return name
end
-- "Duplicate": any theme (built-in, or one of yours) as a new theme of your own, ready to change.
-- Returns its key and its name, or nil. A built-in theme's copy has its three main colors; the rest
-- is worked out from them as for every theme of your own, so it can differ a little.
function ns:DuplicateTheme(key)
    local t = key and ns.themes[key]
    local c = t and ns:ThemeColors(key)
    if not (c and ns.db) then return nil end
    local def = { panel = c.bg, rim = c.border, accent = c.accent, style = c.style }
    if key == (ns.db.theme or "SMOKE") then                  -- the theme in use: with the accent you gave it
        local r, g, b = ns:AccentColor(ns.db.accent or "AZURE")
        if type(r) == "number" then def.accent = { r, g, b } end
    end
    if t.custom then
        def.desc, def.author, def.tags, def.text = t.custom.desc, t.custom.author, t.custom.tags, t.custom.text
    else
        def.desc = ns:ThemeName(key):match("%((.-)%)%s*$") or ns:ThemeName(key):match("（(.-)）%s*$")
            or (ns.ThemeAbout and (ns.ThemeAbout(key)))      -- (14.0: the words of a theme whose name has none)
        def.author = "Fantasy Glass UI"
        def.tags = { (c.style or "glass"):lower() }
    end
    local name = ns:FreeThemeName(t.custom and tostring(t.name) or ns:ThemeName(key, "short"))
    return ns:SaveCustomTheme(name, def), name
end

-- (14.0, idea 198) /fgui themecheck [name]: how a theme measures up, by the same sums as tests/theme_quality.py:
-- its words, quieter words and rim against its panel, its accent's color, and the theme of its family that looks
-- most like it (a twin under 0.1 apart). Returns { key, rows = { { kind, ratio, need, ok } }, ok, accent, hue,
-- twin, twinDist, twinOk }, or nil for a theme that does not exist.
ns.THEME_TWIN = 0.1
function ns:ThemeCheck(key)
    key = key or (ns.db and ns.db.theme) or "SMOKE"
    local t, c = ns.themes[key], ns:ThemeColors(key)
    if not (t and c) then return nil end
    local out = { key = key, rows = {}, ok = true, accent = ns.ThemeContrast(c.accent, c.bg), hue = ns.HueGroup(c.accent) }
    local parts = { text = c.text, dim = t.dim or c.text, border = c.border }
    for _, kind in ipairs({ "text", "dim", "border" }) do
        local ratio, need = ns.ThemeContrast(parts[kind], c.bg), ns.THEME_NEEDS[kind]
        out.rows[#out.rows + 1] = { kind = kind, ratio = ratio, need = need, ok = ratio >= need }
        if ratio < need then out.ok = false end
    end
    for _, k in ipairs(ns.themeOrder) do
        local o = ns.themes[k]
        if k ~= key and o and not o.custom and o.accent ~= "CLASS" then
            local b = ns:ThemeColors(k)
            if b and b.style == c.style then
                local dist = ns.ThemePaletteDistance(c, b)
                if not out.twinDist or dist < out.twinDist then out.twin, out.twinDist = k, dist end
            end
        end
    end
    out.twinOk = not out.twinDist or out.twinDist >= ns.THEME_TWIN
    if not out.twinOk then out.ok = false end
    return out
end
local CHECK_WORDS = { text = "Words", dim = "Quieter words", border = "Rim" }
function ns:ThemeCheckCommand(text)
    text = ns.Trim(text or "")
    local key = ns.db.theme or "SMOKE"
    if text ~= "" then
        local few
        key, few = ns:ThemeByName(text)
        if not key then
            if #few == 0 then ns:Print("No theme is called \"%s\". |cffffff00/fgui theme|r alone opens the picker.", text)
            else
                local names = {}
                for i, k in ipairs(few) do names[i] = ns:ThemeName(k, "plain") end
                ns:Print("\"%s\" is not one theme's name. The closest: %s", text, table.concat(names, ", "))
            end
            return nil
        end
    end
    local r = ns:ThemeCheck(key)
    if not r then return nil end
    ns:Print("Theme check: %s", ns:ThemeName(key, "plain"))
    for _, row in ipairs(r.rows) do
        ns:PrintRaw(format("  %s: %.1f:1 (%s %s:1) %s", ns:Tr(CHECK_WORDS[row.kind]), row.ratio, ns:Tr("needs"), tostring(row.need),
            row.ok and ("|cff7fff7f" .. ns:Tr("fine") .. "|r") or ("|cffff7f7f" .. ns:Tr("too faint") .. "|r")))
    end
    ns:PrintRaw(format("  %s: %s, %.1f:1", ns:Tr("Accent"), ns:Tr(ns.hueNames[r.hue] or r.hue), r.accent))
    if r.twin then
        ns:PrintRaw(format("  %s: %s (%.2f) %s", ns:Tr("Closest in its family"), ns:ThemeName(r.twin, "plain"), r.twinDist,
            r.twinOk and ("|cff7fff7f" .. ns:Tr("fine") .. "|r") or ("|cffff7f7f" .. ns:Tr("too alike") .. "|r")))
    end
    if r.ok then ns:Print("This theme passes every check.")
    elseif ns.themes[key].custom then ns:Print("Your own theme: Fix it, in Look and themes › Your own theme, makes it readable.")
    else ns:Print("This theme misses a check. Please tell us (/fgui report).") end
    return r
end

-- (15.0, idea 119) /fgui thememaker [glass|fantasy|celestial]: the theme maker (Look and themes › Your own theme),
-- the same as the Make my own button under the theme picker; a family word starts it in that family.
-- ns.ThemeMakerFamily gives the family asked for ("GLASS", "FANTASY", "CELESTIAL"), false for a word that is none, nil for none.
local MAKER_FAMILY = { glass = "GLASS", fantasy = "FANTASY", celestial = "CELESTIAL" }
function ns.ThemeMakerFamily(text)
    local w = strtrim(tostring(text or "")):lower()
    if w == "" then return nil end
    for word, fam in pairs(MAKER_FAMILY) do
        if w == word or (ns.Tr and w == ns:Tr(word:sub(1, 1):upper() .. word:sub(2)):lower()) then return fam end
    end
    return false
end
function ns:ThemeMakerCommand(text)
    local fam = ns.ThemeMakerFamily(text)
    if fam == false then
        ns:Print("/fgui thememaker opens the theme maker; add glass, fantasy or celestial to start in that family.")
        return false
    end
    ns:ToggleConfig("look:Your own theme")
    local page = ns.lookPage
    if fam and page and type(page.SetStyle) == "function" then pcall(page.SetStyle, fam) end
    return fam or true
end
