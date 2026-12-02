# Help with translations (14.0, roadmap: Help with translations). Every phrase of the add-on in each of its eight
# other languages, read from FantasyGlassUI_Locales/Locales.lua at build time: how many there are, how many still
# read the same as the English (likely not translated), a search across them, and a way to send a fix.
# body(ctx) writes the page; extra() writes /translate/data/<code>.json (pairs of English and translation), which
# script.js loads when a language is picked.
import json, os

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", "..", ".."))
LOCALE = {"de": "deDE", "fr": "frFR", "es": "esES", "ru": "ruRU", "pt": "ptBR", "it": "itIT", "ko": "koKR", "zh": "zhCN"}
NAMES = {"de": "Deutsch", "fr": "Français", "es": "Español", "ru": "Русский", "pt": "Português", "it": "Italiano", "ko": "한국어", "zh": "中文"}
_tables = None


def tables():
    """{code: [(english, translation), ...]} in the file's order of English phrases (sorted, so the pages are stable)."""
    global _tables
    if _tables is None:
        try:
            import lupa
        except ImportError:
            raise SystemExit("build_site.py: pages/translate needs lupa (pip install -r tests/requirements.txt)")
        lua = lupa.LuaRuntime(unpack_returned_tuples=True)
        lua.execute('FantasyGlassUI = { locales = {}, FolderFileDone = function() end }')
        src = open(os.path.join(ROOT, "FantasyGlassUI_Locales", "Locales.lua"), encoding="utf-8").read()
        r = lua.eval('function(src) local fn, e = load(src, "Locales", "t"); if not fn then return false, e end; return pcall(fn) end')(src)
        ok, err = (r[0], r[1]) if isinstance(r, tuple) else (r, None)
        if not ok: raise SystemExit(f"build_site.py: pages/translate could not read Locales.lua: {err}")
        loc = lua.eval("FantasyGlassUI.locales")
        _tables = {}
        for code, name in LOCALE.items():
            t = loc[name]
            _tables[code] = sorted((str(k), str(v)) for k, v in t.items()) if t is not None else []
    return _tables


HOW = ('<p>[[Each phrase has a "Suggest a fix" link that opens a note on GitHub with the English and the current translation filled in: write the better one under it. No account there? Post it on <a href="{{discord}}">Discord</a> instead.]]</p>\n'
       '    <p>[[Keep any %s or %d in a phrase: that is where a number or a name goes. Fixes go into the next release, with thanks in the changelog.]]</p>')


def same(pairs):
    # (a phrase that reads the same as the English and has letters in it: names and codes aside, likely not translated)
    return sum(1 for en, tr in pairs if en == tr and any(c.isalpha() for c in en) and " " in en)


def body(ctx):
    t = tables()
    rows = []
    for code in LOCALE:
        pairs = t[code]
        rows.append(f'<tr><th scope="row"><span lang="{code}">{NAMES[code]}</span></th><td>{len(pairs)}</td><td>{same(pairs)}</td>'
                    f'<td><button type="button" class="btn line small" data-lang="{code}">[[Look through it]]</button></td></tr>')
    opts = "".join(f'<option value="{c}"{" selected" if c == (ctx.lang if ctx.lang in LOCALE else "de") else ""}>{NAMES[c]}</option>' for c in LOCALE)
    return f'''<!-- Help with translations (14.0). pages/translate/body.py; see site-src/PAGES.md. -->
<div class="wrap narrow page-head">
  <h1>[[Help with translations]]</h1>
  <p class="lede">[[Fantasy Glass UI speaks nine languages. The eight besides English were translated by machine and have not been checked by native speakers, so some lines will read oddly. If you speak one of them, you can put that right.]]</p>
</div>
<div class="wrap narrow tr">
  <table class="tr-sum">
    <thead><tr><th scope="col">[[Language]]</th><th scope="col">[[Phrases]]</th><th scope="col">[[Still in English]]</th><th scope="col"><span class="sr">[[Look through it]]</span></th></tr></thead>
    <tbody>{"".join(rows)}</tbody>
  </table>
  <section id="look" aria-labelledby="h-look">
    <h2 id="h-look">[[Find a phrase]]</h2>
    <div class="tr-tools">
      <label>[[Language]] <select id="tr-lang">{opts}</select></label>
      <label class="grow">[[Search]] <input type="search" id="tr-q" autocomplete="off"></label>
      <label class="tick"><input type="checkbox" id="tr-same"> [[Only those still in English]]</label>
    </div>
    <p id="tr-count" class="tr-count" role="status"></p>
    <ol id="tr-list" class="tr-list"></ol>
    <p><button type="button" class="btn line small" id="tr-more" hidden>[[Show more]]</button></p>
  </section>
  <section class="tr-how" aria-labelledby="h-how">
    <h2 id="h-how">[[Send a fix]]</h2>
    {HOW}
  </section>
</div>
'''


def extra(out_dir, values):
    d = os.path.join(out_dir, "translate", "data")
    os.makedirs(d, exist_ok=True)
    for code, pairs in tables().items():
        with open(os.path.join(d, code + ".json"), "w", encoding="utf-8") as f:
            json.dump(pairs, f, ensure_ascii=False, separators=(",", ":"))
