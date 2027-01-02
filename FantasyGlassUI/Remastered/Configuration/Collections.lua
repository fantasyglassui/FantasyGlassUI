local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local D,S=F.store,F.settings
local A={}
F.collections=A
-- One appearance link per character. Protected, comfort and placement fields
-- cannot enter a shared look or a personal exception to this layer.
local fields={"design","finish","portraitStyle","growth","barHeight"}
local allowed={}
for _,k in ipairs(fields) do allowed[k]=true end
local function plain(t) return type(t)=="table" and not getmetatable(t) end
local function valid(db)
    if not plain(db) or not plain(db.groups) or not plain(db.links) then return false end
    for k in pairs(db) do if k~="groups" and k~="links" then return false end end
    local n=0
    for name,look in pairs(db.groups) do
        n=n+1
        if n>24 or not F.clean(name,40) or not plain(look) then return false end
        for k in pairs(look) do if not allowed[k] then return false end end
        for _,k in ipairs(fields) do if not S.valid(k,look[k]) then return false end end
    end
    n=0
    for who,link in pairs(db.links) do
        n=n+1
        if n>160 or not F.clean(who,164) or not plain(link) or not db.groups[link.name] or not plain(link.own) then return false end
        for k in pairs(link) do if k~="name" and k~="own" then return false end end
        for k,v in pairs(link.own) do if not allowed[k] or v~=true then return false end end
    end
    return true
end
A.valid=valid
local function read()
    local db=D.root.collections
    if db==nil then return {groups={},links={}} end
    if valid(db) then return db end
end
local function apply(values,db)
    local link=db.links[F.character]
    if link then
        for _,k in ipairs(fields) do
            if not link.own[k] then values[k]=db.groups[link.name][k] end
        end
    end
end
function A.resolve()
    A.pending=nil
    local db=read()
    if not db then F.health.missing.collections=true return end
    apply(F.saved,db)
end
function A.personal(values)
    if not D.root.collections then return end
    local db=read()
    local link=db and db.links[F.character]
    if not link then return end
    local copy
    for _,k in ipairs(fields) do
        if values[k]~=F.saved[k] then
            copy=copy or F.copy(db)
            copy.links[F.character].own[k]=values[k]~=db.groups[link.name][k] or nil
        end
    end
    return copy
end
local function capture()
    local t={}
    for _,k in ipairs(fields) do t[k]=F.saved[k] end
    return t
end
-- Keep a detached view of the shared values for the lifetime of the review.
-- Only the active link is needed to describe the source of a Hub value.
function A.currentLink()
    local db=read()
    local link=db and db.links[F.character]
    if link then
        return {linked=link.name,own=F.copy(link.own),groups={[link.name]=F.copy(db.groups[link.name])}}
    end
