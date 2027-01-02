local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client
local B={}
F.healthView=B
local V=F.vitality
local p,owner,draw
local muted={.71,.82,.92}
local keys={"healthTicks","low","groupSignal","groupDetail","forecast","shields"}
local function collect()
    local rows={}
    if B.sample then
        for i=1,20 do
            local hp=({.78,.37,.82,.21,.94,.55,.36,1,.17,.69})[(i-1)%10+1]
            rows[i]={id=i,name=({"Tess","Rowan","Isla","Mira","Dara","Cai","Edda","Kian","Seren","Arin"})[(i-1)%10+1].." "..math.ceil(i/5),
                role=({"TANK","HEALER","DAMAGER","DAMAGER","DAMAGER"})[(i-1)%5+1],group=math.ceil(i/5),hp=hp,
                maximum=50000,value=hp*50000,incoming=math.min(1-hp,(i%4)*.06),shield=(i%5)*.045}
        end
        rows[6].hp=nil rows[13].state="Offline" rows[19].state="Dead"
    else
        local raid=C.get(IsInRaid)==true
        local n=C.get(IsInGroup)==false and 1 or C.number(GetNumGroupMembers)
        if not n or n<1 or n%1~=0 or n>(raid and 40 or 5) then return {}, "Roster unavailable." end
        for i=1,n do
            local u=raid and "raid"..i or i==1 and "player" or "party"..(i-1)
            local m=C.get(UnitExists,u)==true and F.units.read(u) or {name=T("Unknown")}
            m.role=C.get(UnitGroupRolesAssigned,u)
            m.id,m.group=i,raid and F.group.subgroup(i) or nil
            rows[i]=m
        end
    end
    return rows
end
local function below(r)
    return not r.state and r.hp and B.work.values.low>0 and r.hp<=B.work.values.low/100
end
local function score(m)
    if m.state or not m.hp then return -1 end
    if B.sort=="Deficit" then return math.max(0,m.maximum-m.value) end
    return 1-m.hp
end
local function row(b,r,v,s)
    b:Show()
    local active=not r.state and r.hp~=nil
    local low=below(r)
    local colour=low and {1,.65,.31} or s.accent
    b.name:SetText((low and "!  " or "")..r.name)
    b.role:SetText((r.group and "G"..r.group.."   " or "")..(r.role or "—"))
    b.amount:SetText(V.label(r,"Percent"))
    b.loss:SetText(V.label(r,"Deficit"))
    local function segment(t,x,y,w,c)
        if active and w and w>0 then
            W.move(t,b,235+300*x,y) t:SetWidth(math.max(1,300*w)) U.paint(t,c) t:Show()
        else t:Hide() end
    end
    segment(b.hp,0,25,r.hp,colour)
    segment(b.incoming,r.hp,25,v.forecast and r.incoming,{.52,.97,.58})
    segment(b.shield,0,19,v.shields and r.shield,{.71,.84,1})
    V.ticks(b,v,300,235,25,12)
