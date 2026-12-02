-- Deterministic lifetime and migration regressions. Simulated hours are not live-client hours.
local ns={root={},db={},api={},PrintRaw=function() end,blocked={total=0}}
local now,combat,frames,loaded,mem=0,false,{},true,100
function GetTime() return now end
function debugprofilestop() return os.clock()*1000 end
function InCombatLockdown() return combat end
function GetFramerate() return 60 end
function GetBuildInfo() return '1.60.1','71037','date',16001 end
function GetLocale() return 'enUS' end
function IsFishingLoot() return true end
function UpdateAddOnMemoryUsage() assert(not combat) end
function GetAddOnMemoryUsage() assert(not combat); return mem end
C_AddOns={GetNumAddOns=function() return 2 end,GetAddOnInfo=function(i) return i==1 and 'FantasyGlassUI' or 'Questie' end,IsAddOnLoaded=function(v) return v==1 or v=='FantasyGlassUI' or (loaded and v==2) end}
function CreateFrame() local f={scripts={},events={}}; function f:SetScript(k,v) self.scripts[k]=v end; function f:RegisterEvent(k) self.events[k]=true end; function f:UnregisterEvent(k) self.events[k]=nil end; frames[#frames+1]=f; return f end
ns.api.RegisterCommand=function() end
ns.ConflictFor=function(_,k) if loaded and k=='questTracker' then return 'Questie' end end
local function load(n) assert(loadfile('FantasyGlassUI/'..n..'.lua'))('FantasyGlassUI',ns) end
for _,n in ipairs({'NextRuntime','NextGathering','NextEconomy','NextAPI','RoadmapCore','FantasySentinel','ReleaseDiagnostics'}) do load(n) end
local R,X,H,G,D=ns.nextRuntime,ns.api.Extensions,ns.roadmap,ns.nextGathering,ns.releaseDiagnostics
local n=0; local function test(name,fn) fn(); n=n+1; print('PASS '..name) end
local function fire(e,...) for _,f in ipairs(frames) do if f.events[e] and f.scripts.OnEvent then f.scripts.OnEvent(f,e,...) end end end
local function step(s) now=now+s; R.tick() end
test('10000 plugin lifecycles release jobs events and profiling records',function()
    local before=R.lifecycle(); local calls=0
    collectgarbage('collect'); local heap=collectgarbage('count')
    for i=1,10000 do
        local p=assert(X.RegisterPlugin('cycle','1'))
        local cancel=assert(p.Subscribe('e'..i,'PLAYER_ENTERING_WORLD',function() calls=calls+1 end)); assert(p.Every('t'..i,.05,function() calls=calls+1 end))
        fire('PLAYER_ENTERING_WORLD'); step(1); assert(cancel()); assert(not cancel()); assert(p.Dispose()); assert(not p.Dispose())
    end
    local after=R.lifecycle(); assert(calls==20000 and after.calls-before.calls==20000); for _,k in ipairs({'jobs','events','subscriptions','callbackRecords'}) do assert(after[k]==before[k],k) end
    assert(#X.ListPlugins()==0 and not frames[1].scripts.OnUpdate and next(frames[1].events)==nil)
    collectgarbage('collect'); local growth=collectgarbage('count')-heap; print(('Mock GC heap delta %.2f KB after 10000 cycles (not WoW memory)'):format(growth)); assert(growth<256)
end)
test('shared callback key retains circuit while another subscription remains',function()
    local f=function() error('intentional') end; local a=assert(R.subscribe('shared','PLAYER_ENTERING_WORLD',f)); local b=assert(R.subscribe('shared','PLAYER_REGEN_ENABLED',f)); fire('PLAYER_ENTERING_WORLD'); fire('PLAYER_REGEN_ENABLED'); fire('PLAYER_ENTERING_WORLD'); assert(R.stats().shared.disabled); a(); assert(R.stats().shared.disabled); b(); assert(not R.stats().shared)
end)
test('callback may cancel itself while dispatching',function()
    local off; off=assert(R.subscribe('self','PLAYER_ENTERING_WORLD',function() off() end)); fire('PLAYER_ENTERING_WORLD'); assert(R.lifecycle().subscriptions==0 and not R.stats().self)
    local stop; stop=R.every('selftimer',1,function() stop() end); step(1); assert(R.lifecycle().jobs==0 and not R.stats().selftimer)
end)
test('four simulated hours bounded metrics and no residual scheduler work',function()
    assert(D.start(14400,5)); assert(not D.start(60,5)); local before=R.lifecycle(); for i=1,2880 do combat=i%2==0; mem=100+i/100; step(5) end; combat=false
    local v=assert(D.result()); assert(v.samples==2881 and v.elapsed==14400 and v.metrics.fps.mean==60 and v.memorySkipped==1440); assert(v.metrics['memory:totalMeasuredKB'].count==1441); assert(v.metrics['memory:totalMeasuredKB'].change>0 and v.metrics['memory:totalMeasuredKB'].change<30); assert(R.lifecycle().jobs==before.jobs-1 and not frames[1].scripts.OnUpdate); assert(not D.stop())
end)
test('missing memory and combat start fail safely; no zero substitution',function()
    local f=GetAddOnMemoryUsage; GetAddOnMemoryUsage=nil; combat=true; assert(not D.start(60,5)); combat=false; assert(D.start(30,5)); for i=1,6 do step(5) end; local v=D.result(); assert(v.memorySkipped==7 and not v.metrics['memory:totalMeasuredKB']); GetAddOnMemoryUsage=f
end)
test('conflict snapshot distinguishes loaded and absent addons',function()
    ns.db.questTracker=true; loaded=true; local a=D.addons(); assert(#a.loaded==2 and #a.knownConflicts==1 and a.knownConflicts[1].addon=='Questie'); loaded=false; a=D.addons(); assert(#a.loaded==1 and #a.knownConflicts==0); local c=C_AddOns; C_AddOns=nil; assert(not D.addons()); C_AddOns=c
end)
test('corrupt fishing storage and newer schemas retained',function()
    local saved=ns.root; for _,v in ipairs({'corrupt',{version=2,maps={},sessions={}},{version=1,maps='bad',sessions={}}}) do ns.root={nextFishing=v}; assert(not G.start()); assert(ns.root.nextFishing==v) end; ns.root=saved
end)
test('roadmap and fantasy schema refusal preserves data',function()
    local saved=ns.root; ns.root={roadmap14={version=2,secretRecord=123}}; assert(not H.store('settings') and ns.root.roadmap14.secretRecord==123); ns.root.roadmap14={version=1,fantasy15={schema=2,records={12}}}; assert(not ns.fantasy15.store('settings') and ns.root.roadmap14.fantasy15.records[1]==12); assert(D.storage().fantasy=='unsupported'); ns.root=saved
end)
test('current and fresh schemas are initialized idempotently',function()
    local saved=ns.root; ns.root={}; local s=assert(H.store('settings')); s.mode='light'; assert(H.store('settings')==s and ns.root.roadmap14.version==1); local f=assert(ns.fantasy15.store('flags')); f.atlas=true; assert(ns.fantasy15.store('flags')==f and ns.root.roadmap14.fantasy15.schema==1); assert(G.start()); G.disable(); assert(ns.root.nextFishing.version==1 and D.storage().fishing=='current'); ns.root=saved
end)
test('visual timing only exists during explicit benchmark and reports measured calls',function()
    assert(not ns.VisualProfileBegin); assert(D.start(30,5)); assert(ns.VisualProfileBegin and ns.VisualProfileEnd)
    local t=assert(ns.VisualProfileBegin()); ns.VisualProfileEnd('Starcut follow',t); ns.VisualProfileEnd('Starcut follow',t)
    local v=assert(D.stop()); assert(v.visual['Starcut follow'].calls==2 and v.visual['Starcut follow'].ms>=0); assert(not ns.VisualProfileBegin and not ns.VisualProfileEnd)
end)
test('visual update factor follows existing performance mode without changing profile settings',function()
    H.performance('light'); assert(ns.VisualUpdateFactor()==3); H.performance('normal'); assert(ns.VisualUpdateFactor()==1)
end)
-- Exercise the actual profile initialization and migration functions, with unrelated client services stubbed.
local function coreFunctions()
    local f=assert(io.open('FantasyGlassUI/Core.lua','r')); local code=f:read('*a'); f:close()
    local migrate=assert(code:match('(local BAG_SECTION_KEYS =.-)\n%-%- Said once after login'))
    local init=assert(code:match('(function ns:InitDB%(%).-\nend)\n\nfunction ns:After'))
    local compile=loadstring or _G.load; local fn=assert(compile('local ns=...\n'..migrate..'\n'..init)); fn(ns)
    ns.CharKey=function() return 'Fixture' end; ns.FillDefaults=function(_,p) return p end
end
coreFunctions()
local function init(root) FantasyGlassUIDB=root; ns.db=nil; return ns:InitDB() end
test('profile migration switches untouched legacy flags once; preserves player choice',function()
    local p={bagSecUpgrades=false,bagSecSets=false,bagSecBoE=false,bagSecMats=false,bagSecConsumables=false,bagSecRecipes=false}; local root={profiles={Default=p},chars={Fixture='Default'}}; assert(init(root)==p and p.bagSecUpgrades and p.bagSections1301); p.bagSecUpgrades=false; init(root); assert(not p.bagSecUpgrades); local q={bagSecUpgrades=true,bagSecSets=false}; init({profiles={Default=q},chars={Fixture='Default'}}); assert(q.bagSecSets==false and q.bagSections1301)
end)
test('damaged modern profile containers preserve unrelated records',function()
    local records={version=1,maps={},sessions={}}; local root={profiles='damaged',chars='bad',nextFishing=records}; assert(type(init(root))=='table'); assert(root.nextFishing==records and root.damagedProfiles=='damaged' and root.damagedChars=='bad'); assert(root.profiles.Default==ns.db); assert(init(root)==root.profiles.Default); local q={profiles={Default=42},chars={Fixture='Default'},roadmap14={version=1}}; init(q); assert(q.damagedDefaultProfile==42 and q.roadmap14.version==1)
end)
test('legacy pre-profile data is retained and fresh profile works',function()
    local old={legacySetting=true}; assert(type(init(old))=='table' and old.legacySetting==nil and type(old.beforeProfiles)=='table' and old.beforeProfiles.fields.legacySetting==true); -- (14.0: kept, in one named record)
    assert(type(init(nil))=='table'); assert(type(init({}))=='table')
end)
print(n..' release-readiness tests passed')
