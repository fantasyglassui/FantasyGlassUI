# Draws the theme details of 14.0 (ideas 64, 69, 70, 79, 80), white with alpha (tinted in the game):
#   wax_seal.tga      64x64    a wax seal with a star pressed in it (Fantasy quest windows and letters)
#   ribbon.tga        32x128   a ribbon hanging from the seal, its end cut in a swallowtail
#   glass_stained.tga 256x256  lead lines of stained glass, seamless (a few Glass themes)
#   glass_crystal.tga 256x256  the facets of a cut crystal, seamless (a few Glass themes)
#   emblems.tga       256x256  sixteen small emblems, 4 by 4, one per theme (the picker)
#   icon_mono.tga     64x64    the add-on's gem in white, tinted to the theme's accent (the settings window)
#   python3 tools/theme_details.py [preview-folder]     (with a folder: PNG previews on dark and light grounds)
import os, sys, math, random
from PIL import Image, ImageDraw, ImageFilter, ImageChops
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MEDIA = os.path.join(ROOT, 'FantasyGlassUI', 'Media')
K = 8                                                    # drawn 8x larger, then scaled down


def white(alpha):
    """A white picture whose alpha is the given grey picture."""
    im = Image.new('RGBA', alpha.size, (255, 255, 255, 0))
    im.putalpha(alpha)
    return im


def save(im, name):
    im.save(os.path.join(MEDIA, name + '.tga'), compression=None)
    return im


def down(im, size):
    return im.resize(size, Image.LANCZOS)


# --- a wax seal: a round blob with a wavy rim, a raised ring and a star pressed in it -----------------
def wax_seal():
    S = 64 * K
    a = Image.new('L', (S, S), 0); d = ImageDraw.Draw(a)
    cx = cy = S / 2
    pts = []
    for i in range(72):                                  # the poured edge: a little uneven
        t = i / 72 * 2 * math.pi
        r = (27 + 1.6 * math.sin(t * 7) + 0.9 * math.sin(t * 13 + 1)) * K
        pts.append((cx + r * math.cos(t), cy + r * math.sin(t)))
    d.polygon(pts, fill=232)
    d.ellipse([cx - 20 * K, cy - 20 * K, cx + 20 * K, cy + 20 * K], fill=208)        # the pressed face, a step down
    d.ellipse([cx - 20 * K, cy - 20 * K, cx + 20 * K, cy + 20 * K], outline=255, width=int(2.2 * K))   # its raised ring
    star = []
    for i in range(10):                                  # a five-pointed star, raised
        t = -math.pi / 2 + i * math.pi / 5
        r = (13 if i % 2 == 0 else 5.4) * K
        star.append((cx + r * math.cos(t), cy + r * math.sin(t)))
    d.polygon(star, fill=245)
    return save(white(down(a.filter(ImageFilter.GaussianBlur(K * 0.4)), (64, 64))), 'wax_seal')


# --- a ribbon: hanging down, a fold near the top, its end cut in a swallowtail ------------------------
def ribbon():
    W, H = 32 * K, 128 * K
    a = Image.new('L', (W, H), 0); d = ImageDraw.Draw(a)
    l, r = 7 * K, 25 * K
    d.polygon([(l, 0), (r, 0), (r, 118 * K), (W / 2, 106 * K), (l, 118 * K)], fill=215)
    d.rectangle([l, 0, l + 3 * K, 112 * K], fill=245)                                  # a lit edge
    d.rectangle([r - 2 * K, 0, r, 114 * K], fill=165)                                  # a shaded one
    for y in (30, 31):                                                                 # a soft fold
        d.line([(l, y * K), (r, (y + 3) * K)], fill=170, width=K)
    return save(white(down(a.filter(ImageFilter.GaussianBlur(K * 0.3)), (32, 128))), 'ribbon')


def tile_lines(segs, size, width, fill=255):
    """Lines drawn on a seamless tile: each one drawn nine times, shifted by the tile's size."""
    S = size * K
    a = Image.new('L', (S, S), 0); d = ImageDraw.Draw(a)
    for (x1, y1, x2, y2, f) in segs:
        for ox in (-S, 0, S):
            for oy in (-S, 0, S):
                d.line([(x1 * K + ox, y1 * K + oy), (x2 * K + ox, y2 * K + oy)], fill=f or fill, width=int(width * K))
    return a


