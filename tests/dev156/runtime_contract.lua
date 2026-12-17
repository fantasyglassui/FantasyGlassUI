-- Actual runtime module with deterministic event and clock mocks.
local count=0
local function test(name,fn) fn();count=count+1;print('PASS runtime: '..name) end
local function fixture()
 local ns, f, now = {}, {scripts={},registered={},registers=0,unregisters=0}, 0
 function f:SetScript(k,v) self.scripts[k]=v end
 function f:RegisterEvent(k) self.registers=self.registers+1;self.registered[k]=true end
 function f:UnregisterEvent(k) self.unregisters=self.unregisters+1;if self.fail then return false end;self.registered[k]=nil end
 function CreateFrame()return f end
 function GetTime()return now end
 function debugprofilestop()return now*1000 end
 function InCombatLockdown()return false end
 assert(loadfile('FantasyGlassUI/NextRuntime.lua'))('FantasyGlassUI',ns)
 local function emit(k,...) f.scripts.OnEvent(f,k,...) end
 return ns.nextRuntime,f,emit,ns,function(t)now=t end
end
test('failed unregister revokes callback and retries without leaking state',function()
 local R,f,emit=fixture();local hits=0;local c=assert(R.subscribe('x','TEST_EVENT',function()hits=hits+1 end));emit('TEST_EVENT');assert(hits==1);f.fail=true;assert(not c());emit('TEST_EVENT');assert(hits==1);local l=R.lifecycle();assert(l.subscriptions==0 and l.callbackRecords==0 and l.events==1);f.fail=false;assert(c());assert(R.lifecycle().events==0);assert(not c())
end)
test('replacement subscriber reuses pending registration',function()
 local R,f,emit=fixture();local old,new=0,0;local a=assert(R.subscribe('a','TEST_EVENT',function()old=old+1 end));f.fail=true;assert(not a());local b=assert(R.subscribe('b','TEST_EVENT',function()new=new+1 end));assert(f.registers==1);assert(a());emit('TEST_EVENT');assert(old==0 and new==1);f.fail=false;assert(b());assert(R.lifecycle().events==0)
end)
test('cancellation during dispatch suppresses removed subscriber',function()
 local R,f,emit=fixture();local b,hits;hits=0;assert(R.subscribe('a','TEST_EVENT',function()b()end));b=assert(R.subscribe('b','TEST_EVENT',function()hits=hits+1 end));emit('TEST_EVENT');assert(hits==0 and R.lifecycle().subscriptions==1)
end)
test('startup cleanup retries failed unregister with callback already revoked',function()
 local R,f,emit,ns=fixture();local cleanup,hits;hits=0;ns.TrackStartupResource=function(_,fn)cleanup=fn end;assert(R.subscribe('a','TEST_EVENT',function()hits=hits+1 end));f.fail=true;assert(not cleanup());emit('TEST_EVENT');assert(hits==0);f.fail=false;assert(cleanup());assert(cleanup());assert(R.lifecycle().events==0)
end)
test('failed subscriber circuit does not interrupt independent subscriber',function()
 local R,f,emit=fixture();local bad,good=0,0;assert(R.subscribe('bad','TEST_EVENT',function()bad=bad+1;error('failure')end));assert(R.subscribe('good','TEST_EVENT',function()good=good+1 end));for i=1,5 do emit('TEST_EVENT')end;assert(bad==3 and good==5);assert(R.reset('bad'));emit('TEST_EVENT');assert(bad==4 and good==6)
end)
test('timer cancellation during callback leaves remaining timer runnable',function()
 local R,f,emit,ns,clock=fixture();local a,hits;hits=0;a=R.every('a',1,function()a()end);local b=R.every('b',1,function()hits=hits+1 end);clock(1);R.tick();assert(hits==1);assert(b());assert(R.lifecycle().jobs==0 and f.scripts.OnUpdate==nil)
end)
print(count..' runtime contract tests passed')
