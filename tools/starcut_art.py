# Draws what a Starcut diamond wears beyond its ring (14.0, ideas 116 to 118 and the Motion group), white with
# alpha (tinted in the game), into Media/starcut/:
#   collar.tga        128x128   Fantasy (rune, stone and metal themes): a band round the diamond, to engrave
#   collar_runes.tga  128x128   the small marks engraved in that band, five to a side, none two alike
#   collar_line.tga   128x128   the fine line along the band's outer edge
#   const_ring.tga    512x256   Celestial: eight line-and-star patterns (4 x 2 cells of 128) that curl round the
#                               diamond's outer side, one per ns.ThemeConstellation cell (the Plough, Cygnus,
#                               Cassiopeia, Aquila, Draco's head, Crux, Lyra, Scorpius), bent to fit round a diamond
#   sweep.tga         128x128   Glass: a soft slanted band of light, slid across the diamond when your target changes
#   gleam.tga         128x128   Fantasy: a narrow, sharp one, shown only on the rim (a gleam along the metal)
#   rim_mask.tga      128x128   the rim it is shown on: the ring's line and the bevel inside it
#   sparkle.tga       64x64     a glint: long fine rays and a soft heart (Celestial's twinkle, the level-up sparkle)
# The band and the patterns are drawn larger than the diamond: COLLAR and CONST are how many times its width the
# picture is across (the game sizes the texture by the same numbers: Skin.lua, ns.STARCUT_ART).
#   python3 tools/starcut_art.py
import os, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MEDIA = os.path.join(ROOT, 'FantasyGlassUI', 'Media', 'starcut')
N, K = 128, 4
C = (N - 1) / 2.0
RING = 62.5                              # the outer edge of ring.tga's line, from the middle (|x| + |y|)
COLLAR, CONST = 1.30, 1.70


def grid(n=N):
    v = (np.arange(n * K) + 0.5) / K - 0.5
    x, y = np.meshgrid(v, v)
    return x, y


def step(v, lo, hi):
    t = np.clip((v - lo) / float(hi - lo), 0, 1)
    return t * t * (3 - 2 * t)


def to_image(a, n=N, m=None):
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype('uint8'), 'L').resize((m or n, n), Image.LANCZOS)
    out = Image.new('RGBA', im.size, (255, 255, 255, 0)); out.putalpha(im)
    return out


# ---- the collar -------------------------------------------------------------------------------------------
C_IN = RING / COLLAR - 3.0               # the band starts under the ring's line
C_OUT = 62.0                             # and ends here


def collar():
    x, y = grid()
    d = np.abs(x - C) + np.abs(y - C)
    a = step(d, C_IN - 1, C_IN + 0.5) * (1 - step(d, C_OUT - 0.6, C_OUT + 0.6))
    a *= 0.88 + 0.12 * (1 - y / (N - 1))                    # a touch lighter at the top
    return a


def collar_line():
    x, y = grid()
    d = np.abs(x - C) + np.abs(y - C)
    return step(d, C_OUT - 2.6, C_OUT - 1.6) * (1 - step(d, C_OUT - 0.4, C_OUT + 0.6))


# (each mark: strokes in a box 6 wide and 9 tall, the middle at 0,0)
MARKS = (
    ((0, -4.5, 0, 4.5), (0, -4.5, 3, -1.5), (0, -0.5, 3, -3.5)),                # a stave with two arms
    ((-2.5, -4.5, 2.5, 4.5), (2.5, -4.5, -2.5, 4.5)),                          # a cross
    ((0, -4.5, 0, 4.5), (-3, -1.5, 0, -4.5), (3, -1.5, 0, -4.5)),               # an arrow
    ((-2.5, -4.5, -2.5, 4.5), (2.5, -4.5, 2.5, 4.5), (-2.5, -2, 2.5, 2)),       # two staves and a bar
    ((0, -4.5, 3, 0), (3, 0, 0, 4.5), (0, 4.5, -3, 0), (-3, 0, 0, -4.5)),       # a lozenge
    ((0, -4.5, 0, 4.5), (0, -1, 3, -4), (0, -1, 3, 2)),                         # a stave with a fork
    ((-3, 4.5, 0, -4.5), (0, -4.5, 3, 4.5)),                                   # a peak
    ((0, -4.5, 0, 4.5), (-3, -3, 3, 3)),                                       # a stave, struck through
    ((-2.5, -4.5, -2.5, 4.5), (-2.5, -4.5, 2.5, -1), (2.5, -1, -2.5, 2.5)),     # a stave with a flag
    ((-3, -4.5, 0, 0), (0, 0, 3, -4.5), (0, 0, 0, 4.5)),                        # a cup on a stem
)


