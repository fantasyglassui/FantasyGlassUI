# Draws the pieces that sit inside the Starcut diamond's ring (14.0, Starcut tied to the themes), beside
# Media/starcut/ring.tga and to its measure (128x128, white with alpha, tinted in the game):
#   ring_shade  the inner shadow every diamond wears, a little heavier at the bottom
#   ring_frost  Glass: a soft frosted band just inside the ring
#   ring_bevel  Fantasy: the bright bevel of a metal rim, lit from the top left
#   ring_stars  Celestial: a faint line of light along the ring with small stars on it
#   python3 tools/starcut_rings.py
import os
import numpy as np
from PIL import Image
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MEDIA = os.path.join(ROOT, 'FantasyGlassUI', 'Media', 'starcut')
N, K = 128, 4                            # drawn 4x larger, then scaled down
C = (N - 1) / 2.0                        # the diamond's middle
OUTER, INNER = 62.5, 57.5                # ring.tga's line lies between these (distance from the middle, |x| + |y|)

def grid():
    v = (np.arange(N * K) + 0.5) / K - 0.5
    x, y = np.meshgrid(v, v)
    return x, y, np.abs(x - C) + np.abs(y - C)

def step(v, lo, hi):                     # 0 below lo, 1 above hi, smooth between
    t = np.clip((v - lo) / float(hi - lo), 0, 1)
    return t * t * (3 - 2 * t)

def shade():
    x, y, d = grid()
    a = np.clip((d - 34) / (INNER - 34), 0, 1) ** 2
    a *= 0.72 + 0.28 * (y / (N - 1))                        # heavier toward the bottom point
    return a * (1 - step(d, INNER + 1.5, INNER + 3.5))      # ends under the ring

def frost():
    x, y, d = grid()
    a = np.exp(-((d - 51.5) / 5.0) ** 2)                    # a soft band inside the ring
    rng = np.random.RandomState(14)
    grain = rng.rand(N // 2, N // 2)                        # frost: a fine, even grain
    grain = np.array(Image.fromarray((grain * 255).astype('uint8')).resize((N * K, N * K), Image.BICUBIC)) / 255.0
    a *= 0.78 + 0.22 * grain
    return a * (1 - step(d, INNER + 1.5, INNER + 3.5))

def bevel():
    x, y, d = grid()
    line = step(d, INNER - 3.4, INNER - 2.2) * (1 - step(d, INNER - 0.2, INNER + 1.0))   # a fine line just inside the ring
    top = y < C
    left = x < C
    lit = np.where(top & left, 1.0, np.where(top, 0.5, np.where(left, 0.14, 0.0)))       # light from the top left
    lit = lit * (0.55 + 0.45 * np.clip((C - y) / C, 0, 1))                                # fading toward the side points
    a = line * lit
    glint = np.exp(-(((x - C) / 5.0) ** 2 + ((y - (C - INNER + 4.5)) / 2.4) ** 2))      # a glint under the top point
    return np.clip(a + 0.9 * glint * (d < INNER + 0.5), 0, 1)

def stars():
    x, y, d = grid()
    mid = (OUTER + INNER) / 2.0
    a = 0.30 * np.exp(-((d - mid) / 2.6) ** 2)             # a faint line of light along the ring
    # (edge, how far along it, size): no two edges alike
    spots = ((0, 0.30, 7.0), (0, 0.72, 4.5), (1, 0.22, 5.0), (1, 0.58, 8.0), (2, 0.40, 6.0), (2, 0.82, 4.0), (3, 0.26, 4.5), (3, 0.64, 6.5))
    pts = ((C, C - mid), (C + mid, C), (C, C + mid), (C - mid, C))                        # top, right, bottom, left
    for edge, t, r in spots:
        (x0, y0), (x1, y1) = pts[edge], pts[(edge + 1) % 4]
        sx, sy = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
        dx, dy = np.abs(x - sx) / r, np.abs(y - sy) / r
        star = np.clip(1 - (np.sqrt(dx) + np.sqrt(dy)), 0, 1) ** 0.8                       # a four-pointed star
        core = np.exp(-(dx ** 2 + dy ** 2) * 14)
        a = np.maximum(a, np.clip(star * 1.6 + core, 0, 1))
    return a

def save(name, a):
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype('uint8'), 'L').resize((N, N), Image.LANCZOS)
    out = Image.new('RGBA', (N, N), (255, 255, 255, 0)); out.putalpha(im)
    out.save(os.path.join(MEDIA, name + '.tga'))

if __name__ == '__main__':
    for name, fn in (('ring_shade', shade), ('ring_frost', frost), ('ring_bevel', bevel), ('ring_stars', stars)):
        save(name, fn()); print('wrote', name)
