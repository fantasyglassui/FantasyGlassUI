# Website Night glass Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Give fantasyglassui.com the "A · Night glass" look on every page and rebuild the home page to the mockup.

**Architecture:** Restyle through the shared tokens and shell in `site-src/site/base.css` and `build_site.py`
(header, footer, fonts), sweep each page's own `style.css` for old colours and cut corners, and rebuild
`site-src/pages/home/` (body, style, script). One new pytest file pins the rules; the existing site checks pin the rest.

**Tech Stack:** Python 3 site builder, plain HTML/CSS/JS, pytest, Playwright (tests/sitebrowser.py).

**Spec:** `specs/2026-12-27-website-night-glass-design.md`

## Global Constraints

- Ground #0a0c12, raised #10131b, glass panel rgba(255,255,255,0.04) with 1 px rgba(255,255,255,0.09) edge, text #e8ebf2, dim #9aa3b5, gold #f1d38a for what you press.
- Dark is the default for everyone; light only when the visitor picks it (`data-theme="light"`), with today's light tokens.
- Marcellus for h1/h2 only; Inter (self-hosted, @fontsource/inter, Latin, Latin Extended, Cyrillic, 400/500/600/700, OFL licence beside it) for everything else. Korean and Chinese keep the system font.
- Buttons are pills (999 px radius); cards 18–22 px radius; no cut corners anywhere.
- Fonts self-hosted; no outside requests. Respect prefers-reduced-motion. Nothing on the home page is hidden until scrolled to.
- Every page, link, tool, anchor and old address keeps working; text 4.5:1; visible keyboard focus; works at 390 px.
- New words go into `site-src/site_tr.py` in all 9 languages, then `make_i18n.py`.
- No version change. Commits as DustyMouse with no co-author lines. Not pushed to main without the user's OK.

## Review Focus

