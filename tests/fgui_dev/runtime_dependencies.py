"""Observe cross-file Lua calls in isolated mocked regression fixtures. Not a production trace.
Usage: python tests/fgui_dev/runtime_dependencies.py output.json
"""
import ctypes as C, ctypes.util, collections, json, os, pathlib, sys, tempfile
root=pathlib.Path(__file__).resolve().parents[2]; os.chdir(root);os.environ['FGUI_LINE_HITS']='1'
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent)); from moved_files import PRELUDE as MOVED_PRELUDE  # (15.6) files moved to packs
lib=ctypes.util.find_library('lua5.4') or ctypes.util.find_library('lua5.3');assert lib,'Lua shared library required'
l=C.CDLL(lib);l.luaL_newstate.restype=C.c_void_p;l.luaL_openlibs.argtypes=[C.c_void_p];l.luaL_loadstring.argtypes=[C.c_void_p,C.c_char_p];l.lua_pcallk.argtypes=[C.c_void_p,C.c_int,C.c_int,C.c_int,C.c_longlong,C.c_void_p];l.lua_tolstring.argtypes=[C.c_void_p,C.c_int,C.c_void_p];l.lua_tolstring.restype=C.c_char_p;l.lua_close.argtypes=[C.c_void_p]
rows={}; files=set(); suites=[]
with tempfile.TemporaryDirectory() as tmp:
 for i,p in enumerate(sorted(pathlib.Path('tests/fgui_dev').glob('*.lua'))):
  outfile=pathlib.Path(tmp)/f'{i}.tsv'
  code=MOVED_PRELUDE+r'''local edges,files={},{};local info=debug.getinfo;local match=string.match
local function addon(s) return s and match(s,'^@(FantasyGlassUI[%%w_]*/[^\t\n]+%%.lua)$') end
local function hook(event)
 local b=info(2,'S'); local target=addon(b.source); if not target then return end;files[target]=true
 -- Tail calls replace the caller; omit rather than assign a false edge.
 if event~='call' then return end
 local a=info(3,'Sl');local source=a and addon(a.source)
 if not source or source==target then return end
 local k=source..'\t'..a.currentline..'\t'..target..'\t'..b.linedefined
 edges[k]=(edges[k] or 0)+1
end
debug.sethook(hook,'c');local ok,e=pcall(dofile,%s);debug.sethook();if not ok then error(e)end
local f=assert(io.open(%s,'w'));for k,v in pairs(edges)do f:write(k,'\t',v,'\n')end;for k in pairs(files)do f:write(k,'\n')end;f:close()'''%(json.dumps(str(p)),json.dumps(str(outfile)))
  # Python percent formatting must not interpret Lua patterns
  s=l.luaL_newstate();l.luaL_openlibs(s)
  try:
   status=l.luaL_loadstring(s,code.encode()) or l.lua_pcallk(s,0,0,0,0,None)
   if status:raise RuntimeError(l.lua_tolstring(s,-1,None).decode(errors='replace'))
  finally:l.lua_close(s)
  suites.append(p.name)
  for line in outfile.read_text().splitlines():
   fields=line.split('\t')
   if len(fields)==1:files.add(line);continue
   a,ln,b,defn,n=fields;k=(a,int(ln),b,int(defn));r=rows.setdefault(k,{'calls':0,'fixtures':[]});r['calls']+=int(n);r['fixtures'].append(p.name)
# SCCs: observed circular calls may be legitimate runtime interactions, NOT startup cycles.
graph=collections.defaultdict(set)
for a,_,b,_ in rows:graph[a].add(b)
def reach(start):
 seen=set(); todo=[start]
 while todo:
  n=todo.pop()
  for q in graph[n]-seen:seen.add(q);todo.append(q)
 return seen
reachability={n:reach(n) for n in list(graph)};groups=[];visited=set()
for n in sorted(reachability):
 if n in visited:continue
 g=sorted({q for q in reachability[n] if n in reachability.get(q,set())}|{n});visited.update(g)
 if len(g)>1:groups.append(g)
all_files={p.relative_to(root).as_posix() for p in root.glob('FantasyGlassUI*/**/*.lua')}
result={'scope':'Mocked regression call hook; palette matrix sampled, direct Lua caller/callee only; excludes tail calls, C-mediated calls, excerpts, unexercised paths and real-client behavior. Observed cycles do not imply startup cycles.','fixtures':suites,'observed_called_files':sorted(files),'unobserved_files':sorted(all_files-files),'file_edges':len({(a,b) for a,_,b,_ in rows}),'callsite_edges':len(rows),'strongly_connected_file_groups':groups,'edges':[dict(consumer=a,line=ln,provider=b,definition_line=d,**v) for (a,ln,b,d),v in sorted(rows.items())]}
pathlib.Path(sys.argv[1]).write_text(json.dumps(result,indent=2)+'\n');print('Observed',len(files),'files,',result['file_edges'],'file edges,',len(rows),'callsite edges')
