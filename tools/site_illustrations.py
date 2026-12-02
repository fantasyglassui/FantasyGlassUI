# Illustrations for the website (14.0, Starcut ideas 188, 189, 198, 295; bubble idea 148). These are NOT screenshots
# of the game: each is put together from the add-on's own art (Media/starcut, Media/bubble) and the colors the
# add-on uses for each family, the same way the preview tools draw them (tools/starcut_preview_frames.py,
# tools/starcut_preview_cuts.py, tools/bubble_art.py), and each carries the word ILLUSTRATION in a corner. The site
# captions them as illustrations and keeps a slot beside each for a real screenshot (pages/gallery/media.json).
#   python3 tools/site_illustrations.py [preview-folder]
# writes site-src/site/shots/illus-*.webp (with -480 and -800 copies, as <fg-shot> wants them):
#   illus-starcut-glass, -fantasy, -celestial   a player and a target frame, a window, a tooltip and a bar of buttons
#   illus-starcut-off                           the Glass scene with Starcut off (square), beside illus-starcut-glass
#   illus-bubbles                               chat bubbles of the three families: said, an emote, a boss, a yell
# and the animated Starcut banner for CurseForge (Starcut idea 294), site-src/pages/press/files/
#   fantasy-glass-ui-starcut-banner.gif         three diamonds (Glass, Fantasy, Celestial) with the light crossing
#                                               each in turn (the game's gleam), and the name; the page shows the
#                                               SVG beside it (fantasy-glass-ui-starcut-banner.svg, drawn by hand)
import os, sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter
HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import starcut_preview_frames as fr
import starcut_preview_cuts as cuts
import bubble_art

OUT = os.path.join(ROOT, 'site-src', 'site', 'shots')
MEDIA = os.path.join(ROOT, 'FantasyGlassUI', 'Media')
GROUND = (17, 19, 28)
W, H, K = 600, 338, 2                    # drawn at the game's own pixel size, then shown twice as large
TITLE = os.path.join(MEDIA, 'Marcellus-Regular.ttf')
BODY = os.path.join(MEDIA, 'AtkinsonHyperlegible-Regular.ttf')
BOLD = os.path.join(MEDIA, 'AtkinsonHyperlegible-Bold.ttf')
FAMS = ('GLASS', 'FANTASY', 'CELESTIAL')


def font(path, size): return ImageFont.truetype(path, size)


def plain_window(w, h, fam):
    """A window with Starcut off: the square fill and its one-pixel rim."""
    _, _, fill, rim, _, _, _ = cuts.FAM[fam]
    img = Image.new('RGBA', (w + 28, h + 28), GROUND + (255,))
    d = ImageDraw.Draw(img)
    d.rectangle([13, 13, w + 14, h + 14], fill=(0, 0, 0, 255))
    d.rectangle([14, 14, w + 13, h + 13], fill=fill[:3] + (255,), outline=rim + (255,))
    return img


def plain_frame(cv, cx, cy, S, fam, mirror=False):
    """A unit frame with Starcut off: a square portrait and square bars."""
    F = fr.FAMILIES[fam]
    side = 1 if mirror else -1
    d = ImageDraw.Draw(cv.im)
    x0 = cx - side * (S / 2.0 + 4); w = S * 1.5; h = S / 1.7 * 0.62
    xs = sorted((x0, x0 - side * w))
    d.rectangle([xs[0], cy - h / 2, xs[1], cy + h / 2], fill=(38, 150, 70, 255), outline=tuple(int(c * 255 * 0.8) for c in F['ring']) + (255,))
    face = fr.face(S - 4)
    cv.im.alpha_composite(face, (int(cx - S / 2 + 2), int(cy - S / 2 + 2)))
    d.rectangle([cx - S / 2, cy - S / 2, cx + S / 2, cy + S / 2], outline=tuple(int(c * 255) for c in F['ring']) + (255,), width=2)


