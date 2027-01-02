local F=_G.FantasyGlassUI17
if not F then return end
local U,W,T,S,L,G,R,C=F.ui,F.workspace,F.T,F.settings,F.layout,F.group,F.runtime,F.client
local B={}
F.formation=B
local p,owner,draw
local roles={"TANK","HEALER","DAMAGER","DAMAGER","DAMAGER"}
local letters={TANK="T",HEALER="H",DAMAGER="D"}
local roleNames={TANK="Tank",HEALER="Healer",DAMAGER="Damage"}
local examples={"Mira","Tess","Rowan","Edda","Arin","Elio","Nova","Venn","Isla","Kian"}
local sizes={10,20,40,"Live"}
local controls={"raidOrder","groupSize","groupSignal","groupDetail","raidCues","raid"}
local muted={.69,.81,.91}
local function sample(n)
    local rows,groups,jobs={},{},{}
    B.roster,B.groups,B.jobs=rows,groups,jobs
    B.selected=nil
    for i=1,n do
        local group=math.ceil(i/5)
        local slot=(i-1)%5+1
        local job=roles[slot]
        if slot==1 and group>2 or slot==2 and group>6 then job="DAMAGER" end
        local state=i==17 and "Offline" or i==29 and "Dead" or nil
        rows[i]={name=examples[(i-1)%10+1].." "..group,role=job,state=state,
            hp=(i==2 and 41 or 57+(i*13)%44)/100,power=.65,notice=i==3 and "Star" or i==4 and "Waiting" or "Ready"}
        groups[i],jobs[i]=group,job
    end
end
local function observe()
    B.selected,B.roster,B.groups,B.jobs=nil,{},{},{}
    local n=C.number(GetNumGroupMembers)
    if C.get(IsInRaid)~=true or not n or n<1 or n>40 or n%1~=0 then
        B.note="No readable raid. Choose a sample or refresh after joining."
        return
    end
    B.note=nil
    for i=1,n do
        local unit="raid"..i
        local job=C.get(UnitGroupRolesAssigned,unit)
        local m={name=T("Unavailable"),notice=T("No reading")}
        if C.get(UnitExists,unit)==true then
            m=F.units.read(unit)
            m.notice=G.status(unit,B.draft.values.groupSignal)
        end
        m.role=job
        B.roster[i],B.groups[i],B.jobs[i]=m,G.subgroup(i),job
    end
end
local function changeSize(n)
    B.size,B.note=n,nil
    if n=="Live" then observe() else sample(n) end
    draw()
end
local function choose(k)
    local row=B.roster[k]
    if not row then return end
    B.selected=k
    for _,b in ipairs(p.cells) do b:highlight(b.index==k) end
    local info=T(row.notice or "")
    if B.size~="Live" and B.draft.values.groupSignal=="Healers" and row.role=="HEALER" then info=T("Power").." 65%" end
    if B.draft.values.groupSignal=="Health" then info=T(F.vitality.healthText(row,B.draft.values.low)) end
    p.detail:SetText(row.name.."    /    "..(letters[row.role] or "?").."    /    G"..(B.groups[k] or "?").."    /    "..
        T(F.vitality.label(row,"Percent")).."    "..info)
    if p.inspect:IsShown() then
        p.inspect.title:SetText(T(roleNames[row.role] or "Unknown").."    /    G"..(B.groups[k] or "?"))
        p.inspect.note:SetText(info)
        F.units.draw(p.inspect.card,row)
    end
