local f=assert(io.open('FantasyGlassUI/Skin.lua'));local s=f:read('*a');f:close()
local a=assert(s:find('function ns:Repaint()',1,true));local b=assert(s:find('-- Four thin textures',a,true))
local painted,fonts,ns,seen={}, {}, {}, {}
local second={SetVertexColor=function() seen.second=(seen.second or 0)+1 end}
local font={suiFamily=true,suiFit=function() seen.font=(seen.font or 0)+1 end}
local first={SetVertexColor=function() seen.first=(seen.first or 0)+1;painted[second]={SetVertexColor={'x'}};fonts[font]={12} end}
painted[first]={SetVertexColor={'x'}}
function ns:Role() return 1,1,1 end
local env=setmetatable({ns=ns,painted=painted,fonts=fonts,fontShadow={},themeHooks={},lookGen=0,paintedGen=0},{__index=_G})
assert(load(s:sub(a,b-1),'repaint-contract','t',env))()
ns:Repaint();assert(seen.first==1 and not seen.second and not seen.font)
ns:Repaint();assert(seen.first==2 and seen.second==1 and seen.font==1)
print('repaint registry snapshot contract passed')
