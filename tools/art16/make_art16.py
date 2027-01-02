"""(16.0) Artwork for the 15 Signature designs added in 16.0, drawn in code in the style of the first 15: white line
art on transparency (the game tints it), double-line rims with an ornament at each point, a star glyph, and the
family's own pieces (Glass: a pane; Fantasy: a corner and a tiling panel; Celestial: a sky picture and a
constellation). Also a crest for every Signature design (30), shown on the login splash and the AFK screen.

    python3 tools/art16/make_art16.py          # writes FantasyGlassUI/Media/starcut/signature/<design>/*.tga
Geometry that frames hold to (ring, facet ring, round ring, map ring, slots) is taken from the plain Sapphire set,
so masks and sizes line up exactly; only the ornaments, glyphs and family pieces are new."""
import math, os, random
from PIL import Image, ImageDraw, ImageFilter, ImageChops
import sys as _sys, os as _os  # (17.0) the art ships as .blp: draw from the original .tga (tools/art_blp.py open_source)
_sys.path.insert(0, _os.path.join(_os.path.dirname(_os.path.abspath(__file__)), '..'))
from art_blp import open_source as _art_open  # noqa: E402

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
SIG = os.path.join(REPO, 'FantasyGlassUI', 'Media', 'starcut', 'signature')
SS = 4   # supersampling

DESIGNS = {  # folder: (family, motif)
    'amethyst': ('GLASS', 'crystal'), 'jade': ('GLASS', 'bead'), 'smoked_topaz': ('GLASS', 'cushion'),
    'ruby': ('GLASS', 'brilliant'), 'moonstone': ('GLASS', 'crescent'),
    'arcane_library': ('FANTASY', 'rune'), 'frostforge': ('FANTASY', 'snow'), 'sunforged': ('FANTASY', 'sun'),
    'bloodthorn': ('FANTASY', 'thorn'), 'drowned_relic': ('FANTASY', 'shell'),
    'comet': ('CELESTIAL', 'comet'), 'moonrise': ('CELESTIAL', 'moon'), 'zodiac': ('CELESTIAL', 'zodiac'),
    'twilight_tide': ('CELESTIAL', 'wave'), 'forest_stars': ('CELESTIAL', 'pine'),
}
BASE = 'sapphire'          # plain double-line geometry
CELESTIAL_BASE = 'astral'  # the celestial set's bar pieces
COPY = ['ring_shine', 'bar_glow', 'gem_ring', 'control_ring']


def canvas(w, h):
    return Image.new('RGBA', (w * SS, h * SS), (0, 0, 0, 0))


def down(im, w, h):
    return im.resize((w, h), Image.LANCZOS)


def load(folder, role):
    return _art_open(os.path.join(SIG, folder, role + '.tga')).convert('RGBA')


def save(im, folder, role):
    d = os.path.join(SIG, folder); os.makedirs(d, exist_ok=True)
    im.save(os.path.join(d, role + '.tga'), compression=None)


def over(a, b):
    return Image.alpha_composite(a, b)


# ---- ornaments: drawn centred at (x, y) on a supersampled canvas, r = radius, ang = outward direction (radians)
def poly(d, pts, fill=None, outline=None, width=1):
    d.polygon(pts, fill=fill)
    if outline: d.line(pts + [pts[0]], fill=outline, width=width, joint='curve')


def rot(x, y, ang, px, py):
    c, s = math.cos(ang), math.sin(ang)
    return (x + px * c - py * s, y + px * s + py * c)


DARK, LITE, MID = (0, 0, 0, 255), (235, 235, 235, 255), (150, 150, 150, 255)


def facet_shade(layer, cx, cy, ang, k=0.62):
    """(16.0.1 polish) The first designs' ornaments are cut in two tones, like a stone catching light on one side:
    the half beyond the line through (cx, cy) along ang is drawn darker (k of its brightness)."""
    import numpy as np
    a = np.array(layer, dtype=np.float32)
    h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    nx, ny = -math.sin(ang), math.cos(ang)                       # (the normal of the split line)
    side = ((xx - cx) * nx + (yy - cy) * ny) > 0
    bright = a[..., :3].max(axis=2) > 120
    m = side & bright
    a[m, :3] *= k
    return Image.fromarray(a.clip(0, 255).astype('uint8'), 'RGBA')


