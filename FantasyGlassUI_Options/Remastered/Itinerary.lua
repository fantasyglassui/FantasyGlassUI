local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.itinerary=B
local p,owner,refresh,draw
local function unarm()
    B.armed=nil
    p.pin.caption:SetText(T("Use as pin"))
    p.reset.caption:SetText(T("Reset"))
end
local function clear()
    unarm()
    B.track,B.plan,B.index,B.focus=nil,nil,nil,nil
    p.status:SetText("Route changed. Refresh to check the latest order.")
    p.note:SetText("") p.heading:SetText("") p.leg:SetText("") p.title:SetText("") p.page:SetText("")
    for _,b in ipairs({p.dot,p.fill,p.done,p.reset,p.next,p.undo,p.pin}) do b:Hide() end
    for _,b in ipairs(p.rows) do b:Hide() b.label:SetText("") b.coords:SetText("") end
end
local function locate()
    local point=B.plan and B.plan[B.focus]
    if not point then return end
    local h,dx,dy,d=F.field.vector(point,C.position())
    p.dot:Hide()
    if h then
        if math.max(math.abs(dx),math.abs(dy))>=.0005 then
            W.move(p.dot,p,216+100*dx/d,289+100*dy/d)
            p.dot:Show()
        end
        p.heading:SetText(string.format("%s    X %+.1f    Y %+.1f",h,100*dx,100*dy))
    else
        p.heading:SetText(F.travel.area(point.map))
    end
end
draw=function()
    unarm()
    local n,i=#B.plan,B.index
    p.status:SetText((i>n and T("Complete") or T("Current stop").." "..i).."    ·    "..(i-1).." / "..n.." "..T("Visited"))
    if i>1 then
        p.fill:SetWidth(595*(i-1)/n) p.fill:Show()
        p.undo:Show() p.reset:Show()
    else p.fill:Hide() p.undo:Hide() p.reset:Hide() end
    if i<=n then
        p.done.caption:SetText(T("Mark visited").."    #"..i)
        p.done:Show()
    else p.done:Hide() end
    local point=B.plan[B.focus]
    p.title:SetText("#"..B.focus.."    "..point.name)
    p.leg:SetText(B.track.leg(B.plan,B.focus))
    if point.map<=1e8 then p.pin:Show() else p.pin:Hide() end
    local pages=math.ceil(n/5)
    B.page=math.ceil(B.focus/5)
    p.page:SetText(B.page.." / "..pages)
    if pages>1 then p.next:Show() else p.next:Hide() end
    for j,b in ipairs(p.rows) do
        local k=(B.page-1)*5+j
        local r=B.plan[k]
        if r then
            b.index=k
            b.label:SetText(k.."    "..r.name)
            b.coords:SetText(F.travel.coordinates(r))
            b.tag:SetText(T(k<i and "Visited" or k==i and "Current" or "Later"))
            b:highlight(k==B.focus)
            b:Show()
        else b:Hide() end
    end
    p.note:SetText(B.focus~=i and i<=n and "Previewing another stop. Mark visited advances only the current stop." or "Directions use map axes. Progress changes only when you mark a stop.")
    locate()
