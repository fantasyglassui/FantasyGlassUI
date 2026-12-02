# The players' theme gallery (14.0, roadmap: Players' theme gallery). Every theme in gallery.json as a card: a small
# painted preview, its code to copy, and a link that opens it in the theme maker. (14.0) A filter by family with a
# count, each card's two contrast numbers, and the theme maker's guide. The codes are made here, in the
# add-on's share format (the same as pages/themes/script.js: S<bytes>:text, N<number>;, { key value ... } keys sorted).
import json, os, urllib.parse

HERE = os.path.dirname(os.path.abspath(__file__))
STYLE = {"Glass": "GLASS", "Fantasy": "FANTASY", "Celestial": "CELESTIAL"}


SHARE = ('<p>[[Make a theme in <a href="{{url:themes}}#maker">the theme maker</a> or in the game, copy its code, and send it to us with a name for it and the name you want shown.]]</p>\n'
         '    <p><a class="btn" href="{{discord}}">[[Post it on Discord]]</a> <a class="btn line" href="{{github}}/issues/new?title=Theme%20for%20the%20gallery">[[Or open an issue on GitHub]]</a></p>')


def encode(v):
    if isinstance(v, (int, float)):
        return "N" + format(round(float(v), 4), "g") + ";"
    if isinstance(v, str):
        return "S" + str(len(v.encode("utf-8"))) + ":" + v
    if isinstance(v, list):
        v = {i + 1: x for i, x in enumerate(v)}
    keys = sorted(v, key=lambda k: format(k, "g") if isinstance(k, (int, float)) else k)
    return "{" + "".join(encode(k) + encode(v[k]) for k in keys) + "}"


def rgb01(hexcolor):
    h = hexcolor.lstrip("#")
    return [round(int(h[i:i + 2], 16) / 255, 4) for i in (0, 2, 4)]


def code_of(t):
    name = t["name"].replace("|", "").replace(":", "").strip()
    while len(name.encode("utf-8")) > 24: name = name[:-1]
    return "SUIT1!" + encode({"name": name, "panel": rgb01(t["panel"]), "rim": rgb01(t["rim"]), "accent": rgb01(t["accent"]), "style": STYLE[t["family"]]})


# (14.0) How readable a shared theme is, measured the way tests/theme_quality.py measures the add-on's own themes: the
# words the add-on would write on its panel (light on a dark panel, dark on a pale one, as ThemeFromDef in Core.lua
# chooses them) and its rim, each against the panel.
def lum(c):
    return sum(w * (v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4) for w, v in zip((0.2126, 0.7152, 0.0722), c))


def contrast(a, b):
    x, y = sorted((lum(a), lum(b)), reverse=True)
    return (x + 0.05) / (y + 0.05)


def words_on(t):
    p = rgb01(t["panel"])
    pale = p[0] * 0.30 + p[1] * 0.59 + p[2] * 0.11 > 0.55
    if t["family"] == "Fantasy": return [0.12, 0.10, 0.08] if pale else [0.90, 0.87, 0.80]
    return [0.08, 0.09, 0.11] if pale else [0.93, 0.95, 0.98]


GUIDE = '''  <section class="gal-guide" id="guide" aria-labelledby="h-guide">
    <h2 id="h-guide">[[Theme maker's guide]]</h2>
    <p class="lede">[[A theme is three colors and a family. The add-on works out everything else from them, so those three carry the whole look.]]</p>
    <div class="gal-cols">
      <div>
        <h3>[[What the three colors do]]</h3>
        <ul>
          <li><b>[[Panel]].</b> [[The ground of every window, frame and bar. Keep it dark, or very pale: the add-on writes light words on a dark panel and dark words on a pale one, and a panel in between leaves both hard to read.]]</li>
          <li><b>[[Rim]].</b> [[The line round every panel, button and bar. It has to stand out from the panel, or the windows run into each other.]]</li>
          <li><b>[[Accent]].</b> [[What is lit: glows, what you have chosen, your name in a chat bubble, and the stars of a Celestial theme. Starcut's rim leans toward it too. Make it one bright color, not a second panel color.]]</li>
        </ul>
      </div>
      <div>
        <h3>[[The contrast we check]]</h3>
        <p>[[Every theme that comes with the add-on is measured before a release, and a theme for this gallery is held to the same numbers:]]</p>
        <ul>
          <li>[[Words on the panel: at least 7 to 1.]]</li>
          <li>[[The quieter, second text on the panel: at least 4.5 to 1.]]</li>
          <li>[[The rim against the panel: at least 2.5 to 1.]]</li>
          <li>[[No twins: two themes of one family must not be taken for each other.]]</li>
        </ul>
        <p>[[Each card above shows its two numbers, and <a href="{{url:themes}}#maker">the theme maker</a> shows yours as you pick the colors.]]</p>
      </div>
      <div>
        <h3>[[Name it]]</h3>
        <p>[[A name can be 24 letters long, and shorter in Russian, Korean or Chinese, whose letters take more room. The signs | and : are left out. Pick a name that no theme of the add-on has, and one fit for everyone.]]</p>
      </div>
      <div>
        <h3>[[Share it]]</h3>
        <p>[[The theme maker gives you the code, and so does the game: <code>/fgui look</code>, then Your own theme. A code is plain text that starts with <code>SUIT1!</code>. It holds the name, the three colors and the family, and nothing else. The add-on reads it and never runs it.]]</p>
      </div>
    </div>
  </section>'''


