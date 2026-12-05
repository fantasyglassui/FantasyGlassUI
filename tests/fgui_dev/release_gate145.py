"""Local release gate for 14.5.0 candidate. Does not publish or imply live acceptance."""
import pathlib, re, subprocess, sys
root=pathlib.Path(__file__).resolve().parents[2]
version='14.6.0' if '--14.6' in sys.argv else '14.5.0'
manifest=list(root.glob('FantasyGlassUI*/*.toc'))
if len(manifest)!=5: raise SystemExit('Expected five addon manifests')
for p in manifest:
    if not re.search(r'^## Version:\s*'+re.escape(version)+r'\s*$',p.read_text(encoding='utf-8-sig'),re.M):
        raise SystemExit(f'Incorrect version in {p}')
if f'ns.version = "{version}"' not in (root/'FantasyGlassUI/Core.lua').read_text(encoding='utf-8-sig'): raise SystemExit('Core version mismatch')
if f'Version {version}' not in (root/'FantasyGlassUI/README.md').read_text(encoding='utf-8-sig'): raise SystemExit('README version mismatch')
if f'## {version}' not in (root/'FantasyGlassUI/CHANGELOG.md').read_text(encoding='utf-8-sig'): raise SystemExit('Changelog version mismatch')
print('Version consistency passed.',flush=True)
subprocess.run([sys.executable,'tests/fgui_dev/strict_audits.py'],cwd=root,check=True)
print('Automated gate passed. Live-client acceptance and full repository CI remain separate requirements.')
