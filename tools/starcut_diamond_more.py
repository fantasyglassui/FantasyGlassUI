# Draws Media/starcut/diamond_more.tga (14.0, Starcut ideas 25, 28, 31, 39, 40 and 150): what the diamond portrait
# wears beyond its ring, on one sheet of 512x256 (4 columns by 2 rows of 128x128 cells), white with alpha, tinted
# in the game. The cells are ns.STARCUT_MORE in FantasyGlassUI/UnitFrames.lua:
#   1 crown    a boss's crown, its band notched to sit on the diamond's top point
#   2 shadow   a soft diamond, put a little below and to the right of the diamond (its core is 96 of the 128)
#   3 plate    the level badge's plate: a long gem with pointed ends, in the middle band (rows 32 to 96)
#   4 rim      that plate's edge
#   5 swords   two crossed swords: flagged for PvP
#   6 bust     a head and shoulders: the picture for a unit the game has no picture of
#   7 glow     a soft light round the diamond's edge (threat; its core is 96 of the 128, like the shadow)
#   8 (empty)
#   python3 tools/starcut_diamond_more.py              writes the sheet
#   python3 tools/starcut_diamond_more.py --preview D  also writes D/diamond_more.png: each piece on a diamond as
#                                                      UnitFrames.lua puts it, at real sizes, on dark and light ground
import os, sys, math
from PIL import Image, ImageDraw, ImageFilter
import sys as _sys, os as _os  # (17.0) the art ships as .blp: draw from the original .tga (tools/art_blp.py open_source)
_sys.path.insert(0, _os.path.join(_os.path.dirname(_os.path.abspath(__file__))))
from art_blp import open_source as _art_open  # noqa: E402
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SC = os.path.join(ROOT, 'FantasyGlassUI', 'Media', 'starcut')
OUT = os.path.join(SC, 'diamond_more.tga')
C = 128                                  # one cell
K = 4                                    # drawn 4x larger, then scaled down
COLS, ROWS = 4, 2


def P(x, y): return (x * K, y * K)


def cell():
    im = Image.new('L', (C * K, C * K), 0)
    return im, ImageDraw.Draw(im)


def crown():
    im, d = cell()
    # the band: two chevrons, the lower one's point where the diamond's top point goes in
    d.polygon([P(64, 70), P(104, 110), P(104, 124), P(64, 88), P(24, 124), P(24, 110)], fill=255)
    # three tines from the band's top, the middle one tallest, a ball on each
    d.polygon([P(30, 102), P(26, 44), P(50, 82), P(64, 28), P(78, 82), P(102, 44), P(98, 102), P(64, 70)], fill=255)
    for x, y, r in ((26, 40, 8), (64, 22, 9), (102, 40, 8)):
        d.ellipse([P(x - r, y - r), P(x + r, y + r)], fill=255)
    # a groove along the band and a jewel at its front, so it reads as gold work at any size
    d.line([P(28, 112), P(64, 80), P(100, 112)], fill=120, width=3 * K)
    d.polygon([P(64, 54), P(71, 64), P(64, 74), P(57, 64)], fill=150)
    return im


def soft_diamond(blur, ring=None):
    im = Image.new('L', (C * K, C * K), 0)
    d = ImageDraw.Draw(im)
    pts = [P(64, 16), P(112, 64), P(64, 112), P(16, 64)]
    if ring:
        d.polygon(pts, outline=255, width=ring * K)
    else:
        d.polygon(pts, fill=255)
    return im.filter(ImageFilter.GaussianBlur(blur * K))


def shadow():
    return soft_diamond(7).point(lambda v: int(v * 0.95))


PLATE = [(10, 64), (28, 44), (100, 44), (118, 64), (100, 84), (28, 84)]


def plate():
    im, d = cell()
    d.polygon([P(x, y) for x, y in PLATE], fill=255)
    return im


def rim():
    im, d = cell()
    d.polygon([P(x, y) for x, y in PLATE], fill=255)
    inner = [(16, 64), (31, 49), (97, 49), (112, 64), (97, 79), (31, 79)]
    d.polygon([P(x, y) for x, y in inner], fill=0)
    return im


def swords():
    im, d = cell()
    for flip in (False, True):
        def Q(x, y): return P(128 - x, y) if flip else P(x, y)
        d.polygon([Q(24, 16), Q(36, 18), Q(92, 74), Q(82, 84), Q(26, 28)], fill=255)          # the blade
        d.line([Q(75, 89), Q(97, 67)], fill=255, width=10 * K)                                  # the guard
        d.line([Q(92, 92), Q(110, 110)], fill=255, width=11 * K)                                 # the grip
        d.ellipse([Q(104, 104), Q(118, 118)] if not flip else [P(10, 104), P(24, 118)], fill=255)   # the pommel
    return im


def bust():
    im, d = cell()
    d.ellipse([P(44, 26), P(84, 70)], fill=255)                     # the head
    d.polygon([P(56, 66), P(72, 66), P(74, 80), P(54, 80)], fill=255)   # the neck
    d.chord([P(22, 76), P(106, 160)], 180, 360, fill=255)           # the shoulders
    return im.filter(ImageFilter.GaussianBlur(0.6 * K))


def glow():
    return soft_diamond(5, ring=10)


def empty():
    return cell()[0]


CELLS = [crown, shadow, plate, rim, swords, bust, glow, empty]


