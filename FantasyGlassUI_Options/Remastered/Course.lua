local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.course=B
local p,owner,draw,refresh
local field=F.field
local function stage()
    for _,key in ipairs({"routeGuide","routeRadius"}) do S.edit(W.hub.draft,key,B.work.values[key]) end
end
local function position()
    local a=B.route
    p.dot:Hide() p.done:Hide()
    if not a or not a.point then p.location:SetText(a and T("Route complete") or "—") p.delta:SetText("") return end
    local status,near,dx,dy=field.course(a,B.work.values.routeRadius)
    p.location:SetText(status)
    p.delta:SetText(dx and string.format("X  %+.2f     /     Y  %+.2f",100*dx,100*dy) or "")
    if dx then
        local len=math.sqrt(dx*dx+dy*dy)
        local scale=len>.0005 and 116/len or 0
        W.move(p.dot,p,211+dx*scale,290+dy*scale)
        p.dot:Show()
        if near then p.done:Show() end
    end
end
draw=function()
    local a,v=B.route,B.work.values
    p.enable.caption:SetText(T("Field panel").."   "..S.display("routeGuide",v.routeGuide))
    p.enable:highlight(v.routeGuide)
    p.radius.caption:SetText(T("Arrival radius").."   "..S.display("routeRadius",v.routeRadius))
    p.title:SetText(a and (T("Visited").."    "..(a.index-1).." / "..#a.plan) or T("Route progress"))
    for i,b in ipairs(p.rows) do
        local r=a and a.plan[a.index+i-1]
        if r then
            b.title:SetText((a.index+i-1).."    "..r.name)
            b.coords:SetText(F.travel.coordinates(r))
            b:Show()
        else b:Hide() b.title:SetText("") b.coords:SetText("") end
    end
    if a and a.index>1 then p.undo:Show() else p.undo:Hide() end
    p.note:SetText(B.reason or "North is up. Percentages use map coordinates. Mark visited advances the route manually. The personal pin stays unchanged.")
    position()
end
refresh=function()
    B.route,B.reason=field.route(true)
    draw()
end
local function change(op)
    local a=B.route
    if not a then return end
    if op=="done" then
        local _,near=field.course(a,B.work.values.routeRadius)
        if not near then position() return end
    end
    local nextIndex,why=P.providers.Planner.advance(a.plan,a.index,op)
    refresh()
    if not nextIndex then p.note:SetText(why) end
end
local function build()
    p=U.panel(1120,684) B.panel=p
    F.art.heading(p,356,T("Route guide"),"masthead")
    p.enable=U.button(p,379,16,215,44,"",function() S.next(B.work,"routeGuide") draw() end)
    p.radius=U.button(p,605,16,219,44,"",function() S.next(B.work,"routeRadius") draw() end)
    p.refresh=U.button(p,835,16,128,44,T("Refresh"),refresh)
    p.cancel=U.button(p,974,16,122,44,T("Cancel"),function() W.back("Field") end)
    U.label(p,28,92,386,38,T("Direction"),"headline",muted,"CENTER")
    U.rect(p,82,299,278,1,muted,"BORDER")
    U.rect(p,220,162,1,276,muted,"BORDER")
    for _,d in ipairs({{"N",201,131},{"W",37,282},{"E",365,282},{"S",201,435}}) do
        U.label(p,d[2],d[3],40,33,d[1],"subhead",muted,"CENTER")
    end
    p.dot=U.box(p,nil,nil,18,18)
    U.rect(p.dot,0,0,18,18,{.04,.07,.09})
    U.rect(p.dot,3,3,12,12,amber,"OVERLAY")
    p.location=U.label(p,24,477,396,45,"","banner",amber,"CENTER")
    p.delta=U.label(p,24,522,396,38,"","copy",muted,"CENTER")
    p.floors=U.button(p,696,87,161,46,T("Map floors"),function() stage() W.open(W.hub,F.floors,"plan") end)
    p.title=U.label(p,459,87,230,47,"","banner")
    p.route=U.button(p,869,87,227,46,T("Route progress"),function() stage() W.open(W.hub,F.itinerary) end)
    p.rows={}
    for i=1,5 do
        local b=U.box(p,nil,nil,637,62)
        W.move(b,p,459,149+(i-1)*70)
        U.rect(b,0,0,637,62,{.022,.049,.077})
        b.title=U.label(b,14,1,611,31,"","subhead",i==1 and amber or nil)
        b.coords=U.label(b,14,31,611,27,"","lead",muted)
        p.rows[i]=b
    end
    p.done=U.button(p,459,513,243,47,T("Mark visited"),function() change("done") end)
    p.undo=U.button(p,714,513,156,47,T("Undo"),function() change("undo") end)
    p.review=U.previewButton(p,882,513,214,47,T("Review"),function() stage() W.back("Review") end)
    p.note=U.label(p,24,583,1072,70,"","copy",muted)
end
owner=R.register("Course",{wanted=function() return W.active==B end,start=function(o)
    for _,ev in ipairs({"@route","@progress","PLAYER_ENTERING_WORLD","ZONE_CHANGED_NEW_AREA"}) do R.on(o,ev,refresh) end
    local elapsed=0
    p:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed>=1 then elapsed=0 position() end
    end)
end,stop=function() p:SetScript("OnUpdate",nil) end})
function B.open(hub)
    if not p then build() end
    B.work=F.copy(hub.draft)
    local v=S.effective(B.work.values)
    local s=F.style.forView(v)
    F.art.panel(p,s)
    F.art.layer(p,"rose",s.rims and "Interface\\AddOns\\FantasyGlassUI\\Compass\\"..v.design:lower():gsub(" ","_"),92,171,256,256,1,"ARTWORK")
    assert(R.start(owner)) refresh()
end
function B.release()
    R.stop(owner,"Dormant")
    B.route,B.work=nil,nil
    for _,b in ipairs(p.rows) do b.title:SetText("") b.coords:SetText("") end
end
