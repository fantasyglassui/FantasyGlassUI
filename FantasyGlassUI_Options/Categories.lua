-- Part of Fantasy Glass UI, kept in a second folder that the game loads only when it is needed (the
-- first time the options, the setup or the self-check is asked for). The main add-on shares its
-- table as the global FantasyGlassUI; everything here hangs off that.
local ns = _G.FantasyGlassUI
if type(ns) ~= "table" then return end

-- Where every setting lives (12.0). The settings window lists these categories down its left side,
-- and under the one that is open, its sections. A section shows:
--   rows    switches and sliders, one to a line with what each does: a key of ns.featureGroups is a
--           feature's switch; any other name is one of ns.settingRows below
--   blocks  the larger pieces under them: a slice of one of the pages the window builds (from one
--           heading to another), a set of frame or bar designers to choose between, one of your
--           lists or rules, or a few boxes of their own
-- simple = true: shown in simple settings even with none of the everyday switches in it.

-- Settings that are not a feature's switch: a box, a slider, a button that steps through choices or
-- does something. Each says what it does (shown under its name and, in full, on pointing at it).
local function After(name) return function() if ns[name] then pcall(ns[name], ns) end end end
local function Settle(name)                                  -- (applied once the slider stops: these redraw everything)
    local waiting = 0
    return function()
        waiting = waiting + 1
        local mine = waiting
        ns:After(0.6, function() if waiting == mine and ns[name] then pcall(ns[name], ns) end end)
    end
end
local function Volume()
    local Get = (C_CVar and C_CVar.GetCVar) or GetCVar
    local ok, v = pcall(Get, "Sound_MasterVolume")
    return math.floor(((ok and tonumber(v)) or 1) * 100 + 0.5)
end
-- (14.0) Starcut's rows: a change is drawn at once (after the fight, in one), and the rows beside it follow
-- (a preset moves the sliders, a slider changes which preset it is).
local STARCUT_ROWS = { "starcutDesign", "starcutDesignReset", "starcutLegacy", "starcutPreset", "starcutStrength", "starcutGem", "starcutRim", "starcutCut", "starcutDiamond", "starcutZoom", "starcutOutline", "starcutEdge", "starcutQuality", "starcutMotionSpeed", "starcutWhen", "starcutIdleFade",
                       "starcutBars", "starcutButtons", "starcutWindows", "starcutTips",
                       "starcutPlayer", "starcutTarget", "starcutParty", "starcutRaid", "starcutPlates", "starcutWindowList",   -- (14.0: per frame, per window)
                       "starcutCopyLook", "starcutShare", "starcutPaste", "starcutCheck", "starcutReset", "starcutHelp", "starcutLoginTip" }
local function StarcutRows()
    local page = ns.featuresPage
    for _, name in ipairs(STARCUT_ROWS) do
        local row = page and page.rows and page.rows[name]
        if row then
            if row.switch then row.switch:SetChecked(ns.db[name]) end
            if row.Sync and row:IsShown() then pcall(row.Sync) end
        end
    end
    local row = page and page.rows and page.rows.starcutFramesOnly
    if row and row.switch then row.switch:SetChecked(ns.db.starcutFramesOnly) end
end
ns.SyncStarcutRows = StarcutRows
local function Starcut() if ns.ApplyStarcut then pcall(ns.ApplyStarcut, ns) end; StarcutRows() end
local function StarcutSlider(key, label, desc)
    local r = ns.STARCUT_RANGE and ns.STARCUT_RANGE[key] or { 0, 100, 1 }
    return { kind = "slider", label = label, min = r[1], max = r[2], step = r[3], default = ns.defaults[key], apply = Starcut, desc = desc }
