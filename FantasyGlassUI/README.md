# Fantasy Glass UI

by DustyMouse

A complete interface replacement for **WoW Forever** (interface 16001) and **retail World of Warcraft**
(interface 120107): unit frames, raid frames, cast bars, action bars, bags and bank, quest tracker and
quest log, minimap, buffs, nameplates, chat and the game's own windows, in one look that you choose from
30 curated Signature designs and a collection of classic themes.

From 17.0 the Remastered build leads: its player, target, party, raid, boss and arena frames, cast bars
and HUD replace the 16.x ones, and `/fgui` opens its studio. Chat, bags, the minimap, the quest list,
bars, tooltips and buffs follow its design. `/fgui classic` opens the 16.x options window, and
`/fgui classic <command>` runs any 16.x command.

On retail, the Planner pack (and the quest guide that needs it) and the swing timer stay off: the
guides are built from WoW: Forever's quests and maps, and retail has no swing event. The self-check
(`/fgui selftest`) lists what is off and why.

Version 16.2.1

## Install

1. Install the three Core folders: `FantasyGlassUI`, `FantasyGlassUI_Options` and `FantasyGlassUI_Locales`
   side by side in `World of Warcraft/_forever_/Interface/AddOns/` (retail: `_retail_/Interface/AddOns/`).
   Each folder must have its own .toc directly inside it. The options and translations load as needed.
   The 17.0 build is inside them (their `Remastered` subfolders). If you tried a 17.0 preview, delete the
   three folders it came with; the add-on names any it finds, in chat and in `/fgui selftest`.
   Back up old addon folders and SavedVariables first; do not mix addon build versions.
   /fgui selftest live checks folder build metadata; /fgui acceptance tracks this candidate.
   The optional Planner, Gold, Analytics and Workbench folders are separate. Install only the packs
   you want. Analytics records fight and gold activity history from login and provides historical reports and CSV export; enable it before logging in. The damage and
   threat meters do not require any optional pack.
2. Start the game, or type `/reload` if you are already logged in.
3. First login opens the 17.0 guided setup; if you used 16.2 it offers "Bring your 16.2 settings",
   which shows your old profile for review before anything is applied (`/fgui legacyreview`).
   The 16.x quick setup is still there with `/fgui classic quicksetup`: how much UI to replace, your role and your look.
   Use Show me more for the full setup if wanted. Start with focused settings in `/fgui`;
   All options reveals advanced controls. Click a Home card to open its settings (its switch remains independent).
   Search accepts exact names or several words in either order. Settings pages and tool editors are constructed on demand. `/fgui quicksetup` reopens the short setup.

Fantasy Glass UI replaces the bags, unit frames and buff bars. Turn off other add-ons that do the same
(for example Baganator or another UI suite), or untick the matching feature in `/fgui`, so you don't
get two of everything.

## Commands

The consolidated [command reference](COMMANDS.md) lists canonical families and legacy targets. Use `/fgui tools commands` for the searchable command directory, or the Commands page in `/fgui` (Tools › Commands): a search box, your favorites first (right-click a command to star it), the commands you used lately while "Remember the commands I use" is on, and a click puts a command in the chat box without running it. Alert rules are `/fgui alerts` (the older `/fgui rules` still works) and the interface studio is `/fgui studio`. All original commands remain available; the new routes are additive.