end
function A.snapshot()
    local db=read()
    if not db then return nil,"Unreadable collections preserved." end
    local link=db.links[F.character]
    local names={}
    for name in pairs(db.groups) do names[#names+1]=name end
    table.sort(names)
    return {source=D.root.collections,revision=F.revision,who=F.character,names=names,
        linked=link and link.name,own=F.copy(link and link.own or {}),values=capture(),
        fields=F.copy(fields),groups=F.copy(db.groups)}
end
local function current(s)
    local db=read()
    if not db or s.source~=D.root.collections or s.revision~=F.revision or s.who~=F.character then return end
    local link=db.links[F.character]
    if (link and link.name)~=s.linked then return end
    for _,k in ipairs(fields) do
        if (link and link.own[k])~=s.own[k] or F.saved[k]~=s.values[k] then return end
    end
    for name,look in pairs(db.groups) do
        if not s.groups[name] then return end
        for _,k in ipairs(fields) do if s.groups[name][k]~=look[k] then return end end
    end
    for name in pairs(s.groups) do if not db.groups[name] then return end end
    return db
end
function A.layerPlan(s,op,name,own)
    local db=current(s)
    if not db then return nil,"Collection changed. Reopen to review." end
    local nextDB=F.copy(db)
    if op=="detach" then
        if not s.linked then return nil,"No active collection." end
        nextDB.links[F.character]=nil
    else
        if not F.clean(name,40) then return nil,"Choose a short collection name." end
        if op=="create" then
            if nextDB.groups[name] then return nil,"Name already exists. Select it instead." end
            nextDB.groups[name]=capture()
        elseif op~="join" or not db.groups[name] then return nil,"Select a collection first." end
        nextDB.links[F.character]={name=name,own=F.copy(own)}
    end
    if not valid(nextDB) then return nil,"Collection limit reached or unsupported fields." end
    local d=S.begin()
    apply(d.values,nextDB)
    return {origin=s,draft=d,db=nextDB}
end
function A.confirmLayers(plan)
    if F.client.locked() then return nil,"Review outside combat." end
    if not plan or not current(plan.origin) then return nil,"Collection changed. Reopen to review." end
    return D.commit(plan.draft,"collection",plan.db)
end
local function describe(db,name)
    local names={}
    for who,entry in pairs(db.links) do
        if entry.name==name then names[#names+1]=who end
    end
    table.sort(names)
    return names
end
local function review(db,action,info)
    if not valid(db) then return "Collection limit reached or unsupported fields." end
    local d=S.begin()
    apply(d.values,db)
    local changes={}
    for _,k in ipairs(fields) do
        if info or d.values[k]~=d.base[k] then
            changes[#changes+1]=k.." "..tostring(info and info[k] or d.base[k]).." > "..d.values[k]
        end
    end
    A.pending={source=D.root.collections,db=db,draft=d}
    if #changes>0 then F.say(table.concat(changes,"   /   ")) end
    return action.." · /fgui collection confirm or /fgui collection cancel"
end
function A.command(args)
    if args=="cancel" then A.pending=nil return "Collection preview closed." end
    if F.client.locked() then return "Review collections outside combat." end
    local db=read()
    if not db then return "Unreadable collections preserved. Using personal settings." end
    local who=F.character
    local link=db.links[who]
    if args=="confirm" then
        local pending=A.pending
        A.pending=nil
        if not pending or pending.source~=D.root.collections then return "No current collection preview." end
        local ok,why=D.commit(pending.draft,"collection",pending.db)
        return ok and "Collection change saved." or why
    end
    A.pending=nil
    if args=="list" then
        local names={}
        for name in pairs(db.groups) do names[#names+1]=name end
        table.sort(names)
        return #names>0 and table.concat(names," / ") or "No collections."
    end
    if args=="" or args=="status" then
        if not link then return "Personal appearance · /fgui collection create NAME or join NAME" end
        local text={}
        for _,k in ipairs(fields) do text[#text+1]=k.." · "..(link.own[k] and "Personal" or "Linked") end
        return link.name.."   /   "..table.concat(text,"   /   ")
    end
    local op,name=args:match("^(%a+) (.+)$")
    local copy=F.copy(db)
    if op=="create" or op=="join" then
        if link then return "Already linked to "..link.name..". Detach first to keep the current look." end
        if not F.clean(name,40) then return "Choose a short collection name." end
        if op=="create" then
            if db.groups[name] then return "Collection exists. Choose join." end
            copy.groups[name]=capture()
        elseif not db.groups[name] then return "Unknown collection." end
        copy.links[who]={name=name,own={}}
        return review(copy,op.." · "..name.." · link the five appearance fields")
    end
    if not link then return "Join a collection first." end
    if args=="detach" then
        copy.links[who]=nil
        return review(copy,"Leave "..link.name.." and keep the current appearance")
    end
    if args=="publish" then
        local members=describe(db,link.name)
        for i,member in ipairs(members) do F.say(i.."   ·   "..member) end
        copy.groups[link.name]=capture()
        copy.links[who].own={}
        return review(copy,"Publish to "..link.name.." · "..#members.." members. Other personal overrides stay local",db.groups[link.name])
    end
    if op=="follow" and (allowed[name] or name=="all") then
        if name=="all" then copy.links[who].own={} else copy.links[who].own[name]=nil end
        return review(copy,"Follow "..link.name.." · "..name)
    end
    return "Use collection list, create, join, publish, follow, detach or status."
end
