# Previews of a Starcut diamond with what 14.0 adds to it, so it can be judged without the game: the gems on its
# points, the engraved collar (Fantasy), the constellation round it (Celestial), and each animation as a strip of
# eight moments across its length. Everything is put together as UnitFrames.lua does it (the same layers, sizes
# and colors by role), over a dark and a light ground; the animations use the numbers of ns.STARCUT_ANIM (Skin.lua).
#   python3 tools/starcut_preview_frames.py OUTDIR
# writes diamonds.png (three families, 45 and 90 pixels and one enlarged), constellations.png (all eight),
# and film_sweep.png, film_gleam.png, film_twinkle.png, film_levelup.png, film_combat.png, film_ready.png
import os, sys, math
import numpy as np
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from starcut_preview import load, tinted, DARK, LIGHT
from starcut_art import COLLAR, CONST

# (as ns.STARCUT_ANIM and ns.STARCUT_ART in Skin.lua)
ANIM = {
    'sweep':   dict(time=0.60, reach=0.45, fade_in=0.12, fade_out=0.20, alpha=0.60),
    'gleam':   dict(time=0.70, reach=0.45, fade_in=0.10, fade_out=0.20, alpha=1.00),
    'twinkle': dict(rise=0.14, fall=0.42, step=0.10, size=0.40, turn=30),
    'levelup': dict(rise=0.18, fall=0.62, step=0.15, size=0.62, turn=45),
    'combat':  dict(time=0.55, scale=1.38, alpha=0.85),
    'ready':   dict(rise=0.15, fall=0.50, alpha=0.50),
}
GEM_POINT = 0.16                         # a gem on a point: this share of the diamond's width (11 to 16 pixels)

FAMILIES = {
    # bg, ring, accent, shine, shade strength, the family's highlight, how it is blended, the gem
    'GLASS':     dict(bg=(0.05, 0.07, 0.12), ring=(0.66, 0.76, 0.90), ring_a=0.82, accent=(0.35, 0.65, 1.00), shine=(0.88, 0.94, 1.0),
                      shine_a=0.38, shade_a=0.40, file='ring_frost', add=False, gem='gem_oval'),
    'FANTASY':   dict(bg=(0.10, 0.07, 0.05), ring=(0.74, 0.58, 0.34), ring_a=1.0, accent=(0.95, 0.66, 0.25), shine=(1.0, 0.92, 0.74),
                      shine_a=0.70, shade_a=0.65, file='ring_bevel', add=False, gem='gem_hex'),
    'CELESTIAL': dict(bg=(0.03, 0.04, 0.10), ring=(0.58, 0.66, 0.94), ring_a=1.0, accent=(0.60, 0.72, 1.00), shine=(0.94, 0.95, 1.0),
                      shine_a=0.90, shade_a=0.50, file='ring_stars', add=True, gem='gem_star'),
}


def ease(t):                             # the game's "IN_OUT" smoothing, near enough
    t = min(1.0, max(0.0, t))
    return t * t * (3 - 2 * t)


def ease_out(t):
    t = min(1.0, max(0.0, t))
    return 1 - (1 - t) * (1 - t)


class Canvas:
    def __init__(self, w, h, ground):
        self.im = Image.new('RGBA', (w, h), tuple(ground) + (255,))

    def blend(self, tex, cx, cy):
        self.im.alpha_composite(tex, (int(round(cx - tex.width / 2.0)), int(round(cy - tex.height / 2.0))))

    def add(self, tex, cx, cy):          # the game's "ADD": light on top of what is there
        x0, y0 = int(round(cx - tex.width / 2.0)), int(round(cy - tex.height / 2.0))
        layer = Image.new('RGBA', self.im.size, (0, 0, 0, 0)); layer.paste(tex, (x0, y0))
        base = np.asarray(self.im).astype('float32'); src = np.asarray(layer).astype('float32')
        base[..., :3] = np.clip(base[..., :3] + src[..., :3] * (src[..., 3:4] / 255.0), 0, 255)
        self.im = Image.fromarray(base.astype('uint8'), 'RGBA')


def masked(tex, mask_name, S, dx=0, dy=0, pad=0):
    """`tex` (already S x S) moved by dx, dy, cut by a mask that stays where it is."""
    out = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    out.paste(tex, (int(round(dx)), int(round(dy))))
    m = load(mask_name).resize((S + 2 * pad, S + 2 * pad), Image.LANCZOS).split()[3].crop((pad, pad, pad + S, pad + S))
    r, g, b, a = out.split()
    a = Image.fromarray((np.asarray(a).astype('float32') * np.asarray(m) / 255.0).astype('uint8'))
    return Image.merge('RGBA', (r, g, b, a))


