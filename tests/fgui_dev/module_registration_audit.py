"""Literal registration inventory in TOC order; repeated keys are intentional feature groups, not errors.
Does not infer runtime dependencies from namespace references or optional settings."""
import collections, json, pathlib, re
root=pathlib.Path(__file__).resolve().parents[2]
core=root/'FantasyGlassUI'; toc=core/'FantasyGlassUI.toc'; groups=collections.defaultdict(list); dynamic=[]
for line in toc.read_text(encoding='utf-8-sig').splitlines():
    rel=line.strip().replace('\\','/')
    if not rel.endswith('.lua') or rel.startswith('#'): continue
    p=core/rel; text=p.read_text(encoding='utf-8-sig')
    for m in re.finditer(r'\bns:NewModule\s*\(',text):
        arg=re.match(r'\s*["\']([^"\']+)["\']\s*,',text[m.end():]); loc={'file':rel,'line':text.count('\n',0,m.start())+1}
        if arg: groups[arg[1]].append(loc)
        else: dynamic.append(loc)
print(json.dumps({'scope':__doc__,'literal_feature_groups':len(groups),'literal_initializers':sum(map(len,groups.values())),'multiple_initializers':{k:v for k,v in groups.items() if len(v)>1},'dynamic_or_nonliteral_candidates':dynamic,'all_groups':groups},indent=2))
