#!/usr/bin/env python3
"""(17.0) The add-on's art as BLP2 with DXT compression, the game's own texture format.

    python3 tools/art_blp.py convert [FILE.tga ...]   convert (default: every .tga of the add-on folders that can be)
    python3 tools/art_blp.py check   [FILE.blp ...]   decode every .blp again (our decoder and Pillow's) and check it
    python3 tools/art_blp.py plan                     list what convert would do, without writing anything

What is written (BLP2, exactly as the client reads it):
    "BLP2", uint32 type = 1, uint8 compression = 2 (DXT), uint8 alpha depth (0, 1 or 8), uint8 alpha type
    (0 = DXT1, 7 = DXT5), uint8 has_mips = 1, uint32 width, uint32 height, uint32 mip offsets[16],
    uint32 mip sizes[16], uint32 palette[256] (unused by DXT, zero), then the mip levels, largest first, down to 1x1.
    DXT1 for art with no alpha (alpha depth 0) or 1-bit alpha (alpha depth 1, transparent texels black, used only when
    the transparent texels next to opaque ones are black already, so edges do not darken); DXT5 for real alpha.

What stays .tga (and why), see keep_reason(): sizes that are not powers of two of at least 4 (padding would change how
the art is drawn), files the TOCs name (the add-on list's icon), art whose decoded copy is not close enough to the
original (PSNR below MIN_PSNR colour / MIN_PSNR_ALPHA alpha), and KEEP below (art the tests measure texel by texel).

The reference rule (see tests/fgui_dev/art17.lua): a file converted to .blp is always named WITHOUT an extension in
Lua ("...\\Media\\stars", never "...\\stars.tga"). The client finds an extension-less path as .blp or .tga, so
the same string works on WoW: Forever and retail, and for art left as .tga. New or redrawn art (every tools/*.py
that draws art writes a .tga): run `python3 tools/art_blp.py convert path/to/new.tga` (or `convert` alone for every
.tga), and name it without an extension. A redrawn .tga replaces its old .blp; tests/fgui_dev/art17.lua fails while a
.tga and a .blp of one name are both there.
"""
import math
import os
import struct
import sys

import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FOLDERS = ("FantasyGlassUI", "FantasyGlassUI_Options", "FantasyGlassUI_Locales", "FantasyGlassUI_Remastered",
           "FantasyGlassUI_Remastered_Options", "FantasyGlassUI_Remastered_Locales", "FantasyGlassUI_Planner",
           "FantasyGlassUI_Gold", "FantasyGlassUI_Analytics", "FantasyGlassUI_Workbench")
MIN_PSNR = 35.0          # colour (premultiplied by alpha: what is seen), dB
MIN_PSNR_ALPHA = 38.0    # alpha, dB
# Art kept as .tga on purpose (relative to ROOT, forward slashes): prefix match.
KEEP = {
    "FantasyGlassUI/Media/icon.tga": "named with its extension by every TOC (## IconTexture), read by the add-on list",
    "FantasyGlassUI/Media/starcut/cut/": "the Starcut window cuts: tests/starcut_scales.py measures their alpha texel by texel",
}
HEADER = 4 + 4 + 4 + 8 + 64 + 64 + 1024    # 1172 bytes


# ----------------------------------------------------------------------------------------------------------------
# TGA / image helpers
# ----------------------------------------------------------------------------------------------------------------
def load_rgba(path):
    from PIL import Image
    with Image.open(path) as im:
        return np.asarray(im.convert("RGBA"), dtype=np.uint8).copy()


def open_source(path):
    """A picture the art tools draw from, as a PIL image: the .tga if it is there; once converted, the original .tga
    from git history (lossless: the .blp is only the shipped copy); failing that, the .blp decoded."""
    import subprocess
    from PIL import Image
    if os.path.exists(path) or not str(path).lower().endswith(".tga"):
        return Image.open(path)
    r = rel(path)
    try:
        sha = subprocess.run(["git", "log", "-1", "--format=%H", "--diff-filter=D", "--", r], cwd=ROOT,
                             capture_output=True, text=True, check=True).stdout.strip()
        if sha:
            import io
            data = subprocess.run(["git", "show", sha + "^:" + r], cwd=ROOT, capture_output=True, check=True).stdout
            return Image.open(io.BytesIO(data))
    except (OSError, subprocess.CalledProcessError):
        pass
    blp = str(path)[:-4] + ".blp"
    return Image.fromarray(decode_blp(open(blp, "rb").read()), "RGBA")