end
ns.settingRows = {
    -- switches that take effect at once
    smoothBars    = { kind = "check", label = "Bars glide to their new value", desc = "Health and power bars slide to a new value instead of jumping." },
    fades         = { kind = "check", label = "Windows fade in and out, alerts pop", desc = "Windows fade in as they open and out when closed with their X, and alerts pop up instead of appearing." },
    hitFlash      = { kind = "check", label = "Flash on critical hits and heals", desc = "Your frame flashes for a moment on a critical hit or heal." },
    idleFade      = { kind = "check", label = "Dim my frame when idle", desc = "Your own frame fades out while you are at full health and out of combat." },
    imbueCombatOnly = { kind = "check", label = "Imbue reminder only in combat", desc = "The weapon imbue reminder shows only while you fight." },
    combatFocus   = { kind = "check", label = "Dim tracker and info bar in fights", desc = "The quest tracker and the info bar fade back while you fight." },
    tooltipCursor = { kind = "check", label = "Tooltips follow the mouse", desc = "Tooltips sit by the mouse pointer instead of in the corner." },
    emblemAnim    = { kind = "check", label = "Animated class emblems", desc = "The class emblems on portraits shimmer gently." },
    -- sliders
    ufW       = { kind = "slider", label = "Player / Target width", min = 160, max = 340, step = 4, apply = After("ResizeUnitFrames"), desc = "How wide the player and target frames are." },
    ufH       = { kind = "slider", label = "Player / Target height", min = 32, max = 72, step = 2, apply = After("ResizeUnitFrames"), desc = "How tall the player and target frames are." },
    partyW    = { kind = "slider", label = "Party width", min = 120, max = 260, step = 4, apply = After("ResizeUnitFrames"), desc = "How wide each party frame is." },
    partyH    = { kind = "slider", label = "Party height", min = 24, max = 56, step = 2, apply = After("ResizeUnitFrames"), desc = "How tall each party frame is." },
    barScale  = { kind = "slider", label = "Action bar size %", min = 70, max = 140, step = 5, apply = After("ApplyBarScale"), desc = "The size of every action bar. Each bar can be sized again on its own, below." },
    chatBg    = { kind = "slider", label = "Chat background %", min = 0, max = 80, step = 5, apply = After("ApplyChatBackground"), desc = "How dark the chat background is. 0 is none." },
    bubbleFont = { kind = "slider", label = "Chat bubble text size", min = 9, max = 20, step = 1, desc = "The size of the text in chat bubbles." },
    bubbleMax = { kind = "slider", label = "Most chat bubbles at once", min = 0, max = 10, step = 1, desc = "How many chat bubbles show at the same time; the newest stay. 0 is no limit." },
    bubbleStyle = { kind = "cycle", label = "Chat bubble look", choices = { "theme", "GLASS", "FANTASY", "CELESTIAL" }, default = "theme",
                    apply = function() if ns.BubbleWake then ns.BubbleWake() end end,
                    names = { theme = "As the theme", GLASS = "Glass", FANTASY = "Fantasy", CELESTIAL = "Celestial" },
                    desc = "The shape chat bubbles are drawn in: Glass, Fantasy or Celestial, apart from the rest of the UI. Their colors stay your theme's." },
    groupLowSoundPick = { kind = "cycle", label = "Group low health sound", choices = { "cue", "warning", "bell", "theme" }, default = "cue",     -- (15.5)
                          apply = function() if ns.PlayGroupLowSound then ns.PlayGroupLowSound() end end,
                          names = { cue = "Low health cue", warning = "Raid warning", bell = "Bell", theme = "The theme's warning" },
                          desc = "The sound \"A sound when a group member runs low\" plays. Choosing one plays it." },
    bagSortBy = { kind = "cycle", label = "Bags: order in each section", choices = { "quality", "worth", "vendor" }, default = "quality",     -- (14.5)
                  apply = After("RefreshBagWindow"),
                  names = { quality = "By quality", worth = "Dearest first", vendor = "Dearest at a vendor" },
                  desc = "The order of the items inside each section of the bag window: by quality, the dearest stack first (the better of the auction house and a vendor), or the dearest at a vendor." },
    bagLayout15 = { kind = "cycle", label = "Bags: layout", choices = { "sections", "type", "age" }, default = "sections",     -- (15.5)
                  apply = After("RefreshBagWindow"),
                  names = { sections = "My sections", type = "By kind", age = "By when it came" },
                  desc = "How the bag window groups your items: your sections and rules as before, by kind only (gear, consumables, trade goods...; your own Alt-click categories still win), or by when each item came into your bags or its count last changed (today, this week, this month, older). By when it came needs Remember bags & bank." },
    bubbleAlpha = { kind = "slider", label = "Chat bubble background %", min = 20, max = 100, step = 5, desc = "How solid the pane behind a chat bubble's words is. The rim and the words stay as they are." },
    starcutMotionSpeed = { kind = "slider", label = "Starcut animation speed %", min = 50, max = 200, step = 25, default = 100, apply = After("StarcutFacetTick"),
                           desc = "How fast the Starcut animations play. 100 is as they came, 200 twice as fast, 50 half as fast." },     -- (14.0)
    infobarBg = { kind = "slider", label = "Info bar background %", min = 0, max = 100, step = 5, apply = After("ApplyInfoBarBg"), desc = "How dark the info bar's background is. 0 is none." },
    panelAlpha = { kind = "slider", label = "HUD panel opacity %", min = 40, max = 100, step = 2, apply = After("Retheme"), desc = "How solid the panels on your screen are: unit frames, bars, minimap." },
    windowAlpha = { kind = "slider", label = "Window opacity %", min = 60, max = 100, step = 1, apply = After("Retheme"), desc = "How solid windows are: bags, these settings, lists." },
    uiScale   = { kind = "slider", label = "Interface size %", min = 50, max = 150, step = 5, apply = Settle("ApplyPixelScale"), desc = "The size of the whole interface, as a share of the game's own scale. 100 is as it came. Takes effect when you let go." },
    fontScale = { kind = "slider", label = "Text size %", min = 70, max = 200, step = 5, apply = Settle("Retheme"), desc = "The size of all the add-on's lettering. 100 is as it came. Takes effect when you let go." },
    executePct = { kind = "slider", label = "Execute line at %", min = 5, max = 50, step = 5, default = 20,
                   apply = function() if ns.executeTest then pcall(ns.executeTest.Place) end end, desc = "Where the execute line sits on the target's health bar." },
    mapSize   = { kind = "slider", label = "Smaller world map %", min = 40, max = 100, step = 5, default = 75,
                  apply = function() if ns.smallMapTest then pcall(ns.smallMapTest.Apply) end end, desc = "How big the smaller world map is." },
    volume    = { kind = "slider", label = "Master volume %", min = 0, max = 100, step = 5, get = Volume,
                  set = function(v) local Set = (C_CVar and C_CVar.SetCVar) or SetCVar; if type(Set) == "function" then pcall(Set, "Sound_MasterVolume", tostring(v / 100)) end end,
                  desc = "The game's master volume, without opening its sound settings." },
    -- accessibility (12.1)
    colorblind    = { kind = "check", label = "Color-blind safe colors", apply = After("Retheme"),
                      desc = "Good and bad are shown in colors chosen for your kind of color vision (below), debuffs get a letter, item quality gets dots, and threat gets a mark." },
    colorVision   = { kind = "cycle", label = "Color vision", choices = { "redgreen", "blueyellow", "none" }, default = "redgreen", apply = After("Retheme"),
                      names = { redgreen = "Red-green", blueyellow = "Blue-yellow", none = "No color" },
                      desc = "Red-green: the most common, blue and orange. Blue-yellow: teal, pink and red. No color: brightness and marks only." },
    starcutOutline = { kind = "cycle", label = "Starcut window outline", choices = { "SINGLE", "HAIRLINE", "DOUBLE" }, default = "HAIRLINE", apply = After("ApplyStarcutWindows"),
                       names = { SINGLE = "Single", HAIRLINE = "Accent hairline", DOUBLE = "Double" },
                       desc = "The line inside the rim of Starcut windows, menus and cards: none, a thin hairline in your accent, or a second line in the rim's color." },     -- (14.0)
    readableFont  = { kind = "cycle", label = "Readable lettering", choices = { "off", "READABLE", "DYSLEXIC" },
                      names = { off = "As chosen", READABLE = "Readable", DYSLEXIC = "Dyslexia-friendly" },
                      get = function() return ns:ReadableFont() end, set = function(v) ns:SetReadableFont(v) end,
                      desc = "Readable: Atkinson Hyperlegible, made for low vision. Dyslexia-friendly: OpenDyslexic, with weighted letters that are hard to flip. Western European letters only." },
    textOutline   = { kind = "cycle", label = "Outline round letters", choices = { "normal", "thin", "thick" }, default = "normal", apply = After("Retheme"),
                      names = { normal = "As the lettering has it", thin = "Thin", thick = "Thick" },
                      desc = "A dark outline round every letter, so text stands out from what is behind it." },
    textBands     = { kind = "check", label = "Dark band behind messages", desc = "Messages in the middle of the screen sit on a dark band, so they read over anything." },
    targetOutline = { kind = "slider", label = "Outline round my target (pixels)", min = 0, max = 8, step = 1,
                      desc = "A thick ring round your target's nameplate, so it stands out in a crowd. 0 is off. Shows on the next target you pick." },
    reduceMotion  = { kind = "check", label = "Reduce motion", apply = After("Retheme"), desc = "No fades, pulses, gliding bars or camera drift: things appear and change at once." },
    safeFlash     = { kind = "check", label = "Safe flashing", apply = After("ApplySafeFlash"),
                      desc = "Nothing flashes more than three times a second, flashes are gentle, pulsing warnings hold still, and the game's red low-health flash is off where this client allows it." },
    calmMode      = { kind = "check", label = "Calm mode", desc = "One notification at a time, held for fifteen seconds and put away with a click; messages stay up longer; captions wait their turn." },
    bigControls   = { kind = "check", label = "Bigger controls in the settings", desc = "Larger switches and lines in this window, and \"click twice\" buttons wait ten seconds for the second click." },
    keyNav        = { kind = "check", label = "Move through the settings with the keyboard",
                      desc = "Tab or the arrow keys go from setting to setting, Space or Enter switches one, Left and Right move a slider, Page Up and Page Down change section. While this window is open, those keys do nothing else." },
    readNow       = { kind = "button", label = "Read aloud now", run = function() ns:ReadAloud() end,
                      desc = "Reads what is under the mouse, the quest you are reading, or the last whisper. Give it a key in the game's Key Bindings (AddOns, Fantasy Glass UI), or type /fgui read." },
    spokenAlerts  = { kind = "button", label = "Spoken alerts", run = function() ns:ToggleConfig("combat:Alerts and warnings") end,
                      desc = "Ready checks, whispers, missing buffs and your own alerts said aloud. They are with the other alerts, in Combat." },
    -- accessibility (12.2)
    highContrast  = { kind = "button", label = "Use the high-contrast theme", run = function() ns:UseHighContrast() end,
                      desc = "Pure black panels, white lettering and the strongest rims, in the family you use: glass, fantasy or celestial." },
    accentFrom    = { kind = "cycle", label = "Accent from", choices = { "theme", "gear", "mount" }, default = "theme", apply = After("ApplyAccentFrom"),
                      names = { theme = "The theme", gear = "My best item", mount = "My mount" },
                      desc = "The theme: its own accent. My best item: the quality color of your best equipped item (green, blue, purple, orange). My mount: a color its name says (Swift Blue Raptor, Black Stallion) while you ride; on foot the theme's own." },
    seasonalThemes = { kind = "check", label = "Holiday themes by date", apply = After("ApplySeasonalThemes"),
                      desc = "During Winter Veil, Love is in the Air, the Lunar Festival, Midsummer, Brewfest and Hallow's End the add-on wears that holiday's theme, and afterwards the one you had. Darkmoon Faire's is in the Seasonal list to pick yourself." },
    yearSeasonThemes = { kind = "check", label = "Season themes by date", apply = After("ApplySeasonalThemes"),      -- (15.0, idea 120)
                      desc = "Between the holidays the add-on wears the theme of the season: First Snow in winter (December to February), Budding Grove in spring, Short Night in summer and Leaf Fall in autumn, and afterwards the one you had. A holiday's theme comes first, and theme rules wait while it is on. In another family than yours, the game's own windows finish changing after a /reload." },
    -- (14.0, ideas 29 and 45) the theme in use: its own brightness, and kept for this character only
    themeBright   = { kind = "slider", label = "This theme's brightness %", min = 70, max = 130, step = 5, default = 100,
                      get = function() return ns.ThemeBrightness and ns.ThemeBrightness() or 100 end,
                      set = function(v) if ns.SetThemeBrightness then ns.SetThemeBrightness(v) end end, apply = Settle("Retheme"),
                      desc = "Lighter or darker panels for the theme in use; each theme keeps its own. The words keep their color. 100 is the theme as made." },
    themeForChar  = { kind = "button", label = "Keep this theme for this character", run = function() ns:ThemeCommand("char") end,
                      desc = "This character keeps the theme in use as its own, even when it shares a profile with others. Click again to wear the profile's theme. Also /fgui theme char." },
    -- (14.0) theme rules (ThemeRules.lua); the rules themselves are listed under these, from the Look page
    themeRules     = { kind = "check", label = "Theme rules", apply = After("ApplyThemeRules"),
                      desc = "Wears another theme by itself when one of your rules holds: at night or by day by the game's clock, while resting, in a battleground, dungeon or raid, in one specialization or zone, for a minute after a level up, or a different theme every day. The first rule that holds wins, and your own theme comes back when none does. Never during a fight. Also /fgui themerules." },
    themeNightFrom = { kind = "slider", label = "Night begins at (hour)", min = 0, max = 23, step = 1, default = 20, apply = After("ApplyThemeRules"),
                      desc = "The hour, by the game's clock, from which the rule \"At night\" holds." },
    themeNightTo   = { kind = "slider", label = "Night ends at (hour)", min = 0, max = 23, step = 1, default = 6, apply = After("ApplyThemeRules"),
                      desc = "The hour, by the game's clock, from which the rule \"By day\" holds." },
    themeDayMood   = { kind = "cycle", label = "Theme of the day's mood", choices = { "any", "calm", "cosy", "bold" }, default = "any", apply = After("ApplyThemeRules"),
                      names = { any = "Any", calm = "Calm", cosy = "Cosy", bold = "Bold" },
                      desc = "Which themes of your family take turns as the theme of the day. Calm: blues, greens and greys. Cosy: golds and oranges. Bold: reds, violets and pinks." },
    soundPack     = { kind = "check", label = "Theme sounds", apply = function() if ns.db.soundPack then ns.UISound("IG_MAINMENU_OPEN") end end,
                      desc = "Clicks, and windows opening and closing, in sounds made for your theme's family: glass chimes, a soft thud and bell for Fantasy, starlit bells for Celestial. They follow the game's effects volume." },
    -- (14.5, idea 201) the game gives an add-on's sound no volume of its own: the channel's slider is the pack's volume
    soundPackChannel = { kind = "cycle", label = "Theme sounds' volume", choices = { "SFX", "Ambience", "Dialog", "Master" }, default = "SFX",
                      names = { SFX = "With sound effects", Ambience = "With ambience", Dialog = "With dialog", Master = "With the master volume" },
                      apply = function() if ns.db.soundPack then ns.UISound("IG_MAINMENU_OPEN") end end,
                      desc = "Which of the game's volume sliders the theme sounds follow. The game gives an add-on's sounds no volume of their own, so choose Ambience or Dialog and that slider in the game's sound settings sets how loud they are, apart from your sound effects." },
    -- (14.5, idea 205) every setting that is not as the add-on comes, in one list
    settingsChanged = { kind = "button", label = "What changed?", run = function() if ns.optUI and ns.optUI.ShowChanged then ns.optUI.ShowChanged() end end,
                      desc = "Lists every setting in this profile that is not as Fantasy Glass UI comes, with how it is now and how it came. Your lists, rules, designs and places are not counted." },
    streamerMode  = { kind = "check", label = "Streamer mode", apply = After("ApplyStreamer"),
                      desc = "For streaming: your name on your frame and over your head, your gold, whispers and the trade and general channels are hidden. Party, raid, guild and say stay. Also /fgui streamer." },
    contrastArrow = { kind = "check", label = "High-contrast arrow and route", apply = function() if ns.ContrastArrow then ns.ContrastArrow() end; if ns.PlannerMapRecolor then pcall(ns.PlannerMapRecolor) end end,
                      desc = "The waypoint and guide arrow in bright yellow with a black edge, on a darker band, and the route on the map as a thick yellow line." },
    speakDirections = { kind = "check", label = "Say directions aloud",
                      desc = "The arrow's way is spoken: \"Turn left, 120 yards\", when the way changes and every 100 yards, and \"You have arrived.\" Uses the game's text to speech." },
    largerText    = { kind = "check", label = "Larger text", apply = After("ApplyLargerText"),
                      desc = "All of the add-on's lettering at 125% in one go. Off puts back the size you had. For finer steps, use Text size % on the Look tab." },
    stillSky      = { kind = "check", label = "Still sky", desc = "The celestial sky keeps its stars but holds still: no twinkling, no breathing light, no shooting stars. Everything else moves as usual." },
    tooltipDelay  = { kind = "slider", label = "Wait before a tooltip shows (ms)", min = 0, max = 2000, step = 250, default = 0,
                      desc = "How long the mouse must rest on something before its tooltip shows, so sweeping across the screen does not throw one up after another. 0 shows them at once." },
    -- accessibility (15.0, ideas 142-155: AccessSech15.lua)
    tooltipLinger = { kind = "slider", label = "Keep a tooltip's words after it goes (ms)", min = 0, max = 3000, step = 250, default = 0,
                      desc = "When a tooltip goes, its words stay where it was for this long, so there is time to finish reading them. The next tooltip puts them away. 0 lets a tooltip go at once, as the game does." },
    motionPreset  = { kind = "cycle", label = "Motion", choices = { "FULL", "GENTLE", "NONE" }, default = "FULL", apply = After("ApplyMotionPreset"),
                      names = { FULL = "Full", GENTLE = "Gentle", NONE = "None" },
                      desc = "Every animation at once. Full: everything moves as it came. Gentle: fades and slides stay, flashes are soft and few, Starcut's animations play at half speed, and the glints, the moving sky and the popping chat bubbles are still. None: nothing moves at all. The switches below still change one thing at a time." },
    combatCuesHear = { kind = "button", label = "Hear the combat sounds", run = function() if ns.HearCombatCues then ns:HearCombatCues() end end,
                      desc = "Plays the three combat sounds one after another: low health, aggro, then a cast you can interrupt." },
    -- accessibility (14.5)
    largerTextSize = { kind = "cycle", label = "Larger text size", choices = { 125, 150, 175, 200 }, default = 125, apply = After("ApplyLargerText"),
                      names = { [125] = "125%", [150] = "150%", [175] = "175%", [200] = "200%" },
                      desc = "How large Larger text makes the add-on's lettering, up to twice its size. Past 150% the lists reflow: a line too long for its row takes a second line instead of being cut, and the guide window grows wider." },     -- (15.0, idea 144)
    colorVisionShow = { kind = "button", label = "Show the color vision modes side by side", run = function() ns:ShowColorVisions() end,
                      desc = "Good, caution and bad in the usual colors and in each color vision mode, one line each. Click a line to use that mode." },
    speakVoice    = { kind = "button", label = "Next reading voice", run = function() ns:NextVoice() end,
                      detail = function() local v = ns.PickVoice(ns.TtsVoices(), ns.db.speakVoice); return v and (ns:Tr("Now:") .. " " .. v.name) or nil end,
                      desc = "Where the game has more than one text-to-speech voice, each click takes the next and says a line in it. Reading aloud, spoken alerts and directions use it." },
    speakRate     = { kind = "slider", label = "Reading voice speed", min = -10, max = 10, step = 1, default = 0,      -- (15.5, idea 163)
                      desc = "How fast the game's text-to-speech voice reads, for everything the add-on says: reading aloud, spoken alerts, directions and the guide. 0 is as the game has it; -10 slowest, 10 fastest." },
    speakVolume   = { kind = "slider", label = "Reading voice volume %", min = 0, max = 100, step = 5, default = 100,     -- (15.5, idea 163)
                      desc = "How loud the reading voice is, for everything the add-on says." },
    speakTry      = { kind = "button", label = "Try the voice", run = function() if not ns:Speak(ns:Tr("Fantasy Glass UI is speaking.")) then ns:Print("Nothing was said: %s", ns:Tr(ns.speakState or "spoken alerts are not available")) end end,     -- (15.5)
                      desc = "Says a line with the voice, speed and volume chosen here. The game's own text to speech must be on (Options, Accessibility, Text to Speech)." },
    colorCheckThemes = { kind = "button", label = "Check every theme for color vision", run = function() ns:ShowColorCheck() end,     -- (15.5, idea 179)
                      desc = "Every theme as red-weak, green-weak and blue-weak eyes see it: whether its accent still stands out from the panel and its words still read. Click a theme there to put it on." },
    simpleMode    = { kind = "button", label = "Simple mode", run = function() ns:WantCommand("simple") end,     -- (15.5, idea 169)
                      desc = "A small set of features for a new or younger player: the guide, the quest helpers and clear frames stay; meters, timers, gold tools and extra notices go. /fgui want back puts them all as they were." },
    calmScreen    = { kind = "button", label = "Calm screen", run = function() ns:CalmScreen() end,
                      desc = "Every animation and glow off in one click: reduce motion, safe flashing, a still sky, still emblems, no glints, frost or Starcut motion, no popping chat bubbles. Click again to put back what you had." },
    screenReader  = { kind = "check", label = "Screen reader mode",      -- (15.0)
                      desc = "Every Fantasy Glass UI window is read aloud as the keys move through it: its title and how many rows it has as it opens, then each line or button with how it is set and where it is. Turns on the keyboard in the settings and in windows, and their speech. Uses the game's text to speech with your reading voice and speed; in a fight only short lines are said." },
    coach         = { kind = "check", label = "First-week tips",      -- (15.0)
                      desc = "Over your first five sessions, a small card now and then with one tip about something you have not tried yet: the route planner, the gold window, the bags, Starcut, /fgui ask, Report a problem. Never in a fight, at most three a session, each tip once. \"No more tips\" on the card turns it off." },
    keyNavSay     = { kind = "check", label = "Say each setting as the keys reach it",
                      desc = "With the keyboard moving through the settings, each line is read aloud as you reach it: its name, and on or off, or its value. Uses the game's text to speech." },
    bigHitAreas   = { kind = "check", label = "Bigger hit areas for small buttons", apply = After("ApplyHitAreas"),
                      desc = "The add-on's small buttons (the X that closes a window, small arrows and icons) take a click from a little way round them, so they are easier to hit." },
    holdConfirm   = { kind = "check", label = "Hold to confirm",
                      desc = "Buttons that delete or reset ask you to hold the mouse button down for a second instead of clicking twice. From the keyboard, Space or Enter twice still works." },
    accessCheck   = { kind = "button", label = "Check my accessibility settings", run = function() ns:AccessCheck() end,
                      desc = "Lists settings that may help, from how the game and the add-on are set now: the game's colorblind mode or text to speech, small lettering, and more. Also /fgui support access." },
    lightPreset   = { kind = "button", label = "Light preset for older machines", run = function() ns:LightPreset() end,
                      desc = "The heaviest decoration off in one click: Starcut motion, gems and ornaments, frost and glints, the moving sky and emblems, bubble portraits and gliding bars. Click again to put it back." },
    startupBudget = { kind = "slider", label = "Startup budget per feature (ms)", min = 0, max = 30, step = 1,      -- (15.0)
                      desc = "A feature that took longer than this to start at your last login starts a few seconds after the loading screen instead, so you are in the game sooner. Frames, action bars, key bindings and what must be ready at once always start at login. 0 starts everything at login. /fgui perf startup lists the times." },
    autoCompact   = { kind = "check", label = "Summarize old daily records",
                      desc = "When a character's daily history is full, its oldest week is summarized into the weekly archive instead of being dropped, once a day. /fgui data compact undo CONFIRM undoes the last one." },
    readDialog    = { kind = "check", label = "Read talk and quests aloud",
                      desc = "What an NPC says (and the choices), a quest's text and a book or letter are read as soon as they open, and the reading stops when you close them." },
    readHover     = { kind = "check", label = "Read what I point at",
                      desc = "When the mouse rests on something for half a second, its tooltip is read aloud. The game's own screen narrator only works before you log in." },
    windowKeys    = { kind = "check", label = "Move through the game's windows with the keyboard",
                      desc = "With an NPC's talk, a quest, a vendor, the mailbox, loot, a trainer, a flight master or a question box open: Tab or Down goes to the next thing to press, Shift+Tab or Up to the one before, Enter or Space presses it. A ring shows where you are. Never while you type, and not in a fight." },
    windowKeysSay = { kind = "check", label = "Say each choice as I reach it", desc = "With the keyboard in the game's windows: each button is said aloud as the ring reaches it, with where it is in the list." },
    keysLeft      = { kind = "button", label = "Keys for the left hand only", run = function() ns:UseKeyPreset("left") end,
                      desc = "Moving on W, A, S and D, strafing on Q and E, jumping on Space, the first twelve action buttons on 1 to 5 and the keys round them, Tab to target and F to interact. The keys these take are noted, to be put back." },
    keysNumpad    = { kind = "button", label = "Keys for the number pad only", run = function() ns:UseKeyPreset("numpad") end,
                      desc = "Everything on the number pad, for the right hand: 8, 5, 4 and 6 move and turn, 7 and 9 strafe, 0 jumps, 1, 2, 3, / , * and - are the first six action buttons, + targets and . interacts." },
    keysBack      = { kind = "button", label = "Put my keys back", run = function() ns:RestoreKeys() end,
                      desc = "Every key a one-hand set took goes back to what it did before." },
    accessCopy    = { kind = "button", label = "Copy my accessibility settings", run = function() ns:AccessCommand("copy") end,
                      desc = "All of these settings in one line of text, to keep or give to someone." },
    accessPaste   = { kind = "button", label = "Paste accessibility settings", run = function() ns:ShowAccessPaste() end,
                      desc = "Takes a line someone gave you and sets everything in it at once." },
    -- crash reports (13.5, Crashes.lua): turning the switch off with reports kept asks first, so the switch reads on until then
    crashReports  = { kind = "check", label = "Keep crash reports",
                      desc = "Each error in Fantasy Glass UI is kept on your computer, at most 30, so Report a problem can include them. Names are removed wherever the add-on can find them. Look over the report before you share it. Nothing is sent by itself. Turning it off clears them, after you confirm.",
                      apply = function(v)
                          -- (Reset this page and Undo turn it off as asked, keeping the reports: only a click asks first)
                          if not v and ns.optUI and ns.optUI.applying == "reset" then ns.db.crashReports = false; return end
                          if ns.CrashSwitch and not ns:CrashSwitch(v) and ns.optUI and ns.optUI.RefreshAll then ns.optUI.RefreshAll() end
                      end },
    crashShow     = { kind = "button", label = "Show crash reports", run = function() ns:CrashCommand("") end,
                      desc = "The crash reports kept, a code to copy them all, and a way to clear them. Also /fgui crashes." },
    -- (14.5, SafetyNet.lua) a count kept on this computer only
    crashFreeCount = { kind = "check", label = "Count error-free sessions",
                      desc = "Counts, on this computer only, how many of your sessions (from login to logout or reload) had no error in Fantasy Glass UI. /fgui support status shows it. Nothing is sent. Turning it off forgets the count." },
    -- (15.0, Reliability15.lua) a memory budget for each part
    memoryBudgetWarn = { kind = "check", label = "Warn when a part uses too much memory",
                      desc = "Once a session, a line in chat when a part of the add-on (the core, the settings window, the route planner, the gold advisor or the translations) grows to three times the memory it held once loaded, which points to a leak. Read every five minutes, never in a fight. /fgui perf memory lists each part against its budget." },
    -- (15.5, Reliability155.lua) help and problems: buttons only
    stopLogShow   = { kind = "button", label = "Parts switched off this week", run = function() ns:ShowStopLog() end,
                      desc = "Which parts of the add-on stopped themselves after errors, or could not start, in the last seven days, and why. Kept on this computer only. Also /fgui stopped." },
    feedbackForm  = { kind = "button", label = "Feedback for Discord", run = function() ns:ShowFeedback() end,
                      desc = "A short form to copy: your version, game build, language and look, and three questions to answer. Post it on our Discord. Never your character's name. Also /fgui feedback." },
    knownIssuesShow = { kind = "button", label = "Known issues in this version", run = function() ns:ShowKnownIssues() end,
                      desc = "The problems we knew about when this version was made, each with its way round it. The website's Known issues page has the live list. Also /fgui issues." },
    -- (16.0, Packs16.lua, Doctor16.lua and Settings16.lua) packs, the doctor, the saved-data watch and the settings
    packsShow     = { kind = "button", label = "Packs: what is installed", run = function() if ns.ShowPacks16 then ns:ShowPacks16() end end,
                      desc = "Planner, Gold, Analytics and Workbench: which are installed, their versions, what each adds, a link to copy for the missing ones, and a way to switch one off from the next login. Also /fgui packs." },
    packStartupShow = { kind = "button", label = "Login time by pack", run = function() if ns.ShowPackStartup16 then ns:ShowPackStartup16() end end,
                      desc = "How long the core and each pack took to start this session, and the memory each holds. Also /fgui perf packs." },
    doctorRun     = { kind = "button", label = "Run the doctor", run = function() if ns.Doctor16 then ns:Doctor16() end end,
                      desc = "Runs the self-check, the version check and the conflict check, and says in chat what to fix, the most pressing first. Nothing is changed. Also /fgui doctor." },
    dataSizeLimit16 = { kind = "slider", label = "Saved data watch: size (MB)", min = 1, max = 50, step = 1, default = 5,
                      desc = "The size one part of the saved data may reach before the saved-data watch says so." },
    compareDefaults = { kind = "button", label = "Settings not as they came", run = function() if ns.ShowCompareDefaults16 then ns:ShowCompareDefaults16() end end,
                      desc = "Lists only the settings you have changed, each with how it comes, and resets just the one you click twice. Also /fgui changed." },
    setupKeepLook = { kind = "button", label = "Setup again, keep my look", run = function() if ns.SetupKeepLook16 then ns:SetupKeepLook16() end end,
                      desc = "Opens the setup again for your role, what you enjoy and your layout, and skips Your look: your theme, accent and lettering stay as they are. Also /fgui setup layout." },
    settingsShortTree16 = { kind = "check", label = "Shorter settings list",
                      apply = function() if ns.optUI and ns.optUI.DrawSidebar then pcall(ns.optUI.DrawSidebar) end end,
                      desc = "In All options, the sections few people open (your own theme, theme rules, class colors, done for you and a few more) wait under More at the end of the list. The search still finds everything." },
    -- buttons that step through choices, or do something
    raidSort  = { kind = "cycle", label = "Raid frames ordered by", choices = { "group", "role", "name" }, default = "group", apply = After("ApplyRaidSort"),
                  desc = "Click for the next order: by group, by role, or by name." },
    sharedFont = { kind = "media", label = "Font", media = "font", desc = "A font another add-on brings (LibSharedMedia). Click to step through them, right-click to step back. /reload shows it everywhere." },
    sharedBar  = { kind = "media", label = "Bar texture", media = "statusbar", desc = "A bar texture another add-on brings (LibSharedMedia). Click to step through them, right-click to step back." },
    infoPieces = { kind = "button", label = "Info bar pieces", run = function(self) ns:ToggleInfoBarPieces(self) end, desc = "Choose what the info bar shows, and in what order." },
    -- Starcut (14.0)
    starcutDesign = { kind="cycle", label="Starcut design", choices=ns.STARCUT_DESIGN_ORDER,
                      names={ LEGACY="Starcut Legacy", MINIMAL="Starcut Minimal", ROYAL="Starcut Royal", CELESTIAL="Starcut Celestial", OBSIDIAN="Starcut Obsidian", FROST="Starcut Frost", COMPETITIVE="Starcut Competitive" },
                      get=ns.StarcutDesignNow, set=function(v) ns:SelectStarcutDesign(v) end, apply=StarcutRows,
                      desc="Choose a design outside combat. Each design remembers its size, intensity and detail settings." },
    starcutDesignReset = { kind="button", label="Reset selected design", run=function() ns:ResetStarcutDesign(); StarcutRows() end,
                          desc="Restore the selected design's appearance defaults." },
    starcutLegacy = { kind="button", label="Restore original Starcut", run=function() ns:SelectStarcutDesign("LEGACY", {}); StarcutRows() end,
                      desc="Return to Legacy without discarding your saved design settings." },
    starcutPreset = { kind = "cycle", label = "Starcut preset", choices = { "SUBTLE", "NORMAL", "ORNATE" },
                      names = { SUBTLE = "Subtle", NORMAL = "Classic", ORNATE = "Ornate", CUSTOM = "Your own" },
                      get = function() return ns.StarcutPresetNow() end, set = function(v) ns:StarcutPreset(v) end, apply = StarcutRows,
                      desc = "Sets the four sliders below in one click. Subtle: fainter rims, smaller stars and cuts. Classic: Starcut as it comes. Ornate: stronger rims, bigger stars and cuts. Your own: you moved a slider." },
    starcutStrength = StarcutSlider("starcutStrength", "Starcut strength %", "How strong the rims round bars, buttons and diamonds are, and the glow round a bar. 100 is as the theme has it."),
    starcutGem    = StarcutSlider("starcutGem", "Starcut star size %", "The size of the small stars on your frame, your target's and the top corners of big windows. 100 is as it comes."),
    starcutDiamond = StarcutSlider("starcutDiamond", "Starcut diamond size %", "How big the diamond portraits are next to their frame. 100 is as it comes."),     -- (14.0)
    starcutZoom   = StarcutSlider("starcutZoom", "Diamond picture zoom %", "How far the picture in a diamond is zoomed in on the face, which stays in the middle. 100 is as it comes."),
    starcutRim    = StarcutSlider("starcutRim", "Starcut rim width (pixels)", "How wide the line round a cut bar is. 1 is as it comes."),
    starcutCut    = StarcutSlider("starcutCut", "Corner cut on windows (pixels)", "How much is cut off the corners of windows. 12 is as it comes. Tooltips keep a small cut."),
    starcutQuality = { kind = "cycle", label = "Starcut detail", choices = { "HIGH", "MEDIUM", "LOW", "AUTO" }, default = "HIGH", apply = Starcut,     -- (14.5: AUTO)
                      names = { HIGH = "High", MEDIUM = "Medium", LOW = "Lite, for slow computers", AUTO = "Automatic, by frame rate" },
                      desc = "High: everything. Medium: no highlights inside the diamonds and no Starcut animation. Lite: no glows round bars and no stars on windows either, the least to draw. Automatic: High, Medium or Lite by your frame rate, looked at every few seconds out of a fight. Also /fgui starcut lite." },
    starcutWhen   = { kind = "cycle", label = "Wear Starcut", choices = { "ALWAYS", "COMBAT", "NOCOMBAT" }, default = "ALWAYS", apply = Starcut,
                      names = { ALWAYS = "Always", COMBAT = "Only in a fight", NOCOMBAT = "Only out of a fight" },
                      desc = "Always, or only while you fight, or only while you don't. The rest of the time everything wears its plain box. The frames are drawn again as a fight starts and ends." },
    starcutIdleFade = { kind = "check", label = "Starcut glows rest out of a fight", apply = Starcut,
                      desc = "The glow round your bars dims while you are not fighting and comes back as a fight starts." },
    starcutBars   = { kind = "check", label = "Starcut on other bars", apply = Starcut, desc = "The cast bar, timers, the experience bar and the other bars are cut to points. Off: they keep their box. Your unit frames are not changed by this." },
    starcutButtons = { kind = "check", label = "Starcut on buttons and bag slots", apply = Starcut, desc = "Action buttons and bag slots are cut like gems. Off: they stay square." },
    starcutWindows = { kind = "check", label = "Starcut on windows", apply = Starcut, desc = "Windows get cut corners, and big ones a star on each top corner. Off: square corners." },
    starcutTips   = { kind = "check", label = "Starcut on tooltips", apply = Starcut, desc = "Tooltips get small cut corners. Off: square corners." },
    -- (14.0) per frame: each kind of frame keeps or drops Starcut on its own (Starcut on frames only still holds)
    starcutPlayer = { kind = "check", label = "Starcut on my frame", apply = Starcut, desc = "Your own frame and your pet's wear Starcut: the diamond portrait and the cut bars. Off: they keep the Classic look while the rest stays cut." },
    starcutTarget = { kind = "check", label = "Starcut on target and focus", apply = Starcut, desc = "The target, focus and their targets' frames wear Starcut. Off: they keep the Classic look." },
    starcutParty  = { kind = "check", label = "Starcut on party, boss and arena frames", apply = Starcut, desc = "The party, boss and arena frames wear Starcut. Off: they keep the Classic look." },
    starcutRaid   = { kind = "check", label = "Starcut on raid frames", apply = Starcut, desc = "The raid frames' bars are cut to points. Off: each cell keeps its box." },
    starcutPlates = { kind = "check", label = "Starcut on nameplates", apply = Starcut, desc = "The nameplates' bars are cut to points, and your target's glows. Off: they keep their box." },
    starcutWindowList = { kind = "button", label = "Windows without Starcut", run = function() ns:StarcutCommand("windows") end,
                      desc = "The windows you switched Starcut off for, to give it back. To switch it off for one, point at the window and type /fgui starcut window (a key binding or a macro works best)." },
    starcutHelp   = { kind = "button", label = "Starcut help", run = function() ns:StarcutCommand("help") end,
                      desc = "A page on Starcut: what it is, where each part is set, its commands and a few tips. Also /fgui starcut help." },
    starcutLoginTip = { kind = "check", label = "A Starcut tip at login", desc = "Once a day, a short Starcut tip in chat after the line that says the add-on loaded. /fgui starcut tip gives one at any time." },
    starcutCopyLook = { kind = "button", label = "Copy my frame's look to every frame",
                      run = function() if ns.CopyFrameLook then ns:Print("Your frame's look is now on %d other frames.", ns:CopyFrameLook("Player")) end end,
                      desc = "The text size, the power bar's height and where the name and health text sit on your own frame (set in the frame designer) are given to the target, focus, pet and the other frames. Sizes and portrait sides stay." },
    starcutShare  = { kind = "button", label = "Copy my Starcut settings", run = function() ns:StarcutCommand("copy") end,
                      desc = "Everything on this page in one line of text, to keep or give to someone. They type /fgui starcut paste and the line. Profile codes and packs carry these settings too." },
    starcutPaste = { kind = "button", label = "Import", run = function() ns:StarcutCommand("paste") end },
    starcutCheck  = { kind = "button", label = "Check Starcut", run = function() ns:StarcutCommand("check") end,
                      desc = "Says in chat whether all of Starcut's pictures are there, and how long drawing every Starcut piece takes on your computer. Also /fgui starcut check." },
    starcutReset  = { kind = "button", label = "Reset Starcut to the theme's look", run = function() ns:StarcutReset(); StarcutRows() end,
                      desc = "Every setting on this page back to how it comes: the rims, stars and cuts as your theme has them, worn everywhere and always." },
    -- (14.0) the Look presets (FeatureList.lua): one click for the look of themes, Starcut and chat bubbles, and Back
    lookPreset    = { kind = "choice", label = "Look", choices = ns.LOOK_PRESET_ORDER,
                      names = { MINIMAL = "Minimal", CALM = "Calm", RICH = "Rich", SHOWCASE = "Showcase", CUSTOM = "Your own" },     -- (14.5: Minimal)
                      get = function() return ns:CurrentLookPreset() or "CUSTOM" end,
                      set = function(v) ns:ApplyLookPreset(v) end,
                      back = function() return ns:LookPresetBack() end, canBack = function() return ns:LookCanGoBack() end, backLabel = "Back",
                      apply = function() StarcutRows(); if ns.optUI and ns.optUI.RefreshAll then pcall(ns.optUI.RefreshAll) end end,
                      detail = function()
                          local names = {}
                          for _, key in ipairs(ns.LOOK_KEYS) do
                              local l = ns.optUI and ns.optUI.RowLabel and ns.optUI.RowLabel(key)
                              names[#names + 1] = ns:Tr(l or key)
                          end
                          return ns:Tr("A look sets these and nothing else:") .. " " .. table.concat(names, ", ") .. "."
                      end,
                      desc = "One click for the look of the themes, Starcut and chat bubbles. Minimal: the plainest, with no header band, tooltip plate or bubble extras. Calm: fewer ornaments and no decorative motion. Rich: as the add-on comes. Showcase: every visual extra on. Back puts back the look you had before. Never changes what a feature does, accessibility or streamer mode." },
    -- (14.0) one choice for chat bubbles in a fight, in place of two switches that overlapped ("hide in a fight" and
    -- "step back in a fight"). It reads and writes the same saved settings, so nothing needs to move.
    bubbleFight   = { kind = "cycle", label = "Chat bubbles in a fight", choices = { "USUAL", "QUIET", "HIDE" }, default = "QUIET",
                      names = { USUAL = "As usual", QUIET = "Others step back", HIDE = "Hidden" },
                      get = function() return ns.BubbleFightNow() end, set = function(v) ns.SetBubbleFight(v) end,
                      reset = function() if ns.BubbleFightNow() == "QUIET" then return false end ns.SetBubbleFight("QUIET"); return true end,
                      apply = function() if ns.BubbleWake then ns.BubbleWake() end end,
                      desc = "As usual: nothing changes in a fight. Others step back: bubbles fade back, except boss yells and your party's and raid's lines. Hidden: no chat bubbles while you fight. Inside dungeons and raids the game keeps bubbles from add-ons, so there they stay." },
}
-- (16.0, batch C) frames, nameplates and reading a fight (Readable16C.lua, Frames16C.lua, Combat16C.lua)
do
    local R = ns.settingRows
    local STACK_NAMES = { GAME = "As the game has it", OVERLAP = "Overlap", STACK = "Stack", SPREAD = "Stack, spread out" }
    local function Stack(label, desc)
        return { kind = "cycle", label = label, choices = { "GAME", "OVERLAP", "STACK", "SPREAD" }, default = "GAME", names = STACK_NAMES,
                 apply = After("ApplyPlateStack16"), desc = desc }
    end
    R.combatNumSize16 = { kind = "slider", label = "Combat number size %", min = 70, max = 200, step = 5, default = 100, apply = Settle("ApplyCombatNumbers16"),
                          desc = "The size of the numbers you read in a fight: health and power on the frames, cast timers and nameplate health. Apart from the text size. Takes effect when you let go." }
    R.rangeFadeAlpha16 = { kind = "slider", label = "Out-of-range fade %", min = 10, max = 90, step = 5, default = 45,
                           desc = "How much of a party or raid frame still shows while that player is out of range. Lower is fainter." }
    R.rangeFadeTest16 = { kind = "button", label = "Test the fade", run = function() if ns.RangeFadeTest16 then ns:RangeFadeTest16() end end,
                          desc = "Fades every party and raid frame for a few seconds, as if out of range, so you can judge the strength." }
    R.rangeDotPlace16 = { kind = "cycle", label = "Range dot place", choices = { "MOVE", "TARGET", "CENTER", "HIDDEN" }, default = "MOVE", apply = After("ApplyRangeDotPlace16"),
                          names = { MOVE = "Where I put it", TARGET = "Beside the target frame", CENTER = "Under the screen centre", HIDDEN = "Hidden" },
                          desc = "Where the range dot sits: where you put it in move mode, just right of the target frame, under the middle of the screen, or hidden." }
    R.afkStyle = { kind = "cycle", label = "AFK screen layout", choices = { "PANEL", "CLOCK" }, default = "PANEL",
                   names = { PANEL = "Side panel", CLOCK = "Minimal clock" },
                   desc = "Side panel: a card on the right with your figures, the time in a letterbox bar and your character in view. Minimal clock: a large clock in the middle and one short line of figures." }
    R.roleCorner16 = { kind = "cycle", label = "Raid frames: role letter corner", choices = { "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }, default = "TOPLEFT", apply = After("ApplyGroupRims16"),
                       names = { TOPLEFT = "Top left", TOPRIGHT = "Top right", BOTTOMLEFT = "Bottom left", BOTTOMRIGHT = "Bottom right" },
                       desc = "The corner of each raid frame the role letter sits in." }
    R.plateStackWorld16 = Stack("Nameplates in the open world", "How nameplates sit in the open world while nameplate stacking by place is on.")
    R.plateStackDungeon16 = Stack("Nameplates in dungeons", "How nameplates sit in dungeons while nameplate stacking by place is on.")
    R.plateStackRaid16 = Stack("Nameplates in raids", "How nameplates sit in raids while nameplate stacking by place is on.")
    R.plateStackPvP16 = Stack("Nameplates in battlegrounds", "How nameplates sit in battlegrounds and arenas while nameplate stacking by place is on.")
    R.soundCuesHear16 = { kind = "button", label = "Hear the game's sound cues", run = function() if ns.HearSoundCues16 then ns:HearSoundCues16() end end,
                          desc = "Plays the low health, aggro and interrupt ready sounds one after another." }
    if R.raidSort and type(R.raidSort.choices) == "table" then
        R.raidSort.choices = { "group", "role", "name", "class" }
        R.raidSort.desc = "Click for the next order: by group, by role, by name or by class."
    end
end
-- (15.0, group G) choices for the look: class color, lettering per part, tooltip layout, minimap cut, bar skin, cast bar
do
    local R = ns.settingRows
    local function Retheme() if ns.Retheme then pcall(ns.Retheme, ns) end end
    R.themeClassColor = { kind = "cycle", label = "Class themes wear", choices = ns.ThemeClassChoices and ns.ThemeClassChoices() or { "MINE" }, default = "MINE",
                          names = ns.ThemeClassNames and ns.ThemeClassNames() or { MINE = "My own class" }, apply = Retheme,
                          desc = "The three class color themes (Glass, Fantasy and Celestial) and the class color accent wear your own class's color, or the class chosen here. Click to step through, right-click to step back." }
    local fontChoices, fontNames = ns.PartFontChoices and ns.PartFontChoices() or { "" }, ns.PartFontNames and ns.PartFontNames() or { [""] = "As everywhere" }
    local function Fonts() if ns.ApplyPartFonts then pcall(ns.ApplyPartFonts, ns) end end
    R.fontFrames = { kind = "cycle", label = "Lettering on unit frames", choices = fontChoices, default = "", names = fontNames, apply = Fonts,
                     desc = "Your unit frames (player, target, party and the rest) can wear a lettering of their own. As everywhere: the lettering chosen above." }
    R.fontChat = { kind = "cycle", label = "Lettering in chat", choices = fontChoices, default = "", names = fontNames, apply = Fonts,
                   desc = "The chat windows' lettering, their size kept. As everywhere: the game's own chat face." }
    R.fontTips = { kind = "cycle", label = "Lettering in tooltips", choices = fontChoices, default = "", names = fontNames, apply = Fonts,
                   desc = "The tooltips' lettering, the heading face for their first line, their sizes kept. As everywhere: the game's own." }
    R.tipLayout = { kind = "cycle", label = "Tooltip layout", choices = ns.TIP_LAYOUT_ORDER or { "DETAILED" }, default = "DETAILED",
                    names = { DETAILED = "Detailed", COMPACT = "Compact", MINIMAL = "Minimal", CUSTOM = "Your own" },
                    get = function() return ns.TipLayoutNow and ns.TipLayoutNow() or "DETAILED" end,
                    set = function(v) if ns.SetTipLayout then ns.SetTipLayout(v) end end,
                    apply = function() if ns.optUI and ns.optUI.RefreshAll then pcall(ns.optUI.RefreshAll) end end,
                    desc = "One click for what player and item tooltips say. Detailed: as the add-on comes. Compact: name, level, guild, health and who they target. Minimal: level and health bar only. The switches below stay yours to change." }
    R.minimapCut = { kind = "cycle", label = "Minimap cut", choices = ns.MINIMAP_CUTS or { "NONE" }, default = "NONE",
                     names = { NONE = "None (round, diamond or square)", HEX = "Hexagon", SHIELD = "Shield" },
                     apply = function() if ns.ApplyMinimapShape then pcall(ns.ApplyMinimapShape, ns) end end,
                     desc = "The minimap cut to a hexagon or a shield, with a fine rim. It takes the place of round or diamond while it is chosen." }
    R.barSkin = { kind = "cycle", label = "Action button skin", choices = ns.BAR_SKINS or { "AUTO" }, default = "AUTO",
                  names = { AUTO = "As the frame style", GEM = "Gem", GLASS = "Glass", FANTASY = "Fantasy" },
                  apply = function() if ns.ApplyBarSkin then pcall(ns.ApplyBarSkin, ns) end end,
                  desc = "As the frame style: Starcut's gems, or your theme family's square. Gem: cut like a gem even with Classic frames. Glass: a square with a line of light. Fantasy: a square with four studs. Changes after a fight if you are in one." }
    R.castStyle = { kind = "cycle", label = "Cast bar style", choices = ns.CAST_STYLES or { "AUTO" }, default = "AUTO",
                    names = { AUTO = "As the frame style", THIN = "Thin", BOLD = "Bold", STARCUT = "Starcut" },
                    apply = function() if ns.ApplyCastStyle then pcall(ns.ApplyCastStyle, ns) end end,
                    desc = "Your cast bar: as the frame style has it, thin with small words, bold and tall with large words, or cut to Starcut's points even with Classic frames." }
end
-- (16.0, batch B) the Signature designs' buttons and choices (Signature16.lua)
do
    local R = ns.settingRows
    local function Call(name, ...) local a = { ... }; return function() if ns[name] then pcall(ns[name], ns, unpack(a)) end end end
    R.sigMixer16 = { kind = "button", label = "Mix your own design", run = Call("ShowMixer16"),
                     desc = "Rims from one Signature design, bars from another, corners from a third and the colours of any of them or of the theme you wear. Saved under a name, it is listed with your own themes. Also /fgui theme mix." }
    R.themeCard16 = { kind = "button", label = "Show the theme card", run = Call("ShowThemeCard16"),
                      desc = "The theme you wear on a card of its own colours: its name, family, colours with their codes and its share code, ready for a screenshot. Copy code gives the code for Discord. Also /fgui theme card." }
    R.lookOffCheck16 = { kind = "button", label = "Why does this look off?", run = Call("ShowLookOff16"),
                         desc = "Lists the parts still in the game's own look, and what keeps the Signature artwork away, each with the switch that styles it. Click a line to go to that switch. Also /fgui theme lookoff." }
    R.themeAccountSet16 = { kind = "button", label = "Make this the account's theme", run = Call("SetAccountTheme16"),
                            desc = "Keeps the theme you wear as the account's theme. With \"Account theme for new characters\" on, a character with no theme of its own starts in it. Also /fgui theme account." }
    local PORTRAITS = { AUTO = "As the general setting", ["3D"] = "3D model", ["2D"] = "2D picture", CLASS = "Class emblem", SIGNATURE = "Design emblem" }
    local function Portrait(label, desc)
        return { kind = "cycle", label = label, choices = ns.PORTRAIT_CHOICES16 or { "AUTO" }, default = "AUTO", names = PORTRAITS,
                 apply = function() if ns.RefreshUnitFrames then pcall(ns.RefreshUnitFrames, ns) end end, desc = desc }
    end
    R.portraitPlayer16 = Portrait("Portrait: my frame", "The portrait on your own frame and your pet's: as the general setting, a 3D model, a 2D picture, your class emblem or the Signature design's emblem (its star, in the accent).")
    R.portraitTarget16 = Portrait("Portrait: target", "The portrait on your target's frame and its target's, apart from the others.")
    R.portraitFocus16 = Portrait("Portrait: focus", "The portrait on your focus frame and its target's, apart from the others.")
    R.portraitParty16 = Portrait("Portrait: party, boss and arena", "The portraits on party, boss and arena frames, apart from the others.")
    R.portraitShape17 = { kind = "cycle", label = "Portrait frame shape", choices = ns.PORTRAIT_SHAPES17 or { "DIAMOND" }, default = "DIAMOND",     -- (17.0)
                          names = { DIAMOND = "Diamond", ROUNDED = "Rounded", CLIPPED = "Clipped", SQUARE = "Square" },
                          apply = function() if ns.RefreshUnitFrames then pcall(ns.RefreshUnitFrames, ns) end end,
                          desc = "The bezel round your portrait in Astral, Royal Sovereign, Glacier and the other redrawn designs: a diamond, a rounded square, a square with cut corners or a plain square. Each design draws its own." }
    R.combatTextSize16 = { kind = "cycle", label = "Scrolling combat text size", choices = { "GAME", "SMALL", "MEDIUM", "LARGE" }, default = "GAME",
                           names = { GAME = "As the game has it", SMALL = "Small", MEDIUM = "Medium", LARGE = "Large" },
                           apply = Call("ApplyCombatTextSize16"),
                           desc = "The size of the game's scrolling combat text, in the lettering it wears (with \"Combat text in my lettering\", the design's). As the game has it: unchanged until a /reload." }
end
-- (15.5, group H) the look's new choices: Starcut's corners, frosted glass, the game's own faces, bag slot skins, frame layouts
do
    local R = ns.settingRows
    R.starcutEdge = { kind = "cycle", label = "Starcut corners", choices = ns.STARCUT_EDGES or { "THEME" }, default = "THEME",
                      names = { THEME = "As the theme family", BEVEL = "Bevelled", ROUND = "Rounded", NOTCH = "Sharp notch" },
                      apply = function() if ns.ApplyStarcutEdge then pcall(ns.ApplyStarcutEdge, ns) end end,
                      desc = "How the corners of windows and tooltips are cut under Starcut. As the theme family: a small cut on Glass, a notch on Fantasy, a soft cut on Celestial. Or one for every theme: bevelled (a straight cut across), rounded, or a sharp square notch (small windows and tooltips are bevelled)." }
    R.glassFrosting = { kind = "slider", label = "Frosted glass %", min = 0, max = 100, step = 10,
                        apply = function() if ns.ApplyGlassFrosting then pcall(ns.ApplyGlassFrosting, ns) end end,
                        desc = "Glass themes only. A milky veil across every pane, so the world behind looks hazy, as through frosted glass. The game cannot blur what lies behind a window; this is the nearest to it. 0 is as it comes." }
    R.gameFace = { kind = "cycle", label = "The game's own face", choices = ns.GAME_FACES or { "AUTO" }, default = "AUTO",
                   names = { AUTO = "As the game: Friz Quadrata, Morpheus headings", FRIZ = "Friz Quadrata", ARIAL = "Arial Narrow", MORPHEUS = "Morpheus", SKURRI = "Skurri" },
                   apply = function() if ns.Retheme then pcall(ns.Retheme, ns) end end,
                   desc = "With the lettering \"Game fonts\": one of the faces the game itself comes with, for all the add-on's words. In the game's own language only; Skurri for Western letters only." }
    R.bagSkin = { kind = "cycle", label = "Bag slot skin", choices = ns.BAG_SKINS or { "AUTO" }, default = "AUTO",
                  names = { AUTO = "As the frame style", GEM = "Gem", GLASS = "Glass", FANTASY = "Fantasy" },
                  apply = function() if ns.ApplyBagSkin then pcall(ns.ApplyBagSkin, ns) end end,
                  desc = "The slots of the add-on's bag and bank windows. As the frame style: Starcut's gems, or a plain square. Gem: cut like a gem even with Classic frames. Glass: a square with a line of light. Fantasy: a square with four studs. Changes after a fight if you are in one." }
    R.frameLayout = { kind = "cycle", label = "Unit frame layout", choices = ns.FRAME_LAYOUT_KEYS or { "STANDARD" }, default = "STANDARD",
                      names = { STANDARD = "Standard", COMPACT = "Compact", LARGE = "Large", BARS = "Bars only", HEALER = "Healer", CUSTOM = "Your own" },
                      get = function() return ns.FrameLayoutNow and ns.FrameLayoutNow() or "STANDARD" end,
                      set = function(v) if ns.ApplyFrameLayout then ns:ApplyFrameLayout(v) end end,
                      apply = function() if ns.optUI and ns.optUI.RefreshAll then pcall(ns.optUI.RefreshAll) end end,
                      desc = "Sizes and designs for every unit frame at once: Standard as it comes, Compact, Large, Bars only (no portraits) or Healer (your frames slim, party and raid frames big). /fgui framelayout back puts your frames as they were. Not during a fight." }
end

-- (14.0) bubbleFight's two saved settings: bubbleHideCombat (hidden) and bubbleCombatQuiet (others step back).
function ns.BubbleFightNow(db)
    db = db or ns.db
    if type(db) ~= "table" then return "QUIET" end
    if db.bubbleHideCombat then return "HIDE" end
    if db.bubbleCombatQuiet == false then return "USUAL" end
    return "QUIET"
end
function ns.SetBubbleFight(v, db)
    db = db or ns.db
    if v == "HIDE" then db.bubbleHideCombat = true
    elseif v == "USUAL" then db.bubbleHideCombat, db.bubbleCombatQuiet = false, false
    else db.bubbleHideCombat, db.bubbleCombatQuiet = false, true end
end

-- (14.0) Rows that belong to another row. ns.settingsNest: shown just under that row in the same section, set in
-- a little, and dimmed while it is off ("!key": while it is on). ns.settingsDimBy: only dimmed, from anywhere.
ns.settingsNest = {
    colorVision = "colorblind", colorblindAccent = "colorblind",
    starcutBars = "!starcutFramesOnly", starcutButtons = "!starcutFramesOnly", starcutWindows = "!starcutFramesOnly", starcutTips = "!starcutFramesOnly",
    starcutCalmFights = "starcutMotion", starcutMotionSpeed = "starcutMotion",
    themeNightFrom = "themeRules", themeNightTo = "themeRules", themeDayMood = "themeRules",
    bubbleClassName = "bubbleNames", windowKeysSay = "windowKeys",
    whisperKeep = "whisperWindow",     -- (15.0: here, not in the feature needs, since the whisper window starts off)
    captionsMore = "captions",         -- (15.0: here too, since captions start off)
    procAlertSound = "procAlerts", aggroByRole = "aggroWarn", zoneThemes = "themeByPlace",     -- (15.0: their parents start off)
    bgScore = "bgPanel",               -- (15.5: here, not in the feature needs, since the battleground panel starts off)
    dataSizeLimit16 = "dataSizeWatch16",     -- (16.0)
}
ns.settingsDimBy = {
    starcutMotion = "!reduceMotion", themeMotion = "!reduceMotion", bubbleMotion = "!reduceMotion",
    bubbleFont = "chatBubbles", bubbleAlpha = "chatBubbles", bubbleMax = "chatBubbles", bubbleStyle = "chatBubbles", bubbleFight = "chatBubbles",
    bagSortBy = "bagWindow",     -- (14.5)
    bagLayout15 = "bagWindow",     -- (15.5)
    groupLowSoundPick = "groupLowSound",     -- (15.5)
    zoneThemes = "themeByPlace", borderShimmer = "!reduceMotion",     -- (15.0)
}
-- Does a row's condition hold? ("key": that setting on, "!key": off; none: yes)
function ns:SettingsCondition(cond)
    if type(cond) ~= "string" then return true end
    local neg = cond:sub(1, 1) == "!"
    local key = neg and cond:sub(2) or cond
    local on = ns.db and ns.db[key] and true or false
    return on ~= neg
end

-- The categories, in the order they are listed. `desc` is the line under the category's name.
ns.settingsCategories = {
    { id = "home", title = "Home", home = true },
    { id = "look", title = "Look and themes", desc = "Themes, accent, lettering, the game's windows and sounds.", sections = {
        { title = "Themes", simple = true, rows = { "lookPreset", "lightPreset", "themeBright", "themeForChar" }, blocks = { { host = "look", from = "Glass", to = "Your themes" } },
          first = { "lookPreset", "themeBright", "nightMode", "themeFonts", "themeForChar" }, fold = true },     -- (14.0: the rest under More...)
        { title = "Accent and lettering", simple = true, rows = { "accentFrom", "sharedFont", "sharedBar", "fontFrames", "fontChat", "fontTips", "gameFace" }, blocks = { { host = "look", from = "Accent", to = "Lettering" } } },
        { title = "Your own theme", blocks = { { host = "look", from = "Make your own theme" } } },
        { title = "Theme by place", blocks = { { host = "look", from = "Theme by place" } } },
        { title = "Theme rules", rows = { "themeRules", "themeNightFrom", "themeNightTo", "themeDayMood", "seasonalThemes", "yearSeasonThemes" }, blocks = { { host = "look", from = "Theme rules" } },
          first = { "themeRules", "seasonalThemes", "yearSeasonThemes", "themeOfWeek" } },     -- (14.0: everything that changes the theme by itself, together)
        { title = "Class colors", rows = { "emblemAnim", "themeClassColor" }, blocks = { { host = "look", from = "Class colors" } } },
        { title = "Game windows" , rows = { "fades", "panelAlpha", "windowAlpha", "glassFrosting" } },
        { title = "Sounds and notifications", rows = { "soundPack", "soundPackChannel", "coach" } },      -- (15.0: coach)
        { title = "Alerts", blocks = { { extra = "alerts" } } },                                 -- (14.0) your own alerts (AlertsPage.lua)
        { title = "Away and screenshots", rows = { "streamerMode" }, blocks = { { host = "combat", from = "AFK screen" } } },
        { title = "Signature designs", rows = { "sigMixer16", "themeCard16", "lookOffCheck16", "themeAccountSet16", "combatTextSize16" } },     -- (16.0)
    } },
    { id = "access", title = "Accessibility", desc = "Seeing, hearing, flashing, calm, reading aloud and the keyboard.", new = true, sections = {
        { title = "Seeing", simple = true, new = true, rows = { "highContrast", "largerText", "largerTextSize", "contrastArrow", "colorblind", "colorVision", "colorVisionShow", "colorCheckThemes", "readableFont", "textOutline", "textBands", "targetOutline", "uiScale" },
          blocks = { { host = "look", from = "Contrast and text size" } } },
        { title = "Hearing", simple = true, new = true, rows = { "spokenAlerts", "speakDirections", "speakVoice", "speakRate", "speakVolume", "speakTry", "combatCuesHear" } },     -- (15.5: speed, volume, try)
        { title = "Flashing and motion", simple = true, new = true, rows = { "motionPreset", "calmScreen", "reduceMotion", "stillSky", "safeFlash" } },
        { title = "Focus and calm", new = true, rows = { "calmMode", "simpleMode", "tooltipDelay", "tooltipLinger" } },     -- (15.5: simpleMode)
        { title = "Reading aloud", simple = true, new = true, rows = { "screenReader", "readDialog", "readHover", "readNow" } },      -- (15.0: screenReader)
        { title = "Hands and keys", new = true, rows = { "bigControls", "bigHitAreas", "holdConfirm", "keyNav", "keyNavSay", "windowKeys", "windowKeysSay", "keysLeft", "keysNumpad", "keysBack" } },
        { title = "Share", new = true, rows = { "accessCopy", "accessPaste" } },
        { title = "Help and problems", rows = { "accessCheck", "crashReports", "crashShow", "crashFreeCount", "memoryBudgetWarn", "stopLogShow", "feedbackForm", "knownIssuesShow",
                                             "doctorRun", "packsShow", "packStartupShow", "dataSizeLimit16" } },
    } },
    { id = "frames", title = "Frames and bars", desc = "Unit frames, raid frames, action bars and nameplates.", samples = true, sections = {
        { title = "Your frames", simple = true, rows = { "frameLayout", "ufW", "ufH", "smoothBars", "hitFlash", "idleFade", "castStyle", "portraitPlayer16", "portraitTarget16", "portraitFocus16", "portraitParty16", "portraitShape17" },
          blocks = { { host = "look", from = "Frame style" }, { bars = "frames" }, { list = "auraHide" }, { list = "auraBlock" } } },
        { title = "Starcut Studio", blocks = { { extra = "starcutStudio" } } },
        { title = "Starcut", rows = STARCUT_ROWS, blocks = { { extra = "starcutPreview" } },
          first = { "starcutDesign", "starcutDesignReset", "starcutLegacy", "starcutFramesOnly", "starcutPreset", "starcutMotion", "starcutQuality", "starcutWhen" }, fold = true,
          rest = { "starcutStrength", "starcutGem", "starcutRim", "starcutCut", "starcutDiamond", "starcutZoom", "starcutOutline", "starcutEdge", "starcutIdleFade",
                   "starcutPlayer", "starcutTarget", "starcutParty", "starcutRaid", "starcutPlates", "starcutWindowList" } },     -- (14.0: the rest under More...)
        { title = "Party, boss and arena", rows = { "partyW", "partyH", "groupLowSoundPick" } },     -- (15.5: groupLowSoundPick)
        { title = "Raid frames", rows = { "raidSort" }, blocks = { { bars = "Raid frames" }, { host = "combat", from = "Click casting" } } },
        { title = "Numbers on frames" },
        { title = "Action bars", simple = true, rows = { "barScale", "barSkin" }, blocks = { { host = "look", from = "Menu and bars" }, { bars = "bars" } } },
        { title = "Nameplates", blocks = { { bars = "Nameplates" } } },
    } },
    { id = "combat", title = "Combat", desc = "Cooldowns, alerts, timers, meters and threat.", sections = {
        { title = "Cooldowns", simple = true, blocks = { { host = "combat", from = "Tracked abilities" } } },
        { title = "Alerts and warnings", rows = { "executePct", "combatFocus", "imbueCombatOnly" },
          blocks = { { list = "remindBuffs" }, { host = "combat", from = "Custom alerts", to = "Buff alerts" } } },
        { title = "Timers" },
        { title = "Damage and threat" },
        { title = "Against other players" },
    } },
    { id = "groups", title = "Groups and raids", desc = "Raid tools, bosses, loot, dungeons and queues.", sections = {
        { title = "Raid tools" }, { title = "Bosses" }, { title = "Loot" }, { title = "Dungeons and runs" }, { title = "Queues and battlegrounds" },
    } },
    { id = "items", title = "Bags and items", desc = "Bags, bank, gear, tooltips, vendors, mail and gold.", sections = {
        { title = "Bags and bank", rows = { "bagSortBy", "bagLayout15", "bagSkin" } },          -- (14.5; 15.5: the layout, the slot skin)
        { title = "Bag sections", blocks = { { rule = "bagRules" } } },
        { title = "Gear and upgrades", blocks = { { rule = "talents" } } },
        { title = "Item tooltips", rows = { "tooltipCursor" } },
        { title = "Vendors", blocks = { { list = "restock" } } },
        { title = "Mail", blocks = { { extra = "mailTargets" }, { rule = "mailRules" } } },
        { title = "Auction and trade" }, { title = "Professions" }, { title = "Gold and farming" },
    } },
    { id = "quests", title = "Quests and map", desc = "Quests, the minimap, the info bar, the world map and your progress.", sections = {
        { title = "Quests" }, { title = "Minimap", rows = { "minimapCut" } },
        { title = "Info bar", rows = { "infobarBg", "infoPieces" } },
        { title = "World map and travel", rows = { "mapSize" } },
        { title = "Progress", blocks = { { rule = "checklist" } } },
    } },
    { id = "chat", title = "Chat and people", desc = "Chat, whispers, what tooltips say about players, and the people you meet.", sections = {
        { title = "Chat", rows = { "chatBg" }, blocks = { { list = "keywords" } } },
        { title = "Chat bubbles", simple = true, rows = { "bubbleStyle", "bubbleFont", "bubbleAlpha", "bubbleFight", "bubbleMax" }, blocks = { { extra = "bubblePreview" } },     -- (14.0)
          first = { "chatBubbles", "bubbleStyle", "bubbleFont", "bubbleAlpha", "bubbleNames", "bubbleFight" }, fold = true },
        { title = "Whispers and invites" }, { title = "Player tooltips", rows = { "tipLayout" } }, { title = "People" },
    } },
    { id = "auto", title = "Done for you", desc = "Small jobs done by themselves, and the game's own settings set for you.", sections = {
        { title = "Around the game" }, { title = "Game settings", rows = { "volume" } },
    } },
    { id = "layout", title = "Layout and profiles", desc = "Move and size panels, profiles, sharing and backups.", sections = {
        { title = "Moving and scale", simple = true, blocks = { { host = "layout" } } },
        { title = "Profiles", simple = true, rows = { "settingsChanged", "autoCompact", "startupBudget", "compareDefaults", "setupKeepLook", "settingsShortTree16" }, blocks = { { host = "profiles" } } },
    } },
    { id = "tools", title = "Tools", desc = "Windows to open and things to do once.", allOnly = true, sections = {
        { title = "Tools", blocks = { { host = "tools" } } },
        { title = "Commands", blocks = { { extra = "commandDirectory" } } },     -- (14.0) every /fgui command, searchable
    } },
    { id = "guide", title = "Guide", desc = "Quest guides.", guide = true, sections = {
        { title = "Guide", blocks = { { host = "guide" } } },
    } },
}
-- (14.0, theme idea 136) an icon beside each category (Media/caticons, drawn by tools/window_chrome.py)
ns.CATEGORY_ICONS = { home = true, look = true, access = true, frames = true, combat = true, groups = true, items = true,
                      quests = true, chat = true, auto = true, layout = true, tools = true, guide = true }
for _, cat in ipairs(ns.settingsCategories) do
    if cat.icon == nil and ns.CATEGORY_ICONS[cat.id] then cat.icon = "caticons\\" .. cat.id .. ".tga" end
end

-- Every feature's switch, by section (the same order as the list in the setup).
local PLACE = {
    ["Look and themes › Game windows"] = { "windows", "spellbook", "characterWindow", "moveWindows", "toolWindowsTheme", "rounded", "themeChrome", "modalTint", "barTexture", "combatTextFont", "snapPanels" },
    ["Accessibility › Seeing"] = { "cursorRing", "colorblindAccent", "readingRuler", "dyslexiaSpacing", "questSteps" },     -- (15.0)
    ["Look and themes › Themes"] = { "nightMode", "themeFonts", "themeNumbers", "glassFrost", "themeMotion", "themeDetails", "headerLift", "secondAccent", "themeQuality", "glassWorldTint", "headingCaps", "weatherSky", "dayLight", "themeHoverLive", "borderShimmer", "seasonDecor" },      -- (14.0)
    ["Look and themes › Theme rules"] = { "themeOfWeek", "themeRaidLock", "zoneThemes" },                                                                                           -- (14.0)
    ["Accessibility › Hearing"] = { "captions", "captionsMore", "combatCues", "bossNoteSpeak", "guideVoice", "guideCues" },     -- (15.5: the guide said aloud, and its sounds)     -- (15.0: and more captions, combat sounds, boss notes aloud)
    ["Accessibility › Focus and calm"] = { "quietErrors" },
    ["Look and themes › Sounds and notifications"] = { "toasts", "versionNotice", "questSounds", "loginSplash", "loginLine", "dailyTip" },
    ["Look and themes › Away and screenshots"] = { "afkScreen", "levelShot", "bossShot", "showcaseFrame" },
    ["Look and themes › Signature designs"] = { "sigEverywhere16", "sigMinimap16", "minimapRing17", "portraitBezel17", "barDivider17", "glassPanels17", "follow17", "sigDayNight16", "sigHighContrast16", "sigQuiet16", "sigSplash16", "sigLevelUp16", "sigSounds16", "zoneMood16", "themeAccountDefault16" },     -- (16.0)
    ["Frames and bars › Your frames"] = { "unitFrames", "ufFocusTarget", "ufThemeBars", "ufForecast", "ufLowHealth", "myAggroRim", "playerCast", "xpBar", "mirrorBars", "auraBars", "auraFilter", "classBar", "classResource", "consumeBar", "castLatency" },
    ["Frames and bars › Starcut"] = { "starcutFramesOnly", "starcutMotion", "starcutCalmFights", "starcutControls", "starcutAuras", "starcutGems", "starcutFacetLight", "starcutOrnaments", "starcutGlowAccent", "starcutRaceArt", "starcutBadges", "starcutThreatRing", "starcutGemsMore", "plateHealthPlate", "starcutContrast", "plateThreatClear", "lockoutGem155", "starcutSpellsTalents" },
    ["Frames and bars › Party, boss and arena"] = { "ufParty", "ufBoss", "ufArena", "frameBadges", "ufBossCompact", "ufPartyPets", "groupLowSound" },
    ["Frames and bars › Raid frames"] = { "raidFrames", "buffCoverage", "raidHealerMode", "healAssign", "raidSizeLayouts15", "raidLowHealth" },
    ["Frames and bars › Numbers on frames"] = { "powerText", "healthNumbers", "powerNumbers", "xpNumbers", "plateHealth" },
    ["Frames and bars › Action bars"] = { "actionBars", "barEngine", "cooldownText", "barHotkeys", "barMacroNames", "barButtonStates", "barReadyFlash", "barTextPlates", "mountButtons", "totemBar", "travelBar", "quickKeys", "homeKey" },
    ["Frames and bars › Nameplates"] = { "nameplates", "plateMarks", "plateQuest", "plateExtras", "plateCastImportant" },
    ["Combat › Cooldowns"] = { "cdTimeline", "cooldownPulse", "roleHUD", "rotationHelper" },     -- (15.0: rotationHelper)
    ["Combat › Alerts and warnings"] = { "buffAlerts", "buffMissing", "customAlerts", "speakAlerts", "combatAlert", "aggroWarn", "focusCastAlert", "executeLine", "executeClass", "locAlert", "imbueReminder", "totems", "pullCheck", "aggroByRole", "procAlerts", "procAlertSound", "powerTicks", "comboPlanner", "rangeDot", "castWatch", "leaveTownCheck" },
    ["Combat › Timers"] = { "swingTimer", "combatTimer", "bossTimer", "pullTimerBar" },
    ["Combat › Damage and threat"] = { "damageMeter", "meterDock", "meterAuto", "threatMeter", "threatCompact", "deathRecap", "fightLog", "interruptLine", "fightDetails" },
    ["Combat › Against other players"] = { "enemyCDs", "pvpNearWarn" },
    ["Groups and raids › Raid tools"] = { "raidTools", "hideRaidManager", "groupCDs", "groupCDsByTime", "kickRotation", "readyReport", "readySummary", "acceptShared", "shareCons155" },
    ["Groups and raids › Bosses"] = { "bossGuide", "bossNotes", "lootBossTip", "mobNoteNear155" },
    ["Groups and raids › Loot"] = { "lootRoll", "rollAdvice", "groupLoot", "lootBook", "rollTracker", "autoGreed", "lootBindSolo", "lootRulesNote" },
    ["Groups and raids › Dungeons and runs"] = { "runLog", "wipeReview", "gearCheck", "autoCombatLog", "combatLogDungeons", "raidGraphics", "runSummary15", "roleWarn15", "runSplits155", "entranceCheck155" },
    ["Groups and raids › Queues and battlegrounds"] = { "readyAlert", "queueAlert", "bgHelper", "autoRoleCheck", "bgPanel", "bgScore" },
    ["Bags and items › Bags and bank"] = { "bagWindow", "bankWindow", "storage", "bagBoE", "bagJunkIcon", "bagCombatUse", "bagSetMark", "bagBindMarks", "bagSoulboundMark", "bagPlacePerChar", "openAll", "lootLog", "bagQualityTint", "reagentBars", "bagKeyring", "questCleanAfter" },
    ["Bags and items › Bag sections"] = { "bagSecMine", "bagSecUpgrades", "bagSecSets", "bagSecBoE", "bagSecMats", "bagSecConsumables", "bagSecRecipes" },
    ["Bags and items › Gear and upgrades"] = { "upgradeArrows", "upgradePrompt", "equipSets", "setOnFrame", "setsFollowSpec", "specButtons", "enchantCheck", "inspectLevels" },
    ["Bags and items › Item tooltips"] = { "tooltip", "tipHeader", "itemCounts", "tooltipExtras", "tooltipIDs", "madeByTip" },
    ["Bags and items › Vendors"] = { "autoSell", "junkReview", "merchantSearch", "sellProtect", "sellPlan", "autoRepair", "repairGuild", "repairForecast", "vendorSummary", "vendorStack", "vendorKnown", "trainAll", "restockOn" },
    ["Bags and items › Mail"] = { "mailTools", "mailAlts", "mailButton", "mailRulesOn", "mailCloth", "mailLeather", "mailOre", "mailHerbs", "mailCooking", "mailElemental", "mailEnchanting", "mailGems", "mailPotions", "mailHistory" },
    ["Bags and items › Auction and trade"] = { "auctionMemory", "auctionScan", "sellHints", "otherAddonPrices", "goldPriceChart", "goldScanRemind", "auctionHelper", "goldUndercutVisit", "chatLinkPrice", "tradeLog" },     -- (15.5: goldUndercutVisit, chatLinkPrice)
    ["Bags and items › Professions"] = { "craftBar", "profCooldowns", "skillUps" },
    ["Bags and items › Gold and farming"] = { "farming", "goldLedger", "goldActivity", "goldBuybackWarn", "goldLogoutLine", "goldStaleHide", "goldReagentCheck" },     -- (16.0)
    ["Quests and map › Quests"] = { "questTracker", "questRewards", "trackerZones", "trackerCompact", "questLog", "quests", "autoQuest", "gossipOne", "shareRoute", "followLeaderRoute",
                                    "plannerGroupCode", "plannerReplayPlan", "plannerNextTrain", "plannerTurninBatch", "plannerAltLight" },     -- (16.0)
    ["Quests and map › Minimap"] = { "minimap", "minimapRound", "minimapDiamond", "starcutMinimap", "minimapSky", "minimapGemsRow", "buttonBag", "launcher", "minimapPlanner", "minimapGold", "mapTracking", "mapPing", "minimapZoneLevels", "rareAlert", "rareMemory" },
    ["Quests and map › Info bar"] = { "infobar", "infobarExtras", "infobarPlugins", "clock12", "clockServer" },
    ["Quests and map › World map and travel"] = { "mapCoords", "mapGroup", "smallMap", "mapWindowed", "flightTimer" },
    ["Quests and map › Progress"] = { "goalsPanel", "loginBriefing", "briefMailExpiry", "weeklyRecap", "milestones", "lifetimeStats", "holidayJobs", "repFollow", "petCare", "reagentWatch" },
    ["Chat and people › Chat"] = { "chat", "chatSkin", "chatExtras", "chatClassColors", "chatHighlight", "chatNameSound", "chatHistory", "chatEditTop", "chatButtons", "chatKeywords", "chatSpam", "chatHide", "spamSuggest", "shortCommands" },
    -- (14.0) the bubbles on a section of their own: the look first, then what they mark, then what quiets them
    ["Chat and people › Chat bubbles"] = { "chatBubbles", "bubbleNames", "bubbleClassName", "bubbleShapes", "bubbleMotion", "bubbleMood", "bubbleEmoteIcons", "bubbleEmoteSoft", "bubbleOwnBar", "bubbleTyping", "bubbleThreads", "bubblePortraits",
                                          "bubbleNameGlow", "bubbleKeywords", "bubbleCalls", "bubbleFriends", "bubbleTarget", "bubbleMarkers", "bubbleQuest", "bubbleLanguage", "bubbleLetters", "bubbleShorthand",
                                          "bubbleQuietRepeats", "bubbleRepeatCount", "bubbleBossBig", "bubbleFold", "bubbleIgnored", "bubbleHideRaid", "bubbleHideCity",
                                          "bubbleSound", "bubbleParty", "bubbleClicks", "speechNotes",
                                          "bubbleGroupNotes", "bubbleWhisperPeek", "bubbleMyEmotes", "bubbleChimes", "bubbleRoleplay",   -- (14.0)
                                          "bubbleVendorQuiet", "bubbleOutline", "bubbleSpeak" },
    ["Chat and people › Whispers and invites"] = { "whisperWindow", "whisperKeep", "chatNames", "autoInvite", "whisperInvite", "whisperInviteAll", "declineDuels" },
    ["Chat and people › Player tooltips"] = { "playerTips", "tipTitle", "tipRealm", "tipGuild", "tipGuildRank", "tipLevel", "tipFaction", "tipPvP", "tipHealthBar", "tipTarget", "tipRole", "tipFriend", "tipHealth", "tipCombatHide" },
    ["Chat and people › People"] = { "friendColors", "playerNotes", "recentMates", "groupNotices", "guildNotices", "partyQuestShare", "guildEventRemind", "partyStepShare", "lootNoteShare" },
    ["Done for you › Around the game"] = { "fastLoot", "deleteFill", "skipCinematics", "autoStand", "autoDismount", "autoRes", "autoSummon", "fishingMode" },
    ["Done for you › Game settings"] = { "tweakCamera", "tweakErrorVoice", "tweakBgSound", "tweakScreenshot", "tweakAutoLoot", "tweakLootMouse", "tweakSelfCast", "tweakPlateRange", "tweakPlateStack", "tweakPlateTarget", "tweakPlateDim", "tweakCameraFollow", "tweakWeather", "tweakBgFps", "tweakTutorials", "tweakProfanity", "tweakMusic", "tweakAmbience", "tweakDeathGrey", "tweakGlow", "talkingHeadHide", "talkingHeadMove" },
    ["Layout and profiles › Moving and scale"] = { "pixelPerfect", "snapWindows", "posPerScreen" },     -- (14.5: the two places switches)
    ["Accessibility › Help and problems"] = { "packVersionLine16", "dataSizeWatch16" },     -- (16.0)
}
-- (16.0, batch D) bars, chat, tooltips, layout and reading: their switches' places, their own rows and where those go.
do
    local place = {
        ["Frames and bars › Action bars"] = { "barCdStyle16", "barIdleFade16" },
        ["Bags and items › Item tooltips"] = { "tipCompact16", "tipStatDiff16" },
        ["Chat and people › Chat"] = { "chatTabCounts16" },
        ["Chat and people › Whispers and invites"] = { "whisperDetails16" },
        ["Accessibility › Seeing"] = { "readingRulerGame16" },
        ["Accessibility › Focus and calm"] = { "errorsShort16" },
        ["Quests and map › Info bar"] = { "durabilityLow16" },
        ["Quests and map › Quests"] = { "trackerBars16" },
        ["Layout and profiles › Moving and scale"] = { "moveGuides16", "edgeDock16", "errorsMove16" },
    }
    for sec, keys in pairs(place) do
        PLACE[sec] = PLACE[sec] or {}
        for _, k in ipairs(keys) do PLACE[sec][#PLACE[sec] + 1] = k end
    end
    local rows = {
        barCdSize16 = { kind = "slider", label = "Cooldown number size", min = 10, max = 24, step = 1, default = 15, apply = After("ApplyCooldownStyle16"),
                        desc = "How big the countdown numbers on your action buttons are, while their outline is on." },
        barCdMin16 = { kind = "slider", label = "Cooldown numbers from (seconds)", min = 0, max = 10, step = 1, default = 0, apply = After("ApplyCooldownStyle16"),
                       desc = "A cooldown shorter than this shows no numbers, only its sweep. 0 shows numbers on every cooldown." },
        barIdleAlpha16 = { kind = "slider", label = "Dimmed bar strength %", min = 10, max = 90, step = 5, default = 40,
                           desc = "How strong your action bars stay out of a fight while dimming is on. They come back as you point at one or a fight starts." },
        tipPlace16 = { kind = "cycle", label = "Where tooltips go", choices = { "game", "cursor", "corner", "beside" }, default = "game",
                       names = { game = "As the game has it", cursor = "At the mouse", corner = "In a corner", beside = "Beside what I point at" },
                       desc = "Where the game's own tooltips show: where the game puts them, at the mouse, in a corner of the screen you choose below, or beside the window or button you point at. In a fight they stay where the game puts them." },
        tipCorner16 = { kind = "cycle", label = "Tooltip corner", choices = { "BOTTOMRIGHT", "BOTTOMLEFT", "TOPRIGHT", "TOPLEFT" }, default = "BOTTOMRIGHT",
                        names = { BOTTOMRIGHT = "Bottom right", BOTTOMLEFT = "Bottom left", TOPRIGHT = "Top right", TOPLEFT = "Top left" },
                        desc = "The corner tooltips go to when Where tooltips go is In a corner." },
        chatStamps16 = { kind = "cycle", label = "Chat timestamps", choices = { "game", "off", "short", "full" }, default = "game", apply = After("ApplyChatStamps16"),
                         names = { game = "As the game has them", off = "Off", short = "Short (12:04)", full = "Full (12:04:31)" },
                         desc = "The time before each chat line, in a faint color so the words stand out. As the game has them leaves the game's own setting alone." },
        moveGrid16 = { kind = "slider", label = "Snap grid size", min = 4, max = 64, step = 4, default = 8,
                       desc = "In move mode, panels snap to a grid this many units apart (hold Shift to place freely). Its lines show only while you move panels." },
        hitAreas32 = { kind = "check", label = "Even bigger hit areas", apply = After("ApplyHitAreas"),
                       desc = "With Bigger hit areas on, every small button of the add-on takes a click from at least 32 units across." },
    }
    for k, v in pairs(rows) do ns.settingRows[k] = v end
    ns.settingsNest.barCdSize16, ns.settingsNest.barCdMin16 = "barCdStyle16", "barCdStyle16"
    ns.settingsNest.barIdleAlpha16, ns.settingsNest.hitAreas32 = "barIdleFade16", "bigHitAreas"
    ns.settingsNest.whisperDetails16 = "whisperWindow"
    local into = {
        ["frames:Action bars"] = { "barCdSize16", "barCdMin16", "barIdleAlpha16" },
        ["items:Item tooltips"] = { "tipPlace16", "tipCorner16" },
        ["chat:Chat"] = { "chatStamps16" },
        ["layout:Moving and scale"] = { "moveGrid16" },
        ["access:Hands and keys"] = { "hitAreas32" },
    }
    for _, cat in ipairs(ns.settingsCategories) do
        for _, sec in ipairs(cat.sections or {}) do
            local add = into[cat.id .. ":" .. sec.title]
            if add then
                sec.rows = sec.rows or {}
                for _, r in ipairs(add) do sec.rows[#sec.rows + 1] = r end
            end
        end
    end
end
-- (Theme by place's switch is on its own section, with the places: it is the same setting.)
ns.featurePlace = PLACE
-- (16.0, batch C) the new switches, and the rows beside them, in their sections
do
    local add = {
        ["Frames and bars › Numbers on frames"] = { "numberHalo16" },
        ["Frames and bars › Your frames"] = { "totCompact16", "auraRole16", "castSchool16" },
        ["Frames and bars › Party, boss and arena"] = { "rangeFade16", "raidClassRim16" },
        ["Frames and bars › Nameplates"] = { "plateStack16" },
        ["Combat › Alerts and warnings"] = { "lowHealthEdge16" },
        ["Accessibility › Focus and calm"] = { "combatClean16" },
        ["Accessibility › Hearing"] = { "cueLowHealth16", "cueAggro16", "cueKickReady16" },
    }
    local rows = {
        ["Frames and bars › Numbers on frames"] = { "combatNumSize16" },
        ["Frames and bars › Party, boss and arena"] = { "rangeFadeAlpha16", "rangeFadeTest16" },
        ["Frames and bars › Raid frames"] = { "roleCorner16" },
        ["Frames and bars › Nameplates"] = { "plateStackWorld16", "plateStackDungeon16", "plateStackRaid16", "plateStackPvP16" },
        ["Combat › Alerts and warnings"] = { "rangeDotPlace16" },
        ["Accessibility › Hearing"] = { "soundCuesHear16" },
        ["Look and themes › Away and screenshots"] = { "afkStyle" },
    }
    for place, keys in pairs(add) do
        PLACE[place] = PLACE[place] or {}
        for _, k in ipairs(keys) do table.insert(PLACE[place], k) end
    end
    for _, cat in ipairs(ns.settingsCategories) do
        for _, sec in ipairs(cat.sections or {}) do
            local more = rows[cat.title .. " › " .. sec.title]
            if more then
                sec.rows = sec.rows or {}
                for _, r in ipairs(more) do table.insert(sec.rows, r) end
            end
        end
    end
    local nest = ns.settingsNest
    nest.rangeFadeAlpha16, nest.rangeFadeTest16 = "rangeFade16", "rangeFade16"
    nest.plateStackWorld16, nest.plateStackDungeon16, nest.plateStackRaid16, nest.plateStackPvP16 = "plateStack16", "plateStack16", "plateStack16", "plateStack16"
    nest.rangeDotPlace16 = "rangeDot"
    nest.afkStyle = "afkScreen"
    nest.bubbleGroupNotes, nest.bubbleWhisperPeek = "speechNotes", "speechNotes"     -- (16.2.1) notes of their own need Speech notes on
end

-- (16.0, batch F) the analytics and Workbench extras, after the switches they sit with
for sec, keys in pairs({
    ["Combat › Damage and threat"] = { "fightGaps16", "fightTools16", "deathPatterns16" },
    ["Quests and map › Progress"] = { "sinceLast16", "personalBests16", "sessionNudge16", "monthlyRecap16", "zonePace16" },
    ["Bags and items › Professions"] = { "craftPlan16", "shopList16", "recipeFinder16", "gatherRoute16", "craftRequests16", "profMilestones16" },
}) do
    PLACE[sec] = PLACE[sec] or {}
    for _, key in ipairs(keys) do PLACE[sec][#PLACE[sec] + 1] = key end
end

-- (14.0) A section's rows in the order shown: those named in `first` (in that order), then those in `rest`, then the others; each row
-- of ns.settingsNest straight under its own. With `fold`, the rows after the first ones (and theirs) wait under
-- "More..." (the second value: how many come before it). Every row stays in the list, for the search.
function ns.SettingsOrder(rows, first, fold, rest)
    local has, order, used, out = {}, {}, {}, {}
    for _, r in ipairs(rows) do has[r] = true end
    for _, r in ipairs(first or {}) do if has[r] and not used[r] then order[#order + 1] = r; used[r] = true end end
    local nFirst = #order
    for _, r in ipairs(rest or {}) do if has[r] and not used[r] then order[#order + 1] = r; used[r] = true end end
    for _, r in ipairs(rows) do if not used[r] then order[#order + 1] = r; used[r] = true end end
    local function Parent(r) local p = ns.settingsNest[r]; p = p and p:gsub("^!", ""); return (p and has[p]) and p or nil end
    local placed, foldAt = {}, nil
    local function Put(r)
        if placed[r] then return end
        placed[r] = true
        out[#out + 1] = r
        for _, c in ipairs(order) do if Parent(c) == r then Put(c) end end
    end
    for i, r in ipairs(order) do
        if not Parent(r) then Put(r) end
        if i == nFirst then foldAt = #out end
    end
    for _, r in ipairs(order) do Put(r) end                  -- (a row whose own is nested in it in turn: never lost)
    if not fold or not first or (foldAt or 0) >= #out then foldAt = nil end
    return out, foldAt
end

-- Each section gets its feature switches in front of its other rows, and an id: "category:Section".
for _, cat in ipairs(ns.settingsCategories) do
    for _, sec in ipairs(cat.sections or {}) do
        sec.id = cat.id .. ":" .. sec.title
        sec.category = cat
        local keys = PLACE[cat.title .. " › " .. sec.title]
        local rows = {}
        for _, key in ipairs(keys or {}) do rows[#rows + 1] = key end
        for _, name in ipairs(sec.rows or {}) do rows[#rows + 1] = name end
        sec.rows, sec.foldAt = ns.SettingsOrder(rows, sec.first, sec.fold, sec.rest)
        sec.keys = keys or {}
    end
end

-- Found by id ("look:Accessibility"), or by a page of the window and one of its headings.
function ns:SettingsSection(id)
    for _, cat in ipairs(ns.settingsCategories) do
        if cat.id == id and cat.home then return cat end
        for _, sec in ipairs(cat.sections or {}) do if sec.id == id then return sec end end
    end
end
function ns:SettingsCategory(id)
    for _, cat in ipairs(ns.settingsCategories) do if cat.id == id then return cat end end
end
-- The section a feature's switch, or one of the rows above, is in.
function ns:SectionOfRow(name)
    for _, cat in ipairs(ns.settingsCategories) do
        for _, sec in ipairs(cat.sections or {}) do
            for _, r in ipairs(sec.rows) do if r == name then return sec end end
        end
    end
end

-- What is new in this version: shown with a NEW tag until the section has been opened once.
ns.settingsNewIn = "12.2"
function ns:SectionIsNew(sec)
    if type(sec) ~= "table" or not sec.new then return false end
    if not tostring(ns.version or ""):find("^" .. ns.settingsNewIn:gsub("%.", "%%.")) then return false end
    local seen = type(ns.root) == "table" and ns.root.seenNew
    return not (type(seen) == "table" and seen[sec.id])
end
function ns:SeeSection(sec)
    if type(sec) ~= "table" or not sec.new or type(ns.root) ~= "table" then return end
    ns.root.seenNew = type(ns.root.seenNew) == "table" and ns.root.seenNew or {}
    ns.root.seenNew[sec.id] = true
end

-- Home: the quick switches, a card each.
ns.homeQuick = { "unitFrames", "actionBars", "raidFrames", "minimap", "bagWindow", "chatSkin", "damageMeter", "threatMeter" }


-- Presentation-only navigation. Original section IDs and original category ownership
-- remain intact for commands, bookmarks, search, reset and the advanced settings view.
local focused = {
    { id="home", title="Home", home=true },
    { id="focus:appearance", title="Appearance", icon="caticons\\look.tga", ids={"look:Themes", "look:Accent and lettering", "look:Game windows", "look:Sounds and notifications"} },
    { id="focus:starcut", title="Starcut Studio", icon="caticons\\frames.tga", ids={"frames:Starcut Studio", "frames:Starcut"} },
    { id="focus:hud", title="HUD", icon="caticons\\frames.tga", ids={"frames:Your frames", "frames:Action bars", "frames:Numbers on frames", "quests:Info bar", "items:Bags and bank", "items:Bag sections", "combat:Cooldowns"} },
    { id="focus:group", title="Groups and raids", icon="caticons\\groups.tga", ids={"frames:Party, boss and arena", "frames:Raid frames", "combat:Damage and threat"} },
    { id="focus:world", title="World", icon="caticons\\quests.tga", ids={"quests:Minimap", "frames:Nameplates", "items:Item tooltips", "chat:Chat", "chat:Chat bubbles", "chat:Player tooltips", "quests:Quests", "quests:World map and travel"} },
    { id="focus:layout", title="Layout and profiles", icon="caticons\\layout.tga", ids={"layout:Moving and scale", "layout:Profiles"} },
    { id="focus:access", title="Accessibility", icon="caticons\\access.tga", ids={"access:Seeing", "access:Hearing", "access:Flashing and motion", "access:Focus and calm", "access:Reading aloud", "access:Hands and keys", "access:Share"} },
    { id="focus:system", title="System", icon="caticons\\tools.tga", ids={"access:Help and problems", "auto:Game settings"} },
}
local focusedByID, focusedBySection = {}, {}
for _, group in ipairs(focused) do
    focusedByID[group.id] = group
    group.sections = {}
    for _, id in ipairs(group.ids or {}) do
        local section = ns:SettingsSection(id)
        if section then
            group.sections[#group.sections+1] = section
            focusedBySection[id] = group
        end
    end
end
function ns:ReforgedNavigation() return focused end
function ns:ReforgedNavGroup(id) return focusedByID[id] end
function ns:ReforgedSectionGroup(section) return section and focusedBySection[section.id] end
