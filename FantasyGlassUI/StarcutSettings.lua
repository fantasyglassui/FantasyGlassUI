local _, ns = ...

------------------------------------------------------------------------------------------
-- (14.0) Starcut's settings and what they cost. The look itself is in Skin.lua (the bars, buttons and windows)
-- and UnitFrames.lua (the diamond); the few numbers it is drawn from are settings, each read there through one
-- small accessor (ns.StarcutStrength, StarcutGem, StarcutRimWidth, StarcutCut, StarcutQuality, StarcutPart,
-- StarcutActive). Here: what the settings may be, the three presets, back to the theme's look, a line to share
-- them, Starcut only in or out of a fight, glows that rest out of one, the stars' size on the frames, the
-- check (are the pictures there, how long does drawing take), /fgui starcut, and Report a problem's lines.
-- As they come, the settings give the look as it always was.
------------------------------------------------------------------------------------------
ns.STARCUT_KEYS = { "starcutQuality", "starcutWhen", "starcutIdleFade", "starcutStrength", "starcutGem", "starcutRim", "starcutCut",
                    "starcutBars", "starcutButtons", "starcutWindows", "starcutTips", "starcutFramesOnly",
                    "starcutDiamond", "starcutZoom" }   -- (14.0: the diamond's size and its picture's zoom)
