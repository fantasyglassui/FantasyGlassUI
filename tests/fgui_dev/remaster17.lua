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
test('the divider over the bar is the design\'s own, or the plain one in the accent',function()
 local art,own=ns.BarDividerArt17('SIG_GLACIER')
 assert(art==ns.MEDIA..'starcut\\signature\\glacier\\divider.tga' and own==true)
 art,own=ns.BarDividerArt17('MIDNIGHT')
 assert(art==ns.MEDIA..'divider.tga' and own==false)
 assert(io.open('FantasyGlassUI/Media/starcut/signature/glacier/divider.tga')):close()
 assert(io.open('FantasyGlassUI/Media/divider.tga')):close()
end)
test('glass is at least as strong as the floor, unless the switch is off',function()
 ns.db={}
 assert(ns.GlassStrength17(25,55)==55 and ns.GlassStrength17(70,55)==70)
 ns.db.glassPanels17=false
 assert(ns.GlassStrength17(25,55)==25)
end)
test('the welcome opens once per account, never in safe mode',function()
 assert(ns.Welcome17Due({})==true)
 assert(ns.Welcome17Due({welcome17Seen=true})==false)
 assert(ns.Welcome17Due({safeMode=true})==false)
 assert(ns.Welcome17Due(nil)==false or ns.root~=nil)
end)
test('skipping the welcome puts back everything it changed, and only that',function()
 local db={theme='MIDNIGHT',accent='VIOLET',portraitShape17='DIAMOND',minimapRound=false,role='TANK',ufW=222}
 local snap=ns.Welcome17Snapshot(db)
 db.theme,db.accent,db.portraitShape17,db.minimapRound,db.role,db.ufW='SIG_ASTRAL','FROST','SQUARE',true,'HEALER',300
 assert(ns.Welcome17Restore(db,snap)==true)
 assert(db.theme=='MIDNIGHT' and db.accent=='VIOLET' and db.portraitShape17=='DIAMOND' and db.minimapRound==false and db.role=='TANK')
 assert(db.ufW==300)
 assert(ns.Welcome17Restore(db,snap)==false)
end)
test('the divider goes over the top bar stacked on the main one',function()
 local function btn(l,r,b,t,shown) return {GetTop=function()return t end,GetBottom=function()return b end,GetLeft=function()return l end,GetRight=function()return r end,IsVisible=function()return shown~=false end} end
 local main={{},btn(0,40,0,40),btn(400,440,0,40)}
 local two={{},btn(0,40,44,84),btn(400,440,44,84)}
 local three={{},btn(0,40,88,128),btn(400,440,88,128)}
 assert(ns.BarDividerTop17({main,two,three})==three)
 assert(ns.BarDividerTop17({main,three,two})==three)
 two[2]=btn(0,40,44,84,false)
 assert(ns.BarDividerTop17({main,two,three})==main)
 local side={{},btn(900,940,44,84),btn(1300,1340,44,84)}
 assert(ns.BarDividerTop17({main,side})==main)
 local far={{},btn(0,40,300,340),btn(400,440,300,340)}
 assert(ns.BarDividerTop17({main,far})==main)
end)
test('the 17.0 layout lands each panel at the mockup spot, scaled by the screen',function()
 ns.db={ufW=240}
 for _,h in ipairs({900,1080,2158}) do
  local k=h/900
  for _,e in ipairs(ns.LAYOUT17) do
   local pos,scale=ns.Layout17Place(e,h)
   assert(pos[1]==e.point and pos[2]==e.rel)
   -- where it lands on the screen, in screen units: the offset times the panel's scale
   assert(math.abs(pos[3]*scale-e.x*k)<1e-6 and math.abs(pos[4]*scale-e.y*k)<1e-6,e.key)
   assert(scale>=0.5 and scale<=ns.LAYOUT17_SCALE_MAX)
  end
 end
 local _,s1=ns.Layout17Place(ns.LAYOUT17[1],2158)
 assert(math.abs(s1-2158/900)<1e-6)
 ns.db.ufW=300
 local _,s2=ns.Layout17Place(ns.LAYOUT17[1],900)
 assert(math.abs(s2-0.8)<1e-6)
end)
test('the 17.0 layout goes on and comes off, leaving everything as it was',function()
 local db={ufW=240,pos={ufPlayer={'CENTER','CENTER',-250,-180}},scale={tracker=1.2},minimapRound=false,engineBars={[2]={off=true}}}
 ns.db=db
 assert(ns.Layout17Into(db,1080))
 assert(db.layout17 and db.minimapRound==true and db.minimapCut=='NONE')
 assert(db.pos.ufPlayer[1]=='LEFT' and db.scale.ufPlayer and db.engineBars[1].padding==7 and db.engineBars[2].off==true)
 assert(ns.Layout17Back(db))
 assert(db.pos.ufPlayer[1]=='CENTER' and db.pos.ufPlayer[3]==-250 and db.scale.tracker==1.2 and db.scale.ufPlayer==nil)
 assert(db.pos.ufTarget==nil and db.minimapRound==false and db.minimapCut==nil and db.minimapDiamond==nil)
 assert(db.engineBars[1].padding==nil and db.engineBars[2].off==true and db.engineBars[2].padding==nil)
 assert(not db.layout17 and not db.layout17Before and not ns.Layout17Back(db))
end)
test('each bar over Bar 1 lifts the frames and cast bar a row; Bar 3 sits over Bar 2',function()
 local db={barEngine=true,engineBars={}}
 assert(select(1,ns.Layout17Rows(db))==2)
 db.engineBars[3]={off=true}; local r,two=ns.Layout17Rows(db); assert(r==1 and two==true)
 db.engineBars[2]={off=true}; r,two=ns.Layout17Rows(db); assert(r==0 and two==false)
 assert(ns.Layout17Rows({barEngine=false})==0)
 local player,bar3
 for _,e in ipairs(ns.LAYOUT17) do if e.key=='ufPlayer' then player=e elseif e.key=='fgbar3' then bar3=e end end
 ns.db={ufW=240}
 local p0=ns.Layout17Place(player,900,0); local p2=ns.Layout17Place(player,900,2)
 assert(p2[4]-p0[4]==2*ns.LAYOUT17_ROW)
 local a=ns.Layout17Place(bar3,900,1,false); local b=ns.Layout17Place(bar3,900,2,true)
 assert(math.abs((b[4]-a[4])*(46/38)-ns.LAYOUT17_ROW)<1e-9)
end)
test('17.0 frames stand in for 16.x ones only while the 17.0 build is loaded and its setting is on',function()
 assert(ns.Remastered17()==nil and ns.Replaced17('unitFrames')==false and ns.To17('')==false)
 local sent
 _G.FantasyGlassUI17={dispatch=function(m) sent=m end,current={hud=true,party=false,raid=true,playerCast=true},settings={fields={}}}
 assert(ns.Replaced17('unitFrames') and ns.Replaced17('raidFrames') and ns.Replaced17('playerCast'))
 assert(ns.Replaced17('ufParty')==false and ns.Replaced17('bagWindow')==false)
 _G.FantasyGlassUI17.current.hud=false
 assert(ns.Replaced17('unitFrames')==false and ns.Replaced17('raidFrames')==false)
 _G.FantasyGlassUI17.current={}
 _G.FantasyGlassUI17.settings.fields={hud={default=true},party={default=true}}
 assert(ns.Replaced17('unitFrames') and ns.Replaced17('ufParty'))
 assert(ns.To17('') and sent=='' and ns.To17('setup') and sent=='setup' and ns.To17('bags')==false)
 assert(ns.To17('move') and sent=='move')
 local moved=false; ns.ToggleMove=function() moved=true end
 sent=nil; assert(ns.To17('move more') and moved and sent==nil)
 ns.ToggleMove=nil
 _G.FantasyGlassUI17=nil
end)
assert(n==18)
