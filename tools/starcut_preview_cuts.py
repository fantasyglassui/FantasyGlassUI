# Previews of the Starcut corner cuts (14.0, Starcut ideas 1 to 8): windows, a menu and a tooltip drawn as the
# game draws them (the fill and the one-pixel rim, the mask sliced in nine and placed 2 pixels outside, the rim
# along each cut, the bevel, and the inner line as a hairline or a double outline), for each family, over a dark
# and a light ground, at real size and enlarged three times (for the pixels).
#   python3 tools/starcut_preview_cuts.py OUTDIR        writes cuts.png
import os, sys
import numpy as np
from PIL import Image, ImageDraw
import sys as _sys, os as _os  # (17.0) the art ships as .blp: draw from the original .tga (tools/art_blp.py open_source)
_sys.path.insert(0, _os.path.join(_os.path.dirname(_os.path.abspath(__file__))))
from art_blp import open_source as _art_open  # noqa: E402
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CUT = os.path.join(ROOT, 'FantasyGlassUI', 'Media', 'starcut', 'cut')
DARK, LIGHT = (17, 19, 28), (222, 218, 208)
# family: shape, depth for a 360x240 window, colors (fill, rim, accent, shine, shade); as Skin.lua's ns.StarcutCutLook
FAM = {
    'GLASS':     ('chamfer', 8,  (24, 32, 44, 235), (170, 200, 225), (110, 190, 240), (230, 245, 255), (6, 10, 16)),
    'FANTASY':   ('notch', 16,   (32, 24, 18, 245), (190, 150, 90), (230, 180, 80), (255, 235, 190), (10, 7, 4)),
    'CELESTIAL': ('soft', 12,    (14, 16, 36, 240), (150, 150, 230), (170, 140, 255), (235, 230, 255), (4, 4, 12)),
}
STEPS = (6, 8, 12, 16, 20)


def load(name):
    return _art_open(os.path.join(CUT, name + '.tga')).convert('RGBA')


def tint(im, rgb, alpha):
    r, g, b, a = im.split()
    solid = Image.new('RGBA', im.size, tuple(rgb) + (255,))
    solid.putalpha(a.point(lambda v: int(v * alpha)))
    return solid


def sliced_mask(name, d, w, h):
    """The mask as the game slices it: the corners texel for pixel, the sides and middle stretched."""
    m = load(name).split()[3]
    n = m.width
    out = Image.new('L', (w, h), 0)
    def piece(box, size, at):
        p = m.crop(box)
        if p.size != size and size[0] > 0 and size[1] > 0: p = p.resize(size, Image.BILINEAR)
        if size[0] > 0 and size[1] > 0: out.paste(p, at)
    piece((0, 0, d, d), (d, d), (0, 0)); piece((n - d, 0, n, d), (d, d), (w - d, 0))
    piece((0, n - d, d, n), (d, d), (0, h - d)); piece((n - d, n - d, n, n), (d, d), (w - d, h - d))
    piece((d, 0, n - d, d), (w - 2 * d, d), (d, 0)); piece((d, n - d, n - d, n), (w - 2 * d, d), (d, h - d))
    piece((0, d, d, n - d), (d, h - 2 * d), (0, d)); piece((n - d, d, n, n - d), (d, h - 2 * d), (w - d, d))
    piece((d, d, n - d, n - d), (w - 2 * d, h - 2 * d), (d, d))
    return out


def game_resize(im, size):
    """The picture drawn size x size pixels as the game draws it: sampled (bilinear) at each pixel's centre, as
    tests/starcut_scales.py does. (PIL's resize averages every texel under a pixel when it shrinks, which smears a
    one-pixel line in a 32- or 64-texel piece over two pixels at half strength: the dark spots where the soft
    cut's inner line met the straight run were that, not the art.)"""
    a = np.asarray(im.split()[3], dtype=np.float64)
    n = a.shape[0]
    t = np.clip((np.arange(size) + 0.5) / size * n - 0.5, 0, n - 1)
    i0 = np.floor(t).astype(int)
    i1 = np.minimum(i0 + 1, n - 1)
    f = t - i0
    rows = a[i0] * (1 - f)[:, None] + a[i1] * f[:, None]
    out = rows[:, i0] * (1 - f)[None, :] + rows[:, i1] * f[None, :]
    alpha = Image.fromarray(np.clip(out + 0.5, 0, 255).astype(np.uint8), 'L')
    solid = Image.new('RGBA', (size, size), (255, 255, 255, 255))
    solid.putalpha(alpha)
    return solid


def corners(img, name, d, x0, y0, w, h, rgb, alpha, which=(0, 1, 2, 3)):
    """A corner piece at each corner (flipped as the game's tex coords flip it), d x d, 2 pixels outside."""
    base = game_resize(load(name), d)
    for i in which:
        p = base
        if i in (1, 3): p = p.transpose(Image.FLIP_LEFT_RIGHT)
        if i in (2, 3): p = p.transpose(Image.FLIP_TOP_BOTTOM)
        x = x0 - 2 if i in (0, 2) else x0 + w + 2 - d
        y = y0 - 2 if i in (0, 1) else y0 + h + 2 - d
        img.alpha_composite(tint(p, rgb, alpha), (x, y))


