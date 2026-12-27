# Website redesign: Night glass (direction A)

Mockup: "A · Night glass" on the canvas https://claude.ai/artifact/KU2n6FTN2hv4uju4eNSwqi (picked 27 Dec 2026).

## Intent

fantasyglassui.com should look as polished as the add-on: modern, dark, glassy, with the brand's gold and serif kept,
so a first-time visitor from CurseForge, Reddit or Discord trusts it and presses Download.

## Goals

- Every page (23 kinds, 2,052 pages in 9 languages) gets the new look through the shared shell and stylesheet.
- The home page is rebuilt to the mockup's layout.
- Nothing a visitor can do today is lost: every page, link, tool, anchor and old address keeps working.

## Non-goals

- No new pages, no rewritten copy beyond the home page's section order and a few new short headings.
- No change to how pages are built (build_site.py, page folders, make_i18n.py) beyond the shell markup.

## Anti-goals (a failure even if it looks good)

- Text that fails 4.5:1 contrast, or a control without a visible keyboard focus.
- Content that only appears through a scroll animation (today's blank "What sets it apart" problem).
- Anything loaded from another site (fonts stay self-hosted), or a heavier first load.
- A broken page at phone width (390 px).

## Approaches considered

1. **Restyle through the shared tokens and shell, rebuild Home only (picked).** base.css already drives every page
   through colour and shape variables; change those, restyle the shell's classes, give buttons and cards the new
   shape, and rebuild the home body. Fast, consistent, and every page's own content and scripts stay as they are.
2. Rebuild every page body to the mockup's markup. Most faithful, but weeks of work across 23 bodies and their
   scripts, with a high chance of breaking tools (theme maker, settings builder, search).
3. A new site generator. Throws away the build, the 9-language system and the checks for no gain a visitor sees.

## Design

**Colour.** Dark is the default for everyone (today it follows the system, so many visitors get light). Ground
#0a0c12, raised #10131b, glass panels rgba(255,255,255,0.04) with a 1 px rgba(255,255,255,0.09) edge. Text #e8ebf2,
dim #9aa3b5 (passes 4.5:1 on the ground). Gold #f1d38a for what you press; links stay a readable frost blue. The
light/dark button stays: light mode keeps today's checked light tokens, with the new shapes.

**Type.** Marcellus for h1/h2 only; body and UI move from Source Sans 3 to Inter (self-hosted woff2 from
@fontsource/inter, Latin, Latin Extended and Cyrillic, 400/500/600/700, OFL licence beside them). Korean and Chinese
keep the system font, as now. Bigger, airier headings (h1 up to 76 px, h2 46 px), body 16-17 px, line height 1.6.

**Shape.** Cut corners are retired: buttons are pills (999 px radius), cards 18-22 px radius, screenshots 14-22 px
with a soft shadow. The "cut" variable goes; any page CSS using it is moved to the radius.

**Header.** Sticky, see-through (rgba ground at 0.72 with a 14 px blur), thin bottom edge. Logo and name, the top
links, then a compact language button showing the code (EN, DE...) that opens the same language list as a menu
(the select stays for no-JS and is restyled to match), the light/dark button, and Download as the one gold pill. The
More menu and the phone menu button keep working as now.

**Footer.** One quiet row of the same links and the language list, dim text, a top edge.

**Home page,** in this order (all content visible without animation):
1. Hero: full-width game screenshot, darkened on the left, version pill, the headline with "cut like a gem" in
   gold, the line under it, Download and Try the themes, then the trailer slot as today.
2. Number strip: themes, switches, languages, Free (from the build's counts, never typed by hand).
3. What's in it: the mixed grid (Starcut frames large, Made for everyone, A sky that moves, Guide and Gold, Built
   for Forever only) with today's screenshots.
4. Try it here: the existing live theme picker (`#try`), restyled; family buttons as pills.
5. The before-and-after slider (`#look`), kept, restyled.
6. Optional packs: four cards linking to each pack's CurseForge page.
7. Newest version (`#new`), then the closing "Ready in two minutes" panel with Download and Discord.
Anchors #try, #why, #look, #guide-gold, #families and #new still land on a section (#why and #families point at
What's in it and Try it here). New strings go into the site's translations (site_tr.py, then make_i18n.py) in all 9 languages.

**Other pages** keep their bodies; they pick up the new colours, fonts, pill buttons, rounded cards and inputs from
the shared classes. Page CSS that hard-codes old colours or cut corners is updated so nothing looks half-old.

## Constraints

- Builds with `make_i18n.py` and `build_site.py`; passes `tests/sitecheck.py`, `tests/test_site*.py` and
  `tests/sitebrowser.py` (contrast, focus, width at 390 and 1280, old links) on every page.
- Fonts self-hosted; no outside requests. Respect prefers-reduced-motion.
- Version numbers are not touched. The site is served from docs/ on main, so it goes live only when this branch is pushed to main, after your OK.

## Left to the builder

Exact spacing values, the hover states, how each page's CSS maps to the new tokens, and the phone layout details,
as long as they follow the mockup and pass the checks.
