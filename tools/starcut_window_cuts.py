# Draws the corner cuts of Starcut windows, tooltips, menus and cards (14.0, Starcut ideas 1 to 8), white with
# alpha (tinted in the game), into Media/starcut/cut/. (These replace the plain cut_9, cut_15 and cut_18 masks of
# the "Corner cut on windows" slider: the slider now scales the family's depth, Skin.lua ns.StarcutCutLook.) Three shapes, one per theme family:
#   chamfer   Glass: a sharp, straight 45-degree cut
#   notch     Fantasy: a wide cut with a square notch bitten into its middle
#   soft      Celestial: the straight cut with both of its joins rounded off
# each at a few depths (DEPTHS, in interface pixels: the cut is that deep, counted from 2 pixels outside the
# window, as the game places the mask; the notch only from 12, smaller ones use the chamfer). For each:
#   <shape><depth>_mask.tga    64x64  the mask: white where the window shows. The game slices it in nine with
#                                     margins of <depth> texels, so each corner is drawn texel for pixel
#   <shape><depth>_edge.tga    32x32  the rim along the cut (the top-left corner; the others are flipped)
#   <shape><depth>_bevel.tga   32x32  the bevel: a band of light (top corners) or shade (bottom) just inside
#   <shape><depth>_inner.tga   32x32  the inner line (hairline or double outline), INNER pixels in from the
#                                     picture's edge (3 in from the window's and from the cut); over the soft cut's
#                                     depth and half as far again, in 64x64 (inner_extent), so it meets the straight run
#                                     window's edge, following the cut and running on along both sides
# The shapes are polygons in interface pixels (the corner at 0,0); everything is worked out at K times the
# size and brought down, so the edges are smooth. Only numpy and Pillow.
#   python3 tools/starcut_window_cuts.py
import os, math
import numpy as np
from PIL import Image, ImageDraw
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'FantasyGlassUI', 'Media', 'starcut', 'cut')
DEPTHS = (6, 8, 12, 16, 20)
NOTCH_FROM = 12
K = 8
OUTSET = 2.0            # the mask reaches this far outside the window (Skin.lua)
EDGE_W = 1.35           # the rim's width
BEVEL = (EDGE_W + 0.45, EDGE_W + 2.4)
INNER, INNER_W = 3.0 + OUTSET, 1.0      # the inner line: 3 pixels in from the window's edge
BIG = 400.0


def cut_path(shape, d):
    """The cut's own line, from the top edge to the left edge (x right, y down)."""
    if shape == 'chamfer':
        return [(d, 0.0), (0.0, d)]
    if shape == 'notch':
        a = round(d * 0.62)
        return [(d, 0.0), (a, d - a), (a, a), (d - a, a), (0.0, d)]
    if shape == 'soft':                 # each join rounded with a fillet of radius r
        r = d * 1.4
        t = r * math.tan(math.radians(22.5))
        pts = []
        # the join on the top edge: the centre below it, the arc from straight up round to the diagonal's normal
        cx, cy = d + t, r
        for i in range(13):
            ang = math.radians(-90 - 45 * i / 12.0)
            pts.append((cx + r * math.cos(ang), cy + r * math.sin(ang)))
        cx, cy = r, d + t
        for i in range(13):
            ang = math.radians(-135 - 45 * i / 12.0)
            pts.append((cx + r * math.cos(ang), cy + r * math.sin(ang)))
        return pts
    raise ValueError(shape)


def grid(n):
    v = (np.arange(n * K) + 0.5) / K
    return np.meshgrid(v, v)


def seg_dist(x, y, path):
    best = np.full(x.shape, 1e9)
    for (ax, ay), (bx, by) in zip(path, path[1:]):
        dx, dy = bx - ax, by - ay
        ll = dx * dx + dy * dy or 1e-9
        t = np.clip(((x - ax) * dx + (y - ay) * dy) / ll, 0, 1)
        best = np.minimum(best, np.hypot(x - (ax + t * dx), y - (ay + t * dy)))
    return best


def inside(path, n, closing):
    """True where the window shows: on the far side of the cut from the corner, within an n-pixel square."""
    im = Image.new('L', (n * K, n * K), 0)
    poly = [(px * K, py * K) for px, py in path + closing]
    ImageDraw.Draw(im).polygon(poly, fill=255)
    return np.asarray(im) > 127


def kept(shape, d, n):
    path = cut_path(shape, d)
    return path, inside(path, n, [(0.0, BIG), (BIG, BIG), (BIG, 0.0)])


def down(a, n):
    a = a.reshape(n, K, n, K).mean(axis=(1, 3))
    return np.clip(a, 0, 1)


