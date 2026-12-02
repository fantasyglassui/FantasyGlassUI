# Draws Starcut's gems (14.0, ideas 105 and 106): the small ornament on the points of a diamond portrait and at
# the end of its line. 64x64, white with alpha (tinted in the game), into Media/starcut/:
#   a shape per theme family and material:
#     gem_diamond  the classic cut diamond          gem_oval  a smooth oval (a cabochon)
#     gem_star     a four-point star                gem_hex   a hexagon cut
#     gem_tear     a teardrop
#   one for each seasonal theme:
#     gem_heart (Love is in the Air)   gem_faire (Darkmoon Faire: a fairground star)   gem_pumpkin (Hallow's End)
#     gem_snow (Winter Veil)           gem_stein (Brewfest)                            gem_lantern (Lunar Festival)
#     gem_flame (Midsummer)
# Each is a solid shape first (it must read at 12 to 16 pixels), with lighter and darker faces inside it that
# show when it is drawn larger.
#   python3 tools/starcut_gems.py
import os, math
from PIL import Image, ImageDraw, ImageFilter, ImageChops
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MEDIA = os.path.join(ROOT, 'FantasyGlassUI', 'Media', 'starcut')
N, K = 64, 8                             # drawn 8x larger, then scaled down
C = N / 2.0
BODY, LIT, DARK, EDGE = 205, 255, 140, 255   # a face, a lit face, a shaded face, the outline


def P(x, y): return (x * K, y * K)
def PP(pts): return [P(x, y) for x, y in pts]
def new(): return Image.new('L', (N * K, N * K), 0)


def clip(im, shape):                     # keep `im` inside `shape`
    return ImageChops.multiply(im, shape.point(lambda v: 255 if v > 127 else 0))


def outline(shape, w=1.6):               # the shape's own edge, a line `w` wide just inside it
    inner = shape.filter(ImageFilter.MinFilter(int(w * K) | 1))
    return ImageChops.subtract(shape, inner)


def finish(shape, faces, edge=1.6, edge_v=EDGE):
    """shape: the solid outline (L, 0/255). faces: an L picture of the faces' brightness (drawn over BODY)."""
    body = Image.new('L', shape.size, BODY)
    body.paste(faces, (0, 0), faces.point(lambda v: 255 if v > 0 else 0))
    a = clip(body, shape)
    if edge:
        e = outline(shape, edge)
        a.paste(edge_v, (0, 0), e)
    return a


def poly(pts, v=255, im=None):
    im = im or new()
    ImageDraw.Draw(im).polygon(PP(pts), fill=v)
    return im


def diamond():
    t, r, b, l = (C, 3), (C + 25, C), (C, N - 3), (C - 25, C)
    shape = poly([t, r, b, l])
    f = new(); d = ImageDraw.Draw(f)
    d.polygon(PP([t, (C, C), l]), fill=LIT)                  # lit from the top left
    d.polygon(PP([t, r, (C, C)]), fill=BODY)
    d.polygon(PP([l, (C, C), b]), fill=BODY - 25)
    d.polygon(PP([(C, C), r, b]), fill=DARK)
    k = 0.42                                                 # the table: a small diamond in the middle
    d.polygon(PP([(C, C - 29 * k), (C + 25 * k, C), (C, C + 29 * k), (C - 25 * k, C)]), fill=235)
    return finish(shape, f)


def oval():
    shape = new(); d = ImageDraw.Draw(shape)
    d.ellipse([P(C - 20, 4), P(C + 20, N - 4)], fill=255)
    f = new(); d = ImageDraw.Draw(f)
    d.ellipse([P(C - 20, 4), P(C + 20, N - 4)], fill=BODY - 20)
    d.ellipse([P(C - 15, 9), P(C + 6, 36)], fill=LIT)        # a soft light on its upper left
    d.ellipse([P(C - 9, 15), P(C + 12, 44)], fill=BODY - 20)
    d.ellipse([P(C + 3, 38), P(C + 12, 50)], fill=BODY + 20) # and a small one thrown back from below
    f = f.filter(ImageFilter.GaussianBlur(1.6 * K))
    return finish(shape, f, 2.0)


