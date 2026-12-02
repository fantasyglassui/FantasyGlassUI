# Writes a wiki page for each theme family (14.0, theme idea 199): wiki/Themes-Glass.md, wiki/Themes-Fantasy.md and
# wiki/Themes-Celestial.md, from the themes the website shows (site-src/site/data.js, window.FG_THEMES): every theme
# with its colors in words, its panel, rim and accent, and a link that opens it on the website.
#   python3 tools/wiki_theme_pages.py           (run it again after the themes change)
import json, os, re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SITE = 'https://fantasyglassui.com'
SEASON = {"Love is in the Air", "Darkmoon Faire", "Hallow's End", "Winter Veil", "Brewfest", "Lunar Festival", "Midsummer"}
ABOUT = {
    'Glass': "See-through panes with soft shadows and a bright top edge. How see-through is yours to set (Look and themes › Game windows). "
             "With Starcut on, Glass windows and frames take a sharp, straight cut at each corner.",
    'Fantasy': "Solid panels with a dark rim, a grain and gold corner ornaments. With Starcut on, Fantasy windows take a wide cut "
               "with a square notch, and the portraits an engraved collar.",
    'Celestial': "Moving night skies: twinkling stars, a slowly breathing horizon, now and then a shooting star, a faint Milky Way "
                 "and a real constellation on large windows. With Starcut on, Celestial corners are cut and softened, and a "
                 "constellation circles each portrait.",
}


def slug(t):                                     # as slug() in site-src/pages/themes/script.js
    return re.sub(r'^-|-$', '', re.sub(r'[^a-z0-9]+', '-', (t['f'] + '-' + t['n']).lower()))


def page(fam, themes):
    mine = [t for t in themes if t['f'] == fam]
    others = [f for f in ('Glass', 'Fantasy', 'Celestial') if f != fam]
    rows = []
    for t in mine:
        if not t.get('bg'):
            rows.append(f"| {t['n'][0].upper() + t['n'][1:]} | your class color | | | | takes the color of the class you play |")
            continue
        name = t['n'] + (' *(seasonal)*' if t['n'] in SEASON else '')
        rows.append(f"| {name} | {t.get('d') or ''} | `{t['bg']}` | `{t['bd']}` | `{t['ac']}` | [open it]({SITE}/themes/?theme={slug(t)}) |")
    return f"""# {fam} themes

{ABOUT[fam]}

{len(mine)} {fam} themes, one of them in your class color. In the game: `/fgui look`, then the **{fam}** row; click a theme to see it larger, then **Use this theme**. Switching to another family finishes after a `/reload`. The holiday themes are marked *seasonal*; they are also in the picker's Seasonal group.

The colors are the theme's **panel** (the ground of every window), its **rim** (the line round each panel) and its **accent** (what is lit). "Open it" shows the theme on the website, where you can wear it on the page, compare it with another, and change its colors in the theme maker.

| Theme | Colors | Panel | Rim | Accent | On the website |
|---|---|---|---|---|---|
{chr(10).join(rows)}

## See also

- [Themes](Themes): the three families, making your own theme and the ways to choose.
- The other families: [{others[0]} themes](Themes-{others[0]}) and [{others[1]} themes](Themes-{others[1]}).
- [The theme of the month and the players' theme gallery]({SITE}/gallery/), with an image card of any theme to share.
- Talk themes in **#themes** on [our Discord](https://discord.gg/qeSMwQWyPR).

*This page is made from the add-on's theme list by `tools/wiki_theme_pages.py`; change the themes, not this page.*
"""


def main():
    js = open(os.path.join(ROOT, 'site-src', 'site', 'data.js'), encoding='utf-8').read()
    themes = json.loads(re.search(r'window.FG_THEMES=(\[.*?\]);', js, re.S).group(1))
    for fam in ('Glass', 'Fantasy', 'Celestial'):
        path = os.path.join(ROOT, 'wiki', f'Themes-{fam}.md')
        open(path, 'w', encoding='utf-8').write(page(fam, themes))
        print('wrote', path)


if __name__ == '__main__':
    main()
