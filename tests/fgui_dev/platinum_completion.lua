-- Platinum: exercise actual service functions with injected failure and mocked client state.
local total=0
local function test(label,fn)
    local ok,err=pcall(fn); if not ok then error('FAIL platinum2: '..label..': '..tostring(err),0) end
    total=total+1; print('PASS platinum2: '..label)
end
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b)) end
local function noop() end
local clock,combat,profileReads=0,false,0
local frames,hidden={},{}
format=string.format
function GetTime() return clock end
function debugprofilestop() profileReads=profileReads+1; return 0 end
function InCombatLockdown() return combat end
function issecretvalue(v) return v==hidden end
function CreateFrame()
    local f={scripts={},events={}}
    function f:SetScript(k,v) self.scripts[k]=v end
    function f:RegisterEvent(e) self.events[e]=true end
    function f:UnregisterEvent(e) self.events[e]=nil end
    function f:UnregisterAllEvents() self.events={} end
    frames[#frames+1]=f;return f
end
local function nsnew()
    return {root={},db={},api={},errors={},PrintRaw=noop,Print=noop,Tr=function(_,s)return s end,Guard=function(_,_,fn)return fn end,NewModule=noop,Every=noop,After=noop,OnTheme=noop,IsSecret=function(_,v)return v==hidden end}
end
local function loadmod(ns,n) assert(loadfile('FantasyGlassUI/'..n..'.lua'))('FantasyGlassUI',ns) end
local function excerpt(ns,n,a,b)
    local f=assert(io.open('FantasyGlassUI/'..n..'.lua'));local s=f:read('*a');f:close()
    local i=assert(s:find(a,1,true));local j=assert(s:find(b,i+#a,true));local compile=loadstring or load
    assert(compile('local ns=...\n'..s:sub(i,j-1)))(ns)
end
local ns=nsnew(); ns.loaded={}; ns.modules={}; loadmod(ns,'CallbackGuards');loadmod(ns,'SharedTimers');local legacy=frames[#frames];loadmod(ns,'NextRuntime');local R=ns.nextRuntime;local driver=frames[#frames]
local function tick(dt)if legacy.scripts.OnUpdate then legacy.scripts.OnUpdate(legacy,dt) end end
local function step(dt)clock=clock+dt;R.tick()end
local function start(key,fn,requires)return ns:StartFeature({key=key,fn=fn,requires=requires})end
test('dependency failure skips initializer',function()local n=0;assert(not start('dep',function()n=n+1 end,{'missing'}));eq(n,0);eq(ns.startupStatus.dep.dependency,'missing')end)
test('satisfied dependency allows initializer',function()ns.loaded.base=true;local n=0;assert(start('ready',function()n=n+1 end,{'base'}));eq(n,1);eq(ns.startupStatus.ready.state,'loaded')end)
test('registered startup resources roll back in reverse order',function()local out={};assert(not start('rollback',function()ns:TrackStartupResource(function()out[#out+1]='A'end);ns:TrackStartupResource(function()out[#out+1]='B'end);error('failed')end));eq(table.concat(out),'BA');eq(ns.startupStatus.rollback.cleanupFailures,0)end)
test('cleanup failure does not skip remaining resources',function()local n=0;assert(not start('cleanup',function()ns:TrackStartupResource(function()n=n+1 end);ns:TrackStartupResource(function()return false end);ns:TrackStartupResource(function()error('cleanup')end);error('start')end));eq(n,1);eq(ns.startupStatus.cleanup.cleanupFailures,2)end)
test('successful initialization retains resources',function()local n=0;assert(start('good',function()ns:TrackStartupResource(function()n=n+1 end)end));eq(n,0);eq(ns.startingModule,nil)end)
test('nested startup is rejected and restores owner',function()assert(start('outer',function()assert(not start('inner',function()error('never')end));eq(ns.startingModule,'outer')end));eq(ns.startingModule,nil)end)
test('startup failure cancels shared timer',function()local n=0;assert(not start('periodic',function()ns:Every(1,'test',function()n=n+1 end);error('startup')end));eq(ns.LegacyTimerCount(),0);tick(2);eq(n,0)end)
test('already canceled startup timer does not count as failed cleanup',function()assert(not start('cancelled',function()local off=ns:Every(1,'test',noop);assert(off());error('startup')end));eq(ns.startupStatus.cancelled.cleanupFailures,0)end)
test('extension timer rollback removes job',function()assert(not start('ext',function()R.every('test',1,noop);error('startup')end));eq(R.lifecycle().jobs,0)end)
test('extension event rollback unregisters event',function()assert(not start('evt',function()assert(R.subscribe('test','PLAYER_LOGIN',noop));error('startup')end));eq(R.lifecycle().subscriptions,0);assert(not driver.events.PLAYER_LOGIN)end)
test('failed event rollback leaves callback inert',function()local n=0;local orig=driver.UnregisterEvent;driver.UnregisterEvent=function()return false end;local stop;assert(not start('evtfailed',function()stop=assert(R.subscribe('test','PLAYER_LOGIN',function()n=n+1 end));error('startup')end));eq(ns.startupStatus.evtfailed.cleanupFailures,1);driver.scripts.OnEvent(driver,'PLAYER_LOGIN');eq(n,0);driver.UnregisterEvent=orig;assert(stop())end)
test('legacy wrapper failure cannot interrupt other timers',function()local orig=ns.Guard;ns.Guard=function(_,_,fn)return fn end;ns:Every(1,'bad',function()error('fixture')end);local n=0;local stop=ns:Every(1,'good',function()n=n+1 end);tick(1);eq(n,1);eq(ns.LegacyTimerCount(),1);tick(1);eq(n,2);stop();ns.Guard=orig end)
excerpt(ns,'Core','function ns:After','-- Class colors.');local delayed={};C_Timer={After=function(_,fn)delayed[#delayed+1]=fn end}
test('failed initializer invalidates pending native timer',function()local n=0;assert(not start('delay',function()ns:After(1,function()n=n+1 end);error('startup')end));delayed[#delayed]();eq(n,0)end)
test('successful initializer delayed callback executes only once',function()local n=0;assert(start('delayok',function()ns:After(1,function()n=n+1 end)end));local f=delayed[#delayed];f();f();eq(n,1)end)
ns.nextGathering={};ns.nextEconomy={};loadmod(ns,'NextAPI');local X=ns.api.Extensions
local function opts(requires)return {minAPI=1,maxAPI=1,requires=requires}end
test('missing plugin dependency is refused',function()assert(not X.RegisterPlugin('consumer','1',opts({'none'})))end)
test('plugin dependency prevents provider disposal until consumer is removed',function()local a=assert(X.RegisterPlugin('provider','1'));local b=assert(X.RegisterPlugin('consumer','1',opts({'provider'})));assert(not a.Dispose());assert(b.Dispose());assert(a.Dispose())end)
test('plugin metadata is copied',function()local a=assert(X.RegisterPlugin('provider','1'));local b=assert(X.RegisterPlugin('consumer','1',opts({'provider'})));local v=X.DescribePlugin('consumer');v.requires[1]='different';eq(X.DescribePlugin('consumer').requires[1],'provider');b.Dispose();a.Dispose()end)
test('plugin dependency duplicates rejected',function()local a=assert(X.RegisterPlugin('provider','1'));assert(not X.RegisterPlugin('consumer','1',opts({'provider','provider'})));a.Dispose()end)
test('plugin dependency sparse list rejected',function()local a=assert(X.RegisterPlugin('provider','1'));assert(not X.RegisterPlugin('consumer','1',opts({[2]='provider'})));a.Dispose()end)
test('plugin rejects hidden and self dependencies',function()assert(not X.RegisterPlugin('consumer','1',opts(hidden)));assert(not X.RegisterPlugin('consumer','1',opts({'consumer'})))end)
test('plugin registration rollback cleans owned jobs and plugin ID',function()assert(not start('plugrollback',function()local p=assert(X.RegisterPlugin('temporary','1'));assert(p.Every('work',1,noop));assert(p.Subscribe('event','PLAYER_LOGIN',noop));error('startup')end));eq(R.lifecycle().jobs,0);eq(R.lifecycle().subscriptions,0);eq(X.DescribePlugin('temporary'),nil);eq(ns.startupStatus.plugrollback.cleanupFailures,0)end)
loadmod(ns,'IntegrationData');local D=ns.integrationData
test('aggregate budget returns independent totals',function()local b=assert(D.recoveryBudget({A={id='A',history={1,2}}}));eq(b.records,1);assert(b.nodes>0 and b.textBytes>0)end)
test('aggregate budget rejects mismatched record id',function()assert(not D.recoveryBudget({A={id='B'}}))end)
test('aggregate budget rejects malformed records',function()assert(not D.recoveryBudget({A={id='A',history={function()end}}}))end)
test('aggregate budget rejects too much text even though individual records are valid',function()local data={};local text=string.rep('x',500000);for i=1,18 do local id='char'..i;data[id]={id=id,history={text}}end;assert(D.copy(data.char1));assert(not D.recoveryBudget(data))end)
test('aggregate budget rejects more than 40 records',function()local data={};for i=1,41 do local id='char'..i;data[id]={id=id}end;assert(not D.recoveryBudget(data))end)
test('compaction refuses budget failure without replacing history',function()ns.root={};for i=1,6 do assert(D.append('characters','A',{day=i,at=i*86400,gold=i},true))end;local preview=assert(D.compactPreview('A',3));local before=assert(D.copy(D.get('characters','A',false)));local orig=D.recoveryBudget;D.recoveryBudget=function()return nil,'fixture limit'end;assert(not D.compactCharacter('A',3,preview.token));D.recoveryBudget=orig;assert(D.equal(before,D.get('characters','A',false)))end)
-- Directly load the previously under-exercised modules, without initializing gameplay frames.
ns.Trim=function(s)return (s:gsub('^%s+',''):gsub('%s+$',''))end
ns.Is=function(a,b)return a==b end; ns.Yes=function(v)return v==true end
for _,m in ipairs({'MapCoords','MapExtras','Timers','Checklist','GoalAltsReach145','Consumables','QuestMarks','Inspect','ThemeFinder'}) do loadmod(ns,m) end
test('map coordinates omit invalid player position',function()eq(ns.MapCoordsText(-1,.5,.2,.3),'Cursor  20.0, 30.0')end)
test('map coordinates omit nonfinite values',function()eq(ns.MapCoordsText(0/0,.5,math.huge,.5),'')end)
test('map coordinates preserve valid boundary values',function()assert(ns.MapCoordsText(0,1,1,0):find('0.0, 100.0',1,true))end)
test('waypoint parsing preserves label',function()local x,y,l=ns.ParseWay('45.5, 62.1 Cave');eq(x,45.5);eq(y,62.1);eq(l,'Cave')end)
test('waypoint parsing rejects restricted input',function()assert(not ns.ParseWay(hidden));assert(not ns.ParseWay('101 20'))end)
test('direction rejects infinite and negative values',function()assert(not ns.DirectionWords(math.huge,100));assert(not ns.DirectionWords(0,-1))end)
test('large finite direction wraps in bounded work',function()assert(ns.DirectionWords(1e30,100))end)
test('direction words distinguish ahead and behind',function()local _,a=ns.DirectionWords(0,100);local _,b=ns.DirectionWords(math.pi,100);eq(a,'Ahead');eq(b,'Behind you')end)
test('timer duration rejects invalid colon seconds and rounded zero',function()assert(not ns.ParseDuration('1:99'));assert(not ns.ParseDuration('0.1s'))end)
test('timer duration preserves standard expressions',function()local sec,label=ns.ParseDuration('1h30m Raid');eq(sec,5400);eq(label,'Raid');eq(ns.ParseDuration('2:30 pull'),150)end)
test('timer duration bounds',function()eq(ns.ParseDuration('24h'),86400);assert(not ns.ParseDuration('25h'));assert(not ns.ParseDuration(hidden))end)
test('checklist stamp rejects unavailable or invalid reset',function()assert(not ns.ChecklistStamp(100,nil));assert(not ns.ChecklistStamp(100,-1));assert(not ns.ChecklistStamp(100,math.huge))end)
test('checklist stamp stable as reset countdown decreases',function()eq(ns.ChecklistStamp(100,200),ns.ChecklistStamp(110,190))end)
test('checklist missing reset preserves old history',function()local s={done={A={[1]=99}}};assert(not ns.ChecklistToggle(s,'A',{id=1,period='daily'},{}));eq(s.done.A[1],99)end)
test('checklist normal toggle and character isolation',function()local s={done={}};local item={id=1,period='daily'};assert(ns.ChecklistToggle(s,'A',item,{daily=1}));assert(ns.ChecklistDone(s,'A',item,{daily=1}));assert(not ns.ChecklistDone(s,'B',item,{daily=1}));assert(not ns.ChecklistToggle(s,'A',item,{daily=1}));assert(not ns.ChecklistDone(s,'A',item,{daily=1}))end)
test('alternate progression rejects invalid level and goal',function()assert(not ns.GoalAltsProgress({kind='level',need=10},{level=-1}));assert(not ns.GoalAltsProgress({kind='level',need=math.huge},{level=1}))end)
test('alternate progression handles legacy numeric profession strings',function()local n,l=ns.GoalAltsProgress({kind='prof',prof='Mining',need=100},{professions={{name='Mining',skill='50'}}});eq(n,.5);eq(l,'50 / 100')end)
test('alternate progression ignores invalid profession records',function()assert(not ns.GoalAltsProgress({kind='prof',prof='Mining',need=100},{professions={{name='Mining',skill=-1},{name='Mining',skill=0/0}}}))end)
test('alternate progression clamps completed goal',function()eq(ns.GoalAltsProgress({kind='level',need=10},{level=20}),1)end)
test('alternate progression orders equal progress consistently',function()local a=ns.GoalAltsClosest({kind='level',need=10},{B={name='B',level=5},A={name='A',level=5}},'B');eq(a[1].key,'A');assert(a[2].current)end)
test('consumable selection rejects negative and nonfinite caps',function()eq(#ns.ConsumablePick({},-1),0);eq(#ns.ConsumablePick({},math.huge),0)end)
test('consumable selection filters malformed and duplicate item IDs',function()local a=ns.ConsumablePick({{id=1,sub=1,level=2},{id=1,sub=1,level=2},{id='bad',sub=1},{id=2,sub=1,level=0/0},{id=3,sub=5}});eq(#a,2);eq(a[1].id,1);eq(a[2].id,3)end)
test('consumable selection sorts by kind then level',function()local a=ns.ConsumablePick({{id=1,sub=5,level=100},{id=2,sub=1,level=2},{id=3,sub=1,level=3}},2);eq(a[1].id,3);eq(a[2].id,2)end)
test('consumable selection rejects hidden level',function()eq(#ns.ConsumablePick({{id=1,sub=1,level=hidden}}),0)end)
Enum={TooltipDataLineType={QuestObjective=1}}
local function quest(v,lines)C_QuestLog={UnitIsRelatedToActiveQuest=function()return v end};C_TooltipInfo=lines and {GetUnit=function()return {lines=lines}end} or nil;return ns:UnitOnQuest('target')end
test('quest membership uses explicit true and false',function()eq(quest(true),true);eq(quest(false),false)end)
test('quest membership hidden answer is unknown',function()eq(quest(hidden),nil)end)
test('quest membership nonboolean answer can fall back to tooltip',function()eq(quest(0,{{type=1,completed=false}}),true)end)
test('quest membership does not infer incomplete from hidden completion',function()eq(quest(nil,{{type=1,completed=hidden}}),nil);eq(quest(nil,{{type=1,completed=nil}}),nil)end)
test('quest membership completed objective gives false',function()eq(quest(nil,{{type=1,completed=true}}),false)end)
test('quest membership known incomplete takes precedence over unknown',function()eq(quest(nil,{{type=1,completed=hidden},{type=1,completed=false}}),true)end)
GetInventoryItemLink=function()return 'item:123' end;C_Item={GetDetailedItemLevelInfo=function()return 100 end}
test('inspect level excludes nongear slots',function()eq(ns.InspectSlotLevel('target',4),nil);eq(ns.InspectSlotLevel('target',19),nil);eq(ns.InspectSlotLevel('target',1),100)end)
test('inspect level rejects nonfinite result',function()C_Item.GetDetailedItemLevelInfo=function()return math.huge end;eq(ns.InspectSlotLevel('target',1),nil)end)
test('inspect level rejects hidden link or unit',function()GetInventoryItemLink=function()return hidden end;eq(ns.InspectSlotLevel('target',1),nil);eq(ns.InspectSlotLevel(hidden,1),nil)end)
test('quest sounds recognize completion over objective',function()eq(ns.QuestProgress({done=0},{done=1,complete=true}),'complete');eq(ns.QuestProgress({done=0},{done=1}),'objective');eq(ns.QuestProgress({done=1},{done=1}),nil)end)
ns.root={};ns.themes={A={},B={},C={}};ns.themeOrder={'B','A','C'};ns.db.theme='A'
test('theme usage rejects negative and infinite values',function()assert(not ns.NoteThemeMinute('A',-1));assert(not ns.NoteThemeMinute('A',math.huge));eq(ns.ThemeMinutes('A'),0)end)
test('theme usage preserves invalid saved records instead of resetting',function()ns.root.themeUse.A='damaged';assert(not ns.NoteThemeMinute('A',1));eq(ns.root.themeUse.A,'damaged');ns.root.themeUse.A=nil end)
test('theme usage ranks equal minutes by catalog order',function()assert(ns.NoteThemeMinute('A',10));assert(ns.NoteThemeMinute('B',10));assert(ns.NoteThemeMinute('C',9));local a=ns.MostUsedThemes();eq(#a,2);eq(a[1],'B');eq(a[2],'A')end)
test('active theme cannot be hidden',function()assert(not ns:ToggleHiddenTheme('A'));assert(ns:ToggleHiddenTheme('B'));assert(ns.ThemeHiddenNow('B'));assert(not ns:ToggleHiddenTheme('B'))end)
-- Test actual loaded translation forms, not reimplemented plural rules.
ns.locales={};FantasyGlassUI=ns;(function() for l in io.lines('FantasyGlassUI_Locales/FantasyGlassUI_Locales.toc') do local f=l:gsub('%s+$','') if f:match('%.lua$') then assert(loadfile((('FantasyGlassUI_Locales/'..f):gsub('\\','/'))))() end end end)();excerpt(ns,'Skin','function ns:TrN','-- Which language');ns.seenStrings={};ns.L=ns.locales.ruRU;ns.activeLocale='ruRU'
test('Russian count forms distinguish 1 2 5 and 11',function()eq(ns:TrN(1,'%d letter','%d letters'),'%d письмо');eq(ns:TrN(2,'%d letter','%d letters'),'%d письма');eq(ns:TrN(5,'%d letter','%d letters'),'%d писем');eq(ns:TrN(11,'%d letter','%d letters'),'%d писем')end)
test('Russian count forms distinguish 21 and 24',function()eq(ns:TrN(21,'%d day','%d days'),'%d день');eq(ns:TrN(24,'%d day','%d days'),'%d дня')end)
test('additional Russian noun counts use all three forms',function()ns.activeLocale='ruRU';ns.L=ns.locales.ruRU;eq(ns:TrN(21,'%d player','%d players'),'%d игрок');eq(ns:TrN(12,'%d quest','%d quests'),'%d заданий');eq(ns:TrN(24,'%d run','%d runs'),'%d забега');eq(ns:TrN(5,'%d time','%d times'),'%d раз')end)
test('French zero noun uses singular but sentences retain prior rules',function()ns.activeLocale='frFR';ns.L=ns.locales.frFR;eq(ns:TrN(0,'%d day','%d days'),ns.L['%d day']);eq(ns:TrN(2,'%d day','%d days'),ns.L['%d days']);eq(ns:TrN(0,'Seen once. Click: the arrow points to it.','Seen %d times. Click: the arrow points to it.'),ns.L['Seen %d times. Click: the arrow points to it.'])end)
test('new Russian noun forms preserve count placeholder',function()ns.activeLocale='ruRU';ns.L=ns.locales.ruRU;for _,key in ipairs({'%d kill','%d death','%d wipe','%d spot','%d piece of loot'})do local forms=ns.pluralRussian[key];for _,entry in ipairs({{1,1},{2,2},{5,3},{11,3},{21,1}})do local got=ns:TrN(entry[1],key,key..'s');eq(got,forms[entry[2]]);assert(string.format(got,entry[1]):find(tostring(entry[1]),1,true))end end end)
test('non-Russian and unmapped keys keep established behavior',function()ns.activeLocale='enUS';ns.L=setmetatable({}, {__index=function(_,k)return k end});eq(ns:TrN(1,'%d day','%d days'),'%d day');eq(ns:TrN(2,'%d day','%d days'),'%d days');eq(ns:TrN(hidden,'%d day','%d days'),'%d days')end)
print(total..' platinum completion tests passed')
