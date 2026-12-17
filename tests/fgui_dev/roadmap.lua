-- Set FGUI_BASE to a directory containing the first package's FantasyGlassUI folder.
local base=os.getenv('FGUI_BASE') or '.'
local frames,clock,combat,fps={},100,false,60
function GetTime() return clock end
function time() return 1700000000+clock end
function GetFramerate() return fps end
function InCombatLockdown() return combat end
function debugprofilestop() return os.clock()*1000 end
function CreateFrame() local f={scripts={},events={}}; function f:SetScript(k,v) self.scripts[k]=v end; function f:RegisterEvent(k) self.events[k]=true end; function f:UnregisterEvent(k) self.events[k]=nil end; frames[#frames+1]=f; return f end
local ns={root={},api={},toolCommands={},PrintRaw=function() end}
local A=ns.api
function A.RegisterCommand(k,v) ns.toolCommands[k]=v end
function A.RegisterToolWindow() end
function A.RegisterInfoPiece() end
local alerts=0; function A.Toast() alerts=alerts+1 end
function ns.PriceHouseKey() return 'Realm|Alliance' end
function ns.PriceEntry(id) if id==1 then return {price=150,day=3,hist={[1]=100,[2]=125,[3]=150},listed=10} end end
function ns.Today() return 3 end
function ns.DaysBetween(a,b) return b-a end
function ns.GoldItemValue(id) if id==1 then return 100,'auction',3 end end
function ns.RunLogged() return {{instance='Test',difficulty=1,kills=2,seconds=100}} end
function ns.RunKills(r) return r.kills end
function ns.RunLength(r) return r.seconds end
-- (15.6) RoadmapMarket and FantasyMarketIntelligence are in the optional Workbench pack: like the game, the core's
-- namespace is already the global FantasyGlassUI when a pack file runs.
_G.FantasyGlassUI=ns
local function loadAt(path,name) assert(loadfile(path..'/FantasyGlassUI/'..name..'.lua'))('FantasyGlassUI',ns) end
for _,n in ipairs({'NextRuntime','NextGathering','NextEconomy','NextAPI'}) do loadAt(base,n) end
for _,n in ipairs({'RoadmapCore','RoadmapWorld','RoadmapGather','RoadmapCombat','RoadmapPlanner','RoadmapUI'}) do loadAt('.',n) end
-- The Workbench pack loads after the whole core, with its own folder name and table as `...`.
local function loadPack(pack,name) assert(loadfile(pack..'/'..name..'.lua'))(pack,{}) end
loadPack('FantasyGlassUI_Workbench','RoadmapMarket')
local H=ns.roadmap; local W,M,F,C,P,U=H.world,H.market,H.gather,H.combat,H.planner,H.ui
local n=0; local function test(name,fn) fn(); n=n+1; print('PASS '..name) end
local function fire(e,...) for _,f in ipairs(frames) do if f.events[e] then f.scripts.OnEvent(f,e,...) end end end
local function approx(a,b) return math.abs(a-b)<1e-8 end
test('dependencies and cycles',function() assert(H.register('a',{requires={'b'},start=function() end})); assert(H.register('b',{requires={'a'},start=function() end})); assert(not H.enable('a')); assert(H.register('one',{start=function() end})); assert(H.register('two',{requires={'one'},start=function() end})); assert(H.enable('two')); assert(not H.disable('one')); assert(H.disable('two')); assert(H.disable('one')) end)
test('failed start cleans resources',function() local cleaned=0; assert(H.register('broken',{start=function(own) own(function() cleaned=cleaned+1 end); error('failure') end})); assert(not H.enable('broken')); assert(cleaned==1 and H.modules().broken.state=='failed') end)
test('adaptive throttling and combat deferral',function() assert(H.performance('adaptive')); local calls=0; local cancel=assert(H.job('work',1,function() calls=calls+1 end)); clock=105; fps=20; combat=true; H.tick(clock); assert(calls==0 and H.performance().factor==2); combat=false; H.tick(clock); assert(calls==1); H.tick(clock+1); assert(calls==1); assert(cancel()) end)
test('settings backup and restore',function() H.performance('light'); assert(H.backup()); H.performance('normal'); assert(H.restore()); assert(H.performance().mode=='light') end)
test('world observations and intervals',function() local key; for i=1,4 do key=assert(W.observe('rare',5,7,.2,.3,'Rare',1000+i*100)) end; assert(not W.observe('rare',5,7,.2,.3,'Rare',1401)); assert(W.interval(key).medianSeconds==100 and #W.list(7)==1); assert(not W.observe('rare',5,7,2,0,'bad',1500)) end)
test('route roundtrip and nearest neighbor',function() assert(W.import('FG14;route;7;0.8,0.9;0.1,0.1')); assert(W.import(W.export('route'))); local r=W.optimize('route',0,0); assert(r.points[1].x==.1 and #r.points==2); assert(not W.import('FG14;bad;7;2,0')); assert(not W.import('FG14;bad;7;loadstring()')) end)
test('travel and reputation scenarios',function() assert(W.travel(100,2,50).seconds==50); assert(W.reputation(100,220,50,10).runs==3) end)
test('market trend and thresholds',function() assert(M.watch(1,100,140)); assert(M.snapshot()); assert(alerts==1); assert(M.snapshot()); assert(alerts==1); local t=M.trend(1,2); assert(t.projected==200 and t.slopePerDay==25); assert(M.unwatch(1)); assert(#M.history(1)==0) end)
test('market sourcing and vendor scenarios',function() local r=M.source(5,{{quantity=3,unitCost=2,label='a'},{quantity=4,unitCost=4,label='b'}}); assert(r.cost==14 and r.complete); assert(M.vendor(100,1,.05,0,99).preferred=='vendor'); assert(M.roi(100,30).breakEvenCrafts==4); assert(M.flip(1,100,1,0,0).expected==25) end)
test('fishing catalog and efficiency',function() assert(F.catalog(7,1,100,'unknown','user lure')); assert(not F.guide(99)[1].eligible); assert(F.guide(100)[1].eligible); assert(F.efficiency(60,2,100).estimatedCopperPerHour==6000) end)
test('encounter capture and replay',function() assert(H.enable('combat')); fire('ENCOUNTER_START',2,'Boss',1,5); assert(C.note('interrupt',10)); assert(C.note('damage',11,100)); clock=clock+50; fire('ENCOUNTER_END',2,'Boss',1,5,1); local r=C.compare(2,1); assert(r.samples==1 and r.observedDamagePerRun==100 and r.medianSeconds==50); assert(#C.replay(1).events==2); assert(H.disable('combat')) end)
test('loot chance and run estimates',function() assert(approx(C.lootChance(.1,2).chance,.19)); assert(not C.lootChance(2,2)); assert(C.runEstimate('Test',1,2).medianSeconds==100) end)
test('planner chooses optimal feasible combination',function() local p=P.plan(10,{{id='a',label='A',minutes=6,gold=10,progress=0},{id='b',label='B',minutes=5,gold=9,progress=0},{id='c',label='C',minutes=5,gold=9,progress=0}},'gold'); assert(p.gold==18 and p.minutes==10 and #p.activities==2) end)
test('knowledge search',function() assert(P.learn('npc','123','Test NPC','Friendly')); assert(P.search('test npc')[1].kind=='npc'); assert(#P.search('fg14')>=1) end)
test('widget layout, providers and isolation',function() assert(U.layout({'world','market'})); assert(U.move(1,2)); assert(U.export()=='market,world'); assert(not U.import('world,world')); assert(U.import('world,market')); assert(#U.snapshot()==2); local cancel=assert(H.provider('example',function() return {value=1} end)); local v=H.read('example'); v.value=9; assert(H.read('example').value==1); assert(cancel()); assert(not H.read('example')) end)
test('event notification cooldown',function() local before=alerts; local off=assert(H.notify('sample','TEST_EVENT',function() return 'hello' end,10)); fire('TEST_EVENT'); fire('TEST_EVENT'); assert(alerts==before+1); clock=clock+11; fire('TEST_EVENT'); assert(alerts==before+2); assert(off()) end)
test('bounded automatic callback recovery',function()
    H.performance('normal'); H.recovery(true); local calls=0
    local cancel=assert(H.job('failing',1,function() calls=calls+1; error('failure') end))
    for i=1,3 do clock=clock+1; H.tick(clock) end; assert(calls==3)
    clock=clock+10; H.tick(clock); clock=clock+61; H.tick(clock); assert(calls==4)
    for i=1,2 do clock=clock+1; H.tick(clock) end; assert(calls==6)
    clock=clock+100; H.tick(clock); assert(calls==6); cancel(); H.recovery(false)
end)
test('restricted combat events not registered',function()
    assert(not ns.nextRuntime.subscribe('blocked','COMBAT_LOG_EVENT_UNFILTERED',function() end))
    assert(H.enable('combat')); fire('ENCOUNTER_START',3,'Boss',1,5); clock=clock+1; fire('ENCOUNTER_END',3,'Boss',1,5,1)
    local summary=C.compare(3,1); assert(summary.samples==1 and summary.observedSamples==0 and summary.observedDamagePerRun==nil); H.disable('combat')
end)
test('price chart and compatibility report',function() assert(#M.chart(1).rows==3); assert(A.Roadmap.CheckCompatibility().roadmapVersion==1) end)
print(n..' tests passed')