def motif(d, kind, x, y, r, ang=0.0):
    w = max(1, int(r * 0.22))
    R = lambda px, py: rot(x, y, ang, px, py)
    if kind == 'crystal':     # a long hexagonal crystal pointing outward
        pts = [R(r * 1.25, 0), R(r * 0.45, r * 0.42), R(-r * 0.7, r * 0.42), R(-r * 0.95, 0), R(-r * 0.7, -r * 0.42), R(r * 0.45, -r * 0.42)]
        poly(d, pts, fill=LITE, outline=DARK, width=w); d.line([R(-r * 0.95, 0), R(r * 1.25, 0)], fill=MID, width=w)
    elif kind == 'bead':      # a round bead with a highlight
        d.ellipse([x - r, y - r, x + r, y + r], fill=LITE, outline=DARK, width=w)
        d.ellipse([x - r * .45, y - r * .55, x - r * .05, y - r * .15], fill=(255, 255, 255, 255))
    elif kind == 'cushion':   # a cushion-cut stone
        pts = [R(r, 0), R(0, r), R(-r, 0), R(0, -r)]
        poly(d, pts, fill=LITE, outline=DARK, width=w)
        poly(d, [R(r * .45, 0), R(0, r * .45), R(-r * .45, 0), R(0, -r * .45)], fill=MID)
    elif kind == 'brilliant': # a brilliant cut seen from above
        pts = [R(r * math.cos(a), r * math.sin(a)) for a in [i * math.pi / 4 for i in range(8)]]
        poly(d, pts, fill=LITE, outline=DARK, width=w)
        for i in range(0, 8, 2): d.line([R(0, 0), pts[i]], fill=MID, width=w)
    elif kind in ('crescent', 'moon'):
        d.ellipse([x - r, y - r, x + r, y + r], fill=LITE, outline=DARK, width=w)
        ox, oy = R(r * 0.45, 0)
        d.ellipse([ox - r * .85, oy - r * .85, ox + r * .85, oy + r * .85], fill=(0, 0, 0, 0))
        if kind == 'moon': d.ellipse([x + r * 1.1 - r * .2, y - r * .2, x + r * 1.1 + r * .2, y + r * .2], fill=LITE)
    elif kind == 'rune':      # a ring with a rune cross
        d.ellipse([x - r, y - r, x + r, y + r], fill=DARK, outline=LITE, width=w)
        d.line([R(-r * .55, -r * .55), R(r * .55, r * .55)], fill=LITE, width=w)
        d.line([R(-r * .55, r * .2), R(0, -r * .6), R(r * .55, r * .2)], fill=LITE, width=w)
    elif kind == 'snow':      # a six-spoke frost crystal
        for i in range(6):
            a = ang + i * math.pi / 3
            ex, ey = x + r * 1.1 * math.cos(a), y + r * 1.1 * math.sin(a)
            d.line([(x, y), (ex, ey)], fill=LITE, width=w + 1)
            for s in (-1, 1):
                mx, my = x + r * .65 * math.cos(a), y + r * .65 * math.sin(a)
                d.line([(mx, my), (mx + r * .35 * math.cos(a + s * .8), my + r * .35 * math.sin(a + s * .8))], fill=LITE, width=w)
        d.ellipse([x - r * .25, y - r * .25, x + r * .25, y + r * .25], fill=LITE)
    elif kind == 'sun':       # a disc with rays
        for i in range(12):
            a = ang + i * math.pi / 6
            l = r * (1.25 if i % 2 == 0 else 0.95)
            d.line([(x + r * .5 * math.cos(a), y + r * .5 * math.sin(a)), (x + l * math.cos(a), y + l * math.sin(a))], fill=LITE, width=w + 1)
        d.ellipse([x - r * .55, y - r * .55, x + r * .55, y + r * .55], fill=LITE, outline=DARK, width=w)
    elif kind == 'thorn':     # two curved thorns pointing outward
        for s in (-1, 1):
            pts = [R(r * 1.3, s * r * .15), R(-r * .3, s * r * .65), R(-r * .3, s * r * .05)]
            poly(d, pts, fill=LITE, outline=DARK, width=w)
    elif kind == 'shell':     # a scallop shell
        pts = [R(-r * .3, 0)] + [R(r * .3 + r * .8 * math.cos(a), r * .95 * math.sin(a)) for a in [(-90 + i * 15) * math.pi / 180 for i in range(13)]]
        poly(d, pts, fill=LITE, outline=DARK, width=w)
        for a in [(-60 + i * 30) * math.pi / 180 for i in range(5)]:
            d.line([R(-r * .3, 0), R(r * .3 + r * .75 * math.cos(a), r * .9 * math.sin(a))], fill=MID, width=w)
    elif kind == 'comet':     # a star with a tail pointing inward
        for k in range(10):                                   # (a tail that narrows and fades away from the star)
            a0, a1 = k / 10, (k + 1) / 10
            wd0, wd1 = r * .36 * (1 - a0) + r * .04, r * .36 * (1 - a1) + r * .04
            poly(d, [R(-r * 2.4 * a1, -wd1), R(-r * 2.4 * a0, -wd0), R(-r * 2.4 * a0, wd0), R(-r * 2.4 * a1, wd1)], fill=(215, 215, 215, int(190 * (1 - a0) ** 1.4)))
        star(d, x, y, r * .9, 4, LITE, DARK, w)
    elif kind == 'zodiac':    # a small ring with a dot
        d.ellipse([x - r, y - r, x + r, y + r], outline=LITE, width=w + 1)
        d.ellipse([x - r * .35, y - r * .35, x + r * .35, y + r * .35], fill=LITE)
    elif kind == 'wave':      # a breaking wave crest
        pts = []
        for i in range(17):
            t = i / 16
            pts.append(R(-r + 2 * r * t, -r * .45 * math.sin(t * math.pi * 2)))
        d.line(pts, fill=LITE, width=w + 2, joint='curve')
        d.line([R(-r, r * .45), R(r, r * .45)], fill=MID, width=w)
    elif kind == 'pine':      # a small pine tree pointing outward
        for k, (a, b) in enumerate([(1.3, .45), (.6, .65), (-.1, .8)]):
            poly(d, [R(r * a, 0), R(r * (a - .75), r * b), R(r * (a - .75), -r * b)], fill=LITE, outline=DARK, width=w)
        d.line([R(-r * .85, 0), R(-r * 1.2, 0)], fill=LITE, width=w + 1)


