local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,C,P,J=F.workspace,F.ui,F.T,F.client,F.providers,F.journal
local A={}
local owner
F.atlas=A
local p,draw
local function route()
    if not A.planner then return {} end
    local list=P.data("Planner")
    if list and A.planner.valid(list) then return list end
end
local function destinations()
    if A.mode=="Planner" then return route() end
    local j=J.get()
    if not j then return end
    local places={}
    for i,x in ipairs(j.places or {}) do places[i]={map=x.map,x=x.x,y=x.y,name=x.label,source=x.source} end
    return places
end
local function same(a,b)
    if a==nil or b==nil then return a==b end
    return a.map==b.map and a.x==b.x and a.y==b.y and (a.label or a.name)==(b.label or b.name)
end
local function reset()
    A.pending=nil
    p.pin.caption:SetText(T("Use as pin"))
end
local function pin()
    if C.locked() or not A.selected then return end
    local list=destinations()
    local j,current=J.get()
    local point=list and list[A.index]
    if not j or not same(point,A.selected) or F.character~=C.character() or
        (A.pending and not same(A.pending.pin,j.pin)) then
        draw()
        p.tip:SetText("Pin or route changed. Review the selection again.")
        return
    end
    if not A.pending then
        A.pending={pin=F.copy(j.pin)}
        p.pin.caption:SetText(T("Confirm pin"))
        p.tip:SetText("Replace the personal pin with "..point.name.."? The source stays unchanged.")
        return
    end
    local copy=F.copy(j)
    copy.pin={label=point.name,map=point.map,x=point.x,y=point.y}
    local ok,why=F.store.putJournal(copy,current)
    draw()
    p.tip:SetText(ok and "Personal pin updated." or why)
end
local function move(dot,map,point)
    dot:Hide()
    if point and map and point.map==map then
        W.move(dot,p.chart,12+point.x*416-dot:GetWidth()/2,12+point.y*336-dot:GetHeight()/2)
        dot:Show()
    end
