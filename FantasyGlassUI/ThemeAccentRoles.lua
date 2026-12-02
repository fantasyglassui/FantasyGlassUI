local _, ns = ...

-- (14.0) Theme ideas 4, 9, 147 and 191: where the accent's partner shows, lighter headers, and a theme lent
-- to one window.
--   4, 147  "Second accent" (secondAccent, off at first): secondary highlights take the accent's designed
--           partner (ns.theme.accent2, ThemeCharacter.lua) through the "@second" role: the bars in our list
--           windows, the bag window's section headings, the quest log's zone headings and its selected quest
--           (a wash and a marker), the line under the gear set you wear, and dividers. Off, "@second" is the
--           accent itself. Readable as words on the panel (4.5:1), color-blind-safe with that switch, dimmed
--           in night mode; a high-contrast theme keeps its one accent.
--   9       "Lighter window headers" (headerLift, off at first): a band across the top of our list and text
--           windows, and behind the quest log's zone headings, made from the panel's color lifted a little
--           toward the words, never so far that the words drop below 7:1 (tests/theme_quality.py checks).
--   191     a theme lent to one window (/fgui windowtheme): the bag and bank windows or the quest log wear
--           another theme's colors through the look system (Skin.lua), with no window rebuilt. Only a theme
--           of the family you wear, as the family's own art (material, corners, sky) is drawn once when a
--           window is built; never with a high-contrast theme on.
local type, pairs, ipairs, pcall, math, tostring = type, pairs, ipairs, pcall, math, tostring

local Mix = ns.ThemeMix
local function Contrast(a, b) return ns.LooksContrast(a, b) end
local function Copy(c) return { c[1], c[2], c[3] } end
function ns.SecondAccentOn() return ns.db ~= nil and ns.db.secondAccent == true end
function ns.HeaderLiftOn() return ns.db ~= nil and ns.db.headerLift == true end
local function Vision()
    local db = ns.db
    return db and db.colorblind and db.colorblindAccent ~= false and ns.ColorVision and ns:ColorVision() or nil
end

-- 4: the second accent as it is worn: the partner made color-blind-safe and dimmed at night like the
-- accent, then moved toward the words until it reads on the panel as words do (4.5:1).
function ns.SecondAccentColor(accent2, bg, text, vision, night)
    local c = Copy(accent2)
    if vision and ns.SafeAccent then c = { ns.SafeAccent(c[1], c[2], c[3], vision) } end
    if night then local k = (ns.NIGHT and ns.NIGHT.accent) or 0.85; for i = 1, 3 do c[i] = c[i] * k end end
    for _ = 1, 16 do
        if Contrast(c, bg) >= 4.5 then break end
        c = Mix(c, text, 0.15)
    end
    if Contrast(c, bg) < 4.5 then
        local black, white = { 0, 0, 0 }, { 1, 1, 1 }
        local target = Contrast(black, bg) > Contrast(white, bg) and black or white
        -- Blend only as far as required rather than flattening the designed accent.
        local lo, hi = 0, 1
        for _ = 1, 12 do
            local mid = (lo + hi) / 2
            if Contrast(Mix(c, target, mid), bg) >= 4.5 then hi = mid else lo = mid end
        end
        c = Mix(c, target, hi)
    end
    return c
end

-- 9: the header band: the panel lifted toward the words, by family (Celestial a little more, so its open
-- sky still shows a band), less where the words or the title's accent would lose too much.
ns.HEADER_LIFT = { GLASS = 0.07, FANTASY = 0.06, CELESTIAL = 0.08 }
function ns.HeaderBandColor(bg, text, accent, style)
    local k = ns.HEADER_LIFT[style or "GLASS"] or 0.07
    local need = accent and math.min(3, Contrast(accent, bg)) or 0
    while k > 0.005 do
        local c = Mix(bg, text, k)
        if Contrast(text, c) >= 7 and (not accent or Contrast(accent, c) >= need) then return c, k end
        k = k - 0.01
    end
    return Copy(bg), 0
end