ns.STARCUT_RANGE = {                                         -- least, most, step (the sliders and a pasted line keep to these)
    starcutStrength = { 40, 150, 5 }, starcutGem = { 60, 160, 10 }, starcutRim = { 1, 3, 1 }, starcutCut = { 6, 18, 3 },
    starcutDiamond = { 70, 140, 10 }, starcutZoom = { 100, 150, 10 },
}
ns.STARCUT_CHOICES = {
    starcutQuality = { "HIGH", "MEDIUM", "LOW" },
    starcutWhen = { "ALWAYS", "COMBAT", "NOCOMBAT" },
}
-- The three presets set the four sliders and nothing else. NORMAL ("Classic" on screen) is Starcut as it comes.
ns.STARCUT_PRESETS = {
    SUBTLE = { starcutStrength = 70, starcutGem = 80, starcutRim = 1, starcutCut = 6 },
    NORMAL = { starcutStrength = 100, starcutGem = 100, starcutRim = 1, starcutCut = 12 },
    ORNATE = { starcutStrength = 130, starcutGem = 130, starcutRim = 2, starcutCut = 18 },
}
ns.STARCUT_PRESET_ORDER = { "SUBTLE", "NORMAL", "ORNATE" }
-- Every picture Starcut draws with (Media\starcut). The check asks the game for each; a test keeps the list and
-- the folder the same.
ns.STARCUT_TEXTURES = { "bar_glow", "bar_mask", "cut_line", "cut_line_tip", "diamond", "facet",
                        "facet_ring", "halo", "ring", "ring_bevel", "ring_frost", "ring_shade", "ring_stars", "star", "tip_cut", "window_cut",
                        "gems", "facet_light", "trails", "diamond_more" }   -- (diamond_more: the diamond's crown, shadow, badges, threat light, UnitFrames.lua)   -- (14.0: the gem atlas, the facet light and the trails, StarcutLight.lua)
for _, name in ipairs(ns.StarcutCutFiles and ns.StarcutCutFiles() or {}) do ns.STARCUT_TEXTURES[#ns.STARCUT_TEXTURES + 1] = name end   -- (the window cuts, Media\starcut\cut)

-- One setting's value made safe: the value to keep, or nil when it is not one this setting can have.
function ns.StarcutClean(key, v)
    local range, choices, usual = ns.STARCUT_RANGE[key], ns.STARCUT_CHOICES[key], ns.defaults[key]
    if range then
        v = tonumber(v)
        if not v or v ~= v then return nil end
        v = math.max(range[1], math.min(range[2], v))
        return range[1] + math.floor((v - range[1]) / range[3] + 0.5) * range[3]
    elseif choices then
        for _, c in ipairs(choices) do if c == v then return c end end
        return nil
    elseif type(usual) == "boolean" then
        if type(v) == "boolean" then return v end
        return nil
    end
    return nil
end

-- The stars on your frame and your target's (made in UnitFrames.lua at 16 and 11 across) take the size chosen.
function ns.StarcutGemFit()
    local n = 0
    for _, f in ipairs(ns.unitFrameList or {}) do
        local s = type(f) == "table" and rawget(f, "scParts")
        if type(s) == "table" then
            if s.endStar then s.endStar:SetSize(ns.StarcutGem(16), ns.StarcutGem(16)); n = n + 1 end
            for _, k in ipairs({ "top", "bottom", "outer" }) do
                if s[k] then s[k]:SetSize(ns.StarcutGem(11), ns.StarcutGem(11)); n = n + 1 end
            end
        end
    end
    return n
end
ns:OnFrameStyle(function() pcall(ns.StarcutGemFit) end)

-- (14.0, Starcut ideas 30-33) The diamond portrait's own settings. Its size, a share of what the frame's height
-- gives (starcutDiamond, 70 to 140%); how far its picture is zoomed in (starcutZoom, 100 to 150%), keeping the
-- face in the middle (a portrait's face sits a little above its centre, so the crop leans up as it closes in).
local function Pct(key, lo, hi)
    local v = tonumber(ns.db and ns.db[key]) or 100
    if v ~= v then v = 100 end
    return math.max(lo, math.min(hi, v)) / 100
end
function ns.StarcutDiamondShare() return Pct("starcutDiamond", 70, 140) end
function ns.StarcutZoom() return math.floor(Pct("starcutZoom", 100, 150) * 100 + 0.5) end
function ns.StarcutPictureCoords(zoom)
    zoom = math.max(100, math.min(150, tonumber(zoom) or 100))
    local half = 0.35 * 100 / zoom
    local cy = 0.5 - 0.06 * (zoom - 100) / 50
    return 0.5 - half, 0.5 + half, cy - half, cy + half
end
-- A player's race art (starcutRaceArt): the game's own race picture, by the race's file name and sex (2 male,
-- 3 female); nil for a race it has none for.
local RACE_ART = { Scourge = "undead", HighmountainTauren = "highmountain", LightforgedDraenei = "lightforged", ZandalariTroll = "zandalari",
                   KulTiran = "kultiran", DarkIronDwarf = "darkirondwarf", MagharOrc = "magharorc", EarthenDwarf = "earthen", VoidElf = "voidelf",
                   BloodElf = "bloodelf", NightElf = "nightelf", Nightborne = "nightborne", Mechagnome = "mechagnome", Dracthyr = "dracthyr" }
local RACE_HAS = { bloodelf = 1, darkirondwarf = 1, dracthyr = 1, draenei = 1, dwarf = 1, earthen = 1, gnome = 1, goblin = 1, highmountain = 1,
                   human = 1, kultiran = 1, lightforged = 1, magharorc = 1, mechagnome = 1, nightborne = 1, nightelf = 1, orc = 1, pandaren = 1,
                   tauren = 1, troll = 1, undead = 1, voidelf = 1, vulpera = 1, worgen = 1, zandalari = 1 }
function ns.StarcutRaceAtlas(race, sex)
    if type(race) ~= "string" or ns:IsSecret(race) or ns:IsSecret(sex) then return nil end
    local stem = RACE_ART[race] or race:lower()
    local kind = (sex == 2 and "male") or (sex == 3 and "female") or nil
    if not (RACE_HAS[stem] and kind) then return nil end
    return "raceicon128-" .. stem .. "-" .. kind
end
-- The theme's head and shoulders instead of a picture: when the unit is out of sight (the game would draw a
-- question mark) or the game could not draw one at all.
function ns.StarcutFallbackWanted(visible, drawn) return not (visible and drawn) end

-- The glows rest out of a fight (starcutIdleFade): down to this share, in a few steps unless motion is reduced.
ns.STARCUT_IDLE_GLOW = 0.4
local glowLevel, glowRun = 1, 0
function ns.StarcutIdleWant(on, fighting) return (on and not fighting) and ns.STARCUT_IDLE_GLOW or 1 end
local function Retint()
    if ns.StarcutRetint then pcall(ns.StarcutRetint) end
    for _, f in ipairs(ns.unitFrameList or {}) do              -- (the frames' own bars: health at a half, power a little more)
        if type(f) == "table" then
            local h, p = rawget(f, "health"), rawget(f, "power")
            if type(h) == "table" and rawget(h, "sc") then pcall(ns.StarcutTint, h, 0.5) end
            if type(p) == "table" and rawget(p, "sc") then pcall(ns.StarcutTint, p, 0.6) end
        end
    end
end
function ns.StarcutIdle(instant)
    local want = ns.StarcutIdleWant(ns.db and ns.db.starcutIdleFade, ns.StarcutFight())
    glowRun = glowRun + 1
    if want == glowLevel then return want end
    if instant or not ns.StarcutAnimated() then
        glowLevel = want
        ns.StarcutGlowShare(want)
        Retint()
        return want
    end
    local run, from, step = glowRun, glowLevel, 0
    local function Next()
        if run ~= glowRun then return end                        -- (a newer change took over)
        step = step + 1
        glowLevel = (step >= 5) and want or (from + (want - from) * step / 5)
        ns.StarcutGlowShare(glowLevel)
        Retint()
        if step < 5 then ns:After(0.06, Next) end
    end
    Next()
    return want
end

-- (14.0) The diamonds' switches (race art, badges, threat light, glow in the accent): the frames drawn again, now or
-- as the fight ends; the glows in the accent follow a new theme or accent.
function ns:ApplyStarcutDiamonds()
    Retint()
    if InCombatLockdown() then
        ns:AfterFight("Starcut diamonds", function() ns:ApplyStarcutDiamonds() end, true)
        return false
    end
    if ns.RefreshUnitFrames then ns:RefreshUnitFrames() end
    return true
end
ns:OnTheme(function() if ns.db and ns.db.starcutGlowAccent then Retint() end end)

-- A setting changed: everything Starcut is drawn again, at once, or as the fight ends when in one.
local drawnWith
function ns:ApplyStarcut()
    if InCombatLockdown() then
        ns:AfterFight("Starcut", function() ns:ApplyStarcut() end, true)
        return false
    end
    ns.StarcutIdle(true)
    local sig = ns.StarcutStrength() .. ":" .. ns.StarcutQuality()
    if drawnWith ~= sig then                                 -- (the rims' strength or the highlights: every painted color again)
        drawnWith = sig
        if ns.Repaint then pcall(ns.Repaint, ns) end
    end
    if ns.ApplyStarcutScope then pcall(ns.ApplyStarcutScope, ns) end
    ns:ApplyFrameStyle()
    return true
end

-- Presets: "SUBTLE", "NORMAL" or "ORNATE". Which one the sliders stand at now, or "CUSTOM".
function ns.StarcutPresetNow()
    for _, name in ipairs(ns.STARCUT_PRESET_ORDER) do
        local same = true
        for k, v in pairs(ns.STARCUT_PRESETS[name]) do
            if ns.StarcutClean(k, ns.db and ns.db[k]) ~= v then same = false end
        end
        if same then return name end
    end
    return "CUSTOM"
end
function ns:StarcutPreset(name)
    name = type(name) == "string" and name:upper() or ""
    if name == "CLASSIC" then name = "NORMAL" end
    local p = ns.STARCUT_PRESETS[name]
    if not p then return false end
    for k, v in pairs(p) do ns.db[k] = v end
    ns:ApplyStarcut()
    return true
end
-- Back to the theme's look: every Starcut setting as it comes. The frame style itself (Starcut or Classic) stays.
function ns:StarcutReset()
    for _, k in ipairs(ns.STARCUT_KEYS) do ns.db[k] = ns.defaults[k] end
    ns:ApplyStarcut()
    return true
end

-- The Starcut settings as one line of text, and a line taken back (read, never run; kept to what each may be).
local HEAD = "FGSC1:"
function ns:StarcutExport()
    local parts = {}
    for _, k in ipairs(ns.STARCUT_KEYS) do
        local v = ns.db[k]
        if v == nil then v = ns.defaults[k] end
        if type(v) == "boolean" then parts[#parts + 1] = k .. "=" .. (v and "1" or "0")
        elseif type(v) == "number" then parts[#parts + 1] = k .. "=" .. tostring(math.floor(v + 0.5))
        elseif type(v) == "string" and v:match("^[%w_]+$") then parts[#parts + 1] = k .. "=" .. v end
    end
    return HEAD .. table.concat(parts, ";")
end
function ns:StarcutParse(text)
    text = type(text) == "string" and text:gsub("^%s+", ""):gsub("%s+$", "") or ""
    if #text > 2000 or text:sub(1, #HEAD) ~= HEAD then return nil, "That is not a line of Starcut settings." end
    local allowed = {}
    for _, k in ipairs(ns.STARCUT_KEYS) do allowed[k] = true end
    local out, n = {}, 0
    for k, v in text:sub(#HEAD + 1):gmatch("([%w_]+)=([%w_]+)") do
        if allowed[k] and out[k] == nil then
            local value = v
            if type(ns.defaults[k]) == "boolean" then
                if v == "1" then value = true elseif v == "0" then value = false else value = nil end
            end
            value = ns.StarcutClean(k, value)
            if value ~= nil then out[k] = value; n = n + 1 end
        end
    end
    if n == 0 then return nil, "That line holds no settings." end
    return out, n
end
function ns:StarcutImport(text)
    local set, n = ns:StarcutParse(text)
    if not set then ns:Print(n); return false end
    for k, v in pairs(set) do ns.db[k] = v end
    ns:ApplyStarcut()
    ns:Print(ns:TrN(n, "%d Starcut setting taken.", "%d Starcut settings taken."), n)
    return n
end

-- Your own frame's look (text size, power bar, where the name and the health text sit) on every other frame.
local LOOK_FIELDS = { "font", "power", "name", "health" }
function ns:CopyFrameLook(from)
    from = from or "Player"
    if type(ns.db.ufDesign) ~= "table" then ns.db.ufDesign = {} end
    local src = type(ns.db.ufDesign[from]) == "table" and ns.db.ufDesign[from] or {}
    local n = 0
    for _, def in ipairs(ns.DESIGN_FRAMES or {}) do
        if def.key ~= from then
            local d = ns.db.ufDesign[def.key]
            if type(d) ~= "table" then d = {}; ns.db.ufDesign[def.key] = d end
            for _, field in ipairs(LOOK_FIELDS) do d[field] = src[field] end
            n = n + 1
        end
    end
    if ns.ApplyFrameDesign then pcall(ns.ApplyFrameDesign, ns) end
    return n
end

-- The check. Every listed picture is asked of the game: { names that did not load }, how many were asked.
function ns:StarcutTextureCheck()
    local missing = {}
    local tex = ns.hidden and ns.hidden.CreateTexture and ns.hidden:CreateTexture()
    if not tex then return missing, 0 end
    for _, name in ipairs(ns.STARCUT_TEXTURES) do
        local ok, loaded = pcall(tex.SetTexture, tex, ns.MEDIA .. "starcut\\" .. name)
        if not ok or loaded == false then missing[#missing + 1] = name end
    end
    pcall(tex.SetTexture, tex, nil)
    return missing, #ns.STARCUT_TEXTURES
end
-- How long drawing every Starcut piece again takes, in milliseconds (nil in a fight, or with no clock), and how
-- many bars, buttons and windows wear it.
function ns:StarcutSpeedCheck()
    local bars, buttons, windows = 0, 0, 0
    if ns.StarcutCounts then bars, buttons, windows = ns.StarcutCounts() end
    if InCombatLockdown() or type(debugprofilestop) ~= "function" then return nil, bars, buttons, windows end
    local ok, t0 = pcall(debugprofilestop)
    if not ok or type(t0) ~= "number" then return nil, bars, buttons, windows end
    ns:ApplyFrameStyle()
    local ok2, t1 = pcall(debugprofilestop)
    if not ok2 or type(t1) ~= "number" then return nil, bars, buttons, windows end
    return t1 - t0, bars, buttons, windows
end
-- The settings in a few words, in English (for the maintainer: the self-check and Report a problem).
function ns.StarcutSummary()
    local db = ns.db or {}
    local off = {}
    for _, k in ipairs({ "starcutBars", "starcutButtons", "starcutWindows", "starcutTips" }) do
        if db[k] == false then off[#off + 1] = k:sub(8):lower() end
    end
    return format("%s, %s, quality %s, worn %s, strength %d%%, stars %d%%, rim %d px, cut %d px, off: %s%s",
        (db.ufStyle == "CLASSIC") and "Classic frames" or "Starcut frames", db.starcutFramesOnly and "frames only" or "everywhere",
        tostring(db.starcutQuality or "HIGH"):lower(), tostring(db.starcutWhen or "ALWAYS"):lower(),
        math.floor(ns.StarcutStrength() * 100 + 0.5), ns.StarcutGem(100), ns.StarcutRimWidth(), ns.StarcutCut(),
        (#off > 0) and table.concat(off, ", ") or "nothing", db.starcutIdleFade and ", glows rest out of a fight" or "")
end
function ns:StarcutCheckLines()
    local missing, asked = ns:StarcutTextureCheck()
    local ms, bars, buttons, windows = ns:StarcutSpeedCheck()
    local out = {}
    if #missing == 0 then out[1] = format(ns:Tr("Starcut: all %d pictures are there."), asked)
    else out[1] = format(ns:Tr("Starcut: %d of %d pictures did not load: %s. Install the add-on again."), #missing, asked, table.concat(missing, ", ")) end
    if ms then out[2] = format(ns:Tr("Drawing Starcut again took %.1f ms (%d bars, %d buttons, %d windows)."), ms, bars, buttons, windows)
    else out[2] = format(ns:Tr("Starcut is on %d bars, %d buttons and %d windows. The drawing time is measured only out of a fight."), bars, buttons, windows) end
    if ms and ms > 50 and ns.StarcutQuality() > 1 then out[3] = ns:Tr("That is slow. Try /fgui starcut lite.") end
    return out, missing, ms
end

-- /fgui starcut
function ns:StarcutCommand(arg)
    local word, rest = (type(arg) == "string" and arg or ""):match("^%s*(%S*)%s*(.-)%s*$")
    word = (word or ""):lower()
    if word == "" then
        ns:ToggleConfig("frames:Starcut")
    elseif word == "subtle" or word == "classic" or word == "ornate" then
        ns:StarcutPreset(word)
        ns:Print("Starcut: the %s preset.", ns:Tr((word == "subtle" and "Subtle") or (word == "ornate" and "Ornate") or "Classic"))
    elseif word == "lite" then
        ns.db.starcutQuality = "LOW"
        ns:ApplyStarcut()
        ns:Print("Starcut lite: no glows, highlights or stars. /fgui starcut reset puts everything back.")
    elseif word == "reset" then
        ns:StarcutReset()
        ns:Print("Starcut is back to the theme's look.")
    elseif word == "copy" or word == "export" then
        ns:ShowCopyBox(ns:StarcutExport(), ns:Tr("Your Starcut settings in one line: Ctrl+C to copy. /fgui starcut paste and the line takes one back."))
    elseif word == "paste" or word == "import" then
        if rest ~= "" then ns:StarcutImport(rest) else ns:Print("Type /fgui starcut paste, a space, and then paste the line (Ctrl+V).") end
    elseif word == "check" then
        for _, line in ipairs((ns:StarcutCheckLines())) do ns:PrintRaw(line) end
    else
        ns:Print("Type /fgui starcut for its settings, or add subtle, classic, ornate, lite, reset, copy, paste or check.")
    end
end

-- Report a problem: the data line in English, the sentence translated.
if ns.AddReportSection then
    ns.AddReportSection("starcut", function()
        local missing, asked = ns:StarcutTextureCheck()
        return { "STARCUT", "  " .. ns.StarcutSummary(),
            "  pictures: " .. asked .. " listed, " .. ((#missing > 0) and ("NOT LOADING: " .. table.concat(missing, ", ")) or "all load"),
            "  " .. ns:Tr("Something about Starcut looks wrong? Say which frame, bar or window, and with which theme.") }
    end)
end

-- Starcut only in a fight or only out of one, and the glows that rest: both follow the start and end of a fight.
-- As a fight starts the game still lets frames change (the lock comes after this event), so the look is there
-- for the whole fight; if it does not, ns:ApplyFrameStyle waits for the end by itself.
function ns.StarcutFightChanged(fighting)
    local was = ns.StarcutFight()
    ns.StarcutFight(fighting)
    local when = ns.db and ns.db.starcutWhen
    local redraw = (when == "COMBAT" or when == "NOCOMBAT") and was ~= ns.StarcutFight()
    if redraw then ns:ApplyFrameStyle() end
    ns.StarcutIdle()
    return redraw
end
do
    local f = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD" }) do pcall(f.RegisterEvent, f, e) end
    f:SetScript("OnEvent", ns:Guard("Starcut events", function(_, event)
        if not ns.db then return end
        if event == "PLAYER_ENTERING_WORLD" then
            ns.StarcutFightChanged(InCombatLockdown() and true or false)
            if ns.StarcutGem(100) ~= 100 then pcall(ns.StarcutGemFit) end
        else
            ns.StarcutFightChanged(event == "PLAYER_REGEN_DISABLED")
        end
    end))
end
