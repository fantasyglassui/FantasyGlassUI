-- Part of Fantasy Glass UI, kept in a second folder that the game loads only when it is needed (the
-- first time the options, the setup or the self-check is asked for). The main add-on shares its
-- table as the global FantasyGlassUI; everything here hangs off that.
local ns = _G.FantasyGlassUI
if type(ns) ~= "table" then return end
local O = ns.optUI

-- Feature switches, grouped. Each needs a reload to take effect.
-- Every switch on the Features tab: three columns, each a flat list in the order shown. (Presets,
-- the setup and the self-check walk these lists, so they stay flat; the headings that break each
-- column into sections are listed separately, just below.)
local groups = {
    { "Frames, bars and nameplates", {
        { "unitFrames",     "Unit frames" },
        { "ufParty",        "Party frames" },
        { "ufPartyPets",    "Party frames: their pets" },     -- (15.5)
        { "ufBoss",         "Boss frames" },
        { "ufBossCompact",  "Boss frames: compact" },     -- (15.0)
        { "ufArena",        "Arena enemy frames" },
        { "ufFocusTarget",  "Focus's target frame" },
        { "ufThemeBars",    "Bars in the theme's colors" },
        { "ufLowHealth",    "Low health tint" },
        { "raidLowHealth",  "Low health tint on raid frames" },     -- (15.5)
        { "myAggroRim",     "My frame's rim when I have aggro" },     -- (15.5)
        { "starcutFramesOnly", "Starcut on frames only" },
        { "starcutContrast", "High-contrast Starcut" },     -- (15.0, idea 145)
        { "starcutSpellsTalents", "Starcut on spells and talents" },     -- (15.5, idea 145)
        { "starcutMotion",  "Starcut animations" },
        { "starcutCalmFights", "No Starcut animations in fights" },        { "starcutAuras",   "Starcut buffs and debuffs" },
        { "starcutControls", "Starcut on buttons and switches" },
        { "ufForecast",     "Incoming heals and shields on frames" },        { "frameBadges",    "Signs in diamonds on group frames" },
        { "plateMarks",     "Marks on nameplates" },
        { "starcutGems",    "Starcut gem moments" },
        { "starcutFacetLight", "Starcut facet light" },
        { "starcutGemsMore", "More status gems under the minimap" },
        { "lockoutGem155",  "Lockout reset gem under the minimap" },     -- (15.5)
        { "starcutOrnaments", "Starcut collar on every theme" },
        { "starcutGlowAccent", "Starcut bar glow in your accent" },
        { "starcutRaceArt", "Race art in Starcut diamonds" },
        { "starcutBadges",  "Level and PvP badges on the diamonds" },
        { "starcutThreatRing", "Threat light round the diamonds" },
        { "raidFrames",     "Raid frames" },
        { "raidHealerMode", "Raid frames: healer mode" },     -- (14.5)
        { "raidSizeLayouts15", "Layouts: one each for raids of 10, 20 and 40" },     -- (15.0)
        { "powerText",      "Resource % on frames & nameplates" },
        { "healthNumbers",  "Health as numbers, not %" },
        { "powerNumbers",   "Mana & resources as numbers, not %" },
        { "xpNumbers",      "XP & reputation as numbers, not %" },
        { "playerCast",     "Player cast bar" },
        { "craftBar",       "Crafting bar & profession icons" },
        { "swingTimer",     "Swing timers" },
        { "consumeBar",     "Consumables bar" },
        { "auraBars",       "Buff & debuff bars" },
        { "xpBar",          "XP / reputation bar" },
        { "mirrorBars",     "Breath & fatigue bar" },
        { "combatTimer",    "Combat timer" },
        { "nameplates",     "Nameplates" },
        { "plateQuest",     "Nameplates: quest marks" },
        { "plateExtras",    "Nameplate casts & debuffs" },
        { "plateHealth",    "Nameplate health text" },
        { "plateHealthPlate", "Nameplate health text on a dark plate" },     -- (14.5)
        { "plateThreatClear", "Nameplates: clearer threat edges" },          -- (15.0)
        { "plateCastImportant", "Nameplate casts: important spells only" },     -- (14.5)
    } },
    { "Action bars", {
        { "actionBars",     "Action bars" },
        { "barEngine", "Fantasy Glass action bars" },
        { "cooldownText",   "Cooldown numbers" },
        { "barHotkeys",     "Action bars: key text" },
        { "barMacroNames",  "Action bars: macro names" },
        { "barButtonStates", "Action buttons in the theme" },
        { "barReadyFlash",  "Action buttons: ready flash" },
        { "barTextPlates",  "Action buttons: text plates" },
    } },
    { "Combat and groups", {
        { "roleHUD",        "Role HUD" },
        { "classBar",       "Class resources (under your frame)" },
        { "classResource",  "Class resource you design (Bars and frames)" },
        { "totems",         "Totem timers" },
        { "imbueReminder",  "Weapon imbue reminder" },
        { "aggroWarn",      "Aggro warning (in groups)" },
        { "customAlerts", "Custom alerts" },
        { "speakAlerts", "Spoken alerts" },
        { "cdTimeline", "Cooldown timeline" },
        { "cooldownPulse",  "Cooldown pulse" },
        { "rotationHelper", "Rotation helper: the next ability" },     -- (15.0)
        { "buffAlerts",     "Buff alerts" },
        { "lootBook",       "Loot browser: what bosses drop" },
        { "lootBossTip",    "Boss tooltips: what it drops for me" },
        { "threatMeter",    "Threat meter (in groups)" },
        { "threatCompact",  "Threat meter: compact while I tank" },     -- (14.5)
        { "farming",        "Farming sessions (/fgui farm)" },
        { "runLog",         "Run log: dungeon and raid times (/fgui runs)" },
        { "runSummary15",   "Run log: one line after each run" },     -- (15.0)
        { "roleWarn15",     "Dungeon groups: say when there is no tank or healer" },     -- (15.0)
        { "runSplits155",   "Run log: splits against my best run" },     -- (15.5)
        { "entranceCheck155", "Dungeons: a check at the entrance" },     -- (15.5)
        { "groupLoot",      "Whose upgrade: boss drops in a group" },
        { "gearCheck",      "Group gear check (/fgui gear)" },
        { "lifetimeStats",  "Lifetime stats (/fgui stats)" },
        { "damageMeter",    "Damage meter (if available)" },
        { "meterDock",      "Damage meter: drawer on the chat box" },
        { "meterAuto",      "Damage meter: open in combat" },
        { "combatAlert",    "Combat start and end alerts" },
        { "raidTools",      "Raid tools panel" },
        { "hideRaidManager", "Hide the game's raid manager" },
        { "groupCDs",       "Group cooldowns panel" },
        { "shareCons155",   "Share my consumables with my group" },     -- (15.5)
        { "groupCDsByTime", "Group cooldowns: by time left" },     -- (14.5)
        { "kickRotation",   "Interrupt rotation" },
        { "bossNotes",      "Boss notes" },
        { "mobNoteNear155", "Monster notes: say them as the monster comes into view" },     -- (15.5)
        { "bossNoteSpeak",  "Boss notes: read aloud on the pull" },     -- (15.0, idea 143)
        { "deathRecap",     "Death recap" },
        { "wipeReview",     "Wipe review (/fgui wipe)" },     -- (14.5)
        { "procAlerts",     "Proc alerts" },     -- (15.0)
        { "procAlertSound", "Proc alerts: a sound" },     -- (15.0)
        { "powerTicks",     "Power ticks and the five-second rule" },     -- (15.0)
        { "comboPlanner",   "Combo point planner" },     -- (15.0)
        { "rangeDot",       "Range dot by the target" },     -- (15.0)
        { "healAssign",     "Raid frames: mark the tanks I heal" },     -- (15.0)
        { "aggroByRole",    "Aggro warning: by my role" },     -- (15.0)
        { "castLatency",    "Cast bar: latency marker" },     -- (15.0)
        { "fightLog",       "Fight log: my damage by ability (/fgui fights)" },     -- (15.0)
        { "interruptLine",  "Fight log: my interrupts in chat" },     -- (15.0)
        { "fightDetails",   "Fight log: what I pressed, cooldowns and healing" },     -- (15.5)
        { "fightGaps16",    "Fight log: gaps with nothing cast" },     -- (16.0)
        { "fightTools16",   "Fight log: compare and copy fights" },     -- (16.0)
        { "deathPatterns16", "Death patterns (/fgui deaths)" },     -- (16.0)
        { "buffCoverage",   "Raid frames: mark missing buffs I can give" },
        { "enemyCDs",       "Enemy trinket, interrupt and dispel cooldowns" },
        { "bgPanel",        "Battleground objectives and timers" },     -- (15.0)
        { "bgScore",        "Battleground score on the panel" },     -- (15.5)
        { "pvpNearWarn",    "Warn me when an enemy player is near" },     -- (15.0)
        { "mountButtons",   "Mount and pet buttons" },
        { "madeByTip",      "Tooltips: who of your characters can make it" },
        { "totemBar",       "Totem bar (Shamans)" },
        { "acceptShared",   "Accept setups other players send me" },
        { "buffMissing",    "Missing buff reminder" },
        { "auraFilter",     "Buff filter & my debuffs rimmed" },
        { "focusCastAlert", "Focus cast alert" },
        { "castWatch",      "Cast watch: spells to interrupt" },     -- (15.5)
        { "groupLowSound",  "A sound when a group member runs low" },     -- (15.5)
        { "executeLine",    "Execute line on the target" },
        { "executeClass",   "Execute line: my class's own share" },     -- (14.5)
        { "locAlert",       "Loss-of-control alert" },
        { "bossTimer",      "Boss and dungeon timer" },
        { "pullTimerBar",   "Pull countdown as a timer bar" },     -- (14.5)
        { "pullCheck",      "Before the pull: missing food, flask or oil" },     -- (14.5)
        { "quickKeys",      "Keys for my best potion and food" },
        { "travelBar",      "Travel bar" },
        { "homeKey",        "Home key (best way home)" },
        { "openAll",        "Open-all button" },
    } },
    { "Minimap and info bar", {
        { "minimap",        "Minimap" },
        { "minimapRound",   "Minimap: round" },
        { "minimapDiamond", "Minimap: diamond" },
        { "starcutMinimap", "Minimap: Starcut plates and gems" },
        { "minimapSky",     "Minimap: Celestial sun and moon" },          -- (14.5)
        { "minimapGemsRow", "Minimap: status gems under a round map" },   -- (14.5)
        { "pixelPerfect",   "Pixel-perfect scale" },
        { "buttonBag",      "Minimap button collector" },
        { "launcher",       "Minimap button for these options" },
        { "minimapPlanner", "Minimap button for the route planner" },
        { "minimapGold",    "Minimap button for ways to make gold" },
        { "mapCoords",      "Coordinates on the world map" },
        { "rareAlert",      "Rare spawn alert" },
        { "rareMemory", "Rare spawn memory on the map" },
        { "mapTracking",    "Minimap: right-click for tracking" },
        { "mapPing",        "Minimap: who pinged" },
        { "minimapZoneLevels", "Minimap: zone level ranges" },
        { "mapGroup",       "World map: group in class colors" },
        { "smallMap",       "Smaller world map" },
        { "mapWindowed",    "Always open the world map windowed" },
        { "flightTimer",    "Flight timer" },
        { "infobar",        "Info bar" },
        { "infobarExtras",  "Info bar: bags, friends, guild" },
        { "infobarPlugins", "Info bar: other add-ons' data" },
        { "clock12",        "Clock: 12-hour" },
        { "clockServer",    "Clock: server time" },
    } },
    { "Windows, tooltips and quests", {
        { "windows",        "Windows & menus" },
        { "spellbook",      "Spellbook" },
        { "characterWindow", "Character window" },
        { "equipSets",      "Character window: gear set buttons" },
        { "setOnFrame",     "Gear set name over my player frame" },
        { "specButtons",    "Character window: talent set buttons" },
        { "enchantCheck",   "Character window: missing enchants" },
        { "inspectLevels",  "Item levels when inspecting" },
        { "moveWindows",    "Drag the game's windows" },
        { "toolWindowsTheme", "Planner and gold windows in your theme" },
        { "tooltip",        "Tooltips" },
        { "tipHeader",      "Tooltips: heading plate" },
        { "itemCounts",     "Item counts in tooltips" },
        { "tooltipExtras",  "Item level & price in tooltips" },
        { "tooltipIDs",     "Item & spell IDs in tooltips" },
        { "playerTips",     "Player tooltips: choose the lines" },
        { "tipTitle", "Player tooltips: title in the name" },
        { "tipRealm", "Player tooltips: realm in the name" },
        { "tipGuild", "Player tooltips: guild" },
        { "tipGuildRank", "Player tooltips: guild rank" },
        { "tipLevel", "Player tooltips: level, race and class" },
        { "tipFaction", "Player tooltips: faction" },
        { "tipPvP", "Player tooltips: PvP" },
        { "tipHealthBar", "Player tooltips: health bar" },
        { "tipTarget", "Player tooltips: who they target" },
        { "tipRole", "Player tooltips: role in your group" },
        { "tipFriend", "Player tooltips: friend or guild mate" },
        { "tipHealth", "Player tooltips: health in numbers" },
        { "tipCombatHide", "Player tooltips: hide during fights" },
        { "questTracker",   "Quest tracker" },
        { "goalsPanel", "Goals panel" },
        { "petCare", "Pet care reminder" },
        { "reagentWatch", "Reagent watch" },
        { "leaveTownCheck", "Leaving town: ammo, pet food, shards, poisons" },     -- (15.5)
        { "questRewards", "Quest tracker: rewards" },
        { "trackerZones",   "Quest tracker: by zone" },                   -- (14.5)
        { "trackerCompact", "Quest tracker: compact" },                   -- (14.5)
        { "shareRoute",     "Share my route step with my party" },        -- (15.0)
        { "followLeaderRoute", "Show the leader's route step" },          -- (15.0)
        { "plannerGroupCode", "Route: plan with friends' group codes" },     -- (16.0)
        { "plannerReplayPlan", "Route: planned against played" },     -- (16.0)
        { "plannerNextTrain", "Route: level-up preview" },     -- (16.0)
        { "plannerTurninBatch", "Route: hand in together at one quest giver" },     -- (16.0)
        { "plannerAltLight", "Route: lighter for alts" },     -- (16.0)
        { "questLog",       "Quest log (L / /ql)" },
        { "quests",         "Quest banners & reward hint" },
        { "questSounds",    "Quest sounds" },
        { "autoQuest",      "Auto accept/turn in quests" },
    } },
    { "Look, sounds and notifications", {
        { "barTexture",     "Glossy bar texture" },
        { "themeByPlace", "Theme by place" },
        { "zoneThemes",     "Zone themes" },                              -- (15.0)
        { "weatherSky",     "Celestial sky follows the weather" },        -- (15.0)
        { "dayLight",       "Day and night light" },                      -- (15.0)
        { "themeHoverLive", "Try themes on as you point at them" },       -- (15.0)
        { "borderShimmer",  "Slow shimmer on window borders" },           -- (15.0)
        { "showcaseFrame",  "Screenshot mode: a themed frame" },          -- (15.0)
        { "seasonDecor",    "Seasonal decorations on frames" },           -- (15.5)
        { "sigEverywhere16", "Signature pieces on the game's windows" },  -- (16.0)
        { "sigMinimap16",   "Minimap ring in the design's colours" },     -- (16.0)
        { "sigDayNight16",  "Signature day versions by day" },            -- (16.0)
        { "sigHighContrast16", "Signature designs in high contrast" },    -- (16.0)
        { "sigQuiet16",     "Quiet Signature designs" },                  -- (16.0)
        { "sigSplash16",    "Splash, AFK and screenshot frame in the design" },     -- (16.0)
        { "sigLevelUp16",   "A quiet level-up moment" },                  -- (16.0)
        { "sigSounds16",    "Quiet sounds per design" },                  -- (16.0)
        { "minimapRing17",  "Slim minimap ring" },                        -- (17.0)
        { "barDivider17",   "Divider over the action bar" },              -- (17.0)
        { "glassPanels17",  "Chat and quests on readable glass" },        -- (17.0)
        { "follow17",       "Every panel in the 17.0 design" },           -- (17.0)
        { "zoneMood16",     "Zone moods: a slight tint by place" },       -- (16.0)
        { "themeAccountDefault16", "Account theme for new characters" },  -- (16.0)
        { "glassFrost",     "Frosted edge on glass panes" },
        { "themeMotion",    "Gentle motion in the theme" },
        { "themeFonts",     "Lettering follows the theme" },
        { "themeNumbers",   "Numbers follow the theme" },
        { "themeQuality",   "Item quality colors fitted to the theme" },
        { "nightMode",      "Night mode: the brightest parts dimmed" },
        { "colorblindAccent", "Color-blind-safe accent" },
        { "themeOfWeek",    "Theme of the week at login" },
        { "themeDetails",   "Theme details" },
        { "themeChrome",    "Window chrome by family" },
        { "modalTint",      "Dim the screen behind questions" },
        { "secondAccent",   "Second accent" },
        { "headerLift",     "Lighter window headers" },
        { "glassWorldTint", "Glass tints the world behind it" },
        { "headingCaps",    "Headings in capitals" },
        { "themeRaidLock",  "Theme lock in raids" },
        { "loginSplash", "Login splash" },
        { "loginLine",   "\"Loaded\" line in chat at login" },
        { "packVersionLine16", "Packs: say when a version does not match" },     -- (16.0)
        { "dataSizeWatch16", "Saved data: say when a part grows too big" },     -- (16.0)
        { "dailyTip",    "A tip a day at login" },     -- (15.0)
        { "loginBriefing", "Login briefing: what is waiting" },
        { "briefMailExpiry", "Login briefing: mail about to leave" },     -- (15.5)
        { "weeklyRecap",   "Weekly recap" },
        { "milestones",     "Milestones: a notice when one is reached" },
        { "sinceLast16",    "Since last time: a card after days away" },     -- (16.0)
        { "personalBests16", "Personal bests (/fgui bests)" },     -- (16.0)
        { "sessionNudge16", "Session length nudge" },     -- (16.0)
        { "monthlyRecap16", "Monthly recap (/fgui month)" },     -- (16.0)
        { "zonePace16",     "Levelling pace by zone" },     -- (16.0)
        { "bossGuide",      "Boss guide: abilities from the journal" },
        { "combatTextFont", "Combat text in your lettering" },
        { "rounded",        "Rounded corners (glass and sky)" },
        { "cursorRing",     "Ring round the mouse pointer" },
        { "quietErrors",    "Quieter red error line" },
        { "snapPanels",     "Panels snap to each other" },
        { "snapWindows",    "Windows snap to each other" },               -- (14.5)
        { "posPerScreen",   "Places kept for each screen size" },         -- (14.5)
        { "toasts",         "Notifications (loot, mail, warnings)" },
        { "captions",       "Captions for sounds" },
        { "captionsMore",   "Captions: stealth, boss spells and quests" },     -- (15.0, idea 151)
        { "combatCues",     "Sounds for low health, aggro and interrupts" },   -- (15.0, idea 142)
        { "guideVoice",     "Guide steps said aloud" },                        -- (15.5, idea 161)
        { "guideCues",      "Guide sounds: step done, changed, wrong way" },   -- (15.5, idea 167)
        { "readingRuler",   "Reading ruler in long windows" },                 -- (15.0, idea 149)
        { "dyslexiaSpacing", "More space between lines" },                     -- (15.0, idea 150)
        { "questSteps",     "Quest text in short steps" },                     -- (15.0, idea 153)
        { "readyAlert",     "Ready check alert" },
        { "queueAlert",     "Queue alert" },
        { "bgHelper",       "Battleground helper" },
        { "holidayJobs",    "Holidays on the checklist" },
        { "guildNotices",   "Guild and friend notices" },
        { "guildEventRemind", "Guild event reminders at login" },     -- (15.5)
        { "bossShot",       "Boss kill & achievement screenshots" },
        { "lootRoll",       "Loot roll frames" },
        { "rollAdvice",     "Loot rolls: light the button to press" },
        { "versionNotice",  "Tell me when an update is out" },
        { "afkScreen",      "AFK screen" },
        { "levelShot",      "Screenshot on level up" },
    } },
    { "Chat and people", {
        { "chat",           "Chat improvements" },
        { "chatSkin",       "Chat look" },
        { "chatExtras",     "Chat links & copy button" },
        { "chatClassColors", "Chat: class-colored names" },
        { "chatHighlight",  "Chat: highlight my name" },
        { "chatNameSound",  "Chat: sound when my name is said" },
        { "chatHistory",    "Chat: keep lines across a reload" },
        { "chatEditTop",    "Chat: typing bar above the chat" },
        { "chatButtons",    "Show the chat buttons" },
        { "chatBubbles",    "Chat bubbles" },
        { "bubbleNames",    "Names on chat bubbles" },
        { "bubbleMotion",   "Chat bubbles pop in" },
        { "bubbleNameGlow", "Chat bubbles: light up my name" },
        { "bubbleQuietRepeats", "Chat bubbles: quiet repeated lines" },
        { "bubbleBossBig",  "Chat bubbles: big boss yells" },
        { "bubbleKeywords", "Chat bubbles: light my keywords" },
        { "bubbleCalls",    "Chat bubbles: battleground calls" },
        { "bubbleLetters",  "Chat bubbles: every alphabet" },
        { "bubbleMarkers",  "Chat bubbles: raid marker icons" },
        { "bubbleFriends",  "Chat bubbles: mark friends" },
        { "bubbleLanguage", "Chat bubbles: name the language" },
        { "bubbleOwnBar",   "Chat bubbles: mark my own" },
        { "bubbleTyping",   "Typing dots for your party" },               -- (14.5)
        { "bubbleShapes",   "Chat bubbles: a shape for each theme" },
        { "bubbleEmoteIcons", "Chat bubbles: emote pictures" },
        { "bubbleTarget",   "Chat bubbles: mark my target" },
        { "bubbleSound",    "Chat bubbles: sound on yells" },
        { "bubbleRepeatCount", "Chat bubbles: count repeats" },
        { "bubbleClassName", "Chat bubbles: class in words" },
        { "bubbleEmoteSoft", "Chat bubbles: softer emotes" },
        { "bubbleIgnored",  "Chat bubbles: hide ignored players" },
        { "bubbleHideRaid", "Chat bubbles: hide in a raid group" },
        { "bubbleHideCity", "Chat bubbles: hide in cities" },
        { "bubbleMood",     "Chat bubbles: moods and treasures" },
        { "bubbleFold",     "Chat bubbles: fold long lines" },
        { "bubbleQuest",    "Chat bubbles: quest NPCs" },
        { "bubbleThreads",  "Chat bubbles: conversation threads" },
        { "bubblePortraits", "Chat bubbles: portraits" },
        { "bubbleShorthand", "Chat bubbles: explain shorthand" },
        { "bubbleParty",    "Chat bubbles: party lines by party frames" },
        { "bubbleClicks",   "Chat bubbles: Alt-click" },
        { "bubbleGroupNotes", "Chat bubbles: notes for my group's lines" },     -- (14.0)
        { "bubbleWhisperPeek", "Chat bubbles: whisper peek" },
        { "bubbleMyEmotes", "Chat bubbles: my emotes over me" },
        { "bubbleChimes",   "Chat bubbles: chimes" },
        { "bubbleRoleplay", "Chat bubbles: roleplay mode" },
        { "bubbleVendorQuiet", "Chat bubbles: quiet merchants" },
        { "bubbleOutline",  "Chat bubbles: outlined letters" },
        { "bubbleSpeak",    "Chat bubbles: read aloud" },
        { "speechNotes",    "Speech notes" },
        { "chatKeywords",   "Chat: keyword alerts" },
        { "chatSpam",       "Chat: hide repeated lines" },
        { "chatHide",       "Chat filters I write" },     -- (15.5)
        { "chatNames",      "Chat: Alt-click a name to invite" },
        { "whisperWindow",  "Whisper window" },
        { "shortCommands",  "Short commands (/rl, /rc, /tt)" },
        { "friendColors",   "Friends list in class colors" },
        { "playerNotes",    "Notes on players" },
        { "readyReport", "Ready-check report" },
        { "readySummary",   "Ready check in one line" },     -- (14.5)
        { "recentMates",    "Remember recent group mates" },
        { "groupNotices",   "Group join and leave notices" },
        { "rollTracker",    "Roll tracker" },
        { "partyQuestShare", "Share quest progress with my party" },     -- (15.0)
        { "partyStepShare", "Party check: share my guide step" },     -- (15.5)
        { "lootNoteShare",  "Share my wishlist with my group" },     -- (15.5)
        { "lootRulesNote",  "Loot rules when I join a group" },     -- (15.0)
        { "spamSuggest",    "Suggest spammers to ignore" },     -- (15.0)
        { "whisperKeep",    "Keep whispers between sessions" },     -- (15.0)
    } },
    { "Bags and bag rules", {
        { "bagWindow",      "One-window bags" },
        { "upgradeArrows",  "Upgrade arrows on loot and quest rewards" },
        { "upgradePrompt",  "Looted an upgrade: a button to put it on" },
        { "bankWindow",     "One-window bank" },
        { "storage",        "Remember bags & bank" },
        { "bagBoE",         "Bags: BoE tag on unbound gear" },
        { "bagJunkIcon",    "Bags: coin on junk" },
        { "bagCombatUse",   "Bags: use items in combat" },
        { "bagSetMark",     "Bags: mark gear set items" },
        { "bagBindMarks",   "Bags: mark account-bound items" },
        { "bagSoulboundMark", "Bags: mark soulbound gear" },
        { "bagQualityTint", "Bags: tint slots by quality" },             -- (15.0)
        { "reagentBars",    "Ammo and reagent bars" },                   -- (15.0)
        { "bagKeyring",     "Bags: the keyring as a Keys section" },     -- (15.5)
        { "questCleanAfter", "Quest items to clear after a turn-in" },   -- (15.5)
        { "bagPlacePerChar", "Bags: each character's own window places" },
        { "lootLog",        "Loot log" },
        { "profCooldowns", "Profession cooldowns" },
        { "skillUps",      "Profession leveling helper (Skill-ups)" },
        { "craftPlan16",   "Crafting plan for all my characters" },     -- (16.0, Workbench)
        { "shopList16",    "Shopping list for my crafting queues" },     -- (16.0, Workbench)
        { "recipeFinder16", "Recipe finder" },     -- (16.0, Workbench)
        { "gatherRoute16", "Gatherer's route on the map" },     -- (16.0, Workbench)
        { "craftRequests16", "Craft requests between my characters" },     -- (16.0, Workbench)
        { "profMilestones16", "Profession milestones" },     -- (16.0, Workbench)
        { "bagSecMine",     "Bags: my own rules" },
        { "bagSecUpgrades", "Bags: Upgrades section" },
        { "bagSecSets",     "Bags: Gear sets section" },
        { "bagSecBoE",      "Bags: Bind on equip section" },
        { "bagSecMats",     "Bags: materials by kind" },
        { "bagSecConsumables", "Bags: potions, food and scrolls apart" },
        { "bagSecRecipes",  "Bags: Recipes section" },
    } },
    { "Vendors, trainers and mail", {
        { "autoSell",       "Auto-sell gray items" },
        { "sellProtect",    "Keep quest and valuable greys" },
        { "sellPlan",       "Vendors: Sell plan button" },
        { "merchantSearch", "Vendors: search box" },
        { "junkReview",     "Sell junk: show the list first" },
        { "autoRepair",     "Auto-repair" },
        { "repairGuild",    "Repair from guild funds first" },
        { "vendorSummary",  "Vendors: one-line summary" },
        { "vendorStack",    "Vendors: Alt-click buys a stack" },
        { "vendorKnown",    "Vendors: mark what I already know" },
        { "trainAll",       "Trainers: Learn all button" },
        { "mailTools",      "Mailbox helpers" },
        { "mailAlts",       "Mail: list my other characters" },
        { "mailHistory",    "Mail history and the usual receiver" },     -- (15.5)
        { "restockOn",      "Vendors: restock list" },
        { "auctionMemory",  "Auction prices in tooltips" },
        { "auctionScan",    "Scan prices button" },
        { "sellHints",      "Sell now, Hold and Vendor it hints" },
        { "otherAddonPrices", "Prices from Auctionator and TSM" },
        { "goldPriceChart", "Price history on Shift" },
        { "goldScanRemind", "Remind me to scan old prices" },
        { "auctionHelper",  "Auction house helper" },
        { "goldUndercutVisit", "Auction house: undercut since my last visit" },     -- (15.5)
        { "chatLinkPrice",  "Trade chat: my price after linked items" },     -- (15.5)
        { "goldLedger",     "Gold: where it went" },
        { "goldActivity",   "Gold: an hour by activity" },
        { "goldBuybackWarn", "Vendors: warn about valuables in buyback" },     -- (15.0)
        { "goldLogoutLine", "Gold: today's line as I log out" },     -- (15.0)
        { "goldStaleHide",  "Gold: leave out ideas from old prices" },     -- (16.0)
        { "goldReagentCheck", "Gold: check materials before crafting" },     -- (16.0)
        { "repairForecast", "Repairs before a dungeon" },
        { "tradeLog",       "Trade log" },
        { "mailButton",     "Mail: Send by my rules button" },
        { "mailRulesOn",    "Mail: my own rules" },
        { "mailCloth",      "Mail: send cloth" },
        { "mailLeather",    "Mail: send leather" },
        { "mailOre",        "Mail: send ore and stone" },
        { "mailHerbs",      "Mail: send herbs" },
        { "mailCooking",    "Mail: send cooking ingredients" },
        { "mailElemental",  "Mail: send elemental materials" },
        { "mailEnchanting", "Mail: send enchanting materials" },
        { "mailGems",       "Mail: send gems" },
        { "mailPotions",    "Mail: send potions and food" },
    } },
    { "Done for you", {
        { "autoInvite",     "Accept invites from friends & guild" },
        { "fastLoot",       "Faster auto-loot" },
        { "deleteFill",     "Type DELETE for me" },
        { "skipCinematics", "Skip cutscenes I have seen" },
        { "gossipOne",      "Pick the only choice when talking" },
        { "repFollow",      "Follow the reputation I earn" },
        { "autoStand",      "Stand up when an action needs it" },
        { "autoDismount",   "Dismount when an action needs it" },
        { "autoRes",        "Accept resurrections" },
        { "autoSummon",     "Accept summons" },
        { "autoGreed",      "Greed on green items" },
        { "setsFollowSpec", "Gear sets follow my talent set" },
        { "whisperInvite",  "Invite by whisper" },
        { "whisperInviteAll", "Whisper invites: from anyone" },
        { "declineDuels",   "Decline duels" },
        { "lootBindSolo",   "Confirm bind-on-pickup loot alone" },
        { "autoRoleCheck",  "Accept role checks" },
    } },
    { "Game settings", {
        { "tweakCamera",    "Maximum camera distance" },
        { "tweakErrorVoice", "Mute the error voice" },
        { "tweakBgSound",   "Sound when tabbed out" },
        { "tweakScreenshot", "Best-quality screenshots" },
        { "tweakAutoLoot", "Auto loot" },
        { "tweakLootMouse", "Loot window at the mouse" },
        { "tweakSelfCast", "Auto self-cast" },
        { "tweakPlateRange", "Nameplates from further away" },
        { "tweakPlateStack", "Stacking nameplates" },
        { "tweakPlateTarget", "Larger nameplate on my target" },
        { "tweakPlateDim", "Fainter nameplates off my target" },
        { "tweakCameraFollow", "Camera stays where you turn it" },
        { "tweakWeather", "Clear weather" },
        { "tweakBgFps", "Lower frame rate when tabbed out" },
        { "tweakTutorials", "No tutorial pop-ups" },
        { "tweakProfanity", "Profanity filter off" },
        { "tweakMusic", "Mute the music" },
        { "tweakAmbience", "Mute ambient sounds" },
        { "tweakDeathGrey", "No gray screen when dead" },
        { "tweakGlow", "Less screen glow" },
        { "raidGraphics",   "Lower graphics in raids" },
        { "fishingMode",    "Fishing mode" },
        { "autoCombatLog",  "Combat log in raids" },
        { "combatLogDungeons", "Combat log: dungeons too" },
        { "talkingHeadHide", "Hide the talking head" },
        { "talkingHeadMove", "Move the talking head" },
    } },
}
-- Section headings on the Features tab: each stands above the switch named.
local SECTIONS = {
    unitFrames      = "Frames, bars and nameplates",
    actionBars      = "Action bars",
    roleHUD         = "Combat and groups",
    minimap         = "Minimap and info bar",
    windows         = "Windows, tooltips and quests",
    barTexture      = "Look, sounds and notifications",
    chat            = "Chat and people",
    bagWindow       = "Bags and bag rules",
    autoSell        = "Vendors, trainers and mail",
    autoInvite      = "Done for you",
    tweakCamera     = "Game settings",
}
ns.featureSections = SECTIONS


