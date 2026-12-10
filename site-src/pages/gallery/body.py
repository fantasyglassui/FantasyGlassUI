# The players' theme gallery (14.0, roadmap: Players' theme gallery). Every theme in gallery.json as a card: a small
# painted preview, its code to copy, and a link that opens it in the theme maker. (14.0) A filter by family with a
# count, each card's two contrast numbers, and the theme maker's guide. The codes are made here, in the
# add-on's share format (the same as pages/themes/script.js: S<bytes>:text, N<number>;, { key value ... } keys sorted).
# (14.0) Also, from media.json: the theme of the month (by month, static: the build shows this month's, script.js the
# reader's), Starcut cuts on the cards, an image card of any theme (drawn in the browser), the pictures (each an
# illustration until a screenshot from the game is put in its place), Starcut on and off, the videos (Coming soon
# until a link is given), and why there is no voting here. (14.0) The theme contest (a prompt each month, winners
# marked in gallery.json), and a link to the contrast of every theme (/contrast/).
import datetime, json, os, re, sys, urllib.parse

HERE = os.path.dirname(os.path.abspath(__file__))
SITE_DIR = os.path.normpath(HERE + '/../../site')
sys.path.insert(0, os.path.normpath(HERE + '/../..'))
from site_tr import THEMES as THEME_WORDS
sys.path.insert(0, os.path.normpath(HERE + '/../../tools'))
import community_votes                   # (15.5, idea 194) votes: thumbs-up on GitHub, counted at build time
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
        <p>[[The numbers of every theme that comes with the add-on are on <a href="/contrast/">one page</a>, in a table to sort.]]</p>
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


# ---- (14.0) the add-on's own themes (site/data.js), media.json, and what is built from them -----------------------
def builtin():
    js = open(os.path.join(SITE_DIR, "data.js"), encoding="utf-8").read()
    return json.loads(re.search(r'window.FG_THEMES=(\[.*?\]);', js, re.S).group(1))


def media():
    return json.load(open(os.path.join(HERE, "media.json"), encoding="utf-8"))


# (14.0, theme idea 99) the theme contest: a prompt for each month (media.json "contest"), entries shared on Discord,
# and the owner adds the winner to gallery.json with "contest": "YYYY-MM". Static: no server, no voting.
def winner_month(t):
    m = t.get("contest")
    if m is None: return None
    if not (isinstance(m, str) and re.fullmatch(r"20\d\d-(0[1-9]|1[0-2])", m)):
        raise SystemExit(f"pages/gallery/gallery.json: {t.get('name')!r}: \"contest\" must be the month it won, as YYYY-MM, not {m!r}")
    return m


def prompt_of(month, lang_T):
    p = media().get("contest", {}).get(month[-2:])
    if not p: raise SystemExit(f"pages/gallery/media.json: no contest prompt for month {month[-2:]}")
    return lang_T(p["prompt"])


def winner_badge(ctx, t):
    m = winner_month(t)
    if not m: return ""
    return f'<p class="gal-win"><span class="gal-badge">[[Contest winner]]</span> {ctx.esc(m)} · {ctx.esc(prompt_of(m, ctx.T))}</p>'


