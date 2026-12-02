# Draws Starcut's lights, trails and gem moments (14.0, Starcut ideas 261 to 272 and 298), white with alpha (tinted in
# the game), into Media/starcut/:
#   gems.tga         256x256   the gem atlas (idea 298): every gem of tools/starcut_gems.py in one picture, 4 x 4 cells
#                              of 64, in the order of ns.GEM_CELL (Skin.lua), and in the last row three shards (a gem
#                              that breaks on a finished quest) and a soft streak (behind a gem that drops in on a new
#                              quest). The single gem_<shape>.tga files stay, for anything that still asks for them.
#   facet_light.tga  128x128   a soft light with a faint glint, laid on a diamond where the light falls (the sun's
#                              place by the game's clock, or toward the mouse pointer)
#   trails.tga       256x128   four trails, one per row of 32, head on the right, the tail fading to the left: stars
#                              (Celestial), embers (Fantasy), frost (Glass) and a plain glow behind a seasonal gem
#   python3 tools/starcut_lights.py
import os, sys, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import starcut_gems as G

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MEDIA = os.path.join(ROOT, 'FantasyGlassUI', 'Media', 'starcut')
CELLS = ('diamond', 'oval', 'star', 'hex', 'tear', 'heart', 'faire', 'pumpkin', 'snow', 'stein', 'lantern', 'flame',
         'shard1', 'shard2', 'shard3', 'drop')                 # (as ns.GEM_CELL in Skin.lua)
rng = np.random.default_rng(261)


def to_image(a, w, h, k):
    im = Image.fromarray((np.clip(a, 0, 1) * 255).astype('uint8'), 'L').resize((w, h), Image.LANCZOS)
    out = Image.new('RGBA', im.size, (255, 255, 255, 0)); out.putalpha(im)
    return out


# ---- the shards and the drop streak (drawn like the gems: faces lit from the top left) --------------------
def shard(pts):
    N, C = G.N, G.C
    shape = G.poly(pts)
    f = G.new(); d = ImageDraw.Draw(f)
    cx = sum(p[0] for p in pts) / len(pts); cy = sum(p[1] for p in pts) / len(pts)
    vals = (G.LIT, G.BODY, G.DARK, G.BODY - 25, G.LIT - 20)
    for i in range(len(pts)):
        d.polygon(G.PP([(cx, cy), pts[i], pts[(i + 1) % len(pts)]]), fill=vals[i % len(vals)])
    return G.finish(shape, f, 1.4)


def shard1(): return shard([(14, 10), (52, 22), (34, 56)])
def shard2(): return shard([(20, 6), (46, 14), (54, 44), (18, 50)])
def shard3(): return shard([(32, 4), (50, 30), (38, 58), (12, 36)])


def drop():                              # a soft streak, brightest at its foot, where the gem is
    N, K = G.N, G.K
    v = (np.arange(N * K) + 0.5) / K
    x, y = np.meshgrid(v, v)
    across = np.exp(-((x - N / 2.0) / (5.0 + 0.10 * y)) ** 2)
    along = np.clip((y - 2) / (N - 10.0), 0, 1) ** 1.6 * (1 - np.clip((y - (N - 6)) / 6.0, 0, 1))
    a = across * along
    return Image.fromarray((np.clip(a, 0, 1) * 255).astype('uint8'), 'L')


