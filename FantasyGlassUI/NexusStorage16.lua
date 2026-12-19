-- Shared Nexus data boundary. No timers or writes at load.
local _, ns = ...
local R,H,S,D = ns.nextRuntime,ns.roadmap,ns.fantasy15,ns.integrationData
local function plain(t) return R.readable(t) and type(t)=='table' and getmetatable(t)==nil end
local function number(v,lo,hi) return H.num(v,lo,hi) end
local function id(v) return H.key(v) end
local function array(t,cap) if not plain(t) or #t>cap then return false end; local n=0; for k in pairs(t) do if not H.id(k) or k>#t then return false end; n=n+1 end; return n==#t end
local function section(name,create) return D.section(ns.root,'nexusWorkbench','schema',1,create) and D.section(ns.root.nexusWorkbench,name,nil,nil,create) end
-- Distinguish absent optional storage from damaged storage without creating data.
local function readSection(name)
    if not plain(ns.root) then return nil,'invalid Nexus root' end
    local parent=rawget(ns.root,'nexusWorkbench')
    if not R.readable(parent) then return nil,'restricted Nexus storage' end
    if parent==nil then return {} end
    if not plain(parent) or R.number(rawget(parent,'schema'))~=1 then return nil,'invalid Nexus storage' end
    local raw=rawget(parent,name)
    if not R.readable(raw) then return nil,'restricted section' end
    if raw==nil then return {} end
    if not plain(raw) then return nil,'invalid section' end
    return raw
end
local semantic
local function store(name,key,v,cap)
    if R.inCombat() or not id(name) or not id(key) or not H.id(cap) then return nil,'outside combat only or invalid key or capacity' end
    local c,e=S.clean(v); if e or c==nil or not D.equal(v,c) then return nil,e or 'invalid saved value' end
    if not semantic(name,key,c) then return nil,'invalid saved record' end
    -- Validate before creating storage: every ordinary writer shares the same boundary.
    local existing,err=ns.nexusStorage.checkedRecord(name,key);if err then return nil,err end
    local raw,why=readSection(name);if not raw then return nil,why end
    if existing==nil then local n=0;for _ in pairs(raw) do n=n+1;if n>=cap then return nil,'section full' end end end
    local t=section(name,true); if not t then return nil,'storage unavailable' end
    t[key]=c; return true
