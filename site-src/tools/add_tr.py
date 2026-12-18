# Add phrases to every language table (FantasyGlassUI_Locales/Locales_<code>.lua).   python3 add_tr.py phrases.json
# phrases.json: { "English": ["de", "fr", "es", "ru", "pt", "it", "ko", "zh"], ... }
# (15.7) One file per language: each phrase goes at the top of that language's table, unless the table has it.
import sys, json, re
import os
FOLDER = os.path.normpath(os.path.dirname(os.path.abspath(__file__)) + '/../../FantasyGlassUI_Locales')
ORDER = ['deDE', 'frFR', 'esES', 'ruRU', 'ptBR', 'itIT', 'koKR', 'zhCN']
data = json.load(open(sys.argv[1], encoding='utf-8'))
def esc(t): return t.replace('\\', '\\\\').replace('"', '\\"').replace('\n', '\\n')
for i, code in enumerate(ORDER):
    path = os.path.join(FOLDER, f'Locales_{code}.lua')
    src = open(path, encoding='utf-8').read()
    head = f'ns.locales.{code} = {{'
    at = src.index(head) + len(head)
    end = src.index('\n}', at)
    have = set(re.findall(r'^    \["((?:[^"\\]|\\.)*)"\]', src[at:end], re.M))
    lines = []
    for en, tr in data.items():
        assert len(tr) == 8, en
        if esc(en) in have: continue
        lines.append(f'    ["{esc(en)}"] = "{esc(tr[i])}",')
    if lines: src = src[:at] + '\n' + '\n'.join(lines) + src[at:]
    open(path, 'w', encoding='utf-8').write(src)
print('added', len(data), 'phrases')
