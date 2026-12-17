# Pixel tests for the Starcut window cuts at several interface scales (14.0, Starcut idea 194). Every cut drawn by
# tools/starcut_window_cuts.py (Media/starcut/cut/<shape><depth>_mask, _edge, _bevel, _inner) is placed the way
# Skin.lua places it (ns.StarcutPixel and ns.StarcutSnap, run from Skin.lua itself with lua5.1) at the UI scales
# 0.64, 0.71, 0.8, 1.0 and 1.15 on 1080- and 1440-line screens, and drawn as the game draws it: the pictures sampled
# with bilinear filtering onto screen pixels, the mask's corner slice <depth> interface pixels across (not snapped),
# the rim, bevel and inner line on their snapped size. Then, against the same cut drawn unsnapped (as intended):
#   whole pixels   the mask's reach, each corner piece's size, the inner line's place, width and straight run are
#                  whole screen pixels (and the line at least one); the corner pieces within a pixel of their depth
#   depth          on rays from the window's corner (30, 45 and 60 degrees) the window starts within one pixel of
#                  where it should
#   rim, bevel,    each keeps its place against the cut on those rays, within one pixel
#   inner line
# A NOTE (not a failure) names cuts whose inner line, at the end of its corner piece, is off the straight line
# that carries on: that is in the art itself, the same at every scale.
# and the drawings are compared with the checksums kept in tests/starcut_scales.json.
#   python3 tests/starcut_scales.py              checks
#   python3 tests/starcut_scales.py --update     keeps the drawings as they are now (after a change on purpose)
#   python3 tests/starcut_scales.py --out DIR    also writes the drawings, eight times larger, one sheet per cut
# Run by pytest (tests/test_addon.py, test_starcut_scales), not by the release gate; run it after changing the cut
# art or how Skin.lua places it. Needs numpy, Pillow and lua5.1 (pytest skips it without them).
import hashlib, importlib.util, json, math, os, re, shutil, subprocess, sys
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
KEPT = os.path.join(HERE, 'starcut_scales.json')
SKIN = os.path.join(ROOT, 'FantasyGlassUI', 'Skin.lua')
ART = os.path.join(ROOT, 'FantasyGlassUI', 'Media', 'starcut', 'cut')
SCALES = (0.64, 0.71, 0.8, 1.0, 1.15)
SCREENS = (1080, 1440)
MID = 0.01                       # how far the mask's middle slice moves per screen pixel (a long window side)

spec = importlib.util.spec_from_file_location('starcut_window_cuts', os.path.join(ROOT, 'tools', 'starcut_window_cuts.py'))
cuts = importlib.util.module_from_spec(spec)
spec.loader.exec_module(cuts)


def lua_placements():
    """Skin.lua's own numbers: for each screen and scale, one screen pixel and the snapped placement of each depth;
    and which cuts the families wear (ns.StarcutCutLook over kinds, sizes and the Corner cut slider)."""
    lua = shutil.which('lua5.1') or shutil.which('lua')
    src = open(SKIN, encoding='utf-8').read()
    a, b = src.index('ns.STARCUT_CUTS = '), src.index('local function FramePixel(frame)')
    # (15.6) StarcutCutLook first asks the design table of Signature designs (SC_DESIGN, above this excerpt); with none
    # given it keeps the family's own cut, which is what is measured here.
    prog = 'local ns = {}\nlocal SC_DESIGN = {}\n' + src[a:b] + '''
print("OUT", CUT_OUT, CUT_INSET)
for _, h in ipairs({ %s }) do
  for _, s in ipairs({ %s }) do
    local px = ns.StarcutPixel(s, h)
    for _, d in ipairs(ns.STARCUT_DEPTHS) do
      print("PLACE", h, s, string.format("%%.17g", px), d, string.format("%%.17g %%.17g %%.17g %%.17g",
        ns.StarcutSnap(CUT_OUT, px), ns.StarcutSnap(d, px), ns.StarcutSnap(CUT_INSET, px), ns.StarcutSnap(1, px)))
    end
  end
end
for _, st in ipairs({ "GLASS", "FANTASY", "CELESTIAL" }) do
  for _, base in ipairs({ 6, 12, 18 }) do
    for _, sz in ipairs({ { "tip", 200, 40 }, { "window", 120, 90 }, { "window", 300, 200 }, { "window", 700, 560 } }) do
      local shape, d = ns.StarcutCutLook(st, sz[1], sz[2], sz[3], base)
      print("USE", st, base, sz[1], sz[2], shape, d, ns.StarcutInnerLine("HAIRLINE", sz[1], d, math.min(sz[2], sz[3]), false) and 1 or 0)
    end
  end
end
''' % (', '.join(map(str, SCREENS)), ', '.join(map(str, SCALES)))
    if lua:
        out = subprocess.run([lua, '-'], input=prog, capture_output=True, text=True, check=True).stdout
    else:                                                  # (no lua on the PATH, as on Windows: the same program in lupa)
        try:
            from lupa import LuaRuntime
        except ImportError:
            raise SystemExit('starcut_scales: needs lua5.1 on the PATH, or lupa (pip install lupa)')
        lines = []
        rt = LuaRuntime()
        rt.globals().print = lambda *a: lines.append('\t'.join(str(x) for x in a))
        rt.execute(prog)
        out = '\n'.join(lines) + '\n'
    place, used, outset = {}, {}, None
    for line in out.splitlines():
        f = line.split()
        if f[0] == 'OUT':
            outset = (float(f[1]), float(f[2]))
        elif f[0] == 'PLACE':
            h, s, px, d = int(f[1]), float(f[2]), float(f[3]), int(f[4])
            place[(h, s, d)] = dict(px=px, o=float(f[5]), size=float(f[6]), ins=float(f[7]), thick=float(f[8]))
        elif f[0] == 'USE':
            key = (f[5], int(f[6]))
            used.setdefault(key, set()).add('%s %s' % (f[1].lower(), f[3]))
            if f[7] == '1': used[key].add('inner line')
    return outset, place, used


