-- Exercise actual exported behaviors in previously unobserved modules. No client render claims.
local total, failed = 0, 0
local function eq(a,b) assert(a==b,tostring(a)..' ~= '..tostring(b)) end
local function noop() end
local function test(name,fn) local ok,e=pcall(fn); if ok then total=total+1;print('PASS closeout: '..name) else failed=failed+1;print('FAIL closeout: '..name..': '..tostring(e)) end end
function CreateFrame()return {SetScript=noop,RegisterEvent=noop,RegisterUnitEvent=noop,UnregisterEvent=noop,Hide=noop,Show=noop}end
format=string.format; time=function()return 10000 end; date=os.date; GetTime=function()return 10 end
local function fresh()
 local ns={db={},root={},defaults={},api={},errors={},loaded={},modules={},MEDIA='',style='GLASS',themes={},settingsNest={},kit={},fonts={},playStyles={},Tr=function(_,s)return s end,TrN=function(_,n,a,b)return n==1 and a or b end,Trim=function(s)return (s:gsub('^%s+',''):gsub('%s+$',''))end,IsSecret=function()return false end,Is=function(a,b)return a==b end,NewModule=noop,OnTheme=noop,OnFrameStyle=noop,OnAurasBack=noop,OnPreview=noop,Every=noop,After=noop,Guard=function(_,_,f)return f end,Safe=function(_,_,f)return f end,Print=noop,PrintRaw=noop,FolderFileDone=noop,FolderLate=noop,AddReportSection=noop,RegisterToolExtra=noop,RegisterCommand=noop,PlannerYield=noop,GoldYield=noop,GoldRegister=noop,PlannerRegisterStop=noop,PlannerHook=noop,SignalHex=function()return '' end,Coins=function(_,n)return tostring(n) end,Today=function()return 100 end,DaysBetween=function(a,b)return b-a end,PriceItems=function()return {} end,Usable=function()return true end}
 return ns
