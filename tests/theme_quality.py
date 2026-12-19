# The themes' quality bar (14.0 theme overhaul, idea 98): every theme in FantasyGlassUI/Core.lua is measured.
#   python3 tests/theme_quality.py      prints each failure and exits 1 if any.
# Checks: words readable (text 7:1, dim 4.5:1 to the background, dark on light themes; text 7:1 on the lighter header band too); a border you can see (2.5:1 to the background);
# on a light theme, the game's white and gold words 7:1 on the dark panel its windows keep (LightPanels.lua);
# no two themes with the same name (the family prefix aside; "High contrast" is one per family on purpose);
# no look-alike twins in a family (background, accent and border together at least TWIN apart);
# each family's accents spread round the color wheel (at least 7 hue groups, none with more than 30%).
import re, os, sys, math, itertools, colorsys
from collections import defaultdict
from collections import Counter
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = open(os.path.join(ROOT, 'FantasyGlassUI', 'Core.lua'), encoding='utf-8').read()

def themes():
    a = SRC.index('ns.themes = {'); b = SRC.index('\n}\n', a)
    parts = re.split(r'^    (\w+)\s*=\s*\{', SRC[a:b], flags=re.M)
    out = []
    for key, body in zip(parts[1::2], parts[2::2]):
        name = re.search(r'name = "([^"]+)"', body).group(1)
        if 'accent = "CLASS"' in body and 'bg =' not in body: continue   # built from the class color at login
        def col(k):
            m = re.search(r'\b' + k + r' = \{\s*([\d.]+),\s*([\d.]+),\s*([\d.]+)', body)
            return tuple(map(float, m.groups())) if m else None
        ac = re.search(r'accent = "(\w+)"', body)
        out.append(dict(key=key, name=name, acc=accents().get(ac.group(1)) if ac else None, bg=col('bg'), border=col('border'), text=col('text'), dim=col('dim')))
    return out + signature_themes()

