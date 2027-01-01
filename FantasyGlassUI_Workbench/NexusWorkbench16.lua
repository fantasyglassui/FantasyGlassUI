-- Nexus workbench: opt-in, local advisory tools. Explicit local settings writes and bounded session monitoring; no protected actions.
local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
local R,H,S,D,A = ns.nextRuntime,ns.roadmap,ns.fantasy15,ns.integrationData,ns.api
local N = {version=1}; ns.nexusWorkbench=N
local B=assert(ns.nexusStorage,'Nexus storage must load first')
local P=assert(ns.nexusPlanning,'Nexus planning must load first')
local plain,number,id,array,section,store,fetch,keys=B.plain,B.number,B.id,B.array,B.section,B.store,B.fetch,B.keys
-- A: normalized layout presets, independent templates, resolution projection and clipping diagnostics.
function N.layoutCheck(panels,width,height)
    if not array(panels,16) or not number(width,320,16384) or not number(height,240,16384) then return nil,'invalid canvas' end
    local checked,e=S.clean(panels); if e then return nil,e end
    local w=S.workbench; local p=w.validate(checked); if not p then return nil,'invalid layout' end
    local result={panels=p,overlaps=S.overlaps(p),pixels={},small={}}
    for _,v in ipairs(p) do local x={id=v.id,x=v.x*width,y=v.y*height,w=v.w*width,h=v.h*height}; result.pixels[#result.pixels+1]=x; if x.w<100 or x.h<48 then result.small[#result.small+1]=v.id end end
    return result
end
function N.saveLayout(key,panels) local v,e=N.layoutCheck(panels,1920,1080); if not v then return nil,e end; local _,err=B.checkedRecord('layouts',key);if err then return nil,err end;return store('layouts',key,v.panels,24) end
function N.loadLayout(key) local p=B.checkedRecord('layouts',key); if p then return N.layoutCheck(p,1920,1080) end end
function N.applyLayout(key,confirm) if confirm~='CONFIRM' or R.inCombat() then return nil,'confirmation required' end; local v=N.loadLayout(key); if not v then return nil,'unknown layout' end; return S.workbench.save(v.panels) end
-- B: local setting review, safe drafts and explicit new-profile merges via existing profile service.
function N.profileDiff(a,b) return R.ask(ns.integration.compareProfiles,a,b) end
function N.mergeProfile(newName,base,source,selected,confirm) if R.inCombat() or confirm~='CONFIRM' or not array(selected,100) then return nil,'confirmation required' end; return ns.integration.mergeProfile(newName,base,source,selected) end
function N.conflicts() return R.ask(H.conflicts) or {} end
function N.saveSettingsDraft(key,values)
    if not plain(values) or H.count(values)>64 then return nil,'invalid settings' end
    local previous,err=B.checkedRecord('drafts',key);if err then return nil,err end;local out={}; for k,v in pairs(values) do local default=R.field(ns.defaults,k); if not id(k) or not R.readable(v) or default==nil or type(v)~=type(default) or (ns.NotShared and ns.NotShared(k)) or not (type(v)=='boolean' or R.number(v) or H.str(v,128)) then return nil,'invalid setting' end; if not B.settingAllowed(k,v) and (not plain(previous) or rawget(previous,k)~=v) then return nil,'setting outside supported range or choices: '..k end; out[k]=v end
    return store('drafts',key,out,24)
end
function N.draft(key) return B.checkedRecord('drafts',key) end
-- C: route scenarios use explicit estimates; no inference of pathfinding or movement automation.
function N.routeScore(segments)
    if not array(segments,64) or #segments==0 then return nil,'invalid route' end
    local out={seconds=0,travel=0,xp=0,segments={}}
    for _,s in ipairs(segments) do if not plain(s) or not H.str(s.label,80) or not number(s.seconds,1,86400) or not number(s.travel,0,s.seconds) or not number(s.xp,0,1e9) then return nil,'invalid segment' end
        out.seconds=out.seconds+s.seconds; out.travel=out.travel+s.travel; out.xp=out.xp+s.xp; out.segments[#out.segments+1]={label=s.label,seconds=s.seconds,travel=s.travel,xp=s.xp,xpPerHour=s.xp*3600/s.seconds} end
    out.xpPerHour=out.xp*3600/out.seconds; out.travelShare=out.travel/out.seconds; return out
end
function N.saveRoute(key,segments)
    if R.inCombat() or not id(key) then return nil,'invalid route or combat' end
    local v,e=N.routeScore(segments);if not v then return nil,e end
    local t=section('routes',false);local raw=t and rawget(t,key)
    if not R.readable(raw) or (raw~=nil and (not N.routeScore(raw) or not D.equal(raw,fetch('routes',key)))) then return nil,'malformed saved route' end
    local observations,err=B.checkedRecord('routePoints',key);if err then return nil,err end
    if raw==nil and observations and #observations>0 then return nil,'orphan route observations; choose a new route name' end
    return store('routes',key,segments,24)
end
function N.appendRoute(key,segment)
    local existing,e=B.checkedRecord('routes',key); if not existing then return nil,e or 'unknown route' end; if not array(existing,63) then return nil,'route full or malformed' end
    existing[#existing+1]=segment; return N.saveRoute(key,existing)
end
-- Route editor keeps observations attached to their original indexed estimates.
local routeEditPending
function N.cancelRouteEdit() routeEditPending=nil end
function N.previewRouteEdit(key,segments,remove,creating)
    routeEditPending=nil
    if R.inCombat() or not id(key) or type(remove)~='boolean' or type(creating)~='boolean' or (remove and creating) then return nil,'invalid route edit' end
    local _,storageError=B.readSection('routes');if storageError then return nil,storageError end
    local owner=D.section(ns.root,'nexusWorkbench','schema',1,false)
    local rawOwner=rawget(ns.root,'nexusWorkbench')
    if rawOwner~=nil and not owner then return nil,'invalid storage' end
    local routes=owner and rawget(owner,'routes');local points=owner and rawget(owner,'routePoints')
    if (routes~=nil and not plain(routes)) or (points~=nil and not plain(points)) then return nil,'invalid route storage' end
    local old=routes and rawget(routes,key);local observations=points and rawget(points,key)
    if creating and old~=nil or not creating and not N.routeScore(old) then return nil,'route already exists or unavailable' end
    if old~=nil and not D.equal(old,fetch('routes',key)) then return nil,'invalid saved route' end
    local validatedObservations,observationError=B.checkedRecord('routePoints',key);if observationError or (observations~=nil and not D.equal(observations,validatedObservations)) then return nil,'invalid observations' end
    if observations and #observations>0 then
        if creating or remove or not array(segments,64) or #segments<#old then return nil,'observed route cannot be removed or reordered; create a new route' end
        for i,v in ipairs(old) do if not D.equal(v,segments[i]) then return nil,'observed route segments are protected; create a new route' end end
    end
    local score=not remove and N.routeScore(segments)
    if not remove and not score then return nil,'invalid route segments' end
    local proposed=not remove and D.copy(segments) or nil
    if not remove and not proposed then return nil,'invalid route data' end
    local oldCopy=D.copy(old);local obsCopy=D.copy(observations)
    if old~=nil and not oldCopy or observations~=nil and not obsCopy then return nil,'invalid saved data' end
    routeEditPending={take=B.newConfirmation(),context=B.captureOwner(),root=ns.root,db=ns.db,profile=ns.profile,owner=owner,routes=routes,points=points,old=oldCopy,obs=obsCopy,key=key,proposed=proposed,remove=remove,token={}}
    return {token=routeEditPending.token,score=score,previous=old and N.routeScore(old),remove=remove}
end
function N.commitRouteEdit(token,confirm)
    local p=routeEditPending
    if not p or not rawequal(token,p.token) then return nil,'current confirmation required' end
    routeEditPending=nil
    if not p.take() or confirm~='CONFIRM' then return nil,'confirmation cancelled or expired' end
    local _,storageError=B.readSection('routes');if storageError then return nil,storageError end
    local _,observationError=B.readSection('routePoints');if observationError then return nil,observationError end
    if not B.sameOwner(p.context) or not rawequal(rawget(ns.root,'nexusWorkbench'),p.owner) then return nil,'route storage changed; reopen' end
    local routes=p.owner and rawget(p.owner,'routes');local points=p.owner and rawget(p.owner,'routePoints')
    if not rawequal(routes,p.routes) or not rawequal(points,p.points) or not D.equal(routes and rawget(routes,p.key),p.old) or not D.equal(points and rawget(points,p.key),p.obs) then return nil,'route changed; reopen' end
    if p.remove then return B.remove('routes',p.key,p.old) end
    return N.saveRoute(p.key,p.proposed)
end
function N.compareRoutes(a,b) local x=N.routeScore((B.checkedRecord('routes',a))); local y=N.routeScore((B.checkedRecord('routes',b))); if not x or not y then return nil,'unknown route' end; return {first=x,second=y,deltaXPPerHour=y.xpPerHour-x.xpPerHour,deltaSeconds=y.seconds-x.seconds} end
function N.sessionPlan(key,minutes) local v=N.routeScore((B.checkedRecord('routes',key))); if not v or not number(minutes,1,720) then return nil,'invalid session' end; local out={}; local batch={seconds=0,labels={}}; for _,s in ipairs(v.segments) do if s.seconds>minutes*60 then return nil,'segment exceeds session' end; if batch.seconds+s.seconds>minutes*60 then out[#out+1]=batch; batch={seconds=0,labels={}} end; batch.seconds=batch.seconds+s.seconds; batch.labels[#batch.labels+1]=s.label end; out[#out+1]=batch; return out end
-- D: bounded recipe tree, explicit costs only, cycle detection and conservative unknown-price handling.
N.supplyPlan=P.supplyPlan
-- Validate proposed definitions against the same bounded planner used by the UI.
-- Existing bad definitions remain readable and may be replaced with a valid one.
local function savedRecipes()
    local recipes={}
    local raw,e=B.readSection('recipes');if not raw then return nil,e end
    local count=0
    for k,v in pairs(raw) do
        count=count+1;if count>100 then return nil,'recipe storage limit' end
        if not id(k) then return nil,'invalid saved recipe identifier' end
        local i=H.id(tonumber(k))
        if not i or tostring(i)~=k then return nil,'invalid saved recipe identifier' end
        local checked=fetch('recipes',k)
        if not plain(checked) or not D.equal(v,checked) then return nil,'malformed saved recipe' end
        recipes[i]=checked
    end
    return recipes
end
-- Noncanonical keys must never alias a valid item or turn a missing price into a known cost.
local function savedPrices()
    local prices={}
    local raw,e=B.readSection('prices');if not raw then return nil,e end
    for _,k in ipairs(keys('prices')) do
        local item=H.id(tonumber(k))
        if item and tostring(item)==k then prices[item]=number(fetch('prices',k),0,1e12) end
    end
    return prices
end
function N.validateRecipe(item,output,inputs)
    if R.inCombat() or not H.id(item) or not H.id(output) or not array(inputs,32) or #inputs==0 then return nil,'invalid recipe or combat' end
    for _,v in ipairs(inputs) do if not plain(v) or not H.id(v.item) or not H.id(v.qty) then return nil,'invalid ingredient' end end
    local recipes,e=savedRecipes();if not recipes then return nil,e end
    recipes[item]={output=output,inputs=inputs}
    local plan,err=P.supplyPlan(item,1,recipes,{})
    if not plan then return nil,err end
    return true
end
function N.saveRecipe(item,output,inputs)
    local ok,e=N.validateRecipe(item,output,inputs);if not ok then return nil,e end
    return store('recipes',tostring(item),{output=output,inputs=inputs},100)
end
function N.savePrice(item,price)
    if not H.id(item) or not number(price,0,1e12) then return nil,'invalid price' end
    local _,err=B.checkedRecord('prices',tostring(item));if err then return nil,err end
    return store('prices',tostring(item),price,256)
end
-- Explicit import: never silently replace manual planner prices or use stale cross-house data.
local pendingPriceImport
function N.previewMarketPrice(item)
    pendingPriceImport=nil
    if R.inCombat() or not H.id(item) then return nil,'outside combat only; valid item required' end
    local m,e=N.houseMarket(item,true);if not m then return nil,e end
    if not number(m.age,0,1) then return nil,'cached price older than one day or unknown age' end
    local raw,err=B.checkedRecord('prices',tostring(item));if err then return nil,err end
    local t=section('prices',false)
    local v={item=item,house=m.house,day=m.day,price=m.latest,previous=raw}
    pendingPriceImport={take=B.newConfirmation(),context=B.captureOwner(),root=ns.root,profile=ns.db,profileName=ns.profile,owner=t,value=D.copy(v),token={}}
    v.token=pendingPriceImport.token;return v
end
function N.cancelMarketPrice() pendingPriceImport=nil end
function N.importMarketPrice(token,confirm)
    local p=pendingPriceImport
    if not p or not rawequal(token,p.token) then return nil,'current confirmation required' end
    pendingPriceImport=nil
    if not p.take() or confirm~='CONFIRM' then return nil,'confirmation cancelled or expired' end
    local v=p.value;local t=section('prices',false)
    if not B.sameOwner(p.context) or not rawequal(t,p.owner) or not D.equal(t and rawget(t,tostring(v.item)),v.previous) then return nil,'saved price changed; reopen' end
    local m=N.houseMarket(v.item,true)
    if not m or not number(m.age,0,1) or m.house~=v.house or m.day~=v.day or m.latest~=v.price then return nil,'auction price changed or expired; reopen' end
    return N.savePrice(v.item,v.price)
end
function N.savedSupply(item,qty,stock)
    local recipes,e=savedRecipes();if not recipes then return nil,e end
    local prices,priceError=savedPrices();if not prices then return nil,priceError end
    return N.supplyPlan(item,qty,recipes,prices,stock)
end
-- Alternatives are kept separately from the active recipe graph. Selecting one
-- is an explicit operation; every downstream planner continues to use one graph.
function N.recipeOptions(item)
    if not H.id(item) then return nil,'invalid item' end
    local key=tostring(item);local active=fetch('recipes',key)
    local recipes,err=B.readSection('recipes');if not recipes then return nil,err end;local prior=rawget(recipes,key)
    if not R.readable(prior) or (prior~=nil and (not plain(active) or not D.equal(prior,active) or not H.id(active.output) or not array(active.inputs,32) or #active.inputs==0)) then return nil,'malformed active recipe' end
    if active then for _,r in ipairs(active.inputs) do if not plain(r) or not H.id(r.item) or not H.id(r.qty) then return nil,'malformed active ingredient' end end end
    local t,err=B.readSection('recipeOptions');if not t then return nil,err end;local raw=rawget(t,key) -- luacheck: ignore 411
    local options=fetch('recipeOptions',key)
    if not R.readable(raw) or (raw~=nil and (not plain(options) or not D.equal(raw,options))) then return nil,'invalid saved alternatives' end
    options=options or {};if H.count(options)>8 then return nil,'too many alternatives' end
    for k,v in pairs(options) do if not id(k) or not plain(v) or not H.id(v.output) or not array(v.inputs,32) or #v.inputs==0 then return nil,'invalid alternative' end;for _,r in ipairs(v.inputs) do if not plain(r) or not H.id(r.item) or not H.id(r.qty) then return nil,'invalid ingredient' end end end
    return {active=active,options=options}
end
function N.saveRecipeOption(item,key,output,inputs,confirm)
    if confirm~='CONFIRM' or not id(key) or key=='original' then return nil,'confirmation and alternative name required' end
    local ok,e=N.validateRecipe(item,output,inputs);if not ok then return nil,e end
    local v,err=N.recipeOptions(item);if not v then return nil,err end
    if v.options[key] then return nil,'alternative already exists' end
    if not v.options.original and v.active then v.options.original=v.active end
    if H.count(v.options)>=8 then return nil,'alternative limit reached' end
    v.options[key]={output=output,inputs=inputs}
    return store('recipeOptions',tostring(item),v.options,100)
end
function N.compareRecipeOptions(item,qty)
    if not H.id(qty) or qty>100000 then return nil,'invalid quantity' end
    local v,e=N.recipeOptions(item);if not v then return nil,e end
    local recipes,err=savedRecipes();if not recipes then return nil,err end
    local prices,priceError=savedPrices();if not prices then return nil,priceError end
    local out={active=P.supplyPlan(item,qty,recipes,prices),options={}}
    for k,r in pairs(v.options) do recipes[item]=r;local plan,reason=P.supplyPlan(item,qty,recipes,prices);out.options[#out.options+1]={key=k,plan=plan,reason=reason,selected=D.equal(v.active,r)} end
    table.sort(out.options,function(a,b)return a.key<b.key end);return out
end
function N.selectRecipeOption(item,key,expected,confirm)
    if R.inCombat() or confirm~='CONFIRM' or not id(key) then return nil,'confirmation required outside combat' end
    local v,e=N.recipeOptions(item);if not v then return nil,e end
    local r=v.options[key];if not r or not D.equal(v,expected) then return nil,'alternatives changed; reopen' end
    -- Preserve the current active recipe if it was edited after the initial archive.
    if v.active then local found=false;for _,old in pairs(v.options) do if D.equal(old,v.active) then found=true;break end end
        if not found then return nil,'save current definition as an alternative before switching' end end
    return N.saveRecipe(item,r.output,r.inputs)
end
-- Rank only complete plans; ties retain the active definition where possible.
function N.cheapestRecipeOption(item,qty)
    if not H.id(qty) then return nil,'invalid quantity' end
    local c,e=N.compareRecipeOptions(item,qty);if not c then return nil,e end
    local best
    if c.active and c.active.complete then best={key=false,cost=c.active.knownCost} end
    for _,opt in ipairs(c.options) do
        if opt.plan and opt.plan.complete and (not best or opt.plan.knownCost<best.cost) then best={key=opt.key,cost=opt.plan.knownCost} end
    end
    if not best then return nil,'no fully priced valid recipe' end
    return best
end
-- Read-only bounded search over reachable recipe alternatives. A complete search
-- is exact within the saved definitions and existing supply planner semantics.
function N.optimizeRecipeGraph(item,qty,useInventory,bankAge)
    if not H.id(item) or not H.id(qty) or qty>100000 then return nil,'invalid quantity or item' end
    local recipes,e=savedRecipes();if not recipes then return nil,e end
    local prices,priceError=savedPrices();if not prices then return nil,priceError end
    local bank
    if bankAge~=nil then
        if not useInventory or not number(bankAge,0,30) or bankAge%1~=0 then return nil,'invalid bank optimization age' end
        local err;bank,err=P.bankSnapshot(bankAge);if not bank then return nil,err end
    end
    local counts={}
    local function carried(k)
        if counts[k]==nil then
            local v=R.ask(R.field(C_Item,'GetItemCount'),k,false,false,false)
            counts[k]=number(v,0,2147483647) and v%1==0 and v or false
        end
        if counts[k]~=false then return counts[k] end
    end
    local function stock(k)
        local c=carried(k);if c==nil then return nil end
        return c+(bank and (bank.counts[k] or 0) or 0)
    end
    if useInventory and R.inCombat() then return nil,'outside combat only' end
    local function purchasePlan(plan)
        if not plan or plan.unknownIntermediate>0 then return nil end
        local cost=0
        for _,m in ipairs(plan.materials) do
            local c=stock(m.item);if c==nil then return nil end
            m.carried=carried(m.item);m.bank=bank and (bank.counts[m.item] or 0) or nil
            m.withdraw=bank and math.min(m.bank,math.max(0,m.qty-m.carried)) or nil
            m.shortfall=math.max(0,m.qty-c)
            if m.shortfall>0 then
                if m.unitCost==nil or m.unitCost*m.shortfall>1e15-cost then return nil end
                cost=cost+m.unitCost*m.shortfall
            end
        end
        if bank then
            for _,m in ipairs(plan.intermediate) do
                m.carried=carried(m.item);m.bank=bank.counts[m.item] or 0
                m.withdraw=math.min(m.bank,math.max(0,m.used-m.carried))
            end
        end
        plan.knownPurchaseCost=cost;plan.purchaseComplete=true;return cost
    end
    local seen,groups={},{};local nodes=0
    local function collect(k)
        if seen[k] then return true end;seen[k]=true;nodes=nodes+1
        if nodes>512 then return nil,'alternative graph exceeds limit' end
        local v,err=N.recipeOptions(k);if not v then return nil,err end
        local choices={};if v.active then choices[1]={key=false,recipe=v.active} end
        local names={};for name in pairs(v.options) do names[#names+1]=name end;table.sort(names)
        for _,name in ipairs(names) do local r=v.options[name];if not D.equal(r,v.active) then choices[#choices+1]={key=name,recipe=r} end end
        if #choices==0 then return true end
        if #choices>1 or not v.active then groups[#groups+1]={item=k,choices=choices} end
        for _,c in ipairs(choices) do for _,r in ipairs(c.recipe.inputs) do local ok,reason=collect(r.item);if not ok then return nil,reason end end end
        return true
    end
    local ok,err=collect(item);if not ok then return nil,err end
    table.sort(groups,function(a,b)return a.item<b.item end)
    local combinations=1;for _,g in ipairs(groups) do combinations=combinations*#g.choices;if combinations>256 then return nil,'alternative combinations exceed 256; narrow saved alternatives' end end
    local best,attempts,selection=nil,0,{}
    local function search(i)
        local g=groups[i]
        if not g then
            attempts=attempts+1;local plan=P.supplyPlan(item,qty,recipes,prices,useInventory and stock or nil)
            local cost;if useInventory then cost=purchasePlan(plan) elseif plan and plan.complete then cost=plan.knownCost end
            if cost~=nil and (not best or cost<best.cost) then
                local picks={};for _,step in ipairs(plan.steps) do local name=selection[step.item];if name then picks[#picks+1]={item=step.item,key=name} end end
                best={plan=plan,selections=picks,cost=cost,inventoryAware=not not useInventory,bankAware=bank~=nil,bankOwner=bank and bank.owner,bankStamp=bank and bank.stamp}
            end;return
        end
        local old=recipes[g.item]
        for _,c in ipairs(g.choices) do recipes[g.item]=c.recipe;selection[g.item]=c.key;search(i+1) end
        recipes[g.item]=old;selection[g.item]=nil
    end
    search(1);if not best then return nil,'no fully priced valid graph' end
    best.combinations=attempts;return best
end
-- One-shot, private preview: preserve existing definitions and commit a whole
-- replacement graph only after every validation succeeds. No partial writes.
local graphPreview
function N.cancelGraphApplication() graphPreview=nil end
function N.previewGraphApplication(item,qty,inventory,bankAge)
    graphPreview=nil
    if R.inCombat() then return nil,'outside combat only' end
    local best,e=N.optimizeRecipeGraph(item,qty,inventory,bankAge);if not best then return nil,e end
    if #best.selections==0 then return nil,'no recipe changes required' end
    local t=section('recipes',false);local snapshot=D.copy(t or {})
    if not snapshot then return nil,'invalid recipe storage' end
    local selected={}
    for _,pick in ipairs(best.selections) do
        local v,err=N.recipeOptions(pick.item);if not v then return nil,err end
        if v.active then local found=false;for _,r in pairs(v.options) do if D.equal(r,v.active) then found=true;break end end
            if not found then return nil,'save current definition as an alternative before switching' end end
        selected[pick.item]=v
    end
    local token={};graphPreview={take=B.newConfirmation(),token=token,root=ns.root,owner=t,snapshot=snapshot,selected=selected,best=best,item=item,qty=qty,inventory=inventory,bankAge=bankAge}
    return {token=token,result=D.copy(best)}
end
function N.applyGraphApplication(token,confirm)
    if not graphPreview or not rawequal(token,graphPreview.token) then return nil,'current preview required' end
    local p=graphPreview;graphPreview=nil
    if not p.take() or confirm~='CONFIRM' then return nil,'confirmation cancelled or expired' end
    local t=section('recipes',false)
    if not rawequal(ns.root,p.root) or not rawequal(t,p.owner) or not D.equal(t or {},p.snapshot) then return nil,'recipe storage changed; reopen' end
    local fresh,e=N.optimizeRecipeGraph(p.item,p.qty,p.inventory,p.bankAge)
    if not fresh or not D.equal(fresh,p.best) then return nil,e or 'optimization changed; reopen' end
    local staged=D.copy(p.snapshot);local graph,err=savedRecipes();if not staged or not graph then return nil,err or 'invalid recipe graph' end
    for _,pick in ipairs(fresh.selections) do
        local v=N.recipeOptions(pick.item);if not v or not D.equal(v,p.selected[pick.item]) then return nil,'alternatives changed; reopen' end
        local r=v.options[pick.key];local c,why=S.clean(r);if why or not c then return nil,why or 'invalid recipe' end
        staged[tostring(pick.item)]=c;graph[pick.item]=c
    end
    if H.count(staged)>100 then return nil,'recipe storage full' end
    -- Validate all consumers, not only the optimized root; reject collateral cycles.
    for k in pairs(graph) do local plan,why=P.supplyPlan(k,1,graph,{});if not plan then return nil,why end end
    local parent=D.section(ns.root,'nexusWorkbench','schema',1,false)
    if not parent or not rawequal(rawget(parent,'recipes'),t) then return nil,'recipe storage changed; reopen' end
    if R.inCombat() then return nil,'outside combat only' end
    rawset(parent,'recipes',staged);return true
end
function N.changeRecipeOption(item,key,replacement,expected,confirm)
    if R.inCombat() or confirm~='CONFIRM' or not id(key) or key=='original' then return nil,'protected alternative or confirmation required' end
    local v,e=N.recipeOptions(item);if not v then return nil,e end
    local old=v.options[key];if not old or not D.equal(v,expected) then return nil,'alternatives changed; reopen' end
    if D.equal(v.active,old) then return nil,'switch to another recipe before editing or removing this one' end
    if replacement then
        if not plain(replacement) then return nil,'invalid replacement' end
        local ok,err=N.validateRecipe(item,replacement.output,replacement.inputs);if not ok then return nil,err end
        v.options[key]={output=replacement.output,inputs=replacement.inputs}
    else v.options[key]=nil end
    return store('recipeOptions',tostring(item),v.options,100)
end
function N.craftScenario(cost,qty,price,fee) if not number(cost,0,1e12) or not H.id(qty) or not number(price,0,1e12) or not number(fee,0,.99) then return nil,'invalid scenario' end; if price>1e15/qty then return nil,'sale value exceeds calculation limit' end; local gross=qty*price;if gross>1e15 then return nil,'sale value exceeds calculation limit' end; local net=gross*(1-fee); return {net=net,profit=net-cost,breakEven=S.market.breakEven(cost,qty,fee,0)} end

-- E: compare recorded observations; missing values remain absent, not zero.
function N.encounterCompare(a,b)
    if not H.id(a) or not H.id(b) then return nil,'invalid encounter' end; local x=R.ask(S.coach.review,a); local y=R.ask(S.coach.review,b); if not plain(x) or not plain(y) then return nil,'unavailable encounter' end
    local out={}; for _,k in ipairs({'seconds','observedDps','observedHps','interrupts','dropped'}) do local p,q=R.number(x[k]),R.number(y[k]); if p and q then out[#out+1]={metric=k,first=p,second=q,delta=q-p} end end; return out
end
function N.trainingGoal(key,label,target)
    if R.inCombat() or not id(key) or not H.str(label,120) or not number(target,0,1e9) then return nil,'invalid goal' end
    local g,e=B.checkedGoal(key);if e then return nil,e end
    local history,err=B.checkedRecord('goalSamples',key);if err then return nil,err end
    if not g and history then return nil,'orphan goal history' end
    g=g or {};g.label=label;g.target=target
    return store('goals',key,g,48)
end
function N.trainingGoals() return keys('goals') end
function N.goal(key) return B.checkedGoal(key) end
-- F: explicitly requested snapshots, bounded history, no background measurement.
function N.performance(budget) if not number(budget,0,100000) then return nil,'invalid budget' end; local out={}; for k,v in pairs(R.stats() or {}) do if plain(v) and H.str(k,128) and number(v.ms,0,1e12) and number(v.calls,0,1e12) and v.calls==math.floor(v.calls) then out[#out+1]={key=k,ms=v.ms,calls=v.calls,over=v.ms>budget,errors=R.number(v.errors)} end end; table.sort(out,function(a,b) if a.ms==b.ms then return a.key<b.key end; return a.ms>b.ms end); return out end
function N.dependencyPlan(key)
    local mods=H.modules();if not id(key) or not mods[key] then return nil,'unknown module' end
    -- Build the reverse dependency graph once, rather than rescanning every
    -- module for every visited dependency. Preserve sorted traversal order.
    local reverse={}
    for m,v in pairs(mods) do if v.state=='on' then
        for _,d in ipairs(v.requires or {}) do
            local list=reverse[d];if not list then list={};reverse[d]=list end
            if list[#list]~=m then list[#list+1]=m end
        end
    end end
    local seen,active,out={},{},{}
    local function visit(k)
        if active[k] then return false end;if seen[k] then return true end;active[k]=true
        local deps=reverse[k];if deps then table.sort(deps);for _,m in ipairs(deps) do if not visit(m) then return false end end end
        active[k]=nil;seen[k]=true;out[#out+1]=k;return true
    end
    if not visit(key) then return nil,'dependency cycle' end;return out -- preview only
end
function N.storageSnapshot(key) if R.inCombat() then return nil,'outside combat only' end; local rows=D.report(); local bytes,nodes=0,0; for _,v in ipairs(rows) do if not v.healthy or not number(v.textBytes,0,1e12) or not number(v.nodes,0,1e12) then return nil,'incomplete storage measurement' end; bytes=bytes+v.textBytes; nodes=nodes+v.nodes end; return store('storage',key,{bytes=bytes,nodes=nodes,at=H.epoch() or 0},48) end
function N.storageTrend(a,b,days) local x,y=B.checkedRecord('storage',a),B.checkedRecord('storage',b); if not x or not y or not number(days,1,365) or not number(x.at,1,1e12) or not number(y.at,x.at+1,1e12) or not number(x.bytes,0,1e12) or not number(y.bytes,0,1e12) then return nil,'need ordered samples' end; local rate=(y.bytes-x.bytes)*86400/(y.at-x.at); return {bytesPerDay=rate,projectedBytes=math.max(0,y.bytes+days*rate),scope='managed text bytes only'} end
-- G: contrast and local priority notes. No automatic speech, chat transmission or command execution.
function N.contrast(fg,bg) local function lum(c) if not array(c,3) or #c~=3 then return nil end; local a={}; for i=1,3 do local v=number(c[i],0,1); if not v then return nil end; a[i]=v<=.04045 and v/12.92 or ((v+.055)/1.055)^2.4 end; return .2126*a[1]+.7152*a[2]+.0722*a[3] end; local a,b=lum(fg),lum(bg); if not a or not b then return nil,'invalid colors' end; local ratio=(math.max(a,b)+.05)/(math.min(a,b)+.05); return {ratio=ratio,normalText=ratio>=4.5,largeText=ratio>=3} end
function N.note(key,label,priority) if not H.str(label,160) or not H.id(priority) or priority>3 then return nil,'invalid note' end; return store('notes',key,{label=label,priority=priority,at=H.epoch() or 0},64) end
function N.notes(query) query=R.string(query) or ''; local out={}; for _,k in ipairs(keys('notes')) do local v=B.checkedRecord('notes',k); if plain(v) and H.str(v.label,160) and H.id(v.priority) and v.priority<=3 and v.label:lower():find(query:lower(),1,true) then out[#out+1]={id=k,label=v.label,priority=v.priority} end end; table.sort(out,function(a,b) if a.priority==b.priority then return a.id<b.id end; return a.priority>b.priority end); return out end
-- Pass 2: bounded local histories and explicit observations. No background collection.
local function appendSample(sectionName,key,value,cap,limit,lo,hi)
    if not id(key) or R.inCombat() then return nil,'invalid key or combat' end
    local old,e=B.checkedRecord(sectionName,key);if e then return nil,e end
    old=old or {}; if not array(old,limit) then return nil,'malformed history' end
    for _,sample in ipairs(old) do if not number(sample,lo,hi) then return nil,'malformed history' end end
    old[#old+1]=value; while #old>limit do table.remove(old,1) end
    return store(sectionName,key,old,cap)
end
function N.travelSample(key,seconds)
    if not number(seconds,1,86400) then return nil,'invalid duration' end
    return appendSample('travelSamples',key,seconds,48,32,1,86400)
end
function N.travelEstimate(key)
    if not id(key) then return nil,'invalid travel key' end
    local v,e=B.checkedRecord('travelSamples',key);if e then return nil,e end; if not array(v,32) or #v==0 then return nil,'no samples' end
    local total,lo,hi=0,86400,0; for _,x in ipairs(v) do if not number(x,1,86400) then return nil,'invalid history' end; total=total+x;lo=math.min(lo,x);hi=math.max(hi,x) end
    table.sort(v); local mid=math.floor((#v+1)/2); local median=#v%2==0 and (v[mid]+v[mid+1])/2 or v[mid]
    return {samples=#v,mean=total/#v,median=median,min=lo,max=hi}
end
function N.marketSample(item,price)
    if not H.id(item) or not number(price,1,1e12) then return nil,'invalid price' end
    return appendSample('marketSamples',tostring(item),price,128,32,1,1e12)
end
function N.marketHistory(item)
    if not H.id(item) then return nil,'invalid item' end
    local v,err=B.checkedRecord('marketSamples',tostring(item));if err then return nil,err end; if not array(v,32) then return nil,'invalid history' end; local q,e=N.priceQuality(v); if not q then return nil,e end
    q.latest=v[#v];q.change=v[#v]-v[1];return q
end
function N.annotateEncounter(encounter,key,text)
    if not H.id(encounter) or not id(key) or not H.str(text,160) then return nil,'invalid annotation' end
    if not plain(R.ask(S.coach.review,encounter)) then return nil,'unknown encounter' end
    local t=section('annotations',false);local raw=t and rawget(t,key);local old=fetch('annotations',key)
    if not R.readable(raw) or (raw~=nil and (not plain(old) or not D.equal(raw,old) or old.encounter~=encounter or not H.str(old.text,160))) then return nil,'existing note belongs to another encounter or is malformed' end
    return store('annotations',key,{encounter=encounter,text=text},64)
end
function N.annotations(encounter)
    if not H.id(encounter) then return {} end; local out={}
    for _,k in ipairs(keys('annotations')) do local v=B.checkedRecord('annotations',k);if plain(v) and v.encounter==encounter and H.str(v.text,160) then out[#out+1]={key=k,text=v.text} end end; return out
end
function N.goalProgress(key,value)
    local g=N.goal(key); if not plain(g) or not number(g.target,0,1e9) or not number(value,0,1e9) then return nil,'invalid goal observation' end
    return appendSample('goalSamples',key,value,48,32,0,1e9)
end
function N.goalReview(key)
    if not id(key) then return nil,'invalid goal key' end
    local g=N.goal(key);local v,e=B.checkedRecord('goalSamples',key);if e then return nil,e end;if not plain(g) or not H.str(g.label,120) or not number(g.target,0,1e9) or not array(v,32) or #v==0 then return nil,'no progress' end
    for _,x in ipairs(v) do if not number(x,0,1e9) then return nil,'invalid progress' end end
    return {label=g.label,target=g.target,latest=v[#v],change=v[#v]-v[1],samples=#v,achieved=v[#v]>=g.target}
end
function N.draftDiff(key)
    local v=N.draft(key);if not plain(v) then return nil,'unknown draft' end; local out={}
    for k,x in pairs(v) do local current=R.field(ns.db,k); if R.readable(current) and (type(current)=='boolean' or R.number(current) or H.str(current,128)) and type(current)==type(x) and current~=x then out[#out+1]={key=k,current=current,proposed=x} end end
    table.sort(out,function(a,b)return a.key<b.key end);return out
end
-- Pass 3: player-operated capture and connected read-only analysis.
-- Stopwatch state is deliberately session-only; no automatic movement or event registration.
local trip
function N.travelStart(key)
    if R.inCombat() or not id(key) or trip then return nil,'invalid key or active trip' end
    local at=R.number(R.ask(GetTime)); if not number(at,0,1e12) then return nil,'clock unavailable' end
    trip={context=B.captureOwner(),key=key,at=at,root=ns.root,db=ns.db,profile=ns.profile,character=R.ask(ns.CharKey,ns)};return true
end
function N.travelStatus()
    if not trip then return nil,'no active trip' end
    local character=R.ask(ns.CharKey,ns)
    if not B.sameOwner(trip.context) or not R.readable(trip.character) or not R.readable(character) or trip.character~=character then return nil,'trip owner changed; cancel stopwatch' end
    local at=R.number(R.ask(GetTime));if not number(at,trip.at,trip.at+86400) then return nil,'invalid elapsed time' end
    return {key=trip.key,seconds=at-trip.at}
end
function N.travelStop()
    if R.inCombat() then return nil,'outside combat only' end
    local v,e=N.travelStatus();if not v then return nil,e end
    local ok,err=N.travelSample(v.key,v.seconds);if ok then trip=nil end;return ok,err
end
function N.travelCancel()
    if R.inCombat() or not trip then return nil,'no cancellable trip' end;trip=nil;return true
end
-- Re-estimate only the travel portion of route segments with matching observation keys.
function N.observedRoute(key)
    local base=N.routeScore((B.checkedRecord('routes',key)));if not base then return nil,'unknown route' end
    local adjusted,matched={},0
    for _,v in ipairs(base.segments) do
        local sample
        if id(v.label) and v.travel>0 then
            local bucket,err=B.readSection('travelSamples');if not bucket then return nil,err end
            if bucket and rawget(bucket,v.label)~=nil then
                local reason;sample,reason=N.travelEstimate(v.label)
                if not sample then return nil,reason end
            end
        end
        local travel=v.travel
        if sample and sample.samples>=2 and travel>0 then travel=sample.median;matched=matched+1 end
        adjusted[#adjusted+1]={label=v.label,seconds=v.seconds-v.travel+travel,travel=travel,xp=v.xp}
    end
    local estimate,e=N.routeScore(adjusted);if not estimate then return nil,e end
    return {original=base,estimate=estimate,matched=matched,deltaSeconds=estimate.seconds-base.seconds}
end
-- Read the current house only, through the existing price service. Never mix manually
-- entered history with auction observations or silently use another addon's estimates.
function N.layoutDiff(a,b)
    local x,y=N.loadLayout(a),N.loadLayout(b);if not x or not y then return nil,'unknown layout' end
    local left,right,all={},{},{}
    for _,v in ipairs(x.panels) do left[v.id]=v;all[v.id]=true end
    for _,v in ipairs(y.panels) do right[v.id]=v;all[v.id]=true end
    local out={};for k in pairs(all) do
        local p,q=left[k],right[k];local change
        if not p then change='Added' elseif not q then change='Removed' elseif p.kind~=q.kind or p.x~=q.x or p.y~=q.y or p.w~=q.w or p.h~=q.h then change='Changed' end
        if change then out[#out+1]={id=k,change=change} end
    end
    table.sort(out,function(a,b)return a.id<b.id end);return out
end
-- Reuse the existing command directory. Only stage text in the chat box on click;
-- never execute a command automatically, including commands that modify settings.
function N.palette(query)
    if not R.string(query) or #query>160 or R.inCombat() then return nil,'invalid search or combat' end
    local c=ns.commandRegistry;local list=c and R.ask(c.directory,query);if not plain(list) then return nil,'directory unavailable' end
    local out={};for _,v in ipairs(list) do
        if #out>=100 then break end
        if plain(v) and H.str(v.path,160) and H.str(v.label,160) then out[#out+1]={path=v.path,label=v.label,available=R.ask(c.available,v)==true} end
    end;return out
end
-- Named snapshots of cumulative callback counters, not live FPS or per-frame timing.
local sessionPerf={}
function N.performanceSample(key)
    if R.inCombat() or not id(key) then return nil,'invalid key or combat' end
    local now=H.epoch();local rows=N.performance(0);if not now or not rows or #rows>512 then return nil,'snapshot unavailable' end
    local ms,calls=0,0;for _,v in ipairs(rows) do ms=ms+v.ms;calls=calls+v.calls end
    if not sessionPerf[key] and H.count(sessionPerf)>=32 then return nil,'session sample limit' end
    sessionPerf[key]={at=now,ms=ms,calls=calls};return true
end
function N.performanceTrend(a,b)
    if not id(a) or not id(b) then return nil,'invalid sample key' end
    local x,y=sessionPerf[a],sessionPerf[b]
    if not plain(x) or not plain(y) or not number(x.at,1,1e12) or not number(y.at,x.at+1,1e12) or not number(x.ms,0,1e15) or not number(y.ms,x.ms,1e15) or not number(x.calls,0,1e15) or not number(y.calls,x.calls,1e15) then return nil,'need ordered non-reset samples' end
    return {seconds=y.at-x.at,ms=y.ms-x.ms,calls=y.calls-x.calls,msPerSecond=(y.ms-x.ms)/(y.at-x.at)}
end
-- Integrated, themed list window; all navigation goes through existing user-clicked commands.
-- Pass 4: explicit edits to named presets, reversible drafts and recovery previews.
function N.editPanel(key, panel, x,y,w,h)
    if R.inCombat() or not id(panel) or not number(x,0,1) or not number(y,0,1) or not number(w,.12,1) or not number(h,.12,1) then return nil,'invalid panel edit' end
    local v=N.loadLayout(key);if not v then return nil,'unknown layout' end
    for _,p in ipairs(v.panels) do if p.id==panel then p.x,p.y,p.w,p.h=x,y,w,h;return N.saveLayout(key,v.panels) end end
    return nil,'unknown panel'
end
function N.layoutTree(key)
    local v=N.loadLayout(key);if not v then return nil,'unknown layout' end
    return v.panels
end
-- Session-only undo journal for named drafts; refuse stale edits or profile/root changes.
local journals, journalOwner = {},nil
local function journal(key,create)
    if not B.sameOwner(journalOwner) then journals={};journalOwner=B.captureOwner() end
    if not id(key) then return nil end
    if not journals[key] and create and H.count(journals)<24 then journals[key]={undo={},redo={}} end
    return journals[key]
end
function N.editDraft(key,values)
    if R.inCombat() or not id(key) then return nil,'invalid draft or combat' end
    local before=N.draft(key);local t=section('drafts',false)
    if t and rawget(t,key)~=nil and not plain(before) then return nil,'malformed draft' end
    local j=journal(key,true);if not j then return nil,'journal unavailable' end
    local ok,e=N.saveSettingsDraft(key,values);if not ok then return nil,e end
    local after=N.draft(key)
    if D.equal(before,after) then return true end
    j.undo[#j.undo+1]={before=before,after=after};if #j.undo>16 then table.remove(j.undo,1) end;j.redo={};return true
end
function N.draftHistory(key,direction,confirm)
    if R.inCombat() or confirm~='CONFIRM' or (direction~='undo' and direction~='redo') then return nil,'confirmation required' end
    local j=journal(key,false);local stack=j and j[direction];local record=stack and stack[#stack];if not record then return nil,'no history' end
    local expected,target;if direction=='undo' then expected,target=record.after,record.before else expected,target=record.before,record.after end
    local t=section('drafts',false);local current=N.draft(key)
    if not t or (rawget(t,key)~=nil and current==nil) or not D.equal(current,expected) then return nil,'draft changed since edit' end
    if target==nil then t[key]=nil else local ok,e=N.saveSettingsDraft(key,target);if not ok then return nil,e end end
    table.remove(stack);local other=direction=='undo' and j.redo or j.undo;other[#other+1]=record;return true
end
function N.draftHistoryCount(key) local j=journal(key,false);return {undo=j and #j.undo or 0,redo=j and #j.redo or 0} end
-- Theme snapshots are independent named versions. Restore to a NEW custom theme only.
function N.captureTheme(key,name)
    if not id(key) or not id(name) or R.inCombat() then return nil,'invalid theme snapshot' end
    local themes=R.field(ns.db,'customThemes');local v=R.field(themes,name);if not plain(v) then return nil,'unknown custom theme' end
    local copy,e=S.clean(v);if e then return nil,e end
    local clean=R.ask(ns.CleanThemeDef,ns,copy);if not plain(clean) then return nil,'theme validation unavailable' end
    local t=section('themeVersions',false);if t and rawget(t,key)~=nil then return nil,'snapshot already exists' end
    return store('themeVersions',key,{name=name,definition=clean},32)
end
function N.restoreTheme(key,name,confirm)
    if R.inCombat() or confirm~='CONFIRM' or not id(name) then return nil,'confirmation required' end
    local v,err=B.checkedRecord('themeVersions',key);if err then return nil,err end;local themes=R.field(ns.db,'customThemes')
    if not plain(v) or not plain(v.definition) or not plain(themes) or rawget(themes,name)~=nil then return nil,'unknown snapshot or existing theme name' end
    local clean=R.ask(ns.CleanThemeDef,ns,v.definition);if not plain(clean) then return nil,'theme validation unavailable' end
    return R.ask(ns.SaveCustomTheme,ns,name,clean)
end
function N.themeVersions() local out={};for _,k in ipairs(keys('themeVersions')) do local v=B.checkedRecord('themeVersions',k);if plain(v) and id(v.name) then out[#out+1]={key=k,name=v.name} end end;return out end
-- Recovery browser uses existing managed-section validators and checksum-aware restore closures.
local recoveryNames={'characters','guideVersions','preferences','weekly'}
local prepared
function N.recoveryBrowser()
    local root=D.store(nil,false);local b=D.store('backups',false);local h=D.store('backupChecksums',false)
    local q=D.store('recoveryQuarantine',false);local rows={};for _,name in ipairs(recoveryNames) do
        local function inspect(parent)
            if not parent then return nil,'Missing' end
            local value=rawget(parent,name);if not R.readable(value) then return nil,'Restricted' end
            if value==nil then return nil,'Missing' end
            return value,D.validateSection(name,value)==true and 'Healthy' or 'Malformed'
        end
        local _,currentState=inspect(root);local backup,backupState=inspect(b)
        if backupState=='Healthy' then local checksum=h and rawget(h,name);if not R.readable(checksum) then backupState='Restricted' elseif checksum==nil then backupState='Unverified' elseif R.string(checksum) and D.digest(backup)==checksum then backupState='Verified' else backupState='Checksum mismatch' end end
        rows[#rows+1]={name=name,current=currentState,backup=backupState,quarantined=q and R.readable(rawget(q,name)) and rawget(q,name)~=nil or false}
    end;return rows
end
function N.recoveryPreview(name)
    prepared=nil;if R.inCombat() or not id(name) then return nil,'invalid recovery section or combat' end
    local view,commit=D.prepareRestore(name);if not view or type(commit)~='function' then return nil,'restore unavailable' end
    prepared={name=name,commit=commit,take=B.newConfirmation(),owner=B.captureOwner(),token={}};view.token=prepared.token;return view
end
function N.quarantinePreview(name)
    prepared=nil;if R.inCombat() or not id(name) then return nil,'invalid quarantine section or combat' end
    local view,commit=D.prepareQuarantineRemoval(name)
    if not view or type(commit)~='function' then return nil,'verified quarantine removal unavailable' end
    prepared={name=name,commit=commit,take=B.newConfirmation(),owner=B.captureOwner(),token={},quarantine=true};view.token=prepared.token;return view
end
function N.quarantineCommit(name,confirm,token)
    if not id(name) or not prepared or not prepared.quarantine or prepared.name~=name or not rawequal(token,prepared.token) then return nil,'preview and confirmation required' end
    local p=prepared;prepared=nil;if not p.take() or confirm~='CONFIRM' or not B.sameOwner(p.owner) then return nil,'confirmation cancelled or expired' end;return p.commit(confirm)
end
function N.recoveryCancel() prepared=nil end
function N.recoveryCommit(name,confirm,token)
    if not id(name) or not prepared or prepared.quarantine or prepared.name~=name or (token and not rawequal(token,prepared.token)) then return nil,'preview and confirmation required' end
    local p=prepared;prepared=nil;if not p.take() or confirm~='CONFIRM' or not B.sameOwner(p.owner) then return nil,'confirmation cancelled or expired' end;return p.commit(confirm)
end
-- Count only carried raw materials; unknown counts are not treated as zero.
function N.compatibility()
    local out={};local get=R.field(C_AddOns,'IsAddOnLoaded');for _,name in ipairs({'Questie','TomTom','Auctionator','TradeSkillMaster','Bartender4','Dominos','ElvUI','ShadowedUnitFrames'}) do local loaded=R.ask(get,name);out[#out+1]={name=name,state=loaded==true and 'Loaded' or (loaded==false and 'Not loaded' or 'Unknown')} end;return out
end
function N.featureReport(key)
    if not id(key) then return nil,'invalid feature' end;local m=R.field(H.modules(),key);local stat=R.field(R.stats(),key);if not plain(m) and not plain(stat) then return nil,'unknown feature or callback' end
    return {state=plain(m) and R.string(m.state),starts=plain(m) and R.number(m.starts),startMS=plain(m) and R.number(m.startMS),calls=plain(stat) and R.number(stat.calls),ms=plain(stat) and R.number(stat.ms),errors=plain(stat) and R.number(stat.errors)}
end
-- Reusable components are copied from validated layouts, never applied to live frames.
function N.captureComponent(key,layout,panel)
    local v=N.loadLayout(layout);if not v or not id(panel) then return nil,'unknown layout or panel' end
    local _,err=B.checkedRecord('components',key);if err then return nil,err end
    for _,p in ipairs(v.panels) do if p.id==panel then return store('components',key,p,48) end end
    return nil,'unknown panel'
end
function N.insertComponent(key,layout,newID,x,y,confirm)
    if R.inCombat() or confirm~='CONFIRM' or not id(newID) or not number(x,0,1) or not number(y,0,1) then return nil,'invalid insertion or confirmation' end
    local p,err=B.checkedRecord('components',key);if err then return nil,err end;local v=N.loadLayout(layout)
    if not plain(p) or not v or #v.panels>=16 then return nil,'unknown component or full layout' end
    for _,entry in ipairs(v.panels) do if entry.id==newID then return nil,'duplicate panel' end end
    p.id,p.x,p.y=newID,x,y;v.panels[#v.panels+1]=p;return N.saveLayout(layout,v.panels)
end
function N.removePanel(layout,panel,confirm)
    if R.inCombat() or confirm~='CONFIRM' or not id(panel) then return nil,'confirmation required' end
    local v=N.loadLayout(layout);if not v or #v.panels<=1 then return nil,'layout must retain a panel' end
    for i,p in ipairs(v.panels) do if p.id==panel then table.remove(v.panels,i);return N.saveLayout(layout,v.panels) end end
    return nil,'unknown panel'
end
-- Library transactions never mutate copied panels already used in layouts.
function N.changeLibrary(kind,key,value,expected,confirm)
    if R.inCombat() or confirm~='CONFIRM' or not id(key) or (kind~='components' and kind~='themeVersions') then return nil,'invalid library transaction' end
    local old,err=B.checkedRecord(kind,key);local t=section(kind,false) -- luacheck: ignore 211
    if err or not D.equal(old,expected) then return nil,'library record changed or malformed' end
    if value==nil then return B.remove(kind,key,expected) end
    if kind=='components' then local checked=N.layoutCheck({value},1920,1080);if not checked then return nil,'invalid component' end;return store(kind,key,checked.panels[1],48) end
    if old~=nil or not plain(value) or not id(value.name) or not plain(value.definition) then return nil,'invalid immutable snapshot' end
    local clean,e=S.clean(value.definition);if e then return nil,e end
    clean=R.ask(ns.CleanThemeDef,ns,clean);if not plain(clean) then return nil,'theme validation unavailable' end
    return store(kind,key,{name=value.name,definition=clean},32)
end
-- Compare the saved definitions; contrast is only measured for explicit text colors.
function N.compareThemes(a,b)
    local x,y=B.checkedRecord('themeVersions',a),B.checkedRecord('themeVersions',b)
    if not plain(x) or not plain(y) or not plain(x.definition) or not plain(y.definition) then return nil,'unknown snapshot' end
    local out={colors={},firstStyle=R.string(x.definition.style),secondStyle=R.string(y.definition.style)}
    for _,key in ipairs({'panel','rim','accent','text'}) do
        local c,d=x.definition[key],y.definition[key]
        if array(c,3) and #c==3 and array(d,3) and #d==3 then
            local delta=0;for i=1,3 do if not number(c[i],0,1) or not number(d[i],0,1) then return nil,'invalid color' end;delta=delta+(c[i]-d[i])^2 end
            out.colors[#out.colors+1]={key=key,first=c,second=d,distance=math.sqrt(delta)}
        end
    end
    out.firstContrast=N.contrast(x.definition.text,x.definition.panel);out.secondContrast=N.contrast(y.definition.text,y.definition.panel)
    return out
end
-- Ordered segment diagnostics: explicit estimates, not geographic heatmaps.
function N.routeDiagnostics(key)
    local v=N.routeScore((B.checkedRecord('routes',key)));if not v then return nil,'unknown route' end
    local out={};for i,s in ipairs(v.segments) do
        out[i]={index=i,label=s.label,xpPerHour=s.xpPerHour,travelShare=s.travel/s.seconds,belowAverage=s.xpPerHour<v.xpPerHour,seconds=s.seconds}
    end;return out
end
-- Local notification inbox: explicit entries only; no interception of game chat.
function N.addNotice(key,text,priority)
    if not H.str(text,160) or not H.id(priority) or priority>3 then return nil,'invalid notice' end
    if not id(key) then return nil,'invalid notice key' end
    local t=section('notices',false);if t and rawget(t,key)~=nil then return nil,'notice already exists' end
    return store('notices',key,{text=text,priority=priority,read=false,at=H.epoch() or 0},64)
end
function N.noticeList(query,unread)
    query=R.string(query) or '';local out={}
    for _,k in ipairs(keys('notices')) do local v=B.checkedRecord('notices',k)
        if plain(v) and H.str(v.text,160) and H.id(v.priority) and v.priority<=3 and type(v.read)=='boolean' and (not unread or not v.read) and v.text:lower():find(query:lower(),1,true) then
            out[#out+1]={key=k,text=v.text,priority=v.priority,read=v.read}
        end
    end;table.sort(out,function(a,b) if a.priority==b.priority then return a.key<b.key end;return a.priority>b.priority end);return out
end
function N.markNotice(key,read)
    if type(read)~='boolean' then return nil,'invalid notice status' end
    local v,e=B.checkedRecord('notices',key);if not v then return nil,e or 'unknown notice' end
    v.read=read;return store('notices',key,v,64)
end
function N.deleteNotice(key,confirm)
    if R.inCombat() or confirm~='CONFIRM' or not id(key) then return nil,'confirmation required' end
    local v,e=B.checkedRecord('notices',key);if not v then return nil,e or 'unknown notice' end;return B.remove('notices',key,v)
end
-- Named contexts are explicitly selected by the player; no automatic protected-frame changes.
local contexts={quest=true,craft=true,combat=true,travel=true,inventory=true}
function N.bindWorkspace(context,layout,confirm)
    if not id(context) or not contexts[context] or confirm~='CONFIRM' or not N.loadLayout(layout) then return nil,'invalid workspace or confirmation' end
    local _,err=B.checkedRecord('workspaces',context);if err then return nil,err end
    return store('workspaces',context,layout,5)
end
function N.workspaceList()
    local out={};for _,k in ipairs(keys('workspaces')) do local v=B.checkedRecord('workspaces',k);if contexts[k] and id(v) then out[#out+1]={context=k,layout=v,available=N.loadLayout(v)~=nil} end end;return out
end
function N.activateWorkspace(context,confirm)
    if not id(context) or not contexts[context] then return nil,'unknown context' end
    return N.applyLayout(B.checkedRecord('workspaces',context),confirm)
end
-- Explicit investment assumptions; break-even counts use net margin, not gross sales.
local function investmentFromCost(qty,sale,fee,setup,days,cost)
    if not H.id(qty) or qty>100000 or not number(sale,0,1e12) or not number(fee,0,.99) or not number(setup,0,1e12) or not number(days,1,365) then return nil,'invalid forecast' end
    if not number(cost,0,1e15) then return nil,'invalid material cost' end
    local gross=qty*sale;local invested=setup+cost
    if gross>1e15 or invested>1e15 then return nil,'investment value exceeds calculation limit' end
    local net=gross*(1-fee);local margin=net-cost;local profit=margin-setup
    local batches=margin>0 and math.ceil(setup/margin) or nil
    if batches and not number(batches,0,1e15) then batches=nil end
    local percent=invested>0 and profit/invested*100 or nil
    if percent and not number(percent,-1e15,1e15) then percent=nil end
    return {complete=true,materialCost=cost,net=net,margin=margin,profit=profit,perDay=profit/days,returnPercent=percent,breakEvenBatches=batches}
end
function N.investment(item,qty,sale,fee,setup,days)
    local plan,e=N.savedSupply(item,qty);if not plan then return nil,e end
    -- Validate assumptions even when prices are incomplete.
    local forecast,err=investmentFromCost(qty,sale,fee,setup,days,plan.knownCost)
    if not forecast then return nil,err end
    if not plan.complete then return {complete=false,missingPrices=plan.missingPrices,costOverflow=plan.costOverflow,knownCost=plan.knownCost} end
    return forecast
end
function N.optimizedInvestment(item,qty,sale,fee,setup,days,inventory,bankAge)
    local best,e=N.optimizeRecipeGraph(item,qty,inventory,bankAge);if not best then return nil,e end
    local v,err=investmentFromCost(qty,sale,fee,setup,days,best.cost);if not v then return nil,err end
    v.costBasis=inventory and 'incremental purchase cost; owned stock excluded' or 'full material cost'
    v.optimization=best;return v
end
-- A route's geographic measurements are explicit map-local points. Never mix maps or invent coordinates.
function N.routePoint(route,index,map,x,y,seconds,xp)
    local v=N.routeScore((B.checkedRecord('routes',route)));if not v or not H.id(index) or not v.segments[index] or not H.id(map) or not number(x,0,100) or not number(y,0,100) or not number(seconds,1,86400) or not number(xp,0,1e9) then return nil,'invalid route observation' end
    local t,err=B.checkedRecord('routePoints',route);if err then return nil,err end
    t=t or {};local checked,e=P.routeForecast(v,t);if not checked then return nil,e end;if #t>=128 then return nil,'observation limit' end
    t[#t+1]={index=index,map=map,x=x,y=y,seconds=seconds,xp=xp,label=v.segments[index].label,basis={seconds=v.segments[index].seconds,travel=v.segments[index].travel,xp=v.segments[index].xp}};return store('routePoints',route,t,24)
end
-- Player-initiated capture uses the existing guarded position provider. Duration and XP remain explicit.
function N.routePointHere(route,index,seconds,xp,confirm)
    if R.inCombat() or confirm~='CONFIRM' then return nil,'confirmation required' end
    local map,x,y=R.ask(R.position)
    if not H.id(map) or not number(x,0,1) or not number(y,0,1) or (x==0 and y==0) then return nil,'player position unavailable' end
    return N.routePoint(route,index,map,x*100,y*100,seconds,xp)
end
function N.routeForecast(key)
    if R.inCombat() or not id(key) then return nil,'invalid route or combat' end
    local base=N.routeScore((B.checkedRecord('routes',key)));if not base then return nil,'unknown route' end
    local t,err=B.checkedRecord('routePoints',key);if err then return nil,err end
    local v,e=P.routeForecast(base,t or {});if not v then return nil,e end
    v.authoredXPPerHour=base.xpPerHour;v.authoredSeconds=base.seconds;return v
end
function N.observedSessions(key,minutes)
    local v,e=N.routeForecast(key);if not v then return nil,e end;return P.forecastSessions(v,minutes)
end
function N.routeHeatmap(route,map)
    if not H.id(map) then return nil,'invalid map' end
    local t,err=B.checkedRecord('routePoints',route);if err then return nil,err end;local v=N.routeScore((B.checkedRecord('routes',route)));if not v or not array(t,128) then return nil,'no observations' end
    local checked,e=P.routeForecast(v,t);if not checked then return nil,e end
    local bins={};local samples,matched,legacy,stale=0,0,0,0
    for _,p in ipairs(t) do
        if not plain(p) or not H.id(p.index) or not H.id(p.map) or not number(p.x,0,100) or not number(p.y,0,100) or not number(p.seconds,1,86400) or not number(p.xp,0,1e9) or not H.str(p.label,80) then return nil,'malformed observation' end
        if p.map==map and v.segments[p.index] and v.segments[p.index].label==p.label then
            local sig=p.basis;local seg=v.segments[p.index]
            if sig==nil then legacy=legacy+1 elseif sig.seconds==seg.seconds and sig.travel==seg.travel and sig.xp==seg.xp then matched=matched+1 else stale=stale+1 end
            local x,y=math.min(9,math.floor(p.x/10)),math.min(9,math.floor(p.y/10));local k=y*10+x
            local b=bins[k] or {x=x,y=y,seconds=0,xp=0,samples=0};bins[k]=b;b.seconds=b.seconds+p.seconds;b.xp=b.xp+p.xp;b.samples=b.samples+1;samples=samples+1
        end
    end
    local out={};for _,b in pairs(bins) do b.xpPerHour=b.xp*3600/b.seconds;out[#out+1]=b end;table.sort(out,function(a,b)return a.y*10+a.x<b.y*10+b.x end);return {map=map,cells=out,samples=samples,matched=matched,legacy=legacy,stale=stale}
end
-- Named dashboards use the registered Sentinel data providers, read only on request.
function N.saveDashboard(key,widgets,confirm)
    if confirm~='CONFIRM' or not array(widgets,12) or #widgets==0 then return nil,'invalid dashboard or confirmation' end
    local seen={};for _,k in ipairs(widgets) do local info=id(k) and S.sourceInfo(k);if not info or not info.panel or seen[k] then return nil,'invalid widget' end;seen[k]=true end
    local _,err=B.checkedRecord('dashboards',key);if err then return nil,err end
    return store('dashboards',key,widgets,24)
end
function N.dashboard(key)
    if R.inCombat() then return nil,'outside combat only' end
    local widgets=B.checkedRecord('dashboards',key);if not array(widgets,12) then return nil,'unknown dashboard' end
    local rows={};for _,k in ipairs(widgets) do if not id(k) then return nil,'malformed widget' end;local info=S.sourceInfo(k);local value=info and info.panel and S.read(k);local text=value and S.showValue(k,value);rows[#rows+1]={key=k,label=info and info.label or k,value=R.string(text)} end;return rows
end
-- Animation keyframes are sampled as a preview plan, not applied to native frames.
function N.saveAnimation(key,frames)
    if not array(frames,16) or #frames<2 then return nil,'invalid timeline' end
    local previous=-1;for _,f in ipairs(frames) do if not plain(f) or not number(f.at,0,5) or f.at<=previous or not number(f.alpha,.35,1) then return nil,'invalid keyframe' end;previous=f.at end
    if frames[1].at~=0 or previous<.5 then return nil,'invalid duration' end
    local _,err=B.checkedRecord('animations',key);if err then return nil,err end
    return store('animations',key,frames,24)
end
local function validatedAnimation(key)
    local frames=B.checkedRecord('animations',key);if not array(frames,16) or #frames<2 then return nil,'invalid timeline' end
    local last=-1;for _,f in ipairs(frames) do if not plain(f) or not number(f.at,0,5) or f.at<=last or not number(f.alpha,.35,1) then return nil,'invalid keyframe' end;last=f.at end
    if frames[1].at~=0 or last<.5 then return nil,'invalid duration' end
    return frames
end
local function sampleFrames(frames,at)
    if R.inCombat() or (S.workbench.stillReason and R.ask(S.workbench.stillReason)) then return {alpha=1,still=true} end
    for i=2,#frames do local a,b=frames[i-1],frames[i];if at<=b.at then return {alpha=a.alpha+(b.alpha-a.alpha)*(at-a.at)/(b.at-a.at),still=false} end end
    return {alpha=frames[#frames].alpha,still=false}
end
function N.animationSample(key,at)
    if not number(at,0,5) then return nil,'invalid time' end
    local frames,e=validatedAnimation(key);if not frames then return nil,e end
    return sampleFrames(frames,at)
end
-- Favorites and safe repair proposals: never overwrite active profile values.
local function eligibleSetting(k)
    if not id(k) or (ns.NotShared and ns.NotShared(k)) then return nil end
    local v=R.field(ns.defaults,k);if type(v)=='boolean' or R.number(v) or H.str(v,128) then return v end
end
-- Resolve detected conflicts through a separate draft, never by disabling another addon.
local conflictPreview,conflictSerial=nil,0
local function conflictPlan(name)
    if R.inCombat() or not id(name) or not plain(ns.db) or type(ns.ConflictFor)~='function' then return nil,'invalid draft or unavailable conflict provider' end
    local t=section('drafts',false);if t and rawget(t,name)~=nil then return nil,'draft already exists' end
    local rows,values={},{}
    for _,r in ipairs(N.conflicts()) do
        if plain(r) and eligibleSetting(r.feature)~=nil and type(eligibleSetting(r.feature))=='boolean' and R.boolean(R.field(ns.db,r.feature))==true and H.str(r.addon,128) then
            values[r.feature]=false;rows[#rows+1]={feature=r.feature,addon=r.addon}
        end
    end
    if #rows==0 or #rows>64 then return nil,'no eligible conflicts or too many' end
    return {root=ns.root,db=ns.db,profile=ns.profile,name=name,rows=rows,values=values}
end
function N.conflictPreview(name)
    conflictPreview=nil;local p,e=conflictPlan(name);if not p then return nil,e end
    conflictSerial=conflictSerial+1;p.token=conflictSerial;p.take=B.newConfirmation();conflictPreview=p;return {token=p.token,name=name,rows=D.copy(p.rows)}
end
function N.conflictCancel() conflictPreview=nil end
function N.conflictCommit(token,confirm)
    local p=conflictPreview;if not p or token~=p.token then return nil,'current preview required' end;conflictPreview=nil
    if not p.take() or confirm~='CONFIRM' then return nil,'confirmation cancelled or expired' end
    local q,e=conflictPlan(p.name);if not q then return nil,e end
    if not rawequal(p.root,q.root) or not rawequal(p.db,q.db) or p.profile~=q.profile or not D.equal(p.rows,q.rows) then return nil,'conflicts changed; preview again' end
    return N.editDraft(p.name,q.values)
end
function N.favorite(k,on)
    if R.inCombat() or eligibleSetting(k)==nil or type(on)~='boolean' then return nil,'invalid favorite' end
    if on then return store('favorites',k,true,64) end
    local old,e=B.checkedRecord('favorites',k);if e then return nil,e end;if old==nil then return true end;return B.remove('favorites',k,old)
end
function N.favorites()
    local out={};for _,k in ipairs(keys('favorites')) do if fetch('favorites',k)==true and eligibleSetting(k)~=nil then local v=R.field(ns.db,k);if R.readable(v) then out[#out+1]={key=k,value=v} else out[#out+1]={key=k} end end end;return out
end
function N.repairPreview()
    local out={};if not plain(ns.defaults) or not plain(ns.db) then return out end
    for k in pairs(ns.defaults) do local d=eligibleSetting(k);local v=rawget(ns.db,k)
        if d~=nil and v~=nil and (not R.readable(v) or type(v)~=type(d) or (type(d)=='number' and not R.number(v))) then out[#out+1]={key=k,proposed=d} end
    end;table.sort(out,function(a,b)return a.key<b.key end);return out
end
function N.repairDraft(name,confirm)
    if R.inCombat() or confirm~='CONFIRM' or not id(name) or fetch('drafts',name)~=nil then return nil,'new draft and confirmation required' end
    local t=section('drafts',false);if t and rawget(t,name)~=nil then return nil,'draft exists' end
    local rows=N.repairPreview();if #rows==0 or #rows>64 then return nil,'no repairable settings or too many' end
    local v={};for _,r in ipairs(rows) do v[r.key]=r.proposed end;return N.editDraft(name,v)
end
-- Derived map intensity, no invented geographic data. Empty cells remain empty.
function N.heatmapVisual(route,map)
    local v,e=N.routeHeatmap(route,map);if not v then return nil,e end
    local max=0;for _,b in ipairs(v.cells) do max=math.max(max,b.xpPerHour) end
    local cells={};for _,b in ipairs(v.cells) do cells[#cells+1]={x=b.x/10,y=b.y/10,w=.1,h=.1,intensity=max>0 and b.xpPerHour/max or 0,label=string.format('%.0f',b.xpPerHour)} end;return cells
end
function N.encounterSummary(index)
    if not H.id(index) then return nil,'invalid encounter' end
    local v=R.ask(S.coach.review,index);if not plain(v) then return nil,'unavailable encounter' end
    local out={};for _,k in ipairs({'seconds','observedDps','observedHps','interrupts','dropped'}) do local n=number(R.field(v,k),0,1e12);if n then out[#out+1]={key=k,value=n} end end;return out
end
-- Explicit refresh of diagnostics into a deduplicated inbox; never automatic gameplay actions.
function N.collectDiagnostics(budget)
    if R.inCombat() then return nil,'outside combat only' end
    local rows,e=N.performance(budget);if not rows then return nil,e end
    local n,seen=0,{};for _,v in ipairs(N.noticeList()) do seen[v.text]=true end;for _,v in ipairs(rows) do if v.over and n<10 then
        local text='Callback budget: '..v.key;local t=section('notices',false);local slot=1
        while t and rawget(t,'perf_'..slot)~=nil and slot<=128 do slot=slot+1 end
        if slot<=128 and not seen[text] and N.addNotice('perf_'..slot,text,2) then n=n+1;seen[text]=true end
    end end;return n
end
-- Pass 8: advisory market targets and dependency inspection.
function N.watchMarket(item,target,confirm)
    if confirm~='CONFIRM' or not H.id(item) or not number(target,1,1e12) then return nil,'invalid target or confirmation' end
    local key=tostring(item);local t=section('marketWatch',false);local raw=t and rawget(t,key);local old=fetch('marketWatch',key)
    if not R.readable(raw) or (raw~=nil and (not plain(old) or not D.equal(raw,old) or old.item~=item or not number(old.target,1,1e12))) then return nil,'malformed watch record' end
    return store('marketWatch',key,{item=item,target=target},64)
end
function N.marketWatch()
    local out={};local raw,e=B.readSection('marketWatch');if not raw then return nil,e end;for _,k in ipairs(keys('marketWatch')) do local v=B.checkedRecord('marketWatch',k)
        if plain(v) and H.id(v.item) and tostring(v.item)==k and number(v.target,1,1e12) then local m=N.houseMarket(v.item,true);out[#out+1]={item=v.item,target=v.target,latest=m and m.latest,age=m and m.age,met=m and number(m.age,0,7) and m.latest<=v.target} end
    end;return out
end
function N.unwatchMarket(item,confirm)
    if R.inCombat() or confirm~='CONFIRM' or not H.id(item) then return nil,'invalid item or confirmation' end
    local t=section('marketWatch',false);local key=tostring(item);local raw=t and rawget(t,key);local old=fetch('marketWatch',key);if not R.readable(raw) or not plain(old) or not D.equal(raw,old) or old.item~=item or not number(old.target,1,1e12) then return nil,'unknown or malformed watch record' end;return B.remove('marketWatch',key,old)
end
function N.dependencyDirectory()
    local m=R.ask(H.modules);if not plain(m) then return nil,'unavailable modules' end
    local out={};for k,v in pairs(m) do if id(k) and plain(v) and array(v.requires,64) then
        local deps,missing={},{};for _,d in ipairs(v.requires) do if id(d) then deps[#deps+1]=d;if not m[d] then missing[#missing+1]=d end end end;table.sort(deps);table.sort(missing)
        out[#out+1]={key=k,state=R.string(v.state) or '?',requires=deps,missing=missing}
    end end;table.sort(out,function(a,b)return a.key<b.key end);return out
end
-- Dragging edits a private normalized draft; only explicit commit changes a preset.
local L=assert(ns.nexusLayout,'Nexus layout must load first')
local layoutDraft
function N.beginLayoutEdit(key)
    local d,e=L.begin(N,key);if not d then return nil,e end;layoutDraft=d;return true
end
function N.layoutEditDraft() return L.current(layoutDraft) end
function N.moveLayoutDraft(panel,x,y) return L.move(layoutDraft,panel,x,y) end
function N.resizeLayoutDraft(panel,w,h) return L.resize(layoutDraft,panel,w,h) end
function N.alignLayoutDraft(panel,edge) return L.align(layoutDraft,panel,edge) end
function N.layoutDraftHistory(direction) return L.history(layoutDraft,direction) end
function N.layoutDraftSelect(panel) return L.select(layoutDraft,panel) end
function N.layoutDraftInsert(component,newID) return L.insert(layoutDraft,component,newID) end
function N.layoutDraftRemove(panel) return L.remove(layoutDraft,panel) end
function N.layoutDraftOptions(snap,collision) return L.options(layoutDraft,snap,collision) end
-- Derived encounter totals are estimates from observed rates, not full combat logs.
function N.encounterEfficiency(index)
    if not H.id(index) then return nil,'invalid encounter' end
    local v=R.ask(S.coach.review,index);if not plain(v) then return nil,'unavailable encounter' end
    local seconds=number(R.field(v,'seconds'),.001,86400);if not seconds then return nil,'invalid duration' end
    local out={seconds=seconds};local d,h,i=number(R.field(v,'observedDps'),0,1e12),number(R.field(v,'observedHps'),0,1e12),number(R.field(v,'interrupts'),0,1e9)
    if d then out.estimatedDamage=d*seconds end;if h then out.estimatedHealing=h*seconds end;if i then out.interruptsPerMinute=i*60/seconds end;return out
end
-- Named economy reports reuse current-house records and retain missing values.
function N.saveEconomyReport(key,items,confirm)
    if confirm~='CONFIRM' or not array(items,32) or #items==0 then return nil,'invalid report or confirmation' end
    local seen={};for _,v in ipairs(items) do if not H.id(v) or seen[v] then return nil,'invalid item list' end;seen[v]=true end
    if not id(key) then return nil,'invalid report name' end
    local t=section('economyReports',false);local raw=t and rawget(t,key)
    if not R.readable(raw) then return nil,'malformed report' end
    if raw~=nil then
        local old=fetch('economyReports',key);if not array(old,32) or #old==0 or not D.equal(raw,old) then return nil,'malformed report' end
        local prior={};for _,v in ipairs(old) do if not H.id(v) or prior[v] then return nil,'malformed report' end;prior[v]=true end
    end
    return store('economyReports',key,items,24)
end
function N.economyReport(key)
    if R.inCombat() then return nil,'outside combat only' end
    local items,err=B.checkedRecord('economyReports',key);if err then return nil,err end;if not array(items,32) or #items==0 then return nil,'unknown or malformed report' end
    local out,seen={},{};for _,v in ipairs(items) do if not H.id(v) or seen[v] then return nil,'malformed report' end;seen[v]=true;local m=N.houseMarket(v);out[#out+1]={item=v,latest=m and m.latest,age=m and m.age,confidence=m and m.confidence} end;return out
end
-- Recommendations reflect observed callback counts only; no fabricated usage history.
function N.usageReview()
    local rows=N.performance(0);if not rows then return nil,'statistics unavailable' end
    table.sort(rows,function(a,b)if a.calls==b.calls then return a.key<b.key end;return a.calls>b.calls end);return rows
end
function N.commitLayoutEdit(confirm)
    local ok,e=L.commit(N,layoutDraft,confirm);if ok then layoutDraft=nil end;return ok,e
end
function N.cancelLayoutEdit() layoutDraft=nil;return true end
-- Pass 10: narrowly scoped, recoverable motion overrides. No arbitrary live setting writes.
local overrideKeys={reduceMotion=true,safeFlash=true}
local overrideOwner
local function activeProfile()
    if not plain(ns.root) or not plain(ns.db) or not H.str(ns.profile,128) then return nil end
    local profiles=rawget(ns.root,'profiles')
    if not plain(profiles) or not rawequal(rawget(profiles,ns.profile),ns.db) then return nil end
    return ns.profile
end
function N.overridePreview(name)
    local draft=N.draft(name);local profile=activeProfile()
    if not profile or not plain(draft) then return nil,'active profile or draft unavailable' end
    local rows={};for k,v in pairs(draft) do
        if not overrideKeys[k] or v~=true or (ns.NotShared and ns.NotShared(k)) then return nil,'only enabling reduceMotion and safeFlash is supported' end
        local before=R.boolean(rawget(ns.db,k));if before==nil then return nil,'unreadable current setting' end
        if before~=v then rows[#rows+1]={key=k,before=before,after=v} end
    end;table.sort(rows,function(a,b)return a.key<b.key end);return rows
end
function N.overrideBegin(name,confirm)
    if R.inCombat() or confirm~='CONFIRM' then return nil,'confirmation required' end
    local t=section('motionOverride',false);if t and rawget(t,'active')~=nil then return nil,'restore existing override first' end
    local rows,e=N.overridePreview(name);if not rows then return nil,e end;if #rows==0 then return nil,'no changes' end
    -- Write recovery information before changing the live profile. It survives reloads.
    local ok,why=store('motionOverride','active',{profile=activeProfile(),name=name,rows=rows},1);if not ok then return nil,why end
    overrideOwner={root=ns.root,db=ns.db}
    for _,v in ipairs(rows) do ns.db[v.key]=v.after end;return true
end
function N.overrideStatus()
    local v=fetch('motionOverride','active');if not plain(v) or not H.str(v.profile,128) or not id(v.name) or not array(v.rows,2) or #v.rows==0 then return nil,'no readable recovery record' end
    local seen={};for _,r in ipairs(v.rows) do if not plain(r) or not overrideKeys[r.key] or seen[r.key] or r.before~=false or r.after~=true then return nil,'malformed recovery record' end;seen[r.key]=true end
    return v
end
function N.overrideRestore(confirm)
    if R.inCombat() or confirm~='CONFIRM' then return nil,'confirmation required' end
    local v,e=N.overrideStatus();if not v then return nil,e end
    if activeProfile()~=v.profile or (overrideOwner and (not rawequal(overrideOwner.root,ns.root) or not rawequal(overrideOwner.db,ns.db))) then return nil,'switch to original profile first' end
    -- Preserve intervening edits: never overwrite a value that no longer matches the applied override.
    for _,r in ipairs(v.rows) do if R.boolean(rawget(ns.db,r.key))~=r.after then return nil,'settings changed; recovery record retained' end end
    local t=section('motionOverride',false);for _,r in ipairs(v.rows) do ns.db[r.key]=r.before end;t.active=nil;overrideOwner=nil;return true
end
function N.overrideDiscard(confirm)
    if R.inCombat() or confirm~='CONFIRM' then return nil,'confirmation required' end
    local t=section('motionOverride',false);if not t or rawget(t,'active')==nil then return nil,'no recovery record' end
    -- Explicitly abandon the recovery record without changing any live setting.
    t.active=nil;overrideOwner=nil;return true
end
function N.recentSettings()
    if R.inCombat() or type(ns.ShowSettingHistory)~='function' then return nil,'history unavailable' end
    return ns:ShowSettingHistory()
end
-- Session-local subscription. Poll only cached local prices, never request auction data.
local marketMonitor
function N.stopMarketMonitor()
    local m=marketMonitor;if not m then return false end
    local ok=pcall(m.cancel);if not ok then return nil,'monitor cleanup failed' end
    marketMonitor=nil;return true
end
local function monitorScan(m)
    if not B.sameOwner(m.context) or R.now()>=m.untilTime then N.stopMarketMonitor();return 0 end
    if R.inCombat() then return 0 end
    local house=R.ask(ns.PriceHouseKey);if not R.string(house) or house~=m.house then N.stopMarketMonitor();return 0 end
    local watch,err=N.marketWatch();if not watch then N.stopMarketMonitor();return nil,err end
    local added=0;local current={};for _,v in ipairs(watch) do
        local key=tostring(v.item);local prev=m.seen[key];current[key]=true
        if number(v.latest,1,1e12) and number(v.age,0,7) then
            if not v.met then m.seen[key]=nil
            elseif prev~=v.target and added<8 then
                local text='Market target met: '..key..' ('..tostring(v.latest)..' / '..tostring(v.target)..')'
                local t=section('notices',false);local slot=1;while t and rawget(t,'market_'..slot)~=nil and slot<=128 do slot=slot+1 end
                if slot<=128 and N.addNotice('market_'..slot,text,2) then m.seen[key]=v.target;added=added+1 end
            end
        end
    end
    for k in pairs(m.seen) do if not current[k] then m.seen[k]=nil end end
    return added
end
function N.startMarketMonitor(minutes,confirm)
    if R.inCombat() or confirm~='CONFIRM' or not number(minutes,1,60) or marketMonitor then return nil,'invalid duration, confirmation or existing monitor' end
    if not activeProfile() then return nil,'profile unavailable' end
    local house=R.ask(ns.PriceHouseKey);if not (R.string(house) and #house<=128 and house:match('^[^|%c]+|%a+$')) then return nil,'house unavailable' end
    local m={context=B.captureOwner(),root=ns.root,db=ns.db,profile=ns.profile,house=house,untilTime=R.now()+minutes*60,seen={},failures=0}
    local ok,cancel=pcall(R.every,'nexus:marketMonitor',30,function()
        if marketMonitor~=m then return end
        local success=pcall(monitorScan,m);if success then m.failures=0 else m.failures=m.failures+1;if m.failures>=3 then N.stopMarketMonitor() end end
    end,false)
    if not ok or type(cancel)~='function' then return nil,'monitor driver unavailable' end
    m.cancel=cancel;marketMonitor=m;return true
end
function N.marketMonitorStatus()
    local m=marketMonitor;return {active=m~=nil,seconds=m and math.max(0,m.untilTime-R.now()) or 0,interval=30}
end
-- Focused dependency traversal: accessible list, with missing and reverse edges.
function N.dependencyFocus(key)
    if not id(key) then return nil,'invalid feature' end
    local all,e=N.dependencyDirectory();if not all then return nil,e end
    local selected,dependents;dependents={};for _,v in ipairs(all) do if v.key==key then selected=v end;for _,d in ipairs(v.requires) do if d==key then dependents[#dependents+1]=v.key;break end end end
    if not selected then return nil,'unknown feature' end
    return {key=key,state=selected.state,requires=selected.requires,missing=selected.missing,dependents=dependents}
end
-- Equipment observations are user-captured snapshots, not proof that gear caused a change.
function N.gearCapture(key,encounter,confirm)
    if R.inCombat() or confirm~='CONFIRM' or not id(key) then return nil,'confirmation required' end
    local char=R.ask(ns.CharKey,ns);if not H.str(char,128) or char:match('^Unknown %-') then return nil,'character unavailable' end
    local _,equipped=R.ask(GetAverageItemLevel);equipped=number(equipped,1,10000);if not equipped then return nil,'equipped item level unavailable' end
    local v={character=char,equipped=equipped,at=H.epoch() or 0}
    if encounter~=nil then
        if not H.id(encounter) then return nil,'invalid encounter' end
        local review=R.ask(S.coach.review,encounter);if not plain(review) or not number(review.seconds,1,86400) then return nil,'encounter unavailable' end
        v.seconds=review.seconds;v.dps=number(review.observedDps,0,1e12);v.hps=number(review.observedHps,0,1e12)
    end
    local _,err=B.checkedRecord('gearSamples',key);if err then return nil,err end
    return store('gearSamples',key,v,32)
end
function N.gearCompare(a,b)
    local x,e=B.checkedRecord('gearSamples',a);if e then return nil,e end
    local y,err=B.checkedRecord('gearSamples',b);if err then return nil,err end
    if not plain(x) or not plain(y) or not H.str(x.character,128) or x.character~=y.character or not number(x.equipped,1,10000) or not number(y.equipped,1,10000) then return nil,'need same-character gear snapshots' end
    local out={first=x.equipped,second=y.equipped,delta=y.equipped-x.equipped}
    for _,k in ipairs({'dps','hps'}) do if number(x[k],0,1e12) and number(y[k],0,1e12) then out[k]=y[k]-x[k] end end
    return out
end
-- Pass 11: measured startup costs, bounded dependency previews and explicit advisory scenarios.
function N.startupCosts(limit)
    if not H.id(limit) or limit>32 then return nil,'invalid limit' end
    local costs=ns.moduleCost;if not plain(costs) then return nil,'startup measurements unavailable' end
    local rows,total,late={},0,0
    local later=ns.startupLaterKeys
    for k,v in pairs(costs) do
        if id(k) and plain(v) and number(v.ms,0,1e9) then
            local deferred=R.field(later,k)==true
            total=total+v.ms;if deferred then late=late+v.ms end
            rows[#rows+1]={key=k,ms=v.ms,later=deferred}
        end
    end
    table.sort(rows,function(a,b) if a.ms==b.ms then return a.key<b.key end;return a.ms>b.ms end)
    local count=#rows;while #rows>limit do table.remove(rows) end
    return {rows=rows,total=total,deferred=late,count=count}
end
function N.rewardCompare(current,candidates)
    if not number(current,1,10000) or not array(candidates,20) or #candidates==0 then return nil,'invalid equipment comparison' end
    local rows={};local seen={}
    for _,v in ipairs(candidates) do
        if not plain(v) or not H.id(v.item) or seen[v.item] or not number(v.level,1,10000) then return nil,'invalid reward' end
        seen[v.item]=true;rows[#rows+1]={item=v.item,level=v.level,delta=v.level-current}
    end
    table.sort(rows,function(a,b) if a.delta==b.delta then return a.item<b.item end;return a.delta>b.delta end)
    return rows
end
function N.detourCompare(route,seconds,xp,skill,required)
    local base=N.routeScore((B.checkedRecord('routes',route)))
    if not base or not number(seconds,1,86400) or not number(xp,0,1e9) or not number(skill,0,10000) or not number(required,0,10000) then return nil,'invalid detour scenario' end
    local rate=(base.xp+xp)*3600/(base.seconds+seconds)
    return {eligible=skill>=required,skillShortfall=math.max(0,required-skill),baseRate=base.xpPerHour,withDetour=rate,delta=rate-base.xpPerHour,addedSeconds=seconds}
end
function N.recommendations()
    local rows={};local d=N.repairPreview()
    if #d>0 then rows[#rows+1]={key='repair',reason='Configuration issues',count=#d} end
    local costs=N.startupCosts(5);local budget=R.ask(ns.StartupBudget)
    if costs and number(budget,1,60000) then local count=0;for _,v in ipairs(costs.rows) do if v.ms>budget then count=count+1 end end;if count>0 then rows[#rows+1]={key='startupchart',reason='Measured startup costs above budget',count=count} end end
    local notices=N.noticeList(nil,true);if #notices>0 then rows[#rows+1]={key='inbox unread',reason='Unread notifications',count=#notices} end
    return rows
end

-- Pass 12: scoped accessibility preferences and explicit timeline review.
local accessViews={inbox=true,timeline=true}
function N.saveAccess(view,minimum,details,confirm)
    if not id(view) or not accessViews[view] or not H.id(minimum) or minimum>3 or (view=='timeline' and minimum~=1) or type(details)~='boolean' or confirm~='CONFIRM' then return nil,'invalid accessibility preference or confirmation' end
    local _,err=B.checkedRecord('accessProfiles',view);if err then return nil,err end
    return store('accessProfiles',view,{minimum=minimum,details=details},2)
end
function N.access(view)
    if not id(view) or not accessViews[view] then return nil,'unknown view' end
    local v,e=B.checkedRecord('accessProfiles',view);if e then return nil,e end
    if v==nil then
        return {minimum=1,details=true}
    end
    if not plain(v) or not H.id(v.minimum) or v.minimum>3 or (view=='timeline' and v.minimum~=1) or type(v.details)~='boolean' then return nil,'malformed accessibility preference' end
    return v
end
function N.accessInbox()
    local v,e=N.access('inbox');if not v then return nil,e end
    local out={};for _,n in ipairs(N.noticeList(nil,true)) do if n.priority>=v.minimum then out[#out+1]={key=n.key,text=n.text,priority=n.priority,detail=v.details and tostring(n.priority) or ''} end end
    return out
end
function N.readPriorityNotice()
    if R.inCombat() then return nil,'outside combat only' end
    local v,e=N.accessInbox();if not v or #v==0 then return nil,e or 'no matching unread notice' end
    return R.ask(ns.ScreenReaderSpeak,v[1].text)
end
function N.timeline(index,from,to,kind)
    if R.inCombat() or not H.id(index) or index>30 or not number(from,0,86400) or not number(to,from,86400) then return nil,'invalid timeline range' end
    local kinds={interrupt=true,damage=true,healing=true,consumables=true,procs=true,mechanic=true}
    if kind and (not id(kind) or not kinds[kind]) then return nil,'invalid event type' end
    local v=H.combat and R.ask(H.combat.replay,index,from,to)
    if not plain(v) or not array(v.events,600) or not number(v.seconds,0,86400) or not number(v.dropped,0,1e9) then return nil,'timeline unavailable' end
    local out={events={},dropped=v.dropped,seconds=v.seconds}
    for _,event in ipairs(v.events) do
        if not plain(event) or not id(event.kind) or not kinds[event.kind] or not number(event.t,from,to) or not H.id(event.spell) or not number(event.amount,0,1e12) then return nil,'malformed timeline event' end
        if not kind or kind==event.kind then out.events[#out.events+1]={t=event.t,kind=event.kind,spell=event.spell,amount=event.amount} end
    end
    return out
end
function N.editKeyframe(key,index,at,alpha,confirm)
    if R.inCombat() or confirm~='CONFIRM' or not H.id(index) or not number(at,0,5) or not number(alpha,.35,1) then return nil,'invalid keyframe or confirmation' end
    local f=B.checkedRecord('animations',key);if not array(f,16) or index>#f then return nil,'unknown keyframe' end
    f[index]={at=at,alpha=alpha};return N.saveAnimation(key,f)
end
function N.animationFrames(key)
    local v=N.animationSample(key,0);if not v then return nil,'invalid timeline' end
    return B.checkedRecord('animations',key)
end

-- Pass 13: explicit local planning inputs and scoped contrast profiles.
function N.saveContrastProfile(key,fg,bg,confirm)
    if key=='default' or confirm~='CONFIRM' or not N.contrast(fg,bg) then return nil,'invalid colors or confirmation' end
    local _,err=B.checkedRecord('contrastProfiles',key);if err then return nil,err end
    return store('contrastProfiles',key,{fg=fg,bg=bg},16)
end
function N.contrastProfile(key)
    local v=B.checkedRecord('contrastProfiles',key)
    if not plain(v) then return nil,'unknown contrast profile' end
    local result,e=N.contrast(v.fg,v.bg);if not result then return nil,e end
    result.fg=v.fg;result.bg=v.bg;return result
end
function N.sourcing(qty,offers)
    if not H.id(qty) or qty>10000000 or not array(offers,64) or #offers==0 then return nil,'invalid sourcing scenario' end
    local copy={};local seen={}
    for _,o in ipairs(offers) do
        if not plain(o) or not id(o.label) or seen[o.label] or not H.id(o.quantity) or o.quantity>10000000 or not number(o.unitCost,0,1e9) or o.unitCost%1~=0 then return nil,'invalid or duplicate offer' end
        seen[o.label]=true;copy[#copy+1]={label=o.label,quantity=o.quantity,unitCost=o.unitCost}
    end
    table.sort(copy,function(a,b) if a.unitCost==b.unitCost then return a.label<b.label end;return a.unitCost<b.unitCost end)
    local out={cost=0,missing=qty,picks={}}
    for _,o in ipairs(copy) do local n=math.min(out.missing,o.quantity);if n>0 then out.picks[#out.picks+1]={label=o.label,quantity=n,unitCost=o.unitCost};if o.unitCost>(1e15-out.cost)/n then return nil,'sourcing cost exceeds calculation limit' end;out.cost=out.cost+n*o.unitCost;out.missing=out.missing-n end end
    out.complete=out.missing==0;return out
end
function N.objectivePlan(nodes)
    if not plain(nodes) or H.count(nodes)>32 then return nil,'invalid objective graph' end
    local names={};for k,v in pairs(nodes) do
        if not id(k) or not array(v,16) then return nil,'invalid objective' end
        local seen={};for _,d in ipairs(v) do if not id(d) or seen[d] or not nodes[d] then return nil,'unknown or duplicate prerequisite' end;seen[d]=true end
        names[#names+1]=k
    end
    table.sort(names);local state,order={},{}
    local function visit(k)
        if state[k]==1 then return false end;if state[k]==2 then return true end
        state[k]=1;for _,d in ipairs(nodes[k]) do if not visit(d) then return false end end
        state[k]=2;order[#order+1]={key=k,requires=nodes[k]};return true
    end
    for _,k in ipairs(names) do if not visit(k) then return nil,'cyclic objective dependencies' end end
    return order
end
function N.saveObjective(graph,key,deps,confirm)
    if R.inCombat() or confirm~='CONFIRM' or not id(graph) or not id(key) or not array(deps,16) then return nil,'invalid objective or confirmation' end
    local nodes,err=B.checkedRecord('objectiveGraphs',graph);if err then return nil,err end
    local bindings,bindingError=B.checkedRecord('objectiveQuests',graph);if bindingError then return nil,bindingError end
    for node in pairs(bindings or {}) do if not nodes or not nodes[node] then return nil,'orphan quest binding' end end
    nodes=nodes or {};if not plain(nodes) then return nil,'malformed saved graph' end
    nodes[key]=deps;local plan,e=N.objectivePlan(nodes);if not plan then return nil,e end
    return store('objectiveGraphs',graph,nodes,12)
end
function N.savedObjectives(graph)
    local nodes,e=B.checkedRecord('objectiveGraphs',graph);if not nodes then return nil,e or 'unknown objective graph' end
    return N.objectivePlan(nodes)
end

-- Pass 14: persistent manual preparation checklists, objective layers and owned preview contrast.
function N.preparation(key)
    local v=fetch('preparation',key);local bucket=section('preparation',false)
    if not id(key) or not bucket or not D.equal(rawget(bucket,key),v) then return nil,'malformed checklist' end
    if not array(v,24) or #v==0 then return nil,'unknown or malformed preparation profile' end
    local seen={};local done=0
    for _,r in ipairs(v) do
        if not plain(r) or not id(r.key) or seen[r.key] or not R.readable(r.done) or type(r.done)~='boolean' then return nil,'malformed checklist' end
        seen[r.key]=true;if r.done then done=done+1 end
    end
    return {items=v,done=done,total=#v}
end
function N.savePreparation(key,items,confirm)
    if R.inCombat() or not id(key) or confirm~='CONFIRM' or not array(items,24) or #items==0 then return nil,'invalid checklist or confirmation' end
    local seen,out={},{};for _,k in ipairs(items) do if not id(k) or seen[k] then return nil,'invalid or duplicate task' end;seen[k]=true;out[#out+1]={key=k,done=false} end
    local t,e=B.readSection('preparation');if not t then return nil,e end;local existing=rawget(t,key);if not R.readable(existing) or existing~=nil then return nil,'profile already exists or is restricted' end
    local rules,err=B.checkedRecord('preparationItems',key);if err then return nil,err end;if rules and next(rules) then return nil,'orphan preparation requirements; remove them before creating checklist' end
    return store('preparation',key,out,24)
end
function N.preparationMark(key,task,done,confirm)
    if R.inCombat() or confirm~='CONFIRM' or not id(task) or not R.readable(done) or type(done)~='boolean' then return nil,'invalid task or confirmation' end
    local v,e=N.preparation(key);if not v then return nil,e end
    for _,r in ipairs(v.items) do if r.key==task then r.done=done;return store('preparation',key,v.items,24) end end
    return nil,'unknown task'
end
function N.preparationReset(key,confirm)
    if R.inCombat() or confirm~='CONFIRM' then return nil,'confirmation required' end
    local v,e=N.preparation(key);if not v then return nil,e end
    for _,r in ipairs(v.items) do r.done=false end;return store('preparation',key,v.items,24)
end
-- Checklist lifecycle transaction: preserve unaffected profiles and task confirmations.
local prepPending
function N.cancelPreparationEdit() prepPending=nil end
function N.previewPreparationEdit(key,items,rules,remove)
    prepPending=nil
    if R.inCombat() or not id(key) or not R.readable(remove) or type(remove)~='boolean' then return nil,'invalid checklist or combat' end
    local owner=D.section(ns.root,'nexusWorkbench','schema',1,false)
    local old=section('preparation',false)
    if not owner or not old or not B.checkedRecord('preparation',key) then return nil,'unknown checklist' end
    local _,ruleError=B.checkedRecord('preparationItems',key);if ruleError then return nil,ruleError end
    if not remove then
        if not array(items,24) or #items==0 or not plain(rules) or H.count(rules)>24 then return nil,'invalid checklist' end
        local seen={};for _,r in ipairs(items) do if not plain(r) or not id(r.key) or seen[r.key] or not R.readable(r.done) or type(r.done)~='boolean' then return nil,'invalid task' end;seen[r.key]=true end
        for k,v in pairs(rules) do if not seen[k] or not plain(v) or not H.id(v.item) or not H.id(v.qty) or v.qty>100000 then return nil,'invalid requirement' end end
    end
    local nextItems,nextRules
    if not remove then nextItems,nextRules=items,rules end
    local commit,e=B.prepareCompound({{name='preparation',key=key,value=nextItems,cap=24},{name='preparationItems',key=key,value=nextRules,cap=24}})
    if not commit then return nil,e end
    prepPending={commit=commit,token={}}
    return {token=prepPending.token}
end
function N.commitPreparationEdit(token,confirm)
    local p=prepPending
    if not p or not rawequal(token,p.token) then return nil,'current confirmation required' end
    prepPending=nil
    return p.commit(confirm)
end
function N.objectiveLayers(key)
    local v,e=N.savedObjectives(key);if not v then return nil,e end
    local levels,out={},{};for _,r in ipairs(v) do
        local n=1;for _,d in ipairs(r.requires) do n=math.max(n,levels[d]+1) end
        levels[r.key]=n;out[n]=out[n] or {};out[n][#out[n]+1]=r.key
    end;return out
end
function N.bindPreviewContrast(key,confirm)
    if confirm~='CONFIRM' or not id(key) or (key~='default' and not N.contrastProfile(key)) then return nil,'unknown profile or confirmation required' end
    local _,err=B.checkedRecord('previewAppearance','layout');if err then return nil,err end
    return store('previewAppearance','layout',key,1)
end
function N.layoutPreviewContrast()
    local key=B.checkedRecord('previewAppearance','layout')
    if key and key~='default' then return N.contrastProfile(key) end
end
function N.previewContrast(key)
    if key=='default' then return {fg={1,1,1},bg={.12,.46,.66}} end
    return N.contrastProfile(key)
end

-- Pass 15: resolution profiles and accessibility inspection of normalized Studio layouts.
function N.saveViewport(key,w,h,confirm)
    if confirm~='CONFIRM' or not number(w,320,16384) or not number(h,240,16384) or w%1~=0 or h%1~=0 then return nil,'invalid viewport or confirmation' end
    local _,err=B.checkedRecord('viewports',key);if err then return nil,err end
    return store('viewports',key,{width=w,height=h},12)
end
function N.viewport(key)
    local v=B.checkedRecord('viewports',key);if not plain(v) or not number(v.width,320,16384) or not number(v.height,240,16384) or v.width%1~=0 or v.height%1~=0 then return nil,'unknown viewport' end
    return v
end
function N.inspectLayout(key,viewport)
    if R.inCombat() then return nil,'outside combat only' end
    local layout=N.loadLayout(key);local v=N.viewport(viewport);if not layout or not v then return nil,'unknown layout or viewport' end
    local checked,e=N.layoutCheck(layout.panels,v.width,v.height);if not checked then return nil,e end
    local contrast=N.layoutPreviewContrast() or N.contrast({1,1,1},{.12,.46,.66})
    local issues={};for _,k in ipairs(checked.small) do issues[#issues+1]={kind='Small panel',detail=k} end
    for _,o in ipairs(checked.overlaps) do issues[#issues+1]={kind='Overlap',detail=o.first..' / '..o.second} end
    if not contrast.normalText then issues[#issues+1]={kind='Low normal-text contrast',detail=string.format('%.2f:1',contrast.ratio)} end
    return {width=v.width,height=v.height,issues=issues,pixels=checked.pixels,contrast=contrast.ratio}
end
function N.workspaceFit(context,viewport)
    if not id(context) or not contexts[context] then return nil,'unknown context' end
    return N.inspectLayout(B.checkedRecord('workspaces',context),viewport)
end
-- Explicit allowlisted navigation shortcuts, not global game keybindings.
local navTargets={design='center design',configuration='center configuration',campaign='center campaign',economy='center economy',combat='center combat',diagnostics='center diagnostics',notifications='center notifications',inbox='access inbox',overview='overview',tools='alltools'}
function N.saveNav(key,target,confirm)
    if confirm~='CONFIRM' or not id(target) or not navTargets[target] then return nil,'unknown navigation target or confirmation' end
    local _,err=B.checkedRecord('navShortcuts',key);if err then return nil,err end
    return store('navShortcuts',key,target,20)
end
-- Shared confirmed lifecycle for navigation shortcuts and viewport presets.
-- Read raw storage to distinguish absent entries from malformed/restricted data.
local function presetValid(kind,value)
    if kind=='dashboards' then
        if not array(value,12) or #value==0 then return false end
        local seen={};for _,k in ipairs(value) do if not id(k) or seen[k] then return false end;seen[k]=true end;return true
    end
    if kind=='navShortcuts' then return id(value) and navTargets[value]~=nil end
    if kind=='displayRegions' then return plain(value) and P.region({},1920,1080,value.x,value.y,value.w,value.h)~=nil end
    if kind=='animations' then
        if not array(value,16) or #value<2 then return false end
        local last=-1;for _,f in ipairs(value) do if not plain(f) or not number(f.at,0,5) or f.at<=last or not number(f.alpha,.35,1) then return false end;last=f.at end
        return value[1].at==0 and last>=.5
    end
    return kind=='viewports' and plain(value) and number(value.width,320,16384) and number(value.height,240,16384) and value.width%1==0 and value.height%1==0
end
local function presetRead(kind,key)
    if not id(key) or (kind~='navShortcuts' and kind~='viewports' and kind~='displayRegions' and kind~='animations' and kind~='dashboards') then return nil,false end
    local value,e=B.checkedRecord(kind,key)
    if e or (value~=nil and not presetValid(kind,value)) then return nil,false end
    return value,true
end
function N.changePreset(kind,key,value,expected,confirm)
    if R.inCombat() or confirm~='CONFIRM' then return nil,'confirmation required outside combat' end
    local old,valid=presetRead(kind,key)
    if not valid or not D.equal(old,expected) then return nil,'preset changed or malformed; reopen' end
    if value==nil then
        return B.remove(kind,key,expected)
    end
    if not presetValid(kind,value) then return nil,'invalid preset' end
    if kind=='dashboards' then return N.saveDashboard(key,value,confirm) end
    if kind=='navShortcuts' then return N.saveNav(key,value,confirm) end
    if kind=='displayRegions' then return store(kind,key,value,12) end
    if kind=='animations' then return N.saveAnimation(key,value) end
    return N.saveViewport(key,value.width,value.height,confirm)
end
function N.navList()
    local out={};for _,k in ipairs(keys('navShortcuts')) do local target=B.checkedRecord('navShortcuts',k);if id(target) and navTargets[target] then out[#out+1]={key=k,target=target} end end;return out
end
function N.openNav(key)
    if R.inCombat() then return nil,'outside combat only' end
    local target=B.checkedRecord('navShortcuts',key);if not id(target) or not navTargets[target] then return nil,'unknown shortcut' end
    return N.command(navTargets[target])
end
-- Pass 16: carried-material purchasing estimates using only fresh current-house observations.
-- Native keybinding actions: no replacement of existing keys, no automatic binding writes.
local bindingActions={center='FANTASYGLASSUI_NEXUS',inbox='FANTASYGLASSUI_NEXUSINBOX',overview='FANTASYGLASSUI_NEXUSOVERVIEW'}
function N.bindingDirectory()
    local out={};for _,k in ipairs({'center','inbox','overview'}) do local a,b=R.ask(GetBindingKey,bindingActions[k]);out[#out+1]={target=k,first=R.string(a),second=R.string(b)} end;return out
end
function N.bindingOpen(target)
    if R.inCombat() then return false end
    if target=='center' then return N.center() elseif target=='inbox' then return N.command('access inbox') elseif target=='overview' then return N.command('overview') end
    return nil,'unknown binding destination'
end
assert(ns.nexusInstallMarket)(N)
local function T(s) return ns:Tr(s) end
local UI=assert(ns.nexusActions,'Nexus actions must load first')
local scenarioBack
local function show(title,rows)
    if scenarioBack then rows[#rows+1]={left=T('Edit scenario'),right=T('Back'),click=scenarioBack} end
    return UI.show(title,rows)
end
local function row(l,r,click) return {left=l,right=r,click=click} end
local function open(word,arg) if not R.inCombat() and ns.toolsRegistry then return ns.toolsRegistry.openCommand(word,arg) end end
local canvas,tiles
local V=assert(ns.nexusView,'Nexus view must load first')
local function graphical(title,items,colors)
    local ok,e,c,t=V.render(title,items,colors,N.layoutPreviewContrast(),scenarioBack)
    if ok then UI.invalidate();canvas,tiles=c,t end
    return ok,e
end
function N.visualContrast(key)
    local v,e=N.previewContrast(key);if not v then return nil,e end
    local c=N.contrast(v.fg,v.bg)
    return graphical(T('Contrast sample: ')..key,{{x=.05,y=.1,w=.9,h=.32,label=T('Normal text')..' / '..string.format('%.2f:1',c.ratio)},{x=.05,y=.5,w=.9,h=.32,label=T(c.normalText and 'Normal text contrast passes' or 'Normal text contrast below 4.5:1')}},v)
end
function N.visualObjectives(key)
    local layers,e=N.objectiveLayers(key);if not layers then return nil,e end
    if #layers==0 then return nil,'empty objective graph' end
    if #layers>5 then return N.command('objectives '..key) end
    local items={};for i,layer in ipairs(layers) do
        if #layer>10 then return N.command('objectives '..key) end
        for j,k in ipairs(layer) do local target=k;items[#items+1]={x=(i-1)/#layers,y=(j-1)/#layer,w=.94/#layers,h=.85/#layer,label=k,click=function() N.command('objectivefocus '..key..' '..target) end} end
    end;return graphical('Objective stages (left to right)',items,N.layoutPreviewContrast())
end
function N.visualStartup()
    local v,e=N.startupCosts(10);if not v then return nil,e end
    if #v.rows==0 then return nil,'startup measurements unavailable' end
    local items={};local max=math.max(1,v.rows[1].ms)
    for i,r in ipairs(v.rows) do items[#items+1]={x=0,y=(i-1)/10,w=math.max(.12,r.ms/max),h=.085,intensity=r.later and .45 or .85,label=r.key..' '..string.format('%.1f ms',r.ms)} end
    return graphical('Measured startup costs (not chronological)',items)
end
function N.visualDependencies(key)
    local v,e=N.dependencyFocus(key);if not v then return nil,e end
    if #v.requires>12 or #v.dependents>12 then return N.command('dependencygraph '..key) end
    local items={{x=.35,y=.43,w=.3,h=.14,label=key}}
    local missing={};for _,k in ipairs(v.missing) do missing[k]=true end
    local function column(list,x,provider)
        local h=math.min(.12,.95/math.max(1,#list))
        for i,k in ipairs(list) do local target=k;local absent=provider and missing[k];items[#items+1]={x=x,y=(i-1)*h,w=.32,h=h*.88,label=k,intensity=absent and .25 or .8,click=not absent and function() N.visualDependencies(target) end or nil} end
    end
    column(v.requires,0,true);column(v.dependents,.68,false)
    return graphical('Dependencies: providers left, dependents right',items)
end
function N.visualLayout(key)
    local v=N.loadLayout(key);if not v then return nil,'unknown layout' end;local items={};for _,p in ipairs(v.panels) do local name=p.id;items[#items+1]={x=p.x,y=p.y,w=p.w,h=p.h,label=name,click=function() if not R.inCombat() then N.command('tree '..key) end end} end;return graphical('Layout preview',items,N.layoutPreviewContrast())
end
function N.visualHeatmap(key,map) local v,e=N.heatmapVisual(key,map);if not v then return nil,e end;return graphical('Route heatmap',v) end
function N.visualAnimation(key,at) local v,e=N.animationSample(key,at);if not v then return nil,e end;return graphical('Animation preview',{{x=.2,y=.2,w=.6,h=.6,intensity=v.alpha,label=string.format('%.2f',v.alpha)}}) end
function N.visualEdit(key)
    if not L.valid(layoutDraft) or layoutDraft.key~=key then local ok,e=N.beginLayoutEdit(key);if not ok then return nil,e end end
    local items={};for _,p in ipairs(layoutDraft.panels) do local panel=p.id;items[#items+1]={x=p.x,y=p.y,w=p.w,h=p.h,label=(layoutDraft.selected[panel] and "* " or "")..panel,click=function() N.layoutControls(panel) end} end
    local ok,e=graphical('Layout draft: drag panels, then confirm',items,N.layoutPreviewContrast());if not ok then return nil,e end
    for i,p in ipairs(layoutDraft.panels) do local panel=p.id;local b=tiles[i];local sx,sy
        b:RegisterForDrag('LeftButton');b:SetScript('OnDragStart',V.guard(b,function() sx,sy=GetCursorPosition() end))
        b:SetScript('OnDragStop',V.guard(b,function() if R.inCombat() or not sx or not layoutDraft or layoutDraft.key~=key then sx=nil;return end
            local x,y=GetCursorPosition();local scale=R.ask(canvas.plot.GetEffectiveScale,canvas.plot);if number(scale,.01,100) and R.number(x) and R.number(y) and R.number(sx) and R.number(sy) then
                local nx=math.max(0,math.min(1,p.x+(x-sx)/scale/500));local ny=math.max(0,math.min(1,p.y-(y-sy)/scale/320));if N.moveLayoutDraft(panel,nx,ny) then N.visualEdit(key) end
            end;sx=nil
        end))
    end;return true
end
-- Accessible panel controls share the existing draft and require a separate commit.
function N.layoutControls(panel)
    if not L.valid(layoutDraft) or not id(panel) then return nil,'invalid draft' end
    local selected;for _,p in ipairs(layoutDraft.panels) do if p.id==panel then selected=p;break end end
    if not selected then return nil,'unknown panel' end
    local owner=layoutDraft
    local rows={row(panel,string.format('%.0f%% x %.0f%%',selected.w*100,selected.h*100))}
    local function resize(dw,dh)
        return function() if rawequal(owner,layoutDraft) and N.resizeLayoutDraft(panel,math.max(.12,math.min(1,selected.w+dw)),math.max(.12,math.min(1,selected.h+dh))) then N.visualEdit(layoutDraft.key);N.layoutControls(panel) end end
    end
    rows[#rows+1]=row(T('Wider'),'+5%',resize(.05,0));rows[#rows+1]=row(T('Narrower'),'-5%',resize(-.05,0));rows[#rows+1]=row(T('Taller'),'+5%',resize(0,.05));rows[#rows+1]=row(T('Shorter'),'-5%',resize(0,-.05))
    for _,edge in ipairs({'left','right','top','bottom','center'}) do local e=edge;rows[#rows+1]=row(T('Align'),T(e),function() if rawequal(owner,layoutDraft) and N.alignLayoutDraft(panel,e) then N.visualEdit(layoutDraft.key);N.layoutControls(panel) end end) end
    local function act(fn)
        return function() if not rawequal(owner,layoutDraft) or not L.valid(owner) then return false end;local ok,e=fn();if not ok then return show('Layout edit blocked',{row(T(e or 'Unavailable'),''),row(T('Back'),T('Open'),function()return N.layoutControls(panel)end)})end;return N.layoutEditor() end
    end
    rows[#rows+1]=row(T('Toggle group selection'),owner.selected[panel] and T('Selected') or T('Not selected'),act(function()return N.layoutDraftSelect(panel)end))
    rows[#rows+1]=row(T('Remove panel'),T('Draft only'),act(function()return N.layoutDraftRemove(panel)end))
    rows[#rows+1]=row(T('Editor controls'),T('Open'),function()return N.layoutEditor()end)
    return show('Layout draft controls',rows)
end
function N.layoutEditor()
    local d=layoutDraft;if not L.valid(d) then return nil,'no current draft' end
    local rows={row(T('Preview and drag'),T('Open'),function()return N.visualEdit(d.key)end)}
    local function action(fn)
        return function()if layoutDraft~=d or not L.valid(d) then return false end;local ok,e=fn();if not ok then return show('Layout edit blocked',{row(T(e or 'Unavailable'),''),row(T('Back'),T('Open'),N.layoutEditor)})end;return N.layoutEditor()end
    end
    rows[#rows+1]=row(T('Undo'),tostring(#d.undo),action(function()return L.history(d,'undo')end))
    rows[#rows+1]=row(T('Redo'),tostring(#d.redo),action(function()return L.history(d,'redo')end))
    rows[#rows+1]=row(T('Grid snapping'),tostring(d.snap),action(function()return L.options(d,not d.snap,d.collision)end))
    rows[#rows+1]=row(T('Prevent overlap'),tostring(d.collision),action(function()return L.options(d,d.snap,not d.collision)end))
    for _,v in ipairs(d.panels) do local k=v.id;rows[#rows+1]=row(k,d.selected[k] and T('Selected') or T('Edit'),function()return N.layoutControls(k)end)end
    for _,k in ipairs(keys('components')) do local name=k;rows[#rows+1]=row(T('Insert component')..': '..name,T('Draft only'),action(function()return L.insert(d,name)end))end
    rows[#rows+1]=row(T('Save draft'),T('Review'),function()
        if layoutDraft~=d or not L.valid(d) then return false end
        local expected=S.clean(d.panels);local pending=true;d.take=B.newConfirmation();return show('Confirm layout save',{row(d.key,tostring(#expected)..' panels'),row(T('Confirm'),T('Save'),function()if not pending or layoutDraft~=d or not L.valid(d) or not D.equal(expected,d.panels) then return nil,'draft changed' end;pending=false;return N.commitLayoutEdit('CONFIRM')end),row(T('Cancel'),T('Back'),function()pending=false;d.take=nil;return N.layoutEditor()end)})
    end)
    rows[#rows+1]=row(T('Discard draft'),T('Cancel'),function()if layoutDraft==d then return N.cancelLayoutEdit()end end)
    return show('Layout editor',rows)
end
function N.playAnimation(key)
    local first,e=N.animationSample(key,0);if not first then return nil,e end
    local ok,why=N.visualAnimation(key,0);if not ok then return nil,why end;if first.still then return true end
    local frames,e=validatedAnimation(key);if not frames then return nil,e end;local duration=frames[#frames].at;local elapsed=0 -- luacheck: ignore 411
    canvas:SetScript('OnUpdate',function(self,dt)
        if R.inCombat() or not R.frameWritable(self) or not number(dt,0,10) then if R.frameWritable(self,true) then self:SetScript('OnUpdate',nil) end;return end
        elapsed=math.min(duration,elapsed+dt);local v=sampleFrames(frames,elapsed)
        if not v then self:SetScript('OnUpdate',nil);return end
        tiles[1].fill:SetColorTexture(.12,.46,.66,v.alpha);tiles[1].text:SetText(string.format('%.2f',v.alpha))
        if v.still or elapsed>=duration then self:SetScript('OnUpdate',nil) end
    end);return true
end
-- Categorized control center; only explicit user navigation is counted in this session.
local centerGroups={
    {'Design','layout list','themes','components','workspace','dashboards','access','contrastprofiles','viewports','inspectlayouts','regions','animations','scenario layoutpreview','scenario mappreview','scenario animationpreview'},
    {'Configuration','drafts','favorites','recent','repair','conflicts','recommendations','shortcuts','bindings','toolusage','suggesttools','usagehistory'},
    {'Campaign','objectives','tutorial','routes','traveldesk','scenario capturepoint','routeobserve','scenario reward','scenario detour','scenario diagnose','scenario forecast','scenario heatmap','scenario routecompare','scenario sessions','scenario observedsessions'},
    {'Economy','marketwatch','monitor','transfer','recipescan','recipeoptions','supplydesk','sourcingdesk','craftdesk','reportdesk','economyrecovery','scenario manualprice','scenario marketreview','scenario investment','scenario optimizedinvestment'},
    {'Combat','goals','access','preparation','combatmetrics','scenario encounternote','scenario readnotes','scenario goalprogress','scenario goalreview'},
    {'Diagnostics','startupchart','dependencygraph','modulemanage','recovery','compatibility','performance 50','storageaudit','retention','benchmark','budgetmonitor'},
    {'Notifications','access inbox','inbox unread','notes'},
}
local centerLabels={
    routes='Saved routes',traveldesk='Travel observations',['scenario capturepoint']='Capture route position',['scenario encounternote']='Save encounter note',['scenario readnotes']='Read encounter notes',['scenario goalprogress']='Record training progress',['scenario goalreview']='Review training progress',['scenario manualprice']='Record manual market price',['scenario marketreview']='Review manual market history',['scenario layoutpreview']='Layout preview',['scenario mappreview']='Geographic preview',['scenario animationpreview']='Animation preview',
    ['scenario sessions']='Session planning', ['scenario observedsessions']='Observed session planning', ['scenario investment']='Investment forecast', ['scenario optimizedinvestment']='Optimized investment forecast', reportdesk='Economy reports',sourcingdesk='Material sourcing scenario',craftdesk='Crafting scenario',supplydesk='Supply and market planner',recipescan='Discover profession recipes',recipeoptions='Compare saved recipe alternatives',
    ['layout list']='Saved layouts',
    ['drafts']='Settings drafts',
    ['themes']='Theme history',
    ['components']='Component library',
    ['workspace']='Activity workspaces',
    ['dashboards']='Personal dashboards',
    ['access']='Accessibility preferences',
    ['contrastprofiles']='Contrast profiles',
    ['viewports']='Screen resolutions',
    ['inspectlayouts']='Layout inspector',
    ['regions']='Display regions',
    ['animations']='Animation timelines',
    ['favorites']='Favorite settings',
    ['recent']='Recent changes',
    ['repair']='Configuration repair',
    ['conflicts']='Setting conflicts',
    ['recommendations']='Recommendations',
    ['shortcuts']='Navigation shortcuts',
    ['bindings']='Keyboard bindings',
    ['toolusage']='Tool usage',
    ['suggesttools']='Suggested tools',
    ['usagehistory']='Usage history',
    ['objectives']='Objective planning',
    ['tutorial']='Tutorials',
    ['marketwatch']='Market watchlist',
    ['monitor']='Price notifications',
    ['transfer']='Bank withdrawal advice',
    ['goals']='Training goals',
    ['preparation']='Preparation checklists',
    ['combatmetrics']='Combat analysis', ['scenario reward']='Reward comparison', ['scenario detour']='Profession detour', ['scenario diagnose']='Route diagnostics', ['scenario forecast']='Route forecast', ['scenario heatmap']='Route heatmap', ['scenario routecompare']='Compare routes',
    ['startupchart']='Startup costs',
    ['dependencygraph']='Feature dependencies',
    ['modulemanage']='Session feature management',
    ['recovery']='Data recovery',
    ['compatibility']='Addon compatibility',
    ['performance 50']='Callback performance',
    ['storageaudit']='Storage audit', ['economyrecovery']='Economy record recovery',
    ['retention']='Notification retention',
    ['benchmark']='Session benchmark',
    ['access inbox']='Priority inbox',
    ['inbox unread']='Unread notifications',
    ['notes']='Personal notes',
}
local function centerLabel(cmd) return centerLabels[cmd] or cmd end
local centerVisits={}
local toolVisits={}
local allowedTools={}
for _,g in ipairs(centerGroups) do for i=2,#g do allowedTools[g[i]]=true end end
local function usageKey(cmd) return cmd:gsub(' ','_') end
function N.usageHistoryEnabled() return fetch('usageConfig','enabled')==true end
function N.setUsageHistory(on,confirm)
    if confirm~='CONFIRM' or type(on)~='boolean' or R.inCombat() then return nil,'confirmation required' end
    return store('usageConfig','enabled',on,1)
end
function N.clearUsageHistory(confirm)
    if confirm~='CONFIRM' or R.inCombat() then return nil,'confirmation required' end
    local t=section('usageHistory',false)
    if not t then return nil,'history unavailable' end
    for cmd in pairs(allowedTools) do t[usageKey(cmd)]=nil end
    return true
end
function N.toolUsage(historical)
    local out={}
    for cmd in pairs(allowedTools) do
        local v=historical and fetch('usageHistory',usageKey(cmd)) or (not historical and toolVisits[cmd])
        if number(v,1,1000000) and v%1==0 then out[#out+1]={command=cmd,count=v} end
    end
    table.sort(out,function(a,b) if a.count==b.count then return a.command<b.command end;return a.count>b.count end);return out
end
function N.openCenterTool(command)
    if R.inCombat() then return false end
    if not allowedTools[command] then return nil,'unknown center tool' end
    local v,e=N.command(command)
    if v then
        toolVisits[command]=math.min(1000000,(toolVisits[command] or 0)+1)
        if N.usageHistoryEnabled() then
            local k=usageKey(command);local t=section('usageHistory',false);local old=t and R.field(t,k)
            if old==nil or (number(old,0,1000000) and old%1==0) then store('usageHistory',k,math.min(1000000,(old or 0)+1),128) end
        end
    end
    return v,e
end
function N.suggestTools()
    local out={};for _,v in ipairs(N.toolUsage(N.usageHistoryEnabled())) do if v.count>=2 and v.command~='suggesttools' and v.command~='toolusage' and v.command~='usagehistory' then out[#out+1]=v end;if #out>=5 then break end end;return out
end
function N.centerUsage()
    local out={};for _,g in ipairs(centerGroups) do if centerVisits[g[1]] then out[#out+1]={name=g[1],count=centerVisits[g[1]]} end end
    table.sort(out,function(a,b) if a.count==b.count then return a.name<b.name end;return a.count>b.count end);return out
end
function N.center(group)
    if R.inCombat() then return false end
    local rows={}
    if group then
        for _,g in ipairs(centerGroups) do if g[1]:lower()==group then
            centerVisits[g[1]]=math.min(1000000,(centerVisits[g[1]] or 0)+1)
            rows[#rows+1]=row(T('Back to control center'),T('Open'),function() N.center() end)
            for i=2,#g do local cmd=g[i];rows[#rows+1]=row(T(centerLabel(cmd)),T('Open'),function() return N.openCenterTool(cmd) end) end

            if g[1]=='Campaign' then rows[#rows+1]=row(T('Add objective'),T('Open'),function()return N.command('objectives')end) end
            if g[1]=='Design' then rows[#rows+1]=row(T('Save contrast profile'),T('Open'),function()return N.command('contrastprofiles')end) end
            return show(g[1],rows)
        end end
        return nil,'unknown category'
    end
    for _,g in ipairs(centerGroups) do local k=g[1]:lower();rows[#rows+1]=row(T(g[1]),T('Open'),function() N.center(k) end) end
    rows[#rows+1]=row(T('Session navigation usage'),T('Open'),function() N.command('centerusage') end)
    rows[#rows+1]=row(T('All workbench tools'),T('Open'),function() N.show() end)
    rows[#rows+1]=row(T('Graphical control center'),T('Open'),function() N.visualCenter() end)
    -- Preserve the original list as a keyboard-friendly fallback; graphical hub is explicit.
    return show('Nexus control center',rows)
end
-- Graphical navigation uses the same allowlisted tools as the list center.
function N.centerTiles(group)
    local items={};local columns=3
    if group then for _,g in ipairs(centerGroups)do if g[1]:lower()==group and #g+1>15 then columns=4 end end end
    local function add(label,action)
        local i=#items;items[i+1]={x=.02+(i%columns)*(.99/columns),y=.02+math.floor(i/columns)*.19,w=.90/columns,h=.17,label=T(label),click=action}
    end
    if not group then
        for _,g in ipairs(centerGroups) do local k=g[1]:lower();add(g[1],function() N.visualCenter(k) end) end
        add('All workbench tools',function() N.show() end)
        add('List navigation',function() N.center() end)
    else
        local selected;for _,g in ipairs(centerGroups) do if g[1]:lower()==group then selected=g;break end end
        if not selected then return nil,'unknown category' end
        add('Back',function() N.visualCenter() end)
        for i=2,#selected do local cmd=selected[i];add(centerLabel(cmd),function() return N.openCenterTool(cmd) end) end
        add('List navigation',function() N.center(group) end)
    end
    return items
end
function N.visualCenter(group)
    if R.inCombat() then return false end
    local items,e=N.centerTiles(group);if not items then return nil,e end
    local title='Nexus control center';if group then for _,g in ipairs(centerGroups) do if g[1]:lower()==group then title=T('Nexus: ')..T(g[1]);break end end end
    local ok,err=graphical(title,items,N.layoutPreviewContrast())
    if ok and group then for _,g in ipairs(centerGroups) do if g[1]:lower()==group then centerVisits[g[1]]=math.min(1000000,(centerVisits[g[1]] or 0)+1) end end end
    return ok,err
end
function N.show()
    return show('Nexus workbench',{
        row(T('Graphical control center'),T('Open'),function() N.visualCenter() end),
        row(T('Priority inbox'),T('Open'),function() N.command('access inbox') end),
        row(T('Accessibility preferences'),T('Open'),function() N.command('access') end),
        row(T('Encounter event timeline'),T('Open'),function()return N.scenarioDesk('timeline')end),
        row(T('Animation keyframes'),T('Open'),function()return N.scenarioDesk('keyframes') end),
        row(T('Startup cost chart'),T('Open'),function() N.visualStartup() end),
        row(T('Recommendations'),T('Open'),function() N.command('recommendations') end),
        row(T('Quest reward item-level comparison'),T('Open'),function()return N.scenarioDesk('reward')end),
        row(T('Profession detour scenario'),T('Open'),function()return N.scenarioDesk('detour')end),
        row(T('Gear observations'),T('Open'),function()return N.scenarioDesk('gear')end),
        row(T('Recent settings changes'),T('Open'),function() N.recentSettings() end),
        row(T('Market monitor'),T('Open'),function() N.command('monitor') end),
        row(T('Motion override'),T('Open'),function()return N.command('override status') end),
        row(T('Dependency focus'),T('Open'),function()return N.command('dependencygraph') end),
        row(T('Callback activity'),T('Open'),function() N.command('usage') end),
        row(T('Economy report'),T('Open'),function()return N.reportDesk()end),
        row(T('Encounter efficiency'),T('Open'),function()return N.scenarioDesk('efficiency')end),
        row(T('Market watchlist'),T('Open'),function() N.command('marketwatch') end),
        row(T('Module dependencies'),T('Open'),function() N.command('dependencygraph') end),
        row(T('Settings favorites'),T('Open'),function() N.command('favorites') end),
        row(T('Configuration repair preview'),T('Open'),function() N.command('repair') end),
        row(T('Layout preview'),T('Open'),function()return N.scenarioDesk('layoutpreview') end),
        row(T('Geographic preview'),T('Open'),function()return N.scenarioDesk('mappreview') end),
        row(T('Animation preview'),T('Open'),function()return N.scenarioDesk('animationpreview') end),
        row(T('Nexus overview'),T('Open'),function() N.command('overview') end),
        row(T('Workspaces'),T('Open'),function() N.command('workspace') end),
        row(T('Custom dashboards'),T('Open'),function() N.command('dashboards') end),
        row(T('Investment forecast'),T('Open'),function()return N.scenarioDesk('investment')end),
        row(T('Optimized investment forecast'),T('Open'),function()return N.scenarioDesk('optimizedinvestment')end),
        row(T('Route heatmap'),T('Open'),function()return N.scenarioDesk('heatmap')end),
        row(T('Animation timeline'),T('Open'),function()return N.scenarioDesk('animationsample') end),
        row(T('Component templates'),T('Open'),function() N.command('components') end),
        row(T('Theme comparison'),T('Open'),function()return N.scenarioDesk('themecompare')end),
        row(T('Route diagnostics'),T('Open'),function()return N.scenarioDesk('diagnose')end),
        row(T('Observation-based forecast'),T('Open'),function()return N.scenarioDesk('forecast')end),
        row(T('Notification inbox'),T('Open'),function() N.command('inbox') end),
        row(T('Nexus tutorials'),T('Open'),function() N.command('tutorial') end),
        row(T('Layout hierarchy'),T('Open'),function()return N.scenarioDesk('layouttree') end),
        row(T('Settings draft history'),T('Open'),function()return N.scenarioDesk('drafthistory') end),
        row(T('Theme snapshots'),T('Open'),function() N.command('themes') end),
        row(T('Recovery browser'),T('Open'),function() N.command('recovery') end),
        row(T('Compatibility dashboard'),T('Open'),function() N.command('compatibility') end),
        row(T('Inventory supply'),T('Open'),function() return N.command('supplydesk') end),
        row(T('Feature report'),T('Open'),function()return N.scenarioDesk('feature')end),
        row(T('Studio layout designer'),T('Open'),function() open('studio') end),
        row(T('Layout profiles'),T('Open'),function()return N.command('layout list') end),
        row(T('Configuration conflicts'),T('Open'),function() N.command('conflicts') end),
        row(T('Profile differences'),T('Open'),function()return N.scenarioDesk('profilediff') end),
        row(T('Route scenarios'),T('Open'),function() N.command('routes') end),
        row(T('Crafting scenario'),T('Open'),function()return N.command('craftdesk')end),
        row(T('Material sourcing scenario'),T('Open'),function()return N.command('sourcingdesk')end),
        row(T('Supply chain'),T('Open'),function() return N.command('supplydesk') end),
        row(T('Training objectives'),T('Open'),function() N.command('goals') end),
        row(T('Storage trends'),T('Open'),function()return N.scenarioDesk('storage')end),
        row(T('Encounter comparison'),T('Open'),function()return N.scenarioDesk('encounters')end),
        row(T('Performance dashboard'),T('Open'),function() N.command('performance 50') end),
        row(T('Startup time'),T('Open'),function() if ns.ShowStartupTimes then ns:ShowStartupTimes() end end),
        row(T('Command directory'),T('Open'),function() if ns.commandRegistry then ns.commandRegistry.show('') end end),
        row(T('Contrast diagnostics'),T('Open'),function()return N.scenarioDesk('contrast')end),
        row(T('Local priority notes'),T('Open'),function() N.command('notes') end),
        row(T('Travel observations'),T('Open'),function()return N.command('traveldesk') end),
        row(T('Price history'),T('Open'),function()return N.command('marketdesk') end),
        row(T('Encounter notes'),T('Open'),function()return N.scenarioDesk('encounternote') end),
        row(T('Training progress'),T('Open'),function()return N.scenarioDesk('goalprogress') end),
        row(T('Settings draft review'),T('Open'),function()return N.scenarioDesk('draftreview') end),
        row(T('Edit settings draft'),T('Open'),function()return N.command('drafts') end),
        row(T('Travel stopwatch'),T('Open'),function()return N.command('traveldesk') end),
        row(T('Observed route estimate'),T('Open'),function()return N.scenarioDesk('observed')end),
        row(T('Local auction history'),T('Open'),function() return N.command('supplydesk') end),
        row(T('Layout comparison'),T('Open'),function()return N.scenarioDesk('layoutcompare')end),
        row(T('Command palette'),T('Open'),function() N.command('palette') end),
        row(T('Callback history'),T('Open'),function()return N.scenarioDesk('perftrend')end),
    })
end
local function say(v,e) if v then H.say(T('Saved')) else H.say(e or T('Unavailable')) end; return v,e end
-- One editor serves both small preset collections, without changing global bindings or OS resolution.
-- Dashboard drafts retain provider IDs, including currently unavailable providers,
-- until explicitly removed. Provider reads only occur when viewing a saved dashboard.
local function componentLibrary(key)
    local root,db,profile=ns.root,ns.db,ns.profile
    local function current()return not R.inCombat() and rawequal(root,ns.root) and rawequal(db,ns.db) and profile==ns.profile end
    local function back()return componentLibrary(key)end
    local function review(name,old,new,sourceCheck)
        return show('Component change preview',{row(name,new and T('Save template') or T('Remove template')),row(T('Existing layout copies are unchanged'),''),row(T('Confirm component changes'),T('Save'),function()
            if not current() or (sourceCheck and not sourceCheck()) then return say(nil,'source changed; reopen')end
            local ok,e=N.changeLibrary('components',name,new,old,'CONFIRM');if not ok then return say(nil,e)end;return componentLibrary()
        end),row(T('Cancel'),T('Back'),back)})
    end
    if not key then
        local rows={row(T('Capture component from layout'),T('Open'),function()
            local r={};for _,k in ipairs(keys('layouts'))do local layout=k;r[#r+1]=row(k,T('Open'),function()
                local v=N.loadLayout(layout);if not current() or not v then return say(nil,'layout unavailable')end
                local panels={};for _,p in ipairs(v.panels)do local snapshot=D.copy(p);panels[#panels+1]=row(p.id,T('Capture'),function()
                    return UI.objectiveName('Component name','',function(name)
                        if not current() or fetch('components',name)~=nil then return say(nil,'name unavailable')end
                        return review(name,nil,snapshot,function()local now=N.loadLayout(layout);return now and D.equal(now.panels,v.panels)end)
                    end,say)
                end)end;panels[#panels+1]=row(T('Cancel'),T('Back'),back);return show('Choose source panel',panels)
            end)end;r[#r+1]=row(T('Cancel'),T('Back'),back);return show('Choose source layout',r)
        end)};for _,k in ipairs(keys('components'))do local name=k;rows[#rows+1]=row(k,T('Open'),function()return componentLibrary(name)end)end;return show('Component library',rows)
    end
    local old=fetch('components',key);if not plain(old) or not N.layoutCheck({old},1920,1080)then return say(nil,'invalid component')end
    local draft=D.copy(old);local function draw()
        local r={row(key,draft.id)};for _,field in ipairs({'x','y','w','h'})do local f=field;r[#r+1]=row(T('Edit component '..f),tostring(draft[f]),function()return UI.routeValue(f,draft[f],0,1,function(v)if not current()then return false end;draft[f]=v;return draw()end,say)end)end
        r[#r+1]=row(T('Review component changes'),T('Preview'),function()if not N.layoutCheck({draft},1920,1080)then return say(nil,'invalid geometry')end;local proposed=D.copy(draft);return review(key,old,proposed)end)
        r[#r+1]=row(T('Remove component'),T('Preview'),function()return review(key,old,nil)end)
        r[#r+1]=row(T('Insert into layout draft'),T('Open'),function()local rows={};for _,k in ipairs(keys('layouts'))do local name=k;rows[#rows+1]=row(k,T('Open'),function()if not current() or not D.equal(fetch('components',key),old)then return say(nil,'component changed')end;local ok,e=N.beginLayoutEdit(name);if not ok then return say(nil,e)end;ok,e=N.layoutDraftInsert(key);if not ok then N.cancelLayoutEdit();return say(nil,e)end;return N.layoutEditor()end)end;rows[#rows+1]=row(T('Cancel'),T('Back'),draw);return show('Choose destination layout',rows)end)
        r[#r+1]=row(T('Back'),T('Open'),function()return componentLibrary()end);return show('Component editor',r)
    end;return draw()
end
local function dashboardEditor(key,creating)
    local old,valid=presetRead('dashboards',key)
    if not valid or (creating and old~=nil) or (not creating and old==nil) then return say(nil,'dashboard unavailable or already exists') end
    local root,db,profile=ns.root,ns.db,ns.profile
    local draft=D.copy(old) or {};local revision=0
    local function current()
        local v,ok=presetRead('dashboards',key)
        return ok and rawequal(root,ns.root) and rawequal(db,ns.db) and profile==ns.profile and D.equal(v,old) and not R.inCombat()
    end
    local draw
    local function review(remove)
        if not current() or (not remove and not presetValid('dashboards',draft)) then return say(nil,'invalid or changed dashboard') end
        local proposed;if not remove then proposed=D.copy(draft) end
        revision=revision+1;local token=revision
        local r={row(T('Previous'),old and table.concat(old,', ') or T('None')),row(T('Proposed'),proposed and table.concat(proposed,', ') or T('None'))}
        r[#r+1]=row(T('Confirm dashboard changes'),T('Save'),function()
            if token~=revision or not current() then return say(nil,'dashboard changed; reopen') end
            revision=revision+1;local ok,e=N.changePreset('dashboards',key,proposed,old,'CONFIRM');if not ok then return say(nil,e) end;return N.command('dashboards')
        end)
        r[#r+1]=row(T('Cancel'),T('Back'),draw);return show('Dashboard change preview',r)
    end
    draw=function()
        revision=revision+1;local token=revision
        local r={row(key,tostring(#draft)..' / 12')};local selected={}
        local function edit(fn) if token~=revision or not current() then return say(nil,'dashboard changed; reopen') end;fn();return draw() end
        for i,k in ipairs(draft) do local index,widget=i,k;selected[k]=true;local info=S.sourceInfo(k)
            r[#r+1]=row(i..'. '..widget,info and info.panel and T(info.label) or T('Unavailable'))
            if i>1 then r[#r+1]=row(T('Move widget earlier')..': '..widget,T('Move'),function()return edit(function()draft[index-1],draft[index]=draft[index],draft[index-1]end)end) end
            r[#r+1]=row(T('Remove widget')..': '..widget,T('Remove'),function()return edit(function()table.remove(draft,index)end)end)
        end
        if #draft<12 then for _,k in ipairs(S.sourceList()) do local widget=k;local info=S.sourceInfo(k);if info and info.panel and not selected[k] then r[#r+1]=row(T('Add widget')..': '..k,T(info.label),function()return edit(function()draft[#draft+1]=widget end)end) end end end
        r[#r+1]=row(T('Review dashboard changes'),T('Preview'),function()if token~=revision then return false end;return review(false)end)
        if old then r[#r+1]=row(T('Remove dashboard'),T('Preview'),function()if token~=revision then return false end;return review(true)end) end
        r[#r+1]=row(T('Cancel'),T('Back'),function()revision=revision+1;return N.command('dashboards')end)
        return show('Dashboard editor',r)
    end
    return draw()
end
local function dashboardList()
    local root,db,profile=ns.root,ns.db,ns.profile
    local r={row(T('Create dashboard'),T('Open'),function()return UI.objectiveName('Dashboard name','',function(name)
        if not rawequal(root,ns.root) or not rawequal(db,ns.db) or profile~=ns.profile then return say(nil,'profile changed; reopen') end
        return dashboardEditor(name,true)
    end,say)end)}
    for _,k in ipairs(keys('dashboards')) do local name=k;r[#r+1]=row(k,T('Open'),function()return N.command('dashboard show '..name)end);r[#r+1]=row(T('Edit dashboard')..': '..k,T('Open'),function()return dashboardEditor(name,false)end) end
    return show('Personal dashboards',r)
end
local function presetEditor(kind,key,creating)
    local command=kind=='navShortcuts' and 'shortcuts' or 'viewports'
    local old,valid=presetRead(kind,key)
    if not valid or (creating and old~=nil) or (not creating and old==nil) then return say(nil,'preset unavailable or already exists') end
    local root,db,profile=ns.root,ns.db,ns.profile
    local draft=D.copy(old) or (kind=='navShortcuts' and 'overview' or {width=1920,height=1080})
    local function current()
        local v,ok=presetRead(kind,key)
        return ok and rawequal(root,ns.root) and rawequal(db,ns.db) and profile==ns.profile and D.equal(old,v)
    end
    local function label(v) if v==nil then return T('None') end;if kind=='navShortcuts' then return v end;return v.width..' x '..v.height end
    local draw
    local function review(remove)
        if not current() or (not remove and not presetValid(kind,draft)) then return say(nil,'preset changed or invalid; reopen') end
        local proposed;if not remove then proposed=D.copy(draft) end
        return show('Preset change preview',{row(T('Previous'),label(old)),row(T('Proposed'),label(proposed)),row(T('Confirm preset changes'),T('Save'),function()
            if not current() then return say(nil,'preset changed; reopen') end
            local ok,e=N.changePreset(kind,key,proposed,old,'CONFIRM');if not ok then return say(nil,e) end;return N.command(command)
        end),row(T('Cancel'),T('Back'),draw)})
    end
    draw=function()
        local r={row(key,label(draft))}
        if kind=='navShortcuts' then
            local targets={};for k in pairs(navTargets) do targets[#targets+1]=k end;table.sort(targets)
            for _,k in ipairs(targets) do local target=k;r[#r+1]=row(T('Choose destination')..': '..target,T('Select'),function()draft=target;return draw()end) end
        else
            for _,field in ipairs({'width','height'}) do local f=field;local lo=f=='width' and 320 or 240;r[#r+1]=row(T(f=='width' and 'Viewport width' or 'Viewport height'),tostring(draft[f]),function()
                return UI.routeValue(f,draft[f],lo,16384,function(v)if v%1~=0 or not current() then return say(nil,'integer required or preset changed') end;draft[f]=v;return draw()end,say)
            end) end
        end
        r[#r+1]=row(T('Review preset changes'),T('Preview'),function()return review(false)end)
        if not creating then r[#r+1]=row(T('Remove preset'),T('Preview'),function()return review(true)end) end
        r[#r+1]=row(T('Cancel'),T('Back'),function()return N.command(command)end)
        return show(kind=='navShortcuts' and 'Shortcut editor' or 'Viewport editor',r)
    end
    return draw()
end
local function presetList(kind)
    local r={};local nav=kind=='navShortcuts';local title=nav and 'Navigation shortcuts' or 'Viewport profiles'
    local root,db,profile=ns.root,ns.db,ns.profile
    r[#r+1]=row(T(nav and 'Create navigation shortcut' or 'Create viewport'),T('Open'),function()
        return UI.objectiveName('Preset name','',function(name)
            if not rawequal(root,ns.root) or not rawequal(db,ns.db) or profile~=ns.profile then return say(nil,'profile changed; reopen') end
            return presetEditor(kind,name,true)
        end,say)
    end)
    for _,k in ipairs(keys(kind)) do local key=k;local v,ok=presetRead(kind,key);if ok and v~=nil then
        if nav then r[#r+1]=row(key,v,function()return N.openNav(key)end) end
        r[#r+1]=row(T('Edit preset')..': '..key,nav and v or (v.width..' x '..v.height),function()return presetEditor(kind,key,false)end)
    end end
    return show(title,r)
end
-- Virtual region and animation editors share the confirmed preset transaction.
local function designPresetList(kind)
    local anim=kind=='animations';local command=anim and 'animations' or 'regions'
    local root,db,profile=ns.root,ns.db,ns.profile
    local function owner()return rawequal(root,ns.root) and rawequal(db,ns.db) and profile==ns.profile and not R.inCombat() end
    local function edit(key,creating)
        local old,valid=presetRead(kind,key)
        if not owner() or not valid or (creating and old~=nil) or (not creating and old==nil) then return say(nil,'preset unavailable or changed') end
        local draft=D.copy(old) or (anim and {{at=0,alpha=.35},{at=1,alpha=1}} or {x=0,y=0,w=1,h=1})
        local function current()local v,ok=presetRead(kind,key);return owner() and ok and D.equal(v,old) end
        local draw
        local function summary(v)
            if not v then return T('None') end
            if anim then local a={};for _,f in ipairs(v) do a[#a+1]=string.format('%.3g s / %.3g',f.at,f.alpha) end;return table.concat(a,'; ') end
            return string.format('%.3g, %.3g / %.3g x %.3g',v.x,v.y,v.w,v.h)
        end
        local function review(remove)
            if not current() or (not remove and not presetValid(kind,draft)) then return say(nil,'invalid or changed preset') end
            local proposed;if not remove then proposed=D.copy(draft) end
            return show('Design preset review',{row(T('Previous'),summary(old)),row(T('Proposed'),summary(proposed)),row(T('Confirm design preset'),T('Save'),function()
                if not current() then return say(nil,'preset changed; reopen') end
                local ok,e=N.changePreset(kind,key,proposed,old,'CONFIRM');if not ok then return say(nil,e) end;return N.command(command)
            end),row(T('Cancel'),T('Back'),draw)})
        end
        local function input(label,obj,field,lo,hi)
            return UI.routeValue(label,obj[field],lo,hi,function(v)if not current() then return say(nil,'preset changed') end;obj[field]=v;return draw()end,say)
        end
        draw=function()
            if not current() then return say(nil,'preset changed') end
            local rows={row(key,summary(draft))}
            if anim then
                for i,f in ipairs(draft) do local index,frame=i,f
                    if index>1 then rows[#rows+1]=row(T('Time ')..index,tostring(frame.at),function()return input('Time',frame,'at',0,5)end) end
                    rows[#rows+1]=row(T('Opacity ')..index,tostring(frame.alpha),function()return input('Opacity',frame,'alpha',.35,1)end)
                    if index>1 and #draft>2 then rows[#rows+1]=row(T('Remove keyframe ')..index,T('Remove'),function()if not current() then return false end;table.remove(draft,index);return draw()end) end
                end
                if #draft<16 and draft[#draft].at<5 then rows[#rows+1]=row(T('Add keyframe'),T('Draft'),function()if not current() then return false end;draft[#draft+1]={at=math.min(5,draft[#draft].at+.5),alpha=draft[#draft].alpha};return draw()end) end
            else
                for _,f in ipairs({'x','y','w','h'}) do local field=f;rows[#rows+1]=row(T('Region ')..field,tostring(draft[field]),function()return input(field,draft,field,(field=='w' or field=='h') and .05 or 0,1)end) end
            end
            rows[#rows+1]=row(T('Review design preset'),T('Preview'),function()return review(false)end)
            if not creating then rows[#rows+1]=row(T('Remove design preset'),T('Preview'),function()return review(true)end) end
            rows[#rows+1]=row(T('Cancel'),T('Back'),function()return N.command(command)end)
            return show('Design preset editor',rows)
        end
        return draw()
    end
    local rows={row(T(anim and 'Create animation' or 'Create display region'),T('Open'),function()return UI.objectiveName('Preset name','',function(name)return edit(name,true)end,say)end)}
    for _,k in ipairs(keys(kind)) do local key=k;local v,ok=presetRead(kind,key);if ok and v then
        rows[#rows+1]=row(T('Edit preset: ')..key,T('Open'),function()return edit(key,false)end)
        if anim then rows[#rows+1]=row(T('Play animation: ')..key,T('Preview'),function()return N.playAnimation(key)end)
        else rows[#rows+1]=row(T('Project region: ')..key,T('Open'),function()
            local layouts={row(T('Back'),T('Open'),function()return N.command(command)end)}
            for _,l in ipairs(keys('layouts')) do local layout=l;layouts[#layouts+1]=row(layout,T('Select layout'),function()
                local viewports={row(T('Back'),T('Open'),function()return N.command(command)end)}
                for _,vp in ipairs(keys('viewports')) do local viewport=vp;viewports[#viewports+1]=row(viewport,T('Project'),function()if not owner() then return false end;return N.command('regions project '..layout..' '..viewport..' '..key)end) end
                return show('Choose projection viewport',viewports)
            end) end
            return show('Choose projection layout',layouts)
        end) end
    end end
    return show(anim and 'Animations' or 'Virtual display regions',rows)
end
-- One read-only input workspace for the existing economy services. No scan or purchase is triggered.
function N.supplyDesk(item,qty,back)
    if R.inCombat() then return false end
    local context=B.captureOwner()
    if item~=nil and not H.id(item) then return say(nil,'invalid item') end
    if not H.id(qty) or qty>10000000 then return say(nil,'invalid quantity') end
    local function current() return not R.inCombat() and B.sameOwner(context) end
    local function guarded(fn) return function(...) if not current() then return say(nil,'profile changed; reopen') end;return fn(...) end end
    local rows={row(T('Item ID'),item and tostring(item) or T('Choose item'),guarded(function()
        return UI.recipeNumber('Item ID',item or '',guarded(function(v)return N.supplyDesk(v,qty,back)end),say)
    end)),row(T('Quantity'),tostring(qty),guarded(function()
        return UI.recipeNumber('Quantity',qty,guarded(function(v)return N.supplyDesk(item,v,back)end),say)
    end))}
    if item then
        local function action(label,cmd)rows[#rows+1]=row(T(label),T('Open'),guarded(function()return N.command(cmd,back)end))end
        local args=item..' '..qty
        action('Supply chain','supply '..args)
        action('Inventory supply using saved prices','inventory '..args)
        action('Inventory supply using fresh auction prices','inventory '..args..' 1')
        action('Inventory supply including recorded bank','inventory '..args..' 1 1')
        action('Carried-material purchase estimate','purchase '..args..' 1')
        action('Local auction history','market local '..item..' '..args)
        rows[#rows+1]=row(T('Crafting profitability'),T('Open'),guarded(function()local v,e=N.savedSupply(item,qty);if not v then return say(nil,e)end;if not v.complete then return say(nil,'complete material prices required')end;if v.knownCost>1e12 then return say(nil,'material cost exceeds scenario limit')end;return N.craftDesk(v.knownCost,qty,item,back)end))
    end
    rows[#rows+1]=row(T('Back to economy'),T('Open'),function()return N.center('economy')end)
    if back then rows[#rows+1]=row(T('Back to report'),T('Open'),guarded(back)) end
    return show('Supply and market planner',rows)
end
-- Read-only scenario drafts. All numeric fields use the same validated input widget.
function N.sourcingDesk(qty,back,item)
    if R.inCombat() then return false end
    local context=B.captureOwner()
    local offers={};qty=qty or 1
    local function safe()return not R.inCombat() and B.sameOwner(context)end
    local function guard(f)return function(...)if not safe() then return say(nil,'profile changed; reopen')end;return f(...)end end
    local render
    local function integer(label,value,lo,hi,apply)
        return UI.routeValue(label,value,lo,hi,guard(function(n)if n%1~=0 then return say(nil,'integer required')end;apply(n);return render()end),say)
    end
    render=function()
        local r={row(T('Required quantity'),tostring(qty),guard(function()return integer('Required quantity',qty,1,10000000,function(n)qty=n end)end))}
        if item then r[#r+1]=row(T('Material item ID'),tostring(item))end
        for i,o in ipairs(offers)do local index=i;local offer=o
            r[#r+1]=row(T('Offer: ')..o.label,tostring(o.quantity)..' x '..(o.unitCost and tostring(o.unitCost) or T('Enter price')))
            r[#r+1]=row(T('Available: ')..o.label,tostring(o.quantity),guard(function()return integer('Available quantity',offer.quantity,1,10000000,function(n)offer.quantity=n end)end))
            r[#r+1]=row(T('Unit cost: ')..o.label,o.unitCost and tostring(o.unitCost) or T('Enter price'),guard(function()return integer('Unit cost (copper)',offer.unitCost or '',0,1e9,function(n)offer.unitCost=n end)end))
            r[#r+1]=row(T('Remove offer: ')..o.label,T('Remove'),guard(function()table.remove(offers,index);return render()end))
        end
        if #offers<64 then r[#r+1]=row(T('Add offer'),T('Open'),guard(function()return UI.objectiveName('Source label','',guard(function(label)
            for _,o in ipairs(offers)do if o.label==label then return say(nil,'duplicate offer')end end
            offers[#offers+1]={label=label,quantity=1};return render()
        end),say)end))end
        r[#r+1]=row(T('Calculate sourcing'),T('Preview'),guard(function()
            local v,e=N.sourcing(qty,offers);if not v then return say(nil,e)end
            local result={row(T('Known purchase cost'),tostring(v.cost)),row(T('Missing quantity'),tostring(v.missing)),row(T('Complete estimate'),tostring(v.complete))}
            for _,o in ipairs(v.picks)do result[#result+1]=row(o.label,tostring(o.quantity)..' x '..o.unitCost)end
            result[#result+1]=row(T('Manual offers; verify stock and prices'), '')
            result[#result+1]=row(T('Edit sourcing scenario'),T('Back'),guard(render));return show('Material sourcing scenario',result)
        end))
        r[#r+1]=row(T('Discard scenario'),T('Back'),guard(back or function()return N.center('economy')end))
        return show('Material sourcing editor',r)
    end
    return render()
end
function N.craftDesk(cost,qty,item,back)
    if R.inCombat() then return false end
    local context=B.captureOwner()
    local price,fee=0,5;cost=cost or 0;qty=qty or 1;local originalQty=qty
    local function guard(f)return function(...)if R.inCombat() or not B.sameOwner(context) then return say(nil,'profile changed; reopen')end;return f(...)end end
    local render
    local function field(label,value,lo,hi,whole,apply)
        return row(T(label),tostring(value),guard(function()return UI.routeValue(label,value,lo,hi,guard(function(n)if whole and n%1~=0 then return say(nil,'integer required')end;apply(n);return render()end),say)end))
    end
    render=function()
        local r={field('Material cost (copper)',cost,0,1e12,true,function(n)cost=n end),field('Sale quantity',qty,1,2147483647,true,function(n)qty=n end),field('Sale price per unit (copper)',price,0,1e12,true,function(n)price=n end),field('Sale fee (%)',fee,0,99,false,function(n)fee=n end)}
        r[#r+1]=row(T('Calculate profitability'),T('Preview'),guard(function()local v,e=N.craftScenario(cost,qty,price,fee/100);if not v then return say(nil,e)end;return show('Crafting profitability',{row(T('Profit (copper)'),tostring(v.profit)),row(T('Break-even (copper/unit)'),tostring(v.breakEven)),row(T('Net (copper)'),tostring(v.net)),row(T('Manual sale assumptions; not guaranteed'),''),row(T('Edit crafting scenario'),T('Back'),guard(render))})end))
        r[#r+1]=row(T('Discard scenario'),T('Back'),guard(function()if item then return N.supplyDesk(item,originalQty,back)end;return N.center('economy')end))
        return show('Crafting scenario editor',r)
    end
    return render()
end
-- Pass 89: saved watch reports with explicit editing and read-only inventory/market joins.
function N.reportDesk(key)
    if R.inCombat() then return false end
    local context=B.captureOwner()
    local function safe() return not R.inCombat() and B.sameOwner(context) end
    local function guard(fn) return function(...) if not safe() then return say(nil,'profile changed; reopen report') end;return fn(...) end end
    local function back() if not safe() then return say(nil,'profile changed; reopen report') end;return N.reportDesk(key) end
    local function directory() return N.reportDesk() end
    local function read(name)
        local v,e=B.checkedRecord('economyReports',name);return v,e==nil
    end
    local function edit(name,creating)
        local old,valid=read(name);if not valid or (creating and old~=nil) or (not creating and old==nil) then return say(nil,'report unavailable or already exists') end
        local draft=D.copy(old) or {};local draw;local revision=0
        local function review(remove)
            revision=revision+1;local ticket=revision
            if not remove and #draft==0 then return say(nil,'add at least one item') end
            local proposed=D.copy(remove and old or draft)
            local rows={row(T('Report name'),name),row(T('Items'),tostring(#proposed))}
            for _,item in ipairs(proposed) do rows[#rows+1]=row(T('Item ID'),tostring(item)) end
            rows[#rows+1]=row(T(remove and 'Confirm report removal' or 'Confirm report save'),T('Confirm'),guard(function()
                if ticket~=revision then return say(nil,'obsolete report confirmation') end
                local now,ok=read(name);if not ok or not D.equal(now,old) then return say(nil,'report changed; reopen') end
                revision=revision+1
                if remove then local ok,e=B.remove('economyReports',name,old);if not ok then return say(nil,e) end;return directory() end
                local saved,e=N.saveEconomyReport(name,proposed,'CONFIRM');if not saved then return say(nil,e) end;return N.reportDesk(name)
            end))
            rows[#rows+1]=row(T('Cancel'),T('Back'),guard(draw));return show('Review economy report changes',rows)
        end
        draw=function()
            revision=revision+1
            local rows={row(T('Report name'),name),row(T('Items'),tostring(#draft)..' / 32')}
            for i,item in ipairs(draft) do local index=i;rows[#rows+1]=row(T('Remove item')..': '..item,T('Remove from draft'),guard(function()table.remove(draft,index);return draw()end)) end
            if #draft<32 then rows[#rows+1]=row(T('Add report item'),T('Open'),guard(function()return UI.recipeNumber('Item ID','',guard(function(item)
                if not H.id(item) or #draft>=32 then return say(nil,'invalid item or report full') end
                for _,v in ipairs(draft) do if v==item then return say(nil,'duplicate item') end end;draft[#draft+1]=item;return draw()
            end),say)end)) end
            rows[#rows+1]=row(T('Review report changes'),T('Preview'),guard(function()return review(false)end))
            if not creating then rows[#rows+1]=row(T('Remove report'),T('Preview'),guard(function()return review(true)end)) end
            rows[#rows+1]=row(T('Discard changes'),T('Back'),guard(function() revision=revision+1;return (creating and directory or back)() end));return show('Economy report editor',rows)
        end
        return draw()
    end
    if not key then
        local rows={row(T('Create economy report'),T('Open'),guard(function()return UI.objectiveName('Report name','',guard(function(name)return edit(name,true)end),say)end))}
        for _,name in ipairs(keys('economyReports')) do local k=name;local v,ok=read(k);rows[#rows+1]=row(k,ok and v and (tostring(#v)..' '..T('Items')) or T('Malformed report'),ok and v and guard(function()return N.reportDesk(k)end) or nil) end
        rows[#rows+1]=row(T('Back to economy'),T('Open'),guard(function()return N.center('economy')end));return show('Economy reports',rows)
    end
    if not id(key) then return say(nil,'invalid report name') end
    local items,valid=read(key);if not valid or not items then return say(nil,'unknown or malformed report') end
    local function value(v) return v~=nil and tostring(v) or T('Unavailable') end
    local function itemDesk(item,qty)
        local function currentReport() local current,ok=read(key);return ok and D.equal(current,items) end
        if not currentReport() then return say(nil,'report changed; reopen') end
        local m,e=N.houseMarket(item);local p=N.purchaseEstimate(item,qty,1)
        local rows={row(T('Item ID'),tostring(item)),row(T('Target quantity'),tostring(qty),guard(function()return UI.recipeNumber('Target quantity',qty,guard(function(n)if not H.id(n) or n>100000 then return say(nil,'invalid quantity')end;return itemDesk(item,n)end),say)end)),row(T('Carried'),value(p and p.carried)),row(T('Shortfall'),value(p and p.shortfall)),row(T('Latest copper'),value(m and m.latest)),row(T('Data age in days'),value(m and m.age)),row(T('Estimated purchase cost (maximum age 1 day)'),value(p and p.cost))}
        if m then
            rows[#rows+1]=row(T('Auction house'),m.house and m.house:gsub('|',' / ') or T('Unavailable'))
            rows[#rows+1]=row(T('Data quality (heuristic)'),m.confidence and string.format('%.1f%%',m.confidence*100) or T('Unavailable'))
            for _,h in ipairs(m.history or {}) do rows[#rows+1]=row(tostring(h.day),tostring(h.price)) end
            if number(m.age,0,1) then rows[#rows+1]=row(T('Import price into crafting planner'),T('Preview'),guard(function()
                if not currentReport() then return say(nil,'report changed; reopen') end
                local v,err=N.previewMarketPrice(item);if not v then return say(nil,err) end
                return show('Review report price import',{row(T('Previous planner price'),value(v.previous)),row(T('Proposed planner price'),value(v.price)),row(T('Confirm price import'),T('Save'),guard(function()if not currentReport() then N.cancelMarketPrice();return say(nil,'report changed; reopen') end;local ok,reason=N.importMarketPrice(v.token,'CONFIRM');if not ok then return say(nil,reason)end;return itemDesk(item,qty)end)),row(T('Cancel'),T('Back'),guard(function()N.cancelMarketPrice();return itemDesk(item,qty)end))})
            end)) end
        else rows[#rows+1]=row(T('Market unavailable'),e or T('No cached price')) end
        rows[#rows+1]=row(T('Open supply planner'),T('Open'),guard(function()return N.supplyDesk(item,qty,guard(function()return itemDesk(item,qty)end))end))
        if p and p.shortfall>0 then rows[#rows+1]=row(T('Compare sourcing'),T('Open'),guard(function()return N.sourcingDesk(p.shortfall,function()return itemDesk(item,qty)end,item)end)) end
        rows[#rows+1]=row(T('Refresh item'),T('Open'),guard(function()return itemDesk(item,qty)end))
        rows[#rows+1]=row(T('Back to report'),T('Open'),guard(back));return show('Economy report item',rows)
    end
    local rows={row(T('Edit report'),T('Open'),guard(function()return edit(key,false)end)),row(T('Refresh report'),T('Open'),guard(back)),row(T('Price and inventory data'),T('Cached local prices; carried items only'))}
    for _,item in ipairs(items) do local i=item;local count=number(R.ask(R.field(C_Item,'GetItemCount'),i,false,false,false),0,2147483647);if count and count%1~=0 then count=nil end;local m=N.houseMarket(i,true)
        rows[#rows+1]=row(T('Item')..': '..i,T('Carried')..': '..value(count)..' / '..T('Latest copper')..': '..value(m and m.latest)..' / '..T('Age')..': '..value(m and m.age),guard(function()return itemDesk(i,1)end))
    end
    rows[#rows+1]=row(T('Back to reports'),T('Open'),guard(directory));return show(T('Economy report: ')..key,rows)
end

-- Pass 90: bounded graphical input for existing advisory calculations.
function N.scenarioDesk(kind,back,initial)
    if R.inCombat() then return false end
    local function num(label,lo,hi,initial,whole) return {label=label,lo=lo,hi=hi,value=initial,whole=whole} end
    local function name(label) return {label=label} end
    local function integer(label,lo,hi) return num(label,lo,hi,nil,true) end
    local function idx(label) return integer(label,1,30) end
    local function route() return name('Saved route name') end
    local function pair(a,b) return {name(a),name(b)} end
    local function text(label) return {label=label,text=true} end
    local specs={
      noticecreate={'Create a notice','notice add',{name('Notice key'),integer('Priority',1,3),text('Notice text')},nil,'noticecreate'},
      watchtarget={'Set market target','marketwatch add',{integer('Item ID',1,2147483647),num('Target unit copper',1,1e12)},nil,'watchtarget'},
      layoutsave={'Save a layout','layout save',{name('Saved layout name')},nil,'layoutsave'},
      capturepoint={'Capture route position','routepoint here',{route(),integer('Segment index',1,64),num('Observed seconds',1,86400),num('Observed XP',0,1e9)},nil,'capture'},
      encounternote={'Save encounter note','annotate',{idx('Encounter index'),name('Note key'),text('Note text')},nil,'annotation'},
      readnotes={'Read encounter notes','annotations',{idx('Encounter index')}},
      goalcreate={'Create training goal','goal',{name('Saved goal name'),num('Target progress',0,1e9),text('Goal label')},nil,'goalcreate'},
      goaledit={'Edit training goal','goal',{name('Saved goal name'),num('Target progress',0,1e9),text('Goal label')},nil,'goaledit'},
      goalprogress={'Record training progress','goalprogress',{name('Saved goal name'),num('Observed progress',0,1e9)},nil,'progress'},
      goalreview={'Review training progress','reviewgoal',{name('Saved goal name')}},
      travelstart={'Start travel stopwatch','travel start',{name('Travel observation key')},nil,'travelstart'},
      traveladd={'Record travel duration','travel add',{name('Travel observation key'),num('Observed seconds',1,86400)},nil,'traveladd'},
      travelreview={'Review travel observations','travel review',{name('Travel observation key')}},
      manualprice={'Record manual market price','market add',{integer('Item ID',1,2147483647),num('Manual unit copper',1,1e12)},nil,'manualprice'},
      marketreview={'Review manual market history','market review',{integer('Item ID',1,2147483647)}},
      layoutpreview={'Layout preview','visual layout',{name('Saved layout name')}},
      mappreview={'Geographic preview','visual heatmap',{route(),integer('Map ID',1,2147483647)}},
      animationpreview={'Animation preview','visual animation',{name('Saved animation name'),num('Preview seconds',0,86400,0)}},
      conflictpreview={'Create resolution draft','conflicts preview',{name('Draft name')}},
      keyframes={'Animation keyframes','keyframes',{name('Saved animation name')}},
      animationsample={'Animation timeline','animation sample',{name('Saved animation name'),num('Preview seconds',0,86400,0)}},
      layouttree={'Layout hierarchy','tree',{name('Saved layout name')}},
      drafthistory={'Settings draft history','history',{name('Saved draft name')}},
      profilediff={'Profile differences','profiles',pair('First profile','Second profile')},
      draftreview={'Settings draft review','draft',{name('Saved draft name')}},
      reward={'Reward comparison','reward',{num('Current item level',1,10000)},'reward'},
      detour={'Profession detour','detour',{route(),num('Extra seconds',1,86400),num('Extra XP',0,1e9,0),num('Current skill',0,10000,0),num('Required skill',0,10000,0)}},
      cohort={'Encounter cohort','cohort',{integer('Encounter ID',1,2147483647),integer('Difficulty ID',0,1000)}},
      evaluate={'Evaluate training goal','cohort',{integer('Encounter ID',1,2147483647),integer('Difficulty ID',0,1000),{label='Metric',choices={'seconds','observedDps','observedHps','interrupts'},value='seconds'},name('Saved goal name')}},
      cooldown={'Cooldown timing','cooldown',{num('Duration (seconds)',.01,86400),num('Interval (seconds)',.01,3600)},'times'},
      resource={'Resource efficiency','resource',{num('Observed amount',0,1e12),num('Resource cost',.001,1e12),num('Wasted amount',0,1e12,0)}},
      timeline={'Encounter timeline','timeline',{idx('Encounter index'),num('From seconds',0,86400,0),num('To seconds',0,86400,86400),{label='Event type',choices={'all','interrupt','damage','healing','consumables','procs','mechanic'},value='all'}}},
      efficiency={'Encounter efficiency','efficiency',{idx('Encounter index')}},
      encounters={'Encounter comparison','encounters',{idx('First encounter'),idx('Second encounter')}},
      gear={'Gear comparison','gear compare',pair('First gear sample','Second gear sample')},
      transfer={'Bank withdrawal advice','transfer',{integer('Item ID',1,2147483647),integer('Target quantity',1,10000000),num('Maximum snapshot age (days)',0,30,1)}},
      heatmap={'Route heatmap','heatmap',{route(),integer('Map ID',1,2147483647)}},
      diagnose={'Route diagnostics','route diagnose',{route()}},
      forecast={'Route forecast','route forecast',{route()}},
      observed={'Observed route estimate','route observed',{route()}},
      feature={'Feature report','feature',{name('Feature name')}},
      perftrend={'Callback history','perftrend',pair('First sample','Second sample')},
      layoutcompare={'Layout comparison','layout compare',pair('First layout','Second layout')},
      themecompare={'Theme comparison','theme compare',pair('First theme','Second theme')},
      storage={'Storage trends','storage trend',{name('First snapshot'),name('Second snapshot'),num('Forecast days',1,365,30)}},
      investment={'Investment forecast','investment',{integer('Item ID',1,2147483647),integer('Quantity',1,100000),num('Sale copper per unit',0,1e12),num('Fee fraction (0 to 0.99)',0,.99,.05),num('Setup copper',0,1e12,0),num('Forecast days',1,365,1)}},
      optimizedinvestment={'Optimized investment forecast','optimizedinvestment',{integer('Item ID',1,2147483647),integer('Quantity',1,100000),num('Sale copper per unit',0,1e12),num('Fee fraction (0 to 0.99)',0,.99,.05),num('Setup copper',0,1e12,0),num('Forecast days',1,365,1),{label='Cost basis',choices={'materials','carried','bank'},value='materials'}}},
      routecompare={'Compare routes','route compare',pair('First route','Second route')},
      sessions={'Session planning','route sessions',{route(),num('Session minutes',1,720)}},
      observedsessions={'Observed session planning','route observedsessions',{route(),num('Session minutes',1,720)}},
      routeobserve={'Start segment observation','routeobserve start',{route(),integer('Segment index',1,64)},nil,'start'},
      goalbind={'Bind training goal','goalbind',{name('Saved goal name'),integer('Encounter ID',1,2147483647),integer('Difficulty ID',0,1000),{label='Metric',choices={'seconds','observedDps','observedHps','interrupts'},value='seconds'}},nil,'bind'},
      goalunbind={'Unbind training goal','goalunbind',{name('Saved goal name')},nil,'unbind'},
      contrast={'Contrast diagnostics','contrast',{num('Foreground red',0,1,1),num('Foreground green',0,1,1),num('Foreground blue',0,1,1),num('Background red',0,1,0),num('Background green',0,1,0),num('Background blue',0,1,0)}},
    }
    local spec=specs[kind];if not spec then return say(nil,'unknown scenario') end
    local fields,extra=spec[3],{};if initial then for i,v in ipairs(initial)do if fields[i] then fields[i].value=v end end end;local context=B.captureOwner();local alive=true;local render
    local editGoalKey,editGoalOriginal
    if kind=='goaledit' then
        editGoalKey=fields[1].value;editGoalOriginal=N.goal(editGoalKey);if not plain(editGoalOriginal) then return say(nil,'saved goal unavailable') end
        fields[1].locked=true;fields[2].value=editGoalOriginal.target;fields[3].value=editGoalOriginal.label
    end
    local function safe()return alive and not R.inCombat() and B.sameOwner(context) end
    local function guard(fn)return function(...)if not safe()then return say(nil,'scenario expired; reopen')end;return fn(...)end end
    local function fieldRow(f)
        if f.locked then return row(T(f.label),tostring(f.value)) end
        return row(T(f.label),f.value~=nil and (f.choices and T(tostring(f.value)) or tostring(f.value)) or T('Required'),guard(function()
            local commit=guard(function(v)if f.whole and v%1~=0 then return say(nil,'integer required')end;f.value=v;return render()end)
            if f.choices then local choices={};for _,v in ipairs(f.choices)do local choice=v;choices[#choices+1]=row(T(choice),T('Select'),guard(function()f.value=choice;return render()end))end;choices[#choices+1]=row(T('Cancel'),T('Back'),guard(render));return show(f.label,choices)end
            if f.text then return UI.noteText(f.label,f.value or '',commit,say) end
            if f.lo~=nil then return UI.routeValue(f.label,f.value or '',f.lo,f.hi,commit,say) end
            return UI.objectiveName(f.label,f.value or '',commit,say)
        end))
    end
    render=function()
        if not safe()then return say(nil,'scenario expired; reopen')end
        local rows={};for _,f in ipairs(fields)do rows[#rows+1]=fieldRow(f)end
        for i,group in ipairs(extra)do local index=i;for _,f in ipairs(group)do rows[#rows+1]=fieldRow(f)end;rows[#rows+1]=row(T('Remove entry')..' '..i,T('Remove'),guard(function()table.remove(extra,index);return render()end))end
        if spec[4] and #extra<(spec[4]=='reward' and 20 or 60)then rows[#rows+1]=row(T('Add entry'),T('Add'),guard(function()
            local i=#extra+1;extra[i]=spec[4]=='reward' and {integer(T('Reward item ID')..' '..i,1,2147483647),num(T('Reward item level')..' '..i,1,10000)} or {num(T('Use time')..' '..i,0,86400)};return render()
        end))end
        rows[#rows+1]=row(T('Calculate scenario'),T('Open'),guard(function()
            local args={spec[2]};local function add(f)if f.value==nil then return false end;args[#args+1]=tostring(f.value);return true end
            for _,f in ipairs(fields)do if not add(f)then return say(nil,'complete required fields')end end
            for _,g in ipairs(extra)do for _,f in ipairs(g)do if not add(f)then return say(nil,'complete required fields')end end end
            if spec[4] and #extra==0 then return say(nil,'add at least one entry')end
            local action=spec[5]
            if action and action~='start' and action~='bind' and action~='unbind' then
                local v={};for i,f in ipairs(fields)do v[i]=f.value end
                local bucket,key,source,sourceKey,run,destination
                if action=='noticecreate' then bucket,key='notices',v[1];run=function()return N.addNotice(v[1],v[3],v[2])end;destination='inbox'
                elseif action=='watchtarget' then bucket,key='marketWatch',tostring(v[1]);run=function()return N.watchMarket(v[1],v[2],'CONFIRM')end;destination='marketwatch'
                elseif action=='layoutsave' then bucket,key='layouts',v[1];local snapshot=D.copy(S.workbench.load());run=function()if not D.equal(snapshot,S.workbench.load())then return nil,'active layout changed; reopen' end;return N.saveLayout(v[1],snapshot)end;destination='layout'
                elseif action=='capture' then bucket,key,source,sourceKey='routePoints',v[1],'routes',v[1];run=function()return N.routePointHere(v[1],v[2],v[3],v[4],'CONFIRM')end;destination='routes'
                elseif action=='annotation' then bucket,key='annotations',v[2];run=function()return N.annotateEncounter(v[1],v[2],v[3])end;destination='annotations '..v[1]
                elseif action=='goalcreate' or action=='goaledit' then bucket,key='goals',v[1];run=function()return N.trainingGoal(v[1],v[3],v[2])end;destination='goals'
                elseif action=='progress' then bucket,key,source,sourceKey='goalSamples',v[1],'goals',v[1];run=function()return N.goalProgress(v[1],v[2])end;destination='reviewgoal '..v[1]
                elseif action=='travelstart' then run=function()return N.travelStart(v[1])end;destination='traveldesk'
                elseif action=='traveladd' then bucket,key='travelSamples',v[1];run=function()return N.travelSample(v[1],v[2])end;destination='traveldesk'
                elseif action=='manualprice' then bucket,key='marketSamples',tostring(v[1]);run=function()return N.marketSample(v[1],v[2])end;destination='marketdesk' end
                local expected,basis
                if bucket then local err;expected,err=B.checkedRecord(bucket,key);if err then return say(nil,err)end end
                if source then local err;basis,err=B.checkedRecord(source,sourceKey);if err then return say(nil,err)end end
                local function readableRecord()
                    if bucket then local current,err=B.checkedRecord(bucket,key);if err or not D.equal(current,expected) then return false end end
                    if source then local current,err=B.checkedRecord(source,sourceKey);if err or not D.equal(current,basis) then return false end end
                    return true
                end
                if (action=='goalcreate' or action=='noticecreate' or action=='layoutsave') and expected~=nil then return say(nil,'record already exists')end
                if action=='goaledit' and (v[1]~=editGoalKey or not D.equal(editGoalOriginal,expected)) then return say(nil,'saved goal changed; reopen')end
                if source and not plain(basis) then return say(nil,'saved record unavailable') end
                local encounter=action=='annotation' and R.ask(S.coach.review,v[1]);if action=='annotation' and not plain(encounter)then return say(nil,'unknown encounter')end
                encounter=encounter and D.copy(encounter)
                local character=R.ask(ns.CharKey,ns);local pending=true
                local preview={};for i,f in ipairs(fields)do preview[#preview+1]=row(T(f.label),f.choices and T(tostring(v[i])) or tostring(v[i]))end
                if action=='capture' then preview[#preview+1]=row(T('Player position is captured at confirmation; duration and XP are entered manually'),'')end
                if action=='annotation' and expected then
                    if not plain(expected) or expected.encounter~=v[1] or not H.str(expected.text,160) then return say(nil,'note key belongs to another encounter or is malformed')end
                    preview[#preview+1]=row(T('Previous note'),expected.text)
                end
                preview[#preview+1]=row(T('Confirm action'),T('Apply'),guard(function()
                    if not pending or not readableRecord() or character~=R.ask(ns.CharKey,ns) or (action=='annotation' and not D.equal(encounter,R.ask(S.coach.review,v[1]))) then return say(nil,'record or character changed; reopen')end
                    pending=false;local ok,e=run();if not ok then return say(nil,e)end;alive=false;return N.command(destination)
                end));preview[#preview+1]=row(T('Cancel'),T('Back'),guard(function()pending=false;return render()end));return show('Confirm scenario action',preview)
            end
            if spec[5] then
                local recordKey=fields[1].value;local recordSection=spec[5]=='start' and 'routes' or 'goals'
                local expected=B.checkedRecord(recordSection,recordKey)
                if not plain(expected) then return say(nil,'saved record unavailable')end
                local character=R.ask(ns.CharKey,ns);local pending=true
                return show('Confirm scenario action',{row(T(spec[1]),table.concat(args,' ')),row(T('Confirm action'),T('Apply'),guard(function()
                    if not pending or not D.equal(expected,(B.checkedRecord(recordSection,recordKey))) or character~=R.ask(ns.CharKey,ns) then return say(nil,'record or character changed; reopen')end
                    pending=false;if spec[5]~='start' then args[#args+1]='CONFIRM' end
                    local ok,e=N.command(table.concat(args,' '));if not ok then return ok,e end;alive=false
                    return N.command(spec[5]=='start' and 'routeobserve' or 'goals')
                end)),row(T('Cancel'),T('Back'),guard(function()pending=false;return render()end))})
            end
            -- Reuse existing command validators and result renderers, with a scoped return action.
            scenarioBack=guard(render);local ok,a,b=pcall(N.command,table.concat(args,' '));scenarioBack=nil
            if not ok then return say(nil,'scenario calculation failed')end;return a,b
        end))
        rows[#rows+1]=row(T('Discard scenario'),T('Back'),guard(function()alive=false;if back then return back()end;return N.show()end))
        return show(spec[1],rows)
    end
    return render()
end

function N.economyRecoveryDesk(mode)
    local issues,limited=B.economyIssues();if not issues then return say(nil,limited) end
    local rows={row(T('Recoverable records'),tostring(#issues)),row(T('Scan limited'),limited and T('Yes') or T('No'))}
    local function back()return N.economyRecoveryDesk()end
    for _,v in ipairs(issues) do local name,key=v.section,v.key
        rows[#rows+1]=row(name..' / '..key,T('Review'),function()
            local p,e=B.previewEconomyRecovery(name,key);if not p then return say(nil,e) end
            return show('Confirm economy quarantine',{row(T('Record'),name..' / '..key),row(T('Original retained in quarantine'),''),row(T('Confirm quarantine'),T('Confirm'),function()local ok,err=p.finish('CONFIRM');if not ok then return say(nil,err) end;return back()end),row(T('Cancel'),'',function()p.finish();return back()end)})
        end)
    end
    local function openArchive()
        local entries,e=B.economyArchive();if not entries then return say(nil,e) end
        local function directory()return N.economyRecoveryDesk('archive')end
        local r={row(T('Archived records'),tostring(#entries))};for _,v in ipairs(entries)do local slot=v.id;r[#r+1]=row(slot,v.section..' / '..v.key,function()
            local record,err=B.economyArchiveRecord(slot);if not record then return say(nil,err) end
            local detail={row(T('Record'),record.section..' / '..record.key),row(T('Original retained'),T('Yes'))}
            detail[#detail+1]=row(T('Export archived record'),T('Copy'),function()local text,why=B.economyArchiveExport(slot);if not text then return say(nil,why) end;if not ns.ShowCopyBox then return say(nil,'copy interface unavailable') end;ns:ShowCopyBox(text,T('Local recovery data; do not execute as code'));return true end)
            local p,why=B.previewEconomyArchiveRepair(slot)
            if p and p.previewText then detail[#detail+1]=row(T('Inspect full corrected record'),T('Copy'),function()if not ns.ShowCopyBox then return say(nil,'copy interface unavailable') end;ns:ShowCopyBox(p.previewText,T('Proposed corrected record; no changes saved'));return true end) end
            if p then detail[#detail+1]=row(T('Review corrected restoration'),T('Open'),function()
                return show('Confirm economy archive repair',{row(T('Repair'),T(p.reason)),row(T('Destination'),p.section..' / '..p.key),row(T('Corrected value'),p.summary),row(T('Original retained in quarantine'),''),row(T('Confirm corrected restoration'),T('Save'),function()local ok,e=p.finish('CONFIRM');if not ok then return say(nil,e) end;return directory()end),row(T('Cancel'),T('Back'),function()p.finish();return directory()end)})
            end) else detail[#detail+1]=row(T('Restoration unavailable'),T(why or 'Manual reconstruction required')) end
            detail[#detail+1]=row(T('Back'),T('Open'),directory);return show('Economy archived record',detail)
        end)end
        r[#r+1]=row(T('Back'),'',back);return show('Economy recovery archive',r)
    end
    if mode=='archive' then return openArchive() end
    rows[#rows+1]=row(T('Recovery archive'),T('Open'),openArchive)
    rows[#rows+1]=row(T('Storage audit'),T('Open'),function()return N.command('storageaudit')end)
    return show('Economy record recovery',rows)
end
function N.command(arg,reportBack)
    if type(reportBack)~='function' then reportBack=nil end
    if R.inCombat() then return false end; arg=R.string(arg) or ''; if #arg>1024 then return say(nil,'input too long') end; local a={}; for w in arg:gmatch('%S+') do a[#a+1]=w end; local cmd=a[1]
    if cmd=='economyrecovery' then return N.economyRecoveryDesk() end
    if cmd=='scenario' then return N.scenarioDesk(a[2]) end
    if not cmd then return N.center() end
    if cmd=='reportdesk' or (cmd=='economyreport' and not a[2]) then return N.reportDesk(a[2])
    elseif cmd=='supplydesk' then
        if a[4] or (a[2] and not tonumber(a[2])) or (a[3] and not tonumber(a[3])) then return say(nil,'invalid planner input') end
        return N.supplyDesk(tonumber(a[2]),tonumber(a[3]) or 1)
    elseif cmd=='sourcingdesk' then return N.sourcingDesk()
    elseif cmd=='craftdesk' then return N.craftDesk()
    elseif cmd=='modulemanage' then
        local Q=ns.nexusDiagnostics
        if a[2]=='startup' then
            if a[3]=='set' then if a[5]~='on' and a[5]~='off' then return say(nil,'choose on or off') end;return say(Q.saveStartupPreference(a[4],a[5]=='on',a[6])) end
            if a[3]=='clear' then return say(Q.clearStartupPreferences(a[4])) end
            if a[3]=='apply' then
                local r,e=Q.restoreStartup(a[4]);if not r then return say(nil,e) end
                local rows={row(T('Activated'),table.concat(r.active,', '))};for _,v in ipairs(r.failed) do rows[#rows+1]=row(v.key,v.reason) end;return show('Saved feature startup result',rows)
            end
            local v,e=Q.startupPreferences();local rows={row(T('Current profile'),ns.profile or T('Unavailable'))}
            if v then
                local enabled={};for _,k in ipairs(v.modules) do enabled[k]=true end
                for _,k in ipairs({'market','combat'}) do local on=enabled[k]==true;rows[#rows+1]=row(k,on and T('Start on login') or T('Do not start on login'),function()
                    local profile,db=ns.profile,ns.db;local current=Q.startupPreferences();if not current or not ns.integrationData.equal(current,v) then return say(nil,'preference changed; reopen') end
                    return show('Confirm saved feature preference',{row(k,on and T('Remove login opt-in') or T('Enable on login')),row(T('Confirm'),T('Save'),function() if ns.profile~=profile or not rawequal(ns.db,db) or not ns.integrationData.equal(Q.startupPreferences(),v) then return say(nil,'preference changed; reopen') end;local ok,err=Q.saveStartupPreference(k,not on,'CONFIRM');if not ok then return say(nil,err) end;return N.command('modulemanage startup') end),row(T('Cancel'),T('Back'),function()return N.command('modulemanage startup')end)})
                end) end
                rows[#rows+1]=row(T('Apply saved preferences now'),T('Confirm'),function()return show('Confirm saved feature startup',{row(T('Activate opted-in features'),T('Confirm'),function()if not ns.integrationData.equal(Q.startupPreferences(),v) then return say(nil,'preference changed; reopen') end;return N.command('modulemanage startup apply CONFIRM')end)})end)
            else rows[#rows+1]=row(T('Startup preferences unavailable'),e or '') end
            rows[#rows+1]=row(T('Clear startup preferences'),T('Open'),function()local db=ns.db;return show('Confirm clear startup preferences',{row(T('Clear login opt-ins'),T('Confirm'),function()if not rawequal(ns.db,db) then return say(nil,'profile changed') end;local ok,err=Q.clearStartupPreferences('CONFIRM');if not ok then return say(nil,err) end;return N.command('modulemanage startup')end)})end)
            local r=Q.startupResult();if r then for _,x in ipairs(r.failed) do rows[#rows+1]=row(x.key,x.reason) end end
            return show('Saved feature startup',rows)
        end
        if a[2]=='preview' then
            local v,e=Q.modulePreview(a[4],a[3]);if not v then return say(nil,e) end
            local rows={row(T('Session only; saved preferences unchanged'),v.action..' '..v.key)}
            for i,k in ipairs(v.order) do rows[#rows+1]=row(tostring(i),k) end
            if #v.order>0 then rows[#rows+1]=row(T('Confirm module change'),T('Confirm'),function()
                local r,err=Q.moduleCommit(v.token,'CONFIRM');if not r then return say(nil,err) end
                local out={row(T('Completed'),tostring(r.complete)),row(T('Changed modules'),table.concat(r.changed,', '))}
                if r.error then out[#out+1]=row(T('Stopped early'),r.error) end
                out[#out+1]=row(T('Back'),T('Open'),function()return N.command('modulemanage')end);return show('Session feature result',out)
            end) end
            rows[#rows+1]=row(T('Cancel'),T('Back'),function()return N.command('modulemanage')end);return show('Session feature preview',rows)
        end
        Q.moduleCancel();local v,e=N.dependencyDirectory();if not v then return say(nil,e) end
        local rows={row(T('Session only; saved preferences unchanged'),T('Roadmap modules')),row(T('Saved feature startup'),T('Open'),function()return N.command('modulemanage startup')end)}
        for _,m in ipairs(v) do local k=m.key;local action=(m.state=='on' or m.state=='cleanup-failed') and 'disable' or 'enable';rows[#rows+1]=row(k,m.state..' / '..action,function()return N.command('modulemanage preview '..action..' '..k)end) end
        return show('Session feature management',rows)
    elseif cmd=='recipeoptions' then
        N.cancelGraphApplication()
        local item,qty=tonumber(a[2]),tonumber(a[3]) or 1
        if not item then local rows={};local seen={};for _,k in ipairs(keys('recipes')) do seen[k]=true end;for _,k in ipairs(keys('recipeOptions')) do seen[k]=true end;local list={};for k in pairs(seen) do list[#list+1]=k end;table.sort(list);for _,k in ipairs(list) do local chosen=k;rows[#rows+1]=row(k,T('Compare'),function()return N.command('recipeoptions '..chosen..' 1')end)end;return show('Saved recipe alternatives',rows) end
        local v,e=N.recipeOptions(item);if not v then return say(nil,e) end;local comparison,err=N.compareRecipeOptions(item,qty);if not comparison then return say(nil,err) end
        local root=ns.root;local function cost(plan) return plan and (plan.complete and tostring(plan.knownCost)..' copper' or T('Incomplete cost')) or T('Unavailable plan') end
        local rows={row(T('Active recipe cost'),cost(comparison.active))}
        local function optimize(inventory,bankAge)
            local optimized,reason=N.optimizeRecipeGraph(item,qty,inventory,bankAge);if not optimized then return say(nil,reason) end
            local result={row(T(inventory and 'Optimized purchase cost' or 'Optimized material cost'),tostring(optimized.cost)..' copper'),row(T('Combinations evaluated'),tostring(optimized.combinations))}
            for _,pick in ipairs(optimized.selections) do result[#result+1]=row(tostring(pick.item),pick.key) end
            for _,m in ipairs(optimized.plan.materials) do result[#result+1]=row(tostring(m.item),inventory and (tostring(m.shortfall)..' to buy / '..tostring(m.qty)..' required') or (tostring(m.qty)..' / '..tostring(m.lineCost)..' copper')) end
            if bankAge~=nil then
                result[#result+1]=row(T('Recorded bank stock'),T('Maximum age 1 day; verify and withdraw manually'))
                for _,group in ipairs({optimized.plan.materials,optimized.plan.intermediate}) do
                    for _,m in ipairs(group) do if m.withdraw and m.withdraw>0 then result[#result+1]=row(T('Suggested withdrawal')..' '..m.item,tostring(m.withdraw)) end end
                end
            end
            if #optimized.selections>0 then result[#result+1]=row(T('Review optimized recipe changes'),T('Preview'),function()
                if not rawequal(root,ns.root) then return say(nil,'storage changed; reopen') end
                local p,e=N.previewGraphApplication(item,qty,inventory,bankAge);if not p then return say(nil,e) end
                local changes={row(T('Confirmed cost basis'),tostring(p.result.cost)..' copper')}
                for _,pick in ipairs(p.result.selections) do changes[#changes+1]=row(tostring(pick.item),pick.key) end
                changes[#changes+1]=row(T('Confirm optimized graph'),T('Replace active definitions'),function()local ok,why=N.applyGraphApplication(p.token,'CONFIRM');if not ok then return say(nil,why) end;return N.command('recipeoptions '..item..' '..qty)end)
                changes[#changes+1]=row(T('Cancel'),T('Back'),function()N.cancelGraphApplication();return N.command('recipeoptions '..item..' '..qty)end)
                return show('Confirm optimized recipe graph',changes)
            end) end
            result[#result+1]=row(T('Back'),T('Saved recipes unchanged'),function()return N.command('recipeoptions '..item..' '..qty)end)
            return show('Optimized recipe graph',result)
        end
        rows[#rows+1]=row(T('Optimize entire recipe graph'),T('Read-only preview'),function()return optimize(false)end)
        rows[#rows+1]=row(T('Optimize with carried inventory'),T('Read-only purchase preview'),function()return optimize(true)end)
        rows[#rows+1]=row(T('Optimize with carried and recorded bank inventory'),T('Maximum age 1 day'),function()return optimize(true,1)end)
        local best=N.cheapestRecipeOption(item,qty)
        if best and best.key then local key=best.key;rows[#rows+1]=row(T('Lowest known complete cost'),key..' / '..best.cost..' copper',function()
            return show('Confirm lowest-cost recipe',{row(key,tostring(best.cost)..' copper'),row(T('Confirm'),T('Use recipe'),function()
                if not rawequal(root,ns.root) then return say(nil,'storage changed; reopen') end
                local current=N.cheapestRecipeOption(item,qty);if not current or not D.equal(current,best) then return say(nil,'cost comparison changed; reopen') end
                local ok,reason=N.selectRecipeOption(item,key,v,'CONFIRM');if not ok then return say(nil,reason) end;return N.command('recipeoptions '..item..' '..qty)
            end),row(T('Cancel'),T('Back'),function()return N.command('recipeoptions '..item..' '..qty)end)})
        end) end

        local function editAlternative(key)
            local initial=v.options[key];local draft,err=S.clean(initial)
            if err or not draft or key=='original' or D.equal(initial,v.active) then return say(nil,'protected alternative') end
            local db=ns.db;local function current()
                return rawequal(root,ns.root) and rawequal(db,ns.db) and D.equal(N.recipeOptions(item),v) and not R.inCombat()
            end
            local function back()return N.command('recipeoptions '..item..' '..qty)end
            local render
            local function editNumber(label,value,apply)
                if not current() then return say(nil,'alternatives changed; reopen') end
                return UI.recipeNumber(label,value,function(n)
                    if not current() then return say(nil,'alternatives changed; reopen') end
                    apply(n);return render()
                end,say)
            end
            render=function()
                if not current() then return say(nil,'alternatives changed; reopen') end
                local fields={row(T('Minimum output'),tostring(draft.output),function()return editNumber('Minimum output',draft.output,function(n)draft.output=n end)end)}
                for i,r in ipairs(draft.inputs) do local index=i;local ingredient=r
                    fields[#fields+1]=row(T('Ingredient item ID')..' '..index,tostring(ingredient.item),function()return editNumber('Ingredient item ID',ingredient.item,function(n)ingredient.item=n end)end)
                    fields[#fields+1]=row(T('Ingredient quantity')..' '..index,tostring(ingredient.qty),function()return editNumber('Ingredient quantity',ingredient.qty,function(n)ingredient.qty=n end)end)
                    if #draft.inputs>1 then fields[#fields+1]=row(T('Remove ingredient')..' '..index,T('Draft only'),function()table.remove(draft.inputs,index);return render()end)end
                end
                if #draft.inputs<32 then fields[#fields+1]=row(T('Add ingredient'),T('Enter item ID'),function()return editNumber('Ingredient item ID',1,function(n)draft.inputs[#draft.inputs+1]={item=n,qty=1}end)end)end
                fields[#fields+1]=row(T('Review recipe changes'),T('Preview'),function()
                    if not current() then return say(nil,'alternatives changed; reopen') end
                    local ok,why=N.validateRecipe(item,draft.output,draft.inputs);if not ok then return say(nil,why)end
                    local review={row(T('Previous minimum output'),tostring(initial.output)),row(T('Proposed minimum output'),tostring(draft.output))}
                    for _,r in ipairs(initial.inputs) do review[#review+1]=row(T('Previous ingredient')..' '..r.item,tostring(r.qty)) end
                    for _,r in ipairs(draft.inputs) do review[#review+1]=row(T('Proposed ingredient')..' '..r.item,tostring(r.qty)) end
                    review[#review+1]=row(T('Confirm recipe edits'),T('Save alternative'),function()
                        if not current() then return say(nil,'alternatives changed; reopen') end
                        local saved,e=N.changeRecipeOption(item,key,draft,v,'CONFIRM');if not saved then return say(nil,e) end;return back()
                    end)
                    review[#review+1]=row(T('Back to editor'),T('Edit'),render);review[#review+1]=row(T('Cancel'),T('Discard draft'),back)
                    return show('Review alternative recipe',review)
                end)
                fields[#fields+1]=row(T('Cancel'),T('Discard draft'),back);return show('Edit alternative recipe',fields)
            end
            return render()
        end
        for _,opt in ipairs(comparison.options) do local key=opt.key;rows[#rows+1]=row(key,cost(opt.plan)..(opt.selected and ' (active)' or ''),function()
            return show('Confirm recipe selection',{row(key,cost(opt.plan)),row(T('Confirm'),T('Use recipe'),function()if not rawequal(root,ns.root) then return say(nil,'storage changed; reopen')end;local ok,reason=N.selectRecipeOption(item,key,v,'CONFIRM');if not ok then return say(nil,reason) end;return N.command('recipeoptions '..item..' '..qty)end),row(T('Cancel'),T('Back'),function()return N.command('recipeoptions '..item..' '..qty)end)})
        end)
            if key~='original' and not opt.selected then
                rows[#rows+1]=row(T('Edit alternative')..': '..key,T('Open'),function()return editAlternative(key)end)
                rows[#rows+1]=row(T('Remove alternative')..': '..key,T('Preview'),function()
                return show('Confirm alternative removal',{row(key,T('Active recipe unchanged')),row(T('Confirm removal'),T('Remove'),function()
                    if not rawequal(root,ns.root) then return say(nil,'storage changed; reopen') end
                    local ok,reason=N.changeRecipeOption(item,key,nil,v,'CONFIRM');if not ok then return say(nil,reason) end;return N.command('recipeoptions '..item..' '..qty)
                end),row(T('Cancel'),T('Back'),function()return N.command('recipeoptions '..item..' '..qty)end)})
            end) end
        end
        return show('Saved recipe alternatives',rows)
    elseif cmd=='recipescan' then
        local Q=ns.nexusRecipes
        Q.cancelReplacement()
        local function preview(id)
            local v,e=Q.preview(id);if not v then return say(nil,e) end
            local context=B.captureOwner();local active=true
            local function valid() return active and not R.inCombat() and B.sameOwner(context) end
            local rows={row(v.name,T('Minimum reported output')..': '..v.output),row(T('Maximum output'),tostring(v.maxOutput))}
            for _,r in ipairs(v.inputs) do rows[#rows+1]=row(tostring(r.item),tostring(r.qty)) end
            rows[#rows+1]=row(T('Import recipe'),T('Confirm'),function() if not valid() then return say(nil,'storage changed; preview again') end;local ok,err=Q.import(id,v,'CONFIRM');if not ok then return say(nil,err) end;active=false;return N.command('inventory '..v.item..' '..v.output) end)
            rows[#rows+1]=row(T('Save as alternative'),T('Confirm'),function()if not valid() then return say(nil,'storage changed; reopen') end;local current,err=Q.preview(id);if not current or not D.equal(current,v) then return say(nil,err or 'recipe changed; reopen')end;local ok,reason=N.saveRecipeOption(v.item,'profession_'..id,v.output,v.inputs,'CONFIRM');if not ok then return say(nil,reason)end;active=false;return N.command('recipeoptions '..v.item..' '..v.output)end)
            if B.fetch('recipes',tostring(v.item)) then
                rows[#rows+1]=row(T('Compare replacement recipe'),T('Preview'),function()
                    if not valid() then return say(nil,'preview expired') end
                    active=false;Q.cancelImport(v);local d,err=Q.replacementPreview(id);if not d then return say(nil,err) end
                    local compare={row(T('Saved minimum output'),tostring(d.old.output)),row(T('Proposed minimum output'),tostring(d.recipe.output))}
                    for _,r in ipairs(d.old.inputs) do compare[#compare+1]=row(T('Saved ingredient')..' '..r.item,tostring(r.qty)) end
                    for _,r in ipairs(d.recipe.inputs) do compare[#compare+1]=row(T('Proposed ingredient')..' '..r.item,tostring(r.qty)) end
                    compare[#compare+1]=row(T('Confirm recipe replacement'),T('Replace saved definition'),function()local ok,e=Q.replace(d.token,'CONFIRM');if not ok then return say(nil,e) end;return N.command('inventory '..v.item..' '..v.output) end)
                    compare[#compare+1]=row(T('Cancel'),T('Back'),function()Q.cancelReplacement();return N.command('recipescan preview '..id)end)
                    return show('Recipe replacement preview',compare)
                end)
            end
            rows[#rows+1]=row(T('Cancel'),T('Back'),function()active=false;Q.cancelImport(v);return N.command('recipescan')end);return show('Recipe preview',rows)
        end
        if a[2]=='preview' then return preview(tonumber(a[3])) end
        local offset=a[2] and tonumber(a[2]) or 1;if a[2] and not tonumber(a[2]) then return say(nil,'invalid offset') end
        local v,e=Q.scan(offset);if not v then return say(nil,e) end
        local rows={row(T('Unsupported or unlearned recipes'),tostring(v.rejected)),row(T('Recipes in open profession'),tostring(v.total))}
        for _,r in ipairs(v.rows) do local id=r.recipe;rows[#rows+1]=row(r.name,T('Preview'),function()return preview(id)end) end
        if v.next then rows[#rows+1]=row(T('Next page'),T('Open'),function()return N.command('recipescan '..v.next)end) end
        if v.offset>1 then rows[#rows+1]=row(T('Previous page'),T('Open'),function()return N.command('recipescan '..math.max(1,v.offset-40))end) end
        return show('Profession recipe discovery',rows)
    end
    if cmd=='publishdraft' then return UI.publishDraft(N,say,a[2],a[3])
    elseif cmd=='objectivequest' then local q=a[4]=='none' and false or tonumber(a[4]);if a[4]=='none' then q=false end;return say(ns.nexusProgress.bind(N,a[2],a[3],q,a[5]))
    elseif cmd=='progress' then
        if a[3] and #a==3 and tonumber(a[3]) then return say(N.goalProgress(a[2],tonumber(a[3]))) end
        local v,e=ns.nexusProgress.progress(N,a[2]);if not v then return say(nil,e) end
        local rows={row(T('Completed'),v.completed..' / '..v.total),row(T('Unknown'),tostring(v.unknown)),row(T('Active'),tostring(v.active)),row(T('Authored prerequisites met'),tostring(v.ready)),row(T('Prerequisites unconfirmed'),tostring(v.blocked)),row(T('Unbound objectives'),tostring(v.unbound))}
        local graph=a[2];for _,d in ipairs(v.nextSteps) do local node=d.key;rows[#rows+1]=row(T('Next objective')..': '..node,T(d.status),function()return N.command('objectivefocus '..graph..' '..node)end) end
        rows[#rows+1]=row(T('Authored prerequisites do not establish quest availability'),'')
        for _,d in ipairs(v.rows) do rows[#rows+1]=row(d.key,T(d.status)..(d.quest and (' / '..d.quest) or '')) end
        return show('Quest progression',rows)
    elseif cmd=='drafts' then return UI.drafts(N,say,a[2])
    elseif cmd=='benchmark' then return UI.benchmark(a,N.command,say)
    elseif cmd=='storageaudit' then
        local v,e=B.audit();if not v then return say(nil,e) end
        local rows={row(T('Records inspected'),tostring(v.records)),row(T('Storage issues'),tostring(v.invalid)),row(T('Scan complete'),v.complete and T('Yes') or T('No'))}
        for _,r in ipairs(v.sections) do rows[#rows+1]=row(r.name,string.format('%d records / %d issues%s',r.records,r.invalid,(r.semantic and ' / schema' or ' / structure')..(r.complete and '' or ' (limited)'))) end
        rows[#rows+1]=row(T('Economy record recovery'),T('Open'),N.economyRecoveryDesk)
        return show('Nexus storage audit',rows)
    elseif cmd=='retention' then return UI.retention(a,N.command,say)
    elseif cmd=='goalbind' then return say(ns.nexusCombat.bind(a[2],tonumber(a[3]),tonumber(a[4]),a[5],a[6]))
    elseif cmd=='goalunbind' then return say(ns.nexusCombat.unbind(a[2],a[3]))
    elseif cmd=='goalstatus' then
        local v,e=ns.nexusCombat.goalStatus(a[2]);if not v then return say(nil,e) end
        return show('Bound training goal',{row(v.label,T(v.status)),row(T('Character'),v.binding.character),row(T('Encounter / difficulty'),v.binding.encounter..' / '..v.binding.difficulty),row(T('Metric'),v.binding.metric),row(T('Target'),tostring(v.target)),row(T('Successful encounter median'),v.median and string.format('%.2f (%d samples)',v.median,v.samples) or T(v.reason or 'Unavailable')),row(T('Back to training goals'),T('Open'),function()return N.command('goals')end),row(T('Combat observation tools'),T('Open'),function()return N.command('combatmetrics')end)})
    elseif cmd=='cohort' then
        local Q=ns.nexusCombat;local v,e=Q.report(tonumber(a[2]),tonumber(a[3]));if not v then return say(nil,e) end
        local r={row(T('Successful encounters'),tostring(v.successes)),row(T('Failed encounters'),tostring(v.failures)),row(T('Truncated timelines'),tostring(v.truncated)),row(T('Invalid records excluded'),tostring(v.excluded)),row(T('Successful runs; partial explicit observations only'),'')}
        for _,k in ipairs({'seconds','observedDps','observedHps','interrupts'}) do local m=v.metrics[k];r[#r+1]=row(T('Success')..' / '..k,m and string.format('%.2f (%d samples)',m.median,m.samples) or T('Unavailable'));local f=v.failedMetrics[k];r[#r+1]=row(T('Failed')..' / '..k,f and string.format('%.2f (%d samples)',f.median,f.samples) or T('Unavailable')) end
        if a[4] then local g=N.goal(a[5]);if not plain(g) then return say(nil,'unknown goal') end;local result,err=Q.evaluate(v,a[4],g.target);if not result then return say(nil,err) end;r[#r+1]=row(T('Goal comparison'),string.format('%.2f / %.2f (%s)',result.median,result.target,result.achieved and T('Achieved') or T('Not achieved'))) end
        for _,x in ipairs(v.runs) do r[#r+1]=row(T('Encounter ')..x.index,string.format('%.1fs / %s / %s',x.seconds,x.success and T('Success') or T('Failed'),x.equipment and string.format('ilvl %.1f',x.equipment.equipped) or T('Equipment unknown'))) end
        return show('Encounter cohort',r)
    elseif cmd=='combatmetrics' then return show('Combat observation tools',{row(T('Encounter cohort analysis'),T('Open'),function()return N.scenarioDesk('cohort')end),row(T('Evaluate training goal'),T('Open'),function()return N.scenarioDesk('evaluate')end),row(T('Bind goal to current character encounters'),T('Open'),function()return N.scenarioDesk('goalbind')end),row(T('Training goals'),T('Open'),function() N.command('goals') end),row(T('Unbind training goal'),T('Open'),function()return N.scenarioDesk('goalunbind')end),row(T('Cooldown timing scenario'),T('Open'),function()return N.scenarioDesk('cooldown')end),row(T('Resource efficiency'),T('Open'),function()return N.scenarioDesk('resource')end),row(T('Explicit observations; no restricted combat data'),'')})
    elseif cmd=='cooldown' then
        local times={};for i=4,#a do local v=tonumber(a[i]);if not v then return say(nil,'invalid time') end;times[#times+1]=v end
        local v,e=P.cooldown(tonumber(a[2]),tonumber(a[3]),times);if not v then return say(nil,e) end
        local r={row(T('Recorded uses'),tostring(v.uses)),row(T('Ideal fixed-interval uses'),tostring(v.idealUses)),row(T('Delay after readiness (seconds)'),tostring(v.observedDelay)),row(T('Ready time after last use'),tostring(v.tail)),row(T('Earlier than model allows'),tostring(v.early)),row(T(v.label),'')};for _,g in ipairs(v.gaps) do r[#r+1]=row(string.format('%.1f - %.1f',g.from,g.to),tostring(g.seconds)) end;return show('Cooldown timing',r)
    elseif cmd=='resource' then local v,e=P.resource(tonumber(a[2]),tonumber(a[3]),tonumber(a[4]));if not v then return say(nil,e) end;return show('Resource efficiency',{row(T('Effective amount'),tostring(v.effective)),row(T('Effective amount per resource'),string.format('%.3f',v.perResource)),row(T('Waste percentage'),string.format('%.1f%%',v.wasteFraction*100)),row(T(v.label),'')})
    elseif cmd=='transfer' then
        if not a[2] then return show('Inventory transfer advice',{row(T('Plan own-bank withdrawal'),T('Open'),function()return N.scenarioDesk('transfer')end),row(T('Last recorded bank; no items moved'),'')}) end
        local v,e=P.transfer(tonumber(a[2]),tonumber(a[3]),tonumber(a[4]));if not v then return say(nil,e) end;return show('Inventory transfer advice',{row(T('Carried'),tostring(v.carried)),row(T('Needed'),tostring(v.needed)),row(T('Recorded bank stock'),v.bank and tostring(v.bank) or T('Unknown or stale')),row(T('Suggested withdrawal'),v.withdraw and tostring(v.withdraw) or T('Unavailable')),row(T('Remaining after withdrawal'),v.remaining and tostring(v.remaining) or T('Unknown')),row(T('Bank snapshot age in days'),v.bankAge and string.format('%.2f',v.bankAge) or T('Unavailable')),row(T('Verify stock and move manually'),'')})
    elseif cmd=='regions' then
        if a[2]=='save' then local x,y,w,h=tonumber(a[4]),tonumber(a[5]),tonumber(a[6]),tonumber(a[7]);if a[8]~='CONFIRM' or not P.region({},1920,1080,x,y,w,h) then return say(nil,'invalid region or confirmation') end;local _,err=B.checkedRecord('displayRegions',a[3]);if err then return say(nil,err) end;return say(store('displayRegions',a[3],{x=x,y=y,w=w,h=h},12)) end
        if a[2]=='project' then local l=N.loadLayout(a[3]);local v=N.viewport(a[4]);local g=B.checkedRecord('displayRegions',a[5]);if not l or not v or not plain(g) then return say(nil,'unknown layout, viewport or region') end;local p,e=P.region(l.panels,v.width,v.height,g.x,g.y,g.w,g.h);if not p then return say(nil,e) end;local r={row(T('Virtual canvas only; no OS monitor control'),'')};for _,d in ipairs(p) do r[#r+1]=row(d.id,string.format('%.0f, %.0f / %.0f x %.0f',d.x,d.y,d.w,d.h)) end;return show('Region projection',r) end
        return designPresetList('displayRegions')
    elseif cmd=='animations' then return designPresetList('animations')
    elseif cmd=='usagehistory' then
        if a[2]=='on' or a[2]=='off' then return say(N.setUsageHistory(a[2]=='on',a[3])) end
        if a[2]=='clear' then return say(N.clearUsageHistory(a[3])) end
        local enabled=N.usageHistoryEnabled();local root,db,profile=ns.root,ns.db,ns.profile
        local function action(clear)
            if R.inCombat() or not rawequal(root,ns.root) or not rawequal(db,ns.db) or profile~=ns.profile then return false end
            local expected=enabled;if clear then expected=D.copy(section('usageHistory',false))end;local pending=true
            return show('Confirm usage history change',{row(T(clear and 'Clear history' or (enabled and 'Disable history' or 'Enable history')),T('Confirm'),function()
                if not pending or R.inCombat() or not rawequal(root,ns.root) or not rawequal(db,ns.db) or profile~=ns.profile or (clear and not D.equal(expected,section('usageHistory',false))) or (not clear and enabled~=N.usageHistoryEnabled())then return false end
                pending=false;local ok,e;if clear then ok,e=N.clearUsageHistory('CONFIRM')else ok,e=N.setUsageHistory(not enabled,'CONFIRM')end;if not ok then return say(nil,e)end;return N.command('usagehistory')end),row(T('Cancel'),T('Back'),function()pending=false;return N.command('usagehistory')end)})
        end
        local r={row(T('Persistent usage history'),enabled and T('Enabled') or T('Disabled')),row(T('Enable or disable'),T('Open'),function()return action(false)end),row(T('Clear history'),T('Open'),function()return action(true)end)};for _,v in ipairs(N.toolUsage(true)) do r[#r+1]=row(T(v.command),tostring(v.count)) end;return show('Persistent tool usage',r)
    elseif cmd=='purchase' then local v,e=N.purchaseEstimate(tonumber(a[2]),tonumber(a[3]),tonumber(a[4]));if not v then return say(nil,e) end;return show('Carried-material purchase estimate',{row(T('Carried quantity'),tostring(v.carried)),row(T('Missing quantity'),tostring(v.shortfall)),row(T('Estimated copper cost'),v.cost and tostring(v.cost) or T('Unavailable')),row(T('Data age in days'),v.age and tostring(v.age) or T('Unavailable')),row(T('Cached price estimate; stock not verified'),''),row(T('Back to supply planner'),T('Open'),function()return N.supplyDesk(tonumber(a[2]),tonumber(a[3]),reportBack)end)})
    elseif cmd=='bindings' then local r={};for _,v in ipairs(N.bindingDirectory()) do r[#r+1]=row(T(v.target),v.first and (v.first..(v.second and (' / '..v.second) or '')) or T('Unbound')) end;r[#r+1]=row(T('Set Nexus keys in game Key Bindings under AddOns'),'');return show('Nexus keyboard bindings',r)
    elseif cmd=='toolusage' or cmd=='suggesttools' then local r={};local data=cmd=='toolusage' and N.toolUsage() or N.suggestTools();for _,v in ipairs(data) do local k=v.command;r[#r+1]=row(T(k),tostring(v.count),function() N.openCenterTool(k) end) end;return show(cmd=='toolusage' and 'Session tool usage' or 'Frequently opened tools',r)
    elseif cmd=='viewport' and a[2]=='save' then return say(N.saveViewport(a[3],tonumber(a[4]),tonumber(a[5]),a[6]))
    elseif cmd=='viewports' then return presetList('viewports')
    elseif cmd=='inspectlayouts' then local r={};for _,k in ipairs(keys('layouts')) do local layout=k;r[#r+1]=row(k,T('Open'),function()local opts={};for _,v in ipairs(keys('viewports'))do local viewport=v;opts[#opts+1]=row(v,T('Inspect'),function()return N.command('inspectlayout '..layout..' '..viewport)end)end;opts[#opts+1]=row(T('Back'),T('Open'),function()return N.command('inspectlayouts')end);opts[#opts+1]=row(T('Manage viewports'),T('Open'),function()return N.command('viewports')end);return show('Choose viewport',opts)end) end;return show('Layout accessibility inspector',r)
    elseif cmd=='inspectlayout' or cmd=='workspacefit' then local v,e;if cmd=='inspectlayout' then v,e=N.inspectLayout(a[2],a[3]) else v,e=N.workspaceFit(a[2],a[3]) end;if not v then return say(nil,e) end;local r={row(T('Viewport'),v.width..' x '..v.height),row(T('Contrast ratio'),string.format('%.2f:1',v.contrast)),row(T('Detected issues'),tostring(#v.issues))};for _,d in ipairs(v.issues) do r[#r+1]=row(T(d.kind),d.detail) end;for _,d in ipairs(v.pixels) do r[#r+1]=row(d.id,string.format('%.0f x %.0f',d.w,d.h)) end;return show('Layout accessibility inspector',r)
    elseif cmd=='shortcut' and a[2]=='save' then return say(N.saveNav(a[3],a[4],a[5]))
    elseif cmd=='shortcut' then return N.openNav(a[2])
    elseif cmd=='shortcuts' then return presetList('navShortcuts')
    elseif cmd=='preparation' and a[2]=='bind' then return say(ns.nexusCombat.preparationBind(N,a[3],a[4],tonumber(a[5]),tonumber(a[6]),a[7]))
    elseif cmd=='preparation' and a[2]=='unbind' then return say(ns.nexusCombat.preparationUnbind(N,a[3],a[4],a[5]))
    elseif cmd=='preparation' and a[2]=='assess' then
        local v,e=ns.nexusCombat.preparationStatus(N,a[3]);if not v then return say(nil,e) end
        local rows={row(T('Carried item readiness; manual confirmations unchanged'),v.ready..' ready / '..v.short..' short / '..v.unknown..' unknown')}
        for _,r in ipairs(v.items) do rows[#rows+1]=row(r.key,r.status..(r.item and (' / item '..r.item..' / '..tostring(r.carried or '?')..' / '..r.required..' total required') or '')) end
        return show('Preparation assessment',rows)
    elseif cmd=='preparation' and a[2]=='save'  then local items={};for i=5,#a do items[#items+1]=a[i] end;return say(N.savePreparation(a[3],items,a[4]))
    elseif cmd=='preparation' and a[2]=='reset' then return say(N.preparationReset(a[3],a[4]))
    elseif cmd=='preparation' and a[2]=='mark' then if a[5]~='done' and a[5]~='todo' then return say(nil,'choose done or todo') end;return say(N.preparationMark(a[3],a[4],a[5]=='done',a[6]))
    elseif cmd=='preparation' then
        local r={};local context=B.captureOwner()
        local function current()return not R.inCombat() and B.sameOwner(context)end
        if a[2] then
            local key=a[2];local v,e=N.preparation(key);if not v then return say(nil,e) end
            local original=D.copy(v.items);local oldRules=fetch('preparationItems',key);local rules=D.copy(oldRules or {});local items=D.copy(original);local alive=true
            if not rules or not items then return say(nil,'invalid checklist') end
            local function safe()return alive and current() and D.equal(original,fetch('preparation',key)) and D.equal(oldRules,fetch('preparationItems',key))end
            local function back()alive=false;N.cancelPreparationEdit();return N.command('preparation '..key)end
            local function review(remove)
                if not safe() then return say(nil,'checklist changed; reopen') end
                local p,err=N.previewPreparationEdit(key,items,rules,remove);if not p then return say(nil,err) end
                return show('Review preparation changes',{row(key,remove and T('Remove checklist') or tostring(#items)..' tasks'),row(T('Confirm preparation changes'),T('Apply'),function()if not safe() then return say(nil,'checklist changed; reopen') end;local ok,e=N.commitPreparationEdit(p.token,'CONFIRM');if not ok then return say(nil,e) end;alive=false;return N.command(remove and 'preparation' or 'preparation '..key)end),row(T('Cancel'),T('Discard'),back)})
            end
            local function edit()
                if not safe() then return say(nil,'checklist changed; reopen') end
                local rows={};for _,task in ipairs(items) do local k=task.key;local rule=rules[k]
                    rows[#rows+1]=row(k,rule and (rule.item..' x '..rule.qty) or T('Manual'))
                    rows[#rows+1]=row(T('Set requirement: ')..k,T('Edit'),function()return UI.recipeNumber('Item ID',rule and rule.item or 1,function(item)if not safe() then return say(nil,'checklist changed') end;return UI.recipeNumber('Quantity',rule and rule.qty or 1,function(qty)if not safe() or qty>100000 then return say(nil,'invalid quantity or stale checklist') end;rules[k]={item=item,qty=qty};return edit()end,say)end,say)end)
                    if rule then rows[#rows+1]=row(T('Clear requirement: ')..k,T('Clear'),function()rules[k]=nil;return edit()end)end
                    if #items>1 then rows[#rows+1]=row(T('Remove task: ')..k,T('Remove'),function()if not safe() then return say(nil,'checklist changed') end;for i,t in ipairs(items) do if t.key==k then table.remove(items,i);break end end;rules[k]=nil;return edit()end)end
                end
                rows[#rows+1]=row(T('Add preparation task'),T('Add'),function()return UI.objectiveName('Task name','',function(name)if not safe() or #items>=24 then return say(nil,'checklist changed or full') end;for _,t in ipairs(items) do if t.key==name then return say(nil,'duplicate task') end end;items[#items+1]={key=name,done=false};return edit()end,say)end)
                rows[#rows+1]=row(T('Review preparation changes'),T('Preview'),function()return review(false)end);rows[#rows+1]=row(T('Cancel'),T('Discard'),back);return show('Edit preparation checklist',rows)
            end
            r[1]=row(T('Manually confirmed tasks'),v.done..' / '..v.total);for _,task in ipairs(v.items) do local k,d=task.key,task.done;r[#r+1]=row(k,T(d and 'Done' or 'To do'),function()if safe() and N.preparationMark(key,k,not d,'CONFIRM') then return back() end;return say(nil,'checklist changed')end)end
            r[#r+1]=row(T('Assess carried requirements'),T('Open'),function()return N.command('preparation assess '..key)end)
            r[#r+1]=row(T('Edit preparation checklist'),T('Open'),edit)
            r[#r+1]=row(T('Remove preparation checklist'),T('Preview'),function()return review(true)end)
        else
            for _,k in ipairs(keys('preparation')) do local name=k;r[#r+1]=row(k,T('Open'),function()return N.command('preparation '..name)end)end
            r[#r+1]=row(T('Create preparation profile'),T('Open'),function()return UI.objectiveName('Checklist name','',function(name)if not current() then return say(nil,'profile changed')end;return UI.objectiveName('First task','',function(task)if not current() then return say(nil,'profile changed') end;local alive=true;return show('Create preparation checklist',{row(name,task),row(T('Confirm checklist creation'),T('Create'),function()if not alive or not current() then return say(nil,'profile changed')end;alive=false;local ok,e=N.savePreparation(name,{task},'CONFIRM');if not ok then return say(nil,e)end;return N.command('preparation '..name)end),row(T('Cancel'),T('Discard'),function()alive=false;return N.command('preparation')end)})end,say)end,say)end)
        end
        return show('Combat preparation checklist',r)
    elseif cmd=='contrastbind' then return say(N.bindPreviewContrast(a[2],a[3]))
    elseif cmd=='visual' and a[2]=='contrast' then return N.visualContrast(a[3])
    elseif cmd=='visual' and a[2]=='objectives' then return N.visualObjectives(a[3])
    elseif cmd=='objectivefocus' or cmd=='objectiveedit' then
        local graph,node=a[2],a[3];local nodes=fetch('objectiveGraphs',graph);if not N.objectivePlan(nodes) or not id(node) or (cmd=='objectivefocus' and not nodes[node]) then return say(nil,'unknown objective') end
        local Q=ns.nexusProgress;Q.cancelObjectiveEdit();local context=B.captureOwner();local oldBindings=fetch('objectiveQuests',graph);local deps=D.copy(nodes[node] or {});local quest=oldBindings and oldBindings[node] or false;local alive=true
        local function safe()return alive and not R.inCombat() and B.sameOwner(context) and D.equal(nodes,fetch('objectiveGraphs',graph)) and D.equal(oldBindings,fetch('objectiveQuests',graph))end
        local function back()alive=false;Q.cancelObjectiveEdit();return N.command('objectives '..graph)end
        local function review(remove)
            if not safe() then return say(nil,'objective changed; reopen') end
            local v,e=Q.previewObjectiveEdit(N,graph,node,deps,quest,remove);if not v then return say(nil,e) end
            return show('Confirm objective changes',{row(node,remove and T('Remove objective') or T('Save objective')),row(T('Prerequisites'),table.concat(v.requires,', ')),row(T('Quest ID'),tostring(v.quest or 'none')),row(T('Confirm objective changes'),T('Apply'),function()if not safe() then return say(nil,'objective changed; reopen') end;local ok,err=Q.commitObjectiveEdit(v.token,'CONFIRM');if not ok then return say(nil,err) end;return back()end),row(T('Cancel'),T('Discard'),back)})
        end
        local function render()
            if not safe() then return say(nil,'objective changed; reopen') end
            local r={row(node,T('Prerequisites'))};local selected={};for _,k in ipairs(deps) do selected[k]=true;r[#r+1]=row(k,T('Required')) end
            for _,k in ipairs(N.objectivePlan(nodes)) do local name=k.key;if name~=node then r[#r+1]=row((selected[name] and 'Remove prerequisite: ' or 'Add prerequisite: ')..name,T('Toggle'),function()if not safe() then return say(nil,'objective changed; reopen') end;if selected[name] then for i,d in ipairs(deps) do if d==name then table.remove(deps,i);break end end elseif #deps<16 then deps[#deps+1]=name end;return render()end)end end
            r[#r+1]=row(T('Quest ID'),tostring(quest or 'none'),function()return UI.recipeNumber('Quest ID',quest or 1,function(n)if not safe() then return say(nil,'objective changed; reopen') end;quest=n;return render()end,say)end)
            r[#r+1]=row(T('Clear quest binding'),T('Clear'),function()quest=false;return render()end)
            r[#r+1]=row(T('Review objective changes'),T('Preview'),function()return review(false)end)
            if nodes[node] then r[#r+1]=row(T('Remove objective'),T('Preview'),function()return review(true)end)end
            r[#r+1]=row(T('Cancel'),T('Discard'),back);return show('Objective details',r)
        end
        return render()
    elseif cmd=='visualcenter' then return N.visualCenter(a[2])
    elseif cmd=='center' then return N.center(a[2])
    elseif cmd=='alltools' then return N.show()
    elseif cmd=='centerusage' then local r={};for _,v in ipairs(N.centerUsage()) do local k=v.name:lower();r[#r+1]=row(T(v.name),tostring(v.count),function() N.center(k) end) end;return show('Session navigation usage',r)
    elseif cmd=='contrastprofile' and a[2]=='save' then return say(N.saveContrastProfile(a[3],{tonumber(a[4]),tonumber(a[5]),tonumber(a[6])},{tonumber(a[7]),tonumber(a[8]),tonumber(a[9])},a[10]))
    elseif cmd=='contrastedit' then
        local key=a[2];if not id(key) or key=='default' then return say(nil,'invalid profile name') end
        local root,db=ns.root,ns.db;local t=section('contrastProfiles',false);local raw=t and rawget(t,key);local original=fetch('contrastProfiles',key)
        if raw~=nil and (not original or not N.contrastProfile(key) or not D.equal(raw,original)) then return say(nil,'malformed contrast profile') end
        local binding=fetch('previewAppearance','layout');local fg,bg={1,1,1},{.12,.46,.66};if original then fg,bg=fetch('contrastProfiles',key).fg,fetch('contrastProfiles',key).bg end
        local alive=true;local revision=0
        local function safe()
            local now=section('contrastProfiles',false);local current=now and rawget(now,key)
            return alive and not R.inCombat() and rawequal(root,ns.root) and rawequal(db,ns.db) and D.equal(original,current) and D.equal(binding,fetch('previewAppearance','layout'))
        end
        local function back()alive=false;return N.command('contrastprofiles')end
        local function review(action)
            if not safe() then return say(nil,'contrast profile changed; reopen') end
            if action=='remove' and (not original or binding==key) then return say(nil,'unbind profile before removal') end
            local v=N.contrast(fg,bg);local rev=revision
            return show('Review contrast profile',{row(key,T(action)),row(T('Proposed contrast ratio'),string.format('%.2f:1',v.ratio)),row(T('Normal text'),tostring(v.normalText)),row(T('Large text'),tostring(v.largeText)),row(T('Confirm contrast changes'),T('Apply'),function()
                if not safe() or rev~=revision then return say(nil,'contrast profile changed; reopen')end
                local ok,e
                if action=='remove' then ok,e=B.remove('contrastProfiles',key,original)
                elseif action=='bind' then ok,e=N.bindPreviewContrast(key,'CONFIRM')
                else ok,e=N.saveContrastProfile(key,fg,bg,'CONFIRM')end
                if not ok then return say(nil,e)end;return back()
            end),row(T('Cancel'),T('Discard'),back)})
        end
        local function render()
            if not safe() then return say(nil,'contrast profile changed; reopen')end
            local v=N.contrast(fg,bg);local r={row(T('Contrast ratio'),string.format('%.2f:1',v.ratio)),row(T('Normal text'),tostring(v.normalText)),row(T('Large text'),tostring(v.largeText))}
            for _,group in ipairs({{label='Foreground',colors=fg},{label='Background',colors=bg}})do
                for i,ch in ipairs({'red','green','blue'})do local colors,channel=group.colors,i;local label=group.label..' '..ch;r[#r+1]=row(T(label),tostring(colors[channel]),function()if not safe() then return say(nil,'contrast profile changed')end;return UI.contrastChannel(label,colors[channel],function(n)if not safe()then return say(nil,'contrast profile changed')end;colors[channel]=n;revision=revision+1;return render()end,say)end)end
            end
            r[#r+1]=row(T('Review contrast changes'),T('Preview'),function()return review('save')end)
            if original and binding~=key then r[#r+1]=row(T('Remove contrast profile'),T('Preview'),function()return review('remove')end)end
            r[#r+1]=row(T('Cancel'),T('Discard'),back);return show('Edit contrast profile',r)
        end
        return render()
    elseif cmd=='contrastprofile' then
        local key=a[2];local v,e=N.contrastProfile(key);if not v then return say(nil,e)end
        local root,db,binding=ns.root,ns.db,fetch('previewAppearance','layout');local old=fetch('contrastProfiles',key);local alive=true
        local function safe()return alive and not R.inCombat() and rawequal(root,ns.root) and rawequal(db,ns.db) and D.equal(old,fetch('contrastProfiles',key)) and D.equal(binding,fetch('previewAppearance','layout'))end
        return show('Contrast diagnostics',{row(T('Contrast ratio'),string.format('%.2f:1',v.ratio)),row(T('Normal text'),tostring(v.normalText)),row(T('Large text'),tostring(v.largeText)),row(T('Preview colors'),T('Open'),function()return N.visualContrast(key)end),row(T('Edit contrast profile'),T('Open'),function()if not safe()then return say(nil,'contrast profile changed')end;alive=false;return N.command('contrastedit '..key)end),row(T(binding==key and 'Restore default preview colors' or 'Use for layout previews'),T('Preview'),function()
            if not safe()then return say(nil,'contrast profile changed')end
            return show('Confirm preview appearance',{row(key,T(binding==key and 'Restore default' or 'Bind profile')),row(T('Confirm preview appearance'),T('Apply'),function()if not safe()then return say(nil,'contrast profile changed')end;alive=false;local ok,err=N.bindPreviewContrast(binding==key and 'default' or key,'CONFIRM');if not ok then return say(nil,err)end;return N.command('contrastprofile '..key)end),row(T('Cancel'),T('Discard'),function()alive=false;return N.command('contrastprofile '..key)end)})
        end)})
    elseif cmd=='contrastprofiles' then
        local root,db=ns.root,ns.db;local r={row(T('Create contrast profile'),T('Open'),function()return UI.objectiveName('Contrast profile name','',function(name)
            if not rawequal(root,ns.root) or not rawequal(db,ns.db) or R.inCombat()then return say(nil,'profile changed')end
            local records=section('contrastProfiles',false);if name=='default' or (records and rawget(records,name)~=nil)then return say(nil,'profile already exists or reserved name')end
            return N.command('contrastedit '..name)
        end,say)end)};for _,k in ipairs(keys('contrastProfiles'))do local name=k;r[#r+1]=row(k,T('Open'),function()return N.command('contrastprofile '..name)end)end;return show('Contrast profiles',r)
    elseif cmd=='sourcing' then
        if #a<5 or (#a-2)%3~=0 then return say(nil,'sourcing QTY LABEL AVAILABLE UNITCOST ...') end
        local offers={};for i=3,#a,3 do offers[#offers+1]={label=a[i],quantity=tonumber(a[i+1]),unitCost=tonumber(a[i+2])} end
        local v,e=N.sourcing(tonumber(a[2]),offers);if not v then return say(nil,e) end;local r={row(T('Known purchase cost'),tostring(v.cost)),row(T('Missing quantity'),tostring(v.missing))};for _,o in ipairs(v.picks) do r[#r+1]=row(o.label,tostring(o.quantity)..' x '..tostring(o.unitCost)) end;return show('Material sourcing scenario',r)
    elseif cmd=='objective' then local deps={};for i=5,#a do deps[#deps+1]=a[i] end;return say(N.saveObjective(a[2],a[3],deps,a[4]))
    elseif cmd=='objectives' then
        local r={};local graph=a[2];local root,db=ns.root,ns.db
        local function current()return not R.inCombat() and rawequal(root,ns.root) and rawequal(db,ns.db)end
        if graph then
            local v,e=N.savedObjectives(graph);if not v then return say(nil,e) end
            for i,d in ipairs(v) do local node=d.key;r[#r+1]=row(i..'. '..node,table.concat(d.requires,', '),function()return N.command('objectivefocus '..graph..' '..node)end)end
            r[#r+1]=row(T('Add objective'),T('Open'),function()return UI.objectiveName('Objective name','',function(name)if not current() then return say(nil,'profile changed') end;return N.command('objectiveedit '..graph..' '..name)end,say)end)
            r[#r+1]=row(T('Quest progression'),T('Open'),function()return N.command('progress '..graph)end)
            r[#r+1]=row(T('Remove objective graph'),T('Preview'),function()
                if not current() then return say(nil,'profile changed') end
                local Q=ns.nexusProgress;local p,e=Q.previewGraphRemoval(N,graph);if not p then return say(nil,e) end
                return show('Remove objective graph',{row(graph,tostring(p.count)..' objectives'),row(T('Quest bindings removed'),tostring(p.bindings)),row(T('Confirm graph removal'),T('Remove'),function()local ok,err=Q.commitObjectiveEdit(p.token,'CONFIRM');if not ok then return say(nil,err) end;return N.command('objectives')end),row(T('Cancel'),T('Back'),function()Q.cancelObjectiveEdit();return N.command('objectives '..graph)end)})
            end)
        else
            for _,k in ipairs(keys('objectiveGraphs')) do local name=k;r[#r+1]=row(k,T('Open'),function()return N.command('objectives '..name)end)end
            r[#r+1]=row(T('Create objective graph'),T('Open'),function()
                return UI.objectiveName('Graph name','',function(name)
                    if not current() then return say(nil,'profile changed') end
                    local function available()
                        local t=section('objectiveGraphs',false);local q=section('objectiveQuests',false)
                        return current() and (not t or (R.readable(rawget(t,name)) and rawget(t,name)==nil)) and (not q or (R.readable(rawget(q,name)) and rawget(q,name)==nil))
                    end
                    if not available() then return say(nil,'graph name already used') end
                    return UI.objectiveName('First objective','',function(node)
                        if not available() then return say(nil,'graph changed; reopen') end
                        local alive=true
                        return show('Create objective graph',{row(name,node),row(T('Confirm graph creation'),T('Create'),function()
                            if not alive or not available() then return say(nil,'graph changed; reopen') end
                            alive=false;local ok,e=N.saveObjective(name,node,{},'CONFIRM');if not ok then return say(nil,e) end;return N.command('objectives '..name)
                        end),row(T('Cancel'),T('Discard'),function()alive=false;return N.command('objectives')end)})
                    end,say)
                end,say)
            end)
        end
        return show('Objective prerequisites',r)
    elseif cmd=='access' and a[2]=='save' then
        if a[5]~='full' and a[5]~='brief' then return say(nil,'choose full or brief') end
        return say(N.saveAccess(a[3],tonumber(a[4]),a[5]=='full',a[6]))
    elseif cmd=='access' and a[2]=='speak' then return say(N.readPriorityNotice())
    elseif cmd=='access' and a[2]=='inbox' then
        local v,e=N.accessInbox();if not v then return say(nil,e) end;local r={};for _,n in ipairs(v) do r[#r+1]=row(n.text,n.detail) end;return show('Priority inbox',r)
    elseif cmd=='access' then
        local r={};for _,k in ipairs({'inbox','timeline'}) do
            local view=k;local v=N.access(view)
            r[#r+1]=row(view,v and (tostring(v.minimum)..' / '..T(v.details and 'Full' or 'Brief')) or T('Unavailable'),v and function()
                local v,e=N.access(view);if not v then return say(nil,e) end
                local root,profile=ns.root,ns.profile;local owner=section('accessProfiles',false);local initial=fetch('accessProfiles',view);local draft={minimum=v.minimum,details=v.details};local alive=true
                local function current() return alive and not R.inCombat() and rawequal(root,ns.root) and profile==ns.profile and rawequal(owner,section('accessProfiles',false)) and D.equal(initial,fetch('accessProfiles',view)) and N.access(view)~=nil end
                local function back() alive=false;return N.command('access') end
                local render
                render=function()
                    if not current() then return say(nil,'preferences changed; reopen') end
                    local rows={row(T('Minimum priority'),tostring(draft.minimum)),row(T('Detail level'),T(draft.details and 'Full' or 'Brief'))}
                    if view=='inbox' then for i=1,3 do local priority=i;rows[#rows+1]=row(T('Choose priority')..' '..priority,T('Draft'),function() if not current() then return say(nil,'preferences changed; reopen') end;draft.minimum=priority;return render() end) end end
                    rows[#rows+1]=row(T('Toggle detail level'),T('Draft'),function() if not current() then return say(nil,'preferences changed; reopen') end;draft.details=not draft.details;return render() end)
                    rows[#rows+1]=row(T('Reset to defaults'),T('Draft'),function() if not current() then return say(nil,'preferences changed; reopen') end;draft.minimum=1;draft.details=true;return render() end)
                    rows[#rows+1]=row(T('Review accessibility changes'),T('Preview'),function()
                        if not current() then return say(nil,'preferences changed; reopen') end
                        local minimum,details=draft.minimum,draft.details;local valid=true
                        return show('Review accessibility preferences',{row(T('Previous minimum'),tostring(v.minimum)),row(T('Proposed minimum'),tostring(minimum)),row(T('Previous detail level'),T(v.details and 'Full' or 'Brief')),row(T('Proposed detail level'),T(details and 'Full' or 'Brief')),row(T('Confirm accessibility changes'),T('Save'),function() if not valid or not current() then return say(nil,'preferences changed; reopen') end;valid=false;local ok,e=N.saveAccess(view,minimum,details,'CONFIRM');if not ok then return say(nil,e) end;return back() end),row(T('Back to editor'),T('Edit'),function()valid=false;return render()end),row(T('Cancel'),T('Discard draft'),function()valid=false;return back()end)})
                    end)
                    rows[#rows+1]=row(T('Cancel'),T('Discard draft'),back);return show('Edit accessibility preferences',rows)
                end
                return render()
            end or nil)
        end
        r[#r+1]=row(T('Read highest priority notice'),T('Open'),function() N.readPriorityNotice() end);return show('Accessibility preferences',r)
    elseif cmd=='timeline' then
        local v,e=N.timeline(tonumber(a[2]),tonumber(a[3]),tonumber(a[4]),a[5]~='all' and a[5] or nil);if not v then return say(nil,e) end
        local pref=N.access('timeline');if not pref then return say(nil,'malformed accessibility preference') end
        local r={row(T('Dropped observations'),tostring(v.dropped))};for _,d in ipairs(v.events) do r[#r+1]=row(string.format('%.1fs / %s',d.t,T(d.kind)),pref.details and (tostring(d.spell)..' / '..tostring(d.amount)) or tostring(d.spell)) end;return show('Recorded encounter observations',r)
    elseif cmd=='keyframe' then return say(N.editKeyframe(a[2],tonumber(a[3]),tonumber(a[4]),tonumber(a[5]),a[6]))
    elseif cmd=='keyframes' then
        local v,e=N.animationFrames(a[2]);if not v then return say(nil,e) end;local r={};local key=a[2];for i,f in ipairs(v) do local at=f.at;r[#r+1]=row(tostring(i)..' / '..tostring(at)..'s',tostring(f.alpha),function() N.visualAnimation(key,at) end) end;return show('Animation keyframes',r)
    end

    local rows={}
    if cmd=='startupchart' then return N.visualStartup()
    elseif cmd=='startupcosts' then local v,e=N.startupCosts(tonumber(a[2]) or 10);if not v then return say(nil,e) end;rows={row(T('Measured total'),string.format('%.1f ms',v.total)),row(T('Deferred startup'),string.format('%.1f ms',v.deferred))};for _,r in ipairs(v.rows) do rows[#rows+1]=row(r.key,string.format('%.1f ms',r.ms)) end
    elseif cmd=='visual' and a[2]=='dependencies' then return N.visualDependencies(a[3])
    elseif cmd=='recommendations' then for _,v in ipairs(N.recommendations()) do local key=v.key;rows[#rows+1]=row(T(v.reason),tostring(v.count),function() N.command(key) end) end
    elseif cmd=='reward' then local items={};if (#a-2)%2~=0 then return say(nil,'invalid reward pairs') end;for i=3,#a,2 do items[#items+1]={item=tonumber(a[i]),level=tonumber(a[i+1])} end;local v,e=N.rewardCompare(tonumber(a[2]),items);if not v then return say(nil,e) end;rows={row(T('Same-slot item levels only'),T('Not a stat or upgrade recommendation'))};for _,r in ipairs(v) do rows[#rows+1]=row(tostring(r.item),string.format('%+.1f',r.delta)) end
    elseif cmd=='detour' then local v,e=N.detourCompare(a[2],tonumber(a[3]),tonumber(a[4]),tonumber(a[5]),tonumber(a[6]));if not v then return say(nil,e) end;rows={row(T('Skill requirement met'),tostring(v.eligible)),row(T('Skill shortfall'),tostring(v.skillShortfall)),row(T('Base XP/hour'),string.format('%.1f',v.baseRate)),row(T('With detour XP/hour'),string.format('%.1f',v.withDetour)),row(T('XP/hour change'),string.format('%+.1f',v.delta))}
    elseif cmd=='gear' and a[2]=='capture'  then local encounter;if a[4]~='-' then encounter=tonumber(a[4]);if not encounter then return say(nil,'invalid encounter') end end;return say(N.gearCapture(a[3],encounter,a[5]))
    elseif cmd=='gear' and a[2]=='compare' then local v,e=N.gearCompare(a[3],a[4]);if not v then return say(nil,e) end;rows={row(T('Equipped item level'),string.format('%.1f -> %.1f',v.first,v.second)),row(T('Change'),string.format('%+.1f',v.delta))};if v.dps~=nil then rows[#rows+1]=row(T('Observed DPS difference'),string.format('%+.1f',v.dps)) end;if v.hps~=nil then rows[#rows+1]=row(T('Observed HPS difference'),string.format('%+.1f',v.hps)) end;rows[#rows+1]=row(T('Gear and encounter association is manual'),T('Not a causal comparison'))
    elseif cmd=='gear' then for _,k in ipairs(keys('gearSamples')) do local v=fetch('gearSamples',k);if plain(v) and number(v.equipped,1,10000) then rows[#rows+1]=row(k,string.format('%.1f',v.equipped)) end end
    elseif cmd=='recent' then return N.recentSettings()
    elseif cmd=='override' and a[2]=='preview' then local v,e=N.overridePreview(a[3]);if not v then return say(nil,e) end;for _,r in ipairs(v) do rows[#rows+1]=row(r.key,tostring(r.before)..' -> '..tostring(r.after)) end
    elseif cmd=='override' and a[2]=='begin' then return say(N.overrideBegin(a[3],a[4]))
    elseif cmd=='override' and a[2]=='restore' then return say(N.overrideRestore(a[3]))
    elseif cmd=='override' and a[2]=='discard' then return say(N.overrideDiscard(a[3]))
    elseif cmd=='override' and a[2]=='status' then local v,e=N.overrideStatus();if not v then return say(nil,e) end;rows={row(T('Profile'),v.profile),row(T('Settings draft'),v.name)};for _,r in ipairs(v.rows) do rows[#rows+1]=row(r.key,tostring(r.before)..' -> '..tostring(r.after)) end
    elseif cmd=='monitor' and a[2]=='start' then return say(N.startMarketMonitor(tonumber(a[3]),a[4]))
    elseif cmd=='monitor' and a[2]=='stop' then return say(N.stopMarketMonitor())
    elseif cmd=='monitor' then local v=N.marketMonitorStatus();rows={row(T('Market monitor'),tostring(v.active)),row(T('Remaining seconds'),string.format('%.0f',v.seconds)),row(T('Sample interval'),tostring(v.interval))}
        local root,db,profile,expected=ns.root,ns.db,ns.profile,marketMonitor;local house=R.ask(ns.PriceHouseKey)
        local function current()return not R.inCombat() and rawequal(root,ns.root) and rawequal(db,ns.db) and profile==ns.profile and rawequal(expected,marketMonitor) and house==R.ask(ns.PriceHouseKey)end
        if v.active then rows[#rows+1]=row(T('Stop monitor'),T('Open'),function()if not current()then return false end;local ok,e=N.stopMarketMonitor();if not ok then return say(nil,e)end;return N.command('monitor')end)
        else rows[#rows+1]=row(T('Start market monitor'),T('Open'),function()if not current()then return false end;return UI.routeValue('Monitor minutes',15,1,60,function(minutes)if not current()then return false end;local pending=true;return show('Confirm market monitor',{row(T('Duration in minutes'),tostring(minutes)),row(T('Confirm action'),T('Apply'),function()if not pending or not current()then return false end;pending=false;local ok,e=N.startMarketMonitor(minutes,'CONFIRM');if not ok then return say(nil,e)end;return N.command('monitor')end),row(T('Cancel'),T('Back'),function()pending=false;return N.command('monitor')end)})end,say)end)end
        rows[#rows+1]=row(T('Refresh'),T('Open'),function()return N.command('monitor')end)
        rows[#rows+1]=row(T('Market watchlist'),T('Open'),function()return N.command('marketwatch')end)
        rows[#rows+1]=row(T('Notification inbox'),T('Open'),function()return N.command('inbox')end)
    elseif cmd=='dependencygraph' and a[2] then local v,e=N.dependencyFocus(a[2]);if not v then return say(nil,e) end;rows={row(v.key,v.state)};for _,k in ipairs(v.requires) do local missing=false;for _,m in ipairs(v.missing) do if m==k then missing=true end end;local dep=k;rows[#rows+1]=row(dep,missing and T('Missing dependency') or T('Requires'),not missing and function() N.command('dependencygraph '..dep) end or nil) end;for _,k in ipairs(v.dependents) do local dep=k;rows[#rows+1]=row(dep,T('Dependent'),function() N.command('dependencygraph '..dep) end) end
    elseif cmd=='layoutedit' and a[2]=='menu' then return N.layoutEditor()
    elseif cmd=='layoutedit' and (a[2]=='undo' or a[2]=='redo') then return say(N.layoutDraftHistory(a[2]))
    elseif cmd=='layoutedit' and a[2]=='select' then return say(N.layoutDraftSelect(a[3]))
    elseif cmd=='layoutedit' and a[2]=='insert' then return say(N.layoutDraftInsert(a[3],a[4]))
    elseif cmd=='layoutedit' and a[2]=='remove' then return say(N.layoutDraftRemove(a[3]))
    elseif cmd=='layoutedit' and a[2]=='controls' then return N.layoutControls(a[3])
    elseif cmd=='layoutedit' and a[2]=='resize' then return say(N.resizeLayoutDraft(a[3],tonumber(a[4]),tonumber(a[5])))
    elseif cmd=='layoutedit' and a[2]=='align' then return say(N.alignLayoutDraft(a[3],a[4]))
    elseif cmd=='efficiency' then local v,e=N.encounterEfficiency(tonumber(a[2]));if not v then return say(nil,e) end;for _,k in ipairs({'seconds','estimatedDamage','estimatedHealing','interruptsPerMinute'}) do if v[k]~=nil then rows[#rows+1]=row(k,string.format('%.2f',v[k])) end end
    elseif cmd=='economyreport' and a[2]=='save' then local items={};for i=5,#a do local v=tonumber(a[i]);if not v then return say(nil,'invalid item') end;items[#items+1]=v end;return say(N.saveEconomyReport(a[3],items,a[4]))
    elseif cmd=='economyreport' then local v,e=N.economyReport(a[2]);if not v then return say(nil,e) end;for _,m in ipairs(v) do rows[#rows+1]=row(tostring(m.item),m.latest and tostring(m.latest) or T('Unavailable')) end
    elseif cmd=='usage' then local v,e=N.usageReview();if not v then return say(nil,e) end;for _,m in ipairs(v) do rows[#rows+1]=row(m.key,tostring(m.calls)) end
    elseif cmd=='visual' and a[2]=='edit' then return N.visualEdit(a[3])
    elseif cmd=='layoutedit' and a[2]=='commit' then return say(N.commitLayoutEdit(a[3]))
    elseif cmd=='layoutedit' and a[2]=='cancel' then return say(N.cancelLayoutEdit())
    elseif cmd=='animation' and a[2]=='play' then return N.playAnimation(a[3])
    elseif cmd=='marketwatch' and a[2]=='add' then return say(N.watchMarket(tonumber(a[3]),tonumber(a[4]),a[5]))
    elseif cmd=='marketwatch' and a[2]=='remove' then return say(N.unwatchMarket(tonumber(a[3]),a[4]))
    elseif cmd=='marketwatch' then
        rows[#rows+1]=row(T('Set market target'),T('Open'),function()return N.scenarioDesk('watchtarget',function()return N.command('marketwatch')end)end)
        local watch,err=N.marketWatch();if not watch then return say(nil,err) end;for _,v in ipairs(watch) do local item=v.item;local key=tostring(item);local expected=fetch('marketWatch',key);local root,db,profile=ns.root,ns.db,ns.profile
            local function current()return not R.inCombat() and rawequal(root,ns.root) and rawequal(db,ns.db) and profile==ns.profile and D.equal(expected,fetch('marketWatch',key))end
            rows[#rows+1]=row(key,v.latest and (tostring(v.latest)..' / '..v.target..(not number(v.age,0,7) and ' / '..T('Stale or unknown age') or (v.met and ' *' or ''))) or T('Unavailable'),function()
                if not current()then return say(nil,'watch changed; reopen')end
                return show('Market target',{row(T('Item ID'),key),row(T('Target unit copper'),tostring(v.target)),row(T('Edit market target'),T('Open'),function()if not current()then return false end;return N.scenarioDesk('watchtarget',function()return N.command('marketwatch')end,{item,v.target})end),row(T('View market history'),T('Open'),function()return N.command('market local '..item,function()return N.command('marketwatch')end)end),row(T('Remove market target'),T('Preview'),function()
                    if not current()then return false end;local pending=true;return show('Confirm target removal',{row(T('Confirm removal'),T('Remove'),function()if not pending or not current()then return say(nil,'watch changed; reopen')end;pending=false;local ok,e=N.unwatchMarket(item,'CONFIRM');if not ok then return say(nil,e)end;return N.command('marketwatch')end),row(T('Cancel'),T('Back'),function()pending=false;return N.command('marketwatch')end)})end),row(T('Back'),T('Open'),function()return N.command('marketwatch')end)})end)
        end
        rows[#rows+1]=row(T('Market monitor'),T('Open'),function()return N.command('monitor')end)
    elseif cmd=='dependencygraph' then local v,e=N.dependencyDirectory();if not v then return say(nil,e) end;for _,d in ipairs(v) do rows[#rows+1]=row(d.key..' / '..d.state,table.concat(d.requires,', ')..(#d.missing>0 and ' !' or ''),function() N.command('dependencygraph '..d.key) end) end
    elseif cmd=='visual' and a[2]=='layout' then return N.visualLayout(a[3])
    elseif cmd=='visual' and a[2]=='heatmap' then return N.visualHeatmap(a[3],tonumber(a[4]))
    elseif cmd=='visual' and a[2]=='animation' then return N.visualAnimation(a[3],tonumber(a[4]))
    elseif cmd=='favorite' then if a[3]~='on' and a[3]~='off' then return say(nil,'favorite SETTING on/off') end;return say(N.favorite(a[2],a[3]=='on'))
    elseif cmd=='favorites' then for _,v in ipairs(N.favorites()) do rows[#rows+1]=row(v.key,v.value==nil and T('Unavailable') or tostring(v.value)) end
    elseif cmd=='repair' and a[2]=='draft' then return say(N.repairDraft(a[3],a[4]))
    elseif cmd=='repair' then for _,v in ipairs(N.repairPreview()) do rows[#rows+1]=row(v.key,tostring(v.proposed)) end
    elseif cmd=='encounter' then local v,e=N.encounterSummary(tonumber(a[2]));if not v then return say(nil,e) end;for _,d in ipairs(v) do rows[#rows+1]=row(d.key,tostring(d.value)) end
    elseif cmd=='collect' then local v,e=N.collectDiagnostics(tonumber(a[2]));if not v then return say(nil,e) end;rows={row(T('Notifications added'),tostring(v))}
    elseif cmd=='overview' then
        rows={row(T('Saved layouts'),tostring(#keys('layouts')),function() N.command('layout list') end),row(T('Settings drafts'),tostring(#keys('drafts')),function() N.command('drafts') end),row(T('Route scenarios'),tostring(#keys('routes')),function() N.command('routes') end),row(T('Training objectives'),tostring(#keys('goals')),function() N.command('goals') end),row(T('Configuration conflicts'),tostring(#N.conflicts()),function() N.command('conflicts') end),row(T('Performance dashboard'),T('Open'),function() N.command('performance 50') end),row(T('Recovery browser'),T('Open'),function() N.command('recovery') end),row(T('Compatibility dashboard'),T('Open'),function() N.command('compatibility') end)}
    elseif cmd=='budgetmonitor' then
        local q=ns.nexusDiagnostics
        if a[2]=='start' then return say(q.startBudget(tonumber(a[3]),tonumber(a[4]),a[5])) end
        if a[2]=='stop' then return say(q.stopBudget()) end
        local v=q.budgetStatus();rows={row(T('Runtime budget monitor'),tostring(v.active)),row(T('Remaining seconds'),string.format('%.0f',v.seconds)),row(T('Measured ms/s'),v.rate and string.format('%.2f',v.rate) or T('Unavailable')),row(T('Alerts'),tostring(v.alerts)),row(T('Start 20 ms/s, 30 minutes'),T('Confirm'),function() return N.command('budgetmonitor start 20 30 CONFIRM') end),row(T('Stop monitor'),T('Open'),function()return N.command('budgetmonitor stop')end)}
    elseif cmd=='workspace' and a[2]=='auto' then
        local q=ns.nexusDiagnostics
        if a[3]=='start' then return say(q.startWorkspace(a[4],a[5])) end
        if a[3]=='stop' then return say(q.stopWorkspace()) end
        local v=q.workspaceStatus();rows={row(T('Automatic workspace selection'),tostring(v.active)),row(T('Supported event subscriptions'),tostring(v.events)),row(T('Layout switches'),tostring(v.switches)),row(T('Enable session switching'),T('Confirm'),function()return N.command('workspace auto start CONFIRM')end),row(T('Automatic restorations'),tostring(v.restores)),row(T('Enable switching and restoration'),T('Confirm'),function()return N.command('workspace auto start CONFIRM restore')end),row(T('Stop switching'),T('Open'),function()return N.command('workspace auto stop')end)}
    elseif cmd=='workspace' and a[2]=='bind'  then return say(N.bindWorkspace(a[3],a[4],a[5]))
    elseif cmd=='workspace' and a[2]=='activate' then return say(N.activateWorkspace(a[3],a[4]))
    elseif cmd=='workspace' then rows[#rows+1]=row(T('Automatic workspace selection'),T('Open'),function()return N.command('workspace auto')end);for _,v in ipairs(N.workspaceList()) do rows[#rows+1]=row(v.context,v.layout..(v.available and '' or ' / '..T('Unavailable'))) end
    elseif cmd=='optimizedinvestment' then
        local mode=a[8] or 'materials';if mode~='materials' and mode~='carried' and mode~='bank' then return say(nil,'invalid cost basis') end
        local v,e=N.optimizedInvestment(tonumber(a[2]),tonumber(a[3]),tonumber(a[4]),tonumber(a[5]),tonumber(a[6]),tonumber(a[7]),mode~='materials',mode=='bank' and 1 or nil);if not v then return say(nil,e) end
        rows={row(T('Cost basis'),T(v.costBasis)),row(T('Material or purchase cost'),tostring(v.materialCost)),row(T('Net proceeds'),tostring(v.net)),row(T(mode=='materials' and 'Profit (copper)' or 'Incremental cash surplus'),tostring(v.profit)),row(T('Combinations evaluated'),tostring(v.optimization.combinations))}
        if mode~='materials' then rows[#rows+1]=row(T('Owned inventory value excluded'),T('Not economic profit')) end
        for _,pick in ipairs(v.optimization.selections) do rows[#rows+1]=row(tostring(pick.item),pick.key) end
    elseif cmd=='investment' then local v,e=N.investment(tonumber(a[2]),tonumber(a[3]),tonumber(a[4]),tonumber(a[5]),tonumber(a[6]),tonumber(a[7]));if not v then return say(nil,e) end;if not v.complete then rows={row(T('Missing prices'),tostring(v.missingPrices)),row(T('Costs exceeding limit'),tostring(v.costOverflow)),row(T('Known cost (copper)'),tostring(v.knownCost))} else rows={row(T('Profit (copper)'),string.format('%.0f',v.profit)),row(T('Profit per day'),string.format('%.0f',v.perDay)),row(T('Return on investment'),v.returnPercent and string.format('%.1f%%',v.returnPercent) or T('Unavailable')),row(T('Break-even batches'),v.breakEvenBatches and tostring(v.breakEvenBatches) or T('Unavailable'))} end
    elseif cmd=='routeobserve' then
        local q=ns.nexusProgress
        if a[2]=='start' then return say(q.routeStart(N,a[3],tonumber(a[4]))) end
        if a[2]=='cancel' then return say(q.routeCancel()) end
        if a[2]=='checkpoint' then return say(q.routeCheckpoint()) end
        if a[2]=='preview' then
            local v,e=q.routePreview(N);if not v then return say(nil,e) end
            return show('Route observation preview',{row(v.key..' / '..v.index,T('Segment')),row(T('Elapsed seconds'),string.format('%.1f',v.seconds)),row(T('Observed XP'),tostring(v.xp)),row(T('XP per hour'),string.format('%.0f',v.xpPerHour)),row(T('Level range'),v.startLevel..' - '..v.endLevel),row(T('Endpoint map'),tostring(v.map)),row(T('Save observation'),T('Confirm'),function() local ok,e=q.routeCommit(N,v.token,'CONFIRM');if not ok then return say(nil,e) end;return N.command('route forecast '..v.key) end),row(T('Cancel measurement'),T('Open'),function() return say(q.routeCancel()) end)})
        end
        return show('Route observation',{row(T('Start a segment'),T('Open'),function()return N.scenarioDesk('routeobserve')end),row(T('Preview measurement'),T('Open'),function() return N.command('routeobserve preview') end),row(T('Cancel measurement'),T('Open'),function() return say(q.routeCancel()) end),row(T('Record XP checkpoint'),T('Open'),function() return say(q.routeCheckpoint()) end),row(T('Multiple levels require observed intervening XP caps; endpoint is not the traveled path'),'')})
    elseif cmd=='routepoint' and a[2]=='here' then return say(N.routePointHere(a[3],tonumber(a[4]),tonumber(a[5]),tonumber(a[6]),a[7]))
    elseif cmd=='routepoint' then return say(N.routePoint(a[2],tonumber(a[3]),tonumber(a[4]),tonumber(a[5]),tonumber(a[6]),tonumber(a[7]),tonumber(a[8])))
    elseif cmd=='heatmap' then local v,e=N.routeHeatmap(a[2],tonumber(a[3]));if not v then return say(nil,e) end;for _,b in ipairs(v.cells) do rows[#rows+1]=row(string.format('%d-%d / %d-%d',b.x*10,b.x*10+10,b.y*10,b.y*10+10),string.format('%.0f XP/h (%d)',b.xpPerHour,b.samples)) end;if v.legacy+v.stale>0 then rows[#rows+1]=row(T('Historical observations'),string.format('%d legacy / %d stale; not current route estimates',v.legacy,v.stale)) end
    elseif cmd=='dashboard' and a[2]=='save' then local w={};for i=5,#a do w[#w+1]=a[i] end;return say(N.saveDashboard(a[3],w,a[4]))
    elseif cmd=='dashboard' and a[2]=='show' then local v,e=N.dashboard(a[3]);if not v then return say(nil,e) end;for _,d in ipairs(v) do rows[#rows+1]=row(T(d.label),d.value or T('Unavailable')) end
    elseif cmd=='dashboards' then return dashboardList()
    elseif cmd=='animation' and a[2]=='save' then local f={};if #a<7 or (#a-3)%2~=0 then return say(nil,'animation save NAME TIME ALPHA ...') end;for i=4,#a,2 do f[#f+1]={at=tonumber(a[i]),alpha=tonumber(a[i+1])} end;return say(N.saveAnimation(a[3],f))
    elseif cmd=='animation' and a[2]=='sample' then local v,e=N.animationSample(a[3],tonumber(a[4]));if not v then return say(nil,e) end;rows={row(T('Opacity'),string.format('%.2f',v.alpha)),row(T('Reduce motion'),tostring(v.still))}
    elseif cmd=='components' then return componentLibrary(a[2])
    elseif cmd=='component' and a[2]=='capture' then return say(N.captureComponent(a[3],a[4],a[5]))
    elseif cmd=='component' and a[2]=='insert' then return say(N.insertComponent(a[3],a[4],a[5],tonumber(a[6]),tonumber(a[7]),a[8]))
    elseif cmd=='component' and a[2]=='remove' then return say(N.removePanel(a[3],a[4],a[5]))
    elseif cmd=='theme' and a[2]=='compare' then local v,e=N.compareThemes(a[3],a[4]);if not v then return say(nil,e) end;for _,c in ipairs(v.colors) do rows[#rows+1]=row(c.key,string.format('%.3f',c.distance)) end;rows[#rows+1]=row(T('Explicit text contrast'),v.firstContrast and string.format('%.2f',v.firstContrast.ratio) or T('Unavailable'));rows[#rows+1]=row(T('Explicit text contrast'),v.secondContrast and string.format('%.2f',v.secondContrast.ratio) or T('Unavailable'))
    elseif cmd=='route' and a[2]=='forecast' then
        local v,e=N.routeForecast(a[3]);if not v then return say(nil,e) end
        rows={row(T('Authored XP/hour'),string.format('%.0f',v.authoredXPPerHour)),row(T('Forecast XP/hour'),string.format('%.0f',v.xpPerHour)),row(T('Forecast seconds'),string.format('%.1f',v.seconds)),row(T('Observed / estimated segments'),v.observedSegments..' / '..v.estimatedSegments),row(T('Matched / legacy / stale samples'),v.matched..' / '..v.legacy..' / '..v.stale)}
        for i,d in ipairs(v.segments) do rows[#rows+1]=row(i..'. '..d.label,string.format('%.1fs / %.0f XP / %d samples',d.seconds,d.xp,d.samples)) end
        local routeKey=a[3];rows[#rows+1]=row(T('Back to saved routes'),T('Open'),function()return N.command('routes')end);rows[#rows+1]=row(T('Session budget in minutes'),T('Open'),function()return N.scenarioDesk('observedsessions',function()return N.command('route forecast '..routeKey)end,{routeKey,30})end)
    elseif cmd=='route' and a[2]=='observedsessions' then
        local v,e=N.observedSessions(a[3],tonumber(a[4]));if not v then return say(nil,e) end
        for i,b in ipairs(v) do rows[#rows+1]=row(T('Session')..' '..i,string.format('%.1f min / %.0f XP / %d estimated',b.seconds/60,b.xp,b.estimated));for _,label in ipairs(b.labels) do rows[#rows+1]=row(label,'') end end
    elseif cmd=='route' and a[2]=='diagnose' then local v,e=N.routeDiagnostics(a[3]);if not v then return say(nil,e) end;for _,d in ipairs(v) do rows[#rows+1]=row(d.index..'. '..d.label,string.format('%.0f XP/h | %.0f%% travel',d.xpPerHour,d.travelShare*100)..(d.belowAverage and ' *' or '')) end
    elseif cmd=='notice' and a[2]=='add' then return say(N.addNotice(a[3],arg:match('^%s*%S+%s+%S+%s+%S+%s+%S+%s+(.+)$'),tonumber(a[4])))
    elseif cmd=='notice' and a[2]=='delete' then return say(N.deleteNotice(a[3],a[4]))
    elseif cmd=='notice' and (a[2]=='read' or a[2]=='unread') then return say(N.markNotice(a[3],a[2]=='read'))
    elseif cmd=='inbox' then
        local query=arg;local function back()return N.command(query)end
        if not a[3] and (not a[2] or a[2]=='unread') then
        rows[#rows+1]=row(T('Create a notice'),T('Open'),function()return N.scenarioDesk('noticecreate',back)end)
        rows[#rows+1]=row(T(a[2]=='unread' and 'Show all notices' or 'Show unread notices'),T('Open'),function()return N.command(a[2]=='unread' and 'inbox' or 'inbox unread')end) end
        for _,v in ipairs(N.noticeList(table.concat(a,' ',a[2]=='unread' and 3 or 2),a[2]=='unread')) do local k=v.key;local expected=fetch('notices',k);local root,db,profile=ns.root,ns.db,ns.profile
            local function current()return not R.inCombat() and rawequal(root,ns.root) and rawequal(db,ns.db) and profile==ns.profile and D.equal(expected,fetch('notices',k))end
            rows[#rows+1]=row(v.text,tostring(v.priority)..' / '..T(v.read and 'Read' or 'Unread'),function()
                if not current()then return say(nil,'notice changed; reopen')end
                return show('Notice details',{row(k,v.text),row(T(v.read and 'Mark unread' or 'Mark read'),T('Apply'),function()if not current()then return false end;local ok,e=N.markNotice(k,not v.read);if not ok then return say(nil,e)end;return back()end),row(T('Delete notice'),T('Preview'),function()if not current()then return false end;local pending=true;return show('Confirm notice removal',{row(v.text,T('Remove')),row(T('Confirm removal'),T('Remove'),function()if not pending or not current()then return say(nil,'notice changed; reopen')end;pending=false;local ok,e=N.deleteNotice(k,'CONFIRM');if not ok then return say(nil,e)end;return back()end),row(T('Cancel'),T('Back'),function()pending=false;return back()end)})end),row(T('Back'),T('Open'),back)})end)
        end
    elseif cmd=='tutorial' then
        for _,v in ipairs({{'Save a layout','scenario layoutsave'},{'Capture a component','components'},{'Record a journey','traveldesk'},{'Stop journey recording','traveldesk'},{'Inspect recovery first','recovery'},{'Search commands','palette'},{'Create a notice','scenario noticecreate'}})do local dest=v[2];rows[#rows+1]=row(T(v[1]),T('Open'),function()return N.command(dest)end)end
    elseif cmd=='tree' then local v,e=N.layoutTree(a[2]);if not v then return say(nil,e) end;for _,p in ipairs(v) do rows[#rows+1]=row(p.id..' / '..p.kind,string.format('%.2f %.2f %.2f %.2f',p.x,p.y,p.w,p.h)) end
    elseif cmd=='panel' then return say(N.editPanel(a[2],a[3],tonumber(a[4]),tonumber(a[5]),tonumber(a[6]),tonumber(a[7])))
    elseif cmd=='history' then local v=N.draftHistoryCount(a[2]);rows={row(T('Undo'),tostring(v.undo)),row(T('Redo'),tostring(v.redo))}
    elseif cmd=='undo' or cmd=='redo' then return say(N.draftHistory(a[2],cmd,a[3]))
    elseif cmd=='theme' and a[2]=='capture' then return say(N.captureTheme(a[3],a[4]))
    elseif cmd=='theme' and a[2]=='restore' then return say(N.restoreTheme(a[3],a[4],a[5]))
    elseif cmd=='themes' then return UI.themes(N,say,a[2])
    elseif cmd=='recovery' then return UI.recovery(a,N,say)
    elseif cmd=='inventory' then
        local age=a[4] and tonumber(a[4]);local bankAge=a[5] and tonumber(a[5])
        if (a[4] and not age) or (a[5] and not bankAge) or a[6] then return say(nil,'invalid price or bank age') end
        local v,e=N.inventorySupply(tonumber(a[2]),tonumber(a[3]),age,bankAge);if not v then return say(nil,e) end
        for _,m in ipairs(v.materials) do rows[#rows+1]=row(tostring(m.item)..' x '..m.qty,m.shortfall and tostring(m.shortfall)..' missing'..(m.purchaseSource and (' / '..T(m.purchaseSource)) or '') or T('Unavailable')) end
        for _,m in ipairs(v.intermediate or {}) do rows[#rows+1]=row(T('Available intermediate')..' '..m.item,m.used and tostring(m.used)..' / '..m.required or T('Unavailable')) end
        for _,m in ipairs(v.withdrawals or {}) do rows[#rows+1]=row(T('Withdraw from personal bank')..' '..m.item,tostring(m.qty)) end
        if bankAge~=nil then rows[#rows+1]=row(T('Bank snapshot age in days'),v.bankAge and string.format('%.2f',v.bankAge) or T('Unknown or stale'));rows[#rows+1]=row(T('Verify stock and move manually'),T('Cached stock, not live availability')) end
        for _,m in ipairs(v.steps) do rows[#rows+1]=row(T('Craft item')..' '..m.item,tostring(m.batches)..' batches / '..m.produced..' produced / '..m.surplus..' surplus') end
        rows[#rows+1]=row(T('Known purchase cost'),tostring(v.knownPurchaseCost));rows[#rows+1]=row(T('Complete estimate'),tostring(v.purchaseComplete))
        for _,m in ipairs(v.materials) do local material=m.item;rows[#rows+1]=row(T('Market history')..': '..material,T('Open'),function()return N.command('market local '..material..' '..a[2]..' '..a[3],reportBack)end) end
        local owner,profile=ns.root,ns.db
        for _,m in ipairs(v.materials)do if m.shortfall and m.shortfall>0 then local material,missing=m.item,m.shortfall;rows[#rows+1]=row(T('Compare sourcing')..': '..material,T('Open'),function()if R.inCombat() or not rawequal(owner,ns.root) or not rawequal(profile,ns.db) then return say(nil,'profile changed; reopen')end;return N.sourcingDesk(missing,function()return N.command(table.concat(a,' '),reportBack)end,material)end)end end
        rows[#rows+1]=row(T('Back to supply planner'),T('Open'),function()return N.supplyDesk(tonumber(a[2]),tonumber(a[3]),reportBack)end)
    elseif cmd=='compatibility' then for _,v in ipairs(N.compatibility()) do rows[#rows+1]=row(v.name,T(v.state)) end
    elseif cmd=='feature' then local v,e=N.featureReport(a[2]);if not v then return say(nil,e) end;for _,k in ipairs({'state','starts','startMS','calls','ms','errors'}) do if v[k]~=nil and v[k]~=false then rows[#rows+1]=row(k,tostring(v[k])) end end
    elseif cmd=='layout' and a[2]=='save' then return say(N.saveLayout(a[3],S.workbench.load()))
    elseif cmd=='layout' and a[2]=='apply' then return say(N.applyLayout(a[3],a[4]))
    elseif cmd=='layout' and a[2]=='compare' then local v,e=N.layoutDiff(a[3],a[4]);if not v then return say(nil,e) end;for _,d in ipairs(v) do rows[#rows+1]=row(d.id,T(d.change)) end
    elseif cmd=='layout' and a[2]=='check' then local v=N.layoutCheck(S.workbench.load(),tonumber(a[3]) or 1920,tonumber(a[4]) or 1080); if not v then return say(nil,'invalid canvas') end; for _,p in ipairs(v.pixels) do rows[#rows+1]=row(p.id,string.format('%.0f x %.0f',p.w,p.h)) end; for _,p in ipairs(v.overlaps) do rows[#rows+1]=row(p.first..' / '..p.second,T('Overlap')) end; for _,p in ipairs(v.small) do rows[#rows+1]=row(p,T('Small panel')) end
    elseif cmd=='layout' then return UI.layouts(N,say)
    elseif cmd=='conflicts' and a[2]=='preview' then
        local v,e=N.conflictPreview(a[3]);if not v then return say(nil,e) end
        for _,r in ipairs(v.rows) do rows[#rows+1]=row(r.feature,r.addon..' / disable in draft') end
        rows[#rows+1]=row(T('Create independent draft'),T('Confirm'),function() local ok,err=N.conflictCommit(v.token,'CONFIRM');if not ok then return say(nil,err) end;return N.command('drafts') end)
        rows[#rows+1]=row(T('Cancel'),T('Back'),function() N.conflictCancel();return N.command('conflicts') end)
        return show('Conflict resolution preview',rows)
    elseif cmd=='conflicts' then for _,v in ipairs(N.conflicts()) do rows[#rows+1]=row(v.feature,v.addon) end;rows[#rows+1]=row(T('Create resolution draft'),T('Open'),function()return N.scenarioDesk('conflictpreview')end)
    elseif cmd=='profiles' then local v=N.profileDiff(a[2],a[3]); if not v then return say(nil,'unknown profiles') end; for _,d in ipairs(v) do rows[#rows+1]=row(d.key,tostring(d.from)..' -> '..tostring(d.to)) end
    elseif cmd=='routes' then
        N.cancelRouteEdit()
        local function editor(key,creating)
            local original=fetch('routes',key);local draft=creating and {{label=key,seconds=60,travel=0,xp=0}} or D.copy(original)
            if not draft or not N.routeScore(draft) then return say(nil,'invalid route') end
            local root,db,profile=ns.root,ns.db,ns.profile
            local function current() return rawequal(root,ns.root) and rawequal(db,ns.db) and profile==ns.profile and D.equal(original,fetch('routes',key)) end
            local draw
            local function review(remove)
                if not current() then return say(nil,'route changed; reopen') end
                local v,e=N.previewRouteEdit(key,draft,remove,creating);if not v then return say(nil,e) end
                local r={row(key,remove and T('Remove route') or T('Save route'))}
                if v.previous then r[#r+1]=row(T('Previous seconds'),tostring(v.previous.seconds)) end
                if v.score then r[#r+1]=row(T('Proposed seconds'),tostring(v.score.seconds));r[#r+1]=row(T('Proposed XP/hour'),string.format('%.0f',v.score.xpPerHour)) end
                r[#r+1]=row(T('Confirm route changes'),T('Save'),function()local ok,err=N.commitRouteEdit(v.token,'CONFIRM');if not ok then return say(nil,err) end;return N.command('routes') end)
                r[#r+1]=row(T('Cancel'),T('Back'),function()N.cancelRouteEdit();return draw()end);return show('Route edit preview',r)
            end
            draw=function()
                local r={row(key,T('Route draft'))}
                for index,seg in ipairs(draft) do local j=index
                    r[#r+1]=row(j..'. '..seg.label,string.format('%.0fs / %.0f XP',seg.seconds,seg.xp),function()
                        local function change(field,label,lo,hi) return UI.routeValue(label,seg[field],lo,hi,function(value)if not current() then return say(nil,'route changed; reopen') end;seg[field]=value;return draw()end,say) end
                        local fields={row(T('Segment name'),seg.label,function()return change('label','Segment name')end),row(T('Duration seconds'),tostring(seg.seconds),function()return change('seconds','Duration seconds',math.max(1,seg.travel),86400)end),row(T('Travel seconds'),tostring(seg.travel),function()return change('travel','Travel seconds',0,seg.seconds)end),row(T('Estimated XP'),tostring(seg.xp),function()return change('xp','Estimated XP',0,1e9)end)}
                        if #draft>1 then fields[#fields+1]=row(T('Remove segment'),T('Draft only'),function()table.remove(draft,j);return draw()end) end
                        if j>1 then fields[#fields+1]=row(T('Move segment earlier'),T('Draft only'),function()draft[j-1],draft[j]=draft[j],draft[j-1];return draw()end) end
                        fields[#fields+1]=row(T('Back'),T('Open'),draw);return show('Route segment',fields)
                    end)
                end
                if #draft<64 then r[#r+1]=row(T('Add route segment'),T('Draft only'),function()draft[#draft+1]={label='Segment '..(#draft+1),seconds=60,travel=0,xp=0};return draw()end) end
                r[#r+1]=row(T('Review route changes'),T('Preview'),function()return review(false)end)
                if not creating then r[#r+1]=row(T('Remove route'),T('Preview'),function()return review(true)end) end
                r[#r+1]=row(T('Cancel'),T('Back'),function()return N.command('routes')end);return show('Route editor',r)
            end
            return draw()
        end
        if a[2] then return editor(a[2],false) end
        rows[#rows+1]=row(T('Create route'),T('Open'),function()return UI.objectiveName('Route name','',function(key)if fetch('routes',key) then return say(nil,'route already exists')end;return editor(key,true)end,say)end)
        for _,k in ipairs(keys('routes')) do local key=k;rows[#rows+1]=row(key,T('Edit route'),function()return editor(key,false)end);rows[#rows+1]=row(T('Forecast')..': '..key,T('Open'),function()return N.command('route forecast '..key)end);rows[#rows+1]=row(T('Capture route position')..': '..key,T('Open'),function()return N.scenarioDesk('capturepoint',function()return N.command('routes')end,{key})end) end
    elseif cmd=='route' and a[2]=='save' then return say(N.saveRoute(a[3],{{label=a[3],seconds=tonumber(a[4]),travel=tonumber(a[5]),xp=tonumber(a[6])}}))
    elseif cmd=='route' and a[2]=='append' then return say(N.appendRoute(a[3],{label=a[4],seconds=tonumber(a[5]),travel=tonumber(a[6]),xp=tonumber(a[7])}))
    elseif cmd=='route' and a[2]=='sessions' then local v,e=N.sessionPlan(a[3],tonumber(a[4])); if not v then return say(nil,e) end; for i,b in ipairs(v) do rows[#rows+1]=row(table.concat(b.labels,', '),string.format('%.1f min',b.seconds/60)) end
    elseif cmd=='route' and a[2]=='observed' then local v,e=N.observedRoute(a[3]);if not v then return say(nil,e) end;rows={row(T('Matched segments'),tostring(v.matched)),row(T('Original seconds'),string.format('%.1f',v.original.seconds)),row(T('Estimated seconds'),string.format('%.1f',v.estimate.seconds)),row(T('Estimated XP/h'),string.format('%.0f',v.estimate.xpPerHour))}
    elseif cmd=='route' and a[2]=='compare' then local v,e=N.compareRoutes(a[3],a[4]); if not v then return say(nil,e) end; rows={row(a[3],string.format('%.0f XP/h',v.first.xpPerHour)),row(a[4],string.format('%.0f XP/h',v.second.xpPerHour)),row(T('Difference'),string.format('%+.0f XP/h',v.deltaXPPerHour))}
    elseif cmd=='recipe' then local inputs={}; if #a<5 or (#a-3)%2~=0 then return say(nil,'recipe ITEM OUTPUT INGREDIENT QTY ...') end; for i=4,#a,2 do inputs[#inputs+1]={item=tonumber(a[i]),qty=tonumber(a[i+1])} end; return say(N.saveRecipe(tonumber(a[2]),tonumber(a[3]),inputs))
    elseif cmd=='price' then return say(N.savePrice(tonumber(a[2]),tonumber(a[3])))
    elseif cmd=='supply' then local v,e=N.savedSupply(tonumber(a[2]),tonumber(a[3])); if not v then return say(nil,e) end; for _,m in ipairs(v.materials) do rows[#rows+1]=row(tostring(m.item)..' x '..m.qty,m.lineCost and tostring(m.lineCost) or T(m.unitCost and 'Cost exceeds limit' or 'Unknown price')) end; rows[#rows+1]=row(T('Known cost (copper)'),tostring(v.knownCost)); rows[#rows+1]=row(T('Missing prices'),tostring(v.missingPrices)); rows[#rows+1]=row(T('Costs exceeding limit'),tostring(v.costOverflow)); for _,m in ipairs(v.steps) do rows[#rows+1]=row(T('Craft item')..' '..m.item,tostring(m.batches)..' batches / '..m.produced..' produced / '..m.surplus..' surplus') end
        for _,m in ipairs(v.materials) do local material=m.item;rows[#rows+1]=row(T('Market history')..': '..material,T('Open'),function()return N.command('market local '..material..' '..a[2]..' '..a[3],reportBack)end) end
        rows[#rows+1]=row(T('Back to supply planner'),T('Open'),function()return N.supplyDesk(tonumber(a[2]),tonumber(a[3]),reportBack)end)
    elseif cmd=='goal' then return say(N.trainingGoal(a[2],arg:match('^%s*%S+%s+%S+%s+%S+%s+(.+)$'),tonumber(a[3])))
    elseif cmd=='goals' then for _,k in ipairs(N.trainingGoals()) do local g=N.goal(k); if plain(g) and H.str(g.label,120) and R.number(g.target) then local key=k;local b=g.binding;rows[#rows+1]=row(g.label,plain(b) and T('Bound encounter goal') or tostring(g.target),function()if plain(b)then return N.command('goalstatus '..key)end;return N.command('reviewgoal '..key)end);rows[#rows+1]=row(T('Record training progress')..': '..key,T('Open'),function()return N.scenarioDesk('goalprogress',function()return N.command('goals')end,{key})end);rows[#rows+1]=row(T('Edit training goal')..': '..key,T('Open'),function()return N.scenarioDesk('goaledit',function()return N.command('goals')end,{key,g.target,g.label})end) end end
        rows[#rows+1]=row(T('Create training goal'),T('Open'),function()return N.scenarioDesk('goalcreate',function()return N.command('goals')end)end)
    elseif cmd=='storage' and a[2]=='sample' then return say(N.storageSnapshot(a[3]))
    elseif cmd=='storage' and a[2]=='trend' then local v,e=N.storageTrend(a[3],a[4],tonumber(a[5])); if not v then return say(nil,e) end; rows={row(T('Managed text bytes/day'),string.format('%.0f',v.bytesPerDay)),row(T('Projected managed text bytes'),string.format('%.0f',v.projectedBytes))}
    elseif cmd=='merge' then local chosen={}; for i=6,#a do chosen[#chosen+1]=a[i] end; if #chosen==0 then return say(nil,'select settings') end; return say(N.mergeProfile(a[2],a[3],a[4],chosen,a[5]))
    elseif cmd=='craft' then local v,e=N.craftScenario(tonumber(a[2]),tonumber(a[3]),tonumber(a[4]),tonumber(a[5])); if not v then return say(nil,e) end; rows={row(T('Profit (copper)'),tostring(v.profit)),row(T('Break-even (copper/unit)'),tostring(v.breakEven)),row(T('Net (copper)'),tostring(v.net))}
    elseif cmd=='encounters' then local v,e=N.encounterCompare(tonumber(a[2]),tonumber(a[3])); if not v then return say(nil,e) end; for _,r in ipairs(v) do rows[#rows+1]=row(r.metric,string.format('%.2f -> %.2f (%+.2f)',r.first,r.second,r.delta)) end
    elseif cmd=='performance' then local v,e=N.performance(tonumber(a[2]) or 50); if not v then return say(nil,e) end; for i=1,math.min(#v,100) do local r=v[i]; rows[#rows+1]=row(r.key,string.format('%.2f ms / %d%s',r.ms,r.calls,r.over and ' !' or '')) end
    elseif cmd=='dependencies' then local v,e=N.dependencyPlan(a[2]); if not v then return say(nil,e) end; for i,k in ipairs(v) do rows[#rows+1]=row(tostring(i),k) end
    elseif cmd=='contrast' then local v,e=N.contrast({tonumber(a[2]),tonumber(a[3]),tonumber(a[4])},{tonumber(a[5]),tonumber(a[6]),tonumber(a[7])}); if not v then return say(nil,e) end; rows={row(T('Contrast ratio'),string.format('%.2f:1',v.ratio)),row(T('Normal text'),tostring(v.normalText)),row(T('Large text'),tostring(v.largeText))}
    elseif cmd=='marketdesk' then return show('Manual market observations',{row(T('Record manual market price'),T('Open'),function()return N.scenarioDesk('manualprice',function()return N.command('marketdesk')end)end),row(T('Review manual market history'),T('Open'),function()return N.scenarioDesk('marketreview',function()return N.command('marketdesk')end)end),row(T('Manual prices are separate from cached auction prices'),'')})
    elseif cmd=='traveldesk' then
        local root,db,profile=ns.root,ns.db,ns.profile;local active=N.travelStatus();local expectedTrip=trip
        local function current()return not R.inCombat() and rawequal(root,ns.root) and rawequal(db,ns.db) and profile==ns.profile and rawequal(expectedTrip,trip)end
        local r={row(T('Active travel stopwatch'),active and (active.key..' / '..string.format('%.1f s',active.seconds)) or T(trip and 'Unavailable; cancel stopwatch' or 'Inactive'))}
        if trip then
            for _,a in ipairs({{'Save elapsed travel time',N.travelStop},{'Cancel stopwatch',N.travelCancel}})do local label,run=a[1],a[2];r[#r+1]=row(T(label),T('Preview'),function()if not current()then return false end;local pending=true;return show(label,{row(T('Confirm action'),T('Apply'),function()if not pending or not current()then return false end;pending=false;local ok,e=run();if not ok then return say(nil,e)end;return N.command('traveldesk')end),row(T('Cancel'),T('Back'),function()pending=false;return N.command('traveldesk')end)})end)end
        else r[#r+1]=row(T('Start travel stopwatch'),T('Open'),function()return N.scenarioDesk('travelstart',function()return N.command('traveldesk')end)end)end
        r[#r+1]=row(T('Refresh'),T('Open'),function()return N.command('traveldesk')end)
        r[#r+1]=row(T('Record travel duration'),T('Open'),function()return N.scenarioDesk('traveladd',function()return N.command('traveldesk')end)end)
        r[#r+1]=row(T('Review travel observations'),T('Open'),function()return N.scenarioDesk('travelreview',function()return N.command('traveldesk')end)end)
        return show('Travel observations',r)
    elseif cmd=='travel' and a[2]=='start' then return say(N.travelStart(a[3]))
    elseif cmd=='travel' and a[2]=='stop' then return say(N.travelStop())
    elseif cmd=='travel' and a[2]=='cancel' then return say(N.travelCancel())
    elseif cmd=='travel' and a[2]=='status' then local v,e=N.travelStatus();if not v then return say(nil,e) end;rows={row(v.key,string.format('%.1f s',v.seconds))}
    elseif cmd=='travel' and a[2]=='add' then return say(N.travelSample(a[3],tonumber(a[4])))
    elseif cmd=='travel' and a[2]=='review' then local v,e=N.travelEstimate(a[3]);if not v then return say(nil,e) end;rows={row(T('Samples'),tostring(v.samples)),row(T('Median seconds'),string.format('%.1f',v.median)),row(T('Mean seconds'),string.format('%.1f',v.mean)),row(T('Range seconds'),v.min..' - '..v.max)}
    elseif cmd=='market' and a[2]=='import' then
        if a[6] or ((a[4] or a[5]) and (not H.id(tonumber(a[4])) or not H.id(tonumber(a[5])) or tonumber(a[5])>10000000)) then return say(nil,'invalid planner context') end
        local suffix=a[4] and (' '..tonumber(a[4])..' '..tonumber(a[5])) or ''
        local v,e=N.previewMarketPrice(tonumber(a[3]));if not v then return say(nil,e) end
        return show('Import cached auction price',{row(T('Auction house'),v.house),row(T('Previous planner price'),v.previous and tostring(v.previous) or T('Unavailable')),row(T('Proposed planner price'),tostring(v.price)),row(T('Recorded day'),tostring(v.day)),row(T('Confirm price import'),T('Save'),function()local ok,err=N.importMarketPrice(v.token,'CONFIRM');if not ok then return say(nil,err) end;return N.command('market local '..v.item..suffix,reportBack)end),row(T('Cancel'),T('Back'),function()N.cancelMarketPrice();return N.command('market local '..v.item..suffix,reportBack)end)})
    elseif cmd=='market' and a[2]=='local' then
        if a[6] or ((a[4] or a[5]) and (not H.id(tonumber(a[4])) or not H.id(tonumber(a[5])) or tonumber(a[5])>10000000)) then return say(nil,'invalid planner context') end
        local v,e=N.houseMarket(tonumber(a[3]));if not v then if not H.id(tonumber(a[3])) then return say(nil,e) end;local unavailable={row(T('Unavailable'),e or T('No cached price')),row(T('Back to supply planner'),T('Open'),function()return N.supplyDesk(tonumber(a[4] or a[3]),tonumber(a[5]) or 1,reportBack)end)};if reportBack and not a[4] then unavailable[#unavailable+1]=row(T('Back to previous workspace'),T('Open'),reportBack)end;return show('Local auction history',unavailable) end;rows={row(T('Auction house'),v.house:gsub('|',' / ')),row(T('Latest copper'),tostring(v.latest)),row(T('Recorded day'),tostring(v.day)),row(T('Data age in days'),v.age and tostring(v.age) or T('Unavailable')),row(T('Data quality (heuristic)'),v.confidence and string.format('%.1f%%',v.confidence*100) or T('Unavailable'))};for _,d in ipairs(v.history) do rows[#rows+1]=row(tostring(d.day),tostring(d.price)) end;if number(v.age,0,1) then local item=tonumber(a[3]);rows[#rows+1]=row(T('Import price into crafting planner'),T('Preview'),function()return N.command('market import '..item..(a[4] and (' '..a[4]..' '..a[5]) or ''),reportBack)end) end
        if a[4] then rows[#rows+1]=row(T('Recalculate original supply chain'),T('Open'),function()return N.command('supply '..tonumber(a[4])..' '..tonumber(a[5]),reportBack)end) end
        rows[#rows+1]=row(T('Back to supply planner'),T('Open'),function()return N.supplyDesk(tonumber(a[4] or a[3]),tonumber(a[5]) or 1,reportBack)end)
        if reportBack and not a[4] then rows[#rows+1]=row(T('Back to previous workspace'),T('Open'),reportBack)end
    elseif cmd=='palette' then local query=table.concat(a,' ',2);local v,e=N.palette(query);if not v then return say(nil,e) end;local root,db,profile=ns.root,ns.db,ns.profile
        local function current()return not R.inCombat() and rawequal(root,ns.root) and rawequal(db,ns.db) and profile==ns.profile end
        for _,d in ipairs(v) do local path=d.path;rows[#rows+1]=row(T(d.label),'/fgui '..path,d.available and function() if current() then local fresh=N.palette(query);for _,entry in ipairs(fresh or {})do if entry.path==path and entry.available then return ns.commandRegistry.prepare(path)end end end end or nil) end
        rows[#rows+1]=row(T('Search commands'),T('Edit'),function()if not current()then return false end;return UI.noteText('Search commands',query,function(text)if not current()then return false end;return N.command('palette '..text)end,say)end)
        if query~='' then rows[#rows+1]=row(T('Clear search'),T('Open'),function()if current()then return N.command('palette')end end)end
    elseif cmd=='perfsample' then return say(N.performanceSample(a[2]))
    elseif cmd=='perftrend' then local v,e=N.performanceTrend(a[2],a[3]);if not v then return say(nil,e) end;rows={row(T('Elapsed seconds'),tostring(v.seconds)),row(T('Callback milliseconds'),string.format('%.2f',v.ms)),row(T('Callback calls'),tostring(v.calls)),row(T('Callback ms per second'),string.format('%.2f',v.msPerSecond))}
    elseif cmd=='market' and a[2]=='add' then return say(N.marketSample(tonumber(a[3]),tonumber(a[4])))
    elseif cmd=='market' and a[2]=='review' then local item=tonumber(a[3]);local v,e=N.marketHistory(item);if not v then local single=H.id(item) and B.checkedRecord('marketSamples',tostring(item));if array(single,32) and #single==1 and number(single[1],1,1e12) then return show('Manual market history',{row(T('Samples'),'1'),row(T('Latest copper'),tostring(single[1])),row(T('Volatility'),T('Unavailable; need two or more prices'))})end;return say(nil,e) end;rows={row(T('Samples'),tostring(v.samples)),row(T('Latest copper'),tostring(v.latest)),row(T('Mean copper'),string.format('%.1f',v.mean)),row(T('Volatility'),string.format('%.1f%%',v.volatility*100)),row(T('Change copper'),tostring(v.change))}
    elseif cmd=='annotate' then return say(N.annotateEncounter(tonumber(a[2]),a[3],arg:match('^%s*%S+%s+%S+%s+%S+%s+(.+)$')))
    elseif cmd=='annotations' then
        local encounter=tonumber(a[2]);local root,db,profile=ns.root,ns.db,ns.profile
        local function current()return not R.inCombat() and rawequal(root,ns.root) and rawequal(db,ns.db) and profile==ns.profile end
        for _,v in ipairs(N.annotations(encounter)) do local noteKey,noteText=v.key,v.text
            rows[#rows+1]=row(noteKey,noteText,function()
                if not current()then return false end;local expected=B.checkedRecord('annotations',noteKey);if not plain(expected) or expected.encounter~=encounter or expected.text~=noteText then return say(nil,'note changed; reopen')end
                return show('Encounter note',{row(T('Note'),noteText),row(T('Edit encounter note'),T('Open'),function()return N.scenarioDesk('encounternote',function()return N.command('annotations '..encounter)end,{encounter,noteKey,noteText})end),row(T('Remove encounter note'),T('Preview'),function()
                    local pending=true;return show('Confirm note removal',{row(noteKey,noteText),row(T('Confirm note removal'),T('Remove'),function()
                        if not pending or not current() or not D.equal(expected,B.checkedRecord('annotations',noteKey))then return say(nil,'note changed; reopen')end;pending=false
                        local ok,e=B.remove('annotations',noteKey,expected);if not ok then return say(nil,e) end;return N.command('annotations '..encounter)
                    end),row(T('Cancel'),T('Back'),function()pending=false;return N.command('annotations '..encounter)end)})end),row(T('Back'),T('Open'),function()return N.command('annotations '..encounter)end)})
            end)
        end
        if H.id(encounter) and plain(R.ask(S.coach.review,encounter))then rows[#rows+1]=row(T('Add encounter note'),T('Open'),function()return N.scenarioDesk('encounternote',function()return N.command('annotations '..encounter)end,{encounter})end)end
        rows[#rows+1]=row(T('Choose encounter'),T('Open'),function()return N.scenarioDesk('readnotes')end)
        return show('Encounter notes',rows)
    elseif cmd=='goalprogress' then return say(N.goalProgress(a[2],tonumber(a[3])))
    elseif cmd=='reviewgoal' then local key=a[2];local v,e=N.goalReview(key);if not v then if not plain(N.goal(key)) then return say(nil,e)end;return show('Training progress',{row(T('Manual progress'),T(e or 'Unavailable')),row(T('Record training progress'),T('Open'),function()return N.scenarioDesk('goalprogress',function()return N.command('goals')end,{key})end),row(T('Back'),T('Open'),function()return N.command('goals')end)})end;rows={row(v.label,tostring(v.latest)..' / '..v.target),row(T('Change'),tostring(v.change)),row(T('Samples'),tostring(v.samples)),row(T('Goal achieved'),tostring(v.achieved)),row(T('Record training progress'),T('Open'),function()return N.scenarioDesk('goalprogress',function()return N.command('goals')end,{key})end),row(T('Back'),T('Open'),function()return N.command('goals')end)}
    elseif cmd=='draftset' then
        local key,setting=a[2],a[3];local text=arg:match('^%s*%S+%s+%S+%s+%S+%s+(.+)$');if not id(key) or not id(setting) or not text then return say(nil,'draftset NAME SETTING VALUE') end
        local default=R.field(ns.defaults,setting);local value
        if type(default)=='boolean' then if text=='true' then value=true elseif text=='false' then value=false end elseif type(default)=='number' then value=tonumber(text) elseif type(default)=='string' then value=text end
        if value==nil then return say(nil,'invalid setting value') end
        local draft=N.draft(key);local t=section('drafts',false);if t and rawget(t,key)~=nil and not draft then return say(nil,'malformed draft') end
        draft=draft or {};if not plain(draft) then return say(nil,'malformed draft') end;draft[setting]=value;return say(N.editDraft(key,draft))
    elseif cmd=='draft' then local v,e=N.draftDiff(a[2]);if not v then return say(nil,e) end;for _,d in ipairs(v) do rows[#rows+1]=row(d.key,tostring(d.current)..' -> '..tostring(d.proposed)) end
    elseif cmd=='note' then return say(N.note(a[2],(arg:match('^%s*%S+%s+%S+%s+%S+%s+(.+)$')),tonumber(a[3])))
    elseif cmd=='notes' then for _,v in ipairs(N.notes(table.concat(a,' ',2))) do rows[#rows+1]=row(v.label,tostring(v.priority)) end
    else return N.show() end
    return show('Nexus workbench',rows)
end
A.RegisterCommand('nexuswork',N.command,'Nexus workbench')
A.RegisterToolWindow('Nexus workbench',function() return N.center() end,{id='fgui:nexuswork',category='The add-on itself'})
