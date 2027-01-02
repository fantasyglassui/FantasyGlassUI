# Draws the window chrome of 14.0 (theme ideas 131, 136, 137, 140, 150), white with alpha (tinted in the game):
#   chrome/round4.tga, round10.tga, round12.tga (+ _edge)   rounded corners at one radius per theme, sliced by the
#                                                          game (the margins are the radius); radius 8 is round.tga
#   chrome/handle.tga   64x64   a drag handle per family, one row of 16 each: Glass dots, a Fantasy grip with
#                               rivets, two pairs of small Celestial stars with a gap for the window's own star
#   chrome/empty.tga    512x128 an empty list's picture per family, one cell of 128 each: an empty glass pane,
#                               an unrolled scroll, a crescent moon with a few stars
#   caticons/<id>.tga   32x32   one icon for each section of the settings window
#   python3 tools/window_chrome.py [preview-folder]     (with a folder: PNG previews on dark and light grounds)
import os, sys, math
from PIL import Image, ImageDraw, ImageFilter
import sys as _sys, os as _os  # (17.0) the art ships as .blp: draw from the original .tga (tools/art_blp.py open_source)
_sys.path.insert(0, _os.path.join(_os.path.dirname(_os.path.abspath(__file__))))
from art_blp import open_source as _art_open  # noqa: E402
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MEDIA = os.path.join(ROOT, 'FantasyGlassUI', 'Media')
K = 8                                                    # drawn 8x larger, then scaled down


def white(alpha):
    im = Image.new('RGBA', alpha.size, (255, 255, 255, 0))
    im.putalpha(alpha)
    return im


def save(im, name):
    path = os.path.join(MEDIA, name + '.tga')
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path, compression=None)
    return im


def down(a, size):
    return a.resize(size, Image.LANCZOS)


# --- rounded corners: a filled rounded square and its one-pixel rim ----------------------------------------
def rounded(r):
    S = 16 if r <= 6 else 32
    big = S * K
    fill = Image.new('L', (big, big), 0)
    ImageDraw.Draw(fill).rounded_rectangle([0, 0, big - 1, big - 1], radius=r * K, fill=255)
    edge = Image.new('L', (big, big), 0)
    d = ImageDraw.Draw(edge)
    d.rounded_rectangle([0, 0, big - 1, big - 1], radius=r * K, fill=255)
    d.rounded_rectangle([K, K, big - 1 - K, big - 1 - K], radius=max(1, (r - 1) * K), fill=0)
    save(white(down(fill, (S, S))), 'chrome/round%d' % r)
    save(white(down(edge, (S, S))), 'chrome/round%d_edge' % r)


# --- drag handles: one row of 16 for each family ----------------------------------------------------------
def handles():
    W, H = 64 * K, 64 * K
    a = Image.new('L', (W, H), 0); d = ImageDraw.Draw(a)
    cy = 8 * K                                           # row 0, Glass: six dots in two rows
    for i in range(3):
        for j in range(2):
            x, y = (26 + i * 6) * K, cy + (j * 5 - 2.5) * K
            d.ellipse([x - 1.4 * K, y - 1.4 * K, x + 1.4 * K, y + 1.4 * K], fill=255)
    cy = 24 * K                                          # row 1, Fantasy: a grooved grip between two rivets
    d.rounded_rectangle([16 * K, cy - 3 * K, 48 * K, cy + 3 * K], radius=2 * K, fill=150)
    for k in (-1.2, 1.2):
        d.line([(20 * K, cy + k * K), (44 * K, cy + k * K)], fill=255, width=int(0.9 * K))
    for x in (12, 52):
        d.ellipse([(x - 2.6) * K, cy - 2.6 * K, (x + 2.6) * K, cy + 2.6 * K], fill=255)
        d.ellipse([(x - 1.0) * K, cy - 1.0 * K, (x + 1.0) * K, cy + 1.0 * K], fill=160)

    def star(x, y, r, fill=255):
        pts = []
        for i in range(8):
            t = -math.pi / 2 + i * math.pi / 4
            rr = r if i % 2 == 0 else r * 0.32
            pts.append((x + rr * math.cos(t), y + rr * math.sin(t)))
        d.polygon(pts, fill=fill)
    cy = 40 * K                                          # row 2, Celestial: two small stars each side, a gap in the middle
    for x, r in ((14, 2.4), (21, 3.4), (43, 3.4), (50, 2.4)):
        star(x * K, cy, r * K)
    a = a.filter(ImageFilter.GaussianBlur(K * 0.25))
    save(white(down(a, (64, 64))), 'chrome/handle')