-- Page 1: feature switches + look ---------------------------------------------------------
-- Some clients hide buffs and debuffs from add-ons during combat (ns.aurasLocked). There, options
-- that could do nothing are left out, and the ones that work differently say so.
local LOCKED_HIDE = { buffAlerts = true }
local LOCKED_LABEL = {
    auraBars   = "Buff frames (the game's, restyled)",
    raidFrames = "Raid frames (the game's, restyled)",
}

-- What each switch does, for its tooltip (and for the search box, which looks here too).
local DESC = {
    unitFrames    = "Our player, target, target-of-target, focus and pet frames, in place of Blizzard's.",
    ufParty       = "Our party frames. Turn off to use the game's (for example its raid-style party frames).",
    raidFrames    = "Raid frames in our style.",
    playerCast    = "Our cast bar for your own spells.",
    swingTimer    = "Bars that fill as your next melee or ranged swing comes up, with an out-of-range note.",
    auraBars      = "Your buffs and debuffs in our style.",
    xpBar         = "A slim experience and reputation bar; hover it for pace and time to level.",
    nameplates    = "Restyled bars over enemies' heads, colored by threat.",
    plateExtras   = "A cast bar under each enemy nameplate.",
    roleHUD       = "A small display in the middle of the screen for your role: threat, party health, or target health.",
    totems        = "An icon for each active totem with its time left.",
    imbueReminder = "A note when your weapon imbue (or poison) is missing or about to run out.",
    aggroWarn     = "A warning when a monster turns on you in a group and you are not the tank.",
    buffAlerts    = "A large icon when a buff you chose is on you. Choose them below.",
    actionBars    = "Restyled action bars, and a Menu button in place of the game's micro menu.",
    cooldownText  = "Seconds remaining, as numbers, on action buttons.",
    minimap       = "A square minimap with zone, coordinates and clock.",
    infobar       = "A thin bar at the top: frame rate, latency, durability, gold and time.",
    infobarExtras = "Adds free bag slots, friends and guild online, and a mail note to the info bar.",
    questTracker  = "Our list of tracked quests at the side of the screen.",
    questLog      = "Our quest log window (L, or /ql).",
    windows       = "Restyles the game's own windows, menus and dialogs to match.",
    spellbook     = "Restyles the spellbook.",
    characterWindow = "Restyles the character window and all its pages.",
    tooltip       = "Restyled tooltips with class colors.",
    itemCounts    = "Adds how many of an item you own, across characters, to its tooltip.",
    tooltipExtras = "Adds item level and vendor price to item tooltips when the game doesn't show them.",
    lootRoll      = "Our Need / Greed / Pass frames when loot is rolled for.",
    rollAdvice    = "On the loot roll frames, the button to press lights up and the reason shows beside the item: Need for an item on your wishlist or an upgrade for you (with by how many item levels), Pass for gear you can't use, Greed for the rest. Nothing is ever rolled for you.",
    classBar      = "Under your frame: your class's second resource (holy power, soul shards, chi and so on), rune cooldowns, your mana while in a form, and a hunter's pet happiness. Only what your class and this game have is shown.",
    captions      = "A line on screen for whatever gets your attention with a sound: a ready check, a whisper, a queue that is ready, a group invite, a duel, a boss emote, a raid warning, a roll on loot, the aggro warning and your own alerts. Each has a mark for its kind. For playing with the sound off, or for anyone who cannot hear it.",
    toasts        = "Small notifications for an item you looted (uncommon or better), a new level, new mail, whispers, bags that are almost full and gear that needs repair.",
    infobarPlugins = "Shows the data other add-ons publish (through LibDataBroker) in a strip under the info bar.",
    buttonBag     = "Gathers other add-ons' minimap buttons into one fold-out panel.",
    launcher      = "A small button on the minimap with the add-on's icon. Left-click opens these options, right-click starts moving panels, and it can be dragged along the minimap.",
    minimapPlanner = "A small button on the minimap, beside the options button, that opens the route planner. It can be dragged along the minimap. It hides while quest guides are off.",
    minimapGold   = "A small button on the minimap, beside the options button, that opens ways to make gold. It can be dragged along the minimap.",
    powerText     = "Shows mana, rage, energy or whatever the resource is as a percentage: on every unit frame that has a power bar, and beside the bar on nameplates of units that have a resource.",
    plateHealth   = "Shows health on each nameplate's bar: a percentage, or the amount if \"Health as numbers, not %\" is switched on, beside it.",
    ufThemeBars   = "Health and power bars take a little of your theme's color. Red still means an enemy and blue still means mana.",
    ufLowHealth   = "A health bar takes a red wash as it runs low, stronger the lower it gets. It works in a fight too.",
    starcutOrnaments = "The engraved collar round your Starcut diamond on every theme. Off, only Fantasy themes of runes, stone or metal wear it (Celestial themes keep their constellation either way).",
    starcutContrast = "High contrast for Starcut: the line round every cut bar at its thickest and at full strength, set well apart from the panel behind it, with a solid dark edge under it. For low vision; it goes with any theme.",     -- (15.0, idea 145)
    captionsMore  = "With captions on, a line too for going into and out of stealth, a boss beginning a cast (and its name, where the game tells it), a quest taken, an objective done, a quest ready to hand in and a quest handed in.",     -- (15.0, idea 151)
    combatCues    = "A sound of its own for each: a slow low double beat when your health falls below a third, three rising notes when a monster turns on you in a group (for a tank: when one slips away), and two short high ticks when your target or focus begins a cast you can interrupt. Made to be told apart by ear. Where the game hides your health in a boss fight, the low health sound stays quiet.",     -- (15.0, idea 142)
    guideVoice    = "Each new step of the guide you follow is said aloud with the game's text to speech: the planner's route or a written guide, without opening the planner. Not the step you log in on, and not in a zone where you stopped the route being read. Uses your reading voice, speed and volume (Accessibility › Hearing).",     -- (15.5, idea 161)
    guideCues     = "A sound of its own for each: a chime when a step is done, a click when the step changes without being done (a skip or a new plan), and a warning when you walk away from the waypoint. In your theme family's sounds, with a caption when captions are on. Replaces the guide's single chime.",     -- (15.5, idea 167)
    readingRuler  = "In the add-on's list windows, a line in your accent under the line you are reading and a soft band behind it, so your place is easy to keep. It follows the mouse and the keyboard and stays where you left it.",     -- (15.0, idea 149)
    dyslexiaSpacing = "More space between the lines of all the add-on's lettering, which many readers with dyslexia find easier. The game cannot space out the letters themselves: for that, the Dyslexia-friendly lettering (Readable lettering, above) has wider letters.",     -- (15.0, idea 150)
    questSteps    = "When a quest giver shows you a quest, a window beside it gives the quest in short numbered steps, with the numbers, names and places and what to do picked out in your accent. The same when you hand it in.",     -- (15.0, idea 153)
    bossNoteSpeak = "Your boss note (and one the group's leader sent you) read aloud with the game's text-to-speech voice when the fight starts or a pull timer begins, once a minute at most.",     -- (15.0, idea 143)
    starcutFramesOnly = "Only your unit, party and raid frames and the nameplates wear the Starcut look. Buttons, bag slots, windows, tooltips and the other bars go back to their plain boxes.",
    starcutCalmFights = "While you fight, the Starcut diamonds stay still: no shine, pulse, flash or heartbeat. They come back once the fight is over.",
    starcutMotion = "Short animations on the Starcut diamonds: a shine across your target's diamond when you pick a new target, a sparkle on a new level, a pulse when a fight starts and a flash on a ready check. \"Reduce motion\" turns them off as well.",
    starcutAuras  = "With the Starcut frame style, buff and debuff icons are cut at the corners with a fine rim: a debuff's in the color of what removes it, your own in your accent color. The time left sits on a small plate, the stack count in a diamond, a boss's debuff is larger and wears a crown, and on an enemy the debuffs that are not yours are a little darker. Long rows wrap under each other.",
    frameBadges   = "Party frames and raid frames show role, raid assistant, ready check, summon, resurrection, another phase, dead and offline as small signs in diamonds, and AFK or DND on a small plate. An offline player's bar turns gray, threat and anything you can remove color the bar's rim, and party frames fade when out of range.",
    plateMarks    = "Your target's nameplate gets a small diamond on each point of its bar and a glow, your focus's a hollow one. Elites and rares wear a gem, the raid marker sits in a diamond, quest mobs get a diamond sign, and the health text gets a dark plate. Friendly nameplates are a little slimmer, pets' shorter, and bar colors lean toward your theme. With the execute line switched on, a notch shows where execute begins.",
    starcutGems = "Small moments on your own Starcut diamond: its gems shine when a rare is near and on rare loot (with a chime when the sound pack is on), a gem drops onto it for a new quest and breaks on a finished one, three small gems circle it while you fight, and money you get counts up beside it (not in Streamer mode). Only what moves stops with \"Reduce motion\" or \"Starcut animations\" off.",
    starcutGemsMore = "Under Starcut a second row of gems sits under the minimap, and the minimap's panel grows by that row: your best profession (filled as far as its ranks go, its color rising from white to orange), your honor level (filled toward the next, colored by how high it is) and your guild (lit green while others of it are online; the count is in its tooltip).",
    starcutRaceArt = "A player's Starcut diamond shows the picture of their race instead of their face. Others keep their picture. Not with class emblems chosen as the portrait.",
    starcutBadges = "The level moves onto a small plate on the lower edge of each Starcut diamond, and crossed swords on its upper edge show a unit flagged for PvP: blue for the Alliance, red for the Horde, gold for a free-for-all.",
    starcutThreatRing = "A light round the edge of a Starcut diamond while its unit has aggro: amber when it is about to, red when it holds it. On an enemy it is your own threat on it. Nothing shows when the game hides threat in a fight.",
    starcutGlowAccent = "The soft glow round Starcut health and power bars takes your accent color instead of the bar's own color.",
    starcutFacetLight = "A soft light on the Starcut diamonds where the sun stands by the game's clock: from the left in the morning, overhead at noon, a dimmer moon at night. With animations on it leans toward the mouse pointer when the pointer is near.",
    ufFocusTarget = "A small frame for whatever your focus is targeting, like the target's target frame. It appears only while your focus has a target.",
    chatHighlight = "When someone else says your character's name in say, yell, party, raid, guild or a channel, the name is picked out in a bright color. Whispers are left alone.",
    chatNameSound = "Also plays the whisper sound when your name is said (at most once every three seconds). Needs \"Chat: highlight my name\".",
    combatTimer   = "A small timer that counts how long the fight has lasted, whatever your role. It shows the final time for a few seconds afterwards, then goes. It can be moved like any panel.",
    mailAlts      = "While you are writing a letter, lists your other characters beside the mail window. Click one to address the letter to it.",
    barHotkeys    = "The key each action button is bound to, in its top right corner. Switch off for buttons with no key text. Takes effect at once.",
    barMacroNames = "The name of a macro, along the bottom of its button. Takes effect at once.",
    barButtonStates = "Action buttons follow your theme: the cooldown's shade, out of range in the warning color, short of mana in the color of your resource, a lighter rim under the mouse, a darker one while pressed, a dim rim on empty slots, and the cut rim lit in your accent when an ability lights up. Off gives the plain look back.",
    barReadyFlash = "An action button flashes once in your accent color when its cooldown ends. Only for cooldowns of two seconds or more. Follows Reduce motion and Safe flashing.",
    barTextPlates = "A small dark plate behind the key text and the macro name on action buttons, and the count in a diamond, so they read on any icon.",
    ufForecast    = "Heals on their way show as a paler stretch on the health bars of your frames, and shields after them with a slow shimmer, in your theme's shades.",
    cursorRing    = "A ring in the accent color round the mouse pointer, so it is easy to find in a fight. It hides while you hold a mouse button to turn or look around.",
    quietErrors   = "Drops the red lines that repeat constantly in a fight: not enough mana or rage, not ready yet, out of range, wrong facing, no target. Everything else the game says there still shows. Presets never change this.",
    snapPanels    = "In move mode, a panel you drag snaps to the edges of nearby panels as well as to the grid, so things line up. Hold Shift to place freely.",
    toolWindowsTheme = "The route planner and the gold window wear your theme (its panel, material and corners) instead of the calm dark look of the settings window.",
    tipHeader     = "A soft plate in your accent color behind a tooltip's first line, with a fine line under it.",
    tooltipIDs    = "Adds the item's or spell's ID number to its tooltip, for writing macros. Presets never change this.",
    playerTips    = "Lets you choose every line of a player's tooltip with the switches below it. Off, the game's lines stay as they are.",
    tipTitle      = "Their title in front of their name (\"Champion of the Frozen Wastes\" and the like).",
    tipRealm      = "The realm after the name of a player from another realm.",
    tipGuild      = "The line with their guild's name.",
    tipGuildRank  = "Their rank in their guild, under the guild's name.",
    tipLevel      = "The line with their level, race and class.",
    tipFaction    = "The line saying Alliance or Horde.",
    tipPvP        = "The line saying they are flagged for PvP.",
    tipHealthBar  = "The health bar under a player's tooltip.",
    tipTarget     = "Who they have targeted (\"Targeting: YOU\" when it is you).",
    tipRole       = "Tank, healer or damage, as chosen in your group. Only while you are in a group.",
    tipFriend     = "\"Your friend\" or \"In your guild\" under players you know.",
    tipHealth     = "Their health in numbers: 12,345 / 20,000 (62%).",
    tipCombatHide = "Puts player tooltips away while you are fighting, so they don't cover the fight. Hold Shift to see one anyway.",
    inspectLevels = "On the inspect window, shows the item level of each piece the other player wears and their average, like your own character window.",
    questSounds   = "A chime when one of a quest's objectives is finished, and the quest-complete sound when the whole quest is ready to hand in.",
    bagBindMarks  = "Items bound to your account say \"BoA\" in the bag window, and those that stay account-wide until you wear them say \"WuE\".",
    bagQualityTint = "In the bag window, each item's slot is washed from the foot in its quality color (green, blue, purple...), on top of the colored edge. Off unless you choose it.",     -- (15.0)
    bagKeyring = "The keyring in the bag window, as a Keys section of its own (only the keys you hold; empty key slots are left out). Off unless you choose it.",     -- (15.5)
    questCleanAfter = "After you turn a quest in, one line in chat names the quest items in your bags that no quest in your log needs now. You sell or destroy them yourself (/fgui questclean lists them).",     -- (15.5)
    mailHistory = "Keeps the letters you send and take from the mailbox: who, what and when (/fgui mailhistory, the last 300). At the send window, the one you usually mail an item to is offered as a button that fills in the name; you still press Send. Kept only on your computer.",     -- (15.5)
    briefMailExpiry = "The login briefing also names mail about to leave within three days on any of your characters, from each one's last mailbox visit.",     -- (15.5)
    reagentBars = "Small bars for each kind of arrow or bullet you carry, your soul shards and your class reagents: full at a good supply, in the warning color when low. Move them with the other frames.",     -- (15.0)
    bagSoulboundMark = "Gear already bound to you says \"SB\" in the bag window. Off unless you choose it: most of what you carry is.",
    bagPlacePerChar = "Each character keeps where its bag and bank windows sit, and their size, even when your characters share one settings profile.",
    bagJunkIcon   = "Puts a small coin on every item in the bag window that \"Sell junk\" would sell: gray items and anything on your always-sell list, less your never-sell list.",
    moveWindows   = "Drag the character window, spellbook, vendor, mailbox and the game's other windows by any empty part of them; each opens where you left it. \"Reset window positions\" in Layout and profiles puts them all back. Protected windows cannot be moved during combat.",
    rareAlert     = "Tells you once, with a sound, when the game marks a rare creature, treasure or event on your minimap.",
    customAlerts  = "Alerts you make yourself, below: when your health or mana is low, a buff is missing, an ability is ready, your target casts, your bags are nearly full... show a line, play a sound, or say it.",
    speakAlerts   = "Says things aloud with the game's own text-to-speech voice: ready checks, whispers, missing buffs, loss of control and your custom alerts. Choose which below.",
    barEngine     = "Our own action bars in place of the game's: eight bars of real action buttons, each with its own number of buttons, rows, size, spacing and direction, set at once below without the game's Edit Mode. Bar 1 changes page with your stance, form or stealth. Your key bindings press them. Needs Action bars on, and a /reload.",
    profCooldowns = "Remembers each character's once-a-day crafts (transmutes and the like) whenever a profession window is open, and says when one is ready again. /fgui profcd lists them for all your characters.",
    skillUps      = "A Skill-ups button on the profession window: the recipes you know that still give skill points, best first. What you can make now comes first, then what needs the fewest materials (counting your other characters), orange before yellow before green.",
    cdTimeline = "Your tracked abilities sliding along one slim bar towards ready, with the last seconds stretched out so they are easy to read. In a fight the game may hide cooldowns: those wait at the right end with the game's own sweep.",
    readyReport = "When a ready check starts, lists anyone missing food, a flask or elixir, or a class buff someone in the group can give. Only outside a fight. /fgui ready shows it any time.",
    rareMemory = "Remembers where the rare alert spotted each rare or treasure, and marks them on the world map. Only what you have found yourself. /fgui rares lists them.",
    questRewards = "The experience and money each quest gives, beside its name on the tracker; in gold once the quest is ready to turn in.",
    shareRoute = "When you lead a party, party members who use Fantasy Glass UI see the guide step you are on: its quest, the zone and how far it is. Only the step is sent, as a hidden add-on message to your party, when it changes and never in a fight. Off as it comes.",     -- (15.0)
    followLeaderRoute = "When your party leader shares their route step, it shows as a line on your guide panel, and Follow the leader's route in the panel's menu (or /fgui guide leader) points your arrow there.",     -- (15.0)
    goalsPanel = "A small panel of what you are working towards, with a bar each: reputations (/fgui goal rep <name>), gold on all your characters (/fgui goal gold 10000), a level (/fgui goal level 60), a mount (/fgui goal mount <name>), achievements, your own goals, and items (/fgui goal and a shift-clicked item with a number), counted on all your characters, with where a boss drop drops in its tooltip. A goal reached says so once.",
    petCare = "Hunters: when your pet drops below happy, one line in chat says what in your bags it can eat (at most every ten minutes, never in a fight). /fgui petcare shows your pet, or a warlock's demons.",
    reagentWatch = "Your class reagents (candles, powders, ankhs, symbols, shards) say once when they run low, and a merchant that sells one you are low on says so when you open it. Nothing is bought.",
    combatTextFont = "The numbers that float up in combat use the add-on's lettering, or the theme's with Lettering follows the theme on. The game reads that font as the world loads, so a change shows after a relog.",
    loginSplash = "As you log in, the add-on's emblem, your character and where you are, for a moment. Click to close it sooner. (The loading screen itself is the game's: add-ons cannot draw over it.)",
    themeChrome = "Our windows follow the family of your theme: tighter with the title on the left on Glass, wider with the title in the middle on Fantasy and the sky themes. A drag handle in your accent on windows you can move, the game's tabs in the family's style, a picture of the family in an empty list, and a soft shadow at the top or foot of a list when there is more to scroll to.",
    modalTint = "When the game asks a question in a box (destroy an item, leave the group), the rest of the screen dims a little in your theme's color. Never in a fight.",
    glassWorldTint = "Glass panes carry a faint wash of the theme's light and accent, deeper at the foot, so the world you see through them takes the theme's hue. The more see-through your panes, the more it shows. Glass themes only.",
    headingCaps = "The headings of the add-on's own windows in capitals, in the theme's heading face. The game has no small caps or letter spacing, so capitals are what it can do. Korean and Chinese stay as they are; the game's windows keep their headings.",
    themeRaidLock = "Inside a raid, nothing changes the theme by itself: no holiday theme, theme rule, theme by place or accent from your gear or mount. The theme you went in with stays until you leave; one you pick by hand still goes on.",
    secondAccent = "Your accent's partner color on the quieter highlights: the bars in our list windows, the bag window's section headings, the quest log's zone headings and the quest you picked, the line under the gear set you wear, and dividers. Titles, buttons and focus keep your accent. Always readable on the panel; a high-contrast theme keeps its one accent.",
    headerLift = "A band a touch lighter than the panel across the top of our list and text windows and behind the quest log's zone headings, so the title stands apart from what is under it. The words stay as readable as on the panel.",
    themeDetails = "Small touches drawn in your theme: a metal bevel inside Fantasy rims, an engraved plate or a frosted strip under window titles, a wax seal with ribbons on quest windows and letters, stained or crystal glass on a few Glass themes, and the edges of action buttons.",
    themeByPlace = "Switches to the theme you chose for cities and inns, dungeons, raids or everywhere else, as you travel. Choose them below. Only between themes of the same family.",
    zoneThemes = "With Theme by place on, \"Everywhere else\" wears a theme made for the zone you are in, of your theme's family: Elwynn's green, Tanaris's sand, Winterspring's snow. Zones without one keep your choice.",     -- (15.0)
    weatherSky = "On Celestial themes, while it rains, snows or a sandstorm blows in your zone, a veil of cloud in that weather's color lies over the stars of the large windows.",
    dayLight = "Panels warm a little at dawn and dusk and cool at night, by the game's clock. A small shift: words keep their contrast.",
    sigEverywhere16 = "With a Signature design on, the game's own windows, tooltips, the world map and the spellbook wear its corners and a divider along their top and bottom rim, where the add-on already dresses them. Only pictures: nothing is moved or resized.",     -- (16.0)
    follow17 = "While the 17.0 build is on, chat, bags, the quest tracker, the minimap, the bars and every window wear the design you chose in the 17.0 studio: its colours, its ornament and its window trim. Your own 16.x theme is kept and comes back when the 17.0 build is off or this is.",
    glassPanels17 = "Chat and the quest tracker sit on firmer glass, so their words hold over bright scenery: chat's background at least 55%, the tracker's panel at least 78%. A stronger background you chose stays. Chat background at 0 still means none.",
    barDivider17 = "The design's ornament lies along the top of your main action bar: Astral's starlit line, Royal Sovereign's gold filigree, Glacier's frost. On other themes, a plain divider in your accent.",
    minimapRing17 = "The round minimap sits in a slim ring in your accent, with tick marks round it and a small N at the top, so the whole map shows. Off: the ring and compass of your minimap shape, as in 16.x.",
    sigMinimap16 = "With a Signature design on, the round or diamond minimap's ring takes the design's second accent and its compass stars the design's highlight.",
    sigDayNight16 = "Every Signature design has a day version with light panels and dark words. With this on, it is worn from 6:00 to 18:00 by the game's clock, and the design itself at night. The design you chose stays chosen. Never redrawn in a fight.",
    sigHighContrast16 = "Every Signature design has a high-contrast version: the same shapes and artwork, near-black panels, a bright rim and white words. With this on, it is worn in place of the design you chose.",
    sigQuiet16 = "Signature designs keep their shapes, but rims and glows stay at one low strength whatever the Starcut slider says, and their breathing stars and sparkles hold still.",
    sigSplash16 = "The login splash, the AFK screen and the screenshot frame wear the Signature design's corners and divider, and the splash says which design it is.",
    sigLevelUp16 = "When you gain a level, a small card with the design's star and your new level shows for four seconds near the top of the screen. No sound; with Reduce motion it does not fade.",
    sigSounds16 = "Clicks and windows opening and closing in a quiet sound of the game's own, a different set for each Signature design. Off: the usual sounds.",
    zoneMood16 = "Panels lean very slightly warm in cities and inns, cool in dungeons, violet in raids and red in battlegrounds and arenas. Each colour keeps its lightness, so words read exactly as before. Changes after a fight.",
    themeAccountDefault16 = "A character with no theme of its own starts in the account's theme (Make this the account's theme, under Signature designs) and keeps it as its own from then on, so each character can still pick another.",
    seasonDecor = "On a holiday's days (Winter Veil, Love is in the Air, the Lunar Festival, Midsummer, Brewfest, Hallow's End) your frame, your target's and the minimap each wear a small charm of it: a snowflake, a heart, a lantern, a flame, a stein or a pumpkin. Whatever theme you wear; nothing moves; nothing on other days.",     -- (15.5)
    starcutSpellsTalents = "The spells in your spellbook and the talents in the talent tree are cut like gems, as the bag slots are. A talent's rim keeps its color for whether it can be taken. Only how they look: their size and clicks stay the game's.",     -- (15.5)
    themeHoverLive = "Rest the mouse on a theme in the picker for a moment and it is put on your whole interface; move away and yours comes back. Themes of the family you wear only, never in a fight.",
    borderShimmer = "A fine line of your accent along our windows' borders slowly brightens and fades. On with the Rich and Showcase looks, off with Calm and Minimal. Still with Reduce motion and in a fight.",
    showcaseFrame = "In screenshot mode (/fgui showcase), a fine border in your accent round the screen, with your theme family's corners.",
    plateThreatClear = "Under Starcut, when a nameplate's edge takes the threat color, the edge is drawn twice as thick and the cut glows softly in that color. Your target keeps the accent.",
    clock12       = "Clocks read 3:05pm instead of 15:05. Takes effect at once. Presets never change this.",
    clockServer   = "Clocks show the game server's time instead of your computer's. Takes effect at once. Presets never change this.",
    repairGuild   = "Auto-repair pays from your guild allowance when it covers the whole bill, and from your own gold otherwise. Needs \"Auto-repair\". Presets never change this.",
    vendorStack   = "Hold Alt and click an item at a vendor to buy a full stack of it, or as many as you can afford.",
    trainAll      = "Adds a \"Learn all\" button to the trainer window. It buys every skill you can learn and afford, one after another.",
    gossipOne     = "When a character offers exactly one thing to say and no quests, it is chosen for you. Never inside a dungeon or raid; hold Shift to choose for yourself. Presets never change this.",
    setOnFrame    = "The name of the gear set you are wearing, small, over the top right of your player frame. Put a set on with /fgui set <name>, or give the first five sets keys (Key Bindings, Fantasy Glass UI).",
    equipSets     = "A row of buttons under the character window, one for each set saved in the game's equipment manager. Click one to put that set on. The set you are wearing is underlined; a set with pieces you no longer have is gray. Not in combat.",
    autoStand     = "When something fails because you are sitting down, you are stood up, so the next press works. Presets never change this.",
    autoDismount  = "When something fails because you are mounted, you are taken off your mount, so the next press works. Never in the air and never on a flight path. Presets never change this.",
    autoRes       = "Accepts a resurrection for you. One cast by someone who is in a fight is left on screen for you to time yourself. Hold Shift as the offer arrives to answer it yourself. Presets never change this.",
    autoSummon    = "Accepts a summon for you after five seconds, saying in chat who it is from and where it leads. Decline it in that time to stay; hold Shift as it arrives to answer it yourself. Presets never change this.",
    autoGreed     = "When a group roll starts for a green (uncommon) item, Greed is rolled for you. Left for you to decide: anything blue or better, anything that binds when picked up, and gear with a higher item level than what you are wearing. Presets never change this.",
    chatButtons   = "Shows the game's chat buttons beside the chat box: the chat menu (emotes, languages, the game's chat settings) and channels.",
    chatEditTop   = "Puts the bar you type in above the chat box instead of under it. Above, it lies over the chat tabs while you type, so they can't be clicked until you finish. Needs \"Chat improvements\".",
    chatHistory   = "The last 40 lines of each chat tab are saved when you log out or reload, and shown again, dimmed, if you are back within half an hour. The combat log is not kept. Needs \"Chat links & copy button\".",
    tweakCamera   = "Lets the camera zoom out as far as the game allows. A game setting: switching this off puts back what it was. Presets never change this.",
    tweakErrorVoice = "Silences your character's spoken complaints (\"Not enough mana\", \"I can't do that yet\"). The red text stays. A game setting: switching this off puts back what it was. Presets never change this.",
    tweakBgSound  = "Keeps the game's sound playing while you are in another window, so you hear a whisper or a ready check. A game setting: switching this off puts back what it was. Presets never change this.",
    tweakScreenshot = "Saves screenshots at the game's best quality. A game setting: switching this off puts back what it was. Presets never change this.",
    tweakAutoLoot = "Takes everything from a corpse or chest as soon as you open it; hold Shift to look first. A game setting: switching this off puts back what it was. Presets never change this.",
    tweakLootMouse = "Opens the loot window where your mouse pointer is, instead of at the side of the screen. A game setting: switching this off puts back what it was. Presets never change this.",
    tweakSelfCast = "A helpful spell cast with no friendly target lands on you instead of asking for a target. A game setting: switching this off puts back what it was. Presets never change this.",
    tweakPlateRange = "Shows nameplates out to 41 yards, the furthest the game allows, so you see enemies before they reach you. It never shortens a longer distance. A game setting: switching this off puts back what it was. Presets never change this.",
    tweakPlateStack = "Nameplates stack above each other instead of overlapping, so in a crowd each one can be read and clicked. A game setting: switching this off puts back what it was. Presets never change this.",
    tweakPlateTarget = "Your target's nameplate is drawn larger than the others, so it stands out in a crowd. It never makes it smaller than you had it. A game setting: switching this off puts back what it was. Presets never change this.",
    tweakPlateDim = "Nameplates that are not your target are drawn fainter while you have a target. A game setting: switching this off puts back what it was. Presets never change this.",
    tweakCameraFollow = "The camera no longer swings back behind your character on its own while you move. A game setting: switching this off puts back what it was. Presets never change this.",
    tweakWeather = "Turns rain, snow and sandstorms down to nothing, for a clearer view and a steadier frame rate. A game setting: switching this off puts back what it was. Presets never change this.",
    tweakBgFps = "Holds the game to 30 frames a second while it is in the background, so your computer runs cooler and quieter. A game setting: switching this off puts back what it was. Presets never change this.",
    tweakTutorials = "Stops the game's beginner tips and tutorial arrows. A game setting: switching this off puts back what it was. Presets never change this.",
    tweakProfanity = "Shows chat as people typed it, without the game's word filter. A game setting: switching this off puts back what it was. Presets never change this.",
    tweakMusic = "Turns off the game's music; effects, voices and ambience stay. A game setting: switching this off puts back what it was. Presets never change this.",
    tweakAmbience = "Turns off background sounds such as wind, birds and crowds. A game setting: switching this off puts back what it was. Presets never change this.",
    tweakDeathGrey = "The world keeps its colors while you are dead or a ghost. A game setting: switching this off puts back what it was. Presets never change this.",
    tweakGlow = "Turns off the soft full-screen glow, for sharper edges and a little more speed. A game setting: switching this off puts back what it was. Presets never change this.",
    repFollow     = "When you gain reputation with a faction, the reputation bar switches to that faction. Presets never change this.",
    chatClassColors = "Player names in chat take their class color. This switches on the game's own setting for it.",
    versionNotice = "People in your guild or group who also run Fantasy Glass UI tell each other which version they have. If someone has a newer one, you are told once. Only the version number is sent, and nothing during combat.",
    autoInvite    = "Accepts a group invitation by itself when it comes from a friend, a Battle.net friend or a guildmate. Anyone else's invitation is left for you to answer. Presets never change this.",
    fastLoot      = "When auto-loot is in effect (your game setting, or the auto-loot key held), takes everything from a corpse at once instead of one item at a time. Presets never change this.",
    deleteFill    = "When you destroy a good item the game asks you to type DELETE. This types it for you; you still press the button to confirm. Presets never change this.",
    skipCinematics = "Skips a cutscene you have already seen once. The first time, it plays as normal. Hold Ctrl as one starts to watch it again. Presets never change this.",
    mapCoords     = "Shows where you are, and where the mouse is pointing, in the bottom left corner of the world map.",
    bagBoE        = "Marks gear in your bags that binds when equipped and is not bound to you yet, so it can still be sold or traded.",
    bagCombatUse  = "Off until you choose it. Lets you use potions and other items from the bag window during a fight. While you are in combat the bag window's arrangement is frozen (icons and counts still update) and it re-sorts when the fight ends. If your client can't support it, it switches itself back off and says so in /fgui check.",
    mirrorBars    = "Our own bar for breath underwater, fatigue when you swim too far out, and feign death, in place of the game's.",
    ufBoss        = "Frames for up to five bosses, down the right side of the screen. They appear during boss fights; click one to target it.",
    ufArena       = "Frames for up to five arena enemies, down the right side of the screen, in place of the game's own. Left-click one to target it, right-click to set it as your focus. With enemy cooldowns on, their trinket, interrupt and dispel sit beside them.",
    enemyCDs      = "In arenas and battlegrounds: an enemy player's PvP trinket, interrupt and dispel, counting down once they have used it. Beside the arena enemy frames, and under your target and focus frames. Only spells the game names to add-ons can be seen.",
    upgradePrompt = "Loot an upgrade and a small notice shows it, with by how many item levels it beats what you wear and a button to put it on. For a ring or a trinket there is a button for each of the two you wear. In a fight the click waits for the fight to end; an item not yet bound to you is put on only once the game has asked you. Move the notice with /fgui move.",
    upgradeArrows = "A green arrow on gear with a higher item level than what you wear in that slot: on loot rolls, quest rewards and the game's own bags (the one-window bags always have it). Item tooltips say by how much. /fgui equipbest puts on every upgrade that is already bound to you.",
    raidTools     = "A small panel for ready checks, pull timers and markers when you lead a group.",
    craftBar      = "While you craft, the progress bar in the profession window is replaced by one in our style, and its icon is the profession's own (leatherworking, alchemy, cooking and the rest) instead of the game's placeholder. The ordinary cast bar shows the same icon while you craft.",
    damageMeter   = "A damage and healing meter, on clients that share those totals. Views: damage and healing per second, damage and healing done, damage taken, absorbs, interrupts, dispels and deaths. Click its heading (or roll the mouse wheel over it) for the next view, right-click for this fight, overall or an earlier fight, Shift-right-click to reset. Point at a row for that player's abilities. Your own row has a white edge. Under the bars: who has how much threat on your target when you are in a group.",
    combatAlert   = "A word in the middle of the screen as a fight starts (+ Combat) and as it ends (- Combat), gone in a moment. Place it in move mode.",
    vendorKnown   = "At a vendor, anything on sale that you have already learned (a recipe, a pattern, a mount, a pet) is washed in red, so you don't buy it twice.",
    lootBindSolo  = "When you loot alone, the question \"Looting this item will bind it to you\" is answered for you. In a group it stays a question. Hold Shift as you loot to be asked all the same. Presets never change this.",
    autoRoleCheck = "When the group finder asks everyone to confirm their role, yours is confirmed as you last set it. Hold Shift as the check arrives to answer it yourself. Presets never change this.",
    plateQuest    = "A yellow ! beside the nameplate of anything you still need for a quest, so it can be picked out of a pack at a glance.",
    cooldownPulse = "When a tracked ability comes off cooldown, its icon appears in the middle of the screen for a moment. Choose the abilities below; place the pulse in move mode.",
    rotationHelper = "A small strip of icons showing the ability to use next, by your class's priority list: only spells you know, off cooldown and usable, with your combo points, the target's health and your buffs and debuffs in mind. It only shows; it never presses anything. In boss fights, where the game hides what it needs, it shows nothing rather than guess. Shift-drag to move it; right-click it or type /fgui rotation to change the order.",     -- (15.0)
    readyAlert    = "When someone starts a ready check: a sound that plays even with the game in another window, the game's icon flashing in the taskbar, and a notice saying who asked.",
    buffMissing   = "Buffs that should always be on you (Lightning Shield, a seal, an aura): an icon with a ! shows while one is missing. Choose them with /fgui remind and the buff's name. Not shown while dead, on a flight, or resting in a city.",
    auraFilter    = "Leaves buffs you choose out of your own buff row (/fgui hidebuff and the buff's name), and gives your own debuffs on other units a rim in the accent color.",
    focusCastAlert = "A sound and a line in the middle of the screen when an enemy you have as your focus starts a cast.",
    executeLine   = "A thin line on the target's health bar at a percentage you choose, 20 unless you change it with /fgui execute.",
    -- (14.5) combat and groups
    executeClass  = "The execute line sits where your class's execute ability starts to work, read from the ability's own description in the game (Execute, Hammer of Wrath, Kill Shot...). A class without one keeps the percentage you chose. /fgui execute 30 picks your own number and switches this off; /fgui execute class switches it back on.",
    raidHealerMode = "While you heal (your role in the group, or Healer in the Role HUD when the group gives none), the raid cells are a quarter wider and a third taller, and only the healers' cells keep a mana bar, a little thicker, so each healer's mana is easy to find. The size changes between fights.",
    threatCompact = "While you tank, the threat meter drops your own row (you hold the target) and shows three slim rows of who comes next, under a small Next heading.",
    groupCDsByTime = "The group cooldowns panel is one list by time left: ready ones first, then the soonest, whatever the kind. Off, they are grouped by kind.",
    readySummary  = "When a ready check ends, one line in your chat says how it went: all ready, or who was not ready and who gave no answer. Only you see it.",
    pullCheck     = "When a pull countdown starts in a group, outside a fight, a line in the middle of the screen if you have no food buff, no flask or elixir, or nothing on your weapon. Nothing shows when all is well.",
    pullTimerBar  = "A pull countdown, the leader's or your own, also shows as a bar among your timers, in the theme, where you placed the timers in move mode. The game's own big numbers stay.",
    plateHealthPlate = "Under Starcut, the health text on each nameplate sits on a small dark plate, so it reads on a bar of any color. It used to come with Marks on nameplates; now it has its own switch.",
    plateCastImportant = "Enemy cast bars on nameplates show only for the spells the game counts as important (the big ones to interrupt or avoid). Where the game cannot say, every cast shows.",
    wipeReview    = "When a boss fight ends without the kill, one line in chat says so, and /fgui wipe shows what went wrong, from what your own frames saw: who fell first and when (a tank or a healer), many falling at once, who was still standing, and what killed you.",
    procAlerts    = "When the game lights an ability on your bars because it has just become worth using (a proc), its icon also grows and fades in the middle of the screen. Place it in move mode.",     -- (15.0)
    procAlertSound = "A short sound with each proc alert (the sound pack's own when it is on).",     -- (15.0)
    powerTicks    = "Energy and mana come back in ticks two seconds apart: a spark rides your power bar to the next one, learned from your own bar. After you spend mana, a line along the top of the bar runs down the five seconds in which your spirit brings little back. In a fight where the game hides your power, the spark stops.",     -- (15.0)
    comboPlanner  = "Rogues and druids in cat form: the combo bar lights in your accent once you have the points to finish (5, or /fgui finisher Rupture 4), dimmer while the energy is still to come, and a thin mark on the energy bar shows what the finisher costs. It never presses anything.",     -- (15.0)
    rangeDot      = "A small diamond by your target: green when your main spell reaches and can be cast, yellow when it reaches but can't be cast now, red when out of range. The main spell is the first on bar 1 with a range, or the one you name with /fgui rangespell. Place it in move mode.",     -- (15.0)
    ufBossCompact = "Slim boss frames, without the power bar and closer together, for fights with several bosses. Takes effect after a reload.",     -- (15.0)
    castLatency   = "The end of your cast bar is shaded for as long as your latency (at least the game's spell queue window): once the fill reaches it, you can start your next cast.",     -- (15.0)
    fightLog      = "After each fight, your own damage and healing by ability and your interrupts are kept, from the game's own damage meter, for your last ten fights: /fgui fights shows them. Needs a game client that shares its meter.",     -- (15.0)
    interruptLine = "After a fight in which you used an interrupt, one line in chat says how many landed and how many missed.",     -- (15.0)
    fightDetails  = "Each fight in /fgui fights also shows what you pressed and how often, the abilities on your rotation list you did not use, when your cooldowns went (on a small timeline), how long your energy, rage or mana sat full (and about how much that cost), and the healing you received. Hidden values in boss fights are left out.",     -- (15.5)
    castWatch     = "Keep your own list of enemy spells worth interrupting (/fgui castwatch Shadow Bolt Volley = kick it). When your target, your focus or an enemy with a nameplate begins one, its name and your note show in the middle of the screen with a sound. Where the game hides a cast's name (boss fights) it stays quiet.",     -- (15.5)
    myAggroRim    = "In a group, the rim of your own frame lights while monsters attack you: the warning color as you are about to pull one, the danger color once you have it, and for a tank the good color. Solo it stays plain. Hidden threat in boss fights shows nothing.",     -- (15.5)
    groupLowSound = "In a fight, a sound when someone in your party or raid falls below a third of their health; it plays again for them only after they are back over half. Choose the sound under Party, boss and arena. Where the game hides health (boss fights) it stays quiet.",     -- (15.5)
    raidLowHealth = "Raid frames take the same red wash as your own and your party's when a health bar runs low, stronger the lower it gets. It works in a fight too. Takes effect after a reload.",     -- (15.5)
    ufPartyPets   = "A small frame for each party member's pet, beside their party frame, while the pet is out. Click to target it. Takes effect after a reload.",     -- (15.5)
    leaveTownCheck = "As you leave a town or inn, one line in chat when something your class needs runs low: a hunter's arrows or bullets and pet food, a warlock's soul shards, a rogue's poisons. At most once every ten minutes; nothing is bought.",     -- (15.5)
    aggroByRole   = "The aggro warning fits your role. Healers are warned at 80% of the tank's threat on your target and damage at 90%, before the monster turns (THREAT HIGH); a tank is warned when a target it held turns to someone else (AGGRO LOST). Off: only AGGRO, for anyone but a tank.",     -- (15.0)
    healAssign    = "The tanks you are to heal (/fgui assign <name>) wear a bar in your accent on the left of their raid frame. With nobody named, the raid's main tanks are marked. Marked between fights.",     -- (15.0)
    locAlert      = "A large icon with a countdown while you are stunned, silenced, feared or otherwise not in control. Place it in move mode.",
    bossTimer     = "A small panel with the time on the current boss and the time since you entered the dungeon or raid. When a boss dies you are told the time and your best, from the run log (/fgui runs), so the two always agree.",
    dailyTip      = "One line in chat after the login line, once a day, about something the add-on can do. Click [Tips off] at its end to stop them; /fgui dailytip shows one now. Not while the login line is off.",     -- (15.0)
    loginLine     = "The one line in chat when you log in, with the version. Off: Fantasy Glass UI only speaks up in chat when something needs you (a new version, a problem).",
    packVersionLine16 = "At login, one line in chat when an installed pack (Planner, Gold, Analytics or Workbench) is not the same version as Fantasy Glass UI, saying which to update. Once for each pair of versions. /fgui packs shows them all.",     -- (16.0)
    dataSizeWatch16 = "Once a session, a line in chat when one part of the saved data (guides, gold, prices...) grows past the size you set, with Tidy up: it lists old records and removes them only when you confirm. Measured out of a fight, in small slices.",     -- (16.0)
    loginBriefing = "A few seconds after you log in, one small window says what is waiting: crafts ready, mail on your other characters, lockouts that have reset, rested experience and the jobs left on your checklist. Only when something is waiting; /fgui briefing shows it at any time.",
    milestones    = "A short notice and a sound when you reach a milestone: 100, 1,000, 10,000 kills; 100 quests; your first boss and your 100th; your first run; 1,000 gold made; and more. They are listed with the day on the stats page (/fgui stats). Needs Lifetime stats.",
    lifetimeStats = "/fgui stats: one page of totals for this character and for all of them together - time played, levels, quests, kills, deaths, gold made and spent, items looted, bosses killed, dungeon and raid runs with their best times, and time spent farming. The counts start the day this version first runs.",
    gearCheck     = "/fgui gear lists everyone in your party or raid with their item level, the lowest first, and the group's average. The game sends another player's gear one player at a time and only within reach, so the list fills in while it is open; it never asks during a fight or while your own inspect window is open.",
    groupLoot     = "When a boss drops something rare or better, the players in your group who use Fantasy Glass UI each work out whether it is an upgrade for them and quietly tell the others. A small panel says whose upgrade it is and by how many item levels, before anyone rolls. Nothing is said in chat. Move it with /fgui move.",
    runSummary15  = "When you leave a dungeon or raid, one line in chat sums up the run: how long it took, the bosses killed, wipes and deaths, the gold it brought in and the rare and better loot you got.",     -- (15.0)
    roleWarn15    = "When a five-player group has everyone's role chosen (in the group finder or a role check) and nobody is a tank or a healer, one line in chat says so. Nothing is said when people have not chosen roles.",     -- (15.0)
    runSplits155  = "After each boss kill in a dungeon or raid, one line in chat with the time into the run, and how much quicker or slower that is than your best run there (from the run log). /fgui runcard shows the whole run.",     -- (15.5)
    entranceCheck155 = "When you go into a dungeon or raid, one line in chat if something is short: repairs under half, no potions, a class reagent or your raid consumables, little bag space or your level below the place's; and one line with the items on your wishlist that drop there. Nothing is said when all is well. /fgui dungeonready shows it all.",     -- (15.5)
    mobNoteNear155 = "Inside a dungeon or raid, the note you wrote on a monster (/fgui mobnote) is said in chat when its nameplate comes into view, before you target it. Once in five minutes per monster; names the game hides in a boss fight are left alone.",     -- (15.5)
    shareCons155  = "Sends the potions, flasks, elixirs and food in your bags (counts only) to group members who use Fantasy Glass UI, at a ready check and when someone opens /fgui groupcons, as a hidden add-on message. Off as it comes: nothing is sent unless you switch it on. What others share shows in /fgui groupcons either way.",     -- (15.5)
    lockoutGem155 = "Under Starcut, one more status gem under the minimap: it empties as the week runs down to the reset of your raid lockouts, warm while you are saved to something. Its tooltip lists this character's lockouts and when each resets.",     -- (15.5)
    raidSizeLayouts15 = "With \"A separate layout for solo, party and raid\" on (Layout tab), a raid of up to 10, up to 20 and up to 40 players each keeps its own layout of panels and frame sizes, which comes into place as the raid grows.",     -- (15.0)
    runLog        = "Each dungeon and raid you go into is a run: how long it took, the bosses killed and when, the wipes on each, your deaths and your rare and better loot. /fgui runs lists them place by place, each with its best time (the quickest of the runs that killed the most bosses). Stepping out to repair is still the same run.",
    farming       = "/fgui farm starts a session: a small panel shows the time and what you make an hour, in gold and in the items you loot (the auction price you have seen, or the vendor's). /fgui farm again lists every item; /fgui farm stop ends it, and the session counts in your weekly recap.",
    threatMeter   = "A small panel of its own: in a group, with a hostile target, who has how much threat on it, most first, up to five of you. Your row turns the warning color near the top and the danger color when you would pull the target. Works without the damage meter. Move it with /fgui move.",
    lootBossTip   = "Point at a boss and its tooltip lists what it drops that is on your wishlist or would be an upgrade for you, with how often you have seen it drop. From the loot browser's book (and the dungeon journal where the game has one).",
    lootBook      = "Notes what each boss drops as you kill it in raids and dungeons - from your loot window, the loot rolls and what anyone in your group loots - shared by all your characters. /fgui drops shows it, raid by raid and boss by boss, with the upgrades for you first. On clients with the dungeon journal, its loot lists are there too. Click an item to star it for your wishlist (/fgui wish): you are told when it drops or comes up in a roll.",
    weeklyRecap   = "Notes each character's week as you play it: gold made or spent, time played, levels, raids and dungeons, best loot. /fgui recap shows the last week; the login briefing says when a new one is ready.",
    bossGuide     = "When you target or pull a boss, its abilities from the game's dungeon journal show one line each under your boss note, with their icons. Only on game clients with the journal, and never while you have the journal open yourself. Needs Boss notes.",
    bossNotes     = "A note for each boss: a tactic, who soaks, when to use a cooldown. It opens when you target the boss, when the fight starts, or with a pull timer. /fgui bossnote writes one; the group's leader can send theirs to the group.",
    deathRecap    = "When you die, the last hits and heals you took, with how long before the end. /fgui death shows it again.",
    homeKey       = "A key binding (Key Bindings, AddOns) for the best way home that is ready: your hearthstone, then Astral Recall, then a teleport. /fgui home says which it would use.",
    auctionHelper = "At the auction house: a \"Lowest -1c\" button on the sell page, and \"Worth selling\" (or /fgui ah), what in your bags sells for more there than at a vendor. Uses the prices you have seen, so search once first. The posting helper beside the sell page suggests a price, how many and how long, and warns when the deposit may be lost; posting is always your click on the game's Post button.",
    goldLedger = "Where your gold went: every change in your gold is noted by day and kind (repairs, training, auction deposits and purchases, sales, mail, flights, quests, loot) for 60 days. /fgui ledger shows it.",
    goldActivity = "Gold an hour by activity: the time you spend questing, farming, gathering, crafting and in dungeons, with the gold and the loot each brings (loot at what it is worth as you loot it, a craft at its product less its materials). /fgui farm activities shows this week and the last four.",
    repairForecast = "Before a dungeon: when you join a group or the group finder offers a place, one line says what repairs cost now and after a run, if the run would leave your gear low. Learned from what merchants charge you and what your runs wear off. /fgui repair says it any time.",
    quickKeys     = "Two key bindings (the game's Key Bindings, under AddOns): one always uses a healthstone or your best healing potion, the other eats and drinks your best food. Kept up to date as your bags change, between fights.",
    travelBar     = "Your hearthstone and every teleport or portal you know, on one bar with their cooldowns. Place it in move mode.",
    openAll       = "A button that appears while something in your bags can be opened (a clam, a bag of loot, an unlocked lockbox). Each click opens one.",
    mapTracking   = "Right-click the minimap to open the game's tracking menu.",
    mapPing       = "When someone pings the minimap, their name is shown on it for a moment.",
    minimapZoneLevels = "As you cross into a zone, its level range shows under the minimap's zone name for a few seconds, green when it suits your level. Point at the zone name to see it again.",
    mapGroup      = "Your party or raid on the world map as dots in class colors; point at one for the name. The game gives no positions inside dungeons and raids.",
    mapWindowed   = "The world map always opens as a window, not full screen. The button at the map's top right still switches it for that time. A map add-on's own window setting can override this.",
    smallMap      = "The world map opens at three quarters of its size (/fgui mapsize to change) and fades while you move, so you can walk with it open.",
    flightTimer   = "A bar with the time left on a flight path. A route's time is learned the first time you fly it; until then the bar counts up.",
    specButtons   = "A small 1 and 2 at the top of the character window: one click changes talent set (also /fgui spec).",
    enchantCheck  = "On the character window, a red E on a piece with no enchant where one usually goes, and a G where a gem socket is empty.",
    raidGraphics  = "Shadows, liquid detail, particle density and a few other costly settings are turned down while you are inside a raid and put back when you leave.",
    fishingMode   = "While a fishing pole is equipped: sound effects at full, music and background noise down, auto-loot on. Everything goes back when the pole comes off.",
    autoCombatLog = "Starts the game's combat log file when you enter a raid and stops it when you leave (only if this started it).",
    combatLogDungeons = "The same in five-player dungeons.",
    talkingHeadHide = "Hides the box with a face that speaks during some quests. The voice still plays.",
    talkingHeadMove = "Lets you place that box in move mode.",
    bagSetMark    = "An item that belongs to a gear set saved in the equipment manager says \"Set\" in the bag window, and is never sold with your junk.",
    lootLog       = "Keeps a list of everything you loot this session. /fgui loot shows it with what a vendor would pay for it all.",
    chatKeywords  = "Words you choose are picked out in green in any channel, with a sound. Choose them with /fgui keyword and the word.",
    chatSpam      = "The same line from the same person within ten seconds is shown once (say, yell and channels).",
    chatHide      = "Lines holding a word you chose, or in a channel you chose, are not shown. /fgui chathide <word> or /fgui chathide channel <name> adds one (the same again takes it off). Your own lines and whispers always show.",     -- (15.5)
    chatNames     = "Alt-click a name in chat to invite that player. The right-click menu of a player gains Copy name and Guild invite, where the game allows.",
    whisperWindow = "Whispers open in a window with a tab for each conversation and a line to answer in. It never pops up during a fight. /fgui whispers opens it.",
    shortCommands = "/rl reloads the interface, /rc starts a ready check, /tt whispers your target. Each is left alone if another add-on already has it.",
    friendColors  = "Friends who are online are listed in their class color, with level and zone.",
    playerNotes   = "Your own note on any player, shown in their tooltip and when they join your group. /fgui note and the text, with the player targeted.",
    recentMates   = "Remembers the last forty people you grouped with. /fgui recent lists them: click to whisper, right-click to invite.",
    groupNotices  = "A line in chat and a sound when someone joins or leaves your group, and when a party is full.",
    partyQuestShare = "Party members who also use Fantasy Glass UI see how far you are with each quest, on the add-on's hidden messages (never in chat). /fgui partyquests shows who still needs which objective; theirs show whether or not you share.",     -- (15.0)
    partyStepShare = "At a ready check (or /fgui partycheck) your add-on asks your party, and answers them: who uses Fantasy Glass UI and which guide step each is on, in one line in your own chat window. It sends a hidden add-on message to your party, never chat; off until you switch it on.",     -- (15.5)
    lootNoteShare = "Your wishlist (the items you starred in the loot browser) goes to your group as a hidden add-on message when you join, and you see theirs: a drop on someone's list says so, and /fgui lootnotes lists who wants what. Never in chat; off until you switch it on.",     -- (15.5)
    lootRulesNote = "One line in your chat window when you join a group, and when the leader changes it: the loot method and from which quality it is rolled for.",     -- (15.0)
    spamSuggest   = "Whispers and channel lines that look like gold selling or adverts are noted, with one line in chat. /fgui spam lists who sent them: click twice to ignore one. Nobody is ignored unless you click; friends, guildmates and your group never count.",     -- (15.0)
    whisperKeep   = "The whisper window's conversations are kept when you log out, per person, until you clear them with /fgui whispers clear (or clear <name>). Off again forgets them.",     -- (15.0)
    bgPanel       = "In battlegrounds: a small panel with each base or flag, what the game says it is doing, a bar for its timer while it is being taken, and the score lines from the top of the screen. /fgui bg shows it at any time. Flag carriers' respawn times are not told to add-ons.",     -- (15.0)
    bgScore       = "On the battleground panel: each side's kills and deaths as two bars, and your own killing blows, kills, deaths and honor with your place in your team.",     -- (15.5)
    pvpNearWarn   = "In the open world: a line on screen and a sound when an enemy player flagged for PvP comes into view (their name plate shows), once in two minutes for the same player. Not in instances or while resting. Needs enemy name plates on.",     -- (15.0)
    rollTracker   = "Gathers everyone's /roll. /fgui rolls shows them highest first and names the winner; only 1-100 and a player's first roll count.",
    restockOn     = "Things you always want with you: /fgui restock, the item and a number. Whenever a vendor sells one, the difference is bought.",
    auctionScan   = "A Scan prices button on the auction house reads every auction at once (the auction house allows it about every 15 minutes) for the prices in tooltips and the Sell now, Hold and Vendor it hints. It also reads full scans made by other add-ons.",
    sellHints     = "In item tooltips: Sell now when an item is well above its usual price, Hold when it is cheap today, Vendor it when a vendor pays about as much or nobody lists it. Every Vendor it hint is for common and uncommon items only. On the bag window, a small square says the same: green for Sell now, amber for Hold, grey for Vendor it. From the prices you have seen and scanned.",
    otherAddonPrices = "When this add-on has no price for an item, the tooltip shows Auctionator's price, or else TSM's, with its name beside it, if that add-on is loaded. Such a price is never kept, and gives only Vendor it (when a vendor pays about as much), never Sell now or Hold. Shown in tooltips while Auction prices in tooltips is on.",
    goldPriceChart = "Hold Shift over an item for its lowest auction price each day of the last two weeks you saw or scanned it, as small bars, with new patches and holidays marked on their day. Without Shift, one quiet line says it is there.",
    goldBuybackWarn = "Selling something worth more than the vendor paid (at the auction house, or an epic) says so in one line, and again as you close the merchant if it is still in the Buyback tab. Any merchant sells it back for what you were paid, until you log out.",     -- (15.0)
    goldUndercutVisit = "When you open the auction house, and after Scan prices: one line naming your auctions that today's prices undercut since your last visit, from what the Auctions tab listed (or what you posted) then. Cancelling and posting again are your own clicks.",     -- (15.5)
    chatLinkPrice = "After each item linked in a trade or other channel, your auction price for it from this auction house (today's lowest, or the usual), in grey. Only on your screen: nothing is sent.",     -- (15.5)
    plannerGroupCode = "Plan a route your whole group can do. /fgui guide groupcode shows your code: your level and the quests in your log. Paste it in chat yourself; each friend adds it with /fgui guide groupcode add, and you add theirs. While codes are added the route keeps the quests everyone has and new ones all of you can take. Adding a code switches this on; /fgui guide groupcode clear switches it off. Nothing is sent for you.",     -- (16.0)
    plannerReplayPlan = "Keeps each plan you follow (its experience an hour and its zones), today and yesterday. /fgui guide planvs sets that against the path you really took: the pace you made, the time lost standing, and the time in zones no plan went to.",     -- (16.0)
    plannerNextTrain = "Keeps your class trainer's list as you open it. /fgui guide nextlevel says what it teaches at your next level and where the trainer on your route is, and at each level up one line names what you can now learn. Learning is yours to do.",     -- (16.0)
    plannerTurninBatch = "When the route comes back to the same quest giver later, a hand-in there of a quest you have already finished is moved up beside the first, so one visit hands in all of them.",     -- (16.0)
    plannerAltLight = "For a second character: quests in zones where your other characters spent two hours or more count for less, so the route leans to zones you have not played much.",     -- (16.0)
    goldStaleHide = "The gold window stops suggesting ideas priced from auction prices older than seven days (or the days you set with /fgui priceage 5), and its footer says how many it left out. /fgui priceage shows how old this auction house's prices are.",     -- (16.0)
    goldReagentCheck = "As a profession window opens, one line when some of your recipes cost more in materials than they sell for, at most once in five minutes. /fgui craftcost lists each recipe's materials against what it sells for.",     -- (16.0)
    goldLogoutLine = "As you log out or quit, one line: the gold you earned and spent today, and where most of it came from. It reads Gold: where it went.",     -- (15.0)
    goldScanRemind = "Opening the auction house when its prices are more than a day old (or never scanned) says so in one chat line, once a session, so you can press Scan prices.",
    sellProtect = "Selling junk (by hand or automatically) keeps a grey item when an open quest still asks for it, when it fetches at least three times what a vendor pays at the auction house, or when a vendor sells it for four times what it pays. An item on your sell list still goes.",
    sellPlan = "A Sell plan button beside the vendor: everything you could sell, in a list to look over first. Greys and your sell list are ticked, what a vendor pays about as much for is not, and what is kept says why. Only the ticked items are sold. /fgui sellplan opens it anywhere.",
    auctionMemory = "Remembers the lowest price you last saw or scanned for each item at the auction house and shows it in the item's tooltip.",
    tradeLog      = "After a trade, a line in chat says what changed hands and with whom. /fgui trades lists the last fifty.",
    bagSecMine    = "The sections you make yourself with the bag rules below (or /fgui bagrules). They come first: the first rule an item meets decides its section.",
    bagSecUpgrades = "Gear better than what you wear (the green arrow) gets its own section at the top of the bags.",
    bagSecSets    = "Items in a gear set from the equipment manager are kept together in a Gear sets section.",
    bagSecBoE     = "Gear that binds when equipped and is not yet bound to you, so it can still be sold or traded, in a section of its own.",
    bagSecMats    = "Trade goods split by kind: Cloth, Leather, Ore and stone, Herbs, Cooking ingredients, Elemental, Enchanting materials and Gems, each its own section.",
    bagSecConsumables = "Consumables split into Potions and elixirs, Food and drink, Scrolls and Bandages.",
    bagSecRecipes = "Recipes, patterns, plans and formulas in a section of their own.",
    mailButton    = "A \"Send by my rules\" button above the mail window whenever there is something to send. It sends everything below that is switched on, twelve items to a letter.",
    mailRulesOn   = "Your own mail rules, below (or /fgui mailrules), are sent too.",
    mailCloth     = "Cloth is sent to the character typed beside \"Cloth\" below. Soulbound items are never sent.",
    mailLeather   = "Leather is sent to the character typed beside \"Leather\" below.",
    mailOre       = "Ore, stone and bars are sent to the character typed beside \"Ore and stone\" below.",
    mailHerbs     = "Herbs are sent to the character typed beside \"Herbs\" below.",
    mailCooking   = "Meat, fish and other cooking ingredients are sent to the character typed beside \"Cooking ingredients\" below.",
    mailElemental = "Elemental materials are sent to the character typed beside \"Elemental\" below.",
    mailEnchanting = "Dusts, essences and shards are sent to the character typed beside \"Enchanting materials\" below.",
    mailGems      = "Gems are sent to the character typed beside \"Gems\" below.",
    mailPotions   = "Potions, elixirs, food and other consumables that are not soulbound are sent to the character typed beside \"Potions and food\" below.",
    kickRotation  = "A small bar in a group saying who is next to interrupt, and telling you (on screen, and aloud if spoken alerts are on) when it is you. Set the order with /fgui kicks <name> <name>; the group leader's order is shared. Needs the group cooldowns from players with Fantasy Glass UI. /fgui testgroup shows it with made-up group mates.",
    buffCoverage  = "A small icon on the raid and party frames of anyone missing the buff you can give (Fortitude, Mark of the Wild, Arcane Intellect, Battle Shout). Checked out of fights. /fgui testgroup shows it on sample frames.",
    classResource = "Your combo points, holy power, soul shards, chi, arcane charges, essence or runes, shown the way you design it below (Class resource): dots, a bar or a number, any size, anywhere.",
    madeByTip     = "Item tooltips say which of your characters can make the item, from the recipes noted when each opens a profession window. /fgui crafts searches them all.",
    mountButtons  = "Two small buttons you can move anywhere: a random favorite mount (one that suits where you are; click again to get off) and a random favorite pet. Both have key bindings too (Key Bindings, AddOns).",
    groupCDs      = "A small panel, in a group, listing who has a battle resurrection, an interrupt, a big defensive or a raid cooldown, and whether it is ready or how long until it is. Group members with Fantasy Glass UI tell each other (whether or not this panel is on); others are not listed.",
    totemBar      = "Four buttons, one for each element. Left-click drops the totem chosen for it, right-click takes the one that is down away, and the mouse wheel over a button chooses another (not in a fight). The totem that is down shows with its time left. Only for Shamans.",
    acceptShared  = "When another player sends you a layout, profile or theme (/fgui send), it opens in the preview, where you choose whether to take it. Off: anything sent is ignored.",
    hideRaidManager = "Hides the game's raid manager, the panel that slides out from the left edge of the screen in a group. The Raid tools panel has ready checks, markers and role polls, and leaving a group is in the game menu or on your portrait. If you use the game's own raid frames, its group filters (which groups to show) go with it.",
    healthNumbers = "Health on the unit frames, raid frames and nameplates is shown as an amount (12.4k) instead of a percentage.",
    powerNumbers  = "Mana, rage, energy and the rest are shown as an amount instead of a percentage.",
    xpNumbers     = "The experience and reputation bar shows amounts (2,340 / 8,800) instead of a percentage.",
    starcutControls = "Under Starcut the add-on's own controls are cut like gems: a small gem on each side of a button, a gem for a switch's knob, a slider's thumb and on scroll bars, a diamond round a close button, gems for bullets. Nothing moves and every click area stays as it is. Off: the plain boxes, with Starcut kept on everything else.",
    starcutMinimap = "Under Starcut the square minimap has its corners cut, the zone's name and the clock sit on pointed plates, the small buttons under the map get a diamond behind them, and three gems under the map show how far through the level you are (blue while rested), whether mail is waiting and how worn your gear is (cracked at 20% or less). Point at a gem for the number.",
    minimapDiamond = "A diamond minimap, cut like the Starcut portrait, with a fine rim and a star on each point. It takes the place of round or square while it is on. The zone, coordinates and clock stay on it.",
    minimapRound  = "A round minimap instead of the square one, with a rim in your theme's color. The zone, coordinates and clock stay on it.",
    pixelPerfect  = "Sets the whole interface to the scale where one of its pixels is one of your screen's, so thin rims and lettering stay sharp. Switching it off puts back the scale the game had. Interface size, in Look and themes › Accessibility, still works on top of it.",
    bgHelper      = "A small bar at the top of the screen while you wait for a battleground: how long you have waited and the game's estimate, then how long the invitation has left. When you are in, a countdown to the start of the battle. /fgui bgscore shows the score.",
    holidayJobs   = "A holiday that is on in the game's calendar is added to your checklist as a daily job, and taken off when it ends. /fgui events lists what is on now and in the next two weeks.",
    queueAlert    = "When a dungeon finder or battleground invitation arrives: a sound you hear from another window, the taskbar icon flashing, and a notice.",
    guildNotices  = "The guild message of the day as a notice when you log in or it changes, and a notice when a friend or guild mate comes online.",
    guildEventRemind = "When you log in, one line each for the guild's and your own calendar events today and tomorrow. /fgui guildevents shows them all.",     -- (15.5)
    bossShot      = "Takes a screenshot when a boss dies and when you earn an achievement.",
    consumeBar    = "A small bar that fills itself with the potions, bandages, food and drink, flasks, elixirs and scrolls in your bags, one button each, with how many you have. Click to use. It is laid out again between fights; place it in move mode.",
    meterAuto     = "The meter's drawer comes out by itself when a fight starts and tucks itself away eight seconds after it ends. Open or close it yourself and it is left as you set it. Needs the drawer on the chat box.",
    setsFollowSpec = "Each talent set remembers the gear set you last put on while it was active (with the gear set buttons or the game's equipment manager). Switch talent sets and that gear set goes on by itself. Nothing to set up. Presets never change this.",
    whisperInvite = "A friend or guildmate who whispers you the word inv is invited to your group, whenever you are able to invite. /fgui invword changes the word. Presets never change this.",
    whisperInviteAll = "With \"Invite by whisper\" on: anyone who whispers the word is invited, not only friends and guildmates. Presets never change this.",
    declineDuels  = "Turns down duel requests for you and says in chat who asked. Hold Shift as one arrives to answer it yourself. Presets never change this.",
    meterDock     = "The damage meter comes out of the side of the chat box, as tall as the chat box. The small tab on its edge tucks it away and brings it out again (so does /fgui meter). Switch this off to have the meter as a window of its own that you place in move mode.",
    bagWindow     = "All your bags in one window with categories, search and sorting.",
    bankWindow    = "The bank in one window, in the same style.",
    storage       = "Remembers each character's bags and bank so you can look at them from any character (/storage).",
    chat          = "Class-colored names, timestamps and wheel scrolling in chat.",
    chatSkin      = "The chat window's background and lettering in our style.",
    chatExtras    = "Clickable web links, a Copy button on each chat tab, and chat history after a reload.",
    chatBubbles   = "Speech bubbles over characters' heads in our style.",
    bubbleNames   = "Shows the speaker's name above each chat bubble.",
    bubbleMotion  = "A new chat bubble pops in, and a yell gives it a small shake. \"Reduce motion\" turns this off as well.",
    bubbleNameGlow = "When someone nearby says your name, it shows in your accent color and the bubble glows.",
    bubbleQuietRepeats = "A line someone says again within a minute shows as its first few words, a little see-through.",
    bubbleBossBig = "A boss's yell gets a bigger bubble in the heading lettering, and a raid warning a barbed frame. A player's yell is a size larger too. If a boss says your name, it flashes red and the raid warning sounds.",
    bubbleKeywords = "The words you chose for chat keyword alerts are lit in a bubble too, and it glows green.",
    bubbleMarkers = "Raid markers written in a line, like {skull} or {rt1}, are drawn as their icons.",
    bubbleOwnBar = "Your own bubbles carry a bar in your accent color on the right, so you can find them.",
    bubbleTyping = "While you type a line to your party, party members who use Fantasy Glass UI with this on see three dots by your party frame, and you see theirs on yours. Only that you are typing is sent, never the words. Not in a raid. Off as it comes.",     -- (14.5)
    minimapSky = "On a Celestial theme the sun by day and the moon by night ride the minimap's edge or its round ring, by the game's clock. Off: neither shows.",     -- (14.5)
    minimapGemsRow = "Under Starcut, a round or diamond minimap keeps the three status gems (experience, mail, durability) as a small row under the map, where the square panel had them.",     -- (14.5)
    trackerZones = "The quest tracker puts your quests under the zone each is in. Click a zone's name to fold it, and again to open it.",     -- (14.5)
    trackerCompact = "One line a quest on the tracker, with how many of its objectives are done. The quest you follow keeps its objectives.",     -- (14.5)
    snapWindows = "A Fantasy Glass UI window you drag, such as the bags or these settings, snaps to the edges of the add-on's other open windows when it is let go near one. Hold Shift to place freely.",     -- (14.5)
    posPerScreen = "Where your panels and windows are is kept for each screen size. Back on a size you played on before, its places come back; on a new size, the places carry over as before.",     -- (14.5)
    bubbleShapes = "Fantasy bubbles are scrolls with rolled ends, Celestial ones have small stars along their edges, and Glass ones are frosted inside the rim. Each has a soft shadow in the theme's color, and a holiday theme or a holiday's NPC adds its own small mark. Celestial stars are brighter at night by the game's clock.",
    bubbleEmoteIcons = "An emote's bubble has three small dots in place of its tail, and a small picture for a wave, a laugh, a cheer, a dance, tears, love, sleep or anger.",
    bubbleTarget = "The bubble of the one you have targeted carries a small glint on its corner.",
    bubbleSound = "With the sound pack on, a yell or a boss's line in a bubble plays a soft sound in your theme's style, at most once every 3 seconds.",
    bubbleRepeatCount = "A line someone says again within a minute carries a small count, like x3.",
    bubbleClassName = "After the speaker's name on a bubble, their class in words, like Mage, with their level and guild when they are in view.",
    bubbleEmoteSoft = "An emote's bubble is a little see-through, and its words lean to the emote color.",
    bubbleIgnored = "Bubbles of players on your ignore list are hidden.",
    bubbleHideRaid = "No chat bubbles while you are in a raid group. Inside dungeons and raids the game keeps bubbles from add-ons, so there they stay.",
    bubbleHideCity = "No chat bubbles in cities and inns, where you rest. To keep them away from places of your own choosing, like an auction house or a bank, type /fgui bubblezone where you stand.",
    bubbleMood = "A line ending in \"!\" gets a bolder rim, a question a small glint, and a laugh (lol, haha) a small bounce. An epic or legendary item linked in it sparkles in its color.",
    bubbleFold = "A web address shows as [link], and a very long line stops after about 140 letters with \"... (more in chat)\". In Streamer mode web addresses are always hidden.",
    bubbleQuest = "When an NPC named in one of your quests speaks, the bubble takes that quest's color from the quest tracker.",
    bubbleThreads = "When someone answers a person by name, a faint thread joins their two bubbles.",
    bubblePortraits = "A small portrait of the speaker on the bubble's name tab, when they are in view: your target, your group, a boss or a nameplate.",
    bubbleShorthand = "For newer players: shorthand in a line is explained after it, like (WTS: want to sell) or (LFM: looking for more).",
    bubbleParty = "A party member's line shows beside their party frame for a few seconds. Needs the add-on's own party frames.",
    bubbleClicks = "Hold Alt over a bubble: click it to whisper the speaker, Shift-click to copy the line, and point at a link in it to see its tooltip. Only while Alt is held do bubbles take the mouse.",
    bubbleGroupNotes = "The game makes no bubble for these, so they come as small notes: your group's emotes, party lines from too far away for a bubble, and guild lines from guildmates near you. A note stands over the speaker's nameplate when it shows, otherwise with the other notes.",
    bubbleWhisperPeek = "A whisper shows as a short, dimmed note over the sender's nameplate when it shows, otherwise with the other notes. Never in Streamer mode.",
    bubbleMyEmotes = "Your own emotes show as a small note over your character, seen only by you.",
    bubbleChimes = "With the sound pack on, a soft chime for a party line, a raid warning and your name, each at most once every few seconds. Add-ons can't tell when the game is in the background, so whether you hear them then is up to the game's own Sound in background setting.",
    bubbleRoleplay = "Roleplay mode: an emote is told as narration, without a name tab, parts written ((like this)) are dimmed as out of character, and names show without realm, class or guild.",
    bubbleVendorQuiet = "A merchant you have traded with speaks in a muted bubble. Merchants are known by the ones whose window you have opened.",
    bubbleOutline = "An outline round the letters in chat bubbles, easier to read over a busy scene.",
    bubbleSpeak = "While spoken alerts or reading aloud are on, each new bubble's line is read aloud with the speaker's name (the words only in Streamer mode). Your own lines are not read.",
    speechNotes = "Small bubbles from the add-on itself: a /roll nearby, a loot roll won, an achievement in your group or guild, a party member's new level, your pet's arrival and new level, new letters at the mailbox, and new lines from the quest guide and the planner. At most three at once, away in Quiet mode, no names in Streamer mode.",
    bubbleLanguage = "When someone speaks a language you don't know, like the other faction's, their bubble's name says which one. Someone of the other faction in view gets an edge in its color under their name.",
    bubbleFriends = "A small heart before a friend's name and a small crest before a guildmate's on their bubble.",
    bubbleLetters = "A line in Korean, Chinese or Russian is drawn in the game's own font when your lettering doesn't have those letters.",
    bubbleCalls = "In a battleground, a quick call like \"inc\", \"help\", \"flag\" or \"efc\" glows orange and shakes.",
    quests        = "A banner when a quest is accepted or completed, and a hint at the best-selling reward.",
    autoQuest     = "Accepts and turns in quests for you without asking.",
    autoSell      = "Sells gray items whenever you open a vendor.",
    junkReview    = "At a vendor, the junk that would be sold is listed first, once a visit, with what it brings in. Click a line to keep that item this time, right-click to never sell it, then Sell. The bag window's Sell junk button shows the list too. With this on, Auto-sell asks instead of selling.",
    merchantSearch = "A search box above the vendor's window. What does not match is dimmed, for sale or on the buy-back page, and it says how many more matches the other pages hold.",
    autoRepair    = "Repairs your gear whenever you open a vendor that can.",
    vendorSummary = "When you close a vendor, one line in chat says what the visit came to: what you sold, bought and repaired, and the total. It takes the place of the junk seller's and auto-repair's own lines.",
    mailTools     = "Buttons at the mailbox to collect all gold or open everything. Beside the inbox, what is waiting, sorted: sales, each expired auction with why it did not sell, won auctions, letters from players and cash on delivery, with the game's Open All button ringed.",
    afkScreen     = "While you are away: the interface fades, the camera drifts, and a panel shows session statistics.",
    levelShot     = "Takes a screenshot each time you gain a level.",
    barTexture    = "A texture on health and power bars in your family's material instead of a flat one: frosted on Glass, metal on Fantasy, starlight on Celestial.",
    rounded       = "Rounded corners on panels and buttons on glass themes, and on the windows of sky themes when Starcut does not cut them. Each theme has its own radius: sharper on bold themes, softer on calm ones.",
    glassFrost    = "Glass panes catch a frost along their two sides, bright at the top and fading away going down, so it never boxes the pane in.",
    themeMotion   = "A little life in the theme: now and then a glint runs along the top of a glass window, and Fantasy corner pieces flicker softly like candlelight. Still in a fight and with Reduce motion. (Celestial's stars have Still sky.)",
    themeNumbers  = "Health, power, aura and cooldown numbers on Fantasy Glass UI's frames take a face that suits the theme, chosen from the lettering the add-on already carries: squared figures for Glass, book and carved figures for Fantasy, future ones for Celestial. Not with Readable or Dyslexia-friendly lettering, nor in languages the faces do not cover.",
    themeFonts    = "Each theme brings a lettering that suits it: modern faces for Glass, book and carved letters for Fantasy, scholarly ones for Celestial. Readable and Dyslexia-friendly lettering are never replaced. Off: the lettering you chose.",
    themeQuality  = "Item quality colors on bag slots and gear lean a little toward your theme: purple is still epic and blue still rare.",
    nightMode     = "For playing in a dark room: the words, the light along the panes, the rims and the accent are dimmed a little.",
    colorblindAccent = "With color-blind safe colors on, an accent in a hue your kind of color vision mixes up moves to one you tell apart, and every accent is kept bright enough to stand out.",
    themeOfWeek   = "Once a week at login, one line in chat names the theme of the week. /fgui theme week puts it on; /fgui theme back takes it off.",
    -- (16.0) the analytics pack
    fightGaps16   = "Each fight in /fgui fights also shows the stretches of more than two seconds when you cast nothing, on a small timeline, and how much of the fight you were busy. Auto attacks do not count.",
    fightTools16  = "/fgui fights compare puts two fights side by side (the same boss or dummy where there is one). /fgui fights copy gives one line about a fight in a box to copy, for Discord or chat. Nothing is sent for you.",
    deathPatterns16 = "Notes each death of this character: what killed you, where, and the potion, healthstone or life-saving spell you still had ready. /fgui deaths shows what keeps happening over your last 20.",
    sinceLast16   = "After a few days away (three unless set with /fgui sincelast days 5), one card at login shows your last stretch of play: level, gold, gear, reputation and quests, and who else you played meanwhile.",
    personalBests16 = "Keeps your bests with the day each was set: fastest level, best gold in an hour, best damage a second and most damage in a fight, longest fight survived and best dummy run. /fgui bests shows them.",
    sessionNudge16 = "After two hours of play (or the time set with /fgui sessionnudge 90), one gentle line in chat with your session so far, then again after each as many more. Never during a fight.",
    monthlyRecap16 = "Notes each day's play time, level and gold for each character. /fgui month shows the month with a bar for each day, and the months before.",
    zonePace16    = "Times your levelling in each zone: experience an hour and part of a level an hour. /fgui zonepace lists your zones, fastest first; /fgui zonepace all adds your other characters.",
    -- (16.0) the Workbench pack
    craftPlan16   = "/fgui craftplan turns every character's crafting queue into steps in order: what one of your characters can make for a later step comes first, and each step says what it needs and who holds it.",
    shopList16    = "/fgui shoplist lists what all your crafting queues still need after every character's bags, bank and mail, each from its cheapest source, with a box to copy the list.",
    recipeFinder16 = "/fgui findrecipe <item> says which of your characters can make it, or, when none can, the trainers and vendors you have seen that teach or sell it.",
    gatherRoute16 = "/fgui gatherroute draws a loop on the world map through this zone's herb and ore spots that your skill can gather, starting nearest to you. /fgui gatherroute off takes it away.",
    craftRequests16 = "On an alt, /fgui request <item> [count] [for <name>] asks one of your characters for a craft. That character sees it at the bank or the mailbox; /fgui requests lists them. Nothing is mailed or made for you.",
    profMilestones16 = "/fgui profnext shows the next rank of each profession, the skill and level it needs and the limit it raises, and the next recipes a trainer teaches.",
}
local NO_PRESET = { tipTitle = true, tipRealm = true, tipGuild = true, tipGuildRank = true, tipLevel = true, tipFaction = true, tipPvP = true, tipHealthBar = true, tipTarget = true, tipRole = true, tipFriend = true, tipHealth = true, tipCombatHide = true,
                    totemBar = true, acceptShared = true, hideRaidManager = true, healthNumbers = true, powerNumbers = true, xpNumbers = true, bagSecMine = true, bagSecUpgrades = true, bagSecSets = true, bagSecBoE = true, bagSecMats = true, bagSecConsumables = true, bagSecRecipes = true,
                    mailButton = true, mailRulesOn = true, mailCloth = true, mailLeather = true, mailOre = true, mailHerbs = true, mailCooking = true, mailElemental = true, mailEnchanting = true, mailGems = true, mailPotions = true,
                    pixelPerfect = true, minimapRound = true, minimapDiamond = true, starcutFramesOnly = true, starcutOrnaments = true, starcutMotion = true, starcutGems = true, starcutFacetLight = true, starcutGemsMore = true, starcutRaceArt = true, starcutBadges = true, starcutThreatRing = true, starcutGlowAccent = true, starcutCalmFights = true, glassFrost = true, themeMotion = true, themeFonts = true, themeNumbers = true, themeQuality = true, nightMode = true, colorblindAccent = true, themeOfWeek = true, toolWindowsTheme = true, starcutAuras = true, frameBadges = true, plateMarks = true, barEngine = true, fishingMode = true, raidGraphics = true, autoCombatLog = true, combatLogDungeons = true, restockOn = true, talkingHeadHide = true, talkingHeadMove = true, starcutControls = true, starcutMinimap = true,
                    chatSpam = true, bossShot = true, barTexture = true, rounded = true, autoQuest = true,       -- look options and anything that acts for you
                    themeDetails = true, secondAccent = true, headerLift = true, modalTint = true, tipHeader = true,     -- (14.0) the Look presets' switches (Calm, Rich, Showcase)
                    glassWorldTint = true, headingCaps = true, themeRaidLock = true,     -- (14.0)
                    plateCastImportant = true,     -- (14.5: a choice to show less, never a preset's)
                    starcutContrast = true, dyslexiaSpacing = true, combatCues = true, bossNoteSpeak = true,     -- (15.0: accessibility, your own choice)
                    speakAlerts = true, readDialog = true, readHover = true, bubbleSpeak = true, speakDirections = true,   -- (16.0.2) speech: never a preset's,
                    keyNavSay = true, screenReader = true,                                                                 -- it talks over everything
                    guideVoice = true, guideCues = true,     -- (15.5: accessibility, your own choice)
                    bubbleTyping = true, minimapSky = true, minimapGemsRow = true, trackerZones = true, trackerCompact = true, snapWindows = true, posPerScreen = true,     -- (14.5)
                    shareRoute = true,     -- (15.0: it sends to your party, the owner's choice only)
                    partyStepShare = true, lootNoteShare = true,     -- (15.5: they send to your group, the owner's choice only)
                    bubbleHideRaid = true, bubbleHideCity = true, bubbleHideCombat = true,     -- (14.0 polish: hide switches; Everything never hides bubbles)
                    bubbleMotion = true, bubbleShapes = true, bubbleMood = true, bubbleThreads = true, bubbleEmoteIcons = true, bubbleOwnBar = true, bubblePortraits = true,
                    barHotkeys = true, barMacroNames = true, barButtonStates = true, barReadyFlash = true, barTextPlates = true, ufForecast = true, quietErrors = true, snapPanels = true, chatNameSound = true,
                    repFollow = true, gossipOne = true, repairGuild = true, clock12 = true, clockServer = true, tooltipIDs = true,
                    autoInvite = true, fastLoot = true, deleteFill = true, skipCinematics = true, bagCombatUse = true,
                    junkReview = true, bagSoulboundMark = true,          -- (14.5: a list that pops up, a mark on most gear: your choice only)
                    bagQualityTint = true, reagentBars = true,          -- (15.0: a look and a small frame: your choice only)
                    autoStand = true, autoDismount = true, autoRes = true, autoSummon = true, autoGreed = true, chatEditTop = true, chatButtons = true,
                    setsFollowSpec = true, whisperInvite = true, whisperInviteAll = true, declineDuels = true, meterAuto = true,
                    lootBindSolo = true, autoRoleCheck = true, combatAlert = true,
                    tweakCamera = true, tweakErrorVoice = true, tweakBgSound = true, tweakScreenshot = true,
                    tweakAutoLoot = true, tweakLootMouse = true, tweakSelfCast = true, tweakPlateRange = true, tweakPlateStack = true, tweakPlateTarget = true, tweakPlateDim = true, tweakCameraFollow = true, tweakWeather = true, tweakBgFps = true, tweakTutorials = true, tweakProfanity = true, tweakMusic = true, tweakAmbience = true, tweakDeathGrey = true, tweakGlow = true }
local MINIMAL = {
    damageMeter = true, threatMeter = true,
    unitFrames = true, ufParty = true, ufBoss = true, launcher = true, mirrorBars = true, raidFrames = true, playerCast = true, auraBars = true, xpBar = true, nameplates = true,
    actionBars = true, cooldownText = true, minimap = true, infobar = true, questTracker = true, questLog = true, windows = true,
    tooltip = true, bagWindow = true, bankWindow = true, storage = true, chat = true, chatSkin = true,
}
-- RESTYLE (12.0, "Just restyle the game's own"): Minimal without the parts that replace the game's own
-- frames, bags and quest tracker; the windows, tooltips, chat, minimap and action bars get the look.
local REPLACES = { unitFrames = true, ufParty = true, ufBoss = true, raidFrames = true, playerCast = true, auraBars = true,
                   nameplates = true, bagWindow = true, bankWindow = true, questTracker = true, questLog = true }
-- What a preset would set a switch to; nil means "leave it as it is".
--   EVERYTHING  every feature on
--   STANDARD    how the add-on comes: everything except the four that flash, pop up or act on their
--               own (notifications, the aggro warning, the AFK screen, level-up screenshots)
--   MINIMAL     the core interface only
function ns:PresetValue(preset, key)
    if NO_PRESET[key] then return nil end
    if preset == "EVERYTHING" then return true end
    if preset == "MINIMAL" then return MINIMAL[key] and true or false end
    if preset == "RESTYLE" then return (key ~= "damageMeter" and key ~= "threatMeter" and MINIMAL[key] and not REPLACES[key]) and true or false end
    local d = ns.defaults[key]
    if type(d) == "boolean" then return d end
    return nil
end

-- Shared with the setup wizard: the switches, what each does, and the presets.
-- Simple settings (12.0): the switches most players look for, shown when "Show all options" is off.
-- The rest are still there, one click away, and the search of all options always finds them.
ns.simpleFeatures = {}
for _, key in ipairs({
    "unitFrames", "ufParty", "raidFrames", "nameplates", "playerCast", "xpBar",
    "actionBars", "barEngine", "cooldownText",
    "roleHUD", "classBar", "threatMeter", "damageMeter", "threatCompact", "meterDock", "meterAuto", "deathRecap", "bossTimer", "buffMissing",
    "minimap", "buttonBag", "infobar", "mapCoords", "clock12",
    "windows", "characterWindow", "tooltip", "itemCounts", "questTracker", "questLog", "autoQuest",
    "toasts", "lootRoll", "rollAdvice", "bossGuide", "weeklyRecap", "afkScreen",
    "chat", "chatSkin", "whisperWindow", "shortCommands",
    "bagWindow", "bankWindow", "upgradeArrows", "upgradePrompt",
    "autoSell", "autoRepair", "trainAll", "mailTools",
    "autoInvite", "skipCinematics", "autoRes", "autoSummon", "fastLoot",
    "tweakCamera", "tweakAutoLoot", "tweakTutorials",
}) do ns.simpleFeatures[key] = true end
-- The focused view keeps these optional systems discoverable only in All options.
for key in pairs(ns.reforgedScope or {}) do ns.simpleFeatures[key] = nil end

-- (which sections show in simple settings is in Categories.lua: those with an everyday switch, and a few more)
function ns:SettingsSimple() return type(ns.root) == "table" and ns.root.settingsMode == "simple" end
-- (17.0) the settings window's level: BASICS, MORE or EVERYTHING
function ns.SettingsLevel17()
    if ns:SettingsSimple() then return "BASICS" end
    return (type(ns.db) == "table" and ns.db.settingsShortTree16 == true) and "MORE" or "EVERYTHING"
end

-- (16.0, batch D) bars, chat, tooltips, layout and reading: each switch in its group, with what it does.
do
    local add = {
        ["Action bars"] = {
            { "barCdStyle16", "Action bars: outlined cooldown numbers" },
            { "barIdleFade16", "Action bars: dim out of a fight" },
        },
        ["Minimap and info bar"] = {
            { "durabilityLow16", "Low durability diamond" },
        },
        ["Windows, tooltips and quests"] = {
            { "tipCompact16", "Smaller tooltips" },
            { "tipStatDiff16", "Tooltips: what would change if I wore it" },
            { "errorsShort16", "Shorter red error lines" },
            { "errorsMove16", "Movable red error line" },
            { "moveGuides16", "Alignment lines in move mode" },
            { "edgeDock16", "Panels slide away at the screen's edge" },
            { "trackerBars16", "Quest tracker: progress bars" },
        },
        ["Look, sounds and notifications"] = {
            { "readingRulerGame16", "Reading ruler in quests and books" },
        },
        ["Chat and people"] = {
            { "chatTabCounts16", "Chat tabs: dividers and unread counts" },
            { "whisperDetails16", "Whisper window: class and last time" },
        },
    }
    local desc = {
        barCdStyle16 = "The countdown numbers on your action buttons with a dark outline, at the size you choose below, and none on a cooldown shorter than the time you set. Needs Action bars on.",
        barIdleFade16 = "Out of a fight, action bars that always show dim to the strength you choose below. They come back as you point at one, pick up a spell or item, or a fight starts. Only how see-through they are changes, so it is safe in a fight.",
        durabilityLow16 = "A small diamond with your lowest durability, only while something you wear is under 30%: amber, then red under 10%. Move it in move mode (/fgui move).",
        tipCompact16 = "The game's tooltips a little smaller, for a busy screen.",
        tipStatDiff16 = "Point at a piece of gear and its tooltip lists what would change against what you wear in that slot: +12 Stamina in the good color, -3 Agility in the bad one.",
        errorsShort16 = "The commonest red error lines in a few words: No mana, Not ready, Too far, Face the target, Bags full. Other lines stay as the game writes them.",
        errorsMove16 = "The game's red error line can be moved in move mode (/fgui move), like the add-on's panels.",
        moveGuides16 = "While you drag a panel in move mode, thin lines in your accent show where its edges or middle line up with another panel or the middle of the screen.",
        edgeDock16 = "A panel you left against an edge of the screen slides out of the way with a sliver showing, and comes back as you point at it. Never in a fight or in move mode, and never the game's protected frames.",
        readingRulerGame16 = "The reading ruler, a soft band with a line in your accent, also over the quest log, a quest's text and books and letters. It follows the mouse.",
        chatTabCounts16 = "A thin divider in your accent between chat tabs, and on each tab how many lines came in while you were reading another. The count goes when you open the tab.",
        trackerBars16 = "In the quest tracker, a slim bar in your accent under each objective that counts (8/10 wolves, or a progress bar), full and green when it is done. Needs Quest tracker on.",
        whisperDetails16 = "In the whisper window, each person's tab in their class color, with how long ago they last wrote (5m, 2h). Needs Whisper window on.",
    }
    for k, v in pairs(desc) do DESC[k] = v end
    for _, group in ipairs(groups) do
        for _, opt in ipairs(add[group[1]] or {}) do
            group[2][#group[2] + 1] = { opt[1], opt[2] }
        end
    end
end
ns.featureGroups, ns.featureDesc = groups, DESC
ns.featureLabels = {}                                        -- each switch's name, by its key
for _, group in ipairs(groups) do for _, opt in ipairs(group[2]) do ns.featureLabels[opt[1]] = opt[2] end end

-- Switches that only do something while another is on (11.10.0): shown dimmed while it is off,
-- and their card says which one they need.
-- (14.0) A switch under one that starts off (colorblindAccent under colorblind) is nested in Categories.lua instead.
local NEEDS = {
    tipTitle = "playerTips", tipRealm = "playerTips", tipGuild = "playerTips", tipLevel = "playerTips", tipFaction = "playerTips",
    tipPvP = "playerTips", tipHealthBar = "playerTips", tipRole = "playerTips", tipFriend = "playerTips", tipHealth = "playerTips",
    tipCombatHide = "playerTips", tipGuildRank = "tooltip", tipTarget = "tooltip", tipHeader = "tooltip",
    barButtonStates = "actionBars", barReadyFlash = "actionBars", barTextPlates = "actionBars", ufForecast = "unitFrames", ufLowHealth = "unitFrames",
    goldPriceChart = "auctionMemory", goldScanRemind = "auctionScan",     -- (14.5)
    goldLogoutLine = "goldLedger",     -- (15.0)
    goldUndercutVisit = "auctionHelper", chatLinkPrice = "auctionMemory",     -- (15.5)
    questRewards = "questTracker", bubbleNames = "chatBubbles", bubbleMotion = "chatBubbles", bubbleNameGlow = "chatBubbles", bubbleQuietRepeats = "chatBubbles", bubbleBossBig = "chatBubbles", bubbleKeywords = "chatBubbles", bubbleCalls = "chatBubbles", bubbleLetters = "chatBubbles", bubbleMarkers = "chatBubbles", bubbleFriends = "chatBubbles", bubbleLanguage = "chatBubbles", bubbleOwnBar = "chatBubbles", bubbleShapes = "chatBubbles", bubbleEmoteIcons = "chatBubbles", bubbleTarget = "chatBubbles", bubbleSound = "chatBubbles", bubbleRepeatCount = "chatBubbles", bubbleClassName = "chatBubbles", bubbleEmoteSoft = "chatBubbles", bubbleIgnored = "chatBubbles", bubbleHideRaid = "chatBubbles", bubbleHideCity = "chatBubbles", bubbleMood = "chatBubbles", bubbleFold = "chatBubbles", bubbleQuest = "chatBubbles", bubbleThreads = "chatBubbles", bubblePortraits = "chatBubbles", bubbleShorthand = "chatBubbles", bubbleParty = "chatBubbles", bubbleClicks = "chatBubbles", bubbleGroupNotes = "chatBubbles", bubbleWhisperPeek = "chatBubbles", bubbleMyEmotes = "chatBubbles", bubbleChimes = "chatBubbles", bubbleRoleplay = "chatBubbles", bubbleVendorQuiet = "chatBubbles", bubbleOutline = "chatBubbles", bubbleSpeak = "chatBubbles", ufThemeBars = "unitFrames", chatButtons = "chat", starcutFramesOnly = "unitFrames", starcutOrnaments = "unitFrames", starcutMotion = "unitFrames", starcutGems = "unitFrames", starcutFacetLight = "unitFrames", starcutRaceArt = "unitFrames", starcutBadges = "unitFrames", starcutThreatRing = "unitFrames", starcutGlowAccent = "unitFrames", starcutCalmFights = "unitFrames", starcutControls = "unitFrames", starcutMinimap = "minimap", starcutAuras = "unitFrames", frameBadges = "unitFrames", plateMarks = "nameplates",
    bagSecMine = "bagWindow", bagSecUpgrades = "bagWindow", bagSecSets = "bagWindow", bagSecBoE = "bagWindow",
    starcutGemsMore = "starcutMinimap",
    raidHealerMode = "raidFrames", threatCompact = "threatMeter",     -- (14.5)
    ufBossCompact = "ufBoss", castLatency = "playerCast", interruptLine = "fightLog",     -- (15.0)
    fightDetails = "fightLog", ufPartyPets = "ufParty", raidLowHealth = "raidFrames", myAggroRim = "unitFrames",     -- (15.5)
    bossNoteSpeak = "bossNotes", starcutContrast = "unitFrames",     -- (15.0)
    runSummary15 = "runLog",     -- (15.0)
    runSplits155 = "runLog", entranceCheck155 = "runLog", mobNoteNear155 = "bossNotes", lockoutGem155 = "starcutMinimap",     -- (15.5)
    plateHealthPlate = "nameplates", plateCastImportant = "plateExtras",
    plateThreatClear = "nameplates",     -- (15.0)
    minimapGemsRow = "starcutMinimap", trackerZones = "questTracker", trackerCompact = "questTracker", bubbleTyping = "ufParty",     -- (14.5)
    shareRoute = "questGuide", followLeaderRoute = "questGuide",     -- (15.0)
    plannerGroupCode = "questGuide", plannerReplayPlan = "questGuide", plannerNextTrain = "questGuide", plannerTurninBatch = "questGuide", plannerAltLight = "questGuide",     -- (16.0)
    minimapZoneLevels = "minimap",   -- (14.5)
    bagSecMats = "bagWindow", bagSecConsumables = "bagWindow", bagSecRecipes = "bagWindow",
    bagBindMarks = "bagWindow", bagSoulboundMark = "bagWindow", bagPlacePerChar = "bagWindow",      -- (14.5)
    bagQualityTint = "bagWindow",      -- (15.0)
    bagKeyring = "bagWindow", briefMailExpiry = "loginBriefing",     -- (15.5)
    powerTicks = "unitFrames", comboPlanner = "unitFrames",     -- (15.0) they draw on our own unit frames
    seasonDecor = "unitFrames", starcutSpellsTalents = "windows",     -- (15.5)
    fightGaps16 = "fightLog", fightTools16 = "fightLog",     -- (16.0)
}
ns.featureNeeds = NEEDS
NEEDS.barCdStyle16, NEEDS.barIdleFade16, NEEDS.chatTabCounts16, NEEDS.trackerBars16 = "actionBars", "actionBars", "chat", "questTracker"     -- (16.0)
local function UnavailableFeature(self, key)
    if self.ReforgedRecorderWanted then
        if key == "questGuide" and not self:ReforgedRecorderWanted("FantasyGlassUI_Planner", "FantasyGlassUI_Gold") then return true end
        if (key == "minimapPlanner" or key == "shareRoute" or key == "followLeaderRoute")
            and not self:ReforgedRecorderWanted("FantasyGlassUI_Planner") then return true end
        if key == "minimapGold" and not self:ReforgedRecorderWanted("FantasyGlassUI_Gold") then return true end
        if (key == "plannerGroupCode" or key == "plannerReplayPlan" or key == "plannerNextTrain" or key == "plannerTurninBatch" or key == "plannerAltLight")
            and not self:ReforgedRecorderWanted("FantasyGlassUI_Planner") then return true end     -- (16.0)
        if (key == "goldStaleHide" or key == "goldReagentCheck") and not self:ReforgedRecorderWanted("FantasyGlassUI_Gold") then return true end     -- (16.0)
    end
    if self.ReforgedFeatureAvailable and not self:ReforgedFeatureAvailable(key) then return true end
    if key == "interruptLine" and not self.reforgedAnalyticsReady then return true end
    return (self.aurasLocked and LOCKED_HIDE[key]) and true or false
end
function ns:FeatureHidden(key)
    local seen = {}
    while key and not seen[key] do
        if UnavailableFeature(self, key) then return true end
        seen[key] = true
        key = NEEDS[key]
    end
    return false
end
function ns:ReforgedFocusedFeature(key)
    local seen = {}
    while key and not seen[key] do
        if self.reforgedScope and self.reforgedScope[key] then return false end
        seen[key] = true
        key = NEEDS[key]
    end
    return true
end
function ns:FeatureLabel(key, label) return (ns.aurasLocked and LOCKED_LABEL[key]) or label end
local function EachFeature(fn)
    for _, group in ipairs(groups) do
        for _, opt in ipairs(group[2]) do
            if not ns:FeatureHidden(opt[1]) then fn(opt[1], opt[2]) end
        end
    end
end
-- Set every switch a preset has an opinion on. Returns how many changed.
function ns:ApplyPreset(preset)
    local changed = 0
    EachFeature(function(key)
        local v = ns:PresetValue(preset, key)
        if v ~= nil and (ns.db[key] and true or false) ~= v then
            ns.db[key] = v
            changed = changed + 1
        end
    end)
    return changed
end
-- Which preset the switches match right now, or nil when they have been set by hand.
function ns:CurrentPreset()
    for _, preset in ipairs({ "STANDARD", "EVERYTHING", "MINIMAL", "RESTYLE" }) do
        local same = true
        EachFeature(function(key)
            local v = ns:PresetValue(preset, key)
            if v ~= nil and (ns.db[key] and true or false) ~= v then same = false end
        end)
        if same then return preset end
    end
end
-- (14.0) Look presets: three looks for the 14.0 visuals, beside the feature presets above. Those say which
-- features are on and leave the look alone (NO_PRESET); these set how themes, Starcut and chat bubbles look and
-- nothing else: never what a feature does, accessibility (Reduce motion, Still sky, color-blind colors, night
-- mode, text size) or privacy (streamer mode). Starcut's sliders come from its own presets (Subtle, Classic,
-- Ornate) and the bubbles' from theirs (subtle, loud), so the three systems agree.
--   MINIMAL   (14.5, idea 187) Calm and less: no header band, no tooltip plate, the bubbles plain and still
--   CALM      fewer ornaments and no decorative motion
--   RICH      as the add-on comes (the defaults)
--   SHOWCASE  every visual extra on
-- The previous values are kept (ns.db.lookBefore) so "Back" puts them back. Going from one preset straight to
-- another keeps the look from before the first, so Back always returns to your own.
ns.LOOK_KEYS = {
    "glassFrost", "themeMotion", "themeDetails", "secondAccent", "headerLift", "themeFonts", "themeNumbers", "modalTint", "tipHeader", "barTextPlates",
    "starcutStrength", "starcutGem", "starcutRim", "starcutCut", "starcutOutline", "starcutMotion", "starcutCalmFights", "starcutIdleFade",
    "starcutGems", "starcutFacetLight", "starcutOrnaments", "starcutGlowAccent", "starcutRaceArt", "starcutBadges",
    "bubbleShapes", "bubbleMotion", "bubbleMood", "bubbleThreads", "bubbleEmoteIcons", "bubbleOwnBar", "bubblePortraits",
}
ns.LOOK_PRESET_ORDER = { "MINIMAL", "CALM", "RICH", "SHOWCASE" }      -- (14.5: Minimal)
local LOOK_OWN = {                                           -- (what is not from Starcut's or the bubbles' presets; RICH is the defaults)
    CALM = { starcut = "SUBTLE", bubbles = "subtle", glassFrost = false, themeMotion = false, themeDetails = false, secondAccent = false,
             themeFonts = false, themeNumbers = false, modalTint = false, barTextPlates = false, starcutOutline = "SINGLE",
             starcutMotion = false, starcutCalmFights = true, starcutIdleFade = true, starcutGems = false, starcutFacetLight = false,
             starcutOrnaments = false, starcutGlowAccent = false, starcutRaceArt = false, starcutBadges = false,
             bubbleShapes = false, bubbleEmoteIcons = false, bubblePortraits = false },
    MINIMAL = { starcut = "SUBTLE", bubbles = "subtle", glassFrost = false, themeMotion = false, themeDetails = false, secondAccent = false,     -- (14.5)
                headerLift = false, themeFonts = false, themeNumbers = false, modalTint = false, tipHeader = false, barTextPlates = false,
                starcutOutline = "SINGLE", starcutMotion = false, starcutCalmFights = true, starcutIdleFade = true, starcutGems = false,
                starcutFacetLight = false, starcutOrnaments = false, starcutGlowAccent = false, starcutRaceArt = false, starcutBadges = false,
                bubbleShapes = false, bubbleMotion = false, bubbleMood = false, bubbleThreads = false, bubbleEmoteIcons = false,
                bubbleOwnBar = false, bubblePortraits = false },
    RICH = { starcut = "NORMAL" },
    SHOWCASE = { starcut = "ORNATE", bubbles = "loud", glassFrost = true, themeMotion = true, themeDetails = true, secondAccent = true, headerLift = true,
                 themeFonts = true, themeNumbers = true, modalTint = true, tipHeader = true, barTextPlates = true, starcutOutline = "DOUBLE",
                 starcutMotion = true, starcutCalmFights = false, starcutIdleFade = false, starcutGems = true, starcutFacetLight = true,
                 starcutOrnaments = true, starcutGlowAccent = true, starcutRaceArt = true, starcutBadges = true,
                 bubbleShapes = true, bubbleEmoteIcons = true, bubblePortraits = true },
}
ns.LOOK_KEYS[#ns.LOOK_KEYS + 1] = "borderShimmer"            -- (15.0, idea 124) the border shimmer: Rich and Showcase on, Calm and Minimal off
LOOK_OWN.CALM.borderShimmer, LOOK_OWN.MINIMAL.borderShimmer, LOOK_OWN.SHOWCASE.borderShimmer = false, false, true
local LOOK_KEY = {}
for _, k in ipairs(ns.LOOK_KEYS) do LOOK_KEY[k] = true end
-- What a look sets a setting to (nil: not one of the look's settings, or no such look).
function ns:LookPresetValue(preset, key)
    local own = LOOK_OWN[preset]
    if not own or not LOOK_KEY[key] then return nil end
    if own[key] ~= nil then return own[key] end
    local sc = ns.STARCUT_PRESETS and ns.STARCUT_PRESETS[own.starcut]
    if sc and sc[key] ~= nil then return sc[key] end
    local bp = own.bubbles and ns.BUBBLE_PRESETS and ns.BUBBLE_PRESETS[own.bubbles]
    if bp and bp[key] ~= nil then return bp[key] end
    return ns.defaults[key]
end
local function LookNow(key)
    local v = ns.db[key]
    if v == nil then v = ns.defaults[key] end
    if type(ns.defaults[key]) == "boolean" then return v and true or false end
    return v
end
-- Which look the settings match now ("CALM", "RICH", "SHOWCASE"), or nil: your own.
function ns:CurrentLookPreset()
    for _, preset in ipairs(ns.LOOK_PRESET_ORDER) do
        local same = true
        for _, key in ipairs(ns.LOOK_KEYS) do
            if LookNow(key) ~= ns:LookPresetValue(preset, key) then same = false; break end
        end
        if same then return preset end
    end
    return nil
end
function ns:LookCanGoBack()
    local b = ns.db and ns.db.lookBefore
    return type(b) == "table" and type(b.values) == "table" and next(b.values) ~= nil or false
end
-- Everything a look touches drawn again; the switches that only change after a reload are noted. `keys`: those changed.
local function LookRedraw(keys)
    if ns.ApplyInstant then pcall(ns.ApplyInstant, ns) end
    if ns.ApplyStarcut then pcall(ns.ApplyStarcut, ns) end
    if ns.ApplyStarcutWindows then pcall(ns.ApplyStarcutWindows, ns) end
    if ns.BubbleWake then pcall(ns.BubbleWake) end
    for _, key in ipairs(keys) do
        if ns.featureLabels[key] and not ns.featureInstant[key] and not key:find("^bubble") then
            if O and O.NeedReload then O.NeedReload("look") end
            break
        end
    end
end
-- Wear a look. Returns how many settings changed, or false for no such look.
function ns:ApplyLookPreset(preset)
    if not LOOK_OWN[preset] then return false end
    local before = ns.db.lookBefore
    if not (ns:LookCanGoBack() and before.applied and ns:CurrentLookPreset() == before.applied) then
        local values = {}
        for _, key in ipairs(ns.LOOK_KEYS) do values[key] = LookNow(key) end
        before = { values = values }
    end
    local changed = {}
    for _, key in ipairs(ns.LOOK_KEYS) do
        local v = ns:LookPresetValue(preset, key)
        if LookNow(key) ~= v then ns.db[key] = v; changed[#changed + 1] = key end
    end
    before.applied = preset
    ns.db.lookBefore = before
    LookRedraw(changed)
    return #changed
end
-- "Back": the look from before the presets, then nothing to go back to.
function ns:LookPresetBack()
    if not ns:LookCanGoBack() then return false end
    local changed = {}
    for key, v in pairs(ns.db.lookBefore.values) do
        if LOOK_KEY[key] and LookNow(key) ~= v then ns.db[key] = v; changed[#changed + 1] = key end
    end
    ns.db.lookBefore = {}
    LookRedraw(changed)
    return true
end

function ns:CountFeatures()
    local on, total = 0, 0
    EachFeature(function(key)
        total = total + 1
        if ns.db[key] then on = on + 1 end
    end)
    return on, total
end

-- Page 1: features -------------------------------------------------------------------------------
-- Switches that are read each time they matter, so a change shows straight away and needs no reload.
local INSTANT = { tipTitle = true, tipRealm = true, tipGuild = true, tipGuildRank = true, tipLevel = true, tipFaction = true, tipPvP = true, tipHealthBar = true, tipTarget = true, tipRole = true, tipFriend = true, tipHealth = true, tipCombatHide = true,
                  madeByTip = true, acceptShared = true, hideRaidManager = true, healthNumbers = true, powerNumbers = true, xpNumbers = true, bagSecMine = true, bagSecUpgrades = true, bagSecSets = true, bagSecBoE = true, bagSecMats = true, bagSecConsumables = true, bagSecRecipes = true,
                  mailButton = true, mailRulesOn = true, mailCloth = true, mailLeather = true, mailOre = true, mailHerbs = true, mailCooking = true, mailElemental = true, mailEnchanting = true, mailGems = true, mailPotions = true,
                  pixelPerfect = true, minimapRound = true, minimapDiamond = true, starcutFramesOnly = true, starcutOrnaments = true, starcutMotion = true, starcutGems = true, starcutFacetLight = true, starcutGemsMore = true, starcutRaceArt = true, starcutBadges = true, starcutThreatRing = true, starcutGlowAccent = true, starcutCalmFights = true, glassFrost = true, themeMotion = true, themeFonts = true, themeNumbers = true, themeQuality = true, nightMode = true, colorblindAccent = true, themeOfWeek = true, barButtonStates = true, barReadyFlash = true, barTextPlates = true, ufForecast = true, starcutAuras = true, frameBadges = true, plateMarks = true, holidayJobs = true, speakAlerts = true, questRewards = true, themeByPlace = true, themeDetails = true, secondAccent = true, headerLift = true, combatLogDungeons = true, bagSetMark = true, auraFilter = true, recentMates = true, groupNotices = true, barHotkeys = true, barMacroNames = true, clock12 = true, clockServer = true, snapPanels = true, bagBoE = true, bagJunkIcon = true, speechNotes = true, starcutControls = true, starcutMinimap = true,
                  tooltipIDs = true, tipHeader = true, tooltipExtras = true, itemCounts = true, repairGuild = true, chatNameSound = true, plateHealth = true,
                  powerText = true, infobarExtras = true, autoSell = true, autoRepair = true,
                  bagBindMarks = true, bagSoulboundMark = true, bagPlacePerChar = true, junkReview = true,     -- (14.5)
                  bagQualityTint = true,     -- (15.0)
                  bagKeyring = true, questCleanAfter = true, mailHistory = true, briefMailExpiry = true,     -- (15.5)
                  tweakCamera = true, tweakErrorVoice = true, tweakBgSound = true, tweakScreenshot = true,
                  tweakAutoLoot = true, tweakLootMouse = true, tweakSelfCast = true, tweakPlateRange = true, tweakPlateStack = true, tweakPlateTarget = true, tweakPlateDim = true, tweakCameraFollow = true, tweakWeather = true, tweakBgFps = true, tweakTutorials = true, tweakProfanity = true, tweakMusic = true, tweakAmbience = true, tweakDeathGrey = true, tweakGlow = true,
                  meterAuto = true, whisperInviteAll = true, minimapPlanner = true, minimapGold = true, chatButtons = true,
                  runSummary15 = true, raidSizeLayouts15 = true,     -- (15.0)
                  plateHealthPlate = true, plateCastImportant = true, groupCDsByTime = true, threatCompact = true, executeClass = true, pullTimerBar = true,     -- (14.5)
                  glassWorldTint = true, headingCaps = true, themeRaidLock = true,     -- (14.0)
                  minimapSky = true, minimapGemsRow = true, trackerZones = true, trackerCompact = true, snapWindows = true, posPerScreen = true,     -- (14.5)
                  starcutContrast = true, captionsMore = true, combatCues = true, readingRuler = true, dyslexiaSpacing = true, questSteps = true, bossNoteSpeak = true,     -- (15.0)
                  guideVoice = true, guideCues = true,     -- (15.5)
                  partyQuestShare = true, lootRulesNote = true, spamSuggest = true, whisperKeep = true, bgPanel = true, pvpNearWarn = true,     -- (15.0)
                  shareRoute = true, followLeaderRoute = true,     -- (15.0)
                  dailyTip = true,     -- (15.0)
                  goldUndercutVisit = true, chatLinkPrice = true,     -- (15.5)
                  runSplits155 = true, entranceCheck155 = true, mobNoteNear155 = true, shareCons155 = true, lockoutGem155 = true,     -- (15.5)
                  partyStepShare = true, lootNoteShare = true, bgScore = true, chatHide = true, guildEventRemind = true }     -- (15.5)
ns.featureInstant = INSTANT
function ns:ApplyInstant()                                   -- redraw whatever those switches show
    for _, fn in ipairs({ "ApplyBarText", "RefreshHealthText", "RefreshInfoBar", "ApplyTweaks", "GuideApplySwitch", "ApplyPlaceTheme", "ApplyPixelScale", "ApplyMinimapShape", "ApplyMinimapSky", "TrackerRefresh", "ApplyMinimapExtras", "RefreshBagWindow", "RefreshXPBar", "ApplyRaidManager", "ApplyChatButtons", "ApplyStarcutScope", "ApplyThemeDetails", "ApplyButtonLook", "RefreshBarExtras", "ApplyStarcutControls", "ApplyStarcutAuras", "ApplyStarcutOrnaments", "ApplyFrameBadges", "ApplyPlateMarks", "ApplyThemeLooks", "ApplyStarcutDiamonds", "ApplyAccentRoles", "ApplyAccessSech15" }) do
        if ns[fn] then pcall(ns[fn], ns) end
    end
end
O.LOCKED_HIDE, O.LOCKED_LABEL, O.NO_PRESET = LOCKED_HIDE, LOCKED_LABEL, NO_PRESET
-- (15.0, group G) the new look switches: shown at once, and never turned on by a feature preset
for _, k in ipairs({ "zoneThemes", "weatherSky", "dayLight", "themeHoverLive", "borderShimmer", "showcaseFrame", "plateThreatClear" }) do
    INSTANT[k], NO_PRESET[k] = true, true
end
-- (15.5, group H) the same for the new look switches
for _, k in ipairs({ "seasonDecor", "starcutSpellsTalents" }) do
    INSTANT[k], NO_PRESET[k] = true, true
end
-- (16.0, batch D) read each time they matter (shown at once), and never turned on by a preset
for _, k in ipairs({ "barIdleFade16", "whisperDetails16", "moveGuides16", "trackerBars16" }) do INSTANT[k] = true end
for _, k in ipairs({ "barCdStyle16", "barIdleFade16", "durabilityLow16", "tipCompact16", "tipStatDiff16", "errorsShort16", "errorsMove16",
                     "moveGuides16", "edgeDock16", "readingRulerGame16", "chatTabCounts16", "whisperDetails16", "trackerBars16" }) do NO_PRESET[k] = true end
do
    local instant = ns.ApplyInstant
    function ns:ApplyInstant() instant(self); if ns.ApplyLooks15 then pcall(ns.ApplyLooks15, ns) end; if ns.ApplyLooks155 then pcall(ns.ApplyLooks155, ns) end end
end
-- (17.0) the remaster's looks: shown at once, never turned on by a feature preset
for _, k in ipairs({ "minimapRing17", "barDivider17", "glassPanels17", "follow17" }) do INSTANT[k], NO_PRESET[k] = true, true end
do
    local instant = ns.ApplyInstant
    function ns:ApplyInstant()
        instant(self)
        if ns.RefreshUnitFrames then pcall(ns.RefreshUnitFrames, ns) end
        if ns.ApplyMinimapRing17 then pcall(ns.ApplyMinimapRing17, ns) end
        if ns.ApplyBarDivider17 then pcall(ns.ApplyBarDivider17, ns) end
        if ns.ApplyGlass17 then pcall(ns.ApplyGlass17, ns) end
        if ns.ApplyFollow17 then pcall(ns.ApplyFollow17, ns) end
    end
end
-- (16.0, batch B) the Signature designs' switches: shown at once, never turned on by a feature preset
for _, k in ipairs({ "sigEverywhere16", "sigMinimap16", "sigDayNight16", "sigHighContrast16", "sigQuiet16", "sigSplash16", "sigLevelUp16",
                     "sigSounds16", "zoneMood16", "themeAccountDefault16" }) do
    INSTANT[k], NO_PRESET[k] = true, true
end
do
    local instant = ns.ApplyInstant
    function ns:ApplyInstant() instant(self); if ns.ApplySignature16 then pcall(ns.ApplySignature16, ns) end end
end
-- (17.0) an extra of the extras folder switched on (the nameplate extras show at once): the folder loads (Folders.lua)
do
    local instant = ns.ApplyInstant
    function ns:ApplyInstant() instant(self); if ns.FolderExtrasCheck then pcall(ns.FolderExtrasCheck) end end
end


-- (16.0, batch C) frames, nameplates and reading a fight (Readable16C.lua, Frames16C.lua, Combat16C.lua)
do
    local function Into(title, rows)
        for _, g in ipairs(groups) do
            if g[1] == title then
                for _, r in ipairs(rows) do table.insert(g[2], r) end
                return true
            end
        end
    end
    Into("Frames, bars and nameplates", {
        { "numberHalo16",   "Numbers over bars: white with an outline" },
        { "totCompact16",   "Target's target as one line" },
        { "auraRole16",     "Buffs and debuffs ordered by my role" },
        { "castSchool16",   "Cast bar: spell school colors" },
        { "rangeFade16",    "Party and raid frames fade out of range" },
        { "raidClassRim16", "Party and raid frames: class color rims" },
        { "plateStack16",   "Nameplate stacking by place" },
    })
    Into("Combat and groups", {
        { "lowHealthEdge16", "Low health edge round the screen" },
        { "combatClean16",   "Clean screen in fights" },
        { "cueLowHealth16",  "Sound cue: low health" },
        { "cueAggro16",      "Sound cue: aggro" },
        { "cueKickReady16",  "Sound cue: my interrupt is ready" },
    })
    DESC.numberHalo16 = "Numbers laid over a bar's fill read on the fill and on the empty part alike: white with a black outline, on the damage and threat meters, nameplate health, unit, party and raid frames, and the breath, swing and other timers."
    DESC.totCompact16 = "The target's target as one short line under the target frame, in place of its small frame: its name in its class color (yours in the warning color) and its health."
    DESC.auraRole16 = "With your role set to healer, the debuffs you can remove come first on the frames, and the raid frames show one of those. With your role set to tank, your defensive buffs come first."
    DESC.castSchool16 = "Your cast bar takes the color of the spell's school: fire orange, frost pale blue, nature green, shadow violet, arcane pink, holy gold. Spells it does not know keep the theme's color."
    DESC.rangeFade16 = "Party and raid frames fade while that player is too far away for your spells. Set how far they fade, and test it, under the switch."
    DESC.raidClassRim16 = "A thin rim in each player's class color round their party and raid frames."
    DESC.plateStack16 = "Nameplates overlap, stack or spread out by where you are: the open world, dungeons, raids and battlegrounds each have their own choice under the switch. Changed only out of a fight; switching it off puts the game's settings back."
    DESC.lowHealthEdge16 = "A thin, steady line round the edge of the screen while your health is under 30%, a little stronger as it falls. It never flashes, and follows the color vision setting."
    DESC.combatClean16 = "In a fight the info bar, quest tracker, XP bar, goals, add-on buttons and other panels you do not need step out of sight, and come back after. Panels you gave a rule in move mode keep it."
    DESC.cueLowHealth16 = "The game's raid warning sound once as your health falls under 35%, and again only after it has been back over half."
    DESC.cueAggro16 = "The game's alarm sound when a monster turns on you in a group (for a tank: when one turns away)."
    DESC.cueKickReady16 = "The game's map ping sound when your interrupt (Pummel, Kick, Counterspell, Earth Shock and the like) is ready again in a fight."
    for _, k in ipairs({ "numberHalo16", "castSchool16", "raidClassRim16", "lowHealthEdge16", "plateStack16", "combatClean16", "cueLowHealth16", "cueAggro16", "cueKickReady16" }) do
        NO_PRESET[k] = true                                   -- (a look or a sound: your own choice, never a preset's)
    end
end

-- (16.0) the switches added to the groups after the labels were first read (the 16.0 batches): their labels too,
-- so each one has its row in the settings and in the search
for _, group in ipairs(groups) do for _, opt in ipairs(group[2]) do if ns.featureLabels[opt[1]] == nil then ns.featureLabels[opt[1]] = opt[2] end end end

-- (17.0 in Fantasy Glass UI: nameplate extras) the four nameplate switches of PlatesPlus.lua, all off as they come
do
    for _, g in ipairs(groups) do
        if g[1] == "Frames, bars and nameplates" then
            for _, r in ipairs({
                { "plateThreat16",     "Nameplate threat by my role" },
                { "plateCastTarget16", "Nameplate casts: who it is aimed at" },
                { "plateImportant16",  "Nameplate casts: glow on casts to interrupt" },
                { "plateInterrupt16",  "Nameplate casts: my interrupt ready" },
            }) do
                table.insert(g[2], r)
                if ns.featureLabels[r[1]] == nil then ns.featureLabels[r[1]] = r[2] end
            end
            break
        end
    end
    DESC.plateThreat16 = "Enemy nameplates take the threat color for the role you play now, read from your spec and group role (else the role you chose): as a tank, the safe color while you hold it, the warning color as it slips or a party member comes close, the danger color once it is lost; as anyone else, the warning color as you start to pull it and the danger color once it is on you. Where the game hides the answer, no color."
    DESC.plateCastTarget16 = "Under an enemy's cast bar on its nameplate, the name of the one the cast is aimed at, in their class color, or You in the warning color when it is you. Needs Nameplate casts & debuffs."
    DESC.plateImportant16 = "A glow in the warning color round an enemy's cast bar when the cast can be interrupted and is worth stopping: a heal, a fear, a polymorph and the like, a spell you watch in the 17.0 build, or any cast of an elite or a boss. Needs Nameplate casts & debuffs."
    DESC.plateInterrupt16 = "Your own interrupt's icon beside an enemy's cast bar when the cast can be interrupted: bright when it is ready, grey while it cools down. On by itself while the 17.0 build's interrupt ready mark is on. Information only: nothing is cast for you. Needs Nameplate casts & debuffs."
    NEEDS.plateThreat16 = "nameplates"
    NEEDS.plateCastTarget16, NEEDS.plateImportant16, NEEDS.plateInterrupt16 = "plateExtras", "plateExtras", "plateExtras"
end
