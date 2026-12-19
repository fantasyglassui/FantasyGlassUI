# 16.0 batch F: Analytics and Workbench packs

New files:
- `FantasyGlassUI_Analytics/Fights16.lua`: rotation gaps, fight compare and copy, death patterns
- `FantasyGlassUI_Analytics/Progress16.lua`: since last time, personal bests, session nudge, monthly recap, pace by zone
- `FantasyGlassUI_Workbench/Crafting16.lua`: crafting plan, shopping list, recipe finder, craft requests, profession milestones
- `FantasyGlassUI_Workbench/Gathering16.lua`: the gatherer's route. This is the pack's last file and sets `ns.workbenchReady16`.
- `FantasyGlassUI_Locales/Locales16_F.lua`: 192 new strings in all 8 languages, plus Russian three-form plurals for 4 count labels
- `tests/dev156/F_16_analytics.lua` (12 tests) and `tests/dev156/F_16_workbench.lua` (9 tests), each with a check that every string is translated

## Per idea

| # | Idea | Status | Switch / command |
|---|------|--------|------------------|
| 1 | Since last time | Done. You need to be away 3 days before it shows (`/fgui sincelast days N` sets 1 to 30). The card at login shows your last stretch of play: level, gold, item level, gear pieces changed, quests done, the 5 biggest reputation changes, and your other characters played meanwhile. | `sinceLast16`, `sinceLastDays16`; `/fgui sincelast [reset\|days N]` |
| 2 | Personal bests board | Partly. Done: fastest level, best gold in an hour (from Lifetime's `bestHourGold`), best damage per second (fights of 10 s or longer), most damage in one fight, longest fight survived and best dummy run, each with a date, for this character and the best of all characters. Missing: "biggest hit". The add-on never reads the combat log, and the game's meter gives totals, not single hits, so "most damage in one fight" stands in for it. | `personalBests16`; `/fgui bests` |
| 3 | Fight compare | Done. Picks the newest fight and the last one on the same boss or dummy (or any two by number). Shows length, damage, damage per second, healing, % busy, gaps, casts, interrupts and died, with the better side in green, then each ability's share of the damage. "Busy" needs `fightGaps16`. Deaths are your own. | `fightTools16`; `/fgui fights compare [a b]`, plus a click line under each fight |
| 4 | Rotation gaps | Done. Any stretch of more than 2 s with nothing cast counts as a gap. A cast or channel counts as busy, and auto attacks are ignored. Shows a timeline marked `[===__==]`, the first 4 gaps with their times, and % busy. | `fightGaps16` (needs `fightLog`) |
| 5 | Death patterns | Done. Covers your last 20 deaths: the killer, spell and damage type from the existing death recap (`deathRecap`), plus zone and level. "Unused" means a healing potion or healthstone in your bags off cooldown, or one of your class's life-savers that you know and that was ready (a small spell ID table per class). | `deathPatterns16`; `/fgui deaths [clear]` |
| 6 | Session length nudge | Done. After N minutes (120 by default, 15 to 600), it prints one gentle chat line plus `ns:SessionStats()`, then repeats every N. It counts from login, not from /reload, and never speaks during combat. | `sessionNudge16`, `sessionNudgeMinutes16`; `/fgui sessionnudge [minutes\|now]` |
| 7 | Monthly recap with chart | Done. Saves one record per character per day (level, gold, seconds played) and keeps 400 days. Shows the month's total, the gold change across all characters, and each character's levels, time and gold. The "charts" are bars in the list window: play time each day, and play time each month over the last 12. A chat line on the first login of a new month says the recap is ready. | `monthlyRecap16`; `/fgui month [last\|YYYY-MM]` |
| 8 | Export a fight | Done. One plain line (no colors or pipes) in the copy box. Nothing is sent. | `fightTools16`; `/fgui fights copy [n]` and a click line |
| 9 | Leveling pace by zone | Done. A standing XP-per-hour list per zone, with % of a level per hour and the level range, for this character or all of them. It does not count time spent on flights, dead, AFK or at max level. The Planner's diary and route already used zone pace inside their own pages. This is a separate list of its own. | `zonePace16`; `/fgui zonepace [all]` |
| 10 | Crafting queue | Partly existed: the Gold pack's `/fgui craftqueue` was one character's queue. Added a plan across every character's queue, in order. Parts one of your characters can make for a later step come first (up to 3 levels deep). Each step lists its materials: held, from another character, made in step N, or to buy. | `craftPlan16`; `/fgui craftplan` |
| 11 | Skill-up path | Already existed: `/fgui profplan` (FantasyGlassUI_Gold/GoldProfPlan.lua) finds the cheapest path using price data. `/fgui skillups` (SkillUps.lua) also exists. Skipped. | none |
| 12 | Recipe finder | Done. Already there: `/fgui crafts` searched names and the "made by" tooltip existed. New: who can make an item, drawn from all three recipe records. If nobody can, it shows where to learn it: trainers you've visited (`profTrainers`), the Professions record's trainer lists, and vendors seen selling a "Pattern/Recipe/Plans/..." item. | `recipeFinder16`; `/fgui findrecipe <item>` |
| 13 | Material shopping list | Done. The old queue counted only bags and bank, one character at a time. This one covers all queues, after every character's bags, bank and mail (Storage's `ItemOwners`, plus live bag counts). The cheapest source comes from the Gold pack's `MaterialSource`, loaded out of combat if needed. Includes a copy box. | `shopList16`; `/fgui shoplist` |
| 14 | Gatherer's route | Done. The Gold pack's gathering ideas already had a nearest-neighbor loop through all nodes of a profession. The new route uses only spots your current skill can gather (node-name skill table, English names; unknown names are kept and marked), merges near-duplicate spots, starts at the spot nearest you, improves the loop with 2-opt, and draws lines and dots on the world map. The dots reuse `dot.tga` and `ns.FLAT`, recolored, so no new art. | `gatherRoute16`; `/fgui gatherroute [herbs\|ore\|off]` |
| 15 | Cooldown board | Already existed: `profCooldowns`, `/fgui profcd` (FantasyGlassUI/Insight.lua) lists every character's cooldowns, and the login briefing names the ready ones. Skipped. | none |
| 16 | Alt crafting requests | Done. Requests are saved notes only. By default a request goes to the character who knows the recipe, or "for Name" picks one. When that character opens the bank or the mailbox, one chat line appears (at most once every 5 minutes). Clicking a request twice in `/fgui requests` marks it done. Nothing is mailed. | `craftRequests16`; `/fgui request <item> [n] [for <name>]`, `/fgui requests` |
| 17 | Profession milestones | Done. Shows the next rank with its skill and level needs and the new limit (Journeyman 50/10/150, Expert 125/20/225, Artisan 200/35/300), the cost if a trainer showed it, and the next 5 recipes from visited trainers by skill. | `profMilestones16`; `/fgui profnext` |

