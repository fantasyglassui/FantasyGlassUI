"""Check or regenerate only the canonical command table; preserve editorial text and examples.
Literal declarations only. Runtime alias/dispatch and legacy inventory are covered by command_registry.lua.
Run with --check (default) or --write to replace the table.
"""
from pathlib import Path
import re, sys, json
root=Path(__file__).resolve().parents[2]
registry=(root/'FantasyGlassUI/CommandRegistry.lua').read_text(encoding='utf-8')
pattern=re.compile(r'^(?:add|route)\("([^"\n]+)",\s*(?:"([^"\n]+)"|nil),\s*"([^"\n]+)"(?:,\s*"([^"\n]*)")?',re.M)
rows=sorted(pattern.findall(registry))
assert len(rows)==len(re.findall(r'^(?:add|route)\(',registry,re.M)), 'Unrecognized literal route'
assert len(set(r[0] for r in rows))==len(rows), 'Duplicate literal path'
hidden=set(re.findall(r'(\w+)\s*=\s*true', re.search(r'local hiddenWords = \{([^}]+)\}',registry).group(1)))
expected=['| Command | Description | Older command |','|---|---|---|']
for path,target,label,usage in rows:
    full='/fgui '+path+(' '+usage if usage else '')
    expected.append('| `'+full.replace('|',r'\|')+'` | '+label+' | '+('Command registry' if not target else '—' if target.split()[0] in hidden else '`/fgui '+target+'`')+' |')
p=root/'FantasyGlassUI/COMMANDS.md'; text=p.read_text(encoding='utf-8'); lines=text.splitlines()
start=lines.index(expected[0]); end=start+1
while end<len(lines) and lines[end].startswith('|'):end+=1
if '--write' in sys.argv:
    lines[start:end]=expected;p.write_text('\n'.join(lines)+'\n',encoding='utf-8')
else:
    assert lines[start:end]==expected, 'Canonical reference table differs; review before --write'
print(json.dumps({'canonical_routes':len(rows),'canonical_table_consistent':True,'scope':__doc__},indent=2))
