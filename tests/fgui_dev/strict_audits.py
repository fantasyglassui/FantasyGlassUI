"""Fail-closed entry point for the maintainer's full repository / CI, not the installable ZIP."""
import importlib.util,pathlib,shutil,subprocess,sys
root=pathlib.Path(__file__).resolve().parents[2]
missing=[n for n in ('lupa','luaparser','pytest') if not importlib.util.find_spec(n)]
if not shutil.which('luacheck'): missing.append('luacheck')
for n in ('.luacheckrc','tests/forever_api.json.gz','tests/forever_audit.py','tests/lockaudit.py','tests/secretaudit.py','tests/smoke.py','tests/test_addon.py'):
    if not (root/n).is_file():missing.append(n)
if missing: raise SystemExit('Strict audits blocked: '+', '.join(missing))
steps=[([sys.executable,'tests/fgui_dev/run.py'],300),([sys.executable,'tests/fgui_dev/architecture_check.py'],60),([sys.executable,'tests/fgui_dev/localization_check.py'],120),(['luacheck','.'],600),([sys.executable,'-m','pytest','tests/test_addon.py','-v','-k','test_harness or test_hidden_values or test_combat_locks or test_forever_api'],3000)]
for cmd,timeout in steps: subprocess.run(cmd,cwd=root,timeout=timeout,check=True)
print('Strict audit entry point completed. Full release CI and actual client acceptance remain required.')
