local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.floors=B
local p,owner,draw,refresh
local J=F.travel
local function integer(n,lo,hi)
    return not C.hidden(n) and F.finite(n) and n>=lo and n<=hi and n%1==0
end
-- Only the group containing the requested map can supply floor labels.
-- Missing, secret or ambiguous membership leaves distinct numeric map IDs.
function B.group(id)
    local k=C.number(C.method(C_Map,"GetMapGroupID"),id)
    if not integer(k,1,2147483647) then return end
    local members=C.get(C.method(C_Map,"GetMapGroupMembersInfo"),k)
    if type(members)~="table" or getmetatable(members) then return end
    local levels={}
    for i=1,33 do
        local row=rawget(members,i)
        if C.hidden(row) then return end
        if row==nil then break end
        if i>32 or type(row)~="table" or getmetatable(row) then return end
        local map,level=rawget(row,"mapID"),rawget(row,"floorIndex")
        if not integer(map,1,2147483647) or not integer(level,-1000,1000) or levels[map] then return end
        levels[map]=level
    end
    if levels[id] then return levels end
end
local function position()
    local map,x,y=C.position()
    if map then return map,x,y end
    -- Some interiors identify the active map but expose no coordinates.
    local id=C.number(C.method(C_Map,"GetBestMapForUnit"),"player")
    if integer(id,1,2147483647) then return id end
end
local function label(id,levels)
    local info=C.get(C.method(C_Map,"GetMapInfo"),id)
    local name=type(info)=="table" and rawget(info,"name")
    local base=not C.hidden(name) and F.clean(name,96) and name or T("Map")
    return base.."  #"..id..(levels and levels[id] and "    ·    "..T("Floor").." "..levels[id] or "")
end
local function clear(reason)
    B.selected,B.levels,B.maps,B.route,B.draft,B.arm,B.copy,B.here=nil,nil,nil,nil,nil,nil,nil,nil
    for _,b in ipairs(p.rows) do b:Hide() b.row=nil b.title:SetText("") b.detail:SetText("") end
    for _,b in ipairs(p.marks) do b:Hide() end
    for _,b in ipairs({p.pin,p.next,p.map,p.cross}) do b:Hide() end
    p.current:SetText("") p.direction:SetText("") p.count:SetText("")
    p.note:SetText(reason or "")
end
local function stale()
    if B.maps then clear("Map, journal or route changed. Refresh before selecting a destination.") end
end
local function valid()
    if not J.current(B.draft) or position()~=B.here then return false end
    if not B.route then return true end
    return P.data("Planner")==B.route and B.provider.valid(B.route) and B.provider.sameRoute(B.route,B.copy)
end
local function pin()
    if not valid() then return stale() end
    local q=B.selected
    if B.arm~=q then
        B.arm=q p.pin.caption:SetText(T("Confirm"))
        p.note:SetText("Replace the personal pin with this location? The route and its progress stay unchanged.") return
    end
    local d=J.new()
    if not d or d.ref~=B.draft.ref then return stale() end
    d.j.pin={label=q.label,map=q.map,x=q.x,y=q.y} d.dirty=true
    local ok,why=J.commit(d)
    if ok then refresh(q.map) p.note:SetText("Personal pin saved.") else clear(why) end
end
local function move(t,x,y,w)
    W.move(t,p.grid,18+math.floor(478*x)-w/2,18+math.floor(301*y)-w/2) t:Show()
