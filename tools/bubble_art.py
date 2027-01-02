# Draws the chat bubbles' own art (14.0, bubble ideas 54-59, 67, 70, 71, 91, 116) into Media/bubble/, white with
# alpha (tinted in the game), 32-bit uncompressed .tga, power-of-two sizes:
#   scroll, scroll_fill   Fantasy: a rolled end of a scroll (top cap, a body that stretches, bottom cap), its lines and its shape
#   starry                Celestial: a strip of small stars for the pane's edges (tiled along them, 1:1)
#   frost                 Glass: frost inside the rounded pane's rim, brighter along the top (nine slices, 8 px margins)
#   think, think_edge     three dots in place of the tail (an emote)
#   heart, crest          a friend's and a guildmate's mark on the name tab
#   emotes                eight small pictures: wave, laugh, cheer, dance, cry, love, sleep, angry (32 px cells)
#   season                seven holiday marks: love, darkmoon, hallow, winterveil, brewfest, lunar, midsummer (32 px cells)
#   boss                  a barbed corner for a boss's line (top-left; the others are mirrored)
#   shadow                a soft shadow in the pane's shape (nine slices, 20 px margins)
#   python3 tools/bubble_art.py                 writes the art
#   python3 tools/bubble_art.py --preview DIR   also writes preview PNGs (dark and light ground, real size and enlarged) to DIR
import os, sys, math
from PIL import Image, ImageDraw, ImageFilter, ImageChops
import sys as _sys, os as _os  # (17.0) the art ships as .blp: draw from the original .tga (tools/art_blp.py open_source)
_sys.path.insert(0, _os.path.join(_os.path.dirname(_os.path.abspath(__file__))))
from art_blp import open_source as _art_open  # noqa: E402
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MEDIA = os.path.join(ROOT, 'FantasyGlassUI', 'Media')
OUT = os.path.join(MEDIA, 'bubble')
K = 8                                    # drawn 8x larger, then scaled down

def canvas(w, h):
    im = Image.new('L', (w * K, h * K), 0)
    return im, ImageDraw.Draw(im)
def P(x, y): return (x * K, y * K)
def box(x0, y0, x1, y1): return [P(x0, y0), P(x1, y1)]
def W(w): return max(1, int(round(w * K)))
def shrink(im, soft=0.2):
    w, h = im.size[0] // K, im.size[1] // K
    return im.filter(ImageFilter.GaussianBlur(K * soft)).resize((w, h), Image.LANCZOS)
def save(name, alpha):
    img = Image.new('RGBA', alpha.size, (255, 255, 255, 0)); img.putalpha(alpha)
    img.save(os.path.join(OUT, name + '.tga'))
    print('wrote', name, alpha.size)
def line(d, pts, v, w):
    d.line([P(*p) for p in pts], fill=v, width=W(w), joint='curve')
    r = w / 2.0
    for x, y in (pts[0], pts[-1]): d.ellipse(box(x - r, y - r, x + r, y + r), fill=v)
def disc(d, x, y, r, v=255): d.ellipse(box(x - r, y - r, x + r, y + r), fill=v)
def ring(d, x, y, r, v, w): d.ellipse(box(x - r, y - r, x + r, y + r), outline=v, width=W(w))
def heart_pts(cx, cy, s):
    pts = []
    for i in range(120):
        t = 2 * math.pi * i / 120
        x = 16 * math.sin(t) ** 3
        y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        pts.append(P(cx + x * s / 16.0, cy - y * s / 16.0))
    return pts
def star_pts(cx, cy, r, r2, n=4, rot=-90):
    pts = []
    for i in range(n * 2):
        a = math.radians(rot + i * 180.0 / n)
        rr = r if i % 2 == 0 else r2
        pts.append(P(cx + rr * math.cos(a), cy + rr * math.sin(a)))
    return pts

