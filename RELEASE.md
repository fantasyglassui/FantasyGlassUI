## 17.0.0

### Fantasy Glass UI 17.0
17.0 is the Remastered build, now the heart of Fantasy Glass UI. Its frames, studio and tools take over, and everything else on your screen wears its look.

- **17.0's frames replace the old ones:** your frame and your target's as a pair, party rows, the raid roster, your cast bar, linked units (focus, pet, target's target), the target's auras and your class resources. The game's own frames are hidden while 17.0's stand in. Health and power show even where the game hides the numbers.
- **The 17.0 studio:** `/fgui` opens it. It has nine designs (Obsidian, Glacier, Sapphire, Royal Sovereign, Dragonfire, Emerald Grove, Astral, Eclipse, Aurora), placements for every kind of play, portrait openings, casts, auras, cooldowns, class resources, comfort and accessibility, profiles, and a review step before any change is kept. `/fgui setup` walks you through it. `/fgui move` places your frames.
- **Its look everywhere:** chat, bags, the minimap, the quest list, action bars, the info bar, tooltips and buff rows follow the design you pick in the studio, with its colours, its corner trim and its ornament. Changing to a design of another family finishes after `/reload`.
- **Your class in its medallion:** a class portrait shows Fantasy Glass UI's moving class medallion, cut to the portrait's opening.
- **Boss and arena frames:** 17.0 draws its own boss and arena frames down the right side, each with a cast line under it (readable casts with their time left, hidden ones filled by the game). Click to target, right-click for focus (arena) or the unit menu (boss). When both sets are on, the arena column stands one column in, so the two never overlap. They have their own tab in the Unit Frame Designer, and `/fgui set bossFrames off`, `arenaFrames off` or `opponentCasts off` turns each part off.
- **Bring your 16.2 settings:** the guided setup and the first greeting offer your 16.2 profile for review. Nothing from 16.2 is applied until you review and apply it (`/fgui legacyreview`).
- **Retail World of Warcraft:** Fantasy Glass UI now also runs on retail (interface 120107). The Planner pack, the quest guide and the swing timer stay off there: the guides are built from WoW: Forever's quests and maps, and retail has no swing event. `/fgui selftest` shows which game you are on and what is off.
- **Range fade:** party and raid members you can't reach fade out, so healers see at a glance who is too far away. Off by default: turn it on in the studio's Layout › Party and raid (Range fade: Party and raid, or All to fade the target card too) or on the Unit Frame Designer's Party and Raid tabs, and set how faint they get with Faded opacity % (45 by default). Your own row, dead and offline players never fade, and it works in a fight.
- **Mythic+ timer and Edit Mode (retail):** on retail World of Warcraft, a Mythic+ timer in the 17.0 design shows the dungeon and key level, the time against the +3/+2/+1 marks, enemy forces, deaths and the time they cost, and the affixes (Field › Activity › Mythic+ timer). With Layout › Placement › Follow Edit Mode, opening the game's Edit Mode also opens 17.0's placement; closing it applies what you placed after Edit Mode's Save, or keeps it in Review. Both are off until you turn them on, and off on WoW: Forever.
- **Nameplates in the design:** while 17.0's look is followed, nameplates wear it too: the design's health surface and backing, its trim and ornament, 17.0's cast track on enemy casts, the game's class colours on players, the design's role art on group members, and a glow in the accent behind your target. Turn off "Every panel in the 17.0 design" (`/fgui classic`, Look and themes › Signature designs) and the 16.x nameplates come back as they were. If another nameplate add-on such as Plater is in charge, nothing changes.
- **Arena details and your interrupt:** two new switches, both off until you turn them on. Arena details (studio Layout › Placement, and the Unit Frame Designer's Opponents tab) puts each arena enemy's spec, whether their PvP trinket is ready, and diminishing returns on stun, incapacitate, disorient, silence and root beside 17.0's arena frames. Interrupt ready mark (Layout › Casting) shows your own interrupt's icon on target, focus, boss and arena cast lines you can interrupt: bright when it is ready, grey while it cools down. Information only: nothing is cast or pressed for you.
- **Profiles that follow your role, and your setup as a code:** link a saved profile (`/fgui library save <name>`) to Tank, Healer, Damage and each spec in the studio's Profiles › Roles (`/fgui roles`); with Profile by role on (Layout › Rules, off by default) it goes on when your role or spec changes, never in a fight, with one chat line, and `/fgui undo` goes back. `/fgui share` gives your whole 17.0 profile as one code to copy; a pasted code is checked setting by setting, previewed, and applied only when you Review and Apply it.
- **Cleaner unit cards:** the Starcut spark now sits on the point of the health bar instead of floating beside it (mirrored on the target, left out when there is no room). On party rows (and raid cells with Raid warnings) "Low" or the matched effect shares the name's line just left of the health value, taking room from the name only while it shows; "Low" wears the effect's colour when both apply. The health value ends where the bar ends (starts where it starts on the target), status and pet lines line up with the bar, and in the flat look the power line runs the full width of the health bar.
- **One Move for everything:** `/fgui move` (and the studio's Move) leaves the screen clear: a light handle with a name chip on each 17.0 piece (the whole HUD, your frame, target, party, linked rows, cast bars, action bar, raid roster, boss and arena column, the retail Mythic+ timer), faint samples only for pieces not on screen, and the 16.x panel movers open with it (Frames / Panels / All). Each piece moves on its own (drag, arrow keys, Shift for 10 px, Snap and a grid, Reset piece, Reset all) into the draft, kept only through Review and Apply; a fight ends it and keeps your moves. `/fgui move panels` moves only the 16.x panels.
- **One Discard, one Undo for Move:** when Move opens it notes where every 16.x panel (minimap, bags, quest list, bars and the rest) stood. Discard, in Move or in the studio's Review, now puts those panels back along with the 17.0 pieces (after the fight, if one is on), and `/fgui undo` after applying a Move puts both back; undo again brings the Move back. The panel bar's own Ctrl+Z still works, and brings discarded panel moves back. Piece positions now travel too: Layout Library codes (new FG17L5 codes; older codes still import and leave your pieces where they are), the experience library and Profiles › Copy from a character carry them, as the profile share code already did.
- **Boss debuffs:** a row of small icons under each 17.0 boss frame shows the debuffs on that boss, each with the game's timer swipe, countdown and stack count, so raiders can watch dots, armor and damage debuffs on every boss at once. Studio › Layout › Placement: Boss debuffs (Off, Mine, Group; Off by default), Debuff icons (4, 6 or 8; 6) and Arena debuffs for the arena frames (Off). Group falls back to your own when the game keeps the caster hidden. The icons update in combat; the column makes room for the row, so it never covers the next boss.
- **Dispel and aggro cues:** two new switches under Layout > Party and raid group, both off: Dispel highlight puts a border in the debuff's colour (Magic, Curse, Poison, Disease, Bleed) on a party row or raid cell whose debuff your class and spec can remove right now (it follows your spells, talents and spec), and Aggro edge draws a red line along the top of a member who has threat (amber when they are about to). Together the border keeps the dispel colour and the aggro line sits just inside it. They work in a fight, fade with range fade and never press anything for you.
- **Smarter nameplates (all off until you switch them on, under Frames and bars › Nameplates):** threat colours for the role you play now, read from your spec and group role (a tank sees which monsters are slipping or lost, anyone else which they are pulling); under an enemy's cast, who it is aimed at in their class colour, or You; a glow in the warning colour on casts worth interrupting (heals, fears, polymorphs and the like, your watched spells, any cast of an elite or boss); and your interrupt's icon on interruptible casts, bright when ready, grey while it cools (on by itself with 17.0's interrupt ready mark). Information only: nothing is cast for you.
- **Profiles for dungeons, raids, arenas, battlegrounds and the open world:** in the studio's Profiles › Roles and content (`/fgui roles`) link a saved profile to each kind of content; with Profile by content on (Layout › Rules, off by default) entering one puts its profile on, never in a fight, with one chat line, and `/fgui undo` goes back. Profile order says which wins when role profiles are on too (Content first, the default, or Role first). Save current as saves your applied settings as a profile right there, asks before overwriting one, and Delete removes one after a confirm.
- **What changed, in a short tour:** the first time you open 17.0 after playing 16.2, six small cards show where things are now: the studio (`/fgui`) with Review before Apply and `/fgui undo`, `/fgui move` for every piece and panel, where the 16.x settings went (`/fgui classic`), the new extras (all off until you turn them on), and where to get help. Back, Next and Skip tour; Escape or a fight closes it, and `/fgui tour` picks it up or plays it again. Its last card brings your 16.2 settings to their review.
- **Colour-blind modes:** Comfort › Reading (and a step of the Accessibility Setup) has **Colour vision**: Typical, Protanopia, Deuteranopia or Tritanopia. The colours that mean something (health low, friend and foe, threat, ready checks, warnings, interruptible or locked casts, and the Magic, Curse, Poison, Disease and Bleed debuff kinds) switch to a set that stays apart for that kind of colour vision; each design keeps its own accent and backing. Names, "Low", "! " and Open / Locked still say it in words. Typical by default; 16.x's own colour-blind option, when on, is honoured, and the 16.2 import brings it across.
- **Quiet when idle:** Comfort › Reading has **Quiet when idle** (Off, Frames, or Frames and bars; Off by default) and **Resting opacity %** (20-80, 40 by default). Out of a fight, at full health and power, with no target, no cast, nobody in your group fighting and the pointer off the HUD, 17.0's frames (player, target, party, linked, raid, boss and arena; with bars also the cast bars, class points, aura rows and action monitor) ease down after 2 seconds, and come back to full at once when anything happens or the studio or Move is open. While resting, the full-health number and an energy or rage line step aside. A hidden (secret) amount keeps everything at full, range fade multiplies with it, and the secure boss and arena frames are only changed out of a fight.
- **Smooth health and power bars:** health and power now ease to each new value instead of jumping, moved by the game itself (so it works with the hidden combat amounts too), and a big hit leaves a lighter damage trail behind the health bar that drains away half a second later. It is on every unit card: player, target, party, raid, linked rows, boss and arena. Studio › Information has **Bar motion** (Smooth or Instant) and **Damage trail** (on); Motion set to Still turns both off.
- **One type system:** 17.0's text now comes from one scale (caption, body, label, value, title, display and a few more) that grows with Comfort › Reading › **Text size**. Each design family has one heading font and one number font, shipped with the add-on under the SIL Open Font License: Glass Exo 2 and Play, Fantasy Spectral, Celestial Marcellus and Caudex. Health, power, cast times, the Mythic+ clock, Move's position readout and number settings use the number font, whose digits are all the same width, so "780" and "410" take the same room and nothing beside a value shifts as it counts. German, French, Spanish, Italian and Portuguese clients now get the design fonts too; Korean and Chinese clients (and Russian, where a font has no Cyrillic) keep the game's own fonts. **Typeface** still chooses: Family (the design's fonts), Game or Atkinson.
- **One grid, one corner style, icons that match:** while the classic panels follow 17.0, chat, bags, the quest list, the minimap, tooltips, the classic settings window and the game windows wear 17.0's square corner art, its single-line border and inner edge, its padding on a 4 px grid and the design's ornament under their titles; buff, debuff, cooldown, boss and nameplate icons are cropped, wear the design's aura ring and 17.0's timer text, and a debuff's border takes its colour-vision colour. Turning off following 17.0 brings the classic look back exactly.
- **Previews show you:** the studio's previews (the Unit Frame Designer, the studio's own preview, Setup, the Gallery, Design, Accessibility, Controls and Move) now show your character in place of the sample people: your name and level in your class colour, your class medallion or portrait, your role, and your power bar in your power type's colour. Party and raid previews show your group's members (names, classes, roles), topped up with samples; the target preview shows your target when you have one; boss and arena rows stay labelled samples unless such a fight is on. Health and power always stay sample amounts. Streaming or recording? Studio › Appearance › **Show me in previews** (on) turns it off for samples only.
- **Smoother big pulls, and a Cost report:** a unit's health, power, auras and threat arriving many times in one frame now redraw its frame once (cast bars still react at once), and the periodic checks (range fade, group status, the Mythic+ clock, windows, nameplate casts, the 17.0 look and frame watches) share one timer that runs only while something needs it. `/fgui selftest cost` (or `/fgui status cost`) measures for 20 seconds while you play, then lists memory per add-on folder, CPU where the game's add-on profiler is on, and the ten heaviest 17.0 features, with a hint to turn off extras you don't need; the self-check and the 17.0 Runtime report (while open) show the same. Nothing is timed when no report is measuring.
- **Lighter art:** 826 of the add-on's 1,102 pictures now ship in the game's own compressed format (BLP, with mipmaps), so the core folders take 84 MB on disk instead of 157 MB and the pictures use about a third of the video memory they did. They look the same (each was checked against its original); the rest stay as they were.
- **Still three folders:** 17.0 comes inside the three core folders you already have (`FantasyGlassUI`, `FantasyGlassUI_Options`, `FantasyGlassUI_Locales`); its studio and its translations still load only when they are needed. If you tried a 17.0 preview, log in once with the new version, then delete the preview's `FantasyGlassUI_Remastered`, `FantasyGlassUI_Remastered_Options` and `FantasyGlassUI_Remastered_Locales` folders and type `/reload`: that login brings your preview's 17.0 settings across. Until then the old folders do not run, and one chat line (and `/fgui selftest`) names the ones still there.
- **Member status on party and raid frames:** each row and cell shows, as a small game icon at the start of its name line, an incoming resurrection, an incoming summon (pending, accepted or declined), a member in another phase, shard, War Mode or group, and away or busy, most pressing first; the group leader's crown or an assistant's mark sits just before it in your design's colour. The name makes room, so nothing covers the name, health, cues or the dispel and aggro borders. On by default: Layout › Party and raid › Member status.
- **Inner spacing on 17.0's grid:** while the classic panels follow 17.0, the content inside the bags and the bank (the item grid's margins and section gaps, the title, search row, buttons and footer), chat (its backing, the typing bar and the tab dividers, the whisper window), the quest log and quest tracker, and the character and spellbook pages sits on 17.0's 4 px grid with the studio's padding. Slot and button sizes stay, the bag grid keeps its 10 columns, nothing moves during a fight, and turning off following 17.0 brings the classic spacing back exactly.
- **Battle res and Bloodlust:** a small panel in dungeons and raids (or whenever you are in a group) shows the battle resurrections left in the shared pool and the time to the next one, and whether the group's Bloodlust / Heroism is ready, running or Sated, with the time left. Information only. Off by default: Field › Activity › Group cooldowns; `/fgui move` places it. On WoW: Forever it shows the lust row only (no shared battle res pool).
- **The studio's text grows with Text size:** every label in the studio windows now takes a named step of the type scale instead of a fixed pixel size, so Comfort › Reading › **Text size** enlarges it too (window text follows half of the setting now, a quarter before: 200 % gives 150 %). At 100 % nothing changes. A line that no longer fits its box shrinks back toward its size at 100 %, never smaller, and a button caption that still does not fit is cut with its full text in the hover hint.
- **Tooltips, previews and a test mode:** hover a boss or arena debuff icon, or the arena spec, trinket and diminishing-returns icons, for the game's tooltip (clicks still target the boss). The Unit Frame Designer's samples now show the dispel border, aggro edge, boss debuffs, arena details and interrupt mark when those settings are on. `/fgui preview frames` shows every 17.0 frame in place with samples, out of combat; Escape, Exit or the command again ends it.
- **Clickable party and raid frames, and click-casting:** 17.0's party rows and raid cells are now the game's own secure unit buttons, set out by the game's group headers: a left click targets, a right click opens the unit menu, and the pointer shows the unit's tooltip. When someone joins, leaves or moves group in a fight, the game gives each frame its new player, so a click never lands on the wrong one. Click-casting is off until you turn it on (studio, Layout › Party and raid › Click-casting): pick a cell of mouse button and Shift, Ctrl or Alt, then a helpful spell from your spell book, Target or Menu; each spec keeps its own set, and 16.x's list can be brought over. You click, the game casts; changes wait for the end of a fight.
- **Nothing is lost:** bags, chat, the minimap, tooltips, action bars, the packs and their commands all stay. `/fgui classic` opens the classic settings window for them, and `/fgui move more` moves the minimap, bags, quest list and bars. The studio's Profiles › Legacy brings your 16.2 look across.

## 16.2.1

### Fixes
- **Speech notes:** switching Speech notes off now stops every note. Group notes, whisper peeks and your own emotes used to keep showing as notes. Their switches now sit under Speech notes and need it on.

## 16.2.0

### Fewer, clearer settings
- **39 fewer rows, nothing lost:** switches that did nearly the same thing are now one setting each. Checklists hold the mail materials, bag sections, bag marks, game sounds, and the chat bubble marks, places and emotes. Choices hold repeated bubble lines, bubble sounds, nameplate health, Starcut animations, snapping, getting ready for an action, and the minimap status gems. Your current choices carry over exactly.
- **Red error lines:** "Hide common error lines" and "Shorter error lines" are now one setting with three choices: as the game shows them, shorter, or hidden. Before, hiding quietly won and the shorter lines never showed.
- **Chat bubble extras and Starcut extras** each have one on/off at the top of their page. Turning a family back on brings back exactly what you had on.
- **Search still finds old names:** searching for a switch by its old name opens the setting that holds it now, and "Stacking nameplates" finds the 16.0 nameplate stacking setting.
- **Retired:** the unused auction-house gold panel switch, and the old "Stacking nameplates" game tweak, which the 16.0 setting replaced.

### For new players
- **Selling junk and repairing** now start switched off, so nothing is sold or paid for you until you turn them on. If you already have them on, they stay on.

## 16.1.0

### Fixes
- **Reading aloud:** turning every feature on no longer switches on the speech features. Chat bubbles are only read aloud for lines meant for you (your group, your target or focus, whispers, and a boss in a dungeon or raid), at most one every 4 seconds. If the all-on setup had made your interface talk, it is quieted once, with a note saying where to turn any of it back on.
- **Chat bubbles:** `/fgui bubbles why` says what the bubble skin sees, including whether the game is locking its bubbles where you are.
- **Aura timers** stay right after a loading screen or a long pause.
- **Bars** glide smoothly and stop working when idle; a bad value no longer leaves one stuck.
- **Damage and threat meters** cope with very large numbers, big raids and moments the game gives no data.
- **Swing timer and loot** ignore malformed values from the game instead of erroring.
- **Themes:** clicking a tile puts it on, hovering previews it, and "Use this theme" is only lit when there is a preview to use.
- **Class emblems** step their animation more evenly.

## 16.0.1

### Fixes
- **Themes:** clicking a theme in the Look tab now puts it on. It used to only preview it until you pressed "Use this theme".
- **Lettering:** each style's button is drawn in its own face, and a sample shows the lettering in use. Choosing one by hand now wins over "Lettering follows the theme" and a font from another add-on. The settings window keeps its own lettering so it always fits.
- **Russian:** 25 lettering styles keep their own look instead of the game's font, using the style's own reading face or a close stand-in with Cyrillic letters.
- **Lettering sizes:** Roman, Chronicle and the Knightly headings are a little larger, so every style reads at the same size.

### The look
- **Own artwork for the 15 newer Signature designs:** rims, stars, dividers, bar edges, panes, corners, panels and sky pictures, with two-tone ornaments like the first designs.
- **Class emblems in each family's cut:** crystal in Glass, struck metal in Fantasy and a constellation in Celestial, still animated.
- **Eight newer designs recoloured** so no two designs look alike: Amethyst, Arcane Library, Frostforge, Moonstone (now lilac), Moonrise (a pale gold moon), Smoked Topaz, Twilight Tide and Forest Stars. Drowned Relic is a touch cooler.
- **A new login splash:** a slower, smoother entrance with a crest for your design, a light sweep, drifting stars and more on the card (guild, realm, experience, gold, when you were last here, time played and waiting mail). A click skips it.
- **A new AFK screen:** letterbox bars with the time and date, the world shaded on the right and a side card with your figures, so your character stays in view. A minimal clock is a choice under Look and themes, Away and screenshots.

## 16.0.0

Every new extra is off until you turn it on in `/fgui`, apart from the outlined numbers on bars.

### Packs and settings
- **`/fgui packs`** lists your packs, their versions and what each adds, with a link for any you don't have. A pack can be switched off from there, after a `/reload`.
- **A version line** at login when a pack and the core don't match, and **settings search** that names a switch from a pack you don't have.
- **Pack suggestions** in the first-run setup, **`/fgui setup layout`** (the setup again, your look kept), **`/fgui changed`** (only what you changed, each with a reset) and **`/fgui doctor`** (what to fix, most pressing first).
- **Report a Problem** now lists your theme, packs and versions, and your last five settings changes. A saved-data size watch, and `/fgui perf packs` for each pack's login cost.

### The look
- **15 more Signature designs**, five a family: 30 in all.
- **The design mixer** (`/fgui theme mix`): rims, bars, corners and colours from different designs, saved as your own.
- **Signature pieces on the game's windows and tooltips**, minimap ring tints, day and high-contrast versions, zone moods, a quiet mode, a theme card (`/fgui theme card`), per-design splash, AFK, screenshot and level-up touches, an account default theme and a portrait style per frame.

### Frames, bars and reading a fight
- **Numbers over bars are white with an outline** everywhere: meters, nameplates, unit, party and raid frames and timers. A separate size slider for numbers in a fight.
- **Target's target as one line**, out-of-range fading for party and raid frames, auras ordered by your role, cast bar spell school colours, class-colour rims, nameplate stacking by place, a steady low-health edge and three sound cues.
- **Action bars:** outlined cooldown numbers, bars that fade out of combat, and `/fgui barpages`.
- **Chat, tooltips and layout:** unread counts on chat tabs, whispers with the time of the last message, tooltip placement and a compact mode, stat changes against what you wear, a snap grid, alignment guides and edge docking in move mode, progress bars in the quest tracker and a reading ruler.

### Planner and Gold packs
- **Planner:** group route codes, a skip list with reasons, a level-up preview, two zones compared, hand-ins grouped at one quest giver, lighter routes for alts, and your route beside the plan.
- **Gold:** a weekly gold plan, what every bank is worth, farm spot notes, reagent costs, prices by weekday, vendor finds, gold goals with a date and price age.

### Analytics and Workbench packs
- **Analytics:** since last time, personal bests, a monthly recap, fight compare and copy, rotation gaps, death patterns, pace by zone and a gentle session note.
- **Workbench:** a crafting plan across characters, a shopping list, a recipe finder, a gatherer's route, craft requests and profession milestones.

### Website
- **An Optional packs page** with four questions that say which packs fit you.

## 15.7.1

- **XP and reputation bars:** the numbers on them are white with a black outline, so they read over both the filled part and the empty track, at any theme or text size. Before, a pale fill turned them dark and they disappeared over the track.

## 15.7.0

- **Planner and Gold:** if you used them before 15.6 and they are missing now, one chat note (once per account) tells you they are separate downloads on CurseForge, and that your settings are kept. New installs see nothing.
- **Look tab:** the text size hint now says 70 to 200, as `/fgui textsize` does, and it wraps inside its box at any text size or language. So does the "No alerts yet" line on the alerts page.
- **What's new:** the 15.5.1 notes are back in this list.
- **CurseForge:** the core lists Planner, Gold, Analytics and Workbench as optional add-ons again, and Gold lists Planner, as soon as CurseForge approves each pack.
- **Under the hood:** translations load from one file per language, and the test suite checks every part of 15.6, including how bright a Starcut portrait may get.

## 15.6.1

- **Class emblem:** in the Starcut diamond, the emblem's glow no longer blows out to a white ball over the sigil. It is dimmed inside the diamond, more for a pale class colour like Priest's; the round emblem keeps its full glow.
- **Store page:** the switch list no longer mentions the cooldown tracker's icon row, which 15.6 removed.

## 15.6.0

Fantasy Glass UI is now a core and four optional packs. The core is the interface itself; the extras are separate downloads, so you install only what you use. Your settings and saved data carry over.

- **Optional packs:** **Planner** (the quest route planner and guides), **Gold** (gold ideas and auction house hints), **Analytics** (fight history, farming and gold records, lifetime stats, wipe review and a weekly recap) and **Workbench** (planning, market and profession tools). Each is its own project on CurseForge and needs the core.
- **Where did the planner go?** Updating removes the Planner and Gold folders from the core download. The packs are waiting on CurseForge's review: as soon as they appear on CurseForge, install Planner and Gold to get them back, with your routes and settings as you left them.
- **Signature themes:** 15 new designs, five each in Glass, Fantasy and Celestial, with new artwork for rims, corners, bars and dividers. The theme picker opens on them; every earlier theme is under **Legacy**, and saved profiles keep theirs.
- **A cleaner screen:** the cooldown tracker's row of icons is gone. The cooldown pulse and timeline still use your tracked spells.
- **The core keeps** the live damage and threat meters, gold goals and repair costs.
- **Settings:** search finds exact names first and understands words in any order, Home cards open their settings, and larger text gets more room.
- **Larger text:** the damage and threat meters, nameplate auras and quest marks make room for it.
- **Party and raid frames:** size changes made in combat wait until the fight ends, small raid cells fit their aura icons, and hidden-aura filters no longer skip the next debuff.
- **Nameplates:** enemy casts use readable colours, and a threat change recolours only the plate it is about.
- **Starcut:** the shine, twinkle and level-up sparkles are a little bigger than the gems instead of half the portrait.
- **Translations:** two Workbench price labels in Russian, Portuguese, Italian, Korean and Chinese.
