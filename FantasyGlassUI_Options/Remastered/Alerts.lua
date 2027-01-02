local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.alertView=B
local p,owner,draw,refresh
local G=F.group
local keys={"alertMode","groupDetail","low","alertRange","groupSignal"}
local function stage()
    for _,k in ipairs(keys) do S.edit(W.hub.draft,k,B.work.values[k]) end
end
local function clear()
    R.cancel(owner,"roster")
    B.list,B.shown=nil,nil
    for _,row in ipairs(p.rows) do row:Hide() row.name:SetText("") row.detail:SetText("") end
    p.next:Hide() p.count:SetText("")
    p.note:SetText("Roster information changed. Select Snapshot for a new reading.")
end
draw=function()
    local v=B.work.values
    for i,key in ipairs(keys) do p.keys[i].value:SetText(T(S.display(key,v[key]))) end
    p.sample:highlight(B.sample) p.live:highlight(not B.sample)
    p.filter:highlight(B.filtered)
    if not B.list then return end
    local shown,total={},0
    for _,m in ipairs(B.list) do
        m.condition=G.alert(m,v)
        if m.condition then total=total+1 end
        if m.condition or not B.filtered then shown[#shown+1]=m end
    end
    B.shown=shown
    local pages=math.max(1,math.ceil(#shown/7))
    B.page=math.min(pages,B.page)
    p.count:SetText(total.." / "..#B.list.."    "..T("Alerts").."       "..B.page.." / "..pages)
    if pages>1 then p.next:Show() else p.next:Hide() end
    for i,row in ipairs(p.rows) do
        local m=shown[(B.page-1)*7+i]
        if m then
            local details={}
            local function secondary(key)
                if key and key~=m.condition then details[#details+1]=T(key) end
            end
            if m.state then secondary(m.state)
            else
                if m.aggro then secondary("Aggro") end
                secondary(m.ready)
                if m.far then secondary("Far") end
                if m.hp and v.low>0 and m.hp<=v.low/100 then secondary("Low") end
            end
            row.name:SetText(m.name)
            row.detail:SetText(table.concat(details,"  /  "))
            row.hp:SetText(m.state and "—" or F.vitality.label(m,"Percent"))
            row.alert:SetText(m.condition and T(m.condition) or "—")
            G.alertArt(row.icon,m.condition,B.style.rims)
            row:Show()
        else row:Hide() row.name:SetText("") row.detail:SetText("") end
    end
    p.note:SetText(v.alertMode=="Off" and "Choose an alert priority to preview badges. The existing status remains in use while alerts are off." or
        not v.groupDetail and "Enable Group status to display alerts on active party and raid frames." or
        "Offline and dead take precedence. The chosen condition comes next. A dash means no readable alert.")
end
local function sample()
    return {{name="Rowan",hp=.27,aggro=true},{name="Isla",hp=.82,aggro=true},{name="Kian",hp=.65,ready="Waiting"},
        {name="Liora",hp=.53,far=true},{name="Tess",hp=.56,ready="Not ready"},{name="Orin",state="Offline"},
        {name="Dara",state="Dead"},{name="Mae",hp=1,ready="Ready"},{name="Edda",hp=.37,ready="Waiting",far=true},
        {name="Sorin",hp=.62},{name="Ari",hp=.8},{name="Cai"}}
end
refresh=function(demo)
    clear()
    B.sample,B.page=demo,1 draw()
    if demo then B.list=sample() draw() return end
    local raid=C.get(IsInRaid)==true
    local n=C.get(IsInGroup)==false and 1 or C.number(GetNumGroupMembers)
    if not n or n<1 or n%1~=0 or n>(raid and 40 or 5) then p.note:SetText("Roster unavailable.") return end
    local list={}
    local function batch()
        for i=#list+1,math.min(n,#list+8) do
            local token=raid and "raid"..i or i==1 and "player" or "party"..(i-1)
            if C.get(UnitExists,token)==true then list[i]=G.observe(token,F.units.read(token))
            else list[i]={name=T("Unknown")} end
        end
        if #list<n then
            if not R.schedule(owner,"roster",2,batch) then clear() end
        else B.list=list draw() end
    end
    p.note:SetText("Reading group…") batch()
end
local function build()
    p=U.panel(1136,682) B.panel=p
    F.art.heading(p,396,T("Group alerts"),"masthead")
    p.sample=U.button(p,422,16,131,44,T("Sample"),function() refresh(true) end)
    p.live=U.button(p,564,16,151,44,T("Snapshot"),function() refresh(false) end)
    p.filter=U.button(p,726,16,196,44,T("Alerts only"),function() B.filtered=not B.filtered B.page=1 draw() end)
    p.cancel=U.button(p,934,16,178,44,T("Cancel"),function() W.back("Layout") end)
    p.keys,p.rows={},{}
    U.label(p,24,84,392,46,T("Status priority"),"headline")
    p.count=U.label(p,447,84,653,46,"","section",muted)
    for i,k in ipairs(keys) do
        local b=U.button(p,24,145+(i-1)*67,391,57,"",function(self) S.next(B.work,self.key) draw() end)
        b.key=k
        U.label(b,14,0,218,57,T(S.fields[k].label),"copy")
        b.value=U.label(b,233,0,144,57,"","copy",amber,"RIGHT")
        p.keys[i]=b
    end
    p.health=U.button(p,24,496,391,49,T("Roster health"),function() stage() W.open(W.hub,F.healthView) end)
    for i=1,7 do
        local f=U.box(p,nil,nil,665,54)
        W.move(f,p,447,145+(i-1)*60)
        U.rect(f,0,0,665,54,{.021,.044,.077})
        f.icon=f:CreateTexture(nil,"ARTWORK") f.icon:SetSize(37,37) W.move(f.icon,f,10,8)
        f.name=U.label(f,60,1,150,52,"","entry")
        f.hp=U.label(f,209,1,71,52,"","copy",nil,"RIGHT")
        f.detail=U.label(f,298,1,214,52,"","lead",muted)
        f.alert=U.label(f,514,1,135,52,"","copy",amber,"RIGHT")
        p.rows[i]=f
    end
    p.note=U.label(p,24,580,679,74,"","copy",muted)
    p.next=U.button(p,728,593,142,48,T("Next"),function() B.page=B.page%math.ceil(#B.shown/7)+1 draw() end)
    p.review=U.previewButton(p,885,593,227,48,T("Review"),function() stage() W.back("Review") end)
end
owner=R.register("Alerts",{wanted=function() return W.active==B end,start=function(o)
    for _,ev in ipairs({"GROUP_ROSTER_UPDATE","PLAYER_ENTERING_WORLD","UNIT_HEALTH","UNIT_MAXHEALTH","UNIT_FLAGS",
        "UNIT_CONNECTION","UNIT_NAME_UPDATE","READY_CHECK","READY_CHECK_CONFIRM","READY_CHECK_FINISHED","UNIT_THREAT_SITUATION_UPDATE"}) do
        R.on(o,ev,function(_,u)
            if B.sample then return end
            if ev:sub(1,5)=="UNIT_" and not C.hidden(u) and type(u)=="string" and u~="player" and not u:match("^party%d+$") and not u:match("^raid%d+$") then return end
            clear()
        end)
    end
end})
function B.open(hub,args)
    if not p then build() end
    B.work,B.filtered=F.copy(hub.draft),false
    B.style=F.style.forView(S.effective(B.work.values))
    F.art.panel(p,B.style)
    assert(R.start(owner)) refresh(args~="live")
end
function B.release() clear() R.stop(owner,"Dormant") B.work=nil end