def sheet():
    out = Image.new('RGBA', (C * COLS, C * ROWS), (255, 255, 255, 0))
    for i, fn in enumerate(CELLS):
        a = fn().resize((C, C), Image.LANCZOS)
        inner = a.resize((C - 4, C - 4), Image.LANCZOS)     # (a clear edge round each cell: no neighbour bleeds in)
        a = Image.new('L', (C, C), 0); a.paste(inner, (2, 2))
        tile = Image.new('RGBA', (C, C), (255, 255, 255, 0)); tile.putalpha(a)
        out.paste(tile, ((i % COLS) * C, (i // COLS) * C))
    return out


# --- the preview ---------------------------------------------------------------------------------------------
DARK, LIGHT = (17, 19, 28), (222, 218, 208)


def piece(sheet_im, i, rgb, alpha, size, band=None):
    x, y = (i % COLS) * C, (i // COLS) * C
    box = (x, y + band[0], x + C, y + band[1]) if band else (x, y, x + C, y + C)
    im = sheet_im.crop(box)
    w, h = size if isinstance(size, tuple) else (size, size)
    im = im.resize((max(1, int(w)), max(1, int(h))), Image.LANCZOS)
    r, g, b, a = im.split()
    f = lambda ch, m: ch.point(lambda v: int(v * m))
    return Image.merge('RGBA', (f(r, rgb[0]), f(g, rgb[1]), f(b, rgb[2]), f(a, alpha)))


def load(name, size):
    im = _art_open(os.path.join(SC, name + '.tga')).convert('RGBA')
    return im.resize((int(size), int(size)), Image.LANCZOS)


def tint(im, rgb, alpha=1.0):
    r, g, b, a = im.split()
    f = lambda ch, m: ch.point(lambda v: int(v * m))
    return Image.merge('RGBA', (f(r, rgb[0]), f(g, rgb[1]), f(b, rgb[2]), f(a, alpha)))


def put(canvas, im, cx, cy):
    canvas.alpha_composite(im, (int(round(cx - im.width / 2.0)), int(round(cy - im.height / 2.0))))


def diamond(canvas, sh, cx, cy, S, what):
    ring, bg = (0.74, 0.58, 0.34), (0.10, 0.07, 0.05)
    if 'shadow' in what:                                        # (as ScPortrait: 128/96 of S, down and to the right)
        put(canvas, piece(sh, 1, (0, 0, 0), 0.55, S * 4 / 3), cx + S * 0.05, cy + S * 0.07)
    if 'glow' in what:
        put(canvas, piece(sh, 6, (1.0, 0.25, 0.18), 0.9, S * 4 / 3), cx, cy)
    put(canvas, tint(load('diamond', S), bg, 0.95), cx, cy)
    if 'bust' in what:
        put(canvas, tint(load('diamond', S - 4), (0, 0, 0), 0), cx, cy)
        b = piece(sh, 5, ring, 0.55, S - 4)
        m = load('diamond', S - 4).split()[3]
        b.putalpha(Image.fromarray(__import__('numpy').minimum(__import__('numpy').asarray(b.split()[3]), __import__('numpy').asarray(m))))
        put(canvas, b, cx, cy)
    put(canvas, tint(load('ring', S), ring, 1), cx, cy)
    if 'crown' in what:
        c = S * 0.56
        put(canvas, piece(sh, 0, (1.0, 0.80, 0.32), 1, c), cx, cy - S / 2 - c * (92 - 64) / 128.0 + 2)
    if 'level' in what:
        w = max(24, S * 0.46)
        px, py = cx - S * 0.30, cy + S * 0.30
        put(canvas, piece(sh, 2, bg, 0.95, (w, w / 2), band=(32, 96)), px, py)
        put(canvas, piece(sh, 3, ring, 1, (w, w / 2), band=(32, 96)), px, py)
        dr = ImageDraw.Draw(canvas)
        dr.text((px - 6, py - 6), '60', fill=(255, 210, 0))
    if 'pvp' in what:
        g = max(14, S * 0.26)
        px, py = cx - S * 0.30, cy - S * 0.30
        put(canvas, tint(load('diamond', g), bg, 0.95), px, py)
        put(canvas, tint(load('ring', g), ring, 1), px, py)
        put(canvas, piece(sh, 4, (0.35, 0.6, 1.0), 1, g * 0.62), px, py)


def preview(outdir):
    sh = _art_open(OUT).convert('RGBA')
    sets = [('plain', ()), ('crown', ('crown',)), ('shadow', ('shadow',)), ('bust', ('bust',)),
            ('level', ('level',)), ('pvp', ('pvp',)), ('threat', ('glow',)),
            ('all', ('shadow', 'crown', 'level', 'pvp', 'glow'))]
    sizes = (31, 47, 82, 164)
    W, Hrow = 1200, 230
    canvas = Image.new('RGBA', (W * 2, Hrow * len(sizes)), DARK + (255,))
    ImageDraw.Draw(canvas).rectangle([W, 0, W * 2, canvas.height], fill=LIGHT + (255,))
    for side in (0, 1):
        for r, S in enumerate(sizes):
            for i, (name, what) in enumerate(sets):
                cx, cy = side * W + 100 + i * 140, r * Hrow + Hrow / 2 + 10
                diamond(canvas, sh, cx, cy, S, what)
                ImageDraw.Draw(canvas).text((cx - 20, r * Hrow + 6), '%s %d' % (name, S), fill=(150, 150, 160))
    path = os.path.join(outdir, 'diamond_more.png')
    canvas.convert('RGB').save(path)
    print('wrote', path)


if __name__ == '__main__':
    im = sheet()
    im.save(OUT, compression=None)
    print('wrote', OUT, im.size)
    if len(sys.argv) > 2 and sys.argv[1] == '--preview':
        os.makedirs(sys.argv[2], exist_ok=True)
        preview(sys.argv[2])
