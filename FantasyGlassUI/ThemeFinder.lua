local _, ns = ...

------------------------------------------------------------------------------------------
-- (14.0) The theme picker's own helpers (theme ideas 194, 195, 72 and 87):
--   themes you hide (ns.root.hiddenThemes, for the whole account: never the one in use or a starred one),
--   the themes you wear most (ns.root.themeUse: minutes worn, counted on this computer and never sent
--   anywhere; the add-on has no server, so there are no counts from other players),
--   the "find my theme" quiz (ns.THEME_QUIZ, ranked by ns.ThemeQuizRank from the theme's own colors, mood,
--   family and material), and a number face per theme (ns.ThemeNumberFace, with themeNumbers on).
------------------------------------------------------------------------------------------

-- (194) Hidden themes -------------------------------------------------------------------
local function Hidden()
    local root = ns.root
    if type(root) ~= "table" then return nil end
    if type(root.hiddenThemes) ~= "table" then root.hiddenThemes = {} end
    return root.hiddenThemes
end
-- Stored as hidden (whether or not it shows now)
function ns.IsThemeHidden(key)
    local h = Hidden()
    return (h and type(key) == "string" and h[key] == true) or false
end
-- Left out of the picker now: hidden, and neither the theme in use nor a starred one
function ns.ThemeHiddenNow(key)
    if not ns.IsThemeHidden(key) then return false end
    if ns.db and key == (ns.db.theme or "SMOKE") then return false end
    if ns.IsFavoriteTheme and ns:IsFavoriteTheme(key) then return false end
    return true
end
-- Hide a theme, or show it again. Returns true (hidden now), false (shown now), or nil and why not
-- ("inuse", "starred", "gone").
function ns:ToggleHiddenTheme(key)
    local h = Hidden()
    if not (h and type(key) == "string" and ns.themes[key]) then return nil, "gone" end
    if h[key] then h[key] = nil; return false end
    if ns.db and key == (ns.db.theme or "SMOKE") then return nil, "inuse" end
    if ns.IsFavoriteTheme and ns:IsFavoriteTheme(key) then return nil, "starred" end
    h[key] = true
    return true