end
local function loadmod(ns,mod,folder) if not ns.PlannerReadNumber then local f=assert(io.open('FantasyGlassUI/PlannerRecorders.lua'));local src=f:read('*a');f:close();local a=assert(src:find('function ns.PlannerReadNumber',1,true));local b=assert(src:find('-- Which of the choices',a,true));assert((loadstring or load)('local ns=...\n'..src:sub(a,b-1)))(ns) end; _G.FantasyGlassUI=ns; assert(loadfile((folder or 'FantasyGlassUI')..'/'..mod..'.lua'))('FantasyGlassUI',ns) end
local function case(mod,name,fn,folder) test(mod..' '..name,function()local ns=fresh();ns.GameGlobal=noop;ns.GuideRegisterAdvance=noop;ns.GuideRegisterAction=noop;ns.GuideRegisterLine=noop;ns.GuideRegisterTitle=noop;ns.GuideRegisterCommand=noop;ns.optUI={};ns.FeatureExtras={};ns.GUIDE_STOP_KINDS={train=true,vendor=true,mail=true};loadmod(ns,'ClientValues');loadmod(ns,mod,folder);fn(ns)end)end
local opt,plan,gold='FantasyGlassUI_Options','FantasyGlassUI_Planner','FantasyGlassUI_Gold'
case('Auction','undercut respects vendor floor',function(n)eq(n.UndercutPrice({price=100,day=1},1,150),151);eq(n.UndercutPrice({price=100,day=1},1,0),99);eq(n.UndercutPrice({},1,0),nil)end)
case('Automation','repair funding fallback',function(n)eq(n.RepairSource(100,0,true,-1,200),'guild');eq(n.RepairSource(100,100,true,50,500),'own');eq(n.RepairSource(100,99,false,0,0),'none')end)
case('BagShopMail','preserves unknown sections and deduplicates search',function(n)eq(table.concat(n.BagSectionApplyOrder({'a','new','b'},{'b','a'}),','),'b,new,a');eq(table.concat(n.BagRememberSearch({'ORE','cloth'},'ore',2),','),'ore,cloth')end)
case('CharMore','item enchant and gem parsing',function(n)local e,g=n.LinkEnchant('item:10:20:3:0:5:0');eq(e,20);eq(g,2);eq(n.LinkEnchant('not item'),nil)end)
case('Chat','only main chat controls shown',function(n)n.db.chatButtons=true;eq(n.ChatButtonsShown(1),true);eq(n.ChatButtonsShown(2),false);n.db.chatButtons=false;eq(n.ChatButtonsShown(1),false)end)
case('ChatExtras','mention does not alter item hyperlinks',function(n)local s,c=n.HighlightName('Alice |Hitem:1|h[Alice]|h malice ALICE','Alice');eq(c,2);assert(s:find('|Hitem:1|h[Alice]|h',1,true))end)
case('Collections','equipment and junk ordering',function(n)eq(n.UsualSection(2,0),'Junk');eq(n.UsualSection(2,2),'Equipment');assert(n.SortBefore({key={1,9}},{key={2,1}}));eq(n.SortBefore({key={1}},{key={1}}),false)end)
case('Combat','reduced motion pulse',function(n)local x,a=n.PulseLook(0,false);eq(x,0);eq(a,0);x,a=n.PulseLook(1,false);eq(x,0);eq(a,1)end)
case('Companion','pixel scale boundaries',function(n)eq(n.PixelScale(768),1);eq(n.PixelScale(1536),0.5);eq(n.PixelScale(0),nil)end)
case('CraftBar','explicit craft signal',function(n)eq(n:IsCraft(true,1),true);C_TradeSkillUI=nil;eq(n:IsCraft(false,1),false)end)
case('Crashes','scrubs hyperlinks and character GUID',function(n)local s=n.CrashScrub('Player-12-ABC |Hitem:1|h[Private]|h',{});assert(s:find('Player-?',1,true));assert(not s:find('Private',1,true))end)
case('Economy','restock is capped by money and stock',function(n)local b,c=n.RestockPlan(100,0,20,30,10,1,250);eq(table.concat(b,','),'20,5');eq(c,250);eq(#n.RestockPlan(5,6,20,30,10,1,100),0)end)
case('Extras','saved position validation',function(n)eq(n.WindowPosValid({'CENTER','CENTER',2,3}),true);eq(n.WindowPosValid({'CENTER','CENTER','2',3}),false)end)
case('Farming','per-hour totals from elapsed time',function(n)local t=n.FarmTotals({elapsed=1800,gold=100,items={}},100);eq(t.goldHour,200);eq(t.totalHour,200)end)
case('GameWindows','plate size and visibility',function(n)local w,h=n.RaidPlateSize(100,20);eq(w,140);eq(h,32);eq(n.RaidPlateSize(0,1),nil);eq(n.RaidPlateAlpha(false,'x',1),0)end)
case('Goals14Class','restock notification re-arms after refill',function(n)local seen,told={},{};eq(#n.Goals14ReagentsLow({[999]=2},seen,told),1);eq(#n.Goals14ReagentsLow({[999]=1},seen,told),0);eq(#n.Goals14ReagentsLow({[999]=10},seen,told),0);eq(#n.Goals14ReagentsLow({[999]=1},seen,told),1)end)
case('Group','protocol accepts valid messages only',function(n)local k,i,s=n.ParseGroupCD('GCD:123:20');eq(k,'used');eq(i,123);eq(s,20);eq(n.ParseGroupCD('GCD:bad:20'),nil);eq(n.ParseGroupCD('GCQ'),'ask')end)
case('GuideEditor','editing preserves boundary and order',function(n)local t={'a','b'};local _,i=n.RouteMove(t,1,-1);eq(i,1);_,i=n.RouteMove(t,1,1);eq(i,2);eq(t[1],'b');n.RouteInsert(t,1,'c');eq(t[2],'c');n.RouteDelete(t,2);eq(table.concat(t,','),'b,a')end)
case('Helpers','release supersedes beta and implausible versions rejected',function(n)eq(n:IsNewerVersion('14.6.0','14.6.0-beta.4'),true);eq(n:IsNewerVersion('14.6.0-beta.5','14.6.0'),false);eq(n:IsNewerVersion('99.0.0','14.6.0'),false)end)
case('Insight','level-zone fit',function(n)eq(n.ZoneFit(10,9,12),'now');eq(n.ZoneFit(10,13,20),'soon');eq(n.ZoneFit(10,1,8),'past');eq(n.ZoneFit(10,15,20),nil)end)
case('Journey','timeline monotonic and bounded',function(n)eq(n.TimelineX(-10,100),0);assert(n.TimelineX(10,100)<n.TimelineX(100,100));eq(n.TimelineX(1e9,100),100)end)
case('Lifetime','milestones not duplicated',function(n)local a=n.MilestonesCrossed('unknown',0,1e9);eq(#a,0);local b=n.MilestonesCrossed('goldMade',0,1e12);local c=n.MilestonesCrossed('goldMade',1e12,1e12);eq(#c,0);eq(#b,4);for i=2,#b do assert(b[i]>b[i-1])end end)
case('LootBook','kills accumulate and loot counted once per kill',function(n)local b={};local r=n.LootBookKill(b,'I','B');eq(r.kills,1);local seen={};assert(n.LootBookNote(r,'|Hitem:12|h[Item]|h',seen));eq(n.LootBookNote(r,'|Hitem:12|h[Item]|h',seen),false);eq(r.items[12].n,1);eq(n.LootBookKill(b,'I','B').kills,2)end)
case('Minimap','day-night transitions',function(n)local d,p=n.SkyBody(6);eq(d,true);eq(p,0);d,p=n.SkyBody(18);eq(d,false);eq(p,0);eq(n.SkyBody(30),true)end)
case('More','resource dot layout fills available width',function(n)local x,w=n.DotLayout(3,3,100,5);eq(w,30);eq(x+w,100)end)
case('Recap','weekly buckets separate character records',function(n)local w={};local a=n.RecapEntry(w,'r1','A',10);a.played=5;eq(n.RecapEntry(w,'r1','A',11).played,5);eq(n.RecapEntry(w,'r1','B',11).played,0);eq(n.RecapWeek(100,100),n.RecapWeek(110,90))end)
case('Reminders','unknown buff status is not missing',function(n)local r=n.MissingBuffs({'a','b','c'},function(k)if k=='a' then return false elseif k=='b' then return true end end);eq(table.concat(r,','),'a');eq(n.RemindNow(false,false,true,false),false);eq(n.RemindNow(false,false,true,true),true)end)
case('SellHints','bound items suppressed; vendor threshold',function(n)eq(n.SellHint({price=10,day=1},100,1,true,1),nil);eq(n.SellHint({price=10,day=1},100,1,false,1),'vendor')end)
case('StarcutInfo','aura wrap and mirrored direction',function(n)local a,r,x,y=n.AuraGrid({20,20,20},3,45,'left','below',0);eq(a,'BOTTOMRIGHT');eq(r,2);eq(x[2],-23);eq(y[3],-23)end)
case('StarcutSettings','picture zoom clamped',function(n)local a,b=n.StarcutPictureCoords(100);local c,d=n.StarcutPictureCoords(900);assert(d-c<b-a);eq(n.StarcutPictureCoords(0),a);eq(n.StarcutIdleWant(true,true),1)end)
case('System','raid graphics only lowers settings',function(n)local p=n.RaidGraphicsPlan({a=10,b=1},{a=5,b=2,c=3});eq(p.a,5);eq(p.b,nil);eq(p.c,nil)end)
case('ThemeExtras','contrast route casing overrides theme',function(n)local a=n.RouteCasing('GLASS',true);eq(n.RouteCasing('FANTASY',true),a);eq(n.RouteCasing('not-known',false),n.RouteCasing('GLASS',false))end)
case('WindowChrome','scroll edges and combat modal visibility',function(n)local a,b=n.ScrollShadowShown(0,0,100);eq(a,false);eq(b,true);a,b=n.ScrollShadowShown(100,0,100);eq(a,true);eq(b,false);eq(n.ModalTintWanted(1,true,true),false);eq(n.ModalTintWanted(1,false,true),true)end)
case('Route2Main','level range without character level',function(n)eq(n.PlannerRoute2RangeText(10,20,nil),'Levels 10-20');eq(n.PlannerRoute2RangeText(0,20,10),nil)end)
case('Alerts','unknown reading preserves latch',function(n)local state,fire=n.AlertStep(false,nil);eq(state,false);eq(fire,false);state,fire=n.AlertStep(false,true);eq(state,true);eq(fire,true);state,fire=n.AlertStep(true,true);eq(fire,false)end)
case('Guide','instance-scoped steps',function(n)for kind in pairs(n.GUIDE_RUN_KINDS) do eq(n.GuideInsideMatches({kind=kind,instance=1},{inside=2}),false);eq(n.GuideInsideMatches({kind=kind,instance=1},{inside=1}),true);return end;error('missing kinds')end)
case('Mail','same realm first and self omitted',function(n)n.CharKey=function()return 'Me - Realm' end;n.root.inventory={chars={['Me - Realm']={},['Other - Other Realm']={},['Alt - Realm']={}}};local a=n:MailAlts();eq(#a,2);eq(a[1].target,'Alt');eq(a[2].target,'Other-OtherRealm')end)
case('LootRoll','wishlist requires permitted need roll',function(n)n.LootWished=function()return true end;C_Item={};eq(n.RollAdvice('item:12',true),'need');eq(n.RollAdvice('item:12',false),'greed')end)
case('GoldCraft','unknown reagent cost does not claim profit',function(n)local v,w=n.GoldCraftMargin({reagents={}},100);eq(v,nil);eq(w,'unpriced');v,w=n.GoldCraftMargin({reagents={{id=1,need=0}}},100);eq(v,nil);eq(w,'unpriced')end,gold)
case('GoldFarm','spawn-density estimates',function(n)eq(n.GoldKillSeconds(0),40);eq(n.GoldKillSeconds(1),60);eq(n.GoldKillSeconds(30),30)end,gold)
case('GoldGather','nearest-neighbor route closes loop',function(n)C_Map=nil;local r,y=n.GoldGatherRoute({{map=1,x=0,y=0},{map=1,x=3,y=0},{map=1,x=1,y=0}});eq(table.concat(r,','),'1,3,2');eq(y,60)end,gold)
case('GoldMoreWindow','time budget filters one-off plans only',function(n)local a={{oneOff=true,minutes=30},{oneOff=true,minutes=5},{minutes=60}};local r=n.GoldMoreFilter(a,10);eq(#r,2);eq(r[1],a[2]);eq(r[2],a[3]);eq(n.goldMoreHidden,1)end,gold)
case('AlertsPage','rule sorting uses numeric suffix',function(n)local r=n.AlertsSorted({r10={},r2={},bad=false});eq(#r,2);eq(r[1].id,'r2');eq(r[2].id,'r10')end,opt)
case('Categories','nested settings remain contiguous',function(n)n.settingsNest={child='parent'};local r=n.SettingsOrder({'child','other','parent'},{'parent'},true);eq(table.concat(r,','),'parent,child,other')end,opt)
case('FeatureList','default preset preserves booleans only',function(n)n.defaults.testFlag=false;n.defaults.testText='x';eq(n:PresetValue('DEFAULT','testFlag'),false);eq(n:PresetValue('DEFAULT','testText'),nil);eq(n:PresetValue('EVERYTHING','testFlag'),true)end,opt)
case('Tools','search words split hyphens and deduplicate',function(n)local a,s=n.GuideWords('ore ore auto-sell',false);assert(s.ore and s.auto and s.sell);local count=0;for _,w in ipairs(a)do if w=='ore' then count=count+1 end end;eq(count,1)end,opt)
case('PlannerCode','rejects unrelated and unsupported plan format',function(n)local a,w=n.PlannerReadPlanCode('SUIP9!x');eq(a,nil);eq(w,'version');a,w=n.PlannerReadPlanCode('xyz');eq(a,nil);eq(w,'kind')end,plan)
case('PlannerMap','includes next hub first placed step only',function(n)local r=n.PlannerMapStops({{hub='a',map=1,x=1,y=2},{hub='a'},{hub='b',map=1,x=2,y=3},{hub='b',map=1,x=3,y=4}},1);eq(#r,2);eq(r[2].x,2)end,plan)
case('PlannerPace','stopping at transit or completed route',function(n)eq(n.PlannerStoppingPlace({{kind='fly'},{kind='do'}},2),true);eq(n.PlannerStoppingPlace({{kind='do'},{kind='do'}},2),false);eq(n.PlannerStoppingPlace({{kind='do'}},2),true)end,plan)
case('PlannerRoute2','PvP filtering and vendor boundary',function(n)eq(n.PlannerRoute2PvPKeep({pvp=true,id=1},false,true),false);eq(n.PlannerRoute2PvPKeep({pvp=true,id=1},true,true),true);eq(n.PlannerRoute2RunLength({{kind='do'},{kind='vendor'},{kind='do'}},1),1)end,plan)
case('PlannerShare','shared timings reject nonfinite data',function(n)n.PLANNER_SHARED_TIMES={levels={MAGE={[1]=100,[2]=math.huge}}};eq(n.PlannerSharedTime('level',1,'MAGE'),100);eq(n.PlannerSharedTime('level',2,'MAGE'),nil)end,plan)
case('PlannerGroup','source failure not cached as solo quest',function(n)n.PlannerSource=function()error('unavailable')end;eq(n.PlannerNeedsGroup(1),nil);n.PlannerSource=function()return {quest=function()return {elite=true}end}end;eq(n.PlannerNeedsGroup(1),'elite')end,plan)
case('PlannerIntro','intro only before seen',function(n)eq(n.PlannerIntroDue(),true);n.root.plannerIntroSeen=true;eq(n.PlannerIntroDue(),false)end,plan)
case('PlannerStops','money fallback if coin format throws',function(n)n.Coins=function()error('unavailable')end;eq(n.PlannerGoldText(25000),'2g')end,plan)
case('Check','unknown missing API is detected',function(n)local a,b=n.CheckFunctionLine('ImaginaryFn',function()return false end);eq(a,'MISSING');eq(b,true);a,b=n.CheckFunctionLine('ImaginaryFn',function()return true end);eq(a,'ok');eq(b,false)end,opt)
case('Planner','hook update and removal',function(n)local a=function()end;local b=function()end;n.PlannerHook('test','key',a);eq(#n.PlannerHookList('test'),1);n.PlannerHook('test','key',b);eq(#n.PlannerHookList('test'),1);n.PlannerHook('test','key',nil);eq(#n.PlannerHookList('test'),0)end,plan)
case('Gold','invalid gold idea rejected',function(n)local a,w=n.GoldIdeaValid({});eq(a,false);eq(w,'no id');eq(n.GoldIdeaValid('x'),false)end,gold)
case('PlannerPages','zero experience cannot estimate level time',function(n)eq(n.PlannerTimeToLevel({xp=0,seconds=100}),nil);eq(n.PlannerTimeToLevel({xp=10,seconds=0}),nil)end,plan)
case('Companion','nonfinite pixel scales are rejected',function(n)eq(n.PixelScale(0/0),nil);eq(n.PixelScale(math.huge),nil)end)
case('GameWindows','nonfinite plate geometry is rejected',function(n)eq(n.RaidPlateSize(math.huge,10),nil);eq(n.RaidPlateSize(10,0/0),nil)end)
case('Extras','bad anchors and nonfinite coordinates rejected',function(n)eq(n.WindowPosValid({'BAD','CENTER',0,1}),false);eq(n.WindowPosValid({'CENTER','CENTER',0/0,0}),false);eq(n.WindowPosValid({'CENTER','CENTER',1,math.huge}),false)end)
test('shared texture classification rejects forbidden and failed reads',function()
 local n=fresh();loadmod(n,'ClientValues');eq(n.IsTextureObject({GetObjectType=function()return 'Texture'end}),true);eq(n.IsTextureObject({GetObjectType=function()error('unreadable')end}),false);eq(n.IsTextureObject({GetObjectType=function()return 'Frame'end}),false);n.Usable=function()return false end;eq(n.IsTextureObject({GetObjectType=function()error('forbidden')end}),false)
end)
local driver, refuse, fault, starts, calls
local function timerNS()
 local n=fresh();starts,calls=0,0;refuse,fault=false,false
 function CreateFrame() local f={};function f:SetScript(k,v) if v and fault then error('driver') end;if v and refuse then return false end;self[k]=v;if v then starts=starts+1 end end;driver=f;return f end
 loadmod(n,'CallbackGuards');loadmod(n,'SharedTimers');return n
end
local function tick(e) if driver.OnUpdate then driver.OnUpdate(driver,e) end end
test('scoped timer starts only once, stops and reopens',function()local n=timerNS();local start,stop=n:ScopedEvery(0.5,'window',function()calls=calls+1 end);eq(n.LegacyTimerCount(),0);eq(driver.OnUpdate,nil);assert(start());assert(start());eq(n.LegacyTimerCount(),1);eq(starts,1);tick(0.5);eq(calls,1);assert(stop());eq(n.LegacyTimerCount(),0);eq(driver.OnUpdate,nil);eq(stop(),false);assert(start());tick(0.5);eq(calls,2);assert(stop())end)
test('driver failure publishes no job and retry works',function()local n=timerNS();fault=true;local ok=pcall(n.Every,n,0.5,'test',noop);eq(ok,false);eq(n.LegacyTimerCount(),0);fault=false;refuse=true;ok=pcall(n.Every,n,0.5,'test',noop);eq(ok,false);eq(n.LegacyTimerCount(),0);refuse=false;local cancel=n:Every(0.5,'test',function()calls=calls+1 end);tick(0.5);eq(calls,1);assert(cancel())end)
test('scoped start retries a failed driver',function()local n=timerNS();local start,stop=n:ScopedEvery(0.5,'scope',noop);fault=true;eq(start(),false);eq(n.LegacyTimerCount(),0);fault=false;assert(start());assert(stop())end)
test('scoped timer rollback stops work and refuses later start',function()local n=timerNS();local start;local ok=n:StartFeature({key='bad',fn=function()start=n:ScopedEvery(0.5,'scope',noop);assert(start());error('init')end});eq(ok,false);eq(n.startupStatus.bad.cleanupFailures,0);eq(n.LegacyTimerCount(),0);eq(start(),false);eq(driver.OnUpdate,nil)end)
test('Open All summary has no idle polling and cancels on close',function()
 local n=timerNS();local timerDriver=driver;loadmod(n,'ClientValues');driver=timerDriver;local scripts={};OpenAllMail={HookScript=function(_,event,fn)scripts[event]=fn end,IsEnabled=function()return true end};MailFrame={IsShown=function()return true end};GetMoney=function()return 100 end
 n.NewModule=function(_,key,fn)if key=='mailTools' then fn() end end;loadmod(n,'BagShopMail');driver=timerDriver;local base=n.LegacyTimerCount();eq(base,0);scripts.OnClick();scripts.OnClick();assert(n.LegacyTimerCount()==base+1,'start');tick(0.5);tick(0.5);tick(0.5);assert(n.LegacyTimerCount()==base,'completion failed '..tostring(driver.OnUpdate)..' '..table.concat(n.errors,','));scripts.OnClick();assert(n.LegacyTimerCount()==base+1,'restart');MailFrame.IsShown=function()return false end;tick(0.5);assert(n.LegacyTimerCount()==base,'close failed '..table.concat(n.errors,','));OpenAllMail=nil;MailFrame=nil
end)
-- A real API registration rejection, then a successful retry of the same key.
test('extension rejects invalid disposer without retaining key',function()
 local n=timerNS();loadmod(n,'NextRuntime');n.nextGathering={};n.nextEconomy={};n.api={};loadmod(n,'NextAPI');local x=n.api.Extensions;local h=assert(x.RegisterPlugin('closeout','1'));local real=n.nextRuntime.every;n.nextRuntime.every=function()return true end;eq(h.Every('job',1,noop),nil);eq(x.DescribePlugin('closeout').handles,0);n.nextRuntime.every=real;local c=assert(h.Every('job',1,noop));eq(x.DescribePlugin('closeout').handles,1);assert(c());assert(h.Dispose())
end)
print(total..' closeout tests passed');assert(failed==0,failed..' closeout failures')
