# Draws four more Fantasy corner pieces beside Media/corner.tga (14.0, idea 12), same size (64x64), white with
# alpha (tinted in the game), drawn for the top-left corner (the others are mirrored by texture coordinates):
# corner_rivet (iron and rivets), corner_leaf (a leaf sprig), corner_crystal (ice shards), corner_rune (a rune ring).
#   python3 tools/corners_more.py
import os, math
from PIL import Image, ImageDraw, ImageFilter
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MEDIA = os.path.join(ROOT, 'FantasyGlassUI', 'Media')
K = 8                                    # drawn 8x larger, then scaled down

def P(x, y): return (x * K, y * K)

def outer(d, w=4.0):                     # the bright outer L, tapered at both ends, as in corner.tga
    d.polygon([P(1, 1), P(56, 1), P(52, 1 + w), P(1 + w, 1 + w), P(1 + w, 52), P(1, 56)], fill=255)

def rivet():
    im = Image.new('L', (64 * K, 64 * K), 0); d = ImageDraw.Draw(im)
    d.polygon([P(1, 1), P(40, 1), P(40, 9), P(9, 9), P(9, 40), P(1, 40)], fill=235)          # a heavy iron plate
    d.polygon([P(3, 3), P(38, 3), P(38, 7), P(7, 7), P(7, 38), P(3, 38)], fill=170)            # its bevel
    for x, y in ((5, 5), (24, 5), (5, 24), (36, 5), (5, 36)):                                   # rivets
        d.ellipse([P(x - 2.2, y - 2.2), P(x + 2.2, y + 2.2)], fill=255)
        d.ellipse([P(x - 1.0, y - 1.6), P(x + 0.4, y - 0.4)], fill=140)
    d.line([P(12, 12), P(30, 12)], fill=150, width=int(1.2 * K)); d.line([P(12, 12), P(12, 30)], fill=150, width=int(1.2 * K))
    return im

def leaf():
    im = Image.new('L', (64 * K, 64 * K), 0); d = ImageDraw.Draw(im)
    outer(d, 2.6)
    for horiz in (True, False):                                   # a vine along each inner edge, leaves on it
        pts = [(8 + t, 8 + 1.6 * math.sin(t / 4.0)) for t in range(0, 36)]
        if not horiz: pts = [(y, x) for x, y in pts]
        d.line([P(*p) for p in pts], fill=210, width=int(1.2 * K))
        for i, t in enumerate((7, 15, 23, 31)):
            x, y = pts[t]
            side = 1 if i % 2 == 0 else -1
            ax, ay = (0.55, 0.85 * side) if horiz else (0.85 * side, 0.55)
            tip = (x + 7 * ax, y + 7 * ay)
            mx, my = (x + tip[0]) / 2, (y + tip[1]) / 2
            nx, ny = -(tip[1] - y) * 0.32, (tip[0] - x) * 0.32
            d.polygon([P(x, y), P(mx + nx, my + ny), P(*tip), P(mx - nx, my - ny)], fill=235)
    d.ellipse([P(5.5, 5.5), P(10.5, 10.5)], fill=255)             # the bud where they meet
    return im

def crystal():
    im = Image.new('L', (64 * K, 64 * K), 0); d = ImageDraw.Draw(im)
    outer(d, 2.6)
    for (L, ang, w) in ((26, 45, 5.0), (18, 16, 3.4), (18, 74, 3.4), (11, 2, 2.4), (11, 88, 2.4)):
        a = math.radians(ang); x, y = 6, 6
        tx, ty = x + L * math.cos(a), y + L * math.sin(a)
        bx, by = x + L * 0.72 * math.cos(a), y + L * 0.72 * math.sin(a)
        nx, ny = -math.sin(a) * w / 2, math.cos(a) * w / 2
        d.polygon([P(x, y), P(bx + nx, by + ny), P(tx, ty), P(bx - nx, by - ny)], fill=110)   # a shard: long, then a point (its shaded face)
        d.polygon([P(x, y), P(bx + nx, by + ny), P(tx, ty)], fill=250)                          # its lit face
    return im

def rune():
    im = Image.new('L', (64 * K, 64 * K), 0); d = ImageDraw.Draw(im)
    outer(d, 2.6)
    cx, cy, r = 16, 16, 8
    d.ellipse([P(cx - r, cy - r), P(cx + r, cy + r)], outline=230, width=int(1.4 * K))          # a rune ring
    d.ellipse([P(cx - 2, cy - 2), P(cx + 2, cy + 2)], fill=255)
    for k in range(6):                                                                         # its marks
        a = math.radians(k * 60 + 15)
        d.line([P(cx + (r - 3) * math.cos(a), cy + (r - 3) * math.sin(a)), P(cx + (r + 3) * math.cos(a), cy + (r + 3) * math.sin(a))], fill=200, width=int(1.0 * K))
    d.line([P(cx + r + 3, cy), P(44, cy)], fill=170, width=int(1.1 * K)); d.ellipse([P(43, cy - 1.5), P(46, cy + 1.5)], fill=220)
    d.line([P(cx, cy + r + 3), P(cx, 44)], fill=170, width=int(1.1 * K)); d.ellipse([P(cx - 1.5, 43), P(cx + 1.5, 46)], fill=220)
    return im

def save(name, layer):
    a = layer.filter(ImageFilter.GaussianBlur(K * 0.25)).resize((64, 64), Image.LANCZOS)
    img = Image.new('RGBA', (64, 64), (255, 255, 255, 0)); img.putalpha(a)
    img.save(os.path.join(MEDIA, name + '.tga'))

if __name__ == '__main__':
    for name, fn in (('corner_rivet', rivet), ('corner_leaf', leaf), ('corner_crystal', crystal), ('corner_rune', rune)):
        save(name, fn()); print('wrote', name)