-- Put on with the accent (ns.ApplyAccent2): ns.theme.second ("@second") and ns.colors.header, then the
-- windows' lent themes.
function ns.ApplyAccentRolesNow()
    local th, C = ns.theme, ns.colors
    if not (th and th.accent and C and C.bg) then return end
    local c
    if ns.SecondAccentOn() and th.accent2 and not ns:IsHighContrast() then
        c = ns.SecondAccentColor(th.accent2, C.window or C.bg, C.text or { 1, 1, 1 }, Vision(), ns.db.nightMode)
    else
        c = th.accent
    end
    th.second = th.second or { 0, 0, 0, 1 }
    th.second[1], th.second[2], th.second[3] = c[1], c[2], c[3]
    C.header = ns.HeaderBandColor(C.window or C.bg, C.text or { 1, 1, 1 }, th.accent, ns.style)
    if ns.ApplyWindowThemes then pcall(ns.ApplyWindowThemes) end
end

-- The switches, from the settings (an instant switch): redrawn only when one of them changed.
function ns.AccentRolesState()
    local db = ns.db or {}
    local parts = { tostring(db.secondAccent), tostring(db.headerLift) }
    if type(db.windowThemes) == "table" then
        for _, slot in ipairs(ns.WINDOW_THEME_ORDER) do parts[#parts + 1] = slot .. "=" .. tostring(db.windowThemes[slot]) end
    end
    return table.concat(parts, ",")
end
function ns:ApplyAccentRoles()
    local now = ns.AccentRolesState()
    if now == ns.lastAccentRoles then return false end
    ns.lastAccentRoles = now
    if ns.Retheme then pcall(ns.Retheme, ns) end
    return true
end

------------------------------------------------------------------------------------------
-- 9: the band. Under the theme's material and light, over the window's fill.
------------------------------------------------------------------------------------------
local bands = setmetatable({}, { __mode = "k" })
local function BandApply(t)
    local on = ns.HeaderLiftOn()
    t:SetShown(on)
    if on then ns:Paint(t, "SetVertexColor", "header", bands[t] * (ns.windowAlpha or 1)) end
end
function ns:HeaderBand(frame, height, alpha)
    if type(frame) ~= "table" or not frame.CreateTexture or rawget(frame, "suiHeaderBand") then return nil end
    local t = frame:CreateTexture(nil, "BACKGROUND", nil, 0)
    t:SetTexture(ns.FLAT)
    t:SetPoint("TOPLEFT", 1, -1); t:SetPoint("TOPRIGHT", -1, -1)
    t:SetHeight(height or 34)
    t.sui = true
    frame.suiHeaderBand = t
    bands[t] = alpha or 0.97
    BandApply(t)
    return t
end
-- A row's own band (the quest log's zone headings): the band's color when it is on, else the faint wash it had.
function ns.HeaderRowWash(tex, plain)
    if type(tex) ~= "table" or not tex.SetVertexColor then return end
    if ns.HeaderLiftOn() then
        ns:Paint(tex, "SetVertexColor", "header", 1)
    else
        ns:Unpaint(tex, "SetVertexColor")
        tex:SetVertexColor(1, 1, 1, plain or 0.03)
    end
end
ns:OnTheme(function() for t in pairs(bands) do pcall(BandApply, t) end end)

------------------------------------------------------------------------------------------
-- 191: a theme lent to one window. A look (Skin.lua) built from the theme's palette, marked `palette`, so
-- the window keeps its own buttons, switches and lettering and only its colors change.
------------------------------------------------------------------------------------------
ns.WINDOW_THEME_ORDER = { "bags", "quests" }
ns.WINDOW_THEME_SLOTS = {
    bags = { label = "Bag window", frames = { "FantasyGlassUIBags", "FantasyGlassUIBank" } },
    quests = { label = "Quest log", frames = { "FantasyGlassUIQuestLog" } },
}
local SLOT_OF = { bags = "bags", bank = "bags", quests = "quests" }
local function Scaled(c, f) return { math.min(1, c[1] * f), math.min(1, c[2] * f), math.min(1, c[3] * f) } end

-- The theme a window slot is set to wear, or nil (none, gone, another family, a high-contrast theme on, the
-- one in use). The second value says why not, for the command.
function ns.WindowThemeFor(slot)
    local list = ns.db and ns.db.windowThemes
    local key = type(list) == "table" and list[slot] or nil
    if type(key) ~= "string" then return nil end
    local t = ns.themes and ns.themes[key]
    if not t then return nil, "gone" end
    if ns:IsHighContrast() then return nil, "contrast" end
    if (t.style or "FANTASY") ~= ns.style then return nil, "family" end
    if key == (ns.CelestialFor and ns.CelestialFor(ns.db.theme or "SMOKE") or ns.db.theme) then return nil, "same" end
    return key
