local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local S,D,C=F.settings,F.store,F.client
local A={}
F.profiles=A
local function plain(v) return type(v)=="table" and getmetatable(v)==nil end
local function same(a,b)
    if not plain(a) or not plain(b) then return false end
    for k,v in pairs(a) do if b[k]~=v then return false end end
    for k,v in pairs(b) do if a[k]~=v then return false end end
    return true
end
-- Cross-character and history copies have a fixed positive list. No recording,
-- HUD enablement, spells, item IDs, bindings, collection links or pack data.
local groups={
    "design finish quality portraits portraitStyle portraitShape portraitSize portraitTrim portraitTone portraitCrop targetCrop portraitSpace partyFaces material growth barHeight healthSurface healthEdge castSurface castWeight castEdge pointShape roleArt controlSkin selectionMark controlSize panelShade headerArt wellStyle lineArt",
    "layout anchor offsetX offsetY leadX leadY targetX targetY pairMode pairGap frameWidth frameHeight snap edge reserveTop reserveBottom flexDock fieldDock raidDock raidColumns barColumns barAlign barDock barSize barGap plateDock",
    "motion contrast plain font typeface focusRing hoverTips colorVision",   -- (17.0 in Fantasy Glass UI: colour vision: the last one)
    "forecast shields forecastText displayHP low healthTicks healthCue raidEdge raidCues raidOrder groupSignal groupDetail groupSize partyOrder partyPets cooldownStyle cooldownRail cooldownCue cooldownMin cooldowns castFlow castTime castTicks castCue castState castLatency pointText pointReverse pointCue pointGap auraTrim targetMine gearWear inventorySort rangeFade rangeAlpha"   -- (17.0 in Fantasy Glass UI: range fade: the last two)
}
-- (17.0 in Fantasy Glass UI: one Move, finished) where each piece stands (Move's piece offsets) copies with the rest of
-- the placement; a ledger row saved before them lacks them (late), and still reads.
local late={}
for k in ("partyDX partyDY linkDX linkDY castDX castDY barDX barDY raidDX raidDY opponentDX opponentDY keystoneDX keystoneDY"):gmatch("%S+") do
    late[k]=true
end
groups[2]=groups[2].." partyDX partyDY linkDX linkDY castDX castDY barDX barDY raidDX raidDY opponentDX opponentDY keystoneDX keystoneDY"
groups[2]=groups[2].." groupCdDX groupCdDY" late.groupCdDX,late.groupCdDY=true,true   -- (17.0 in Fantasy Glass UI: group cooldowns)
local allowed,pair={},{}
for i,ids in ipairs(groups) do
    for k in ids:gmatch("%S+") do if S.fields[k] then allowed[k]=i end end
end
for k in ("layout anchor offsetX offsetY leadX leadY targetX targetY pairMode pairGap frameWidth frameHeight"):gmatch("%S+") do pair[k]=true end
local function extract(values)
    local t={}
    for k in pairs(allowed) do t[k]=values[k] end
    return t
end
local function active(d)
    return F.writable and not F.safe and not C.locked() and D.root and d and d.character==F.character
        and d.revision==F.revision and C.character()==F.character and D.canWrite(d)
end
-- The optional five-entry ledger is separate from the explicit checkpoints.
-- Recording is a local choice and cannot itself be rolled back by a snapshot.
local function history(all,who,revision)
    if all==nil then return {},false end
    if not plain(all) then return end
    local t=all[who]
    if t==nil then return {},false end
    if not plain(t) or type(t.enabled)~="boolean" or not plain(t.rows) then return end
    for k in pairs(t) do if k~="enabled" and k~="rows" then return end end
    local n=0
    for i,v in pairs(t.rows) do
        if not F.finite(i) or i<1 or i>5 or i%1~=0 or not plain(v) or not S.validate(v.values) then return end
        if not F.finite(v.rev) or v.rev<0 or v.rev%1~=0 or v.rev>=revision then return end
        if v.at~=nil and (not F.finite(v.at) or v.at<1 or v.at>=1e11 or v.at%1~=0) then return end
        for k in pairs(v) do if k~="rev" and k~="at" and k~="values" then return end end
        for k in pairs(v.values) do if not allowed[k] then return end end
        for k in pairs(allowed) do if v.values[k]==nil and not late[k] then return end end
        n=n+1
    end
    for i=1,n do if not t.rows[i] or i>1 and t.rows[i-1].rev<=t.rows[i].rev then return end end
    return t.rows,t.enabled,t
end
function A.history()
    if D.root then return history(D.root.revisions,F.character,F.revision) end
end
-- Account libraries publish once, including characters that have not logged
-- in yet. Validate each history against its own revision before detaching it.
function A.upgradeHistory(db)
    local all=db.revisions
    if not plain(all) then F.health.missing.revisions=true return false end
    local result={}
    for who in pairs(all) do
        if F.clean(who,164) then
            local row=db.characters[who]
            local ref
            if row==nil or D.recordOK(row) then
                local _,_,record=history(all,who,row and row.rev or 0)
                ref=record
            end
            if ref then result[who]=F.copy(ref)
            else result[who]=false F.health.missing.revisions=true end
        else F.health.missing.revisions=true end
    end
    return result
end
function A.capture(values)
    local list,on=A.history()
    if not on then return end
    local previous=extract(F.saved)
    if same(previous,extract(values)) then return end
    local at=C.number(time)
    if at and (at%1~=0 or at<1 or at>=1e11) then at=nil end
    local rows={{rev=F.revision,values=previous,at=at}}
    for i=1,math.min(4,#list) do rows[i+1]=list[i] end
    return {enabled=true,rows=rows}
end
function A.historyReview()
    local list,on,ref=A.history()
    if not list then return end
    return {ref=ref,on=on,entries=F.copy(list),draft=S.begin()}
end
function A.manage(view,op)
    if not view or not active(view.draft) then return nil,"Reopen outside combat." end
    local list,on,ref=A.history()
    if not list or ref~=view.ref or on~=view.on or #list~=#view.entries then return nil,"History changed. Refresh." end
    for i,r in ipairs(list) do
        local b=view.entries[i]
        if not b or r.rev~=b.rev or r.at~=b.at or not same(r.values,b.values) then return nil,"History changed. Refresh." end
    end
    if op~="enable" and op~="pause" and op~="clear" then return nil,"Unknown action." end
    local enabled=op=="enable" or op=="clear" and on
    local db=D.root
    db.revisions=db.revisions or {}
    db.revisions[F.character]={enabled=enabled,rows=op=="clear" and {} or list}
    D.published=db
    _G.FantasyGlassUIRemastered27DB=db
    return true
end
-- Resolve newest per-character values before applying the current account
-- appearance layer. Never bypass an unreadable newer row to revive an old one.
local function root(i)
    if i==D.schema then return D.root end
    return _G["FantasyGlassUIRemastered"..(i==1 and "" or i).."DB"]
end
function A.characters()
    local names,seen,issues={}, {},0
    for i=D.schema,1,-1 do
        local db=root(i)
        if db~=nil then
            if not D.validRoot(db,i) then issues=issues+1 break end
            local n=0
            for who,r in pairs(db.characters) do
                n=n+1
                if n>320 then return nil,"Too many character records." end
                if not F.clean(who,164) then issues=issues+1
                elseif who~=F.character and not seen[who] then
                    seen[who]=true
                    if D.recordOK(r) then
                        if #names>=320 then return nil,"Too many character records." end
                        names[#names+1]={name=who,version=i,rev=r.rev,ref=r}
                    else issues=issues+1 end
                end
            end
        end
    end
    table.sort(names,function(a,b) return a.name<b.name end)
    return names,nil,issues
end
local function character(entry)
    if not F.clean(entry.name,164) or entry.name==F.character then return end
    for i=D.schema,1,-1 do
        local db=root(i)
        if db~=nil then
            if not D.validRoot(db,i) then return end
            local r=db.characters[entry.name]
            if r~=nil then
                if r~=entry.ref or i~=entry.version or not D.recordOK(r) or r.rev~=entry.rev then return end
                local result=extract(r.prefs)
                local layers=D.root.collections
                if layers~=nil then
                    if not F.collections.valid(layers) then return end
                    local link=layers.links[entry.name]
                    if link then
                        for k,v in pairs(layers.groups[link.name]) do if not link.own[k] then result[k]=v end end
                    end
                end
                return result
            end
        end
    end
end
local function read(kind,entry)
    if not entry then return end
    if kind=="Characters" then return character(entry) end
    if kind=="History" then
        local list=A.history()
        local r=list and list[entry.index]
        if r and r==entry.ref and r.rev==entry.rev then return extract(r.values) end
    elseif kind=="Legacy" then
        local report=F.legacy.read(nil,false,entry)
        if not report then return end
        local values,approx={},{}
        for i,fields in ipairs(report.groups) do
            for k,v in pairs(fields) do
                if allowed[k] and values[k]==nil and S.valid(k,v) then
                    values[k]=v
                    if i==5 then approx[k]=true end
                end
            end
        end
        return values,approx
    end
end
function A.preview(kind,entry,draft)
    if not active(draft) then return nil,"Reopen outside combat." end
    local values,approx=read(kind,entry)
    if not values then return nil,"Source unavailable. Refresh to inspect." end
    local rows={}
    for _,def in ipairs(S.ordered) do
        local k=def.id
        if values[k]~=nil and values[k]~=draft.values[k] then
            rows[#rows+1]={key=k,group=allowed[k],approx=approx and approx[k]}
        end
    end
    return {kind=kind,entry=entry,values=values,approx=approx or {},rows=rows,picks={},draft=F.copy(draft)}
end
function A.select(v,key,on)
    for _,r in ipairs(v.rows) do
        if r.key==key or pair[key] and pair[r.key] then v.picks[r.key]=on or nil end
    end
end
function A.stage(v,draft)
    if not v or not active(draft) or v.draft.character~=F.character or v.draft.revision~=F.revision
        or not same(v.draft.values,draft.values) then return nil,"Draft changed. Refresh before review." end
    local now,approx=read(v.kind,v.entry)
    if not same(now,v.values) or not same(approx or {},v.approx) then return nil,"Source changed. Refresh before review." end
    local d,n,linked=F.copy(draft),0,false
    for k in pairs(v.picks) do
        if not allowed[k] or now[k]==nil or now[k]==d.values[k] or not S.edit(d,k,now[k]) then return nil,"Invalid selection." end
        n=n+1
        if pair[k] then linked=true end
    end
    if linked then
        for k in pairs(pair) do
            if now[k]~=nil and d.values[k]~=now[k] then return nil,"Review the whole frame pair." end
        end
    end
    if n==0 or not S.validate(d.values) then return nil,"Select at least one change." end
    return d
end
