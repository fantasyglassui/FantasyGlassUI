"""(17.0) Art for the remaster.

  python3 tools/art17/make_art17.py [path to the Remastered build's FantasyGlassUI folder]

1. Copies the portrait bezels (nine designs, four shapes) from the Remastered 17.0.0-rc.2.1 build into
   Media/starcut/bezel/ (skipped when no path is given and the files are already there).
2. Draws one mask per shape (Media/starcut/bezel/mask_<shape>.tga): white where the portrait shows, taken
   from the opening of the Astral bezel, so a portrait is cut to the exact hole the bezel leaves.
3. Draws the minimap's slim ring (Media/starcut/map_ring17.tga): white, tinted in game with the design's
   accent. A ring just outside the map, a faint outer ring, tick marks every 10 degrees (longer every 30
   and 90) and a small diamond at the top with the N cut out of it.
"""
import math, pathlib, shutil, sys
from PIL import Image, ImageDraw

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "FantasyGlassUI" / "Media" / "starcut"
BEZEL = OUT / "bezel"
DESIGNS = ["astral", "aurora", "dragonfire", "eclipse", "emerald_grove", "glacier", "obsidian", "royal_sovereign", "sapphire"]
SHAPES = ["diamond", "rounded", "clipped", "square"]


def copy_bezels(src):
    BEZEL.mkdir(parents=True, exist_ok=True)
    for d in DESIGNS:
        for s in SHAPES:
            shutil.copyfile(pathlib.Path(src) / "Bezels" / f"{d}_{s}.tga", BEZEL / f"{d}_{s}.tga")


def opening_mask(shape):
    """The transparent hole in the middle of the Astral bezel, flood-filled from the centre."""
    im = Image.open(BEZEL / f"astral_{shape}.tga").convert("RGBA")
    w, h = im.size
    a = im.split()[3].load()
    seen = [[False] * h for _ in range(w)]
    stack = [(w // 2, h // 2)]
    out = Image.new("RGBA", (w, h), (255, 255, 255, 0))
    px = out.load()
    while stack:
        x, y = stack.pop()
        if x < 0 or y < 0 or x >= w or y >= h or seen[x][y] or a[x, y] > 128:
            continue
        seen[x][y] = True
        px[x, y] = (255, 255, 255, 255)
        stack += [(x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)]
    # one pixel under the bezel's inner edge, so no gap shows between the picture and the frame
    grown = out.copy()
    gp = grown.load()
    for x in range(1, w - 1):
        for y in range(1, h - 1):
            if px[x, y][3] == 0 and any(px[x + dx, y + dy][3] for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                gp[x, y] = (255, 255, 255, 255)
    grown.save(BEZEL / f"mask_{shape}.tga")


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
    im.save(OUT / "map_ring17.tga")


if __name__ == "__main__":
    if len(sys.argv) > 1:
        copy_bezels(sys.argv[1])
    for s in SHAPES:
        opening_mask(s)
    ring()
    print("bezels, masks and the ring are in", OUT)
