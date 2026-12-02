# Draws Media/starcut/badges.tga (14.0, Starcut ideas 148, 153-160, 168): sixteen small signs for the diamonds on
# party frames, raid cells, aura icons and nameplates, on one sheet of 512x128 (8 columns by 2 rows of 64x64 cells).
# White with alpha, tinted in the game. The order of the cells is ns.BADGE_CELLS in FantasyGlassUI/StarcutInfo.lua.
#   python3 tools/starcut_badges.py
import os, math
from PIL import Image, ImageDraw
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'FantasyGlassUI', 'Media', 'starcut', 'badges.tga')
C = 64                                   # one cell
K = 4                                    # drawn 4x larger, then scaled down
COLS, ROWS = 8, 2


def P(x, y): return (x * K, y * K)


def cell():
    im = Image.new('L', (C * K, C * K), 0)
    return im, ImageDraw.Draw(im)


def tank():                               # a shield
    im, d = cell()
    d.polygon([P(12, 10), P(52, 10), P(52, 32), P(32, 56), P(12, 32)], fill=255)
    d.polygon([P(19, 17), P(45, 17), P(45, 30), P(32, 46), P(19, 30)], fill=0)
    d.rectangle([P(29, 17), P(35, 46)], fill=255)
    return im


def healer():                             # a plain cross
    im, d = cell()
    d.rectangle([P(24, 8), P(40, 56)], fill=255)
    d.rectangle([P(8, 24), P(56, 40)], fill=255)
    return im


def damage():                             # a sword, point up to the right
    im, d = cell()
    d.polygon([P(54, 8), P(56, 20), P(30, 46), P(20, 36), P(44, 10)], fill=255)      # the blade
    d.line([P(13, 29), P(37, 53)], fill=255, width=7 * K)                              # the guard
    d.line([P(22, 44), P(10, 56)], fill=255, width=8 * K)                              # the grip
    return im


def leader():                             # a crown
    im, d = cell()
    d.polygon([P(8, 48), P(8, 18), P(21, 32), P(32, 10), P(43, 32), P(56, 18), P(56, 48)], fill=255)
    d.rectangle([P(8, 50), P(56, 56)], fill=255)
    return im


def assist():                             # two chevrons: second in command
    im, d = cell()
    for y in (10, 30):
        d.polygon([P(32, y), P(56, y + 16), P(56, y + 26), P(32, y + 10), P(8, y + 26), P(8, y + 16)], fill=255)
    return im


def ready():                              # a check mark
    im, d = cell()
    d.line([P(9, 34), P(25, 50), P(55, 14)], fill=255, width=10 * K, joint='curve')
    return im


def notready():                           # a cross
    im, d = cell()
    d.line([P(12, 12), P(52, 52)], fill=255, width=10 * K)
    d.line([P(52, 12), P(12, 52)], fill=255, width=10 * K)
    return im


def waiting():                            # a question mark
    im, d = cell()
    d.arc([P(16, 6), P(48, 36)], 180, 90, fill=255, width=9 * K)
    d.line([P(32, 32), P(32, 43)], fill=255, width=9 * K)
    d.ellipse([P(26, 48), P(38, 60)], fill=255)
    return im


def summon():                             # a gate ring with an arrow coming down through it
    im, d = cell()
    d.arc([P(8, 8), P(56, 56)], 300, 240, fill=255, width=7 * K)
    d.rectangle([P(28, 4), P(36, 30)], fill=255)
    d.polygon([P(18, 28), P(46, 28), P(32, 46)], fill=255)
    return im


def resurrect():                          # an ankh
    im, d = cell()
    d.ellipse([P(20, 4), P(44, 30)], outline=255, width=7 * K)
    d.rectangle([P(28, 28), P(36, 60)], fill=255)
    d.rectangle([P(12, 32), P(52, 40)], fill=255)
    return im


def phase():                              # two rings, one behind the other: in another phase
    im, d = cell()
    d.ellipse([P(6, 14), P(40, 48)], outline=255, width=6 * K)
    d.ellipse([P(24, 14), P(58, 48)], outline=150, width=6 * K)
    return im


def dead():                               # a skull
    im, d = cell()
    d.ellipse([P(10, 6), P(54, 46)], fill=255)
    d.rectangle([P(21, 40), P(43, 56)], fill=255)
    d.ellipse([P(17, 20), P(29, 34)], fill=0)
    d.ellipse([P(35, 20), P(47, 34)], fill=0)
    d.polygon([P(32, 34), P(28, 42), P(36, 42)], fill=0)
    for x in (27, 32, 37):
        d.line([P(x, 48), P(x, 56)], fill=0, width=2 * K)
    return im


def offline():                            # a ring with a bar through it: not here
    im, d = cell()
    d.ellipse([P(8, 8), P(56, 56)], outline=255, width=7 * K)
    d.line([P(16, 48), P(48, 16)], fill=255, width=7 * K)
    return im


def quest():                              # an exclamation mark
    im, d = cell()
    d.polygon([P(25, 6), P(39, 6), P(36, 40), P(28, 40)], fill=255)
    d.ellipse([P(25, 46), P(39, 60)], fill=255)
    return im


def crown():                              # a low three-pointed crown for a boss's debuff: sits on the top edge
    im, d = cell()
    d.polygon([P(4, 60), P(4, 30), P(18, 44), P(32, 20), P(46, 44), P(60, 30), P(60, 60)], fill=255)
    for x, y in ((4, 26), (32, 15), (60, 26)):
        d.ellipse([P(x - 4, y - 4), P(x + 4, y + 4)], fill=255)
    return im


def focus():                              # a diamond within a diamond: your focus
    im, d = cell()
    d.polygon([P(32, 4), P(60, 32), P(32, 60), P(4, 32)], fill=255)
    d.polygon([P(32, 14), P(50, 32), P(32, 50), P(14, 32)], fill=0)
    d.polygon([P(32, 23), P(41, 32), P(32, 41), P(23, 32)], fill=255)
    return im


CELLS = [tank, healer, damage, leader, assist, ready, notready, waiting,
         summon, resurrect, phase, dead, offline, quest, crown, focus]


def sheet():
    out = Image.new('RGBA', (C * COLS, C * ROWS), (255, 255, 255, 0))
    for i, fn in enumerate(CELLS):
        a = fn().resize((C, C), Image.LANCZOS)
        # (a clear pixel all round each cell, so a neighbour never bleeds in when the game scales it down)
        inner = a.resize((C - 4, C - 4), Image.LANCZOS)
        a = Image.new('L', (C, C), 0); a.paste(inner, (2, 2))
        tile = Image.new('RGBA', (C, C), (255, 255, 255, 0)); tile.putalpha(a)
        out.paste(tile, ((i % COLS) * C, (i // COLS) * C))
    return out


if __name__ == '__main__':
    im = sheet()
    im.save(OUT, compression=None)
    print('wrote', OUT, im.size)
