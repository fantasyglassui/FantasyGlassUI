-- Source-executed contracts with mocked game API. Run from development root.
format=string.format
local n=0
local function test(name,fn)fn();n=n+1;print('PASS DEV08: '..name)end
local function read(p)local f=assert(io.open(p,'rb'));local s=f:read('*a');f:close();return s end
local function slice(p,a,b)local s=read(p);local i=assert(s:find(a,1,true));local j=assert(s:find(b,i+#a,true));return s:sub(i,j-1)end
local function run(src,env)return assert(load(src,'dev08','t',setmetatable(env,{__index=_G})))()end
local function loadmod(file,ns)return assert(loadfile('FantasyGlassUI/'..file..'.lua'))('FantasyGlassUI',ns)end

test('host factory defers all seven hosts, builds once, restores caller context, and skips absent Planner',function()
 local present=false;local ns={optionIndex={},ReforgedRecorderWanted=function()return present end,indexingTab='outer',indexingHead='header'}
 local O={pages={},buildingSheet='outerSheet'};run(slice('FantasyGlassUI_Options/Shared.lua','function O.InstallHostFactory','ns.optUI = O'),{ns=ns,O=O})
 local count,defs=0,{};for _,id in ipairs({'look','layout','combat','profiles','bars','tools','guide'})do defs[#defs+1]={id,function()end} end
 O.InstallHostFactory(defs,function(id,build)count=count+1;assert(ns.indexingTab==id);O.buildingSheet='temporary';return {id=id}end)
 assert(count==0 and next(O.pages)==nil)
 local p=O.EnsureHost('look');assert(p and O.EnsureHost('look')==p and count==1)
 assert(ns.indexingTab=='outer' and ns.indexingHead=='header' and O.buildingSheet=='outerSheet')
 O.IndexHosts();assert(count==6 and O.pages.guide==nil);present=true;O.IndexHosts();assert(count==7 and O.pages.guide)
 O.IndexHosts();assert(count==7)
end)
test('failed and reentrant host builds cannot duplicate frames or leave partial search records',function()
 local ns={optionIndex={{label='old'}},indexingTab='outer'};local O={pages={}}
 run(slice('FantasyGlassUI_Options/Shared.lua','function O.InstallHostFactory','ns.optUI = O'),{ns=ns,O=O})
 local count=0;O.InstallHostFactory({{'look',function()end}},function(id)count=count+1;assert(not O.EnsureHost(id));ns.optionIndex[2]={label='bad'};error('failure')end)
 assert(not O.EnsureHost('look'));assert(not O.EnsureHost('look') and count==1 and #ns.optionIndex==1 and ns.indexingTab=='outer' and O.hostStates.look=='failed')
end)
test('tool editors are lazy and reused by numeric and named keys, full index only builds missing editors',function()
 local T={listBlocks={},ruleBlocks={}};local ns={toolLists={{key='a'},{key='b'}},toolRules={{key='c'}},optionIndex={},indexingTab='outside'}
 local count=0
 run(slice('FantasyGlassUI_Options/Tools.lua','    local defs = { list = ns.toolLists','    -- A single link hook'),{T=T,ns=ns,Block=function(def)count=count+1;assert(ns.indexingTab=='tools');return {key=def.key}end})
 assert(count==0);local f=T.GetBlock('list','b');assert(f==T.GetBlock('list',2) and count==1 and ns.indexingTab=='outside')
 T.IndexBlocks();assert(count==3);T.IndexBlocks();assert(count==3 and T.ruleBlocks.c)
end)
test('gold activity and CSV are physically optional without clearing live gold settings or saved history',function()
 local history={[5]={quest={secs=120,gold=100,items=50}}}
 local ns={root={goldActivity={me=history},goldDays={me={[20261201]=100,[20261202]=200}}},db={},IsSecret=function()return false end,NewModule=function()end,Guard=function(_,_,f)return f end,Every=function()end,After=function()end,CharKey=function()return 'me'end,Tr=function(_,s)return s end}
 function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
 loadmod('EconomyActivity',ns);assert(ns.GoldWeekCommand and ns.ShowRepairForecast and ns.ACTIVITY_NAMES.quest=='Questing')
 assert(not ns.ActivityTotals and not ns.ShowActivities and ns.root.goldActivity.me==history)
 _G.FantasyGlassUI=ns;assert(loadfile('FantasyGlassUI_Analytics/ActivityHistory.lua'))();assert(loadfile('FantasyGlassUI_Analytics/EconomyExport.lua'))()
 assert(ns.ActivityStore(false)==history and ns.ActivityTotals(history,5,5)[1].perHour==4500)
 assert(ns.ActivityAdd(history,5,'quest',60,50,0));assert(history[5].quest.secs==180)
 assert(ns.GoldCSV(ns.root,{}):find('me,2026%-12%-02,200,100'))
end)
test('shared meter and timer geometry keeps original insets and optional collision gap',function()
 local ns={};run(slice('FantasyGlassUI/Skin.lua','function ns:AlignBarLabels','-- A one-line label.'),{ns=ns})
 local function label()return {points={},ClearAllPoints=function(s)s.points={}end,SetPoint=function(s,...)s.points[#s.points+1]={...}end}end
 local a,b=label(),label();ns:AlignBarLabels(a,b,14,6);assert(a.points[1][2]==14 and b.points[1][2]==-14 and a.points[2][2]==b and a.points[2][4]==-6)
 ns:AlignBarLabels(a,b,3);assert(#a.points==1 and a.points[1][2]==3 and b.points[1][2]==-3)
end)
test('tab poller starts only after discovery, shares registry and ignores hidden or unreadable tabs',function()
 local active,callback,calls,starts=false,nil,0,0;local ns={SafeBool=function(o,k)return o[k] and o[k]()end}
 function ns:ScopedEvery(_,_,fn)callback=fn;return function()if not active then active=true;starts=starts+1 end end,function()active=false end end
 ns.RenderPanelTab=function()calls=calls+1 end;ns.RenderIconTab=function()calls=calls+10 end
 run(slice('FantasyGlassUI/Skin.lua','do\n    local tracked = setmetatable','local IsTexture ='),{ns=ns})
 assert(not active);local a={IsVisible=function()return true end};local b={IsVisible=function()return true end};local hidden={IsVisible=function()return false end}
 ns:WatchSkinTab(a,'panel');ns:WatchSkinTab(b,'icon');ns:WatchSkinTab(hidden,'panel');assert(active and starts==1);callback();assert(calls==11)
 local mark={IsShown=function()return true end};assert(ns:TabSelectionChanged(a,mark)==true and ns:TabSelectionChanged(a,mark)==nil)
 mark.IsShown=function()return false end;assert(ns:TabSelectionChanged(a,mark)==false)
end)
local function frameFixture()
 local frames,mods,preview,clock={}, {},nil,0
 local ns={db={},theme={accent={.3,.5,.7}},IsSecret=function()return false end,Guard=function(_,_,f)return f end,Tr=function(_,s)return s end,NewModule=function(_,k,f)mods[k]=f end}
 local no=function()end
 function CreateFrame(_,name)
  local f={name=name,scripts={},shown=true,events={}}
  for _,k in ipairs({'SetSize','SetHeight','SetPoint','SetStatusBarTexture','SetMinMaxValues','SetValue','SetStatusBarColor','SetAlpha','SetText','SetFormattedText','RegisterUnitEvent'})do f[k]=no end
  f.SetScript=function(self,k,v)self.scripts[k]=v end
  f.RegisterEvent=function(self,e)self.events[e]=true end
  f.Show=function(self)self.shown=true end;f.Hide=function(self)self.shown=false end
  frames[#frames+1]=f;return f
 end
 ns.NewStatusBar=function()return CreateFrame()end;ns.NewText=function()return CreateFrame()end
 ns.OnTheme=no;ns.StarcutStyleBar=no;ns.RegisterMovable=no;ns.RegisterPreview=function(_,fn)preview=fn end
 ns.After=no;ns.Usable=function()return true end;ns.Kill=no;ns.Silence=no;ns.Paint=no
 ns.ScopedEvery=function(_,_,_,fn)ns.tick=fn;return function()ns.running=true;return true end,function()ns.running=false;return true end end
 GetTime=function()return clock end
 return ns,frames,mods,function(on)preview(on)end,function(t)clock=t end
end
test('breath timer scheduling wakes on start, sleeps on stop, and supports preview',function()
 local ns,frames,mods,preview=frameFixture()
 GetMirrorTimerInfo=function()return 'UNKNOWN' end;GetMirrorTimerProgress=nil
 loadmod('MirrorBars',ns);mods.mirrorBars()
 local ev;for _,f in ipairs(frames)do if f.events.MIRROR_TIMER_START then ev=f end end;assert(ev and not ns.running)
 ev.scripts.OnEvent(ev,'MIRROR_TIMER_START','BREATH',60000,60000,-1,0,'Breath');assert(ns.running)
 ev.scripts.OnEvent(ev,'MIRROR_TIMER_STOP','BREATH');assert(ns.running==false)
 preview(true);assert(ns.running);preview(false);assert(ns.running==false)
end)
test('swing updates arm on swing or preview and disarm after the fade',function()
 local ns,frames,mods,preview,setClock=frameFixture()
 C_SwingTimer=nil;Enum=nil
 loadmod('SwingTimer',ns);mods.swingTimer()
 local ev,holder;for _,f in ipairs(frames)do if f.events.PLAYER_SWING then ev=f end;if f.name=='FantasyGlassUISwing' then holder=f end end
 assert(holder and ev and not holder.scripts.OnUpdate)
 ev.scripts.OnEvent(ev,'PLAYER_SWING',1,nil);assert(holder.scripts.OnUpdate);setClock(2);holder.scripts.OnUpdate();assert(not holder.scripts.OnUpdate)
 preview(true);assert(holder.scripts.OnUpdate);holder.scripts.OnUpdate();preview(false);assert(not holder.scripts.OnUpdate)
end)
test('quick setup rejects invalid choices and first construction hides before registering completion',function()
 local ns={db={role='TANK'},SetRole=function(s,v)s.db.role=v end};_G.FantasyGlassUI=ns
 assert(loadfile('FantasyGlassUI_Options/SetupQuick15.lua'))()
 assert(ns:QuickSetupPick('role','invalid')==0 and ns.db.role=='TANK');assert(ns:QuickSetupPick('role','HEALER')==1 and ns.db.role=='HEALER')
 local s=read('FantasyGlassUI_Options/SetupQuick15.lua');assert(s:find('frame:Hide()\n    frame:SetScript("OnHide"',1,true))
end)
test('all dynamic family sound pack paths resolve to shipped assets',function()
 local ns={db={soundPack=true},MEDIA='Media\\'}
 run(slice('FantasyGlassUI/Skin.lua','local PACK_KIND =','function ns.PlayPackSound'),{ns=ns})
 local function check(p)local f=assert(io.open('FantasyGlassUI/'..p:gsub('\\','/'),'rb'));f:close()end
 for _,family in ipairs({'GLASS','FANTASY','CELESTIAL'})do ns.style=family
  for _,kit in ipairs({'IG_MAINMENU_OPTION','IG_MAINMENU_OPEN','IG_MAINMENU_CLOSE'})do check(ns.SoundPackFile(kit)) end
  for _,kind in ipairs({'yell','party','warn','name'})do check(ns.SoundPackOwn(kind))end
 end
end)
print(n..' DEV08 contracts passed')