| Command | What it does |
|---|---|
| `/fgui` | Open the 17.0 studio (placement, frames, design, profiles, alerts and tools) |
| `/fgui classic`, `/fgui classic <command>` | Open the 16.x options window, or run a 16.x command that 17.0 now answers itself |
| `/fgui share` | Your whole 17.0 setup as one code to copy (Design exchange); paste a code there to see what it would change, then Review and Apply (`/fgui share design`: the short appearance code) |
| `/fgui roles` | Link a saved 17.0 profile (`/fgui library save <name>`) to each role and spec; with "Profile by role" on it goes on when your role or spec changes, out of combat |
| `/fgui packs` | See installed optional packs, versions, status, features and download links |
| `/fgui doctor` | Run diagnostics and see which fixes to prioritize |
| `/fgui changed` | Review settings changed from their defaults and reset individual settings |
| `/fgui setup` | Run the first-run setup again (also the "Run setup again" button in `/fgui`) |
| `/fgui move` | Move everything: each 17.0 frame on its own (Review and Apply keeps them) and every panel; type it again to end. `/fgui move panels`: only the panels |
| `/fgui test` | Preview mode: sample unit frames, raid frames, casts and swings |
| `/fgui preview frames` | Test mode: every 17.0 frame shown in place with samples (target, party, raid, focus, pet, target of target, boss 1-5, arena 1-3, casts mid-cast, the Mythic+ timer on retail, and the cues you have on). Out of combat; Escape, Exit or the command again ends it |
| `/fgui layout` | Open Layout and profiles › Moving and scale (move panels, a scale slider for each) |
| `/fgui colors` | Open Look and themes › Class colors |
| `/fgui look` | Open Look and themes (themes, accent, lettering, your own theme, accessibility) |
| `/fgui theme <name>`, `/fgui theme back` | Switch to a theme by its name (an unclear name lists the closest few); `back` returns to the theme before. `/fgui theme` alone opens the picker |
| `/fgui theme week`, `/fgui theme char` | `week` puts on the theme of the week; `char` keeps the theme in use for this character only (again: the profile's theme back) |
| `/fgui theme why` | Why the theme in use is on: a holiday, a theme rule, the place, this character's own or your choice, and what takes over when that ends |
| `/fgui theme used` | your most worn themes, counted on this computer only and never sent; `used clear` forgets them |
| `/fgui themerules` | The theme rules in their order, which one holds now, and why |
| `/fgui themecheck [name]` | How readable a theme is (yours if no name: words, quieter words and rim against the panel), its accent, and the theme of its family most like it |
| `/fgui thememaker [glass\|fantasy\|celestial]` | Open the theme maker (Look and themes › Your own theme), in that family if you name one: pick your colors and see them on your UI at once, with the readability check and Fix it; saved, its code is ready to copy and share |
| `/fgui tools` | Open Tools (a button for every window, and things to do once) |
| `/fgui buttons` | A copyable list of the buttons gathered into the Add-ons panel and how the game is drawing each |
| `/fgui bars` | Open Frames and bars › Action bars (each action bar's own settings) |
| `/fgui ask <question>` | Ask the guide where something is: `/fgui ask how do I move the bars` |
| `/fgui ask where is the nearest <place>` | The nearest innkeeper, flight master, class or profession trainer, vendor, repairs or mailbox, and the arrow points to it: `/fgui ask where do I train`, `/fgui ask nearest mining trainer` |
| `/fgui clickcast` | Open Frames and bars › Raid frames, where click casting is |
| `/fgui combat` | Open Combat (the cooldown tracker, alerts, timers, meters) |
| `/fgui memory` | How much memory the add-on is using, and whether the options have been loaded |
| `/fgui check` | Self-check: a copyable report of what the client supports and any errors |
| `/fgui report` | Everything needed to report a problem, as text to copy (also the Report a problem button) |
| `/fgui health` | Checks that everything this version uses is still in the game, and lists what the last check after a game update found |
| `/fgui crashes` | The crash reports kept while Keep crash reports is on (Accessibility); /fgui crashes clear offers to empty the list |
| `/fgui windows reset` | The game's windows open in their usual places again |
| `/fgui sell [item]`, `/fgui keep [item]` | Always or never sell an item with your junk (shift-click the item in). `/fgui sell list` shows both lists |
| `/fgui undo` | Put back the last panel move, nudge, resize or reset |
| `/fgui safe` | Safe mode: after you type `/reload`, only the core starts, with every feature off. Type it again (and `/reload`) to leave |
| `/fgui language` | List the languages; `/fgui language deutsch` (or english, français, español, auto) picks one |
| `/fgui demo` | Fill the screen with sample frames, a sample raid and notifications; again to end |
| `/fgui clean` | Hide the whole interface for 5 seconds, for a screenshot (`/fgui clean 10` for ten) |
| `/fgui conflicts off` | Run every feature even beside other add-ons that do the same job (`on` to undo) |
| `/fgui bind` | Keybind mode: hover an action button and press a key (also Menu > Keybind Mode) |
| `/fgui session` | This session as a card (time, XP an hour, gold, loot, quests, deaths), with your last session under it |
| `/fgui rares` | The rares and treasures you have seen, by zone; click one for a waypoint |
| `/fgui tour` | What changed in 17.0: a short tour (it opens once by itself for a 16.2 player; Back, Next, Skip tour; Escape closes it). `/fgui classic tour`: the 16.x tour of the interface |
| `/fgui gallery` | Whole screen setups to choose from, each with a picture |
| `/fgui checklist`, `/fgui checklist add daily <job>` | Your daily and weekly jobs for each character |
| `/fgui toolmenu` | Every tool window in one small panel (also "Tools" on the Menu button) |
| `/fgui pull 10`, `/fgui break 5` | A pull countdown (seconds) or a break (minutes) for the group |
| `/fgui comp` | Your group's roles, classes and who covers each buff |
| `/fgui bgscore` | The battleground's score |
| `/fgui bagrules add ilvl 50 = Upgrades` | A bag section by rule (`ilvl`, `boe`, `set`, `quality`, `type`, `name`); `/fgui bagrules` lists them |
| `/fgui mailrules add <character> cloth` | Mail rules; "Send by my rules" at the mailbox sends them |
| `/fgui events` | Holidays and events, now and in the next two weeks |
| `/fgui talents`, `/fgui talents save <name>` | Your saved talent builds; click one to import it |
| `/fgui sharepreview` | Look at a shared profile, layout or theme string before taking it |
| `/fgui selftest` | Work through the add-on and list what passed and what did not |
| `/fgui selftest cost` | Memory per add-on folder, CPU where the game offers it, and the heaviest 17.0 features, measured while you play for 20 seconds |
| `/fgui selftest live` | What this game client offers the newest features (functions, the fields they give back, events seen), as a list and a code to send |
| `/fgui acceptance` | The release checks to do in the real game, ticked off per character ("N of M checked") |
| `/fgui speak [text]` | Try the spoken alerts' voice |
| `/fgui guide route <name>` | The route editor for a quest guide |
| `/fgui whatsthis` | Point at any panel to see which feature made it (also a key binding) |
| `/fgui level` | The zones that suit your level; click one to open it on the map |
| `/fgui profcd` | Once-a-day crafts on all your characters, and when each is ready |
| `/fgui perf [seconds]` | How much time each part of the add-on takes, heaviest first |
| `/fgui perf memory` | Each part's memory against its budget (15.0) |
| `/fgui perf startup` | How long each feature took to start, and which started after the loading screen |
| `/fgui queue [n]`, `/fgui queue list` | Add the selected recipe to the crafting queue; show the queue and its shopping list |
| `/fgui goal rep <name>`, `/fgui goal [item] 20`, `/fgui goal remove 2` | Reputation and item goals in a small panel with a bar each |
| `/fgui ready` | Who in the group is missing food, a flask or elixir, or a class buff (also shown when a ready check starts) |
| `/fgui alts` | Your characters, with level and gold, and the total (also `/fgui characters`) |
| `/fgui timer 5m tea` | A countdown bar that tells you when it ends (also `90s`, `1h30m`, `2:30`; a bare number is minutes). `/fgui timer break 10` is a break (5 minutes unless given). `/fgui timer` lists them, `/fgui timer off` cancels them all |
| `/fgui remind <buff>`, `/fgui hidebuff <buff>` | An icon while that buff is missing; leave a buff out of your buff row (the same again undoes it) |
| `/fgui note <text>`, `/fgui recent`, `/fgui missing`, `/fgui rolls`, `/fgui lockouts` | A note on your target, recent group mates, who is not here, the /roll list, raid lockouts |
| `/fgui raidsort group\|role\|name`, `/fgui resetinstances` | Order of the raid frames; reset your instances |
| `/fgui way 45 62`, `/fgui mount`, `/fgui mapsize 70` | A waypoint (alone, it clears), a random favorite mount, the size of the smaller world map |
| `/fgui restock [item] 5`, `/fgui gold`, `/fgui shop`, `/fgui trades`, `/fgui loot`, `/fgui deposit` | Restock list, gold history, shopping list for the selected recipe, trade log, loot log, deposit crafting materials |
| `/fgui keyword <word>`, `/fgui whispers [clear]`, `/fgui chattabs [preset]` | Keyword alerts, the whisper window (clear forgets kept whispers), a Loot and a Whispers tab, or a preset's tabs: questing, raiding or trading |
| `/fgui notepad`, `/fgui todo <text>`, `/fgui calc 20*45` | Notepad, to-do list ("daily ..." comes back each day), calculator |
| `/fgui execute 20`, `/fgui spec`, `/fgui volume 60`, `/fgui currency <id>` | Execute line, talent set, master volume, the info bar's currency |
| `/fgui media`, `/fgui font <name>`, `/fgui bartexture <name>`, `/fgui mute <number>`, `/fgui addons` | Fonts and textures from other add-ons, mute a sound file, add-on memory |
| `/fgui new` | Show the "what's new" note again |
| `/fgui guide` | Your quest guides: follow one, write or paste one, or record one as you play (`/fgui guide record <name>`, `stop`, `next`, `back`, `off`) |
| `/fgui guide plan [minutes]` | Plan a route of quests for your level and follow it; with a number, a route that fits the time you can play |
| `/fgui plan` | The planner window: the route you follow, Keep my route, and every setting for what the planner plans |
| `/fgui guide route` | Change, move or take out the steps of the guide you are following |
| `/fgui guide build <name>` | Write a new guide step by step: a form for each step, and Here for where you stand |
| `/fgui guide duo [name]` | Plan one route with a friend who has the add-on (`/fgui guide duo off` to stop) |
| `/fgui guide leader` | Point your arrow at your party leader's shared route step (`/fgui guide leader off` to stop) |
| `/fgui guide share` | Your route as a plan code to copy, to read on the website's plan page |
| `/fgui guide keys` | The guide panel's menu, to use with the keyboard |
| `/fgui guide rested` | Your rested experience: how much you have, how much you will have when you come back, and the nearest inn |
| `/fgui guide today` | Which character today: each one's rest, lockouts and next step, and which has the most to gain |
| `/fgui guide dungeons` | Dungeons for your level: their quests and where they start, your gear, and putting one in your route |
| `/fgui guide cleanup` | Quest log clean-up: the quests worth abandoning, and why |
| `/fgui guide forecast [level]` | When you reach the next levels at your pace; with a level, the panel says it as you play (off to stop) |
| `/fgui guide week` | This week's levelling: levels, hours, experience and the best zones |
| `/fgui guide replay [today]` | Yesterday's path and where time was lost, and on the world map |
| `/fgui guide grind` | The best grind spots for your level, with experience an hour |
| `/fgui guide groups` | Elite and group quests near your level, with how many players each needs |
| `/fgui guide zones` | Zone completion: quests done, left and worth doing in each zone |
| `/fgui guide flights` | Flight points you have not learned that your route passes |
| `/fgui guide leads` | Quests here that lead into the zone your route goes to next |
| `/fgui guide hearth` | Where to set your hearthstone for tomorrow's route |
| `/fgui guide checkpoint [back\|clear]` | Save the point you are at on the route, and go back to it after a detour |
| `/fgui guide rebuild` | Plan the route again from where you are (after a hearthstone, a portal or a detour) |
| `/fgui guide left` | What's left in this zone: every quest you have not done, and why the route leaves it out; quests that start a chain first |
| `/fgui guide chain [quest]` | A quest's chain: the quests before and after it, and what it opens (alone: the step you are on) |
| `/fgui guide leg` | The next leg of the route: walking against flying, with what the flight costs |
| `/fgui guide text` | The route's next steps as plain text to copy |
| `/fgui guide items` | The items your quests still ask for, who drops them, and about how many kills |
| `/fgui guide riding` | Saving for riding: what to put aside each level until level 40 |
| `/fgui guide diary [note <words>]` | Your levelling diary, a line for each day played; `note` adds your own line to today |
| `/fgui guide otherfaction` | For a second character on the other faction: its guides' zones level by level, and what carries over |
| `/fgui guide cap` | The level 60 checklist: talents, riding, professions, reputations to start, gear and gold |
| `/fgui guide gold` | Ways to make gold: ideas for this character, each with Go, which plans the trip (or Ctrl-click the minimap button) |
| `/fgui strings` | Every label shown so far, laid out for translating (see Translating) |
| `/fgui tree` | How the window under your mouse is built, as copyable text (`/fgui tree FrameName` by name, `/fgui tree target` for your target's nameplate) |
| `/fgui profiles` | Open Layout and profiles › Profiles |
| `/fgui access` | Open Accessibility (`copy`: all its settings as one line to share; `paste`: take one; `check`: settings that may help, also `/fgui support access`) |
| `/fgui read` | Read aloud the tooltip under the mouse, the quest you are reading, or the last whisper |
| `/fgui keys left \| numpad \| back` | Keys for one hand (round W, A, S and D, or the number pad); `back` puts your keys as they were |
| `/fgui contrast` | The high-contrast theme of the family you use |
| `/fgui status` | List every feature and whether it loaded, and every 15.0 extra that is switched on |
| `/fgui reset` | Reset the current profile to defaults |
| `/ql` | Open the quest log |
| `/storage` | Open the storage viewer (bags, bank and guild bank of any character) |
| `/fgui help [word]` | Every command in a window you can search; click one to put it in the chat box |
| `/fgui keys` | Every action bar with its keys (or hold the key you bind for it) |
| `/fgui quiet` | Quiet mode: no chat, names or info bar, for screenshots and streaming (again to undo) |
| `/fgui streamer` | Streamer mode: your name, gold, whispers and trade chat hidden; you can still play (again to undo) |
| `/fgui windowtheme bags <theme>` | The bag window (or `quests`: the quest log) in another theme of your family; `off`: your theme again |
| `/fgui bubblemute <name>`, `/fgui heard` | Hide one player's chat bubbles (chat stays); the last 20 lines said nearby |
| `/fgui themegallery [add <code>]` | The theme gallery: contest winners, the website's gallery and themes shared with you, each on a card to use in one click; `add`: keep a code a friend posted |
| `/fgui framesonly` | Everything but the unit, party and raid frames fades out (also on a key); again to bring it all back |
| `/fgui framelayout [standard \| compact \| large \| bars \| healer \| back]` | A layout for every unit frame at once: sizes, portraits, power bars and text; `back` puts your frames as they were |
| `/fgui cbthemes [redgreen \| blueyellow \| none]` | The themes of your family that pass `/fgui colorcheck` for that color vision (yours, as it comes), one click to wear |
| `/fgui runcard [n]` | A dungeon or raid run on one card, ready to copy: time per boss, splits against your best run, breaks, deaths, gold, repairs and loot; `2` for the run before |
| `/fgui loothistory [name]` | The rare and better loot each player (you too) got in your logged runs |
| `/fgui dungeonready [dungeon]` | Before a dungeon: level, repairs, potions, reagents, bag space, its quests in your log and the loot on your wishlist there |
| `/fgui raidplan` | Who's coming, with roles; who in the group is on it; the class buffs covered and missing (`add <name> tank\|healer\|dps [class]`, `remove <name>`, `group`, `clear`) |
| `/fgui groupcons` | The potions, flasks, elixirs and food group members with the add-on share; yours is sent only with sharing switched on |
| `/fgui softres [paste \| list \| clear]` | Paste a soft-reserve list; loot rolls, loot windows and tooltips then say who reserved an item |
| `/fgui worldboss [name \| clear]` | Note a world boss you see (your target, or its name) with where and when; alone: your sightings |
| `/fgui repgear` | Gear that needs a reputation (seen at merchants, or on your wishlist), by faction, with what you still need |
| `/fgui extras [word]`, `/fgui extras pick` | The 15.0 extras in one window by goal, searchable, each with when to use it; click one to switch it. `pick`: only those that come switched off, each with a reason |
| `/fgui wording [word]` | Suggest better wording for a translated line; kept on this computer, to copy and post for the translators |
| `/fgui dq`, `/fgui qs`, `/fgui maker`, `/fgui profit`, `/fgui tips` | Short names for `/fgui dungeonquests`, `quicksetup`, `thememaker`, `profprofit` and `classtips` (also `reagents`, `nodes`, `presets`, `enchants`) |
| `/fgui glossary [word]` | The game's words in plain language |
| `/fgui tutorial [reset \| stop]` | Tutorial quests for the main tools, each ticked off when you do it |
| `/fgui changes [area]` | Every change sorted by area: route, dungeons, gold, bags, fights, groups, look, accessibility, fixes |
| `/fgui troubleshoot` | Common problems and what to do about each |
| `/fgui colorcheck` | Every theme checked for red-green and blue-yellow color vision |
| `/fgui want [less \| more \| calm \| light \| simple \| back]` | Settings by goal: less clutter, more information, a calmer screen, lighter on a slow computer or simple mode (a small set of features for a new or younger player), one click each; `back` puts them as they were |
| `/fgui profdash` | Every profession on every character: skill, recipes, what to learn now and crafts ready |
| `/fgui skillcolors [profession]` | Where each recipe you know turns yellow, green and grey |
| `/fgui matsource <item>` | Where a material dropped, was gathered or fished, and who sells it, from your own records |
| `/fgui posttime` | The hours your auction posts sold fastest, from your own posts and sales |
| `/fgui gatherruns` | Each gathering run: nodes, items, their worth and worth an hour |
| `/fgui bankalt [name]` | What to mail to your bank character and what to keep; you do the mailing |
| `/fgui profquests` | Quests that ask for one of your professions, from Questie |
| `/fgui altboard` | Every character on one board: level, gold, rested experience, lockouts, the next thing to do, its level goal and your note (also Board in `/fgui alts`) |
| `/fgui charnote <text>` | A note on this character, said in the login briefing when you log in on it; `clear` takes it away; alone: every note |
| `/fgui altgoal [name] 40` | A level goal for this character (or the one named), with a forecast from its own pace; `off` takes it away; alone: the board |
| `/fgui spaceplan` | Free slots in bags and bank on every character, stacks to join and items kept on several characters; you do the moving |
| `/fgui mailhistory [word]` | The letters you sent and took from the mail, and when (with Mail history on); a word finds a name or an item |
| `/fgui shop add [item] 20`, `/fgui shop list` | A shopping list shared by every character, counted over all their bags, bank and mail (`remove`, `clear`); a vendor who sells one is named. Nothing is bought for you |
| `/fgui want [less \| more \| calm \| light \| back]` | Settings by goal: less clutter, more information, a calmer screen or lighter on a slow computer, one click each; `back` puts them as they were |
| `/fgui chartype [main \| alt \| bank \| off]` | This character's kind: every alt shares one profile, every bank character another (fight panels off, bag, mail and auction helpers on) |
| `/fgui importbars [bartender \| dominos \| elvui \| shadowed]` | Place your bars and frames where that add-on had them, while it is still loaded; then switch it off and `/reload` |
| `/fgui dailytip [on \| off]` | A tip now; `on` or `off`: the tip at login, once a day |
| `/fgui settingcheck` | Settings that fight each other; click one to open it |
| `/fgui resetpart [bars \| frames \| bags \| back]` | Put only the action bars, unit frames or bags back as they came (typed twice); `back` undoes it |
| `/fgui shortcuts` | Every key binding and shortcut the add-on has, and which you have set |
| `/fgui switches` | Every switch on and off at a glance, section by section, and those waiting for a `/reload` |
| `/fgui quicksetup` | The setup in three questions, with Show me more for the whole setup |
| `/fgui tour windows` | A walk through the main windows: settings, Tools, commands, characters, gold, what's new |
| `/fgui find <word>` | One search over every character's bags, bank, mail and guild bank, as last recorded |
| `/fgui banktabs` | A suggested bank tab for each kind of item (reagents, gear sets, quest items...); you move them |
| `/fgui itemage` | What has sat unchanged longest in your bags and bank |
| `/fgui clutter` | Soulbound gear no gear set uses, well below what you wear or unused for a month: sell, disenchant or keep |
| `/fgui setshared` | The items two or more of your gear sets share (their tooltips say so too) |
| `/fgui mailcal` | When the mail on each of your characters leaves, soonest first |
| `/fgui itemnote [item] <note>` | Your own note on an item, in its tooltip and said at a vendor who sells it; alone: every note |
| `/fgui alttasks` | What each of your characters should do next: train, collect mail, sell greys, make bag room |
| `/fgui ilvl` | Each character's item level over time |
| `/fgui questclean` | Quest items in your bags that no quest in your log needs now (you sell or destroy them) |
| `/fgui partyquests` | Who in your party still needs which quest objective (party members with the add-on who share their progress) |
| `/fgui spam [clear]` | The players whose messages looked like spam this session; click twice to ignore one (Suggest spammers to ignore) |
| `/fgui guild [word]`, `/fgui guildevents` | Your guild with level, class, professions, where they are or when last seen, and your notes; filter with `online`, a level or range (`50-60`), last seen (`7d`) and words such as a profession; the guild's and your own calendar events |
| `/fgui lfgtags [add <words>]` | Tags for the group finder: click them on, then copy the line |
| `/fgui honor`, `/fgui bg` | Honor this session, an hour and per battleground; the battleground panel with each base or flag and its timer |
| `/fgui partycheck` | Who in your party has the add-on and who is on your guide step (Party check: share my guide step); a ready check asks too |
| `/fgui lootnotes` | The wishlists your group chose to share: who wants what (Share my wishlist with my group) |
| `/fgui motd` | Your guild's messages of the day, newest first, kept on your computer |
| `/fgui gblog [words]` | The guild bank log, newest first; words find a name, an item, a tab or what was done (open the guild bank first) |
| `/fgui ignored [name why]` | Your ignore list with why you ignored each player; with a name and words, notes why |
| `/fgui chathide <word>`, `/fgui chathide channel <name>` | Chat filters you write: lines with that word, or in that channel, are hidden (again to stop); alone: the list |
| `/fgui honorgoal <number \| off>` | A goal for this week's honor, shown in `/fgui honor` with what is left |
| `/fgui callouts [add <text>]` | Battleground call-outs with the place you are in: click to copy, right-click to put one in your chat box; you send it |
| `/fgui duels`, `/fgui pvplog` | Your duels won and lost by class; your recent battlegrounds, duels and honorable kills |
| `/fgui marks [1-8 <meaning>]` | What each target marker means in your group, on the raid tools' markers too, and a plan to copy |
| `/fgui pull me 10` | A pull timer on your screen only (right-click Pull in 10 in the raid tools does the same) |
| `/fgui guide groupsize 2`–`5` | Plan the route for a group of that size (`0`: as you are); also in the planner's Group section |
| `/fgui rolelayout tank`, `healer` or `damage` | Place the frames the way that suits that role, one click each |
| `/fgui dungeonquests [dungeon]` | Every quest for a dungeon to pick up before you go, with where each starts; alone: the dungeons for your level (needs Questie) |
| `/fgui bosses [place]` | The bosses of the dungeon or raid you are in, in your usual order: killed, next, your note and what it drops from your wishlist |
| `/fgui phase` | Mark a new phase in a boss fight (put it in a macro); kills teach when each phase usually comes. `list`, `clear <boss>` |
| `/fgui tries [place]` | Tries per boss, the try it first died on, and how close you got |
| `/fgui council` | For the master looter or leader: the rare and better loot each group member got in your logged runs |
| `/fgui mobnote <text>` | A note on the monster you target (a pack to watch, what to interrupt), said when you target it inside; `list`, `clear` |
| `/fgui repruns` | The reputation each dungeon and raid gave you a run, and how many runs your reputation goals still need |
| `/fgui preraid` | The best dungeon gear for your role, slot by slot, and where it drops |
| `/fgui raidcons` | A raid night's flasks, food and potions: what you have, what is left to get, the cheapest source and the cost (`add <item> <n>`, `remove <item>`, `reset`) |
| `/fgui resist [<raid> <school> <n>]` | Fire, nature, frost, shadow and arcane resistance against each raid's aim, and the resistance gear in your bags |
| `/fgui cdsheet` | The group's battle resurrections, interrupts, defensives and raid cooldowns, by player |
| `/fgui lockouts calendar` | Every character's lockouts on one calendar, by the day each resets |
| `/fgui raidkeys` | The keys and quest items each of your characters holds |
| `/fgui profplan [profession] [skill]` | The cheapest way to that profession skill, step by step, from the recipes you know and those your trainer showed you, with a shopping list; nothing is bought for you |
| `/fgui bagspace [n]` | What to sell, bank or destroy to free n bag slots (5 if left out), what you give up least first; click a line to see the item. Also "Free space" in the bag window |
| `/fgui rotation [from to \| reset]` | The rotation helper's order: a window to reorder it; `3 1` moves the third to the top; `reset` the default order |
| `/fgui goldname [category = name]` | The gold history's categories (Vendors and repairs, Auction house...) in your own words; alone: the list |
| `/fgui goldcsv` | Your gold history (every character day by day, the ledger by kind, and this session) as CSV text to copy; also the last line of `/fgui gold` |
| `/fgui goldfav [item]` | An item on or off your auction favorites (shift-click it in); alone: the list with the last scan's prices |
| `/fgui goldfav <item> <price>` | A market alert: after each Scan prices, a line when that favorite is listed at your price (5g 20s) or less; off ends it |
| `/fgui sellplan` | What you could sell, ticked or not, to look over first; at a vendor it sells only what you tick (also the Sell plan button beside the vendor) |
| `/fgui pricesource` | Whose price shows first in tooltips for each kind of item: your own scans, Auctionator or TSM (click one to change it) |
| `/fgui repgoal <faction> <standing>` | A reputation goal (Friendly to Exalted) and the quickest ways there: quests you have not done, repeatable turn-ins, and your own pace |
| `/fgui collect [here, mounts, pets, toys or a word]` | Collector's planner: the mounts, pets and toys you can still get and where, and the rares you have seen here in the order to visit them |
| `/fgui gearplan` | Gear plan: the next upgrades you know of for each slot, and the boss that drops each |
| `/fgui petcare` | Your hunter pet (happiness, food it can eat, training points, abilities) or your warlock demons and soul shards |
| `/fgui lockouts open` | The raids and dungeons each of your characters can still go into this week |
| `/fgui goal template`, `/fgui goal share`, `/fgui goal by 2 30d` | Ready-made goals; goals as a code to share (`import <code>`); a date for a goal (`/fgui goal dates` lists them); also `goal pet`, `goal toy`, `goal prof`, `goal next` |
| `/fgui heard <word>`, `/fgui heard copy` | Only the lines said nearby with that word; all of them in a window to copy |
| `/fgui themepack` | All your own themes as one string, to share; Import on the Look tab takes it back |
| `/fgui bubbles` | Hide every chat bubble until you type it again (`subtle`, `normal` or `loud`: a preset for the bubble switches) |
| `/fgui bubblezone` | No chat bubbles in the place you stand (again to stop; a name: that place; `list`: the list) |
| `/fgui starcut` | The Starcut settings (`subtle`, `classic`, `ornate` or `lite`: a preset; `reset`; `copy`; `paste <line>`; `check`: are its pictures there, how long does drawing take; `window [name]`: Starcut off or on for the window under the mouse, or by its name; `windows`: the ones switched off (`windows clear`: all back); `tip`: a Starcut tip; `help`: the Starcut help page) |
| `/fgui bossnote` | Your target's boss note, to read or write (/fgui bossnote send: to the group; list: all of them) |
| `/fgui death` | What hit you before you last died: the last five hits with who or what dealt them, where the game keeps a recap |
| `/fgui death replay` | The last minute before your death, step by step: each hit and heal, who or what dealt it, your health after it |
| `/fgui assign <name>` | A tank you heal, marked on the raid frames (again to take them off; alone: the list; nobody: the raid's main tanks) |
| `/fgui finisher <spell> <points>` | The finisher the combo planner lights the combo bar for, and at how many points (alone: your class's own at 5) |
| `/fgui rangespell <spell>` | The spell the range dot measures (alone: the first spell with a range on bar 1) |
| `/fgui cdgroup <ability> <group>` | Put a tracked cooldown in a group: defensive, offensive or utility (no group: guessed from its description) |
| `/fgui fights` | Your last ten fights: your damage and healing by ability, and your interrupts landed and missed |
| `/fgui classtips [class]` | Short tips for your class at your level, written for this game (a class name: that class) |
| `/fgui death export` | The death recap as plain text, to copy and paste to your group yourself |
| `/fgui dummy [seconds]` | Time a dummy run (60 seconds if none): a bell when to stop, then your damage a second over that time (`list`: past runs; `stop`; `clear`) |
| `/fgui castwatch [spell = note]` | Enemy spells worth interrupting, with your note, for Cast watch (alone: the list; `remove <spell>` takes one off) |
| `/fgui talentplan [level note]` | Your own talent notes per level, said in chat as you reach that level (alone: the plan; the level alone takes it off; `clear`) |
| `/fgui classguide [class]` | A page for your class written for WoW: Forever: what it does, its main abilities, class quests on your way and tips |
| `/fgui wipe` | What went wrong in the last wipe, from what your own frames saw: who fell first and when, many at once, who was still standing, what killed you |
| `/fgui kicks <name> <name> ...` | The order your group takes turns interrupting (empty: everyone, A to Z) |
| `/fgui testgroup` | Group practice: made-up group mates, to see group cooldowns, the interrupt rotation and buff coverage alone |
| `/fgui showcase` | Screenshot mode: every frame with sample data and nothing in the way; again to end |
| `/fgui drops [raid]` | The loot browser: what each boss dropped, with the upgrades for you first |
| `/fgui wish` | Your wishlist: the items you starred in the loot browser, and where each drops |
| `/fgui farm [stop|zones|activities]` | A farming session: time, and gold and item value an hour; again to see it, stop to end it, zones for your best spots, activities for gold an hour by activity |
| `/fgui threat` | Show or hide the threat meter |
| `/fgui stats` | Lifetime stats: time played, quests, kills, deaths, gold, loot, bosses and runs, for this character and all of them; records (best run times, most gold made in an hour, longest streak of days played) and milestones |
| `/fgui gear` | Everyone in your group with their item level, the lowest first, and the group's average |
| `/fgui runs` | Your dungeon and raid runs: times, bosses, wipes, deaths and loot, with the best time for each place |
| `/fgui meter` | Tuck the damage meter drawer away, or bring it out |
| `/fgui meter reset` | Clear the damage meter |
| `/fgui hideonframe <aura>` | Never show that buff or debuff on the unit frames, raid frames or nameplates (again to show it) |
| `/fgui briefing` | What is waiting for you: crafts ready, mail on your other characters, lockouts reset, rested experience, jobs left |
| `/fgui main` | Make this character your main: new characters copy its setup |
| `/fgui skillups` | With a profession window open: the recipes that still give skill points, best first, with what each needs |
| `/fgui crafts <search>` | What all your characters can craft; search their recipes |
| `/fgui reps` | Reputations and currencies on all your characters; click one to pin it |
| `/fgui equipbest` | Put on every upgrade in your bags (higher item level, already bound to you) |
| `/fgui sort` | Sort your bags in the order of your bag sections (again to stop) |
| `/fgui ah` | What in your bags is worth more at the auction house than at a vendor |
| `/fgui ledger` | Where your gold went: repairs, training, auction fees, purchases and income, by day |
| `/fgui craftqueue [add [n]|clear]` | The crafting queue, with the materials still to buy for all of it from their cheapest source; add puts the selected recipe in |
| `/fgui altsell` | What each of your other characters holds that is worth selling at the auction house |
| `/fgui nodevalues` | Gathering by zone: an hour's worth where measured, and what each kind of node gives you |
| `/fgui postpresets` | Your posting presets: how many and how long you post each item, saved with Save as preset on the posting helper |
| `/fgui recipes` | The recipes you know, the ones you can learn now and from which trainer, and recipes the merchants you have seen sell |
| `/fgui nodetimers` | The herb and ore nodes you tapped lately, and when each is likely back, from your own taps |
| `/fgui profprofit` | This month's auction sales by character and profession (or what was gathered), with what the materials cost |
| `/fgui reagentplan` | Which materials to keep on which character: the one whose recipes use them, and who holds them now |
| `/fgui sellwell` | Your crafts that sell well at this auction house: margin, your own sales and the market from your scans |
| `/fgui enchantlist` | Your enchants with what their materials cost, as text to copy for an offer you type yourself |
| `/fgui fishspots` | Where to fish for your skill, and which of your catches there are worth selling |
| `/fgui ahhistory` | Your auction sales and purchases at this auction house as CSV text to copy |
| `/fgui goal save <item> [price]` | Save towards an item: its price (yours, the auction house's or a vendor's) as a goal on the goals panel |
| `/fgui shop guide` | A shopping list from your guide: the items its quests in your log ask for that a vendor sells or the auction house lists |
| `/fgui disenchant` | What in your bags is worth more disenchanted than sold, with an enchanter on the account |
| `/fgui goldweek [gold|off]` | A weekly gold goal, its progress on a gem under the minimap; alone: how far this week |
| `/fgui repair` | What repairs cost now and after one more dungeon run, from what you have paid and your runs |
| `/fgui send <name> layout` | Send your layout (or profile, or theme) to another player who has the add-on |
| `/fgui pack` | Your whole UI (profile, layout, theme, bars, mail rules) in one string to share |
| `/fgui website` | The add-on's website, to copy: every theme, switch and command, and a theme maker |
| `/fgui discord` | The invite to the Discord server, to copy: help, ideas, themes and other players |
| `/fgui home` | Which way home the home key would use |
| `/fgui pet` | A random favorite pet (/fgui mount for a mount) |
| `/fgui backup` | The backups of your settings, made before each update, once a day and before a reset; click one to see how to put it back |
| `/fgui data` | What each part of the add-on keeps, roughly how big, and a tidy-up that asks before it removes anything |
| `/fgui history` | What you changed in this profile, and when; click a change to undo it |
| `/fgui fgrelease start 3600 15` | Start a local release benchmark (seconds, sample interval); stop/report/storage/conflicts subcommands |
| `/fgui blocked` | Anything the game refused to let the add-on do, and where (and which feature) |
| `/fgui errors` | This session's errors: the same one from several places is one line, with its count; point at one for the technical text |
| `/fgui revive <feature>` | Turn back on a feature that stopped itself after three errors this session; alone, which ones have stopped |
| `/fgui stopped` | The parts that switched themselves off in the last seven days, and why |
| `/fgui feedback` | A short feedback form to copy and post on Discord |
| `/fgui issues` | The known issues of this version, each with its way round it |
| `/fgui taint` | The add-on's writes to the game's own tables since login, and its hooks (also `/fgui support taint`) |
| `/fgui recap` | Your last week on every character: gold, time played, levels, raids and dungeons, best loot ("this": this week so far; "played": time played on each character, week by week) |
| `/fgui invword <word>` | The word a whisper must be for an invite (see "Invite by whisper") |
| `/fgui textsize 120` | All the add-on's lettering at that size, in percent (70 to 200; "reset" is as it came) |
| `/fgui uisize 90` | The whole interface at that size, in percent of the game's (50 to 150; "reset" is as it came) |

## Features

Every feature has its own switch in `/fgui`, in the category and section it belongs to (see
Options, below). The list here is grouped a little differently. Point at a switch to read what it does.

**Frames**
- Player, target, target-of-target, focus, pet and party frames, with a live 3D portrait, a 2D
  picture, a class emblem, or no portrait. The class emblem is the add-on's own medallion: the
  class's animated sigil (a loop drawn for each class: swords meeting, a bow drawn and loosed, a
  bolt crackling, the warlock's flickering flame) on a glass disc over a glow that breathes, a ring in your accent color that turns
  slowly (a clean line in the Glass themes, runes in the Fantasy ones), motes of light circling
  it. Reduce motion, or "Animated class emblems" off,
  holds it still.
- Raid frames for up to 40: role tag, leader, raid marker, ready check, range dimming, a debuff
  icon, an outline on players you can dispel, heals on their way, and your own heal-over-time
  effects.
- Click-casting: bind a mouse button, with or without a modifier, to a spell and click any unit
  frame to cast it on that player.
- Player cast bar, cast bars on target and focus, swing timers for main hand, off hand and ranged.
- While you craft, the progress bar in the profession window is in the same style, with the
  profession's own icon; the cast bar shows that icon too.
- Buff and debuff rows, including temporary weapon enchants.
- Nameplates with enemy cast bars and the debuffs you applied, and a yellow "!" beside anything you
  still need for a quest.
- A role HUD: threat for tanks, party health and mana for healers, target health and a combat
  timer for damage dealers.
- A cooldown tracker for abilities you choose, and buff alerts that pop up when a chosen buff is
  on you. When a tracked ability comes off cooldown, its icon pulses in the middle of the screen
  for a moment (place it in move mode).
- A ready check alert: a sound you hear even with the game in another window, the game's icon
  flashing in the taskbar, and a notice saying who asked.
- A consumables bar (off until chosen) that fills itself with the potions, bandages, food and
  drink, flasks, elixirs and scrolls in your bags, one button each, with how many you have. It is
  laid out again between fights.
- Totem timers, and a reminder when a shaman's weapon imbue (or a rogue's poison) is missing or
  about to run out. The reminder fades away outside combat (a switch in Combat keeps it
  showing).
- An aggro warning in groups, and an
  "out of range" note on the swing timer.
- Bars glide to their new value, windows fade in, and a frame flashes on a critical hit or heal.

**Interface**
- Action bars with Blizzard's art removed, shortened keybind text and cooldown numbers.
- A square minimap with zone name, coordinates and clock.
- Quest tracker with usable quest-item buttons, and a quest log window.
- XP and reputation bars; hover them for current, remaining and rested values.
- An info bar with FPS, latency, durability, gold and time.
- A Menu button in place of the game's micro menu, and a raid tools panel when grouped: ready
  check, role check, pull timer, target markers and ground markers. It opens in combat too.
- A damage and healing meter, on clients that share those totals with add-ons (see `/fgui check`).
  It is a drawer that comes out of the side of the chat box; the tab on its edge, or `/fgui meter`,
  tucks it away, and it can open itself for a fight. Views: damage and healing per second, damage
  and healing done, damage taken, absorbs, interrupts, dispels, deaths (click the heading or roll
  the mouse wheel over it; Shift-right-click resets). Right-click goes through this fight, overall
  and earlier fights. Point at a row for that player's abilities. Your own row has a white edge. Under the bars is the threat on
  your target for the three highest in your group. "Damage meter: drawer on the chat box" switched
  off makes it a window of its own instead.
- Loot-roll frames with Need, Greed and Pass and a countdown bar.
- A collector that gathers other add-ons' minimap buttons into one fold-out panel.
- Item level and vendor price in item tooltips, when the game's tooltip doesn't already show them.
- The info bar shows free bag slots, friends and guild members online and unread mail; hovering it
  lists gold on all your characters, the session's gain or loss, and who is online.
- The XP bar's tooltip adds experience per hour, time to level, and kills or quests remaining.
- Class extras under your own frame: a segmented bar for your class's second resource (holy power,
  soul shards, chi, arcane charges, essence), rune cooldowns for death knights, your mana while your
  main bar shows something else (a druid in a form), and a hunter's pet happiness beside the pet
  frame. Only what your class and this game have is shown. Rogues and druids have combo points.

**Windows and tooltips**
- **Item levels when inspecting.** The inspect window shows the item level of each piece the other
  player is wearing and their average, like your own character window. The numbers fill in over a
  second or two as the game sends the gear.
- **Tooltips.** A player's tooltip shows their guild rank. "Item & spell IDs in tooltips" (off until
  chosen) adds the ID number, for writing macros.
- **Character window.** Each worn piece shows how damaged it is (top left of its slot, only once it
  has taken damage), and your average item level is written above the head slot.
- **Gear set buttons.** A row under the character window with a button for each set saved in the
  game's equipment manager. One click puts a set on (not in combat). The set you are wearing is
  underlined; a set with pieces you no longer have is gray, and its tooltip says how many.
- **Every tooltip matches.** The side-by-side comparison tooltips, and the one that opens when you
  click an item link in chat, are covered along with the main tooltip.
- **Drag the game's windows.** The character window, spellbook, vendor, mailbox, trainer and the
  game's other windows can be dragged by any empty part of them (the title bar is easiest), and each
  opens where you left it. "Reset window positions" in Layout and profiles, or `/fgui windows reset`,
  puts them all back. A protected window cannot be moved during combat. Left to the game: the world
  map, the small question boxes, the loot window and the game menu.
- The group finder window is restyled like the other windows.
- Blizzard's windows, dropdown menus, tooltips and spellbook restyled to match. The character
  window gets flat equipment slots with quality-colored rims and item levels.

**Arranging the screen**
- **Undo.** While you are moving panels a bar at the top has an Undo button; Ctrl+Z and `/fgui undo`
  do the same. It puts back the last move, nudge, resize, Center, Reset or role layout, thirty steps
  deep. A run of nudges, or one drag of a size slider, counts as one step.
- **Panels snap to each other.** A panel you drag lines up with the edges of nearby panels as well as
  with the grid. Hold Shift to place it freely. ("Panels snap to each other" in `/fgui`.)
- **When each panel shows.** In move mode, right-click a panel and click the "Show:" button to step
  through: always, only in combat, only out of combat, only with a target. An ordinary panel is
  really hidden. A unit frame cannot be hidden by an add-on during combat, so it is made see-through
  instead (it can still be clicked where it was). While you are moving panels everything shows.
- **Info bar pieces.** Right-click the info bar, or press "Info bar pieces" in Layout and profiles, for a
  list of tick boxes: role, frame rate, latency, durability, gold, free bag slots, friends, guild,
  mail, clock. The bar shrinks to fit what is left.
- Action bars that fade when not in use (per bar: right-click its handle in move mode), a combat
  focus that dims the quest tracker and info bar during fights, and tooltips that follow the mouse.
- Nameplate width and height sliders in Layout and profiles (where the game allows its nameplates to be sized).
- **Search all options.** The box at the top of the options window finds a setting on any tab, by
  a word from its label or, for the Features switches, from its description. Choosing a result opens
  its tab, scrolls to it and rings it for a moment.
- **Action bar text.** Two switches in `/fgui`: the key text on each button, and macro names.

**Frames and combat**
- **Focus's target.** A small frame for whatever your focus is targeting, under the focus frame. It
  shows only while your focus has a target, and moves like any panel.
- Boss frames: up to five, down the right side, shown during boss fights. Click one to target it.
- **Combat timer.** A small movable timer counting how long the fight has lasted, for any role. The
  final time stays up for a few seconds afterwards. Off until chosen, in `/fgui`.
- Our own breath and fatigue bar in place of the game's.
- **A ring round the mouse pointer,** in the accent color, to find it in a fight. Off until chosen.
- **A quieter red error line.** Drops the lines that repeat constantly in a fight (not enough mana,
  not ready yet, out of range, wrong facing, no target) and keeps everything else. Off until chosen.

**Quests, map and minimap**
- **Quest sounds.** A chime when one of a quest's objectives is finished, and the quest-complete
  sound when the whole quest is ready to hand in. Nothing plays for a quest you have just accepted.
- **Rare spawn alert.** Told once, with a sound, when the game marks a rare creature, treasure or
  event on your minimap. `/fgui check` says whether your client marks them at all.
- **Clock.** Two switches: 12-hour, and server time. They apply to the info bar and the minimap.
- Coordinates on the world map: where you are and where the mouse is pointing, bottom left of the map.
- A minimap button with the add-on's icon: left-click opens the options, right-click starts moving
  panels, and it can be dragged along the minimap.

**Chat**
- **Class-colored names in chat.** Switches on the game's own setting for it, and puts the game's
  setting back if you turn the switch off.
- **Your name in chat.** When someone else says your character's name in say, yell, party, raid,
  guild or a channel, the name is picked out in a bright color. A second switch plays the whisper
  sound as well. Whispers and your own messages are left alone, and so is any text inside a link.

**Vendors, trainers and mail**
- **At vendors and trainers.** Alt-click a vendor's item to buy a full stack (or as many as you can
  afford). Trainers get a "Learn all" button that buys every skill you can learn and afford.
- **Keep and sell lists.** "Sell junk" goes by color: gray is sold. Two lists correct it: *Always
  sell* (sold whatever its color) and *Never sell* (kept even if gray). In the bag window, Alt-click
  an item and use the two buttons at the bottom; a gold or green line along the bottom of the slot
  marks a listed item, and its tooltip says so. Without the bag window: `/fgui sell` or `/fgui keep`,
  a space, then shift-click the item. `/fgui sell list` shows both lists. The lists are shared by
  all your characters. Nothing without a vendor price is ever sold.
- **A coin on junk.** In the bag window, a small coin marks everything "Sell junk" would sell: gray
  items and your always-sell list, less your never-sell list.
- **Mail to your other characters.** While you are writing a letter, your other characters are listed
  beside the mail window. Click one to address the letter to it. ("Mail: list my other characters".)
- A "BoE" tag on gear in your bags that binds when equipped and is not bound to you yet.

**Notifications and time away**
- Notifications for an item you looted (uncommon or better), a new level, new mail, whispers, bags
  that are almost full and gear that needs repair.
- **Update notice.** If someone in your guild or group runs a newer version, you are told once. Only
  the version number is exchanged, and nothing during combat. ("Tell me when an update is out" in
  `/fgui`.)
- The data other add-ons publish through LibDataBroker, shown in a strip under the info bar.
- The AFK screen can start when the game marks you away, or after an idle time you set (Combat).
- Keybind mode, an AFK screen (the interface fades and the camera drifts while you are away, with
  a panel of the session's statistics and your time played), and a screenshot each time you level up.

**Off until you choose them**
- **Off until you choose them** (each acts for you, and no preset changes them):
  - *Follow the reputation I earn*: the reputation bar switches to the faction you last gained with.
  - *Repair from guild funds first*: auto-repair uses your guild allowance when it covers the bill.
  - *Pick the only choice when talking*: a character with exactly one thing to say and no quests.
    Never inside a dungeon or raid; hold Shift to choose for yourself.
- Helpers, each its own switch in `/fgui` and each off until you choose it. Presets never
  change them.
  - **Accept invites from friends & guild.** Invitations from anyone else are left for you.
  - **Faster auto-loot.** With auto-loot in effect, takes everything from a corpse at once.
  - **Type DELETE for me.** Fills in the word when you destroy a good item. You still confirm.
  - **Skip cutscenes I have seen.** One plays the first time and is skipped after. Hold Ctrl as it
    starts to watch it again.
  - **Stand up when an action needs it**, and **Dismount when an action needs it.** When something
    fails because you are sitting or mounted, that is put right and the next press works. Never
    off a mount in the air or on a flight path.
  - **Accept resurrections.** One cast by someone who is in a fight is left for you to time.
  - **Accept summons.** After five seconds, with a line in chat saying who and where; decline it
    in that time to stay. Hold Shift as either offer arrives to answer it yourself.
  - **Gear sets follow my talent set.** Each talent set remembers the gear set you last put on in
    it; switch talent sets and that gear set goes on.
  - **Invite by whisper.** A friend or guildmate who whispers "inv" is invited (`/fgui invword`
    changes the word; "from anyone" widens it).
  - **Decline duels.** Turned down for you, with a line in chat saying who asked.
  - **Confirm bind-on-pickup loot when alone.** In a group it stays a question.
  - **Accept role checks.** Your role is confirmed as you last set it.
  - **Greed on green items.** Rolls Greed for you on uncommon items. Blue or better, anything
    that binds when picked up, and gear better than what you wear are left for you.
- **Game settings**, a section of `/fgui`: maximum camera distance, mute the error
  voice, sound when tabbed out, best-quality screenshots, auto loot, loot window at the mouse,
  auto self-cast, nameplates from further away (41 yards), stacking nameplates, a camera that stays
  where you turn it, clear weather, a lower frame rate when tabbed out (30), no tutorial pop-ups,
  profanity filter off, mute the music, mute ambient sounds, no gray screen when dead and less
  screen glow. Each is one of the game's own settings; switching it off puts back what it was
  (unless you have changed it yourself since). None is changed during a fight, and the presets
  never touch them.
**Bags and bank**
- One window for all bags, and one for the bank: categories or grid, search, sort, item-quality
  borders, item level on gear, a row of bag slots, shift-click to split a stack.
- A green arrow marks gear in your bags with a higher item level than what you are wearing in
  that slot. It compares item level only, so treat it as "worth a look".
- Alt-click an item to put it in a category of your own. New items carry a small mark until you
  hover them. A "Sell junk" button appears while a vendor is open.
- Bank tabs can be bought and filled from the bank window.
- Storage: the bags, bank and guild bank of every character, viewable from anywhere, and item
  counts in tooltips ("12 in bags, 40 in bank, 5 on an alt").

**Helpers**
- Sell gray items and repair automatically at vendors.
- At the mailbox: Collect gold, and Open all on clients that don't have their own.
- Optional automatic quest accept and turn-in (hold Shift to skip; it never picks a reward).
- Clickable web links in chat, and a Copy button on each chat tab. The last lines of every
  chat tab come back, dimmed, after a reload or a relog within half an hour (it has its own
  switch; the combat log is not kept).
- Chat bubbles in the same style, with the speaker's name in their class color. Inside dungeons
  and raids the game locks bubbles away from add-ons, so there they keep Blizzard's look.

**Added in 10.0** (each has its own switch; `/fgui help` lists the commands)
- Combat: a missing buff reminder, focus cast alert, execute line, loss-of-control alert, key bindings
  for your best healing potion and your best food, a boss and dungeon timer, a queue alert, automatic
  combat logging, a buff filter, screenshots on boss kills.
- Groups: your own notes on players, recent group mates, a roll tracker, raid frames ordered by
  group, role or name, who is missing, raid lockouts for every character, join and leave notices, a
  Reset instances button.
- Map and travel: waypoints with an arrow, a travel bar, a mount key, a flight timer that learns each
  route, fishing mode, a smaller world map, your group on the map in class colors, the tracking menu
  on a right-click of the minimap, and who pinged it.
- Bags and gold: a restock list, gold history, a shopping list for the selected recipe, a "Set" mark
  on gear set items (never sold), an open-all button, a trade log, a Deposit button in the bank,
  auction prices in tooltips (kept for each realm and faction), a Scan prices button on the auction
  house, Sell now / Hold / Vendor it hints in tooltips and on the bag window, a loot log.
- Chat: keyword alerts, repeated lines hidden, Alt-click a name to invite, a whisper window, a Loot
  and a Whispers tab made for you, /rl /rc /tt, guild and friend notices, the friends list in class
  colors.
- Characters and tools: more about each character in `/fgui alts`, talent set buttons, missing
  enchants, more info bar pieces, a notepad, a to-do list, a calculator, fonts and bar textures from
  other add-ons (LibSharedMedia), muted sounds, lower graphics in raids, add-on memory, the talking
  head hidden or moved.

**Action bars, bar by bar**
- Frames and bars › Action bars in `/fgui` lists every action bar, with the stance and pet bars. Each has its own:
  size; opacity; rule for when it shows (always, when pointed at, in combat, out of combat, with a
  target, never); key text; and macro names. These apply as you change them.
- Rows, buttons shown, button size, spacing and direction are set there too. They belong to the
  game's Edit Mode, so "Apply to the bar" writes them into the Edit Mode layout you are using, and
  the game lays the bar out. This needs a layout of your own: the game's two presets cannot be
  changed (Esc, Edit Mode, Layout, New Layout makes one).
- A bar that is not showing is see-through; its buttons can still be pressed where they were.

**Added in 13.0**
- **Quest guides**: follow a route one step at a time, with a panel for the step you are on and an
  arrow that points the way. Write or paste a guide, or record one as you play. The Guide tab in
  `/fgui` holds the switch and the buttons; three keys in the game's Key Bindings go to the next
  step, skip a step and plan again.
- **The route planner**: Plan my route works out which quests to take for your level, in what
  order, and when to fly, train or hand in, and plans again as you play. It finds quests through
  Questie when Questie is loaded; without it, it plans the quests in your log. Stops on the way
  (trainers, vendors, mail, riding, herbs and ore), the best reward at a hand-in, a tidy quest log,
  the route on the world map, the time you can play, and Speed, Safety and Story sliders.
- **The planner window** (`/fgui plan`, or Planner on the guide panel): every setting for what it
  plans, a short tour of how it works, and **Keep my route**, which leaves your route as it is until
  you ask for a new one.
- **Plan with a friend** for one route that suits you both, and **Share plan** for a plan code to
  read on the website's plan page.
- **Ways to make gold** (Ctrl-click the minimap button, or `/fgui guide gold`): ideas for this
  character from selling, farming, gathering, crafting and the auction house, ranked by the Gold,
  Ease and Safety sliders, with a goal to save for. **Go** plans the trip and puts it on the guide
  panel.
- Fixed: quests that WoW: Forever numbers differently from Questie are matched to your quest log.

**Added in 12.4**
- **Scan prices** on the auction house: the whole auction house in one click, about every 15
  minutes, read in small pieces and paused in a fight. Prices are kept for each realm and faction.
- **Sell now / Hold / Vendor it** in item tooltips, and as a coloured square on the bag window.
  Vendor it is for common and uncommon items only; bound items get no hint.
- (12.4.1) Another add-on's full scan (such as Auctionator's) is read for your prices too, and the
  Scan prices button counts down from it. Where there is no price of your own, the tooltip shows
  Auctionator's or TSM's, with its name; those are never kept and give only Vendor it.

**Added in 12.1**
- Accessibility as a category of its own: color vision for each kind, captions for sounds, read
  aloud, readable and dyslexia-friendly lettering, safe flashing, calm mode, bigger controls,
  keyboard moving through the settings, a target outline, and sharing it all as one line.

**Added in 12.0**
- A new settings window: categories down the left with their sections, Home, a search that says
  where each setting lives, Simple / All options, Undo last change, Reset a category, NEW tags,
  sample frames, and a window you can resize.
- A new setup in four steps, with a way to keep the game's own frames and only restyle them.
- Accessibility in one place, with dots for item quality and a fantasy high-contrast theme.

**Added in 11.18**
- Report a problem also gives the Discord invite, to attach the saved report in #bug-reports.
- The add-on's own action bars do far less work while you stand still.

**Added in 11.17**
- An upgrade notice when you loot something better, with a button to put it on (it waits until a fight is over).
- Milestones for kills, quests, bosses and runs; `/fgui stats` lists them by character, with the day.
- Records: the most gold made in an hour (gold from the mail or a trade is not counted) and the longest streak of days played in a row, beside the best run times.
- A boss's abilities from the game's dungeon journal, one line each, when you target or pull it.
- `/fgui website` and `/fgui discord` give the website and the Discord invite to copy. The Discord
  button at the foot of the settings window does the same.

**Added in 11.16**
- Loot rolls: the button to press lights up, with the reason beside the item. Nothing is rolled for you.
- `/fgui gear`: everyone in your group by item level, lowest first. `/fgui stats`: lifetime totals.
- Nameplates have the add-on's own health bar, and the level in its difficulty color beside the name.

**Added in 11.15**
- A wishlist: star items in `/fgui drops`, see them with `/fgui wish`, and get a notice when one drops or its boss is your target.
- Nameplates mark the mobs you still need for a quest, with how many are left.
- Starcut windows and tooltips: their corners cut away, with a fine rim.

**Added in 11.14**
- Gem-cut action buttons and bag slots, and a diamond minimap.
- In a group, a panel says whose upgrade a boss's drop is (between players who use Fantasy Glass UI).
- A run log: `/fgui runs` lists every dungeon and raid run, with best times.
- `/fgui farm zones` lists your best farming spots. Goals for gold on all characters, a level and a mount.

**Added in 11.13**
- `/fgui showcase` (or `/fgui screenshot`): every frame with sample data, ready for a picture.
- `/fgui drops`: what each boss dropped while you were there, upgrades first.
- A threat panel in groups (`/fgui threat` hides or shows it).
- Farming sessions: `/fgui farm` starts one, shows what it makes an hour, and `/fgui farm stop` ends it.
- Equipment sets: the set you wear is named over your player frame; `/fgui set <name>` puts one on.

**Added in 11.12**
- Starcut unit frames: bars cut to points and a diamond portrait. Frame style: Classic brings the box back.

**Added in 11.11**
- **Celestial themes** take the place of Runic: a third family of 38, night-sky panels with a fine
  starfield, a faint nebula in the accent color, constellations and star points. A Runic theme in use
  becomes the Celestial theme made from it, with the same accent.

**Added in 11.9**
- Art for the third family for emblems, the minimap and the action bars; **theme previews** in Look and themes;
  `/fgui check new` reports on every feature added since 11.6.

**Added in 11.8**
- A third family of 38 themes (Runic; replaced by Celestial in 11.11).
- Korean and Chinese names in the language list no longer show as boxes.

**Added in 11.7**
- **Am I ready?** (`/fgui ready me`): food, flask, weapon, repairs, reagents, bag space, talents and
  gear before a raid.
- **Boss notes** (`/fgui bossnote`, `list`, `send`): open on target, fight start or a pull timer;
  the leader can send theirs to the group.
- **Death recap** (`/fgui death`), a **home key** (Key Bindings, AddOns; `/fgui home`), and an
  **auction house helper** ("Lowest -1c", "Worth selling", `/fgui ah`).
- **Backups** before each update and daily (`/fgui backup`, `/fgui backup restore daily|update`), and
  **changes to this profile** with undo (`/fgui history`).
- **Whole-UI packs** (`/fgui pack`, Layout and profiles › Profiles), **role templates** (Layout and profiles › Profiles), "Coming from
  another UI?" in the setup, `/fgui perf fight` and `/fgui perf load`.

**Added in 11.6**
- **Group practice** (`/fgui testgroup`, Tools or the Tools menu): five made-up group mates
  for five minutes, to see and place the group cooldowns, the interrupt rotation and buff coverage
  alone. They take turns to interrupt; on your turn use your own. Nothing is sent to anyone.
- **Arena enemy frames** (off): up to five, in place of the game's. Left-click
  targets, right-click sets focus.
- **Enemy cooldowns** (a switch in `/fgui`): in arenas and battlegrounds, an enemy
  player's PvP trinket, interrupt and dispel, beside the arena frames and under your target and
  focus frames, counting down once used.
- **Upgrade arrows** on loot rolls, quest rewards and the game's bags, and "Upgrade: +N item level"
  on item tooltips. **Equip best** (`/fgui equipbest`, or the button on the bags) puts on every
  upgrade already bound to you.
- **New characters** get their own copy of your main's setup, fitted to their class. `/fgui main`
  or Layout and profiles › Profiles chooses your main (otherwise the character you played last).
- The execute line shows only on enemies; the translations are a third folder, loaded only when
  needed.

**Added in 11.5**
- **Interrupt rotation** (off): who is next to interrupt, and a
  warning (on screen, and aloud with spoken alerts) when it is you. `/fgui kicks <name> <name>` sets
  the order; the group leader's order is shared with everyone who has the add-on.
- **Class resource designer** (Frames and bars, Class resource; switch "Class resource you
  design" in `/fgui`): dots, one bar or a number, with width, height, gap and number size.
- **Professions** (`/fgui crafts`, `/fgui crafts <search>`): every character's recipes, noted when a
  profession window is open; item tooltips say "Made by" (switch in `/fgui`).
- **Key binding sheet** (`/fgui keys`, or a key in Key Bindings, AddOns: shown while held).
- **Buff coverage** (in `/fgui`, off): a mark on raid and party frames of anyone missing the buff
  you can give. Checked out of fights.
- **A layout for each screen size** (Layout and profiles, Share layout, third switch).
- **Quiet mode** (`/fgui quiet`, Tools, or a key): no chat, names over heads or info bar,
  then everything back as it was (names come back even after a reload).
- **Simplified Chinese** (简体中文) as a language for the add-on's labels; every language now covers
  the whole options window.
- The Features tab has 11 sections instead of 18.

**Added in 11.4**
- **Sort bags** (`/fgui sort`, Tools or menu, or a key binding): your bags in the order of
  your bag sections - your own rules, the ready-made sections switched on, then gear, consumables,
  quest items, trade goods, the rest and junk - best quality first inside each. One move at a time,
  never in a fight; special bags and the reagent bag are left alone. Again to stop.
- **Reputations and currencies** (`/fgui reps`): each character's are noted as you play it. Click a
  line to pin it, and it is listed first for every character.
- **Mount and pet buttons** (in `/fgui`, off): a random favorite mount and pet, as two movable
  buttons and as key bindings (Key Bindings, AddOns).
- **Send a talent build** (`/fgui talents send <player> <build>`): kept with their builds, for their
  class only, and never learned until they choose it.
- **Goals panel:** goals of your own (`/fgui goal add 50 Kill raptors`, click to count up,
  right-click to count down, `/fgui goal + 1 5` to add five) and achievements
  (`/fgui goal ach <name or number>`) where the game client has them.
  Point at a level or profession goal to see which of your characters is closest to it.

**Added in 11.3**
- **Group cooldowns** (off): a panel listing who in your group has
  a battle resurrection, an interrupt, a big defensive or a raid cooldown, and whether it is ready
  or how long until it is. Group members with Fantasy Glass UI tell each other whenever they use one.
- **Send your setup** (`/fgui send <name> layout|profile|theme`, or Layout and profiles › Profiles): it goes
  straight to the other player and opens in their preview, where they choose whether to take it.
  "Accept setups other players send me" (a switch in `/fgui`) turns receiving off.
- **Totem bar** (Shamans, on): left-click drops the totem chosen for each element, right-click
  takes it away, the mouse wheel chooses another out of a fight.
- **Aura designer** (Frames and bars, Auras): what shows on the target, focus and player frames
  and where; heals over time, debuff icon and cleanse highlight on raid frames; all or only your
  debuffs on nameplates. "Hidden on frames" (Tools, `/fgui hideonframe <name>`) keeps an aura
  off every frame.

**Added in 11.2**
- **Your rules in Tools:** bag rules, mail rules, checklist jobs and talent builds have an
  editor under "Your lists". Choose the kind with the button above the box (click for the next,
  right-click to step back), type, and Add. ^ moves a bag rule up; Use learns a talent build.
- **Tools on the Menu button**: "Tools" in the Menu button's list opens a small panel with a button
  for every tool window, so they open without going to the options (`/fgui toolmenu` too).
- **Pull and break timers** (`/fgui pull 10`, `/fgui break 5`, or Tools): a big countdown for
  everyone in the group who has the add-on. A pull also starts the game's own countdown. Group
  leaders and assistants.
- **Battleground helper** (in `/fgui`, on): while you wait, how long you have waited and the
  game's estimate; with an invitation, how long it has left; inside, a countdown to the start.
  `/fgui bgscore` shows the score.
- **Raid composition** (`/fgui comp`): your group's tanks, healers and damage, its classes, and who
  covers each group buff, dispel and battle resurrection (or that nobody does).
- **Bag rules** (a switch in `/fgui`): ready-made sections you switch on one by one:
  Upgrades, Gear sets, Bind on equip, materials by kind (Cloth, Leather, Ore and stone, Herbs,
  Cooking ingredients, Elemental, Enchanting materials, Gems), potions, food, scrolls and bandages
  apart, and Recipes. Your own rules (Tools, or `/fgui bagrules add ilvl 50 = Upgrades`) come
  first: by item level, bind on equip, gear set, quality, kind of item or name, in the order you set.
- **Mail rules** (a switch in `/fgui`): a switch for each material (cloth, leather, ore and
  stone, herbs, cooking ingredients, elemental, enchanting materials, gems, potions and food), and a
  box beside each for the character it goes to. "Send by my rules" above the mail window sends it
  all, one character at a time, twelve items to a letter. Your own rules (Tools, or
  `/fgui mailrules add Mytailor cloth`) are sent too. Soulbound items are never sent.
- **Events and holidays** (`/fgui events`): what the game's calendar has on now and in the next two
  weeks. A holiday that is on is added to your checklist, and taken off when it ends.
- **Talent builds** (`/fgui talents`): keep your talents under a name, as the game's own loadout code.
  A click puts a build in the talent window's Import box; press Import and it joins your loadouts.
- **Preview a shared string** (Tools, `/fgui sharepreview`): paste a profile, layout or theme
  string and see where its panels go and its colors before taking it.
- **Hide the game's raid manager** (off): the panel that slides
  out from the left edge in a group. The Raid tools panel has ready checks, markers and role polls;
  leaving a group is in the game menu or on your portrait.
- **Pixel-perfect scale** and **a round minimap** (in `/fgui`, both off until you choose them).

**Added in 11.1**
- **Choose which of the add-on's own bars you use**: "Use this bar" in Frames and bars. A bar
  that is off is hidden altogether; its keys still press its buttons.
- **Nameplate designer** (Frames and bars, Nameplates): width and height, name size or no
  names, where the health text sits and its size, cast bar height and text size, debuff icon size
  and how many show, threat colors, and the mark on your target's plate.
- **Raid frame designer** (Frames and bars, Raid frames): size, space between frames, players
  in each column, down or across, order (group, role, name), and name and status text sizes. Where
  the game's own raid frames are used (clients that hide buffs from add-ons in a fight), their size
  is in the game's Edit Mode; here are their lettering and the game's raid frame settings (power
  bars, class colors, pets, only debuffs you can remove, aggro highlight, health text).
- **Checklist** (`/fgui checklist`, or Tools): your own daily and weekly jobs, ticked per
  character and cleared by themselves at the game's resets, with this character's lockouts,
  once-a-day crafts that are ready, and how far your other characters have got.
  `/fgui checklist add daily <job>`, `/fgui checklist add weekly <job>`.

**Added in 11.0**
- **Fantasy Glass action bars** (in `/fgui`, off until chosen; a `/reload` either way): eight bars
  of real action buttons made by the add-on, in place of the game's. Each has its own number of
  buttons (1 to 12), rows, button size, spacing and direction, set at once on the Bars and frames
  tab without the game's Edit Mode. Bar 1 changes page with your stance, form, stealth, a vehicle or
  a possess, as the game's main bar does. Your key bindings press them (Action Button 1-12 press
  bar 1, Bottom Left Action Bar presses bar 2, and so on), keybind mode binds them, and they hide
  in pet battles and vehicles. Everything else a bar has (when it shows, size, opacity, key text,
  macro names, moving it with `/fgui move`) works on them too. The stance and pet bars stay the
  game's.
- **Frame designer**: in Frames and bars, below the bars, each unit frame (player, target,
  target's target, focus, focus's target, pet) has its own width, height, power bar height (0
  hides it), text size, portrait side (left, right or none), and where its name and health text
  sit (left, middle, right, or hidden). Changes show at once; a size waits until a fight is over.
- **Layout gallery**: `/fgui gallery` (or Layout and profiles, or Tools) shows six whole screen
  setups - Classic, Healer raid, Tank, Wide screen, Minimal and Streamer - each drawn as a small
  picture of the screen. One click puts it in place; `/fgui undo` takes it back.
- **Custom alerts** (Combat): when your health, your target's health or your mana is below a
  number, a buff is missing or on you, an ability is ready, your target is casting, you are in
  combat, your bags are nearly full or your gear is worn: show a line, play a sound, and say it.
  While the game hides a value from add-ons (health and buffs in a fight, on this client), an
  alert that needs it keeps what it last knew rather than guessing.
- **Spoken alerts** (in `/fgui`, off until chosen): the game's own text-to-speech voice reads out
  ready checks, whispers (with who sent them), missing buffs, loss of control and your custom
  alerts. Choose which in Combat. `/fgui speak` tries the voice.
- **Live self-test**: `/fgui selftest` works through the add-on in the real game (every options tab,
  every window, the preview, move mode, What's this?, the gallery, the bars, the alerts) and lists
  what passed and what did not, with the error. Not during a fight.
- **Route editor** for quest guides: the steps in order, to move up or
  down, change, delete or add after; Here writes a step for where you stand. While you follow a
  guide its next steps are numbered on the world map.
- **API for other add-ons**: `FantasyGlassUI_API` lets other add-ons add info bar pieces, themes,
  commands, Tools windows, guide answers and movable panels, and dress their windows in this
  add-on's look. `API.md` in the add-on's folder describes it.

**Added in 10.8**
- **Session card**: `/fgui session` (or Session in Tools) shows time this session, XP an
  hour, gold, items looted, quests, kills and deaths, with your last session on this character.
- **Cooldown timeline** (off until chosen): the abilities on your cooldown tracker list slide along
  one slim bar towards ready, the last seconds stretched out. In a fight the game may hide
  cooldowns from add-ons; those wait at the right end with the game's own sweep.
- **Quest rewards on the tracker**: each quest's experience and money beside its name, in gold once
  it is ready to turn in.
- **Ready-check report**: when a ready check starts (outside a fight), who is missing food, a flask
  or elixir, or a class buff someone in the group can give. `/fgui ready` any time.
- **Rare spawn memory**: where the rare alert saw each rare or treasure, marked on the world map.
  Only what you have found yourself. `/fgui rares` lists them; click one for a waypoint.
- **Theme by place**: in Look and themes › Theme by place.
- **Combat text in your lettering** (off until chosen): the floating combat numbers use the
  add-on's lettering; a change shows after a relog.
- **Crafting queue**: `/fgui queue` adds the recipe selected in your profession window (`/fgui
  queue 5` for five); `/fgui queue list` shows the queue: click a line to make it, right-click to
  remove, and one shopping list for the whole queue.
- **Goals panel**: reputations and items you are working towards, with a bar each:
  `/fgui goal rep <name>`, `/fgui goal` + a shift-clicked item + a number, `/fgui goal remove 2`.
- **Login splash** (off until chosen): the add-on's emblem, your character and your zone for a
  moment as you log in. The loading screen itself belongs to the game; add-ons cannot draw on it.

**Added in 10.9**
- **Tour**: once, after the setup, a few cards point at the main parts of the interface: your
  frames, the info bar, the minimap and Add-ons button, the quest tracker, chat, the options, the
  guide and What's this. `/fgui tour` (or Tour in Tools) plays it again.
- **What's this?**: `/fgui whatsthis` (or its key binding) covers every panel of this add-on on
  screen with its name. Point at one to see which feature made it and what it does; click it to go
  to that feature's switch, right-click to switch it off. Esc finishes.
- **Where to level**: `/fgui level` lists the zones that suit your level, from the game's own map
  information, so the new zones are there too. Green: your level now; yellow: next; gray: nearly
  done. Click one to open it on the world map.
- **Profession cooldowns**: each character's once-a-day crafts are remembered whenever a profession
  window is open, with a notice when one is ready again. `/fgui profcd` lists them for all your
  characters.
- **Performance**: `/fgui perf` measures for 20 seconds (or `/fgui perf 60`) how much time each part
  of the add-on takes, then lists them heaviest first with the add-on's memory. Click a line to go
  to that feature's switch.
- **Languages**: Italian, Portuguese, Russian and Korean, besides German, French and Spanish.

**Quest guides, the route planner and ways to make gold** (13.0): see "Added in 13.0" above.

## Options

`/fgui` lists its categories down the left: **Home**, **Look and themes**, **Frames and bars**,
**Combat**, **Groups and raids**, **Bags and items**, **Quests and map**, **Chat and people**,
**Done for you**, **Layout and profiles** and **Tools**. The category that is open lists its
sections under it; choosing one shows it on the right. Every setting there has a line of its own,
with what it does under its name and its switch or slider at the end, and "after /reload" where it
needs one. Point at a line for the whole story. Sections with switches have an **All / On / Off**
filter at the right of their title. Under the lines come the larger pieces that go with them, each
on a card of its own: the theme grid, the frame and bar designers, the cooldown list, your lists
and rules, and so on.

- **Home**: a greeting with the theme and frame style you wear, the quick switches as cards with
  the three presets beside them (Standard, Everything, Minimal: click twice), what is new in this
  version, and *Ask the guide* - type a question in plain words ("how do I make the bars bigger")
  and it names the feature or command, with a Show me button that takes you to it - with a few
  switches suggested for your class under it.
- **Search every option**, in the header: it finds any setting, says where it lives
  ("Auto-repair · Bags and items › Vendors"), and Enter goes to the first one. The header also has
  the Language button and names the profile you are changing; click that for Layout and profiles ›
  Profiles.
- **Simple / All options**, at the top of the list on the left: Simple shows the settings most
  players look for (it starts that way for a new player); All options shows every one. The search
  always finds them all.
- **Undo last change**, in the footer, takes back what you changed, one step at a time; point at it
  to see your last few changes. **Reset <category> to how it came**, in the footer too, puts the open
  category's switches and sliders back (click twice; your lists, rules, designs and positions are
  kept). Frames and bars has **Show sample frames**.
- **Themes**: click a theme to preview it beside the grid, and **Use this theme** to wear it.
- Drag the window's bottom right corner to make it bigger (it starts at its smallest, so nothing in
  it is cut off); the pages and the theme grid follow its width.