def window(ground, fam, w, h, depth=None, line='HAIRLINE', tip=False):
    shape, d, fill, rim, accent, shine, shade = FAM[fam]
    d = depth or d
    if tip and shape == 'notch': shape = 'chamfer'
    pad = 14
    img = Image.new('RGBA', (w + pad * 2, h + pad * 2), ground + (255,))
    layer = Image.new('RGBA', (w + 4, h + 4), (0, 0, 0, 0))     # what the mask cuts: fill and rim, 2 outside
    dr = ImageDraw.Draw(layer)
    dr.rectangle([1, 1, w + 2, h + 2], fill=(0, 0, 0, 120))      # a soft outer shadow line
    dr.rectangle([2, 2, w + 1, h + 1], fill=fill)
    dr.rectangle([2, 2, w + 1, h + 1], outline=rim + (255,))
    m = sliced_mask('%s%d_mask' % (shape, d), d, w + 4, h + 4)
    a = layer.split()[3]
    layer.putalpha(Image.composite(a, Image.new('L', a.size, 0), m))
    img.alpha_composite(layer, (pad - 2, pad - 2))
    x0, y0 = pad, pad
    corners(img, '%s%d_edge' % (shape, d), d, x0, y0, w, h, rim, 1)
    corners(img, '%s%d_bevel' % (shape, d), d, x0, y0, w, h, shine, 0.35, (0, 1))
    corners(img, '%s%d_bevel' % (shape, d), d, x0, y0, w, h, shade, 0.55, (2, 3))
    if line != 'SINGLE' and not tip:
        col, al = (accent, 0.45) if line == 'HAIRLINE' else (rim, 0.9)
        e = int(round(d * 1.5)) if shape == 'soft' else d       # (the inner line's piece: tools/starcut_window_cuts.py, inner_extent)
        corners(img, '%s%d_inner' % (shape, d), e, x0, y0, w, h, col, al)
        dr = ImageDraw.Draw(img)
        c = col + (int(255 * al),)
        s = e - 2                       # the straight lines run on from the corner pieces, 3 pixels in
        ov = Image.new('RGBA', img.size, (0, 0, 0, 0)); do = ImageDraw.Draw(ov)
        do.line([(x0 + s, y0 + 3), (x0 + w - s - 1, y0 + 3)], fill=c)
        do.line([(x0 + s, y0 + h - 4), (x0 + w - s - 1, y0 + h - 4)], fill=c)
        do.line([(x0 + 3, y0 + s), (x0 + 3, y0 + h - s - 1)], fill=c)
        do.line([(x0 + w - 4, y0 + s), (x0 + w - 4, y0 + h - s - 1)], fill=c)
        img.alpha_composite(ov)
    return img


def sheet(out):
    rows = []
    for fam in FAM:
        tiles = []
        for ground in (DARK, LIGHT):
            tiles.append(window(ground, fam, 260, 150, line='HAIRLINE'))
            tiles.append(window(ground, fam, 260, 150, line='DOUBLE'))
            tiles.append(window(ground, fam, 140, 90, depth=max(6, FAM[fam][1] - 4) if FAM[fam][1] > 8 else 6, line='SINGLE'))
            tiles.append(window(ground, fam, 160, 40, depth=6, tip=True))
        rows.append(tiles)
    W = max(sum(t.width for t in r) + 8 * len(r) for r in rows)
    H = sum(max(t.height for t in r) + 8 for r in rows)
    big = Image.new('RGB', (W, H), (60, 60, 60))
    y = 0
    for r in rows:
        x = 0
        for t in r: big.paste(t.convert('RGB'), (x, y)); x += t.width + 8
        y += max(t.height for t in r) + 8
    big.save(os.path.join(out, 'cuts.png'))
    # the corners enlarged: every shape at every depth, top-left and bottom-right, on dark
    zoom = []
    for fam in FAM:
        for d in STEPS:
            if FAM[fam][0] == 'notch' and d < 12: continue
            t = window(DARK, fam, 70, 50, depth=d, line='DOUBLE' if d >= 8 else 'SINGLE', tip=d < 8)
            zoom.append(t.resize((t.width * 3, t.height * 3), Image.NEAREST))
    cols = 5
    zw, zh = zoom[0].width, zoom[0].height
    z = Image.new('RGB', (cols * (zw + 6), ((len(zoom) + cols - 1) // cols) * (zh + 6)), (60, 60, 60))
    for i, t in enumerate(zoom): z.paste(t.convert('RGB'), ((i % cols) * (zw + 6), (i // cols) * (zh + 6)))
    z.save(os.path.join(out, 'cuts_zoom.png'))


if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else '.'
    os.makedirs(out, exist_ok=True)
    sheet(out)
    print('wrote', os.path.join(out, 'cuts.png'), 'and cuts_zoom.png')