def save(a, n, name):
    im = Image.fromarray((down(a, n) * 255 + 0.5).astype('uint8'), 'L')
    out = Image.new('RGBA', im.size, (255, 255, 255, 0)); out.putalpha(im)
    out.save(os.path.join(OUT, name + '.tga'))


def smooth(v, lo, hi):
    t = np.clip((v - lo) / float(hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def mask(shape, d):
    n = 64
    _, k = kept(shape, d, n)
    a = k.astype(float)
    # the other three corners: the same corner flipped (the game slices the picture in nine)
    h = n * K // 2
    a[:, h:] = a[:, :h][:, ::-1]
    a[h:, :] = a[:h, :][::-1, :]
    return a, n


def corner(shape, d):
    """The corner pieces, drawn over d pixels in a 32-texel picture."""
    n = 32
    s = n / float(d)                     # texels to a pixel
    x, y = grid(n)
    x, y = x / s, y / s                  # in pixels
    path = cut_path(shape, d)
    im = Image.new('L', (n * K, n * K), 0)
    poly = [(px * s * K, py * s * K) for px, py in path + [(0.0, BIG), (BIG, BIG), (BIG, 0.0)]]
    ImageDraw.Draw(im).polygon(poly, fill=255)
    k = np.asarray(im) > 127
    dc = seg_dist(x, y, path)                                   # to the cut
    inside_win = smooth(x, OUTSET - 0.7, OUTSET) * smooth(y, OUTSET - 0.7, OUTSET)   # (not out past the window's rim)
    edge = k * inside_win * (1 - smooth(dc, EDGE_W - 0.5, EDGE_W + 0.2))
    # the bevel: a band just inside the rim, strongest in the middle of the cut, gone where the sides start
    mid = np.hypot(x - d / 2.0, y - d / 2.0) if shape != 'notch' else np.minimum(np.hypot(x - d / 2.0, y - d / 2.0), np.hypot(x - d * 0.62, y - d * 0.62))
    bevel = k * smooth(dc, BEVEL[0] - 0.4, BEVEL[0] + 0.3) * (1 - smooth(dc, BEVEL[1] - 0.6, BEVEL[1] + 0.3))
    bevel *= (1 - smooth(mid, d * 0.30, d * 0.62)) * inside_win
    # the inner line keeps the same distance from every edge you see: the window's sides (OUTSET in from the
    # picture's edges) and the cut itself. So it turns from the cut into the straight run inside the piece, and
    # leaves it on the straight line that carries on (tests/starcut_scales.py measures that)
    return edge, bevel, inner_line(shape, d, n, d), n


def inner_extent(shape, d):
    """How far the inner line's corner piece reaches, in pixels: the cut's depth, but half as far again for the
    soft cut, whose rounded join turns into the straight run only beyond its depth (Skin.lua, ns.StarcutInnerSize)."""
    return int(round(d * 1.5)) if shape == 'soft' else d


def inner_line(shape, d, n, extent):
    """The inner line over `extent` pixels in an n-texel picture. It keeps the same distance from every edge you
    see: the window's sides (OUTSET in from the picture's edges) and the cut itself, so it leaves the piece on the
    straight line that carries on (tests/starcut_scales.py measures that)."""
    s = n / float(extent)
    x, y = grid(n)
    x, y = x / s, y / s
    path = cut_path(shape, d)
    im = Image.new('L', (n * K, n * K), 0)
    poly = [(px * s * K, py * s * K) for px, py in path + [(0.0, BIG), (BIG, BIG), (BIG, 0.0)]]
    ImageDraw.Draw(im).polygon(poly, fill=255)
    k = np.asarray(im) > 127
    gap = INNER - OUTSET
    db = np.minimum(seg_dist(x, y, path), np.minimum(x - OUTSET, y - OUTSET))
    return k * smooth(db, gap - 0.5, gap + 0.1) * (1 - smooth(db, gap + INNER_W - 0.3, gap + INNER_W + 0.4))


def main():
    os.makedirs(OUT, exist_ok=True)
    made = 0
    for shape in ('chamfer', 'notch', 'soft'):
        for d in DEPTHS:
            if shape == 'notch' and d < NOTCH_FROM: continue
            a, n = mask(shape, d); save(a, n, '%s%d_mask' % (shape, d))
            edge, bevel, inner, n = corner(shape, d)
            save(edge, n, '%s%d_edge' % (shape, d))
            save(bevel, n, '%s%d_bevel' % (shape, d))
            e = inner_extent(shape, d)
            if e != d:                       # (a larger piece: drawn larger, so the line keeps its sharpness)
                n = 64; inner = inner_line(shape, d, n, e)
            save(inner, n, '%s%d_inner' % (shape, d))
            made += 4
    print('wrote', made, 'pictures to', OUT)


if __name__ == '__main__':
    main()
