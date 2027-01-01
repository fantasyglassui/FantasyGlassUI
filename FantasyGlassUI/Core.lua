local ADDON, ns = ...
_G.FantasyGlassUI = ns
ns.version = "16.2.1"
ns.reforgedBuild = "Refinement DEV05"
ns.author = "DustyMouse"

ns.modules = {}
ns.loaded = {}
ns.healthOff = {}      -- [part key] = true: a part the check after a game update turned off for this session (Health.lua)
ns.errors = {}          -- everything that went wrong this session, for /fgui check

-- Report a problem's extra sections, after OTHER ADD-ONS RUNNING, in the order they were added. fn() gives the
-- section's lines (its heading first). A key added again replaces its function and keeps its place.
ns.reportSections = {}
function ns.AddReportSection(key, fn)
    for _, s in ipairs(ns.reportSections) do
        if s.key == key then s.fn = fn; return end
    end
    ns.reportSections[#ns.reportSections + 1] = { key = key, fn = fn }
end

-- The options window, the guided setup and the self-check are about a seventh of the add-on's code,
-- and most sessions never open any of them. They live in a second folder, FantasyGlassUI_Options,
-- which the game loads only on request: the first time one of them is asked for. Until then the
-- functions below stand in for the real ones; each loads that folder and hands the call on.
local OPTIONS = "FantasyGlassUI_Options"
ns.optionsAddon = OPTIONS
function ns:LoadOptions()
    if ns.optionsLoaded then return true end
    local loaded, reason = ns:TryLoadAddon(OPTIONS)
    if loaded and ns.optionsLoaded then return true end
    if reason == 'BUSY' then return false end
    reason = reason or 'INCOMPLETE'
    local now = ns:AddonLoadClock()
    if not ns.optionsWarned or now < ns.optionsWarned or now - ns.optionsWarned >= 10 then
        ns.optionsWarned = now
        ns:PrintRaw("|cffff4444The options could not be opened|r (" .. reason .. "). They are in a second folder, "
            .. OPTIONS .. ", which must sit beside FantasyGlassUI in Interface/AddOns and be enabled. Installing the add-on again puts it back.")
    end
    return false
end
ns.optionsStubs = {}
for _, name in ipairs({ "ToggleConfig", "ShowSetup", "SelfCheck", "CheckNew", "ProblemReport", "DumpTree", "ExportStrings", "ShowWelcome17" }) do
    local stub
    stub = function(self, ...)
        if not ns:LoadOptions() or ns[name] == stub then return nil end
        return ns[name](self, ...)
    end
    ns[name], ns.optionsStubs[name] = stub, stub
end
ns.defaults = {
    actionBars       = true,
    microMenu        = true,
    microMode        = "HIDE",
    minimap          = true,
    questTracker     = true,
    questLog         = true,
    windows          = true,
    tooltip          = true,
    chat             = true,
    chatSkin         = true,
    nameplates       = true,
    quests           = true,
    autoQuest        = false,   -- opt-in
    infobar          = true,
    roleHUD          = true,
    autoSell         = false,       -- (16.2) off for new players: nothing is sold for you unless you choose it
    autoRepair       = false,       -- (16.2) off for new players: nothing is bought for you unless you choose it
    vendorSummary    = true,        -- one line in chat after each vendor visit (11.10)
    loginBriefing    = false,        -- what is waiting, a few seconds after you log in (11.11)
    briefMailExpiry  = false,       -- (15.5) the login briefing names mail about to leave on any character (Belongings155.lua)
    skillUps         = true,        -- "Skill-ups" on the profession window (11.11)
    weeklyRecap      = false,        -- each character's week, noted as you play (11.11)
    lootBossTip      = true,        -- a boss's tooltip lists what it drops for you (11.15)
    lootBook         = true,        -- what bosses drop, noted as you kill them; /fgui drops (11.13)
    lifetimeStats    = false,        -- /fgui stats: totals for this character and all of them (11.16)
    milestones       = false,        -- a short notice when a milestone is reached: 1,000 kills, a first boss (11.17)
    gearCheck        = false,        -- /fgui gear: everyone in your group with their item level (11.16)
    groupLoot        = true,        -- in a group: whose upgrade a boss drop is, among players with the add-on (11.14)
    runLog           = false,        -- dungeon and raid runs: times, kills, wipes, deaths, loot; /fgui runs (11.14)
    runSummary15     = false,        -- (15.0) one line after each run: time, bosses, deaths, gold and loot
    roleWarn15       = true,        -- (15.0) a heads-up when a five-player group has no tank or no healer
    runSplits155     = false,       -- (15.5) after each boss kill, the time into the run against your best run there
    entranceCheck155 = false,       -- (15.5) going into a dungeon or raid: one line when something is short, and wished loot there
    raidSizeLayouts15 = false,      -- (15.0) with a layout per group size: raids of 10, 20 and 40 each keep their own
    farming          = false,        -- farming sessions: /fgui farm, gold and item value an hour (11.13)
    goldLedger       = false,        -- (14.5) where your gold went: a ledger by day and kind; /fgui ledger (EconomyLedger.lua)
    threatMeter      = true,        -- who has how much threat on your target, in a group (11.13)
    accent           = "AZURE",
    theme            = "SMOKE",
    panelAlpha       = 78,          -- glass HUD panel opacity, percent
    windowAlpha      = 95,          -- glass window opacity, percent
    chatBg           = 25,          -- chat background strength, percent
    unitFrames       = true,
    ufParty          = true,
    ufPartyPets      = false,       -- (15.5) a small frame for each party member's pet, beside theirs
    ufBoss           = true,        -- boss frames
    ufArena          = false,       -- arena enemy frames (UnitFrames.lua)
    enemyCDs         = true,        -- enemy trinket, interrupt and dispel cooldowns, in arenas and battlegrounds (Arena.lua)
    upgradeArrows    = true,        -- upgrade arrows on loot rolls, quest rewards and the game's bags (Upgrades.lua)
    upgradePrompt    = true,        -- loot an upgrade: a notice with a button to put it on (11.17)
    loginLine        = true,        -- the "loaded" line in chat at login
    dailyTip         = true,        -- (15.0) one tip a day in chat after the login line, with a link to switch it off (SettingsHelp15.lua)
    bossNotes        = false,        -- a note for each boss, opened on target or pull (Raid.lua)
    mobNoteNear155   = false,       -- (15.5) a monster note is said when its nameplate comes into view inside
    bossGuide        = false,        -- under the note: the boss's abilities from the dungeon journal (11.17)
    deathRecap       = true,        -- what hit you before you died (Raid.lua)
    homeKey          = true,        -- one key for the best way home (QuickKeys.lua)
    auctionHelper    = false,        -- auction house: lowest -1c and worth selling (Auction.lua)
    launcher         = true,        -- a minimap button that opens the options
    minimapPlanner   = false,        -- a minimap button that opens the route planner (13.0, MinimapExtras.lua)
    minimapGold      = false,        -- a minimap button that opens ways to make gold (13.0)
    versionNotice    = true,        -- say once when someone in your guild or group has a newer version
    autoInvite       = false,       -- accept group invitations from friends and guildmates
    autoStand        = false,       -- stand up when an action fails because you are sitting
    autoDismount     = false,       -- get off your mount when an action fails because you are mounted (never in the air)
    autoRes          = false,       -- accept a resurrection, unless whoever cast it is in a fight
    autoSummon       = false,       -- accept a summon after a few seconds
    equipSets        = true,        -- a button for each saved gear set, under the character window
    setOnFrame       = true,        -- the gear set you are wearing, named over your player frame (11.13)
    autoGreed        = false,       -- roll Greed on green items (not on bind-on-pickup ones or upgrades)
    chatButtons      = false,       -- (13.5.1) the game's chat buttons beside the chat box (chat menu, channels): off, as before
    chatEditTop      = false,       -- the typing bar above the chat box (it covers the chat tabs there) rather than under it
    chatStampsOffered = false,      -- chat timestamps were switched on once (a later "None" in the game's settings is kept)
    chatHistory      = true,        -- the last lines of each chat tab come back after a reload
    tweakCamera      = false,       -- game settings as switches: zoom the camera out further,
    tweakErrorVoice  = false,       --   mute the "Not enough mana" voice,
    tweakBgSound     = false,       --   keep sound on while the game is in the background,
    tweakScreenshot  = false,       --   best-quality screenshots
    tweakAutoLoot    = false,
    tweakLootMouse   = false,
    tweakSelfCast    = false,
    tweakPlateRange  = false,
    tweakPlateStack  = false,
    tweakCameraFollow = false,
    tweakWeather     = false,
    tweakBgFps       = false,
    tweakTutorials   = false,
    tweakProfanity   = false,
    tweakMusic       = false,
    tweakAmbience    = false,
    tweakDeathGrey   = false,
    tweakGlow        = false,
    fastLoot         = false,       -- with auto-loot on, take everything at once
    deleteFill       = false,       -- type DELETE for you when destroying a good item
    skipCinematics   = false,       -- skip cutscenes already seen once
    mapCoords        = true,        -- your and the cursor's coordinates on the world map
    bagBoE           = true,        -- a "BoE" tag on gear in the bags that is not yet bound to you
    plateW           = 100,         -- nameplate width and height, percent of the game's own
    plateH           = 100,
    bagCombatUse     = false,       -- every bag slot carries its own secure button, so items can be used in combat (new; off until tried)
    mirrorBars       = true,        -- our breath / fatigue bar in place of the game's
    ufPortrait       = "3D",
    ufStyle          = "STARCUT",     -- unit frame style: "STARCUT" (cut bars, a diamond portrait) or "CLASSIC" (the box)
    raidFrames       = true,
    playerCast       = true,
    swingTimer       = true,
    bagWindow        = true,
    auraBars         = true,
    xpBar            = true,
    plateExtras      = true,
    chatExtras       = true,
    raidTools        = false,
    cooldownText     = true,
    fontStyle        = "GLASS",
    infobarBg        = 0,           -- info bar background strength, percent (0 = text only)
    barTexture       = true,
    bankWindow       = true,
    bagSlotsShown    = true,        -- the bag window's row of equipped bags (its Slots button hides it; 13.0.1)
    bankSlotsShown   = true,        -- the bank window's row of tabs (its Tabs button hides it; 13.0.1)
    storage          = true,
    itemCounts       = true,
    craftBar         = true,        -- the crafting bar in our style, with the profession's icon
    damageMeter      = true,
    meterDock        = true,        -- the damage meter is a drawer on the side of the chat box (off: a window of its own)
    meterOpen        = true,        -- that drawer is out (remembered as you click its tab)
    meterAuto        = false,       -- the drawer comes out for a fight and tucks itself away after
    meterView        = "dps",       -- what the meter shows (remembered as you step through its views)
    setsFollowSpec   = false,       -- each talent set puts on the gear set last worn in it
    whisperInvite    = false,       -- invite friends and guildmates who whisper the invite word
    whisperInviteAll = false,       --   ...or anyone who does
    whisperInviteWord = "inv",      --   the word (/fgui invword)
    declineDuels     = false,       -- turn down duel requests
    vendorKnown      = true,        -- at a vendor, mark what you have already learned
    lootBindSolo     = false,       -- answer "this will bind to you" yourself when looting alone
    autoRoleCheck    = false,       -- confirm your role when the group finder asks
    combatAlert      = false,       -- a word on screen as a fight starts and ends
    plateQuest       = true,        -- a ! beside the nameplate of anything you need for a quest
    cooldownPulse    = true,        -- a tracked ability's icon flashes mid-screen as it comes off cooldown
    readyAlert       = true,        -- a ready check is hard to miss, even from another window
    consumeBar       = false,       -- a bar that fills itself with the consumables in your bags
    -- 10.0.0: what only adds information is on; what puts something new on screen, makes a sound or acts for you is off
    buffMissing      = true,        -- an icon while a buff you chose is missing (nothing until you choose one)
    focusCastAlert   = false,       -- a sound and a line when your focus starts a cast
    castWatch        = false,       -- (15.5) a warning when an enemy begins a spell on your own list (/fgui castwatch)
    executeLine      = false,       -- a tick on the target's health bar
    executePct       = 20,
    executeClass     = true,        -- (14.5) the execute line at your class's own share, read from its execute ability
    rotationHelper   = false,       -- (15.0) a small strip showing the next ability by your class's priority list (it never presses anything)
    raidHealerMode   = false,       -- (14.5) while you heal: bigger raid cells, and mana bars on the healers only
    threatCompact    = false,       -- (14.5) while you tank: the threat meter is three slim rows of who comes next
    groupCDsByTime   = false,       -- (14.5) group cooldowns in one list by time left, whatever the kind
    readySummary     = true,        -- (14.5) one chat line (yours only) after a ready check: who was ready, who not
    pullCheck        = true,        -- (14.5) at a pull countdown, a line if your food, flask or weapon oil is missing
    pullTimerBar     = true,        -- (14.5) a pull countdown also as a bar among the timers, in the theme
    plateHealthPlate = true,        -- (14.5) Starcut: the dark plate behind a nameplate's health text (its own switch)
    plateCastImportant = false,     -- (14.5) nameplate casts: only the spells the game counts as important
    wipeReview       = false,        -- (14.5) a line after a wipe; /fgui wipe shows what went wrong
    procAlerts       = false,       -- (15.0) a proc the game lights also flashes its icon mid-screen
    procAlertSound   = true,        -- (15.0)   ...with a short sound
    powerTicks       = false,       -- (15.0) a spark to the next energy or mana tick, and the five-second rule
    comboPlanner     = false,       -- (15.0) rogues and druids: the combo bar lights when the finisher is worth it
    rangeDot         = false,       -- (15.0) green, yellow or red by your target for your main spell's range
    healAssign       = false,       -- (15.0) the tanks you heal marked on the raid frames (/fgui assign)
    ufBossCompact    = false,       -- (15.0) slim boss frames, closer together, for fights with several bosses
    castLatency      = true,        -- (15.0) the end of your cast shaded by your latency: start the next one there
    fightLog         = false,        -- (15.0) your damage, healing and interrupts in each of your last ten fights (/fgui fights)
    interruptLine    = false,       -- (15.0)   ...and one line after a fight: interrupts landed and missed
    fightDetails     = false,       -- (15.5)   ...and what you pressed and forgot, power at full, cooldowns and healing received
    aggroByRole      = true,        -- (15.0) the aggro warning by role: healers and damage before a pull, tanks when one is lost
    myAggroRim       = false,       -- (15.5) in a group, your own frame's rim lights while monsters attack you
    locAlert         = false,       -- a large icon while you are stunned, silenced, feared
    quickKeys        = true,        -- key bindings for your best healing potion and your best food and drink
    openAll          = false,       -- a button that opens the lockboxes and clams in your bags
    travelBar        = false,       -- hearthstone, teleports and portals on one bar
    bossTimer        = false,       -- time per boss and for the run, with your best
    queueAlert       = true,        -- a dungeon finder or battleground invitation is hard to miss
    autoCombatLog    = false,       -- the combat log file is started in raids
    combatLogDungeons = false,      --   and in dungeons too
    bossShot         = false,       -- a screenshot on boss kills and achievements
    auraFilter       = true,        -- buffs you chose are left out of your buff row; your own debuffs are rimmed
    questGuide       = false,        -- step-by-step quest guides (nothing shows until you follow one)
    guideSound       = true,
    guideCompactCombat = true,      -- (14.5) in a fight the guide panel is one line, its step
    shareRoute       = false,       -- (15.0) as party leader, tell the party which guide step you are on (the owner's choice: off)
    followLeaderRoute = false,       -- (15.0) show the party leader's shared step on the guide panel
    plannerGroup     = "solo",      -- which quests the route planner may pick: solo, grouped or all
    plannerGroupSize = 0,           -- (15.5) plan for a group of 2 to 5 players (0: as you are)
    plannerLearnFlights = true,
    plannerRested    = true,        -- kills count double while you are rested
    plannerRewards   = true,        -- a better item among a quest's rewards adds to its worth
    plannerDeaths    = true,        -- a hub where you died twice is left alone for two levels
    plannerSoloElites = true,       -- elites your class has soloed count as Solo quests
    plannerClassQuests = true,      -- class quests are planned at the right time (and mentioned when they are ready)
    plannerDungeons  = true,        -- a dungeon run goes in the route when it gives more experience than the quests near you
    plannerAvoidPvP  = true,        -- (14.5) quests that flag you for PvP are left out of the route, unless you are flagged already
    plannerFromLog   = false,       -- (15.0) Start from: My quest log first (the quests already in your log come first in the route)
    plannerLearnTimes = false,      -- (13.5) Help improve time estimates: keep level, quest and flight times, class only, for Share my times
    plannerPickReward = true,       -- the best reward is picked for you at a hand-in (never handed in)
    plannerLogAdvice = true,        -- the panel says which quests are worth abandoning when the log is nearly full
    plannerInn       = true,        -- an inn is suggested after a long stretch of play
    plannerDry       = true,        -- when no quest is worth the trip, a dungeon or a place to grind is suggested
    plannerWhy       = true,
    plannerTrainer   = true,        -- a stop at your class trainer every 2 levels
    plannerHold      = true,        -- a hand-in that would level you waits for the trainer's town
    plannerVendor    = true,        -- a stop to sell and repair when bags are nearly full or gear is worn
    plannerSupplies  = true,        -- ... and to buy ammunition, drink and food there
    plannerProfession = true,       -- a stop at the trainer of a profession that has reached its cap
    plannerCraft     = true,        -- (14.5) a step in town to craft a recipe that still gives skill, when you carry what it takes
    plannerDanger    = true,        -- (14.5) elites, strong monsters, deaths and contested zones on the route are marked on the panel
    plannerMinXP     = 0,           -- (15.0) side quests under this share of a level (percent) are left out of the route; 0 is off
    plannerChallenge = 0,           -- (15.5) quest levels: -2 and -1 plan lower (safer), 1 and 2 higher (faster); 0 is as before
    plannerCareful   = false,       -- (15.5) careful mode: a warning when you target an elite, a much stronger monster, or with low health
    plannerMail      = true,        -- a stop at a mailbox when mail is waiting and it is close
    plannerExplore   = true,        -- unexplored spots close to the route
    plannerGather    = true,        -- herbs and ore you have gathered before, close to the route (and a note to skin kills)
    plannerMount     = true,        -- riding at level 40: the riding trainer, your mount, and what is still to find
    plannerTomTom    = true,        -- the guide's waypoint goes to TomTom's arrow when TomTom is loaded
    guideMobArrow    = true,        -- (13.5.1) on a kill or collect step, the arrow points to the nearest quest mob (with Questie)
    plannerKeepRoute = false,       -- keep the route you planned: only Plan my route and Plan again make a new one
    plannerPlanAhead = "near",      -- (13.5.1) how far a plan reaches: near (2 hubs), far (5) or veryfar (10); planned again as you play
    -- batch 4 A (map): begin
    plannerMapLine   = true,        -- the route's dots and line on the world map
    plannerMapHubs   = true,        -- a mark on each hub the planner worked out, brighter for a better rate
    -- batch 4 A (map): end
    -- batch 4 B (panel): begin
    -- batch 4 B (panel): end
    -- batch 4 C (pace): begin
    plannerBreaks       = false,    -- a line when you reach a stopping place after a long stretch of play
    plannerBreakMinutes = 120,      -- ... and how long a stretch that is, in minutes
    -- batch 4 C (pace): end
    -- batch 4 D (records): begin
    plannerRace      = false,       -- race your best: ahead or behind your fastest character's time at this level
    plannerLeftOff   = true,        -- where you left off, at login
    plannerSpeak     = true,        -- read the route aloud (only while reading aloud is on in Accessibility)
    -- batch 4 D (records): end
    -- batch 5 A (group): begin
    plannerFindGroup = true,        -- the "Find a group" button on a group quest (it only fills your chat box)
    plannerLFGChannel = "",         -- the channel it uses: "" is your chat box's current one, else a channel you have joined
    -- batch 5 A (group): end
    -- batch 5 B (duo): begin
    plannerDuoAsk    = true,        -- let friends ask to plan your route together (the duo)
    -- batch 5 B (duo): end
    -- batch 5 C (code): begin
    -- batch 5 C (code): end
    -- (16.0) batch E (planner): begin
    plannerGroupCode = false,       -- friends' group route codes shape the route (on with /fgui guide groupcode add, off with clear)
    plannerReplayPlan = false,      -- keep each plan you follow, for Planned against played (/fgui guide planvs)
    plannerNextTrain = false,       -- level-up preview: keep the class trainer's list; a line at level up (Packs16E.lua)
    plannerTurninBatch = false,     -- a later hand-in at the same quest giver, already done, moves up beside the first
    plannerAltLight  = false,       -- a lighter route for alts: quests in zones your other characters played count for less
    -- (16.0) batch E (planner): end
    groupWatch       = true,        -- (internal: watches who is in your group for the three below)
    playerNotes      = true,        -- your own note on a player, in their tooltip
    recentMates      = true,        -- the people you grouped with lately
    groupNotices     = false,       -- a line and a sound when someone joins or leaves
    rollTracker      = true,        -- /fgui rolls
    partyQuestShare  = false,       -- (15.0) tell your party (those with the add-on) how far you are with each quest
    partyStepShare   = false,       -- (15.5) at a ready check, ask the party and answer: who has the add-on, who is on your guide step
    lootNoteShare    = false,       -- (15.5) share your wishlist with your group and see theirs (group loot notes)
    lootRulesNote    = true,        -- (15.0) one line with the loot method and threshold when you join a group
    spamSuggest      = false,       -- (15.0) spot spam in chat and list who to ignore (you confirm each)
    whisperKeep      = false,       -- (15.0) keep the whisper window's conversations between sessions (/fgui whispers clear)
    bgPanel          = false,       -- (15.0) a battleground panel: each base or flag, what it is doing, and its timer
    bgScore          = false,       -- (15.5) the battleground's score on the battleground panel, in the Starcut look
    pvpNearWarn      = false,       -- (15.0) a heads-up when an enemy player flagged for PvP comes near in the open world
    raidSort         = "group",     -- raid frames by group, role or name
    flightTimer      = true,        -- a bar for the time left on a flight path
    fishingMode      = false,       -- louder splash, auto-loot, while a fishing pole is equipped
    smallMap         = false,       -- a smaller world map that fades while you move
    mapSize          = 75,
    mapWindowed      = false,       -- (13.5.1) the world map always opens as a window (the game's miniWorldMap, set back on close)
    mapGroup         = true,        -- your group as class-colored dots on the world map
    mapTracking      = true,        -- right-click the minimap for the tracking menu
    mapPing          = true,        -- who pinged the minimap
    minimapZoneLevels = true,       -- (14.5) a zone's level range under the minimap's zone name as you cross into it
    restockOn        = true,        -- buy what is on the restock list (nothing until you add to it)
    bagSetMark       = true,        -- gear set items say "Set" in the bags and are never sold
    tradeLog         = false,        -- what changed hands, with whom
    auctionMemory    = false,        -- the last auction price you saw, in tooltips
    auctionScan      = false,        -- a Scan prices button on the auction house
    sellHints        = false,        -- Sell now / Hold / Vendor it in tooltips and on the bag window
    otherAddonPrices = false,        -- Auctionator's or TSM's price where we have none (shown, never kept)
    goldPriceChart   = false,        -- (14.5) Shift on an item: its price day by day, with patches and holidays
    goldScanRemind   = false,        -- (14.5) one line at the auction house when its prices are more than a day old
    goldUndercutVisit = false,      -- (15.5) at the auction house (and after a scan): which of your auctions were undercut since your last visit
    chatLinkPrice    = false,       -- (15.5) your auction price after each item linked in trade chat, on your screen only (GoldRecorders.lua)
    goldBuybackWarn  = false,        -- (15.0) a line when something worth more than a vendor paid goes to the buyback (ProfTrade15.lua)
    goldLogoutLine   = false,        -- (15.0) one line as you log out: today's gold earned and spent, from the ledger
    goldStaleHide    = false,       -- (16.0) the gold window leaves out ideas priced from auction prices older than goldStaleDays
    goldStaleDays    = 7,           -- (16.0) ... how many days old that is
    goldReagentCheck = false,       -- (16.0) a line as a profession window opens when recipes cost more in materials than they sell for
    sellProtect      = true,        -- (14.5) selling junk keeps greys a quest asks for or that are worth keeping
    sellPlan         = true,        -- (14.5) a Sell plan button beside the vendor: what could go, looked over first
    bagSortBy        = "quality",   -- (14.5) the order inside each bag section: quality, worth (auction or vendor) or vendor (EconomyMarket.lua)
    goldActivity     = false,        -- (14.5) gold an hour by activity: questing, farming, gathering, crafting, dungeons (EconomyActivity.lua)
    repairForecast   = true,        -- (14.5) before a dungeon, what repairs will cost if a run would leave your gear low (EconomyActivity.lua)
    lootLog          = true,        -- /fgui loot
    chatKeywords     = true,        -- words you chose are picked out (nothing until you choose one)
    chatSpam         = false,       -- the same line repeated within seconds is hidden
    chatHide         = false,       -- (15.5) chat filters you write: hide lines with your words or channels (/fgui chathide)
    chatNames        = true,        -- Alt-click a name to invite; more in the right-click menu
    whisperWindow    = false,       -- whisper conversations in a window of their own
    shortCommands    = true,        -- /rl, /rc, /tt
    guildNotices     = false,       -- the guild message of the day and who came online, as notices
    guildEventRemind = false,       -- (15.5) the guild's events today and tomorrow, one line each at login
    friendColors     = true,        -- friends list names in class colors
    specButtons      = true,        -- talent set buttons on the character window
    enchantCheck     = false,       -- a mark on gear with no enchant or an empty socket
    raidGraphics     = false,       -- lower graphics settings while in a raid
    talkingHeadHide  = false,
    talkingHeadMove  = false,
    chatBubbles      = true,
    bubbleNames      = true,        -- speaker's name above each chat bubble
    bubbleFont       = 13,
    bubbleMotion     = true,        -- (13.5.23) a new chat bubble pops in, and a yell gives a small shake
    bubbleNameGlow   = true,        -- (14.0) your name said nearby: lit in your accent, and the bubble glows
    bubbleShapes     = true,        -- (14.0) a bubble shape for each theme family (scroll, starry, frosted), a shadow in the theme's color, a holiday mark
    bubbleEmoteIcons = true,        -- (14.0) an emote's bubble: three dots for a tail and a small picture (wave, laugh, cheer...)
    bubbleTarget     = true,        -- (14.0) a glint on the bubble of the one you have targeted
    bubbleSound      = true,        -- (14.0) with the sound pack on: a soft sound on a yell or a boss's line in a bubble
    bubbleQuietRepeats = true,      -- (14.0) a line said again soon shows as its first words and "...", quieter
    bubbleBossBig    = true,        -- (14.0) a boss's yell in a bigger bubble, in the heading face
    bubbleCombatQuiet = true,       -- (14.0) in a fight, bubbles other than boss yells and your group's step back
    bubbleKeywords   = true,        -- (14.0) your chat keyword alerts light the words and glow in a bubble
    bubbleCalls      = true,        -- (14.0) in a battleground, a call for help ("inc", "flag", "efc") glows and shakes
    bubbleLetters    = true,        -- (14.0) a line in Korean, Chinese or Russian uses the game's font when ours lacks the letters
    speechNotes      = false,       -- (14.0) speech notes: rolls, loot wins, achievements, levels, mail and the guide's lines as small bubbles (SpeechNotes.lua)
    bubbleMarkers    = true,        -- (14.0) raid markers written as {skull} or {rt1} drawn as their icons
    bubbleFriends    = true,        -- (14.0) a small heart before a friend's name on its bubble, a crest before a guildmate's
    signatureArtMode = "BALANCED", -- Applies only to Signature themes; manual Starcut settings remain intact.
    starcutDesign = "LEGACY",
    starcutDesignSlots = {},
    starcutComponentDesigns = {}, -- Profile-local decorative overrides; absent entries follow the base design.
    starcutDesignMotion = {}, -- Renaissance: additional per-design animation limits; global accessibility remains authoritative.
    starcutQuality   = "HIGH",      -- (14.0) Starcut's detail: "HIGH" (all of it), "MEDIUM" (no highlights in the diamonds, no Starcut animation) or "LOW" (lite: no glows or stars either)
    starcutWhen      = "ALWAYS",    -- (14.0) Starcut worn "ALWAYS", only in a fight ("COMBAT") or only out of one ("NOCOMBAT")
    starcutIdleFade  = false,       -- (14.0) Starcut's glows dim out of a fight
    starcutStrength  = 100,         -- (14.0) how strong Starcut's rims and glows are, % (40 to 150)
    starcutGem       = 100,         -- (14.0) the size of Starcut's stars, % (60 to 160)
    starcutRim       = 1,           -- (14.0) the width of the line round a cut bar, pixels (1 to 3)
    starcutCut       = 12,          -- (14.0) how much is cut off a window's corners, pixels (6 to 18)
    starcutBars      = true,        -- (14.0) Starcut on the other bars (cast bar, timers, experience)
    starcutButtons   = true,        -- (14.0) Starcut on action buttons and bag slots
    starcutWindows   = true,        -- (14.0) Starcut on windows
    starcutTips      = true,        -- (14.0) Starcut on tooltips
    starcutPlayer    = true,        -- (14.0) Starcut on your own frame and your pet's
    starcutTarget    = true,        -- (14.0) Starcut on the target, focus and their targets' frames
    starcutParty     = true,        -- (14.0) Starcut on the party, boss and arena frames
    starcutRaid      = true,        -- (14.0) Starcut on the raid frames
    starcutPlates    = true,        -- (14.0) Starcut on the nameplates
    starcutWindowsOff = {},         -- (14.0) windows that keep square corners: [window name] = true (/fgui starcut window)
    starcutLoginTip  = false,       -- (14.0) a Starcut tip in chat after the login line, once a day
    bubbleLanguage   = true,        -- (14.0) a line in a language you don't speak says which ("speaks Orcish")
    bubbleOwnBar     = true,        -- (14.0) your own bubbles carry an accent bar on the right
    bubbleHideCombat = false,       -- (14.0) no chat bubbles at all while you are in a fight
    bubbleHideRaid   = false,       -- (14.0) no chat bubbles while you are in a raid group
    bubbleHideCity   = false,       -- (14.0) no chat bubbles in cities and inns (where you rest)
    bubbleIgnored    = true,        -- (14.0) bubbles of players on your ignore list are hidden
    bubbleRepeatCount = true,       -- (14.0) a line said again within a minute carries "x2", "x3"
    bubbleClassName  = false,       -- (14.0) the speaker's class in words after their name ("Mage")
    bubbleEmoteSoft  = true,        -- (14.0) an emote's bubble is a little see-through, its words in a softer color
    bubbleAlpha      = 100,         -- (14.0) how solid the pane behind a bubble's words is, percent
    bubbleStyle      = "theme",     -- (14.0) the bubbles' own family (GLASS, FANTASY, CELESTIAL) or the theme's
    bubbleMax        = 0,           -- (14.0) at most this many bubbles at once, the newest kept (0: no limit)
    bubbleMood       = true,        -- (14.0) "!" a bolder rim, "?" a glint, a laugh a small bounce, an epic item a sparkle
    bubbleFold       = true,        -- (14.0) web addresses as "[link]", a wall of text ends "... (more in chat)"
    bubbleQuest      = true,        -- (14.0) an NPC named in one of your quests: the bubble in the quest tracker's color
    bubbleThreads    = false,       -- (14.0) a faint thread from a line to the bubble of the one it names (off at first: busy in a crowd)
    bubblePortraits  = false,       -- (14.0) the speaker's small portrait on the tab, when they are in view
    bubbleShorthand  = false,       -- (14.0) shorthand explained after the line ("WTS: want to sell")
    bubbleParty      = false,       -- (14.0) a party member's line beside their party frame for a moment
    bubbleClicks     = false,       -- (14.0) hold Alt over a bubble: click to whisper, Shift-click to copy, links work
    bubbleGroupNotes = false,       -- (14.0) your group's /e emotes, far party lines and nearby guildmates' lines as speech notes
    bubbleWhisperPeek = false,      -- (14.0) a whisper as a short, dimmed note over the sender (never in Streamer mode)
    bubbleMyEmotes   = false,       -- (14.0) your own emotes as a small note over your character
    bubbleChimes     = false,       -- (14.0) with the sound pack on: a chime for a party line, a raid warning and your name
    bubbleRoleplay   = false,       -- (14.0) roleplay mode: emotes as narration, OOC (( )) dimmed, no realm, class or guild after names
    bubbleVendorQuiet = true,       -- (14.0) merchants you have opened: their lines in a muted bubble
    bubbleOutline    = false,       -- (14.0) an outline round the letters in chat bubbles
    bubbleSpeak      = false,       -- (14.0) with spoken alerts or reading aloud on, bubbles' lines are read aloud
    soundPack        = false,       -- (14.0) clicks and windows opening and closing in the theme family's own sounds
    barButtonStates  = true,        -- (14.0) action buttons in the theme: cooldown shade, out of range and out of mana, hover and pressed rims, a lit ability
    barReadyFlash    = false,       -- (14.0) a flash in your accent when an ability's cooldown ends
    barTextPlates    = false,       -- (14.0) a small plate behind key text and macro names, the count in a diamond
    ufForecast       = true,        -- (14.0) incoming heals and shields drawn on the health bars of your frames
    speakDirections  = false,       -- (14.0) the guide's and the waypoint's directions said aloud ("Turn left, 120 yards")
    starcutControls  = true,        -- (14.0) Starcut on the add-on's own controls: gems on buttons, switches, sliders, scroll bars and close buttons
    starcutMinimap   = true,        -- (14.0) Starcut on the minimap: cut corners, plates under the zone and clock, diamonds behind its icons, three status gems
    contrastArrow    = false,       -- (14.0) a bright yellow, black-edged arrow and a thick yellow route line on the map
    starcutAuras     = true,        -- (14.0) Starcut on buffs and debuffs: cut corners, the time on a plate, the count in a diamond, a boss's debuff crowned
    frameBadges      = true,        -- (14.0) role, assistant, ready check, summon, resurrection, phase, dead and offline as diamonds on party frames and raid cells
    plateMarks       = true,        -- (14.0) diamonds on your target's and focus's nameplate, elite and rare gems, the raid marker in a diamond
    tweakPlateTarget = false,       -- (14.0) the game's own setting: your target's nameplate larger
    tweakPlateDim    = false,       -- (14.0) the game's own setting: nameplates that are not your target fainter
    toolWindowsTheme = false,       -- (14.0) the planner and gold windows wear the theme, not the settings window's calm look
    seasonalThemes   = false,       -- (14.0) during a holiday, its theme; afterwards yours again (themeBeforeSeason)
    seasonDecor      = false,       -- (15.5) on a holiday's days, its charm on your frame, your target's and the minimap
    yearSeasonThemes = false,       -- (15.0, idea 120) between holidays, the theme of the season of the year (ns.YEAR_SEASONS)
    themeRaidLock    = false,       -- (14.0) in a raid, nothing changes the theme by itself (ThemeReason.lua, the "lock" source)
    glassFrost       = true,        -- (14.0) a frost along a glass pane's sides, lit at the top and fading down (ThemeLooks.lua)
    glassFrosting    = 0,           -- (15.5) a milky veil across glass panes, 0 to 100 (frosted glass; the game cannot blur)
    themeMotion      = true,        -- (14.0) a glint along glass windows now and then, a candle flicker in Fantasy corners
    themeFonts       = false,       -- (14.0) the lettering follows the theme (never over Readable or Dyslexia-friendly)
    themeQuality     = true,        -- (14.0) item quality colors lean a little toward the theme, their meaning kept
    nightMode        = false,       -- (14.0) the brightest parts dimmed: words, the panes' light, rims and the accent
    colorblindAccent = true,        -- (14.0) with the color-blind switch on, an accent that color vision mixes up is moved
    themeOfWeek      = false,       -- (14.0) once a week at login, a line naming the theme of the week (/fgui theme week)
    themeBright      = {},          -- (14.0) a brightness per theme for its panels: { [theme] = percent, 70 to 130 }
    themeRules       = false,       -- (14.0) theme rules: "when <this> wear <that theme>", first match wins (ThemeRules.lua; the list is themeRuleList)
    themeNightFrom   = 20,          -- (14.0) the rules' night, by the game's clock: from this hour...
    themeNightTo     = 6,           -- (14.0) ...to this one
    themeDayMood     = "any",       -- (14.0) the theme of the day's mood: any, calm, cosy or bold
    streamerMode     = false,       -- (14.0) hide your name, gold, whispers and trade chat for streaming (/fgui streamer)
    tipHeader        = true,        -- (14.0) a plate in the accent behind a tooltip's first line
    largerText       = false,       -- (14.0) one switch: all the add-on's lettering at 125% (fontScaleBefore keeps your own size)
    largerTextSize   = 125,         -- (14.5) ...or at 150% or 175%
    -- accessibility (15.0, ideas 142-155: AccessSech15.lua)
    combatCues       = false,       -- (15.0) a sound of its own for low health, aggro and a cast to interrupt
    groupLowSound    = false,       -- (15.5) a sound when a party or raid member runs low in a fight
    groupLowSoundPick = "cue",      -- (15.5)   ...which: cue, warning, bell or theme
    bossNoteSpeak    = false,       -- (15.0) your boss note read aloud on the pull
    starcutContrast  = false,       -- (15.0) high-contrast Starcut: the thickest rims at full strength, a firmer dark edge
    starcutSpellsTalents = false,   -- (15.5) Starcut on the spellbook's spells and the talent tree's talents
    tooltipLinger    = 0,           -- (15.0) milliseconds a tooltip's words stay after it goes (0: none)
    readingRuler     = false,       -- (15.0) a ruler under the line you are reading in the add-on's list windows
    dyslexiaSpacing  = false,       -- (15.0) more space between the lines of the add-on's lettering
    captionsMore     = true,        -- (15.0) captions also for stealth, a boss's casts and quest events (with captions on)
    motionPreset     = "FULL",      -- (15.0) every animation: FULL, GENTLE or NONE
    questSteps       = false,       -- (15.0) a quest's text in short steps with its key words picked out
    fontScale        = 100,         -- all lettering, percent
    uiScale          = 100,         -- the whole interface, percent of the game's (or pixel-perfect) scale
    smoothBars       = true,
    fades            = true,
    idleFade         = false,       -- dim the player frame when nothing is happening
    hitFlash         = true,
    myDebuffsOnly    = false,       -- target frame: only the debuffs you applied
    colorblind       = false,       -- color-blind safe signal colors, plus letters and marks where we can
    reduceMotion     = false,       -- no fades, pulses, gliding bars or camera drift
    -- accessibility (12.1)
    colorVision      = "redgreen",  -- with colorblind on: redgreen, blueyellow or none (no color at all: shapes and brightness)
    safeFlash        = false,       -- nothing flashes more than three times a second; flashes become gentle
    calmMode         = false,       -- one notification at a time, shown until clicked; longer messages
    textOutline      = "normal",    -- normal (the lettering's own), thin or thick: an outline round every letter
    textBands        = false,       -- a dark band behind messages in the middle of the screen
    targetOutline    = 0,           -- a thick outline round your target's nameplate, in pixels (0: off)
    bigControls      = false,       -- larger switches in the settings, and "click twice" waits longer
    captions         = false,       -- a caption on screen for things that make a sound
    readDialog       = false,       -- (12.2) read NPC talk, quests and books aloud as they open
    readHover        = false,       -- (12.2) read a tooltip aloud when the mouse rests on something
    windowKeys       = false,       -- (12.2) move through the game's windows with the keyboard
    windowKeysSay    = true,        -- (12.2) ...and hear each choice said as you reach it
    stillSky         = false,       -- (12.2) the Celestial sky holds still: no twinkling, no shooting stars
    tooltipDelay     = 0,           -- (12.2) milliseconds the mouse rests before a tooltip shows
    keyNavSay        = false,       -- (14.5) say each setting the keyboard reaches in the settings
    screenReader     = false,       -- (15.0) screen reader mode: every add-on window read aloud as the keys move through it
    coach            = false,       -- (15.0) first-week tips (switched on for a new install only: FirstWeekCoach15.lua)
    bigHitAreas      = false,       -- (14.5) the add-on's small buttons take a click from a little way round them
    holdConfirm      = false,       -- (14.5) hold a "click to confirm" button down a second instead of clicking twice
    speakVoice       = "",          -- (14.5) the name of the game's reading voice to use ("": its first)
    speakRate        = 0,           -- (15.5) how fast the reading voice speaks, -10 to 10 (0: as the game has it)
    speakVolume      = 100,         -- (15.5) how loud the reading voice is, 0 to 100
    guideVoice       = false,       -- (15.5) each new guide step said aloud, for any guide
    guideCues        = false,       -- (15.5) sounds for the guide: a step done, the step changed, the wrong way
    autoCompact      = true,        -- (14.5) a full character history has its oldest week summarized by week, not dropped
    startupBudget    = 0,           -- (15.0) ms: a feature that took longer to start waits until after the loading screen (0, as it comes: none wait; the owner turns it on after a live check)
    combatFocus      = false,       -- dim the quest tracker and info bar during a fight
    tooltipCursor    = false,       -- tooltips follow the mouse instead of sitting in the corner
    xpNumbers        = false,       -- the XP and reputation bars' text as amounts ("4,520 / 10,000") instead of a percentage
    powerNumbers     = false,       -- resource text as an amount instead of a percentage
    powerText        = true,        -- mana / rage / energy as a percentage, on unit frames and nameplates
    plateHealth      = true,        -- health text on nameplates (a percentage, or the amount with healthNumbers)
    healthNumbers    = false,       -- unit frames show health as an amount (12.4k) instead of a percentage
    emblemAnim       = true,        -- class emblems move: sigil, glow, ring, sparks (off, or Reduce motion: held still)
    barPanel         = false,       -- a framed panel behind each action bar
    inspectLevels    = true,        -- item levels and their average on the inspect window
    questSounds      = true,        -- a chime for a finished objective, another for a finished quest
    bagJunkIcon      = true,        -- a coin on what "sell junk" would sell
    bagBindMarks     = true,        -- (14.5) "BoA" / "WuE" on account-bound items in the bag window
    bagSoulboundMark = false,       -- (14.5) "SB" on gear already bound to you, in the bag window
    bagPlacePerChar  = true,        -- (14.5) the bag and bank windows open where each character last put them
    junkReview       = false,       -- (14.5) at a vendor, the junk to sell is listed first, once a visit
    merchantSearch   = true,        -- (14.5) a search box above the vendor's window
    bagQualityTint   = false,       -- (15.0) the bag window washes each item's slot in its quality color (Belongings15.lua)
    reagentBars      = false,       -- (15.0) small bars for your arrows or bullets, soul shards and class reagents
    bagLayout15      = "sections",  -- (15.5) the bag window's layout: sections (as before), type (by kind only) or age (by when it came)
    bagKeyring       = false,       -- (15.5) the keyring in the bag window, as a Keys section
    questCleanAfter  = false,       -- (15.5) after a quest is turned in, name the quest items no quest needs now
    tooltipIDs       = false,       -- item and spell ID numbers in tooltips
    moveWindows      = true,        -- the game's own windows can be dragged, and open where they were left
    windowPos        = {},          -- where: [window name] = { point, relative point, x, y }
    recentThemes     = {},          -- (14.0) the themes last put to use, newest first (the picker's Recent)
    favoriteThemes   = {},          -- (14.0) the themes you starred, in the order you starred them (the picker's Favorites)
    themeNotes       = {},          -- (14.0) your own note on any theme, by its key (the picker)
    themeBefore      = {},          -- (14.0) { theme, accent } in use before the last theme change ("Back to ...", /fgui theme back)
    chatClassColors  = true,        -- player names in chat take their class color
    repFollow        = false,       -- the reputation bar follows the faction you last gained with
    trainAll         = true,        -- a "Learn all" button at trainers
    vendorStack      = true,        -- Alt-click at a vendor buys a stack
    repairGuild      = false,       -- auto-repair pays from guild funds when they cover it
    gossipOne        = false,       -- a conversation with one choice: choose it
    clock12          = false,       -- clocks read 3:05pm
    clockServer      = false,       -- clocks show the server's time
    rareAlert        = true,        -- say so when the game marks a rare creature or treasure nearby
    profCooldowns    = false,
    barEngine        = false,       -- our own action bars in place of the game's (BarEngine.lua)
    pixelPerfect     = false,       -- the interface at the screen's own pixel scale (Companion.lua)
    minimapRound     = false,       -- a round minimap
    minimapDiamond   = false,       -- a diamond minimap, cut like the Starcut portrait (11.14)
    bgHelper         = true,        -- battleground queue timer and start countdown
    holidayJobs      = true,        -- holidays that are on go on the checklist
    kickRotation     = false,       -- interrupt rotation (More.lua)
    classResource    = false,       -- class resource you design
    buffCoverage     = false,       -- marks on raid frames for missing buffs you can give
    madeByTip        = true,        -- "Made by" on item tooltips
    mountButtons     = false,       -- mount and pet buttons (Collections.lua)
    groupCDs         = false,       -- the group cooldowns panel (Group.lua)
    shareCons155     = false,       -- (15.5) send your consumables to group members with the add-on (the owner's choice: off)
    totemBar         = true,        -- a totem bar (Shamans only)
    acceptShared     = true,        -- setups other players send you open in the preview
    hideRaidManager  = false,       -- the game's raid manager on the left edge, hidden (Companion.lua)
    bagSecMine       = true,        -- bag rules: your own (Tools tab)            (Companion.lua)
    bagSecUpgrades   = true,        -- bag rules: ready-made sections (on for new profiles since 13.0.1; a profile
    bagSecSets       = true,        -- saved before then holds its own value, so a section switched off stays off)
    bagSecBoE        = true,
    bagSecMats       = true,
    bagSecConsumables = true,
    bagSecRecipes    = true,
    mailButton       = true,        -- mail rules: the "Send by my rules" button
    mailRulesOn      = true,        -- mail rules: your own (Tools tab)
    mailHistory      = false,       -- (15.5) keep the letters you send and take (/fgui mailhistory), and suggest the usual receiver
    mailCloth        = false,       -- mail rules: materials, each to the character typed beside it
    mailLeather      = false,
    mailOre          = false,
    mailHerbs        = false,
    mailCooking      = false,
    mailElemental    = false,
    mailEnchanting   = false,
    mailGems         = false,
    mailPotions      = false,
    customAlerts     = true,        -- alerts you make yourself (Combat tab); nothing shows until you make one
    speakAlerts      = false,       -- spoken alerts, with the game's text-to-speech voice
    cdTimeline       = false,
    readyReport      = true,
    rareMemory       = true,
    questRewards     = true,
    goalsPanel       = false,
    petCare          = true,        -- (14.5) a hunter's pet below happy: one line with the food in your bags it can eat (Goals14Class.lua)
    reagentWatch     = false,        -- (14.5) class reagents running low, and a merchant that sells one (Goals14Class.lua)
    leaveTownCheck   = false,       -- (15.5) as you leave town: ammo, pet food, soul shards or poisons running low
    combatTextFont   = false,
    loginSplash      = false,
    themeByPlace     = false,
    zoneThemes       = false,       -- (15.0, idea 121) with Theme by place, "Everywhere else" wears the zone's own theme (LookIdeas15.lua)
    themeClassColor  = "MINE",      -- (15.0, idea 122) the class whose color the class themes wear: "MINE" or a class token
    plateThreatClear = true,        -- (15.0, idea 123) Starcut nameplates: the threat edge drawn twice as thick, with a soft glow
    borderShimmer    = true,        -- (15.0, idea 124) a slow shimmer on our windows' borders (a Look preset setting: off with Calm)
    fontFrames       = "",          -- (15.0, idea 126) a lettering for the unit frames ("" = as everywhere)
    fontChat         = "",          -- (15.0, idea 126) a lettering for chat
    fontTips         = "",          -- (15.0, idea 126) a lettering for tooltips
    gameFace         = "AUTO",      -- (15.5) with "Game fonts": AUTO, FRIZ, ARIAL, MORPHEUS or SKURRI (the game's own faces)
    minimapCut       = "NONE",      -- (15.0, idea 128) "HEX" or "SHIELD": the minimap cut to that shape
    weatherSky       = false,       -- (15.0, idea 129) Celestial skies clouded by the zone's weather
    dayLight         = false,       -- (15.0, idea 130) panels warmer at dawn and dusk, cooler at night, by the game's clock
    themeHoverLive   = false,       -- (15.0, idea 131) resting on a theme in the picker puts it on your real interface
    barSkin          = "AUTO",      -- (15.0, idea 134) action buttons: "AUTO", "GEM", "GLASS" or "FANTASY"
    bagSkin          = "AUTO",      -- (15.5) bag slots: "AUTO", "GEM", "GLASS" or "FANTASY"
    castStyle        = "AUTO",      -- (15.0, idea 135) the cast bar: "AUTO", "THIN", "BOLD" or "STARCUT"
    showcaseFrame    = false,       -- (15.0, idea 137) a themed border round the screen in screenshot mode
    -- (16.0, batch B: the look and Signature designs, Signature16.lua; all off until chosen)
    sigEverywhere16  = false,       -- the game's windows and tooltips wear the Signature design's corners and dividers
    sigMinimap16     = false,       -- the minimap's ring and compass marks in the design's colours
    sigDayNight16    = false,       -- the design's day version by day (6:00 to 18:00 by the game's clock)
    sigHighContrast16 = false,      -- the design's own high-contrast version
    sigQuiet16       = false,       -- shapes kept, glows and sparkles low and still
    sigSplash16      = false,       -- the login splash, AFK screen and screenshot frame in the design
    sigLevelUp16     = false,       -- a quiet card with the design's star when you gain a level
    sigSounds16      = false,       -- quiet sounds per design (the game's own sound kits)
    zoneMood16       = false,       -- a slight tint by the kind of place, every panel's lightness kept
    themeAccountDefault16 = false,  -- characters with no theme of their own start in the account's theme
    portraitPlayer16 = "AUTO",      -- a portrait style per frame: AUTO (the general one), 3D, 2D, CLASS or SIGNATURE
    portraitTarget16 = "AUTO",
    portraitFocus16  = "AUTO",
    portraitParty16  = "AUTO",
    portraitBezel17  = true,        -- (17.0) the design's bezel round the portrait (the redrawn designs only): the 17.0 look, not an extra
    portraitShape17  = "DIAMOND",   -- (17.0) the bezel's shape: DIAMOND, ROUNDED, CLIPPED or SQUARE
    barDivider17     = true,        -- (17.0) the design's divider over the main action bar
    glassPanels17    = true,        -- (17.0) chat and the quest tracker on glass you can read on
    minimapRing17    = true,        -- (17.0) the minimap's slim ring in the accent, with tick marks and an N
    follow17         = true,        -- (17.0) every 16.x panel wears the 17.0 design chosen in its studio: the 17.0 look, not an extra
    combatTextSize16 = "GAME",      -- the scrolling combat text's size: GAME, SMALL, MEDIUM or LARGE
    ufFocusTarget    = true,        -- a small frame for what your focus is targeting
    ufThemeBars      = true,        -- (14.0) health and power bars lean a little toward the theme, their meaning kept
    ufLowHealth      = true,        -- (14.0) a red wash on a health bar that runs low
    raidLowHealth    = false,       -- (15.5)   ...and on raid frames too
    themeDetails     = true,        -- (14.0) metal rims, title plates, wax seals, stained and crystal glass, icon edges (ThemeCharacter.lua)
    themeChrome      = true,        -- (14.0) window chrome by family: spacing, titles, tabs, drag handles, empty lists, scroll shadows (WindowChrome.lua)
    modalTint        = false,       -- (14.0) a tint of the theme over the screen behind confirmation boxes (WindowChrome.lua)
    secondAccent     = false,       -- (14.0) secondary highlights in the accent's partner, "@second" (ThemeAccentRoles.lua)
    headerLift       = true,        -- (14.0) a band a touch lighter than the panel across our windows' headers (ThemeAccentRoles.lua; quiet, kept to 7:1, so on at first)
    glassWorldTint   = false,       -- (14.0) glass panes tint the world seen through them in the theme's light (ThemeLooks.lua)
    headingCaps      = false,       -- (14.0) our windows' headings in capitals, in the heading face (Skin.lua ns:Font)
    windowThemes     = {},          -- (14.0) a theme lent to one window: { bags = key, quests = key } (/fgui windowtheme)
    accentFrom       = "theme",     -- (14.0) the accent: "theme" (its own), "gear" (your best item's quality), "mount" (a color in its name)
    starcutFramesOnly = false,      -- (14.0) Starcut on the frames and nameplates only: buttons, bag slots, windows and other bars keep their box
    starcutOrnaments = false,       -- (14.0, Starcut idea 115) the engraved collar round the diamond on every theme, not only Fantasy's runes, stone and metal
    themeNumbers     = false,       -- (14.0, theme idea 72) numbers on our frames in the theme's own number face (ThemeFinder.lua)
    starcutMotion = true,           -- (14.0) Starcut's short animations: a shine across the diamond on a new target, a sparkle on a level, a pulse on entering a fight
    starcutCalmFights = false,      -- (14.0) no Starcut animations while you fight
    starcutMotionSpeed = 100,       -- (14.0) how fast Starcut's animations play, percent (50 to 200)
    starcutOutline = "HAIRLINE",    -- (14.0) the line inside a Starcut window's rim: SINGLE (none), HAIRLINE (in the accent) or DOUBLE (in the rim's color)
    starcutEdge    = "THEME",       -- (15.5) window and tooltip corners: THEME (the family's), BEVEL, ROUND or NOTCH
    starcutGems = true,             -- (14.0) Starcut gem moments on your diamond: rares near, rare loot, new and finished quests, a fight, money counted up
    starcutFacetLight = false,      -- (14.0) a soft light on the Starcut diamonds by the game's clock, leaning toward the mouse pointer
    starcutGemsMore = false,        -- (14.0) a second row of status gems under the minimap: your profession, honor level and guild online
    lockoutGem155   = false,        -- (15.5) a status gem counting down to your raid lockouts' reset
    -- (16.0, batch D: bars, chat, tooltips, layout and reading; Bars16.lua, Chat16.lua, Tips16.lua, Layout16.lua, Screen16.lua)
    barCdStyle16     = false,       -- (16.0) cooldown numbers outlined, at barCdSize16, none under barCdMin16 seconds
    barCdSize16      = 15,          -- (16.0)   ...their size (15 is the size they always had)
    barCdMin16       = 0,           -- (16.0)   ...no numbers on a cooldown shorter than this, seconds (0: every one)
    barIdleFade16    = false,       -- (16.0) out of a fight, bars that always show dim until pointed at
    barIdleAlpha16   = 40,          -- (16.0)   ...to this strength, percent
    durabilityLow16  = false,       -- (16.0) a diamond with your lowest durability while something is under 30%
    errorsShort16    = false,       -- (16.0) the commonest red error lines in a few words ("No mana")
    errorsMove16     = false,       -- (16.0) the red error line can be moved in move mode
    readingRulerGame16 = false,     -- (16.0) the reading ruler over the quest log, a quest's text and books
    hitAreas32       = false,       -- (16.0) with bigger hit areas: at least 32 across
    chatTabCounts16  = false,       -- (16.0) chat tabs: a divider and how many lines came in while away
    whisperDetails16 = false,       -- (16.0) the whisper window's tabs: class color and when they last wrote
    chatStamps16     = "game",      -- (16.0) chat timestamps: "game" (as the game has them), "off", "short" or "full"
    tipPlace16       = "game",      -- (16.0) tooltips: "game", "cursor", "corner" or "beside"
    tipCorner16      = "BOTTOMRIGHT", -- (16.0)   ...which corner
    tipCompact16     = false,       -- (16.0) smaller tooltips
    tipStatDiff16    = false,       -- (16.0) an item's tooltip: what would change if you wore it instead
    moveGrid16       = 8,           -- (16.0) the move-mode snap grid's size (8 as before)
    moveGuides16     = false,       -- (16.0) alignment lines while a panel is dragged
    edgeDock16       = false,       -- (16.0) panels against a screen edge slide away until pointed at (never in a fight)
    trackerBars16    = false,       -- (16.0) a slim progress bar under each quest objective that counts
    starcutDiamond = 100,           -- (14.0) the size of the Starcut diamond portraits, % of what the frame's height gives (70 to 140)
    starcutZoom = 100,              -- (14.0) how far the picture in a Starcut diamond is zoomed in, % (100 to 150)
    starcutRaceArt = false,         -- (14.0) a player's Starcut diamond shows their race's picture
    starcutBadges = false,          -- (14.0) the level and a PvP flag as small badges on the Starcut diamonds
    starcutThreatRing = false,      -- (14.0) a light round a Starcut diamond's edge while its unit has aggro
    starcutGlowAccent = false,      -- (14.0) the glow round Starcut bars in your accent, not the bar's own color
    lookBefore = {},                -- (14.0) the look before a Look preset was chosen: { values = { [key] = value }, applied = "CALM" } ("Back")
    bubbleTyping     = false,       -- (14.5) three dots by a party member's frame while they type to the party (both need it on)
    minimapSky       = true,        -- (14.5) the Celestial minimap's sun and moon by the game's clock
    minimapGemsRow   = false,       -- (14.5) Starcut's status gems stay as a row under a round or diamond map
    pickerView       = {},          -- (14.5) the theme picker's last view: { family, byColor, byMood, sort, shade }
    trackerZones     = false,       -- (14.5) the quest tracker by zone, each zone folding on its own
    trackerZonesClosed = {},        -- (14.5) the tracker's folded zones: [zone name] = true
    trackerCompact   = false,       -- (14.5) the quest tracker one line a quest; objectives only for the one you follow
    soundPackChannel = "SFX",       -- (14.5) the sound channel the theme's sounds play on: "SFX", "Ambience", "Dialog" or "Master"
    snapWindows      = true,        -- (14.5) the add-on's own windows snap to each other's edges as one is let go
    posPerScreen     = true,        -- (14.5) panel and window places kept for each screen size
    posSets          = {},          -- (14.5) the places for each screen size: ["2560x1440"] = { pos = {...}, windowPos = {...} }
    posScreen        = "",          -- (14.5) the screen size the places in use were made on ("" before 14.5)
    chatHighlight    = true,        -- pick out your name when someone else says it in chat
    chatNameSound    = false,       -- and play a sound
    infobarParts     = {},          -- info bar pieces switched off: [piece] = false (absent = shown)
    combatTimer      = false,       -- a small timer that counts how long the fight has lasted
    mailAlts         = true,        -- your other characters listed beside the mail window, to send to with a click
    snapPanels       = true,        -- in move mode, a dragged panel snaps to the edges of other panels
    barHotkeys       = true,        -- key text on action buttons
    barMacroNames    = false,       -- macro names on action buttons
    quietErrors      = false,       -- hide the commonest red error lines ("Not enough mana", "Not ready yet")
    cursorRing       = false,       -- a ring round the mouse pointer
    panelShow        = {},          -- when each panel shows: [panel key] = "COMBAT" | "NOCOMBAT" | "TARGET" (absent = always)
    bars             = {},          -- each action bar's own settings: [handle key] = { scale, alpha, show, hotkeys, names }
    barFade          = {},          -- action bars set to fade when not in use: [handle key] = true
    stepAside        = true,        -- leave a job to another add-on that already does it
    specLayouts      = false,       -- keep a separate panel layout for each talent set
    groupLayouts     = false,       -- keep a separate panel layout for solo, party and raid
    screenLayouts    = false,       -- and for each screen size (a laptop and a desktop, say)
    buffAlerts       = true,
    totems           = true,
    imbueReminder    = true,
    imbueCombatOnly  = true,        -- the imbue reminder fades away outside combat
    aggroWarn        = false,       -- (the four that flash, pop up or act on their own start switched off)
    afkScreen        = false,
    afkDelay         = 0,           -- minutes idle before the AFK screen; 0 = when the game marks you away
    afkFlag          = false,       -- with a delay: also mark the character as away at that moment
    afkStyle         = "PANEL",     -- (16.0.1) the AFK screen's layout: "PANEL" (a card on the right) or "CLOCK" (a large clock)
    levelShot        = false,
    barScale         = 100,         -- action bar size, percent (100 leaves the game's own size alone)
    infobarExtras    = true,        -- bag space, friends, guild and mail on the info bar
    lootRoll         = true,
    rollAdvice       = true,        -- the roll window lights the button to press, and says why (11.16)
    classBar         = true,        -- class extras: second resource, runes, mana in forms, pet happiness
    toasts           = false,       -- notifications: loot, level, mail, whispers
    toastQuality     = 2,           -- loot toasts from this quality up (2 = uncommon)
    infobarPlugins   = true,        -- other add-ons' data (LibDataBroker) under the info bar
    mailTools        = true,
    buttonBag        = true,
    tooltipExtras    = true,        -- item level and vendor price lines
    playerTips       = true,        -- player tooltips: every line your choice (11.10)
    tipTitle = true, tipRealm = true, tipGuild = true, tipGuildRank = true, tipLevel = true, tipFaction = true, tipPvP = true,
    tipHealthBar = true, tipTarget = true, tipRole = true, tipFriend = true, tipHealth = false, tipCombatHide = false,
    rounded          = true,        -- rounded corners on glass themes (when the client supports it)
    fallbacks        = true,        -- internal: restyles a Blizzard piece whenever our replacement for it is off
    spellbook        = true,
    characterWindow  = true,
    ufW = 240, ufH = 48,          -- player / target frame size
    frameLayout      = "STANDARD",  -- (15.5) the unit frame layout last put on (/fgui framelayout); sizes changed since: your own
    partyW = 180, partyH = 36,
    raidW = 78, raidH = 38,
    crashReports     = false,       -- (13.5) Keep crash reports (Accessibility): each distinct error kept, names removed where found, for Report a problem
    crashFreeCount   = false,       -- (14.5) Count error-free sessions (Help and problems): a local count, shown in /fgui support status
    memoryBudgetWarn = true,        -- (15.0) a line in chat, once a session, when a part of the add-on grows past its memory budget
    -- (16.0, batch C) frames, nameplates and reading a fight (Readable16C.lua, Frames16C.lua, Combat16C.lua)
    numberHalo16     = true,        -- numbers over a fill white with a black outline (a restyle of what is on: on at first)
    combatNumSize16  = 100,         -- the numbers in a fight (health, power, cast timers, nameplates), percent of their size
    totCompact16     = false,       -- the target's target as one line under the target frame
    rangeFade16      = false,       -- party and raid frames fade out of range, by rangeFadeAlpha16
    rangeFadeAlpha16 = 45,          -- how far they fade, percent left (10 to 90)
    rangeDotPlace16  = "MOVE",      -- the range dot: "MOVE" (where move mode puts it), "TARGET", "CENTER" or "HIDDEN"
    auraRole16       = false,       -- buffs and debuffs ordered by role: a healer's removable debuffs first, a tank's defensive buffs first
    castSchool16     = false,       -- the cast bar in the spell school's color
    plateStack16     = false,       -- nameplate stacking by place, from the four below
    plateStackWorld16 = "GAME",     -- "GAME", "OVERLAP", "STACK" or "SPREAD"
    plateStackDungeon16 = "STACK",
    plateStackRaid16 = "OVERLAP",
    plateStackPvP16  = "SPREAD",
    combatClean16    = false,       -- the info bar, quest tracker, XP bar and other panels out of sight in a fight
    lowHealthEdge16  = false,       -- a thin steady edge round the screen under 30% health
    raidClassRim16   = false,       -- party and raid frames rimmed in the class color
    roleCorner16     = "TOPLEFT",   -- the raid frames' role letter: "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT" or "BOTTOMRIGHT"
    cueLowHealth16   = false,       -- the game's sound for low health
    cueAggro16       = false,       -- the game's sound when you take aggro in a group (a tank: lose it)
    cueKickReady16   = false,       -- the game's sound when your interrupt is ready again in a fight
    packVersionLine16 = false,      -- (16.0) one line at login when a pack's version is not the core's, once per pair (Packs16.lua)
    dataSizeWatch16  = false,       -- (16.0) a line when one part of the saved data passes dataSizeLimit16 MB, with a tidy-up (Doctor16.lua)
    dataSizeLimit16  = 5,           -- (16.0) the size, in MB, for the saved-data watch
    settingsShortTree16 = false,    -- (16.0) the settings list: rarely used sections under More (Options/Settings16.lua)
    -- (16.0, batch F) the analytics pack's extras (FantasyGlassUI_Analytics/Fights16.lua, Progress16.lua), all off as they come
    fightGaps16      = false,       -- rotation gaps: stretches of a fight with nothing cast, on a timeline in /fgui fights
    fightTools16     = false,       -- /fgui fights compare and /fgui fights copy (one line of text in a copy box)
    deathPatterns16  = false,       -- your last 20 deaths: what killed you, where, and what you still had ready (/fgui deaths)
    sinceLast16      = false,       -- after a few days away, a card of your last stretch of play (/fgui sincelast)
    sinceLastDays16  = 3,           --   ...the days away before it shows (1 to 30)
    personalBests16  = false,       -- personal bests with their dates (/fgui bests)
    sessionNudge16   = false,       -- a gentle line after a set time of play, with the session so far
    sessionNudgeMinutes16 = 120,    --   ...the minutes (15 to 600; /fgui sessionnudge 90)
    monthlyRecap16   = false,       -- each month's play time, gold and levels (/fgui month)
    zonePace16       = false,       -- experience an hour in each zone (/fgui zonepace)
    -- (16.0, batch F) the Workbench pack's crafting extras (FantasyGlassUI_Workbench/Crafting16.lua, Gathering16.lua)
    craftPlan16      = false,       -- every character's crafting queue as steps in order (/fgui craftplan)
    shopList16       = false,       -- what the queues still need after bags, banks and mail (/fgui shoplist)
    recipeFinder16   = false,       -- which character can make an item, or where to learn it (/fgui findrecipe)
    gatherRoute16    = false,       -- a loop through this zone's herb and ore spots on the world map (/fgui gatherroute)
    craftRequests16  = false,       -- an alt asks a main for a craft; seen at the bank or mailbox (/fgui request)
    profMilestones16 = false,       -- the next profession rank and the recipes ahead (/fgui profnext)
}

-- Reforged: keep unrelated suites opt-in. Existing explicit profile choices survive
-- FillDefaults. The focused preset is reversible and leaves visual settings alone.
ns.reforgedScope = {
    loginBriefing = true,
    weeklyRecap = true,
    lifetimeStats = true,
    milestones = true,
    gearCheck = true,
    runLog = true,
    runSummary15 = true,
    farming = true,
    goldLedger = true,
    bossNotes = true,
    bossGuide = true,
    auctionHelper = true,
    minimapPlanner = true,
    minimapGold = true,
    raidTools = true,
    wipeReview = true,
    fightLog = true,
    questGuide = true,
    followLeaderRoute = true,
    tradeLog = true,
    auctionMemory = true,
    auctionScan = true,
    sellHints = true,
    otherAddonPrices = true,
    goldPriceChart = true,
    goldScanRemind = true,
    goldBuybackWarn = true,
    goldLogoutLine = true,
    goldActivity = true,
    profCooldowns = true,
    goalsPanel = true,
    reagentWatch = true,
}
-- Optional pack is independently installed and loads before PLAYER_LOGIN.
ns.reforgedAnalyticsKeys = {
    fightLog = true,
    fightDetails = true,
    goldActivity = true,
    goldLedger = true,
    farming = true,
    lifetimeStats = true,
    wipeReview = true,
    weeklyRecap = true,
    loginBriefing = true,
    milestones = true,
    -- (16.0, batch F)
    fightGaps16 = true, fightTools16 = true, deathPatterns16 = true, sinceLast16 = true,
    personalBests16 = true, sessionNudge16 = true, monthlyRecap16 = true, zonePace16 = true,
}
-- (16.0, batch F) The optional Workbench's crafting switches: shown and started only while that pack is loaded
-- (FantasyGlassUI_Workbench/Gathering16.lua, its last file, sets ns.workbenchReady16).
ns.workbenchKeys16 = { craftPlan16 = true, shopList16 = true, recipeFinder16 = true, gatherRoute16 = true, craftRequests16 = true, profMilestones16 = true }
function ns:ReforgedFeatureAvailable(key)
    if self.ClientOff and self:ClientOff(key) then return false end        -- (17.0) a part that cannot work on this client (ClientValues.lua)
    if self.workbenchKeys16 and self.workbenchKeys16[key] then return self.workbenchReady16 == true end
    return not self.reforgedAnalyticsKeys[key] or self.reforgedAnalyticsReady == true
end
function ns:OptionalAnalyticsCall(method, ...)
    if self.reforgedAnalyticsReady and type(self[method]) == "function" then
        return self[method](self, ...)
    end
    self:Print("This tool requires the optional Fantasy Glass UI - analytics addon.")
    return false
end
function ns:ReforgedFocusProfile(restore)
    local profile = self.db
    if type(profile) ~= "table" then return nil, "profile unavailable" end
    if not self.CanColdLoadAddon or not self:CanColdLoadAddon() then return nil, "combat" end
    local backup = profile.reforgedScopeBefore
    if restore then
        if type(backup) ~= "table" then return 0 end
    elseif backup ~= nil then
        return 0  -- preserve the original snapshot until explicitly restored
    else
        backup = {}
        for key in pairs(self.reforgedScope) do
            if type(profile[key]) == "boolean" then backup[key] = profile[key] end
        end
        profile.reforgedScopeBefore = backup
    end
    local changed = 0
    for key in pairs(self.reforgedScope) do
        local value = false
        if restore then value = backup[key] end
        if type(value) == "boolean" and profile[key] ~= value then
            profile[key] = value
            changed = changed + 1
        end
    end
    if restore then
        -- DEV01 snapshots included the meters. Recover only formerly enabled meters;
        -- never switch off a core meter as part of restoring optional tools.
        for _, key in ipairs({"damageMeter", "threatMeter"}) do
            if backup[key] == true and profile[key] == false then
                profile[key] = true
                changed = changed + 1
            end
        end
        profile.reforgedScopeBefore = nil
    end
    return changed
end


-- Roles -----------------------------------------------------------------------
ns.roles = {
    TANK   = { label = "Tank",   color = { 0.30, 0.60, 1.00 },
               desc = "Threat bar for your target, aggro status and \"LOST AGGRO\" alerts, and who your target is attacking." },
    HEALER = { label = "Healer", color = { 0.30, 1.00, 0.50 },
               desc = "Compact health bars for your party plus a mana bar, with a low-mana alert." },
    DAMAGE = { label = "Damage", color = { 1.00, 0.35, 0.25 },
               desc = "Big target health %, execute-range alert (under 20%), and a combat timer." },
}
ns.roleOrder = { "TANK", "HEALER", "DAMAGE" }

function ns:RoleHex(key)
    local r = self.roles[key]
    if not r then return "|cffffffff" end
    return format("|cff%02x%02x%02x", floor(r.color[1] * 255 + 0.5), floor(r.color[2] * 255 + 0.5), floor(r.color[3] * 255 + 0.5))
end

-- Accent colors ----------------------------------------------------------------
ns.accents = {
    AZURE   = { 0.36, 0.72, 1.00 },
    MINT    = { 0.36, 0.92, 0.72 },
    VIOLET  = { 0.68, 0.54, 1.00 },
    ROSE    = { 1.00, 0.48, 0.60 },
    AMBER   = { 1.00, 0.74, 0.30 },
    GOLD    = { 1.00, 0.82, 0.40 },
    EMBER   = { 0.95, 0.42, 0.22 },
    ARCANE  = { 0.68, 0.48, 0.98 },
    VERDANT = { 0.45, 0.85, 0.45 },
    FROST   = { 0.50, 0.78, 1.00 },
    TEAL     = { 0.25, 0.86, 0.84 },
    SCARLET  = { 0.98, 0.20, 0.22 },
    CRIMSON  = { 1.00, 0.34, 0.38 },
    CORAL    = { 1.00, 0.57, 0.45 },
    ORCHID   = { 0.87, 0.53, 1.00 },
    FEL      = { 0.62, 0.96, 0.26 },
    BONE     = { 0.93, 0.89, 0.76 },
    PLATINUM = { 0.84, 0.88, 0.94 },
    -- 11.11: twelve more
    MIDNIGHT   = { 0.36, 0.46, 0.96 },
    ICE        = { 0.72, 0.93, 1.00 },
    TURQUOISE  = { 0.16, 0.72, 0.90 },
    EMERALD    = { 0.18, 0.80, 0.46 },
    CHARTREUSE = { 0.80, 0.95, 0.26 },
    OLIVE      = { 0.70, 0.72, 0.36 },
    INDIGO     = { 0.48, 0.44, 1.00 },
    LAVENDER   = { 0.80, 0.72, 1.00 },
    MAGENTA    = { 1.00, 0.32, 0.86 },
    BLUSH      = { 1.00, 0.70, 0.79 },
    PEACH      = { 1.00, 0.73, 0.56 },
    BRONZE     = { 0.82, 0.57, 0.31 },
    CLASS   = false,   -- resolved from your class at login
}
ns.accentOrder = { "MIDNIGHT", "AZURE", "FROST", "ICE", "TURQUOISE", "TEAL", "MINT", "EMERALD", "VERDANT", "FEL", "CHARTREUSE", "OLIVE",
                   "GOLD", "AMBER", "BRONZE", "PEACH", "CORAL", "EMBER", "SCARLET", "CRIMSON", "ROSE", "BLUSH", "MAGENTA",
                   "ORCHID", "LAVENDER", "VIOLET", "INDIGO", "ARCANE", "BONE", "PLATINUM", "CLASS" }
-- An accent's name, as the Look tab and the setup show it.
ns.accentNames = {
    MIDNIGHT = "Midnight blue", AZURE = "Azure", FROST = "Frost", ICE = "Ice", TURQUOISE = "Turquoise", TEAL = "Teal", MINT = "Mint",
    EMERALD = "Emerald", VERDANT = "Verdant", FEL = "Fel green", CHARTREUSE = "Chartreuse", OLIVE = "Olive", GOLD = "Gold",
    AMBER = "Amber", BRONZE = "Bronze", PEACH = "Peach", CORAL = "Coral", EMBER = "Ember", SCARLET = "Scarlet", CRIMSON = "Crimson",
    ROSE = "Rose", BLUSH = "Blush pink", MAGENTA = "Magenta", ORCHID = "Orchid", LAVENDER = "Lavender", VIOLET = "Violet",
    INDIGO = "Indigo", ARCANE = "Arcane", BONE = "Bone", PLATINUM = "Platinum", CLASS = "Your class color",
}
function ns:AccentName(key)
    local name = ns.accentNames[key] or (tostring(key):sub(1, 1) .. tostring(key):sub(2):lower())
    return ns:Tr(name)
end

function ns:AccentColor(key)
    local c = ns.accents[key]
    if key == "CUSTOM" then                              -- your own color (Look tab)
        local mine = ns.db and ns.db.customAccent
        if type(mine) == "table" and type(mine[1]) == "number" and type(mine[2]) == "number" and type(mine[3]) == "number" then
            return mine[1], mine[2], mine[3]
        end
    end
    if key == "CLASS" then
        local class = ns.ThemeClassToken and ns.ThemeClassToken() or select(2, UnitClass("player"))     -- (15.0, idea 122)
        local r, g, b = ns:ClassRGB(class)
        if r then return r, g, b end
    end
    c = c or ns.accents.AZURE
    return c[1], c[2], c[3]
end

-- (14.0) The glossy bar texture of each theme family: glass, starlit for Celestial, the plain gloss for Fantasy.
local BAR_ART = { GLASS = "bar_glass.tga", FANTASY = "bar_fantasy.tga", CELESTIAL = "bar_celestial.tga" }   -- (Fantasy's metal: tools/bars_family.py)
function ns.BarArt(style) return BAR_ART[style] or "bar.tga" end

-- 14.0 (theme overhaul, idea 10): a health or power color with a little of the theme in it. The game's
-- color stays what it means (red is still hostile, blue still mana); Fantasy deepens it a touch, Celestial
-- lifts it toward starlight, Glass only takes a hint of the accent. Off with ufThemeBars = false.
local BAR_LEAN = { FANTASY = { 0.12, 0.92, 0 }, CELESTIAL = { 0.10, 1, 0.06 }, GLASS = { 0.08, 1, 0 } }
function ns.ThemeBar(r, g, b)
    if not (ns.db and ns.db.ufThemeBars ~= false and ns.theme and ns.theme.accent) then return r, g, b end
    local ok, nr, ng, nb = pcall(function()
        local lean = BAR_LEAN[ns.style] or BAR_LEAN.GLASS
        local a, t, deep, lift = ns.theme.accent, lean[1], lean[2], lean[3]
        local function one(c, ac) c = (c * (1 - t) + ac * t) * deep; return c + (1 - c) * lift end
        return one(r, a[1]), one(g, a[2]), one(b, a[3])
    end)
    if ok and nr then return nr, ng, nb end
    return r, g, b
end

function ns:ApplyAccent()
    local r, g, b = ns:AccentColor(ns.db.accent or "AZURE")
    local a = ns.theme.accent
    a[1], a[2], a[3] = r, g, b
    if ns.LightAccent then ns.LightAccent(a) end             -- (14.0) a light theme: the accent deepened to show on the pale panel
    local base = ns.celestialEdge                            -- Celestial: the one fine line round a panel leans to the accent
    if ns.style == "CELESTIAL" and base then
        local e = ns.theme.border
        for i = 1, 3 do e[i] = base[i] * 0.55 + a[i] * 0.45 end
    end
    if ns.AdjustAccent then ns.AdjustAccent() end            -- (14.0) a color-blind-safe accent, and night mode (ThemeLooks.lua)
    if ns.ApplyAccent2 then pcall(ns.ApplyAccent2) end          -- (14.0) the accent's partner, "@accent2" (ThemeCharacter.lua)
end

-- Themes: the whole palette in one place. Every panel, button and bar reads its colors from here.
ns.themes = {
    -- Glass: translucent panes, soft shadows, a bright top edge, no ornament.
    SMOKE    = { name = "Glass: Smoke", style = "GLASS", accent = "AZURE",
                 bg = { 0.070, 0.080, 0.100 }, border = { 0.34, 0.38, 0.44 }, rim = { 0, 0, 0 },
                 grain = { 1, 1, 1, 0 }, light = { 1.00, 1.00, 1.00 }, plate = { 0.20, 0.23, 0.28 },
                 text = { 0.94, 0.928, 0.872 }, dim = { 0.743, 0.682, 0.774 }, faint = { 0.702, 0.638, 0.723 }, btn = { 0.94, 0.97, 1.00 } },
    FROSTED  = { name = "Glass: Frost", style = "GLASS", accent = "AZURE",
                 bg = { 0.055, 0.095, 0.145 }, border = { 0.38, 0.50, 0.64 }, rim = { 0, 0.01, 0.03 },
                 grain = { 1, 1, 1, 0 }, light = { 0.85, 0.94, 1.00 }, plate = { 0.16, 0.25, 0.36 },
                 text = { 0.90, 0.95, 1.00 }, dim = { 0.68, 0.78, 0.90 }, faint = { 0.46, 0.56, 0.68 }, btn = { 0.88, 0.95, 1.00 } },
    MIDNIGHT = { name = "Glass: Midnight", style = "GLASS", accent = "VIOLET",
                 bg = { 0.070, 0.060, 0.140 }, border = { 0.42, 0.38, 0.60 }, rim = { 0.01, 0, 0.03 },
                 grain = { 1, 1, 1, 0 }, light = { 0.92, 0.88, 1.00 }, plate = { 0.20, 0.17, 0.34 },
                 text = { 0.94, 0.92, 1.00 }, dim = { 0.76, 0.72, 0.90 }, faint = { 0.54, 0.50, 0.68 }, btn = { 0.94, 0.90, 1.00 } },
    AURORA   = { name = "Glass: Seafoam", style = "GLASS", accent = "MINT",
                 bg = { 0.045, 0.100, 0.105 }, border = { 0.34, 0.54, 0.52 }, rim = { 0, 0.02, 0.02 },
                 grain = { 1, 1, 1, 0 }, light = { 0.86, 1.00, 0.96 }, plate = { 0.13, 0.27, 0.27 },
                 text = { 0.90, 0.98, 0.96 }, dim = { 0.642, 0.85, 0.79 }, faint = { 0.445, 0.648, 0.601 }, btn = { 0.88, 1.00, 0.96 } },
    BLUSH    = { name = "Glass: Rose", style = "GLASS", accent = "ROSE",
                 bg = { 0.120, 0.065, 0.085 }, border = { 0.58, 0.40, 0.46 }, rim = { 0.03, 0, 0.01 },
                 grain = { 1, 1, 1, 0 }, light = { 1.00, 0.90, 0.93 }, plate = { 0.32, 0.17, 0.22 },
                 text = { 1.00, 0.93, 0.95 }, dim = { 0.88, 0.72, 0.77 }, faint = { 0.66, 0.50, 0.55 }, btn = { 1.00, 0.92, 0.94 } },
    EMERALD  = { name = "Glass: Emerald", style = "GLASS", accent = "MINT",
                 bg = { 0.040, 0.095, 0.075 }, border = { 0.30, 0.56, 0.46 }, rim = { 0, 0.02, 0.01 },
                 grain = { 1, 1, 1, 0 }, light = { 0.86, 1.00, 0.94 }, plate = { 0.12, 0.27, 0.21 },
                 text = { 0.90, 0.98, 0.94 }, dim = { 0.66, 0.84, 0.76 }, faint = { 0.44, 0.62, 0.54 }, btn = { 0.88, 1.00, 0.95 } },
    OCEAN    = { name = "Glass: Ocean", style = "GLASS", accent = "TEAL",
                 bg = { 0.030, 0.085, 0.120 }, border = { 0.26, 0.52, 0.62 }, rim = { 0, 0.01, 0.02 },
                 grain = { 1, 1, 1, 0 }, light = { 0.84, 0.97, 1.00 }, plate = { 0.09, 0.24, 0.31 },
                 text = { 0.90, 0.97, 1.00 }, dim = { 0.611, 0.825, 0.893 }, faint = { 0.411, 0.639, 0.704 }, btn = { 0.86, 0.97, 1.00 } },
    SUNSET   = { name = "Glass: Sunset", style = "GLASS", accent = "AMBER",
                 bg = { 0.120, 0.060, 0.045 }, border = { 0.66, 0.42, 0.30 }, rim = { 0.02, 0.01, 0 },
                 grain = { 1, 1, 1, 0 }, light = { 1.00, 0.92, 0.84 }, plate = { 0.32, 0.17, 0.12 },
                 text = { 1.00, 0.95, 0.90 }, dim = { 0.912, 0.758, 0.617 }, faint = { 0.728, 0.57, 0.436 }, btn = { 1.00, 0.93, 0.86 } },
    CRIMSON  = { name = "Glass: Crimson", style = "GLASS", accent = "CRIMSON",
                 bg = { 0.115, 0.035, 0.045 }, border = { 0.62, 0.30, 0.34 }, rim = { 0.02, 0, 0 },
                 grain = { 1, 1, 1, 0 }, light = { 1.00, 0.88, 0.88 }, plate = { 0.30, 0.11, 0.13 },
                 text = { 1.00, 0.93, 0.93 }, dim = { 0.90, 0.72, 0.74 }, faint = { 0.66, 0.50, 0.52 }, btn = { 1.00, 0.90, 0.90 } },
    ORCHID   = { name = "Glass: Orchid", style = "GLASS", accent = "ORCHID",
                 bg = { 0.095, 0.050, 0.115 }, border = { 0.58, 0.40, 0.66 }, rim = { 0.02, 0, 0.02 },
                 grain = { 1, 1, 1, 0 }, light = { 0.98, 0.90, 1.00 }, plate = { 0.26, 0.15, 0.31 },
                 text = { 0.97, 0.93, 1.00 }, dim = { 0.84, 0.74, 0.90 }, faint = { 0.62, 0.52, 0.68 }, btn = { 0.97, 0.90, 1.00 } },
    GILDED   = { name = "Glass: Gilded", style = "GLASS", accent = "GOLD",
                 bg = { 0.085, 0.070, 0.035 }, border = { 0.62, 0.52, 0.28 }, rim = { 0.02, 0.015, 0 },
                 grain = { 1, 1, 1, 0 }, light = { 1.00, 0.95, 0.80 }, plate = { 0.24, 0.20, 0.10 },
                 text = { 1.00, 0.97, 0.88 }, dim = { 0.894, 0.802, 0.594 }, faint = { 0.694, 0.616, 0.434 }, btn = { 1.00, 0.94, 0.78 } },
    GRAPHITE = { name = "Glass: Graphite", style = "GLASS", accent = "PLATINUM",
                 bg = { 0.045, 0.045, 0.048 }, border = { 0.336, 0.336, 0.358 }, rim = { 0, 0, 0 },
                 grain = { 1, 1, 1, 0 }, light = { 1.00, 1.00, 1.00 }, plate = { 0.15, 0.15, 0.16 },
                 text = { 0.938, 0.938, 0.95 }, dim = { 0.734, 0.739, 0.764 }, faint = { 0.551, 0.557, 0.583 }, btn = { 0.96, 0.96, 0.97 } },
    NOIR     = { name = "Glass: Noir (black and red)", style = "GLASS", accent = "SCARLET",
                 bg = { 0.035, 0.030, 0.032 }, border = { 0.62, 0.16, 0.18 }, rim = { 0, 0, 0 },
                 grain = { 1, 1, 1, 0 }, light = { 1.00, 0.92, 0.92 }, plate = { 0.16, 0.10, 0.11 },
                 text = { 0.96, 0.902, 0.904 }, dim = { 0.804, 0.64, 0.642 }, faint = { 0.623, 0.438, 0.441 }, btn = { 1.00, 0.92, 0.92 } },
    CONTRAST = { name = "Glass: High contrast", style = "GLASS", accent = "GOLD",
                 bg = { 0, 0, 0 }, border = { 1, 1, 1 }, rim = { 0, 0, 0 },
                 grain = { 1, 1, 1, 0 }, light = { 1, 1, 1 }, plate = { 0.22, 0.22, 0.22 },
                 text = { 1, 1, 1 }, dim = { 0.92, 0.92, 0.92 }, faint = { 0.78, 0.78, 0.78 }, btn = { 1, 1, 1 } },
    GLACIER = { name = "Glass: Glacier", style = "GLASS", accent = "FROST",
                bg = { 0.075, 0.105, 0.13 }, border = { 0.52, 0.66, 0.76 }, rim = { 0, 0.01, 0.02 },
                grain = { 1, 1, 1, 0 }, light = { 0.92, 0.98, 1 }, plate = { 0.2, 0.29, 0.36 },
                text = { 0.94, 0.98, 1 }, dim = { 0.711, 0.833, 0.93 }, faint = { 0.517, 0.644, 0.745 }, btn = { 0.92, 0.98, 1 } },
    LAGOON = { name = "Glass: Lagoon", style = "GLASS", accent = "TEAL",
               bg = { 0.03, 0.12, 0.102 }, border = { 0.26, 0.62, 0.548 }, rim = { 0, 0.02, 0.03 },
               grain = { 1, 1, 1, 0 }, light = { 0.84, 1, 1 }, plate = { 0.09, 0.31, 0.266 },
               text = { 0.9, 0.98, 1 }, dim = { 0.611, 0.842, 0.875 }, faint = { 0.411, 0.656, 0.687 }, btn = { 0.86, 1, 1 } },
    HONEY = { name = "Glass: Honey", style = "GLASS", accent = "AMBER",
              bg = { 0.115, 0.085, 0.035 }, border = { 0.66, 0.52, 0.26 }, rim = { 0.03, 0.02, 0 },
              grain = { 1, 1, 1, 0 }, light = { 1, 0.95, 0.8 }, plate = { 0.31, 0.23, 0.1 },
              text = { 1, 0.97, 0.9 }, dim = { 0.912, 0.81, 0.599 }, faint = { 0.728, 0.621, 0.419 }, btn = { 1, 0.95, 0.82 } },
    STORM = { name = "Glass: Storm", style = "GLASS", accent = "PLATINUM",
              bg = { 0.07, 0.085, 0.11 }, border = { 0.42, 0.48, 0.58 }, rim = { 0, 0.005, 0.015 },
              grain = { 1, 1, 1, 0 }, light = { 0.92, 0.95, 1 }, plate = { 0.19, 0.23, 0.3 },
              text = { 0.92, 0.943, 0.99 }, dim = { 0.734, 0.783, 0.861 }, faint = { 0.551, 0.6, 0.676 }, btn = { 0.92, 0.95, 1 } },
    CORALREEF = { name = "Glass: Coral", style = "GLASS", accent = "CORAL",
                  bg = { 0.125, 0.07, 0.06 }, border = { 0.64, 0.42, 0.36 }, rim = { 0.03, 0.01, 0 },
                  grain = { 1, 1, 1, 0 }, light = { 1, 0.92, 0.88 }, plate = { 0.33, 0.19, 0.16 },
                  text = { 1, 0.95, 0.93 }, dim = { 0.912, 0.737, 0.688 }, faint = { 0.728, 0.544, 0.492 }, btn = { 1, 0.93, 0.9 } },
    NEBULA = { name = "Glass: Nebula", style = "GLASS", accent = "ROSE",
               bg = { 0.085, 0.045, 0.115 }, border = { 0.56, 0.34, 0.58 }, rim = { 0.02, 0, 0.03 },
               grain = { 1, 1, 1, 0 }, light = { 1, 0.88, 0.98 }, plate = { 0.24, 0.13, 0.31 },
               text = { 0.98, 0.92, 0.99 }, dim = { 0.859, 0.691, 0.829 }, faint = { 0.677, 0.497, 0.634 }, btn = { 1, 0.9, 0.98 } },
    -- 10.0.0: fifteen more glass themes
    SAPPHIRE = { name = "Glass: Sapphire", style = "GLASS", accent = "AZURE",
        bg = { 0.042, 0.07, 0.135 }, border = { 0.331, 0.424, 0.64 }, rim = { 0, 0.009, 0.03 },
        grain = { 1, 1, 1, 0 }, light = { 0.839, 0.887, 1 }, plate = { 0.125, 0.189, 0.34 },
        text = { 0.879, 0.909, 0.98 }, dim = { 0.657, 0.724, 0.88 }, faint = { 0.445, 0.516, 0.68 }, btn = { 0.862, 0.903, 1 } },
    RUBY = { name = "Glass: Ruby", style = "GLASS", accent = "SCARLET",
        bg = { 0.135, 0.05, 0.061 }, border = { 0.64, 0.358, 0.395 }, rim = { 0.03, 0.002, 0.005 },
        grain = { 1, 1, 1, 0 }, light = { 1, 0.853, 0.873 }, plate = { 0.34, 0.144, 0.17 },
        text = { 0.98, 0.887, 0.9 }, dim = { 0.892, 0.62, 0.646 }, faint = { 0.725, 0.426, 0.453 }, btn = { 1, 0.874, 0.891 } },
    TOPAZ = { name = "Glass: Topaz", style = "GLASS", accent = "AMBER",
        bg = { 0.135, 0.097, 0.054 }, border = { 0.64, 0.515, 0.371 }, rim = { 0.03, 0.017, 0.003 },
        grain = { 1, 1, 1, 0 }, light = { 1, 0.935, 0.86 }, plate = { 0.34, 0.253, 0.153 },
        text = { 0.98, 0.939, 0.892 }, dim = { 0.894, 0.784, 0.64 }, faint = { 0.711, 0.594, 0.438 }, btn = { 1, 0.944, 0.88 } },
    PEARL = { name = "Glass: Pearl", style = "GLASS", accent = "BONE",
        bg = { 0.135, 0.128, 0.111 }, border = { 0.64, 0.616, 0.559 }, rim = { 0.03, 0.028, 0.022 },
        grain = { 1, 1, 1, 0 }, light = { 1, 0.987, 0.958 }, plate = { 0.34, 0.323, 0.284 },
        text = { 0.98, 0.971, 0.949 }, dim = { 0.886, 0.866, 0.815 }, faint = { 0.701, 0.679, 0.625 }, btn = { 1, 0.989, 0.964 } },
    OBSIDIAN = { name = "Glass: Obsidian", style = "GLASS", accent = "PLATINUM",
        bg = { 0.078, 0.079, 0.084 }, border = { 0.608, 0.613, 0.64 }, rim = { 0.017, 0.017, 0.019 },
        grain = { 1, 1, 1, 0 }, light = { 0.983, 0.986, 1 }, plate = { 0.197, 0.199, 0.211 },
        text = { 0.967, 0.969, 0.98 }, dim = { 0.855, 0.863, 0.887 }, faint = { 0.667, 0.676, 0.702 }, btn = { 0.986, 0.988, 1 } },
    MINTLEAF = { name = "Glass: Mint", style = "GLASS", accent = "MINT",
        bg = { 0.066, 0.135, 0.107 }, border = { 0.412, 0.64, 0.549 }, rim = { 0.007, 0.03, 0.021 },
        grain = { 1, 1, 1, 0 }, light = { 0.881, 1, 0.952 }, plate = { 0.181, 0.34, 0.276 },
        text = { 0.905, 0.98, 0.95 }, dim = { 0.672, 0.885, 0.803 }, faint = { 0.472, 0.699, 0.612 }, btn = { 0.898, 1, 0.959 } },
    LAVENDER = { name = "Glass: Lavender", style = "GLASS", accent = "VIOLET",
        bg = { 0.099, 0.078, 0.135 }, border = { 0.521, 0.452, 0.64 }, rim = { 0.018, 0.011, 0.03 },
        grain = { 1, 1, 1, 0 }, light = { 0.938, 0.902, 1 }, plate = { 0.257, 0.209, 0.34 },
        text = { 0.941, 0.918, 0.98 }, dim = { 0.794, 0.744, 0.88 }, faint = { 0.572, 0.521, 0.66 }, btn = { 0.947, 0.916, 1 } },
    COPPER = { name = "Glass: Copper", style = "GLASS", accent = "EMBER",
        bg = { 0.135, 0.089, 0.066 }, border = { 0.64, 0.488, 0.412 }, rim = { 0.03, 0.015, 0.007 },
        grain = { 1, 1, 1, 0 }, light = { 1, 0.921, 0.881 }, plate = { 0.34, 0.234, 0.181 },
        text = { 0.98, 0.93, 0.905 }, dim = { 0.888, 0.728, 0.656 }, faint = { 0.704, 0.529, 0.451 }, btn = { 1, 0.932, 0.898 } },
    BLOSSOM = { name = "Glass: Cherry blossom", style = "GLASS", accent = "ROSE",
        bg = { 0.135, 0.085, 0.105 }, border = { 0.64, 0.473, 0.54 }, rim = { 0.03, 0.013, 0.02 },
        grain = { 1, 1, 1, 0 }, light = { 1, 0.913, 0.948 }, plate = { 0.34, 0.224, 0.27 },
        text = { 0.98, 0.915, 0.941 }, dim = { 0.894, 0.726, 0.783 }, faint = { 0.711, 0.528, 0.588 }, btn = { 1, 0.926, 0.955 } },
    LIME = { name = "Glass: Lime", style = "GLASS", accent = "FEL",
        bg = { 0.103, 0.135, 0.066 }, border = { 0.533, 0.64, 0.412 }, rim = { 0.019, 0.03, 0.007 },
        grain = { 1, 1, 1, 0 }, light = { 0.944, 1, 0.881 }, plate = { 0.266, 0.34, 0.181 },
        text = { 0.945, 0.98, 0.905 }, dim = { 0.781, 0.89, 0.66 }, faint = { 0.587, 0.705, 0.457 }, btn = { 0.952, 1, 0.898 } },
    INDIGO = { name = "Glass: Indigo", style = "GLASS", accent = "ARCANE",
        bg = { 0.051, 0.042, 0.135 }, border = { 0.362, 0.331, 0.64 }, rim = { 0.003, 0, 0.03 },
        grain = { 1, 1, 1, 0 }, light = { 0.855, 0.839, 1 }, plate = { 0.146, 0.125, 0.34 },
        text = { 0.889, 0.879, 0.98 }, dim = { 0.68, 0.657, 0.88 }, faint = { 0.496, 0.472, 0.72 }, btn = { 0.876, 0.862, 1 } },
    STEELBLUE = { name = "Glass: Steel blue", style = "GLASS", accent = "FROST",
        bg = { 0.09, 0.114, 0.135 }, border = { 0.492, 0.571, 0.64 }, rim = { 0.015, 0.023, 0.03 },
        grain = { 1, 1, 1, 0 }, light = { 0.923, 0.964, 1 }, plate = { 0.237, 0.292, 0.34 },
        text = { 0.922, 0.953, 0.98 }, dim = { 0.741, 0.824, 0.894 }, faint = { 0.543, 0.635, 0.711 }, btn = { 0.934, 0.969, 1 } },
    MOCHA = { name = "Glass: Mocha", style = "GLASS", accent = "GOLD",
        bg = { 0.135, 0.11, 0.09 }, border = { 0.64, 0.556, 0.492 }, rim = { 0.03, 0.022, 0.015 },
        grain = { 1, 1, 1, 0 }, light = { 1, 0.956, 0.923 }, plate = { 0.34, 0.282, 0.237 },
        text = { 0.98, 0.948, 0.922 }, dim = { 0.894, 0.82, 0.729 }, faint = { 0.711, 0.631, 0.528 }, btn = { 1, 0.963, 0.934 } },
    VOID = { name = "Glass: Umbra (black and purple)", style = "GLASS", accent = "ORCHID",
        bg = { 0.06, 0.045, 0.068 }, border = { 0.546, 0.237, 0.64 }, rim = { 0.013, 0.008, 0.015 },
        grain = { 1, 1, 1, 0 }, light = { 0.951, 0.79, 1 }, plate = { 0.153, 0.119, 0.17 },
        text = { 0.958, 0.908, 0.98 }, dim = { 0.848, 0.745, 0.894 }, faint = { 0.661, 0.548, 0.711 }, btn = { 0.958, 0.82, 1 } },
    -- 14.0 (ideas 126-130, 222, 224-227): elements, moods, races, factions, more zones and dungeons
    HOLYLIGHT = { name = "Glass: Holy Light (white gold)", style = "GLASS", accent = "GOLD",
        bg = { 0.13, 0.115, 0.07 }, border = { 0.82, 0.72, 0.46 }, rim = { 0.033, 0.029, 0.018 },
        grain = { 1, 1, 1, 0 }, light = { 1, 0.91, 0.7 }, plate = { 0.338, 0.299, 0.182 },
        text = { 0.953, 0.946, 0.926 }, dim = { 0.791, 0.763, 0.699 }, faint = { 0.62, 0.589, 0.516 }, btn = { 1, 0.919, 0.73 } },
    NATURE = { name = "Glass: Nature (moss and bark)", style = "GLASS", accent = "OLIVE",
        bg = { 0.075, 0.085, 0.045 }, border = { 0.5, 0.54, 0.3 }, rim = { 0.019, 0.021, 0.011 },
        grain = { 1, 1, 1, 0 }, light = { 0.85, 0.86, 0.68 }, plate = { 0.195, 0.221, 0.117 },
        text = { 0.949, 0.953, 0.926 }, dim = { 0.75, 0.755, 0.694 }, faint = { 0.571, 0.576, 0.51 }, btn = { 0.865, 0.874, 0.712 } },
    E_FIRE = { name = "Glass: Fire (flame and soot)", style = "GLASS", accent = "EMBER",
        bg = { 0.12, 0.045, 0.03 }, border = { 0.74, 0.36, 0.2 }, rim = { 0.03, 0.011, 0.007 },
        grain = { 1, 1, 1, 0 }, light = { 0.975, 0.71, 0.61 }, plate = { 0.312, 0.117, 0.078 },
        text = { 0.953, 0.922, 0.909 }, dim = { 0.784, 0.699, 0.666 }, faint = { 0.612, 0.518, 0.482 }, btn = { 0.978, 0.739, 0.649 } },
    E_WATER = { name = "Glass: Water (clear spring)", style = "GLASS", accent = "AZURE",
        bg = { 0.03, 0.08, 0.14 }, border = { 0.3, 0.56, 0.8 }, rim = { 0.007, 0.02, 0.035 },
        grain = { 1, 1, 1, 0 }, light = { 0.68, 0.86, 1 }, plate = { 0.078, 0.208, 0.364 },
        text = { 0.915, 0.935, 0.953 }, dim = { 0.688, 0.745, 0.791 }, faint = { 0.506, 0.57, 0.62 }, btn = { 0.712, 0.874, 1 } },
    E_EARTH = { name = "Glass: Earth (clay and stone)", style = "GLASS", accent = "BRONZE",
        bg = { 0.1, 0.075, 0.055 }, border = { 0.58, 0.46, 0.36 }, rim = { 0.025, 0.019, 0.014 },
        grain = { 1, 1, 1, 0 }, light = { 0.91, 0.785, 0.655 }, plate = { 0.26, 0.195, 0.143 },
        text = { 0.953, 0.94, 0.93 }, dim = { 0.768, 0.729, 0.69 }, faint = { 0.591, 0.548, 0.503 }, btn = { 0.919, 0.806, 0.69 } },
    E_AIR = { name = "Glass: Air (open sky)", style = "GLASS", accent = "ICE",
        bg = { 0.07, 0.11, 0.15 }, border = { 0.5, 0.68, 0.84 }, rim = { 0.018, 0.028, 0.037 },
        grain = { 1, 1, 1, 0 }, light = { 0.86, 0.965, 1 }, plate = { 0.182, 0.286, 0.39 },
        text = { 0.929, 0.941, 0.953 }, dim = { 0.741, 0.775, 0.791 }, faint = { 0.568, 0.605, 0.62 }, btn = { 0.874, 0.969, 1 } },
    CALM = { name = "Glass: Calm (soft gray-blue)", style = "GLASS", accent = "FROST",
        bg = { 0.085, 0.095, 0.11 }, border = { 0.46, 0.52, 0.6 }, rim = { 0.021, 0.024, 0.028 },
        grain = { 1, 1, 1, 0 }, light = { 0.75, 0.89, 1 }, plate = { 0.221, 0.247, 0.286 },
        text = { 0.939, 0.945, 0.953 }, dim = { 0.719, 0.758, 0.791 }, faint = { 0.536, 0.583, 0.62 }, btn = { 0.775, 0.901, 1 } },
    BOLD = { name = "Glass: Bold (black and magenta)", style = "GLASS", accent = "MAGENTA",
        bg = { 0.02, 0.02, 0.03 }, border = { 0.8, 0.26, 0.68 }, rim = { 0.005, 0.005, 0.007 },
        grain = { 1, 1, 1, 0 }, light = { 1, 0.66, 0.93 }, plate = { 0.052, 0.052, 0.078 },
        text = { 0.953, 0.912, 0.944 }, dim = { 0.791, 0.681, 0.768 }, faint = { 0.62, 0.499, 0.595 }, btn = { 1, 0.694, 0.937 } },
    GNOME = { name = "Glass: Gnome (steel and tinker pink)", style = "GLASS", accent = "ROSE",
        bg = { 0.07, 0.075, 0.09 }, border = { 0.62, 0.42, 0.52 }, rim = { 0.018, 0.019, 0.022 },
        grain = { 1, 1, 1, 0 }, light = { 1, 0.74, 0.8 }, plate = { 0.182, 0.195, 0.234 },
        text = { 0.953, 0.933, 0.943 }, dim = { 0.791, 0.713, 0.734 }, faint = { 0.62, 0.531, 0.553 }, btn = { 1, 0.766, 0.82 } },
    FERALAS = { name = "Glass: Feralas (rain forest)", style = "GLASS", accent = "VERDANT",
        bg = { 0.03, 0.09, 0.06 }, border = { 0.3, 0.6, 0.42 }, rim = { 0.007, 0.022, 0.015 },
        grain = { 1, 1, 1, 0 }, light = { 0.725, 0.925, 0.725 }, plate = { 0.078, 0.234, 0.156 },
        text = { 0.923, 0.953, 0.935 }, dim = { 0.703, 0.771, 0.71 }, faint = { 0.523, 0.596, 0.527 }, btn = { 0.753, 0.932, 0.753 } },
    AZSHARA = { name = "Glass: Azshara (autumn coast)", style = "GLASS", accent = "CORAL",
        bg = { 0.11, 0.06, 0.04 }, border = { 0.7, 0.44, 0.3 }, rim = { 0.028, 0.015, 0.01 },
        grain = { 1, 1, 1, 0 }, light = { 1, 0.785, 0.725 }, plate = { 0.286, 0.156, 0.104 },
        text = { 0.953, 0.931, 0.918 }, dim = { 0.791, 0.723, 0.701 }, faint = { 0.62, 0.545, 0.522 }, btn = { 1, 0.806, 0.753 } },
    DUNMOROGH = { name = "Glass: Dun Morogh (snow and pine)", style = "GLASS", accent = "MINT",
        bg = { 0.095, 0.105, 0.115 }, border = { 0.74, 0.78, 0.8 }, rim = { 0.024, 0.026, 0.029 },
        grain = { 1, 1, 1, 0 }, light = { 0.68, 0.96, 0.86 }, plate = { 0.247, 0.273, 0.299 },
        text = { 0.948, 0.951, 0.953 }, dim = { 0.706, 0.78, 0.755 }, faint = { 0.517, 0.607, 0.576 }, btn = { 0.712, 0.964, 0.874 } },
    DUSTWALLOW = { name = "Glass: Dustwallow Marsh (murky swamp)", style = "GLASS", accent = "TEAL",
        bg = { 0.06, 0.07, 0.05 }, border = { 0.42, 0.48, 0.36 }, rim = { 0.015, 0.018, 0.013 },
        grain = { 1, 1, 1, 0 }, light = { 0.625, 0.93, 0.92 }, plate = { 0.156, 0.182, 0.13 },
        text = { 0.945, 0.953, 0.938 }, dim = { 0.691, 0.773, 0.762 }, faint = { 0.498, 0.598, 0.59 }, btn = { 0.663, 0.937, 0.928 } },
    BLACKFATHOM = { name = "Glass: Blackfathom Deeps (sunken temple)", style = "GLASS", accent = "INDIGO",
        bg = { 0.02, 0.04, 0.09 }, border = { 0.26, 0.36, 0.62 }, rim = { 0.005, 0.01, 0.022 },
        grain = { 1, 1, 1, 0 }, light = { 0.74, 0.72, 1 }, plate = { 0.052, 0.104, 0.234 },
        text = { 0.918, 0.928, 0.953 }, dim = { 0.705, 0.705, 0.791 }, faint = { 0.526, 0.523, 0.62 }, btn = { 0.766, 0.748, 1 } },
    WAILING = { name = "Glass: Wailing Caverns (glowing cave)", style = "GLASS", accent = "FEL",
        bg = { 0.04, 0.07, 0.07 }, border = { 0.36, 0.56, 0.4 }, rim = { 0.01, 0.018, 0.018 },
        grain = { 1, 1, 1, 0 }, light = { 0.81, 0.98, 0.63 }, plate = { 0.104, 0.182, 0.182 },
        text = { 0.931, 0.953, 0.936 }, dim = { 0.73, 0.785, 0.687 }, faint = { 0.553, 0.614, 0.497 }, btn = { 0.829, 0.982, 0.667 } },
    MARAUDON = { name = "Glass: Maraudon (crystal caves)", style = "GLASS", accent = "ORCHID",
        bg = { 0.09, 0.05, 0.09 }, border = { 0.6, 0.4, 0.56 }, rim = { 0.022, 0.013, 0.022 },
        grain = { 1, 1, 1, 0 }, light = { 0.935, 0.765, 1 }, plate = { 0.234, 0.13, 0.234 },
        text = { 0.953, 0.933, 0.949 }, dim = { 0.774, 0.719, 0.788 }, faint = { 0.599, 0.539, 0.619 }, btn = { 0.942, 0.788, 1 } },
    -- 14.0 (theme ideas 67 and 68): light themes, pale panels with dark lettering. The game's own windows and
    -- tooltips keep a dark panel made from the theme, as their words are the game's white and gold (LightPanels.lua).
    PORCELAIN = { name = "Glass: Porcelain (white glaze, cobalt)", style = "GLASS", accent = "MIDNIGHT",
        bg = { 0.925, 0.935, 0.95 }, border = { 0.36, 0.44, 0.62 }, rim = { 0.55, 0.6, 0.7 },
        grain = { 1, 1, 1, 0 }, light = { 1, 1, 1 }, plate = { 0.84, 0.86, 0.9 },
        text = { 0.07, 0.09, 0.15 }, dim = { 0.25, 0.29, 0.38 }, faint = { 0.38, 0.418, 0.494 }, btn = { 0.08, 0.1, 0.18 } },
    LINEN = { name = "Glass: Linen (warm white, bronze)", style = "GLASS", accent = "BRONZE",
        bg = { 0.95, 0.925, 0.88 }, border = { 0.55, 0.44, 0.3 }, rim = { 0.7, 0.62, 0.5 },
        grain = { 1, 1, 1, 0 }, light = { 1, 1, 0.97 }, plate = { 0.88, 0.85, 0.79 },
        text = { 0.14, 0.11, 0.07 }, dim = { 0.34, 0.29, 0.22 }, faint = { 0.454, 0.406, 0.331 }, btn = { 0.16, 0.12, 0.08 } },
    MORNINGMIST = { name = "Glass: Morning Mist (pale sea gray, teal)", style = "GLASS", accent = "TEAL",
        bg = { 0.88, 0.92, 0.91 }, border = { 0.33, 0.5, 0.49 }, rim = { 0.55, 0.66, 0.65 },
        grain = { 1, 1, 1, 0 }, light = { 1, 1, 1 }, plate = { 0.8, 0.85, 0.84 },
        text = { 0.06, 0.12, 0.12 }, dim = { 0.213, 0.31, 0.31 }, faint = { 0.335, 0.416, 0.416 }, btn = { 0.07, 0.14, 0.14 } },
    -- 14.0 (theme idea 68): light versions of two favourites, Frost and Midnight (lightOf: the dark one)
    FROSTLIGHT = { name = "Glass: Frost Light (hoarfrost morning, azure)", style = "GLASS", accent = "AZURE", lightOf = "FROSTED",
        bg = { 0.85, 0.92, 0.97 }, border = { 0.26, 0.47, 0.64 }, rim = { 0.5, 0.64, 0.76 },
        grain = { 1, 1, 1, 0 }, light = { 1, 1, 1 }, plate = { 0.76, 0.85, 0.92 },
        text = { 0.04, 0.09, 0.15 }, dim = { 0.19, 0.28, 0.38 }, faint = { 0.323, 0.408, 0.503 }, btn = { 0.05, 0.11, 0.19 } },
    MIDNIGHTLIGHT = { name = "Glass: Midnight Light (lavender dawn, violet)", style = "GLASS", accent = "VIOLET", lightOf = "MIDNIGHT", font = "TOMORROW",
        bg = { 0.9, 0.87, 0.97 }, border = { 0.44, 0.37, 0.64 }, rim = { 0.62, 0.57, 0.76 },
        grain = { 1, 1, 1, 0 }, light = { 1, 0.98, 1 }, plate = { 0.83, 0.79, 0.93 },
        text = { 0.08, 0.06, 0.16 }, dim = { 0.27, 0.22, 0.38 }, faint = { 0.409, 0.361, 0.517 }, btn = { 0.1, 0.07, 0.2 } },
    GCLASS   = { name = "Glass: your class color", style = "GLASS", accent = "CLASS" },      -- built at login

    WARM   = { name = "Fantasy: Warm (tavern leather)", accent = "GOLD",
               bg = { 0.075, 0.060, 0.045 }, border = { 0.42, 0.32, 0.17 }, rim = { 0.03, 0.025, 0.015 },
               grain = { 0.62, 0.47, 0.29, 0.13 }, light = { 1.00, 0.88, 0.62 }, plate = { 0.17, 0.13, 0.08 },
               text = { 0.90, 0.86, 0.76 }, dim = { 0.824, 0.75, 0.576 }, faint = { 0.66, 0.582, 0.417 }, btn = { 1.00, 0.88, 0.62 } },
    DARK   = { name = "Fantasy: Dark (obsidian)", accent = "ICE",
               bg = { 0.035, 0.035, 0.040 }, border = { 0.329, 0.329, 0.366 }, rim = { 0.00, 0.00, 0.00 },
               grain = { 0.50, 0.50, 0.56, 0.08 }, light = { 0.90, 0.92, 1.00 }, plate = { 0.10, 0.10, 0.115 },
               text = { 0.876, 0.876, 0.9 }, dim = { 0.754, 0.732, 0.717 }, faint = { 0.575, 0.548, 0.519 }, btn = { 0.92, 0.92, 0.95 } },
    FCONTRAST = { name = "Fantasy: High contrast", accent = "GOLD",                -- (12.0: for low vision; pure black, gold and white)
               bg = { 0, 0, 0 }, border = { 1.00, 0.82, 0.30 }, rim = { 0, 0, 0 },
               grain = { 0.62, 0.47, 0.29, 0.04 }, light = { 1, 1, 1 }, plate = { 0.24, 0.20, 0.12 },
               text = { 1, 1, 1 }, dim = { 0.95, 0.92, 0.84 }, faint = { 0.82, 0.78, 0.68 }, btn = { 1, 1, 1 } },
    COLD   = { name = "Fantasy: Cold (frost slate)", accent = "FROST",
               bg = { 0.045, 0.062, 0.085 }, border = { 0.36, 0.46, 0.58 }, rim = { 0.01, 0.02, 0.035 },
               grain = { 0.40, 0.55, 0.75, 0.12 }, light = { 0.75, 0.90, 1.00 }, plate = { 0.09, 0.13, 0.18 },
               text = { 0.86, 0.91, 0.96 }, dim = { 0.658, 0.771, 0.877 }, faint = { 0.466, 0.585, 0.703 }, btn = { 0.82, 0.92, 1.00 } },
    FOREST = { name = "Fantasy: Forest (moss and brass)", accent = "VERDANT",
               bg = { 0.045, 0.065, 0.045 }, border = { 0.38, 0.40, 0.20 }, rim = { 0.015, 0.025, 0.015 },
               grain = { 0.42, 0.58, 0.32, 0.12 }, light = { 0.85, 1.00, 0.70 }, plate = { 0.10, 0.14, 0.085 },
               text = { 0.88, 0.92, 0.80 }, dim = { 0.688, 0.806, 0.6 }, faint = { 0.492, 0.62, 0.424 }, btn = { 0.90, 0.96, 0.70 } },
    BLOOD  = { name = "Fantasy: Blood (crimson iron)", accent = "EMBER",
               bg = { 0.085, 0.040, 0.040 }, border = { 0.538, 0.257, 0.211 }, rim = { 0.03, 0.01, 0.01 },
               grain = { 0.70, 0.30, 0.26, 0.12 }, light = { 1.00, 0.70, 0.60 }, plate = { 0.18, 0.08, 0.075 },
               text = { 0.94, 0.86, 0.82 }, dim = { 0.853, 0.666, 0.607 }, faint = { 0.669, 0.454, 0.407 }, btn = { 1.00, 0.82, 0.72 } },
    ARCANE = { name = "Fantasy: Arcane (violet dusk)", accent = "ARCANE",
               bg = { 0.060, 0.045, 0.085 }, border = { 0.42, 0.34, 0.56 }, rim = { 0.02, 0.012, 0.035 },
               grain = { 0.52, 0.40, 0.78, 0.12 }, light = { 0.85, 0.75, 1.00 }, plate = { 0.13, 0.095, 0.185 },
               text = { 0.91, 0.87, 0.96 }, dim = { 0.78, 0.71, 0.88 }, faint = { 0.56, 0.49, 0.66 }, btn = { 0.92, 0.84, 1.00 } },
    SAND   = { name = "Fantasy: Sand (desert stone)", accent = "AMBER",
               bg = { 0.105, 0.090, 0.065 }, border = { 0.58, 0.48, 0.30 }, rim = { 0.04, 0.035, 0.02 },
               grain = { 0.80, 0.68, 0.44, 0.13 }, light = { 1.00, 0.93, 0.74 }, plate = { 0.23, 0.20, 0.14 },
               text = { 0.94, 0.90, 0.80 }, dim = { 0.859, 0.775, 0.599 }, faint = { 0.694, 0.604, 0.436 }, btn = { 1.00, 0.93, 0.74 } },
    FORGE  = { name = "Fantasy: Forge (ember and iron)", accent = "EMBER",
               bg = { 0.080, 0.045, 0.030 }, border = { 0.56, 0.30, 0.14 }, rim = { 0.03, 0.015, 0.01 },
               grain = { 0.78, 0.42, 0.20, 0.14 }, light = { 1.00, 0.80, 0.52 }, plate = { 0.19, 0.10, 0.06 },
               text = { 0.94, 0.86, 0.78 }, dim = { 0.853, 0.666, 0.537 }, faint = { 0.669, 0.488, 0.373 }, btn = { 1.00, 0.80, 0.52 } },
    ROYAL  = { name = "Fantasy: Royal (purple and gold)", accent = "GOLD",
               bg = { 0.060, 0.040, 0.085 }, border = { 0.50, 0.40, 0.22 }, rim = { 0.02, 0.012, 0.03 },
               grain = { 0.52, 0.38, 0.70, 0.12 }, light = { 1.00, 0.90, 0.66 }, plate = { 0.15, 0.10, 0.21 },
               text = { 0.92, 0.873, 0.919 }, dim = { 0.824, 0.75, 0.787 }, faint = { 0.66, 0.582, 0.604 }, btn = { 1.00, 0.90, 0.66 } },
    ABYSS  = { name = "Fantasy: Abyss (deep sea)", accent = "TEAL",
               bg = { 0.030, 0.060, 0.070 }, border = { 0.20, 0.42, 0.44 }, rim = { 0.01, 0.02, 0.025 },
               grain = { 0.30, 0.60, 0.62, 0.12 }, light = { 0.74, 1.00, 0.98 }, plate = { 0.07, 0.15, 0.17 },
               text = { 0.84, 0.94, 0.94 }, dim = { 0.611, 0.825, 0.822 }, faint = { 0.428, 0.639, 0.636 }, btn = { 0.74, 1.00, 0.98 } },
    FEL    = { name = "Fantasy: Fel (sickly green)", accent = "FEL",
               bg = { 0.045, 0.065, 0.030 }, border = { 0.34, 0.50, 0.16 }, rim = { 0.015, 0.025, 0.01 },
               grain = { 0.46, 0.70, 0.22, 0.13 }, light = { 0.84, 1.00, 0.56 }, plate = { 0.10, 0.16, 0.07 },
               text = { 0.88, 0.94, 0.80 }, dim = { 0.74, 0.84, 0.62 }, faint = { 0.54, 0.62, 0.44 }, btn = { 0.84, 1.00, 0.56 } },
    BONE   = { name = "Fantasy: Bone (ivory)", accent = "BONE",
               bg = { 0.090, 0.085, 0.075 }, border = { 0.62, 0.58, 0.48 }, rim = { 0.03, 0.03, 0.025 },
               grain = { 0.86, 0.82, 0.70, 0.10 }, light = { 1.00, 0.98, 0.90 }, plate = { 0.21, 0.20, 0.17 },
               text = { 0.94, 0.93, 0.88 }, dim = { 0.82, 0.80, 0.72 }, faint = { 0.62, 0.60, 0.54 }, btn = { 1.00, 0.98, 0.90 } },
    ONYX   = { name = "Fantasy: Onyx (black and red)", accent = "SCARLET",
               bg = { 0.030, 0.028, 0.030 }, border = { 0.627, 0.148, 0.16 }, rim = { 0.005, 0.005, 0.005 },
               grain = { 0.60, 0.14, 0.14, 0.12 }, light = { 1.00, 0.62, 0.56 }, plate = { 0.13, 0.07, 0.07 },
               text = { 0.93, 0.872, 0.863 }, dim = { 0.822, 0.64, 0.625 }, faint = { 0.64, 0.438, 0.432 }, btn = { 1.00, 0.80, 0.76 } },
    DRAGON = { name = "Fantasy: Dragonfire (red and gold)", accent = "GOLD",
               bg = { 0.085, 0.03, 0.025 }, border = { 0.62, 0.4, 0.16 }, rim = { 0.03, 0.01, 0.008 },
               grain = { 0.8, 0.3, 0.18, 0.13 }, light = { 1, 0.84, 0.52 }, plate = { 0.21, 0.08, 0.06 },
               text = { 0.96, 0.88, 0.82 }, dim = { 0.877, 0.732, 0.594 }, faint = { 0.694, 0.548, 0.417 }, btn = { 1, 0.86, 0.58 } },
    MOON = { name = "Fantasy: Moonlit (silver night)", accent = "PLATINUM",
             bg = { 0.04, 0.05, 0.08 }, border = { 0.46, 0.5, 0.6 }, rim = { 0.012, 0.015, 0.03 },
             grain = { 0.6, 0.66, 0.84, 0.11 }, light = { 0.9, 0.94, 1 }, plate = { 0.1, 0.13, 0.2 },
             text = { 0.9, 0.92, 0.97 }, dim = { 0.734, 0.774, 0.87 }, faint = { 0.568, 0.608, 0.702 }, btn = { 0.9, 0.94, 1 } },
    VERDIGRIS = { name = "Fantasy: Verdigris (aged copper)", accent = "TEAL",
                  bg = { 0.045, 0.07, 0.06 }, border = { 0.42, 0.52, 0.4 }, rim = { 0.015, 0.025, 0.02 },
                  grain = { 0.4, 0.7, 0.6, 0.12 }, light = { 0.8, 1, 0.9 }, plate = { 0.11, 0.17, 0.15 },
                  text = { 0.873, 0.94, 0.892 }, dim = { 0.646, 0.825, 0.77 }, faint = { 0.462, 0.639, 0.602 }, btn = { 0.8, 1, 0.9 } },
    AUTUMN = { name = "Fantasy: Autumn (rust and amber)", accent = "AMBER",
               bg = { 0.085, 0.05, 0.025 }, border = { 0.58, 0.36, 0.16 }, rim = { 0.03, 0.018, 0.008 },
               grain = { 0.84, 0.5, 0.2, 0.13 }, light = { 1, 0.84, 0.56 }, plate = { 0.2, 0.12, 0.06 },
               text = { 0.95, 0.88, 0.78 }, dim = { 0.859, 0.722, 0.529 }, faint = { 0.677, 0.553, 0.385 }, btn = { 1, 0.84, 0.56 } },
    TWILIGHT = { name = "Fantasy: Twilight (violet and steel)", accent = "ORCHID",
                 bg = { 0.05, 0.04, 0.08 }, border = { 0.36, 0.44, 0.56 }, rim = { 0.015, 0.012, 0.03 },
                 grain = { 0.5, 0.44, 0.8, 0.12 }, light = { 0.88, 0.92, 1 }, plate = { 0.12, 0.1, 0.2 },
                 text = { 0.897, 0.892, 0.96 }, dim = { 0.756, 0.715, 0.877 }, faint = { 0.59, 0.538, 0.711 }, btn = { 0.92, 0.88, 1 } },
    PLAGUE = { name = "Fantasy: Plague (sallow yellow)", accent = "FEL",
               bg = { 0.07, 0.068, 0.03 }, border = { 0.52, 0.5, 0.2 }, rim = { 0.025, 0.025, 0.01 },
               grain = { 0.72, 0.7, 0.28, 0.12 }, light = { 0.98, 0.98, 0.62 }, plate = { 0.17, 0.16, 0.07 },
               text = { 0.93, 0.93, 0.82 }, dim = { 0.778, 0.819, 0.577 }, faint = { 0.603, 0.654, 0.413 }, btn = { 0.98, 0.98, 0.66 } },
    STEEL = { name = "Fantasy: Steel (cold iron)", accent = "FROST",
              bg = { 0.055, 0.06, 0.068 }, border = { 0.44, 0.48, 0.54 }, rim = { 0.018, 0.02, 0.024 },
              grain = { 0.7, 0.76, 0.84, 0.1 }, light = { 0.92, 0.96, 1 }, plate = { 0.14, 0.15, 0.17 },
              text = { 0.913, 0.926, 0.95 }, dim = { 0.729, 0.78, 0.842 }, faint = { 0.551, 0.61, 0.677 }, btn = { 0.92, 0.96, 1 } },
    SUNWELL = { name = "Fantasy: Sunwell (white gold)", accent = "GOLD",
                bg = { 0.1, 0.085, 0.05 }, border = { 0.78, 0.66, 0.36 }, rim = { 0.035, 0.03, 0.015 },
                grain = { 1, 0.9, 0.6, 0.11 }, light = { 1, 0.97, 0.82 }, plate = { 0.24, 0.2, 0.11 },
                text = { 0.98, 0.95, 0.86 }, dim = { 0.894, 0.82, 0.629 }, faint = { 0.711, 0.633, 0.451 }, btn = { 1, 0.96, 0.8 } },
    ROSEWOOD = { name = "Fantasy: Rosewood (dark red wood)", accent = "ROSE",
                 bg = { 0.075, 0.035, 0.04 }, border = { 0.52, 0.28, 0.3 }, rim = { 0.028, 0.012, 0.014 },
                 grain = { 0.7, 0.32, 0.36, 0.13 }, light = { 1, 0.8, 0.8 }, plate = { 0.18, 0.09, 0.1 },
                 text = { 0.95, 0.88, 0.88 }, dim = { 0.859, 0.674, 0.688 }, faint = { 0.677, 0.497, 0.515 }, btn = { 1, 0.82, 0.82 } },
    -- 10.0.0: fifteen more fantasy themes
    FROSTFIRE = { name = "Fantasy: Frostfire (ice and ember)", accent = "ICE",
        bg = { 0.028, 0.055, 0.085 }, border = { 0.6, 0.306, 0.159 }, rim = { 0.01, 0.019, 0.03 },
        grain = { 0.23, 0.496, 0.8, 0.12 }, light = { 1, 0.706, 0.559 }, plate = { 0.071, 0.131, 0.2 },
        text = { 0.833, 0.887, 0.95 }, dim = { 0.677, 0.7, 0.774 }, faint = { 0.515, 0.512, 0.569 }, btn = { 1, 0.72, 0.58 } },
    DREAM = { name = "Fantasy: Emerald Dream (deep green and gold)", accent = "EMERALD",
        bg = { 0.026, 0.085, 0.045 }, border = { 0.6, 0.507, 0.201 }, rim = { 0.009, 0.03, 0.016 },
        grain = { 0.2, 0.8, 0.4, 0.12 }, light = { 1, 0.907, 0.601 }, plate = { 0.064, 0.2, 0.109 },
        text = { 0.827, 0.95, 0.868 }, dim = { 0.674, 0.846, 0.667 }, faint = { 0.514, 0.658, 0.482 }, btn = { 1, 0.911, 0.62 } },
    SHADOW = { name = "Fantasy: Shadow (violet black)", accent = "ARCANE",
        bg = { 0.044, 0.026, 0.064 }, border = { 0.422, 0.285, 0.6 }, rim = { 0.015, 0.009, 0.022 },
        grain = { 0.528, 0.29, 0.8, 0.12 }, light = { 0.822, 0.685, 1 }, plate = { 0.104, 0.063, 0.15 },
        text = { 0.894, 0.845, 0.95 }, dim = { 0.742, 0.64, 0.866 }, faint = { 0.56, 0.462, 0.682 }, btn = { 0.83, 0.7, 1 } },
    TITAN = { name = "Fantasy: Titan (bronze and blue)", accent = "AZURE",
        bg = { 0.085, 0.06, 0.034 }, border = { 0.264, 0.432, 0.6 }, rim = { 0.03, 0.021, 0.012 },
        grain = { 0.8, 0.545, 0.29, 0.12 }, light = { 0.664, 0.832, 1 }, plate = { 0.2, 0.142, 0.084 },
        text = { 0.95, 0.898, 0.845 }, dim = { 0.85, 0.756, 0.662 }, faint = { 0.63, 0.544, 0.459 }, btn = { 0.68, 0.84, 1 } },
    LIGHTFORGED = { name = "Fantasy: Lightforged (gold and white)", accent = "GOLD",
        bg = { 0.106, 0.095, 0.05 }, border = { 0.6, 0.561, 0.369 }, rim = { 0.037, 0.034, 0.018 },
        grain = { 0.8, 0.71, 0.35, 0.12 }, light = { 1, 0.962, 0.769 }, plate = { 0.25, 0.225, 0.122 },
        text = { 0.95, 0.931, 0.857 }, dim = { 0.868, 0.817, 0.65 }, faint = { 0.685, 0.633, 0.467 }, btn = { 1, 0.963, 0.78 } },
    NETHER = { name = "Fantasy: Nether (magenta storm)", accent = "ORCHID",
        bg = { 0.085, 0.028, 0.085 }, border = { 0.552, 0.243, 0.6 }, rim = { 0.03, 0.01, 0.03 },
        grain = { 0.8, 0.23, 0.8, 0.12 }, light = { 0.952, 0.643, 1 }, plate = { 0.2, 0.071, 0.2 },
        text = { 0.95, 0.833, 0.95 }, dim = { 0.852, 0.627, 0.868 }, faint = { 0.666, 0.452, 0.685 }, btn = { 0.955, 0.66, 1 } },
    TUNDRA = { name = "Fantasy: Tundra (pale ice)", accent = "FROST",
        bg = { 0.066, 0.09, 0.102 }, border = { 0.411, 0.543, 0.6 }, rim = { 0.023, 0.032, 0.036 },
        grain = { 0.5, 0.7, 0.8, 0.12 }, light = { 0.811, 0.943, 1 }, plate = { 0.158, 0.213, 0.24 },
        text = { 0.888, 0.929, 0.95 }, dim = { 0.71, 0.809, 0.868 }, faint = { 0.525, 0.624, 0.685 }, btn = { 0.82, 0.946, 1 } },
    JUNGLE = { name = "Fantasy: Jungle (green and amber)", accent = "CHARTREUSE",
        bg = { 0.04, 0.085, 0.031 }, border = { 0.6, 0.432, 0.18 }, rim = { 0.014, 0.03, 0.011 },
        grain = { 0.35, 0.8, 0.26, 0.12 }, light = { 1, 0.832, 0.58 }, plate = { 0.098, 0.2, 0.078 },
        text = { 0.857, 0.95, 0.839 }, dim = { 0.722, 0.837, 0.609 }, faint = { 0.557, 0.646, 0.427 }, btn = { 1, 0.84, 0.6 } },
    MOLTEN = { name = "Fantasy: Molten (black and orange)", accent = "EMBER",
        bg = { 0.051, 0.037, 0.031 }, border = { 0.6, 0.267, 0.075 }, rim = { 0.018, 0.013, 0.011 },
        grain = { 0.8, 0.558, 0.47, 0.12 }, light = { 1, 0.667, 0.475 }, plate = { 0.12, 0.087, 0.075 },
        text = { 0.95, 0.9, 0.882 }, dim = { 0.862, 0.72, 0.667 }, faint = { 0.678, 0.53, 0.474 }, btn = { 1, 0.683, 0.5 } },
    TIDAL = { name = "Fantasy: Tidal (teal and coral)", accent = "TURQUOISE",
        bg = { 0.026, 0.081, 0.085 }, border = { 0.6, 0.314, 0.243 }, rim = { 0.009, 0.029, 0.03 },
        grain = { 0.2, 0.76, 0.8, 0.12 }, light = { 1, 0.714, 0.643 }, plate = { 0.064, 0.191, 0.2 },
        text = { 0.827, 0.942, 0.95 }, dim = { 0.674, 0.803, 0.802 }, faint = { 0.514, 0.61, 0.603 }, btn = { 1, 0.728, 0.66 } },
    WINE = { name = "Fantasy: Wine (burgundy and gold)", accent = "GOLD",
        bg = { 0.085, 0.026, 0.047 }, border = { 0.6, 0.499, 0.222 }, rim = { 0.03, 0.009, 0.017 },
        grain = { 0.8, 0.2, 0.42, 0.12 }, light = { 1, 0.899, 0.622 }, plate = { 0.2, 0.064, 0.114 },
        text = { 0.95, 0.827, 0.872 }, dim = { 0.868, 0.652, 0.673 }, faint = { 0.703, 0.499, 0.5 }, btn = { 1, 0.904, 0.64 } },
    ASHEN = { name = "Fantasy: Ashen (ash gray and scarlet)", accent = "SCARLET",
        bg = { 0.085, 0.08, 0.078 }, border = { 0.684, 0.133, 0.152 }, rim = { 0.03, 0.028, 0.027 },
        grain = { 0.8, 0.752, 0.728, 0.12 }, light = { 1, 0.517, 0.533 }, plate = { 0.2, 0.189, 0.184 },
        text = { 0.95, 0.91, 0.906 }, dim = { 0.866, 0.756, 0.751 }, faint = { 0.682, 0.552, 0.548 }, btn = { 1, 0.7, 0.71 } },
    OAK = { name = "Fantasy: Oak (pale wood)", accent = "BRONZE",
        bg = { 0.111, 0.076, 0.052 }, border = { 0.6, 0.424, 0.306 }, rim = { 0.039, 0.03, 0.019 },
        grain = { 0.8, 0.605, 0.35, 0.12 }, light = { 1, 0.892, 0.706 }, plate = { 0.26, 0.18, 0.127 },
        text = { 0.95, 0.91, 0.857 }, dim = { 0.868, 0.773, 0.638 }, faint = { 0.685, 0.59, 0.452 }, btn = { 1, 0.897, 0.72 } },
    STORMCALLER = { name = "Fantasy: Stormcaller (storm blue and lightning)", accent = "AZURE",
        bg = { 0.026, 0.045, 0.085 }, border = { 0.285, 0.516, 0.6 }, rim = { 0.009, 0.016, 0.03 },
        grain = { 0.2, 0.4, 0.8, 0.12 }, light = { 0.685, 0.916, 1 }, plate = { 0.064, 0.109, 0.2 },
        text = { 0.827, 0.868, 0.95 }, dim = { 0.629, 0.703, 0.85 }, faint = { 0.428, 0.496, 0.63 }, btn = { 0.7, 0.92, 1 } },
    STARLIGHT = { name = "Fantasy: Nightsilver (night purple and silver)", accent = "PLATINUM",
        bg = { 0.044, 0.028, 0.085 }, border = { 0.508, 0.529, 0.6 }, rim = { 0.015, 0.01, 0.03 },
        grain = { 0.382, 0.23, 0.8, 0.12 }, light = { 0.908, 0.929, 1 }, plate = { 0.105, 0.071, 0.2 },
        text = { 0.864, 0.833, 0.95 }, dim = { 0.713, 0.669, 0.861 }, faint = { 0.569, 0.528, 0.711 }, btn = { 0.912, 0.933, 1 } },
    -- 14.0 (ideas 126-130, 222, 224-227): elements, moods, races, factions, more zones and dungeons
    LIBRARY = { name = "Fantasy: Arcane Library (old books, violet ink)", accent = "ARCANE",
        bg = { 0.07, 0.05, 0.04 }, border = { 0.48, 0.36, 0.56 }, rim = { 0.018, 0.013, 0.01 },
        grain = { 0.672, 0.504, 0.784, 0.12 }, light = { 0.84, 0.74, 0.99 }, plate = { 0.182, 0.13, 0.104 },
        text = { 0.944, 0.931, 0.953 }, dim = { 0.745, 0.712, 0.788 }, faint = { 0.566, 0.531, 0.617 }, btn = { 0.856, 0.766, 0.991 } },
    COSY = { name = "Fantasy: Cosy (hearth and wool)", accent = "BLUSH",
        bg = { 0.09, 0.065, 0.06 }, border = { 0.56, 0.42, 0.4 }, rim = { 0.022, 0.016, 0.015 },
        grain = { 0.784, 0.588, 0.56, 0.12 }, light = { 1, 0.85, 0.895 }, plate = { 0.234, 0.169, 0.156 },
        text = { 0.953, 0.938, 0.936 }, dim = { 0.791, 0.744, 0.754 }, faint = { 0.62, 0.568, 0.581 }, btn = { 1, 0.865, 0.905 } },
    ALLIANCE = { name = "Fantasy: Alliance (blue and gold)", accent = "GOLD",
        bg = { 0.03, 0.055, 0.13 }, border = { 0.7, 0.58, 0.28 }, rim = { 0.007, 0.014, 0.033 },
        grain = { 0.98, 0.812, 0.392, 0.12 }, light = { 1, 0.91, 0.7 }, plate = { 0.078, 0.143, 0.338 },
        text = { 0.953, 0.943, 0.917 }, dim = { 0.791, 0.762, 0.694 }, faint = { 0.62, 0.588, 0.513 }, btn = { 1, 0.919, 0.73 } },
    HORDE = { name = "Fantasy: Horde (red and iron)", accent = "SCARLET",
        bg = { 0.1, 0.02, 0.02 }, border = { 0.5, 0.42, 0.4 }, rim = { 0.025, 0.005, 0.005 },
        grain = { 0.7, 0.588, 0.56, 0.12 }, light = { 0.99, 0.6, 0.61 }, plate = { 0.26, 0.052, 0.052 },
        text = { 0.953, 0.943, 0.941 }, dim = { 0.788, 0.683, 0.684 }, faint = { 0.617, 0.49, 0.492 }, btn = { 0.991, 0.64, 0.649 } },
    HUMAN = { name = "Fantasy: Human (Stormwind stone and blue)", accent = "AZURE",
        bg = { 0.075, 0.08, 0.095 }, border = { 0.56, 0.58, 0.62 }, rim = { 0.019, 0.02, 0.024 },
        grain = { 0.784, 0.812, 0.868, 0.12 }, light = { 0.68, 0.86, 1 }, plate = { 0.195, 0.208, 0.247 },
        text = { 0.947, 0.949, 0.953 }, dim = { 0.706, 0.753, 0.791 }, faint = { 0.516, 0.574, 0.62 }, btn = { 0.712, 0.874, 1 } },
    DWARF = { name = "Fantasy: Dwarf (cold stone and bronze)", accent = "BRONZE",
        bg = { 0.05, 0.06, 0.08 }, border = { 0.62, 0.44, 0.24 }, rim = { 0.013, 0.015, 0.02 },
        grain = { 0.868, 0.616, 0.336, 0.12 }, light = { 0.91, 0.785, 0.655 }, plate = { 0.13, 0.156, 0.208 },
        text = { 0.953, 0.935, 0.916 }, dim = { 0.768, 0.726, 0.682 }, faint = { 0.591, 0.546, 0.499 }, btn = { 0.919, 0.806, 0.69 } },
    ORC = { name = "Fantasy: Orc (red rock and war paint)", accent = "OLIVE",
        bg = { 0.09, 0.04, 0.03 }, border = { 0.56, 0.3, 0.2 }, rim = { 0.022, 0.01, 0.007 },
        grain = { 0.784, 0.42, 0.28, 0.12 }, light = { 0.85, 0.86, 0.68 }, plate = { 0.234, 0.104, 0.078 },
        text = { 0.953, 0.925, 0.914 }, dim = { 0.752, 0.739, 0.687 }, faint = { 0.572, 0.567, 0.506 }, btn = { 0.865, 0.874, 0.712 } },
    TROLL = { name = "Fantasy: Troll (island blue and voodoo)", accent = "ORCHID",
        bg = { 0.03, 0.065, 0.09 }, border = { 0.3, 0.5, 0.6 }, rim = { 0.007, 0.016, 0.022 },
        grain = { 0.42, 0.7, 0.84, 0.12 }, light = { 0.935, 0.765, 1 }, plate = { 0.078, 0.169, 0.234 },
        text = { 0.923, 0.943, 0.953 }, dim = { 0.757, 0.725, 0.791 }, faint = { 0.59, 0.542, 0.62 }, btn = { 0.942, 0.788, 1 } },
    TAUREN = { name = "Fantasy: Tauren (hide and turquoise)", accent = "TEAL",
        bg = { 0.1, 0.065, 0.035 }, border = { 0.3, 0.56, 0.54 }, rim = { 0.025, 0.016, 0.009 },
        grain = { 0.42, 0.784, 0.756, 0.12 }, light = { 0.625, 0.93, 0.92 }, plate = { 0.26, 0.169, 0.091 },
        text = { 0.925, 0.953, 0.951 }, dim = { 0.679, 0.773, 0.769 }, faint = { 0.492, 0.598, 0.594 }, btn = { 0.663, 0.937, 0.928 } },
    WESTFALL = { name = "Fantasy: Westfall (golden wheat)", accent = "GOLD",
        bg = { 0.11, 0.09, 0.04 }, border = { 0.74, 0.62, 0.3 }, rim = { 0.028, 0.022, 0.01 },
        grain = { 1, 0.868, 0.42, 0.12 }, light = { 1, 0.91, 0.7 }, plate = { 0.286, 0.234, 0.104 },
        text = { 0.953, 0.943, 0.917 }, dim = { 0.791, 0.762, 0.694 }, faint = { 0.62, 0.588, 0.513 }, btn = { 1, 0.919, 0.73 } },
    HINTERLANDS = { name = "Fantasy: The Hinterlands (highland pines)", accent = "MINT",
        bg = { 0.035, 0.07, 0.065 }, border = { 0.36, 0.56, 0.44 }, rim = { 0.009, 0.018, 0.016 },
        grain = { 0.504, 0.784, 0.616, 0.12 }, light = { 0.68, 0.96, 0.86 }, plate = { 0.091, 0.182, 0.169 },
        text = { 0.931, 0.953, 0.94 }, dim = { 0.697, 0.78, 0.748 }, faint = { 0.511, 0.607, 0.571 }, btn = { 0.712, 0.964, 0.874 } },
    DEADMINES = { name = "Fantasy: The Deadmines (ship timber and red sash)", accent = "CRIMSON",
        bg = { 0.075, 0.055, 0.04 }, border = { 0.5, 0.38, 0.26 }, rim = { 0.019, 0.014, 0.01 },
        grain = { 0.7, 0.532, 0.364, 0.12 }, light = { 1, 0.67, 0.69 }, plate = { 0.195, 0.143, 0.104 },
        text = { 0.953, 0.938, 0.924 }, dim = { 0.791, 0.698, 0.695 }, faint = { 0.62, 0.511, 0.512 }, btn = { 1, 0.703, 0.721 } },
    SCARLETMON = { name = "Fantasy: Scarlet Monastery (white stone and scarlet)", accent = "SCARLET",
        bg = { 0.072, 0.067, 0.064 }, border = { 0.74, 0.7, 0.66 }, rim = { 0.018, 0.017, 0.016 },
        grain = { 1, 0.98, 0.924, 0.12 }, light = { 0.99, 0.6, 0.61 }, plate = { 0.187, 0.174, 0.166 },
        text = { 0.953, 0.95, 0.946 }, dim = { 0.788, 0.687, 0.687 }, faint = { 0.617, 0.492, 0.494 }, btn = { 0.991, 0.64, 0.649 } },
    SCHOLOMANCE = { name = "Fantasy: Scholomance (dark school, ghost light)", accent = "MINT",
        bg = { 0.045, 0.045, 0.06 }, border = { 0.36, 0.46, 0.42 }, rim = { 0.011, 0.011, 0.015 },
        grain = { 0.504, 0.644, 0.588, 0.12 }, light = { 0.68, 0.96, 0.86 }, plate = { 0.117, 0.117, 0.156 },
        text = { 0.94, 0.953, 0.948 }, dim = { 0.702, 0.78, 0.752 }, faint = { 0.514, 0.607, 0.574 }, btn = { 0.712, 0.964, 0.874 } },
    STRATHOLME = { name = "Fantasy: Stratholme (burning city)", accent = "AMBER",
        bg = { 0.065, 0.04, 0.045 }, border = { 0.7, 0.4, 0.16 }, rim = { 0.016, 0.01, 0.011 },
        grain = { 0.98, 0.56, 0.224, 0.12 }, light = { 1, 0.87, 0.65 }, plate = { 0.169, 0.104, 0.117 },
        text = { 0.953, 0.927, 0.906 }, dim = { 0.791, 0.743, 0.675 }, faint = { 0.62, 0.571, 0.494 }, btn = { 1, 0.883, 0.685 } },
    ULDAMAN = { name = "Fantasy: Uldaman (titan vault)", accent = "FROST",
        bg = { 0.08, 0.07, 0.055 }, border = { 0.56, 0.5, 0.4 }, rim = { 0.02, 0.018, 0.014 },
        grain = { 0.784, 0.7, 0.56, 0.12 }, light = { 0.75, 0.89, 1 }, plate = { 0.208, 0.182, 0.143 },
        text = { 0.953, 0.947, 0.936 }, dim = { 0.727, 0.759, 0.781 }, faint = { 0.541, 0.583, 0.615 }, btn = { 0.775, 0.901, 1 } },
    GNOMEREGAN = { name = "Fantasy: Gnomeregan (brass and toxic green)", accent = "FEL",
        bg = { 0.06, 0.065, 0.05 }, border = { 0.62, 0.54, 0.28 }, rim = { 0.015, 0.016, 0.013 },
        grain = { 0.868, 0.756, 0.392, 0.12 }, light = { 0.81, 0.98, 0.63 }, plate = { 0.156, 0.169, 0.13 },
        text = { 0.953, 0.945, 0.92 }, dim = { 0.742, 0.781, 0.678 }, faint = { 0.56, 0.611, 0.492 }, btn = { 0.829, 0.982, 0.667 } },
    -- 14.0 (theme ideas 67 and 68): light Fantasy themes, ink on pale grounds (LightPanels.lua)
    PARCHMENT = { name = "Fantasy: Parchment (ink on vellum)", accent = "CRIMSON",
        bg = { 0.93, 0.88, 0.76 }, border = { 0.45, 0.33, 0.2 }, rim = { 0.55, 0.45, 0.32 },
        grain = { 0.55, 0.42, 0.25, 0.12 }, light = { 1, 0.97, 0.88 }, plate = { 0.85, 0.79, 0.65 },
        text = { 0.16, 0.11, 0.06 }, dim = { 0.338, 0.263, 0.169 }, faint = { 0.445, 0.374, 0.267 }, btn = { 0.2, 0.13, 0.06 } },
    BIRCHWOOD = { name = "Fantasy: Birchwood (pale wood, leaf green)", accent = "EMERALD",
        bg = { 0.88, 0.87, 0.8 }, border = { 0.38, 0.42, 0.28 }, rim = { 0.5, 0.5, 0.4 },
        grain = { 0.45, 0.42, 0.3, 0.12 }, light = { 1, 1, 0.92 }, plate = { 0.8, 0.79, 0.7 },
        text = { 0.1, 0.12, 0.07 }, dim = { 0.251, 0.277, 0.197 }, faint = { 0.359, 0.385, 0.299 }, btn = { 0.12, 0.15, 0.08 } },
    MARBLEHALL = { name = "Fantasy: Marble Hall (white stone, royal blue)", accent = "INDIGO",
        bg = { 0.89, 0.89, 0.9 }, border = { 0.42, 0.42, 0.48 }, rim = { 0.55, 0.55, 0.6 },
        grain = { 0.5, 0.5, 0.55, 0.12 }, light = { 1, 1, 1 }, plate = { 0.8, 0.8, 0.82 },
        text = { 0.08, 0.08, 0.12 }, dim = { 0.27, 0.27, 0.33 }, faint = { 0.384, 0.384, 0.439 }, btn = { 0.1, 0.1, 0.16 } },
    -- 14.0 (theme idea 68): the light version of a favourite, Warm (lightOf: the dark one)
    WARMLIGHT = { name = "Fantasy: Warm Daylight (sunlit tavern, gold)", accent = "GOLD", lightOf = "WARM", font = "STORYBOOK",
        bg = { 0.96, 0.89, 0.79 }, border = { 0.5, 0.35, 0.17 }, rim = { 0.62, 0.49, 0.33 },
        grain = { 0.6, 0.45, 0.25, 0.12 }, light = { 1, 0.95, 0.82 }, plate = { 0.89, 0.8, 0.66 },
        text = { 0.15, 0.1, 0.04 }, dim = { 0.35, 0.25, 0.13 }, faint = { 0.475, 0.378, 0.242 }, btn = { 0.18, 0.12, 0.05 } },
    CLASS  = { name = "Fantasy: Class (your class color)", accent = "CLASS" },      -- built from your class color at login
    -- Celestial (11.11, in place of Runic): a night sky deepening toward the top with a horizon glow
    -- at its foot, sparse stars and a faint Milky Way, one fine line round each panel, and on large
    -- windows one constellation and an orbit. Each was made from the Runic theme it replaces (the same accent).
    C_POLARIS = { name = "Celestial: Polaris (silver night, frost stars)", style = "CELESTIAL", accent = "FROST",
        bg = { 0.055, 0.057, 0.074 }, border = { 0.374, 0.399, 0.447 }, rim = { 0, 0, 0.01 },
        grain = { 1, 1, 1, 0 }, light = { 0.775, 0.901, 1 }, plate = { 0.153, 0.159, 0.201 },
        text = { 0.884, 0.903, 0.92 }, dim = { 0.702, 0.751, 0.789 }, faint = { 0.521, 0.575, 0.618 }, btn = { 0.775, 0.901, 1 } },
    C_ECLIPSE = { name = "Celestial: Eclipse (black sky, ember corona)", style = "CELESTIAL", accent = "EMBER",
        bg = { 0.036, 0.037, 0.055 }, border = { 0.352, 0.32, 0.338 }, rim = { 0, 0, 0.01 },
        grain = { 1, 1, 1, 0 }, light = { 0.978, 0.739, 0.649 }, plate = { 0.113, 0.117, 0.161 },
        text = { 0.917, 0.882, 0.872 }, dim = { 0.78, 0.688, 0.654 }, faint = { 0.607, 0.506, 0.467 }, btn = { 0.978, 0.739, 0.649 } },
    C_BLUEHOUR = { name = "Celestial: Blue Hour (slate sky, azure stars)", style = "CELESTIAL", accent = "AZURE",
        bg = { 0.041, 0.051, 0.074 }, border = { 0.326, 0.38, 0.447 }, rim = { 0, 0, 0.01 },
        grain = { 1, 1, 1, 0 }, light = { 0.712, 0.874, 1 }, plate = { 0.124, 0.146, 0.201 },
        text = { 0.872, 0.898, 0.92 }, dim = { 0.722, 0.743, 0.76 }, faint = { 0.518, 0.536, 0.55 }, btn = { 0.712, 0.874, 1 } },
    C_ZENITH = { name = "Celestial: Zenith (pale night, gold stars)", style = "CELESTIAL", accent = "GOLD",
        bg = { 0.074, 0.073, 0.085 }, border = { 0.463, 0.449, 0.435 }, rim = { 0, 0, 0.01 },
        grain = { 1, 1, 1, 0 }, light = { 1, 0.919, 0.73 }, plate = { 0.193, 0.193, 0.225 },
        text = { 0.92, 0.908, 0.882 }, dim = { 0.789, 0.758, 0.685 }, faint = { 0.618, 0.583, 0.502 }, btn = { 1, 0.919, 0.73 } },
    C_DESERT = { name = "Celestial: Desert Sky (warm dusk, amber stars)", style = "CELESTIAL", accent = "AMBER",
        bg = { 0.08, 0.05, 0.041 }, border = { 0.517, 0.325, 0.266 }, rim = { 0, 0, 0.01 },
        grain = { 1, 1, 1, 0 }, light = { 1, 0.883, 0.685 }, plate = { 0.222, 0.139, 0.114 },
        text = { 0.92, 0.891, 0.861 }, dim = { 0.789, 0.744, 0.668 }, faint = { 0.618, 0.567, 0.483 }, btn = { 1, 0.883, 0.685 } },
    C_MOON = { name = "Celestial: Moonlight (cool night, silver stars)", style = "CELESTIAL", accent = "PLATINUM",
        bg = { 0.052, 0.057, 0.085 }, border = { 0.39, 0.406, 0.473 }, rim = { 0, 0, 0.01 },
        grain = { 1, 1, 1, 0 }, light = { 0.928, 0.946, 0.973 }, plate = { 0.147, 0.159, 0.225 },
        text = { 0.904, 0.908, 0.916 }, dim = { 0.761, 0.768, 0.778 }, faint = { 0.587, 0.594, 0.606 }, btn = { 0.928, 0.946, 0.973 } },
    C_BLOODMOON = { name = "Celestial: Blood Moon (dark red sky, scarlet stars)", style = "CELESTIAL", accent = "SCARLET",
        bg = { 0.058, 0.029, 0.044 }, border = { 0.436, 0.296, 0.322 }, rim = { 0, 0, 0.01 },
        grain = { 1, 1, 1, 0 }, light = { 0.991, 0.64, 0.649 }, plate = { 0.16, 0.1, 0.138 },
        text = { 0.919, 0.861, 0.864 }, dim = { 0.786, 0.651, 0.654 }, faint = { 0.614, 0.464, 0.467 }, btn = { 0.991, 0.64, 0.649 } },
    C_AURORA = { name = "Celestial: Aurora (green night, mint lights)", style = "CELESTIAL", accent = "MINT",
        bg = { 0.03, 0.054, 0.058 }, border = { 0.295, 0.402, 0.381 }, rim = { 0, 0, 0.01 },
        grain = { 1, 1, 1, 0 }, light = { 0.712, 0.964, 0.874 }, plate = { 0.1, 0.153, 0.168 },
        text = { 0.873, 0.915, 0.901 }, dim = { 0.679, 0.775, 0.74 }, faint = { 0.494, 0.602, 0.564 }, btn = { 0.712, 0.964, 0.874 } },
    C_WINTER = { name = "Celestial: Winter Sky (ice blue, frost stars)", style = "CELESTIAL", accent = "FROST",
        bg = { 0.032, 0.059, 0.095 }, border = { 0.203, 0.379, 0.609 }, rim = { 0, 0, 0.01 },
        grain = { 1, 1, 1, 0 }, light = { 0.775, 0.901, 1 }, plate = { 0.087, 0.163, 0.262 },
        text = { 0.866, 0.893, 0.92 }, dim = { 0.702, 0.751, 0.789 }, faint = { 0.521, 0.575, 0.618 }, btn = { 0.775, 0.901, 1 } },
    C_COMET = { name = "Celestial: Comet (scorched sky, a fiery tail)", style = "CELESTIAL", accent = "EMBER",
        bg = { 0.058, 0.037, 0.044 }, border = { 0.413, 0.32, 0.307 }, rim = { 0, 0, 0.01 },
        grain = { 1, 1, 1, 0 }, light = { 0.978, 0.739, 0.649 }, plate = { 0.16, 0.117, 0.138 },
        text = { 0.917, 0.877, 0.864 }, dim = { 0.78, 0.688, 0.654 }, faint = { 0.607, 0.506, 0.467 }, btn = { 0.978, 0.739, 0.649 } },
    C_STARSTORM = { name = "Celestial: Starstorm (thunder gray, teal stars)", style = "CELESTIAL", accent = "TEAL",
        bg = { 0.041, 0.046, 0.074 }, border = { 0.318, 0.374, 0.435 }, rim = { 0, 0, 0.01 },
        grain = { 1, 1, 1, 0 }, light = { 0.663, 0.937, 0.928 }, plate = { 0.124, 0.136, 0.201 },
        text = { 0.866, 0.907, 0.91 }, dim = { 0.659, 0.765, 0.761 }, faint = { 0.473, 0.591, 0.587 }, btn = { 0.663, 0.937, 0.928 } },
    C_SOLSTICE = { name = "Celestial: Solstice (golden dusk, gold stars)", style = "CELESTIAL", accent = "GOLD",
        bg = { 0.083, 0.061, 0.027 }, border = { 0.57, 0.418, 0.19 }, rim = { 0, 0, 0.01 },
        grain = { 1, 1, 1, 0 }, light = { 1, 0.919, 0.73 }, plate = { 0.235, 0.173, 0.079 },
        text = { 0.92, 0.899, 0.86 }, dim = { 0.789, 0.758, 0.685 }, faint = { 0.618, 0.583, 0.502 }, btn = { 1, 0.919, 0.73 } },
    C_VOID = { name = "Celestial: Void (deep violet, void stars)", style = "CELESTIAL", accent = "VIOLET",
        bg = { 0.036, 0.026, 0.069 }, border = { 0.346, 0.31, 0.448 }, rim = { 0, 0, 0.01 },
        grain = { 1, 1, 1, 0 }, light = { 0.856, 0.793, 1 }, plate = { 0.113, 0.093, 0.191 },
        text = { 0.893, 0.881, 0.92 }, dim = { 0.734, 0.709, 0.789 }, faint = { 0.556, 0.529, 0.618 }, btn = { 0.856, 0.793, 1 } },
    C_GROVE = { name = "Celestial: Moonlit Grove (forest night, green stars)", style = "CELESTIAL", accent = "VERDANT",
        bg = { 0.036, 0.048, 0.047 }, border = { 0.317, 0.381, 0.331 }, rim = { 0, 0, 0.01 },
        grain = { 1, 1, 1, 0 }, light = { 0.753, 0.932, 0.753 }, plate = { 0.113, 0.14, 0.144 },
        text = { 0.881, 0.911, 0.882 }, dim = { 0.694, 0.763, 0.694 }, faint = { 0.511, 0.588, 0.511 }, btn = { 0.753, 0.933, 0.753 } },
    C_TIDES = { name = "Celestial: Tides (sea night, teal stars)", style = "CELESTIAL", accent = "TEAL",
        bg = { 0.019, 0.049, 0.075 }, border = { 0.138, 0.36, 0.554 }, rim = { 0, 0, 0.01 },
        grain = { 1, 1, 1, 0 }, light = { 0.663, 0.937, 0.928 }, plate = { 0.056, 0.146, 0.225 },
        text = { 0.849, 0.899, 0.91 }, dim = { 0.659, 0.765, 0.761 }, faint = { 0.473, 0.591, 0.587 }, btn = { 0.663, 0.937, 0.928 } },
    C_HARVEST = { name = "Celestial: Harvest Moon (brown dusk, amber stars)", style = "CELESTIAL", accent = "AMBER",
        bg = { 0.052, 0.046, 0.05 }, border = { 0.401, 0.366, 0.328 }, rim = { 0, 0, 0.01 },
        grain = { 1, 1, 1, 0 }, light = { 1, 0.883, 0.685 }, plate = { 0.147, 0.136, 0.151 },
        text = { 0.92, 0.901, 0.872 }, dim = { 0.789, 0.744, 0.668 }, faint = { 0.618, 0.567, 0.483 }, btn = { 1, 0.883, 0.685 } },
    C_DAWN = { name = "Celestial: Dawn (rose sky, coral stars)", style = "CELESTIAL", accent = "CORAL",
        bg = { 0.069, 0.048, 0.063 }, border = { 0.447, 0.362, 0.377 }, rim = { 0, 0, 0.01 },
        grain = { 1, 1, 1, 0 }, light = { 1, 0.806, 0.753 }, plate = { 0.183, 0.14, 0.178 },
        text = { 0.92, 0.887, 0.881 }, dim = { 0.789, 0.714, 0.694 }, faint = { 0.618, 0.534, 0.511 }, btn = { 1, 0.806, 0.753 } },
    C_DUSK = { name = "Celestial: Dusk (plum sky, orchid stars)", style = "CELESTIAL", accent = "ORCHID",
        bg = { 0.052, 0.037, 0.069 }, border = { 0.392, 0.328, 0.431 }, rim = { 0, 0, 0.01 },
        grain = { 1, 1, 1, 0 }, light = { 0.942, 0.788, 1 }, plate = { 0.147, 0.117, 0.191 },
        text = { 0.909, 0.883, 0.92 }, dim = { 0.766, 0.708, 0.789 }, faint = { 0.592, 0.527, 0.618 }, btn = { 0.942, 0.789, 1 } },
    C_STARLIGHT = { name = "Celestial: Starlight (night blue, silver stars)", style = "CELESTIAL", accent = "PLATINUM",
        bg = { 0.03, 0.035, 0.069 }, border = { 0.328, 0.345, 0.427 }, rim = { 0, 0, 0.01 },
        grain = { 1, 1, 1, 0 }, light = { 0.928, 0.946, 0.973 }, plate = { 0.1, 0.112, 0.191 },
        text = { 0.902, 0.906, 0.916 }, dim = { 0.761, 0.768, 0.778 }, faint = { 0.587, 0.594, 0.606 }, btn = { 0.928, 0.946, 0.973 } },
    C_REDPLANET = { name = "Celestial: Red Planet (dark sky, red stars)", style = "CELESTIAL", accent = "SCARLET",
        bg = { 0.047, 0.048, 0.066 }, border = { 0.384, 0.336, 0.369 }, rim = { 0, 0, 0.01 },
        grain = { 1, 1, 1, 0 }, light = { 0.991, 0.64, 0.649 }, plate = { 0.136, 0.14, 0.184 },
        text = { 0.919, 0.868, 0.872 }, dim = { 0.786, 0.651, 0.654 }, faint = { 0.614, 0.464, 0.467 }, btn = { 0.991, 0.64, 0.649 } },
    C_OPALINE = { name = "Celestial: Opaline (milky night, rose stars)", style = "CELESTIAL", accent = "ROSE",
        bg = { 0.052, 0.059, 0.08 }, border = { 0.401, 0.386, 0.434 }, rim = { 0, 0, 0.01 },
        grain = { 1, 1, 1, 0 }, light = { 1, 0.766, 0.82 }, plate = { 0.147, 0.163, 0.214 },
        text = { 0.917, 0.885, 0.896 }, dim = { 0.789, 0.699, 0.72 }, faint = { 0.618, 0.517, 0.54 }, btn = { 1, 0.766, 0.82 } },
    C_DEEPSPACE = { name = "Celestial: Deep Space (black, arcane stars)", style = "CELESTIAL", accent = "ARCANE",
        bg = { 0.022, 0.024, 0.041 }, border = { 0.329, 0.32, 0.395 }, rim = { 0, 0, 0.01 },
        grain = { 1, 1, 1, 0 }, light = { 0.856, 0.766, 0.991 }, plate = { 0.083, 0.089, 0.132 },
        text = { 0.895, 0.882, 0.919 }, dim = { 0.734, 0.699, 0.786 }, faint = { 0.556, 0.517, 0.614 }, btn = { 0.856, 0.766, 0.991 } },
    C_FELSKY = { name = "Celestial: Fel Sky (tainted night, fel stars)", style = "CELESTIAL", accent = "FEL",
        bg = { 0.03, 0.043, 0.041 }, border = { 0.313, 0.374, 0.302 }, rim = { 0, 0, 0.01 },
        grain = { 1, 1, 1, 0 }, light = { 0.829, 0.982, 0.667 }, plate = { 0.1, 0.129, 0.132 },
        text = { 0.891, 0.918, 0.869 }, dim = { 0.723, 0.782, 0.661 }, faint = { 0.544, 0.61, 0.475 }, btn = { 0.829, 0.982, 0.667 } },
    C_PEARLMOON = { name = "Celestial: Pearl Moon (pale night, ivory stars)", style = "CELESTIAL", accent = "BONE",
        bg = { 0.063, 0.062, 0.069 }, border = { 0.427, 0.423, 0.414 }, rim = { 0, 0, 0.01 },
        grain = { 1, 1, 1, 0 }, light = { 0.968, 0.951, 0.892 }, plate = { 0.17, 0.17, 0.191 },
        text = { 0.916, 0.913, 0.905 }, dim = { 0.777, 0.769, 0.748 }, faint = { 0.604, 0.596, 0.571 }, btn = { 0.969, 0.951, 0.892 } },
    C_SPIRIT = { name = "Celestial: Spirit Lights (ghostly night, mint stars)", style = "CELESTIAL", accent = "MINT",
        bg = { 0.027, 0.066, 0.082 }, border = { 0.184, 0.442, 0.553 }, rim = { 0, 0, 0.01 },
        grain = { 1, 1, 1, 0 }, light = { 0.712, 0.964, 0.874 }, plate = { 0.079, 0.188, 0.235 },
        text = { 0.858, 0.908, 0.903 }, dim = { 0.679, 0.775, 0.74 }, faint = { 0.494, 0.602, 0.564 }, btn = { 0.712, 0.964, 0.874 } },
    C_ARCANE = { name = "Celestial: Arcane Sky (violet night, arcane stars)", style = "CELESTIAL", accent = "ARCANE",
        bg = { 0.067, 0.026, 0.08 }, border = { 0.502, 0.198, 0.594 }, rim = { 0, 0, 0.01 },
        grain = { 1, 1, 1, 0 }, light = { 0.856, 0.766, 0.991 }, plate = { 0.194, 0.077, 0.23 },
        text = { 0.895, 0.865, 0.919 }, dim = { 0.734, 0.699, 0.786 }, faint = { 0.556, 0.517, 0.614 }, btn = { 0.856, 0.766, 0.991 } },
    C_NEBULA = { name = "Celestial: Crimson Nebula (wine night, crimson stars)", style = "CELESTIAL", accent = "CRIMSON",
        bg = { 0.058, 0.026, 0.052 }, border = { 0.417, 0.284, 0.342 }, rim = { 0, 0, 0.01 },
        grain = { 1, 1, 1, 0 }, light = { 1, 0.703, 0.721 }, plate = { 0.16, 0.093, 0.155 },
        text = { 0.92, 0.869, 0.877 }, dim = { 0.789, 0.674, 0.682 }, faint = { 0.618, 0.49, 0.498 }, btn = { 1, 0.703, 0.721 } },
    C_EMERALD = { name = "Celestial: Emerald Night (deep green, green stars)", style = "CELESTIAL", accent = "VERDANT",
        bg = { 0.02, 0.059, 0.033 }, border = { 0.171, 0.512, 0.285 }, rim = { 0, 0, 0.01 },
        grain = { 1, 1, 1, 0 }, light = { 0.753, 0.932, 0.753 }, plate = { 0.061, 0.184, 0.102 },
        text = { 0.863, 0.911, 0.871 }, dim = { 0.694, 0.763, 0.694 }, faint = { 0.511, 0.588, 0.511 }, btn = { 0.753, 0.933, 0.753 } },
    C_CRYSTAL = { name = "Celestial: Crystal Sky (clear night, frost stars)", style = "CELESTIAL", accent = "FROST",
        bg = { 0.035, 0.079, 0.086 }, border = { 0.231, 0.522, 0.567 }, rim = { 0, 0, 0.01 },
        grain = { 1, 1, 1, 0 }, light = { 0.775, 0.901, 1 }, plate = { 0.098, 0.22, 0.239 },
        text = { 0.869, 0.904, 0.92 }, dim = { 0.702, 0.751, 0.789 }, faint = { 0.521, 0.575, 0.618 }, btn = { 0.775, 0.901, 1 } },
    C_ASTROLABE = { name = "Celestial: Astrolabe (old brass, gold stars)", style = "CELESTIAL", accent = "GOLD",
        bg = { 0.027, 0.04, 0.071 }, border = { 0.218, 0.326, 0.577 }, rim = { 0, 0, 0.01 },
        grain = { 1, 1, 1, 0 }, light = { 1, 0.919, 0.73 }, plate = { 0.08, 0.119, 0.211 },
        text = { 0.897, 0.893, 0.884 }, dim = { 0.789, 0.758, 0.685 }, faint = { 0.618, 0.583, 0.502 }, btn = { 1, 0.919, 0.73 } },
    C_CONTRAST = { name = "Celestial: High contrast (black sky, white stars)", style = "CELESTIAL", accent = "GOLD",   -- (12.2: for low vision)
        bg = { 0, 0, 0 }, border = { 1, 1, 1 }, rim = { 0, 0, 0 },
        grain = { 1, 1, 1, 0 }, light = { 1, 1, 1 }, plate = { 0.22, 0.22, 0.22 },
        text = { 1, 1, 1 }, dim = { 0.92, 0.92, 0.92 }, faint = { 0.78, 0.78, 0.78 }, btn = { 1, 1, 1 } },
    -- 14.0 (theme overhaul, ideas 101-120): the zone and raid set
    MOONWELL = { name = "Glass: Moonwell (silver water)", style = "GLASS", accent = "ICE",
        bg = { 0.05, 0.085, 0.11 }, border = { 0.48, 0.62, 0.7 }, rim = { 0.013, 0.021, 0.028 },
        grain = { 1, 1, 1, 0 }, light = { 0.86, 0.965, 1 }, plate = { 0.13, 0.221, 0.286 },
        text = { 0.934, 0.946, 0.953 }, dim = { 0.744, 0.778, 0.791 }, faint = { 0.568, 0.606, 0.62 }, btn = { 0.874, 0.969, 1 } },
    ELWYNN = { name = "Glass: Elwynn Spring (meadow green)", style = "GLASS", accent = "EMERALD",
        bg = { 0.06, 0.11, 0.06 }, border = { 0.42, 0.62, 0.36 }, rim = { 0.015, 0.028, 0.015 },
        grain = { 1, 1, 1, 0 }, light = { 0.59, 0.9, 0.73 }, plate = { 0.156, 0.286, 0.156 },
        text = { 0.934, 0.953, 0.928 }, dim = { 0.679, 0.767, 0.709 }, faint = { 0.487, 0.59, 0.527 }, btn = { 0.631, 0.91, 0.757 } },
    WINTERSPRING = { name = "Glass: Winterspring (snow and lilac)", style = "GLASS", accent = "LAVENDER",
        bg = { 0.1, 0.11, 0.14 }, border = { 0.62, 0.64, 0.76 }, rim = { 0.025, 0.028, 0.035 },
        grain = { 1, 1, 1, 0 }, light = { 0.9, 0.86, 1 }, plate = { 0.26, 0.286, 0.364 },
        text = { 0.942, 0.944, 0.953 }, dim = { 0.759, 0.751, 0.791 }, faint = { 0.584, 0.573, 0.62 }, btn = { 0.91, 0.874, 1 } },
    RIVERGLADES = { name = "Glass: Riverglades (reeds and river)", style = "GLASS", accent = "TURQUOISE",
        bg = { 0.04, 0.09, 0.085 }, border = { 0.3, 0.56, 0.56 }, rim = { 0.01, 0.022, 0.021 },
        grain = { 1, 1, 1, 0 }, light = { 0.58, 0.86, 0.95 }, plate = { 0.104, 0.234, 0.221 },
        text = { 0.925, 0.953, 0.953 }, dim = { 0.67, 0.757, 0.779 }, faint = { 0.48, 0.578, 0.605 }, btn = { 0.622, 0.874, 0.955 } },
    ZEPHRAS = { name = "Glass: Zephras Isle (sea breeze)", style = "GLASS", accent = "MIDNIGHT",
        bg = { 0.05, 0.075, 0.13 }, border = { 0.4, 0.5, 0.72 }, rim = { 0.013, 0.019, 0.033 },
        grain = { 1, 1, 1, 0 }, light = { 0.68, 0.73, 0.98 }, plate = { 0.13, 0.195, 0.338 },
        text = { 0.926, 0.935, 0.953 }, dim = { 0.695, 0.713, 0.786 }, faint = { 0.511, 0.53, 0.614 }, btn = { 0.712, 0.757, 0.982 } },
    DRAGONSCALE = { name = "Fantasy: Dragonscale (black scales, crimson)", accent = "CRIMSON",
        bg = { 0.045, 0.03, 0.035 }, border = { 0.58, 0.24, 0.26 }, rim = { 0.011, 0.007, 0.009 },
        grain = { 0.812, 0.336, 0.364, 0.12 }, light = { 1, 0.67, 0.69 }, plate = { 0.117, 0.078, 0.091 },
        text = { 0.953, 0.918, 0.92 }, dim = { 0.791, 0.687, 0.693 }, faint = { 0.62, 0.504, 0.511 }, btn = { 1, 0.703, 0.721 } },
    IRONFORGE = { name = "Fantasy: Ironforge (forge stone and amber)", accent = "AMBER",
        bg = { 0.07, 0.07, 0.075 }, border = { 0.5, 0.44, 0.34 }, rim = { 0.018, 0.018, 0.019 },
        grain = { 0.7, 0.616, 0.476, 0.12 }, light = { 1, 0.87, 0.65 }, plate = { 0.182, 0.182, 0.195 },
        text = { 0.953, 0.946, 0.934 }, dim = { 0.791, 0.755, 0.694 }, faint = { 0.62, 0.577, 0.505 }, btn = { 1, 0.883, 0.685 } },
    TANARIS = { name = "Fantasy: Tanaris Dunes (sun-baked sand)", accent = "PEACH",
        bg = { 0.11, 0.08, 0.05 }, border = { 0.66, 0.5, 0.32 }, rim = { 0.028, 0.02, 0.013 },
        grain = { 0.924, 0.7, 0.448, 0.12 }, light = { 1, 0.865, 0.78 }, plate = { 0.286, 0.208, 0.13 },
        text = { 0.953, 0.938, 0.922 }, dim = { 0.791, 0.748, 0.716 }, faint = { 0.62, 0.572, 0.539 }, btn = { 1, 0.879, 0.802 } },
    UNGORO = { name = "Fantasy: Un'Goro Crater (lush crater)", accent = "CHARTREUSE",
        bg = { 0.05, 0.075, 0.04 }, border = { 0.46, 0.5, 0.24 }, rim = { 0.013, 0.019, 0.01 },
        grain = { 0.644, 0.7, 0.336, 0.12 }, light = { 0.9, 0.975, 0.63 }, plate = { 0.13, 0.195, 0.104 },
        text = { 0.948, 0.953, 0.922 }, dim = { 0.763, 0.785, 0.68 }, faint = { 0.587, 0.612, 0.494 }, btn = { 0.91, 0.978, 0.667 } },
    STRANGLETHORN = { name = "Fantasy: Stranglethorn (deep jungle)", accent = "EMERALD",
        bg = { 0.03, 0.07, 0.05 }, border = { 0.3, 0.48, 0.32 }, rim = { 0.007, 0.018, 0.013 },
        grain = { 0.42, 0.672, 0.448, 0.12 }, light = { 0.59, 0.9, 0.73 }, plate = { 0.078, 0.182, 0.13 },
        text = { 0.93, 0.953, 0.933 }, dim = { 0.676, 0.767, 0.712 }, faint = { 0.485, 0.59, 0.529 }, btn = { 0.631, 0.91, 0.757 } },
    BLACKROCK = { name = "Fantasy: Blackrock (black rock and lava)", accent = "EMBER",
        bg = { 0.04, 0.035, 0.035 }, border = { 0.52, 0.3, 0.2 }, rim = { 0.01, 0.009, 0.009 },
        grain = { 0.728, 0.42, 0.28, 0.12 }, light = { 0.975, 0.71, 0.61 }, plate = { 0.104, 0.091, 0.091 },
        text = { 0.953, 0.928, 0.916 }, dim = { 0.785, 0.704, 0.671 }, faint = { 0.612, 0.521, 0.485 }, btn = { 0.978, 0.739, 0.649 } },
    ZULGURUB = { name = "Fantasy: Zul'Gurub (jungle stone and teal)", accent = "TURQUOISE",
        bg = { 0.06, 0.06, 0.045 }, border = { 0.36, 0.52, 0.46 }, rim = { 0.015, 0.015, 0.011 },
        grain = { 0.504, 0.728, 0.644, 0.12 }, light = { 0.58, 0.86, 0.95 }, plate = { 0.156, 0.156, 0.117 },
        text = { 0.935, 0.953, 0.946 }, dim = { 0.677, 0.757, 0.774 }, faint = { 0.485, 0.578, 0.601 }, btn = { 0.622, 0.874, 0.955 } },
    AHNQIRAJ = { name = "Fantasy: Ahn'Qiraj (gold sand and indigo)", accent = "INDIGO",
        bg = { 0.09, 0.075, 0.045 }, border = { 0.62, 0.52, 0.3 }, rim = { 0.022, 0.019, 0.011 },
        grain = { 0.868, 0.728, 0.42, 0.12 }, light = { 0.74, 0.72, 1 }, plate = { 0.234, 0.195, 0.117 },
        text = { 0.953, 0.943, 0.922 }, dim = { 0.729, 0.717, 0.769 }, faint = { 0.542, 0.531, 0.605 }, btn = { 0.766, 0.748, 1 } },
    MOLTENCORE = { name = "Fantasy: Molten Core (magma)", accent = "SCARLET",
        bg = { 0.07, 0.03, 0.02 }, border = { 0.66, 0.3, 0.12 }, rim = { 0.018, 0.007, 0.005 },
        grain = { 0.924, 0.42, 0.168, 0.12 }, light = { 0.99, 0.6, 0.61 }, plate = { 0.182, 0.078, 0.052 },
        text = { 0.953, 0.92, 0.904 }, dim = { 0.789, 0.672, 0.663 }, faint = { 0.617, 0.484, 0.479 }, btn = { 0.991, 0.64, 0.649 } },
    ONYXIA = { name = "Fantasy: Onyxia's Lair (black dragon, violet)", accent = "LAVENDER",
        bg = { 0.035, 0.03, 0.045 }, border = { 0.4, 0.32, 0.5 }, rim = { 0.009, 0.007, 0.011 },
        grain = { 0.56, 0.448, 0.7, 0.12 }, light = { 0.9, 0.86, 1 }, plate = { 0.091, 0.078, 0.117 },
        text = { 0.941, 0.931, 0.953 }, dim = { 0.758, 0.742, 0.791 }, faint = { 0.584, 0.567, 0.62 }, btn = { 0.91, 0.874, 1 } },
    C_NAXX = { name = "Celestial: Naxxramas (frozen necropolis)", style = "CELESTIAL", accent = "ICE",
        bg = { 0.035, 0.045, 0.07 }, border = { 0.34, 0.42, 0.52 }, rim = { 0.009, 0.011, 0.018 },
        grain = { 1, 1, 1, 0 }, light = { 0.86, 0.965, 1 }, plate = { 0.091, 0.117, 0.182 },
        text = { 0.932, 0.941, 0.953 }, dim = { 0.743, 0.774, 0.791 }, faint = { 0.567, 0.603, 0.62 }, btn = { 0.874, 0.969, 1 } },
    C_HYJAL = { name = "Celestial: Hyjal Summit (world tree night)", style = "CELESTIAL", accent = "VERDANT",
        bg = { 0.035, 0.045, 0.07 }, border = { 0.32, 0.42, 0.5 }, rim = { 0.009, 0.011, 0.018 },
        grain = { 1, 1, 1, 0 }, light = { 0.725, 0.925, 0.725 }, plate = { 0.091, 0.117, 0.182 },
        text = { 0.931, 0.943, 0.953 }, dim = { 0.709, 0.766, 0.725 }, faint = { 0.526, 0.592, 0.537 }, btn = { 0.753, 0.932, 0.753 } },
    C_SHENDRALAS = { name = "Celestial: Shen'dralas (highborne violet)", style = "CELESTIAL", accent = "MAGENTA",
        bg = { 0.05, 0.03, 0.07 }, border = { 0.42, 0.3, 0.48 }, rim = { 0.013, 0.007, 0.018 },
        grain = { 1, 1, 1, 0 }, light = { 1, 0.66, 0.93 }, plate = { 0.13, 0.078, 0.182 },
        text = { 0.945, 0.93, 0.953 }, dim = { 0.785, 0.693, 0.774 }, faint = { 0.616, 0.506, 0.599 }, btn = { 1, 0.694, 0.937 } },
    C_FELWOOD = { name = "Celestial: Felwood (tainted woods)", style = "CELESTIAL", accent = "OLIVE",
        bg = { 0.035, 0.045, 0.03 }, border = { 0.36, 0.42, 0.28 }, rim = { 0.009, 0.011, 0.007 },
        grain = { 1, 1, 1, 0 }, light = { 0.85, 0.86, 0.68 }, plate = { 0.091, 0.117, 0.078 },
        text = { 0.944, 0.953, 0.933 }, dim = { 0.749, 0.757, 0.7 }, faint = { 0.57, 0.578, 0.514 }, btn = { 0.865, 0.874, 0.712 } },
    C_ASHENVALE = { name = "Celestial: Ashenvale (violet forest)", style = "CELESTIAL", accent = "BLUSH",
        bg = { 0.045, 0.035, 0.06 }, border = { 0.36, 0.32, 0.46 }, rim = { 0.011, 0.009, 0.015 },
        grain = { 1, 1, 1, 0 }, light = { 1, 0.85, 0.895 }, plate = { 0.117, 0.091, 0.156 },
        text = { 0.94, 0.935, 0.953 }, dim = { 0.782, 0.742, 0.766 }, faint = { 0.613, 0.566, 0.588 }, btn = { 1, 0.865, 0.905 } },
    -- 14.0 (roadmap 38, ideas 121-125): the seasonal themes (season = the holiday; on by date with seasonalThemes)
    S_LOVE = { name = "Glass: Love is in the Air (rose and plum)", season = "LOVE", style = "GLASS", accent = "BLUSH",
        bg = { 0.11, 0.05, 0.08 }, border = { 0.66, 0.38, 0.5 }, rim = { 0.028, 0.013, 0.02 },
        grain = { 1, 1, 1, 0 }, light = { 1, 0.85, 0.895 }, plate = { 0.286, 0.13, 0.208 },
        text = { 0.953, 0.928, 0.938 }, dim = { 0.791, 0.737, 0.755 }, faint = { 0.62, 0.563, 0.581 }, btn = { 1, 0.865, 0.905 } },
    S_DARKMOON = { name = "Glass: Darkmoon Faire (purple tents, teal lights)", season = "DARKMOON", style = "GLASS", accent = "TURQUOISE",
        bg = { 0.08, 0.04, 0.11 }, border = { 0.52, 0.32, 0.64 }, rim = { 0.02, 0.01, 0.028 },
        grain = { 1, 1, 1, 0 }, light = { 0.58, 0.86, 0.95 }, plate = { 0.208, 0.104, 0.286 },
        text = { 0.942, 0.923, 0.953 }, dim = { 0.682, 0.736, 0.779 }, faint = { 0.488, 0.563, 0.605 }, btn = { 0.622, 0.874, 0.955 } },
    S_HALLOW = { name = "Fantasy: Hallow's End (pumpkin and night)", season = "HALLOW", accent = "EMBER",
        bg = { 0.05, 0.035, 0.06 }, border = { 0.62, 0.34, 0.12 }, rim = { 0.013, 0.009, 0.015 },
        grain = { 0.868, 0.476, 0.168, 0.12 }, light = { 0.975, 0.71, 0.61 }, plate = { 0.13, 0.091, 0.156 },
        text = { 0.953, 0.926, 0.905 }, dim = { 0.785, 0.702, 0.664 }, faint = { 0.612, 0.52, 0.479 }, btn = { 0.978, 0.739, 0.649 } },
    S_WINTERVEIL = { name = "Fantasy: Winter Veil (pine green and red)", season = "WINTERVEIL", accent = "ICE",
        bg = { 0.03, 0.07, 0.045 }, border = { 0.62, 0.2, 0.2 }, rim = { 0.007, 0.018, 0.011 },
        grain = { 0.868, 0.28, 0.28, 0.12 }, light = { 0.86, 0.965, 1 }, plate = { 0.078, 0.182, 0.117 },
        text = { 0.953, 0.912, 0.912 }, dim = { 0.757, 0.754, 0.762 }, faint = { 0.578, 0.589, 0.6 }, btn = { 0.874, 0.969, 1 } },
    S_BREWFEST = { name = "Fantasy: Brewfest (barrel wood and ale)", season = "BREWFEST", accent = "AMBER",
        bg = { 0.09, 0.06, 0.035 }, border = { 0.56, 0.4, 0.22 }, rim = { 0.022, 0.015, 0.009 },
        grain = { 0.784, 0.56, 0.308, 0.12 }, light = { 1, 0.87, 0.65 }, plate = { 0.234, 0.156, 0.091 },
        text = { 0.953, 0.936, 0.917 }, dim = { 0.791, 0.748, 0.682 }, faint = { 0.62, 0.572, 0.497 }, btn = { 1, 0.883, 0.685 } },
    C_LUNAR = { name = "Celestial: Lunar Festival (red sky, lantern gold)", season = "LUNAR", style = "CELESTIAL", accent = "GOLD",
        bg = { 0.07, 0.03, 0.035 }, border = { 0.5, 0.28, 0.24 }, rim = { 0.018, 0.007, 0.009 },
        grain = { 1, 1, 1, 0 }, light = { 1, 0.91, 0.7 }, plate = { 0.182, 0.078, 0.091 },
        text = { 0.953, 0.927, 0.922 }, dim = { 0.791, 0.751, 0.697 }, faint = { 0.62, 0.58, 0.515 }, btn = { 1, 0.919, 0.73 } },
    C_MIDSUMMER = { name = "Celestial: Midsummer (warm night, bonfire)", season = "MIDSUMMER", style = "CELESTIAL", accent = "PEACH",
        bg = { 0.06, 0.045, 0.03 }, border = { 0.46, 0.36, 0.26 }, rim = { 0.015, 0.011, 0.007 },
        grain = { 1, 1, 1, 0 }, light = { 1, 0.865, 0.78 }, plate = { 0.156, 0.117, 0.078 },
        text = { 0.953, 0.94, 0.927 }, dim = { 0.791, 0.749, 0.72 }, faint = { 0.62, 0.573, 0.541 }, btn = { 1, 0.879, 0.802 } },
    -- (15.0, idea 120) the seasons of the year (season = the season; on by date with yearSeasonThemes, ns.YEAR_SEASONS)
    Y_WINTER = { name = "Glass: First Snow (snowfield white, pine green)", season = "WINTER", yearSeason = true, style = "GLASS", accent = "EMERALD",
        bg = { 0.94, 0.955, 0.96 }, border = { 0.3, 0.46, 0.42 }, rim = { 0.55, 0.65, 0.62 },
        grain = { 1, 1, 1, 0 }, light = { 1, 1, 1 }, plate = { 0.85, 0.885, 0.89 },
        text = { 0.05, 0.11, 0.1 }, dim = { 0.21, 0.3, 0.28 }, faint = { 0.35, 0.44, 0.42 }, btn = { 0.06, 0.13, 0.11 } },
    Y_SPRING = { name = "Fantasy: Budding Grove (spring moss and blossom)", season = "SPRING", yearSeason = true, accent = "BLUSH",
        bg = { 0.05, 0.075, 0.045 }, border = { 0.44, 0.56, 0.34 }, rim = { 0.013, 0.019, 0.011 },
        grain = { 0.616, 0.784, 0.476, 0.12 }, light = { 1, 0.85, 0.895 }, plate = { 0.13, 0.195, 0.117 },
        text = { 0.94, 0.953, 0.93 }, dim = { 0.78, 0.8, 0.74 }, faint = { 0.6, 0.63, 0.56 }, btn = { 1, 0.865, 0.905 } },
    Y_SUMMER = { name = "Celestial: Short Night (summer, deep teal sky)", season = "SUMMER", yearSeason = true, style = "CELESTIAL", accent = "AMBER",
        bg = { 0.02, 0.06, 0.07 }, border = { 0.28, 0.46, 0.5 }, rim = { 0.005, 0.015, 0.018 },
        grain = { 1, 1, 1, 0 }, light = { 1, 0.91, 0.7 }, plate = { 0.052, 0.156, 0.182 },
        text = { 0.93, 0.95, 0.953 }, dim = { 0.76, 0.78, 0.72 }, faint = { 0.58, 0.6, 0.53 }, btn = { 1, 0.919, 0.73 } },
    Y_AUTUMN = { name = "Glass: Leaf Fall (russet and gold)", season = "AUTUMN", yearSeason = true, style = "GLASS", accent = "AMBER",
        bg = { 0.1, 0.055, 0.035 }, border = { 0.62, 0.38, 0.22 }, rim = { 0.025, 0.014, 0.009 },
        grain = { 1, 1, 1, 0 }, light = { 1, 0.87, 0.65 }, plate = { 0.26, 0.143, 0.091 },
        text = { 0.953, 0.93, 0.91 }, dim = { 0.79, 0.74, 0.68 }, faint = { 0.62, 0.57, 0.5 }, btn = { 1, 0.883, 0.685 } },
    -- 14.0 (ideas 126-130, 222, 224-227): elements, moods, races, factions, more zones and dungeons
    C_CAMPFIRE = { name = "Celestial: Campfire Sky (cosy embers)", style = "CELESTIAL", accent = "EMBER",
        bg = { 0.065, 0.04, 0.035 }, border = { 0.5, 0.32, 0.24 }, rim = { 0.016, 0.01, 0.009 },
        grain = { 1, 1, 1, 0 }, light = { 0.975, 0.71, 0.61 }, plate = { 0.169, 0.104, 0.091 },
        text = { 0.953, 0.931, 0.922 }, dim = { 0.784, 0.704, 0.673 }, faint = { 0.612, 0.521, 0.486 }, btn = { 0.978, 0.739, 0.649 } },
    C_NIGHTELF = { name = "Celestial: Night Elf (Teldrassil moonlight)", style = "CELESTIAL", accent = "VIOLET",
        bg = { 0.04, 0.035, 0.085 }, border = { 0.4, 0.36, 0.62 }, rim = { 0.01, 0.009, 0.021 },
        grain = { 1, 1, 1, 0 }, light = { 0.84, 0.77, 1 }, plate = { 0.104, 0.091, 0.221 },
        text = { 0.932, 0.928, 0.953 }, dim = { 0.738, 0.718, 0.791 }, faint = { 0.562, 0.539, 0.62 }, btn = { 0.856, 0.793, 1 } },
    C_UNDEAD = { name = "Celestial: Undead (Tirisfal gloom)", style = "CELESTIAL", accent = "ORCHID",
        bg = { 0.045, 0.055, 0.045 }, border = { 0.4, 0.46, 0.4 }, rim = { 0.011, 0.014, 0.011 },
        grain = { 1, 1, 1, 0 }, light = { 0.935, 0.765, 1 }, plate = { 0.117, 0.143, 0.117 },
        text = { 0.945, 0.953, 0.945 }, dim = { 0.77, 0.731, 0.786 }, faint = { 0.597, 0.545, 0.618 }, btn = { 0.942, 0.788, 1 } },
    C_SKYBORNE = { name = "Celestial: Skyborne (high winds, sun gold)", style = "CELESTIAL", accent = "AMBER",
        bg = { 0.04, 0.075, 0.11 }, border = { 0.36, 0.56, 0.7 }, rim = { 0.01, 0.019, 0.028 },
        grain = { 1, 1, 1, 0 }, light = { 1, 0.87, 0.65 }, plate = { 0.104, 0.195, 0.286 },
        text = { 0.924, 0.941, 0.953 }, dim = { 0.774, 0.751, 0.701 }, faint = { 0.611, 0.575, 0.509 }, btn = { 1, 0.883, 0.685 } },
    C_DUSKWOOD = { name = "Celestial: Duskwood (haunted woods)", style = "CELESTIAL", accent = "INDIGO",
        bg = { 0.03, 0.035, 0.055 }, border = { 0.3, 0.34, 0.5 }, rim = { 0.007, 0.009, 0.014 },
        grain = { 1, 1, 1, 0 }, light = { 0.74, 0.72, 1 }, plate = { 0.078, 0.091, 0.143 },
        text = { 0.929, 0.934, 0.953 }, dim = { 0.711, 0.708, 0.791 }, faint = { 0.53, 0.525, 0.62 }, btn = { 0.766, 0.748, 1 } },
    C_DARKSHORE = { name = "Celestial: Darkshore (misty shore)", style = "CELESTIAL", accent = "TURQUOISE",
        bg = { 0.03, 0.05, 0.075 }, border = { 0.32, 0.46, 0.5 }, rim = { 0.007, 0.013, 0.019 },
        grain = { 1, 1, 1, 0 }, light = { 0.58, 0.86, 0.95 }, plate = { 0.078, 0.13, 0.195 },
        text = { 0.931, 0.948, 0.953 }, dim = { 0.671, 0.752, 0.778 }, faint = { 0.48, 0.574, 0.604 }, btn = { 0.622, 0.874, 0.955 } },
    C_MOONGLADE = { name = "Celestial: Moonglade (druids' rest)", style = "CELESTIAL", accent = "MINT",
        bg = { 0.03, 0.065, 0.05 }, border = { 0.3, 0.5, 0.42 }, rim = { 0.007, 0.016, 0.013 },
        grain = { 1, 1, 1, 0 }, light = { 0.68, 0.96, 0.86 }, plate = { 0.078, 0.169, 0.13 },
        text = { 0.929, 0.953, 0.943 }, dim = { 0.695, 0.78, 0.749 }, faint = { 0.511, 0.607, 0.573 }, btn = { 0.712, 0.964, 0.874 } },
    C_BLASTED = { name = "Celestial: Blasted Lands (red waste, fel portal)", style = "CELESTIAL", accent = "FEL",
        bg = { 0.085, 0.035, 0.03 }, border = { 0.56, 0.3, 0.24 }, rim = { 0.021, 0.009, 0.007 },
        grain = { 1, 1, 1, 0 }, light = { 0.81, 0.98, 0.63 }, plate = { 0.221, 0.091, 0.078 },
        text = { 0.953, 0.925, 0.918 }, dim = { 0.742, 0.77, 0.677 }, faint = { 0.56, 0.605, 0.491 }, btn = { 0.829, 0.982, 0.667 } },
    C_SHADOWFANG = { name = "Celestial: Shadowfang Keep (moonlit keep)", style = "CELESTIAL", accent = "BONE",
        bg = { 0.04, 0.04, 0.05 }, border = { 0.4, 0.42, 0.5 }, rim = { 0.01, 0.01, 0.013 },
        grain = { 1, 1, 1, 0 }, light = { 0.965, 0.945, 0.88 }, plate = { 0.104, 0.104, 0.13 },
        text = { 0.941, 0.943, 0.953 }, dim = { 0.775, 0.771, 0.76 }, faint = { 0.605, 0.6, 0.582 }, btn = { 0.969, 0.951, 0.892 } },
    -- 14.0 (theme ideas 67 and 68): light Celestial themes, a day sky (LightPanels.lua)
    C_DAYBREAK = { name = "Celestial: Daybreak (pale dawn sky, rose sun)", style = "CELESTIAL", accent = "CORAL",
        bg = { 0.95, 0.89, 0.87 }, border = { 0.6, 0.4, 0.42 }, rim = { 0.7, 0.55, 0.56 },
        grain = { 1, 1, 1, 0 }, light = { 1, 0.86, 0.8 }, plate = { 0.88, 0.8, 0.79 },
        text = { 0.15, 0.08, 0.1 }, dim = { 0.36, 0.25, 0.28 }, faint = { 0.482, 0.367, 0.386 }, btn = { 0.18, 0.09, 0.11 } },
    C_DAYMOON = { name = "Celestial: Day Moon (pale blue sky, lilac moon)", style = "CELESTIAL", accent = "VIOLET",
        bg = { 0.86, 0.9, 0.96 }, border = { 0.38, 0.46, 0.62 }, rim = { 0.55, 0.6, 0.72 },
        grain = { 1, 1, 1, 0 }, light = { 0.92, 0.9, 1 }, plate = { 0.77, 0.82, 0.9 },
        text = { 0.06, 0.09, 0.16 }, dim = { 0.24, 0.29, 0.38 }, faint = { 0.349, 0.394, 0.483 }, btn = { 0.08, 0.1, 0.2 } },
    CCLASS = { name = "Celestial: your class color", style = "CELESTIAL", accent = "CLASS" },      -- built from your class color at login
}
-- Lettering styles. body / title are files in Media (left out = the game's own face).
-- wide = the face also has Cyrillic, so it is used for every language except Chinese, Japanese, Korean;
-- without it the face is Latin-only and other languages fall back to the game's fonts.
ns.fontStyles = {
    GLASS     = { name = "Modern",         face = "Exo 2",                body = "Exo2-Medium.ttf", title = "Exo2-SemiBold.ttf", wide = true },
    -- (12.1) made to be read easily: for low vision, and with weighted, distinct letters for dyslexia
    READABLE  = { name = "Readable",       face = "Atkinson Hyperlegible", body = "AtkinsonHyperlegible-Regular.ttf", title = "AtkinsonHyperlegible-Bold.ttf" },
    DYSLEXIC  = { name = "Dyslexia-friendly", face = "OpenDyslexic",      body = "OpenDyslexic-Regular.ttf", title = "OpenDyslexic-Bold.ttf" },
    TITILLIUM = { name = "Sharp",          face = "Titillium Web",        body = "TitilliumWeb-Regular.ttf", title = "TitilliumWeb-SemiBold.ttf" },
    RAJDHANI  = { name = "Squared",        face = "Rajdhani",             body = "Rajdhani-Medium.ttf", title = "Rajdhani-SemiBold.ttf" },
    PLAY      = { name = "Rounded",        face = "Play",                 body = "Play-Regular.ttf", title = "Play-Bold.ttf" },
    CLEAN     = { name = "Condensed",      face = "Fira Sans Condensed",  body = "FiraSansCondensed-SemiBold.ttf", flags = "OUTLINE", wide = true },
    ELEGANT   = { name = "Fantasy titles", face = "Marcellus",            title = "Marcellus-Regular.ttf" },
    STORYBOOK = { name = "Storybook",      face = "Almendra",             body = "AlegreyaSans-Medium.ttf", title = "Almendra-Bold.ttf" },
    RUNIC     = { name = "Engraved",          face = "Metamorphous",         body = "AlegreyaSans-Medium.ttf", title = "Metamorphous-Regular.ttf" },
    BARLOW    = { name = "Clean",          face = "Barlow",               body = "Barlow-Medium.ttf", title = "Barlow-SemiBold.ttf" },
    CHAKRA    = { name = "Tech",           face = "Chakra Petch",         body = "ChakraPetch-Medium.ttf", title = "ChakraPetch-SemiBold.ttf" },
    MONO      = { name = "Terminal",       face = "Share Tech Mono",      body = "ShareTechMono-Regular.ttf", title = "ShareTechMono-Regular.ttf" },
    SCHOLAR   = { name = "Scholar",        face = "Philosopher",          body = "Philosopher-Regular.ttf", title = "Philosopher-Bold.ttf", wide = true },
    SLAB      = { name = "Slab",           face = "Kelly Slab",           body = "KellySlab-Regular.ttf", title = "KellySlab-Regular.ttf", wide = true },
    CAUDEX    = { name = "Manuscript",     face = "Caudex",               body = "Caudex-Regular.ttf", title = "Caudex-Bold.ttf" },
    UNCIAL    = { name = "Celtic",         face = "Uncial Antiqua",       body = "AlegreyaSans-Medium.ttf", title = "UncialAntiqua-Regular.ttf" },
    PIRATA    = { name = "Gothic",         face = "Pirata One",           body = "AlegreyaSans-Medium.ttf", title = "PirataOne-Regular.ttf" },
    FONDA     = { name = "Calligraphy",    face = "Fondamento",           body = "AlegreyaSans-Medium.ttf", title = "Fondamento-Regular.ttf" },
    POSTER    = { name = "Poster",         face = "Staatliches",          body = "Barlow-Medium.ttf", title = "Staatliches-Regular.ttf" },
    -- 10.0.0: fifteen more
    SAIRA     = { name = "Narrow",         face = "Saira Condensed",      body = "SairaCondensed-Medium.ttf", title = "SairaCondensed-SemiBold.ttf" },
    TOMORROW  = { name = "Future",         face = "Tomorrow",             body = "Tomorrow-Medium.ttf", title = "Tomorrow-SemiBold.ttf" },
    BAI       = { name = "Soft",           face = "Bai Jamjuree",         body = "BaiJamjuree-Medium.ttf", title = "BaiJamjuree-SemiBold.ttf" },
    QUANTICO  = { name = "Military",       face = "Quantico",             body = "Quantico-Regular.ttf", title = "Quantico-Bold.ttf" },
    ELECTRO   = { name = "Circuit",        face = "Electrolize",          body = "Electrolize-Regular.ttf", title = "Electrolize-Regular.ttf" },
    ALDRICH   = { name = "Blocky",         face = "Aldrich",              body = "Aldrich-Regular.ttf", title = "Aldrich-Regular.ttf" },
    RUSSO     = { name = "Heavy titles",   face = "Russo One",            body = "Barlow-Medium.ttf", title = "RussoOne-Regular.ttf" },
    AUDIO     = { name = "Arcade",         face = "Audiowide",            body = "Barlow-Medium.ttf", title = "Audiowide-Regular.ttf" },
    IMPERIAL  = { name = "Imperial",       face = "Cinzel Decorative",    body = "AlegreyaSans-Medium.ttf", title = "CinzelDecorative-Bold.ttf" },
    CHRONICLE = { name = "Chronicle",      face = "Spectral",             body = "Spectral-Medium.ttf", title = "Spectral-SemiBold.ttf", wide = true },
    ROMAN     = { name = "Roman",          face = "Forum",                body = "Forum-Regular.ttf", title = "Forum-Regular.ttf", wide = true },
    MEDIEVAL  = { name = "Medieval",       face = "MedievalSharp",        body = "AlegreyaSans-Medium.ttf", title = "MedievalSharp-Regular.ttf" },
    ILLUMINED = { name = "Illuminated",    face = "Eagle Lake",           body = "AlegreyaSans-Medium.ttf", title = "EagleLake-Regular.ttf" },
    WARBAND   = { name = "Warband",        face = "New Rocker",           body = "AlegreyaSans-Medium.ttf", title = "NewRocker-Regular.ttf" },
    KNIGHTLY  = { name = "Knightly",       face = "Lancelot",             body = "AlegreyaSans-Medium.ttf", title = "Lancelot-Regular.ttf" },
    CLASSIC   = { name = "Game fonts",     face = "the game's own" },
}
-- (16.0.1) Russian stand-ins: a style whose own faces have no Cyrillic borrows the nearest bundled face that has
-- it (a modern sans for the sans and tech styles, a book serif for Manuscript), so it keeps its character rather
-- than turning into the game's font. Fantasy heading faces still give way to the game's own Cyrillic heading face.
for _, k in ipairs({ "TITILLIUM", "RAJDHANI", "BARLOW", "CHAKRA", "SAIRA", "TOMORROW", "BAI", "QUANTICO", "ELECTRO",
                     "ALDRICH", "RUSSO", "AUDIO", "POSTER" }) do
    local st = ns.fontStyles[k]
    if st then st.ruBody, st.ruTitle = "Exo2-Medium.ttf", (k == "RUSSO" and "RussoOne-Regular.ttf") or "Exo2-SemiBold.ttf" end
end
ns.fontStyles.CAUDEX.ruBody, ns.fontStyles.CAUDEX.ruTitle = "Spectral-Medium.ttf", "Spectral-SemiBold.ttf"
ns.fontOrder = { "GLASS", "BARLOW", "TITILLIUM", "RAJDHANI", "CHAKRA", "PLAY", "CLEAN", "MONO", "SLAB",
                 "SAIRA", "TOMORROW", "BAI", "QUANTICO", "ELECTRO", "ALDRICH", "RUSSO", "AUDIO",
                 "ELEGANT", "SCHOLAR", "CAUDEX", "STORYBOOK", "FONDA", "UNCIAL", "PIRATA", "RUNIC", "POSTER",
                 "IMPERIAL", "CHRONICLE", "ROMAN", "MEDIEVAL", "ILLUMINED", "WARBAND", "KNIGHTLY", "READABLE", "DYSLEXIC", "CLASSIC" }

ns.themeOrder = { "SMOKE", "FROSTED", "MIDNIGHT", "AURORA", "BLUSH", "EMERALD", "OCEAN", "SUNSET", "CRIMSON", "ORCHID", "GILDED",
                  "GLACIER", "LAGOON", "HONEY", "STORM", "CORALREEF", "NEBULA",
                  "SAPPHIRE", "RUBY", "TOPAZ", "PEARL", "OBSIDIAN", "MINTLEAF", "LAVENDER", "COPPER",
                  "BLOSSOM", "LIME", "INDIGO", "STEELBLUE", "MOCHA", "VOID",
                  "GRAPHITE", "NOIR", "CONTRAST", "MOONWELL", "ELWYNN", "WINTERSPRING", "RIVERGLADES", "ZEPHRAS", "S_LOVE", "S_DARKMOON", "HOLYLIGHT", "NATURE", "E_FIRE", "E_WATER", "E_EARTH", "E_AIR", "CALM", "BOLD", "GNOME", "FERALAS", "AZSHARA", "DUNMOROGH", "DUSTWALLOW", "BLACKFATHOM", "WAILING", "MARAUDON", "PORCELAIN", "LINEN", "MORNINGMIST", "FROSTLIGHT", "MIDNIGHTLIGHT", "Y_WINTER", "Y_AUTUMN",
                  "GCLASS",
                  "WARM", "DARK", "COLD", "FOREST", "BLOOD", "ARCANE", "SAND", "FORGE", "ROYAL", "ABYSS", "FEL", "BONE", "ONYX", "FCONTRAST",
                  "DRAGON", "MOON", "VERDIGRIS", "AUTUMN", "TWILIGHT", "PLAGUE", "STEEL", "SUNWELL", "ROSEWOOD",
                  "FROSTFIRE", "DREAM", "SHADOW", "TITAN", "LIGHTFORGED", "NETHER", "TUNDRA", "JUNGLE",
                  "MOLTEN", "TIDAL", "WINE", "ASHEN", "OAK", "STORMCALLER", "STARLIGHT", "DRAGONSCALE", "IRONFORGE", "TANARIS", "UNGORO", "STRANGLETHORN", "BLACKROCK", "ZULGURUB", "AHNQIRAJ", "MOLTENCORE", "ONYXIA", "S_HALLOW", "S_WINTERVEIL", "S_BREWFEST", "LIBRARY", "COSY", "ALLIANCE", "HORDE", "HUMAN", "DWARF", "ORC", "TROLL", "TAUREN", "WESTFALL", "HINTERLANDS", "DEADMINES", "SCARLETMON", "SCHOLOMANCE", "STRATHOLME", "ULDAMAN", "GNOMEREGAN", "PARCHMENT", "BIRCHWOOD", "MARBLEHALL", "WARMLIGHT", "Y_SPRING",
                  "CLASS",
                  "C_POLARIS", "C_ECLIPSE", "C_BLUEHOUR", "C_ZENITH", "C_DESERT", "C_MOON", "C_BLOODMOON",
                  "C_AURORA", "C_WINTER", "C_COMET", "C_STARSTORM", "C_SOLSTICE", "C_VOID", "C_GROVE",
                  "C_TIDES", "C_HARVEST", "C_DAWN", "C_DUSK", "C_STARLIGHT", "C_REDPLANET",
                  "C_OPALINE", "C_DEEPSPACE", "C_FELSKY",
                  "C_PEARLMOON", "C_SPIRIT", "C_ARCANE", "C_NEBULA", "C_EMERALD",
                  "C_CRYSTAL", "C_ASTROLABE", "C_CONTRAST", "C_NAXX", "C_HYJAL", "C_SHENDRALAS", "C_FELWOOD", "C_ASHENVALE", "C_LUNAR", "C_MIDSUMMER", "C_CAMPFIRE", "C_NIGHTELF", "C_UNDEAD", "C_SKYBORNE", "C_DUSKWOOD", "C_DARKSHORE", "C_MOONGLADE", "C_BLASTED", "C_SHADOWFANG", "C_DAYBREAK", "C_DAYMOON", "Y_SUMMER",
                  "CCLASS" }
ns.colors = {}

-- A theme derived from the player's class color: dark panels tinted with it, rims in a muted version of it.
local function ClassTheme()
    local r, g, b = 0.78, 0.61, 0.43
    local class = ns.ThemeClassToken and ns.ThemeClassToken() or select(2, UnitClass("player"))     -- (15.0, idea 122: any class's color)
    local cr, cg, cb = ns:ClassRGB(class)
    if cr then r, g, b = cr, cg, cb end
    return {
        bg = { r * 0.07 + 0.02, g * 0.07 + 0.02, b * 0.07 + 0.02 },
        border = { r * 0.55 + 0.05, g * 0.55 + 0.05, b * 0.55 + 0.05 },
        rim = { r * 0.02, g * 0.02, b * 0.02 },
        grain = { r * 0.6 + 0.15, g * 0.6 + 0.15, b * 0.6 + 0.15, 0.12 },
        light = { r * 0.5 + 0.5, g * 0.5 + 0.5, b * 0.5 + 0.5 },
        plate = { r * 0.14 + 0.04, g * 0.14 + 0.04, b * 0.14 + 0.04 },
        text = { 0.92, 0.90, 0.86 }, dim = { 0.78, 0.76, 0.72 }, faint = { 0.56, 0.54, 0.50 },
        btn = { r * 0.4 + 0.6, g * 0.4 + 0.6, b * 0.4 + 0.6 },
    }
end

-- The Celestial family's class theme: a night sky, its stars and lines in your class color.
local function CelestialClassTheme()
    local r, g, b = 0.6, 0.7, 1
    local class = ns.ThemeClassToken and ns.ThemeClassToken() or select(2, UnitClass("player"))     -- (15.0, idea 122)
    local cr, cg, cb = ns:ClassRGB(class)
    if cr then r, g, b = cr, cg, cb end
    return { style = "CELESTIAL",
        bg = { r * 0.05 + 0.018, g * 0.05 + 0.022, b * 0.05 + 0.05 }, border = { r * 0.35 + 0.3, g * 0.35 + 0.3, b * 0.35 + 0.34 },
        rim = { 0, 0, 0.01 }, grain = { 1, 1, 1, 0 }, light = { r * 0.5 + 0.5, g * 0.5 + 0.5, b * 0.5 + 0.5 },
        plate = { r * 0.08 + 0.06, g * 0.08 + 0.065, b * 0.08 + 0.11 },
        text = { 0.92, 0.93, 0.96 }, dim = { 0.74, 0.76, 0.82 }, faint = { 0.52, 0.54, 0.6 }, btn = { r * 0.4 + 0.6, g * 0.4 + 0.6, b * 0.4 + 0.6 } }
end
-- Runic themes (11.8 to 11.10) and the Celestial theme that took each one's place in 11.11.
ns.RUNIC_TO_CELESTIAL = { R_GRANITE = "C_POLARIS", R_BASALT = "C_ECLIPSE", R_SLATE = "C_BLUEHOUR", R_MARBLE = "C_ZENITH", R_SANDSTONE = "C_DESERT", R_MOONSTONE = "C_MOON", R_BLOODSTONE = "C_BLOODMOON", R_JADE = "C_AURORA", R_FROST = "C_WINTER", R_EMBER = "C_COMET", R_STORM = "C_STARSTORM", R_SUN = "C_SOLSTICE", R_VOID = "C_VOID", R_THORN = "C_GROVE", R_TIDE = "C_TIDES", R_EARTH = "C_HARVEST", R_SKY = "C_BLUEHOUR", R_DAWN = "C_DAWN", R_DUSK = "C_DUSK", R_STAR = "C_STARLIGHT", R_IRON = "C_REDPLANET", R_GOLD = "C_HARVEST", R_SILVER = "C_MOON", R_COPPER = "C_DAWN", R_AMBER = "C_DESERT", R_OPAL = "C_OPALINE", R_OBSIDIAN = "C_DEEPSPACE", R_FEL = "C_FELSKY", R_ASH = "C_COMET", R_BONE = "C_PEARLMOON", R_SPIRIT = "C_SPIRIT", R_ARCANE = "C_ARCANE", R_RUBY = "C_NEBULA", R_SAPPHIRE = "C_BLUEHOUR", R_EMERALD = "C_EMERALD", R_CRYSTAL = "C_CRYSTAL", R_ANCIENT = "C_ASTROLABE", RCLASS = "CCLASS" }
-- (14.0: the retired Celestial themes point at their twins above; RetiredTheme stays for safety)
function ns.CelestialFor(key) return ns.RetiredTheme(ns.RUNIC_TO_CELESTIAL[key] or key) end
-- (14.0) Eleven look-alike themes retired, each for its near twin. ns.RetiredTheme maps a key; saved keys
-- move at login (ns.MigrateRetiredThemes, every profile and the account's own lists), imported profiles and
-- packs as they come in, and /fgui theme <old name> finds the twin.
ns.RETIRED_THEMES = {
    C_QUIET = "C_MOON", C_SILVERMIST = "C_MOON", C_HONEYMOON = "C_DESERT", C_CLEAR = "C_BLUEHOUR",
    C_SAPPHIRE = "C_BLUEHOUR", C_ASHENSKY = "C_COMET", C_EVENINGSTAR = "C_DAWN", C_GILDED = "C_HARVEST",
    AMETHYST = "ORCHID", JADE = "FERALAS", DEEPSEA = "OCEAN",
}
-- (their names, for the chat line and /fgui theme; their own accent, so an untouched accent follows the twin)
ns.RETIRED_THEME_NAMES = {
    C_QUIET = "Celestial: Quiet Night", C_SILVERMIST = "Celestial: Silver Mist", C_HONEYMOON = "Celestial: Honey Moon",
    C_CLEAR = "Celestial: Clear Night", C_SAPPHIRE = "Celestial: Sapphire Night", C_ASHENSKY = "Celestial: Ashen Sky",
    C_EVENINGSTAR = "Celestial: Evening Star", C_GILDED = "Celestial: Gilded Sky",
    AMETHYST = "Glass: Amethyst", JADE = "Glass: Jade", DEEPSEA = "Glass: Deep sea",
}
local RETIRED_ACCENT = { C_QUIET = "PLATINUM", C_SILVERMIST = "PLATINUM", C_HONEYMOON = "AMBER", C_CLEAR = "AZURE",
    C_SAPPHIRE = "AZURE", C_ASHENSKY = "EMBER", C_EVENINGSTAR = "CORAL", C_GILDED = "GOLD",
    AMETHYST = "ORCHID", JADE = "VERDANT", DEEPSEA = "TEAL" }
function ns.RetiredTheme(key) return (type(key) == "string" and ns.RETIRED_THEMES[key]) or key end
-- A { theme, accent } pair (or a profile's theme and accent): the twin, and its accent if the old one's own was kept.
local function RetirePair(t, ki, ka)
    local old = t[ki]
    local new = ns.RetiredTheme(old)
    if new == old then return nil end
    t[ki] = new
    if t[ka] == nil or t[ka] == RETIRED_ACCENT[old] then t[ka] = ns.themes[new] and ns.themes[new].accent or t[ka] end
    return old, new
end
local function RetireList(list)                              -- keys in order: mapped, no repeats
    if type(list) ~= "table" then return end
    local seen, out = {}, {}
    for _, k in ipairs(list) do
        k = ns.RetiredTheme(k)
        if not seen[k] then seen[k] = true; out[#out + 1] = k end
    end
    for i = #list, 1, -1 do list[i] = nil end
    for i, k in ipairs(out) do list[i] = k end
end
local function RetireKeys(t, how)                            -- a table keyed by theme ("add": minutes summed; "drop": gone)
    if type(t) ~= "table" then return end
    for old, new in pairs(ns.RETIRED_THEMES) do
        local v = t[old]
        if v ~= nil then
            t[old] = nil
            if how == "add" then t[new] = (tonumber(t[new]) or 0) + (tonumber(v) or 0)
            elseif how ~= "drop" and t[new] == nil then t[new] = v end
        end
    end
end
-- One profile (saved or just imported). Returns the old and new key when its own theme moved.
function ns.MigrateRetiredProfile(p)
    if type(p) ~= "table" then return nil end
    local old, new = RetirePair(p, "theme", "accent")
    p.themeRuleWorn = ns.RetiredTheme(p.themeRuleWorn)
    RetirePair(p, "themeHome", "themeHomeAccent")               -- (the home and holiday notes keep their accent too)
    RetirePair(p, "themeBeforeSeason", "accentBeforeSeason")
    if type(p.themeBefore) == "table" then RetirePair(p.themeBefore, 1, 2) end
    if type(p.themeBeforeRule) == "table" then RetirePair(p.themeBeforeRule, 1, 2) end
    RetireList(p.recentThemes)
    RetireList(p.favoriteThemes)
    for _, field in ipairs({ "placeThemes", "windowThemes" }) do
        if type(p[field]) == "table" then for k, v in pairs(p[field]) do p[field][k] = ns.RetiredTheme(v) end end
    end
    if type(p.themeRuleList) == "table" then
        for _, rule in ipairs(p.themeRuleList) do if type(rule) == "table" then rule.theme = ns.RetiredTheme(rule.theme) end end
    end
    RetireKeys(p.themeBright)
    RetireKeys(p.themeNotes)
    return old, new
end
-- At login: every profile, every character's own theme, the account's hidden themes and minutes worn. A move of
-- a profile's or a character's own theme is kept (root.retiredMoves) until that character logs in and is told.
function ns.MigrateRetiredThemes(root)
    if type(root) ~= "table" then return end
    local moves = type(root.retiredMoves) == "table" and root.retiredMoves or {}
    if type(root.profiles) == "table" then
        for name, p in pairs(root.profiles) do
            local old, new = ns.MigrateRetiredProfile(p)
            if old and not root.retiredThemesTold then moves["p:" .. tostring(name)] = { old, new } end
        end
    end
    if type(root.charThemes) == "table" then
        for who, pair in pairs(root.charThemes) do
            local old, new
            if type(pair) == "table" then old, new = RetirePair(pair, 1, 2) end
            if old and not root.retiredThemesTold then moves["c:" .. tostring(who)] = { old, new } end
        end
    end
    RetireKeys(root.hiddenThemes, "drop")
    RetireKeys(root.themeUse, "add")
    root.retiredMoves = (not root.retiredThemesTold and next(moves)) and moves or nil
end
-- The chat line, once per account: this character's own theme (or its profile's) was moved.
function ns:RetiredThemeNote()
    local root = ns.root
    local moves = type(root) == "table" and not root.retiredThemesTold and root.retiredMoves
    if type(moves) ~= "table" then return nil end
    local m = moves["c:" .. ns:CharKey()] or moves["p:" .. tostring(ns.profile)]
    if type(m) ~= "table" then return nil end
    -- Commit the once-per-account marker only after the notice is delivered.
    -- If chat is not available yet, keep the pending move for a later login.
    local ok, accepted = pcall(function()
        return ns:Print("%s was retired in 14.0; you now wear %s, its near twin.", ns:Tr(ns.RETIRED_THEME_NAMES[m[1]] or tostring(m[1])), ns:ThemeName(m[2], "plain"))
    end)
    if not ok or ns:IsSecret(accepted) or accepted == false then return nil end
    root.retiredThemesTold, root.retiredMoves = true, nil
    ns.retiredShowTwin = m[1]                                -- (14.5, idea 190: the theme picker opens on its twin, once)
    return m[1], m[2]
end
-- /fgui theme <a retired theme's name or key>: its twin's key, and the old key.
function ns.RetiredByName(text)
    local q = tostring(text or ""):lower():gsub(":", " "):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
    if q == "" then return nil end
    for old, name in pairs(ns.RETIRED_THEME_NAMES) do
        local full = name:lower():gsub(":", " "):gsub("%s+", " ")
        local short = full:match("^%S+ (.+)$")
        local tr = ns.Tr and ns:Tr(name):lower():gsub(":", " "):gsub("%s+", " ") or full
        if q == old:lower() or q == full or q == tr or q == short then return ns.RETIRED_THEMES[old], old end
    end
    return nil
end

-- Color for a role ("bg", "border", "text", ...). With alpha it returns four values, so use it as the LAST argument.
local PANES = { bg = true, bg2 = true, bg3 = true, bg4 = true }
function ns:T(role, alpha)
    local c = ns.colors[role] or ns.colors.bg or ns.themes.SMOKE.bg
    if alpha ~= nil then
        if PANES[role] then alpha = alpha * (ns.panelAlpha or 1)           -- HUD panel fills thin out on glass themes
        elseif role == "window" then alpha = alpha * (ns.windowAlpha or 1) end
        return c[1], c[2], c[3], alpha
    end
    return c[1], c[2], c[3]
end

-- Themes you made yourself (Look tab). Each is three colors - panel, rim, accent - from which a full
-- glass theme is worked out. They live in the profile as ns.db.customThemes[name] and are registered
-- as ordinary themes under the key "U:" .. name, so everything else treats them like the built-in ones.
local function Triple(c, fallback)
    if type(c) == "table" and type(c[1]) == "number" and type(c[2]) == "number" and type(c[3]) == "number" then
        return { math.max(0, math.min(1, c[1])), math.max(0, math.min(1, c[2])), math.max(0, math.min(1, c[3])) }
    end
    return { fallback[1], fallback[2], fallback[3] }
end
-- (14.0) The words a theme of your own may carry: a short description, who made it, a few tags. They can
-- come from a stranger's share code, so color codes, line breaks and brackets are taken out and the
-- length is held (cut between letters, never inside one).
function ns.CleanThemeWords(s, max)
    if type(s) ~= "string" then return nil end
    s = strtrim((s:gsub("[|%c]", ""):gsub("[%(%):]", ""):gsub("%s+", " ")))
    if #s > max then
        local n = max
        while n > 0 and s:byte(n + 1) >= 128 and s:byte(n + 1) < 192 do n = n - 1 end
        s = strtrim(s:sub(1, n))
    end
    if s == "" then return nil end
    return s
end
local function ThemeTags(tags)
    if type(tags) ~= "table" then return nil end
    local out, seen = {}, {}
    for i = 1, 12 do
        local w = ns.CleanThemeWords(tags[i], 16)
        w = w and w:lower():gsub(",", "")
        if w and w ~= "" and not seen[w] and #out < 5 then seen[w] = true; out[#out + 1] = w end
    end
    if #out == 0 then return nil end
    return out
end
function ns:CleanThemeDef(def)
    if type(def) ~= "table" then def = {} end
    return { panel = Triple(def.panel, { 0.07, 0.08, 0.10 }), rim = Triple(def.rim, { 0.34, 0.38, 0.44 }), accent = Triple(def.accent, { 0.36, 0.72, 1.00 }),
             style = (def.style == "FANTASY" or def.style == "CELESTIAL") and def.style or (def.style == "RUNIC") and "CELESTIAL" or "GLASS",    -- (Runic is gone: its own themes became Celestial)
             -- (14.0: the theme maker's extras; all optional, old themes and old share codes have none)
             desc = ns.CleanThemeWords(def.desc, 80), author = ns.CleanThemeWords(def.author, 24), tags = ThemeTags(def.tags),
             rev = (type(def.rev) == "number" and def.rev >= 1 and def.rev < 100000) and math.floor(def.rev) or nil,
             locked = (def.locked == true) or nil,
             text = (type(def.text) == "table" and type(def.text[1]) == "number") and Triple(def.text, { 0.93, 0.95, 0.98 }) or nil }    -- (14.0, idea 229: the lettering, when chosen)
end
local function ThemeFromDef(name, def)
    local p, r = def.panel, def.rim
    local pale = (p[1] * 0.30 + p[2] * 0.59 + p[3] * 0.11) > 0.55            -- a pale panel needs dark lettering
    local function lift(c, f, add) return { math.min(1, c[1] * f + add), math.min(1, c[2] * f + add), math.min(1, c[3] * f + add) } end
    local t = { name = (name == "*") and "Custom (unsaved)" or name, accent = "CUSTOM", custom = def, customName = name,
                style = def.style, bg = { p[1], p[2], p[3] }, border = { r[1], r[2], r[3] } }
    if def.style == "FANTASY" then
        -- ornamented panels: a dark outer rim, a grain washed with the rim color, warm highlights,
        -- worked out the way the built-in fantasy themes relate their colors to each other
        local glow = lift(r, 1.9, 0.10)
        local grain = lift(r, 1.45, 0)
        t.rim = lift(p, 0.4, 0)
        t.grain = { grain[1], grain[2], grain[3], 0.13 }
        t.light, t.btn = glow, (pale and { 0.14, 0.11, 0.08 } or glow)
        t.plate = pale and lift(p, 0.82, 0) or lift(p, 2.25, 0.01)
        t.text  = pale and { 0.12, 0.10, 0.08 } or { 0.90, 0.87, 0.80 }
        t.dim   = pale and { 0.28, 0.25, 0.21 } or { 0.78, 0.74, 0.66 }
        t.faint = pale and { 0.44, 0.41, 0.36 } or { 0.58, 0.55, 0.48 }
    else
        t.rim, t.grain, t.light = { 0, 0, 0 }, { 1, 1, 1, 0 }, { 1, 1, 1 }
        t.plate = pale and lift(p, 0.82, 0) or lift(p, 2.6, 0.02)
        t.text  = pale and { 0.08, 0.09, 0.11 } or { 0.93, 0.95, 0.98 }
        t.dim   = pale and { 0.25, 0.27, 0.31 } or { 0.72, 0.76, 0.82 }
        t.faint = pale and { 0.42, 0.44, 0.48 } or { 0.50, 0.54, 0.60 }
        t.btn   = pale and { 0.10, 0.11, 0.13 } or { 0.94, 0.97, 1.00 }
        if def.style == "CELESTIAL" then t.rim, t.light = { 0, 0, 0.01 }, lift(def.accent, 0.75, 0.25) end    -- (starlight in the accent)
    end
    if def.text then                                         -- (14.0, idea 229) lettering you chose: the quieter kinds lean toward the panel
        local x = def.text
        local function toward(k) return { x[1] + (p[1] - x[1]) * k, x[2] + (p[2] - x[2]) * k, x[3] + (p[3] - x[3]) * k } end
        t.text, t.dim, t.faint = { x[1], x[2], x[3] }, toward(0.22), toward(0.42)
    end
    return t
end
ns.ThemeFromDef = function(name, def) return ThemeFromDef(name, def) end      -- (for themes other add-ons register: API.lua)
local customThemeInputs = {}
local function sameDef(a, b)
    if type(a) ~= type(b) then return false end
    if type(a) ~= "table" then return a == b end
    if getmetatable(a) or getmetatable(b) then return false end
    for k, v in pairs(a) do
        if type(v) == "table" then
            if type(b[k]) ~= "table" then return false end
            for i, x in pairs(v) do if type(x) == "table" or x ~= b[k][i] then return false end end
            for i in pairs(b[k]) do if v[i] == nil then return false end end
        elseif v ~= b[k] then return false end
    end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end
local function copyDef(def)
    local c = {}
    for k, v in pairs(def) do
        if type(v) == "table" then local x = {}; for i, a in pairs(v) do x[i] = a end; c[k] = x else c[k] = v end
    end
    return c
end
function ns:RegisterCustomThemes()
    local mine = ns.db and ns.db.customThemes
    if type(mine) ~= "table" then mine = {} end
    for i = #ns.themeOrder, 1, -1 do                       -- drop registrations whose theme is gone
        local key = ns.themeOrder[i]
        local t = ns.themes[key]
        if t and t.custom and mine[t.customName] == nil then
            ns.themes[key] = nil
            customThemeInputs[key] = nil
            table.remove(ns.themeOrder, i)
        end
    end
    local names = {}
    for name in pairs(mine) do if type(name) == "string" then names[#names + 1] = name end end
    table.sort(names)
    for _, name in ipairs(names) do
        local key = "U:" .. name
        local registered, previous = ns.themes[key], customThemeInputs[key]
        if not (registered and previous and previous.theme == registered and sameDef(mine[name], previous.input)) then
            mine[name] = ns:CleanThemeDef(mine[name])
            if not registered then ns.themeOrder[#ns.themeOrder + 1] = key end
            local theme = ThemeFromDef(name, mine[name])
            ns.themes[key] = theme
            customThemeInputs[key] = { theme = theme, input = copyDef(mine[name]) }
        else
            registered.custom = mine[name] -- equivalent definition on another profile, not the old profile table
        end
    end
end
function ns:SaveCustomTheme(name, def)
    if type(name) ~= "string" or name == "" then return nil end
    ns.db.customThemes[name] = ns:CleanThemeDef(def)
    ns:RegisterCustomThemes()
    return "U:" .. name
end
function ns:DeleteCustomTheme(name)
    ns.db.customThemes[name] = nil
    ns:RegisterCustomThemes()
end

-- A theme's name in your language. how: nil, the whole name ("Glass: Smoke (dark gray)"); "plain",
-- without the description in brackets; "short", without the family as well (where a heading says it).
-- Your own themes keep the names you gave them.
function ns:ThemeName(key, how)
    local t = ns.themes[key]
    if not t then return tostring(key) end
    if t.custom then
        local desc = type(t.custom) == "table" and t.custom.desc       -- (14.0) its description, as the built-in ones carry theirs
        if how == nil and desc and not tostring(t.name):find("[%(%)]") then return tostring(t.name) .. " (" .. desc .. ")" end
        return tostring(t.name)
    end
    local name = ns:Tr(t.name)
    if how == "plain" or how == "short" then
        name = name:gsub("%s*%(.-%)%s*$", ""):gsub("%s*（.-）%s*$", "")
    end
    if how == "short" then
        local rest = name:match("^[^:]-:%s*(.+)$") or name:match("^.-：%s*(.+)$")
        if rest and rest ~= "" then name = rest end
    end
    return name
end

-- A theme's colors without putting it on (11.9: the previews on the Look tab). Returns
-- { style, bg, border, text, plate, btn, accent }, or nil for a theme that does not exist.
function ns:ThemeColors(key)
    local t = ns.themes[key]
    if not t then return nil end
    if key == "CCLASS" then
        local c = CelestialClassTheme()
        t = { style = "CELESTIAL", bg = c.bg, border = c.border, text = c.text, plate = c.plate, btn = c.btn }
    elseif key == "CLASS" or key == "GCLASS" then
        local c = ClassTheme()
        t = { style = (key == "GCLASS") and "GLASS" or "FANTASY",
              bg = c.bg, border = c.border, text = c.text, plate = c.plate, btn = c.btn }
        if key == "GCLASS" then                            -- (as BuildPalette makes it, so the preview matches)
            local b = c.border
            t.bg = { b[1] * 0.16 + 0.03, b[2] * 0.16 + 0.03, b[3] * 0.16 + 0.03 }
            t.border = { b[1] * 0.7 + 0.14, b[2] * 0.7 + 0.14, b[3] * 0.7 + 0.14 }
            t.plate = { b[1] * 0.4 + 0.08, b[2] * 0.4 + 0.08, b[3] * 0.4 + 0.08 }
            t.text = { 0.95, 0.95, 0.96 }
        end
    end
    local accent
    if t.custom then accent = t.custom.accent
    elseif t.accent == "CLASS" then
        local class = ns.ThemeClassToken and ns.ThemeClassToken() or select(2, UnitClass("player"))     -- (15.0, idea 122)
        local cc = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
        accent = cc and { cc.r, cc.g, cc.b } or { 1, 0.82, 0.4 }
    else accent = ns.accents[t.accent or "AZURE"] or ns.accents.AZURE end
    return { style = t.style or "FANTASY", bg = t.bg, border = t.border, text = t.text or { 0.95, 0.95, 0.95 },
             plate = t.plate or t.bg, btn = t.btn or t.text or { 1, 1, 1 }, accent = accent }
end

-- One distance metric for theme suggestions and duplicate-palette checks.
function ns.ThemePaletteDistance(a, b)
    local function d(x, y) return math.sqrt((x[1] - y[1]) ^ 2 + (x[2] - y[2]) ^ 2 + (x[3] - y[3]) ^ 2) end
    return d(a.bg, b.bg) * 4 + d(a.accent, b.accent) + d(a.border, b.border)
end

-- 14.0 (the picker's "More like this"): the built-in theme that looks most like `key`, in any family but
-- never itself; the same measure as tests/theme_quality.py (background four times, then accent and border).
function ns:ThemeLike(key)
    local a = ns:ThemeColors(key)
    if not a then return nil end
    local best, bestD
    for _, k in ipairs(ns.themeOrder) do
        local t = ns.themes[k]
        if k ~= key and t and not t.custom and t.accent ~= "CLASS" then
            local b = ns:ThemeColors(k)
            local dist = b and ns.ThemePaletteDistance(a, b)
            if dist and (not bestD or dist < bestD) then best, bestD = k, dist end
        end
    end
    return best
end

-- 14.0 (the picker's Recent): remember a theme put to use, newest first, eight at most, no repeats.
function ns.NoteRecentTheme(key)
    if not (ns.db and type(key) == "string" and ns.themes[key]) then return end
    local list = type(ns.db.recentThemes) == "table" and ns.db.recentThemes or {}
    for i = #list, 1, -1 do if list[i] == key then table.remove(list, i) end end
    table.insert(list, 1, key)
    for i = #list, 9, -1 do list[i] = nil end
    ns.db.recentThemes = list
end

-- 14.0 (the picker's Favorites): a list of theme keys, like the recent ones but kept until taken off.
function ns:IsFavoriteTheme(key)
    local list = ns.db and ns.db.favoriteThemes
    if type(list) ~= "table" then return false end
    for _, k in ipairs(list) do if k == key then return true end end
    return false
end
-- Stars a theme, or takes its star off again. Returns true when it is a favourite now.
function ns:ToggleFavoriteTheme(key)
    if not (ns.db and type(key) == "string" and ns.themes[key]) then return false end
    local list = type(ns.db.favoriteThemes) == "table" and ns.db.favoriteThemes or {}
    ns.db.favoriteThemes = list
    for i = #list, 1, -1 do
        if list[i] == key then table.remove(list, i); return false end
    end
    list[#list + 1] = key
    return true
end

-- (14.0, theme idea 292) The theme quick-switch keys: the next (or previous) of your favourite themes, from
-- the one you wear (the first when it is not a favourite). With no favourites, the key goes back to the theme
-- before (as "Back" does). Put on as a pick of yours, so Back and the theme reason follow it.
function ns.NextFavoriteTheme(list, current, step)
    if type(list) ~= "table" then return nil end
    local keys = {}
    for _, k in ipairs(list) do if type(k) == "string" and ns.themes[k] then keys[#keys + 1] = k end end
    if #keys == 0 then return nil end
    local at
    for i, k in ipairs(keys) do if k == current then at = i end end
    if not at then return (step or 1) < 0 and keys[#keys] or keys[1] end
    return keys[(at - 1 + (step or 1)) % #keys + 1]
end
function ns:CycleFavoriteTheme(step)
    if not ns.db then return nil end
    local key = ns.NextFavoriteTheme(ns.db.favoriteThemes, ns.db.theme or "SMOKE", step)
    if not key then
        key = ns:ThemeBefore()
        if not key then ns:Print("Star themes in the picker (/fgui theme) and this key goes round them."); return nil end
        ns:ThemeBack()
    elseif key ~= (ns.db.theme or "SMOKE") then
        ns:UseTheme(key)
    else
        return key
    end
    ns:Print("Theme: %s. |cffffff00/fgui theme back|r returns to the one before.", ns:ThemeName(key, "plain"))
    local page = ns.lookPage
    if page and type(page.Refresh) == "function" then pcall(page.Refresh) end
    return key
end

-- 14.0 (the picker's "By color"): the hue group of a colour, as tests/theme_quality.py sorts accents.
ns.hueOrder = { "red", "orange", "gold", "green", "teal", "blue", "violet", "pink", "neutral" }
ns.hueNames = { red = "Red", orange = "Orange", gold = "Gold", green = "Green", teal = "Teal", blue = "Blue",
                violet = "Violet", pink = "Pink", neutral = "Neutral" }
function ns.HueGroup(c)
    if type(c) ~= "table" then return "neutral" end
    local r, g, b = tonumber(c[1]) or 0, tonumber(c[2]) or 0, tonumber(c[3]) or 0
    local hi, lo = math.max(r, g, b), math.min(r, g, b)
    local d, sum = hi - lo, hi + lo
    if d < 0.15 then return "neutral" end
    local sat = (sum <= 1) and (d / sum) or (d / (2 - sum))
    if sat < 0.25 then return "neutral" end
    local h
    if hi == r then h = ((g - b) / d) % 6 elseif hi == g then h = (b - r) / d + 2 else h = (r - g) / d + 4 end
    h = h * 60
    if h < 15 or h >= 340 then return "red" end
    if h < 35 then return "orange" end
    if h < 55 then return "gold" end
    if h < 150 then return "green" end
    if h < 195 then return "teal" end
    if h < 245 then return "blue" end
    if h < 290 then return "violet" end
    return "pink"
end
function ns:ThemeHue(key)
    local c = ns:ThemeColors(key)
    return ns.HueGroup(c and c.accent)
end

-- 14.0: put a theme on, as the picker's "Use this theme" does (and /fgui theme <name>): the theme and its
-- accent, noted as recent and as the theme to come home to. The theme it replaces is kept for "Back".
-- `accent`: one to put on instead of the theme's own (going back). Returns what Retheme does: false when
-- a /reload is still needed (Retheme says so), nil for a theme that does not exist.
function ns:UseTheme(key, accent)
    key = ns.RetiredTheme(key)                                  -- (14.0: a retired theme's key puts on its twin)
    local t = key and ns.themes[key]
    if not (t and ns.db) then return nil end
    local was = ns.db.theme or "SMOKE"
    if not ns.placeSwitching and ns.themeRuleHeld then
        ns.themeRuleYield = ns.themeRuleHeld
        ns.db.themeRuleWorn, ns.db.themeBeforeRule = nil, nil
    end
    if was ~= key then ns.db.themeBefore = { was, ns.db.accent } end
    ns.db.theme = key
    ns.db.accent = accent or t.accent or ns.db.accent
    ns.NoteRecentTheme(key)
    if ns.NoteHomeTheme then ns:NoteHomeTheme() end
    if ns.NoteCharTheme then ns.NoteCharTheme() end          -- (14.0) a character with a theme of its own keeps this one
    if ns.NoteThemeSource and not ns.placeSwitching then ns:NoteThemeSource("own") end      -- (14.0) your choice (ThemeReason.lua)
    return ns:Retheme()
end
-- The theme "Back" would return to, or nil (none yet, deleted since, or the one in use).
function ns:ThemeBefore()
    local b = ns.db and ns.db.themeBefore
    local key = type(b) == "table" and b[1]
    if type(key) == "string" and ns.themes[key] and key ~= (ns.db.theme or "SMOKE") then return key, b[2] end
    return nil
end
-- Back to it (a second time comes forward again). Returns its key, and what UseTheme returned.
function ns:ThemeBack()
    local key, accent = ns:ThemeBefore()
    if not key then return nil end
    if type(accent) ~= "string" then accent = nil end
    return key, ns:UseTheme(key, accent)
end

function ns:BuildPalette()
    ns:RegisterCustomThemes()
    local key = ns.CelestialFor(ns.db.theme)
    local t = ns.themes[key] or ns.themes.SMOKE
    if t.custom and ns.db.accent == "CUSTOM" then ns.db.customAccent = { t.custom.accent[1], t.custom.accent[2], t.custom.accent[3] } end
    if key == "CLASS" then
        t = ClassTheme()
    elseif key == "CCLASS" then                   -- a night sky lit with your class color
        t = CelestialClassTheme()
    elseif key == "GCLASS" then                   -- glass tinted with your class color
        local c = ClassTheme()
        local base = c.border                      -- a muted version of the class color
        t = { style = "GLASS",
              bg = { base[1] * 0.16 + 0.03, base[2] * 0.16 + 0.03, base[3] * 0.16 + 0.03 },
              border = { base[1] * 0.7 + 0.14, base[2] * 0.7 + 0.14, base[3] * 0.7 + 0.14 }, rim = { 0, 0, 0 },
              grain = { 1, 1, 1, 0 }, light = c.light, plate = { base[1] * 0.4 + 0.08, base[2] * 0.4 + 0.08, base[3] * 0.4 + 0.08 },
              text = { 0.95, 0.95, 0.96 }, dim = { 0.76, 0.76, 0.80 }, faint = { 0.54, 0.54, 0.58 }, btn = c.btn }
    end
    ns.style = t.style or "FANTASY"
    -- glass panes are see-through; how much is the player's choice (Layout tab)
    ns.panelAlpha = (ns.style == "GLASS") and math.max(0.3, math.min(1, (tonumber(ns.db.panelAlpha) or 78) / 100)) or 1
    -- full windows (options, bags, quest log, and the game's own windows) carry a lot of text, so they
    -- get their own, much higher opacity instead of the see-through HUD setting
    ns.windowAlpha = (ns.style == "GLASS") and math.max(0.5, math.min(1, (tonumber(ns.db.windowAlpha) or 95) / 100)) or 1
    local th = ns.theme
    local parts, colors, edge = ns.BuildBasePalette(t, ns.ThemeBrightness(key) / 100, ns.db.nightMode and true or false)
    if ns.DayLightAdjust then parts, colors = ns.DayLightAdjust(parts, colors) end      -- (15.0, idea 130) warmer at dawn and dusk, cooler at night
    -- Keep the live RGB arrays for consumers that retain references to these three roles.
    for _, k in ipairs({ "bg", "border", "rim" }) do
        th[k][1], th[k][2], th[k][3] = parts[k][1], parts[k][2], parts[k][3]
    end
    th.grain, th.light, th.btn = parts.grain, parts.light, parts.btn
    ns.colors, ns.celestialEdge = colors, edge
    if ns.LightPalette then ns.LightPalette() end            -- (14.0) a light theme: the game's windows keep a dark palette (LightPanels.lua)
end

-- Font and bar texture: ours (in Media) or the game's
ns.MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"
-- The game reads a font file from disk only while a loading screen is up; a face first asked for
-- later (a lettering style picked on the Look tab) draws nothing new until a /reload. So every
-- bundled face is put to use once now, while the add-on loads, on strings nobody sees; after that
-- any lettering can be switched to on the spot.
function ns:PreloadFonts()
    if ns.fontsPreloaded or not CreateFrame then return end
    ns.fontsPreloaded = true
    local holder = CreateFrame("Frame", nil, UIParent)
    holder:SetSize(1, 1)
    holder:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -200, 200)      -- (off the screen, but shown, so the text is drawn)
    holder:SetAlpha(0)
    holder.strings = {}
    local seen = {}
    for _, style in pairs(ns.fontStyles) do
        for _, file in ipairs({ style.body or false, style.title or false }) do
            if file and not seen[file] then
                seen[file] = true
                local fs = holder:CreateFontString(nil, "OVERLAY")
                if pcall(fs.SetFont, fs, ns.MEDIA .. file, 12, "") then
                    fs:SetPoint("TOPLEFT")
                    fs:SetText("Aa")
                    holder.strings[#holder.strings + 1] = fs
                end
            end
        end
    end
    ns.fontHolder = holder                                          -- (kept: an unseen "Aa" per face costs nothing)
end

-- 14.0 (roadmap 38): seasonal themes. With seasonalThemes on, during a holiday the add-on wears that holiday's
-- theme, and afterwards the theme you had comes back (themeBeforeSeason), unless you picked another meanwhile.
-- The dates are the holidays' usual ones; Darkmoon Faire moves each month, so it is only picked by hand.
ns.SEASONS = {
    { "WINTERVEIL", 12, 16, 1, 2 }, { "LOVE", 2, 7, 2, 21 }, { "LUNAR", 1, 25, 2, 14 },
    { "MIDSUMMER", 6, 21, 7, 5 }, { "BREWFEST", 9, 20, 10, 6 }, { "HALLOW", 10, 18, 11, 1 },
}
function ns.SeasonOn(month, day)
    local d = month * 100 + day
    for _, s in ipairs(ns.SEASONS) do
        local from, to = s[2] * 100 + s[3], s[4] * 100 + s[5]
        if (from <= to and d >= from and d <= to) or (from > to and (d >= from or d <= to)) then return s[1] end
    end
    return nil
end
function ns.SeasonTheme(season)
    if type(season) ~= "string" then return nil end      -- (no holiday: no theme, not the first one without a season)
    for _, key in ipairs(ns.themeOrder) do
        local t = ns.themes[key]
        if t and t.season == season then return key end
    end
    return nil
end
-- (15.0, idea 120) The seasons of the year, by month as the northern half of the world counts them. With
-- yearSeasonThemes on, the season's theme is worn on the days no holiday's theme is (a holiday comes first).
ns.YEAR_SEASONS = { "WINTER", "WINTER", "SPRING", "SPRING", "SPRING", "SUMMER", "SUMMER", "SUMMER", "AUTUMN", "AUTUMN", "AUTUMN", "WINTER" }
function ns.YearSeasonOn(month) return ns.YEAR_SEASONS[tonumber(month) or 0] end
-- The theme the calendar asks for on a day: the holiday's (seasonalThemes), else the season's (yearSeasonThemes), else nil.
function ns.CalendarTheme(month, day, db)
    db = db or ns.db
    if type(db) ~= "table" or type(month) ~= "number" then return nil end
    local key = db.seasonalThemes and ns.SeasonTheme(ns.SeasonOn(month, day or 1)) or nil
    if not key and db.yearSeasonThemes then key = ns.SeasonTheme(ns.YearSeasonOn(month)) end
    return key
end
-- Sets the theme for today (no redraw: at login this runs before anything is drawn; the switch redraws).
function ns:CheckSeason(month, day)
    if type(ns.db) ~= "table" then return nil end
    if ns.ThemeOutranked and ns:ThemeOutranked("season") == "lock" then return nil end   -- (14.0) Theme lock in raids
    if not month then
        local ok, m, dd = pcall(function() return tonumber(date("%m")), tonumber(date("%d")) end)
        if not ok then return nil end
        month, day = m, dd
    end
    local cur = ns.themes[ns.db.theme or ""]
    local key                                                -- (15.0: a holiday, or the season of the year)
    if ns.CalendarTheme then key = ns.CalendarTheme(month, day)
    else key = ns.db.seasonalThemes and ns.SeasonTheme(ns.SeasonOn(month, day)) or nil end
    if key then
        if ns.db.theme ~= key then
            if not (cur and cur.season) then
                local before = ns.db.themeBeforeRule
                if ns.db.theme == ns.db.themeRuleWorn and type(before) == "table" and ns.themes[before[1] or ""] then
                    ns.db.themeBeforeSeason, ns.db.accentBeforeSeason = before[1], before[2]
                    ns.db.themeRuleWorn, ns.db.themeBeforeRule = nil, nil
                else
                    ns.db.themeBeforeSeason, ns.db.accentBeforeSeason = ns.db.theme, ns.db.accent
                end
            end
            ns.db.theme, ns.db.accent = key, ns.themes[key].accent or ns.db.accent
            if ns.NoteThemeSource then ns:NoteThemeSource("season", key) end           -- (14.0) ThemeReason.lua
        end
    elseif ns.db.themeBeforeSeason then
        if cur and cur.season and ns.themes[ns.db.themeBeforeSeason] then
            ns.db.theme = ns.db.themeBeforeSeason
            ns.db.accent = ns.db.accentBeforeSeason or ns.themes[ns.db.theme].accent or ns.db.accent
            if ns.NoteThemeSource then ns:NoteThemeSource(nil) end
        end
        ns.db.themeBeforeSeason, ns.db.accentBeforeSeason = nil, nil
    end
    return key
end
function ns:ApplySeasonalThemes()
    ns:CheckSeason()
    if ns.Retheme then ns:Retheme() end
    if ns.QueueAutomaticThemes then ns:QueueAutomaticThemes() end
end

function ns:ApplyTheme()
    ns:PreloadFonts()
    ns.fontScale = math.max(0.7, math.min(2, (tonumber(ns.db.fontScale) or 100) / 100))      -- (14.5: up to 175%; 15.0, idea 144: up to 200%)
    if not ns.localeLoaded then
        ns.localeLoaded = true
        ns:LoadLocale()
        ns:TranslateBindings()
        ns:After(20, function() ns:TrimLocales() end)       -- (after the setup, if it is going to open, has been built)
    end
    if ns.roundOK == nil then                           -- can this client slice textures (needed for rounded corners)?
        local probe = ns.hidden:CreateTexture()
        ns.roundOK = (probe.SetTextureSliceMargins ~= nil)
    end
    if not ns.seasonChecked then
        ns.seasonChecked = true
        if ns.CharThemeLogin then pcall(ns.CharThemeLogin) end                      -- (14.0) this character's own theme
        pcall(ns.CheckSeason, ns)                                                   -- (14.0) a holiday's theme
    end
    ns:BuildPalette()
    ns:ApplyAccent()
    local gameLocale = GetLocale and GetLocale() or "enUS"
    local chosen = ns.Language and ns:Language() or "auto"
    local locale = (chosen ~= "auto" and chosen ~= "enUS") and chosen or gameLocale      -- the language the text will be in
    local cjk = locale == "koKR" or locale == "zhCN" or locale == "zhTW"   -- our font has no CJK glyphs
    local function GameFont(object, fallback)        -- the game's own face, correct for the player's language
        local o = _G[object]
        if type(o) == "table" and o.GetFont then
            local ok, path = pcall(o.GetFont, o)
            if ok and type(path) == "string" and path ~= "" then return path end
        end
        return fallback
    end
    -- Lettering. A style names a body face and a heading face from the Media folder; a face left out
    -- means "the game's own". Bundled faces are only used where they have the letters the language
    -- needs (ns.fontStyles says which); otherwise the game's fonts stand in, so text is never missing.
    local style = ns.fontStyles[(ns.ThemeFontStyle and ns.ThemeFontStyle()) or ns.db.fontStyle or "GLASS"] or ns.fontStyles.GLASS   -- (14.0: themeFonts)
    local latin = { enUS = 1, enGB = 1, deDE = 1, frFR = 1, esES = 1, esMX = 1, itIT = 1, ptBR = 1, ptPT = 1 }
    local usable = (style.wide and not cjk) or latin[locale]
    -- (16.0.1) Russian: each face on its own. A style whose reading face has Cyrillic (Alegreya Sans, Play, Exo 2...)
    -- keeps it even when its heading face does not; the game's Cyrillic heading face stands in for that part only.
    local cyr = ns.FONT_CYRILLIC or {}
    local ru = locale == "ruRU"
    local bodyFile = (ru and not usable and not (style.body and cyr[style.body]) and style.ruBody) or style.body
    local titleFile = (ru and not usable and not (style.title and cyr[style.title]) and style.ruTitle) or style.title
    local bodyUsable = usable or (ru and bodyFile and cyr[bodyFile])
    local titleUsable = usable or (ru and titleFile and cyr[titleFile])
    local gameBody = GameFont("GameFontNormal", "Fonts\\FRIZQT__.TTF")
    local gameTitle = GameFont("QuestTitleFont", "Fonts\\MORPHEUS.TTF")
    if locale ~= gameLocale then                         -- a language chosen by hand that the game's own face may lack
        if locale == "koKR" then gameBody, gameTitle = "Fonts\\2002.TTF", "Fonts\\2002B.TTF"
        elseif locale == "ruRU" then gameBody, gameTitle = "Fonts\\FRIZQT___CYR.TTF", "Fonts\\MORPHEUS_CYR.TTF"
        elseif locale == "zhCN" then gameBody, gameTitle = "Fonts\\ARKai_T.ttf", "Fonts\\ARKai_T.ttf" end
    end
    local ownBody = bodyUsable and bodyFile
    ns.FONT = ownBody and (ns.MEDIA .. bodyFile) or gameBody
    if titleUsable and titleFile then
        ns.TITLEFONT = ns.MEDIA .. titleFile
    elseif ownBody and not titleFile then
        ns.TITLEFONT = ns.FONT                              -- one face for everything
    else
        ns.TITLEFONT = gameTitle
    end
    ns.FONTFLAGS = (ownBody and style.flags) or ""
    if ns.db.textOutline == "thin" then ns.FONTFLAGS = "OUTLINE"                     -- (12.1: an outline round every letter)
    elseif ns.db.textOutline == "thick" then ns.FONTFLAGS = "THICKOUTLINE" end
    -- (12.3) The settings window's own lettering (ns:Font, inside a look): Barlow, in the languages
    -- whose letters it has, unless a lettering made for reading (low vision, dyslexia) is chosen;
    -- otherwise the faces picked above. The outline choice applies to it too.
    local reading = ns.db.fontStyle == "READABLE" or ns.db.fontStyle == "DYSLEXIC"
    if latin[locale] and not reading then
        ns.LOOKFONT, ns.LOOKTITLEFONT = ns.MEDIA .. "Barlow-Medium.ttf", ns.MEDIA .. "Barlow-SemiBold.ttf"
        ns.LOOKFLAGS = (ns.db.textOutline == "thin" and "OUTLINE") or (ns.db.textOutline == "thick" and "THICKOUTLINE") or ""
    else
        ns.LOOKFONT, ns.LOOKTITLEFONT, ns.LOOKFLAGS = nil, nil, nil
    end
    ns.NUMFONT = latin[locale] and ns.ThemeNumberFont and ns.ThemeNumberFont() or nil     -- (14.0, theme idea 72: themeNumbers)
    ns.BAR = ns.db.barTexture and (ns.MEDIA .. ns.BarArt(ns.style)) or ns.FLAT
    if ns.ApplySharedMedia then pcall(ns.ApplySharedMedia, ns) end        -- (a font or bar texture chosen from another add-on)
end

-- Change theme, accent or lettering on the spot. Returns false when a reload is still needed
-- (switching between the glass and fantasy families rebuilds panels differently).
function ns:Retheme()
    local before = ns.style
    ns:ApplyTheme()
    ns:Repaint()
    if before ~= ns.style then
        -- (14.0, theme idea 193) our own windows are dressed again in the new family on the spot (after a fight,
        -- in one); the game's windows, buttons and dividers keep the old family's touches until a /reload
        local n = ns.RedressFamily and ns:RedressFamily()
        if n == nil and ns.RedressFamily then
            ns:Print("The new family dresses your windows as soon as this fight ends. The game's own windows and a few small parts (buttons, dividers) finish after a |cffffff00/reload|r.")
        elseif n then
            ns:Print("Your windows now wear the new family. The game's own windows and a few small parts (buttons, dividers) finish after a |cffffff00/reload|r.")
        else
            ns:Print("Switching between glass, fantasy and celestial themes finishes after a |cffffff00/reload|r.")
        end
        return false
    end
    return true
end

-- Role layouts: where the main frames sit for each role. { anchor point, x, y }
ns.layouts = {
    DAMAGE = { ufPlayer = { "CENTER", -250, -180 }, ufTarget = { "CENTER", 250, -180 }, roleHUD = { "CENTER", 0, -170 },
               raid = { "TOPLEFT", 20, -160 },
               ufParty1 = { "LEFT", 30, 140 }, ufParty2 = { "LEFT", 30, 84 }, ufParty3 = { "LEFT", 30, 28 }, ufParty4 = { "LEFT", 30, -28 } },
    TANK   = { ufPlayer = { "CENTER", -270, -205 }, ufTarget = { "CENTER", 270, -205 }, roleHUD = { "CENTER", 0, -135 },
               raid = { "TOPLEFT", 20, -160 },
               ufParty1 = { "LEFT", 30, 140 }, ufParty2 = { "LEFT", 30, 84 }, ufParty3 = { "LEFT", 30, 28 }, ufParty4 = { "LEFT", 30, -28 } },
    HEALER = { ufPlayer = { "CENTER", -340, -250 }, ufTarget = { "CENTER", 340, -250 }, roleHUD = { "CENTER", 0, -330 },
               raid = { "CENTER", 0, -190 },           -- raid frames just under the middle of the screen
               ufParty1 = { "CENTER", -440, 60 }, ufParty2 = { "CENTER", -440, 4 }, ufParty3 = { "CENTER", -440, -52 }, ufParty4 = { "CENTER", -440, -108 } },
}

function ns:ApplyRoleLayout(role)
    local layout = ns.layouts[role or ns.db.role]
    if not layout then
        ns:Print("Choose a role first (|cffffff00/fgui setup|r).")
        return
    end
    if ns.AfterFight and ns:AfterFight("Role layout", function() ns:ApplyRoleLayout(role) end) then return end   -- (frames cannot move in a fight)
    local combat = InCombatLockdown()
    do                                                       -- one undo step for the whole layout
        local keys = {}
        for key in pairs(layout) do keys[#keys + 1] = key end
        table.sort(keys)
        if ns.PushUndo and #keys > 0 then ns:PushUndo(keys, nil, "the role layout") end
    end
    for key, p in pairs(layout) do
        ns.db.pos[key] = { p[1], p[1], p[2], p[3] }
        if not combat then
            for _, m in ipairs(ns.movables or {}) do
                if m.key == key then
                    m.frame:ClearAllPoints()
                    m.frame:SetPoint(p[1], UIParent, p[1], p[2], p[3])
                end
            end
        end
    end
    ns:Print(combat and "Layout saved; it applies after combat with a /reload." or "Layout applied. Use |cffffff00/fgui move|r to fine-tune.")
end

function ns:ApplyInfoBarBg()
    if ns.SetInfoBarBackground then ns:SetInfoBarBackground(ns.db.infobarBg) end
end

function ns:ApplyChatBackground()
    if ns.SetChatBackground then ns:SetChatBackground(ns.db.chatBg) end
end

function ns:AccentHex()
    local a = ns.theme.accent
    return format("|cff%02x%02x%02x", floor(a[1] * 255 + 0.5), floor(a[2] * 255 + 0.5), floor(a[3] * 255 + 0.5))
end

-- Shared helpers ------------------------------------------------------------
ns.FLAT = "Interface\\Buttons\\WHITE8X8"
ns.BACKDROP = {
    bgFile = ns.FLAT, edgeFile = ns.FLAT, edgeSize = 1,
    insets = { left = 1, right = 1, top = 1, bottom = 1 },
}
ns.template = BackdropTemplateMixin and "BackdropTemplate" or nil

-- Invisible parking spot for things we never want to see again
ns.hidden = CreateFrame("Frame")
ns.hidden:Hide()

-- ns:Print("Sold junk for %s.", coins) - the message is looked up in the translation table first, then
-- any extra values are filled in. ns:PrintRaw is for text that should stay exactly as it is (errors).
function ns:PrintRaw(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd166Fantasy Glass UI|r: " .. tostring(msg))
end
function ns:Print(msg, ...)
    local key = msg
    if type(msg) == "string" and ns.Tr then msg = ns:Tr(msg) end
    if select("#", ...) > 0 then
        local ok, text = pcall(format, msg, ...)
        if ok then msg = text
        elseif type(key) == "string" and key ~= msg then
            local fallback, english = pcall(format, key, ...)
            if fallback then msg = english end
        end
    end
    if ns.SpeechNotePrint and ns.SpeechNotePrint(key, msg) then return end   -- (14.0) a planner reminder as a speech note
    ns:PrintRaw(msg)
end

-- Settings live in named profiles; each character remembers which profile it uses.
--   FantasyGlassUIDB = { profiles = { Default = {...} }, chars = { ["Name - Realm"] = "Default" } }
function ns:CharKey()
    local name = UnitName and UnitName("player") or nil
    local realm = GetRealmName and GetRealmName() or nil
    return (type(name) == "string" and name or "Unknown") .. " - " .. (type(realm) == "string" and realm or "")
end

function ns:FillDefaults(profile)
    -- Settings from older versions: carry over the ones that still mean something, drop the rest.
    if profile.microMode == nil and profile.fadeMicro == false then profile.microMode = "SHOW" end
    if profile.design ~= 4 then                    -- version 4 of the look is the glass design: move onto it once
        profile.design = 4
        profile.theme, profile.accent, profile.fontStyle = "SMOKE", "AZURE", "GLASS"
    end
    for _, stale in ipairs({ "fadeMicro", "ownFont", "modernFont", "hideGryphons", "squareMinimap", "hudPos", "bagGrid",
                             "classColorHealth", "darkFrames", "castBar", "buffs", "bags",
                             "themeHideLookalikes", "cooldowns", "cdGrouped" }) do      -- (14.0: the look-alikes were retired, see ns.RETIRED_THEMES)
        profile[stale] = nil
    end
    if type(profile.classColors) ~= "table" then profile.classColors = {} end
    if type(profile.clickCast) ~= "table" then profile.clickCast = {} end
    if type(profile.bagAssign) ~= "table" then profile.bagAssign = {} end
    if type(profile.cooldownSpells) ~= "table" then profile.cooldownSpells = {} end
    if type(profile.placeThemes) ~= "table" then profile.placeThemes = {} end      -- theme by place: { city = , dungeon = , raid = , world = }
    if type(profile.layouts) ~= "table" then profile.layouts = {} end
    if type(profile.customThemes) ~= "table" then profile.customThemes = {} end
    -- Runic is gone (11.11): a Runic theme becomes the Celestial one made from it, here and by place
    if type(profile.theme) == "string" then profile.theme = ns.CelestialFor(profile.theme) end
    for where, key in pairs(profile.placeThemes) do if type(key) == "string" then profile.placeThemes[where] = ns.CelestialFor(key) end end
    for _, def in pairs(profile.customThemes) do if type(def) == "table" and def.style == "RUNIC" then def.style = "CELESTIAL" end end
    if type(profile.alertBuffs) ~= "table" then profile.alertBuffs = {} end
    for k, v in pairs(ns.defaults) do
        if rawget(profile, k) == nil then
            if type(v) == "table" then                       -- (a table of its own: never the defaults' table, shared by every profile)
                local copy = {}
                for kk, vv in pairs(v) do copy[kk] = vv end
                v = copy
            end
            profile[k] = v
        end
    end
    if type(profile.pos) ~= "table" then profile.pos = {} end
    if type(profile.scale) ~= "table" then profile.scale = {} end
    -- Retired standalone cooldown row; keep cooldownSpells for pulse and timeline.
    profile.pos.cooldowns, profile.scale.cooldowns = nil, nil
    if type(profile.panelShow) == "table" then profile.panelShow.cooldowns = nil end
    return profile
end

-- 13.0.1: the ready-made bag sections are on by default now. A profile saved before then holds the old
-- default (all six off) as its own value, so once per profile: all six still off means they were never
-- touched, and they are switched on; any one of them on means the player chose, and all six stay as they
-- are. The mark (bagSections1301) keeps it to once, and a profile made since is only marked.
local BAG_SECTION_KEYS = { "bagSecUpgrades", "bagSecSets", "bagSecBoE", "bagSecMats", "bagSecConsumables", "bagSecRecipes" }
function ns.MigrateBagSections(profile)
    if type(profile) ~= "table" or profile.bagSections1301 then return false end
    profile.bagSections1301 = true
    for _, k in ipairs(BAG_SECTION_KEYS) do
        if profile[k] ~= false then return false end
    end
    for _, k in ipairs(BAG_SECTION_KEYS) do profile[k] = true end
    return true
end
-- Said once after login when the sections were switched on, never during a fight (then after it).
local sectionsWait
function ns:BagSectionsNote()
    if not ns.bagSectionsMoved then return end
    if InCombatLockdown() then
        if not sectionsWait then
            sectionsWait = CreateFrame("Frame")
            sectionsWait:SetScript("OnEvent", function(self, event)
                if event ~= "PLAYER_REGEN_ENABLED" or InCombatLockdown() then return end
                self:UnregisterEvent("PLAYER_REGEN_ENABLED")
                ns:BagSectionsNote()
            end)
        end
        sectionsWait:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    ns.bagSectionsMoved = nil
    -- (another bag add-on shows the bags: our sections aren't what the player sees)
    if ns:ConflictFor("bagWindow") then return end
    ns:Print("Your bags now sort items into sections (upgrades, sets, materials and more). Turn them off in /fgui > Bags and items.")
end

-- Recovery records must not expire automatically: their contents may include modern history.
-- Retain the legacy entry point for callers, but require an explicit future recovery workflow to delete.
function ns.PruneBeforeProfiles() return false end
function ns:InitDB()
    if ns.db then return ns.db end
    if type(FantasyGlassUIDB) ~= "table" then FantasyGlassUIDB = {} end
    local root = FantasyGlassUIDB
    ns.freshInstall = type(root.profiles) ~= "table" and next(root) == nil      -- nothing saved yet: a first run
    if type(root.profiles) ~= "table" then
        -- Settings from before profiles (before 9.0) are not read any more since 12.0: they start
        -- afresh, and say so once.
        if next(root) ~= nil then
            -- A missing profile table cannot establish the age of the database. Preserve every
            -- unrelated root in place (including future/unknown stores), and keep damaged profiles.
            if root.profiles ~= nil and root.damagedProfiles == nil then root.damagedProfiles = root.profiles end
            ns.settingsReset = true
            ns.freshInstall = true                             -- (so the setup opens, as on a first install)
        end
        root.profiles = { Default = {} }
    end
    if ns.PruneBeforeProfiles then ns.PruneBeforeProfiles(root) end
    if type(root.chars) ~= "table" then
        if root.chars ~= nil and root.damagedChars == nil then root.damagedChars = root.chars end
        root.chars = {}
    end
    if type(root.profiles.Default) ~= "table" then
        if root.profiles.Default ~= nil and root.damagedDefaultProfile == nil then root.damagedDefaultProfile = root.profiles.Default end
        root.profiles.Default = {}
    end

    local key = ns:CharKey()
    local name = root.chars[key]
    if type(name) ~= "string" or type(root.profiles[name]) ~= "table" then
        local own = (name == nil) and ns.NewCharacterProfile and ns:NewCharacterProfile(root, key)     -- a new character: a copy of your main's (AltSetup.lua)
        name = type(own) == "string" and type(root.profiles[own]) == "table" and own or "Default"
        root.chars[key] = name
    end
    if ns.NoteCharacter then ns:NoteCharacter(root, key) end
    if ns.TakeBackups then pcall(ns.TakeBackups, ns, root) end       -- (Safety.lua: before anything of this session changes them)
    if ns.nexusStorage then ns.nexusStorage.invalidateOwner() end
    ns.root, ns.profile = root, name
    local profile = root.profiles[name]
    -- FillDefaults resolves retired theme keys via CelestialFor. Record the original
    -- theme/accent pair first, or the active profile loses its one-time migration notice.
    -- Keep the intentional design reset for pre-Glass profiles before retirement migration.
    local retireFirst = profile.design == 4
    if retireFirst and ns.MigrateRetiredThemes then ns.MigrateRetiredThemes(root) end
    ns.db = ns:FillDefaults(profile)
    if ns.MigrateBagSections(ns.db) then ns.bagSectionsMoved = true end      -- (told after login: ns:BagSectionsNote)
    if not retireFirst and ns.MigrateRetiredThemes then ns.MigrateRetiredThemes(root) end
    -- Does this client refuse add-ons any buff/debuff data during combat? Remembered once found out.
    if root.aurasLocked == nil then
        local ok, _, _, _, toc = pcall(GetBuildInfo)
        if ok and toc == 16001 then root.aurasLocked = true end        -- WoW Forever: confirmed in game
        if ns.IsRetail then root.aurasLocked = true end                 -- (17.0) retail 12.x: the same aura restrictions in a fight
    end
    ns.aurasLocked = root.aurasLocked and true or false
    return ns.db
end

function ns:After(sec, fn)
    if self.startingModule and self.TrackStartupResource then
        local pending = self:Guard("Delayed module work", fn)
        fn = function(...)
            local call = pending
            pending = nil
            if call then call(...) end
        end
        self:TrackStartupResource(function() pending = nil; return true end)
    end
    if C_Timer and C_Timer.After then return C_Timer.After(sec, fn) end
    local f, t = CreateFrame("Frame"), 0
    return f:SetScript("OnUpdate", function(self, e)
        if not fn then return end
        t = t + e
        if t >= sec then
            local call = fn; fn = nil
            pcall(self.SetScript, self, "OnUpdate", nil)
            call()
        end
    end)
end

-- Class colors. A player's own choice (Class Colors tab) wins over the game's color. The game's
-- RAID_CLASS_COLORS table is only ever read, never changed, so nothing else is affected.
ns.classOrder = { "WARRIOR", "PALADIN", "HUNTER", "ROGUE", "PRIEST", "SHAMAN", "MAGE", "WARLOCK", "DRUID",
                  "DEATHKNIGHT", "MONK", "DEMONHUNTER", "EVOKER" }

function ns:DefaultClassRGB(class)
    local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if c then return c.r, c.g, c.b end
end

function ns:ClassRGB(class)
    local custom = class and ns.db and ns.db.classColors and ns.db.classColors[class]
    if type(custom) == "table" and type(custom[1]) == "number" and type(custom[2]) == "number" and type(custom[3]) == "number" then
        return custom[1], custom[2], custom[3]
    end
    return ns:DefaultClassRGB(class)
end

-- A unit's class color, or nothing. The game sometimes hands add-ons a unit it will not let them ask
-- about (a "hidden" unit, as a tooltip can carry): asking would raise an error, so such a unit simply
-- has no color as far as we are concerned.
function ns:ClassColor(unit)
    if ns:IsSecret(unit) or not unit then return end
    local ok, isPlayer = pcall(UnitIsPlayer, unit)
    if not ok or not ns.Yes(isPlayer) then return end
    local okC, _, class = pcall(UnitClass, unit)
    if okC and type(class) == "string" and not ns:IsSecret(class) then return ns:ClassRGB(class) end
end

-- Color-blind aid: one letter for a debuff's type, when the game lets us read it.
ns.DISPEL_LETTER = { Magic = "M", Curse = "C", Poison = "P", Disease = "D" }
function ns:DispelLetter(kind)
    if ns:IsSecret(kind) or type(kind) ~= "string" then return "" end
    return ns.DISPEL_LETTER[kind] or ""
end

-- Reading buffs and debuffs ---------------------------------------------------------------------------
-- Some clients refuse add-ons any aura data while in combat ("Auras cannot be accessed when secret
-- while tainted"). ns.GetAura never raises that error: it returns nil instead, stops asking until
-- combat ends, and remembers that this client behaves that way so the add-on can adapt at next login.
ns.auraLock = false
local auraLockAt = 0
local auraBack = {}
function ns:OnAurasBack(fn) auraBack[#auraBack + 1] = fn end

function ns.GetAura(unit, index, filter)
    local read = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    if not read then return nil end
    if ns.auraLock then
        if InCombatLockdown() or GetTime() - auraLockAt < 2 then return nil end
        ns.auraLock = false
    end
    local ok, aura = pcall(read, unit, index, filter)
    if ok then return aura end
    ns.auraLock, auraLockAt = true, GetTime()
    if type(FantasyGlassUIDB) == "table" and not FantasyGlassUIDB.aurasLocked then
        FantasyGlassUIDB.aurasLocked = true
        ns:Print("This game client hides buffs and debuffs from add-ons during combat. After this fight, type |cffffff00/reload|r and Fantasy Glass UI will use the game's own buff frames (restyled) instead of its own.")
    end
    return nil
end

do  -- combat over: aura data is readable again, let the frames catch up
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_REGEN_ENABLED")
    f:SetScript("OnEvent", function()
        if not ns.auraLock then return end
        ns.auraLock = false
        for _, fn in ipairs(auraBack) do pcall(fn) end
    end)
end

-- What's new: shown once after an update (never on a first install, where the setup opens instead).
ns.whatsNew = {
    { "17.0.0", { "17.0's Remastered frames take over: your frame and target, party, raid, casts, auras and class resources, with health that shows even where the game hides the numbers.", "/fgui opens the 17.0 studio: nine designs, placements, portraits and a review step before anything is kept. /fgui move places your frames.", "Chat, bags, the minimap, the quest list and bars wear the design you pick in the studio.", "Nothing is lost: /fgui classic opens the classic settings and /fgui move more moves the rest." } },
    { "16.2.1", { "Switching Speech notes off now stops every note, including group notes, whisper peeks and your own emotes." } },
    { "16.2.0", { "Fewer, clearer settings: 39 switches are folded into checklists and choices, and every choice you made carries over.", "Hiding and shortening red error lines is now one setting, so the shorter lines can show.", "Selling junk and repairing start off for new players; if you had them on, they stay on." } },
    { "16.1.0", { "Turning every feature on no longer turns on reading aloud, and chat bubbles are only read for lines meant for you.", "Aura timers stay right after loading screens, and bars, meters, the swing timer and loot are steadier.", "/fgui bubbles why says what the chat bubble skin sees." } },
    { "16.0.1", { "Clicking a theme in the Look tab now puts it on, and the lettering you choose shows at once.", "Own artwork for the 15 newer Signature designs, and class emblems cut for each family.", "A new login splash and AFK screen: smoother, with more on the card.", "Eight newer designs have new colours, so no two look alike." } },
    { "16.0.0", { "15 more Signature designs, and the design mixer: /fgui theme mix.", "/fgui packs: your packs, versions and links; /fgui doctor says what to fix.", "Numbers over bars are white with an outline everywhere.", "New switches for frames, bars, chat, tooltips and move mode: all off until you turn them on in /fgui.", "Planner, Gold, Analytics and Workbench each gained new tools: see each pack's switches in /fgui." } },
    { "15.7.1", { "XP and reputation bars: the numbers are white with an outline, easy to read over the fill and the empty part." } },
    { "15.7.0", { "Planner and Gold missing? If you used them before 15.6, one chat note tells you where to get them back.", "Look tab: the text size hint now says 70 to 200, as /fgui textsize does, and long hints wrap inside their box.", "What's new: the 15.5.1 notes are back in this list." } },
    { "15.6.1", { "Class emblem: its glow no longer turns the Starcut portrait white; the sigil shows through." } },
    { "15.6.0", { "Fantasy Glass UI is now a core plus four optional packs on CurseForge: Planner, Gold, Analytics and Workbench. Install the ones you want.", "Planner and Gold are separate downloads now: once the packs appear on CurseForge, install them to get your route and gold tools back.", "15 Signature themes in Glass, Fantasy and Celestial, with new artwork; every earlier theme is under Legacy.", "The cooldown tracker's row of icons is gone; the cooldown pulse and timeline remain.", "Settings search finds exact names first and words in any order, and Home cards open their settings.", "Meters, nameplates and settings make room for larger text; party and raid size changes wait until combat ends." } },
    { "15.5.1", { "Buffs and debuffs: no more \"tainted\" error when Edit Mode updates; on WoW Forever they now move with the game's Edit Mode (Esc > Edit Mode).", "Action bars: no more cooldown error during fights; the cooldown numbers switch writes the game's setting only when it is off." } },
    { "15.5.0", { "Extras: /fgui extras lists every 15.0 and 15.5 extra by goal, /fgui extras pick lets you choose, and /fgui status shows what's on.", "Route: rebuild it after a death or a hearth, choose safer or faster, plan for the time you have, and /fgui guide left shows every quest left in the zone.", "Dungeons and raids: a readiness check, splits against your best run, a run card, and a raid roster with buff coverage and soft-reserve lists.", "Gold and characters: every profession on every character in /fgui profdash, a board for every alt, mail history and a shared shopping list.", "Fights: what you pressed and forgot after each fight, a cooldown timeline, party pet frames and casts worth interrupting.", "Look: a theme gallery in the game, themes by time of day or zone, and Starcut on the spellbook and talents.", "Help: guide steps said aloud, a glossary, a tutorial, a \"?\" on every window, and simple mode." } },
    { "15.0.0", { "Route and dungeons: plan from your own level and quest log, dungeons fitted into your route, grind spots, zone progress, hearthstone tips and route checkpoints.", "Gold and professions: /fgui profplan finds the cheapest way to a skill level with a shopping list, plus recipes, node timers, market alerts and posting presets.", "Bags and characters: /fgui bagspace frees the slots you need, /fgui find searches every character, and each alt gets a task list.", "Fights and groups: a rotation helper (off as it comes), proc alerts, a swing timer, boss frames, battleground timers, and following your party leader's route.", "Look: a theme maker inside the game (/fgui thememaker), four seasonal themes, layouts by role, cast bar and action bar styles, and new minimap shapes.", "Access and help: screen reader mode, text up to 200%, dyslexia spacing, a first-week coach for new players, /fgui quicksetup and a tour of the main windows.", "Reliability: /fgui selftest live and /fgui acceptance check the add-on in the real game, and Report a Problem includes them." } },
    { "14.6.0", { "Guide and route: professions, rested experience, danger and warnings on the route, pace per zone, reputation goals, guides anyone can write, and /fgui ask where is the nearest trainer.", "Gold: a ledger of where your gold went, a posting helper, the crafting queue with the cheapest place for each material, undercut warnings, repair forecasts and what your other characters could sell.", "Bags, mail and vendors: bags by worth, new-item glow, bag fill bars, bind marks, junk review, mail preview and vendor search.", "Goals and collections: the collector's planner, the gear plan, pet care, reagent watch, goal templates and dates, plus gold and streak records.", "Fights and groups: a ready check summary, pull check and pull bar, wipe review, colour-blind debuff letters, a compact threat meter for tanks and a healer raid layout.", "Safety: errors in plain words (/fgui errors), a feature stops itself after three errors (/fgui revive), and boss fights no longer trip chat and tooltip errors.", "Look and access: larger text to 175%, settings read aloud, a Minimal look, windows that snap together, white cast bar words on a pale fill, and a level plate that no longer shows when its badge is off.", "Improved timer reliability, plugin cleanup, and interface safety. Your existing settings and themes are preserved." } },
    { "14.0.3", { "Cast bar: the spell's name and time are dark on a pale accent, so they no longer vanish into the bar.", "Confirmation boxes (such as destroying an item) are their normal size again; the theme's decoration no longer stretched them." } },
    { "14.0.2", { "Bank: the + button for a new bank tab opens the game's own bank window, where its Purchase button buys the tab (buying it from our window was blocked by the game)." } },
    { "14.0.1", { "Fixed a Lua error when hovering things in the world during an encounter (attempt to compare local 'layer').", "An interrupted cast bar is now a deeper red instead of a pale glare, so its text stays readable." } },
    { "13.5.23", { "Chat bubbles: the words are easy-to-read light text, and the kind of speech (yell, party, raid, an NPC) colors the rim, tail and a soft glow instead.", "The name tab shows the speaker's class mark (an NPC's name in gold); Starcut adds cut gems on the corners and a glint, Fantasy a seal on the tail.", "New bubbles pop in and yells give a small shake (Chat bubbles pop in, in the Chat settings), and emoji the game can't draw no longer show as empty boxes." } },
    { "13.5.22", { "Fixed a Lua error (C_Item.IsEquippableItem) when the Open all button or a right-click in our bags used a slot that had just emptied." } },
    { "13.5.21", { "Starcut: with 3D portraits chosen, the diamond shows the portrait picture cut to its shape, so no square model sits in it. Out of Starcut, 3D stays the live model." } },
    { "13.5.20", { "Starcut: the 3D portrait is back inside the diamond (13.5.19 made it stick out past the diamond's sides)." } },
    { "13.5.19", { "Fixed a Lua error when a right-click menu opened from a list (Use of function 'CreateTexture' is disallowed): those menus are skinned without touching them.", "Starcut: the 3D portrait fills the largest square that fits in the diamond, instead of a small one in its middle." } },
    { "13.5.18", { "Fixed a Lua error from the game's minimap when new mail arrived." } },
    { "13.5.17", { "Class quests in the guides: a Skyborne druid gets the Windborne steps of the Great Cat Spirit, every class step shows only to the races that can take it, and no quest is listed twice." } },
    { "13.5.16", { "The built-in guides now include your class quests: pets, forms, totems, demons, stances and the rest, each chain at the level it opens. Only your class sees them, and Plan class quests in the planner window switches them off." } },
    { "13.5.15", { "The built-in guides now take you to each new flight master to learn its flight point, and the planner window's switches for dungeon runs, class quests and flight points hold for the guides too." } },
    { "13.5.14", { "Horde levelling guides: Orc and Troll, Tauren, Undead and Skyborne from 1 to 14, then Horde 14-60 with its dungeon quests. Each faction now sees only its own guides in the list." } },
    { "13.5.13", { "The Alliance 14-60 guide now takes in dungeon quests: The Deadmines, Blackfathom Deeps, The Stockade, Gnomeregan, Scarlet Monastery, Razorfen Downs, Zul'Farrak and Maraudon. Each has its quests, a group, the run and the hand-ins. Skip this dungeon in the guide's ... menu passes one; Dungeon quests in guides, in the planner window, passes them all. The guide's levels count none of them, so skipping costs you nothing.", "The Alliance 14-60 guide also goes through The Barrens and Mount Hyjal now, and takes in Wailing Caverns." } },
    { "13.5.12", { "Setup: the Quest guides switch sits in the empty space beside the last card, not over the Collecting and crafting card.", "With class emblems as portraits, mobs and other characters without a class show their 3D model instead of the flat picture." } },
    { "13.5.11", { "Nameplate bars keep the right color: a mob's bar no longer stays gray or green after a fight or after you change the color-blind setting, and always matches the game's own color when no threat color is on it." } },
    { "13.5.10", { "The Alliance 14-60 guide no longer starts with the Night Elves' boat note for everyone: only Night Elves see it, and everyone else starts on the Westfall quests." } },
    { "13.5.9", { "Lighter while you play: nameplates check only your target's plate for the target edge, closed windows and the info bar no longer do work every frame, buff icons out of sight are left alone, and the Celestial sky holds still during fights." } },
    { "13.5.8", { "Levelling guides for every Alliance race now come with the add-on: one for each start (Human, Dwarf and Gnome, Night Elf, Skyborne) from 1 to 14, then Alliance 14-60. Class and race quests are in, and you only see your own. Open the quest guides and pick one." } },
    { "13.5.7", { "Auction prices are kept again on WoW: Forever. The game gives no realm name there, and without one no price was stored, so tooltips, Sell now and Hold hints, and the gold ideas at the auction house had nothing to go on. Press Scan prices once to fill them. Scan prices and Worth selling now sit outside the auction house's right edge, clear of Auctionator's tabs." } },
    { "13.5.6", { "The Scan prices and Worth selling buttons now sit under the auction house window instead of on top of its search and filter buttons." } },
    { "13.5.5", { "The route planner works with Questie 12.16 again: it reads Questie's quests instead of planning only the quests in your log." } },
    { "13.5.4", { "Disenchant from our bags works now: with Disenchant or another spell waiting for an item, click the item in the bag window. (In 13.5.3 the game blocked that click.)" } },
    { "13.5.3", { "The rank bars in the professions book now fill neatly inside their box, with the text centred. On friendly nameplates in the Modern and Block styles, the name now sits above the health bar instead of being hidden behind it. And with Disenchant or another spell waiting for an item, clicking an item in our bags now uses the spell on it instead of picking the item up." } },
    { "13.5.2", { "Your damage over time and the target's other debuffs now show on the target and focus frames during a fight. Two new switches, both off until you turn them on: Always open the world map windowed (Quests and map) and Show the chat buttons (Chat and people)." } },
    { "13.5.1", { "Plan ahead, in the planner window: plan the next couple of quest hubs (as before), about 5, or about 10 for a whole session. The route also plans again when you take a quest, and on a kill or collect step the arrow points to the nearest mob you still need (with Questie). A number no longer covers a friendly player's name on its nameplate." } },
    { "13.5.0", { "Dungeon runs in your route: when a dungeon gives more experience than the quests near you, the route picks up its quests, finds a group and runs it. Switch it off in the planner window.",
                  "Class quests on time: a heads-up a level or two before, and the route stays where it can reach the start.",
                  "Your guides, route planner and gold records are now in your backups too. /fgui data shows what each part keeps, and /fgui data tidy offers to remove old records, always asking first.",
                  "Behind the scenes: after a game update, a quick check turns off any part the update broke until Fantasy Glass UI is updated (/fgui health). Two new switches, both off until you turn them on: Keep crash reports in Accessibility, and Help improve time estimates in the planner window. Nothing is ever sent by itself." } },
    { "13.0.2", { "Fixes: on nameplates the level no longer covers a friendly player's name, the game's orange threat flames no longer show above an enemy's bar, the class emblem fills the diamond portrait with no round disc or ring, chat bubbles lose the lighter box round their words, and the full-screen world map is no longer shrunk inside black borders." } },
    { "13.0.1", { "The bag window shows your bag slots when it opens (Slots hides them, and that is remembered), and its ready-made sections, such as Upgrades and Recipes, are switched on unless you already chose some. With Baganator, a one-time tip says where to find your bag slots." } },
    { "13.0.0", { "Quest guides: follow a route one step at a time, with a panel for the step you are on and an arrow that points the way. They are under Guide in /fgui.",
                  "The route planner: Plan my route works out which quests to take for your level, in what order, and when to fly, train or hand in, and plans again as you play. It finds quests through Questie when Questie is loaded.",
                  "The planner window (/fgui plan, or Planner on the guide panel) holds every setting for what it plans. Keep my route there leaves your route as it is until you ask for a new one.",
                  "Plan with a friend for one route that suits you both, or share your route as a plan code to read on the website.",
                  "Ways to make gold (Ctrl-click the minimap button): ideas for this character from selling, farming, gathering, crafting and the auction house. Go plans the trip and puts it on the guide panel.",
                  "Two new minimap buttons open the route planner and ways to make gold (each can be hidden).",
                  "The planner and the gold ideas are in two new folders. The planner loads when you first use it, and the gold ideas when you first use them or open the auction house (Gold ideas at the auction house, under Bags and items, switches that off). Leave both folders enabled.",
                  "Fixed: quests that WoW: Forever numbers differently from Questie are found in your quest log and tick off." } },
    { "12.4.1", { "Another add-on's full scan of the auction house, such as Auctionator's, is read for your prices too, the same way as Scan prices, and the button counts down from it.",
                  "Where this add-on has no price for an item, the tooltip shows Auctionator's or TSM's, with its name. Those prices are never kept, and give only Vendor it, never Sell now or Hold.",
                  "The Sell now, Hold and Vendor it description now says that every Vendor it hint is for common and uncommon items only." } },
    { "12.4.0", { "Scan prices, on the auction house: the whole auction house in one click, about every 15 minutes. It is read in small pieces and pauses in a fight.",
                  "Prices are kept for each realm and faction. Your old prices move in once, into the first auction house you open.",
                  "Sell now, Hold and Vendor it in item tooltips, and as a coloured square on the bag window. Vendor it is for common and uncommon items only, and bound items get no hint.",
                  "A neutral auction house shares its faction's prices, and connected realms keep separate prices." } },
    { "12.3.0", { "A new look for the settings window: calm and dark whatever your theme, with only your theme's accent color showing through, and clear lettering.",
                  "Settings sit in cards with a switch on each, and the list of categories down the left is tidier.",
                  "Themes are shown as a grid of pictures, with a large preview beside it.",
                  "High-contrast themes give the window a black-and-white version, and the Readable and Dyslexia-friendly lettering still apply.",
                  "Where things are in the window: search is in the header, Simple / All options at the top of the list, Reset in the footer, and your recent changes in the Undo button's tooltip. Click a theme to preview it; Use this theme wears it.",
                  "The buttons that reload the interface work again: the setup's Finish & reload and its language list, Use on a profile, Reset positions, Leave safe mode and /rl. If the game refuses, type /reload to finish." } },
    { "12.2.0", { "Read talk and quests aloud: what an NPC says, a quest's text and a book are read as they open. Read what I point at: a tooltip is read when the mouse rests on it.",
                  "Move through the game's windows with the keyboard: in NPC talk, quests, vendors, mail, loot and question boxes, Tab goes from button to button and Enter presses, with each choice said aloud if you like.",
                  "Keys for one hand: everything round W, A, S and D, or all on the number pad, with one button, and one to put your keys back (/fgui keys).",
                  "A celestial High contrast theme, and one button for the high-contrast theme of the family you use (/fgui contrast).",
                  "Still sky: the stars stay and the motion goes. And a wait before tooltips show, for a calmer screen." } },
    { "12.1.0", { "Accessibility is a category of its own in the settings, with Seeing, Hearing, Flashing and motion, Focus and calm, Reading aloud, Hands and keys, and Share, and a Comfort step in the setup.",
                  "Color vision for each kind: red-green, blue-yellow, or no color at all, where brightness and marks carry the meaning. Threat on nameplates gets a mark too, and your target can have a thick outline.",
                  "Captions for sounds: a line on screen for ready checks, whispers, queues, invites, boss emotes, raid warnings, loot rolls and your alerts. And a key that reads aloud the tooltip, the quest or the last whisper.",
                  "Two lettering styles made to be read: Readable (Atkinson Hyperlegible) and Dyslexia-friendly (OpenDyslexic), with a thicker outline round letters and a dark band behind messages if you want them.",
                  "Safe flashing, Calm mode, bigger controls, moving through the settings with the keyboard, and your accessibility settings as one line to share.",
                  "Made for WoW: Forever alone: everything the add-on calls is the game's own. Talent builds use Forever's loadouts, and the talent set buttons, pet happiness and debuff colors now show." } },
    { "12.0.0", { "A new settings window: the categories down the left, Home with a card for each, and every setting on a line of its own that says what it does. The search tells you where each setting lives, and Undo takes back your last change.",
                  "Simple or All options, at the top: the settings most players look for, or every one. The search always finds them all.",
                  "A new setup in four steps: how you play (your role and what you enjoy), your look, and what you chose. It can also keep the game's own frames and only restyle them.",
                  "Accessibility, in one place: color-blind safe colors with dots for item quality, reduce motion, a second high-contrast theme (Fantasy) and three text sizes.",
                  "Settings from before profiles (versions before 9.0) are no longer read: they start afresh, and the setup opens." } },
    { "11.18.0", { "Report a problem: the window now also gives the Discord invite, so you can attach the saved report in #bug-reports there instead of using the form.",
                  "The add-on's own action bars do far less work while you stand still, and macro icons that change with Shift, Ctrl or Alt now change at once.",
                  "Forgetting a deleted character in the characters list now clears everything else kept for it too: its stats, farming, gold history, cooldowns and the rest.",
                  "A farming session stopped with nothing made says so, and one under a minute stays out of the weekly recap. /fgui buttons is in /fgui help." } },
    { "11.17.4", { "Fantasy Glass UI has a Discord server for help, ideas and sharing themes: the Discord button at the foot of the settings window, or /fgui discord, gives you the invite to copy." } },
    { "11.17.3", { "The add-on has a website: fantasyglassui.com, with every theme, switch and command, and a theme maker. /fgui website gives you the address to copy." } },
    { "11.17.2", { "Fixes: nameplates on name-only plates, the group gear check and your own inspect window, item goals counted on every character, and the upgrade notice putting on the right copy." } },
    { "11.17.1", { "Polish: several upgrades looted at once wait their turn, a notice goes once the item is worn, and a goal already reached says so when you set it." } },
    { "11.17.0", { "Loot an upgrade and a notice offers to put it on; for a ring or a trinket you choose which one it replaces.",
                   "Milestones: your 1,000th kill, 100th quest, first boss and more get a short notice, and a list on the stats page.",
                   "Boss guide: when you target or pull a boss, its abilities from the dungeon journal show under your boss note." } },
    { "11.16.0", { "Roll advice: the loot roll window lights the button to press and says why - Need for a wish or an upgrade, Pass for gear you can't use.",
                   "A group gear check: /fgui gear lists everyone in your group with their item level, the lowest first, and the group's average.",
                   "Lifetime stats: /fgui stats gives totals for this character and all of them - time played, quests, kills, gold, loot, bosses and runs.",
                   "Our own nameplates: the health bar is the add-on's, on a black backing, with the level in its color beside the name.",
                   "One record of best times: the boss timer's new-best lines now agree with your run log, which also keeps how long each boss fight took." } },
    { "11.15.0", { "A loot wishlist: click an item in the loot browser to star it, and you are told when it drops, comes up in a roll, or a boss that drops it is your target. /fgui wish lists them.",
                   "Point at a boss: its tooltip lists what it drops that you want or that would be an upgrade for you.",
                   "Quest mobs: nameplates mark the mobs you still need for a quest, with how many are left.",
                   "Starcut windows and tooltips: their corners cut with a fine rim, and stars on big windows." } },
    { "11.14.1", { "Lighter: the add-on does less while you play, in and out of a fight.",
                   "Farming: the first two minutes show what you have made so far, not a guess at an hour; right-click the whose-upgrade list to put it away." } },
    { "11.14.0", { "Starcut reaches the rest of the screen: action buttons and bag slots are cut like gems, their cooldowns to match, and the minimap can be a diamond (Features tab).",
                   "Whose upgrade: in a group, a boss drop shows whose upgrade it is, and by how much, among players with the add-on - before anyone rolls.",
                   "A run log: /fgui runs keeps your dungeon and raid times, kills, wipes, deaths and loot, with a best time for each place.",
                   "Farming by zone: /fgui farm zones lists your best farming spots by gold an hour, and whether your latest time there was up or down.",
                   "Goals: gold on all your characters, a level and a mount join the goals panel; an item counts on every character and says where it drops.",
                   "Nameplates: the threat color is on the plate's edge too, so a tank sees which mob is slipping." } },
    { "11.13.0", { "Starcut reaches every bar: your cast bar, the class resource (its dots become small diamonds), raid frames, nameplates, timers, experience and totems.",
                   "Screenshot mode: /fgui showcase fills every frame with a picture-worthy sample (a boss with a breath on its way, a party of four) and clears the screen of everything else.",
                   "A loot browser: /fgui drops lists what each boss dropped while you were there, raid by raid, with the upgrades for you first.",
                   "A threat meter of its own: in a group, who has how much threat on your target, and a warning color as you near the top.",
                   "Farming sessions: /fgui farm shows the time and what you make an hour, in gold and in loot, and each session counts in your weekly recap.",
                   "Gear sets: the set you wear is named over your player frame, /fgui set <name> puts one on, and the first five sets can have keys." } },
    { "11.12.0", { "A new look for your unit frames, Starcut: bars cut to points that glow in their own color, a diamond portrait with stars on its points, and the name above the bars.",
                   "Prefer the box? Look tab, Frame style: Classic brings it back at once.",
                   "Open windows do far less work: the character window, vendor, mailbox, auction house, collections and every scrolling list are looked over more cheaply while they are open." } },
    { "11.11.0", { "A login briefing: a few seconds after you log in, one small window says what is waiting: crafts ready, mail on your other characters, lockouts reset, rested experience, jobs left. /fgui briefing shows it again.",
                   "Skill-ups on the profession window: the recipes that still give skill points, best first, with what each needs.",
                   "Your weekly recap: what each character did last week, gold, time, levels, raids and best loot (/fgui recap).",
                   "Celestial themes take the place of Runic: 38 night skies with twinkling stars, constellations and shooting stars. A Runic theme you use becomes the Celestial one made from it.",
                   "The minimap is a star chart on Celestial themes, with the sun or moon by the game's clock; and twelve more accent colors, 31 in all.",
                   "An Interface size slider beside Text size on the Layout tab, and /fgui uisize and /fgui textsize.",
                   "Polish: tooltips on the option buttons and size sliders, the new tools in the Tools menu and as key bindings, and long list lines shown in full under the mouse.",
                   "The whole add-on polished, file by file: everything it shows is translated, every message is a full sentence, and commands say what they did or why not." } },
    { "11.10.0", { "Player tooltips are yours to choose: hide the title, realm, guild, level line, faction, PvP or health bar, and add their role, whether they are your friend or guild mate, and their health in numbers. Features tab, under Player tooltips.",
                   "Player tooltips can also be put away during fights; hold Shift to see one anyway.",
                   "Every tooltip now wears your theme: glass, leather and gold, or carved stone with rune-studs. The health bar under it takes the player's class color.",
                   "The spellbook's section headings are tidied, and the help (/fgui help) is sorted into proper groups.",
                   "After each vendor visit, one line in chat says what you sold, bought and repaired, and what it came to.",
                   "In the bag window, right-clicking at a vendor sells the item, gear too; at the bank it stores it." } },
    { "11.9.1", { "Polish: the setup's themes show their pictures too, and Runic themes no longer carry their family's name there; the home key works less while you cast.", "/fgui help opens a window you can search, and the Tools menu is sorted into groups.", "The death recap names the kind of damage; boss notes can be deleted from the list; group practice shows a banner.", "Asked for during a fight, Equip best, Sort bags and talent builds happen when it ends; a mistyped command suggests the right one.", "Every message is now translated; /fgui reset asks first and keeps a backup; five new key bindings." } },
    { "11.9.0", { "Runic themes now carry runes everywhere: carved class emblems on stone, a band of runes round the minimap, and carved edges on the action buttons.",
                  "The Look tab shows a small picture of each theme; point at one for a larger card.",
                  "/fgui check new tries each feature added since 11.6 and reports what works." } },
    { "11.8.1", { "Fixed: the language list showed only one language's name (11.8.0)." } },
    { "11.8.0", { "A third family of themes: Runic. 38 themes of carved stone with an engraved edge and runes glowing in the accent color (Look tab, or the setup).",
                  "Fixed: Korean and Chinese showed as empty boxes in the language list." } },
    { "11.7.0", { "Am I ready? (/fgui ready me), boss notes (/fgui bossnote), a death recap (/fgui death), and a home key for the best way home.",
                  "Your settings are backed up before each update and once a day (/fgui backup), and each profile keeps a list of your changes to undo (/fgui history).",
                  "Whole-UI packs to share (/fgui pack), Tank, Healer and Damage templates on the Profiles tab, and an auction house helper.",
                  "The setup has \"Coming from another UI?\", /fgui perf fight measures a whole fight, and /fgui perf load shows what each feature costs." } },
    { "11.6.0", { "Group practice (/fgui testgroup): made-up group mates, to see group cooldowns, the interrupt rotation and buff coverage on your own.",
                  "Arena enemy frames with their trinket, interrupt and dispel cooldowns; upgrade arrows on loot rolls, quest rewards and the game's bags; Equip best (/fgui equipbest).",
                  "A new character gets its own copy of your main's setup, fitted to its class (/fgui main chooses your main).",
                  "The execute line only shows on enemies, and the translations load only for players who use another language than English." } },
    { "11.5.0", { "Interrupt rotation, a class resource you design, professions on all your characters (/fgui crafts), a key binding sheet (/fgui keys) and buff coverage on raid frames.",
                  "A layout for each screen size, quiet mode (/fgui quiet), Simplified Chinese, and a tidier Features tab with 11 sections." } },
    { "11.4.5", { "Fixed: cutscenes were covered by a dark window frame." } },
    { "11.4.4", { "Fixed: the Fantasy Glass action bar buttons did nothing when clicked or pressed in 11.4.3." } },
    { "11.4.3", { "Fixed: the game's stance bar refused in fights (\"Interface action failed\") while the Fantasy Glass action bars are on. Their buttons now keep themselves up to date." } },
    { "11.4.2", { "With the Fantasy Glass action bars on, the stance bar is one of ours too, and the game's own is no longer refused in fights (\"Interface action failed\")." } },
    { "11.4.1", { "Fixed: pointing at a Fantasy Glass action bar button during a fight counted as a failed action (\"Interface action failed\")." } },
    { "11.4.0", { "Sort bags by your bag sections (/fgui sort), reputations and currencies on all your characters (/fgui reps), and mount and pet buttons.",
                  "Send a talent build to another player (/fgui talents send), and goals of your own and achievements on the goals panel (/fgui goal add)." } },
    { "11.3.1", { "Fixed: more \"Interface action failed\" messages in fights, from the game's stance bar, action bars and buff rows that you have moved." } },
    { "11.3.0", { "Group cooldowns: who in your group has a battle res, an interrupt or a big cooldown ready (Features tab).",
                  "Send your layout, profile or theme to another player: /fgui send <name>, or the Profiles tab.",
                  "A totem bar for Shamans, and an aura designer on the Bars and frames tab (Auras)." } },
    { "11.2.8", { "Finishing the setup always reloads the interface, so everything you chose is in place at once." } },
    { "11.2.7", { "Fixed: \"Interface action failed because of an AddOn\" during fights and reloads, from the game's bars and buttons the add-on hides." } },
    { "11.2.6", { "New switch: hide the game's raid manager, the panel on the left edge of the screen in a group (Features tab, Combat and groups)." } },
    { "11.2.5", { "Health, mana and XP as numbers are switches on the Features tab (Frames) now.",
                  "Fixed: the buttons along the top of the Layout tab overlapping." } },
    { "11.2.4", { "Bag rules and Mail rules are sections of the Features tab: ready-made bag sections to switch on, and a switch for each material to mail, with who it goes to." } },
    { "11.2.2", { "Your rules on the Tools tab: bag rules, mail rules, checklist jobs and talent builds, made and changed without typing commands.",
                  "The Profiles tab is one page again." } },
    { "11.2.3", { "Fixed: abilities on the Fantasy Glass action bars could not be used, by click or by key.",
                  "Player tooltips are back to how they were before 11.1." } },
    { "11.2.0", { "\"Tools\" on the Menu button: every tool window in one small panel, without opening the options.",
                  "Pull and break timers for the group (/fgui pull, /fgui break), a battleground helper, a raid composition panel (/fgui comp) and holidays on your checklist (/fgui events).",
                  "Bag rules (/fgui bagrules), mail rules (/fgui mailrules), talent builds (/fgui talents), a preview of shared strings, pixel-perfect scale and a round minimap." } },
    { "11.1.0", { "Choose which of the add-on's own action bars you use: \"Use this bar\" on the Bars and frames tab.",
                  "A nameplate designer and a raid frame designer, on the Bars and frames tab.",
                  "A checklist of your own daily and weekly jobs for each character, cleared at the resets (/fgui checklist)." } },
    { "11.0.0", { "Fantasy Glass action bars: eight bars of our own, each with its own buttons, rows, size and spacing, set without the game's Edit Mode (Features tab, off until you choose them).",
                  "A frame designer for every unit frame, and the Bars tab is now Bars and frames.",
                  "Layout gallery (/fgui gallery), custom alerts and spoken alerts (Combat tab), a live self-test (/fgui selftest), and an API for other add-ons." } },
    { "10.9.0", { "A short tour of the interface (/fgui tour), and What's this? mode: point at any panel to see which feature made it (/fgui whatsthis, or set a key).",
                  "New: where to level next (/fgui level), profession cooldowns on all your characters (/fgui profcd), and a performance view (/fgui perf).",
                  "Four more languages: Italian, Portuguese, Russian and Korean." } },
    { "10.8.0", { "The Look tab is shorter: accent, lettering, the game menu and bars, your own theme and the new Theme by place are one section, Accent and style.",
                  "New: a session card (/fgui session), quest rewards on the tracker, a ready-check report, rares remembered on the world map (/fgui rares), a crafting queue (/fgui queue) and a goals panel (/fgui goal).",
                  "New, off until you choose them (Features tab): a cooldown timeline, combat text in your lettering and a login splash." } },
    { "10.7.0", { "Fourteen more game settings as switches (Features tab, Game settings): auto loot, loot window at the mouse, auto self-cast, nameplates from further away, stacking nameplates, a camera that stays where you turn it, clear weather, a lower frame rate when tabbed out, no tutorial pop-ups, profanity filter off, mute the music or ambient sounds, no gray screen when dead, and less screen glow. Switching one off puts the game's setting back." } },
    { "10.6.2", { "The white streak of light that passed over the class emblems is gone." } },
    { "10.6.1", { "The class sigils inside the medallions are animated again, each with its own loop: swords meeting, a bow drawn and loosed, a lightning bolt crackling, and the rest.",
                  "The Hunter's arrow has real feathers now, and the Warlock's flame is back as it was." } },
    { "10.6.0", { "New class emblems, made for Fantasy Glass UI: each class's sigil on a glass disc, with a glow that breathes, a ring in your accent color that turns, motes of light circling it and a shine passing over. They are moved by the game itself, so they no longer stop on one frame.",
                  "Class colors are now part of the Look tab, together with the portrait choice, in one section: Portraits and class colors. /fgui colors still opens it." } },
    { "10.5.1", { "The Layout and Tools tabs are back to how they were: everything on one page, without a list of sections. The other tabs keep the list down the left." } },
    { "10.5.0", { "Every tab of /fgui now works like the Features tab: its sections are listed down the left, and the one you choose is shown by itself. The window is a little wider to make room.",
                  "Click casting has moved into the Combat tab, as its own section. /fgui clickcast still takes you straight there.",
                  "Fixed: the animated class emblems on portraits stopping after a while. /fgui check has a line that says whether they are running." } },
    { "10.4.3", { "Fixed, this time for good: buttons in the Add-ons panel that looked grayed out. Most minimap buttons lock the layer they are drawn on, so they stayed behind the panel; they are now unlocked, brought forward and locked again." } },
    { "10.4.2", { "/fgui buttons lists the buttons gathered into the Add-ons panel and how the game is drawing each, for tracking down one that looks grayed out." } },
    { "10.4.1", { "Fixed: some of the buttons in the Add-ons panel under the minimap looked grayed out. They were sitting behind the panel's dark backing; every gathered button is now in front of it and solid." } },
    { "10.4.0", { "A Bars tab in /fgui: each action bar has its own size, opacity and rule for when it shows (always, when pointed at, in or out of combat, with a target, never), its own key text and macro names, and its rows, buttons, button size and spacing.",
                  "A Guide tab: quest guides are coming soon." } },
    { "10.2.0", { "The options window has a new, lighter look: the Features tab shows one section at a time, with the sections listed down the left and a card that says what the switch under the mouse does. Tabs are plain names with a line under the open one, and every tick box is now a switch.",
                  "Fixed: a piece unticked in the info bar's list (gold, frame rate, the clock...) stayed on the bar." } },
    { "10.1.0", { "A Tools tab in /fgui: a button for every window, your lists (buff reminders, hidden buffs, keywords, restock) with Add and remove, fonts and textures from other add-ons, and suggestions for your class.",
                  "Ask the guide: type a question at the top of the Tools tab, or /fgui ask how do I move the bars, and it points you to the switch or command." } },
    { "10.0.0", { "Fifty-eight additions. On the Features tab: a missing buff reminder, a travel bar, a boss timer, a flight timer, fishing mode, a whisper window, keyword alerts and more - most are off until chosen.",
                  "New commands, all listed by /fgui help: /fgui way 45 62, /fgui note, /fgui recent, /fgui rolls, /fgui gold, /fgui loot, /fgui restock, /fgui notepad, /fgui todo, /fgui calc. Bind a key to your best healing potion, your food or a mount in the game's key bindings.",
                  "Thirty more themes - fifteen glass and fifteen fantasy - and fifteen more lettering styles, on the Look tab (/fgui look)." } },
    { "9.8.0", { "Quest marks on nameplates, a ready check alert, and a pulse when a tracked ability comes off cooldown.",
                 "/fgui alts lists your characters with their gold; /fgui timer 5m tea starts a countdown. A consumables bar that fills itself from your bags is on the Features tab, off until chosen." } },
    { "9.7.0", { "Damage meter: point at a row for that player's abilities, and right-click the heading through earlier fights too.",
                 "Vendors mark what you already know. New, off until chosen: combat start and end alerts, bind-on-pickup loot confirmed when alone, role checks accepted, and a movement speed piece for the info bar." } },
    { "9.6.0", { "The damage meter has more views: damage taken, absorbs, interrupts, dispels, deaths and plain totals. Click its heading, or roll the mouse wheel over it. Your own row is marked, and Shift-right-click resets it.",
                 "The raid tools have ground markers. New, each off until chosen (Features tab): the meter opening itself in combat, gear sets that follow your talent set, invites by whisper, declining duels." } },
    { "9.5.6", { "An action bar you have moved now stays where you put it during a fight, instead of jumping to the game's default place until the fight ends.",
                 "Target markers in the raid tools work again (the game had started blocking them), and the panel opens in combat.",
                 "The chat typing bar is back under the chat box, so the chat tabs can be clicked while you type. (\"Chat: typing bar above the chat\" puts it back on top.)",
                 "The crafting bar in the profession window is now in our style, and shows the profession's own icon (so does the cast bar while you craft)." } },
    { "9.4.2", { "The damage meter is now a drawer that comes out of the side of the chat box: bars reading damage per second, and under them who has threat on your target. The small tab on its edge (or /fgui meter) tucks it away.",
                 "To have it as a window of its own again, switch off \"Damage meter: drawer on the chat box\" on the Features tab." } },
    { "9.3.0", { "Chat history now covers every chat tab (it was the main tab only) and has its own switch.",
                 "New on the Features tab, each off until chosen: Greed on green items, and a \"Game settings\" section (camera distance, error voice, sound when tabbed out, screenshot quality)." } },
    { "9.2.0", { "A button for each of your saved gear sets, under the character window: one click puts a set on.",
                 "Off until chosen, on the Features tab under \"Done for you\": stand up or dismount when an action needs it, accept resurrections, accept summons." } },
    { "9.1.1", { "Fixed: the quest tracker and the bag window tried to resize or reopen themselves during combat, which the game refuses and counts against the add-on (\"Interface actions failed\" in the add-on list).",
                 "/fgui blocked lists anything the game has refused, and where it came from. The self-check shows it too." } },
    { "9.1.0", { "The options, the setup and the self-check now load only when you open one of them, so the add-on uses less memory the rest of the time.",
                 "The add-on is now two folders: FantasyGlassUI and FantasyGlassUI_Options. Keep both.",
                 "/fgui memory shows how much memory is in use." } },
    { "9.0.0", { "A release about finish. The Features tab is organized into sections under headings.",
                 "Leftover English text (tooltips, the XP bar's tooltip, the quest log) follows your language.",
                 "/fgui help lists every command; /fgui check no longer shows older game functions as missing." } },
    { "8.12.0", { "Inspecting someone shows the item level of each piece and their average.",
                  "Player tooltips show guild rank; a switch adds item and spell IDs.",
                  "A chime when a quest objective is finished, and a coin on junk in the bag window." } },
    { "8.11.0", { "Drag the game's own windows; each opens where you left it.",
                  "Character window: how worn each piece is, and your average item level.",
                  "New switches on the Features tab: class-colored names in chat, a Learn all button at trainers, Alt-click to buy a stack, a rare spawn alert, 12-hour and server-time clocks.",
                  "Off until chosen: follow the reputation you earn, repair from guild funds, pick the only choice in a conversation." } },
    { "8.10.0", { "A small frame for what your focus is targeting.",
                  "Your name is picked out in chat when someone else says it, with an optional sound." } },
    { "8.9.0", { "Choose what the info bar shows: right-click it, or \"Info bar pieces\" on the Layout tab.",
                 "Keep and sell lists for selling junk: Alt-click an item in the bags, or /fgui sell and /fgui keep.",
                 "Your other characters are listed beside the mail window: click one to address a letter to it.",
                 "A combat timer for every role (Features tab, off until chosen)." } },
    { "8.8.0", { "Undo in move mode: the Undo button on the bar at the top, Ctrl+Z, or /fgui undo.",
                 "Dragged panels snap to the edges of other panels.",
                 "New switches on the Features tab: key text and macro names on action buttons, a ring round the mouse pointer, and a quieter red error line." } },
    { "8.7.0", { "The group finder is restyled to match the other windows.",
                 "Each panel can show always, only in combat, only out of combat, or only with a target: right-click it in move mode.",
                 "A search box at the bottom of the options finds a setting on any tab.",
                 "You are told when someone in your guild or group has a newer version." } },
    { "8.6.0", { "Helpers, each off until you choose it (Features tab): accept invitations from friends and guildmates, faster looting, type DELETE for you, skip cutscenes you have seen.",
                 "Coordinates on the world map, a \"BoE\" tag on unbound gear in your bags, and nameplate size sliders on the Layout tab.",
                 "Safe mode: /fgui safe reloads with every feature off, for when something has gone wrong." } },
    { "8.5.0", { "Seventeen more themes: eight glass (Glacier, Amethyst, Lagoon, Honey, Storm, Coral, Jade, Nebula) and nine fantasy (Dragonfire, Moonlit, Verdigris, Autumn, Twilight, Plague, Steel, Sunwell, Rosewood).",
                 "Ten more lettering styles: Clean, Tech, Terminal, Scholar, Slab, Manuscript, Celtic, Gothic, Calligraphy, Poster.",
                 "The Look tab scrolls with the mouse wheel, so everything has its own button." } },
    { "8.4.9", { "The XP bar shows how far through the level you are: a percentage, or the amounts with \"XP as numbers, not %\" on the Combat tab." } },
    { "8.4.7", { "Mana and other resources can be shown as amounts: \"Mana & resources as numbers, not %\" on the Combat tab.",
                 "Fixed: resource text was blank on clients that hide the amounts all the time.",
                 "Fixed: the Layout tab ran into the buttons at the bottom, and the Language button covered the profile name." } },
    { "8.4.5", { "The resource percentage now shows on every unit frame with a power bar, and on nameplates." } },
    { "8.4.4", { "Your frame and your target's show mana, rage, energy and other resources as a percentage on the power bar." } },
    { "8.4.3", { "Nameplates show health on their bar, and the role HUD follows the \"Health as numbers\" choice too." } },
    { "8.4.2", { "Unit frames can show health as an amount instead of a percentage: \"Health as numbers, not %\" on the Combat tab." } },
    { "8.4.1", { "Choose the language yourself: on the setup's first step, with the Language button at the top of the options, or with /fgui language." } },
    { "8.4.0", { "A minimap button opens these options (left-click) or starts moving panels (right-click).",
                 "Boss frames, and our own breath and fatigue bar.",
                 "New, and off until you choose it: use items from the bag window in combat (Features tab).",
                 "German, French and Spanish for the main labels." } },
    { "8.3.0", { "Chat bubbles redrawn in the theme's own style: glass panes or fantasy panels, each with a proper tail and a name tab.",
                 "Fixed chat bubbles showing as a flat block of the rim color on fantasy themes." } },
}
local function VersionNumber(v)
    local a, b, c = tostring(v or ""):match("^(%d+)%.(%d+)%.?(%d*)")
    return (tonumber(a) or 0) * 10000 + (tonumber(b) or 0) * 100 + (tonumber(c) or 0)
end
-- (14.0, Starcut 196, theme 96) The 14.0 notes, written ahead of the release, grouped by the start of each line.
-- They join the list above only once the add-on's version is 14.0 or later, so a 13.5 build never shows them
-- (nor does the website's Latest version box: site-src/tools/make_news.py reads them the same way). `tour`: the
-- patch notes window offers "Take the tour" (Insight.lua, ns:StartWhatsNewTour).
ns.whatsNewNext = { "14.0.0", {
    "Themes: every theme redrawn, over 40 new ones (the elements, moods, races, factions, zones and dungeons), and holiday themes that come and go by date.",
    "Theme picker: search, favorites, light or dark, by color or mood, two themes side by side, a theme of the week and a theme per character. /fgui theme <name> wears one, /fgui theme back undoes it.",
    "Light themes: eleven pale themes with dark lettering in all three families, among them light versions of Frost, Midnight and Warm.",
    "Eleven themes that looked almost like another were retired; if you wore one, you now wear its twin.",
    "Theme maker: it says when a theme is hard to read and fixes it, makes it lighter or darker, and builds a palette from your accent or class color. /fgui themepack shares all of yours.",
    "Theme rules: wear a theme by night or day, while resting, in a dungeon, raid or battleground, by spec or by zone (Look and themes > Theme rules; /fgui themerules).",
    "Why this theme? /fgui theme why says what put it on: a holiday, a rule, the place, this character or your choice.",
    "Theme details: metal bevels, wax seals, stained and frosted glass, each family's own bars, and the game's windows, alert toasts and raid warnings in your theme.",
    "Look: Calm, Rich or Showcase in one click, for the themes, Starcut and chat bubbles (Look and themes > Themes).",
    "Starcut: frames, bars, buttons, buffs, nameplates, bags, the minimap and windows cut like gems, in your theme's own rim, gem and motion.",
    "Starcut: its own page under Frames and bars > Starcut, with presets (Subtle, Classic, Ornate), a lite mode, a switch per frame and per window, and /fgui starcut.",
    "Chat bubbles: in your theme family's shape, colored by the kind of speech, with raid markers as icons and a Test bubble button in the Chat settings.",
    "Chat bubbles: hide them in fights, raids or cities, mute one player (/fgui bubblemute), read the last lines said nearby (/fgui heard), or switch them all off with /fgui bubbles.",
    "Alerts: your own alerts for bag space, frame rate or gold, built as a sentence, with ready-made ones to start from (Look and themes > Alerts; /fgui alerts).",
    "Studio: the interface designer, a dashboard and the animation preview in the add-on's own look (/fgui studio).",
    "Streamer mode: your name, gold, whispers and trade chat hidden while you play (/fgui streamer).",
    "Larger text: one switch puts all the add-on's lettering at 125% (Accessibility > Seeing).",
    "Theme sounds: clicks and windows opening and closing in your theme family's own sounds (Look and themes > Sounds and notifications).",
    "Directions said aloud, and a high-contrast arrow and route line on the map (Accessibility).",
    "Packs and profile codes now carry the planner's and the gold window's settings too.",
    "Commands: every command in one searchable list with favorites (Tools > Commands, or /fgui tools commands). The old commands still work.",
    "Patch notes: this window, with See all changes and Copy as text; /fgui new opens it again.",
    "After updating, quit and restart the game once: the new pictures and sounds load only then, not with /reload.",
}, tour = true }
-- Puts `entry` into `list` (newest first) when `version` has reached it and it is not there yet. True if it went in.
function ns.WhatsNewJoin(list, entry, version)
    if type(list) ~= "table" or type(entry) ~= "table" or VersionNumber(version) < VersionNumber(entry[1]) then return false end
    local at = #list + 1
    for i, e in ipairs(list) do
        if e[1] == entry[1] then return false end
        if at > #list and VersionNumber(e[1]) < VersionNumber(entry[1]) then at = i end
    end
    table.insert(list, at, entry)
    return true
end
ns.WhatsNewJoin(ns.whatsNew, ns.whatsNewNext, ns.version)
-- Returns the text that would be shown, or nil when there is nothing new for this player.
function ns:WhatsNew(force)
    local root = FantasyGlassUIDB
    if type(root) ~= "table" then return nil end
    local seen = root.seenVersion
    root.seenVersion = ns.version
    if not force and (ns.freshInstall or seen == ns.version) then return nil end
    local since = VersionNumber(seen)
    local out, shown, more = {}, 0, 0
    for i, entry in ipairs(ns.whatsNew) do
        if (force and i <= 4) or (not force and VersionNumber(entry[1]) > since) then     -- (asked for: the last four releases)
            if seen == nil and not force and i > 1 then break end        -- unknown previous version: just the latest
            if shown >= 5 then                                -- (after a long break, five releases and a count of the rest)
                more = more + 1
            else
                shown = shown + 1
                out[#out + 1] = ns:Tr("Version") .. " " .. entry[1]
                for _, line in ipairs(entry[2]) do out[#out + 1] = "  - " .. ns:Tr(line) end
                out[#out + 1] = ""
            end
        end
    end
    if #out == 0 then return nil end
    if more > 0 then out[#out + 1] = format(ns:Tr("And %d earlier updates since yours: the full list is in the changelog on CurseForge and GitHub."), more); out[#out + 1] = "" end
    out[#out + 1] = ns:Tr("Everything is in /fgui. This note appears once per update; /fgui new shows it again.")
    return table.concat(out, "\n")
end

-- 14.0 (roadmap 42): the releases to show in the patch notes window. Since the version you last saw (none after
-- a fresh install), the last four when asked for, or every release when all is true. Returns the list and how
-- many more there were past the five a long break shows.
function ns:PatchNoteEntries(force, all)
    local root = FantasyGlassUIDB
    local seen = type(root) == "table" and root.seenVersion or nil
    if all then return ns.whatsNew, 0 end
    local since, out, more = VersionNumber(seen), {}, 0
    for i, entry in ipairs(ns.whatsNew) do
        if (force and i <= 4) or (not force and VersionNumber(entry[1]) > since) then
            if seen == nil and not force and i > 1 then break end
            if #out >= 5 then more = more + 1 else out[#out + 1] = entry end
        end
    end
    return out, more
end

-- Is this piece of gear a higher item level than what is worn in its slot?
-- A plain item-level comparison: it knows nothing about stats, so treat the arrow as "worth a look".
local EQUIP_SLOTS = {
    INVTYPE_HEAD = { 1 }, INVTYPE_NECK = { 2 }, INVTYPE_SHOULDER = { 3 }, INVTYPE_CHEST = { 5 }, INVTYPE_ROBE = { 5 },
    INVTYPE_WAIST = { 6 }, INVTYPE_LEGS = { 7 }, INVTYPE_FEET = { 8 }, INVTYPE_WRIST = { 9 }, INVTYPE_HAND = { 10 },
    INVTYPE_FINGER = { 11, 12 }, INVTYPE_TRINKET = { 13, 14 }, INVTYPE_CLOAK = { 15 },
    INVTYPE_WEAPON = { 16, 17 }, INVTYPE_2HWEAPON = { 16 }, INVTYPE_WEAPONMAINHAND = { 16 }, INVTYPE_WEAPONOFFHAND = { 17 },
    INVTYPE_SHIELD = { 17 }, INVTYPE_HOLDABLE = { 17 },
    INVTYPE_RANGED = { 18 }, INVTYPE_RANGEDRIGHT = { 18 }, INVTYPE_THROWN = { 18 }, INVTYPE_RELIC = { 18 },
}
function ns:IsUpgrade(link, level)
    if type(link) ~= "string" or type(level) ~= "number" then return false end
    local GetInstant = C_Item.GetItemInfoInstant
    if not GetInstant then return false end
    local ok, _, _, _, equipLoc = pcall(GetInstant, link)
    local slots = ok and EQUIP_SLOTS[equipLoc]
    if not slots then return false end
    local needLevel = select(5, ns:GetItemInfo(link))
    local myLevel = UnitLevel("player")
    if type(needLevel) == "number" and type(myLevel) == "number" and needLevel > myLevel then return false end     -- can't wear it yet
    local IsUsable = C_Item.IsUsableItem
    if IsUsable then
        local okU, usable = pcall(IsUsable, link)
        if okU and ns.Is(usable, false) then return false end                -- wrong armor or weapon type for your class
    end
    local lowest
    for _, slot in ipairs(slots) do
        local worn = GetInventoryItemLink and GetInventoryItemLink("player", slot)
        local wornLevel = 0
        if type(worn) == "string" and C_Item and C_Item.GetDetailedItemLevelInfo then
            wornLevel = C_Item.GetDetailedItemLevelInfo(worn) or 0
        end
        if not lowest or wornLevel < lowest then lowest = wornLevel end
    end
    if lowest == nil then return false end
    return level > lowest, level - lowest                    -- (and by how much)
end
ns.EQUIP_SLOTS = EQUIP_SLOTS

-- Abilities on your action bars that have a real cooldown, in bar order: names for the cooldown tracker.
function ns:CooldownCandidates(max)
    local out, seen = {}, {}
    if not GetActionInfo then return out end
    for slot = 1, 120 do
        local ok, kind, id = pcall(GetActionInfo, slot)
        if ok and kind == "spell" and type(id) == "number" then
            local base
            if GetSpellBaseCooldown then
                local okB, ms = pcall(GetSpellBaseCooldown, id)
                if okB and type(ms) == "number" then base = ms end
            end
            if base == nil or base >= 6000 then                        -- unknown, or longer than the global cooldown
                local name
                name = C_Spell.GetSpellName(id)
                if type(name) == "string" and name ~= "" and not seen[name] then
                    seen[name] = true
                    out[#out + 1] = name
                    if #out >= (max or 9) then break end
                end
            end
        end
    end
    return out
end

-- Other add-ons that do the same job as one of our features. When one is loaded, that feature stands
-- aside instead of fighting over the same part of the screen. { add-on folder name, our feature keys }
ns.steppedAside = {}
local CONFLICTS = {
    { "ElvUI",               { "unitFrames", "ufParty", "raidFrames", "actionBars", "nameplates", "bagWindow", "bankWindow", "minimap", "chat", "chatSkin", "tooltip", "auraBars", "playerCast", "xpBar", "infobar" } },
    { "Tukui",               { "unitFrames", "ufParty", "raidFrames", "actionBars", "nameplates", "bagWindow", "bankWindow", "minimap", "chat", "chatSkin", "tooltip", "auraBars", "playerCast", "xpBar" } },
    { "Bartender4",          { "actionBars" } }, { "Dominos", { "actionBars" } },
    { "ShadowedUnitFrames",  { "unitFrames", "ufParty", "raidFrames" } }, { "PitBull4", { "unitFrames", "ufParty", "raidFrames" } },
    { "ZPerl",               { "unitFrames", "ufParty", "raidFrames" } }, { "Grid2", { "raidFrames" } }, { "VuhDo", { "raidFrames" } }, { "Cell", { "raidFrames" } },
    { "Plater",              { "nameplates" } }, { "Kui_Nameplates", { "nameplates" } }, { "TidyPlates_ThreatPlates", { "nameplates" } }, { "NeatPlates", { "nameplates" } },
    { "Baganator",           { "bagWindow", "bankWindow" } }, { "Bagnon", { "bagWindow", "bankWindow" } }, { "AdiBags", { "bagWindow", "bankWindow" } },
    { "ArkInventory",        { "bagWindow", "bankWindow" } }, { "OneBag3", { "bagWindow" } },
    { "Prat-3.0",            { "chat", "chatExtras" } }, { "Chatter", { "chat", "chatExtras" } },
    { "SexyMap",             { "minimap" } }, { "BasicMinimap", { "minimap" } },
    { "TipTac",              { "tooltip" } },
    { "Quartz",              { "playerCast" } },
    { "!KalielsTracker",     { "questTracker" } },
    { "XLoot",               { "lootRoll" } },
    { "Postal",              { "mailTools" } },
    { "MinimapButtonButton", { "buttonBag" } }, { "MBB", { "buttonBag" } },
    { "OmniCC",              { "cooldownText" } },
}
function ns:ConflictFor(key)
    if ns.Replaced17 and ns.Replaced17(key) then return "FantasyGlassUI_Remastered" end   -- (17.0: its frames take the place of ours)
    if ns.db and ns.db.stepAside == false then return nil end
    local isLoaded = C_AddOns and C_AddOns.IsAddOnLoaded
    if not isLoaded then return nil end
    for _, c in ipairs(CONFLICTS) do
        for _, k in ipairs(c[2]) do
            if k == key then
                local ok, loaded = pcall(isLoaded, c[1])
                if ok and loaded then return c[1] end
            end
        end
    end
end

-- Meaning carried by color: good, caution, bad. With the color-blind option these change, for the
-- kind of color vision chosen (12.1):
--   redgreen    (red-weak and green-weak, the most common): blue / yellow / orange
--   blueyellow  (blue-weak): teal / pink / red, which stay apart without blue against yellow
--   none        (no color at all): brightness alone - bad brightest, caution middling, good dimmer -
--               and everything that has a mark (letters, dots, "!") shows it
-- Everything that signals with color asks here.
local VISION = {
    redgreen   = { good = { 0.30, 0.62, 1.00 }, warn = { 1.00, 0.85, 0.20 }, bad = { 1.00, 0.55, 0.10 } },
    blueyellow = { good = { 0.15, 0.80, 0.78 }, warn = { 1.00, 0.55, 0.80 }, bad = { 0.95, 0.22, 0.25 } },
    none       = { good = { 0.62, 0.62, 0.62 }, warn = { 0.82, 0.82, 0.82 }, bad = { 1.00, 1.00, 1.00 } },
}
ns.COLOR_VISIONS = { "redgreen", "blueyellow", "none" }
ns.VISION_COLORS = VISION                                    -- (14.5) for the modes side by side (AccessMore145.lua)
function ns:ColorVision()
    if not (ns.db and ns.db.colorblind) then return nil end
    return VISION[ns.db.colorVision] and ns.db.colorVision or "redgreen"
end
function ns:Signal(kind)
    local v = ns:ColorVision()
    if v then
        local c = VISION[v][kind] or VISION[v].warn
        return c[1], c[2], c[3]
    end
    if ns.FitSignal then                                     -- (14.0) fitted to the theme, the meaning kept (ThemeCharacter.lua)
        local ok, r, g, b = pcall(ns.FitSignal, kind)
        if ok and r then return r, g, b end
    end
    if kind == "good" then return 0.30, 0.90, 0.40 end
    if kind == "bad"  then return 1.00, 0.25, 0.25 end
    return 1.00, 0.85, 0.20
end
-- Item quality as dots, for the color-blind option (12.0): one for uncommon, two for rare, three for
-- epic, four for legendary and above, down the left edge of an item's square. Small squares, not a
-- character of the font, so they look the same in every lettering and language. Hidden without the
-- option, or for gray and white items.
function ns:QualityPips(owner, quality)
    if type(owner) ~= "table" or not owner.CreateTexture then return end
    local pips = rawget(owner, "suiPips")
    local n = (ns.db and ns.db.colorblind and type(quality) == "number" and not ns:IsSecret(quality) and quality >= 2) and math.min(4, quality - 1) or 0
    if n == 0 and not pips then return end
    if not pips then
        pips = {}
        for i = 1, 4 do
            local edge = owner:CreateTexture(nil, "OVERLAY", nil, 6)            -- a dark edge, so a light dot reads on any icon
            edge:SetTexture(ns.FLAT)
            edge:SetVertexColor(0, 0, 0, 0.9)
            edge:SetSize(5, 5)
            edge:SetPoint("LEFT", owner, "LEFT", 2, 10.5 - (i - 1) * 7)
            local dot = owner:CreateTexture(nil, "OVERLAY", nil, 7)
            dot:SetTexture(ns.FLAT)
            dot:SetVertexColor(1, 1, 1, 1)
            dot:SetSize(3, 3)
            dot:SetPoint("CENTER", edge, "CENTER", 0, 0)
            pips[i] = { edge = edge, dot = dot }
        end
        owner.suiPips = pips
    end
    for i = 1, 4 do
        if i <= n then pips[i].edge:Show(); pips[i].dot:Show() else pips[i].edge:Hide(); pips[i].dot:Hide() end
    end
end
function ns:SignalHex(kind)
    local r, g, b = ns:Signal(kind)
    return format("|cff%02x%02x%02x", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
end
-- Is movement allowed? (fades, pulses, gliding bars, the AFK camera). Off with "Reduce motion".
function ns:Motion() return not (ns.db and ns.db.reduceMotion) end
-- May something flash or pulse? Not with "Reduce motion", nor with "Safe flashing" (12.1).
function ns:Flashy() return ns:Motion() and not (ns.db and ns.db.safeFlash) end
-- "Safe flashing": at most three flashes a second from any one source, each gentle. Returns true
-- when this one may go ahead (and notes it), false when it comes too soon after the last.
function ns:FlashAllowed(source)
    if not (ns.db and ns.db.safeFlash) then return true end
    ns.flashTimes = ns.flashTimes or {}
    local now = GetTime()
    local last = ns.flashTimes[source or "?"]
    if last and now - last < 0.34 then return false end
    ns.flashTimes[source or "?"] = now
    return true
end

-- Clean screen: the whole interface fades away for a few seconds, for a screenshot, then comes back
-- by itself. (The game's own Alt+Z hides the interface until you press it again; this one returns
-- on its own and can be put on a key.)
local cleanUntil = 0
function ns:CleanScreen(seconds)
    seconds = math.max(1, math.min(30, tonumber(seconds) or 5))
    if cleanUntil > 0 then                                   -- pressed again: come back now
        cleanUntil = 0
        pcall(UIParent.SetAlpha, UIParent, 1)
        return false
    end
    cleanUntil = GetTime() + seconds
    pcall(UIParent.SetAlpha, UIParent, 0)
    return true
end
do
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_REGEN_DISABLED")
    f:SetScript("OnEvent", function() if cleanUntil > 0 then cleanUntil = 0; pcall(UIParent.SetAlpha, UIParent, 1) end end)
    f:SetScript("OnUpdate", function()
        if cleanUntil > 0 and GetTime() >= cleanUntil then cleanUntil = 0; pcall(UIParent.SetAlpha, UIParent, 1) end
    end)
end
do                                                          -- the demo's notifications, and ending it when a fight starts
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_REGEN_DISABLED")
    f:SetScript("OnEvent", function() if ns.demo and ns.ToggleDemo then ns:ToggleDemo(true) end end)
    local t = 0
    f:SetScript("OnUpdate", function(_, elapsed)
        if not ns.demo then t = 3 return end                -- (so the first sample appears soon after starting)
        t = t + (elapsed or 0)
        if t >= 3.5 then t = 0; if ns.DemoTick then pcall(ns.DemoTick, ns) end end
    end)
end

-- Combat focus: in a fight, the panels you are not fighting with (quest tracker, info bar and the
-- strip of other add-ons' data under it) dim right down, and come back when the fight ends.
do
    local NAMES = { "FantasyGlassUITracker", "FantasyGlassUIInfoBar", "FantasyGlassUIBrokers" }
    local level = 1
    function ns:CombatFocusTick(step)
        local on = ns.db and ns.db.combatFocus and InCombatLockdown() and not ns.moving
        local target = on and 0.12 or 1
        if level == target then return end
        if ns:Motion() then
            level = (target > level) and math.min(target, level + step) or math.max(target, level - step)
        else
            level = target
        end
        for _, name in ipairs(NAMES) do
            local f = _G[name]
            if type(f) == "table" and f.SetAlpha then pcall(f.SetAlpha, f, level) end
        end
        return level
    end
    local f, t = CreateFrame("Frame"), 0
    f:SetScript("OnUpdate", function(_, elapsed)
        t = t + (elapsed or 0)
        if t >= 0.05 then t = 0; if ns.db then ns:CombatFocusTick(0.1) end end
    end)
end

-- Key bindings (Bindings.xml): names shown in the game's Key Bindings window, and what each does.
BINDING_HEADER_FANTASYGLASSUI = "Fantasy Glass UI"
BINDING_NAME_FANTASYGLASSUI_OPTIONS = "Open options"
BINDING_NAME_FANTASYGLASSUI_MOVE = "Move panels"
BINDING_NAME_FANTASYGLASSUI_KEYBIND = "Keybind mode"
BINDING_NAME_FANTASYGLASSUI_CLEAN = "Clean screen (5 seconds)"
BINDING_NAME_FANTASYGLASSUI_FRAMESONLY = "Frames only (again to bring everything back)"      -- (15.5, idea 152)
BINDING_NAME_FANTASYGLASSUI_METER = "Damage meter drawer"
BINDING_NAME_FANTASYGLASSUI_ALTS = "Your characters"
BINDING_NAME_FANTASYGLASSUI_MOUNT = "Mount (random favorite)"
BINDING_NAME_FANTASYGLASSUI_NOTEPAD = "Notepad"
BINDING_NAME_FANTASYGLASSUI_WHISPERS = "Whisper window"
BINDING_NAME_FANTASYGLASSUI_TODO = "To-do list"
BINDING_NAME_FANTASYGLASSUI_SORT = "Sort bags"
BINDING_NAME_FANTASYGLASSUI_KEYS = "Key binding sheet (hold)"
BINDING_NAME_FANTASYGLASSUI_QUIET = "Quiet mode"
BINDING_NAME_FANTASYGLASSUI_WHATSTHIS = "What's this? (point at a panel)"
BINDING_NAME_FANTASYGLASSUI_TOOLS = "Tools menu"
BINDING_NAME_FANTASYGLASSUI_EQUIPBEST = "Equip best (put on the upgrades in your bags)"
BINDING_NAME_FANTASYGLASSUI_DEATH = "Death recap (your last death)"
BINDING_NAME_FANTASYGLASSUI_BOSSNOTE = "Boss note (for your target)"
BINDING_NAME_FANTASYGLASSUI_HELP = "Every command (/fgui help)"
BINDING_NAME_FANTASYGLASSUI_BRIEFING = "Login briefing (what is waiting)"
BINDING_NAME_FANTASYGLASSUI_RECAP = "Weekly recap"
BINDING_NAME_FANTASYGLASSUI_SKILLUPS = "Skill-ups (profession window open)"
BINDING_NAME_FANTASYGLASSUI_READ = "Read aloud (tooltip, quest or last whisper)"
BINDING_NAME_FANTASYGLASSUI_THEMENEXT = "Next favorite theme"
BINDING_NAME_FANTASYGLASSUI_THEMEPREV = "Previous favorite theme"
BINDING_NAME_FANTASYGLASSUI_NAVNEXT = "Window keys: next choice"      -- (15.0, idea 147)
BINDING_NAME_FANTASYGLASSUI_NAVPRESS = "Window keys: press the choice"
BINDING_NAME_FANTASYGLASSUI_NEXUS = "Nexus: control center"
BINDING_NAME_FANTASYGLASSUI_NEXUSINBOX = "Nexus: priority inbox"
BINDING_NAME_FANTASYGLASSUI_NEXUSOVERVIEW = "Nexus: overview"
for i = 1, 5 do ns.GameGlobal("BINDING_NAME_FANTASYGLASSUI_GEARSET" .. i, format("Gear set %d (A to Z)", i), "bindings") end
for i = 1, 4 do ns.GameGlobal("BINDING_NAME_CLICK FantasyGlassUIConsumable" .. i .. ":LeftButton", format("Consumables bar: button %d", i), "bindings") end
-- Binding labels are translated by Skin.lua, retaining the original English names.
function FantasyGlassUI_Binding(which, keystate)
    if not ns.db then return end
    if which == "NEXUS" or which == "NEXUSINBOX" or which == "NEXUSOVERVIEW" then
        local n = ns.nexusWorkbench
        if n and n.bindingOpen then n.bindingOpen(which == "NEXUS" and "center" or (which == "NEXUSINBOX" and "inbox" or "overview")) end
        return
    end
    if which == "KEYS" then if ns.ShowKeySheet then ns:ShowKeySheet(keystate ~= "up") end; return end
    local setNumber = tonumber(tostring(which):match("^GEARSET(%d)$"))
    if setNumber then if ns.WearSetNumber then ns:WearSetNumber(setNumber) end; return end
    if which == "READ" then if ns.ReadAloud then ns:ReadAloud() end; return end
    if which == "NAVNEXT" or which == "NAVPRESS" then if ns.OneKeyNav then ns.OneKeyNav(which == "NAVPRESS") end; return end   -- (15.0, idea 147)
    if which == "THEMENEXT" or which == "THEMEPREV" then ns:CycleFavoriteTheme(which == "THEMEPREV" and -1 or 1); return end   -- (14.0)
    if which == "OPTIONS" then if not (ns.Open17 and ns.Open17("")) then ns:ToggleConfig() end      -- (17.0 in Fantasy Glass UI: 17.0's studio)
    elseif which == "MOVE" then if not (ns.Open17 and ns.Open17("move")) then ns:ToggleMove() end   -- (and its placement)
    elseif which == "KEYBIND" then ns:ToggleKeybindMode()
    elseif which == "CLEAN" then ns:CleanScreen(5)
    elseif which == "FRAMESONLY" then if ns.FramesOnly then ns:FramesOnly() end      -- (15.5, idea 152)
    elseif which == "METER" then if ns.ToggleMeter then ns:ToggleMeter() end
    elseif which == "ALTS" then if ns.ShowCharacters then ns:ShowCharacters() end
    elseif which == "MOUNT" then if ns.MountUp then ns:MountUp() end
    elseif which == "PET" then if ns.SummonPet then ns:SummonPet() end
    elseif which == "SORT" then if ns.SortBags then ns:SortBags() end
    elseif which == "QUIET" then if ns.ToggleQuiet then ns:ToggleQuiet() end
    elseif which == "NOTEPAD" then if ns.ShowNotepad then ns:ShowNotepad() end
    elseif which == "WHISPERS" then if ns.ShowWhispers then ns:ShowWhispers() end
    elseif which == "TODO" then if ns.TodoCommand then ns:TodoCommand("") end
    elseif which == "WHATSTHIS" then if ns.WhatsThis then ns:WhatsThis() end
    elseif which == "TOOLS" then if ns.ToggleToolsMenu then ns:ToggleToolsMenu() end
    elseif which == "EQUIPBEST" then if ns.EquipBest then ns:EquipBest() end
    elseif which == "DEATH" then if ns.ShowDeathRecap then ns:ShowDeathRecap() end
    elseif which == "BOSSNOTE" then if ns.BossNoteCommand then ns:BossNoteCommand(ns.Yes(UnitExists("target")) and "" or "list") end
    elseif which == "HELP" then if ns.ShowHelp then ns:ShowHelp("") end
    elseif which == "BRIEFING" then if ns.ShowBriefing then ns:ShowBriefing() end
    elseif which == "RECAP" then if ns.ShowRecap then ns:ShowRecap("") end
    elseif which == "SKILLUPS" then if ns.ShowSkillUps then ns:ShowSkillUps() end end
end

function ns:LowestDurability()
    local lowest = 100
    for slot = 1, 18 do
        local cur, max = GetInventoryItemDurability(slot)
        if cur and max and max > 0 then lowest = math.min(lowest, cur / max * 100) end
    end
    return lowest
end

-- Money as coins. Uses the client's formatter when it has one, our own text otherwise.
function ns:Coins(copper)
    copper = tonumber(copper) or 0
    local fn = C_CurrencyInfo.GetCoinTextureString
    if fn then
        local ok, s = pcall(fn, copper)
        if ok and type(s) == "string" and s ~= "" then return s end
    end
    local g, s, c = floor(copper / 10000), floor((copper % 10000) / 100), copper % 100
    local out = {}
    if g > 0 then out[#out + 1] = "|cffffd700" .. g .. "g|r" end
    if s > 0 or g > 0 then out[#out + 1] = "|cffc7c7cf" .. s .. "s|r" end
    out[#out + 1] = "|cffeda55f" .. c .. "c|r"
    return table.concat(out, " ")
end

function ns:GetItemInfo(link)
    return C_Item.GetItemInfo(link)
end

function ns:NewModule(key, fn, requires, optional)
    assert(type(key) == "string" and key ~= "" and type(fn) == "function", "invalid module initializer")
    local seen = {}
    local function dependencies(values)
        local deps = {}
        if values ~= nil then
            assert(type(values) == "table" and not getmetatable(values), "invalid module dependencies")
            for k, v in pairs(values) do
                assert(type(k) == "number" and k >= 1 and k <= #values and k == math.floor(k)
                    and type(v) == "string" and v ~= "" and v ~= key and not seen[v], "invalid module dependency")
                seen[v] = true
            end
            for i = 1, #values do assert(type(values[i]) == "string", "sparse module dependencies"); deps[i] = values[i] end
        end
        return deps
    end
    local deps, hints = dependencies(requires), dependencies(optional)
    table.insert(self.modules, { key = key, fn = fn, requires = deps, optional = hints })
    if ns.NoteModuleFile then pcall(ns.NoteModuleFile, key) end   -- (14.5) which file holds it, so a blocked action names its feature
    if ns.NoteModuleFolder16 then pcall(ns.NoteModuleFolder16, key) end   -- (16.0) which folder holds it, for /fgui perf packs (Packs16.lua)
end

-- Bag helpers ------------------------------------------------------------------
function ns:NumSlots(bag)
    return C_Container.GetContainerNumSlots(bag)
end

function ns:BagItem(bag, slot)
    local info = C_Container.GetContainerItemInfo(bag, slot)
    if info then return info.hyperlink, info.stackCount, info.quality end
    return nil
end

function ns:UseBagItem(bag, slot)
    C_Container.UseContainerItem(bag, slot)
end

-- Bootstrapping ---------------------------------------------------------------
local f = CreateFrame("Frame")
local loginHandled = false
function ns.LoginAgainForTests() loginHandled = false end   -- (15.7: the tests log in again; the game never does)
f:RegisterEvent("PLAYER_LOGIN")
f:SetScript("OnEvent", function(_, event, name)
    if event == "PLAYER_LOGIN" and not loginHandled then
        loginHandled = true
        pcall(f.UnregisterEvent, f, "PLAYER_LOGIN")
        -- The same add-on under its former name cannot run alongside this one: two full interfaces
        -- would fight over every frame. If the old folder is still there, this one stands down.
        do
            local isLoaded = C_AddOns and C_AddOns.IsAddOnLoaded
            local ok, old = pcall(function() return isLoaded and isLoaded("StylishUI") end)
            if ok and old == true then
                ns.oldCopy = true
                ns:PrintRaw("|cffff4444The old StylishUI folder is still installed.|r Fantasy Glass UI is the same add-on under its new name, and the two cannot run together. Delete Interface/AddOns/StylishUI (or untick it in the AddOns list), then /reload.")
                return
            end
        end
        ns:InitDB()
        if ns.settingsReset then ns:Print("Your settings were from a version too old for 12.0, so they start afresh. The setup opens to help.") end
        ns:ApplyTheme()
        -- Safe mode: nothing is started. The options, the setup and every /fgui command still work, so
        -- whatever was wrong can be switched off, and then safe mode left.
        if ns.root and ns.root.safeMode then
            ns.safeMode = true
            ns:PrintRaw("|cffffd100Safe mode:|r every feature is off. |cffffff00/fgui|r opens the options; |cffffff00/fgui safe|r leaves safe mode.")
            ns:After(1, function() if ns.ShowSafeBanner then ns:ShowSafeBanner() end end)
            return
        end
        if ns.HealthLogin then pcall(ns.HealthLogin, ns) end     -- (the check after a game update: may leave parts off, Health.lua)
        local count, startedCount = 0, {}
        local stepped = {}
        if ns.StartupPlanNow then pcall(ns.StartupPlanNow, ns) end     -- (15.0) the slow ones wait (StartupBudget15.lua)
        for _, m in ipairs(ns.modules) do
            local available = ns:ReforgedFeatureAvailable(m.key)
            local other = available and ns.db[m.key] and ns:ConflictFor(m.key)
            if not available then
                -- A partially loaded optional pack must not start its registered modules.
            elseif other then                                     -- another add-on does this job: leave it to that one
                if not ns.steppedAside[m.key] then stepped[#stepped + 1] = other end
                ns.steppedAside[m.key] = other
            elseif ns.db[m.key] and ns.healthOff[m.key] then
                -- left off: the game's update broke what this part needs (Health.lua). It neither starts nor counts.
            elseif ns.db[m.key] and ns.FeatureNeedOff and ns.FeatureNeedOff(m, ns.db, ns.healthOff, function(k) return ns:ConflictFor(k) end) then
                -- (15.0) a feature it needs is off (powerTicks without our unit frames): not started, no error line
            elseif ns.db[m.key] and ns.startupPending and ns.startupPending[m.key] and ns.StartupQueue then
                ns.StartupQueue(m)                           -- (15.0) started after the loading screen
            elseif ns.db[m.key] then
                ns.startingModule = m.key                    -- (panels made now belong to this feature: see "What's this?")
                local t0 = ns.DiagnosticClock(debugprofilestop)
                local kb0 = ns.DiagnosticClock(collectgarbage, "count")
                local ok, err = ns:StartFeature(m)
                if ns.moduleCost and t0 then                                 -- what it cost to start (Safety.lua)
                    local t1, kb1 = ns.DiagnosticClock(debugprofilestop), ns.DiagnosticClock(collectgarbage, "count")
                    -- (15.0) the time is kept even when the memory can't be read (as StartupBudget15.lua does)
                    if t1 and t1 >= t0 then ns.moduleCost[m.key] = { ms = t1 - t0, kb = (kb0 and kb1) and (kb1 - kb0) or 0 } end
                end
                ns.startingModule = nil
                if ok then
                    ns.loaded[m.key] = true
                    count = count + 1
                    startedCount[m.key] = (startedCount[m.key] or 0) + 1
                else
                    count = count - (startedCount[m.key] or 0)
                    startedCount[m.key] = nil
                    ns.initializationFailures = ns.initializationFailures or {}
                    ns.initializationFailures[m.key] = true
                    if ns.featureStopped then ns.featureStopped[m.key] = true end
                    if ns.NoteFeatureError then pcall(ns.NoteFeatureError, m.key, "module " .. m.key, err, true) end
                    local text = ns.DiagnosticErrorText(err)
                    if #ns.errors < 60 then ns.errors[#ns.errors + 1] = "module " .. m.key .. ": " .. text end
                    pcall(ns.PrintRaw, ns, "|cffff4444module '" .. m.key .. "' failed:|r " .. text)
                end
            end
        end
        for _, key in ipairs(ns:FinishFeatureStartup()) do
            count = count - (startedCount[key] or 0)
            ns.initializationFailures = ns.initializationFailures or {}
            ns.initializationFailures[key] = true
            if ns.NoteFeatureError then pcall(ns.NoteFeatureError, key, "module " .. key, "dependency failed during startup", true) end
        end
        if ns.StartupAfterLogin then pcall(ns.StartupAfterLogin, ns) end   -- (15.0) keep the times; the rest after the loading screen
        if ns.nexusDiagnostics and ns.nexusDiagnostics.restoreAfterLogin then pcall(ns.nexusDiagnostics.restoreAfterLogin) end
        if ns.db.loginLine ~= false then ns:Print("v%s loaded (%d modules). Type |cffffff00/fgui|r for options.", ns.version, count) end
        if #stepped > 0 then
            local seen, names = {}, {}
            for _, name in ipairs(stepped) do if not seen[name] and name ~= "FantasyGlassUI_Remastered" then seen[name] = true; names[#names + 1] = name end end
            if #names > 0 then                                  -- (17.0's own frames are not "another add-on")
                ns:Print("Leaving some jobs to your other add-ons (%s). |cffffff00/fgui check|r lists which; |cffffff00/fgui conflicts off|r makes Fantasy Glass UI do them anyway.", table.concat(names, ", "))
            end
        end
        ns:BagSectionsNote()                                -- (once, if this profile's bag sections were just switched on)
        if ns.RetiredThemeNote then ns:RetiredThemeNote() end   -- (14.0) once per account, if your theme was retired for its twin
        if ns.PackMovedNote then pcall(ns.PackMovedNote, ns, FantasyGlassUIDB, ns.freshInstall) end   -- (15.7) Planner or Gold missing since the 15.6 split: where to get it
        if ns.SpeechCalmOnce then pcall(ns.SpeechCalmOnce, ns, ns.db) end   -- (16.0.2) speech the all-on setup had switched on: off, once
        if ns.BaganatorTip then ns:BaganatorTip() end       -- (BagWindow.lua: once per account, where to find the bag slots)
        -- swing timers switched off again: give Blizzard's own swing bars back
        if not ns.db.swingTimer and ns.db.swingCVarWasOn then
            ns.db.swingCVarWasOn = nil
            pcall(SetCVar, "showSwingTimer", "1")
        end
        if ns.root and ns.root.resumeSetup then              -- a language was just picked in the setup: carry on there
            ns.root.resumeSetup = nil
            ns:After(1.5, function() if ns.ShowSetup then ns:ShowSetup() end end)
        elseif ns.root and ns.root.setupJustFinished then    -- the setup's Finish reloaded the interface: say so, then the tour
            ns.root.setupJustFinished = nil
            if FantasyGlassUIDB then FantasyGlassUIDB.seenVersion = ns.version end
            ns:After(2, function()
                ns:Print("Setup finished. Everything is in |cffffff00/fgui|r whenever you want to change it.")
                if ns.StartTour and not ns.db.tourDone and not InCombatLockdown() then ns:StartTour() end
            end)
        elseif ns.Welcome17Due and ns.Welcome17Due() then      -- (17.0) the welcome, once per account: design, layout, role
            if FantasyGlassUIDB then FantasyGlassUIDB.seenVersion = ns.version end
            ns:After(2, function()
                if InCombatLockdown() then return end               -- (it waits for a calmer login)
                if ns.ShowWelcome17 then ns:ShowWelcome17() end
            end)
        elseif not ns.db.role then
            if not (ns.Remastered17 and ns.Remastered17()) then   -- (17.0 in Fantasy Glass UI: 17.0's own setup greets instead)
                ns:After(2, function()                          -- (15.0: the three questions first; "Show me more" opens the whole setup)
                    if ns.ShowQuickSetup and ns:ShowQuickSetup() then return end
                    if ns.ShowSetup then ns:ShowSetup() end
                end)
            end
            if FantasyGlassUIDB then FantasyGlassUIDB.seenVersion = ns.version end          -- a first run gets the setup, not release notes
        else
            ns:After(4, function()
                local entries, more = ns:PatchNoteEntries(false)      -- (14.0: the patch notes window; read before WhatsNew marks it seen)
                local text = ns:WhatsNew()
                if text and not InCombatLockdown() then
                    if ns.ShowPatchNotes then ns:ShowPatchNotes(entries, more)
                    elseif ns.ShowTextWindow then ns:ShowTextWindow("What's new in Fantasy Glass UI", text) end
                end
            end)
        end
    end
end)

-- Slash commands --------------------------------------------------------------
-- /fgui help. A line with one entry is a heading.
-- Every command in one window (11.9.1), not a hundred lines of chat: grouped under headings,
-- /fgui help <word> keeps the ones that mention it, and clicking one puts it in the chat box.
function ns.HelpMatches(lines, word)
    word = ns.Trim(word or ""):lower()
    local out, heading = {}, nil
    for _, line in ipairs(lines) do
        if not line[2] then
            heading = line
        elseif word == "" or line[1]:lower():find(word, 1, true) or ns:Tr(line[2]):lower():find(word, 1, true) or line[2]:lower():find(word, 1, true) then
            if heading then out[#out + 1] = heading; heading = nil end
            out[#out + 1] = line
        end
    end
    return out
end
function ns:ShowHelp(word)
    local lines = ns.commandRegistry and ns.commandRegistry.helpLines() or ns.helpLines
    if ns.Help17 then lines = ns.Help17(lines) end                  -- (17.0 in Fantasy Glass UI: one list, 17.0's commands first)
    local found = ns.HelpMatches(lines, word)
    local rows = {}
    for _, line in ipairs(found) do
        if line[2] then
            local cmd = line[1]:gsub("%s*[%[<].*$", "")             -- (what to type: the part before any <...> or [...])
            rows[#rows + 1] = {
                left = "|cffffd100" .. line[1] .. "|r  " .. ns:Tr(line[2]),
                click = function()
                    local open = ChatFrameUtil.OpenChat
                    if type(open) == "function" then pcall(open, cmd .. " ") end
                end,
            }
        else
            rows[#rows + 1] = { left = ns:AccentHex() .. ns:Tr(line[1]) .. "|r" }
        end
    end
    if #rows == 0 then rows[1] = { left = format(ns:Tr("No command mentions \"%s\"."), ns.Trim(word)) } end
    local what = ns.Trim(word or "") == "" and ns:Tr("commands") or format(ns:Tr("commands about \"%s\""), ns.Trim(word))
    ns:ShowList("Help", format("Fantasy Glass UI %s: %s", ns.version, what), rows,
        "Click one to put it in the chat box. /fgui help bags shows only the ones about bags.", 620, 440)
    return #found
end

-- What the help says of a command: "/fgui death" gives its line. With `arg`, a line naming it is preferred.
local HELP_ALIAS = { checknew = { "check", "new" } }            -- (a word the menu uses for a two-word command)
-- The Discord server: an add-on cannot open a web page, so the invite goes in a box to copy.
ns.discordInvite = "https://discord.gg/qeSMwQWyPR"
function ns:ShowDiscord()
    self:ShowCopyBox(self.discordInvite, self:Tr("The Discord server: Ctrl+C to copy the invite, then paste it in your browser or in Discord."))
end

function ns.HelpAbout(word, arg)
    if ns.commandRegistry then local label=ns.commandRegistry.helpAbout(word,arg); if label then return label end end
    if HELP_ALIAS[word] and not arg then word, arg = HELP_ALIAS[word][1], HELP_ALIAS[word][2] end
    local plain
    for _, line in ipairs(ns.helpLines or {}) do
        local cmd = line[2] and line[1]:lower()
        if cmd then
            local w, rest = cmd:match("^/fgui%s+([%a]+)(.*)$")
            if w == word then
                if arg and rest:find(arg, 1, true) then return line[2] end
                plain = plain or line[2]
            end
        end
    end
    return plain
end
-- The command closest to a mistyped word (two letters off at most), from the help: "equipbets" gives "equipbest".
local function Distance(a, b)
    local prev = {}
    for j = 0, #b do prev[j] = j end
    for i = 1, #a do
        local cur = { [0] = i }
        for j = 1, #b do
            cur[j] = math.min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + ((a:sub(i, i) == b:sub(j, j)) and 0 or 1))
        end
        prev = cur
    end
    return prev[#b]
end
function ns.ClosestCommand(word, lines)
    word = ns.Trim(word):lower():match("^(%S+)") or ""
    if word == "" then return nil end
    local best, bestD
    for _, line in ipairs(lines or (ns.commandRegistry and ns.commandRegistry.helpLines()) or ns.helpLines) do
        local w = line[2] and line[1]:lower():match("^/fgui%s+([%a]+)")
        if w then
            local d = Distance(word, w)
            if d <= math.min(2, math.floor(#w / 3)) and (not bestD or d < bestD) then best, bestD = w, d end
        end
    end
    return best
end

-- 14.0: /fgui theme <name>. The theme a typed name means: its short name in your language or in English
-- ("smoke"), with its family in front where two families share one ("glass high contrast"), or its key.
-- One theme: its key. A name that fits several, or only nearly fits: nil and the closest few (five at most).
local function ThemeWords(s)
    s = tostring(s or ""):lower():gsub("：", " "):gsub(":", " "):gsub("%s+", " ")
    return (s:gsub("^ ", ""):gsub(" $", ""))
end
local function ThemePlain(name)                                 -- "Glass: Smoke (dark gray)" -> "Glass: Smoke"
    return (tostring(name):gsub("%s*%(.-%)%s*$", ""):gsub("%s*（.-）%s*$", ""))
end
function ns:ThemeByName(text)
    local q = ThemeWords(text)
    if q == "" then return nil, {} end
    local exact, starts, holds, near = {}, {}, {}, {}
    -- Preserve exact legacy keys/names when Signature shares a human-readable name.
    local direct = q:upper()
    if ns.themes[direct] then return direct end
    for _, key in ipairs(ns.themeOrder) do
        local t = ns.themes[key]
        if t then
            local names = { ThemeWords(ns:ThemeName(key, "short")), ThemeWords(ns:ThemeName(key, "plain")) }
            if not t.custom then
                local plain = ThemePlain(t.name)
                names[3], names[4] = ThemeWords(plain:match("^[^:]-:%s*(.+)$") or plain), ThemeWords(plain)
            end
            local how
            for i, n in ipairs(names) do
                local short = (i % 2 == 1)
                if n == q then how = 1; break end
                if n:sub(1, #q) == q then how = math.min(how or 9, 2)
                elseif short and (" " .. n):find(" " .. q, 1, true) then how = math.min(how or 9, 3)      -- (a later word starts so)
                elseif short and #q >= 3 and math.abs(#n - #q) <= 2 and Distance(q, n) <= ((#q >= 5) and 2 or 1) then how = math.min(how or 9, 4) end
            end
            if key:lower() == q then how = 1 end
            if how == 1 then exact[#exact + 1] = key elseif how == 2 then starts[#starts + 1] = key
            elseif how == 3 then holds[#holds + 1] = key elseif how == 4 then near[#near + 1] = key end
        end
    end
    if #exact > 1 then
        local legacy = {}
        for _, key in ipairs(exact) do if not ns.themes[key].signature then legacy[#legacy+1]=key end end
        if #legacy == 1 then return legacy[1] end
    end
    if #exact == 1 then return exact[1] end
    if #exact == 0 and #starts == 1 then return starts[1] end           -- ("smo": only Smoke starts so)
    if #exact == 0 and #starts == 0 and #holds == 1 then return holds[1] end   -- ("grove": only Moonlit Grove has that word)
    local few = {}
    for _, list in ipairs({ exact, starts, holds, near }) do
        for _, key in ipairs(list) do if #few < 5 then few[#few + 1] = key end end
    end
    return nil, few
end
-- /fgui theme <name>, /fgui theme back. (/fgui theme alone opens the Look page.) Returns the theme put on.
function ns:ThemeCommand(text)
    text = ns.Trim(text or "")
    if text == "" then ns:ToggleConfig("look"); return nil end
    if InCombatLockdown and InCombatLockdown() then ns:Print("Not during a fight."); return nil end
    local key
    if text:lower() == "back" then
        key = ns:ThemeBack()
        if not key then ns:Print("There is no earlier theme to go back to."); return nil end
    elseif text:lower() == "char" and ns.ToggleCharTheme then         -- (14.0) a theme for this character only, or not
        local on = ns:ToggleCharTheme()
        if on then ns:Print("%s is now this character's own theme. Pick another and it stays this character's.", ns:ThemeName(ns.db.theme, "plain"))
        else ns:Print("This character wears the profile's theme again: %s.", ns:ThemeName(ns.db.theme, "plain")) end
        local page = ns.lookPage
        if page and type(page.Refresh) == "function" then pcall(page.Refresh) end
        return ns.db.theme
    elseif (text:lower() == "used" or text:lower():match("^used%s")) and ns.ThemeUsedCommand then   -- (14.0) your most worn themes, local only
        ns:ThemeUsedCommand(text:match("^%S+%s+(.-)%s*$"))
        return nil
    elseif text:lower() == "why" and ns.ThemeWhyCommand then           -- (14.0) why this theme is on (ThemeReason.lua)
        ns:ThemeWhyCommand()
        return nil
    elseif text:lower() == "week" and ns.ThemeOfWeek then              -- (14.0) the theme of the week
        key = ns.ThemeOfWeek()
        if not key then return nil end
        if key == (ns.db.theme or "SMOKE") then
            ns:Print("%s is the theme in use.", ns:ThemeName(key, "plain"))
            return key
        end
        ns:UseTheme(key)
        if ns.NoteThemeSource then ns:NoteThemeSource("own", "week") end    -- (15.7: "why" says it is the theme of the week)
    elseif ns.RetiredByName(text) then                               -- (14.0) a retired theme's name: its twin, and why
        local old
        key, old = ns.RetiredByName(text)
        ns:Print("%s was retired in 14.0; %s is its near twin.", ns:Tr(ns.RETIRED_THEME_NAMES[old]), ns:ThemeName(key, "plain"))
        if key == (ns.db.theme or "SMOKE") then return key end
        ns:UseTheme(key)
        if ns.NoteThemeSource then ns:NoteThemeSource("own") end           -- (15.7: your choice by name, not the week's)
    else
        local few
        key, few = ns:ThemeByName(text)
        if not key then
            if #few == 0 then
                ns:Print("No theme is called \"%s\". |cffffff00/fgui theme|r alone opens the picker.", text)
            else
                local names = {}
                for i, k in ipairs(few) do names[i] = ns:ThemeName(k, "plain") end
                ns:Print("\"%s\" is not one theme's name. The closest: %s", text, table.concat(names, ", "))
            end
            return nil
        end
        if key == (ns.db.theme or "SMOKE") then
            ns:Print("%s is the theme in use.", ns:ThemeName(key, "plain"))
            return key
        end
        ns:UseTheme(key)
    end
    ns:Print("Theme: %s. |cffffff00/fgui theme back|r returns to the one before.", ns:ThemeName(key, "plain"))
    local page = ns.lookPage                                    -- (the picker, if it is open, follows)
    if page and type(page.Refresh) == "function" then pcall(page.Refresh) end
    return key
end

ns.helpLines = {
    { "Everyday" },
    { "/fgui", "open the options (or use the minimap button)" },
    { "/fgui help [word]", "every command in a window you can search; click one to put it in the chat box" },
    { "/fgui move", "arrange your panels; right-click one for its own settings" },
    { "/fgui undo", "put back the last panel move, nudge, resize or reset" },
    { "/fgui setup", "run the guided setup again" },
    { "/fgui tools", "the settings at Tools: every window, and things to do once" },
    { "/fgui toolmenu", "every tool window in one small panel (also \"Tools\" on the Menu button)" },
    { "/fgui bars", "Frames and bars: each action bar's size, opacity, when it shows, rows and spacing" },
    { "/fgui theme <name>", "switch to that theme by its name; \"back\" returns to the one before, and alone it opens the picker" },
    { "/fgui theme week", "put on the theme of the week" },
    { "/fgui theme back", "go back to the theme you wore before" },
    { "/fgui theme used", "your most worn themes, counted on this computer only and never sent (\"used clear\" forgets them)" },
    { "/fgui theme char", "keep the theme in use for this character only (again: the profile's theme back)" },
    { "/fgui bind", "keybind mode: hover an action button and press a key" },
    { "/fgui keys", "every action bar with its keys (or hold the key you bind for it)" },
    { "/fgui gallery", "whole screen layouts to choose from, each with a picture" },
    { "/fgui tour", "the short tour of the interface" },
    { "/fgui whatsthis", "point at any panel to see which feature made it" },
    { "/fgui ask <question>", "ask the guide where something is, in a few words" },
    { "/fgui ask where is the nearest <place>", "the nearest innkeeper, flight master, trainer, vendor, repairs or mailbox, with the arrow on it" },
    { "/fgui demo", "fill the screen with samples, to see everything at once" },
    { "/fgui clean", "hide the interface for a few seconds (for screenshots)" },
    { "/fgui quiet", "quiet mode: no chat, names or info bar, for screenshots and streaming (again to undo)" },
    { "/fgui streamer", "streamer mode: your name, gold, whispers and trade chat hidden; you can still play (again to undo)" },
    { "/fgui language", "choose the add-on's language" },
    { "/fgui new", "what changed in this version" },
    { "Quest guides and gold" },
    { "/fgui guide", "your quest guides: follow one, write or paste one, or record one as you play (record <name>, stop, next, back, off)" },
    { "/fgui guide plan [minutes]", "plan a route of quests for your level and follow it; with a number, a route that fits the time you can play" },
    { "/fgui plan", "the planner window: the route you follow, Keep my route, and every setting for what the planner plans (or its own minimap button)" },
    { "/fgui guide route", "change, move or take out the steps of the guide you are following" },
    { "/fgui guide build <name>", "write a new guide step by step: a form for each step, and Here for where you stand" },   -- (14.5)
    { "/fgui guide duo [name]", "plan one route with a friend who has the add-on (/fgui guide duo off to stop)" },
    { "/fgui guide leader", "point your arrow at your party leader's shared route step (/fgui guide leader off to stop)" },   -- (15.0)
    { "/fgui guide share", "your route as a plan code to copy, to read on the website's plan page" },
    { "/fgui guide keys", "the guide panel's menu, to use with the keyboard" },
    { "/fgui guide rested", "your rested experience: how much you have, how much you will have when you come back, and the nearest inn" },
    { "/fgui guide today", "which character today: each one's rest, lockouts and next step, and which has the most to gain" },
    { "/fgui guide dungeons", "dungeons for your level: their quests and where they start, your gear, and putting one in your route" },
    { "/fgui guide cleanup", "quest log clean-up: the quests worth abandoning, and why" },   -- (15.0)
    { "/fgui guide forecast [level]", "when you reach the next levels at your pace; with a level, the panel says it as you play (off to stop)" },
    { "/fgui guide week", "this week's levelling: levels, hours, experience and the best zones" },
    { "/fgui guide replay [today]", "yesterday's path and where time was lost, and on the world map" },
    { "/fgui guide grind", "the best grind spots for your level, with experience an hour" },
    { "/fgui guide groups", "elite and group quests near your level, with how many players each needs" },
    { "/fgui guide zones", "zone completion: quests done, left and worth doing in each zone" },
    { "/fgui guide flights", "flight points you have not learned that your route passes" },
    { "/fgui guide leads", "quests here that lead into the zone your route goes to next" },
    { "/fgui guide hearth", "where to set your hearthstone for tomorrow's route" },
    { "/fgui guide checkpoint [back|clear]", "save the point you are at on the route, and go back to it after a detour" },
    { "/fgui guide rebuild", "plan the route again from where you are (after a hearthstone, a portal or a detour)" },      -- (15.5)
    { "/fgui guide left", "every quest left in this zone, and why the route leaves it out; chain starters first" },
    { "/fgui guide chain [quest]", "a quest's chain: the quests before and after it, and what it opens" },
    { "/fgui guide leg", "the next leg of the route: walking against flying, with the flight's cost" },
    { "/fgui guide text", "the route's next steps as plain text to copy" },
    { "/fgui guide items", "the items your quests still ask for, who drops them, and about how many kills" },
    { "/fgui guide riding", "what to put aside each level so riding is paid for at level 40" },
    { "/fgui guide diary [note <words>]", "your levelling diary, a line for each day; note adds your own line" },
    { "/fgui guide otherfaction", "for a character on the other faction: its guides' zones, and what carries over" },
    { "/fgui guide cap", "the level 60 checklist: talents, riding, professions, reputations, gear and gold" },
    { "/fgui guide gold", "ways to make gold: ideas for this character, each with Go, which plans the trip (or its own minimap button, or Ctrl-click the options button)" },
    { "Groups and raids" },
    { "/fgui ready", "who in your group is missing food, a flask or a class buff" },
    { "/fgui ready me", "are you ready for the raid: food, flask, weapon, repairs, reagents, bag space, talents and gear" },
    { "/fgui bossnote", "your target's boss note, to read or write (/fgui bossnote send: to the group; list: all of them)" },
    { "/fgui death", "what hit you before you last died" },
    { "/fgui comp", "your group's roles, classes and who covers each buff" },
    { "/fgui missing", "who in your group is not here" },
    { "/fgui rolls", "everyone's /roll, highest first (\"clear\" starts a new round)" },
    { "/fgui pull 10", "a pull countdown for everyone in the group (/fgui break 5 is a break, in minutes)" },
    { "/fgui pull me 10", "a pull timer on your screen only; nothing is sent" },     -- (15.5)
    { "/fgui kicks <name> <name> ...", "the order your group takes turns interrupting (empty: everyone, A to Z)" },
    { "/fgui testgroup", "group practice: made-up group mates, to see group cooldowns, the interrupt rotation and buff coverage alone" },
    { "/fgui showcase", "screenshot mode: every frame with sample data and nothing in the way; again to end" },
    { "/fgui drops [raid]", "the loot browser: what each boss dropped, with the upgrades for you first" },
    { "/fgui wish", "your wishlist: the items you starred in the loot browser, and where each drops" },
    { "/fgui farm [stop|zones|activities]", "a farming session: time, and gold and item value an hour; again to see it, stop to end it, zones for your best spots, activities for gold an hour by activity" },
    { "/fgui threat", "show or hide the threat meter" },
    { "/fgui stats", "lifetime stats: time played, quests, kills, deaths, gold, loot, bosses and runs, for this character and all of them" },
    { "/fgui gear", "everyone in your group with their item level, the lowest first, and the group's average" },
    { "/fgui runs", "your dungeon and raid runs: times, bosses, wipes, deaths and loot, with the best time for each place" },
    { "/fgui set [name]", "put on a gear set by name (part of the name will do); on its own, the list of your sets" },
    { "/fgui raidsort role", "order the raid frames by group, role or name" },
    { "/fgui resetinstances", "reset your instances and tell the group" },
    { "/fgui meter", "tuck the damage meter drawer away, or bring it out" },
    { "/fgui meter reset", "clear the damage meter" },
    { "/fgui bgscore", "the battleground's score" },
    { "/fgui execute 20", "where the execute line sits on the target's health bar (\"class\": your class's own)" },
    { "/fgui remind <buff>", "an icon while that buff is missing (again to stop)" },
    { "/fgui hidebuff <buff>", "leave that buff out of your buff row (again to show it)" },
    { "/fgui hideonframe <aura>", "never show that buff or debuff on the unit frames, raid frames or nameplates (again to show it)" },
    { "Your characters" },
    { "/fgui recap", "your last week on every character: gold, time played, levels, raids and dungeons, best loot (\"this\": this week so far)" },
    { "/fgui briefing", "what is waiting for you: crafts ready, mail on your other characters, lockouts reset, rested experience, jobs left" },
    { "/fgui alts", "your characters, with level and gold, and the total" },
    { "/fgui main", "make this character your main: new characters copy its setup" },
    { "/fgui session", "this session's statistics and time played, with your last session" },
    { "/fgui gold", "your gold day by day, and where this session's went" },
    { "/fgui checklist", "your daily and weekly jobs for each character; /fgui checklist add daily <job>" },
    { "/fgui lockouts", "which raids and dungeons each character is saved to" },
    { "/fgui profcd", "once-a-day crafts on all your characters, and when each is ready" },
    { "/fgui skillups", "with a profession window open: the recipes that still give skill points, best first, with what each needs" },
    { "/fgui crafts <search>", "what all your characters can craft; search their recipes" },
    { "/fgui reps", "reputations and currencies on all your characters; click one to pin it" },
    { "/fgui spec", "change talent set" },
    { "/fgui talents save <name>", "keep your talents as a build; /fgui talents lists them, click one to import it" },
    { "/fgui talents send <player> <build>", "send a saved talent build to another player of your class" },
    { "Bags, gear and trade" },
    { "/fgui equipbest", "put on every upgrade in your bags (higher item level, already bound to you)" },
    { "/fgui sort", "sort your bags in the order of your bag sections (again to stop)" },
    { "/fgui bagrules add ilvl 50 = Upgrades", "a bag section by rule (ilvl, boe, set, quality, type, name)" },
    { "/fgui sell [item]", "always sell that item with your junk (shift-click the item in)" },
    { "/fgui keep [item]", "never sell it;  /fgui sell list shows both lists" },
    { "/fgui restock [item] 5", "always keep that many: bought at any vendor who sells it" },
    { "/fgui ah", "what in your bags is worth more at the auction house than at a vendor" },
    { "/fgui deposit", "put every crafting material in the bank (bank open)" },
    { "/fgui queue [n]", "add the selected recipe to the crafting queue; /fgui queue list shows it" },
    { "/fgui shop", "what the selected recipe still needs, counting bank and alts" },
    { "/fgui loot", "everything looted this session and its vendor value" },
    { "/fgui trades", "the trades on record" },
    { "/fgui mailrules add <character> cloth", "mail rules; \"Send by my rules\" at the mailbox sends them" },
    { "/fgui goal", "goals: /fgui goal rep <name>, gold 10000, level 60, mount <name>, or an item and a number" },
    { "/fgui goal add 50 <goal>", "a goal of your own on the goals panel (click it to count); /fgui goal ach <achievement> too" },
    { "People and notes" },
    { "/fgui note <text>", "a note on the player you have targeted (\"list\" shows them all)" },
    { "/fgui recent", "the people you grouped with lately: whisper or invite" },
    { "/fgui whispers [name|clear [name]]", "the whisper window; clear forgets the conversations (all, or with one player)" },
    { "/fgui chattabs [questing|raiding|trading]", "make a Loot tab and a Whispers tab, or a preset's tabs" },
    { "/fgui keyword <word>", "pick that word out in chat, with a sound (again to stop)" },
    { "/fgui bubblemute <name>", "hide that player's chat bubbles; chat stays (again to stop)" },
    { "/fgui stopped", "the parts that switched themselves off in the last seven days, and why" },     -- (15.5)
    { "/fgui feedback", "a short feedback form to copy and post on Discord" },     -- (15.5)
    { "/fgui issues", "the known issues of this version, each with its way round it" },     -- (15.5)
    { "/fgui themegallery [add <code>]", "the theme gallery: contest winners, the website's gallery and themes shared with you" },     -- (15.5)
    { "/fgui framesonly", "everything but the frames fades out; again to bring it back" },     -- (15.5)
    { "/fgui framelayout [standard|compact|large|bars|healer|back]", "a layout for every unit frame at once" },     -- (15.5)
    { "/fgui cbthemes [redgreen|blueyellow|none]", "the themes that stay readable for your color vision" },     -- (15.5)
    { "/fgui profdash", "every profession on every character: skill, recipes, what to learn now and crafts ready" },     -- (15.5) secd
    { "/fgui skillcolors [profession]", "where each recipe you know turns yellow, green and grey" },     -- (15.5) secd
    { "/fgui matsource <item>", "where a material dropped, was gathered or fished, and who sells it, from your own records" },     -- (15.5) secd
    { "/fgui posttime", "the hours your auction posts sold fastest, from your own posts and sales" },     -- (15.5) secd
    { "/fgui gatherruns", "each gathering run: nodes, items, their worth and worth an hour" },     -- (15.5) secd
    { "/fgui bankalt [name]", "what to mail to your bank character and what to keep; you do the mailing" },     -- (15.5) secd
    { "/fgui profquests", "quests that ask for one of your professions, from Questie" },     -- (15.5) secd
    { "/fgui altboard", "every character on one board: level, gold, rested, lockouts, the next thing to do and its level goal" },     -- (15.5)
    { "/fgui charnote <text>", "a note on this character, said when you log in on it (clear: away; alone: every note)" },
    { "/fgui altgoal [name] 40", "a level goal for a character, with a forecast from its own pace (off: away)" },
    { "/fgui spaceplan", "free slots in bags and bank on every character, stacks to join and items kept twice" },
    { "/fgui mailhistory [word]", "the letters you sent and took from the mail, and when (Mail history on)" },
    { "/fgui shop add [item] 20", "a shopping list shared by every character (remove, clear; list: how many each has)" },
    { "/fgui runcard [n]", "a run on one card to copy: time per boss, splits, breaks, deaths, gold, repairs and loot (n: an earlier run)" },     -- (15.5)
    { "/fgui loothistory [name]", "the rare and better loot each player got in your logged runs" },     -- (15.5)
    { "/fgui dungeonready [dungeon]", "level, repairs, potions, reagents, bag space, quests and wished loot before a dungeon" },     -- (15.5)
    { "/fgui raidplan [add <name> <role>|remove <name>|group|clear]", "who's coming with their roles, and the class buffs covered and missing" },     -- (15.5)
    { "/fgui groupcons", "the consumables group members with the add-on share (yours only with sharing on)" },     -- (15.5)
    { "/fgui softres [paste|list|clear]", "paste a soft-reserve list; loot rolls and tooltips say who reserved an item" },     -- (15.5)
    { "/fgui worldboss [name|clear]", "note a world boss you see, with where and when; alone: your sightings" },     -- (15.5)
    { "/fgui repgear", "gear that needs a reputation, by faction, with what you still need" },     -- (15.5)
    { "/fgui partycheck", "who in your party has the add-on and who is on your guide step (with Party check on)" },     -- (15.5)
    { "/fgui lootnotes", "the wishlists your group shares: who wants what" },     -- (15.5)
    { "/fgui motd", "your guild's messages of the day, newest first" },     -- (15.5)
    { "/fgui gblog [words]", "the guild bank log, searchable (open the guild bank first)" },     -- (15.5)
    { "/fgui ignored [name why]", "your ignore list with why you ignored each player" },     -- (15.5)
    { "/fgui chathide <word> | channel <name>", "hide chat lines with that word, or a channel (again to stop)" },     -- (15.5)
    { "/fgui honorgoal <number|off>", "a goal for this week's honor" },     -- (15.5)
    { "/fgui callouts [add <text>]", "battleground call-outs to copy and paste yourself" },     -- (15.5)
    { "/fgui duels", "your duels won and lost, by class" },     -- (15.5)
    { "/fgui pvplog", "your recent battlegrounds, duels and honorable kills" },     -- (15.5)
    { "/fgui marks [1-8 <meaning>]", "what each target marker means in your group, and a plan to copy" },     -- (15.5)
    { "/fgui extras [word]", "the 15.0 extras in one window by goal, each with when to use it; click one to switch it (\"pick\": only those still off)" },     -- (15.5)
    { "/fgui wording [word]", "suggest better wording for a translated line; kept on this computer, to copy and post for the translators" },     -- (15.5)
    { "/fgui dq, /fgui qs, /fgui maker, /fgui profit, /fgui tips", "short names for /fgui dungeonquests, quicksetup, thememaker, profprofit and classtips (also reagents, nodes, presets, enchants)" },     -- (15.5)
    { "/fgui death export", "the death recap as text to copy and share yourself" },     -- (15.5)
    { "/fgui dummy [seconds, list or stop]", "time a dummy run: damage a second over that time (60 if none)" },     -- (15.5)
    { "/fgui castwatch [spell = note, or remove spell]", "enemy spells worth interrupting, for Cast watch (alone: the list)" },     -- (15.5)
    { "/fgui talentplan [level note, or clear]", "your talent notes per level, said as you reach it (alone: the plan)" },     -- (15.5)
    { "/fgui classguide [class]", "a page for your class: what it does, main abilities, class quests and tips" },     -- (15.5)
    { "/fgui want [less, more, calm, light or back]", "settings by goal: less clutter, more information, a calmer screen, lighter on a slow computer" },
    { "/fgui glossary [word]", "the game's words in plain language" },     -- (15.5)
    { "/fgui tutorial [reset|stop]", "tutorial quests for the main tools, each ticked off when you do it" },     -- (15.5)
    { "/fgui changes [area]", "every change sorted by area: route, dungeons, gold, bags, fights, groups, look, accessibility, fixes" },     -- (15.5)
    { "/fgui troubleshoot", "common problems and what to do about each" },     -- (15.5)
    { "/fgui colorcheck", "every theme checked for red-green and blue-yellow color vision" },     -- (15.5)
    { "/fgui want [less, more, calm, light, simple or back]", "settings by goal: less clutter, more information, a calmer screen, lighter on a slow computer, simple mode" },     -- (15.5: simple)
    { "/fgui chartype [main, alt, bank or off]", "this character's kind: each kind shares one profile" },
    { "/fgui importbars [bartender, dominos, elvui or shadowed]", "place your bars and frames where that add-on had them (while it is still loaded)" },
    { "/fgui dailytip [on or off]", "a tip now; on or off: the tip at login" },
    { "/fgui settingcheck", "settings that fight each other" },
    { "/fgui resetpart [bars, frames, bags or back]", "put only the action bars, unit frames or bags back as they came" },
    { "/fgui shortcuts", "every key and shortcut the add-on has, and which you have set" },
    { "/fgui switches", "every switch on and off at a glance, and those waiting for a /reload" },
    { "/fgui quicksetup", "the setup in three questions" },
    { "/fgui welcome", "the 17.0 welcome again: design, layout and role" },     -- (17.0)
    { "/fgui classic", "the 16.x settings window" },     -- (17.0)
    { "/fgui move more", "moves the minimap, bags, quest list and bars (/fgui move places the 17.0 frames)" },     -- (17.0)
    { "/fgui layout17 [back]", "every panel where the 17.0 look has it, sized for your screen; back puts them back" },     -- (17.0)
    { "/fgui tour windows", "a walk through the main windows" },
    { "/fgui assign <name>", "a tank you heal, marked on the raid frames (again to take off; alone: the list)" },     -- (15.0)
    { "/fgui finisher <spell> <points>", "the finisher the combo bar lights for, and at how many points" },     -- (15.0)
    { "/fgui rangespell <spell>", "the spell the range dot measures (alone: the first on bar 1)" },     -- (15.0)
    { "/fgui fights", "your last fights: your damage and healing by ability, and your interrupts" },     -- (15.0)
    { "/fgui classtips", "short tips for your class at your level (a class name: that class)" },     -- (15.0)
    { "/fgui death replay", "the last minute before your death, step by step" },     -- (15.0)
    { "/fgui postpresets", "your posting presets: how many and how long you post each item, saved from the posting helper" },     -- (15.0) secc
    { "/fgui recipes", "the recipes you know, the ones you can learn now and from which trainer, and recipes the merchants you have seen sell" },     -- (15.0) secc
    { "/fgui nodetimers", "the herb and ore nodes you tapped lately, and when each is likely back, from your own taps" },     -- (15.0) secc
    { "/fgui profprofit", "this month's auction sales by character and profession (or what was gathered), with what the materials cost" },     -- (15.0) secc
    { "/fgui reagentplan", "which materials to keep on which character: the one whose recipes use them, and who holds them now" },     -- (15.0) secc
    { "/fgui sellwell", "your crafts that sell well at this auction house: margin, your own sales and the market from your scans" },     -- (15.0) secc
    { "/fgui enchantlist", "your enchants with what their materials cost, as text to copy for an offer you type yourself" },     -- (15.0) secc
    { "/fgui fishspots", "where to fish for your skill, and which of your catches there are worth selling" },     -- (15.0) secc
    { "/fgui ahhistory", "your auction sales and purchases at this auction house as CSV text to copy" },     -- (15.0) secc
    { "/fgui goal save <item> [price]", "save towards an item: its price (yours, the auction house's or a vendor's) as a goal on the goals panel" },     -- (15.0) secc
    { "/fgui shop guide", "a shopping list from your guide: the items its quests in your log ask for that a vendor sells or the auction house lists" },     -- (15.0) secc
    { "/fgui find <word>", "one search over every character's bags, bank, mail and guild bank" },     -- (15.0) Belongings15.lua
    { "/fgui banktabs", "a suggested bank tab for each kind of item: reagents, gear sets, quest items..." },
    { "/fgui itemage", "what has sat unchanged longest in your bags and bank" },
    { "/fgui clutter", "soulbound gear no gear set uses, well below what you wear or unused for a month" },
    { "/fgui setshared", "the items two or more of your gear sets share" },
    { "/fgui mailcal", "when the mail on each of your characters leaves, soonest first" },
    { "/fgui itemnote [item] <note>", "your own note on an item, in its tooltip and at a vendor who sells it; alone: every note" },
    { "/fgui alttasks", "what each of your characters should do next: train, mail, sell, bank" },
    { "/fgui ilvl", "each character's item level over time" },
    { "/fgui questclean", "quest items in your bags that no quest in your log needs now" },
    { "/fgui recap played", "time played on each character, week by week" },
    { "/fgui partyquests", "who in your party still needs which quest objective (party members with the add-on who share)" },     -- (15.0)
    { "/fgui spam [clear]", "the players whose messages looked like spam this session; click twice to ignore one" },     -- (15.0)
    { "/fgui guild [word]", "your guild: level, class, professions, where they are or when last seen, and your notes" },     -- (15.0)
    { "/fgui guild online 50-60 7d alchemy", "the guild list filtered: online, a level range, seen in the last days, a profession" },     -- (15.5)
    { "/fgui guildevents", "the guild's events and your own from the game's calendar, the next 30 days" },     -- (15.0)
    { "/fgui lfgtags [add <words>]", "tags for the group finder: click them on, then copy the line" },     -- (15.0)
    { "/fgui honor", "honor this session and an hour, and per battleground" },     -- (15.0)
    { "/fgui bg", "show or hide the battleground panel: each base or flag and its timer" },     -- (15.0)
    { "/fgui rolelayout tank|healer|damage", "place the frames the way that suits that role" },      -- (15.0)
    { "/fgui dungeonquests [dungeon]", "every quest for a dungeon to pick up before you go, with where each starts (alone: the dungeons for your level)" },     -- (15.0)
    { "/fgui bosses [place]", "the bosses of where you are in your usual order: done, next, your note and wished loot" },     -- (15.0)
    { "/fgui phase", "mark a new phase in a boss fight (list: what you learned; clear <boss>)" },     -- (15.0)
    { "/fgui tries [place]", "tries per boss, the try it first died on, and how close you got" },     -- (15.0)
    { "/fgui council", "for the master looter or leader: the loot each group member got in your logged runs" },     -- (15.0)
    { "/fgui mobnote <text>", "a note on the monster you target, said when you target it inside (list, clear)" },     -- (15.0)
    { "/fgui repruns", "the reputation each dungeon and raid gave you a run, against your reputation goals" },     -- (15.0)
    { "/fgui preraid", "the best dungeon gear for your role, slot by slot, and where it drops" },     -- (15.0)
    { "/fgui raidcons [add <item> <n>|remove <item>|reset]", "a raid night's flasks, food and potions: what you have, what is left to get and its cost" },     -- (15.0)
    { "/fgui resist [<raid> <school> <n>]", "your resistances against each raid's aim, and the resistance gear in your bags" },     -- (15.0)
    { "/fgui cdsheet", "the group's key cooldowns by player" },     -- (15.0)
    { "/fgui lockouts calendar", "every character's lockouts by the day they reset" },     -- (15.0)
    { "/fgui raidkeys", "the keys and quest items each of your characters holds" },     -- (15.0)
    { "/fgui profplan [profession] [skill]", "the cheapest way to that skill, step by step, with a shopping list; nothing is bought for you" },     -- (15.0)
    { "/fgui bagspace [n]", "what to sell, bank or destroy to free n bag slots, what you give up least first; you do the selling" },     -- (15.0)
    { "/fgui acceptance", "the release checks to do in the real game, to tick off on this character" },
    { "/fgui rotation [from to | reset]", "the rotation helper's order: a window to reorder it, or move one place to another" },     -- (15.0)
    { "/fgui thememaker [glass|fantasy|celestial]", "the theme maker: a family, your colors, live on your UI, checked for readability; saved, it gives its code" },     -- (15.0)
    { "/fgui errors", "this session's errors, the same one from several places on one line with its count" },     -- (14.5)
    { "/fgui revive <feature>", "turn back on a feature that stopped itself after three errors (alone: which have stopped)" },     -- (14.5)
    { "/fgui taint", "the add-on's writes to the game's own tables since login, and its hooks (also /fgui support taint)" },     -- (14.5)
    { "/fgui wipe", "what went wrong in the last wipe, from what your own frames saw" },     -- (14.5)
    { "/fgui goldname [category = name]", "the gold history's categories in your own words; alone: the list" },
    { "/fgui goldcsv", "your gold history as CSV text to copy" },
    { "/fgui goldfav [item]", "an item on or off your auction favorites (shift-click it in); alone: the list with the last scan's prices" },
    { "/fgui goldfav <item> <price>", "a market alert: after each Scan prices, a line when that favorite is listed at your price (5g 20s) or less; off ends it" },     -- (15.0)
    { "/fgui sellplan", "what you could sell, to look over first; at a vendor it sells only what you tick" },
    { "/fgui pricesource", "whose price shows first in tooltips for each kind of item: your scans, Auctionator or TSM" },
    { "/fgui repgoal <faction> <standing>", "a reputation goal (honored, revered...) and the quickest ways there; alone: your reputation goals" },
    { "/fgui collect", "the mounts, pets and toys you can still get, and where; rares you have seen here (here, mounts, pets, toys or a word)" },
    { "/fgui gearplan", "the next upgrades you know of for each slot, and where they drop" },
    { "/fgui petcare", "your hunter pet (happiness, food, training points) or your warlock demons" },
    { "/fgui lockouts open", "the raids and dungeons each character can still go into this week" },
    { "/fgui goal template", "ready-made goals (a mount, an epic mount, a raid, your professions, a fresh start); also goal pet, toy, prof, share, import, by, dates, next" },
    { "/fgui ledger", "where your gold went: repairs, training, auction fees, purchases and income, by day" },
    { "/fgui craftqueue [add [n]|clear]", "the crafting queue, with the materials still to buy for all of it from their cheapest source; add puts the selected recipe in" },
    { "/fgui altsell", "what each of your other characters holds that is worth selling at the auction house" },
    { "/fgui nodevalues", "gathering by zone: an hour's worth where measured, and what each kind of node gives you" },
    { "/fgui disenchant", "what in your bags is worth more disenchanted than sold, with an enchanter on the account" },
    { "/fgui goldweek [gold|off]", "a weekly gold goal, its progress on a gem under the minimap; alone: how far this week" },
    { "/fgui repair", "what repairs cost now and after one more dungeon run, from what you have paid and your runs" },
    { "/fgui theme why", "why the theme in use is on (a holiday, a rule, the place, this character or your choice), and what follows it" },
    { "/fgui windowtheme bags <theme>", "the bag window (or quests: the quest log) in another theme of your family; off: your theme again" },
    { "/fgui bubblezone", "no chat bubbles in the place you stand (again to stop; a name: that place; \"list\": the list)" },
    { "/fgui themerules", "the theme rules in their order, which one holds now, and why" },
    { "/fgui themecheck [name]", "how readable a theme is (yours if no name), its accent, and the theme of its family most like it" },
    { "/fgui starcut", "the Starcut settings (subtle, classic, ornate or lite: a preset; reset; copy; paste <line>; check; window: off or on for the window under the mouse; windows; tip; help)" },
    { "/fgui themepack", "all your own themes as one string to share" },
    { "/fgui heard", "the last 20 lines said nearby, with the time" },
    { "/fgui heard <word>", "only the lines said nearby with that word (\"copy\": all of them in a window to copy)" },
    { "/fgui bubbles", "hide every chat bubble until you type it again (subtle, normal or loud: a preset)" },
    { "/fgui invword <word>", "the word a whisper must be for an invite (see \"Invite by whisper\")" },
    { "/fgui send <name> layout", "send your layout (or profile, or theme) to another player who has the add-on" },
    { "/fgui pack", "your whole UI (profile, layout, theme, bars, mail rules) in one string to share" },
    { "/fgui sharepreview", "look at a shared profile, layout or theme string before taking it" },
    { "/fgui website", "the add-on's website, to copy: every theme, switch and command, and a theme maker" },
    { "/fgui discord", "the invite to the Discord server, to copy: help, ideas, themes and other players" },
    { "The world" },
    { "/fgui way 45 62", "a waypoint with an arrow and the distance (alone, it clears)" },
    { "/fgui mapsize 70", "how large the smaller world map is" },
    { "/fgui rares", "the rares and treasures you have seen, and where" },
    { "/fgui level", "the zones that suit your level" },
    { "/fgui events", "holidays and events, now and in the next two weeks" },
    { "/fgui home", "which way home the home key would use" },
    { "/fgui mount", "a random favorite mount, or off the one you are on" },
    { "/fgui pet", "a random favorite pet (/fgui mount for a mount)" },
    { "Handy tools" },
    { "/fgui notepad", "a notepad for this character and one for all" },
    { "/fgui todo <text>", "a to-do list (\"daily ...\" comes back each day)" },
    { "/fgui calc 20*45", "a calculator" },
    { "/fgui timer 5m tea", "a countdown bar (also 90s, 1h30m, 2:30; \"break 10\" a break; \"off\" cancels them all)" },
    { "/fgui speak [text]", "try the spoken alerts' voice" },
    { "/fgui volume 60", "the master volume" },
    { "/fgui currency <id>", "the currency shown on the info bar" },
    { "/fgui mute <number>", "never play that sound file again" },
    { "/fgui buttons", "the minimap buttons the collector has gathered, by name" },
    { "/fgui media", "fonts and bar textures other add-ons offer (/fgui font, /fgui bartexture)" },
    { "Settings and backups" },
    { "/fgui access", "the accessibility settings (/fgui access copy: all of them in one line to share; paste: take one; check: settings that may help)" },
    { "/fgui read", "read aloud what is under the mouse, the quest you are reading, or the last whisper (tooltip, quest, whisper)" },
    { "/fgui keys left | numpad | back", "keys for one hand: round W, A, S and D, or all on the number pad; back puts your keys as they were" },
    { "/fgui contrast", "the high-contrast theme of the family you use" },
    { "/fgui textsize 120", "all the add-on's lettering at that size, in percent (70 to 200; \"reset\" is as it came)" },
    { "/fgui uisize 90", "the whole interface at that size, in percent of the game's (50 to 150; \"reset\" is as it came)" },
    { "/fgui backup", "the backups of your settings, made before each update, once a day and before a reset; click one to see how to put it back" },
    { "/fgui data", "what each part of the add-on keeps, roughly how big, and a tidy-up that asks before it removes anything" },
    { "/fgui history", "what you changed in this profile, and when; click a change to undo it" },
    { "/fgui reset", "put this profile back to how it came (type it twice; a backup is kept)" },
    { "/fgui safe", "safe mode: after your /reload only the core starts, every feature off (again to leave it)" },
    { "/fgui windows reset", "the game's windows open in their usual places again" },
    { "/fgui conflicts on|off", "stand aside for other add-ons that do the same job, or not" },
    { "If something is wrong" },
    { "/fgui check", "a report on what is running and what the game allows" },
    { "/fgui check new", "try each feature added since 11.6 and report what works, to copy and send" },
    { "/fgui selftest", "work through the add-on and list what passed and what did not" },
    { "/fgui selftest live", "what this game client offers the newest features: functions, the fields they give back, events seen; as a code to send" },
    { "/fgui report", "everything needed to report a problem, ready to copy (the Report a problem button in /fgui does the same)" },
    { "/fgui health", "checks that everything this version uses is still in the game, and lists what the last check after a game update found" },
    { "/fgui crashes", "the crash reports kept while Keep crash reports is on (Accessibility); /fgui crashes clear offers to empty the list" },
    { "/fgui blocked", "anything the game refused to let the add-on do, and where" },
    { "/fgui memory", "how much memory the add-on is using" },
    { "/fgui addons", "every add-on by the memory it uses" },
    { "/fgui perf [seconds]", "how much time each part of the add-on takes" },
    { "/fgui perf fight", "measure the add-on through your next fight, then a report to send" },
    { "/fgui perf memory", "each part's memory against its budget" },
    { "/fgui perf startup", "how long each feature took to start, and which started after the loading screen" },
    { "/fgui perf packs", "how long the core and each optional pack took at login" },
    { "/fgui packs", "the optional packs: which are installed, their versions, what each adds and where to get it" },
    { "/fgui doctor", "the self-check, the version check and the conflict check, with what to fix first" },
    { "/fgui changed", "only the settings that differ from how they came, each with a reset" },
    { "/fgui setup layout", "the setup again for your layout and features, leaving your look as it is" },
    { "/fgui tree", "how the window under your mouse is built (for restyling requests)" },
    { "/fgui strings", "every label shown so far, laid out for translators" },
}

SLASH_FANTASYGLASSUI1 = "/fgui"
SLASH_FANTASYGLASSUI2 = "/fantasyglass"
SLASH_FANTASYGLASSUI3 = "/sui"                              -- the command from when this was called StylishUI still works
-- The smaller tools, by the word after /fgui. Each is given whatever follows the word, as typed.
ns.toolCommands = {
    alts = function() if ns.ShowCharacters then ns:ShowCharacters() end end,
    send = function(t) ns:SendCommand(t) end,
    sort = function() ns:SortBags() end,
    kicks = function(t) ns:KickCommand(t) end,
    crafts = function(t) ns:ShowCrafts(t) end,
    quiet = function() ns:ToggleQuiet() end,
    streamer = function() ns:ToggleStreamer() end,
    testgroup = function() ns:ToggleTestGroup() end,
    showcase = function() ns:ToggleShowcase() end,
    drops = function(t) ns:ShowDrops(t) end,
    wish = function() ns:ShowWishlist() end,
    wishlist = function() ns:ShowWishlist() end,
    farm = function(t) return ns:OptionalAnalyticsCall("Farm", t) end,
    runs = function() ns:ShowRuns() end,
    gear = function() if ns.ShowGear then ns:ShowGear() end end,
    stats = function() return ns:OptionalAnalyticsCall("ShowLifetime") end,
    set = function(t) ns:SetCommand(t) end,
    threat = function() if ns.ToggleThreatMeter then ns:ToggleThreatMeter() else ns:Print("The threat meter is switched off (Combat › Damage and threat).") end end,
    screenshot = function() ns:ToggleShowcase() end,
    checknew = function() ns:CheckNew() end,
    bossnote = function(t) ns:BossNoteCommand(t) end,
    death = function(t)
        if ns.Trim(t or ""):lower() == "replay" and ns.ShowDeathReplay then return ns:ShowDeathReplay() end     -- (15.0)
        if ns.Trim(t or ""):lower() == "export" and ns.ShowDeathExport then return ns:ShowDeathExport() end     -- (15.5)
        ns:ShowDeathRecap()
    end,
    ah = function() ns:ShowWorthSelling() end,
    home = function() ns:HomeCommand() end,
    backup = function(t) ns:BackupCommand(t) end,
    data = function(t) ns:DataCommand(t) end,
    health = function(t) ns:HealthCommand(t) end,
    crashes = function(t) ns:CrashCommand(t) end,
    history = function() ns:ShowSettingHistory() end,
    pack = function() ns:ShowCopyBox(ns:ExportPack(), ns:Tr("Your whole UI in one string: Ctrl+C to copy. Anyone with Fantasy Glass UI can paste it in Profiles, Preview a shared string.")) end,
    equipbest = function() ns:EquipBest() end,
    main = function(t) ns:MainCommand(t) end,
    pet = function() ns:SummonPet() end,
    reps = function() ns:ShowReps() end,
    hideonframe = function(t) ns:ListCommand("auraBlock", t, "Hidden on frames") end,
    talents = function(t) ns:TalentCommand(t) end,
    events = function() ns:ShowEvents() end,
    comp = function() ns:ShowComposition() end,
    bgscore = function() ns:ShowBattlegroundScore() end,
    bagrules = function(t) ns:BagRulesCommand(t) end,
    mailrules = function(t) ns:MailRulesCommand(t) end,
    sharepreview = function(t) if ns.Trim(t) ~= "" then ns:PreviewShared(t) else ns:ShowSharePreview() end end,
    website = function() ns:ShowCopyBox("https://fantasyglassui.com", ns:Tr("The add-on's website: Ctrl+C to copy, then paste it in your browser.")) end,
    discord = function() ns:ShowDiscord() end,
    pull = function(t) ns:CountdownCommand("pull", t) end,
    ["break"] = function(t) ns:CountdownCommand("break", t) end,
    toolmenu = function() ns:ToggleToolsMenu() end,
    checklist = function(t) ns:ChecklistCommand(t) end,
    gallery = function() ns:ShowGallery() end,
    selftest = function(t) ns:SelfTestCommand(t) end,              -- (15.0) "live": SelfTestLive15.lua
    speak = function(t) if ns:Speak(ns.Trim(t) ~= "" and ns.Trim(t) or ns:Tr("Fantasy Glass UI is speaking.")) then return end
        ns:Print("Nothing was said: %s", tostring(ns.speakState or "spoken alerts are not available")) end,
    tour = function(t) ns:TourCommand(t) end,                       -- (15.0: /fgui tour windows)
    whatsthis = function() ns:WhatsThis() end,
    level = function() ns:ShowLevelZones() end,
    profcd = function() ns:ShowProfCooldowns() end,
    briefing = function() return ns:OptionalAnalyticsCall("ShowBriefing") end,
    recap = function(t) return ns:OptionalAnalyticsCall("ShowRecap", t) end,
    skillups = function() ns:ShowSkillUps() end,
    textsize = function(t) ns:SizeCommand("fontScale", t, 70, 200) end,      -- (14.5: up to 175; 15.0: 200)
    uisize = function(t) ns:SizeCommand("uiScale", t, 50, 150) end,
    read = function(t) ns:ReadAloud(t) end,
    access = function(t) ns:AccessCommand(t) end,
    keys = function(t)
        local w = (t or ""):match("^%s*(%S*)"):lower()
        if w == "left" or w == "numpad" then ns:UseKeyPreset(w)
        elseif w == "back" then ns:RestoreKeys()
        else ns:ShowKeySheet() end
    end,
    contrast = function() ns:UseHighContrast() end,
    perf = function(t) ns:PerfCommand(t) end,
    session = function() if ns.ShowSession then ns:ShowSession() else ns:PrintSession() end end,
    rares = function() ns:ShowRares() end,
    queue = function(t) ns:QueueCommand(t) end,
    goal = function(t) ns:GoalCommand(t) end,
    ready = function(t)
        if ns.Trim(t or ""):lower() == "me" then return ns:ReadyMe() end
        if not ns:ReadyReport() then ns:Print("Not during a fight: the game hides buffs from add-ons until it is over.") end end,
    remind = function(t) ns:ListCommand("remindBuffs", t, "Missing buff reminder") end,
    hidebuff = function(t) ns:ListCommand("auraHide", t, "Hidden buffs") end,
    theme = function(t) ns:ThemeCommand(t) end,                 -- (14.0; "/fgui theme" alone is caught before this)
    keyword = function(t) ns:ListCommand("keywords", t, "Chat keywords") end,
    bubblemute = function(t) ns:ListCommand("bubbleMute", t, "Muted bubbles") end,
    stopped = function() ns:ShowStopLog() end,                     -- (15.5) Reliability155.lua
    feedback = function() ns:ShowFeedback() end,                   -- (15.5)
    issues = function() ns:ShowKnownIssues() end,                  -- (15.5)
    themegallery = function(t) ns:ThemeGalleryCommand(t) end,       -- (15.5, ideas 141 and 160)
    framesonly = function() ns:FramesOnly() end,                    -- (15.5, idea 152)
    framelayout = function(t) ns:FrameLayoutCommand(t) end,         -- (15.5, idea 154)
    cbthemes = function(t) ns:ColorBlindThemesCommand(t) end,       -- (15.5, idea 157)
    profdash = function() if ns:LoadGold() and ns.ShowProfDash then ns:ShowProfDash() end end,     -- (15.5) secd
    skillcolors = function(t) if ns:LoadGold() and ns.ShowSkillColours then ns:ShowSkillColours(t) end end,     -- (15.5) secd
    matsource = function(t) if ns:LoadGold() and ns.ShowMaterialSource then ns:ShowMaterialSource(t) end end,     -- (15.5) secd
    posttime = function() if ns:LoadGold() and ns.ShowPostTime then ns:ShowPostTime() end end,     -- (15.5) secd
    gatherruns = function() if ns:LoadGold() and ns.ShowGatherRuns then ns:ShowGatherRuns() end end,     -- (15.5) secd
    bankalt = function(t) if ns:LoadGold() and ns.ShowBankAlt then ns:ShowBankAlt(t) end end,     -- (15.5) secd
    profquests = function() if ns:LoadGold() and ns.ShowProfQuests then ns:ShowProfQuests() end end,     -- (15.5) secd
    altboard = function() ns:ShowAltBoard155() end,                 -- (15.5) Belongings155.lua: every character on one board
    charnote = function(t) ns:CharNoteCommand155(t) end,            -- (15.5)
    altgoal = function(t) ns:AltGoalCommand155(t) end,              -- (15.5)
    spaceplan = function() ns:ShowSpacePlan155() end,               -- (15.5)
    mailhistory = function(t) ns:ShowMailHistory155(t) end,         -- (15.5)
    runcard = function(t) ns:RunCardCommand155(t) end,                     -- (15.5) Endgame155Runs.lua
    loothistory = function(t) ns:LootHistoryCommand155(t) end,             -- (15.5)
    dungeonready = function(t) ns:DungeonReadyCommand155(t) end,           -- (15.5)
    raidplan = function(t) ns:RaidPlan155(t) end,                   -- (15.5) Endgame155Raid.lua
    groupcons = function() ns:GroupCons155() end,                   -- (15.5)
    softres = function(t) ns:SoftRes155(t) end,                     -- (15.5)
    worldboss = function(t) ns:WorldBoss155(t) end,                 -- (15.5)
    repgear = function() ns:RepGear155() end,                       -- (15.5)
    partycheck = function() ns:PartyCheckCommand() end,             -- (15.5) SocialSecG155.lua
    lootnotes = function() ns:ShowLootNotes() end,                  -- (15.5)
    motd = function() ns:ShowMotdHistory() end,                     -- (15.5)
    gblog = function(t) ns:GuildBankLogCommand(t) end,              -- (15.5)
    ignored = function(t) ns:IgnoredCommand(t) end,                 -- (15.5)
    chathide = function(t) ns:ChatHideCommand(t) end,               -- (15.5)
    honorgoal = function(t) ns:HonorGoalCommand(t) end,             -- (15.5) PvPSecG155.lua
    callouts = function(t) ns:CalloutsCommand(t) end,               -- (15.5)
    duels = function() ns:ShowDuels() end,                          -- (15.5)
    pvplog = function() ns:ShowPvPLog() end,                        -- (15.5)
    marks = function(t) ns:MarksCommand(t) end,                     -- (15.5)
    dummy = function(t) return ns:OptionalAnalyticsCall("DummyCommand", t) end,                   -- (15.5) CombatSecF155.lua
    castwatch = function(t) if ns.CastWatchCommand then ns:CastWatchCommand(t) end end,       -- (15.5)
    talentplan = function(t) if ns.TalentPlanCommand then ns:TalentPlanCommand(t) end end,    -- (15.5)
    classguide = function(t) if ns.ShowClassGuide then ns:ShowClassGuide(t) end end,          -- (15.5)
    glossary = function(t) ns:ShowGlossary(t) end,                   -- (15.5) AccessHelp155.lua
    tutorial = function(t) ns:TutorialCommand(t) end,                -- (15.5)
    changes = function(t) ns:ShowChangesByArea(t) end,               -- (15.5)
    troubleshoot = function() ns:ShowTroubleshoot() end,             -- (15.5)
    colorcheck = function() ns:ShowColorCheck() end,                 -- (15.5)
    want = function(t) ns:WantCommand(t) end,                       -- (15.0) SettingsHelp15.lua: settings by goal
    chartype = function(t) ns:CharTypeCommand(t) end,               -- (15.0) a profile for main, alt or bank characters
    importbars = function(t) ns:ImportBarsCommand(t) end,           -- (15.0) layouts from Bartender4, Dominos, ElvUI, Shadowed Unit Frames
    dailytip = function(t) ns:DailyTipCommand(t) end,               -- (15.0)
    settingcheck = function() ns:ShowSettingsCheck() end,           -- (15.0) settings that fight each other
    resetpart = function(t) ns:ResetPartCommand(t) end,             -- (15.0) only bars, frames or bags
    shortcuts = function() ns:ShowShortcuts() end,                  -- (15.0) every key in one window
    switches = function() ns:ShowSwitchSummary() end,               -- (15.0) what is on and off at a glance
    quicksetup = function() ns:ShowQuickSetup() end,                -- (15.0) the setup in three questions
    welcome = function()                                            -- (17.0) the welcome again: design, layout, role
        if ns.Remastered17 and ns.Remastered17() then                  -- (17.0 in Fantasy Glass UI: the 17.0 build's setup greets instead)
            ns:Print("With the 17.0 frames, the setup is |cffffff00/fgui setup|r. This welcome is for the classic frames (|cffffff00/fgui classic|r).")
            return
        end
        ns:ShowWelcome17()
    end,
    layout17 = function(t)                                          -- (17.0) every panel where the 17.0 mockup has it
        ns:Layout17Command(t)
        if ns.Remastered17 and ns.Remastered17() then                  -- (17.0 in Fantasy Glass UI: its frames are placed in its studio)
            ns:Print("The 17.0 frames are placed with |cffffff00/fgui move|r; this layout places the other panels.")
        end
    end,
    assign = function(t) if ns.AssignCommand then ns:AssignCommand(t) end end,                -- (15.0) CombatCues15.lua
    finisher = function(t) if ns.FinisherCommand then ns:FinisherCommand(t) end end,          -- (15.0)
    rangespell = function(t) if ns.RangeSpellCommand then ns:RangeSpellCommand(t) end end,    -- (15.0)
    fights = function(t) return ns:OptionalAnalyticsCall("ShowFightLog", t) end,                  -- (15.0) CombatReview15.lua
    classtips = function(t) if ns.ShowClassTips then ns:ShowClassTips(t) end end,             -- (15.0)
    postpresets = function() ns:ShowPostPresets() end,     -- (15.0) secc
    recipes = function() if ns:LoadGold() and ns.ShowRecipeTracker then ns:ShowRecipeTracker() end end,     -- (15.0) secc
    nodetimers = function() if ns:LoadGold() and ns.ShowNodeTimers then ns:ShowNodeTimers() end end,     -- (15.0) secc
    profprofit = function() if ns:LoadGold() and ns.ShowProfessionProfit then ns:ShowProfessionProfit() end end,     -- (15.0) secc
    reagentplan = function() if ns:LoadGold() and ns.ShowReagentPlan then ns:ShowReagentPlan() end end,     -- (15.0) secc
    sellwell = function() if ns:LoadGold() and ns.ShowSellWell then ns:ShowSellWell() end end,     -- (15.0) secc
    enchantlist = function() if ns:LoadGold() and ns.ShowEnchantList then ns:ShowEnchantList() end end,     -- (15.0) secc
    fishspots = function() if ns:LoadGold() and ns.ShowFishSpots then ns:ShowFishSpots() end end,     -- (15.0) secc
    ahhistory = function() if ns:LoadGold() and ns.ShowAuctionHistory then ns:ShowAuctionHistory() end end,     -- (15.0) secc
    find = function(t) ns:ShowFind15(t) end,                        -- (15.0) Belongings15.lua
    banktabs = function() ns:ShowBankTabs15() end,                  -- (15.0)
    itemage = function() ns:ShowItemAge15() end,                    -- (15.0)
    clutter = function() ns:ShowClutter15() end,                    -- (15.0)
    setshared = function() ns:ShowSetShared15() end,                -- (15.0)
    mailcal = function() ns:ShowMailCalendar15() end,               -- (15.0)
    itemnote = function(t) ns:ItemNoteCommand15(t) end,             -- (15.0)
    alttasks = function() ns:ShowAltTasks15() end,                  -- (15.0)
    ilvl = function() ns:ShowIlvl15() end,                          -- (15.0)
    questclean = function() ns:ShowQuestClean15() end,              -- (15.0)
    partyquests = function() ns:ShowPartyQuests() end,             -- (15.0) SocialSecF15.lua
    spam = function(t) ns:SpamCommand(t) end,                       -- (15.0)
    guild = function(t) ns:ShowGuildRoster(t) end,                  -- (15.0)
    guildevents = function() ns:ShowGuildEvents() end,              -- (15.0)
    lfgtags = function(t) ns:LfgTagsCommand(t) end,                 -- (15.0)
    honor = function() ns:ShowHonor() end,                          -- (15.0) PvPSecF15.lua
    bg = function() ns:ToggleBattlegroundPanel() end,               -- (15.0)
    rolelayout = function(t) return ns:RoleLayoutCommand(t) end,      -- (15.0, idea 133)
    dungeonquests = function(t) if ns:LoadPlanner() and ns.DungeonQuests15 then ns:DungeonQuests15(t) end end,     -- (15.0) Planner15DungeonQuests.lua
    bosses = function(t) ns:Bosses15(t) end,                        -- (15.0) Endgame15Runs.lua
    phase = function(t) ns:Phase15Command(t) end,                   -- (15.0)
    tries = function(t) ns:Tries15(t) end,                          -- (15.0)
    council = function() ns:Council15() end,                        -- (15.0)
    mobnote = function(t) ns:MobNote15Command(t) end,               -- (15.0)
    repruns = function() ns:RepRuns15() end,                        -- (15.0)
    preraid = function() ns:PreRaid15() end,                        -- (15.0) Endgame15Prep.lua
    raidcons = function(t) ns:RaidCons15(t) end,                    -- (15.0)
    resist = function(t) ns:Resist15(t) end,                        -- (15.0)
    cdsheet = function() ns:CDSheet15() end,                        -- (15.0)
    raidkeys = function() ns:RaidKeys15() end,                      -- (15.0)
    profplan = function(t) if ns:LoadGold() and ns.GoldProfPlanCommand then ns:GoldProfPlanCommand(t) end end,     -- (15.0) GoldProfPlan.lua
    bagspace = function(t) if ns:LoadGold() and ns.GoldBagSpaceCommand then ns:GoldBagSpaceCommand(t) end end,     -- (15.0) GoldBagSpace.lua
    acceptance = function() ns:ShowLiveAcceptance() end,           -- (15.0) SelfTestLive15.lua
    rotation = function(t) ns:RotationCommand(t) end,            -- (15.0) RotationHelper15.lua
    thememaker = function(t) ns:ThemeMakerCommand(t) end,       -- (15.0, idea 119) ThemeEditor.lua
    errors = function() ns:ShowErrorGroups() end,                   -- (14.5) SafetyNet.lua
    revive = function(t) ns:ReviveCommand(t) end,                   -- (14.5)
    taint = function() ns:ShowGameWrites() end,                     -- (14.5) TaintLedger.lua
    wipe = function() return ns:OptionalAnalyticsCall("ShowWipeReview") end,     -- (14.5)
    goldname = function(t) ns:GoldNameCommand(t) end,               -- (14.5) EconomyMore.lua
    goldcsv = function() return ns:OptionalAnalyticsCall("ShowGoldCSV") end,                      -- (14.5)
    goldfav = function(t) ns:GoldFavCommand(t) end,                 -- (14.5)
    sellplan = function() ns:ShowSellPlan() end,                    -- (14.5)
    pricesource = function() ns:ShowPriceSources() end,             -- (14.5)
    repgoal = function(t) ns:Goals14RepCommand(t) end,            -- (14.5) Goals14Rep.lua
    collect = function(t) ns:ShowCollector(t) end,                -- (14.5) CollectPlanner.lua
    gearplan = function() ns:ShowGearPlan() end,                  -- (14.5) Goals14Gear.lua
    petcare = function() ns:ShowPetHelper() end,                  -- (14.5) Goals14Class.lua
    ledger = function() return ns:OptionalAnalyticsCall("ShowLedger") end,                                    -- (14.5)
    craftqueue = function(t) if ns:LoadGold() and ns.GoldQueueCommand then ns:GoldQueueCommand(t) end end,     -- (14.5) GoldCraftQueue.lua
    altsell = function() if ns:LoadGold() and ns.ShowAltSell then ns:ShowAltSell() end end,                   -- (14.5)
    nodevalues = function() if ns:LoadGold() and ns.ShowNodeValues then ns:ShowNodeValues() end end,          -- (14.5)
    disenchant = function() ns:ShowDisenchant() end,                -- (14.5) EconomyMarket.lua
    goldweek = function(t) ns:GoldWeekCommand(t) end,               -- (14.5) EconomyActivity.lua
    repair = function() ns:ShowRepairForecast() end,                -- (14.5)
    windowtheme = function(t) ns:WindowThemeCommand(t) end,         -- (14.0) ThemeAccentRoles.lua
    bubblezone = function(t) ns:BubbleZoneCommand(t) end,           -- (14.0) ChatBubbles.lua
    themerules = function() ns:ThemeRulesCommand() end,           -- (14.0) ThemeRules.lua
    themecheck = function(t) ns:ThemeCheckCommand(t) end,         -- (14.0) ThemeEditor.lua
    starcut = function(t) ns:StarcutCommand(t) end,              -- (14.0)
    themepack = function() ns:ShowCopyBox(ns:ExportThemePack(), ns:Tr("All your own themes in one string. Paste it into Import on the Look tab.")) end,      -- (14.0)
    heard = function(t) ns:ShowHeard(t) end,
    bubbles = function(t) ns:BubblesCommand(t) end,
    execute = function(t) ns:ExecuteCommand(t) end,
    mount = function() ns:MountUp() end,
    note = function(t) ns:NoteCommand(t) end,
    recent = function() ns:ShowRecent() end,
    missing = function() ns:ShowMissing() end,
    rolls = function(t) ns:ShowRolls(t) end,
    lockouts = function(t) if ns.Goals14Lockouts and ns:Goals14Lockouts(t) then return end ns:ShowLockouts() end,   -- (14.5: "open")
    raidsort = function(t) ns:RaidSortCommand(t) end,
    resetinstances = function() ns:ResetInstancesNow() end,
    way = function(t) ns:WayCommand(t) end,
    mapsize = function(t) ns:MapSizeCommand(t) end,
    restock = function(t) ns:RestockCommand(t) end,
    gold = function() ns:ShowGold() end,
    shop = function(t) ns:ShowShopping(t) end,
    trades = function() ns:ShowTrades() end,
    deposit = function() ns:DepositMaterials() end,
    loot = function(t) ns:ShowLoot(t) end,
    whispers = function(t) ns:WhispersCommand(t) end,               -- (15.0: a name, or clear)
    chattabs = function(t) ns:ChatTabsCommand(t) end,               -- (15.0: questing, raiding, trading)
    spec = function(t) ns:SwitchTalentSet(tonumber(t)) end,
    volume = function(t) ns:VolumeCommand(t) end,
    currency = function(t) ns:CurrencyCommand(t) end,
    notepad = function() ns:ShowNotepad() end,
    todo = function(t) ns:TodoCommand(t) end,
    calc = function(t) ns:CalcCommand(t) end,
    media = function() ns:MediaCommand("list", "") end,
    font = function(t) ns:MediaCommand("font", t) end,
    bartexture = function(t) ns:MediaCommand("bar", t) end,
    mute = function(t) ns:MuteCommand(t) end,
    unmute = function(t) ns:MuteCommand("remove " .. t) end,
    addons = function() ns:ShowAddons() end,
    tools = function() ns:ToggleConfig("tools") end,
    guide = function(t) ns:GuideCommand(t) end,
    guides = function(t) ns:GuideCommand(t) end,
    bars = function() ns:ToggleConfig("bars") end,
    buttons = function()
        if not ns.ButtonBagLines then ns:Print("The minimap button collector is switched off."); return end
        ns:ShowTextWindow("Minimap buttons", table.concat(ns:ButtonBagLines(), "\n"))
    end,
    ask = function(t)
        if ns.AskPlace and ns:AskPlace(t) then return end      -- (14.5) "where is the nearest innkeeper": AskPlaces145.lua
        if ns:LoadOptions() and ns.GuidePrint then ns:GuidePrint(t) end
    end,
}
-- Runs one of them if `msg` starts with its word. Returns true when it did.
function ns:ToolCommand(msg, raw)
    local word = msg:match("^(%S+)")
    local fn = word and ns.toolCommands[word]
    if not fn then return false end
    local rest = (raw or msg):gsub("^%s*%S+%s*", "", 1)
    local ok, err = pcall(fn, rest)
    if not ok then ns:PrintRaw("|cffff4444/fgui " .. word .. ":|r " .. tostring(err))
    elseif err~=false and ns.toolsRegistry then ns.toolsRegistry.noteCommand(word,rest) end
    return true
end

local function LegacySlash(msg, initialized)
    local raw = strtrim(msg or "")
    msg = (raw:gsub("[A-Z]", function(c) return string.char(c:byte() + 32) end))   -- (A-Z only, as the game does: a system's own lowercase can mangle é or ç)
    if not initialized then ns:InitDB() end
    if msg == "reset" then
        ns:ResetProfileCommand()
    elseif msg == "setup" or msg == "role" then
        ns:ShowSetup()
    elseif msg == "setup layout" then                               -- (16.0) the setup again, the look left as it is
        if ns:LoadOptions() and ns.SetupKeepLook16 then ns:SetupKeepLook16() end
    elseif msg == "move" then
        ns:ToggleMove()
    elseif msg == "test" or msg == "preview" then
        ns:TogglePreview()
    elseif msg == "profile" or msg == "profiles" then
        ns:ToggleConfig("profiles")
    elseif msg == "layout" then
        ns:ToggleConfig("layout")
    elseif msg == "colors" then
        ns:ToggleConfig("colors")
    elseif msg == "look" or msg == "theme" then
        ns:ToggleConfig("look")
    elseif msg == "clickcast" then
        ns:ToggleConfig("clickcast")
    elseif msg == "combat" then
        ns:ToggleConfig("combat")
    elseif msg == "check new" then
        ns:CheckNew()
    elseif msg == "check" then
        ns:SelfCheck()
    elseif msg == "language" or msg:sub(1, 9) == "language " then
        -- /fgui language            lists the choices
        -- /fgui language deutsch    (or: de, german, english, en, français, fr, español, es, auto)
        local want = msg:sub(10):gsub("^%s+", ""):gsub("%s+$", "")
        local ALIAS = { auto = "auto", game = "auto", en = "enUS", english = "enUS", enus = "enUS",
                        de = "deDE", deutsch = "deDE", german = "deDE", dede = "deDE",
                        fr = "frFR", ["français"] = "frFR", francais = "frFR", french = "frFR", frfr = "frFR",
                        es = "esES", ["español"] = "esES", espanol = "esES", spanish = "esES", eses = "esES",
                        it = "itIT", italiano = "itIT", italian = "itIT", itit = "itIT",
                        pt = "ptBR", ["português"] = "ptBR", portugues = "ptBR", portuguese = "ptBR", ptbr = "ptBR",
                        ru = "ruRU", ["русский"] = "ruRU", russian = "ruRU", ruru = "ruRU",
                        ko = "koKR", ["한국어"] = "koKR", korean = "koKR", kokr = "koKR",
                        zh = "zhCN", cn = "zhCN", ["简体中文"] = "zhCN", ["中文"] = "zhCN", chinese = "zhCN", zhcn = "zhCN" }
        local code = ALIAS[want]
        if code then
            if ns:SetLanguage(code) then
                ns:PrintRaw(ns:LanguageName(code) .. ". /reload")
            else
                ns:PrintRaw(ns:LanguageName(ns:Language()))
            end
        else
            ns:PrintRaw("/fgui language  auto | english | deutsch | français | español | italiano | português | russian | korean | chinese")
        end
    elseif msg:sub(1, 5) == "sell " or msg:sub(1, 5) == "keep " or msg == "sell" or msg == "keep" then
        -- /fgui sell [item]   put an item on the "always sell" list, or take it off (shift-click it into the chat line)
        -- /fgui keep [item]   the same for the "never sell" list
        -- /fgui sell list     what is on each list
        local kind, rest = msg:sub(1, 4), msg:sub(6)
        local id = ns:ItemIDOf(rest)
        if id then
            local now = (ns:ItemListState(id) ~= kind) and kind or nil
            ns:SetItemList(id, now)
            local name = (ns:GetItemInfo(id)) or (ns:Tr("Item") .. " " .. id)
            ns:Print(now == "sell" and "%s will always be sold with your junk." or now == "keep" and "%s will never be sold with your junk." or "%s is off both lists.", tostring(name))
        else
            for _, which in ipairs({ "sell", "keep" }) do
                local names = {}
                for itemID in pairs(ns.root and ns.root[which .. "List"] or {}) do names[#names + 1] = tostring((ns:GetItemInfo(itemID)) or (ns:Tr("Item") .. " " .. itemID)) end
                table.sort(names)
                ns:Print(which == "sell" and "Always sold: %s" or "Never sold: %s", #names > 0 and table.concat(names, ", ") or ns:Tr("nothing"))
            end
            ns:Print("To change a list: /fgui sell or /fgui keep, a space, then shift-click the item.")
        end
    elseif msg == "windows reset" or msg == "windows" then
        if msg == "windows" then ns:Print("/fgui windows reset - the game's windows open in their usual places again") else ns:ResetWindowPositions() end
    elseif msg == "memory" then
        -- how much memory the add-on is using, without loading the options to find out
        if UpdateAddOnMemoryUsage and GetAddOnMemoryUsage then
            UpdateAddOnMemoryUsage()
            local text = format("%.0f KB.", tonumber(GetAddOnMemoryUsage(ADDON)) or 0)
            if ns.optionsLoaded then
                text = text .. "  " .. format(ns:Tr("Options, setup and self-check: %.0f KB more (opened this session)."), tonumber(GetAddOnMemoryUsage(OPTIONS)) or 0)
            else
                text = text .. "  " .. ns:Tr("Options, setup and self-check: not loaded (they load the first time one is opened).")
            end
            ns:PrintRaw(text)
        else
            ns:Print("This game client does not report add-on memory.")
        end
    elseif ns:ToolCommand(msg, raw) then
        -- (one of the smaller tools: see ns.toolCommands)
    elseif msg == "alts" or msg == "characters" then
        if ns.ShowCharacters then ns:ShowCharacters() end
    elseif msg == "timer" or msg:sub(1, 6) == "timer " then
        if ns.TimerCommand then ns:TimerCommand(raw:gsub("^%s+", ""):sub(7)) end
    elseif msg == "meter reset" then
        if not (ns.ResetMeter and ns:ResetMeter()) then ns:Print("The damage meter could not be reset from here.") end
    elseif msg == "invword" or msg:sub(1, 8) == "invword " then
        -- /fgui invword           says the word
        -- /fgui invword invite    changes it
        local want = msg:sub(9):gsub("^%s+", ""):gsub("%s+$", "")
        if want:find("%s") then ns:Print("The invite word is one word, with no spaces."); return end
        if want ~= "" then ns.db.whisperInviteWord = want end
        ns:Print("Whisper invites answer to the word \"%s\".", ns.InviteWord and ns:InviteWord() or "inv")
        if not ns.db.whisperInvite then ns:Print("They are switched off: see \"Invite by whisper\" in Chat and people › Whispers and invites.") end
    elseif msg == "meter" then
        if ns.ToggleMeter then ns:ToggleMeter() else ns:Print("The damage meter is not a drawer right now (see \"Damage meter: drawer on the chat box\" in Combat › Damage and threat).") end
    elseif msg == "blocked" then
        -- what the game counts as "Interface actions failed because of this AddOn", with the place each came from
        local lines = ns.BlockedLines and ns:BlockedLines(8) or { "Blocked actions: not being counted." }
        for i, line in ipairs(lines) do
            if i == 1 then ns:PrintRaw(line) else ns:PrintRaw(line) end
        end
        if ns.blocked and ns.blocked.total > 0 then ns:PrintRaw("  /fgui report puts this in a form you can send.") end
    elseif msg == "undo" then
        ns:Undo()
    elseif msg == "safe" or msg == "safe on" or msg == "safe off" then
        -- /fgui safe       into safe mode (every feature off), or out of it again
        -- (14.5) the add-on never reloads itself (the game can refuse it): the choice is kept, and /reload finishes it
        local want = (msg == "safe on") or (msg == "safe" and not ns.safeMode)
        if ns.Safe17 then ns.Safe17(want) end                        -- (17.0 in Fantasy Glass UI: the 17.0 frames go to safe mode and back with it)
        if ns:SetSafeMode(want) then
            ns:Print(want and "Safe mode is on: type /reload and only the core starts, with every feature off." or "Safe mode is off: type /reload and your features start again.")
        else
            ns:Print(want and "Safe mode is already set: type /reload if it has not started yet." or "Safe mode is not on.")
        end
    elseif msg == "demo" then
        ns:ToggleDemo()
    elseif msg == "report" then
        ns:ProblemReport()
    elseif msg == "clean" or msg:sub(1, 6) == "clean " then
        ns:CleanScreen(tonumber(msg:sub(7)))
    elseif msg == "conflicts on" or msg == "conflicts off" then
        ns.db.stepAside = (msg == "conflicts on")
        ns:Print(ns.db.stepAside and "Fantasy Glass UI will leave jobs to other add-ons that do them. /reload to apply."
            or "Fantasy Glass UI will run all its features even beside add-ons that do the same job. /reload to apply.")
    elseif msg == "bind" then
        ns:ToggleKeybindMode()
    elseif msg == "session" then
        if ns.ShowSession then ns:ShowSession() else ns:PrintSession() end
    elseif msg == "new" then
        if ns.ShowPatchNotes then ns:ShowPatchNotes(ns:PatchNoteEntries(true)) else ns:ShowTextWindow("What's new in Fantasy Glass UI", ns:WhatsNew(true)) end
    elseif msg == "strings" then
        ns:ExportStrings()
    elseif msg == "tree" then
        ns:DumpTree()                                   -- the window under the mouse
    elseif msg:sub(1, 5) == "tree " then
        ns:DumpTree(strtrim(raw:sub(6)))
    elseif msg == "status" then
        local role = ns.roles[ns.db.role] and ns.roles[ns.db.role].label or "none"
        ns:PrintRaw("role: " .. role)
        local listed = {}
        for _, m in ipairs(ns.modules) do
            if not listed[m.key] and m.key ~= "fallbacks" then
                listed[m.key] = true
                ns:PrintRaw(format("  %s: %s", m.key, ns.loaded[m.key] and "|cff33ff66on|r" or "|cffff4444off|r"))     -- (feature keys: not for translating)
            end
        end
        if ns.ExtrasStatusLines155 then                    -- (15.5) and every 15.0 extra that is switched on (FinishPolish155.lua)
            for _, line in ipairs(ns.ExtrasStatusLines155()) do ns:PrintRaw(line) end
        end
    elseif msg == "help" or msg:sub(1, 5) == "help " then
        ns:ShowHelp(msg:sub(6))
    elseif msg == "" or msg == "options" or msg == "config" or msg == "show" or msg == "classic" then
        ns:ToggleConfig()
    else
        if ns.HiddenCommand and ns.HiddenCommand(msg, raw) then return end   -- (Folders.lua's /fgui plan)
        if ns.Knows17 and ns.Knows17(msg) then                       -- (17.0) not ours: the 17.0 build's command, when it has one
            ns.Remastered17().dispatch(raw)                          -- (17.0 in Fantasy Glass UI: after the 16.x packs' words, and only its own words)
            return
        end
        local near = ns.ClosestCommand(msg)
        if near then
            ns:Print("\"%s\" is not a command. Did you mean |cffffff00/fgui %s|r?", raw, near)
        elseif #ns.HelpMatches(ns.commandRegistry and ns.commandRegistry.helpLines() or ns.helpLines, msg) > 0 then
            ns:Print("\"%s\" is not a command. These mention it:", raw)
            ns:ShowHelp(msg)
        else
            ns:Print("\"%s\" is not a command. |cffffff00/fgui help|r lists them all.", raw)
        end
    end
end

-- Keep the original dispatcher intact; canonical routes translate only explicit new paths.
ns.GameSet(SlashCmdList, "SlashCmdList", "FANTASYGLASSUI", function(msg)           -- (14.5: through ns.GameSet, TaintLedger.lua)
    local to17 = ns.To17 and ns.To17(msg)                        -- (17.0: the bare /fgui, /fgui setup and the words 17.0 answers open 17.0's)
    if to17 == true then return end
    if type(to17) == "string" then msg = to17 end                  -- (17.0 in Fantasy Glass UI: /fgui classic <command> is the 16.x one)
    if ns.commandRegistry then
        if not ns.nextRuntime.readable(msg) then return end
        msg=msg or ""
        if not ns.nextRuntime.string(msg) then return end
        ns:InitDB()
        if ns.commandRegistry.dispatch(msg, function(target) return LegacySlash(target,true) end) then return end
        return LegacySlash(msg,true)
    end
    return LegacySlash(msg)
end, "slash")
