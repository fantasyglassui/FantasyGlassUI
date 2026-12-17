-- Platinum: exercise actual service functions with injected failure and mocked client state.
local total=0
local function test(label,fn)
    local ok,err=pcall(fn); if not ok then error('FAIL platinum: '..label..': '..tostring(err),0) end
    total=total+1; print('PASS platinum: '..label)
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
local ns=nsnew();loadmod(ns,'NextRuntime');local R=ns.nextRuntime;local driver=frames[#frames]
local function fire(event,...) if driver.events[event] then driver.scripts.OnEvent(driver,event,...) end end
local function step(dt)clock=clock+dt;R.tick()end
-- Scheduling and mutation under fault injection.
test('idle ticks do not call profiling clock or callbacks',function()
    local n=0;local stop=R.every('idle',100,function()n=n+1 end);profileReads=0
    for _=1,100 do step(.1)end;eq(profileReads,0);eq(n,0);assert(stop())
end)
test('earlier job inserted after a later job wakes at correct time',function()
    local out={};local a=R.every('late',100,function()out[#out+1]='late'end);local b=R.every('early',2,function()out[#out+1]='early'end)
    step(2);eq(table.concat(out),'early');a();b()
end)
test('canceling the earliest job recalculates idle deadline',function()
    local a=R.every('first',1,noop);local b=R.every('last',20,noop);a();profileReads=0;step(2);eq(profileReads,0);b()
end)
test('overdue combat-deferred job runs immediately after combat',function()
    local n=0;local a=R.every('defer',1,function()n=n+1 end,true);combat=true;step(1);eq(n,0);combat=false;R.tick();eq(n,1);a()
end)
test('reset wakes previously disabled overdue job',function()
    local n=0;local a=R.every('paused',1,function()n=n+1;error('fault')end)
    for _=1,3 do step(1)end;assert(R.stats().paused.disabled);step(1);eq(n,3);assert(R.reset('paused'));R.tick();eq(n,4);a()
end)
test('scheduler processes more than 32 due jobs fairly over successive ticks',function()
    local n=0;local a={};for i=1,64 do a[i]=R.every('batch'..i,1,function()n=n+1 end)end
    step(1);eq(n,32);R.tick();eq(n,64);for _,off in ipairs(a)do assert(off())end;eq(R.lifecycle().jobs,0)
end)
test('no catchup burst after long pause',function()
    local n=0;local a=R.every('burst',1,function()n=n+1 end);step(100);eq(n,1);R.tick();eq(n,1);a()
end)
-- (15.6) The callback is revoked at once even when the client refuses to unregister; the event stays registered
-- as a retryable tombstone that a later cancel removes.
test('last subscription unregister failure revokes the callback and keeps retryable state',function()
    local calls=0;local stop=assert(R.subscribe('evt','PLAYER_LOGIN',function()calls=calls+1 end));local orig=driver.UnregisterEvent;driver.UnregisterEvent=function()error('fixture')end
    assert(not stop());eq(R.lifecycle().subscriptions,0);assert(driver.events.PLAYER_LOGIN);fire('PLAYER_LOGIN');eq(calls,0)
    driver.UnregisterEvent=orig;assert(stop());assert(not driver.events.PLAYER_LOGIN);eq(R.lifecycle().subscriptions,0);assert(not stop())
end)
test('event registration explicit false creates no subscription',function()
    local orig=driver.RegisterEvent;driver.RegisterEvent=function()return false end;assert(not R.subscribe('failed','PLAYER_LOGIN',noop));eq(R.lifecycle().subscriptions,0);driver.RegisterEvent=orig
end)
test('copy accepts exact record limit',function()local t={};for i=1,10000 do t[i]=i end;local c=assert(R.copy(t));eq(#c,10000);eq(c[10000],10000)end)
test('copy rejects oversized top-level snapshot instead of truncation',function()local t={};for i=1,10001 do t[i]=i end;eq(R.copy(t),nil)end)
-- Plugin lifecycle.
ns.nextGathering={};ns.nextEconomy={};loadmod(ns,'NextAPI');local X=ns.api.Extensions
local function failedUnregister()return false end
test('failed plugin disposal continues other cleanup and retains failed handle',function()
    local p=assert(X.RegisterPlugin('dispose','1'));assert(p.Subscribe('event','PLAYER_LOGIN',noop));assert(p.Every('timer',1,noop));local orig=driver.UnregisterEvent;driver.UnregisterEvent=failedUnregister
    assert(not p.Dispose());eq(R.lifecycle().jobs,0);eq(R.lifecycle().subscriptions,0);assert(driver.events.PLAYER_LOGIN);assert(not X.RegisterPlugin('dispose','1'));driver.UnregisterEvent=orig;assert(p.Dispose());eq(#X.ListPlugins(),0)
end)
test('partially disposed plugin cannot execute lingering callback',function()
    local p=assert(X.RegisterPlugin('inert','1'));local n=0;assert(p.Subscribe('event','PLAYER_LOGIN',function()n=n+1 end));fire('PLAYER_LOGIN');eq(n,1)
    local orig=driver.UnregisterEvent;driver.UnregisterEvent=failedUnregister;assert(not p.Dispose());fire('PLAYER_LOGIN');eq(n,1);assert(not p.Every('new',1,noop));driver.UnregisterEvent=orig;assert(p.Dispose())
end)
test('explicit cancel failure preserves reservation for retry',function()
    local p=assert(X.RegisterPlugin('retry','1'));local off=assert(p.Subscribe('event','PLAYER_LOGIN',noop));local orig=driver.UnregisterEvent;driver.UnregisterEvent=failedUnregister
    assert(not off());assert(not p.Subscribe('event','PLAYER_LOGIN',noop));driver.UnregisterEvent=orig;assert(off());assert(p.Subscribe('event','PLAYER_LOGIN',noop));assert(p.Dispose())
end)
test('reset refuses restricted and invalid keys',function()local p=assert(X.RegisterPlugin('keys','1'));assert(not p.Reset(hidden));assert(not p.Reset(nil));assert(p.Dispose())end)
-- Real compaction and recovery, not a recreated algorithm.
loadmod(ns,'IntegrationData');local D=ns.integrationData
local function populate(id)
    ns.root={};for i=1,10 do assert(D.append('characters',id,{day=i,at=i*86400,gold=100+i},true))end
end
local function compact(id) local p=assert(D.compactPreview(id,3));assert(D.compactCharacter(id,3,p.token))end
test('compaction refuses sparse history even with valid endpoints',function()
    populate('A');local a=D.get('characters','A',false);a[2]=nil;assert(not D.compactPreview('A',3));eq(a[10].day,10)
end)
test('compaction refuses malformed week key and leaves archive untouched',function()
    populate('A');local w=D.store('weekly',true);w.A={bad={samples=1,firstDay=0,lastDay=0,metrics={}}};assert(not D.compactPreview('A',3));eq(w.A.bad.samples,1)
end)
test('compaction rejects impossible archive week boundaries',function()
    populate('A');local w=D.store('weekly',true);w.A={[0]={samples=1,firstDay=7,lastDay=7,metrics={}}};assert(not D.compactPreview('A',3));eq(#D.history('characters','A'),10)
end)
test('compaction rejects fractional archive samples',function()
    populate('A');D.store('weekly',true).A={[0]={samples=1.5,firstDay=0,lastDay=0,metrics={}}};assert(not D.compactPreview('A',3))
end)
test('new recovery retains independent exact snapshots',function()
    populate('A');compact('A');local v=D.store('compactionUndo',false).latest;assert(v.afterHistory and v.afterArchive);assert(v.afterHistory~=D.get('characters','A',false));eq(#v.afterHistory,3);assert(D.undoCompaction('CONFIRM','A'));eq(#D.history('characters','A'),10)
end)
test('exact recovery rejects change even when digest collides',function()
    populate('A');compact('A');local v=D.store('compactionUndo',false).latest;local digest=D.digest;D.digest=function()return v.after end;D.get('characters','A',false)[1].gold=999
    assert(not D.hasCompactionUndo('A'));assert(not D.undoCompaction('CONFIRM','A'));eq(D.get('characters','A',false)[1].gold,999);D.digest=digest
end)
test('legacy digest-only undo remains supported',function()
    populate('A');compact('A');local v=D.store('compactionUndo',false).latest;v.afterHistory=nil;v.afterArchive=nil;assert(D.undoCompaction('CONFIRM','A'));eq(#D.history('characters','A'),10)
end)
test('partially damaged exact snapshot is refused',function()
    populate('A');compact('A');D.store('compactionUndo',false).latest.afterArchive=nil;assert(not D.undoCompaction('CONFIRM','A'))
end)
-- Error containment and revival.
ns=nsnew();loadmod(ns,'CallbackGuards');loadmod(ns,'SafetyNet');loadmod(ns,'ClientValues')
test('reporting failure cannot escape guard or block failure count',function()
    ns.PrintRaw=function()error('reporter')end;ns.startingModule='A';local f=ns:Guard('bad',function()error('fault')end);ns.startingModule=nil
    for _=1,3 do assert(pcall(f))end;assert(ns.featureStopped.A);eq(ns.featureErrors.A,3);ns.PrintRaw=noop
end)
test('secret thrown error never stringifies payload',function()
    local s=setmetatable({}, {__tostring=function()error('unsafe stringify')end});local orig=issecretvalue;issecretvalue=function(v)return v==s end
    local f=ns:Safe('secret',function()error(s)end);assert(pcall(f));assert(ns.errors[#ns.errors]:find('<hidden>',1,true));issecretvalue=orig
end)
test('error object with failing tostring is isolated',function()
    local s=setmetatable({}, {__tostring=function()error('unreadable')end});local f=ns:Safe('object',function()error(s)end);assert(pcall(f));assert(ns.errors[#ns.errors]:find('unreadable error',1,true))
end)
test('failed initializer cannot be revived as if fully loaded',function()
    ns.initializationFailures={startup=true};ns.featureStopped.startup=true;assert(not ns:ReviveFeature('startup'));assert(ns.featureStopped.startup);assert(not ns:ReviveCommand('startup'))
end)
test('revive all leaves failed initialization stopped while reviving healthy modules',function()
    ns.featureStopped.other=true;assert(ns:ReviveCommand('all'));assert(ns.featureStopped.startup);assert(not ns.featureStopped.other)
end)
test('error group retains bounded unique places',function()
    local e;for i=1,100 do e=ns.NoteErrorGroup('unique'..i,'Fixture.lua:19: group')end;eq(e.count,100);eq(#e.placeList,64)
end)
test('error display length is bounded',function()eq(#ns.ErrorText(string.rep('x',5000)),2048)end)
test('safe boolean preserves false but rejects numeric and string substitutes',function()
    local f={GetValue=function()return false end};eq(ns.SafeBool(f,'GetValue'),false);f.GetValue=function()return 0 end;eq(ns.SafeBool(f,'GetValue'),nil);f.GetValue=function()return 'true'end;eq(ns.SafeBool(f,'GetValue'),nil)
end)
-- Shared UI and public Starcut API, no actual protected mutation.
ns=nsnew();loadmod(ns,'NextRuntime');R=ns.nextRuntime;excerpt(ns,'ClientValues','function ns.LayoutNumber','-- Common object-kind check');excerpt(ns,'Lists','function ns.WindowDimension','-- A corner to drag')
local function widget()return {IsForbidden=function()return false end,IsProtected=function()return false end,SetSize=function(self,w,h)self.w=w;self.h=h end,CreateTexture=noop,GetRegions=noop}end
test('saved size is not applied during combat',function()ns.root.listSize={test={800,600}};local w=widget();combat=true;assert(not ns:KeepSize(w,'test',100,100));eq(w.w,nil);combat=false;assert(ns:KeepSize(w,'test',100,100));eq(w.w,800)end)
test('saved size is not applied to protected frame',function()local w=widget();w.IsProtected=function()return true end;assert(not ns:KeepSize(w,'test',100,100));eq(w.w,nil)end)
test('saved size rejects metatable-backed entries without changing geometry',function()ns.root.listSize={test=setmetatable({},{__index=function()error('lookup')end})};local w=widget();assert(not ns:KeepSize(w,'test',100,100));eq(w.w,nil)end)
test('saved size ignores restricted table',function()ns.root.listSize.test=hidden;local w=widget();assert(not ns:KeepSize(w,'test',100,100));eq(w.w,nil)end)
excerpt(ns,'Skin','function ns:Tr(text)','-- Which language');ns.seenStrings={};ns.L={hello='translated'}
test('translation leaves hidden value untouched without indexing it',function()eq(ns:Tr(hidden),hidden);eq(next(ns.seenStrings),nil);eq(ns:Tr('hello'),'translated')end)
loadmod(ns,'API');ns.Yes=function(v)return v~=hidden and v and true or false end
local calls=0;ns.StarcutWindow=function()calls=calls+1 end
local function flush()local f=frames[#frames];f.scripts.OnEvent(f,'PLAYER_REGEN_ENABLED')end
test('Starcut reports immediate mutation failure',function()local w=widget();local original=ns.StarcutWindow;ns.StarcutWindow=function()error('failed')end;assert(not ns.api.StarcutSkinWindow(w));ns.StarcutWindow=original end)
test('Starcut refuses deferred frame that becomes forbidden',function()local w=widget();combat=true;assert(ns.api.StarcutSkinWindow(w));w.IsForbidden=function()return true end;combat=false;flush();eq(calls,0);eq(ns.apiStarcutWaiting(),0)end)
test('Starcut queue has a hard bound and flushes without replay',function()local w=widget();combat=true;for _=1,128 do assert(ns.api.StarcutSkinWindow(w))end;assert(not ns.api.StarcutSkinWindow(w));eq(ns.apiStarcutWaiting(),128);flush();eq(calls,0);combat=false;flush();eq(calls,128);flush();eq(calls,128)end)
-- Report generation through the actual benchmark service.
ns=nsnew();ns.version='14.5.0';ns.api.RegisterCommand=noop;ns.ConflictFor=noop;ns.LegacyTimerCount=function()return 7 end
function GetBuildInfo()return '1.60.1','test','date',16001 end
function GetLocale()return 'enUS'end
function GetFramerate()return 60 end
for _,n in ipairs({'NextRuntime','NextGathering','NextEconomy','NextAPI','RoadmapCore','ReleaseDiagnostics'})do loadmod(ns,n)end
R=ns.nextRuntime;local P=ns.releaseDiagnostics
local copied;ns.ShowCopyBox=function(_,s)copied=s end
test('report export unavailable before completed session',function()assert(not P.export());eq(copied,nil)end)
test('session captures legacy timer count and addon version',function()assert(P.start(30,5));step(30);local x=assert(P.result());eq(x.metrics.legacyTimers.mean,7);eq(x.addonVersion,'14.5.0')end)
test('report lines deterministic, independent and include sampling interval',function()local a=P.reportLines();local b=P.reportLines();eq(table.concat(a,'\n'),table.concat(b,'\n'));assert(a[1]:find('14.5.0',1,true));assert(a[1]:find('5s',1,true));a[1]='changed';assert(P.reportLines()[1]~='changed')end)
test('report export copies only when out of combat',function()combat=true;assert(not P.export());eq(copied,nil);combat=false;assert(P.export());assert(copied:find('legacyTimers',1,true))end)
print(total..' platinum tests passed')
