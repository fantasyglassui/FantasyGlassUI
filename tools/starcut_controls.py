# Draws the small Starcut pieces for the add-on's own controls, the minimap and the status gems (14.0), into
# Media/starcut (white with alpha, tinted in the game):
#   gem           a small solid diamond: switch knobs, slider thumbs, button studs, bullets (drawn 6 to 18 px)
#   gem_ring      a small diamond outline, heavier than ring.tga so it holds at 12 to 28 px
#   gem_check     a diamond outline with a tick in it: a finished guide objective
#   gem_crack     a crack across a gem: gear nearly broken
#   grip          three small diamonds in a corner: a window's resize grip
#   map_cut       the square minimap with its corners cut (a mask), and
#   map_cut_ring  the fine rim along that shape
#   python3 tools/starcut_controls.py            writes the textures
#   python3 tools/starcut_controls.py <folder>   also writes preview PNGs there (dark and light ground, real sizes)
import os
import sys
import numpy as np
from PIL import Image, ImageDraw
import sys as _sys, os as _os  # (17.0) the art ships as .blp: draw from the original .tga (tools/art_blp.py open_source)
_sys.path.insert(0, _os.path.join(_os.path.dirname(_os.path.abspath(__file__))))
from art_blp import open_source as _art_open  # noqa: E402
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MEDIA = os.path.join(ROOT, 'FantasyGlassUI', 'Media', 'starcut')
K = 8                                    # drawn 8x larger, then scaled down

def grid(n):
    v = (np.arange(n * K) + 0.5) / K - 0.5
    x, y = np.meshgrid(v, v)
    return x, y

def edge(d, at):                         # 1 inside `at`, 0 outside, one pixel of blend
    return np.clip(at - d + 0.5, 0, 1)

def gem(n=32):
    x, y = grid(n); c = (n - 1) / 2.0
    return edge(np.abs(x - c) + np.abs(y - c), 14.5)

def gem_ring(n=32):
    x, y = grid(n); c = (n - 1) / 2.0
    d = np.abs(x - c) + np.abs(y - c)
    return edge(d, 15.0) * (1 - edge(d, 11.6))

def seg(x, y, x0, y0, x1, y1, w):        # a line with round ends, `w` wide
    px, py = x1 - x0, y1 - y0
    t = np.clip(((x - x0) * px + (y - y0) * py) / float(px * px + py * py), 0, 1)
    return np.clip(w / 2.0 - np.hypot(x - (x0 + t * px), y - (y0 + t * py)) + 0.5, 0, 1)

def gem_check(n=32):
    x, y = grid(n); c = (n - 1) / 2.0
    d = np.abs(x - c) + np.abs(y - c)
    ring = edge(d, 15.0) * (1 - edge(d, 12.6))
    tick = np.maximum(seg(x, y, 9.5, 16.0, 13.8, 20.2, 3.6), seg(x, y, 13.8, 20.2, 22.0, 10.8, 3.6))
    return np.maximum(ring, tick)

def gem_crack(n=32):
    x, y = grid(n); c = (n - 1) / 2.0
    pts = ((14.0, 3.5), (17.5, 10.0), (13.0, 15.0), (18.5, 20.5), (15.5, 28.0))
    a = np.zeros_like(x)
    for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
        a = np.maximum(a, seg(x, y, x0, y0, x1, y1, 2.2))
    a = np.maximum(a, seg(x, y, 13.0, 15.0, 8.5, 18.0, 1.6))          # a side branch
    return a * edge(np.abs(x - c) + np.abs(y - c), 14.5)

def grip(n=32):
    x, y = grid(n)
    a = np.zeros_like(x)
    for cx, cy, r in ((23.5, 23.5, 6.0), (23.5, 9.5, 4.2), (9.5, 23.5, 4.2)):
        a = np.maximum(a, edge(np.abs(x - cx) + np.abs(y - cy), r))
    return a

CUT = 17.0                               # of 256: 12 px on the 180 px minimap, the cut of the window round it
def cut_dist(n=256):
    x, y = grid(n); c = (n - 1) / 2.0
    half = n / 2.0
    ax, ay = np.abs(x - c), np.abs(y - c)
    # how far inside the shape (negative outside): the square's sides, and the four cut lines
    return np.minimum(np.minimum(half - ax, half - ay), (2 * half - CUT - ax - ay) / np.sqrt(2.0))

def map_cut():
    return np.clip(cut_dist() + 0.5, 0, 1)

def map_cut_ring():
    d = cut_dist()
    return np.clip(d + 0.5, 0, 1) * (1 - np.clip(d - 2.6 + 0.5, 0, 1))      # 2.6 of 256: under 2 px on the map

