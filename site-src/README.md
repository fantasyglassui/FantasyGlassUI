# The website's source

fantasyglassui.com is built from here into `../docs/` (served by GitHub Pages). Nothing here goes into the add-on's zip.

    python3 site-src/make_i18n.py     # the 9 languages: site/i18n/<code>.json, from site_tr.py, words/ and the add-on's Locales.lua
    python3 site-src/build_site.py    # every page in every language into docs/, with the sitemap

How the pages are made, which file holds each page's body, and the shared look: **[PAGES.md](PAGES.md)**.

- `pages/<slug>/`: each page's own body (Home, Features, Themes, Guide and Gold, Get started, Changelog, Roadmap,
  Accessibility), with its styles, script and data. (14.5) `pages/theme-page/` makes a page for every theme
  (`/themes/<family>-<name>/`), listed in `lang_meta.py`; see PAGES.md.
- `site/`: what the pages share: `base.css` (the look), `site.js` (the shared script), `data.js` (themes and news),
  `features.json` (every switch and command), the logo, the lettering and the screenshots.
- `build_site.py`: the shell (head, header, footer, the status line, each page's link preview) and the build.
- `lang_meta.py`: the list of pages, and Home's title and description in each language.
- `site_tr.py`: the site's own words in every language. `words/`: translation tables the site's lists are filled from.
- `keys_all.py` / `keys_all.json`: which phrases the site needs translated.
- `plan/`, `plan_page.py`: the plan page, built only with `--plan` and never linked.
- `tools/`: `add_tr.py` adds phrases to the add-on's Locales.lua, `missing_tr.py` lists what is untranslated, `regen_rc.py` refreshes `.luacheckrc`.
  (14.5) `make_curseforge.py` writes the CurseForge description (`FantasyGlassUI/DESCRIPTION.md`) from
  `curseforge_description.md` and the site's theme and feature data; `make_discord.py` makes a release's Discord posts
  from CHANGELOG.md, each under 2,000 characters; `known_issues.py` refreshes the Known issues page from GitHub.
  (15.0) `roadmap_votes.py` counts the votes on the Roadmap's ideas (thumbs-up on GitHub issues titled "Vote: #n"): run
  it before each publish, like `known_issues.py`.
  (15.5) `community_votes.py` counts the likes on the guide gallery's guides and the votes on the theme gallery's themes
  the same way (issues titled "Guide: <id>" and "Theme: <name>"): run it before each publish too. `known_issues_addon.py`
  (run by `known_issues.py`) writes the open known issues into the add-on for `/fgui issues`; `discord_faq.py` prints a
  short FAQ for a Discord bot from Get started's common questions.
