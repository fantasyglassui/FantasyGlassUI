local F=_G.FantasyGlassUI17
if not F then return end
local A,U,S,W,C,T=F.art,F.ui,F.settings,F.workspace,F.client,F.T
local B,I={},{}
F.showcase,F.ink=B,I
-- Both workspaces share an isolated preview. Only Review publishes a draft.
local keys={"design","quality","finish","portraitTrim","contrast","plain","motion","typeface","font","panelShade","controlSize","lineArt","headerArt"}
local function begin(view,hub,prior)
    view.work=F.copy(hub.draft)
    if type(prior)=="table" and prior.values and prior.character==view.work.character and prior.revision==view.work.revision then
        for _,k in ipairs(keys) do S.edit(view.work,k,prior.values[k]) end
    end
end
local function stage(view)
    local d=W.hub.draft
    if view.work.character~=d.character or view.work.revision~=d.revision then return end
    for _,k in ipairs(keys) do S.edit(d,k,view.work.values[k]) end
    W.back("Review")
end
local function footer(p,view,other,title)
    p.cancel=U.button(p,24,617,158,46,T("Cancel"),function() W.back("Studio") end)
    p.reset=U.button(p,193,617,209,46,T("Reset preview"),function()
        begin(view,W.hub) view.draw()
    end)
    p.link=U.button(p,414,617,254,46,T(title),function() W.open(W.hub,other,view.work) end)
    p.review=U.previewButton(p,889,617,222,46,T("Review"),function() stage(view) end)
