# Forever 1.60.1 live acceptance checklist

This is a manual test plan, not a completed test report. Use a development copy and back up `WTF` before installing. Do not run automation in the client. The mock tests do not certify client rendering, taint, API availability, frame timing, or compatibility.

1. Apply the **combined** patch to clean 13.5.23; run `python tests/fgui_dev/run.py`, `python tests/fgui_dev/check_finish.py`, and the repository CI checks with the pinned requirements and luacheck installed. Build the site with `python site-src/build_site.py --out <temporary-directory>`; review marketplace catalog entries and deploy via the existing GitHub Pages process.
2. Record build/interface, resolution, UI scale, enabled addons, locale, graphics settings, and hardware. Enable Lua errors (`/console scriptErrors 1`) for this test session. Verify login, reload, logout and saved data recovery. Check `/fgui fg15 report` for errors. Test with other popular addons enabled and disabled.
3. `/fgui studio`: add all four widget types, drag, resize, overlap, remove, save, reopen, undo, reload, change resolution/scale. Verify bounds and layout persist. `/fgui studiodash`: check live values, hide/show, repeated opening and CPU/memory. Start combat while dragging; ensure the editor closes and no protected frame is affected.
4. `/fgui animation`: test none/fade/opacity pulse, duration and opacity limits, preview, save and reopen. Turn on Reduce motion and Safe flashing, enter combat, verify the effects stop. Confirm no flash or motion on protected frames.
5. `/fgui atlaslayers`: record an observation with `/fgui fg15 observe bookmark Test`, enable overlays, zoom/pan, change map and floor, change fullscreen/windowed, test several resource cells and layer toggles. Confirm locations align with map coordinates, overlay hides when disabled outside combat, freezes without map mutations in combat and refreshes after combat, map buttons and other addons still function. The resource grid uses observed cell centers, not exact locations or known spawn guarantees.
6. `/fgui coach`: after manually completing a fight, list available sessions, select an ID, analyze and compare two sessions. Verify readable local-player totals against native meter. Test missing/secret data and absent native meter. No inferred rotation mistakes or zero-filled missing data. No combat-log subscription.
7. `/fgui nexus`: export a layout and animation, round-trip through the website code field; preview before applying; reject malformed/oversized codes, duplicates, and unknown asset kinds. Confirm no web request from addon and no imported Lua execution. Website catalog is editorially moderated through source changes; it is not a hosted account/review/payment service.
8. Test English, German, French, Spanish, Russian, Brazilian Portuguese, Italian, Korean and Simplified Chinese; ensure text fits at each scale, review translation accuracy with native speakers. The new workbench labels are covered; prior developer-package messages and standalone marketplace website still need broader localization review.
9. Performance A/B: on clean baseline and patched branch, same client/settings/character/location, sample `/fgui fgbench` (patched branch) or equivalent built-in FPS recording (baseline). Run at least five 30-second samples per scenario: idle, populated city, map open, dashboard open, dungeon/raid, battleground, and long gathering session. Use the same measurement tool across both builds when comparing FPS; collect baseline with the benchmark-only instrumentation if needed. Record mean/min FPS, callback costs, addon memory, Lua errors, blocked actions, and data growth. Callback costs cover the shared runtime only; do not treat them as total addon CPU. Confirm that closing dashboard/map cancels or idles nonessential work. Compare like-for-like feature flags. Do not claim improvement until measurements support it.
10. Run the original regression suite: setup, profiles, theme changes, bags/bank, action bars, quest guide, planner, gold tools, combat lock, locale changes, and integrations. Document every failure with reproduction steps, build and logs. Do not release until critical failures are fixed.

## Safety hardening acceptance (not executed in the live client)

