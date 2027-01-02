local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local S={fields={},ordered={}}
F.settings=S
local function field(id,label,initial,choices,group)
    local d={id=id,label=label,default=initial,choices=choices,group=group}
    S.fields[id]=d
    S.ordered[#S.ordered+1]=d
end
local toggle={false,true}
field("design","Visual design","Obsidian",{"Obsidian","Glacier","Sapphire","Royal Sovereign","Dragonfire","Emerald Grove","Astral","Eclipse","Aurora"},"Studio")
field("quality","Rendering","Balanced",{"Static","Performance","Balanced","High","Ultra"},"Studio")
field("motion","Motion","Subtle",{"Subtle","Still"},"Studio")
field("portraits","Portraits",true,toggle,"Studio")
field("font","Text size",100,{100,110,125,150,175,200},"Comfort")
field("contrast","High contrast",false,toggle,"Comfort")
field("plain","Plain view",false,toggle,"Comfort")
field("hud","Companion HUD",true,toggle,"Layout")          -- (17.0 in Fantasy Glass UI: its frames stand in for 16.x's, so on)
field("party","Party rows",true,toggle,"Layout")
field("partySelf","Player in party",false,toggle,"Layout")
field("partyPets","Party pet rows",false,toggle,"Layout")
field("portraitSize","Portrait size",72,{72,80},"Studio")
field("portraitShape","Opening","Diamond",{"Diamond","Clipped","Rounded","Square"},"Studio")
field("portraitCrop","Portrait crop","Standard",{"Full","Standard","Close"},"Studio")
field("targetCrop","Target crop","Linked",{"Linked","Full","Standard","Close"},"Studio")
field("portraitSpace","Hidden space","Reclaim",{"Reclaim","Reserve"},"Studio")
field("partyFaces","Party portraits",false,toggle,"Studio")
field("partyOrder","Party order","Roster",{"Roster","Role"},"Layout")
field("groupSize","Group density","Regular",{"Compact","Regular","Roomy"},"Layout")
field("groupSignal","Status priority","Standard",{"Standard","Ready","Markers","Healers","Health"},"Layout")
field("groupDetail","Group status",false,toggle,"Layout")
field("linkedCasts","Linked casts",false,toggle,"Layout")
field("actionDetails","Action details",false,toggle,"Layout")
field("combatTrace","Combat timeline",false,toggle,"Field")
field("encounterNotes","Encounter recap",false,toggle,"Field")
field("low","Party low %",45,{0,30,45,60},"Layout")
field("debuff","Party effect","Off",{"Off","Magic","Curse","Poison","Disease","Bleed"},"Layout")
field("raid","Raid roster",true,toggle,"Layout")
field("cast","Target cast",true,toggle,"Layout")
field("layout","Placement","Centred",{"Centred","Exploration","Minimal","Dungeon","Raid","Healer","Tank","Arena","Small Screen","Ultrawide","Large Text","Streamer","Wide","Stacked"},"Layout")
field("offsetX","Horizontal offset",0,{-300,-150,-75,0,75,150,300},"Layout")
field("offsetY","Vertical offset",125,{-250,-125,0,75,125,175,250},"Layout")
field("guide","Map readout",false,toggle,"Field")
field("item","Tracked item",0,nil,"Field")
field("snap","Move grid",0,{0,4,8,10,16,24,32},"Layout")
field("links","Linked units","All",{"Off","Focus","Pet","Target of target","All","Opponents"},"Layout")
field("playerCast","Player cast",true,toggle,"Layout")
field("shields","Shield values",false,toggle,"Layout")
field("buttons","Action monitor",false,toggle,"Layout")
field("adapt","Follow group",false,toggle,"Layout")
field("adaptiveFX","Quiet in groups",false,toggle,"Comfort")
field("guideStep","Show guide step",false,toggle,"Field")
field("showPin","Show map pin",false,toggle,"Field")
field("experience","Experience","Custom",{"Custom","Essential","Adventurer","Immersive","Dungeon","Raider","PvP","Artisan"},"Home")
-- Presentation settings are explicit so that turning a feature off survives upgrades.
field("portraitStyle","Portrait source","Portrait",{"Portrait","Class","Seal"},"Studio")
field("finish","Frame finish","Refined",{"Minimal","Refined","Ornate"},"Studio")
field("displayHP","Health text","Percent",{"Percent","Missing %","Current","Deficit"},"Studio")
field("growth","Bar direction","Left",{"Left","Mirrored","Right"},"Studio")
field("barHeight","Health band","Regular",{"Thin","Regular","Bold"},"Studio")
field("forecast","Incoming heals",false,toggle,"Layout")
field("roles","Group roles",false,toggle,"Layout")
field("raidCues","Raid warnings",false,toggle,"Layout")
field("raidColumns","Raid columns",8,{4,5,8,10},"Layout")
field("actionSource","Action slots","Fixed",{"Fixed","Game buttons"},"Layout")
field("cooldowns","Cooldown text",false,toggle,"Layout")
field("adaptive","Auto detail","Off",{"Off","Dynamic","Hybrid"},"Comfort")
field("workBudget","Queue budget","Standard",{"Standard","Expanded"},"Comfort")
field("targetFPS","Target FPS",60,{30,60,90,120,144},"Comfort")
field("workMode","Studio width","Standard",{"Compact","Standard","Studio"},"Studio")
field("anchor","HUD anchor","Centre",{"Centre","Top","Bottom","Left","Right"},"Layout")
field("edge","Safe margin",12,{12,24,40,64,96},"Layout")
field("fieldDock","Field dock","Auto",{"Auto","Left","Right","Above","Below","Top left","Top right","Bottom left","Bottom right"},"Layout")
field("raidDock","Raid dock","Auto",{"Auto","Top left","Top right","Above","Below","Bottom left","Bottom right"},"Layout")
field("raidOrder","Raid order","Roster",{"Roster","Role","Group","Bands"},"Layout")
field("signals","Activity cues","Off",{"Off","Combat","Group","Both"},"Field")
field("pinDirection","Pin direction",false,toggle,"Field")
field("focusRing","Focus marker","Regular",{"Regular","Strong"},"Comfort")
field("typeface","Typeface","Family",{"Family","Game","Atkinson"},"Comfort")
field("material","Material","Family",{"Family","Clean","Engraved"},"Studio")
field("sky","Constellation","Design",{"Design","Astral","Eclipse","Aurora","Off","Personal"},"Studio")
field("auraView","Aura strip","Both",{"Off","Player","Target","Both"},"Layout")
field("resources","Class resources",true,toggle,"Layout")
field("companions","Window companion","Off",{"Off","Inventory","Map","All"},"Field")
field("frameWidth","Pair width",0,{0,288,320,340,360,380,400},"Layout")
field("frameHeight","Pair height",0,{0,80,90,100,110,120},"Layout")
field("pairGap","Pair gap",0,{0,24,48,64,76,96,128,164,208,260,352},"Layout")
field("wellStyle","Action trim","Family",{"Family","Clean","Starcut"},"Studio")
field("actionPage","Fixed page",1,{1,2,3,4,5,6},"Layout")
field("barColumns","Buttons per row",0,{0,12,6,4,3,2,1},"Layout")
field("barSize","Button size",40,{36,40,44,48,52},"Layout")
field("barGap","Button spacing",4,{2,4,6,8,12},"Layout")
field("barAlign","Bar alignment","Centre",{"Left","Centre","Right"},"Layout")
field("barDock","Bar position","Below",{"Below","Above"},"Layout")
field("plateView","Hostile casts","Off",{"Off","List","Plates","Both"},"Field")
field("plateFilter","Show casts","All",{"All","Open","Target","Focus"},"Field")
field("plateLimit","Cast limit",3,{1,2,3,4,5},"Field")
field("plateDock","Cast list side","Right",{"Right","Left"},"Field")
local shifts={leadX="Player X",leadY="Player Y",targetX="Target X",targetY="Target Y"}
for _,k in ipairs({"leadX","leadY","targetX","targetY"}) do
    field(k,shifts[k],0,{-96,-64,-32,-16,0,16,32,64,96},"Layout")
end
field("pairMode","Move frames","Separate",{"Separate","Linked","Locked"},"Layout")
field("ruleMode","Custom rules",false,toggle,"Layout")
local layouts={"Keep"}
for _,name in ipairs(S.fields.layout.choices) do layouts[#layouts+1]=name end
for _,name in ipairs({"Solo","Party","Raid","Healer","Tank","Combat"}) do
    field("rule"..name,name.." layout","Keep",layouts,"Layout")
end
field("starPattern","Star pattern","BFKNR",nil,"Studio")
field("mapPlaces","Saved places",true,toggle,"Field")
field("mapStops","Route layer",true,toggle,"Field")
field("mapPin","Pin layer",true,toggle,"Field")
field("mapLabels","Map labels",true,toggle,"Field")
field("inventorySort","Item order","Slot",{"Slot","Name","Stack","Quality"},"Field")
field("questFilter","Quest filter","All",{"All","In progress","Complete"},"Field")
-- Alpha 9 recovery points predate these fields. Only newly introduced
-- preferences may be absent when validating a complete earlier snapshot.
local previousCount=#S.ordered
field("actionPriority","Action detail priority","Auto",{"Auto","Charges","Range","Count"},"Layout")
field("castPriority","Cast priority","Target",{"Target","Focus","Ending","Open"},"Field")
field("castUrgency","Final seconds",0,{0,.5,1,1.5,2,3},"Field")
field("castMarkers","Raid marks",false,toggle,"Field")
field("controlSkin","Button surface","Family",{"Family","Flat","Outline"},"Studio")
field("selectionMark","Selection mark","Edge",{"Edge","Double","Corners"},"Studio")
field("controlSize","Button text",14,{14,15,16,17},"Studio")
field("panelShade","Panel background","Family",{"Family","Deep","Solid"},"Studio")
field("headerArt","Header crest",true,toggle,"Studio")
for i=previousCount+1,#S.ordered do S.ordered[i].since10=true end
previousCount=#S.ordered
field("auraOrder","Aura order","Index",{"Index","Ending","Stacks","Mine"},"Layout")
field("auraFilter","Aura filter","All",{"All","Timed","Stacked","Mine"},"Layout")
field("auraCount","Visible auras",5,{1,2,3,4,5},"Layout")
field("auraClock","Aura timer","Auto",{"Auto","Seconds","Off"},"Layout")
field("auraUrgency","Expiry cue",0,{0,3,5,10,15,30},"Layout")
field("targetMine","My debuffs",false,toggle,"Layout")
field("auraTrim","Aura border",true,toggle,"Studio")
field("gearWear","Durability threshold",100,{25,30,50,75,100},"Field")
field("auraPin","Pinned spell",0,nil,"Layout")
field("healthTicks","Health ticks","Off",{"Off","Quarters","Low","Both"},"Layout")
field("lineArt","Signature trim","Refined",{"Off","Refined","Ornate"},"Studio")
for i=previousCount+1,#S.ordered do S.ordered[i].since11=true end
previousCount=#S.ordered
field("cooldownStyle","Cooldown format","Auto",{"Auto","Seconds","Tenths"},"Layout")
field("cooldownRail","Cooldown bar","Off",{"Off","Remaining","Elapsed"},"Layout")
field("cooldownCue","Countdown cue",0,{0,1,2,3,5,10},"Layout")
field("cooldownMin","Minimum duration",1.6,{1.6,3,5,10,15,30},"Layout")
field("miniGuide","Minimap companion",false,toggle,"Field")
field("pinStyle","Pin readout","Axes",{"Axes","Direction","Both"},"Field")
field("hoverTips","Context tips",true,toggle,"Comfort")
for i=previousCount+1,#S.ordered do S.ordered[i].since12=true end
previousCount=#S.ordered
field("castFlow","Cast direction","Natural",{"Natural","Remaining","Elapsed"},"Layout")
field("castTime","Cast time","Remaining",{"Remaining","Elapsed","Percent","Off"},"Layout")
field("castCue","Cast cue",0,{0,.5,1,1.5,2,3},"Layout")
field("castTicks","Cast marks","Off",{"Off","Half","Quarters"},"Layout")
field("castState","Cast status","Full",{"Full","Short","Off"},"Layout")
field("castLatency","Latency marker",false,toggle,"Layout")
for i=previousCount+1,#S.ordered do S.ordered[i].since13=true end
previousCount=#S.ordered
field("pointShape","Resource shape","Segments",{"Segments","Gems","Continuous"},"Layout")
field("pointText","Resource label","Full",{"Full","Numbers","Name"},"Layout")
field("pointReverse","Reverse fill",false,toggle,"Layout")
field("pointCue","Resource cue","Off",{"Off","Full","One short","Empty"},"Layout")
field("pointGap","Segment gap",4,{2,4,6,8},"Layout")
for i=previousCount+1,#S.ordered do S.ordered[i].since14=true end
previousCount=#S.ordered
field("healthSurface","Health surface","Family",{"Family","Faceted","Banded","Solid"},"Layout")
field("healthCue","Health cue","Off",{"Off","Mark","Mark and colour"},"Layout")
field("healthEdge","Fill marker",false,toggle,"Layout")
field("routeGuide","Route guide",false,toggle,"Field")
field("routeRadius","Arrival radius",1,{.5,1,2,3,5},"Field")
field("watchCount","Quest watch",0,{0,1,2,3},"Field")
field("watchFilter","Watch filter","All",{"All","Unfinished"},"Field")
for i=previousCount+1,#S.ordered do S.ordered[i].since15=true end
previousCount=#S.ordered
field("alertMode","Alert priority","Off",{"Off","Health","Threat","Ready"},"Layout")
field("alertRange","Range alerts",false,toggle,"Layout")
field("watchMode","Cast watch","Off",{"Off","Mark","First","Only"},"Field")
field("watchSpells","Watched spells","",nil,"Field")
field("reserveTop","Top reserve",0,{0,24,48,72,96,128,160},"Layout")
field("reserveBottom","Bottom reserve",0,{0,24,48,72,96,128,160},"Layout")
field("flexDock","Flexible docking",false,toggle,"Layout")
for i=previousCount+1,#S.ordered do S.ordered[i].since16=true end
previousCount=#S.ordered
field("bandMetric","Group reading","Off",{"Off","Lowest","Mean","Low count"},"Layout")
field("castSurface","Cast surface","Solid",{"Solid","Family","Segmented"},"Layout")
field("castWeight","Cast thickness","Fine",{"Fine","Regular","Bold"},"Layout")
field("castEdge","Progress marker",false,toggle,"Layout")
for i=previousCount+1,#S.ordered do S.ordered[i].since17=true end
previousCount=#S.ordered
field("portraitTrim","Portrait frame","Family",{"Standard","Family","Bare"},"Studio")
field("portraitTone","Frame brightness","Normal",{"Normal","Soft","Bright"},"Studio")
field("auraPriority","Aura priority","Off",{"Off","Mark","First","Only"},"Layout")
field("auraList","Priority spells","",nil,"Layout")
field("rateGoal","Hourly goal",0,{0,1000,5000,10000,25000,50000,100000,250000,500000,1000000},"Field")
for i=previousCount+1,#S.ordered do S.ordered[i].since18=true end
previousCount=#S.ordered
field("roleArt","Role display","Text",{"Text","Emblem","Both"},"Layout")
for _,name in ipairs({"Combo","Holy","Arcane","Chi","Essence","Shards"}) do
    field("goal"..name,name.." threshold",0,{0,1,2,3,4,5,6,7,8,9,10},"Layout")
end
field("pointRule","Threshold rule","At least",{"At least","At most","Exact"},"Layout")
for i=previousCount+1,#S.ordered do S.ordered[i].since19=true end
previousCount=#S.ordered
field("raidEdge","Health edge",false,toggle,"Layout")
field("pointLog","Combat history",false,toggle,"Field")
for i=previousCount+1,#S.ordered do S.ordered[i].since20=true end
previousCount=#S.ordered
field("forecastText","Heal display","Off",{"Off","Projected","Remaining"},"Layout")
field("captionMode","Group captions","Off",{"Off","Warnings","All"},"Field")
field("captionLife","Caption duration",6,{3,6,10,15},"Field")
for i=previousCount+1,#S.ordered do S.ordered[i].since21=true end
field("menuDensity","Menu density","Regular",{"Compact","Regular","Roomy"},"Studio")
S.fields.menuDensity.since27=true
-- (17.0 in Fantasy Glass UI: boss and arena frames) 17.0's own boss and arena frames (Gameplay/Opponents.lua). They take
-- the place of 16.x's, so they are on. Optional: settings and recovery points saved before them lack them, and read
-- the default.
field("bossFrames","Boss frames",true,toggle,"Layout")
field("arenaFrames","Arena frames",true,toggle,"Layout")
field("opponentCasts","Boss and arena casts",true,toggle,"Layout")   -- (17.0 in Fantasy Glass UI: their cast lines)
S.fields.bossFrames.optional,S.fields.arenaFrames.optional,S.fields.opponentCasts.optional=true,true,true
-- (17.0 in Fantasy Glass UI: range fade) Party and raid members out of reach fade to rangeAlpha % (Gameplay/Group.lua
-- G.fade). A new extra, so Off. Optional: saved data from before lacks them.
field("rangeFade","Range fade","Off",{"Off","Party and raid","All"},"Layout")
field("rangeAlpha","Faded opacity %",45,{30,40,45,50,60,70,80},"Layout")
S.fields.rangeFade.optional,S.fields.rangeAlpha.optional=true,true
-- (end range fade)
-- (17.0 retail: Mythic+ timer and Edit Mode) Retail World of Warcraft only (retail=true: on WoW: Forever the studio
-- shows "Retail only" in place of the switch, and the parts never start). keystoneTimer: 17.0's Mythic+ timer
-- (Gameplay/Keystone.lua). editModeFollow: retail's Edit Mode opens and closes 17.0's placement (Integration/EditMode.lua).
-- Off by default; optional, as saved records from before lack them.
field("keystoneTimer","Mythic+ timer",false,toggle,"Field")
field("editModeFollow","Follow Edit Mode",false,toggle,"Layout")
for _,k in ipairs({"keystoneTimer","editModeFollow"}) do S.fields[k].optional,S.fields[k].retail=true,true end
-- (end 17.0 retail: Mythic+ timer and Edit Mode)
-- (17.0 in Fantasy Glass UI: arena details and the interrupt mark) information only, off by default, optional (saved
-- data from before lacks them): the arena frames' spec, trinket and diminishing returns (Gameplay/Opponents.lua), and a
-- mark on interruptible casts telling whether your own interrupt is ready (Gameplay/Encounter.lua).
field("arenaDetails","Arena details",false,toggle,"Layout")
field("interruptMark","Interrupt ready mark",false,toggle,"Layout")
S.fields.arenaDetails.optional,S.fields.interruptMark.optional=true,true
-- (17.0 in Fantasy Glass UI: role profiles) A saved profile (the experience library, /fgui library save <name>) can be
-- linked to each role and each spec; with profileByRole on, a role or spec change puts the linked one on, out of combat
-- (Configuration/RoleProfiles.lua). Off, and no links, by default. The links are names, kept in their own group, which
-- no studio page lists: the Profiles page (ProfileDesk.lua, Roles) edits them. Optional: saved data from before lacks them.
field("profileByRole","Profile by role",false,toggle,"Layout")
S.fields.profileByRole.optional=true
for _,link in ipairs({{"roleTank","Tank profile"},{"roleHealer","Healer profile"},{"roleDamage","Damage profile"},
    {"roleSpec1","Spec 1 profile"},{"roleSpec2","Spec 2 profile"},{"roleSpec3","Spec 3 profile"},{"roleSpec4","Spec 4 profile"}}) do
    field(link[1],link[2],"",nil,"Profiles")
    S.fields[link[1]].optional,S.fields[link[1]].link=true,true
end
-- (end role profiles)
-- (17.0 in Fantasy Glass UI: profiles by content) A saved profile can also be linked to Dungeon, Raid, Arena,
-- Battleground and Open world; with profileByContent on, entering one puts the linked profile on, out of combat
-- (Configuration/RoleProfiles.lua). With role profiles on as well, profileOrder says which link wins: "Content first"
-- (content, then spec, then role) or "Role first" (spec, then role, then content). Off, no links, Content first by
-- default. Like the role links these stay yours: share codes leave them out (personal). Optional: saved data from
-- before lacks them.
field("profileByContent","Profile by content",false,toggle,"Layout")
field("profileOrder","Profile order","Content first",{"Content first","Role first"},"Layout")
for _,k in ipairs({"profileByContent","profileOrder"}) do S.fields[k].optional,S.fields[k].personal=true,true end
for _,link in ipairs({{"contentDungeon","Dungeon profile"},{"contentRaid","Raid profile"},{"contentArena","Arena profile"},
    {"contentBattleground","Battleground profile"},{"contentWorld","Open world profile"}}) do
    field(link[1],link[2],"",nil,"Profiles")
    S.fields[link[1]].optional,S.fields[link[1]].link=true,true
end
-- (end profiles by content)
-- (17.0 in Fantasy Glass UI: one Move for everything) Each 17.0 piece moves on its own in Move mode (/fgui move,
-- FantasyGlassUI_Options/Remastered/Move.lua): how far, in pixels, it stands from where the layout puts it. Party and
-- linked rows, cast bars and the action bar inside the HUD (Presentation/Layout.lua L.plan), the raid roster where its
-- dock puts it (Docking.lua L.roster), the boss and arena column (Gameplay/Opponents.lua O.geometry) and the retail
-- Mythic+ timer (Gameplay/Keystone.lua K.spot). 0: where it always stood. Optional: saved data from before lacks them.
S.placementShift={}
for _,k in ipairs({{"partyDX","Party X"},{"partyDY","Party Y"},{"linkDX","Linked rows X"},{"linkDY","Linked rows Y"},
    {"castDX","Cast bars X"},{"castDY","Cast bars Y"},{"barDX","Action bar X"},{"barDY","Action bar Y"},
    {"raidDX","Raid roster X"},{"raidDY","Raid roster Y"},{"opponentDX","Boss and arena X"},{"opponentDY","Boss and arena Y"},
    {"keystoneDX","Mythic+ timer X"},{"keystoneDY","Mythic+ timer Y"}}) do
    field(k[1],k[2],0,{-200,-100,-50,-10,0,10,50,100,200},"Layout")
    S.fields[k[1]].optional=true
    S.placementShift[k[1]]=true
end
S.fields.keystoneDX.retail,S.fields.keystoneDY.retail=true,true
-- (end one Move for everything)
-- (17.0 in Fantasy Glass UI: boss debuffs) The debuffs the player (Mine) or their group (Group) put on each boss, as a
-- row of small icons with the game's timer swipe under its 17.0 boss frame (Gameplay/BossAuras.lua); arenaAuras the
-- same on the arena frames; bossAuraCount the most icons in a row. A new extra, so Off. Optional: saved data from
-- before lacks them.
field("bossAuras","Boss debuffs","Off",{"Off","Mine","Group"},"Layout")
field("bossAuraCount","Debuff icons",6,{4,6,8},"Layout")
field("arenaAuras","Arena debuffs","Off",{"Off","Mine","Group"},"Layout")
for _,k in ipairs({"bossAuras","bossAuraCount","arenaAuras"}) do S.fields[k].optional=true end
-- (end boss debuffs)
-- (17.0 in Fantasy Glass UI: group cues) Party rows and raid cells (Gameplay/Group.lua G.cue): dispelCue, a border in
-- the debuff type's colour on a member with a debuff your class and spec can remove; aggroCue, a red top edge while a
-- member holds threat. Information only; new extras, so Off. Optional: saved data from before lacks them.
field("dispelCue","Dispel highlight",false,toggle,"Layout")
field("aggroCue","Aggro edge",false,toggle,"Layout")
S.fields.dispelCue.optional,S.fields.aggroCue.optional=true,true
-- (end group cues)
-- (17.0 in Fantasy Glass UI: colour vision) Colours that carry a meaning (health, reactions, threat, ready, warnings,
-- casts, debuff kinds) in a set chosen to stay apart for protanopia, deuteranopia or tritanopia (Presentation/Style.lua
-- F.style.meaning); a design's accent and backing stay as they are. Typical: 17.0's usual colours, or 16.x's own
-- colour-blind choice while that is on. Optional: saved data from before lacks it.
field("colorVision","Colour vision","Typical",{"Typical","Protanopia","Deuteranopia","Tritanopia"},"Comfort")
S.fields.colorVision.optional=true
-- (end colour vision)
-- (17.0 in Fantasy Glass UI: quiet when idle) When nothing is happening the HUD rests at restAlpha % (Gameplay/Resting.lua,
-- which lists the pieces that count): Frames, or Frames and bars. A new extra, so Off. Optional: saved data lacks them.
field("restFade","Quiet when idle","Off",{"Off","Frames","Frames and bars"},"Comfort")
field("restAlpha","Resting opacity %",40,{20,30,40,50,60,70,80},"Comfort")
S.fields.restFade.optional,S.fields.restAlpha.optional=true,true
-- (end quiet when idle)
-- (17.0 in Fantasy Glass UI: smooth bars) Health and power ease to a new value with the game's own StatusBar
-- interpolation, and a damage trail behind health drains a big hit away (Gameplay/Vitality.lua V.motion). Polish of
-- the bars that are there, so on; Motion "Still" turns both off. Optional: saved data from before lacks them.
field("barMotion","Bar motion","Smooth",{"Smooth","Instant"},"Studio")
field("damageTrail","Damage trail",true,toggle,"Studio")
S.fields.barMotion.optional,S.fields.damageTrail.optional=true,true
-- (end smooth bars)
-- (17.0 in Fantasy Glass UI: previews show you) The studio's previews show you, your group and your target in place of
-- the sample people (FantasyGlassUI_Options/Remastered/Preview.lua); off: samples only, for players who stream or
-- record. Polish only, nothing in the game changes, so on. Optional: saved data from before lacks it. Personal: share
-- codes leave it out.
field("previewSelf","Show me in previews",true,toggle,"Studio")
S.fields.previewSelf.optional,S.fields.previewSelf.personal=true,true
-- (end previews show you)
-- (17.0 in Fantasy Glass UI: member status) Party rows and raid cells show an incoming resurrection or summon, another
-- phase or instance group, away or busy, and the leader's or an assistant's crown, as small game icons at the start of
-- the name line (Gameplay/Group.lua G.statusShow). Core information every raid frame shows, so on. Optional: saved data
-- from before lacks it.
field("groupStatus","Member status",true,toggle,"Layout")
S.fields.groupStatus.optional=true
-- (end member status)
-- (17.0 in Fantasy Glass UI: group cooldowns) The battle res pool and the group's Bloodlust / Heroism, a small panel
-- (Gameplay/GroupCooldowns.lua): Off, in dungeons and raids, or also whenever you are in a group. Information only; a
-- new extra, so Off. On WoW: Forever the battle res row is left out (no shared pool): foreverNote is the studio's reason.
-- groupCdDX/groupCdDY: where Move puts it (G.spot). Optional: saved data from before lacks them.
field("groupCooldowns","Battle res and Bloodlust","Off",{"Off","Dungeons and raids","Always in a group"},"Field")
S.fields.groupCooldowns.optional=true
S.fields.groupCooldowns.foreverNote="WoW: Forever: lust only, no shared battle res"
for _,k in ipairs({{"groupCdDX","Battle res and Bloodlust X"},{"groupCdDY","Battle res and Bloodlust Y"}}) do
    field(k[1],k[2],0,{-200,-100,-50,-10,0,10,50,100,200},"Layout")
    S.fields[k[1]].optional=true
    S.placementShift[k[1]]=true
end
-- (end group cooldowns)
-- (17.0 in Fantasy Glass UI: click-casting) Party rows and raid cells are the game's secure unit buttons (Gameplay/Clicks.lua):
-- a left click targets, a right click opens the menu. With clickCast on (a new extra, so off), the mouse buttons with
-- or without Shift, Ctrl or Alt cast what the player put on them, per spec: clickSpec1-4, each a list such as
-- "s1=774;2=menu;c3=Renew;a4=m:Heals" (S.clickList: spell IDs, spell names, a macro by name, target or menu; no code).
-- The studio page (FantasyGlassUI_Options/Remastered/ClickCasting.lua) edits them. Optional: saved data from before
-- lacks them. The lists stay yours: share codes leave them out (personal).
field("clickCast","Click-casting",false,toggle,"Layout")
S.fields.clickCast.optional=true
for i=1,4 do
    field("clickSpec"..i,"Click bindings, spec "..i,"",nil,"Layout")
    local d=S.fields["clickSpec"..i]
    d.optional,d.personal,d.clicks=true,true,true
end
-- One list: {key="s1", mod="s"|"c"|"a"|"", button=1-5, kind="spell"|"macro"|"target"|"menu", value=<id or name>}.
-- nil for anything else: a repeated key, an unknown one, a name with characters a macro line or code could use.
function S.clickList(value)
    if type(value)~="string" or #value>1200 then return end
    local list,seen={},{}
    if value=="" then return list end
    for entry in (value..";"):gmatch("(.-);") do
        local mod,button,action=entry:match("^([sca]?)([1-5])=(.+)$")
        if not mod then return end
        local key=mod..button
        if seen[key] then return end
        seen[key]=true
        local b={key=key,mod=mod,button=tonumber(button)}
        if action=="target" or action=="menu" then b.kind=action
        elseif action:match("^%d+$") then
            if #action>10 or action:sub(1,1)=="0" then return end
            local id=tonumber(action)
            if id>2147483647 then return end
            b.kind,b.value="spell",id
        else
            local macro=action:match("^m:(.+)$")
            local name=macro or action
            if #name>64 or name:find("[%c;=|\\%[%]\"/]") or name:find("^%s") or name:find("%s$") then return end
            b.kind,b.value=macro and "macro" or "spell",name
        end
        list[#list+1]=b
    end
    return list
end
-- (end click-casting)
function S.spellList(value)
    if type(value)~="string" or #value>87 then return end
    local ids,seen={},{}
    if value=="" then return ids end
    for word in (value..","):gmatch("(.-),") do
        if not word:match("^[1-9]%d*$") or #word>10 then return end
        local id=tonumber(word)
        if id>2147483647 or seen[id] or #ids>=8 then return end
        seen[id]=true
        ids[#ids+1]=id
    end
    return ids
end
function S.valid(k,v)
    local d=S.fields[k]
    if not d then return false end
    if k=="frameWidth" or k=="frameHeight" or k=="pairGap" then
        local lo,hi=16,512
        if k=="frameWidth" then lo,hi=288,400 elseif k=="frameHeight" then lo,hi=80,128 end
        return v==0 or F.finite(v) and v%1==0 and v>=lo and v<=hi
    end
    if k=="watchSpells" or k=="auraList" then return S.spellList(v)~=nil end
    if d.clicks then return S.clickList(v)~=nil end   -- (17.0 in Fantasy Glass UI: click-casting) a binding list
    if d.link then return v=="" or F.clean(v,40)==true end   -- (17.0 in Fantasy Glass UI: role profiles) a profile's name
    if k=="starPattern" then
        if type(v)~="string" or #v<2 or #v>12 or v:find("[^A-T]") then return false end
        local seen={}
        for ch in v:gmatch(".") do
            if seen[ch] then return false end
            seen[ch]=true
        end
        return true
    end
    if shifts[k] then return F.finite(v) and math.abs(v)<=1024 and v%1==0 end
    if S.placementShift[k] then return F.finite(v) and math.abs(v)<=2000 and v%1==0 end   -- (one Move for everything)
    if k=="item" or k=="auraPin" then return F.finite(v) and v>=0 and v<=2147483647 and v==math.floor(v) end
    if k=="font" then return F.finite(v) and v>=70 and v<=200 and v==math.floor(v) end
    if k=="offsetX" or k=="offsetY" then return F.finite(v) and v==math.floor(v) and math.abs(v)<=4096 end
    for _,option in ipairs(d.choices) do if v==option then return true end end
    return false
end
function S.validate(values)
    if type(values)~="table" or getmetatable(values) then return false end
    for k,v in pairs(values) do if not S.valid(k,v) then return false end end
    return true
end
function S.resolve(values)
    local result={}
    for _,d in ipairs(S.ordered) do
        result[d.id]=d.default
        if values and values[d.id]~=nil then result[d.id]=values[d.id] end
    end
    return result
end
function S.effective(input)
    local v=S.resolve(input or F.saved)
    local groupState,raidState=F.client.get(IsInGroup),F.client.get(IsInRaid)
    local grouped,raid=groupState==true,raidState==true
    if not input then S.inGroup,S.inRaid=grouped,raid end
    if v.adapt and not F.pauseRules and (grouped or raid) then
        v.party,v.raid=not raid,raid
        v.layout=raid and "Raid" or "Dungeon"
    end
    if v.ruleMode and not F.pauseRules then v.layout=F.rules.select(v,groupState,raidState) end
    if v.adaptiveFX and (grouped or raid) and not F.pauseRules then
        v.motion="Still"
        if v.quality~="Static" then v.quality="Performance" end
    end
    if v.plain or F.quiet or F.safe then
        v.quality,v.motion,v.contrast,v.portraits="Static","Still",true,false
    end
    if not input and F.performance then F.performance.limit(v) end
    if v.quality=="Static" then v.motion="Still" end
    if F.safe then v.hud,v.guide,v.raid,v.guideStep,v.showPin=false,false,false,false,false end
    return v
end
-- Ordinary group effects only depend on membership, not the member list.
-- Custom rules can also depend on role or group size and must be rechecked.
function S.refreshGroup()
    if not F.saved or F.runtime.loading or F.safe or F.pauseRules then return end
    local saved=F.saved
    if not saved.ruleMode then
        if not (saved.adapt or saved.adaptiveFX or saved.adaptive=="Hybrid") then return end
        local grouped,raid=F.client.get(IsInGroup)==true,F.client.get(IsInRaid)==true
        if S.inGroup==grouped and S.inRaid==raid then return end
    end
    local resolved=S.effective()
    for k,value in pairs(resolved) do
        if F.current[k]~=value then
            F.current=resolved
            F.runtime.reconcile()
            F.runtime.emit("@settings")
            return
        end
    end
end
function S.refresh()
    F.current=S.effective()
    F.runtime.reconcile()
    F.runtime.emit("@settings")
end
function S.begin()
    return {character=F.character,revision=F.revision,values=F.copy(F.saved),base=F.copy(F.saved)}
end
function S.edit(d,k,v)
    if not S.valid(k,v) then return nil,"Unsupported value." end
    if k=="experience" then
        if v~="Custom" then
            for name,value in pairs(S.experiences[v]) do d.values[name]=value end
        end
    elseif S.experienceFields[k] and v~=d.values[k] then d.values.experience="Custom" end
    d.values[k]=v
    return true
end
function S.changed(d)
    local names={}
    for _,field in ipairs(S.ordered) do
        local k=field.id
        if d.values[k]~=d.base[k] then names[#names+1]=F.T(field.label) end
    end
    return names
end
function S.next(d,key,delta)
    local def=S.fields[key]
    if not def or not def.choices then return end
    local current=S.resolve(d.values)[key]
    local list=def.choices
    local idx=0
    for i,v in ipairs(list) do if current==v then idx=i break end end
    return S.edit(d,key,list[(idx-1+(delta or 1))%#list+1])
end
function S.display(key,value)
    if type(value)=="boolean" then return F.T(value and "On" or "Off") end
    if value=="" and S.fields[key] and S.fields[key].link then return F.T("None") end   -- (17.0 in Fantasy Glass UI: role profiles)
    if (key=="pairGap" or key=="frameHeight" or key=="frameWidth") and value==0 then return F.T("Auto") end
    if key=="barColumns" and value==0 then return F.T("Auto") end
    if key=="watchSpells" or key=="auraList" then return tostring(#S.spellList(value)).." / 8" end
    if S.fields[key] and S.fields[key].clicks then return tostring(#(S.clickList(value) or {})).." / 20" end   -- (17.0 in Fantasy Glass UI: click-casting)
    if key:sub(1,4)=="goal" and value==0 then return F.T("Off") end
    if key=="routeRadius" then return value.."%" end
    if key=="watchCount" and value==0 then return F.T("Off") end
    if key=="font" then return value.."%" end
    if (key=="item" or key=="auraPin") and value==0 then return F.T("Off") end
    return tostring(value)
end
-- Portable presentation only. No data, gameplay enablement, permissions or comfort settings.
local portable={"design","quality","portraits","layout","offsetX","offsetY",
    "portraitStyle","finish","displayHP","growth","barHeight","anchor","edge","fieldDock","raidDock","material","sky","frameWidth","frameHeight","pairGap",
    "portraitSize","portraitShape","portraitCrop","targetCrop","portraitSpace","wellStyle","starPattern"}
function S.export()
    local t={"FG17A8"}
    for _,k in ipairs(portable) do t[#t+1]=tostring(F.saved[k]) end
    return table.concat(t,";")
end
function S.import(s,base)
    if not F.clean(s,240) then return nil,"Invalid design." end
    local t={}
    for v in (s..";"):gmatch("(.-);") do t[#t+1]=v end
    local limit=({FG17A1=6,FG17A2=6,FG17A3=11,FG17A4=15,FG17A5=20,FG17A6=25,FG17A7=26,FG17A8=#portable})[t[1]]
    if not limit or #t~=limit+1 then return nil,"Expected a Fantasy Glass UI design." end   -- (17.0 in Fantasy Glass UI: no alpha build names)
    local d=base and F.copy(base) or S.begin()
    for i,k in ipairs(portable) do
        if i>limit then break end
        local v=t[i+1]
        if k=="portraits" then
            if v~="true" and v~="false" then return nil,"Invalid portraits." end
            v=v=="true"
        elseif type(S.fields[k].default)=="number" then v=tonumber(v) end
        if not S.edit(d,k,v) then return nil,"Invalid "..k end
    end
    return d
end
-- Decode the whole string before filtering so a bad unselected field cannot
-- be hidden. Only selected changes enter the private replacement draft.
local section={design=1,quality=1,finish=1,displayHP=1,growth=1,barHeight=1,material=1,sky=1,wellStyle=1,starPattern=1,
    portraits=2,portraitStyle=2,portraitSize=2,portraitShape=2,portraitCrop=2,targetCrop=2,portraitSpace=2}
function S.designPreview(code,base,include)
    local decoded,why=S.import(code,base)
    if not decoded then return nil,why end
    local draft=F.copy(base)
    local changes={}
    for _,k in ipairs(portable) do
        local prior,after=base.values[k],decoded.values[k]
        local group=section[k] or 3
        if prior~=after and (not include or include[group]) then
            if not S.edit(draft,k,after) then return nil,"Invalid design." end
            changes[#changes+1]={id=k,before=prior,after=after,group=group}
        end
    end
    return {draft=draft,changes=changes}
end
