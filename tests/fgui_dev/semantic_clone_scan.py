"""Lexical clone inventory over all Lua sources except four known data files.
Preserves identifiers/literals, ignores whitespace/comments. Exact token matches are
candidates, not proof of semantic equivalence; do not automatically rewrite them.
"""
import collections, json, pathlib, re, sys
root=pathlib.Path(__file__).resolve().parents[2]
# Long comments/strings preserve the Lua delimiter depth, quoted strings preserve literals.
lex=re.compile(r'''--\[(=*)\[.*?\]\1\]|--[^\n]*|\[(=*)\[.*?\]\2\]|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'|[A-Za-z_]\w*|(?:0[xX][\da-fA-F]+|\d+(?:\.\d+)?(?:[eE][+-]?\d+)?)|\.\.\.|\.\.|==|~=|<=|>=|[^\s]''',re.S)
paths=[]; streams=[]; lines=[]; tokenids={}; summaries=[]; helpers=collections.defaultdict(list)
for p in sorted(root.glob('FantasyGlassUI*/**/*.lua')):
 rel=p.relative_to(root).as_posix()
 if rel.startswith('FantasyGlassUI_Locales/') or p.name in ('GuidesAlliance.lua','GuidesHorde.lua','ThemeNotesData.lua'):continue
 s=p.read_text(encoding='utf-8-sig'); n=1; previous=0; ts=[]; ls=[]
 for m in lex.finditer(s):
  n+=s.count('\n',previous,m.start()); v=m[0];previous=m.end()
  if not v.startswith('--'):ts.append(tokenids.setdefault(v,len(tokenids)+1));ls.append(n)
  n+=v.count('\n')
 paths.append(rel);streams.append(ts);lines.append(ls);summaries.append(dict(file=rel,tokens=len(ts),lines=len(s.splitlines())))
 # Small semantic-equivalence candidates have too few tokens for the long-fragment pass.
 for m in re.finditer(r'(?m)^[ \t]*local function (\w+)\(([^)\n]*)\)[ \t]+([^\n]+?)[ \t]+end[ \t]*(?:--[^\n]*)?$',s):
  body=m[3]; sig=tuple(x[0] for x in lex.finditer(m[2]+' -> '+body) if not x[0].startswith('--'))
  helpers[sig].append(dict(file=rel,line=s.count('\n',0,m.start())+1,name=m[1]))
# Rolling hash identifies 36-token seeds; verify actual tokens before extending.
W=36; M=(1<<64)-1; B=1000003; power=pow(B,W-1,1<<64); first={}; matches=[]; skip=set();max_records=25000
for f,t in enumerate(streams):
 if len(t)<W:continue
 h=0
 for v in t[:W]:h=(h*B+v)&M
 for i in range(len(t)-W+1):
  if i:h=((h-t[i-1]*power)*B+t[i+W-1])&M
  other=first.get(h)
  if other is None:first[h]=(f,i);continue
  g,j=other
  if g==f or t[i:i+W]!=streams[g][j:j+W]:continue
  # Only emit maximal left boundaries to avoid thousands of overlapping windows.
  if i>0 and j>0 and t[i-1]==streams[g][j-1]:continue
  k=W;u=streams[g]
  while i+k<len(t) and j+k<len(u) and t[i+k]==u[j+k]:k+=1
  if len(matches)<max_records:matches.append((k,g,j,f,i))
  else:skip.add(h)
matches.sort(reverse=True)
# Output all retained candidates with locations, not huge copied code blocks.
result={'scope':__doc__,'window_tokens':W,'files_scanned':len(paths),'tokens_scanned':sum(map(len,streams)),'candidate_limit':max_records,'candidate_limit_exceeded':bool(skip),'files':sorted(summaries,key=lambda a:-a['tokens']),'cross_file_exact_token_candidates':[dict(tokens=k,first=dict(file=paths[g],start=lines[g][j],end=lines[g][j+k-1]),second=dict(file=paths[f],start=lines[f][i],end=lines[f][i+k-1])) for k,g,j,f,i in matches],'short_helper_candidates':[dict(signature=' '.join(sig),locations=loc) for sig,loc in helpers.items() if len({x['file'] for x in loc})>1]}
pathlib.Path(sys.argv[1]).write_text(json.dumps(result,indent=2)+'\n');print('Scanned',len(paths),'files,',result['tokens_scanned'],'tokens;',len(matches),'cross-file candidates;',len(result['short_helper_candidates']),'short helper groups')