- **Look and themes**: themes, accent and lettering (and fonts and bar textures from other
  add-ons), your own theme from three colors, theme by place, class colors, the game's windows,
  sounds and notifications, the AFK screen and screenshots, and Accessibility.
- **Frames and bars**: your frames (frame style, portrait, sizes and a designer for each frame,
  auras, class resource), party, boss and arena, raid frames (with click casting), numbers on
  frames, the action bars (each with its own size, opacity, when it shows, rows, buttons and
  spacing), and nameplates.
- **Combat**: cooldowns, alerts and warnings (custom and spoken alerts, buff alerts and reminders),
  timers, damage and threat, and against other players.
- **Layout and profiles**: move panels, preview, share layout, role layout, the layout gallery and a
  scale slider for every panel; and profiles: create, switch, copy and share them, role
  templates, what new characters copy, backups and changes to the profile.
- **Tools**: a button for every window that otherwise needs a command, and things to do once.

## Themes

Thirty-eight glass themes (Smoke, Frost, Midnight, Aurora, Rose, Emerald, Ocean, Sunset, Crimson,
Orchid, Gilded, Glacier, Amethyst, Lagoon, Honey, Storm, Coral, Jade, Nebula, Sapphire, Ruby, Topaz, Pearl, Obsidian, Mint, Lavender, Copper,
Deep sea, Cherry blossom, Lime, Indigo, Steel blue, Mocha, Void, Graphite, Noir, High
contrast, and one tinted with your class color) and thirty-nine fantasy themes with rims, grain and
ornament (Warm, Dark, Cold, Forest, Blood, Arcane, Sand, Forge, Royal, Abyss, Fel, Bone, Onyx, High contrast,
Dragonfire, Moonlit, Verdigris, Autumn, Twilight, Plague, Steel, Sunwell, Rosewood, Frostfire, Emerald
Dream, Shadow, Titan, Lightforged, Nether, Tundra, Jungle, Molten, Tidal, Wine, Ashen, Oak,
Stormcaller, Starlight, and one in your class color), and thirty-eight celestial themes, night skies
with a fine starfield, constellations and star points (Polaris, Eclipse, Blue Hour, Zenith, Desert Sky, Moonlight, Blood Moon, Aurora, Winter Sky, Comet, Starstorm, Solstice, Void, Moonlit Grove, Tides, Harvest Moon, Clear Night, Dawn, Dusk, Starlight, Red Planet, Gilded Sky, Silver Mist, Evening Star, Honey Moon, Opaline, Deep Space, Fel Sky, Ashen Sky, Pearl Moon, Spirit Lights, Arcane Sky, Crimson Nebula, Sapphire Night, Emerald Night, Crystal Sky, Astrolabe, and one in your class color). Noir and Onyx are black and red. There are thirty-one accent colors. Picking a theme also
picks a matching accent, which you can change afterwards.

