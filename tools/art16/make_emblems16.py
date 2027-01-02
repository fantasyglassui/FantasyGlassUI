"""(16.0.1) The class sigils in each family's own cut, made from the hand-drawn sigil sheets (Media/emblem/<CLASS>.tga,
sixteen 64x64 frames each). Every frame is reworked, so the sigil still moves:
  Glass      cut crystal: a bright rim along every edge, a clear inner face, and one half in shade like a facet
  Fantasy    struck metal: lit from the top left with a carved dark outline
  Celestial  a constellation: the shape as faint starlight, its edge a fine line, with stars set along it
The game tints them with the class colour as before.
    python3 tools/art16/make_emblems16.py"""
import os
import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage
import sys as _sys, os as _os  # (17.0) the art ships as .blp: draw from the original .tga (tools/art_blp.py open_source)
_sys.path.insert(0, _os.path.join(_os.path.dirname(_os.path.abspath(__file__)), '..'))
from art_blp import open_source as _art_open  # noqa: E402
HERE = os.path.dirname(os.path.abspath(__file__)); REPO = os.path.dirname(os.path.dirname(HERE))
EM = os.path.join(REPO, 'FantasyGlassUI', 'Media', 'emblem')
CLASSES = ['DEATHKNIGHT', 'DEMONHUNTER', 'DRUID', 'EVOKER', 'HUNTER', 'MAGE', 'MONK', 'PALADIN', 'PRIEST', 'ROGUE',
           'SHAMAN', 'WARLOCK', 'WARRIOR']
CELL, COLS = 64, 4


def glass(a):
    m = a > 0.35
    inner = ndimage.binary_erosion(m, iterations=2)
    rim = m & ~inner
    yy, xx = np.mgrid[0:CELL, 0:CELL]
    shade = (xx - yy) > 0                                  # (the facet line runs corner to corner)
    lum = np.where(inner, 0.86, 1.0)
    lum = np.where(inner & shade, 0.64, lum)
    lum = np.where(rim, 1.0, lum)
    glint = inner & (np.abs((xx + yy) - (CELL * 0.62)) < 1.6) & ~shade      # (a fine highlight across the lit facet)
    lum = np.where(glint, 1.0, lum)
    return lum, a


def fantasy(a):
    gy, gx = np.gradient(ndimage.gaussian_filter(a, 1.0))
    light = (-gx - gy) * 2.4                                # (light from the top left)
    lum = np.clip(0.78 + light * 3.0, 0.45, 1.0)
    m = a > 0.35
    outline = ndimage.binary_dilation(m, iterations=2) & ~m
    alpha = np.maximum(a, outline * 0.9)
    lum = np.where(outline, 0.0, lum)                       # (a dark line: stays dark whatever the tint)
    return lum, alpha


def celestial(a, k):
    m = a > 0.35
    edge = m & ~ndimage.binary_erosion(m, iterations=1)
    alpha = np.maximum(a * 0.5, edge * 0.95)
    lum = np.where(edge, 1.0, 0.9)
    ys, xs = np.nonzero(edge)
    for y, x in zip(ys, xs):                                # stars along the edge, at fixed places so they twinkle as the shape moves
        if (x * 7 + y * 13 + k) % 53 == 0:
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    yy, xx = y + dy, x + dx
                    if 0 <= yy < CELL and 0 <= xx < CELL:
                        w = 1.0 if (dx == 0 or dy == 0) else 0.45
                        alpha[yy, xx] = max(alpha[yy, xx], w); lum[yy, xx] = 1.0
    return lum, alpha


def rework(sheet, fn, family):
    src = np.asarray(sheet.convert('RGBA'), dtype=np.float32) / 255
    out = np.zeros_like(src)
    for f in range(16):
        c, r = f % COLS, f // COLS
        a = src[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL, 3]
        lum, alpha = fn(a, f) if family == 'celestial' else fn(a)
        cell = out[r * CELL:(r + 1) * CELL, c * CELL:(c + 1) * CELL]
        cell[..., 0] = cell[..., 1] = cell[..., 2] = lum
        cell[..., 3] = np.clip(alpha, 0, 1)
    return Image.fromarray((out * 255).astype('uint8'), 'RGBA')


if __name__ == '__main__':
    for cls in CLASSES:
        sheet = _art_open(os.path.join(EM, cls + '.tga'))
        for family, fn in (('glass', glass), ('fantasy', fantasy), ('celestial', celestial)):
            rework(sheet, fn, family).save(os.path.join(EM, '%s_%s.tga' % (cls, family)), compression=None)
    print('sigils written for', len(CLASSES), 'classes in 3 families')
