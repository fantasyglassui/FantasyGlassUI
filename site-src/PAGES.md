# The site's pages

How fantasyglassui.com is put together from 13.0 on, for whoever builds or changes a page. Every page is the
shared shell (head, header, footer) around the page's own body. The shell belongs to the site base (W1); each body
belongs to the team that fills it. **One page is one folder, and nobody edits another team's folder.**

    python3 site-src/make_i18n.py     # the words in 9 languages (site/i18n/, from site_tr.py and the add-on)
    python3 site-src/build_site.py    # every page in every language into docs/
    python3 tests/sitecheck.py        # every page, its cards and the sitemap, the plan page and the feed (on a committed tree)
    python3 tests/sitebrowser.py      # every page in Chromium at 390 and 1280 px: contrast, focus, width, old links

## The pages

| Page | Folder (its body) | English | Other languages | Team |
|---|---|---|---|---|
| Home | `pages/home/` | `/` | `/de/` | W2 |
| Features | `pages/features/` | `/features/` | `/de/features/` | W2 |
| Themes | `pages/themes/` | `/themes/` | `/de/themes/` | W2 |
| Guide and Gold | `pages/guide-and-gold/` | `/guide-and-gold/` | `/de/guide-and-gold/` | W3 |
| Get started | `pages/get-started/` | `/get-started/` | `/de/get-started/` | W2 |
| Changelog | `pages/changelog/` | `/changelog/` | `/de/changelog/` | W3 |
| Roadmap | `pages/roadmap/` | `/roadmap/` | `/de/roadmap/` | W3 |
| Accessibility | `pages/accessibility/` | `/accessibility/` | `/de/accessibility/` | W3 |
| How-to pages (5) | `pages/guide-and-gold/<name>/` | `/guide-and-gold/<name>/` | `/de/guide-and-gold/<name>/` | W3 |
| Press kit | `pages/press/` | `/press/` | `/de/press/` | W3 |
| World map | `pages/map/` | `/map/` | `/de/map/` | W3 |
| Theme gallery (14.0) | `pages/gallery/` (`gallery.json` holds the themes; `media.json` the theme of the month, pictures and videos) | `/gallery/` | `/de/gallery/` | W3 |
| Studio layouts (14.0, the community marketplace) | `pages/marketplace/` (`catalog.json` holds the codes; `catalog.py` checks them, as strictly as the add-on) | `/marketplace/` | `/de/marketplace/` | W3 |
| Help with translations (14.0) | `pages/translate/` (reads `FantasyGlassUI_Locales/Locales.lua`; needs lupa) | `/translate/` | `/de/translate/` | W3 |
| Theme contrast (14.0, hidden: not in the top row; linked from the Themes page and the gallery's guide) | `pages/contrast/` (the numbers from `FantasyGlassUI/Core.lua` through `tests/theme_quality.py`, at build time) | `/contrast/` | `/de/contrast/` | W2 |
| A page for each theme (14.5, hidden: linked from the Themes page's chosen theme) | `pages/theme-page/` (one folder for all of them; `lang_meta.py` lists a page per theme in `site/data.js`) | `/themes/glass-frost/` | `/de/themes/glass-frost/` | W2 |
| Known issues (14.5, in the footer) | `pages/known-issues/` (`issues.json`, from the GitHub issues labelled known-issue by `tools/known_issues.py`: run it before each publish; (15.0) `crash_free.json`, error-free sessions by version, from `tools/crash_free.py`) | `/known-issues/` | `/de/known-issues/` | W3 |
| Feature tour (15.0, in the footer; linked from Get started) | `pages/tour/` (`tour.json`: the steps, their screenshots from `site/shots/` and the numbered spots, x and y in percent) | `/tour/` | `/de/tour/` | W3 |
| Beta testers (15.0, in the footer; linked from Get started's beta box) | `pages/beta/` (whether a beta is out comes from the git tags at build time) | `/beta/` | `/de/beta/` | W3 |
| Settings builder (15.0, in the footer) | `pages/settings-builder/` (the switches from `site/features.json`, their defaults and the theme keys from `FantasyGlassUI/Core.lua`, read at build time; the code is a profile string, `SUI1!`) | `/settings-builder/` | `/de/settings-builder/` | W3 |
| Plugin API (15.0, in the footer) | `pages/plugin-api/` (from `FantasyGlassUI/API.md` at build time, in English in every language) | `/plugin-api/` | `/de/plugin-api/` | W3 |
| Search (15.5, in the footer and under More) | `pages/search/` (the index is written into the page at build time; switches and commands from `site/features.json` in the browser) | `/search/` | `/de/search/` | W3 |
| Guide gallery (15.0, in the footer; linked from Guide and Gold `#guides`) | `pages/guides-gallery/` (`guides.json` holds the guides and their share codes, each checked line by line by `body.py` with Guide and Gold's `check_guide`; the examples are made by `tools/guides_gallery_examples.py` from the add-on's own guides, needs lupa) | `/guides-gallery/` | `/de/guides-gallery/` | W3 |
| Plan page | `plan/` (`plan_page.py`) | `/plan/` (every language inside it) | | W3 |

The languages are en, de, fr, es, ru, pt, it, ko and zh (`/de/`, `/fr/` ... `/zh/`). The list of pages, their
names and descriptions are in `lang_meta.py` (`PAGES`); the top row shows them in that order (Accessibility is in
the footer instead).

What each body holds now: the old long page's parts were moved where they belong, so a team fills and polishes
rather than starts from nothing.
- Home (W2, `pages/home/body.py` around `body.html`): the hero with the trailer slot (below), Try a theme (`#try`,
  nine themes from `FG_THEMES` painted live, and wearing one on the site), what sets it apart (`#why`), the
  before-and-after with the screenshots (`#look`), the Guide and Gold teaser (`#guide-gold`), the three families
  (`#families`) and the newest version (`#new`).
- Features (W2): every switch from `site/features.json`, a section at a time from the list on the left
  (`/features/#s-bags-and-bag-rules` opens one) or one search across all, and the fair comparison with ElvUI and the
  game's own interface (`#compare`). Each line in the comparison is checkable: Fantasy Glass UI's from its code
  (`CONFLICTS` and `ns.OTHER_UIS` in the add-on) and wiki; ElvUI's and the game's only where anyone can see it.
- Themes (W2): the gallery with wearing a theme on the site (`#themes`), and the theme maker (`#maker`).
- Get started (W2): the guided tour (install, the setup `#setup` with "Coming from another UI?", a theme, three
  things to try), the help box, one search across the questions (`#faq`) and the commands (`#commands`), and the
  common problems (`#problems`).

### The trailer (Home)

The hero's right side takes the 13.0 trailer from `site-src/site/video/`; `pages/home/body.py` looks there at build
time and the files are served at `/video/`:

    video/trailer.webm     the loop, sound-free (VP9; offered first)
    video/trailer.mp4      the same loop for browsers without WebM (H.264)
    video/poster.jpg       its first frame: shown until the loop plays, and whenever it doesn't (sets the size)
    video/captions.json    the captions: cue times and English lines (below); the build makes captions-<lang>.vtt

- With a video: a muted, looping `<video>` that downloads nothing but the poster until it scrolls into view, plays by
  itself only when the reader has not asked for reduced motion, pauses when scrolled away, and has a visible
  play/pause button (its label says which). Under reduced motion it waits for the button.
- With only `poster.jpg`: the poster as a still. With nothing there (now): the drawn Starcut frames, as before.
- Keep the files small (a few MB); add them with `git add site-src/site/video/` and rebuild. No other change is
  needed.

#### Captions, once the trailer is cut

The captions come from one file, `site/video/captions.json`, like every other word on the site. It ships with an
empty cue list (`"cues": []`), and while it is empty no caption file and no `<track>` is made. To fill it:

1. Watch the cut and write one cue per line shown, in English, with its start and end in seconds from the start of
   the trailer (decimals are fine; a cue may not start before the one above it ends; `\n` breaks a line):

       {"_translate": ["text"], "cues": [
         {"start": 0.0, "end": 2.8, "text": "Your whole interface in one look"},
         {"start": 2.8, "end": 6.0, "text": "A route planner for levelling"}
       ]}

2. Run `python3 site-src/keys_all.py && python3 site-src/make_i18n.py`: the new lines are listed as missing. Add
   them to the Home block of `site_tr.py` in all 8 other languages (German in "du"), and run `make_i18n.py` again.
3. Run `python3 site-src/build_site.py`. It writes `/video/captions-<lang>.vtt` (WebVTT) for all 9 languages, and
   the video gets a `<track kind="captions">` for each, labelled with the language's own name, with the page's
   language on by default (a reader can pick another from the player's captions menu). The build stops on a cue
   with no translation, or one whose times are wrong.

`python3 -m pytest tests -q -k site_captions` checks that a sample file makes valid WebVTT in every language.

- Theme gallery (14.0, `pages/gallery/media.json`): the theme of the month (by month number, a theme's English name from
  `site/data.js`; the build shows its month's, the page the reader's), the pictures of Starcut and the chat bubbles, Starcut
  off and on, and the videos. **Each picture is an illustration** (`site/shots/illus-*.webp`, drawn by
  `tools/site_illustrations.py` from the add-on's own art and colors, stamped ILLUSTRATION and captioned so) until a
  screenshot from the game is put in its place: add `site/shots/<name>.webp` (with `-480` and `-800`) and give its
  name as that picture's `"shot"`; the caption then says Screenshot from the game. A video says Coming soon until its
  `"url"` is filled in (a `"file"` in `site/video/` also plays it on the page). The press kit shows the same pictures,
  and the animated Starcut banner (`pages/press/files/`, the SVG by hand, the GIF by the same tool). An image card of
  any theme is drawn in the browser (`script.js`, canvas to PNG). (15.5) Votes are thumbs-up on GitHub issues, counted at build time (see 15.5 below).
- Theme contest (14.0, on the gallery, `#contest`): a prompt for each month in `media.json` (`"contest"`, by month
  number, the same every year; the build shows its month's, the page the reader's). Entries are posted in #themes on
  Discord; the owner adds the month's winner to `gallery.json` like any entry, with `"contest": "YYYY-MM"` (the month it
  won), and its card gets a Contest winner badge with that month's prompt, and a line under Winners. No server, no voting.
- Theme contrast (14.0, `pages/contrast/`): every theme with fixed colors in `site/data.js`, with its words, quieter
  words and rim against the panel, worked out at build time from the add-on's own colors by `tests/theme_quality.py`
  (the same sums as the release check); the table sorts in the browser. The Themes page's maker (14.0) also makes a
  theme from a picture (read in the browser on a canvas, never uploaded) and shows its preview with Starcut (the
  family's corner cut and a gem, with a switch).
- Studio layouts (14.0, `pages/marketplace/`): reviewed codes for the add-on's Studio, a dashboard layout (`FGN1;L;...`)
  or an animation (`FGN1;A;...`), pasted in the game in `/fgui nexus` (the Community marketplace window, which prints this
  page's address). Its own page, linked both ways with the theme gallery. Every entry in `catalog.json` is checked by
  `catalog.py` (`read_catalog`, `valid_code`: the same limits as `FantasyGlassUI_Workbench/NexusExchange.lua`; never loosen
  them, `tests/test_site_marketplace.py`) and a bad one stops the build; the checked list is also served as
  `/marketplace/catalog.json`. An entry's title and description are shown translated when `site_tr.py` has them
  (Studio layouts block), otherwise in the author's English, marked `lang="en"`. No uploads: entries are added by hand.
- Changelog: built from the repository's `CHANGELOG.md` by `pages/changelog/body.py` (anchors `#v12-4-1` as before).
  (14.5) Each line links the switches and commands it names, from `site/features.json`: a switch's label or key to
  its row on Features (`/features/#k-bubbleMotion` opens its section with the row lit), a command to the commands on
  Get started (`/get-started/#cmd=bubblemute` searches for it). The feed keeps plain text. The game's patch notes
  window has an On the website button with the address of the newest release it shows.
- Help with translations (14.5): a column and a filter for the phrases new or reworded since the last release tag
  (`git describe`), with a New tag on each.
- Words waiting for translation (14.5): a phrase listed in `specs/plans/phrases/*.json` with an empty `{}` shows in
  English in every language until `site_tr.py` has it; the build says how many. Any other untranslated word still
  stops the build.
- Accessibility: `pages/accessibility/body.py`, the text of the old page (anchors `#seeing-color` and so on as before).
  (15.0) `#stories`: How players set it up, from `stories.json`: each a need, a title, a text and the switches it
  uses (linked to Features). An entry without `"by"` is an example we wrote and says so; a player's own story (sent on
  Discord or by email, with their leave) gets their name in `"by"`.
- Guide and Gold: the planner, Questie, gold, the hints, links to the five how-to pages and to the plan page (/plan/).
  Also a short tour (six steps, each outlining a part of the page; `#tour` and its steps in `#tour-steps` in
  `body.html`, run by `script.js`), and an example route (`#example`): the first `ok` plan code in
  `tests/plan_codes.txt`, read in the browser by the plan page's own reader (`plan/reader.js`, which `body.py`
  serves at `/assets/plan-reader.js`) and drawn zone by zone with its steps to tick.
- The plan page's route map: once a plan is shown, the page loads the world map's own Leaflet, `tiles/meta.json`,
  `tiles-have.json` and tiles from `/map/` (nothing is copied, nothing is asked before a plan is shown, and only this
  site is asked), plus `/plan/zones.json`, which `plan_page.py` writes from the game's map table with
  `tools/plan_zones.py` (per zone: pixel = a + b × the in-game coordinate / 100, the same sums as `tools/map_markers.py`;
  a zone that comes without its UiMapID is found by its English name). Steps are numbered pins by kind, joined in
  order, with a ring on the current step; chips fit the view to the whole route or one zone; steps with no known place
  are named in a note under the map, with the credit line. A zone the world map does not have (an island on its own
  game map, such as Zephras Isle) gets a panel under the world map, with a line saying so: a small Leaflet map of its
  own zone map art (`/map/zones/`, above) with the same pins, line, popups and current-step ring, credited to
  Blizzard; or, with no art for it (or when the art does not load), the zone sketch. When no step is on the world
  map, only those panels show (never an empty world map); a zone's chip scrolls to its panel. The wheel and (on a phone) one finger move the page until
  the map is clicked or tapped. `tests/plan_map_points.json` is the sample plan the checks place at known pixels.
- The zone sketches, in the example route and on the plan page only when the world map's tiles cannot be loaded (or
  for a zone off the world map with no art of its own): one
  drawer, `plan/map.js` (inline in the plan page, `/assets/plan-map.js` for Guide and Gold). Each map is fitted to its zone's stops (one scale across and down, never
  closer than about 8 units of the zone's 0-100 map on a phone), its height follows them (150-420 px), and markers that
  would touch fan out around the spot or join into a run ("9–14"). A faint grid and N for north; no game map art.
  Markers are buttons named by their steps, and a step's number in the list is a button to its marker. Its words are
  in the Guide and Gold block of `site_tr.py`; `plan_page.py` copies them into the plan page (`MAP_WORDS`).
- Roadmap: drawn from `pages/roadmap/roadmap.json`; change an idea's status there (no dates).
  An in-progress idea may carry a `preview` (what it will do, in a player's words), a `sketch` (a small text sketch:
  `{"kind": "steps" | "list", "title": ..., "lines": [{"text": ...}]}`) and an `after` line; those ideas then show in a
  "Coming in <version>" section under Ready (`/roadmap/#coming-13-5`), marked as not out yet, with no date. Home
  (beside the latest version) and the Changelog (under its heading) link the first such section in one line, made by
  `coming_link()` in `pages/roadmap/body.py`. For a later release, give its in-progress ideas a preview; once they
  are out (status `ready`), the section and the links go by themselves.
- Changelog: also writes `/feed.xml` (RSS, linked in every head and footer). Until CHANGELOG.md has a `## 13.0.x`
  heading, a marked 13.0 stand-in ("Coming soon") stands at the top and stays out of the feed.
- (14.5) Pages made from one folder: an entry in `PAGES` with `"dir": "<folder>"` takes its body, style and script from
  `pages/<folder>/` instead of `pages/<slug>/`; `ctx.page` is its entry, and when the folder's `body.py` has
  `head_words(ctx)`, that gives its title and description. Each theme's page (`/themes/<family>-<name>/`, the same
  slug as the Themes page's `?theme=` links) is made so from `pages/theme-page/`: its look painted from its colors, the
  command that puts it on in the game, its theme code (the gallery's `code_of`), a link that opens it in the theme
  maker, its contrast numbers and an image card drawn in the browser. Its words are a few templates (`TITLE`, `DESC`
  and the page's double-bracketed phrases), the family names, the theme descriptions (`THEMES` in `site_tr.py`) and
  the theme names the add-on translates (`Locales.lua`); a theme added to `site/data.js` gets its page by itself.
  `tests/sitebrowser.py` opens only the first of them (`"sample": True`).
- A page can sit in a sub-folder (`pages/guide-and-gold/duo/` is `/guide-and-gold/duo/`); a data file with
  `"_translate": ["title", "text"]` has those fields listed for translation by `keys_all.py`.

- World map (W3, `pages/map/`): Kalimdor and the Eastern Kingdoms in one map to drag and zoom, drawn with Leaflet 1.9.4
  (from npm, served from `/map/leaflet/` with its licence; nothing comes from another site), on `L.CRS.Simple`. Its
  files are in `pages/map/files/` and served at `/map/`:
  - `tiles/{z}/{y}/{x}.webp` and `tiles/meta.json` (`width`, `height` of the whole map at `maxZoom`, `tileSize`, `sea`):
    the map art (Blizzard's, from OpenMap's MapZones textures, with Santiago Reyes' painted gap fills). The page reads
    meta.json when it loads, so a new tile set only needs the folder replaced (delete the old one first). The build
    writes `/map/tiles-have.json`, the tiles there are, so open sea (no tile) is never asked for.
  - `markers.json`: the places, `[{"name": "...", "category": "...", "coords": [x, y], "description": "..."}]`, with
    `x, y` in pixels from the top left of the whole map at `maxZoom`. Made by `tools/map_markers.py` from OpenMap's
    data and the game's map table in `tools/mapdata/` (run it again after changing those). Each kind (category) gets a
    button to show or hide it; Zones and Dungeons show at first (`ON` in `script.js`). A place's name and description
    are plain text (never HTML) and stay in English; a new kind's name goes in `kindName` in `script.js` and in the
    World map block of `site_tr.py`.
  - `zones/<UiMapID>.webp`: zone maps for places off the world map (an island on its own game map, such as Zephras
    Isle, `zones/2521.webp`): the game's own zone map, the standard 1002 x 668 layout, served at `/map/zones/`. The
    world map page does not show them; the plan page draws a plan's steps in that zone on it (a step's 0-100 x, y
    straight across and down the picture). Dropping a picture in is all it takes: `tools/plan_zones.py` lists every
    one in `/plan/zones.json` (`images`) on the next build. Give the zone's English name in `OFF_NAMES` there too, for
    codes that name the zone without its UiMapID.
  - To add a place by hand: open `/map/?pins`, click the spot, and copy the line the pin helper shows into
    `markers.json` with its name, category and description. Then build; `tests/sitecheck.py` checks every place.

Old links keep working: on Home, `/#features`, `/#themes`, `/#maker`, `/#commands`, `/#faq` and `/#start` (and the
same under `/de/` and so on), `/?theme=...` and `/?code=...#maker` open the page that now has that part (a small
script at the top of Home's head; `#look` and `#new` stay on Home). `?lang=de` on any page opens that page in German.
So keep those ids (`themes`, `maker`, `faq`, `commands`, `look`, `new`) on the parts that carry them.

## A page's folder

    pages/<slug>/
      body.html     the page's body, in English with [[...]] around every word to translate   (or body.py, below)
      style.css     optional: the page's own styles, put inline in its head, after the shared ones
      script.js     optional: the page's own script, served as /assets/<slug>.js, run after the shared one (defer)
      page.json     optional: {"data": true} also loads /assets/data.js (window.FG_THEMES, window.FG_NEWS);
                    {"noindex": true}; {"head": "<link ...>"} adds a line to the head (an RSS link, say)
      files/        optional: files served at the page's English address (/press-kit/logo.png, say)
      *.json, *.py  the page's own data, read by its body.py or its script

`body.py` instead of `body.html`: a page made from data defines `def body(ctx)` and returns the body's HTML (the
same markers work in it). `ctx.lang` is the language, `ctx.T("English")` translates, `ctx.F("Version %s", v)`
fills in, `ctx.url("features")` is a page's address in this language, `ctx.repo` is the repository's folder,
`ctx.version` the add-on's version and `ctx.values` the shared values below. It may also define
`def extra(out_dir, values)`, called once per build, to write files of its own (an RSS feed at `out_dir + "/feed.xml"`).

The body goes inside `<main id="main">`, between the shared header and footer. It has exactly one `<h1>`. Use
`<div class="wrap">` (or `wrap narrow`) for the page's width. Start it with an HTML comment naming the page.

### Words

- Every word a visitor reads is in all 9 languages. In a body, write the English inside `[[` and `]]`:
  `<h2>[[Asked often]]</h2>`, `alt="[[The bag window]]"`. The build puts in the translation from `site_tr.py`, and
  stops with a list of any phrase that has none.
- Add your page's new words to `site_tr.py`, **inside your page's own block** at the end of the file
  (`# -- Home (W2)`, `# -- Roadmap (W3)` and so on): English, then de, fr, es, ru, pt, it, ko, zh. Keep inline markup
  (`<code>`, `<b>`, `<a href="...">`) exactly the same in every language. German says "du" (and "Anleitung" for the
  guide); the tests check it.
- A link to another page inside a translated sentence, such as `<a href="/changelog/">`, is turned into the
  language's own address by the build (`/de/changelog/`).
- Words a script writes: `FG.L("Copied")`, `FG.F("Show all %d", n)`. They come from `/i18n/<lang>.json`, so wrap your
  first draw in `FG.ready(fn)` (or draw in English and again in `FG.ready`). They also go in your block in `site_tr.py`.
- Then run `python3 site-src/keys_all.py && python3 site-src/make_i18n.py`: the last line lists any phrase still
  missing.

### Shared values

Write these in a body (or in `body.py`'s output); the build fills them in:

| | |
|---|---|
| `{{status}}` | the status line: version, last update, the WoW: Forever build it is checked against, and a link to the source |
| `{{version}}`, `{{version_short}}` | the add-on's version, from `FantasyGlassUI.toc` (12.4.1, 12.4) |
| `{{updated}}` | the day `CHANGELOG.md` last changed (from git) |
| `{{forever}}` | the WoW: Forever client it is checked against (from `tests/forever_api.json.gz`) |
| `{{themes}}`, `{{switches}}`, `{{commands}}` | how many, from `site/data.js` and `site/features.json`; never type a count: they work inside translated words too (`[[{{themes}} themes]]`, with `{{themes}}` in each translation), and `{{themes}}` in Home's `META` in `lang_meta.py` |
| `{{url:<slug>}}` | a page's address in this language: `href="{{url:themes}}"` |
| `{{lang}}` | the language's code |
| `{{curseforge}}`, `{{discord}}`, `{{github}}`, `{{contact}}` | the addresses (the contact is email-forwarding@fantasyglassui.com) |

### Screenshots

`<fg-shot name="glass-bags" alt="[[The bag window]]" sizes="(max-width: 900px) 100vw, 560px" class="cut">` becomes
an `<img>` with every size there is of `site/shots/glass-bags.webp` (`-480`, `-800`, `-1600` and the full one) in
its `srcset`, its width and height, and `loading="lazy"`. Add `eager` to the one picture at the top of a page.
Any other attribute (`id`, `class`, `draggable`) is kept. A new screenshot goes in `site/shots/` as `<name>.webp`
with smaller copies `<name>-480.webp`, `<name>-800.webp` (and `<name>-1600.webp` when the full one is wider).

## The shared look (`site/base.css`)

Colours follow the roadmap's ruling ("Colours (23:07)"): a neutral dark ground, **gold for everything you press**,
**frost blue for links only**, eyebrow labels in dim gold, line-only cards, and a light mode with a darker gold.
A page uses the tokens and never sets a colour of its own for text on the ground; then light mode, dark mode, a
worn theme and the contrast check all keep working. Light mode redefines every token; `.night` keeps a part dark in
both (Home's hero over a screenshot).

Tokens (dark / light):

| Token | Dark | Light | For |
|---|---|---|---|
| `--ground` | #12141a | #f4f5f8 | the page |
| `--bar` | #14161d | #ffffff | header and footer |
| `--band` | #15181f | #eceef3 | a full-width band (`.band`) |
| `--card` | #181b22 | #ffffff | a filled box, sparingly (`.card.filled`) |
| `--shot` | #1c2029 | #e3e6ed | behind a screenshot while it loads |
| `--raised` | #1e222b | #ffffff | a raised control (a chip, a select) |
| `--rule` | #22262f | #dde0e7 | dividers |
| `--line` | #2c313c | #c9cdd8 | card outlines |
| `--edge` | #6b7287 | #767d8f | the outline of a field or a select (3:1) |
| `--text` | #e7e9f4 | #15171e | text |
| `--dim` | #a4abc7 | #454b5c | second text (ledes, descriptions) |
| `--faint` | #8a91b0 | #5b6173 | small print (still AA) |
| `--nav` | #c3c8dc | #2f3442 | the top row's links |
| `--gold`, `--gold-hover` | #f0c66b | #80560a | buttons, chips, what you press |
| `--on-gold` | #14110a | #ffffff | text on gold |
| `--eyebrow` | #c9a85a | #7a5512 | small labels above headings |
| `--frost`, `--frost-hover` | #8fd3ff | #1a5fa0 | links |
| `--focus` | #ffffff | #15171e | the focus ring |
| `--hp`, `--mana`, `--danger` | | | game colours for drawn bars |

Also `--display` (Marcellus, the add-on's lettering), `--body` (Source Sans 3), `--mono` (JetBrains Mono): all three
served from this site (`site/fonts/` -> `/fonts/`, woff2 from @fontsource in Latin, Latin Extended and Cyrillic, with
their SIL Open Font License files beside them; Korean and Chinese use the system's font). No font comes from another
site. `--cut` (12px, the corner cut), `--wrap` (1160px), `--gutter` (24px, 16px on a phone).
Older names still work for the moved parts: `--ink` = `--ground`, `--ink-2` = `--card`, `--ink-3` = `--raised`.

Classes:

| Class | What |
|---|---|
| `.wrap`, `.wrap.narrow` | the page's width (1160 / 920 px) with the side gutters |
| `.section` | vertical room for a section; `.band` a full-width band with rules |
| `.page-head` | a page's top: `.eyebrow`, `h1`, `.lede`, then `{{status}}` |
| `.eyebrow`, `.lede`, `.dim`, `.faint` | type |
| `.cut` | the corner cut (top left and bottom right) on anything |
| `.card` | a line-only card with the cut (its outline follows the corners); `a.card` turns gold on hover; `.card.filled` |
| `.grid` | cards in columns that fold on a phone |
| `.btn` | a gold button; `.btn.line` the gold outline one (`.ghost`, `.soft` are older names for it); `.btn.small` |
| `.cta` | a row of buttons (full width each on a phone) |
| `.chip`, `.filters` | a row of choices; the chosen one has `aria-pressed="true"` and turns gold |
| `.search`, `.field`, `.tools`, `.count` | a text field, a row for it, and a count beside it |
| `.status` | the status line |
| `.placeholder` | "more here soon" text |
| `.sr-only` | for screen readers only |
| `section.block` | the moved sections: a `header` (eyebrow, heading, lede) over the content |

Focus: every control shows a ring; a cut element draws it inside itself (the cut would clip one outside). Motion:
anything that moves stops under `prefers-reduced-motion` (the shared CSS sets that for every animation and
transition; a script that moves things checks `FG.reduce`).

## The shared script (`site/site.js`, `window.FG`)

`FG.lang`, `FG.base` (`/` or `/de/`), `FG.url("themes/")` (an address in this language), `FG.site`, `FG.$(id)`,
`FG.esc(text)`, `FG.L(words)`, `FG.F(words, ...)`, `FG.ready(fn)`, `FG.reduce`, `FG.copy(text, done)`,
`FG.wear(theme)`, `FG.unwear()`, `FG.worn()`. It also runs the phone menu, the language switcher (remembered),
light and dark (remembered; the system's choice until pressed) and a worn theme on every page.

## What belongs to whom

- **W1, the base** (change only by agreement, as both teams rely on it): `build_site.py`, `lang_meta.py`,
  `site/base.css`, `site/site.js`, `keys_all.py`, `make_i18n.py`, `tests/sitecheck.py`, `tests/sitebrowser.py`,
  `tests/test_site.py`, and the shared words at the top of `site_tr.py`.
- **A page's team**: everything in its `pages/<slug>/` folder, and its own block at the end of `site_tr.py`.
- Shared data (`site/features.json`, `site/data.js`, `site/shots/`): add to it; don't reorder or rename what is there.
- A page's name or description changes on its own line in `lang_meta.py` `PAGES`, with the translation in the
  page's block of `site_tr.py`.

## Adding a page

1. Add it to `PAGES` in `lang_meta.py`: `{"slug": "compare", "nav": "Coming from another UI", "desc": "...", "top": False}`.
   W2 adds its new pages right after `get-started`, W3 after `accessibility`, so the two never touch the same line.
   `"top": False` keeps it out of the top row; `"foot": True` lists it in the footer.
2. Make `pages/<slug>/` with a `body.html` (or `body.py`), and add its words (its name and description too) to your
   block in `site_tr.py`.
3. Run `make_i18n.py` and `build_site.py`. The page is built in all 9 languages, with its card, its alternates and
   its place in the sitemap. Then the two checks above.

## (15.0) The website and community ideas

- **Theme of the month on Home** (`#month`): the gallery's pick for each month (`pages/gallery/media.json` `"month"`),
  painted from its colors, with Wear it and a link to the gallery. A month may feature a players' theme instead:
  `"gallery": "<its name in gallery.json>"` in place of `"theme"`; the gallery and Home then show its maker.
- **Feature tour** (`/tour/`): one step per main window, a screenshot with numbered spots; one step at a time with Back,
  Next and the arrow keys (`/tour/#bags`). Without JavaScript every step shows.
- **Settings builder** (`/settings-builder/`): a theme and every true/false switch; the code holds only the theme and
  what was changed, in the add-on's profile format, and is taken in the game through `/fgui sharepreview` (saved as a
  new profile, never over the player's). The choices are kept in the address (`#t=FROSTED&on=a,b&off=c`).
  `tests/smoke.py` imports a sample code; `tests/test_site_community15.py` checks the site makes the same one.
- **Video guides** (gallery, `#video-guides`): videos in `media.json` with `"guide": true` and `"steps"` (what the clip
  shows). Coming soon until a `"url"` or `"file"` is given, like the other videos.
- **Help with translations**: the website's own words (site_tr.py) as well as the add-on's, under Words of; a fix
  opens a GitHub issue marked Website.
- **Known issues** from Discord: `pages/known-issues/discord.json`, kept by hand (the site cannot read #bug-reports),
  shown beside the GitHub ones with a Reported on Discord mark.
- **Compare versions** (Changelog, `#compare=14.0.0..14.6.0`): every release after one version up to another.
- **Beta testers** (`/beta/`): the Beta tester role on Discord (given by hand, or picked in Discord's own Channels and
  Roles: no bot), betas through the CurseForge app's Beta setting, and whether a beta is out (newest tag
  `x.y.z-beta.n` newer than every release).
- **Players' screenshots** (gallery, `#screenshots`): `pages/gallery/screens.json`, each a picture in `site/shots/`, a
  name, and the theme it wears (a `SUIT1!` code or a theme's name). Empty until players send some.
- **Roadmap voting** (`/roadmap/#vote`): a thumbs-up on a GitHub issue titled `Vote: #<idea number> ...`; run
  `python3 site-src/tools/roadmap_votes.py` before a publish to count them into `pages/roadmap/votes.json`. An idea
  without such an issue gets an Ask for a vote link that opens one with its title filled in.

### 15.5 (group J)

- **Search** (`/search/`, in the footer and first under More; `pages/search/`): every page, how-to page, theme page, the
  players' guides, the common questions on Get started and the open known issues, written into the page at build time in
  its language (`entries()`), and every switch and command from `/features.json` in the browser (`script.js`). Each word
  typed must be found; a title match comes first. `?q=` keeps the words. Nothing is sent anywhere.
- **Each switch's changelog**: the build writes `/changelog/history.json` (`{key: [versions]}`, from the same links the
  Changelog draws); the Features page shows "Changed in 15.0, 14.5" under a switch, linking
  `/changelog/#feature=<key>`, which shows only the lines that name it, with a link back to its row.
- **Likes on guides and votes on themes** (guide gallery and theme gallery): a thumbs-up on a GitHub issue titled
  `Guide: <id>` or `Theme: <name-in-lower-case>`; run `python3 site-src/tools/community_votes.py` before a publish (with
  `roadmap_votes.py`) to count them into `pages/guides-gallery/likes.json` and `pages/gallery/votes.json`. The most liked
  come first. The owner moderates as on any issue (closing or locking one takes it out of the count).
- **Community spotlight** (Home, under the theme of the month): `pages/home/spotlight.json`, one player's setup or guide a
  month, added by hand with the player's leave. Nothing shows while it is empty.
- **Translation progress** (Help with translations): a bar per language, the share of the add-on's phrases in its own words.
- **Tester checklist** (Beta testers, `#checklist`): the steps of `/fgui acceptance`, read from
  `FantasyGlassUI/LiveAcceptance15.lua` at build time, with ticks kept in the browser.
- **Known issues in the game**: `tools/known_issues_addon.py` (run by `known_issues.py`) writes the open ones into
  `FantasyGlassUI/Reliability155.lua` for `/fgui issues`; `--check` says whether the add-on's list matches the page.
- **Discord**: `tools/discord_faq.py` prints a short FAQ for a bot's help answers, from Get started's common questions;
  `make_discord.py` puts a "copy your WTF folder first" line on a big release's first post (x.y.0).
