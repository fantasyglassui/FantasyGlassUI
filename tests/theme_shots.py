# Screenshot tests for every theme (14.0, idea 294). Each theme in FantasyGlassUI/Core.lua is drawn as a small window
# (its panel, rim, heading plate, accent bar, the three kinds of words as bars, the Starcut corner cuts) and the picture
# is compared with the one kept in tests/theme_shots.json (a checksum per theme).
#   python3 tests/theme_shots.py              checks: fails on a theme that looks different, is new, has gone, or whose
#                                             picture is the same as another theme's
#   python3 tests/theme_shots.py --update     keeps the pictures as they are now (after a change to a theme on purpose)
#   python3 tests/theme_shots.py --out DIR    also writes the pictures: one sheet per family and one PNG per theme
# No lettering is drawn (fonts differ between machines), only shapes without smoothing, so a checksum is the same anywhere.
import hashlib, json, os, re, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import theme_quality as q
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
KEPT = os.path.join(HERE, 'theme_shots.json')
W, H, CUT = 160, 96, 8


def colors(key):
    a = q.SRC.index('\n    ' + key + ' ', q.SRC.index('ns.themes = {'))
    m = re.compile(r'^    \w+\s*=\s*\{', re.M).search(q.SRC, a + 2)
    body = q.SRC[a:m.start() if m else a + 2000]                                   # (this theme's lines only)

    def col(k):
        m = re.search(r'\b' + k + r' = \{\s*([\d.]+),\s*([\d.]+),\s*([\d.]+)', body)
        return tuple(round(float(x) * 255) for x in m.groups()) if m else None
    return {k: col(k) for k in ('bg', 'border', 'plate', 'text', 'dim', 'faint')}


def sig_colors(t):
    """(15.7) A Signature design's colours, worked out by theme_quality.py (they are not in Core.lua's table)."""
    to = lambda v: tuple(round(x * 255) for x in v)
    return {'bg': to(t['bg']), 'border': to(t['border']), 'plate': to(t['plate']), 'text': to(t['text']),
            'dim': to(t['dim']), 'faint': to(t['dim'])}


def shot(t):
    c = sig_colors(t) if t.get('signature') else colors(t['key'])
    acc = tuple(round(v * 255) for v in t['acc']) if t['acc'] else c['text']
    im = Image.new('RGB', (W, H), (0, 0, 0))
    d = ImageDraw.Draw(im)
    outline = [(CUT, 0), (W - 1 - CUT, 0), (W - 1, CUT), (W - 1, H - 1 - CUT), (W - 1 - CUT, H - 1), (CUT, H - 1), (0, H - 1 - CUT), (0, CUT)]
    d.polygon(outline, fill=c['bg'], outline=c['border'])                         # the panel, its rim, the four cuts
    d.rectangle([CUT, 2, W - 1 - CUT, 18], fill=c['plate'])                       # the heading plate
    d.rectangle([12, 7, 70, 12], fill=c['text'])                                 # the heading's words
    d.rectangle([12, 26, 80, 30], fill=acc)                                       # the accent bar
    for i, k in enumerate(('text', 'dim', 'faint')):                              # words, quieter words, hints
        d.rectangle([12, 40 + i * 12, 120 - i * 20, 44 + i * 12], fill=c[k])
    d.rectangle([W - 46, H - 24, W - 12, H - 10], fill=c['plate'], outline=c['border'])   # a button
    return im


def checksum(im):
    return hashlib.sha1(im.tobytes()).hexdigest()[:16]


def main(argv):
    themes = q.themes()
    shots = {t['key']: shot(t) for t in themes}
    now = {k: checksum(im) for k, im in shots.items()}
    if '--out' in argv:
        out = argv[argv.index('--out') + 1]
        os.makedirs(out, exist_ok=True)
        for k, im in shots.items():
            im.save(os.path.join(out, k + '.png'))
        for fam in ('Glass', 'Fantasy', 'Celestial'):
            keys = [t['key'] for t in themes if t['name'].startswith(fam + ':')]
            cols = 8
            sheet = Image.new('RGB', (cols * (W + 6) + 6, ((len(keys) + cols - 1) // cols) * (H + 6) + 6), (40, 40, 44))
            for i, k in enumerate(keys):
                sheet.paste(shots[k], (6 + (i % cols) * (W + 6), 6 + (i // cols) * (H + 6)))
            sheet.save(os.path.join(out, 'shots-' + fam.lower() + '.png'))
        print('pictures in', out)
    if '--update' in argv:
        with open(KEPT, 'w', encoding='utf-8') as f:
            json.dump(dict(sorted(now.items())), f, indent=1)
            f.write('\n')
        print('kept', len(now), 'theme pictures in', KEPT)
        return 0
    kept = json.load(open(KEPT, encoding='utf-8')) if os.path.exists(KEPT) else {}
    bad = []
    for k in sorted(now):
        if k not in kept:
            bad.append(k + ': a new theme with no kept picture (python3 tests/theme_shots.py --update)')
        elif kept[k] != now[k]:
            bad.append(k + ': looks different from its kept picture (on purpose? python3 tests/theme_shots.py --update)')
    for k in sorted(set(kept) - set(now)):
        bad.append(k + ': has a kept picture but is no longer a theme')
    seen, names = {}, {t['key']: t['name'] for t in themes}
    for k in sorted(now):
        if now[k] in seen and not ('High contrast' in names[k] and 'High contrast' in names[seen[now[k]]]):   # (one per family, alike on purpose)
            bad.append(k + ': looks exactly like ' + seen[now[k]])
        seen.setdefault(now[k], k)
    for line in bad:
        print('FAIL', line)
    print('theme pictures:', len(now), 'themes,', 'all as kept' if not bad else '%d problems' % len(bad))
    return 1 if bad else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