# --- empty lists: one picture per family -------------------------------------------------------------------
def empties():
    W, H = 512 * K, 128 * K
    a = Image.new('L', (W, H), 0); d = ImageDraw.Draw(a)
    # Glass: an empty pane, a light streak across it
    ox = 0
    d.rounded_rectangle([(ox + 28) * K, 22 * K, (ox + 100) * K, 106 * K], radius=9 * K, outline=230, width=int(3 * K))
    d.rounded_rectangle([(ox + 34) * K, 28 * K, (ox + 94) * K, 100 * K], radius=6 * K, fill=38)
    d.polygon([((ox + 44) * K, 96 * K), ((ox + 54) * K, 96 * K), ((ox + 86) * K, 34 * K), ((ox + 76) * K, 34 * K)], fill=120)
    d.polygon([((ox + 60) * K, 96 * K), ((ox + 64) * K, 96 * K), ((ox + 90) * K, 46 * K), ((ox + 86) * K, 46 * K)], fill=90)
    # Fantasy: a scroll unrolled, with nothing written on it, rolled at top and foot
    ox = 128
    d.rectangle([(ox + 34) * K, 28 * K, (ox + 94) * K, 100 * K], fill=70)
    for y in (24, 104):
        d.rounded_rectangle([(ox + 26) * K, (y - 7) * K, (ox + 102) * K, (y + 7) * K], radius=7 * K, fill=235)
        d.line([((ox + 32) * K, y * K), ((ox + 96) * K, y * K)], fill=130, width=int(1.2 * K))
        for x in (26, 102):
            d.ellipse([(ox + x - 4) * K, (y - 4) * K, (ox + x + 4) * K, (y + 4) * K], fill=255)
    for i, w in enumerate((44, 52, 36, 48)):          # faint ruled lines, empty
        y = (44 + i * 13) * K
        d.line([((ox + 42) * K, y), ((ox + 42 + w) * K, y)], fill=110, width=int(1.2 * K))
    # Celestial: a crescent moon and three stars
    ox = 256
    cx, cy, r = (ox + 58) * K, 66 * K, 34 * K
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=235)
    d.ellipse([cx - r + 18 * K, cy - r - 8 * K, cx + r + 18 * K, cy + r - 8 * K], fill=0)
    for x, y, s in ((96, 34, 6), (104, 70, 4), (84, 98, 3)):
        sx, sy, ss = (ox + x) * K, y * K, s * K
        pts = []
        for i in range(8):
            t = -math.pi / 2 + i * math.pi / 4
            rr = ss if i % 2 == 0 else ss * 0.3
            pts.append((sx + rr * math.cos(t), sy + rr * math.sin(t)))
        d.polygon(pts, fill=255)
    a = a.filter(ImageFilter.GaussianBlur(K * 0.35))
    save(white(down(a, (512, 128))), 'chrome/empty')


# --- the settings window's section icons (32x32, drawn in the window's text color) ------------------------
def icon(name, draw):
    S = 32 * K
    a = Image.new('L', (S, S), 0)
    d = ImageDraw.Draw(a)
    draw(d, lambda v: v * K)
    save(white(down(a, (32, 32))), 'caticons/' + name)
    return a


def _home(d, k):
    d.polygon([(k(16), k(4)), (k(29), k(15)), (k(3), k(15))], fill=255)
    d.rectangle([k(7), k(14), k(25), k(28)], fill=255)
    d.rectangle([k(13.5), k(19), k(18.5), k(28)], fill=0)


def _look(d, k):                                         # a palette
    d.ellipse([k(3), k(4), k(29), k(28)], fill=255)
    d.ellipse([k(17), k(17), k(27), k(27)], fill=0)
    for x, y in ((9, 10), (16, 8), (22, 11), (8, 17)):
        d.ellipse([k(x - 2.2), k(y - 2.2), k(x + 2.2), k(y + 2.2)], fill=0)