def clear(img):
    """The window's margin (the ground it was drawn on) made see-through, so windows close together don't cover each other."""
    px = img.load()
    for y in range(img.height):
        for x in range(img.width):
            if px[x, y] == GROUND + (255,): px[x, y] = (0, 0, 0, 0)
    return img


def scene(fam, starcut=True):
    cv = fr.Canvas(W, H, GROUND)
    kw = {'GLASS': {}, 'FANTASY': {'collar': True}, 'CELESTIAL': {'const': 2}}[fam]
    for (cx, mirror) in ((58, False), (W - 58, True)):
        if starcut: fr.draw_frame(cv, cx, 52, 56, fam, mirror=mirror, **kw)
        else: plain_frame(cv, cx, 52, 56, fam, mirror=mirror)
    win = cuts.window(GROUND, fam, 290, 170) if starcut else plain_window(290, 170, fam)
    cv.im.alpha_composite(clear(win), (140 - 14, 112 - 14))
    tip = cuts.window(GROUND, fam, 150, 62, tip=True) if starcut else plain_window(150, 62, fam)
    cv.im.alpha_composite(clear(tip), (440 - 14, 150 - 14))
    for i in range(10):                  # a bar of buttons
        b = cuts.window(GROUND, fam, 26, 26, depth=6, line='SINGLE', tip=True) if starcut else plain_window(26, 26, fam)
        cv.im.alpha_composite(clear(b), (155 + i * 30 - 14, 300 - 14))
    big = cv.im.resize((W * K, H * K), Image.LANCZOS)
    d = ImageDraw.Draw(big)
    _, _, fill, rim, accent, shine, _ = cuts.FAM[fam]
    text = (236, 238, 244) if fam != 'FANTASY' else (240, 228, 205)
    dim = tuple(int(c * 0.72) for c in text)
    # the window's inside: its title, a row of tabs and a few lines with a switch each (shapes only below the title)
    X, Y = 140 * K, 112 * K
    d.text((X + 22, Y + 16), 'Fantasy Glass UI', font=font(TITLE, 26), fill=accent)
    d.line([(X + 22, Y + 56), (X + 290 * K - 22, Y + 56)], fill=rim + (140,), width=1)
    for r in range(5):
        y = Y + 78 + r * 46
        d.rectangle([X + 24, y, X + 24 + 26, y + 26], outline=rim, width=2)
        if r % 2 == 0: d.rectangle([X + 31, y + 7, X + 43, y + 19], fill=accent)
        d.rounded_rectangle([X + 66, y + 6, X + 66 + (300, 230, 340, 260, 200)[r], y + 12], radius=3, fill=text)
        d.rounded_rectangle([X + 66, y + 18, X + 66 + (200, 160, 240, 150, 120)[r], y + 22], radius=2, fill=dim)
    # the tooltip: a name in the accent and two lines
    tx, ty = 440 * K, 150 * K
    d.rounded_rectangle([tx + 18, ty + 18, tx + 170, ty + 30], radius=4, fill=accent)
    d.rounded_rectangle([tx + 18, ty + 46, tx + 250, ty + 54], radius=3, fill=text)
    d.rounded_rectangle([tx + 18, ty + 66, tx + 200, ty + 74], radius=3, fill=dim)
    for i in range(10):                  # an accent dot on two of the buttons, as if ready
        if i in (2, 5): d.ellipse([(155 + i * 30 + 9) * K, (300 + 9) * K, (155 + i * 30 + 17) * K, (300 + 17) * K], fill=accent)
    stamp(big)
    return big


def stamp(img, word='ILLUSTRATION'):
    """The mark that says what this is, at the bottom right."""
    d = ImageDraw.Draw(img)
    f = font(BOLD, 18)
    w = d.textlength(word, font=f)
    x1, y1 = img.width - 16, img.height - 14
    d.rounded_rectangle([x1 - w - 24, y1 - 32, x1, y1], radius=6, fill=(0, 0, 0, 190), outline=(240, 198, 107, 255), width=2)
    d.text((x1 - w - 12, y1 - 28), word, font=f, fill=(240, 198, 107, 255))