def contest_html(ctx, all_gallery):
    e, now = ctx.esc, datetime.date.today().strftime("%m")
    prompts = media().get("contest", {})
    if sorted(prompts) != ["%02d" % i for i in range(1, 13)]: raise SystemExit("pages/gallery/media.json: \"contest\" needs a prompt for each month, 01 to 12")
    shown = "".join(f'<p class="contest-prompt" data-m="{m}"{"" if m == now else " hidden"}>{e(ctx.T(v["prompt"]))}</p>' for m, v in sorted(prompts.items()))
    wins = sorted(((winner_month(t), t) for t in all_gallery if winner_month(t)), key=lambda x: x[0], reverse=True)
    if wins:
        won = "<ul class=\"contest-wins\">" + "".join(f'<li><a href="#gal-{i}">{e(t["name"])}</a> · {e(t["by"])} · {e(m)} · {e(prompt_of(m, ctx.T))}</li>' for m, t in wins for i in [all_gallery.index(t)]) + "</ul>"
    else:
        won = ""     # (15.5) nothing said until there is a winner
    return f'''  <section class="gal-contest" id="contest" aria-labelledby="h-contest">
    <h2 id="h-contest">[[Theme contest]]</h2>
    <p class="lede">[[Every month a prompt, and a theme made for it by you. Make one, share its code on Discord, and the one we pick joins this gallery.]]</p>
    <div class="contest-now">
      <p class="eyebrow">[[This month's prompt]]</p>
{shown}
    </div>
    <div class="gal-cols">
      <div>
        <h3>[[How it works]]</h3>
        <ol>
          <li>[[Make a theme for the prompt in <a href="/themes/#maker">the theme maker</a> or in the game.]]</li>
          <li>[[Post its code in <b>#themes</b> on Discord before the month ends, and say it is for the contest.]]</li>
          <li>[[Early the next month we pick one entry by hand and add it to this gallery with a Contest winner badge, under the name you gave.]]</li>
        </ol>
        <p><a class="btn" href="{{{{discord}}}}">[[Enter on Discord]]</a></p>
        <p class="gal-fine">[[There is no server and no voting here, so nothing is sent from this page: the entries are on Discord, and the pick is made by hand.]]</p>
      </div>
      <div>
        <h3>[[Winners]]</h3>
        {won}
      </div>
    </div>
  </section>'''


def slug(t):                                    # as slug() in pages/themes/script.js
    return re.sub(r'^-|-$', '', re.sub(r'[^a-z0-9]+', '-', (t["f"] + "-" + t["n"]).lower()))


def describe(t, lang):
    d = t.get("d") or ""
    if not d or lang == "en": return d
    if d not in THEME_WORDS: raise SystemExit(f"pages/gallery: no translation of the theme description {d!r} in site_tr.py THEMES")
    return THEME_WORDS[d][LANGS.index(lang)]


LANGS = ("de", "fr", "es", "ru", "pt", "it", "ko", "zh")     # (the order of site_tr.py's translations)


def has_shot(name):
    return bool(name) and os.path.isfile(os.path.join(SITE_DIR, "shots", name + ".webp"))


def picture(ctx, p, sizes, cls=""):
    """A screenshot from the game when there is one; until then the illustration, always said to be one."""
    real = has_shot(p.get("shot", ""))
    name = p["shot"] if real else p["illustration"]
    tag = '<span class="pic-tag real">[[Screenshot from the game]]</span>' if real else '<span class="pic-tag">[[Illustration]]</span>'
    alt = ctx.esc(ctx.T(p["title"]))
    return real, f'<fg-shot name="{name}" class="{cls}" sizes="{sizes}" alt="{alt}">', tag


def month_picks(all_builtin=None, all_gallery=None):
    """(15.0) The theme of each month, [{m, t, by, wear, link, why}] by month number: a theme of the add-on ("theme": its
    English name in site/data.js) or, for a featured community theme, one from the players' gallery ("gallery": its
    name in gallery.json, shown with its maker's name). Home shows the same pick (pages/home/body.py)."""
    all_builtin = builtin() if all_builtin is None else all_builtin
    all_gallery = themes() if all_gallery is None else all_gallery
    by_name = {t["n"]: t for t in all_builtin if t.get("bg")}
    shared = {t["name"]: (i, t) for i, t in enumerate(all_gallery)}
    out = []
    for m, v in sorted(media()["month"].items()):
        if v.get("gallery"):
            if v["gallery"] not in shared: raise SystemExit(f"pages/gallery/media.json: month {m}: no theme named {v['gallery']!r} in gallery.json")
            i, g = shared[v["gallery"]]
            t = {"f": g["family"], "n": g["name"], "bg": g["panel"], "bd": g["rim"], "ac": g["accent"], "d": g.get("note", ""),
                 "tx": "#%02x%02x%02x" % tuple(round(x * 255) for x in words_on(g))}
            out.append({"m": m, "t": t, "by": g["by"], "note": g.get("note", ""), "why": v["why"], "card": f"g:{i}", "anchor": f"gal-{i}",
                        "link": None})
        else:
            t = by_name.get(v.get("theme"))
            if not t: raise SystemExit(f"pages/gallery/media.json: month {m}: no theme named {v.get('theme')!r} in site/data.js")
            out.append({"m": m, "t": t, "by": None, "note": "", "why": v["why"], "card": "b:" + t["n"], "anchor": None, "link": slug(t)})
        out[-1]["wear"] = json.dumps({k: out[-1]["t"][k] for k in ("f", "n", "bg", "bd", "ac", "tx", "pl") if k in out[-1]["t"]})
    return out