def star():
    R, w = 29, 8.5                                           # reach of a point, and half the waist between two
    pts = []
    for i in range(4):
        a = math.radians(i * 90 - 90)
        pts.append((C + R * math.cos(a), C + R * math.sin(a)))
        a2 = math.radians(i * 90 - 45)
        pts.append((C + w * math.cos(a2), C + w * math.sin(a2)))
    shape = poly(pts)
    f = new(); d = ImageDraw.Draw(f)
    for i in range(8):                                       # each point: one face lit, one shaded
        v = (LIT, BODY, DARK + 20, BODY - 30, DARK, BODY - 30, BODY, LIT)[i]
        d.polygon(PP([(C, C), pts[i], pts[(i + 1) % 8]]), fill=v)
    return finish(shape, f, 1.2)


def hexagon():
    pts = [(C, 3), (C + 22, 16), (C + 22, N - 16), (C, N - 3), (C - 22, N - 16), (C - 22, 16)]
    shape = poly(pts)
    inner = [(C + (x - C) * 0.52, C + (y - C) * 0.52) for x, y in pts]
    f = new(); d = ImageDraw.Draw(f)
    vals = (BODY, DARK + 15, DARK, BODY - 30, BODY + 15, LIT)   # the six bevels, clockwise from the top right
    for i in range(6):
        j = (i + 1) % 6
        d.polygon(PP([pts[i], pts[j], inner[j], inner[i]]), fill=vals[i])
    d.polygon(PP(inner), fill=238)                           # the table
    return finish(shape, f)


def tear():
    shape = new(); d = ImageDraw.Draw(shape)
    cy, r = 41, 19
    d.ellipse([P(C - r, cy - r), P(C + r, cy + r)], fill=255)
    pts = [(C, 3)]
    for t in range(0, 11):                                   # the sides curve in to the point
        u = t / 10.0
        pts.append((C + r * 0.98 * (u ** 1.25), 3 + (cy - 4 - 3) * u))
    for t in range(10, -1, -1):
        u = t / 10.0
        pts.append((C - r * 0.98 * (u ** 1.25), 3 + (cy - 4 - 3) * u))
    d.polygon(PP(pts), fill=255)
    f = new(); d = ImageDraw.Draw(f)
    d.rectangle([P(0, 0), P(N, N)], fill=BODY - 20)
    d.ellipse([P(C - 14, 27), P(C + 2, 47)], fill=LIT)
    d.ellipse([P(C - 9, 31), P(C + 8, 53)], fill=BODY - 20)
    d.polygon(PP([(C, 6), (C - 6, 28), (C - 1, 28)]), fill=LIT - 10)
    f = f.filter(ImageFilter.GaussianBlur(1.4 * K))
    return finish(shape, f, 2.0)


def heart():
    shape = new(); d = ImageDraw.Draw(shape)
    r = 14.5
    d.ellipse([P(C - 2 * r + 1.5, 7), P(C + 1.5, 7 + 2 * r)], fill=255)
    d.ellipse([P(C - 1.5, 7), P(C + 2 * r - 1.5, 7 + 2 * r)], fill=255)
    d.polygon(PP([(C - 2 * r + 2.6, 28), (C, N - 4), (C + 2 * r - 2.6, 28), (C, 18)]), fill=255)
    f = new(); d = ImageDraw.Draw(f)
    d.rectangle([P(0, 0), P(N, N)], fill=BODY - 15)
    d.ellipse([P(C + 2, 26), P(C + 34, 66)], fill=DARK + 25)                # shaded toward the lower right
    d.ellipse([P(C - 22, 11), P(C - 8, 24)], fill=LIT)      # a light on the left lobe
    f = f.filter(ImageFilter.GaussianBlur(2.2 * K))
    return finish(shape, f, 2.0)


def faire():                             # a fairground star: five points, each half lit and half shaded
    R, w = 30, 13
    cy = C + 2
    pts = []
    for i in range(5):
        a = math.radians(i * 72 - 90)
        pts.append((C + R * math.cos(a), cy + R * math.sin(a)))
        a2 = math.radians(i * 72 - 54)
        pts.append((C + w * math.cos(a2), cy + w * math.sin(a2)))
    shape = poly(pts)
    f = new(); d = ImageDraw.Draw(f)
    for i in range(10):
        d.polygon(PP([(C, cy), pts[i], pts[(i + 1) % 10]]), fill=(LIT if i % 2 else DARK + 10))
    d.ellipse([P(C - 4.5, cy - 4.5), P(C + 4.5, cy + 4.5)], fill=LIT)   # the stud in its middle
    return finish(shape, f, 1.2)


