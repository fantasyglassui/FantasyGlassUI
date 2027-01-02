local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local R,U,C,L=F.runtime,F.units,F.client,F.layout
local G=F.group
local grid={cells={},tokens={},headers={},readers={},formatEpoch=0,all={}}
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
-- (17.0 in Fantasy Glass UI: clickable party and raid frames) The cells are the cards in the raid headers' secure buttons
-- (Gameplay/Clicks.lua): one header for Roster, Role and Group (rows of rect.columns, as 17.0 lays them out; Role and
-- Group the game's own ASSIGNEDROLE and GROUP grouping), or one per subgroup for Bands. grid.cells[i] is the card whose
-- button has raid<i> now (the game's header sets it, in a fight too); grid.all every card. A header stands where the
-- roster's dock puts it (with Move's raidDX/DY); its buttons are rect.width x rect.height, 6 apart (bands 10).
local H={bands={}}
grid.raidHeaders=H
if F.clicks then F.clicks.raid=H end
for i=1,40 do
    local token,index="raid"..i,i
    grid.tokens[token]=i
    grid.readers[token]=function()
        local card=grid.cells[index]
        if not card then return end
        local identity=card.needsIdentity
        card.needsIdentity=nil
        refresh(index,identity,identity)
    end
end
local function live(b) return F.clicks.active(b.header17) end
function H.assign(b,unit)
    local card=b.card17
    if not card then return end
    if not live(b) then unit=nil end
    local old=card.raidToken
    if old==unit and (not unit or grid.cells[grid.tokens[unit]]==card) then return end
    if old then
        local i=grid.tokens[old]
        if i and grid.cells[i]==card then grid.cells[i]=nil end
    end
    retire(card)
    card.raidToken=unit
    local i=unit and grid.tokens[unit]
    card.readHealth=i and grid.readers[unit] or nil
    if not i then return end
    local other=grid.cells[i]
    if other and other~=card then other.raidToken=nil other.readHealth=nil retire(other) end
    grid.cells[i]=card
    if grid.view and card.formatEpoch~=grid.formatEpoch then
        U.format(card,grid.view,grid.cellWidth,L.groupMetrics(grid.view),false,true,grid.view.raidCues,"Raid",F.style.forView(grid.view))
        card.formatEpoch=grid.formatEpoch
    end
    card.portraitDirty=true
    if not grid.pending and not H.syncing and i<=grid.count then refresh(i,true) end
end
function H.card(b)
    local f=U.card(b)
    f:EnableMouse(false)
    L.place(f,b,0,0)
    f.currentSample,f.nextSample={},{}
    f:Hide()
    grid.all[#grid.all+1]=f
    return f
end
local function header(name)
    return F.clicks.header(name,{size=name=="FantasyGlassUI17Raid" and 40 or 5,card=H.card,assign=H.assign})
end
-- Each header's wish (out of combat; in a fight the last one waits for its end), then every button's unit again.
function H.sync(rect,v)
    F.clicks.apply()                               -- (the bindings, from the settings: out of combat, or after it)
    local bands=rect and v.raidOrder=="Bands" and rect.bands
    if rect and not H.all then H.all=header("FantasyGlassUI17Raid") end
    if bands and not H.bands[1] then for g=1,8 do H.bands[g]=header("FantasyGlassUI17RaidGroup"..g) end end
    local common={showRaid=true,showParty=false,showSolo=false,showPlayer=true,sortMethod="INDEX",xOffset=6,yOffset=0,point="LEFT",
        fguiW=rect and rect.width,fguiH=rect and rect.height}
    local function wish(extra,x,y)
        local a={}
        for k,value in pairs(common) do a[k]=value end
        for k,value in pairs(extra) do a[k]=value end
        return {show=F.clicks.RAID,point="TOPLEFT",x=x,y=y,attrs=a}
    end
    if H.all then
        if rect and not bands then
            local mode=v.raidOrder
            F.clicks.config(H.all,wish({groupFilter=false,unitsPerColumn=rect.columns,maxColumns=math.ceil(40/rect.columns),columnSpacing=6,
                columnAnchorPoint="TOP",groupBy=mode=="Role" and "ASSIGNEDROLE" or mode=="Group" and "GROUP" or false,
                groupingOrder=mode=="Role" and "TANK,HEALER,DAMAGER,NONE" or mode=="Group" and "1,2,3,4,5,6,7,8" or false},rect.x,rect.y))
        else F.clicks.config(H.all,nil) end
    end
    local row={}
    if bands then
        for r,g in ipairs(bands) do row[g]=r end
        local extra=#bands
        for g=1,8 do if not row[g] then extra=extra+1 row[g]=extra end end   -- (a group made in a fight: under the others)
    end
    for g=1,8 do
        local h=H.bands[g]
        if h then
            if bands then
                F.clicks.config(h,wish({groupFilter=tostring(g),unitsPerColumn=false,maxColumns=false,columnSpacing=false,columnAnchorPoint=false,
                    groupBy=false,groupingOrder=false},rect.x+rect.gutter,rect.y+(row[g]-1)*(rect.height+10)))
            else F.clicks.config(h,nil) end
        end
    end
    H.syncing=true                            -- (the caller draws every cell once after this)
    H.each(function(b) if b.card17 then H.assign(b,b:GetAttribute("unit")) end end)
    H.syncing=nil
end
-- Out of a raid the headers stay armed, laid out as for forty: the game's driver shows them the moment a raid forms,
-- in a fight as well, where the add-on could not. The next arrange (the roster change) lays them out properly.
function H.armed(v)
    return L.roster(v,UIParent:GetWidth(),UIParent:GetHeight(),40,F.encounter.plan,nil)
end
function H.each(fn)
    F.clicks.each(H.all,fn)
    for g=1,8 do F.clicks.each(H.bands[g],fn) end
end
-- (end clickable party and raid frames)
local function arrange()
    grid.pending=false
    grid.byUnit,grid.building,grid.summaries={},false,nil
    grid.groups,grid.roles,grid.encounter=nil,nil,nil
    R.cancel(R.owners.Raid)
    local root,v=grid.root,F.current
    root:Hide()
    grid.count,grid.warning,grid.bounds,grid.order=0,nil,nil,nil
    for _,label in ipairs(grid.headers) do label:Hide() end
    for _,card in ipairs(grid.all) do retire(card) end   -- (17.0 in Fantasy Glass UI: clickable party and raid frames) every card
    local membership=C.get(IsInRaid)
    local t=F.trial and F.trial.run
    if membership~=true then
        if t and t.inside then t.full=false end
        if membership~=false then grid.warning=F.T("Roster size unavailable. Keep using game frames.") end
        H.sync(H.armed(v),v)
        return
    end
    local count=C.number(GetNumGroupMembers)
    if t and t.inside and count~=40 then t.full=false end
    if not count or count<1 or count>40 or count~=math.floor(count) then
        grid.warning=F.T("Roster size unavailable. Keep using game frames.")
        H.sync(H.armed(v),v)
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
        H.sync(nil,v)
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
    grid.order=G.formation(count,v.raidOrder,groups,roles,rect)
    H.sync(rect,v)   -- (17.0 in Fantasy Glass UI: clickable party and raid frames) the headers place the cells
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
    -- (17.0 in Fantasy Glass UI: clickable party and raid frames) every card dressed; each cell with a unit drawn. Each
    -- token owns one pending sample (grid.readers): a later aura or vehicle event upgrades that read and a health event
    -- cannot downgrade it.
    for _,f in ipairs(grid.all) do
        if f.formatEpoch~=grid.formatEpoch then
            U.format(f,v,width,metric,false,true,v.raidCues,"Raid",style)
            f.formatEpoch=grid.formatEpoch
        end
    end
    for i=1,count do
        local f=grid.cells[i]
        if f then
            f.portraitDirty=true
            f.needsIdentity,f.matched=nil,nil
            refresh(i,true)
        end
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
            if grid.roles[i]~=C.get(UnitGroupRolesAssigned,"raid"..i) then return false end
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
        if card then                              -- (clickable party and raid frames: a slot may wait for its button)
            card.needsIdentity=nil
            card.portraitDirty=true
            refresh(i,true,combatEdge)
        end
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
            local read=grid.readers[token]   -- (clickable party and raid frames: the token's reader)
            local job=o.jobs[token]
            if job and job.rank==1 and job.callback==read then
                R.replaced=R.replaced+1
                o.merged=o.merged+1
            elseif not R.schedule(o,token,1,read) then read() end
        end
        for _,ev in ipairs({"UNIT_ENTERED_VEHICLE","UNIT_EXITED_VEHICLE"}) do
            R.on(o,ev,function(_,token)
                if C.hidden(token) or grid.pending then return end
                local index=grid.tokens[token]
                local card=index and index<=grid.count and grid.cells[index]
                if card then
                    if card.painted then retire(card) updateGroup(index) end
                    requestIdentity(card,token)
                end
            end)
        end
        R.on(o,"@encounterBounds",arrange)
        for _,event in ipairs({"UNIT_HEALTH","UNIT_MAXHEALTH","UNIT_NAME_UPDATE","UNIT_CONNECTION","UNIT_FLAGS","UNIT_POWER_UPDATE","UNIT_MAXPOWER","UNIT_DISPLAYPOWER","UNIT_HEAL_PREDICTION","UNIT_ABSORB_AMOUNT_CHANGED","UNIT_AURA"}) do
            R.on(o,event,function(ev,token)
                local i=grid.tokens[token]
                if not grid.pending and i and i<=grid.count and grid.cells[i] then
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
                    elseif not R.schedule(o,token,1,grid.readers[token]) then refresh(i) end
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
        for _,card in ipairs(grid.all) do retire(card) end
        grid.count,grid.warning,grid.bounds,grid.order=0,nil,nil,nil
        H.sync(nil,F.current)   -- (17.0 in Fantasy Glass UI: clickable party and raid frames) the headers down (after a fight)
    end})