def month_cards(ctx, all_builtin, all_gallery=None):
    now = datetime.date.today().strftime("%m")
    out = []
    for p in month_picks(all_builtin, all_gallery):
        t, m, e = p["t"], p["m"], ctx.esc
        if p["by"]:                                 # (15.0) a featured community theme: its maker, its note, its card here
            sub = f'[[By]] {e(p["by"])} · {ctx.T(t["f"])}'
            if p["note"]: sub += " · " + e(ctx.T(p["note"]))
            see = f'<a class="btn line small" href="#{p["anchor"]}">[[See it in the gallery]]</a>'
        else:
            d = describe(t, ctx.lang)
            sub = ctx.T(t["f"]) + ((" · " + e(d)) if d else "")
            see = f'<a class="btn line small" href="{ctx.url("themes")}?theme={p["link"]}#themes">[[See it on the Themes page]]</a>'
        out.append(f'''    <article class="tom" data-m="{m}"{'' if m == now else ' hidden'} style="--p:{t["bg"]};--r:{t["bd"]};--a:{t["ac"]};--x:{t["tx"]}">
      <div class="gal-pane sc-{t["f"].lower()} big" aria-hidden="true"><div class="gal-in"><i class="gal-gem"></i><span class="gal-title">{e(t["n"])}</span><span class="gal-bar"></span><span class="gal-line"></span><span class="gal-line short"></span></div></div>
      <div class="tom-text">
        {'<p class="eyebrow">[[Featured community theme]]</p>' if p["by"] else ''}<h3>{e(t["n"])}</h3>
        <p class="gal-by">{sub}</p>
        <p>{e(ctx.T(p["why"]))}</p>
        <p class="gal-do"><button type="button" class="btn small" data-wear="{e(p["wear"])}">[[Wear it on this page]]</button> {see} <a class="btn line small" href="#card" data-card="{e(p["card"])}">[[Make an image card]]</a></p>
      </div>
    </article>''')
    return "\n".join(out)


