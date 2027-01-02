local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local C,U,L=F.client,F.ui,F.layout
local A={pool={},active=0}
F.warnings=A
-- (17.0 in Fantasy Glass UI: colour vision) a meaning colour for colorVision (Style.lua); the call site's own colour without it
local function meaning(kind,key,v,typical) local m=F.style and F.style.meaning if m then return m(kind,key,v,typical) end return typical end
function A.make(parent)
    local p=U.box(parent,nil,nil,320,44)
    p:EnableMouse(false)
    p.bg=U.rect(p,0,0,320,44,{0,0,0})
    p.progress=U.rect(p,0,41,1,3,{1,1,1},"ARTWORK")
    p.tag=U.label(p,9,0,68,40,"",13)
    p.name=U.label(p,82,0,172,40,"",15)
    p.time=U.label(p,252,0,58,40,"",14,nil,"RIGHT")
    return p
end
function A.watched(state,v)
    if not v.watchMode or v.watchMode=="Off" or not v.watchSpells or v.watchSpells=="" or not state.id then return false end
    return (","..v.watchSpells..","):find(","..state.id..",",1,true)~=nil
end
function A.accept(state,v)
    if v.watchMode=="Only" and not A.watched(state,v) then return false end
    return v.plateFilter=="All" or v.plateFilter=="Target" and state.target or v.plateFilter=="Focus" and state.focus
        or v.plateFilter=="Open" and state.flag=="Open"
end
function A.order(states,v)
    local priority=v.castPriority
    local function first(x)
        if priority=="Focus" then return x.focus==true end
        if priority=="Open" then return x.flag=="Open" end
        if priority=="Ending" then return false end
        return x.target==true
    end
    table.sort(states,function(a,b)
        if v.watchMode=="First" then
            local x,y=A.watched(a,v),A.watched(b,v)
            if x~=y then return x end
        end
        local left,right=first(a),first(b)
        if left~=right then return left end
        if a.finish~=b.finish then return a.finish<b.finish end
        return a.unit<b.unit
    end)
end
function A.paint(p,state,now,s,v)
    v=v or F.current
    local scale=math.max(1,s.size/15)
    p:SetScale(scale)
    local urgent=v.castUrgency>0 and state.finish-now<=v.castUrgency
    -- (17.0 in Fantasy Glass UI: colour vision) running out, interruptible, and (with a colour vision chosen) locked
    local accent=urgent and meaning("warning","urgent",v,{1,.55,.35}) or state.flag=="Open" and meaning("cast","open",v,{1,.78,.34})
        or state.flag=="Locked" and F.style.vision and F.style.vision(v) and meaning("cast","locked",v) or s.accent
    U.paint(p.bg,s.bg)
    U.paint(p.progress,accent)
    p.tag:SetTextColor(unpack(accent))
    p.tag:SetText((urgent and "! " or "")..state.flag)
    local prefix=state.target and "› " or state.focus and "F  " or ""
    if v.castMarkers and state.mark then prefix=prefix..state.mark.."  " end
    p.name:SetText((A.watched(state,v) and "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_1:0|t " or "")..prefix..state.name)
    p.time:SetText(string.format("%.1f s",state.finish-now))
    local left=(state.finish-now)/(state.finish-state.start)
    p.progress:SetWidth(math.max(1,320*left))
    p:Show()
end
function A.clear()
    for _,p in ipairs(A.pool) do
        p:Hide()
        p.tag:SetText("")
        p.name:SetText("")
        p.time:SetText("")
        p.token=nil
    end
    A.active,A.list,A.skipped=0,nil,0
end
local function allowed(box,v,w,h,used)
    local form=L.forms[v.layout] or {}
    if box.x<math.max(v.edge,form.left or 0) or box.x+box.w>w-math.max(v.edge,form.right or 0)
        or box.y<v.edge+(v.reserveTop or 0) or box.y+box.h>h-v.edge-(v.reserveBottom or 0) then return false end
    if not L.separate(box,F.encounter.plan) or not L.separate(box,F.raid.bounds) or not L.separate(box,F.field.bounds) then return false end
    for _,other in ipairs(used) do if not L.separate(box,other) then return false end end
    return true
end
-- Read coordinates only. Never anchor to, restyle, hide or retain a native frame.
local function locate(unit,width,height)
    local get=C.method(C_NamePlate,"GetNamePlateForUnit")
    local frame=C.get(get,unit)
    if not C.visible(frame) then return end
    local scale,root=C.number(C.method(frame,"GetEffectiveScale"),frame),C.number(UIParent.GetEffectiveScale,UIParent)
    local x,y,w=C.number(C.method(frame,"GetLeft"),frame),C.number(C.method(frame,"GetTop"),frame),C.number(C.method(frame,"GetWidth"),frame)
    if not scale or scale<=0 or not root or root<=0 or not x or not y or not w or w<=0 then return end
    if C.get(get,unit)~=frame then return end
    local ratio=scale/root
    local left,top=(x+w/2)*ratio-width/2,UIParent:GetHeight()-y*ratio-height-6
    if F.finite(left) and F.finite(top) then return {x=left,y=top,w=width,h=height} end
end
local function present(state,box,now,s,scale)
    local index=A.active+1
    local p=A.pool[index] or A.make(UIParent)
    A.pool[index],A.active=p,index
    p.token=state.unit
    A.paint(p,state,now,s)
    L.place(p,UIParent,box.x/scale,box.y/scale)
end
function A.draw(plates,now,snapshot)
    A.clear()
    local v=F.current
    if not now or F.safe or v.plateView=="Off" or not next(plates) then return end
    local states={}
    for unit,finish in pairs(plates) do
        if finish>now and (snapshot or C.get(UnitExists,unit)==true and C.get(UnitCanAttack,"player",unit)==true) then
            local state=snapshot and snapshot[unit] or F.encounter.observeCast(unit)
            if state and state.finish==finish and state.start<=now then
                state.unit=unit
                state.target=C.get(UnitIsUnit,unit,"target")==true
                state.focus=C.get(UnitIsUnit,unit,"focus")==true
                if v.castMarkers then state.mark=F.group.marker(unit) end
                if A.accept(state,v) then
                    states[#states+1]=state
                end
            end
        end
    end
    A.order(states,v)
    local n=math.min(v.plateLimit,#states)
    if n==0 then return end
    local s=F.style.forView(v)
    local scale=math.max(1,s.size/15)
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    local width,height,used=320*scale,44*scale,{}
    if v.plateView~="Plates" then
        local form=L.forms[v.layout] or {}
        local left,right=math.max(v.edge,form.left or 0),w-width-math.max(v.edge,form.right or 0)
        local xs=v.plateDock=="Left" and {left,right} or {right,left}
        local extent=n*(height+8)-8
        for _,x in ipairs(xs) do
            for _,y in ipairs({(h-extent)/2,v.edge+(v.reserveTop or 0),h-v.edge-(v.reserveBottom or 0)-extent}) do
                local box={x=x,y=y,w=width,h=extent}
                if allowed(box,v,w,h,used) then
                    used[1],A.list=box,box
                    for i=1,n do present(states[i],{x=x,y=y+(i-1)*(height+8)},now,s,scale) end
                    break
                end
            end
            if A.list then break end
        end
        if not A.list then A.skipped=n end
    end
    if v.plateView~="List" then
        for i=1,n do
            local state=states[i]
            local box=C.get(locate,state.unit,width,height)
            if box and allowed(box,v,w,h,used) then
                used[#used+1]=box
                present(state,box,now,s,scale)
            else A.skipped=A.skipped+1 end
        end
    end
end
