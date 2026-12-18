local _, ns = ...

-- The Fantasy Glass UI look. These are the colors before a theme is applied at login (Core.lua's
-- BuildPalette fills them in): glass, fantasy leather and gold, or a celestial night sky.
ns.theme = {
    bg     = { 0.075, 0.060, 0.045, 0.94 },
    border = { 0.42, 0.32, 0.17, 1.00 },      -- bronze
    accent = { 1.00, 0.82, 0.40, 1.00 },      -- gold; replaced by the chosen accent at login
    accent2 = { 0.36, 0.72, 1.00, 1.00 },     -- (14.0) the accent's partner, "@accent2" (ThemeCharacter.lua)
    second = { 1.00, 0.82, 0.40, 1.00 },      -- (14.0) "@second": secondary highlights, the partner with "Second accent" on, else the accent (ThemeAccentRoles.lua)
    rim    = { 0.03, 0.025, 0.015, 1.00 },    -- dark line outside every border
    grain  = { 0.62, 0.47, 0.29, 0.13 },      -- tint and strength of the leather grain
    light  = { 1.00, 0.88, 0.62 },            -- color of the soft light along a panel's top
    btn    = { 1.00, 0.88, 0.62 },            -- button lettering
}
ns.FONT = "Fonts\\FRIZQT__.TTF"               -- body text (the game's own face unless "modern font" is on)
ns.TITLEFONT = "Fonts\\MORPHEUS.TTF"          -- headings
ns.FONTFLAGS = ""                             -- soft shadow instead of a hard pixel outline
ns.BAR = ns.FLAT

-- Set a font the Fantasy Glass UI way. title = true uses the heading face.
-- Translations. ns.L["Some text"] gives the translated text, or the English itself when there is no
-- translation. Buttons, checkboxes, sliders and headings look their labels up here automatically, so
-- adding a language is a matter of a Locales_<code>.lua in the translations folder (see /fgui strings).
-- The translations live in a third folder, FantasyGlassUI_Locales, which the game loads only when it
-- is asked for: the first time a language other than English is needed. English players never load it.
ns.locales = {}
ns.localesAddon = "FantasyGlassUI_Locales"
local ENGLISH = { enUS = true, enGB = true }
-- Load the translations folder if this language needs it and it is not in yet. true when the table is there.
function ns:NeedLocale(code)
    if type(code) ~= "string" or ENGLISH[code] then return false end
    if type(ns.locales[code]) == "table" then return true end
    if ns.localesFolderLoaded then return false end
    local now = ns:AddonLoadClock()
    if ns.localesRetryAt and now < ns.localesRetryAt and now >= ns.localesRetryAt - 10 then return false end
    local loaded, reason = ns:TryLoadAddon(ns.localesAddon)
    if reason == 'BUSY' or reason == 'COMBAT' then return false end
    ns.localesFolderLoaded = loaded == true
    ns.localesState = loaded and 'loaded' or ('not loaded (' .. reason .. ')')
    if not loaded then
        ns.localesRetryAt = now + 10
        ns:PrintRaw("|cffff4444The translations could not be loaded|r (" .. reason
            .. "). They are in a third folder, " .. ns.localesAddon .. ", which must sit beside FantasyGlassUI in Interface/AddOns and be enabled. Until then everything shows in English.")
    else ns.localesRetryAt = nil end
    return type(ns.locales[code]) == "table"
end
ns.seenStrings = {}
ns.L = setmetatable({}, { __index = function(_, key) return key end })
-- The translated text for a count: the first form for exactly one, the second for any other number.
function ns:TrN(n, one, many)
    if ns:IsSecret(n) or type(n) ~= "number" or n ~= n or math.abs(n) == math.huge then return ns:Tr(many) end
    if type(one) == "string" and not ns:IsSecret(one) and ns.activeLocale == "ruRU" and n >= 0 and n == math.floor(n) and ns.pluralRussian and ns.pluralRussian[one] then
        local forms = ns.pluralRussian[one]
        local last, tens = n % 10, n % 100
        local key = last == 1 and tens ~= 11 and 1 or (last >= 2 and last <= 4 and (tens < 12 or tens > 14) and 2 or 3)
        if type(forms[key]) == "string" then return forms[key] end
    end
    -- French noun-only counts use singular for zero. Leave wording-specific
    -- sentences (e.g. "once") on the existing rule.
    if ns.activeLocale == "frFR" and n == 0 and type(one) == "string" and not ns:IsSecret(one) and one:match("^%%d [%a ]+$")
        and type(many) == "string" and not ns:IsSecret(many) and many:match("^%%d [%a ]+$") then return ns:Tr(one) end
    return ns:Tr(n == 1 and one or many)
end
function ns:Tr(text)
    if type(text) ~= "string" or ns:IsSecret(text) or text == "" then return text end
    ns.seenStrings[text] = true
    return ns.L[text]
end
-- Which language the add-on speaks. By default it follows the game; it can also be set by hand, in
-- the setup or from the Language button at the top of the options. The choice is kept for the whole
-- account, not per profile. Each language is listed under its own name, so it can be found by
-- someone who cannot read the one currently showing.
ns.languages = {
    { "auto", "Same as the game" },
    { "enUS", "English" },
    { "deDE", "Deutsch" },
    { "frFR", "Français" },
    { "esES", "Español" },
    { "itIT", "Italiano" },
    { "ptBR", "Português" },
    { "ruRU", "Русский" },
    { "koKR", "한국어" },
    { "zhCN", "简体中文" },
}
function ns:Language()
    local saved = ns.root and ns.root.language
    for _, def in ipairs(ns.languages) do
        if def[1] == saved then return saved end
    end
    return "auto"
end
function ns:LanguageName(code)
    for _, def in ipairs(ns.languages) do
        if def[1] == code then return (code == "auto") and ns:Tr(def[2]) or def[2] end
    end
    return tostring(code)
end
-- Returns true if the choice changed. Labels are written when each window is built, so a change
-- shows everywhere only after the interface reloads.
function ns:SetLanguage(code)
    if not ns.root then return false end
    local valid = false
    for _, def in ipairs(ns.languages) do if def[1] == code then valid = true end end
    if not valid or code == ns:Language() then return false end
    ns.root.language = (code ~= "auto") and code or nil
    ns:LoadLocale()
    return true
end
-- Only one language is ever in use, but the file holds them all. A little after login the tables for
-- the others are let go, which gives back their memory. If you then pick another language, the
-- change is saved and shows when the interface reloads (which is what the options ask for anyway).
function ns:TrimLocales()
    if ns.keepAllLocales then return 0 end
    local code = ns:Language()
    if code == "auto" then code = GetLocale and GetLocale() or "enUS" end
    local keep, dropped = ns.locales[code], 0
    for key, list in pairs(ns.locales) do
        if list ~= keep then ns.locales[key] = nil; dropped = dropped + 1 end
    end
    ns.localesTrimmed = true
    return dropped
end
function ns:LoadLocale()
    local code = ns:Language()
    if code == "auto" then code = GetLocale and GetLocale() or "enUS" end
    ns.activeLocale = code
    for k in pairs(ns.L) do rawset(ns.L, k, nil) end        -- start again from English
    ns:NeedLocale(code)
    local t = ns.locales[code]
    if type(t) == "table" then
        for k, v in pairs(t) do
            if type(k) == "string" and type(v) == "string" and v ~= "" then rawset(ns.L, k, v) end
        end
    end
    -- English and unavailable locales must restore the original binding labels too.
    ns:TranslateBindings()
    return code
end
-- The names in the game's Key Bindings window, in the chosen language. The English names are noted
-- the first time (one look through the globals), so a change of language starts from them again.
function ns:TranslateBindings()
    if not ns.bindingEnglish then
        ns.bindingEnglish = {}
        for k, v in pairs(_G) do
            if type(k) == "string" and type(v) == "string" and (k:find("^BINDING_NAME_FANTASYGLASSUI_") or k:find("^BINDING_NAME_CLICK FantasyGlassUI")) then
                ns.bindingEnglish[k] = v
            end
        end
    end
    for k, english in pairs(ns.bindingEnglish) do ns.GameGlobal(k, ns.L[english], "bindings") end
end

-- Looks (12.3) -------------------------------------------------------------------------------------
-- A look is a fixed palette of its own for one window, worn whatever the theme: everything under a
-- frame marked `frame.suiLook = "<name>"` is painted from ns.LOOKS[name] instead of the theme (only
-- the accent still comes from the theme, live), and lettered in Barlow where the language allows
-- (ns.LOOKFONT, worked out with the theme). The settings window wears "settings"; with a
-- high-contrast theme it wears that look's black-and-white version.
local function RGB(hex)
    return { tonumber(hex:sub(1, 2), 16) / 255, tonumber(hex:sub(3, 4), 16) / 255, tonumber(hex:sub(5, 6), 16) / 255 }
end
local function Look(t)
    local look = {}
    for role, hex in pairs(t) do look[role] = RGB(hex) end
    return look
end
ns.LOOKS = {
    settings = Look({
        window = "12141a", inset = "12141a",                                       -- the ground
        ["@bg"] = "181b22", bg = "181b22", bg2 = "181b22", bg3 = "181b22", bg4 = "181b22", card = "181b22",
        plate = "1e222b", plate2 = "1e222b", plateHover = "262b36", select = "1f232d",   -- buttons (and under the mouse), the selection
        field = "1a1d25",
        ["@border"] = "22262f", border = "22262f", rule = "22262f", trough = "22262f",
        ["@rim"] = "262b36", rim = "262b36",
        text = "e9ecf3", ["@btn"] = "e9ecf3", ["@light"] = "e9ecf3",
        dim = "9aa3b5", sub = "8b94a6", faint = "6f7889",
    }),
    settingsContrast = Look({
        window = "000000", inset = "000000",
        ["@bg"] = "000000", bg = "000000", bg2 = "000000", bg3 = "000000", bg4 = "000000", card = "000000",
        plate = "000000", plate2 = "000000", plateHover = "333333", select = "333333",
        field = "0a0a0a", trough = "0a0a0a",
        ["@border"] = "ffffff", border = "ffffff", rule = "ffffff",
        ["@rim"] = "ffffff", rim = "ffffff",
        text = "ffffff", ["@btn"] = "ffffff", ["@light"] = "ffffff",
        dim = "e6e6e6", sub = "e6e6e6", faint = "cccccc",
    }),
}
local CONTRAST_LOOK = { settings = "settingsContrast" }
-- (a switch's track while off)
ns.LOOKS.settings.track = RGB("2c313c")
ns.LOOKS.settingsContrast.track = RGB("333333")
local HIGH_CONTRAST = { CONTRAST = true, FCONTRAST = true, C_CONTRAST = true }
function ns:IsHighContrast()
    local key = ns.db and ns.db.theme or ""
    local list = ns.CONTRAST_THEMES                         -- (Access.lua's list, when it is there, so a new family's is not missed)
    if type(list) == "table" then
        for _, v in pairs(list) do if v == key then return true end end
    end
    return HIGH_CONTRAST[key] or false
end
-- Which look an object is under: the name, or false. Found once per object (walking up its
-- parents) and kept, so painting again costs nothing. A frame marked after things under it were
-- painted is marked with ns:SetLook: the next repaint then looks again for every object, once per
-- frame for the whole repaint; otherwise a repaint uses what is kept, as it is called often.
local lookKey = setmetatable({}, { __mode = "k" })
local walked = {}
local lookGen, paintedGen = 0, 0
-- (14.0) The frames a look was looked for through: a look set on one of these makes what is kept stale; a look
-- set on a frame nothing was looked for under yet (a window being built) keeps it, so building stays quick.
local lookedThrough = setmetatable({}, { __mode = "k" })
local function ForgetLooks(frame)
    lookGen = lookGen + 1
    if not lookedThrough[frame] then return end
    for k in pairs(lookKey) do lookKey[k] = nil end
    for k in pairs(lookedThrough) do lookedThrough[k] = nil end
end
-- (14.0, light themes) A frame with a name that is not ours belongs to the game (or to another add-on): its
-- words are the game's white and gold, so everything under it wears the "game" look (LightPanels.lua).
local OURS, NOT_GAME = "FantasyGlass", { UIParent = true, WorldFrame = true }
local function GameNamed(f)
    local n = ns.SafeName(f)                        -- (14.5: a name the game hides in an encounter is no name here)
    return n ~= nil and not NOT_GAME[n] and n:sub(1, #OURS) ~= OURS
end
local function FindLook(obj, memo, kept)
    local f, key, n, gi = obj, false, 0, nil
    for _ = 0, 30 do
        if type(f) ~= "table" then break end
        lookedThrough[f] = true
        local mark = rawget(f, "suiLook")
        if mark then key = mark break end
        if kept and f ~= obj then                           -- (14.0) a frame further up whose look is kept: its look is
            local k = kept[f]                               -- this one's too (a "game" there is the game's either way)
            if k ~= nil then key = k break end
        end
        if memo then
            local m = memo[f]
            if m ~= nil then key = m break end
            n = n + 1; walked[n] = f
        end
        if not gi and GameNamed(f) then gi = n end          -- (the first of the game's frames on the way up: its place)
        local get = f.GetParent
        if not get then break end
        local ok, p = pcall(get, f)                         -- (a forbidden frame up the line: stop there)
        if not ok or p == f then break end
        f = p
    end
    local found = key or (gi and "game") or false           -- (a window's own look further up still wins)
    for i = 1, n do memo[walked[i]] = (gi and i <= gi) and found or key; walked[i] = nil end
    return found
end
-- (14.0) The kept look of an object, found once: building a window of many rows walks each row's parents once.
local function KeptLook(obj)
    local key = lookKey[obj]
    if key == nil then key = FindLook(obj, nil, lookKey); lookKey[obj] = key end
    return key
end
-- (14.0) Is this under one of the game's windows (a name not ours, or marked as the game's)?
function ns.UnderGameFrame(obj)
    if type(obj) ~= "table" then return false end
    local ok, key = pcall(FindLook, obj)
    return ok and key == "game"
end
function ns:SetLook(frame, name)
    if type(frame) ~= "table" then return end
    if rawget(frame, "suiLook") == (name or nil) then return end   -- (the same look: nothing kept changes)
    frame.suiLook = name or nil
    ForgetLooks(frame)                                        -- (14.0) children under it are found again too
end
function ns:LookOf(obj)
    if type(obj) ~= "table" then return nil end
    local key = KeptLook(obj)
    if not key or key == "game" then return nil end           -- (the game's windows: ns:GameShadeOf)
    if CONTRAST_LOOK[key] and ns:IsHighContrast() then key = CONTRAST_LOOK[key] end
    return ns.LOOKS[key]
end
-- (14.0) Under a light theme, the dark palette an object under one of the game's windows is painted from
-- (ns.gameLook, LightPanels.lua); nil on a dark theme, or for the add-on's own frames.
function ns:GameShadeOf(obj)
    local pal = ns.gameLook
    if not pal or type(obj) ~= "table" then return nil end
    local key = KeptLook(obj)
    return key == "game" and pal or nil
end
-- (14.0) Mark a frame of the game's that has no name as the game's (its panel then stays dark on a light theme).
function ns:MarkGameFrame(frame)
    if type(frame) ~= "table" or rawget(frame, "suiLook") then return end
    frame.suiLook = "game"
    ForgetLooks(frame)                                        -- (14.0) children under it are found again too
end
-- (14.0) Under a look of its own (the settings window's), not one that only lends a theme's colors to a window
-- (ThemeAccentRoles.lua): such a window keeps the theme's buttons, switches and lettering.
function ns:InLook(obj)
    local look = ns:LookOf(obj)
    return look ~= nil and not look.palette
end
-- The face and outline for a font string: a language's own face first, then the look's, then the theme's.
local function FaceOf(fs, title)
    local fixed = rawget(fs, "suiFixedFont")
    if fixed then return fixed, ns.FONTFLAGS end
    if ns.NUMFONT and rawget(fs, "suiNumber") then return ns.NUMFONT, ns.FONTFLAGS end      -- (14.0, theme idea 72)
    local part = ns.FontPartFace and ns.FontPartFace(fs, title)                            -- (15.0, idea 126) the frames' own lettering
    if part then return part, ns.FONTFLAGS end
    if ns.LOOKFONT and ns:InLook(fs) then return (title and ns.LOOKTITLEFONT or ns.LOOKFONT), ns.LOOKFLAGS or ns.FONTFLAGS end
    return (title and ns.TITLEFONT or ns.FONT), ns.FONTFLAGS
end

local fonts = setmetatable({}, { __mode = "k" })
local fontShadow = setmetatable({}, { __mode = "k" })      -- (14.0) the shadow ns:Font gave each, so a theme change can follow it
function ns:Font(fs, size, title)
    if not fs or not fs.SetFont then return end
    local e = fonts[fs]
    if e then e[1], e[2] = size, title else fonts[fs] = { size, title } end
    if rawget(fs, "suiFamily") then return end              -- (a language name drawn with the game's font family)
    local face, flags = FaceOf(fs, title)
    if rawget(fs, "suiHalo") and not (type(flags) == "string" and flags:find("OUTLINE")) then      -- (14.5) words on a pale fill: an outline (AccessMore145.lua)
        flags = (type(flags) == "string" and flags ~= "") and (flags .. ",OUTLINE") or "OUTLINE"
    end
    fs:SetFont(face, size * (ns.fontScale or 1), flags)
    if fs.SetSpacing and ns.LineGap then                       -- (15.0, idea 150) more space between lines (dyslexiaSpacing)
        local gap = ns.LineGap(size)
        if rawget(fs, "suiGap") ~= gap then pcall(fs.SetSpacing, fs, gap or 0); rawset(fs, "suiGap", gap) end
    end
    if title and ns.HeadingCapsHook then ns.HeadingCapsHook(fs) end      -- (14.0) headings in capitals (headingCaps, ThemeLooks.lua)
    if fs.SetShadowOffset then
        local r, g, b, a, x, y = 0, 0, 0, 0.9, 1, -1
        if ns.ShadowFor then r, g, b, a, x, y = ns.ShadowFor(fs)              -- (14.0) a light theme: a pale shadow under dark words
        elseif ns.TextShadow then r, g, b, a, x, y = ns.TextShadow() end      -- (14.0) the family's own shadow
        fs:SetShadowOffset(x, y)
        fs:SetShadowColor(r, g, b, a)
        fontShadow[fs] = { r, g, b, a }
    end
end

-- (14.0) The shadow ns:Font gave a font string, worked out again for its words' color now (ns.ShadowFor: on
-- a light theme, pale under the add-on's dark words). A shadow a caller chose since is left alone.
local function NearV(x, y) return type(x) == "number" and not ns:IsSecret(x) and math.abs(x - y) < 0.01 end
function ns.FollowShadow(fs)
    local was = fontShadow[fs]
    if not (was and ns.ShadowFor and fs.GetShadowColor and fs.SetShadowColor) then return end
    local ok, r, g, b, a = pcall(fs.GetShadowColor, fs)
    if not (ok and NearV(r, was[1]) and NearV(g, was[2]) and NearV(b, was[3]) and NearV(a, was[4])) then return end
    local nr, ng, nb, na = ns.ShadowFor(fs)
    if pcall(fs.SetShadowColor, fs, nr, ng, nb, na) then was[1], was[2], was[3], was[4] = nr, ng, nb, na end
end
-- (14.0, theme idea 72) a font string (or font) that shows numbers: with themeNumbers on, the theme's number face
function ns:NumberFont(fs)
    if type(fs) ~= "table" or not fs.SetFont then return end
    rawset(fs, "suiNumber", true)
    local e = fonts[fs]
    if e then ns:Font(fs, e[1], e[2]) end
end

-- (14.5) A font string drawn again with the size and face ns:Font gave it (after a change to its marks, suiHalo).
function ns.Refont(fs)
    local e = type(fs) == "table" and fonts[fs]
    if e then ns:Font(fs, e[1], e[2]) end
end

-- A language's own name needs a face that has its letters: the add-on's lettering has none for
-- Korean or Chinese. Those names use the game's own font family, which carries a face for every
-- alphabet (as players' names in chat do), so they read on any client; the file names below are
-- the fallback for a client without font families. Text in the chosen language is handled when
-- the theme is applied; this is for the names in the language lists.
ns.LANGUAGE_FONTS = { koKR = "Fonts\\2002.TTF", zhCN = "Fonts\\ARKai_T.ttf", zhTW = "Fonts\\bLEI00D.ttf" }
-- (defined after ns:Font and its table of fonts, which it uses)
function ns:LanguageFont(fs, code)
    if type(fs) ~= "table" or not fs.SetFont then return end
    local e = fonts[fs]
    if not ns.LANGUAGE_FONTS[code] then
        fs.suiFamily, fs.suiFixedFont = nil, nil
        ns:Font(fs, e and e[1] or 12, e and e[2])
        return
    end
    local family = _G.GameFontHighlight
    if type(family) == "table" and fs.SetFontObject and pcall(fs.SetFontObject, fs, family) then
        fs.suiFamily = true                                  -- (left as the family: setting one file would lose the other alphabets)
        return
    end
    fs.suiFixedFont = ns.LANGUAGE_FONTS[code]
    ns:Font(fs, e and e[1] or 12, e and e[2])
end
-- Make a Blizzard frame/texture invisible WITHOUT hooking or hiding it.
-- Hooks on the game's own frame methods taint its code (blocked actions in combat),
-- so we only set alpha and quietly re-assert it once a second.
local kept, trees, strict = {}, {}, {}

function ns:Kill(obj, everyFrame)
    if type(obj) ~= "table" or obj.suiKilled or not obj.SetAlpha then return end
    obj.suiKilled = true
    pcall(obj.SetAlpha, obj, 0)
    if obj.EnableMouse and not (obj.IsProtected and obj:IsProtected()) then
        pcall(obj.EnableMouse, obj, false)
    end
    if everyFrame then strict[#strict + 1] = obj else kept[#kept + 1] = obj end
end

-- Kill a whole frame tree and stop anything inside it taking clicks.
function ns:Silence(frame)
    if type(frame) ~= "table" then return end
    ns:Kill(frame)
    for _, f in ipairs(trees) do if f == frame then return end end     -- already being watched
    trees[#trees + 1] = frame
end

function ns:Unkill(obj)
    if type(obj) ~= "table" then return end
    for i = #kept, 1, -1 do if kept[i] == obj then table.remove(kept, i) end end
    for i = #trees, 1, -1 do if trees[i] == obj then table.remove(trees, i) end end
    for i = #strict, 1, -1 do if strict[i] == obj then table.remove(strict, i) end end
    obj.suiKilled = nil
    pcall(obj.SetAlpha, obj, 1)
end

-- what we switched off under each silenced root, so it can be given back
local muted = setmetatable({}, { __mode = "k" })
local hidden = setmetatable({}, { __mode = "k" })

local MuteTree
-- (the children are walked straight off the call's results: this runs every second, so no table is
-- made for them)
local function MuteKids(depth, root, ...)
    for i = 1, select("#", ...) do MuteTree((select(i, ...)), depth, root) end
end
function MuteTree(f, depth, root)
    if depth > 5 or type(f) ~= "table" or not f.GetChildren then return end
    if f.IsForbidden and f:IsForbidden() then return end
    if f.IsProtected and f:IsProtected() then
        -- Invisible secure buttons must not stay clickable. They are only made deaf to the mouse
        -- (out of combat), never hidden: hiding one of the game's buttons runs the game's own code
        -- for it from here, and that leaves the game's bars "touched by an add-on", so that later,
        -- in a fight, the game is refused when it moves or shows them ("Interface action failed").
        if f ~= root and not InCombatLockdown() and f.IsMouseEnabled and f:IsMouseEnabled() then
            f:EnableMouse(false)
            muted[root] = muted[root] or {}
            muted[root][f] = true
        end
    elseif f.IsMouseEnabled and f:IsMouseEnabled() then
        f:EnableMouse(false)
        muted[root] = muted[root] or {}
        muted[root][f] = true
    end
    MuteKids(depth + 1, root, f:GetChildren())
end

-- Undo ns:Silence: visible and clickable again.
function ns:Unsilence(frame)
    if type(frame) ~= "table" then return end
    ns:Unkill(frame)
    if not InCombatLockdown() then
        for f in pairs(muted[frame] or {}) do pcall(f.EnableMouse, f, true) end
        for f in pairs(hidden[frame] or {}) do pcall(f.Show, f) end
    end
    muted[frame], hidden[frame] = nil, nil
end

local function KeepClear(obj)
    if obj:GetAlpha() ~= 0 then obj:SetAlpha(0) end
end
local keeper = CreateFrame("Frame")
-- (11.14.1) The every-frame list is walked without a protected call per object: one call covers the
-- walk, and if an object fails, the walk goes on after it the same frame.
local function ClearStrict(from)
    for i = from, #strict do
        local o = strict[i]
        if o:GetAlpha() ~= 0 then o:SetAlpha(0) end
    end
end
local function ClearStrictSafe()
    local from = 1
    while from <= #strict do
        local ok = pcall(ClearStrict, from)
        if ok then return end
        -- find the one that failed and step past it
        local bad = from
        for i = from, #strict do
            if not pcall(KeepClear, strict[i]) then bad = i break end
        end
        from = bad + 1
    end
end
-- (13.5.9) the once-a-second part is timed by /fgui perf ("Hidden game frames"), so its cost shows
local keepSlow = ns:Throttle("Hidden game frames", 1, function()
    for i = 1, #kept do pcall(KeepClear, kept[i]) end
    for _, f in ipairs(trees) do
        if f.IsVisible and f:IsVisible() then pcall(MuteTree, f, 0, f) end      -- hidden frames can't be clicked anyway
    end
end)
keeper:SetScript("OnUpdate", function(self, e)
    if #strict > 0 then ClearStrictSafe() end
    keepSlow(self, e)
end)

-- Live colors ---------------------------------------------------------------------------------------
-- ns:Paint(obj, "SetVertexColor", "bg", 0.9) sets a themed color AND remembers it, so a theme or
-- accent change can repaint everything on the spot. Roles starting with "@" read the theme table
-- directly ("@accent", "@border", "@bg", "@btn", "@light", "@rim"); the rest are palette roles.
local painted = setmetatable({}, { __mode = "k" })
local DIRECT = { ["@second"] = "second", ["@accent2"] = "accent2", ["@accent"] = "accent", ["@border"] = "border", ["@bg"] = "bg", ["@btn"] = "btn", ["@light"] = "light", ["@rim"] = "rim" }
-- (14.0) Starcut's own colors, worked out from the theme (ns.StarcutLive, below): the rim round a bar or a
-- button, the ring round a diamond, its inner shadow and its highlight. Each carries its own strength, and
-- the alpha asked for is a share of that.
local SC_ROLE = { ["@scRim"] = "rim", ["@scRing"] = "ring", ["@scShade"] = "shade", ["@scShine"] = "shine" }
-- (14.0) Starcut's colors for the game's windows under a light theme: from their dark palette, kept until it or the accent changes.
local gameSc, gameScSig = {}, {}
local GAME_PANES = { bg = true, bg2 = true, bg3 = true, bg4 = true }
local function GameStarcut(game)
    local a = ns.theme.accent
    local vision = ns.ColorVision and ns:ColorVision() or false
    local sig = gameScSig
    local design = ns.StarcutDesignNow and ns.StarcutDesignNow() or "LEGACY"
    if gameSc.rim and sig[1] == game and sig[2] == a[1] and sig[3] == a[2] and sig[4] == a[3] and sig[5] == vision and sig[6] == ns.style and sig[7] == design then return gameSc end
    sig[1], sig[2], sig[3], sig[4], sig[5], sig[6] = game, a[1], a[2], a[3], vision, ns.style
    sig[7] = design
    return ns.StarcutPalette(ns.style, rawget(game, "bg"), rawget(game, "border"), rawget(game, "@light"), a, vision or nil, false, gameSc, design)
end

-- With `obj`, an object under a look takes the look's color for any role the look holds.
function ns:Role(role, alpha, obj)
    if role == "@castAccent" or role == "@castAccent2" then
        local r,g,b = self:Role(role == "@castAccent" and "@accent" or "@accent2", nil, obj)
        if ns.CastReadableColor then r,g,b = ns.CastReadableColor(r,g,b) end
        if alpha ~= nil then return r,g,b,alpha end
        return r,g,b
    end
    if obj ~= nil then
        local look = ns:LookOf(obj)
        local c = look and (look[role] or ((role == "@scRim" or role == "@scRing") and look["@rim"]))   -- (in a look: its own rim)
        if c then
            if alpha ~= nil and look.palette then                -- (14.0: a theme lent to a window is see-through as the theme is)
                if role == "window" then alpha = alpha * (ns.windowAlpha or 1) elseif role:find("^bg%d?$") then alpha = alpha * (ns.panelAlpha or 1) end
            end
            if alpha ~= nil then return c[1], c[2], c[3], alpha end
            return c[1], c[2], c[3]
        end
        local game = ns.gameLook and ns:GameShadeOf(obj)          -- (14.0) a game window on a light theme: its dark palette
        local sc = game and SC_ROLE[role]
        if sc then                                               -- (and Starcut's colors worked out for that dark panel)
            local p = GameStarcut(game)[sc]
            return p[1], p[2], p[3], math.min(1, (alpha or 1) * p[4] * (ns.StarcutShare and ns.StarcutShare(sc) or 1))
        end
        local g = game and game[role]
        if g then
            if alpha ~= nil then                                 -- (see-through as ns:T makes the theme's panes)
                if GAME_PANES[role] then alpha = alpha * (ns.panelAlpha or 1) elseif role == "window" then alpha = alpha * (ns.windowAlpha or 1) end
                return g[1], g[2], g[3], alpha
            end
            return g[1], g[2], g[3]
        end
    end
    if role == "@accentText" then                                -- (15.5) the accent as words, readable on a pale pane (FinishPolish155.lua)
        if ns.AccentTextRole155 then return ns.AccentTextRole155(obj, alpha) end
        role = "@accent"
    end
    local part = SC_ROLE[role]
    if part then
        local c = ns.StarcutLive()[part]
        return c[1], c[2], c[3], math.min(1, (alpha or 1) * c[4] * (ns.StarcutShare and ns.StarcutShare(part) or 1))   -- (14.0: times the Strength setting)
    end
    local key = DIRECT[role]
    if key then
        local c = ns.theme[key]
        if alpha ~= nil then return c[1], c[2], c[3], alpha end
        return c[1], c[2], c[3]
    end
    return ns:T(role, alpha)
end

function ns:Paint(obj, method, role, alpha)
    if type(obj) ~= "table" then return end
    local fn = obj[method]
    if not fn then return end
    local list = painted[obj]
    if not list then list = {}; painted[obj] = list end
    local e = list[method]
    if e then e[1], e[2] = role, alpha else list[method] = { role, alpha } end
    fn(obj, ns:Role(role, alpha, obj))
    if method == "SetTextColor" and ns.themeLight then ns.FollowShadow(obj) end      -- (14.0) dark words on a light theme: a pale shadow
end

-- Stop re-applying a remembered color (the object is about to take one of its own).
function ns:Unpaint(obj, method)
    local list = type(obj) == "table" and painted[obj]
    if list then list[method] = nil end
end

local themeHooks = {}
function ns:OnTheme(fn) return ns:TrackFeatureHook(themeHooks, fn) end

-- Re-apply every remembered color and font, then let modules refresh what they draw themselves.
function ns:Repaint()
    local started = ns.VisualProfileBegin and ns.VisualProfileBegin()
    local memo = (paintedGen ~= lookGen) and {} or nil      -- (a look was set since: each frame's found again, once)
    paintedGen = lookGen
    -- Snapshot both registries before callbacks: setters and fit hooks can register
    -- additional objects, which are painted on registration and revisited next time.
    local paintTargets, fontTargets = {}, {}
    for obj in pairs(painted) do paintTargets[#paintTargets + 1] = obj end
    for fs in pairs(fonts) do fontTargets[#fontTargets + 1] = fs end
    for _, obj in ipairs(paintTargets) do
        local list = painted[obj]
        if list then
        if memo then lookKey[obj] = FindLook(obj, memo) end
        local methods = {}
        for method in pairs(list) do methods[#methods + 1] = method end
        for _, method in ipairs(methods) do
            local e, fn = list[method], obj[method]
            if e and fn then pcall(fn, obj, ns:Role(e[1], e[2], obj)) end
        end
        end
    end
    -- (14.0) the lettering's shadow follows the theme, where it is still the one ns:Font gave (a caller's own is kept)
    local sr, sg, sb, sa = 0, 0, 0, 0.9
    if ns.TextShadow then sr, sg, sb, sa = ns.TextShadow() end
    local function Near(x, y) return type(x) == "number" and not ns:IsSecret(x) and math.abs(x - y) < 0.01 end
    for _, fs in ipairs(fontTargets) do
        local e = fonts[fs]
        if e then
        local was = fontShadow[fs]
        if was and fs.GetShadowColor and fs.SetShadowColor then
            local ok, r, g, b, a = pcall(fs.GetShadowColor, fs)
            if ok and Near(r, was[1]) and Near(g, was[2]) and Near(b, was[3]) and Near(a, was[4]) then
                if memo then lookKey[fs] = FindLook(fs, memo) end
                if ns.ShadowFor then sr, sg, sb, sa = ns.ShadowFor(fs) end       -- (14.0) pale on a light theme's own panes
                pcall(fs.SetShadowColor, fs, sr, sg, sb, sa)
                was[1], was[2], was[3], was[4] = sr, sg, sb, sa
            end
        end
        if memo then lookKey[fs] = FindLook(fs, memo) end
        if not rawget(fs, "suiFamily") then
            local face, flags = FaceOf(fs, e[2])
            local size = e[1] * (ns.fontScale or 1)
            local ok, oldFace, oldSize, oldFlags = pcall(function() return fs:GetFont() end)
            if not ok or ns:IsSecret(oldFace) or ns:IsSecret(oldSize) or ns:IsSecret(oldFlags)
                or oldFace ~= face or not Near(oldSize, size) or (oldFlags or "") ~= (flags or "") then
                pcall(fs.SetFont, fs, face, size, flags)
            end
        end
        if fs.SetSpacing and ns.LineGap then                  -- (15.0, idea 150) the space between lines follows too
            local gap = ns.LineGap(e[1])
            if rawget(fs, "suiGap") ~= gap then pcall(fs.SetSpacing, fs, gap or 0); rawset(fs, "suiGap", gap) end
        end
        local fit = rawget(fs, "suiFit")
        if fit then pcall(fit) end                               -- (a button's label: fitted again at the new size)
        end
    end
    for _, fn in ipairs(themeHooks) do pcall(fn) end
    if started and ns.VisualProfileEnd then ns.VisualProfileEnd("Theme repaint", started) end
end

-- Four thin textures forming a rectangle outline; inset < 0 draws outside the frame.
function ns:Outline(frame, inset, r, g, b, a, layer)
    local function line()
        local t = frame:CreateTexture(nil, layer or "BORDER")
        t:SetTexture(ns.FLAT)
        t:SetVertexColor(r, g, b, a or 1)
        t.sui = true
        return t
    end
    local top, bottom, left, right = line(), line(), line(), line()
    top:SetHeight(1);    top:SetPoint("TOPLEFT", inset, -inset);       top:SetPoint("TOPRIGHT", -inset, -inset)
    bottom:SetHeight(1); bottom:SetPoint("BOTTOMLEFT", inset, inset);  bottom:SetPoint("BOTTOMRIGHT", -inset, inset)
    left:SetWidth(1);    left:SetPoint("TOPLEFT", inset, -inset);      left:SetPoint("BOTTOMLEFT", inset, inset)
    right:SetWidth(1);   right:SetPoint("TOPRIGHT", -inset, -inset);   right:SetPoint("BOTTOMRIGHT", -inset, inset)
    local lines = { top, bottom, left, right }
    function lines:SetColor(cr, cg, cb, ca)
        for i = 1, 4 do self[i]:SetVertexColor(cr, cg, cb, ca or 1) end
    end
    return lines
end

-- Panel art painted straight onto a frame's own background layer (fill + rim + the full dressing).
-- Unlike a backdrop child frame this can never end up drawn over the frame's text.
function ns:PaintPanel(frame, alpha, plain)
    if type(frame) ~= "table" or frame.suiPainted or not frame.CreateTexture then return end
    frame.suiPainted = true
    frame.suiNoRound = true              -- a game frame: never swap out its own methods for rounded art
    ns:MarkGameFrame(frame)              -- (14.0) and so it keeps a dark panel on a light theme
    -- Some of the game's frames carry a CreateTexture that gives nothing back (seen on one of the
    -- pop-up menu frames). Such a frame can't be painted; it is left as the game draws it. It stays
    -- marked as done above, so it is not tried again every time the menu opens.
    local ok, fill = pcall(frame.CreateTexture, frame, nil, "BACKGROUND", nil, -8)
    if not ok or type(fill) ~= "table" or not fill.SetAllPoints then return nil end
    fill:SetAllPoints()
    fill:SetTexture(ns.FLAT)
    ns:Paint(fill, "SetVertexColor", "window", alpha or 0.97)
    fill.sui = true
    fill.ignoreInLayout = true                                       -- (14.5: never counted when the game sizes the box)
    frame.suiFill = fill
    local er, eg, eb = ns:Role("@border", nil, frame)                -- (14.0: the game's own rim on a light theme)
    frame.suiRim = ns:Outline(frame, 0, er, eg, eb, 1, "BACKGROUND")
    for i = 1, 4 do if type(frame.suiRim[i]) == "table" then frame.suiRim[i].ignoreInLayout = true end end
    ns:Dress(frame, plain)
    return fill
end

-- Celestial (11.11): a four-pointed star, glowing in the accent, centred on `point` of `anchor`.
function ns:Sparkle(host, anchor, point, size, x, y, alpha)
    local t = host:CreateTexture(nil, "OVERLAY")
    t:SetTexture(ns.MEDIA .. "sparkle.tga")
    t:SetSize(size, size)
    t:SetPoint("CENTER", anchor, point, x or 0, y or 0)
    if t.SetBlendMode then t:SetBlendMode("ADD") end
    ns:Paint(t, "SetVertexColor", "@accent", alpha or 1)
    t.sui = true
    return t
end
-- An action button lit from inside, for the Celestial family: a soft glow just inside its edge.
function ns:CelestialButtonEdge(btn)
    if ns.style ~= "CELESTIAL" or type(btn) ~= "table" or not btn.CreateTexture or rawget(btn, "suiStarEdge") then return end
    local t = btn:CreateTexture(nil, "OVERLAY", nil, 6)
    t:SetTexture(ns.MEDIA .. "button_celestial.tga")
    t:SetAllPoints()
    if t.SetBlendMode then t:SetBlendMode("ADD") end
    ns:Paint(t, "SetVertexColor", "@accent", 0.55)
    t.sui = true
    btn.suiStarEdge = t
    return t
end

-- 14.0 (theme overhaul, idea 12): each Fantasy theme's corner piece, by its material. Others keep the gold bracket.
local CORNER_ART = {
    rivet   = { "FORGE", "STEEL", "TITAN", "MOLTEN", "ASHEN", "ONYX", "DARK", "BLOOD", "IRONFORGE", "BLACKROCK", "MOLTENCORE", "ALLIANCE", "HORDE", "HUMAN", "DWARF", "ORC", "DEADMINES", "STRATHOLME", "GNOMEREGAN", "MARBLEHALL" },
    leaf    = { "FOREST", "DREAM", "JUNGLE", "VERDIGRIS", "OAK", "AUTUMN", "FEL", "PLAGUE", "UNGORO", "STRANGLETHORN", "ZULGURUB", "COSY", "TAUREN", "WESTFALL", "HINTERLANDS", "BIRCHWOOD" },
    crystal = { "COLD", "TUNDRA", "FROSTFIRE", "MOON", "STARLIGHT", "ABYSS", "STORMCALLER", "TIDAL", "ULDAMAN" },
    rune    = { "ARCANE", "SHADOW", "NETHER", "TWILIGHT", "ROYAL", "DRAGONSCALE", "ONYXIA", "AHNQIRAJ", "LIBRARY", "TROLL", "SCARLETMON", "SCHOLOMANCE", "PARCHMENT" },
}
local cornerOf = {}
for art, keys in pairs(CORNER_ART) do for _, k in ipairs(keys) do cornerOf[k] = art end end
function ns.CornerArt(key)
    key = key or (ns.db and ns.db.theme)
    local sig = ns.SignatureTheme and ns.SignatureTheme(key)
    local art = (sig and sig.corner) or (key and cornerOf[key])
    local asset = ns.SignatureTexturePath and ns.SignatureTexturePath(key, "corner", "windows")
    if asset then return ns.MEDIA .. "starcut\\" .. asset .. ".tga", art end
    return ns.MEDIA .. (art and ("corner_" .. art) or "corner") .. ".tga", art
end
local cornerTex = setmetatable({}, { __mode = "k" })
-- 14.0 (idea 11): each Fantasy theme's material, the grain under its panels (all the same brightness, so the
-- theme's grain strength holds). Leather (panel.tga) for the rest.
local MATERIAL = {
    wood   = { "OAK", "ROSEWOOD", "AUTUMN", "LIBRARY", "COSY", "TAUREN", "WESTFALL", "DEADMINES", "BIRCHWOOD", "WARMLIGHT" },
    stone  = { "SAND", "ASHEN", "DARK", "ONYX", "BLACKROCK", "MOLTENCORE", "ONYXIA", "TANARIS", "AHNQIRAJ", "ZULGURUB", "HUMAN", "DWARF", "ORC", "SCARLETMON", "STRATHOLME", "ULDAMAN", "MARBLEHALL" },
    metal  = { "FORGE", "STEEL", "TITAN", "MOLTEN", "LIGHTFORGED", "BLOOD", "VERDIGRIS", "IRONFORGE", "ALLIANCE", "HORDE", "GNOMEREGAN" },
    bark   = { "FOREST", "DREAM", "JUNGLE", "FEL", "UNGORO", "STRANGLETHORN", "TROLL", "HINTERLANDS" },
    vellum = { "BONE", "SUNWELL", "SCHOLOMANCE", "PARCHMENT" },
}
local materialOf = {}
for m, keys in pairs(MATERIAL) do for _, k in ipairs(keys) do materialOf[k] = m end end
function ns.MaterialArt(key)
    key = key or (ns.db and ns.db.theme)
    local sig = ns.SignatureTheme and ns.SignatureTheme(key)
    local m = (sig and sig.material) or (key and materialOf[key])
    local asset = ns.SignatureTexturePath and ns.SignatureTexturePath(key, "panel", "windows")
    if asset then return ns.MEDIA .. "starcut\\" .. asset .. ".tga", m or "leather" end
    return ns.MEDIA .. (m and ("panel_" .. m) or "panel") .. ".tga", m or "leather"
end
local materialTex = setmetatable({}, { __mode = "k" })
function ns.SetMaterial(tex)
    local file = ns.MaterialArt()
    if not pcall(tex.SetTexture, tex, file, "REPEAT", "REPEAT") then tex:SetTexture(file) end
end     -- every corner piece made, so a theme switch can redraw it
function ns:Corners(host, anchor, size, offset)
    if ns.style == "GLASS" then return end          -- glass has no ornament
    if ns.style == "CELESTIAL" then return end     -- (Celestial's panels carry their own small star, at the top)
    local a = ns.theme.accent
    size, offset = size or 18, offset or 1
    local coords = {
        TOPLEFT     = { 0, 1, 0, 1,  offset, -offset },
        TOPRIGHT    = { 1, 0, 0, 1, -offset, -offset },
        BOTTOMLEFT  = { 0, 1, 1, 0,  offset,  offset },
        BOTTOMRIGHT = { 1, 0, 1, 0, -offset,  offset },
    }
    local made = {}
    for point, c in pairs(coords) do
        local t = host:CreateTexture(nil, "OVERLAY")
        made[#made + 1] = t
        t:SetTexture((ns.CornerArt()))
        cornerTex[t] = true
        t:SetTexCoord(c[1], c[2], c[3], c[4])
        t:SetSize(size, size)
        t:SetPoint(point, anchor, point, c[5], c[6])
        ns:Paint(t, "SetVertexColor", "@accent", 1)
        t.sui = true
    end
    return made                                         -- (so a frame can put them away: Starcut)
end
ns:OnTheme(function()
    local file = ns.CornerArt()
    for t in pairs(cornerTex) do t:SetTexture(file) end
    local gt = ns.theme.grain
    for t in pairs(materialTex) do
        ns.SetMaterial(t)
        if gt then t:SetVertexColor(gt[1], gt[2], gt[3], gt[4] or 0.3) end
    end
end)

-- Existing divider handles follow Signature mode/theme; no new animation or polling.
local signatureDividers = setmetatable({}, { __mode = "k" })
local function SignatureDivider(t, fallback)
    local art = ns.SignatureTexturePath and ns.SignatureTexturePath(ns.db and ns.db.theme, "divider", "windows")
    local file = art and (ns.MEDIA .. "starcut\\" .. art .. ".tga") or fallback
    if t.scDividerArt ~= file then t:SetTexture(file); t.scDividerArt = file end
    if t.suiStar then
        t.scDividerOwnMotif = art ~= nil
        local show = not t.scDividerOwnMotif and t:IsShown()
        if show and not t.scDividerBreathe and ns.SkyBreathe then
            t.scDividerBreathe = true
            ns.SkyBreathe(t.suiStar, 0.6, 1, 3.4)
        end
        if t.suiStar:IsShown() ~= show then t.suiStar:SetShown(show) end
    end
end
function ns.RefreshSignatureDividers()
    for t, fallback in pairs(signatureDividers) do SignatureDivider(t, fallback) end
end
ns:OnTheme(ns.RefreshSignatureDividers)
-- A jewelled divider line, tinted with the accent (14.0: the second accent with that switch).
function ns:Divider(parent, height)
    local a = ns.theme.accent
    local t = parent:CreateTexture(nil, "ARTWORK")
    if ns.style == "GLASS" then                     -- a line of light that fades out at both ends
        t:SetTexture(ns.MEDIA .. "line.tga")
        t:SetHeight(5)
        ns:Paint(t, "SetVertexColor", "@second", 1)
    elseif ns.style == "CELESTIAL" then             -- a fine line of light with a star at its middle
        t:SetTexture(ns.MEDIA .. "line.tga")
        t:SetHeight(5)
        if t.SetBlendMode then t:SetBlendMode("ADD") end
        ns:Paint(t, "SetVertexColor", "@second", 0.85)
        local star = parent:CreateTexture(nil, "OVERLAY")
        star:SetTexture(ns.MEDIA .. "sparkle.tga")
        star:SetSize(22, 22)
        star:SetPoint("CENTER", t, "CENTER", 0, 0)
        if star.SetBlendMode then star:SetBlendMode("ADD") end
        ns:Paint(star, "SetVertexColor", "@second", 1)
        star.sui = true
        t.suiStar = star
        hooksecurefunc(t, "Hide", function() star:Hide() end)       -- (the star goes and comes with its line)
        hooksecurefunc(t, "Show", function() if signatureDividers[t] then SignatureDivider(t, signatureDividers[t]) end end)
    else
        t:SetTexture(ns.MEDIA .. "divider.tga")
        t:SetHeight(height or 12)
        ns:Paint(t, "SetVertexColor", "@second", 0.9)
    end
    local fallback = ns.MEDIA .. ((ns.style == "GLASS" or ns.style == "CELESTIAL") and "line.tga" or "divider.tga")
    signatureDividers[t] = fallback
    SignatureDivider(t, fallback)
    return t
end

-- The Fantasy Glass UI panel look: leather grain, warm top light, dark outer rim, inner gold hairline
-- and corner filigree. plain = true leaves the corners off (thin strips and resizing panels).
-- Soft drop shadow around a frame: gradient strips along the edges, a rounded falloff in the corners.
local shadows = setmetatable({}, { __mode = "k" })
function ns:Shadow(frame, size, strength)
    if not (CreateColor and frame.CreateTexture) then return end
    size, strength = size or 8, strength or 0.4
    local function strip()
        local t = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
        t:SetTexture(ns.FLAT)
        t.sui = true
        return t
    end
    local tr, tg, tb = 0, 0, 0
    if ns.ShadowTint then tr, tg, tb = ns.ShadowTint() end             -- (14.0) the theme's own dark, not plain black
    local dark, clear = CreateColor(tr, tg, tb, strength), CreateColor(tr, tg, tb, 0)
    local top, bottom, left, right = strip(), strip(), strip(), strip()
    if not top.SetGradient then return end
    top:SetPoint("BOTTOMLEFT", frame, "TOPLEFT", 0, 0);        top:SetPoint("BOTTOMRIGHT", frame, "TOPRIGHT", 0, 0);       top:SetHeight(size)
    bottom:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 0, 0);     bottom:SetPoint("TOPRIGHT", frame, "BOTTOMRIGHT", 0, 0);   bottom:SetHeight(size)
    left:SetPoint("TOPRIGHT", frame, "TOPLEFT", 0, 0);         left:SetPoint("BOTTOMRIGHT", frame, "BOTTOMLEFT", 0, 0);   left:SetWidth(size)
    right:SetPoint("TOPLEFT", frame, "TOPRIGHT", 0, 0);        right:SetPoint("BOTTOMLEFT", frame, "BOTTOMRIGHT", 0, 0);  right:SetWidth(size)
    top:SetGradient("VERTICAL", dark, clear)
    bottom:SetGradient("VERTICAL", clear, dark)
    left:SetGradient("HORIZONTAL", clear, dark)
    right:SetGradient("HORIZONTAL", dark, clear)
    local corners = {                      -- anchor on the corner texture, anchor on the frame, texcoords
        { "BOTTOMRIGHT", "TOPLEFT",     0, 1, 0, 1 },
        { "BOTTOMLEFT",  "TOPRIGHT",    1, 0, 0, 1 },
        { "TOPRIGHT",    "BOTTOMLEFT",  0, 1, 1, 0 },
        { "TOPLEFT",     "BOTTOMRIGHT", 1, 0, 1, 0 },
    }
    local made = {}
    for _, c in ipairs(corners) do
        local t = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
        t:SetTexture(ns.MEDIA .. "shadow.tga")
        t:SetTexCoord(c[3], c[4], c[5], c[6])
        t:SetSize(size, size)
        t:SetPoint(c[1], frame, c[2], 0, 0)
        t:SetVertexColor(tr, tg, tb, strength)
        t.sui = true
        made[#made + 1] = t
    end
    shadows[frame] = { top, bottom, left, right, made, strength }
end
-- (14.0) a theme change tints every shadow again
ns:OnTheme(function()
    if not CreateColor then return end
    local r, g, b = 0, 0, 0
    if ns.ShadowTint then r, g, b = ns.ShadowTint() end
    for _, s in pairs(shadows) do
        local dark, clear = CreateColor(r, g, b, s[6]), CreateColor(r, g, b, 0)
        pcall(s[1].SetGradient, s[1], "VERTICAL", dark, clear); pcall(s[2].SetGradient, s[2], "VERTICAL", clear, dark)
        pcall(s[3].SetGradient, s[3], "HORIZONTAL", clear, dark); pcall(s[4].SetGradient, s[4], "HORIZONTAL", dark, clear)
        for _, t in ipairs(s[5]) do t:SetVertexColor(r, g, b, s[6]) end
    end
end)

-- Rounded corners. A rounded tile is cut into nine slices by the game so the corners keep their
-- shape at any panel size. Needs a client that can slice textures; otherwise panels stay square.
local function Sliced(tex, file)
    tex:SetTexture(ns.MEDIA .. file)
    tex:SetTextureSliceMargins(8, 8, 8, 8)
    if tex.SetTextureSliceMode and Enum and Enum.UITextureSliceMode then
        tex:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched)
    end
    tex.sui = true
end

-- For modules that draw their own rounded pieces (chat bubbles).
function ns:SliceTexture(tex, file) Sliced(tex, file) end

function ns:CanRound()
    return ns.style == "GLASS" and ns.db.rounded and ns.roundOK and true or false
end

-- Swap one of OUR frames' square backdrop for rounded art. From then on its SetBackdropColor and
-- SetBackdropBorderColor paint the rounded pieces, so the rest of the code needs no changes.
function ns:Round(frame)
    if frame.suiRound or not (frame.SetBackdropColor and frame.GetBackdropColor) then return false end
    local r, g, b, a = frame:GetBackdropColor()
    local er, eg, eb, ea = frame:GetBackdropBorderColor()
    local fill = frame:CreateTexture(nil, "BACKGROUND", nil, -7)
    fill:SetAllPoints()
    Sliced(fill, "round.tga")
    local edge = frame:CreateTexture(nil, "BORDER")
    edge:SetAllPoints()
    Sliced(edge, "round_edge.tga")
    local setFill, setEdge = frame.SetBackdropColor, frame.SetBackdropBorderColor
    setFill(frame, 0, 0, 0, 0)
    setEdge(frame, 0, 0, 0, 0)
    frame.SetBackdropColor = function(_, cr, cg, cb, ca) fill:SetVertexColor(cr, cg, cb, ca or 1) end
    frame.SetBackdropBorderColor = function(_, cr, cg, cb, ca) edge:SetVertexColor(cr, cg, cb, ca or 1) end
    frame:SetBackdropColor(type(r) == "number" and r or 0, g or 0, b or 0, a or 1)
    frame:SetBackdropBorderColor(type(er) == "number" and er or 0, eg or 0, eb or 0, ea or 1)
    frame.suiRound = true
    frame.suiRoundFill, frame.suiRoundEdge = fill, edge            -- (14.0: so a switch out of Glass can square it again)
    if ns.ChromeRound then ns.ChromeRound(frame, fill, edge) end       -- (14.0) the theme's own corner radius (WindowChrome.lua)
    return true
end

-- Glass pane dressing: light pooling toward the top, a bright top edge, a dark hairline outside, a soft shadow.
local function DressGlass(frame, plain)
    local lt = ns.theme.light
    local round = not frame.suiNoRound and (frame.suiRound or (ns:CanRound() and ns:Round(frame)))
    local side = round and 6 or 1                       -- keep the light clear of rounded corners
    local sheen = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
    sheen:SetPoint("TOPLEFT", side, -1)
    sheen:SetPoint("BOTTOMRIGHT", -side, 1)
    sheen:SetTexture(ns.FLAT)
    sheen.sui = true
    if ns.PaintGradient and ns.PaintGradient(sheen, "sheen") then              -- (14.0) the theme's own light
    elseif sheen.SetGradient and CreateColor then
        sheen:SetGradient("VERTICAL", CreateColor(lt[1], lt[2], lt[3], 0), CreateColor(lt[1], lt[2], lt[3], 0.10))
    else
        sheen:SetVertexColor(lt[1], lt[2], lt[3], 0.04)
    end
    local edge = frame:CreateTexture(nil, "BORDER")            -- the pane catching light along its top
    edge:SetHeight(1)
    edge:SetPoint("TOPLEFT", side, -1)
    edge:SetPoint("TOPRIGHT", -side, -1)
    edge:SetTexture(ns.FLAT)
    edge:SetVertexColor(lt[1], lt[2], lt[3], 0.24)
    edge.sui = true
    if not round then ns:Outline(frame, -1, 0, 0, 0, 0.45, "BACKGROUND") end
    ns:Shadow(frame, plain and 5 or 9, plain and 0.28 or 0.40)
    if ns.GlassFrost then ns.GlassFrost(frame, side) end                -- (14.0) the frosted sides (ThemeLooks.lua)
    if ns.GlassTint then pcall(ns.GlassTint, frame) end                 -- (14.0) the world seen through the pane, tinted (glassWorldTint)
    if not plain and ns.GlassMotion then ns.GlassMotion(frame) end      -- (14.0) a glint along the top now and then
    if not plain and ns.GlassPane then pcall(ns.GlassPane, ns, frame) end    -- (14.0) stained or crystal glass, on a few themes
end

-- Celestial panel (11.11): a night sky with depth. The sky deepens toward the top, a glow lies along
-- the foot like a horizon, the stars are sparse and uneven (each window sees a different part of the
-- sky), and a faint Milky Way crosses it. One fine line round the edge with a soft glow inside it, a
-- small star at the top, and on large windows one real constellation and an orbit across a corner.
local skyCount = 0
local function SkyLayer(frame, file, sub, size, off, r, g, b, a)
    local t = frame:CreateTexture(nil, "BACKGROUND", nil, sub)
    t:SetPoint("TOPLEFT", 1, -1)
    t:SetPoint("BOTTOMRIGHT", -1, 1)
    if not pcall(t.SetTexture, t, ns.MEDIA .. file, "REPEAT", "REPEAT") then t:SetTexture(ns.MEDIA .. file) end
    if t.SetBlendMode then t:SetBlendMode("ADD") end
    t:SetVertexColor(r, g, b, a)
    t.sui = true
    t.suiTile, t.suiOff = size, off                     -- (the texture at its own size, from its own place in the sky)
    return t
end
local function TileTo(t, w, h)
    local u, v = t.suiOff, t.suiOff * 0.618
    pcall(t.SetTexCoord, t, u, u + w / t.suiTile, v, v + h / t.suiTile)
end
local function Gradient(t, top, topA, bottom, bottomA)
    t.suiGradient = true
    if not (t.SetGradient and CreateColor) then t:SetVertexColor(top[1], top[2], top[3], topA * 0.4); return end
    t:SetGradient("VERTICAL", CreateColor(bottom[1], bottom[2], bottom[3], bottomA), CreateColor(top[1], top[2], top[3], topA))
end
-- Celestial motion (11.11): stars that twinkle, the horizon, the Milky Way and the constellation
-- breathing slowly, the top star turning, and now and then a shooting star across a large window.
-- All of it is the game's own animation (nothing is redrawn by the add-on each frame), it runs only
-- on windows that are showing, and "Reduce motion" or "Still sky" (12.2) holds it all still.
local function SkyMoves() return ns:Motion() and not (ns.db and ns.db.stillSky) end
ns.SkyMoves = SkyMoves
local skyLoops, skyWindows, skyWatch, skyFight = {}, setmetatable({}, { __mode = "k" }), false, false
-- 14.0 (theme overhaul, idea 65): each Celestial theme has a constellation of its own, one of the eight in
-- constellations.tga (the Plough, Cygnus, Cassiopeia, Aquila, Draco's head, Crux, Lyra, Scorpius), given out
-- in the order the themes are listed, so neighbours differ. A theme switch redraws it on every open window.
local SIGNATURE_CHARTS = { SIG_ASTRAL=0, SIG_ECLIPSE=1, SIG_NEBULA=2, SIG_AURORA=3, SIG_STARLIGHT=4 }
function ns.ThemeConstellation(key)
    key = key or (ns.db and ns.CelestialFor and ns.CelestialFor(ns.db.theme)) or ""
    -- Keep the original legacy assignment stable despite featured Signature keys being prepended.
    if SIGNATURE_CHARTS[key] ~= nil then return SIGNATURE_CHARTS[key] end
    local n = 0
    for _, k in ipairs(ns.themeOrder or {}) do
        local t = ns.themes[k]
        if t and t.style == "CELESTIAL" and not t.signature then
            if k == key then return n % 8 end
            n = n + 1
        end
    end
    local sum = 0
    for i = 1, #key do sum = sum + key:byte(i) end       -- (a theme of the player's own: from its name)
    return sum % 8
end
function ns.SetConstellation(tex, key)
    key = key or (ns.db and ns.CelestialFor and ns.CelestialFor(ns.db.theme))
    local cell = ns.ThemeConstellation(key)
    local art = ns.SignatureTexturePath and ns.SignatureTexturePath(key, "constellation", "windows")
    local path = ns.MEDIA .. (art and ("starcut\\" .. art) or "constellations.tga")
    if tex.suiChartFile ~= path then tex:SetTexture(path); tex.suiChartFile = path end
    if art then tex:SetTexCoord(0, 1, 0, 1); return cell end
    tex:SetTexCoord((cell % 4) * 0.25, (cell % 4) * 0.25 + 0.25, math.floor(cell / 4) * 0.5, math.floor(cell / 4) * 0.5 + 0.5)
    return cell
end
-- 14.0 (idea 13): a sky feature by the theme's name, drawn faintly in the accent in a large window's top-left
-- corner: 0 a moon, 1 an aurora, 2 a nebula, 3 a sun's glow (skyfeatures.tga); nil for a plain night.
local SKY_WORDS = {
    { 0, { "moon", "ashenvale", "hyjal", "lunar", "night elf", "duskwood", "shadowfang" } },
    { 1, { "aurora", "spirit lights", "fel sky", "felwood", "naxxramas", "undead", "darkshore" } },
    { 2, { "nebula", "void", "arcane", "deep space", "dusk", "opaline", "shen'dralas", "blasted lands" } },
    { 3, { "solstice", "dawn", "desert", "eclipse", "zenith", "comet", "midsummer", "campfire", "skyborne", "daybreak" } },
}
function ns.SkyFeature(key)
    key = key or (ns.db and ns.CelestialFor and ns.CelestialFor(ns.db.theme))
    local t = key and ns.themes[key]
    if not (t and t.style == "CELESTIAL" and type(t.name) == "string") then return nil end
    local name = t.name:gsub("^[^:]*:%s*", ""):gsub("%s*%(.*$", ""):lower()   -- (the theme's own name, not its few words)
    for _, row in ipairs(SKY_WORDS) do
        for _, w in ipairs(row[2]) do if name:find(w, 1, true) then return row[1] end end
    end
    return nil
end
function ns.SetSkyFeature(tex, key)
    key = key or (ns.db and ns.CelestialFor and ns.CelestialFor(ns.db.theme))
    local art = ns.SignatureTexturePath and ns.SignatureTexturePath(key, "sky_feature", "windows")
    local path = ns.MEDIA .. (art and ("starcut\\" .. art) or "skyfeatures.tga")
    if tex.suiSkyFile ~= path then tex:SetTexture(path); tex.suiSkyFile = path end
    if art then
        tex:SetTexCoord(0, 1, 0, 1)
        tex:SetShown(true)
        return true
    end
    local n = ns.SkyFeature(key)
    if n then tex:SetTexCoord((n % 2) * 0.5, (n % 2) * 0.5 + 0.5, math.floor(n / 2) * 0.5, math.floor(n / 2) * 0.5 + 0.5) end
    tex:SetShown(n ~= nil)
    return n
end
function ns:RefreshSignatureSky()
    for f in pairs(skyWindows) do
        local c = rawget(f, "suiConstellation")
        if c then ns.SetConstellation(c) end
        local sky = rawget(f, "suiSkyFeature")
        if sky then ns.SetSkyFeature(sky) end
    end
end
ns:OnTheme(function() ns:RefreshSignatureSky() end)
function ns.SkyInFight() return skyFight end
function ns:SkyLoop(region, kind, time, set, bounce)
    if not (region and region.CreateAnimationGroup) then return nil end
    if rawget(region, "suiGradient") then return nil end         -- (never on a SetGradient fade: it would turn white)
    local g = region:CreateAnimationGroup()
    if g.SetLooping then g:SetLooping(bounce == false and "REPEAT" or "BOUNCE") end
    local a = g:CreateAnimation(kind)
    set(a)
    if a.SetDuration then a:SetDuration(time) end
    if a.SetSmoothing and bounce ~= false then a:SetSmoothing("IN_OUT") end
    skyLoops[#skyLoops + 1] = g
    if SkyMoves() and not skyFight and g.Play then g:Play() end
    if not skyWatch and ns.Every then
        skyWatch = true
        local was = SkyMoves() and not skyFight
        local function Apply()                                  -- (Reduce motion or Still sky switched, or a fight)
            local now = SkyMoves() and not skyFight
            if now == was then return end
            was = now
            for _, loop in ipairs(skyLoops) do
                if now then pcall(loop.Play, loop) else pcall(loop.Stop, loop) end
            end
        end
        ns:Every(2, "Celestial motion", Apply)
        -- (13.5.9) the sky holds still in a fight: it is only decoration, and a fight is when frames count
        local ev = CreateFrame("Frame")
        pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_DISABLED")
        pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_ENABLED")
        ev:SetScript("OnEvent", ns:Guard("Celestial motion", function(_, event)
            skyFight = event == "PLAYER_REGEN_DISABLED"
            Apply()
        end))
    end
    return g
end
local function Breathe(region, low, high, time)
    return ns:SkyLoop(region, "Alpha", time, function(a) a:SetFromAlpha(low); a:SetToAlpha(high) end)
end
ns.SkyBreathe = Breathe
ns.skyLoops = skyLoops
-- Motes of starlight: small stars drifting up through a large window, fading in and out as they go,
-- each on its own path and in its own time.
function ns:SkyMotes(frame, n)
    for i = 1, 6 do
        local m = frame:CreateTexture(nil, "BORDER", nil, 2)
        m:SetTexture(ns.MEDIA .. "sparkle.tga")
        local size = 7 + ((n + i) % 3) * 2
        m:SetSize(size, size)
        if m.SetBlendMode then m:SetBlendMode("ADD") end
        ns:Paint(m, "SetVertexColor", "@accent", 0.9)
        m:SetPoint("BOTTOM", frame, "BOTTOMLEFT", 0, 6)
        m:SetAlpha(0)
        m.sui = true
        m.ignoreInLayout = true                                      -- (14.0.3: never sizes a box the game lays out)
        m.suiPlace = ((n * 0.37 + i * 0.161) % 1)                     -- (across the window: placed when its width is known)
        local g = m.CreateAnimationGroup and m:CreateAnimationGroup()
        if g then
            if g.SetLooping then g:SetLooping("REPEAT") end
            local time = 6 + ((n + i * 3) % 5)
            local rise = g:CreateAnimation("Translation"); rise:SetOffset((i % 2 == 0) and 14 or -14, 120 + (i % 3) * 30); rise:SetDuration(time)
            local inA = g:CreateAnimation("Alpha"); inA:SetFromAlpha(0); inA:SetToAlpha(1); inA:SetDuration(time * 0.3)
            local outA = g:CreateAnimation("Alpha"); outA:SetFromAlpha(1); outA:SetToAlpha(0); outA:SetDuration(time * 0.5)
            local wait = i * 0.9                                     -- (each mote starts a little after the one before)
            if rise.SetStartDelay then rise:SetStartDelay(wait); inA:SetStartDelay(wait); outA:SetStartDelay(time * 0.5 + wait) end
            skyLoops[#skyLoops + 1] = g
            if SkyMoves() and not skyFight and g.Play then g:Play() end
        end
        local motes = rawget(frame, "suiMotes") or {}
        motes[#motes + 1] = m
        frame.suiMotes = motes
    end
end
function ns.PlaceMotes(frame, w, shown)
    for _, m in ipairs(rawget(frame, "suiMotes") or {}) do
        m:SetShown(shown ~= false)                                   -- (a window too small for them: none)
        m:ClearAllPoints()
        m:SetPoint("BOTTOM", frame, "BOTTOMLEFT", 12 + m.suiPlace * math.max(1, w - 24), 6)
    end
end

-- A shooting star: now and then, across the upper part of one large window that is showing.
local function ShootingStar(frame)
    local s = rawget(frame, "suiShooting")
    if not s then
        s = frame:CreateTexture(nil, "BORDER", nil, 2)
        s.ignoreInLayout = true
        s:SetTexture(ns.MEDIA .. "shooting.tga")
        s:SetSize(140, 14)
        if s.SetBlendMode then s:SetBlendMode("ADD") end
        local lt = ns.theme.light
        s:SetVertexColor(lt[1] * 0.3 + 0.7, lt[2] * 0.3 + 0.7, lt[3] * 0.3 + 0.7, 1)       -- (nearly white: a streak of real light)
        s:SetAlpha(0)
        if s.SetRotation then pcall(s.SetRotation, s, math.rad(-18)) end    -- (falling a little as it goes)
        s.sui = true
        local g = s.CreateAnimationGroup and s:CreateAnimationGroup()
        if g then
            local fadeIn = g:CreateAnimation("Alpha"); fadeIn:SetFromAlpha(0); fadeIn:SetToAlpha(1); fadeIn:SetDuration(0.15)
            local move = g:CreateAnimation("Translation"); move:SetOffset(150, -48); move:SetDuration(0.9)
            local fadeOut = g:CreateAnimation("Alpha"); fadeOut:SetFromAlpha(1); fadeOut:SetToAlpha(0); fadeOut:SetDuration(0.45)
            if fadeOut.SetStartDelay then fadeOut:SetStartDelay(0.45) end
            s.flight = g
        end
        frame.suiShooting = s
    end
    local okW, w = pcall(frame.GetWidth, frame)
    local okH, h = pcall(frame.GetHeight, frame)
    if not (okW and type(w) == "number") or ns:IsSecret(w) then w = 300 end      -- (size not known: a guess will do)
    if not (okH and type(h) == "number") or ns:IsSecret(h) then h = 200 end
    if ns.ShootingStyle then                                         -- (14.0) the streak's color and fall by theme
        local ok, st = pcall(ns.ShootingStyle)
        if ok and type(st) == "table" then
            s:SetVertexColor(st.color[1], st.color[2], st.color[3], 1)
            if s.SetRotation then pcall(s.SetRotation, s, math.rad(st.angle)) end
        end
    end
    s:ClearAllPoints()
    s:SetPoint("CENTER", frame, "TOPLEFT", w * (0.15 + math.random() * 0.4), -h * (0.15 + math.random() * 0.25))
    if s.flight then s.flight:Stop(); s.flight:Play() end
    return true
end
ns.ShootingStar = ShootingStar
local nextShot = 0
local function ShootingTick()
    if not SkyMoves() or skyFight or ns.style ~= "CELESTIAL" then return end       -- (no shooting stars in a fight)
    local now = GetTime()
    if now < nextShot then return end
    local gap = 9                                                  -- (one every ten seconds or so, somewhere; a comet's sky more often)
    if ns.ShootingStyle then local ok, st = pcall(ns.ShootingStyle); if ok and type(st) == "table" then gap = st.gap end end
    nextShot = now + gap * (0.6 + math.random() * 0.9)
    local shown = {}
    for f in pairs(skyWindows) do
        local ok, v = pcall(f.IsVisible, f)
        if ok and v then shown[#shown + 1] = f end
    end
    if #shown > 0 then ns.lastShootingStar = shown[math.random(#shown)]; ShootingStar(ns.lastShootingStar) end
end
ns.ShootingTick = ShootingTick

local function DressCelestial(frame, plain)
    skyCount = skyCount + 1
    local n = skyCount
    local th = ns.theme
    local a, bg, lt = th.accent, th.bg, th.light
    local game = ns:GameShadeOf(frame)                                  -- (14.0) a game window on a light theme: its dark sky
    if game then bg = game.bg end
    local day = ns.themeLight and not game                              -- (14.0) a light theme's own window: a day sky
    local sky = frame:CreateTexture(nil, "BACKGROUND", nil, 1)          -- deeper toward the top
    sky:SetPoint("TOPLEFT", 1, -1)
    sky:SetPoint("BOTTOMRIGHT", -1, 1)
    sky:SetTexture(ns.FLAT)
    sky.sui = true
    if day then             -- (a day sky deepens a little toward the top, a touch of the accent in it)
        Gradient(sky, { bg[1] * 0.9 + a[1] * 0.04, bg[2] * 0.9 + a[2] * 0.04, bg[3] * 0.9 + a[3] * 0.04 }, 0.9, bg, 0)
    else
        Gradient(sky, { math.min(1, bg[1] * 1.6 + a[1] * 0.05), math.min(1, bg[2] * 1.6 + a[2] * 0.05), math.min(1, bg[3] * 1.6 + a[3] * 0.05 + 0.012) }, 0.9, bg, 0)
    end
    local horizon = frame:CreateTexture(nil, "BACKGROUND", nil, 2)      -- and lit along its foot
    horizon:SetPoint("BOTTOMLEFT", 1, 1)
    horizon:SetPoint("BOTTOMRIGHT", -1, 1)
    horizon:SetHeight(plain and 10 or 60)
    -- (a picture of the fade, tinted: a fade made with SetGradient turns white on some game clients
    -- while an animation plays on it, so nothing that breathes is drawn that way)
    horizon:SetTexture(ns.MEDIA .. "glow_up.tga")
    horizon.sui = true
    ns:Paint(horizon, "SetVertexColor", "@accent", 0.16)
    Breathe(horizon, 0.45, 1, 4 + (n % 3) * 0.5)                    -- the horizon breathing
    local layers = {}
    if not plain then layers[#layers + 1] = SkyLayer(frame, "milkyway.tga", 3, 512, (n * 0.19) % 1, lt[1], lt[2], lt[3], 0.20) end
    layers[#layers + 1] = SkyLayer(frame, "stars.tga", 4, 512, (n * 0.37) % 1, lt[1], lt[2], lt[3], plain and 0.28 or 0.6)
    frame.suiGrain = layers[#layers]
    if layers[2] then Breathe(layers[1], 0.5, 1, 6) end             -- the Milky Way, more slowly
    for k, time in ipairs({ 1.3, 1.9, 2.7 }) do                     -- three layers of bright stars, twinkling out of step
        local tw = SkyLayer(frame, "twinkle.tga", 5, 512, (n * 0.53 + k * 0.29) % 1, lt[1], lt[2], lt[3], plain and 0.35 or 0.8)
        layers[#layers + 1] = tw
        Breathe(tw, 0.05, 1, time + (n % 4) * 0.2)
    end
    if day then             -- (14.0) light added to a pale sky can't be seen: its stars are drawn in the rim's color instead
        local e = th.border
        for _, t in ipairs(layers) do
            if t.SetBlendMode then t:SetBlendMode("BLEND") end
            local _, _, _, al = t:GetVertexColor()
            t:SetVertexColor(e[1], e[2], e[3], (tonumber(al) or 0.5) * 0.45)
        end
    end
    for i, alpha in ipairs({ 0.10, 0.06, 0.03 }) do ns:Outline(frame, i, a[1], a[2], a[3], plain and alpha * 0.6 or alpha, "BORDER") end   -- the edge's glow, inward
    ns:Outline(frame, -1, 0, 0, 0.01, 0.8, "BACKGROUND")
    local big = {}
    if not plain then
        local star = frame:CreateTexture(nil, "OVERLAY")                -- a small star at the top centre
        star:SetTexture(ns.MEDIA .. "sparkle.tga")
        star:SetSize(16, 16)
        star:SetPoint("CENTER", frame, "TOP", 0, 0)
        if star.SetBlendMode then star:SetBlendMode("ADD") end
        ns:Paint(star, "SetVertexColor", "@accent", 1)
        star.sui = true
        ns:SkyLoop(star, "Rotation", 10, function(r) r:SetDegrees(-360) end, false)    -- turning
        Breathe(star, 0.5, 1, 1.6)
        local c = frame:CreateTexture(nil, "BORDER", nil, 1)            -- (14.0) the theme's own constellation, on every window
        c:SetTexture(ns.MEDIA .. "constellations.tga")
        ns.SetConstellation(c)
        frame.suiConstellation = c
        local sky = frame:CreateTexture(nil, "BORDER", nil, 0)         -- (14.0) the theme's moon, aurora, nebula or sun
        sky:SetTexture(ns.MEDIA .. "skyfeatures.tga")
        sky:SetSize(120, 120)
        sky:SetPoint("TOPLEFT", 4, -4)
        if sky.SetBlendMode then sky:SetBlendMode("ADD") end
        sky.sui = true
        ns:Paint(sky, "SetVertexColor", "@accent", 0.22)
        ns.SetSkyFeature(sky)
        Breathe(sky, 0.7, 1, 6)
        frame.suiSkyFeature = sky
        c:SetPoint("TOPRIGHT", -10, -12)
        local o = frame:CreateTexture(nil, "BORDER", nil, 1)             -- an orbit swept across the bottom-right corner
        o:SetTexture(ns.MEDIA .. "orbit.tga")
        o:SetPoint("BOTTOMRIGHT", -1, 1)
        for _, t in ipairs({ c, o }) do if t.SetBlendMode then t:SetBlendMode("ADD") end; t.sui = true end
        ns:Paint(c, "SetVertexColor", "@accent", 0.55)
        ns:Paint(o, "SetVertexColor", "@accent", 0.45)
        Breathe(c, 0.35, 1, 2.4)                                     -- the constellation's stars glowing and fading
        Breathe(o, 0.4, 1, 3.6)                                      -- and the orbit with them
        ns:SkyMotes(frame, n)                                        -- motes of starlight drifting up
        if ns.WeatherVeil then pcall(ns.WeatherVeil, frame) end      -- (15.0, idea 129) clouds over the stars when the zone's weather turns
        big.c, big.o = c, o
        skyWindows[frame] = true                                     -- (a window a shooting star can cross)
        if not ns.shootingWatch and ns.Every then ns.shootingWatch = true; ns:Every(1, "Shooting stars", ShootingTick) end
    end
    local function Fit(_, w, h)
        w, h = tonumber(w), tonumber(h)
        if not w or not h or ns:IsSecret(w) or ns:IsSecret(h) or w <= 0 or h <= 0 then return end
        for _, t in ipairs(layers) do TileTo(t, w, h) end
        if big.c then
            local size = math.floor(math.min(110, h * 0.42, w * 0.3))
            big.c:SetSize(math.max(1, size), math.max(1, size)); big.c:SetShown(size >= 48)       -- (too small to read: left out)
            local o = math.floor(math.min(200, w * 0.5, h * 0.7))
            big.o:SetSize(math.max(1, o), math.max(1, o)); big.o:SetShown(size >= 48)
            ns.PlaceMotes(frame, w, size >= 48)
        end
    end
    local okW, w = pcall(frame.GetWidth, frame)
    local okH, h = pcall(frame.GetHeight, frame)
    Fit(nil, okW and w, okH and h)
    if frame.HookScript then pcall(frame.HookScript, frame, "OnSizeChanged", Fit) end
end

local redressing = false
local function DressNow(frame, plain)
    if type(frame) ~= "table" or frame.suiDressed or not frame.CreateTexture then return end
    frame.suiDressed = true
    if ns.After then ns:After(0, function()                          -- (Starcut cuts its corners once it is dressed)
        if ns.StarcutWindow then pcall(ns.StarcutWindow, frame) end
        if ns.ChromeDress then pcall(ns.ChromeDress, frame, plain) end -- (14.0) soft Celestial corners, a drag handle (WindowChrome.lua)
    end) end
    if not plain and not frame.suiNoRound and not redressing then pcall(ns.FadeIn, ns, frame) end       -- our windows only, never the game's
    if not plain and not frame.suiNoRound and ns.BorderShimmer then pcall(ns.BorderShimmer, frame) end   -- (15.0, idea 124) a slow shimmer on the border
    if ns.style == "GLASS" then return DressGlass(frame, plain) end
    if ns.style == "CELESTIAL" then return DressCelestial(frame, plain) end
    local a = ns.theme.accent

    local grain = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
    grain:SetPoint("TOPLEFT", 1, -1)
    grain:SetPoint("BOTTOMRIGHT", -1, 1)
    ns.SetMaterial(grain)                                            -- (14.0) the theme's material: leather, wood, stone...
    if grain.SetHorizTile then grain:SetHorizTile(true); grain:SetVertTile(true) end
    local gt = ns.theme.grain
    grain:SetVertexColor(gt[1], gt[2], gt[3], gt[4] or 0.3)
    frame.suiGrain = grain
    materialTex[grain] = true
    grain.sui = true

    local light = frame:CreateTexture(nil, "BACKGROUND", nil, 2)
    light:SetPoint("TOPLEFT", 1, -1)
    light:SetPoint("TOPRIGHT", -1, -1)
    light:SetHeight(36)
    light:SetTexture(ns.FLAT)
    light.sui = true
    if ns.PaintGradient and ns.PaintGradient(light, "light") then              -- (14.0) the theme's own light and shade
    elseif light.SetGradient and CreateColor then
        local lt = ns.theme.light
        light:SetGradient("VERTICAL", CreateColor(lt[1], lt[2], lt[3], 0), CreateColor(lt[1], lt[2], lt[3], 0.10))
    else
        light:SetVertexColor(1, 1, 1, 0.04)
    end

    -- deepen toward the bottom, like dark glass
    local shade = frame:CreateTexture(nil, "BACKGROUND", nil, 2)
    shade:SetPoint("TOPLEFT", 1, -1)
    shade:SetPoint("BOTTOMRIGHT", -1, 1)
    shade:SetTexture(ns.FLAT)
    shade.sui = true
    if ns.PaintGradient and ns.PaintGradient(shade, "shade") then
    elseif shade.SetGradient and CreateColor then
        shade:SetGradient("VERTICAL", CreateColor(0, 0, 0, 0.30), CreateColor(0, 0, 0, 0))
    else
        shade:SetVertexColor(0, 0, 0, 0.08)
    end

    local rim = ns.theme.rim
    ns:Outline(frame, -1, rim[1], rim[2], rim[3], 0.95, "BACKGROUND")      -- dark line just outside the rim
    if not plain then frame.suiCorners = ns:Corners(frame, frame, 20, 1) end   -- clean gold brackets in the corners
    if ns.HeavyRim then ns.HeavyRim(frame) end                          -- (14.0) a heavier rim on metal and stone themes
    if not plain and ns.CornerFlicker then ns.CornerFlicker(frame.suiCorners) end   -- (14.0) the corners' candle flicker
    if not plain and ns.MetalRim then pcall(ns.MetalRim, ns, frame) end      -- (14.0) a bevel in the theme's metal
end

-- (14.0, theme idea 193) Switching family without a /reload. Each of our own windows keeps the pieces its
-- dressing made (found as the regions and children it gained), so a switch between Glass, Fantasy and
-- Celestial can put them away and dress the window again in the new family. Game windows (suiNoRound) are
-- left as they are until a /reload. Pieces put away are hidden for good: Show and SetShown do nothing on them.
local dressedOwn = setmetatable({}, { __mode = "k" })
ns.dressedOwn = dressedOwn
local function Pieces(frame)
    local set = {}
    local ok, list = pcall(function() return { frame:GetRegions() } end)
    if ok then for _, r in ipairs(list) do set[r] = true end end
    if frame.GetChildren then
        ok, list = pcall(function() return { frame:GetChildren() } end)
        if ok then for _, c in ipairs(list) do set[c] = true end end
    end
    return set
end
function ns:Dress(frame, plain)
    local fresh = type(frame) == "table" and frame.CreateTexture and frame.GetRegions and not frame.suiDressed
    local own = fresh and not rawget(frame, "suiNoRound")
    local before = fresh and Pieces(frame) or nil
    DressNow(frame, plain)
    if before then
        local made = {}
        for p in pairs(Pieces(frame)) do
            if not before[p] then
                made[#made + 1] = p
                -- (14.0.3) never counted when the game sizes a box to what it holds (its confirmation boxes are laid out
                -- that way): the sky's 120-pixel moon and the orbit made a two-line question box twice its height
                if type(p) == "table" then p.ignoreInLayout = true end
            end
        end
        if own then dressedOwn[frame] = { plain = plain and true or false, made = made, style = ns.style } end
    end
end
-- (14.0) The pieces ns:Dress made on one of our frames (its frost, corners, constellation...), to show or hide.
function ns.DressPieces(frame)
    local rec = dressedOwn[frame]
    return rec and rec.made or {}
end
local function Nop() end
function ns.RetirePiece(p)
    if type(p) ~= "table" then return end
    if p.GetAnimationGroups then
        local ok, groups = pcall(function() return { p:GetAnimationGroups() } end)
        if ok then for _, g in ipairs(groups) do pcall(g.Stop, g) end end
    end
    if p.Hide then pcall(p.Hide, p) end
    if p.SetAlpha then pcall(p.SetAlpha, p, 0) end
    rawset(p, "Show", Nop)
    rawset(p, "SetShown", Nop)
    rawset(p, "suiRetired", true)
end
-- what one family's dressing hangs on the frame (cleared so the next family makes its own)
local DRESS_FIELDS = { "suiGrain", "suiCorners", "suiFrost", "suiHeavyRim", "suiMetal", "suiPane", "suiConstellation",
                       "suiSkyFeature", "suiMotes", "suiGlint", "suiShooting" }
local LATE = { "suiGlint", "suiShooting" }                       -- (made later, when first needed: not among the pieces)
function ns.RedressWindow(frame)
    local rec = dressedOwn[frame]
    if not rec then return false end
    local fill, edge = rawget(frame, "suiRoundFill"), rawget(frame, "suiRoundEdge")
    if fill and edge and not ns:CanRound() then                       -- (leaving Glass: the frame's own backdrop again)
        local ok1, r, g, b, a = pcall(fill.GetVertexColor, fill)
        local ok2, er, eg, eb, ea = pcall(edge.GetVertexColor, edge)
        rawset(frame, "SetBackdropColor", nil)
        rawset(frame, "SetBackdropBorderColor", nil)
        if ok1 and type(r) == "number" then pcall(frame.SetBackdropColor, frame, r, g, b, a) end
        if ok2 and type(er) == "number" then pcall(frame.SetBackdropBorderColor, frame, er, eg, eb, ea) end
        rawset(frame, "suiRound", nil)
        rawset(frame, "suiRoundFill", nil)
        rawset(frame, "suiRoundEdge", nil)
        ns.RetirePiece(fill); ns.RetirePiece(edge)
    end
    for _, p in ipairs(rec.made) do ns.RetirePiece(p) end
    for _, k in ipairs(LATE) do ns.RetirePiece(rawget(frame, k)) end
    for _, k in ipairs(DRESS_FIELDS) do rawset(frame, k, nil) end
    skyWindows[frame], shadows[frame] = nil, nil
    rawset(frame, "suiDressed", nil)
    dressedOwn[frame] = nil
    redressing = true
    local ok = pcall(ns.Dress, ns, frame, rec.plain)
    redressing = false
    if rawget(frame, "suiPanelHidden") and ns.MinimapPanelShown then pcall(ns.MinimapPanelShown, false) end   -- (14.0: a round or diamond map's panel stays away)
    return ok
end
-- Every one of our windows dressed in another family, dressed again in this one. Out of a fight only (after
-- one, when asked during it). Returns how many, or nil when it waits for the fight to end.
function ns:RedressFamily()
    if InCombatLockdown and InCombatLockdown() then
        if ns.AfterFight and ns:AfterFight("Theme family", function() ns:RedressFamily() end, true) then return nil end
        return nil
    end
    local n = 0
    local list = {}
    for f, rec in pairs(dressedOwn) do if rec.style ~= ns.style then list[#list + 1] = f end end
    for _, f in ipairs(list) do if ns.RedressWindow(f) then n = n + 1 end end
    pcall(ns.Repaint, ns)
    return n
end

-- Dress the standard controls inside a Blizzard window (buttons, tabs, text boxes, insets), by
-- recognising the pieces each of Blizzard's templates is built from.
local BUTTON_PARTS = { "Left", "Middle", "Right", "Center" }
local TAB_PARTS = { "Left", "Middle", "Right", "LeftActive", "MiddleActive", "RightActive",
                    "LeftHighlight", "MiddleHighlight", "RightHighlight", "LeftDisabled", "MiddleDisabled", "RightDisabled",
                    "SquareBackground", "SquareBackgroundActive", "SquareBackgroundActiveGlow" }
-- Panel and icon tabs share one lazy registry and refresh scheduler.
do
    local tracked = setmetatable({}, { __mode = "k" })
    local start, stop
    start, stop = ns:ScopedEvery(0.15, "Selected tabs", function()
        for tab, kind in pairs(tracked) do
            if tab.IsVisible and ns.SafeBool(tab, "IsVisible") == true then
                local fn = kind == "icon" and ns.RenderIconTab or ns.RenderPanelTab
                if fn then pcall(fn, tab) end
            end
        end
        if not next(tracked) then stop() end
    end)
    function ns:WatchSkinTab(tab, kind)
        tracked[tab] = kind
        start()
    end
    function ns:TabSelectionChanged(tab, mark)
        local selected = mark and mark.IsShown and ns.SafeBool(mark, "IsShown")
        if selected == nil then
            if mark then return nil end
            selected = false
        end
        if selected == tab.suiSelected then return nil end
        tab.suiSelected = selected
        return selected
    end
end
local IsTexture = ns.IsTextureObject
local function PaintControl(f, role, inset)
    if f.suiControl then return end
    f.suiControl = true
    inset = inset or 0
    local th = ns.theme
    local fill = f:CreateTexture(nil, "BACKGROUND", nil, -8)
    fill:SetPoint("TOPLEFT", inset + 1, -inset - 1)
    fill:SetPoint("BOTTOMRIGHT", -inset - 1, inset + 1)
    fill:SetTexture(ns.FLAT)
    ns:Paint(fill, "SetVertexColor", role, 1)                 -- (14.0: in a game window, its dark palette on a light theme)
    f.suiFill = fill
    if role == "plate" then
        local lit = f:CreateTexture(nil, "BACKGROUND", nil, -7)
        lit:SetAllPoints(fill)
        lit:SetTexture(ns.FLAT)
        if lit.SetGradient and CreateColor then
            lit:SetGradient("VERTICAL", CreateColor(0, 0, 0, 0.35), CreateColor(th.light[1], th.light[2], th.light[3], 0.14))
        else
            lit:SetVertexColor(1, 1, 1, 0.04)
        end
    end
    local er, eg, eb = ns:Role("@border", nil, f)
    ns:Outline(f, inset, er, eg, eb, 1, "BACKGROUND")
end

local function Alpha0(o)
    if type(o) == "table" and o.SetAlpha then pcall(o.SetAlpha, o, 0) end
end

-- Hide every Blizzard texture sitting directly on a frame (ours are tagged and left alone).
function ns:StripArt(frame, layers)
    if type(frame) ~= "table" or not frame.GetRegions then return end
    for _, r in ipairs({ frame:GetRegions() }) do
        if type(r) == "table" and not r.sui and r.GetObjectType and r:GetObjectType() == "Texture" then
            if not layers or layers[ns.DrawLayer(r)] then r:SetAlpha(0) end
        end
    end
end

-- Close button: a small plate with an X; turns red under the mouse.
local function SkinClose(btn)
    if btn.suiControl then return end
    for _, getter in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture" }) do
        local t = btn[getter] and btn[getter](btn)
        if t then t:SetAlpha(0) end
    end
    local w = ns.SafeWidth(btn) or 32                           -- (14.5)
    local inset = (type(w) == "number" and w >= 28) and 7 or 3
    PaintControl(btn, "plate", inset)
    local x = btn:CreateFontString(nil, "OVERLAY")
    ns:Font(x, 11)
    x:SetPoint("CENTER", 0, 0)
    x:SetText("X")
    ns:Paint(x, "SetTextColor", "@btn")
    local hl = btn.GetHighlightTexture and btn:GetHighlightTexture()
    if hl then
        ns:ColorTex(hl, 0.90, 0.22, 0.18, 0.45)
        hl:ClearAllPoints()
        hl:SetPoint("TOPLEFT", inset + 1, -inset - 1)
        hl:SetPoint("BOTTOMRIGHT", -inset - 1, inset + 1)
    end
    if ns.StarcutFollow and btn.CreateTexture then                      -- (14.0, Starcut: the X sits in a diamond)
        local ring = btn:CreateTexture(nil, "ARTWORK")
        ring:SetTexture(ns.MEDIA .. "starcut\\gem_ring")
        ring:SetPoint("TOPLEFT", inset - 2, -inset + 2)
        ring:SetPoint("BOTTOMRIGHT", -inset + 2, inset - 2)
        ring.sui = true
        ns:Paint(ring, "SetVertexColor", "@scRim", 1)
        ns:StarcutFollow(ring, function(self, on)
            local art = ns.SignatureControlArt and ns.SignatureControlArt() or "gem_ring"
            if self.scControlArt ~= art then self:SetTexture(ns.MEDIA .. "starcut\\" .. art); self.scControlArt = art end
            self:SetShown(on)
        end)
    end
end

-- Scroll bar: slim dark trough, accent-colored thumb, arrows tinted to match. Handles both the
-- modern track-and-thumb bars and the older slider bars.
local function TintArrow(b)
    if type(b) ~= "table" then return end
    local c = ns.theme.btn
    local list = { b.Texture, b.Overlay }
    for _, getter in ipairs({ "GetNormalTexture", "GetPushedTexture", "GetDisabledTexture" }) do
        if b[getter] then list[#list + 1] = b[getter](b) end
    end
    for _, t in pairs(list) do
        if IsTexture(t) then
            if t.SetDesaturated then pcall(t.SetDesaturated, t, true) end
            t:SetVertexColor(c[1], c[2], c[3])
        end
    end
end

local function SkinScrollBar(sb)
    if sb.suiControl then return end
    sb.suiControl = true
    local a = ns.theme.accent
    if type(sb.Track) == "table" and sb.Track.CreateTexture then              -- modern bar
        for _, k in ipairs({ "Begin", "Middle", "End" }) do Alpha0(sb.Track[k]) end
        Alpha0(sb.Background)
        local trough = sb.Track:CreateTexture(nil, "BACKGROUND")
        trough:SetPoint("TOP", 0, 0)
        trough:SetPoint("BOTTOM", 0, 0)
        trough:SetWidth(4)
        trough:SetTexture(ns.FLAT)
        ns:Paint(trough, "SetVertexColor", "trough", 0.9)
        local thumb = sb.Track.Thumb
        if type(thumb) == "table" and thumb.CreateTexture then
            for _, k in ipairs({ "Begin", "Middle", "End" }) do Alpha0(thumb[k]) end
            local t = thumb:CreateTexture(nil, "ARTWORK")
            t:SetPoint("TOP", 0, -1)
            t:SetPoint("BOTTOM", 0, 1)
            t:SetWidth(6)
            t:SetTexture(ns.FLAT)
            ns:Paint(t, "SetVertexColor", "@accent", 0.85)
            if ns.StarcutThumb then ns:StarcutThumb(thumb) end          -- (14.0, Starcut: a gem on the thumb)
        end
        TintArrow(sb.Back); TintArrow(sb.Forward)
    end
    if sb.GetThumbTexture then                                                 -- older slider bar
        local t = sb:GetThumbTexture()
        if t then
            ns:ColorTex(t, a[1], a[2], a[3], 0.85)
            t:SetSize(8, 24)
        end
    end
    for _, k in ipairs({ "trackBG", "Top", "Bottom", "Middle", "ScrollBarTop", "ScrollBarBottom", "ScrollBarMiddle", "ThumbTexture" }) do
        if k ~= "ThumbTexture" and IsTexture(sb[k]) then sb[k]:SetAlpha(0) end
    end
    local name = ns.SafeName(sb)                                -- (14.5)
    if type(name) == "string" then
        for _, suffix in ipairs({ "Top", "Bottom", "Middle", "BG", "Track" }) do
            local t = _G[name .. suffix]
            if IsTexture(t) then t:SetAlpha(0) end
        end
        TintArrow(_G[name .. "ScrollUpButton"]); TintArrow(_G[name .. "ScrollDownButton"])
    end
    TintArrow(sb.ScrollUpButton); TintArrow(sb.ScrollDownButton)
end

-- Rows of scrolling lists are created as you scroll, so the lists are remembered and new rows
-- are dressed a couple of times a second: accent hover, a faint line under each row.
local lists = setmetatable({}, { __mode = "k" })
local function StyleRow(row)
    row.suiRow = true
    local a, th = ns.theme.accent, ns.theme
    local hl = row.GetHighlightTexture and row:GetHighlightTexture()
    if hl then ns:ColorTex(hl, a[1], a[2], a[3], 0.16) end
    if row.CreateTexture then
        local line = row:CreateTexture(nil, "BACKGROUND")
        line:SetHeight(1)
        line:SetPoint("BOTTOMLEFT", 2, 0)
        line:SetPoint("BOTTOMRIGHT", -2, 0)
        line:SetTexture(ns.FLAT)
        ns:Paint(line, "SetVertexColor", "@border", 0.22)
        line.sui = true
    end
    ns:AutoSkin(row, 3)
end
do
    -- A row is styled once and keeps its style when reused. Equal child counts
    -- do not imply equal child identities: recycled pools can replace a row.
    -- Inspect current children and use the per-row marker, not a count cache.
    local function StyleList(target)
        if not target:IsVisible() then return end
        local n = 0
        for _, row in ipairs({ target:GetChildren() }) do
            if type(row) == "table" and not row.suiRow and not (row.IsForbidden and row:IsForbidden()) then
                StyleRow(row)
                n = n + 1
                if n > 60 then return end                   -- (the rest next time; the count is not noted yet)
            end
        end
    end
    ns.StyleList = StyleList
    local pending = {}
    local start, stop
    start, stop = ns:ScopedEvery(0.4, "Styled scrolling lists", function()
        -- Newly discovered lists wait until the next tick; reuse the snapshot.
        for target in pairs(lists) do pending[#pending + 1] = target end
        for i = 1, #pending do pcall(StyleList, pending[i]) end
        for i = #pending, 1, -1 do pending[i] = nil end
        if not next(lists) then stop() end
    end)
    function ns:WatchStyledList(target)
        lists[target] = true
        start()
    end
end

function ns:AutoSkin(root, depth, budget)
    depth, budget = depth or 0, budget or { n = 0 }
    if depth > 5 or type(root) ~= "table" or not root.GetChildren then return end
    for _, child in ipairs({ root:GetChildren() }) do
        budget.n = budget.n + 1
        if budget.n > 600 then return end
        if type(child) == "table" and child.GetObjectType and not (child.IsForbidden and child:IsForbidden()) then
            local kind = child:GetObjectType()
            local name = child.GetName and child:GetName()
            if type(child.ScrollTarget) == "table" then ns:WatchStyledList(child.ScrollTarget) end     -- a scrolling list
            local vertical = kind == "Slider" and not (child.GetOrientation and child:GetOrientation() == "HORIZONTAL")
            if vertical or (type(child.Track) == "table" and (child.Back or child.Forward)) then   -- (option sliders are left alone)
                SkinScrollBar(child)
            elseif (kind == "Button") and (root.CloseButton == child or (type(name) == "string" and name:find("CloseButton$"))) then
                SkinClose(child)
            elseif kind == "Button" or kind == "CheckButton" then
                if IsTexture(child.LeftActive) or IsTexture(child.LeftDisabled) then            -- a panel tab
                    for _, k in ipairs(TAB_PARTS) do if IsTexture(child[k]) then child[k]:SetAlpha(0) end end
                    PaintControl(child, "plate", 3)
                    ns:WatchSkinTab(child, "panel")
                    child.suiPanelTab = true                                                     -- (14.0: a panel tab, for Starcut's diamond)
                    if ns.ChromeTabMade then pcall(ns.ChromeTabMade, child) end   -- (14.0) the family's tab (WindowChrome.lua)
                    if ns.RenderPanelTab then pcall(ns.RenderPanelTab, child) end   -- (15.7) its selected look at once
                elseif IsTexture(child.Left) and IsTexture(child.Right) then                     -- a standard push button
                    for _, k in ipairs(BUTTON_PARTS) do if IsTexture(child[k]) then child[k]:SetAlpha(0) end end
                    PaintControl(child, "plate", 0)
                    local hl = child.GetHighlightTexture and child:GetHighlightTexture()
                    if hl then ns:ColorTex(hl, ns.theme.accent[1], ns.theme.accent[2], ns.theme.accent[3], 0.18) end
                end
            elseif kind == "EditBox" then
                if IsTexture(child.Left) and IsTexture(child.Right) then                          -- a text box
                    for _, k in ipairs(BUTTON_PARTS) do if IsTexture(child[k]) then child[k]:SetAlpha(0) end end
                    PaintControl(child, "field", 0)
                end
            elseif type(child.NineSlice) == "table" and child.NineSlice.SetAlpha then            -- an inset or sub-panel
                child.NineSlice:SetAlpha(0)
                -- Never add a fill of our own here: the frame that carries the border is often an overlay
                -- lying on top of the content (world map, guild roster), and a fill would cover it.
                -- The panel's own background already sits on the right layer, so keep it and recolor it.
                if IsTexture(child.Bg) and not child.Bg.suiTinted then
                    child.Bg.suiTinted = true
                    if child.Bg.SetDesaturated then pcall(child.Bg.SetDesaturated, child.Bg, true) end
                    ns:Paint(child.Bg, "SetVertexColor", "inset", 1)
                end
                if child.CreateTexture and not child.suiInset then                           -- a thin rim only
                    child.suiInset = true
                    local th = ns.theme
                    ns:Outline(child, 0, th.border[1], th.border[2], th.border[3], 0.6, "BACKGROUND")
                end
            end
            if ns.SkinWidget then ns.SkinWidget(child, kind) end       -- (14.0) tick boxes, sliders, dropdowns, resize grips: GameWindows.lua
            ns:AutoSkin(child, depth + 1, budget)
        end
    end
end

function ns:ColorTex(tex, r, g, b, a)
    if not tex then return end
    if tex.SetColorTexture then tex:SetColorTexture(r, g, b, a or 1)
    else tex:SetTexture(ns.FLAT); tex:SetVertexColor(r, g, b, a or 1) end
end

-- Dark filled panel parented to `parent`, drawn behind it by default.
function ns:NewBackdrop(parent, bg, border, levelOffset, pad)
    pad = pad or 0
    local f = CreateFrame("Frame", nil, parent, ns.template)
    f:SetPoint("TOPLEFT", parent, "TOPLEFT", -pad, pad)
    f:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", pad, -pad)
    f:SetFrameLevel(math.max(0, parent:GetFrameLevel() + (levelOffset or -1)))
    f:EnableMouse(false)
    f:SetBackdrop(ns.BACKDROP)
    if bg then f:SetBackdropColor(bg[1], bg[2], bg[3], bg[4] or 1) else ns:Paint(f, "SetBackdropColor", "@bg", 1) end            -- (14.0: by role, so a game window's stays dark)
    if border then f:SetBackdropBorderColor(border[1], border[2], border[3], border[4] or 1) else ns:Paint(f, "SetBackdropBorderColor", "@border", 1) end
    return f
end

-- Rim drawn on top of a button / bar: a colored line with a dark line outside it.
-- Black (the old flat-UI default) means "use the theme's bronze".
function ns:AddBorder(frame, r, g, b, a, offset)
    if frame.suiBorder then return frame.suiBorder end
    offset = offset or 1
    local th = ns.theme
    local themed = (r == nil) or (r == 0 and g == 0 and b == 0)       -- black means "the theme's rim", kept live

    local outer = CreateFrame("Frame", nil, frame, ns.template)
    outer:SetPoint("TOPLEFT", frame, "TOPLEFT", -offset - 1, offset + 1)
    outer:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", offset + 1, -offset - 1)
    outer:SetFrameLevel(frame:GetFrameLevel() + 2)
    outer:EnableMouse(false)
    outer:SetBackdrop({ edgeFile = ns.FLAT, edgeSize = 1 })
    ns:Paint(outer, "SetBackdropBorderColor", "@rim", 0.95)

    local f = CreateFrame("Frame", nil, frame, ns.template)
    f:SetPoint("TOPLEFT", frame, "TOPLEFT", -offset, offset)
    f:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", offset, -offset)
    f:SetFrameLevel(frame:GetFrameLevel() + 2)
    f:EnableMouse(false)
    f:SetBackdrop({ edgeFile = ns.FLAT, edgeSize = 1 })
    if themed then ns:Paint(f, "SetBackdropBorderColor", "@border", a or 1) else f:SetBackdropBorderColor(r, g, b, a or 1) end
    f.outer = outer                                          -- (so both lines can be shown and hidden together)
    frame.suiBorder = f
    return f
end

-- Restyle a standard Blizzard window: remove ornate art, add a dark panel.
local KILL = { "NineSlice", "Bg", "TitleBg", "TopTileStreaks", "PortraitContainer" }
local function KillKeys(f, keys)
    for _, k in ipairs(keys) do
        local o = f[k]
        if type(o) == "table" and o.SetAlpha then pcall(o.SetAlpha, o, 0) end
    end
end

function ns:SkinWindow(frame, extraKill)
    if not frame or type(frame) ~= "table" or frame.suiWindow or not frame.GetFrameLevel then return end
    frame.suiWindow = true
    KillKeys(frame, KILL)
    if extraKill then KillKeys(frame, extraKill) end
    if type(frame.Inset) == "table" then KillKeys(frame.Inset, { "NineSlice", "Bg" }) end
    if type(frame.BorderFrame) == "table" then KillKeys(frame.BorderFrame, { "NineSlice", "Bg", "TitleBg" }) end
    -- (14.5) a step that fails is tried once more out of a fight (SafetyNet.lua), so a window is not left half styled
    local label = (ns.SafeName and ns.SafeName(frame)) or "a window"
    if ns.SkinStep then
        ns.SkinStep(label .. " panel", function()
            local ok, err = pcall(ns.PaintPanel, ns, frame)
            if not ok and not rawget(frame, "suiFill") then frame.suiPainted = nil end      -- (nothing painted yet: the next try paints it)
            if not ok then error(err, 0) end
        end)
        ns.SkinStep(label .. " controls", ns.AutoSkin, ns, frame)
    else
        pcall(ns.PaintPanel, ns, frame)
        pcall(ns.AutoSkin, ns, frame)
    end
    local title = frame.TitleText or (type(frame.TitleContainer) == "table" and frame.TitleContainer.TitleText)
    if title and title.SetFont then pcall(ns.Font, ns, title, 14, true) end
end

-- Button: a bronze plate with a lit top edge; the rim turns gold under the mouse -----------
-- "template" (optional) adds one of the game's templates to it, for a button that must be a secure one;
-- such a button is given no click handler here, because the template brings its own.
function ns:CreateButton(parent, text, w, h, onClick, template, name)
    local th = ns.theme
    local b = CreateFrame("Button", name, parent, template and (template .. (ns.template and ("," .. ns.template) or "")) or ns.template)
    b:SetSize(w or 100, h or 24)
    b.suiW = w or 100
    b:SetBackdrop(ns.BACKDROP)
    -- (12.3) Inside a look (the settings window) a button is the look's flat plate, the same on
    -- every theme and family: opaque, no lit top edge, a lighter plate under the mouse.
    local inLook = ns:InLook(b)
    b.suiInLook = inLook or nil
    ns:Paint(b, "SetBackdropColor", "plate", inLook and 1 or ((ns.style == "GLASS") and 0.55 or 1))
    ns:Paint(b, "SetBackdropBorderColor", "@border", 1)
    local side = ns:CanRound() and 4 or 1
    b.wash = b:CreateTexture(nil, "ARTWORK")                   -- accent wash shown under the mouse
    b.wash:SetPoint("TOPLEFT", side, -1)
    b.wash:SetPoint("BOTTOMRIGHT", -side, 1)
    b.wash:SetTexture(ns.FLAT)
    if inLook then ns:Paint(b.wash, "SetVertexColor", "plateHover", 1)
    else ns:Paint(b.wash, "SetVertexColor", "@accent", (ns.style == "GLASS") and 0.26 or 0.10) end
    b.wash:Hide()
    if ns:CanRound() then ns:Round(b) end
    local plate = b:CreateTexture(nil, "BORDER")
    plate:SetPoint("TOPLEFT", side, -1)
    plate:SetPoint("BOTTOMRIGHT", -side, 1)
    plate:SetTexture(ns.FLAT)
    b.plate = plate
    if inLook then
        plate:SetVertexColor(0, 0, 0, 0)
        plate:Hide()
    elseif plate.SetGradient and CreateColor then
        local lt = th.light
        if ns.style == "GLASS" then
            plate:SetGradient("VERTICAL", CreateColor(lt[1], lt[2], lt[3], 0), CreateColor(lt[1], lt[2], lt[3], 0.12))
        elseif ns.style == "CELESTIAL" then              -- night: a little starlight pooling at the top
            local a = th.accent
            plate:SetGradient("VERTICAL", CreateColor(0, 0, 0, 0.25), CreateColor(a[1], a[2], a[3], 0.12))
        else
            plate:SetGradient("VERTICAL", CreateColor(0, 0, 0, 0.35), CreateColor(lt[1], lt[2], lt[3], 0.16))
        end
    else
        plate:SetVertexColor(1, 0.85, 0.55, 0.05)
    end
    b.text = b:CreateFontString(nil, "OVERLAY")
    ns:Font(b.text, 12)
    b.text:SetPoint("CENTER")
    -- A label longer than its button (a long word in another language) is drawn a little smaller,
    -- down to 9 points; one still too long is cut short with "...", and the whole of it is in the
    -- tooltip under the mouse.
    local fitting
    local function Fit()
        local t = b.text
        if fitting or not (t and t.GetStringWidth and t.SetWidth) or rawget(t, "suiFamily") then return end
        fitting = true
        local bw = ns.SafeWidth(b)                          -- (14.5)
        local okW = bw ~= nil
        local room = ((okW and type(bw) == "number" and bw > 0) and bw or b.suiW or 100) - 8
        if room > 0 then
            pcall(t.SetWidth, t, 0)
            local e = fonts[t]
            local base = (e and e[1]) or 12
            local face, flags = FaceOf(t, e and e[2])         -- (inside a look, the look's lettering)
            local size = base
            local function Wide()
                local ok, sw = pcall(t.GetStringWidth, t)
                return ok and type(sw) == "number" and sw > room
            end
            pcall(t.SetFont, t, face, size * (ns.fontScale or 1), flags)
            while size > 9 and Wide() do
                size = size - 1
                pcall(t.SetFont, t, face, size * (ns.fontScale or 1), flags)
            end
            if Wide() then pcall(t.SetWidth, t, room) end
        end
        fitting = nil
    end
    b.text.suiFit = Fit
    b.text:SetText(ns:Tr(text) or "")
    hooksecurefunc(b.text, "SetText", Fit)
    b:HookScript("OnSizeChanged", Fit)
    Fit()
    ns:Paint(b.text, "SetTextColor", "@btn")
    b:SetScript("OnEnter", function(self)
        ns:Paint(self, "SetBackdropBorderColor", "@accent", 1)
        local own = self.suiTextColor                       -- (a label in a colour of its own keeps it under the mouse too)
        if type(own) == "table" then
            ns:Unpaint(self.text, "SetTextColor")
            self.text:SetTextColor(own[1], own[2], own[3])
        elseif ns:InLook(self) or ns.themeLight then ns:Paint(self.text, "SetTextColor", "text") else self.text:SetTextColor(1, 1, 1) end   -- (in the window's look, or on a light theme: its text colour)
        self.wash:Show()
        local tip = self.suiTip or (type(text) == "string" and ns.BUTTON_TIPS[text])
        local cut = self.text.IsTruncated and ns.Yes(self.text:IsTruncated())
        if tip or cut then
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            local own = (cut or (text or "") == "") and (self.text:GetText() or "")      -- (a label set later, or cut short)
            GameTooltip:AddLine(ns:AccentHex() .. (own or ns:Tr(text or "")) .. "|r")
            if tip then GameTooltip:AddLine(type(tip) == "function" and tip() or ns:Tr(tip), 1, 1, 1, true) end
            GameTooltip:Show()
            self.suiTipShown = true
        end
    end)
    b:SetScript("OnLeave", function(self)
        ns:Paint(self, "SetBackdropBorderColor", "@border", 1)
        local c = self.suiTextColor                         -- (a label in a color of its own, such as a class color, keeps it)
        if type(c) == "table" then ns:Unpaint(self.text, "SetTextColor"); self.text:SetTextColor(c[1], c[2], c[3]) else ns:Paint(self.text, "SetTextColor", "@btn") end
        self.wash:Hide()
        if self.suiTipShown then self.suiTipShown = nil; GameTooltip:Hide() end
    end)
    if onClick then b:SetScript("OnClick", onClick) end
    b:SetScript("PostClick", function() ns.UISound("IG_MAINMENU_OPTION") end)    -- (the game's own click, whatever OnClick becomes)
    -- (14.0, theme idea 56) pressed and switched off, plain to see: pressed, the label steps down a pixel
    -- and the plate sinks; switched off, the label fades to the theme's faint and the plate dims.
    local function Enabled(self)
        if not self.IsEnabled then return true end
        local ok, v = pcall(self.IsEnabled, self)
        return not ok or ns.Yes(v)
    end
    local function Nudge(self, d)
        local t = self.text
        local p, rel, rp, x, y = ns.SafePoint(t, 1)         -- (14.5: nil when hidden)
        local ok = p ~= nil
        if ok and p and type(x) == "number" and type(y) == "number" then pcall(t.SetPoint, t, p, rel, rp, x + d, y - d) end
    end
    b:HookScript("OnMouseDown", function(self)
        if self.suiPressed or not Enabled(self) then return end
        self.suiPressed = true
        Nudge(self, 1)
        if self.plate then self.plate:SetAlpha(0.35) end
    end)
    b:HookScript("OnMouseUp", function(self)
        if not self.suiPressed then return end
        self.suiPressed = nil
        Nudge(self, -1)
        if self.plate then self.plate:SetAlpha(Enabled(self) and 1 or 0.35) end
    end)
    function b.suiState(self)
        local on = Enabled(self)
        if self.plate then self.plate:SetAlpha(on and 1 or 0.35) end
        local own = self.suiTextColor
        if not on then ns:Paint(self.text, "SetTextColor", "faint"); self.wash:Hide()
        elseif type(own) == "table" then ns:Unpaint(self.text, "SetTextColor"); self.text:SetTextColor(own[1], own[2], own[3])
        else ns:Paint(self.text, "SetTextColor", "@btn") end
        self.suiOff = (not on) or nil
    end
    for _, m in ipairs({ "Enable", "Disable", "SetEnabled" }) do
        if b[m] and hooksecurefunc then pcall(hooksecurefunc, b, m, function(self) pcall(self.suiState, self) end) end
    end
    local function Faded(self) if not Enabled(self) then ns:Paint(self.text, "SetTextColor", "faint"); self.wash:Hide() end end
    b:HookScript("OnEnter", Faded)
    b:HookScript("OnLeave", Faded)
    ns:IndexOption(text, b)
    if ns.StarcutButton then ns:StarcutButton(b, text, w, h) end       -- (14.0, Starcut: a gem on each side; a small X sits in a diamond)
    if ns.HitAreaNote then ns.HitAreaNote(b, w or 100, h or 24) end     -- (14.5) a small button: a bigger hit area with bigHitAreas
    return b
end
-- (12.3) A button that reloads the interface. This client refuses its reload when the call comes
-- from add-on code, even inside a click; a button whose OnClick is the game's own ReloadUI runs that
-- untainted, and it reloads. So the add-on's own work (saving a choice) goes in PreClick, and OnClick
-- is ReloadUI itself, never a function of ours around it. If `before` fails or says false, that click
-- stops there. `before` must not hide the button or its window: a button hidden before its OnClick
-- might not get one, and the reload takes the window down anyway. ns:ReloadButton(b, false, onClick) makes it an ordinary button again (a click that
-- only arms a confirmation). The click sound (PostClick) is CreateButton's.
ns.reloadButtons = setmetatable({}, { __mode = "k" })
function ns:ReloadButton(b, before, onClick)
    if type(b) ~= "table" or not b.SetScript then return b end
    if before == false then
        ns.reloadButtons[b] = nil
        b:SetScript("PreClick", nil)
        b:SetScript("OnClick", onClick)
        return b
    end
    ns.reloadButtons[b] = true
    b:SetScript("PreClick", function(self, ...)
        local go = true
        if before then
            local ok, r = pcall(before, self, ...)
            if not ok then
                go = false
                if #ns.errors < 60 then ns.errors[#ns.errors + 1] = "reload: " .. tostring(r) end
                ns:PrintRaw("|cffff4444reload:|r " .. tostring(r))
            elseif r == false then
                go = false
            end
        end
        self:SetScript("OnClick", go and ReloadUI or nil)
    end)
    b:SetScript("OnClick", ReloadUI)
    return b
end
-- The tooltip a button shows by its label, unless it was given one of its own (ns:ButtonTip).
ns.BUTTON_TIPS = {
    ["Turn these on"] = "Switch on the features suggested for your class. Some take effect after a reload.",
    ["Preview"] = "Show sample unit, party and raid frames so you can see your changes without a group.",
    ["Move panels"] = "Unlock every panel so you can drag it where you want. Right-click a panel for its size; click again to lock.",
    ["Show sample frames"] = "Show sample unit, party and raid frames so you can see your changes without a group.",
    ["Reset positions"] = "Put every panel back where it came. Asks first.",
    ["Role layout"] = "Place the frames the way that suits your role: tank, healer or damage.",
    ["Use the layout for my role"] = "Place the frames the way that suits your role: tank, healer or damage.",
    ["Share layout"] = "Export your layout as text to share, import someone else's, or keep one layout per talent set.",
    ["Layout gallery"] = "Ready-made layouts to try. Your own is backed up first.",
    ["Info bar pieces"] = "Choose which pieces the info bar shows: gold, durability, bags, time and more.",
    ["Reset window positions"] = "Put the add-on's list windows back in the middle of the screen. Asks first.",
    ["Create copy of current"] = "A new profile that starts as a copy of the one you are using.",
    ["Export current profile"] = "Your current profile as a line of text you can share or keep.",
    ["Preview a shared string"] = "See what a shared profile, layout or theme would change before you take it.",
    ["Send my layout"] = "Send your layout to the player you are targeting or whispering with.",
    ["Send my profile"] = "Send your profile to the player you are targeting or whispering with.",
    ["Send my theme"] = "Send your theme to the player you are targeting or whispering with.",
    ["Run setup again"] = "The first-login setup again: role, theme, layout and language.",
    ["Report a problem"] = "A short report to copy into a bug report: version, client, errors and the switches you changed.",
    ["Reload UI"] = "Reload the interface: needed after a few changes, such as switching theme family.",
    ["Language"] = "Show the add-on in another language. Takes effect after a reload.",
    ["Use my current theme"] = "Take the colors of the theme you are wearing as the start of your own.",
    ["Color wheel..."] = "Pick a color for this class on the game's color wheel.",
    ["Reset this class"] = "This class's color back to how it came.",
    ["Reset all"] = "Every class color back to how it came. Asks first.",
    ["Edit my own bag rules"] = "Your own rules for which bag each item goes to.",
    ["Edit my own mail rules"] = "Your own rules for which items go to which character.",
    ["Fill from my action bars"] = "Put the spells on your action bars into the key list.",
    ["Fill from action bars"] = "Put the spells on your action bars into the key list.",
    ["Apply bindings"] = "Set the keys in this list as your key bindings.",
    ["Apply to the bar"] = "Use these settings on the bar you chose.",
    ["Edit the route"] = "Change the steps of the guide you are following.",
    ["Your guides"] = "The guides you have written or pasted, to follow or edit.",
    ["Write or paste a guide"] = "Write a guide of your own, or paste one someone shared.",
    ["Auras hidden on every frame"] = "The buffs and debuffs you chose never to show on frames and nameplates.",
    ["Try the voice"] = "Hear the voice your spoken alerts will use.",
    ["Back to how it came"] = "This one back to how the add-on came.",
    ["Learn all"] = "Learn every spell this trainer can teach you that you can afford.",
    ["Copy"] = "Copy this chat into a box you can select text from.",
    ["Undo"] = "Undo the last change.",
    ["Options"] = "Open the options.",
    ["Guides"] = "Your guides, to follow or edit.",
    ["Save and follow"] = "Save this guide and start following it.",
    ["Skill-ups"] = "Recipes that still give skill points, best first, with what each needs.",
}
-- A small button as wide as its label needs (at least min): "Copy" in Russian is a long word.
function ns:SizeToLabel(b, min)
    if not (b and b.text and b.text.GetStringWidth) then return b end
    local ok, sw = pcall(b.text.GetStringWidth, b.text)
    if ok and type(sw) == "number" and not ns:IsSecret(sw) then b:SetWidth(math.max(min or 40, math.ceil(sw) + 14)) end
    return b
end
-- A line of help when the mouse is over one of our buttons.
function ns:ButtonTip(b, tip)
    if type(b) == "table" then b.suiTip = tip end
    return b
end

-- Flat checkbox -----------------------------------------------------------------
-- A click handler that asks first: the first click turns the button red ("Click to confirm") for four
-- seconds, a second click in that time does it. For anything that deletes or resets.
-- (14.5) With holdConfirm on, a mouse confirms by holding the button down for ns.HOLD_CONFIRM_SECONDS instead;
-- the keyboard (Space or Enter in the settings) still clicks twice.
ns.HOLD_CONFIRM_SECONDS = 1
function ns.HoldLongEnough(downAt, upAt)
    return type(downAt) == "number" and type(upAt) == "number" and upAt - downAt >= ns.HOLD_CONFIRM_SECONDS
end
local function HoldLabel(self, text)
    self.suiLabel = self.suiLabel or (self.text and self.text:GetText())
    if self.text then self.text:SetText(text and (ns:SignalHex("bad") .. ns:Tr(text) .. "|r") or self.suiLabel) end
end
local function HoldHooks(b)
    if rawget(b, "suiHoldHooked") or not b.HookScript then return end
    rawset(b, "suiHoldHooked", true)
    b:HookScript("OnMouseDown", function(self)
        if not (ns.db and ns.db.holdConfirm) then return end
        local at = GetTime()
        self.suiDownAt, self.suiUpAt = at, nil
        HoldLabel(self, "Keep holding...")
        ns:After(ns.HOLD_CONFIRM_SECONDS, function() if self.suiDownAt == at and not self.suiUpAt then HoldLabel(self, "Let go") end end)
    end)
    b:HookScript("OnMouseUp", function(self)
        local at = self.suiDownAt
        if not at then return end
        self.suiUpAt = GetTime()
        ns:After(0.3, function()                              -- (let go away from the button: no click came, so the label goes back)
            if self.suiDownAt == at then self.suiDownAt, self.suiUpAt = nil, nil; HoldLabel(self, nil) end
        end)
    end)
end
function ns:ConfirmClick(fn)
    return function(self, ...)
        if ns.db and ns.db.holdConfirm and not rawget(self, "suiByKey") then           -- (14.5) hold to confirm
            HoldHooks(self)
            local down, up = self.suiDownAt, self.suiUpAt
            self.suiDownAt, self.suiUpAt, self.suiArmed = nil, nil, false
            if ns.HoldLongEnough(down, up or GetTime()) then
                HoldLabel(self, nil)
                return fn(self, ...)
            end
            HoldLabel(self, "Hold to confirm")
            ns:After(4, function() if not self.suiDownAt then HoldLabel(self, nil) end end)
            return
        end
        rawset(self, "suiByKey", nil)
        if self.suiArmed then
            self.suiArmed = false
            if self.text and self.suiLabel then self.text:SetText(self.suiLabel) end
            return fn(self, ...)
        end
        self.suiArmed = true
        self.suiLabel = self.suiLabel or (self.text and self.text:GetText())
        if self.text then self.text:SetText(ns:SignalHex("bad") .. ns:Tr("Click to confirm") .. "|r") end
        ns:After((ns.db and ns.db.bigControls) and 10 or 4, function()          -- (12.1: more time, with "Bigger controls")
            if self.suiArmed then
                self.suiArmed = false
                if self.text and self.suiLabel then self.text:SetText(self.suiLabel) end
            end
        end)
    end
end
-- The game's own interface sounds, by name (quietly nothing on a client without them).
-- 14.0 (roadmap 39, the sound pack): with soundPack on, a click, a window opening and a window closing play the
-- theme family's own sound instead (Media/sounds/<family>_<kind>.ogg, made by tools/sound_pack.py; on the game's
-- effects volume). Any other sound, and everything with the pack off, is the game's own.
local PACK_KIND = {
    IG_MAINMENU_OPTION = "click", IG_MAINMENU_OPTION_CHECKBOX_ON = "click", IG_MAINMENU_OPTION_CHECKBOX_OFF = "click",
    IG_CHARACTER_INFO_OPEN = "open", IG_CHARACTER_INFO_CLOSE = "close",
    IG_MAINMENU_OPEN = "open", IG_MAINMENU_CLOSE = "close",
}
local PACK_FAMILY = { GLASS = "glass", FANTASY = "fantasy", CELESTIAL = "celestial" }
function ns.SoundPackFile(kit)
    if not (ns.db and ns.db.soundPack) then return nil end
    local kind = PACK_KIND[kit]
    if not kind then return nil end
    return ns.MEDIA .. "sounds\\" .. (PACK_FAMILY[ns.style] or "glass") .. "_" .. kind .. ".ogg"
end
-- (14.0) a sound of the pack that stands in for no game sound, by its own kind ("yell": a yell or a boss's line in a
-- chat bubble). Nothing with the pack off. Returns true when it played.
local PACK_OWN = { yell = true, party = true, warn = true, name = true }   -- (14.0, bubble idea 28: the chimes for a party line, a raid warning, your name)
function ns.SoundPackOwn(kind)
    if not (ns.db and ns.db.soundPack) or not PACK_OWN[kind] then return nil end
    return ns.MEDIA .. "sounds\\" .. (PACK_FAMILY[ns.style] or "glass") .. "_" .. kind .. ".ogg"
end
function ns.PlayPackSound(kind)
    local file = ns.SoundPackOwn(kind)
    if not (file and PlaySoundFile) then return false end
    local ok, played = pcall(PlaySoundFile, file, ns.SoundPackChannel and ns.SoundPackChannel() or "SFX")     -- (14.5, idea 201: the channel chosen)
    return ok and played ~= false
end
function ns.UISound(kit)
    local file = ns.SoundPackFile(kit)
    if file and PlaySoundFile then
        local ok, played = pcall(PlaySoundFile, file, ns.SoundPackChannel and ns.SoundPackChannel() or "SFX")     -- (14.5, idea 201: the channel chosen)
        if ok and played ~= false then return end       -- (not played, a file missing: the game's own sound below)
    end
    if PlaySound and SOUNDKIT and SOUNDKIT[kit] then pcall(PlaySound, SOUNDKIT[kit]) end
end
function ns:CreateCheckbox(parent, label, checked, onChange)
    local th = ns.theme
    -- A switch: a small track with a knob that sits left (off, gray) or right (on, in the accent
    -- color). Glass themes with rounded corners get a pill and a round knob; the rest are square.
    local c = CreateFrame("Button", nil, parent)
    c:SetSize(260, 22)
    local round = ns:CanRound()
    c.box = CreateFrame("Frame", nil, c, (not round) and ns.template or nil)
    local inLook = ns:InLook(c)              -- (12.3: in the settings window, a bigger switch with no outline)
    c.suiSwitch = inLook
    c.box:SetSize(inLook and 38 or 28, inLook and 22 or 14)
    c.box:SetPoint("LEFT", 0, 0)
    if round then
        c.fill = c.box:CreateTexture(nil, "BACKGROUND")
        c.fill:SetAllPoints()
        c.fill:SetTexture(ns.MEDIA .. "pill.tga")
        c.edge = c.box:CreateTexture(nil, "BORDER")
        c.edge:SetAllPoints()
        c.edge:SetTexture(ns.MEDIA .. "pill_edge.tga")
    else
        c.box:SetBackdrop(ns.BACKDROP)
    end
    c.tick = c.box:CreateTexture(nil, "OVERLAY")              -- the knob
    c.tick:SetSize(inLook and 16 or 10, inLook and 16 or 10)
    c.tick:SetTexture(round and (ns.MEDIA .. "dot.tga") or ns.FLAT)
    c.label = c:CreateFontString(nil, "OVERLAY")
    ns:Font(c.label, 12)
    c.label:SetPoint("LEFT", c.box, "RIGHT", inLook and 12 or 8, 0)
    c.label:SetJustifyH("LEFT")
    if c.label.SetWordWrap then c.label:SetWordWrap(false) end
    c.label:SetText(ns:Tr(label))
    -- The label keeps to the switch's own width: one too long in another language is cut short with
    -- "..." (and shown whole under the mouse) instead of running into whatever sits beside it.
    local function FitLabel(_, w)
        w = tonumber(w)
        if w and not ns:IsSecret(w) and w > 60 then c.label:SetWidth(w - (inLook and 50 or 36)) end        -- (the track, and the gap before the label)
    end
    c:HookScript("OnSizeChanged", FitLabel)
    if hooksecurefunc then                                   -- (and at once when it is given a width, before it is first drawn)
        hooksecurefunc(c, "SetWidth", function(self, w) FitLabel(self, w) end)
        hooksecurefunc(c, "SetSize", function(self, w) FitLabel(self, w) end)
    end
    FitLabel(c, 260)
    local function Draw(self, hover)
        local on = self.checked
        if inLook then                                        -- accent with a dark knob when on, a grey track and knob when off
            local role = on and "@accent" or (hover and "rim" or "track")
            if self.fill then
                ns:Paint(self.fill, "SetVertexColor", role, 1)
                self.edge:Hide()
            else
                ns:Paint(self.box, "SetBackdropColor", role, 1)
                ns:Paint(self.box, "SetBackdropBorderColor", role, 1)
            end
            ns:Paint(self.tick, "SetVertexColor", on and "window" or "dim", 1)
            ns:Paint(self.label, "SetTextColor", on and "text" or "dim")
            self.tick:ClearAllPoints()
            if on then self.tick:SetPoint("RIGHT", self.box, "RIGHT", -3, 0) else self.tick:SetPoint("LEFT", self.box, "LEFT", 3, 0) end
            return
        end
        local rim = (on or hover) and "@accent" or "@border"
        if self.fill then
            ns:Paint(self.fill, "SetVertexColor", on and "@accent" or "field", on and 0.32 or 1)
            ns:Paint(self.edge, "SetVertexColor", rim, 1)
        else
            ns:Paint(self.box, "SetBackdropColor", on and "@accent" or "field", on and 0.32 or 1)
            ns:Paint(self.box, "SetBackdropBorderColor", rim, 1)
        end
        ns:Paint(self.tick, "SetVertexColor", on and "@accent" or "faint", 1)
        ns:Paint(self.label, "SetTextColor", on and "text" or "dim")
        self.tick:ClearAllPoints()
        if on then self.tick:SetPoint("RIGHT", self.box, "RIGHT", -2, 0) else self.tick:SetPoint("LEFT", self.box, "LEFT", 2, 0) end
    end
    function c:SetChecked(v)
        self.checked = v and true or false
        Draw(self, false)
    end
    c:SetChecked(checked)
    c:SetScript("OnClick", function(self)
        self:SetChecked(not self.checked)
        ns.UISound(self.checked and "IG_MAINMENU_OPTION_CHECKBOX_ON" or "IG_MAINMENU_OPTION_CHECKBOX_OFF")
        if onChange then onChange(self.checked) end
    end)
    c:SetScript("OnEnter", function(self)
        Draw(self, true)
        if self.label.IsTruncated and ns.Yes(self.label:IsTruncated()) then        -- (a tooltip of its own, hooked on later, replaces this)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(self.label:GetText() or "", 1, 1, 1, 1, true)
            GameTooltip:Show()
            self.suiTipShown = true
        end
    end)
    c:SetScript("OnLeave", function(self)
        Draw(self, false)
        if self.suiTipShown then self.suiTipShown = nil; GameTooltip:Hide() end
    end)
    ns:IndexOption(label, c)
    if ns.StarcutSwitch then ns:StarcutSwitch(c) end                    -- (14.0, Starcut: the knob is a cut gem)
    return c
end

-- Scroll frame with a thin indicator ---------------------------------------------
function ns:CreateScroll(parent, width)
    local sf = CreateFrame("ScrollFrame", nil, parent)
    local content = CreateFrame("Frame", nil, sf)
    content:SetSize(width or 200, 10)
    sf:SetScrollChild(content)
    sf:EnableMouseWheel(true)

    local thumb = sf:CreateTexture(nil, "OVERLAY")
    thumb:SetTexture(ns.FLAT)
    ns:Paint(thumb, "SetVertexColor", "@accent", 0.6)
    thumb:SetWidth(3)
    if ns.StarcutThumb then ns:StarcutThumb(thumb, sf) end              -- (14.0, Starcut: a gem on the thumb)

    local function UpdateThumb()
        local viewH, contentH = sf:GetHeight(), content:GetHeight()
        if not viewH or viewH <= 0 or contentH <= viewH then thumb:Hide() return end
        local range = sf:GetVerticalScrollRange() or 0
        local cur = sf:GetVerticalScroll() or 0
        local h = math.max(24, viewH * viewH / contentH)
        local off = (range > 0) and (cur / range) * (viewH - h) or 0
        thumb:SetHeight(h)
        thumb:ClearAllPoints()
        thumb:SetPoint("TOPRIGHT", sf, "TOPRIGHT", 0, -off)
        thumb:Show()
    end
    sf:SetScript("OnMouseWheel", function(self, delta)
        local range = self:GetVerticalScrollRange() or 0
        self:SetVerticalScroll(math.max(0, math.min(range, (self:GetVerticalScroll() or 0) - delta * 42)))
    end)
    sf:SetScript("OnVerticalScroll", UpdateThumb)
    sf:SetScript("OnScrollRangeChanged", UpdateThumb)
    function sf:SetContentHeight(h)
        content:SetHeight(math.max(h, 10))
        UpdateThumb()
    end
    return sf, content
end

-- Movable, scalable panels (/fgui move) ----------------------------------------------
ns.movables = {}
ns.moving = false

local function ValidPos(pos)
    return type(pos) == "table" and type(pos[1]) == "string" and type(pos[2]) == "string"
       and type(pos[3]) == "number" and type(pos[4]) == "number"
end

local function ClampScale(v)
    v = tonumber(v)
    if not v then return nil end
    return math.max(0.5, math.min(2, v))
end

-- Undo ---------------------------------------------------------------------------------------------------------
-- Every change to where a panel sits or how big it is (a drag, a nudge, Center, Reset, a scale
-- slider, a role layout) first notes how things were. Undo puts the most recent change back. The
-- notes are kept for the session, thirty deep.
--   * a run of nudges on one panel, or one drag of a scale slider, counts as a single step
--   * a step may cover several panels at once (a role layout moves many)
ns.undoStack = {}
local function CopyPos(pos) return ValidPos(pos) and { pos[1], pos[2], pos[3], pos[4] } or false end
function ns:PushUndo(keys, what, label)
    if type(keys) ~= "table" then keys = { keys } end
    local top, now = ns.undoStack[#ns.undoStack], GetTime()
    if what and top and top.what == what and top.first == keys[1] and now - top.at < 2 then
        top.at = now                                         -- still the same nudge-nudge-nudge, or the same slider drag
        return top
    end
    local step = { what = what, label = label, at = now, first = keys[1], panels = {} }
    for _, key in ipairs(keys) do
        step.panels[#step.panels + 1] = {
            key = key, pos = CopyPos(ns.db.pos[key]), scale = ns.db.scale[key] or false,
            show = (type(ns.db.panelShow) == "table" and ns.db.panelShow[key]) or false,
        }
    end
    ns.undoStack[#ns.undoStack + 1] = step
    while #ns.undoStack > 30 do table.remove(ns.undoStack, 1) end
    if ns.RefreshMoveBar then ns:RefreshMoveBar() end
    return step
end
local FindMovable                                            -- (defined further down)
function ns:Undo()
    local step = ns.undoStack[#ns.undoStack]
    if not step then ns:Print("Nothing to undo."); return false end
    if InCombatLockdown() then ns:Print("Panels can't be moved in combat."); return false end
    ns.undoStack[#ns.undoStack] = nil
    for _, was in ipairs(step.panels) do
        ns.db.pos[was.key] = was.pos or nil
        ns.db.scale[was.key] = was.scale or nil
        if type(ns.db.panelShow) ~= "table" then ns.db.panelShow = {} end
        ns.db.panelShow[was.key] = was.show or nil
        local m = FindMovable(was.key)
        if m then
            m.frame:SetScale(ClampScale(was.scale) or 1)
            if was.pos then
                m.frame:ClearAllPoints()
                m.frame:SetPoint(was.pos[1], UIParent, was.pos[2], was.pos[3], was.pos[4])
                if m.onMoved then pcall(m.onMoved) end
            elseif m.onReset then
                pcall(m.onReset)                             -- it had never been moved: back to the game's own place
            elseif m.home then
                m.frame:ClearAllPoints()
                m.frame:SetPoint(m.home[1], UIParent, m.home[2], m.home[3], m.home[4])
            end
        end
    end
    ns:PanelShowTick()
    if ns.RefreshMoveBar then ns:RefreshMoveBar() end
    if ns.RefreshPanelMenu then ns:RefreshPanelMenu() end
    ns:Print("Undone: %s.", ns:Tr(tostring(step.label or "the last change")))
    return true
end

-- Snapping to other panels ---------------------------------------------------------------------------------
-- rect and each of others: { left, right, top, bottom } in screen units. Returns how far to shift
-- rect, across and up, so that one of its edges meets an edge of another panel: its left against
-- their left or right, its top against their top or bottom, and so on. Only the nearest edge on
-- each axis counts, and only within `reach`; a panel has to overlap or nearly overlap the other on
-- the opposite axis, so that things on far sides of the screen do not pull on each other.
function ns.SnapToPanels(rect, others, reach)
    reach = reach or 10
    local bestX, bestY
    local function near(a1, a2, b1, b2) return a1 <= b2 + 40 and b1 <= a2 + 40 end
    for _, o in ipairs(others) do
        if near(rect[4], rect[3], o[4], o[3]) then           -- level with it: line up left and right edges
            for _, mine in ipairs({ rect[1], rect[2] }) do
                for _, theirs in ipairs({ o[1], o[2] }) do
                    local d = theirs - mine
                    if math.abs(d) <= reach and (not bestX or math.abs(d) < math.abs(bestX)) then bestX = d end
                end
            end
        end
        if near(rect[1], rect[2], o[1], o[2]) then           -- above or below it: line up top and bottom edges
            for _, mine in ipairs({ rect[3], rect[4] }) do
                for _, theirs in ipairs({ o[3], o[4] }) do
                    local d = theirs - mine
                    if math.abs(d) <= reach and (not bestY or math.abs(d) < math.abs(bestY)) then bestY = d end
                end
            end
        end
    end
    return bestX or 0, bestY or 0
end
-- A frame's edges in screen units, or nil if it has no place yet.
local function ScreenRect(frame)
    local l, b, w, h = frame:GetLeft(), frame:GetBottom(), frame:GetWidth(), frame:GetHeight()
    local fs, us = frame:GetEffectiveScale(), UIParent:GetEffectiveScale()
    if type(l) ~= "number" or type(b) ~= "number" or type(w) ~= "number" or type(h) ~= "number" or type(fs) ~= "number" or type(us) ~= "number" or us <= 0 then return nil end
    local k = fs / us
    return { l * k, (l + w) * k, (b + h) * k, b * k }
end

-- (14.0) Under Starcut, move mode marks the point each panel is held by with a small diamond (and the
-- grid's centre with a bigger one). The point is the panel's own first anchor: "CENTER" once it was dragged.
local VALID_POINTS = { TOPLEFT = true, TOP = true, TOPRIGHT = true, LEFT = true, CENTER = true, RIGHT = true, BOTTOMLEFT = true, BOTTOM = true, BOTTOMRIGHT = true }
function ns.MoveAnchorPoint(frame)
    local ok, point = pcall(function() return frame:GetPoint(1) end)
    if ok and type(point) == "string" and VALID_POINTS[point] then return point end
    return "CENTER"
end
function ns.MoveAnchorsOn() return ns.StarcutFrames() and true or false end
local function MoveDiamond(parent, size, layer)
    local back = parent:CreateTexture(nil, layer or "OVERLAY", nil, 6)
    back:SetTexture(ns.MEDIA .. "starcut\\diamond")
    back:SetSize(size + 4, size + 4)
    ns:Paint(back, "SetVertexColor", "@bg", 0.95)
    local gem = parent:CreateTexture(nil, layer or "OVERLAY", nil, 7)
    gem:SetTexture(ns.MEDIA .. "starcut\\diamond")
    gem:SetSize(size, size)
    gem:SetPoint("CENTER", back, "CENTER", 0, 0)
    ns:Paint(gem, "SetVertexColor", "@accent", 1)
    return back, gem
end
function ns:PlaceMoveAnchor(m)
    local ov = m and m.overlay
    if not ov then return false end
    local on = ns.MoveAnchorsOn()
    if on and not ov.scAnchor then ov.scAnchor, ov.scAnchorGem = MoveDiamond(ov, 10) end
    local d = ov.scAnchor
    if not d then return false end
    if on then
        d:ClearAllPoints()
        d:SetPoint("CENTER", ov, ns.MoveAnchorPoint(m.frame), 0, 0)
    end
    d:SetShown(on); ov.scAnchorGem:SetShown(on)
    return on
end
function ns:PlaceMoveAnchors()
    local n = 0
    for _, m in ipairs(ns.movables or {}) do if ns:PlaceMoveAnchor(m) then n = n + 1 end end
    local g = ns.grid
    if g then
        local on = ns.MoveAnchorsOn()
        if on and not g.scCentre then g.scCentre, g.scCentreGem = MoveDiamond(g, 14, "ARTWORK"); g.scCentre:SetPoint("CENTER", g, "CENTER", 0, 0) end
        if g.scCentre then g.scCentre:SetShown(on); g.scCentreGem:SetShown(on) end
    end
    return n
end

function ns:RegisterMovable(frame, key, label)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    local home                                           -- where the panel sits when it has never been moved
    do
        local ok, point, _, relPoint, x, y = pcall(frame.GetPoint, frame, 1)
        if ok and type(point) == "string" and type(x) == "number" then home = { point, relPoint or point, x, y } end
    end
    local pos = ns.db.pos[key]
    if ValidPos(pos) then
        frame:ClearAllPoints()
        frame:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
    end
    local scale = ClampScale(ns.db.scale[key])
    if scale then frame:SetScale(scale) end

    local entry = { frame = frame, key = key, label = label or key, home = home, feature = ns.startingModule }
    local ov = CreateFrame("Frame", nil, UIParent, ns.template)
    ov:SetAllPoints(frame)
    ov:SetFrameStrata("DIALOG")
    ov:SetBackdrop(ns.BACKDROP)
    ov:SetBackdropColor(0.75, 0.55, 0.15, 0.45)
    ov:SetBackdropBorderColor(1, 0.82, 0.4, 1)
    ov:EnableMouse(true)
    ov:RegisterForDrag("LeftButton")
    local t = ov:CreateFontString(nil, "OVERLAY")
    ns:Font(t, 12)
    t:SetPoint("CENTER")
    t:SetText(ns:Tr(label or key))                            -- (the panel's name in your language)
    ov:SetScript("OnDragStart", function()
        ns:PushUndo(key, nil, format(ns:Tr("moved %s"), ns:Tr(tostring(label or key))))
        frame:StartMoving()
    end)
    ov:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        -- snap to an 8-unit grid, and to the screen's centre lines when close (hold Shift to place freely)
        local cx, cy = frame:GetCenter()
        local ux, uy = UIParent:GetCenter()
        if not IsShiftKeyDown() and type(cx) == "number" and type(ux) == "number" then
            local fs, us = frame:GetEffectiveScale(), UIParent:GetEffectiveScale()
            local dx, dy = (cx * fs - ux * us) / us, (cy * fs - uy * us) / us       -- offset from centre, in screen units
            local function snap(v)
                if math.abs(v) < 12 then return 0 end
                return math.floor(v / 8 + 0.5) * 8
            end
            local scale = frame:GetScale()
            if type(scale) ~= "number" or scale <= 0 then scale = 1 end
            local sx, sy = snap(dx), snap(dy)
            -- then to the edges of other panels, when one is close (this wins over the grid)
            if ns.db.snapPanels ~= false then
                local w, h = frame:GetWidth(), frame:GetHeight()
                if type(w) == "number" and type(h) == "number" then
                    local hw, hh = w * fs / us / 2, h * fs / us / 2
                    local mine = { ux + sx - hw, ux + sx + hw, uy + sy + hh, uy + sy - hh }
                    local others = {}
                    for _, other in ipairs(ns.movables) do
                        if other.frame ~= frame and not other.ruleHidden then
                            local okS, shown = pcall(other.frame.IsShown, other.frame)
                            local r = okS and shown and ScreenRect(other.frame)
                            if r then others[#others + 1] = r end
                        end
                    end
                    local ax, ay = ns.SnapToPanels(mine, others, 10)
                    sx, sy = sx + ax, sy + ay
                end
            end
            frame:ClearAllPoints()
            frame:SetPoint("CENTER", UIParent, "CENTER", sx / scale, sy / scale)
        end
        local point, _, relPoint, x, y = frame:GetPoint()
        ns.db.pos[key] = { point, relPoint, x, y }
        if entry.onMoved then pcall(entry.onMoved) end      -- (action bars follow their handle)
        pcall(ns.PlaceMoveAnchor, ns, entry)                -- (14.0)
    end)
    ov:SetScript("OnMouseUp", function(self, button)
        if button == "RightButton" then ns:OpenPanelMenu(key) end      -- this panel's own settings
    end)
    ov:Hide()
    entry.overlay = ov
    table.insert(ns.movables, entry)
    return entry
end

-- "BoE" for an item in a bag that binds when equipped and is not bound yet (so it can still be sold
-- or traded). info is what the game says about that bag slot. Anything unknown or hidden: no tag.
function ns:BindTag(info)
    if not ns.db.bagBoE or type(info) ~= "table" then return "" end
    local link, bound = info.hyperlink, info.isBound
    if type(link) ~= "string" or ns:IsSecret(link) or ns:IsSecret(bound) or bound then return "" end
    local ok, bindType = pcall(function() return (select(14, ns:GetItemInfo(link))) end)
    if ok and not ns:IsSecret(bindType) and bindType == 2 then return "BoE" end
    return ""
end

-- Finding a setting --------------------------------------------------------------------------------------------
-- While the options window is being built, every labelled control notes itself here with the tab it
-- is on. ns:SearchOptions then finds settings on any tab by a word from their label (or, for the
-- switches on the Features tab, from their description).
ns.optionIndex = {}
function ns:IndexOption(label, frame, words)
    if not ns.indexingTab or type(label) ~= "string" or #label < 3 then return end
    ns.optionIndex[#ns.optionIndex + 1] = { tab = ns.indexingTab, label = label, frame = frame, words = words, head = ns.indexingHead }
end
function ns:SearchOptions(query, limit)
    local out = {}
    if type(query) ~= "string" then return out end
    query = strlower((query:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " ")))
    if #query < 2 then return out end
    limit = math.max(0, math.floor(tonumber(limit) or 10))
    if limit==0 then return out end
    if ns.optUI and ns.optUI.IndexHosts then ns.optUI.IndexHosts() end
    local tokens = {}
    for word in query:gmatch("%S+") do tokens[#tokens+1]=word end
    local buckets, best, order = {{},{},{},{},{}}, {}, {}
    local function AllWords(text)
        if #tokens < 2 then return false end
        for _, word in ipairs(tokens) do if not text:find(word, 1, true) then return false end end
        return true
    end
    for _, entry in ipairs(ns.optionIndex) do
        local shown = ns:Tr(entry.label)
        local text = strlower(shown)
        local feature = type(entry.frame) == "table" and rawget(entry.frame, "key")
        local id = type(feature)=="string" and ("key:" .. feature) or (entry.tab .. "|" .. text .. "|" .. tostring(entry.head or ""))
        if not (feature and ns.FeatureHidden and ns:FeatureHidden(feature)) then
            local at = text:find(query, 1, true)
            local rank
            if text == query then rank = 1
            elseif at == 1 then rank = 2
            elseif at then rank = 3
            else
                local english = strlower(entry.label)
                local words = type(entry.words) == "string" and entry.words or ""
                local frameWords = type(entry.frame) == "table" and type(entry.frame.words)=="string" and entry.frame.words or ""
                local combined = text .. " " .. english .. " " .. strlower(words .. " " .. frameWords)
                if english == query then rank=1
                elseif english:find(query,1,true)==1 then rank=2
                elseif english:find(query,1,true) or AllWords(text .. " " .. english) then rank=4
                elseif combined:find(query,1,true) or AllWords(combined) then rank=5 end
            end
            if rank and (not best[id] or rank < best[id].rank) then
                if not best[id] then order[#order+1] = id end
                best[id] = {rank=rank, tab=entry.tab, label=shown, frame=entry.frame, head=entry.head}
            end
        end
    end
    -- Resolve aliases before limiting results: an early description hit must not hide a later exact name.
    for _, id in ipairs(order) do
        local hit = best[id]
        local list = buckets[hit.rank]
        if #list < limit then list[#list+1] = hit end
    end
    for _,list in ipairs(buckets) do
        for _,hit in ipairs(list) do
            if #out>=limit then return out end
            out[#out+1]=hit
        end
    end
    return out
end

-- The clock -------------------------------------------------------------------------------------------------
-- One function for every clock the add-on shows (info bar, minimap): 24-hour or 12-hour, and your
-- computer's time or the game server's.
function ns.FormatClock(hour, minute, twelve)
    hour, minute = math.floor(tonumber(hour) or 0) % 24, math.floor(tonumber(minute) or 0) % 60
    if not twelve then return format("%02d:%02d", hour, minute) end
    local h = hour % 12
    return format("%d:%02d%s", h == 0 and 12 or h, minute, hour >= 12 and "pm" or "am")
end
function ns:ClockText()
    local hour, minute
    if ns.db.clockServer and type(GetGameTime) == "function" then
        local ok, h, m = pcall(GetGameTime)
        if ok and type(h) == "number" and type(m) == "number" then hour, minute = h, m end
    end
    if not hour then
        local now = date("*t")
        hour, minute = now.hour, now.min
    end
    return ns.FormatClock(hour, minute, ns.db.clock12)
end

-- Safe mode ---------------------------------------------------------------------------------------------------
-- A way back for someone whose screen has gone wrong: the interface reloads with every feature left
-- unstarted. The choice is kept until it is undone, so it survives further reloads and relogging.
function ns:SetSafeMode(on)
    if not ns.root then return false end
    on = on and true or false
    if (ns.root.safeMode and true or false) == on then return false end
    ns.root.safeMode = on or nil
    return true
end
function ns:ShowSafeBanner()
    if ns.safeBanner then ns.safeBanner:Show(); return ns.safeBanner end
    local f = CreateFrame("Frame", "FantasyGlassUISafeMode", UIParent, ns.template)
    f:SetSize(560, 74)
    f:SetPoint("TOP", UIParent, "TOP", 0, -90)
    f:SetFrameStrata("DIALOG")
    f:SetBackdrop(ns.BACKDROP)
    ns:Paint(f, "SetBackdropColor", "@bg", 1)
    ns:Paint(f, "SetBackdropBorderColor", "@accent", 1)
    local title = ns:NewText(f, 14, "LEFT", true)
    title:SetPoint("TOPLEFT", 14, -10)
    title:SetText("Fantasy Glass UI: " .. ns:Tr("safe mode"))
    ns:Paint(title, "SetTextColor", "@accent")
    local body = f:CreateFontString(nil, "OVERLAY")
    ns:Font(body, 11)
    body:SetPoint("TOPLEFT", 14, -32)
    body:SetWidth(330)
    body:SetJustifyH("LEFT")
    body:SetWordWrap(true)
    body:SetText(ns:Tr("Every feature is off. Switch off whatever was causing trouble in the options, then leave safe mode."))
    ns:Paint(body, "SetTextColor", "text")
    local leave = ns:CreateButton(f, "Leave safe mode", 130, 24)
    ns:ReloadButton(leave, function() ns:SetSafeMode(false) end)      -- (already off: reloading still finishes it)
    leave:SetPoint("BOTTOMRIGHT", -12, 12)
    ns:ButtonTip(leave, "Turn your features back on and reload.")
    local options = ns:CreateButton(f, "Options", 70, 24, function() ns:ToggleConfig() end)
    options:SetPoint("RIGHT", leave, "LEFT", -6, 0)
    ns.safeBanner = f
    return f
end

-- A scrolling area ------------------------------------------------------------------------------------------
-- For a page or a picker that holds more than fits. Returns the area (place it like any frame) and
-- the sheet inside it (build on it exactly as on a page). Roll the mouse wheel to scroll; a thin
-- bar at the right shows where you are, and is there only when there is something to scroll to.
--   area:SetContentHeight(h)   how tall the sheet's contents are
--   area:ScrollTo(y)           put that distance from the top of the sheet at the top of the area
--   area:ScrollToShow(top, h)  scroll just far enough that a piece at `top`, `h` tall, is in view
function ns:ScrollArea(parent, width, height)
    local area = CreateFrame("ScrollFrame", nil, parent)
    if width and height then area:SetSize(width, height) end
    local sheet = CreateFrame("Frame", nil, area)
    sheet:SetSize(width or 100, height or 100)
    area:SetScrollChild(sheet)

    local track = parent:CreateTexture(nil, "ARTWORK")
    track:SetTexture(ns.FLAT)
    track:SetWidth(3)
    track:SetPoint("TOPLEFT", area, "TOPRIGHT", 5, 0)
    track:SetPoint("BOTTOMLEFT", area, "BOTTOMRIGHT", 5, 0)
    ns:Paint(track, "SetVertexColor", "trough", 0.9)
    local thumb = parent:CreateTexture(nil, "OVERLAY")
    thumb:SetTexture(ns.FLAT)
    thumb:SetWidth(3)
    ns:Paint(thumb, "SetVertexColor", "@accent", 0.9)
    if ns.StarcutThumb then ns:StarcutThumb(thumb, parent) end          -- (14.0, Starcut: a gem on the thumb)
    local shade = ns.ChromeScrollShadow and ns.ChromeScrollShadow(area)   -- (14.0) shadows where there is more (WindowChrome.lua)

    local offset, content = 0, 0
    local band                                                -- { top, height }: only this slice of the sheet is reachable
    local function View()
        local h = ns.SafeHeight(area)                       -- (14.5)
        return (type(h) == "number" and h > 0) and h or (height or 100)
    end
    local function Apply()
        local view = View()
        local least = band and band.top or 0
        local total = band and (band.top + band.height) or content
        local most = math.max(least, total - view)
        offset = math.max(least, math.min(most, offset))
        area:SetVerticalScroll(offset)
        if most <= least then
            track:Hide(); thumb:Hide()
        else
            local size = math.max(16, view * view / math.max(1, total - least))
            thumb:SetHeight(size)
            thumb:ClearAllPoints()
            thumb:SetPoint("TOPLEFT", area, "TOPRIGHT", 5, -((offset - least) / (most - least)) * (view - size))
            track:Show(); thumb:Show()
        end
        area.offset, area.most, area.least = offset, most, least
        if shade then pcall(shade, offset, least, most) end
        if area.OnViewportChanged then area.OnViewportChanged() end
    end
    area:EnableMouseWheel(true)
    area:SetScript("OnMouseWheel", function(_, delta) offset = offset - (tonumber(delta) or 0) * 42; Apply() end)
    area:HookScript("OnShow", Apply)
    area:HookScript("OnSizeChanged", function(_, w)
        if type(w) == "number" and w > 0 then sheet:SetWidth(w) end
        Apply()
    end)
    function area:SetContentHeight(h)
        content = tonumber(h) or 0
        sheet:SetHeight(math.max(1, content))
        Apply()
    end
    function area:ScrollTo(y) offset = tonumber(y) or 0; Apply() end
    function area:ScrollToShow(top, h)
        local view = View()
        top, h = tonumber(top) or 0, tonumber(h) or 0
        if top < offset then offset = top elseif top + h > offset + view then offset = top + h - view end
        Apply()
    end
    function area:Scroll(delta) offset = offset + (tonumber(delta) or 0); Apply() end
    -- Show one slice of the sheet and nothing else: from `top` down, `height` tall (nil, nil: all of it).
    -- Make the area itself no taller than the slice, or what follows the slice shows under it.
    function area:SetBand(top, h)
        if top == nil then band = nil else band = { top = math.max(0, tonumber(top) or 0), height = math.max(1, tonumber(h) or 1) } end
        offset = band and band.top or 0
        area.band = band
        Apply()
    end
    sheet.area = area
    Apply()
    return area, sheet
end

-- Moving one of the game's own frames ---------------------------------------------------------------------
-- Action bars, the buff frame and the like belong to the game, and the game places them. Such a frame
-- is "adopted": it gets a handle of ours that simply sits on top of it. Nothing changes until the
-- handle is dragged in move mode. From then on the frame is pinned to its handle, and put back there
-- whenever the game places it again. "Reset" in the handle's right-click menu hands it back to the
-- game. These frames often can't be re-placed during combat, so a change the game makes mid-fight
-- is corrected as the fight ends.
--   note    shown in the handle's menu in place of a scale slider (these are sized elsewhere)
--   corner  true: pin the frame by the corner the game anchors it with, so a frame that grows and
--           shrinks (buffs coming and going) keeps that corner still. Otherwise it is pinned by its centre.
ns.adopted = {}
-- Holding a protected frame where you put it, through a fight.
--
-- The game re-lays its action bars whenever one of them changes: a stance or aura bar appearing, a pet
-- bar, a vehicle. Out of combat the add-on simply puts an adopted bar back. In combat it cannot: an
-- add-on may not move an action bar during a fight, so the bar sat in the game's default place until
-- the fight ended.
--
-- What can be done is to set, beforehand, the frame's "keep on screen" rule. Every frame has one, with
-- a margin on each side. With the margins chosen so that the kept-on-screen box is exactly the size
-- of the screen when the frame is in its assigned spot, that spot is the only place the game's own
-- layout engine will let the frame be - whoever tries to move it, and whenever.
function ns.PinInsets(left, right, top, bottom, screenW, screenH)
    return -left, screenW - right, screenH - top, -bottom
end
local function AdoptUnpin(info)
    if not info.pinned or InCombatLockdown() then return false end
    local frame, was = info.bar, info.clampWas or { clamped = false, 0, 0, 0, 0 }
    pcall(frame.SetClampRectInsets, frame, was[1] or 0, was[2] or 0, was[3] or 0, was[4] or 0)
    pcall(frame.SetClampedToScreen, frame, was.clamped and true or false)
    info.pinned, info.pinRect = nil, nil
    return true
end
local function AdoptPin(info)
    local frame = info.bar
    if InCombatLockdown() or ns.moving or not info.attached then return false end
    if not (frame.SetClampedToScreen and frame.SetClampRectInsets and frame.IsProtected and frame.GetLeft) then return false end
    local okP, protected = pcall(frame.IsProtected, frame)
    if not (okP and protected) then return false end          -- (anything else is put back the moment the game moves it)
    local function num(fn, obj)
        local ok, v = pcall(fn, obj)
        if ok and type(v) == "number" and not ns:IsSecret(v) then return v end
    end
    local left, right, top, bottom = num(frame.GetLeft, frame), num(frame.GetRight, frame), num(frame.GetTop, frame), num(frame.GetBottom, frame)
    local scale, ui = num(frame.GetEffectiveScale, frame), num(UIParent.GetEffectiveScale, UIParent)
    local w, h = num(UIParent.GetWidth, UIParent), num(UIParent.GetHeight, UIParent)
    if not (left and right and top and bottom and scale and ui and w and h) or scale <= 0 then return false end
    if not info.clampWas then                                -- how the game had it, for "Reset"
        local was = { clamped = false, 0, 0, 0, 0 }
        local okC, clamped = pcall(frame.IsClampedToScreen, frame)
        was.clamped = okC and clamped == true
        if frame.GetClampRectInsets then
            local ok, a, b, c, d = pcall(frame.GetClampRectInsets, frame)
            if ok and type(a) == "number" and type(b) == "number" and type(c) == "number" and type(d) == "number" then was[1], was[2], was[3], was[4] = a, b, c, d end
        end
        info.clampWas = was
    end
    local l, r, t, b = ns.PinInsets(left, right, top, bottom, w * ui / scale, h * ui / scale)
    if not (pcall(frame.SetClampRectInsets, frame, l, r, t, b) and pcall(frame.SetClampedToScreen, frame, true)) then return false end
    info.pinned = true
    info.pinRect = { left, bottom }
    return true
end
-- Did a pinned frame stay put? (Looked at a moment after the game has tried to move it in a fight.)
local function AdoptCheckPin(info)
    if not info.pinned or not info.pinRect then return end
    local frame = info.bar
    local okL, left = pcall(frame.GetLeft, frame)
    local okB, bottom = pcall(frame.GetBottom, frame)
    if not (okL and okB and type(left) == "number" and type(bottom) == "number") or ns:IsSecret(left) or ns:IsSecret(bottom) then return end
    if math.abs(left - info.pinRect[1]) > 2 or math.abs(bottom - info.pinRect[2]) > 2 then
        info.pinSlipped = (info.pinSlipped or 0) + 1
    else
        info.pinHeld = (info.pinHeld or 0) + 1
    end
end
-- For the self-check: each frame moved off its default place, and how it fared in fights.
function ns:AdoptedReport()
    local out = {}
    for _, info in ipairs(ns.adopted) do
        if info.attached then
            local line = info.key .. ": " .. (info.pinned and "held in place through fights" or "put back after a fight (not a frame the game locks, or it could not be measured)")
            if info.movedInCombat then
                line = line .. format("; the game moved it %d times during fights", info.movedInCombat)
                if info.pinned or info.pinHeld or info.pinSlipped then
                    line = line .. format(" - it stayed put %d times, slipped %d times", info.pinHeld or 0, info.pinSlipped or 0)
                end
            end
            out[#out + 1] = line
        end
    end
    return out
end
-- The game's Edit Mode frames (its bars, buff rows and others) have their own SetPoint and
-- ClearAllPoints, written in Lua, that note things about the frame as they move it. Called from an
-- add-on, those notes are left "touched by an add-on", and in a fight the game's own layout, reading
-- them, is refused when it moves or shows those frames ("Interface action failed"). Such frames also
-- keep the plain versions as SetPointBase and ClearAllPointsBase: the add-on moves them with those.
local function Raw(frame, name)
    local f = frame[name .. "Base"]
    if type(f) == "function" then return f end
    return frame[name]
end
ns.RawFrameCall = Raw
local function AdoptAttach(info)
    if not ns.db.pos[info.key] then return end
    if InCombatLockdown() then info.pending = true; return end
    info.pending = nil
    AdoptUnpin(info)                                         -- (measured and pinned afresh below)
    local frame, holder = info.bar, info.holder
    if not info.original then                                -- remember where the game had it, for "Reset"
        info.original = {}
        local count = frame.GetNumPoints and frame:GetNumPoints() or 0
        for i = 1, (type(count) == "number" and count or 0) do info.original[i] = { frame:GetPoint(i) } end
    end
    if not info.attached then                                -- first time: the handle stops following the frame
        local pos = ns.db.pos[info.key]
        holder:ClearAllPoints()
        holder:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
    end
    local w, h, scale = frame:GetWidth(), frame:GetHeight(), frame:GetScale()
    if type(w) == "number" and type(h) == "number" and w > 0 and h > 0 then
        if type(scale) ~= "number" or scale <= 0 then scale = 1 end
        holder:SetSize(w * scale, h * scale)
    end
    local pin = "CENTER"
    if info.corner and info.original[1] and type(info.original[1][1]) == "string" then pin = info.original[1][1] end
    info.busy = true
    Raw(frame, "ClearAllPoints")(frame)
    Raw(frame, "SetPoint")(frame, pin, holder, pin, 0, 0)
    info.busy = nil
    info.attached = true
    AdoptPin(info)
end
local function AdoptRelease(info)
    if not info.attached then return end
    if InCombatLockdown() then info.releasePending = true; return end
    AdoptUnpin(info)
    info.attached, info.releasePending = nil, nil
    local frame, holder = info.bar, info.holder
    info.busy = true
    Raw(frame, "ClearAllPoints")(frame)
    for _, p in ipairs(info.original or {}) do pcall(Raw(frame, "SetPoint"), frame, p[1], p[2], p[3], p[4], p[5]) end
    info.busy = nil
    holder:ClearAllPoints()
    holder:SetAllPoints(frame)                               -- the handle follows the frame again
end
local adoptWatcher
function ns:AdoptGameFrame(frame, key, label, note, corner)
    if type(frame) ~= "table" or not frame.SetPoint or not frame.GetCenter or not ns:Usable(frame) then return nil end
    for _, known in ipairs(ns.adopted) do if known.key == key then return known, known.entry end end
    local holder = CreateFrame("Frame", "FantasyGlassUIHandle_" .. key, UIParent)
    holder:SetSize(200, 40)
    holder:SetAllPoints(frame)
    local saved = ns.db.pos[key]
    local entry = ns:RegisterMovable(holder, key, label)
    if not saved then                                        -- registering must not pull the handle off an unmoved frame
        holder:ClearAllPoints()
        holder:SetAllPoints(frame)
    end
    local info = { key = key, bar = frame, holder = holder, entry = entry, corner = corner and true or false }
    entry.adopted = true                                     -- (its handle is ours, the frame is the game's)
    entry.noScale = note or "This belongs to the game, which sets its size."
    entry.onMoved = function() AdoptAttach(info) end
    entry.onReset = function() AdoptRelease(info) end
    if hooksecurefunc then
        pcall(hooksecurefunc, frame, "SetPoint", function()
            if not info.attached or info.busy then return end
            if InCombatLockdown() then
                info.pending = true
                info.movedInCombat = (info.movedInCombat or 0) + 1
                ns:After(0.3, function() pcall(AdoptCheckPin, info) end)
            else
                ns:After(0.05, function() AdoptAttach(info) end)
            end
        end)
    end
    ns.adopted[#ns.adopted + 1] = info
    info.Pin, info.Unpin = function() return AdoptPin(info) end, function() return AdoptUnpin(info) end
    if not adoptWatcher then
        adoptWatcher = CreateFrame("Frame")
        for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "EDIT_MODE_LAYOUTS_UPDATED", "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED" }) do
            pcall(adoptWatcher.RegisterEvent, adoptWatcher, e)
        end
        adoptWatcher:SetScript("OnEvent", ns:Guard("Skin events", function(_, event)
            ns:After(event == "PLAYER_REGEN_ENABLED" and 0.1 or 1, function()
                for _, known in ipairs(ns.adopted) do
                    if known.releasePending then pcall(AdoptRelease, known)
                    elseif ns.db.pos[known.key] and (event ~= "PLAYER_REGEN_ENABLED" or known.pending) then pcall(AdoptAttach, known) end
                end
            end)
        end))
    end
    if saved then ns:After(1, function() pcall(AdoptAttach, info) end) end      -- a place saved earlier: take it up
    return info, entry
end

-- Panel settings (right-click a panel in move mode) ---------------------------------------------------
-- Scale, fine nudging, centring, back to where it started, and switching its feature off: the things
-- you want while arranging, without going back to the options window.
local PANEL_FEATURE = {                                  -- which feature switch a panel belongs to
    minimap = "minimap", infobar = "infobar", tracker = "questTracker", roleHUD = "roleHUD", raid = "raidFrames",
    playerCast = "playerCast", swing = "swingTimer", alerts = "buffAlerts", totems = "totems",
    imbue = "imbueReminder", aggro = "aggroWarn", Buffs = "auraBars", Debuffs = "auraBars", xpBar = "xpBar",
    raidTools = "raidTools", lootRoll = "lootRoll", bags = "bagWindow", bank = "bankWindow", menu = "actionBars",
    meter = "damageMeter", combatAlert = "combatAlert", consumables = "consumeBar", cooldownPulse = "cooldownPulse", missingBuffs = "buffMissing", questGuide = "questGuide", lossOfControl = "locAlert", bossTimer = "bossTimer",
    openAll = "openAll", travel = "travelBar", flight = "flightTimer", talkingHead = "talkingHeadMove", buttonBag = "buttonBag", toasts = "toasts", brokers = "infobarPlugins", mirror = "mirrorBars",
    gameBuffs = "auraBars", gameDebuffs = "auraBars", combatTimer = "combatTimer",
}
local function PanelGroup(key)                           -- the four party frames are sized and switched as one
    if key:find("^ufParty") then return { "ufParty1", "ufParty2", "ufParty3", "ufParty4" }, "ufParty" end
    if key:find("^ufBoss") then return { "ufBoss1", "ufBoss2", "ufBoss3", "ufBoss4", "ufBoss5" }, "ufBoss" end
    if key:find("^ufArena") then return { "ufArena1", "ufArena2", "ufArena3", "ufArena4", "ufArena5" }, "ufArena" end
    return { key }, PANEL_FEATURE[key] or (key:find("^uf") and "unitFrames") or (key:find("^bar_") and "actionBars") or nil
end
FindMovable = function(key)
    for _, m in ipairs(ns.movables) do if m.key == key then return m end end
end
function ns:FindMovable(key) return FindMovable(key) end

-- The actions, usable without the menu (and by tests).
function ns:NudgePanel(key, dx, dy)
    local m = FindMovable(key)
    if not m or InCombatLockdown() then return false end
    local point, _, relPoint, x, y = ns.SafePoint(m.frame, 1)   -- (14.5)
    if type(point) ~= "string" or type(x) ~= "number" then return false end
    ns:PushUndo(key, "nudge", format(ns:Tr("nudged %s"), ns:Tr(tostring(m.label))))
    m.frame:ClearAllPoints()
    m.frame:SetPoint(point, UIParent, relPoint or point, x + dx, y + dy)
    ns.db.pos[key] = { point, relPoint or point, x + dx, y + dy }
    if m.onMoved then pcall(m.onMoved) end
    return true
end
function ns:CenterPanel(key)                             -- centered left to right, keeping its height on screen
    local m = FindMovable(key)
    if not m or InCombatLockdown() then return false end
    local _, cy = m.frame:GetCenter()
    local _, uy = UIParent:GetCenter()
    if type(cy) ~= "number" or type(uy) ~= "number" then return false end
    local fs, us = m.frame:GetEffectiveScale(), UIParent:GetEffectiveScale()
    local scale = m.frame:GetScale()
    if type(scale) ~= "number" or scale <= 0 then scale = 1 end
    local y = ((cy * fs - uy * us) / us) / scale
    ns:PushUndo(key, nil, format(ns:Tr("centered %s"), ns:Tr(tostring(m.label))))
    m.frame:ClearAllPoints()
    m.frame:SetPoint("CENTER", UIParent, "CENTER", 0, y)
    ns.db.pos[key] = { "CENTER", "CENTER", 0, y }
    if m.onMoved then pcall(m.onMoved) end
    return true
end
function ns:ResetPanel(key)                              -- back to where it sits by default, at normal size
    local m = FindMovable(key)
    if not m or InCombatLockdown() then return false end
    ns:PushUndo(key, nil, format(ns:Tr("reset %s"), ns:Tr(tostring(m.label))))
    ns.db.pos[key], ns.db.scale[key] = nil, nil
    if type(ns.db.panelShow) == "table" then ns.db.panelShow[key] = nil end      -- and back to showing always
    m.frame:SetScale(1)
    if m.onReset then
        pcall(m.onReset)                                     -- it knows how to go home itself
    elseif m.home then
        m.frame:ClearAllPoints()
        m.frame:SetPoint(m.home[1], UIParent, m.home[2], m.home[3], m.home[4])
    end
    return true
end

-- When a panel shows ---------------------------------------------------------------------------------------
-- Each panel can be set to show always (as it comes), only in combat, only out of combat, or only
-- while you have a target. The choice is in the panel's right-click menu in move mode.
--   * Where the game allows it the panel is really hidden, so it takes no clicks.
--   * A panel the game protects (the unit frames) cannot be hidden by an add-on during combat, so it
--     is made see-through instead. It is still there: clicking where it was still works.
--   * While you are moving panels, or previewing, everything shows.
-- A panel whose own feature has nothing to display stays as empty as it was; this only ever takes
-- away, never forces something onto the screen.
ns.showRules = { "ALWAYS", "COMBAT", "NOCOMBAT", "TARGET" }
ns.showRuleNames = { ALWAYS = "Show: always", COMBAT = "Show: only in combat", NOCOMBAT = "Show: only out of combat", TARGET = "Show: only with a target" }
function ns:PanelShowRule(key)
    local rule = type(ns.db.panelShow) == "table" and ns.db.panelShow[key]
    return ns.showRuleNames[rule] and rule or "ALWAYS"
end
function ns:SetPanelShow(keys, rule)
    if type(ns.db.panelShow) ~= "table" then ns.db.panelShow = {} end
    if not ns.showRuleNames[rule] then rule = "ALWAYS" end
    for _, key in ipairs(type(keys) == "table" and keys or { keys }) do
        ns.db.panelShow[key] = (rule ~= "ALWAYS") and rule or nil
    end
    ns:PanelShowTick()
end
local function RuleWants(rule, combat, target)
    if rule == "COMBAT" then return combat end
    if rule == "NOCOMBAT" then return not combat end
    if rule == "TARGET" then return target end
    return true
end
ns.RuleWants = RuleWants
function ns:PanelShowTick()
    local rules = ns.db and ns.db.panelShow
    if type(rules) ~= "table" then rules = {} end
    if not next(rules) and not ns.panelRulesApplied then return end
    ns.panelRulesApplied = next(rules) ~= nil
    local arranging = ns.moving or ns.previewing
    local combat, target = false, false
    if not arranging and next(rules) then
        combat = InCombatLockdown() and true or false
        if not combat and UnitAffectingCombat then
            local ok, v = pcall(UnitAffectingCombat, "player")
            combat = ok and ns.Is(v, true)
        end
        local ok, v = pcall(UnitExists, "target")
        target = ok and (v == true or ns:IsSecret(v))        -- (if the game will not say, assume there is one)
    end
    for _, m in ipairs(ns.movables) do
        if not m.adopted then
            local rule = rules[m.key]
            local want = arranging or not rule or RuleWants(rule, combat, target)
            local f = m.frame
            if want then
                if m.ruleHidden == "hide" then
                    if not ns:Locked(f) then f:Show(); m.ruleHidden = nil else ns.panelRulesApplied = true end      -- (locked for this fight: as soon as it ends)
                elseif m.ruleHidden == "alpha" then
                    f:SetAlpha(1)
                    m.ruleHidden = nil
                end
            elseif not m.ruleHidden then
                local ok, protected = pcall(f.IsProtected, f)
                if ok and protected then
                    f:SetAlpha(0); m.ruleHidden = "alpha"
                else
                    f:Hide(); m.ruleHidden = "hide"
                end
            elseif m.ruleHidden == "alpha" then
                f:SetAlpha(0)                                -- (its own feature may have raised it again)
            else
                local ok, shown = pcall(f.IsShown, f)
                if ok and shown and not ns:Locked(f) then f:Hide() end      -- (likewise)
            end
        end
    end
end
ns:Every(0.2, "When panels show", function() ns:PanelShowTick() end)

local panelMenu
function ns:OpenPanelMenu(key)
    local m = FindMovable(key)
    if not m then return end
    local keys, feature = PanelGroup(key)
    if not panelMenu then
        local f = CreateFrame("Frame", "FantasyGlassUIPanelMenu", UIParent, ns.template)
        f:SetSize(236, 234)
        f:SetFrameStrata("FULLSCREEN_DIALOG")
        f:SetBackdrop(ns.BACKDROP)
        ns:Paint(f, "SetBackdropColor", "window", 0.98)
        ns:Paint(f, "SetBackdropBorderColor", "@accent", 1)
        ns:Dress(f, true)
        f:EnableMouse(true)
        f:SetClampedToScreen(true)
        ns.GameInsert(UISpecialFrames, "UISpecialFrames", "FantasyGlassUIPanelMenu")
        f.title = ns:NewText(f, 13, "LEFT", true)
        f.title:SetPoint("TOPLEFT", 12, -10)
        local close = ns:CreateButton(f, "X", 20, 20, function() f:Hide() end)
        close:SetPoint("TOPRIGHT", -6, -6)
        f.scale = ns:CreateSlider(f, "Scale", 0.6, 1.6, 0.05, 1, "%.2f", function(v)
            if f.keys then ns:SetPanelScale(f.keys, v) end
        end, 210)
        f.scale:SetPoint("TOPLEFT", 12, -36)
        local hint = ns:NewText(f, 10, "LEFT")
        hint:SetPoint("TOPLEFT", 12, -80)
        hint:SetText(ns:Tr("Nudge"))
        ns:Paint(hint, "SetTextColor", "faint")
        local prevArrow
        for _, d in ipairs({ { "<", -1, 0 }, { "^", 0, 1 }, { "v", 0, -1 }, { ">", 1, 0 } }) do
            local b = ns:CreateButton(f, d[1], 30, 22, function()
                local step = IsShiftKeyDown() and 10 or 1
                for _, k in ipairs(f.keys or {}) do ns:NudgePanel(k, d[2] * step, d[3] * step) end
            end)
            if prevArrow then b:SetPoint("LEFT", prevArrow, "RIGHT", 4, 0)
            else b:SetPoint("LEFT", hint, "RIGHT", 10, 0) end   -- (after the word, however long it is in your language)
            prevArrow = b
        end
        local center = ns:CreateButton(f, "Center", 102, 22, function()
            for _, k in ipairs(f.keys or {}) do ns:CenterPanel(k) end
        end)
        center:SetPoint("TOPLEFT", 12, -108)
        local reset = ns:CreateButton(f, "Reset", 102, 22, function()
            for _, k in ipairs(f.keys or {}) do ns:ResetPanel(k) end
            f.scale:SetValue(1)
        end)
        reset:SetPoint("LEFT", center, "RIGHT", 6, 0)
        ns:ButtonTip(center, "Center this panel left to right, keeping its height.")
        ns:ButtonTip(reset, "Put this panel back where it started, at its first size. /fgui undo puts it back again.")
        f.show = ns:CreateButton(f, "", 210, 22, function()  -- each click moves on to the next choice
            if not f.keys then return end
            local now, nextRule = ns:PanelShowRule(f.keys[1]), ns.showRules[1]
            for i, rule in ipairs(ns.showRules) do if rule == now then nextRule = ns.showRules[i % #ns.showRules + 1] end end
            ns:SetPanelShow(f.keys, nextRule)
            f.Refresh()
        end)
        f.show:HookScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(ns:Tr("When this panel shows"))
            GameTooltip:AddLine(ns:Tr("Click to change: always, only in combat, only out of combat, or only while you have a target. While you are moving panels everything shows, so the change is seen once you leave move mode."), 1, 1, 1, true)
            GameTooltip:Show()
        end)
        f.show:HookScript("OnLeave", function() GameTooltip:Hide() end)
        f.off = ns:CreateButton(f, "", 210, 22, function(self)
            if not f.feature then return end
            ns.db[f.feature] = not ns.db[f.feature]
            f.Refresh()
            f.note:SetText(ns:Tr("Takes effect after a /reload."))
        end)
        f.note = ns:NewText(f, 10, "LEFT")
        f.note:SetWidth(212)
        f.note:SetWordWrap(true)                             -- a sentence, not a label: it may take two lines
        if f.note.SetJustifyV then f.note:SetJustifyV("TOP") end
        ns:Paint(f.note, "SetTextColor", "faint")
        f.fade = ns:CreateCheckbox(f, "Fade when not in use", false, function(v)
            if f.fadeKey and ns.SetBarFade then ns:SetBarFade(f.fadeKey, v) end
        end)
        f.fade:SetWidth(212)
        f.fade:SetPoint("TOPLEFT", 12, -40)
        f.fade:HookScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(ns:Tr("Fade when not in use"))
            GameTooltip:AddLine(ns:Tr("Out of combat this bar is invisible until you point at it. It returns in combat, and while you drag a spell or item."), 1, 1, 1, true)
            GameTooltip:Show()
        end)
        f.fade:HookScript("OnLeave", function() GameTooltip:Hide() end)
        function f.Refresh()
            -- the lower rows close up when one of them is not offered for this panel
            local y = -138
            if f.canShowRule then
                f.show.text:SetText(ns:Tr(ns.showRuleNames[ns:PanelShowRule(f.keys[1])]))
                f.show:ClearAllPoints(); f.show:SetPoint("TOPLEFT", 12, y); f.show:Show()
                y = y - 28
            else
                f.show:Hide()
            end
            f.off:ClearAllPoints(); f.off:SetPoint("TOPLEFT", 12, y)
            if f.feature then y = y - 28 end
            f.note:ClearAllPoints(); f.note:SetPoint("TOPLEFT", 12, y - 2)
            f:SetHeight(-y + 40)
            if f.fadeKey then
                f.fade:SetChecked(ns.db.barFade and ns.db.barFade[f.fadeKey] and true or false)
                f.fade:Show()
            else
                f.fade:Hide()
            end
            if f.feature then
                f.off.text:SetText(ns:Tr(ns.db[f.feature] and "Turn this feature off" or "Turn this feature back on"))
                f.off:Show()
            else
                f.off:Hide()
            end
        end
        panelMenu = f
    end
    local f = panelMenu
    f.keys, f.feature, f.fadeKey = keys, feature, m.fadeKey
    function ns:RefreshPanelMenu() if f:IsShown() and f.Refresh then pcall(f.Refresh) end end
    f.canShowRule = not m.adopted                            -- (the game's own frames come and go by the game's rules)
    f.title:SetText(ns:Tr(m.label))
    if m.noScale then                                        -- sized elsewhere (action bars: the Layout tab)
        f.scale:Hide()
        f.note:SetText(ns:Tr(m.noScale))
    else
        f.scale:Show()
        f.scale:SetValue(ClampScale(ns.db.scale[key]) or 1)
        f.note:SetText(ns:Tr("Shift-click a nudge arrow to move ten at a time."))
    end
    f.Refresh()
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", m.overlay, "TOPRIGHT", 8, 0)
    f:Show()
end

function ns:ToggleMove()
    if not ns.moving and InCombatLockdown() then
        ns:Print("Panels can't be moved in combat.")
        return
    end
    ns.moving = not ns.moving
    if not ns.moving and ns.NoteSettingChanges then ns:After(0.5, function() pcall(ns.NoteSettingChanges, ns) end) end     -- (Safety.lua)
    -- frames held in place for fights are let go while you arrange things, and held again afterwards
    for _, info in ipairs(ns.adopted) do
        if ns.moving then pcall(info.Unpin)
        elseif info.attached then
            if InCombatLockdown() then info.pending = true else pcall(info.Pin) end
        end
    end
    for _, m in ipairs(ns.movables) do
        if ns.moving then m.overlay:Show() else m.overlay:Hide() end
    end
    -- alignment grid with the two centre lines picked out
    if ns.moving and not ns.grid then
        local g = CreateFrame("Frame", nil, UIParent)
        g:SetAllPoints(UIParent)
        g:SetFrameStrata("BACKGROUND")
        local a = ns.theme.accent
        local w, h = UIParent:GetWidth(), UIParent:GetHeight()
        w, h = type(w) == "number" and w or 1920, type(h) == "number" and h or 1080
        local function line(vertical, offset, centre)
            local t = g:CreateTexture(nil, "BACKGROUND")
            t:SetTexture(ns.FLAT)
            if centre then ns:Paint(t, "SetVertexColor", "@accent", 0.75) else t:SetVertexColor(1, 1, 1, 0.10) end
            if vertical then
                t:SetWidth(centre and 2 or 1)
                t:SetPoint("TOP", g, "TOP", offset, 0)
                t:SetPoint("BOTTOM", g, "BOTTOM", offset, 0)
            else
                t:SetHeight(centre and 2 or 1)
                t:SetPoint("LEFT", g, "LEFT", 0, offset)
                t:SetPoint("RIGHT", g, "RIGHT", 0, offset)
            end
        end
        for x = 64, w / 2, 64 do line(true, x); line(true, -x) end
        for y = 64, h / 2, 64 do line(false, y); line(false, -y) end
        line(true, 0, true); line(false, 0, true)
        ns.grid = g
    end
    if ns.grid then
        if ns.moving then ns.grid:Show() else ns.grid:Hide() end
    end
    if ns.moving then pcall(ns.PlaceMoveAnchors, ns) end   -- (14.0: the anchors as diamonds, under Starcut)
    if not ns.moving and panelMenu then panelMenu:Hide() end
    -- a small bar at the top while panels are being moved: Undo, and a way out
    if ns.moving and not ns.moveBar then
        local bar = CreateFrame("Frame", "FantasyGlassUIMoveBar", UIParent, ns.template)
        bar:SetSize(430, 40)
        bar:SetPoint("TOP", UIParent, "TOP", 0, -40)
        bar:SetFrameStrata("FULLSCREEN_DIALOG")
        bar:SetBackdrop(ns.BACKDROP)
        ns:Paint(bar, "SetBackdropColor", "@bg", 0.95)
        ns:Paint(bar, "SetBackdropBorderColor", "@accent", 1)
        local label = ns:NewText(bar, 12, "LEFT")
        label:SetPoint("LEFT", 12, 0)
        label:SetText(ns:Tr("Moving panels"))
        ns:Paint(label, "SetTextColor", "@accent")
        bar.done = ns:CreateButton(bar, "Done", 70, 24, function() if ns.moving then ns:ToggleMove() end end)
        bar.done:SetPoint("RIGHT", -8, 0)
        bar.undo = ns:CreateButton(bar, "Undo", 150, 24, function() ns:Undo() end)
        bar.undo:SetPoint("RIGHT", bar.done, "LEFT", -6, 0)
        bar.undo:HookScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
            GameTooltip:SetText(ns:Tr("Undo the last change"))
            GameTooltip:AddLine(ns:Tr("Puts back the last move, nudge, resize or reset. Ctrl+Z does the same while you are moving panels."), 1, 1, 1, true)
            GameTooltip:Show()
        end)
        bar.undo:HookScript("OnLeave", function() GameTooltip:Hide() end)
        -- Ctrl+Z
        if bar.EnableKeyboard and bar.SetPropagateKeyboardInput then
            bar:EnableKeyboard(true)
            pcall(bar.SetPropagateKeyboardInput, bar, true)       -- every other key goes on to the game as usual
            bar:SetScript("OnKeyDown", function(_, key)
                if key == "Z" and IsControlKeyDown and IsControlKeyDown() then ns:Undo() end
            end)
        end
        ns.moveBar = bar
    end
    function ns:RefreshMoveBar()
        local bar = ns.moveBar
        if not bar then return end
        local n = #ns.undoStack
        bar.undo.text:SetText(n > 0 and (ns:Tr("Undo") .. "  (" .. n .. ")") or ns:Tr("Undo"))
        bar.undo:SetAlpha(n > 0 and 1 or 0.45)
        if ns.moving then pcall(ns.PlaceMoveAnchors, ns) end   -- (14.0: after an undo or a nudge)
    end
    if ns.moveBar then
        if ns.moving then ns.moveBar:Show(); ns:RefreshMoveBar() else ns.moveBar:Hide() end
    end
    if ns.moving then
        ns:Print("Move mode ON - drag the panels (they snap to the grid; hold Shift to place freely), right-click one for its own settings, then |cffffff00/fgui move|r again to lock.")
    else
        ns:Print("Move mode OFF - positions saved.")
    end
end

-- Scale one or several panels (keys is a list). Returns false when it has to wait for combat to end.
function ns:SetPanelScale(keys, value)
    if InCombatLockdown() then
        ns:Print("Sizes can't be changed in combat.")
        return false
    end
    value = ClampScale(value) or 1
    local first = FindMovable(keys[1])
    ns:PushUndo(keys, "scale", format(ns:Tr("resized %s"), ns:Tr(tostring(first and first.label or keys[1]))))
    for _, m in ipairs(ns.movables) do
        for _, key in ipairs(keys) do
            if m.key == key then
                ns.db.scale[key] = value
                m.frame:SetScale(value)
            end
        end
    end
    return true
end

-- Every panel back where it came. It shows after a reload, which the button that asks for this does
-- itself (ns:ReloadButton: the game refuses a reload called from here).
function ns:ResetPositions()
    ns.db.pos, ns.db.scale = {}, {}
    return true
end

-- Preview mode (/fgui test): modules register a function(on) that shows sample content -----
ns.previews = {}
ns.previewing = false

-- Class emblems ---------------------------------------------------------------------------------------
-- Fantasy Glass UI's own medallion for each class (Media/emblem): a glass disc, the class's animated
-- sigil in the class color (a loop of sixteen frames drawn for each class: swords meeting, a bow
-- drawn and loosed, a lightning bolt crackling, the warlock's flame) over a glow that breathes, a
-- ring in the accent color that turns slowly (clean in the Glass themes, runes in the Fantasy ones)
-- and motes of light circling it.
-- The medallion's movement is done by the game's own animation system; a check once a second
-- restarts any loop the game has stopped (a frame that was hidden and shown again, a loading
-- screen). The sigil's frames follow the clock (see EmblemStep), so they can never fall behind.
-- "Reduce motion" or the animation switch off: the medallion holds still.
local emblemWidgets = {}                                     -- every medallion made (portraits last the whole session)
local EMBLEM_COLS, EMBLEM_FRAMES, EMBLEM_CELL, EMBLEM_SHEET = 4, 16, 64, 256
local EMBLEM_FPS = { MONK = 8, PRIEST = 10, PALADIN = 9, EVOKER = 9, DRUID = 10, DEATHKNIGHT = 10, HUNTER = 11, WARLOCK = 11 }   -- the rest: 12
function ns:EmblemCoords(frame)                              -- half a texel in from each edge, so neighbours never bleed in
    local col, row = frame % EMBLEM_COLS, math.floor(frame / EMBLEM_COLS)
    return (col * EMBLEM_CELL + 0.5) / EMBLEM_SHEET, ((col + 1) * EMBLEM_CELL - 0.5) / EMBLEM_SHEET,
           (row * EMBLEM_CELL + 0.5) / EMBLEM_SHEET, ((row + 1) * EMBLEM_CELL - 0.5) / EMBLEM_SHEET
end
local E = function(name) return ns.MEDIA .. "emblem\\" .. name .. ".tga" end
local function EmblemMoves() return ns:Motion() and not (ns.db and ns.db.emblemAnim == false) end
ns.EmblemMoves = EmblemMoves

local function Loop(region, build)
    if not (region and region.CreateAnimationGroup) then return nil end
    local g = region:CreateAnimationGroup()
    if g.SetLooping then g:SetLooping(build.bounce and "BOUNCE" or "REPEAT") end
    local a = g:CreateAnimation(build.kind)
    build.set(a)
    if a.SetDuration then a:SetDuration(build.time) end
    if build.delay and a.SetStartDelay then a:SetStartDelay(build.delay) end
    if build.smooth and a.SetSmoothing then a:SetSmoothing(build.smooth) end
    return g
end

function ns:CreateEmblem(parent, inset)
    local m = CreateFrame("Frame", nil, parent)
    inset = inset or 0
    m:SetPoint("TOPLEFT", inset, -inset)
    m:SetPoint("BOTTOMRIGHT", -inset, inset)
    local function Layer(layer, sub, file, pad)
        local t = m:CreateTexture(nil, layer, nil, sub)
        t:SetTexture(E(file))
        t:SetPoint("TOPLEFT", pad or 0, -(pad or 0))
        t:SetPoint("BOTTOMRIGHT", -(pad or 0), pad or 0)
        return t
    end
    m.disc = Layer("BACKGROUND", 1, "disc")
    ns:Paint(m.disc, "SetVertexColor", "@bg", 1)
    m.glow = Layer("BORDER", 0, "glow")
    if m.glow.SetBlendMode then m.glow:SetBlendMode("ADD") end
    m.sigil = m:CreateTexture(nil, "ARTWORK", nil, 1)
    m.sigil:SetPoint("CENTER")
    m.ring = Layer("OVERLAY", 1, "ring_glass")
    m.sparks = Layer("OVERLAY", 2, "sparks")
    if m.sparks.SetBlendMode then m.sparks:SetBlendMode("ADD") end
    -- the loops
    m.loops = {}
    local function Add(g) if g then m.loops[#m.loops + 1] = g end; return g end
    m.ringSpin = Add(Loop(m.ring, { kind = "Rotation", time = 24, set = function(a) a:SetDegrees(-360) end }))
    m.sparkSpin = Add(Loop(m.sparks, { kind = "Rotation", time = 7, set = function(a) a:SetDegrees(360) end }))
    m.breath = Add(Loop(m.glow, { kind = "Alpha", time = 1.6, bounce = true, smooth = "IN_OUT",
        set = function(a) a:SetFromAlpha(0.35); a:SetToAlpha(ns.EMBLEM_BREATH_MAX or 0.95) end }))
    m.pulse = Add(Loop(m.sigil, { kind = "Scale", time = 2.4, bounce = true, smooth = "IN_OUT",
        set = function(a)
            if a.SetScaleFrom then a:SetScaleFrom(1, 1); a:SetScaleTo(1.07, 1.07) else a:SetScale(1.07, 1.07) end
            if a.SetOrigin then a:SetOrigin("CENTER", 0, 0) end
        end }))

    local function Good(w) return type(w) == "number" and not ns:IsSecret(w) and w > 0 end
    local function Pad(t, pad)
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", pad, -pad)
        t:SetPoint("BOTTOMRIGHT", -pad, pad)
    end
    -- Sizes that follow the medallion's own size. `w` is the size when the caller knows it (OnSizeChanged
    -- hands the new width; a shape hands its own); otherwise the size the shape was given, then the width.
    -- Every piece here is a plain texture, so this works in a fight as well as out of one.
    function m:Fit(w)
        if not Good(w) then w = self.shapeSize end
        if not Good(w) then w = self:GetWidth() end
        if not Good(w) then w = 40 end
        self.sigil:SetSize(w * 0.74, w * 0.74)
        if self.shape then
            -- in a shape (Starcut's diamond portrait): the disc and glow reach past the shape's points so
            -- the cut leaves the whole shape filled, the glow fading out at its points. (13.0.2) No ring and
            -- no circling motes in a shape: on the circle that fits inside the diamond they drew a round
            -- disc with a ring in it, plain to see on the big player and target diamonds. Their alpha is
            -- 0 (not hidden), so their turning goes on and the check of moving emblems stays true.
            Pad(self.disc, -w * 0.1); Pad(self.glow, -w * 0.3)
            Pad(self.ring, w * 0.146); Pad(self.sparks, w * 0.146)
            self.ring:SetAlpha(0); self.sparks:SetAlpha(0)
            self.padded = true
        elseif self.padded then
            for _, t in ipairs({ self.disc, self.glow, self.ring, self.sparks }) do Pad(t, 0) end
            self.ring:SetAlpha(1); self.sparks:SetAlpha(1)
            self.padded = nil
        end
        self.size = w
        self:GlowTone()
    end
    -- The medallion takes `region`'s whole size and is cut to its shape (`file`: a Starcut mask, such as
    -- "diamond"), so it stands in for the portrait instead of sitting inside it as a small disc. `size`
    -- is the region's size when known. No region: back to the round medallion, `inset` inside its parent.
    -- Only this frame's own anchors and textures change, never the region's, so a fight makes no difference.
    function m:FillShape(region, file, size, inset)
        self:ClearAllPoints()
        if region then
            self:SetAllPoints(region)
            if not self.shapeMask and ns.StarcutMask then self.shapeMask = ns.StarcutMask(self, file or "diamond", region, -2) end
            self.shape, self.shapeSize = file or "diamond", Good(size) and size or nil
        else
            inset = inset or 0
            self:SetPoint("TOPLEFT", inset, -inset)
            self:SetPoint("BOTTOMRIGHT", -inset, inset)
            self.shape, self.shapeSize = nil, nil
        end
        if self.shapeMask and ns.StarcutMasked then
            for _, t in ipairs({ self.disc, self.glow, self.sigil, self.ring, self.sparks }) do ns.StarcutMasked(t, self.shapeMask, region ~= nil) end
        end
        self:Fit(self.shapeSize)
    end
    function m:Restyle()                                     -- the ring of this theme's family
        local rune = (ns.style ~= "GLASS")
        local sky = (ns.style == "CELESTIAL")                -- an orbit ring with star points round a night disc
        self.ring:SetTexture(E(sky and "ring_celestial" or rune and "ring_rune" or "ring_glass"))
        self.disc:SetTexture(E(sky and "disc_celestial" or "disc"))
        if self.ring.SetBlendMode then self.ring:SetBlendMode(sky and "ADD" or "BLEND") end
        ns:Paint(self.ring, "SetVertexColor", "@accent", rune and 0.95 or 0.85)
        ns:Paint(self.sparks, "SetVertexColor", "@accent", 0.9)
        self.style = ns.style
    end
    function m:SetClass(class, r, g, b)
        r, g, b = r or 1, g or 1, b or 1
        self.class = class
        self.sigil:SetTexture(E(class))                      -- (a sheet of sixteen frames; EmblemStep shows one at a time)
        self.fps = EMBLEM_FPS[class] or 12
        self.frame = nil
        ns.EmblemStep(self)
        -- a touch lighter than the class color, so a dark one (Shaman, Death Knight) still reads on the glass
        self.sigil:SetVertexColor(r * 0.75 + 0.25, g * 0.75 + 0.25, b * 0.75 + 0.25)
        self.glowRGB = { r, g, b }
        self:GlowTone()
        if self.style ~= ns.style then self:Restyle() end
        self:Fit()
        self:Animate()
    end
    -- (15.6) In Starcut's diamond the glow reaches past the points and fills the whole shape, so at full
    -- strength a pale class colour (Priest's white) blew out to a white ball over the sigil. In a shape it is
    -- dimmed, and a pale colour more so; the round medallion keeps its full glow.
    function m:GlowTone()
        local c = rawget(self, "glowRGB")
        if type(c) ~= "table" or type(c[1]) ~= "number" then return end
        local k = 1
        if self.shape and ns.EmblemShapeGlow then k = ns.EmblemShapeGlow(c[1], c[2], c[3]) end   -- (StarcutLight.lua: the light budget)
        self.glow:SetVertexColor(c[1] * k, c[2] * k, c[3] * k)
        self.glowK = k
    end
    function m:Animate()
        local move = EmblemMoves()
        for _, g in ipairs(self.loops) do
            if move then
                if not (g.IsPlaying and g:IsPlaying()) then pcall(g.Play, g) end
            else
                pcall(g.Stop, g)
            end
        end
        if not move then self.glow:SetAlpha(0.7) end
    end
    m:SetScript("OnShow", function(self) self:Fit(); self:Animate() end)
    m:SetScript("OnSizeChanged", function(self) self:Fit() end)
    m:Restyle()
    emblemWidgets[#emblemWidgets + 1] = m
    return m
end

-- Once a second: any medallion on screen whose loops the game has stopped is started again.
-- Returns how many are on screen and how many of those are moving, for /fgui check.
function ns:EmblemTick()
    local shown, moving = 0, 0
    for _, m in ipairs(emblemWidgets) do
        local okV, vis = pcall(m.IsVisible, m)
        if m.class and okV and ns.Yes(vis) then
            shown = shown + 1
            if m.style ~= ns.style then m:Restyle() end
            local ok, err = pcall(m.Animate, m)
            if not ok then ns.emblemError = tostring(err) end
            local playing = true
            for _, g in ipairs(m.loops) do if g.IsPlaying and g:IsPlaying() == false then playing = false end end
            if playing and EmblemMoves() and #m.loops > 0 then moving = moving + 1 end
        end
    end
    ns.emblemCount, ns.emblemMoving = shown, moving
    return shown, moving
end
ns:Every(1, "Class emblems", function() ns:EmblemTick() end)

-- The sigil's frame for this moment: every medallion of a class shows the same frame, worked out from
-- the clock, so a loop never stalls or drifts. Held on the first frame when it should hold still.
function ns.EmblemFrameAt(t, fps, moving)
    if not moving then return 0 end
    return math.floor((tonumber(t) or 0) * (fps or 12)) % EMBLEM_FRAMES
end
function ns.EmblemStep(m)
    local frame = ns.EmblemFrameAt(GetTime(), m.fps, EmblemMoves())
    if frame ~= m.frame then
        m.sigil:SetTexCoord(ns:EmblemCoords(frame))
        m.frame = frame
    end
    return frame
end
ns:Every(0.04, "Class emblem frames", function()
    local moves = EmblemMoves()
    for _, m in ipairs(emblemWidgets) do
        -- (only the ones on screen: the rest catch up as they show; still ones already on their
        -- first frame need nothing, so a still emblem costs nothing at all)
        if m.class and (moves or m.frame ~= 0) and m:IsVisible() then
            local ok, err = pcall(ns.EmblemStep, m)
            if not ok then ns.emblemError = tostring(err) end
        end
    end
end)

-- Demo: the preview (sample frames, bars, raid, loot roll ...) plus a run of sample notifications
-- and a banner, so the whole interface can be seen at a glance - for a first look, or screenshots.
-- It ends when asked, or by itself when a fight starts.
local demoBanner
local DEMO_TOASTS = {
    { nil, "Level 11", "You gained a level.", "11" },
    { nil, "|cff0070dd[Stormforged Blade]|r", "You received", "+" },
    { nil, "New mail", "There is mail waiting for you.", "@" },
    { nil, "Whisper from Thrall", "Lok'tar! Are you coming to the raid tonight?", "T" },
    { nil, "|cffa335ee[Mantle of the Tempest]|r", "You received", "+" },
}
local demoStep = 0
function ns:ToggleDemo(forceOff)
    local want = not ns.demo
    if forceOff then want = false end
    if want == (ns.demo and true or false) then return end
    if want and InCombatLockdown() then
        ns:Print("The demo can't start in combat.")
        return
    end
    ns.demo = want or nil
    if want then
        if not ns.previewing then ns:TogglePreview() end
        if not demoBanner then
            demoBanner = CreateFrame("Frame", "FantasyGlassUIDemoBanner", UIParent, ns.template)
            demoBanner:SetSize(420, 30)
            demoBanner:SetPoint("TOP", UIParent, "TOP", 0, -60)
            demoBanner:SetFrameStrata("DIALOG")
            demoBanner:SetBackdrop(ns.BACKDROP)
            ns:Paint(demoBanner, "SetBackdropColor", "window", 0.92)
            ns:Paint(demoBanner, "SetBackdropBorderColor", "@accent", 1)
            demoBanner.text = ns:NewText(demoBanner, 12, "CENTER", true)
            demoBanner.text:SetPoint("CENTER")
        end
        demoBanner.text:SetText(ns:Tr("Fantasy Glass UI demo: these are samples. /fgui demo to end."))
        local w = demoBanner.text.GetStringWidth and demoBanner.text:GetStringWidth()       -- (as wide as its text needs)
        if type(w) == "number" and not ns:IsSecret(w) then demoBanner:SetWidth(math.max(420, w + 32)) end
        demoBanner:Show()
        demoStep = 0
        ns:Print("Demo ON - sample frames and notifications are showing. |cffffff00/fgui demo|r again to end.")
    else
        if ns.previewing then ns:TogglePreview(true) end
        if demoBanner then demoBanner:Hide() end
        if not forceOff then ns:Print("Demo OFF.") end
    end
end
function ns:DemoTick()                                      -- one sample notification at a time, round and round
    if not ns.demo then return false end
    if InCombatLockdown() then ns:ToggleDemo(true) return false end
    demoStep = demoStep % #DEMO_TOASTS + 1
    local t = DEMO_TOASTS[demoStep]
    if ns.Toast then ns:Toast(t[1], ns:Tr(t[2]), ns:Tr(t[3]), t[4]) end
    return true
end

function ns:RegisterPreview(fn)
    return ns:TrackFeatureHook(ns.previews, fn)
end

-- mode "showcase": screenshot mode, where the busier samples (notifications, warnings, loot rolls)
-- stay away; quiet: nothing said in chat
function ns:TogglePreview(forceOff, mode, quiet)
    local want = not ns.previewing
    if forceOff then want = false end
    if want == ns.previewing then return end
    if want and InCombatLockdown() then
        ns:Print("Preview can't start in combat.")
        return
    end
    ns.previewing = want
    for _, fn in ipairs(ns.previews) do pcall(fn, want, want and mode or nil) end
    if not forceOff and not quiet then
        ns:Print(want and "Preview ON - sample frames are showing. |cffffff00/fgui test|r again to end."
                      or "Preview OFF.")
    end
end

do  -- a fight ends the preview (this event fires just before the game locks secure frames)
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_REGEN_DISABLED")
    f:SetScript("OnEvent", ns:Guard("Skin events", function()
        if ns.previewing then
            ns:TogglePreview(true)
            ns:Print("Preview ended: you entered combat.")
        end
    end))
end

-- Slider ----------------------------------------------------------------------------------
function ns:CreateSlider(parent, label, minV, maxV, step, value, fmt, onChange, width)
    local th = ns.theme
    width = width or 200
    local c = CreateFrame("Frame", nil, parent)
    c:SetSize(width, 34)
    c.label = c:CreateFontString(nil, "OVERLAY")
    ns:Font(c.label, 11)
    c.label:SetPoint("TOPLEFT", 0, 0)
    c.label:SetText(ns:Tr(label))
    ns:Paint(c.label, "SetTextColor", "text")
    c.value = c:CreateFontString(nil, "OVERLAY")
    ns:Font(c.value, 11)
    c.value:SetPoint("TOPRIGHT", 0, 0)
    c.label:SetWidth(math.max(40, width - 44))               -- (a long name in another language stops short of the value)
    c.label:SetJustifyH("LEFT")
    if c.label.SetWordWrap then c.label:SetWordWrap(false) end

    local s = CreateFrame("Slider", nil, c, ns.template)
    s:SetOrientation("HORIZONTAL")
    s:SetSize(width, 10)
    s:SetPoint("BOTTOMLEFT", 0, 4)
    s:SetBackdrop(ns.BACKDROP)
    ns:Paint(s, "SetBackdropColor", "field", 1)
    ns:Paint(s, "SetBackdropBorderColor", "@border", 1)
    local thumb = s:CreateTexture(nil, "OVERLAY")
    thumb:SetTexture(ns.FLAT)
    ns:Paint(thumb, "SetVertexColor", "@accent", 1)
    thumb:SetSize(10, 16)
    s:SetThumbTexture(thumb)
    s:SetMinMaxValues(minV, maxV)
    s:SetValueStep(step)
    if s.SetObeyStepOnDrag then s:SetObeyStepOnDrag(true) end

    local function Snap(v)
        v = tonumber(v) or minV
        return math.max(minV, math.min(maxV, math.floor(v / step + 0.5) * step))
    end
    local last = Snap(value)
    s:SetValue(last)
    c.value:SetText(format(fmt or "%d", last))
    s:SetScript("OnValueChanged", function(_, v)
        v = Snap(v)
        c.value:SetText(format(fmt or "%d", v))
        if v ~= last then
            last = v
            if onChange then onChange(v) end
        end
    end)
    c.slider = s
    if ns.StarcutSlider then ns:StarcutSlider(c, thumb) end             -- (14.0, Starcut: the thumb is a cut gem)
    function c:SetValue(v) s:SetValue(Snap(v)) end       -- (the container is a plain frame; the slider is inside it)
    ns:IndexOption(label, c)
    return c
end

-- Text box --------------------------------------------------------------------------------
function ns:CreateEditBox(parent, w, h, hintText)
    local th = ns.theme
    local eb = CreateFrame("EditBox", nil, parent, ns.template)
    eb:SetSize(w, h or 22)
    eb:SetAutoFocus(false)
    ns:Font(eb, 12)
    eb:SetTextInsets(6, 6, 0, 0)
    eb:SetBackdrop(ns.BACKDROP)
    ns:Paint(eb, "SetBackdropColor", "field", 1)
    ns:Paint(eb, "SetBackdropBorderColor", "@border", 1)
    eb:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    eb:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    -- (14.0, theme idea 57) a ring you can see while the box has the keyboard: its rim in the accent, a soft
    -- ring just outside it
    local ring = ns:Outline(eb, -2, 1, 1, 1, 0.45, "BACKGROUND")
    for i = 1, 4 do ns:Paint(ring[i], "SetVertexColor", "@accent", 0.45); ring[i]:Hide() end
    eb.suiFocusRing = ring
    if ns.ChromeEditBox then ns.ChromeEditBox(eb) end                   -- (14.0) selected text in the accent (WindowChrome.lua)
    eb:HookScript("OnEditFocusGained", function(self)
        ns:Paint(self, "SetBackdropBorderColor", "@accent", 1)
        for i = 1, 4 do ring[i]:Show() end
    end)
    eb:HookScript("OnEditFocusLost", function(self)
        ns:Paint(self, "SetBackdropBorderColor", "@border", 1)
        for i = 1, 4 do ring[i]:Hide() end
    end)
    if hintText then
        local hint = eb:CreateFontString(nil, "OVERLAY")
        ns:Font(hint, 11)
        hint:SetPoint("LEFT", 7, 0)
        hint:SetText(ns:Tr(hintText))
        hint:SetJustifyH("LEFT")
        if hint.SetWordWrap then hint:SetWordWrap(false) end
        local function FitHint(_, bw)                         -- (the hint stays inside the box, whatever its width)
            bw = tonumber(bw)
            if bw and not ns:IsSecret(bw) and bw > 20 then hint:SetWidth(bw - 14) end
        end
        FitHint(eb, w)
        eb:HookScript("OnSizeChanged", FitHint)
        if hooksecurefunc then
            hooksecurefunc(eb, "SetWidth", function(self, bw) FitHint(self, bw) end)
            hooksecurefunc(eb, "SetSize", function(self, bw) FitHint(self, bw) end)
        end
        ns:Paint(hint, "SetTextColor", "faint")
        eb.hint = hint
        eb:SetScript("OnTextChanged", function(self)
            local t = self:GetText()
            if type(t) == "string" and t ~= "" then hint:Hide() else hint:Show() end
        end)
    end
    return eb
end

-- A box holding text ready for Ctrl+C --------------------------------------------------------
local copyBox
function ns:ShowCopyBox(text, caption)
    local th = ns.theme
    if not copyBox then
        copyBox = CreateFrame("Frame", "FantasyGlassUICopyBox", UIParent, ns.template)
        copyBox:SetSize(460, 74)
        copyBox:SetPoint("CENTER", 0, 140)
        copyBox:SetFrameStrata("TOOLTIP")
        copyBox:SetBackdrop(ns.BACKDROP)
        ns:Paint(copyBox, "SetBackdropColor", "window", 0.97)
        ns:Paint(copyBox, "SetBackdropBorderColor", "@border", 1)
        ns:Dress(copyBox)
        copyBox.label = copyBox:CreateFontString(nil, "OVERLAY")
        ns:Font(copyBox.label, 11)
        copyBox.label:SetPoint("TOPLEFT", 12, -10)
        copyBox.label:SetWidth(404)                              -- (a long caption takes two lines, never runs out of the box nor under the X)
        copyBox.close = ns:CreateButton(copyBox, "X", 24, 22, function() copyBox:Hide() end)   -- (a real way out for the mouse, as well as Esc and Enter)
        copyBox.close:SetPoint("TOPRIGHT", -6, -6)
        copyBox.label:SetWordWrap(true)
        if copyBox.label.SetMaxLines then copyBox.label:SetMaxLines(2) end
        copyBox.label:SetJustifyH("LEFT")
        ns:Paint(copyBox.label, "SetTextColor", "dim")
        local eb = ns:CreateEditBox(copyBox, 436, 24)
        eb:SetPoint("BOTTOM", 0, 12)
        ns:Paint(eb, "SetBackdropBorderColor", "@accent", 1)
        eb:SetScript("OnEscapePressed", function() copyBox:Hide() end)
        eb:SetScript("OnEnterPressed", function() copyBox:Hide() end)
        copyBox.eb = eb
        ns.GameInsert(UISpecialFrames, "UISpecialFrames", "FantasyGlassUICopyBox")
    end
    copyBox.label:SetText(caption or "Press Ctrl+C to copy, Esc to close")
    -- (the box grows with the font scale: the caption's measured height, else two lines of it, above a field as tall as its text)
    local scale = tonumber(ns.fontScale) or 1
    local field = math.max(24, math.ceil(18 * scale) + 6)
    local cap = tonumber(copyBox.label.GetStringHeight and copyBox.label:GetStringHeight())
    if not cap or cap <= 0 or ns:IsSecret(cap) then cap = 2 * math.ceil(13 * scale) end
    cap = math.min(cap, 2 * math.ceil(14 * scale))         -- (two lines at most: SetMaxLines)
    copyBox.eb:SetHeight(field)
    copyBox.fitHeight = math.max(74, math.ceil(10 + cap + 8 + field + 12))
    copyBox:SetHeight(copyBox.fitHeight)
    copyBox.eb:SetText(text or "")
    copyBox:Show()
    copyBox.eb:SetFocus()
    copyBox.eb:HighlightText()
    return copyBox
end

-- A status bar in the Fantasy Glass UI look: dark trough, flat fill, glassy sheen.
function ns:NewStatusBar(parent, border, noSheen, initial, troughAlpha, background)
    local bar = CreateFrame("StatusBar", nil, parent)
    bar:SetStatusBarTexture(ns.BAR or ns.FLAT)
    bar:SetMinMaxValues(0, 1)
    bar:SetValue(initial == nil and 0 or initial)
    if background ~= false then
        local bg = bar:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetTexture(ns.FLAT)
        if background == "black" then
            bg:SetVertexColor(0, 0, 0, troughAlpha or 0.6)
        else
            bar.bg = bg
            ns:Paint(bg, "SetVertexColor", "trough", troughAlpha or 0.95)
        end
    end
    if not noSheen then
    local sheen = bar:CreateTexture(nil, "ARTWORK", nil, 2)
    sheen:SetAllPoints()
    sheen:SetTexture(ns.FLAT)
    if sheen.SetGradient and CreateColor then
        sheen:SetGradient("VERTICAL", CreateColor(0, 0, 0, 0.28), CreateColor(1, 1, 1, 0.14))
    else
        sheen:SetVertexColor(1, 1, 1, 0.05)
    end
    bar.sheen = sheen                                   -- (Starcut cuts it to the bar's shape too)
    end
    if border then ns:AddBorder(bar, 0, 0, 0, 1) end
    return bar
end

-- Shared label geometry for timers and meter bars. Optional gap keeps long names out of right-hand values.
function ns:AlignBarLabels(left, right, inset, gap)
    left:ClearAllPoints(); right:ClearAllPoints()
    right:SetPoint("RIGHT", -inset, 0)
    left:SetPoint("LEFT", inset, 0)
    if gap then left:SetPoint("RIGHT", right, "LEFT", -gap, 0) end
end

-- A one-line label. (It does not wrap: text longer than its width is cut short with "...". For a
-- sentence or anything with several lines, switch wrapping on, or make one of these per line.)
function ns:NewText(parent, size, justify, title)
    local fs = parent:CreateFontString(nil, "OVERLAY")
    ns:Font(fs, size, title)
    fs:SetJustifyH(justify or "LEFT")
    fs:SetWordWrap(false)
    return fs
end


-- A window of selectable text (Ctrl+A, Ctrl+C). Used for the self-check report and for copying chat.
local textWin
-- What someone has to do to get a report to the address, as a list of steps in order.
function ns:ReportSteps(link)
    if type(link) ~= "string" or link == "" then return {} end
    if link:find("@", 1, true) and not link:find("://", 1, true) then            -- an email address
        return { "Click the address above and press Ctrl+C to copy it. Start a new email to that address.",
                 "Click in the report below, then press Ctrl+A and Ctrl+C to copy all of it.",
                 "Paste it into the email (Ctrl+V) and send it." }
    end
    if ns.reportAsFile then                                                       -- a form with a file upload
        return { "Click in the report below, then press Ctrl+A and Ctrl+C to copy all of it.",
                 "Open Notepad (or any text editor) and press Ctrl+V to paste it.",
                 "Save it as a file, somewhere you can find it again.",
                 "Click the address above, press Ctrl+C, and paste it into your web browser.",
                 "On the page that opens, upload the file you saved." }
    end
    return { "Click the address above, press Ctrl+C, and paste it into your web browser.",
             "Click in the report below, then press Ctrl+A and Ctrl+C to copy all of it.",
             "Paste it (Ctrl+V) into the page that opened." }
end

-- link (optional): an address to send the text to. It gets a row of its own under the title: the
-- address in a box that selects itself when clicked, and a numbered list of what to do with it.
-- alt (optional, with a link): a second place, { label = "...", link = "..." }, in a row of its own
-- under the first (the report: the Discord server, besides the form).
-- 14.0 (roadmap 42): the patch notes window. Each release a heading in the accent and its changes as bullet
-- lines; "See all changes" lists every release; "Copy as text" opens the plain text to copy.
local notesWin
function ns:ShowPatchNotes(entries, more)
    entries = entries or {}
    if not notesWin then
        local W, H = 600, 470
        notesWin = CreateFrame("Frame", "FantasyGlassUIPatchNotes", UIParent, ns.template)
        notesWin:SetSize(W, H)
        notesWin:SetPoint("CENTER")
        notesWin:SetFrameStrata("DIALOG")
        if notesWin.SetToplevel then notesWin:SetToplevel(true) end
        notesWin:SetBackdrop(ns.BACKDROP)
        ns:Paint(notesWin, "SetBackdropColor", "@bg", 1)
        ns:Paint(notesWin, "SetBackdropBorderColor", "@border", 1)
        ns:Dress(notesWin)
        notesWin:EnableMouse(true)
        notesWin:SetMovable(true)
        notesWin:SetClampedToScreen(true)
        notesWin:RegisterForDrag("LeftButton")
        notesWin:SetScript("OnDragStart", notesWin.StartMoving)
        notesWin:SetScript("OnDragStop", notesWin.StopMovingOrSizing)
        ns.GameInsert(UISpecialFrames, "UISpecialFrames", "FantasyGlassUIPatchNotes")
        notesWin.title = ns:NewText(notesWin, 17, "LEFT", true)
        notesWin.title:SetPoint("TOPLEFT", 18, -14)
        notesWin.title:SetText(ns:Tr("What's new in Fantasy Glass UI"))
        ns:Paint(notesWin.title, "SetTextColor", "@accent")
        local close = ns:CreateButton(notesWin, "X", 22, 22, function() notesWin:Hide() end)
        close:SetPoint("TOPRIGHT", -8, -8)
        -- (14.0, Starcut 196) a release with a tour (its entry's `tour`) offers it beside the X
        notesWin.tour = ns:CreateButton(notesWin, "Take the tour", 120, 22, function()
            notesWin:Hide()
            if ns.StartWhatsNewTour then ns:StartWhatsNewTour() end
        end)
        notesWin.tour:SetPoint("RIGHT", close, "LEFT", -6, 0)
        notesWin.title:SetPoint("RIGHT", notesWin.tour, "LEFT", -8, 0)
        if notesWin.title.SetWordWrap then notesWin.title:SetWordWrap(false) end
        close.suiNavLabel = ns:Tr("Close")
        local area, sheet = ns:ScrollArea(notesWin, W - 46, H - 118)    -- (14.5: room for the line above the buttons)
        area:SetPoint("TOPLEFT", 18, -46)
        notesWin.area, notesWin.sheet, notesWin.lines, notesWin.contentW = area, sheet, {}, W - 46
        local all = ns:CreateButton(notesWin, "See all changes", 150, 26, function() ns:ShowPatchNotes(ns:PatchNoteEntries(nil, true), 0) end)
        all:SetPoint("BOTTOMLEFT", 18, 14)
        notesWin.all = all
        local copy = ns:CreateButton(notesWin, "Copy as text", 130, 26, function()
            local out = {}
            for _, e in ipairs(notesWin.shown or {}) do
                out[#out + 1] = ns:Tr("Version") .. " " .. e[1]
                for _, line in ipairs(e[2]) do out[#out + 1] = "  - " .. ns:Tr(line) end
                out[#out + 1] = ""
            end
            notesWin:Hide()
            ns:ShowTextWindow("What's new in Fantasy Glass UI", table.concat(out, "\n"))
        end)
        copy:SetPoint("LEFT", all, "RIGHT", 8, 0)
        -- (14.5) the same releases on the website's changelog, where each line links to its setting or command
        local web = ns:CreateButton(notesWin, "On the website", 140, 26, function()
            ns:ShowCopyBox(ns.PatchNotesLink(notesWin.shown), ns:Tr("Every change on the website's changelog: Ctrl+C to copy, then paste it in your browser."))
        end)
        web:SetPoint("LEFT", copy, "RIGHT", 8, 0)
        notesWin.web = web
        local foot = ns:NewText(notesWin, 11, "RIGHT")
        foot:SetPoint("BOTTOMRIGHT", -18, 46)
        foot:SetText(ns:Tr("/fgui new shows this again"))
        ns:Paint(foot, "SetTextColor", "faint")
    end
    if ns.RegisterOwnedKeyWindow then ns.RegisterOwnedKeyWindow(notesWin) end
    notesWin.shown = entries
    local sheet, pool, width = notesWin.sheet, notesWin.lines, notesWin.contentW - 8
    for _, fs in ipairs(pool) do fs:Hide() end
    local n, y = 0, 0
    local function Line(text, size, heading, indent, gap, pad)
        n = n + 1
        local fs = pool[n]
        if not fs then fs = sheet:CreateFontString(nil, "OVERLAY"); fs:SetJustifyH("LEFT"); pool[n] = fs end
        ns:Font(fs, size, heading)
        if fs.SetWordWrap then fs:SetWordWrap(true) end
        fs:SetWidth(width - indent - (pad or 0))
        fs:ClearAllPoints()
        y = y - (gap or 0)
        fs:SetPoint("TOPLEFT", sheet, "TOPLEFT", indent, y)
        fs:SetText(text)
        if heading then ns:Paint(fs, "SetTextColor", "@accent") else ns:Paint(fs, "SetTextColor", "text") end
        fs:Show()
        local h = tonumber(fs.GetStringHeight and fs:GetStringHeight()) or size
        if ns:IsSecret(h) or h < size then h = size + 2 end
        y = y - h - 4
        return fs
    end
    -- (15.0, idea 170) a line that names a command has a "Try it" button: the command, in the chat box
    notesWin.tries = rawget(notesWin, "tries") or {}
    local nTry = 0
    local function Try(fs, cmd)
        nTry = nTry + 1
        local b = notesWin.tries[nTry]
        if not b then
            b = ns:CreateButton(sheet, "Try it", 58, 18, function(self) if ns.PatchNoteTry then ns.PatchNoteTry(self.suiTryCmd) end end)
            ns:HookScriptOn("Patch notes", b, "OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_LEFT")
                GameTooltip:AddLine(tostring(self.suiTryCmd or ""), 1, 0.82, 0)
                GameTooltip:AddLine(ns:Tr("Puts it in the chat box: press Enter to try it."), 1, 1, 1, true)
                GameTooltip:Show()
            end)
            ns:HookScriptOn("Patch notes", b, "OnLeave", function() GameTooltip:Hide() end)
            notesWin.tries[nTry] = b
        end
        b.suiTryCmd = cmd
        b:ClearAllPoints()
        b:SetPoint("TOPLEFT", fs, "TOPRIGHT", 6, 2)
        b:Show()
    end
    notesWin.headings = 0
    local have = ns.KnownCommands and ns.KnownCommands()           -- (15.0: the commands /fgui help knows, once)
    for i, e in ipairs(entries) do
        Line(ns:Tr("Version") .. " " .. e[1], 15, true, 0, i > 1 and 10 or 0)
        notesWin.headings = notesWin.headings + 1
        for _, text in ipairs(e[2]) do
            local cmd = have and ns.PatchNoteCommand(text, have)
            local fs = Line((ns.GemBullet and ns.GemBullet() or "\226\128\162") .. "  " .. ns:Tr(text), 12, false, 10, nil, cmd and 66 or nil)
            if cmd then Try(fs, cmd) end
        end
    end
    if (more or 0) > 0 then Line(format(ns:Tr("And %d earlier updates since yours: the full list is in the changelog on CurseForge and GitHub."), more), 11, false, 0, 8) end
    for i = nTry + 1, #notesWin.tries do notesWin.tries[i]:Hide() end
    notesWin.tryCount = nTry
    sheet:SetWidth(width)
    if notesWin.area.SetContentHeight then notesWin.area:SetContentHeight(math.max(1, -y)) end
    notesWin.all:SetShown(#entries < #ns.whatsNew)
    notesWin.hasTour = ns.PatchNotesHaveTour(entries)
    notesWin.tour:SetShown(notesWin.hasTour)
    notesWin:Show()
    return notesWin
end
ns.PatchNotesWindow = function() return notesWin end
-- (14.5) The website's changelog at the newest of these releases (https://fantasyglassui.com/changelog/#v14-0-3).
function ns.PatchNotesLink(entries)
    local e = type(entries) == "table" and entries[1]
    local v = type(e) == "table" and e[1]
    if type(v) == "string" and v:match("^%d+%.%d+[%.%d]*$") then
        return "https://fantasyglassui.com/changelog/#v" .. (v:gsub("%.", "-"))
    end
    return "https://fantasyglassui.com/changelog/"
end
-- (14.0) Does one of these releases come with a tour (and is the tour there to take)?
function ns.PatchNotesHaveTour(entries)
    if not ns.StartWhatsNewTour then return false end
    for _, e in ipairs(type(entries) == "table" and entries or {}) do
        if type(e) == "table" and e.tour == true then return true end
    end
    return false
end

function ns:ShowTextWindow(title, text, toBottom, link, alt)
    if not textWin then
        textWin = CreateFrame("Frame", "FantasyGlassUIText", UIParent, ns.template)
        textWin:SetSize(640, 440)
        textWin:SetPoint("CENTER")
        -- This window is for reading and copying, and it is usually opened from another of our windows
        -- (the options, for a report). So it sits on a layer above them, and it is solid: the window
        -- opacity setting is not applied to it, because text over text can't be read.
        textWin:SetFrameStrata("FULLSCREEN_DIALOG")
        if textWin.SetToplevel then textWin:SetToplevel(true) end
        textWin:SetBackdrop(ns.BACKDROP)
        ns:Paint(textWin, "SetBackdropColor", "@bg", 1)
        ns:Paint(textWin, "SetBackdropBorderColor", "@border", 1)
        ns:Dress(textWin)
        if ns.TitlePlate then ns:TitlePlate(textWin, 36) end              -- (14.0) an engraved plate or frosted strip under the title
        textWin:EnableMouse(true)
        textWin:SetMovable(true)
        textWin:SetClampedToScreen(true)
        textWin:RegisterForDrag("LeftButton")
        textWin:SetScript("OnDragStart", textWin.StartMoving)
        ns:KeepPlace(textWin, "TextWindow")
        ns.GameInsert(UISpecialFrames, "UISpecialFrames", "FantasyGlassUIText")
        textWin.title = ns:NewText(textWin, 15, "LEFT", true)
        textWin.title:SetPoint("TOPLEFT", 16, -12)
        local hint = ns:NewText(textWin, 11, "LEFT")
        hint:SetPoint("LEFT", textWin.title, "RIGHT", 12, 0)
        hint:SetText(ns:Tr("click in the text, Ctrl+A then Ctrl+C to copy"))
        ns:Paint(hint, "SetTextColor", "faint")
        textWin.hint = hint
        local close = ns:CreateButton(textWin, "X", 22, 22, function() if ns.FadeClose then ns:FadeClose(textWin) else textWin:Hide() end end)   -- (14.0: fades out)
        close:SetPoint("TOPRIGHT", -8, -8)
        hint:SetPoint("RIGHT", close, "LEFT", -8, 0)            -- (cut short before the X when the title is long)
        local sf = CreateFrame("ScrollFrame", nil, textWin)
        sf:SetPoint("TOPLEFT", 16, -40)
        sf:SetPoint("BOTTOMRIGHT", -16, 14)
        sf:EnableMouseWheel(true)
        sf:SetScript("OnMouseWheel", function(self, delta)
            local range = self:GetVerticalScrollRange() or 0
            self:SetVerticalScroll(math.max(0, math.min(range, (self:GetVerticalScroll() or 0) - delta * 60)))
        end)
        local box = CreateFrame("EditBox", nil, sf)
        box:SetMultiLine(true)
        box:SetAutoFocus(false)
        ns:Font(box, 12)
        box:SetWidth(600)
        box:SetScript("OnEscapePressed", function() textWin:Hide() end)
        sf:SetScrollChild(box)
        textWin.sf, textWin.box = sf, box
        close.suiNavLabel = ns:Tr("Close")
    end
    if ns.RegisterOwnedKeyWindow then ns.RegisterOwnedKeyWindow(textWin) end
    if link and not textWin.linkBox then
        local label = ns:NewText(textWin, 12, "LEFT", true)
        label:SetPoint("TOPLEFT", 16, -44)
        ns:Paint(label, "SetTextColor", "@accent")
        local lb = ns:CreateEditBox(textWin, 400, 22)
        lb:SetPoint("LEFT", label, "RIGHT", 10, 0)
        lb:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
        lb:SetScript("OnMouseUp", function(self) self:SetFocus(); self:HighlightText() end)
        lb:SetScript("OnTextChanged", function(self, byUser)           -- it is for copying from, not for typing in
            if byUser then self:SetText(self.link or ""); self:HighlightText() end
        end)
        local altLabel = ns:NewText(textWin, 12, "LEFT", true)
        altLabel:SetPoint("TOPLEFT", 16, -76)
        ns:Paint(altLabel, "SetTextColor", "@accent")
        local ab = ns:CreateEditBox(textWin, 300, 22)
        ab:SetPoint("LEFT", altLabel, "RIGHT", 10, 0)
        ab:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
        ab:SetScript("OnMouseUp", function(self) self:SetFocus(); self:HighlightText() end)
        ab:SetScript("OnTextChanged", function(self, byUser)
            if byUser then self:SetText(self.link or ""); self:HighlightText() end
        end)
        textWin.altLabel, textWin.altBox = altLabel, ab
        local how = ns:NewText(textWin, 12, "LEFT", true)
        how:SetPoint("TOPLEFT", 16, -76)
        how:SetText(ns:Tr("How to send it"))
        ns:Paint(how, "SetTextColor", "@accent")
        -- The steps: a list, one line of text each, each free to wrap onto a second line. Every step
        -- hangs from the one above it, so a step that wraps pushes the rest down instead of being cut.
        local steps = {}
        for i = 1, 5 do
            local fs = textWin:CreateFontString(nil, "OVERLAY")
            ns:Font(fs, 12)
            fs:SetJustifyH("LEFT")
            if fs.SetJustifyV then fs:SetJustifyV("TOP") end
            fs:SetWidth(604)
            fs:SetWordWrap(true)
            if i == 1 then fs:SetPoint("TOPLEFT", how, "BOTTOMLEFT", 4, -6) else fs:SetPoint("TOPLEFT", steps[i - 1], "BOTTOMLEFT", 0, -5) end
            ns:Paint(fs, "SetTextColor", "text")
            steps[i] = fs
        end
        local rule = textWin:CreateTexture(nil, "ARTWORK")             -- a line between the instructions and the report
        rule:SetTexture(ns.FLAT)
        rule:SetHeight(1)
        ns:Paint(rule, "SetVertexColor", "@border", 0.8)
        textWin.linkLabel, textWin.linkBox, textWin.linkHow, textWin.linkSteps, textWin.linkRule = label, lb, how, steps, rule
    end
    local lastStep
    if textWin.linkBox then
        local list = link and ns:ReportSteps(link) or {}
        if link then
            local email = link:find("@", 1, true) and not link:find("://", 1, true)
            textWin.linkLabel:SetText(ns:Tr(email and "Email this report to" or "Send this report to"))
            textWin.linkBox.link = link
            textWin.linkBox:SetText(link)
            if textWin.linkBox.SetCursorPosition then textWin.linkBox:SetCursorPosition(0) end
        end
        for i, fs in ipairs(textWin.linkSteps) do
            if list[i] then
                fs:SetText(ns:AccentHex() .. i .. ".|r  " .. ns:Tr(list[i]))
                fs:Show()
                lastStep = fs
            else
                fs:SetText("")                               -- (an empty line takes no room, so later ones close up)
                fs:Hide()
            end
        end
        for _, piece in ipairs({ textWin.linkLabel, textWin.linkBox, textWin.linkHow, textWin.linkRule }) do
            if link then piece:Show() else piece:Hide() end
        end
        local hasAlt = link and type(alt) == "table" and type(alt.link) == "string" and alt.link ~= ""
        textWin.linkHow:ClearAllPoints()
        textWin.linkHow:SetPoint("TOPLEFT", 16, hasAlt and -108 or -76)
        if hasAlt then
            textWin.altLabel:SetText(ns:Tr(alt.label or ""))
            textWin.altBox.link = alt.link
            textWin.altBox:SetText(alt.link)
            if textWin.altBox.SetCursorPosition then textWin.altBox:SetCursorPosition(0) end
            local w = tonumber(textWin.altLabel.GetStringWidth and textWin.altLabel:GetStringWidth()) or 300
            textWin.altBox:SetWidth(math.max(160, math.min(400, 598 - w)))     -- (whatever room the label leaves)
            textWin.altLabel:Show(); textWin.altBox:Show()
        else
            textWin.altLabel:Hide(); textWin.altBox:Hide()
        end
        if lastStep then
            textWin.linkRule:ClearAllPoints()
            textWin.linkRule:SetPoint("TOPLEFT", lastStep, "BOTTOMLEFT", -4, -9)
            textWin.linkRule:SetWidth(608)
        end
    end
    textWin:SetHeight(lastStep and (textWin.altBox and textWin.altBox:IsShown() and 572 or 540) or 440)   -- taller with instructions, so the report keeps its room
    if textWin.hint then                                     -- the one-line hint would only repeat the first step
        if lastStep then textWin.hint:Hide() else textWin.hint:Show() end
    end
    textWin.sf:ClearAllPoints()                              -- the report starts under whatever is above it
    if lastStep then
        textWin.sf:SetPoint("TOPLEFT", lastStep, "BOTTOMLEFT", -4, -18)
        textWin.sf:SetPoint("BOTTOMRIGHT", textWin, "BOTTOMRIGHT", -16, 14)
    else
        textWin.sf:SetPoint("TOPLEFT", 16, -40)
        textWin.sf:SetPoint("BOTTOMRIGHT", -16, 14)
    end
    textWin.link = link
    textWin.sourceTitle = title
    textWin.title:SetText(ns:Tr(title or ""))
    textWin.box:SetText(text or "")
    textWin:Show()
    if textWin.Raise then textWin:Raise() end                -- in front of anything else on its layer
    textWin.sf:SetVerticalScroll(0)
    if toBottom then
        ns:After(0.05, function()
            if textWin.sf.GetVerticalScrollRange then textWin.sf:SetVerticalScroll(textWin.sf:GetVerticalScrollRange() or 0) end
        end)
    end
end


-- Clear only the nearby-chat copy window, not an unrelated report sharing the frame.
function ns.ClearHeardCopy()
    if textWin and textWin.sourceTitle == "Said nearby" then
        textWin.box:SetText("")
        textWin.box:ClearFocus()
        textWin:Hide()
        textWin.sourceTitle = nil
    end
end

-- Smooth bars ---------------------------------------------------------------------------------------
-- ns:SetBar(bar, value) glides to the new value. Newer clients can do that themselves (and can do it
-- with hidden combat values); otherwise we glide readable numbers ourselves and set hidden ones at once.
local EASE = Enum and Enum.StatusBarInterpolation and Enum.StatusBarInterpolation.ExponentialEaseOut
local gliding = {}
function ns:SetBar(bar, value)
    if not ns.db.smoothBars or not ns:Motion() then gliding[bar] = nil; bar:SetValue(value) return end
    if EASE ~= nil then bar:SetValue(value, EASE) return end
    if ns:IsSecret(value) or type(value) ~= "number" then gliding[bar] = nil; bar:SetValue(value) return end
    gliding[bar] = value
end
do
    local f = CreateFrame("Frame")
    local function Glide(bar, target, e)
        local cur = bar:GetValue()
        if ns:IsSecret(cur) or type(cur) ~= "number" then error("unreadable") end
        local lo, hi = bar:GetMinMaxValues()
        local span = (type(lo) == "number" and type(hi) == "number" and not ns:IsSecret(hi)) and math.abs(hi - lo) or 1
        local step = cur + (target - cur) * math.min(1, e * 12)
        if math.abs(target - step) <= span * 0.004 then
            bar:SetValue(target)
            gliding[bar] = nil
        else
            bar:SetValue(step)
        end
    end
    f:SetScript("OnUpdate", function(_, e)
        for bar, target in pairs(gliding) do
            if not pcall(Glide, bar, target, e) then gliding[bar] = nil; pcall(bar.SetValue, bar, target) end
        end
    end)
end

-- Windows fade in when they open (our own frames only).
function ns:FadeIn(frame)
    if frame.suiFade or not (frame.CreateAnimationGroup and frame.HookScript) then return end
    local group = frame:CreateAnimationGroup()
    local a = group:CreateAnimation("Alpha")
    a:SetFromAlpha(0)
    a:SetToAlpha(1)
    a:SetDuration(0.14)
    if a.SetSmoothing then a:SetSmoothing("OUT") end
    if group.SetToFinalAlpha then group:SetToFinalAlpha(true) end
    frame.suiFade = group
    frame:HookScript("OnShow", function()
        if ns.db.fades and ns:Motion() and not InCombatLockdown() then group:Stop(); group:Play() end
    end)
end

-- A short colored flash over a bar (critical hits, critical heals).
function ns:Flasher(bar)
    local t = bar:CreateTexture(nil, "OVERLAY")
    t:SetAllPoints()
    t:SetTexture(ns.FLAT)
    t:SetAlpha(0)
    local group = t:CreateAnimationGroup()
    local a = group:CreateAnimation("Alpha")
    a:SetFromAlpha(0.55)
    a:SetToAlpha(0)
    a:SetDuration(0.45)
    return function(r, g, b)
        if not ns:FlashAllowed(bar) then return end               -- (Safe flashing: at most three a second)
        local gentle = ns.db and ns.db.safeFlash
        a:SetFromAlpha(gentle and 0.22 or 0.55)
        a:SetDuration(gentle and 0.8 or 0.45)
        t:SetVertexColor(r, g, b)
        group:Stop()
        group:Play()
    end
end


-- Panel tabs: the game still shows and hides its (now invisible) "active" art when you switch tabs,
-- so reading that tells us which tab is selected. The selected one gets an accent tint.
function ns.RenderPanelTab(tab)
    if not tab.suiFill then return end
    local mark = (IsTexture(tab.LeftActive) and tab.LeftActive) or (IsTexture(tab.SquareBackgroundActive) and tab.SquareBackgroundActive)
    local selected = ns:TabSelectionChanged(tab, mark or nil)
    if selected == nil then return end
    if selected then ns:Paint(tab.suiFill, "SetVertexColor", "@accent", 0.45)
    else ns:Paint(tab.suiFill, "SetVertexColor", "plate", 1) end
    if ns.StarcutTab and rawget(tab, "suiPanelTab") then pcall(ns.StarcutTab, ns, tab, selected) end
    if ns.ChromeTab then pcall(ns.ChromeTab, tab, selected) end
end

-- Helpers for window-specific passes (Character.lua, Polish.lua) -----------------------------------
ns.kit = {}
local kit = ns.kit
kit.IsTexture = IsTexture
function kit.Hide(o) if type(o) == "table" and o.SetAlpha then pcall(o.SetAlpha, o, 0) end end

-- Keep a piece's shape but drain its gold and tint it with a theme color.
function kit.Tint(tex, role, alpha)
    if not IsTexture(tex) or tex.sui or tex.suiTinted then return end
    tex.suiTinted = true
    if tex.SetDesaturated then pcall(tex.SetDesaturated, tex, true) end
    ns:Paint(tex, "SetVertexColor", role or "@btn", alpha)
end

-- A flat plate drawn on the frame itself (its own icon stays on top), with our rim set in by `inset`.
function kit.Plate(frame, inset, role, alpha)
    local fill = frame:CreateTexture(nil, "BACKGROUND", nil, -8)
    fill:SetPoint("TOPLEFT", inset, -inset)
    fill:SetPoint("BOTTOMRIGHT", -inset, inset)
    fill:SetTexture(ns.FLAT)
    ns:Paint(fill, "SetVertexColor", role or "bg3", alpha or 0.9)
    fill.sui = true
    ns:AddBorder(frame, 0, 0, 0, 1, -inset)
    return fill
end

-- A section heading: plate with an accent underline.
function kit.Heading(frame, fontString, size)
    if frame.suiHeading then return end
    frame.suiHeading = true
    local fill = frame:CreateTexture(nil, "BACKGROUND")
    fill:SetPoint("TOPLEFT", 2, -2)
    fill:SetPoint("BOTTOMRIGHT", -2, 2)
    fill:SetTexture(ns.FLAT)
    ns:Paint(fill, "SetVertexColor", "plate", 0.6)
    fill.sui = true
    local line = frame:CreateTexture(nil, "BORDER")
    line:SetHeight(1)
    line:SetPoint("BOTTOMLEFT", fill, "BOTTOMLEFT", 0, 0)
    line:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", 0, 0)
    line:SetTexture(ns.FLAT)
    ns:Paint(line, "SetVertexColor", "@accent", 0.9)
    line.sui = true
    if type(fontString) == "table" and fontString.SetFont then ns:Font(fontString, size or 13, true) end
end

-- Hide every named piece whose key matches a pattern ("^InsetBorder", "Filigree").
function kit.HideKeys(frame, pattern)
    if type(frame) ~= "table" then return end
    for k, v in pairs(frame) do
        if type(k) == "string" and k:find(pattern) and IsTexture(v) then v:SetAlpha(0) end
    end
end

-- Buttons that are wrapped in ornate nine-slice child frames (equipment slots, spell buttons).
function kit.HideNineSliceChildren(frame)
    if type(frame) ~= "table" or not frame.GetChildren then return end
    for _, child in ipairs({ frame:GetChildren() }) do
        if type(child) == "table" and IsTexture(child.TopLeftCorner) and IsTexture(child.BottomRightCorner) then child:SetAlpha(0) end
    end
end

-- A flat field or plate on a control (the same paint our own edit boxes and buttons get).
function kit.Control(frame, role, inset) PaintControl(frame, role or "field", inset or 0) end

-- An item button (vendor goods, mail attachments): its slot art goes, the icon is squared off and
-- cropped, and it gets our rim. kit.ItemQuality then keeps the rim in the item's quality color by
-- reading the game's own (now invisible) quality border, which the game still shows, hides and colors.
function kit.ItemButton(btn, icon)
    if type(btn) ~= "table" or btn.suiItem or not btn.CreateTexture then return end
    btn.suiItem = true
    icon = icon or btn.icon or btn.Icon
    kit.Hide(btn.NormalTexture or (btn.GetNormalTexture and btn:GetNormalTexture()))
    if IsTexture(icon) then
        for _, key in ipairs({ "Mask", "CircleMask", "IconMask" }) do              -- round or shaped icons become square
            if type(btn[key]) == "table" and icon.RemoveMaskTexture then pcall(icon.RemoveMaskTexture, icon, btn[key]) end
        end
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end
    ns:AddBorder(btn, 0, 0, 0, 1, 0)
    if ns.StarcutSlot then ns:StarcutSlot(btn, IsTexture(icon) and icon or nil) end   -- (14.0, Starcut: cut like a bag slot)
end
function kit.ItemQuality(btn)
    local rim, mark = btn.suiBorder, btn.IconBorder
    if not rim or not IsTexture(mark) then return end
    if mark:IsShown() then
        local r, g, b = ns.SafeColor(mark)                  -- (14.5: all three plain, or nil)
        if r then
            mark:SetAlpha(0)
            rim:SetBackdropBorderColor(r, g, b, 1)
            if ns.StarcutSlotRim then ns.StarcutSlotRim(btn, r, g, b) end        -- (14.0: the cut rim takes the quality color too)
            return
        end
    end
    ns:Paint(rim, "SetBackdropBorderColor", "@border", 1)
    if ns.StarcutSlotRim then ns.StarcutSlotRim(btn) end
end

-- Bars built from a Fill texture cut to shape by a Mask, inside an ornate Border on a Background
-- (profession ranks, and the reputation and skill bars of the character window). The ornate frame
-- and backdrop go, on a flat trough with our rim. The trough is fitted to FillArea when the bar has
-- one, otherwise to the bar's own frame. (Never to the mask: a mask is only as wide as the bar but can
-- be many times taller, and a trough sized to it covers half the window.)
--
-- The rank bars of the professions (no FillArea; the game widens the Mask to show the rank and puts
-- a Flare at its end) draw their Fill 18 px tall 3 px below the frame's top, so it hung 3 px out of
-- our box, and carry each profession's own art (Tailoring's arcs) and a glow. On those the game's Fill
-- and Flare are hidden too, and our own status bar (ns:NewStatusBar, the add-on's bar) fills the box,
-- RANK_INSET px inside it on every side, at the rank the game shows: read from the Mask's width, so it
-- follows the game's own easing. The label is centred on the box, above the fill.
local RANK_INSET = 1

local function RankProgress(bar)
    local ok, w, mw = pcall(function() return bar:GetWidth(), bar.Mask:GetWidth() end)
    if not ok or type(w) ~= "number" or type(mw) ~= "number" or ns:IsSecret(w) or ns:IsSecret(mw) or w <= 0 then return nil end
    local off = tonumber(bar.overrideMaskRightOffset) or 0        -- the game's width: bar width * progress + offset
    if mw <= 0 then                                                -- (a rank near 0 leaves the mask no width:
        local r = bar.ratio                                        --  the rank the game last set, if it is that small)
        if type(r) == "number" and not ns:IsSecret(r) and r >= 0 and r * w + off <= 0 then return r end
        return 0
    end
    return math.max(0, math.min(1, (mw - off) / w))
end

local function ShowRank(bar)
    local fill = bar.suiRankFill
    if not fill then return end
    local p = RankProgress(bar)
    if p == nil and type(bar.ratio) == "number" and not ns:IsSecret(bar.ratio) then p = math.max(0, math.min(1, bar.ratio)) end
    if p ~= nil then fill:SetValue(p) end
end

-- Pieces of the game's that are moved: the label's frame (and, in Polish, the unlearn button). None of
-- them is protected in this client; if one ever is, it is left where it is in a fight and the layout is
-- done by the next pass after it (the window passes run twice a second).
local function Protected(f) return type(f) == "table" and f.IsProtected and f:IsProtected() and true or false end
function kit.CanMove(...)
    if not InCombatLockdown() then return true end
    for i = 1, select("#", ...) do if Protected((select(i, ...))) then return false end end
    return true
end

local function RankLayout(bar)
    if bar.suiRankLaidOut or not bar.suiRankFill then return end
    local rank = type(bar.Rank) == "table" and bar.Rank or nil
    if rank and not kit.CanMove(rank) then return end
    bar.suiRankLaidOut = true
    local lvl = bar.suiRankFill:GetFrameLevel()
    if rank and rank.ClearAllPoints then
        rank:ClearAllPoints()
        rank:SetPoint("LEFT", bar, "LEFT", 0, 0)
        rank:SetPoint("RIGHT", bar, "RIGHT", 0, 0)
    end
    for _, f in ipairs({ rank or false, bar.ExpansionDropdownButton or false }) do
        if type(f) == "table" and f.GetFrameLevel and type(lvl) == "number" then
            local own = f:GetFrameLevel()
            if type(own) == "number" and own <= lvl then f:SetFrameLevel(lvl + 1) end
        end
    end
end

local function RankFill(bar)
    ns:Kill(bar.Fill)
    if bar.Flare then ns:Kill(bar.Flare, true) end                 -- (the game sets its alpha back on each update)
    local fill = ns:NewStatusBar(bar)
    fill:SetPoint("TOPLEFT", bar, "TOPLEFT", RANK_INSET, -RANK_INSET)
    fill:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", -RANK_INSET, RANK_INSET)
    local lvl = bar.GetFrameLevel and bar:GetFrameLevel()
    if type(lvl) == "number" then fill:SetFrameLevel(lvl + 1) end
    ns:Paint(fill, "SetStatusBarColor", "@accent")
    bar.suiRankFill, bar.suiRankInset = fill, RANK_INSET
    if type(bar.Mask) == "table" and bar.Mask.SetWidth then
        hooksecurefunc(bar.Mask, "SetWidth", function() ShowRank(bar) end)
    end
    if type(bar.Update) == "function" then
        hooksecurefunc(bar, "Update", function() ShowRank(bar) end)
    end
    ShowRank(bar)
end

function kit.FlatBar(bar)
    if type(bar) ~= "table" or not IsTexture(bar.Fill) or not bar.CreateTexture then return end
    if bar.suiBar then RankLayout(bar) return end                  -- (a layout a fight put off is done now)
    bar.suiBar = true
    kit.Hide(bar.Background); kit.Hide(bar.Border)
    local hasArea = type(bar.FillArea) == "table" and bar.FillArea.GetObjectType
    local area = hasArea and bar.FillArea or bar
    local trough = bar:CreateTexture(nil, "BACKGROUND", nil, -8)
    trough:SetAllPoints(area)
    trough:SetTexture(ns.FLAT)
    ns:Paint(trough, "SetVertexColor", "trough", 0.9)
    trough.sui = true
    local th = ns.theme
    ns:Outline(area, -1, th.border[1], th.border[2], th.border[3], 1, "OVERLAY")
    local rank = type(bar.Rank) == "table" and bar.Rank.Text or bar.Text
    if type(rank) == "table" and rank.SetFont then ns:Font(rank, 11) end
    if not hasArea and type(bar.Mask) == "table" then
        RankFill(bar)
        RankLayout(bar)
    end
end

-- Art that is named after its frame instead of attached to it: MerchantMoneyBg + "Left" / "Middle" / "Right".
function kit.HideNamed(name, suffixes)
    for _, suffix in ipairs(suffixes or { "Left", "Middle", "Right" }) do kit.Hide(_G[name .. suffix]) end
end

-- Big icon tabs built as Background / SelectedTexture / Icon / Mask (character window, quest panel).
function kit.IconTab(tab)
    if type(tab) ~= "table" or tab.suiTab or not IsTexture(tab.SelectedTexture) then return end
    tab.suiTab, tab.suiChar = true, true
    kit.Hide(tab.Background)
    kit.Hide(tab.SelectedTexture)                      -- still shown/hidden by the game: we read that
    tab.suiFill = kit.Plate(tab, 5, "plate", 0.75)
    if IsTexture(tab.Icon) then
        if type(tab.Mask) == "table" and tab.Icon.RemoveMaskTexture then pcall(tab.Icon.RemoveMaskTexture, tab.Icon, tab.Mask) end
        tab.Icon:ClearAllPoints()
        tab.Icon:SetPoint("TOPLEFT", tab, "TOPLEFT", 7, -7)
        tab.Icon:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -7, 7)
    end
    if IsTexture(tab.HighlightTexture) then
        ns:ColorTex(tab.HighlightTexture, 1, 1, 1, 0.14)
        tab.HighlightTexture:ClearAllPoints()
        tab.HighlightTexture:SetPoint("TOPLEFT", tab, "TOPLEFT", 6, -6)
        tab.HighlightTexture:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -6, 6)
    end
    ns:WatchSkinTab(tab, "icon")
    if ns.RenderIconTab then pcall(ns.RenderIconTab, tab) end   -- (15.7) its selected look at once, not on the next tick
end
function ns.RenderIconTab(tab)
    local selected = ns:TabSelectionChanged(tab, tab.SelectedTexture)
    if selected == nil then return end
    if selected then
        ns:Paint(tab.suiBorder, "SetBackdropBorderColor", "@accent", 1)
        ns:Paint(tab.suiFill, "SetVertexColor", "@accent", 0.28)
    else
        ns:Paint(tab.suiBorder, "SetBackdropBorderColor", "@border", 1)
        ns:Paint(tab.suiFill, "SetVertexColor", "plate", 0.75)
    end
end

------------------------------------------------------------------------------------------
-- Starcut (11.12): bars cut to points at both ends, with a fine edge, a dark line under it so it
-- holds on bright ground, and a glow in the bar's own color. Used by the unit frames (the "Starcut"
-- frame style) and by every other bar of the add-on, so they all change together. Only the look
-- changes: each shape is a mask on the game's own textures.
------------------------------------------------------------------------------------------
local SC = ns.MEDIA .. "starcut\\"
-- (14.0) "Starcut on frames only" (ns.db.starcutFramesOnly): the unit, party and raid frames and the nameplates
-- keep the cut, and everything else (buttons, bag slots, windows, tooltips, the other bars) goes back to its
-- box. ns.StarcutFrames() is what the frames ask; ns.StarcutOn() is what everything else asks.
local scScope                                              -- (the choice as everything was last drawn with it)
local function ScOnly()
    local only = ns.db and ns.db.starcutFramesOnly and true or false
    if scScope == nil and ns.db then scScope = only end
    return only
end
-- (14.0) Starcut's own settings (Frames and bars > Starcut), each read through one small accessor that keeps it
-- in a safe range whatever a profile code brought. As they come, they give the look as it always was.
local function ScNum(key, lo, hi, usual)
    local v = ns.db and tonumber(ns.db[key]) or usual
    if v ~= v then v = usual end
    return math.max(lo, math.min(hi, v))
end
function ns.StarcutStrength()
    return math.max(.4, math.min(1.5, ScNum("starcutStrength", 40, 150, 100) / 100 * (ns.SignatureStrengthFactor and ns.SignatureStrengthFactor() or 1)))
end                 -- rims and glows, a share
function ns.StarcutGem(size) return math.floor((size or 1) * ScNum("starcutGem", 60, 160, 100) / 100 + 0.5) end   -- a star's size
function ns.StarcutRimWidth()                                                                       -- the line round a bar, pixels
    if ns.StarcutStrong and ns.StarcutStrong() then return 3 end                                    -- (15.0, idea 145: high-contrast Starcut, the thickest)
    return math.floor(ScNum("starcutRim", 1, 3, 1) + 0.5)
end
function ns.StarcutCut() return math.floor(ScNum("starcutCut", 6, 18, 12) / 3 + 0.5) * 3 end          -- a window's corner cut: 6, 9, 12, 15 or 18
function ns.StarcutQuality()                                -- 3 all of it, 2 no highlights or Starcut animation, 1 lite: no glows or stars either
    local q = ns.db and ns.db.starcutQuality
    if q == "AUTO" and ns.StarcutAutoLevel then return ns.StarcutAutoLevel() end     -- (14.5, idea 194: picked from the frame rate)
    return (q == "LOW" and 1) or (q == "MEDIUM" and 2) or 3
end
function ns.StarcutAnimated() return ns.StarcutQuality() == 3 and ns:Motion() and (not ns.StarcutDesignMotionAllowed or ns.StarcutDesignMotionAllowed()) end
function ns.StarcutPart(key) return not ns.db or ns.db[key] ~= false end      -- starcutBars, starcutButtons, starcutWindows, starcutTips
-- Worn always, only in a fight or only out of one (starcutWhen); ns.StarcutFight says which it is now.
local scFight, scGlow = false, 1
function ns.StarcutActive(when, fighting)
    if when == "COMBAT" then return fighting and true or false end
    if when == "NOCOMBAT" then return not fighting end
    return true
end
function ns.StarcutFight(now) if now ~= nil then scFight = now and true or false end return scFight end
-- What a rim, ring or highlight's own strength is multiplied by; the glows' share (dimmed out of a fight: StarcutSettings.lua).
function ns.StarcutShare(part)
    if part == "shade" then return 1 end
    if part == "shine" and ns.StarcutQuality() < 3 then return 0 end
    if (part == "rim" or part == "ring") and ns.StarcutStrong and ns.StarcutStrong() then return math.max(1, ns.StarcutStrength()) end   -- (15.0, idea 145)
    return ns.StarcutStrength()
end
function ns.StarcutGlowShare(level)
    if level ~= nil then scGlow = math.max(0, math.min(1, tonumber(level) or 1)) end
    return scGlow * ns.StarcutStrength()
end
-- (14.0) Starcut per frame: your frame, target and focus, party (boss, arena), raid frames and nameplates each
-- have a switch. ns.StarcutFrames(who) asks for one of them: `who` is a kind ("player", "target", "party",
-- "raid", "plates"), or a frame or bar that says its kind (scKind) or has a unit. Without `who`: Starcut at all.
ns.STARCUT_FRAME_KEYS = { player = "starcutPlayer", target = "starcutTarget", party = "starcutParty", raid = "starcutRaid", plates = "starcutPlates" }
local SC_UNIT_KIND = { player = "player", pet = "player", vehicle = "player", target = "target", targettarget = "target", focus = "target", focustarget = "target" }
function ns.StarcutKind(who)
    if type(who) == "string" then return ns.STARCUT_FRAME_KEYS[who] and who or nil end
    if type(who) ~= "table" then return nil end
    local k = rawget(who, "scKind")
    if type(k) == "string" then return ns.STARCUT_FRAME_KEYS[k] and k or nil end
    local u = rawget(who, "realUnit") or rawget(who, "unit")
    if type(u) ~= "string" then return nil end
    if SC_UNIT_KIND[u] then return SC_UNIT_KIND[u] end
    if u:match("^party%d") or u:match("^boss%d") or u:match("^arena%d") then return "party" end
    if u:match("^raid%d") then return "raid" end
    if u:match("^nameplate%d") then return "plates" end
    return nil
end
function ns.StarcutFrameSwitch(who)                        -- false when that kind of frame was switched off
    local key = ns.STARCUT_FRAME_KEYS[ns.StarcutKind(who) or ""]
    return not (key and ns.db and ns.db[key] == false)
end
function ns.StarcutFrames(who)
    ScOnly()
    local on = (ns.db and ns.db.ufStyle or "STARCUT") ~= "CLASSIC" and ns.StarcutActive(ns.db and ns.db.starcutWhen, scFight)
    if on and who ~= nil then return ns.StarcutFrameSwitch(who) end
    return on
end
function ns.StarcutOn() return not ScOnly() and ns.StarcutFrames() end

-- (14.0) Starcut tied to the theme. Until now every rim was the theme's near-black outline, the same in
-- every theme. Now the rim, the diamond's ring, its inner shadow and its highlight are worked out from the
-- theme's own border, ground, light and accent, and each family treats them its own way:
--   Glass      frosted: a pale rim, lifted well toward the theme's light, soft and a little see-through
--   Fantasy    metal: the border warmed with the accent, nearly solid, with a bright bevel
--   Celestial  starlit: the border and the accent in equal parts, lifted toward starlight
-- A theme with a bold border (bright against its ground) gets a bold rim, a quiet one a quiet rim. The
-- accent is read live, so your own accent color shows in the rim. With color-blind safe colors the rim is
-- at full strength and brighter against the ground (and gray with "no color at all"); a high-contrast
-- theme's rim is its border, solid.
local SC_FAMILY = {      -- lean to the accent, lift to the light, the rim's strength, the highlight's, the shadow's, the highlight's picture
    GLASS     = { accent = 0.15, lift = 0.50, rim = 0.62, shine = 0.38, shade = 0.40, file = "ring_frost" },
    FANTASY   = { accent = 0.30, lift = 0.12, rim = 0.95, shine = 0.70, shade = 0.65, file = "ring_bevel" },
    CELESTIAL = { accent = 0.45, lift = 0.30, rim = 0.85, shine = 0.90, shade = 0.50, file = "ring_stars" },
}
local WHITE = { 1, 1, 1 }
local function ScLum(c) return 0.2126 * c[1] + 0.7152 * c[2] + 0.0722 * c[3] end
local function ScClamp(v) return math.max(0, math.min(1, v)) end
-- How strong a theme's border is, 0.6 to 1: how much brighter than the ground it stands.
function ns.StarcutBorderStrength(bg, border)
    if type(bg) ~= "table" or type(border) ~= "table" then return 1 end
    local d = ScLum(border) - ScLum(bg)
    if ns.IsPalePanel and ns.IsPalePanel(bg) then d = -d end      -- (14.0) a light theme: how much darker
    return math.max(0.6, math.min(1, 0.55 + d))
end
-- The Starcut colors for one palette, into `out` (or a new table): rim, ring, shade and shine as
-- { r, g, b, strength }, the border's strength, and the picture of the family's highlight. `vision` is the
-- kind of color vision chosen (or nil), `contrast` true for a high-contrast theme.
local SC_DESIGN = {
    MINIMAL = { family="GLASS", color={.69,.75,.82} },
    ROYAL = { family="FANTASY", color={.89,.71,.36} },
    CELESTIAL = { family="CELESTIAL", color={.65,.60,.95} },
    OBSIDIAN = { family="FANTASY", color={.76,.33,.40} },
    FROST = { family="GLASS", color={.48,.83,.96} },
    COMPETITIVE = { family="GLASS", color={.72,.79,.77} },
}
-- Renaissance artwork is decorative only: retain the original masks and semantic colors.
local SC_ART_ROLES = { ring=true, ring_shine=true, facet_ring=true, bar_glow=true, star=true, map_cut_ring=true, gem_ring=true, aura_ring=true, bar_edge=true }
local SC_COMPONENT_ROLE = {
    ring="portraits", ring_shine="portraits", star="portraits", facet_ring="buttons",
    bar_glow="bars", bar_edge="bars", map_cut_ring="minimap", gem_ring="minimap", aura_ring="auras",
}
function ns.StarcutArt(role, legacy, previewDesign, component, previewTheme)
    local design = previewDesign
        or (ns.StarcutComponentDesign and ns.StarcutComponentDesign(component or SC_COMPONENT_ROLE[role]))
        or (ns.StarcutDesignNow and ns.StarcutDesignNow() or "LEGACY")
    if type(design) ~= "string" or (ns.IsSecret and ns:IsSecret(design)) then design = "LEGACY" end
    local vision = ns.ColorVision and ns:ColorVision()
    if SC_ART_ROLES[role] and ns.SignatureTexturePath and (previewTheme or not previewDesign) then
        local key = previewTheme or (ns.db and ns.db.theme)
        local asset = ns.SignatureTexturePath(key, role, component or SC_COMPONENT_ROLE[role])
        if asset then return asset end
    end
    if SC_ART_ROLES[role] and SC_DESIGN[design] and not vision
        and not (ns.IsHighContrast and ns:IsHighContrast()) and not (ns.StarcutStrong and ns.StarcutStrong()) then
        return "renaissance\\" .. design:lower() .. "\\" .. role
    end
    return legacy or (role == "aura_ring" and "facet_ring") or role
end
-- Group artwork and accessibility determine whether decoration is restrained. Semantic alerts are independent.
function ns.StarcutQuietGroup(kind)
    if kind ~= "raid" and kind ~= "party" then return false end
    local design = ns.StarcutComponentDesign and ns.StarcutComponentDesign("groups") or ns.StarcutDesignNow()
    return ns.StarcutArt("ring", "ring", design) ~= "ring"
        and (kind == "raid" or design == "MINIMAL" or design == "COMPETITIVE")
end
-- Dense group frames retain their semantic colors and avoid heavy outlines.
function ns.StarcutBarRimWidth(kind)
    local w = ns.StarcutRimWidth()
    if kind ~= "raid" and kind ~= "party" then return w end
    local design = ns.StarcutComponentDesign and ns.StarcutComponentDesign("groups") or ns.StarcutDesignNow()
    if ns.StarcutArt("ring", nil, design) == "ring" then return w end
    if kind == "raid" then return math.min(w, 1) end
    return math.min(w, design == "COMPETITIVE" and 1 or 2)
end
function ns.StarcutPalette(style, bg, border, light, accent, vision, contrast, out, design)
    local d = SC_DESIGN[design]
    local fam = SC_FAMILY[style] or SC_FAMILY.FANTASY
    if d and not vision and not contrast and not (ns.StarcutStrong and ns.StarcutStrong()) then
        fam = SC_FAMILY[d.family]
        accent = d.color
        border = d.color
    end
    bg, border, accent = bg or WHITE, border or WHITE, accent or border or WHITE
    light = type(light) == "table" and light or WHITE
    out = out or {}
    out.rim, out.ring, out.shade, out.shine = out.rim or {}, out.ring or {}, out.shade or {}, out.shine or {}
    local strength = ns.StarcutBorderStrength(bg, border)
    local rim, floor = out.rim, 0.28
    for i = 1, 3 do
        local v = border[i] + (accent[i] - border[i]) * fam.accent
        rim[i] = ScClamp(v + (light[i] - v) * fam.lift)
    end
    if vision then strength, floor = 1, 0.45 end           -- (color-blind safe: the clearest edge)
    local strong = ns.StarcutStrong and ns.StarcutStrong() or false
    if strong then strength, floor = 1, 0.6 end             -- (15.0, idea 145: high-contrast Starcut, far from the ground)
    if contrast then
        rim[1], rim[2], rim[3] = border[1], border[2], border[3]
        strength = 1
    elseif ns.IsPalePanel and ns.IsPalePanel(bg) then        -- (14.0) a light theme: the rim darker than the pale ground
        local short = floor - (ScLum(bg) - ScLum(rim))
        if short > 0 then for i = 1, 3 do rim[i] = ScClamp(rim[i] - short) end end
    else
        local short = floor - (ScLum(rim) - ScLum(bg))       -- never lost against the ground
        if short > 0 then for i = 1, 3 do rim[i] = ScClamp(rim[i] + short) end end
    end
    if vision == "none" then local l = ScLum(rim); rim[1], rim[2], rim[3] = l, l, l end
    rim[4] = (contrast or strong) and 1 or fam.rim * strength
    local ring, shade, shine = out.ring, out.shade, out.shine
    ring[1], ring[2], ring[3], ring[4] = rim[1], rim[2], rim[3], math.min(1, rim[4] + 0.2)     -- (the diamond's ring: a little firmer)
    for i = 1, 3 do
        shade[i] = contrast and 0 or bg[i] * 0.35
        shine[i] = contrast and 1 or ScClamp(light[i] + (accent[i] - light[i]) * 0.25)
    end
    if vision == "none" then local l = ScLum(shine); shine[1], shine[2], shine[3] = l, l, l end
    shade[4], shine[4] = fam.shade, contrast and 1 or fam.shine * strength
    out.strength, out.file, out.style = strength, fam.file, SC_FAMILY[style] and style or "FANTASY"
    return out
end
-- The colors for the theme in use. Worked out again only when something they come from has changed.
local scLive, scSig = {}, {}
function ns.StarcutLive()
    local th = ns.theme
    local vision = ns.ColorVision and ns:ColorVision() or false
    local contrast = ns:IsHighContrast()
    local strong = ns.StarcutStrong and ns.StarcutStrong() or false        -- (15.0, idea 145)
    local a, b, g = th.accent, th.border, th.bg
    local sig = scSig
    local design = ns.StarcutDesignNow and ns.StarcutDesignNow() or "LEGACY"
    if ns.SignatureTheme and ns.SignatureTheme(ns.db and ns.db.theme) and ns.SignatureMode() ~= "MANUAL" then design = "LEGACY" end
    if scLive.rim and sig[15] == design and sig[1] == ns.style and sig[2] == vision and sig[3] == contrast and sig[4] == th.light and sig[14] == strong
        and sig[5] == a[1] and sig[6] == a[2] and sig[7] == a[3] and sig[8] == b[1] and sig[9] == b[2] and sig[10] == b[3]
        and sig[11] == g[1] and sig[12] == g[2] and sig[13] == g[3] then
        return scLive
    end
    sig[1], sig[2], sig[3], sig[4], sig[14] = ns.style, vision, contrast, th.light, strong
    sig[5], sig[6], sig[7], sig[8], sig[9], sig[10], sig[11], sig[12], sig[13] = a[1], a[2], a[3], b[1], b[2], b[3], g[1], g[2], g[3]
    sig[15] = design
    return ns.StarcutPalette(ns.style, g, b, th.light, a, vision or nil, contrast, scLive, design)
end
-- One theme's rim as it comes (its own accent, no color-blind setting): r, g, b, strength. The class-color
-- themes are built at login, so they have none here.
function ns.StarcutRimColor(key)
    local t = ns.themes and ns.themes[key]
    if type(t) ~= "table" or not t.bg or not t.border then return nil end
    local ar, ag, ab = ns:AccentColor(t.accent or "AZURE")
    local border = t.border
    if t.style == "CELESTIAL" then                           -- (as ns:ApplyAccent: Celestial's line leans to the accent)
        border = { border[1] * 0.55 + ar * 0.45, border[2] * 0.55 + ag * 0.45, border[3] * 0.55 + ab * 0.45 }
    end
    local contrast = false
    for _, v in pairs(type(ns.CONTRAST_THEMES) == "table" and ns.CONTRAST_THEMES or {}) do if v == key then contrast = true end end
    local p = ns.StarcutPalette(t.style or "FANTASY", t.bg, border, t.light, { ar, ag, ab }, nil, contrast or HIGH_CONTRAST[key] or false)
    return p.rim[1], p.rim[2], p.rim[3], p.rim[4]
end
-- The ring round a diamond portrait, by what the unit is: its first ring in the theme's color, silver (a
-- rare) or gold (a boss), and a second ring outside it for an elite. Rings are a shape, so they read
-- without color; with color-blind safe colors silver is plain white as well.
local SC_RINGS = {
    elite     = { ring = "theme",  second = "theme" },
    rare      = { ring = "silver" },
    rareelite = { ring = "silver", second = "gold" },
    worldboss = { ring = "gold",   second = "gold" },
}
local SC_PLAIN = { ring = "theme" }
function ns.StarcutRingLook(classification)
    local l = type(classification) == "string" and SC_RINGS[classification] or SC_PLAIN
    return l.ring, l.second
end
function ns.StarcutTone(tone)
    local vision = ns.ColorVision and ns:ColorVision()
    if tone == "silver" then
        if vision then return 1, 1, 1 end
        return 0.82, 0.86, 0.92
    elseif tone == "gold" then
        if vision == "none" then return 0.80, 0.80, 0.80 end
        return 1.00, 0.80, 0.32
    end
    local c = ns.StarcutLive().ring
    return c[1], c[2], c[3]
end

-- (14.0, ideas 105 and 106) Starcut's gem: the small ornament on a diamond's points and at the end of its line.
-- Until now it was one four-point star in every theme. Now each theme wears a shape of its own: a seasonal
-- theme its holiday's (a heart, a fairground star, a pumpkin, a snowflake, a stein, a lantern, a flame), a
-- Glass theme an oval or a teardrop (a cut diamond for the ones named after a stone), a Celestial theme a star
-- (an oval for a moon, a teardrop for a comet or a tide, a diamond for a crystal sky), and a Fantasy theme by
-- what it is made of: a rune corner a star, a crystal corner a diamond, metal and stone a hexagon cut, leaf and
-- bark a teardrop, wood an oval. ns.GemArt(key) gives the picture and the shape's name.
local GEM = {
    heart = { "S_LOVE" }, faire = { "S_DARKMOON" }, pumpkin = { "S_HALLOW" }, snow = { "S_WINTERVEIL", "Y_WINTER" },
    stein = { "S_BREWFEST" }, lantern = { "C_LUNAR" }, flame = { "C_MIDSUMMER" },
    tear    = { "AURORA", "OCEAN", "GLACIER", "LAGOON", "STORM", "CORALREEF", "MINTLEAF", "BLOSSOM", "LIME", "MOONWELL", "WINTERSPRING", "RIVERGLADES",
                "C_COMET", "C_TIDES", "C_AURORA", "C_SPIRIT", "C_GROVE", "C_FELSKY", "C_FELWOOD",
                "Y_SPRING", "Y_AUTUMN" },     -- (15.0, idea 120: a leaf for spring and autumn, a snowflake for winter)
    diamond = { "EMERALD", "SAPPHIRE", "RUBY", "TOPAZ", "OBSIDIAN", "CONTRAST",
                "C_WINTER", "C_EMERALD", "C_CRYSTAL", "C_CONTRAST", "C_NAXX" },
    oval    = { "C_MOON", "C_BLOODMOON", "C_PEARLMOON", "C_OPALINE", "C_ECLIPSE", "C_HYJAL", "C_ASHENVALE" },
    star    = { "NEBULA", "VOID", "MIDNIGHT", "INDIGO" },
    hex     = { "GRAPHITE", "STEELBLUE", "COPPER", "C_ASTROLABE", "C_REDPLANET" },
}
local GEM_FAMILY = { GLASS = "oval", FANTASY = "diamond", CELESTIAL = "star" }
local GEM_CORNER = { rune = "star", crystal = "diamond" }                       -- (a Fantasy theme: first by these corners,
local GEM_MATERIAL = { metal = "hex", stone = "hex", bark = "tear", wood = "oval" }   -- then by its material,
local GEM_CORNER_LAST = { leaf = "tear", rivet = "hex" }                        -- then by the corners left)
local gemOf = {}
for shape, keys in pairs(GEM) do for _, k in ipairs(keys) do gemOf[k] = shape end end
ns.GEM_SHAPES = { "diamond", "oval", "star", "hex", "tear", "heart", "faire", "pumpkin", "snow", "stein", "lantern", "flame" }
local function ThemeStyle(key)           -- the family of a theme by its key (the one in use, for a key not known)
    local t = key and ns.themes and ns.themes[key]
    if type(t) == "table" then return t.style or "FANTASY" end
    return ns.style or "FANTASY"
end
function ns.GemArt(key)
    key = key or (ns.db and ns.CelestialFor and ns.CelestialFor(ns.db.theme))
    local shape = key and gemOf[key]
    if not shape then
        local style = ThemeStyle(key)
        if style == "FANTASY" then
            local _, corner = ns.CornerArt(key)
            local _, material = ns.MaterialArt(key)
            shape = GEM_CORNER[corner or ""] or GEM_MATERIAL[material or ""] or GEM_CORNER_LAST[corner or ""]
        end
        shape = shape or GEM_FAMILY[style] or "diamond"
    end
    return SC .. "gem_" .. shape .. ".tga", shape
end
-- (14.0, Starcut idea 298) The gem atlas: every gem in one picture (gems.tga, 4 x 4 cells of 64, drawn by
-- tools/starcut_lights.py from the same shapes), with the shards and the drop streak of the gem moments in its last
-- row. One file for every gem of every theme, so a theme switch loads no new picture. ns.GemArt still gives the
-- single file (gem_<shape>.tga, kept), for anything that asks for one.
ns.GEM_ATLAS = SC .. "gems.tga"
ns.GEM_CELL = { diamond = 0, oval = 1, star = 2, hex = 3, tear = 4, heart = 5, faire = 6, pumpkin = 7, snow = 8, stein = 9,
                lantern = 10, flame = 11, shard1 = 12, shard2 = 13, shard3 = 14, drop = 15 }
local GEM_INSET = 0.5 / 256                                 -- (half a texel in, so a cell never shows its neighbour's edge)
function ns.GemAtlas(shape)
    local cell = ns.GEM_CELL[shape or ""] or 0
    local u, v = (cell % 4) * 0.25, math.floor(cell / 4) * 0.25
    return ns.GEM_ATLAS, u + GEM_INSET, u + 0.25 - GEM_INSET, v + GEM_INSET, v + 0.25 - GEM_INSET
end
-- (a texture to the theme's gem, or to `shape`, from the atlas)
function ns.GemOnto(tex, shape)
    if type(tex) ~= "table" or not tex.SetTexture then return end
    if not shape then local _; _, shape = ns.GemArt() end
    local file, l, r, t, b = ns.GemAtlas(shape)
    tex:SetTexture(file)
    if tex.SetTexCoord then tex:SetTexCoord(l, r, t, b) end
    tex.scGemShape = shape
end
local gemTex = setmetatable({}, { __mode = "k" })           -- every gem made, so a theme switch can swap its picture
-- Only the portrait ornaments opt into Renaissance gem art. Atlas-based quest/loot and
-- semantic status gems keep their original shapes and texture coordinates.
local function PortraitGem(tex, shape)
    local art = ns.StarcutArt("star")
    if art == "star" then
        ns.GemOnto(tex, shape)
    else
        tex:SetTexture(SC .. art)
        if tex.SetTexCoord then tex:SetTexCoord(0, 1, 0, 1) end
        tex.scGemShape = nil
    end
end
function ns.SetGem(tex, portrait)
    if type(tex) ~= "table" or not tex.SetTexture then return end
    gemTex[tex] = portrait and "portrait" or true
    if portrait then PortraitGem(tex) else ns.GemOnto(tex) end
end
function ns.RefreshStarcutPortraitGems()
    if not next(gemTex) then return end
    local _, shape = ns.GemArt()
    for t, role in pairs(gemTex) do
        if role == "portrait" then PortraitGem(t, shape) end
    end
end
ns:OnTheme(function()
    if not next(gemTex) then return end
    local _, shape = ns.GemArt()
    for t, role in pairs(gemTex) do
        if role == "portrait" then PortraitGem(t, shape) else ns.GemOnto(t, shape) end
    end
end)

-- (14.0, ideas 116 and 118) What a diamond wears round it, by its theme. A Fantasy theme with a rune corner,
-- or made of stone or metal, has a collar round its diamond with small marks engraved in it; a Celestial theme
-- has its own constellation (ns.ThemeConstellation: one of eight) curling round the diamond's outer side.
-- ns.STARCUT_ART: how many times the diamond's width each picture is across (as tools/starcut_art.py draws
-- them), and the smallest diamond that wears them.
ns.STARCUT_ART = { collar = 1.30, const = 1.70, min = 40 }
local scOrn                                                 -- (14.0: "Starcut collar on every theme" as the frames were last dressed)
function ns.StarcutRunes(key)
    key = key or (ns.db and ns.CelestialFor and ns.CelestialFor(ns.db.theme))
    if scOrn == nil and ns.db then scOrn = ns.db.starcutOrnaments and true or false end
    if ns.db and ns.db.starcutOrnaments then return true end      -- (14.0, idea 115) every theme wears the collar
    if ThemeStyle(key) ~= "FANTASY" then return false end
    local _, corner = ns.CornerArt(key)
    local _, material = ns.MaterialArt(key)
    return corner == "rune" or material == "stone" or material == "metal"
end
function ns.StarcutConstellation(key)
    key = key or (ns.db and ns.CelestialFor and ns.CelestialFor(ns.db.theme))
    if ThemeStyle(key) ~= "CELESTIAL" then return nil end
    return ns.ThemeConstellation(key)
end
-- (14.0, idea 115) the switch was flipped: the frames dress again, once (after the fight, if in one)
function ns:ApplyStarcutOrnaments()
    local now = ns.db and ns.db.starcutOrnaments and true or false
    if scOrn == nil or scOrn == now then scOrn = now; return false end
    if InCombatLockdown and InCombatLockdown() then
        local wait = CreateFrame("Frame")
        wait:RegisterEvent("PLAYER_REGEN_ENABLED")
        wait:SetScript("OnEvent", function(self) self:UnregisterAllEvents(); self:SetScript("OnEvent", nil); ns:ApplyStarcutOrnaments() end)
        return false
    end
    scOrn = now
    if ns.RefreshUnitFrames then pcall(ns.RefreshUnitFrames, ns) end
    return true
end
-- (the part of const_ring.tga for one constellation; `mirror` for a diamond on the right of its bars)
function ns.StarcutConstellationCoords(cell, mirror)
    local u, v = (cell % 4) * 0.25, math.floor(cell / 4) * 0.5
    if mirror then return u + 0.25, u, v, v + 0.5 end
    return u, u + 0.25, v, v + 0.5
end

-- (14.0, ideas 117, 121, 123, 126 and 135) Starcut's short animations, each the game's own (nothing is drawn
-- again by the add-on while one plays):
--   a new target   a light crosses the target's diamond, at most once every few seconds: on Glass a soft slanted
--                  band (a glare on glass), on Fantasy a narrow gleam along the metal rim, on Celestial the gems
--                  on its points twinkle one after another
--   a new level    the gems on your diamond's points sparkle
--   into a fight   your diamond's ring sends out one echo, growing and fading
--   a ready check  your diamond flashes once in the accent (not with "Safe flashing")
-- None of it with "Reduce motion", with "Starcut animations" off (ns.db.starcutMotion), or in Classic frames.
-- The numbers are seconds, shares of the diamond's width, degrees and strengths; tools/starcut_preview_frames.py
-- draws each animation from the same numbers.
ns.STARCUT_ANIM = {
    sweep   = { time = 0.60, reach = 0.45, fadeIn = 0.12, fadeOut = 0.20, alpha = 0.60 },
    gleam   = { time = 0.70, reach = 0.45, fadeIn = 0.10, fadeOut = 0.20, alpha = 1.00 },
    twinkle = { rise = 0.14, fall = 0.42, step = 0.10, size = 0.20, turn = 30 },   -- (15.6: smaller sparkles)
    levelup = { rise = 0.18, fall = 0.62, step = 0.15, size = 0.28, turn = 45 },
    combat  = { time = 0.55, scale = 1.38, alpha = 0.85 },
    ready   = { rise = 0.15, fall = 0.50, alpha = 0.50 },
    -- (14.0) the ring spinning in, a big hit, resting, out of a fight, low health, death and coming back
    spin      = { time = 0.45, scale = 0.62, turn = 90, alpha = 0.90 },
    hit       = { rise = 0.06, fall = 0.34, alpha = 0.90 },
    rest      = { time = 2.60, low = 0.10, high = 0.45 },
    leave     = { time = 0.70, scale = 1.30, alpha = 0.55 },
    heartbeat = { beat = 0.12, gap = 0.16, rest = 0.62, alpha = 0.75 },
    dead      = { time = 0.60, alpha = 0.62 },
    rez       = { rise = 0.35, fall = 1.10, scale = 1.25, alpha = 0.85 },
}
ns.STARCUT_SWEEP_GAP = 3                                    -- seconds between two lights on a new target
-- (14.0, idea 139) with "No Starcut animations in fights" (ns.db.starcutCalmFights) none plays while you fight
local function ScFighting()
    local ok, v = pcall(InCombatLockdown)
    return ok and v == true
end
function ns.StarcutMotion()
    return ns.StarcutFrames() and ns:Motion() and not (ns.db and ns.db.starcutMotion == false)
        and not (ns.db and ns.db.starcutCalmFights and ScFighting())
        and not (ns.StarcutAnimated and not ns.StarcutAnimated())     -- (the Starcut settings: high detail, motion allowed)
end
-- (14.0, idea 137) how fast they play: ns.db.starcutMotionSpeed, 50 to 200 percent; ns.StarcutTime(t) is a
-- length of time from ns.STARCUT_ANIM at that speed
function ns.StarcutSpeed()
    local v = tonumber(ns.db and ns.db.starcutMotionSpeed) or 100
    local scale = ns.StarcutDesignMotionScale and ns.StarcutDesignMotionScale() or 1
    return math.max(50, math.min(200, v * scale)) / 100
end
function ns.StarcutTime(t) return (tonumber(t) or 0) / ns.StarcutSpeed() end
-- (14.0, idea 140) the budget: at most ns.STARCUT_BUDGET.starts animations begin in any ns.STARCUT_BUDGET.span
-- seconds (a whole party appearing at once, a burst of hits), and at most .loops keep going (each one is the
-- game's own animation on one texture, nothing redrawn by the add-on, so they cost nothing between frames)
ns.STARCUT_BUDGET = { starts = 12, span = 1, loops = 2 }
local budget = {}
function ns.StarcutBudget(now, peek)
    if type(now) ~= "number" then return false end
    local span, n = ns.STARCUT_BUDGET.span, 0
    for i = #budget, 1, -1 do
        if now - budget[i] >= span or now < budget[i] then table.remove(budget, i) else n = n + 1 end
    end
    if n >= ns.STARCUT_BUDGET.starts then return false end
    if not peek then budget[#budget + 1] = now end
    return true
end
function ns.StarcutBudgetReset() for i = #budget, 1, -1 do budget[i] = nil end end
-- May the light for a new target play now? True at most once in ns.STARCUT_SWEEP_GAP seconds (and it notes
-- the time, unless `peek`).
local sweepAt
function ns.StarcutSweepDue(now, peek)
    if type(now) ~= "number" then return false end
    if sweepAt and now >= sweepAt and now - sweepAt < ns.STARCUT_SWEEP_GAP then return false end
    if not peek then sweepAt = now end
    return true
end
function ns.StarcutSweepReset() sweepAt = nil end
local SC_SWEEP = { GLASS = "sweep", FANTASY = "gleam", CELESTIAL = "twinkle" }
function ns.StarcutSweepKind(style) return SC_SWEEP[style or ns.style] or "gleam" end
-- Which animation to play for what happened ("target", "levelup", "combat", "ready") at time `now`, or nil
-- for none.
-- (14.0, ideas 122, 124, 125, 127, 130, 133 and 134) more of them, on the diamonds:
--   "appear"  a frame comes into sight (a target, a focus, a party member, a boss): its ring spins in
--   "hit"     a big hit on you (ns.StarcutVitals): the ring flashes in the warning color (not with "Safe flashing")
--   "rest"    resting in an inn or a city: your diamond's halo breathes, slowly, over and over
--   "leave"   out of a fight: the ring's echo comes back in and fades
--   "low"     low health: the ring beats like a heart, over and over, until you are out of danger
--   "dead"    a diamond greys as its unit dies (the grey itself stays with motion off; only its fade is motion)
--   "rez"     brought back to life: a warm glow rises from the diamond and fades
local SC_KIND = { levelup = "levelup", combat = "combat", appear = "spin", rest = "rest", leave = "leave", low = "heartbeat", dead = "dead", rez = "rez" }
local SC_LOOP = { rest = true, heartbeat = true }
ns.STARCUT_LOOPS = SC_LOOP
function ns.StarcutAnimFor(what, now)
    if not ns.StarcutMotion() then return nil end
    if not ns.StarcutBudget(now, true) then return nil end
    local kind
    if what == "target" then
        if not ns.StarcutSweepDue(now) then return nil end
        kind = ns.StarcutSweepKind()
    elseif what == "ready" or what == "hit" then
        kind = ns:Flashy() and what or nil
    else
        kind = SC_KIND[what]
    end
    if kind then ns.StarcutBudget(now) end
    return kind
end
-- (14.0, ideas 124, 130, 133 and 134) What a change in a unit's health means for its diamond. `last` is what
-- this said the time before (nil for a new unit); `cur` and `max` its health (nil, or hidden from add-ons, when
-- not known); `dead` whether it is dead. Gives the new state and what happened: "hit" (a fall of at least
-- STARCUT_VITALS.hit of its health at once), "low" and "safe" (into and out of danger: below .low, back above
-- .safe), "dead" and "rez".
ns.STARCUT_VITALS = { hit = 0.15, low = 0.25, safe = 0.32 }
function ns.StarcutVitals(last, cur, max, dead)
    local V = ns.STARCUT_VITALS
    local pct
    if type(cur) == "number" and type(max) == "number" and not ns:IsSecret(cur) and not ns:IsSecret(max) and max > 0 then
        pct = math.max(0, math.min(1, cur / max))
    end
    dead = dead and true or false
    local now = { pct = pct, dead = dead, low = last and last.low or false }
    local what
    if last then
        if last.dead and not dead then what = "rez"
        elseif dead and not last.dead then what = "dead"
        elseif not dead and pct and last.pct and last.pct - pct >= V.hit then what = "hit" end
    end
    if dead then now.low = false
    elseif pct then
        if not now.low and pct <= V.low then now.low = true
        elseif now.low and pct >= V.safe then now.low = false end
    end
    local turned = (now.low ~= (last and last.low or false)) and (now.low and "low" or "safe") or nil
    return now, what, turned
end

-- A mask the size of `region` plus `out` pixels all round.
local function ScMask(host, file, region, out)
    local ok, m = pcall(host.CreateMaskTexture, host)
    if not ok or not m then return nil end
    m:SetTexture(SC .. file, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    m:SetPoint("TOPLEFT", region, "TOPLEFT", -out, out)
    m:SetPoint("BOTTOMRIGHT", region, "BOTTOMRIGHT", out, -out)
    return m
end
local function ScMasked(tex, mask, on)
    if not (tex and mask and tex.AddMaskTexture) then return end
    if on and not tex.scMasked then
        if pcall(tex.AddMaskTexture, tex, mask) then tex.scMasked = true end
    elseif not on and tex.scMasked then
        if pcall(tex.RemoveMaskTexture, tex, mask) then tex.scMasked = nil end
    end
end

-- One bar cut to points: its fill, trough and sheen share one mask; under them a line in the rim's
-- color one pixel larger, a dark line one pixel larger again (so the edge holds on bright ground), and a
-- glow in the bar's own color around it all.
local ScGlowFit
local function ScRimFit(bar, sc, w)                       -- (14.0) the line's width is a setting: the line and the dark line under it step out
    for _, p in ipairs({ { sc.edge, w }, { sc.edgeMask, w }, { sc.dark, w + 1 }, { sc.darkMask, w + 1 } }) do
        local t, out = p[1], p[2]
        if t then t:ClearAllPoints(); t:SetPoint("TOPLEFT", bar, "TOPLEFT", -out, out); t:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", out, -out) end
    end
    sc.rimW = w
end
local function ScBar(bar, on, glow)
    if not bar or not bar.CreateTexture then return end
    if bar.scNoGlow then glow = false end
    if on and not bar.sc then
        local sc = {}
        local file = bar.scMaskFile or "bar_mask"             -- (a bar may take another shape: the resource's dots are diamonds)
        sc.mask = ScMask(bar, file, bar, 0)
        sc.dark = bar:CreateTexture(nil, "BACKGROUND", nil, -7)
        sc.dark:SetTexture(ns.FLAT)
        sc.dark:SetPoint("TOPLEFT", -2, 2); sc.dark:SetPoint("BOTTOMRIGHT", 2, -2)
        sc.dark:SetVertexColor(0, 0, 0, 0.9)
        sc.darkMask = ScMask(bar, file, bar, 2)
        sc.edge = bar:CreateTexture(nil, "BACKGROUND", nil, -6)
        sc.edge:SetTexture(ns.FLAT)
        sc.edgeArt = ""
        sc.edge:SetPoint("TOPLEFT", -1, 1); sc.edge:SetPoint("BOTTOMRIGHT", 1, -1)
        ns:Paint(sc.edge, "SetVertexColor", "@scRim", 0.8)       -- (14.0: the theme's Starcut rim, a little lighter on a bar)
        sc.edgeMask = ScMask(bar, file, bar, 1)
        ScMasked(sc.dark, sc.darkMask, true)
        ScMasked(sc.edge, sc.edgeMask, true)
        sc.rimW = 1
        bar.sc = sc
    end
    local sc = bar.sc
    if not sc then return end
    local groupKind = rawget(bar, "scKind")
    local quietGroup = ns.StarcutQuietGroup(groupKind)
    -- Allocate a decorative glow only if it can be displayed. Nameplates retain their shared
    -- texture for independent target/threat highlighting, even with ordinary decoration off.
    local quietMeter = rawget(bar, "scCompactMeter") and ns.SignatureQuiet and ns.SignatureQuiet("bars")
    local wantGlow = on and glow ~= false and not quietGroup and not quietMeter and ns.StarcutQuality() >= 2
    if on and not sc.glow and not bar.scNoGlow and (wantGlow or groupKind == "plates") then
        sc.glow = bar:CreateTexture(nil, "BACKGROUND", nil, -8)
        sc.glow:SetTexture(SC .. "bar_glow")
        if sc.glow.SetBlendMode then sc.glow:SetBlendMode("ADD") end
        -- The glow follows the bar's size; no decorative-glow hook on compact raid bars.
        if bar.HookScript and not sc.glowHook then
            sc.glowHook = true
            bar:HookScript("OnSizeChanged", function(self, w, h)
                if self.sc and self.sc.glow and self.sc.glow:IsShown() then ScGlowFit(self, w, h) end
                if not self.scRimSizeHook and self.scRimOwner and ns.RefreshFrameRim then ns.RefreshFrameRim(self.scRimOwner, self) end
            end)
        end
    end
    if on then
        local kind = rawget(bar, "scKind")
        local component = (kind == "party" or kind == "raid") and "groups" or "bars"
        if sc.glow then
            local file = ns.StarcutArt("bar_glow", nil, nil, component)
            if sc.artFile ~= file then sc.glow:SetTexture(SC .. file); sc.artFile = file end
        end
        -- Keep native fill, mask, cooldown/forecast overlays and compact raid borders unchanged.
        local regular = not bar.scMaskFile or bar.scMaskFile == "bar_mask"
        local edgeFile = regular and not quietMeter and kind ~= "raid" and kind ~= "plates" and ns.StarcutArt("bar_edge", "", nil, component) or ""
        if kind == "party" and bar.scRimShown and bar.scRimShown ~= "plain"
            and ns.StarcutArt("ring", "ring", nil, "groups") ~= "ring" then edgeFile = "" end
        if sc.edgeArt ~= edgeFile then sc.edge:SetTexture(edgeFile == "" and ns.FLAT or (SC .. edgeFile)); sc.edgeArt = edgeFile end
    end
    ScMasked(bar:GetStatusBarTexture(), sc.mask, on)
    ScMasked(bar.bg, sc.mask, on)
    ScMasked(bar.sheen, sc.mask, on)
    if bar.scAlso then for _, t in ipairs(bar.scAlso) do ScMasked(t, sc.mask, on) end end   -- (a bar's own extra textures)
    if sc.dark:IsShown() ~= on then sc.dark:SetShown(on) end
    if sc.edge:IsShown() ~= on then sc.edge:SetShown(on) end
    if on then
        local width = ns.StarcutBarRimWidth(rawget(bar, "scKind"))
        if quietMeter then width = math.min(1, width) end
        if sc.rimW ~= width then ScRimFit(bar, sc, width) end
    end
    if on then
        local alpha = (ns.StarcutStrong and ns.StarcutStrong()) and 1 or 0.9
        -- Nameplate threat may paint this same texture; retain its existing repaint behavior.
        if rawget(bar, "scKind") == "plates" or sc.darkAlpha ~= alpha then
            sc.dark:SetVertexColor(0, 0, 0, alpha); sc.darkAlpha = alpha
        end
    end
    local lit = wantGlow and sc.glow ~= nil
    if sc.glow and sc.glow:IsShown() ~= lit then sc.glow:SetShown(lit) end
    if lit then
        local w, h = bar:GetWidth(), bar:GetHeight()
        if type(w) == "number" and type(h) == "number" then ScGlowFit(bar, w, h) end
    end
    if bar.scRimOwner and ns.RefreshFrameRim then ns.RefreshFrameRim(bar.scRimOwner, bar) end
end
-- The glow's picture holds the bar shape in its middle 208 x 32 of 256 x 64: stretch it to fit.
function ScGlowFit(bar, w, h)
    local g = bar and bar.sc and bar.sc.glow
    if not g or ns:IsSecret(w) or ns:IsSecret(h) or type(w) ~= "number" or type(h) ~= "number"
        or w ~= w or h ~= h or w <= 0 or h <= 0 or w == math.huge or h == math.huge then return end
    local sc = bar.sc
    if sc.glowW == w and sc.glowH == h then return end
    local x, y = w * 24 / 208, h * 16 / 32
    g:ClearAllPoints()
    g:SetPoint("TOPLEFT", bar, "TOPLEFT", -x, y)
    g:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", x, -y)
    sc.glowW, sc.glowH = w, h
end
-- the glow takes the bar's color (called whenever that color is set)
local function ScTint(bar, alpha)
    local g = bar and bar.sc and bar.sc.glow
    if not g or not g:IsShown() then return end
    local ok, r, gg, b = pcall(bar.GetStatusBarColor, bar)      -- (a hidden color is handed on as it is: no maths on it)
    if ns.db and ns.db.starcutGlowAccent and ns.theme and ns.theme.accent then      -- (14.0, idea 42: the glow in your accent)
        local a = ns.theme.accent
        ok, r, gg, b = true, a[1], a[2], a[3]
    end
    if ok and type(r) == "number" then g:SetVertexColor(r, gg, b, math.min(1, (alpha or 0.5) * ns.StarcutGlowShare())) end
end
ns.StarcutTint = ScTint
ns.StarcutMask, ns.StarcutMasked, ns.StarcutBar, ns.StarcutGlowFit = ScMask, ScMasked, ScBar, ScGlowFit
-- (14.0) A cast that cannot be interrupted is told by the rim: a heavier rim in steel round the bar, cut to its
-- shape while the bar is. `locked` may be a hidden value: the game itself turns it into the rim's transparency.
-- Returns the rim, and what it was given ("hidden" for a value that cannot be read).
function ns:StarcutBarLock(bar, locked)
    if type(bar) ~= "table" or not bar.CreateTexture then return nil end
    local t = rawget(bar, "scLock")
    if not t then
        t = bar:CreateTexture(nil, "BACKGROUND", nil, -6)
        t:SetTexture(ns.FLAT)
        t:SetPoint("TOPLEFT", -2, 2); t:SetPoint("BOTTOMRIGHT", 2, -2)
        t:SetVertexColor(0.74, 0.76, 0.80, 1)
        bar.scLock = t
    end
    local sc = rawget(bar, "sc")
    if type(sc) == "table" and sc.darkMask then ScMasked(t, sc.darkMask, ns.Yes(sc.dark:IsShown())) end
    local told
    if ns:IsSecret(locked) then
        told = "hidden"
        if not (t.SetAlphaFromBoolean and pcall(t.SetAlphaFromBoolean, t, locked, 1, 0)) then t:SetAlpha(0) end
    else
        told = locked and true or false
        t:SetAlpha(told and 1 or 0)
    end
    bar.scLocked = told
    return t, told
end

-- Other bars follow the frame style too: each registers what to do when it changes.
local styleHooks = {}
function ns:OnFrameStyle(fn) styleHooks[#styleHooks + 1] = fn end
-- Reuse compact Signature assets on already-owned decorative texture handles.
do
local signatureBoundArt = setmetatable({}, { __mode = "k" })
local function RefreshBoundArt(t, e, cache)
    local art
    if cache then
        -- Resolve each role/component pair once, independent of the number of pooled frames.
        local key = e.role .. ":" .. (e.part or "")
        art = cache[key]
        if art == nil then
            art = ns.SignatureTexturePath(ns.db and ns.db.theme, e.role, e.part) or false
            cache[key] = art
        end
    else
        art = ns.SignatureTexturePath(ns.db and ns.db.theme, e.role, e.part)
    end
    local file = art and (ns.MEDIA .. "starcut\\" .. art) or e.fallback
    if e.file ~= file then t:SetTexture(file); e.file = file end
end
function ns:SignatureBindArt(t, role, part, fallback)
    if not t or not t.SetTexture then return end
    local e = {role=role, part=part, fallback=fallback, file=fallback}
    signatureBoundArt[t] = e
    RefreshBoundArt(t, e)
end
local function RefreshAllBoundArt()
    local cache = {}
    for t, e in pairs(signatureBoundArt) do RefreshBoundArt(t, e, cache) end
end
ns:OnTheme(RefreshAllBoundArt)
ns:OnFrameStyle(RefreshAllBoundArt)

-- A single quiet line in the existing meter header space. Allocate only when used.
local signatureMeterHeaders = setmetatable({}, { __mode = "k" })
local function RefreshMeterHeader(h, e)
    local art = ns.StarcutOn() and ns.StarcutPart("starcutBars") and ns.SignatureTexturePath(ns.db and ns.db.theme, "divider", "bars")
    if art and not e.tex then
        local t = h:CreateTexture(nil, "ARTWORK", nil, -1)
        t:SetHeight(3)
        t:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT", 2, -1)
        t:SetPoint("BOTTOMRIGHT", h, "BOTTOMRIGHT", -2, -1)
        ns:Paint(t, "SetVertexColor", "@second", .8)
        e.tex = t
    end
    local t = e.tex
    if not t then return end
    if art and e.art ~= art then t:SetTexture(ns.MEDIA .. "starcut\\" .. art); e.art = art end
    local shown = art ~= nil and art ~= false
    if t:IsShown() ~= shown then t:SetShown(shown) end
end
function ns.RefreshSignatureMeterHeaders()
    for h,e in pairs(signatureMeterHeaders) do RefreshMeterHeader(h,e) end
end
function ns:SignatureMeterHeader(h)
    if signatureMeterHeaders[h] then return end
    local e={}; signatureMeterHeaders[h]=e; RefreshMeterHeader(h,e)
end
ns:OnTheme(ns.RefreshSignatureMeterHeaders)
ns:OnFrameStyle(ns.RefreshSignatureMeterHeaders)
end
function ns:ApplyFrameStyle()
    if InCombatLockdown() then ns.designPending = true; ns.styleHooksPending = true; return end
    if ns.RefreshUnitFrames then ns:RefreshUnitFrames() end
    if ns.RefreshStarcutPortraitGems then ns.RefreshStarcutPortraitGems() end
    if ns.ApplyAuraDesign then ns:ApplyAuraDesign() end
    for _, fn in ipairs(styleHooks) do pcall(fn, ns.StarcutOn()) end
    ns.styleHooksPending = nil
end
function ns:RunFrameStyleHooks()                 -- (after a fight, when the change was asked for during it)
    if not ns.styleHooksPending then return end
    ns.styleHooksPending = nil
    for _, fn in ipairs(styleHooks) do pcall(fn, ns.StarcutOn()) end
end
-- (14.0) "Starcut on frames only" was switched: everything follows, once (after the fight, if in one).
function ns:ApplyStarcutScope()
    local now = ns.db and ns.db.starcutFramesOnly and true or false
    if scScope == nil or scScope == now then scScope = now; return false end
    scScope = now
    ns:ApplyFrameStyle()
    return true
end

-- A bar made with ns:NewStatusBar that should follow the frame style from now on: cut to points (and
-- its box border put away) under Starcut, back in its box under Classic. Its glow takes its color
-- whenever the color is set. `glow` false: no glow (bars that come by the dozen, like nameplates).
-- bar.scAlso: more of its own textures to cut to the shape; bar.scOnStyle(bar, on): the rest of what
-- that bar changes (its icon, where its text sits).
local scBars = setmetatable({}, { __mode = "k" })
local function ScApplyOne(bar, glow)
    local own = rawget(bar, "scFrame") == true
    local on = (own and ns.StarcutFrames(bar)) or (not own and ns.StarcutOn() and ns.StarcutPart("starcutBars"))   -- (a frame's own bar keeps the cut with "frames only"; 14.0: and follows its frame's switch)
    local force = rawget(bar, "scForce")                             -- (15.0, idea 135) a bar that keeps the cut whatever the frame style
    if force ~= nil then on = force and true or false end
    ScBar(bar, on, glow)
    local b = bar.suiBorder
    if b then b:SetShown(not on); if b.outer then b.outer:SetShown(not on) end end
    if bar.scOnStyle then pcall(bar.scOnStyle, bar, on) end
    if bar.scRimOwner and ns.RefreshFrameRim then ns.RefreshFrameRim(bar.scRimOwner, bar) end
    if on then ScTint(bar, 0.5) end
end
function ns:StarcutStyleBar(bar, glow)
    if not bar then return end
    scBars[bar] = glow ~= false and not bar.scNoGlow
    if scBars[bar] and not bar.scTintHooked and hooksecurefunc then      -- (only a glowing bar needs its color followed)
        bar.scTintHooked = true
        hooksecurefunc(bar, "SetStatusBarColor", function(self) if self.sc then ScTint(self, 0.5) end end)
    end
    ScApplyOne(bar, scBars[bar])
end
ns:OnFrameStyle(function() for bar, glow in pairs(scBars) do ScApplyOne(bar, glow) end end)
function ns.StarcutRetint() for bar, glow in pairs(scBars) do if glow and bar.sc then ScTint(bar, 0.5) end end end   -- (14.0: the glows' share changed)
-- (the text inside a bar steps in from the points: `on` and the usual inset)
function ns.StarcutInset(on, inset) return on and math.max(inset or 6, 14) or (inset or 6) end

-- (11.14) A square button cut like a gem: its corners cut away, a fine rim in the theme's rim color,
-- and its cooldown sweep cut to the same shape. Action buttons and bag slots. Under Classic it is the
-- square in its box again. `parts`: { icon = texture, also = { more textures }, cooldown = frame,
-- ownRim = true when the button colors the rim itself }.
local scButtons = setmetatable({}, { __mode = "k" })
local function FacetApply(btn, on)
    local p = scButtons[btn]
    if not p then return end
    on = on and ns.StarcutPart("starcutButtons")              -- (14.0: buttons and bag slots have their own switch)
    if p.bar and ns.ButtonFacetForce then                      -- (15.0, idea 134) the action bar skin: a gem, or a square of one family
        local force = ns.ButtonFacetForce()
        if force ~= nil then on = force end
    end
    if p.bag and ns.BagFacetForce then                         -- (15.5, idea 150) the bag slot skin, the same way
        local force = ns.BagFacetForce()
        if force ~= nil then on = force end
    end
    if p.game and not (ns.StarcutGameSlotOn and ns.StarcutGameSlotOn()) then on = false end   -- (15.5, idea 145) spells and talents: their own switch
    if on and not btn.scFacet then
        local at = p.anchor or btn                             -- (15.5: a game button cut round its icon)
        btn.scFacet = ScMask(btn, "facet", at, 0)
        local rim = btn:CreateTexture(nil, "OVERLAY", nil, 5)
        rim:SetTexture(SC .. "facet_ring")
        rim:SetPoint("TOPLEFT", at, "TOPLEFT", -1, 1); rim:SetPoint("BOTTOMRIGHT", at, "BOTTOMRIGHT", 1, -1)
        if not p.ownRim then ns:Paint(rim, "SetVertexColor", "@scRim", 1) end   -- (bag slots color it by the item's quality)
        btn.scFacetRim = rim
    end
    local mask = btn.scFacet
    if not mask then return end
    ScMasked(p.icon, mask, on)
    for _, t in ipairs(p.also or {}) do ScMasked(t, mask, on) end
    for _, k in ipairs({ "GetHighlightTexture", "GetPushedTexture", "GetCheckedTexture" }) do
        local ok, t = pcall(function() return btn[k] and btn[k](btn) end)
        if ok and type(t) == "table" then ScMasked(t, mask, on) end
    end
    if on then
        local kind = p.bar and "action" or ((p.bag or p.game or p.slot) and "slot")
        local file = ns.SignatureFacetArt and ns.SignatureFacetArt(kind) or ns.StarcutArt("facet_ring")
        if btn.scFacetArt ~= file then btn.scFacetRim:SetTexture(SC .. file); btn.scFacetArt = file end
    end
    btn.scFacetRim:SetShown(on)
    local b = btn.suiBorder
    if b then b:SetShown(not on); if b.outer then b.outer:SetShown(not on) end end
    if rawget(btn, "suiStarEdge") then btn.suiStarEdge:SetShown(not on) end
    local cd = p.cooldown
    if cd and cd.SetSwipeTexture then pcall(cd.SetSwipeTexture, cd, on and (SC .. "facet") or ns.FLAT) end
    btn.scFacetOn = on or nil
end
function ns:StarcutFacet(btn, parts)
    if type(btn) ~= "table" or not btn.CreateTexture then return end
    scButtons[btn] = parts or {}
    FacetApply(btn, ns.StarcutOn())
end
ns:OnFrameStyle(function(on) for btn in pairs(scButtons) do FacetApply(btn, on) end end)

-- (11.15) Windows and tooltips cut like the rest: a small corner cut away at each corner, a fine rim
-- along the cut, and on big windows (not Glass, which wears no ornament) a star on the two top cuts.
-- The cut is a mask drawn in nine slices, so it keeps its size on any window; on a game client whose
-- masks cannot be sliced, windows keep their square corners and get only the stars.
-- (14.0, Starcut ideas 1 to 8) The cut is the theme family's own: a small, sharp chamfer on Glass, a wide cut
-- with a square notch on Fantasy, a soft cut (its joins rounded) on Celestial. Its depth follows the window's
-- size (a menu's is a step smaller, a big window's a step larger); a bevel lies inside every cut (light on the
-- top two, shade on the bottom two); and a second line runs inside the rim, a hairline in the accent or a
-- double outline in the rim's color (ns.db.starcutOutline). Every piece sits on whole screen pixels at any
-- interface scale. The art: tools/starcut_window_cuts.py.
local scWindows = setmetatable({}, { __mode = "k" })
-- Window masks/anchors can be attached to secure game frames. Defer decorative work until unlock.
local scPendingWindows = setmetatable({}, { __mode = "k" })
local function WindowCombat()
    if type(InCombatLockdown) ~= "function" then return true end
    local ok, locked = pcall(InCombatLockdown)
    return not ok or ns:IsSecret(locked) or (locked ~= nil and locked ~= false)
end
local function DeferCut(frame, kind)
    scPendingWindows[frame] = kind or scPendingWindows[frame] or (scWindows[frame] and scWindows[frame].kind) or "window"
end
local CUT_ART = SC .. "cut\\"
ns.STARCUT_CUTS = { GLASS = { shape = "chamfer", depth = 8 }, FANTASY = { shape = "notch", depth = 16 }, CELESTIAL = { shape = "soft", depth = 12 } }
ns.STARCUT_DEPTHS = { 6, 8, 12, 16, 20 }                 -- (the depths drawn; a tooltip's is the first, the notch's from 12)
ns.STARCUT_CUT_SIZES = { small = 160, large = 520 }       -- a window's shorter side: below small its cut is a step smaller, from large a step larger
ns.STARCUT_OUTLINES = { "SINGLE", "HAIRLINE", "DOUBLE" }
local CUT_OUT, CUT_INSET = 2, 3                           -- the mask reaches 2 pixels outside the window; the inner line runs 3 in
-- The cut of a window of family `style`, of kind "window" or "tip", w x h: its shape and its depth. The
-- "Corner cut on windows" slider (ns.StarcutCut, 6 to 18, 12 as it comes; or `base`) scales the family's depth,
-- the nearest depth drawn is taken, and the window's size moves it a step from there. A tooltip's cut stays the
-- smallest, a step larger only with the largest setting.
local function NearestDepth(v)
    local depths, best = ns.STARCUT_DEPTHS, 1
    for n, d in ipairs(depths) do if math.abs(d - v) <= math.abs(depths[best] - v) then best = n end end
    return best
end
function ns.StarcutCutLook(style, kind, w, h, base, previewDesign)
    local design = previewDesign or (ns.StarcutComponentDesign and ns.StarcutComponentDesign("windows"))
        or (ns.StarcutDesignNow and ns.StarcutDesignNow() or "LEGACY")
    local signature = not previewDesign and ns.SignatureTexturePath and ns.SignatureTexturePath(ns.db and ns.db.theme, "star", "windows")
    if not signature and SC_DESIGN[design] and ns.StarcutArt("ring", nil, design) ~= "ring" then style = SC_DESIGN[design].family end
    local fam = ns.STARCUT_CUTS[style] or ns.STARCUT_CUTS.FANTASY
    local shape, depths = fam.shape, ns.STARCUT_DEPTHS
    base = tonumber(base) or (ns.StarcutCut and ns.StarcutCut()) or 12
    if kind == "tip" then return (shape == "notch") and "chamfer" or shape, depths[base >= 18 and 2 or 1] end
    local i = NearestDepth(fam.depth * base / 12)
    local side = math.min(tonumber(w) or 0, tonumber(h) or 0)
    if side > 0 and side < ns.STARCUT_CUT_SIZES.small then i = i - 1 elseif side >= ns.STARCUT_CUT_SIZES.large then i = i + 1 end
    local d = depths[math.max(2, math.min(#depths, i))]
    if shape == "notch" and d < 12 then shape = "chamfer" end
    return shape, d
end
-- The line inside the rim for outline `mode`: its color role and strength, or nil for none (a tooltip, a
-- shallow cut, a window too small for it, or "SINGLE"). `look`: the window wears a look of its own.
function ns.StarcutInnerLine(mode, kind, depth, side, look)
    depth = tonumber(depth) or 0
    if kind == "tip" or depth < 8 or (tonumber(side) or 0) < math.max(48, depth * 3 + 4) then return nil end   -- (room for both corner pieces)
    if mode == "HAIRLINE" then return "@accent", 0.45 end
    if mode == "DOUBLE" then return look and "@rim" or "@border", 0.9 end
    return nil
end
-- How far the inner line's corner piece reaches: the cut's depth, and half as far again on the soft cut, whose
-- rounded join turns into the straight run only beyond it (tools/starcut_window_cuts.py, inner_extent).
function ns.StarcutInnerSize(shape, depth)
    if shape == "soft" then return math.floor(depth * 1.5 + 0.5) end
    return depth
end
-- One screen pixel in interface units for a frame of effective scale `scale` on a screen `screenH` pixels
-- high (1 where either is not known); and `v` moved to the nearest whole number of them (at least one).
function ns.StarcutPixel(scale, screenH)
    scale, screenH = tonumber(scale), tonumber(screenH)
    if not scale or not screenH or scale <= 0 or screenH <= 0 then return 1 end
    return 768 / screenH / scale
end
function ns.StarcutSnap(v, px)
    if type(v) ~= "number" or type(px) ~= "number" or px <= 0 then return v end
    return math.max(px, math.floor(v / px + 0.5) * px)
end
local function FramePixel(frame)
    local okS, s = pcall(frame.GetEffectiveScale, frame)
    if not okS or ns:IsSecret(s) then s = nil end
    local h
    if GetPhysicalScreenSize then
        local ok, _, ph = pcall(GetPhysicalScreenSize)
        if ok and not ns:IsSecret(ph) then h = ph end
    end
    return ns.StarcutPixel(s, h)
end
local function WindowSize(frame)
    local okW, w = pcall(frame.GetWidth, frame)
    local okH, h = pcall(frame.GetHeight, frame)
    w = (okW and not ns:IsSecret(w) and tonumber(w)) or 0
    h = (okH and not ns:IsSecret(h) and tonumber(h)) or 0
    return w, h
end
local CUT_CORNERS = {                                 -- point, tex coords (flipped for each corner), which way is out
    { "TOPLEFT", 0, 1, 0, 1, -1, 1 }, { "TOPRIGHT", 1, 0, 0, 1, 1, 1 },
    { "BOTTOMLEFT", 0, 1, 1, 0, -1, -1 }, { "BOTTOMRIGHT", 1, 0, 1, 0, 1, -1 },
}
-- (the mask a window of kind `kind` and middling size wears now: the Starcut check and its tests)
function ns.StarcutCutSpec(kind)
    local shape, d = ns.StarcutCutLook(ns.style, kind == "tip" and "tip" or "window", 300, 200)
    return { mask = "cut\\" .. shape .. d .. "_mask", size = d, shape = shape }
end
-- every picture of the cuts (tools/starcut_window_cuts.py), as ns.STARCUT_TEXTURES names them
function ns.StarcutCutFiles()
    local out = {}
    for _, shape in ipairs({ "chamfer", "notch", "soft" }) do
        for _, d in ipairs(ns.STARCUT_DEPTHS) do
            if shape ~= "notch" or d >= 12 then
                for _, part in ipairs({ "mask", "edge", "bevel", "inner" }) do out[#out + 1] = "cut\\" .. shape .. d .. "_" .. part end
            end
        end
    end
    return out
end
local sliceOK
local function CanSlice(frame)
    if sliceOK ~= nil then return sliceOK end
    local ok, m = pcall(frame.CreateMaskTexture, frame)
    sliceOK = ok and type(m) == "table" and type(m.SetTextureSliceMargins) == "function" or false
    if ok and type(m) == "table" and m.Hide then m:Hide() end
    return sliceOK
end
ns.StarcutCanSlice = function(reset) if reset then sliceOK = nil end return sliceOK end
local function CutRegions(frame, mask, on, w)
    w.masked = w.masked or {}
    if on then
        for _, r in ipairs({ frame:GetRegions() }) do
            local okT, kind = false, nil
            if not w.masked[r] and r.GetObjectType then okT, kind = pcall(r.GetObjectType, r) end
            if okT and not ns:IsSecret(kind) and kind == "Texture" and r.scCutLine ~= true and r.scCutPiece ~= true then
                local okL, layer = false, nil
                if r.GetDrawLayer then okL, layer = pcall(r.GetDrawLayer, r) end
                -- (14.0) the game can hide a region's layer (a world tooltip in an encounter): such a region is left uncut
                if okL and not ns:IsSecret(layer) and (layer == "BACKGROUND" or layer == "BORDER") then
                    if pcall(r.AddMaskTexture, r, mask) then w.masked[r] = true end
                end
            end
        end
        w.regions = frame.GetNumRegions and frame:GetNumRegions() or 0
    else
        for r in pairs(w.masked) do pcall(r.RemoveMaskTexture, r, mask) end
        w.masked = {}
        w.regions = nil
    end
end
local function CutPiece(frame, sub, rim)              -- (one of our own pieces: never cut by the mask, not snapped twice)
    local t = frame:CreateTexture(nil, "BORDER", nil, sub)
    t.ignoreInLayout = true                          -- (14.0.3: never sizes a box the game lays out)
    if rim then t.scCutLine = true else t.scCutPiece = true end      -- (the rim along the cut; the bevel and the inner line)
    if t.SetSnapToPixelGrid then pcall(t.SetSnapToPixelGrid, t, false) end
    if t.SetTexelSnappingBias then pcall(t.SetTexelSnappingBias, t, 0) end
    return t
end
local function WindowApply(frame, on)
    local w = scWindows[frame]
    if not w or not ns:Usable(frame) then return end
    if WindowCombat() then DeferCut(frame, w.kind); return end
    on = on and ns.StarcutPart(w.kind == "tip" and "starcutTips" or "starcutWindows")   -- (14.0: each has its own switch)
    on = on and not ns.StarcutWindowOff(frame)                                         -- (14.0: and each window its own)
    local cut = on and CanSlice(frame)
    local fw, fh = WindowSize(frame)
    local shape, d = ns.StarcutCutLook(ns.style, w.kind, fw, fh)
    local look = ns:InLook(frame)
    if cut and not w.mask then
        w.mask = frame:CreateMaskTexture()
    end
    -- the rim along each cut, the bevel inside it, and the inner line's corner and its straight run
    if cut and not w.lines then
        w.lines, w.bevels, w.inner, w.rules = {}, {}, {}, {}
        for i, c in ipairs(CUT_CORNERS) do
            local l = CutPiece(frame, 7, true)
            ns:Paint(l, "SetVertexColor", look and "@rim" or "@border", 1)    -- (in a look: its window rim)
            local b = CutPiece(frame, 6)
            if i <= 2 and b.SetBlendMode then b:SetBlendMode("ADD") end
            ns:Paint(b, "SetVertexColor", i <= 2 and "@scShine" or "@scShade", i <= 2 and 0.35 or 0.55)
            local n = CutPiece(frame, 6)
            for _, t in ipairs({ l, b, n }) do t:SetTexCoord(c[2], c[3], c[4], c[5]) end
            w.lines[i], w.bevels[i], w.inner[i] = l, b, n
            w.rules[i] = CutPiece(frame, 6)
            w.rules[i]:SetTexture(ns.FLAT)
        end
    end
    local key = shape .. d
    if cut and w.look ~= key then
        w.look, w.placed = key, nil
        local base = CUT_ART .. key
        w.mask:SetTexture(base .. "_mask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        pcall(w.mask.SetTextureSliceMargins, w.mask, d, d, d, d)
        if w.mask.SetTextureSliceMode then pcall(w.mask.SetTextureSliceMode, w.mask, 0) end
        for i = 1, 4 do
            w.lines[i]:SetTexture(base .. "_edge"); w.bevels[i]:SetTexture(base .. "_bevel"); w.inner[i]:SetTexture(base .. "_inner")
        end
    end
    if w.mask then CutRegions(frame, w.mask, cut, w) end
    -- on whole screen pixels: the mask's reach, each corner piece, and the inner line's place and width
    if cut then
        local px = FramePixel(frame)
        local placed = key .. ":" .. px
        if w.placed ~= placed then
            w.placed = placed
            local o, size, ins, thick = ns.StarcutSnap(CUT_OUT, px), ns.StarcutSnap(d, px), ns.StarcutSnap(CUT_INSET, px), ns.StarcutSnap(1, px)
            w.mask:ClearAllPoints()
            w.mask:SetPoint("TOPLEFT", -o, o); w.mask:SetPoint("BOTTOMRIGHT", o, -o)
            local isize = ns.StarcutSnap(ns.StarcutInnerSize(shape, d), px)          -- (the inner line's piece: larger on the soft cut)
            for i, c in ipairs(CUT_CORNERS) do
                for _, t in ipairs({ w.lines[i], w.bevels[i], w.inner[i] }) do
                    t:ClearAllPoints()
                    t:SetSize(size, size)
                    t:SetPoint(c[1], frame, c[1], c[6] * o, c[7] * o)
                end
                w.inner[i]:SetSize(isize, isize)
            end
            local run, r = isize - o, w.rules                -- (the straight lines start where the inner line's pieces end)
            for _, t in ipairs(r) do t:ClearAllPoints() end
            r[1]:SetPoint("TOPLEFT", run, -ins); r[1]:SetPoint("TOPRIGHT", -run, -ins); r[1]:SetHeight(thick)
            r[2]:SetPoint("BOTTOMLEFT", run, ins); r[2]:SetPoint("BOTTOMRIGHT", -run, ins); r[2]:SetHeight(thick)
            r[3]:SetPoint("TOPLEFT", ins, -run); r[3]:SetPoint("BOTTOMLEFT", ins, run); r[3]:SetWidth(thick)
            r[4]:SetPoint("TOPRIGHT", -ins, -run); r[4]:SetPoint("BOTTOMRIGHT", -ins, run); r[4]:SetWidth(thick)
        end
    end
    local role, alpha
    if cut then role, alpha = ns.StarcutInnerLine(ns.db and ns.db.starcutOutline or "HAIRLINE", w.kind, d, math.min(fw, fh), look) end
    if role and w.innerPaint ~= role .. alpha then
        w.innerPaint = role .. alpha
        for i = 1, 4 do ns:Paint(w.inner[i], "SetVertexColor", role, alpha); ns:Paint(w.rules[i], "SetVertexColor", role, alpha) end
    end
    w.innerRole = role
    if w.lines then
        for i = 1, 4 do
            w.lines[i]:SetShown(cut and true or false)
            w.bevels[i]:SetShown(cut and d >= 8 or false)
            w.inner[i]:SetShown(role ~= nil); w.rules[i]:SetShown(role ~= nil)
        end
    end
    -- the corner brackets would hang in the air over a cut corner
    for _, t in ipairs(type(frame.suiCorners) == "table" and frame.suiCorners or {}) do
        if t.SetShown then t:SetShown(not cut) end
    end
    -- stars on the two top cuts of a big window
    local big = w.kind == "window" and ns.style ~= "GLASS" and not look and fw >= 300 and fh >= 200
        and not (ns.SignatureQuiet and ns.SignatureQuiet("windows"))
    if on and big and not w.stars then
        w.stars = {}
        for i in ipairs({ "TOPLEFT", "TOPRIGHT" }) do
            local s = frame:CreateTexture(nil, "OVERLAY", nil, 6)
            s.ignoreInLayout = true
            s:SetTexture(SC .. "star")
            s:SetSize(14, 14)
            if s.SetBlendMode then s:SetBlendMode("ADD") end
            ns:Paint(s, "SetVertexColor", "@accent", 0.9)
            w.stars[i] = s
        end
    end
    if w.stars then
        local art = ns.StarcutArt("star", nil, nil, "windows")
        local gem = ns.StarcutGem(14)                     -- (the stars' size is a setting)
        for i, pt in ipairs({ "TOPLEFT", "TOPRIGHT" }) do
            local s, x = w.stars[i], d / 2 - 2
            if w.starArt ~= art then s:SetTexture(SC .. art) end
            s:SetSize(gem, gem)
            s:ClearAllPoints()
            s:SetPoint("CENTER", frame, pt, (i == 1) and x or -x, -x)
            s:SetShown(on and big and ns.StarcutQuality() > 1 and true or false)
        end
        w.starArt = art
    end
    frame.scCut = cut or nil
    if rawget(frame, "suiPanelHidden") and ns.MinimapPanelShown then pcall(ns.MinimapPanelShown, false) end   -- (14.0: a round or diamond map's panel stays away)
end
ns.starcutWindowTest = { State = function(frame) return scWindows[frame] end, Apply = WindowApply }
function ns.StarcutWindow(frame, kind)
    if not ns:Usable(frame) or not frame.CreateTexture or not frame.GetRegions then return end
    if WindowCombat() then DeferCut(frame, kind); return end
    local w = scWindows[frame]
    if not w then
        w = {}
        scWindows[frame] = w
        if frame.HookScript then                         -- (new pieces, a new size: looked at as it shows)
            pcall(frame.HookScript, frame, "OnShow", function(self)
                local ww = scWindows[self]
                if not ns:Usable(self) then return end
                if WindowCombat() then DeferCut(self, ww and ww.kind); return end
                local n = self.GetNumRegions and self:GetNumRegions() or 0
                if ww and ns.StarcutOn() and (ww.regions ~= n or not ww.sized) then ww.sized = true; WindowApply(self, true) end
            end)
            pcall(frame.HookScript, frame, "OnSizeChanged", function(self)
                local ww = scWindows[self]
                if not ww then return end
                ww.sized = nil
                if not ns:Usable(self) then return end
                if WindowCombat() then DeferCut(self, ww.kind); return end
                -- (14.0) a cut that grows or shrinks with the window: looked at again at once, only if it changes
                if not (ns.StarcutOn() and self.IsShown and self:IsShown()) then return end
                local fw, fh = WindowSize(self)
                local shape, d = ns.StarcutCutLook(ns.style, ww.kind, fw, fh)
                local role = ns.StarcutInnerLine(ns.db and ns.db.starcutOutline or "HAIRLINE", ww.kind, d, math.min(fw, fh), ns:InLook(self))
                if ww.look ~= shape .. d or ww.innerRole ~= role then pcall(WindowApply, self, true) end
            end)
        end
    end
    if w.kind ~= "tip" then w.kind = kind or w.kind or "window" end   -- (a tooltip stays a tooltip)
    WindowApply(frame, ns.StarcutOn())
end
-- A weak queue coalesces repeated theme, size and delayed setup requests during combat.
do
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_ENABLED")
    local apply = ns:Guard("Starcut deferred window", function(frame, kind)
        if ns:Usable(frame) then ns.StarcutWindow(frame, kind) end
    end)
    ev:SetScript("OnEvent", ns:Guard("Starcut window unlock", function()
        if WindowCombat() then return end
        for frame, kind in pairs(scPendingWindows) do
            scPendingWindows[frame] = nil
            apply(frame, kind)
        end
    end))
end
-- (14.0) Starcut off for one window (ns.db.starcutWindowsOff[its name] = true): it keeps square corners.
-- Only a window with a name can be remembered.
function ns.StarcutWindowName(frame)
    if type(frame) ~= "table" or not frame.GetName then return nil end
    local ok, name = pcall(frame.GetName, frame)
    if ok and type(name) == "string" and not ns:IsSecret(name) and name ~= "" then return name end
    return nil
end
function ns.StarcutWindowOff(frame)
    local list, name = ns.db and ns.db.starcutWindowsOff, ns.StarcutWindowName(frame)
    return (type(list) == "table" and name and list[name] == true) and true or false
end
-- The cut window `frame` is, or sits in (a few parents up), or nil. Tooltips do not count.
function ns.StarcutWindowOf(frame)
    for _ = 1, 12 do
        if type(frame) ~= "table" then return nil end
        local w = scWindows[frame]
        if w and w.kind ~= "tip" then return frame end
        local ok, parent = pcall(function() return frame.GetParent and frame:GetParent() end)
        frame = ok and parent or nil
    end
    return nil
end
-- Switch it for that window (on = true: Starcut back; nil: the other way). The new state, or nil when it has no name.
function ns:StarcutWindowSet(frame, on)
    local name = ns.StarcutWindowName(frame)
    if not name then return nil end
    if type(ns.db.starcutWindowsOff) ~= "table" then ns.db.starcutWindowsOff = {} end
    if on == nil then on = ns.db.starcutWindowsOff[name] == true end
    ns.db.starcutWindowsOff[name] = (not on) and true or nil
    if scWindows[frame] then pcall(WindowApply, frame, ns.StarcutOn()) end
    return on
end
-- Every remembered window by its name, put back (the list in /fgui starcut windows).
function ns:StarcutWindowRestore(name)
    local list = ns.db and ns.db.starcutWindowsOff
    if type(list) ~= "table" then return 0 end
    local n = 0
    for k in pairs(list) do if name == nil or k == name then list[k] = nil; n = n + 1 end end
    ns:ApplyStarcutWindows()
    return n
end
-- (14.0) every cut window again: the outline was changed, or the theme (its family's cut and colors)
function ns:ApplyStarcutWindows()
    local on = ns.StarcutOn()
    for frame in pairs(scWindows) do pcall(WindowApply, frame, on) end
end
ns:OnFrameStyle(function(on) for frame in pairs(scWindows) do pcall(WindowApply, frame, on) end end)
ns:OnTheme(function() ns:ApplyStarcutWindows() end)
-- (14.0) How many bars, buttons and windows follow the frame style (the Starcut check).
function ns.StarcutCounts()
    local bars, buttons, windows = 0, 0, 0
    for _ in pairs(scBars) do bars = bars + 1 end
    for _ in pairs(scButtons) do buttons = buttons + 1 end
    for _ in pairs(scWindows) do windows = windows + 1 end
    return bars, buttons, windows
end
-- (14.0, Starcut idea 296) How long each kind takes to be drawn again, with `clock` (milliseconds, as debugprofilestop):
-- { { kind = "window", n = 12, ms = 0.8 }, ... } for the bars, the buttons and each kind of window (a window, a
-- tooltip ...), slowest first, and the slowest windows by name ({ name = ..., ms = ... }, at most three). Each is drawn
-- as it is now (nothing changes); nil without a clock.
function ns.StarcutTimeParts(clock)
    if type(clock) ~= "function" then return nil end
    local on = ns.StarcutOn()
    local out, byKind, slow = {}, {}, {}
    local function Now() local ok, t = pcall(clock); return (ok and type(t) == "number") and t or nil end
    local function Entry(kind)
        local e = byKind[kind]
        if not e then e = { kind = kind, n = 0, ms = 0 }; byKind[kind] = e; out[#out + 1] = e end
        return e
    end
    local function One(e, fn, obj, arg)
        local t0 = Now()
        pcall(fn, obj, arg)
        local t1 = Now()
        e.n = e.n + 1
        local ms = (t0 and t1) and math.max(0, t1 - t0) or 0
        e.ms = e.ms + ms
        return ms
    end
    local e = Entry("bars")
    for bar, glow in pairs(scBars) do One(e, ScApplyOne, bar, glow) end
    e = Entry("buttons")
    for btn in pairs(scButtons) do One(e, FacetApply, btn, on) end
    for frame, w in pairs(scWindows) do
        local ms = One(Entry(type(w.kind) == "string" and w.kind or "window"), WindowApply, frame, on)
        local name = ns.StarcutWindowName(frame)
        if name and w.kind ~= "tip" then slow[#slow + 1] = { name = name, ms = ms } end
    end
    table.sort(out, function(a, b) if a.ms ~= b.ms then return a.ms > b.ms end return a.kind < b.kind end)
    table.sort(slow, function(a, b) if a.ms ~= b.ms then return a.ms > b.ms end return a.name < b.name end)
    for i = #slow, 4, -1 do slow[i] = nil end
    return out, slow
end