PIECES = (('gem', gem, 32), ('gem_ring', gem_ring, 32), ('gem_check', gem_check, 32), ('gem_crack', gem_crack, 32),
          ('grip', grip, 32), ('map_cut', map_cut, 256), ('map_cut_ring', map_cut_ring, 256))

def alpha(fn, n):
    return Image.fromarray((np.clip(fn(), 0, 1) * 255).astype('uint8'), 'L').resize((n, n), Image.LANCZOS)

def save(name, fn, n):
    out = Image.new('RGBA', (n, n), (255, 255, 255, 0)); out.putalpha(alpha(fn, n))
    out.save(os.path.join(MEDIA, name + '.tga'))

def tinted(name, size, color):
    a = _art_open(os.path.join(MEDIA, name + '.tga')).getchannel('A').resize((size, size), Image.BILINEAR)   # (as the game scales it)
    im = Image.new('RGBA', (size, size), color + (255,)); im.putalpha(a)
    return im

def preview(folder):
    os.makedirs(folder, exist_ok=True)
    gold, rim, red, green = (232, 190, 96), (150, 160, 180), (230, 60, 46), (77, 230, 102)
    for ground, tag in (((18, 20, 28), 'dark'), ((222, 224, 230), 'light')):
        im = Image.new('RGBA', (460, 250), ground + (255,))
        d = ImageDraw.Draw(im)
        ink = (235, 235, 235) if tag == 'dark' else (30, 30, 30)
        x = 10
        for name, sizes, color in (('gem', (6, 7, 9, 10, 13, 16, 18), gold), ('gem_ring', (12, 15, 20, 26, 30), rim),
                                   ('gem_check', (12, 14, 16), green), ('grip', (16, 18), rim)):
            for s in sizes:
                im.alpha_composite(tinted(name, s, color), (x, 14 + (30 - s) // 2)); x += s + 8
            x += 10
        # a switch, a slider, a close button, a button with studs, the status gems
        d.rectangle((10, 70, 37, 83), outline=rim, fill=(60, 50, 30))
        im.alpha_composite(tinted('gem', 13, gold), (24, 70))
        d.rectangle((60, 73, 200, 82), outline=rim, fill=(30, 32, 40))
        im.alpha_composite(tinted('gem', 16, gold), (120, 70))
        d.rectangle((220, 66, 241, 87), outline=rim, fill=(40, 42, 52))
        im.alpha_composite(tinted('gem_ring', 26, rim), (218, 64)); d.text((228, 71), 'X', fill=ink)
        d.rectangle((270, 66, 370, 89), outline=rim, fill=(40, 42, 52)); d.text((300, 72), 'Sort bags', fill=ink)
        im.alpha_composite(tinted('gem', 7, rim), (267, 74)); im.alpha_composite(tinted('gem', 7, rim), (367, 74))
        gx = 390
        for fill, color, crack in ((0.6, gold, False), (1.0, gold, False), (1.0, red, True)):
            g = tinted('gem', 13, color)
            if fill < 1: g = g.crop((0, int(13 * (1 - fill)), 13, 13)); im.alpha_composite(g, (gx, 72 + int(13 * (1 - fill))))
            else: im.alpha_composite(g, (gx, 72))
            if crack: im.alpha_composite(tinted('gem_crack', 13, (10, 10, 10)), (gx, 72))
            im.alpha_composite(tinted('gem_ring', 13, rim), (gx, 72)); gx += 17
        # the cut minimap at its real 180 px
        m = Image.new('RGBA', (180, 180), (70, 110, 80, 255))
        m.putalpha(_art_open(os.path.join(MEDIA, 'map_cut.tga')).getchannel('A').resize((180, 180), Image.BILINEAR))
        im.alpha_composite(m.crop((0, 0, 180, 140)), (10, 100))
        im.alpha_composite(tinted('map_cut_ring', 180, gold).crop((0, 0, 180, 140)), (10, 100))
        m2 = m.resize((120, 120)); im.alpha_composite(m2, (210, 110)); im.alpha_composite(tinted('map_cut_ring', 120, gold), (210, 110))
        im.save(os.path.join(folder, 'starcut_controls_%s.png' % tag))
        im.resize((920, 500), Image.NEAREST).save(os.path.join(folder, 'starcut_controls_%s_x2.png' % tag))

if __name__ == '__main__':
    for name, fn, n in PIECES:
        save(name, fn, n); print('wrote', name)
    if len(sys.argv) > 1:
        preview(sys.argv[1])
