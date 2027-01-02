-- Behavioral fixtures: real modules, mock only client interfaces and startup registrations.
local total=0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b)) end
local function test(name,fn) local ok,e=pcall(fn);assert(ok,name..': '..tostring(e));total=total+1;print('PASS checklist: '..name) end
local function noop() end
local frames,mode,combat={},nil,false
local hidden={}
function issecretvalue(v)return v==hidden end
function InCombatLockdown()if mode=='lockthrow' then error('locked') end;if mode=='lockhidden' then return hidden end;return combat end
function CreateFrame()
 if mode=='create' then error('create') end
 local f={scripts={},events={}}
 function f:SetScript(k,v) if mode=='script' and v then error('script') end;self.scripts[k]=v end
 function f:RegisterEvent(e) if mode=='register' then error('register') elseif mode=='reject' then return false end;self.events[e]=true end
 function f:UnregisterEvent(e)self.events[e]=nil end
 function f:UnregisterAllEvents()self.events={}end
 function f:Hide()self.visible=false end
 function f:Show()self.visible=true end
 function f:IsShown()return self.visible==true end
 frames[#frames+1]=f;return f
end
format=string.format;time=function()return 86400 end;GetTime=function()return 1 end
local function nsnew()
 return {root={},db={},api={},errors={},MEDIA='',NewModule=noop,OnTheme=noop,OnFrameStyle=noop,OnAurasBack=noop,OnPreview=noop,After=noop,Every=noop,Guard=function(_,_,f)return f end,PrintRaw=noop,Print=noop,Tr=function(_,s)return s end,Trim=function(s)return (s:gsub('^%s+',''):gsub('%s+$',''))end}
end
local function loadmod(ns,n) _G.FantasyGlassUI=ns ns.FolderFileDone=ns.FolderFileDone or function()end assert(loadfile('FantasyGlassUI/'..n..'.lua'))('FantasyGlassUI',ns)end   -- (17.0: an extras folder file reads the global)
local ns=nsnew();loadmod(ns,'ClientValues');loadmod(ns,'API')
local w={CreateTexture=noop,GetRegions=noop,IsForbidden=function()return false end}
local calls=0;ns.StarcutWindow=function()calls=calls+1 end
local function request()return ns.api.StarcutSkinWindow(w)end
local function flush()local f=frames[#frames];f.scripts.OnEvent(f,'PLAYER_REGEN_ENABLED')end
combat=true
for _,fault in ipairs({'create','script','register','reject'}) do
 test('deferred Starcut rejects '..fault..' failure without enqueue',function()mode=fault;eq(request(),false);eq(ns.apiStarcutWaiting(),0);eq(calls,0);mode=nil end)
end
test('repeated listener errors reuse allocated candidate',function()local n=#frames;mode='register';for _=1,10 do eq(request(),false) end;eq(#frames,n);mode=nil end)
test('listener retries and applies only accepted requests',function()assert(request());eq(ns.apiStarcutWaiting(),1);flush();eq(calls,0);combat=false;flush();eq(calls,1);eq(ns.apiStarcutWaiting(),0);flush();eq(calls,1)end)
test('uncertain lockdown defers rather than mutating',function()mode='lockthrow';assert(request());mode='lockhidden';flush();eq(calls,1);mode=nil;flush();eq(calls,2)end)
test('forbidden query error refuses request',function()w.IsForbidden=function()error('forbidden')end;eq(request(),false);w.IsForbidden=function()return false end end)
test('unreadable forbidden result refuses request',function()w.IsForbidden=function()return hidden end;eq(request(),false);w.IsForbidden=function()return false end end)
-- Run the legacy timer service with the actual mailbox initializer, using inert frames.
ns=nsnew();loadmod(ns,'ClientValues');loadmod(ns,'CallbackGuards');loadmod(ns,'SharedTimers')
ns.NewModule=function(_,key,fn)fn()end;ns.loaded={};MailFrame={IsShown=function(self)return self.visible end,visible=false};InboxFrame=MailFrame
loadmod(ns,'MailboxSorted');local mailEv=frames[#frames]
local function mail(e)mailEv.scripts.OnEvent(mailEv,e)end
test('closed mail registers no recurring timer',function()eq(ns.LegacyTimerCount(),0)end)
test('mail open and duplicate updates register exactly one timer',function()MailFrame.visible=true;mail('MAIL_SHOW');mail('MAIL_INBOX_UPDATE');eq(ns.LegacyTimerCount(),1)end)
test('mail close removes recurring timer',function()MailFrame.visible=false;mail('MAIL_CLOSED');eq(ns.LegacyTimerCount(),0)end)
test('mail reopen restores timer once',function()MailFrame.visible=true;mail('MAIL_SHOW');eq(ns.LegacyTimerCount(),1);MailFrame.visible=false;mail('MAIL_CLOSED');eq(ns.LegacyTimerCount(),0)end)
test('late inbox and combat events cannot restart closed mail polling',function()mail('MAIL_INBOX_UPDATE');mail('PLAYER_REGEN_ENABLED');eq(ns.LegacyTimerCount(),0)end)
-- Actual settings and geometry from the bar/raid/nameplate modules.
ns=nsnew();loadmod(ns,'ClientValues')
test('layout rejects hidden nonfinite and malformed saved values',function()for _,v in ipairs({hidden,math.huge,-math.huge,0/0,'bad',{},false})do eq(ns.LayoutNumber(v,1,10,5,true),5)end end)
test('layout retains numeric strings and clamps',function()eq(ns.LayoutNumber('12',1,10,5,true),10);eq(ns.LayoutNumber('3.7',1,10,5,true),4);eq(ns.LayoutNumber(0,1,10,5),1)end)
loadmod(ns,'BarEngine')
test('bar grid settings clamp rows to button count',function()local s=ns.EngineSettings({buttons=3,rows=12,size=100,padding=-4});eq(s.buttons,3);eq(s.rows,3);eq(s.size,72);eq(s.padding,0)end)
test('bar settings default malformed values',function()local s=ns.EngineSettings({buttons=0/0,rows=hidden,size=math.huge,padding='bad'});eq(s.buttons,12);eq(s.rows,1);eq(s.size,38);eq(s.padding,4)end)
test('bar horizontal and vertical grids fit each slot',function()for _,v in ipairs({0,1})do for n=1,12 do for r=1,n do local s=ns.EngineSettings({buttons=n,rows=r,vertical=v});for i=1,n do local x,y,w,h=ns.EngineGrid(s,i);assert(x>=0 and y<=0 and x+s.size<=w and -y+s.size<=h)end end end end end)
loadmod(ns,'RaidFrames')
test('raid column count is integral and finite',function()ns.db.raidDesign={perColumn=2.7,gap=0/0};local d=ns.RaidDesign();eq(d.perColumn,3);eq(d.gap,4);local g=ns.RaidGrid(d);eq(g.maxColumns,14);eq(g.unitsPerColumn,3)end)
test('raid direction switches header anchors',function()ns.db.raidDesign={horizontal=true,perColumn=5,gap=6};local g=ns.RaidGrid(ns.RaidDesign());eq(g.point,'LEFT');eq(g.xOffset,6);eq(g.maxColumns,8)end)
loadmod(ns,'Nameplates')
test('nameplate malformed size/count uses defaults',function()ns.db.plateDesign={auraMax=3.7,nameSize=0/0,auraSize=math.huge};local d=ns.PlateDesign();eq(d.auraMax,4);eq(d.nameSize,10);eq(d.auraSize,18)end)
test('nameplate tray positions maintain clearance',function()local a,b,c=ns.PlateTray(true,true);assert(a<b and b<c);eq(c,46)end)
loadmod(ns,'BagWindow');local bagEv=frames[#frames]
test('bag handover tracks overlapping merchant and bank lifecycle',function()local function e(x)bagEv.scripts.OnEvent(bagEv,x)end;eq(ns.BagHandOver(),false);e('MERCHANT_SHOW');e('BANKFRAME_OPENED');e('MERCHANT_CLOSED');eq(ns.BagHandOver(),true);e('BANKFRAME_CLOSED');eq(ns.BagHandOver(),false)end)
test('bank list supports new and legacy layouts',function()Enum={BagIndex={CharacterBankTab_1=20,CharacterBankTab_2=21}};eq(table.concat(ns.BankBagList(),','),'20,21');Enum={BagIndex={Bank=-1,BankBag_1=5,BankBag_2=6}};eq(table.concat(ns.BankBagList(),','),'-1,5,6');Enum=nil;eq(#ns.BankBagList(),9)end)
loadmod(ns,'GuideCodec')
test('guide cleans markup and rejects unsafe picture schemes',function()eq(ns.GuideCleanText('|cffffffffhello|r'), 'hello');eq(ns.GuideCleanLink('file:///test.png'),nil);eq(ns.GuideCleanLink('https://example.com/a.png'),'https://example.com/a.png')end)
test('guide coordinates outside map bounds rejected',function()local r,why=ns.GuideParseLine('accept 12 | A quest @ 1:101,10');eq(r,nil);assert(why)end)
loadmod(ns,'RunLog')
test('run ledger tracks first kill and duration after wipe',function()local r=ns.RunNew('Place',1,100,'Me',1,20);ns.RunPull(r,'Boss',110);ns.RunEncounter(r,'Boss',false,120);ns.RunPull(r,'Boss',130);ns.RunEncounter(r,'Boss',true,145);eq(r.wipes.Boss,1);eq(r.fights.Boss,15);eq(ns.RunLength(r),45);eq(ns.RunKills(r),1);local log={};assert(ns.RunFinish(log,r));eq(ns.RunBossBest(log,'Place','Boss'),15)end)
test('run timeline caps saved entries',function()local r=ns.RunNew('Place',1,100,'Me');for i=1,100 do ns.RunStep(r,'death',100+i)end;eq(#r.steps,80)end)
loadmod(ns,'Social')
test('roster differences sorted and no duplicate joined names',function()local j,l=ns.RosterDiff({Z=true,B=true},{B=true,C=true,A=true});eq(table.concat(j,','),'A,C');eq(table.concat(l,','),'Z')end)
test('roll tracker rejects duplicate and nonstandard rolls',function()local r=ns.SortRolls({{name='a',roll=50,low=1,high=100},{name='a',roll=99,low=1,high=100},{name='b',roll=200,low=1,high=200}});eq(r[1].roll,50);assert(r[2].void and r[3].void)end)
loadmod(ns,'ChatMore')
test('chat spam returns same answer across tabs and permits expired repeat',function()local s={};eq(ns.SpamCheck(s,'a','hello',1,1),false);eq(ns.SpamCheck(s,'a','hello',2,2),true);eq(ns.SpamCheck(s,'a','hello',2,2),true);eq(ns.SpamCheck(s,'a','hello',20,3),false)end)
test('whisper history and conversations remain bounded',function()local s={by={},order={}};for i=1,110 do ns.WhisperAdd(s,'one','message',false,i)end;eq(#s.by.one.lines,100);for i=1,13 do ns.WhisperAdd(s,tostring(i),'message',false,i)end;eq(#s.order,12);eq(s.by.one,nil)end)
loadmod(ns,'PlannerLearn')
test('planner learning opt-in and validates anonymous keys',function()ns.root={};ns.db={};ns.PlannerLearnNote('quest',10,5);eq(ns.PlannerLearnCount(),0);ns.db.plannerLearnTimes=true;ns.PlannerLearnNote('quest','Player Name',5);ns.PlannerLearnNote('quest',10,0/0);ns.PlannerLearnNote('quest',10,5);eq(ns.PlannerLearnCount(),1)end)
test('planner learned time list bounded and clearable',function()for i=1,510 do ns.PlannerLearnNote('quest',i,5)end;eq(ns.PlannerLearnCount(),500);ns.PlannerLearnClear();eq(ns.PlannerLearnCount(),0)end)
-- (15.6) The kill recorder runs only when the Planner pack is installed (AddonLoader's ReforgedRecorderWanted).
loadmod(ns,'AddonLoader')
ns.IsSecret=function(_,v)return v==hidden end
do local before=#frames;C_AddOns={DoesAddOnExist=function(a)return a~='FantasyGlassUI_Planner' end};loadmod(ns,'PlannerKills');C_AddOns=nil
 test('planner kill recorder registers no events without the Planner pack',function()eq(#frames,before)end) end
loadmod(ns,'PlannerKills')
test('planner kill median excludes long break and repeated time',function()local rec={};ns.PlannerCharRecord=function()return rec end;for i=1,11 do ns.PlannerRecordKill({t=i*10})end;eq(rec.killsPerHour,360);ns.PlannerRecordKill({t=1000});ns.PlannerRecordKill({t=1000});eq(#rec.killGaps,10)end)
test('planner XP ratio shrinks toward baseline',function()local rec={};ns.PlannerCharRecord=function()return rec end;ns.PlannerKillXP=function()return 100 end;ns.PlannerRecordKill({xp=200,level=10,mobLevel=10});eq(ns.PlannerKillRatio(0),1.5);eq(ns.PlannerKillRatio(1),1)end)
loadmod(ns,'ActionBars')
test('action button text dimensions reject malformed readings',function()eq(ns.TextPlateSize(0/0,5),nil);eq(ns.CountDiamondSize(math.huge,5),nil);eq(ns.TextPlateSize(hidden,5),nil);local w,h=ns.TextPlateSize(10.1,7.1);eq(w,17);eq(h,10)end)
test('action bar settings retain explicit false',function()ns.db.bars={x={hotkeys=false,show='never'}};eq(ns:BarSetting('x','hotkeys'),false);eq(ns:BarSetting('x','show'),'never');eq(ns:BarSetting('y','scale'),100)end)
loadmod(ns,'UnitFrames')
test('unit aura counts and dimensions reject malformed persisted data',function()ns.db.auraDesign={target={max=0/0,size=math.huge,show=hidden},raid={hots=2.8}};local d=ns.AuraDesign('target');eq(d.max,10);eq(d.size,22);eq(d.show,'both');eq(ns.AuraDesign('raid').hots,2)end)
test('unit aura slots are mirrored by growth direction',function()local a,x=ns.AuraSlot(3,20,'left');eq(a,'BOTTOMRIGHT');eq(x,-46);a,x=ns.AuraSlot(3,20,'right');eq(a,'BOTTOMLEFT');eq(x,46)end)
loadmod(ns,'Sets')
test('gear set selection prefers exact over prefix and substring',function()local a={name='Tank Plus'};local b={name='Tank'};eq(ns.FindSet({a,b},'tank'),b);eq(ns.FindSet({a,b},'tank p'),a);eq(ns.FindSet({a,b},'   '),nil)end)
loadmod(ns,'SkillUps')
test('profession skill-up plan prefers craftable recipes and excludes gray',function()local r=ns.SkillUpPlan({{id=1,name='A',difficulty=0,reagents={{id=11,need=2}}},{id=2,name='B',difficulty=1,reagents={{id=12,need=1}}},{id=3,name='C',difficulty=3}},function(id)return id==11 and 0 or 3,5 end);eq(#r,2);eq(r[1].id,2);eq(r[1].makeNow,3);eq(r[2].missing,2)end)
loadmod(ns,'EconomyMore')
test('vendor protection prioritizes quest need and significant market value',function()eq(ns.SellProtectWhy('Cloth',100,{'collect cloth'},50000,1000),'quest');eq(ns.SellProtectWhy('Cloth',100,{},50000,0),'auction');eq(ns.SellProtectWhy('Cloth',100,{},200,500),'bought')end)
loadmod(ns,'PriceScan')
test('auction scan cooldown permits fresh scans only after cooldown',function()ns.root.prices={lastScan=100};local ok,left=ns.PriceScanReady(101);eq(ok,false);assert(left>0);eq(ns.PriceScanReady(100000),true)end)
print(total..' checklist tests passed')