end
local function option(p,view,k,x,y,w,h)
    local b=U.button(p,x,y,w,h,"",function(_,mouse)
        S.next(view.work,k,mouse=="RightButton" and -1 or 1)
        view.draw()
    end)
    if b.RegisterForClicks then b:RegisterForClicks("LeftButtonUp","RightButtonUp") end
    b.key=k
    b.label=U.label(b,12,1,w-24,26,T(S.fields[k].label),"label")
    b.value=U.label(b,12,25,w-24,h-28,"","entry")
    p.options[#p.options+1]=b
end
local function updateOptions(p,view,s)
    for _,b in ipairs(p.options) do
        local text=T(S.display(b.key,view.work.values[b.key]))
        b.value:SetText(text)
        b.helpText=T(S.fields[b.key].label).."  /  "..text
        b:highlight(view.work.values[b.key]~=W.hub.draft.values[b.key])
        b.label:SetTextColor(unpack(A.ink(s.muted,b.selected and s.selection or s.button,s.minimum)))
        b.value:SetTextColor(unpack(b.selected and s.activeInk or s.light))
        A.font(b.value,s.controlSize+2,s,false)
    end
end
local function rowTheme(b,s,selected)
    b.normal,b.chosen=s.bg,s.selection
    U.decorate(b,s)
    b:highlight(selected)
    b.name:SetTextColor(unpack(selected and s.activeInk or s.title))
    A.font(b.name,"entry",s,true)
    b.helpText=T(s.family).."   /   "..T(b.design)..(selected and "   /   "..T("Selected") or "")
end
local function choose(view,b)
    S.edit(view.work,"design",b.design)
    view.draw()
end
local function build()
    local p=U.panel(1136,688)
    B.panel=p
    A.heading(p,475,T("Design preview"),"masthead")
    p.rows,p.options={},{}
    p.family=U.label(p,503,14,603,45,"","section",nil,"RIGHT")
    for i,name in ipairs(S.fields.design.choices) do
        local y=86+(i-1)*56+math.floor((i-1)/3)*10
        local b=U.button(p,24,y,274,51,"",function(self) choose(B,self) end)
        b.design=name
        b.name=U.label(b,52,0,195,49,T(name),"entry")
        b.index=U.label(b,6,0,39,49,string.format("%02d",i),"label",nil,"CENTER")
        b.check=U.label(b,247,0,21,49,"","subhead",nil,"CENTER")
        p.rows[i]=b
    end
    p.plate=U.rect(p,315,86,541,508,{0,0,0})
    p.rule=U.rect(p,315,86,541,2,{1,1,1},"BORDER")
    p.name=U.label(p,332,100,507,48,"","showcase",nil,"CENTER")
    p.mode=U.label(p,326,148,519,32,"","copy",nil,"CENTER")
    p.noArt=U.label(p,344,213,483,147,"","section",nil,"CENTER")
    p.sample=U.label(p,350,403,471,32,T("Sample unit"),"lead",nil,"CENTER")
    p.box=U.box(p,358,441,455,103)
    p.card=F.units.card(p.box)
    p.card.previewMira=true
    W.move(p.card,p.box,0,0)
    p.frame=U.label(p,325,548,521,38,"","copy",nil,"CENTER")
    for i,key in ipairs({"quality","finish","portraitTrim","motion","contrast","plain","controlSize"}) do
        option(p,B,key,873,86+(i-1)*74,238,64)
    end
    footer(p,B,I,"Contrast review")
end
function B.draw()
    local p=B.panel
    local v=S.effective(B.work.values)
    local s=F.style.forView(v)
    A.panel(p,s)
    updateOptions(p,B,s)
    for _,b in ipairs(p.rows) do
        local theme=F.style.forView(v,b.design)
        rowTheme(b,theme,v.design==b.design)
        local seal=A.layer(b,"seal",theme.starcut and theme.starcut.."seal",5,4,43,43,1,"ARTWORK")
        if seal then b.index:Hide() else b.index:Show() end
        b.check:SetText(b.selected and ">" or "")
    end
    U.paint(p.plate,{s.bg[1]*.48,s.bg[2]*.48,s.bg[3]*.65})
    U.paint(p.rule,s.accent)
    p.name:SetText(T(v.design)) p.name:SetTextColor(unpack(s.light))
    p.family:SetText(T(s.family).."    /    "..T(v.quality).."    /    "..T(v.motion))
    p.mode:SetText(T(({Glass="Cut crystal",Fantasy="Handcrafted metal",Celestial="Orbital tracery"})[s.family]))
    p.mode:SetTextColor(unpack(s.title))
    local art=A.layer(p,"scene",s.starcut and s.starcut.."scene",342,167,488,244,1,"ARTWORK")
    p.noArt:SetText(art and "" or T(s.starcut and "Artwork unavailable" or "Decorations hidden"))
    local w,h=F.layout.dimensions(v)
    w,h=math.max(w,370),math.max(h,90)
    local scale=math.min(455/w,103/h,1)
    p.card:SetScale(scale)
    W.move(p.box,p,585-w*scale/2,441+(103-h*scale)/2)
    F.units.format(p.card,v,w,h,false,false,false)
    F.units.draw(p.card,{name=T("Starlight"),class="MAGE",hp=.76,power=.55,value=760,maximum=1000})
    p.frame:SetText(T("Portrait frame").."   /   "..T(p.card.showPortrait and p.card.portrait.frameStyle or "Hidden"))
    p.frame:SetTextColor(unpack(s.light))
end
function B.open(hub,prior)
    if not B.panel then build() end
    begin(B,hub,prior) B.draw()
end
function B.release() B.work=nil end

-- Fixed material swatches keep the measured ink and its actual backing together.
local columns={"Title ink","Muted text","Secondary","Selection"}
local function measure()
    local p=I.panel
    local state=U.clipped(p.sample)
    p.fit:SetText(T("Text fit").."   /   "..T(state==true and "Clipped" or state==false and "Fits" or "Unknown"))
end
local function buildInk()
    local p=U.panel(1136,688)
    I.panel=p
    A.heading(p,468,T("Contrast review"),"masthead")
    p.options,p.rows={},{}
    p.goal=U.label(p,494,14,611,45,"","entry",nil,"RIGHT")
    U.label(p,36,80,196,45,T("Visual design"),"copy")
    for i,label in ipairs(columns) do U.label(p,231+119*(i-1),76,117,54,T(label),"lead",nil,"CENTER") end
    for i,name in ipairs(S.fields.design.choices) do
        local b=U.button(p,24,132+(i-1)*50,684,46,"",function(self) choose(I,self) end)
        b.design=name b.cells={}
        b.name=U.label(b,13,0,187,45,T(name),"entry")
        for j=1,4 do
            local x=207+(j-1)*119
            b.cells[j]={bg=U.rect(b,x,3,114,39,{0,0,0},"BORDER"),text=U.label(b,x,3,114,39,"","copy",nil,"CENTER")}
        end
        p.rows[i]=b
    end
    p.surface=U.rect(p,727,90,384,216,{0,0,0},"BORDER")
    p.name=U.label(p,743,99,352,44,"","hero")
    p.sample=U.label(p,743,149,352,54,T("Current objective complete"),"subhead")
    if p.sample.SetWordWrap then p.sample:SetWordWrap(false) end
    p.font=U.label(p,743,207,352,44,"","lead")
    p.fit=U.label(p,743,254,352,42,"","copy")
    for i,key in ipairs({"typeface","font","contrast","panelShade"}) do
        option(p,I,key,727+(i-1)%2*196,319+math.floor((i-1)/2)*77,188,68)
    end
    p.note=U.label(p,734,478,366,111,T("Solid colours only. Check text fit in the game."),"copy")
    footer(p,I,B,"Design preview")
    p:SetScript("OnShow",measure)
end
function I.draw()
    local p=I.panel
    local v=S.effective(I.work.values)
    local s=F.style.forView(v)
    A.panel(p,s)
    updateOptions(p,I,s)
    for _,b in ipairs(p.rows) do
        local theme=F.style.forView(v,b.design)
        rowTheme(b,theme,b.design==v.design)
        local colours={theme.title,theme.muted,theme.quietInk,theme.activeInk}
        for j,cell in ipairs(b.cells) do
            local bg=j==4 and theme.selection or theme.bg
            U.paint(cell.bg,bg)
            cell.ratio=A.ratio(colours[j],bg)
            cell.text:SetTextColor(unpack(colours[j]))
            cell.text:SetText(string.format("%.2f : 1",cell.ratio))
        end
    end
    p.goal:SetText(T("Text target").."   /   "..s.minimum.." : 1")
    U.paint(p.surface,s.bg)
    p.name:SetText(T(v.design))
    p.name:SetTextColor(unpack(s.title))
    local size=math.floor(16*v.font/100+.5)
    local applied=A.font(p.sample,size,s,true)
    p.sample:SetTextColor(unpack(s.light))
    p.font:SetText(T(applied=="Game" and "Game font" or v.typeface).."    /    "..size.."    /    "..(C.get(GetLocale) or "?"))
    p.note:SetTextColor(unpack(s.light))
    measure()
end
function I.open(hub,prior)
    if not I.panel then buildInk() end
    begin(I,hub,prior) I.draw()
end
function I.release() I.work=nil end
