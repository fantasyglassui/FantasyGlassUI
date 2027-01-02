"""(17.0) Art for the remaster.

  python3 tools/art17/make_art17.py

Draws the minimap's slim ring (Media/starcut/map_ring17.blp, through tools/art_blp.py): white, tinted in game with the design's
accent. A ring just outside the map, a faint outer ring, tick marks every 10 degrees (longer every 30
and 90) and a small diamond at the top with the N cut out of it.
(17.0 in Fantasy Glass UI: the portrait bezels and their masks it once copied and drew were retired with the
16.x frames 17.0 replaced.)
The add-on ships its art as BLP: the picture is drawn as a .tga and tools/art_blp.py converts it (DXT, mips) and removes
the .tga (the code names it without an extension, tests/fgui_dev/art17.lua).
"""
import math, pathlib, sys
from PIL import Image, ImageDraw

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "FantasyGlassUI" / "Media" / "starcut"


def ring(size=256):
    S = 4  # drawn large, then scaled down for smooth edges
    n = size * S
    c = n / 2
    im = Image.new("RGBA", (n, n), (255, 255, 255, 0))
    d = ImageDraw.Draw(im)
    u = n / 230  # the mockup's units: a 230 box, map radius 83

    def circle(r, width, alpha):
        d.ellipse([c - r * u, c - r * u, c + r * u, c + r * u], outline=(255, 255, 255, alpha), width=max(1, round(width * u)))

    circle(86.5, 3, 255)
    circle(99, 1, 115)
    for deg in range(0, 360, 10):
        if deg == 0:
            continue  # the diamond sits there
        a = math.radians(deg)
        r1, r2, w = (89, 96, 2) if deg % 90 == 0 else ((90, 94, 2) if deg % 30 == 0 else (91, 93, 1))
        d.line([(c + r1 * u * math.sin(a), c - r1 * u * math.cos(a)), (c + r2 * u * math.sin(a), c - r2 * u * math.cos(a))],
               fill=(255, 255, 255, 205), width=max(1, round(w * u)))
    top = c - 109 * u
    d.polygon([(c, top), (c + 7 * u, top + 10 * u), (c, top + 20 * u), (c - 7 * u, top + 10 * u)], fill=(255, 255, 255, 255))
    # the N, cut out of the diamond
    x0, x1, y0, y1 = c - 2.6 * u, c + 2.6 * u, top + 6.2 * u, top + 13.8 * u
    lw = max(1, round(1.3 * u))
    for a_, b_ in (((x0, y1), (x0, y0)), ((x0, y0), (x1, y1)), ((x1, y1), (x1, y0))):
        d.line([a_, b_], fill=(255, 255, 255, 0), width=lw)
    im = im.resize((size, size), Image.LANCZOS)
    tga = OUT / "map_ring17.tga"
    im.save(tga)
    sys.path.insert(0, str(ROOT / "tools"))
    import art_blp
    res = art_blp.convert(str(tga))
    if res["kept"]:
        raise SystemExit("map_ring17 stays .tga: " + res["kept"])


if __name__ == "__main__":
    ring()
    print("the ring is in", OUT)
