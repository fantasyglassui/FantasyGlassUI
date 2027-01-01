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
 _G.FantasyGlassUI17={dispatch=function(m) sent=m end,current={hud=true,party=false,raid=true,playerCast=true},settings={fields={}},health={ready={inspected=true}}}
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
-- (17.0 in Fantasy Glass UI: integration fixes)
local function Build17(o)
 local F={dispatch=function(m) o.sent=m end,settings={fields={hud={default=true},party={default=true},raid={default=true},playerCast={default=true},
  auraView={default='Both'},resources={default=true},links={default='All'},offsetX={default=0},bossFrames={default=true},arenaFrames={default=true}}},health={ready={}},safe=true,
  store={schema=27},client={character=function() return 'Tengenn - Forever' end}}
 for k,v in pairs(o.F or {}) do F[k]=v end
 _G.FantasyGlassUI17=F
 return F
end
test('before 17.0 reads its settings, the saved row decides: HUD off keeps 16.x frames, safe mode puts 17.0 aside',function()
 local o={}; local F=Build17(o)
 assert(ns.Replaced17('unitFrames')==true)                    -- (no saved row: the defaults)
 _G.FantasyGlassUIRemastered27DB={schema=27,characters={['Tengenn - Forever']={prefs={hud=false},rev=1}}}
 assert(ns.Replaced17('unitFrames')==false and ns.Replaced17('raidFrames')==false)
 _G.FantasyGlassUIRemastered27DB=nil
 _G.FantasyGlassUIRemastered26DB={schema=26,characters={['Tengenn - Forever']={prefs={raid=false},rev=1}}}
 assert(ns.Replaced17('unitFrames')==true and ns.Replaced17('raidFrames')==false)   -- (an older generation's row, as 17.0 reads it)
 _G.FantasyGlassUIRemastered26DB=nil
 _G.FantasyGlassUIRemastered27DB={schema=27,characters={['Tengenn - Forever']={prefs={},safe=true,rev=1}}}
 assert(ns.Replaced17('unitFrames')==false)
 _G.FantasyGlassUIRemastered27DB=nil
 F.health.ready.inspected=true; F.current={hud=true}; F.safe=true
 assert(ns.Replaced17('unitFrames')==false)                    -- (17.0 in its safe mode draws nothing)
 F.safe=false
 assert(ns.Replaced17('unitFrames')==true)
 _G.FantasyGlassUI17=nil
end)
test('17.0\'s aura strip, class resources and linked rows take the 16.x jobs only while they show',function()
 local o={}; local F=Build17(o)
 F.health.ready.inspected=true; F.safe=false
 F.current={hud=true,auraView='Both',resources=true,links='All',bossFrames=false,arenaFrames=false}
 assert(ns.Replaced17('auraBuffs') and ns.Replaced17('classBar') and ns.Replaced17('ufFocus') and ns.Replaced17('ufPet'))
 assert(ns.Replaced17('ufBoss')==false and ns.Replaced17('ufArena')==false)
 -- (17.0 in Fantasy Glass UI: boss and arena frames) 17.0's own frames take the job, each by its setting
 F.current.bossFrames=true; assert(ns.Replaced17('ufBoss') and not ns.Replaced17('ufArena'))
 F.current.arenaFrames=true; assert(ns.Replaced17('ufArena'))
 F.current.bossFrames,F.current.arenaFrames=nil,nil; assert(ns.Replaced17('ufBoss') and ns.Replaced17('ufArena'))   -- (the default: on)
 F.current.bossFrames,F.current.arenaFrames=false,false
 F.current.auraView='Player'; assert(ns.Replaced17('auraBuffs'))
 F.current.auraView='Target'; assert(ns.Replaced17('auraBuffs')==false)
 F.current.auraView='Off'; assert(ns.Replaced17('auraBuffs')==false)
 F.current.resources=false; assert(ns.Replaced17('classBar')==false)
 F.current.links='Focus'; assert(ns.Replaced17('ufFocus') and not ns.Replaced17('ufPet'))
 F.current.links='Off'; assert(not ns.Replaced17('ufFocus') and not ns.Replaced17('ufPet'))
 F.current.links='Opponents'; assert(ns.Replaced17('ufBoss') and ns.Replaced17('ufArena'))
 F.current={hud=false,auraView='Both',resources=true,links='Opponents',bossFrames=true}
 assert(not ns.Replaced17('auraBuffs') and not ns.Replaced17('classBar') and not ns.Replaced17('ufBoss'))
 _G.FantasyGlassUI17=nil
end)
test('the game\'s frames put away keep their events and come back working; focus, pet and bosses only while 17.0 shows them',function()
 local o={}; local F=Build17(o)
 F.health.ready.inspected=true; F.safe=false
 local function Frame(name)
  local f={parent='UIParent',events=true}
  function f:SetParent(p) self.parent=p end
  function f:GetParent() return self.parent end
  function f:UnregisterAllEvents() self.events=false end
  _G[name]=f
  return f
 end
 local player,target,focus,pet,boss=Frame('PlayerFrame'),Frame('TargetFrame'),Frame('FocusFrame'),Frame('PetFrame'),Frame('Boss1TargetFrame')
 ns.hidden={Hide=function() end}
 function InCombatLockdown() return false end
 F.current={hud=true,links='Off',party=false,raid=false,playerCast=false,bossFrames=false,arenaFrames=false}
 assert(ns:Park17())
 assert(target.parent==ns.hidden and target.events==true and player.parent==ns.hidden)
 assert(focus.parent=='UIParent' and pet.parent=='UIParent' and boss.parent=='UIParent')
 F.current.links='All'; ns:Park17()
 assert(focus.parent==ns.hidden and pet.parent==ns.hidden and boss.parent=='UIParent')
 F.current.links='Opponents'; ns:Park17()
 assert(focus.parent=='UIParent' and boss.parent==ns.hidden)
 -- (17.0 in Fantasy Glass UI: boss and arena frames) 17.0's own boss and arena frames put the game's away, each by its setting
 local arena=Frame('ArenaEnemyFramesContainer')
 F.current.links='All'; F.current.bossFrames=true; ns:Park17()
 assert(boss.parent==ns.hidden and arena.parent=='UIParent')
 F.current.arenaFrames=true; ns:Park17()
 assert(arena.parent==ns.hidden and arena.events==true)
 F.current.bossFrames,F.current.arenaFrames=false,false; ns:Park17()
 assert(boss.parent=='UIParent' and arena.parent=='UIParent')
 F.current.hud=false; F.current.bossFrames,F.current.arenaFrames=true,true; ns:Park17()
 assert(target.parent=='UIParent' and target.events==true and boss.parent=='UIParent' and player.parent=='UIParent' and arena.parent=='UIParent')
 for _,n in ipairs({'PlayerFrame','TargetFrame','FocusFrame','PetFrame','Boss1TargetFrame','ArenaEnemyFramesContainer'}) do _G[n]=nil end
 ns.hidden=nil; InCombatLockdown=nil
 _G.FantasyGlassUI17=nil
end)
test('17.0 answers the commands it does the job of; the core keeps its own, and /fgui classic runs the 16.x one',function()
 for _,m in ipairs({'','setup','studio','hud on','layout','profiles','status','windows','windows inventory','alerts','tools','rules','rules pause','move','move x'}) do
  assert(ns.Goes17(m),m)
 end
 for _,m in ipairs({'studio designer','windows reset','alerts list','rules enable','move more','guide','gold','plan','bars','gallery','check','safe','undo','report','help','packs','perf','market','set Bulwark'}) do
  assert(not ns.Goes17(m),m)
 end
 local o={}; local F=Build17(o)
 assert(ns.Goes17('set hud off') and ns.Goes17('set offsetX 40') and not ns.Goes17('set Tank gear'))
 assert(ns.To17('status')==true and o.sent=='status')
 assert(ns.To17('classic status')=='status' and ns.To17('classic')==false)
 assert(ns.To17('guide')==false and ns.To17('windows reset')==false)
 local moved; ns.ToggleMove=function() moved=true end
 o.sent=nil; assert(ns.To17('move more')==true and moved and o.sent==nil)
 ns.ToggleMove=nil
 assert(ns.Knows17('units') and ns.Knows17('Formation raid') and not ns.Knows17('nonsense') and not ns.Knows17(''))
 _G.FantasyGlassUI17=nil
 assert(not ns.Knows17('units') and ns.To17('status')==false)
end)
test('every word the 17.0 build answers is in the list the core hands on, and nothing else',function()
 local src=io.open('FantasyGlassUI_Remastered/Bootstrap/Launch.lua'):read('*a')
 local words={help=true}
 for w in src:gmatch('cmd=="(%w+)"') do words[w]=true end
 for body in src:gmatch('local %w+=%(%{([^}]*)%}%)%[cmd%]') do
  for w in body:gmatch('(%w+)=') do words[w]=true end
 end
 for w in pairs(words) do assert(ns.WORDS17[w],w) end
 for w in pairs(ns.WORDS17) do assert(words[w],w) end
end)
test('/fgui help is one list: 17.0\'s commands first, the core\'s that 17.0 now answers as /fgui classic',function()
 local lines={{'Everyday'},{'/fgui','open the options'},{'/fgui move','arrange your panels'},{'/fgui guide','your quest guides'},{'/fgui setup layout','the setup again'},{'/fgui move more','the other panels'}}
 assert(ns.Help17(lines)==lines)
 local o={}; Build17(o)
 local out=ns.Help17(lines)
 assert(out[1][1]=='Fantasy Glass UI 17.0' and out[1][2]==nil and out[2][1]=='/fgui')
 local by={}
 for _,l in ipairs(out) do if l[2] then by[l[1]]=l[2] end end
 assert(by['/fgui classic']=='the 16.x settings window' and by['/fgui classic move']=='arrange your panels')
 local seen={}
 for _,l in ipairs(out) do if l[2] then assert(not seen[l[1]],l[1]); seen[l[1]]=true end end
 assert(by['/fgui guide']=='your quest guides' and by['/fgui move more']=='the other panels' and by['/fgui classic setup layout'])
 for _,l in ipairs(ns.HELP17) do assert(by[l[1]]==l[2]) end
 _G.FantasyGlassUI17=nil
end)
test('the minimap button, info bar and keys open 17.0\'s studio; /fgui safe takes 17.0 along',function()
 local o={}; Build17(o)
 assert(ns.Open17('')==true and o.sent=='' and ns.Open17('move') and o.sent=='move')
 ns.safeMode=true; o.sent=nil
 assert(ns.Open17('')==false and o.sent==nil)
 ns.safeMode=nil
 assert(ns.Safe17(true) and o.sent=='safe' and ns.Safe17(false) and o.sent=='resume')
 _G.FantasyGlassUI17=nil
 assert(ns.Open17('')==false and ns.Safe17(true)==false)
end)
test('a HUD switched in a session asks once for a /reload when the wrong frames are up',function()
 assert(ns.Reload17Note(true,true,true,false))                 -- (17.0's on, 16.x's still up)
 assert(ns.Reload17Note(false,false,true,false))               -- (17.0's off, 16.x's never started)
 assert(ns.Reload17Note(false,false,false,false)==nil)         -- (16.x's unit frames are switched off anyway)
 assert(ns.Reload17Note(true,false,true,false)==nil and ns.Reload17Note(false,true,true,false)==nil)
 assert(ns.Reload17Note(true,true,true,true)==nil)
end)
-- (17.0) 17.0 everywhere, in its look: 16.x's theme follows the 17.0 design (FantasyGlassUI/Look17.lua)
local function LoadLook(over)
 local m={db={},themes={},MEDIA=ns.MEDIA}
 for k,v in pairs(over or {}) do m[k]=v end
 assert(loadfile('FantasyGlassUI/Look17.lua'))('FantasyGlassUI',m)
 return m
end
local NINE={'Obsidian','Glacier','Sapphire','Royal Sovereign','Dragonfire','Emerald Grove','Astral','Eclipse','Aurora'}
test('each of the nine 17.0 designs is its own 16.x Signature design, and its art is in the add-on',function()
 local m=LoadLook()
 local sig=io.open('FantasyGlassUI/SignatureThemes.lua'):read('*a')
 local style=io.open('FantasyGlassUI_Remastered/Presentation/Style.lua'):read('*a')
 local seen={}
 for _,d in ipairs(NINE) do
  local key=m.Follow17Key(d)
  assert(key and not seen[key],d); seen[key]=true
  assert(sig:find('{"'..key:sub(5)..'", "'..d..'"',1,true),key)
  assert(style:find(d:find(' ') and ('["'..d..'"]={') or (d..'={'),1,true),d)
  local folder=d:lower():gsub(' ','_')
  assert(io.open('FantasyGlassUI/Media/starcut/signature/'..folder..'/divider.tga'),folder):close()
  assert(io.open('FantasyGlassUI/Ornaments/'..folder..'.tga'),folder):close()
  assert(m.Ornament17Path(d)=='Interface\\AddOns\\FantasyGlassUI\\Ornaments\\'..folder..'.tga')
 end
 assert(m.Follow17Key('Amethyst')==nil and m.Follow17Key(nil)==nil and m.Ornament17Path('Nope')==nil)
 for _,f in ipairs({'Corner','Enamel','Shade'}) do assert(io.open('FantasyGlassUI/Menu/'..f..'.tga'),f):close() end
end)
test('following 17.0 keeps the player\'s own theme once, and wears the design with its exact accent',function()
 local m=LoadLook()
 local db={theme='MIDNIGHT',accent='VIOLET',customAccent={.1,.2,.3}}
 assert(m.Follow17Into(db,'Astral',{.77,.66,1})==true)
 assert(db.theme=='SIG_ASTRAL' and db.accent=='CUSTOM' and db.customAccent[1]==.77 and db.customAccent[3]==1)
 assert(db.follow17Keep.theme=='MIDNIGHT' and db.follow17Keep.accent=='VIOLET' and db.follow17Keep.customAccent[2]==.2)
 assert(m.Follow17Into(db,'Astral',{.77,.66,1})==false)
 assert(m.Follow17Into(db,'Dragonfire',{1,.53,.27})==true and db.theme=='SIG_DRAGONFIRE' and db.follow17Design=='Dragonfire')
 assert(db.follow17Keep.theme=='MIDNIGHT')
 assert(m.Follow17Into(db,'Nope',{1,1,1})==false and db.theme=='SIG_DRAGONFIRE')
end)
test('the player\'s own theme comes back, exactly as it was',function()
 local m=LoadLook()
 local db={theme='SIG_GLACIER'}
 m.Follow17Into(db,'Aurora',{.39,.98,.85})
 assert(m.Follow17Back(db)==true)
 assert(db.theme=='SIG_GLACIER' and db.accent==nil and db.customAccent==nil and db.follow17Keep==nil and db.follow17Design==nil)
 assert(m.Follow17Back(db)==false and db.theme=='SIG_GLACIER')
end)
test('the palette follows the 17.0 design and its backing while the build is on, and the player\'s theme after',function()
 local built
 local F={dispatch=function() end,style={designs={Eclipse={'Celestial',{1,.74,.43},{.095,.055,.14},{.65,.46,.92}}}},current={design='Eclipse'}}
 local m=LoadLook({Remastered17=function() return F end})
 m.themes.SIG_ECLIPSE={bg={.1,.1,.1},style='CELESTIAL'}
 m.BuildPalette=function(self) built=self.themes[self.db.theme] end
 m=LoadLook({Remastered17=function() return F end,themes=m.themes,BuildPalette=m.BuildPalette})
 m.db={theme='SMOKE',accent='AZURE'}
 m:BuildPalette()
 assert(m.db.theme=='SIG_ECLIPSE' and m.db.accent=='CUSTOM' and m.db.customAccent[2]==.74)
 assert(built.bg[1]==.095 and built.style=='CELESTIAL' and m.themes.SIG_ECLIPSE.bg[1]==.1)
 assert(m.Follow17On()==true and m.Ornament17():find('eclipse.tga',1,true))
 m.db.follow17=false
 m:BuildPalette()
 assert(m.db.theme=='SMOKE' and m.db.accent=='AZURE' and m.db.follow17Keep==nil and built==nil)
 assert(m.Follow17On()==false and m.Ornament17()==nil)
 m.db.follow17=nil
 m:BuildPalette()
 assert(m.db.theme=='SIG_ECLIPSE')
 F=nil
 m:BuildPalette()
 assert(m.db.theme=='SMOKE' and m.db.follow17Keep==nil)
end)
test('until 17.0 has read its settings, the design followed last time is worn',function()
 local F={dispatch=function() end,style={designs={Glacier={'Glass',{.76,.96,1},{.08,.16,.23},{.35,.65,.85}}}}}
 local m=LoadLook({Remastered17=function() return F end,BuildPalette=function() end})
 m.db={theme='SIG_GLACIER',follow17Design='Glacier'}
 m:BuildPalette()
 assert(m.db.theme=='SIG_GLACIER' and m.db.accent=='CUSTOM' and m.Follow17On())
 m.db={theme='SMOKE'}
 m:BuildPalette()
 assert(m.db.theme=='SMOKE' and m.Follow17On()==false)
end)
test('the window trim is 17.0\'s: its title ink lifted toward white',function()
 local m=LoadLook()
 local r,g,b=m.Trim17Color({1,.5,0})
 assert(math.abs(r-1)<1e-9 and math.abs(g-.66)<1e-9 and math.abs(b-.32)<1e-9)
 assert(m.Trim17Color(nil)==1)
end)
assert(n==32)
