-- Advisory calculations only. No restricted combat data or item movement.
local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
local R,H,B=ns.nextRuntime,ns.roadmap,ns.nexusStorage
local P={};ns.nexusPlanning=P
local n,plain,array=B.number,B.plain,B.array
function P.cooldown(duration,interval,times)
    if not n(duration,.01,86400) or not n(interval,.01,3600) or not array(times,600) or #times==0 then return nil,'invalid timing samples' end
    local previous,delay,early=0,0,0;local gaps={}
    for i,t in ipairs(times) do
        if not n(t,previous,duration) then return nil,'invalid or unordered times' end
        local ready=i==1 and 0 or previous+interval
        if t<ready then early=early+1 else local d=t-ready;delay=delay+d;if d>0 then gaps[#gaps+1]={from=ready,to=t,seconds=d} end end
        previous=t
    end
    local tail=math.max(0,duration-previous-interval)
    return {uses=#times,initialDelay=times[1],observedDelay=delay,tail=tail,early=early,gaps=gaps,idealUses=math.floor(duration/interval)+1,label='Supplied use times; assumes fixed cooldown and ready at start. Early uses invalidate fixed-interval model.'}
end
function P.resource(amount,cost,waste)
    if not n(amount,0,1e12) or not n(cost,.001,1e12) or not n(waste,0,amount) then return nil,'invalid resource observations' end
    return {effective=amount-waste,perResource=(amount-waste)/cost,wasteFraction=amount>0 and waste/amount or 0,label='Explicit measured totals; not inferred from restricted combat data.'}
end
-- Current character only. Validate the entire recorded snapshot once per plan.
function P.bankSnapshot(maxAge)
    if R.inCombat() or not n(maxAge,0,30) then return nil,'invalid bank age or combat' end
    local owner=H.str(R.ask(ns.CharKey,ns),128);if not owner or owner:match('^Unknown %-') then return nil,'character unavailable' end;local chars=R.field(R.field(ns.root,'inventory'),'chars');local me=owner and R.field(chars,owner)
    local stamp=R.field(me,'bankTime');local now=H.epoch()
    if not n(now,1,1e12) or not n(stamp,1,now) or now-stamp>maxAge*86400 then return nil,'bank snapshot missing or stale' end
    local bank=R.field(me,'bank');if not array(bank,1000) then return nil,'invalid bank snapshot' end
    local counts={}
    for _,v in ipairs(bank) do
        if not plain(v) then return nil,'invalid bank record' end
        local link=R.string(R.field(v,1));local qty=R.field(v,2)
        if not link or #link>4096 or not n(qty,1,2147483647) or qty%1~=0 then return nil,'invalid bank record' end
        local item=tonumber(link:match('item:(%d+)'));if not H.id(item) then return nil,'invalid bank item' end
        local sum=(counts[item] or 0)+qty;if sum>2147483647 then return nil,'bank count overflow' end;counts[item]=sum
    end
    return {counts=counts,age=(now-stamp)/86400,owner=owner,stamp=stamp}
end
function P.transfer(item,target,maxAge)
    if R.inCombat() or not H.id(item) or not H.id(target) or target>10000000 or not n(maxAge,0,30) then return nil,'invalid transfer request or combat' end
    local carried=R.ask(R.field(C_Item,'GetItemCount'),item,false,false,false)
    if not n(carried,0,2147483647) or carried%1~=0 then return nil,'carried count unavailable' end
    local result={carried=carried,needed=math.max(0,target-carried),item=item}
    local bank=P.bankSnapshot(maxAge)
    if not bank then return result end
    local count=bank.counts[item] or 0
    result.bank=count;result.bankAge=bank.age;result.withdraw=math.min(count,result.needed);result.remaining=result.needed-result.withdraw
    return result
end
-- Virtual monitor region inside the game canvas; no OS monitor enumeration or window movement.
function P.region(panels,width,height,x,y,w,h)
    if not n(width,320,16384) or not n(height,240,16384) or not n(x,0,1) or not n(y,0,1) or not n(w,.05,1) or not n(h,.05,1) or x+w>1 or y+h>1 then return nil,'invalid canvas region' end
    if not array(panels,16) then return nil,'invalid layout' end
    local out={};for _,p in ipairs(panels) do
        if not plain(p) or not B.id(p.id) or not n(p.x,0,1) or not n(p.y,0,1) or not n(p.w,.01,1) or not n(p.h,.01,1) or p.x+p.w>1 or p.y+p.h>1 then return nil,'invalid panel' end
        out[#out+1]={id=p.id,x=(x+p.x*w)*width,y=(y+p.y*h)*height,w=p.w*w*width,h=p.h*h*height}
    end
    return out
end

-- Aggregate shared intermediate demand before rounding batches. A reverse
-- postorder traversal processes every consumer before its ingredients.
function P.supplyPlan(item,qty,recipes,prices,stock)
    if not H.id(item) or not H.id(qty) or qty>100000 or not plain(recipes) or not plain(prices) or H.count(recipes)>100 or H.count(prices)>256 then return nil,'invalid plan' end
    local state,order,graph={}, {}, {}; local work=0
    local function visit(k,depth)
        work=work+1
        if work>512 or depth>12 or state[k]==1 then return false end
        if state[k]==2 then return true end
        state[k]=1
        local r=rawget(recipes,k)
        if not R.readable(r) then return false end
        if r~=nil then
            if not plain(r) or not H.id(r.output) or not array(r.inputs,32) or #r.inputs==0 then return false end
            graph[k]=r
            for _,v in ipairs(r.inputs) do
                if not plain(v) or not H.id(v.item) or not H.id(v.qty) or not visit(v.item,depth+1) then return false end
            end
        end
        state[k]=2;order[#order+1]=k;return true
    end
    if not visit(item,0) then return nil,'invalid or cyclic recipe' end
    local intermediate,unknownIntermediate={},0
    local demand,steps,materials={[item]=qty},{},{};local depth={[item]=0};local total,missing,overflow=0,0,0
    for i=#order,1,-1 do
        local k=order[i];local q=demand[k] or 0;local r=graph[k]
        if (depth[k] or 0)>12 or not n(q,0,1e9) then return nil,'demand or depth exceeds limit' end
        if r and q>0 and stock and k~=item then
            local count=R.ask(stock,k)
            count=n(count,0,4294967294)
            if count and count%1==0 then
                local used=math.min(count,q);intermediate[#intermediate+1]={item=k,required=q,carried=count,used=used};q=q-used
            else unknownIntermediate=unknownIntermediate+1;intermediate[#intermediate+1]={item=k,required=q} end
        end
        if q==0 then -- no production or raw purchases needed for this branch
        elseif r then
            local batches=math.ceil(q/r.output);local produced=batches*r.output
            if not n(produced,1,1e9) then return nil,'production exceeds limit' end
            steps[#steps+1]={item=k,batches=batches,produced=produced,required=q,surplus=produced-q}
            for _,v in ipairs(r.inputs) do
                local d=(demand[v.item] or 0)+v.qty*batches
                if not n(d,1,1e9) then return nil,'demand exceeds limit' end
                demand[v.item]=d;depth[v.item]=math.max(depth[v.item] or 0,depth[k]+1)
            end
        else
            local price=n(R.field(prices,k),0,1e12)
            local lineCost=price and price<=(1e15-total)/q and price*q
            if not price then missing=missing+1
            elseif not lineCost or lineCost>1e15-total then overflow=overflow+1;lineCost=nil
            else total=total+lineCost end
            materials[#materials+1]={item=k,qty=q,unitCost=price,lineCost=lineCost}
        end
    end
    -- Return crafting steps in dependency-first execution order.
    for i=1,math.floor(#steps/2) do local j=#steps-i+1;steps[i],steps[j]=steps[j],steps[i] end
    table.sort(materials,function(a,b)return a.item<b.item end)
    return {steps=steps,materials=materials,knownCost=total,missingPrices=missing,costOverflow=overflow,complete=missing==0 and overflow==0,intermediate=intermediate,unknownIntermediate=unknownIntermediate}
end

-- Calibrate each segment using matched observations; never infer travel time.
-- Legacy points remain available to heatmaps, but lack provenance for forecasting.
function P.routeForecast(base,points)
    if not plain(base) or not array(base.segments,64) or #base.segments==0 or not array(points,128) then return nil,'invalid forecast input' end
    local groups={};local out={segments={},seconds=0,xp=0,matched=0,legacy=0,stale=0,observedSegments=0}
    for _,v in ipairs(points) do
        if not plain(v) or not H.id(v.index) or not H.str(v.label,80) or not H.id(v.map) or not n(v.x,0,100) or not n(v.y,0,100) or not n(v.seconds,1,86400) or not n(v.xp,0,1e9) then return nil,'malformed observation' end
        local s=base.segments[v.index];local sig=v.basis
        if sig==nil then out.legacy=out.legacy+1
        elseif not plain(sig) or not n(sig.seconds,1,86400) or not n(sig.travel,0,sig.seconds) or not n(sig.xp,0,1e9) then return nil,'malformed observation basis'
        elseif not s or s.label~=v.label or sig.seconds~=s.seconds or sig.travel~=s.travel or sig.xp~=s.xp then out.stale=out.stale+1
        else
            local g=groups[v.index] or {seconds=0,xp=0,count=0};groups[v.index]=g
            g.seconds=g.seconds+v.seconds;g.xp=g.xp+v.xp;g.count=g.count+1;out.matched=out.matched+1
        end
    end
    for i,s in ipairs(base.segments) do
        if not plain(s) or not H.str(s.label,80) or not n(s.seconds,1,86400) or not n(s.xp,0,1e9) then return nil,'invalid segment' end
        local g=groups[i];local seconds,xp=s.seconds,s.xp
        if g then seconds=g.seconds/g.count;xp=g.xp/g.count;out.observedSegments=out.observedSegments+1 end
        out.segments[i]={label=s.label,seconds=seconds,xp=xp,samples=g and g.count or 0,xpPerHour=xp*3600/seconds}
        out.seconds=out.seconds+seconds;out.xp=out.xp+xp
    end
    out.xpPerHour=out.xp*3600/out.seconds;out.estimatedSegments=#out.segments-out.observedSegments
    return out
end
function P.forecastSessions(forecast,minutes)
    if not n(minutes,1,720) or not plain(forecast) or not array(forecast.segments,64) or #forecast.segments==0 then return nil,'invalid session budget' end
    local out={};local batch={seconds=0,xp=0,labels={},estimated=0}
    for _,s in ipairs(forecast.segments) do
        if not plain(s) or not n(s.seconds,1,86400) or not n(s.xp,0,1e9) or not H.str(s.label,80) or not n(s.samples,0,128) then return nil,'invalid forecast segment' end
        if s.seconds>minutes*60 then return nil,'segment exceeds session budget' end
        if batch.seconds+s.seconds>minutes*60 then out[#out+1]=batch;batch={seconds=0,xp=0,labels={},estimated=0} end
        batch.seconds=batch.seconds+s.seconds;batch.xp=batch.xp+s.xp;batch.labels[#batch.labels+1]=s.label;if s.samples==0 then batch.estimated=batch.estimated+1 end
    end
    out[#out+1]=batch;return out
end