def pictures_html(ctx):
    md, figs = media(), []
    for p in md["pictures"]:
        real, img, tag = picture(ctx, p, "(max-width: 760px) 100vw, 560px", "cut")
        figs.append(f'<figure class="pic">{img}<figcaption>{tag} <b>{ctx.esc(ctx.T(p["title"]))}.</b> {ctx.esc(ctx.T(p["text"]))}</figcaption></figure>')
    b, a = md["before"], md["after"]
    _, off, _ = picture(ctx, dict(b, title="Starcut off"), "(max-width: 960px) 100vw, 900px")
    _, on, _ = picture(ctx, dict(a, title="Starcut on"), "(max-width: 960px) 100vw, 900px")
    both_real = has_shot(b.get("shot", "")) and has_shot(a.get("shot", ""))
    tag = '<span class="pic-tag real">[[Screenshot from the game]]</span>' if both_real else '<span class="pic-tag">[[Illustration]]</span>'
    return f'''  <section class="gal-pics" id="pictures" aria-labelledby="h-pics">
    <h2 id="h-pics">[[Starcut and chat bubbles in pictures]]</h2>
    <p class="lede">[[Starcut cuts every frame, bar and window like a gem, and the chat bubbles take on your theme's family. Both are new in 14.0.]]</p>
    <p class="pic-note">[[These pictures are illustrations: drawn from the add-on's own art and colors, not taken in the game. Screenshots from the game will take their place.]]</p>
    <div class="pics">{"".join(figs)}</div>
    <h3 id="before-after">[[Starcut off and on]]</h3>
    <div class="ba" id="ba">
      <div class="ba-pane ba-off">{off}<span class="ba-label">[[Starcut off]]</span></div>
      <div class="ba-pane ba-on" id="ba-on">{on}<span class="ba-label">[[Starcut on]]</span></div>
    </div>
    <label class="ba-range"><span>[[Slide to compare]]</span><input type="range" id="ba-slide" min="0" max="100" value="50"></label>
    <p class="pic-cap">{tag} [[The same Glass theme with Starcut off (square frames and windows) and on (cut like a gem). In the game: <code>/fgui</code>, Frames and bars, Starcut.]]</p>
  </section>'''


def videos_html(ctx):
    def one(v):
        e = ctx.esc
        f = v.get("file", "")
        if f and not os.path.isfile(os.path.join(SITE_DIR, "video", f)): raise SystemExit(f"pages/gallery/media.json: no video site-src/site/video/{f}")
        title, text = e(ctx.T(v["title"])), e(ctx.T(v["text"]))
        if f:
            kind = "video/webm" if f.endswith(".webm") else "video/mp4"
            view = f'<video controls preload="none" playsinline poster="/shots/{v["poster"]}-800.webp" aria-label="{title}"><source src="/video/{e(f)}" type="{kind}"></video>'
        else:
            view = f'<div class="vid-soon"><fg-shot name="{v["poster"]}" sizes="(max-width: 760px) 100vw, 560px" alt=""><span>[[Coming soon]]</span></div>'
        link = f'<a class="btn small" href="{e(v["url"])}" target="_blank" rel="noopener">[[Watch the video]]</a>' if v.get("url") else '<span class="vid-wait">[[Not filmed yet: the video will be linked here when it is ready.]]</span>'
        steps = ""
        if v.get("steps"):                          # (15.0) a video guide: what it shows, in order (ours: <code> kept)
            items = "".join("<li>" + ("[" "[" + x["text"] + "]" "]") + "</li>" for x in v["steps"])
            steps = f'<p class="vid-what">[[What it shows]]</p><ol class="vid-steps">{items}</ol>'
        return f'<article class="vid" id="video-{e(v["id"])}">{view}<h3>{title}</h3><p>{text}</p>{steps}<p>{link}</p></article>'
    vids = [v for v in media()["videos"] if v.get("file") or v.get("url")]     # (15.5) only videos that exist
    if not vids: return ""
    guides = "".join(one(v) for v in vids if v.get("guide"))
    rest = "".join(one(v) for v in vids if not v.get("guide"))
    g = (f'<h3 class="vid-h" id="video-guides">[[Video guides]]</h3><p class="lede">[[Short clips for the first steps: setting up, the route planner and the gold tools.]]</p><div class="vids">{guides}</div>'
         f'<h3 class="vid-h">[[Short looks]]</h3>') if guides else ""
    return f'''  <section class="gal-vids" id="video" aria-labelledby="h-vids">
    <h2 id="h-vids">[[Videos]]</h2>
    {g}<div class="vids">{rest}</div>
  </section>'''


# ---- (15.0, idea 198) players' screenshots: themed interfaces with the theme they wear (screens.json) --------------
CODE_OK = re.compile(r"SUIT1!\{[\x20-\x7e\u00a0-\uffff]{10,600}\}")


