-- Explicit local profile publication and read-only quest progress integration.
local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
local R,H,B,D=ns.nextRuntime,ns.roadmap,ns.nexusStorage,ns.integrationData
local Q={};ns.nexusProgress=Q
local pending,serial=nil,0
local function profileName(name) return B.id(name) and #name<=32 end
local function targetFree(profiles,name)
    if not B.plain(profiles) then return false end
    local v=rawget(profiles,name);return R.readable(v) and v==nil
end
local function build(N,key,name)
    if R.inCombat() or not B.id(key) or not profileName(name) then return nil,'invalid name or combat' end
    local root,db=ns.root,ns.db
    local profiles=R.field(root,'profiles')
    if not B.plain(root) or not B.plain(db) or not targetFree(profiles,name) then return nil,'profile unavailable or name already exists' end
    local active=R.string(ns.profile)
    if not active or not rawequal(rawget(profiles,active),db) then return nil,'active profile unavailable' end
    local draft=N.draft(key);if not B.plain(draft) or H.count(draft)==0 or H.count(draft)>64 then return nil,'empty or invalid draft' end
    local base=D.copy(db);if not base then return nil,'invalid or oversized active profile' end
    local out=D.copy(base);local rows={}
    for k,v in pairs(draft) do
        local default=R.field(ns.defaults,k)
        if not B.id(k) or not R.readable(v) or default==nil or type(default)~=type(v) or (ns.NotShared and ns.NotShared(k)) or not (type(v)=='boolean' or R.number(v) or H.str(v,128)) then return nil,'invalid draft setting' end
        if not B.settingAllowed(k,v) then return nil,'correct unsupported draft value: '..k end
        local before=rawget(base,k);if before==nil then before=default end
        if type(before)~=type(v) then return nil,'invalid active setting; repair first' end
        if before~=v then rows[#rows+1]={key=k,before=before,after=v} end
        out[k]=v
    end
    if #rows==0 then return nil,'draft has no effective changes' end
    table.sort(rows,function(a,b)return a.key<b.key end)
    return {root=root,db=db,profiles=profiles,active=active,key=key,name=name,base=base,draft=draft,out=out,rows=rows}
end
function Q.preview(N,key,name)
    pending=nil;local p,e=build(N,key,name);if not p then return nil,e end
    serial=serial+1;p.token=serial;p.context=B.captureOwner();p.take=B.newConfirmation();pending=p
    return {token=p.token,name=p.name,active=p.active,rows=D.copy(p.rows)}
end
function Q.cancel() pending=nil end
function Q.publish(N,key,name,confirm,token)
    local p=pending;if not p or p.key~=key or p.name~=name or p.token~=token then return nil,'current preview required' end
    pending=nil
    if not p.take() or confirm~='CONFIRM' then return nil,'confirmation cancelled or expired' end
    if not B.sameOwner(p.context) then return nil,'profile changed; preview again' end
    local fresh,e=build(N,key,name);if not fresh then return nil,e end
    if not rawequal(p.root,fresh.root) or not rawequal(p.db,fresh.db) or not rawequal(p.profiles,fresh.profiles) or p.active~=fresh.active or not D.equal(p.base,fresh.base) or not D.equal(p.draft,fresh.draft) or not D.equal(p.out,fresh.out) then return nil,'profile or draft changed; preview again' end
    -- Existing profile API creates an inactive profile; use existing Profiles page to activate/reload or revert.
    if type(ns.NewProfile)~='function' then return nil,'profile service unavailable' end
    local ok,msg=R.ask(ns.NewProfile,ns,name,fresh.out)
    if ok~=true then return nil,msg or 'profile creation failed' end
    return true,msg
end
local function bindings(graph)
    local v,e=B.checkedRecord('objectiveQuests',graph);if e then return nil,e end
    v=v or {}
    return v
end
function Q.bind(N,graph,node,quest,confirm)
    if R.inCombat() or confirm~='CONFIRM' or not B.id(graph) or not B.id(node) or (quest~=false and not H.id(quest)) then return nil,'invalid binding or confirmation' end
    local plan,e=N.savedObjectives(graph);if not plan then return nil,e end
    local known={};for _,r in ipairs(plan) do known[r.key]=true end;if not known[node] then return nil,'unknown objective' end
    local v,err=bindings(graph);if not v then return nil,err end
    for k in pairs(v) do if not known[k] then return nil,'orphan quest binding' end end
    for k,q in pairs(v) do if k~=node and q==quest then return nil,'quest already bound' end end
    if quest==false then v[node]=nil else v[node]=quest end
    return B.store('objectiveQuests',graph,v,12)
end
-- Confirmed objective edits update prerequisites and quest bindings together.
local objectivePending
function Q.cancelObjectiveEdit() objectivePending=nil end
function Q.previewObjectiveEdit(N,graph,node,deps,quest,remove)
    objectivePending=nil
    if R.inCombat() or not B.id(graph) or not B.id(node) or not R.readable(remove) or type(remove)~='boolean' or (quest~=false and not H.id(quest)) then return nil,'invalid edit' end
    local root=D.section(ns.root,'nexusWorkbench','schema',1,false)
    local graphs=B.section('objectiveGraphs',false)
    local nodes=B.checkedRecord('objectiveGraphs',graph)
    if not root or not graphs or not N.objectivePlan(nodes) then return nil,'invalid graph' end
    local oldBindings,e=bindings(graph);if not oldBindings then return nil,e end
    for k in pairs(oldBindings) do if not nodes[k] then return nil,'orphan quest binding' end end
    local nextNodes=D.copy(nodes);local nextBindings=D.copy(oldBindings)
    if remove then
        if not nodes[node] then return nil,'unknown objective' end
        for k,requires in pairs(nodes) do for _,d in ipairs(requires) do if d==node then return nil,'objective is required by '..k end end end
        nextNodes[node]=nil;nextBindings[node]=nil
    else
        if not B.array(deps,16) then return nil,'invalid prerequisites' end
        nextNodes[node]=D.copy(deps)
        for k,q in pairs(nextBindings) do if k~=node and q==quest then return nil,'quest already bound' end end
        nextBindings[node]=quest or nil
    end
    local plan,err=N.objectivePlan(nextNodes);if not plan then return nil,err end
    local commit,e=B.prepareCompound({{name='objectiveGraphs',key=graph,value=nextNodes,cap=12},{name='objectiveQuests',key=graph,value=nextBindings,cap=12}}) -- luacheck: ignore 411
    if not commit then return nil,e end
    objectivePending={commit=commit,token={}}
    return {token=objectivePending.token,node=node,remove=remove==true,requires=D.copy(nextNodes[node] or {}),quest=nextBindings[node]}
end
function Q.commitObjectiveEdit(token,confirm)
    local p=objectivePending
    if not p or not rawequal(token,p.token) then return nil,'current confirmation required' end
    objectivePending=nil
    return p.commit(confirm)
end
-- Graph lifecycle uses the same single-use confirmation slot as node edits.
function Q.previewGraphRemoval(N,graph)
    objectivePending=nil
    if R.inCombat() or not B.id(graph) then return nil,'invalid graph or combat' end
    local owner=D.section(ns.root,'nexusWorkbench','schema',1,false)
    local graphs=B.section('objectiveGraphs',false);local nodes=B.checkedRecord('objectiveGraphs',graph)
    if not owner or not graphs or not N.objectivePlan(nodes) then return nil,'unknown graph' end
    local bound,e=bindings(graph);if not bound then return nil,e end
    for k in pairs(bound) do if not nodes[k] then return nil,'orphan quest binding' end end
    local commit,e=B.prepareCompound({{name='objectiveGraphs',key=graph,cap=12},{name='objectiveQuests',key=graph,cap=12}}) -- luacheck: ignore 411
    if not commit then return nil,e end
    objectivePending={commit=commit,token={}}
    return {token=objectivePending.token,count=H.count(nodes),bindings=H.count(bound)}
end
function Q.progress(N,graph)
    if R.inCombat() or not B.id(graph) then return nil,'invalid graph or combat' end
    local plan,e=N.savedObjectives(graph);if not plan then return nil,e end
    local v,err=bindings(graph);if not v then return nil,err end
    local known={};for _,r in ipairs(plan) do known[r.key]=true end;for k in pairs(v) do if not known[k] then return nil,'orphan quest binding' end end
    local done,rows={},{};local result={total=#plan,completed=0,active=0,unknown=0,ready=0,blocked=0,unbound=0,rows=rows,nextSteps={}}
    for _,r in ipairs(plan) do
        local quest=v[r.key];local complete,active
        if quest then
            complete=R.boolean(R.ask(R.field(C_QuestLog,'IsQuestFlaggedCompleted'),quest))
            active=R.boolean(R.ask(R.field(C_QuestLog,'IsOnQuest'),quest))
        end
        local status='unknown';local waiting={}
        for _,d in ipairs(r.requires) do if not done[d] then waiting[#waiting+1]=d end end
        if complete==true then status='completed';done[r.key]=true;result.completed=result.completed+1
        elseif active==true then status='active';result.active=result.active+1
        elseif complete==false and active==false then status=#waiting==0 and 'prerequisites met' or 'prerequisites unconfirmed'
        end
        if status=='unknown' then result.unknown=result.unknown+1 end
        if not quest then result.unbound=result.unbound+1 end
        if status=='prerequisites met' then result.ready=result.ready+1 end
        if status=='prerequisites unconfirmed' then result.blocked=result.blocked+1 end
        local entry={key=r.key,quest=quest,status=status,waiting=waiting}
        rows[#rows+1]=entry
        if status=='active' or status=='prerequisites met' then result.nextSteps[#result.nextSteps+1]=entry end
    end
    return result
end

-- Recover a single profile as a new inactive copy from existing account backups.
local restorePending
local backupKinds={daily=true,update=true,restore=true,reset=true}
local function recoverySource(kind,source)
    if R.inCombat() or not B.id(kind) or not backupKinds[kind] or not H.str(source,32) then return nil end
    local root=ns.root;local backups=R.field(root,'backups');local snap=R.field(backups,kind)
    local profiles=R.field(snap,'profiles');local raw=R.field(profiles,source)
    if not B.plain(root) or not B.plain(backups) or not B.plain(snap) or not B.plain(profiles) or not B.plain(raw) then return nil end
    local copy=D.copy(raw);if not copy then return nil end
    return copy,root,backups,snap,profiles
end
function Q.recoveryProfiles()
    local out={};if R.inCombat() then return out end
    local backups=R.field(ns.root,'backups');if not B.plain(backups) then return out end
    for _,kind in ipairs({'update','daily','restore','reset'}) do
        local profiles=R.field(R.field(backups,kind),'profiles');if B.plain(profiles) then
            local names={};local count=0;for name in pairs(profiles) do count=count+1;if count>128 then names={};break end;if H.str(name,32) then names[#names+1]=name end end
            table.sort(names);for _,name in ipairs(names) do if B.plain(R.field(profiles,name)) then out[#out+1]={kind=kind,name=name} end end
        end
    end
    return out
end
function Q.recoverProfilePreview(kind,source,target)
    restorePending=nil
    if not profileName(target) then return nil,'invalid target name' end
    local raw,root,backups,snap,profiles=recoverySource(kind,source)
    local live=R.field(root,'profiles');if not raw or not targetFree(live,target) then return nil,'backup or target unavailable' end
    local output=D.copy(raw);local repairs={}
    -- Repair known setting types on the copy only. Unknown legacy data remains intact.
    for k,default in pairs(ns.defaults or {}) do
        local old=rawget(output,k);if old~=nil and type(old)~=type(default) then
            local replacement=D.copy(default);if replacement==nil then return nil,'invalid default' end
            output[k]=replacement;repairs[#repairs+1]=k
        end
    end
    table.sort(repairs)
    -- Let the existing login migration run on activation; do not run account-wide migration here.
    local token={};restorePending={take=B.newConfirmation(),context=B.captureOwner(),token=token,root=root,backups=backups,snap=snap,profiles=profiles,live=live,kind=kind,source=source,target=target,raw=raw,output=output}
    return {token=token,kind=kind,source=source,target=target,repairs=repairs}
end
function Q.cancelProfileRecovery() restorePending=nil end
function Q.recoverProfileCommit(token,confirm)
    if not restorePending or not rawequal(token,restorePending.token) then return nil,'current preview required' end
    local p=restorePending;restorePending=nil
    if not p.take() or confirm~='CONFIRM' then return nil,'confirmation cancelled or expired' end
    local raw,root,backups,snap,profiles=recoverySource(p.kind,p.source)
    if not B.sameOwner(p.context) or not raw or not rawequal(root,p.root) or not rawequal(backups,p.backups) or not rawequal(snap,p.snap) or not rawequal(profiles,p.profiles) or not rawequal(R.field(root,'profiles'),p.live) or not targetFree(p.live,p.target) or not D.equal(raw,p.raw) then return nil,'backup changed; preview again' end
    p.live[p.target]=p.output;return p.target
end

-- Player-operated route measurement: sample actual XP and time, no movement or polling.
-- Retain observed XP caps, never infer missing intervening levels.
-- Subscribe only for an explicitly started measurement, with no polling.
local routeRun
local function routeEndpoint()
    local at=R.number(R.ask(GetTime));local level=R.number(R.ask(UnitLevel,'player'))
    local xp=R.number(R.ask(UnitXP,'player'));local cap=R.number(R.ask(UnitXPMax,'player'))
    local owner=R.string(R.ask(UnitGUID,'player'))
    if not B.number(at,0,1e12) or not H.id(level) or not B.number(cap,1,1e9) or not B.number(xp,0,cap) or xp%1~=0 or cap%1~=0 or not H.str(owner,128) then return nil,'XP observation unavailable' end
    return {at=at,level=level,xp=xp,cap=cap,owner=owner}
end
local function releaseRun(p)
    routeRun=nil
    if p.cancel then R.ask(p.cancel);p.cancel=nil end
end
local function checkpoint(p,v)
    if v.owner~=p.start.owner or v.at<p.start.at or v.at-p.start.at>86400 or v.level<p.start.level or v.level-p.start.level>64 then return nil,'incompatible checkpoint' end
    local old=p.caps[v.level]
    if old and old~=v.cap then p.invalid[v.level]=true;p.preview=nil;return nil,'XP cap changed' end
    p.caps[v.level]=v.cap;return true
end
function Q.routeCheckpoint()
    local p=routeRun;if R.inCombat() or not p then return nil,'no active measurement or combat' end
    if not B.sameOwner(p.context) then return nil,'profile changed; cancel and restart' end
    local v,e=routeEndpoint();if not v then return nil,e end
    return checkpoint(p,v)
end
function Q.routeStart(N,key,index)
    if R.inCombat() or routeRun or not B.id(key) or not H.id(index) then return nil,'invalid route or active measurement' end
    local route=B.checkedRecord('routes',key);local score=N.routeScore(route)
    if not score or not score.segments[index] then return nil,'unknown route segment' end
    local v,e=routeEndpoint();if not v then return nil,e end
    local p={context=B.captureOwner(),key=key,index=index,route=route,root=ns.root,start=v,caps={[v.level]=v.cap},invalid={}}
    routeRun=p
    local cancel=R.ask(R.subscribe,'nexus:route:xp','PLAYER_XP_UPDATE',function(_,unit)
        if routeRun~=p or not B.sameOwner(p.context) then return end
        if R.string(unit)~='player' then return end
        local sample=routeEndpoint();if sample then checkpoint(p,sample) end
    end)
    if type(cancel)=='function' then p.cancel=cancel end
    return true
end
function Q.routeCancel()
    if R.inCombat() or not routeRun then return nil,'no cancellable measurement' end
    releaseRun(routeRun);return true
end
function Q.routePreview(N)
    if R.inCombat() or not routeRun then return nil,'no active measurement or combat' end
    local p=routeRun;p.preview=nil
    if not B.sameOwner(p.context) or not D.equal(p.route,B.checkedRecord('routes',p.key)) then return nil,'route changed; cancel and restart' end
    local v,e=routeEndpoint();if not v then return nil,e end
    local a=p.start;local seconds=v.at-a.at
    local valid,reason=checkpoint(p,v);if not valid then return nil,reason end
    if p.invalid[v.level] or p.invalid[a.level] then return nil,'inconsistent endpoint XP cap; cancel and restart' end
    if v.owner~=a.owner or not B.number(seconds,1,86400) then return nil,'incompatible player or clock endpoints; cancel and restart' end
    local gained
    if v.level==a.level and v.cap==a.cap and v.xp>=a.xp then gained=v.xp-a.xp
    elseif v.level>a.level and v.level-a.level<=64 and not p.invalid[a.level] then
        gained=a.cap-a.xp+v.xp
        for level=a.level+1,v.level-1 do
            if not p.caps[level] or p.invalid[level] then return nil,'missing or inconsistent intervening XP cap; cancel and restart' end
            gained=gained+p.caps[level]
        end
    end
    if not B.number(gained,0,1e9) then return nil,'incompatible XP endpoints; cancel and restart' end
    local m,x,y=R.ask(R.position);if not H.id(m) or not B.number(x,0,1) or not B.number(y,0,1) or (x==0 and y==0) then return nil,'end position unavailable' end
    local token={};p.preview={take=B.newConfirmation(),token=token,endpoint=v,map=m,x=x*100,y=y*100,seconds=seconds,xp=gained}
    return {token=token,key=p.key,index=p.index,map=m,x=x*100,y=y*100,seconds=seconds,xp=gained,xpPerHour=gained*3600/seconds,startLevel=a.level,endLevel=v.level}
end
function Q.routeCommit(N,token,confirm)
    local p=routeRun;local v=p and p.preview
    if not v or not rawequal(v.token,token) then return nil,'current preview and confirmation required' end
    p.preview=nil
    if not v.take() or confirm~='CONFIRM' then return nil,'confirmation cancelled or expired' end
    if not B.sameOwner(p.context) or not D.equal(p.route,B.checkedRecord('routes',p.key)) or R.string(R.ask(UnitGUID,'player'))~=p.start.owner then return nil,'route or player changed; cancel and restart' end
    local ok,e=N.routePoint(p.key,p.index,v.map,v.x,v.y,v.seconds,v.xp)
    if ok then releaseRun(p) end;return ok,e
end