def alpha(name):
    im = Image.open(os.path.join(ART, name + '.tga')).convert('RGBA')
    return np.asarray(im, dtype=np.float64)[:, :, 3] / 255.0


def coords(n_px, left, length, texels, slice_d=None):
    """Texel coordinate (for bilinear sampling) of each screen pixel centre along one axis, and whether it is on
    the picture. slice_d: the mask, whose corner slice of slice_d texels is `length` pixels and whose middle
    slice runs on beyond it."""
    c = np.arange(n_px) + 0.5 - left
    if slice_d is None:
        u = c / length * texels
        on = (c >= 0) & (c < length)
    else:
        u = np.where(c < length, c / length * slice_d, slice_d + (c - length) * MID)
        on = c >= 0
    return u, on


def sample(tex, ux, onx, uy, ony):
    n = tex.shape[0]

    def axis(u):
        t = np.clip(u - 0.5, 0, n - 1)
        i0 = np.floor(t).astype(int)
        i1 = np.minimum(i0 + 1, n - 1)
        return i0, i1, t - i0
    x0, x1, fx = axis(ux)
    y0, y1, fy = axis(uy)
    top = tex[y0][:, x0] * (1 - fx) + tex[y0][:, x1] * fx
    bot = tex[y1][:, x0] * (1 - fx) + tex[y1][:, x1] * fx
    out = top * (1 - fy)[:, None] + bot * fy[:, None]
    return out * ony[:, None] * onx[None, :]


def snap(v, px):
    """ns.StarcutSnap."""
    return max(px, math.floor(v / px + 0.5) * px)


def draw(shape, d, px, o_px, size_px, edge_at, inner_px=None):
    """The top-left corner on a screen patch: the window's visible shape (mask times the window), the rim, the
    bevel and the inner line. The window's edge is on screen pixel `edge_at`; the pieces start o_px before it."""
    n = int(math.ceil(max(size_px, inner_px or 0, d / px) + o_px)) + edge_at + 6
    left = edge_at - o_px
    base = '%s%d' % (shape, d)
    um, onm = coords(n, left, d / px, 64, slice_d=d)
    mask = sample(alpha(base + '_mask'), um, onm, um, onm)
    cover = np.clip(np.arange(n) + 1.0 - edge_at, 0, 1)                       # (the window itself starts at its edge)
    win = mask * cover[:, None] * cover[None, :]
    up, onp = coords(n, left, size_px, 32)
    parts = {k: sample(alpha(base + '_' + k), up, onp, up, onp) for k in ('edge', 'bevel')}
    inner = alpha(base + '_inner')                                             # (its piece may reach further: inner_extent)
    ui, oni = coords(n, left, inner_px or size_px, inner.shape[0])
    parts['inner'] = sample(inner, ui, oni, ui, oni)
    return win, parts


