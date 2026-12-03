# Guide and Gold (W3): body.html, with two things filled in at build time (see site-src/PAGES.md):
#
#   the example route   the first "ok" plan code in tests/plan_codes.txt (the add-on's own test reads the same
#                       file), drawn in the browser by the plan page's own reader (site-src/plan/reader.js),
#                       which extra() serves at /assets/plan-reader.js; script.js draws it zone by zone, each zone's
#                       map by the plan page's own map (site-src/plan/map.js, served at /assets/plan-map.js).
#   the short tour      plain HTML in body.html (the steps in a hidden list); script.js runs it.
import hashlib, html, json, os, re, urllib.parse

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.normpath(HERE + '/../..')
REPO = os.path.normpath(SRC + '/..')
READER = SRC + '/plan/reader.js'
MAP = SRC + '/plan/map.js'


def example_code():
    own = os.path.join(HERE, 'example_code.txt')       # (a hand-picked example from a real zone, when there is one)
    if os.path.exists(own): return open(own, encoding='utf-8').read().strip()
    for line in open(REPO + '/tests/plan_codes.txt', encoding='utf-8').read().splitlines():
        f = line.split('\t')
        if f[0] == 'ok' and len(f) > 5: return f[5]
    raise SystemExit('guide-and-gold: no "ok" plan code in tests/plan_codes.txt for the example route')


def _attr(t):
    # an attribute's value; braces and brackets written as entities, since the build reads {{ }} and [[ ]] as its own
    return html.escape(t, quote=True).replace('{', '&#123;').replace('}', '&#125;').replace('[', '&#91;').replace(']', '&#93;')


def _reader():
    return open(READER, encoding='utf-8').read()


def _map():
    return open(MAP, encoding='utf-8').read()


# (14.5, ideas 126 and 132) Guides players wrote (guides.json), each with its text to copy into the game. Every line is
# checked the way the add-on's GuideParseLine reads it: a guide here is words and numbers, never anything else.
KINDS = {"accept", "turnin", "do", "goto", "note", "level", "hearth", "fly", "learnflight", "sail", "bind", "train",
         "vendor", "mail", "explore", "gather", "group", "dungeon"}
LOCALES = {"enUS", "enGB", "deDE", "frFR", "esES", "esMX", "ruRU", "ptBR", "itIT", "koKR", "zhCN", "zhTW"}


def check_guide(g):
    gid = g.get("id", "")
    if not re.fullmatch(r"[a-z0-9-]{1,40}", gid): raise SystemExit(f"guide-and-gold/guides.json: {gid!r}: an id is a-z, 0-9 and -")
    text, steps, info = g.get("text", ""), 0, {}
    for n, line in enumerate(text.split("\n"), 1):
        line = line.strip()
        where = f"guide-and-gold/guides.json: {gid}: line {n}: "
        if not line or line.startswith("#"): continue
        if re.search(r"\|[cTAKHrn]", line) or "||" in line: raise SystemExit(where + "no game codes (a | before c, T, A, K, H, r or n)")
        m = re.match(r"^(\w+):\s*(.*)$", line)
        if m and (m.group(1).lower() in ("guide", "author", "version", "language", "picture") or m.group(1) in LOCALES):
            key, value = m.group(1).lower(), m.group(2)
            if key == "version" and not re.fullmatch(r"\d{1,4}", value): raise SystemExit(where + "a version is a whole number")
            if key == "language" and value not in LOCALES: raise SystemExit(where + "an unknown language")
            if key == "picture" and not re.fullmatch(r"https?://[\w.-]+\.[a-zA-Z]{2,}\S*", value): raise SystemExit(where + "a picture is an https:// address")
            if key in ("guide", "author", "version", "language"): info[key] = value
            continue
        line = re.sub(r"^\[[A-Z0-9_, ]+\]\s*", "", line)
        kind = line.split()[0].lower()
        if kind not in KINDS: raise SystemExit(where + f"{kind!r} is not a kind of step")
        if kind in ("accept", "turnin", "do") and not re.match(r"^\S+\s+\d+", line): raise SystemExit(where + "a quest step needs the quest's number")
        place = re.search(r"@\s*(?:(\d+):)?([\d.]+)\s*,\s*([\d.]+)$", line)
        if "@" in line and (not place or float(place.group(2)) > 100 or float(place.group(3)) > 100): raise SystemExit(where + "a place is @ map:x,y, each up to 100")
        if kind == "goto" and not place: raise SystemExit(where + "goto needs a place")
        steps += 1
    if not info.get("guide") or steps == 0: raise SystemExit(f"guide-and-gold/guides.json: {gid}: a guide needs a \"guide:\" line and steps")
    if steps > 3000: raise SystemExit(f"guide-and-gold/guides.json: {gid}: at most 3000 steps")
    return info, steps


def guides(ctx):
    data = json.load(open(HERE + "/guides.json", encoding="utf-8"))
    cards = []
    for g in data["guides"]:
        info, steps = check_guide(g)
        e, gid = html.escape, g["id"]
        lv = re.search(r"(\d+)\s*-\s*(\d+)", info["guide"])
        facts = [ctx.F("%d steps", steps)] + ([ctx.F("Levels %d to %d", int(lv.group(1)), int(lv.group(2)))] if lv else []) + ([ctx.F("version %d", int(info["version"]))] if info.get("version") else [])
        starter = '<span class="gd-starter">[[Starter pack]]</span> ' if g.get("starter") else ""
        cards.append(f'''    <article class="card gd" id="guide-{e(gid)}">
      <h3>{starter}{e(info["guide"])}</h3>
      <p class="gd-by">[[By]] {e(g.get("by") or info.get("author") or "")} · {" · ".join(facts)}</p>
      <p>{e(ctx.T(g.get("note", "")))}</p>
      <label class="gd-text"><span class="sr-only">[[The guide's text]]</span><textarea readonly rows="6" id="gd-text-{e(gid)}">{_attr(g["text"])}</textarea></label>
      <p class="gd-do"><button type="button" class="btn small" data-copy-guide="gd-text-{e(gid)}" data-done="[[Copied]]" data-fail="[[Select the text and copy it]]">[[Copy the guide]]</button> <a class="btn line small" href="#guide-{e(gid)}">[[Link to this guide]]</a></p>
    </article>''')
    return "\n".join(cards)


def body(ctx):
    code = example_code()
    reader = '/assets/plan-reader.js?v=' + hashlib.sha1(_reader().encode('utf-8')).hexdigest()[:10]
    mapjs = '/assets/plan-map.js?v=' + hashlib.sha1(_map().encode('utf-8')).hexdigest()[:10]
    return (open(HERE + '/body.html', encoding='utf-8').read()
            .replace('@@EXAMPLE_CODE@@', _attr(code))
            .replace('@@EXAMPLE_LINK@@', '/plan/#c=' + urllib.parse.quote(code, safe=''))
            .replace('@@READER@@', reader)
            .replace('@@MAP@@', mapjs)
            .replace('@@GUIDES@@', guides(ctx)))


def extra(out_dir, values):
    # the plan page's reader and map, as files of their own for this page (the plan page keeps its inline copies)
    os.makedirs(out_dir + '/assets', exist_ok=True)
    open(out_dir + '/assets/plan-reader.js', 'w', encoding='utf-8').write(_reader())
    open(out_dir + '/assets/plan-map.js', 'w', encoding='utf-8').write(_map())