def star(d, x, y, r, n, fill, outline, w):
    pts = []
    for i in range(n * 2):
        a = -math.pi / 2 + i * math.pi / n
        rr = r if i % 2 == 0 else r * 0.38
        pts.append((x + rr * math.cos(a), y + rr * math.sin(a)))
    poly(d, pts, fill=fill, outline=outline, width=w)


# ---- rims: the base geometry with this design's ornament where the rim's line crosses set directions
def edge_point(base, ang):
    """Walk out from the centre along ang to the outermost opaque pixel of the rim: the ornament sits on the line."""
    w, h = base.size; a = base.split()[3].load(); cx, cy = (w - 1) / 2, (h - 1) / 2
    best = None
    for k in range(int(w * .72)):
        x, y = int(round(cx + k * math.cos(ang))), int(round(cy + k * math.sin(ang)))
        if 0 <= x < w and 0 <= y < h and a[x, y] > 90: best = (x, y)
    return best


RIM_DIRS = {'action_ring': 'diagonal', 'slot_ring': 'diagonal', 'ring': 'cardinal', 'round_ring': 'cardinal', 'facet_ring': 'diagonal', 'aura_ring': 'diagonal', 'map_cut_ring': 'diagonal'}
RIM_SIZE = {'action_ring': .046, 'slot_ring': .042, 'ring': .05, 'facet_ring': .042, 'aura_ring': .042, 'round_ring': .026, 'map_cut_ring': .026}   # (16.0.1: finer, like the first designs)


