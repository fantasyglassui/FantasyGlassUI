local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local R,U,C,L=F.runtime,F.units,F.client,F.layout
local G=F.group
local grid={cells={},tokens={},headers={},readers={},formatEpoch=0}
F.raid=grid
-- (17.0 in Fantasy Glass UI: colour vision) a meaning colour for colorVision (Style.lua); the call site's own colour without it
local function meaning(kind,key,v,typical) local m=F.style and F.style.meaning if m then return m(kind,key,v,typical) end return typical end
-- Capacity is based on the full roster, not the number of currently readable health values.
local function updateGroup(index,m)
    local g=grid.byUnit and grid.byUnit[index]
    if not g then return end
    local slot=g.members[index]
    local hp,state=m and m.hp,m and m.state
    if slot.hp==hp and slot.state==state then return end
    slot.hp,slot.state=hp,state
    if grid.building then return end
    if not R.schedule(R.owners.Raid,g.job,2,g.paint) then g.paint() end
end
-- A card owns two bounded buffers. Compare only visible, public inputs.
-- Never skip a read or retain a name from a retired roster.
local function unchanged(a,b)
    -- (17.0 in Fantasy Glass UI: secret amounts) A hidden amount cannot be compared: always redraw it.
    if a.hiddenHealth or a.hiddenPower or b.hiddenHealth or b.hiddenPower then return false end
    return a.name==b.name and a.state==b.state and a.role==b.role and a.hp==b.hp
        and a.value==b.value and a.maximum==b.maximum and a.power==b.power
        and a.incoming==b.incoming and a.shield==b.shield
end
local function retire(card)
    card:Hide()
    card.matched,card.needsIdentity,card.painted=nil,nil,nil
    card.currentSample.name,card.nextSample.name=nil,nil
    card.groupState=nil
    if card.alertData then card.alertData.observed=nil end
end
local function refresh(index,checkAura,reuseBars)
    local card=grid.cells[index]
    if not card then return end
    if index>grid.count or not grid.root:IsShown() then retire(card) return end
    local token=card.raidToken
    if C.get(UnitExists,token)~=true then
        -- A later reconnect cannot restore coverage for this pull.
        local t=F.trial and F.trial.run
        if t and t.inside then t.full=false end
        retire(card)
        updateGroup(index)
        return
    end
    local old=card.currentSample
    local model=U.read(token,nil,card.nextSample)
    if not card.painted or old.state~=model.state or old.name~=model.name then checkAura=true end
    if checkAura then
        local previous=card.matched
        card.matched=card.party and not model.state and U.effect(token) or nil
        if reuseBars and card.painted and not card.showPortrait and card:IsShown() and unchanged(old,model) then
            -- A combat edge can remove a cue without a preceding UNIT_AURA.
            -- Refresh volatile details even when the bar geometry is unchanged.
            if previous~=card.matched then U.effectCue(card) end   -- (17.0 in Fantasy Glass UI: card polish) the cue on the name line
            if card.alertData or F.current.groupSignal~="Health" then G.refresh(card,token,true) end
            model.name=nil
            return
        end
        if card.alertData then card.alertData.observed=nil end
    elseif unchanged(old,model) and card:IsShown() then
        model.name=nil
        return
    end
    U.draw(card,model,token)
    card.currentSample,card.nextSample,card.painted=model,old,true
    old.name=nil
    if F.current.raidEdge and not model.state and model.hp and F.current.low>0 and model.hp<=F.current.low/100 then
        if not card.urgent then card.urgent=F.ui.rect(card,0,0,4,1,{1,.77,.32},"OVERLAY") end
        F.ui.paint(card.urgent,meaning("health","low",nil,{1,.77,.32}))   -- (17.0 in Fantasy Glass UI: colour vision)
        card.urgent:SetSize(model.hp<=F.current.low/200 and 7 or 4,card:GetHeight())
        card.urgent:Show()
    elseif card.urgent then card.urgent:Hide() end
    updateGroup(index,model)
    -- Draw already observed alerts, health detail and disconnected states.
    if checkAura and not card.alertData and not model.state and F.current.groupSignal~="Health" then
        G.refresh(card,token,true)
    end
