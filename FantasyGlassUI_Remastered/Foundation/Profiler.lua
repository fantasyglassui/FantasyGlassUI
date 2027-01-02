local _,F=...
if F~=_G.FantasyGlassUI17 then return end
local C,R=F.client,F.runtime
local A={}
F.profiler=A
local owner
local function snapshot()
    local base={}
    for name,o in pairs(R.owners) do base[name]={o.deliveries,o.merged,o.cancelled} end
    return base
end
-- One aggregate per owner. Durations use the dispatcher's own observations.
local function bucket(n)
    if n<1 then return 1 elseif n<2 then return 2 elseif n<4 then return 3
    elseif n<8 then return 4 elseif n<12 then return 5 end
    return 6
end
function A.job(o,wait,cost)
    local t=A.current
    if not t then return end
    local row=t.jobs[o.name]
    if not row then
        row={count=0,unknown=0,wait=0,peak=0,total=0}
        t.jobs[o.name]=row
    end
    row.delays=row.delays or {0,0,0,0,0,0}
    local slot=bucket(wait)
    row.delays[slot]=row.delays[slot]+1
    if cost and cost>t.budget then row.slow=(row.slow or 0)+1 end
    row.count=row.count+1
    row.wait=math.max(row.wait,wait)
    if cost then
        row.total=row.total+cost
        row.peak=math.max(row.peak,cost)
    else row.unknown=row.unknown+1 end
