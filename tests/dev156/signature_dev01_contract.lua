local function read(p)local f=assert(io.open(p));local s=f:read('*a');f:close();return s end
local function sl(p,a,b)local s=read(p);local i=assert(s:find(a,1,true));local j=assert(s:find(b,i+#a,true));return s:sub(i,j-1)end
local function test(n,f)f();print('PASS Signature DEV01: '..n)end
local ns={}
local core='FantasyGlassUI/Core.lua'
local function setup()
 local n={}
 local src='local ns=...\n'..sl(core,'ns.themes = {','\nns.fontStyles = {') -- theme block followed by another local table? use exact end below
 local t=read(core);local a=assert(t:find('ns.themes = {',1,true));local b=assert(t:find('\n}',a,true))
 local function loadsrc(x)assert(load('local ns=...\n'..x))(n)end
 loadsrc(t:sub(a,b+1));loadsrc(sl(core,'ns.themeOrder = {','ns.colors = {}'))
 loadsrc(sl(core,'ns.accents = {','\n-- Accent colors'))
 return n
end
-- Extract only literal theme, accent and font definitions; avoid game-client initialization.
local function tableBlock(n,text,key)
 local i=assert(text:find(key..' = {',1,true));local j=assert(text:find('\n}',i,true))
 assert(load('local ns=...\n'..text:sub(i,j+1)))(n)
end
local text=read(core)
tableBlock(ns,text,'ns.themes');tableBlock(ns,text,'ns.accents');tableBlock(ns,text,'ns.fontStyles')
assert(load('local ns=...\n'..sl(core,'ns.themeOrder = {','ns.colors = {}')))(ns)
local legacy={};for k,v in pairs(ns.themes)do legacy[k]=v end
local n=#ns.themeOrder
assert(loadfile('FantasyGlassUI/SignatureThemes.lua'))('FantasyGlassUI',ns)
ns.IsSecret=function()return false end
test('15 new entries, every original definition remains the exact same table, three curated five-theme groups and 190 legacy themes',function()
 assert(n==190 and #ns.themeOrder==205 and #ns.SIGNATURE_ORDER==15)
 local groups={}
 for _,k in ipairs(ns.themeOrder)do local t=ns.themes[k];local g=ns.SignaturePickerGroup(t);groups[g]=(groups[g] or 0)+1 end
 assert(groups.Glass==nil and groups.GLASS==5 and groups.FANTASY==5 and groups.CELESTIAL==5 and groups.LEGACY==190)
 assert(ns.SignaturePickerGroup({custom={}})=='MINE')
 for k,v in pairs(legacy)do assert(ns.themes[k]==v)end
 for i,k in ipairs(ns.SIGNATURE_ORDER)do assert(ns.themeOrder[i]==k)end
end)
test('all palette roles, fonts, accents, shipped material/corner paths and six existing art variants are valid',function()
 local function exists(p)local f=io.open('FantasyGlassUI/Media/'..p:gsub('%.tga$','.blp'),'rb') or assert(io.open('FantasyGlassUI/Media/'..p,'rb'));f:close()end
 for _,key in ipairs(ns.SIGNATURE_ORDER)do
  local t,meta=ns.themes[key],ns.SignatureTheme(key)
  assert(ns.accents[t.accent],t.accent);assert(ns.fontStyles[t.font],t.font)
  for _,role in ipairs({'bg','border','rim','grain','light','plate','text','dim','faint','btn'})do for i=1,3 do assert(type(t[role][i])=='number' and t[role][i]>=0 and t[role][i]<=1)end end
  for _,role in ipairs({'ring','ring_shine','facet_ring','bar_glow','star','map_cut_ring','gem_ring','aura_ring','bar_edge'})do exists('starcut/renaissance/'..meta.art:lower()..'/'..role..'.tga')end
  if meta.material then exists('panel_'..meta.material..'.tga')end
  if meta.corner then exists('corner_'..meta.corner..'.tga')end
 end
end)
test('signature artwork controls only apply to current signature theme, preserve manual settings and refuse combat',function()
 ns.db={theme='SIG_GLACIER',starcutDesign='LEGACY',starcutComponentDesigns={bars='OBSIDIAN'}}
 ns.CanColdLoadAddon=function()return true end;ns.ApplyStarcut=function()end
 assert(ns.SignatureArtDesign(ns.db.theme,'portraits')=='FROST')
 assert(ns.SignatureArtDesign(ns.db.theme,'groups')=='COMPETITIVE')
 assert(ns:CycleSignatureMode() and ns.SignatureMode()=='MINIMAL')
 assert(ns.SignatureArtDesign(ns.db.theme,'portraits')=='MINIMAL' and ns.SignatureStrengthFactor()==.72)
 assert(ns:CycleSignatureMode() and ns.SignatureMode()=='ORNATE' and ns.SignatureStrengthFactor()==1.12)
 assert(ns:CycleSignatureMode() and ns.SignatureMode()=='MANUAL')
 assert(not ns.SignatureArtDesign(ns.db.theme,'portraits') and ns.db.starcutDesign=='LEGACY' and ns.db.starcutComponentDesigns.bars=='OBSIDIAN')
 ns.CanColdLoadAddon=function()return false end;assert(not ns:CycleSignatureMode())
 ns.db.theme='SMOKE';ns.CanColdLoadAddon=function()return true end;assert(not ns:CycleSignatureMode() and not ns.SignatureArtDesign('SMOKE','bars'))
end)
test('legacy theme ID and signature theme ID are unambiguous',function()
 ns.Tr=function(_,t)return t end
 assert(load('local ns=...\n'..sl(core,'function ns:ThemeName','-- A theme\'s colors')))(ns)
 local src=sl(core,'local function ThemeWords(s)','-- /fgui theme <name>')
 assert(load('local ns=...\nlocal function Distance() return 99 end\n'..src))(ns)
 assert(ns:ThemeByName('OBSIDIAN')=='OBSIDIAN')
 assert(ns:ThemeByName('SIG_OBSIDIAN')=='SIG_OBSIDIAN')
 assert(ns:ThemeByName('Signature: Obsidian')=='SIG_OBSIDIAN')
end)
print('4 Signature DEV01 contracts passed')