Lettering is a separate choice, with thirty-six styles (two of them, Readable and Dyslexia-friendly, made to be read easily). Plain: Modern, Clean, Sharp, Squared, Tech,
Rounded, Condensed, Terminal, Slab, Narrow, Future, Soft, Military, Circuit, Blocky, Heavy titles,
Arcade. With character: Fantasy titles, Scholar, Manuscript, Storybook, Calligraphy, Celtic, Gothic,
Engraved, Poster, Imperial, Chronicle, Roman, Medieval, Illuminated, Warband, Knightly. And the game's own fonts. You can also
make your own theme in Look and themes, as a glass, fantasy or celestial theme, and share it as a text
string with Export and Import. Look and themes › Themes lists themes under four headings: Glass, Fantasy,
Celestial and Your themes, every one with its own button; so do the theme and lettering grids in the
setup. Frames and bars › Action bars has a switch for a framed panel behind the action bars (off by default). Theme, accent and lettering
change on the spot; switching between the glass, fantasy and celestial families finishes after a `/reload`.
Glass panels have rounded corners on clients that support it.

## If something goes wrong

Type `/fgui safe`, then `/reload`. The interface comes back with every feature left unstarted, and a banner at the top
says so. The options, the setup and every `/fgui` command still work, so you can switch off whatever
was causing trouble. Then press **Leave safe mode** on the banner, or type `/fgui safe` again and `/reload`. Safe
mode stays on through reloads and relogging until you leave it.

