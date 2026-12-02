# Draws a bar texture for each of the two families that had none of their own (14.0, idea 171), beside
# Media/bar_glass.tga (Glass) and Media/bar.tga (plain), same size (256x32), white (tinted in the game by the
# bar's own color), lit from the top:
#   bar_fantasy.tga    hammered metal: a bright bevel along the top edge, a dark groove under it, a soft round
#                      body, a hard lower lip, and faint brushed lines along the bar
#   bar_celestial.tga  starlight: a glowing core band through the middle, fading to both edges, a thin bright
#                      thread along the core, and a few faint motes
# A status bar stretches its texture along its length, so all the shape is across it (top to bottom); what runs
# along it is faint enough to stretch without showing.
#   python3 tools/bars_family.py [preview_dir]
import os, sys, math, random
from PIL import Image, ImageDraw
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MEDIA = os.path.join(ROOT, 'FantasyGlassUI', 'Media')
W, H = 256, 32

def clamp(v): return max(0, min(255, int(round(v))))

def fantasy():
    im = Image.new('RGBA', (W, H)); px = im.load()
    rnd = random.Random(171)
    rows = []
    for y in range(H):
        t = y / (H - 1)
        v = 150 + 70 * math.sin(math.pi * min(1.0, t * 1.15))      # the rounded body, brightest a little above the middle
        if y <= 1: v = 255                                           # the bevel along the top
        elif y == 2: v = 236
        elif y == 3: v = 120                                         # the groove under it
        elif y >= H - 2: v = 105                                     # the lower lip
        elif y == H - 3: v = 200                                     # light caught on the lip
        rows.append(v)
    grain = [rnd.uniform(-7, 7) for _ in range(H)]                   # brushed lines: each row a shade apart
    for y in range(H):
        for x in range(W):
            v = rows[y] + (grain[y] if 3 < y < H - 3 else 0) + 3 * math.sin(x / 9.0 + y)   # (barely there along it)
            g = clamp(v)
            px[x, y] = (g, g, g, 255)
    return im

def celestial():
    im = Image.new('RGBA', (W, H)); px = im.load()
    for y in range(H):
        t = (y + 0.5) / H - 0.5                                      # -0.5 .. 0.5 across the bar
        core = math.exp(-(t / 0.20) ** 2)                            # the glowing band
        v = 150 + 92 * core
        if abs(t) < 0.04: v = 255                                    # the bright thread
        if y == 0: v = 196                                           # a soft rim of light at the top
        for x in range(W):
            g = clamp(v)
            px[x, y] = (g, g, g, 255)
    rnd = random.Random(56)
    d = ImageDraw.Draw(im)
    for _ in range(14):                                              # faint motes, off the thread
        x = rnd.randrange(4, W - 4); y = rnd.choice([rnd.randrange(5, 12), rnd.randrange(20, 27)])
        g = px[x, y][0]
        d.point((x, y), fill=(clamp(g + 40),) * 3 + (255,))
    return im

def preview(out):
    os.makedirs(out, exist_ok=True)
    bars = {'glass': 'bar_glass.tga', 'plain': 'bar.tga', 'fantasy': 'bar_fantasy.tga', 'celestial': 'bar_celestial.tga'}
    tints = [(0.30, 0.80, 0.35), (0.90, 0.30, 0.25), (0.25, 0.50, 1.0), (0.95, 0.80, 0.25)]
    for bgname, bg in (('dark', (18, 20, 26)), ('light', (225, 222, 212))):
        sheet = Image.new('RGB', (4 * 230 + 20, len(bars) * 4 * 26 + 20), bg)
        y = 10
        for name, f in bars.items():
            src = Image.open(os.path.join(MEDIA, f)).convert('RGBA')
            for (r, g, b) in tints:
                x = 10
                for w, h, fill in ((220, 22, 1.0), (220, 22, 0.55), (160, 14, 0.8), (120, 10, 0.35)):
                    bar = src.resize((max(1, int(w * fill)), h), Image.BILINEAR)
                    tinted = Image.new('RGB', bar.size)
                    tp = tinted.load(); bp = bar.load()
                    for yy in range(bar.size[1]):
                        for xx in range(bar.size[0]):
                            v = bp[xx, yy][0] / 255.0
                            tp[xx, yy] = (int(r * v * 255), int(g * v * 255), int(b * v * 255))
                    trough = Image.new('RGB', (w, h), tuple(int(c * 0.35) for c in bg))
                    sheet.paste(trough, (x, y)); sheet.paste(tinted, (x, y))
                    x += 230
                y += 26
        sheet.save(os.path.join(out, 'bars_family_%s.png' % bgname))

if __name__ == '__main__':
    fantasy().save(os.path.join(MEDIA, 'bar_fantasy.tga'), compression=None)
    celestial().save(os.path.join(MEDIA, 'bar_celestial.tga'), compression=None)
    if len(sys.argv) > 1: preview(sys.argv[1])