def rim(folder, motif_kind, role):
    base = load(BASE, role)
    w, h = base.size
    lay = canvas(w, h); d = ImageDraw.Draw(lay)
    size = max(2.6, RIM_SIZE[role] * w)
    n = 12 if (motif_kind == 'zodiac' and role == 'round_ring') else 4
    first = 0 if RIM_DIRS[role] == 'cardinal' or n == 12 else math.pi / 4
    for i in range(n):
        ang = first + i * 2 * math.pi / n
        p = edge_point(base, ang)
        if not p: continue
        pull = size * (1.25 if role == 'ring' else .35)        # (the diamond's points touch the edge: keep the ornament whole)
        x, y = p[0] - math.cos(ang) * pull, p[1] - math.sin(ang) * pull
        one = canvas(w, h); od = ImageDraw.Draw(one)
        motif(od, motif_kind, x * SS, y * SS, (size * (.7 if n == 12 else 1)) * SS, ang)
        lay = over(lay, facet_shade(one, x * SS, y * SS, ang))
    return over(base, down(lay, w, h))


# ---- the star glyph (64x64)
def glyph(motif_kind):
    w = 64; im = canvas(w, w); d = ImageDraw.Draw(im)
    up = motif_kind in ('crystal', 'thorn', 'pine', 'comet')
    motif(d, motif_kind, 32 * SS, 32 * SS, 17 * SS, -math.pi / 2 if up else 0)
    im = facet_shade(im, 32 * SS, 32 * SS, math.pi / 2)              # (light on the left, shade on the right, as Sapphire's star)
    return down(im, w, w)


# ---- a divider: a fine line with the motif at the centre
def divider(motif_kind):
    base = load(BASE, 'divider'); w, h = base.size
    im = canvas(w, h); d = ImageDraw.Draw(im)
    d.line([(8 * SS, h / 2 * SS), ((w - 8) * SS, h / 2 * SS)], fill=(210, 210, 210, 255), width=SS)
    motif(d, motif_kind, w / 2 * SS, h / 2 * SS, 5.5 * SS, 0)
    for s in (-1, 1): d.ellipse([(w / 2 + s * 22 - 1.5) * SS, (h / 2 - 1.5) * SS, (w / 2 + s * 22 + 1.5) * SS, (h / 2 + 1.5) * SS], fill=LITE)
    return down(im, w, h)


