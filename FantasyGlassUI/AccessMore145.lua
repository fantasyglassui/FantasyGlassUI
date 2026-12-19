local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- Accessibility (14.5): words that read on any fill, bigger hit areas, a calm screen and a light
-- preset in one click, the color vision modes side by side, a choice of reading voice, and a
-- check that lists the settings that may help.
------------------------------------------------------------------------------------------

-- Words over a fill (14.5, idea 206) --------------------------------------------------------
-- The words on a bar (a health bar's name and percent, a timer's name, the XP text) are checked
-- against the bar's color, as the cast bar's are (ns.CastFitText): at 4.5 to 1 or better they stay as
-- they are. Below that, words that always sit on the fill turn dark (or white, whichever reads); words
-- that may sit over the empty part too (a health bar that is not full) turn white with a firm black
-- outline, which reads on the pale fill and on the dark track alike.
ns.FILL_CONTRAST = 4.5
local DARK = { 0.08, 0.07, 0.06 }
-- Validate external RGB values before delegating to the existing theme math.
local function ValidColor(v)
    return not Secret(v) and type(v) == "number" and v == v and math.abs(v) ~= math.huge
end
function ns.WcagLuminance(r, g, b)
    if not (ValidColor(r) and ValidColor(g) and ValidColor(b)) then return nil end
    r, g, b = math.max(0, math.min(1, r)), math.max(0, math.min(1, g)), math.max(0, math.min(1, b))
    return ns.ThemeLuminance({r, g, b})
end
function ns.ContrastRatio(r1, g1, b1, r2, g2, b2)
    local a, b = ns.WcagLuminance(r1, g1, b1), ns.WcagLuminance(r2, g2, b2)
    if not (a and b) then return nil end
    if a < b then a, b = b, a end
    return (a + 0.05) / (b + 0.05)
end
-- What the words on a fill should be: "plain" (as they are), "dark" (dark words, for words always on
-- the fill), "white" (white words, the same), or "halo" (white with a black outline).
function ns.FillWordsPick(fr, fg, fb, wr, wg, wb, onFill)
    local now = ns.ContrastRatio(wr, wg, wb, fr, fg, fb)
    if not now or now >= ns.FILL_CONTRAST then return "plain" end
    if onFill then
        local dark = ns.ContrastRatio(DARK[1], DARK[2], DARK[3], fr, fg, fb) or 0
        local white = ns.ContrastRatio(1, 1, 1, fr, fg, fb) or 0
        if dark >= white and dark >= ns.FILL_CONTRAST then return "dark" end
        if white > dark and white >= ns.FILL_CONTRAST then return "white" end
    end
    return "halo"
end

local function SetFillColor(fs, method, r, g, b, a)
    local getter = method == "SetTextColor" and "GetTextColor" or "GetShadowColor"
    if ns.SafeColor then
        local x, y, z, alpha = ns.SafeColor(fs, getter)
        if x == r and y == g and z == b and (a == nil or alpha == a) then return end
    end
    if type(fs[method]) == "function" then pcall(fs[method], fs, r, g, b, a or 1) end
end
local function SetHalo(fs, on)
    on = on and true or nil
    if rawget(fs, "suiHalo") == on then return end
    rawset(fs, "suiHalo", on)
    if ns.Refont then pcall(ns.Refont, fs) end