end
local function fetch(name,key) local t=section(name,false); if t and id(key) then local v=R.field(t,key); if R.readable(v) and v~=nil then return S.clean(v) end end end
local function keys(name) local out={}; for k in pairs(section(name,false) or {}) do if id(k) then out[#out+1]=k end end; table.sort(out); return out end
ns.nexusStorage = {plain=plain,number=number,id=id,array=array,section=section,readSection=readSection,store=store,fetch=fetch,keys=keys}
-- Pass 56: stable scalar constraints from Options/Categories.lua. Keep legacy drafts
-- structurally readable so invalid old values can be corrected rather than lost.
local settingRanges={ufW={160,340},ufH={32,72},partyW={120,260},partyH={24,56},barScale={70,140},chatBg={0,80},bubbleFont={9,20},bubbleMax={0,10},bubbleAlpha={20,100},starcutMotionSpeed={50,200},infobarBg={0,100},panelAlpha={40,100},windowAlpha={60,100},uiScale={50,150},fontScale={70,200},executePct={5,50},mapSize={40,100},targetOutline={0,8},themeNightFrom={0,23},themeNightTo={0,23},tooltipDelay={0,2000},tooltipLinger={0,3000},speakRate={-10,10},speakVolume={0,100},startupBudget={0,30},glassFrosting={0,100}}
local settingChoices={bubbleStyle={'theme','GLASS','FANTASY','CELESTIAL'},groupLowSoundPick={'cue','warning','bell','theme'},bagSortBy={'quality','worth','vendor'},bagLayout15={'sections','type','age'},colorVision={'redgreen','blueyellow','none'},starcutOutline={'SINGLE','HAIRLINE','DOUBLE'},textOutline={'normal','thin','thick'},accentFrom={'theme','gear','mount'},themeDayMood={'any','calm','cosy','bold'},soundPackChannel={'SFX','Ambience','Dialog','Master'},motionPreset={'FULL','GENTLE','NONE'},largerTextSize={125,150,175,200},raidSort={'group','role','name','class'},starcutQuality={'HIGH','MEDIUM','LOW','AUTO'},starcutWhen={'ALWAYS','COMBAT','NOCOMBAT'}}
function ns.nexusStorage.settingConstraint(k)
    local a=settingRanges[k];if a then return {min=a[1],max=a[2]} end
    a=settingChoices[k];if a then local out={};for i,v in ipairs(a) do out[i]=v end;return {choices=out} end
end
function ns.nexusStorage.settingAllowed(k,v)
    if not R.readable(v) then return false end
    local a=settingRanges[k];if a then return number(v,a[1],a[2]) and v%1==0 end
    a=settingChoices[k];if a then for _,x in ipairs(a) do if type(v)==type(x) and v==x then return true end end;return false end
    return true
end


-- Validate known records after structural sanitization; unknown sections remain structural-only.
-- Shared transaction ownership: identity checks also cover named-profile changes
-- even when the client reuses the same database table.
local ownerEpoch={}
function ns.nexusStorage.invalidateOwner() ownerEpoch={} end
function ns.nexusStorage.captureOwner()
    return {root=ns.root,db=ns.db,profile=ns.profile,epoch=ownerEpoch}
end
function ns.nexusStorage.sameOwner(owner)
    return plain(owner) and rawequal(owner.epoch,ownerEpoch) and R.readable(ns.profile) and R.readable(owner.profile) and R.readable(ns.root) and R.readable(owner.root) and R.readable(ns.db) and R.readable(owner.db) and rawequal(owner.root,ns.root) and rawequal(owner.db,ns.db) and rawequal(owner.profile,ns.profile)
end
-- Session-only shared single-use action. Consume before invoking any mutation.
function ns.nexusStorage.newConfirmation()
    local owner=ns.nexusStorage.captureOwner();local pending=true
    return function()
        if not pending then return false end
        pending=false
        return not R.inCombat() and ns.nexusStorage.sameOwner(owner)
    end
end
local known={notices=true,prices=true,recipes=true,recipeOptions=true,animations=true,viewports=true,contrastProfiles=true,preparation=true,goals=true,routes=true,usageHistory=true,usageConfig=true,marketWatch=true}
local function integer(v,lo,hi) return number(v,lo,hi) and v%1==0 end
local function rgb(v)
    if not array(v,3) or #v~=3 then return false end
    for i=1,3 do if not number(v[i],0,1) then return false end end
    return true
end
local extra={preparationItems=true,objectiveQuests=true,layouts=true,components=true,drafts=true,themeVersions=true,motionOverride=true,gearSamples=true,travelSamples=true,marketSamples=true,goalSamples=true,annotations=true,notes=true,storage=true,accessProfiles=true,workspaces=true,previewAppearance=true,navShortcuts=true,displayRegions=true,dashboards=true,economyReports=true,favorites=true,routePoints=true,objectiveGraphs=true}
for k in pairs(extra) do known[k]=true end
local contexts={quest=true,craft=true,combat=true,travel=true,inventory=true}
local destinations={design=true,configuration=true,campaign=true,economy=true,combat=true,diagnostics=true,notifications=true,inbox=true,overview=true,tools=true}
semantic=function(name,k,v)
    if name=='preparationItems' then
        if not plain(v) or H.count(v)>24 then return false end
        for task,r in pairs(v) do if not id(task) or not plain(r) or not H.id(r.item) or not H.id(r.qty) or r.qty>100000 then return false end end;return true
    end
    if name=='objectiveQuests' then
        if not plain(v) or H.count(v)>32 then return false end
        local seen={};for node,q in pairs(v) do if not id(node) or not H.id(q) or seen[q] then return false end;seen[q]=true end;return true
    end
    if name=='layouts' or name=='components' then
        local w=S.workbench
        if not w or type(w.validate)~='function' then return false end
        if name=='components' then return R.ask(w.validate,{v})~=nil end
        return array(v,16) and #v>0 and R.ask(w.validate,v)~=nil
    end
    if name=='drafts' then
        if not plain(v) or H.count(v)>64 then return false end
        for key,value in pairs(v) do
            local default=R.field(ns.defaults,key)
            if not id(key) or default==nil or type(value)~=type(default) or (ns.NotShared and ns.NotShared(key)) or not (type(value)=='boolean' or R.number(value) or H.str(value,128)) then return false end
        end;return true
    end
    if name=='themeVersions' then
        return plain(v) and id(v.name) and plain(v.definition) and plain(R.ask(ns.CleanThemeDef,ns,v.definition))
    end
    if name=='motionOverride' then
        if k~='active' or not plain(v) or not H.str(v.profile,128) or not id(v.name) or not array(v.rows,2) or #v.rows==0 then return false end
        local seen={};for _,r in ipairs(v.rows) do
            if not plain(r) or (r.key~='reduceMotion' and r.key~='safeFlash') or seen[r.key] or r.before~=false or r.after~=true then return false end;seen[r.key]=true
        end;return true
    end
    if name=='gearSamples' then
        if not plain(v) or not H.str(v.character,128) or not number(v.equipped,1,10000) or not number(v.at,0,1e12) then return false end
        if v.seconds~=nil and not number(v.seconds,1,86400) then return false end
        for _,field in ipairs({'dps','hps'}) do if v[field]~=nil and (not v.seconds or not number(v[field],0,1e12)) then return false end end
        return true
    end
    if name=='travelSamples' or name=='marketSamples' or name=='goalSamples' then
        if name=='marketSamples' and (not H.id(tonumber(k)) or tostring(tonumber(k))~=k) then return false end
        if not array(v,32) or #v==0 then return false end
        local lo=name=='goalSamples' and 0 or 1;local hi=name=='travelSamples' and 86400 or name=='goalSamples' and 1e9 or 1e12
        for _,x in ipairs(v) do if not number(x,lo,hi) then return false end end;return true
    end
    if name=='annotations' then return plain(v) and H.id(v.encounter) and H.str(v.text,160) end
    if name=='notes' then return plain(v) and H.str(v.label,160) and integer(v.priority,1,3) and number(v.at,0,1e12) end
    if name=='storage' then return plain(v) and number(v.bytes,0,1e12) and number(v.nodes,0,1e12) and number(v.at,0,1e12) end
    if name=='accessProfiles' then return plain(v) and (k=='inbox' or k=='timeline') and integer(v.minimum,1,k=='timeline' and 1 or 3) and type(v.details)=='boolean' end
    if name=='workspaces' then return contexts[k] and id(v) end
    if name=='previewAppearance' then return k=='layout' and id(v) end
    if name=='navShortcuts' then return id(v) and destinations[v] end
    if name=='favorites' then return v==true end
    if name=='displayRegions' then return plain(v) and number(v.x,0,1) and number(v.y,0,1) and number(v.w,.05,1) and number(v.h,.05,1) and v.x+v.w<=1 and v.y+v.h<=1 end
    if name=='dashboards' or name=='economyReports' then
        if not array(v,name=='dashboards' and 12 or 32) or #v==0 then return false end
        local seen={};for _,x in ipairs(v) do if not (name=='dashboards' and id(x) or name=='economyReports' and H.id(x)) or seen[x] then return false end;seen[x]=true end;return true
    end
    if name=='routePoints' then
        if not array(v,128) then return false end
        for _,r in ipairs(v) do if not plain(r) or not integer(r.index,1,64) or not H.id(r.map) or not number(r.x,0,100) or not number(r.y,0,100) or not number(r.seconds,1,86400) or not number(r.xp,0,1e9) or not H.str(r.label,80) then return false end;if r.basis~=nil and (not plain(r.basis) or not number(r.basis.seconds,1,86400) or not number(r.basis.travel,0,r.basis.seconds) or not number(r.basis.xp,0,1e9)) then return false end end;return true
    end
    if name=='objectiveGraphs' then
        if not plain(v) or H.count(v)>32 then return false end
        for node,deps in pairs(v) do
            if not id(node) or not array(deps,16) then return false end
            local seen={};for _,d in ipairs(deps) do if not id(d) or seen[d] or not v[d] then return false end;seen[d]=true end
        end
        local state={};local function visit(node)
            if state[node]==1 then return false end;if state[node]==2 then return true end
            state[node]=1;for _,d in ipairs(v[node]) do if not visit(d) then return false end end;state[node]=2;return true
        end
        for node in pairs(v) do if not visit(node) then return false end end;return true
    end
    if name=='viewports' then return plain(v) and integer(v.width,320,16384) and integer(v.height,240,16384) end
    if name=='contrastProfiles' then return plain(v) and rgb(v.fg) and rgb(v.bg) end
    if name=='goals' then
        if not plain(v) or not H.str(v.label,120) or not number(v.target,0,1e9) then return false end
        local b=v.binding;if b==nil then return true end
        return plain(b) and H.id(b.encounter) and integer(b.difficulty,0,1000) and H.str(b.character,128) and type(b.metric)=='string' and ({seconds=true,observedDps=true,observedHps=true,interrupts=true})[b.metric]==true
    end
    if name=='usageHistory' then return integer(v,0,1000000) end
    if name=='usageConfig' then return k=='enabled' and type(v)=='boolean' end
    if name=='marketWatch' then return plain(v) and H.id(v.item) and tostring(v.item)==k and number(v.target,1,1e12) end
    if name=='preparation' then
        if not array(v,24) or #v==0 then return false end
        local seen={};for _,r in ipairs(v) do if not plain(r) or not id(r.key) or seen[r.key] or type(r.done)~='boolean' then return false end;seen[r.key]=true end
    elseif name=='animations' then
        if not array(v,16) or #v<2 then return false end
        local last=-1;for _,r in ipairs(v) do if not plain(r) or not number(r.at,0,5) or r.at<=last or not number(r.alpha,.35,1) then return false end;last=r.at end
        return v[1].at==0 and last>=.5
    elseif name=='routes' then
        if not array(v,64) or #v==0 then return false end
        for _,r in ipairs(v) do if not plain(r) or not H.str(r.label,80) or not number(r.seconds,1,86400) or not number(r.travel,0,r.seconds) or not number(r.xp,0,1e9) then return false end end
    end
    if name=='notices' then return plain(v) and H.str(v.text,160) and H.id(v.priority) and v.priority<=3 and type(v.read)=='boolean' and number(v.at,0,1e12) end
    if name=='recipeOptions' then
        local item=H.id(tonumber(k));if not item or tostring(item)~=k or not plain(v) or H.count(v)>8 then return false end
        for key,r in pairs(v) do if not id(key) or not plain(r) or not H.id(r.output) or not array(r.inputs,32) or #r.inputs==0 then return false end;for _,x in ipairs(r.inputs) do if not plain(x) or not H.id(x.item) or not H.id(x.qty) then return false end end end
        return true
    end
    if name=='prices' or name=='recipes' then
        local item=H.id(tonumber(k));if not item or tostring(item)~=k then return false end
        if name=='prices' then return number(v,0,1e12)~=nil end
        if not plain(v) or not H.id(v.output) or not array(v.inputs,32) or #v.inputs==0 then return false end
        for _,x in ipairs(v.inputs) do if not plain(x) or not H.id(x.item) or not H.id(x.qty) then return false end end
    end
    return true
end
-- Bounded, read-only structural inspection. Unknown sections are not deleted or repaired.
-- Exact validated goal reader shared by graphical and direct service operations.
function ns.nexusStorage.checkedRecord(name,key)
    if not id(name) or not id(key) then return nil,'invalid record key' end
    local t,e=readSection(name);if not t then return nil,e end
    local raw=rawget(t,key)
    if not R.readable(raw) then return nil,'restricted record' end
    if raw==nil then return nil end
    local v,err=S.clean(raw)
    if err or v==nil or not D.equal(raw,v) or not semantic(name,key,v) then return nil,'malformed saved record' end
    return v
end
-- Ordinary removal shares the exact record boundary; recovery remains separate.
function ns.nexusStorage.remove(name,key,expected)
    if R.inCombat() then return nil,'outside combat only' end
    local old,e=ns.nexusStorage.checkedRecord(name,key)
    if e or old==nil or not D.equal(old,expected) then return nil,e or 'record changed or missing' end
    local t,why=readSection(name);if not t then return nil,why end
    t[key]=nil;return true
end
-- Prepare a bounded atomic replacement of related existing records. Unaffected
-- records are copied exactly, never normalized or silently dropped. The closure
-- owns its snapshots and consumes its confirmation before any write.
function ns.nexusStorage.prepareCompound(changes)
    local B=ns.nexusStorage
    if R.inCombat() or not array(changes,4) or #changes<2 then return nil,'invalid compound transaction' end
    local parent=D.section(ns.root,'nexusWorkbench','schema',1,false)
    if not parent then return nil,'storage unavailable' end
    local snapshots,seen={},{}
    for _,c in ipairs(changes) do
        if not plain(c) or not id(c.name) or not id(c.key) or not H.id(c.cap) or seen[c.name] or not R.readable(c.value) then return nil,'invalid compound record' end
        seen[c.name]=true
        local _,err=B.checkedRecord(c.name,c.key);if err then return nil,err end
        local t,e=readSection(c.name);if not t then return nil,e end
        local raw=rawget(parent,c.name);local before=D.copy(t)
        if not before then return nil,'invalid compound section' end
        local after=D.copy(before)
        if not after then return nil,'invalid compound section' end
        if c.value~=nil then
            local clean,why=S.clean(c.value)
            if why or clean==nil or not D.equal(c.value,clean) or not semantic(c.name,c.key,clean) then return nil,'invalid compound value' end
            after[c.key]=clean
        else after[c.key]=nil end
        local count=0;for _ in pairs(after) do count=count+1 end
        if count>c.cap then return nil,'compound section full' end
        snapshots[#snapshots+1]={name=c.name,raw=raw,before=before,after=after}
    end
    local take=B.newConfirmation()
    return function(confirm)
        if not take() or confirm~='CONFIRM' then return nil,'confirmation cancelled or expired' end
        if not rawequal(D.section(ns.root,'nexusWorkbench','schema',1,false),parent) then return nil,'storage changed; reopen' end
        for _,v in ipairs(snapshots) do
            local current=rawget(parent,v.name)
            if not rawequal(current,v.raw) or not D.equal(current or {},v.before) then return nil,'compound data changed; reopen' end
        end
        for _,v in ipairs(snapshots) do parent[v.name]=v.after end
        return true
    end
end
function ns.nexusStorage.checkedGoal(key) return ns.nexusStorage.checkedRecord('goals',key) end

local function audit()
    if R.inCombat() then return nil,'outside combat only' end
    if not plain(ns.root) then return nil,'storage unavailable' end
    local raw=rawget(ns.root,'nexusWorkbench')
    if not R.readable(raw) then return nil,'restricted storage' end
    if raw==nil then return {sections={},records=0,invalid=0,complete=true} end
    if not plain(raw) or R.number(rawget(raw,'schema'))~=1 then return nil,'unsupported storage schema' end
    local result={sections={},records=0,invalid=0,complete=true};local n=0
    for k,v in pairs(raw) do
        n=n+1;if n>80 then result.complete=false;break end
        if not id(k) then result.invalid=result.invalid+1
        elseif k~='schema' then
            local r={name=k,records=0,invalid=0,complete=true,semantic=known[k]==true};result.sections[#result.sections+1]=r
            if not plain(v) then r.invalid=1
            else
                for key,value in pairs(v) do
                    if r.records>=256 or result.records>=2048 then r.complete=false;result.complete=false;break end
                    r.records=r.records+1;result.records=result.records+1
                    if not id(key) then r.invalid=r.invalid+1
                    else local c,e=S.clean(value);if e or c==nil or not D.equal(value,c) or not semantic(k,key,c) then r.invalid=r.invalid+1 end end
                end
            end
            result.invalid=result.invalid+r.invalid
        end
    end
    table.sort(result.sections,function(a,b)return a.name<b.name end);return result
end
-- Only explicitly read, structurally valid notices are eligible. No automatic deletion.
local pending
local function retention(days)
    if R.inCombat() then return nil,'outside combat only' end
    pending=nil
    if not number(days,1,3650) or days%1~=0 then return nil,'invalid retention days' end
    local now=H.epoch();if not number(now,1,1e12) then return nil,'clock unavailable' end
    if not plain(ns.root) then return nil,'storage unavailable' end
    local t=section('notices',false);local root=rawget(ns.root,'nexusWorkbench')
    if not R.readable(root) then return nil,'restricted storage' end
    if not t and root~=nil then
        if not plain(root) or R.number(rawget(root,'schema'))~=1 or not R.readable(rawget(root,'notices')) or rawget(root,'notices')~=nil then return nil,'notice storage unavailable' end
    end
    local result={keys={},days=days};local records={};local n=0
    for k,v in pairs(t or {}) do
        n=n+1;if n>64 then return nil,'notice section exceeds limit' end
        if id(k) and plain(v) then
            local c,e=S.clean(v)
            if not e and D.equal(v,c) and semantic('notices',k,c) and c.read==true and H.str(c.text,160) and H.id(c.priority) and c.priority<=3 and number(c.at,1,now) and now-c.at>=days*86400 then
                result.keys[#result.keys+1]=k;records[k]=c
            end
        end
    end
    table.sort(result.keys);pending={take=ns.nexusStorage.newConfirmation(),context=ns.nexusStorage.captureOwner(),owner=t,records=records,token={}};result.token=pending.token;return result
end
local function prune(confirm,token)
    local p=pending;if token and (not p or not rawequal(token,p.token)) then return nil,'preview changed' end;pending=nil;if not p then return nil,'preview required' end
    if not p.take() or confirm~='CONFIRM' then return nil,'confirmation cancelled or expired' end
    local t=section('notices',false);if not ns.nexusStorage.sameOwner(p.context) or not rawequal(p.owner,t) then return nil,'storage changed; preview again' end
    local n=0
    for k,v in pairs(p.records) do local current,e=ns.nexusStorage.checkedRecord('notices',k);if e or not D.equal(v,current) then return nil,'notice changed; preview again' end;n=n+1 end
    for k in pairs(p.records) do t[k]=nil end
    return n
end
ns.nexusStorage.audit=audit
ns.nexusStorage.retention=retention
ns.nexusStorage.prune=prune

function ns.nexusStorage.cancelRetention() pending=nil end

-- Pass 100: bounded, explicit record quarantine. Never repair by silently dropping data.
local recoverySections={'prices','recipes','recipeOptions','marketWatch','economyReports','marketSamples'}
local recoveryAllowed={};for _,name in ipairs(recoverySections) do recoveryAllowed[name]=true end
local B=ns.nexusStorage
local function recoverable(name,key)
    if not id(name) or not recoveryAllowed[name] or not id(key) then return nil,'unsupported record' end
    local t=section(name,false);local v=t and rawget(t,key)
    if not R.readable(v) or v==nil then return nil,'unavailable record' end
    local c,e=S.clean(v);if e or not D.equal(v,c) then return nil,'unsafe record; manual recovery required' end
    if semantic(name,key,c) then return nil,'record is valid' end
    return {section=name,key=key,data=c},t
end
local function archive()
    local root=section('economyQuarantine',false)
    local parent=plain(ns.root) and rawget(ns.root,'nexusWorkbench')
    if plain(ns.root) and parent==nil then return {},nil end
    if not plain(parent) or R.number(rawget(parent,'schema'))~=1 then return nil,'storage unavailable' end
    local raw=rawget(parent,'economyQuarantine');if not R.readable(raw) or (not root and raw~=nil) then return nil,'archive unavailable' end
    local out={};local n=0
    for k,v in pairs(root or {}) do
        n=n+1;if n>16 or not id(k) or not plain(v) then return nil,'malformed archive' end
        local c,e=S.clean(v);if e or not D.equal(c,v) or c.data==nil or not id(c.section) or not recoveryAllowed[c.section] or not id(c.key) then return nil,'malformed archive' end
        out[#out+1]={id=k,section=v.section,key=v.key}
    end
    table.sort(out,function(a,b)return a.id<b.id end);return out,root
end
function B.economyArchive() if R.inCombat() then return nil,'outside combat only' end;local rows,e=archive();if not rows then return nil,e end;return rows end
function B.economyIssues()
    if R.inCombat() then return nil,'outside combat only' end
    local out={};local limited=false
    for _,name in ipairs(recoverySections) do
        local t=section(name,false);local parent=plain(ns.root) and rawget(ns.root,'nexusWorkbench')
        if plain(parent) and not t then local raw=rawget(parent,name);if not R.readable(raw) or raw~=nil then limited=true end end
        local n=0;for key in pairs(t or {}) do
            n=n+1;if n>256 then limited=true;break end
            local v,reason=recoverable(name,key);if v then out[#out+1]={section=name,key=key} elseif reason~='record is valid' then limited=true end
        end
    end
    table.sort(out,function(a,b)return a.section..':'..a.key<b.section..':'..b.key end);return out,limited
end
function B.previewEconomyRecovery(name,key)
    if R.inCombat() then return nil,'outside combat only' end
    local record,t=recoverable(name,key);if not record then return nil,t end
    local list,e=archive();if not list then return nil,e end;if #list>=16 then return nil,'archive full' end
    local take=B.newConfirmation()
    local function finish(confirm)
        if not take() or confirm~='CONFIRM' then return nil,'confirmation cancelled or expired' end
        local current,source=recoverable(name,key)
        if not current or not rawequal(t,source) or not D.equal(current,record) then return nil,'record changed' end
        local rows,err=archive();if not rows then return nil,err end;if #rows>=16 then return nil,'archive full' end
        local dest=section('economyQuarantine',true);if not dest then return nil,'archive unavailable' end
        local slot;for i=1,16 do local k='record_'..i;if rawget(dest,k)==nil then slot=k;break end end
        if not slot then return nil,'archive full' end
        local copy,why=S.clean(record);if why then return nil,why end
        dest[slot]=copy;source[key]=nil;return true
    end
    return {section=name,key=key,finish=finish}
end

-- Pass 101: inspect/export exact quarantined records; restore only explicit,
-- validated repairs to an unoccupied canonical destination. Keep original archive.
function B.economyArchiveRecord(slot)
    if R.inCombat() or not id(slot) then return nil,'outside combat only or invalid slot' end
    local rows,t=archive();if not rows then return nil,t end
    local v=t and rawget(t,slot);if not v then return nil,'unknown archive record' end
    return S.clean(v)
end
local function archiveText(v)
    if type(v)=='string' then return string.format('%q',v) end
    if type(v)=='number' then return math.type and math.type(v)=='integer' and tostring(v) or string.format('%.17g',v) end
    if type(v)~='table' then return tostring(v) end
    local parts={};for k,x in pairs(v) do parts[#parts+1]='['..archiveText(k)..']='..archiveText(x) end
    table.sort(parts);return '{'..table.concat(parts,',')..'}'
end
function B.economyArchiveExport(slot)
    local v,e=B.economyArchiveRecord(slot);if not v then return nil,e end
    local text=archiveText(v);if #text>65536 then return nil,'export too large; use SavedVariables backup' end;return text
end
local caps={prices=256,economyReports=24,marketWatch=64,marketSamples=128,recipes=100,recipeOptions=100}
local function repairNumber(v)
    if type(v)=='string' and #v<=64 and (v:match('^%d+$') or v:match('^%d+%.%d+$')) then return tonumber(v) or v end
    return v
end
local function repairRecipe(r)
    if not plain(r) or not array(r.inputs,32) then return end
    r.output=repairNumber(r.output)
    for _,x in ipairs(r.inputs) do if plain(x) then x.item=repairNumber(x.item);x.qty=repairNumber(x.qty) end end
end
local function repairValid(name,key,data)
    if not semantic(name,key,data) then return false end
    if name=='recipes' or name=='recipeOptions' then
        local n=ns.nexusWorkbench;if not n or type(n.validateRecipe)~='function' then return false end
        local item=tonumber(key)
        if name=='recipes' then return n.validateRecipe(item,data.output,data.inputs)~=nil end
        for _,r in pairs(data) do if not n.validateRecipe(item,r.output,r.inputs) then return false end end
    end
    return true
end
function B.previewEconomyArchiveRepair(slot)
    local v,e=B.economyArchiveRecord(slot);if not v then return nil,e end
    local key,data=v.key,S.clean(v.data);local name=v.section;local reason='Convert unambiguous numeric text to numbers'
    -- No guessed values or removal of uncertain data; duplicate report entries only.
    if name=='economyReports' and array(data,32) then
        local seen,out={},{};for _,x in ipairs(data) do x=repairNumber(x);if not H.id(x) then return nil,'manual reconstruction required' end;if not seen[x] then out[#out+1]=x;seen[x]=true end end
        if #out<#data then reason='Normalize item IDs and remove duplicate entries' end;data=out
    elseif name=='prices' then data=repairNumber(data)
    elseif name=='marketWatch' and plain(data) then data.item=repairNumber(data.item);data.target=repairNumber(data.target)
    elseif name=='marketSamples' and array(data,32) then for i,x in ipairs(data) do data[i]=repairNumber(x) end
    elseif name=='recipes' then repairRecipe(data)
    elseif name=='recipeOptions' and plain(data) then for _,r in pairs(data) do repairRecipe(r) end end
    if D.equal(v.data,data) or not repairValid(name,key,data) then return nil,'manual reconstruction required' end
    local function available()
        local parent=section(name,false);local root=section('economyQuarantine',false)
        if not root then return false end
        local raw=rawget(ns.root.nexusWorkbench,name)
        if not R.readable(raw) or (raw~=nil and not parent) then return false end
        if parent then local x=rawget(parent,key);if not R.readable(x) or x~=nil or H.count(parent)>=caps[name] then return false end end
        return true
    end
    if not available() then return nil,'destination occupied or unavailable' end
    local take=B.newConfirmation();local original=S.clean(v);local archiveOwner=section('economyQuarantine',false);local destinationOwner=section(name,false)
    local text=archiveText(data);return {section=name,key=key,reason=reason,data=S.clean(data),previewText=#text<=65536 and text or nil,summary=#text<=160 and text or text:sub(1,157)..'...',finish=function(confirm)
        if not take() or confirm~='CONFIRM' then return nil,'confirmation cancelled or expired' end
        local current=B.economyArchiveRecord(slot)
        if not current or not D.equal(current,original) or not rawequal(archiveOwner,section('economyQuarantine',false)) or not rawequal(destinationOwner,section(name,false)) or not available() then return nil,'archive or destination changed' end
        if not repairValid(name,key,data) then return nil,'repair no longer valid' end
        return store(name,key,data,caps[name])
    end}
end