def collar_runes():
    im = Image.new('L', (N * K, N * K), 0); dr = ImageDraw.Draw(im)
    mid = (C_IN + 3.2 + C_OUT - 2.6) / 2.0                 # the middle of the band's clear face
    pts = ((C, C - mid), (C + mid, C), (C, C + mid), (C - mid, C))
    n = 0
    for e in range(4):
        (x0, y0), (x1, y1) = pts[e], pts[(e + 1) % 4]
        ux, uy = (x1 - x0) / (mid * math.sqrt(2)), (y1 - y0) / (mid * math.sqrt(2))   # along the edge
        vx, vy = uy, -ux                                                           # out from the middle
        for t in (0.21, 0.355, 0.50, 0.645, 0.79):          # (none near the points: the gems sit there)
            cx, cy = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            for (a, b, c, d2) in MARKS[n % len(MARKS)]:
                s = 0.80
                p = (cx + a * s * ux - b * s * vx, cy + a * s * uy - b * s * vy)
                q = (cx + c * s * ux - d2 * s * vx, cy + c * s * uy - d2 * s * vy)
                dr.line([(p[0] * K, p[1] * K), (q[0] * K, q[1] * K)], fill=255, width=int(1.7 * K))
                for (ex, ey) in (p, q):
                    dr.ellipse([(ex - 0.85) * K, (ey - 0.85) * K, (ex + 0.85) * K, (ey + 0.85) * K], fill=255)
            n += 3                                          # (so the same mark never sits twice on a side)
    return np.asarray(im.filter(ImageFilter.GaussianBlur(0.25 * K))) / 255.0


# ---- Celestial: the patterns round the diamond --------------------------------------------------------------
# Each: stars as (x, y, size) in a 128 cell whose diamond (the portrait) reaches 37 from the middle; the
# portrait's outer side is the cell's left. Then the lines, as pairs of stars. Size 3 is the bright one.
EDGE = RING / CONST
PATTERNS = (
    # the Plough: the handle climbs the upper side, the bowl hangs by the outer point
    (((70, 6, 1), (55, 12, 1), (41, 22, 1), (27, 34, 3), (8, 44, 2), (5, 66, 1), (22, 68, 2)),
     ((0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 6), (6, 3))),
    # Cygnus: a long cross laid along the lower side
    (((6, 60, 2), (20, 78, 1), (33, 93, 3), (46, 106, 1), (60, 120, 2), (15, 100, 1), (50, 88, 1)),
     ((0, 1), (1, 2), (2, 3), (3, 4), (5, 2), (2, 6))),
    # Cassiopeia: a W down the outer side
    (((52, 8, 2), (30, 20, 1), (26, 40, 3), (6, 52, 1), (14, 78, 2), (30, 98, 1)),
     ((0, 1), (1, 2), (2, 3), (3, 4), (4, 5))),
    # Aquila: a bright star at the outer point, wings up and down
    (((8, 64, 3), (22, 44, 1), (36, 24, 2), (54, 10, 1), (20, 84, 1), (34, 104, 2), (2, 46, 1)),
     ((0, 1), (1, 2), (2, 3), (0, 4), (4, 5), (0, 6))),
    # Draco's head: a small box by the upper side, the neck running down
    (((44, 6, 2), (60, 14, 1), (48, 26, 1), (32, 20, 3), (18, 44, 1), (6, 66, 2), (16, 88, 1)),
     ((0, 1), (1, 2), (2, 3), (3, 0), (3, 4), (4, 5), (5, 6))),
    # Crux: a small cross off the outer point, a pointer star below
    (((16, 36, 3), (10, 62, 1), (4, 90, 2), (0, 56, 1), (24, 66, 1), (34, 102, 1), (40, 16, 1)),
     ((0, 1), (1, 2), (3, 1), (1, 4))),
    # Lyra: the bright star above, a small box below it
    (((30, 14, 3), (20, 36, 1), (38, 30, 1), (6, 54, 2), (2, 76, 1), (16, 82, 1), (52, 8, 1)),
     ((0, 1), (0, 2), (1, 3), (3, 4), (4, 5), (0, 6))),
    # Scorpius: the claws above, the tail curling under the diamond
    (((62, 4, 1), (48, 16, 2), (40, 6, 1), (30, 30, 3), (12, 50, 1), (4, 70, 1), (10, 90, 2), (26, 106, 1), (44, 116, 2), (54, 108, 1)),
     ((0, 1), (2, 1), (1, 3), (3, 4), (4, 5), (5, 6), (6, 7), (7, 8), (8, 9))),
)


