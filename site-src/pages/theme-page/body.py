# (14.5, idea 134) A page for each of the add-on's themes, /themes/<family>-<name>/ (the same slug as the Themes
# page's ?theme= links), made from site/data.js: its look painted from its colors, the command that puts it on in
# the game, its theme code (the same SUIT1! code the theme maker and the gallery make), a link that opens it in the
# theme maker, its contrast numbers and an image card drawn in the browser. lang_meta.py lists one page per theme
# with "dir": "theme-page" (this folder); build_site.py asks head_words() for each page's title and description.
# The words come from a few templates (TITLE, DESC and the words in double square brackets below), so a language needs only those, the
# family names and the theme descriptions (site_tr.py THEMES), and the theme names the add-on translates.
import importlib.util, json, os, re, sys, urllib.parse

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.normpath(HERE + '/../..')
REPO = os.path.normpath(SRC + '/..')

TITLE = "%s, a %s theme"
DESC = "%s, a %s theme of Fantasy Glass UI. %s Its colors, its code for the game and an image card."
ABOUT = {"Glass": "See-through panes with soft shadows and a bright top edge.",
         "Fantasy": "Solid panels with a dark rim, a grain and gold corner ornaments.",
         "Celestial": "A moving night sky with twinkling stars, a breathing horizon and now and then a shooting star."}
LANGS = ("de", "fr", "es", "ru", "pt", "it", "ko", "zh")     # (the order of site_tr.py's translations)
LOCALE = {"deDE": "de", "frFR": "fr", "esES": "es", "ruRU": "ru", "ptBR": "pt", "itIT": "it", "koKR": "ko", "zhCN": "zh"}

_gallery = None


def gallery():
    """The gallery page's helpers (its code maker, contrast and slugs), so a theme's code is made one way only."""
    global _gallery
    if _gallery is None:
        spec = importlib.util.spec_from_file_location('theme_page_gallery', SRC + '/pages/gallery/body.py')
        _gallery = importlib.util.module_from_spec(spec); spec.loader.exec_module(_gallery)
    return _gallery


_themes = None


def themes():
    global _themes
    if _themes is None:
        js = open(SRC + '/site/data.js', encoding='utf-8').read()
        _themes = json.loads(re.search(r'window.FG_THEMES=(\[.*?\]);', js, re.S).group(1))
    return _themes


_names = None


def name_in(name, lang):
    """A theme's name in a language: the add-on's own translation (FantasyGlassUI_Locales/Locales.lua) where it has
    one, else the name as it is (most theme names are names, kept in every language)."""
    global _names
    if lang == 'en': return name
    if _names is None:
        _names = {c: {} for c in LANGS}
        sys.path.insert(0, REPO + '/tools'); from locales_text import locales_text   # (15.7) one file per language
        lua = locales_text()
        parts = re.split(r'\nns\.locales\.(\w+) = \{', lua)
        for i in range(1, len(parts), 2):
            if parts[i] in LOCALE:
                for k, v in re.findall(r'^    \["((?:[^"\\]|\\.)*)"\] = "((?:[^"\\]|\\.)*)",', parts[i + 1], re.M):
                    _names[LOCALE[parts[i]]][k.replace('\\"', '"')] = v.replace('\\"', '"')
    return _names[lang].get(name, name)


def slug(t): return gallery().slug(t)


def pages():
    """lang_meta.py's entries: one page per theme, out of the top row; the first is the one the browser check opens."""
    return [{"slug": "themes/" + slug(t), "nav": TITLE, "desc": DESC, "top": False, "dir": "theme-page", "theme": i, "sample": i == 0}
            for i, t in enumerate(themes())]


def theme_of(ctx):
    return themes()[ctx.page["theme"]]


def about(t, ctx):
    """One sentence about the theme: its own description where it has one, else its family's look."""
    d = gallery().describe(t, ctx.lang) if t.get("d") else ""
    if d: return d[:1].upper() + d[1:] + "."
    return ctx.T(ABOUT[t["f"]])


def head_words(ctx):
    t = theme_of(ctx)
    name, fam = name_in(t["n"], ctx.lang), ctx.T(t["f"])
    more = about(t, ctx) + (" " + ctx.T(ABOUT[t["f"]]) if t.get("d") else "")     # (its family's look too: every language words it its own way)
    return ctx.F(TITLE, name, fam), ctx.F(DESC, name, fam, more)


def command(t):
    """What to type in the game: the name alone, or with its family where two families share the name."""
    same = sum(1 for x in themes() if x["n"].lower() == t["n"].lower())
    return "/fgui theme " + (t["n"] if same == 1 else t["f"] + ": " + t["n"])


def look(t, e):
    return (f'<div class="tp-pane gal-pane sc-{t["f"].lower()}" aria-hidden="true"><div class="gal-in"><i class="gal-gem"></i>'
            f'<span class="gal-title">{e(t["n"])}</span><span class="gal-bar"></span><span class="gal-line"></span><span class="gal-line short"></span>'
            f'<span class="tp-row"><span class="tp-btn"></span><span class="tp-btn"></span><span class="tp-btn"></span></span></div></div>')


