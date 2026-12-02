# The players' theme gallery (14.0, roadmap: Players' theme gallery). Every theme in gallery.json as a card: a small
# painted preview, its code to copy, and a link that opens it in the theme maker. The codes are made here, in the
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


def themes():
    return json.load(open(os.path.join(HERE, "gallery.json"), encoding="utf-8"))["themes"]


def body(ctx):
    cards = []
    for i, t in enumerate(themes()):
        code = code_of(t)
        link = ctx.url("themes") + "?code=" + urllib.parse.quote(code, safe="") + "#maker"
        e = ctx.esc
        cards.append(f'''    <article class="gal card" style="--p:{e(t["panel"])};--r:{e(t["rim"])};--a:{e(t["accent"])}">
      <div class="gal-pane" aria-hidden="true"><span class="gal-title">{e(t["name"])}</span><span class="gal-bar"></span><span class="gal-line"></span><span class="gal-line short"></span></div>
      <h2>{e(t["name"])}</h2>
      <p class="gal-by">[[By]] {e(t["by"])} · {ctx.T(t["family"])}</p>
      <p class="gal-note">{e(ctx.T(t["note"]))}</p>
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
  <div class="gal-grid">
{chr(10).join(cards)}
  </div>
  <section class="gal-share" aria-labelledby="h-share">
    <h2 id="h-share">[[Share yours]]</h2>
    {SHARE}
    <p class="gal-fine">[[We look at every theme before it goes up: its words must be readable and its name fit for everyone.]]</p>
  </section>
</div>
'''