1. A visitor with JavaScript off: the language select must still switch languages, and the phone menu must still be reachable.
2. Light mode picked by the visitor: every page's text keeps 4.5:1 and buttons stay readable (gold on white was fixed before; keep it).
3. Long German and Russian strings in the header and the home number strip: they wrap instead of overflowing at 390 px.
4. Old links (/#faq, /#themes, /?theme=...) still land where they did, and /#why, /#families land on a section.
5. A page whose CSS used `var(--cut)` or a `clip-path` corner still has a sensible shape once the variable is gone.

Each is pinned in `tests/test_site_night_glass.py` (Tasks 1–5) or by `tests/sitebrowser.py` (Task 6).

---

### Task 1: Inter, self-hosted

**Files:** Modify `site-src/site/base.css`, `site-src/build_site.py` (PRELOAD_FONTS); Create `site-src/site/fonts/inter-*.woff2`, `site-src/site/fonts/LICENSE-inter.txt`; Test `tests/test_site_night_glass.py`.

- [ ] Write `test_inter_is_self_hosted`: every `url(/fonts/...)` in base.css exists under `site-src/site/fonts/`; base.css declares `font-family: "Inter"` faces for weights 400, 500, 600, 700; `LICENSE-inter.txt` exists; `--body` starts with `"Inter"`.
- [ ] Run `PYTHONUTF8=1 pytest -q tests/test_site_night_glass.py` → FAIL.
- [ ] `npm pack @fontsource/inter` into a fresh scratch folder, copy the latin, latin-ext and cyrillic woff2 for the four weights and the licence; add the `@font-face` rules with the package's unicode ranges; `--body: "Inter", "Segoe UI", system-ui, sans-serif`; PRELOAD_FONTS uses `inter-latin-400-normal.woff2` (ru: `inter-cyrillic-400-normal.woff2`). Keep Source Sans 3 files only if a page still names them.
- [ ] Run the test → PASS. Commit.

### Task 2: Tokens, shapes and the shell's look

**Files:** Modify `site-src/site/base.css`, `site-src/build_site.py` (boot: light only when stored); Test `tests/test_site_night_glass.py`.

- [ ] Write `test_dark_first_tokens`: base.css `:root` sets `--ground: #0a0c12`, `--text: #e8ebf2`, `--dim: #9aa3b5`, `--gold: #f1d38a`; there is no `prefers-color-scheme: light` block; a `[data-theme="light"]` block holds the light tokens; `.btn` has `border-radius: 999px`; no `--cut` defined.
- [ ] Run → FAIL.
- [ ] Rewrite the tokens and the shared classes: `.site-head` sticky with `background: rgba(10,12,18,.72)` and `backdrop-filter: blur(14px)`; `.btn` / `.btn.line` / `.btn.small` pills; `.card` glass panel, 18 px radius; inputs and selects 12 px radius; `.eyebrow` small caps gold; h1 clamp up to 76 px, h2 46 px, Marcellus; body 16–17 px, line height 1.6; footer one quiet row. The mode button's pressed state follows the stored choice, dark when none.
- [ ] Run → PASS. Commit.

### Task 3: Compact language button

**Files:** Modify `site-src/build_site.py` (header), `site-src/site/site.js`, `site-src/site/base.css`; Test `tests/test_site_night_glass.py`.

- [ ] Write `test_language_button`: build Home in English and German (`build_site.header("home","en")`, `("home","de")`): the header still holds `<select id="lang">` with 9 options; holds `<button class="lang-btn"` showing `EN` / `DE` with `aria-haspopup="true"` and `aria-expanded="false"`; and a `<ul class="lang-menu" hidden>` of 9 links with `hreflang`.
- [ ] Run → FAIL.
- [ ] Render the button and menu; base.css hides the button and shows the select under `html:not(.js)`, the reverse under `.js`. site.js opens and closes the menu on click, Escape and outside click, moves focus to the current language, stores `fg-lang` as the select does today.
- [ ] Run → PASS. Commit.

### Task 4: Page CSS sweep

**Files:** Modify `site-src/pages/*/style.css` that use old colours, `var(--cut)` or `clip-path` corners; Test `tests/test_site_night_glass.py`.

- [ ] Write `test_no_cut_corners_left`: no file under `site-src/site/` or `site-src/pages/` contains `var(--cut)` or `clip-path: polygon`, and no page `style.css` sets a hex `color:` for body text outside a `[data-theme="light"]` or theme-preview rule (allow-list the theme maker's and gallery's painted previews by selector).
- [ ] Run → FAIL with the list of files.
- [ ] Replace each with a `border-radius` and the tokens. Keep painted theme previews (they show a theme's own colours).
- [ ] Run → PASS. Commit.

### Task 5: Home rebuilt

**Files:** Modify `site-src/pages/home/body.html`, `style.css`, `script.js`, `body.py` if it needs new values; `site-src/site_tr.py`; Test `tests/test_site_night_glass.py`.

- [ ] Write `test_home_order_and_anchors`: after `make_i18n.py` and `build_site.py`, `docs/index.html` has, in order, `id="hero"`, `id="facts"`, `id="why"`, `id="try"`, `id="look"`, `id="packs-home"`, `id="new"`, `id="ready"`; `id="families"` and `id="guide-gold"` exist (as anchors on What's in it / Try it here); `pages/home/script.js` has no `reveal`; `pages/home/style.css` has no `.reveal`; the facts show the build's counts (no digits typed in body.html besides `9`); `docs/de/index.html` has no `[[`.
- [ ] Run → FAIL.
- [ ] Rebuild the body to the spec's order: hero (screenshot background darkened left, version pill, h1, lede, Download + Try the themes, trailer slot), number strip (themes, switches, languages, Free), What's in it grid (Starcut frames large with `celestial-frames`, Made for everyone with an icon, A sky that moves `celestial-map`, Guide and Gold `glass-gold`, Built for Forever only with three ticks), Try it here (existing picker, pills), before-and-after (existing), packs (four cards to each pack's CurseForge page, from the same pack list the packs page uses), newest version, Ready in two minutes panel (Download, Discord), sister add-ons last. New strings into site_tr.py for de fr es ru pt it ko zh.
- [ ] Run → PASS. Commit.

### Task 6: Whole-site check

- [ ] `cd site-src && python3 make_i18n.py && python3 build_site.py`; commit the built docs/.
- [ ] `python3 tests/sitecheck.py` → 0 problems; `PYTHONUTF8=1 pytest -q tests/test_site*.py` → all pass; `python3 tests/sitebrowser.py` → 0 problems (contrast, focus, width at 390 and 1280, old links).
- [ ] Screenshot Home, Features, Themes, Get started, Changelog, Settings builder and German Home at 1280 and 390 in dark and light; look at each and fix what reads wrong.
- [ ] Commit; send the user screenshots and a preview; push only the branch.