## Good to know

- **Using items from the bag window in combat.** The game only lets add-ons use an item through a
  special secure button. By default the bag window has one such button that follows the mouse, and
  it cannot be moved during a fight: so in combat, right-clicking an item with a "Use:" effect only
  prints a reminder. Keep potions and the like on an action bar.
  There is an option that removes this limit: **"Bags: use items in combat"** in Bags and
  items › Bags and bank. It gives every slot its own secure button. The price is that the bag window's
  arrangement is frozen while you fight (icons and counts still update) and re-sorts afterwards. It
  is off until you choose it, and if your client cannot support it, it switches itself back off and
  says so in `/fgui check`.

- **Combat.** This game client hides some values from add-ons during combat (health, power, threat,
  some cast times). Bars always fill correctly, because the game draws them. Numbers that would
  have to be calculated, such as health percent, may go blank until the fight ends. Panels cannot
  be moved or resized in combat, and the Menu button does not open then.
- **Buffs and debuffs in combat.** WoW Forever does not let add-ons read buffs or debuffs while you
  are in combat. On such clients Fantasy Glass UI restyles the game's own buff frames instead of drawing
  its own, and uses the game's own raid frames (restyled) because those are allowed to show
  debuffs, dispels and heals during a fight. Debuffs on our target frame only update out of combat.
  Options that would have nothing to work with there (buff alerts, "only my debuffs", color-blind
  debuff letters, raid cell sizes) are left out of `/fgui`, and "Buff frames" and "Raid frames" are
  labelled as the game's own, restyled.
