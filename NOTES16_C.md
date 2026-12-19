# 16.0 batch C: frames, nameplates and combat readability (core)

New files: `FantasyGlassUI/Readable16C.lua`, `FantasyGlassUI/Frames16C.lua`, `FantasyGlassUI/Combat16C.lua` (end of
FantasyGlassUI.toc), `FantasyGlassUI_Locales/Locales16_C.lua` (end of the locales toc), tests
`tests/dev156/C_16_readability.lua`, `C_16_frames.lua`, `C_16_combat.lua`.
Small hooks in existing files (one or two lines each): Skin.lua (ns:Font: the combat number size, a fixed halo's
black shadow), AccessMore145.lua (FillWordsPaint leaves a fixed halo alone), DamageMeter, ThreatMeter, Nameplates,
RaidFrames (numbers; range fade strength and test), UnitFrames (numbers; auras gathered then ordered by role),
MirrorBars, Timers, SwingTimer, MoveMode (PanelShowTick reads ns.PanelRulesNow16), NexusStorage16 (raidSort
choice "class"), Options Categories / FeatureList / Designer, Core.lua defaults, HealthNeeds.lua (regenerated).

## Per idea

1. Readability pass on numbers: **Done.** `numberHalo16` (default on: a restyle of what is already on). Damage and
   threat meter values, nameplate health, unit/party frame health and power (power only when it sits on its bar),
   raid frame status, breath (mirror) bars, timers and swing timer numbers are white with a black outline and a black
   shadow that survives refonts and theme changes; totem timers (the game's own cooldown countdown) get the outline.
   The 14.5 fill check (FillWords) no longer recolors these.
2. One combat number size: **Done.** Slider `combatNumSize16` (70 to 200%, default 100) in Frames and bars ›
   Numbers on frames; applies to the numbers above plus the cast bar timer and nameplate power, apart from the
   interface text size. Live (on letting go).
3. Focus frame and focus cast bar in Starcut: **Already existed.** UnitFrames.lua makes the focus frame with its cast
   bar (`cast = true`), and Skin.lua's SC_UNIT_KIND styles focus and focustarget as Starcut target frames. Nothing
   added. (Whether this client sets a focus at all is for the in-game check.)
4. Target of target as one line: **Done.** `totCompact16` (module, needs unitFrames). The small ToT frame stands down
   (unit watch off, hidden; out of combat only, else after the fight) and a line "> Name 85%" sits in the target cast
   bar's slot under the target frame, giving way while the target casts. Class or reaction color; "You" in the
   warning color. Hidden names are shown as given.
5. Out-of-range fade with its own strength and a test: **Done.** `rangeFade16` + slider `rangeFadeAlpha16` (10-90%,
   default 45 = the raid frames' old fade) + button "Test the fade" (`rangeFadeTest16`, 4 seconds). Party frames get
   the fade (they had none); raid frames use the same strength. Secret range answers go through SetAlphaFromBoolean.
6. Range dot placement: **Done.** Cycle `rangeDotPlace16`: where move mode put it / beside the target frame / under
   the screen centre / hidden (keeps working, alpha 0).
7. Aura filters by role: **Done.** `auraRole16`. Healer: debuffs the game's "HARMFUL|RAID" filter says you can
   remove come first on our unit/party frames, and the raid frames' single debuff icon shows one of those first.
   Tank: defensive buffs (list in ns.DEFENSIVE_AURAS16, matched by id and by name so every rank) come first. Uses
   the role chosen in the setup (ns.db.role).
8. Cast bar latency and spell school colour: **Partly.** Latency already existed (`castLatency`, CastBar.lua, its own
   switch). School colour is new, `castSchool16`, but this client keeps the combat log from add-ons
   (NextRuntime.lua's restricted events), so the school comes from a built-in list of cast-time spells
   (ns.SPELL_SCHOOLS16, every rank by name). Spells not on it keep the theme color.
9. Nameplate stacking per zone type: **Done.** `plateStack16` + four cycles (open world, dungeons, raids,
   battlegrounds/arenas): as the game has it / overlap / stack / stack spread out. CVars `nameplateMotion` and
   `nameplateOverlapV`, set only out of combat (else after the fight), originals kept in
   `ns.root.plateStackBefore16` (account-wide saved data) and put back when the switch is off. Overlaps with Game settings'
   "tweakPlateStack" (same CVar): use one or the other.
10. Combat clean screen: **Done** (extends what existed). Move mode already had "Show: only out of combat" per panel.
   `combatClean16` adds ns.COMBAT_CLEAN_PANELS16 (info bar, add-on data, quest tracker, XP bar, goals, add-on
   buttons, quest guide, travel, storage, open all, waypoint, flight timer) through the same rule, so protected
   panels only fade; a panel's own rule wins. No UI to pick the extra list beyond move mode's per-panel rule.
11. Low health edge: **Done.** `lowHealthEdge16`: thin 3px line plus a soft 14px band round the screen under 30%
   health, in the "bad" signal color (color vision modes change it), alpha in 1/20 steps, no animation or flashing.
12. Group frames: **Partly.**
   - Shapes per group (diamonds for player/target, slim party, raid tiles): **already existed** (Starcut per frame:
     starcutPlayer/Target/Party/Raid, the frame layouts and the raid designer).
   - Class-coloured rims for party/raid: **Done**, `raidClassRim16` (our own 1px lines on a layer above the bars,
     made out of combat; colors follow at once).
   - Role marks at a chosen corner: **Done for raid frames**, cycle `roleCorner16`. Party frames' role badge (14.0
     frame badges) not moved.
   - Raid sorting by group/role/class: group/role/name **existed**; **class added** (`/fgui raidsort class`, the
     settings cycle and the designer). Outside combat as before.
   - Pet frames follow owner: **already existed** for party pets (anchored beside their owner's frame). Not added for
     the player's own pet frame (it is a movable panel of its own).
   - Absorb/incoming heal: **already existed** (`ufForecast` in BarExtras.lua; raid frames' incoming heals).
13. Nameplates: **Already existed.** Starcut plates per design with Starcut off per plate kind (starcutPlates),
   quest marks (`plateQuest`), target emphasis (`targetOutline`, `tweakPlateTarget`, `tweakPlateDim`; the rim is not
   a glow), cast bars under plates already wear Starcut's cut (Nameplates.lua `bar.scKind = "plates"`). Nothing added.
14. Accessibility: **Done.** Test `tests/dev156/C_16_readability.lua` checks every number over a bar against fill AND
   track at 4.5:1 (every theme's bg/plate/border, accents, class, power and signal colors and an 11x11x11 RGB grid:
   114k pairs, worst 4.58:1), and that each such number is handed to ns.HaloNumber in its source. Sound cues with the
   game's sound kits, each a switch: `cueLowHealth16` (RAID_WARNING), `cueAggro16` (ALARM_CLOCK_WARNING_3),
   `cueKickReady16` (MAP_PING; your class's interrupt coming off cooldown in a fight), plus a "Hear the game's sound
   cues" button. With the 15.0 `combatCues` on, its own low health and aggro sounds play instead.

## Switch keys added (Core.lua defaults)
numberHalo16 (true), combatNumSize16 (100), totCompact16, rangeFade16, rangeFadeAlpha16 (45), rangeDotPlace16
("MOVE"), auraRole16, castSchool16, plateStack16, plateStackWorld16 ("GAME"), plateStackDungeon16 ("STACK"),
plateStackRaid16 ("OVERLAP"), plateStackPvP16 ("SPREAD"), combatClean16, lowHealthEdge16, raidClassRim16,
roleCorner16 ("TOPLEFT"), cueLowHealth16, cueAggro16, cueKickReady16. All off but numberHalo16 and the choice
values. Look and sound switches are in FeatureList's NO_PRESET (never turned on by a feature preset).

## Needs checking in game
- The halo on light themes (white numbers over pale fills) and on the Starcut meters; totem countdown outline.
- The ToT line in the cast bar slot under Starcut (the cast bar sits a little lower there).
- Class rims on Starcut-cut party and raid cells (a square 1px rim over a cut shape may look off).
- That `nameplateOverlapV` exists on this client (if not, SPREAD acts as STACK).
- The three sound kit IDs on this client; the interrupt list (Earth Shock rank 1, Shield Bash vs Pummel).
- No new art.