def _access(d, k):                                       # an eye
    d.ellipse([k(2), k(8), k(30), k(24)], fill=255)
    d.ellipse([k(4.5), k(10.5), k(27.5), k(21.5)], fill=0)
    d.ellipse([k(11), k(9), k(21), k(23)], fill=255)
    d.ellipse([k(14), k(13), k(18), k(19)], fill=0)


def _frames(d, k):                                       # a portrait and two bars
    d.rounded_rectangle([k(2), k(7), k(11), k(25)], radius=k(2), fill=255)
    d.rounded_rectangle([k(13), k(8), k(30), k(14)], radius=k(1.5), fill=255)
    d.rounded_rectangle([k(13), k(17), k(30), k(23)], radius=k(1.5), outline=255, width=int(k(1.6)))
    d.rectangle([k(13), k(17), k(22), k(23)], fill=255)


def _combat(d, k):                                       # two crossed swords
    for flip in (False, True):
        def p(x, y): return (k(32 - x), k(y)) if flip else (k(x), k(y))
        d.line([p(5, 4), p(24, 23)], fill=255, width=int(k(3)))
        d.polygon([p(3, 2), p(8, 3), p(5, 6)], fill=255)
        d.line([p(20, 26), p(27, 19)], fill=255, width=int(k(2.6)))
        d.line([p(25, 24), p(29, 28)], fill=255, width=int(k(3)))


def _groups(d, k):                                       # three people
    for x, y, r, w in ((6.5, 12, 3.2, 5.5), (25.5, 12, 3.2, 5.5)):
        d.ellipse([k(x - r), k(y - r), k(x + r), k(y + r)], fill=255)
        d.pieslice([k(x - w), k(y + r + 1.5), k(x + w), k(y + r + 1.5 + 2 * w)], 180, 360, fill=255)
    x, y, r, w = 16, 9, 4.4, 7.5                         # the one in front, with a gap round it
    d.ellipse([k(x - r - 1.6), k(y - r - 1.6), k(x + r + 1.6), k(y + r + 1.6)], fill=0)
    d.pieslice([k(x - w - 1.6), k(y + r), k(x + w + 1.6), k(y + r + 3 + 2 * w)], 180, 360, fill=0)
    d.ellipse([k(x - r), k(y - r), k(x + r), k(y + r)], fill=255)
    d.pieslice([k(x - w), k(y + r + 1.5), k(x + w), k(y + r + 1.5 + 2 * w)], 180, 360, fill=255)
    d.rectangle([k(0), k(27), k(32), k(32)], fill=0)


def _items(d, k):                                        # a bag, tied at the neck
    d.ellipse([k(5), k(10), k(27), k(30)], fill=255)
    d.polygon([(k(11), k(12)), (k(21), k(12)), (k(24), k(5)), (k(8), k(5))], fill=255)
    d.line([(k(10), k(11.5)), (k(22), k(11.5))], fill=0, width=int(k(1.6)))


def _quests(d, k):                                       # a map pin
    d.ellipse([k(7), k(3), k(25), k(21)], fill=255)
    d.polygon([(k(8.5), k(15)), (k(23.5), k(15)), (k(16), k(30))], fill=255)
    d.ellipse([k(12), k(8), k(20), k(16)], fill=0)


def _chat(d, k):                                         # a speech bubble
    d.rounded_rectangle([k(3), k(5), k(29), k(22)], radius=k(5), fill=255)
    d.polygon([(k(8), k(20)), (k(15), k(20)), (k(7), k(28))], fill=255)
    for x in (10, 16, 22):
        d.ellipse([k(x - 1.8), k(11.7), k(x + 1.8), k(15.3)], fill=0)


def _auto(d, k):                                         # a wand and a spark
    d.line([(k(5), k(28)), (k(20), k(13))], fill=255, width=int(k(3.2)))
    cx, cy = k(23), k(9)
    pts = []
    for i in range(8):
        t = -math.pi / 2 + i * math.pi / 4
        rr = k(7) if i % 2 == 0 else k(2.2)
        pts.append((cx + rr * math.cos(t), cy + rr * math.sin(t)))
    d.polygon(pts, fill=255)