- **Storage is recorded when seen.** A bank is saved when you visit a banker on that character; a
  guild bank is saved one tab at a time as you click through it.
- **If something breaks,** the affected feature switches itself off and prints one line in chat
  naming it. `/fgui check` opens a report you can copy: which features are running, every error
  this session, and which game functions this client has. To see every error as it happens, type
  `/console scriptErrors 1`.
- **Turning a feature off** in `/fgui` gives you Blizzard's version of it back after a reload.

## Accessibility

A category of its own in `/fgui` (`/fgui access`), and the Comfort step of the setup:

- **Seeing.** Color-blind safe colors for your kind of color vision: red-green (blue and orange),
  blue-yellow (teal, pink and red), or no color at all (brightness and marks only). Debuffs get a
  letter, item quality gets dots, and threat on nameplates gets a mark. Readable lettering
  (Atkinson Hyperlegible) or Dyslexia-friendly (OpenDyslexic); an outline round letters; a dark
  band behind messages; a thick outline round your target's nameplate; three high-contrast themes
  (glass, fantasy and celestial; "Use the high-contrast theme" or `/fgui contrast` picks yours);
  text sizes and the interface size; the ring round the mouse pointer.
- **Hearing.** Captions for sounds: ready checks, whispers, queues, invites, duels, boss emotes,
  raid warnings, loot rolls, the aggro warning and your own alerts, each with a mark for its kind.
  Spoken alerts are with the other alerts, in Combat.
