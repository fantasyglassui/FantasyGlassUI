-- Read-only cohort analysis of existing encounter records. No new subscriptions.
local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
local R,H,B=ns.nextRuntime,ns.roadmap,ns.nexusStorage
local Q={};ns.nexusCombat=Q
-- (D, ns.integrationData, is read where needed)
local n,plain,array=B.number,B.plain,B.array
local function valid(r)
 return plain(r) and H.id(r.id) and n(r.difficulty,0,1000) and r.difficulty%1==0 and n(r.seconds,.001,86400) and R.readable(r.success) and type(r.success)=='boolean' and n(r.dropped,0,1e9) and n(r.observations,0,1e9) and array(r.timeline,600)
end
local metricNames={seconds=true,observedDps=true,observedHps=true,interrupts=true}
local kinds={damage=true,healing=true,interrupt=true,mechanic=true,consumables=true,procs=true}
local function metrics(r)
 local v={seconds=r.seconds};local seen={}
 for _,e in ipairs(r.timeline) do
  if not plain(e) or not H.id(e.spell) or not n(e.t,0,r.seconds) or not n(e.amount,0,1e12) or not R.string(e.kind) or not kinds[e.kind] then return nil end
  seen[e.kind]=true
 end
 -- A zero count is not evidence of absence when no observations of that kind were collected.
 if seen.damage and n(r.damage,0,1e15) then v.observedDps=r.damage/r.seconds end
 if seen.healing and n(r.healing,0,1e15) then v.observedHps=r.healing/r.seconds end
 if seen.interrupt and n(r.interrupts,0,1e9) then v.interrupts=r.interrupts end
 if plain(r.equipment) and H.str(r.equipment.character,128) and n(r.equipment.equipped,1,10000) then v.equipment=r.equipment end
 return v