def screens(all_builtin=None):
    d = json.load(open(os.path.join(HERE, "screens.json"), encoding="utf-8"))
    names = {t["n"]: t for t in (builtin() if all_builtin is None else all_builtin)}
    out = []
    for n, x in enumerate(d.get("screens", [])):
        where = f"pages/gallery/screens.json: entry {n + 1}"
        if not (isinstance(x, dict) and x.get("shot") and x.get("by") and x.get("title")): raise SystemExit(f"{where}: needs shot, by and title")
        if not has_shot(x["shot"]): raise SystemExit(f"{where}: no picture site/shots/{x['shot']}.webp")
        if bool(x.get("code")) == bool(x.get("theme")): raise SystemExit(f"{where}: give either code (a SUIT1! code) or theme (a theme of the add-on)")
        if x.get("code") and not CODE_OK.fullmatch(x["code"]): raise SystemExit(f"{where}: code is not a theme code (SUIT1!...)")
        if x.get("theme") and x["theme"] not in names: raise SystemExit(f"{where}: no theme named {x['theme']!r} in site/data.js")
        out.append(x)
    return out


def screens_html(ctx, all_builtin):
    e, cards = ctx.esc, []
    en = "" if ctx.lang == "en" else ' lang="en"'
    for i, x in enumerate(screens(all_builtin)):
        if x.get("code"):
            link = ctx.url("themes") + "?code=" + urllib.parse.quote(x["code"], safe="") + "#maker"
            theme = (f'<label class="gal-code"><span class="sr">[[Theme code]]</span><input type="text" readonly value="{e(x["code"])}" id="shot-code-{i}"></label>'
                     f'<p class="gal-do"><button type="button" class="btn small" data-copy="shot-code-{i}">[[Copy the code]]</button> <a class="btn line small" href="{e(link)}">[[Try it in the maker]]</a></p>')
        else:
            t = next(t for t in all_builtin if t["n"] == x["theme"])
            theme = (f'<p class="gal-by">[[Theme]]: {e(t["n"])} · {ctx.T(t["f"])}</p>'
                     f'<p class="gal-do"><a class="btn line small" href="{ctx.url("themes")}?theme={slug(t)}#themes">[[See it on the Themes page]]</a></p>')
        cards.append(f'<figure class="shot-card card" id="shot-{i}"><fg-shot name="{e(x["shot"])}" class="cut" sizes="(max-width: 760px) 100vw, 560px" alt="{e(x["title"])}">'
                     f'<figcaption><b{en}>{e(x["title"])}</b> <span class="gal-by">[[By]] {e(x["by"])}</span>{theme}</figcaption></figure>')
    if not cards:     # (15.5) no empty gallery: only how to share one
        return f'''  <section class="gal-shots" id="screenshots" aria-labelledby="h-shots">
    <h2 id="h-shots">[[Share yours]]</h2>
    <ol>
      <li>[[Take a screenshot in the game (Print Screen). Leave out other players' names and chat.]]</li>
      <li>[[Copy your theme's code: <code>/fgui look</code>, then Your own theme. Wearing one of the add-on's themes? Its name is enough.]]</li>
      <li>[[Post both in <b>#screenshots</b> on Discord, with the name you want shown, and say we may put it here.]]</li>
    </ol>
    <p><a class="btn line" href="{{{{discord}}}}">[[Share it on Discord]]</a></p>
  </section>'''
    grid = f'<div class="shots">{"".join(cards)}</div>'
    return f'''  <section class="gal-shots" id="screenshots" aria-labelledby="h-shots">
    <h2 id="h-shots">[[Players' screenshots]]</h2>
    <p class="lede">[[Interfaces players have made their own, each with the theme it wears, to copy into your game.]]</p>
    {grid}
    <h3>[[Share yours]]</h3>
    <ol>
      <li>[[Take a screenshot in the game (Print Screen). Leave out other players' names and chat.]]</li>
      <li>[[Copy your theme's code: <code>/fgui look</code>, then Your own theme. Wearing one of the add-on's themes? Its name is enough.]]</li>
      <li>[[Post both in <b>#screenshots</b> on Discord, with the name you want shown, and say we may put it here.]]</li>
    </ol>
    <p><a class="btn line" href="{{{{discord}}}}">[[Share it on Discord]]</a></p>
  </section>'''


