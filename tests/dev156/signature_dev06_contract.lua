local function read(p)local f=io.open((p:gsub('%.tga$','.blp')),'rb') or assert(io.open(p,'rb'));local s=f:read('*a');f:close();return s end
local function art32(s)return #s>20 and ((s:sub(1,4)=='BLP2' and s:byte(9)==2) or s:byte(17)==32)end -- (17.0) a DXT BLP2 (tools/art_blp.py; opaque art is DXT1 without alpha) or a 32-bit TGA

local function block(s,a,b)local i=assert(s:find(a,1,true));local j=assert(s:find(b,i+#a,true));return s:sub(i,j-1)end
local ns={themes={},themeOrder={},db={theme='SIG_GLACIER'},MEDIA='Media/'}
assert(loadfile('FantasyGlassUI/SignatureThemes.lua'))('FantasyGlassUI',ns)
ns.StarcutArt=function()return 'original-facet' end
local count=0
for _,key in ipairs(ns.SIGNATURE_ORDER) do
 ns.db.theme=key
 for _,r in ipairs({'action_ring','slot_ring','control_ring','divider'}) do
  local part=(r=='action_ring' or r=='slot_ring') and 'buttons' or 'windows'
  local p=assert(ns.SignatureTexturePath(key,r,part))
  local data=read('FantasyGlassUI/Media/starcut/'..p:gsub('\\','/')..'.tga')
  assert(art32(data))
  for _,mode in ipairs({'MINIMAL','MANUAL'}) do assert(not ns.SignatureTexturePath(key,r,part,mode)) end
  assert(ns.SignatureTexturePath(key,r,part,'ORNATE'))
  assert(not ns.SignatureTexturePath(key,r,'groups'))
  count=count+1
 end
end
assert(count==60)
print('PASS 60 compact assets, 15 themes, correct modes and group exclusion')
ns.db.theme='SIG_GLACIER'
assert(ns.SignatureFacetArt('action'):find('action_ring',1,true))
assert(ns.SignatureFacetArt('slot'):find('slot_ring',1,true))
assert(ns.SignatureFacetArt()== 'original-facet')
ns.StarcutComponentOverride=function(part)return part=='buttons' and 'LEGACY' or nil end
assert(ns.SignatureFacetArt('action')=='original-facet')
assert(ns.SignatureControlArt():find('control_ring',1,true))
ns.StarcutComponentOverride=function(part)return part=='windows' and 'LEGACY' or nil end
assert(ns.SignatureControlArt()=='gem_ring')
assert(ns.SignatureFacetArt('action'):find('action_ring',1,true))
ns.StarcutComponentOverride=nil
for _,f in ipairs({'ColorVision','IsHighContrast','StarcutStrong'}) do
 ns[f]=function()return true end
 assert(ns.SignatureFacetArt('slot')=='original-facet' and ns.SignatureControlArt()=='gem_ring')
 ns[f]=nil
end
print('PASS independent buttons/windows overrides, external facet fallback, accessibility')
local callbacks={}
function ns:OnTheme(f)callbacks[#callbacks+1]=f end
local skin=read('FantasyGlassUI/Skin.lua')
local bind=assert(load('local ns=...\n'..block(skin,'local signatureDividers =','-- A jewelled divider line,')..'\nreturn function(t,f)signatureDividers[t]=f;SignatureDivider(t,f)end'))(ns)
local tex={n=0,SetTexture=function(t,p)t.path=p;t.n=t.n+1 end}
bind(tex,'old-divider');assert(tex.path:find('glacier',1,true));callbacks[1]();assert(tex.n==1)
ns.db.theme='SIG_ROSE_QUARTZ';callbacks[1]();assert(tex.n==2 and tex.path:find('rose_quartz',1,true))
ns.ThemeDetailsOn=function()return false end;callbacks[1]();assert(tex.n==3 and tex.path=='old-divider')
ns.ThemeDetailsOn=nil;callbacks[1]();assert(tex.n==4)
ns.db.signatureArtMode='MANUAL';callbacks[1]();assert(tex.n==5 and tex.path=='old-divider')
print('PASS divider rebind, no repeated writes, details and manual fallback')
ns.db.signatureArtMode='BALANCED'
ns.StarcutOn=function()return true end
local controls=read('FantasyGlassUI/StarcutControls.lua')
local part=block(controls,'function ns.StarcutControlsOn()','local function Piece(')
assert(load('local ns=...\n'..part))(ns)
local calls=0
local obj={}
ns:StarcutFollow(obj,function() calls=calls+1 end)
ns:ApplyStarcutControls();local before=calls
ns:ApplyStarcutControls();assert(calls==before)
ns.db.theme='SIG_GLACIER';ns:ApplyStarcutControls();assert(calls==before+1)
ns.db.signatureArtMode='MINIMAL';ns:ApplyStarcutControls();assert(calls==before+2)
ns:ApplyStarcutControls();assert(calls==before+2)
print('PASS same-family controls repaint once, no repeated follower work')