end
-- Paint one font string for a fill. `e`: { fs = <font string>, firm = <a firm shadow (ns.PlainShadow)>,
-- white = <its own words are always white>, skip = <a function: true while the words are elsewhere> }.
function ns.FillWordsPaint(e, r, g, b, onFill)
    local fs = e.fs
    if type(fs) ~= "table" or not fs.SetTextColor then return nil end
    if rawget(fs, "suiHaloFixed") then return "halo" end      -- (16.0) a number always white with an outline (Readable16C.lua)
    if e.skip and e.skip() then                                -- (not on this bar now: as its own code has it, without our outline)
        SetHalo(fs, false)
        rawset(fs, "suiFillPick", nil)
        return nil
    end
    local wr, wg, wb = 1, 1, 1
    if ns.PlainTextRGB and not e.white then wr, wg, wb = ns.PlainTextRGB(false, fs) end
    local pick = ns.FillWordsPick(r, g, b, wr, wg, wb, onFill)
    local was = rawget(fs, "suiFillPick")
    rawset(fs, "suiFillPick", pick)
    if pick == "plain" then
        SetHalo(fs, false)
        if was and was ~= "plain" then
            if e.white then SetFillColor(fs, "SetTextColor", 1, 1, 1) else ns.PlainText(fs) end
            if e.white and fs.SetShadowColor then SetFillColor(fs, "SetShadowColor", 0, 0, 0, 1)
            elseif e.firm and ns.PlainShadow then ns.PlainShadow(fs)
            elseif fs.SetShadowColor and ns.ShadowFor then SetFillColor(fs, "SetShadowColor", ns.ShadowFor(fs)) end
        end
    elseif pick == "dark" then
        SetHalo(fs, false)
        SetFillColor(fs, "SetTextColor", DARK[1], DARK[2], DARK[3])
        if fs.SetShadowColor then SetFillColor(fs, "SetShadowColor", 1, 1, 1, 0.25) end
    else                                                       -- white, or white with the outline
        SetHalo(fs, pick == "halo")
        SetFillColor(fs, "SetTextColor", 1, 1, 1)
        if fs.SetShadowColor then SetFillColor(fs, "SetShadowColor", 0, 0, 0, 1) end
    end
    return pick
end
-- Keep the words on `bar` readable whatever color it takes. `words`: font strings, or entries as above.
-- `onFill`: the words always sit on the fill (they may then turn dark rather than take an outline).
local fitted = setmetatable({}, { __mode = "k" })
local function Refit(bar, r, g, b)
    local list = fitted[bar]
    if not list then return end
    if not Secret(r) and r == nil then
        local ok
        ok, r, g, b = pcall(bar.GetStatusBarColor, bar)
        if not ok then return end
    end
    if type(r) ~= "number" or Secret(r) or Secret(g) or Secret(b) then return end   -- (a hidden color: the words stay as they were)
    if list.plain and list.r == r and list.g == g and list.b == b then return end      -- (the same color, and nothing to fix: the usual case)
    list.r, list.g, list.b = r, g, b
    local plain = true
    for _, e in ipairs(list) do
        local pick = ns.FillWordsPaint(e, r, g, b, list.onFill)
        if pick ~= "plain" and pick ~= nil then plain = false end
    end
    list.plain = plain
end
function ns.FillWords(bar, words, onFill)
    if type(bar) ~= "table" or not bar.SetStatusBarColor or type(words) ~= "table" then return false end
    local list = fitted[bar]
    if not list then
        list = { onFill = onFill and true or false }
        fitted[bar] = list
        if hooksecurefunc then
            pcall(hooksecurefunc, bar, "SetStatusBarColor", function(self, r, g, b) Refit(self, r, g, b) end)
        end
    end
    for _, w in ipairs(words) do
        local e = (type(w) == "table" and rawget(w, "fs")) and w or { fs = w }
        if type(e.fs) == "table" then list[#list + 1] = e end
    end
    list.plain = nil
    Refit(bar)
    return true
end
ns.FillWordsRefit = Refit
-- A theme change paints plain words again: the fitted ones are fitted again after it.
ns:OnTheme(function()
    ns:After(0, function()
        for bar, list in pairs(fitted) do
            if list.r then for _, e in ipairs(list) do pcall(ns.FillWordsPaint, e, list.r, list.g, list.b, list.onFill) end end
            list.plain = nil
            if bar then pcall(Refit, bar) end
        end
    end)
end)

-- Bigger hit areas (14.5, idea 212) ----------------------------------------------------------
-- With bigHitAreas on, the add-on's small buttons (the X that closes a window, the small arrows and
-- icons) take a click from a little way round them: at least ns.HIT_AREA across, up to 6 more on each side.
ns.HIT_AREA = 28
ns.HIT_AREA_BIG = 32                                          -- (16.0) with hitAreas32 on as well: at least 32 across, up to 10 more a side
function ns.HitPad(w, h, on)
    if not on then return 0, 0 end
    local big = ns.db and ns.db.hitAreas32 == true
    local area, most = big and ns.HIT_AREA_BIG or ns.HIT_AREA, big and 10 or 6
    w, h = tonumber(w) or area, tonumber(h) or area
    local px = math.min(most, math.max(0, math.ceil((area - w) / 2)))
    local py = math.min(most, math.max(0, math.ceil((area - h) / 2)))
    return px, py
