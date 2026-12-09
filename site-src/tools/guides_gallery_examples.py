# (15.0, idea 189) The example entries of the guide gallery (site-src/pages/guides-gallery/guides.json), made from
# guides that ship with the add-on, read by the add-on's own code: GuidesAlliance.lua and GuidesHorde.lua give the
# guide, GuideCodec.lua's GuideParse and GuideText turn it into the text a player pastes (its share code). Each one is
# renamed "... - example", so pasting it does not hide the add-on's own copy. Entries players shared are kept as
# they are; only the entries marked "example": true are made again.
#   python3 site-src/tools/guides_gallery_examples.py           (needs lupa: pip install -r tests/requirements.txt)
import datetime, json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.normpath(os.path.join(HERE, '..', '..'))
ADDON = os.path.join(REPO, 'FantasyGlassUI')
OUT = os.path.join(REPO, 'site-src', 'pages', 'guides-gallery', 'guides.json')
sys.path.insert(0, HERE)
from map_markers import ZONES  # noqa: E402

ZONES = {**ZONES, 2521: 'Zephras Isle'}
# the guides made into examples: (the add-on's name, the entry's id)
PICK = [("Human 1-14 (Northshire)", "example-human-northshire"),
        ("Orc and Troll 1-14 (Valley of Trials)", "example-orc-troll-valley"),
        ("Night Elf 1-14 (Shadowglen)", "example-night-elf-shadowglen")]

# just enough of the add-on for GuideCodec.lua and the two guide files (Guide.lua's kinds of step are copied from it)
PRELUDE = r'''
local ns = { builtinGuides = {} }
ns.Trim = function(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
function ns:IsSecret() return false end
function ns:Tr(s) return s end
function ns:TrN(n, one, many) return n == 1 and one or many end
format = string.format
GetLocale = function() return "enUS" end
return ns
'''


def lua_runtime():
    try:
        import lupa
    except ImportError:
        raise SystemExit('guides_gallery_examples.py needs lupa (pip install -r tests/requirements.txt)')
    lua = lupa.LuaRuntime(unpack_returned_tuples=True)
    ns = lua.execute(PRELUDE)
    guide_src = open(os.path.join(ADDON, 'Guide.lua'), encoding='utf-8').read()
    start = guide_src.index('ns.guideKinds = {')
    end = guide_src.index('ns.GUIDE_RUN_KINDS')
    end = guide_src.index('\n', end)
    lua.execute('local ns = ...\n' + guide_src[start:end], ns)
    for f in ('GuideCodec.lua', 'GuidesAlliance.lua', 'GuidesHorde.lua'):
        lua.execute(open(os.path.join(ADDON, f), encoding='utf-8').read(), 'FantasyGlassUI', ns)
    return lua, ns


def example(lua, ns, name, gid, added):
    g = ns.builtinGuides[name]
    if g is None: raise SystemExit(f'guides_gallery_examples.py: the add-on has no guide "{name}"')
    text = lua.execute('local ns, name = ...; local g = ns.builtinGuides[name]; return ns.GuideText({ name = name, steps = g.steps })', ns, name)
    lines = text.split('\n')
    new = f'{name} - example'
    lines[0] = 'guide: ' + new
    lines[1:1] = ['author: Fantasy Glass UI', 'version: 1', 'language: enUS']
    zones, list_ = [], lua.execute('local ns, name = ...; return ns.builtinGuides[name].steps', ns, name)
    steps = len(list_)
    for i in range(1, steps + 1):                          # (the zones of the steps for everyone: not a class's or a race's)
        if list_[i]['only'] is not None or list_[i]['dungeonZone'] is not None: continue
        z = ZONES.get(list_[i]['map'])
        if z and z not in zones: zones.append(z)
    lo, hi = (int(v) for v in name.split(' (')[0].split()[-1].split('-'))
    return {"id": gid, "name": new, "author": "Fantasy Glass UI", "faction": g['faction'], "levels": [lo, hi],
            "zones": zones, "steps": steps, "added": added, "example": True, "code": '\n'.join(lines)}


def main():
    lua, ns = lua_runtime()
    data = json.load(open(OUT, encoding='utf-8')) if os.path.exists(OUT) else {}
    old = {g['id']: g for g in data.get('guides', [])}
    shared = [g for g in data.get('guides', []) if not g.get('example')]
    today = datetime.date.today().isoformat()
    made = [example(lua, ns, name, gid, old.get(gid, {}).get('added', today)) for name, gid in PICK]
    data = {"_about": ABOUT, "guides": made + shared}
    with open(OUT, 'w', encoding='utf-8') as f:
        json.dump(data, f, ensure_ascii=False, indent=1)
        f.write('\n')
    print(f'{OUT}: {len(made)} examples, {len(shared)} shared guides')


ABOUT = ("(15.0, idea 189) The guide gallery (/guides-gallery/): guides players shared, each with its share code, the text "
         "pasted in the game with /fgui guide paste. To add one: paste its code in the game first (the add-on checks it as it "
         "saves), then add an entry: id (a-z, 0-9 and -), name (the code's \"guide:\" line), author (the player's handle), "
         "faction (Alliance, Horde or Both), levels [from, to], zones (English names), steps (the build counts them and "
         "says if this is wrong), added (YYYY-MM-DD) and code. body.py checks every line the way the add-on does and stops "
         "the build on one it would not take. Entries with \"example\": true are made from the add-on's own guides by "
         "site-src/tools/guides_gallery_examples.py; run it again to remake them.")

if __name__ == '__main__':
    main()
