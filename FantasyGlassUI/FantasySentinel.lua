-- 15.x shared data boundary, opt-in features and diagnostic services.
local _,ns=...; local H,R=ns.roadmap,ns.nextRuntime
local S={version=1}; ns.fantasy15=S
local function valid(v,depth,budget,seen)
    budget.n=budget.n+1; if budget.n>4096 or depth>6 then return nil,'data limit' end
    if R.string(v) then budget.bytes=budget.bytes+#v; if budget.bytes>262144 or #v>1024 or v:find('[%c|]') then return nil,'invalid text' end; return v end
    if R.number(v) then return v end
    if not R.readable(v) then return nil,'restricted data' end
    if type(v)=='boolean' then return v end
    if type(v)~='table' or getmetatable(v) or seen[v] then return nil,'invalid data' end
    seen[v]=true; local out={}; for k,x in pairs(v) do
        if not (H.key(k) or H.id(k)) then return nil,'invalid key' end
        local a,e=valid(x,depth+1,budget,seen); if e then return nil,e end; out[k]=a
    end; seen[v]=nil; return out
end
function S.clean(v) return valid(v,0,{n=0,bytes=0},{}) end
function S.store(name)
    if not H.key(name) then return nil,'invalid section' end
    local s,e=H.store('fantasy15'); if not s then return nil,e end
    if s.schema==nil then if next(s) then return nil,'unversioned data' end; s.schema=1 end
    if s.schema~=1 then return nil,'unsupported schema' end
    if s[name]==nil then s[name]={} end
    if not R.readable(s[name]) or type(s[name])~='table' or getmetatable(s[name]) then return nil,'invalid section' end; return s[name]
end
function S.put(section,key,value,cap)
    if not H.key(key) then return nil,'invalid key' end
    local v,e=S.clean(value); if e then return nil,e end; local t,err=S.store(section); if not t then return nil,err end
    if t[key]==nil and H.count(t)>=(cap or 100) then return nil,'section limit' end; t[key]=v; return true
end
local flags={rules=true,atlas=true,coach=true,inventory=true,ledger=true,studio=true,nexus=true,advisor=true}
function S.flag(key,on)
    if not flags[key] then return nil,'unknown feature' end; local t,e=S.store('flags'); if not t then return nil,e end
    if on~=nil then if type(on)~='boolean' then return nil,'boolean required' end; t[key]=on end; return t[key]==true
end
function S.log(kind,message)
    if not H.key(kind) or not H.str(message,200) then return nil,'invalid log' end
    local t=S.store('logs'); if not t then return nil,'no storage' end; H.push(t,{kind=kind,message=message,at=H.epoch() or 0},100); return true
end
function S.report()
    local p=H.performance(); return {version=S.version,client=R.capabilities(),mode=p.mode,fps=p.fps,modules=H.modules(),callbacks=R.stats(),logs=R.copy(S.store('logs') or {}),flags=R.copy(S.store('flags') or {}),scope='local diagnostics; no automatic transmission'}
end
function S.backup(section)
    if section=='backups' then return nil,'invalid backup' end; local t,e=S.store(section); if not t then return nil,e end; return S.put('backups',section,t,12)
end
function S.restore(section)
    if R.inCombat() or section=='backups' then return nil,'unavailable' end
    local b=S.store('backups'); if not b or not b[section] then return nil,'no backup' end
    local c,e=S.clean(b[section]); if e then return nil,e end; local root=H.store('fantasy15'); root[section]=c; return true
end
