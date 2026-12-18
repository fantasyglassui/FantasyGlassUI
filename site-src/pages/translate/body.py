# Help with translations (14.0, roadmap: Help with translations). Every phrase of the add-on in each of its eight
# other languages, read from FantasyGlassUI_Locales/Locales.lua at build time: how many there are, how many still
# read the same as the English (likely not translated), a search across them, and a way to send a fix.
# body(ctx) writes the page; extra() writes /translate/data/<code>.json (pairs of English and translation), which
# script.js loads when a language is picked.
import json, os, re, subprocess, sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
LOCALE = {"de": "deDE", "fr": "frFR", "es": "esES", "ru": "ruRU", "pt": "ptBR", "it": "itIT", "ko": "koKR", "zh": "zhCN"}
NAMES = {"de": "Deutsch", "fr": "Français", "es": "Español", "ru": "Русский", "pt": "Português", "it": "Italiano", "ko": "한국어", "zh": "中文"}
_tables = None


def read_tables(src):
    """{code: [(english, translation), ...]} from a Locales.lua's text, sorted by the English."""
    try:
        import lupa
    except ImportError:
        raise SystemExit("build_site.py: pages/translate needs lupa (pip install -r tests/requirements.txt)")
    lua = lupa.LuaRuntime(unpack_returned_tuples=True)
    lua.execute('FantasyGlassUI = { locales = {}, FolderFileDone = function() end }')
    r = lua.eval('function(src) local fn, e = load(src, "Locales", "t"); if not fn then return false, e end; return pcall(fn) end')(src)
    ok, err = (r[0], r[1]) if isinstance(r, tuple) else (r, None)
    if not ok: raise SystemExit(f"build_site.py: pages/translate could not read Locales.lua: {err}")
    loc = lua.eval("FantasyGlassUI.locales")
    out = {}
    for code, name in LOCALE.items():
        t = loc[name]
        out[code] = sorted((str(k), str(v)) for k, v in t.items()) if t is not None else []
    return out


def tables():
    """{code: [(english, translation), ...]} in the file's order of English phrases (sorted, so the pages are stable)."""
    global _tables
    if _tables is None:
        sys.path.insert(0, os.path.join(ROOT, "tools")); from locales_text import locales_text   # (15.7) one file per language
        _tables = read_tables(locales_text())
    return _tables


# ---- (14.5) new since the last release: phrases added, or worded differently, since the newest release tag ----------
_since = None


def git(*args):
    try:
        r = subprocess.run(["git", *args], cwd=ROOT, capture_output=True, text=True, timeout=60)
        return r.stdout if r.returncode == 0 else None
    except Exception:
        return None


def last_release():
    """The newest release tag this tree comes from (14.0.0), or None without git or tags."""
    tag = (git("describe", "--tags", "--abbrev=0", "--match", "[0-9]*") or "").strip()
    return tag if re.fullmatch(r"\d+(?:\.\d+)+", tag) else None


def new_since(old, now):
    """{code: set of English phrases} that are in now but not in old, or whose translation changed."""
    out = {}
    for code, pairs in now.items():
        was = dict(old.get(code, []))
        out[code] = {en for en, tr in pairs if was.get(en) != tr}
    return out


def since():
    """(tag, {code: set of new English phrases}); (None, {}) when there is no release to compare with."""
    global _since
    if _since is None:
        tag = last_release()
        src = git("show", f"{tag}:FantasyGlassUI_Locales/Locales.lua") if tag else None
        if src and "ns.locales.deDE = {" not in src:            # (15.7) a release after the split: one file per language
            src = "\n".join(git("show", f"{tag}:FantasyGlassUI_Locales/Locales_{c}.lua") or ""
                            for c in ("deDE", "frFR", "esES", "ruRU", "ptBR", "itIT", "koKR", "zhCN"))
        _since = (tag, new_since(read_tables(src), tables())) if src else (None, {})
    return _since


HOW = ("<p>[[The website's own words are here too: pick This website under Words of. A fix for them goes the same way.]]</p>\n    "
       '<p>[[Each phrase has a "Suggest a fix" link that opens a note on GitHub with the English and the current translation filled in: write the better one under it. No account there? Post it on <a href="{{discord}}">Discord</a> instead.]]</p>\n'
       '    <p>[[Reading through? Press "Reads badly" on each line that reads oddly as you go, then send them all in one note. The marks stay in this browser until you send or clear them.]]</p>\n'
       '    <p>[[Keep any %s or %d in a phrase: that is where a number or a name goes. Fixes go into the next release, with thanks in the changelog.]]</p>')


def same(pairs):
    # (a phrase that reads the same as the English and has letters in it: names and codes aside, likely not translated)
    return sum(1 for en, tr in pairs if en == tr and any(c.isalpha() for c in en) and " " in en)