end
local function arrange()
    grid.pending=false
    grid.byUnit,grid.building,grid.summaries={},false,nil
    grid.groups,grid.roles,grid.encounter=nil,nil,nil
    R.cancel(R.owners.Raid)
    local root,v=grid.root,F.current
    root:Hide()
    grid.count,grid.warning,grid.bounds,grid.order=0,nil,nil,nil
    for _,label in ipairs(grid.headers) do label:Hide() end
    for _,card in ipairs(grid.cells) do retire(card) end
    local membership=C.get(IsInRaid)
    local t=F.trial and F.trial.run
    if membership~=true then
        if t and t.inside then t.full=false end
        if membership~=false then grid.warning=F.T("Roster size unavailable. Keep using game frames.") end
        return
    end
    local count=C.number(GetNumGroupMembers)
    if t and t.inside and count~=40 then t.full=false end
    if not count or count<1 or count>40 or count~=math.floor(count) then
        grid.warning=F.T("Roster size unavailable. Keep using game frames.")
        return
    end
    local sw,sh=UIParent:GetWidth(),UIParent:GetHeight()
    local groups,roles={},{}
    for i=1,count do
        if v.raidOrder=="Group" or v.raidOrder=="Bands" then groups[i]=G.subgroup(i) end
        if v.raidOrder=="Role" then roles[i]=C.get(UnitGroupRolesAssigned,"raid"..i) end
    end
    local rect=L.roster(v,sw,sh,count,F.encounter.plan,groups)
    if not rect then
        if t and t.inside then t.full=false end
        grid.warning=F.T("Raid companion would overlap. Game roster retained.")
        return
    end
    grid.count=count
    L.place(root,UIParent,rect.x,rect.y)
    root:SetSize(rect.w,rect.h)
    grid.bounds=rect
    -- A roster-only change needs fresh data and positions, but the visual
    -- regions can be reused when settings, dimensions and style still match.
    if grid.view~=v or grid.cellWidth~=rect.width or grid.cellHeight~=rect.height then
        grid.formatEpoch=grid.formatEpoch+1
    end
    grid.cellWidth,grid.cellHeight=rect.width,rect.height
    grid.groups,grid.roles,grid.view=groups,roles,v
    grid.screenW,grid.screenH,grid.encounter=sw,sh,F.encounter.plan
    grid.warning=rect.adjustment
    local width=rect.width
    local order,positions=G.formation(count,v.raidOrder,groups,roles,rect)
    grid.order=order
    local summaries={}
    grid.summaries=summaries
    grid.building=true
    for row,k in ipairs(rect.bands or {}) do
        local label=grid.headers[row] or F.ui.label(root,0,0,1,1,"",15,nil,"CENTER")
        grid.headers[row]=label
        label:SetSize(rect.gutter-4,rect.height)
        F.ui.font(label,math.max(14,math.floor(v.font*.13)))
        if v.bandMetric~="Off" then
            local g={header=label,id=k,members={},rows={},stats={}}
            g.job="band/"..k
            g.paint=function()
                if grid.pending or not grid.root:IsShown() then return end
                local prefs=F.current
                local text="G"..g.id.."\n"..G.bandText(G.band(g.rows,prefs.low,g.stats),prefs.bandMetric,prefs.low)
                if g.header:GetText()~=text then g.header:SetText(text) end
            end
            summaries[#summaries+1]=g
            F.ui.font(label,math.max(13,math.floor(v.font*.108)))
            for i=1,count do
                if groups[i]==k then
                    local slot={}
                    g.members[i],g.rows[#g.rows+1],grid.byUnit[i]=slot,slot,g
                end
            end
        end
        label:SetText("G"..k)
        L.place(label,root,0,(row-1)*(rect.height+10))
        label:Show()
    end
    root:Show()
    local style=F.style.forView(v)
    local metric=L.groupMetrics(v)
    for i=1,count do
        local f=grid.cells[i]
        if not f then
            f=U.card(root)
            grid.cells[i]=f
            f.raidToken="raid"..i
            f.currentSample,f.nextSample={},{}
            grid.tokens[f.raidToken]=i
            local index=i
            -- Each token owns one pending sample. A later aura or vehicle
            -- event upgrades that read and a health event cannot downgrade it.
            f.readHealth=function()
                local identity=f.needsIdentity
                f.needsIdentity=nil
                refresh(index,identity,identity)
            end
            grid.readers[f.raidToken]=f.readHealth
        end
        L.place(f,root,positions[i].x,positions[i].y)
        if f.formatEpoch~=grid.formatEpoch then
            U.format(f,v,width,metric,false,true,v.raidCues,"Raid",style)
            f.formatEpoch=grid.formatEpoch
        end
        f.portraitDirty=true
        f.needsIdentity,f.matched=nil,nil
        refresh(i,true)
    end
    grid.building=false
    for _,g in ipairs(summaries) do
        g.paint()
    end
end
-- Reuse placements only when every input to the roster layout is unchanged.
-- Re-read the entire roster even when all forty slots keep their positions.
local function sameBounds(a,b)
    return a==b or a and b and a.x==b.x and a.y==b.y and a.w==b.w and a.h==b.h
end
local function sameFormation()
    if not grid.bounds or C.get(IsInRaid)~=true or C.number(GetNumGroupMembers)~=grid.count
        or grid.view~=F.current or grid.screenW~=UIParent:GetWidth() or grid.screenH~=UIParent:GetHeight()
        or not sameBounds(grid.encounter,F.encounter.plan) then return false end
    local mode=F.current.raidOrder
    if mode=="Group" or mode=="Bands" then
        for i=1,grid.count do if grid.groups[i]~=G.subgroup(i) then return false end end
    elseif mode=="Role" then
        for i=1,grid.count do
            if grid.roles[i]~=C.get(UnitGroupRolesAssigned,grid.cells[i].raidToken) then return false end
        end
    end
    return true
end
local function resample(combatEdge)
    R.cancel(R.owners.Raid)
    grid.encounter=F.encounter.plan
    grid.pending,grid.building=false,true
    if not grid.root:IsShown() then grid.root:Show() end
    for i=1,grid.count do
        local card=grid.cells[i]
        card.needsIdentity=nil
        card.portraitDirty=true
        refresh(i,true,combatEdge)
    end
    grid.building=false
    for _,summary in ipairs(grid.summaries) do summary.paint() end
end
local function rebuild()
    if grid.pending and sameFormation() then resample() else arrange() end
    R.emit("@raidBounds")
end
local function combatRefresh()
    -- A transition while a new roster is pending must supersede the queued job.
    if not grid.pending and grid.root:IsShown() and sameFormation() then resample(true)
    else arrange() R.emit("@raidBounds") end
end
local function changed()
    if grid.pending then return end
    if grid.count<10 then rebuild() return end
    grid.pending=true
    grid.root:Hide()
    local o=R.owners.Raid
    R.cancel(o)
    if not R.schedule(o,"formation",1,rebuild) then rebuild() end
end
R.register("Raid",{world=true,wanted=function() return F.current.raid end,
    start=function(o)
        if not grid.root then
            grid.root=F.ui.box(UIParent,nil,nil,1,1)
            grid.root:EnableMouse(false)
        end
        local function reformat()
            grid.formatEpoch=grid.formatEpoch+1
            arrange()
        end
        for _,event in ipairs({"@settings","PLAYER_ENTERING_WORLD","DISPLAY_SIZE_CHANGED","UI_SCALE_CHANGED"}) do
            assert(R.on(o,event,reformat))
        end
        assert(R.on(o,"PLAYER_REGEN_DISABLED",combatRefresh))
        assert(R.on(o,"PLAYER_REGEN_ENABLED",combatRefresh))
        assert(R.on(o,"GROUP_ROSTER_UPDATE",changed))
        R.on(o,"PLAYER_ROLES_ASSIGNED",changed)
        local function requestIdentity(card,token)
            card.needsIdentity=true
            local job=o.jobs[token]
            if job and job.rank==1 and job.callback==card.readHealth then
                R.replaced=R.replaced+1
                o.merged=o.merged+1
            elseif not R.schedule(o,token,1,card.readHealth) then card.readHealth() end
        end
        for _,ev in ipairs({"UNIT_ENTERED_VEHICLE","UNIT_EXITED_VEHICLE"}) do
            R.on(o,ev,function(_,token)
                if C.hidden(token) or grid.pending then return end
                local index=grid.tokens[token]
                if index and index<=grid.count then
                    local card=grid.cells[index]
                    if card.painted then retire(card) updateGroup(index) end
                    requestIdentity(card,token)
                end
            end)
        end
        R.on(o,"@encounterBounds",arrange)
        for _,event in ipairs({"UNIT_HEALTH","UNIT_MAXHEALTH","UNIT_NAME_UPDATE","UNIT_CONNECTION","UNIT_FLAGS","UNIT_POWER_UPDATE","UNIT_MAXPOWER","UNIT_DISPLAYPOWER","UNIT_HEAL_PREDICTION","UNIT_ABSORB_AMOUNT_CHANGED","UNIT_AURA"}) do
            R.on(o,event,function(ev,token)
                local i=grid.tokens[token]
                if not grid.pending and i and i<=grid.count then
                    if ev=="UNIT_NAME_UPDATE" or ev=="UNIT_CONNECTION" then
                        R.cancel(o,token)
                        grid.cells[i].needsIdentity=nil
                        refresh(i,true)
                    elseif ev=="UNIT_AURA" then
                        if F.current.raidCues and F.current.debuff~="Off" then
                            local card=grid.cells[i]
                            if card.matched then card.matched=nil U.effectCue(card) end   -- (17.0 in Fantasy Glass UI: card polish)
                            requestIdentity(card,token)
                        end
                    elseif not R.schedule(o,token,1,grid.cells[i].readHealth) then refresh(i) end
                end
            end,event~="UNIT_NAME_UPDATE" and event~="UNIT_CONNECTION" and event~="UNIT_AURA" and grid.readers or nil,grid.tokens)
        end
        arrange()
    end,
    stop=function()
        local t=F.trial and F.trial.run
        if t and t.inside then t.full=false end
        grid.pending=false grid.byUnit={}
        grid.groups,grid.roles,grid.view,grid.summaries,grid.encounter=nil,nil,nil,nil,nil
        if grid.root then grid.root:Hide() end
        for _,card in ipairs(grid.cells) do retire(card) end
        grid.count,grid.warning,grid.bounds,grid.order=0,nil,nil,nil
    end})