# --- Fantasy: the rolled end of a scroll, 16 x 64 (shown 9 px wide: 8 px caps, the body stretched between) ----------
def scroll():
    fill, d = canvas(16, 64)
    d.rounded_rectangle(box(2.5, 5, 13.5, 59), radius=W(2), fill=255)            # the roll
    for y0 in (1, 53):                                                           # a wider turned knob at each end
        d.rounded_rectangle(box(0.5, y0, 15.5, y0 + 10), radius=W(4.2), fill=255)
    edge = ImageChops.subtract(fill, fill.filter(ImageFilter.MinFilter(2 * W(1.6) + 1)))   # its outline
    art, d = canvas(16, 64)
    for i in range(24):                                                          # round: light left of the middle, dark at the sides
        x = 2.5 + 11.0 * i / 24
        v = int(40 + 150 * max(0.0, math.cos((x - 6.6) / 5.5 * math.pi / 2)) ** 1.5)
        d.rectangle(box(x, 1, x + 11.0 / 24 + 0.05, 63), fill=v)
    art = ImageChops.multiply(art, fill)
    for y0 in (11.6, 51.2): d.rectangle(box(2.5, y0, 13.5, y0 + 1.2), fill=230)  # where each knob meets the roll
    art = ImageChops.lighter(ImageChops.multiply(art, fill), edge)
    return shrink(art), shrink(fill, 0.1)

# --- Celestial: small stars along an edge, 128 x 8, drawn 1:1 and tiled ----------------------------------------------
def starry():
    im, d = canvas(128, 8)
    stars = [(6, 3.5), (31, 3.0), (52, 2.5), (83, 3.5), (109, 3.0)]            # four-point stars: x, half size
    for x, r in stars:
        d.polygon(star_pts(x, 4, r, r * 0.26), fill=255)
        disc(d, x, 4, r * 0.34, 255)
    for x, y, r, v in [(15, 3, 0.7, 200), (21, 5.4, 0.5, 150), (40, 4.6, 0.8, 220), (45, 2.4, 0.5, 140), (62, 4, 0.7, 190), (69, 5.6, 0.5, 150),
                       (74, 2.6, 0.6, 170), (94, 4.8, 0.8, 220), (100, 2.6, 0.5, 140), (118, 4.2, 0.7, 200), (124, 2.4, 0.5, 150)]:
        disc(d, x, y, r, v)                                                      # and specks between them
    return shrink(im, 0.12)

# --- Glass: frost inside the rounded rim, from round.tga's own shape ------------------------------------------------
def frost():
    shape = _art_open(os.path.join(MEDIA, 'round.tga')).convert('RGBA').split()[3]
    S = 8
    big = Image.new('L', (48 * S, 48 * S), 0)
    big.paste(shape.resize((32 * S, 32 * S), Image.LANCZOS), (8 * S, 8 * S))
    near = big.filter(ImageFilter.GaussianBlur(S * 2.6))                         # (dim near the shape's edge, full inside)
    out = Image.new('L', big.size, 0)
    px, src, nr = out.load(), big.load(), near.load()
    for y in range(8 * S, 40 * S):
        ty = (y - 8 * S) / float(S)
        top = 1.0 if ty < 5 else (0.5 if ty > 8 else 1.0 - (ty - 5) / 6.0)       # brighter along the top
        for x in range(8 * S, 40 * S):
            if src[x, y] == 0: continue
            rim = max(0.0, 1 - nr[x, y] / 255.0) * 2.0                           # strongest at the rim, gone 7 px in
            px[x, y] = int(255 * min(1.0, rim ** 1.3 * top) * src[x, y] / 255.0)
    return out.crop((8 * S, 8 * S, 40 * S, 40 * S)).resize((32, 32), Image.LANCZOS)

# --- three dots in place of the tail: the pane's color, and their rims ----------------------------------------------
def think():
    fill, d = canvas(32, 32)
    for x, y, r in ((17, 7.5, 6.5), (12.5, 19.5, 4.4), (9, 28, 2.8)):
        disc(d, x, y, r)
    edge = ImageChops.subtract(fill, fill.filter(ImageFilter.MinFilter(2 * W(1.7) + 1)))
    return shrink(fill, 0.15), shrink(edge, 0.15)

# --- a friend's heart and a guildmate's crest -----------------------------------------------------------------------
def heart():
    im, d = canvas(32, 32)
    d.polygon(heart_pts(16, 15.5, 13.5), fill=255)
    d.ellipse(box(8.5, 8, 13, 12.5), fill=150)                                   # a small light on it
    return shrink(im)
