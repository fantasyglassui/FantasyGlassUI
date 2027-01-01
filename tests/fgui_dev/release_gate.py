"""Fail closed before creating a release tag. Default is a portable subset; --full requires CI dependencies."""
import argparse
import importlib.util
from pathlib import Path
import re
import shutil
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[2]
FOLDERS = ('FantasyGlassUI', 'FantasyGlassUI_Options', 'FantasyGlassUI_Locales', 'FantasyGlassUI_Planner', 'FantasyGlassUI_Gold', 'FantasyGlassUI_Analytics', 'FantasyGlassUI_Workbench')


def validate_manifest(root):
    versions = set()
    total = 0
    for name in FOLDERS:
        folder = root / name
        toc = folder / (name + '.toc')
        lines = toc.read_text(encoding='utf-8-sig').splitlines()
        for key in ('Version', 'Interface'):
            values = [line.split(':', 1)[1].strip() for line in lines if line.startswith('## ' + key + ':')]
            if len(values) != 1 or not values[0]:
                raise ValueError(f'{toc}: invalid {key}')
            if key == 'Version':
                versions.add(values[0])
            elif values[0] != '16001, 120107':     # (17.0) WoW: Forever and retail World of Warcraft
                raise ValueError(f'{toc}: interface changed; review the client audit and update this gate')
        seen = set()
        for line in lines:
            path = line.strip().replace('\\', '/')
            if not path or path.startswith('#'):
                continue
            item = folder / path
            if item.resolve().parent != folder.resolve() and folder.resolve() not in item.resolve().parents:
                raise ValueError(f'{toc}: escaping path {path}')
            if path.casefold() in seen or not item.is_file():
                raise ValueError(f'{toc}: duplicate or missing file {path}')
            seen.add(path.casefold())
            total += 1
        unlisted = [p.name for p in folder.glob('*.lua') if p.name.casefold() not in seen]
        if unlisted:
            raise ValueError(f'{toc}: unlisted Lua files: {unlisted}')
    core = (root / FOLDERS[0] / 'Core.lua').read_text(encoding='utf-8')
    version = re.findall(r'^ns\.version = "([^"\n]+)"\s*$', core, re.M)
    if len(versions) != 1 or len(version) != 1 or version[0] not in versions:
        raise ValueError('Version mismatch between Core.lua and the seven TOCs')
    if not re.fullmatch(r'\d+\.\d+\.\d+(?:-beta\.\d+)?', version[0]):
        raise ValueError('Unsupported release version format')
    main_toc = (root / FOLDERS[0] / (FOLDERS[0] + '.toc')).read_text(encoding='utf-8').splitlines()
    if main_toc.index('NextRuntime.lua') >= main_toc.index('ReleaseDiagnostics.lua') or main_toc.index('RoadmapCore.lua') >= main_toc.index('ReleaseDiagnostics.lua'):
        raise ValueError('Release diagnostics loaded before dependencies')
    return version[0], total


def run(*command, timeout=1800):
    print('RUN', ' '.join(map(str, command)), flush=True)
    subprocess.run(command, cwd=ROOT, check=True, timeout=timeout)


def main():
    p = argparse.ArgumentParser()
    p.add_argument('--full', action='store_true', help='require pinned CI dependencies and run original audits and tests')
    args = p.parse_args()
    version, files = validate_manifest(ROOT)
    print(f'PASS manifest: {version}, {files} entries', flush=True)
    if args.full:
        missing = [m for m in ('lupa', 'luaparser', 'pytest', 'playwright') if importlib.util.find_spec(m) is None]
        missing += [x for x in ('luacheck', 'node') if shutil.which(x) is None]
        if missing:
            raise SystemExit('Full release gate refused: missing ' + ', '.join(missing))
        # Browser tests otherwise skip when Playwright is absent; require actual Chromium here.
        from playwright.sync_api import sync_playwright
        with sync_playwright() as browser:
            b = browser.chromium.launch(headless=True)
            b.close()
        run('luacheck', *FOLDERS)
    run(sys.executable, 'tests/fgui_dev/run.py', timeout=120)
    run(sys.executable, 'tests/fgui_dev/check_finish.py', timeout=120)
    run(sys.executable, 'tests/fgui_dev/architecture_audit.py', timeout=120)
    run(sys.executable, 'tests/fgui_dev/command_docs.py', '--check', timeout=120)
    run(sys.executable, 'tests/fgui_dev/hidden_scan.py', timeout=120)    # (14.5) maths on a hidden game value
    run(sys.executable, 'tests/fgui_dev/game_writes_scan.py', timeout=120)    # (14.5) writes to the game's tables, hooks
    run(sys.executable, 'tests/fgui_dev/whatsnew_history.py', timeout=120)    # (15.7) no What's new entry is ever lost
    if args.full:
        run(sys.executable, '-m', 'pytest', 'tests', '-v', timeout=3600)
    print('PASS ' + ('full automated release gate (live acceptance is separate)' if args.full else 'portable release subset only; not release certification'))


if __name__ == '__main__':
    main()
