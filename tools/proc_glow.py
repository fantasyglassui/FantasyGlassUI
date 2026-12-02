# Draws Media/proc_glow.tga (14.0, idea 181): the glow round an action button whose ability is lit up by a proc,
# white with alpha (tinted in the accent in the game), 64x64. The button sits in the middle 40x40 (12 pixels of
# glow on every side): a bright line hugging its edge and a soft light fading outward; the middle is empty.
#   python3 tools/proc_glow.py [preview_dir]
import os, sys, math
from PIL import Image, ImageFilter
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MEDIA = os.path.join(ROOT, 'FantasyGlassUI', 'Media')
S, IN = 64, 12                                   # size, glow width outside the button

def draw():
    a = Image.new('L', (S, S), 0); px = a.load()
    lo, hi = IN, S - IN                           # the button's edge
    for y in range(S):
        for x in range(S):
            cx, cy = x + 0.5, y + 0.5
            dx = max(lo - cx, 0, cx - hi); dy = max(lo - cy, 0, cy - hi)
            d = math.hypot(dx, dy)                # distance outside the button (0 inside)
            inside = min(cx - lo, hi - cx, cy - lo, hi - cy)
            if d == 0:
                v = 255 * max(0.0, 1 - inside / 3.0) if inside < 3 else 0    # a bright line just inside the edge
            else:
                v = 255 * math.exp(-(d / 5.0) ** 1.4)                       # the light outward
            px[x, y] = max(0, min(255, int(v)))
    a = a.filter(ImageFilter.GaussianBlur(0.6))
    im = Image.new('RGBA', (S, S), (255, 255, 255, 0)); im.putalpha(a)
    return im

def preview(out, im):
    os.makedirs(out, exist_ok=True)
    for name, bg in (('dark', (18, 20, 26)), ('light', (225, 222, 212))):
        sheet = Image.new('RGB', (420, 140), bg); x = 10
        for size, col in ((36, (90, 170, 255)), (44, (255, 200, 80)), (64, (200, 120, 255)), (36, (120, 230, 140))):
            g = im.resize((int(size * S / 40),) * 2, Image.BILINEAR)
            btn = Image.new('RGB', (size, size), (60, 52, 40))
            off = (int(size * S / 40) - size) // 2
            sheet.paste(btn, (x + off, 30 + off))
            tint = Image.new('RGB', g.size, col)
            sheet.paste(tint, (x, 30), g)
            x += int(size * S / 40) + 10
        sheet.save(os.path.join(out, 'proc_glow_%s.png' % name))

if __name__ == '__main__':
    im = draw()
    im.save(os.path.join(MEDIA, 'proc_glow.tga'), compression=None)
    if len(sys.argv) > 1: preview(sys.argv[1], im)