RAYS = (30, 45, 60)              # rays from the window's corner through the cut, in degrees from the top edge
STEP = 0.05


def along(img, x0, y0, deg, length):
    """The picture sampled (bilinear, between pixel centres) along a ray from (x0, y0), every STEP pixels."""
    t = np.arange(0, length, STEP)
    x = x0 + t * math.cos(math.radians(deg)) - 0.5
    y = y0 + t * math.sin(math.radians(deg)) - 0.5
    n = img.shape[0]
    xi, yi = np.clip(np.floor(x).astype(int), 0, n - 2), np.clip(np.floor(y).astype(int), 0, n - 2)
    fx, fy = np.clip(x - xi, 0, 1), np.clip(y - yi, 0, 1)
    v = (img[yi, xi] * (1 - fx) * (1 - fy) + img[yi, xi + 1] * fx * (1 - fy)
         + img[yi + 1, xi] * (1 - fx) * fy + img[yi + 1, xi + 1] * fx * fy)
    return t, v


def cross(t, v):
    """Where along the ray the window starts (its alpha passes one half)."""
    i = np.nonzero(v >= 0.5)[0]
    return float(t[i[0]]) if len(i) else None


def centre(t, v, lo, hi, least=0.05):
    m = (t >= lo) & (t <= hi)
    w = v[m]
    if w.sum() * STEP < least:
        return None
    return float((t[m] * w).sum() / w.sum())


def measure(win, parts, edge_at, d, px):
    """On each ray: where the cut is, and the rim's, bevel's and inner line's centres measured from it."""
    reach = d / px + 4
    out = {}
    for deg in RAYS:
        t, v = along(win, edge_at, edge_at, deg, reach * 1.5)
        c = cross(t, v)
        if c is None:
            continue
        out['cut%d' % deg] = c
        for name, lo, hi in (('rim', -2, 3), ('bevel', -1, 6), ('inner', 0, 10)):     # (in interface pixels)
            part = parts['edge' if name == 'rim' else name]
            tt, vv = along(part, edge_at, edge_at, deg, reach * 1.5)
            m = centre(tt, vv, c + lo / px, c + hi / px)
            if m is not None:
                out['%s%d' % (name, deg)] = m - c
    return out


def check(shape, d, pl, outset, used):
    px, o, size, ins, thick = pl['px'], pl['o'], pl['size'], pl['ins'], pl['thick']
    bad, worst = [], dict(depth=0.0, rim=0.0, bevel=0.0, inner=0.0)
    isize = snap(cuts.inner_extent(shape, d), px)
    whole = dict(reach=o / px, size=size / px, inset=ins / px, line=thick / px, run=(isize - o) / px, inner=isize / px)
    for k, v in whole.items():
        if abs(v - round(v)) > 1e-6:
            bad.append('%s is %.3f screen pixels, not a whole number' % (k, v))
    if round(thick / px) < 1:
        bad.append('the inner line is under one screen pixel')
    edge_at = int(math.ceil(outset[0] / px)) + 3
    o_px, size_px = round(o / px), round(size / px)
    if abs(size_px - d / px) > 1:
        bad.append('the corner pieces are %d pixels, intended %.2f' % (size_px, d / px))
    win, parts = draw(shape, d, px, o_px, size_px, edge_at, round(isize / px))   # as placed
    iwin, iparts = draw(shape, d, px, outset[0] / px, d / px, edge_at, cuts.inner_extent(shape, d) / px)   # unsnapped: the intended drawing
    got, want = measure(win, parts, edge_at, d, px), measure(iwin, iparts, edge_at, d, px)
    for k in sorted(want):
        if k not in got:
            if k.startswith('bevel') and d < 8 or k.startswith('inner') and d < 8:
                continue
            bad.append('%s: missing as placed' % k)
            continue
        off = abs(got[k] - want[k])
        group = 'depth' if k.startswith('cut') else re.sub(r'\d+$', '', k)
        if group in worst:
            worst[group] = max(worst[group], off)
        if off > 1:
            what = 'the cut' if group == 'depth' else 'the ' + group
            bad.append('%s is %.2f pixels from its intended place (%s)' % (what, off, k))
    shot = np.stack([win, parts['edge'], parts['bevel'], parts['inner']])
    return bad, worst, shot


