local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local frame=CreateFrame("Frame")
local owners,order,events={}, {}, {}
-- Only active subscriptions are cached. Replacing a handler invalidates the
-- route, while an in-flight delivery keeps its old array until it returns.
local routes={}
local spare={}
-- FIFO per priority. Sequence numbers survive priority changes. New work
-- submitted by a callback first becomes eligible on the next frame.
local first,last={},{}
local turn,draining=0,false
local function wait(j)
    return math.max(0,turn-j.born-(draining and 1 or 0))
end
local jobMeta={__index=function(j,k) if k=="wait" then return wait(j) end end}
-- Slots one and two hold links. Keep named job fields in the small hash allocation.
local function detach(j)
    local rank,a,b=j.rank,j[1],j[2]
    if a then a[2]=b else first[rank]=b end
    if b then b[1]=a else last[rank]=a end
    j[1],j[2]=false,false
end
local function insert(j,rank)
    local a,b=last[rank],false
    -- Only replacement with a new priority can insert before the tail.
    while a and a.seq>j.seq do b,a=a,a[1] end
    j.rank,j[1],j[2]=rank,a or false,b
    if a then a[2]=j else first[rank]=j end
    if b then b[1]=j else last[rank]=j end
end
local function choose(cutoff)
    local a,b,c=first[1],first[2],first[3]
    -- An aged head competes with urgent work in original enqueue order.
    local oldest=turn-13
    if b and b.born<=oldest and (not a or b.seq<a.seq) then a=b end
    if c and c.born<=oldest and (not a or c.seq<a.seq) then a=c end
    if a and a.seq<=cutoff then return a end
    if b and b.seq<=cutoff then return b end
    if c and c.seq<=cutoff then return c end
end
local function recycle(job)
    job.owner,job.label,job.callback=nil,nil,nil
    if #spare<48 then spare[#spare+1]=job end
end
local seq=0
F.runtime={frame=frame, owners=owners, pending=0, events=0, executed=0, replaced=0}
local R=F.runtime
R.peak,R.cancelled,R.rejected,R.rebuilt,R.reused=0,0,0,0,0

