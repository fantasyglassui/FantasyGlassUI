# Previews of Starcut's lights, trails and gem moments (14.0, Starcut ideas 261 to 272 and 298), put together as
# StarcutLight.lua does it, over a dark and a light ground, with the numbers of ns.STARCUT_LIGHT:
#   python3 tools/starcut_preview_lights.py OUTDIR
# writes atlas.png (gems.tga, every cell at 16 and 64 pixels), facet_light.png (a diamond of each family at eight
# hours of the game's clock, and leaning toward the mouse), trails.png (each trail at four moments along a target
# frame's line, at its real size), and film_drop.png, film_shatter.png, film_orbit.png, film_shine.png
import os, sys, math
import numpy as np
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from starcut_preview import load, tinted, DARK, LIGHT
from starcut_preview_frames import Canvas, draw_frame, masked, FAMILIES, ease, ease_out, GEM_POINT

# (as ns.STARCUT_LIGHT in StarcutLight.lua)
L = {
    'facet':   dict(size=0.90, alpha=0.30, night=0.16, reach=0.30),
    'trail':   dict(time=0.70, fade_in=0.08, fade_out=0.25, alpha=0.90, length=0.55, height=16),
    'drop':    dict(time=0.45, fall=0.60, flash=0.35),
    'shatter': dict(time=0.60, reach=0.45, turn=120, flash=1.6),
    'orbit':   dict(lap=10.0, alpha=0.55, size=0.75, radius=0.66),
    'shine':   dict(rise=0.12, fall=0.40, step=0.10, size=0.50, times=2),
}
CELLS = ('diamond', 'oval', 'star', 'hex', 'tear', 'heart', 'faire', 'pumpkin', 'snow', 'stein', 'lantern', 'flame',
         'shard1', 'shard2', 'shard3', 'drop')
TRAIL_ROW = {'star': 0, 'ember': 1, 'frost': 2, 'gem': 3}
MOON = (0.70, 0.80, 1.00)
_atlas = None


