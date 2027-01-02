# Draws the Starcut cast bar's shards (14.0, Starcut idea 132: an interrupted cast breaks), white with alpha (tinted
# in the game), into Media/starcut/:
#   bar_shards.tga   256x256   the pointed bar of bar_mask.tga broken along jagged cracks into ns.STARCUT_SHARDS
#                              pieces (CastBar.lua), one piece per row of 32, each at its own place along the bar: a
#                              texture showing row i laid over the whole bar shows that piece exactly where it was,
#                              and the game's own animations throw it out from there. The broken edges are lit.
# Previews (not in the repo): python3 tools/starcut_shatter.py --preview DIR
#   python3 tools/starcut_shatter.py
import os, sys, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
import sys as _sys, os as _os  # (17.0) the art ships as .blp: draw from the original .tga (tools/art_blp.py open_source)
_sys.path.insert(0, _os.path.join(_os.path.dirname(_os.path.abspath(__file__))))
from art_blp import open_source as _art_open  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MEDIA = os.path.join(ROOT, 'FantasyGlassUI', 'Media', 'starcut')
W, H, ROWS = 256, 32, 8
K = 4                                      # drawn 4 times larger, then brought down
CRACKS = (44, 88, 128, 170, 212)           # where each crack crosses the bar's middle (6 pieces; as ns.STARCUT_SHARDS)
rng = np.random.default_rng(132)


def crack_line(x0):
    """A jagged line from the top of the bar to its foot near x0: points (x, y) in bar pixels."""
    pts, y = [], -2.0
    x = x0 + rng.uniform(-6, 6)
    while y < H + 2:
        pts.append((x, y))
        y += rng.uniform(4.5, 7.5)
        x = x0 + rng.uniform(-7, 7)
    pts.append((x0 + rng.uniform(-6, 6), H + 2))
    return pts


def pieces():
    base = _art_open(os.path.join(MEDIA, 'bar_mask.tga')).split()[3].resize((W * K, H * K), Image.LANCZOS)
    base = np.asarray(base, dtype=np.float32) / 255.0
    lines = [crack_line(x) for x in CRACKS]
    # which piece each pixel belongs to: left of crack 1 is piece 0, and so on
    label = np.zeros((H * K, W * K), dtype=np.int32)
    for i, pts in enumerate(lines):
        img = Image.new('L', (W * K, H * K), 0)
        poly = [(p[0] * K, p[1] * K) for p in pts] + [(W * K + 10, H * K + 10), (W * K + 10, -10)]
        ImageDraw.Draw(img).polygon(poly, fill=255)
        label += (np.asarray(img) > 127).astype(np.int32)
    # the cracks themselves: a gap of about a pixel and a half
    gap = Image.new('L', (W * K, H * K), 0)
    d = ImageDraw.Draw(gap)
    for pts in lines:
        d.line([(p[0] * K, p[1] * K) for p in pts], fill=255, width=int(1.6 * K))
    gap = np.asarray(gap, dtype=np.float32) / 255.0
    # lit broken edges: bright just beside a crack, the body a little softer
    near = np.asarray(Image.fromarray((gap * 255).astype('uint8')).filter(ImageFilter.MaxFilter(int(2 * K) + 1)), dtype=np.float32) / 255.0
    body = 0.86 + 0.14 * near
    out = []
    for i in range(len(CRACKS) + 1):
        a = base * (label == i) * (1.0 - gap) * body
        im = Image.fromarray((np.clip(a, 0, 1) * 255).astype('uint8'), 'L').resize((W, H), Image.LANCZOS)
        out.append(im)
    return out


def sheet(parts):
    im = Image.new('RGBA', (W, H * ROWS), (255, 255, 255, 0))
    for i, p in enumerate(parts):
        cell = Image.new('RGBA', (W, H), (255, 255, 255, 0))
        cell.putalpha(p)
        im.paste(cell, (0, i * H))
    return im


def save_tga(im, name):
    path = os.path.join(MEDIA, name)
    im.save(path, compression=None)
    return path


def preview(dirname, im):
    os.makedirs(dirname, exist_ok=True)
    red = (230, 56, 46)
    for ground, gname in (((16, 17, 24), 'dark'), ((226, 224, 218), 'light')):
        canvas = Image.new('RGB', (720, 300), ground)
        # whole, at real size (260 x 20) and twice
        for y, scale in ((20, 1), (60, 2)):
            w, h = 260 * scale, 20 * scale
            for i in range(len(CRACKS) + 1):
                row = im.crop((0, i * H, W, (i + 1) * H)).resize((w, h), Image.LANCZOS)
                tint = Image.new('RGB', (w, h), red)
                canvas.paste(tint, (20, y), row.split()[3])
        # thrown apart, as the animation leaves it halfway
        w, h = 520, 40
        for i in range(len(CRACKS) + 1):
            row = im.crop((0, i * H, W, (i + 1) * H)).resize((w, h), Image.LANCZOS)
            ang = (i - 2.5) * 7
            dx, dy = (i - 2.5) * 18, 40 + abs(i - 2.5) * 10
            layer = Image.new('RGBA', (w, h), red + (0,))
            layer.putalpha(row.split()[3])
            box = layer.getbbox()
            piece = layer.crop(box).rotate(ang, resample=Image.BICUBIC, expand=True)
            cx, cy = 100 + (box[0] + box[2]) / 2 + dx, 150 + dy
            canvas.paste(piece, (int(cx - piece.width / 2), int(cy - piece.height / 2)), piece)
        canvas.save(os.path.join(dirname, 'bar_shards_%s.png' % gname))
    big = im.resize((W * 2, H * ROWS * 2), Image.NEAREST)
    bg = Image.new('RGB', big.size, (40, 40, 48))
    bg.paste(big, (0, 0), big)
    bg.save(os.path.join(dirname, 'bar_shards_sheet.png'))


def main():
    im = sheet(pieces())
    print('wrote', save_tga(im, 'bar_shards.tga'))
    if '--preview' in sys.argv:
        preview(sys.argv[sys.argv.index('--preview') + 1], im)


if __name__ == '__main__':
    main()
