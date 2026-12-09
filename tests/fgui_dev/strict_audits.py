"""Fail-closed entry point for the maintainer's full repository / CI, not the installable ZIP.

Every step runs, even after one fails, and a table at the end gives each step's result and time, so one run shows
everything (a slow step and a hung one look different: a timeout says so). The exit status is non-zero if any step
failed, timed out, or could not start. Missing tools still block the whole run before anything starts.

(14.5) Options, for CI (.github/workflows/windows-audit.yml and release.yml):
  --quick          leave out the four long audits (harness, hidden values, combat locks, Forever API), which the Tests
                   workflow runs on every push anyway
  --no-luacheck    run without luacheck (a Windows runner has none): its step and the need for it are left out
  --table FILE     also write the table as Markdown to FILE (a job summary, a file attached to the GitHub release);
                   it is written even when a step fails
"""
import argparse
import importlib.util
import pathlib
import shutil
import subprocess
import os as _os
ENV = dict(_os.environ, PYTHONUTF8="1", PYTHONIOENCODING="utf-8")   # (Windows reads files as cp1252 otherwise; the repository is UTF-8)
import sys
import time

root = pathlib.Path(__file__).resolve().parents[2]
ap = argparse.ArgumentParser()
ap.add_argument("--quick", action="store_true")
ap.add_argument("--no-luacheck", action="store_true")
ap.add_argument("--table")
args = ap.parse_args()
LONG = {"harness (smoke)", "hidden values", "combat locks", "Forever API"}

INSTALL = {"lupa": "pip install lupa", "luaparser": "pip install luaparser", "pytest": "pip install pytest",
           "luacheck": "luarocks install luacheck"}
missing = [n for n in ("lupa", "luaparser", "pytest") if not importlib.util.find_spec(n)]
if not shutil.which("luacheck") and not args.no_luacheck:
    missing.append("luacheck")
for n in (".luacheckrc", "tests/forever_api.json.gz", "tests/forever_audit.py", "tests/lockaudit.py", "tests/secretaudit.py",
          "tests/smoke.py", "tests/test_addon.py"):
    if not (root / n).is_file():
        missing.append(n)
if missing:
    hints = "; ".join(f"{n}: {INSTALL[n]}" for n in missing if n in INSTALL)
    raise SystemExit("Strict audits blocked: " + ", ".join(missing) + (f" ({hints})" if hints else ""))

py = sys.executable
steps = [
    ("developer tests", [py, "tests/fgui_dev/run.py"], 300),
    ("architecture", [py, "tests/fgui_dev/architecture_check.py"], 60),
    ("localization", [py, "tests/fgui_dev/localization_check.py"], 120),
    ("luacheck (whole repository)", ["luacheck", "."], 600),
    ("command reference", [py, "tests/fgui_dev/command_docs.py", "--check"], 60),
    ("health needs", [py, "tests/health_needs.py", "--check"], 120),
    ("theme quality", [py, "tests/theme_quality.py"], 120),
    ("theme pictures", [py, "tests/theme_shots.py"], 300),
    ("Starcut scales", [py, "tests/starcut_scales.py"], 300),
    ("website phrases", [py, "site-src/make_i18n.py"], 300),          # (the site's generated language files, which sitecheck needs)
    ("website", [py, "tests/sitecheck.py"], 900),
    # the four long audits, one step each, so each has its own time limit and its own line in the table
    ("harness (smoke)", [py, "-m", "pytest", "tests/test_addon.py", "-q", "-k", "test_harness"], 3000),
    ("hidden values", [py, "-m", "pytest", "tests/test_addon.py", "-q", "-k", "test_hidden_values"], 3900),
    ("combat locks", [py, "-m", "pytest", "tests/test_addon.py", "-q", "-k", "test_combat_locks"], 3000),
    ("Forever API", [py, "-m", "pytest", "tests/test_addon.py", "-q", "-k", "test_forever_api"], 600),
]

if args.quick:
    steps = [s for s in steps if s[0] not in LONG]
if args.no_luacheck:
    steps = [s for s in steps if s[1][0] != "luacheck" and s[0] not in ("health needs", "Forever API")]   # (15.0: those two ask luacheck too)

results = []
for name, cmd, limit in steps:
    print(f"\n=== {name}: {' '.join(cmd)}", flush=True)
    start = time.monotonic()
    try:
        status = "PASS" if subprocess.run(cmd, cwd=root, timeout=limit, env=ENV).returncode == 0 else "FAIL"
    except subprocess.TimeoutExpired:
        status = f"TIMEOUT (limit {limit} s)"
    except OSError as e:
        status = f"COULD NOT START ({e})"
    results.append((name, status, time.monotonic() - start))

print("\nStrict audits:")
width = max(len(n) for n, _, _ in results)
for name, status, took in results:
    print(f"  {name:<{width}}  {took:7.1f} s  {status}")
bad = [n for n, s, _ in results if s != "PASS"]
if args.table:
    import platform
    md = ["| Step | Time | Result |", "|---|---:|---|"]
    md += [f"| {name} | {took:.1f} s | {status} |" for name, status, took in results]
    scope = ("quick: the four long audits left out" if args.quick else "full") + ("; without luacheck" if args.no_luacheck else "")
    head = f"### Strict audits ({scope}) on {platform.system()} {platform.release()}, Python {platform.python_version()}\n\n"
    foot = f"\n\n{len(results) - len(bad)} of {len(results)} steps passed.\n"
    pathlib.Path(args.table).write_text(head + "\n".join(md) + foot, encoding="utf-8")
if bad:
    raise SystemExit(f"Strict audits: {len(bad)} of {len(results)} steps did not pass: " + ", ".join(bad))
print("Strict audit entry point completed. Full release CI and actual client acceptance remain required.")
