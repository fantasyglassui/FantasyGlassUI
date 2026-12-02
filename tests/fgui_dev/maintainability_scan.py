"""Report exact repeated small helper bodies and largest Lua modules. Review candidates manually."""
import collections,json,pathlib,re
root=pathlib.Path(__file__).resolve().parents[2]
helpers=collections.defaultdict(list); modules=[]
for folder in sorted(root.glob('FantasyGlassUI*')):
    if not folder.is_dir() or folder.name.endswith('_Locales'): continue
    for path in sorted(folder.rglob('*.lua')):
        rel=path.relative_to(root).as_posix(); text=path.read_text(encoding='utf-8-sig')
        if path.name.startswith('Guides') or path.name.endswith('Data.lua') and path.name!='IntegrationData.lua': continue
        modules.append({'file':rel,'lines':len(text.splitlines())})
        for match in re.finditer(r'^\s*local function (\w+)\(([^\n]*)\)\s+([^\n]+?)\s+end\s*(?:--[^\n]*)?$',text,re.M):
            body=match.group(3)
            if not body.startswith('return ') or 'end' in body: continue
            # Keep identifiers and parameters; avoid claiming semantic identity under different upvalues.
            key=re.sub(r'\s+',' ',match.group(2)+' -> '+body)
            helpers[key].append(f'{rel}:{text.count(chr(10),0,match.start())+1} ({match.group(1)})')
print(json.dumps({'scope':'Exact one-line return helpers only; same text may reference different upvalues. No automatic deletions.','largest_modules':sorted(modules,key=lambda x:-x['lines'])[:25],'duplicate_candidates':[{'signature':k,'locations':v} for k,v in sorted(helpers.items()) if len(v)>1]},indent=2))
