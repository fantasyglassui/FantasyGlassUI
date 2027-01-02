# Fantasy Glass UI 17.0: bringing in everything from the 17.0.0-rc.2.1 build

The user, 1 January 2027: "I wanted you to take everything from the 17.0.0 rar and implement it."
Source: FantasyGlassUI-17.0.0-rc.2.1-Core.zip (unzipped in /home/claude/rc17/x): 46 core files (9,290 lines),
103 settings-window files (16,673 lines), 165 settings, 262 art files Fantasy Glass UI does not have.
Target: the 16.2.1 code (branch fgui-17), which keeps its own features, settings, packs and tests.
Status column: **done** (in fgui-17), **have** (16.2.1 already does this; compare and take what 17.0 adds),
**port** (new: build it into 16.x).

## 1. The look (art: 262 files, nine designs)
| 17.0 piece | Art | Status |
|---|---|---|
| Portrait bezels, four openings (portraitShape) | Bezels/ 36 | **done** |
| Unit frame kit per design: plate, join, tip, seal, compact, health bar | Frames/ 90 | port |
| Cast bar tracks per design (castSurface, castWeight, castEdge) | CastTracks/ 9 | port |
| Class resource art (pointShape, pointGap, pointCue...) | Resources/ 9 | port |
| Vitality (health surface/cue/edge, health ticks) | Vitality/ 9 | port |
| Role icons per design (roleArt) | Roles/ 27 | port |
| Group alert icons: aggro, dead, far, low, offline, refused, waiting | Alerts/ 7 | port |
| Ornaments per design (headerArt, lineArt, signature trim) | Ornaments/ 9 | port (16.x divider used today) |
| Compass minimap faces | Compass/ 9 | port as an option, off (the user turned the star down) |
| Starcut edges, scenes, seals (finish, scenery) | Starcut/ 27 | port |
| Settings window skin: nav, rows, knobs, tracks, design crests | Menu/ 30 | port |
| Stars, personal constellation (starPattern, sky) | code | port |
| Materials, typeface, panel shade, control skin, selection mark | code | port |

## 2. On-screen features
| 17.0 | Settings | Status |
|---|---|---|
| Player and target pair: size, gap, width, height, crops, portrait source, trim, tone | frameWidth, frameHeight, pairGap, portraitCrop, targetCrop, portraitStyle, portraitTrim, portraitTone | have (unit frames): port the missing choices |
| Health: text, direction, band, incoming heals, shields, ticks, surface, cue, edge | displayHP, growth, barHeight, forecast, forecastText, shields, healthTicks, healthSurface, healthCue, healthEdge | have most: port surface/cue/edge/ticks |
| Casts: player and target, direction, time, cue, marks, status, latency, urgency, priority, raid marks | playerCast, cast, castFlow, castTime, castCue, castTicks, castState, castLatency, castUrgency, castPriority, castMarkers | have cast bars: port the extras |
| Hostile cast list beside the screen | plateView, plateFilter, plateLimit, plateDock | port |
| Cast watch (watched spells) | watchMode, watchSpells | port |
| Auras: strip, order, filter, count, clock, expiry cue, my debuffs, border, pinned spell, priority list | auraView, auraOrder, auraFilter, auraCount, auraClock, auraUrgency, targetMine, auraTrim, auraPin, auraPriority, auraList | have auras: port the extras |
| Cooldowns: text, format, bar, countdown cue, minimum | cooldowns, cooldownStyle, cooldownRail, cooldownCue, cooldownMin | have: compare |
| Class resources | resources, pointShape, pointText, pointReverse, pointCue, pointGap, pointRule | have: port the art and choices |
| Party: rows, self, pets, faces, order, density, status priority, low %, effect, roles | party, partySelf, partyPets, partyFaces, partyOrder, groupSize, groupSignal, groupDetail, low, debuff, roles | have: compare |
| Raid roster: columns, order, dock, warnings, health edge | raid, raidColumns, raidOrder, raidDock, raidCues, raidEdge | have raid frames: compare |
| Group alerts with the new icons, range alerts | alertMode, alertRange | port |
| Activity cues from chat (counts only), group captions | signals, captionMode, captionLife | port |
| Action monitor: details, slots, page, priority, bindings; bar columns, size, spacing, alignment, dock, trim | buttons, actionDetails, actionSource, actionPage, actionPriority, barColumns, barSize, barGap, barAlign, barDock, wellStyle | have bars: compare |
| Encounter recap, combat timeline, combat history (PointLog, Pulse, Timeline) | encounterNotes, combatTrace, pointLog | have parts (Analytics pack): compare |
| Placement presets: Centred, Exploration, Minimal, Dungeon, Raid, Healer; follow group; custom rules; safe margin; reserves; docking around game windows | layout, adapt, ruleMode, edge, reserveTop, reserveBottom, flexDock, companions, anchor | partly (role layouts, 17.0 layout): port the presets and rules |
| Map: readout, guide step, pin, pin direction/style, minimap companion, saved places, routes, labels, floors | guide, guideStep, showPin, pinDirection, pinStyle, miniGuide, mapPlaces, mapStops, mapPin, mapLabels | have (Planner pack): compare |
| Quest watch and quest filter | watchCount, watchFilter, questFilter | have tracker: compare |
| Route guide, arrival radius, itinerary, legs, reorder, sections, objectives, atlas | routeGuide, routeRadius | have (Planner): compare |
| Experience readout, hourly goal, interval trends, bands | experience, rateGoal, bandMetric | have parts: compare |
| Durability threshold, gear comparison | gearWear | have parts: compare |
| Focus marker, context tips, move grid | focusRing, hoverTips, snap | have parts |

