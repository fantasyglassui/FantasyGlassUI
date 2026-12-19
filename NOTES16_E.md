# 16.0 batch E: Planner and Gold packs

New files: `FantasyGlassUI_Planner/Planner16.lua`, `FantasyGlassUI_Gold/Gold16.lua`, `FantasyGlassUI/Packs16E.lua` (the core's ways in to the new pages, plus two small recorders), `FantasyGlassUI_Locales/Locales16_E.lua` (all 8 languages, 151 strings), tests `tests/dev156/E_16_gold.lua` and `tests/dev156/E_16_planner.lua`.
Small edits to shared files: `Folders.lua` (the two new folder files, and five new `/fgui guide` words), the three `.toc` files, `Core.lua` defaults, `FeatureList.lua` and `Categories.lua` (labels, help text, NEEDS, pack-missing check), and the regenerated `HealthNeeds.lua`.

## Switches added (all off by default)
| Key | Section | What it does |
|---|---|---|
| `plannerGroupCode` | Quests and map › Quests | Friends' group codes shape the route. Adding a code switches it on, `clear` switches it off |
| `plannerReplayPlan` | Quests and map › Quests | Keeps each plan you follow, for `/fgui guide planvs` |
| `plannerNextTrain` | Quests and map › Quests | Keeps the class trainer's list and adds a line at each level up (core module in Packs16E.lua) |
| `plannerTurninBatch` | Quests and map › Quests | A later hand-in at the same quest giver, already finished, moves up beside the first |
| `plannerAltLight` | Quests and map › Quests | Quests in zones your other characters played 2 h or more count for 40% less |
| `goldStaleHide` (+ `goldStaleDays` = 7) | Bags and items › Gold and farming | The gold window leaves out ideas from auction prices older than N days, and its footer counts them |
| `goldReagentCheck` | Bags and items › Gold and farming | One line when a profession window opens if some recipes lose gold (at most every 5 min; core module) |

Pages you open by typing (`/fgui goldplan`, `bankworth`, `farmspots`, `craftcost`, `markettime`, `goldby`, `priceage`, `vendorfinds`; `/fgui guide groupcode`, `skips`, `planvs`, `nextlevel`, `comparezones`) have no switch. They change nothing until you open them, as the 15.5 pages (`/fgui profdash` etc.) already worked. The planner pages need the planner's switches and the planner's NEEDS on `questGuide`.

## Planner
1. Plan by the hour: **Already existed** (PlannerPace.lua: "How long can you play?". The plan is cut to that time and ends at an inn or a known flight point. Planner14_5Rested prefers an inn).
2. Group route: **Done**. `/fgui guide groupcode` gives a copyable code (`FGQ1-<level>-<quest ids in base 36>`, up to 40 quests). You `add` friends' codes (up to 4, kept for the session). While codes are added, a candidate hook keeps only the logged quests every code has, and new quests whose minimum level the lowest member meets. Nothing is sent automatically.
3. Skip list with reasons: **Done**. `/fgui guide skips` lists skipped quests, each with the day it was skipped and a reason. Click the reason to cycle through: too hard, too far, needs a group, not worth it, bugged, later. There is also "Suggest again". Kept per character in `rec.skipWhy16`. The skip list itself already existed (Planner.lua).
4. Bag-aware routes: **Already existed** (PlannerStops vendor stop when bags are nearly full or gear is worn, plus Planner15LvLog's "bag space before a hub"). Not tied specifically to "before a long leg".
5. Rested-time planner: **Already existed** (Planner14_5Rested.lua: `/fgui guide rested`, where to log out, rest after 8 h, a day or 3 days, and the "which character today" view).
6. Route replay vs planned: **Done** (the replay already existed in Planner15LvPace). The new `plannerReplayPlan` notes each applied plan (its expected experience an hour and its zones, today and yesterday). `/fgui guide planvs [today]` shows planned pace against your actual pace, time lost standing, and time in zones no plan went to.
7. Level-up preview: **Done**, with a limit. There is no class spell data in the add-on, so with `plannerNextTrain` on, the class trainer's window list (name, rank, level, state) is recorded when it opens. `/fgui guide nextlevel` lists what the next level teaches and the class trainer step on your route, else the nearest class trainer (from Questie). A line also appears at level up.
8. Choose your zone: **Done**. `/fgui guide comparezones [zone] / [zone]` compares quests open to you, their experience, travel from where you stand, and your own experience an hour there (from the day book, all characters), with a pick. With no names it compares the current zone with the route's next zone, else your best-paced zone. Needs Questie.
9. Hand-in batching: **Done** (a route hook behind `plannerTurninBatch`). A later finished hand-in at the same spot (within 0.6 map units on the same map) moves up beside the first. Quests not yet finished never move.
10. Planner for alts: **Done** (`plannerAltLight`: an xp hook lowers new quests whose start lies in a zone where other characters spent 2 h or more, by `ns.root.plannerDays`). Faction is not checked, because the day book does not keep it. Zones of the other faction's characters rarely overlap, except shared zones.

## Gold
11. Weekly plan: **Done**. `/fgui goldplan [hours]`: the three best ideas of different kinds by gold an hour, weighted by safety. One-offs take their own minutes and the rest of the time is shared. Hours default to last week's play time from the day book, else 5. It includes the goal-by-date line.
12. Price age warning: **Done** (the warning "prices too old to trust" already existed in GoldTrade15). Added `goldStaleHide`/`goldStaleDays`, which filter those ideas out and add a footer count. `/fgui priceage [days|on|off]` shows how old this house's prices are, by bucket, and sets N.
13. Bank worth: **Done**. `/fgui bankworth`: every character's recorded bank by value (auction after cut, or vendor), with Sell now / Hold / Vendor it from SellHints. Needs Storage on.
14. Undercut watch: **Already existed** (`goldUndercutVisit`, 15.5).
15. Farm spot notes: **Done** (the farm zone ranking already existed in Analytics, `/fgui farm zones`). `/fgui farmspots [note <text>|clear]` joins farming sessions and gathering by zone, ranked by gold an hour, with your own note per zone (`ns.root.goldSpotNotes`).
16. Reagent cost check: **Done**. `/fgui craftcost [name]` compares each known recipe's materials at their cheapest (a seen vendor or the usual auction price) with what the product sells for. `goldReagentCheck` adds the line when the profession window opens. It does not hook the selected recipe in the profession window (Partly, for "before crafting" in the strict sense).
17. Market timing: **Done**. `/fgui markettime`: each weekday's daily lows against each item's own middle price, from the 2-week and 30-day price history. Items need 4 or more days of prices.
18. Gold goals with a date: **Done**. `/fgui goldby <gold> <yyyy-mm-dd|days>` sets the gold window's goal and a date. It shows what is left, the days left, and what to put aside each week and each day (also in `/fgui goldplan`). `clear` removes the date.
19. Vendor finds: **Done**. `/fgui vendorfinds`: merchant items recorded with limited stock (goldVendor `limited`), seen in the last 60 days, whose usual auction price after the cut is at least 30% and 1 silver above the vendor's price. Click a row to set a waypoint. Advice only.

Counts: Done 14 (2, 3, 6, 7, 8, 9, 10, 11, 12, 13, 15, 17, 18, 19), Partly 1 (16), Already existed 4 (1, 4, 5, 14), Skipped 0.

## Needs checking in the game
- The trainer list (`GetTrainerServiceInfo` shapes on WoW: Forever, and whether the class trainer shows "unavailable" spells by default. If the filter hides them, the next-level list will be short).
- `TRADE_SKILL_SHOW` and `CRAFT_SHOW` (Enchanting's window in Classic) both start the goldReagentCheck line: check that it fires once per opening.
- Comparing zones by name (`C_Map.GetMapChildrenInfo` on the continent) and the travel time estimate.
- Hand-in batching on real routes: that a moved hand-in never lands before a "Hold" step's trainer stop in a way that looks odd.
- No new art was needed.
