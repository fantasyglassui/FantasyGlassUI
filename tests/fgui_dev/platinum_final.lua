-- Platinum: exercise actual service functions with injected failure and mocked client state.
local total=0
local function test(label,fn)
    local ok,err=pcall(fn); if not ok then error('FAIL platinum3: '..label..': '..tostring(err),0) end
    total=total+1; print('PASS platinum3: '..label)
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
local function withTimer(label, action)
    local n=0; local off=ns:Every(1,label,function()n=n+1 end)
    action(function()return n end); assert(off());eq(ns.LegacyTimerCount(),0)
end
local profile=debugprofilestop
local function cleanPerf() ns.perfOn=false;ns.PerfAdd=nil;ns.CrashOn=nil;ns.CrashHandler=nil;debugprofilestop=profile end
test('reporting failure does not remove timer',function()
    ns.perfOn=true;ns.PerfAdd=function()error('report')end
    withTimer('report',function(n)tick(1);tick(1);eq(n(),2);eq(ns.LegacyTimerCount(),1)end);cleanPerf()
end)
test('clock failure before callback does not remove timer',function()
    ns.perfOn=true;ns.PerfAdd=noop;debugprofilestop=function()error('clock')end
    withTimer('clock',function(n)tick(1);tick(1);eq(n(),2)end);cleanPerf()
end)
test('clock failure after callback does not remove timer',function()
    ns.perfOn=true;ns.PerfAdd=noop;local i=0;debugprofilestop=function()i=i+1;if i%2==0 then error('clock')end;return i end
    withTimer('clock-end',function(n)tick(1);tick(1);eq(n(),2)end);cleanPerf()
end)
test('valid timing reports elapsed exactly',function()
    ns.perfOn=true;local t=0;debugprofilestop=function()t=t+2;return t end;local sum=0;ns.PerfAdd=function(_,label,ms)eq(label,'timed');sum=sum+ms end
    withTimer('timed',function(n)tick(1);tick(1);eq(n(),2);eq(sum,4)end);cleanPerf()
end)
test('invalid diagnostic clock outputs rejected',function()
    for _,v in ipairs({hidden,0/0,math.huge,-1,'4',false}) do eq(ns.DiagnosticClock(function()return v end),nil)end
    eq(ns.DiagnosticClock(function()return 0 end),0);eq(ns.DiagnosticClock(nil),nil)
end)
test('backward clock does not record negative duration',function()
    ns.perfOn=true;local t=10;debugprofilestop=function()t=t-1;return t end;local n=0;ns.PerfAdd=function()n=n+1 end
    withTimer('backward',function(c)tick(1);eq(c(),1);eq(n,0)end);cleanPerf()
end)
test('crash setting failure does not disable safe or guarded callback',function()
    ns.CrashOn=function()error('read switch')end;ns.CrashHandler=noop
    local n=0;ns:Safe('safe',function()n=n+1 end)();ns:Guard('guard',function()n=n+1 end)();eq(n,2);cleanPerf()
end)
test('crash handler fault preserves original feature error',function()
    ns.CrashOn=function()return true end;ns.CrashHandler=function()error('handler')end;local err
    ns.NoteFeatureError=function(_,_,e)err=e end
    ns:Guard('guard',function()error('original')end)();assert(err:find('original',1,true));ns.NoteFeatureError=nil;cleanPerf()
end)
test('profiling failure in crash reporting path leaves timer active',function()
    ns.CrashOn=function()return true end;ns.CrashHandler=function(e)return e end;ns.perfOn=true;ns.PerfAdd=function()error('report')end
    withTimer('crashprofile',function(n)tick(1);tick(1);eq(n(),2)end);cleanPerf()
end)
test('disabled profiling makes no clock reads',function()
    local before=profileReads;withTimer('notprofiled',function(n)tick(1);eq(n(),1);eq(profileReads,before)end)
end)
test('invalid elapsed does not poison timer clock',function()
    withTimer('bad elapsed',function(n)tick(0/0);tick(math.huge);tick(-3);tick('bad');tick(1);eq(n(),1)end)
end)
test('reentrant legacy tick cannot dispatch peer early',function()
    local n=0;local a=ns:Every(1,'outer',function()tick(10)end);local b=ns:Every(2,'peer',function()n=n+1 end);tick(1);eq(n,0);tick(1);eq(n,1);a();b()
end)
test('registration during dispatch preserves earlier deadline',function()
    local n=0;local b;local a=ns:Every(1,'add',function()if not b then b=ns:Every(.25,'new',function()n=n+1 end)end end);tick(1);tick(.25);eq(n,1);a();b()
end)
test('failed later sibling rolls back previous feature resources',function()
    local n=0;assert(start('group',function()ns:Every(1,'group',function()n=n+1 end)end));ns.loaded.group=true
    assert(not start('group',function()error('sibling')end));eq(ns.loaded.group,nil);eq(ns.LegacyTimerCount(),0);tick(1);eq(n,0)
end)
test('failed startup group skips later siblings',function()
    local n=0;assert(not start('failedgroup',function()error('fail')end));assert(not start('failedgroup',function()n=n+1 end));eq(n,0)
end)
test('stopped provider cannot satisfy declared dependency',function()
    ns.loaded.provider=true;ns.featureStopped.provider=true;assert(not start('depblocked',noop,{'provider'}));eq(ns.startupStatus.depblocked.dependency,'provider');ns.featureStopped.provider=nil
end)
test('group rollback is reverse across initializer boundaries',function()
    local o={};assert(start('grouporder',function()ns:TrackStartupResource(function()o[#o+1]='A'end)end));assert(not start('grouporder',function()ns:TrackStartupResource(function()o[#o+1]='B'end);error('fail')end));eq(table.concat(o),'BA')
end)
test('finishing startup releases rollback bookkeeping',function()
    local n=0;assert(start('finalized',function()ns:TrackStartupResource(function()n=n+1 end)end));ns:FinishFeatureStartup();assert(not start('finalized',function()error('later')end));eq(n,0)
end)
ns.nextGathering={};ns.nextEconomy={};loadmod(ns,'NextAPI');local X=ns.api.Extensions
local origEvery=R.every
local function pluginFixture(fn)
    local p=assert(X.RegisterPlugin('fixture','1'));R.every=function(key) return function()return fn(key,p)end end;return p
end
test('plugin cleanup is reverse registration order',function()
    local order={};local p=pluginFixture(function(k)order[#order+1]=k:sub(-1);return true end)
    assert(p.Every('a',1,noop));assert(p.Every('b',1,noop));assert(p.Every('c',1,noop));assert(p.Dispose());eq(table.concat(order),'cba');R.every=origEvery
end)
test('failed plugin cleanup retains reverse retry order',function()
    local order={};local fail=true;local p=pluginFixture(function(k)order[#order+1]=k:sub(-1);return not fail end)
    assert(p.Every('a',1,noop));assert(p.Every('b',1,noop));assert(not p.Dispose());fail=false;assert(p.Dispose());eq(table.concat(order),'baba');R.every=origEvery
end)
test('plugin disposal rejects reentrant disposal',function()
    local n=0;local p=pluginFixture(function(_,h)n=n+1;assert(not h.Dispose());return true end);assert(p.Every('a',1,noop));assert(p.Dispose());eq(n,1);R.every=origEvery
end)
test('individual resource cancellation rejects reentrant disposal',function()
    local p=pluginFixture(function(_,h)assert(not h.Dispose());return true end);local cancel=assert(p.Every('a',1,noop));assert(cancel());assert(p.Dispose());R.every=origEvery
end)
test('contract returns copied version and deprecation list',function()
    local c=X.Contract();eq(c.version,1);eq(c.disposal,'reverse-retryable');c.deprecated[1]='fake';eq(#X.Contract().deprecated,0)
end)
-- Real window-key login handler with minimal frames; hook failures must not interrupt sibling hooks.
local function frameMock()
    local f={scripts={},shown=false};function f:SetScript(k,v)self.scripts[k]=v end;function f:RegisterEvent()end;function f:SetFrameStrata()end;function f:Hide()self.shown=false end;function f:Show()self.shown=true end;function f:IsShown()return self.shown end
    return f
end
local kframes={};CreateFrame=function()local f=frameMock();kframes[#kframes+1]=f;return f end
local k=nsnew();k.db.windowKeys=false;k.Usable=function(_,f)return not f.forbidden end;k.nextRuntime=R;local poll;k.Every=function(_,_,_,f)poll=f end
local callsA,callsB=0,0;GossipFrame={HookScript=function()callsA=callsA+1;if callsA==1 then error('hook')end end};QuestFrame={HookScript=function()callsB=callsB+1 end}
loadmod(k,'WindowKeys');kframes[1].scripts.OnEvent()
test('failed window hook does not prevent sibling registration',function()eq(callsA,1);eq(callsB,1);eq(GossipFrame.suiWindowKeys,nil)end)
test('failed hook retries once and does not duplicate successful hook',function()poll();poll();eq(callsA,2);eq(callsB,1)end)
test('late hook deferred during combat',function()local n=0;MerchantFrame={HookScript=function()n=n+1 end};combat=true;poll();eq(n,0);combat=false;poll();eq(n,1)end)
test('forbidden late frame not hooked',function()local n=0;BankFrame={forbidden=true,HookScript=function()n=n+1 end};poll();eq(n,0)end)
-- Previously unobserved executable modules: exercise their public logic.
local extra=nsnew();extra.AddReportSection=noop
loadmod(extra,'Health');loadmod(extra,'GearCheck');loadmod(extra,'ThreatMeter')
test('health scan does not classify failed lookup as absent',function()
    extra.HEALTH_NAMES={'A','B','C'};local a=extra.HealthScan(function(v)if v=='A' then error('lookup')end;return v=='C'end);assert(a.B and not a.A and not a.C)
end)
test('health judge distinguishes pre-existing gaps from new missing services',function()
    extra.HEALTH_NEEDS={core={1},a={2,label='A'},b={3,label='B'}};local x=extra.HealthJudge({A=true,B=true,C=true},{absent={C=true}});eq(x.core[1],'A');eq(#x.off,1);eq(x.off[1],'a');eq(x.missing.a[1],'B')
end)
test('gear average refuses incomplete observations',function()
    extra.InspectSlotLevel=function(_,slot)return slot==1 and 50 or nil end;eq(extra.GearLevelOf('player'),nil)
end)
local function gearSetup(loc)
    extra.InspectSlotLevel=function(_,slot)return slot==16 and 80 or slot==17 and nil or 40 end
    extra.AverageItemLevel=function(a)local sum=0;for _,v in ipairs(a)do sum=sum+v end;return sum/#a end
    GetInventoryItemLink=function(_,slot)return slot==16 and 'item:1' or nil end
    C_Item={GetItemInfoInstant=function()return 1,'Weapon','Two-hand',loc end}
end
test('gear average counts a two-handed weapon twice',function()gearSetup('INVTYPE_2HWEAPON');local avg=extra.GearLevelOf('player');assert(avg>44)end)
test('gear average does not require unavailable item API',function()gearSetup('INVTYPE_2HWEAPON');C_Item=nil;assert(extra.GearLevelOf('player'))end)
test('gear average ignores restricted item location',function()gearSetup(hidden);assert(extra.GearLevelOf('player'))end)
test('threat compact list excludes player and preserves rank',function()local a=extra.ThreatCompactList({{unit='player'},{unit='party1'},{me=true},{unit='party2'},{unit='party3'},{unit='party4'}});eq(#a,3);eq(a[1].unit,'party1');eq(a[3].unit,'party3')end)
test('threat row color thresholds preserve warning semantics',function()eq(extra.ThreatRowColor(100,true),'bad');eq(extra.ThreatRowColor(80,true),'warn');eq(extra.ThreatRowColor(79,true),'good');eq(extra.ThreatRowColor(100,false),'@accent');eq(extra.ThreatRowColor(hidden,true),'@accent')end)
print(total..' platinum final tests passed')
