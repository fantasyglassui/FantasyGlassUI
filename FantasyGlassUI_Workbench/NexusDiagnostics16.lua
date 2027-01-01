-- On-demand session measurements. No timers, persistent writes or global profiler resets.
local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
local R,H,B=ns.nextRuntime,ns.roadmap,ns.nexusStorage
local Q={};ns.nexusDiagnostics=Q
local samples={}
local function capture()
    if R.inCombat() then return nil,'outside combat only' end
    local t=H.num(R.ask(GetTime),0,1e12)
    local v=R.lifecycle()
    if not t or not B.plain(v) then return nil,'measurement unavailable' end
    local s={at=t}
    for _,k in ipairs({'calls','ms','errors','jobs','subscriptions','callbackRecords','capacityDenials'}) do
        local n=H.num(v[k],0,1e15)
        if not n or (k~='ms' and n%1~=0) then return nil,'invalid runtime counter' end
        s[k]=n
    end
    local m=H.memory();if B.plain(m) then s.kb=H.num(m.addonKB,0,1e12) end
    s.fps=H.num(R.ask(GetFramerate),0,1000)
    return s
end
function Q.sample(name)
    if not B.id(name) then return nil,'invalid sample name' end
    if not samples[name] and H.count(samples)>=16 then return nil,'sample limit; clear a sample first' end
    local s,e=capture();if not s then return nil,e end
    samples[name]=s;return B.plain(s) and ns.fantasy15.clean(s)
end
function Q.read(name)
    if R.inCombat() or not B.id(name) or not samples[name] then return nil end
    return ns.fantasy15.clean(samples[name])
