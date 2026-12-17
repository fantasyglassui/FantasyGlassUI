-- Additional release acceptance tests. Full source modules; client APIs are mocks.
-- No real game actions, timers, purchases, or network activity.
local total=0
local function test(name, fn)
    local ok, err=pcall(fn)
    if not ok then error('FAIL excellence500: '..name..': '..tostring(err),0) end
    total=total+1; print('PASS excellence500: '..name)
end
local function eq(a,b) assert(a==b, tostring(a)..' ~= '..tostring(b)) end
local function near(a,b) assert(math.abs(a-b)<1e-7) end
local function noop() end
local frames={}
function CreateFrame() local f={RegisterEvent=noop,Hide=noop,Show=noop,SetScript=function(self,k,v) self[k]=v end}; frames[#frames+1]=f; return f end
local clock,combat=100,false
function GetTime() return clock end
function InCombatLockdown() return combat end
function time() return 100000 end
format=string.format
local secret={}
function issecretvalue(v) return v==secret end
local function nsnew()
 return {db={},root={},errors={},NewModule=noop,Every=noop,After=noop,Guard=function(_,_,f)return f end,OnTheme=noop,PlannerHook=noop,GuideRegisterLine=noop,GuideRegisterAction=noop,GuideRegisterCommand=noop,FolderFileDone=noop,PrintRaw=noop,Print=noop,IsSecret=function(_,v)return v==secret end,Tr=function(_,s)return s end,TrN=function(_,n,a,b)return n==1 and a or b end,Trim=function(s)return s:match('^%s*(.-)%s*$')end,Today=function()return 20261204 end,DaysBetween=function(a,b)return b-a end,CharKey=function()return 'A' end}
end
local function loadmod(ns,name,folder) if not ns.PlannerReadNumber then local f=assert(io.open('FantasyGlassUI/PlannerRecorders.lua'));local src=f:read('*a');f:close();local a=assert(src:find('function ns.PlannerReadNumber',1,true));local b=assert(src:find('-- Which of the choices',a,true));assert((loadstring or load)('local ns=...\n'..src:sub(a,b-1)))(ns) end; _G.FantasyGlassUI=ns; assert(loadfile((folder or 'FantasyGlassUI')..'/'..name..'.lua'))('FantasyGlassUI',ns) end
local ns=nsnew(); loadmod(ns,'EconomyLedger','FantasyGlassUI_Analytics')
-- Ledger: accounting invariants and retention behavior (10).
test('ledger merchant repairs are separated from purchases',function()eq(ns.LedgerKind({merchant=true,repair=true},false),'Repairs');eq(ns.LedgerKind({merchant=true},false),'Vendor purchases')end)
test('ledger merchant sales take precedence over other contexts',function()eq(ns.LedgerKind({merchant=true,auction=true},true),'Vendor sales')end)
test('ledger auction deposit is distinct from purchases',function()eq(ns.LedgerKind({auction=true,post=true},false),'Auction deposits');eq(ns.LedgerKind({auction=true},false),'Auction purchases')end)
test('ledger retains earned and spent separately',function()local d={};assert(ns.LedgerAdd(d,1,'Loot',60));assert(ns.LedgerAdd(d,1,'Loot',-10));eq(d[1].Loot.e,60);eq(d[1].Loot.s,10)end)
test('ledger rejects nonfinite and zero changes without mutation',function()local d={};for _,v in ipairs({0,0/0,math.huge,-math.huge,secret})do eq(ns.LedgerAdd(d,1,'Loot',v),false)end;eq(next(d),nil)end)
test('ledger rejects invalid day and corrupt bucket',function()local d={[1]='preserve'};for _,day in ipairs({0,1.5,math.huge})do eq(ns.LedgerAdd(d,day,'Loot',10),false)end;eq(ns.LedgerAdd(d,1,'Loot',10),false);eq(d[1],'preserve')end)
test('ledger prunes oldest days on forward insertion',function()local d={};for i=1,61 do assert(ns.LedgerAdd(d,i,'Loot',i))end;eq(d[1],nil);eq(d[2].Loot.e,2);eq(d[61].Loot.e,61)end)
test('ledger late insertion outside retention reports no stored change',function()local d={};for i=2,61 do assert(ns.LedgerAdd(d,i,'Loot',i))end;eq(ns.LedgerAdd(d,1,'Loot',5),false);eq(d[1],nil)end)
test('ledger sale split never exceeds actual gain',function()local a,b=ns.LedgerSaleSplit(50,100,0);eq(a,50);eq(b,0);a,b=ns.LedgerSaleSplit(50,0,100);eq(a,0);eq(b,50)end)
test('ledger totals exclude future and expired days and sort by gross flow',function()local d={[1]={Loot={e=1000}},[4]={Loot={e=50,s=10},Repairs={s=90}},[5]={Loot={e=10}},[6]={Loot={e=1000}}};local l,e,s=ns.LedgerTotals(d,5,2);eq(e,60);eq(s,100);eq(l[1].kind,'Repairs')end)
-- Activity and forecasts (10).
-- (15.6) Gold an hour by activity moved to the Analytics pack (ActivityHistory.lua); weekly goal and repairs stay in the core.
ns=nsnew();loadmod(ns,'EconomyActivity');loadmod(ns,'ActivityHistory','FantasyGlassUI_Analytics')
test('activity dungeon overrides recent signs',function()eq(ns.ActivityNow({gather=99},100,true),'dungeon')end)
test('activity chooses freshest sign and ignores expired signs',function()eq(ns.ActivityNow({quest=5,gather=95},100,false),'gather');eq(ns.ActivityNow({quest=1},200,false),nil)end)
test('activity rejects future timestamps',function()eq(ns.ActivityNow({farm=101,quest=99},100,false),'quest')end)
test('activity rejects unknown category without storage mutation',function()local d={};eq(ns.ActivityAdd(d,1,'unknown',10,20,0),false);eq(next(d),nil)end)
test('activity per hour includes item valuation and earned gold',function()local d={};ns.ActivityAdd(d,1,'farm',120,40,60);local l=ns.ActivityTotals(d,1,1);eq(l[1].perHour,3000)end)
test('activity does not estimate hourly rate for tiny samples',function()local d={};ns.ActivityAdd(d,1,'farm',59,100,0);eq(ns.ActivityTotals(d,1,1)[1].perHour,nil)end)
test('activity history retains eight latest weeks',function()local d={};for i=1,9 do ns.ActivityAdd(d,i,'quest',100,1,0)end;eq(d[1],nil);assert(d[2] and d[9])end)
test('weekly gold goal uses live current character money and clamps progress',function()local a,b,c=ns.GoldWeekProgress({goal=50,week=1,start={A=10,B=20}},1,{A={money=0},B={money=40}},'A',50);eq(a,60);eq(b,50);eq(c,1)end)
test('weekly gold rollover does not overwrite same week starting amount',function()local d={};assert(ns.GoldWeekNote(d,1,'A',10));eq(ns.GoldWeekNote(d,1,'A',20),false);eq(d.start.A,10);assert(ns.GoldWeekNote(d,2,'B',30));eq(d.start.A,nil)end)
test('repair forecast uses location observations before global average',function()local d={rate=5,runs={all={n=2,lost=30},Cave={n=2,lost=10}}};local r=ns.RepairForecast(d,10,100,'Cave');eq(r.now,50);eq(r.run,25);eq(r.after,75);eq(r.pct,85)end)
-- Merchant data and valuation (8).
ns=nsnew();loadmod(ns,'EconomyMarket');ns.GoldItemValue=function(id)return id*10 end
ns.GetItemInfo=function()return nil,nil,nil,nil,nil,nil,nil,nil,nil,nil,3 end
test('vendor valuation multiplies actual sell value by stack count',function()eq(ns.BagStackWorth(2,5,'vendor'),15)end)
test('market stack valuation rejects unavailable id',function()eq(ns.BagStackWorth(secret,3,'worth'),0);eq(ns.BagStackWorth(2,4,'worth'),80)end)
test('merchant notes deduplicate stock and track visits',function()local d={};local p={name='Shop',map=1,x=.2,y=.3};assert(ns.MerchantNote(d,p,{10,10,11},1));assert(ns.MerchantNote(d,p,{10,12},2));eq(d['Shop@1'].visits,2);eq(d['Shop@1'].items[11],nil);eq(d['Shop@1'].items[12],true)end)
test('empty merchant scan preserves last observed stock',function()local d={};local p={name='Shop',map=1};ns.MerchantNote(d,p,{10},1);ns.MerchantNote(d,p,{},2);assert(d['Shop@1'].items[10])end)
test('merchant stock cannot exceed retention cap',function()local d,ids={},{};for i=1,250 do ids[i]=i end;ns.MerchantNote(d,{name='Shop',map=1},ids,1);local n=0;for _ in pairs(d['Shop@1'].items)do n=n+1 end;eq(n,200)end)
test('merchant search ignores malformed records',function()local d={bad=3,a={items={[4]=true}},b={items={}}};eq(#ns.MerchantsSelling(4,d),1)end)
test('merchant nearest uses same-map location over unrelated visit frequency',function()local a={name='A',map=1,x=.1,y=.1,visits=1};local b={name='B',map=2,x=.1,y=.1,visits=99};eq(ns.MerchantPick({b,a},{map=1,x=.2,y=.2}),a)end)
test('merchant nearest falls back to most visited if no coordinates',function()local a={name='A',visits=1};local b={name='B',visits=9};eq(ns.MerchantPick({a,b},nil),b)end)
-- Gear and lockouts (10).
ns=nsnew();ns.EQUIP_SLOTS={INVTYPE_HEAD={1},INVTYPE_FINGER={11,12}};loadmod(ns,'Goals14Gear');loadmod(ns,'Goals14Lockouts')
local function picks(items,worn,slot)for _,r in ipairs(ns.Goals14GearPlan(items,worn))do if r.slot==slot then return r.picks end end end
local function gear(id,lvl,loc)return {id=id,ilvl=lvl,loc=loc or 'INVTYPE_HEAD'}end
test('gear excludes equal and lower item levels',function()eq(#picks({gear(1,20),gear(2,19)},{[1]=20},1),0)end)
test('gear caps recommendations to best three',function()local p=picks({gear(1,21),gear(2,22),gear(3,23),gear(4,24)},{[1]=20},1);eq(#p,3);eq(p[1].id,4);eq(p[3].id,2)end)
test('gear sorts equal upgrades by id',function()local p=picks({gear(3,25),gear(1,25)},{[1]=20},1);eq(p[1].id,1)end)
test('gear ring appears only for weaker equipped slot',function()local r={gear(1,25,'INVTYPE_FINGER')};local w={[11]=30,[12]=20};eq(#picks(r,w,11),0);eq(picks(r,w,12)[1].by,5)end)
test('gear ignores unsupported equipment location',function()eq(#picks({gear(1,99,'UNKNOWN')},{},1),0)end)
test('lockout history preserves lowest observed level and max boss count',function()local k={};ns.Goals14NoteInstances(k,{a={level=60,lockouts={{name='Cave',bosses=5}}},b={level=50,lockouts={{name='Cave',bosses=3}}}});eq(k.Cave.level,50);eq(k.Cave.bosses,5)end)
test('lockout active save excludes only saved character',function()local k={Cave={level=20,raid=false}};local a={A={level=30,lockouts={{name='Cave',ends=101}}},B={level=30}};local p=ns.Goals14OpenLockouts(k,a,100);eq(#p,1);eq(p[1].key,'B')end)
test('lockout expiration boundary allows entry',function()local p=ns.Goals14OpenLockouts({Cave={level=20}}, {A={level=30,lockouts={{name='Cave',ends=100}}}},100);eq(p[1].open[1].name,'Cave')end)
test('lockout lower-level character is excluded',function()eq(#ns.Goals14OpenLockouts({Cave={level=20}},{A={level=19}},100),0)end)
test('lockout ignores malformed saved rows and known records',function()local k={Cave={level=20,raid=false},bad=2};local a={A={level=30,lockouts={false,{name='Cave',ends=1}}}};local p=ns.Goals14OpenLockouts(k,a,100);eq(#p[1].open,1);eq(p[1].open[1].name,'Cave');ns.Goals14NoteInstances(k,a)end)
-- Reputation (8).
ns=nsnew();loadmod(ns,'Goals14Rep')
test('reputation recognizes goal standing case insensitively',function()eq(ns.Goals14StandingFromWord('rEvErEd'),7);eq(ns.Goals14StandingFromWord('unknown'),nil)end)
test('reputation returns zero for achieved standing',function()eq(ns.Goals14RepLeft({reaction=7,currentStanding=22000},6),0)end)
test('reputation uses client next threshold when applicable',function()eq(ns.Goals14RepLeft({reaction=5,currentStanding=4000,nextReactionThreshold=8000},6),4000)end)
test('reputation unavailable client values yield no estimate',function()eq(ns.Goals14RepLeft({reaction=secret,currentStanding=1000},6),nil)end)
test('reputation progress computes share from recorded starting value',function()local p=ns.Goals14RepProgress({standing=6,from=3000},{reaction=5,currentStanding=6000,nextReactionThreshold=9000});near(p,.5)end)
test('reputation pace excludes long idle gap',function()local r={};ns.Goals14PaceAdd(r,100,10);ns.Goals14PaceAdd(r,200,20);ns.Goals14PaceAdd(r,1000,30);eq(r.secs,100);eq(r.gained,60)end)
test('reputation pace requires fifteen minutes of evidence',function()eq(ns.Goals14PacePerHour({secs=899,gained=100}),nil);near(ns.Goals14PacePerHour({secs=900,gained=100}),400)end)
test('reputation pace rejects nonfinite gains and time',function()local r={};ns.Goals14PaceAdd(r,100,0/0);ns.Goals14PaceAdd(r,math.huge,10);eq(next(r),nil)end)
-- Collection and wipe review (8).
ns=nsnew();loadmod(ns,'CollectPlanner');loadmod(ns,'WipeReview','FantasyGlassUI_Analytics')
test('collection parser strips markup and splits source fields',function()local r=ns.CollectSourceParts('|cffffffffZone: Forest|r|nDrop: |Hitem:1|hBoss|h');eq(r.kind,'Zone');eq(r.parts[2][2],'Boss');eq(r.text,'Zone: Forest, Drop: Boss')end)
test('collection source rejects empty and hidden input',function()eq(ns.CollectSourceParts('  '),nil);eq(ns.CollectSourceParts(secret),nil)end)
test('collection filter uses literal matching not Lua patterns',function()eq(ns.CollectMatches({name='A.B'},'.'),true);eq(ns.CollectMatches({name='AB'},'.'),false)end)
test('collection filter finds source case insensitively',function()assert(ns.CollectMatches({name='Mount',source={text='Forest'}},'forest'))end)
test('collection route keeps caller list intact and selects nearest first',function()local a,b={x=9,y=9},{x=1,y=1};local d={a,b};local r=ns.CollectRoute(d,{x=0,y=0});eq(r[1],b);eq(d[1],a);eq(#d,2)end)
test('wipe tracker records each unit only once',function()local d={start=100};local units={'player','party1'};eq(ns.WipeNoteDeaths(d,105,units,function()return true end),2);eq(ns.WipeNoteDeaths(d,110,units,function()return true end),0);eq(d.deaths[1].at,5)end)
test('wipe cluster includes ten-second boundary and finds largest cluster',function()local n,t=ns.WipeCluster({{at=0},{at=30},{at=35},{at=40},{at=41}});eq(n,3);eq(t,30)end)
test('wipe review empty cluster is not a death observation',function()local n,t=ns.WipeCluster({});eq(n,0);eq(t,nil)end)
-- Rested XP (10).
ns=nsnew();loadmod(ns,'AddonLoader');loadmod(ns,'RestedRecords');loadmod(ns,'Planner14_5Rested','FantasyGlassUI_Planner')
test('rested forecast eight hours in inn grants five percent',function()near(ns.PlannerRestedForecast(0,1000,28800,true),50)end)
test('rested forecast outside inn earns quarter rate',function()near(ns.PlannerRestedForecast(0,1000,28800,false),12.5)end)
test('rested forecast caps at one and half levels',function()near(ns.PlannerRestedForecast(1490,1000,28800,true),1500)end)
test('rested forecast clamps negative elapsed time',function()eq(ns.PlannerRestedForecast(30,1000,-10,true),30)end)
test('rested forecast cannot return negative pool',function()eq(ns.PlannerRestedForecast(-50,1000,0,true),0)end)
test('rested full time matches forecast inverse',function()local t=ns.PlannerRestedFullIn(1000,1000,true);near(t,288000);near(ns.PlannerRestedForecast(1000,1000,t,true),1500)end)
test('rested full time at cap is zero and unknown max returns nil',function()eq(ns.PlannerRestedFullIn(1500,1000,true),0);eq(ns.PlannerRestedFullIn(10,0,true),nil)end)
test('rested saved share does not accrue from future logout',function()near(ns.PlannerRestedShareOf({share=.4,t=101,resting=true},100),.4)end)
test('rested span formats singular hour and plural days',function()eq(ns.PlannerRestSpan(3600),'1 hour');eq(ns.PlannerRestSpan(172800),'2 days')end)
test('rested advice suppressed when already full',function()eq(ns.PlannerRestedLine(1500,1000,true,28800),nil);assert(ns.PlannerRestedLine(0,1000,false,28800):find('5%%'))end)
-- Planner (12).
ns=nsnew();loadmod(ns,'Planner14_5Chain','FantasyGlassUI_Planner');loadmod(ns,'Planner14_5Craft','FantasyGlassUI_Planner');loadmod(ns,'Planner14_5Danger','FantasyGlassUI_Planner')
local function chain(recs,id)return ns.PlannerChainOf(recs[id],function(i)return recs[i]end)end
test('quest chain counts predecessors and successors',function()local r={{id=1,nextQuest=2,name='First'},{id=2,pre={1},nextQuest=3,name='Middle'},{id=3,pre={2},name='Last'}};local c=chain(r,2);eq(c.at,2);eq(c.of,3);eq(c.last,'Last')end)
test('quest chain cycle cannot count same quest twice',function()local r={{id=1,nextQuest=2,pre={2}},{id=2,nextQuest=1,pre={1}}};eq(chain(r,1).of,2)end)
test('quest chain unknown prerequisites return no invented chain',function()eq(chain({{id=1,pre={9},nextQuest=8}},1),nil)end)
test('quest chain honors negative prerequisite id representation',function()local r={{id=1,nextQuest=2},{id=2,pre={-1}}};eq(chain(r,2).at,2)end)
test('craftability limited by scarcest reagent',function()eq(ns.PlannerCraftable({{1,2},{2,3}},function(i)return i==1 and 10 or 7 end),2)end)
test('craftability unavailable reagent means zero',function()eq(ns.PlannerCraftable({{1,2}},function()return nil end),0)end)
test('craftability rejects malformed or nonpositive requirement',function()eq(ns.PlannerCraftable({{1,0}},function()return 10 end),0);eq(ns.PlannerCraftable({{1,math.huge}},function()return 10 end),0)end)
test('craftability rejects overflowing aggregated requirement',function()eq(ns.PlannerCraftable({{1,1e308},{1,1e308}},function()return 10 end),0)end)
test('danger learned sanctuary overrides static map warnings',function()local map=next(ns.PLANNER_CONTESTED_MAPS);ns.root.plannerZonePvP={[map]='sanctuary'};eq(ns.PlannerZoneDanger(map,'Alliance'),nil)end)
test('danger learned hostile zone applies regardless of static map',function()ns.root.plannerZonePvP={[99999]='hostile'};eq(ns.PlannerZoneDanger(99999,'Alliance'),'hostile')end)
test('danger marks elite non-dungeon and high-level kill objectives',function()local d=ns.PlannerStepDanger({kind='do'},{elite=true,objectives={{kind='kill',mobLevel=15},{kind='kill',mobLevel=12}}},{level=10});eq(d.elite,true);eq(d.above,5)end)
test('danger excludes dungeon elite warning and non-kill objective',function()eq(ns.PlannerStepDanger({kind='do'},{elite=true,dungeon=true,objectives={{kind='collect',mobLevel=20}}},{level=10}),nil)end)
-- Shared restricted readers, recovery and tracking (12).
ns=nsnew();frames={};loadmod(ns,'ClientValues');loadmod(ns,'CallbackGuards');loadmod(ns,'SafetyNet');loadmod(ns,'TaintLedger')
test('safe reader does not call forbidden frame methods',function()local calls=0;local f={IsForbidden=function()return true end,GetWidth=function()calls=calls+1;return 10 end};eq(ns.SafeWidth(f),nil);eq(calls,0)end)
test('safe point rejects hidden offset and accepts ordinary zero defaults',function()local f={GetPoint=function()return 'TOP',nil,'TOP',secret,0 end};eq(ns.SafePoint(f),nil);f.GetPoint=function()return 'TOP',nil,'TOP' end;local p,_,_,x,y=ns.SafePoint(f);eq(p,'TOP');eq(x,0);eq(y,0)end)
test('safe size rejects error in either dimension',function()local f={GetWidth=function()return 20 end,GetHeight=function()error('unavailable')end};eq(ns.SafeSize(f),nil)end)
test('safe color accepts default alpha but rejects hidden RGB',function()local f={GetVertexColor=function()return .1,.2,.3 end};local r,g,b,a=ns.SafeColor(f);near(r,.1);near(g,.2);near(b,.3);eq(a,1);f.GetVertexColor=function()return .1,secret,.3 end;eq(ns.SafeColor(f),nil)end)
test('safe chat filter bypasses encounter and resets after encounter end',function()local n=0;local f=ns.SafeChatFilter('x',function()n=n+1;return true end);frames[1]:OnEvent('ENCOUNTER_START');eq(f(nil,'CHAT_MSG_SAY','hi'),false);eq(n,0);frames[1]:OnEvent('ENCOUNTER_END');eq(f(nil,'CHAT_MSG_SAY','hi'),true);eq(n,1)end)
test('safe chat filter catches callback errors without dropping line',function()local f=ns.SafeChatFilter('throws',function()error('fixture')end);eq(f(nil,'CHAT_MSG_SAY','hi'),false);eq(ns.chatFilterErrors.throws,1)end)
test('safe chat filter does not inspect hidden trailing argument',function()local n=0;local f=ns.SafeChatFilter('secret',function()n=n+1 end);eq(f(nil,'CHAT_MSG_SAY','hi',nil,secret),false);eq(n,0)end)
test('messaging lock defaults closed when API absent or errors',function()C_ChatInfo=nil;eq(ns:MessagingLocked(),true);C_ChatInfo={InChatMessagingLockdown=function()error('fixture')end};eq(ns:MessagingLocked(),true);C_ChatInfo.InChatMessagingLockdown=function()return false end;eq(ns:MessagingLocked(),false)end)
test('feature error groups retain source line and normalize numeric message',function()eq(ns.ErrorGroupKey('path/Test.lua:23: got 12'),ns.ErrorGroupKey('Test.lua:23: got 99'));assert(ns.ErrorGroupKey('Test.lua:24: got 12')~=ns.ErrorGroupKey('Test.lua:23: got 12'))end)
test('feature error grouping bounds distinct groups but preserves total',function()local base=ns.errorGroups.total;for i=1,105 do ns.NoteErrorGroup('fixture','Test.lua:'..i..': bad','owner')end;eq(#ns.errorGroups.list,100);eq(ns.errorGroups.total-base,105)end)
test('callback failure isolation stops owner only and revive resets wrappers',function()local n,m=0,0;ns.startingModule='A';local a=ns:Guard('a',function()n=n+1;error('a')end);ns.startingModule='B';local b=ns:Guard('b',function()m=m+1 end);ns.startingModule=nil;for i=1,5 do a();b()end;eq(n,3);eq(m,5);assert(ns:ReviveFeature('A'));a();eq(n,4);eq(ns.featureErrors.A,1)end)
test('taint ledger records unique writes and combat counts without duplicate insert',function()local t={};combat=true;assert(ns.GameInsert(t,'Fixture','FantasyGlassUITest','test'));eq(ns.GameInsert(t,'Fixture','FantasyGlassUITest','test'),false);ns.GameSet(t,'Fixture','other',1,'test');ns.GameSet(t,'Fixture','other',2,'test');combat=false;eq(#ns.gameWrites.list,2);eq(ns.gameWrites.byKey['Fixture|other'].combat,2);eq(t.other,2)end)
-- Accessibility and lifecycle (12). Use actual theme luminance implementation.
ns=nsnew();loadmod(ns,'ThemeLooks');loadmod(ns,'AccessMore145')
test('access contrast black-white is 21 to one',function()near(ns.ContrastRatio(0,0,0,1,1,1),21)end)
test('access contrast rejects hidden secondary RGB channels',function()eq(ns.ContrastRatio(0,0,0,1,secret,1),nil)end)
test('access contrast rejects nonfinite channels',function()eq(ns.WcagLuminance(math.huge,0,0),nil);eq(ns.WcagLuminance(0,0/0,0),nil)end)
test('access fill preserves already readable text',function()eq(ns.FillWordsPick(0,0,0,1,1,1,true),'plain')end)
test('access fill chooses dark text on pale bar',function()eq(ns.FillWordsPick(1,1,1,1,1,1,true),'dark')end)
test('access fill chooses white text on dark bar',function()eq(ns.FillWordsPick(0,0,0,0,0,0,true),'white')end)
test('access fill uses halo when text can cross both backgrounds',function()eq(ns.FillWordsPick(1,1,1,1,1,1,false),'halo')end)
test('access hit padding disabled does not alter click bounds',function()local x,y=ns.HitPad(10,10,false);eq(x,0);eq(y,0)end)
test('access hit padding bounded to six pixels',function()local x,y=ns.HitPad(1,24,true);eq(x,6);eq(y,2)end)
test('access preset roundtrip restores explicit and default values',function()ns.defaults={reduceMotion=true};local d={bubbleMotion=true};eq(ns.PresetToggle(d,'calm'),'on');eq(d.bubbleMotion,false);assert(ns.PresetOn(d,'calm'));eq(ns.PresetToggle(d,'calm'),'off');eq(d.bubbleMotion,true);eq(ns.PresetOn(d,'calm'),false);eq(d.reduceMotion,nil)end)
test('access voices ignore hidden identifiers and fallback to readable id',function()C_VoiceChat={GetTtsVoices=function()return {{voiceID=secret,name='hidden'},{voiceID=5,name=secret},{voiceID=2,name='Other'}}end};local l=ns.TtsVoices();eq(#l,2);eq(l[1].name,'5');eq(ns.PickVoice(l,'Other').id,2)end)
test('access voice selection falls back when saved voice no longer exists',function()local l={{id=4,name='A'},{id=9,name='B'}};eq(ns.PickVoice(l,'missing').id,4);eq(ns.PickVoice({},'missing'),nil)end)
assert(total==100,'Unexpected number of named tests: '..total)
print(total..' testing excellence tests passed')