Totals: 13 done, 2 partly (2 and 10), 2 skipped because they already existed (11 and 15).

## Switch keys added (all off by default, in Core.lua defaults)
`fightGaps16`, `fightTools16`, `deathPatterns16`, `sinceLast16`, `personalBests16`, `sessionNudge16`, `monthlyRecap16`, `zonePace16`, `craftPlan16`, `shopList16`, `recipeFinder16`, `gatherRoute16`, `craftRequests16`, `profMilestones16`.

Number settings: `sinceLastDays16` (3) and `sessionNudgeMinutes16` (120). Both are set by command, not by sliders.

## Shared files touched
- `FantasyGlassUI/Core.lua`:
  - the defaults
  - the 8 analytics keys added to `ns.reforgedAnalyticsKeys`, so they hide and stay off without the pack, and are all registered before AnalyticsReady.lua
  - new `ns.workbenchKeys16`, plus one line in `ReforgedFeatureAvailable`, so the Workbench switches hide and stay off without that pack
- `FantasyGlassUI_Options/FeatureList.lua`: labels, descriptions, and NEEDS (`fightGaps16` and `fightTools16` need `fightLog`).
- `FantasyGlassUI_Options/Categories.lua`: a small loop after `ns.featurePlace = PLACE` that appends the keys to Combat › Damage and threat, Quests and map › Progress, and Bags and items › Professions.
- Both pack .toc files, and the locales .toc (`Locales16_F.lua` after zhCN).
- `FantasyGlassUI/HealthNeeds.lua`: regenerated with `python3 tests/health_needs.py`. Regenerate it again after merging.
- Wrapped once each, in the analytics pack, at load time: `ns.FightLogAdd` (attaches the extras to a fight's record), `ns.FightDetailLines` (the lines under each fight) and `ns:ShowFightLog` (the `compare` and `copy` words). The originals still run unchanged.
- New `/fgui` words, added only if free: `deaths`, `sincelast`, `bests`, `sessionnudge`, `month`, `zonepace`, `craftplan`, `shoplist`, `findrecipe`, `request`, `requests`, `profnext`, `gatherroute`.

## Needs in-game checking
- Gaps: the order of `UNIT_SPELLCAST_*` events for channels and casts on WoW: Forever. The code handles SUCCEEDED either before or after CHANNEL_START.
- Death patterns: 1.2 s after PLAYER_DEAD, the death recap should be holding the game's hits. Also check `C_Spell.GetSpellCooldown`/`GetSpellCooldown` and `C_Container.GetItemCooldown` readings at the moment of death, and the class spell IDs (rank 1, known through `IsPlayerSpell`).
- Since last time: the quest count from `C_QuestLog.GetAllCompletedQuestIDs`/`GetQuestsCompleted`, and the `FACTION_STANDING_LABELn` words.
- Gatherer's route: the line and dot positions on the world map at different zoom levels, and the 7th value `GetProfessionInfo` returns (skillLine 182/186).
- Profession milestones: the rank names matched against what trainers recorded in `ranks`, which are localized.
- No new art was needed.