end
draw=function()
    local v=S.effective(B.draft.values)
    local style=F.style.forView(v)
    local n=#B.roster
    for i,b in ipairs(p.sizes) do b:highlight(B.size==sizes[i]) end
    for i,k in ipairs(controls) do
        local b=p.options[i]
        b.caption:SetText(T(S.fields[k].label).."    /    "..T(S.display(k,B.draft.values[k])))
        b:highlight(B.draft.values[k]~=W.hub.draft.values[k])
    end
    local focused=p.focused and p.focused.index
    for _,b in ipairs(p.cells) do b.index=nil end
    for _,label in ipairs(p.rows) do label:SetText("") end
    local sw,sh=UIParent:GetWidth(),UIParent:GetHeight()
    local lead=v.hud and L.plan(v,sw,sh,0)
    local rect=L.roster(v,sw,sh,n,lead,B.groups)
    B.rect=rect
    local order=G.formation(n,v.raidOrder,B.groups,B.jobs)
    local count={TANK=0,HEALER=0,DAMAGER=0}
    local unreadable,low=0,0
    local band,col=0,0
    local lines=rect and rect.bands and #rect.bands or math.ceil(n/5)
    local compact=lines>4
    local step=compact and 56 or lines<=2 and 112 or 74
    local height=step-7
    local inspect=p.inspect
    inspect:Hide()
    inspect.card.name:SetText("")
    inspect.card.amount:SetText("")
    inspect.title:SetText("") inspect.note:SetText("")
    if n>0 and not compact then
        local top=lines<=2 and 378 or 438
        W.move(inspect,p,36,top)
        inspect:SetHeight(574-top)
        inspect.surface:SetHeight(574-top)
        local mid=math.floor((574-top)/2)
        W.move(inspect.card,inspect,298,mid-48)
        W.move(inspect.title,inspect,24,mid-36)
        W.move(inspect.note,inspect,24,mid+1)
        U.paint(inspect.surface,style.button,.51)
        U.paint(inspect.line,style.accent,.68)
        local copy=F.copy(v)
        copy.portraitStyle="Seal"
        F.units.format(inspect.card,copy,354,96,false,false,nil,nil,style)
        inspect:Show()
    end
    if n==0 then
        p.empty:SetText(T("Waiting for a roster"))
        p.empty:Show() p.retry:Show()
    else p.empty:Hide() p.retry:Hide() end
    for i,label in ipairs(p.rows) do
        W.move(label,p,29,132+(i-1)*step)
        label:SetHeight(height)
    end
    local returnFocus
    for pos,k in ipairs(order) do
        local m=B.roster[k]
        if count[m.role] then count[m.role]=count[m.role]+1 end
        local below=m.hp and not m.state and v.low>0 and m.hp<=v.low/100
        if not m.hp or m.state then unreadable=unreadable+1 elseif below then low=low+1 end
        local index=pos
        if rect and rect.bands then
            if pos==1 or B.groups[k]~=B.groups[order[pos-1]] then band,col=band+1,0 end
            col=col+1
            index=(band-1)*5+col
            p.rows[band]:SetText("G"..B.groups[k])
        else
            local line=math.ceil(pos/5)
            p.rows[line]:SetText(tostring((line-1)*5+1))
        end
        local b=p.cells[index]
        b.index=k
        if focused==k then returnFocus=b end
        local y=132+math.floor((index-1)/5)*step
        W.move(b,p,75+(index-1)%5*129,y)
        U.sizeButton(b,121,height)
        local cy=math.floor((height-49)/2)
        W.move(b.caption,b,4,cy)
        b.caption:SetHeight(23)
        W.move(b.value,b,5,cy+21)
        W.move(b.fill,b,5,height-6)
        b.caption:SetText((letters[m.role] or "?").."   "..m.name)
        b.value:SetText((below and T("Low").."   " or "")..T(F.vitality.label(m,"Percent")))
        if m.hp and m.hp>0 and not m.state then
            U.paint(b.fill,below and {1,.65,.28} or style.accent)
            b.fill:SetWidth(110*m.hp)
            b.fill:Show()
        else b.fill:Hide() end
        b:Show()
    end
    for _,b in ipairs(p.cells) do
        if not b.index then b:Hide() b.caption:SetText("") b.value:SetText("") b.fill:Hide() end
    end
    p.title:SetText(T(B.size=="Live" and "Raid snapshot" or "Sample roster").."    /    "..n)
    p.stats:SetText(T("Tanks").." "..count.TANK.."    "..T("Healers").." "..count.HEALER.."    "..T("Damage").." "..count.DAMAGER)
    p.numbers:SetText(T("Low").."  "..low.."     "..T("No health reading").."  "..unreadable)
    p.fit:SetText(rect and string.format("%d × %d    /    %s",rect.w,rect.h,
        rect.bands and T("Groups").." "..#rect.bands or T("Columns").." "..rect.columns)
        or n==0 and "" or T("No space at current scale"))
    p.tip:SetText(B.note and T(B.note) or rect and rect.adjustment and T(rect.adjustment) or
        T(v.raid and "Roster enabled" or "Roster off")..". "..T("Five across for inspection. Size shown for this display."))
    p.detail:SetText("")
    choose(B.selected or order[1])
    if returnFocus and p:IsVisible() then U.focus(p,returnFocus) end
end
local function build()
    p=U.panel(1120,692)
    B.panel=p
    F.art.heading(p,354,T("Raid formation"),"masthead")
    p.sizes,p.cells,p.rows,p.options={},{},{},{}
    for i,size in ipairs(sizes) do
        local n=size
        p.sizes[i]=U.button(p,421+(i-1)*122,16,112,44,T(tostring(n)),function() changeSize(n) end)
    end
    p.refresh=U.button(p,909,16,89,44,T("Refresh"),function() changeSize(B.size) end)
    p.health=U.button(p,1006,16,90,44,T("Health"),function()
        W.hub.draft.values=B.draft.values
        W.open(W.hub,F.healthView,B.size=="Live" and "live" or "sample")
    end)
    p.title=U.label(p,25,75,302,42,"","entry",muted)
    p.stats=U.label(p,330,75,393,42,"","lead",muted,"RIGHT")
    p.numbers=U.label(p,750,75,345,42,"","copy",muted)
    U.rect(p,24,122,702,466,{.012,.024,.046})
    local inspect=U.box(p,36,438,678,136)
    p.inspect=inspect
    inspect.surface=U.rect(inspect,0,0,678,136,muted)
    inspect.line=U.rect(inspect,0,0,678,1,muted,"BORDER")
    inspect.title=U.label(inspect,24,32,261,37,"","headline")
    inspect.note=U.label(inspect,24,69,261,40,"","copy",muted)
    inspect.card=F.units.card(inspect)
    inspect:Hide()
    p.empty=U.label(p,74,255,602,60,"","banner",muted,"CENTER")
    p.retry=U.button(p,273,342,204,46,T("Refresh"),function() changeSize("Live") end)
    p.empty:Hide() p.retry:Hide()
    for i=1,8 do
        local y=132+(i-1)*56
        p.rows[i]=U.label(p,29,y,41,50,"","lead",muted,"CENTER")
        for j=1,5 do
            local b=U.button(p,75+(j-1)*129,y,121,50,"",function(self) choose(self.index) end)
            b.caption:SetHeight(23)
            b.value=U.label(b,5,21,111,21,"","small",muted,"CENTER")
            b.fill=U.rect(b,5,43,110,3,{1,1,1},"ARTWORK")
            p.cells[#p.cells+1]=b
        end
    end
    for i,k in ipairs(controls) do
        local key=k
        p.options[i]=U.button(p,748,122+(i-1)*56,348,48,"",function()
            S.next(B.draft,key)
            if key=="groupSignal" then
                S.edit(B.draft,"groupDetail",true)
                if B.size=="Live" then observe() end
            end
            draw()
        end)
    end
    p.fit=U.label(p,750,469,344,44,"","section")
    p.tip=U.label(p,750,515,344,76,"","lead",muted)
    p.detail=U.label(p,26,595,449,88,"","copy")
    p.bands=U.button(p,484,611,212,48,T("Subgroup health"),function()
        W.hub.draft.values=B.draft.values
        W.open(W.hub,F.bandView,B.size=="Live" and "live" or "sample")
    end)
    p.cancel=U.button(p,706,611,160,48,T("Cancel"),function() W.back("Layout") end)
    p.review=U.previewButton(p,876,611,220,48,T("Review"),function()
        W.hub.draft.values=B.draft.values
        W.back("Review")
    end)
end
owner=R.register("Formation",{
    wanted=function() return W.active==B end,
    start=function(o)
        local function invalidate()
            if B.size~="Live" or #B.roster==0 then return end
            B.selected,B.roster,B.groups,B.jobs=nil,{},{},{}
            B.note="Roster changed. Refresh to inspect the new snapshot."
            draw()
        end
        for _,event in ipairs({"GROUP_ROSTER_UPDATE","PLAYER_ROLES_ASSIGNED","PLAYER_ENTERING_WORLD"}) do R.on(o,event,invalidate) end
        local function identityChanged(_,token)
            if B.size~="Live" or C.hidden(token) or type(token)~="string" then return end
            local index=tonumber(token:match("^raid(%d+)$"))
            if index and B.roster[index] then invalidate() end
        end
        for _,event in ipairs({"UNIT_NAME_UPDATE","UNIT_CONNECTION","UNIT_ENTERED_VEHICLE","UNIT_EXITED_VEHICLE"}) do
            R.on(o,event,identityChanged)
        end
    end})
function B.open(hub,section)
    if not p then build() end
    B.draft=F.copy(hub.draft)
    F.art.panel(p,F.style.forView(S.effective(B.draft.values)))
    assert(R.start(owner))
    changeSize(section=="live" and "Live" or tonumber(section)==40 and 40 or tonumber(section)==10 and 10 or 20)
end
function B.release()
    R.stop(owner,"Dormant")
    B.roster,B.groups,B.jobs,B.draft,B.rect,B.selected=nil,nil,nil,nil,nil,nil
    p.detail:SetText("")
    p.inspect:Hide()
    p.inspect.card.name:SetText("") p.inspect.card.amount:SetText("")
    p.inspect.title:SetText("") p.inspect.note:SetText("")
    for _,b in ipairs(p.cells) do b.index=nil b.caption:SetText("") b.value:SetText("") end
end
