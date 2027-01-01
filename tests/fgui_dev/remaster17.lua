-- (17.0) The remaster: portrait bezels and the minimap's slim ring (FantasyGlassUI/Remaster17.lua).
local ns={db={theme='SIG_ASTRAL'},MEDIA='Interface\\AddOns\\FantasyGlassUI\\Media\\'}
local themes={SIG_ASTRAL={key='SIG_ASTRAL'},SIG_ROYAL_SOVEREIGN={key='SIG_ROYAL_SOVEREIGN'},SIG_GLACIER={key='SIG_GLACIER'},
 SIG_AMETHYST={key='SIG_AMETHYST'},SIG_MIXED={key='SIG_MIXED',parts={rims='SIG_GLACIER'}}}
function ns.SignatureTheme(k) return themes[k or ''] end
function ns.SignatureFolder(t) return t and (t.folder or t.key:sub(5):lower()) or nil end
local kinds={}
function ns.StarcutKind(f) return kinds[f] or 'player' end
function ns.StarcutFrames() return true end
local n=0
local function test(name,fn) fn(); n=n+1; print('PASS remaster17: '..name) end
assert(loadfile('FantasyGlassUI/Remaster17.lua'))('FantasyGlassUI',ns)
local B=ns.MEDIA..'starcut\\bezel\\'

test('a redrawn design has its bezel, in the shape asked for',function()
 assert(ns.BezelArt17('SIG_ASTRAL','DIAMOND')==B..'astral_diamond')
 assert(ns.BezelArt17('SIG_ROYAL_SOVEREIGN','ROUNDED')==B..'royal_sovereign_rounded')
 assert(ns.BezelArt17('SIG_GLACIER','SQUARE')==B..'glacier_square')
end)
test('an unknown shape is the diamond',function()
 assert(ns.BezelArt17('SIG_ASTRAL','STAR')==B..'astral_diamond')
 assert(ns.BezelArt17('SIG_ASTRAL',nil)==B..'astral_diamond')
end)
test('a theme with no bezel art, a legacy theme or no theme has none',function()
 assert(ns.BezelArt17('SIG_AMETHYST','DIAMOND')==nil)
 assert(ns.BezelArt17('FANTASY','DIAMOND')==nil)
 assert(ns.BezelArt17(nil,'DIAMOND')==nil)
end)
test('a mixed design wears the bezel of the design its rims come from',function()
 assert(ns.BezelArt17('SIG_MIXED','CLIPPED')==B..'glacier_clipped')
end)
test('the bezel is sized so its opening is the portrait',function()
 local size,mask,inset=ns.BezelGeometry17('DIAMOND',98)
 assert(size==128 and mask=='bezel\\mask_diamond' and inset==98/4+1)
 size,mask,inset=ns.BezelGeometry17('SQUARE',108)
 assert(size==128 and mask=='bezel\\mask_square' and inset==3)
 size,mask=ns.BezelGeometry17('NOPE',49)
 assert(size==64 and mask=='bezel\\mask_diamond')
end)
test('bezels show on the player, target and focus frames, in a redrawn design, unless turned off',function()
 local f,party={}, {}
 kinds[party]='party'
 ns.db={theme='SIG_ASTRAL'}
 assert(ns.BezelFor17(f)==B..'astral_diamond')
 ns.db.portraitShape17='CLIPPED'
 assert(ns.BezelFor17(f)==B..'astral_clipped')
 assert(ns.BezelFor17(party)==nil)
 ns.db.portraitBezel17=false
 assert(ns.BezelFor17(f)==nil)
 ns.db={theme='SIG_AMETHYST'}
 assert(ns.BezelFor17(f)==nil)
end)
test('the shape choices are the four, diamond first',function()
 assert(#ns.PORTRAIT_SHAPES17==4 and ns.PORTRAIT_SHAPES17[1]=='DIAMOND' and ns.PORTRAIT_SHAPES17[4]=='SQUARE')
end)
test('the minimap ring is its own art, in the accent',function()
 assert(ns.MapRingArt17()==ns.MEDIA..'starcut\\map_ring17')
 ns.db={theme='SIG_ASTRAL'}
 assert(ns.MapRingOn17()==true)
 ns.db.minimapRing17=false
 assert(ns.MapRingOn17()==false)
end)
test('the art the code names is in the add-on',function()
 for _,d in ipairs({'astral','royal_sovereign','glacier','aurora','dragonfire','eclipse','emerald_grove','obsidian','sapphire'}) do
  for _,s in ipairs({'diamond','rounded','clipped','square'}) do assert(io.open('FantasyGlassUI/Media/starcut/bezel/'..d..'_'..s..'.tga'),d..s):close() end
 end
 for _,s in ipairs({'diamond','rounded','clipped','square'}) do assert(io.open('FantasyGlassUI/Media/starcut/bezel/mask_'..s..'.tga')):close() end
 assert(io.open('FantasyGlassUI/Media/starcut/map_ring17.tga')):close()
end)
assert(n==9)