- Open the studio and map, start a drag or resize, then enter combat manually. Release the mouse during combat. Check that no relayout occurs, protected/forbidden frames are untouched, and editable panels can be reopened afterward. Pins can remain visible at their last positions until combat ends; do not interpret frozen pins as current observations.
- Compare `/fgui fgsafety` and `/fgui blocked` before and after each scenario. Secure-variable status is observational and cannot attribute taint to this addon. Reproduce with only Fantasy Glass UI enabled, then with your normal addons. Test action bars, bags, bank, raid frames, nameplates, map, vehicle/pet battles where applicable, combat entry/exit, and theme/profile changes.
- For a dedicated taint diagnostic session, record the current taintLog CVar, enable `/console taintLog 2`, reload, reproduce the issue manually, and examine the client's Logs/taint.log if available. Restore your previous setting afterward (usually `/console taintLog 0`) and reload. Logs may include player or addon information: review before sharing.
- Exercise native meter sessions with missing/hidden metrics, missing chat restriction API, and bag reads that fail. Verify no missing values are coerced to zero and no prohibited sends or gameplay actions occur.
- Full pinned checks: `python tests/lockaudit.py`, `python tests/lockaudit.py secret`, `python tests/secretaudit.py`, `python tests/forever_audit.py`, `python -m pytest tests -v`. A mock pass is not a live taint certification.
- Extension subscription API now supplies only readable scalar event arguments (up to 32); secret/opaque slots are nil, positional nils preserved. Third-party plugin callbacks remain arbitrary addon code and must follow Blizzard restrictions independently.

## Release acceptance matrix (manual; not yet executed)

Use a disposable client profile and a copy of the full `WTF` directory. Preserve the original installation. Do not edit live saved-variable files while the game is running. Compare the exact same client build, character, graphics settings, resolution, UI scale, zone, enabled addon versions and feature flags. These are proposed acceptance criteria, not measured results or Blizzard certification.

| Scenario | Procedure | Proposed acceptance |
|---|---|---|
| Startup and reload | Fresh DB, existing 13.5.23 DB, reload 10 times, logout/login | No unexpected reset, no Lua errors, valid profile and analytics records persist |
| Storage migration | Use copies with malformed profiles, chars, default profile, extension root, newer schema, sparse or malformed rows | No unrelated data loss; unsupported extension schema retained; report failures; restore from backup manually |
| UI lifetime | Open/close dashboard 100 times; toggle atlas overlay 100 times; change scale, themes and layouts | Stable live jobs after close; no continual frame or memory growth after warmup |
| Combat safety | Enter combat while dragging, editing, opening map, or during benchmark; exit and repeat | No new blocked actions attributable to FGUI; no restricted-value errors; no protected mutations |
| Gathering and fishing | Manually play a 30-minute session then reload; inspect records | Observations recorded only from readable supported data; bounded history; no automation |
| Dungeons and raids | Inspect damage sessions, group/raid frames, casts, bags, alerts and other original tools | No errors, unsupported metrics remain unavailable, layout and controls usable |
| Third-party compatibility | FGUI alone, then one installed addon at a time: Questie, Auctionator, TomTom, Details!, Bartender4, Bagnon, OmniCC, other installed UI addons; then normal stack | Identify exact versions, duplicate frames, missing controls, blocked actions, errors; no unsupported addon assumed compatible |
| Long session | `/fgui fgrelease start 14400 15`; manually play normally for four hours | No growing orphan jobs/listeners, persistent callback errors, unbounded history or unexplained sustained memory growth |
| Performance A/B | Integrated diagnostics described below, 5 repeats per scenario on baseline and candidate; warm up first | Compare medians and variation; investigate >5% lower median mean FPS or >10% worse median sampled minimum FPS, with matched conditions; thresholds are review triggers not hard proof |
| Website | Local build, marketplace round trip, supported locales, browser checks | No broken import or executable data; page works; no external network requests from addon |
| Release | Full automated gate and completed human review of logs | No critical failures; no automatic publication from these instructions |

### Identical baseline/candidate measurements

Use `/fgui fgrelease start 30 5` and `/fgui fgrelease report` in the integrated candidate. For a four-hour check use `/fgui fgrelease start 14400 15`. To compare against the unmodified baseline, collect the same built-in client FPS/memory measures in both builds under matching conditions, or temporarily backport the same measurement code into a private baseline branch. Do not compare mismatched instrumentation or loaded components. No separate probe addon is shipped. The sampled minimum is not a frame-time percentile. Memory growth alone does not establish a leak.

