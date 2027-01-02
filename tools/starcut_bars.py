# Draws the art for Starcut on bars and action buttons (14.0), white with alpha, tinted in the game:
#   Media/bar_celestial.tga        the bar texture of the Celestial family (beside bar.tga and bar_glass.tga, 256x32):
#                                  a band of light high on the bar, a faint lift at the bottom, a few specks of starlight
#   Media/starcut/facet_glow.tga   a soft glow in the shape of a cut button (128x128, the button is the middle 96):
#                                  the ready flash and the rim of a button whose ability has lit up
#   Media/starcut/facet_press.tga  the shade inside a cut button while it is pressed (128x128, to facet.tga's measure)
#   python3 tools/starcut_bars.py
import os
import numpy as np
from PIL import Image, ImageFilter
import sys as _sys, os as _os  # (17.0) the art ships as .blp: draw from the original .tga (tools/art_blp.py open_source)
_sys.path.insert(0, _os.path.join(_os.path.dirname(_os.path.abspath(__file__))))
from art_blp import open_source as _art_open  # noqa: E402
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MEDIA = os.path.join(ROOT, 'FantasyGlassUI', 'Media')
SC = os.path.join(MEDIA, 'starcut')

def save(path, alpha, rgb=None):
    a = np.clip(alpha, 0, 1)
    h, w = a.shape
    out = np.zeros((h, w, 4), dtype='uint8')
    out[..., :3] = 255 if rgb is None else (np.clip(rgb, 0, 1) * 255 + 0.5).astype('uint8')[..., None]
    out[..., 3] = (a * 255 + 0.5).astype('uint8')
    Image.fromarray(out, 'RGBA').save(path, compression=None)

def celestial_bar():
    w, h = 256, 32
    y = (np.arange(h) + 0.5) / h
    v = 0.70 + 0.27 * np.exp(-((y - 0.20) / 0.13) ** 2)          # the band of light
    v += 0.07 * np.exp(-((y - 0.93) / 0.10) ** 2)                # a faint lift along the bottom
    v -= 0.06 * np.clip((y - 0.45) / 0.55, 0, 1)                 # deepening a little downward
    img = np.repeat(v[:, None], w, axis=1)
    rng = np.random.RandomState(58)
    for _ in range(9):                                           # specks of starlight, none near the ends
        cx, cy, s = rng.randint(14, w - 14), rng.randint(9, h - 6), rng.uniform(0.07, 0.15)
        yy, xx = np.mgrid[0:h, 0:w]
        img += s * np.exp(-(((xx - cx) / 1.6) ** 2 + ((yy - cy) / 1.1) ** 2))
    save(os.path.join(MEDIA, 'bar_celestial.tga'), np.ones((h, w)), img)

def facet():
    return np.array(_art_open(os.path.join(SC, 'facet.tga')).convert('RGBA'))[..., 3].astype('float') / 255.0

def facet_glow():
    K = 4
    small = Image.fromarray((facet() * 255).astype('uint8')).resize((96 * K, 96 * K), Image.LANCZOS)
    big = Image.new('L', (128 * K, 128 * K), 0)
    big.paste(small, (16 * K, 16 * K))
    shape = np.array(big).astype('float') / 255.0
    wide = np.array(big.filter(ImageFilter.GaussianBlur(7 * K))).astype('float') / 255.0
    near = np.array(big.filter(ImageFilter.GaussianBlur(2.5 * K))).astype('float') / 255.0
    edge = 4 * near * (1 - near)                                 # brightest on the cut edge itself
    halo = np.clip(wide * 2, 0, 1) * (1 - shape)                 # falling away outside it
    a = np.clip(0.85 * edge + 0.75 * halo * (1 - edge), 0, 1)
    a = np.array(Image.fromarray((a * 255).astype('uint8')).resize((128, 128), Image.LANCZOS)).astype('float') / 255.0
    save(os.path.join(SC, 'facet_glow.tga'), a)

def facet_press():
    f = facet()
    im = Image.fromarray((f * 255).astype('uint8'))
    soft = np.array(im.filter(ImageFilter.GaussianBlur(9))).astype('float') / 255.0
    inner = np.clip((1 - soft) * 2.2, 0, 1) * f                  # dark along the rim, clear in the middle
    y = np.linspace(1.15, 0.75, 128)[:, None]                    # heavier at the top, as if pushed in
    save(os.path.join(SC, 'facet_press.tga'), np.clip(inner * y, 0, 1) * 0.9)

if __name__ == '__main__':
    celestial_bar(); facet_glow(); facet_press()
    print('bar_celestial.tga, starcut/facet_glow.tga, starcut/facet_press.tga')