def pumpkin():
    shape = new(); d = ImageDraw.Draw(shape)
    cy = 37
    for dx, rx in ((-13, 13), (13, 13), (0, 14)):            # three lobes
        d.ellipse([P(C + dx - rx, cy - 20), P(C + dx + rx, cy + 20)], fill=255)
    d.polygon(PP([(C - 3, 19), (C - 1.5, 6), (C + 8, 4), (C + 9, 8.5), (C + 3.5, 9.5), (C + 3.5, 19)]), fill=255)   # the stem
    f = new(); d = ImageDraw.Draw(f)
    d.rectangle([P(0, 0), P(N, N)], fill=BODY)
    d.ellipse([P(C - 26, cy - 20), P(C - 2, cy + 20)], fill=BODY + 30)
    d.ellipse([P(C - 12, cy - 21), P(C + 12, cy + 21)], fill=LIT)          # the middle lobe stands forward
    d.rectangle([P(0, 0), P(N, 17)], fill=BODY - 40)                         # the stem a little darker
    for x in (C - 12.5, C + 12.5):                                           # the grooves between the lobes
        d.arc([P(x - 7, cy - 21), P(x + 7, cy + 21)], 90 if x < C else 270, 270 if x < C else 90, fill=DARK - 50, width=int(2.0 * K))
    return finish(shape, f, 1.6)


def snow():
    im = new(); d = ImageDraw.Draw(im)
    R = 28
    for i in range(6):
        a = math.radians(i * 60 - 90)
        ux, uy = math.cos(a), math.sin(a)
        d.line([P(C, C), P(C + R * ux, C + R * uy)], fill=255, width=int(4.6 * K))
        d.ellipse([P(C + R * ux - 2.3, C + R * uy - 2.3), P(C + R * ux + 2.3, C + R * uy + 2.3)], fill=255)
        for side in (-1, 1):                                 # two barbs on each arm
            b = a + side * math.radians(52)
            for at, ln in ((0.58, 9.5),):
                x0, y0 = C + R * at * ux, C + R * at * uy
                d.line([P(x0, y0), P(x0 + ln * math.cos(b), y0 + ln * math.sin(b))], fill=255, width=int(4.0 * K))
    hexp = [(C + 8.5 * math.cos(math.radians(i * 60)), C + 8.5 * math.sin(math.radians(i * 60))) for i in range(6)]
    d.polygon(PP(hexp), fill=255)                            # a small hexagon at its heart
    return im


def stein():
    shape = new(); d = ImageDraw.Draw(shape)
    L, Rt, T, B = 11, 41, 17, 58
    d.rounded_rectangle([P(L, T), P(Rt, B)], radius=3 * K, fill=255)                      # the mug
    d.ellipse([P(Rt - 9, 23), P(Rt + 15, 51)], fill=255)                                   # its handle
    for cx, cy, r in ((16, 14, 7.5), (26, 11, 9), (36, 14, 7.5), (42, 18, 4.5), (12, 21, 4)):   # the foam
        d.ellipse([P(cx - r, cy - r), P(cx + r, cy + r)], fill=255)
    hole = new(); dh = ImageDraw.Draw(hole)
    dh.ellipse([P(Rt + 0.5, 29.5), P(Rt + 8.5, 44.5)], fill=255)                           # the handle's opening
    shape = ImageChops.subtract(shape, hole)
    f = new(); d = ImageDraw.Draw(f)
    d.rectangle([P(0, 0), P(N, N)], fill=BODY - 25)
    d.rectangle([P(0, 0), P(N, 23.5)], fill=LIT)                                           # foam: the brightest
    d.ellipse([P(8, 18), P(17, 28)], fill=LIT)                                             # (a drip of it down the side)
    for x in (19, 26.5, 34):                                                               # the staves of the mug
        d.line([P(x, 27), P(x, 55)], fill=DARK - 30, width=int(1.6 * K))
    d.rectangle([P(L, 50), P(Rt, 53)], fill=BODY + 30)                                     # a band at its foot
    return finish(shape, f, 1.6)


