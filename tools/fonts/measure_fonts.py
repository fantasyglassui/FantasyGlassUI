"""(16.0.1) Measures every bundled font and writes FantasyGlassUI/FontMetrics.lua:
  ns.FONT_XHEIGHT[file]  the height of a lowercase x as a share of the font size (from the glyph itself, since
                         some fonts' own tables carry no or wrong values), for ns:Font's optical size
  ns.FONT_CYRILLIC[file] true when the face has every Russian letter, so Russian can use it
  ns.FONT_OPTICAL[file]  a size factor that brings a face whose lowercase is unusually small or large to the
                         same apparent size as the default Exo 2 (1 for most; a face is only ever made larger)
    python3 tools/fonts/measure_fonts.py"""
import glob, os
from fontTools.ttLib import TTFont
from fontTools.pens.boundsPen import BoundsPen
HERE = os.path.dirname(os.path.abspath(__file__)); REPO = os.path.dirname(os.path.dirname(HERE))
MEDIA = os.path.join(REPO, 'FantasyGlassUI', 'Media')
RU = "АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯабвгдеёжзийклмнопрстуфхцчшщъыьэюя"
out = ["-- (16.0.1) Written by tools/fonts/measure_fonts.py: do not edit by hand.",
       "local ns = _G.FantasyGlassUI", "if type(ns) ~= \"table\" then return end",
       "ns.FONT_XHEIGHT, ns.FONT_CYRILLIC, ns.FONT_OPTICAL = {}, {}, {}"]
REF, BAND, HI = 0.49, (0.455, 0.535), 1.15
for path in sorted(glob.glob(os.path.join(MEDIA, '*.ttf'))):
    f = os.path.basename(path); t = TTFont(path); cmap = t.getBestCmap(); gs = t.getGlyphSet()
    pen = BoundsPen(gs); gs[cmap[ord('x')]].draw(pen)
    upm = t['head'].unitsPerEm
    xh = (pen.bounds[3] if pen.bounds else upm * .5) / upm        # (the game sets a font's size as its em)
    cyr = all(ord(c) in cmap for c in RU)
    hp = BoundsPen(gs); gs[cmap[ord('H')]].draw(hp)
    cap = (hp.bounds[3] if hp.bounds else upm * .7) / upm
    opt = 1.0
    if xh / cap < 0.9 and not (BAND[0] <= xh <= BAND[1]):          # (a capitals-only face has x as tall as H: left alone)
        opt = max(1.0, min(HI, (REF / xh) ** 0.8))                  # (only ever larger: a face with big letters is a choice, and narrow display faces
                                                                        #  such as Pirata One look cramped when made smaller)
    if abs(opt - 1) > 0.005: out.append('ns.FONT_OPTICAL["%s"] = %.3f' % (f, opt))
    out.append('ns.FONT_XHEIGHT["%s"] = %.3f%s' % (f, xh, ('\nns.FONT_CYRILLIC["%s"] = true' % f) if cyr else ''))
open(os.path.join(REPO, 'FantasyGlassUI', 'FontMetrics.lua'), 'w').write('\n'.join(out) + '\n')
print('measured', len(glob.glob(os.path.join(MEDIA, '*.ttf'))), 'fonts')