def progress(t):
    """(15.5, idea 196) {code: percent}: of every English phrase any language has, how many this one has in its own
    words (there, and not the same as the English). Whole numbers, rounded down, so 100 means every one."""
    every = set()
    for pairs in t.values(): every.update(en for en, _ in pairs)
    if not every: return {c: 0 for c in t}
    return {c: (len(pairs) - same(pairs)) * 100 // len(every) for c, pairs in t.items()}


def body(ctx):
    t = tables()
    tag, fresh = since()
    rows, pct = [], progress(t)
    for code in LOCALE:
        pairs = t[code]
        new = f'<td>{len(fresh.get(code, ()))}</td>' if tag else ''
        bar = (f'<td class="tr-pct"><span class="tr-bar" role="img" aria-label="{ctx.esc(ctx.F("In its own words: %s", str(pct[code]) + "%"))}"><i style="width:{pct[code]}%"></i></span>'
               f' <b>{pct[code]}%</b></td>')
        rows.append(f'<tr><th scope="row"><span lang="{code}">{NAMES[code]}</span></th>{bar}<td>{len(pairs)}</td><td>{same(pairs)}</td>{new}'
                    f'<td><button type="button" class="btn line small" data-lang="{code}">[[Look through it]]</button></td></tr>')
    new_head = f'<th scope="col">{ctx.F("New since %s", tag)}</th>' if tag else ''
    new_tick = (f'<label class="tick"><input type="checkbox" id="tr-new"> {ctx.F("Only those new since %s", tag)}</label>' if tag else '')
    new_note = (f'<p class="tr-new-note">{ctx.F("New since %s: phrases added to the add-on, or worded differently, since that release. They have had the least checking, so they are a good place to start.", tag)}</p>' if tag else '')
    opts = "".join(f'<option value="{c}"{" selected" if c == (ctx.lang if ctx.lang in LOCALE else "de") else ""}>{NAMES[c]}</option>' for c in LOCALE)
    return f'''<!-- Help with translations (14.0). pages/translate/body.py; see site-src/PAGES.md. -->
<div class="wrap narrow page-head">
  <h1>[[Help with translations]]</h1>
  <p class="lede">[[Fantasy Glass UI speaks nine languages. The eight besides English were translated by machine and have not been checked by native speakers, so some lines will read oddly. If you speak one of them, you can put that right.]]</p>
</div>
<div class="wrap narrow tr">
  <table class="tr-sum">
    <thead><tr><th scope="col">[[Language]]</th><th scope="col">[[Translated]]</th><th scope="col">[[Phrases]]</th><th scope="col">[[Still in English]]</th>{new_head}<th scope="col"><span class="sr">[[Look through it]]</span></th></tr></thead>
    <tbody>{"".join(rows)}</tbody>
  </table>
  <section id="look" aria-labelledby="h-look">
    <h2 id="h-look">[[Find a phrase]]</h2>
    <div class="tr-tools">
      <label>[[Words of]] <select id="tr-src"><option value="addon" selected>[[The add-on]]</option><option value="site">[[This website]]</option></select></label>
      <label>[[Language]] <select id="tr-lang">{opts}</select></label>
      <label class="grow">[[Search]] <input type="search" id="tr-q" autocomplete="off"></label>
      <label class="tick"><input type="checkbox" id="tr-same"> [[Only those still in English]]</label>
      {new_tick}
    </div>
    {new_note}
    <p id="tr-count" class="tr-count" role="status"></p>
    <div id="tr-marks" class="tr-marks card" hidden><span id="tr-marks-count" role="status"></span>
      <a id="tr-marks-send" class="btn small" href="#" rel="noopener">[[Send the marked lines]]</a>
      <button type="button" class="btn line small" id="tr-marks-clear">[[Clear the marks]]</button></div>
    <ol id="tr-list" class="tr-list"></ol>
    <p><button type="button" class="btn line small" id="tr-more" hidden>[[Show more]]</button></p>
  </section>
  <section class="tr-how" aria-labelledby="h-how">
    <h2 id="h-how">[[Send a fix]]</h2>
    {HOW}
  </section>
</div>
'''


def site_tables():
    """(15.0, idea 194) {code: [(english, translation), ...]}: this website's own words (site_tr.py), sorted."""
    import sys
    sys.path.insert(0, os.path.normpath(os.path.join(HERE, "..", "..")))
    from site_tr import SITE
    codes = list(LOCALE)
    return {c: sorted((en, tr[i]) for en, tr in SITE.items() if isinstance(tr, (list, tuple)) and len(tr) == len(codes)) for i, c in enumerate(codes)}


def extra(out_dir, values):
    d = os.path.join(out_dir, "translate", "data")
    os.makedirs(d, exist_ok=True)
    fresh = since()[1]
    for code, pairs in tables().items():
        new = fresh.get(code, set())                # (14.5: a third item, 1, marks a phrase new since the last release)
        with open(os.path.join(d, code + ".json"), "w", encoding="utf-8") as f:
            json.dump([[en, tr, 1] if en in new else [en, tr] for en, tr in pairs], f, ensure_ascii=False, separators=(",", ":"))
    for code, pairs in site_tables().items():        # (15.0) the website's own words: /translate/data/site-<code>.json
        with open(os.path.join(d, "site-" + code + ".json"), "w", encoding="utf-8") as f:
            json.dump([[en, tr] for en, tr in pairs], f, ensure_ascii=False, separators=(",", ":"))