# --- stained glass: lead lines round irregular panes (a jittered grid, so it tiles) ---------------------
def stained():
    random.seed(69)
    N, cell = 5, 256 / 5
    P = [[(i * cell + random.uniform(-cell * 0.28, cell * 0.28), j * cell + random.uniform(-cell * 0.28, cell * 0.28)) for j in range(N)] for i in range(N)]
    def p(i, j):                                          # the grid wraps: a point past the edge is one from the other side
        x, y = P[i % N][j % N]
        return (x + (i // N) * 256, y + (j // N) * 256)
    segs = []
    for i in range(N):
        for j in range(N):
            a, b, c = p(i, j), p(i + 1, j), p(i, j + 1)
            segs.append((a[0], a[1], b[0], b[1], 255)); segs.append((a[0], a[1], c[0], c[1], 255))
            if (i + j) % 2 == 0:                          # some panes cut across, as leaded glass is
                dd = p(i + 1, j + 1); segs.append((a[0], a[1], dd[0], dd[1], 255))
    lead = tile_lines(segs, 256, 2.4)
    S = 256 * K
    pane = Image.new('L', (S, S), 0); dp = ImageDraw.Draw(pane)                        # each pane a faint glow
    for i in range(N):
        for j in range(N):
            q = [p(i, j), p(i + 1, j), p(i + 1, j + 1), p(i, j + 1)]
            v = 18 + ((i * 7 + j * 3) % 5) * 9
            for ox in (-256, 0, 256):
                for oy in (-256, 0, 256):
                    dp.polygon([((x + ox) * K, (y + oy) * K) for x, y in q], fill=v)
    a = ImageChops.lighter(pane, lead)
    return save(white(down(a.filter(ImageFilter.GaussianBlur(K * 0.5)), (256, 256))), 'glass_stained')


# --- crystal: long facets meeting at angles, a glint where they cross ---------------------------------
def crystal():
    random.seed(70)
    segs = []
    for _ in range(11):
        x, y = random.uniform(0, 256), random.uniform(0, 256)
        ang = random.choice((30, 60, 90, 120, 150)) + random.uniform(-6, 6)
        L = random.uniform(90, 200)
        dx, dy = math.cos(math.radians(ang)) * L / 2, math.sin(math.radians(ang)) * L / 2
        segs.append((x - dx, y - dy, x + dx, y + dy, random.choice((150, 200, 255))))
    a = tile_lines(segs, 256, 1.3)
    S = 256 * K
    glint = Image.new('L', (S, S), 0); dg = ImageDraw.Draw(glint)
    for _ in range(9):
        x, y = random.uniform(0, S), random.uniform(0, S)
        r = random.uniform(5, 10) * K
        dg.polygon([(x - r, y), (x, y - r * 0.18), (x + r, y), (x, y + r * 0.18)], fill=255)
        dg.polygon([(x, y - r), (x + r * 0.18, y), (x, y + r), (x - r * 0.18, y)], fill=255)
    a = ImageChops.lighter(a, glint.filter(ImageFilter.GaussianBlur(K * 0.6)))
    return save(white(down(a.filter(ImageFilter.GaussianBlur(K * 0.35)), (256, 256))), 'glass_crystal')


# --- sixteen emblems, 4 by 4 (the order is ns.EMBLEMS in ThemeCharacter.lua) ------------------------------
def star_pts(cx, cy, r1, r2, n=5, rot=-90):
    return [(cx + (r1 if i % 2 == 0 else r2) * math.cos(math.radians(rot + i * 180 / n)),
             cy + (r1 if i % 2 == 0 else r2) * math.sin(math.radians(rot + i * 180 / n))) for i in range(2 * n)]


def emblem(n):
    S = 64 * K
    a = Image.new('L', (S, S), 0); d = ImageDraw.Draw(a)
    c = S / 2
    def P(x, y): return (x * K, y * K)
    w = int(3 * K)
    if n == 0:                                           # sun
        d.ellipse([P(22, 22), P(42, 42)], fill=255)
        for i in range(12):
            t = math.radians(i * 30)
            d.line([P(32 + 14 * math.cos(t), 32 + 14 * math.sin(t)), P(32 + 25 * math.cos(t), 32 + 25 * math.sin(t))], fill=255, width=w)
    elif n == 1:                                         # moon
        d.ellipse([P(10, 10), P(54, 54)], fill=255); d.ellipse([P(22, 4), P(62, 46)], fill=0)
    elif n == 2:                                         # star
        d.polygon([P(x / K, y / K) for x, y in star_pts(c, c, 26 * K, 10 * K)], fill=255)
    elif n == 3:                                         # leaf
        d.polygon([P(32, 6), P(50, 26), P(44, 46), P(32, 56), P(20, 46), P(14, 26)], fill=255)
        d.line([P(32, 10), P(32, 60)], fill=0, width=int(2 * K))
        for y in (22, 32, 42):
            d.line([P(32, y + 6), P(22, y)], fill=0, width=int(1.5 * K)); d.line([P(32, y + 6), P(42, y)], fill=0, width=int(1.5 * K))
    elif n == 4:                                         # flame
        d.polygon([P(32, 4), P(44, 22), P(50, 38), P(44, 54), P(32, 60), P(20, 54), P(14, 38), P(22, 26), P(28, 34)], fill=255)
        d.polygon([P(32, 30), P(38, 42), P(36, 52), P(32, 55), P(28, 52), P(26, 42)], fill=0)
    elif n == 5:                                         # wave
        for k, y0 in enumerate((22, 34, 46)):
            pts = [P(6 + t, y0 + 5 * math.sin((t + k * 6) / 6.0)) for t in range(0, 53)]
            d.line(pts, fill=255, width=int(4 * K))
    elif n == 6:                                         # snowflake
        for i in range(6):
            t = math.radians(i * 60)
            ex, ey = 32 + 26 * math.cos(t), 32 + 26 * math.sin(t)
            d.line([P(32, 32), P(ex, ey)], fill=255, width=w)
            mx, my = 32 + 17 * math.cos(t), 32 + 17 * math.sin(t)
            for s in (-1, 1):
                tt = t + s * math.radians(40)
                d.line([P(mx, my), P(mx + 8 * math.cos(tt), my + 8 * math.sin(tt))], fill=255, width=int(2.4 * K))
    elif n == 7:                                         # crown
        d.polygon([P(8, 48), P(8, 20), P(20, 34), P(32, 12), P(44, 34), P(56, 20), P(56, 48)], fill=255)
        d.rectangle([P(8, 50), P(56, 56)], fill=255)
    elif n == 8:                                         # skull
        d.ellipse([P(12, 6), P(52, 44)], fill=255); d.rectangle([P(20, 38), P(44, 56)], fill=255)
        d.ellipse([P(19, 20), P(30, 32)], fill=0); d.ellipse([P(34, 20), P(45, 32)], fill=0)
        for x in (26, 32, 38): d.line([P(x, 46), P(x, 56)], fill=0, width=int(1.8 * K))
    elif n == 9:                                         # rune
        d.ellipse([P(6, 6), P(58, 58)], outline=255, width=w)
        d.line([P(32, 14), P(32, 50)], fill=255, width=w); d.line([P(32, 22), P(44, 32)], fill=255, width=w)
        d.line([P(32, 34), P(20, 44)], fill=255, width=w)
    elif n == 10:                                        # gear
        d.polygon([P(x / K, y / K) for x, y in star_pts(c, c, 27 * K, 21 * K, n=10, rot=0)], fill=255)
        d.ellipse([P(23, 23), P(41, 41)], fill=0)
    elif n == 11:                                        # crystal
        d.polygon([P(32, 4), P(48, 22), P(40, 60), P(24, 60), P(16, 22)], fill=255)
        d.line([P(32, 4), P(32, 60)], fill=0, width=int(1.5 * K)); d.line([P(16, 22), P(48, 22)], fill=0, width=int(1.5 * K))
    elif n == 12:                                        # shield
        d.polygon([P(10, 8), P(54, 8), P(54, 30), P(32, 58), P(10, 30)], fill=255)
        d.polygon([P(16, 14), P(48, 14), P(48, 30), P(32, 50), P(16, 30)], fill=0)
        d.line([P(32, 14), P(32, 50)], fill=255, width=w); d.line([P(16, 26), P(48, 26)], fill=255, width=w)
    elif n == 13:                                        # feather
        d.polygon([P(50, 6), P(56, 14), P(26, 48), P(16, 50), P(18, 40)], fill=255)
        d.line([P(52, 10), P(8, 58)], fill=0, width=int(1.6 * K)); d.line([P(18, 46), P(8, 58)], fill=255, width=w)
    elif n == 14:                                        # eye
        d.polygon([P(4, 32), P(18, 18), P(32, 14), P(46, 18), P(60, 32), P(46, 46), P(32, 50), P(18, 46)], fill=255)
        d.ellipse([P(22, 22), P(42, 42)], fill=0); d.ellipse([P(27, 27), P(37, 37)], fill=255)
    else:                                                # heart
        d.ellipse([P(8, 12), P(34, 38)], fill=255); d.ellipse([P(30, 12), P(56, 38)], fill=255)
        d.polygon([P(9, 30), P(55, 30), P(32, 58)], fill=255)
    return down(a.filter(ImageFilter.GaussianBlur(K * 0.4)), (56, 56))


def emblems():
    sheet = Image.new('L', (256, 256), 0)
    for n in range(16):
        sheet.paste(emblem(n), ((n % 4) * 64 + 4, (n // 4) * 64 + 4))
    return save(white(sheet), 'emblems')


# --- the gem logo in white: its facets as shades of one color ------------------------------------------
def icon_mono():
    S = 64 * K
    a = Image.new('L', (S, S), 0); d = ImageDraw.Draw(a)
    def P(x, y): return (x * K, y * K)
    top = [P(16, 22), P(24, 12), P(40, 12), P(48, 22)]
    d.polygon([P(16, 22), P(48, 22), P(32, 54)], fill=190)                             # the pavilion
    d.polygon([P(24, 22), P(40, 22), P(32, 54)], fill=235)
    d.polygon(top, fill=255)                                                           # the crown
    d.polygon([P(24, 12), P(28, 22), P(20, 22)], fill=215); d.polygon([P(40, 12), P(44, 22), P(36, 22)], fill=215)
    d.line(top + [P(16, 22)], fill=255, width=int(1.2 * K))
    for x, y in ((12, 10), (52, 46), (50, 8)):                                         # glints
        d.polygon([P(x - 3, y), P(x, y - 0.6), P(x + 3, y), P(x, y + 0.6)], fill=230)
        d.polygon([P(x, y - 3), P(x + 0.6, y), P(x, y + 3), P(x - 0.6, y)], fill=230)
    return save(white(down(a.filter(ImageFilter.GaussianBlur(K * 0.3)), (64, 64))), 'icon_mono')


def preview(folder, items):
    os.makedirs(folder, exist_ok=True)
    for name, im, scale, tint in items:
        for ground, gname in (((24, 26, 34), 'dark'), ((226, 218, 196), 'light')):
            w, h = im.size[0] * scale, im.size[1] * scale
            bg = Image.new('RGBA', (w + 16, h + 16), ground + (255,))
            t = im.resize((w, h), Image.LANCZOS)
            col = Image.new('RGBA', t.size, tint + (255,)); col.putalpha(t.getchannel('A'))
            bg.alpha_composite(col, (8, 8))
            bg.save(os.path.join(folder, f'{name}_{gname}.png'))


if __name__ == '__main__':
    out = [('wax_seal', wax_seal(), 2, (176, 40, 44)), ('ribbon', ribbon(), 2, (176, 40, 44)),
           ('glass_stained', stained(), 1, (120, 170, 255)), ('glass_crystal', crystal(), 1, (200, 230, 255)),
           ('emblems', emblems(), 1, (255, 210, 110)), ('icon_mono', icon_mono(), 2, (93, 184, 255))]
    if len(sys.argv) > 1: preview(sys.argv[1], out)
