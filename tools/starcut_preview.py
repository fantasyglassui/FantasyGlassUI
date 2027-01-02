# Previews of the Starcut art (14.0), so it can be judged without the game: every picture is drawn as the game
# draws it (white with alpha, tinted, over a dark and a light ground) at the sizes it has on screen.
#   python3 tools/starcut_preview.py OUTDIR            writes gems.png (the contact sheet of every gem)
# (the diamond's own pieces and the animations: tools/starcut_preview_frames.py)
import os, sys
from PIL import Image, ImageDraw
import sys as _sys, os as _os  # (17.0) the art ships as .blp: draw from the original .tga (tools/art_blp.py open_source)
_sys.path.insert(0, _os.path.join(_os.path.dirname(_os.path.abspath(__file__))))
from art_blp import open_source as _art_open  # noqa: E402
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SC = os.path.join(ROOT, 'FantasyGlassUI', 'Media', 'starcut')
DARK, LIGHT = (17, 19, 28), (222, 218, 208)
SIZES = (12, 16, 24, 45, 90, 180)
GEMS = (('gem_diamond', (0.80, 0.86, 0.96)), ('gem_oval', (0.62, 0.86, 0.95)), ('gem_star', (0.95, 0.90, 0.70)),
        ('gem_hex', (0.90, 0.72, 0.42)), ('gem_tear', (0.55, 0.88, 0.62)),
        ('gem_heart', (1.00, 0.52, 0.66)), ('gem_faire', (0.40, 0.88, 0.84)), ('gem_pumpkin', (1.00, 0.58, 0.20)),
        ('gem_snow', (0.72, 0.90, 1.00)), ('gem_stein', (0.96, 0.74, 0.30)), ('gem_lantern', (1.00, 0.80, 0.32)),
        ('gem_flame', (1.00, 0.62, 0.40)))


def load(name, folder=SC):
    return _art_open(os.path.join(folder, name + '.tga')).convert('RGBA')


def tinted(im, rgb, alpha=1.0, size=None):
    """The picture as the game draws it: its white taken to `rgb`, its alpha times `alpha`."""
    if size: im = im.resize((size, size) if isinstance(size, int) else size, Image.LANCZOS)
    r, g, b, a = im.split()
    f = lambda ch, m: ch.point(lambda v: int(v * m))
    return Image.merge('RGBA', (f(r, rgb[0]), f(g, rgb[1]), f(b, rgb[2]), f(a, alpha)))


def put(sheet, im, cx, cy):
    sheet.alpha_composite(im, (int(round(cx - im.width / 2.0)), int(round(cy - im.height / 2.0))))


def gems(out):
    colw = [34, 38, 46, 68, 112, 204]
    W, rowh = sum(colw) + 110, 200
    sheet = Image.new('RGBA', (W * 2, rowh * len(GEMS) + 30), DARK + (255,))
    ImageDraw.Draw(sheet).rectangle([W, 0, W * 2, sheet.height], fill=LIGHT + (255,))
    d = ImageDraw.Draw(sheet)
    for side, (ground, ink) in enumerate(((DARK, (200, 200, 210)), (LIGHT, (40, 40, 50)))):
        x = side * W + 104
        for s, w in zip(SIZES, colw):
            d.text((x + w / 2 - 6, 8), str(s), fill=ink); x += w
        for row, (name, rgb) in enumerate(GEMS):
            cy = 30 + row * rowh + rowh / 2
            d.text((side * W + 8, cy - 5), name, fill=ink)
            if side: rgb = tuple(c * 0.42 for c in rgb)      # on a light ground: a deep rim
            x = side * W + 104
            for s, w in zip(SIZES, colw):
                put(sheet, tinted(load(name), rgb, 1, s), x + w / 2, cy); x += w
    sheet.convert('RGB').save(os.path.join(out, 'gems.png'))


if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else '.'
    os.makedirs(out, exist_ok=True)
    gems(out)
    print('wrote', os.path.join(out, 'gems.png'))
