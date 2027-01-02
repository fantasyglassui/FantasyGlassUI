# Draws two more real constellations into the empty cells (6 and 7) of FantasyGlassUI/Media/constellations.tga,
# in the atlas's style: thin glowing lines, small stars, one or two bright four-point stars. (14.0, idea 65)
#   python3 tools/constellations_more.py
import os
from PIL import Image, ImageDraw, ImageFilter
import sys as _sys, os as _os  # (17.0) the art ships as .blp: draw from the original .tga (tools/art_blp.py open_source)
_sys.path.insert(0, _os.path.join(_os.path.dirname(_os.path.abspath(__file__))))
from art_blp import open_source as _art_open  # noqa: E402
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PATH = os.path.join(ROOT, 'FantasyGlassUI', 'Media', 'constellations.tga')
SS = 4                                                     # drawn 4x larger, then scaled down (smooth edges)
SHAPES = {
    # Lyra: Vega bright at the top, the small parallelogram hanging below it
    6: dict(stars=[(64, 18, 2), (52, 46, 0), (78, 44, 0), (48, 84, 0), (76, 82, 0), (90, 30, 0)],
            lines=[(0, 1), (0, 2), (1, 2), (1, 3), (2, 4), (3, 4), (0, 5)]),
    # Scorpius: the red heart (Antares) bright, the curling tail and the claws
    7: dict(stars=[(34, 22, 0), (44, 30, 0), (30, 40, 0), (56, 46, 2), (66, 60, 0), (70, 76, 0), (68, 92, 0),
                   (80, 104, 0), (96, 106, 1), (104, 96, 0)],
            lines=[(0, 1), (1, 2), (1, 3), (3, 4), (4, 5), (5, 6), (6, 7), (7, 8), (8, 9)]),
}

def cell(n):
    size = 128 * SS
    layer = Image.new('L', (size, size), 0)
    d = ImageDraw.Draw(layer)
    sh = SHAPES[n]
    pts = [(x * SS, y * SS, big) for x, y, big in sh['stars']]
    for a, b in sh['lines']:
        d.line([pts[a][:2], pts[b][:2]], fill=150, width=int(1.3 * SS))
    for x, y, big in pts:
        r = (2.6 if big else 1.8) * SS
        d.ellipse([x - r, y - r, x + r, y + r], fill=255)
        if big:                                            # a four-point star: long thin rays
            ray = (11 if big == 2 else 8) * SS
            d.polygon([(x - ray, y), (x, y - 0.9 * SS), (x + ray, y), (x, y + 0.9 * SS)], fill=255)
            d.polygon([(x, y - ray), (x - 0.9 * SS, y), (x, y + ray), (x + 0.9 * SS, y)], fill=255)
    glow = layer.filter(ImageFilter.GaussianBlur(3 * SS))
    out = Image.eval(Image.merge('L', [layer]).point(lambda v: v), lambda v: v)
    combined = Image.new('L', (size, size))
    combined.paste(glow.point(lambda v: min(255, v * 2)))
    combined = Image.composite(layer, combined, layer)
    combined = combined.resize((128, 128), Image.LANCZOS)
    img = Image.new('RGBA', (128, 128), (255, 255, 255, 0))
    img.putalpha(combined)
    return img

if __name__ == '__main__':
    atlas = _art_open(PATH).convert('RGBA')
    for n in SHAPES:
        x, y = (n % 4) * 128, (n // 4) * 128
        atlas.paste((0, 0, 0, 0), (x, y, x + 128, y + 128))
        atlas.paste(cell(n), (x, y))
    atlas.save(PATH)
    print('drew cells', sorted(SHAPES))
