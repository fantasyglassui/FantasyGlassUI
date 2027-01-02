"""(15.0, idea 179) The version, set once, on release day, by this script and nowhere by hand.

    python3 tools/set_version.py                  # say the version and whether every place agrees
    python3 tools/set_version.py 15.0.0-beta.1    # a beta (raise the number for the next one)
    python3 tools/set_version.py 15.0.0           # the release

It writes the same version into the places that carry it: "## Version:" in the twelve TOCs, `ns.version` in
FantasyGlassUI/Core.lua, `F.version` in FantasyGlassUI_Remastered/Bootstrap/Start.lua and "Version X" in FantasyGlassUI/README.md. A release must be newer than the version there
now (a beta of the same version counts as older); --same-ok allows writing it again. Nothing else is changed: the
notes (RELEASE.md, CHANGELOG.md, What's new) are written by hand, and tools/whats_new_draft.py helps with them.
Exits 1 and writes nothing when a place cannot be read or the version is not newer.
"""
import argparse
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[1]
FOLDERS = ('FantasyGlassUI', 'FantasyGlassUI_Options', 'FantasyGlassUI_Locales', 'FantasyGlassUI_Planner', 'FantasyGlassUI_Gold', 'FantasyGlassUI_Analytics', 'FantasyGlassUI_Workbench',
           'FantasyGlassUI_Remastered', 'FantasyGlassUI_Remastered_Options', 'FantasyGlassUI_Remastered_Locales',   # (17.0: the 17.0 build's three)
           'FantasyGlassUI_Extras', 'FantasyGlassUI_Remastered_Extras')   # (17.0: the two extras folders, load on demand)
FORMAT = re.compile(r'\d+\.\d+\.\d+(?:-beta\.\d+)?')
# (file, the pattern whose first group is the version, how the line is written)
PLACES = [(f'{f}/{f}.toc', re.compile(r'^## Version: *(\S+) *$', re.M), '## Version: {v}') for f in FOLDERS] + [
    ('FantasyGlassUI/Core.lua', re.compile(r'^ns\.version = "([^"\n]+)"$', re.M), 'ns.version = "{v}"'),
    # (17.0) the 17.0 build's own copy, which its studio and words compare with
    ('FantasyGlassUI_Remastered/Bootstrap/Start.lua', re.compile(r'^F\.addon, F\.version, F\.api = addon, "([^"\n]+)", 1', re.M), 'F.addon, F.version, F.api = addon, "{v}", 1'),
    # (15.6) a build note may follow the number ("Version 15.6.0 — Refinement DEV05 ..."): only the number is rewritten
    ('FantasyGlassUI/README.md', re.compile(r'^Version (\d\S*)(?= \u2014 |$)', re.M), 'Version {v}'),
]


def key(v):
    """A version to compare: 15.0.0-beta.2 < 15.0.0 < 15.0.1."""
    m = re.fullmatch(r'(\d+)\.(\d+)\.(\d+)(?:-beta\.(\d+))?', v)
    if not m:
        return None
    a, b, c, beta = m.groups()
    return (int(a), int(b), int(c), 0 if beta else 1, int(beta or 0))


def read(root):
    """{file: version} for each place, or raises ValueError naming the place that cannot be read."""
    out = {}
    for name, pat, _ in PLACES:
        text = (root / name).read_text(encoding='utf-8-sig')
        found = pat.findall(text.replace('\r\n', '\n'))
        if len(found) != 1:
            raise ValueError(f'{name}: expected one version line, found {len(found)}')
        out[name] = found[0]
    return out


def write(root, version):
    for name, pat, line in PLACES:
        path = root / name
        raw = path.read_bytes()
        crlf = b'\r\n' in raw
        text = raw.decode('utf-8-sig').replace('\r\n', '\n')
        bom = raw.startswith(b'\xef\xbb\xbf')
        text = pat.sub(lambda m: line.format(v=version), text, count=1)
        if crlf:
            text = text.replace('\n', '\r\n')
        path.write_bytes((b'\xef\xbb\xbf' if bom else b'') + text.encode('utf-8'))


def main(argv=None, root=ROOT):
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument('version', nargs='?')
    ap.add_argument('--same-ok', action='store_true', help='allow writing the version that is there now')
    args = ap.parse_args(argv)
    try:
        now = read(root)
    except (OSError, ValueError) as e:
        print(f'cannot read the version: {e}')
        return 1
    seen = sorted(set(now.values()))
    if not args.version:
        if len(seen) == 1:
            print(f'{seen[0]} in all {len(now)} places')
            return 0
        for name, v in now.items():
            print(f'  {v:<16} {name}')
        print('the places disagree: set the version with tools/set_version.py <version>')
        return 1
    v = args.version.strip()
    if not FORMAT.fullmatch(v):
        print(f'not a version: {v} (a release is 15.0.0, a beta 15.0.0-beta.1)')
        return 1
    newest = max(seen, key=lambda s: key(s) or (-1,))
    if key(newest) and not args.same_ok and key(v) <= key(newest):
        print(f'{v} is not newer than {newest}, the version there now (--same-ok writes it again)')
        return 1
    write(root, v)
    after = read(root)
    if set(after.values()) != {v}:
        print('a place did not take the new version: ' + ', '.join(n for n, x in after.items() if x != v))
        return 1
    print(f'{v} written in all {len(after)} places')
    hist = root / 'tests' / 'fgui_dev' / 'whatsnew_versions.txt'     # (15.7) a release must keep a What's new entry
    if '-' not in v and hist.exists() and v not in hist.read_text().split():
        hist.write_text(hist.read_text().rstrip('\n') + '\n' + v + '\n')
        print(f"{v} added to {hist.name}: write its What's new entry in Core.lua")
    return 0


if __name__ == '__main__':
    sys.exit(main())