function R.register(name, spec)
    assert(not owners[name],"duplicate owner")
    local o={name=name,spec=spec,jobs={},listeners={},state="Registered",epoch=0,runs=0,merged=0,cancelled=0,deliveries=0}
    owners[name]=o
    order[#order+1]=o
    return o
end
local function valid(o,epoch)
    return o and o.epoch==epoch and (o.state=="Active" or o.state=="Starting")
end
local function remove(j)
    detach(j)
    j.owner.jobs[j.label]=nil
    R.pending=R.pending-1
    if R.pending==0 then frame:SetScript("OnUpdate",nil) end
end
local function discard(o,j)
    remove(j)
    recycle(j)
    R.cancelled=R.cancelled+1
    o.cancelled=o.cancelled+1
end
function R.cancel(o,key)
    if key~=nil then
        local j=o.jobs[key]
        if j then discard(o,j) end
    else
        for _,j in pairs(o.jobs) do discard(o,j) end
    end
end
function R.stop(o,reason)
    if o.state=="Stopping" or o.unsafe then return end
    if o.state~="Active" and o.state~="Starting" then return end
    o.state="Stopping"
    o.epoch=o.epoch+1
    R.cancel(o)
    if R.quietOwner then R.quietOwner(o) end   -- (17.0 speed) its shared tickers stop with it
    for event in pairs(o.listeners) do
        local list=events[event]
        routes[event],o.listeners[event],list[o]=nil,nil,nil
        if not next(list) then
            if event:sub(1,1)~="@" then pcall(frame.UnregisterEvent,frame,event) end
            events[event]=nil
        end
    end
    if o.spec.stop and not F.try(o.name,"cleanup",o.spec.stop,o) then o.unsafe=true end
    o.state=(o.unsafe or reason=="Failed") and "Failed" or (reason or "Suspended")
    if o.state=="Failed" then o.failures=(o.failures or 0)+1 end
end
local function run(o,operation,fn,...)
    if not F.try(o.name,operation,fn,...) then
        R.stop(o,"Failed")
        return false
    end
    return true
end
-- (17.0 speed) While a cost measurement is active (R.measure), each handler's time is added to its owner.
-- Not measuring, delivery takes the plain path above: no clock read at all.
local function timed(o,operation,fn,...)
    local at=F.client.number(debugprofilestop)
    local ok=run(o,operation,fn,...)
    local finish=at and F.client.number(debugprofilestop)
    if finish and finish>=at then
        o.spent=(o.spent or 0)+(finish-at)
        o.timed=(o.timed or 0)+1
    end
    return ok
end
R.timed=timed
function R.start(o)
    if o.state=="Active" then return true end
    if o.unsafe or o.state=="Starting" or o.state=="Stopping" then return false end
    if (F.safe or R.loading and o.spec.world) and not o.spec.essential then o.state="Dormant" return false end
    o.state="Starting"
    o.starts=(o.starts or 0)+1
    o.epoch=o.epoch+1
    if not run(o,"startup",o.spec.start,o) or o.state~="Starting" then return false end
    o.state="Active"
    return true
end
function R.reconcile()
    for _,o in ipairs(order) do
        if not o.spec.essential then
            if F.safe or R.loading and o.spec.world or not o.spec.wanted() then
                R.stop(o,"Dormant")
                if o.state=="Registered" then o.state="Dormant" end
            elseif o.state~="Failed" then R.start(o) end
        end
    end
end
R.registration={}
-- Keep subscriptions and delivery routes separate. A client can drop an
-- event while the Lua listener still exists. Repair at world entry. Never register from a write guard.
local function probe()
    return frame.IsEventRegistered
end
local hadProbe=false
local function inspector()
    local ok,fn=pcall(probe)
    if not ok or F.client.hidden(fn) then return false end
    if fn==nil and not hadProbe then return nil end
    if type(fn)~="function" then return false end
    hadProbe=true
    return fn
end
local function verified(event)
    local fn=inspector()
    return fn==nil or fn~=false and F.client.get(fn,frame,event)==true
end
function R.observing(event)
    return R.registration[event]==true and events[event]~=nil and verified(event)
end
-- A dropped combat edge may leave a cached listener looking healthy. Check
-- only on the control path. Unit updates never need a registration query.
function R.combatReady()
    local fn=inspector()
    if fn==nil then return true end
    if fn and F.client.get(fn,frame,"PLAYER_REGEN_DISABLED")==true
        and F.client.get(fn,frame,"PLAYER_REGEN_ENABLED")==true then return true end
    local c=F.client
    if c.transitions~=false then
        c.transitions=false
        c.boundary=c.boundary+1
        local t=F.trial
        if t and t.run then t.run.gap=true end
        R.emit("@combatUnavailable")
    end
    return false
end
function R.hasInspector()
    return not not inspector()
end
local function register(event)
    local ok,accepted=pcall(frame.RegisterEvent,frame,event)
    local good=ok and not F.client.hidden(accepted) and (accepted==true or accepted==nil)
    if good and not verified(event) then
        good=false
        pcall(frame.UnregisterEvent,frame,event)
    end
    R.registration[event]=good
    if good then F.health.missing[event]=nil
    else F.health.missing[event]=true end
    return good
end
function R.ensure(o,event,fn)
    if not o.listeners[event] then return R.on(o,event,fn) end
    if R.registration[event] and verified(event) then return true end
    return register(event)
end
-- A reader table is only for payload-free, priority-one unit reads.
-- Events with identity changes or immediate side effects always use fn.
function R.on(o,event,fn,readers,units,links)
    assert(valid(o,o.epoch))
    if not events[event] then
        if event:sub(1,1)~="@" then
            if not register(event) then return false end
        end
        events[event]={}
    end
    routes[event]=nil
    o.listeners[event]=true
    events[event][o]={owner=o,epoch=o.epoch,callback=fn,readers=readers,units=units,links=links}
    return true
end
function R.emit(event,...)
    -- Feature owners may precede Core in the subscription order.
    if event=="PLAYER_REGEN_DISABLED" or event=="PLAYER_LEAVING_WORLD" or event=="PLAYER_LOGOUT" then
        local c=F.client
        c.boundary=c.boundary+1
        if event=="PLAYER_REGEN_DISABLED" then c.combat=true
        elseif event=="PLAYER_LOGOUT" then c.logout=true
        else c.departing=true end
    elseif event=="PLAYER_REGEN_ENABLED" then F.client.combat=nil end
    local list=events[event]
    if not list then return end
    R.events=R.events+1
    local calls=routes[event]
    if not calls then
        calls={}
        for i=1,#order do
            local sub=list[order[i]]
            if sub then calls[#calls+1]=sub end
        end
        routes[event]=calls
        R.rebuilt=R.rebuilt+1
    end
    local token,checked
    local deliver=R.measuring and timed or run   -- (17.0 speed) timed only while measuring
    for i=1,#calls do
        local sub=calls[i]
        local o=sub.owner
        if valid(o,sub.epoch) and list[o]==sub then
            o.deliveries=o.deliveries+1
            local readers=sub.readers
            if sub.units or readers then
                if not checked then
                    local u=...
                    if not F.client.hidden(u) and type(u)=="string" then token=u end
                    checked=true
                end
                -- Opt-in token-only callbacks never inspect the raw payload.
                -- The public string can be shared by health and raid owners.
                local job=readers and token and o.jobs[token]
                if job and job.rank==1 and readers[token]==job.callback then
                    R.replaced=R.replaced+1
                    o.merged=o.merged+1
                elseif sub.units then
                    -- Ignore unrelated unit IDs before entering the protected
                    -- callback. Linked units change whenever the layout changes.
                    if token and (sub.units[token] or sub.links and sub.links.tokens and sub.links.tokens[token]) then
                        deliver(o,event,sub.callback,event,token)
                    end
                else deliver(o,event,sub.callback,event,...) end
            else deliver(o,event,sub.callback,event,...) end
        end
    end
end
frame:SetScript("OnEvent",function(_,event,...) R.emit(event,...) end)

-- Aggregate session counters only. No arguments, names of units or payloads.
function R.inspect(which)
    local o=owners[which] or order[tonumber(which)]
    if not o then return "Unknown owner. Use /fgui activity list." end
    local pending,subscriptions,wait=0,0,0
    for _,entry in pairs(o.jobs) do
        if entry.owner==o then
            pending=pending+1
            wait=math.max(wait,entry.wait)
        end
    end
    for _,list in pairs(events) do if list[o] then subscriptions=subscriptions+1 end end
    return string.format("%s   /   %s\n%d subscriptions   ·   %d deliveries\n%d jobs   ·   %d combined\n%d cancelled   ·   %d pending\nQueue wait   %d frames   ·   Peak %s",
        o.name,o.state,subscriptions,o.deliveries,o.runs,o.merged,o.cancelled,pending,wait,o.maxCost and string.format("%.3f ms",o.maxCost) or "unknown")
end
-- Session-only owner snapshots exclude callbacks, job labels, event payloads and errors.
local function retryable(o)
    if not o or o.unsafe or o.state~="Failed" or o.spec.essential or F.safe or F.client.locked()
        or not F.writable or F.client.character()~=F.character then return false end
    local ok,wanted=pcall(o.spec.wanted)
    return ok and wanted==true
end
function R.retry(name,epoch)
    local o=owners[name]
    if not retryable(o) or o.epoch~=epoch then return nil,"Module state changed or recovery unavailable." end
    if not R.start(o) then return nil,"Restart failed. Leave the module disabled and check diagnostics." end
    return true
end
function R.stability()
    local report={rows={},failed=0,active=0,pending=R.pending,rejected=0}
    local index={}
    for _,o in ipairs(order) do
        local row={name=o.name,state=o.state,epoch=o.epoch,starts=o.starts or 0,failures=o.failures or 0,
            pending=0,subscriptions=0,wait=0,merged=o.merged,cancelled=o.cancelled,delivered=o.deliveries,
            retry=retryable(o),unsafe=o.unsafe==true}
        if o.state=="Failed" then report.failed=report.failed+1 end
        if o.state=="Active" then report.active=report.active+1 end
        index[o]=row
        report.rows[#report.rows+1]=row
    end
    for _,ok in pairs(R.registration) do if not ok then report.rejected=report.rejected+1 end end
    for o,r in pairs(index) do
        for _,job in pairs(o.jobs) do
            r.pending=r.pending+1
            r.wait=math.max(r.wait,wait(job))
        end
    end
    for _,list in pairs(events) do
        for owner in pairs(list) do index[owner].subscriptions=index[owner].subscriptions+1 end
    end
    table.sort(report.rows,function(a,b)
        if (a.state=="Failed")~=(b.state=="Failed") then return a.state=="Failed" end
        if a.failures~=b.failures then return a.failures>b.failures end
        if a.pending~=b.pending then return a.pending>b.pending end
        if a.delivered~=b.delivered then return a.delivered>b.delivered end
        return a.name<b.name
    end)
    return report
end
function R.names()
    local names={}
    for i,o in ipairs(order) do names[i]=o.name end
    return names
end
local measurements={steps=0,unknown=0,peak=0,wait=0,deferred=0,over=0}
R.measurements=measurements
-- A manual snapshot has no listeners or polling. Keep only public module names
-- and counts. No event arguments, callback references, player identity or labels.
function R.snapshot()
    local v={at=F.client.number(GetTime),login=F.health.loginMS,created=F.ui.created,
        pending=R.pending,peak=R.peak,executed=R.executed,merged=R.replaced,
        cancelled=R.cancelled,rejected=R.rejected,reused=R.reused,pooled=#spare,
        rebuilt=R.rebuilt,deferred=R.measurements.deferred,wait=R.measurements.wait,
        active=0,subscriptions=0,delivered=0,modules={}}
    for _,o in ipairs(order) do
        if o.state=="Active" then v.active=v.active+1 end
        for _ in pairs(o.listeners) do v.subscriptions=v.subscriptions+1 end
        v.delivered=v.delivered+o.deliveries
        v.modules[o.name]={delivered=o.deliveries,jobs=o.runs,merged=o.merged,cancelled=o.cancelled}
    end
    return v
end
local totals={"executed","merged","cancelled","rejected","reused","rebuilt","created","delivered","deferred"}
function R.compare(current,base,sort)
    local out={rows={}}
    if base and current.at and base.at and current.at>=base.at then out.elapsed=current.at-base.at end
    for _,key in ipairs(totals) do out[key]=current[key]-(base and base[key] or 0) end
    for name,sample in pairs(current.modules) do
        local row={name=name}
        local old=base and base.modules[name]
        for k,value in pairs(sample) do row[k]=value-(old and old[k] or 0) end
        if row.delivered+row.jobs+row.merged+row.cancelled>0 then
            out.rows[#out.rows+1]=row
        end
    end
    local key=sort=="jobs" and "jobs" or sort=="merged" and "merged" or "delivered"
    table.sort(out.rows,function(a,b)
        if a[key]~=b[key] then return a[key]>b[key] end
        return a.name<b.name
    end)
    return out
end
function R.allowance()
    local v=F.current
    local expanded=v and v.workBudget=="Expanded"
    local fps=v and v.targetFPS or 60
    return math.min(1,(expanded and 50 or 25)/fps),expanded and 8 or 4
end
function R.budgetReport()
    local ms,limit=R.allowance()
    local m=measurements
    local longest=m.steps>0 and string.format("%.3f ms",m.peak) or "unknown"
    return string.format("Queue target %.3f ms / up to %d steps\nLongest observed step %s\n%d timed / %d unmeasured / %d over target\n%d deferred batches / longest wait %d frames",
        ms,limit,longest,m.steps,m.unknown,m.over,m.deferred,m.wait)
end
-- Keep costs for at most eight recent job labels per owner. Never retain
-- arguments, callbacks, cast names or other gameplay payloads here.
local function remember(j,cost)
    local o=j.owner
    if not o.costs then o.costs,o.byLabel={},{} end
    local entry=o.byLabel[j.label]
    if not entry then
        o.position=(o.position or 0)%8+1
        entry=o.costs[o.position]
        if entry then o.byLabel[entry.label]=nil
        else entry={} o.costs[o.position]=entry end
        entry.label=j.label
        o.byLabel[j.label]=entry
    end
    entry.cost=cost
    o.maxCost=math.max(o.maxCost or 0,cost)
end
local function tick()
    local budget,limit=R.allowance()
    local start=F.client.number(debugprofilestop)
    local nextBatch,m=seq,measurements
    if not start then limit=1 end
    turn,draining=turn+1,true
    for n=1,limit do
        local j=choose(nextBatch)
        if not j then break end
        local at=start and F.client.number(debugprofilestop)
        local estimate=n>1 and j.owner.byLabel and j.owner.byLabel[j.label]
        -- A running callback cannot be preempted. Always allow the first
        -- step, then defer work unlikely to fit in the remaining allowance.
        if n>1 and (not at or at<start or at-start+(estimate and estimate.cost or 0)>budget) then
            m.deferred=m.deferred+1
            break
        end
        local elapsed=turn-j.born-1
        remove(j)
        if valid(j.owner,j.epoch) then
            R.executed=R.executed+1
            j.owner.runs=j.owner.runs+1
            m.wait=math.max(m.wait,elapsed)
            run(j.owner,j.label,j.callback)
            local finish=at and F.client.number(debugprofilestop)
            if not finish or at<start or finish<at then
                m.unknown=m.unknown+1
                if F.profiler.current then F.profiler.job(j.owner,elapsed,nil) end
                recycle(j)
                break
            end
            local cost=finish-at
            if F.profiler.current then F.profiler.job(j.owner,elapsed,cost) end
            if R.measuring then j.owner.spent=(j.owner.spent or 0)+cost j.owner.timed=(j.owner.timed or 0)+1 end   -- (17.0 speed)
            remember(j,cost)
            m.steps,m.peak=m.steps+1,math.max(m.peak,cost)
            if finish-start>=budget then
                if finish-start>budget then m.over=m.over+1 end
                if R.pending>0 then m.deferred=m.deferred+1 end
                recycle(j)
                break
            end
        end
        recycle(j)
    end
    draining=false
end
function R.schedule(o,key,priority,fn)
    if not valid(o,o.epoch) then return false end
    if priority==0 then return run(o,key,fn) end
    if priority~=1 and priority~=2 and priority~=3 then return false end
    local prev=o.jobs[key]
    if prev then
        prev.callback=fn
        if prev.rank~=priority then detach(prev) insert(prev,priority) end
        R.replaced=R.replaced+1
        o.merged=o.merged+1
        return true
    end
    if R.pending>=128 then
        R.rejected=R.rejected+1
        F.issue(o.name,"queue capacity")
        return false
    end
    seq=seq+1
    local j=spare[#spare]
    if j then
        spare[#spare]=nil
        R.reused=R.reused+1
    else j=setmetatable({false,false},jobMeta) end
    j.owner,j.label,j.callback=o,key,fn
    j.seq,j.epoch,j.born=seq,o.epoch,turn
    insert(j,priority)
    o.jobs[key]=j
    R.pending=R.pending+1
    R.peak=math.max(R.peak,R.pending)
    local recording=F.profiler and F.profiler.current
    if recording then recording.depth=math.max(recording.depth or 0,R.pending) end
    if R.pending==1 then frame:SetScript("OnUpdate",tick) end
    return true
end
-- (17.0 speed) One redraw per frame per unit. A big pull can bring a unit's health, power, auras and threat many
-- times in one frame: R.mark(o, unit, kind, fn) marks "kind" of "unit" dirty, and the queue's one shared next-frame
-- pass (tick above) runs fn once. More marks before then only replace fn. Returns false when it cannot queue:
-- the caller then draws at once, as before. Cast start and stop never come here: they stay immediate.
R.coalesced=0
local function dirtyKey(unit,kind) return kind and kind.."/"..unit or unit end
function R.isDirty(o,unit,kind)
    return type(unit)=="string" and o.jobs[dirtyKey(unit,kind)]~=nil
end
function R.mark(o,unit,kind,fn)
    if type(unit)~="string" or type(fn)~="function" then return false end
    local key=dirtyKey(unit,kind)
    local was=o.jobs[key]~=nil
    if not R.schedule(o,key,1,fn) then return false end
    if was then R.coalesced=R.coalesced+1 end
    return true
end

-- (17.0 speed) One shared ticker for periodic work: R.every(name, seconds, fn [, owner]) runs fn(waited) every
-- `seconds`; the same name again replaces it and starts its wait again; R.quiet(name) stops it. One driver frame,
-- whose OnUpdate is set only while a job is registered. Nothing here listens for a fight: the jobs keep going in
-- combat. A job tied to an owner runs as that owner (a failure stops the owner, and the owner's stop removes its
-- jobs); a job without one is dropped when it fails.
local pulse=CreateFrame("Frame")
local tickers,ring={},{}
R.pulse,R.tickers=pulse,tickers
local ticking=false
local function compact()
    local n=0
    for i=1,#ring do
        local t=ring[i]
        if tickers[t.name]==t then n=n+1 ring[n]=t end
    end
    for i=#ring,n+1,-1 do ring[i]=nil end
    if n==0 then pulse:SetScript("OnUpdate",nil) end
end
local function beat(_,dt)
    if not F.finite(dt) or dt<0 then return end
    ticking=true
    local count=#ring
    for i=1,count do
        local t=ring[i]
        if tickers[t.name]==t then
            t.waited=t.waited+dt
            if t.waited>=t.every-1e-9 then
                local waited=t.waited
                t.waited=0
                local o=t.owner
                local ok
                if o then ok=(R.measuring and timed or run)(o,"sample",t.fn,waited)
                else
                    local at=R.measuring and F.client.number(debugprofilestop)
                    ok=F.try("Runtime","sample",t.fn,waited)
                    local finish=at and F.client.number(debugprofilestop)
                    if finish and finish>=at then t.spent=(t.spent or 0)+(finish-at) t.timed=(t.timed or 0)+1 end
                end
                if not ok and tickers[t.name]==t then tickers[t.name]=nil end
            end
        end
    end
    ticking=false
    compact()
end
function R.every(name,seconds,fn,o)
    assert(type(name)=="string" and F.finite(seconds) and seconds>=0 and type(fn)=="function","invalid ticker")
    if o and not valid(o,o.epoch) then return false end
    local t={name=name,every=seconds,fn=fn,owner=o,waited=0}
    tickers[name]=t
    ring[#ring+1]=t
    if not ticking then compact() end
    pulse:SetScript("OnUpdate",beat)
    return true
end
function R.quiet(name)
    if not tickers[name] then return false end
    tickers[name]=nil
    if not ticking then compact() end
    return true
end
function R.quietOwner(o)
    for name,t in pairs(tickers) do if t.owner==o then R.quiet(name) end end
end

-- (17.0 speed) Cost measurement: R.measure(true) starts timing every owner's handlers, queued jobs and tickers
-- (debugprofilestop around each); R.measure(false) stops. Not measuring costs nothing: no clock is read. R.costs()
-- lists the last measurement, heaviest first: {name, ms, calls}.
function R.measure(on)
    if on and not R.measuring then
        for _,o in ipairs(order) do o.spent,o.timed=0,0 end
        for _,t in pairs(tickers) do t.spent,t.timed=0,0 end
        R.measuredFrom=F.client.number(GetTime)
        R.measuredFor=nil
    elseif not on and R.measuring then
        local now=F.client.number(GetTime)
        if now and R.measuredFrom and now>=R.measuredFrom then R.measuredFor=now-R.measuredFrom end
    end
    R.measuring=on and true or nil
end
function R.costs()
    local rows={}
    for _,o in ipairs(order) do
        if (o.timed or 0)>0 then rows[#rows+1]={name=o.name,ms=o.spent or 0,calls=o.timed} end
    end
    for name,t in pairs(tickers) do
        if not t.owner and (t.timed or 0)>0 then rows[#rows+1]={name=name,ms=t.spent or 0,calls=t.timed} end
    end
    table.sort(rows,function(a,b)
        if a.ms~=b.ms then return a.ms>b.ms end
        return a.name<b.name
    end)
    return rows
end
-- (end 17.0 speed)
