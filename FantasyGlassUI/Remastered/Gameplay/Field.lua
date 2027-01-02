local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local R,C,U=F.runtime,F.client,F.ui
local Field={}
F.field=Field
function Field.here()
    local m,x,y=C.position()
    if not m then return nil,"Map position unavailable." end
    return string.format("Map %d   %.1f, %.1f",m,100*x,100*y)
end
-- Map coordinates are normalised to a rectangle. They do not measure
-- world distance or the heading of a rotating minimap.
function Field.vector(point,map,x,y)
    if not point or not map or map~=point.map or not F.finite(x) or not F.finite(y) then return end
    local dx,dy=point.x-x,point.y-y
    local ax,ay=math.abs(dx),math.abs(dy)
    local heading
    if math.max(ax,ay)<.0005 then heading=F.T("Here")
    else
        local north=ay>ax*.4142 and (dy<0 and "N" or "S") or ""
        local east=ax>ay*.4142 and (dx<0 and "W" or "E") or ""
        heading=north..east
    end
    return heading,dx,dy,math.sqrt(dx*dx+dy*dy)
end
function Field.direction(j)
    local pin=j and j.pin
    if not pin then return "No saved pin." end
    local map,x,y=C.position()
    if not map then return "Current position unknown." end
    if map~=pin.map then return "Pin on map "..pin.map.." · direction unavailable" end
    local heading,dx,dy=Field.vector(pin,map,x,y)
    if F.current.pinStyle=="Direction" then return F.T("Direction").."   /   "..heading end
    if F.current.pinStyle=="Both" then return string.format("%s    X %+.1f   Y %+.1f",heading,dx*100,dy*100) end
    local parts={}
    if math.abs(dy)>=.0005 then parts[#parts+1]=string.format("%s %.1f",dy<0 and "Up" or "Down",100*math.abs(dy)) end
    if math.abs(dx)>=.0005 then parts[#parts+1]=string.format("%s %.1f",dx<0 and "Left" or "Right",100*math.abs(dx)) end
    return #parts==0 and "Near pin coordinates" or "Map delta · "..table.concat(parts," / ")
end
function Field.route(load)
    local pack=F.providers.providers.Planner
    if not pack and load and not C.locked() then pack=F.providers.require("Planner") end
    if not pack then return nil,"Planner unavailable." end
    local t=F.providers.data("Planner")
    local index,why=pack.journey(t)
    if not index then return nil,why end
    return {index=index,plan=t,point=t[index]}
end
function Field.course(route,radius)
    if not route.point then return F.T("Route complete") end
    local map,x,y=C.position()
    if not map then return F.T("Position unknown") end
    local bearing,dx,dy,distance=Field.vector(route.point,map,x,y)
    if not bearing then return F.T("Different map").."  ·  "..route.point.map end
    local near=distance<=radius/100
    return string.format("%s   ·   %.1f%%",near and F.T("Nearby") or bearing,100*distance),near,dx,dy
end
function Field.holdings(id)
    local n=C.count(id)
    if n==nil then return "Item "..id.."   ·   Bags unknown" end
    return "Item "..id.."   ·   "..n.." in bags"
end
local function place(height)
    local b=F.layout.field(F.current,UIParent:GetWidth(),UIParent:GetHeight(),height,F.encounter.plan,F.raid.bounds)
    Field.bounds=b
    if not b then
        Field.warning="Field panel does not fit. Use /fgui tools or /fgui where."
        return
    end
    F.layout.place(Field.panel,UIParent,b.x,b.y)
    Field.warning=nil
    return true
end
local function refresh()
    local v=F.current
    local panel=Field.panel
    local lines={}
    local j=(v.guideStep or v.showPin or v.pinDirection) and F.journal.get()
    local Q=F.questWatch
    if v.routeGuide then
        local route=Field.activeRoute
        if route and route.point then
            lines[#lines+1]=route.index.."/"..#route.plan.."   "..Q.short(route.point.name,22)
            lines[#lines+1]=Field.course(route,v.routeRadius)
        else lines[#lines+1]=route and F.T("Route complete") or Field.routeReason or "Planner unavailable." end
    end
    if v.watchCount>0 then
        local rows=Q.pick(Q.rows,v)
        if #rows==0 then lines[#lines+1]=Q.message or (Q.rows and "No matching favorites." or "Checking favorites…") end
        for _,row in ipairs(rows) do
            lines[#lines+1]=Q.status(row).."   "..Q.short(row.label,23)
        end
    end
    if v.signals~="Off" then lines[#lines+1]=F.signals.summary() end
    Field.lastCue=F.signals.cue
    if v.pinDirection then lines[#lines+1]=Field.direction(j) end
    if v.guideStep then lines[#lines+1]=F.journal.step(j) end
    if v.showPin then lines[#lines+1]=F.journal.pin(j) end
    if v.guide then
        local pos,err=Field.here()
        lines[#lines+1]=pos or err
    end
    if v.item>0 then
        local count=C.count(v.item)
        Field.last={id=v.item,count=count}
        lines[#lines+1]="Item "..v.item.."   ·   "..(count and count.." in bags" or "Bags unknown")
    else Field.last=nil end
    local s=F.style.forView(v)
    local height=F.layout.fieldHeight(v)
    if not place(height) then panel:Hide() return end
    panel:SetHeight(height)
    panel.bg:SetHeight(height)
    panel.edge:SetHeight(height)
    panel.text:SetHeight(height-8)
    U.paint(panel.bg,s.bg)
    U.paint(panel.edge,s.accent)
    U.font(panel.text,s.size)
    panel.text:SetText(table.concat(lines,"\n"))
    panel:Show()
end
local function setup(o)
    local p=Field.panel
    if not p then
        p=U.box(UIParent,nil,nil,360,96)
        p:SetPoint("TOPLEFT",UIParent,"TOPLEFT",24,-180)
        p:SetClampedToScreen(true)
        p:EnableMouse(false)
        p.bg=U.rect(p,0,0,360,96,{0,0,0})
        p.edge=U.rect(p,0,0,3,96,{1,1,1},"ARTWORK")
        p.text=U.label(p,14,4,336,88,"")
        Field.panel=p
    end
    local function apply()
        p:SetScript("OnUpdate",nil)
        Field.activeRoute,Field.routeReason=nil,nil
        if F.current.routeGuide then Field.activeRoute,Field.routeReason=Field.route(true) end
        local movement=F.current.guide or F.current.pinDirection or F.current.routeGuide
        local captions=F.current.captionMode~="Off" and (F.current.signals=="Both" or F.current.signals=="Group")
        if movement or captions then
            local elapsed,check=0,0
            p:SetScript("OnUpdate",function(_,dt)
                elapsed,check=elapsed+dt,check+dt
                local due=false
                if captions and Field.lastCue and check>=.25 then
                    check=0
                    due=not F.signals.caption()
                end
                if due or movement and elapsed>=1 then
                    elapsed=0 R.schedule(o,"view",2,refresh)
                end
            end)
        end
        refresh()
    end
    R.on(o,"@settings",apply)
    R.on(o,"@encounterBounds",refresh)
    R.on(o,"@raidBounds",refresh)
    R.on(o,"@journal",refresh)
    R.on(o,"@watch",refresh)
    for _,ev in ipairs({"@route","@progress","ZONE_CHANGED_NEW_AREA"}) do
        R.on(o,ev,function() if F.current.routeGuide then apply() end end)
    end
    R.on(o,"@signals",function() R.schedule(o,"view",2,refresh) end)
    R.on(o,"PLAYER_ENTERING_WORLD",apply)
    R.on(o,"PLAYER_REGEN_DISABLED",refresh)
    R.on(o,"PLAYER_REGEN_ENABLED",apply)
    R.on(o,"GROUP_ROSTER_UPDATE",refresh)
    R.on(o,"DISPLAY_SIZE_CHANGED",refresh)
    R.on(o,"UI_SCALE_CHANGED",refresh)
    R.on(o,"BAG_UPDATE",function()
        if F.current.item>0 then R.schedule(o,"view",2,refresh) end
    end)
    apply()
end
R.register("Field",{world=true,wanted=function()
        return F.current.watchCount>0 or F.current.routeGuide or F.current.signals~="Off" or F.current.pinDirection or F.current.guide or F.current.item>0 or F.current.showPin or F.current.guideStep
    end,start=setup,
    stop=function()
        if Field.panel then Field.panel:SetScript("OnUpdate",nil) Field.panel:Hide() end
        Field.lastCue=nil
        Field.last,Field.warning,Field.bounds,Field.activeRoute,Field.routeReason=nil,nil,nil,nil,nil
    end})