def gems_atlas():
    makers = dict(G.GEMS)
    extra = dict(shard1=shard1, shard2=shard2, shard3=shard3)
    sheet = Image.new('RGBA', (256, 256), (255, 255, 255, 0))
    for i, name in enumerate(CELLS):
        if name == 'drop':
            a = drop().resize((64, 64), Image.LANCZOS)
            cell = Image.new('RGBA', (64, 64), (255, 255, 255, 0)); cell.putalpha(a)
        elif name in extra:
            cell = G.render(extra[name])
        else:
            cell = G.render(makers['gem_' + name])      # the very same picture as gem_<name>.tga
        sheet.paste(cell, ((i % 4) * 64, (i // 4) * 64))
    return sheet


# ---- the facet light ------------------------------------------------------------------------------------------
def facet_light():
    n, K = 128, 4
    v = (np.arange(n * K) + 0.5) / K - n / 2.0
    x, y = np.meshgrid(v, v)
    r2 = x * x + y * y
    soft = 0.55 * np.exp(-r2 / (2 * 22.0 ** 2)) + 0.45 * np.exp(-r2 / (2 * 9.0 ** 2))
    ang = np.arctan2(y, x)
    glint = (np.abs(np.cos(3 * ang)) ** 18) * np.exp(-np.sqrt(r2) / 18.0) * 0.45     # six faint facet rays
    edge = 1 - np.clip((np.sqrt(r2) - 52) / 10.0, 0, 1)                             # nothing at its border
    return to_image((soft + glint) * edge, n, n, K)


# ---- the trails -----------------------------------------------------------------------------------------------
W, H, K = 256, 32, 4
HEAD = 236.0                             # where the head sits (the tail runs left from it)


def tgrid():
    xs = (np.arange(W * K) + 0.5) / K
    ys = (np.arange(H * K) + 0.5) / K - H / 2.0
    return np.meshgrid(xs, ys)


def tail_fade(x, length=220.0, power=1.6):
    u = np.clip((HEAD - x) / length, 0, 1)
    return np.where(x > HEAD, np.exp(-((x - HEAD) / 3.0) ** 2), (1 - u) ** power)


def spark(x, y, cx, cy, r):              # a four-point star of reach r
    dx, dy = np.abs(x - cx), np.abs(y - cy)
    return np.clip(1 - (np.sqrt(dx / r) + np.sqrt(dy / r)), 0, 1) ** 0.8


def trail_star():
    x, y = tgrid()
    width = 0.6 + 2.2 * tail_fade(x, 200, 1.0)
    a = np.exp(-(y / width) ** 2) * tail_fade(x, 210, 1.4) * 0.85
    a = np.maximum(a, spark(x, y, HEAD, 0, 13) * 1.2 + np.exp(-((x - HEAD) ** 2 + y * y) / 10.0))
    for i in range(9):                   # small stars left behind, smaller and fainter down the tail
        cx = HEAD - 22 - i * 21 - rng.uniform(-6, 6)
        cy = rng.uniform(-8, 8)
        f = 1 - i / 10.0
        a = np.maximum(a, spark(x, y, cx, cy, 3.0 + 5.0 * f) * (0.35 + 0.65 * f))
    return a


def trail_ember():
    x, y = tgrid()
    rise = (HEAD - x) * 0.035            # the tail drifts up a little, as heat does
    width = 1.5 + 4.5 * tail_fade(x, 190, 0.8)
    a = np.exp(-((y + rise) / width) ** 2) * tail_fade(x, 190, 1.8) * 0.55
    a += np.exp(-((x - HEAD) ** 2 / 30.0 + y * y / 22.0)) * 1.1                # the glowing head
    for i in range(26):                  # sparks thrown off it
        d = rng.uniform(8, 200)
        cx = HEAD - d
        cy = -d * 0.035 + rng.normal(0, 2.0 + d * 0.03)
        r = rng.uniform(0.8, 1.9) * (1 - d / 260.0)
        b = rng.uniform(0.5, 1.0) * (1 - d / 215.0)
        a += np.exp(-((x - cx) ** 2 + (y - cy) ** 2) / (r * r)) * max(0.0, b)
    return a


def trail_frost():
    x, y = tgrid()
    a = np.exp(-(y / 1.1) ** 2) * tail_fade(x, 215, 1.2) * 0.9                 # a crisp line
    a += np.exp(-(y / 4.5) ** 2) * tail_fade(x, 150, 2.0) * 0.25               # a cold haze round it
    for i in range(12):                  # small crystals along it: thin slanted ticks
        cx = HEAD - 14 - i * 17 - rng.uniform(-4, 4)
        ln = (7.0 - i * 0.4) * rng.uniform(0.7, 1.0)
        f = (1 - i / 13.0)
        for ang in (60, 120):
            t = math.radians(ang)
            u = (x - cx) * math.cos(t) + y * math.sin(t)
            w = -(x - cx) * math.sin(t) + y * math.cos(t)
            a = np.maximum(a, np.exp(-(w / 0.55) ** 2) * np.clip(1 - np.abs(u) / ln, 0, 1) * 0.8 * f)
    dx, dy = np.abs(x - HEAD), np.abs(y)  # the head: a sharp diamond glint
    a = np.maximum(a, np.clip(1 - (dx / 11.0 + dy / 9.0), 0, 1) ** 1.2 * 1.1)
    a = np.maximum(a, spark(x, y, HEAD, 0, 10) * 0.9)
    return a


def trail_gem():                         # a plain soft glow; the seasonal gem itself rides at its head
    x, y = tgrid()
    width = 1.0 + 5.0 * tail_fade(x, 200, 0.7)
    return np.exp(-(y / width) ** 2) * tail_fade(x, 200, 1.7) * 0.8


TRAILS = ('star', 'ember', 'frost', 'gem')   # (as ns.STARCUT_TRAIL_ROW in StarcutLight.lua)


def trails():
    sheet = Image.new('RGBA', (W, H * len(TRAILS)), (255, 255, 255, 0))
    for i, name in enumerate(TRAILS):
        a = globals()['trail_' + name]()
        a[:, :2 * K] = 0; a[:, -2 * K:] *= 0.0   # (clear of the cell's ends)
        a[:K, :] = 0; a[-K:, :] = 0
        sheet.paste(to_image(a, W, H, K), (0, i * H))
    return sheet


if __name__ == '__main__':
    gems_atlas().save(os.path.join(MEDIA, 'gems.tga')); print('wrote gems')
    facet_light().save(os.path.join(MEDIA, 'facet_light.tga')); print('wrote facet_light')
    trails().save(os.path.join(MEDIA, 'trails.tga')); print('wrote trails')
