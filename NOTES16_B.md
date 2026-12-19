# 16.0 batch B: the look and Signature designs (core)

New files: `FantasyGlassUI/SignatureThemes16.lua` (designs, day and high-contrast versions, mixes; loads after SignatureThemes.lua),
`FantasyGlassUI/Signature16.lua` (everything that wears them; loads last), `FantasyGlassUI_Locales/Locales16_B.lua` (121 lines in 8 languages),
tests `tests/dev156/B_16_signature_designs.lua` and `tests/dev156/B_16_signature_runtime.lua`.
Small edits: SignatureThemes.lua (art folder per design, per-part art for mixes, mixes grouped with "Your themes"), Companion.lua (exports the
minimap rings), UnitFrames.lua (per-frame portrait style, design emblem), Core.lua (defaults), Options Categories.lua / FeatureList.lua.
Test changes: `tests/theme_quality.py` also reads SignatureThemes16.lua; `tests/theme_shots.json` +15 pictures (additions only, none changed);
`tests/smoke.py` built-in theme count 205 -> 220 (smoke not run here; the lead should run it).

## Ideas
1. Signature designs everywhere: **Done.** Every game window and tooltip the core already paints (ns:PaintPanel: spellbook, world map,
   character window, tooltips...) gets the design's corners (Fantasy: corner art; Glass/Celestial: the design's star) and a divider along the
   top and bottom rim (windows only). Fantasy windows that already wear corners keep theirs. Switch `sigEverywhere16`.
2. Design mixer: **Done.** `/fgui theme mix` or the "Mix your own design" button: rims, bars and corners each from any Signature design, colours
   from any design or the theme worn; saved by name in `db.sigMixes16`, registered as `M16:<name>` and listed under "Your themes". Delete in the
   same window. No share code for mixes (the theme card shares its colours as a normal theme code).
3. Five more designs a family: **Done.** Glass: Amethyst, Jade, Smoked Topaz, Ruby, Moonstone. Fantasy: Arcane Library, Frostforge, Sunforged,
   Bloodthorn, Drowned Relic. Celestial: Comet, Moonrise, Zodiac, Twilight Tide, Forest Stars. Each borrows an existing design's art folder
   (recolour via its own palette/accent), with material, corner, font, description and picker words. theme_quality: 217 themes, 0 problems.
   Design names are not translated (as the first fifteen); descriptions and words are.
4. Signature minimap rings: **Done** (tint). Ring in the design's second accent mixed with its rim, compass stars and Celestial orbit in its
   highlight. Switch `sigMinimap16`. The game's own compass texture is hidden by the add-on, so not touched.
5. Day and night pairs: **Done.** A computed day version (light panels, dark words, tested 7:1 / 4.5:1) of all 30 designs; `sigDayNight16`
   wears it 6:00-18:00 by the game's clock by swapping the palette only (the chosen design stays in db.theme). Versions are not in the picker.
6. Zone moods: **Done.** `zoneMood16`: rest / dungeon / raid / pvp / arena tints; each panel colour is brought back to its own luminance, so text
   contrast is unchanged (tested within 1%). Redraws wait for the end of a fight.
7. Theme preview on hover: **Already existed** (`themeHoverLive`, LookIdeas15.lua idea 131). Works with the new designs and versions; not changed.
8. "Why this looks off": **Done.** `/fgui theme lookoff` or button: parts whose switch is off, plus what hides Signature art (Manual/Minimal mode,
   high contrast, colour vision, strong Starcut, theme details, Starcut off, sigEverywhere16 off); a click opens the setting.
9. Per-character theme with account default: **Done** (extends ThemeLooks.lua's character theme, nothing duplicated; ThemeCharacter.lua is the
   accent/detail file and had no such feature). "Make this the account's theme" (`/fgui theme account`) stores root.accountTheme16; with
   `themeAccountDefault16` a character with no own theme, seen for the first time, is given it as its own at login.
10. Portrait sets per frame: **Done.** Cycles `portraitPlayer16`, `portraitTarget16`, `portraitFocus16`, `portraitParty16` (AUTO, 3D, 2D,
    CLASS, SIGNATURE = the design's star in the accent). "None" stays a general/frame-designer choice (no layout change from these rows).
11. Quiet mode: **Done.** `sigQuiet16`: Starcut strength fixed at 0.55 on Signature designs, sky loops stopped at a low alpha.
12. Theme card: **Done.** `/fgui theme card [name]` or button: name, family, words, 5-6 swatches with hex, share code, Copy code, design corners.
13. Splash / AFK / screenshot / level-up: **Done** from existing art. `sigSplash16` dresses the login splash (plus a design line), the AFK panel and
    the screenshot frame with the design's corners and divider; `sigLevelUp16` shows a 4 s card with the design star (no sound, no fade with
    Reduce motion). Per-design splash *art* (pictures) would need an artist.
14. Font pairs / combat text / sounds: font pairs **Already existed** (each design names a fontStyle with title + body; "Lettering follows the
    theme"); the new designs have theirs. Combat text in the design's font already existed (`combatTextFont`); **added** `combatTextSize16`
    (scrolling combat text size). `sigSounds16`: **Done**, five sets of the game's SOUNDKIT ids, one per design in turn, guarded when a kit is missing.
15. High-contrast Signature: **Done.** Computed high-contrast version of every design, same art; `sigHighContrast16` wears it (before the day version).
    Note: ns:IsHighContrast() stays false for these, so other high-contrast-only features do not switch with it.

Counts: done 13 (incl. partial wording on 4), already existed 1 (7), partly 1 (14: font pairs were already there).

## Switch keys (all default off / AUTO / GAME)
sigEverywhere16, sigMinimap16, sigDayNight16, sigHighContrast16, sigQuiet16, sigSplash16, sigLevelUp16, sigSounds16, zoneMood16,
themeAccountDefault16, portraitPlayer16, portraitTarget16, portraitFocus16, portraitParty16, combatTextSize16. Saved data: db.sigMixes16,
root.accountTheme16, root.accountSeen16. Section: Look and themes > Signature designs.

## Needs checking in game
- Game-window corner/divider placement on the spellbook, world map and tooltips (16 px / 9 px corners, 6 px rim lines).
- Day versions: the game's windows under a light Signature palette (LightPanels), and the swap at the 6:00 / 18:00 tick.
- SOUNDKIT names exist in the Classic Era client (IG_SPELLBOOK_OPEN, IG_ABILITY_PAGE_TURN, IG_QUEST_LOG_OPEN, U_CHAT_SCROLL_BUTTON...).
- CombatTextFont size change; zone mood tints are subtle enough; quiet mode stars stay still after fights.
- Real art wanted (not done): unique pictures for the 15 new designs, per-design splash art, minimap ring variants beyond a tint.