def design_jog(shape, d):
    """At one screen pixel to one interface pixel: how far the inner line, where its corner piece ends, is from
    the straight line that carries on (a jog drawn into the art, the same at every scale)."""
    inner = alpha('%s%d_inner' % (shape, d))
    n = inner.shape[0]
    col = inner[:, n - 1]
    if col.sum() < 0.05:
        return None
    k = n / float(cuts.inner_extent(shape, d))
    return float(((np.arange(n) + 0.5) / k * col).sum() / col.sum()) - (cuts.INNER + cuts.INNER_W / 2.0)


def checksum(shot):
    return hashlib.sha1(np.round(shot * 255).astype(np.uint8).tobytes()).hexdigest()[:16]


def picture(shot, zoom=8):
    win, edge, bevel, inner = shot
    rgb = np.zeros(win.shape + (3,))
    rgb += win[..., None] * np.array([40, 44, 60]) / 255.0
    for a, c in ((bevel, (120, 140, 200)), (inner, (90, 200, 230)), (edge, (235, 215, 150))):
        a = a[..., None]
        rgb = rgb * (1 - a) + a * np.array(c) / 255.0
    im = Image.fromarray(np.clip(rgb * 255 + 0.5, 0, 255).astype(np.uint8), 'RGB')
    return im.resize((im.width * zoom, im.height * zoom), Image.NEAREST)


def main(argv):
    outset, place, used = lua_placements()
    pairs = [(s, d) for s in ('chamfer', 'notch', 'soft') for d in cuts.DEPTHS if not (s == 'notch' and d < cuts.NOTCH_FROM)]
    now, problems, shots, worst_all = {}, [], {}, {}
    for shape, d in pairs:
        for h in SCREENS:
            for s in SCALES:
                key = '%s%d @%s/%d' % (shape, d, s, h)
                bad, worst, shot = check(shape, d, place[(h, s, d)], outset, used)
                now[key] = checksum(shot)
                shots[key] = shot
                for line in bad:
                    problems.append('%s (%s): %s' % (key, ', '.join(sorted(used.get((shape, d), {'not worn'}))), line))
                for k, v in worst.items():
                    worst_all[k] = max(worst_all.get(k, 0.0), v)
    if '--out' in argv:
        out = argv[argv.index('--out') + 1]
        os.makedirs(out, exist_ok=True)
        for shape, d in pairs:
            ims = [picture(shots['%s%d @%s/%d' % (shape, d, s, h)]) for h in SCREENS for s in SCALES]
            sheet = Image.new('RGB', (sum(i.width for i in ims) + 8 * (len(ims) + 1), max(i.height for i in ims) + 16), (18, 18, 22))
            x = 8
            for i in ims:
                sheet.paste(i, (x, 8)); x += i.width + 8
            sheet.save(os.path.join(out, 'scales-%s%d.png' % (shape, d)))
        print('pictures in', out)
    if '--update' in argv:
        with open(KEPT, 'w', encoding='utf-8') as f:
            json.dump(dict(sorted(now.items())), f, indent=1)
            f.write('\n')
        print('kept', len(now), 'drawings in', KEPT)
    else:
        kept = json.load(open(KEPT, encoding='utf-8')) if os.path.exists(KEPT) else {}
        for k in sorted(now):
            if k not in kept:
                problems.append(k + ': no kept drawing (python3 tests/starcut_scales.py --update)')
            elif kept[k] != now[k]:
                problems.append(k + ': looks different from its kept drawing (on purpose? python3 tests/starcut_scales.py --update)')
        for k in sorted(set(kept) - set(now)):
            problems.append(k + ': has a kept drawing but is no longer drawn')
    for shape, d in pairs:
        if d < 8:
            continue
        j = design_jog(shape, d)
        if j is None or abs(j) > 0.5:
            print('NOTE %s%d: the inner line ends its corner piece %s the straight line it runs into, at every scale '
                  '(the art: tools/starcut_window_cuts.py draws it over %d pixels, inner_extent)'
                  % (shape, d, 'without reaching' if j is None else '%.1f pixels off' % j, cuts.inner_extent(shape, d)))
    for line in problems:
        print('FAIL', line)
    print('starcut scales: %d cuts x %d scales x %d screens; worst: depth %.2f px, rim %.2f, bevel %.2f, inner line %.2f; %s'
          % (len(pairs), len(SCALES), len(SCREENS), worst_all.get('depth', 0), worst_all.get('rim', 0),
             worst_all.get('bevel', 0), worst_all.get('inner', 0), 'all good' if not problems else '%d problems' % len(problems)))
    return 1 if problems else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