def lantern():
    shape = new(); d = ImageDraw.Draw(shape)
    cy = 31
    d.ellipse([P(C - 22, cy - 17), P(C + 22, cy + 17)], fill=255)                          # the paper globe
    d.rounded_rectangle([P(C - 10, 7), P(C + 10, 15)], radius=1.5 * K, fill=255)           # its cap
    d.rounded_rectangle([P(C - 10, 47), P(C + 10, 54)], radius=1.5 * K, fill=255)          # and foot
    d.line([P(C, 1.5), P(C, 8)], fill=255, width=int(3.2 * K))                             # the cord it hangs by
    d.polygon(PP([(C - 3.2, 53), (C + 3.2, 53), (C + 1.8, 63), (C - 1.8, 63)]), fill=255)  # the tassel
    f = new(); d = ImageDraw.Draw(f)
    d.rectangle([P(0, 0), P(N, N)], fill=BODY - 45)                                        # cap, foot, tassel: darker
    d.ellipse([P(C - 22, cy - 17), P(C + 22, cy + 17)], fill=BODY + 5)
    d.ellipse([P(C - 12, cy - 12), P(C + 12, cy + 12)], fill=LIT)                          # the light inside
    f = f.filter(ImageFilter.GaussianBlur(1.2 * K))
    d = ImageDraw.Draw(f)
    for rx in (7.5, 15.5):                                                                 # the ribs of the globe
        d.ellipse([P(C - rx, cy - 17), P(C + rx, cy + 17)], outline=DARK - 30, width=int(1.3 * K))
    return finish(shape, f, 1.6)


def spline(pts, steps=12):               # a smooth closed curve through the points (one given twice is a sharp corner)
    out, n = [], len(pts)
    for i in range(n):
        p0, p1, p2, p3 = pts[(i - 1) % n], pts[i], pts[(i + 1) % n], pts[(i + 2) % n]
        for s in range(steps):
            t = s / float(steps)
            out.append(tuple(0.5 * ((2 * p1[k]) + (-p0[k] + p2[k]) * t + (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * t * t
                                    + (-p0[k] + 3 * p1[k] - 3 * p2[k] + p3[k]) * t ** 3) for k in (0, 1)))
    return out


def flame():
    body = [(35, 2), (35, 2), (40, 13), (47, 25), (51, 37), (50, 48), (43, 57), (32, 61), (21, 57), (14, 49), (12, 39),
            (14, 29), (16, 19), (16, 19), (21, 27), (25, 30), (29, 21), (32, 11)]      # the tip, round the foot, a small tongue on the left
    heart = [(34, 28), (34, 28), (40, 39), (41, 49), (37, 56), (31, 58), (25, 55), (23, 48), (26, 40), (30, 34)]
    shape = poly(spline(body))
    f = new(); d = ImageDraw.Draw(f)
    d.rectangle([P(0, 0), P(N, N)], fill=BODY - 35)
    d.polygon(PP(spline(heart)), fill=LIT)                   # the bright heart of the flame
    f = f.filter(ImageFilter.GaussianBlur(0.8 * K))
    return finish(shape, f, 1.4)


GEMS = (('gem_diamond', diamond), ('gem_oval', oval), ('gem_star', star), ('gem_hex', hexagon), ('gem_tear', tear),
        ('gem_heart', heart), ('gem_faire', faire), ('gem_pumpkin', pumpkin), ('gem_snow', snow), ('gem_stein', stein),
        ('gem_lantern', lantern), ('gem_flame', flame))


def render(fn):
    a = fn().filter(ImageFilter.GaussianBlur(0.35 * K)).resize((N, N), Image.LANCZOS)
    out = Image.new('RGBA', (N, N), (255, 255, 255, 0)); out.putalpha(a)
    return out


if __name__ == '__main__':
    for name, fn in GEMS:
        render(fn).save(os.path.join(MEDIA, name + '.tga'))
        print('wrote', name)
