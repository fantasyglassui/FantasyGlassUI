"""(14.5) The CurseForge description, from one source: the hand-written text in curseforge_description.md, with its
numbers and its list of sections taken from what the website shows (site/data.js for the themes, site/features.json
for the switches and commands), so the store page never says "eight light themes" when there are eleven.

    python3 site-src/tools/make_features.py          # (first, when the add-on's switches changed)
    python3 site-src/tools/make_curseforge.py         # writes FantasyGlassUI/DESCRIPTION.md: paste it on CurseForge
    python3 site-src/tools/make_curseforge.py --check # exit 1 when DESCRIPTION.md is not what the tool would write
    python3 site-src/tools/make_curseforge.py --stdout

It stops when the text names a /fgui command the add-on does not have, or links somewhere other than https, and
warns when its "New in" section is for an older version than the add-on's."""
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
S = os.path.dirname(HERE)
REPO = os.path.dirname(S)
TEMPLATE = os.path.join(HERE, 'curseforge_description.md')
OUT = os.path.join(REPO, 'FantasyGlassUI', 'DESCRIPTION.md')
SITE_URL = 'https://fantasyglassui.com'
WORDS = 'no one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen seventeen eighteen nineteen twenty'.split()


def word(n): return WORDS[n] if 0 <= n < len(WORDS) else str(n)


def themes():
    js = open(os.path.join(S, 'site', 'data.js'), encoding='utf-8').read()
    return json.loads(re.search(r'window.FG_THEMES=(\[.*?\]);', js, re.S).group(1))


def luminance(hexcolor):
    def lin(v):
        v /= 255
        return v / 12.92 if v <= 0.03928 else ((v + 0.055) / 1.055) ** 2.4
    n = int(hexcolor[1:], 16)
    return 0.2126 * lin(n >> 16) + 0.7152 * lin((n >> 8) & 255) + 0.0722 * lin(n & 255)


def light_themes(ts):
    """The pale themes: dark lettering on a light panel (as the Themes page's light or dark filter tells them)."""
    return [t for t in ts if t.get('bg') and t.get('tx') and luminance(t['tx']) < luminance(t['bg'])]


def features():
    return json.load(open(os.path.join(S, 'site', 'features.json'), encoding='utf-8'))


def slug(title):                                      # (the Features page's own: /features/#s-bags-and-bag-rules)
    return 's-' + re.sub(r'^-|-$', '', re.sub(r'[^a-z0-9]+', '-', title.lower()))


def addon_version():
    m = re.search(r'^ns\.version = "([^"]+)"', open(os.path.join(REPO, 'FantasyGlassUI', 'Core.lua'), encoding='utf-8').read(), re.M)
    return m.group(1) if m else ''


def command_words(feat):
    return {c['cmd'].split()[1] for c in feat['commands'] if len(c['cmd'].split()) > 1}


def values(feat=None, ts=None):
    feat = feat or features()
    ts = ts if ts is not None else themes()
    secs = '\n'.join(f'- **[{s["title"]}]({SITE_URL}/features/#{slug(s["title"])})**: {len(s["items"])} switches' for s in feat['sections'])
    return {
        'themes': str(len(ts)),
        'light': word(len(light_themes(ts))),
        'switches': str(sum(len(s['items']) for s in feat['sections'])),
        'commands': str(len(feat['commands'])),
        'feature_sections': secs,
    }


def problems(text, feat):
    """What would be wrong on the store page: an unknown command, a link that is not https."""
    bad, words = [], command_words(feat)
    for w in sorted(set(re.findall(r'/fgui ([a-z][a-z0-9]*)', text))):
        if w not in words: bad.append(f'/fgui {w} is not a command of the add-on (site/features.json)')
    for url in re.findall(r'\]\(([^)\s]+)\)', text):
        if not url.startswith('https://'): bad.append(f'a link that is not https: {url}')
    if '{{' in text or '}}' in text: bad.append('a {{value}} the tool does not know: ' + ', '.join(sorted(set(re.findall(r'\{\{(\w+)\}\}', text)))))
    return bad


def behind(text, version):
    """The "New in X.Y" heading's X.Y when it is older than the add-on's version, else None."""
    m = re.search(r'^## New in (\d+)\.(\d+)\s*$', text, re.M)
    v = re.match(r'(\d+)\.(\d+)', version or '')
    if m and v and (int(m.group(1)), int(m.group(2))) < (int(v.group(1)), int(v.group(2))):
        return f'{m.group(1)}.{m.group(2)}'
    return None


def render(template=None, feat=None, ts=None):
    t = template if template is not None else open(TEMPLATE, encoding='utf-8').read()
    t = re.sub(r'\A<!--.*?-->\n', '', t, flags=re.S)          # (the note at the top is for whoever edits it)
    feat = feat or features()
    vals = values(feat, ts)
    out = re.sub(r'\{\{(\w+)\}\}', lambda m: vals.get(m.group(1), m.group(0)), t)
    return out, problems(out, feat)


def main(argv):
    text, bad = render()
    if bad:
        sys.exit('make_curseforge.py:\n  ' + '\n  '.join(bad))
    old = behind(text, addon_version())
    if old:
        print(f'make_curseforge.py: the "New in {old}" section is older than the add-on ({addon_version()}): rewrite it in {os.path.relpath(TEMPLATE, REPO)}', file=sys.stderr)
    if '--stdout' in argv:
        sys.stdout.write(text); return
    if '--check' in argv:
        have = open(OUT, encoding='utf-8').read() if os.path.exists(OUT) else ''
        if have != text: sys.exit('make_curseforge.py: FantasyGlassUI/DESCRIPTION.md is not up to date: run python3 site-src/tools/make_curseforge.py')
        print('DESCRIPTION.md is up to date (%d characters)' % len(text)); return
    open(OUT, 'w', encoding='utf-8').write(text)
    print('FantasyGlassUI/DESCRIPTION.md: %d characters; paste it as the CurseForge description' % len(text))


if __name__ == '__main__':
    main(sys.argv[1:])
