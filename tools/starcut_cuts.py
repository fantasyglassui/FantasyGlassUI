# Draws the window masks for Starcut's other corner cuts (14.0, the "Corner cut on windows" slider), beside
# Media/starcut/window_cut.tga (a 12 pixel cut) and tip_cut.tga (6) and drawn the same way: white, solid, each
# corner cut away along a diagonal with one softened step. The game draws them in nine slices, so 64x64 is enough.
#   cut_9, cut_15, cut_18   a 9, 15 and 18 pixel cut
#   python3 tools/starcut_cuts.py
import os
import numpy as np
from PIL import Image
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MEDIA = os.path.join(ROOT, 'FantasyGlassUI', 'Media', 'starcut')
N = 64

def cut(size):
    v = np.arange(N)
    x, y = np.meshgrid(v, v)
    fx, fy = np.minimum(x, N - 1 - x), np.minimum(y, N - 1 - y)      # how far in from the nearest corner
    d = fx + fy
    a = np.where(d >= size, 255, np.where(d == size - 1, 104, 0))    # (window_cut's own edge: one step at 104)
    return a.astype('uint8')

def save(name, a):
    out = Image.new('RGBA', (N, N), (255, 255, 255, 0))
    out.putalpha(Image.fromarray(a, 'L'))
    out.save(os.path.join(MEDIA, name + '.tga'))

if __name__ == '__main__':
    for size in (9, 15, 18):
        save('cut_%d' % size, cut(size)); print('wrote cut_%d' % size)
