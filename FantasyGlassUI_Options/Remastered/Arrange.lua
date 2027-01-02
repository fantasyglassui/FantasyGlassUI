local F=_G.FantasyGlassUI17
if not F then return end
local W,U,S,L,T=F.workspace,F.ui,F.settings,F.layout,F.T
local A={}
F.arrange=A
local p,draw
local scenes={
    {"Current display"},{"Solo",1280,720,0},{"Party of five",1366,768,0},
    {"Raid of 20",1920,1080,20},{"Raid of 40",2560,1440,40},{"Ultrawide",3440,1440,20},
}
local controls={"layout","anchor","edge","snap","fieldDock","raidDock","raidColumns","raidOrder"}
local colours={{.12,.38,.49},{.19,.31,.51},{.32,.21,.46}}
local function plot(v)
    local scene=scenes[A.index]
    local sw,sh=scene[2] or UIParent:GetWidth(),scene[3] or UIParent:GetHeight()
    local n=scene[4]
    if not n then
        n=0
        if F.client.get(IsInRaid)==true then n=F.client.number(GetNumGroupMembers) or 0 end
    else
        -- Synthetic occupancy is separate from the settings draft.
        v.hud,v.raid,v.party,v.guide=true,n>0,A.index==3,true
    end
    local a=L.simulate(v,sw,sh,n)
    A.result=a
    local scale=math.min(554/sw,296/sh)
    local surface=p.surface
    W.move(surface,p,26+(554-sw*scale)/2,127+(296-sh*scale)/2)
    surface:SetSize(sw*scale,sh*scale)
    surface.fill:SetSize(sw*scale,sh*scale)
    local edge=v.edge*scale
    W.move(surface.safe,surface,edge,edge+v.reserveTop*scale)
    surface.safe:SetSize(math.max(1,sw*scale-2*edge),math.max(1,(sh-v.reserveTop-v.reserveBottom)*scale-2*edge))
    for i,key in ipairs({"lead","raid","field"}) do
        local r,shape=a[key],surface.shapes[i]
        if r then
            W.move(shape,surface,r.x*scale,r.y*scale)
            shape:SetSize(r.w*scale,r.h*scale)
            shape.fill:SetSize(r.w*scale,r.h*scale)
            shape.text:SetSize(r.w*scale,r.h*scale)
            shape.text:SetText(r.w*scale>=48 and r.h*scale>=14 and ({"HUD","Raid","Field"})[i] or tostring(i))
            shape:Show()
        else shape:Hide() end
    end
    p.scene.caption:SetText(T(scene[1]).."    /    "..math.floor(sw).." × "..math.floor(sh))
    p.report:SetText(#a.warnings>0 and table.concat(a.warnings,"   ·   ") or
        (a.lead or a.raid or a.field) and "No overlap between the displayed regions." or "No active regions. Select a sample above.")
end
draw=function()
    local v=W.hub.draft.values
    local s=F.style.forView(v)
    F.art.panel(p,s)
    for _,b in ipairs(p.edits) do
        b.value:SetText(S.display(b.key,v[b.key]))
        b:highlight(W.hub.draft.base[b.key]~=v[b.key])
    end
    plot(S.effective(v))
    p.position:SetText(T("Offsets").."    "..v.offsetX.."   /   "..v.offsetY)
end
local function cycle(button,fn)
    button:RegisterForClicks("LeftButtonUp","RightButtonUp")
    button:SetScript("OnClick",function(self,mouse) F.try("Arrange","cycle",fn,self,mouse=="RightButton" and -1 or 1) end)
end
local function build()
    p=U.panel(968,644)
    A.panel=p
    F.art.heading(p,420,T("Layout Library"),"hero")
    U.label(p,470,14,470,42,"Left click advances   /   Right click goes back","lead",nil,"RIGHT")
    p.scene=U.button(p,24,66,558,46,"",function() end)
    cycle(p.scene,function(_,d) A.index=(A.index-1+d)%#scenes+1 draw() end)
    local surface=U.box(p,24,130,554,296)
    p.surface=surface
    surface.fill=U.rect(surface,0,0,554,296,{.008,.014,.03})
    surface.safe=U.rect(surface,1,1,552,294,{.05,.09,.145},"BORDER")
    surface.shapes={}
    for i=1,3 do
        local f=U.box(surface,0,0,120,32)
        f.fill=U.rect(f,0,0,120,32,colours[i])
        f.text=U.label(f,0,0,120,32,"","caption",nil,"CENTER")
        surface.shapes[i]=f
    end
    U.label(p,24,430,558,30,"1   HUD                 2   Raid                  3   Field","label",nil,"CENTER")
    p.report=U.label(p,24,464,558,60,"","copy",{.86,.91,1})
    p.edits={}
    for i,key in ipairs(controls) do
        local b=U.button(p,608,66+(i-1)*56,336,50,"",function() end)
        b.key=key
        U.label(b,12,0,148,50,T(S.fields[key].label),"lead")
        b.value=U.label(b,164,0,158,50,"","lead",{.64,.91,1},"RIGHT")
        cycle(b,function(self,d) S.next(W.hub.draft,self.key,d) draw() end)
        p.edits[i]=b
        p[key]=b
    end
    p.position=U.label(p,24,520,242,44,"","lead")
    p.zero=U.button(p,282,520,136,44,T("Zero offsets"),function()
        S.edit(W.hub.draft,"offsetX",0)
        S.edit(W.hub.draft,"offsetY",0)
        draw()
    end)
    p.saved=U.button(p,428,520,154,44,T("Load saved"),function()
        local t,names=L.entries()
        if not t or #names==0 then p.report:SetText("Save applied geometry with /fgui layouts save NAME.") return end
        A.entry=A.entry%#names+1
        L.load(W.hub.draft,t[names[A.entry]])
        draw()
        p.saved.caption:SetText(names[A.entry])
    end)
    U.label(p,24,576,552,52,"Sample scenes change occupancy only in this preview. Use Move for precise offsets.","label")
    p.back=U.button(p,608,564,152,52,T("Back"),function() W.back("Layout") end)
    p.review=U.button(p,772,564,172,52,T("Review"),function() W.back("Review") end)
end
function A.open()
    if not p then build() end
    A.index,A.entry=1,0
    p.saved.caption:SetText(T("Load saved"))
    draw()
end
function A.release() A.result=nil end
