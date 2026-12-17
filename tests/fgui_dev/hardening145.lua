-- Actual source functions under mocked clients; no claim of live taint or UI validation.
local n = 0
local function test(name, fn) fn(); n=n+1; print('PASS 14.5: '..name) end
local function read(path) local f=assert(io.open(path));local s=f:read('*a');f:close();return s end
local compile=loadstring or load
local function extract(file,start,stop,ns,prefix)
 local s=read('FantasyGlassUI/'..file..'.lua');local a=assert(s:find(start,1,true));local b=assert(s:find(stop,a+1,true))-1
 assert(compile('local ns=...\n'..(prefix or '')..'\n'..s:sub(a,b)))(ns)
end
local function module(file, ns) assert(loadfile('FantasyGlassUI/'..file..'.lua'))('FantasyGlassUI',ns) end
format=string.format
local frames={}
function CreateFrame() local f={events={}};function f:RegisterEvent(e) self.events[e]=true end;function f:SetScript(_,v) self.callback=v end;function f:UnregisterAllEvents() self.events={} end;frames[#frames+1]=f;return f end
local clock,combat=100,false
function GetTime() return clock end
function time() return 200000 end
function InCombatLockdown() return combat end
local hidden='secret-fixture'
function issecretvalue(v) return v==hidden end
local ns={db={},root={},errors={},IsSecret=function(_,v)return v==hidden end, Tr=function(_,s)return s end, Print=function()end, PrintRaw=function()end, Guard=function(_,_,f)return f end, NewModule=function()end, OnTheme=function()end, After=function()end, Every=function()return function()end end}
extract('Core','ns.DISPEL_LETTER =','-- Reading buffs',ns)
for kind,letter in pairs({Magic='M',Curse='C',Poison='P',Disease='D'}) do test('shared dispel '..kind,function() assert(ns:DispelLetter(kind)==letter)end)end
test('unknown and hidden dispels use neutral result',function()assert(ns:DispelLetter(hidden)=='' and ns:DispelLetter('unknown')=='')end)
extract('Profiles','function ns.ScreenKey','local function Describe',ns)
function GetPhysicalScreenSize()return 1920,1080 end
test('implicit screen size is discovered',function()assert(ns.ScreenKey()=='1920x1080')end)
test('explicit fractional screen dimensions round consistently',function()assert(ns.ScreenKey(1919.6,1079.8)=='1920x1080')end)
test('invalid and restricted screen dimensions are rejected',function()assert(not ns.ScreenKey(0,1080) and not ns.ScreenKey(1920,-1) and not ns.ScreenKey(hidden,1080) and not ns.ScreenKey(math.huge,1080))end)
test('implicit unreadable screen has stable fallback',function() local old=GetPhysicalScreenSize;GetPhysicalScreenSize=function()return hidden,0 end;assert(ns.ScreenKey()=='screen');GetPhysicalScreenSize=old end)
-- Load the entire shared value-reader module with a mock frame.
module('ClientValues',ns)
test('safe point rejects restricted relative point and offsets',function()local f={GetPoint=function()return 'TOP',{},hidden,0,0 end};assert(ns.SafePoint(f)==nil);f.GetPoint=function()return 'TOP',{},'TOP',hidden,0 end;assert(ns.SafePoint(f)==nil)end)
test('safe point keeps ordinary absent offsets',function()local f={GetPoint=function()return 'TOP',nil,nil,nil,nil end};local p,_,_,x,y=ns.SafePoint(f);assert(p=='TOP' and x==0 and y==0)end)
test('safe reader does not call a forbidden frame',function()ns.Usable=function()return false end;local called=false;assert(not ns.SafeNumber({GetValue=function()called=true;return 3 end},'GetValue'));assert(not called);ns.Usable=nil end)
-- Actual speech functions and event handler, not the custom-alert setup.
local spoken,stops={},0
C_VoiceChat={GetTtsVoices=function()return {{voiceID=0}}end,SpeakText=function(_,s)spoken[#spoken+1]=s end,StopSpeakingText=function()stops=stops+1 end}
ns.db.speakAlerts=true
local s=read('FantasyGlassUI/Alerts.lua');assert(compile(s:sub(1,assert(s:find('-- Custom alerts ---',1,true))-1)))('FantasyGlassUI',ns)
local ev=frames[#frames];local function fire(e,who)ev.callback(ev,e,'private',who)end
test('Streamer mode blocks both whisper event variants',function()ns.db.streamerMode=true;fire('CHAT_MSG_WHISPER','Alice-Realm');fire('CHAT_MSG_BN_WHISPER','Bob');assert(#spoken==0)end)
test('direct whisper speech request blocked as well',function()assert(not ns:SpeakEvent('whisper','Alice') and #spoken==0)end)
test('ready alerts remain available while streaming',function()fire('READY_CHECK');assert(spoken[#spoken]=='Ready check')end)
test('normal whispered sender speech still works',function()ns.db.streamerMode=false;fire('CHAT_MSG_WHISPER','Alice-Realm');assert(spoken[#spoken]=='Whisper from Alice')end)
test('private speech transition scrubs cached text and stops pending playback',function()ns.db.streamerMode=true;ns:ClearPrivateSpeech();assert(not ns.speakLast and stops==1);ns:ClearPrivateSpeech();assert(stops==1)end)
test('restricted text never reaches speech engine',function()local count=#spoken;assert(not ns:Speak(hidden) and #spoken==count)end)
-- Recovery wrappers: actual module definitions plus the relevant SafetyNet section.
module('CallbackGuards',ns)
ns.startingModule='fixture'
local ss=read('FantasyGlassUI/SafetyNet.lua');assert(compile(ss:sub(1,assert(ss:find('-- /fgui revive [feature]',1,true))-1)))('FantasyGlassUI',ns)
extract('SafetyNet','function ns:ReviveFeature(key)','function ns.StoppedFeatures()',ns)
local calls=0;local f=ns:Safe('safe',function()calls=calls+1;if calls==1 or calls==3 then error('fixture')end end);local g=ns:Guard('guard',function()error('fixture')end)
test('Safe remains stopped until explicit owner revival',function()f();f();assert(calls==1);g();g();assert(ns.featureStopped.fixture)end)
test('explicit revival re-enables stopped Safe callback',function()assert(ns:ReviveFeature('fixture'));f();assert(calls==2 and not ns.featureStopped.fixture)end)
test('revived callback can fail and be isolated again',function()f();f();assert(calls==3);g();g();assert(ns.featureStopped.fixture)end)
test('unrelated owner cannot revive a different feature',function()assert(not ns:ReviveFeature('other') and ns.featureStopped.fixture)end)
-- Actual managed data and automatic compaction, not a substitute datastore.
ns.startingModule=nil;ns.root={};ns.db={autoCompact=true};ns.CharKey=function()return 'A' end
module('NextRuntime',ns);module('IntegrationData',ns);module('PerfMore145',ns)
local D=ns.integrationData
local function populate(id,cap)ns.db.autoCompact=false;assert(D.setRetention('characters',cap));for day=1,cap do assert(D.append('characters',id,{day=day,at=day*86400,gold=day*10},true))end;ns.db.autoCompact=true end
local function add(id,day) return D.append('characters',id,{day=day,at=day*86400,gold=day*10},true) end
test('automatic compaction timestamp is per character',function()populate('A',10);populate('B',10);assert(ns:AutoCompact(200000,'A'));assert(ns:AutoCompact(200001,'B'));assert(ns.root.autoCompactByCharacter.A==200000 and ns.root.autoCompactByCharacter.B==200001);assert(#D.history('characters','A')==3 and #D.history('characters','B')==3)end)
test('compaction only marks success, not insufficient history',function()assert(not ns:AutoCompact(200000,'C'));assert(not ns.root.autoCompactByCharacter.C)end)
test('full history is summarized before append even during timestamp cooldown',function()populate('C',10);ns.root.autoCompactByCharacter.C=200000;assert(add('C',11));assert(#D.history('characters','C')==4 and D.weekly('C')[0].samples==6)end)
test('combat blocks compaction and preserves existing history',function()populate('D',10);combat=true;assert(not add('D',11));combat=false;assert(#D.history('characters','D')==10 and not ns.root.autoCompactByCharacter.D)end)
test('malformed history remains unchanged on compaction failure',function()populate('E',10);local a=D.get('characters','E');a[1].futureField=17;assert(not add('E',11));assert(#a==10 and a[1].futureField==17 and not ns.root.autoCompactByCharacter.E)end)
test('same-day replacement does not compact at ordinary cap',function()populate('F',10);assert(add('F',10));assert(#D.history('characters','F')==10 and not ns.root.autoCompactByCharacter.F)end)
test('retention one refuses destructive auto-compaction',function()populate('G',1);assert(not add('G',2));assert(#D.history('characters','G')==1)end)
test('character forget removes the per-character timestamp',function()D.forgetCharacter('A');assert(not ns.root.autoCompactByCharacter.A)end)
-- Existing contrast math is reused and validated at the external boundary.
extract('ThemeLooks','local function Lum(c)','------------------------------------------------------------------------------------------------------------',ns)
extract('AccessMore145','ns.FILL_CONTRAST =','local function SetFillColor',ns,'local Secret=function(v)return ns:IsSecret(v)end')
test('contrast endpoints',function()assert(math.abs(ns.ContrastRatio(0,0,0,1,1,1)-21)<0.000001)end)
test('contrast rejects nonfinite or secret RGB',function()assert(not ns.WcagLuminance(0/0,0,0) and not ns.WcagLuminance(0,math.huge,0) and not ns.WcagLuminance(0,0,hidden))end)
test('contrast delegates to shared luminance',function()for i=0,10 do local v=i/10;assert(ns.WcagLuminance(v,.4,.8)==ns.ThemeLuminance({v,.4,.8}))end end)
-- Actual economic calculations, no protected calls are made.
extract('Economy','function ns.AuctionUsual(e)','-- Let go of items',ns)
extract('Economy','function ns.DaysBetween(a, b)','ns:NewModule("auctionMemory"',ns)
ns.Today=function()return 20261203 end;ns.Coins=function(_,x)return tostring(x)end
module('AuctionPost',ns)
test('invalid history prices excluded from median',function()local p,k=ns.AuctionUsual({hist={0,-1,math.huge,0/0,10,20,30,hidden}});assert(p==20 and k==3)end)
test('invalid auction price rejected',function()assert(not ns.GoldPostPlan({entry={price=-2,day=20261203},have=1}))end)
test('future-listed volume not treated as fresh',function()local p=assert(ns.GoldPostPlan({entry={price=500,day=20261203,listed=2,listedDay=20261204},have=10}));assert(p.listed==nil and p.quantity==10 and p.price==499)end)
test('valid auction plan respects small market quantity',function()local p=assert(ns.GoldPostPlan({entry={price=500,day=20261203,listed=2,listedDay=20261203},have=10}));assert(p.quantity==2 and p.keep==8 and p.hours==48)end)
test('negative external price rejected',function()assert(not ns.GoldPostPlan({other={price=-1},have=1}))end)
-- (15.6) The ledger is in the optional Analytics pack: it runs after the core, finding the core's namespace as the global.
FantasyGlassUI=ns;assert(loadfile('FantasyGlassUI_Analytics/EconomyLedger.lua'))('FantasyGlassUI_Analytics',{})
test('ledger refuses malformed existing day and category',function()local d={[20261203]='legacy'};assert(not ns.LedgerAdd(d,20261203,'Loot',10) and d[20261203]=='legacy');d[20261203]={Loot='legacy'};assert(not ns.LedgerAdd(d,20261203,'Loot',10) and d[20261203].Loot=='legacy')end)
test('ledger records income and spending separately',function()local d={};assert(ns.LedgerAdd(d,20261203,'Loot',100));assert(ns.LedgerAdd(d,20261203,'Loot',-30));local rows,e,s=ns.LedgerTotals(d,20261203,7);assert(rows[1].e==100 and rows[1].s==30)end)
test('ledger rejects non-finite dates',function()assert(not ns.LedgerAdd({},0/0,'Loot',1) and not ns.LedgerAdd({},math.huge,'Loot',1))end)
module('MailboxSorted',ns)
test('mail summary tolerates malformed rows and excludes COD from take count',function()local s=ns.MailSummary({false,{money=25,hasItem=true,cod=0,daysLeft=1},{cod=10,hasItem=true,daysLeft=4}},{});assert(s.money==25 and s.cod==10 and s.take==1 and s.soon==1)end)
-- Load actual load-on-demand planner and gold modules with their hook registries stubbed.
extract('PlannerRecorders','function ns.PlannerReadNumber','-- Which of the choices',ns)
FantasyGlassUI=ns;ns.PlannerHook=function()end;ns.GuideRegisterLine=function()end;ns.GuideRegisterAction=function()end;ns.GoldRegister=function()end;ns.FolderFileDone=function()end
for _,name in ipairs({'Planner14_5Craft','Planner14_5Chain','Planner14_5Danger'}) do assert(loadfile('FantasyGlassUI_Planner/'..name..'.lua'))() end
test('repeated ingredient rows are aggregated',function()assert(ns.PlannerCraftable({{7,2},{7,3}},function()return 10 end)==2)end)
test('invalid or unreadable material count fails closed',function()assert(ns.PlannerCraftable({{7,2}},function()return hidden end)==0 and ns.PlannerCraftable({{7,2}},function()return -5 end)==0)end)
test('chain cycle is bounded',function()local rows={{id=1,name='a',nextQuest=2},{id=2,name='b',nextQuest=1}};local c=ns.PlannerChainOf(rows[1],function(i)return rows[i]end);assert(c.of==2 and c.last=='b')end)
test('malformed quest chain records do not index nil',function()assert(not ns.PlannerChainOf({},function()return nil end));assert(not ns.PlannerChainOf({id=1,nextQuest=2},function()return {} end))end)
test('danger planner skips malformed objectives',function()local d=ns.PlannerStepDanger({kind='do'},{elite=true,objectives={false,{kind='kill',mobLevel=15}}},{level=10});assert(d.elite and d.above==5)end)
test('learned safe zone supersedes static contested map',function()ns.root.plannerZonePvP={[1416]='friendly'};assert(not ns.PlannerZoneDanger(1416,'Alliance'));ns.root.plannerZonePvP=nil;assert(ns.PlannerZoneDanger(1416,'Alliance')=='contested')end)
assert(loadfile('FantasyGlassUI_Gold/GoldCraftQueue.lua'))()
test('new craft queue row is bounded and duplicate adds stay bounded',function()local q={};assert(ns.GoldQueueAdd(q,1,10000,{}));assert(q[1].n==999);assert(ns.GoldQueueAdd(q,1,10,{}));assert(q[1].n==999 and #q==1)end)
test('invalid queue removal cannot increase quantity',function()local q={{recipe=1,n=3}};assert(not ns.GoldQueueTake(q,1,-2) and q[1].n==3);assert(ns.GoldQueueTake(q,1,2) and q[1].n==1)end)
test('queue plans count repeated reagents and exclude invalid costs',function()local q={{recipe=1,n=2,reagents={{id=5,need=3},{id=5,need=2},{id=8,need=1}}}};local p=ns.GoldQueuePlan(q,{},function()return 1,0 end,function()return {price=-1}end,20261203);assert(p.mats[1].need==10 and p.mats[1].buy==9 and p.cost==0 and p.unpriced==2)end)
-- Exercise the actual private copy-window cleanup, with mock edit controls.
local contents,closed,focus='private text',false,true
local win={sourceTitle='Said nearby',box={SetText=function(_,v)contents=v end,ClearFocus=function()focus=false end},Hide=function()closed=true end}
extract('Skin','function ns.ClearHeardCopy()','-- Smooth bars',ns,'local textWin=ns.fixtureTextWindow')
-- Reload the excerpt with the captured test window in scope.
ns.fixtureTextWindow=win
extract('Skin','function ns.ClearHeardCopy()','-- Smooth bars',ns,'local textWin=ns.fixtureTextWindow')
test('Streamer copy cleanup clears content and focus',function()ns.ClearHeardCopy();assert(contents=='' and closed and not focus and not win.sourceTitle)end)
test('unrelated copy windows remain unchanged',function()win.sourceTitle='Support report';contents='report';closed=false;ns.ClearHeardCopy();assert(contents=='report' and not closed)end)
-- Mock a player-confirmed sale plan; no game APIs are used.
extract('EconomyMore','function ns.SellPlanSell(p)','-- The plan',ns,'local plan; local Secret=function(v)return ns:IsSecret(v)end; local Num=function(v)if type(v)=="number" then return v end end; local MerchantOpen=function()return ns.fixtureMerchant end')
ns.fixtureMerchant=true;ns.db.sellProtect=true
local callsSale=0; local countSale=2;local listSale;local gearSale=false;local protectSale=false;local failSale=false
ns.BagItem=function()return 'item:1',countSale end;ns.ItemListState=function()return listSale end;ns.InGearSet=function()return gearSale end;ns.SellProtectFor=function()return protectSale end
ns.UseBagItem=function()if failSale then error('fixture')end;callsSale=callsSale+1 end
local row={bag=0,slot=1,link='item:1',count=2,value=50,state='sell'};local plan={rows={row},picked={[row]=true}}
test('sale plan refuses stale quantity',function()countSale=3;assert(ns.SellPlanSell(plan)==0 and callsSale==0);countSale=2 end)
test('sale plan rechecks current keep and equipment rules',function()listSale='keep';assert(ns.SellPlanSell(plan)==0);listSale=nil;gearSale=true;assert(ns.SellPlanSell(plan)==0);gearSale=false;protectSale='quest';assert(ns.SellPlanSell(plan)==0 and callsSale==0);protectSale=false end)
test('sale plan refuses combat and closed merchant',function()combat=true;assert(ns.SellPlanSell(plan)==0);combat=false;ns.fixtureMerchant=false;assert(ns.SellPlanSell(plan)==0 and callsSale==0);ns.fixtureMerchant=true end)
test('sale plan does not count rejected API calls',function()failSale=true;assert(ns.SellPlanSell(plan)==0 and callsSale==0);failSale=false;local n,value=ns.SellPlanSell(plan);assert(n==1 and value==50 and callsSale==1)end)
print(n..' hardening145 tests passed')
