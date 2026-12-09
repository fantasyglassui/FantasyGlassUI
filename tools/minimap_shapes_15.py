# (15.0, ideas 128 and 129) Draws the hexagon and shield minimap cuts and the Celestial weather clouds.
# White with alpha (tinted in the game), 32-bit uncompressed .tga, power-of-two sizes:
#   Media/minimap_hex.tga, Media/minimap_shield.tga            the masks (256x256): white inside the shape
#   Media/minimap_hex_rim.tga, Media/minimap_shield_rim.tga    a fine rim along the same edge (256x256)
#   Media/sky_clouds.tga                                       soft clouds that tile seamlessly (256x256)
#   python3 tools/minimap_shapes_15.py
import os, math, random
from PIL import Image, ImageDraw, ImageFilter, ImageChops
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MEDIA = os.path.join(ROOT, 'FantasyGlassUI', 'Media')
S, K = 256, 8                                     # drawn 8x larger, then scaled down
INSET = 6                                         # the shape stays a few pixels inside the square (its rim fits)


def P(x, y): return (x * K, y * K)


def hexagon():
    """A flat-topped hexagon filling the square: points left and right, flat top and bottom."""
    lo, hi, mid = INSET, S - INSET, S / 2
    q = (hi - lo) / 4
    return [(lo, mid), (lo + q, lo), (hi - q, lo), (hi, mid), (hi - q, hi), (lo + q, hi)]


def shield():
    """A heater shield: a flat top with its corners cut, straight sides, then curving to a point."""
    lo, hi, mid = INSET, S - INSET, S / 2
    cut = 14
    pts = [(lo + cut, lo), (hi - cut, lo), (hi, lo + cut), (hi, lo + 104)]
    x0, y0, cx, cy = hi, lo + 104, hi - 6, hi - 40   # the right side curving down to the point (a curve to its tip)
    for i in range(1, 25):
        t = i / 24
        x = (1 - t) ** 2 * x0 + 2 * (1 - t) * t * cx + t * t * mid
        y = (1 - t) ** 2 * y0 + 2 * (1 - t) * t * cy + t * t * hi
        pts.append((x, y))
    right = pts[3:]
    left = [(S - x, y) for (x, y) in reversed(right)]
    return pts + left[1:] + [(lo, lo + cut)]


def mask(poly):
    im = Image.new('L', (S * K, S * K), 0)
    ImageDraw.Draw(im).polygon([P(*p) for p in poly], fill=255)
    return im


def rim(poly, width=3.2):
    im = Image.new('L', (S * K, S * K), 0)
    d = ImageDraw.Draw(im)
    pts = [P(*p) for p in poly] + [P(*poly[0])]
    d.line(pts, fill=255, width=int(width * K), joint='curve')
    return im


def save(name, layer, blur=0.25):
    a = layer.filter(ImageFilter.GaussianBlur(K * blur)).resize((S, S), Image.LANCZOS)
    img = Image.new('RGBA', (S, S), (255, 255, 255, 0))
    img.putalpha(a)
    img.save(os.path.join(MEDIA, name + '.tga'))


def clouds(seed=15):
    """Soft clouds that tile: blobs placed with wrap-around, blurred, the alpha kept gentle."""
    rnd = random.Random(seed)
    blobs = [(rnd.uniform(0, S), rnd.uniform(0, S), rnd.uniform(14, 46), rnd.randint(40, 110)) for _ in range(70)]
    acc = Image.new('L', (S * 3, S * 3), 0)
    for (x, y, r, v) in blobs:
        layer = Image.new('L', (S * 3, S * 3), 0)
        ld = ImageDraw.Draw(layer)
        for ox in (0, S, 2 * S):
            for oy in (0, S, 2 * S):
                ld.ellipse([ox + x - r, oy + y - r * 0.6, ox + x + r, oy + y + r * 0.6], fill=v)
        acc = ImageChops.add(acc, layer)
    acc = acc.filter(ImageFilter.GaussianBlur(10)).crop((S, S, 2 * S, 2 * S))
    lo, hi = acc.getextrema()
    acc = acc.point(lambda p: int(210 * (max(0, p - lo) / max(1, hi - lo)) ** 1.3))
    img = Image.new('RGBA', (S, S), (255, 255, 255, 0))
    img.putalpha(acc)
    img.save(os.path.join(MEDIA, 'sky_clouds.tga'))


if __name__ == '__main__':
    for name, fn in (('minimap_hex', hexagon), ('minimap_shield', shield)):
        poly = fn()
        save(name, mask(poly)); print('wrote', name)
        save(name + '_rim', rim(poly)); print('wrote', name + '_rim')
    clouds(); print('wrote sky_clouds')