end
draw=function()
    if not valid() then return stale() end
    B.arm=nil p.pin.caption:SetText(T("Use as pin"))
    local m=B.maps[B.index]
    local here,x,y=position()
    local levels=B.hereLevels
    if not levels or not levels[m.id] then levels=B.group(m.id) end
    B.levels=levels
    p.current:SetText(here and label(here,B.hereLevels) or T("Position unknown"))
    p.map.caption:SetText(label(m.id,levels)) p.map:Show()
    local n=math.ceil(#m.rows/6)
    p.count:SetText(T("Map").."  "..B.index.." / "..#B.maps.."      ·      "..B.page.." / "..n)
    if n>1 then p.next:Show() else p.next:Hide() end
    for i,b in ipairs(p.rows) do
        local q=m.rows[i+(B.page-1)*6]
        b.row=q
        if q then
            b.title:SetText(q.index.."     "..q.label)
            b.detail:SetText(string.format("%.1f, %.1f",q.x*100,q.y*100).."     ·     "..T(q.from))
            b:highlight(q==B.selected) b:Show()
        else b:Hide() b.title:SetText("") b.detail:SetText("") end
    end
    for i,b in ipairs(p.marks) do
        local q=m.rows[i]
        if q then
            local selected=q==B.selected
            local size=selected and 16 or 8
            b:SetSize(size,size) U.paint(b,selected and amber or B.style.accent)
            move(b,q.x,q.y,size)
        else b:Hide() end
    end
    if here==m.id and x and y then move(p.cross,x,y,14) else p.cross:Hide() end
    local target=B.selected
    local bearing,_,_,distance=F.field.vector(target,here,x,y)
    if bearing then p.direction:SetText(bearing..string.format("    ·    %.1f%%",distance*100))
    elseif here==m.id then p.direction:SetText(T("Position unknown"))
    elseif B.hereLevels and B.hereLevels[m.id] then
        p.direction:SetText(T("Floor").."   "..B.hereLevels[here].."     >     "..B.hereLevels[m.id])
    else p.direction:SetText(T(here and "Different map" or "Position unknown")) end
    if target.map<=1e8 then p.pin:Show() else p.pin:Hide() end
    p.note:SetText("Select the map name to cycle destinations. The cross marks your position at refresh. Floor numbers come from the client. No path is inferred between maps.")
end
local function select(i)
    B.index,B.page,B.selected=i,1,B.maps[i].rows[1] draw()
end
refresh=function(want)
    clear()
    B.draft=J.new()
    p.source.caption:SetText(T(B.planner and "Planner" or "Saved places"))
    if not B.draft then return clear("Journal unavailable.") end
    local list=B.draft.j.places
    if B.planner then
        local api=P.require("Planner")
        if not api then return clear("Planner is unavailable. Choose saved places instead.") end
        local route=P.data("Planner")
        if not api.valid(route) then return clear("Planner route unavailable.") end
        B.provider,B.route,B.copy=api,route,F.copy(route)
        list=route
    end
    if #list==0 then return clear("No stops in this source. Try another source or add destinations first.") end
    B.here=position()
    B.hereLevels=B.here and B.group(B.here)
    B.maps={}
    local order,first={},1
    for i,q in ipairs(list) do
        if not order[q.map] then
            local n=#B.maps+1 order[q.map]=n B.maps[n]={id=q.map,rows={}}
            if q.map==(want or B.here) then first=n end
        end
        local rows=B.maps[order[q.map]].rows
        rows[#rows+1]={index=i,label=q.label or q.name,map=q.map,x=q.x,y=q.y,from=B.planner and "Planner" or q.source}
    end
    select(first)
end
local function build()
    p=U.panel(1136,690) B.panel=p
    F.art.heading(p,330,T("Map floors"),"masthead")
    p.source=U.button(p,348,16,218,44,"",function() B.planner=not B.planner refresh() end)
    p.refresh=U.button(p,577,16,158,44,T("Refresh"),function() refresh() end)
    p.atlas=U.button(p,746,16,179,44,T("Atlas"),function() W.open(W.hub,F.atlas) end)
    p.back=U.button(p,936,16,176,44,T("Back"),function() W.back("Field") end)
    p.current=U.label(p,26,80,516,48,"","entry",muted)
    p.map=U.button(p,24,135,516,48,"",function() select(B.index%#B.maps+1) end)
    p.grid=U.box(p,24,196,516,338)
    U.rect(p.grid,0,0,516,338,{.012,.026,.043})
    for i=1,9 do
        U.rect(p.grid,18+i*47.8,18,1,301,{.075,.14,.2})
        U.rect(p.grid,18,18+i*30.1,478,1,{.075,.14,.2})
    end
    p.marks,p.rows={},{}
    for i=1,40 do p.marks[i]=U.rect(p.grid,0,0,8,8,amber,"ARTWORK") end
    p.cross=U.box(p.grid,0,0,14,14)
    U.rect(p.cross,0,6,14,2,{1,1,1}) U.rect(p.cross,6,0,2,14,{1,1,1})
    p.direction=U.label(p,26,545,512,52,"","section",amber,"CENTER")
    for i=1,6 do
        local b=U.button(p,572,88+(i-1)*75,540,68,"",function(self) B.selected=self.row draw() end)
        b.title=U.label(b,14,1,508,36,"","subhead") b.detail=U.label(b,14,37,508,28,"","lead",muted)
        p.rows[i]=b
    end
    p.count=U.label(p,572,545,204,48,"","copy",muted)
    p.next=U.button(p,783,545,126,48,T("Next"),function()
        local list=B.maps[B.index].rows B.page=B.page%math.ceil(#list/6)+1 B.selected=list[1+6*(B.page-1)] draw()
    end)
    p.pin=U.button(p,920,545,192,48,T("Use as pin"),pin)
    p.note=U.label(p,24,604,1088,67,"","copy",muted)
end
owner=R.register("MapFloors",{wanted=function() return W.active==B end,start=function(o)
    for _,ev in ipairs({"@journal","@route","PLAYER_ENTERING_WORLD","ZONE_CHANGED","ZONE_CHANGED_NEW_AREA","ZONE_CHANGED_INDOORS"}) do R.on(o,ev,stale) end
    local elapsed=0
    p:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed>=1 then elapsed=0 if B.maps and position()~=B.here then stale() end end
    end)
end,stop=function() p:SetScript("OnUpdate",nil) end})
function B.open(hub,args)
    if not p then build() end
    B.style=F.style.forView(S.effective(hub.draft.values))
    F.art.panel(p,B.style) assert(R.start(owner))
    B.planner=args=="plan" refresh()
end
function B.release() R.stop(owner,"Dormant") clear("") B.hereLevels,B.provider,B.style=nil,nil,nil end
