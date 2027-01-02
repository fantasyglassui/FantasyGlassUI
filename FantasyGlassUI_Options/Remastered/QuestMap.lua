local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.questMap=B
local J=F.travel
local p,owner,draw,refresh
local function disarm()
    B.arm=nil p.pin.caption:SetText(T("Use as pin"))
end
local function clear(msg)
    R.cancel(owner,"favoriteLog")
    B.draft,B.maps,B.selected,B.entries=nil,nil,nil,nil
    disarm()
    for _,b in ipairs(p.rows) do b:Hide() b.row=nil b.name:SetText("") b.state:SetText("") end
    for _,a in ipairs(p.marks) do a:Hide() end
    for _,b in ipairs({p.pin,p.next,p.quest,p.here,p.level,p.page,p.cross}) do b:Hide() end
    p.name:SetText("") p.objective:SetText("") p.title:SetText("")
    p.note:SetText(msg or "")
end
local function stale() clear("Journal, zone or quest log changed. Refresh to compare again.") end
local function level(i)
    B.index=i B.page=1 B.selected=B.maps[i].rows[1] draw()
end
local function inspect()
    local r=B.selected
    if not r or r.quest.absent or not J.current(B.draft) then return stale() end
    local row=F.questWatch.quest(r.quest.slot)
    if not row or row.id~=r.place.questID then return stale() end
    W.open(W.hub,F.objectiveView,tostring(row.id))
end
local function pin()
    local r,d=B.selected,B.draft
    if not r or not J.current(d) then return stale() end
    if B.arm~=r then
        B.arm=r p.pin.caption:SetText(T("Confirm"))
        p.note:SetText("Use this saved location as your personal pin? It replaces the previous pin.") return
    end
    local q=r.place
    local dest=F.travel.new()
    if not dest or dest.ref~=d.ref then return stale() end
    dest.j.pin={map=q.map,x=q.x,y=q.y,label=q.label}
    dest.dirty=true
    local ok,why=J.commit(dest)
    if ok then refresh(q.map,q.questID) p.note:SetText("Saved personal pin. The route is unchanged.")
    else disarm() p.note:SetText(why) end
end
local function point(t,x,y,w)
    W.move(t,p.grid,14+math.floor(x*497)-w/2,14+math.floor(y*310)-w/2)
    t:Show()