def const_cell(stars, lines):
    x, y = grid()
    a = np.zeros_like(x)
    stars = [(min(121, max(6, sx)), min(121, max(6, sy)), s) for (sx, sy, s) in stars]   # (clear of the next cell)
    for i, j in lines:                                      # the lines: faint, and they stop short of each star
        (x0, y0, s0), (x1, y1, s1) = stars[i], stars[j]
        L = math.hypot(x1 - x0, y1 - y0)
        ux, uy = (x1 - x0) / L, (y1 - y0) / L
        t = (x - x0) * ux + (y - y0) * uy
        dist = np.abs((x - x0) * uy - (y - y0) * ux)
        g0, g1 = 2.5 + s0 * 1.4, 2.5 + s1 * 1.4
        on = step(t, g0, g0 + 2) * (1 - step(t, L - g1 - 2, L - g1))
        a = np.maximum(a, 0.42 * np.exp(-(dist / 0.62) ** 2) * on)
    for (sx, sy, s) in stars:
        r2 = (x - sx) ** 2 + (y - sy) ** 2
        if s >= 3:                                          # the bright star: four fine rays and a glow
            dx, dy = np.abs(x - sx) / 8.5, np.abs(y - sy) / 8.5
            ray = np.clip(1 - (np.sqrt(dx) + np.sqrt(dy)), 0, 1) ** 0.8
            a = np.maximum(a, np.clip(ray * 1.7 + np.exp(-r2 / 2.6) + 0.20 * np.exp(-r2 / 30.0), 0, 1))
        else:
            rad = 1.05 + 0.50 * s
            a = np.maximum(a, np.clip(np.exp(-r2 / (rad * rad)) * 1.25 + 0.14 * np.exp(-r2 / (rad * rad * 8)), 0, 1))
    d = np.abs(x - C) + np.abs(y - C)
    return a * step(d, EDGE + 1.0, EDGE + 4.0)              # nothing over the diamond itself


def const_ring():
    sheet = np.zeros((2 * N * K, 4 * N * K))
    for n, (stars, lines) in enumerate(PATTERNS):
        r, c = n // 4, n % 4
        sheet[r * N * K:(r + 1) * N * K, c * N * K:(c + 1) * N * K] = const_cell(stars, lines)
    return sheet


# ---- the lights that cross the diamond ----------------------------------------------------------------------
def sweep():                             # a broad soft band and a fine one beside it, slanted like a glare on glass
    x, y = grid()
    t = ((x - C) + (y - C)) / math.sqrt(2)                  # across the band (it runs from the lower left to the upper right)
    a = 0.85 * np.exp(-(t / 9.0) ** 2) + 0.55 * np.exp(-((t - 19.0) / 2.6) ** 2)
    along = ((x - C) - (y - C)) / math.sqrt(2)
    return a * (1 - step(np.abs(along), 62, 86))            # fading at its two ends


def gleam():                             # one narrow, sharp line of light
    x, y = grid()
    t = ((x - C) + (y - C)) / math.sqrt(2)
    a = np.exp(-(t / 5.0) ** 2) + 0.40 * np.exp(-(t / 13.0) ** 2)
    along = ((x - C) - (y - C)) / math.sqrt(2)
    return a * (1 - step(np.abs(along), 62, 86))


def rim_mask():
    x, y = grid()
    d = np.abs(x - C) + np.abs(y - C)
    return step(d, 46.0, 52.0) * (1 - step(d, RING, RING + 1.0))


def sparkle():
    n = 64
    v = (np.arange(n * K) + 0.5) / K - 0.5
    x, y = np.meshgrid(v, v)
    c = (n - 1) / 2.0
    dx, dy = np.abs(x - c), np.abs(y - c)
    long_ = np.clip(1 - (np.sqrt(dx / 30.0) + np.sqrt(dy / 30.0)), 0, 1) ** 0.75         # the four long rays
    rx, ry = np.abs((x - c) + (y - c)) / math.sqrt(2), np.abs((x - c) - (y - c)) / math.sqrt(2)
    short = np.clip(1 - (np.sqrt(rx / 13.0) + np.sqrt(ry / 13.0)), 0, 1) ** 0.75          # four short ones between them
    r2 = (x - c) ** 2 + (y - c) ** 2
    a = long_ * 1.9 + short * 1.2 + np.exp(-r2 / 9.0) + 0.28 * np.exp(-r2 / 110.0)
    return a


PIECES = (('collar', collar, None), ('collar_runes', collar_runes, None), ('collar_line', collar_line, None),
          ('const_ring', const_ring, (4 * N, 2 * N)), ('sweep', sweep, None), ('gleam', gleam, None), ('rim_mask', rim_mask, None),
          ('sparkle', sparkle, (64, 64)))

if __name__ == '__main__':
    for name, fn, size in PIECES:
        a = fn()
        w, h = size or (N, N)
        to_image(a, h, w).save(os.path.join(MEDIA, name + '.tga'))
        print('wrote', name)
