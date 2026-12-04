"""Conservative review inventory of literal ns definitions and cross-file uses.
Includes comments, misses indirect/dynamic uses; edges are candidates, not startup dependencies.
"""
import collections, json, pathlib, re
root=pathlib.Path(__file__).resolve().parents[2]
providers=collections.defaultdict(set); uses={}; complexity=[]
for p in sorted(root.glob('FantasyGlassUI*/**/*.lua')):
    name=p.relative_to(root).as_posix(); s=p.read_text(encoding='utf-8-sig')
    for sym in re.findall(r'\bfunction\s+ns[.:](\w+)\s*\(',s): providers[sym].add(name)
    uses[name]=set(re.findall(r'\bns[.:](\w+)\s*\(',s))
    complexity.append({'file':name,'lines':len(s.splitlines()),'literal_function_tokens':len(re.findall(r'\bfunction\b',s)),'literal_branch_loop_tokens':len(re.findall(r'\b(?:if|elseif|for|while|repeat)\b',s))})
edges=collections.defaultdict(set)
for consumer, symbols in uses.items():
    for sym in symbols:
        if len(providers[sym])==1:
            provider=next(iter(providers[sym]))
            if provider!=consumer: edges[consumer,provider].add(sym)
print(json.dumps({'scope':__doc__,'candidate_edges':[{'consumer':c,'provider':p,'symbols':sorted(s)} for (c,p),s in sorted(edges.items())],'review_size_indicators':sorted(complexity,key=lambda r:-r['literal_branch_loop_tokens'])},indent=2))