def body(ctx):
    e, t, all_t = ctx.esc, theme_of(ctx), themes()
    g = gallery()
    name, fam = name_in(t["n"], ctx.lang), ctx.T(t["f"])
    fam_list = [x for x in all_t if x["f"] == t["f"]]
    k = fam_list.index(t)
    prev_t, next_t = fam_list[k - 1], fam_list[(k + 1) % len(fam_list)]
    near = (f'<nav class="tp-near" aria-label="[[More themes of this family]]">'
            f'<a href="{ctx.url("themes/" + slug(prev_t))}" rel="prev">‹ {e(name_in(prev_t["n"], ctx.lang))}</a>'
            f'<a href="{ctx.url("themes")}?theme={slug(t)}#themes">[[Every theme]]</a>'
            f'<a href="{ctx.url("themes/" + slug(next_t))}" rel="next">{e(name_in(next_t["n"], ctx.lang))} ›</a></nav>')
    head = f'''<!-- A theme's own page (14.5): pages/theme-page/body.py, one for each theme in site/data.js; see site-src/PAGES.md. -->
<div class="wrap narrow page-head">
  <p class="tp-crumbs"><a href="{ctx.url("themes")}">[[Themes]]</a> › {fam}</p>
  <span class="eyebrow">{fam}</span>
  <h1>{e(name)}</h1>
  <p class="lede">{e(about(t, ctx))}</p>
</div>
'''
    if not t.get("bg"):                                      # (the themes that take your class color: no fixed colors)
        return head + f'''<div class="wrap narrow tp">
  <p>[[This one takes your class color, so it looks different for every class.]]</p>
  <section class="tp-sec" aria-labelledby="h-wear"><h2 id="h-wear">[[Wear it in the game]]</h2>
    <p>{ctx.F("In the game: %s, then the %s row.", "<code>/fgui look</code>", e(fam))}</p></section>
  {near}
</div>
'''
    code = g.code_of({"name": t["n"], "panel": t["bg"], "rim": t["bd"], "accent": t["ac"], "family": t["f"]})
    p = g.rgb01(t["bg"])
    words, rim = g.contrast(g.rgb01(t["tx"]), p), g.contrast(g.rgb01(t["bd"]), p)
    check = ctx.F("Words on the panel: %s:1", format(words, ".1f")) + " · " + ctx.F("Rim against the panel: %s:1", format(rim, ".1f"))
    sw = "".join(f'<li><span class="tp-chip" style="background:{c}"></span><b>{ctx.T(lbl)}</b> <code>{c.upper()}</code></li>'
                 for lbl, c in (("Panel", t["bg"]), ("Rim", t["bd"]), ("Accent", t["ac"]), ("Lettering", t["tx"])))
    wear = e(json.dumps({k2: t[k2] for k2 in ("f", "n", "bg", "bd", "ac", "tx", "pl") if t.get(k2)}))
    card = e(json.dumps({"f": t["f"], "n": t["n"], "d": t.get("d") or "", "bg": t["bg"], "bd": t["bd"], "ac": t["ac"], "tx": t["tx"]}))
    cmd = command(t)
    return head + f'''<div class="wrap narrow tp" style="--p:{t["bg"]};--r:{t["bd"]};--a:{t["ac"]};--x:{t["tx"]}">
  <div class="tp-top">
    {look(t, e)}
    <div class="tp-colors">
      <ul class="tp-sw">{sw}</ul>
      <p class="tp-check">{check} · <a href="{ctx.url("contrast")}">[[How every theme measures]]</a></p>
      <p class="cta"><button type="button" class="btn small" data-wear="{wear}">[[Wear it on this page]]</button></p>
    </div>
  </div>
  <section class="tp-sec" aria-labelledby="h-wear"><h2 id="h-wear">[[Wear it in the game]]</h2>
    <p>[[Type this in the chat box:]]</p>
    <p class="tp-cmd"><code id="tp-cmd">{e(cmd)}</code> <button type="button" class="btn line small" data-copy="tp-cmd">[[Copy]]</button></p>
    <p>{ctx.F("In the game: %s, then the %s row.", "<code>/fgui look</code>", e(fam))}</p>
  </section>
  <section class="tp-sec" aria-labelledby="h-code"><h2 id="h-code">[[Its code]]</h2>
    <p>[[A theme code holds the name, the three colors and the family, and nothing else. Paste it in the game (<code>/fgui look</code>, then Your own theme) to make a theme of your own from this one, or send it to a friend.]]</p>
    <p class="tp-code"><input id="tp-code" class="field" readonly value="{e(code)}" aria-label="[[Its code]]"> <button type="button" class="btn small" data-copy="tp-code">[[Copy the code]]</button></p>
    <p><a class="btn line small" href="{ctx.url("themes")}?code={e(urllib.parse.quote(code, safe=""))}#maker">[[Change its colors in the theme maker]]</a></p>
  </section>
  <section class="tp-sec" aria-labelledby="h-card"><h2 id="h-card">[[An image card of a theme]]</h2>
    <p>[[A picture of a theme to post anywhere: its name, its three colors and where to find it. Your browser draws it from the theme's colors; nothing is sent anywhere.]]</p>
    <canvas id="tp-card" class="cut" width="1200" height="630" role="img" aria-label="[[An image card of the chosen theme]]" data-theme="{card}"></canvas>
    <noscript><p>[[The image card is drawn by your browser, so it needs JavaScript.]]</p></noscript>
    <p class="cta"><button class="btn" type="button" id="tp-save">[[Save the picture]]</button></p>
  </section>
  {near}
</div>
'''