end
function A.read()
    local t=A.current
    if not t then return A.last end
    local result={elapsed=t.elapsed,frames=t.frames,rows={},over=t.over,limit=t.limit,budget=t.budget,
        timed=0,unknown=0,total=0,wait=0,peak=0}
    if t.frames>0 then
        local seen=0
        for i=1,251 do
            seen=seen+(t.bins[i] or 0)
            if seen>=math.ceil(t.frames*.95) then result.p95=i break end
        end
    end
    for name,o in pairs(R.owners) do
        local b=t.base[name] or {0,0,0}
        local row=t.jobs[name] and F.copy(t.jobs[name]) or {count=0,unknown=0,wait=0,peak=0,total=0}
        row.name=name
        row.delivered,row.merged,row.cancelled=o.deliveries-b[1],o.merged-b[2],o.cancelled-b[3]
        if row.delivered+row.count+row.merged+row.cancelled>0 then
            result.rows[#result.rows+1]=row
            result.total=result.total+row.total
            result.unknown=result.unknown+row.unknown
            result.timed=result.timed+row.count-row.unknown
            result.peak=math.max(result.peak,row.peak)
            result.wait=math.max(result.wait,row.wait)
        end
    end
    result.pressure={depth=t.depth,deferred=R.measurements.deferred-t.defers,
        over=R.measurements.over-t.exceeded}
    return result
end
function A.pressure(result)
    if not result or not result.pressure then return end
    local summary={bins={0,0,0,0,0,0},owners={},analysed=0,slow=0,waiting=0}
    for _,row in ipairs(result.rows) do
        if row.delays and row.count>0 then
            summary.owners[#summary.owners+1]=row
            summary.analysed=summary.analysed+row.count
            summary.slow=summary.slow+(row.slow or 0)
            for i,n in ipairs(row.delays) do summary.bins[i]=summary.bins[i]+n end
        end
    end
    summary.waiting=summary.analysed-summary.bins[1]
    table.sort(summary.owners,function(a,b)
        if a.wait~=b.wait then return a.wait>b.wait end
        if a.count~=b.count then return a.count>b.count end
        return a.name<b.name
    end)
    return summary
end
function A.finish(reason)
    if not A.current then return "No active recording." end
    local result=A.read()
    -- Retain only aggregate frame intervals, never a trace of frame timestamps.
    result.bins=A.current.bins
    result.reason=reason or "Stopped"
    A.previous,A.last=A.last,result
    A.current=nil
    R.stop(owner,"Dormant")
    return "Performance recording stopped."
end
local function update(_,elapsed)
    local t=A.current
    if not t or not F.finite(elapsed) or elapsed<=0 then return end
    t.frames=t.frames+1
    t.elapsed=t.elapsed+elapsed
    local bin=math.min(251,math.max(1,math.ceil(elapsed*1000)))
    t.bins[bin]=(t.bins[bin] or 0)+1
    if elapsed>1/t.limit then t.over=t.over+1 end
    if t.elapsed>=t.duration then A.finish("Complete") end
end
owner=R.register("Profiler",{wanted=function() return A.current~=nil end,
    start=function(o)
        A.frame=A.frame or CreateFrame("Frame")
        A.frame:SetScript("OnUpdate",update)
        R.on(o,"PLAYER_LEAVING_WORLD",function() A.finish("World change") end)
        R.on(o,"@settings",function() A.finish("Settings changed") end)
    end,
    stop=function()
        if A.frame then A.frame:SetScript("OnUpdate",nil) end
        A.current=nil
    end})
function A.begin(seconds)
    if A.current or C.locked() or F.safe then return "Recording unavailable." end
    if seconds~=15 and seconds~=30 and seconds~=60 then return "Choose 15, 30 or 60 seconds." end
    A.current={duration=seconds,base=snapshot(),jobs={},elapsed=0,bins={},frames=0,over=0,
        depth=R.pending,defers=R.measurements.deferred,exceeded=R.measurements.over,
        limit=F.current.targetFPS,budget=R.allowance()}
    if not R.start(owner) then A.current=nil return "Recording unavailable." end
    return "Recording for up to "..seconds.." seconds. Use /fgui profiler to inspect."
end
local cutoffs={8,12,16,22,33,50,100,251}
function A.distribution(result)
    if not result or not result.bins or result.frames==0 then return end
    local out,lo={},1
    for _,hi in ipairs(cutoffs) do
        local count=0
        for i=lo,hi do count=count+(result.bins[i] or 0) end
        out[#out+1]={label=hi==251 and ">100" or lo.."–"..hi,count=count,pct=100*count/result.frames}
        lo=hi+1
    end
    return out
end
function A.clear()
    if A.current then A.finish() end
    A.last,A.previous=nil,nil
end
-- (17.0 speed) The Cost section: memory per Fantasy Glass UI folder (read on request, out of combat), CPU per folder
-- from the game's add-on profiler where the client has one and it is on (memory only otherwise, and said so), and
-- the ten heaviest 17.0 features by the time spent in their handlers, jobs and tickers while a measurement was
-- active (R.measure). Measuring runs only while something holds it: the Runtime report while open, or a cost run.
local T=function(s) return F.T(s) end
local function global(name) return rawget(_G,name) end
local function lookup(fn,namespace,key)
    local f=global(fn)
    if type(f)=="function" then return f end
    return C.method(global(namespace),key)
end
local function folders()
    local list={}
    local count=C.number(lookup("GetNumAddOns","C_AddOns","GetNumAddOns"))
    local info=lookup("GetAddOnInfo","C_AddOns","GetAddOnInfo")
    local loaded=lookup("IsAddOnLoaded","C_AddOns","IsAddOnLoaded")
    if not count or count<0 or count>2000 or type(info)~="function" then return list end
    for i=1,count do
        local name=C.get(info,i)
        if type(name)=="string" and name:sub(1,14)=="FantasyGlassUI" and (type(loaded)~="function" or C.get(loaded,name)) then
            list[#list+1]=name
        end
    end
    table.sort(list)
    return list
end
A.folders=folders
local function memory(out,list)
    local refresh=lookup("UpdateAddOnMemoryUsage","C_AddOns","UpdateAddOnMemoryUsage")
    local read=lookup("GetAddOnMemoryUsage","C_AddOns","GetAddOnMemoryUsage")
    if type(refresh)~="function" or type(read)~="function" then
        out[#out+1]=T("Memory unavailable in this game client.")
        return
    end
    if C.locked() then
        out[#out+1]=T("Memory is read out of combat only. Look again after the fight.")
        return
    end
    if not pcall(refresh) then out[#out+1]=T("Memory unavailable in this game client.") return end
    out[#out+1]=T("Memory per folder")
    local total=0
    for _,name in ipairs(list) do
        local kb=C.number(read,name)
        if kb and kb>=0 then
            total=total+kb
            out[#out+1]=string.format("   %-36s %8.0f KB",name,kb)
        end
    end
    out[#out+1]=string.format("   %-36s %8.0f KB",T("Total"),total)
end
local function cpu(out,list)
    local P=global("C_AddOnProfiler")
    local E=global("Enum")
    local metrics=type(E)=="table" and not C.hidden(E) and C.get(function() return E.AddOnProfilerMetric end)
    if type(P)~="table" or C.hidden(P) or type(metrics)~="table" then
        out[#out+1]=T("This game client has no add-on profiler: memory only.")
        return
    end
    local enabled=C.get(C.method(P,"IsEnabled") or false)
    local metric=C.method(P,"GetAddOnMetric")
    if enabled==nil or type(metric)~="function" then
        out[#out+1]=T("The game's add-on profiler did not answer: memory only.")
        return
    end
    if enabled~=true then
        out[#out+1]=T("The game's add-on profiler is off: memory only.")
        return
    end
    local recent,peak=C.get(function() return metrics.RecentAverageTime end),C.get(function() return metrics.PeakTime end)
    out[#out+1]=T("CPU per folder, from the game's add-on profiler (ms a frame: recent average / peak)")
    for _,name in ipairs(list) do
        local a=recent~=nil and C.number(metric,name,recent)
        local b=peak~=nil and C.number(metric,name,peak)
        if a then out[#out+1]=string.format("   %-36s %.2f ms / %s",name,a,b and string.format("%.2f ms",b) or "?") end
    end
end
function A.cost()
    local out={T("Cost")}
    local list=folders()
    memory(out,list)
    if F.extras and F.extras.costLines then   -- (17.0 in Fantasy Glass UI: extras on demand) the two extras folders
        local ok,lines=pcall(F.extras.costLines)
        if ok and type(lines)=="table" then for _,line in ipairs(lines) do out[#out+1]=line end end
    end
    cpu(out,list)
    local rows=R.costs()
    if #rows==0 then
        out[#out+1]=T("No feature timings yet: keep the Runtime report open while you play, or type /fgui status cost.")
    else
        local span=R.measuredFor
        out[#out+1]=T("Heaviest 17.0 features (time in their own code while measured)")
            ..(span and string.format("   %.0f s",span) or "")
        for i=1,math.min(10,#rows) do
            local r=rows[i]
            out[#out+1]=string.format("   %d. %-26s %8.3f ms   %d",i,r.name,r.ms,r.calls)
        end
        out[#out+1]=T("To lighten the load, turn off the extras of the heaviest features that you do not need (/fgui opens the studio).")
    end
    return out
end
-- Holders: while any holds it, the runtime measures. Timings start again from zero each time measuring starts.
local holders={}
function A.hold(key,on)
    holders[key]=on and true or nil
    R.measure(next(holders)~=nil)
end
function A.costRun(seconds,done)
    if holders.run then return false end
    A.hold("run",true)
    R.every("Cost run",seconds,function()
        R.quiet("Cost run")
        A.hold("run",false)
        if done then done(A.cost()) end
    end)
    return true
end
function A.command(word)
    if word~="cost" then return nil end
    local seconds=20
    if not A.costRun(seconds,function(lines) F.say(table.concat(lines,"\n")) end) then
        return T("A cost run is already measuring.")
    end
    return string.format(T("Measuring 17.0 for %d seconds: play as usual. The Cost report follows."),seconds)
end
-- (end 17.0 speed)