def face(S):                             # a stand-in for the portrait: a head and shoulders in soft light
    v = (np.arange(S) + 0.5) / S - 0.5
    x, y = np.meshgrid(v, v)
    sky = 0.30 + 0.25 * (0.5 - y)
    head = np.exp(-((x / 0.15) ** 2 + ((y + 0.06) / 0.19) ** 2) ** 2)
    body = np.exp(-((x / 0.30) ** 2 + ((y - 0.40) / 0.22) ** 2) ** 2)
    f = np.clip(sky * (1 - np.maximum(head, body)) + 0.80 * head + 0.55 * body, 0, 1)
    rgb = np.stack([f * 0.95 + 0.03, f * 0.78 + 0.05, f * 0.66 + 0.10, np.ones_like(f)], -1)
    return Image.fromarray((rgb * 255).astype('uint8'), 'RGBA')


def draw_frame(cv, cx, cy, S, fam, mirror=False, collar=False, const=None, gems=True, anim=None, t=0.0, bars=True, elite=False):
    """One diamond and the start of its bars, as ScParts / ScPortrait lay them out. `anim`, `t`: one animation, t seconds in."""
    F = FAMILIES[fam]
    side = 1 if mirror else -1           # where the outer point is
    if bars:                             # the bars: only so the diamond is seen in its place
        d = ImageDraw.Draw(cv.im)
        x0 = cx - side * (S / 2.0 + 6); w = S * 1.5; h = S / 1.7
        hb, top = h * 0.62, cy - h / 2
        dirn = -side
        pts = [(x0, top + hb / 2), (x0 + dirn * hb / 2, top), (x0 + dirn * w, top), (x0 + dirn * w, top + hb), (x0 + dirn * hb / 2, top + hb)]
        d.polygon(pts, fill=(38, 150, 70, 255), outline=tuple(int(c * 255 * 0.8) for c in F['ring']) + (255,))
    cv.add(tinted(load('halo'), F['accent'], 0.30, int(S * 1.35)), cx, cy)
    if collar:                           # (14.0) the engraved collar, under the diamond
        cs = 2 * int(round(S * COLLAR / 2)) + (S % 2)
        cv.blend(tinted(load('collar'), tuple(c * 1.25 + 0.015 for c in F['bg']), 0.96, cs), cx, cy)
        cv.blend(tinted(load('collar_line'), F['ring'], F['ring_a'] * 0.8, cs), cx, cy)
        cv.blend(tinted(load('collar_runes'), (0, 0, 0), 0.75, cs), cx - 1, cy - 1)          # the cut's shadow, up and left
        cv.blend(tinted(load('collar_runes'), F['ring'], F['ring_a'] * 0.85, cs), cx, cy)
    if const is not None:                # (14.0) the constellation, round the diamond's outer side
        cell = load_const(const)
        if mirror: cell = cell.transpose(Image.FLIP_LEFT_RIGHT)
        cv.blend(tinted(cell, F['ring'], 1.0, 2 * int(round(S * CONST / 2))), cx, cy)
    cv.blend(tinted(load('diamond'), F['bg'], 0.95, S), cx, cy)
    cv.blend(masked(face(S - 4).resize((S, S)), 'diamond', S, pad=-2), cx, cy)
    cv.blend(tinted(load('ring_shade'), tuple(c * 0.35 for c in F['bg']), F['shade_a'], S), cx, cy)
    sh = tinted(load(F['file']), F['shine'], F['shine_a'], S)
    (cv.add if F['add'] else cv.blend)(sh, cx, cy)
    if anim in ('sweep', 'gleam'):       # the light that crosses the diamond: moved, and cut by a mask that stays
        A = ANIM[anim]
        u = ease(t / A['time'])
        k = A['reach'] * S
        dx, dy = -k + 2 * k * u, -k + 2 * k * u                       # from the upper left to the lower right
        al = min(1.0, t / A['fade_in']) * min(1.0, max(0.0, (A['time'] - t) / A['fade_out']))
        if 0 <= t <= A['time']:
            tex = tinted(load(anim), F['shine'], A['alpha'] * al, S)
            cv.add(masked(tex, 'diamond' if anim == 'sweep' else 'rim_mask', S, dx, dy, pad=(-2 if anim == 'sweep' else 0)), cx, cy)
    if anim == 'ready':
        A = ANIM['ready']
        al = (t / A['rise']) if t < A['rise'] else max(0.0, 1 - (t - A['rise']) / A['fall'])
        cv.add(tinted(load('diamond'), F['accent'], A['alpha'] * al, S), cx, cy)
    cv.blend(tinted(load('ring'), F['ring'], F['ring_a'], S), cx, cy)
    if elite: cv.blend(tinted(load('ring'), F['ring'], F['ring_a'], (2 * int(round(S * COLLAR / 2)) + (S % 2) + 2) if collar else S + 10), cx, cy)
    if anim == 'combat':                 # the ring's echo: growing and fading
        A = ANIM['combat']
        u = ease_out(t / A['time'])
        if 0 <= t <= A['time']:
            cv.add(tinted(load('ring'), F['ring'], A['alpha'] * (1 - t / A['time']), int(round(S * (1 + (A['scale'] - 1) * u)))), cx, cy)
    points = ((cx, cy - S / 2.0 - 2), (cx, cy + S / 2.0 + 2), (cx + side * (S / 2.0 + 2), cy))
    if gems:
        g = min(16, max(11, int(round(S * GEM_POINT))))
        for (px, py) in points: cv.blend(tinted(load(F['gem']), F['ring'], F['ring_a'], g), px, py)
    if anim in ('twinkle', 'levelup'):
        A = ANIM[anim]
        size = max(18, S * A['size'])
        for i, (px, py) in enumerate(points):
            tt = t - i * A['step']
            if tt < 0 or tt > A['rise'] + A['fall']: continue
            if tt < A['rise']:
                al, sc, rot = tt / A['rise'], 0.35 + 0.65 * (tt / A['rise']), 0
            else:
                v = (tt - A['rise']) / A['fall']
                al, sc, rot = 1 - v, 1.0 - 0.3 * v, A['turn'] * v
            tex = tinted(load('sparkle'), F['shine'], al, max(2, int(round(size * sc))))
            cv.add(tex.rotate(-rot, resample=Image.BICUBIC), px, py)


