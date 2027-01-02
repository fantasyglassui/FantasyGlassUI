local function read(p)local f=io.open((p:gsub('%.tga$','.blp')),'rb') or assert(io.open(p,'rb'));local s=f:read('*a');f:close();return s end
local function art32(s)return #s>20 and ((s:sub(1,4)=='BLP2' and s:byte(9)==2) or s:byte(17)==32)end -- (17.0) a DXT BLP2 (tools/art_blp.py; opaque art is DXT1 without alpha) or a 32-bit TGA

local ns={themes={},themeOrder={}}
assert(loadfile('FantasyGlassUI/SignatureThemes.lua'))('FantasyGlassUI',ns)
ns.db={theme='SIG_GLACIER'}
local count=0
for _,key in ipairs(ns.SIGNATURE_ORDER) do
 for _,role in ipairs({'ring','ring_shine','facet_ring','aura_ring','map_cut_ring','round_ring','gem_ring','star','bar_edge','bar_glow','panel','corner'}) do
  local p=ns.SignatureTexturePath(key,role,'portraits')
  if (role=='panel' or role=='corner') and ns.SignatureTheme(key).family~='FANTASY' then assert(not p)
  else
   assert(p and p:find(key:sub(5):lower(),1,true))
   local s=read('FantasyGlassUI/Media/starcut/'..p:gsub('\\','/')..'.tga')
   assert(art32(s)) -- alpha artwork
   count=count+1
  end
 end
end
assert(count==160)
print('PASS 160 shipped production assets resolve to valid art (DXT BLP2 or 32-bit TGA)')
assert(ns.SignatureTexturePath('SIG_GLACIER','ring','portraits'))
assert(ns.SignatureTexturePath('SIG_GLACIER','ring','portraits','ORNATE'))
assert(not ns.SignatureTexturePath('SIG_GLACIER','ring','portraits','MINIMAL'))
assert(not ns.SignatureTexturePath('SIG_GLACIER','ring','portraits','MANUAL'))
assert(not ns.SignatureTexturePath('SIG_GLACIER','ring','groups'))
assert(not ns.SignatureTexturePath('SIG_GLACIER','../bad','portraits'))
assert(not ns.SignatureTexturePath('GLACIER','ring','portraits'))
ns.StarcutComponentOverride=function(part) if part=='bars' then return 'LEGACY' end end
assert(not ns.SignatureTexturePath('SIG_GLACIER','bar_edge','bars'))
assert(ns.SignatureTexturePath('SIG_GLACIER','ring','portraits'))
for _,f in ipairs({'ColorVision','IsHighContrast','StarcutStrong'}) do
 ns[f]=function()return true end
 assert(not ns.SignatureTexturePath('SIG_GLACIER','ring','portraits'))
 ns[f]=nil
end
print('PASS manual, minimal, groups, component override, accessibility, legacy and role fallback')
local a=ns.SignatureArtIdentity();ns.db.theme='SIG_ROSE_QUARTZ'
assert(ns.SignatureArtDesign(ns.db.theme,'portraits')=='FROST' and a~=ns.SignatureArtIdentity())
assert(ns.SignatureTexturePath('SIG_GLACIER','ring','portraits')~=ns.SignatureTexturePath(ns.db.theme,'ring','portraits'))
local b=ns.SignatureArtIdentity();ns.db.signatureArtMode='ORNATE';assert(b~=ns.SignatureArtIdentity())
print('PASS independent same-recipe theme identity, preview and mode cache key')
local source=read('FantasyGlassUI/Companion.lua')
local first=assert(source:find('local function RefreshSignatureMapArt()',1,true))
local last=assert(source:find('ns:OnTheme(RefreshSignatureMapArt)',first,true))
local function tex()return {n=0,SetTexture=function(self,p)self.path=p;self.n=self.n+1 end,SetBlendMode=function(self,p)self.blend=p end}end
local round={tex=tex(),originalArt='old-round',originalBlend='ADD'}
local diamond={rim=tex(),stars={tex(),tex()}}
ns.MEDIA='Media/'
local refresh=assert(load('local ns,roundRing,diamondRing=...\n'..source:sub(first,last-1)..'\nreturn RefreshSignatureMapArt'))(ns,round,diamond)
ns.db.signatureArtMode='BALANCED';refresh();assert(round.tex.path:find('rose_quartz',1,true) and round.tex.blend=='BLEND');assert(diamond.rim.path:find('rose_quartz',1,true));assert(diamond.stars[2].path:find('rose_quartz',1,true))
refresh();assert(round.tex.n==1 and diamond.rim.n==1 and diamond.stars[2].n==1)
ns.db.theme='SIG_GLACIER';refresh();assert(round.tex.path:find('glacier',1,true) and diamond.rim.n==2)
ns.db.signatureArtMode='MANUAL';refresh();assert(round.tex.path=='old-round' and round.tex.blend=='ADD' and diamond.rim.path=='Media/starcut\\ring' and diamond.stars[2].path=='Media/starcut\\star')
print('PASS round and diamond minimap updates reuse handles, avoid repeated writes and restore original textures')