end
function Q.report(encounter,difficulty,character)
 if R.inCombat() or not H.id(encounter) or not n(difficulty,0,1000) or difficulty%1~=0 or (character~=nil and not H.str(character,128)) then return nil,'invalid encounter or combat' end
 local history=R.ask(H.combat and H.combat.history);if not array(history,30) then return nil,'history unavailable' end
 local out={runs={},successes=0,failures=0,excluded=0,truncated=0,metrics={},failedMetrics={}};local values={seconds={},observedDps={},observedHps={},interrupts={}};local failed={seconds={},observedDps={},observedHps={},interrupts={}}
 for i,r in ipairs(history) do
  local usable=valid(r)
  if usable and r.id==encounter and r.difficulty==difficulty then
   local v=metrics(r)
   if not v then out.excluded=out.excluded+1
   elseif not character or (v.equipment and v.equipment.character==character) then
    v.index=i;v.success=r.success;v.dropped=r.dropped;out.runs[#out.runs+1]=v
    if r.dropped>0 then out.truncated=out.truncated+1 end
    if r.success then out.successes=out.successes+1;for k,a in pairs(values) do if v[k]~=nil then a[#a+1]=v[k] end end else out.failures=out.failures+1;for k,a in pairs(failed) do if v[k]~=nil then a[#a+1]=v[k] end end end
   end
  elseif not usable then out.excluded=out.excluded+1 end
 end
 if #out.runs==0 then return nil,'no matching valid encounters' end
 for k,a in pairs(values) do if #a>0 then out.metrics[k]={samples=#a,median=H.median(a)} end end
 for k,a in pairs(failed) do if #a>0 then out.failedMetrics[k]={samples=#a,median=H.median(a)} end end
 return out
end
function Q.evaluate(report,metric,target)
 if not plain(report) or not plain(report.metrics) or not R.string(metric) or not metricNames[metric] or not n(target,0,1e9) then return nil,'invalid goal' end
 local v=report.metrics[metric];if not plain(v) or not n(v.median,0,1e15) or not H.id(v.samples) then return nil,'no matching observations' end
 return {metric=metric,target=target,median=v.median,samples=v.samples,achieved=metric=='seconds' and v.median<=target or metric~='seconds' and v.median>=target}
end

-- Persist explicit goal-to-encounter bindings, evaluate on demand from actual history.
-- Character scope is required; older untagged encounters cannot enter the cohort.
function Q.bind(key,encounter,difficulty,metric,confirm)
 if R.inCombat() or confirm~='CONFIRM' or not B.id(key) or not H.id(encounter) or not n(difficulty,0,1000) or difficulty%1~=0 or not R.string(metric) or not metricNames[metric] then return nil,'invalid goal binding or confirmation' end
 local g=B.checkedGoal(key);local character=H.str(R.ask(ns.CharKey,ns),128)
 if not plain(g) or not H.str(g.label,120) or not n(g.target,0,1e9) or not character or character:match('^Unknown %-') then return nil,'goal or character unavailable' end
 g.binding={encounter=encounter,difficulty=difficulty,metric=metric,character=character};return B.store('goals',key,g,48)
end
function Q.unbind(key,confirm)
 if R.inCombat() or confirm~='CONFIRM' then return nil,'confirmation required' end
 local g=B.checkedGoal(key);if not plain(g) or not plain(g.binding) then return nil,'unknown binding' end
 g.binding=nil;return B.store('goals',key,g,48)
end
function Q.goalStatus(key)
 if R.inCombat() then return nil,'outside combat only' end
 local g=B.checkedGoal(key);if not plain(g) or not H.str(g.label,120) or not n(g.target,0,1e9) or not plain(g.binding) then return nil,'unknown bound goal' end
 local b=g.binding;if not H.id(b.encounter) or not n(b.difficulty,0,1000) or b.difficulty%1~=0 or not R.string(b.metric) or not metricNames[b.metric] or not H.str(b.character,128) then return nil,'invalid binding' end
 local out={label=g.label,target=g.target,binding=b,status='unknown'}
 local v,e=Q.report(b.encounter,b.difficulty,b.character);if not v then out.reason=e;return out end
 local result,err=Q.evaluate(v,b.metric,g.target);if not result then out.reason=err;return out end
 out.status=result.achieved and 'achieved' or 'not achieved';out.median=result.median;out.samples=result.samples;return out
end

-- Explicit item requirements for a manual preparation profile. Readiness is
-- advisory and never alters the player's manual confirmations.
function Q.preparationRules(key)
    if not B.id(key) then return nil,'invalid preparation key' end
    local rules,e=B.checkedRecord('preparationItems',key);if e then return nil,e end
    rules=rules or {}
    return rules
end
function Q.preparationBind(N,key,task,item,qty,confirm)
    if R.inCombat() or confirm~='CONFIRM' or not B.id(key) or not B.id(task) or not H.id(item) or not H.id(qty) or qty>100000 then return nil,'invalid requirement or confirmation' end
    local v,e=N.preparation(key);if not v then return nil,e end
    local tasks={};for _,r in ipairs(v.items) do tasks[r.key]=true end;if not tasks[task] then return nil,'unknown task' end
    local rules,err=Q.preparationRules(key);if not rules then return nil,err end
    for k in pairs(rules) do if not tasks[k] then return nil,'orphan preparation requirement' end end
    if not rules[task] and H.count(rules)>=24 then return nil,'requirement limit' end
    rules[task]={item=item,qty=qty};return B.store('preparationItems',key,rules,24)
end
function Q.preparationUnbind(N,key,task,confirm)
    if R.inCombat() or confirm~='CONFIRM' or not B.id(key) or not B.id(task) then return nil,'confirmation required' end
    local rules=Q.preparationRules(key);if not rules or not rules[task] then return nil,'unknown requirement' end
    rules[task]=nil;return B.store('preparationItems',key,rules,24)
end
function Q.preparationStatus(N,key)
    if R.inCombat() then return nil,'outside combat only' end
    local v,e=N.preparation(key);if not v then return nil,e end
    local rules,err=Q.preparationRules(key);if not rules then return nil,err end
    local tasks={};for _,r in ipairs(v.items) do tasks[r.key]=true end
    for task in pairs(rules) do if not tasks[task] then return nil,'orphan preparation requirement' end end
    local totals,counts={},{};local out={items={},ready=0,short=0,unknown=0,manual=0}
    for _,r in ipairs(v.items) do local b=rules[r.key];if b~=nil then
        if not plain(b) or not H.id(b.item) or not H.id(b.qty) or b.qty>100000 then return nil,'invalid requirement' end
        totals[b.item]=(totals[b.item] or 0)+b.qty
    end end
    for item in pairs(totals) do local c=R.ask(R.field(C_Item,'GetItemCount'),item,false,false,false);if n(c,0,2147483647) and c%1==0 then counts[item]=c end end
    for _,r in ipairs(v.items) do
        local b=rules[r.key];local row={key=r.key,done=r.done,status='manual'}
        if b then row.item=b.item;row.required=totals[b.item];row.carried=counts[b.item];row.status=row.carried==nil and 'unknown' or row.carried>=row.required and 'ready' or 'short' end
        out[row.status]=out[row.status]+1;out.items[#out.items+1]=row
    end
    return out
end
