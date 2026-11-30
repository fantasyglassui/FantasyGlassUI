# Draws FantasyGlassUI/Media/skyfeatures.tga (14.0, idea 13): four soft white pictures in a 2x2 atlas, tinted with
# the accent in the game: 0 a moon, 1 an aurora band, 2 a nebula, 3 a sun's glow.   python3 tools/sky_features.py
import os, math, random
from PIL import Image, ImageDraw, ImageFilter, ImageChops
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'FantasyGlassUI', 'Media', 'skyfeatures.tga')
S = 256

def moon():
    a = Image.new('L', (S, S), 0); d = ImageDraw.Draw(a)
    c, r = S / 2, 62
    d.ellipse([c - r, c - r, c + r, c + r], fill=235)
    shade = Image.new('L', (S, S), 0); ImageDraw.Draw(shade).ellipse([c - r + 34, c - r - 14, c + r + 34, c + r - 14], fill=200)
    a = ImageChops.subtract(a, shade.filter(ImageFilter.GaussianBlur(10)))     # a crescent with a soft terminator
    rnd = random.Random(7); maria = Image.new('L', (S, S), 0); d = ImageDraw.Draw(maria)
    for _ in range(7):                                                         # faint, soft-edged maria
        x, y, rr = c + rnd.uniform(-48, 0), c + rnd.uniform(-38, 38), rnd.uniform(7, 15)
        d.ellipse([x - rr, y - rr * 0.8, x + rr, y + rr * 0.8], fill=45)
    a = ImageChops.subtract(a, maria.filter(ImageFilter.GaussianBlur(5)))
    glow = a.filter(ImageFilter.GaussianBlur(22)).point(lambda v: min(255, v * 1.1))
    return ImageChops.lighter(a.filter(ImageFilter.GaussianBlur(1)), glow)

def aurora():
    a = Image.new('L', (S, S), 0); px = a.load()
    for x in range(S):
        top = 60 + 26 * math.sin(x / 31.0) + 12 * math.sin(x / 11.0 + 1.3)
        for y in range(S):
            if y < top: continue
            fall = (y - top) / 120.0
            v = max(0.0, 1 - fall) ** 1.6 * (0.65 + 0.35 * math.sin(x / 5.0 + y / 40.0) ** 2)
            px[x, y] = int(255 * v * max(0.0, math.sin(math.pi * x / (S - 1))) ** 1.4)
    return a.filter(ImageFilter.GaussianBlur(4))

def nebula():
    rnd = random.Random(11); a = Image.new('L', (S, S), 0)
    for scale, n, amp in ((60, 6, 120), (30, 18, 70), (14, 40, 40)):
        layer = Image.new('L', (S, S), 0); d = ImageDraw.Draw(layer)
        for _ in range(n):
            x, y = rnd.gauss(S / 2, S / 6), rnd.gauss(S / 2, S / 7)
            d.ellipse([x - scale, y - scale * 0.7, x + scale, y + scale * 0.7], fill=amp)
        a = ImageChops.add(a, layer.filter(ImageFilter.GaussianBlur(scale / 2)))
    mask = Image.new('L', (S, S), 0); ImageDraw.Draw(mask).ellipse([16, 30, S - 16, S - 30], fill=255)
    a = ImageChops.multiply(a, mask.filter(ImageFilter.GaussianBlur(30)))
    d = ImageDraw.Draw(a)
    for _ in range(14):                                                        # a few young stars inside
        x, y = rnd.gauss(S / 2, S / 6), rnd.gauss(S / 2, S / 7); d.ellipse([x - 1.2, y - 1.2, x + 1.2, y + 1.2], fill=255)
    return a

def sun():
    a = Image.new('L', (S, S), 0); px = a.load(); c = S / 2
    for x in range(S):
        for y in range(S):
            r = math.hypot(x - c, y - c) / c
            ang = math.atan2(y - c, x - c)
            rays = 0.25 * max(0.0, math.cos(ang * 6)) ** 8
            r = min(r, 1.0)
            px[x, y] = int(255 * min(1.0, max(0.0, (1 - r) ** 2.2 + rays * (1 - r))))
    return a.filter(ImageFilter.GaussianBlur(2))

if __name__ == '__main__':
    atlas = Image.new('RGBA', (S * 2, S * 2), (255, 255, 255, 0))
    for i, fn in enumerate((moon, aurora, nebula, sun)):
        tile = Image.new('RGBA', (S, S), (255, 255, 255, 0)); tile.putalpha(fn())
        atlas.paste(tile, ((i % 2) * S, (i // 2) * S))
    atlas.save(OUT)
    print('wrote', OUT)