- **Flashing and motion.** Reduce motion; Still sky (the celestial stars stay but hold still); and
  Safe flashing: at most three flashes a second, all gentle, and the game's low-health flash off
  where the client allows it.
- **Focus and calm.** Calm mode (one notification at a time, until clicked), a wait before tooltips
  show, and the quieter red error line.
- **Reading aloud.** Read talk and quests aloud (what an NPC says and its choices, a quest's text, a
  book or letter, as they open); Read what I point at (a tooltip, when the mouse rests on it); and a
  key (and `/fgui read`) that reads the tooltip, the quest or the last whisper.
- **Hands and keys.** The game's windows by keyboard: in NPC talk, quests, vendors, the mailbox,
  loot, trainers, flight masters and question boxes, Tab moves from button to button and Enter
  presses, with a ring and, if you like, each choice said aloud. Keys for one hand: round W, A, S and
  D, or all on the number pad, and back again (`/fgui keys left`, `numpad`, `back`). Bigger controls
  in the settings, and moving through them with the keyboard.
- **Share.** `/fgui access copy` and `/fgui access paste`: all of it as one line of text.

## Other add-ons

When another add-on that does the same job is running (a bar, bag, nameplate, unit frame, chat,
minimap or tooltip add-on, among others), Fantasy Glass UI leaves that job to it and says so once at login.
`/fgui check` lists which features stood aside and for what. `/fgui conflicts off` makes Fantasy Glass UI run
everything regardless.