## Consolidation acceptance checks

- Open Home and Tools at minimum and maximum settings widths and different UI/font scales; verify no overlap, existing quick switches, presets, Ask the Guide, search, list/rule editors and one-time action buttons.
- Cycle tool categories, favorites and recent filters, including empty filters. Right-click to add/remove a favorite; verify persistence across reload and the Home links. Search in English and the chosen locale.
- Register a stable plugin tool after settings have loaded; reopen Tools and search, verify stable IDs, callback dispatch, and old `pluginN` aliases. Remove/hide an extra and verify stale results cannot open it.
- Enter combat while Home/Tools are open; verify no new tool launches and inspect taint/blocked-action logs.
- Compare profiles, merge explicitly selected scalar keys into a new profile; confirm no change to active profile and that existing import/export and reload buttons still work.
- Enable character tracking manually, record a snapshot, change level/equipment/gold, verify one snapshot per date. Disable tracking and verify no background records. Test retention and explicit backup/restore. Back up WTF before destructive recovery tests.
- Validate and save a route in the existing route editor; inspect revisions, make edits after saving, and verify saved route is not changed until Save. Include conditional steps and a guide that begins mid-quest.
- Open group overview and existing roster/notes/loot tools; verify no added social history, invitations or messages.
- Open existing analytics and check inventory estimates/manual ledger figures and unknown-price labels.
- Verify all added labels in the eight supported translated locales and keyboard/focus behavior. Complete the existing full in-game performance/taint/compatibility checklist.

## Final integration hardening acceptance

- In a copy of the WTF folder, preview `/fgui fgcompact preview 7`; review the counts and token, then apply only if expected. Check weekly summaries and undo with `/fgui fgcompact undo CONFIRM`. Change a daily record between preview/apply and after apply; stale operations must refuse to overwrite. Compaction is explicit, limited to retained daily character records, not an automatic archive of every legacy store.
- Change a boolean setting and use the existing history Undo/Redo; verify the false value is preserved. Change the setting again outside history and verify stale operations are refused. Confirm scope and backups before restoring any data.
- Open a large read-only list, scroll rapidly, change font scale, enter combat and leave combat. Verify rows and tooltips match; interactive/secret rows should retain original behavior. Open `/fgui studiotools` and try drag/resize and right-click fade preview on previously opened eligible list windows. Check reduced motion and accessibility, including keyboard focus and text overflow.
- Export `/fgui fgsupport`; inspect the aggregate payload before sharing. Ensure no raw error, character name, item ID, coordinate, chat, or plugin ID is included. Support data is local, not transmitted.
- Test existing guide validation with and without loaded Questie planner data; verify prerequisite hints do not claim server completion. Test nested profile merge into a new inactive profile; confirm personal settings and unselected groups are unchanged.
- Verify original node migration with full destination maps and malformed legacy records using backups; compare retained and migrated records. Retained overflow stays in legacy storage.
- Verify all newly translated strings at different font scales and languages. Key presence is not native translation review. Test all original safe frame and binding behavior, including changing language twice.

## Command consolidation acceptance
- Compare original and patched `/fgui`, `/fantasyglass`, `/sui`, `guide`, `combat`, `profile`, `data tidy`, `perf fight`, and existing macro/keybind paths.
- Verify `/fgui help fishing`, `/fgui tools commands fishing`, settings header search and Ask the Guide. Click a result: it should prepare the command in chat, not execute it. Right-click a built-in directory row to favorite it.
- Verify `/fgui tools commands tracking on/off` and that only canonical command paths (not argument text) are recorded. Off clears recent paths. Verify favorites persist across reload.
- Verify canonical commands reject invalid argument counts, missing confirmations and combat-restricted execution. Test entering combat with a directory open; click should not prepare a command while locked.
- Test in all enabled locales and font scales, especially directory overflow, keyboard access and localized search.
- Verify a disposable third-party test plugin command can be registered, discovered, invoked manually, disposed, and no longer invoked; try a reserved legacy root.
