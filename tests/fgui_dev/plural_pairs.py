"""Audit single-line literal TrN pairs and locale availability; not native-language grammar certification."""
import json,pathlib,re,shutil,subprocess,tempfile,sys
root=pathlib.Path(__file__).resolve().parents[2]
pattern=re.compile(r'ns:TrN\([^\n]*?,\s*"((?:[^"\\]|\\.)*)",\s*"((?:[^"\\]|\\.)*)"\s*\)')
pairs=set()
for p in root.glob('FantasyGlassUI*/**/*.lua'):
 if 'FantasyGlassUI_Locales' not in p.parts:
  for a,b in pattern.findall(p.read_text(encoding='utf-8-sig')):pairs.add((json.loads('"'+a+'"'),json.loads('"'+b+'"')))
keys=sorted({k for pair in pairs for k in pair})
code='FantasyGlassUI={locales={}}; (function() for l in io.lines("FantasyGlassUI_Locales/FantasyGlassUI_Locales.toc") do local f=l:gsub("%s+$","") if f:match("%.lua$") then assert(loadfile((("FantasyGlassUI_Locales/"..f):gsub("\\\\","/"))))() end end end)(); local keys={'+','.join(json.dumps(k,ensure_ascii=False) for k in keys)+'}; local out={}; for k,t in pairs(FantasyGlassUI.locales) do local missing={}; for i,s in ipairs(keys)do if type(t[s])~="string" or t[s]=="" then missing[#missing+1]=tostring(i) end end; out[#out+1]=k..":"..table.concat(missing,",") end; return table.concat(out,"\\n")'
try:from lupa import LuaRuntime
except ImportError:LuaRuntime=None
if LuaRuntime:
 import os;os.chdir(root);output=LuaRuntime().execute(code)
else:
 with tempfile.TemporaryDirectory() as tmp:
  p=pathlib.Path(tmp)/'pairs.lua';p.write_text('local function audit()\n'+code+'\nend\nprint(audit())',encoding='utf-8');output=subprocess.check_output([shutil.which('texlua') or 'lua',str(p)],cwd=root,text=True,timeout=60)
result={}
for line in output.splitlines():
 lang,_,indices=line.partition(':');result[lang]=[keys[int(i)-1] for i in indices.split(',') if i]
assert len(result)>=8
print(json.dumps({'scope':__doc__,'pairs':len(pairs),'distinct_keys':len(keys),'missing_by_locale':result},indent=2,ensure_ascii=False));sys.exit(any(result.values()))