end
function Q.names()
    local out={};for k in pairs(samples) do out[#out+1]=k end;table.sort(out);return out
end
function Q.clear(name,confirm)
    if R.inCombat() or confirm~='CONFIRM' or not B.id(name) or not samples[name] then return nil,'valid sample and confirmation required' end
    samples[name]=nil;return true
end
function Q.compare(first,second)
    if R.inCombat() or not B.id(first) or not B.id(second) then return nil,'invalid sample or combat' end
    local a,b=samples[first],samples[second];if not a or not b or b.at<=a.at then return nil,'need ordered samples' end
    local r={seconds=b.at-a.at}
    for _,k in ipairs({'calls','ms','errors','capacityDenials'}) do
        if b[k]<a[k] then return nil,'runtime counters reset' end;r[k]=b[k]-a[k]
    end
    for _,k in ipairs({'jobs','subscriptions','callbackRecords','kb','fps'}) do if a[k]~=nil and b[k]~=nil then r[k]=b[k]-a[k] end end
    r.msPerSecond=r.ms/r.seconds;r.callsPerSecond=r.calls/r.seconds
    return r
end

-- Only the reversible roadmap registry is managed here; core switches and saved
-- rules/atlas flags keep their existing lifecycle. Changes last this session.
local pending,serial
serial=0
local D=ns.integrationData
local function moduleSnapshot()
    local m=R.ask(H.modules);if not B.plain(m) or H.count(m)>64 then return nil,'invalid module registry' end
    for k,v in pairs(m) do
        if not H.key(k) or not B.plain(v) or not B.array(v.requires,16) or not ({on=true,off=true,failed=true,['cleanup-failed']=true,starting=true})[v.state] then return nil,'invalid module registry' end
        for _,d in ipairs(v.requires) do if not H.key(d) then return nil,'invalid dependency' end end
    end
    return D.copy(m)
end
local function plan(key,action)
    if R.inCombat() or not H.key(key) or (action~='enable' and action~='disable') then return nil,'invalid action or combat' end
    local m,e=moduleSnapshot();if not m then return nil,e end
    if not m[key] then return nil,'unknown module' end
    local order={}
    if action=='enable' then
        local all,err=H.preflight(key);if not all then return nil,err end
        for _,k in ipairs(all) do if not m[k] then return nil,'registry changed' end;if m[k].state~='on' then order[#order+1]=k end end
    else
        local reverse={};for k,v in pairs(m) do if v.state~='off' and v.state~='failed' then
            for _,d in ipairs(v.requires) do reverse[d]=reverse[d] or {};reverse[d][#reverse[d]+1]=k end
        end end
        local seen,active={},{};local function visit(k)
            if active[k] or m[k].state=='starting' then return false end;if seen[k] then return true end;active[k]=true
            local deps=reverse[k] or {};table.sort(deps);for _,d in ipairs(deps) do if not visit(d) then return false end end
            active[k]=nil;seen[k]=true;if m[k].state~='off' then order[#order+1]=k end;return true
        end
        if not visit(key) then return nil,'module busy or cyclic dependency' end
    end
    return {key=key,action=action,order=order,snapshot=m,root=ns.root,db=ns.db}
end
function Q.modulePreview(key,action)
    pending=nil;local p,e=plan(key,action);if not p then return nil,e end
    serial=serial+1;p.token=serial;p.take=B.newConfirmation();pending=p;return {key=key,action=action,order=D.copy(p.order),token=serial}
end
function Q.moduleCancel() pending=nil end
function Q.moduleCommit(token,confirm)
    local p=pending;if not p or p.token~=token then return nil,'current preview required' end;pending=nil
    if not p.take() or confirm~='CONFIRM' then return nil,'confirmation cancelled or expired' end
    local fresh,e=plan(p.key,p.action);if not fresh then return nil,e end
    if not rawequal(p.root,fresh.root) or not rawequal(p.db,fresh.db) or not D.equal(p.snapshot,fresh.snapshot) or not D.equal(p.order,fresh.order) then return nil,'module state changed; preview again' end
    local result={changed={},complete=true}
    if #p.order==0 then return result end
    if p.action=='enable' then
        -- Use the existing scheduler; do not create a separate monitoring timer.
        local clock,err=R.ask(H.start);if clock~=true then return nil,err or 'roadmap clock unavailable' end
        local ok,err=H.enable(p.key);if not ok then result.complete=false;result.error=err or 'activation failed' end -- luacheck: ignore 411
        local after=moduleSnapshot();if not after then return nil,'module state unavailable after activation' end
        for _,k in ipairs(p.order) do if after[k] and after[k].state=='on' then result.changed[#result.changed+1]=k end end
    else
        for _,k in ipairs(p.order) do
            local ok,err=H.disable(k);if not ok then result.complete=false;result.error=err or 'cleanup failed';result.blocked=k;break end
            result.changed[#result.changed+1]=k
        end
    end
    return result
end
-- Persistent opt-in for first-party Roadmap modules without an existing saved switch.
-- Third-party registrations and rules/atlas retain their own lifecycle.
local startupAllowed={market=true,combat=true}
local startupResult
local function startupOwner()
    if not B.plain(ns.root) or not B.plain(ns.db) or not H.str(ns.profile,32) then return nil,'profile unavailable' end
    local profiles=R.field(ns.root,'profiles')
    if not B.plain(profiles) or not rawequal(R.field(profiles,ns.profile),ns.db) then return nil,'profile changed' end
    return ns.db
end
local function startupRecord()
    local db,e=startupOwner();if not db then return nil,e end
    local raw=rawget(db,'nexusStartupModules');if not R.readable(raw) then return nil,'restricted startup preference' end
    if raw==nil then return {profile=ns.profile,modules={}} end
    local v,err=ns.fantasy15.clean(raw)
    if err or not B.plain(v) or v.profile~=ns.profile or not B.array(v.modules,2) then return nil,'invalid or copied startup preference' end
    local seen={};for _,k in ipairs(v.modules) do if not startupAllowed[k] or seen[k] then return nil,'invalid startup module' end;seen[k]=true end
    return v
end
function Q.startupPreferences()
    return startupRecord()
end
function Q.saveStartupPreference(key,enabled,confirm)
    if R.inCombat() or confirm~='CONFIRM' or not startupAllowed[key] or type(enabled)~='boolean' then return nil,'invalid preference or confirmation' end
    local db,e=startupOwner();if not db then return nil,e end
    local v,err=startupRecord();if not v then return nil,err end
    local set={};for _,k in ipairs(v.modules) do set[k]=true end
    if enabled then
        local order,why=H.preflight(key);if not order then return nil,why end
        for _,k in ipairs(order) do if not startupAllowed[k] then return nil,'dependency requires separate consent' end end
        set[key]=true
    else set[key]=nil end
    local modules={};for k in pairs(set) do modules[#modules+1]=k end;table.sort(modules)
    db.nexusStartupModules={profile=ns.profile,modules=modules};return true
end
function Q.clearStartupPreferences(confirm)
    if R.inCombat() or confirm~='CONFIRM' then return nil,'confirmation required' end
    local db,e=startupOwner();if not db then return nil,e end
    if not R.readable(rawget(db,'nexusStartupModules')) then return nil,'restricted startup preference' end
    db.nexusStartupModules=nil;return true
end
function Q.restoreStartup(confirm)
    if confirm~='CONFIRM' or R.inCombat() or ns.safeMode or ns.oldCopy or not B.plain(ns.root) or not R.readable(rawget(ns.root,'safeMode')) or ns.root.safeMode then return nil,'startup blocked by safety or combat' end
    local v,e=startupRecord();if not v then return nil,e end
    local result={active={},failed={}};startupResult=result
    for _,key in ipairs(v.modules) do
        local order,err=H.preflight(key);local allowed=order~=nil
        if allowed then for _,k in ipairs(order) do
            if not startupAllowed[k] or (ns.healthOff and ns.healthOff[k]) then allowed=false;err='dependency unavailable or disabled';break end
        end end
        if allowed then
            local clock,why=R.ask(H.start)
            if clock~=true then allowed=false;err=why or 'scheduler unavailable'
            else local ok,reason=H.enable(key);allowed=ok==true;err=reason end
        end
        if allowed then result.active[#result.active+1]=key else result.failed[#result.failed+1]={key=key,reason=R.string(err) or 'activation failed'} end
    end
    return D.copy(result)
end
function Q.startupResult() return startupResult and D.copy(startupResult) end
function Q.restoreAfterLogin()
    -- Called once by Core after health checks and normal feature initialization.
    local db=startupOwner();if not db or rawget(db,'nexusStartupModules')==nil then return end
    local result,e=Q.restoreStartup('CONFIRM')
    if not result then H.say('Nexus saved startup skipped: '..(R.string(e) or 'unavailable'))
    elseif #result.failed>0 then H.say('Nexus saved startup: '..#result.failed..' module(s) failed; review modulemanage startup.') end
end
-- Opt-in session budget monitor. Measures only instrumented runtime callbacks.
local budgetMonitor
local function sameOwner(m) return rawequal(m.root,ns.root) and rawequal(m.db,ns.db) and m.profile==ns.profile end
local function counters()
    local t=H.num(R.ask(GetTime),0,1e12);local v=R.lifecycle()
    if not t or not B.plain(v) or not H.num(v.ms,0,1e15) or not H.num(v.calls,0,1e15) then return nil end
    return {at=t,ms=v.ms,calls=v.calls}
end
function Q.stopBudget()
    local m=budgetMonitor;if not m then return false end
    budgetMonitor=nil;local ok,v=pcall(m.cancel);return ok and v==true
end
function Q.startBudget(limit,minutes,confirm)
    if R.inCombat() or confirm~='CONFIRM' or budgetMonitor or not H.num(limit,.1,1000) or not H.num(minutes,1,60) then return nil,'invalid budget, duration or confirmation' end
    local prev=counters();if not prev then return nil,'counters unavailable' end
    local m={root=ns.root,db=ns.db,profile=ns.profile,limit=limit,untilTime=prev.at+minutes*60,prev=prev,streak=0,alerted=false,alerts=0}
    local ok,cancel=pcall(R.every,'nexus:budgetMonitor',30,function()
        if budgetMonitor~=m then return end
        local v=counters();if not sameOwner(m) or not v or v.at>=m.untilTime then Q.stopBudget();return end
        local p=m.prev;m.prev=v
        if R.inCombat() or v.at<=p.at or v.at-p.at>65 or v.ms<p.ms or v.calls<p.calls then m.streak=0;return end
        m.rate=(v.ms-p.ms)/(v.at-p.at)
        if m.rate<=m.limit then m.streak=0;m.alerted=false;return end
        m.streak=m.streak+1
        if m.streak>=2 and not m.alerted and m.alerts<8 then
            local N=ns.nexusWorkbench
            local text=string.format('Runtime budget exceeded: %.1f ms/s (limit %.1f)',m.rate,m.limit)
            local notices=B.section('notices',false)
            for i=1,64 do local key='budget_'..i;if not notices or rawget(notices,key)==nil then if N.addNotice(key,text,2) then m.alerts=m.alerts+1 end;break end end
            -- Inbox full: avoid repeatedly scanning it in this overload episode.
            m.alerted=true
        end
    end,false)
    if not ok or type(cancel)~='function' then return nil,'monitor driver unavailable' end
    m.cancel=cancel;budgetMonitor=m;return true
end
function Q.budgetStatus()
    local m=budgetMonitor;return {active=m~=nil,limit=m and m.limit,rate=m and m.rate,alerts=m and m.alerts or 0,seconds=m and math.max(0,m.untilTime-R.now()) or 0}
end
-- Workspace switches are event-driven, opt-in for this session only. No protected
-- frame changes or inference from combat. Optional paired close-event restoration.
local workspace
local activityEvents={QUEST_DETAIL='quest',QUEST_PROGRESS='quest',QUEST_COMPLETE='quest',TRADE_SKILL_SHOW='craft',BANKFRAME_OPENED='inventory',TAXIMAP_OPENED='travel'}
function Q.stopWorkspace()
    local m=workspace;if not m then return false end
    workspace=nil;local ok=true;for _,cancel in ipairs(m.cancels) do local good,v=pcall(cancel);if not good or v~=true then ok=false end end;return ok
end
local closeEvents={QUEST_FINISHED="quest",TRADE_SKILL_CLOSE="craft",BANKFRAME_CLOSED="inventory",TAXIMAP_CLOSED="travel"}
function Q.startWorkspace(confirm,mode)
    if R.inCombat() or confirm~='CONFIRM' or workspace or (mode~=nil and mode~='restore') then return nil,'confirmation required, invalid mode or already active' end
    local N=ns.nexusWorkbench;local W=ns.fantasy15.workbench
    local initial=R.ask(W.load);if not B.plain(initial) or not W.validate(initial) then return nil,'Studio layout unavailable' end
    local m={root=ns.root,db=ns.db,profile=ns.profile,cancels={},expected=D.copy(initial),initial=D.copy(initial),switches=0,restore=mode=="restore",stack={},restores=0,closed={},pending=false}
    local function refresh()
        m.expected=D.copy(R.ask(W.load));if not m.expected then Q.stopWorkspace();return end
        if type(W.refreshVisible)=='function' then R.ask(W.refreshVisible) end
    end
    local function reconcile()
        local top=m.stack[#m.stack];local target=top and top.panels or m.initial
        if not D.equal(m.expected,target) then
            if R.ask(W.save,D.copy(target))~=true then Q.stopWorkspace();return end
            m.restores=m.restores+1;refresh()
        end
        m.context=top and top.context or nil;m.pending=false
    end
    local function onActivity(event)
        if workspace~=m then return end
        if not sameOwner(m) then Q.stopWorkspace();return end
        local closing=closeEvents[event]
        if R.inCombat() then
            if m.restore and closing then
                for i=#m.stack,1,-1 do if m.stack[i].context==closing then table.remove(m.stack,i);m.pending=true;break end end
            end
            return
        end
        local current=R.ask(W.load)
        if not D.equal(current,m.expected) then Q.stopWorkspace();return end
        if m.restore and closing then
            for i=#m.stack,1,-1 do if m.stack[i].context==closing then table.remove(m.stack,i);m.pending=true;break end end
            if m.pending then reconcile() end;return
        end
        if m.restore and m.pending then reconcile();if workspace~=m then return end;current=m.expected end
        if event=='PLAYER_REGEN_ENABLED' then return end
        local context=activityEvents[event];if not context then return end
        local key=B.fetch('workspaces',context);local target=N.loadLayout(key);if not target then return end
        if m.restore then
            for i=#m.stack,1,-1 do if m.stack[i].context==context then table.remove(m.stack,i);break end end
            m.stack[#m.stack+1]={context=context,panels=D.copy(target.panels)}
        end
        if D.equal(current,target.panels) then m.context=context;return end
        if N.activateWorkspace(context,'CONFIRM') then
            m.switches=m.switches+1;m.context=context;refresh()
        elseif m.restore then Q.stopWorkspace() end
    end
    local function subscribe(event)
        local ok,cancel=pcall(R.subscribe,'nexus:workspace:'..event,event,onActivity)
        if ok and type(cancel)=='function' then m.cancels[#m.cancels+1]=cancel;return true end
    end
    if m.restore then
        -- Never switch a context unless its close event was successfully registered.
        if not subscribe('PLAYER_REGEN_ENABLED') then return nil,'combat recovery event unavailable' end
        for event,context in pairs(closeEvents) do if subscribe(event) then m.closed[context]=true end end
    end
    local opened=0
    for event,context in pairs(activityEvents) do
        if (not m.restore or m.closed[context]) and subscribe(event) then opened=opened+1 end
    end
    if opened==0 then for _,cancel in ipairs(m.cancels) do pcall(cancel) end;return nil,'activity events unavailable' end
    workspace=m;return true
end
function Q.workspaceStatus()
    local m=workspace;return {active=m~=nil,events=m and #m.cancels or 0,switches=m and m.switches or 0,context=m and m.context,restore=m and m.restore or false,restores=m and m.restores or 0,pending=m and m.pending or false}
end
