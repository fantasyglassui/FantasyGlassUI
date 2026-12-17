-- Full modules loaded with client dependencies mocked; initialization callbacks not executed unless specified.
local count=0
local function test(n,f) local ok,e=pcall(f);if not ok then error('FAIL wrapup: '..n..': '..tostring(e),0) end;count=count+1;print('PASS wrapup: '..n) end
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b)) end
local function noop() end
local hidden={};format=string.format;time=os.time;date=os.date
function CreateFrame()return {RegisterEvent=noop,SetScript=noop,UnregisterEvent=noop}end
local ns={db={},root={},loaded={},errors={},MEDIA='',Tr=function(_,s)return s end,TrN=function(_,n,a,b)return n==1 and a or b end,IsSecret=function(_,v)return v==hidden end,NewModule=noop,GoldYield=noop,Trim=function(s)return s:match('^%s*(.-)%s*$')end,PrintRaw=noop,Clock=function(n)return tostring(n)end,Coins=function(_,n)return tostring(n)end,SignalHex=function()return ''end}
local function loadmod(name)assert(loadfile('FantasyGlassUI/'..name..'.lua'))('FantasyGlassUI',ns)end
loadmod('CallbackGuards')
local function start(k,f,deps)local ok=ns:StartFeature({key=k,fn=f,requires=deps});if ok then ns.loaded[k]=true end;return ok end
test('late provider sibling failure rolls back transitive dependents',function()
 local order={};local function resource(k)return function()ns:TrackStartupResource(function()order[#order+1]=k;return true end)end end
 assert(start('provider',resource('provider')));assert(start('dependent',resource('dependent'),{'provider'}));assert(start('leaf',resource('leaf'),{'dependent'}));assert(start('unrelated',resource('unrelated')));assert(not start('provider',function()error('late')end));local removed=ns:FinishFeatureStartup();eq(#removed,2);eq(order[1],'provider');eq(order[2],'leaf');eq(order[3],'dependent');eq(ns.loaded.leaf,nil);eq(ns.loaded.dependent,nil);assert(ns.loaded.unrelated);eq(ns.startupStatus.leaf.dependency,'dependent')
end)
test('successful dependencies survive startup finalization',function()assert(start('provider2',noop));assert(start('dependent2',noop,{'provider2'}));eq(#ns:FinishFeatureStartup(),0);assert(ns.loaded.dependent2)end)
test('late sibling adds dependency to group',function()assert(start('p3',noop));assert(start('d3',noop));assert(start('d3',noop,{'p3'}));assert(not start('p3',function()error('fail')end));eq(#ns:FinishFeatureStartup(),1);eq(ns.loaded.d3,nil)end)
test('throttle ignores invalid elapsed without poisoning next update',function()local n=0;local f=ns:Throttle('t',1,function()n=n+1 end);f(nil,.5);f(nil,0/0);f(nil,math.huge);f(nil,-2);f(nil,'bad');f(nil,.5);eq(n,1)end)
test('frame usability rejects unreadable frame and forbidden result',function()assert(not ns:Usable(hidden));assert(not ns:Usable({IsForbidden=function()return hidden end}));assert(not ns:Usable({IsForbidden=function()error('failure')end}));assert(ns:Usable({IsForbidden=function()return false end}))end)
loadmod('Data')
test('size of cyclic data terminates and retains other fields',function()local a={number=2};a.a=a;a.b=a;eq(ns.DataSize(a),16+8+8+3+3)end)
test('size counts separate serialized occurrences of shared table',function()local t={a=1};eq(ns.DataSize({x=t,y=t}),16+6+2*ns.DataSize(t))end)
test('data size estimates scalar and mixed values',function()eq(ns.DataSize('abc'),5);eq(ns.DataSize(false),4);eq(ns.DataSize(1),8);eq(ns.DataSize(hidden),0)end)
loadmod('Goals14More')
test('secondary professions found with empty primary slots',function()GetProfessions=function()return nil,nil,3,nil,5 end;GetProfessionInfo=function(i)return i==3 and 'Fishing' or 'Cooking',nil,20,75 end;local a=ns.Goals14Professions();eq(#a,2);eq(a[1].name,'Fishing');eq(a[2].name,'Cooking')end)
test('profession maximum hidden or invalid falls back to rank',function()GetProfessions=function()return 1,2 end;GetProfessionInfo=function(i)return 'Prof',nil,i==1 and 10 or 0/0,hidden end;local a=ns.Goals14Professions();eq(#a,1);eq(a[1].max,10)end)
test('profession index rejects hidden, fractional and infinite values',function()GetProfessions=function()return hidden,0,1.5,math.huge,4 end;GetProfessionInfo=function(i)eq(i,4);return 'Cooking',nil,10,75 end;eq(#ns.Goals14Professions(),1)end)
test('date rejects invalid month-day normalization',function()eq(ns.Goals14ParseDate('2026-02-29'),nil);eq(ns.Goals14ParseDate('2026-04-31'),nil);assert(ns.Goals14ParseDate('2028-02-29'));assert(ns.Goals14ParseDate('2026-04-30'))end)
loadmod('Character')
test('durability severity and full gear',function()local t,k=ns.DurabilityText(25,100);eq(t,'25%');eq(k,'bad');eq(ns.DurabilityText(100,100),nil);local _,w=ns.DurabilityText(60,100);eq(w,'warn')end)
test('durability rejects invalid numerical observations',function()for _,v in ipairs({-1,math.huge,0/0,hidden}) do eq(ns.DurabilityText(v,100),nil) end;eq(ns.DurabilityText(10,math.huge),nil)end)
test('item average handles incomplete or malformed values',function()eq(ns.AverageItemLevel({40,60}),50);eq(ns.AverageItemLevel({40,'50'}),nil);eq(ns.AverageItemLevel({40,hidden}),nil);eq(ns.AverageItemLevel({40,math.huge}),nil)end)
loadmod('CastBar')
test('channel notches match equal segments',function()local a=ns.ChannelNotches(4,100);eq(#a,3);eq(a[1],25);eq(a[3],75);eq(#ns.ChannelNotches(2,100),1)end)
test('channel notches reject excessive, hidden or nonfinite dimensions',function()for _,v in ipairs({math.huge,0/0,21,3.5,hidden}) do eq(#ns.ChannelNotches(v,100),0)end;eq(#ns.ChannelNotches(4,math.huge),0);eq(#ns.ChannelNotches(4,hidden),0)end)
test('cast completion ignores hidden and invalid results',function()assert(ns.CastEndedWhole(true,false,.2,false));assert(not ns.CastEndedWhole(true,false,-math.huge,false));assert(not ns.CastEndedWhole(true,hidden,.2,false));assert(not ns.CastEndedWhole(false,false,0,hidden));assert(ns.CastEndedWhole(false,false,1,true))end)
loadmod('GroupLoot')
test('loot protocol parses distinct positive item IDs',function()local k,a=ns.GroupLootParse('GLQ:1,2,1');eq(k,'ask');eq(#a,2);eq(a[2],2);local b,id,n=ns.GroupLootParse('GLU:7:0');eq(b,'answer');eq(id,7);eq(n,0)end)
test('loot protocol rejects malformed or oversized messages',function()for _,v in ipairs({'GLQ:0','GLQ:1,,2','GLQ:1,','GLQ:,1','GLU:0:1','GLU:1:100001','GLQ:'..string.rep('9',300),hidden})do eq(ns.GroupLootParse(v),nil)end end)
test('loot record rejects invalid IDs, amounts and display markup',function()eq(ns.GroupLootHear(0,nil,'A',5,1),nil);eq(ns.GroupLootHear(1,nil,'A',math.huge,1),nil);eq(ns.GroupLootHear(1,nil,'|cBAD',2,1),nil);eq(ns.GroupLootHear(1,nil,'A',hidden,1),nil)end)
test('loot results sort by improvement and count zero answers',function()local a=ns.GroupLootHear(1,'item:1','B',3,1);ns.GroupLootHear(1,nil,'A',3,2);ns.GroupLootHear(1,nil,'C',0,2);local list,n=ns.GroupLootWho(a);eq(n,3);eq(list[1].name,'A');eq(#list,2)end)
loadmod('Gallery')
test('gallery geometry supports corner and center anchors',function()local x,y=ns.GalleryRect('CENTER',0,0,200,100,1000,800);eq(x,400);eq(y,350);x,y=ns.GalleryRect('TOPRIGHT',-20,-30,100,50,1000,800);eq(x,880);eq(y,30)end)
loadmod('AltSetup')
test('alternate role respects class constraints',function()eq(ns.AltRole('TANK','MAGE'),'DAMAGE');eq(ns.AltRole('HEALER','DRUID'),'HEALER');eq(ns.AltRole(nil,'WARRIOR'),'DAMAGE')end)
test('alternate profile only applies class suggestions and role layout',function()ns.layouts={DAMAGE={player={'CENTER',1,2}}};local d={role='TANK',travelBar=false,kickOrder={'a'}};local r=ns.FitProfile(d,'WARRIOR','MAGE');eq(d.role,'DAMAGE');assert(r.roleChanged);eq(d.pos.player[3],1);eq(d.travelBar,true);eq(d.kickOrder,nil)end)
loadmod('AskPlaces145')
test('place query distinguishes settings questions',function()eq(ns.AskPlaceQuery('where is the mining trainer').arg,186);eq(ns.AskPlaceQuery('nearest flight master').kind,'flight');eq(ns.AskPlaceQuery('where are the flight settings'),nil);eq(ns.AskPlaceQuery(hidden),nil)end)
loadmod('Encounters')
test('boss timer compares previous record',function()local a=ns.BossResult('Boss',10,20);eq(a,true);eq(ns.BossResult('Boss',20,20),false);eq(ns.BossResult('Boss',20,nil),true)end)
loadmod('ThreatMeter')
test('compact threat excludes player and limits display',function()local a=ns.ThreatCompactList({{unit='player'},{unit='party1'},{unit='party2'},{unit='party3'},{unit='party4'}});eq(#a,3);eq(a[1].unit,'party1');eq(ns.ThreatRowColor(100,true),'bad');eq(ns.ThreatRowColor(80,true),'warn');eq(ns.ThreatRowColor(hidden,true),'@accent')end)
loadmod('VendorSummary')
test('vendor summaries separate repairs from purchases',function()eq(ns.VendorSummaryLine({}),nil);local s=ns.VendorSummaryLine({sold=100,spent=50,repair=20,soldCount=2,boughtCount=1});assert(s:find('sold 2 items for 100',1,true));assert(s:find('bought 1 item for 30',1,true));assert(s:find('repaired for 20',1,true))end)
loadmod('Warnings')
test('combat duration format boundary',function()eq(ns.CombatTimerText(59),'0:59');eq(ns.CombatTimerText(60),'1:00');eq(ns.CombatTimerText(3600),'1:00:00')end)
loadmod('GroupTest')
test('practice group retains genuine existing player record',function()local r={Me={fake=false}};local a=ns.TestGroupFill(r,10,'Me','MAGE',{2139});eq(#a,#ns.TEST_GROUP);eq(r.Me.fake,false);eq(r.Aldric.spells[871],1510)end)
-- (15.6) The login briefing is in the optional Analytics pack, which runs after the core with the core's namespace as the global.
_G.FantasyGlassUI=ns;assert(loadfile('FantasyGlassUI_Analytics/Briefing.lua'))('FantasyGlassUI_Analytics',{})
test('briefing deduplicates lockouts and excludes current character mail',function()local a=ns.BriefingLines({now=100,me='me',alts={me={mail=true,name='Me'},other={mail=true,name='Other'}},oldLockouts={{name='Dungeon',ends=90},{name='Dungeon',ends=95},{name='Future',ends=101}},lastSeen=50});eq(#a,2);eq(a[1].open,'alts');assert(a[1].left:find('Other',1,true));eq(a[2].open,'lockouts')end)
loadmod('Arena')
test('enemy cooldown tracks known spell and resets',function()eq(ns.EnemyCDUsed('arena1',1766,100),'kick');local a=ns.EnemyCDLine('arena1',105,true);eq(#a,2);eq(a[2].left,5);eq(ns.EnemyCDLine('arena1',120,false)[1].left,0);ns.EnemyCDReset();eq(#ns.EnemyCDLine('arena1',120,false),0)end)
loadmod('Upgrades')
test('gear suggestions never put unbound item in equip plan',function()ns.EQUIP_SLOTS={INVTYPE_HEAD={1}};local a,b=ns.EquipPlan({{link='a',ilvl=20,loc='INVTYPE_HEAD',bound=false},{link='b',ilvl=15,loc='INVTYPE_HEAD',bound=true}},{[1]={ilvl=10}});eq(#a,1);eq(a[1].item.link,'b');eq(#b,1)end)
loadmod('DamageMeter')
test('meter prefers reported and computed rates in order',function()local a,b=ns.MeterPerSecond({amountPerSecond=20,totalAmount=100},{duration=2});eq(a,20);eq(b,'figure');a,b=ns.MeterPerSecond({totalAmount=100},{duration=4});eq(a,25);eq(b,'computed');eq(ns.MeterPerSecond({totalAmount=100},{duration=0}),nil)end)
-- (15.6) A drawer too short for any damage row now reports 0 rows; threat rows give way so one damage row fits.
test('meter row limits and history order',function()eq(ns.MeterRowsThatFit(nil),8);eq(ns.MeterRowsThatFit(5000),12);eq(ns.MeterRowsThatFit(1),0);eq(ns.MeterThreatRowsThatFit(100,3),2);eq(ns.MeterRowsThatFit(100,2),1);eq(ns.MeterThreatRowsThatFit(48,3),0);eq(ns.MeterRowsThatFit(0/0),8);local a=ns.MeterPastSessions({{id=1},{id=2},{id=3}},2);eq(#a,2);eq(a[1].id,3)end)
test('startup rollback removes owned hooks but preserves unrelated hooks',function()
 local hooks,n={},0; ns:TrackFeatureHook(hooks,function()n=n+1 end)
 assert(not start('hooks',function() ns:TrackFeatureHook(hooks,function()n=n+100 end);error('init')end));for _,f in ipairs(hooks)do f()end;eq(n,1)
end)
test('hook cancel is idempotent and leaves sibling order unchanged',function()local h,n={},0;local a=ns:TrackFeatureHook(h,function()n=n+10 end);ns:TrackFeatureHook(h,function()n=n+1 end);assert(a());assert(not a());for _,f in ipairs(h)do f()end;eq(n,1)end)
test('bar extras only register timers when unit frames start',function()
 local init,frames,timers,off=0,0,0,0
 ns.OnTheme=noop
 ns.NewModule=function(_,k,f)eq(k,'unitFrames');init=f end
 CreateFrame=function()frames=frames+1;return {RegisterEvent=noop,SetScript=noop,UnregisterAllEvents=function()off=off+1 end}end
 ns.Every=function()timers=timers+1;ns:TrackStartupResource(function()timers=timers-1;return true end)end
 loadmod('BarExtras');eq(frames,0);eq(timers,0);assert(type(init)=='function')
 assert(start('unitFrames',init));eq(frames,1);eq(timers,1);assert(not start('unitFrames',function()error('late')end));eq(timers,0);eq(off,1)
end)
local function tidyRoot()
 ns.CharKey=function()return 'Me - Realm' end;ns.DaysBetween=function(a,b)return b-a end;ns.builtinGuides={};ns.GUIDE_TRIP='trip'
 return {alts={['Old - Realm']={at=1}},charSeen={['Old - Realm']=1},prices={houses={H={scanAt=1,items={[1]={day=1},[2]={day=1}}}}},guideState={['Other - Realm']={name='Deleted'}}}
end
local now=200*86400;local today=200
local function preview(r)return ns.DataTidyFind(r,now,today,'Me - Realm',{})end
test('tidy preserves character played since preview or selected as main',function()local r=tidyRoot();local f=preview(r);r.charSeen['Old - Realm']=now;r.mainChar='Old - Realm';ns.DataTidyRemove(r,f,now,today);assert(r.alts['Old - Realm']);assert(r.charSeen['Old - Realm'])end)
test('tidy only removes still-old prices and preserves newly scanned house',function()local r=tidyRoot();local f=preview(r);r.prices.houses.H.items[1].day=today;r.prices.houses.H.scanAt=now;ns.DataTidyRemove(r,f,now,today);assert(r.prices.houses.H.items[1]);eq(r.prices.houses.H.items[2],nil)end)
test('tidy does not delete a recreated guide',function()local r=tidyRoot();local f=preview(r);r.guides={Deleted={}};ns.DataTidyRemove(r,f,now,today);assert(r.guideState['Other - Realm'])end)
test('tidy refuses changed root or unreliable clock',function()local r=tidyRoot();local f=preview(r);eq(ns.DataTidyRemove(tidyRoot(),f,now,today),0);eq(ns.DataTidyRemove(r,f,now,today,true),0);assert(r.prices.houses.H.items[1])end)
test('tidy removes eligible records and empty stale house',function()local r=tidyRoot();local f=preview(r);assert(ns.DataTidyRemove(r,f,now,today)>0);eq(r.alts['Old - Realm'],nil);eq(r.prices.houses.H,nil);eq(r.guideState['Other - Realm'],nil)end)
test('feature-owned hooks are suspended while feature is stopped',function()local h,n={},0;assert(start('hookowner',function()ns:TrackFeatureHook(h,function()n=n+1 end)end));h[1]();eq(n,1);ns.featureStopped.hookowner=true;h[1]();eq(n,1);ns.featureStopped.hookowner=nil;h[1]();eq(n,2)end)
print(count..' platinum wrapup tests passed')
