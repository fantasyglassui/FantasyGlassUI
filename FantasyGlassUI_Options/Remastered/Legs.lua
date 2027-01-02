local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.legs=B
local p,owner,refresh,draw
local function clear(msg)
    B.view,B.pack,B.selected,B.armed=nil,nil,nil,nil
    for _,r in ipairs(p.rows) do
        r:Hide() r.index=nil r.title:SetText("") r.sub:SetText("") r.stat:SetText("") r.fill:Hide()
    end
    for _,r in ipairs({p.done,p.next,p.current}) do r:Hide() end
    for _,r in ipairs({p.title,p.start,p.finish,p.here,p.range,p.status,p.distance}) do r:SetText("") end
    p.note:SetText(msg or "")
end
local function stale() clear("Route or progress changed. Refresh to inspect the current visit.") end
local function locate()
    local v=B.view
    if not v then return end
    if P.data("Planner")~=v.ref or not B.pack.sameRoute(v.ref,v.order) or B.pack.journey(v.ref)~=v.index then return stale() end
    local visit=v.visits[B.selected]
    local point=v.order[math.max(visit.first,v.index)]
    local active=v.active==B.selected
    if not active or not point then p.here:SetText(T(not v.active and "Route complete" or "Preview only")) return end
    local text=F.field.course({point=point},F.current.routeRadius)
    p.here:SetText(T("Current stop").."   #"..v.index.."    /    "..point.name.."\n"..text)
end
local function selectVisit(i)
    B.selected=i B.page=math.ceil(i/6) draw()
end
draw=function()
    B.armed=nil
    local v=B.view
    local list=v.visits
    local pages=math.ceil(#list/6)
    p.status:SetText(T("Map visits").."    "..#list.."     /     "..T("Visited").."    "..(v.index-1).." / "..#v.order)
    for i,r in ipairs(p.rows) do
        local index=(B.page-1)*6+i
        local visit=list[index]
        if visit then
            local size=visit.last-visit.first+1
            r.index=index r:Show() r:highlight(index==B.selected)
            r.title:SetText(index.."    /    "..F.travel.area(visit.map))
            r.sub:SetText("#"..visit.first.." – #"..visit.last.."    ·    "..visit.done.." / "..size)
            r.stat:SetText(T(v.active==index and "Current" or visit.done==size and "Visited" or "Upcoming"))
            if visit.done>0 then r.fill:SetWidth(480*visit.done/size) r.fill:Show() else r.fill:Hide() end
        else r.index=nil r:Hide() end
    end
    if pages>1 then p.next.caption:SetText(T("Next").."    "..B.page.." / "..pages) p.next:Show() else p.next:Hide() end
    if v.active and B.selected~=v.active then p.current:Show() else p.current:Hide() end
    local visit=list[B.selected]
    local a,b=v.order[visit.first],v.order[visit.last]
    p.title:SetText(F.travel.area(a.map).."    /    "..T("Visit").." "..B.selected)
    p.start:SetText(T("First stop").."   ·   "..a.name)
    p.finish:SetText(T("Last stop").."   ·   "..b.name)
    p.distance:SetText(T("Remaining length")..string.format("     %.3f   /   %.3f",visit.remaining,visit.length))
    p.range:SetText(v.order[visit.last+1] and T("Next map").."    /    "..F.travel.area(v.order[visit.last+1].map) or T("Final visit"))
    if B.selected==v.active then
        p.done:Show() p.done.caption:SetText(T("Mark visited").."    #"..v.index)
    else p.done:Hide() end
    p.note:SetText("Each return to a map is a separate visit. Length uses same-map coordinates between pending stops. Only a confirmed current stop can advance.")
    locate()
end
refresh=function()
    clear()
    local pack,why=P.require("Planner")
    if not pack then return clear(why) end
    local v,reason=pack.visits(P.data("Planner"))
    if not v then return clear(reason) end
    B.view,B.pack=v,pack
    selectVisit(v.active or #v.visits)
end
local function advance()
    local v=B.view
    if not v or not v.active or v.active~=B.selected then return end
    if not B.armed then B.armed=true p.done.caption:SetText(T("Confirm").."   #"..v.index) return end
    local index,why=B.pack.advanceVisit(v)
    if not index then return clear(why) end
    refresh()
end
local function build()
    p=U.panel(1136,688) B.panel=p
    F.art.heading(p,402,T("Route visits"),"masthead")
    p.refresh=U.button(p,431,16,145,44,T("Refresh"),refresh)
    p.progress=U.button(p,587,16,197,44,T("Route progress"),function() W.open(W.hub,F.itinerary) end)
    p.sort=U.button(p,795,16,178,44,T("Route order"),function() W.open(W.hub,F.reorder) end)
    p.back=U.button(p,984,16,128,44,T("Back"),function() W.back("Field") end)
    p.status=U.label(p,24,82,1060,52,"","section",muted)
    p.rows={}
    for i=1,6 do
        local b=U.button(p,24,145+(i-1)*67,506,62,"",function(self) selectVisit(self.index) end)
        b.title=U.label(b,14,1,353,31,"","entry")
        b.sub=U.label(b,14,30,330,27,"","label",muted)
        b.stat=U.label(b,366,0,125,60,"","lead",amber,"RIGHT")
        b.fill=U.rect(b,13,56,1,3,amber,"ARTWORK")
        p.rows[i]=b
    end
    U.rect(p,553,145,559,397,{.013,.025,.044})
    p.title=U.label(p,574,155,511,58,"","feature",amber)
    p.start=U.label(p,574,224,511,45,"","entry")
    p.finish=U.label(p,574,269,511,45,"","entry")
    p.distance=U.label(p,574,321,511,52,"","entry",muted)
    p.range=U.label(p,574,373,511,45,"","entry",muted)
    p.here=U.label(p,574,429,511,98,"","entry",amber)
    p.next=U.button(p,24,558,230,47,"",function()
        selectVisit((B.page%math.ceil(#B.view.visits/6))*6+1)
    end)
    p.current=U.button(p,266,558,264,47,T("Current stop"),function() selectVisit(B.view.active) end)
    p.done=U.button(p,553,558,559,47,"",advance)
    p.note=U.label(p,24,614,1088,57,"","copy",muted)
end
owner=R.register("VisitView",{wanted=function() return W.active==B end,start=function(o)
    for _,ev in ipairs({"@route","@progress","PLAYER_ENTERING_WORLD"}) do R.on(o,ev,stale) end
    R.on(o,"ZONE_CHANGED_NEW_AREA",function() if B.view then draw() end end)
    local elapsed=0
    p:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed>=1 then elapsed=0 locate() end
    end)
end,stop=function() p:SetScript("OnUpdate",nil) end})
function B.open(hub)
    if not p then build() end
    local s=F.style.forView(S.effective(hub.draft.values))
    F.art.panel(p,s)
    for _,r in ipairs(p.rows) do U.paint(r.fill,s.accent) end
    assert(R.start(owner)) refresh()
end
function B.release() R.stop(owner,"Dormant") clear() end
