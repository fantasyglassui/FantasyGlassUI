# Draws the Fantasy material tiles (14.0, idea 11) beside Media/panel.tga (leather): 128x128, grey, seamless,
# the same brightness range as panel.tga (about 87..159), so each sits at the theme's grain strength.
# panel_wood, panel_stone, panel_metal, panel_bark, panel_vellum.   python3 tools/materials.py
import os, math
import numpy as np
from PIL import Image, ImageFilter
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MEDIA = os.path.join(ROOT, 'FantasyGlassUI', 'Media')
N = 128
rng = np.random.default_rng(14)

def noise(rx, ry=None):
    """Seamless smooth noise: white noise blurred by a Gaussian (rx across, ry down) in frequency space,
    which wraps at the edges by itself."""
    ry = rx if ry is None else ry
    f = np.fft.fftfreq(N)
    FX, FY = np.meshgrid(f, f)
    g = np.exp(-2 * (math.pi ** 2) * ((FX * rx) ** 2 + (FY * ry) ** 2))
    return np.real(np.fft.ifft2(np.fft.fft2(rng.standard_normal((N, N))) * g))

def norm(a, lo=87, hi=159):
    a = (a - a.min()) / (a.max() - a.min() + 1e-9)
    return lo + a * (hi - lo)

X, Y = np.meshgrid(np.arange(N), np.arange(N))
def wood():
    warp = norm(noise(10), -1, 1) * 6
    rings = np.sin((Y + warp) * 2 * math.pi / 16 * 1.0) * 0.6 + np.sin((Y + warp * 0.5) * 2 * math.pi / 8) * 0.25
    return norm(rings + norm(noise(6, 0.6), -1, 1) * 0.5)
def stone():
    return norm(norm(noise(8), -1, 1) * 1.2 + norm(noise(2), -1, 1) * 0.6 + (rng.random((N, N)) > 0.985) * -2.5)
def metal():
    return norm(norm(noise(20, 0.5), -1, 1) * 1.0 + norm(noise(14), -1, 1) * 0.4)
def bark():
    warp = norm(noise(6), -1, 1) * 5
    ridges = np.abs(np.sin((X + warp) * 2 * math.pi / 12)) ** 0.6
    return norm(ridges * 1.2 + norm(noise(0.8, 8), -1, 1) * 0.6)
def vellum():
    return norm(norm(noise(16), -1, 1) * 1.0 + norm(noise(3), -1, 1) * 0.3 + norm(noise(6, 0.5), -1, 1) * 0.2, 105, 150)

if __name__ == '__main__':
    for name, fn in (('panel_wood', wood), ('panel_stone', stone), ('panel_metal', metal), ('panel_bark', bark), ('panel_vellum', vellum)):
        g = np.clip(fn(), 0, 255).astype(np.uint8)
        img = Image.merge('RGBA', [Image.fromarray(g)] * 3 + [Image.new('L', (N, N), 255)])
        img.save(os.path.join(MEDIA, name + '.tga'))
        print('wrote', name, int(g.min()), int(g.max()))