end
-- Merge nearby markers in chart space. The player and current selection
-- retain independent shapes. The list can always select a particular stop.
local function markers(activeMap,routeList,j,v)
    local groups={}
    local function add(point,isPlace)
        if point.map~=activeMap then return end
        for _,g in ipairs(groups) do
            if math.abs(g.x-point.x)*416<20 and math.abs(g.y-point.y)*336<20 then
                g.count=g.count+1
                return
            end
        end
        groups[#groups+1]={map=point.map,x=point.x,y=point.y,count=1,place=isPlace}
    end
    if v.mapPlaces then for _,point in ipairs(j and j.places or {}) do add(point,true) end end
    if v.mapStops then for _,point in ipairs(routeList or {}) do add(point,false) end end
    for i,dot in ipairs(p.dots) do
        local g=groups[i]
        if g then dot:SetSize(g.count>1 and 10 or 6,g.count>1 and 10 or 6) end
        move(dot,activeMap,g)
        local name=p.labels[i]
        name:Hide()
        if g then
            U.paint(dot,g.place and {1,.73,.37} or {.56,.77,1})
            if v.mapLabels then
                name:SetText(g.count>1 and ("×"..g.count) or g.place and "P" or "R")
                W.move(name,p.chart,math.min(407,20+g.x*416),math.max(0,g.y*336-3))
                name:Show()
            end
        end
    end
    A.clusters=groups
end
-- Only adjacent stops in route order on the selected map are joined.
-- Dots display coordinate differences, never pathfinding or terrain.
local function legs(activeMap,v)
    local count=0
    local function line(a,b,colour)
        if not a or not b or a.map~=activeMap or b.map~=activeMap then return end
        local x,y=(b.x-a.x)*416,(b.y-a.y)*336
        local steps=math.min(24,math.floor(math.sqrt(x*x+y*y)/10))
        for i=1,steps-1 do
            count=count+1
            local dot=p.legs[count] or U.rect(p.chart,0,0,3,3,colour,"BORDER")
            p.legs[count]=dot
            U.paint(dot,colour)
            W.move(dot,p.chart,11+a.x*416+x*i/steps,11+a.y*336+y*i/steps)
            dot:Show()
        end
    end
    local t=A.mode=="Planner" and v.mapStops and route()
    if t and t[A.index] then
        line(t[A.index-1],t[A.index],{.51,.57,.71})
        line(t[A.index],t[A.index+1],{.48,.93,.89})
        p.tip:SetText(A.planner.leg(t,A.index))
    end
    for i=count+1,#p.legs do p.legs[i]:Hide() end
end
draw=function()
    reset()
    local map,x,y=C.position()
    local j=J.get()
    local list=destinations()
    local v=W.hub.draft.values
    local total=list and #list or 0
    A.index=math.min(math.max(A.index,1),math.max(1,total))
    A.selected=list and F.copy(list[A.index])
    local enabled=A.mode=="Places" and v.mapPlaces or A.mode=="Planner" and v.mapStops
    local activeMap=not A.home and enabled and A.selected and A.selected.map or map or (j and j.pin and j.pin.map)
    for k,b in pairs(p.layers) do b:highlight(v[k]) end
    p.mode.caption:SetText(T(A.mode).."    ›")
    p.home:highlight(A.home)
    p.map:SetText(activeMap and F.travel.area(activeMap) or "No map available")
    markers(activeMap,route(),j,v)
    move(p.here,activeMap,{map=map,x=x,y=y})
    move(p.goal,activeMap,v.mapPin and j and j.pin)
    move(p.chosen,activeMap,enabled and A.selected)
    local s=F.field.here()
    p.location:SetText((s or "Position unavailable").."\n"..J.pin(j)..(j and j.pin and "\n"..F.field.direction(j) or ""))
    p.step:SetText(J.step(j))
    local q=A.selected
    p.detail:SetText(q and string.format("%d / %d   ·   %s\nMap %d    %.1f, %.1f",A.index,total,q.name,q.map,100*q.x,100*q.y)
        or not list and "Route unavailable." or A.planner and "No saved stops." or "Optional route · Load Planner to inspect stops.")
    if q then p.detail:SetText(p.detail:GetText().."\n"..F.field.direction({pin=q}):gsub("Pin on map","Stop on map")) end
    for _,b in ipairs({p.previous,p.next,p.pin}) do if q then b:Show() else b:Hide() end end
    if A.planner then p.load:Hide() p.sections:Show() else p.load:Show() p.sections:Hide() end
    if q and A.mode=="Planner" then p.keep:Show() else p.keep:Hide() end
    if not q and A.mode=="Places" then p.detail:SetText("Use the travel journal to add personal places.") end
    p.tip:SetText("Snapshot    /    P = place    R = route    × = cluster. Refresh after moving.")
    legs(activeMap,v)
end
local function build()
    p=U.panel(962,678)
    A.panel=p
    F.art.heading(p,259,T("Navigation"),"feature")
    p.journal=U.button(p,285,16,156,42,T("Travel journal"),function() W.open(W.hub,F.journey,"Places") end)
    p.compass=U.button(p,570,16,123,42,T("Compass"),function() W.open(W.hub,F.compass) end)
    p.home=U.button(p,451,16,110,42,T("My map"),function() A.home=not A.home draw() end)
    p.refresh=U.button(p,702,16,111,42,T("Refresh"),draw)
    p.back=U.button(p,822,16,116,42,T("Back"),function() W.back("Field") end)
    p.map=U.label(p,24,74,440,34,"","copy")
    local c=U.box(p,24,116,440,360)
    p.chart=c
    U.rect(c,0,0,440,360,{.01,.026,.052})
    for i=0,8 do
        U.rect(c,12+i*52,12,1,336,{.062,.13,.19},"BORDER")
        U.rect(c,12,12+i*42,416,1,{.062,.13,.19},"BORDER")
    end
    p.dots,p.labels,p.legs={},{},{}
    for i=1,80 do
        p.dots[i]=U.rect(c,0,0,6,6,{.48,.7,.84},"ARTWORK")
        p.labels[i]=U.label(c,0,0,32,20,"","small",{.84,.92,1})
    end
    p.chosen=W.art(c,"ring",0,0,26,26,{1,1,1})
    p.goal=W.art(c,"gem_diamond",0,0,20,20,{1,.74,.28})
    p.here=U.rect(c,0,0,8,8,{.29,1,.87},"OVERLAY")
    U.label(p,24,480,440,46,"Square   You       Diamond   Pin       Ring   Selection","lead")
    U.label(p,496,76,430,30,T("Position"),"copy",{.61,.86,1})
    p.location=U.label(p,496,110,432,112,"","copy")
    U.label(p,496,222,430,32,T("Journal"),"copy",{.61,.86,1})
    p.step=U.label(p,496,254,432,78,"","copy")
    p.mode=U.button(p,496,322,202,40,"",function()
        A.mode=A.mode=="Planner" and "Places" or "Planner"
        A.index,A.home=1,false
        draw()
    end)
    p.keep=U.button(p,708,322,224,40,T("Save stop"),function()
        local list=route()
        if list and A.selected and same(list[A.index],A.selected) then W.open(W.hub,F.journey,F.copy(A.selected))
        else draw() p.tip:SetText(T("Route changed. Review the latest stop.")) end
    end)
    p.detail=U.label(p,496,366,432,84,"","copy")
    p.previous=U.button(p,496,464,126,48,T("Previous"),function() A.index=A.index-1 draw() end)
    p.next=U.button(p,632,464,118,48,T("Next"),function() A.index=A.index+1 draw() end)
    p.pin=U.button(p,760,464,172,48,T("Use as pin"),pin)
    p.sections=U.button(p,24,531,174,42,T("Route sections"),function() W.open(W.hub,F.sections) end)
    p.load=U.button(p,24,531,174,42,T("Load Planner"),function()
        local pack,why=P.require("Planner")
        A.planner=pack
        if pack then A.mode,A.index,A.home="Planner",1,false end
        draw()
        if not pack then p.tip:SetText(why) end
    end)
    p.layers={}
    for i,k in ipairs({"mapPlaces","mapStops","mapPin","mapLabels"}) do
        local key=k
        p.layers[k]=U.button(p,24+(i-1)*180,602,172,48,T(F.settings.fields[k].label),function()
            F.settings.next(W.hub.draft,key)
            draw()
            p.tip:SetText("Layer preview. Use Review to save in the Hub.")
        end)
    end
    p.review=U.button(p,744,602,188,48,T("Review"),function() W.back("Review") end)
    p.tip=U.label(p,212,526,720,60,"","lead",{.72,.9,1})
end
owner=F.runtime.register("MapView",{
    wanted=function() return W.active==A end,
    start=function(o)
        F.runtime.on(o,"@route",function()
            local hadStop=p.keep:IsVisible()
            draw()
            if hadStop then p.tip:SetText(T("Route changed. Review the latest stop.")) end
        end)
        F.runtime.on(o,"ZONE_CHANGED_NEW_AREA",draw)
        F.runtime.on(o,"PLAYER_ENTERING_WORLD",draw)
    end})
function A.open(hub)
    if not p then build() end
    local j=J.get()
    A.mode,A.home,A.index=j and j.places and #j.places>0 and "Places" or "Planner",false,1
    assert(F.runtime.start(owner))
    local s=F.style.forView(F.settings.effective(hub.draft.values))
    F.art.panel(p,s)
    draw()
end
function A.release()
    F.runtime.stop(owner,"Dormant")
    A.clusters=nil
    A.planner,A.pending,A.selected=nil,nil,nil
    for _,label in ipairs({p.location,p.detail,p.step,p.tip}) do label:SetText("") end
end