## 3. Economy, crafting and bags (settings window tools)
Market, Supplies, Quotes, Basket, Offers, Errands, Allocation, Alternatives, Batches, Recipes, Pantry, Stock,
Stacks, Vault, Index, Ledger, BudgetBook, Funding, Goals, Trends, Bands, project Board and Tools, Kits.
16.2.1 has these jobs in the Gold and Workbench packs: **compare each; decision needed (see below)**.

## 4. Settings window and system
Hub (the 17.0 settings window), Menu, Search, Workspace, Showcase, Styles, Swatches, Reading, Access
(accessibility setup and inspector), Layers, Collections, Profiles, ProfileDesk, LegacyProfiles, Library,
Presets, FramePresets, Exchange, Transfer, Migration, Recovery, RestoreView, Profiler, Performance, Pressure,
Benchmarks, RuntimeReport, Stability, Compatibility, Installation, Overview, Preflight, Retest, Rehearsal,
Transitions, Checks, ClientReport, Trial. Text size, high contrast, plain view, rendering quality, motion,
queue budget, target FPS, menu density.
16.2.1 has its own settings window, profiles, accessibility, performance and problem reports: **compare each**.

## Decision (the user, 1 January 2027): 17.0 replaces 16.2.1
Where both do a job, 17.0's version takes its place. How it is built:
- The 17.0 build ships inside Fantasy Glass UI's three core folders (at first as three folders of its own): its core
  files in FantasyGlassUI/Remastered, its studio in FantasyGlassUI_Options/Remastered and its words in
  FantasyGlassUI_Locales/Remastered.
  Its art sits in FantasyGlassUI/ where its code looks for it. It runs under its own global, FantasyGlassUI17,
  so the two never share a table; its key bindings are FANTASYGLASSUI17_*.
- /fgui belongs to the core: the bare /fgui, /fgui setup, studio and hud open 17.0's; a command the core does
  not know goes to 17.0; /fgui classic opens the 16.x settings window; /fgui17 reaches 17.0 directly.
- Replaced: 16.x unit frames, party, raid frames and player cast bar stand aside (ConflictFor) while 17.0's HUD,
  party rows, raid roster and player cast are on (on as they come, since they now replace 16.x's), and the
  game's own frames for them are put away (Park17), as 16.x put them away for its own.
- Kept: every 16.x feature 17.0 does not have (bags, chat, minimap extras, tooltips, bars, packs, commands).
- Its old-function fallbacks that Forever lacks were removed (C_ActionBar, C_Container, C_Item paths stay).
- Next: the economy and crafting tools (section 3) against the Gold and Workbench packs, and the 16.x remaster
  pieces that now sit on frames which stand aside (bezels, the 17.0 layout, the welcome): retire or move them.

## Status on 1 Jan 2027 (after the "do everything, and retail" round)

- Done: RC labels removed; 17.0's own boss and arena frames (Gameplay/Opponents.lua); the earlier remaster's
  leftovers retired (bezels, LAYOUT17, Welcome17/Preview17, `/fgui layout17`, `/fgui welcome`); 17.0 art on action
  buttons, tooltips, the minimap and the debuff row (Look17Art.lua); the setup offers the 16.2 import; the port's
  words translated; retail compatibility (ns.IsRetail, ns.RETAIL_OFF, tests/retail_audit.py, both interfaces in every
  TOC); docs and site.
- Off on retail: the swing timer; the Planner pack and everything that needs it.
- Still unverified: everything in a live client (Forever and retail), 17.0 boss/arena frames in a real fight.
- Known gaps: the 17.0 boss and arena frames have no cast bar; boss and arena frames share slots.
- specs/2027-01-01-fgui-17-design.md describes the earlier remaster and is kept as history only.
