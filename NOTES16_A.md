# 16.0 batch A: packs, settings and reliability

New files: `FantasyGlassUI/Packs16.lua`, `FantasyGlassUI/Doctor16.lua` (core toc, after SelfTestLive15.lua),
`FantasyGlassUI_Options/Settings16.lua` (options toc, after Config.lua), `FantasyGlassUI_Locales/Locales16_A.lua`
(locales toc, last), tests `tests/dev156/A_16_packs.lua`, `A_16_doctor.lua`, `A_16_settings.lua`, `A_16_pack_contract.lua`.

Small edits in existing files: Core.lua (defaults, a one-line hook in ns:NewModule, `/fgui setup layout`, help lines),
Insight.lua (`/fgui perf packs`), StartupBudget15.lua (pack lines at the top of `/fgui perf startup`), Safety.lua (date in the
history tooltip), Options Categories.lua (rows, one PLACE entry, one nest), FeatureList.lua (2 labels + descriptions),
Config.lua (search pack hits, short tree navigation), Setup.lua (skip "Your look" when keeping the look).

## Per idea

1. Pack manager in /fgui: **Done.** `/fgui packs` (and a button in Accessibility › Help and problems): each pack installed or
   not, version, what it adds, state; missing ones get a CurseForge link in a copy box.
2. Version match check: **Done.** Switch `packVersionLine16` (off). One chat line per pack whose version differs, saying
   whether to update the pack or the core; remembered per version pair in `root.packVersionTold16`.
3. Pack-aware search: **Done.** The settings search adds up to two hits for switches/words of packs that are missing or
   switched off, with "In the X pack, which is not installed"; clicking opens the pack manager on that pack.
4. Pack picks in the first-run setup: **Done.** On "How you play" a line under the choices names the packs that fit
   (questing → Planner, crafting → Gold, dungeons/PvP → Analytics), only those missing or off, with a "See packs" button.
   Text and links only.
5. Turn a pack off without uninstalling: **Done.** Click-twice line per installed pack in the pack manager
   (C_AddOns.DisableAddOn / EnableAddOn + SaveAddOns), says it takes effect after /reload. Not a saved ns.db switch: the state
   is the game's own AddOns list.
6. Settings history: **Already existed** (Safety.lua: `/fgui history`, kept across sessions per profile, 60 changes, click to
   undo, Redo). Improved: each entry's tooltip now shows the date and time.
7. Profiles by situation: **Already existed** (Profiles.lua `groupLayouts`, Layout page "A separate layout for solo, party and
   raid"; ns:ApplyLayout saves now and moves frames only after PLAYER_REGEN_ENABLED). Nothing added.
8. Setup again, keep my look: **Done.** `/fgui setup layout` and a button in Layout and profiles › Profiles: opens the setup at
   "How you play", skips "Your look", and puts theme/accent/lettering/text size/frame style back on close or Finish.
9. Compare with defaults: **Done.** `/fgui changed` and a button: only changed settings, each "reset this one" (click twice),
   noted in the settings history so it can be undone. (The older "What changed?" text window stays.)
10. Saved layout per screen resolution: **Already existed** (Profiles.lua `screenLayouts`, ns.ScreenKey, DISPLAY_SIZE_CHANGED).
11. /fgui doctor: **Done.** Self-check (missing pieces), versions (packs vs core, missing options/locales folders), conflicts
    (other add-ons doing the job, settings that fight), failed/not-running parts, safe mode, errors; printed numbered, most
    pressing first. Changes nothing.
12. Shorter settings tree: **Done.** Switch `settingsShortTree16` (off): in All options, rarely used sections (own theme,
    theme by place, theme rules, class colors, away and screenshots, accessibility share, against other players, done for
    you, command directory) move under "More" at the end. Section ids unchanged, search unchanged. Simple mode unaffected.
13. Error report with context: **Done.** Report a problem gets a section with theme/accent/lettering/style, each pack with
    state and version (core version beside mismatches), and the last five settings changed with their dates.
14. Saved-data size watch: **Done.** Switch `dataSizeWatch16` (off) + slider `dataSizeLimit16` (MB, default 5). Once a session,
    out of combat, in GoldJob slices: a line per part over the limit with [Tidy up], which opens `/fgui data tidy` (removes
    nothing until the player clicks twice).
15. Startup cost per pack: **Done.** `/fgui perf packs` (and a button): core and each pack — module start time (module →
    folder from the registering stack), load-on-demand folder load time, memory. `/fgui perf startup` also gets the split.
    Workbench registers no modules, so it shows only memory (and 0 ms) — accurate, not missing.
16. Pack contract tests: **Done.** `tests/dev156/A_16_pack_contract.lua`: for each pack, every `ns:Name(`/`ns.Name(` call is
    defined by core/options, the pack itself, a core stand-in, or (for another pack's function) is guarded.

Counts: 13 done, 3 already existed (6 improved), 0 partly, 0 skipped.

## Switch keys added
`packVersionLine16` (false), `dataSizeWatch16` (false), `dataSizeLimit16` (5), `settingsShortTree16` (false).
Button rows (no saved value): `packsShow`, `packStartupShow`, `doctorRun`, `compareDefaults`, `setupKeepLook`.

## Commands added
`/fgui packs`, `/fgui doctor`, `/fgui changed`, `/fgui perf packs`, `/fgui setup layout` (all in /fgui help; not added as
CommandRegistry routes).

## Needs in-game checking
- C_AddOns.DisableAddOn/EnableAddOn signature on this client (called with the name only, then name + character as a fallback).
- The `addon:FantasyGlassUITidy16:open` chat link (same approach as the daily tip's [Tips off]).
- The setup's pack line position (y -372 on "How you play") and the short tree's "More" icon (reuses caticons\tools.tga).
- Merge note: Categories.lua gains a PLACE key `"Accessibility › Help and problems"`; if another batch adds the same key,
  merge the lists (a duplicate key in the table would drop one).
- No new art.
