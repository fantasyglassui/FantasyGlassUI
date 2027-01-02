"""Candidate literal-label coverage against the actual loaded locale tables.
Only the new retention UI keys are a hard gate; dynamic labels and rendered layout require review.
"""
import json, pathlib, re, shutil, subprocess, sys, tempfile
root=pathlib.Path(__file__).resolve().parents[2]
langs=('deDE','frFR','esES','ruRU','ptBR','itIT','koKR','zhCN')
required=['Preview retention cleanup','Apply retention cleanup','Undo retention cleanup','Records removed from active history; one local undo is retained.','Restore only if the history has not changed.','Discard retention undo','This permanently removes the retention undo copy, not the active history.']
required += ['%d d %d h', 'Callback reset.', 'Click again to confirm', 'Extension callbacks (session totals)', 'Fishing (observed loot windows, not confirmed inventory gains)', 'Fishing recorder disabled.', 'Fishing session started.', 'Gathering: estimated value/hour at currently recorded prices', 'No active session.', 'Online', 'Open the analytics window outside combat.', 'Read-only safety diagnostics', 'Revision', 'Unknown callback.']
required += ['Gathering', 'Monster loot', 'Quest history', 'Vendor prices']
required += ["Requested sale of %d stacks (estimated %s)."]
required += ['The posting recommendation changed. Review it before filling the price.', 'History is full or cannot be summarized. Old records were kept; this snapshot was not saved. Review /fgui data history outside combat.', 'Only the selected character; one undo record per character is kept.', 'Saved data: %d old daily records summarized by week. Undo before history changes: /fgui data compact undo CONFIRM', 'Saved data: %d old daily records summarized by week before saving a new snapshot.']
keys=set(required) | {"Profiles", "Your characters", "Vendor prices", "Monster loot", "Professions", "Gathering", "Quest history", "Character progression", "Fishing statistics", "Gameplay history"}
pattern=re.compile(r'(?<![\w.:])(?:ns:Tr|tr|T)\(\s*"([^"\\\n]+)"\s*\)')
for folder in root.glob('FantasyGlassUI*'):
    if not folder.is_dir() or folder.name.endswith('_Locales'): continue
    for f in folder.rglob('*.lua'):
        keys.update(pattern.findall(f.read_text(encoding='utf-8-sig')))
# A literal-only scanner can see comments, and misses indirect/dynamically assembled text.
keys=sorted(keys)
code='''FantasyGlassUI={locales={}}\n(function() for l in io.lines("FantasyGlassUI_Locales/FantasyGlassUI_Locales.toc") do local f=l:gsub("%s+$","") if f:match("%.lua$") then assert(loadfile((("FantasyGlassUI_Locales/"..f):gsub("\\\\","/"))))() end end end)()\nlocal keys={'''+','.join(json.dumps(k,ensure_ascii=False) for k in keys)+'''}\nlocal out={}\nfor _,lang in ipairs({"deDE","frFR","esES","ruRU","ptBR","itIT","koKR","zhCN"}) do\n local t=assert(FantasyGlassUI.locales[lang]); local missing={}\n for i,k in ipairs(keys) do if type(t[k])~="string" or t[k]=="" then missing[#missing+1]=tostring(i) end end\n out[#out+1]=lang..":"..table.concat(missing,",")\nend\nreturn table.concat(out,"\\n")'''
try:
    from lupa import LuaRuntime
except ImportError:
    LuaRuntime=None
if LuaRuntime:
    import os
    os.chdir(root)
    output=LuaRuntime().execute(code)
else:
    exe=shutil.which('texlua')
    if not exe: raise SystemExit('Install Lupa or texlua to evaluate locale tables.')
    with tempfile.TemporaryDirectory() as tmp:
        script=pathlib.Path(tmp)/'locale.lua'
        script.write_text('local function audit()\n'+code+'\nend\nprint(audit())\n',encoding='utf-8')
        output=subprocess.check_output([exe,str(script)],cwd=root,text=True,timeout=60)
result={'scope':'Static literal candidates; not all runtime UI labels, not translation quality or rendered accessibility.','literal_candidates':len(keys),'required_new_labels':len(required),'locales':{}}
for line in output.splitlines():
    lang,_,indexes=line.partition(':')
    if lang not in langs: continue
    missing=[keys[int(i)-1] for i in indexes.split(',') if i]
    result['locales'][lang]={'covered_candidates':len(keys)-len(missing),'missing_candidates':missing,'missing_required':[k for k in required if k in missing]}
assert set(result['locales'])==set(langs),'missing locale tables'
print(json.dumps(result,ensure_ascii=False,indent=2))
sys.exit(any(v['missing_required'] for v in result['locales'].values()))
