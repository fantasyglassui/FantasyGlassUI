-- Declarative, allowlisted data-only notification rules. No executable imports or gameplay actions.
local _,ns=...; local H,R,S=ns.roadmap,ns.nextRuntime,ns.fantasy15
local Q={}; S.rules=Q
local providers={}; local last={}; local comparisons={lt=function(a,b)return a<b end,le=function(a,b)return a<=b end,gt=function(a,b)return a>b end,ge=function(a,b)return a>=b end,eq=function(a,b)return a==b end}
function Q.provider(key,fn) if not H.key(key) or type(fn)~='function' or providers[key] or H.count(providers)>=32 then return nil,'invalid provider' end; providers[key]=fn; return function() providers[key]=nil end end
function Q.sources() local a={}; for k in pairs(providers) do a[#a+1]=k end; table.sort(a); return a end
function Q.save(id,def)
    if not R.readable(def) then return nil,'invalid rule' end
    if type(def)~='table' then return nil,'invalid rule' end
    local ok, enabled=pcall(function() return def.enabled end); if not ok or not R.readable(enabled) or (enabled~=nil and type(enabled)~='boolean') then return nil,'invalid rule' end
    def=R.copy(def)
    if not H.key(id) or not R.readable(def) or type(def)~='table' or not H.key(R.field(def,'source')) or not H.key(R.field(def,'op')) or not providers[def.source] or not comparisons[def.op] or not R.number(def.threshold) or not H.str(def.message,160) or not H.num(def.cooldown,5,3600) then return nil,'invalid rule' end
    local saved,e=S.put('rules',id,{source=def.source,op=def.op,threshold=def.threshold,message=def.message,cooldown=def.cooldown,enabled=def.enabled~=false},64); if saved then last[id]=nil end; return saved,e
end
function Q.list() return R.copy(S.store('rules') or {}) end
function Q.remove(id) local t=S.store('rules'); if t and H.key(id) then t[id]=nil; last[id]=nil; return true end end
function Q.evaluate(now)
    if not S.flag('rules') then return 0 end; now=R.number(now) or R.now(); local values={}; local n=0
    for id,d in pairs(Q.list()) do if type(d)=='table' and d.enabled==true and providers[d.source] and comparisons[d.op] and R.number(d.threshold) and H.num(d.cooldown,5,3600) and H.str(d.message,160) then
        if values[d.source]==nil then local ok,v=R.invoke('fg15:rule:'..d.source,providers[d.source]); values[d.source]=ok and R.number(v) or false end
        local v=values[d.source]; if v~=false and comparisons[d.op](v,d.threshold) and (not last[id] or now-last[id]>=d.cooldown) then last[id]=now; H.alert('Fantasy Rule Studio',d.message); n=n+1 end
    end end; return n
end
Q.provider('fps',function() return R.number(R.ask(GetFramerate)) end)
Q.provider('bags',function() local api=C_Container and C_Container.GetContainerNumFreeSlots; local total=0; for bag=0,4 do local n=H.num(R.ask(api,bag),0,1000); if not n then return nil end; total=total+n end; return total end)
Q.provider('gold',function() return R.number(R.ask(GetMoney)) end)
H.register('fg15rules',{start=function(own) local cancel=H.job('fg15rules',2,Q.evaluate,false); if not cancel then return false end; own(cancel); return true end})