def themes():
    return json.load(open(os.path.join(HERE, "gallery.json"), encoding="utf-8"))["themes"]


def body(ctx):
    cards, all_themes = [], themes()
    fams = ["All"] + [f for f in ("Glass", "Fantasy", "Celestial") if any(t["family"] == f for t in all_themes)]
    chips = "".join(f'<button class="chip cut" type="button" data-f="{f}" aria-pressed="{str(f == "All").lower()}">{ctx.T(f)}<span>{len(all_themes) if f == "All" else sum(t["family"] == f for t in all_themes)}</span></button>' for f in fams)
    for i, t in enumerate(all_themes):
        p = rgb01(t["panel"])
        words, rim = contrast(words_on(t), p), contrast(rgb01(t["rim"]), p)
        check = ctx.F("Words on the panel: %s:1", format(words, ".1f")) + " · " + ctx.F("Rim against the panel: %s:1", format(rim, ".1f"))
        code = code_of(t)
        link = ctx.url("themes") + "?code=" + urllib.parse.quote(code, safe="") + "#maker"
        e = ctx.esc
        cards.append(f'''    <article class="gal card" data-f="{e(t["family"])}" style="--p:{e(t["panel"])};--r:{e(t["rim"])};--a:{e(t["accent"])}">
      <div class="gal-pane" aria-hidden="true"><span class="gal-title">{e(t["name"])}</span><span class="gal-bar"></span><span class="gal-line"></span><span class="gal-line short"></span></div>
      <h2>{e(t["name"])}</h2>
      <p class="gal-by">[[By]] {e(t["by"])} · {ctx.T(t["family"])}</p>
      <p class="gal-note">{e(ctx.T(t["note"]))}</p>
      <p class="gal-check">{e(check)}</p>
      <label class="gal-code"><span class="sr">[[Theme code]]</span><input type="text" readonly value="{e(code)}" id="gal-code-{i}"></label>
      <p class="gal-do"><button type="button" class="btn small" data-copy="gal-code-{i}">[[Copy the code]]</button> <a class="btn line small" href="{e(link)}">[[Try it in the maker]]</a></p>
    </article>''')
    return f'''<!-- The players' theme gallery (14.0). pages/gallery/body.py and gallery.json; see site-src/PAGES.md. -->
<div class="wrap narrow page-head">
  <h1>[[Players' theme gallery]]</h1>
  <p class="lede">[[Themes made by players and by us, to copy into your game. Each one is a short code: nothing is downloaded.]]</p>
  <p class="start">[[In the game: <code>/fgui look</code>, then Your own theme, and paste the code.]]</p>
</div>
<div class="wrap gal-wrap">
  <div class="gal-tools">
    <div class="filters" id="gal-fam" role="group" aria-label="[[Theme family]]">{chips}</div>
    <p class="count" id="gal-count" aria-live="polite" data-n="{len(all_themes)}">{ctx.F("%d themes", len(all_themes))}</p>
  </div>
  <div class="gal-grid" id="gal-grid">
{chr(10).join(cards)}
  </div>
{GUIDE}
  <section class="gal-share" aria-labelledby="h-share">
    <h2 id="h-share">[[Share yours]]</h2>
    {SHARE}
    <p class="gal-fine">[[We look at every theme before it goes up: its words must be readable and its name fit for everyone.]]</p>
  </section>
</div>
'''
