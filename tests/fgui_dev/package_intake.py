"""(15.0, ideas 177 and 178) Taking in a developer package: its test files and its behaviour notes.

    python3 tests/fgui_dev/package_intake.py PACKAGE            # a package folder or .zip
    python3 tests/fgui_dev/package_intake.py PACKAGE --diff strict_audits.py
    python3 tests/fgui_dev/package_intake.py --notes FILE       # behaviour notes alone (a branch's own)

One source of shared test files (idea 178): every package brings its own copy of tests/fgui_dev/, and the shared
files in it (strict_audits.py, architecture_check.py, polish14.lua and the rest) drift from the repository's. The
repository's tests/fgui_dev/ is the one source. This lists each test file the package carries as the same, new (to
copy in) or changed (the repository's copy stays; --diff shows the change, to carry over by hand what is wanted).
The SHARED files are named apart: a package must never replace them wholesale.

Behaviour-change notes (idea 177): a package (or a branch) carries BEHAVIOUR.md listing the behaviour it changed,
one bullet each, with the changed names in backticks:

    - `ns.PerfOverBudget` takes the budget per feature now, not one for all.
    - `/fgui perf memory` is new; `memoryBudgetWarn` (on) warns once a session.

For each name, this lists the tests that mention it (the smoke harness's try() blocks, the developer tests and
the pytest files), so they are updated in one go instead of one failure at a time.
Exits 0; 1 only when the package or the notes cannot be read.
"""
import argparse
import difflib
import pathlib
import re
import sys
import tempfile
import zipfile

ROOT = pathlib.Path(__file__).resolve().parents[2]
DEV = ROOT / 'tests' / 'fgui_dev'
# The shared test files every package carries a copy of; the repository's copy is the one kept.
SHARED = ('strict_audits.py', 'architecture_check.py', 'polish14.lua', 'run.py', 'release_gate.py',
          'command_docs.py', 'localization_check.py', 'architecture_audit.py', 'check_finish.py')
NOTES = ('BEHAVIOUR.md', 'BEHAVIOR.md', 'BEHAVIOUR_CHANGES.md', 'BEHAVIOR_CHANGES.md')


def open_package(path):
    """The package's root folder (a .zip is unpacked into a temporary folder first) and the folder to remove after."""
    path = pathlib.Path(path)
    if path.is_dir():
        return path, None
    if path.is_file() and zipfile.is_zipfile(path):
        tmp = tempfile.TemporaryDirectory()
        with zipfile.ZipFile(path) as z:
            for info in z.infolist():                     # (no path that climbs out of the folder)
                target = (pathlib.Path(tmp.name) / info.filename).resolve()
                if pathlib.Path(tmp.name).resolve() not in target.parents and target != pathlib.Path(tmp.name).resolve():
                    raise ValueError(f'{info.filename}: a path outside the package')
            z.extractall(tmp.name)
        root = pathlib.Path(tmp.name)
        inner = [p for p in root.iterdir() if p.is_dir()]
        if not (root / 'tests').is_dir() and len(inner) == 1:   # (a zip of one folder)
            root = inner[0]
        return root, tmp
    raise ValueError(f'{path}: not a folder or a .zip')


def test_files(pkg):
    """{name: path} of the test files the package carries in tests/fgui_dev/."""
    d = pkg / 'tests' / 'fgui_dev'
    return {p.name: p for p in sorted(d.glob('*')) if p.is_file()} if d.is_dir() else {}


def compare(pkg):
    """[(name, state, lines changed)], state 'same', 'new' or 'changed'; shared files first."""
    out = []
    for name, p in test_files(pkg).items():
        mine = DEV / name
        if not mine.is_file():
            out.append((name, 'new', 0))
            continue
        a, b = mine.read_bytes(), p.read_bytes()
        if a == b:
            out.append((name, 'same', 0))
            continue
        ta = a.decode('utf-8', 'replace').splitlines()
        tb = b.decode('utf-8', 'replace').splitlines()
        n = sum(1 for l in difflib.unified_diff(ta, tb, lineterm='', n=0) if l[:1] in '+-' and l[:3] not in ('+++', '---'))
        out.append((name, 'changed', n))
    out.sort(key=lambda r: (r[0] not in SHARED, r[0]))
    return out


def notes_names(text):
    """[(bullet text, [names])] from behaviour notes: each bullet and the names in backticks on it."""
    out = []
    for line in text.splitlines():
        m = re.match(r'^\s*[-*]\s+(.*)$', line)
        if not m:
            continue
        names = []
        for n in re.findall(r'`([^`\n]+)`', m.group(1)):
            n = n.strip()
            if n.startswith('/fgui '):
                n = ' '.join(n.split()[:2])               # (a command: its word, "/fgui perf")
            elif n.startswith('ns.') or n.startswith('ns:'):
                n = n[3:]
            n = re.sub(r'\(.*$', '', n).strip()
            if len(n) >= 3 and n not in names:
                names.append(n)
        if names:
            out.append((m.group(1).strip(), names))
    return out


def smoke_tests():
    """[(first line, name)] of each try() in tests/smoke.py, in order, and the file's lines."""
    lines = (ROOT / 'tests' / 'smoke.py').read_text(encoding='utf-8').splitlines()
    starts = []
    for i, l in enumerate(lines):
        m = re.match(r'^\s*try\(\s*"((?:[^"\\]|\\.)*)"', l)
        if m:
            starts.append((i, m.group(1)))
    return starts, lines


