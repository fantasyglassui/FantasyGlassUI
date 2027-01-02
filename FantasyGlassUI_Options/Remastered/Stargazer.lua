local F=_G.FantasyGlassUI17
if not F then return end
local U,W,S,T=F.ui,F.workspace,F.settings,F.T
local B={}
F.starEditor=B
local p,draw
local designs={"Astral","Eclipse","Aurora"}
local samples={{"Voyager","AFBCHNTO"},{"Crown","AFBMDJE"},{"Compass","CGMRNIH"}}
local function update(pattern)
    if #pattern>12 then p.note:SetText("Twelve stars selected. Choose a selected star again to release it.") return end
    if #B.undo>=24 then table.remove(B.undo,1) end
    B.undo[#B.undo+1]=B.pattern
    B.pattern=pattern
    draw()
end
local function toggle(b)
    local pos=B.pattern:find(b.code,1,true)
    if pos then update(B.pattern:sub(1,pos-1)..B.pattern:sub(pos+1))
    else update(B.pattern..b.code) end
end
draw=function()
    local v=S.effective(W.hub.draft.values)
    v.design=B.design
    v.sky="Off"
    local s=F.style.forView(v)
    F.art.panel(p,s)
    F.art.layer(p.chart,"sky",s.rims and s.path..s.surface,0,0,678,430,.36,"BORDER")
    for i,b in ipairs(p.themes) do b:highlight(B.design==designs[i]) end
    for i,b in ipairs(p.sample) do b:highlight(B.pattern==samples[i][2]) end
    F.stars.trace(p.chart,B.pattern,s,0,0,678,430,true)
    for _,button in ipairs(p.sites) do
        local order=B.pattern:find(button.code,1,true)
        button.caption:SetText(button.code..(order and "  ·  "..order or ""))
        button.caption:SetTextColor(unpack(order and s.light or {.79,.81,.9}))
        button.star:SetVertexColor(s.accent[1],s.accent[2],s.accent[3],order and 1 or .46)
        if order then button.ring:Show() else button.ring:Hide() end
        button:highlight(order~=nil)
        button.surface:Hide()
    end
    p.name:SetText(B.design.."    /    "..#B.pattern.." of 12")
    p.order:SetText(#B.pattern>0 and B.pattern:gsub("(.)","%1  "):sub(1,-3) or "No stars selected")
    p.note:SetText(not s.rims and "Your comfort or detail settings hide panel decoration. The editor still shows the pattern."
        or "Select 2–12 stars in order. Select one again to remove it. The pattern appears on Celestial panels.")
    p.apply.caption:SetText(B.useTheme and T("Apply theme") or T("Pattern only"))
    p.apply:highlight(B.useTheme)
end
local function build()
    p=U.panel(1088,658)
    B.panel=p
    F.art.heading(p,465,T("Personal constellation"),"masthead")
    p.themes={}
    for i,design in ipairs(designs) do
        local name=design
        p.themes[i]=U.button(p,538+(i-1)*178,16,169,44,name,function() B.design=name draw() end)
    end
    p.chart=U.box(p,26,98,678,430)
    p.chart.panel=p
    U.rect(p.chart,0,0,678,430,{.012,.018,.057})
    p.sites={}
    for i=1,20 do
        local code=string.char(i+64)
        local x,y=F.stars.point(code,678,430)
        local b=U.button(p.chart,x-35,y-18,70,56,"",toggle)
        b.code=code
        b.star=W.art(b,"star",20,3,30,30,{1,1,1})
        b.ring=W.art(b,"ring_stars",16,-1,38,38,{.84,.88,1})
        U.rect(b,3,35,64,21,{.012,.018,.057},"BACKGROUND")
        W.move(b.caption,b,0,34)
        b.caption:SetSize(70,22)
        p.sites[i]=b
    end
    p.name=U.label(p,733,91,330,44,"","headline")
    p.order=U.label(p,733,147,330,68,"","subhead",{.83,.89,1})
    U.label(p,733,230,330,34,T("Starting patterns"),"copy")
    p.sample={}
    for i,item in ipairs(samples) do
        local pattern=item[2]
        p.sample[i]=U.button(p,733,275+(i-1)*57,328,48,T(item[1]),function() update(pattern) end)
    end
    p.apply=U.button(p,733,470,328,52,"",function() B.useTheme=not B.useTheme draw() end)
    p.note=U.label(p,29,532,1030,54,"","lead",{.83,.9,1})
    p.cancel=U.button(p,26,589,143,46,T("Cancel"),function() W.back("Studio") end)
    p.clear=U.button(p,181,589,143,46,T("Clear"),function() update("") end)
    p.undo=U.button(p,336,589,161,46,T("Undo edit"),function()
        if #B.undo>0 then B.pattern=table.remove(B.undo) draw() end
    end)
    p.review=U.previewButton(p,812,589,249,46,T("Review"),function()
        if not S.valid("starPattern",B.pattern) then p.note:SetText("Select at least two different stars first.") return end
        local d=W.hub.draft
        S.edit(d,"starPattern",B.pattern)
        S.edit(d,"sky","Personal")
        if B.useTheme then S.edit(d,"design",B.design) end
        W.back("Review")
    end)
end
function B.open(hub)
    if not p then build() end
    local v=hub.draft.values
    B.design=F.style.designs[v.design][1]=="Celestial" and v.design or "Astral"
    B.useTheme,B.pattern,B.undo=false,v.starPattern,{}
    draw()
end
function B.release() B.pattern,B.undo,B.design=nil,nil,nil end