end
refresh=function()
    clear()
    local pack,why=P.require("Planner")
    if not pack then p.status:SetText(why or "Planner unavailable.") return end
    local route=P.data("Planner")
    local index,reason=pack.journey(route)
    if not index then p.status:SetText(reason) return end
    B.track,B.plan,B.index,B.focus=pack,route,index,math.min(index,#route)
    draw()
end
local function change(op)
    if not B.plan then return end
    if op=="reset" and B.armed~="reset" then
        unarm() B.armed="reset" p.reset.caption:SetText(T("Confirm"))
        p.note:SetText("Restart this route from the first stop?") return
    end
    local index,why=B.track.advance(B.plan,B.index,op)
    if not index then clear() p.note:SetText(why) return end
    refresh()
end
local function pin()
    if not B.plan or P.data("Planner")~=B.plan or B.track.journey(B.plan)~=B.index then return clear() end
    if B.armed~="pin" then
        unarm() B.armed="pin" B.journal=F.travel.new()
        p.pin.caption:SetText(T("Confirm"))
        p.note:SetText("Replace your personal pin with the selected stop?") return
    end
    local d=B.journal
    if not F.travel.current(d) then clear() return end
    local r=B.plan[B.focus]
    d.j.pin={map=r.map,x=r.x,y=r.y,label=r.name}
    d.dirty=true
    local ok,why=F.travel.commit(d)
    unarm()
    p.note:SetText(ok and "Personal pin saved." or why)
end
local function build()
    p=U.panel(1100,680) B.panel=p
    F.art.heading(p,288,T("Route progress"),"masthead")
    p.visits=U.button(p,317,16,131,44,T("Map visits"),function() W.open(W.hub,F.legs) end)
    p.current=U.button(p,459,16,163,44,T("Current stop"),function()
        if B.plan then B.focus=math.min(B.index,#B.plan) draw() end
    end)
    p.refresh=U.button(p,633,16,144,44,T("Refresh"),refresh)
    p.compass=U.button(p,788,16,138,44,T("Compass"),function() W.open(W.hub,F.compass,"planner") end)
    p.back=U.button(p,937,16,139,44,T("Back"),function() W.back("Field") end)
    p.title=U.label(p,24,85,396,57,"","headline",nil,"CENTER")
    p.dot=U.rect(p,216,289,12,12,{1,.5,.11},"OVERLAY")
    U.label(p,193,143,58,24,"N","lead",muted,"CENTER")
    p.heading=U.label(p,24,427,396,44,"","section",amber,"CENTER")
    p.leg=U.label(p,24,477,396,74,"","lead",muted,"CENTER")
    p.pin=U.button(p,84,563,275,45,T("Use as pin"),pin)
    p.status=U.label(p,465,82,611,51,"","section")
    U.rect(p,465,139,595,5,{.11,.18,.25},"BORDER")
    p.fill=U.rect(p,465,139,1,5,muted,"ARTWORK")
    p.rows={}
    for j=1,5 do
        local b=U.button(p,465,162+(j-1)*68,611,60,"",function(self) B.focus=self.index draw() end)
        b.label=U.label(b,14,1,453,30,"","entry")
        b.coords=U.label(b,14,30,450,27,"","lead",muted)
        b.tag=U.label(b,464,1,131,58,"","copy",amber,"RIGHT")
        p.rows[j]=b
    end
    p.page=U.label(p,465,510,157,39,"","copy",muted)
    p.order=U.button(p,620,510,144,39,T("Route order"),function() W.open(W.hub,F.reorder) end)
    p.course=U.button(p,773,510,142,39,T("Route guide"),function() W.open(W.hub,F.course) end)
    p.next=U.button(p,924,510,152,39,T("Next"),function()
        B.focus=(B.page%math.ceil(#B.plan/5))*5+1 draw()
    end)
    p.done=U.button(p,465,563,268,45,"",function() change("done") end)
    p.done.helpText="Save the next stop for this character. Completed stops stay on the route."
    p.undo=U.button(p,744,563,160,45,T("Undo"),function() change("undo") end)
    p.reset=U.button(p,915,563,161,45,T("Reset"),function() change("reset") end)
    p.note=U.label(p,24,617,1052,44,"","copy",muted)
end
owner=R.register("Itinerary",{wanted=function() return W.active==B end,start=function(o)
    R.on(o,"@route",clear)
    R.on(o,"@progress",clear)
    R.on(o,"PLAYER_ENTERING_WORLD",clear)
    local dt=0
    p:SetScript("OnUpdate",function(_,elapsed)
        dt=dt+elapsed
        if dt>=.5 then dt=0 locate() end
    end)
end,stop=function() p:SetScript("OnUpdate",nil) end})
function B.open(hub)
    if not p then build() end
    local s=F.style.forView(S.effective(hub.draft.values))
    F.art.panel(p,s)
    F.art.layer(p,"rose",not s.clean and "Interface\\AddOns\\FantasyGlassUI\\Compass\\"..s.design:lower():gsub(" ","_"),94,167,256,256,1,"ARTWORK")
    U.paint(p.fill,s.accent)
    assert(R.start(owner))
    refresh()
end
function B.release() R.stop(owner,"Dormant") clear() B.journal=nil end