def tests_naming(name, starts, lines):
    """The smoke tests and the other test files whose text mentions name (a whole word, or a command)."""
    if name.startswith('/fgui '):
        cmd = name.split()[1]
        pat = re.compile(r'(/fgui ' + re.escape(cmd) + r'\b|\b' + re.escape(cmd) + r' = function|SlashCmd[^\n]*"' + re.escape(cmd) + r'\b)')
    else:
        pat = re.compile(r'(?<!\w)' + re.escape(name) + r'(?!\w)' if re.match(r'\w', name) else re.escape(name))
    smoke = []
    j = -1
    for i, l in enumerate(lines):
        while j + 1 < len(starts) and starts[j + 1][0] <= i:
            j += 1
        if j >= 0 and pat.search(l):
            t = starts[j][1]
            if t not in smoke:
                smoke.append(t)
    files = []
    for p in sorted(list(DEV.glob('*.lua')) + list(DEV.glob('*.py')) + list((ROOT / 'tests').glob('test_*.py'))):
        if p.name == 'package_intake.py':
            continue
        try:
            text = p.read_text(encoding='utf-8')
        except (OSError, UnicodeDecodeError):
            continue
        n = len(pat.findall(text))
        if n:
            files.append((p.relative_to(ROOT).as_posix(), n))
    return smoke, files


def report_notes(text, say):
    items = notes_names(text)
    if not items:
        say('Behaviour notes: no bullet names anything in backticks.')
        return
    starts, lines = smoke_tests()
    say(f'Behaviour notes: {len(items)} changes; the tests to update for each, in one go:')
    total = set()
    for bullet, names in items:
        say(f'\n- {bullet}')
        for name in names:
            smoke, files = tests_naming(name, starts, lines)
            total.update(smoke)
            if not smoke and not files:
                say(f'    {name}: no test mentions it (a new test may be wanted)')
                continue
            if smoke:
                shown = ', '.join(f'"{t}"' for t in smoke[:12]) + (f' and {len(smoke) - 12} more' if len(smoke) > 12 else '')
                say(f'    {name}: smoke {len(smoke)}: {shown}')
            for f, n in files:
                say(f'    {name}: {f} ({n})')
    say(f'\n{len(total)} smoke tests in all. FGUI_ONLY="<name>" runs one of them.')


def main(argv=None, say=print):
    ap = argparse.ArgumentParser(description='Take in a developer package: its test files and its behaviour notes.')
    ap.add_argument('package', nargs='?')
    ap.add_argument('--diff', metavar='FILE', help="show how the package's copy of a test file differs from the repository's")
    ap.add_argument('--notes', metavar='FILE', help='behaviour notes to read (instead of, or as well as, the package\'s own)')
    args = ap.parse_args(argv)
    if not args.package and not args.notes:
        ap.print_help()
        return 1
    tmp = None
    try:
        if args.package:
            try:
                pkg, tmp = open_package(args.package)
            except (OSError, ValueError, zipfile.BadZipFile) as e:
                say(f'cannot read the package: {e}')
                return 1
            if args.diff:
                theirs = test_files(pkg).get(args.diff)
                mine = DEV / args.diff
                if not theirs:
                    say(f'the package has no tests/fgui_dev/{args.diff}')
                    return 1
                a = mine.read_text(encoding='utf-8', errors='replace').splitlines() if mine.is_file() else []
                b = theirs.read_text(encoding='utf-8', errors='replace').splitlines()
                for l in difflib.unified_diff(a, b, 'repository/' + args.diff, 'package/' + args.diff, lineterm=''):
                    say(l)
                return 0
            rows = compare(pkg)
            if rows:
                say('Test files in the package (the repository\'s tests/fgui_dev is the one source):')
                for name, state, n in rows:
                    tag = ' [shared]' if name in SHARED else ''
                    if state == 'changed':
                        what = f'changed in {n} lines: the repository\'s copy stays; --diff {name} to see it'
                    elif state == 'new':
                        what = 'new: copy it into tests/fgui_dev/'
                    else:
                        what = 'same'
                    say(f'  {name}{tag}: {what}')
                c = sum(1 for _, s, _ in rows if s == 'changed')
                say(f'{len(rows)} test files: {sum(1 for _, s, _ in rows if s == "new")} new, {c} changed, '
                    f'{sum(1 for _, s, _ in rows if s == "same")} the same.')
            else:
                say('The package carries no tests/fgui_dev/ files.')
            found = [pkg / n for n in NOTES if (pkg / n).is_file()]
            if found and not args.notes:
                say('')
                report_notes(found[0].read_text(encoding='utf-8', errors='replace'), say)
            elif not args.notes:
                say('No behaviour notes (BEHAVIOUR.md): ask for them, so the tests can be updated in one go.')
        if args.notes:
            try:
                text = pathlib.Path(args.notes).read_text(encoding='utf-8')
            except OSError as e:
                say(f'cannot read the notes: {e}')
                return 1
            say('')
            report_notes(text, say)
        return 0
    finally:
        if tmp:
            tmp.cleanup()


if __name__ == '__main__':
    sys.exit(main())
