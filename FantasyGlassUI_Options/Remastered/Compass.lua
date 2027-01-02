local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.compass=B
local p,owner,read,draw
local J=F.travel
local function reset()
    B.confirm=nil
    p.save.caption:SetText(T(B.request and "Save here" or "Use as pin"))
end
local function stale()
    B.data,B.selected,B.plan=nil,nil,nil
    p.save:Hide() p.dot:Hide() p.next:Hide()
    for _,b in ipairs(p.rows) do b:Hide() end
    p.area:SetText("") p.info:SetText("") p.page:SetText("")
    p.note:SetText("Snapshot expired. Refresh before continuing.")
end
draw=function()
    local v=B.work.values
    p.guide.caption:SetText(T("Minimap guide").."    /    "..T(S.display("miniGuide",v.miniGuide)))
    p.style.caption:SetText(T("Pin readout").."    /    "..T(v.pinStyle))
    if not B.data then return end
    reset()
    p.dot:Hide() p.save:Hide()
    p.info:SetText("")
    local pages=math.max(1,math.ceil(#B.data/5))
    if pages>1 then p.next:Show() else p.next:Hide() end
    p.page:SetText(B.page.." / "..pages)
    for i,b in ipairs(p.rows) do
        local r=B.data[5*(B.page-1)+i]
        if r then
            local t=r.point
            b.row=r
            b.label:SetText(t.label or t.name)
            b.info:SetText((t.questID and "#"..t.questID.."   ·   " or "")..J.coordinates(t))
            b.dir:SetText(r.heading)
            b:highlight(r==B.selected)
            b:Show()
        else b:Hide() end
    end
    local r=B.selected
    if not r then return end
    local heading,dx,dy,d=F.field.vector(r.point,B.map,B.x,B.y)
    if heading then
        if math.max(math.abs(dx),math.abs(dy))>=.0005 then
            W.move(p.dot,p,208+104*dx/d,294+104*dy/d)
            p.dot:Show()
        end
        p.info:SetText(string.format("%s     X %+.1f     Y %+.1f",heading,100*dx,100*dy))
    end
    if B.mode~="Pin" and r.point.map<=1e8 then p.save:Show() end
end
read=function(mode)
    stale()
    B.mode,B.data,B.page=mode,{},1
    B.journal=J.new()
    B.map,B.x,B.y=C.position()
    p.area:SetText(B.map and J.area(B.map) or "Position unavailable")
    local t=B.journal and B.journal.j
    local function add(point)
        if point then B.data[#B.data+1]={point=point,heading=F.field.vector(point,B.map,B.x,B.y) or "?"} end
    end
    for _,key in ipairs({"Places","Planner","Pin"}) do p[key]:highlight(key==mode) end
    local msg="Only points on your current map appear here. Distances use map coordinates."
    if not t then msg="Journal unavailable."
    elseif B.request then
        local q=F.index.recheck(B.request)
        if q and q.label==B.request.label and B.map then
            add({map=B.map,x=B.x,y=B.y,label=F.clean(q.label,48) and q.label or "Quest "..q.id,source="Quest",questID=q.id})
            msg="Save the player position shown above as a personal quest bookmark. The quest objective may be elsewhere."
        else msg="Quest or position unavailable. Select the quest again." end
    elseif mode=="Planner" then
        local pack,why=P.require("Planner")
        local plan=pack and P.data("Planner")
        if plan and pack.valid(plan) then
            B.data,B.plan=pack.nearby(plan,B.map,B.x,B.y),plan
        else msg=why or "Route unavailable." end
    elseif mode=="Places" then
        for _,point in ipairs(t.places) do
            if point.map==B.map then add(point) end
        end
        table.sort(B.data,function(a,b)
            local _,_,_,m=F.field.vector(a.point,B.map,B.x,B.y)
            local _,_,_,n=F.field.vector(b.point,B.map,B.x,B.y)
            if m==n then return a.point.label<b.point.label end
            return m<n
        end)
    else
        add(t.pin)
        msg=t.pin and "North is up. Direction is available only on the same map." or "No personal pin."
    end
    if #B.data==0 and t and not B.request and mode=="Places" then msg="No saved places on this map. Add one in Places." end
    B.selected=B.data[1]
    p.note:SetText(msg)
    draw()
end
local function save()
    local d,r=B.journal,B.selected
    if not r or not J.current(d) or C.position()~=B.map or (B.plan and P.data("Planner")~=B.plan) then return stale() end
    local t=r.point
    local update
    if B.request then
        local q=F.index.recheck(B.request)
        if not q or q.label~=B.request.label then return stale() end
        for i,point in ipairs(d.j.places) do if point.questID==q.id then update=i break end end
        if not update and #d.j.places>=40 then p.note:SetText("Places is full. Remove a place first.") return end
    end
    if not B.confirm then
        B.confirm=true p.save.caption:SetText(T("Confirm"))
        p.note:SetText(B.request and (update and "Replace this quest bookmark?" or "Add this bookmark to Places?") or "Set this as your personal pin? This replaces any existing pin.")
        return
    end
    if B.request then d.j.places[update or #d.j.places+1]=F.copy(t)
    else d.j.pin={map=t.map,x=t.x,y=t.y,label=t.label or t.name} end
    d.dirty=true
    local ok,why=J.commit(d)
    if ok then
        local quest=B.request
        B.request=nil read(quest and "Places" or "Pin")
        p.note:SetText(quest and "Quest bookmark saved." or "Personal pin saved.")
    else stale() p.note:SetText(why) end
end
local function build()
    p=U.panel(1080,660) B.panel=p
    F.art.heading(p,332,T("Compass"),"marquee")
    for i,key in ipairs({"Places","Planner","Pin","Refresh","Back"}) do
        local b=U.button(p,367+139*(i-1),16,131,44,T(key),function(self)
            if self.key=="Back" then return W.back("Layout") end
            if self.key=="Refresh" then return read(B.mode) end
            B.request=nil read(self.key)
        end)
        p[key]=b b.key=key
    end
    p.Planner.helpText="Show saved Planner stops in order of map distance. Your route stays in its saved order."
    p.area=U.label(p,24,80,380,42,"","section",nil,"CENTER")
    for _,t in ipairs({{"N",214,148},{"E",370,300},{"S",214,453},{"W",58,300}}) do
        U.label(p,t[2]-18,t[3]-14,36,28,t[1],"entry",muted,"CENTER")
    end
    p.dot=U.rect(p,208,294,12,12,{1,.51,.09},"OVERLAY")
    p.info=U.label(p,24,483,382,43,"","banner",amber,"CENTER")
    p.rows={}
    for i=1,5 do
        local b=U.button(p,426,87+76*(i-1),630,67,"",function(self) B.selected=self.row draw() end)
        b.label=U.label(b,18,2,478,33,"","entry")
        b.info=U.label(b,18,33,478,29,"","lead",muted)
        b.dir=U.label(b,506,0,104,67,"","headline",amber,"RIGHT")
        p.rows[i]=b
    end
    p.save=U.button(p,426,477,174,46,"",save)
    p.itinerary=U.button(p,611,477,186,46,T("Route progress"),function() W.open(W.hub,F.itinerary) end)
    p.page=U.label(p,803,477,108,46,"","copy",muted,"CENTER")
    p.next=U.button(p,918,477,138,46,T("Next"),function()
        B.page=B.page%math.ceil(#B.data/5)+1 B.selected=B.data[(B.page-1)*5+1] draw()
    end)
    p.note=U.label(p,26,531,1028,47,"","copy",muted)
    p.guide=U.button(p,24,587,362,48,"",function() S.next(B.work,"miniGuide") draw() end)
    p.guide.helpText="Show a read-only pin guide beside the minimap when space allows. It yields to other companions and hides in combat."
    p.style=U.button(p,400,587,390,48,"",function() S.next(B.work,"pinStyle") draw() end)
    p.style.helpText="Choose axes, direction or both. Enable Pin direction in Field for a HUD readout."
    p.review=U.previewButton(p,804,587,252,48,T("Review"),function()
        for _,key in ipairs({"miniGuide","pinStyle"}) do S.edit(W.hub.draft,key,B.work.values[key]) end
        W.back("Review")
    end)
end
owner=R.register("Compass",{wanted=function() return W.active==B end,start=function(o)
    for _,ev in ipairs({"@journal","@route","ZONE_CHANGED_NEW_AREA","PLAYER_ENTERING_WORLD"}) do R.on(o,ev,stale) end
    R.on(o,"QUEST_LOG_UPDATE",function() if B.request then stale() end end)
end})
function B.open(hub,arg)
    if not p then build() end
    B.work,B.request=F.copy(hub.draft),type(arg)=="table" and arg.quest and arg or nil
    local v=B.work.values
    local s=F.style.forView(S.effective(v))
    F.art.panel(p,s)
    F.art.layer(p,"rose",not s.clean and "Interface\\AddOns\\FantasyGlassUI\\Compass\\"..v.design:lower():gsub(" ","_"),86,172,256,256,1,"ARTWORK")
    assert(R.start(owner))
    read(B.request and "Quest" or arg=="planner" and "Planner" or arg=="pin" and "Pin" or "Places")
end
function B.release()
    R.stop(owner,"Dormant") stale()
    for _,b in ipairs(p.rows) do b.row=nil end
    B.work,B.request,B.journal=nil,nil,nil
end
