local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.triage=B
local p,owner,draw,refresh
local names={TANK="Tank",HEALER="Healer",DAMAGER="Damage"}
local function clear(why)
    R.cancel(owner,"read")
    B.scan,B.rows,B.watched,B.sorted=nil,nil,nil,nil
    for _,b in ipairs(p.rows) do b:Hide() b.name:SetText("") end
    for _,b in ipairs(p.groups) do b:Hide() end
    p.next:Hide() p.count:SetText("")
    p.note:SetText(why or "Roster changed. Refresh to take another snapshot.")
end
local function rank(r)
    if r.state=="Offline" then return 4 end
    if r.state=="Dead" then return 3 end
    return r.hp or 2
end
local function selectGroup(b)
    B.group,B.page=b.index,1 draw()
end
draw=function()
    local v=B.work.values
    p.edge.caption:SetText(T("Health edge").."   /   "..S.display("raidEdge",v.raidEdge))
    p.low.caption:SetText(T("Low").."   /   "..(v.low>0 and v.low.."%" or T("Off")))
    p.source.caption:SetText(T(B.sample and "Sample" or "Live"))
    if not B.rows then return end
    local buckets={[0]=B.rows}
    for i=1,9 do buckets[i]={} end
    for _,r in ipairs(B.rows) do
        local group=buckets[r.group or 9]
        group[#group+1]=r
    end
    for i,b in ipairs(p.groups) do
        local group=buckets[i-1]
        if #group>0 then
            local stats=F.group.band(group,v.low)
            local lowest=F.group.bandText(stats,"Lowest",v.low)
            b.caption:SetText((i==1 and T("All") or i==10 and "G?" or "G"..(i-1)).."   "..lowest)
            b:highlight(B.group==i-1) b:Show()
        else b:Hide() end
    end
    local list={}
    for _,r in ipairs(buckets[B.group]) do list[#list+1]=r end
    table.sort(list,function(a,b)
        local x,y=rank(a),rank(b)
        return x<y or x==y and a.order<b.order
    end)
    B.sorted=list
    local t=F.group.band(list,v.low)
    local pages=math.ceil(#list/10)
    p.count:SetText(T("Low").."  "..(v.low>0 and t.low or "—").."     ·     "..T("Unknown").."  "..t.unknown..
        "     ·     "..T("Dead").."  "..t.dead.."     ·     "..T("Offline").."  "..t.offline)
    if pages>1 then p.next.caption:SetText(T("Next").."   "..B.page.." / "..pages) p.next:Show() else p.next:Hide() end
    for i,b in ipairs(p.rows) do
        local r=list[(B.page-1)*10+i]
        if r then
            local hp=not r.state and r.hp
            local low=hp and v.low>0 and hp<=v.low/100
            b.name:SetText("G"..(r.group or "?").."     "..r.name)
            b.role:SetText(T(names[r.role] or "Unassigned"))
            b.value:SetText(hp and ((low and "!  " or "")..math.floor(100*hp+.5).."%") or T(r.state or "Unknown"))
            if hp and hp>0 then
                b.fill:SetWidth(math.max(1,496*hp)) U.paint(b.fill,low and {1,.48,.32} or B.style.accent) b.fill:Show()
            else b.fill:Hide() end
            if v.raidEdge and low then b.edge:SetWidth(hp<=v.low/200 and 7 or 4) b.edge:Show() else b.edge:Hide() end
            b:Show()
        else b:Hide() b.name:SetText("") end
    end
    p.note:SetText((B.sample and "Sample roster. " or "Snapshot at refresh. ")..
        "Groups show the lowest readable health. * means incomplete. The optional raid edge widens at half the low threshold.")
end
refresh=function()
    clear("") B.group,B.page=0,1 draw()
    if B.sample then
        B.rows=F.duty.sampleData()
        for i,r in ipairs(B.rows) do r.order,r.group=i,(i-1)%4+1 end
        B.rows[7].hp=nil draw()
    else F.duty.read(B,owner,p,clear,draw,true) end
end
local function build()
    p=U.panel(1136,688) B.panel=p
    F.art.heading(p,312,T("Raid health"),"masthead")
    p.source=U.button(p,333,16,136,44,"",function() B.sample=not B.sample refresh() end)
    p.refresh=U.button(p,479,16,143,44,T("Refresh"),refresh)
    p.low=U.button(p,632,16,196,44,"",function() S.next(B.work,"low") draw() end)
    p.edge=U.button(p,838,16,274,44,"",function() S.next(B.work,"raidEdge") draw() end)
    p.groups,p.rows={},{}
    for i=1,10 do
        local b=U.button(p,24+(i-1)*109,88,103,43,"",selectGroup)
        b.index=i-1 p.groups[i]=b
    end
    p.count=U.label(p,24,136,844,46,"","entry",muted)
    p.next=U.button(p,884,139,228,40,"",function() B.page=B.page%math.ceil(#B.sorted/10)+1 draw() end)
    for i=1,10 do
        local b=U.box(p,24+552*math.floor((i-1)/5),189+71*((i-1)%5),536,64)
        U.rect(b,0,0,536,64,{.018,.033,.055})
        b.edge=U.rect(b,0,0,4,64,amber,"ARTWORK")
        b.name=U.label(b,20,3,226,40,"","subhead")
        b.role=U.label(b,250,3,134,40,"","copy",muted)
        b.value=U.label(b,386,3,130,40,"","subhead",amber,"RIGHT")
        U.rect(b,20,47,496,6,{.11,.16,.21},"BORDER")
        b.fill=U.rect(b,20,47,1,6,amber,"ARTWORK")
        p.rows[i]=b
    end
    p.note=U.label(p,24,545,1086,57,"","copy",muted)
    p.back=U.button(p,24,615,160,48,T("Cancel"),function() W.back("Layout") end)
    p.duty=U.button(p,196,615,225,48,T("Role overview"),function() W.open(W.hub,F.duty,B.sample and "" or "live") end)
    p.review=U.previewButton(p,888,615,224,48,T("Review"),function()
        for _,k in ipairs({"low","raidEdge"}) do S.edit(W.hub.draft,k,B.work.values[k]) end
        W.back("Review")
    end)
end
owner=R.register("RaidHealth",{wanted=function() return W.active==B end,start=function(o)
    for _,ev in ipairs({"GROUP_ROSTER_UPDATE","PLAYER_ROLES_ASSIGNED","PLAYER_ENTERING_WORLD","UNIT_NAME_UPDATE","UNIT_CONNECTION","UNIT_FLAGS"}) do
        R.on(o,ev,function(event,unit)
            if B.sample or not B.watched then return end
            if event:sub(1,5)=="UNIT_" and not C.hidden(unit) and unit and not B.watched[unit] then return end
            clear()
        end)
    end
end})
function B.open(hub,args)
    if not p then build() end
    B.sample,B.work=args~="live",F.copy(hub.draft)
    B.style=F.style.forView(S.effective(B.work.values))
    F.art.panel(p,B.style) assert(R.start(owner)) refresh()
end
function B.release() R.stop(owner,"Dormant") clear("") B.work,B.style=nil,nil end