end
draw=function()
    disarm()
    local a=B.maps[B.index]
    local pageCount=math.ceil(#a.rows/6)
    p.level.caption:SetText(T("Map").."    "..B.index.." / "..#B.maps)
    p.level:Show()
    if B.localIndex then p.here:Show() else p.here:Hide() end
    p.title:SetText(J.area(a.id).."     ·     "..#a.rows.." "..T("Bookmarks"))
    if pageCount>1 then p.next:Show() else p.next:Hide() end
    p.page:SetText(T("Page").."   "..B.page.." / "..pageCount) p.page:Show()
    local selected=B.selected
    for i,b in ipairs(p.rows) do
        local r=a.rows[6*(B.page-1)+i]
        b.row=r
        if r then
            b.name:SetText(r.number.."    "..r.place.label)
            b.state:SetText("#"..r.place.questID.."    ·    "..T(r.quest.state))
            b:highlight(r==selected) b:Show()
        else b:Hide() end
    end
    local mark=0
    for _,r in ipairs(a.rows) do
        if r~=selected then
            mark=mark+1
            local t=p.marks[mark]
            t.label:SetText(r.number) point(t,r.place.x,r.place.y,22)
        end
    end
    for i=mark+1,39 do p.marks[i]:Hide() end
    local t=p.marks[40]
    t.label:SetText(selected.number) point(t,selected.place.x,selected.place.y,26)
    if B.localIndex==B.index then point(p.cross,B.x,B.y,12) else p.cross:Hide() end
    local q=selected.quest
    local text=q.focus and q.focus.text or T(q.state)
    p.name:SetText(selected.place.label.."    /    "..J.coordinates(selected.place))
    p.objective:SetText(text)
    if q.absent then p.quest:Hide() else p.quest:Show() end
    p.pin:Show()
    p.note:SetText(B.reason or "Personal bookmarks only. North is up. The white cross is your position at refresh. Select overlapping points from the list.")
end
refresh=function(map,id)
    clear()
    local d=J.new()
    if not d then return clear("Journal unavailable.") end
    local groups,maps,ids={}, {}, {}
    for _,a in ipairs(d.j.places) do
        if a.source=="Quest" then
            local m=groups[a.map]
            if not m then
                m={id=a.map,rows={}} groups[a.map]=m maps[#maps+1]=m
            end
            ids[#ids+1]=a.questID
            m.rows[#m.rows+1]={number=#m.rows+1,place=a,order=#ids}
        end
    end
    if #ids==0 then return clear("No quest bookmarks. In Objectives, choose Mark here and save a point first.") end
    table.sort(maps,function(a,b) return a.id<b.id end)
    p.note:SetText("Reading quest log…")
    F.questWatch.start(owner,function(rows,why)
        if not J.current(d) then return stale() end
        local current,x,y=C.position()
        B.draft,B.maps,B.reason,B.localIndex=d,maps,why,nil
        local picked
        for i,m in ipairs(maps) do
            if current==m.id and x and y then B.localIndex,B.x,B.y=i,x,y end
            if map==m.id then picked=i end
            for _,r in ipairs(m.rows) do
                r.quest=rows and rows[r.order] or {state="Unknown",absent=true}
            end
        end
        level(picked or B.localIndex or 1)
        if id then
            for i,r in ipairs(B.maps[B.index].rows) do
                if r.place.questID==id then B.selected,B.page=r,math.ceil(i/6) draw() break end
            end
        end
    end,ids)
end
local function build()
    p=U.panel(1136,696) B.panel=p
    F.art.heading(p,327,T("Quest maps"),"masthead")
    p.level=U.button(p,351,16,181,44,"",function() level(B.index%#B.maps+1) end)
    p.here=U.button(p,543,16,194,44,T("Current map"),function() level(B.localIndex) end)
    p.refresh=U.button(p,748,16,191,44,T("Refresh"),function() refresh() end)
    p.back=U.button(p,950,16,162,44,T("Back"),function() W.back("Field") end)
    p.title=U.label(p,27,86,525,46,"","section")
    p.grid=U.box(p,25,143,525,338)
    U.rect(p.grid,0,0,525,338,{.014,.038,.065})
    for i=0,5 do
        U.rect(p.grid,14+i*99.4,14,1,310,{.057,.133,.17},"BORDER")
        U.rect(p.grid,14,14+i*62,497,1,{.057,.133,.17},"BORDER")
    end
    p.marks,p.rows={},{}
    for i=1,40 do
        local w=i==40 and 26 or 22
        local b=U.box(p.grid,nil,nil,w,w)
        U.rect(b,0,0,w,w,i==40 and amber or {.13,.32,.43},"ARTWORK")
        b.label=U.label(b,0,0,w,w,"","label",i==40 and {.04,.06,.08} or nil,"CENTER")
        p.marks[i]=b
    end
    p.cross=U.box(p.grid,nil,nil,12,12)
    U.rect(p.cross,5,0,2,12,{1,1,1},"OVERLAY") U.rect(p.cross,0,5,12,2,{1,1,1},"OVERLAY")
    p.name=U.label(p,25,490,525,56,"","entry",amber)
    p.objective=U.label(p,25,548,525,61,"","copy")
    for i=1,6 do
        local b=U.button(p,581,90+(i-1)*70,531,63,"",function(self) B.selected=self.row draw() end)
        b.name=U.label(b,16,2,496,33,"","entry") b.state=U.label(b,16,34,496,25,"","lead",muted)
        p.rows[i]=b
    end
    p.page=U.label(p,583,515,268,40,"","copy",muted)
    p.next=U.button(p,873,513,239,43,T("Next"),function()
        B.page=B.page%math.ceil(#B.maps[B.index].rows/6)+1
        B.selected=B.maps[B.index].rows[6*(B.page-1)+1] draw()
    end)
    p.pin=U.button(p,581,567,257,46,T("Use as pin"),pin)
    p.quest=U.button(p,850,567,262,46,T("Objective"),inspect)
    p.note=U.label(p,25,615,795,73,"","lead",muted)
    p.log=U.button(p,850,629,262,46,T("Objectives"),function() W.open(W.hub,F.objectiveView) end)
end
owner=R.register("QuestMap",{wanted=function() return W.active==B end,start=function(o)
    for _,ev in ipairs({"@journal","PLAYER_ENTERING_WORLD","ZONE_CHANGED_NEW_AREA","ZONE_CHANGED","ZONE_CHANGED_INDOORS","QUEST_LOG_UPDATE"}) do R.on(o,ev,stale) end
end})
function B.open(hub,args)
    if not p then build() end
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values))) assert(R.start(owner))
    refresh(tonumber(args))
end
function B.release() clear() R.stop(owner,"Dormant") end