# ---- the bar edge: the base gradient with this design's own tick pattern
def bar_edge(seed, src):
    base = load(src, 'bar_edge'); w, h = base.size
    px = base.load()
    # clean gradient from the base's first column, then new ticks
    col = [px[2, y] for y in range(h)]
    im = Image.new('RGBA', (w, h)); p = im.load()
    for y in range(h):
        for x in range(w): p[x, y] = col[y]
    lay = canvas(w, h); d = ImageDraw.Draw(lay)
    rnd = random.Random(seed); step = rnd.choice([14, 18, 24, 32]); slant = rnd.choice([-.6, 0, .6])
    for x in range(step // 2, w, step):
        d.line([(x * SS, (h - 3) * SS), ((x + slant * 6) * SS, (h - 9) * SS)], fill=(90, 90, 90, 200), width=SS)
    return over(im, down(lay, w, h))


# ---- Glass: a faint pane of streaks, its own pattern per design
def pane(motif_kind, seed):
    w = 256; im = canvas(w, w); d = ImageDraw.Draw(im); rnd = random.Random(seed)
    if motif_kind in ('crystal', 'brilliant'):      # facet shards
        for k in range(7):     # long facet planes crossing the pane, like light through a cut stone
            a = rnd.uniform(.5, 1.1) + k * .05; off = -60 + k * 55 + rnd.uniform(-10, 10)
            x0, y0 = off, 0; x1, y1 = off + w * math.cos(a) * 1.6, w * math.sin(a) * 1.6
            wid = rnd.uniform(14, 34)
            d.polygon([(x0 * SS, y0 * SS), ((x0 + wid) * SS, y0 * SS), ((x1 + wid) * SS, y1 * SS), (x1 * SS, y1 * SS)], fill=(245, 245, 245, rnd.randint(8, 20)))
        return down(im, w, w).filter(ImageFilter.GaussianBlur(1.2))
    elif motif_kind == 'bead':                      # milky clouds
        for _ in range(14):
            x, y = rnd.uniform(0, w), rnd.uniform(0, w); r = rnd.uniform(18, 50)
            d.ellipse([(x - r) * SS, (y - r * .6) * SS, (x + r) * SS, (y + r * .6) * SS], fill=(245, 245, 245, 14))
        return down(im, w, w).filter(ImageFilter.GaussianBlur(6))
    elif motif_kind == 'cushion':                   # smoky bands
        for i in range(6):
            y = 30 + i * 40 + rnd.uniform(-8, 8)
            d.line([(0, y * SS), (w * SS, (y + 30) * SS)], fill=(245, 245, 245, 22), width=int(rnd.uniform(6, 16) * SS))
        return down(im, w, w).filter(ImageFilter.GaussianBlur(3))
    else:                                           # moonlit arcs
        for i in range(5):
            r = 60 + i * 34
            d.arc([(w * .9 - r) * SS, (-r * .2) * SS, (w * .9 + r) * SS, (r * 1.8) * SS], 100, 200, fill=(245, 245, 245, 40 - i * 5), width=3 * SS)
    return down(im, w, w)


# ---- Fantasy: a corner bracket with the motif along it, and a tiling panel
def corner(motif_kind):
    w = 64; im = canvas(w, w); d = ImageDraw.Draw(im); S = SS
    d.polygon([(2 * S, 2 * S), (62 * S, 2 * S), (56 * S, 8 * S), (8 * S, 8 * S), (8 * S, 56 * S), (2 * S, 62 * S)], fill=LITE)
    d.polygon([(8 * S, 8 * S), (40 * S, 8 * S), (8 * S, 40 * S)], fill=(30, 30, 30, 220))
    d.line([(12 * S, 12 * S), (12 * S, 44 * S)], fill=MID, width=2 * S); d.line([(12 * S, 12 * S), (44 * S, 12 * S)], fill=MID, width=2 * S)
    d.line([(16 * S, 30 * S), (30 * S, 16 * S)], fill=MID, width=S)
    for (x, y) in [(5, 5), (24, 5), (44, 5), (5, 24), (5, 44)]:
        motif(d, motif_kind, x * S, y * S, 3.4 * S, -2.36 if (x, y) == (5, 5) else (-math.pi / 2 if y == 5 else math.pi))
    return down(im, w, w)


def panel(motif_kind, seed):
    w = 128; rnd = random.Random(seed)
    import numpy as np
    yy, xx = np.mgrid[0:w, 0:w] / w * 2 * math.pi
    def tile_noise(octaves):
        v = np.zeros((w, w))
        for o in range(octaves):
            f = 2 ** o
            for _ in range(3):
                a, b, ph = rnd.randint(1, 3) * f, rnd.randint(0, 2) * f, rnd.uniform(0, 6.28)
                v += np.sin(a * xx + b * yy + ph) / (o + 1)
        return v
    if motif_kind == 'rune':        # oak grain with faint shelf lines
        v = np.sin(yy * 9 + tile_noise(2) * .8) * .6 + tile_noise(3) * .15
        v += (np.abs(np.sin(yy * 2)) > .985) * 1.2
    elif motif_kind == 'snow':      # brushed steel with frost
        v = np.sin(yy * 40 + tile_noise(1) * .3) * .3 + tile_noise(4) * .12
        v += np.clip(tile_noise(3) - 1.6, 0, 1) * 1.5
    elif motif_kind == 'sun':       # hammered metal dimples
        v = np.zeros((w, w))
        for _ in range(26):
            cx, cy, r = rnd.uniform(0, 6.28), rnd.uniform(0, 6.28), rnd.uniform(.25, .5)
            dx = np.angle(np.exp(1j * (xx - cx))); dy = np.angle(np.exp(1j * (yy - cy)))
            v += np.exp(-(dx * dx + dy * dy) / (r * r)) * np.sign(dx + .2)
        v = v * .5 + tile_noise(2) * .1
    elif motif_kind == 'thorn':     # bark with vertical fissures
        v = np.sin(xx * 7 + tile_noise(2) * 1.2) * .7 + tile_noise(4) * .2
        v -= (np.sin(xx * 7 + tile_noise(2) * 1.2) > .93) * 1.2
    else:                           # sea-worn stone with pits
        v = tile_noise(4) * .35
        v -= np.clip(tile_noise(3) - 1.8, 0, 1) * 2
    v = (v - v.min()) / (v.max() - v.min())
    g = (102 + v * 52).astype('uint8')   # the first designs' panels run 102..154 around 128
    a = np.full((w, w), 255, 'uint8')
    return Image.fromarray(np.dstack([g, g, g, a]), 'RGBA')


# ---- Celestial: a sky picture (256) and a constellation (128)
def sky(motif_kind, seed):
    w = 256; im = canvas(w, w); d = ImageDraw.Draw(im); S = SS; rnd = random.Random(seed)
    A = lambda a: (255, 255, 255, a)
    if motif_kind == 'comet':
        for i in range(40):
            t = i / 40
            x, y = 200 - t * 150, 60 + t * 120; r = 18 * (1 - t) + 2
            d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill=A(int(70 * (1 - t))))
        d.ellipse([188 * S, 48 * S, 212 * S, 72 * S], fill=A(85))
    elif motif_kind == 'moon':
        d.ellipse([78 * S, 70 * S, 178 * S, 170 * S], fill=A(70))
        for (x, y, r) in [(110, 100, 9), (145, 125, 13), (120, 145, 6), (150, 95, 5)]:
            d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill=A(30))
        d.rectangle([0, 160 * S, w * S, w * S], fill=(0, 0, 0, 0))
        d.line([(20 * S, 160 * S), (236 * S, 160 * S)], fill=A(80), width=2 * S)
    elif motif_kind == 'zodiac':
        d.ellipse([28 * S, 28 * S, 228 * S, 228 * S], outline=A(70), width=3 * S)
        d.ellipse([58 * S, 58 * S, 198 * S, 198 * S], outline=A(50), width=2 * S)
        for i in range(12):
            a = i * math.pi / 6
            d.line([((128 + 70 * math.cos(a)) * S, (128 + 70 * math.sin(a)) * S), ((128 + 100 * math.cos(a)) * S, (128 + 100 * math.sin(a)) * S)], fill=A(60), width=2 * S)
            motif(d, 'zodiac', (128 + 85 * math.cos(a + .26)) * S, (128 + 85 * math.sin(a + .26)) * S, 5 * S, 0)
        star(d, 128 * S, 128 * S, 22 * S, 4, A(80), None, S)
        return down(im, w, w).point(lambda v: v)
    elif motif_kind == 'wave':
        d.ellipse([150 * S, 40 * S, 200 * S, 90 * S], fill=A(70))
        for k in range(5):
            y0 = 150 + k * 18
            pts = [(x * S, (y0 + 6 * math.sin(x / 18 + k)) * S) for x in range(0, w + 1, 4)]
            d.line(pts, fill=A(70 - k * 10), width=3 * S)
    else:  # pine: a tree line under stars
        for i in range(14):
            x = i * 20 - 6; hgt = rnd.uniform(40, 80)
            d.polygon([(x * S, 230 * S), ((x + 12) * S, (230 - hgt) * S), ((x + 24) * S, 230 * S)], fill=A(70))
        d.rectangle([0, 228 * S, w * S, 240 * S], fill=A(70))
        for _ in range(24):
            x, y = rnd.uniform(10, 246), rnd.uniform(10, 140); r = rnd.uniform(1, 2.6)
            d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill=A(85))
    return down(im, w, w)