def is_pot(n):
    return n >= 4 and n & (n - 1) == 0


def rel(path):
    return os.path.relpath(os.path.abspath(path), ROOT).replace(os.sep, "/")


def mip_chain(rgba):
    """Every level down to 1x1: a 2x2 box filter on premultiplied colour (so clear texels lend no colour)."""
    levels = [rgba]
    cur = rgba.astype(np.float64)
    while cur.shape[0] > 1 or cur.shape[1] > 1:
        a = cur[..., 3:4] / 255.0
        pre = np.concatenate([cur[..., :3] * a, cur[..., 3:4]], axis=2)
        h, w = pre.shape[:2]
        if h > 1:
            pre = (pre[0::2] + pre[1::2]) / 2.0
        if w > 1:
            pre = (pre[:, 0::2] + pre[:, 1::2]) / 2.0
        a = pre[..., 3:4] / 255.0
        rgb = np.where(a > 0, pre[..., :3] / np.maximum(a, 1e-9), 0.0)
        cur = np.concatenate([rgb, pre[..., 3:4]], axis=2)
        levels.append(np.clip(np.rint(cur), 0, 255).astype(np.uint8))
    return levels


def blocks_of(img):
    """(N, 16, C) texels of each 4x4 block, row-major, the edge repeated for levels under 4 texels."""
    h, w, c = img.shape
    bh, bw = max(1, (h + 3) // 4), max(1, (w + 3) // 4)
    ys = np.minimum(np.arange(bh * 4), h - 1)
    xs = np.minimum(np.arange(bw * 4), w - 1)
    pad = img[ys][:, xs]
    b = pad.reshape(bh, 4, bw, 4, c).transpose(0, 2, 1, 3, 4).reshape(bh * bw, 16, c)
    return b, bh, bw


# ----------------------------------------------------------------------------------------------------------------
# The DXT encoder
# ----------------------------------------------------------------------------------------------------------------
def _expand(q):
    """565 endpoints (N, 3) ints -> 8-bit (N, 3) ints, as the hardware expands them."""
    r, g, b = q[:, 0], q[:, 1], q[:, 2]
    return np.stack([(r << 3) | (r >> 2), (g << 2) | (g >> 4), (b << 3) | (b >> 2)], axis=1)


def _quant(e):
    e = np.clip(e, 0, 255)
    return np.stack([np.rint(e[:, 0] * 31 / 255), np.rint(e[:, 1] * 63 / 255), np.rint(e[:, 2] * 31 / 255)],
                    axis=1).astype(np.int64)


_LIM = np.array([31, 63, 31])


def _palette(q0, q1, three):
    """(N, 4, 3) palette of quantised endpoints; three: (N,) bool, the 3-colour (punch-through) mode."""
    c0, c1 = _expand(q0), _expand(q1)
    p2 = np.where(three[:, None], (c0 + c1) // 2, (2 * c0 + c1) // 3)
    p3 = np.where(three[:, None], 0, (c0 + 2 * c1) // 3)
    return np.stack([c0, c1, p2, p3], axis=1).astype(np.float64)


def _assign(px, w, pal, three, clear):
    """Nearest palette entry of each texel and the weighted squared error. clear: (N, 16) texels that must be
    index 3 (transparent, 3-colour mode only)."""
    d = ((px[:, :, None, :] - pal[:, None, :, :]) ** 2).sum(axis=3)          # (N, 16, 4)
    d[:, :, 3] = np.where(three[:, None], np.inf, d[:, :, 3])               # index 3 is transparent in that mode
    idx = d.argmin(axis=2)
    err = np.take_along_axis(d, idx[..., None], axis=2)[..., 0]
    idx = np.where(clear, 3, idx)
    err = np.where(clear, 0.0, err)
    return idx, (err * w).sum(axis=1)


def _lsq(px, w, idx, three):
    """Least-squares endpoints for fixed indices."""
    t4 = np.array([1.0, 0.0, 2 / 3, 1 / 3])
    t3 = np.array([1.0, 0.0, 0.5, 0.0])
    t = np.where(three[:, None], t3[idx], t4[idx])
    ww = np.where(three[:, None] & (idx == 3), 0.0, w)
    s = 1 - t
    A = (ww * t * t).sum(1)
    B = (ww * t * s).sum(1)
    C = (ww * s * s).sum(1)
    X0 = (ww[..., None] * t[..., None] * px).sum(1)
    X1 = (ww[..., None] * s[..., None] * px).sum(1)
    det = A * C - B * B
    ok = np.abs(det) > 1e-9
    det = np.where(ok, det, 1.0)
    e0 = (C[:, None] * X0 - B[:, None] * X1) / det[:, None]
    e1 = (A[:, None] * X1 - B[:, None] * X0) / det[:, None]
    return e0, e1, ok


def _single_tables():
    """For each 8-bit value, the 5/6-bit endpoint pair whose 2/3 mix (index 2 of the 4-colour mode) is closest."""
    out = {}
    for bits in (5, 6):
        top = (1 << bits) - 1
        ex = np.array([(v << (8 - bits)) | (v >> (2 * bits - 8)) for v in range(top + 1)])
        mix = (2 * ex[:, None] + ex[None, :]) // 3                         # [a, b] -> value
        best = np.zeros((256, 2), dtype=np.int64)
        for v in range(256):
            e = np.abs(mix - v) * 100 + np.abs(ex[:, None] - ex[None, :])   # prefer close endpoints
            a, b = np.unravel_index(e.argmin(), e.shape)
            best[v] = (a, b)
        out[bits] = best
    return out


_TABLES = None


def encode_colour(px, w, three_mask, clear):
    """Colour blocks: px (N,16,3) float 0..255, w (N,16) weights, three_mask (N,) use the 3-colour mode (blocks with
    transparent texels of DXT1 with 1-bit alpha), clear (N,16) the transparent texels. Returns (N, 8) uint8."""
    global _TABLES
    if _TABLES is None:
        _TABLES = _single_tables()
    n = px.shape[0]
    w = np.maximum(w, 0.0)
    wsum = np.maximum(w.sum(1), 1e-9)
    mean = (w[..., None] * px).sum(1) / wsum[:, None]
    # principal axis (power iteration on the weighted covariance)
    d = px - mean[:, None, :]
    cov = np.einsum("ni,nij,nik->njk", w, d, d)
    axis = np.tile(np.array([0.577, 0.577, 0.577]), (n, 1))
    for _ in range(8):
        axis = np.einsum("njk,nk->nj", cov, axis)
        norm = np.linalg.norm(axis, axis=1)
        axis = np.where(norm[:, None] > 1e-9, axis / np.maximum(norm, 1e-9)[:, None], np.array([0.577, 0.577, 0.577]))
    proj = (d * axis[:, None, :]).sum(2)
    big = np.where(w > 0, proj, -np.inf).max(1)
    small = np.where(w > 0, proj, np.inf).min(1)
    big = np.where(np.isfinite(big), big, 0.0)
    small = np.where(np.isfinite(small), small, 0.0)
    e0 = mean + axis * big[:, None]
    e1 = mean + axis * small[:, None]
    best_q0, best_q1 = _quant(e0), _quant(e1)
    best_idx, best_err = _assign(px, w, _palette(best_q0, best_q1, three_mask), three_mask, clear)

    def consider(q0, q1):
        nonlocal best_q0, best_q1, best_idx, best_err
        q0 = np.clip(q0, 0, _LIM)
        q1 = np.clip(q1, 0, _LIM)
        idx, err = _assign(px, w, _palette(q0, q1, three_mask), three_mask, clear)
        better = err < best_err - 1e-9
        best_q0 = np.where(better[:, None], q0, best_q0)
        best_q1 = np.where(better[:, None], q1, best_q1)
        best_idx = np.where(better[:, None], idx, best_idx)
        best_err = np.where(better, err, best_err)

    # the single-colour fit of the mean (exact for flat blocks and smooth gradients)
    m = np.clip(np.rint(mean), 0, 255).astype(np.int64)
    s0 = np.stack([_TABLES[5][m[:, 0], 0], _TABLES[6][m[:, 1], 0], _TABLES[5][m[:, 2], 0]], axis=1)
    s1 = np.stack([_TABLES[5][m[:, 0], 1], _TABLES[6][m[:, 1], 1], _TABLES[5][m[:, 2], 1]], axis=1)
    consider(s0, s1)
    consider(_quant(mean), _quant(mean))
    # least-squares refinement from the best so far
    for _ in range(3):
        l0, l1, ok = _lsq(px, w, best_idx, three_mask)
        q0 = np.where(ok[:, None], _quant(l0), best_q0)
        q1 = np.where(ok[:, None], _quant(l1), best_q1)
        consider(q0, q1)
    # a local search: each endpoint channel one step up or down, while it helps
    for _ in range(2):
        for end in (0, 1):
            for ch in range(3):
                for step in (-1, 1):
                    q0, q1 = best_q0.copy(), best_q1.copy()
                    (q0 if end == 0 else q1)[:, ch] += step
                    consider(q0, q1)
    q0, q1, idx = best_q0, best_q1, best_idx
    c0 = (q0[:, 0] << 11) | (q0[:, 1] << 5) | q0[:, 2]
    c1 = (q1[:, 0] << 11) | (q1[:, 1] << 5) | q1[:, 2]
    # the mode is read from the order of the endpoints: c0 > c1 four colours, c0 <= c1 three and transparent
    four = ~three_mask
    swap = np.where(four, c0 < c1, c0 > c1)
    c0, c1 = np.where(swap, c1, c0), np.where(swap, c0, c1)
    remap4 = np.array([1, 0, 3, 2])
    remap3 = np.array([1, 0, 2, 3])
    idx = np.where(swap[:, None], np.where(four[:, None], remap4[idx], remap3[idx]), idx)
    same = four & (c0 == c1)            # one colour: every index 0 (index 3 would be transparent black)
    idx = np.where(same[:, None], 0, idx)
    bits = (idx.astype(np.uint64) << (2 * np.arange(16, dtype=np.uint64))).sum(1).astype(np.uint32)
    out = np.zeros((n, 8), dtype=np.uint8)
    out[:, 0], out[:, 1] = c0 & 255, c0 >> 8
    out[:, 2], out[:, 3] = c1 & 255, c1 >> 8
    for k in range(4):
        out[:, 4 + k] = (bits >> (8 * k)) & 255
    return out


def _alpha_palette(a0, a1):
    a0 = a0.astype(np.int64)
    a1 = a1.astype(np.int64)
    eight = a0 > a1
    pal = np.zeros((a0.shape[0], 8), dtype=np.int64)
    pal[:, 0], pal[:, 1] = a0, a1
    for i in range(2, 8):
        p8 = ((8 - i) * a0 + (i - 1) * a1) // 7
        p6 = ((6 - i) * a0 + (i - 1) * a1) // 5 if i < 6 else (0 if i == 6 else 255)
        pal[:, i] = np.where(eight, p8, p6)
    return pal


def encode_alpha(al):
    """DXT5 alpha blocks: al (N,16) 0..255. Returns (N, 8) uint8."""
    al = al.astype(np.int64)
    n = al.shape[0]
    best = None

    def fit(a0, a1):
        a0 = np.clip(a0, 0, 255)
        a1 = np.clip(a1, 0, 255)
        pal = _alpha_palette(a0, a1)
        d = np.abs(al[:, :, None] - pal[:, None, :])
        idx = d.argmin(2)
        err = (np.take_along_axis(d, idx[..., None], 2)[..., 0] ** 2).sum(1)
        return a0, a1, idx, err

    def consider(a0, a1):
        nonlocal best
        cand = fit(a0, a1)
        if best is None:
            best = cand
            return
        better = cand[3] < best[3]
        best = tuple(np.where(better[:, None], c, b) if c.ndim == 2 else np.where(better, c, b)
                     for c, b in zip(cand, best))

    hi, lo = al.max(1), al.min(1)
    consider(hi, lo)                                         # eight values between the extremes
    mid = (al > 0) & (al < 255)
    mhi = np.where(mid, al, -1).max(1)
    mlo = np.where(mid, al, 256).min(1)
    has = mhi >= 0
    consider(np.where(has, mlo, 0), np.where(has, mhi, 0))   # six values with 0 and 255 exact
    for _ in range(2):                                       # one step in or out at each end
        for da0, da1 in ((-1, 0), (1, 0), (0, -1), (0, 1), (-2, 2), (2, -2)):
            consider(best[0] + da0, best[1] + da1)
    a0, a1, idx, _ = best
    bits = (idx.astype(np.uint64) << (3 * np.arange(16, dtype=np.uint64))).sum(1)
    out = np.zeros((n, 8), dtype=np.uint8)
    out[:, 0], out[:, 1] = a0, a1
    for k in range(6):
        out[:, 2 + k] = ((bits >> np.uint64(8 * k)) & np.uint64(255)).astype(np.uint8)
    return out


def classify(rgba):
    """'opaque', 'bit' (alpha only 0 or 255, clear texels black where they touch opaque ones) or 'alpha'."""
    a = rgba[..., 3]
    if (a == 255).all():
        return "opaque"
    if np.isin(a, (0, 255)).all():
        clear = a == 0
        near = np.zeros_like(clear)
        opaque = ~clear
        near[1:] |= opaque[:-1]
        near[:-1] |= opaque[1:]
        near[:, 1:] |= opaque[:, :-1]
        near[:, :-1] |= opaque[:, 1:]
        edge = clear & near
        if not edge.any() or rgba[..., :3][edge].max() <= 8:
            return "bit"
    return "alpha"


def encode_level(img, kind):
    b, bh, bw = blocks_of(img)
    px = b[..., :3].astype(np.float64)
    al = b[..., 3].astype(np.float64)
    n = b.shape[0]
    if kind == "alpha":
        w = al / 255.0 * 0.97 + 0.03          # what shows counts most; clear texels still keep their colour near
        col = encode_colour(px, w, np.zeros(n, bool), np.zeros((n, 16), bool))
        return np.concatenate([encode_alpha(al), col], axis=1).tobytes()
    if kind == "bit":
        clear = al < 128
        three = clear.any(1)
        w = np.where(clear, 0.0, 1.0)
        return encode_colour(px, w, three, clear).tobytes()
    return encode_colour(px, np.ones((n, 16)), np.zeros(n, bool), np.zeros((n, 16), bool)).tobytes()


def encode_blp(rgba, kind=None):
    h, w = rgba.shape[:2]
    kind = kind or classify(rgba)
    levels = mip_chain(rgba)
    datas = [encode_level(lv, kind) for lv in levels]
    depth, atype = {"opaque": (0, 0), "bit": (1, 0), "alpha": (8, 7)}[kind]
    offsets, sizes, pos = [], [], HEADER
    for d in datas:
        offsets.append(pos)
        sizes.append(len(d))
        pos += len(d)
    offsets += [0] * (16 - len(offsets))
    sizes += [0] * (16 - len(sizes))
    head = b"BLP2" + struct.pack("<I", 1) + struct.pack("<BBBB", 2, depth, atype, 1) + struct.pack("<II", w, h)
    head += struct.pack("<16I", *offsets) + struct.pack("<16I", *sizes) + bytes(1024)
    assert len(head) == HEADER
    return head + b"".join(datas), kind


# ----------------------------------------------------------------------------------------------------------------
# An independent decoder (written from the format, shares nothing with the encoder above)
# ----------------------------------------------------------------------------------------------------------------
def read_header(data):
    if data[:4] != b"BLP2":
        raise ValueError("not BLP2")
    typ, = struct.unpack_from("<I", data, 4)
    comp, depth, atype, mips = struct.unpack_from("<BBBB", data, 8)
    w, h = struct.unpack_from("<II", data, 12)
    offs = struct.unpack_from("<16I", data, 20)
    sizes = struct.unpack_from("<16I", data, 84)
    return dict(type=typ, compression=comp, alpha_depth=depth, alpha_type=atype, mips=mips, width=w, height=h,
                offsets=offs, sizes=sizes)


def decode_blp(data, level=0):
    hd = read_header(data)
    if hd["type"] != 1 or hd["compression"] != 2:
        raise ValueError("not a DXT BLP2")
    w = max(1, hd["width"] >> level)
    h = max(1, hd["height"] >> level)
    bw, bh = max(1, (w + 3) // 4), max(1, (h + 3) // 4)
    bsize = 16 if hd["alpha_type"] == 7 else 8
    off, size = hd["offsets"][level], hd["sizes"][level]
    if size != bw * bh * bsize or off + size > len(data):
        raise ValueError("level %d: size %d, expected %d" % (level, size, bw * bh * bsize))
    raw = np.frombuffer(data, dtype=np.uint8, count=size, offset=off).reshape(bw * bh, bsize).astype(np.int64)
    out = np.zeros((bw * bh, 16, 4), dtype=np.int64)
    cb = raw[:, bsize - 8:]
    c0 = cb[:, 0] | (cb[:, 1] << 8)
    c1 = cb[:, 2] | (cb[:, 3] << 8)
    bits = cb[:, 4] | (cb[:, 5] << 8) | (cb[:, 6] << 16) | (cb[:, 7] << 24)

    def rgb(c):
        r, g, b = (c >> 11) & 31, (c >> 5) & 63, c & 31
        return np.stack([(r << 3) | (r >> 2), (g << 2) | (g >> 4), (b << 3) | (b >> 2)], 1)

    p0, p1 = rgb(c0), rgb(c1)
    four = (c0 > c1) | (bsize == 16)
    pal = np.zeros((bw * bh, 4, 4), dtype=np.int64)
    pal[:, 0, :3], pal[:, 1, :3] = p0, p1
    pal[:, 2, :3] = np.where(four[:, None], (2 * p0 + p1) // 3, (p0 + p1) // 2)
    pal[:, 3, :3] = np.where(four[:, None], (p0 + 2 * p1) // 3, 0)
    pal[:, :, 3] = 255
    if bsize == 8 and hd["alpha_depth"] > 0:
        pal[:, 3, 3] = np.where(four, 255, 0)
    for i in range(16):
        k = (bits >> (2 * i)) & 3
        out[:, i] = pal[np.arange(bw * bh), k]
    if bsize == 16:
        a0, a1 = raw[:, 0], raw[:, 1]
        ab = np.zeros(bw * bh, dtype=np.int64)
        for k in range(6):
            ab |= raw[:, 2 + k] << (8 * k)
        ap = np.zeros((bw * bh, 8), dtype=np.int64)
        ap[:, 0], ap[:, 1] = a0, a1
        for i in range(1, 7):
            ap[:, i + 1] = np.where(a0 > a1, ((7 - i) * a0 + i * a1) // 7,
                                    ((5 - i) * a0 + i * a1) // 5 if i < 5 else (0 if i == 5 else 255))
        for i in range(16):
            out[:, i, 3] = ap[np.arange(bw * bh), (ab >> (3 * i)) & 7]
    img = out.reshape(bh, bw, 4, 4, 4).transpose(0, 2, 1, 3, 4).reshape(bh * 4, bw * 4, 4)
    return img[:h, :w].astype(np.uint8)


def psnr(a, b):
    mse = np.mean((a.astype(np.float64) - b.astype(np.float64)) ** 2)
    return 99.0 if mse <= 1e-12 else 10 * math.log10(255.0 ** 2 / mse)


def compare(orig, dec):
    """(colour PSNR on premultiplied colour, alpha PSNR)."""
    ao = orig[..., 3:4].astype(np.float64) / 255
    ad = dec[..., 3:4].astype(np.float64) / 255
    return psnr(orig[..., :3] * ao, dec[..., :3] * ad), psnr(orig[..., 3], dec[..., 3])


def check_file(blp_path, orig=None):
    """Decode a .blp with our decoder and Pillow's; return (ok, colour dB, alpha dB, note)."""
    from PIL import Image
    data = open(blp_path, "rb").read()
    hd = read_header(data)
    levels = 0
    while levels < 16 and hd["sizes"][levels]:
        levels += 1
    want = int(math.log2(max(hd["width"], hd["height"]))) + 1
    if levels != want:
        return False, 0, 0, "%d mip levels, expected %d" % (levels, want)
    mine = decode_blp(data)
    for lv in range(1, levels):
        decode_blp(data, lv)
    with Image.open(blp_path) as im:
        if im.format != "BLP" or im.size != (hd["width"], hd["height"]):
            return False, 0, 0, "Pillow reads it as %s %s" % (im.format, im.size)
        theirs = np.asarray(im.convert("RGBA"), dtype=np.uint8)
    # (Pillow widens 5/6-bit colour by a shift, the hardware by repeating the top bits: up to 7 apart)
    if np.abs(mine.astype(int) - theirs.astype(int)).max() > 7:
        return False, 0, 0, "our decoder and Pillow's disagree"
    if orig is None:
        return True, None, None, ""
    c, a = compare(orig, mine)
    ok = c >= MIN_PSNR and a >= MIN_PSNR_ALPHA
    return ok, c, a, "" if ok else "below %.0f/%.0f dB" % (MIN_PSNR, MIN_PSNR_ALPHA)


# ----------------------------------------------------------------------------------------------------------------
# The add-on's files
# ----------------------------------------------------------------------------------------------------------------
def all_tga():
    out = []
    for folder in FOLDERS:
        for root, _, files in os.walk(os.path.join(ROOT, folder)):
            for f in files:
                if f.lower().endswith(".tga"):
                    out.append(os.path.join(root, f))
    return sorted(out)


def all_blp():
    out = []
    for folder in FOLDERS:
        for root, _, files in os.walk(os.path.join(ROOT, folder)):
            for f in files:
                if f.lower().endswith(".blp"):
                    out.append(os.path.join(root, f))
    return sorted(out)


def keep_reason(path, rgba=None):
    r = rel(path)
    for k, why in KEEP.items():
        if r == k or (k.endswith("/") and r.startswith(k)):
            return why
    if rgba is not None:
        h, w = rgba.shape[:2]
        if not (is_pot(w) and is_pot(h)):
            return "%dx%d is not a power of two of at least 4 (padding would change how it is drawn)" % (w, h)
    return None


def convert(path, write=True, remove=True):
    """Convert one .tga. Returns a dict: path, kind, before, after, colour, alpha, kept (reason or None)."""
    rgba = load_rgba(path)
    res = dict(path=rel(path), before=os.path.getsize(path), size=rgba.shape[1::-1])
    why = keep_reason(path, rgba)
    if why:
        res.update(kept=why, after=res["before"])
        if write and os.path.exists(path[:-4] + ".blp"):
            os.remove(path[:-4] + ".blp")
        return res
    data, kind = encode_blp(rgba)
    out = path[:-4] + ".blp"
    tmp = out + ".part"
    with open(tmp, "wb") as f:
        f.write(data)
    ok, c, a, note = check_file(tmp, rgba)
    res.update(kind=kind, colour=c, alpha=a)
    if not ok:
        os.remove(tmp)
        res.update(kept="decoded copy not close enough: " + note + " (%.1f/%.1f dB)" % (c or 0, a or 0),
                   after=res["before"])
        if write and os.path.exists(out):
            os.remove(out)        # (a redrawn .tga that stays .tga: the .blp of the old drawing goes)
        return res
    if not write:
        os.remove(tmp)
        res.update(kept=None, after=len(data))
        return res
    os.replace(tmp, out)
    if remove:
        os.remove(path)
    res.update(kept=None, after=len(data))
    return res


def main(argv):
    cmd = argv[1] if len(argv) > 1 else "plan"
    files = argv[2:]
    if cmd in ("convert", "plan"):
        todo = [os.path.abspath(f) for f in files] or all_tga()
        done, kept = [], []
        from concurrent.futures import ProcessPoolExecutor
        with ProcessPoolExecutor() as pool:
            for res in pool.map(convert, todo, [cmd == "convert"] * len(todo), [True] * len(todo)):
                (kept if res["kept"] else done).append(res)
                if res["kept"]:
                    print("KEEP %s: %s" % (res["path"], res["kept"]))
        cs = [r["colour"] for r in done]
        al = [r["alpha"] for r in done if r["kind"] == "alpha"]
        kinds = {}
        for r in done:
            kinds[r["kind"]] = kinds.get(r["kind"], 0) + 1
        before = sum(r["before"] for r in done)
        after = sum(r["after"] for r in done)
        print("%s %d files (%s): %.1f MB -> %.1f MB; kept as .tga: %d (%.1f MB)" % (
            "converted" if cmd == "convert" else "would convert", len(done),
            ", ".join("%s %d" % kv for kv in sorted(kinds.items())), before / 1e6, after / 1e6, len(kept),
            sum(r["before"] for r in kept) / 1e6))
        if cs:
            cs.sort()
            print("colour PSNR: min %.1f, median %.1f dB" % (cs[0], cs[len(cs) // 2]))
            worst = sorted(done, key=lambda r: r["colour"])[:5]
            print("lowest: " + ", ".join("%s %.1f" % (r["path"], r["colour"]) for r in worst))
        if al:
            al.sort()
            print("alpha PSNR: min %.1f, median %.1f dB" % (al[0], al[len(al) // 2]))
        return 0
    if cmd == "check":
        todo = [os.path.abspath(f) for f in files] or all_blp()
        bad = 0
        for p in todo:
            ok, _, _, note = check_file(p)
            if not ok:
                bad += 1
                print("BAD %s: %s" % (rel(p), note))
        print("%d .blp files checked, %d bad" % (len(todo), bad))
        return 1 if bad else 0
    print(__doc__)
    return 2


if __name__ == "__main__":
    sys.exit(main(sys.argv))
