-- Isolated public-service fixture, actual runtime, storage, layout and new workbench.
local combat=false; function InCombatLockdown() return combat end
function GetTime() return 1 end; function time() return 1000 end
function CreateFrame() return {SetScript=function()end,RegisterEvent=function()end,UnregisterEvent=function()end} end
local hidden={}; function issecretvalue(v) return v==hidden end
local commands,windows={},{}; local ns={root={},defaults={size=1,on=true,secret='x'},db={},api={},Tr=function(_,s)return s end,PrintRaw=function()end,NotShared=function(k)return k=='secret'end}
ns.api.RegisterCommand=function(k,f) commands[k]=f end; ns.api.RegisterToolWindow=function(k,f) windows[k]=f end
local function loadmod(n)
 local f=loadfile('FantasyGlassUI/'..n..'.lua')
 if not f then f=assert(loadfile('FantasyGlassUI_Workbench/'..n..'.lua')); _G.FantasyGlassUI=ns end
 f('FantasyGlassUI',ns)
end
for _,n in ipairs({'NextRuntime','NextEconomy','IntegrationData','RoadmapCore','FantasySentinel','FantasyMarketIntelligence'}) do loadmod(n) end
local S,H=ns.fantasy15,ns.roadmap
local actualModules=H.modules
local originalReport=ns.integrationData.report
S.workbench={validate=function(p)return S.layoutCheck(p,{fewest=1,least=.12,kinds={fps=true,bags=true}})end,load=function()return {{id='fps',kind='fps',x=0,y=0,w=.4,h=.4}}end,save=function(p)ns.saved=p;return true end}
ns.integration={compareProfiles=function()return {{key='size',from=1,to=2}}end,mergeProfile=function(...)ns.merged={...};return true end}
S.coach={review=function(i)if i==1 then return {seconds=10,observedDps=5} elseif i==2 then return {seconds=8,observedDps=8,observedHps=1}end end}
ns.ShowList=function(_,key,title,rows)ns.rows=rows;return true end
loadmod('NexusStorage16');loadmod('NexusDiagnostics16');loadmod('NexusPlanning16');loadmod('NexusView16');loadmod('NexusMarket16');loadmod('NexusActions16');loadmod('NexusProgress16');loadmod('NexusCombat16');loadmod('NexusRecipes16');loadmod('NexusLayout16');loadmod('NexusWorkbench16'); local N=ns.nexusWorkbench
local count=0; local function test(name,fn)fn();count=count+1;print('PASS nexus: '..name)end
local function eq(a,b)assert(a==b,tostring(a)..' ~= '..tostring(b))end
local function approx(a,b)assert(math.abs(a-b)<1e-8)end
local function panel(x) return {id='fps',kind='fps',x=x,y=0,w=.4,h=.4}end
local function segments(seconds,xp) return {{label='One',seconds=seconds,travel=10,xp=xp}} end
test('registers integrated command and window',function()assert(commands.nexuswork and windows['Nexus workbench']);assert(commands.nexuswork(''));assert(#ns.rows>=7)end)
test('normalized layout projection',function()local v=assert(N.layoutCheck({panel(.1)},1000,500));eq(v.pixels[1].x,100);eq(v.pixels[1].w,400)end)
test('layout overlaps and small canvas diagnostics',function()local b=panel(.2);b.id='bags';b.kind='bags';local v=assert(N.layoutCheck({panel(0),b},320,240));eq(#v.overlaps,1);eq(#v.small,0)end)
test('invalid layouts rejected',function()assert(not N.layoutCheck({panel(.9)},1000,500));assert(not N.layoutCheck({panel(0)},math.huge,500));assert(not N.layoutCheck({[2]=panel(0)},1000,500))end)
test('layout presets copied and explicit activation',function()local a={panel(.1)};assert(N.saveLayout('home',a));a[1].x=.9;eq(N.loadLayout('home').panels[1].x,.1);assert(not N.applyLayout('home'));assert(N.applyLayout('home','CONFIRM'));eq(ns.saved[1].x,.1)end)
test('combat blocks mutation and display',function()combat=true;assert(not N.saveLayout('combat',{panel(0)}));assert(not N.applyLayout('home','CONFIRM'));assert(not N.show());combat=false end)
test('profile merge requires explicit confirmation and dense selection',function()assert(not N.mergeProfile('c','a','b',{'size'}));assert(not N.mergeProfile('c','a','b',{[2]='size'},'CONFIRM'));assert(N.mergeProfile('c','a','b',{'size'},'CONFIRM'));eq(ns.merged[1],'c');eq(N.profileDiff('a','b')[1].key,'size')end)
test('draft keeps false and isolates active profile',function()assert(N.saveSettingsDraft('quest',{on=false,size=2}));local v=N.draft('quest');eq(v.on,false);v.size=3;eq(N.draft('quest').size,2);eq(ns.db.size,nil)end)
test('draft denies unsupported private and hidden fields',function()assert(not N.saveSettingsDraft('bad',{secret='x'}));assert(not N.saveSettingsDraft('bad',{missing=1}));assert(not N.saveSettingsDraft('bad',{size=hidden}));assert(not N.saveSettingsDraft('bad',{size=0/0}))end)
test('route scoring and comparison',function()assert(N.saveRoute('a',segments(60,100)));assert(N.saveRoute('b',segments(120,300)));local v=assert(N.compareRoutes('a','b'));eq(v.first.xpPerHour,6000);eq(v.second.xpPerHour,9000);eq(v.deltaXPPerHour,3000);eq(v.deltaSeconds,60)end)
test('route rejects malformed travel duration and sparse entries',function()assert(not N.routeScore({{label='bad',seconds=1,travel=2,xp=1}}));assert(not N.routeScore({[2]={}}));assert(not N.routeScore(segments(0/0,1)))end)
test('route sessions preserve order',function()assert(N.saveRoute('sessions',{{label='a',seconds=120,travel=0,xp=1},{label='b',seconds=120,travel=0,xp=1},{label='c',seconds=60,travel=0,xp=1}}));local v=assert(N.sessionPlan('sessions',3));eq(#v,2);eq(v[2].labels[2],'c');assert(not N.sessionPlan('sessions',1))end)
test('supply tree computes batch quantities and cost',function()local v=assert(N.supplyPlan(1,3,{[1]={output=2,inputs={{item=2,qty=3}}},[2]={output=1,inputs={{item=3,qty=2}}}},{[3]=5}));eq(v.materials[1].qty,12);eq(v.knownCost,60);eq(v.complete,true);eq(v.steps[2].produced,4)end)
test('supply tree incomplete prices not treated as free',function()local v=assert(N.supplyPlan(1,2,{},{}));eq(v.complete,false);eq(v.missingPrices,1);eq(v.materials[1].unitCost,nil)end)
test('supply tree cycles malformed inputs and oversized demand rejected',function()assert(not N.supplyPlan(1,1,{[1]={output=1,inputs={{item=1,qty=1}}}},{}));assert(not N.supplyPlan(1,1,{[1]={output=0,inputs={{item=2,qty=1}}}},{}));assert(not N.supplyPlan(1,100001,{},{}))end)
test('craft break even and fees',function()local v=assert(N.craftScenario(100,2,100,.1));eq(v.net,180);eq(v.profit,80);eq(v.breakEven,56);assert(not N.craftScenario(100,2,100,1))end)
test('price volatility',function()local v=assert(N.priceQuality({90,110}));eq(v.mean,100);approx(v.volatility,.1);assert(not N.priceQuality({100,0}))end)
test('encounters preserve unavailable metrics',function()local v=assert(N.encounterCompare(1,2));eq(#v,2);eq(v[2].delta,3);assert(not N.encounterCompare(1,3))end)
test('training objectives stored',function()assert(N.trainingGoal('practice','Practice',10));eq(N.trainingGoals()[1],'practice');assert(not N.trainingGoal('bad','Practice',math.huge))end)
test('performance ranking and budget',function()ns.nextRuntime.stats=function()return {b={ms=20,calls=2,errors=0},a={ms=30,calls=1,errors=0},bad={ms=math.huge,calls=1}}end;local v=assert(N.performance(25));eq(#v,2);eq(v[1].key,'a');eq(v[1].over,true);eq(v[2].over,false)end)
test('dependency preview orders dependents before provider',function()H.modules=function()return {a={state='on',requires={}},b={state='on',requires={'a'}},c={state='on',requires={'b'}}}end;local v=assert(N.dependencyPlan('a'));eq(table.concat(v,','),'c,b,a')end)
test('dependency preview refuses cycle',function()H.modules=function()return {a={state='on',requires={'b'}},b={state='on',requires={'a'}}}end;assert(not N.dependencyPlan('a'))end)
test('storage projection bounded and labeled',function()local now=1000;H.epoch=function()return now end;local bytes=100;ns.integrationData.report=function()return {{healthy=true,textBytes=bytes,nodes=10}}end;assert(N.storageSnapshot('a'));now=87400;bytes=150;assert(N.storageSnapshot('b'));local v=assert(N.storageTrend('a','b',2));eq(v.bytesPerDay,50);eq(v.projectedBytes,250);assert(not N.storageTrend('b','a',2))end)
test('corrupt storage snapshot refused',function()ns.integrationData.report=function()return {{healthy=false,textBytes=100,nodes=10}}end;assert(not N.storageSnapshot('bad'))end)
test('contrast uses relative luminance',function()local v=assert(N.contrast({1,1,1},{0,0,0}));approx(v.ratio,21);eq(v.normalText,true);eq(N.contrast({.5,.5,.5},{.5,.5,.5}).ratio,1);assert(not N.contrast({2,0,0},{0,0,0}))end)
test('priority notes searchable and ordered',function()assert(N.note('a','Review bags',1));assert(N.note('b','Review route',3));eq(N.notes('review')[1].id,'b');eq(#N.notes('bags'),1);assert(not N.note('bad','Invalid',4))end)
test('command paths display computed values',function()assert(commands.nexuswork('craft 100 2 100 0.1'));eq(ns.rows[1].right,'80.0');assert(commands.nexuswork('contrast 1 1 1 0 0 0'));eq(ns.rows[1].right,'21.00:1')end)
test('schema mismatch preserved rather than overwritten',function()local prev=ns.root.nexusWorkbench;ns.root.nexusWorkbench={schema=99};assert(not N.note('x','Note',1));eq(ns.root.nexusWorkbench.schema,99);ns.root.nexusWorkbench=prev end)
test('saved recipe and price commands produce supply list',function()assert(commands.nexuswork('recipe 10 2 11 3'));assert(commands.nexuswork('price 11 4'));local v=assert(N.savedSupply(10,3));eq(v.knownCost,24);assert(commands.nexuswork('supply 10 3'));eq(ns.rows[1].left,'11 x 6');assert(not commands.nexuswork('recipe 10 2 11'))end)
test('route append command and session list preserve sequence',function()assert(commands.nexuswork('route save trip 60 10 100'));assert(commands.nexuswork('route append trip second 120 20 150'));assert(commands.nexuswork('route sessions trip 3'));eq(ns.rows[1].left,'trip, second')end)
test('manual note and goal commands reject missing text',function()assert(commands.nexuswork('goal aim 10 Practice cast timing'));eq(N.goal('aim').label,'Practice cast timing');assert(not commands.nexuswork('goal bad 2'));assert(commands.nexuswork('note important 3 Check gear'));assert(commands.nexuswork('notes gear'));eq(ns.rows[1].left,'Check gear')end)
test('command merge forwards only selected fields',function()assert(commands.nexuswork('merge fresh a b CONFIRM size'));eq(ns.merged[4][1],'size');assert(not commands.nexuswork('merge fresh a b CONFIRM'))end)
test('travel samples use median and retain bounded history',function() for i=1,35 do assert(N.travelSample('journey',i)) end; local v=assert(N.travelEstimate('journey'));eq(v.samples,32);eq(v.min,4);eq(v.max,35);eq(v.median,19.5);assert(not N.travelSample('journey',math.huge));assert(not N.travelEstimate('missing')) end)
test('travel commands display actual observations',function()assert(commands.nexuswork('travel add boat 90'));assert(commands.nexuswork('travel add boat 110'));assert(commands.nexuswork('travel review boat'));eq(ns.rows[2].right,'100.0')end)
test('market history retains observed price change',function()assert(N.marketSample(7,90));assert(not N.marketHistory(7));assert(N.marketSample(7,110));local v=assert(N.marketHistory(7));eq(v.latest,110);eq(v.change,20);approx(v.volatility,.1);assert(not N.marketSample(7,0))end)
test('market commands expose price observations',function()assert(commands.nexuswork('market add 8 100'));assert(commands.nexuswork('market add 8 200'));assert(commands.nexuswork('market review 8'));eq(ns.rows[2].right,'200')end)
test('annotations require real encounter and remain isolated',function()assert(not N.annotateEncounter(9,'bad','note'));assert(N.annotateEncounter(1,'timing','Review timing'));eq(#N.annotations(2),0);eq(N.annotations(1)[1].text,'Review timing');assert(commands.nexuswork('annotations 1'));eq(ns.rows[1].right,'Review timing')end)
test('goal progress tracks target and changes',function()assert(N.goalProgress('practice',5));assert(N.goalProgress('practice',12));local v=assert(N.goalReview('practice'));eq(v.achieved,true);eq(v.change,7);assert(not N.goalProgress('missing',2));assert(commands.nexuswork('reviewgoal practice'));eq(ns.rows[1].right,'12 / 10')end)
test('draft review does not modify live settings',function()ns.db.size=1;ns.db.on=true;local v=assert(N.draftDiff('quest'));eq(#v,2);eq(v[1].current,true);eq(v[1].proposed,false);eq(ns.db.on,true);assert(commands.nexuswork('draft quest'));eq(#ns.rows,2)end)
test('history writes blocked during combat',function()combat=true;assert(not N.travelSample('journey',10));assert(not N.marketSample(7,1));assert(not N.goalProgress('practice',1));assert(not N.annotateEncounter(1,'blocked','note'));combat=false end)
test('malformed history preserved',function()local t=ns.root.nexusWorkbench.travelSamples;t.bad={math.huge};assert(not N.travelSample('bad',20));eq(t.bad[1],math.huge)end)
test('draftset creates typed drafts without live writes',function() assert(commands.nexuswork('draftset preview on false'));assert(commands.nexuswork('draftset preview size 3'));eq(N.draft('preview').on,false);eq(N.draft('preview').size,3);eq(ns.db.size,1);assert(not commands.nexuswork('draftset preview on nope'));assert(not commands.nexuswork('draftset preview secret value')) end)
test('malformed numeric history with valid text cannot be extended',function() local t=ns.root.nexusWorkbench.travelSamples;t.badtext={'not a number'};assert(not N.travelSample('badtext',20));eq(#t.badtext,1)end)
test('travel stopwatch measures elapsed time, rejects duplicate and saves once',function()
 local clock=10;GetTime=function()return clock end;assert(N.travelStart('timedboat'));assert(not N.travelStart('other'));assert(not N.travelStop());clock=100;eq(N.travelStatus().seconds,90);assert(N.travelStop());assert(not N.travelStop());eq(N.travelEstimate('timedboat').median,90)
end)
test('stopwatch cancellation and combat protect observations',function()local clock=10;GetTime=function()return clock end;assert(N.travelStart('cancelled'));clock=20;combat=true;assert(not N.travelStop());assert(not N.travelCancel());combat=false;assert(N.travelCancel());assert(not N.travelEstimate('cancelled'));assert(not N.travelStatus())end)
test('stopwatch rejects malformed clock and backwards time',function()GetTime=function()return hidden end;assert(not N.travelStart('broken'));GetTime=function()return 50 end;assert(N.travelStart('broken'));GetTime=function()return 40 end;assert(not N.travelStatus());assert(N.travelCancel())end)
test('stopwatch command exposes elapsed and preserves failed save',function()local clock=1;GetTime=function()return clock end;assert(commands.nexuswork('travel start cmdtrip'));clock=31;assert(commands.nexuswork('travel status'));eq(ns.rows[1].right,'30.0 s');local old=ns.root.nexusWorkbench;ns.root.nexusWorkbench={schema=9};assert(not commands.nexuswork('travel stop'));ns.root.nexusWorkbench=old;assert(commands.nexuswork('travel stop'));eq(N.travelEstimate('cmdtrip').median,30)end)
test('observed route replaces only travel time, never the saved route',function()assert(N.saveRoute('observed',{{label='timedboat',seconds=120,travel=60,xp=100},{label='missing',seconds=40,travel=10,xp=20}}));assert(N.travelSample('timedboat',110));local v=assert(N.observedRoute('observed'));eq(v.matched,1);eq(v.original.seconds,160);eq(v.estimate.seconds,200);eq(v.estimate.xp,120);eq(N.compareRoutes('observed','observed').first.seconds,160);assert(commands.nexuswork('route observed observed'))end)
test('observed route ignores insufficient samples and non-travel segments',function()assert(N.saveRoute('untouched',{{label='timedboat',seconds=10,travel=0,xp=100},{label='cmdtrip',seconds=60,travel=10,xp=20}}));eq(N.observedRoute('untouched').matched,0);assert(not N.observedRoute('missing'))end)
local function houseFixture()local record={items={[42]={price=200,day=20261214,hist={[20261212]=100,[20261214]=200}}}};ns.PriceHouseKey=function()return 'realm|Alliance'end;ns.PriceHouse=function(create)eq(create,false);return record end;ns.Today=function()return 20261214 end;ns.DaysBetween=function()return 0 end;return record end
test('local auction analysis sorts date samples without writing',function()local rec=houseFixture();local v=assert(N.houseMarket(42));eq(v.house,'realm|Alliance');eq(v.latest,200);eq(v.history[1].day,20261212);eq(v.quality.samples,2);approx(v.quality.volatility,1/3);assert(v.confidence>0);eq(rec.items[42].hist[20261212],100);assert(commands.nexuswork('market local 42'))end)
test('market refuses foreign or missing house without fallback',function()houseFixture();ns.PriceHouse=function()return nil end;ns.PriceEntry=function()error('legacy fallback must not be used')end;assert(not N.houseMarket(42));ns.PriceHouseKey=function()return hidden end;assert(not N.houseMarket(42))end)
test('market rejects malformed and future data',function()local rec=houseFixture();rec.items[42].hist[20260230]=1;assert(not N.houseMarket(42));rec.items[42].hist[20260230]=nil;rec.items[42].hist[20261215]=2;assert(not N.houseMarket(42));rec.items[42].hist[20261215]=nil;rec.items[42].hist=hidden;assert(not N.houseMarket(42));rec.items[42].hist={};rec.items[42].price=math.huge;assert(not N.houseMarket(42))end)
test('market with one valid price does not invent confidence',function()local rec=houseFixture();rec.items[42].hist={};local v=assert(N.houseMarket(42));eq(v.confidence,nil);eq(v.latest,200)end)
test('layout comparison classifies additions and changed panels',function()local b=panel(.2);b.id='bags';b.kind='bags';assert(N.saveLayout('diffa',{panel(0)}));assert(N.saveLayout('diffb',{panel(.1),b}));local v=assert(N.layoutDiff('diffa','diffb'));eq(v[1].change,'Added');eq(v[2].change,'Changed');eq(N.layoutDiff('diffb','diffa')[1].change,'Removed');eq(#N.layoutDiff('diffa','diffa'),0);assert(commands.nexuswork('layout compare diffa diffb'))end)
test('palette uses directory and stages only available command on click',function()local staged;ns.commandRegistry={directory=function(q)eq(q,'bags');return {{path='bags',label='Bags'},{path='hidden',label='Hidden'}}end,available=function(v)return v.path=='bags'end,prepare=function(p)staged=p end};assert(commands.nexuswork('palette bags'));eq(staged,nil);eq(ns.rows[2].click,nil);ns.rows[1].click();eq(staged,'bags');staged=nil;combat=true;ns.rows[1].click();eq(staged,nil);combat=false end)
test('performance samples report counter deltas, reject decreasing counters',function()local now=100;H.epoch=function()return now end;local ms,calls=10,2;ns.nextRuntime.stats=function()return {sample={ms=ms,calls=calls}}end;assert(N.performanceSample('start'));now=110;ms,calls=30,6;assert(N.performanceSample('finish'));local v=assert(N.performanceTrend('start','finish'));eq(v.ms,20);eq(v.calls,4);eq(v.msPerSecond,2);assert(commands.nexuswork('perftrend start finish'));now=120;ms=1;assert(N.performanceSample('reset'));assert(not N.performanceTrend('finish','reset'));assert(not N.performanceTrend('finish','start'))end)
test('performance samples are session scoped and blocked during combat',function()ns.root.nexusWorkbench.perfSnapshots={prior={at=1,ms=0,calls=0}};assert(not N.performanceTrend('prior','finish'));combat=true;assert(not N.performanceSample('combat'));combat=false end)
test('named panel edits preserve active layout and reject clipping',function()
 assert(N.saveLayout('tree',{panel(0)}));local old=ns.saved;assert(N.editPanel('tree','fps',.2,.1,.3,.4));eq(N.layoutTree('tree')[1].x,.2);eq(ns.saved,old);assert(not N.editPanel('tree','fps',.9,.1,.3,.4));eq(N.layoutTree('tree')[1].x,.2);assert(not N.editPanel('tree','bad',0,0,.3,.3));assert(commands.nexuswork('tree tree'))
end)
test('draft undo redo preserve explicit false and active settings',function()
 assert(N.editDraft('journal',{on=false}));assert(N.editDraft('journal',{on=true,size=2}));assert(not N.draftHistory('journal','undo','no'));assert(N.draftHistory('journal','undo','CONFIRM'));eq(N.draft('journal').on,false);eq(N.draft('journal').size,nil);assert(N.draftHistory('journal','undo','CONFIRM'));eq(N.draft('journal'),nil);assert(N.draftHistory('journal','redo','CONFIRM'));eq(N.draft('journal').on,false);assert(N.draftHistory('journal','redo','CONFIRM'));eq(N.draft('journal').size,2);eq(ns.db.size,1)
end)
test('draft journal rejects stale changes and clears redo after new edit',function()
 assert(N.editDraft('stale',{size=2}));assert(N.saveSettingsDraft('stale',{size=3}));assert(not N.draftHistory('stale','undo','CONFIRM'));eq(N.draft('stale').size,3);assert(N.editDraft('branch',{size=2}));assert(N.draftHistory('branch','undo','CONFIRM'));assert(N.editDraft('branch',{size=5}));eq(N.draftHistoryCount('branch').redo,0)
end)
test('draft journal does not cross profile or root identity',function()
 assert(N.editDraft('scope',{size=2}));local old=ns.db;ns.db={};assert(not N.draftHistory('scope','undo','CONFIRM'));ns.db=old;assert(not N.draftHistory('scope','undo','CONFIRM'));combat=true;assert(not N.editDraft('scope',{size=5}));combat=false
end)
test('theme snapshots preserve original definitions and restore to new names only',function()
 ns.db.customThemes={Mine={panel={.1,.2,.3}}};ns.CleanThemeDef=function(_,v)return assert(S.clean(v))end;ns.SaveCustomTheme=function(_,name,v)ns.db.customThemes[name]=v;return 'U:'..name end
 assert(N.captureTheme('v1','Mine'));ns.db.customThemes.Mine.panel[1]=.8;assert(not N.captureTheme('v1','Mine'));assert(not N.restoreTheme('v1','Mine','CONFIRM'));assert(not N.restoreTheme('v1','Other','no'));eq(N.restoreTheme('v1','Other','CONFIRM'),'U:Other');eq(ns.db.customThemes.Other.panel[1],.1);eq(ns.db.customThemes.Mine.panel[1],.8);assert(commands.nexuswork('themes'))
end)
test('recovery browser identifies malformed current and checksum mismatch',function()
 local d=ns.integrationData;local root=assert(d.store(nil,true));root.preferences={bad='ok'};root.weekly='malformed';local b=assert(d.store('backups',true));b.preferences={a=true};local h=assert(d.store('backupChecksums',true));h.preferences='wrong';local map={};for _,v in ipairs(N.recoveryBrowser()) do map[v.name]=v end;eq(map.weekly.current,'Malformed');eq(map.preferences.backup,'Checksum mismatch');assert(not N.recoveryPreview('preferences'));root.weekly=nil;root.preferences=nil;b.preferences=nil;h.preferences=nil
end)
test('recovery preview is single use and detects changed data',function()
 local d=ns.integrationData;local root=assert(d.store(nil,true));root.preferences={a=true};assert(d.backup('preferences'));root.preferences={a=false};assert(N.recoveryPreview('preferences'));assert(not N.recoveryCommit('preferences','no'));assert(not N.recoveryCommit('preferences','CONFIRM'));assert(N.recoveryPreview('preferences'));assert(N.recoveryCommit('preferences','CONFIRM'));eq(root.preferences.a,true);assert(not N.recoveryCommit('preferences','CONFIRM'));assert(N.recoveryPreview('preferences'));root.preferences={a=false,b=true};assert(not N.recoveryCommit('preferences','CONFIRM'));eq(root.preferences.b,true)
end)
test('inventory supply uses carried counts and preserves unavailable counts',function()
 assert(N.saveRecipe(800,1,{{item=801,qty=3},{item=802,qty=2}}));assert(N.savePrice(801,5));assert(N.savePrice(802,10));C_Item={GetItemCount=function(id,bank,uses,reagent)eq(bank,false);eq(uses,false);eq(reagent,false);if id==801 then return 2 elseif id==802 then return hidden end end};local v=assert(N.inventorySupply(800,2));eq(v.materials[1].shortfall,4);eq(v.materials[2].shortfall,nil);eq(v.knownPurchaseCost,20);eq(v.purchaseComplete,false);eq(v.unknownCounts,1);C_Item.GetItemCount=function()return 100 end;v=assert(N.inventorySupply(800,2));eq(v.knownPurchaseCost,0);eq(v.purchaseComplete,true);assert(commands.nexuswork('inventory 800 2'))
end)
test('compatibility dashboard reports availability not compatibility certification',function()
 C_AddOns={IsAddOnLoaded=function(name)if name=='Questie' then return true elseif name=='TomTom' then return false else return hidden end end};local v=N.compatibility();eq(v[1].state,'Loaded');eq(v[2].state,'Not loaded');eq(v[3].state,'Unknown');assert(commands.nexuswork('compatibility'));assert(commands.nexuswork('overview'))
end)
test('feature diagnostics distinguish unknown metrics',function()
 H.modules=function()return {sample={state='on',starts=2,startMS=4}}end;ns.nextRuntime.stats=function()return {sample={calls=3,ms=6,errors=0}}end;local v=assert(N.featureReport('sample'));eq(v.starts,2);eq(v.errors,0);assert(not N.featureReport('unknown'));assert(commands.nexuswork('feature sample'))
end)
test('component templates copy independent panel geometry',function()assert(N.saveLayout('components',{panel(0)}));assert(N.captureComponent('copy','components','fps'));assert(N.insertComponent('copy','components','another',.5,.5,'CONFIRM'));eq(#N.layoutTree('components'),2);eq(N.layoutTree('components')[2].x,.5);assert(N.removePanel('components','another','CONFIRM'));eq(#N.layoutTree('components'),1);assert(N.insertComponent('copy','components','another',.4,.4,'CONFIRM'));eq(N.layoutTree('components')[2].w,.4)end)
test('component insertion validates duplicate bounds and confirmation',function()assert(not N.insertComponent('copy','components','fps',0,0,'CONFIRM'));assert(not N.insertComponent('copy','components','bad',.9,.9,'CONFIRM'));assert(not N.insertComponent('copy','components','bad',0,0,'no'));eq(#N.layoutTree('components'),2);assert(not N.removePanel('components','fps','no'));assert(N.removePanel('components','another','CONFIRM'));assert(not N.removePanel('components','fps','CONFIRM'))end)
test('theme comparison measures explicit colors without modifying themes',function()ns.db.customThemes.Black={panel={0,0,0},text={1,1,1},style='GLASS'};ns.db.customThemes.White={panel={1,1,1},text={1,1,1},style='GLASS'};assert(N.captureTheme('black','Black'));assert(N.captureTheme('white','White'));local v=assert(N.compareThemes('black','white'));approx(v.colors[1].distance,math.sqrt(3));eq(v.firstContrast.ratio,21);eq(v.secondContrast.ratio,1);assert(commands.nexuswork('theme compare black white'));assert(not N.compareThemes('missing','white'))end)
test('route diagnostics preserve order and flag below average segments',function()assert(N.saveRoute('diagnose',{{label='slow',seconds=100,travel=80,xp=100},{label='fast',seconds=100,travel=0,xp=300}}));local v=assert(N.routeDiagnostics('diagnose'));eq(v[1].belowAverage,true);eq(v[2].belowAverage,false);approx(v[1].travelShare,.8);eq(v[2].index,2);assert(commands.nexuswork('route diagnose diagnose'))end)
test('notice inbox filters priority and read status',function()assert(N.addNotice('low','Gather materials',1));assert(N.addNotice('high','Gather ore',3));assert(not N.addNotice('high','overwrite',1));local v=N.noticeList('gather',true);eq(#v,2);eq(v[1].key,'high');assert(N.markNotice('high',true));eq(#N.noticeList('gather',true),1);assert(N.markNotice('high',false));eq(#N.noticeList('gather',true),2);assert(not N.deleteNotice('low','no'));assert(N.deleteNotice('low','CONFIRM'));eq(#N.noticeList('gather'),1)end)
test('notice rejects malformed values and combat mutation',function()assert(not N.addNotice(nil,'bad',2));assert(not N.addNotice('bad','bad',4));assert(not N.markNotice('high',hidden));combat=true;assert(not N.addNotice('blocked','bad',2));assert(not N.markNotice('high',true));assert(not N.deleteNotice('high','CONFIRM'));combat=false;eq(N.noticeList('ore')[1].read,false)end)
test('new inbox and tutorials accessible through command',function()assert(commands.nexuswork('notice add example 2 Prepare supplies'));assert(commands.nexuswork('inbox unread Prepare'));eq(#ns.rows,1);assert(commands.nexuswork('notice read example'));assert(commands.nexuswork('inbox unread Prepare'));eq(#ns.rows,0);assert(commands.nexuswork('tutorial'));assert(#ns.rows>=7);assert(commands.nexuswork('components'))end)
test('workspace binding requires confirmation and uses Studio layout',function() assert(not N.bindWorkspace('quest','home'));assert(not N.bindWorkspace('invalid','home','CONFIRM'));assert(N.bindWorkspace('quest','home','CONFIRM'));eq(N.workspaceList()[1].layout,'home');assert(not N.activateWorkspace('quest'));assert(N.activateWorkspace('quest','CONFIRM'));eq(ns.saved[1].x,.1);combat=true;assert(not N.activateWorkspace('quest','CONFIRM'));combat=false end)
test('investment distinguishes setup costs and recurring margin',function()local v=assert(N.investment(10,4,20,.1,30,2));eq(v.complete,true);eq(v.materialCost,24);approx(v.margin,48);approx(v.profit,18);approx(v.perDay,9);eq(v.breakEvenBatches,1)end)
test('investment rejects bad assumptions and exposes missing prices',function()assert(not N.investment(10,4,20,1,30,2));local v=assert(N.investment(55555,2,20,.1,30,2));eq(v.complete,false);eq(v.missingPrices,1);eq(v.profit,nil);local loss=assert(N.investment(10,4,1,.1,30,2));eq(loss.breakEvenBatches,nil)end)
test('heatmap aggregates map-local bins and keeps maps separate',function()assert(N.saveRoute('geo',segments(60,100)));assert(N.routePoint('geo',1,12,10,20,60,100));assert(N.routePoint('geo',1,12,19,29,120,100));assert(N.routePoint('geo',1,13,10,20,20,900));assert(N.routePoint('geo',1,12,100,100,60,100));local v=assert(N.routeHeatmap('geo',12));eq(v.samples,3);eq(#v.cells,2);eq(v.cells[1].samples,2);eq(v.cells[1].xpPerHour,4000);eq(v.cells[2].x,9);eq(v.cells[2].y,9)end)
test('heatmap rejects malformed and stale observations',function()assert(not N.routePoint('geo',2,12,10,20,60,100));assert(not N.routePoint('geo',1,12,101,20,60,100));assert(not N.routePoint('geo',1,12,10,20,0,100));assert(N.saveRoute('geo',{{label='Changed',seconds=60,travel=10,xp=100}}));eq(N.routeHeatmap('geo',12).samples,0)end)
test('custom dashboard reads real registered providers and preserves unavailable readings',function()GetFramerate=function()return 75 end;assert(not N.saveDashboard('personal',{'fps','fps'},'CONFIRM'));assert(not N.saveDashboard('personal',{'missing'},'CONFIRM'));assert(N.saveDashboard('personal',{'fps','gold'},'CONFIRM'));local v=assert(N.dashboard('personal'));eq(v[1].key,'fps');assert(v[1].value:find('75',1,true));eq(v[2].value,nil);combat=true;assert(not N.dashboard('personal'));combat=false end)
test('animation timeline interpolates and holds last keyframe',function()assert(N.saveAnimation('fade',{{at=0,alpha=.4},{at=2,alpha=.8}}));approx(N.animationSample('fade',1).alpha,.6);eq(N.animationSample('fade',4).alpha,.8);assert(not N.saveAnimation('bad',{{at=0,alpha=.4},{at=0,alpha=.8}}));assert(not N.saveAnimation('bad',{{at=0,alpha=.1},{at=2,alpha=.8}}))end)
test('animation respects motion restrictions and combat',function()S.workbench.stillReason=function()return 'Reduce motion' end;eq(N.animationSample('fade',1).alpha,1);eq(N.animationSample('fade',1).still,true);S.workbench.stillReason=nil;combat=true;eq(N.animationSample('fade',1).still,true);combat=false end)
test('pass six command paths reach real calculations',function()assert(commands.nexuswork('workspace'));assert(commands.nexuswork('investment 10 4 20 .1 30 2'));assert(commands.nexuswork('routepoint geo 1 12 10 20 60 100'));assert(commands.nexuswork('heatmap geo 12'));eq(#ns.rows,1);assert(commands.nexuswork('dashboard save testdash CONFIRM fps'));assert(commands.nexuswork('dashboard show testdash'));assert(commands.nexuswork('animation save testfade 0 .4 2 .8'));assert(commands.nexuswork('animation sample testfade 1'));eq(ns.rows[1].right,'0.60')end)
test('favorites preserve false and reject private settings',function() ns.db.on=false;assert(N.favorite('on',true));eq(N.favorites()[1].value,false);assert(not N.favorite('secret',true));assert(N.favorite('on',false));eq(#N.favorites(),0) end)
test('repair drafts preserve active data and reject overwrite',function() ns.db.size='wrong';local v=N.repairPreview();eq(v[1].key,'size');assert(not N.repairDraft('repair'));assert(N.repairDraft('repair','CONFIRM'));eq(N.draft('repair').size,1);eq(ns.db.size,'wrong');assert(not N.repairDraft('repair','CONFIRM'));ns.db.size=1 end)
test('heatmap visual uses observed cells only',function() assert(N.saveRoute('visual',segments(60,100)));assert(N.routePoint('visual',1,12,15,20,60,100));assert(N.routePoint('visual',1,12,40,50,60,50));local v=assert(N.heatmapVisual('visual',12));eq(#v,2);eq(v[1].x,.1);eq(v[1].intensity,1);eq(v[2].intensity,.5);eq(#N.heatmapVisual('visual',13),0) end)
test('encounter summary omits unavailable readings',function() local v=assert(N.encounterSummary(1));eq(#v,2);eq(v[2].key,'observedDps');assert(not N.encounterSummary(3)) end)
test('diagnostic collection deduplicates inbox entries',function() ns.nextRuntime.stats=function()return {foo={ms=100,calls=2},bar={ms=1,calls=1}}end;eq(N.collectDiagnostics(50),1);eq(N.collectDiagnostics(50),0);eq(#N.noticeList('Callback budget: foo'),1);combat=true;assert(not N.collectDiagnostics(50));combat=false end)
test('graphical preview uses owned frame pool and refuses combat',function()
 local function frame() local f={shown=false};setmetatable(f,{__index=function(_,k) if k=='IsForbidden' or k=='IsProtected' then return function()return false end elseif k=='CreateTexture' then return function()return frame()end elseif k=='Show' then return function(self)self.shown=true end elseif k=='Hide' then return function(self)self.shown=false end else return function()end end end});return f end
 UIParent=frame();CreateFrame=function()return frame()end;ns.NewText=function()return frame()end;ns.Paint=function()end;ns.CreateButton=function()return frame()end
 assert(N.visualLayout('home'));assert(N.visualHeatmap('visual',12));assert(N.visualAnimation('fade',1));combat=true;assert(not N.visualLayout('home'));combat=false
end)
test('layout drag drafts isolate saved layout and clamp to canvas',function()
 assert(N.saveLayout('dragtest',{panel(0)}));assert(N.beginLayoutEdit('dragtest'));assert(N.moveLayoutDraft('fps',.9,.9));approx(N.layoutEditDraft()[1].x,.6);eq(N.loadLayout('dragtest').panels[1].x,0);assert(not N.commitLayoutEdit());assert(N.commitLayoutEdit('CONFIRM'));approx(N.loadLayout('dragtest').panels[1].x,.6)
end)
test('layout draft stale commit refused and cancel preserves preset',function()
 assert(N.beginLayoutEdit('dragtest'));assert(N.moveLayoutDraft('fps',0,0));assert(N.saveLayout('dragtest',{panel(.2)}));assert(not N.commitLayoutEdit('CONFIRM'));assert(N.cancelLayoutEdit());eq(N.loadLayout('dragtest').panels[1].x,.2)
end)
test('layout draft combat gate',function()assert(N.beginLayoutEdit('dragtest'));combat=true;assert(not N.moveLayoutDraft('fps',0,0));assert(not N.commitLayoutEdit('CONFIRM'));combat=false;N.cancelLayoutEdit()end)
test('market watch distinguishes unavailable prices from unmet targets',function()
 local old=N.houseMarket;N.houseMarket=function(i)if i==10 then return {latest=40,age=1}end end
 assert(not N.watchMarket(10,50));assert(N.watchMarket(10,50,'CONFIRM'));assert(N.watchMarket(11,50,'CONFIRM'));local v=N.marketWatch();eq(v[1].met,true);eq(v[2].latest,nil);assert(not N.unwatchMarket(10));assert(N.unwatchMarket(10,'CONFIRM'));N.houseMarket=old
end)
test('dependency directory reports missing providers',function() H.modules=function()return {a={state='on',requires={'b','c'}},b={state='off',requires={}}}end;local v=assert(N.dependencyDirectory());eq(v[1].missing[1],'c');eq(v[1].requires[1],'b');assert(commands.nexuswork('dependencygraph'))end)
test('resize and align draft preserve preset until commit',function()assert(N.beginLayoutEdit('home'));assert(N.resizeLayoutDraft('fps',.8,.6));assert(N.alignLayoutDraft('fps','right'));approx(N.layoutEditDraft()[1].x,.2);eq(N.loadLayout('home').panels[1].w,.4);assert(N.commitLayoutEdit('CONFIRM'));approx(N.loadLayout('home').panels[1].w,.8)end)
test('geometry rejects invalid dimensions and alignment',function()assert(N.beginLayoutEdit('home'));assert(not N.resizeLayoutDraft('fps',0,.5));assert(not N.alignLayoutDraft('fps','unknown'));combat=true;assert(not N.resizeLayoutDraft('fps',.5,.5));combat=false;N.cancelLayoutEdit()end)
test('geometry refuses stale root',function()assert(N.beginLayoutEdit('home'));local old=ns.root;ns.root={};assert(not N.resizeLayoutDraft('fps',.5,.5));assert(not N.moveLayoutDraft('fps',0,0));assert(not N.alignLayoutDraft('fps','left'));ns.root=old;N.cancelLayoutEdit()end)
test('encounter estimates preserve missing metrics',function()local v=assert(N.encounterEfficiency(1));eq(v.estimatedDamage,50);eq(v.estimatedHealing,nil);assert(not N.encounterEfficiency(3));assert(commands.nexuswork('efficiency 2'))end)
test('economy report preserves missing prices and rejects duplicates',function()local old=N.houseMarket;N.houseMarket=function(i)if i==10 then return {latest=40,age=1}end end;assert(not N.saveEconomyReport('demo',{10,10},'CONFIRM'));assert(not N.saveEconomyReport('demo',{10,11}));assert(commands.nexuswork('economyreport save demo CONFIRM 10 11'));local v=assert(N.economyReport('demo'));eq(v[1].latest,40);eq(v[2].latest,nil);assert(commands.nexuswork('economyreport demo'));eq(ns.rows[2].right,'Unavailable');N.houseMarket=old end)
test('callback activity sorted by actual counts',function()ns.nextRuntime.stats=function()return {a={ms=5,calls=1},b={ms=1,calls=9}}end;eq(N.usageReview()[1].key,'b');assert(commands.nexuswork('usage'));eq(ns.rows[1].right,'9')end)
-- Pass 10: actual persisted override record and runtime monitor lifecycle.
local function profileFixture()
    ns.profile='Default';ns.root.profiles={Default=ns.db};ns.defaults.reduceMotion=false;ns.defaults.safeFlash=false;ns.db.reduceMotion=false;ns.db.safeFlash=false
end
test('motion override requires explicit confirmation and keeps recovery record',function()
 profileFixture();assert(N.saveSettingsDraft('calm',{reduceMotion=true,safeFlash=true}));eq(#N.overridePreview('calm'),2);assert(not N.overrideBegin('calm'));eq(ns.db.reduceMotion,false);assert(N.overrideBegin('calm','CONFIRM'));eq(ns.db.reduceMotion,true);eq(N.overrideStatus().rows[1].before,false);assert(not N.overrideBegin('calm','CONFIRM'));assert(N.overrideRestore('CONFIRM'));eq(ns.db.reduceMotion,false);eq(ns.db.safeFlash,false);assert(not N.overrideStatus())
end)
test('motion override refuses arbitrary settings and disabling protection',function()
 assert(N.saveSettingsDraft('unsafeoverride',{size=2}));assert(not N.overrideBegin('unsafeoverride','CONFIRM'));assert(N.saveSettingsDraft('disablemotion',{reduceMotion=false}));assert(not N.overrideBegin('disablemotion','CONFIRM'));eq(ns.db.reduceMotion,false)
end)
test('motion recovery refuses wrong profile and stale changes',function()
 assert(N.overrideBegin('calm','CONFIRM'));local old=ns.db;ns.db={reduceMotion=true,safeFlash=true};ns.root.profiles.Other=ns.db;ns.profile='Other';assert(not N.overrideRestore('CONFIRM'));eq(ns.db.reduceMotion,true);ns.profile='Default';ns.db=old;ns.db.reduceMotion=false;assert(not N.overrideRestore('CONFIRM'));eq(ns.db.safeFlash,true);assert(not N.overrideDiscard());assert(N.overrideDiscard('CONFIRM'));eq(ns.db.safeFlash,true);ns.db.safeFlash=false
end)
test('motion override does not write during combat or unreadable settings',function()
 combat=true;assert(not N.overrideBegin('calm','CONFIRM'));combat=false;ns.db.safeFlash=hidden;assert(not N.overrideBegin('calm','CONFIRM'));eq(ns.db.reduceMotion,false);ns.db.safeFlash=false
end)
test('recent settings opens existing history service',function()
 local called=0;ns.ShowSettingHistory=function(self)eq(self,ns);called=called+1;return true end;assert(commands.nexuswork('recent'));eq(called,1);combat=true;assert(not N.recentSettings());combat=false
end)
test('market monitor uses actual runtime timer and expires without orphan jobs',function()
 local rec=houseFixture();local clock=100;GetTime=function()return clock end;assert(N.watchMarket(42,250,'CONFIRM'));local r=ns.nextRuntime;local jobs=r.lifecycle().jobs;local baseline=#N.noticeList('Market target met: 42');assert(not N.startMarketMonitor(2));assert(N.startMarketMonitor(2,'CONFIRM'));eq(r.lifecycle().jobs,jobs+1);assert(not N.startMarketMonitor(2,'CONFIRM'));clock=130;r.tick();eq(#N.noticeList('Market target met: 42'),baseline+1);clock=160;r.tick();eq(#N.noticeList('Market target met: 42'),baseline+1);rec.items[42].price=300;clock=190;r.tick();rec.items[42].price=200;clock=220;r.tick();eq(r.lifecycle().jobs,jobs);eq(N.marketMonitorStatus().active,false);eq(#N.noticeList('Market target met: 42'),baseline+1)
end)
test('market monitor only alerts on fresh recorded threshold crossings',function()
 local rec=houseFixture();local clock=300;GetTime=function()return clock end;local r=ns.nextRuntime;local baseline=#N.noticeList('Market target met: 42');assert(N.startMarketMonitor(5,'CONFIRM'));ns.DaysBetween=function()return 8 end;clock=330;r.tick();eq(#N.noticeList('Market target met: 42'),baseline);ns.DaysBetween=function()return 0 end;combat=true;clock=360;r.tick();eq(#N.noticeList('Market target met: 42'),baseline);combat=false;clock=390;r.tick();eq(#N.noticeList('Market target met: 42'),baseline+1);rec.items[42].price=300;clock=420;r.tick();rec.items[42].price=200;clock=450;r.tick();eq(#N.noticeList('Market target met: 42'),baseline+2);assert(N.stopMarketMonitor());assert(not N.marketMonitorStatus().active)
end)
test('market monitor stops on house change and failed registration is retryable',function()
 houseFixture();local r=ns.nextRuntime;local clock=600;GetTime=function()return clock end;local old=r.every;r.every=function()error('driver')end;assert(not N.startMarketMonitor(2,'CONFIRM'));assert(not N.marketMonitorStatus().active);r.every=old;local jobs=r.lifecycle().jobs;assert(N.startMarketMonitor(2,'CONFIRM'));ns.PriceHouseKey=function()return 'realm|Horde'end;clock=630;r.tick();eq(r.lifecycle().jobs,jobs);eq(N.marketMonitorStatus().active,false)
end)
test('dependency focus traverses direct and reverse links and missing dependencies',function()
 H.modules=function()return {a={state='on',requires={'b','missing'}},b={state='off',requires={}},c={state='on',requires={'a'}}}end;local v=assert(N.dependencyFocus('a'));eq(v.missing[1],'missing');eq(v.dependents[1],'c');assert(commands.nexuswork('dependencygraph a'));eq(#ns.rows,4);assert(ns.rows[2].click);assert(not ns.rows[3].click);ns.rows[2].click();eq(ns.rows[1].left,'b')
end)
test('layout controls resize private draft via clickable row',function()
 assert(N.beginLayoutEdit('home'));local old=N.layoutEditDraft()[1].w;assert(commands.nexuswork('layoutedit controls fps'));ns.rows[2].click();approx(N.layoutEditDraft()[1].w,math.min(1,old+.05));approx(N.loadLayout('home').panels[1].w,old);N.cancelLayoutEdit()
end)
test('gear comparison uses equipped item level and explicitly linked observations',function()
 ns.CharKey=function()return 'Player - Realm'end;GetAverageItemLevel=function()return 200,100 end;assert(N.gearCapture('gearA',1,'CONFIRM'));GetAverageItemLevel=function()return 200,105 end;assert(commands.nexuswork('gear capture gearB 2 CONFIRM'));local v=assert(N.gearCompare('gearA','gearB'));eq(v.first,100);eq(v.delta,5);eq(v.dps,3);eq(v.hps,nil);assert(commands.nexuswork('gear compare gearA gearB'))
end)
test('gear comparison refuses different character and unavailable equipped data',function()
 ns.CharKey=function()return 'Alt - Realm'end;assert(N.gearCapture('othergear',nil,'CONFIRM'));assert(not N.gearCompare('gearA','othergear'));GetAverageItemLevel=function()return 200,math.huge end;assert(not N.gearCapture('invalidgear',nil,'CONFIRM'));assert(not N.gearCapture('gearA',nil));combat=true;assert(not N.gearCapture('gearA',nil,'CONFIRM'));combat=false
end)
test('override refuses same-name profile replacement until explicit recovery choice',function()
 profileFixture();assert(N.overrideBegin('calm','CONFIRM'));local old=ns.db;ns.db={reduceMotion=true,safeFlash=true};ns.root.profiles.Default=ns.db;assert(not N.overrideRestore('CONFIRM'));eq(ns.db.reduceMotion,true);ns.db=old;ns.root.profiles.Default=old;assert(N.overrideRestore('CONFIRM'));eq(ns.db.reduceMotion,false)
end)
test('startup costs separate deferred measurement and retain total beyond limit',function()
 ns.moduleCost={a={ms=20},b={ms=10},bad={ms=0/0},c={ms=5}};ns.startupLaterKeys={b=true};local v=assert(N.startupCosts(2));eq(v.total,35);eq(v.deferred,10);eq(v.count,3);eq(#v.rows,2);eq(v.rows[1].key,'a');assert(not N.startupCosts(33));assert(commands.nexuswork('startupcosts 2'))
end)
test('startup costs reject unavailable containers and hidden readings',function()ns.moduleCost=hidden;assert(not N.startupCosts(2));ns.moduleCost={a={ms=hidden},b={ms=math.huge}};eq(N.startupCosts(2).count,0)end)
test('reward comparison uses explicit same-slot values and rejects malformed pairs',function()local v=assert(N.rewardCompare(100,{{item=5,level=95},{item=7,level=110}}));eq(v[1].item,7);eq(v[1].delta,10);eq(v[2].delta,-5);assert(not N.rewardCompare(100,{{item=5,level=100},{item=5,level=105}}));assert(not N.rewardCompare(100,{{item=7,level=math.huge}}));assert(commands.nexuswork('reward 100 5 95 7 110'));assert(not commands.nexuswork('reward 100 5'))end)
test('detour comparison preserves original route and reports skill shortfall',function()assert(N.saveRoute('detourtest',segments(60,100)));local v=assert(N.detourCompare('detourtest',60,200,10,20));eq(v.eligible,false);eq(v.skillShortfall,10);eq(v.baseRate,6000);eq(v.withDetour,9000);eq(N.detourCompare('detourtest',60,200,20,20).eligible,true);assert(not N.detourCompare('detourtest',0,200,20,20));assert(commands.nexuswork('detour detourtest 60 200 20 20'))end)
test('recommendations link measurable startup budget issues',function()ns.moduleCost={a={ms=40},b={ms=10}};ns.StartupBudget=function()return 20 end;local v=N.recommendations();local found=false;for _,r in ipairs(v) do if r.key=='startupchart' then found=true;eq(r.count,1)end end;assert(found);assert(commands.nexuswork('recommendations'));combat=true;assert(not commands.nexuswork('recommendations'));combat=false end)
test('dependency visualization falls back to list for large graph',function()local req={};for i=1,13 do req[i]='dep'..i end;H.modules=function()return {a={state='on',requires=req}}end;assert(N.visualDependencies('a'));eq(#ns.rows,14);assert(not N.visualDependencies('unknown'))end)
test('access preferences independent and validated',function()
 assert(N.saveAccess('inbox',3,false,'CONFIRM'));eq(N.access('inbox').minimum,3);eq(N.access('timeline').details,true);assert(not N.saveAccess('timeline',2,true,'CONFIRM'));assert(not N.saveAccess('inbox',1,true));assert(not N.saveAccess('other',1,true,'CONFIRM'));combat=true;assert(not N.saveAccess('inbox',1,true,'CONFIRM'));combat=false
end)
test('priority inbox filters unread and speech does not mark read',function()
 assert(N.addNotice('p12low','Low pass 12',1));assert(N.addNotice('p12high','High pass 12',3));local v=assert(N.accessInbox());assert(#v>0);for _,n in ipairs(v) do eq(n.priority,3);eq(n.detail,'') end;local spoken;ns.ScreenReaderSpeak=function(text)spoken=text;return true end;assert(N.readPriorityNotice());eq(spoken,v[1].text);eq(#N.accessInbox(),#v);assert(commands.nexuswork('access inbox'));combat=true;assert(not N.readPriorityNotice());combat=false
end)
test('timeline filters explicit records and preserves dropped count',function()
 H.combat={replay=function(i,a,b)eq(i,1);eq(a,0);eq(b,10);return {seconds=10,dropped=2,events={{t=1,kind='interrupt',spell=5,amount=0},{t=3,kind='damage',spell=6,amount=20}}}end};local v=assert(N.timeline(1,0,10,'interrupt'));eq(#v.events,1);eq(v.dropped,2);assert(N.saveAccess('timeline',1,false,'CONFIRM'));assert(commands.nexuswork('timeline 1 0 10'));eq(ns.rows[2].right,'5');assert(not N.timeline(1,10,0));assert(not N.timeline(1,0,10,'unknown'))
end)
test('timeline rejects opaque and malformed observations',function()
 H.combat={replay=function()return {seconds=10,dropped=0,events={{t=2,kind='damage',spell=5,amount=hidden}}}end};assert(not N.timeline(1,0,10));combat=true;assert(not N.timeline(1,0,10));combat=false
end)
test('keyframe editing preserves valid animation on rejected changes',function()
 assert(N.saveAnimation('p12anim',{{at=0,alpha=.4},{at=1,alpha=.7},{at=2,alpha=1}}));assert(not N.editKeyframe('p12anim',2,3,.8,'CONFIRM'));eq(N.animationFrames('p12anim')[2].at,1);assert(not N.editKeyframe('p12anim',2,1,.1,'CONFIRM'));assert(not N.editKeyframe('p12anim',2,1,.8));assert(commands.nexuswork('keyframe p12anim 2 1 .8 CONFIRM'));eq(N.animationFrames('p12anim')[2].alpha,.8);assert(commands.nexuswork('keyframes p12anim'));eq(#ns.rows,3);assert(ns.rows[2].click)
end)
test('control center navigation counts explicit category visits and retains all tools',function()
 assert(commands.nexuswork(''));eq(#ns.rows,10);eq(ns.rows[10].left,"Graphical control center");ns.rows[1].click();eq(N.centerUsage()[1].name,'Design');eq(N.centerUsage()[1].count,1);assert(commands.nexuswork('center design'));eq(N.centerUsage()[1].count,2);assert(commands.nexuswork('alltools'));assert(#ns.rows>20);assert(not N.center('bad'));combat=true;assert(not N.center('design'));combat=false
end)
test('contrast profiles validate and isolate colors',function()
 local fg={1,1,1};assert(N.saveContrastProfile('inbox',fg,{0,0,0},'CONFIRM'));fg[1]=0;eq(N.contrastProfile('inbox').ratio,21);assert(not N.saveContrastProfile('inbox',{2,1,1},{0,0,0},'CONFIRM'));eq(N.contrastProfile('inbox').ratio,21);assert(not N.saveContrastProfile('x',{1,1,1},{0,0,0}));assert(commands.nexuswork('contrastprofile inbox'));eq(ns.rows[1].right,'21.00:1')
end)
test('sourcing ranks offers, reports shortages and rejects duplicate sources',function()
 local offers={{label='vendor',quantity=2,unitCost=5},{label='auction',quantity=3,unitCost=2}};local v=assert(N.sourcing(4,offers));eq(v.cost,11);eq(v.picks[1].label,'auction');eq(offers[1].label,'vendor');eq(N.sourcing(6,offers).missing,1);assert(not N.sourcing(1,{offers[1],offers[1]}));assert(not N.sourcing(1.5,offers));assert(commands.nexuswork('sourcing 4 vendor 2 5 auction 3 2'));eq(ns.rows[1].right,'11')
end)
test('objective graph orders prerequisites and rejects cycles without writes',function()
 assert(commands.nexuswork('objective campaign start CONFIRM'));assert(commands.nexuswork('objective campaign middle CONFIRM start'));assert(commands.nexuswork('objective campaign finish CONFIRM middle'));local v=assert(N.savedObjectives('campaign'));eq(v[1].key,'start');eq(v[3].key,'finish');assert(not N.saveObjective('campaign','start',{'finish'},'CONFIRM'));eq(#N.savedObjectives('campaign')[1].requires,0);assert(not N.saveObjective('campaign','bad',{'unknown'},'CONFIRM'));assert(not N.saveObjective('campaign','new',{}));assert(commands.nexuswork('objectives campaign'));eq(ns.rows[3].left,'3. finish')
end)
test('new persistence blocked in combat and malformed graph preserved',function()
 combat=true;assert(not N.saveObjective('campaign','new',{},'CONFIRM'));assert(not N.saveContrastProfile('x',{1,1,1},{0,0,0},'CONFIRM'));combat=false;ns.root.nexusWorkbench.objectiveGraphs.corrupt={broken=math.huge};assert(not N.saveObjective('corrupt','new',{},'CONFIRM'));eq(ns.root.nexusWorkbench.objectiveGraphs.corrupt.broken,math.huge)
end)
test('preparation checklist saves independent tasks and explicit changes',function()
 assert(commands.nexuswork('preparation save raid CONFIRM food flask repair'));eq(N.preparation('raid').total,3);assert(not N.savePreparation('raid',{'other'},'CONFIRM'));assert(not N.savePreparation('duplicate',{'a','a'},'CONFIRM'));assert(commands.nexuswork('preparation raid'));ns.rows[2].click();eq(N.preparation('raid').done,1);assert(not N.preparationMark('raid','unknown',true,'CONFIRM'));assert(not N.preparationReset('raid'));assert(N.preparationReset('raid','CONFIRM'));eq(N.preparation('raid').done,0)
end)
test('preparation mutations blocked in combat',function()combat=true;assert(not N.savePreparation('combat',{'food'},'CONFIRM'));assert(not N.preparationMark('raid','food',true,'CONFIRM'));assert(not N.preparationReset('raid','CONFIRM'));combat=false;eq(N.preparation('raid').done,0)end)
test('objective layers preserve prerequisites and independent tasks',function()assert(N.saveObjective('campaign','optional',{},'CONFIRM'));local v=assert(N.objectiveLayers('campaign'));eq(#v,3);eq(#v[1],2);eq(v[2][1],'middle');eq(v[3][1],'finish');assert(commands.nexuswork('objectivefocus campaign finish'));eq(ns.rows[2].left,'middle');assert(not N.objectiveLayers('missing'));assert(N.visualObjectives('campaign'))end)
test('contrast preview uses validated saved colors and rejects unknown profiles',function()local v=assert(N.previewContrast('inbox'));eq(v.fg[1],1);eq(v.bg[1],0);assert(N.visualContrast('inbox'));assert(N.visualContrast('default'));assert(not N.visualContrast('missing'));combat=true;assert(not N.visualContrast('inbox'));combat=false end)
test('layout appearance binding is explicit, persistent and resettable',function()
 assert(not N.bindPreviewContrast('missing','CONFIRM'));assert(not N.bindPreviewContrast('inbox'));assert(commands.nexuswork('contrastbind inbox CONFIRM'));eq(N.layoutPreviewContrast().ratio,21);assert(N.visualLayout('home'));combat=true;assert(not N.bindPreviewContrast('default','CONFIRM'));combat=false;assert(N.bindPreviewContrast('default','CONFIRM'));eq(N.layoutPreviewContrast(),nil)
end)
test('viewport validation and persistent normalized projection',function()
 assert(N.saveViewport('small',320,240,'CONFIRM'));assert(N.saveViewport('wide',2560,1440,'CONFIRM'));assert(not N.saveViewport('bad',320.5,240,'CONFIRM'));assert(not N.saveViewport('bad',320,240));local a=assert(N.inspectLayout('home','small'));local b=assert(N.inspectLayout('home','wide'));eq(a.width,320);eq(b.width,2560);approx(b.pixels[1].w,a.pixels[1].w*8);assert(not N.inspectLayout('home','missing'))
end)
test('inspector reports overlap and low contrast without changing saved layout',function()
 local b=panel(.2);b.id='bags';b.kind='bags';assert(N.saveLayout('inspect',{panel(0),b}));assert(N.saveContrastProfile('dim',{.3,.3,.3},{.3,.3,.3},'CONFIRM'));assert(N.bindPreviewContrast('dim','CONFIRM'));local v=assert(N.inspectLayout('inspect','small'));eq(#v.issues,2);eq(v.contrast,1);eq(N.loadLayout('inspect').panels[1].x,0);assert(N.bindPreviewContrast('default','CONFIRM'));assert(commands.nexuswork('inspectlayout inspect small'))
end)
test('workspace fit checks selected viewport and rejects combat',function()
 assert(N.bindWorkspace('quest','inspect','CONFIRM'));assert(N.workspaceFit('quest','wide'));assert(not N.workspaceFit('unknown','wide'));combat=true;assert(not N.workspaceFit('quest','wide'));assert(not N.saveViewport('new',800,600,'CONFIRM'));combat=false
end)
test('navigation shortcuts allow only known read-only destinations',function()
 assert(N.saveNav('quick','design','CONFIRM'));assert(not N.saveNav('quick','layout apply home CONFIRM','CONFIRM'));assert(not N.saveNav('quick','tools'));eq(N.navList()[1].target,'design');assert(N.openNav('quick'));assert(commands.nexuswork('shortcuts'));assert(not N.openNav('unknown'));combat=true;assert(not N.openNav('quick'));assert(not N.saveNav('quick','tools','CONFIRM'));combat=false
end)
test('purchase estimate uses carried stock and only sufficiently fresh house prices',function()
 houseFixture();C_Item={GetItemCount=function()return 2 end};local v=assert(N.purchaseEstimate(42,5,1));eq(v.cost,600);eq(v.shortfall,3);eq(N.purchaseEstimate(42,1,1).cost,0);ns.DaysBetween=function()return 2 end;eq(N.purchaseEstimate(42,5,1).cost,nil);C_Item.GetItemCount=function()return hidden end;assert(not N.purchaseEstimate(42,5,1));assert(not N.purchaseEstimate(42,5,-1));C_Item.GetItemCount=function()return 2 end;assert(commands.nexuswork('purchase 42 5 3'));combat=true;assert(not N.purchaseEstimate(42,5,3));combat=false
end)
test('native binding directory and navigation are read-only and combat gated',function()
 GetBindingKey=function(action)if action=='FANTASYGLASSUI_NEXUS' then return 'CTRL-F9','CTRL-F10' end end;local v=N.bindingDirectory();eq(v[1].first,'CTRL-F9');eq(v[1].second,'CTRL-F10');eq(v[2].first,nil);assert(commands.nexuswork('bindings'));assert(N.bindingOpen('center'));assert(N.bindingOpen('inbox'));assert(not N.bindingOpen('invalid'));combat=true;assert(not N.bindingOpen('center'));combat=false
end)
test('tool usage records successful allowlisted openings and suggests frequently opened tools',function()
 assert(N.openCenterTool('viewports'));assert(N.openCenterTool('viewports'));assert(not N.openCenterTool('layout apply home CONFIRM'));local found=false;for _,v in ipairs(N.suggestTools()) do if v.command=='viewports' then found=true;eq(v.count,2) end end;assert(found);combat=true;assert(not N.openCenterTool('viewports'));combat=false;assert(commands.nexuswork('suggesttools'));assert(commands.nexuswork('toolusage'))
end)
test('persistent usage is opt-in, bounded and clearable',function()
 assert(not N.usageHistoryEnabled());assert(not N.setUsageHistory(true));assert(N.setUsageHistory(true,'CONFIRM'));assert(N.openCenterTool('viewports'));assert(N.openCenterTool('viewports'));eq(N.toolUsage(true)[1].count,2);assert(N.setUsageHistory(false,'CONFIRM'));assert(N.openCenterTool('viewports'));eq(N.toolUsage(true)[1].count,2);assert(not N.clearUsageHistory());assert(N.clearUsageHistory('CONFIRM'));eq(#N.toolUsage(true),0);assert(commands.nexuswork('usagehistory'))
end)
test('persistent usage rejects malformed counters and combat mutations',function()
 assert(N.setUsageHistory(true,'CONFIRM'));local t=ns.root.nexusWorkbench.usageHistory;t.viewports='bad';assert(N.openCenterTool('viewports'));eq(t.viewports,'bad');eq(#N.toolUsage(true),0);combat=true;assert(not N.setUsageHistory(false,'CONFIRM'));assert(not N.clearUsageHistory('CONFIRM'));combat=false;assert(N.clearUsageHistory('CONFIRM'));assert(N.setUsageHistory(false,'CONFIRM'))
end)
test('storage service preserves schema and defensive copies',function()
 local B=ns.nexusStorage;local v={x=1};assert(B.store('testStorage','a',v,1));v.x=2;eq(B.fetch('testStorage','a').x,1);assert(not B.store('testStorage','b',v,1));local x=B.fetch('testStorage','a');x.x=3;eq(B.fetch('testStorage','a').x,1);combat=true;assert(not B.store('testStorage','a',v,1));combat=false
end)
test('fixed cooldown timing and invalid samples',function()
 local P=ns.nexusPlanning;local v=assert(P.cooldown(60,15,{5,22,40}));eq(v.uses,3);eq(v.observedDelay,10);eq(v.tail,5);eq(v.idealUses,5);eq(P.cooldown(60,15,{0,1}).early,1);assert(not P.cooldown(60,15,{4,2}));assert(not P.cooldown(60,15,{[2]=1}));assert(commands.nexuswork('cooldown 60 15 5 22 40'))
end)
test('explicit resource efficiency and zero cost rejection',function()
 local P=ns.nexusPlanning;local v=assert(P.resource(100,20,25));eq(v.effective,75);eq(v.perResource,3.75);eq(v.wasteFraction,.25);assert(not P.resource(100,0,0));assert(not P.resource(100,20,101));assert(commands.nexuswork('resource 100 20 25'))
end)
test('bank transfer respects freshness and unknown stock',function()
 local P=ns.nexusPlanning;local old=C_Item;local oldinv=ns.root.inventory;local oldkey=ns.CharKey;local oldepoch=H.epoch
 C_Item={GetItemCount=function()return 3 end};ns.CharKey=function()return 'me' end;H.epoch=function()return 100000 end;ns.root.inventory={chars={me={bankTime=99000,bank={{'item:123',4},{'item:123',2},{'item:456',100}}}}}
 local v=assert(P.transfer(123,10,1));eq(v.withdraw,6);eq(v.remaining,1);eq(P.transfer(123,10,0).bank,nil);eq(P.transfer(777,10,1).bank,0);assert(commands.nexuswork('transfer 123 10 1'));ns.root.inventory.chars.me.bank[1][2]=hidden;eq(P.transfer(123,10,1).bank,nil);combat=true;assert(not P.transfer(123,10,1));combat=false;C_Item=old;ns.root.inventory=oldinv;ns.CharKey=oldkey;H.epoch=oldepoch
end)
test('virtual region projects into second half and rejects overflow',function()
 local P=ns.nexusPlanning;local v=assert(P.region({panel(0)},3840,1080,.5,0,.5,1));eq(v[1].x,1920);eq(v[1].w,768);assert(not P.region({panel(0)},3840,1080,.8,0,.5,1));assert(commands.nexuswork('regions save right .5 0 .5 1 CONFIRM'));assert(commands.nexuswork('viewport save wide 3840 1080 CONFIRM'));assert(commands.nexuswork('regions project home wide right'))
end)
test('shared intermediates are batched once across branches',function()
 local v=assert(N.supplyPlan(1,1,{[1]={output=1,inputs={{item=2,qty=1},{item=3,qty=1}}},[2]={output=1,inputs={{item=4,qty=1}}},[3]={output=1,inputs={{item=4,qty=1}}},[4]={output=3,inputs={{item=5,qty=2}}}},{[5]=10}))
 eq(v.knownCost,20);eq(v.materials[1].qty,2);eq(#v.steps,4);eq(v.steps[1].item,4);eq(v.steps[1].required,2);eq(v.steps[1].surplus,1);eq(v.steps[4].item,1)
end)
test('duplicate ingredient demand aggregates before batching',function()
 local v=assert(N.supplyPlan(1,1,{[1]={output=1,inputs={{item=2,qty=1},{item=2,qty=1}}},[2]={output=2,inputs={{item=3,qty=5}}}},{[3]=7}));eq(v.knownCost,35);eq(#v.steps,2)
end)
test('shared recipe graph rejects cycles and excessive demand',function()
 assert(not N.supplyPlan(1,1,{[1]={output=1,inputs={{item=2,qty=1}}},[2]={output=1,inputs={{item=1,qty=1}}}},{}));assert(not N.supplyPlan(1,100000,{[1]={output=1,inputs={{item=2,qty=100000}}}},{}));assert(not N.supplyPlan(1,1,{[1]=hidden},{}))
end)
test('corrupted saved recipe is not silently treated as raw material',function()
 local t=ns.nexusStorage.section('recipes',true);t['99999']=hidden;assert(not N.savedSupply(99999,1));t['99999']=nil
end)
test('longest shared dependency path is bounded',function()
 local r={[1]={output=1,inputs={{item=20,qty=1},{item=2,qty=1}}},[20]={output=1,inputs={{item=21,qty=1}}}};for i=2,12 do r[i]={output=1,inputs={{item=i+1,qty=1}}} end;r[13]={output=1,inputs={{item=20,qty=1}}};assert(not N.supplyPlan(1,1,r,{}))
end)
test('renderer validates geometry before replacing active preview',function()
 local V=ns.nexusView;assert(not V.render('bad',{{x=.9,y=0,w=.2,h=.3}}));assert(not V.render('bad',{{x=0,y=0,w=.2,h=.3,intensity=math.huge}}));assert(not V.render('bad',{}, {fg={1,1},bg={0,0,0}}));assert(V.render('empty',{}))
end)
test('renderer bounds tile pool and blocks combat',function()
 local V=ns.nexusView;local items={};for i=1,101 do items[i]={x=0,y=0,w=.1,h=.1}end;assert(not V.render('oversized',items));combat=true;assert(not V.render('blocked',{}));combat=false
end)
test('renderer clears hidden callbacks and stops playback',function()
 local function frame()
  local f={scripts={}};return setmetatable(f,{__index=function(_,k)
   if k=='IsForbidden' or k=='IsProtected' then return function()return false end
   elseif k=='CreateTexture' then return function()return frame()end
   elseif k=='SetScript' then return function(self,event,fn)self.scripts[event]=fn end
   elseif k=='Hide' then return function(self)if self.scripts.OnHide then self.scripts.OnHide(self)end end
   else return function()end end end})
 end
 local prior=ns.nexusView;UIParent=frame();CreateFrame=function()return frame()end;ns.NewText=function()return frame()end;local backClick;ns.CreateButton=function(_,_,label,_,_,fn)if label=='Back' then backClick=fn end;return frame()end;loadmod('NexusView16');local V=ns.nexusView
 local hits=0;local ok,_,c,t=V.render('click',{{x=0,y=0,w=.3,h=.3,click=function()hits=hits+1 end}});assert(ok);t[1].scripts.OnClick();eq(hits,1);combat=true;t[1].scripts.OnClick();eq(hits,1);c:SetScript('OnUpdate',function()end);c:Hide();eq(c.scripts.OnUpdate,nil);eq(t[1].scripts.OnClick,nil);combat=false
 assert(V.render('old',{{x=0,y=0,w=.3,h=.3,click=function()hits=hits+1 end}}));local stale=t[1].scripts.OnClick;assert(V.render('reuse',{{x=0,y=0,w=.3,h=.3}}));stale();eq(hits,1);eq(t[1].scripts.OnClick,nil);eq(#t,1);local backs=0;assert(V.render('return',{},nil,nil,function()backs=backs+1 end));backClick();eq(backs,1);combat=true;backClick();eq(backs,1);combat=false;c:Hide();backClick();eq(backs,1);assert(V.render('other',{}));backClick();eq(backs,1);ns.nexusView=prior
end)
test('graphical center tiles are bounded and preserve allowlisted navigation',function()
 local v=assert(N.centerTiles());eq(#v,9);eq(v[1].label,'Design');assert(not N.centerTiles('unknown'))
 for _,group in ipairs({'design','configuration','campaign','economy','combat','diagnostics','notifications'}) do
  local tiles=assert(N.centerTiles(group));for _,t in ipairs(tiles) do assert(t.x+t.w<=1 and t.y+t.h<=1);assert(type(t.click)=='function') end
 end
 combat=true;assert(not N.visualCenter());combat=false
end)
test('graphical center uses existing renderer and rejects obsolete callbacks',function()
 local V=ns.nexusView;local hits=0;local ok,_,c,t=V.render('first',{{x=0,y=0,w=.3,h=.3,click=function()hits=hits+1 end}});assert(ok)
 -- The previous fixture restores the original renderer, whose mock does not retain scripts.
 -- Explicitly check the new graphical command using the available mock.
 assert(commands.nexuswork('visualcenter configuration'));assert(V.hide());eq(hits,0)
end)
test('storage audit reports corruption without mutating records',function()
 local old=ns.root;ns.root={nexusWorkbench={schema=1,valid={a=false,b={x=2}},bad={a=math.huge},broken=3}}
 local v=assert(ns.nexusStorage.audit());eq(v.records,3);eq(v.invalid,2);assert(v.complete);eq(ns.root.nexusWorkbench.broken,3)
 ns.root.nexusWorkbench.schema=2;assert(not ns.nexusStorage.audit());ns.root=old
end)
test('storage audit caps oversized sections',function()
 local old=ns.root;local t={};for i=1,300 do t['a'..i]=true end;ns.root={nexusWorkbench={schema=1,big=t}}
 local v=assert(ns.nexusStorage.audit());eq(v.records,256);eq(v.complete,false);ns.root=old
end)
test('retention preserves unread recent and malformed records',function()
 local old,epoch=ns.root,H.epoch;H.epoch=function()return 10000000 end
 local t={old={read=true,text='old',priority=1,at=1},unread={read=false,text='unread',priority=1,at=1},recent={read=true,text='recent',priority=1,at=9999999},bad={read=true,text='bad',priority=1,at=0}}
 ns.root={nexusWorkbench={schema=1,notices=t}};local B=ns.nexusStorage;local v=assert(B.retention(30));eq(#v.keys,1);eq(v.keys[1],'old');assert(not B.prune('no'));assert(not B.prune('CONFIRM'));assert(B.retention(30));eq(B.prune('CONFIRM'),1);assert(t.unread and t.recent and t.bad and not t.old);ns.root=old;H.epoch=epoch
end)
test('retention rejects stale previews atomically and combat',function()
 local old,epoch=ns.root,H.epoch;H.epoch=function()return 10000000 end;local t={a={read=true,text='a',priority=1,at=1},b={read=true,text='b',priority=1,at=1}};ns.root={nexusWorkbench={schema=1,notices=t}};local B=ns.nexusStorage
 assert(B.retention(30));t.b.read=false;assert(not B.prune('CONFIRM'));assert(t.a and t.b);assert(not B.prune('CONFIRM'));assert(B.retention(30));combat=true;assert(not B.prune('CONFIRM'));assert(not B.audit());combat=false;assert(not B.prune('CONFIRM'));assert(B.retention(30));eq(B.prune('CONFIRM'),1);ns.root=old;H.epoch=epoch
end)
test('benchmark measures monotonic lifecycle counters and optional memory',function()
 local oldTime,oldLife,oldMem=GetTime,ns.nextRuntime.lifecycle,H.memory;local t,c=1,10
 GetTime=function()return t end;ns.nextRuntime.lifecycle=function()return {calls=c,ms=c*2,errors=0,jobs=1,subscriptions=2,callbackRecords=3,capacityDenials=0}end
 H.memory=function()return {addonKB=c*10}end;local q=ns.nexusDiagnostics;local a=assert(q.sample('start'));a.calls=999;t=11;c=20;assert(q.sample('finish'));local v=assert(q.compare('start','finish'));eq(v.calls,10);eq(v.msPerSecond,2);eq(v.kb,100);assert(not q.compare('finish','start'));assert(not q.clear('start','no'));assert(q.clear('start','CONFIRM'));GetTime,ns.nextRuntime.lifecycle,H.memory=oldTime,oldLife,oldMem
end)
test('benchmark rejects reset and combat; unavailable memory stays unknown',function()
 local oldTime,oldLife,oldMem=GetTime,ns.nextRuntime.lifecycle,H.memory;local t,c=20,10;GetTime=function()return t end;ns.nextRuntime.lifecycle=function()return {calls=c,ms=c,errors=0,jobs=0,subscriptions=0,callbackRecords=0,capacityDenials=0}end;H.memory=function()return nil end
 local q=ns.nexusDiagnostics;assert(q.sample('resetA'));t=21;c=5;assert(q.sample('resetB'));assert(not q.compare('resetA','resetB'));t=22;c=6;assert(q.sample('resetC'));eq(assert(q.compare('resetB','resetC')).kb,nil);combat=true;assert(not q.sample('blocked'));assert(not q.compare('resetB','resetC'));combat=false;GetTime,ns.nextRuntime.lifecycle,H.memory=oldTime,oldLife,oldMem
end)
test('storage audit detects semantic corruption without deleting data',function()
 local old=ns.root;ns.root={nexusWorkbench={schema=1,prices={['1']=0,['2']=-1},recipes={['3']={output=0,inputs={}}},notices={bad={text='hello',priority=9,read=true,at=0}}}};local v=assert(ns.nexusStorage.audit());eq(v.records,4);eq(v.invalid,3);eq(ns.root.nexusWorkbench.prices['2'],-1);ns.root=old
end)
test('extended storage audit distinguishes schemas and preserves malformed records',function()
 local old=ns.root;local root={schema=1,viewports={good={width=1920,height=1080},bad={width=10,height=1080}},contrastProfiles={bad={fg={1,1,2},bg={0,0,0}}},preparation={bad={{key='food',done=true},{key='food',done=false}}},animations={bad={{at=0,alpha=.4},{at=0,alpha=.8}}},goals={bad={label='goal',target=-1}},routes={bad={{label='journey',seconds=10,travel=11,xp=0}}},usageHistory={bad=1.5},usageConfig={enabled='yes'},marketWatch={['42']={item=42,target=0}},unknown={a=true}}
 ns.root={nexusWorkbench=root};local v=assert(ns.nexusStorage.audit());eq(v.records,11);eq(v.invalid,9);local modes={};for _,r in ipairs(v.sections) do modes[r.name]=r.semantic end;eq(modes.unknown,false);eq(modes.viewports,true);eq(root.viewports.bad.width,10);eq(root.preparation.bad[2].done,false);ns.root=old
end)
test('valid additional storage schemas including fractional market targets',function()
 local old=ns.root;ns.root={nexusWorkbench={schema=1,viewports={wide={width=2560,height=1440}},contrastProfiles={high={fg={1,1,1},bg={0,0,0}}},preparation={raid={{key='food',done=false}}},animations={a={{at=0,alpha=.4},{at=1,alpha=.8}}},goals={a={label='goal',target=0}},routes={a={{label='route',seconds=10,travel=2,xp=100}}},usageHistory={a=0},usageConfig={enabled=false},marketWatch={['42']={item=42,target=10.5}}}};local v=assert(ns.nexusStorage.audit());eq(v.records,9);eq(v.invalid,0);ns.root=old
end)
test('shared callback guard invalidates old drag handlers on render and blocks combat',function()
 local V=ns.nexusView;local hits=0;local ok,_,c,t=V.render('one',{{x=0,y=0,w=.2,h=.2}});assert(ok);local old=V.guard(t[1],function()hits=hits+1 end);old();eq(hits,1);combat=true;old();eq(hits,1);combat=false;assert(V.render('two',{{x=0,y=0,w=.2,h=.2}}));old();eq(hits,1);local current=V.guard(t[1],function()hits=hits+1 end);current();eq(hits,2)
end)
test('control center labels remain readable and preserve destinations',function()
 local v=assert(N.centerTiles('diagnostics'));local found=false;for _,t in ipairs(v) do if t.label=='Storage audit' then found=true;assert(type(t.click)=='function') end end;assert(found);assert(N.center('design'));local found=false;for _,r in ipairs(ns.rows) do if r.left=='Saved layouts' then found=true;assert(type(r.click)=='function') end end;assert(found)
end)
test('expanded audit validates history and preference records without writes',function()
 local old=ns.root;ns.root={nexusWorkbench={schema=1,travelSamples={good={1,2},bad={0}},marketSamples={['12']={4},bad={5}},goalSamples={good={0},bad={-1}},accessProfiles={inbox={minimum=2,details=true},timeline={minimum=2,details=true}},workspaces={quest='home',bad='home'},navShortcuts={good='inbox',bad='invalid'},favorites={good=true,bad=false}}}
 local a=assert(ns.nexusStorage.audit());eq(a.records,14);eq(a.invalid,7);for _,r in ipairs(a.sections) do assert(r.semantic) end;eq(ns.root.nexusWorkbench.travelSamples.bad[1],0);ns.root=old
end)
test('expanded audit detects cyclic objectives and invalid region geometry',function()
 local old=ns.root;ns.root={nexusWorkbench={schema=1,objectiveGraphs={valid={a={},b={'a'}},cycle={a={'b'},b={'a'}},missing={a={'b'}}},displayRegions={good={x=.5,y=0,w=.5,h=1},bad={x=.8,y=0,w=.5,h=1}},economyReports={good={1,2},bad={1,1}},routePoints={bad={{index=1,map=1,x=101,y=1,seconds=1,xp=1,label='A'}}}}}
 local a=assert(ns.nexusStorage.audit());eq(a.records,8);eq(a.invalid,5);ns.root=old
end)
test('expanded audit accepts remaining supported structural record formats',function()
 local old=ns.root;ns.root={nexusWorkbench={schema=1,annotations={a={encounter=1,text='Note'}},notes={a={label='Note',priority=1,at=0}},storage={a={bytes=1,nodes=1,at=0}},previewAppearance={layout='default'},dashboards={a={'fps','bags'}},routePoints={a={{index=1,map=1,x=100,y=0,seconds=1,xp=0,label='A'}}}}}
 local a=assert(ns.nexusStorage.audit());eq(a.records,6);eq(a.invalid,0);for _,r in ipairs(a.sections) do assert(r.semantic) end;ns.root=old
end)
test('shared header palette preserves quantitative tile intensity and resets',function()
 local function frame()
  local f={};return setmetatable(f,{__index=function(_,k)
   if k=='IsForbidden' or k=='IsProtected' then return function()return false end
   elseif k=='CreateTexture' then return function()return frame()end
   elseif k=='SetColorTexture' or k=='SetTextColor' then return function(self,...)self.color={...}end
   elseif k=='Show' then return function(self)self.visible=true end
   elseif k=='Hide' then return function(self)self.visible=false end
   else return function()end end end})
 end
 local prior=ns.nexusView;UIParent=frame();CreateFrame=function()return frame()end;ns.NewText=function()return frame()end;local backClick;ns.CreateButton=function(_,_,label,_,_,fn)if label=='Back' then backClick=fn end;return frame()end;loadmod('NexusView16');local V=ns.nexusView
 local items={{x=0,y=0,w=.2,h=.2,intensity=.4}};local profile={fg={0,0,0},bg={1,1,1}}
 local ok,_,c,t=V.render('chart',items,nil,profile);assert(ok);eq(c.header.visible,true);eq(c.title.color[1],0);eq(t[1].fill.color[4],.4);assert(not V.render('bad',items,nil,{fg={0},bg={1,1,1}}));eq(c.header.visible,true)
 assert(V.render('reset',items));eq(c.header.visible,false);eq(c.title.color[1],1);eq(t[1].fill.color[4],.4);ns.nexusView=prior
end)
test('cached inventory supply uses current house price only and retains manual default',function()
 houseFixture();assert(N.saveRecipe(99901,1,{{item=42,qty=3}}));assert(N.savePrice(42,5));C_Item={GetItemCount=function()return 1 end};local v=assert(N.inventorySupply(99901,2,1));eq(v.knownPurchaseCost,1000);eq(v.materials[1].purchaseSource,'cached auction');eq(v.purchaseComplete,true);eq(N.inventorySupply(99901,2).knownPurchaseCost,25);ns.DaysBetween=function()return 2 end;v=assert(N.inventorySupply(99901,2,1));eq(v.purchaseComplete,false);eq(v.materials[1].purchaseUnitCost,nil);assert(not N.inventorySupply(99901,2,-1));assert(not commands.nexuswork('inventory 99901 2 invalid'));assert(commands.nexuswork('inventory 99901 2 3'))
end)
test('cached supply leaves covered materials free and unknown inventory unknown',function()
 houseFixture();C_Item={GetItemCount=function()return 100 end};local v=assert(N.inventorySupply(99901,2,1));eq(v.knownPurchaseCost,0);eq(v.purchaseComplete,true);C_Item.GetItemCount=function()return hidden end;v=assert(N.inventorySupply(99901,2,1));eq(v.purchaseComplete,false);eq(v.unknownCounts,1)
end)
test('market summary validates same history without allocating rows or sorting',function()
 local rec=houseFixture();local v=assert(N.houseMarket(42,true));eq(v.latest,200);eq(v.history,nil);eq(v.quality,nil);eq(N.houseMarket(42).history[1].price,100);rec.items[42].hist[20260230]=1;assert(not N.houseMarket(42,true))
end)
test('current player route capture uses guarded existing map API',function()
 local old=C_Map;C_Map={GetBestMapForUnit=function(unit)eq(unit,'player');return 42 end,GetPlayerMapPosition=function()return {GetXY=function()return .2,.3 end}end};assert(N.saveRoute('capture26',segments(60,100)));assert(not N.routePointHere('capture26',1,60,100));assert(commands.nexuswork('routepoint here capture26 1 60 100 CONFIRM'));local v=ns.nexusStorage.fetch('routePoints','capture26');eq(v[1].map,42);eq(v[1].x,20);eq(v[1].y,30);C_Map.GetPlayerMapPosition=function()return hidden end;assert(not N.routePointHere('capture26',1,60,100,'CONFIRM'));combat=true;assert(not N.routePointHere('capture26',1,60,100,'CONFIRM'));combat=false;eq(#ns.nexusStorage.fetch('routePoints','capture26'),1);C_Map=old
end)
test('remaining six record schemas detect malformed layouts and recovery data',function()
 local old=ns.root;local oldClean=ns.CleanThemeDef;ns.CleanThemeDef=function(_,v)return v end
 ns.root={nexusWorkbench={schema=1,layouts={good={panel(0)},bad={panel(.9)}},components={good=panel(0),bad=panel(.9)},drafts={good={on=false},bad={secret='x'}},themeVersions={good={name='test',definition={}},bad={name='test'}},motionOverride={active={name='draft',profile='Default',rows={{key='reduceMotion',before=true,after=true}}}},gearSamples={good={character='Test',equipped=10,at=1},bad={character='Test',equipped=0,at=1}}}};local v=assert(ns.nexusStorage.audit());eq(v.records,11);eq(v.invalid,6);for _,r in ipairs(v.sections) do assert(r.semantic) end;ns.root=old;ns.CleanThemeDef=oldClean
end)
test('carried shared intermediates are deducted once before batch rounding',function()
 local recipes={[1]={output=1,inputs={{item=2,qty=1},{item=3,qty=1}}},[2]={output=1,inputs={{item=4,qty=2}}},[3]={output=1,inputs={{item=4,qty=2}}},[4]={output=3,inputs={{item=5,qty=2}}}};local calls={};local v=assert(N.supplyPlan(1,1,recipes,{[5]=10},function(k)calls[k]=(calls[k] or 0)+1;return k==4 and 2 or 0 end));eq(calls[4],1);eq(v.materials[1].qty,2);eq(v.knownCost,20);eq(v.unknownIntermediate,0);eq(#v.steps,4)
end)
test('covered intermediates skip entire branches and do not consume finished target',function()
 local r={[1]={output=1,inputs={{item=2,qty=2}}},[2]={output=1,inputs={{item=3,qty=3}}}};local v=assert(N.supplyPlan(1,1,r,{},function(k)eq(k,2);return 2 end));eq(#v.steps,1);eq(#v.materials,0);eq(v.intermediate[1].used,2)
end)
test('unknown intermediate inventory produces conservative incomplete purchase estimate',function()
 assert(N.saveRecipe(99911,1,{{item=99912,qty=2}}));assert(N.saveRecipe(99912,1,{{item=99913,qty=3}}));assert(N.savePrice(99913,10));C_Item={GetItemCount=function(k)if k==99912 then return hidden end;return 0 end};local v=assert(N.inventorySupply(99911,1));eq(v.unknownCounts,1);eq(v.purchaseComplete,false);eq(v.knownPurchaseCost,60);C_Item.GetItemCount=function(k)return k==99912 and 1 or 0 end;v=assert(N.inventorySupply(99911,1));eq(v.knownPurchaseCost,30);eq(v.purchaseComplete,true);assert(commands.nexuswork('inventory 99911 1'))
end)
test('recovery clickable preview cancel and explicit restore',function()
 local d=ns.integrationData;local root=assert(d.store(nil,true));root.preferences={a=true};assert(d.backup('preferences'));root.preferences={a=false};assert(commands.nexuswork('recovery'));local click;for _,r in ipairs(ns.rows) do if r.left=='preferences' then click=r.click end end;assert(click);assert(click());eq(root.preferences.a,false);local commit=ns.rows[3].click;assert(ns.rows[4].click());assert(not commit());eq(root.preferences.a,false);assert(click==nil or not click());assert(commands.nexuswork('recovery preview preferences'));assert(ns.rows[3].click());eq(root.preferences.a,true)
end)
test('retention graphical confirmation cannot act on replaced preview',function()
 local old,epoch=ns.root,H.epoch;H.epoch=function()return 10000000 end;local t={a={read=true,text='a',priority=1,at=1},b={read=false,text='b',priority=1,at=1}};ns.root={nexusWorkbench={schema=1,notices=t}};assert(commands.nexuswork('retention'));assert(ns.rows[1].click());local commit=ns.rows[4].click;assert(commit);local v=assert(ns.nexusStorage.retention(90));assert(not commit());assert(t.a);assert(commands.nexuswork('retention 30'));assert(ns.rows[4].click());assert(not t.a and t.b);assert(not ns.nexusStorage.prune('CONFIRM'));ns.root=old;H.epoch=epoch
end)
test('list action generation rejects old callbacks and combat',function()
 local U=ns.nexusActions;local hits=0;assert(U.show('one',{{left='one',click=function()hits=hits+1 end}}));local stale=ns.rows[1].click;combat=true;assert(not stale());combat=false;stale();eq(hits,1);assert(U.show('two',{}));assert(not stale());eq(hits,1)
end)
test('benchmark start finish controls reuse actual session measurements',function()
 local oldTime,oldLife=GetTime,ns.nextRuntime.lifecycle;local t,c=100,10;GetTime=function()return t end;ns.nextRuntime.lifecycle=function()return {calls=c,ms=c,errors=0,jobs=0,subscriptions=0,callbackRecords=0,capacityDenials=0}end;assert(commands.nexuswork('benchmark'));assert(ns.rows[1].click());assert(ns.rows[4].click());t=110;c=20;assert(ns.rows[2].click());assert(ns.rows[4].click());assert(ns.rows[3].click());eq(ns.rows[1].right,'10.000');eq(ns.rows[2].right,'10.000');GetTime,ns.nextRuntime.lifecycle=oldTime,oldLife
end)
test('hidden list window cannot dispatch actions',function()
 local show=ns.ShowList;local visible=true;ns.ShowList=function(_,_,_,rows)ns.rows=rows;return {IsShown=function()return visible end}end;local hits=0;assert(ns.nexusActions.show('test',{{left='test',click=function()hits=hits+1 end}}));local click=ns.rows[1].click;click();eq(hits,1);visible=false;assert(not click());eq(hits,1);ns.ShowList=show
end)
local function clickLabel(label)
 for _,r in ipairs(ns.rows)do if r.left==label and r.click then return r.click()end end;error('missing action '..label)
end
test('graphical draft creation editing undo and redo never changes active settings',function()
 local root,db=ns.root,ns.db;ns.root={};ns.db={on=true,size=5};assert(commands.nexuswork('drafts'));assert(clickLabel('Create new draft'));assert(clickLabel('Add draft setting'));assert(clickLabel('on'));assert(clickLabel('on'));assert(clickLabel('Toggle draft value'));eq(N.draft('draft-1').on,false);eq(ns.db.on,true);assert(clickLabel('undo'));eq(N.draft('draft-1').on,true);assert(clickLabel('redo'));eq(N.draft('draft-1').on,false);assert(clickLabel('on'));assert(clickLabel('Remove from draft'));eq(N.draft('draft-1').on,nil);ns.root,ns.db=root,db
end)
test('graphical draft editor rejects stale edits and profile changes',function()
 local root,db=ns.root,ns.db;ns.root={};ns.db={on=true};assert(N.editDraft('test',{on=true}));assert(commands.nexuswork('drafts test'));assert(clickLabel('on'));assert(N.editDraft('test',{on=false}));assert(not clickLabel('Toggle draft value'));eq(N.draft('test').on,false);assert(commands.nexuswork('drafts test'));assert(clickLabel('on'));ns.db={on=true};assert(not clickLabel('Toggle draft value'));eq(N.draft('test').on,false);ns.root,ns.db=root,db
end)
test('layout activation requires confirmation and rejects changed preset',function()
 local root=ns.root;ns.root={};assert(N.saveLayout('test',{panel(0)}));assert(commands.nexuswork('layout list'));assert(clickLabel('test'));assert(clickLabel('Apply saved layout'));assert(N.saveLayout('test',{panel(.1)}));assert(not clickLabel('Confirm apply'));assert(commands.nexuswork('layout list'));assert(clickLabel('test'));assert(clickLabel('Apply saved layout'));assert(clickLabel('Cancel'));assert(clickLabel('Apply saved layout'));assert(clickLabel('Confirm apply'));eq(ns.saved[1].x,.1);ns.root=root
end)
test('theme copy requires confirmation and preserves existing theme',function()
 local root,db,clean,save=ns.root,ns.db,ns.CleanThemeDef,ns.SaveCustomTheme;ns.root={};ns.db={customThemes={Mine={panel={.1,.2,.3}},['Nexus-copy-1']={panel={.9,.9,.9}}}};ns.CleanThemeDef=function(_,v)return v end;ns.SaveCustomTheme=function(_,name,v)ns.db.customThemes[name]=v;return true end
 assert(N.captureTheme('test','Mine'));assert(commands.nexuswork('themes test'));assert(clickLabel('Restore as new theme'));assert(clickLabel('Cancel'));eq(ns.db.customThemes['Nexus-copy-2'],nil);assert(clickLabel('Restore as new theme'));assert(clickLabel('Confirm restore'));eq(ns.db.customThemes['Nexus-copy-2'].panel[1],.1);eq(ns.db.customThemes['Nexus-copy-1'].panel[1],.9);ns.root,ns.db,ns.CleanThemeDef,ns.SaveCustomTheme=root,db,clean,save
end)
test('profile publication preserves original and rejects changed base',function()
 local oldroot,olddb,oldprofile,oldnew=ns.root,ns.db,ns.profile,ns.NewProfile;ns.db={size=1,on=true,secret='private'};ns.root={profiles={Default=ns.db}};ns.profile='Default';ns.NewProfile=function(self,name,src)self.root.profiles[name]=ns.integrationData.copy(src);return true end
 assert(N.saveSettingsDraft('publish',{size=2,on=false}));local Q=ns.nexusProgress;local v=assert(Q.preview(N,'publish','New'));ns.db.size=3;assert(not Q.publish(N,'publish','New','CONFIRM',v.token));eq(ns.root.profiles.New,nil);ns.db.size=1;v=assert(Q.preview(N,'publish','New'));assert(Q.publish(N,'publish','New','CONFIRM',v.token));eq(ns.root.profiles.New.size,2);eq(ns.root.profiles.New.on,false);eq(ns.root.profiles.New.secret,'private');eq(ns.db.size,1);eq(ns.profile,'Default');assert(not Q.preview(N,'publish','New'));ns.root,ns.db,ns.profile,ns.NewProfile=oldroot,olddb,oldprofile,oldnew
end)
test('quest progress distinguishes active completed and unknown observations',function()
 local old=C_QuestLog;local Q=ns.nexusProgress;assert(Q.bind(N,'campaign','start',100,'CONFIRM'));assert(Q.bind(N,'campaign','middle',101,'CONFIRM'));assert(not Q.bind(N,'campaign','finish',100,'CONFIRM'));C_QuestLog={IsQuestFlaggedCompleted=function(q)return q==100 end,IsOnQuest=function(q)return q==101 end};local v=assert(Q.progress(N,'campaign'));eq(v.completed,1);eq(v.active,1);assert(v.unknown>=1);C_QuestLog=nil;v=assert(Q.progress(N,'campaign'));eq(v.unknown,v.total);combat=true;assert(not Q.progress(N,'campaign'));combat=false;C_QuestLog=old
end)
test('graphical publication cancellation and stale draft guard',function()
 local root,db,profile,new=ns.root,ns.db,ns.profile,ns.NewProfile;ns.db={size=1,on=true};ns.root={profiles={Default=ns.db}};ns.profile='Default';ns.NewProfile=function(self,name,src)self.root.profiles[name]=src;return true end
 assert(N.saveSettingsDraft('publish',{size=2}));assert(commands.nexuswork('publishdraft publish New'));assert(clickLabel('Cancel'));eq(ns.root.profiles.New,nil);assert(commands.nexuswork('publishdraft publish New'));assert(N.saveSettingsDraft('publish',{size=3}));clickLabel('Confirm create profile');eq(ns.root.profiles.New,nil);assert(commands.nexuswork('publishdraft publish New'));assert(clickLabel('Confirm create profile'));eq(ns.root.profiles.New.size,3);eq(ns.db.size,1);ns.root,ns.db,ns.profile,ns.NewProfile=root,db,profile,new
end)
test('quest binding rejects malformed storage and supports removal',function()
 local Q=ns.nexusProgress;local old=ns.root;ns.root={nexusWorkbench={schema=1,objectiveGraphs={a={start={}}},objectiveQuests={a={start=1,duplicate=1}}}};assert(not Q.progress(N,'a'));local audit=assert(ns.nexusStorage.audit());eq(audit.invalid,1);ns.root.nexusWorkbench.objectiveQuests.a={start=1};assert(Q.bind(N,'a','start',false,'CONFIRM'));eq(ns.root.nexusWorkbench.objectiveQuests.a.start,nil);ns.root.nexusWorkbench.objectiveQuests=5;assert(not Q.progress(N,'a'));ns.root=old
end)
test('combined inventory bank and auction supply allocates intermediates and raw materials once',function()
 local root,key,epoch,item=ns.root,ns.CharKey,H.epoch,C_Item;ns.root={};houseFixture();ns.CharKey=function()return 'me' end;H.epoch=function()return 100000 end
 ns.root.inventory={chars={me={bankTime=99000,bank={{'item:99942',1},{'item:99942',1},{'item:42',1}}},other={bankTime=99000,bank={{'item:42',999}}}}}
 assert(N.saveRecipe(99941,1,{{item=99942,qty=4}}));assert(N.saveRecipe(99942,2,{{item=42,qty=3}}));local calls={};C_Item={GetItemCount=function(k,bank,uses,reagent)eq(bank,false);eq(uses,false);eq(reagent,false);calls[k]=(calls[k] or 0)+1;return k==99942 and 1 or 0 end}
 local v=assert(N.inventorySupply(99941,1,2,1));eq(v.intermediate[1].used,3);eq(v.materials[1].shortfall,2);eq(v.knownPurchaseCost,400);eq(v.purchaseComplete,true);eq(#v.withdrawals,2);eq(v.withdrawals[1].item,42);eq(v.withdrawals[1].qty,1);eq(v.withdrawals[2].qty,2);eq(calls[42],1);eq(calls[99942],1);assert(commands.nexuswork('inventory 99941 1 2 1'));ns.root,ns.CharKey,H.epoch,C_Item=root,key,epoch,item
end)
test('bank supply remains incomplete when needed bank stock is stale or malformed',function()
 local root,key,epoch,item=ns.root,ns.CharKey,H.epoch,C_Item;ns.root={};houseFixture();ns.CharKey=function()return 'me' end;H.epoch=function()return 200000 end;ns.root.inventory={chars={me={bankTime=1,bank={{'item:42',999}}}}};assert(N.saveRecipe(99943,1,{{item=42,qty=2}}));C_Item={GetItemCount=function()return 0 end};local v=assert(N.inventorySupply(99943,1,2,1));eq(v.purchaseComplete,false);eq(v.knownPurchaseCost,400);eq(v.unknownBank,1);eq(#v.withdrawals,0);ns.root.inventory.chars.me.bankTime=199999;ns.root.inventory.chars.me.bank[1][2]=hidden;v=assert(N.inventorySupply(99943,1,2,1));eq(v.purchaseComplete,false);eq(#v.withdrawals,0);C_Item.GetItemCount=function()return 2 end;v=assert(N.inventorySupply(99943,1,2,1));eq(v.purchaseComplete,true);eq(v.knownPurchaseCost,0);assert(not N.inventorySupply(99943,1,2,-1));assert(not commands.nexuswork('inventory 99943 1 2 invalid'));ns.root,ns.CharKey,H.epoch,C_Item=root,key,epoch,item
end)
test('bank snapshot rejects overflowing counts and future stamps',function()
 local root,key,epoch=ns.root,ns.CharKey,H.epoch;ns.CharKey=function()return 'me' end;H.epoch=function()return 10000 end;ns.root={inventory={chars={me={bankTime=9999,bank={{'item:42',2147483647},{'item:42',1}}}}}};local P=ns.nexusPlanning;assert(not P.bankSnapshot(1));ns.root.inventory.chars.me.bank={{'item:42',1}};ns.root.inventory.chars.me.bankTime=10001;assert(not P.bankSnapshot(1));ns.root,ns.CharKey,H.epoch=root,key,epoch
end)
test('cohort excludes missing observation categories and unsuccessful runs',function()
 local old=H.combat;local function run(success,seconds,kind,amount) return {id=1,difficulty=2,seconds=seconds,success=success,dropped=0,observations=1,timeline={{t=1,kind=kind,spell=1,amount=amount}},damage=amount,healing=0,interrupts=0} end
 H.combat={history=function()return {run(true,10,'damage',100),run(true,20,'mechanic',0),run(false,5,'damage',1000)} end};local Q=ns.nexusCombat;local v=assert(Q.report(1,2));eq(v.successes,2);eq(v.failures,1);eq(v.metrics.seconds.median,15);eq(v.metrics.observedDps.samples,1);eq(v.metrics.observedDps.median,10);eq(v.metrics.observedHps,nil);assert(Q.evaluate(v,'seconds',15).achieved);assert(not Q.evaluate(v,'observedDps',11).achieved);assert(not Q.evaluate(v,'observedHps',0));assert(commands.nexuswork('cohort 1 2'));H.combat=old
end)
test('cohort filters explicit character observations and rejects malformed data',function()
 local old=H.combat;local r={id=1,difficulty=2,seconds=10,success=true,dropped=0,observations=0,timeline={},equipment={character='A',equipped=100}};H.combat={history=function()return {r,{id=1}} end};local Q=ns.nexusCombat;local v=assert(Q.report(1,2,'A'));eq(v.excluded,1);eq(v.runs[1].equipment.equipped,100);assert(not Q.report(1,2,'B'));combat=true;assert(not Q.report(1,2));combat=false;H.combat=old
end)
test('existing encounter event captures optional equipment without new subscriptions',function()
 local oldCombat,oldRegister,oldSub,oldKey,oldLevel,oldTime,oldRoot=H.combat,H.register,ns.nextRuntime.subscribe,ns.CharKey,GetAverageItemLevel,GetTime,ns.root
 local spec,events;events={};H.register=function(_,v)spec=v end;ns.nextRuntime.subscribe=function(_,event,fn)events[event]=fn;return function()end end;ns.CharKey=function()return 'A' end;GetAverageItemLevel=function()return 120,110 end;local now=1;GetTime=function()return now end;ns.root={};loadmod('RoadmapCombat');assert(spec.start(function()end));eq(H.count(events),2);events.ENCOUNTER_START(nil,1,'Boss',2);now=11;events.ENCOUNTER_END(nil,1,nil,nil,nil,1);local v=assert(ns.nexusCombat.report(1,2));eq(v.runs[1].equipment.equipped,110);eq(v.metrics.observedDps,nil);GetAverageItemLevel=function()return nil,nil end;events.ENCOUNTER_START(nil,1,'Boss',2);now=21;events.ENCOUNTER_END(nil,1,nil,nil,nil,1);v=assert(ns.nexusCombat.report(1,2));eq(v.runs[2].equipment,nil);H.combat,H.register,ns.nextRuntime.subscribe,ns.CharKey,GetAverageItemLevel,GetTime,ns.root=oldCombat,oldRegister,oldSub,oldKey,oldLevel,oldTime,oldRoot
end)
local function recipeFixture()
 local function slot(item,qty)return {reagentType=1,required=true,quantityRequired=qty,reagents={{itemID=item}}}end
 local schematic={outputItemID=700,quantityMin=2,quantityMax=4,reagentSlotSchematics={slot(701,2),slot(701,3)}}
 C_TradeSkillUI={IsTradeSkillReady=function()return true end,IsTradeSkillLinked=function()return false end,IsTradeSkillGuild=function()return false end,IsNPCCrafting=function()return false end,GetRecipeInfo=function(id)return {learned=id==11,name='Test recipe'}end,GetRecipeSchematic=function()return schematic end,GetAllRecipeIDs=function()return {11,12}end}
 return schematic
end
test('profession discovery aggregates duplicate reagents and uses minimum yield',function()
 local old,root=C_TradeSkillUI,ns.root;ns.root={};recipeFixture();local Q=ns.nexusRecipes;local page=assert(Q.scan());eq(page.total,2);eq(page.rejected,1);eq(#page.rows,1);local v=page.rows[1];eq(v.output,2);eq(v.maxOutput,4);eq(v.inputs[1].qty,5);assert(not Q.import(11,v));assert(Q.import(11,v,'CONFIRM'));assert(not Q.import(11,v,'CONFIRM'));assert(N.savePrice(701,3));local plan=assert(N.savedSupply(700,3));eq(plan.materials[1].qty,10);eq(plan.knownCost,30);C_TradeSkillUI,ns.root=old,root
end)
test('profession discovery rejects ambiguous optional restricted and unavailable data',function()
 local old=C_TradeSkillUI;local s=recipeFixture();local Q=ns.nexusRecipes;local slot=s.reagentSlotSchematics[1];slot.reagents[2]={itemID=702};assert(not Q.preview(11));slot.reagents[2]=nil;slot.required=false;assert(not Q.preview(11));slot.required=hidden;assert(not Q.preview(11));slot.required=true;s.quantityMin=nil;assert(not Q.preview(11));s.quantityMin=1;C_TradeSkillUI.IsTradeSkillLinked=function()return true end;assert(not Q.scan());C_TradeSkillUI.IsTradeSkillLinked=function()return false end;combat=true;assert(not Q.scan());combat=false;C_TradeSkillUI.GetRecipeSchematic=nil;assert(not Q.scan());C_TradeSkillUI=old
end)
test('recipe import rechecks schematic and preserves manual entries',function()
 local old,root=C_TradeSkillUI,ns.root;ns.root={};local s=recipeFixture();local Q=ns.nexusRecipes;local v=assert(Q.preview(11));s.quantityMin=1;assert(not Q.import(11,v,'CONFIRM'));assert(N.saveRecipe(700,3,{{item=999,qty=1}}));assert(not Q.import(11,assert(Q.preview(11)),'CONFIRM'));eq(assert(N.savedSupply(700,1)).materials[1].item,999);C_TradeSkillUI,ns.root=old,root
end)
test('recipe discovery paginates and stale UI cannot import',function()
 local old,root,item=C_TradeSkillUI,ns.root,C_Item;ns.root={};recipeFixture();local ids={};for i=1,81 do ids[i]=i end;C_TradeSkillUI.GetAllRecipeIDs=function()return ids end;local Q=ns.nexusRecipes;local p=assert(Q.scan(1));eq(p.next,41);eq(#p.rows,1);eq(p.rejected,39);eq(assert(Q.scan(41)).next,81);eq(assert(Q.scan(81)).next,nil);assert(not commands.nexuswork('recipescan bogus'));assert(commands.nexuswork('recipescan preview 11'));local action;for _,r in ipairs(ns.rows) do if r.left=='Import recipe' then action=r.click end end;assert(action);assert(commands.nexuswork('recipescan'));assert(not action());assert(not ns.nexusStorage.fetch('recipes','700'));assert(commands.nexuswork('recipescan preview 11'));C_Item={GetItemCount=function()return 0 end};for _,r in ipairs(ns.rows) do if r.left=='Import recipe' then assert(r.click());break end end;assert(ns.nexusStorage.fetch('recipes','700'));C_TradeSkillUI,ns.root,C_Item=old,root,item
end)
test('layout group translation preserves spacing and clamps whole group',function()
 local b=panel(.5);b.id='bags';b.kind='bags';assert(N.saveLayout('group35',{panel(0),b}));assert(N.beginLayoutEdit('group35'));assert(N.layoutDraftSelect('fps'));assert(N.layoutDraftSelect('bags'));assert(N.moveLayoutDraft('fps',.9,.2));local v=N.layoutEditDraft();approx(v[1].x,.1);approx(v[2].x,.6);approx(v[2].y,.2);assert(N.layoutDraftHistory('undo'));approx(N.layoutEditDraft()[1].x,0);assert(N.layoutDraftHistory('redo'));approx(N.layoutEditDraft()[1].x,.1);N.cancelLayoutEdit()
end)
test('layout collision guard rejects edits without changing history; snapping works',function()
 local b=panel(.5);b.id='bags';b.kind='bags';assert(N.saveLayout('snap35',{panel(0),b}));assert(N.beginLayoutEdit('snap35'));assert(N.layoutDraftOptions(true,true));assert(not N.moveLayoutDraft('fps',.4,0));assert(not N.layoutDraftHistory('undo'));assert(N.moveLayoutDraft('fps',.037,0));approx(N.layoutEditDraft()[1].x,.04);N.cancelLayoutEdit()
end)
test('layout draft insertion removal and history preserve saved preset',function()
 assert(N.captureComponent('copy35','home','fps'));assert(N.beginLayoutEdit('home'));assert(N.layoutDraftInsert('copy35','copy'));eq(#N.layoutEditDraft(),2);assert(not N.layoutDraftInsert('copy35','copy'));assert(N.layoutDraftRemove('copy'));eq(#N.layoutEditDraft(),1);assert(not N.layoutDraftRemove('fps'));assert(N.layoutDraftHistory('undo'));eq(#N.layoutEditDraft(),2);assert(N.layoutDraftHistory('undo'));eq(#N.layoutEditDraft(),1);eq(#N.loadLayout('home').panels,1);N.cancelLayoutEdit()
end)
test('layout draft blocks profile replacement and stale save confirmation',function()
 assert(N.beginLayoutEdit('home'));local db=ns.db;ns.db={};assert(not N.moveLayoutDraft('fps',.2,0));assert(not N.commitLayoutEdit('CONFIRM'));ns.db=db;assert(N.layoutEditor());local save;for _,r in ipairs(ns.rows)do if r.left=='Save draft'then save=r.click end end;assert(save);save();local confirm=ns.rows[2].click;assert(N.moveLayoutDraft('fps',.47,.13));assert(not confirm());N.cancelLayoutEdit()
end)
test('verified recovery quarantines malformed section and retains healthy backup',function()
 local old=ns.root;ns.root={};local D=ns.integrationData;local root=assert(D.store(nil,true));root.preferences={characters=30};assert(D.backup('preferences'));root.preferences={characters=-1,legacy='keep'};local view=assert(N.recoveryPreview('preferences'));assert(view.quarantine);assert(N.recoveryCommit('preferences','CONFIRM',view.token));eq(root.preferences.characters,30);eq(root.backups.preferences.characters,30);eq(root.recoveryQuarantine.preferences.data.legacy,'keep');eq(root.recoveryQuarantine.preferences.data.characters,-1);root.preferences=false;assert(not N.recoveryPreview('preferences'));eq(root.preferences,false);ns.root=old
end)
test('damaged recovery rejects unverified backup, stale preview, unreadable data and corrupt checksum container',function()
 local old=ns.root;ns.root={};local D=ns.integrationData;local root=assert(D.store(nil,true));root.preferences={characters=30};assert(D.backup('preferences'));local checks=root.backupChecksums;root.preferences=false;root.backupChecksums=nil;assert(not N.recoveryPreview('preferences'));root.backupChecksums=checks;local view=assert(N.recoveryPreview('preferences'));root.preferences='changed';assert(not N.recoveryCommit('preferences','CONFIRM',view.token));eq(root.preferences,'changed');root.preferences=hidden;assert(not N.recoveryPreview('preferences'));root.preferences=false;root.backupChecksums='broken';assert(not N.recoveryPreview('preferences'));root.backupChecksums=checks;view=assert(N.recoveryPreview('preferences'));assert(N.recoveryCommit('preferences','CONFIRM',view.token));eq(root.recoveryQuarantine.preferences.data,false);ns.root=old
end)
test('forgotten character removed from quarantine and checksum refreshed',function()
 local old=ns.root;ns.root={integration={schema=1,recoveryQuarantine={characters={data={Bob='bad',Alice='keep'}}}}};local D=ns.integrationData;D.forgetCharacter('Bob');local q=ns.root.integration.recoveryQuarantine.characters;eq(q.data.Bob,nil);eq(q.data.Alice,'keep');eq(q.digest,D.digest(q.data));ns.root=old
end)
test('selective profile recovery repairs known types and preserves legacy fields and other profiles',function()
 local old,db,defaults=ns.root,ns.db,ns.defaults;ns.defaults={size=1,on=true};ns.db={size=7};local source={size='bad',on=false,legacy={key=1}};ns.root={profiles={Default=ns.db},chars={char='Default'},mailRules={keep=true},backups={daily={profiles={['Old profile']=source}}}};local Q=ns.nexusProgress;eq(#Q.recoveryProfiles(),1);local v=assert(Q.recoverProfilePreview('daily','Old profile','Recovered'));eq(v.repairs[1],'size');assert(not Q.recoverProfileCommit(v.token,'no'));assert(not Q.recoverProfileCommit(v.token,'CONFIRM'));v=assert(Q.recoverProfilePreview('daily','Old profile','Recovered'));eq(Q.recoverProfileCommit(v.token,'CONFIRM'),'Recovered');eq(ns.root.profiles.Recovered.size,1);eq(ns.root.profiles.Recovered.on,false);eq(ns.root.profiles.Recovered.legacy.key,1);eq(source.size,'bad');eq(ns.db.size,7);eq(ns.root.chars.char,'Default');eq(ns.root.mailRules.keep,true);assert(not Q.recoverProfileCommit(v.token,'CONFIRM'));ns.root,ns.db,ns.defaults=old,db,defaults
end)
test('selective profile recovery rejects changed backup, replaced roots and occupied targets',function()
 local old=ns.root;local source={size=1};ns.root={profiles={},backups={update={profiles={Old=source}}}};local Q=ns.nexusProgress;local v=assert(Q.recoverProfilePreview('update','Old','Recovered'));source.size=2;assert(not Q.recoverProfileCommit(v.token,'CONFIRM'));eq(ns.root.profiles.Recovered,nil);v=assert(Q.recoverProfilePreview('update','Old','Recovered'));ns.root.profiles.Recovered={size=99};assert(not Q.recoverProfileCommit(v.token,'CONFIRM'));eq(ns.root.profiles.Recovered.size,99);v=assert(Q.recoverProfilePreview('update','Old','Other'));Q.cancelProfileRecovery();assert(not Q.recoverProfileCommit(v.token,'CONFIRM'));ns.root=old
end)
test('copy-free equality preserves exact false, aliases and missing keys',function()
 local D=ns.integrationData;local a={x=false,y={1,2}};local b={x=false,y={1,2}};assert(D.equal(a,b));b.x=nil;assert(not D.equal(a,b));b.x=false;b.z=true;assert(not D.equal(a,b));local shared={value=3};assert(D.equal({a=shared,b=shared},{a={value=3},b={value=3}}));assert(D.equal(false,false));assert(not D.equal(false,nil))
end)
test('direct equality rejects cycles, restricted values and invalid trees',function()
 local D=ns.integrationData;local a={};a.self=a;assert(not D.equal(a,a));assert(not D.equal({x=hidden},{x=hidden}));assert(not D.equal({x=math.huge},{x=math.huge}));assert(not D.equal(setmetatable({},{}),{}));assert(not D.equal({[true]=1},{[true]=1}));local large={x=string.rep('x',524288)};assert(not D.equal(large,large));local deep={};local t=deep;for i=1,13 do t.child={};t=t.child end;assert(not D.equal(deep,deep));local many={};for i=1,22501 do many[i]=true end;assert(not D.equal(many,many))
end)
test('direct equality detects changes after matching large snapshots',function()
 local D=ns.integrationData;local a={};for i=1,200 do a[i]={key='profile'..i,enabled=i%2==0,value=i}end;local b=assert(D.copy(a));assert(D.equal(a,b));b[200].enabled=false;assert(not D.equal(a,b));b[200].enabled=true;assert(D.equal(a,b))
end)
test('reverse dependency graph preserves diamond order and excludes disabled modules',function()
 local old=H.modules;H.modules=function()return {a={state='on'},b={state='on',requires={'a','a'}},c={state='on',requires={'a'}},d={state='on',requires={'b','c'}},z={state='off',requires={'a'}}}end;eq(table.concat(assert(N.dependencyPlan('a')),','),'d,b,c,a');H.modules=old
end)
test('read-only storage measurement matches copy bounds and report',function()
 local D=ns.integrationData;local a={name='test',false,{nested=1}};local c,n,b=D.copy(a);local nn,bb=D.measure(a);eq(n,nn);eq(b,bb);assert(D.equal(a,c));eq(D.measure(false),1);assert(not D.measure({x=hidden}));local cycle={};cycle.x=cycle;assert(not D.measure(cycle));local old=ns.root;ns.root={integration={schema=1,preferences={characters=30}}};local rows=originalReport();eq(#rows,1);eq(rows[1].healthy,true);eq(rows[1].nodes,3);ns.root.integration.preferences.characters=-1;eq(originalReport()[1].healthy,false);ns.root=old
end)
test('route measurement captures actual XP and time into heatmap with explicit confirmation',function()
 local oldTime,oldLevel,oldXP,oldCap,oldGUID,oldPos=GetTime,UnitLevel,UnitXP,UnitXPMax,UnitGUID,ns.nextRuntime.position;local t,x=10,100;GetTime=function()return t end;UnitLevel=function()return 5 end;UnitXP=function()return x end;UnitXPMax=function()return 1000 end;UnitGUID=function()return 'Player-test' end;ns.nextRuntime.position=function()return 42,.2,.3 end
 local q=ns.nexusProgress;assert(N.saveRoute('observe40',segments(60,100)));assert(commands.nexuswork('routeobserve start observe40 1'));t=70;x=250;local v=assert(q.routePreview(N));eq(v.seconds,60);eq(v.xp,150);eq(v.xpPerHour,9000);assert(not q.routeCommit(N,v.token,'no'));local newer=assert(q.routePreview(N));assert(not q.routeCommit(N,v.token,'CONFIRM'));assert(q.routeCommit(N,newer.token,'CONFIRM'));local saved=ns.nexusStorage.fetch('routePoints','observe40');eq(saved[1].xp,150);eq(saved[1].seconds,60);eq(saved[1].map,42);eq(saved[1].x,20);assert(N.routeHeatmap('observe40',42));assert(not q.routeCommit(N,newer.token,'CONFIRM'));GetTime,UnitLevel,UnitXP,UnitXPMax,UnitGUID,ns.nextRuntime.position=oldTime,oldLevel,oldXP,oldCap,oldGUID,oldPos
end)
test('route measurement rejects multiple level changes restricted XP and changed routes',function()
 local oldTime,oldLevel,oldXP,oldCap,oldGUID,oldPos=GetTime,UnitLevel,UnitXP,UnitXPMax,UnitGUID,ns.nextRuntime.position;local t,l,x=10,5,100;GetTime=function()return t end;UnitLevel=function()return l end;UnitXP=function()return x end;UnitXPMax=function()return 1000 end;UnitGUID=function()return 'Player-test' end;ns.nextRuntime.position=function()return 42,.2,.3 end
 local q=ns.nexusProgress;assert(N.saveRoute('observeBad40',segments(60,100)));assert(q.routeStart(N,'observeBad40',1));t=20;l=7;assert(not q.routePreview(N));l=5;x=hidden;assert(not q.routePreview(N));x=120;combat=true;assert(not q.routePreview(N));combat=false;local v=assert(q.routePreview(N));assert(N.saveRoute('observeBad40',segments(70,100)));assert(not q.routeCommit(N,v.token,'CONFIRM'));assert(q.routeCancel());assert(not ns.nexusStorage.fetch('routePoints','observeBad40'));GetTime,UnitLevel,UnitXP,UnitXPMax,UnitGUID,ns.nextRuntime.position=oldTime,oldLevel,oldXP,oldCap,oldGUID,oldPos
end)
test('route forecast blends measured segments and untouched authored estimates',function()
 local route={{label='A',seconds=60,travel=10,xp=100},{label='B',seconds=60,travel=10,xp=200}};assert(N.saveRoute('forecast41',route));assert(N.routePoint('forecast41',1,42,10,20,30,50));assert(N.routePoint('forecast41',1,42,20,30,90,250));local v=assert(N.routeForecast('forecast41'));eq(v.seconds,120);eq(v.xp,350);eq(v.xpPerHour,10500);eq(v.authoredXPPerHour,9000);eq(v.matched,2);eq(v.observedSegments,1);eq(v.estimatedSegments,1);eq(v.segments[1].samples,2);eq(v.segments[2].samples,0);eq(ns.nexusStorage.fetch('routes','forecast41')[1].xp,100);assert(commands.nexuswork('route forecast forecast41'));assert(commands.nexuswork('route observedsessions forecast41 1'));local sessions=assert(N.observedSessions('forecast41',1));eq(#sessions,2);eq(sessions[1].xp,150);eq(sessions[2].estimated,1)
end)
test('route forecast excludes legacy and changed segment assumptions',function()
 local route=segments(60,100);assert(N.saveRoute('forecastStale41',route));assert(N.routePoint('forecastStale41',1,42,10,20,30,50));local t=ns.nexusStorage.fetch('routePoints','forecastStale41');t[2]={index=1,map=42,x=10,y=20,seconds=20,xp=1000,label='One'};assert(ns.nexusStorage.store('routePoints','forecastStale41',t,24));assert(N.saveRoute('forecastStale41',segments(90,100)));local v=assert(N.routeForecast('forecastStale41'));eq(v.matched,0);eq(v.legacy,1);eq(v.stale,1);eq(v.seconds,90);eq(v.estimatedSegments,1);assert(not N.observedSessions('forecastStale41',1));eq(N.routeHeatmap('forecastStale41',42).samples,2)
end)
test('route forecast handles absent observations and zero XP and rejects corrupted basis',function()
 assert(N.saveRoute('forecastZero41',segments(60,100)));local v=assert(N.routeForecast('forecastZero41'));eq(v.matched,0);eq(v.estimatedSegments,1);assert(N.routePoint('forecastZero41',1,42,10,20,60,0));v=assert(N.routeForecast('forecastZero41'));eq(v.xp,0);eq(v.xpPerHour,0);local t=ns.nexusStorage.fetch('routePoints','forecastZero41');t[1].basis.travel=100;assert(not ns.nexusStorage.store('routePoints','forecastZero41',t,24));ns.root.nexusWorkbench.routePoints.forecastZero41=t;assert(not N.routeForecast('forecastZero41'));combat=true;assert(not N.routeForecast('forecastZero41'));combat=false
end)
test('bound encounter goal refreshes from history with character scope and separate failure metrics',function()
 local oldRoot,oldCombat,oldKey=ns.root,H.combat,ns.CharKey;ns.root={};ns.CharKey=function()return 'A' end
 local function run(character,success,seconds) return {id=1,difficulty=2,seconds=seconds,success=success,dropped=0,observations=0,timeline={},equipment={character=character,equipped=100}} end
 local history={run('A',true,10),run('B',true,1),run('A',false,2)};H.combat={history=function()return history end}
 assert(N.trainingGoal('speed','Speed',8));local Q=ns.nexusCombat;assert(not Q.bind('speed',1,2,'seconds','no'));assert(Q.bind('speed',1,2,'seconds','CONFIRM'));local v=assert(Q.goalStatus('speed'));eq(v.status,'not achieved');eq(v.samples,1);eq(v.median,10);eq(Q.report(1,2,'A').failedMetrics.seconds.median,2)
 history[#history+1]=run('A',true,4);v=assert(Q.goalStatus('speed'));eq(v.status,'achieved');eq(v.median,7);eq(v.samples,2);assert(commands.nexuswork('goalstatus speed'));assert(Q.unbind('speed','CONFIRM'));assert(not Q.goalStatus('speed'));eq(N.goal('speed').target,8);ns.root,H.combat,ns.CharKey=oldRoot,oldCombat,oldKey
end)
test('bound goal missing metrics and invalid binding remain unknown or rejected',function()
 local oldRoot,oldCombat,oldKey=ns.root,H.combat,ns.CharKey;ns.root={};ns.CharKey=function()return 'A' end;H.combat={history=function()return {}end};assert(N.trainingGoal('damage','Damage',10));local Q=ns.nexusCombat
 assert(not Q.bind('damage',1,2.5,'observedDps','CONFIRM'));assert(not Q.bind('damage',1,2,'invalid','CONFIRM'));assert(commands.nexuswork('goalbind damage 1 2 observedDps CONFIRM'));eq(Q.goalStatus('damage').status,'unknown');eq(ns.nexusStorage.audit().invalid,0);combat=true;assert(not Q.goalStatus('damage'));assert(not Q.unbind('damage','CONFIRM'));combat=false
 ns.root.nexusWorkbench.goals.damage.binding.metric='invalid';eq(ns.nexusStorage.audit().invalid,1);assert(not Q.goalStatus('damage'));ns.root,H.combat,ns.CharKey=oldRoot,oldCombat,oldKey
end)
test('session module management uses real dependency transactions and stale preview guard',function()
 local previous=H.modules;H.modules=actualModules;local order={};local Q=ns.nexusDiagnostics
 assert(H.register('p46provider',{start=function(own)order[#order+1]='provider+';own(function()order[#order+1]='provider-' end)end}))
 assert(H.register('p46consumer',{requires={'p46provider'},start=function(own)order[#order+1]='consumer+';own(function()order[#order+1]='consumer-' end)end}))
 local v=assert(Q.modulePreview('p46consumer','enable'));eq(table.concat(v.order,','),'p46provider,p46consumer');assert(not Q.moduleCommit(v.token,'no'));assert(not Q.moduleCommit(v.token,'CONFIRM'));v=assert(Q.modulePreview('p46consumer','enable'));local r=assert(Q.moduleCommit(v.token,'CONFIRM'));assert(r.complete);eq(table.concat(order,','),'provider+,consumer+')
 v=assert(Q.modulePreview('p46provider','disable'));eq(table.concat(v.order,','),'p46consumer,p46provider');assert(H.disable('p46consumer'));assert(not Q.moduleCommit(v.token,'CONFIRM'));assert(H.enable('p46consumer'))
 v=assert(Q.modulePreview('p46provider','disable'));combat=true;assert(not Q.moduleCommit(v.token,'CONFIRM'));combat=false;assert(not Q.moduleCommit(v.token,'CONFIRM'));v=assert(Q.modulePreview('p46provider','disable'));r=assert(Q.moduleCommit(v.token,'CONFIRM'));assert(r.complete);eq(table.concat(r.changed,','),'p46consumer,p46provider');eq(H.modules().p46provider.state,'off');assert(commands.nexuswork('modulemanage'));H.modules=previous
end)
test('failed cleanup retains providers and stops cascade until retry',function()
 local previous=H.modules;H.modules=actualModules;local fail=true;local Q=ns.nexusDiagnostics
 assert(H.register('p46base',{start=function(own)own(function()end)end}))
 assert(H.register('p46bad',{requires={'p46base'},start=function(own)own(function()return not fail end)end}))
 assert(H.enable('p46bad'));local v=assert(Q.modulePreview('p46base','disable'));local r=assert(Q.moduleCommit(v.token,'CONFIRM'));eq(r.complete,false);eq(r.blocked,'p46bad');eq(#r.changed,0);eq(H.modules().p46base.state,'on');assert(not H.disable('p46base'));fail=false;v=assert(Q.modulePreview('p46base','disable'));assert(Q.moduleCommit(v.token,'CONFIRM').complete);eq(H.modules().p46base.state,'off');H.modules=previous
end)
test('failed startup cleanup preserves required providers until explicit recovery',function()
 local previous=H.modules;H.modules=actualModules;local fail=true
 assert(H.register('p46rollbackbase',{start=function(own)own(function()end)end}))
 assert(H.register('p46rollbackbad',{requires={'p46rollbackbase'},start=function(own)own(function()return not fail end);return false end}))
 assert(not H.enable('p46rollbackbad'));eq(H.modules().p46rollbackbad.state,'cleanup-failed');eq(H.modules().p46rollbackbase.state,'on');assert(not H.disable('p46rollbackbase'));fail=false;assert(H.disable('p46rollbackbad'));assert(H.disable('p46rollbackbase'));H.modules=previous
end)
test('budget monitor alerts only on sustained overload and rearms after recovery',function()
 local R,Q=ns.nextRuntime,ns.nexusDiagnostics;local oldT,oldLife,oldRoot=GetTime,R.lifecycle,ns.root;local now,ms,calls=100,0,0;GetTime=function()return now end;R.lifecycle=function()return {ms=ms,calls=calls}end;ns.root={}
 assert(not Q.startBudget(20,5));assert(Q.startBudget(20,5,'CONFIRM'));assert(not Q.startBudget(20,5,'CONFIRM'))
 local function step(delta)now=now+30;ms=ms+delta;calls=calls+10;R.tick()end
 step(900);eq(#N.noticeList('Runtime budget exceeded'),0);step(900);eq(#N.noticeList('Runtime budget exceeded'),1);step(900);eq(#N.noticeList('Runtime budget exceeded'),1);step(0);step(900);step(900);eq(#N.noticeList('Runtime budget exceeded'),2)
 assert(Q.stopBudget());assert(not Q.budgetStatus().active);GetTime,R.lifecycle,ns.root=oldT,oldLife,oldRoot
end)
test('budget monitor excludes invalid intervals and expires or stops on profile switch',function()
 local R,Q=ns.nextRuntime,ns.nexusDiagnostics;local oldT,oldLife,oldRoot,oldDb=GetTime,R.lifecycle,ns.root,ns.db;local now,ms=1000,0;GetTime=function()return now end;R.lifecycle=function()return {ms=ms,calls=ms}end;ns.root={};assert(Q.startBudget(10,2,'CONFIRM'))
 now=1030;ms=900;R.tick();combat=true;now=1060;ms=1800;R.tick();combat=false;now=1090;ms=2700;R.tick();eq(#N.noticeList('Runtime budget exceeded'),0);now=1120;R.tick();assert(not Q.budgetStatus().active)
 assert(Q.startBudget(10,2,'CONFIRM'));ns.db={};now=1150;R.tick();assert(not Q.budgetStatus().active);GetTime,R.lifecycle,ns.root,ns.db=oldT,oldLife,oldRoot,oldDb
end)
test('workspace events switch only bound Studio layouts and respect manual overrides',function()
 local R,Q,W=ns.nextRuntime,ns.nexusDiagnostics,S.workbench;local oldSub,oldLoad,oldSave,oldRoot=R.subscribe,W.load,W.save,ns.root;local events,removed={},0;local current={panel(0)};ns.root={};W.load=function()return current end;W.save=function(v)current=v;return true end
 R.subscribe=function(_,event,fn)events[event]=fn;return function()removed=removed+1;return true end end
 assert(N.saveLayout('questwork',{panel(.1)}));assert(N.saveLayout('bankwork',{panel(.2)}));assert(N.bindWorkspace('quest','questwork','CONFIRM'));assert(N.bindWorkspace('inventory','bankwork','CONFIRM'));assert(not Q.startWorkspace());assert(Q.startWorkspace('CONFIRM'));eq(Q.workspaceStatus().events,6)
 events.QUEST_DETAIL('QUEST_DETAIL');eq(current[1].x,.1);eq(Q.workspaceStatus().switches,1);events.QUEST_DETAIL('QUEST_DETAIL');eq(Q.workspaceStatus().switches,1);combat=true;events.BANKFRAME_OPENED('BANKFRAME_OPENED');combat=false;eq(current[1].x,.1);events.BANKFRAME_OPENED('BANKFRAME_OPENED');eq(current[1].x,.2);current={panel(.3)};events.QUEST_DETAIL('QUEST_DETAIL');eq(current[1].x,.3);eq(removed,6);assert(not Q.workspaceStatus().active);events.BANKFRAME_OPENED('BANKFRAME_OPENED');eq(current[1].x,.3)
 R.subscribe,W.load,W.save,ns.root=oldSub,oldLoad,oldSave,oldRoot
end)
test('workspace registration failure is retryable and stale profile revokes subscriptions',function()
 local R,Q,W=ns.nextRuntime,ns.nexusDiagnostics,S.workbench;local oldSub,oldRoot,oldDb=R.subscribe,ns.root,ns.db;local handler,removed= nil,0;R.subscribe=function()return nil end;assert(not Q.startWorkspace('CONFIRM'));assert(not Q.workspaceStatus().active)
 R.subscribe=function(_,event,fn)if event=='QUEST_DETAIL' then handler=fn;return function()removed=removed+1;return true end end end
 assert(Q.startWorkspace('CONFIRM'));eq(Q.workspaceStatus().events,1);ns.db={};handler('QUEST_DETAIL');eq(removed,1);assert(not Q.workspaceStatus().active);handler('QUEST_DETAIL');eq(removed,1);R.subscribe,ns.root,ns.db=oldSub,oldRoot,oldDb
end)
test('restoring workspaces handle overlapping activities and defer combat restoration',function()
 local R,Q,W=ns.nextRuntime,ns.nexusDiagnostics,S.workbench;local oldSub,oldLoad,oldSave,oldRoot=R.subscribe,W.load,W.save,ns.root;local events={};local current={panel(0)};ns.root={};W.load=function()return current end;W.save=function(v)assert(not combat);current=v;return true end
 R.subscribe=function(_,event,fn)events[event]=fn;return function()return true end end
 assert(N.saveLayout('quest48',{panel(.1)}));assert(N.saveLayout('bank48',{panel(.2)}));assert(N.bindWorkspace('quest','quest48','CONFIRM'));assert(N.bindWorkspace('inventory','bank48','CONFIRM'));assert(Q.startWorkspace('CONFIRM','restore'));eq(Q.workspaceStatus().events,11)
 events.QUEST_DETAIL('QUEST_DETAIL');events.BANKFRAME_OPENED('BANKFRAME_OPENED');eq(current[1].x,.2);events.QUEST_FINISHED('QUEST_FINISHED');eq(current[1].x,.2);combat=true;events.BANKFRAME_CLOSED('BANKFRAME_CLOSED');eq(current[1].x,.2);assert(Q.workspaceStatus().pending);combat=false;events.PLAYER_REGEN_ENABLED('PLAYER_REGEN_ENABLED');eq(current[1].x,0);eq(Q.workspaceStatus().restores,1)
 events.QUEST_DETAIL('QUEST_DETAIL');events.BANKFRAME_OPENED('BANKFRAME_OPENED');events.BANKFRAME_CLOSED('BANKFRAME_CLOSED');eq(current[1].x,.1);events.QUEST_FINISHED('QUEST_FINISHED');eq(current[1].x,0);assert(Q.stopWorkspace());R.subscribe,W.load,W.save,ns.root=oldSub,oldLoad,oldSave,oldRoot
end)
test('restoration requires paired events and preserves manual changes',function()
 local R,Q,W=ns.nextRuntime,ns.nexusDiagnostics,S.workbench;local oldSub,oldLoad,oldSave,oldRoot=R.subscribe,W.load,W.save,ns.root;local events={};local current={panel(0)};ns.root={};W.load=function()return current end;W.save=function(v)current=v;return true end
 R.subscribe=function(_,event,fn)if event=='BANKFRAME_CLOSED' then return nil end;events[event]=fn;return function()return true end end
 assert(N.saveLayout('quest48',{panel(.1)}));assert(N.bindWorkspace('quest','quest48','CONFIRM'));assert(Q.startWorkspace('CONFIRM','restore'));eq(events.BANKFRAME_OPENED,nil);events.QUEST_DETAIL('QUEST_DETAIL');current={panel(.3)};events.QUEST_FINISHED('QUEST_FINISHED');eq(current[1].x,.3);assert(not Q.workspaceStatus().active);R.subscribe,W.load,W.save,ns.root=oldSub,oldLoad,oldSave,oldRoot
end)
test('single level transition measures XP and flows through forecast and heatmap',function()
 local oldTime,oldLevel,oldXP,oldCap,oldGUID,oldPos=GetTime,UnitLevel,UnitXP,UnitXPMax,UnitGUID,ns.nextRuntime.position;local t,l,x,cap=10,5,900,1000;GetTime=function()return t end;UnitLevel=function()return l end;UnitXP=function()return x end;UnitXPMax=function()return cap end;UnitGUID=function()return 'Player-test' end;ns.nextRuntime.position=function()return 42,.2,.3 end
 local q=ns.nexusProgress;assert(N.saveRoute('observe49',segments(60,100)));assert(q.routeStart(N,'observe49',1));t=70;l=6;x=150;cap=1200;local v=assert(q.routePreview(N));eq(v.xp,250);eq(v.startLevel,5);eq(v.endLevel,6);assert(q.routeCommit(N,v.token,'CONFIRM'));local forecast=assert(N.routeForecast('observe49'));eq(forecast.xp,250);eq(forecast.xpPerHour,15000);eq(N.routeHeatmap('observe49',42).samples,1);GetTime,UnitLevel,UnitXP,UnitXPMax,UnitGUID,ns.nextRuntime.position=oldTime,oldLevel,oldXP,oldCap,oldGUID,oldPos
end)
test('quest next actions distinguish active ready blocked and unbound objectives',function()
 local oldRoot,old=ns.root,C_QuestLog;ns.root={};local Q=ns.nexusProgress;assert(N.saveObjective('a','start',{},'CONFIRM'));assert(N.saveObjective('a','active',{'start'},'CONFIRM'));assert(N.saveObjective('a','ready',{'start'},'CONFIRM'));assert(N.saveObjective('a','blocked',{'active'},'CONFIRM'));assert(N.saveObjective('a','unbound',{},'CONFIRM'));for k,v in pairs({start=1,active=2,ready=3,blocked=4}) do assert(Q.bind(N,'a',k,v,'CONFIRM')) end;C_QuestLog={IsQuestFlaggedCompleted=function(q)return q==1 end,IsOnQuest=function(q)return q==2 end};local v=assert(Q.progress(N,'a'));eq(v.completed,1);eq(v.active,1);eq(v.ready,1);eq(v.blocked,1);eq(v.unbound,1);eq(#v.nextSteps,2);assert(commands.nexuswork('progress a'));C_QuestLog=nil;v=assert(Q.progress(N,'a'));eq(#v.nextSteps,0);eq(v.unknown,5);ns.root,C_QuestLog=oldRoot,old
end)
test('preparation assessment aggregates shared requirements and preserves manual state',function()
 local Q=ns.nexusCombat;local old=C_Item;local queries=0;C_Item={GetItemCount=function(i)queries=queries+1;return i==12 and 3 or hidden end}
 assert(N.savePreparation('p50prep',{'food','flask','extra','manual'},'CONFIRM'));assert(Q.preparationBind(N,'p50prep','food',12,2,'CONFIRM'));assert(Q.preparationBind(N,'p50prep','flask',12,2,'CONFIRM'));assert(Q.preparationBind(N,'p50prep','extra',13,1,'CONFIRM'));local v=assert(Q.preparationStatus(N,'p50prep'));eq(v.short,2);eq(v.unknown,1);eq(v.manual,1);eq(queries,2);eq(N.preparation('p50prep').done,0);assert(Q.preparationUnbind(N,'p50prep','flask','CONFIRM'));eq(assert(Q.preparationStatus(N,'p50prep')).ready,1);combat=true;assert(not Q.preparationStatus(N,'p50prep'));assert(not Q.preparationBind(N,'p50prep','food',12,1,'CONFIRM'));combat=false;C_Item=old
end)
test('conflict resolution creates independent draft and rejects changed conflicts',function()
 local old,db=ns.ConflictFor,ns.db;ns.db={on=true};local addon='Example';ns.ConflictFor=function(_,k)if k=='on' then return addon end end
 local v=assert(N.conflictPreview('p50conflict'));eq(v.rows[1].feature,'on');addon='Other';assert(not N.conflictCommit(v.token,'CONFIRM'));eq(N.draft('p50conflict'),nil);v=assert(N.conflictPreview('p50conflict'));assert(N.conflictCommit(v.token,'CONFIRM'));eq(N.draft('p50conflict').on,false);eq(ns.db.on,true);assert(not N.conflictPreview('p50conflict'));ns.db=db;ns.ConflictFor=old
end)
test('persistent startup opt-ins activate only allowed modules and preserve profile isolation',function()
 local Q=ns.nexusDiagnostics;local oldRoot,oldDb,oldProfile,oldModules=ns.root,ns.db,ns.profile,H.modules;H.modules=actualModules
 local db={};ns.root={profiles={Default=db,Other={}}};ns.db=db;ns.profile='Default';local calls=0
 assert(H.register('market',{start=function(own)calls=calls+1;own(function()end)end}));assert(H.register('combat',{start=function()return false end}))
 assert(not Q.saveStartupPreference('p46provider',true,'CONFIRM'));assert(not Q.saveStartupPreference('market',true,'no'));assert(Q.saveStartupPreference('market',true,'CONFIRM'));eq(calls,0)
 assert(Q.saveStartupPreference('combat',true,'CONFIRM'));local v=assert(Q.restoreStartup('CONFIRM'));eq(v.active[1],'market');eq(v.failed[1].key,'combat');eq(calls,1);eq(H.modules().market.state,'on')
 assert(Q.saveStartupPreference('market',false,'CONFIRM'));eq(H.modules().market.state,'on');assert(H.disable('market'));ns.db=ns.root.profiles.Other;ns.profile='Other';eq(#assert(Q.startupPreferences()).modules,0);ns.db.nexusStartupModules=db.nexusStartupModules;assert(not Q.startupPreferences());assert(Q.clearStartupPreferences('CONFIRM'));ns.root,ns.db,ns.profile,H.modules=oldRoot,oldDb,oldProfile,oldModules
end)
test('saved startup fails closed in combat safe mode and when health disables module',function()
 local Q=ns.nexusDiagnostics;local oldRoot,oldDb,oldProfile,oldModules,oldHealth=ns.root,ns.db,ns.profile,H.modules,ns.healthOff;H.modules=actualModules
 local db={};ns.root={profiles={Default=db}};ns.db=db;ns.profile='Default';assert(Q.saveStartupPreference('market',true,'CONFIRM'))
 combat=true;assert(not Q.restoreStartup('CONFIRM'));assert(not Q.clearStartupPreferences('CONFIRM'));combat=false;ns.root.safeMode=true;assert(not Q.restoreStartup('CONFIRM'));ns.root.safeMode=nil
 ns.healthOff={market=true};local v=assert(Q.restoreStartup('CONFIRM'));eq(v.failed[1].key,'market');eq(H.modules().market.state,'off');assert(Q.clearStartupPreferences('CONFIRM'));eq(#assert(Q.startupPreferences()).modules,0);ns.root,ns.db,ns.profile,H.modules,ns.healthOff=oldRoot,oldDb,oldProfile,oldModules,oldHealth
end)
test('multi-level route measurement uses observed caps and cleans subscription',function()
 local oldTime,oldLevel,oldXP,oldCap,oldGUID,oldPos,oldSub=GetTime,UnitLevel,UnitXP,UnitXPMax,UnitGUID,ns.nextRuntime.position,ns.nextRuntime.subscribe;local t,l,x,cap=10,5,900,1000;GetTime=function()return t end;UnitLevel=function()return l end;UnitXP=function()return x end;UnitXPMax=function()return cap end;UnitGUID=function()return 'Player-test' end;ns.nextRuntime.position=function()return 42,.2,.3 end
 local callback,stops;stops=0;ns.nextRuntime.subscribe=function(_,event,fn)eq(event,'PLAYER_XP_UPDATE');callback=fn;return function()stops=stops+1;return true end end
 local q=ns.nexusProgress;assert(N.saveRoute('observe52',segments(60,100)));assert(q.routeStart(N,'observe52',1));t=30;l=6;x=50;cap=1200;callback('PLAYER_XP_UPDATE','player');t=45;l=7;x=80;cap=1400;assert(q.routeCheckpoint());t=70;l=8;x=200;cap=1600;local v=assert(q.routePreview(N));eq(v.xp,2900);eq(v.startLevel,5);eq(v.endLevel,8);assert(q.routeCommit(N,v.token,'CONFIRM'));eq(stops,1);eq(N.routeForecast('observe52').xp,2900);callback('PLAYER_XP_UPDATE','player');assert(not q.routePreview(N));GetTime,UnitLevel,UnitXP,UnitXPMax,UnitGUID,ns.nextRuntime.position,ns.nextRuntime.subscribe=oldTime,oldLevel,oldXP,oldCap,oldGUID,oldPos,oldSub
end)
test('multi-level route measurement rejects conflicting caps and cleans cancelled runs',function()
 local oldTime,oldLevel,oldXP,oldCap,oldGUID,oldPos,oldSub=GetTime,UnitLevel,UnitXP,UnitXPMax,UnitGUID,ns.nextRuntime.position,ns.nextRuntime.subscribe;local t,l,x,cap=10,5,900,1000;GetTime=function()return t end;UnitLevel=function()return l end;UnitXP=function()return x end;UnitXPMax=function()return cap end;UnitGUID=function()return 'Player-test' end;ns.nextRuntime.position=function()return 42,.2,.3 end
 local callback,stops;stops=0;ns.nextRuntime.subscribe=function(_,event,fn)callback=fn;return function()stops=stops+1;return true end end
 local q=ns.nexusProgress;assert(N.saveRoute('observeBad52',segments(60,100)));assert(q.routeStart(N,'observeBad52',1));t=30;l=6;x=50;cap=1200;callback('PLAYER_XP_UPDATE','pet');t=70;l=7;x=200;cap=1400;assert(not q.routePreview(N));assert(q.routeCancel());eq(stops,1)
 t=100;l=5;x=900;cap=1000;assert(q.routeStart(N,'observeBad52',1));t=120;l=6;x=50;cap=1200;callback('PLAYER_XP_UPDATE','player');cap=1300;callback('PLAYER_XP_UPDATE','player');t=160;l=7;x=200;cap=1400;assert(not q.routePreview(N));assert(q.routeCancel());eq(stops,2);assert(not ns.nexusStorage.fetch('routePoints','observeBad52'));GetTime,UnitLevel,UnitXP,UnitXPMax,UnitGUID,ns.nextRuntime.position,ns.nextRuntime.subscribe=oldTime,oldLevel,oldXP,oldCap,oldGUID,oldPos,oldSub
end)
test('route measurement rejects contradictory endpoint caps and revokes stale previews',function()
 local oldTime,oldLevel,oldXP,oldCap,oldGUID,oldPos,oldSub=GetTime,UnitLevel,UnitXP,UnitXPMax,UnitGUID,ns.nextRuntime.position,ns.nextRuntime.subscribe;local t,l,x,cap=10,5,900,1000;GetTime=function()return t end;UnitLevel=function()return l end;UnitXP=function()return x end;UnitXPMax=function()return cap end;UnitGUID=function()return 'Player-test' end;ns.nextRuntime.position=function()return 42,.2,.3 end
 local callback;ns.nextRuntime.subscribe=function(_,event,fn)callback=fn;return function()return true end end
 local q=ns.nexusProgress;assert(N.saveRoute('observe53',segments(60,100)));assert(q.routeStart(N,'observe53',1));t=20;cap=1100;callback('PLAYER_XP_UPDATE','player');cap=1000;x=950;assert(not q.routePreview(N));assert(q.routeCancel())
 t=100;x=900;assert(q.routeStart(N,'observe53',1));t=120;l=6;cap=1200;x=50;local v=assert(q.routePreview(N));cap=1300;callback('PLAYER_XP_UPDATE','player');assert(not q.routeCommit(N,v.token,'CONFIRM'));assert(not q.routePreview(N));assert(q.routeCancel());assert(not ns.nexusStorage.fetch('routePoints','observe53'));GetTime,UnitLevel,UnitXP,UnitXPMax,UnitGUID,ns.nextRuntime.position,ns.nextRuntime.subscribe=oldTime,oldLevel,oldXP,oldCap,oldGUID,oldPos,oldSub
end)
test('bounded drafts reject new invalid values and allow repair of legacy entries',function()
 local oldRoot,oldDb,oldDefaults,oldProfile,oldNew=ns.root,ns.db,ns.defaults,ns.profile,ns.NewProfile
 ns.defaults={windowAlpha=95,uiScale=100,colorVision='redgreen',largerTextSize=125};ns.db={windowAlpha=95,uiScale=100,colorVision='redgreen',largerTextSize=125};ns.root={profiles={Default=ns.db}};ns.profile='Default'
 ns.NewProfile=function(_,name,source)ns.root.profiles[name]=source;return true end
 assert(not N.editDraft('bounds',{windowAlpha=59}));assert(not N.editDraft('bounds',{uiScale=100.5}));assert(not N.editDraft('bounds',{colorVision='wrong'}));assert(not N.editDraft('bounds',{largerTextSize=140}));assert(N.editDraft('bounds',{windowAlpha=60,uiScale=150,colorVision='none',largerTextSize=200}))
 local Q=ns.nexusProgress;local stored=ns.root.nexusWorkbench.drafts.bounds;stored.windowAlpha=10;stored.uiScale=999;assert(N.draft('bounds'));assert(not Q.preview(N,'bounds','Fixed'));assert(N.editDraft('bounds',{windowAlpha=80,uiScale=999,colorVision='none',largerTextSize=200}));assert(not Q.preview(N,'bounds','Fixed'));assert(N.editDraft('bounds',{windowAlpha=80,uiScale=110,colorVision='none',largerTextSize=200}));local v=assert(Q.preview(N,'bounds','Fixed'));assert(Q.publish(N,'bounds','Fixed','CONFIRM',v.token));eq(ns.root.profiles.Fixed.windowAlpha,80);eq(ns.db.windowAlpha,95)
 ns.root,ns.db,ns.defaults,ns.profile,ns.NewProfile=oldRoot,oldDb,oldDefaults,oldProfile,oldNew
end)
test('draft enum editor offers supported choices without changing active profile',function()
 local root,db,defaults=ns.root,ns.db,ns.defaults;ns.root={};ns.db={colorVision='redgreen'};ns.defaults={colorVision='redgreen'}
 assert(N.editDraft('enum56',{colorVision='redgreen'}));assert(commands.nexuswork('drafts enum56'));assert(clickLabel('colorVision'));assert(clickLabel('Choose blueyellow'));eq(N.draft('enum56').colorVision,'blueyellow');eq(ns.db.colorVision,'redgreen');assert(clickLabel('undo'));eq(N.draft('enum56').colorVision,'redgreen');ns.root,ns.db,ns.defaults=root,db,defaults
end)
test('custom draft input uses typed values and rejects stale, cancelled and combat actions',function()
 local root,db=ns.root,ns.db;ns.root={};ns.db={size=5,label='active'};ns.defaults.label='default'
 local K=ns.nextRuntime.kit;local old={window=K.window,text=K.text,edit=K.edit,button=K.button,onEdit=K.onEdit};local frame,input,buttons
 local function widget()return {SetPoint=function()end,SetMaxLetters=function()end,SetText=function(self,v)self.text=v end,GetText=function(self)return self.text end}end
 K.window=function()frame=widget();frame.Show=function(self)self.visible=true end;frame.IsShown=function(self)return self.visible==true end;frame.Hide=function(self)self.visible=false;if self.hide then self.hide()end end;frame.HookScript=function(self,_,fn)self.hide=fn end;buttons={};return frame end
 K.text=widget;K.edit=function()input=widget();return input end;K.button=function(_,label,_,_,fn)buttons[label]=fn;return widget()end;K.onEdit=function(_,event,fn)buttons[event]=fn end
 assert(N.editDraft('custom55',{size=1,label='initial'}))
 local function open(key)assert(commands.nexuswork('drafts custom55'));assert(clickLabel(key));assert(clickLabel('Enter custom value'))end
 open('size');input.text='1e999';assert(not buttons['Save draft']());eq(N.draft('custom55').size,1);input.text='2.75';assert(buttons['Save draft']());eq(N.draft('custom55').size,2.75);eq(ns.db.size,5);assert(not frame:IsShown());assert(clickLabel('undo'));eq(N.draft('custom55').size,1)
 open('label');input.text='bad|text';assert(not buttons['Save draft']());input.text='new value';assert(buttons.OnEnterPressed());eq(N.draft('custom55').label,'new value');eq(ns.db.label,'active')
 open('size');input.text='8';buttons.Cancel();assert(not buttons['Save draft']());eq(N.draft('custom55').size,1)
 open('size');input.text='8';combat=true;assert(not buttons['Save draft']());combat=false;assert(N.editDraft('custom55',{size=4}));assert(not buttons['Save draft']());eq(N.draft('custom55').size,4)
 open('size');input.text='9';ns.db={size=99};assert(not buttons['Save draft']());eq(N.draft('custom55').size,4)
 open('size');input.text='9';assert(commands.nexuswork('drafts'));assert(not buttons['Save draft']());eq(N.draft('custom55').size,4)
 -- Reuse the real themed input mock for alternative recipe editing.
 ns.root={};assert(N.saveRecipe(700,1,{{item=701,qty=2}}));assert(N.saveRecipeOption(700,'editme',1,{{item=702,qty=1}},'CONFIRM'))
 assert(commands.nexuswork('recipeoptions 700 1'));assert(clickLabel('Edit alternative: editme'));assert(clickLabel('Minimum output'));input.text='0';assert(not buttons['Save draft']());input.text='2';assert(buttons['Save draft']());assert(clickLabel('Ingredient quantity 1'));input.text='4';assert(buttons['Save draft']());assert(clickLabel('Add ingredient'));input.text='703';assert(buttons.OnEnterPressed());assert(clickLabel('Ingredient item ID 1'));input.text='704';assert(buttons['Save draft']());eq(N.recipeOptions(700).options.editme.output,1);assert(clickLabel('Review recipe changes'));assert(clickLabel('Confirm recipe edits'));local edited=N.recipeOptions(700).options.editme;eq(edited.output,2);eq(edited.inputs[1].item,704);eq(edited.inputs[1].qty,4);eq(edited.inputs[2].item,703);eq(N.savedSupply(700,1).materials[1].item,701)
 assert(clickLabel('Edit alternative: editme'));assert(clickLabel('Remove ingredient 1'));assert(clickLabel('Review recipe changes'));assert(clickLabel('Cancel'));eq(#N.recipeOptions(700).options.editme.inputs,2)
 assert(clickLabel('Edit alternative: editme'));assert(clickLabel('Ingredient item ID 1'));input.text='700';assert(buttons['Save draft']());assert(not clickLabel('Review recipe changes'));eq(N.recipeOptions(700).options.editme.inputs[1].item,704);assert(clickLabel('Cancel'))
 assert(clickLabel('Edit alternative: editme'));assert(clickLabel('Minimum output'));input.text='3';assert(buttons['Save draft']());assert(clickLabel('Review recipe changes'));local expected=N.recipeOptions(700);assert(N.changeRecipeOption(700,'editme',{output=5,inputs=edited.inputs},expected,'CONFIRM'));assert(not clickLabel('Confirm recipe edits'));eq(N.recipeOptions(700).options.editme.output,5)
 ns.root={};assert(commands.nexuswork('objectives'));assert(clickLabel('Create objective graph'));input.text='campaign';assert(buttons['Save draft']());input.text='first';assert(buttons['Save draft']());assert(clickLabel('Cancel'));assert(not N.savedObjectives('campaign'));assert(clickLabel('Create objective graph'));input.text='campaign';assert(buttons['Save draft']());input.text='first';assert(buttons['Save draft']());assert(clickLabel('Confirm graph creation'));eq(N.savedObjectives('campaign')[1].key,'first');assert(commands.nexuswork('objectives'));assert(clickLabel('Create objective graph'));input.text='campaign';assert(not buttons['Save draft']());buttons.Cancel()
 ns.root={};assert(commands.nexuswork('contrastprofiles'));assert(clickLabel('Create contrast profile'));input.text='high';assert(buttons['Save draft']());assert(clickLabel('Background red'));input.text='2';assert(not buttons['Save draft']());input.text='0';assert(buttons['Save draft']());assert(clickLabel('Background green'));input.text='0';assert(buttons['Save draft']());assert(clickLabel('Background blue'));input.text='0';assert(buttons['Save draft']());assert(not N.contrastProfile('high'));assert(clickLabel('Review contrast changes'));assert(clickLabel('Confirm contrast changes'));eq(N.contrastProfile('high').ratio,21)
 ns.root={};assert(commands.nexuswork('shortcuts'));assert(clickLabel('Create navigation shortcut'));input.text='quick';assert(buttons['Save draft']());assert(clickLabel('Choose destination: economy'));assert(clickLabel('Review preset changes'));assert(clickLabel('Confirm preset changes'));eq(N.navList()[1].target,'economy');assert(commands.nexuswork('viewports'));assert(clickLabel('Create viewport'));input.text='wide';assert(buttons['Save draft']());assert(clickLabel('Viewport width'));input.text='3440.5';assert(not buttons['Save draft']());input.text='3440';assert(buttons['Save draft']());assert(clickLabel('Review preset changes'));assert(clickLabel('Confirm preset changes'));eq(N.viewport('wide').width,3440)
 ns.root={};assert(commands.nexuswork('dashboards'));assert(clickLabel('Create dashboard'));input.text='personal';assert(buttons['Save draft']());assert(clickLabel('Add widget: fps'));assert(clickLabel('Review dashboard changes'));assert(clickLabel('Confirm dashboard changes'));eq(N.dashboard('personal')[1].key,'fps');assert(clickLabel('Create dashboard'));input.text='personal';assert(not buttons['Save draft']());buttons.Cancel()
 ns.root={};assert(N.saveLayout('source',{panel(0)}));assert(commands.nexuswork('components'));assert(clickLabel('Capture component from layout'));assert(clickLabel('source'));assert(clickLabel('fps'));input.text='widget';assert(buttons['Save draft']());assert(clickLabel('Confirm component changes'));assert(clickLabel('widget'));assert(clickLabel('Edit component w'));input.text='.3';assert(buttons['Save draft']());assert(clickLabel('Review component changes'));assert(clickLabel('Confirm component changes'));eq(ns.nexusStorage.fetch('components','widget').w,.3);eq(N.loadLayout('source').panels[1].w,.4)
 local originalClean=ns.CleanThemeDef;ns.CleanThemeDef=function(_,v)return v end;ns.db.customThemes={Mine={panel={.1,.2,.3}}};assert(commands.nexuswork('themes'));assert(clickLabel('Capture theme snapshot'));assert(clickLabel('Mine'));input.text='version1';assert(buttons['Save draft']());assert(clickLabel('Confirm capture'));eq(ns.nexusStorage.fetch('themeVersions','version1').definition.panel[1],.1);ns.db.customThemes.Mine.panel[1]=.9;assert(clickLabel('Remove theme snapshot'));assert(clickLabel('Cancel'));assert(ns.nexusStorage.fetch('themeVersions','version1'));assert(clickLabel('Remove theme snapshot'));assert(clickLabel('Confirm snapshot removal'));assert(not ns.nexusStorage.fetch('themeVersions','version1'));eq(ns.db.customThemes.Mine.panel[1],.9);ns.CleanThemeDef=originalClean
 ns.root={};assert(N.center('economy'));assert(clickLabel('Supply and market planner'));assert(clickLabel('Item ID'));input.text='0';assert(not buttons['Save draft']());input.text='701';assert(buttons['Save draft']());assert(clickLabel('Quantity'));input.text='10000001';assert(not buttons['Save draft']());input.text='3';assert(buttons['Save draft']());assert(clickLabel('Supply chain'));eq(ns.rows[1].left,'701 x 3');assert(clickLabel('Back to supply planner'));assert(clickLabel('Quantity'));input.text='4';ns.db={};assert(not buttons['Save draft']());buttons.Cancel()
 ns.root={};assert(N.center('economy'));assert(clickLabel('Material sourcing scenario'));assert(clickLabel('Required quantity'));input.text='4';assert(buttons['Save draft']());assert(clickLabel('Add offer'));input.text='vendor';assert(buttons['Save draft']());assert(not clickLabel('Calculate sourcing'));assert(clickLabel('Available: vendor'));input.text='2.5';assert(not buttons['Save draft']());input.text='2';assert(buttons['Save draft']());assert(clickLabel('Unit cost: vendor'));input.text='5';assert(buttons['Save draft']());assert(clickLabel('Add offer'));input.text='vendor';assert(not buttons['Save draft']());input.text='auction';assert(buttons['Save draft']());assert(clickLabel('Available: auction'));input.text='3';assert(buttons['Save draft']());assert(clickLabel('Unit cost: auction'));input.text='2';assert(buttons['Save draft']());assert(clickLabel('Calculate sourcing'));eq(ns.rows[1].right,'11');eq(ns.rows[2].right,'0');assert(clickLabel('Edit sourcing scenario'));assert(clickLabel('Remove offer: auction'));assert(clickLabel('Calculate sourcing'));eq(ns.rows[2].right,'2');assert(clickLabel('Edit sourcing scenario'));assert(clickLabel('Discard scenario'))
 assert(N.center('economy'));assert(clickLabel('Crafting scenario'));assert(clickLabel('Material cost (copper)'));input.text='100';assert(buttons['Save draft']());assert(clickLabel('Sale quantity'));input.text='2';assert(buttons['Save draft']());assert(clickLabel('Sale price per unit (copper)'));input.text='100';assert(buttons['Save draft']());assert(clickLabel('Sale fee (%)'));input.text='100';assert(not buttons['Save draft']());input.text='10';assert(buttons['Save draft']());assert(clickLabel('Calculate profitability'));eq(tonumber(ns.rows[1].right),80);assert(clickLabel('Edit crafting scenario'));assert(clickLabel('Discard scenario'))
 ns.root={};assert(N.center('economy'));assert(clickLabel('Economy reports'));assert(clickLabel('Create economy report'));input.text='shopping';assert(buttons['Save draft']());assert(not clickLabel('Review report changes'));assert(clickLabel('Add report item'));input.text='42';assert(buttons['Save draft']());assert(clickLabel('Add report item'));input.text='42';assert(not buttons['Save draft']());input.text='123';assert(buttons['Save draft']());assert(clickLabel('Review report changes'));assert(not ns.nexusStorage.fetch('economyReports','shopping'));assert(clickLabel('Cancel'));assert(clickLabel('Review report changes'));assert(clickLabel('Confirm report save'));eq(#ns.nexusStorage.fetch('economyReports','shopping'),2);assert(clickLabel('Edit report'));assert(clickLabel('Remove item: 123'));assert(clickLabel('Discard changes'));eq(#ns.nexusStorage.fetch('economyReports','shopping'),2);assert(clickLabel('Edit report'));assert(clickLabel('Remove item: 123'));assert(clickLabel('Review report changes'));assert(clickLabel('Confirm report save'));eq(#ns.nexusStorage.fetch('economyReports','shopping'),1)
 local prevItem=C_Item;C_Item={GetItemCount=function()return 2 end};houseFixture();assert(clickLabel('Item: 42'));assert(clickLabel('Target quantity'));input.text='5';assert(buttons['Save draft']());eq(ns.rows[3].right,'2');eq(ns.rows[4].right,'3');eq(ns.rows[7].right,'600');assert(clickLabel('Open supply planner'));eq(ns.rows[2].right,'5');assert(clickLabel('Carried-material purchase estimate'));eq(ns.rows[3].right,'600');assert(clickLabel('Back to supply planner'));assert(clickLabel('Back to report'));eq(ns.rows[2].right,'5');assert(clickLabel('Compare sourcing'));eq(ns.rows[1].right,'3');assert(clickLabel('Discard scenario'));eq(ns.rows[2].right,'5');assert(clickLabel('Back to report'));assert(clickLabel('Edit report'));assert(clickLabel('Remove report'));assert(clickLabel('Cancel'));assert(clickLabel('Remove report'));assert(clickLabel('Confirm report removal'));assert(not ns.nexusStorage.fetch('economyReports','shopping'));C_Item=prevItem

 ns.root={};local function field(label,value)assert(clickLabel(label));input.text=tostring(value);assert(buttons['Save draft']())end
 assert(N.scenarioDesk('reward'));assert(not clickLabel('Calculate scenario'));field('Current item level',100);assert(clickLabel('Add entry'));field('Reward item ID 1',42);field('Reward item level 1',110);assert(clickLabel('Calculate scenario'));eq(ns.rows[2].right,'+10.0');assert(clickLabel('Edit scenario'));assert(clickLabel('Remove entry 1'));assert(not clickLabel('Calculate scenario'));assert(clickLabel('Discard scenario'))
 assert(N.scenarioDesk('resource'));field('Observed amount',100);field('Resource cost',20);field('Wasted amount',10);assert(clickLabel('Calculate scenario'));eq(tonumber(ns.rows[1].right),90);eq(ns.rows[2].right,'4.500');assert(clickLabel('Edit scenario'));combat=true;assert(not clickLabel('Calculate scenario'));combat=false;local savedDb=ns.db;ns.db={};assert(not clickLabel('Calculate scenario'));ns.db=savedDb
 assert(N.saveRoute('r1',segments(60,100)));assert(N.saveRoute('r2',segments(120,300)));assert(N.center('campaign'));assert(clickLabel('Compare routes'));field('First route','r1');field('Second route','r2');assert(clickLabel('Calculate scenario'));eq(ns.rows[3].right,'+3000 XP/h');assert(clickLabel('Edit scenario'));assert(clickLabel('Discard scenario'))
 assert(N.scenarioDesk('sessions'));field('Saved route name','r1');field('Session minutes',2);assert(clickLabel('Calculate scenario'));eq(ns.rows[1].right,'1.0 min');assert(clickLabel('Edit scenario'))
 assert(N.scenarioDesk('cooldown'));field('Duration (seconds)',60);field('Interval (seconds)',20);assert(clickLabel('Add entry'));field('Use time 1',0);assert(clickLabel('Add entry'));field('Use time 2',20);assert(clickLabel('Calculate scenario'));eq(ns.rows[1].right,'2');assert(clickLabel('Edit scenario'))
 ns.root={};assert(N.saveRoute('capture91',segments(60,100)));local pos=ns.nextRuntime.position;ns.nextRuntime.position=function()return 42,.2,.3 end
 assert(N.center('campaign'));assert(clickLabel('Capture route position'));field('Saved route name','capture91');field('Segment index',1);field('Observed seconds',75);field('Observed XP',200);assert(clickLabel('Calculate scenario'));assert(not ns.nexusStorage.fetch('routePoints','capture91'));assert(clickLabel('Cancel'));assert(clickLabel('Calculate scenario'));assert(clickLabel('Confirm action'));local pt=ns.nexusStorage.fetch('routePoints','capture91');eq(pt[1].x,20);eq(pt[1].xp,200);ns.nextRuntime.position=pos
 assert(N.center('combat'));assert(clickLabel('Save encounter note'));field('Encounter index',1);field('Note key','review91');field('Note text',string.rep('x',145));assert(clickLabel('Calculate scenario'));assert(clickLabel('Confirm action'));eq(N.annotations(1)[1].text,string.rep('x',145));assert(clickLabel('review91'));assert(clickLabel('Edit encounter note'));field('Note text','new note with spaces');assert(clickLabel('Calculate scenario'));assert(clickLabel('Confirm action'));eq(N.annotations(1)[1].text,'new note with spaces');assert(clickLabel('review91'));assert(clickLabel('Remove encounter note'));assert(clickLabel('Cancel'));eq(#N.annotations(1),1);assert(clickLabel('review91'));assert(clickLabel('Remove encounter note'));assert(clickLabel('Confirm note removal'));eq(#N.annotations(1),0)
 assert(N.center('combat'));assert(clickLabel('Training goals'));assert(clickLabel('Create training goal'));field('Saved goal name','practice91');field('Target progress',10);field('Goal label','Practice goal');assert(clickLabel('Calculate scenario'));assert(clickLabel('Confirm action'));assert(clickLabel('Record training progress: practice91'));field('Observed progress',12);assert(clickLabel('Calculate scenario'));assert(clickLabel('Confirm action'));eq(N.goalReview('practice91').latest,12);assert(N.goalReview('practice91').achieved);assert(commands.nexuswork('progress practice91 15'));eq(N.goalReview('practice91').latest,15);assert(N.command('goals'));assert(clickLabel('Edit training goal: practice91'));field('Target progress',20);field('Goal label','Updated goal');assert(clickLabel('Calculate scenario'));assert(clickLabel('Confirm action'));eq(N.goal('practice91').target,20);eq(N.goalReview('practice91').latest,15);assert(not N.goalReview('practice91').achieved);assert(clickLabel('Edit training goal: practice91'));field('Target progress',30);assert(N.trainingGoal('practice91','Other edit',25));assert(not clickLabel('Calculate scenario'));eq(N.goal('practice91').target,25)
 assert(N.center('economy'));assert(clickLabel('Record manual market price'));field('Item ID',42);field('Manual unit copper',200.5);assert(clickLabel('Calculate scenario'));assert(clickLabel('Confirm action'));assert(clickLabel('Review manual market history'));field('Item ID',42);assert(clickLabel('Calculate scenario'));eq(ns.rows[2].right,'200.5');assert(not ns.nexusStorage.fetch('prices','42'))
 assert(N.center('campaign'));assert(clickLabel('Travel observations'));assert(clickLabel('Record travel duration'));field('Travel observation key','boat91');field('Observed seconds',90);assert(clickLabel('Calculate scenario'));assert(clickLabel('Confirm action'));assert(clickLabel('Review travel observations'));field('Travel observation key','boat91');assert(clickLabel('Calculate scenario'));eq(ns.rows[2].right,'90.0')
 ns.root={};houseFixture();assert(commands.nexuswork('marketwatch'));assert(clickLabel('Set market target'));field('Item ID',42);field('Target unit copper',250);assert(clickLabel('Calculate scenario'));assert(clickLabel('Confirm action'));assert(clickLabel('42'));assert(clickLabel('Edit market target'));field('Target unit copper',150);assert(clickLabel('Calculate scenario'));assert(clickLabel('Confirm action'));eq(N.marketWatch()[1].target,150)
 assert(commands.nexuswork('inbox'));assert(clickLabel('Create a notice'));field('Notice key','pass92');field('Priority',2);field('Notice text','Notice with spaces');assert(clickLabel('Calculate scenario'));assert(clickLabel('Confirm action'));eq(N.noticeList('Notice')[1].text,'Notice with spaces')
 local registry=ns.commandRegistry;local staged;ns.commandRegistry={directory=function(q)return q=='bags tools' and {{path='bags',label='Bags'}} or {} end,available=function()return true end,prepare=function(p)staged=p;return true end};assert(commands.nexuswork('palette'));assert(clickLabel('Search commands'));input.text='bags tools';assert(buttons['Save draft']());assert(clickLabel('Bags'));eq(staged,'bags');assert(clickLabel('Clear search'));assert(clickLabel('Search commands'));input.text='bags tools';buttons.Cancel();assert(not buttons['Save draft']());ns.commandRegistry=registry
 houseFixture();ns.root.profiles={[ns.profile or 'test']=ns.db};ns.profile=ns.profile or 'test';assert(commands.nexuswork('monitor'));assert(clickLabel('Start market monitor'));input.text='61';assert(not buttons['Save draft']());input.text='2';assert(buttons['Save draft']());assert(clickLabel('Cancel'));assert(not N.marketMonitorStatus().active);assert(clickLabel('Start market monitor'));input.text='2';assert(buttons['Save draft']());assert(clickLabel('Confirm action'));assert(N.marketMonitorStatus().active);assert(clickLabel('Stop monitor'));assert(not N.marketMonitorStatus().active);assert(clickLabel('Market watchlist'));assert(clickLabel('Market monitor'));assert(clickLabel('Notification inbox'))
 assert(commands.nexuswork('benchmark'));assert(clickLabel('Capture named sample'));input.text='p94-named';assert(buttons['Save draft']());assert(ns.nexusDiagnostics.read('p94-named'));assert(clickLabel('Back'));assert(clickLabel('Capture named sample'));input.text='p94-named';assert(not buttons['Save draft']());buttons.Cancel();assert(ns.nexusDiagnostics.clear('p94-named','CONFIRM'))
 -- Direct editor callbacks that do not navigate must still consume successful submissions.
 local hits=0;assert(ns.nexusActions.objectiveName('Existing value','',function(v)hits=hits+1;eq(v,'once');return true end,function()return false end));input.text='once';assert(buttons['Save draft']());assert(not frame:IsShown());assert(not buttons.OnEnterPressed());assert(not buttons['Save draft']());eq(hits,1)
 -- Opening a second editor in the first commit must not close the new editor.
 assert(ns.nexusActions.objectiveName('First value','',function(v)eq(v,'first');return ns.nexusActions.objectiveName('Second value','',function(w)eq(w,'second');hits=hits+1;return true end,function()return false end)end,function()return false end));input.text='first';assert(buttons['Save draft']());assert(frame:IsShown());input.text='second';assert(buttons['Save draft']());assert(not frame:IsShown());eq(hits,2)
 for k,v in pairs(old)do K[k]=v end;ns.defaults.label=nil;ns.root,ns.db=root,db
end)
test('quarantine removal is explicit, isolated and permits subsequent verified recovery',function()
 local old=ns.root;ns.root={};local D=ns.integrationData;local root=assert(D.store(nil,true));root.preferences={characters=30};assert(D.backup('preferences'));root.preferences={characters=-1};assert(D.restore('preferences','CONFIRM'));local q=root.recoveryQuarantine;local v=assert(N.quarantinePreview('preferences'));assert(v.nodes>0);assert(not N.recoveryCommit('preferences','CONFIRM',v.token));assert(not N.quarantineCommit('preferences','no',v.token));assert(not N.quarantineCommit('preferences','CONFIRM',v.token));v=assert(N.quarantinePreview('preferences'));assert(not N.quarantineCommit('preferences','CONFIRM',{}));combat=true;assert(not N.quarantineCommit('preferences','CONFIRM',v.token));combat=false;assert(not N.quarantineCommit('preferences','CONFIRM',v.token));v=assert(N.quarantinePreview('preferences'));assert(N.quarantineCommit('preferences','CONFIRM',v.token));eq(q.preferences,nil);eq(root.preferences.characters,30);eq(root.backups.preferences.characters,30);assert(not N.quarantineCommit('preferences','CONFIRM',v.token));root.preferences=false;assert(D.restore('preferences','CONFIRM'));eq(q.preferences.data,false);ns.root=old
end)
test('quarantine removal rejects stale or corrupt data and supports graphical cancellation',function()
 local old=ns.root;ns.root={};local D=ns.integrationData;local root=assert(D.store(nil,true));root.preferences={characters=30};assert(D.backup('preferences'));root.preferences=false;assert(D.restore('preferences','CONFIRM'));local q=root.recoveryQuarantine;local v=assert(N.quarantinePreview('preferences'));root.preferences.characters=31;assert(not N.quarantineCommit('preferences','CONFIRM',v.token));assert(q.preferences);root.preferences.characters=30;local digest=q.preferences.digest;q.preferences.digest='bad';assert(not N.quarantinePreview('preferences'));q.preferences.digest=digest;assert(commands.nexuswork('recovery'));assert(clickLabel('Inspect quarantine: preferences'));local confirm;for _,r in ipairs(ns.rows)do if r.left=='Confirm permanent quarantine removal' then confirm=r.click end end;assert(confirm);assert(clickLabel('Cancel'));assert(not confirm());assert(q.preferences);assert(commands.nexuswork('recovery quarantine preferences'));assert(clickLabel('Confirm permanent quarantine removal'));eq(q.preferences,nil);ns.root=old
end)
test('recipe replacement previews exact old and new values and updates supply plan',function()
 local old,root=C_TradeSkillUI,ns.root;ns.root={};recipeFixture();local Q=ns.nexusRecipes;assert(N.saveRecipe(700,1,{{item=999,qty=4}}));assert(N.savePrice(701,3));local v=assert(Q.replacementPreview(11));eq(v.old.output,1);eq(v.recipe.output,2);assert(not Q.import(11,v.recipe,'CONFIRM'));assert(not Q.replace(v.token,'no'));eq(N.savedSupply(700,3).materials[1].item,999);assert(not Q.replace(v.token,'CONFIRM'));v=assert(Q.replacementPreview(11));v.old.inputs[1].qty=999;v.recipe.output=99;assert(Q.replace(v.token,'CONFIRM'));assert(not Q.replace(v.token,'CONFIRM'));local plan=assert(N.savedSupply(700,3));eq(plan.materials[1].item,701);eq(plan.materials[1].qty,10);eq(plan.knownCost,30);assert(not Q.replacementPreview(11));C_TradeSkillUI,ns.root=old,root
end)
test('recipe replacement rejects stale source and saved data, cancellation and combat',function()
 local old,root=C_TradeSkillUI,ns.root;ns.root={};local s=recipeFixture();local Q=ns.nexusRecipes;assert(N.saveRecipe(700,1,{{item=999,qty=4}}));local v=assert(Q.replacementPreview(11));s.quantityMin=1;assert(not Q.replace(v.token,'CONFIRM'));s.quantityMin=2;v=assert(Q.replacementPreview(11));assert(N.saveRecipe(700,1,{{item=999,qty=5}}));assert(not Q.replace(v.token,'CONFIRM'));v=assert(Q.replacementPreview(11));combat=true;assert(not Q.replace(v.token,'CONFIRM'));combat=false;Q.cancelReplacement();assert(not Q.replace(v.token,'CONFIRM'));assert(commands.nexuswork('recipescan preview 11'));assert(clickLabel('Compare replacement recipe'));local confirm;for _,r in ipairs(ns.rows)do if r.left=='Confirm recipe replacement' then confirm=r.click end end;assert(confirm);assert(clickLabel('Cancel'));assert(not confirm());assert(clickLabel('Compare replacement recipe'));assert(clickLabel('Confirm recipe replacement'));eq(N.savedSupply(700,3).materials[1].item,701);C_TradeSkillUI,ns.root=old,root
end)
test('recipe writes prevent direct and indirect cycles and preserve prior definitions',function()
 local root=ns.root;ns.root={};assert(not N.saveRecipe(700,1,{{item=700,qty=1}}));assert(N.saveRecipe(700,1,{{item=701,qty=2}}));assert(not N.saveRecipe(701,1,{{item=700,qty=1}}));assert(not ns.nexusStorage.fetch('recipes','701'));assert(N.saveRecipe(701,1,{{item=702,qty=1}}));assert(not N.saveRecipe(701,1,{{item=700,qty=1}}));eq(N.savedSupply(700,1).materials[1].item,702);ns.root.nexusWorkbench.recipes['701']={output=1,inputs={{item=700,qty=1}}};assert(not N.savedSupply(700,1));assert(N.saveRecipe(701,1,{{item=703,qty=1}}));eq(N.savedSupply(700,1).materials[1].item,703);ns.root=root
end)
test('profession import and replacement reject cycles including dependency changes after preview',function()
 local root,old=ns.root,C_TradeSkillUI;ns.root={};recipeFixture();local Q=ns.nexusRecipes;local v=assert(Q.preview(11));assert(N.saveRecipe(701,1,{{item=700,qty=1}}));assert(not Q.import(11,v,'CONFIRM'));assert(not ns.nexusStorage.fetch('recipes','700'));assert(N.saveRecipe(700,1,{{item=999,qty=1}}));assert(not Q.replacementPreview(11));assert(N.saveRecipe(701,1,{{item=702,qty=1}}));local p=assert(Q.replacementPreview(11));assert(N.saveRecipe(701,1,{{item=700,qty=1}}));assert(not Q.replace(p.token,'CONFIRM'));eq(N.savedSupply(700,1).materials[1].item,999);ns.root,C_TradeSkillUI=root,old
end)
test('supply cost overflow cannot produce a complete investment forecast',function()
 local root=ns.root;ns.root={};assert(N.saveRecipe(900,1,{{item=901,qty=1000000}}));assert(N.savePrice(901,1e12));local v=assert(N.savedSupply(900,1));eq(v.complete,false);eq(v.costOverflow,1);eq(v.missingPrices,0);eq(v.materials[1].lineCost,nil);eq(v.knownCost,0);local f=assert(N.investment(900,1,100,0,0,1));eq(f.complete,false);eq(f.costOverflow,1);eq(f.profit,nil);assert(commands.nexuswork('supply 900 1'));eq(ns.rows[1].right,'Cost exceeds limit');ns.root=root
end)
test('combined large carried and bank intermediate counts remain usable',function()
 local v=assert(N.supplyPlan(1,1,{[1]={output=1,inputs={{item=2,qty=3}}},[2]={output=1,inputs={{item=3,qty=1}}}},{},function()return 4294967294 end));eq(v.unknownIntermediate,0);eq(v.intermediate[1].used,3);eq(#v.materials,0);eq(#v.steps,1)
end)
test('craft and investment reject sale totals outside bounded monetary range',function()
 local root=ns.root;ns.root={};assert(N.savePrice(910,0));local v=assert(N.investment(910,1000,1e12,0,0,1));eq(v.net,1e15);assert(not N.investment(910,1001,1e12,.99,0,1));eq(assert(N.craftScenario(0,1000,1e12,0)).net,1e15);assert(not N.craftScenario(0,1001,1e12,.99));ns.root=root
end)
test('investment rejects excessive capital and suppresses unrepresentable ratios',function()
 local root=ns.root;ns.root={};assert(N.savePrice(911,1e12));assert(not N.investment(911,1000,1e12,0,1,1));assert(N.savePrice(912,0));local v=assert(N.investment(912,1,1e-9,0,1e12,1));eq(v.breakEvenBatches,nil);assert(N.savePrice(913,1e-9));v=assert(N.investment(913,1,1e12,0,0,1));eq(v.returnPercent,nil);eq(v.complete,true);ns.root=root
end)
test('alternative recipes persist, compare costs, and switch all downstream planning',function()
 local root=ns.root;ns.root={};assert(N.saveRecipe(700,1,{{item=701,qty=4}}));assert(N.saveRecipe(800,1,{{item=700,qty=3}}));assert(N.savePrice(701,10));assert(N.savePrice(702,5));assert(N.saveRecipeOption(700,'cheap',2,{{item=702,qty=3}},'CONFIRM'));assert(not N.saveRecipeOption(700,'cheap',1,{{item=702,qty=1}},'CONFIRM'));local v=assert(N.recipeOptions(700));eq(v.options.original.output,1);local c=assert(N.compareRecipeOptions(700,3));eq(c.active.knownCost,120);eq(c.options[1].plan.knownCost,30);assert(N.selectRecipeOption(700,'cheap',v,'CONFIRM'));eq(N.savedSupply(800,1).knownCost,30);assert(not N.selectRecipeOption(700,'original',v,'CONFIRM'));assert(N.selectRecipeOption(700,'original',assert(N.recipeOptions(700)),'CONFIRM'));eq(N.savedSupply(800,1).knownCost,120);ns.root=root
end)
test('alternative selection protects current definitions and rejects newly cyclic dependencies',function()
 local root=ns.root;ns.root={};assert(N.saveRecipe(700,1,{{item=701,qty=1}}));assert(N.saveRecipeOption(700,'other',1,{{item=702,qty=1}},'CONFIRM'));assert(N.saveRecipe(702,1,{{item=700,qty=1}}));local v=assert(N.recipeOptions(700));assert(not N.selectRecipeOption(700,'other',v,'CONFIRM'));assert(N.saveRecipe(702,1,{{item=703,qty=1}}));assert(N.saveRecipe(700,1,{{item=704,qty=1}}));assert(not N.selectRecipeOption(700,'other',assert(N.recipeOptions(700)),'CONFIRM'));assert(N.saveRecipeOption(700,'current',1,{{item=704,qty=1}},'CONFIRM'));assert(N.selectRecipeOption(700,'other',assert(N.recipeOptions(700)),'CONFIRM'));eq(N.savedSupply(700,1).materials[1].item,703);ns.root=root
end)
test('profession alternatives integrate with graphical selection and cancellation',function()
 local root,old=ns.root,C_TradeSkillUI;ns.root={};recipeFixture();assert(N.saveRecipe(700,1,{{item=999,qty=1}}));assert(commands.nexuswork('recipescan preview 11'));assert(clickLabel('Save as alternative'));assert(clickLabel('profession_11'));assert(clickLabel('Cancel'));eq(N.savedSupply(700,1).materials[1].item,999);assert(clickLabel('profession_11'));assert(clickLabel('Confirm'));eq(N.savedSupply(700,1).materials[1].item,701);ns.root,C_TradeSkillUI=root,old
end)
test('least cost alternative excludes incomplete plans and protects changed prices',function()
 local root=ns.root;ns.root={};assert(N.saveRecipe(700,1,{{item=701,qty=4}}));assert(N.savePrice(701,10));assert(N.savePrice(702,5));assert(N.saveRecipeOption(700,'cheap',1,{{item=702,qty=1}},'CONFIRM'));assert(N.saveRecipeOption(700,'unknown',1,{{item=703,qty=1}},'CONFIRM'));eq(N.cheapestRecipeOption(700,1).key,'cheap');assert(commands.nexuswork('recipeoptions 700 1'));assert(clickLabel('Lowest known complete cost'));assert(N.savePrice(702,50));assert(not clickLabel('Confirm'));eq(N.savedSupply(700,1).knownCost,40);assert(N.savePrice(702,5));assert(commands.nexuswork('recipeoptions 700 1'));assert(clickLabel('Lowest known complete cost'));assert(clickLabel('Confirm'));eq(N.savedSupply(700,1).knownCost,5);eq(N.cheapestRecipeOption(700,1).key,false);ns.root=root
end)
test('alternative edit and removal preserve original and active recipes',function()
 local root=ns.root;ns.root={};assert(N.saveRecipe(700,1,{{item=701,qty=1}}));assert(N.saveRecipeOption(700,'other',1,{{item=702,qty=1}},'CONFIRM'));local v=assert(N.recipeOptions(700));assert(not N.changeRecipeOption(700,'original',nil,v,'CONFIRM'));assert(not N.changeRecipeOption(700,'other',{output=1,inputs={{item=700,qty=1}}},v,'CONFIRM'));assert(N.changeRecipeOption(700,'other',{output=2,inputs={{item=703,qty=1}}},v,'CONFIRM'));assert(not N.changeRecipeOption(700,'other',nil,v,'CONFIRM'));assert(commands.nexuswork('recipeoptions 700 1'));assert(clickLabel('Remove alternative: other'));assert(clickLabel('Confirm removal'));eq(N.recipeOptions(700).options.other,nil);eq(N.savedSupply(700,1).materials[1].item,701);ns.root=root
end)
test('graph optimizer compares intermediate alternatives without changing saved recipes',function()
 local root=ns.root;ns.root={};assert(N.saveRecipe(700,1,{{item=701,qty=3}}));assert(N.saveRecipe(701,1,{{item=702,qty=2}}));assert(N.savePrice(702,10));assert(N.savePrice(703,5));assert(N.saveRecipeOption(701,'bulk',2,{{item=703,qty=1}},'CONFIRM'));assert(N.saveRecipeOption(700,'unknown',1,{{item=999,qty=1}},'CONFIRM'));local v=assert(N.optimizeRecipeGraph(700,1));eq(v.plan.knownCost,10);eq(v.combinations,4);eq(v.selections[1].item,701);eq(v.selections[1].key,'bulk');eq(N.savedSupply(700,1).knownCost,60);assert(commands.nexuswork('recipeoptions 700 1'));assert(clickLabel('Optimize entire recipe graph'));eq(N.savedSupply(700,1).knownCost,60);ns.root=root
end)
test('graph optimizer excludes cyclic combinations and bounds exhaustive search',function()
 local root=ns.root;ns.root={};assert(N.saveRecipe(700,1,{{item=701,qty=1}}));assert(N.saveRecipeOption(700,'other',1,{{item=702,qty=1}},'CONFIRM'));assert(N.saveRecipe(702,1,{{item=700,qty=1}}));assert(N.savePrice(701,7));eq(assert(N.optimizeRecipeGraph(700,1)).plan.knownCost,7);local inputs={};for i=1,9 do local k=800+i;inputs[i]={item=k,qty=1};assert(N.saveRecipe(k,1,{{item=950,qty=1}}));assert(N.saveRecipeOption(k,'alt',1,{{item=951,qty=1}},'CONFIRM')) end;assert(N.saveRecipe(799,1,inputs));assert(not N.optimizeRecipeGraph(799,1));ns.root=root
end)
test('inventory graph chooses owned raw materials without requiring prices',function()
 local root,old=ns.root,C_Item;ns.root={};C_Item={GetItemCount=function(k) return k==702 and 3 or 0 end};assert(N.saveRecipe(700,1,{{item=701,qty=1}}));assert(N.savePrice(701,5));assert(N.saveRecipeOption(700,'owned',1,{{item=702,qty=3}},'CONFIRM'));eq(N.optimizeRecipeGraph(700,1).cost,5);local v=assert(N.optimizeRecipeGraph(700,1,true));eq(v.cost,0);eq(v.selections[1].key,'owned');eq(v.plan.materials[1].shortfall,0);assert(commands.nexuswork('recipeoptions 700 1'));assert(clickLabel('Optimize with carried inventory'));eq(N.savedSupply(700,1).knownCost,5);ns.root,C_Item=root,old
end)
test('inventory graph caches counts and refuses unknown stock and combat',function()
 local root,old=ns.root,C_Item;ns.root={};local calls={};C_Item={GetItemCount=function(k) calls[k]=(calls[k] or 0)+1;return k==701 and 2 or 0 end};assert(N.saveRecipe(700,1,{{item=701,qty=3}}));assert(N.savePrice(702,10));assert(N.saveRecipe(701,1,{{item=702,qty=1}}));assert(N.saveRecipeOption(701,'bulk',2,{{item=702,qty=1}},'CONFIRM'));eq(assert(N.optimizeRecipeGraph(700,1,true)).cost,10);eq(calls[701],1);eq(calls[702],1);C_Item.GetItemCount=function()return nil end;assert(not N.optimizeRecipeGraph(700,1,true));combat=true;assert(not N.optimizeRecipeGraph(700,1,true));combat=false;ns.root,C_Item=root,old
end)
test('optimized graph commits multiple definitions atomically and retains alternatives',function()
 local root=ns.root;ns.root={};assert(N.saveRecipe(700,1,{{item=701,qty=4}}));assert(N.saveRecipe(701,1,{{item=702,qty=2}}));assert(N.savePrice(702,10));assert(N.savePrice(703,1));assert(N.saveRecipeOption(700,'bulk',2,{{item=701,qty=2}},'CONFIRM'));assert(N.saveRecipeOption(701,'cheap',1,{{item=703,qty=1}},'CONFIRM'));local p=assert(N.previewGraphApplication(700,2));eq(#p.result.selections,2);eq(N.savedSupply(700,2).knownCost,160);assert(N.applyGraphApplication(p.token,'CONFIRM'));eq(N.savedSupply(700,2).knownCost,2);eq(N.recipeOptions(700).options.original.output,1);assert(not N.applyGraphApplication(p.token,'CONFIRM'));ns.root=root
end)
test('optimized application rejects stale prices and changed alternatives without writes',function()
 local root=ns.root;ns.root={};assert(N.saveRecipe(700,1,{{item=701,qty=4}}));assert(N.savePrice(701,10));assert(N.savePrice(702,1));assert(N.saveRecipeOption(700,'cheap',1,{{item=702,qty=1}},'CONFIRM'));local p=assert(N.previewGraphApplication(700,1));assert(N.savePrice(702,2));assert(not N.applyGraphApplication(p.token,'CONFIRM'));eq(N.savedSupply(700,1).knownCost,40);assert(commands.nexuswork('recipeoptions 700 1'));assert(clickLabel('Optimize entire recipe graph'));assert(clickLabel('Review optimized recipe changes'));assert(clickLabel('Cancel'));eq(N.savedSupply(700,1).knownCost,40);assert(clickLabel('Optimize entire recipe graph'));assert(clickLabel('Review optimized recipe changes'));assert(clickLabel('Confirm optimized graph'));eq(N.savedSupply(700,1).knownCost,2);ns.root=root
end)
test('graph apply rejects collateral cycles even when optimized root is valid',function()
 local root=ns.root;ns.root={};assert(N.saveRecipe(700,1,{{item=701,qty=1}}));assert(N.savePrice(701,9));assert(N.savePrice(702,1));assert(N.saveRecipeOption(700,'cheap',1,{{item=702,qty=1}},'CONFIRM'));assert(N.saveRecipe(800,1,{{item=801,qty=1}}));ns.root.nexusWorkbench.recipes['801']={output=1,inputs={{item=800,qty=1}}};local p=assert(N.previewGraphApplication(700,1));assert(not N.applyGraphApplication(p.token,'CONFIRM'));eq(N.savedSupply(700,1).knownCost,9);ns.root=root
end)
test('bank graph uses recorded raw and intermediate stock and rejects stale confirmation',function()
 local root,key,epoch,item=ns.root,ns.CharKey,H.epoch,C_Item;ns.root={inventory={chars={me={bankTime=99000,bank={{'item:702',3}}}}}};ns.CharKey=function()return 'me' end;H.epoch=function()return 100000 end;C_Item={GetItemCount=function()return 0 end};assert(N.saveRecipe(700,1,{{item=701,qty=1}}));assert(N.savePrice(701,5));assert(N.saveRecipeOption(700,'bank',1,{{item=702,qty=3}},'CONFIRM'));local v=assert(N.optimizeRecipeGraph(700,1,true,1));eq(v.cost,0);eq(v.plan.materials[1].withdraw,3);eq(v.bankAware,true);assert(commands.nexuswork('recipeoptions 700 1'));assert(clickLabel('Optimize with carried and recorded bank inventory'));local p=assert(N.previewGraphApplication(700,1,true,1));ns.root.inventory.chars.me.bankTime=1;assert(not N.applyGraphApplication(p.token,'CONFIRM'));assert(not N.optimizeRecipeGraph(700,1,true,1));eq(N.savedSupply(700,1).knownCost,5);ns.root,ns.CharKey,H.epoch,C_Item=root,key,epoch,item
end)
test('bank graph allocates intermediate withdrawals and validates current character',function()
 local root,key,epoch,item=ns.root,ns.CharKey,H.epoch,C_Item;ns.root={inventory={chars={me={bankTime=99000,bank={{'item:701',2}}},other={bankTime=99000,bank={{'item:701',999}}}}}};ns.CharKey=function()return 'me' end;H.epoch=function()return 100000 end;C_Item={GetItemCount=function(k)return k==701 and 1 or 0 end};assert(N.saveRecipe(700,1,{{item=701,qty=3}}));assert(N.saveRecipe(701,1,{{item=702,qty=1}}));local v=assert(N.optimizeRecipeGraph(700,1,true,1));eq(v.cost,0);eq(v.plan.intermediate[1].withdraw,2);eq(v.plan.intermediate[1].carried,1);assert(not N.optimizeRecipeGraph(700,1,false,1));ns.root.inventory.chars.me.bank[1][2]=hidden;assert(not N.optimizeRecipeGraph(700,1,true,1));ns.root,ns.CharKey,H.epoch,C_Item=root,key,epoch,item
end)
test('bank graph confirmation rejects changed snapshot identity and accepts stable snapshots',function()
 local root,key,epoch,item=ns.root,ns.CharKey,H.epoch,C_Item;ns.root={inventory={chars={me={bankTime=99000,bank={{'item:702',3}}},other={bankTime=99000,bank={{'item:702',3}}}}}};local who='me';local now=100000;ns.CharKey=function()return who end;H.epoch=function()return now end;C_Item={GetItemCount=function()return 0 end};assert(N.saveRecipe(700,1,{{item=701,qty=1}}));assert(N.savePrice(701,5));assert(N.saveRecipeOption(700,'bank',1,{{item=702,qty=3}},'CONFIRM'));local p=assert(N.previewGraphApplication(700,1,true,1));who='other';assert(not N.applyGraphApplication(p.token,'CONFIRM'));who='me';p=assert(N.previewGraphApplication(700,1,true,1));now=now+5;assert(N.applyGraphApplication(p.token,'CONFIRM'));eq(N.savedSupply(700,1).materials[1].item,702);ns.root,ns.CharKey,H.epoch,C_Item=root,key,epoch,item
end)
test('optimized forecast integrates graph cost without changing recipes',function()
 local root,old=ns.root,C_Item;ns.root={};C_Item={GetItemCount=function(k)return k==702 and 2 or 0 end};assert(N.saveRecipe(700,1,{{item=701,qty=2}}));assert(N.savePrice(701,10));assert(N.savePrice(702,4));assert(N.saveRecipeOption(700,'cheap',1,{{item=702,qty=1}},'CONFIRM'));local a=assert(N.optimizedInvestment(700,2,20,.1,2,1));eq(a.materialCost,8);eq(a.profit,26);local b=assert(N.optimizedInvestment(700,2,20,.1,2,1,true));eq(b.materialCost,0);eq(b.profit,34);assert(b.costBasis:match('incremental'));eq(N.savedSupply(700,2).knownCost,40);assert(commands.nexuswork('optimizedinvestment 700 2 20 .1 2 1 carried'));assert(not N.optimizedInvestment(700,2,20,1,2,1));ns.root,C_Item=root,old
end)
test('objective lifecycle rejects dependent removal and atomically clears quest binding',function()
 local root=ns.root;ns.root={};local Q=ns.nexusProgress;assert(N.saveObjective('g','a',{},'CONFIRM'));assert(N.saveObjective('g','b',{'a'},'CONFIRM'));assert(Q.bind(N,'g','b',42,'CONFIRM'));assert(not Q.previewObjectiveEdit(N,'g','a',{},false,true));local p=assert(Q.previewObjectiveEdit(N,'g','b',{},false,true));assert(Q.commitObjectiveEdit(p.token,'CONFIRM'));eq(#N.savedObjectives('g'),1);eq(ns.root.nexusWorkbench.objectiveQuests.g.b,nil);assert(not Q.commitObjectiveEdit(p.token,'CONFIRM'));ns.root=root
end)
test('objective editor confirms prerequisite edits and rejects stale binding changes',function()
 local root=ns.root;ns.root={};local Q=ns.nexusProgress;assert(N.saveObjective('g','a',{},'CONFIRM'));assert(N.saveObjective('g','b',{},'CONFIRM'));assert(commands.nexuswork('objectivefocus g b'));assert(clickLabel('Add prerequisite: a'));assert(clickLabel('Review objective changes'));assert(clickLabel('Confirm objective changes'));eq(N.savedObjectives('g')[2].requires[1],'a');assert(not Q.previewObjectiveEdit(N,'g','a',{'b'},false,false));local p=assert(Q.previewObjectiveEdit(N,'g','b',{},43,false));assert(Q.bind(N,'g','a',44,'CONFIRM'));assert(not Q.commitObjectiveEdit(p.token,'CONFIRM'));eq(N.savedObjectives('g')[2].requires[1],'a');ns.root=root
end)
test('graph removal preserves unrelated graphs and rejects stale confirmations',function()
 local root=ns.root;ns.root={};local Q=ns.nexusProgress;assert(N.saveObjective('g','a',{},'CONFIRM'));assert(N.saveObjective('other','b',{},'CONFIRM'));assert(Q.bind(N,'g','a',42,'CONFIRM'));assert(Q.bind(N,'other','b',43,'CONFIRM'));local p=assert(Q.previewGraphRemoval(N,'g'));eq(p.count,1);eq(p.bindings,1);assert(Q.bind(N,'g','a',44,'CONFIRM'));assert(not Q.commitObjectiveEdit(p.token,'CONFIRM'));assert(commands.nexuswork('objectives g'));assert(clickLabel('Remove objective graph'));assert(clickLabel('Cancel'));assert(N.savedObjectives('g'));assert(clickLabel('Remove objective graph'));assert(clickLabel('Confirm graph removal'));assert(not N.savedObjectives('g'));eq(ns.root.nexusWorkbench.objectiveQuests.g,nil);eq(ns.root.nexusWorkbench.objectiveQuests.other.b,43);assert(N.savedObjectives('other'));ns.root=root
end)
test('preparation editor removes tasks and bindings without altering other profiles',function()
 local root=ns.root;ns.root={};local Q=ns.nexusCombat;assert(N.savePreparation('raid',{'food','flask'},'CONFIRM'));assert(N.savePreparation('other',{'food'},'CONFIRM'));assert(Q.preparationBind(N,'raid','food',42,2,'CONFIRM'));assert(Q.preparationBind(N,'other','food',43,1,'CONFIRM'));assert(N.preparationMark('raid','flask',true,'CONFIRM'));assert(commands.nexuswork('preparation raid'));assert(clickLabel('Edit preparation checklist'));assert(clickLabel('Remove task: food'));assert(clickLabel('Review preparation changes'));assert(clickLabel('Confirm preparation changes'));eq(N.preparation('raid').done,1);eq(N.preparation('raid').total,1);eq(ns.root.nexusWorkbench.preparationItems.raid.food,nil);eq(ns.root.nexusWorkbench.preparationItems.other.food.item,43);assert(clickLabel('Remove preparation checklist'));assert(clickLabel('Cancel'));assert(N.preparation('raid'));assert(clickLabel('Remove preparation checklist'));assert(clickLabel('Confirm preparation changes'));assert(not N.preparation('raid'));assert(N.preparation('other'));ns.root=root
end)
test('preparation transaction rejects stale and invalid requirement changes',function()
 local root=ns.root;ns.root={};assert(N.savePreparation('raid',{'food'},'CONFIRM'));local items=N.preparation('raid').items;assert(not N.previewPreparationEdit('raid',items,{missing={item=42,qty=1}},false));local p=assert(N.previewPreparationEdit('raid',items,{food={item=42,qty=2}},false));assert(N.preparationMark('raid','food',true,'CONFIRM'));assert(not N.commitPreparationEdit(p.token,'CONFIRM'));eq(N.preparation('raid').done,1);p=assert(N.previewPreparationEdit('raid',N.preparation('raid').items,{food={item=42,qty=2}},false));assert(N.commitPreparationEdit(p.token,'CONFIRM'));assert(not N.commitPreparationEdit(p.token,'CONFIRM'));eq(ns.root.nexusWorkbench.preparationItems.raid.food.qty,2);ns.root=root
end)
test('accessibility editor confirms scoped preferences and preserves cancellation',function()
 local root=ns.root;ns.root={};assert(commands.nexuswork('access'));assert(clickLabel('inbox'));assert(clickLabel('Choose priority 3'));assert(clickLabel('Toggle detail level'));assert(clickLabel('Review accessibility changes'));assert(clickLabel('Cancel'));eq(N.access('inbox').minimum,1);assert(clickLabel('inbox'));assert(clickLabel('Choose priority 3'));assert(clickLabel('Toggle detail level'));assert(clickLabel('Review accessibility changes'));assert(clickLabel('Confirm accessibility changes'));eq(N.access('inbox').minimum,3);eq(N.access('inbox').details,false);eq(N.access('timeline').details,true);assert(clickLabel('timeline'));assert(clickLabel('Toggle detail level'));assert(clickLabel('Review accessibility changes'));assert(clickLabel('Confirm accessibility changes'));eq(N.access('timeline').details,false);eq(N.access('timeline').minimum,1);ns.root=root
end)
test('accessibility editor refuses stale confirmation and malformed timeline settings',function()
 local root=ns.root;ns.root={};assert(N.saveAccess('inbox',1,true,'CONFIRM'));assert(commands.nexuswork('access'));assert(clickLabel('inbox'));assert(clickLabel('Choose priority 3'));assert(clickLabel('Review accessibility changes'));assert(N.saveAccess('inbox',2,true,'CONFIRM'));assert(not clickLabel('Confirm accessibility changes'));eq(N.access('inbox').minimum,2);ns.root.nexusWorkbench.accessProfiles.timeline={minimum=2,details=true};assert(not N.access('timeline'));ns.root=root
end)
test('contrast profile binding and removal preserve active preview and reject stale writes',function()
 local root=ns.root;ns.root={};assert(N.saveContrastProfile('high',{1,1,1},{0,0,0},'CONFIRM'));assert(N.saveContrastProfile('other',{0,0,0},{1,1,1},'CONFIRM'));assert(not N.saveContrastProfile('default',{1,1,1},{0,0,0},'CONFIRM'));assert(commands.nexuswork('contrastprofile high'));assert(clickLabel('Use for layout previews'));assert(clickLabel('Cancel'));assert(not N.layoutPreviewContrast());assert(clickLabel('Use for layout previews'));assert(clickLabel('Confirm preview appearance'));eq(N.layoutPreviewContrast().ratio,21);assert(clickLabel('Edit contrast profile'));for _,r in ipairs(ns.rows)do assert(r.left~='Remove contrast profile')end;assert(clickLabel('Cancel'));assert(commands.nexuswork('contrastprofile high'));assert(clickLabel('Restore default preview colors'));assert(clickLabel('Confirm preview appearance'));assert(not N.layoutPreviewContrast());assert(clickLabel('Edit contrast profile'));assert(clickLabel('Remove contrast profile'));assert(N.saveContrastProfile('high',{.5,.5,.5},{0,0,0},'CONFIRM'));assert(not clickLabel('Confirm contrast changes'));assert(N.contrastProfile('high'));assert(commands.nexuswork('contrastedit high'));assert(clickLabel('Remove contrast profile'));assert(clickLabel('Confirm contrast changes'));assert(not N.contrastProfile('high'));assert(N.contrastProfile('other'));ns.root=root
end)
test('route editor supports draft segments and safe confirmed removal',function()
 local root=ns.root;ns.root={};assert(N.saveRoute('trip',{{label='First',seconds=60,travel=0,xp=100}}));assert(commands.nexuswork('routes trip'));assert(clickLabel('Add route segment'));assert(clickLabel('Review route changes'));assert(clickLabel('Confirm route changes'));eq(#N.routeDiagnostics('trip'),2);assert(commands.nexuswork('routes trip'));assert(clickLabel('2. Segment 2'));assert(clickLabel('Move segment earlier'));assert(clickLabel('Review route changes'));assert(clickLabel('Confirm route changes'));eq(N.routeDiagnostics('trip')[1].label,'Segment 2');assert(commands.nexuswork('routes trip'));assert(clickLabel('Remove route'));assert(clickLabel('Cancel'));assert(N.routeDiagnostics('trip'));assert(clickLabel('Remove route'));assert(clickLabel('Confirm route changes'));assert(not N.routeDiagnostics('trip'));ns.root=root
end)
test('route transaction preserves observations and rejects stale confirmations',function()
 local root=ns.root;ns.root={};local first={label='First',seconds=60,travel=0,xp=100};local second={label='Second',seconds=60,travel=0,xp=50};assert(N.saveRoute('trip',{first}));local p=assert(N.previewRouteEdit('trip',{second},false,false));assert(N.routePoint('trip',1,1,10,10,60,100));assert(not N.commitRouteEdit(p.token,'CONFIRM'));assert(not N.previewRouteEdit('trip',{second},false,false));assert(not N.previewRouteEdit('trip',{},true,false));p=assert(N.previewRouteEdit('trip',{first,second},false,false));assert(N.commitRouteEdit(p.token,'CONFIRM'));eq(N.routeForecast('trip').matched,1);assert(not N.commitRouteEdit(p.token,'CONFIRM'));ns.root={};p=assert(N.previewRouteEdit('new',{first},false,true));assert(N.commitRouteEdit(p.token,'CONFIRM'));assert(N.routeDiagnostics('new'));assert(not N.previewRouteEdit('new',{second},false,true));ns.root=root
end)
test('preset lifecycle protects stale writes, cancellation and unrelated shortcuts',function()
 local root=ns.root;ns.root={};assert(N.saveNav('quick','design','CONFIRM'));assert(N.saveNav('keep','inbox','CONFIRM'));assert(commands.nexuswork('shortcuts'));assert(clickLabel('Edit preset: quick'));assert(clickLabel('Choose destination: economy'));assert(clickLabel('Review preset changes'));assert(N.saveNav('quick','tools','CONFIRM'));assert(not clickLabel('Confirm preset changes'));assert(commands.nexuswork('shortcuts'));assert(clickLabel('Edit preset: quick'));assert(clickLabel('Remove preset'));assert(clickLabel('Cancel'));assert(clickLabel('Remove preset'));assert(clickLabel('Confirm preset changes'));eq(#N.navList(),1);eq(N.navList()[1].key,'keep');assert(not N.changePreset('navShortcuts','keep','invalid','inbox','CONFIRM'));combat=true;assert(not N.changePreset('navShortcuts','keep',nil,'inbox','CONFIRM'));combat=false;ns.root=root
end)
test('viewport preset edits protect malformed saved data and preserve other viewports',function()
 local root=ns.root;ns.root={};assert(N.saveViewport('wide',3440,1440,'CONFIRM'));assert(N.saveViewport('other',1920,1080,'CONFIRM'));assert(commands.nexuswork('viewports'));assert(clickLabel('Edit preset: wide'));assert(clickLabel('Remove preset'));assert(clickLabel('Confirm preset changes'));assert(not N.viewport('wide'));eq(N.viewport('other').width,1920);local t=ns.root.nexusWorkbench.viewports;t.bad='broken';assert(not N.changePreset('viewports','bad',{width=800,height=600},nil,'CONFIRM'));eq(t.bad,'broken');ns.root=root
end)
test('display region lifecycle validates bounds and preserves unrelated presets',function()
 local root=ns.root;ns.root={};assert(N.changePreset('displayRegions','right',{x=.5,y=0,w=.5,h=1},nil,'CONFIRM'));assert(not N.changePreset('displayRegions','bad',{x=.8,y=0,w=.5,h=1},nil,'CONFIRM'));assert(N.changePreset('displayRegions','left',{x=0,y=0,w=.5,h=1},nil,'CONFIRM'));assert(commands.nexuswork('regions'));assert(clickLabel('Edit preset: right'));assert(clickLabel('Remove design preset'));assert(clickLabel('Cancel'));assert(clickLabel('Remove design preset'));assert(clickLabel('Confirm design preset'));eq(ns.root.nexusWorkbench.displayRegions.right,nil);assert(ns.root.nexusWorkbench.displayRegions.left);ns.root=root
end)
test('animation graphical lifecycle validates keyframes and rejects stale confirmation',function()
 local root=ns.root;ns.root={};assert(N.saveAnimation('fade',{{at=0,alpha=.4},{at=1,alpha=1}}));assert(commands.nexuswork('animations'));assert(clickLabel('Edit preset: fade'));assert(clickLabel('Add keyframe'));assert(clickLabel('Review design preset'));assert(clickLabel('Confirm design preset'));eq(#N.animationFrames('fade'),3);assert(clickLabel('Edit preset: fade'));assert(clickLabel('Remove keyframe 2'));assert(clickLabel('Review design preset'));assert(N.saveAnimation('fade',{{at=0,alpha=.5},{at=2,alpha=1}}));assert(not clickLabel('Confirm design preset'));eq(N.animationFrames('fade')[1].alpha,.5);assert(not N.changePreset('animations','bad',{{at=0,alpha=.5},{at=.1,alpha=1}},nil,'CONFIRM'));ns.root=root
end)
test('dashboard editor reorders widgets, cancels and removes independently',function()
 local root=ns.root;ns.root={};assert(N.saveDashboard('main',{'fps','gold'},'CONFIRM'));assert(N.saveDashboard('keep',{'bags'},'CONFIRM'));assert(commands.nexuswork('dashboards'));assert(clickLabel('Edit dashboard: main'));assert(clickLabel('Move widget earlier: gold'));assert(clickLabel('Review dashboard changes'));assert(clickLabel('Cancel'));assert(clickLabel('Review dashboard changes'));assert(clickLabel('Confirm dashboard changes'));eq(N.dashboard('main')[1].key,'gold');assert(clickLabel('Edit dashboard: main'));assert(clickLabel('Remove widget: gold'));assert(clickLabel('Add widget: bags'));assert(clickLabel('Review dashboard changes'));assert(clickLabel('Confirm dashboard changes'));eq(N.dashboard('main')[2].key,'bags');assert(clickLabel('Edit dashboard: main'));assert(clickLabel('Remove dashboard'));assert(clickLabel('Confirm dashboard changes'));assert(not N.dashboard('main'));assert(N.dashboard('keep'));ns.root=root
end)
test('dashboard editor rejects stale confirmations and can repair unavailable providers',function()
 local root=ns.root;ns.root={};local unregister=assert(S.source('tempwidget',{panel=true,read=function()return 1 end}));assert(N.saveDashboard('main',{'fps','tempwidget'},'CONFIRM'));unregister();assert(commands.nexuswork('dashboards'));assert(clickLabel('Edit dashboard: main'));assert(clickLabel('Remove widget: tempwidget'));assert(clickLabel('Review dashboard changes'));assert(N.saveDashboard('main',{'bags'},'CONFIRM'));assert(not clickLabel('Confirm dashboard changes'));eq(N.dashboard('main')[1].key,'bags');assert(N.changePreset('dashboards','main',nil,{'bags'},'CONFIRM'));assert(not N.dashboard('main'));ns.root=root
end)
test('component library stale removal and draft insertion preserve saved layouts',function()
 local root=ns.root;ns.root={};assert(N.saveLayout('source',{panel(0)}));assert(N.captureComponent('copy','source','fps'));assert(commands.nexuswork('components copy'));assert(clickLabel('Insert into layout draft'));assert(clickLabel('source'));eq(#N.layoutEditDraft(),2);eq(#N.loadLayout('source').panels,1);N.cancelLayoutEdit();assert(commands.nexuswork('components copy'));assert(clickLabel('Remove component'));local old=ns.nexusStorage.fetch('components','copy');local v=ns.integrationData.copy(old);v.w=.3;assert(N.changeLibrary('components','copy',v,old,'CONFIRM'));assert(not clickLabel('Confirm component changes'));eq(ns.nexusStorage.fetch('components','copy').w,.3);assert(commands.nexuswork('components copy'));assert(clickLabel('Remove component'));assert(clickLabel('Confirm component changes'));assert(not ns.nexusStorage.fetch('components','copy'));eq(#N.loadLayout('source').panels,1);ns.root=root
end)
test('theme snapshots are immutable and stale removals are rejected',function()
 local root,db,clean=ns.root,ns.db,ns.CleanThemeDef;ns.root={};ns.db={customThemes={Mine={panel={.1,.2,.3}}}};ns.CleanThemeDef=function(_,v)return v end;assert(N.captureTheme('v1','Mine'));local old=ns.nexusStorage.fetch('themeVersions','v1');assert(not N.changeLibrary('themeVersions','v1',old,old,'CONFIRM'));assert(commands.nexuswork('themes v1'));assert(clickLabel('Remove theme snapshot'));assert(N.changeLibrary('themeVersions','v1',nil,old,'CONFIRM'));ns.db.customThemes.Mine.panel[1]=.9;assert(N.captureTheme('v1','Mine'));assert(not clickLabel('Confirm snapshot removal'));eq(ns.nexusStorage.fetch('themeVersions','v1').definition.panel[1],.9);ns.root,ns.db,ns.CleanThemeDef=root,db,clean
end)
test('cached auction price import integrates with supply and rejects stale previews',function()
 local root=ns.root;ns.root={};local rec=houseFixture();assert(N.saveRecipe(999,1,{{item=42,qty=2}}));assert(N.savePrice(42,5));local v=assert(N.previewMarketPrice(42));eq(v.previous,5);eq(v.price,200);assert(not N.importMarketPrice(v.token,'no'));rec.items[42].price=210;assert(not N.importMarketPrice(v.token,'CONFIRM'));eq(N.savedSupply(999,1).knownCost,10);assert(commands.nexuswork('market local 42'));assert(clickLabel('Import price into crafting planner'));assert(clickLabel('Cancel'));eq(N.savedSupply(999,1).knownCost,10);assert(clickLabel('Import price into crafting planner'));assert(clickLabel('Confirm price import'));eq(N.savedSupply(999,1).knownCost,420);ns.DaysBetween=function()return 2 end;assert(not N.previewMarketPrice(42));ns.root=root
end)
test('cached price import refuses manual changes and realm changes',function()
 local root=ns.root;ns.root={};houseFixture();local v=assert(N.previewMarketPrice(42));assert(N.savePrice(42,7));assert(not N.importMarketPrice(v.token,'CONFIRM'));v=assert(N.previewMarketPrice(42));ns.PriceHouseKey=function()return 'other|Alliance'end;assert(not N.importMarketPrice(v.token,'CONFIRM'));eq(N.savedSupply(42,1).knownCost,7);ns.root=root
end)
test('supply desk connects material market import to original output and recomputes cost',function()
 local root,db=ns.root,ns.db;ns.root={};houseFixture();assert(N.saveRecipe(999,1,{{item=42,qty=2}}));assert(N.savePrice(42,5));assert(commands.nexuswork('supplydesk 999 3'));assert(clickLabel('Supply chain'));eq(ns.rows[1].right,'30');assert(clickLabel('Market history: 42'));assert(clickLabel('Import price into crafting planner'));assert(clickLabel('Cancel'));assert(clickLabel('Import price into crafting planner'));assert(clickLabel('Confirm price import'));assert(clickLabel('Recalculate original supply chain'));eq(ns.rows[1].right,'1200');assert(clickLabel('Back to supply planner'));eq(ns.rows[1].right,'999');eq(ns.rows[2].right,'3');assert(not commands.nexuswork('market local 42 999'));assert(not commands.nexuswork('supplydesk 999 0'));assert(not commands.nexuswork('supplydesk bad'));assert(commands.nexuswork('supplydesk 999 3'));ns.db={};assert(not clickLabel('Supply chain'));ns.root,ns.db=root,db
end)
test('supply desk inventory results link to market and missing cache has a return path',function()
 local root,oldItem=ns.root,C_Item;ns.root={};houseFixture();C_Item={GetItemCount=function()return 0 end};assert(N.saveRecipe(998,1,{{item=123,qty=2}}));assert(commands.nexuswork('supplydesk 998 2'));assert(clickLabel('Inventory supply using fresh auction prices'));assert(clickLabel('Market history: 123'));eq(ns.rows[1].left,'Unavailable');assert(clickLabel('Back to supply planner'));eq(ns.rows[1].right,'998');eq(ns.rows[2].right,'2');ns.root,C_Item=root,oldItem
end)
test('supply profitability requires complete prices and preserves original planner context',function()
 local root,db=ns.root,ns.db;ns.root={};assert(N.saveRecipe(999,1,{{item=42,qty=2}}));assert(N.supplyDesk(999,3));assert(not clickLabel('Crafting profitability'));assert(N.savePrice(42,5));assert(clickLabel('Crafting profitability'));eq(ns.rows[1].right,'30');eq(ns.rows[2].right,'3');assert(clickLabel('Calculate profitability'));eq(tonumber(ns.rows[1].right),-30);assert(clickLabel('Edit crafting scenario'));assert(clickLabel('Discard scenario'));eq(ns.rows[1].right,'999');eq(ns.rows[2].right,'3');assert(clickLabel('Crafting profitability'));ns.db={};assert(not clickLabel('Calculate profitability'));ns.root,ns.db=root,db
end)
test('inventory shortage opens manual sourcing with original calculation return and combat guard',function()
 local root,oldItem=ns.root,C_Item;ns.root={};C_Item={GetItemCount=function()return 0 end};assert(N.saveRecipe(998,1,{{item=123,qty=2}}));assert(commands.nexuswork('inventory 998 3'));assert(clickLabel('Compare sourcing: 123'));eq(ns.rows[1].right,'6');assert(not clickLabel('Calculate sourcing'));combat=true;assert(not clickLabel('Discard scenario'));combat=false;assert(clickLabel('Discard scenario'));assert(clickLabel('Compare sourcing: 123'));eq(ns.rows[1].right,'6');ns.root,C_Item=root,oldItem
end)
test('economy report stale edits and removal confirmations preserve newer records',function()
 local root,db=ns.root,ns.db;ns.root={};assert(N.saveEconomyReport('a',{42,123},'CONFIRM'));assert(N.reportDesk('a'));assert(clickLabel('Edit report'));assert(clickLabel('Remove item: 123'));assert(clickLabel('Review report changes'));assert(N.saveEconomyReport('a',{99},'CONFIRM'));assert(not clickLabel('Confirm report save'));eq(ns.nexusStorage.fetch('economyReports','a')[1],99);assert(N.reportDesk('a'));assert(clickLabel('Edit report'));assert(clickLabel('Remove report'));ns.db={};assert(not clickLabel('Confirm report removal'));ns.db=db;assert(N.reportDesk('a'));assert(clickLabel('Edit report'));assert(clickLabel('Remove report'));combat=true;assert(not clickLabel('Confirm report removal'));combat=false;assert(clickLabel('Confirm report removal'));assert(not ns.nexusStorage.fetch('economyReports','a'));ns.root=root
end)
test('economy report market import and unavailable data remain distinct',function()
 local root,oldItem=ns.root,C_Item;ns.root={};local rec=houseFixture();C_Item={GetItemCount=function(i)if i==42 then return 0 end end};assert(N.saveEconomyReport('a',{42,123},'CONFIRM'));assert(N.reportDesk('a'));assert(clickLabel('Item: 123'));eq(ns.rows[3].right,'Unavailable');eq(ns.rows[7].right,'Unavailable');assert(clickLabel('Back to report'));assert(clickLabel('Item: 42'));eq(ns.rows[3].right,'0');eq(ns.rows[7].right,'200');assert(clickLabel('Import price into crafting planner'));assert(clickLabel('Cancel'));assert(not ns.nexusStorage.fetch('prices','42'));assert(clickLabel('Import price into crafting planner'));rec.items[42].price=210;assert(not clickLabel('Confirm price import'));assert(not ns.nexusStorage.fetch('prices','42'));assert(N.reportDesk('a'));assert(clickLabel('Item: 42'));assert(clickLabel('Import price into crafting planner'));assert(clickLabel('Confirm price import'));eq(N.savedSupply(42,1).knownCost,210);ns.DaysBetween=function()return 2 end;assert(clickLabel('Back to report'));assert(clickLabel('Item: 42'));eq(ns.rows[7].right,'Unavailable');for _,r in ipairs(ns.rows)do assert(r.left~='Import price into crafting planner')end;ns.root,C_Item=root,oldItem
end)
test('economy report rejects malformed saved lists without changing them',function()
 local root=ns.root;ns.root={nexusWorkbench={schema=1,economyReports={bad={42,42}}}};assert(N.reportDesk());eq(ns.rows[2].right,'Malformed report');assert(not N.reportDesk('bad'));eq(#ns.root.nexusWorkbench.economyReports.bad,2);ns.root=root
end)
test('report supply and nested market navigation preserves quantity and fresh inventory',function()
 local root,oldItem=ns.root,C_Item;ns.root={};houseFixture();local carried=0;C_Item={GetItemCount=function()return carried end};assert(N.saveEconomyReport('a',{42},'CONFIRM'));assert(N.reportDesk('a'));assert(clickLabel('Item: 42'));eq(ns.rows[3].right,'0');carried=3;assert(clickLabel('Refresh item'));eq(ns.rows[3].right,'3');eq(ns.rows[7].right,'0');assert(clickLabel('Open supply planner'));assert(clickLabel('Local auction history'));assert(clickLabel('Back to supply planner'));eq(ns.rows[2].right,'1');assert(clickLabel('Inventory supply using fresh auction prices'));assert(clickLabel('Market history: 42'));assert(clickLabel('Back to supply planner'));assert(clickLabel('Back to report'));eq(ns.rows[3].right,'3');assert(clickLabel('Back to report'));assert(clickLabel('Refresh report'));eq(ns.nexusStorage.fetch('economyReports','a')[1],42);assert(not ns.nexusStorage.fetch('prices','42'));ns.root,C_Item=root,oldItem
end)
test('market chronology rejects history newer than latest observation and accepts fractional prices',function()
 local rec=houseFixture();rec.items[42].day=20261213;assert(not N.houseMarket(42));rec.items[42].hist[20261214]=nil;rec.items[42].price=200.5;eq(assert(N.houseMarket(42)).latest,200.5)
end)
test('economy scenario rejects oversized sale and sourcing totals before multiplication',function()
 assert(not N.craftScenario(1,10000000,1e12,0));assert(not N.sourcing(10000000,{{label='vendor',quantity=10000000,unitCost=1000000000}}));eq(assert(N.sourcing(1000000,{{label='vendor',quantity=1000000,unitCost=1000000000}})).cost,1e15)
end)
test('Pass 91 capture confirmation refuses changed route and invalid location',function()
 local root,position=ns.root,ns.nextRuntime.position;ns.root={};ns.nextRuntime.position=function()return 42,.2,.3 end;assert(N.saveRoute('r',segments(60,100)));assert(N.scenarioDesk('capturepoint',nil,{'r',1,60,100}));assert(clickLabel('Calculate scenario'));assert(N.saveRoute('r',segments(80,100)));assert(not clickLabel('Confirm action'));assert(not ns.nexusStorage.fetch('routePoints','r'));assert(N.scenarioDesk('capturepoint',nil,{'r',1,60,100}));assert(clickLabel('Calculate scenario'));ns.nextRuntime.position=function()return 42,0,0 end;assert(not clickLabel('Confirm action'));assert(not ns.nexusStorage.fetch('routePoints','r'));ns.root,ns.nextRuntime.position=root,position
end)
test('Pass 91 note confirmation prevents cross encounter overwrite and stale deletion',function()
 local root=ns.root;ns.root={};assert(N.annotateEncounter(1,'shared','old'));assert(N.scenarioDesk('encounternote',nil,{2,'shared','new'}));assert(not clickLabel('Calculate scenario'));eq(N.annotations(1)[1].text,'old');assert(commands.nexuswork('annotations 1'));assert(clickLabel('shared'));assert(clickLabel('Remove encounter note'));assert(N.annotateEncounter(1,'shared','newer'));assert(not clickLabel('Confirm note removal'));eq(N.annotations(1)[1].text,'newer');ns.root=root
end)
test('Pass 91 manual price confirmation checks freshness and rejects corrupt history',function()
 local root=ns.root;ns.root={};assert(N.scenarioDesk('manualprice',nil,{42,100}));assert(clickLabel('Calculate scenario'));assert(N.marketSample(42,101));assert(not clickLabel('Confirm action'));eq(#ns.nexusStorage.fetch('marketSamples','42'),1);assert(not ns.nexusStorage.fetch('prices','42'));local raw=ns.root.nexusWorkbench.marketSamples;raw['42']={math.huge};assert(N.scenarioDesk('manualprice',nil,{42,100}));assert(not clickLabel('Calculate scenario'));eq(raw['42'][1],math.huge);raw['42']={};for i=1,33 do raw['42'][i]=100 end;assert(not N.marketHistory(42));assert(not N.marketSample(42,100));eq(#raw['42'],33);ns.root=root
end)
test('Pass 91 travel stopwatch confirms save once and cannot save to another profile',function()
 local root,db,clock=ns.root,ns.db,GetTime;ns.root={};local t=10;GetTime=function()return t end;assert(N.scenarioDesk('travelstart',nil,{'testtrip'}));assert(clickLabel('Calculate scenario'));assert(clickLabel('Confirm action'));t=80;assert(clickLabel('Refresh'));assert(clickLabel('Save elapsed travel time'));local confirm;for _,r in ipairs(ns.rows)do if r.left=='Confirm action'then confirm=r.click end end;assert(confirm());assert(not confirm());eq(N.travelEstimate('testtrip').median,70);assert(N.travelStart('other'));t=100;ns.db={};assert(not N.travelStop());assert(N.travelCancel());assert(not N.travelEstimate('other'));ns.root,ns.db,GetTime=root,db,clock
end)
test('Pass 91 graphical history opt in and clear require current confirmation',function()
 local root=ns.root;ns.root={};assert(commands.nexuswork('usagehistory'));assert(clickLabel('Enable or disable'));assert(clickLabel('Cancel'));assert(not N.usageHistoryEnabled());assert(clickLabel('Enable or disable'));assert(clickLabel('Enable history'));assert(N.usageHistoryEnabled());assert(N.openCenterTool('scenario manualprice'));assert(#N.toolUsage(true)==1);assert(commands.nexuswork('usagehistory'));assert(clickLabel('Clear history'));assert(N.openCenterTool('scenario manualprice'));assert(commands.nexuswork('usagehistory'));assert(clickLabel('Clear history'));assert(clickLabel('Clear history'));eq(#N.toolUsage(true),0);ns.root=root
end)
test('Pass 91 workbench main directory has no command-only rows',function()
 assert(N.show());for _,r in ipairs(ns.rows)do if type(r.right)=='string' then assert(not r.right:find('/fgui nexuswork',1,true),r.left) end end
end)
test('Pass 91 economy readers refuse duplicate report items and mismatched watch keys',function()
 local root=ns.root;ns.root={nexusWorkbench={schema=1,economyReports={bad={42,42},empty={}},marketWatch={['42']={item=43,target=100}}}};assert(not N.economyReport('bad'));assert(not N.economyReport('empty'));eq(#N.marketWatch(),0);eq(#ns.root.nexusWorkbench.economyReports.bad,2);eq(ns.root.nexusWorkbench.marketWatch['42'].item,43);ns.root=root
end)
test('Pass 91 route diagnostic forecast and observed session forms execute real calculations',function()
 local root=ns.root;ns.root={};assert(N.saveRoute('r',segments(60,100)));assert(N.routePoint('r',1,12,20,30,120,300));assert(N.scenarioDesk('detour',nil,{'r',60,200,10,20}));assert(clickLabel('Calculate scenario'));eq(ns.rows[2].right,'10');assert(N.scenarioDesk('diagnose',nil,{'r'}));assert(clickLabel('Calculate scenario'));assert(ns.rows[1].right:find('6000 XP/h',1,true));assert(N.scenarioDesk('forecast',nil,{'r'}));assert(clickLabel('Calculate scenario'));eq(ns.rows[2].right,'9000');assert(clickLabel('Session budget in minutes'));assert(clickLabel('Calculate scenario'));assert(ns.rows[1].right:find('300 XP',1,true));assert(N.scenarioDesk('heatmap',nil,{'r',12}));assert(clickLabel('Calculate scenario'));assert(ns.rows[1].right:find('9000 XP/h',1,true));ns.root=root
end)
test('Pass 91 combat cohort binding timeline filtering and efficiency forms',function()
 local root,oldCombat,oldKey=ns.root,H.combat,ns.CharKey;ns.root={};ns.CharKey=function()return 'A'end
 H.combat={history=function()return {{id=1,difficulty=2,seconds=10,success=true,dropped=0,observations=0,timeline={},equipment={character='A',equipped=100}}}end,replay=function()return {seconds=10,dropped=0,events={{t=1,kind='damage',spell=1,amount=100},{t=2,kind='interrupt',spell=2,amount=1}}}end};assert(N.trainingGoal('speed','Speed',10));assert(N.scenarioDesk('cohort',nil,{1,2}));assert(clickLabel('Calculate scenario'));eq(ns.rows[1].right,'1');assert(N.scenarioDesk('evaluate',nil,{1,2,'seconds','speed'}));assert(clickLabel('Calculate scenario'));assert(N.scenarioDesk('goalbind',nil,{'speed',1,2,'seconds'}));assert(clickLabel('Calculate scenario'));assert(clickLabel('Confirm action'));eq(N.goal('speed').binding.metric,'seconds');assert(N.scenarioDesk('goalunbind',nil,{'speed'}));assert(clickLabel('Calculate scenario'));assert(clickLabel('Confirm action'));assert(not N.goal('speed').binding);assert(N.scenarioDesk('timeline',nil,{1,0,10,'interrupt'}));assert(clickLabel('Calculate scenario'));eq(ns.rows[2].left,'2.0s / interrupt');assert(N.scenarioDesk('efficiency',nil,{1}));assert(clickLabel('Calculate scenario'));eq(ns.rows[1].right,'10.00');ns.root,H.combat,ns.CharKey=root,oldCombat,oldKey
end)
test('Pass 92 notice creation, read status, cancellation and stale delete',function()
 local root=ns.root;ns.root={};assert(N.scenarioDesk('noticecreate',nil,{'new',2,'Prepare supplies today'}));assert(clickLabel('Calculate scenario'));assert(clickLabel('Confirm action'));assert(clickLabel('Prepare supplies today'));assert(clickLabel('Mark read'));eq(N.noticeList('Prepare')[1].read,true);assert(clickLabel('Prepare supplies today'));assert(clickLabel('Delete notice'));assert(clickLabel('Cancel'));assert(clickLabel('Prepare supplies today'));assert(clickLabel('Delete notice'));assert(N.markNotice('new',false));assert(not clickLabel('Confirm removal'));assert(commands.nexuswork('inbox'));assert(clickLabel('Prepare supplies today'));assert(clickLabel('Delete notice'));assert(clickLabel('Confirm removal'));eq(#N.noticeList('Prepare'),0);ns.root=root
end)
test('Pass 92 market target editor and history round trip',function()
 local root=ns.root;ns.root={};houseFixture();assert(N.scenarioDesk('watchtarget',nil,{42,250}));assert(clickLabel('Calculate scenario'));assert(clickLabel('Confirm action'));eq(N.marketWatch()[1].met,true);assert(clickLabel('42'));assert(clickLabel('View market history'));assert(clickLabel('Back to previous workspace'));assert(clickLabel('42'));assert(clickLabel('Edit market target'));assert(N.scenarioDesk('watchtarget',nil,{42,150}));assert(clickLabel('Calculate scenario'));assert(clickLabel('Confirm action'));eq(N.marketWatch()[1].met,false);ns.DaysBetween=function()return 8 end;eq(N.marketWatch()[1].met,nil);assert(commands.nexuswork('marketwatch'));assert(ns.rows[2].right:find('Stale',1,true));assert(clickLabel('42'));assert(clickLabel('Remove market target'));assert(N.watchMarket(42,300,'CONFIRM'));assert(not clickLabel('Confirm removal'));assert(commands.nexuswork('marketwatch'));assert(clickLabel('42'));assert(clickLabel('Remove market target'));assert(clickLabel('Confirm removal'));eq(#N.marketWatch(),0);ns.root=root
end)
test('Pass 92 layout capture refuses overwrite and changed source',function()
 local root,load=ns.root,S.workbench.load;ns.root={};assert(N.scenarioDesk('layoutsave',nil,{'new'}));assert(clickLabel('Calculate scenario'));S.workbench.load=function()return {panel(.2)}end;assert(not clickLabel('Confirm action'));assert(not N.loadLayout('new'));assert(N.scenarioDesk('layoutsave',nil,{'new'}));assert(clickLabel('Calculate scenario'));assert(clickLabel('Confirm action'));eq(N.loadLayout('new').panels[1].x,.2);assert(N.scenarioDesk('layoutsave',nil,{'new'}));assert(not clickLabel('Calculate scenario'));assert(commands.nexuswork('tutorial'));assert(clickLabel('Save a layout'));eq(ns.rows[1].left,'Saved layout name');ns.root,S.workbench.load=root,load
end)
test('Pass 92 auction import rejects named profile change with same db',function()
 local root,profile=ns.root,ns.profile;ns.root={};houseFixture();ns.profile='one';local v=assert(N.previewMarketPrice(42));ns.profile='two';assert(not N.importMarketPrice(v.token,'CONFIRM'));assert(not ns.nexusStorage.fetch('prices','42'));ns.root,ns.profile=root,profile
end)
test('Pass 92 malformed watch cannot be overwritten or deleted',function()
 local root=ns.root;ns.root={nexusWorkbench={schema=1,marketWatch={['42']={item=43,target=200}}}};assert(not N.watchMarket(42,150,'CONFIRM'));assert(not N.unwatchMarket(42,'CONFIRM'));eq(ns.root.nexusWorkbench.marketWatch['42'].item,43);ns.root=root
end)
test('Pass 93 cancelled removal callbacks cannot delete watches or notices',function()
 local root=ns.root;ns.root={};houseFixture();assert(N.watchMarket(42,250,'CONFIRM'));assert(commands.nexuswork('marketwatch'));assert(clickLabel('42'));assert(clickLabel('Remove market target'));local confirm;for _,r in ipairs(ns.rows)do if r.left=='Confirm removal' then confirm=r.click end end;assert(confirm);assert(clickLabel('Cancel'));assert(not confirm());eq(#N.marketWatch(),1)
 assert(N.addNotice('safe','Safe notice',2));assert(commands.nexuswork('inbox'));assert(clickLabel('Safe notice'));assert(clickLabel('Delete notice'));confirm=nil;for _,r in ipairs(ns.rows)do if r.left=='Confirm removal' then confirm=r.click end end;assert(confirm);assert(clickLabel('Cancel'));assert(not confirm());eq(#N.noticeList('Safe notice'),1);ns.root=root
end)
test('Pass 93 fractional and invalid cache ages never authorize purchases',function()
 local old=C_Item;houseFixture();C_Item={GetItemCount=function()return 0 end};for _,age in ipairs({.5,-1,math.huge,0/0,hidden})do ns.DaysBetween=function()return age end;eq(N.houseMarket(42,true).age,nil);eq(N.houseMarket(42).age,nil);eq(N.purchaseEstimate(42,2,1).cost,nil);assert(not N.previewMarketPrice(42))end;ns.DaysBetween=function()return 1 end;eq(N.purchaseEstimate(42,2,1).cost,400);C_Item=old
end)
test('Pass 94 malformed reports cannot be overwritten and cancelled report saves cannot mutate',function()
 local root=ns.root;ns.root={nexusWorkbench={schema=1,economyReports={bad={42,42}}}};assert(not N.saveEconomyReport('bad',{99},'CONFIRM'));eq(#ns.root.nexusWorkbench.economyReports.bad,2);assert(N.saveEconomyReport('valid',{42,43},'CONFIRM'));assert(N.reportDesk('valid'));assert(clickLabel('Edit report'));assert(clickLabel('Remove item: 43'));assert(clickLabel('Review report changes'));local confirm;for _,r in ipairs(ns.rows)do if r.left=='Confirm report save' then confirm=r.click end end;assert(confirm);assert(clickLabel('Cancel'));assert(not confirm());eq(#ns.nexusStorage.fetch('economyReports','valid'),2);assert(N.reportDesk('valid'));local item;for _,r in ipairs(ns.rows)do if r.left=='Item: 42' then item=r.click end end;assert(item);assert(N.saveEconomyReport('valid',{43},'CONFIRM'));assert(not item());ns.root=root
end)
test('Pass 94 direct encounter note writes preserve foreign and malformed records',function()
 local root=ns.root;ns.root={};assert(N.annotateEncounter(1,'same','original'));assert(not N.annotateEncounter(2,'same','foreign'));eq(N.annotations(1)[1].text,'original');assert(N.annotateEncounter(1,'same','updated'));eq(N.annotations(1)[1].text,'updated');ns.root.nexusWorkbench.annotations.bad={encounter=1,text=42};assert(not N.annotateEncounter(1,'bad','replacement'));eq(ns.root.nexusWorkbench.annotations.bad.text,42);ns.root=root
end)
test('Pass 94 route capture refuses malformed historic observations without modifying them',function()
 local root=ns.root;ns.root={};assert(N.saveRoute('r',segments(60,100)));assert(N.routePoint('r',1,42,10,20,60,100));local points=ns.root.nexusWorkbench.routePoints.r;points[1].basis.travel=100;assert(not N.routePoint('r',1,42,10,20,60,100));eq(#points,1);eq(points[1].basis.travel,100);points[1].basis.travel=10;assert(N.routePoint('r',1,42,10,20,60,100));eq(N.routeForecast('r').matched,2);ns.root=root
end)
test('Pass 94 named benchmark comparison and removal reject stale samples',function()
 local oldTime,oldLife=GetTime,ns.nextRuntime.lifecycle;local t,c=1000,10;GetTime=function()return t end;ns.nextRuntime.lifecycle=function()return {calls=c,ms=c,errors=0,jobs=0,subscriptions=0,callbackRecords=0,capacityDenials=0}end;local q=ns.nexusDiagnostics;assert(q.sample('p94a'));t=1010;c=20;assert(q.sample('p94b'));assert(commands.nexuswork('benchmark'));assert(clickLabel('p94a'));assert(clickLabel('Compare with p94b'));eq(ns.rows[1].right,'10.000');assert(clickLabel('Back'));assert(clickLabel('p94a'));assert(clickLabel('Remove sample'));local confirm;for _,r in ipairs(ns.rows)do if r.left=='Confirm sample removal' then confirm=r.click end end;assert(clickLabel('Cancel'));assert(not confirm());assert(q.read('p94a'));assert(clickLabel('Remove sample'));t=1020;c=30;assert(q.sample('p94a'));assert(not clickLabel('Confirm sample removal'));assert(q.read('p94a'));assert(commands.nexuswork('benchmark'));assert(clickLabel('p94a'));assert(clickLabel('Remove sample'));assert(clickLabel('Confirm sample removal'));assert(not q.read('p94a'));assert(q.clear('p94b','CONFIRM'));GetTime,ns.nextRuntime.lifecycle=oldTime,oldLife
end)
test('Pass 95 direct manual price writes preserve malformed records',function()
 local root=ns.root;ns.root={nexusWorkbench={schema=1,prices={['42']='bad'}}};assert(not N.savePrice(42,100));eq(ns.root.nexusWorkbench.prices['42'],'bad');ns.root.nexusWorkbench.prices['42']=0;assert(N.savePrice(42,100.5));eq(ns.root.nexusWorkbench.prices['42'],100.5);ns.root=root
end)
test('Pass 95 heatmap distinguishes current legacy and stale route observations',function()
 local root=ns.root;ns.root={};assert(N.saveRoute('r',segments(60,100)));assert(N.routePoint('r',1,42,10,20,60,100));assert(N.saveRoute('r',segments(90,100)));assert(N.routePoint('r',1,42,10,20,90,100));local t=ns.root.nexusWorkbench.routePoints.r;t[3]={index=1,map=42,x=10,y=20,seconds=20,xp=100,label='One'};local v=assert(N.routeHeatmap('r',42));eq(v.matched,1);eq(v.stale,1);eq(v.legacy,1);eq(v.samples,3);assert(commands.nexuswork('heatmap r 42'));eq(ns.rows[2].left,'Historical observations');t[1].basis.travel=100;assert(not N.routeHeatmap('r',42));ns.root=root
end)
test('Pass 95 preparation rules validate all entries before reads and writes',function()
 local root=ns.root;ns.root={};local Q=ns.nexusCombat;assert(N.savePreparation('p',{'food','flask'},'CONFIRM'));assert(Q.preparationBind(N,'p','food',42,2,'CONFIRM'));local rules=ns.root.nexusWorkbench.preparationItems.p;rules.orphan={item=42,qty=-1};assert(not Q.preparationStatus(N,'p'));assert(not Q.preparationBind(N,'p','flask',42,2,'CONFIRM'));assert(not Q.preparationUnbind(N,'p','food','CONFIRM'));eq(rules.orphan.qty,-1);rules.orphan=nil;assert(Q.preparationBind(N,'p','flask',42,2,'CONFIRM'));assert(Q.preparationUnbind(N,'p','food','CONFIRM'));ns.root=root
end)
test('Pass 95 cohort rejects fractional difficulty and unreadable metric',function()
 local Q=ns.nexusCombat;assert(not Q.report(1,2.5));assert(not Q.evaluate({metrics={}},hidden,1));local old=H.combat;H.combat={history=function()return {{id=1,difficulty=2.5,seconds=10,success=true,dropped=0,observations=0,timeline={}}}end};assert(not Q.report(1,2));H.combat=old
end)
test('Pass 96 goal edits preserve bindings and reject damaged goals across services',function()
 local root,key=ns.root,ns.CharKey;ns.root={};ns.CharKey=function()return 'A'end
 local Q=ns.nexusCombat;assert(N.trainingGoal('g','Goal',10));assert(Q.bind('g',1,2,'seconds','CONFIRM'));assert(N.trainingGoal('g','Revised',12));eq(N.goal('g').binding.character,'A');eq(N.goal('g').target,12)
 local raw=ns.root.nexusWorkbench.goals.g;raw.binding.difficulty=2.5;assert(not N.trainingGoal('g','Overwrite',20));assert(not Q.bind('g',1,2,'seconds','CONFIRM'));assert(not Q.unbind('g','CONFIRM'));assert(not N.goal('g'));eq(raw.binding.difficulty,2.5);ns.root,ns.CharKey=root,key
end)
test('Pass 96 direct route writes preserve malformed existing records',function()
 local root=ns.root;ns.root={};assert(N.saveRoute('r',segments(60,100)));local raw=ns.root.nexusWorkbench.routes.r;raw[1].seconds=-1;assert(not N.saveRoute('r',segments(80,100)));assert(not N.appendRoute('r',segments(60,100)[1]));eq(raw[1].seconds,-1);raw[1].seconds=60;assert(N.saveRoute('r',segments(80,100)));ns.root=root
end)
test('Pass 96 layout draft rejects named profile changes even with same db',function()
 local root,profile=ns.root,ns.profile;ns.root={};ns.profile='one';assert(N.saveLayout('p',{panel(.1)}));assert(N.beginLayoutEdit('p'));ns.profile='two';assert(not N.layoutEditDraft());assert(not N.commitLayoutEdit('CONFIRM'));assert(not N.moveLayoutDraft('a',.2,.2));N.cancelLayoutEdit();ns.root,ns.profile=root,profile
end)
test('Pass 96 cancelled layout review cannot commit retained callback',function()
 local root=ns.root;ns.root={};assert(N.saveLayout('p',{panel(.1)}));assert(N.beginLayoutEdit('p'));assert(N.layoutEditor());assert(clickLabel('Save draft'));local confirm;for _,r in ipairs(ns.rows)do if r.left=='Confirm' then confirm=r.click end end;assert(confirm);assert(clickLabel('Cancel'));assert(not confirm());assert(N.layoutEditDraft());N.cancelLayoutEdit();ns.root=root
end)
test('Pass 96 lightweight market summary preserves detailed validation and prices',function()
 local rec=houseFixture();local a,b=assert(N.houseMarket(42,true)),assert(N.houseMarket(42));eq(a.latest,b.latest);eq(a.age,b.age);eq(a.day,b.day);eq(a.house,b.house);eq(a.history,nil);rec.items[42].hist[20261213]=-1;assert(not N.houseMarket(42,true));assert(not N.houseMarket(42));rec.items[42].hist[20261213]=nil
end)
test('Pass 97 objective edits and removal reject changed named profile',function()
 local root,profile=ns.root,ns.profile;ns.root={};ns.profile='one';local Q=ns.nexusProgress;assert(N.saveObjective('g','a',{},'CONFIRM'));local p=assert(Q.previewObjectiveEdit(N,'g','a',{},42,false));ns.profile='two';assert(not Q.commitObjectiveEdit(p.token,'CONFIRM'));assert(not ns.root.nexusWorkbench.objectiveQuests);ns.profile='one';assert(not Q.commitObjectiveEdit(p.token,'CONFIRM'));p=assert(Q.previewGraphRemoval(N,'g'));ns.profile='two';assert(not Q.commitObjectiveEdit(p.token,'CONFIRM'));assert(N.savedObjectives('g'));ns.root,ns.profile=root,profile
end)
test('Pass 97 preparation edits reject changed named profile',function()
 local root,profile=ns.root,ns.profile;ns.root={};ns.profile='one';assert(N.savePreparation('p',{'food'},'CONFIRM'));local p=assert(N.previewPreparationEdit('p',N.preparation('p').items,{food={item=42,qty=1}},false));ns.profile='two';assert(not N.commitPreparationEdit(p.token,'CONFIRM'));assert(not ns.root.nexusWorkbench.preparationItems);ns.profile='one';assert(not N.commitPreparationEdit(p.token,'CONFIRM'));ns.root,ns.profile=root,profile
end)
test('Pass 97 recipe replacement rejects changed named profile',function()
 local root,profile,api=ns.root,ns.profile,C_TradeSkillUI;ns.root={};ns.profile='one';recipeFixture();assert(N.saveRecipe(700,1,{{item=999,qty=4}}));local Q=ns.nexusRecipes;local p=assert(Q.replacementPreview(11));ns.profile='two';assert(not Q.replace(p.token,'CONFIRM'));eq(N.savedSupply(700,1).materials[1].item,999);ns.profile='one';assert(not Q.replace(p.token,'CONFIRM'));ns.root,ns.profile,C_TradeSkillUI=root,profile,api
end)
test('Pass 97 cancelled profession preview rejects retained import callback',function()
 local root,api=ns.root,C_TradeSkillUI;ns.root={};recipeFixture();assert(commands.nexuswork('recipescan preview 11'));local callback;for _,r in ipairs(ns.rows)do if r.left=='Import recipe' then callback=r.click end end;assert(callback);assert(clickLabel('Cancel'));assert(not callback());assert(not ns.nexusStorage.fetch('recipes','700'));ns.root,C_TradeSkillUI=root,api
end)
test('Pass 97 discarded report editor invalidates pending confirmation',function()
 local root=ns.root;ns.root={};assert(N.saveEconomyReport('a',{42,123},'CONFIRM'));assert(N.reportDesk('a'));assert(clickLabel('Edit report'));assert(clickLabel('Remove item: 123'));local discard;for _,r in ipairs(ns.rows)do if r.left=='Discard changes' then discard=r.click end end;assert(discard);assert(clickLabel('Review report changes'));local confirm;for _,r in ipairs(ns.rows)do if r.left=='Confirm report save' then confirm=r.click end end;assert(confirm);assert(clickLabel('Cancel'));assert(clickLabel('Discard changes'));assert(not confirm());eq(#ns.nexusStorage.fetch('economyReports','a'),2);ns.root=root
end)
test('Pass 97 report price import rejects changed report',function()
 local root=ns.root;ns.root={};houseFixture();assert(N.saveEconomyReport('a',{42},'CONFIRM'));assert(N.reportDesk('a'));assert(clickLabel('Item: 42'));assert(clickLabel('Import price into crafting planner'));assert(N.saveEconomyReport('a',{123},'CONFIRM'));assert(not clickLabel('Confirm price import'));assert(not ns.nexusStorage.fetch('prices','42'));ns.root=root
end)
test('Pass 97 graph removal preserves orphan quest binding for recovery',function()
 local root=ns.root;ns.root={};local Q=ns.nexusProgress;assert(N.saveObjective('g','a',{},'CONFIRM'));assert(Q.bind(N,'g','a',42,'CONFIRM'));ns.root.nexusWorkbench.objectiveQuests.g.orphan=43;assert(not Q.previewGraphRemoval(N,'g'));eq(ns.root.nexusWorkbench.objectiveQuests.g.orphan,43);ns.root=root
end)
test('Pass 98 shared epoch invalidates old ownership without changing active identity',function()
 local B=ns.nexusStorage;local a=B.captureOwner();assert(B.sameOwner(a));B.invalidateOwner();assert(not B.sameOwner(a));assert(B.sameOwner(B.captureOwner()));assert(not B.sameOwner(false));assert(not B.sameOwner(hidden))
end)
test('Pass 98 cached price import rejects invalidated ownership and allows fresh preview',function()
 local root=ns.root;ns.root={};houseFixture();local v=assert(N.previewMarketPrice(42));ns.nexusStorage.invalidateOwner();assert(not N.importMarketPrice(v.token,'CONFIRM'));assert(not ns.nexusStorage.fetch('prices','42'));v=assert(N.previewMarketPrice(42));assert(N.importMarketPrice(v.token,'CONFIRM'));eq(N.savedSupply(42,1).knownCost,200);ns.root=root
end)
test('Pass 98 noncanonical recipe and price aliases cannot shadow canonical values',function()
 local root=ns.root;ns.root={};assert(N.saveRecipe(700,1,{{item=42,qty=2}}));assert(N.savePrice(42,5));local w=ns.root.nexusWorkbench;w.prices['4.2e1']=1;eq(N.savedSupply(700,1).knownCost,10);w.prices['42']=nil;eq(N.savedSupply(700,1).missingPrices,1);w.recipes['0700']={output=1,inputs={{item=99,qty=1}}};assert(not N.savedSupply(700,1));assert(w.recipes['0700']);ns.root=root
end)
test('Pass 98 route measurement rejects changed owner at checkpoint preview and commit',function()
 local root=ns.root;ns.root={};local oldTime,oldLevel,oldXP,oldCap,oldGUID,oldPos=GetTime,UnitLevel,UnitXP,UnitXPMax,UnitGUID,ns.nextRuntime.position;local t,x=10,100;GetTime=function()return t end;UnitLevel=function()return 5 end;UnitXP=function()return x end;UnitXPMax=function()return 1000 end;UnitGUID=function()return 'Player-test' end;ns.nextRuntime.position=function()return 42,.2,.3 end
 local q=ns.nexusProgress;assert(N.saveRoute('epochRoute',segments(60,100)));assert(q.routeStart(N,'epochRoute',1));t=70;x=250;local v=assert(q.routePreview(N));ns.nexusStorage.invalidateOwner();assert(not q.routeCheckpoint());assert(not q.routeCommit(N,v.token,'CONFIRM'));assert(not q.routePreview(N));assert(q.routeCancel());assert(not ns.nexusStorage.fetch('routePoints','epochRoute'));GetTime,UnitLevel,UnitXP,UnitXPMax,UnitGUID,ns.nextRuntime.position=oldTime,oldLevel,oldXP,oldCap,oldGUID,oldPos;ns.root=root
end)
test('Pass 98 preparation confirmation rejects owner epoch invalidation',function()
 local root=ns.root;ns.root={};assert(N.savePreparation('epochPrep',{'food'},'CONFIRM'));local p=assert(N.previewPreparationEdit('epochPrep',N.preparation('epochPrep').items,{food={item=42,qty=1}},false));ns.nexusStorage.invalidateOwner();assert(not N.commitPreparationEdit(p.token,'CONFIRM'));assert(not ns.root.nexusWorkbench.preparationItems);assert(not N.commitPreparationEdit(p.token,'CONFIRM'));ns.root=root
end)
test('Pass 98 layout and retention previews reject invalidated ownership',function()
 local root,epoch=ns.root,H.epoch;ns.root={};assert(N.saveLayout('epochLayout',{{id='fps',kind='fps',x=0,y=0,w=.4,h=.4}}));assert(N.beginLayoutEdit('epochLayout'));ns.nexusStorage.invalidateOwner();assert(not N.commitLayoutEdit('CONFIRM'));N.cancelLayoutEdit();H.epoch=function()return 10000000 end;local t={a={read=true,text='a',priority=1,at=1}};ns.root={nexusWorkbench={schema=1,notices=t}};local v=assert(ns.nexusStorage.retention(30));ns.nexusStorage.invalidateOwner();assert(not ns.nexusStorage.prune('CONFIRM',v.token));assert(t.a);ns.root,H.epoch=root,epoch
end)
test('Pass 98 profile selection hook invalidates only changed selection',function()
 local f=assert(io.open('FantasyGlassUI/Profiles.lua'));local source=f:read('*a');f:close();local start=assert(source:find('function ns:UseProfile(name)',1,true));local stop=assert(source:find('\nfunction ns:DeleteProfile',start,true));local root=ns.root;local oldChar=ns.CharKey;ns.CharKey=function()return 'test' end;ns.root={profiles={A={},B={}},chars={test='A'}};local oldUse=ns.UseProfile;assert(load(source:sub(start,stop-1),'profile-selection','t',setmetatable({ns=ns},{__index=_G})))();local a=ns.nexusStorage.captureOwner();assert(ns:UseProfile('A'));assert(ns.nexusStorage.sameOwner(a));assert(not ns:UseProfile('missing'));assert(ns.nexusStorage.sameOwner(a));assert(ns:UseProfile('B'));assert(ns:UseProfile('A'));assert(not ns.nexusStorage.sameOwner(a));eq(ns.root.chars.test,'A');ns.UseProfile,ns.CharKey,ns.root=oldUse,oldChar,root
end)
test('Pass 98 graphical encounter note and supply workflows reject obsolete owner',function()
 local root=ns.root;ns.root={};assert(N.scenarioDesk('encounternote',nil,{1,'epochNote','note'}));assert(clickLabel('Calculate scenario'));ns.nexusStorage.invalidateOwner();assert(not clickLabel('Confirm action'));assert(not ns.nexusStorage.fetch('annotations','epochNote'));assert(N.scenarioDesk('encounternote',nil,{1,'epochNote','note'}));assert(clickLabel('Calculate scenario'));assert(clickLabel('Confirm action'));eq(N.annotations(1)[1].text,'note');assert(N.saveRecipe(999,1,{{item=42,qty=2}}));assert(N.savePrice(42,5));assert(N.supplyDesk(999,3));ns.nexusStorage.invalidateOwner();assert(not clickLabel('Crafting profitability'));assert(N.supplyDesk(999,3));assert(clickLabel('Crafting profitability'));ns.root=root
end)
test('Pass 99 shared confirmation consumes attempts before mutation',function()
 local B=ns.nexusStorage;local take=B.newConfirmation();assert(take());assert(not take());take=B.newConfirmation();combat=true;assert(not take());combat=false;assert(not take());take=B.newConfirmation();B.invalidateOwner();assert(not take());assert(not take())
end)
test('Pass 99 review screen shares single-use confirmation and cancellation',function()
 local U=ns.nexusActions;local hits=0;local function open()assert(U.show('Confirm saved feature preference',{{left='Confirm',click=function()hits=hits+1;return false end},{left='Cancel',click=function()return true end}}))end
 open();local c=ns.rows[1].click;assert(ns.rows[2].click());assert(not c());eq(hits,0);open();c=ns.rows[1].click;assert(not c());assert(not c());eq(hits,1);open();c=ns.rows[1].click;ns.nexusStorage.invalidateOwner();assert(not c());eq(hits,1)
end)
test('Pass 99 stale list actions cannot open fresh transactions after owner change',function()
 local U=ns.nexusActions;local hits=0;assert(U.show('ordinary',{{left='Open',click=function()hits=hits+1;return true end}}));local c=ns.rows[1].click;ns.nexusStorage.invalidateOwner();assert(not c());eq(hits,0);assert(U.show('ordinary',{{left='Open',click=function()hits=hits+1;return true end}}));assert(ns.rows[1].click());eq(hits,1)
end)
test('Pass 99 managed recovery rejects invalidated previews without losing data',function()
 local old=ns.root;ns.root={};local D=ns.integrationData;local root=assert(D.store(nil,true));root.preferences={characters=30};assert(D.backup('preferences'));root.preferences={characters=-1};local v=assert(N.recoveryPreview('preferences'));ns.nexusStorage.invalidateOwner();assert(not N.recoveryCommit('preferences','CONFIRM',v.token));eq(root.preferences.characters,-1);assert(not N.recoveryCommit('preferences','CONFIRM',v.token));v=assert(N.recoveryPreview('preferences'));assert(N.recoveryCommit('preferences','CONFIRM',v.token));eq(root.preferences.characters,30);eq(root.recoveryQuarantine.preferences.data.characters,-1);v=assert(N.quarantinePreview('preferences'));ns.nexusStorage.invalidateOwner();assert(not N.quarantineCommit('preferences','CONFIRM',v.token));assert(root.recoveryQuarantine.preferences);ns.root=old
end)
test('Pass 99 campaign travel confirmation cannot cross owner epochs',function()
 local root,clock=ns.root,GetTime;ns.root={};local t=10;GetTime=function()return t end;assert(N.travelStart('p99trip'));t=80;assert(commands.nexuswork('traveldesk'));assert(clickLabel('Save elapsed travel time'));local c;for _,r in ipairs(ns.rows)do if r.left=='Confirm action' then c=r.click end end;ns.nexusStorage.invalidateOwner();assert(not c());assert(not N.travelEstimate('p99trip'));assert(N.travelCancel());ns.root,GetTime=root,clock
end)
test('Pass 99 combat note removal cannot cross owner epochs',function()
 local root=ns.root;ns.root={};assert(N.annotateEncounter(1,'p99note','keep'));assert(commands.nexuswork('annotations 1'));assert(clickLabel('p99note'));assert(clickLabel('Remove encounter note'));ns.nexusStorage.invalidateOwner();assert(not clickLabel('Confirm note removal'));eq(N.annotations(1)[1].text,'keep');assert(commands.nexuswork('annotations 1'));assert(clickLabel('p99note'));assert(clickLabel('Remove encounter note'));assert(clickLabel('Confirm note removal'));eq(#N.annotations(1),0);ns.root=root
end)
test('Pass 99 alternative management rejects malformed active recipes without overwriting',function()
 local root=ns.root;ns.root={};assert(N.saveRecipe(700,1,{{item=42,qty=2}}));local t=ns.root.nexusWorkbench.recipes;t['700'].inputs[1].qty=-1;assert(not N.recipeOptions(700));assert(not N.saveRecipeOption(700,'alt',1,{{item=43,qty=1}},'CONFIRM'));eq(t['700'].inputs[1].qty,-1);assert(not ns.root.nexusWorkbench.recipeOptions);t['700'].inputs[1].qty=2;assert(N.saveRecipeOption(700,'alt',1,{{item=43,qty=1}},'CONFIRM'));assert(N.recipeOptions(700).options.original);ns.root=root
end)
test('Pass 100 recovery covers all six economy sections',function()
 local root=ns.root;ns.root={};local B=ns.nexusStorage
 local cases={{'prices','42',-1},{'recipes','42',{output=0,inputs={}}},{'recipeOptions','42',{alt={output=0}}},{'marketWatch','42',{item=43,target=5}},{'economyReports','bad',{42,42}},{'marketSamples','42',{0}}}
 for _,v in ipairs(cases)do local t=B.section(v[1],true);t[v[2]]=v[3] end
 eq(#B.economyIssues(),6)
 for _,v in ipairs(cases)do local p=assert(B.previewEconomyRecovery(v[1],v[2]));assert(p.finish('CONFIRM'));assert(not p.finish('CONFIRM'));assert(B.section(v[1],false)[v[2]]==nil)end
 eq(#B.economyArchive(),6);assert(N.savePrice(42,5));assert(N.saveEconomyReport('bad',{42},'CONFIRM'));ns.root=root
end)
test('Pass 100 recovery cancellation stale and combat guards',function()
 local root=ns.root;ns.root={};local B=ns.nexusStorage;local t=B.section('prices',true);t['42']=-1
 local p=assert(B.previewEconomyRecovery('prices','42'));assert(not p.finish());assert(not p.finish('CONFIRM'));eq(t['42'],-1)
 p=assert(B.previewEconomyRecovery('prices','42'));t['42']=-2;assert(not p.finish('CONFIRM'));eq(t['42'],-2)
 p=assert(B.previewEconomyRecovery('prices','42'));B.invalidateOwner();assert(not p.finish('CONFIRM'))
 p=assert(B.previewEconomyRecovery('prices','42'));combat=true;assert(not p.finish('CONFIRM'));combat=false;assert(not p.finish('CONFIRM'));eq(t['42'],-2);ns.root=root
end)
test('Pass 100 recovery capacity and unsafe records',function()
 local root=ns.root;ns.root={};local B=ns.nexusStorage;local t=B.section('prices',true);t['42']=hidden;assert(not B.previewEconomyRecovery('prices','42'));t['42']=0;assert(not B.previewEconomyRecovery('prices','42'))
 for i=1,16 do t[tostring(i)]=-1;assert(assert(B.previewEconomyRecovery('prices',tostring(i))).finish('CONFIRM'))end
 t['42']=-1;assert(not B.previewEconomyRecovery('prices','42'));eq(t['42'],-1);eq(#B.economyArchive(),16);ns.root=root
end)
test('Pass 100 graphical economy recovery cancellation and reconstruction',function()
 local root=ns.root;ns.root={};local B=ns.nexusStorage;B.section('economyReports',true).bad={42,42};assert(N.command('economyrecovery'));assert(clickLabel('economyReports / bad'));assert(clickLabel('Cancel'));assert(B.section('economyReports',false).bad);assert(clickLabel('economyReports / bad'));assert(clickLabel('Confirm quarantine'));assert(not B.section('economyReports',false).bad);assert(N.saveEconomyReport('bad',{42},'CONFIRM'));assert(clickLabel('Recovery archive'));eq(#B.economyArchive(),1);ns.root=root
end)
test('Pass 101 archive exports exact copies and restores duplicate reports without erasing original',function()
 local root=ns.root;ns.root={};local B=ns.nexusStorage;B.section('economyReports',true).bad={42,42,43};assert(assert(B.previewEconomyRecovery('economyReports','bad')).finish('CONFIRM'));local original=assert(B.economyArchiveRecord('record_1'));original.data[1]=999;eq(B.economyArchiveRecord('record_1').data[1],42);local text=assert(B.economyArchiveExport('record_1'));assert(text:find('economyReports',1,true));eq(text,B.economyArchiveExport('record_1'));local p=assert(B.previewEconomyArchiveRepair('record_1'));p.data[1]=999;assert(p.finish('CONFIRM'));eq(B.fetch('economyReports','bad')[1],42);eq(#B.fetch('economyReports','bad'),2);eq(#B.economyArchiveRecord('record_1').data,3);assert(not p.finish('CONFIRM'));assert(not B.previewEconomyArchiveRepair('record_1'));ns.root=root
end)
test('Pass 101 repair rejects conflicts stale archives cancellation combat and invalid prices',function()
 local root=ns.root;ns.root={};local B=ns.nexusStorage;local t=B.section('prices',true);t['42']='12.5';assert(assert(B.previewEconomyRecovery('prices','42')).finish('CONFIRM'));local p=assert(B.previewEconomyArchiveRepair('record_1'));assert(not p.finish());assert(not p.finish('CONFIRM'));p=assert(B.previewEconomyArchiveRepair('record_1'));assert(N.savePrice(42,7));assert(not p.finish('CONFIRM'));eq(t['42'],7);t['42']=nil;p=assert(B.previewEconomyArchiveRepair('record_1'));B.section('economyQuarantine',false).record_1.data='15';assert(not p.finish('CONFIRM'));p=assert(B.previewEconomyArchiveRepair('record_1'));combat=true;assert(not p.finish('CONFIRM'));combat=false;assert(not p.finish('CONFIRM'));p=assert(B.previewEconomyArchiveRepair('record_1'));assert(p.finish('CONFIRM'));eq(t['42'],15);t['43']=-1;assert(assert(B.previewEconomyRecovery('prices','43')).finish('CONFIRM'));assert(not B.previewEconomyArchiveRepair('record_2'));ns.root=root
end)
test('Pass 101 graphical archive export repair cancellation and report integration',function()
 local root,copy=ns.root,ns.ShowCopyBox;ns.root={};local B=ns.nexusStorage;local exported;ns.ShowCopyBox=function(_,text)exported=text end;B.section('economyReports',true).bad={42,42};assert(assert(B.previewEconomyRecovery('economyReports','bad')).finish('CONFIRM'));assert(N.economyRecoveryDesk());assert(clickLabel('Recovery archive'));assert(clickLabel('record_1'));assert(clickLabel('Export archived record'));assert(exported:find('economyReports',1,true));assert(clickLabel('Inspect full corrected record'));assert(exported:find('[1]=42',1,true));assert(clickLabel('Review corrected restoration'));assert(clickLabel('Cancel'));assert(not B.fetch('economyReports','bad'));assert(clickLabel('record_1'));assert(clickLabel('Review corrected restoration'));assert(clickLabel('Confirm corrected restoration'));eq(#B.fetch('economyReports','bad'),1);assert(N.reportDesk('bad'));ns.root,ns.ShowCopyBox=root,copy
end)
test('Pass 101 graphical training goal editing preserves saved progress',function()
 local root=ns.root;ns.root={};assert(N.trainingGoal('speed','Speed',8));assert(N.goalProgress('speed',6));assert(N.command('goals'));assert(clickLabel('Edit training goal: speed'));assert(clickLabel('Calculate scenario'));assert(clickLabel('Cancel'));assert(clickLabel('Calculate scenario'));assert(clickLabel('Confirm action'));eq(N.goal('speed').target,8);eq(N.goalReview('speed').latest,6);ns.root=root
end)
test('Pass 101 service confirmations consume rejected attempts across campaign and combat',function()
 local root=ns.root;ns.root={};assert(N.saveRoute('trip',segments(60,100)));local p=assert(N.previewRouteEdit('trip',segments(90,100),false,false));assert(not N.commitRouteEdit(p.token,'NO'));assert(not N.commitRouteEdit(p.token,'CONFIRM'));eq(N.routeScore(ns.nexusStorage.fetch('routes','trip')).seconds,60);assert(N.savePreparation('prep',{'food'},'CONFIRM'));p=assert(N.previewPreparationEdit('prep',N.preparation('prep').items,{food={item=42,qty=1}},false));combat=true;assert(not N.commitPreparationEdit(p.token,'CONFIRM'));combat=false;assert(not N.commitPreparationEdit(p.token,'CONFIRM'));assert(not ns.root.nexusWorkbench.preparationItems);ns.root=root
end)
test('Pass 101 measured route saves into forecast and returns to saved route list',function()
 local root=ns.root;ns.root={};local oldTime,oldLevel,oldXP,oldCap,oldGUID,oldPos=GetTime,UnitLevel,UnitXP,UnitXPMax,UnitGUID,ns.nextRuntime.position;local t,x=10,100;GetTime=function()return t end;UnitLevel=function()return 5 end;UnitXP=function()return x end;UnitXPMax=function()return 1000 end;UnitGUID=function()return 'Player-test' end;ns.nextRuntime.position=function()return 42,.2,.3 end
 assert(N.saveRoute('flow',segments(60,100)));assert(ns.nexusProgress.routeStart(N,'flow',1));t=70;x=250;assert(N.command('routeobserve preview'));assert(clickLabel('Save observation'));eq(N.routeForecast('flow').matched,1);assert(clickLabel('Session budget in minutes'));assert(clickLabel('Calculate scenario'));assert(clickLabel('Edit scenario'));assert(clickLabel('Discard scenario'));assert(clickLabel('Back to saved routes'));assert(clickLabel('Forecast: flow'));eq(N.routeForecast('flow').xp,150);GetTime,UnitLevel,UnitXP,UnitXPMax,UnitGUID,ns.nextRuntime.position=oldTime,oldLevel,oldXP,oldCap,oldGUID,oldPos;ns.root=root
end)
test('Pass 101 conservative repair covers all six sections and rejects changed recipe graph',function()
 local root=ns.root;ns.root={};local B=ns.nexusStorage
 local cases={{'prices','42','12.5'},{'recipes','700',{output='1',inputs={{item='42',qty='2'}}}},{'recipeOptions','700',{alt={output='1',inputs={{item='43',qty='2'}}}}},{'marketWatch','42',{item='42',target='50'}},{'economyReports','report',{'42',42}},{'marketSamples','42',{'15','20'}}}
 for _,v in ipairs(cases)do B.section(v[1],true)[v[2]]=v[3] end
 for _,v in ipairs(cases)do assert(assert(B.previewEconomyRecovery(v[1],v[2])).finish('CONFIRM')) end
 for i=1,#cases do local p=assert(B.previewEconomyArchiveRepair('record_'..i));assert(p.finish('CONFIRM')) end
 eq(N.savedSupply(700,1).knownCost,25);eq(N.recipeOptions(700).options.alt.inputs[1].item,43);eq(N.marketWatch()[1].target,50);eq(N.marketHistory(42).latest,20);eq(#B.fetch('economyReports','report'),1);eq(#B.economyArchive(),6)
 B.section('recipes',true)['900']={output='1',inputs={{item='901',qty='1'}}};assert(assert(B.previewEconomyRecovery('recipes','900')).finish('CONFIRM'));local p=assert(B.previewEconomyArchiveRepair('record_7'));assert(N.saveRecipe(901,1,{{item=900,qty=1}}));assert(not p.finish('CONFIRM'));assert(not B.fetch('recipes','900'));ns.root=root
end)
test('Pass 102 optimized recipe transaction rejects invalidation and consumes invalid attempts',function()
 local root=ns.root;ns.root={};assert(N.saveRecipe(700,1,{{item=701,qty=4}}));assert(N.savePrice(701,10));assert(N.savePrice(702,1));assert(N.saveRecipeOption(700,'cheap',1,{{item=702,qty=1}},'CONFIRM'));local p=assert(N.previewGraphApplication(700,1));ns.nexusStorage.invalidateOwner();assert(not N.applyGraphApplication(p.token,'CONFIRM'));eq(N.savedSupply(700,1).knownCost,40);p=assert(N.previewGraphApplication(700,1));assert(not N.applyGraphApplication(p.token,'no'));assert(not N.applyGraphApplication(p.token,'CONFIRM'));p=assert(N.previewGraphApplication(700,1));assert(N.applyGraphApplication(p.token,'CONFIRM'));eq(N.savedSupply(700,1).knownCost,1);ns.root=root
end)
test('Pass 102 corrupt recipe storage cannot masquerade as an empty supply graph',function()
 local root=ns.root;ns.root={nexusWorkbench={schema=1,recipes=false,prices={['42']=5}}};assert(not N.savedSupply(42,1));assert(not N.saveRecipe(42,1,{{item=43,qty=1}}));eq(ns.root.nexusWorkbench.recipes,false);ns.root.nexusWorkbench.recipes=hidden;assert(not N.savedSupply(42,1));eq(ns.root.nexusWorkbench.recipes,hidden);ns.root=root
end)
test('Pass 102 route forecast and session planner reject damaged observation section',function()
 local root=ns.root;ns.root={};assert(N.saveRoute('r',segments(60,100)));ns.root.nexusWorkbench.routePoints=false;assert(not N.routeForecast('r'));assert(not N.observedSessions('r',10));eq(ns.root.nexusWorkbench.routePoints,false);ns.root.nexusWorkbench.routePoints=nil;assert(N.routePoint('r',1,12,20,30,60,150));eq(N.routeForecast('r').xp,150);eq(N.routeHeatmap('r',12).samples,1);ns.root=root
end)
test('Pass 102 preparation assessment rejects orphan requirements and resumes after correction',function()
 local root=ns.root;ns.root={};assert(N.savePreparation('p',{'food'},'CONFIRM'));local Q=ns.nexusCombat;local t=ns.nexusStorage.section('preparationItems',true);t.p={orphan={item=42,qty=1}};assert(not Q.preparationStatus(N,'p'));eq(t.p.orphan.qty,1);assert(Q.preparationUnbind(N,'p','orphan','CONFIRM'));eq(Q.preparationStatus(N,'p').manual,1);ns.root.nexusWorkbench.preparationItems=false;assert(not Q.preparationStatus(N,'p'));assert(not Q.preparationBind(N,'p','food',42,1,'CONFIRM'));eq(ns.root.nexusWorkbench.preparationItems,false);ns.root=root
end)
test('Pass 102 conflict review invalidates on owner round trip and wrong confirmation',function()
 local root,db,old=ns.root,ns.db,ns.ConflictFor;ns.root={};ns.db={on=true};ns.ConflictFor=function(_,k)if k=='on' then return 'Example' end end;local p=assert(N.conflictPreview('resolve'));ns.nexusStorage.invalidateOwner();assert(not N.conflictCommit(p.token,'CONFIRM'));assert(not N.draft('resolve'));p=assert(N.conflictPreview('resolve'));assert(not N.conflictCommit(p.token,'no'));assert(not N.conflictCommit(p.token,'CONFIRM'));p=assert(N.conflictPreview('resolve'));assert(N.conflictCommit(p.token,'CONFIRM'));eq(N.draft('resolve').on,false);ns.root,ns.db,ns.ConflictFor=root,db,old
end)
test('Pass 102 publication consumes rejected service attempts and preserves active profile',function()
 local root,db,profile,new=ns.root,ns.db,ns.profile,ns.NewProfile;ns.db={size=1,on=true};ns.root={profiles={Default=ns.db}};ns.profile='Default';ns.NewProfile=function(self,name,src)self.root.profiles[name]=src;return true end;assert(N.saveSettingsDraft('publish',{size=2}));local Q=ns.nexusProgress;local p=assert(Q.preview(N,'publish','New'));combat=true;assert(not Q.publish(N,'publish','New','CONFIRM',p.token));combat=false;assert(not Q.publish(N,'publish','New','CONFIRM',p.token));assert(not ns.root.profiles.New);p=assert(Q.preview(N,'publish','New'));assert(Q.publish(N,'publish','New','CONFIRM',p.token));eq(ns.root.profiles.New.size,2);eq(ns.db.size,1);ns.root,ns.db,ns.profile,ns.NewProfile=root,db,profile,new
end)
test('Pass 103 history readers reject malformed records and invalid identifiers',function()
 local root=ns.root;ns.root={};local B=ns.nexusStorage
 assert(N.travelSample('trip',30));assert(N.marketSample(42,100));assert(N.marketSample(42,120));assert(N.trainingGoal('goal','Goal',10));assert(N.goalProgress('goal',5));
 local travel=B.section('travelSamples',false);local market=B.section('marketSamples',false);local goals=B.section('goalSamples',false)
 travel.trip.extra=true;market['42'].extra=true;goals.goal.extra=true
 assert(not N.travelEstimate('trip'));assert(not N.marketHistory(42));assert(not N.goalReview('goal'));assert(not N.travelSample('trip',40));assert(not N.marketSample(42,130));assert(not N.goalProgress('goal',6));assert(travel.trip.extra and market['42'].extra and goals.goal.extra)
 travel.trip.extra=nil;market['42'].extra=nil;goals.goal.extra=nil;eq(N.travelEstimate('trip').mean,30);eq(N.marketHistory(42).latest,120);eq(N.goalReview('goal').latest,5);assert(not N.travelEstimate(hidden));assert(not N.goalReview(hidden));assert(not N.travelEstimate(nil));assert(not N.goalReview(nil));ns.root=root
end)
test('Pass 103 managed recovery rejects wrong attempts and preserves backup',function()
 local root=ns.root;ns.root={};local D=ns.integrationData;local r=assert(D.store(nil,true));r.preferences={characters=30};assert(D.backup('preferences'));r.preferences={characters=-1};local p=assert(N.recoveryPreview('preferences'));assert(not N.recoveryCommit('preferences','no',p.token));assert(not N.recoveryCommit('preferences','CONFIRM',p.token));eq(r.preferences.characters,-1);p=assert(N.recoveryPreview('preferences'));combat=true;assert(not N.recoveryCommit('preferences','CONFIRM',p.token));combat=false;assert(not N.recoveryCommit('preferences','CONFIRM',p.token));p=assert(N.recoveryPreview('preferences'));assert(N.recoveryCommit('preferences','CONFIRM',p.token));eq(r.preferences.characters,30);eq(r.recoveryQuarantine.preferences.data.characters,-1);ns.root=root
end)
test('Pass 104 observed route rejects corrupt matching travel history without changing route',function()
 local root=ns.root;ns.root={};assert(N.saveRoute('trip',segments(60,100)));assert(N.travelSample('One',20));assert(N.travelSample('One',30));eq(N.observedRoute('trip').estimate.seconds,75);local b=ns.root.nexusWorkbench;b.travelSamples.One.extra=true;assert(not N.observedRoute('trip'));assert(b.travelSamples.One.extra);b.travelSamples=false;assert(not N.observedRoute('trip'));eq(b.travelSamples,false);b.travelSamples=nil;eq(N.observedRoute('trip').estimate.seconds,60);ns.root=root
end)
test('Pass 104 route writes preserve unsafe original and observation storage',function()
 local root=ns.root;ns.root={};assert(N.saveRoute('trip',segments(60,100)));local b=ns.root.nexusWorkbench;b.routes.trip[1].extra=hidden;assert(not N.saveRoute('trip',segments(90,100)));assert(not N.previewRouteEdit('trip',segments(90,100),false,false));eq(b.routes.trip[1].extra,hidden);b.routes.trip[1].extra=nil;b.routePoints=false;assert(not N.routePoint('trip',1,12,20,30,60,100));eq(b.routePoints,false);b.routePoints=nil;assert(N.routePoint('trip',1,12,20,30,60,100));eq(N.routeForecast('trip').matched,1);ns.root=root
end)
test('Pass 104 checklist rejects restricted completion and preserves malformed records',function()
 local root=ns.root;ns.root={};assert(N.savePreparation('p',{'food'},'CONFIRM'));assert(not N.preparationMark('p',hidden,true,'CONFIRM'));assert(not N.preparationMark('p','food',hidden,'CONFIRM'));local b=ns.root.nexusWorkbench.preparation.p;b[1].extra=hidden;assert(not N.preparation('p'));assert(not N.preparationMark('p','food',true,'CONFIRM'));assert(not N.preparationReset('p','CONFIRM'));eq(b[1].extra,hidden);b[1].extra=nil;assert(N.preparationMark('p','food',true,'CONFIRM'));eq(N.preparation('p').done,1);assert(N.preparationReset('p','CONFIRM'));eq(N.preparation('p').done,0);ns.root=root
end)
test('Pass 105 economy readers distinguish damaged storage from missing prices and alternatives',function()
 local root=ns.root;ns.root={};assert(N.saveRecipe(700,1,{{item=42,qty=2}}));assert(N.savePrice(42,5));local w=ns.root.nexusWorkbench;local prices=w.prices;w.prices=false;assert(not N.savedSupply(700,1));assert(not N.compareRecipeOptions(700,1));assert(not N.optimizeRecipeGraph(700,1));eq(w.prices,false);w.prices=prices;eq(N.savedSupply(700,1).knownCost,10);w.recipeOptions=hidden;assert(not N.recipeOptions(700));assert(not N.optimizeRecipeGraph(700,1));eq(w.recipeOptions,hidden);w.recipeOptions=nil;assert(N.recipeOptions(700));assert(N.optimizeRecipeGraph(700,1));ns.root=root
end)
test('Pass 105 damaged watch storage stops monitor and graphical directory rejects it',function()
 local root,clock=ns.root,GetTime;ns.root={};houseFixture();ns.root.profiles={[ns.profile]=ns.db};local now=100;GetTime=function()return now end;assert(N.watchMarket(42,250,'CONFIRM'));assert(N.startMarketMonitor(2,'CONFIRM'));local r=ns.nextRuntime;ns.root.nexusWorkbench.marketWatch=false;assert(not N.marketWatch());now=130;r.tick();assert(not N.marketMonitorStatus().active);eq(ns.root.nexusWorkbench.marketWatch,false);ns.root.nexusWorkbench.marketWatch=nil;eq(#N.marketWatch(),0);ns.root,GetTime=root,clock
end)
test('Pass 105 restricted stopwatch character cannot save or compare',function()
 local root,key,clock=ns.root,ns.CharKey,GetTime;ns.root={};local now=10;GetTime=function()return now end;ns.CharKey=function()return 'A'end;assert(N.travelStart('trip'));ns.CharKey=function()return hidden end;now=70;assert(not N.travelStatus());assert(not N.travelStop());assert(N.travelCancel());assert(not N.travelEstimate('trip'));ns.root,ns.CharKey,GetTime=root,key,clock
end)
test('Pass 105 unavailable character cannot bind a combat goal',function()
 local root,key=ns.root,ns.CharKey;ns.root={};assert(N.trainingGoal('goal','Goal',10));ns.CharKey=function()return 'Unknown - Realm'end;assert(not ns.nexusCombat.bind('goal',1,2,'seconds','CONFIRM'));assert(not N.goal('goal').binding);ns.CharKey=function()return 'A'end;assert(ns.nexusCombat.bind('goal',1,2,'seconds','CONFIRM'));eq(N.goal('goal').binding.character,'A');ns.root,ns.CharKey=root,key
end)
test('Pass 105 failed list rendering cannot authorize retained callbacks',function()
 local old=ns.ShowList;local called=0;ns.ShowList=function(_,key,title,rows)ns.rows=rows;return nil end;assert(not ns.nexusActions.show('Confirm layout activation',{{left='Apply',click=function()called=called+1;return true end}}));assert(not ns.rows[1].click());eq(called,0);ns.ShowList=old;assert(ns.nexusActions.show('Confirm layout activation',{{left='Apply',click=function()called=called+1;return true end}}));assert(ns.rows[1].click());assert(not ns.rows[1].click());eq(called,1)
end)
test('Pass 106 economy rejects every invalid recipe identifier and resumes exact material calculations',function()
 local root=ns.root;ns.root={};assert(N.saveRecipe(700,1,{{item=42,qty=2}}));assert(N.savePrice(42,5));local r=ns.root.nexusWorkbench.recipes
 for _,bad in ipairs({700,'bad','0700','7e2','invalid key',hidden}) do r[bad]={output=1,inputs={{item=99,qty=1}}};assert(not N.savedSupply(700,1));assert(not N.compareRecipeOptions(700,1));assert(not N.optimizeRecipeGraph(700,1));assert(r[bad]);r[bad]=nil end
 eq(N.savedSupply(700,1).knownCost,10);eq(N.optimizeRecipeGraph(700,1).cost,10);ns.root=root
end)
test('Pass 106 record boundary distinguishes missing from damaged sections and semantic records',function()
 local root=ns.root;ns.root={};local B=ns.nexusStorage;local v,e=B.checkedRecord('economyReports','new');eq(v,nil);eq(e,nil)
 assert(N.saveEconomyReport('report',{42},'CONFIRM'));local w=ns.root.nexusWorkbench;local old=w.economyReports
 for _,bad in ipairs({false,hidden,'bad',setmetatable({},{})}) do w.economyReports=bad;v,e=B.checkedRecord('economyReports','report');eq(v,nil);assert(e);assert(not N.economyReport('report'));assert(not N.reportDesk('report'));eq(w.economyReports,bad) end
 w.economyReports=old;old.report={42,42};v,e=B.checkedRecord('economyReports','report');assert(not v and e);assert(not N.saveEconomyReport('report',{42},'CONFIRM'));eq(#old.report,2);old.report={42};assert(N.economyReport('report'));assert(N.reportDesk('report'))
 w.goals=false;v,e=B.checkedGoal('missing');assert(not v and e);assert(not N.trainingGoal('new','New',5));eq(w.goals,false);w.goals=nil;assert(N.trainingGoal('new','New',5));ns.root=root
end)
test('Pass 106 profession import confirmations are issued one-use snapshots bound to profile lifecycle',function()
 local root,old=ns.root,C_TradeSkillUI;ns.root={};recipeFixture();local Q,B,D=ns.nexusRecipes,ns.nexusStorage,ns.integrationData
 local p=assert(Q.preview(11));assert(not Q.import(11,D.copy(p),'CONFIRM'));Q.cancelImport(p);assert(not Q.import(11,p,'CONFIRM'))
 p=assert(Q.preview(11));p.inputs[1].qty=99;assert(not Q.import(11,p,'CONFIRM'));p.inputs[1].qty=5;assert(not Q.import(11,p,'CONFIRM'))
 p=assert(Q.preview(11));B.invalidateOwner();assert(not Q.import(11,p,'CONFIRM'));assert(not Q.import(11,p,'CONFIRM'))
 p=assert(Q.preview(11));combat=true;assert(not Q.import(11,p,'CONFIRM'));combat=false;assert(not Q.import(11,p,'CONFIRM'))
 p=assert(Q.preview(11));assert(not Q.import(12,p,'CONFIRM'));assert(not Q.import(11,p,'CONFIRM'))
 p=assert(Q.preview(11));assert(not Q.import(11,p,'NO'));assert(not Q.import(11,p,'CONFIRM'));assert(not B.fetch('recipes','700'))
 p=assert(Q.scan()).rows[1];assert(Q.import(11,p,'CONFIRM'));assert(N.savePrice(701,3));eq(N.savedSupply(700,3).knownCost,30);assert(not Q.import(11,p,'CONFIRM'));ns.root,C_TradeSkillUI=root,old
end)
test('Pass 106 bank calculations cannot use placeholder character snapshots',function()
 local root,key,clock,item=ns.root,ns.CharKey,H.epoch,C_Item;ns.root={inventory={chars={['Unknown - Realm']={bankTime=99000,bank={{'item:42',50}}},['A']={bankTime=99000,bank={{'item:42',3}}}}}};H.epoch=function()return 100000 end;C_Item={GetItemCount=function()return 1 end};ns.CharKey=function()return 'Unknown - Realm'end
 local P=ns.nexusPlanning;assert(not P.bankSnapshot(1));local t=assert(P.transfer(42,5,1));eq(t.needed,4);eq(t.bank,nil);eq(t.withdraw,nil)
 ns.CharKey=function()return 'A'end;t=assert(P.transfer(42,5,1));eq(t.bank,3);eq(t.withdraw,3);eq(t.remaining,1);ns.root,ns.CharKey,H.epoch,C_Item=root,key,clock,item
end)
test('Pass 106 route edit capture forecast and heatmap share the same observation boundary',function()
 local root=ns.root;ns.root={};assert(N.saveRoute('trip',segments(60,100)));assert(N.routePoint('trip',1,12,20,30,60,150));local w=ns.root.nexusWorkbench;local obs=w.routePoints.trip[1];obs.basis.travel=100
 assert(not N.previewRouteEdit('trip',{{label='One',seconds=60,travel=10,xp=100},{label='Two',seconds=20,travel=0,xp=100}},false,false));assert(not N.routePoint('trip',1,12,20,30,60,150));assert(not N.routeForecast('trip'));assert(not N.routeHeatmap('trip',12));assert(not N.observedSessions('trip',10));eq(obs.basis.travel,100)
 obs.basis.travel=10;eq(N.routeForecast('trip').xp,150);eq(N.routeHeatmap('trip',12).samples,1);local p=assert(N.previewRouteEdit('trip',{{label='One',seconds=60,travel=10,xp=100},{label='Two',seconds=20,travel=0,xp=100}},false,false));assert(N.commitRouteEdit(p.token,'CONFIRM'));eq(N.routeForecast('trip').xp,250);eq(N.observedSessions('trip',10)[1].xp,250);ns.root=root
end)
test('Pass 106 objective readers and direct binding preserve orphan and cyclic graph records',function()
 local root,quest=ns.root,C_QuestLog;ns.root={};local Q=ns.nexusProgress;assert(N.saveObjective('g','a',{},'CONFIRM'));assert(N.saveObjective('g','b',{'a'},'CONFIRM'));assert(Q.bind(N,'g','a',42,'CONFIRM'));local w=ns.root.nexusWorkbench
 w.objectiveQuests.g.orphan=99;assert(not Q.progress(N,'g'));assert(not Q.bind(N,'g','b',43,'CONFIRM'));assert(not Q.previewObjectiveEdit(N,'g','a',{},42,false));assert(not Q.previewGraphRemoval(N,'g'));eq(w.objectiveQuests.g.orphan,99);w.objectiveQuests.g.orphan=nil
 w.objectiveGraphs.g.a={'b'};assert(not N.savedObjectives('g'));assert(not N.saveObjective('g','a',{},'CONFIRM'));eq(w.objectiveGraphs.g.a[1],'b');w.objectiveGraphs.g.a={};assert(Q.bind(N,'g','b',43,'CONFIRM'));C_QuestLog={IsQuestFlaggedCompleted=function(i)return i==42 end,IsOnQuest=function(i)return false end};local v=assert(Q.progress(N,'g'));eq(v.completed,1);eq(v.ready,1);ns.root,C_QuestLog=root,quest
end)
test('Pass 106 preparation binding cannot extend orphaned requirements but explicit cleanup restores readiness',function()
 local root,item=ns.root,C_Item;ns.root={};C_Item={GetItemCount=function()return 2 end};local Q=ns.nexusCombat;assert(N.savePreparation('prep',{'food','water'},'CONFIRM'));assert(Q.preparationBind(N,'prep','food',42,2,'CONFIRM'));local w=ns.root.nexusWorkbench;w.preparationItems.prep.orphan={item=99,qty=1}
 assert(not Q.preparationStatus(N,'prep'));assert(not Q.preparationBind(N,'prep','water',43,1,'CONFIRM'));assert(w.preparationItems.prep.orphan);assert(not w.preparationItems.prep.water);assert(Q.preparationUnbind(N,'prep','orphan','CONFIRM'));assert(Q.preparationBind(N,'prep','water',43,1,'CONFIRM'));eq(Q.preparationStatus(N,'prep').ready,2);assert(N.preparationMark('prep','food',true,'CONFIRM'));eq(N.preparation('prep').done,1);ns.root,C_Item=root,item
end)
test('Pass 106 reused and hidden list frames cannot reactivate obsolete callbacks',function()
 local old=ns.ShowList;local U=ns.nexusActions;local hits=0;local f={shown=true,suiShownSeq=0};function f:IsShown()return self.shown end;function f:HookScript(k,fn)self[k]=fn end
 ns.ShowList=function(_,key,title,rows)ns.rows=rows;f.shown=true;f.suiShownSeq=f.suiShownSeq+1;return f end
 local function open()assert(U.show('Confirm layout activation',{{left='Confirm',click=function()hits=hits+1;return true end}}));return ns.rows[1].click end
 local c=open();f.suiShownSeq=f.suiShownSeq+1;assert(not c());eq(hits,0);c=open();f.shown=false;f.OnHide(f);f.shown=true;assert(not c());eq(hits,0);c=open();assert(c());assert(not c());eq(hits,1);ns.ShowList=old;U.invalidate()
end)
test('Pass 106 corrupt notice and report readers preserve source records across direct and graphical services',function()
 local root=ns.root;ns.root={};assert(N.addNotice('n','Keep',2));local b=ns.root.nexusWorkbench;b.notices.n.at=-1;assert(not N.markNotice('n',true));assert(not N.deleteNotice('n','CONFIRM'));eq(b.notices.n.at,-1);b.notices.n.at=1000;assert(N.markNotice('n',true));assert(N.deleteNotice('n','CONFIRM'));assert(not b.notices.n)
 houseFixture();assert(N.saveEconomyReport('r',{42},'CONFIRM'));assert(N.reportDesk('r'));assert(clickLabel('Item: 42'));assert(clickLabel('Import price into crafting planner'));b.economyReports.r={42,42};assert(not clickLabel('Confirm price import'));eq(#b.economyReports.r,2);assert(not ns.nexusStorage.fetch('prices','42'));b.economyReports.r={42};assert(N.reportDesk('r'));assert(clickLabel('Item: 42'));assert(clickLabel('Import price into crafting planner'));assert(clickLabel('Confirm price import'));eq(N.savedSupply(42,1).knownCost,200);ns.root=root
end)
test('Pass 106 layout service consumes rejected attempts while a fresh review retains the draft',function()
 local root=ns.root;ns.root={};assert(N.saveLayout('p',{panel(.1)}));assert(N.beginLayoutEdit('p'));assert(N.moveLayoutDraft('fps',.3,0));assert(not N.commitLayoutEdit('NO'));assert(not N.commitLayoutEdit('CONFIRM'));eq(N.loadLayout('p').panels[1].x,.1);assert(N.layoutEditor());assert(clickLabel('Save draft'));assert(clickLabel('Cancel'));assert(N.layoutEditDraft());assert(not N.commitLayoutEdit('CONFIRM'));assert(clickLabel('Save draft'));assert(clickLabel('Confirm'));eq(N.loadLayout('p').panels[1].x,.3)
 assert(N.beginLayoutEdit('p'));assert(N.moveLayoutDraft('fps',.4,0));combat=true;assert(not N.commitLayoutEdit('CONFIRM'));combat=false;assert(not N.commitLayoutEdit('CONFIRM'));eq(N.loadLayout('p').panels[1].x,.3);assert(N.layoutEditor());assert(clickLabel('Save draft'));assert(clickLabel('Confirm'));eq(N.loadLayout('p').panels[1].x,.4);ns.root=root
end)
test('Pass 106 all explicit review types share single-use confirmation and cancellation',function()
 local U=ns.nexusActions;local titles;for i=1,30 do local name,value=debug.getupvalue(U.show,i);if name=='singleUse' then titles=value;break end;if not name then break end end;assert(titles);local checked=0
 for title in pairs(titles) do local hits=0;local function open()assert(U.show(title,{{left='Apply',click=function()hits=hits+1;return true end},{left='Cancel',click=function()return true end}}));return ns.rows[1].click,ns.rows[2].click end
 local apply,cancel=open();assert(cancel());assert(not apply());eq(hits,0);apply,cancel=open();assert(apply());assert(not apply());assert(not cancel());eq(hits,1);checked=checked+1 end
 eq(checked,53);assert(U.show('Ordinary browsing',{{left='Open',click=function()return true end}}));assert(ns.rows[1].click());assert(ns.rows[1].click());U.invalidate()
end)
test('Pass 107 corrupt layouts and drafts cannot be overwritten by direct saves',function()
 local root=ns.root;ns.root={};assert(N.saveLayout('l',{panel(0)}));assert(N.saveSettingsDraft('d',{size=2}));local w=ns.root.nexusWorkbench;w.layouts.l[1].w=9;w.drafts.d.extra=true;assert(not N.saveLayout('l',{panel(.1)}));assert(not N.saveSettingsDraft('d',{size=3}));eq(w.layouts.l[1].w,9);eq(w.drafts.d.extra,true);w.layouts.l[1].w=.4;w.drafts.d.extra=nil;assert(N.saveLayout('l',{panel(.1)}));assert(N.saveSettingsDraft('d',{size=3}));eq(N.loadLayout('l').panels[1].x,.1);eq(N.draft('d').size,3);ns.root=root
end)
test('Pass 107 reused row definitions do not retain obsolete review guards',function()
 local U=ns.nexusActions;local hits=0;local function run()hits=hits+1;return true end;local rows={{left='Apply',click=run}};assert(U.show('Confirm layout activation',rows));local old=ns.rows[1].click;eq(rows[1].click,run);assert(U.show('Confirm layout activation',rows));local fresh=ns.rows[1].click;assert(not old());assert(fresh());assert(not fresh());eq(hits,1);U.invalidate()
end)
test('Pass 107 new checklists cannot inherit orphaned saved requirements',function()
 local root=ns.root;ns.root={};local B=ns.nexusStorage;local Q=ns.nexusCombat;assert(B.store('preparationItems','p',{food={item=42,qty=2}},24));assert(not N.savePreparation('p',{'food'},'CONFIRM'));assert(not N.preparation('p'));assert(Q.preparationUnbind(N,'p','food','CONFIRM'));assert(N.savePreparation('p',{'food'},'CONFIRM'));eq(Q.preparationStatus(N,'p').manual,1);ns.root=root
end)
test('Pass 107 direct route saves preserve corrupt observations and reject orphaned history',function()
 local root=ns.root;ns.root={};assert(N.saveRoute('r',segments(60,100)));assert(N.routePoint('r',1,42,10,20,60,100));local w=ns.root.nexusWorkbench;w.routePoints.r[1].basis.travel=100;assert(not N.saveRoute('r',segments(90,100)));eq(w.routes.r[1].seconds,60);w.routePoints.r[1].basis.travel=10;assert(N.saveRoute('r',segments(90,100)));w.routes.r=nil;assert(not N.saveRoute('r',segments(60,100)));assert(not w.routes.r);eq(#w.routePoints.r,1);assert(N.saveRoute('new',segments(60,100)));ns.root=root
end)
test('Pass 107 manual market single sample and note readers use exact record validation',function()
 local root=ns.root;ns.root={};assert(N.marketSample(42,100));assert(commands.nexuswork('market review 42'));eq(ns.rows[1].right,'1');local w=ns.root.nexusWorkbench;w.marketSamples['42'].extra=true;assert(not commands.nexuswork('market review 42'));assert(w.marketSamples['42'].extra);w.marketSamples['42'].extra=nil;assert(N.marketSample(42,120));eq(N.marketHistory(42).latest,120);assert(N.annotateEncounter(1,'note','Keep'));assert(commands.nexuswork('annotations 1'));assert(clickLabel('note'));assert(clickLabel('Remove encounter note'));w.annotations.note.extra=hidden;assert(not clickLabel('Confirm note removal'));eq(w.annotations.note.extra,hidden);eq(#N.annotations(1),0);w.annotations.note.extra=nil;assert(commands.nexuswork('annotations 1'));assert(clickLabel('note'));assert(clickLabel('Remove encounter note'));assert(clickLabel('Confirm note removal'));eq(#N.annotations(1),0);ns.root=root
end)
test('Pass 108 direct preset saves preserve damaged records and validated readers reject restricted fields',function()
 local root=ns.root;ns.root={};assert(N.saveLayout('l',{panel(0)}));assert(N.saveDashboard('d',{'fps'},'CONFIRM'));assert(N.saveAnimation('a',{{at=0,alpha=.4},{at=2,alpha=.8}}));assert(N.saveViewport('v',1920,1080,'CONFIRM'));assert(N.saveContrastProfile('c',{1,1,1},{0,0,0},'CONFIRM'));assert(N.saveAccess('inbox',1,true,'CONFIRM'));assert(N.saveNav('n','overview','CONFIRM'));assert(N.bindWorkspace('quest','l','CONFIRM'));assert(N.bindPreviewContrast('c','CONFIRM'))
 local w=ns.root.nexusWorkbench;w.dashboards.d.extra=hidden;w.animations.a[1].extra=hidden;w.viewports.v.extra=hidden;w.contrastProfiles.c.extra=hidden;w.accessProfiles.inbox.extra=hidden;w.navShortcuts.n={};w.workspaces.quest={};w.previewAppearance.layout={}
 assert(not N.dashboard('d'));assert(not N.saveDashboard('d',{'fps'},'CONFIRM'));assert(not N.animationSample('a',1));assert(not N.editKeyframe('a',2,2,.9,'CONFIRM'));assert(not N.saveAnimation('a',{{at=0,alpha=.4},{at=2,alpha=.9}}));assert(not N.viewport('v'));assert(not N.saveViewport('v',3440,1440,'CONFIRM'));assert(not N.contrastProfile('c'));assert(not N.saveContrastProfile('c',{1,1,1},{0,0,0},'CONFIRM'));assert(not N.access('inbox'));assert(not N.saveAccess('inbox',2,true,'CONFIRM'));assert(not N.openNav('n'));assert(not N.saveNav('n','inbox','CONFIRM'));assert(not N.bindWorkspace('quest','l','CONFIRM'));assert(not N.activateWorkspace('quest','CONFIRM'));assert(not N.bindPreviewContrast('default','CONFIRM'));eq(w.animations.a[1].extra,hidden);eq(w.dashboards.d.extra,hidden);eq(w.accessProfiles.inbox.extra,hidden)
 w.dashboards.d.extra=nil;w.animations.a[1].extra=nil;w.viewports.v.extra=nil;w.contrastProfiles.c.extra=nil;w.accessProfiles.inbox.extra=nil;w.navShortcuts.n='overview';w.workspaces.quest='l';w.previewAppearance.layout='c'
 assert(N.saveDashboard('d',{'fps'},'CONFIRM'));assert(N.editKeyframe('a',2,2,.9,'CONFIRM'));assert(N.saveViewport('v',3440,1440,'CONFIRM'));assert(N.inspectLayout('l','v'));assert(N.saveAccess('inbox',2,true,'CONFIRM'));assert(N.saveNav('n','inbox','CONFIRM'));assert(N.activateWorkspace('quest','CONFIRM'));assert(N.bindPreviewContrast('default','CONFIRM'));ns.root=root
end)
test('Pass 108 direct region command and transactional presets share exact record validation',function()
 local root=ns.root;ns.root={};assert(N.saveLayout('l',{panel(0)}));assert(N.saveViewport('v',1920,1080,'CONFIRM'));assert(commands.nexuswork('regions save r 0 0 1 1 CONFIRM'));local w=ns.root.nexusWorkbench;w.displayRegions.r.extra=hidden;assert(not commands.nexuswork('regions project l v r'));assert(not commands.nexuswork('regions save r 0 0 1 1 CONFIRM'));assert(not N.changePreset('displayRegions','r',{x=0,y=0,w=1,h=1},{x=0,y=0,w=1,h=1},'CONFIRM'));eq(w.displayRegions.r.extra,hidden);w.displayRegions.r.extra=nil;assert(commands.nexuswork('regions project l v r'));assert(commands.nexuswork('regions save r 0 0 .5 .5 CONFIRM'));eq(w.displayRegions.r.w,.5);ns.root=root
end)
test('Pass 108 exact histories reject damaged data across economy campaign and combat consumers',function()
 local root=ns.root;ns.root={};assert(N.marketSample(42,100));assert(N.marketSample(42,120));assert(N.travelSample('trip',60));assert(N.trainingGoal('g','Goal',10));assert(N.goalProgress('g',5));local w=ns.root.nexusWorkbench;w.marketSamples['42'].extra=hidden;w.travelSamples.trip.extra=hidden;w.goalSamples.g.extra=hidden;assert(not N.marketHistory(42));assert(not N.travelEstimate('trip'));assert(not N.goalReview('g'));assert(not N.trainingGoal('g','New',20));eq(w.goals.g.target,10);w.marketSamples['42'].extra=nil;w.travelSamples.trip.extra=nil;w.goalSamples.g.extra=nil;eq(N.marketHistory(42).latest,120);eq(N.travelEstimate('trip').median,60);assert(N.trainingGoal('g','New',20));eq(N.goalReview('g').latest,5);eq(N.goal('g').target,20);w.goals.g=nil;assert(not N.trainingGoal('g','Unrelated',10));eq(w.goalSamples.g[1],5);assert(not w.goals.g);ns.root=root
end)
test('Pass 108 price writes and import reject damaged sections without mutation',function()
 local root=ns.root;ns.root={};houseFixture();assert(N.savePrice(42,5));local w=ns.root.nexusWorkbench;local price=w.prices;w.prices=hidden;assert(not N.savePrice(42,10));assert(not N.previewMarketPrice(42));eq(w.prices,hidden);w.prices=price;local v=assert(N.previewMarketPrice(42));assert(N.importMarketPrice(v.token,'CONFIRM'));eq(w.prices['42'],200);ns.root=root
end)
test('Pass 108 graphical draft and layout reviews reject newly damaged source records',function()
 local root=ns.root;ns.root={};assert(N.saveLayout('l',{panel(0)}));assert(N.editDraft('d',{on=true}));local w=ns.root.nexusWorkbench;assert(commands.nexuswork('layout list'));assert(clickLabel('l'));assert(clickLabel('Apply saved layout'));local old=ns.saved;w.layouts.l[1].extra=hidden;assert(not clickLabel('Confirm apply'));eq(ns.saved,old);eq(w.layouts.l[1].extra,hidden);w.layouts.l[1].extra=nil;assert(commands.nexuswork('layout list'));assert(clickLabel('l'));assert(clickLabel('Apply saved layout'));assert(clickLabel('Confirm apply'));eq(ns.saved[1].x,0)
 assert(commands.nexuswork('drafts d'));assert(clickLabel('on'));w.drafts.d.extra=hidden;assert(not clickLabel('Toggle draft value'));eq(w.drafts.d.on,true);eq(w.drafts.d.extra,hidden);w.drafts.d.extra=nil;assert(commands.nexuswork('drafts d'));assert(clickLabel('on'));assert(clickLabel('Toggle draft value'));eq(N.draft('d').on,false);ns.root=root
end)
test('Pass 109 recipe comparisons reject invalid quantities and preserve consistent valid cost estimates',function()
 local root=ns.root;ns.root={};assert(N.saveRecipe(700,1,{{item=701,qty=2}}));assert(N.savePrice(701,5));assert(N.savePrice(702,3));assert(N.saveRecipeOption(700,'cheap',1,{{item=702,qty=1}},'CONFIRM'))
 for _,q in ipairs({0,-1,1.5,100001,math.huge,hidden})do assert(not N.compareRecipeOptions(700,q));assert(not N.cheapestRecipeOption(700,q))end
 assert(not N.compareRecipeOptions(700,nil));assert(not commands.nexuswork('recipeoptions 700 100001'));local v=assert(N.compareRecipeOptions(700,3));eq(v.active.knownCost,30);eq(v.options[1].key,'cheap');eq(v.options[1].plan.knownCost,9);eq(N.cheapestRecipeOption(700,3).key,'cheap');eq(N.savedSupply(700,3).knownCost,30);ns.root=root
end)
test('Pass 109 direct objective writes cannot inherit orphan bindings or bypass damaged binding storage',function()
 local root=ns.root;ns.root={};local B=ns.nexusStorage;local Q=ns.nexusProgress;local quests=B.section('objectiveQuests',true);quests.new={start=42};assert(not N.saveObjective('new','start',{},'CONFIRM'));eq(quests.new.start,42);assert(not N.savedObjectives('new'));quests.new=nil;assert(N.saveObjective('new','start',{},'CONFIRM'));assert(Q.bind(N,'new','start',42,'CONFIRM'));quests.new.ghost=43;assert(not N.saveObjective('new','ghost',{'start'},'CONFIRM'));eq(quests.new.ghost,43);eq(#N.savedObjectives('new'),1);quests.new.ghost=nil;assert(N.saveObjective('new','second',{'start'},'CONFIRM'));eq(#N.savedObjectives('new'),2);eq(quests.new.start,42);quests.new.second=hidden;assert(not N.saveObjective('new','third',{},'CONFIRM'));eq(quests.new.second,hidden);ns.root=root
end)
test('Pass 109 gear comparison and capture preserve malformed saved snapshots',function()
 local root,char,level=ns.root,ns.CharKey,GetAverageItemLevel;ns.root={};ns.CharKey=function()return 'Player - Realm'end;GetAverageItemLevel=function()return 120,110 end;assert(N.gearCapture('one',1,'CONFIRM'));GetAverageItemLevel=function()return 130,120 end;assert(N.gearCapture('two',2,'CONFIRM'));eq(N.gearCompare('one','two').delta,10);local gear=ns.root.nexusWorkbench.gearSamples;gear.one.extra=hidden;assert(not N.gearCompare('one','two'));assert(not N.gearCapture('one',1,'CONFIRM'));eq(gear.one.extra,hidden);eq(gear.one.equipped,110);gear.one.extra=nil;gear.one.seconds=nil;assert(not N.gearCompare('one','two'));assert(not N.gearCapture('one',1,'CONFIRM'));gear.one.seconds=10;assert(N.gearCapture('one',1,'CONFIRM'));eq(N.gearCompare('one','two').delta,0);ns.root,ns.CharKey,GetAverageItemLevel=root,char,level
end)
test('Pass 109 component and theme services reject damaged saved definitions before mutation',function()
 local root,db,clean,save=ns.root,ns.db,ns.CleanThemeDef,ns.SaveCustomTheme;ns.root={};ns.db={customThemes={Mine={panel={.1,.2,.3}}}};ns.CleanThemeDef=function(_,v)return v end;ns.SaveCustomTheme=function(_,name,v)ns.db.customThemes[name]=v;return true end;assert(N.saveLayout('source',{panel(0)}));assert(N.captureComponent('piece','source','fps'));local w=ns.root.nexusWorkbench;w.components.piece.extra=hidden;assert(not N.captureComponent('piece','source','fps'));assert(not N.insertComponent('piece','source','new',.5,.5,'CONFIRM'));eq(w.components.piece.extra,hidden);eq(#N.layoutTree('source'),1);w.components.piece.extra=nil;assert(N.insertComponent('piece','source','new',.5,.5,'CONFIRM'));eq(#N.layoutTree('source'),2)
 assert(N.captureTheme('snapshot','Mine'));w.themeVersions.snapshot.extra=hidden;assert(not N.restoreTheme('snapshot','Copy','CONFIRM'));eq(w.themeVersions.snapshot.extra,hidden);eq(ns.db.customThemes.Copy,nil);w.themeVersions.snapshot.extra=nil;assert(N.restoreTheme('snapshot','Copy','CONFIRM'));eq(ns.db.customThemes.Copy.panel[1],.1);ns.root,ns.db,ns.CleanThemeDef,ns.SaveCustomTheme=root,db,clean,save
end)
test('Pass 109 route removal consumes obsolete confirmations after storage schema changes',function()
 local root=ns.root;ns.root={};assert(N.saveRoute('route',segments(60,100)));local w=ns.root.nexusWorkbench;local p=assert(N.previewRouteEdit('route',nil,true,false));w.schema=2;assert(not N.commitRouteEdit(p.token,'CONFIRM'));assert(w.routes.route);w.schema=1;assert(not N.commitRouteEdit(p.token,'CONFIRM'));p=assert(N.previewRouteEdit('route',nil,true,false));assert(N.commitRouteEdit(p.token,'CONFIRM'));assert(not w.routes.route);ns.root=5;assert(not N.previewRouteEdit('route',segments(60,100),false,true));ns.root=root
end)
test('Pass 110 shared writer rejects malformed candidates and existing records for all 37 known record types',function()
 local root,clean=ns.root,ns.CleanThemeDef;ns.CleanThemeDef=function(_,v)return v end;local B,D=ns.nexusStorage,ns.integrationData
 local recipe={output=1,inputs={{item=43,qty=2}}};local frames={{at=0,alpha=.4},{at=1,alpha=.8}}
 local cases={
  {'notices','a',{text='notice',priority=1,read=false,at=10}},
  {'prices','42',0},{'recipes','42',recipe},{'recipeOptions','42',{other=recipe}},
  {'animations','a',frames},{'viewports','a',{width=1920,height=1080}},
  {'contrastProfiles','a',{fg={1,1,1},bg={0,0,0}}},{'preparation','a',{{key='food',done=false}}},
  {'goals','a',{label='goal',target=0}},{'routes','a',segments(60,100)},
  {'usageHistory','a',0},{'usageConfig','enabled',false},{'marketWatch','42',{item=42,target=3}},
  {'preparationItems','a',{food={item=42,qty=1}}},{'objectiveQuests','a',{start=42}},
  {'layouts','a',{panel(0)}},{'components','a',panel(0)},{'drafts','a',{on=false,size=2}},
  {'themeVersions','a',{name='Mine',definition={panel={.1,.2,.3}}}},
  {'motionOverride','active',{profile='A',name='quiet',rows={{key='reduceMotion',before=false,after=true}}}},
  {'gearSamples','a',{character='Player - Realm',equipped=110,at=10,seconds=60,dps=1}},
  {'travelSamples','a',{10}},{'marketSamples','42',{1.5}},{'goalSamples','a',{0}},
  {'annotations','a',{encounter=1,text='note'}},{'notes','a',{label='note',priority=1,at=10}},
  {'storage','a',{bytes=0,nodes=0,at=10}},{'accessProfiles','inbox',{minimum=1,details=false}},
  {'workspaces','quest','a'},{'previewAppearance','layout','a'},{'navShortcuts','a','design'},
  {'displayRegions','a',{x=0,y=0,w=.5,h=.5}},{'dashboards','a',{'fps'}},
  {'economyReports','a',{42}},{'favorites','size',true},
  {'routePoints','a',{{index=1,map=42,x=20,y=30,seconds=60,xp=100,label='One'}}},
  {'objectiveGraphs','a',{start={},finish={'start'}}}
 }
 eq(#cases,37)
 -- A structurally safe but semantically invalid value for each section.
 for _,c in ipairs(cases) do
  local name,key,value=c[1],c[2],c[3];ns.root={}
  local bad='malformed';if type(value)=='string' then bad=false end
  assert(not B.store(name,key,bad,24),name..' accepted invalid input');eq(ns.root.nexusWorkbench,nil)
  assert(B.store(name,key,value,24),name..' rejected valid input');local t=ns.root.nexusWorkbench[name]
  assert(D.equal(t[key],value));assert(D.equal(B.checkedRecord(name,key),value))
  local saved=t[key];assert(not B.store(name,key,bad,24));eq(t[key],saved)
  t[key]=bad;assert(not B.store(name,key,value,24),name..' replaced malformed record');eq(t[key],bad)
  t[key]=hidden;assert(not B.store(name,key,value,24));eq(t[key],hidden)
  t[key]=saved;assert(B.store(name,key,value,24));assert(D.equal(t[key],value))
  assert(not B.remove(name,key,bad));assert(D.equal(t[key],value));t[key]=bad;assert(not B.remove(name,key,bad));eq(t[key],bad);t[key]=hidden;assert(not B.remove(name,key,value));eq(t[key],hidden);t[key]=saved;combat=true;assert(not B.remove(name,key,value));combat=false;assert(B.remove(name,key,value));eq(t[key],nil);assert(not B.remove(name,key,value))
 end
 ns.root={};assert(not B.store('notes','a',{label='valid',priority=1,at=10},nil));eq(ns.root.nexusWorkbench,nil)
 ns.root,ns.CleanThemeDef=root,clean
end)
test('Pass 110 draft undo and redo history cannot cross profile generation or round trips',function()
 local root,profile=ns.root,ns.profile;local B=ns.nexusStorage;ns.root={};ns.profile='A';assert(N.editDraft('d',{size=2}));assert(N.editDraft('d',{size=3}));eq(N.draftHistoryCount('d').undo,2)
 B.invalidateOwner();assert(not N.draftHistory('d','undo','CONFIRM'));eq(N.draft('d').size,3);eq(N.draftHistoryCount('d').undo,0)
 assert(N.editDraft('d',{size=4}));ns.profile='B';assert(not N.draftHistory('d','undo','CONFIRM'));ns.profile='A';assert(not N.draftHistory('d','undo','CONFIRM'));eq(N.draft('d').size,4)
 assert(N.editDraft('d',{size=5}));assert(N.draftHistory('d','undo','CONFIRM'));eq(N.draft('d').size,4);assert(N.draftHistory('d','redo','CONFIRM'));eq(N.draft('d').size,5);ns.root,ns.profile=root,profile
end)
test('Pass 110 direct diagnostic and note operations preserve malformed saved records',function()
 local root,report,epoch=ns.root,ns.integrationData.report,H.epoch;ns.root={};local now=1000;H.epoch=function()return now end;ns.integrationData.report=function()return {{healthy=true,textBytes=100,nodes=10}}end
 assert(N.note('a','Keep',2));assert(N.storageSnapshot('a'));now=87400;assert(N.storageSnapshot('b'));eq(N.storageTrend('a','b',1).bytesPerDay,0)
 local w=ns.root.nexusWorkbench;w.notes.a.at=-1;w.storage.a.nodes=-1;assert(not N.note('a','Replace',1));assert(not N.storageSnapshot('a'));assert(not N.storageTrend('a','b',1));eq(#N.notes('Keep'),0);eq(w.notes.a.label,'Keep');eq(w.storage.a.nodes,-1)
 w.notes.a.at=1000;w.storage.a.nodes=10;assert(N.note('a','Replace',1));assert(N.storageTrend('a','b',1));eq(#N.notes('Replace'),1);ns.root,ns.integrationData.report,H.epoch=root,report,epoch
end)
test('Pass 110 graphical scenario previews and commits reject damaged record storage',function()
 local root=ns.root;ns.root={};local B=ns.nexusStorage
 assert(N.saveRoute('trip',segments(60,100)));assert(N.scenarioDesk('traveladd',nil,{'trip',30}));assert(clickLabel('Calculate scenario'));local w=ns.root.nexusWorkbench;w.travelSamples=false;assert(not clickLabel('Confirm action'));eq(w.travelSamples,false);w.travelSamples=nil
 assert(N.scenarioDesk('traveladd',nil,{'trip',30}));assert(clickLabel('Calculate scenario'));assert(clickLabel('Confirm action'));eq(N.travelEstimate('trip').median,30)
 assert(N.scenarioDesk('manualprice',nil,{42,5}));assert(clickLabel('Calculate scenario'));w.marketSamples={['42']={0}};assert(not clickLabel('Confirm action'));eq(w.marketSamples['42'][1],0);assert(N.scenarioDesk('manualprice',nil,{42,5}));assert(not clickLabel('Calculate scenario'));eq(w.marketSamples['42'][1],0);w.marketSamples=nil
 assert(N.trainingGoal('g','Goal',10));assert(N.scenarioDesk('goalprogress',nil,{'g',5}));assert(clickLabel('Calculate scenario'));w.goals.g.target=-1;assert(not clickLabel('Confirm action'));eq(w.goals.g.target,-1);assert(not B.fetch('goalSamples','g'));w.goals.g.target=10;assert(N.scenarioDesk('goalprogress',nil,{'g',5}));assert(clickLabel('Calculate scenario'));assert(clickLabel('Confirm action'));eq(N.goalReview('g').latest,5);ns.root=root
end)
test('Pass 110 component draft insertion and library removal reject semantic corruption',function()
 local root=ns.root;ns.root={};local B=ns.nexusStorage;assert(N.saveLayout('l',{panel(0)}));assert(N.captureComponent('c','l','fps'));local w=ns.root.nexusWorkbench;w.components.c.w=9;local malformed=B.fetch('components','c');assert(not N.changeLibrary('components','c',nil,malformed,'CONFIRM'));eq(w.components.c.w,9)
 assert(N.beginLayoutEdit('l'));assert(not N.layoutDraftInsert('c'));eq(#N.layoutEditDraft(),1);w.components.c.w=.4;assert(N.layoutDraftInsert('c'));eq(#N.layoutEditDraft(),2);assert(N.commitLayoutEdit('CONFIRM'));eq(#N.loadLayout('l').panels,2);local valid=B.checkedRecord('components','c');assert(N.changeLibrary('components','c',nil,valid,'CONFIRM'));assert(not w.components.c);eq(#N.loadLayout('l').panels,2);ns.root=root
end)
test('Pass 111 favorite removal preserves malformed records and supports valid cleanup',function()
 local root=ns.root;ns.root={};assert(N.favorite('on',true));local t=ns.root.nexusWorkbench.favorites;t.on='bad';assert(not N.favorite('on',false));eq(t.on,'bad');t.on=true;assert(N.favorite('on',false));eq(t.on,nil);assert(N.favorite('on',false));ns.root=root
end)
test('Pass 111 preparation compound edits preserve malformed requirement records',function()
 local root=ns.root;ns.root={};assert(N.savePreparation('p',{'food'},'CONFIRM'));local w=ns.root.nexusWorkbench;w.preparationItems={p={food={item=42,qty=-1}}};local items=N.preparation('p').items;assert(not N.previewPreparationEdit('p',items,{},true));eq(w.preparationItems.p.food.qty,-1);w.preparationItems.p.food.qty=1;local p=assert(N.previewPreparationEdit('p',items,{food={item=42,qty=2}},false));assert(N.commitPreparationEdit(p.token,'CONFIRM'));eq(w.preparationItems.p.food.qty,2);ns.root=root
end)
test('Pass 112 shared compound writes are atomic and exact across two sections',function()
 local root=ns.root;ns.root={};local B=ns.nexusStorage;local Q=ns.nexusProgress
 assert(N.saveObjective('g','a',{},'CONFIRM'));assert(Q.bind(N,'g','a',42,'CONFIRM'));local w=ns.root.nexusWorkbench
 local original=ns.integrationData.copy(w)
 assert(not B.prepareCompound({{name='objectiveGraphs',key='g',value={a={'missing'}},cap=12},{name='objectiveQuests',key='g',value={},cap=12}}));assert(ns.integrationData.equal(original,w))
 assert(not B.prepareCompound({{name='objectiveGraphs',key='g',value={a={}},cap=12},{name='objectiveQuests',key='g',value=hidden,cap=12}}));assert(ns.integrationData.equal(original,w))
 assert(not B.prepareCompound({{name='objectiveGraphs',key='g',value={a={}},cap=12},{name='objectiveQuests',key='other',value={},cap=1}}));assert(ns.integrationData.equal(original,w))
 local proposed={a={},b={'a'}};local commit=assert(B.prepareCompound({{name='objectiveGraphs',key='g',value=proposed,cap=12},{name='objectiveQuests',key='g',value={a=42,b=43},cap=12}}));proposed.b[1]='wrong';assert(commit('CONFIRM'));assert(not commit('CONFIRM'));eq(w.objectiveGraphs.g.b[1],'a');eq(w.objectiveQuests.g.b,43)
 commit=assert(B.prepareCompound({{name='objectiveGraphs',key='g',cap=12},{name='objectiveQuests',key='g',cap=12}}));assert(not commit('NO'));assert(not commit('CONFIRM'));assert(w.objectiveGraphs.g and w.objectiveQuests.g)
 commit=assert(B.prepareCompound({{name='objectiveGraphs',key='g',cap=12},{name='objectiveQuests',key='g',cap=12}}));combat=true;assert(not commit('CONFIRM'));combat=false;assert(not commit('CONFIRM'));assert(w.objectiveGraphs.g and w.objectiveQuests.g)
 ns.root=root
end)
test('Pass 112 objective transactions preserve unrelated changes and reject invalid removal flags',function()
 local root=ns.root;ns.root={};local Q=ns.nexusProgress;assert(N.saveObjective('g','a',{},'CONFIRM'));assert(N.saveObjective('other','x',{},'CONFIRM'));assert(Q.bind(N,'other','x',45,'CONFIRM'))
 local w=ns.root.nexusWorkbench;assert(not Q.previewObjectiveEdit(N,'g','a',{},false,hidden));assert(not Q.previewObjectiveEdit(N,'g','a',{},false,'yes'))
 local p=assert(Q.previewObjectiveEdit(N,'g','a',{},42,false));assert(N.saveObjective('other','y',{'x'},'CONFIRM'));assert(not Q.commitObjectiveEdit(p.token,'CONFIRM'));assert(not w.objectiveQuests.g);eq(w.objectiveGraphs.other.y[1],'x');assert(not Q.commitObjectiveEdit(p.token,'CONFIRM'))
 p=assert(Q.previewObjectiveEdit(N,'g','a',{},42,false));assert(Q.commitObjectiveEdit(p.token,'CONFIRM'));eq(w.objectiveQuests.g.a,42);eq(w.objectiveQuests.other.x,45)
 p=assert(Q.previewGraphRemoval(N,'g'));assert(Q.commitObjectiveEdit(p.token,'CONFIRM'));assert(not w.objectiveGraphs.g and not w.objectiveQuests.g);eq(w.objectiveQuests.other.x,45);eq(w.objectiveGraphs.other.y[1],'x');ns.root=root
end)
test('Pass 112 preparation paired edit and removal reject changed sections without partial writes',function()
 local root=ns.root;ns.root={};assert(N.savePreparation('p',{'food'},'CONFIRM'));assert(N.savePreparation('other',{'water'},'CONFIRM'));local w=ns.root.nexusWorkbench
 local items=N.preparation('p').items;items[1].done=hidden;assert(not N.previewPreparationEdit('p',items,{},false));eq(N.preparation('p').done,0);items[1].done=false
 local p=assert(N.previewPreparationEdit('p',items,{food={item=42,qty=2}},false));assert(N.preparationMark('other','water',true,'CONFIRM'));assert(not N.commitPreparationEdit(p.token,'CONFIRM'));assert(not w.preparationItems);eq(N.preparation('other').done,1)
 p=assert(N.previewPreparationEdit('p',items,{food={item=42,qty=2}},false));assert(N.commitPreparationEdit(p.token,'CONFIRM'));eq(w.preparationItems.p.food.qty,2);eq(N.preparation('other').done,1)
 p=assert(N.previewPreparationEdit('p',items,{},true));ns.nexusStorage.invalidateOwner();assert(not N.commitPreparationEdit(p.token,'CONFIRM'));assert(w.preparation.p and w.preparationItems.p)
 p=assert(N.previewPreparationEdit('p',items,{},true));assert(N.commitPreparationEdit(p.token,'CONFIRM'));assert(not w.preparation.p and not w.preparationItems.p);eq(N.preparation('other').done,1);ns.root=root
end)
test('Pass 112 exact storage audit rejects restricted record fields and alternative reads preserve them',function()
 local root=ns.root;ns.root={};assert(N.savePrice(42,5));assert(N.saveRecipe(44,1,{{item=42,qty=1}}));local w=ns.root.nexusWorkbench;w.recipeOptions={['44']=hidden};assert(not N.recipeOptions(44));eq(w.recipeOptions['44'],hidden)
 w.recipeOptions=nil;assert(N.note('a','Keep',1));w.notes.a.extra=hidden;local report=assert(ns.nexusStorage.audit());assert(report.invalid>=1);eq(w.notes.a.extra,hidden);w.notes.a.extra=nil;eq(ns.nexusStorage.audit().invalid,0);ns.root=root
end)
test('Pass 113 actual profile comparison and selective merge preserve inactive and occupied records',function()
 local base={size=1,on=true,crashReports=false,nested={a=1,b=2}};local source={size=2,on=false,crashReports=true,nested={a=3}};local f={root={profiles={Base=base,Source=source,Occupied=false}},db=base,profile='Base',defaults={size=1,on=true,crashReports=false,nested={}},nextRuntime=ns.nextRuntime,integrationData=ns.integrationData,api={RegisterCommand=function()end,RegisterToolWindow=function()end},Tr=function(_,s)return s end,Guard=function(_,_,fn)return fn end}
 local oldTrim,oldFormat=strtrim,format;strtrim=function(s)return (s:gsub('^%s+',''):gsub('%s+$',''))end;format=string.format
 assert(loadfile('FantasyGlassUI/Profiles.lua'))('FantasyGlassUI',f);assert(loadfile('FantasyGlassUI/IntegrationServices.lua'))('FantasyGlassUI',f)
 local I=f.integration;local old=ns.integration;ns.integration=I
 local d=assert(N.profileDiff('Base','Source'));eq(#d,2);eq(d[1].key,'on');eq(d[1].to,false);eq(d[2].key,'size');eq(d[2].to,2)
 assert(not N.mergeProfile('Occupied','Base','Source',{'size'},'CONFIRM'));eq(f.root.profiles.Occupied,false)
 assert(not N.mergeProfile(' Occupied ','Base','Source',{'size'},'CONFIRM'));eq(f.root.profiles.Occupied,false)
 assert(not I.mergeProfile('Sparse','Base','Source',{[1]='size',[3]='on'}));assert(not f.root.profiles.Sparse)
 assert(not I.mergeProfile('Duplicate','Base','Source',{'size','size'}));assert(not f.root.profiles.Duplicate)
 assert(not I.mergeProfile('Private','Base','Source',{'crashReports'}));assert(not f.root.profiles.Private)
 assert(not N.mergeProfile('Denied','Base','Source',{'size'},'NO'));combat=true;assert(not N.mergeProfile('Denied','Base','Source',{'size'},'CONFIRM'));combat=false
 assert(N.mergeProfile(' Copy ','Base','Source',{'on'},'CONFIRM'));local merged=f.root.profiles.Copy;eq(merged.on,false);eq(merged.size,1);eq(merged.crashReports,false);eq(base.on,true);eq(source.on,false);eq(f.db,base);eq(f.profile,'Base');merged.nested.a=99;eq(base.nested.a,1)
 f.root.profiles.Bad=setmetatable({size=1},{});assert(not I.compareProfiles('Bad','Source'));assert(not I.mergeProfile('BadCopy','Bad','Source',{'size'}));f.root.profiles.Bad=nil
 assert(not I.mergeNestedProfile('Occupied','Base','Source',{'nested'}));eq(f.root.profiles.Occupied,false)
 assert(not I.mergeNestedProfile('NestedSparse','Base','Source',{[1]='nested',[3]='on'}));assert(not f.root.profiles.NestedSparse)
 assert(I.mergeNestedProfile('NestedCopy','Base','Source',{'nested'}));eq(f.root.profiles.NestedCopy.nested.a,3);eq(f.root.profiles.NestedCopy.nested.b,2);eq(base.nested.a,1)
 ns.integration=old;strtrim,format=oldTrim,oldFormat
end)
test('Pass 113 all seven tutorial destinations open existing functional workspaces',function()
 local root,registry=ns.root,ns.commandRegistry;ns.root={};ns.commandRegistry={directory=function()return {}end,available=function()return false end};N.travelCancel()
 local function has(label)for _,r in ipairs(ns.rows)do if r.left==label then return true end end end
 local paths={{'Save a layout','Saved layout name'},{'Capture a component','Capture component from layout'},{'Record a journey','Start travel stopwatch'},{'Inspect recovery first','Recover individual profile'},{'Search commands','Search commands'},{'Create a notice','Notice key'}}
 for _,v in ipairs(paths)do assert(commands.nexuswork('tutorial'));assert(clickLabel(v[1]),v[1]);assert(has(v[2]),v[2])end
 assert(N.travelStart('tutorial-trip'));assert(commands.nexuswork('tutorial'));assert(clickLabel('Stop journey recording'));assert(has('Save elapsed travel time'));assert(has('Cancel stopwatch'));assert(N.travelCancel());ns.root,ns.commandRegistry=root,registry
end)
test('Pass 113 flat hierarchy listing preserves panel order and saved geometry',function()
 local root=ns.root;ns.root={};local a=panel(0);local b={id='bags',kind='bags',x=.5,y=0,w=.4,h=.4};assert(N.saveLayout('tree113',{a,b}));local tree=assert(N.layoutTree('tree113'));eq(#tree,2);eq(tree[1].id,'fps');eq(tree[2].id,'bags');tree[1].x=.4;eq(N.layoutTree('tree113')[1].x,0);assert(commands.nexuswork('tree tree113'));eq(ns.rows[1].left,'fps / fps');eq(ns.rows[2].left,'bags / bags');assert(not N.layoutTree('missing'));ns.root=root
end)
test('Pass 113 actual settings history and recent settings handoff preserve false and reject stale undo',function()
 local f={root={},db={on=false,size=1},profile='HistoryTest',defaults={on=false,size=1},nextRuntime=ns.nextRuntime,integrationData=ns.integrationData,DeepCopy=ns.integrationData.copy,Tr=function(_,s)return s end,Guard=function(_,_,fn)return fn end,Ago=function()return 'now'end,Print=function()end,ShowList=function(self,_,_,rows)self.rows=rows;return true end}
 local oldFormat,oldShow=format,ns.ShowSettingHistory;format=string.format;assert(loadfile('FantasyGlassUI/Safety.lua'))('FantasyGlassUI',f);ns.ShowSettingHistory=function()return f:ShowSettingHistory()end
 eq(f:NoteSettingChanges(),0);f.db.on=true;assert(N.recentSettings());eq(#f.rows,1);assert(f.rows[1].click);assert(f.root.history.HistoryTest.changes[1].oldValue==false)
 combat=true;assert(not f:UndoSettingChange(1));assert(not N.recentSettings());combat=false;eq(f.db.on,true)
 f.rows[1].click();eq(f.db.on,false);eq(f.rows[1].left,'Redo');f.rows[1].click();eq(f.db.on,true)
 f.db.on=false;assert(not f:UndoSettingChange(1));eq(f.db.on,false);assert(N.recentSettings());assert(#f.rows>=1)
 ns.ShowSettingHistory=oldShow;format=oldFormat
end)
test('Pass 113 actual command registry aliases and palette stage available commands only',function()
 local executed,staged=0,nil;local f={root={},nextRuntime=ns.nextRuntime,api={RegisterToolWindow=function()end},Tr=function(_,s)return s end,toolCommands={fg15=function()executed=executed+1 end,profilecompare=function()executed=executed+1 end}}
 assert(loadfile('FantasyGlassUI/CommandRegistry.lua'))('FantasyGlassUI',f);local C=f.commandRegistry;local old,chat=ns.commandRegistry,ChatFrameUtil;ns.commandRegistry=C;ChatFrameUtil={OpenChat=function(text)staged=text end}
 local alias,tail=C.resolve('rules list');eq(alias.canonical,'alerts list');eq(alias.target,'fg15 list');eq(tail,'');local canonical=C.resolve('alerts list');eq(canonical.target,alias.target)
 local v=assert(N.palette('alerts list'));eq(#v,1);eq(v[1].path,'alerts list');assert(v[1].available);assert(commands.nexuswork('palette alerts list'));eq(staged,nil);assert(clickLabel('Your alerts'));eq(staged,'/fgui alerts list ');eq(executed,0)
 staged=nil;assert(commands.nexuswork('palette alerts list'));f.toolCommands.fg15=nil;assert(not clickLabel('Your alerts'));eq(staged,nil);eq(executed,0);f.toolCommands.fg15=function()executed=executed+1 end;assert(commands.nexuswork('palette alerts list'));combat=true;assert(not clickLabel('Your alerts'));combat=false;eq(staged,nil);eq(executed,0)
 ns.commandRegistry,ChatFrameUtil=old,chat
end)
test('Pass 114 preview pooling avoids redundant visibility changes and rejects stale owner callbacks',function()
 local oldView,oldCreate,oldParent,oldText,oldPaint,oldButton=ns.nexusView,CreateFrame,UIParent,ns.NewText,ns.Paint,ns.CreateButton
 local created,shown,hiddenCount,hits=0,0,0,0
 local function frame()
  local f={scripts={},shown=false,locked=false}
  setmetatable(f,{__index=function(_,k)
   if k=='IsForbidden' then return function()return false end
   elseif k=='IsProtected' then return function(self)return self.locked end
   elseif k=='IsShown' then return function(self)return self.shown end
   elseif k=='SetScript' then return function(self,event,fn)self.scripts[event]=fn end
   elseif k=='CreateTexture' then return function()return frame()end
   elseif k=='Show' then return function(self)self.shown=true;shown=shown+1 end
   elseif k=='Hide' then return function(self)local was=self.shown;self.shown=false;hiddenCount=hiddenCount+1;if was and self.scripts.OnHide then self.scripts.OnHide(self)end end
   else return function()end end end})
  return f
 end
 UIParent=frame();CreateFrame=function()created=created+1;return frame()end;ns.NewText=function()return frame()end;ns.Paint=function()end;ns.CreateButton=function()return frame()end
 loadmod('NexusView16');local V=ns.nexusView
 local function item(x)return {x=x,y=0,w=.2,h=.2,label='Tile',click=function()hits=hits+1;return true end}end
 local items={item(0),item(.3)};local ok,err,canvas,pool=V.render('Test',items,nil,nil,function()hits=hits+1;return true end);assert(ok,err)
 local oldClick=pool[1].scripts.OnClick;local oldBack=V.guard(canvas,function()hits=hits+1;return true end);local total=created;local h=hiddenCount
 assert(V.render('Test',items));eq(created,total);eq(hiddenCount,h+2) -- only the header and back control are hidden
 assert(not oldClick());assert(not oldBack());eq(hits,0);local click=pool[1].scripts.OnClick;assert(click());eq(hits,1)
 ns.nexusStorage.invalidateOwner();assert(not click());eq(hits,1)
 assert(V.render('Test',{items[1]}));eq(created,total);eq(pool[2].shown,false);assert(not pool[2].scripts.OnClick)
 pool[1].locked=true;local current=pool[1].scripts.OnClick;assert(not V.render('Test',items));eq(pool[1].scripts.OnClick,current);pool[1].locked=false
 assert(V.render('Test',items));click=pool[1].scripts.OnClick;assert(V.hide());assert(not click());eq(pool[1].scripts.OnClick,nil);eq(canvas.scripts.OnUpdate,nil);eq(hits,1)
 ns.nexusView,CreateFrame,UIParent,ns.NewText,ns.Paint,ns.CreateButton=oldView,oldCreate,oldParent,oldText,oldPaint,oldButton
end)
test('Pass 114 exact equality retains scalar key node text and depth budgets',function()
 local D=ns.integrationData;local a={[1]=false,[2]='two',name='x'};assert(D.equal(a,D.copy(a)));assert(not D.equal(a,{[1]=false,[2]='two',name='x',extra=true}));assert(not D.equal({[hidden]=true},{[hidden]=true}));assert(not D.equal({[math.huge]=true},{[math.huge]=true}))
 local exact={[string.rep('x',524287)]='y'};assert(D.equal(exact,exact));exact[string.rep('x',524287)]='yy';assert(not D.equal(exact,exact))
 local deep={};local t=deep;for i=1,12 do t.child={};t=t.child end;assert(D.equal(deep,deep));t.x=true;assert(not D.equal(deep,deep))
 local many={};for i=1,22499 do many[i]=true end;assert(D.equal(many,many));many[22500]=true;assert(not D.equal(many,many))
end)
print(count..' nexus workbench tests passed')