def card_html(ctx, all_builtin, all_gallery):
    opts = []
    for fam in ("Glass", "Fantasy", "Celestial"):
        o = "".join(f'<option value="b:{ctx.esc(t["n"])}">{ctx.esc(t["n"])}</option>' for t in all_builtin if t["f"] == fam and t.get("bg"))
        opts.append(f'<optgroup label="{ctx.T(fam)}">{o}</optgroup>')
    o = "".join(f'<option value="g:{i}">{ctx.esc(t["name"])}</option>' for i, t in enumerate(all_gallery))
    opts.append(f"<optgroup label=\"[[Players' theme gallery]]\">{o}</optgroup>")
    gal = ctx.esc(json.dumps([{"f": t["family"], "n": t["name"], "bg": t["panel"], "bd": t["rim"], "ac": t["accent"], "d": t["note"],
                               "tx": "#%02x%02x%02x" % tuple(round(v * 255) for v in words_on(t))} for t in all_gallery]))
    return f'''  <section class="gal-card" id="card" aria-labelledby="h-card" data-gallery="{gal}">
    <h2 id="h-card">[[An image card of a theme]]</h2>
    <p class="lede">[[A picture of a theme to post anywhere: its name, its three colors and where to find it. Your browser draws it from the theme's colors; nothing is sent anywhere.]]</p>
    <div class="card-tools">
      <label class="mk-row"><span>[[Theme]]</span><select id="card-theme" class="field">{"".join(opts)}</select></label>
      <div class="cta"><button class="btn" type="button" id="card-save">[[Save the picture]]</button></div>
    </div>
    <canvas id="card-canvas" class="cut" width="1200" height="630" role="img" aria-label="[[An image card of the chosen theme]]"></canvas>
    <noscript><p class="pic-note">[[The image card is drawn by your browser, so it needs JavaScript.]]</p></noscript>
  </section>'''