def crest_shape(d, cx, top, w, h, v=255):
    pts = [(cx - w, top), (cx + w, top), (cx + w, top + h * 0.5)]
    for i in range(1, 12): pts.append((cx + w * math.cos(math.radians(i * 7.5)), top + h * 0.5 + h * 0.5 * math.sin(math.radians(i * 7.5)) ** 1.25))
    pts.append((cx, top + h))
    for i in range(11, 0, -1): pts.append((cx - w * math.cos(math.radians(i * 7.5)), top + h * 0.5 + h * 0.5 * math.sin(math.radians(i * 7.5)) ** 1.25))
    pts.append((cx - w, top + h * 0.5))
    d.polygon([P(*p) for p in pts], fill=v)
def crest():
    im, d = canvas(32, 32)
    crest_shape(d, 16, 3, 11.5, 27)
    crest_shape(d, 16, 6, 8.5, 21, 0)                                            # a shield: its rim,
    d.rectangle(box(14.4, 6, 17.6, 26), fill=255)                                # a pale down it
    d.rectangle(box(7.5, 11.5, 24.5, 14.7), fill=255)                            # and a bar across
    mask, m = canvas(32, 32); crest_shape(m, 16, 3, 11.5, 27)
    return shrink(ImageChops.multiply(im, mask))

# --- eight emotes, 32 px cells in one row ---------------------------------------------------------------------------
def face(d, ox):
    disc(d, ox + 16, 16, 13.5); disc(d, ox + 16, 16, 10.9, 0)
def e_wave(d, ox):
    d.rounded_rectangle(box(ox + 10, 13, ox + 23, 29), radius=W(4), fill=255)              # the palm
    for i, (x, top) in enumerate(((11.6, 6), (14.9, 3.5), (18.2, 4), (21.4, 6.5))):        # four fingers
        d.rounded_rectangle(box(ox + x - 1.45, top, ox + x + 1.45, 18), radius=W(1.4), fill=255)
    line(d, [(ox + 11, 22), (ox + 5.5, 16.5)], 255, 3.0)                                   # the thumb
    d.arc(box(ox + 22, 1, ox + 31, 10), 285, 20, fill=210, width=W(1.5))                   # it moves
    d.arc(box(ox + 1, 21, ox + 9, 30), 110, 200, fill=210, width=W(1.5))
def e_laugh(d, ox):
    face(d, ox)
    d.arc(box(ox + 8.5, 10, ox + 14.5, 16), 180, 360, fill=255, width=W(1.9))              # eyes shut with laughing
    d.arc(box(ox + 17.5, 10, ox + 23.5, 16), 180, 360, fill=255, width=W(1.9))
    d.pieslice(box(ox + 9.5, 10.5, ox + 22.5, 23.5), 0, 180, fill=255)                     # a wide open mouth
def e_cheer(d, ox):
    d.polygon(star_pts(ox + 16, 17, 10.5, 4.4, 5), fill=255)                               # a star thrown up
    for a in (-90, -38, -142, 15, 165):
        r1, r2 = 12.5, 15.5
        ca, sa = math.cos(math.radians(a)), math.sin(math.radians(a))
        line(d, [(ox + 16 + r1 * ca, 17 + r1 * sa), (ox + 16 + r2 * ca, 17 + r2 * sa)], 220, 1.7)
def e_dance(d, ox):
    d.ellipse(box(ox + 5, 20.5, ox + 13.5, 27.5), fill=255); d.ellipse(box(ox + 18, 17.5, ox + 26.5, 24.5), fill=255)   # two notes
    d.rectangle(box(ox + 11.3, 7, ox + 13.5, 24), fill=255); d.rectangle(box(ox + 24.3, 4, ox + 26.5, 21), fill=255)
    d.polygon([P(ox + 11.3, 5.5), P(ox + 26.5, 2.5), P(ox + 26.5, 8), P(ox + 11.3, 11)], fill=255)                       # their beam
def e_cry(d, ox):
    face(d, ox)
    disc(d, ox + 11.5, 13, 1.8); disc(d, ox + 20.5, 13, 1.8)
    d.arc(box(ox + 10.5, 19, ox + 21.5, 28), 200, 340, fill=255, width=W(1.9))             # a mouth turned down
    d.polygon([P(ox + 22.5, 16.5), P(ox + 25.4, 22), P(ox + 19.6, 22)], fill=255); disc(d, ox + 22.5, 22.3, 2.9)       # a tear
def e_love(d, ox):
    d.polygon(heart_pts(ox + 13, 17.5, 10.5), fill=255)
    d.polygon(heart_pts(ox + 24.5, 8.5, 5), fill=215)                                      # and a little one