_const = None
def load_const(n):
    global _const
    if _const is None: _const = load('const_ring')
    c = _const.width // 4
    return _const.crop(((n % 4) * c, (n // 4) * c, (n % 4) * c + c, (n // 4) * c + c))


def diamonds(out):
    cols = (('GLASS', dict()), ('FANTASY', dict(collar=True)), ('FANTASY', dict(collar=True, elite=True)), ('CELESTIAL', dict(const=0)))
    W, H = 330, 560
    sheet = Image.new('RGB', (W * len(cols) * 2, H))
    for g, ground in enumerate((DARK, LIGHT)):
        for c, (fam, kw) in enumerate(cols):
            cv = Canvas(W, H, ground)
            draw_frame(cv, 70, 50, 45, fam, **kw)
            draw_frame(cv, 250, 50, 45, fam, mirror=True, **kw)
            draw_frame(cv, 110, 160, 90, fam, **kw)
            big = Canvas(150, 150, ground); draw_frame(big, 75, 75, 90, fam, bars=False, **kw)
            cv.im.paste(big.im.resize((300, 300), Image.LANCZOS), (15, 250))
            ImageDraw.Draw(cv.im).text((6, H - 14), fam + (' collar' if kw.get('collar') else '') + (' elite' if kw.get('elite') else ''),
                                       fill=(200, 200, 200) if g == 0 else (40, 40, 40))
            sheet.paste(cv.im.convert('RGB'), ((g * len(cols) + c) * W, 0))
    sheet.save(os.path.join(out, 'diamonds.png'))


def constellations(out):
    W, H = 200, 200
    sheet = Image.new('RGB', (W * 8, H * 2 + 110))
    for g, ground in enumerate((DARK, LIGHT)):
        for n in range(8):
            cv = Canvas(W, H, ground)
            draw_frame(cv, 100, 100, 90, 'CELESTIAL', const=n, bars=False)
            sheet.paste(cv.im.convert('RGB'), (n * W, g * H))
    for n in range(8):                   # and at 45, beside its bars, on the left and on the right
        cv = Canvas(W, 110, DARK)
        draw_frame(cv, 50, 55, 45, 'CELESTIAL', const=n)
        draw_frame(cv, 150, 55, 45, 'CELESTIAL', const=n, mirror=True)
        sheet.paste(cv.im.convert('RGB'), (n * W, 2 * H))
    sheet.save(os.path.join(out, 'constellations.png'))


def film(out, name, fam, length, **kw):
    n, W, H = 8, 170, 170
    sheet = Image.new('RGB', (W * n, H * 2 + 16), (0, 0, 0))
    for g, ground in enumerate((DARK, LIGHT)):
        for i in range(n):
            t = length * i / (n - 1.0)
            cv = Canvas(W, H, ground)
            draw_frame(cv, W / 2, H / 2, 90, fam, anim=name, t=t, bars=False, **kw)
            ImageDraw.Draw(cv.im).text((4, 4), '%.2fs' % t, fill=(200, 200, 200) if g == 0 else (40, 40, 40))
            sheet.paste(cv.im.convert('RGB'), (i * W, g * H))
    ImageDraw.Draw(sheet).text((4, H * 2 + 2), '%s on %s, %.2f seconds' % (name, fam, length), fill=(220, 220, 220))
    sheet.save(os.path.join(out, 'film_%s.png' % name))


if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else '.'
    os.makedirs(out, exist_ok=True)
    diamonds(out); constellations(out)
    film(out, 'sweep', 'GLASS', ANIM['sweep']['time'])
    film(out, 'gleam', 'FANTASY', ANIM['gleam']['time'], collar=True)
    T = ANIM['twinkle']; film(out, 'twinkle', 'CELESTIAL', T['rise'] + T['fall'] + 2 * T['step'], const=2)
    L = ANIM['levelup']; film(out, 'levelup', 'GLASS', L['rise'] + L['fall'] + 2 * L['step'])
    film(out, 'combat', 'FANTASY', ANIM['combat']['time'], collar=True)
    film(out, 'ready', 'CELESTIAL', ANIM['ready']['rise'] + ANIM['ready']['fall'], const=5)
    print('wrote the previews to', out)
