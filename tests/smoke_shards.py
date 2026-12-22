"""(15.0, idea 176) The harness (tests/smoke.py) in parts, side by side.

    python3 tests/smoke_shards.py              # 3 parts of each pass (readable and secret): 6 runs, as many at once as there are cores
    python3 tests/smoke_shards.py --parts 4 --jobs 8

smoke.py runs its ~700 tests twice, once with the game's combat values readable and once hidden, one after the other
(about 45 minutes). Here each pass is cut into parts of tests in a row (FGUI_MODE and FGUI_SHARD, read by smoke.py),
and the parts run at the same time; the opening tests that set the stage run in every part. With six cores the
whole takes about as long as its slowest part. The output ends as smoke.py's does: one "errors:" line per pass, the
errors of all its parts together, so tests/test_addon.py reads either (FGUI_SHARDS=3 pytest -k test_harness).

A test that only passes after an earlier one ran (state left behind) can fail here and not in the full run: give it
the state it needs. FGUI_ONLY still works and narrows every part.
"""
import argparse
import concurrent.futures
import os
import subprocess
import sys
import time

TESTS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(TESTS)
MODES = ('readable', 'secret')


def run_part(mode, at, parts, timeout):
    env = dict(os.environ, FGUI_MODE=mode, FGUI_SHARD=f'{at}/{parts}', PYTHONUTF8='1', PYTHONIOENCODING='utf-8')
    start = time.time()
    try:
        p = subprocess.run([sys.executable, os.path.join(TESTS, 'smoke.py')], cwd=os.path.join(ROOT, 'FantasyGlassUI'),
                           capture_output=True, text=True, timeout=timeout, env=env)
        return mode, at, p.returncode, p.stdout + p.stderr, time.time() - start
    except subprocess.TimeoutExpired:
        return mode, at, -1, f'TIMED OUT after {timeout} s', time.time() - start


def errors_of(out):
    """(syntax line or None, the errors text, the in-game messages text) from one part's output."""
    syntax = next((l for l in out.splitlines() if l.startswith('syntax:')), None)
    at = ('\n' + out).rfind('\nerrors: ')
    if at < 0:
        return syntax, 'NO RESULT (the part stopped):\n' + out[-2000:], ''
    tail = out[at + len('errors: '):]
    errs, _, warns = tail.partition('\nin-game error messages that would print: ')
    return syntax, errs.strip(), warns.strip()


def main(argv=None):
    ap = argparse.ArgumentParser(description='The harness in parts, side by side.')
    ap.add_argument('--parts', type=int, default=int(os.environ.get('FGUI_SHARDS') or 3))
    ap.add_argument('--jobs', type=int, default=os.cpu_count() or 2)
    ap.add_argument('--timeout', type=int, default=3600)
    args = ap.parse_args(argv)
    parts = max(1, args.parts)
    jobs = [(m, i) for m in MODES for i in range(1, parts + 1)]
    results = []
    start = time.time()
    with concurrent.futures.ThreadPoolExecutor(max_workers=max(1, args.jobs)) as pool:
        for r in pool.map(lambda j: run_part(j[0], j[1], parts, args.timeout), jobs):
            results.append(r)
    syntax = next((errors_of(r[3])[0] for r in results if errors_of(r[3])[0]), None)
    if syntax:
        print(syntax)
    failed = not (syntax and syntax.startswith('syntax: all'))
    for mode in MODES:
        errs, warns = [], []
        for m, at, code, out, took in results:
            if m != mode:
                continue
            _, e, w = errors_of(out)
            print(f'part {at}/{parts} ({mode}): {took:.0f} s', flush=True)
            if e != 'no errors':
                errs += [l for l in e.splitlines() if l not in errs]
            if w and w != 'none':
                warns += [l for l in w.splitlines() if l not in warns]
            if code != 0 and e == 'no errors':
                errs.append(f'part {at}/{parts} ended with exit code {code}')
        failed = failed or bool(errs or warns)
        print(f"\n=== combat values {'SECRET' if mode == 'secret' else 'readable'}: {parts} parts ===")
        print('errors:', '\n'.join(errs) if errs else 'no errors')
        print('in-game error messages that would print:', '\n'.join(warns) if warns else 'none')
    print(f'\nall {len(jobs)} parts in {time.time() - start:.0f} s')
    return 1 if failed else 0


if __name__ == '__main__':
    sys.exit(main())