_REAL_DRAW = ImageDraw.Draw


class _Draw:                             # bubble_art writes its words in the small bitmap font: use the add-on's own
    def __init__(self, im): self.d = _REAL_DRAW(im)
    def text(self, xy, s, fill=None, **kw): self.d.text((xy[0], xy[1] - 4), s, fill=fill, font=font(BODY, 13))
    def __getattr__(self, k): return getattr(self.d, k)


def bubbles():
    w, h = 600, 268
    img = Image.new('RGBA', (w, h), (30, 35, 40, 255))
    real = bubble_art.ImageDraw.Draw
    bubble_art.ImageDraw.Draw = _Draw
    try:
        for col, family in enumerate(('glass', 'fantasy', 'celestial')):
            x = 26 + col * 196
            bubble_art.bubble(img, x, 22, 158, 34, family, 'say', mark=(0, 2, 5)[col])
            bubble_art.bubble(img, x, 82, 158, 34, family, 'emote', emote=0)
            bubble_art.bubble(img, x, 142, 158, 40, family, 'boss')
            bubble_art.bubble(img, x, 202, 158, 34, family, 'yell', mark=(1, 3, 6)[col])
    finally:
        bubble_art.ImageDraw.Draw = real
    big = img.resize((w * K, h * K), Image.LANCZOS)
    stamp(big)
    return big


def banner(path):
    """The animated banner: each diamond gleams in turn, as ns.STARCUT_ANIM's gleam (0.7 s), then a rest."""
    BW, BH, step, n = 600, 150, 0.1, 30            # 3 s a loop, drawn at 1x and shown twice as large
    kws = (('GLASS', {}), ('FANTASY', {'collar': True}), ('CELESTIAL', {'const': 2}))
    frames = []
    for i in range(n):
        t = i * step
        cv = fr.Canvas(BW, BH, GROUND)
        for k, (fam, kw) in enumerate(kws):
            fr.draw_frame(cv, 318 + k * 108, 75, 64, fam, bars=False, anim='gleam', t=t - k * 0.8, **kw)
        big = cv.im.resize((BW * K, BH * K), Image.LANCZOS)
        d = ImageDraw.Draw(big)
        d.text((60, 92), 'Fantasy Glass UI', font=font(TITLE, 60), fill=(240, 198, 107))
        d.text((64, 170), 'Starcut', font=font(BODY, 30), fill=(200, 206, 226))
        frames.append(big.convert('RGB').quantize(colors=128, method=Image.MEDIANCUT))
    frames[0].save(path, save_all=True, append_images=frames[1:], duration=int(step * 1000), loop=0, optimize=True)


def save(img, name):
    img = img.convert('RGB')
    img.save(os.path.join(OUT, name + '.webp'), quality=86, method=6)
    for s in (480, 800, 1600):
        if img.width > s:
            img.resize((s, round(img.height * s / img.width)), Image.LANCZOS).save(os.path.join(OUT, '%s-%d.webp' % (name, s)), quality=84, method=6)
    return img


def main():
    prev = sys.argv[1] if len(sys.argv) > 1 else None
    made = {}
    for fam in FAMS: made['illus-starcut-' + fam.lower()] = scene(fam)
    made['illus-starcut-off'] = scene('GLASS', starcut=False)
    made['illus-bubbles'] = bubbles()
    for name, img in made.items():
        rgb = save(img, name)
        if prev:
            os.makedirs(prev, exist_ok=True); rgb.save(os.path.join(prev, name + '.png'))
    banner(os.path.join(ROOT, 'site-src', 'pages', 'press', 'files', 'fantasy-glass-ui-starcut-banner.gif'))
    print('wrote', ', '.join(sorted(made)), 'and the banner')


if __name__ == '__main__':
    main()
