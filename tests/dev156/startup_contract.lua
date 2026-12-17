-- Actual deferred startup and callback ownership modules; deterministic client mocks.
format=string.format
local count=0
local function test(name,fn) fn();count=count+1;print('PASS startup: '..name) end
local function fixture()
 local ns={db={startupBudget=10,a=true,b=true,c=true},root={},modules={},loaded={},healthOff={},errors={},moduleCost={}}
 local frames,timers={},{}
 function CreateFrame()local f={};function f:RegisterEvent()end;function f:SetScript(k,v)self[k]=v end;frames[#frames+1]=f;return f end
 function InCombatLockdown()return false end
 ns.After=function(_,d,fn)timers[#timers+1]=fn end
 ns.DiagnosticClock=function()return 1 end;ns.PrintRaw=function()end;ns.DiagnosticErrorText=tostring
 for _,f in ipairs({'ClientValues','CallbackGuards','StartupBudget15'})do assert(loadfile('FantasyGlassUI/'..f..'.lua'))('FantasyGlassUI',ns)end
 local function fire()local fn=table.remove(timers,1);assert(fn);fn();return fn end
 return ns,frames,timers,fire
end
local function queue(ns,fn) ns:StartupPlanNow();local m={key='a',fn=fn};ns.startupPending.a=true;ns.StartupQueue(m)end
test('world and regen before login cannot mark startup complete',function()
 local ns,f=fixture();f[#f].OnEvent(f[#f],'PLAYER_ENTERING_WORLD');f[#f].OnEvent(f[#f],'PLAYER_REGEN_ENABLED');assert(ns.startupLaterDone==nil);assert(not ns:StartupRunLater())
end)
test('missing combat API pauses initialization until readable false',function()
 local ns,f,t,fire=fixture();local hits=0;queue(ns,function()hits=hits+1 end);InCombatLockdown=nil;assert(ns:StartupRunLater());assert(hits==0 and #t==1);InCombatLockdown=function()return false end;fire();assert(hits==1 and ns.loaded.a and ns.startupLaterDone)
end)
test('safe mode prevents queued initialization and pending timer work',function()
 local ns,f,t,fire=fixture();local hits=0;queue(ns,function()hits=hits+1 end);ns.safeMode=true;assert(not ns:StartupRunLater());ns.safeMode=false;InCombatLockdown=function()return true end;assert(ns:StartupRunLater());ns.safeMode=true;fire();assert(hits==0 and #ns.startupLater==1)
end)
test('world event supersedes timeout and stale callback cannot start twice',function()
 local ns,f,t,fire=fixture();local hits=0;queue(ns,function()hits=hits+1 end);assert(ns:StartupAfterLogin()==1);f[#f].OnEvent(f[#f],'PLAYER_ENTERING_WORLD');assert(#t==2);fire();assert(hits==0);local old=fire();assert(hits==1 and ns.startupLaterDone);old();assert(hits==1)
end)
test('failed provider sibling rolls back consumer resources in reverse order',function()
 local ns=fixture();local cleaned={};local function resource(k)return function()ns:TrackStartupResource(function()cleaned[#cleaned+1]=k;return true end)end end
 assert(ns:StartFeature({key='a',fn=resource('a')}));ns.loaded.a=true;assert(ns:StartFeature({key='b',requires={'a'},fn=resource('b')}));ns.loaded.b=true;assert(ns:StartFeature({key='c',requires={'b'},fn=resource('c')}));ns.loaded.c=true
 assert(not ns:StartFeature({key='a',fn=function()error('failed sibling')end}));local gone=ns:FinishFeatureStartup();assert(#gone==2 and gone[1]=='c' and gone[2]=='b');assert(table.concat(cleaned,',')=='a,c,b');assert(not ns.loaded.a and not ns.loaded.b and not ns.loaded.c)
end)
print(count..' startup contract tests passed')