end
local small = setmetatable({}, { __mode = "k" })
local function Pad(b, size)
    local px, py = ns.HitPad(size[1], size[2], ns.db and ns.db.bigHitAreas)
    if InCombatLockdown and InCombatLockdown() and b.IsProtected then
        local ok, prot = pcall(b.IsProtected, b)
        if ok and prot then return false end                 -- (a protected button waits for the fight's end)
    end
    if b.SetHitRectInsets then pcall(b.SetHitRectInsets, b, -px, -px, -py, -py) end
    return true
end
function ns.HitAreaNote(b, w, h)
    if type(b) ~= "table" then return end
    w, h = tonumber(w) or 100, tonumber(h) or 24
    if w >= ns.HIT_AREA_BIG and h >= ns.HIT_AREA_BIG then return end
    small[b] = { w, h }
    if ns.db and ns.db.bigHitAreas then Pad(b, small[b]) end
end
function ns:ApplyHitAreas()
    local n, later = 0, false
    for b, size in pairs(small) do
        if Pad(b, size) then n = n + 1 else later = true end
    end
    if later then
        local ev = CreateFrame("Frame")
        ev:RegisterEvent("PLAYER_REGEN_ENABLED")
        ev:SetScript("OnEvent", function(self) self:UnregisterAllEvents(); pcall(ns.ApplyHitAreas, ns) end)
    end
    return n
end

-- One-click presets with a way back (14.5, ideas 210 and 230) ---------------------------------
-- The calm screen: every animation and glow off at once. The light preset: the heaviest decoration
-- off, for an older machine. A second click puts back what each had before.
ns.CALM_SCREEN = { reduceMotion = true, safeFlash = true, stillSky = true, emblemAnim = false, themeMotion = false,
    glassFrost = false, starcutMotion = false, starcutFacetLight = false, starcutGlowAccent = false, starcutCalmFights = true,
    bubbleMotion = false, barReadyFlash = false }
ns.LIGHT_PRESET = { stillSky = true, emblemAnim = false, themeMotion = false, glassFrost = false, themeDetails = false,
    starcutMotion = false, starcutFacetLight = false, starcutGems = false, starcutOrnaments = false, starcutRaceArt = false,
    starcutGlowAccent = false, bubbleMotion = false, bubblePortraits = false, smoothBars = false }
local PRESETS = { calm = ns.CALM_SCREEN, light = ns.LIGHT_PRESET }
local function Now(db, key)
    local v = db[key]
    if v == nil and ns.defaults then v = ns.defaults[key] end
    if type(v) == "boolean" or v == nil then return v and true or false end
    return v
end
-- Is a preset worn now (its settings as it has them, and kept to go back from)?
function ns.PresetOn(db, which)
    local before = type(db) == "table" and type(db.presetBefore) == "table" and db.presetBefore[which]
    return type(before) == "table" and true or false
end
-- Wear a preset, or take it off. Returns "on" or "off", and the keys that changed.
function ns.PresetToggle(db, which)
    local values = PRESETS[which]
    if type(db) ~= "table" or not values then return nil end
    db.presetBefore = type(db.presetBefore) == "table" and db.presetBefore or {}
    local changed = {}
    local before = db.presetBefore[which]
    if type(before) == "table" then
        for key, v in pairs(before) do
            if Now(db, key) ~= v then db[key] = v; changed[#changed + 1] = key end
        end
        db.presetBefore[which] = nil
        table.sort(changed)
        return "off", changed
    end
    before = {}
    for key, v in pairs(values) do
        before[key] = Now(db, key)
        if Now(db, key) ~= v then db[key] = v; changed[#changed + 1] = key end
    end
    db.presetBefore[which] = before
    table.sort(changed)
    return "on", changed
end
local function Redraw(changed)
    for _, fn in ipairs({ "Retheme", "ApplyInstant", "ApplyStarcut", "ApplyStarcutWindows", "ApplySafeFlash" }) do
        if ns[fn] then pcall(ns[fn], ns) end
    end
    if ns.BubbleWake then pcall(ns.BubbleWake) end
    for _, key in ipairs(changed) do
        if ns.featureLabels and ns.featureLabels[key] and not (ns.featureInstant and ns.featureInstant[key]) then
            ns:Print("Some of these take effect after a /reload.")
            break
        end
    end
end
function ns:CalmScreen()
    local state, changed = ns.PresetToggle(ns.db, "calm")
    if not state then return nil end
    Redraw(changed)
    ns:Print(state == "on" and "Calm screen: every animation and glow is off. Click again to put them back."
        or "Calm screen off: animations and glows are as you had them.")
    return state
end
function ns:LightPreset()
    local state, changed = ns.PresetToggle(ns.db, "light")
    if not state then return nil end
    Redraw(changed)
    ns:Print(state == "on" and "Light preset: the heaviest decoration is off. Click again to put it back."
        or "Light preset off: the decoration is as you had it.")
    return state
end

-- The color vision modes side by side (14.5, idea 209) -----------------------------------------
-- A square of each color the meanings take (good, caution, bad), for the usual colors and each mode.
local function Swatch(c)
    local r, g, b = math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5)
    return format("|T%s:14:22:0:0:8:8:0:8:0:8:%d:%d:%d|t", "Interface\\Buttons\\WHITE8X8", r, g, b)
end
ns.VISION_NAMES = { off = "Usual colors", redgreen = "Red-green", blueyellow = "Blue-yellow", none = "No color" }
function ns.ColorVisionRows()
    local rows = {}
    local usual = { good = { 0.30, 0.90, 0.40 }, warn = { 1.00, 0.85, 0.20 }, bad = { 1.00, 0.25, 0.25 } }
    local list = { { "off", usual } }
    for _, v in ipairs(ns.COLOR_VISIONS or {}) do
        local set = ns.VISION_COLORS and ns.VISION_COLORS[v]
        if set then list[#list + 1] = { v, set } end
    end
    for _, item in ipairs(list) do
        local set = item[2]
        rows[#rows + 1] = { key = item[1], text = Swatch(set.good) .. " " .. Swatch(set.warn) .. " " .. Swatch(set.bad) }
    end
    return rows
end
function ns:ShowColorVisions()
    local now = ns:ColorVisionChoice()
    local lines = {}
    for _, row in ipairs(ns.ColorVisionRows()) do
        local name = ns:Tr(ns.VISION_NAMES[row.key] or row.key)
        if row.key == now then name = ns:AccentHex() .. name .. "|r  " .. ns:Tr("(in use)") end
        lines[#lines + 1] = { left = name, right = row.text,
            click = function()
                if ns.SetColorVision then ns:SetColorVision(row.key) end
                ns:ShowColorVisions()
            end }
    end
    return ns:ShowList("ColorVisions", "Color vision modes", lines,
        "Good, caution and bad, in each mode. Click one to use it.", 420, 200)
end

-- The reading voice (14.5, idea 214) ----------------------------------------------------------
-- The game's text-to-speech voices, where it has more than one: speakVoice keeps the name of the one
-- chosen ("" or a name no longer there: the game's first).
function ns.TtsVoices()
    local V = C_VoiceChat
    if type(V) ~= "table" or type(V.GetTtsVoices) ~= "function" then return {} end
    local ok, list = pcall(V.GetTtsVoices)
    if not ok or type(list) ~= "table" then return {} end
    local out = {}
    for _, v in ipairs(list) do
        if type(v) == "table" and type(v.voiceID) == "number" and not Secret(v.voiceID) then
            out[#out + 1] = { id = v.voiceID, name = (type(v.name) == "string" and not Secret(v.name)) and v.name or tostring(v.voiceID) }
        end
    end
    return out
end
function ns.PickVoice(list, wanted)
    if type(list) ~= "table" or #list == 0 then return nil end
    for i, v in ipairs(list) do if v.name == wanted then return v, i end end
    return list[1], 1
end
function ns.TtsVoiceID()
    local v = ns.PickVoice(ns.TtsVoices(), ns.db and ns.db.speakVoice)
    return v and v.id or nil
end
-- The next voice, said aloud so it can be heard.
function ns:NextVoice()
    local list = ns.TtsVoices()
    if #list == 0 then ns:Print("This game client has no reading voice."); return nil end
    local _, i = ns.PickVoice(list, ns.db.speakVoice)
    local v = list[(i % #list) + 1]
    ns.db.speakVoice = v.name
    if #list == 1 then ns:Print("The game has one reading voice here: %s.", v.name)
    else ns:Print("Reading voice: %s (%d of %d).", v.name, (i % #list) + 1, #list) end
    if ns.Speak then ns:Speak(format(ns:Tr("This is the voice %s."), v.name)) end
    return v.name
end

-- Saying the setting the keyboard reaches (14.5, idea 208) --------------------------------------
-- With keyNavSay on, each line Tab or the arrows reach in the settings is said: its name and how it is set.
function ns.FocusSpeech(label, state)
    label = type(label) == "string" and label or ""
    if state == nil or state == "" then return label end
    return label .. ": " .. tostring(state)
end

-- Accessibility check (14.5, idea 219) ----------------------------------------------------------
-- /fgui support access (or /fgui access check): settings that may help, from what the game and the
-- add-on are set to now. Pure: `db` the settings, `game` what the game is set to.
function ns.AccessSuggestions(db, game)
    db, game = db or {}, game or {}
    local out = {}
    local function Add(key, why) out[#out + 1] = { key = key, why = why } end
    if game.colorblind and not db.colorblind then Add("colorblind", "The game's colorblind mode is on: the add-on has its own color-blind safe colors.") end
    if game.tts and not (db.readHover or db.readDialog) then Add("readDialog", "The game's text to speech is on: the add-on can read talk, quests and tooltips aloud.") end
    if (tonumber(db.fontScale) or 100) < 100 then Add("fontScale", "The add-on's lettering is smaller than it came.") end
    if (tonumber(game.uiScale) or 1) < 0.75 and not db.largerText then Add("largerText", "The interface is small: larger text sets every piece of the add-on's lettering larger.") end
    if (db.fontStyle == "READABLE" or db.fontStyle == "DYSLEXIC") and not db.combatTextFont then
        Add("combatTextFont", "Your reading lettering is not on the combat text yet: \"Combat text in your lettering\" puts it there.")
    end
    if db.keyNav and not db.keyNavSay and game.tts then Add("keyNavSay", "You move through the settings with the keyboard: each setting can be said as you reach it.") end
    if db.reduceMotion and not db.stillSky then Add("stillSky", "Reduce motion is on: the Celestial sky can hold still too.") end
    if db.safeFlash and db.barReadyFlash then Add("barReadyFlash", "Safe flashing is on, and the ready flash on action buttons is too.") end
    return out
end
local function CVarOn(name)
    local Get = (C_CVar and C_CVar.GetCVar) or GetCVar
    if type(Get) ~= "function" then return false end
    local ok, v = pcall(Get, name)
    return ok and type(v) == "string" and not Secret(v) and v ~= "0" and v ~= ""
end
function ns:AccessCheck()
    local game = { colorblind = CVarOn("colorblindMode"), tts = CVarOn("textToSpeech") }
    local okS, s = pcall(UIParent.GetEffectiveScale, UIParent)
    if okS and type(s) == "number" and not Secret(s) then game.uiScale = s end
    local list = ns.AccessSuggestions(ns.db, game)
    ns:LoadOptions()
    local lines = {}
    for _, item in ipairs(list) do
        local label = (ns.featureLabels and ns.featureLabels[item.key]) or (ns.settingRows and ns.settingRows[item.key] and ns.settingRows[item.key].label) or item.key
        lines[#lines + 1] = { left = ns:Tr(label), tip = { ns:Tr(label), ns:Tr(item.why), ns:Tr("Click: go to its switch.") },
            click = ns.ShowSwitch and function() ns:ShowSwitch(item.key) end or nil }
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("Nothing to suggest: your settings already match what the game is set to."), tone = "dim" } end
    ns:ShowList("AccessCheck", "Accessibility check", lines, "Settings that may help, from how the game and the add-on are set. Hover for why.", 440, 260)
    return #list
end
