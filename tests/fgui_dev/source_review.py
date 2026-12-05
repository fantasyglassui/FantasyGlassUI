"""Structural review of all literal module registrations, legacy command declarations and timer sites.
Does not execute feature handlers or infer hard dependencies from references in nested callbacks."""
from pathlib import Path
import collections,json,re,sys
root=Path(__file__).resolve().parents[2];core=root/'FantasyGlassUI'
files={p.relative_to(root).as_posix():p.read_text(encoding='utf-8-sig') for p in root.glob('FantasyGlassUI*/**/*.lua')}
mods=[];unknown=[];timers=[];commands=[]
for file,src in sorted(files.items()):
 for m in re.finditer(r'\bns:NewModule\s*\(',src):
  line=src.count('\n',0,m.start())+1
  if src[src.rfind('\n',0,m.start())+1:m.start()].strip().startswith('function'):continue
  arg=re.match(r'\s*"([^"]+)"\s*,\s*function\(\)',src[m.end():]);end=re.search(r'^end(?:\s*,\s*nil\s*,\s*\{\s*"([^"\n]+)"\s*\})?\)',src[m.end():],re.M)
  if not arg or not end:unknown.append((file,line));continue
  mods.append({'file':file,'line':line,'key':arg[1],'optional':end[1],'body':src[m.end()+arg.end():m.end()+end.start()]})
 for i,line in enumerate(src.splitlines(),1):
  for kind,pat in [('periodic',r'\bns:Every\('),('scoped',r'\bns:ScopedEvery\('),('visible',r'\bns:VisibleEvery\('),('extension',r'\bR\.every\('),('frame_update',r':SetScript\(\s*["\']OnUpdate["\']')]:
   if re.search(pat,line):timers.append({'file':file,'line':i,'kind':kind,'source':line.strip()})
 for m in re.finditer(r'\b(?:A|API|ns\.api)\.RegisterCommand\(\s*["\']([\w]+)["\']',src):commands.append({'word':m[1],'file':file,'line':src.count('\n',0,m.start())+1})
coretext=files['FantasyGlassUI/Core.lua'];section=coretext.split('ns.toolCommands = {',1)[1].split('\n}\n',1)[0]
for m in re.finditer(r'^\s{4}([a-z][a-z0-9_]*)\s*=\s*function\(',section,re.M):commands.append({'word':m[1],'file':'FantasyGlassUI/Core.lua','source':'core handler table'})
registry=files['FantasyGlassUI/CommandRegistry.lua'];reserved=re.search(r'for _, w in ipairs\(words\("([^"]+)"\)\)',registry)[1].split();known={x['word'] for x in commands}|set(reserved)
routes=re.findall(r'^(?:add|route)\("([^"\n]+)",\s*(?:"([^"\n]+)"|nil),',registry,re.M)
missing=[{'route':p,'target':t} for p,t in routes if t and t.split()[0] not in known]
# Namespace functions defined within a feature group can represent optional cross-feature consumers.
providers=collections.defaultdict(set)
for m in mods:
 for sym in re.findall(r'\bfunction ns[.:](\w+)\s*\(',m['body']):providers[sym].add(m['key'])
review=[]
for m in mods:
 for sym in sorted(set(re.findall(r'\bns[.:](\w+)\s*\(',m['body']))):
  if len(providers[sym])==1:
   dep=next(iter(providers[sym]))
   if dep!=m['key']:review.append({'consumer':m['key'],'provider':dep,'symbol':sym,'declared_optional':m['optional']==dep})
for m in mods:del m['body']
result={'scope':__doc__,'modules':mods,'unparsed_module_candidates':unknown,'module_groups':len({m['key'] for m in mods}),'reviewed_namespace_edges':review,'timer_sites':timers,'timer_site_counts':dict(collections.Counter(t['kind'] for t in timers)),'legacy_literal_registrations':commands,'legacy_reserved_words':reserved,'canonical_route_count':len(routes),'missing_literal_route_targets':missing}
print(json.dumps(result,indent=2));sys.exit(bool(missing or unknown))
