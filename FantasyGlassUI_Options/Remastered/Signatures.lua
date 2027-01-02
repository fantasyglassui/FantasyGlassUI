local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client
local B={}
F.signatures=B
local p,draw
local A=F.art
local muted={.74,.84,.93}
local keys={"lineArt","headerArt","finish"}
local function choose(b)
    S.edit(B.work,"design",b.design)
    draw()
end
draw=function()
    local v=S.effective(B.work.values)
    local s=F.style.forView(v)
    A.panel(p,s)
    for i,k in ipairs(keys) do
        p.options[i].caption:SetText(T(S.fields[k].label).."   /   "..T(S.display(k,v[k])))
        p.options[i]:highlight(W.hub.draft.values[k]~=B.work.values[k])
    end
    for i,b in ipairs(p.tiles) do
        local style=F.style.forView(v,b.design)
        b.normal,b.chosen=style.bg,style.selection
        U.decorate(b,style)
        b:highlight(v.design==b.design)
        b.name:SetTextColor(unpack(style.light))
        A.font(b.name,"banner",style,true)
        A.layer(b,"skyline",not style.clean and not style.solid and style.path.."splash",1,1,338,125,.33)
        A.layer(b,"badge",style.rims and v.headerArt and style.path.."crest",10,7,65,65,1,"ARTWORK")
        A.layer(b,"linework",style.filigree,12,74,316,42,v.lineArt=="Ornate" and 1 or .78,"ARTWORK")
        b.family:SetText(T(style.family)..(b.selected and "    /    "..T("Selected") or ""))
    end
    local reason=s.clean and "Comfort, quality or material settings hide detailed trim." or v.finish=="Minimal" and "Minimal frames hide trim."
        or not v.headerArt and "Enable the header crest to see trim." or v.lineArt=="Off" and "Trim is off." or "Review applies the selected design and trim to your draft."
    p.note:SetText(v.design.."    /    "..reason)
end
local function build()
    p=U.panel(1096,660)
    B.panel=p
    A.heading(p,365,T("Signature trim"),"masthead")
    p.options,p.tiles={},{}
    for i,k in ipairs(keys) do
        local key=k
        p.options[i]=U.button(p,408+(i-1)*224,16,216,44,"",function() S.next(B.work,key) draw() end)
    end
    for i,name in ipairs(S.fields.design.choices) do
        local b=U.button(p,24+(i-1)%3*354,99+math.floor((i-1)/3)*142,340,128,"",choose)
        b.design=name
        b.name=U.label(b,85,7,248,38,name,"banner")
        b.family=U.label(b,86,41,245,29,"","lead",muted)
        p.tiles[i]=b
    end
    p.note=U.label(p,24,521,1048,52,"","entry")
    p.back=U.button(p,24,588,166,46,T("Cancel"),function() W.back("Studio") end)
    p.reset=U.button(p,200,588,211,46,T("Reset preview"),function() B.work=F.copy(W.hub.draft) draw() end)
    p.showcase=U.button(p,424,588,240,46,T("Design preview"),function() W.open(W.hub,F.showcase,B.work) end)
    p.review=U.previewButton(p,856,588,216,46,T("Review"),function()
        S.edit(W.hub.draft,"design",B.work.values.design)
        for _,k in ipairs(keys) do S.edit(W.hub.draft,k,B.work.values[k]) end
        W.back("Review")
    end)
end
function B.open(hub)
    if not p then build() end
    B.work=F.copy(hub.draft)
    draw()
end
function B.release() B.work=nil end