def constellation(seed):
    w = 128; im = canvas(w, w); d = ImageDraw.Draw(im); S = SS; rnd = random.Random(seed)
    pts = []
    for i in range(rnd.randint(5, 7)):
        pts.append((rnd.uniform(18, 110), rnd.uniform(18, 110)))
    pts.sort(key=lambda p: p[0] + p[1] * .3)
    d.line([(x * S, y * S) for x, y in pts], fill=(170, 170, 170, 255), width=S, joint='curve')
    for x, y in pts:
        r = rnd.uniform(2.2, 3.6)
        d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill=(235, 235, 235, 255))
    for _ in range(8):
        x, y, r = rnd.uniform(6, 122), rnd.uniform(6, 122), 1.1
        d.ellipse([(x - r) * S, (y - r) * S, (x + r) * S, (y + r) * S], fill=(180, 180, 180, 255))
    return down(im, w, w)


# ---- a crest for every Signature design: its round ring, its star glyph in the middle and two dividers
def crest(folder):
    w = 256
    out = Image.new('RGBA', (w, w), (0, 0, 0, 0))
    ring = load(folder, 'round_ring').resize((200, 200), Image.LANCZOS)
    out.alpha_composite(ring, (28, 28))
    st = load(folder, 'star').resize((96, 96), Image.LANCZOS)
    glow = st.filter(ImageFilter.GaussianBlur(8)); ga = glow.split()[3].point(lambda v: v // 2); glow.putalpha(ga)
    out.alpha_composite(glow, (80, 80)); out.alpha_composite(st, (80, 80))
    div = load(folder, 'divider').resize((170, 11), Image.LANCZOS)
    out.alpha_composite(div, (43, 18)); out.alpha_composite(div.transpose(Image.FLIP_TOP_BOTTOM), (43, 227))
    return out


# ---- splash art for every Signature design (512x256): a soft glow, a field of the design's own star, and the
# upper arc of its round ring, faint enough to sit behind the splash and AFK cards' words
def splash(folder):
    w, h = 512, 256
    rnd = random.Random(sum(map(ord, folder)))
    out = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    glow = Image.new('L', (w, h), 0); gd = ImageDraw.Draw(glow)
    gd.ellipse([w / 2 - 170, h * .55 - 110, w / 2 + 170, h * .55 + 110], fill=70)
    glow = glow.filter(ImageFilter.GaussianBlur(48))
    out = Image.merge('RGBA', (Image.new('L', (w, h), 255),) * 3 + (glow,))
    ring = load(folder, 'round_ring').resize((440, 440), Image.LANCZOS)
    ra = ring.split()[3].point(lambda v: v * 45 // 100); ring.putalpha(ra)
    out.alpha_composite(ring, ((w - 440) // 2, 70))
    st = load(folder, 'star')
    placed = []
    for _ in range(400):
        if len(placed) >= 26: break
        x, y = rnd.uniform(16, w - 16), rnd.uniform(12, h - 12)
        if abs(x - w / 2) < 120 and abs(y - h * .55) < 70: continue      # (keep the middle clear for the words)
        if any((x - a) ** 2 + (y - b) ** 2 < 34 ** 2 for a, b in placed): continue
        placed.append((x, y))
        s = int(rnd.choice((8, 10, 12, 14, 18)))
        im = st.resize((s, s), Image.LANCZOS)
        a = im.split()[3].point(lambda v, k=rnd.uniform(.35, .8): int(v * k)); im.putalpha(a)
        out.alpha_composite(im, (int(x - s / 2), int(y - s / 2)))
    fade = Image.new('L', (w, h), 0); fp = fade.load()
    for yy in range(h):
        for xx in range(w):
            e = min(xx, w - 1 - xx, yy, h - 1 - yy)
            fp[xx, yy] = 255 if e > 28 else int(255 * e / 28)
    out.putalpha(ImageChops.multiply(out.split()[3], fade))
    return out


def main():
    for i, (folder, (family, kind)) in enumerate(sorted(DESIGNS.items())):
        seed = 1600 + i
        for role in COPY: save(load(BASE, role), folder, role)
        for role in ('ring', 'facet_ring', 'aura_ring', 'round_ring', 'map_cut_ring'): save(rim(folder, kind, role), folder, role)
        save(rim(folder, kind, 'action_ring'), folder, 'action_ring')
        save(rim(folder, kind, 'slot_ring'), folder, 'slot_ring')
        save(glyph(kind), folder, 'star')
        save(divider(kind), folder, 'divider')
        save(bar_edge(seed, CELESTIAL_BASE if family == 'CELESTIAL' else BASE), folder, 'bar_edge')
        if family == 'CELESTIAL': save(load(CELESTIAL_BASE, 'bar_glow'), folder, 'bar_glow')
        if family == 'GLASS': save(pane(kind, seed), folder, 'pane')
        if family == 'FANTASY':
            save(corner(kind), folder, 'corner'); save(panel(kind, seed), folder, 'panel')
        if family == 'CELESTIAL':
            save(sky(kind, seed), folder, 'sky_feature'); save(constellation(seed), folder, 'constellation')
    for folder in sorted(os.listdir(SIG)):
        if os.path.isdir(os.path.join(SIG, folder)):
            save(crest(folder), folder, 'crest')
            save(splash(folder), folder, 'splash')
    print('art written for', len(DESIGNS), 'designs; crests for', len([f for f in os.listdir(SIG) if os.path.isdir(os.path.join(SIG, f))]))


if __name__ == '__main__':
    main()
