local function read(p)local f=io.open((p:gsub('%.tga$','.blp')),'rb') or assert(io.open(p,'rb'));local s=f:read('*a');f:close();return s end
local function art32(s)return #s>20 and ((s:sub(1,4)=='BLP2' and s:byte(9)==2) or s:byte(17)==32)end -- (17.0) a DXT BLP2 (tools/art_blp.py; opaque art is DXT1 without alpha) or a 32-bit TGA

local ns={themes={OLD1={style='CELESTIAL',name='Old'},OLD2={style='CELESTIAL',name='Moon'},GLACIER={style='GLASS',name='Glacier'}},themeOrder={'OLD1','OLD2','GLACIER'},db={theme='SIG_ASTRAL'},MEDIA='Media/'}
assert(loadfile('FantasyGlassUI/SignatureThemes.lua'))('FantasyGlassUI',ns)
local n=0
for _,key in ipairs(ns.SIGNATURE_ORDER) do
 local family=ns.SignatureTheme(key).family
 for _,role in ipairs({'pane','sky_feature','constellation'}) do
  local asset=ns.SignatureTexturePath(key,role,'windows')
  local should=(role=='pane' and family=='GLASS') or (role~='pane' and family=='CELESTIAL')
  assert((asset~=nil)==should)
  if asset then
   local f=read('FantasyGlassUI/Media/starcut/'..asset:gsub('\\','/')..'.tga')
   assert(art32(f));n=n+1
   assert(not ns.SignatureTexturePath(key,role,'windows','MANUAL'))
   assert(not ns.SignatureTexturePath(key,role,'windows','MINIMAL'))
   ns.ThemeDetailsOn=function()return false end;assert(not ns.SignatureTexturePath(key,role,'windows'));ns.ThemeDetailsOn=nil
   ns.IsHighContrast=function()return true end;assert(not ns.SignatureTexturePath(key,role,'windows'));ns.IsHighContrast=nil
  end
 end
end
assert(n==15)
print('PASS 15 additional surface asset paths, family/mode/detail/accessibility gating')
local skin=read('FantasyGlassUI/Skin.lua')
local a=assert(skin:find('local SIGNATURE_CHARTS',1,true));local b=assert(skin:find('function ns:RefreshSignatureSky()',a,true))
assert(load('local ns=...\n'..skin:sub(a,b-1)))(ns)
local function tex()return {n=0,SetTexture=function(t,p)t.path=p;t.n=t.n+1 end,SetTexCoord=function(t,...)t.uv={...}end,SetShown=function(t,v)t.shown=v end}end
ns.CelestialFor=function(x)return x end
local t=tex();ns.SetConstellation(t,'SIG_ASTRAL');assert(t.path:find('astral',1,true) and t.uv[2]==1)
ns.SetConstellation(t,'SIG_NEBULA');assert(t.path:find('nebula',1,true) and t.n==2)
ns.SetConstellation(t,'SIG_NEBULA');assert(t.n==2)
ns.SetConstellation(t,'OLD2');assert(t.path=='Media/constellations' and t.uv[1]==.25)
assert(ns.ThemeConstellation('OLD1')==0 and ns.ThemeConstellation('OLD2')==1)
local sky=tex();ns.SetSkyFeature(sky,'SIG_ECLIPSE');assert(sky.path:find('eclipse',1,true) and sky.shown and sky.uv[2]==1)
ns.db.signatureArtMode='MANUAL';ns.SetSkyFeature(sky,'SIG_ECLIPSE');assert(sky.path=='Media/skyfeatures' and sky.shown and sky.uv[2]~=nil)
ns.SetSkyFeature(sky,'OLD1');assert(not sky.shown)
print('PASS live sky/constellation path switching, atlas restoration and stable old chart order')
local source=read('FantasyGlassUI/ThemeCharacter.lua')
local first=assert(source:find('function ns:GlassPane(frame)',1,true));local last=assert(source:find('-- 64: a wax seal',first,true))
ns.db.theme='SIG_GLACIER';ns.db.signatureArtMode='BALANCED';ns.style='GLASS';ns.theme={light={1,1,1},accent={.5,.5,1}}
ns.GlassSubStyle=function()return ns.db.theme=='GLACIER' and 'crystal' or nil end
ns.IsSecret=function()return false end
local function new()
 local t=tex();t.SetPoint=function()end;t.SetBlendMode=function(self,v)self.blend=v end;t.SetVertexColor=function()end;return t
end
local frame={CreateTexture=new,GetWidth=function()return 640 end,GetHeight=function()return 320 end,HookScript=function(self,_,f)self.fit=f end}
local details={}
local update=assert(load([[local ns,details=...
local function ThemeKey()return ns.db.theme end
local function Detail(t,how)details[t]=how end
local function PaintDetail(t,how)t:SetShown(how.when());if t.shown then how.paint(t)end end
]]..source:sub(first,last-1)..'\nreturn PaintDetail'))(ns,details)
local pane=ns:GlassPane(frame);assert(pane.path:find('glacier',1,true) and pane.uv[2]==1 and pane.blend=='BLEND')
ns.db.theme='SIG_PLATINUM';update(pane,details[pane]);assert(pane.path:find('platinum',1,true))
ns.db.theme='GLACIER';update(pane,details[pane]);assert(pane.path=='Media/glass_crystal' and pane.uv[2]==2.5 and pane.blend=='ADD')
ns.db.theme='SIG_GLACIER';ns.db.signatureArtMode='MANUAL';update(pane,details[pane]);assert(not pane.shown)
print('PASS same-handle glass surface refresh and original tiled crystal fallback')
