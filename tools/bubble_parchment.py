# Draws Media/bubble/parchment.tga (14.0, bubble idea 68): the parchment a quest-giver's chat bubble is laid on.
# White with alpha (tinted parchment-colored in the game), 128x64, cut into nine slices with 8-pixel margins like
# round.tga, so its corners keep the same small rounding at any bubble size. The alpha carries the paper: solid in
# the middle with soft fibres and mottling (no stains: the slices stretch them), thinner toward the edges so they read as worn and darker.
#   python3 tools/bubble_parchment.py [preview_dir]   (a preview on dark and light grounds, at real sizes)
import os, sys, math
import numpy as np
from PIL import Image, ImageFilter
import sys as _sys, os as _os  # (17.0) the art ships as .blp: draw from the original .tga (tools/art_blp.py open_source)
_sys.path.insert(0, _os.path.join(_os.path.dirname(_os.path.abspath(__file__))))
from art_blp import open_source as _art_open  # noqa: E402
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'FantasyGlassUI', 'Media', 'bubble', 'parchment.tga')
W, H, R = 128, 64, 5.0
rng = np.random.default_rng(68)

def rounded_mask(w, h, r, k=8):              # the rounded box, drawn 8x larger then scaled down (soft edge)
    yy, xx = np.mgrid[0:h * k, 0:w * k] / k + 0.5 / k
    cx = np.clip(xx, r, w - r); cy = np.clip(yy, r, h - r)
    d = np.hypot(xx - cx, yy - cy)
    m = (d <= r).astype(np.float32)
    return np.array(Image.fromarray((m * 255).astype(np.uint8)).resize((w, h), Image.LANCZOS)) / 255.0

def paper(w, h):
    fib = rng.normal(0, 1, (h, w * 4)).astype(np.float32)               # fibres: noise blurred along the width
    fib = np.array(Image.fromarray(((fib * 40) + 128).clip(0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur((6, 0.6))).resize((w, h), Image.LANCZOS)) / 255.0 - 0.5
    blot = rng.normal(0, 1, (h // 4, w // 4)).astype(np.float32)        # soft mottling
    blot = np.array(Image.fromarray(((blot * 50) + 128).clip(0, 255).astype(np.uint8)).resize((w, h), Image.BICUBIC).filter(ImageFilter.GaussianBlur(3))) / 255.0 - 0.5
    yy, xx = np.mgrid[0:h, 0:w]
    edge = np.minimum.reduce([xx + 0.5, w - xx - 0.5, yy + 0.5, h - yy - 0.5])
    worn = np.clip(edge / 7.0, 0, 1) ** 0.7                             # thinner (darker) toward the edges
    a = 0.66 + 0.28 * worn + fib * 0.10 + blot * 0.12
    return np.clip(a, 0, 1)

def main():
    a = paper(W, H) * rounded_mask(W, H, R)
    img = np.zeros((H, W, 4), np.uint8)
    img[..., :3] = 255
    img[..., 3] = (a * 255 + 0.5).astype(np.uint8)
    Image.fromarray(img, 'RGBA').save(OUT)
    print('wrote', OUT)
    if len(sys.argv) > 1:
        preview(sys.argv[1])

def sliced(im, w, h, m=8):                   # the game's nine-slice, stretched
    out = Image.new('RGBA', (w, h))
    sw, sh = im.size
    xs = [(0, m, 0, m), (m, sw - m, m, w - m), (sw - m, sw, w - m, w)]
    ys = [(0, m, 0, m), (m, sh - m, m, h - m), (sh - m, sh, h - m, h)]
    for x0, x1, X0, X1 in xs:
        for y0, y1, Y0, Y1 in ys:
            if X1 > X0 and Y1 > Y0:
                out.paste(im.crop((x0, y0, x1, y1)).resize((X1 - X0, Y1 - Y0), Image.BICUBIC), (X0, Y0))
    return out

def preview(folder):
    os.makedirs(folder, exist_ok=True)
    im = _art_open(OUT).convert('RGBA')
    tint = (0.93, 0.86, 0.68)
    for name, ground in (('dark', (24, 22, 30)), ('light', (225, 222, 214))):
        canvas = Image.new('RGBA', (560, 200), ground + (255,))
        for (w, h), (x, y) in (((220, 40), (20, 20)), ((300, 60), (20, 90)), ((180, 30), (360, 20)), ((140, 90), (360, 80))):
            pane = Image.new('RGBA', (w, h), (40, 36, 44, 245) if name == 'dark' else (238, 236, 230, 245))
            canvas.alpha_composite(pane, (x, y))
            s = np.array(sliced(im, w, h)).astype(np.float32)
            s[..., 0] *= tint[0]; s[..., 1] *= tint[1]; s[..., 2] *= tint[2]; s[..., 3] *= 0.95
            canvas.alpha_composite(Image.fromarray(s.clip(0, 255).astype(np.uint8), 'RGBA'), (x, y))
        big = canvas.resize((1120, 400), Image.NEAREST)
        path = os.path.join(folder, 'parchment_' + name + '.png')
        big.save(path)
        print('preview', path)

if __name__ == '__main__':
    main()