def _layout(d, k):                                       # four panes
    for x, y in ((3, 3), (17, 3), (3, 17), (17, 17)):
        d.rounded_rectangle([k(x), k(y), k(x + 12), k(y + 12)], radius=k(2), fill=255 if (x, y) != (17, 17) else 0,
                            outline=255, width=int(k(2)))


def _tools(d, k):                                        # a wrench
    d.line([(k(7), k(26)), (k(21), k(12))], fill=255, width=int(k(4.5)))
    d.ellipse([k(15), k(3), k(29), k(17)], fill=255)
    d.polygon([(k(21), k(1)), (k(27), k(1)), (k(24), k(10)), (k(19.5), k(8.5))], fill=0)
    d.ellipse([k(4), k(23), k(10), k(29)], fill=255)


def _guide(d, k):                                        # an open book
    d.polygon([(k(2), k(7)), (k(15), k(9)), (k(15), k(27)), (k(2), k(25))], fill=255)
    d.polygon([(k(30), k(7)), (k(17), k(9)), (k(17), k(27)), (k(30), k(25))], fill=255)
    for y in (13, 17, 21):
        d.line([(k(5), k(y)), (k(12), k(y + 0.8))], fill=0, width=int(k(1.2)))
        d.line([(k(27), k(y)), (k(20), k(y + 0.8))], fill=0, width=int(k(1.2)))


ICONS = [('home', _home), ('look', _look), ('access', _access), ('frames', _frames), ('combat', _combat),
         ('groups', _groups), ('items', _items), ('quests', _quests), ('chat', _chat), ('auto', _auto),
         ('layout', _layout), ('tools', _tools), ('guide', _guide)]


def preview(folder):
    """Each picture on a dark and a light ground, at its real size and four times larger."""
    os.makedirs(folder, exist_ok=True)
    tint = [(232, 190, 110), (120, 190, 255), (210, 180, 255)]
    files = (['chrome/round4', 'chrome/round10', 'chrome/round12', 'chrome/round4_edge', 'chrome/round10_edge',
              'chrome/round12_edge', 'chrome/handle', 'chrome/empty'] + ['caticons/' + n for n, _ in ICONS])
    for ground_name, ground in (('dark', (16, 18, 24)), ('light', (225, 222, 214))):
        rows = []
        for i, f in enumerate(files):
            im = _art_open(os.path.join(MEDIA, f + '.tga')).convert('RGBA')
            r, g, b = tint[i % 3]
            col = Image.new('RGBA', im.size, (r, g, b, 255))
            col.putalpha(im.split()[3])
            big = col.resize((im.size[0] * 4, im.size[1] * 4), Image.NEAREST) if im.size[0] <= 64 else col
            rows.append((col, big))
        W = max(c.size[0] + b.size[0] for c, b in rows) + 40
        H = sum(max(c.size[1], b.size[1]) + 10 for c, b in rows) + 10
        sheet = Image.new('RGBA', (W, H), ground + (255,))
        y = 10
        for c, b in rows:
            sheet.alpha_composite(c, (10, y))
            sheet.alpha_composite(b, (20 + c.size[0], y))
            y += max(c.size[1], b.size[1]) + 10
        sheet.save(os.path.join(folder, 'window_chrome_%s.png' % ground_name))
    # the icons at the size the settings window draws them (16) and the handle and empty art at real size
    sheet = Image.new('RGBA', (16 * 13 + 14 * 8, 40), (18, 20, 26, 255))
    for i, (n, _) in enumerate(ICONS):
        im = _art_open(os.path.join(MEDIA, 'caticons', n + '.tga')).convert('RGBA').resize((16, 16), Image.LANCZOS)
        col = Image.new('RGBA', im.size, (233, 236, 243, 255)); col.putalpha(im.split()[3])
        sheet.alpha_composite(col, (8 + i * 24, 12))
    sheet.save(os.path.join(folder, 'window_chrome_icons16.png'))


if __name__ == '__main__':
    for r in (4, 10, 12):
        rounded(r)
    handles()
    empties()
    for n, fn in ICONS:
        icon(n, fn)
    if len(sys.argv) > 1:
        preview(sys.argv[1])