## Key bindings

The game's Key Bindings window has a Fantasy Glass UI section: open options, move panels, keybind mode, and
clean screen, among others. Three of them are for the quest guide: Guide: next step, Guide: skip step and Guide:
plan again.

## Coming from StylishUI

Fantasy Glass UI is StylishUI under a new name. Delete the old `Interface/AddOns/StylishUI` folder
and put `FantasyGlassUI` in its place: the two cannot run together, and if both are present, Fantasy
Glass UI stands down and says so in chat. Since 12.0, settings saved by StylishUI are not carried
over; the setup opens on your first login instead.

The command is now `/fgui`. `/sui` still works, as does `/fantasyglass`. Profile, layout and theme
strings exported from StylishUI still import.

## Where problem reports go

"Report a problem" gathers a report as text. It cannot send it: the game gives add-ons no access to
the internet. To tell people where to send it, open `Contact.lua` in a text editor and put one
address between the quotes: a web page (a form, an issues page, a Discord invite) or an email
address. The report window then shows that address in a box to copy, with short instructions.
A second setting in the same file chooses what people are asked to do: save the report as a text
file and upload it (for a form with a file-upload question), or paste it straight into the page.

## Languages

German, French, Spanish, Italian, Portuguese, Russian and Korean are included for the labels you
see most: the options, the setup, panel names and common messages. Longer explanations still show in English. The translations have not
been checked by native speakers; `Locales.lua` says how to correct or add one.

The add-on follows the game's language unless you choose one yourself. There are three places:

- **The setup's first step** has a Language button that lists them all. Picking a language reloads
  the interface and brings you back to the setup in that language.
- **The options window** has a Language button at the top right of every tab. The word "Language" on
  it is never translated, so it can always be found.
- **`/fgui language deutsch`** (or `english`, `français`, `español`, `italiano`, `português`,
  `russian`, `korean`, `auto`) does the same by typing.

Russian and Korean chosen on a client in another language use the game's own Cyrillic and Korean
fonts, since the add-on's lettering has no letters for them.

The choice is kept for your whole account. A change shows everywhere once the interface reloads.

## Translating

All button, checkbox, slider and heading labels go through one lookup table. To add a language, open
each options tab once, type `/fgui strings`, paste the result into `Locales.lua`, change `xxXX` to
your language code and fill in the right-hand sides. Lines left empty stay in English. The add-on's
chat messages are covered too; keep any `%s` or `%d` in a message, since that is where a value goes.
Error reports stay in English on purpose, so they can be looked up.

## Files

- `Core.lua`, `Skin.lua`: settings, themes and the shared drawing helpers.
- One file per feature: `UnitFrames.lua`, `RaidFrames.lua`, `BagWindow.lua`, `Tracker.lua`, and so on.
- `Media/`: fonts, textures and class emblems.

## Credits and licenses

- **Fantasy Glass UI itself** was designed and written by DustyMouse, all rights reserved; see `LICENSE.txt`. You may use it for your own play,
  but not redistribute it, share modified versions, or reuse its code or art without permission.
- **The logo** (`Media/icon.tga`) is original art made for this add-on: a tile split between a
  gold-rimmed fantasy half and an azure glass half, with a gem cut across both.
- **Class emblems** in `Media/emblem/` are original art made for this add-on: thirteen animated
  class sigils of sixteen frames each (crossing swords, a hammer under a halo, a bow drawn and
  loosed, and so on) and the disc, glow,
  rings and sparks they are built from.
- **Fonts** in `Media/` are under the SIL Open Font License 1.1; each license file sits beside its
  font (`<Name>-OFL.txt`): Exo 2, Marcellus, Fira Sans Condensed, Titillium Web, Rajdhani, Play,
  Almendra, Metamorphous, Alegreya Sans, Barlow, Chakra Petch, Share Tech Mono, Philosopher, Kelly
  Slab, Caudex, Uncial Antiqua, Pirata One, Fondamento, Staatliches, Saira Condensed, Tomorrow, Bai
  Jamjuree, Quantico, Electrolize, Aldrich, Russo One, Audiowide, Cinzel Decorative, Spectral, Forum,
  MedievalSharp, Eagle Lake, New Rocker and Lancelot. The two Exo 2 files are fixed-weight copies
  made from the original variable font; every other font file is exactly as its authors published
  it (the MedievalSharp file is only named `MedievalSharp-Regular.ttf` here, to match the others).
- **Textures and class emblems** in `Media/` were made for this add-on.
- This add-on contains no code or art from any other add-on.