def e_sleep(d, ox):
    def Z(x, y, s, v, w): line(d, [(ox + x, y), (ox + x + s, y), (ox + x, y + s), (ox + x + s, y + s)], v, w)
    Z(4, 15, 12, 255, 2.8); Z(18.5, 7, 8, 235, 2.2); Z(25, 1.5, 4.5, 200, 1.6)
def e_angry(d, ox):
    face(d, ox)
    line(d, [(ox + 8.5, 10.5), (ox + 14, 13.5)], 255, 2.0); line(d, [(ox + 23.5, 10.5), (ox + 18, 13.5)], 255, 2.0)     # brows drawn down
    disc(d, ox + 12, 15.8, 1.6); disc(d, ox + 20, 15.8, 1.6)
    line(d, [(ox + 11.5, 22.5), (ox + 20.5, 22.5)], 255, 2.0)
EMOTES = (e_wave, e_laugh, e_cheer, e_dance, e_cry, e_love, e_sleep, e_angry)
def emotes():
    im, d = canvas(256, 32)
    for i, fn in enumerate(EMOTES): fn(d, i * 32)
    return shrink(im, 0.15)

# --- seven holiday marks, 32 px cells in one row --------------------------------------------------------------------
def s_love(d, ox):
    d.polygon(heart_pts(ox + 13.5, 18, 11.5), fill=255)
    d.polygon(heart_pts(ox + 24.5, 8, 6), fill=255)                                        # two hearts
def s_darkmoon(d, ox):
    disc(d, ox + 15, 16, 12); disc(d, ox + 20.5, 12.5, 10.5, 0)                            # a dark moon's crescent
    d.polygon(star_pts(ox + 23, 12.5, 6, 1.7), fill=255)                                   # and the faire's light
def s_hallow(d, ox):
    for cx, w in ((9.5, 6.2), (22.5, 6.2), (16, 7.2)): d.ellipse(box(ox + cx - w, 9, ox + cx + w, 29), fill=255)       # a pumpkin's ribs
    d.polygon([P(ox + 14.5, 9.5), P(ox + 15.5, 3.5), P(ox + 20, 2.5), P(ox + 18, 9.5)], fill=255)                        # its stalk
    d.polygon([P(ox + 8.5, 15.5), P(ox + 13.5, 15.5), P(ox + 11, 19.5)], fill=0); d.polygon([P(ox + 18.5, 15.5), P(ox + 23.5, 15.5), P(ox + 21, 19.5)], fill=0)
    d.polygon([P(ox + 8, 21.5), P(ox + 11.5, 23), P(ox + 14, 21.5), P(ox + 16, 23), P(ox + 18, 21.5), P(ox + 20.5, 23), P(ox + 24, 21.5), P(ox + 20, 26.5), P(ox + 12, 26.5)], fill=0)
def s_winter(d, ox):
    cx, cy = ox + 16, 16
    for k in range(6):                                                                     # a snowflake: six arms, each forked
        a = math.radians(k * 60 - 90); ca, sa = math.cos(a), math.sin(a)
        line(d, [(cx, cy), (cx + 13.5 * ca, cy + 13.5 * sa)], 255, 2.1)
        for side in (-1, 1):
            b = a + side * math.radians(55)
            bx, by = cx + 8 * ca, cy + 8 * sa
            line(d, [(bx, by), (bx + 4.6 * math.cos(b), by + 4.6 * math.sin(b))], 255, 1.8)
    disc(d, cx, cy, 2.6)
def s_brew(d, ox):
    d.rounded_rectangle(box(ox + 5, 10, ox + 21, 29), radius=W(2), fill=255)               # a mug
    d.rounded_rectangle(box(ox + 19, 13.5, ox + 28, 25.5), radius=W(4), outline=255, width=W(2.6))
    for cx, cy, r in ((8, 9, 4), (13, 7, 4.6), (18.5, 9, 4)): disc(d, ox + cx, cy, r)                                   # its foam
    for x in (9.5, 13, 16.5): d.rectangle(box(ox + x - 0.8, 15, ox + x + 0.8, 26), fill=110)