end
draw=function()
    local v=B.work.values
    local s=F.style.forView(S.effective(v))
    F.art.panel(p,s)
    local low,gaps,shown=0,0,{}
    for _,m in ipairs(B.data) do
        local unknown=m.state or not m.hp
        if below(m) then low=low+1 end
        if unknown then gaps=gaps+1 end
        if B.filter=="All" or B.filter=="Low" and below(m) or B.filter=="Unknown" and unknown or B.filter==m.role then
            shown[#shown+1]=m
        end
    end
    if B.sort~="Roster" then
        table.sort(shown,function(a,b)
            local x,y=score(a),score(b)
            if x~=y then return x>y end
            return a.id<b.id
        end)
    end
    B.shown=shown
    local pages=math.max(1,math.ceil(#shown/6))
    B.page=math.max(1,math.min(B.page,pages))
    p.page:SetText(B.page.." / "..pages)
    for i,b in ipairs(p.rows) do
        local m=shown[(B.page-1)*6+i]
        if m then row(b,m,v,s) else b:Hide() b.name:SetText("") b.role:SetText("") end
    end
    p.title:SetText(B.message or (#B.data.." members    /    "..low.." low    /    "..gaps.." without a reading    /    "..#shown.." shown"))
    p.sample:highlight(B.sample) p.live:highlight(not B.sample)
    p.filter.caption:SetText(T(B.filter)) p.sort.caption:SetText(T(B.sort))
    for i,key in ipairs(keys) do
        local b=p.fields[i]
        b.caption:SetText(T(S.fields[key].label).."   /   "..T(S.display(key,v[key])))
        b:highlight(v[key]~=W.hub.draft.values[key])
    end
end
local function refresh(sample)
    B.sample,B.page=sample,1
    B.data,B.message=collect()
    draw()
end
local function build()
    p=U.panel(1136,668)
    B.panel=p
    F.art.heading(p,368,T("Roster health"),"marquee")
    p.sample=U.button(p,399,16,122,44,T("Sample"),function() refresh(true) end)
    p.live=U.button(p,530,16,139,44,T("Snapshot"),function() refresh(false) end)
    p.filter=U.button(p,678,16,146,44,"",function()
        B.filter=({All="Low",Low="Unknown",Unknown="TANK",TANK="HEALER",HEALER="DAMAGER",DAMAGER="All"})[B.filter]
        B.page=1 draw()
    end)
    p.sort=U.button(p,833,16,131,44,"",function()
        B.sort=({Percent="Deficit",Deficit="Roster",Roster="Percent"})[B.sort]
        B.page=1 draw()
    end)
    p.back=U.button(p,973,16,139,44,T("Cancel"),function() W.back("Layout") end)
    p.title=U.label(p,24,74,741,43,"","entry",muted)
    U.label(p,803,74,310,43,T("Display settings"),"headline")
    for _,r in ipairs({{39,196,"Member"},{259,285,"Health"},{580,94,"Percent"},{675,112,"Deficit"}}) do
        U.label(p,r[1],114,r[2],35,T(r[3]),"lead",muted)
    end
    p.rows,p.fields={},{}
    for i=1,6 do
        local b=U.box(p,24,153+(i-1)*65,753,58)
        U.rect(b,0,0,753,58,{.018,.035,.06})
        b.name=U.label(b,15,2,208,31,"","copy")
        b.role=U.label(b,15,29,208,24,"","small",muted)
        b.amount=U.label(b,548,0,93,58,"","entry",nil,"CENTER")
        b.loss=U.label(b,638,0,98,58,"","copy",muted,"RIGHT")
        U.rect(b,235,25,300,12,{.13,.18,.25})
        b.hp=U.rect(b,235,25,1,12,muted,"ARTWORK")
        b.incoming=U.rect(b,235,25,1,12,muted,"ARTWORK")
        b.shield=U.rect(b,235,19,1,3,muted,"ARTWORK")
        p.rows[i]=b
    end
    for i,k in ipairs(keys) do
        local key=k
        p.fields[i]=U.button(p,804,124+(i-1)*60,308,51,"",function()
            S.next(B.work,key)
            if key=="groupSignal" then S.edit(B.work,"groupDetail",true) end
            draw()
        end)
    end
    U.label(p,806,481,302,81,"Green shows incoming heals. The upper line shows shields. Neither changes low-health counts.","lead",muted)
    p.prev=U.button(p,24,580,122,50,T("Previous"),function() B.page=B.page-1 draw() end)
    p.page=U.label(p,150,580,86,50,"","lead",nil,"CENTER")
    p.next=U.button(p,240,580,122,50,T("Next"),function() B.page=B.page+1 draw() end)
    p.vitality=U.button(p,453,580,270,50,T("Vitality studio"),function()
        for _,key in ipairs(keys) do S.edit(W.hub.draft,key,B.work.values[key]) end
        W.open(W.hub,F.vitalityStudio)
    end)
    p.review=U.previewButton(p,804,580,308,50,T("Review"),function()
        for _,key in ipairs(keys) do S.edit(W.hub.draft,key,B.work.values[key]) end
        W.back("Review")
    end)
end
owner=R.register("RosterHealth",{wanted=function() return W.active==B end,
    start=function(o)
        local function invalidate()
            if B.sample or #B.data==0 then return end
            B.data,B.message={},"Roster changed. Take a new snapshot."
            draw()
        end
        for _,ev in ipairs({"GROUP_ROSTER_UPDATE","PLAYER_ROLES_ASSIGNED","PLAYER_ENTERING_WORLD","UNIT_NAME_UPDATE"}) do R.on(o,ev,invalidate) end
    end})
function B.open(hub,args)
    if not p then build() end
    B.work,B.sort,B.filter=F.copy(hub.draft),"Percent","All"
    assert(R.start(owner))
    refresh(args~="live")
end
function B.release()
    R.stop(owner,"Dormant")
    B.work,B.data,B.shown=nil,nil,nil
    for _,b in ipairs(p.rows) do b.name:SetText("") b.role:SetText("") b.amount:SetText("") b.loss:SetText("") end
end
