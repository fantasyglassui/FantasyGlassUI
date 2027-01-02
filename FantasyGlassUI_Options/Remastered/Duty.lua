local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.duty=B
local p,owner,draw,refresh
local tokens={"TANK","HEALER","DAMAGER","NONE"}
local roles={"Tank","Healer","Damage","Unassigned"}
local function clear(reason)
    if B.scan then R.cancel(owner,"read") end
    B.rows,B.summary,B.scan,B.watched=nil,nil,nil,nil
    for _,b in ipairs(p.roles) do b.count:SetText("—") b.detail:SetText("") b.bar:Hide() end
    for _,card in ipairs(p.cards) do card:Hide() card.name:SetText("") end
    p.note:SetText(reason or "Roster changed. Refresh to inspect it again.")
    p.title:SetText("") p.next:Hide()
end
local function roleFile(i)
    if not B.style.rims or i==4 then return end
    return "Interface\\AddOns\\FantasyGlassUI\\Roles\\"..B.style.design:lower():gsub(" ","_").."_"..tokens[i]:lower()
end
draw=function()
    local v=B.work.values
    p.source.caption:SetText(T(B.sample and "Sample" or "Live"))
    p.labels.caption:SetText(T("Group roles").."   /   "..S.display("roles",v.roles))
    p.art.caption:SetText(T("Role display").."   /   "..T(v.roleArt))
    for i,b in ipairs(p.roles) do
        b:highlight(i==B.index)
        local file=roleFile(i)
        if file and b.icon:SetTexture(file)~=false then b.icon:Show() else b.icon:Hide() end
    end
    if not B.rows then return end
    B.summary=F.group.duty(B.rows,v.low)
    for i,b in ipairs(p.roles) do
        local a=B.summary[i]
        b.count:SetText(a.count.." / "..#B.rows)
        b.detail:SetText(T("Known").."  "..a.known.."     "..T("Low").."  "..(v.low>0 and a.low or "—")..
            "     "..T("Offline").."  "..a.offline.."     "..T("Dead").."  "..a.dead)
        if a.count>0 then
            b.bar:SetWidth(369*a.count/#B.rows) U.paint(b.bar,B.style.accent) b.bar:Show()
        else b.bar:Hide() end
    end
    local a=B.summary[B.index]
    p.title:SetText(T(roles[B.index]).."    /    "..a.count.."     ·     "..T("Unknown").."  "..a.unknown)
    if a.count>6 then p.next.caption:SetText(T("Next").."   "..B.page.." / "..math.ceil(a.count/6)) p.next:Show() else p.next:Hide() end
    for i,card in ipairs(p.cards) do
        local r=a.rows[(B.page-1)*6+i]
        if r then
            F.units.format(card,v,314,98,false,false,false)
            F.units.draw(card,r)
        else card.name:SetText("") card:Hide() end
    end
    p.note:SetText((B.sample and "Sample roster. " or "Snapshot at refresh. ")..
        "Select a role to inspect its members. Unknown counts exclude dead and offline players. Small or plain frames fall back to text.")
end
local function sample()
    local list={}
    local names={"Cedar","Mistral","Lyra","Dawn","Peregrine","Hazel","Flint","Gale","Ember","Iris","Jade","Sage","Ash","Reed","Frost","Vale"}
    for i,name in ipairs(names) do
        local n=i==16 and 4 or i<=2 and 1 or i<=8 and 2 or 3
        local hp=({.96,.89,.62,.37,.98,.71,.84,.54,.91,.68,.22,.74,.87,.66,.59,.77})[i]
        list[i]={name=name,role=tokens[n],hp=hp,power=1-i*.035,value=hp*100,maximum=100,
            state=i==12 and "Dead" or i==14 and "Offline" or nil,class=({"PALADIN","DRUID","PRIEST","SHAMAN"})[(i-1)%4+1]}
    end
    return list
end
B.sampleData=sample
-- Both roster views share a bounded reader and own their cancellation events.
function B.read(state,job,panel,abort,done,groups)
    local ids={}
    local raid=C.get(IsInRaid)==true
    if raid then
        local count=C.number(GetNumGroupMembers)
        if not count or count<1 or count>40 or count%1~=0 then return abort("Raid size unavailable.") end
        for i=1,count do ids[i]="raid"..i end
    else
        ids[1]="player"
        for i=1,4 do if C.get(UnitExists,"party"..i)==true then ids[#ids+1]="party"..i end end
    end
    local list={}
    state.scan=list state.watched={}
    for _,token in ipairs(ids) do state.watched[token]=true end
    local function batch()
        if state.scan~=list then return end
        if C.locked() then return abort() end
        for i=#list+1,math.min(#ids,#list+8) do
            local unit=ids[i]
            local r={name=T("Unknown")}
            if C.get(UnitExists,unit)==true then
                r=F.units.read(unit,state.work.values)
                if not F.current.roles then r.role=C.get(UnitGroupRolesAssigned,unit) end
                r.class=F.vitality.class(unit)
            end
            if groups then
                r.order=i
                if raid then r.group=F.group.subgroup(i) else r.group=1 end
            end
            list[i]=r
        end
        if #list<#ids then
            panel.note:SetText(T("Snapshot").."    "..#list.." / "..#ids)
            if not R.schedule(job,"read",2,batch) then abort("Queue busy. Refresh to try again.") end
        else
            state.scan=nil state.rows=list
            done()
        end
    end
    batch()
end
refresh=function()
    clear() B.page=1 draw()
    if B.sample then B.rows=sample() draw() return end
    B.read(B,owner,p,clear,function()
        local list=B.rows
        if not F.group.duty(list,0)[B.index].rows[1] then
            B.index=4
            for i,t in ipairs(tokens) do if list[1].role==t then B.index=i break end end
        end
        draw()
    end)
end
local function build()
    p=U.panel(1136,688) B.panel=p
    F.art.heading(p,324,T("Role overview"),"masthead")
    p.source=U.button(p,350,16,131,44,"",function() B.sample=not B.sample refresh() end)
    p.refresh=U.button(p,492,16,137,44,T("Refresh"),refresh)
    p.labels=U.button(p,640,16,232,44,"",function() S.next(B.work,"roles") draw() end)
    p.art=U.button(p,883,16,229,44,"",function() S.next(B.work,"roleArt") draw() end)
    p.roles,p.cards={},{}
    U.label(p,25,84,396,53,T("Role distribution"),"section",muted)
    p.title=U.label(p,454,84,492,53,"","subhead")
    p.next=U.button(p,949,87,163,43,"",function() B.page=B.page%math.ceil(B.summary[B.index].count/6)+1 draw() end)
    for i,name in ipairs(roles) do
        local b=U.button(p,24,146+(i-1)*98,400,90,"",function(self) B.index,B.page=self.i,1 draw() end)
        b.i=i b.icon=b:CreateTexture(nil,"ARTWORK") W.move(b.icon,b,12,8) b.icon:SetSize(36,36)
        U.label(b,60,5,204,41,T(name),"subhead")
        b.count=U.label(b,255,6,130,39,"","subhead",amber,"RIGHT")
        b.detail=U.label(b,15,42,369,35,"","label",muted)
        b.bar=U.rect(b,15,79,1,3,amber,"ARTWORK") p.roles[i]=b
    end
    for i=1,6 do
        local card=F.units.card(p)
        W.move(card,p,454+340*((i-1)%2),146+132*math.floor((i-1)/2))
        p.cards[i]=card
    end
    p.note=U.label(p,24,541,1086,56,"","copy",muted)
    p.cancel=U.button(p,24,615,154,48,T("Cancel"),function() W.back("Layout") end)
    p.triage=U.button(p,190,615,216,48,T("Raid health"),function() W.open(W.hub,F.triage,B.sample and "" or "live") end)
    p.review=U.previewButton(p,888,615,224,48,T("Review"),function()
        for _,k in ipairs({"roles","roleArt"}) do S.edit(W.hub.draft,k,B.work.values[k]) end
        W.back("Review")
    end)
end
owner=R.register("RoleOverview",{wanted=function() return W.active==B end,start=function(o)
    for _,ev in ipairs({"GROUP_ROSTER_UPDATE","PLAYER_ROLES_ASSIGNED","PLAYER_ENTERING_WORLD","UNIT_NAME_UPDATE","UNIT_CONNECTION"}) do
        R.on(o,ev,function(event,unit)
            if B.sample or not B.watched then return end
            if (event=="UNIT_NAME_UPDATE" or event=="UNIT_CONNECTION") and not C.hidden(unit) and unit and not B.watched[unit] then return end
            clear()
        end)
    end
end})
function B.open(hub,args)
    if not p then build() end
    B.sample,B.work,B.index=args~="live",F.copy(hub.draft),2
    B.style=F.style.forView(S.effective(B.work.values))
    F.art.panel(p,B.style) assert(R.start(owner)) refresh()
end
function B.release() R.stop(owner,"Dormant") clear("") B.work,B.style=nil,nil end
