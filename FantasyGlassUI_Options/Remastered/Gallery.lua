local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,A=F.workspace,F.ui,F.T,F.settings,F.art
local G={}
F.gallery=G
local families={"Glass","Fantasy","Celestial"}
local taglines={"Cut crystal  /  Light and reflection","Worked metal  /  Enamel and relief","Starlight  /  Orbit and constellation"}
local p,draw
local function change(key,delta)
    S.next(G.draft,key,delta)
    draw()
end
local function family(index)
    local name=S.fields.design.choices[(index-1)*3+1]
    S.edit(G.draft,"design",G.last[index] or name)
    draw()
end
local function tile(b,v,name)
    local sample=S.resolve(v)
    sample.design=name
    local s=F.style.forView(sample)
    local selected=name==v.design
    b.design=name
    b.normal,b.chosen=s.bg,s.selection
    b:highlight(selected)
    U.paint(b.stripe,s.accent)
    b.name:SetText(T(name))
    b.name:SetTextColor(unpack(s.light))
    A.title(b.name,"hero",s)
    b.tag:SetText(selected and T("Selected") or T("Preview"))
    b.tag:SetTextColor(unpack(s.light))
    local scene=A.layer(b,"scene",F.finishUI.scenery(s),2,2,306,146,selected and 1 or .8,"BORDER")
    if scene then scene:SetTexCoord(0,1,0,.39) end
    F.finishUI.tint(b.rim,s.light,selected and 1 or .32)
    if selected then
        U.paint(b.markBase,s.bg,.96)
        b.mark:SetVertexColor(unpack(s.light))
        b.markBase:Show() b.mark:Show()
    else b.markBase:Hide() b.mark:Hide() end
    if scene then b.seal:Hide()
    else
        b.seal:Show()
        b.seal:SetVertexColor(unpack(s.light))
    end
    for i,c in ipairs({s.accent,s.secondary,s.light}) do U.paint(b.colours[i],c) end
end
draw=function()
    local v=S.effective(G.draft.values)
    local s=F.style.forView(v)
    local index=1
    for i,name in ipairs(families) do if name==s.family then index=i end end
    G.last[index]=v.design
    A.panel(p,s)
    for i,b in ipairs(p.tabs) do b:highlight(i==index) end
    for i,b in ipairs(p.tiles) do tile(b,v,S.fields.design.choices[(index-1)*3+i]) end
    p.caption:SetText(T(taglines[index]))
    p.caption:SetTextColor(unpack(s.light))
    p.sampleName:SetText(T(v.design).."    /    "..T("Sample data"))
    A.title(p.sampleName,"section",s)
    U.paint(p.sampleLine,s.accent,s.clean and .84 or .44)
    F.units.format(p.card,v,430,102,false,false)
    F.preview.draw(p.card,F.preview.self({name="Mira",class="MAGE",hp=.74,value=7400,maximum=10000,power=.51,   -- (previews show you)
        incoming=.12,shield=v.shields and .18 or nil},v))
    for _,b in ipairs(p.options) do
        b.value:SetText(T(S.display(b.key,G.draft.values[b.key])))
        b:highlight(G.draft.values[b.key]~=W.hub.draft.values[b.key])
    end
    if s.clean then p.note:SetText(T("Clean presentation active. Detailed artwork is hidden."))
    elseif index~=3 then p.note:SetText(T("Constellations appear on Celestial surfaces."))
    else p.note:SetText(T("Sky selection stays personal to this design draft.")) end
end
local function build()
    p=U.panel(1010,665)
    G.panel=p
    A.heading(p,356,T("Design Gallery"),"poster")
    p.tabs={}
    for i,name in ipairs(families) do
        local index=i
        p.tabs[i]=U.button(p,395+(i-1)*199,16,191,42,T(name),function() family(index) end)
    end
    p.caption=U.label(p,26,66,952,36,"","copy")
    p.tiles={}
    for i=1,3 do
        local b=U.button(p,26+(i-1)*324,108,310,244,"",function(self)
            S.edit(G.draft,"design",self.design)
            draw()
        end)
        b.uiKind="choice"
        b.rim=F.finishUI.edge(b,0,0,310,244)
        b.seal=F.finishUI.icon(b,8,119,42,72)
        b.markBase=U.rect(b,267,10,32,32,{1,1,1},"ARTWORK")
        b.mark=U.rect(b,272,15,22,22,{1,1,1},"OVERLAY")
        b.mark:SetTexture(F.finishUI.root.."Review")
        b.name=U.label(b,10,146,290,38,"","feature",nil,"CENTER")
        b.colours={}
        for k=1,3 do b.colours[k]=U.rect(b,106+(k-1)*34,192,30,4,{1,1,1},"ARTWORK") end
        b.tag=U.label(b,10,203,290,30,"","label",nil,"CENTER")
        p.tiles[i]=b
    end
    p.sampleName=U.label(p,26,373,440,40,"","section")
    p.sampleLine=U.rect(p,26,415,430,1,{1,1,1},"ARTWORK")
    p.card=F.units.card(p)
    p.card.previewMira=true
    W.move(p.card,p,26,424)
    p.options={}
    for i,key in ipairs({"material","finish","sky","typeface"}) do
        local b=U.button(p,494+((i-1)%2)*249,380+math.floor((i-1)/2)*80,240,70,"",function(self,mouse)
            change(self.key,mouse=="RightButton" and -1 or 1)
        end)
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        b.key=key
        F.finishUI.icon(b,26,207,24,22)
        U.label(b,14,3,212,28,T(S.fields[key].label),"label",{.75,.83,.92})
        b.value=U.label(b,14,30,190,34,"","subhead")
        p.options[i]=b
    end
    p.note=U.label(p,26,536,948,44,"","lead",{.76,.86,.98})
    p.cancel=U.button(p,26,592,168,50,T("Cancel"),function() W.back("Studio") end)
    p.reset=U.button(p,206,592,168,50,T("Reset preview"),function()
        G.draft,G.last=F.copy(W.hub.draft),{}
        draw()
    end)
    p.trims=U.button(p,387,592,183,50,T("Signature trim"),function()
        W.hub.draft.values=G.draft.values
        W.open(W.hub,F.signatures)
    end)
    p.studio=U.button(p,584,592,196,50,T("Interface Studio"),function()
        W.hub.draft.values=G.draft.values
        W.open(W.hub,F.composer)
    end)
    p.review=U.previewButton(p,792,592,192,50,T("Review"),function()
        W.hub.draft.values=G.draft.values
        W.back("Review")
    end)
    p.review.uiKind,p.review.captionFloor="primary",16
end
function G.open(hub)
    if not p then build() end
    G.draft,G.last=F.copy(hub.draft),{}
    draw()
end
function G.release() G.draft,G.last=nil,nil end
-- (17.0 in Fantasy Glass UI: previews show you) a roster or target change while open redraws the sample card
F.preview.watch(function() if W.active==G and G.draft and p and p:IsShown() then draw() end end)
