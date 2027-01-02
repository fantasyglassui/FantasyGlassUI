local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.fitView=B
local p,plot
local sizes={{},{1280,720},{1366,768},{1920,1080},{2560,1440},{3440,1440}}
local scenes={{"Solo",0},{"Party of five",0},{"Raid of 20",20},{"Raid of 40",40}}
local keys={"reserveTop","reserveBottom","flexDock","raidColumns"}
local types={{"lead","HUD",{.12,.46,.56}},{"raid","Raid",{.25,.32,.57}},{"field","Field",{.39,.25,.49}}}
local function stage()
    for _,k in ipairs(keys) do S.edit(W.hub.draft,k,B.work.values[k]) end
end
local function place(t,root,x,y,w,h)
    if w<=0 or h<=0 then t:Hide() return end
    W.move(t,root,x,y) t:SetSize(w,h) t:Show()
end
plot=function()
    local v=F.copy(S.effective(B.work.values))
    local scene=scenes[B.scene]
    v.hud,v.guide,v.raid,v.party=true,true,scene[2]>0,B.scene==2
    p.scene.caption:SetText(T(scene[1]))
    for i,k in ipairs(keys) do p.controls[i].value:SetText(T(S.display(k,B.work.values[k]))) end
    B.results={}
    for i,size in ipairs(sizes) do
        local w,h=size[1] or UIParent:GetWidth(),size[2] or UIParent:GetHeight()
        local result=F.layout.simulate(v,w,h,scene[2])
        B.results[i]=result
        local b=p.displays[i]
        local count=(result.lead and 1 or 0)+(result.raid and 1 or 0)+(result.field and 1 or 0)
        local total=v.raid and 3 or 2
        b.name:SetText((i==1 and T("Current").."   " or "")..math.floor(w).." × "..math.floor(h))
        b.score:SetText(count.." / "..total..(#result.warnings>0 and "   *" or ""))
        b:highlight(i==B.index)
        if i==B.index then
            local scale=math.min(672/w,317/h)
            local surface=p.surface
            place(surface,p,436+(672-w*scale)/2,165+(317-h*scale)/2,w*scale,h*scale)
            local top,bottom=math.min(h,v.reserveTop+v.edge),math.min(h,v.reserveBottom+v.edge)
            place(p.top,surface,0,0,w*scale,top*scale)
            place(p.bottom,surface,0,(h-bottom)*scale,w*scale,bottom*scale)
            for j,kind in ipairs(types) do
                local r=result[kind[1]]
                local a=p.regions[j]
                if r then
                    place(a,surface,r.x*scale,r.y*scale,r.w*scale,r.h*scale)
                    a.label:SetText(r.w*scale>48 and r.h*scale>16 and T(kind[2]) or "")
                else a:Hide() end
            end
            p.detail:SetText(#result.warnings>0 and table.concat(result.warnings,"   /   ") or "All sample panels fit their preferred positions.")
        end
    end
end
local function build()
    p=U.panel(1136,682) B.panel=p
    F.art.heading(p,394,T("Layout fit"),"masthead")
    p.scene=U.button(p,435,16,218,44,"",function() B.scene=B.scene%4+1 plot() end)
    p.reload=U.button(p,664,16,193,44,T("Refresh"),plot)
    p.cancel=U.button(p,868,16,243,44,T("Cancel"),function() W.back("Layout") end)
    p.controls,p.displays,p.regions={},{},{}
    for i,k in ipairs(keys) do
        local b=U.button(p,24+274*(i-1),80,265,62,"",function(self) S.next(B.work,self.key) plot() end)
        b.key=k U.label(b,12,3,241,26,T(S.fields[k].label),"lead",muted)
        b.value=U.label(b,12,29,241,27,"","subhead",amber)
        p.controls[i]=b
    end
    for i=1,6 do
        local b=U.button(p,24,165+(i-1)*60,382,53,"",function(self) B.index=self.index plot() end)
        b.index=i b.name=U.label(b,13,0,260,53,"","entry")
        b.score=U.label(b,277,0,90,53,"","entry",amber,"RIGHT")
        p.displays[i]=b
    end
    p.surface=U.box(p,nil,nil,672,317)
    U.rect(p.surface,0,0,672,317,{.011,.024,.044}):SetAllPoints(p.surface)
    p.top=U.rect(p.surface,0,0,1,1,{.28,.22,.16},"ARTWORK")
    p.bottom=U.rect(p.surface,0,0,1,1,{.28,.22,.16},"ARTWORK")
    for j,kind in ipairs(types) do
        local f=U.box(p.surface,nil,nil,1,1)
        U.rect(f,0,0,1,1,kind[3]):SetAllPoints(f)
        f.label=U.label(f,0,0,1,1,"","label",nil,"CENTER") f.label:SetAllPoints(f)
        p.regions[j]=f
    end
    p.detail=U.label(p,436,492,674,77,"","copy",amber)
    p.info=U.label(p,24,563,640,89,"Sample occupancy only. Scores count visible panels. * marks an adjustment or hidden panel. Amber bands include the edge margin.","copy",muted)
    p.arrange=U.button(p,696,597,184,49,T("Arrange"),function() stage() W.open(W.hub,F.arrange) end)
    p.review=U.previewButton(p,893,597,218,49,T("Review"),function() stage() W.back("Review") end)
end
function B.open(hub)
    if not p then build() end
    B.work,B.index,B.scene=F.copy(hub.draft),1,4
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values))) plot()
end
function B.release() B.results,B.work=nil,nil end
