# (15.0, idea 192) The settings builder: pick a theme and the switches on the website, and paste one code into the game.
# The code is a profile string (SUI1!, the add-on's own share format, FantasyGlassUI/Profiles.lua), made in the browser
# by script.js. It holds only the theme and the switches changed from how the add-on comes, so everything else stays as
# it comes. In the game it is taken through /fgui sharepreview (Preview, then Use), which saves it as a new profile
# beside yours: nothing of the player's own is overwritten.
#
# What is offered is read from the add-on at build time, never typed here: the switches from site/features.json, each
# switch's default from ns.defaults in FantasyGlassUI/Core.lua (only true/false settings; a switch with no plain
# default there is left out), and each theme's key and accent from ns.themes, matched to site/data.js by its name.
import json, os, re

HERE = os.path.dirname(os.path.abspath(__file__))
SITE = os.path.normpath(HERE + '/../../site')
REPO = os.path.normpath(HERE + '/../../..')
HEADER = 'SUI1!'


def _core():
    return open(os.path.join(REPO, 'FantasyGlassUI', 'Core.lua'), encoding='utf-8').read()


def bool_defaults(src=None):
    """{key: True/False} for every plain true/false setting in ns.defaults (Core.lua)."""
    s = src or _core()
    i = s.index('ns.defaults = {')
    j = s.index('\n}\n', i)
    return {k: v == 'true' for k, v in re.findall(r'^    (\w+)\s*=\s*(true|false)\s*,', s[i:j], re.M)}


def theme_keys(src=None):
    """{(family, name): (key, accent)} from ns.themes in Core.lua ("Glass: Frost (...)" -> ("Glass", "Frost"))."""
    s = src or _core()
    out = {}
    for key, name, accent in re.findall(r'^    ([A-Z][A-Z0-9_]*)\s*=\s*\{\s*name\s*=\s*"([^"]+)",\s*style\s*=\s*"\w+"(?:,\s*accent\s*=\s*"(\w+)")?', s, re.M):
        if ': ' not in name: continue
        fam, n = name.split(': ', 1)
        out[(fam, re.sub(r' \(.*\)$', '', n))] = (key, accent or '')
    return out


def site_themes():
    js = open(os.path.join(SITE, 'data.js'), encoding='utf-8').read()
    return json.loads(re.search(r'window.FG_THEMES=(\[.*?\]);', js, re.S).group(1))


def data():
    """What script.js needs: the sections and their switches with defaults, and the themes with their keys."""
    d = bool_defaults()
    feats = json.load(open(os.path.join(SITE, 'features.json'), encoding='utf-8'))
    secs = []
    for sec in feats['sections']:
        items = [{'k': it['key'], 'l': it['label'], 'd': it.get('desc', ''), 'on': d[it['key']]} for it in sec['items'] if it['key'] in d]
        if items: secs.append({'t': sec['title'], 'items': items})
    keys = theme_keys()
    themes = []
    for t in site_themes():
        k = keys.get((t['f'], t['n']))
        if k and t.get('bg'):
            themes.append({'f': t['f'], 'n': t['n'], 'key': k[0], 'acc': k[1], 'bg': t['bg'], 'bd': t['bd'], 'ac': t['ac'], 'tx': t.get('tx', '#f0f0f0')})
    if not themes: raise SystemExit('pages/settings-builder: no theme of site/data.js matched a theme in Core.lua')
    return {'header': HEADER, 'defaultTheme': 'SMOKE', 'sections': secs, 'themes': themes}


# ---- the same encoding as Profiles.lua's Encode (for the tests and the sample in tests/smoke.py) --------------------
def encode(v):
    if isinstance(v, bool): return 'T' if v else 'F'
    if isinstance(v, (int, float)): return 'N' + format(v, '.10g') + ';'
    if isinstance(v, str): return 'S' + str(len(v.encode('utf-8'))) + ':' + v
    return '{' + ''.join(encode(k) + encode(v[k]) for k in sorted(v, key=str)) + '}'


def code(changes, theme=None, accent=None):
    """The profile string for {key: bool} changes and a theme key (as script.js makes it)."""
    t = dict(changes)
    if theme: t['theme'] = theme
    if accent: t['accent'] = accent
    return HEADER + encode(t)


def body(ctx):
    blob = json.dumps(data(), ensure_ascii=False, separators=(',', ':')).replace('</', '<\\/')
    return f'''<!-- The settings builder (15.0). pages/settings-builder/body.py and script.js; see site-src/PAGES.md. -->
<div class="wrap page-head">
  <span class="eyebrow">[[Set it up here]]</span>
  <h1>[[Settings builder]]</h1>
  <p class="lede">[[Choose a theme and the switches you want, then paste one code into the game. Every switch starts as it comes with the add-on.]]</p>
  {{{{status}}}}
</div>
<div class="wrap sb">
  <noscript><p class="placeholder">[[The settings builder runs in your browser, so it needs JavaScript.]]</p></noscript>
  <div class="sb-grid">
    <div class="sb-pick">
      <section class="sb-theme" aria-labelledby="sb-h-theme">
        <h2 id="sb-h-theme">[[Theme]]</h2>
        <label class="sb-row"><span class="sr-only">[[Theme]]</span><select id="sb-theme" class="field"></select></label>
        <div class="sb-swatch cut" id="sb-swatch" aria-hidden="true"><i></i><b id="sb-swatch-name"></b><span></span></div>
      </section>
      <section aria-labelledby="sb-h-sw">
        <h2 id="sb-h-sw">[[Switches]]</h2>
        <div class="tools"><input class="search" id="sb-q" type="search" autocomplete="off" placeholder="[[Search the switches]]" aria-label="[[Search the switches]]">
          <label class="tick"><input type="checkbox" id="sb-changed"> [[Only what I changed]]</label></div>
        <p class="count" id="sb-count" role="status"></p>
        <div id="sb-secs"></div>
      </section>
    </div>
    <aside class="sb-out card filled" aria-labelledby="sb-h-code">
      <h2 id="sb-h-code">[[Your code]]</h2>
      <p class="dim" id="sb-sum"></p>
      <label><span class="sr-only">[[Your code]]</span><textarea id="sb-code" class="field" rows="5" readonly spellcheck="false"></textarea></label>
      <div class="cta"><button class="btn" type="button" id="sb-copy">[[Copy the code]]</button><button class="btn line" type="button" id="sb-reset">[[Start again]]</button></div>
      <p class="faint" id="sb-link-row"><a id="sb-link" href="#">[[A link to these choices]]</a> · [[Save it or send it: it opens this page with the same choices.]]</p>
      <h3>[[In the game]]</h3>
      <ol>
        <li>[[Type <code>/fgui sharepreview</code> and paste the code into the box.]]</li>
        <li>[[Press <b>Preview</b>: it says what the code holds. Then press <b>Use</b>.]]</li>
        <li>[[It is saved as a new profile, named Shared and the day. Open <code>/fgui</code>, Layout and profiles › Profiles, pick it and press <b>Use</b>.]]</li>
      </ol>
      <p class="faint">[[Your own profile is kept as it is, so you can go back to it there. The code holds only the theme and the switches you changed; everything else starts as it comes. It is plain text the add-on reads, never runs.]]</p>
    </aside>
  </div>
  <script type="application/json" id="sb-data">{blob}</script>
</div>
'''
