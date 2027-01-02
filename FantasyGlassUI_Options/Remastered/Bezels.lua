local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.bezels=B
local p,draw
local keys={"portraitTrim","portraitTone","portraitShape","portraitStyle","portraitSize","portraits"}
local classes={"MAGE","DRUID","WARRIOR","PRIEST","SHAMAN","ROGUE","PALADIN","WARLOCK","HUNTER"}
local function stage()
    for _,k in ipairs(keys) do S.edit(W.hub.draft,k,B.work.values[k]) end
end
draw=function()
    local source=B.work.values
    for i,k in ipairs(keys) do p.controls[i].value:SetText(T(S.display(k,source[k]))) end
    for i,name in ipairs(S.fields.design.choices) do
        local v=F.copy(source)
        v.design=name
        v=S.effective(v)
        local card=p.cards[i]
        card.previewMira=true
        local w,h=F.layout.dimensions(v)
        w=math.max(340,w)
        h=math.max(92,h)
        card:SetScale(math.min(1,350/w,99/h))
        F.units.format(card,v,w,h,B.reverse,false,false)
        F.units.draw(card,{name=T(name),class=classes[i],hp=.83,power=.61,value=83,maximum=100})
        p.family[i]:SetText(T(F.style.forView(v).family).."    /    "..T(card.showPortrait and card.portrait.frameStyle or "Hidden"))
    end
    p.flip.caption:SetText(T(B.reverse and "Target" or "Player"))
    p.note:SetText(not p.cards[1].showPortrait and "Portraits are hidden by the current settings." or
        source.portraitTrim=="Family" and p.cards[1].portrait.frameStyle~="Family" and "Comfort or detail settings suppress family artwork." or
        "Compare all nine designs without changing themes. The Portrait source uses a sample face. Brightness affects Family frames.")
end
local function build()
    p=U.panel(1152,702) B.panel=p
    F.art.heading(p,435,T("Portrait gallery"),"masthead")
    p.flip=U.button(p,476,16,184,44,"",function() B.reverse=not B.reverse draw() end)
    p.frames=U.button(p,671,16,252,44,T("Unit Frame Designer"),function() stage() W.open(W.hub,F.frameDesigner,"Portrait") end)
    p.cancel=U.button(p,934,16,193,44,T("Cancel"),function() W.back("Studio") end)
    p.cards,p.controls,p.family={},{},{}
    for i,k in ipairs(keys) do
        local b=U.button(p,24+185*(i-1),83,177,69,"",function(self) S.next(B.work,self.key) draw() end)
        U.label(b,10,3,157,30,T(S.fields[k].label),"label",muted)
        b.key=k b.value=U.label(b,10,32,157,32,"","entry",amber)
        p.controls[i]=b
    end
    for i=1,9 do
        local x,y=25+(i-1)%3*373,166+math.floor((i-1)/3)*144
        p.family[i]=U.label(p,x,y,349,34,"","lead",muted)
        local box=U.box(p,x,y+36,350,99)
        local card=F.units.card(box)
        W.move(card,box,0,0)
        p.cards[i]=card
    end
    p.note=U.label(p,24,605,829,76,"","copy",muted)
    p.review=U.previewButton(p,883,618,243,51,T("Review"),function() stage() W.back("Review") end)
end
function B.open(hub)
    if not p then build() end
    B.work=F.copy(hub.draft) B.reverse=false
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values))) draw()
end
function B.release() B.work=nil end
