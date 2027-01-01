# Writes site/i18n/<code>.json: the site's own words (site_tr.py) plus the add-on's translations of
# every switch, section, command and news line, so the lists read as they do in the game.
import json, os, re, sys
S = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, S); sys.path.insert(0, S + '/words')
from site_tr import SITE, THEMES
from words import T
from words_more import M
from words_zh import Z
d = json.load(open(S + '/site/features.json'))
sys.path.insert(0, S + '/tools')
import make_news; make_news.write()               # (the Latest version box, from the add-on's What's new)
js = open(S + '/site/data.js').read()
news = json.loads(re.search(r'window.FG_NEWS=(\[.*?\]);', js, re.S).group(1))
keys = set()
for s in d['sections']:
    keys.add(s['title'])
    for i in s['items']:
        keys.add(i['label']); keys.add(i['desc'])
for c in d['commands']: keys.add(c['desc'])
for v in news: keys.update(v['items'])
keys.discard('')
CODES = ['de', 'fr', 'es', 'ru', 'pt', 'it', 'ko', 'zh']
def game(k, n):
    if n < 3: return T.get(k, (None,) * 3)[n]
    if n < 7: return M.get(k, (None,) * 4)[n - 3]
    return Z.get(k)
import sys as _sys_lt, os as _os_lt; _sys_lt.path.insert(0, _os_lt.path.join(_os_lt.path.dirname(_os_lt.path.abspath(__file__)), '../tools')); from locales_text import locales_text  # (15.7) one file per language
_lua = locales_text()
_parts = re.split(r'\nns\.locales\.(\w+) = \{', _lua)
_map = dict(zip(['deDE','frFR','esES','ruRU','ptBR','itIT','koKR','zhCN'], CODES))
LUA = {c: {} for c in CODES}
for i in range(1, len(_parts), 2):
    if _parts[i] in _map:
        for k, v in re.findall(r'^    \["((?:[^"\\]|\\.)*)"\] = "((?:[^"\\]|\\.)*)",', _parts[i + 1], re.M):
            LUA[_map[_parts[i]]][k.replace('\\"', '"')] = v.replace('\\"', '"')
# (17.0) the add-on's later files add lines another way: "ns.locales.deDE["k"] = "v"" and, inside a
# "local t = ns.locales.deDE" block, "if t["k"] == nil then t["k"] = "v" end". Read those too (the first
# word found for a key wins, as in the game, where a later file only fills what is missing).
_Q = r'"((?:[^"\\]|\\.)*)"'
for _name, _code in _map.items():
    for k, v in re.findall(r'ns\.locales\.' + _name + r'\[' + _Q + r'\] = ' + _Q, _lua):
        LUA[_code].setdefault(k.replace('\\"', '"'), v.replace('\\"', '"'))
for _block in re.split(r'\n(?=do\n)', _lua):
    _m = re.search(r'local t = ns\.locales\.(\w+)', _block)
    if not _m or _m.group(1) not in _map: continue
    for k, _k2, v in re.findall(r'if t\[' + _Q + r'\] == nil then t\[' + _Q + r'\] = ' + _Q + r' end', _block):
        LUA[_map[_m.group(1)]].setdefault(k.replace('\\"', '"'), v.replace('\\"', '"'))
os.makedirs(S + '/site/i18n', exist_ok=True)
for n, code in enumerate(CODES):
    out = {}
    for k in keys:
        v = game(k, n)
        if v: out[k] = v
    for k in keys:                                    # newer lines: straight from the add-on's own Locales.lua
        if k not in out and k in LUA[code]: out[k] = LUA[code][k]
    for k, v in THEMES.items(): out[k] = v[n]
    for k, v in SITE.items(): out[k] = v[n]
    miss = [k for k in keys if k not in out]
    json.dump(out, open(f'{S}/site/i18n/{code}.json', 'w'), ensure_ascii=False, separators=(',', ':'))
    print(code, len(out), 'missing from the game tables:', len(miss))
# every site phrase has all eight
for k, v in list(SITE.items()) + list(THEMES.items()):
    assert len(v) == 8 and all(x.strip() for x in v), k
    tags = lambda s: sorted(re.findall(r'<[^>]+>|%[sd]', s))
    assert all(tags(x) == tags(k) for x in v), ('markup differs', k)
need = json.load(open(S + '/keys_all.json'))
skip = {'Fantasy Glass UI', 'accent', 'rim'}
missing = [k for k in need if k not in SITE and k not in skip]
print('site phrases without a translation:', missing)
