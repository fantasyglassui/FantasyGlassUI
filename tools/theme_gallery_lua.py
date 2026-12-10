# (15.5, ideas 141 and 160) The players' theme gallery inside the game: the themes of the website's gallery
# (site-src/pages/gallery/gallery.json, contest winners marked with "contest": "YYYY-MM") written out for the add-on,
# each with the same SUIT1! code the website shows, so a theme added to the gallery each season reaches the game
# with the next release.
#   python3 tools/theme_gallery_lua.py          writes FantasyGlassUI/ThemeGallery155Data.lua
#   python3 tools/theme_gallery_lua.py --check  exits 1 if that file is not what gallery.json gives (run it before a release)
import json, os, re, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, 'site-src', 'pages', 'gallery', 'gallery.json')
OUT = os.path.join(ROOT, 'FantasyGlassUI', 'ThemeGallery155Data.lua')
STYLE = {"Glass": "GLASS", "Fantasy": "FANTASY", "Celestial": "CELESTIAL"}


def encode(v):                                   # as site-src/pages/gallery/body.py encode() and Profiles.lua Encode
    if isinstance(v, (int, float)):
        return "N" + format(round(float(v), 4), "g") + ";"
    if isinstance(v, str):
        return "S" + str(len(v.encode("utf-8"))) + ":" + v
    if isinstance(v, list):
        v = {i + 1: x for i, x in enumerate(v)}
    keys = sorted(v, key=lambda k: format(k, "g") if isinstance(k, (int, float)) else k)
    return "{" + "".join(encode(k) + encode(v[k]) for k in keys) + "}"


def rgb01(hexcolor):
    h = hexcolor.lstrip("#")
    return [round(int(h[i:i + 2], 16) / 255, 4) for i in (0, 2, 4)]


def clean_name(name):
    name = name.replace("|", "").replace(":", "").strip()
    while len(name.encode("utf-8")) > 24:
        name = name[:-1]
    return name


def lua_str(s):
    return '"' + s.replace('\\', '\\\\').replace('"', '\\"').replace('\n', ' ') + '"'


def lua_rgb(c):
    return "{ " + ", ".join(format(x, "g") for x in c) + " }"


def build():
    with open(SRC, encoding='utf-8') as f:
        data = json.load(f)
    rows = []
    for t in data.get("themes", []):
        fam = STYLE[t["family"]]
        name = clean_name(t["name"])
        panel, rim, accent = rgb01(t["panel"]), rgb01(t["rim"]), rgb01(t["accent"])
        code = "SUIT1!" + encode({"name": name, "panel": panel, "rim": rim, "accent": accent, "style": fam})
        contest = t.get("contest")
        if contest is not None and not (isinstance(contest, str) and re.fullmatch(r"20\d\d-(0[1-9]|1[0-2])", contest)):
            raise SystemExit(f"gallery.json: {name!r}: \"contest\" must be YYYY-MM")
        parts = [f"name = {lua_str(name)}", f"by = {lua_str(t.get('by', ''))}", f"style = \"{fam}\"",
                 f"panel = {lua_rgb(panel)}", f"rim = {lua_rgb(rim)}", f"accent = {lua_rgb(accent)}",
                 f"note = {lua_str(t.get('note', ''))}"]
        if contest:
            parts.append(f"contest = \"{contest}\"")
        parts.append(f"code = {lua_str(code)}")
        rows.append("    { " + ", ".join(parts) + " },")
    head = ("local _, ns = ...\n\n"
            "-- (15.5, ideas 141 and 160) The website's theme gallery, for the in-game gallery (LookSech155.lua).\n"
            "-- Written by tools/theme_gallery_lua.py from site-src/pages/gallery/gallery.json: do not edit by hand.\n"
            "-- A contest winner carries contest = \"YYYY-MM\", the month it won.\n")
    return head + "ns.THEME_GALLERY = {\n" + "\n".join(rows) + "\n}\n"


def main():
    text = build()
    if '--check' in sys.argv:
        try:
            with open(OUT, encoding='utf-8') as f:
                old = f.read()
        except OSError:
            old = None
        if old != text:
            print("FantasyGlassUI/ThemeGallery155Data.lua is out of date: run python3 tools/theme_gallery_lua.py")
            sys.exit(1)
        print("theme gallery data: up to date")
        return
    with open(OUT, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text)
    print("wrote", os.path.relpath(OUT, ROOT))


if __name__ == '__main__':
    main()