end
function ns.HiddenThemeList()
    local out = {}
    for _, key in ipairs(ns.themeOrder or {}) do
        if ns.themes[key] and ns.IsThemeHidden(key) then out[#out + 1] = key end
    end
    return out
end
function ns.LeaveOutHidden(list)
    local h = Hidden()
    if not (h and next(h)) then return list end
    local out = {}
    for _, key in ipairs(list or {}) do if not ns.ThemeHiddenNow(key) then out[#out + 1] = key end end
    return out
end

-- (87) Your most used themes: local only ----------------------------------------------------
local function Use()
    local root = ns.root
    if type(root) ~= "table" then return nil end
    if type(root.themeUse) ~= "table" then root.themeUse = {} end
    return root.themeUse
end
function ns.NoteThemeMinute(key, minutes)
    local u = Use()
    if not (u and type(key) == "string" and ns.themes[key]) then return nil end
    local R = ns.nextRuntime
    if not R.readable(minutes) or not R.readable(u[key]) then return nil end
    local old = u[key] == nil and 0 or R.number(tonumber(u[key]))
    local add = minutes == nil and 1 or R.number(tonumber(minutes))
    if not old or old < 0 or not add or add < 0 or not R.number(old + add) then return nil end
    u[key] = old + add
    return u[key]
end
function ns.ThemeMinutes(key)
    local u = Use()
    local v = u and u[key]
    return ns.nextRuntime.readable(v) and ns.nextRuntime.number(tonumber(v)) or 0
end
-- The themes worn longest, longest first (`n` at most, 8 by default), each worn ten minutes or more.
function ns.MostUsedThemes(n)
    local u = Use()
    local out = {}
    if not u then return out end
    if not ns.nextRuntime.readable(n) then return out end
    n = n == nil and 8 or ns.nextRuntime.number(n)
    if not n or n < 1 then return out end
    n = math.min(200, math.floor(n))
    local order = {}
    for i, key in ipairs(ns.themeOrder or {}) do order[key] = i end
    for key, m in pairs(u) do
        if ns.themes[key] and ns.nextRuntime.readable(m) and (ns.nextRuntime.number(tonumber(m)) or 0) >= 10 then out[#out + 1] = key end
    end
    table.sort(out, function(a, b)
        local ma, mb = tonumber(u[a]) or 0, tonumber(u[b]) or 0
        if ma ~= mb then return ma > mb end
        return (order[a] or 9999) < (order[b] or 9999)
    end)
    for i = #out, n + 1, -1 do out[i] = nil end
    return out
end
function ns.ClearThemeUse()
    if type(ns.root) == "table" then ns.root.themeUse = {} end
end
-- "about 3 hours" / "about 40 minutes" (nil under ten minutes)
function ns.ThemeUseText(key)
    local m = ns.ThemeMinutes(key)
    if m < 10 then return nil end
    if m < 120 then return format(ns:Tr("Worn for about %d minutes on this account."), math.floor(m)) end
    return format(ns:Tr("Worn for about %d hours on this account."), math.floor(m / 60 + 0.5))
end
-- /fgui theme used: the five most worn; /fgui theme used clear forgets them
function ns:ThemeUsedCommand(arg)
    if tostring(arg or ""):lower() == "clear" then
        ns.ClearThemeUse()
        ns:Print("The count of the themes you wear is cleared.")
        return true
    end
    local list = ns.MostUsedThemes(5)
    if #list == 0 then
        ns:Print("No theme has been worn long enough to count yet. The count stays on this computer and is never sent.")
        return false
    end
    ns:Print("Your most worn themes (counted on this computer only, never sent):")
    for i, key in ipairs(list) do
        ns:PrintRaw(format("  %d. %s  |cff999999%s|r", i, ns:ThemeName(key, "plain"), ns.ThemeUseText(key) or ""))
    end
    return true
end
do
    local ev = CreateFrame and CreateFrame("Frame")
    if ev then
        pcall(ev.RegisterEvent, ev, "PLAYER_LOGIN")
        ev:SetScript("OnEvent", function(self)
            self:UnregisterAllEvents()
            if ns.Every then
                ns:Every(60, "Theme use", function()
                    if ns.db then ns.NoteThemeMinute(ns.CelestialFor and ns.CelestialFor(ns.db.theme) or ns.db.theme or "SMOKE") end
                end)
            end
        end)
    end
end

-- (195) Find my theme: five short questions --------------------------------------------------
-- Each answer is a value, or false for "either is fine".
ns.THEME_QUIZ = {
    { id = "shade", q = "Do you like your panels lighter or deep and dark?",
      { "light", "Lighter" }, { "dark", "Deep and dark" } },
    { id = "feel", q = "Calm or bold?",
      { "calm", "Calm and quiet" }, { "bold", "Bold and bright" } },
    { id = "temp", q = "Warm colors or cool ones?",
      { "warm", "Warm: gold, red, amber" }, { "cool", "Cool: blue, teal, violet" } },
    { id = "detail", q = "Ornate or plain?",
      { "ornate", "Ornate: grain, metal, ornaments" }, { "plain", "Plain and clean" } },
    { id = "family", q = "Which family?",
      { "GLASS", "Glass" }, { "FANTASY", "Fantasy" }, { "CELESTIAL", "Celestial" } },
}
local WARM = { red = true, orange = true, gold = true, pink = true }
local COOL = { green = true, teal = true, blue = true, violet = true }
-- the themes the quiz chooses from: the built-in ones, not holiday, class-color, high-contrast or hidden
function ns.ThemeQuizPool()
    local pool, featured = {}, {}
    for _, key in ipairs(ns.themeOrder or {}) do
        local t = ns.themes[key]
        if t and not t.custom and not t.season and t.accent ~= "CLASS" and not key:find("CONTRAST", 1, true)
            and key:sub(1, 2) ~= "U:" and not ns.ThemeHiddenNow(key) then
            pool[#pool + 1] = key
            if t.signature then featured[#featured + 1] = key end
        end
    end
    return #featured >= 3 and featured or pool
end
-- How well one theme fits the answers (higher is better). `maxL`: the lightest panel in the pool.
function ns.ThemeQuizScore(key, a, maxL)
    local t = ns.themes[key]
    local c = t and ns:ThemeColors(key)
    if not (c and c.bg) then return -1 end
    a = type(a) == "table" and a or {}
    local s = 0
    local fam = (t.style == "GLASS" and "GLASS") or (t.style == "CELESTIAL" and "CELESTIAL") or "FANTASY"
    if a.shade == "light" or a.shade == "dark" then
        local l = ns.ThemeLuminance(c.bg) / math.max(0.0001, maxL or 0.2)
        s = s + 2 * ((a.shade == "light") and l or (1 - l))
    end
    local feel = ns.ThemeFeel and ns.ThemeFeel(key) or "calm"
    if a.feel == "calm" then
        s = s + ((feel == "calm" or feel == "dark") and 2 or (feel == "bold") and 0 or 1)
    elseif a.feel == "bold" then
        s = s + ((feel == "bold") and 2 or (feel == "calm" or feel == "dark") and 0 or 1)
    end
    if a.temp == "warm" or a.temp == "cool" then
        local hue = ns:ThemeHue(key)
        local want = (a.temp == "warm") and WARM or COOL
        s = s + (want[hue] and 2 or (hue == "neutral") and 0.75 or 0)
        if feel == a.temp then s = s + 0.5 end
    end
    if a.detail == "ornate" then
        s = s + ((fam == "FANTASY") and 2 or (fam == "CELESTIAL") and 1.5 or 0)
        if fam == "FANTASY" and ns.ThemeEdgeWeight and ns.ThemeEdgeWeight(key) >= 2 then s = s + 0.5 end
    elseif a.detail == "plain" then
        s = s + ((fam == "GLASS") and 2 or (fam == "CELESTIAL") and 0.5 or 0)
    end
    -- (15.7) the family asked for comes first: more than every other answer together (at most 9), so a warm, bold
    -- answer can no longer bring a Fantasy design when Glass was asked for (15.6 ranks only the 15 Signature designs)
    if a.family and a.family == fam then s = s + 10 end
    return s
end
-- The best `n` (3) themes for the answers, best first; ties in the usual order.
function ns.ThemeQuizRank(answers, n)
    local pool = ns.ThemeQuizPool()
    local maxL = 0.0001
    for _, key in ipairs(pool) do
        local c = ns:ThemeColors(key)
        if c and c.bg then maxL = math.max(maxL, ns.ThemeLuminance(c.bg)) end
    end
    local score, order = {}, {}
    for i, key in ipairs(pool) do score[key] = ns.ThemeQuizScore(key, answers, maxL); order[key] = i end
    table.sort(pool, function(x, y)
        if score[x] ~= score[y] then return score[x] > score[y] end
        return order[x] < order[y]
    end)
    local out = {}
    for i = 1, math.min(n or 3, #pool) do out[i] = pool[i] end
    return out, score
end

-- (72) A number face per theme --------------------------------------------------------------
-- Only faces the add-on already carries (and loads at login, as lettering styles), chosen for clear
-- figures: squared for Glass, a future face for Celestial, a book or carved face for Fantasy by its material.
-- The theme's own lettering lends its face where that face has good figures.
local NUM_BY_FAMILY = { GLASS = "Rajdhani-SemiBold.ttf", CELESTIAL = "Tomorrow-SemiBold.ttf" }
local NUM_BY_MATERIAL = { leather = "Caudex-Bold.ttf", wood = "Caudex-Bold.ttf", vellum = "Spectral-SemiBold.ttf",
                          stone = "Forum-Regular.ttf", metal = "KellySlab-Regular.ttf", bark = "Philosopher-Bold.ttf" }
local NUM_FROM_LETTERING = { TOMORROW = true, RAJDHANI = true, CHAKRA = true, TITILLIUM = true, BAI = true,
                             SLAB = true, CAUDEX = true, SCHOLAR = true, ROMAN = true, CHRONICLE = true }
function ns.ThemeNumberFace(key)
    local t = key and ns.themes[key]
    if not t or tostring(key):find("CONTRAST", 1, true) then return nil end
    local lettering = (not t.custom) and ns.ThemeFont and ns.ThemeFont(key)
    local fs = lettering and NUM_FROM_LETTERING[lettering] and ns.fontStyles[lettering]
    if fs and (fs.title or fs.body) then return fs.title or fs.body end
    local style = t.style or "FANTASY"
    if NUM_BY_FAMILY[style] then return NUM_BY_FAMILY[style] end
    local material
    if ns.MaterialArt then material = select(2, ns.MaterialArt(key)) end   -- (the `and` form kept only the first value)
    return NUM_BY_MATERIAL[material or "leather"] or NUM_BY_MATERIAL.leather
end
-- The face for numbers now (ApplyTheme asks), or nil: themeNumbers off, or a reading lettering chosen.
function ns.ThemeNumberFont()
    local db = ns.db
    if not (db and db.themeNumbers) then return nil end
    if db.fontStyle == "READABLE" or db.fontStyle == "DYSLEXIC" then return nil end
    local face = ns.ThemeNumberFace(ns.CelestialFor and ns.CelestialFor(db.theme) or db.theme or "SMOKE")
    return face and (ns.MEDIA .. face) or nil
end
