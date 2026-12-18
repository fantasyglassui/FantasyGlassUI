"""(15.7) What's new keeps its history: every version listed in whatsnew_versions.txt still has its entry in
Core.lua, every release since 14.0.1 in CHANGELOG.md has one, and every line of the newest entry is
translated into the eight languages. DEV05 once dropped the 15.5.1 entry without anyone noticing."""
import pathlib, re, sys
ROOT = pathlib.Path(__file__).resolve().parents[2]
LANGS = ('deDE', 'frFR', 'esES', 'ruRU', 'ptBR', 'itIT', 'koKR', 'zhCN')


def num(v): return tuple(int(x) for x in v.split('.'))


def entries(core):
    """Each version and its lines; an entry may run over several lines, up to the next entry or the list's end."""
    starts = list(re.finditer(r'^    \{ "(\d+\.\d+\.\d+)", \{', core, re.M))
    out = {}
    for i, m in enumerate(starts):
        end = starts[i + 1].start() if i + 1 < len(starts) else core.find('\n}', m.end())
        out[m.group(1)] = re.findall(r'"((?:[^"\\]|\\.)*)"', core[m.end():end])
    return out


def problems(root=ROOT):
    core = (root / 'FantasyGlassUI' / 'Core.lua').read_text(encoding='utf-8')
    have = entries(core)
    out = []
    listed = [l.strip() for l in (root / 'tests' / 'fgui_dev' / 'whatsnew_versions.txt').read_text().splitlines()
              if l.strip() and not l.startswith('#')]
    out += [f"What's new lost its {v} entry" for v in listed if v not in have]
    released = re.findall(r'^## (\d+\.\d+\.\d+)', (root / 'CHANGELOG.md').read_text(encoding='utf-8'), re.M)
    out += [f"CHANGELOG.md has {v} but What's new has no entry for it" for v in released
            if num(v) >= (14, 0, 1) and v not in have]
    newest = max(have, key=num) if have else None
    if newest:
        sys.path.insert(0, str(root / 'tools')); from locales_text import locales_text
        loc = locales_text(str(root / 'FantasyGlassUI_Locales'))
        for line in have[newest]:
            for lang in LANGS:
                if f'ns.locales.{lang}["{line}"]' not in loc and f'    ["{line}"]' not in loc:
                    out.append(f"What's new {newest}: no {lang} for {line[:60]!r}")
    return out


if __name__ == '__main__':
    bad = problems()
    for b in bad: print('FAIL', b)
    print(f"What's new history: {len(bad)} problems")
    sys.exit(1 if bad else 0)