def s_lunar(d, ox):
    d.ellipse(box(ox + 5.5, 8, ox + 26.5, 25), fill=255)                                   # a paper lantern
    d.rectangle(box(ox + 11, 5, ox + 21, 8.6), fill=255); d.rectangle(box(ox + 11, 24.4, ox + 21, 27.5), fill=255)
    for x in (11.5, 16, 20.5): d.arc(box(ox + x - 5, 8, ox + x + 5, 25), 0, 360, fill=120, width=W(0.9))
    line(d, [(ox + 16, 1.5), (ox + 16, 5)], 255, 1.4); line(d, [(ox + 16, 27.5), (ox + 16, 31)], 230, 1.6)
def s_midsummer(d, ox):
    pts = [(16, 2), (20, 9), (24.5, 12.5), (26, 19), (24, 25), (19, 29.5), (13, 29.5), (8, 25), (6, 19), (8.5, 13), (11, 15.5), (12.5, 9)]
    d.polygon([P(ox + x, y) for x, y in pts], fill=255)                                    # a bonfire's flame
    d.polygon([P(ox + 16, 15), P(ox + 19.5, 21), P(ox + 19, 25.5), P(ox + 16, 27.5), P(ox + 13, 25.5), P(ox + 12.5, 21)], fill=110)
SEASONS = (s_love, s_darkmoon, s_hallow, s_winter, s_brew, s_lunar, s_midsummer)
def season():
    im, d = canvas(256, 32)
    for i, fn in enumerate(SEASONS): fn(d, i * 32)
    return shrink(im, 0.15)

# --- a boss's line: a barbed corner (top-left), 64 x 64 -------------------------------------------------------------
def boss():
    im, d = canvas(64, 64)
    d.polygon([P(10, 10), P(62, 10), P(50, 17), P(17, 17), P(17, 50), P(10, 62)], fill=255)   # a heavy bracket, drawn to points
    d.polygon([P(0, 0), P(24, 12), P(12, 24)], fill=255)                                    # a blade out of the corner
    d.polygon([P(17, 17), P(30, 21), P(21, 30)], fill=255)                                  # its foot inside
    d.polygon([P(34, 17), P(38, 26), P(42, 17)], fill=255)                                  # one barb on each arm
    d.polygon([P(17, 34), P(26, 38), P(17, 42)], fill=255)
    return shrink(im, 0.2)

# --- a soft shadow in the pane's shape, 64 x 64, nine slices with 20 px margins --------------------------------------
def shadow():
    im = Image.new('L', (64 * 4, 64 * 4), 0); d = ImageDraw.Draw(im)
    d.rounded_rectangle([14 * 4, 14 * 4, 50 * 4, 50 * 4], radius=7 * 4, fill=255)
    return im.filter(ImageFilter.GaussianBlur(4 * 4.2)).resize((64, 64), Image.LANCZOS)

def build():
    os.makedirs(OUT, exist_ok=True)
    art, fill = scroll(); save('scroll', art); save('scroll_fill', fill)
    save('starry', starry()); save('frost', frost())
    fill, edge = think(); save('think', fill); save('think_edge', edge)
    save('heart', heart()); save('crest', crest()); save('emotes', emotes()); save('season', season())
    save('boss', boss()); save('shadow', shadow())

# --- previews: every piece at the size the game shows it and enlarged, on dark and light ground ----------------------
def tint(alpha, rgb, a=1.0):
    img = Image.new('RGBA', alpha.size, tuple(rgb) + (0,)); img.putalpha(alpha.point(lambda v: int(v * a)))
    return img
def A(name): return _art_open(os.path.join(OUT, name + '.tga')).convert('RGBA').split()[3]
def sliced(alpha, w, h, m):
    sw, sh = alpha.size
    out = Image.new('L', (w, h), 0)
    xs, ys = [(0, m, 0, m), (m, sw - m, m, w - m), (sw - m, sw, w - m, w)], [(0, m, 0, m), (m, sh - m, m, h - m), (sh - m, sh, h - m, h)]
    for sx0, sx1, dx0, dx1 in xs:
        for sy0, sy1, dy0, dy1 in ys:
            if dx1 > dx0 and dy1 > dy0: out.paste(alpha.crop((sx0, sy0, sx1, sy1)).resize((dx1 - dx0, dy1 - dy0), Image.BILINEAR), (dx0, dy0))
    return out
def put(dst, alpha, xy, rgb, a=1.0, size=None, add=False):
    if size: alpha = alpha.resize(size, Image.LANCZOS)
    layer = Image.new('RGBA', dst.size, (0, 0, 0, 0)); layer.paste(tint(alpha, rgb, a), (int(xy[0]), int(xy[1])))
    if add:
        r, g, b, al = layer.split()
        glow = Image.merge('RGB', [ImageChops.multiply(c, al) for c in (r, g, b)])
        dst.paste(ImageChops.add(dst.convert('RGB'), glow))
    else:
        dst.alpha_composite(layer)