end

-- The look for a theme: its palette worked out as BuildPalette does, its accent and partner, the second
-- accent and the header band; color-blind-safe and night mode as the theme in use would be.
local function BuildWindowLook(key, t, base, vision, night, secondOn, a2)
    if not base then return nil end
    local bg, text = Copy(base.bg), Copy(base.text)
    local dim = t.dim and Copy(t.dim) or Mix(text, bg, 0.25)
    local faint = t.faint and Copy(t.faint) or Mix(text, bg, 0.45)
    local border, plate = Copy(base.border), Copy(base.plate)
    local accent = Copy(base.accent or { 1, 0.82, 0.4 })
    if vision and ns.SafeAccent then accent = { ns.SafeAccent(accent[1], accent[2], accent[3], vision) } end
    if night and ns.NIGHT then
        accent = Scaled(accent, ns.NIGHT.accent); border = Scaled(border, ns.NIGHT.border)
        text, dim, faint = Scaled(text, ns.NIGHT.text), Scaled(dim, ns.NIGHT.text), Scaled(faint, ns.NIGHT.text)
    end
    a2 = a2 or ns.Accent2Color(key, t.accent, accent)
    local second = accent
    if secondOn then second = ns.SecondAccentColor(a2, bg, text, vision, night) end
    local light = t.light and Copy(t.light) or Copy(text)
    local look = {
        palette = true,
        window = bg, inset = Scaled(bg, 0.55), ["@bg"] = bg, bg = bg, bg2 = Scaled(bg, 0.80), bg3 = Scaled(bg, 0.67),
        bg4 = Scaled(bg, 0.53), card = bg, select = Scaled(bg, 1.45),
        field = Scaled(bg, 1.45), trough = Scaled(bg, 1.30),
        plate = plate, plate2 = Scaled(plate, 0.82), plateHover = plate,
        ["@border"] = border, border = border, rule = border,
        ["@rim"] = t.rim and Copy(t.rim) or { 0, 0, 0 }, rim = t.rim and Copy(t.rim) or { 0, 0, 0 },
        text = text, dim = dim, sub = dim, faint = faint,
        ["@btn"] = base.btn and Copy(base.btn) or text, ["@light"] = light,
        ["@accent"] = accent, ["@accent2"] = a2, ["@second"] = second,
        header = ns.HeaderBandColor(bg, text, accent, t.style),
    }
    return look
end

-- Public previews still return a fresh look. Internal applied looks may be reused.
function ns.WindowThemeLook(key)
    local t = ns.themes and ns.themes[key]
    return BuildWindowLook(key, t, t and ns:ThemeColors(key), Vision(), ns.db and ns.db.nightMode, ns.SecondAccentOn())
