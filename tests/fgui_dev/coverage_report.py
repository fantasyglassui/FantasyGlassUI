"""Optional Lua 5.3/5.4 line-hit report for mocked fixtures, not a full branch-coverage claim."""
import ctypes as C, ctypes.util, json, os, pathlib, sys, tempfile
root=pathlib.Path(__file__).resolve().parents[2];os.chdir(root)
os.environ["FGUI_LINE_HITS"]="1"  # sample the large pure-palette matrix under the costly line hook
lib=ctypes.util.find_library('lua5.4') or ctypes.util.find_library('lua5.3')
if not lib: raise SystemExit('Lua 5.3/5.4 shared library is required')
l=C.CDLL(lib);l.luaL_newstate.restype=C.c_void_p;l.luaL_openlibs.argtypes=[C.c_void_p];l.luaL_loadstring.argtypes=[C.c_void_p,C.c_char_p];l.lua_pcallk.argtypes=[C.c_void_p,C.c_int,C.c_int,C.c_int,C.c_longlong,C.c_void_p];l.lua_tolstring.argtypes=[C.c_void_p,C.c_int,C.c_void_p];l.lua_tolstring.restype=C.c_char_p;l.lua_close.argtypes=[C.c_void_p]
hits={}
with tempfile.TemporaryDirectory() as tmp:
    for i,p in enumerate(sorted(pathlib.Path('tests/fgui_dev').glob('*.lua'))):
        outfile=pathlib.Path(tmp)/f'{i}.tsv'
        code='''local hits={}; debug.sethook(function(_,line)
local info=debug.getinfo(2,'S'); local source=info and info.source
if source and source:match('^@FantasyGlassUI[%%w_]*[/\\\\]') then
local f=source:sub(2);local t=hits[f];if not t then t={};hits[f]=t end;t[line]=true end
end,'l')
local ok,err=pcall(dofile,%s);debug.sethook();if not ok then error(err) end
local f=assert(io.open(%s,'w'));for path,lines in pairs(hits) do for line in pairs(lines) do f:write(path,'\\t',line,'\\n') end end;f:close()'''%(json.dumps(str(p)),json.dumps(str(outfile)))
        s=l.luaL_newstate();l.luaL_openlibs(s)
        try:
            status=l.luaL_loadstring(s,code.encode()) or l.lua_pcallk(s,0,0,0,0,None)
            if status: raise SystemExit(l.lua_tolstring(s,-1,None).decode(errors='replace'))
        finally:l.lua_close(s)
        for line in outfile.read_text().splitlines():
            path,num=line.split('\t');hits.setdefault(path,set()).add(int(num))
result={'scope':'Observed source line hits from mocked tests; palette matrix sampled under the hook; excludes extracted code chunks and is not executable-line or branch coverage.','files_hit':len(hits),'distinct_line_hits':sum(map(len,hits.values())),'by_file':{k:sorted(v) for k,v in sorted(hits.items())}}
out=pathlib.Path(sys.argv[1]) if len(sys.argv)>1 else root/'coverage-line-hits.json';out.write_text(json.dumps(result,indent=2)+'\n');print(f'{result["files_hit"]} source files; {result["distinct_line_hits"]} distinct source line hits. See {out}')