def rect(dst, x0, y0, x1, y1, rgb, a=1.0):
    layer = Image.new('RGBA', dst.size, (0, 0, 0, 0)); ImageDraw.Draw(layer).rectangle([x0, y0, x1 - 1, y1 - 1], fill=tuple(rgb) + (int(255 * a),))
    dst.alpha_composite(layer)
def frame(dst, x0, y0, x1, y1, rgb, a=1.0):
    rect(dst, x0, y0, x1, y0 + 1, rgb, a); rect(dst, x0, y1 - 1, x1, y1, rgb, a); rect(dst, x0, y0, x0 + 1, y1, rgb, a); rect(dst, x1 - 1, y0, x1, y1, rgb, a)

LOOKS = {   # window, border, accent, text: about what a theme of each family has
    'glass':     ((16, 22, 34), (120, 150, 190), (90, 200, 255), (235, 240, 250)),
    'fantasy':   ((36, 26, 18), (176, 141, 87), (230, 180, 80), (240, 228, 205)),
    'celestial': ((10, 12, 30), (150, 160, 220), (200, 180, 255), (232, 232, 250)),
}
def bubble(dst, x, y, w, h, family, kind='say', mark=None, emote=None):
    win, border, accent, text = LOOKS[family]
    chan = {'yell': (255, 64, 64), 'emote': (255, 128, 64), 'boss': (255, 64, 64)}.get(kind)
    rim = chan or border
    acc = chan or accent
    tail_a, tail_e, rnd, rnd_e = [_art_open(os.path.join(MEDIA, n + '.tga')).convert('RGBA').split()[3] for n in ('tail', 'tail_edge', 'round', 'round_edge')]
    shade = tuple(int(c * 0.28) for c in accent)
    put(dst, sliced(A('shadow'), w + 24, h + 24, 20), (x - 12, y - 8), shade, 0.6)                          # the shadow in the theme's color
    if family == 'glass':
        put(dst, sliced(rnd, w, h, 8), (x, y), win, 0.92); put(dst, sliced(rnd_e, w, h, 8), (x, y), rim)
        put(dst, sliced(A('frost'), w, h, 8), (x, y), (255, 255, 255), 0.22)
        rect(dst, x + 6, y + 7, x + 8, y + h - 7, acc, 0.95)
    else:
        rect(dst, x, y, x + w, y + h, win, 0.97)
        frame(dst, x - 1, y - 1, x + w + 1, y + h + 1, (0, 0, 0), 0.9); frame(dst, x, y, x + w, y + h, rim)
    if family == 'fantasy':
        art, fill = A('scroll'), A('scroll_fill')
        for side in (0, 1):
            a2, f2 = (art, fill) if side == 0 else (art.transpose(Image.FLIP_LEFT_RIGHT), fill.transpose(Image.FLIP_LEFT_RIGHT))
            rx = x - 8 if side == 0 else x + w - 1
            for src, col, al in ((f2, win, 1.0), (a2, rim, 1.0)):
                put(dst, src.crop((0, 0, 16, 16)).resize((9, 8), Image.LANCZOS), (rx, y - 3), col, al)
                put(dst, src.crop((0, 16, 16, 48)).resize((9, h + 6 - 16), Image.LANCZOS), (rx, y + 5), col, al)
                put(dst, src.crop((0, 48, 16, 64)).resize((9, 8), Image.LANCZOS), (rx, y + h - 5), col, al)
    if family == 'celestial':
        strip = A('starry')
        row = Image.new('L', (w - 4, 8), 0)
        for i in range(0, w, 128): row.paste(strip, (i, 0))
        put(dst, row, (x + 2, y - 4), accent, 0.9, add=True)
        put(dst, row.transpose(Image.ROTATE_180), (x + 2, y + h - 4), accent, 0.9, add=True)
    if kind == 'boss':
        frame(dst, x - 4, y - 4, x + w + 4, y + h + 4, rim, 0.85)
        b = A('boss').resize((20, 20), Image.LANCZOS)
        put(dst, b, (x - 8, y - 8), acc); put(dst, b.transpose(Image.FLIP_LEFT_RIGHT), (x + w - 12, y - 8), acc)
        put(dst, b.transpose(Image.FLIP_TOP_BOTTOM), (x - 8, y + h - 12), acc); put(dst, b.transpose(Image.ROTATE_180), (x + w - 12, y + h - 12), acc)
    if kind == 'emote':
        put(dst, A('think'), (x + w // 2 - 10, y + h + 1), win, 0.97, size=(18, 18)); put(dst, A('think_edge'), (x + w // 2 - 10, y + h + 1), rim, 1, size=(18, 18))
    else:
        rect(dst, x + w // 2 - 6, y + h - 2, x + w // 2 + 6, y + h + 1, win)
        put(dst, tail_a, (x + w // 2 - 7, y + h), win, 0.97, size=(14, 8)); put(dst, tail_e, (x + w // 2 - 7, y + h), rim, 1, size=(14, 8))
    ImageDraw.Draw(dst).text((x + 16, y + h // 2 - 5), {'say': 'Well met, traveler!', 'yell': 'FOR THE ALLIANCE!', 'emote': 'waves at you.', 'boss': 'You will all perish!'}[kind], fill=text + (255,))
    if mark is not None:
        put(dst, A('season').crop((mark * 32, 0, mark * 32 + 32, 32)), (x + w - 9, y + h - 9), accent, 1, size=(16, 16))
    if emote is not None:
        put(dst, A('emotes').crop((emote * 32, 0, emote * 32 + 32, 32)), (x + w - 9, y - 8), acc, 1, size=(16, 16))

def previews(to):
    os.makedirs(to, exist_ok=True)
    for ground, bgc in (('dark', (38, 44, 40)), ('light', (196, 190, 170))):
        img = Image.new('RGBA', (760, 330), bgc + (255,))
        for col, family in enumerate(('glass', 'fantasy', 'celestial')):
            x = 30 + col * 250
            bubble(img, x, 24, 170, 34, family, 'say', mark=(0, 2, 5)[col])
            bubble(img, x, 100, 170, 34, family, 'emote', emote=0)
            bubble(img, x, 180, 170, 40, family, 'boss')
            bubble(img, x, 262, 170, 34, family, 'yell', mark=(1, 3, 6)[col])
        img.convert('RGB').save(os.path.join(to, 'bubbles_%s.png' % ground))
        big = img.resize((760 * 3, 330 * 3), Image.NEAREST)
        big.convert('RGB').save(os.path.join(to, 'bubbles_%s_3x.png' % ground))
        # the small marks: at 12, 14 and 16 px, and enlarged
        sheet = Image.new('RGBA', (760, 250), bgc + (255,))
        ink = (255, 226, 150) if ground == 'dark' else (70, 40, 20)
        cells = [('emotes', i) for i in range(8)] + [('season', i) for i in range(7)]
        for n, (name, i) in enumerate(cells):
            cell = A(name).crop((i * 32, 0, i * 32 + 32, 32))
            put(sheet, cell, (10 + n * 50, 8), ink, size=(48, 48))
            for row, s in enumerate((16, 14, 12)): put(sheet, cell, (10 + n * 50 + 16, 64 + row * 22), ink, size=(s, s))
        for n, name in enumerate(('heart', 'crest', 'think', 'think_edge', 'boss', 'frost', 'shadow')):
            a = A(name)
            put(sheet, a, (10 + n * 105, 140), ink, size=(64, 64))
            small = {'heart': 12, 'crest': 12, 'think': 18, 'think_edge': 18, 'boss': 20, 'frost': 32, 'shadow': 32}[name]
            put(sheet, a, (10 + n * 105 + 70, 150), ink, size=(small, small))
        put(sheet, A('starry'), (10, 216), ink); put(sheet, A('starry').resize((512, 32), Image.NEAREST), (150, 212), ink)
        for n, name in enumerate(('scroll', 'scroll_fill')):
            put(sheet, A(name), (690 + n * 30, 140), ink, size=(16, 64))
        sheet.convert('RGB').save(os.path.join(to, 'marks_%s.png' % ground))
        sheet.resize((760 * 2, 500), Image.NEAREST).convert('RGB').save(os.path.join(to, 'marks_%s_2x.png' % ground))
    print('previews in', to)

if __name__ == '__main__':
    build()
    if '--preview' in sys.argv: previews(sys.argv[sys.argv.index('--preview') + 1])
