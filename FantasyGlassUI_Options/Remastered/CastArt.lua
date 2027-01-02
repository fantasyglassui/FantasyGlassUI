local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.castArt=B
local E=F.encounter
local p,draw
local keys={"castSurface","castWeight","castEdge","castTicks","castCue","castFlow"}
local function stage()
    for _,k in ipairs(keys) do S.edit(W.hub.draft,k,B.work.values[k]) end
end
draw=function()
    local v=S.effective(B.work.values)
    for i,k in ipairs(keys) do p.controls[i].value:SetText(T(S.display(k,v[k]))) end
    for i,m in ipairs(p.tracks) do
        local design=S.fields.design.choices[i]
        local style=F.copy(v) style.design=design
        local s=F.style.forView(style)
        m.accent=s.accent
        E.clearMeter(m) E.surface(m,style,s)
        m:Show()
        E.drawMeter(m,v,{name=T(design),flag=i%3==0 and "Locked" or "Open",start=0,finish=4,channel=B.channel},B.time)
        p.labels[i]:SetText(design==v.design and T("Current") or T(s.family))
    end
    p.direction.caption:SetText(T(B.channel and "Channel" or "Cast"))
    p.step.caption:SetText(string.format("%s     %.1f / 4 s",T("Sample"),B.time))
    p.note:SetText(v.castSurface=="Family" and not p.tracks[1].textured and "Comfort or quality settings suppress decorative artwork." or
        "Compare all nine designs at the same instant. Review changes only the cast settings. Compact linked bars keep a thin solid track.")
end
local function build()
    p=U.panel(1140,705) B.panel=p
    F.art.heading(p,399,T("Cast artwork"),"masthead")
    p.direction=U.button(p,423,16,176,44,"",function() B.channel=not B.channel draw() end)
    p.step=U.button(p,610,16,275,44,"",function() B.time=B.time>=3.5 and .5 or B.time+.5 draw() end)
    p.cancel=U.button(p,896,16,220,44,T("Cancel"),function() W.back("Layout") end)
    p.controls,p.tracks,p.labels={},{},{}
    for i,k in ipairs(keys) do
        local b=U.button(p,24,110+72*(i-1),346,61,"",function(self) S.next(B.work,self.key) draw() end)
        b.key=k U.label(b,13,0,187,61,T(S.fields[k].label),"copy")
        b.value=U.label(b,200,0,133,61,"","copy",amber,"RIGHT")
        p.controls[i]=b
    end
    for i=1,9 do
        local y=91+(i-1)*56
        p.labels[i]=U.label(p,389,y,121,49,"","lead",muted,"RIGHT")
        local m=U.box(p,528,y,588,49)
        U.rect(m,0,0,588,49,{.016,.028,.054})
        m.caption=U.label(m,15,0,309,34,"","entry")
        m.note=U.label(m,327,0,247,34,"","copy",amber,"RIGHT")
        m.progress=U.rect(m,0,43,1,6,muted,"ARTWORK")
        E.track(m) p.tracks[i]=m
    end
    p.studio=U.button(p,24,543,346,49,T("Cast studio"),function() stage() W.open(W.hub,F.castStudio) end)
    p.note=U.label(p,24,605,787,80,"","copy",muted)
    p.review=U.previewButton(p,843,621,273,51,T("Review"),function() stage() W.back("Review") end)
end
function B.open(hub)
    if not p then build() end
    B.work,B.time,B.channel=F.copy(hub.draft),2.5,false
    F.art.panel(p,F.style.forView(S.effective(B.work.values))) draw()
end
function B.release() B.work=nil end
