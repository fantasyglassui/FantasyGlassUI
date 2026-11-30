# A picture of every theme (14.0 theme overhaul, idea 94): one sheet per family, each theme as a small window
# with its title, accent bar, plate, dim text and border.   python3 tests/theme_sheet.py [out_dir]
# Writes themes-glass.png, themes-fantasy.png, themes-celestial.png (default: the current folder).
import os, sys, re
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import theme_quality as q
from PIL import Image, ImageDraw, ImageFont

def font(size):
    for f in ('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', '/System/Library/Fonts/Supplemental/Arial.ttf', 'C:/Windows/Fonts/arial.ttf'):
        if os.path.exists(f): return ImageFont.truetype(f, size)
    return ImageFont.load_default()

def colors(key):
    body = q.SRC[q.SRC.index('\n    ' + key + ' '):]
    def col(k):
        m = re.search(r'\b' + k + r' = \{\s*([\d.]+),\s*([\d.]+),\s*([\d.]+)', body)
        return tuple(round(float(x) * 255) for x in m.groups())
    return {k: col(k) for k in ('bg', 'border', 'plate', 'text', 'dim', 'faint')}

def sheet(family, out):
    ts = [t for t in q.themes() if t['name'].startswith(family + ':')]
    cols, W, H = 4, 260, 120
    rows = (len(ts) + cols - 1) // cols
    img = Image.new('RGB', (cols * (W + 12) + 12, rows * (H + 12) + 12), (24, 24, 26))
    d, f, small = ImageDraw.Draw(img), font(14), font(12)
    for i, t in enumerate(ts):
        c = colors(t['key'])
        x, y = 12 + (i % cols) * (W + 12), 12 + (i // cols) * (H + 12)
        acc = tuple(round(v * 255) for v in t['acc']) if t['acc'] else c['text']
        d.rectangle([x, y, x + W, y + H], fill=c['bg'], outline=c['border'], width=2)
        d.rectangle([x + 2, y + 2, x + W - 2, y + 26], fill=c['plate'])
        d.text((x + 10, y + 6), q.short(t['name']), fill=c['text'], font=f)
        d.rectangle([x + 10, y + 36, x + 110, y + 44], fill=acc)
        d.text((x + 10, y + 54), 'Dim text: quests, notes', fill=c['dim'], font=small)
        d.text((x + 10, y + 74), 'Faint text: hints', fill=c['faint'], font=small)
        d.text((x + 10, y + 96), t['key'], fill=c['faint'], font=small)
    img.save(os.path.join(out, 'themes-' + family.lower() + '.png'))
    return len(ts)

if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else '.'
    for fam in ('Glass', 'Fantasy', 'Celestial'): print(fam, sheet(fam, out))
