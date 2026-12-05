"""Read-only risk inventory: literal timer registrations and unobserved Lua files.
Not a call graph, proof of active timers, or executable coverage percentage.
Usage: python tests/fgui_dev/platinum_inventory.py path/to/coverage.json
"""
import collections, json, pathlib, re, sys
root=pathlib.Path(__file__).resolve().parents[2]
coverage=json.loads(pathlib.Path(sys.argv[1]).read_text())['by_file']
rows=[]
for p in sorted(root.glob('FantasyGlassUI*/**/*.lua')):
    rel=p.relative_to(root).as_posix()
    data=p.read_text(encoding='utf-8-sig')
    counters={k:len(re.findall(v,data)) for k,v in {
      'visible_every':r'\bns:VisibleEvery\s*\(', 'scoped_every':r'\bns:ScopedEvery\s*\(', 'legacy_every':r'\bns:Every\s*\(', 'extension_every':r'\bR\.every\s*\(',
      'onupdate':r':SetScript\s*\(\s*[\"\']OnUpdate[\"\']', 'ticker':r'\bC_Timer\.NewTicker\s*\(',
      'module_declarations':r'\bns:NewModule\s*\('}.items()}
    rows.append({'file':rel,'observed_hits':len(coverage.get(rel,[])),**counters})
keys=('visible_every','scoped_every','legacy_every','extension_every','onupdate','ticker','module_declarations')
print(json.dumps({'scope':__doc__,'totals':{k:sum(r[k] for r in rows) for k in keys},'unobserved_timer_candidates':sorted([r for r in rows if not r['observed_hits'] and sum(r[k] for k in keys[:6])],key=lambda r:-sum(r[k] for k in keys[:6])),'files':rows},indent=2))
