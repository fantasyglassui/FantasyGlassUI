# (15.5, idea 191) Search the whole site: the pages, the how-to guides and the players' guides, every theme, the common
# questions and known issues (made here, at build time, in the page's language), and every switch and command (read by
# script.js from /features.json, as the Features page does). Nothing is sent anywhere: the search runs in the browser.
# The address keeps the words: /search/?q=bags. See site-src/PAGES.md.
import html, importlib.util, json, os, re, sys

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.normpath(os.path.join(HERE, '..', '..'))
sys.path.insert(0, SRC)

KINDS = [('all', 'All'), ('page', 'Pages'), ('guide', 'Guides'), ('theme', 'Themes'), ('help', 'Help'),
         ('switch', 'Switches'), ('command', 'Commands')]


def _mod(folder):
    spec = importlib.util.spec_from_file_location('search_' + folder.replace('-', '_'), os.path.join(SRC, 'pages', folder, 'body.py'))
    mod = importlib.util.module_from_spec(spec); spec.loader.exec_module(mod)
    return mod


def plain(s):
    """Words without tags, entities as letters, spaces closed up, never the build's own markers."""
    s = html.unescape(re.sub(r'<[^>]+>', '', s))
    s = re.sub(r'\s+', ' ', s).strip()
    return s.replace('[[', '[ [').replace(']]', '] ]').replace('{{', '{ {').replace('}}', '} }')


def faq(ctx):
    """The common questions on Get started: (question, answer), translated."""
    src = open(os.path.join(SRC, 'pages', 'get-started', 'body.html'), encoding='utf-8').read()
    return [(plain(ctx.T(q)), plain(ctx.T(a))) for q, a in
            re.findall(r'<details class="q"><summary>\[\[(.+?)\]\]</summary><p>\[\[(.+?)\]\]</p></details>', src, re.S)]


def entries(ctx):
    """[{k: kind, t: title, x: text, u: address}] in the page's language (switches and commands come from the browser)."""
    from lang_meta import PAGES
    out = []
    add = lambda k, t, x, u: out.append({'k': k, 't': plain(t), 'x': plain(x)[:300], 'u': u})
    for p in PAGES:
        if p['slug'] in ('home', 'search') or p.get('dir') or not p.get('desc'): continue
        kind = 'guide' if p['slug'].startswith(('guide-and-gold', 'guides-gallery')) else 'page'
        add(kind, ctx.T(p['nav']), ctx.T(p['desc']), ctx.url(p['slug']))
    tp = _mod('theme-page')
    for t in tp.themes():
        add('theme', ctx.F(tp.TITLE, tp.name_in(t['n'], ctx.lang), ctx.T(t['f'])), tp.about(t, ctx), ctx.url('themes/' + tp.slug(t)))
    for q, a in faq(ctx):
        add('help', q, a, ctx.url('get-started') + '#faq')
    for g in _mod('guides-gallery').rows():
        add('guide', g['name'], f'{g["faction"]} {g["levels"][0]}-{g["levels"][1]} · ' + ', '.join(g['zones']), ctx.url('guides-gallery') + '#g-' + g['id'])
    ki = _mod('known-issues')
    _, issues = ki.load()
    for i in issues + ki.discord():
        if i.get('state') == 'open':
            add('help', i['title'], i.get('workaround') or '', ctx.url('known-issues') + (f'#issue-{i["number"]}' if 'number' in i else f'#d-{i["id"]}'))
    return out


def body(ctx):
    data = json.dumps(entries(ctx), ensure_ascii=False, separators=(',', ':')).replace('</', '<\\/')
    chips = ''.join(f'<button class="chip" type="button" data-k="{k}" aria-pressed="{str(k == "all").lower()}">[[{n}]]</button>' for k, n in KINDS)
    names = html.escape(json.dumps({k: ctx.T(n) for k, n in KINDS}, ensure_ascii=False), quote=True)
    return f'''<!-- Search (15.5, idea 191). pages/search/body.py and script.js; see site-src/PAGES.md. -->
<div class="wrap narrow page-head">
  <h1>[[Search the site]]</h1>
  <p class="lede">[[Every page, guide, theme, common question, switch and command, in one search. It runs in your browser: nothing you type is sent anywhere.]]</p>
</div>
<div class="wrap narrow srch">
  <form class="srch-form" role="search" id="sform" action="">
    <label for="sq" class="sr-only">[[Search the site]]</label>
    <input class="search" id="sq" name="q" type="search" placeholder="[[Bags, a theme, a command…]]" autocomplete="off">
  </form>
  <div class="filters" id="skinds" role="group" aria-label="[[Show]]">{chips}</div>
  <p class="count" id="scount" role="status" aria-live="polite" data-one="[[1 result]]" data-many="[[%d results]]" data-none="[[Nothing matches that. Try a shorter word, or another language's word for it.]]" data-start="[[Type a word to search.]]">[[Type a word to search.]]</p>
  <ol class="srch-list" id="slist" data-kinds="{names}"></ol>
  <p><button type="button" class="btn line small" id="smore" hidden>[[Show more]]</button></p>
  <noscript><p>[[The search runs in your browser, so it needs JavaScript. Every page is also in the menu at the top.]]</p></noscript>
  <script type="application/json" id="sidx">{data}</script>
</div>
'''