def signature_themes():
    """(15.7) The Signature collection (FantasyGlassUI/SignatureThemes.lua), its colors worked out as that file does,
    named "<Family>: Signature <Name>" so they stay apart from the older themes of the same name."""
    path = os.path.join(ROOT, 'FantasyGlassUI', 'SignatureThemes.lua')
    if not os.path.exists(path): return []
    sig = open(path, encoding='utf-8').read()
    more = os.path.join(ROOT, 'FantasyGlassUI', 'SignatureThemes16.lua')      # (16.0) five more designs a family
    if os.path.exists(more): sig += '\n' + open(more, encoding='utf-8').read()
    specs = re.findall(r'\{"(\w+)", "([^"]+)", "(\w+)", "(\w+)", "(\w{6})", "(\w{6})", "(\w{6})"', sig)
    fin = {k: h for k, _, h in re.findall(r'(\w+)=\{"(\w+)", "(\w{6})"', sig)}
    rgb = lambda h: tuple(int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
    mix = lambda a, b, t: tuple(a[i] * (1 - t) + b[i] * t for i in range(3))
    def lin(v): return v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4
    def L(c): return .2126 * lin(c[0]) + .7152 * lin(c[1]) + .0722 * lin(c[2])
    def readable(c, plate, bg):
        g = max(L(plate), L(bg))
        if (L(c) + .05) / (g + .05) >= 4.5: return c
        for i in range(1, 11):
            v = mix(c, (1, 1, 1), i * .1)
            if (L(v) + .05) / (g + .05) >= 4.5: return v
        return (1, 1, 1)
    out, acc = [], accents()
    for key, name, fam, ac, bg, bd, pl in specs:
        bg, bd, pl, hl = rgb(bg), rgb(bd), rgb(pl), rgb(fin[key])
        out.append(dict(key='SIG_' + key, name=f'{fam.title()}: Signature {name}', acc=acc.get(ac), bg=bg, border=bd, plate=pl, signature=True,
                        text=readable(mix((.98, .98, .98), hl, .36), pl, bg), dim=readable(mix((.80, .81, .83), hl, .18), pl, bg)))
    return out

def lum(c):
    f = lambda x: x / 12.92 if x <= 0.03928 else ((x + 0.055) / 1.055) ** 2.4
    r, g, b = map(f, c); return 0.2126 * r + 0.7152 * g + 0.0722 * b

def contrast(a, b):
    x, y = sorted((lum(a), lum(b)), reverse=True); return (x + 0.05) / (y + 0.05)

TWIN = 0.1

def accents():
    a = SRC.index('ns.accents = {'); b = SRC.index('\n}\n', a)
    return {m[0]: tuple(map(float, m[1:])) for m in re.findall(r'^\s+(\w+)\s*=\s*\{\s*([\d.]+),\s*([\d.]+),\s*([\d.]+)', SRC[a:b], re.M)}

def likeness(x, y):
    """How far apart two themes look: the background counts four times, then the accent and the border."""
    return math.dist(x['bg'], y['bg']) * 4 + math.dist(x['acc'], y['acc']) + math.dist(x['border'], y['border'])

def hue_group(c):
    h, l, sat = colorsys.rgb_to_hls(*c)
    if sat < 0.25 or max(c) - min(c) < 0.15: return 'neutral'
    h *= 360
    for lim, n in ((15, 'red'), (35, 'orange'), (55, 'gold'), (150, 'green'), (195, 'teal'), (245, 'blue'), (290, 'violet'), (340, 'pink'), (361, 'red')):
        if h < lim: return n

def short(name): return name.split(': ', 1)[-1].split(' (')[0]

HEADER_LIFT = {'Glass': 0.07, 'Fantasy': 0.06, 'Celestial': 0.08}

def header_band(t):
    """(14.0, theme idea 9) the lighter header band, as ns.HeaderBandColor works it out (ThemeAccentRoles.lua)."""
    bg, text, acc = t['bg'], t['text'], t['acc']
    k = HEADER_LIFT.get(t['name'].split(':')[0], 0.07)
    need = min(3, contrast(acc, bg)) if acc else 0
    while k > 0.005:
        c = tuple(bg[i] + (text[i] - bg[i]) * k for i in range(3))
        if contrast(text, c) >= 7 and (not acc or contrast(acc, c) >= need): return c
        k -= 0.01
    return bg

def problems():
    ts, out = themes(), []
    if len(ts) < 100: out.append(f'only {len(ts)} themes read from Core.lua (the reader is out of step)')
    for t in ts:
        for k in ('bg', 'border', 'text', 'dim'):
            if not t[k]: out.append(f'{t["key"]}: no {k}')
        if not all(t[k] for k in ('bg', 'border', 'text', 'dim')): continue
        if contrast(t['text'], t['bg']) < 7: out.append(f'{t["key"]}: text {contrast(t["text"], t["bg"]):.2f}:1, below 7:1')
        if contrast(t['dim'], t['bg']) < 4.5: out.append(f'{t["key"]}: dim text {contrast(t["dim"], t["bg"]):.2f}:1, below 4.5:1')
        if contrast(t['border'], t['bg']) < 2.5: out.append(f'{t["key"]}: border {contrast(t["border"], t["bg"]):.2f}:1, below 2.5:1')
        if lum(t['bg']) > 0.18:     # a light theme: the game's own windows keep a dark panel made from it (ns.GamePalette)
            ink = tuple(0.035 + c * 0.13 for c in t['border'])
            words = tuple(x + (1 - x) * 0.35 for x in t['bg'])
            for what, c in (('white', (1, 1, 1)), ('gold', (1, 0.82, 0)), ('pale words', words)):
                if contrast(c, ink) < 7: out.append(f'{t["key"]}: the game\'s {what} on its dark panel {contrast(c, ink):.2f}:1, below 7:1')
        band = header_band(t)                                    # (14.0) words on the lighter header band
        if contrast(t['text'], band) < 7: out.append(f'{t["key"]}: text on the header band {contrast(t["text"], band):.2f}:1, below 7:1')
    for x, y in itertools.combinations(ts, 2):
        if x['name'].split(':')[0] != y['name'].split(':')[0] or not (x['acc'] and y['acc'] and x['bg'] and y['bg']): continue
        if likeness(x, y) < TWIN: out.append(f'{x["key"]} and {y["key"]} look alike ({likeness(x, y):.3f}, under {TWIN})')
    fam = defaultdict(Counter)
    for t in ts:
        if t['acc']: fam[t['name'].split(':')[0]][hue_group(t['acc'])] += 1
    for f, c in fam.items():
        total, (top, most) = sum(c.values()), c.most_common(1)[0]
        if len(c) < 7: out.append(f'{f}: accents in only {len(c)} hue groups ({", ".join(c)})')
        if most > 0.3 * total: out.append(f'{f}: {most} of {total} accents are {top}')
    for n, c in Counter(short(t['name']) for t in ts).items():
        if c > 1 and n != 'High contrast': out.append(f'the name "{n}" is used by {c} themes')
    return out

if __name__ == '__main__':
    p = problems()
    for x in p: print(x)
    print(f'themes: {len(themes())} measured, {len(p)} problems')
    sys.exit(1 if p else 0)