def body(ctx):
    cards, all_themes, all_builtin = [], themes(), builtin()
    fetched, votes = community_votes.load('theme')
    vote_of = lambda t: votes.get(community_votes.theme_key(t["name"]))
    fams = ["All"] + [f for f in ("Glass", "Fantasy", "Celestial") if any(t["family"] == f for t in all_themes)]
    chips = "".join(f'<button class="chip cut" type="button" data-f="{f}" aria-pressed="{str(f == "All").lower()}">{ctx.T(f)}<span>{len(all_themes) if f == "All" else sum(t["family"] == f for t in all_themes)}</span></button>' for f in fams)
    order = sorted(range(len(all_themes)), key=lambda i: -((vote_of(all_themes[i]) or {}).get('up', 0)))     # (15.5) the most voted first
    for i in order:
        t = all_themes[i]
        p = rgb01(t["panel"])
        words, rim = contrast(words_on(t), p), contrast(rgb01(t["rim"]), p)
        check = ctx.F("Words on the panel: %s:1", format(words, ".1f")) + " · " + ctx.F("Rim against the panel: %s:1", format(rim, ".1f"))
        code = code_of(t)
        link = ctx.url("themes") + "?code=" + urllib.parse.quote(code, safe="") + "#maker"
        e = ctx.esc
        cards.append(f'''    <article class="gal card{" won" if winner_month(t) else ""}" id="gal-{i}" data-f="{e(t["family"])}" style="--p:{e(t["panel"])};--r:{e(t["rim"])};--a:{e(t["accent"])}">
      <div class="gal-pane sc-{e(t["family"].lower())}" aria-hidden="true"><div class="gal-in"><i class="gal-gem"></i><span class="gal-title">{e(t["name"])}</span><span class="gal-bar"></span><span class="gal-line"></span><span class="gal-line short"></span></div></div>
      <h2>{e(t["name"])}</h2>
      <p class="gal-by">[[By]] {e(t["by"])} · {ctx.T(t["family"])}</p>
      {winner_badge(ctx, t)}<p class="gal-note">{e(ctx.T(t["note"]))}</p>
      <p class="gal-check">{e(check)}</p>
      {community_votes.html_line(ctx, "theme", community_votes.theme_key(t["name"]), t["name"], vote_of(t))}
      <label class="gal-code"><span class="sr">[[Theme code]]</span><input type="text" readonly value="{e(code)}" id="gal-code-{i}"></label>
      <p class="gal-do"><button type="button" class="btn small" data-copy="gal-code-{i}">[[Copy the code]]</button> <a class="btn line small" href="{e(link)}">[[Try it in the maker]]</a> <a class="btn line small" href="#card" data-card="g:{i}">[[Make an image card]]</a></p>
    </article>''')
    counted = f'<p class="faint">{ctx.F("Votes counted on %s.", ctx.esc(fetched))}</p>' if fetched else ''
    vids = videos_html(ctx)     # (15.5) the Videos link only while there are videos
    vlink = ' · <a href="#video">[[Videos]]</a>' if vids else ''
    return f'''<!-- The players' theme gallery (14.0). pages/gallery/body.py, gallery.json and media.json; see site-src/PAGES.md. -->
<div class="wrap narrow page-head">
  <h1>[[Players' theme gallery]]</h1>
  <p class="lede">[[Themes made by players and by us, to copy into your game. Each one is a short code: nothing is downloaded.]]</p>
  <p class="start">[[In the game: <code>/fgui look</code>, then Your own theme, and paste the code.]]</p>
  <p class="start">[[Dashboard layouts and animations for the Studio have a page of their own: <a href="/marketplace/">Studio layouts</a>.]]</p>
  <p class="start gal-jump"><a href="#month">[[Theme of the month]]</a> · <a href="#contest">[[Theme contest]]</a> · <a href="#card">[[An image card of a theme]]</a> · <a href="#screenshots">[[Players' screenshots]]</a> · <a href="#pictures">[[Pictures]]</a>{vlink} · <a href="#join">[[Join in]]</a></p>
</div>
<div class="wrap gal-wrap">
  <section class="gal-month" id="month" aria-labelledby="h-month">
    <h2 id="h-month">[[Theme of the month]]</h2>
{month_cards(ctx, all_builtin, all_themes)}
  </section>
{contest_html(ctx, all_themes)}
  <div class="gal-tools">
    <div class="filters" id="gal-fam" role="group" aria-label="[[Theme family]]">{chips}</div>
    <p class="count" id="gal-count" aria-live="polite" data-n="{len(all_themes)}">{ctx.F("%d themes", len(all_themes))}</p>
  </div>
  <div class="gal-grid" id="gal-grid">
{chr(10).join(cards)}
  </div>
{card_html(ctx, all_builtin, all_themes)}
{screens_html(ctx, all_builtin)}
{pictures_html(ctx)}
{vids}
{GUIDE}
  <section class="gal-share" id="join" aria-labelledby="h-share">
    <h2 id="h-share">[[Share yours]]</h2>
    {SHARE}
    <p class="gal-fine">[[We look at every theme before it goes up: its words must be readable and its name fit for everyone.]]</p>
    <h3>[[How voting works]]</h3>
    <p>[[This site has no server, so a vote is a thumbs-up on the theme's issue on GitHub: Vote on GitHub opens it (or a new one, with its title filled in), and you press the thumbs-up there. The most voted themes come first. The counts are taken when the site is built, so a new vote shows after the next update. No GitHub account? Tell us which themes you like in <b>#themes</b> on Discord: the theme of the month is picked from both.]]</p>
    {counted}
    <p><a class="btn line" href="{{{{discord}}}}">[[Talk themes on Discord]]</a></p>
  </section>
</div>
'''
