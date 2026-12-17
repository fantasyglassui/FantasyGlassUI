"""(15.0, idea 186) Test coverage map: which files and features have tests, as a table.

    python3 tests/fgui_dev/coverage_map.py                 # the table in Markdown, least covered first
    python3 tests/fgui_dev/coverage_map.py --out FILE      # also written to FILE (.md, or .json for the numbers)
    python3 tests/fgui_dev/coverage_map.py --features      # the settings (features) no test names

Read from the text alone, in about a second, with nothing run: a function is "tested" when a test names it (the
smoke harness, the developer tests in tests/fgui_dev and the pytest files), and a feature when a test names its
setting. That says where tests are missing, not that what they test is right; coverage_report.py measures the
lines the developer tests actually run.
"""
import argparse
import collections
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parents[2]
FOLDERS = ('FantasyGlassUI', 'FantasyGlassUI_Options', 'FantasyGlassUI_Planner', 'FantasyGlassUI_Gold', 'FantasyGlassUI_Analytics', 'FantasyGlassUI_Workbench')
DATA = {'GuidesAlliance.lua', 'GuidesHorde.lua', 'ThemeNotesData.lua', 'HealthNeeds.lua'}   # (tables, not code)
DEFINE = re.compile(r'^\s*(?:local\s+)?function\s+ns[.:]([A-Za-z_]\w*)\s*\(|^\s*ns\.([A-Za-z_]\w*)\s*=\s*function\b', re.M)
WORD = re.compile(r'[A-Za-z_]\w*')
TRY = re.compile(r'^\s*try\(\s*"((?:[^"\\]|\\.)*)"')


def test_words():
    """(Counter of every word in the tests, {word: set of smoke test names})."""
    words = collections.Counter()
    by_test = collections.defaultdict(set)
    current = None
    for line in (ROOT / 'tests' / 'smoke.py').read_text(encoding='utf-8').splitlines():
        m = TRY.match(line)
        if m:
            current = m.group(1)
        for w in WORD.findall(line):
            words[w] += 1
            if current:
                by_test[w].add(current)
    others = list((ROOT / 'tests' / 'fgui_dev').glob('*.lua')) + list((ROOT / 'tests' / 'fgui_dev').glob('*.py')) + \
        list((ROOT / 'tests').glob('test_*.py'))
    for p in others:
        if p.name in ('coverage_map.py', 'package_intake.py'):
            continue
        words.update(WORD.findall(p.read_text(encoding='utf-8', errors='replace')))
    return words, by_test


def file_rows(words, by_test):
    rows = []
    for folder in FOLDERS:
        for p in sorted((ROOT / folder).glob('*.lua')):
            if p.name in DATA:
                continue
            names = []
            for a, b in DEFINE.findall(p.read_text(encoding='utf-8', errors='replace')):
                n = a or b
                if n not in names:
                    names.append(n)
            tested = [n for n in names if words[n] > 0]
            smoke = set()
            for n in names:
                smoke |= by_test.get(n, set())
            rows.append({'file': f'{folder}/{p.name}', 'functions': len(names), 'tested': len(tested),
                         'share': (len(tested) / len(names)) if names else None, 'smoke': len(smoke),
                         'untested': [n for n in names if words[n] == 0]})
    return rows


def feature_rows(words):
    """Each setting with a row in the settings list (FeatureList.lua), and whether a test names it."""
    text = (ROOT / 'FantasyGlassUI_Options' / 'FeatureList.lua').read_text(encoding='utf-8')
    out, seen = [], set()
    for key, label in re.findall(r'\{\s*"([A-Za-z_]\w*)",\s*"((?:[^"\\]|\\.)*)"\s*[,}]', text):
        if key in seen:
            continue
        seen.add(key)
        out.append({'key': key, 'label': label, 'tested': words[key] > 0})
    return out


def table(rows, feats, show_features):
    lines = ['| File | Functions | Named in a test | Share | Smoke tests |', '|---|---:|---:|---:|---:|']
    for r in sorted(rows, key=lambda r: (r['share'] if r['share'] is not None else 2, -r['functions'], r['file'])):
        share = '-' if r['share'] is None else f"{round(r['share'] * 100)}%"
        lines.append(f"| {r['file']} | {r['functions']} | {r['tested']} | {share} | {r['smoke']} |")
    fn = sum(r['functions'] for r in rows)
    ft = sum(r['tested'] for r in rows)
    covered = sum(1 for f in feats if f['tested'])
    head = [f'# Test coverage map', '',
            f'{len(rows)} files; {ft} of {fn} functions ({round(ft * 100 / max(fn, 1))}%) are named in a test; '
            f'{covered} of {len(feats)} features ({round(covered * 100 / max(len(feats), 1))}%) have a test naming their setting.', '']
    out = head + lines
    missing = [f for f in feats if not f['tested']]
    if show_features or missing:
        out += ['', f'## Features no test names ({len(missing)})', '']
        if show_features:
            out += [f"- `{f['key']}`: {f['label']}" for f in missing] or ['- none']
        else:
            out.append('(--features lists them)')
    return '\n'.join(out) + '\n'


def main(argv=None):
    ap = argparse.ArgumentParser(description='Which files and features have tests.')
    ap.add_argument('--out')
    ap.add_argument('--features', action='store_true')
    args = ap.parse_args(argv)
    words, by_test = test_words()
    rows = file_rows(words, by_test)
    feats = feature_rows(words)
    md = table(rows, feats, args.features)
    sys.stdout.write(md)
    if args.out:
        out = pathlib.Path(args.out)
        if out.suffix == '.json':
            out.write_text(json.dumps({'files': rows, 'features': feats}, indent=1) + '\n', encoding='utf-8')
        else:
            out.write_text(md, encoding='utf-8')
    return 0


if __name__ == '__main__':
    sys.exit(main())