end
local lookCache, lookCacheCount = {}, 0
local function CachedWindowLook(key)
    local t = ns.themes and ns.themes[key]
    local base = t and ns:ThemeColors(key)
    if not base then return nil end
    local vision, night, secondOn = Vision(), ns.db and ns.db.nightMode, ns.SecondAccentOn()
    local accent = Copy(base.accent or { 1, 0.82, 0.4 })
    if vision and ns.SafeAccent then accent = { ns.SafeAccent(accent[1], accent[2], accent[3], vision) } end
    if night and ns.NIGHT then accent = Scaled(accent, ns.NIGHT.accent) end
    local a2 = ns.Accent2Color(key, t.accent, accent)
    local values = { tostring(t.style), tostring(vision), tostring(night), tostring(secondOn), tostring(ns.HEADER_LIFT[t.style or "GLASS"]) }
    for _, c in ipairs({ base.bg, base.text, base.border, base.plate, base.btn or base.text, base.accent or accent,
        t.dim or {}, t.faint or {}, t.rim or {}, t.light or {}, accent, a2 }) do
        for i = 1, 3 do values[#values + 1] = c[i] and ("%.17g"):format(c[i]) or "-" end
    end
    for _, k in ipairs({ "accent", "text", "border" }) do values[#values + 1] = tostring(ns.NIGHT and ns.NIGHT[k]) end
    local signature = table.concat(values, ":")
    local old = lookCache[key]
    if old and old.signature == signature then return old.look end
    local look = BuildWindowLook(key, t, base, vision, night, secondOn, a2)
    if not old then
        if lookCacheCount >= 16 then lookCache, lookCacheCount = {}, 0 end
        lookCacheCount = lookCacheCount + 1
    end
    lookCache[key] = { signature = signature, look = look }
    return look
end
ns.CachedWindowThemeLook = CachedWindowLook
local marked = setmetatable({}, { __mode = "k" })           -- frame -> slot
local function LookName(key) return "windowTheme:" .. key end
local function Wear(frame, slot)
    local key = ns.WindowThemeFor(slot)
    local name = key and LookName(key) or nil
    if key then
        local ok, look = pcall(CachedWindowLook, key)
        if ok and look then ns.LOOKS[name] = look else name = nil end
    end
    local was = rawget(frame, "suiLook")
    if was == name then return false end
    if was and not tostring(was):find("^windowTheme:") then return false end   -- (a window with a look of its own keeps it)
    ns:SetLook(frame, name)
    return true
end
-- Called as a window is made, before anything on it is painted.
function ns.WindowThemeMark(frame, slot)
    slot = SLOT_OF[slot or ""]
    if type(frame) ~= "table" or not slot then return end
    marked[frame] = slot
    pcall(Wear, frame, slot)
end
function ns.ApplyWindowThemes()
    for _, slot in ipairs(ns.WINDOW_THEME_ORDER) do
        for _, name in ipairs(ns.WINDOW_THEME_SLOTS[slot].frames) do
            local f = _G[name]
            if type(f) == "table" and not marked[f] then marked[f] = slot end
        end
    end
    for f, slot in pairs(marked) do pcall(Wear, f, slot) end
end

-- /fgui windowtheme: what each window wears; /fgui windowtheme bags <theme>, /fgui windowtheme quests off.
function ns:WindowThemeCommand(text)
    text = ns.Trim(text or "")
    local slotWord, rest = text:match("^(%S+)%s*(.-)$")
    local slot = slotWord and SLOT_OF[slotWord:lower()]
    if not slot then
        ns:Print("A theme for one window: |cffffff00/fgui windowtheme bags <theme>|r or |cffffff00/fgui windowtheme quests <theme>|r, |cffffff00off|r to follow your theme again.")
        for _, s in ipairs(ns.WINDOW_THEME_ORDER) do
            local list = ns.db.windowThemes
            local key = type(list) == "table" and list[s] or nil
            local label = ns:Tr(ns.WINDOW_THEME_SLOTS[s].label)
            if type(key) == "string" and ns.themes[key] then ns:PrintRaw("  " .. label .. ": " .. ns:ThemeName(key, "plain"))
            else ns:PrintRaw("  " .. label .. ": " .. ns:Tr("your theme")) end
        end
        return nil
    end
    if InCombatLockdown and InCombatLockdown() then ns:Print("Not during a fight."); return nil end
    if type(ns.db.windowThemes) ~= "table" then ns.db.windowThemes = {} end
    local label = ns:Tr(ns.WINDOW_THEME_SLOTS[slot].label)
    if rest == "" or rest:lower() == "off" then
        ns.db.windowThemes[slot] = nil
        ns:ApplyAccentRoles()
        ns:Print("%s: your theme again.", label)
        return nil
    end
    local key, few = ns:ThemeByName(rest)
    if not key then
        local names = {}
        for i, k in ipairs(few or {}) do names[i] = ns:ThemeName(k, "plain") end
        if #names == 0 then ns:Print("No theme is called \"%s\".", rest)
        else ns:Print("\"%s\" is not one theme's name. The closest: %s", rest, table.concat(names, ", ")) end
        return nil
    end
    local t = ns.themes[key]
    if (t.style or "FANTASY") ~= ns.style then
        ns:Print("Only a theme of the family you wear can be lent to one window: its material, corners and sky are drawn with the window.")
        return nil
    end
    ns.db.windowThemes[slot] = key
    ns:ApplyAccentRoles()
    if ns:IsHighContrast() then
        ns:Print("Kept for later: with a high-contrast theme every window keeps it.")
    else
        ns:Print("%s: %s.", label, ns:ThemeName(key, "plain"))
    end
    return key
end
