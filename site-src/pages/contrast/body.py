# Theme contrast (14.0, theme idea 95): every theme that comes with the add-on and how readable it is, measured when the
# site is built. A hidden page (not in the top row): the Themes page's line under the gallery and the gallery's
# theme maker's guide link it. The colors are the add-on's own (FantasyGlassUI/Core.lua, read by
# tests/theme_quality.py, the check every release must pass), so the numbers here are that check's numbers; the
# themes are listed in the order and with the names of site/data.js. The table sorts in the browser (script.js).
# Words the build fills in with ctx.F (listed here for keys_all.py): [[%d of %d themes reach all three.]]
import json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
SITE_DIR = os.path.normpath(HERE + '/../../site')
REPO = os.path.normpath(HERE + '/../../..')
sys.path.insert(0, os.path.join(REPO, 'tests'))
import theme_quality as tq                                    # noqa: E402  (the same sums, never a copy of them)
sys.path.insert(0, os.path.normpath(HERE + '/../..'))
from site_tr import THEMES as THEME_WORDS                     # noqa: E402

LANGS = ("de", "fr", "es", "ru", "pt", "it", "ko", "zh")     # (the order of site_tr.py's translations)
BARS = (("w", 7.0), ("d", 4.5), ("r", 2.5))                 # words, quieter words, rim: as in theme_quality.problems()


def builtin():
    js = open(os.path.join(SITE_DIR, "data.js"), encoding="utf-8").read()
    return json.loads(re.search(r'window.FG_THEMES=(\[.*?\]);', js, re.S).group(1))


def slug(t):                                    # as slug() in pages/themes/script.js
    return re.sub(r'^-|-$', '', re.sub(r'[^a-z0-9]+', '-', (t["f"] + "-" + t["n"]).lower()))


def hex_of(c):
    return "#%02x%02x%02x" % tuple(round(v * 255) for v in c)


def rows():
    """Every theme with fixed colors, in data.js's order, with its three numbers from the add-on's own colors."""
    core = {(t["name"].split(":")[0], tq.short(t["name"])): t for t in tq.themes()}
    out = []
    for t in builtin():
        if not t.get("bg"): continue                            # the class-color themes: colored in the game
        c = core.get((t["f"], t["n"]))
        if not c: raise SystemExit(f"pages/contrast: {t['f']}: {t['n']} is in site/data.js but not in FantasyGlassUI/Core.lua")
        bg = c["bg"]
        out.append(dict(t=t, bg=hex_of(bg), bd=hex_of(c["border"]), tx=hex_of(c["text"]), dm=hex_of(c["dim"]),
                        w=tq.contrast(c["text"], bg), d=tq.contrast(c["dim"], bg), r=tq.contrast(c["border"], bg)))
    return out


def describe(t, lang):
    d = t.get("d") or ""
    if not d or lang == "en": return d
    if d not in THEME_WORDS: raise SystemExit(f"pages/contrast: no translation of the theme description {d!r} in site_tr.py THEMES")
    return THEME_WORDS[d][LANGS.index(lang)]


def body(ctx):
    e, all_rows = ctx.esc, rows()
    good = sum(all(r[k] >= bar for k, bar in BARS) for r in all_rows)
    trs = []
    for i, r in enumerate(all_rows):
        t, d = r["t"], describe(r["t"], ctx.lang)
        cells = "".join(
            f'<td class="n{" low" if r[k] < bar else ""}" data-v="{r[k]:.2f}">{r[k]:.1f}:1'
            + ('<span class="sr-only"> [[below the bar]]</span><b aria-hidden="true"> !</b>' if r[k] < bar else "") + "</td>"
            for k, bar in BARS)
        trs.append(
            f'<tr data-i="{i}" data-f="{e(t["f"])}" data-n="{e(t["n"].lower())}">'
            f'<th scope="row"><div class="cn"><span class="cs" style="background:{r["bg"]};border-color:{r["bd"]}" aria-hidden="true">'
            f'<b style="color:{r["tx"]}">Aa</b><i style="background:{r["dm"]}"></i></span>'
            f'<span class="ct"><a href="{ctx.url("themes")}?theme={slug(t)}#themes">{e(t["n"])}</a>'
            f'<small>{e(ctx.T(t["f"]))}{(" · " + e(d)) if d else ""}</small></span></div></th>'
            f'<td class="fam">{e(ctx.T(t["f"]))}</td>{cells}</tr>')
    def sort(key, words, cls):
        return (f'<th scope="col" class="{cls}" aria-sort="none"><button type="button" data-k="{key}">{words}'
                '<span class="arrow" aria-hidden="true"></span></button></th>')
    head = sort("n", "[[Theme]]", "name") + sort("f", "[[Family]]", "fam") + sort("w", "[[Words]]", "num") + sort("d", "[[Quieter words]]", "num") + sort("r", "[[Rim]]", "num")
    return f'''<!-- Theme contrast (14.0): how readable every theme is, measured at build time. pages/contrast/body.py; see site-src/PAGES.md. -->
<div class="wrap narrow page-head">
  <div class="eyebrow">[[Themes]]</div>
  <h1>[[How readable each theme is]]</h1>
  <p class="lede">[[Every theme that comes with the add-on, measured: its words, its quieter words and its rim, each against the panel. The numbers are worked out from the add-on's own colors each time this site is built, with the same sums as the check every release has to pass.]]</p>
  <p class="ok-line"><b>{e(ctx.F("%d of %d themes reach all three.", good, len(all_rows)))}</b></p>
</div>
<div class="wrap narrow">
  <section class="bars" aria-labelledby="h-bars">
    <h2 id="h-bars">[[The three numbers]]</h2>
    <dl>
      <div><dt>[[Words on the panel: at least 7 to 1.]]</dt><dd>[[Names, numbers, chat and every label you read. 7 to 1 is the highest level of WCAG, the web's guidelines for readable text (AAA).]]</dd></div>
      <div><dt>[[The quieter, second text on the panel: at least 4.5 to 1.]]</dt><dd>[[Descriptions, times and the second line under a name, which are meant to sit back. 4.5 to 1 is WCAG's level AA for text.]]</dd></div>
      <div><dt>[[The rim against the panel: at least 2.5 to 1.]]</dt><dd>[[The line round every panel, button and bar, so that windows don't run into each other. This bar is the add-on's own: WCAG asks 3 to 1 only of the parts you need to see to use a control, and an outline round a panel is not one.]]</dd></div>
    </dl>
    <p class="how">[[A contrast ratio runs from 1 to 1 (the same color twice) to 21 to 1 (black on white). It compares how light two colors are, not their hues, with the formula of WCAG 2.]]</p>
    <p class="how">[[The three themes in your class color are left out: their colors come from your class, in the game.]]</p>
  </section>
  <section class="all" aria-labelledby="h-all">
    <h2 id="h-all">[[Every theme]]</h2>
    <p class="how" id="sort-how">[[Press a heading to sort by it; press it again to turn the order round.]]</p>
    <table class="ctable" id="ctable" aria-describedby="sort-how">
      <thead><tr>{head}</tr></thead>
      <tbody>
{chr(10).join(trs)}
      </tbody>
    </table>
    <p class="how more">[[Making your own? <a href="/themes/#maker">The theme maker</a> shows the same numbers for yours as you pick the colors, and <a href="/gallery/#guide">the theme maker's guide</a> says how to reach them.]]</p>
  </section>
</div>
'''
