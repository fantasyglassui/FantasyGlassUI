# Installation

## With the CurseForge app
Search for **Fantasy Glass UI** and install. The app puts everything in the right place. [The add-on on CurseForge](https://www.curseforge.com/wow/addons/fantasy-glass-ui).

## By hand
1. Download the zip from [CurseForge](https://www.curseforge.com/wow/addons/fantasy-glass-ui).
2. It holds **three folders**: `FantasyGlassUI`, `FantasyGlassUI_Options` and `FantasyGlassUI_Locales` (the 17.0 build is inside them). The optional packs (Planner, Gold, Analytics, Workbench) are separate downloads, one more folder each.
3. Put them side by side in `World of Warcraft/_forever_/Interface/AddOns/` (retail: `_retail_/Interface/AddOns/`). If you tried a 17.0 preview, delete the three folders it came with; the add-on names any it finds in chat.
4. Check that each folder's `.toc` file sits directly inside it (`AddOns/FantasyGlassUI/FantasyGlassUI.toc`), not one level deeper.
5. Start the game, or type `/reload`.

In the game's add-on list there are three entries, the add-on, **options** and **translations**, and one for each pack you installed. Leave them enabled. The options load the first time you open them, the translations only for a language other than English, the planner the first time you use it, and gold the first time you open it or visit the auction house, so none of them costs memory until it is needed.

## Updating
Install over the old version. Your settings are kept, and a backup of them is made before each update (`/fgui backup`).

## Other add-ons
Fantasy Glass UI replaces the unit frames, bags, action bars and more. If you also run an add-on that does one of those jobs (another bag or bar add-on, another UI suite), Fantasy Glass UI leaves that job to it and says so; or switch the matching feature off in `/fgui`.