def cell(name):
    global _atlas
    if _atlas is None: _atlas = load('gems')
    i = CELLS.index(name)
    return _atlas.crop(((i % 4) * 64, (i // 4) * 64, (i % 4) * 64 + 64, (i // 4) * 64 + 64))


def trail_tex(kind):
    t = load('trails'); r = TRAIL_ROW[kind]
    return t.crop((0, r * 32, 256, r * 32 + 32))


def sun_spot(h):                         # as ns.StarcutSunSpot: dx, dy (shares of the width, y up), alpha, moon?
    F = L['facet']
    day = 6 <= h < 18
    u = ((h - 6) if day else ((h - 18) % 24)) / 12.0
    a = math.pi * u
    dx, dy = -math.cos(a) * F['reach'], math.sin(a) * F['reach'] * 0.9
    alpha = (F['alpha'] if day else F['night']) * (0.6 + 0.4 * math.sin(a))
    return dx, dy, alpha, not day


def facet(cv, cx, cy, S, fam, dx, dy, alpha, moon):
    F = FAMILIES[fam]
    rgb = MOON if moon else F['shine']
    size = int(S * L['facet']['size'])
    tex = tinted(load('facet_light'), rgb, alpha, size)
    full = Image.new('RGBA', (S, S), (0, 0, 0, 0))
    full.paste(tex, (int(round(S / 2 + dx * S - size / 2)), int(round(S / 2 - dy * S - size / 2))))
    cv.add(masked(full, 'diamond', S, pad=-2), cx, cy)


def atlas_sheet(out):
    sheet = Image.new('RGB', (2 * 4 * 100, 4 * 100))
    for g, ground in enumerate((DARK, LIGHT)):
        cv = Canvas(400, 400, ground)
        for i, name in enumerate(CELLS):
            x, y = (i % 4) * 100 + 50, (i // 4) * 100 + 50
            rgb = (0.92, 0.80, 0.50) if g == 0 else (0.35, 0.25, 0.10)
            cv.blend(tinted(cell(name), rgb, 1, 64), x + 12, y)
            cv.blend(tinted(cell(name), rgb, 1, 16), x - 34, y)
        sheet.paste(cv.im.convert('RGB'), (g * 400, 0))
    sheet.save(os.path.join(out, 'atlas.png'))


def facet_sheet(out):
    hours = (6, 8, 12, 16, 17.5, 21, 0, 4)
    S, W, H = 90, 150, 150
    fams = ('GLASS', 'FANTASY', 'CELESTIAL')
    sheet = Image.new('RGB', (W * len(hours), H * len(fams) * 2 + 120))
    for g, ground in enumerate((DARK, LIGHT)):
        for r, fam in enumerate(fams):
            for c, h in enumerate(hours):
                cv = Canvas(W, H, ground)
                draw_frame(cv, W / 2, H / 2 + 6, S, fam, bars=False)
                dx, dy, a, moon = sun_spot(h)
                facet(cv, W / 2, H / 2 + 6, S, fam, dx, dy, a, moon)
                ImageDraw.Draw(cv.im).text((4, 2), '%s %05.2fh' % (fam[:4], h), fill=(200, 200, 200) if g == 0 else (40, 40, 40))
                sheet.paste(cv.im.convert('RGB'), (c * W, (g * len(fams) + r) * H))
    # toward the mouse: the light leans to where the pointer is (at its full reach when near)
    for c, ang in enumerate(range(0, 360, 45)):
        cv = Canvas(W, 120, DARK)
        draw_frame(cv, W / 2, 60, 70, 'GLASS', bars=False)
        t = math.radians(ang)
        facet(cv, W / 2, 60, 70, 'GLASS', math.cos(t) * L['facet']['reach'], math.sin(t) * L['facet']['reach'], L['facet']['alpha'], False)
        ImageDraw.Draw(cv.im).text((4, 2), 'mouse %d deg' % ang, fill=(200, 200, 200))
        sheet.paste(cv.im.convert('RGB'), (c * W, H * len(fams) * 2))
    sheet.save(os.path.join(out, 'facet_light.png'))


TRAIL_TINT = {'star': lambda F: F['shine'], 'ember': lambda F: (1.0, 0.55, 0.22), 'frost': lambda F: (0.78, 0.92, 1.0),
              'gem': lambda F: F['accent']}


def trail_at(cv, kind, fam, x_head, y, line_w, t, gem=None):
    """the trail at t seconds: its head moves from the diamond's end of the line (x_head) to the other end, leftward"""
    A = L['trail']
    u = ease(t / A['time'])
    al = A['alpha'] * min(1.0, t / A['fade_in']) * min(1.0, max(0.0, (A['time'] - t) / A['fade_out']))
    if not (0 <= t <= A['time']) or al <= 0: return
    length = int(line_w * A['length'])
    tex = trail_tex(kind).transpose(Image.FLIP_LEFT_RIGHT).resize((length, A['height']), Image.LANCZOS)   # (mirrored: head on the left)
    rgb = TRAIL_TINT[kind](FAMILIES[fam])
    hx = x_head - u * line_w
    head_off = length * (20.0 / 256.0)   # the head sits 20 of 256 from the picture's end
    cv.add(tinted(tex, rgb, al), hx - head_off + length / 2.0, y)
    if gem:
        cv.blend(tinted(cell(gem), rgb, al, 14), hx, y)


def trails_sheet(out):
    kinds = (('star', 'CELESTIAL', None), ('ember', 'FANTASY', None), ('frost', 'GLASS', None), ('gem', 'FANTASY', 'pumpkin'), ('gem', 'GLASS', 'heart'))
    W, H = 330, 70
    moments = (0.08, 0.25, 0.45, 0.62)
    sheet = Image.new('RGB', (W * len(moments) * 2, H * len(kinds)))
    for g, ground in enumerate((DARK, LIGHT)):
        for r, (kind, fam, gem) in enumerate(kinds):
            for c, t in enumerate(moments):
                cv = Canvas(W, H, ground)
                F = FAMILIES[fam]
                # a target frame: its line from the far end star to the diamond on the right (ns.db.ufW is 220)
                d = ImageDraw.Draw(cv.im)
                y = 22; x0, x1 = 20, 270
                d.line([(x0, y), (x1, y)], fill=tuple(int(v * 255 * 0.55) for v in F['ring']), width=1)
                d.rectangle([x0 + 16, 30, x1 - 22, 52], fill=(38, 150, 70))
                draw_frame(cv, 300, 40, 45, fam, mirror=True, bars=False)
                cv.blend(tinted(cell(gem or F['gem'][4:]), F['accent'], 1, 16), x0 - 4, y)
                trail_at(cv, kind, fam, x1, y, x1 - x0, t, gem)
                ImageDraw.Draw(cv.im).text((4, H - 13), '%s %s %.2fs' % (kind, fam[:4], t), fill=(200, 200, 200) if g == 0 else (40, 40, 40))
                sheet.paste(cv.im.convert('RGB'), ((g * len(moments) + c) * W, r * H))
    sheet.save(os.path.join(out, 'trails.png'))


def gem_point(S):
    return min(16, max(11, int(round(S * GEM_POINT))))


def moment(cv, cx, cy, S, fam, kind, t):
    F = FAMILIES[fam]
    g = gem_point(S)
    top = (cx, cy - S / 2.0 - 2)
    if kind == 'drop':
        A = L['drop']
        if t <= A['time']:
            u = ease_out(t / A['time']) ** 1.0
            u = (t / A['time']) ** 2                          # ("IN": falling, faster as it goes)
            y = top[1] - A['fall'] * S * (1 - u)
            al = min(1.0, t / 0.08)
            cv.add(tinted(cell('drop'), F['accent'], 0.6 * al * (1 - u * 0.5), int(g * 1.4)), top[0], y - g * 0.7)
            cv.blend(tinted(cell(F['gem'][4:]), F['accent'], al, g), top[0], y)
        else:
            v = (t - A['time']) / A['flash']
            if v <= 1:
                cv.add(tinted(load('sparkle'), F['shine'], 1 - v, int(g * (1.4 + 0.8 * v))), *top)
    elif kind == 'shatter':
        A = L['shatter']
        v = t / A['time']
        if v <= 1:
            cv.add(tinted(cell(F['gem'][4:]), F['shine'], 1 - v, int(g * (1 + (A['flash'] - 1) * ease_out(v)))), *top)
            for i, (name, ang) in enumerate((('shard1', 135), ('shard2', 90), ('shard3', 45), ('shard1', 200), ('shard2', -20))):
                a = math.radians(ang)
                d = A['reach'] * S * ease_out(v)
                tex = tinted(cell(name), F['ring'], 1 - v, int(g * 0.8)).rotate(A['turn'] * v * (1 if i % 2 else -1), resample=Image.BICUBIC)
                cv.blend(tex, top[0] + math.cos(a) * d, top[1] - math.sin(a) * d)
    elif kind == 'orbit':
        A = L['orbit']
        r = A['radius'] * S
        for i in range(3):
            a = math.radians(i * 120 + 90) - 2 * math.pi * t / A['lap']
            cv.blend(tinted(cell(F['gem'][4:]), F['ring'], A['alpha'], int(g * A['size'])), cx + math.cos(a) * r, cy - math.sin(a) * r)
    elif kind == 'shine':
        A = L['shine']
        size = max(18, S * A['size'])
        points = ((cx, cy - S / 2.0 - 2), (cx, cy + S / 2.0 + 2), (cx - (S / 2.0 + 2), cy))
        one = A['rise'] + A['fall'] + 2 * A['step']
        for i, (px, py) in enumerate(points):
            tt = (t % one) - i * A['step'] if t < one * A['times'] else -1
            if tt < 0 or tt > A['rise'] + A['fall']: continue
            al = tt / A['rise'] if tt < A['rise'] else 1 - (tt - A['rise']) / A['fall']
            cv.add(tinted(load('sparkle'), (0.0, 0.44, 0.87), al, int(size)), px, py)   # (rare loot: the item's blue)


def film(out, kind, fam, length):
    n, W, H = 8, 170, 190
    sheet = Image.new('RGB', (W * n, H * 2 + 16))
    for g, ground in enumerate((DARK, LIGHT)):
        for i in range(n):
            t = length * i / (n - 1.0)
            cv = Canvas(W, H, ground)
            draw_frame(cv, W / 2, H / 2 + 12, 90, fam, bars=False)
            moment(cv, W / 2, H / 2 + 12, 90, fam, kind, t)
            ImageDraw.Draw(cv.im).text((4, 4), '%.2fs' % t, fill=(200, 200, 200) if g == 0 else (40, 40, 40))
            sheet.paste(cv.im.convert('RGB'), (i * W, g * H))
    ImageDraw.Draw(sheet).text((4, H * 2 + 2), '%s on %s, %.2f seconds' % (kind, fam, length), fill=(220, 220, 220))
    sheet.save(os.path.join(out, 'film_%s.png' % kind))


if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else '.'
    os.makedirs(out, exist_ok=True)
    atlas_sheet(out); facet_sheet(out); trails_sheet(out)
    film(out, 'drop', 'FANTASY', L['drop']['time'] + L['drop']['flash'])
    film(out, 'shatter', 'CELESTIAL', L['shatter']['time'])
    film(out, 'orbit', 'GLASS', L['orbit']['lap'] / 3.0)
    S = L['shine']; film(out, 'shine', 'FANTASY', (S['rise'] + S['fall'] + 2 * S['step']) * S['times'])
    print('wrote the previews to', out)
