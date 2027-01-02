local F=_G.FantasyGlassUI17
if not F then return end
local S,U,W,T=F.settings,F.ui,F.workspace,F.T
local A={section=1}
F.composer=A
local panels={
    {"Identity","design","finish","portraits","portraitStyle","quality"},
    {"Vitals","displayHP","growth","barHeight","forecast","shields"},
    {"Group","party","low","debuff","roles","raidCues"},
    {"Combat","playerCast","cast","buttons","actionSource","cooldowns"},
    {"Access","font","contrast","plain","motion","workMode"},
}
local p,render
local function choose(index)
    A.section=index
    U.unfocus(p)
    render()
end
local function edit(k,delta)
    local old=F.copy(A.draft.values)
    if S.next(A.draft,k,delta) then
        A.history[#A.history+1]=old
        if #A.history>24 then table.remove(A.history,1) end
    end
    A.original=false
    render()
end
local function size(v)
    local compact=v.workMode=="Compact" or UIParent:GetWidth()<852
    local wide=not compact and v.workMode=="Studio" and UIParent:GetWidth()>=1120
    local width=compact and 566 or wide and 1130 or 954
    local height=compact and 944 or 596
    local left=wide and 640 or 494
    p:SetSize(width,height)
    p.fill:SetSize(width,height)
    p.line:SetWidth(width)
    W.move(p.mode,p,width-244,18)
    W.move(p.close,p,width-112,18)
    W.move(p.preview,p,compact and 56 or wide and 78 or 22,132)
    W.move(p.controls,p,compact and 64 or left,compact and 476 or 132)
    W.move(p.history,p,20,height-70)
    W.move(p.compare,p,164,height-70)
    W.move(p.review,p,width-202,height-70)
    W.move(p.note,p,22,height-117)
    p.note:SetWidth(width-44)
    local gap=(width-40)/5
    for i,b in ipairs(p.tabs) do
        W.move(b,p,20+gap*(i-1),74)
        b:SetWidth(gap-6)
        b.surface:SetWidth(gap-6)
        b.stripe:SetWidth(gap-6)
        b.caption:SetWidth(gap-14)
    end
    if wide then p.trim:Show() p.tail:Show() else p.trim:Hide() p.tail:Hide() end
    A.arrangement=compact and "Compact" or wide and "Studio" or "Standard"
    p.mode.caption:SetText(A.arrangement)
    if p.menuBar then F.menu.attach(W.hub,p) end
    U.fit(p)
end
local function preview(v,s)
    local c=p.preview
    c.name:SetText(s.family.."    /    "..v.design)
    c.name:SetTextColor(unpack(s.accent))
    c.surface:SetTexture(F.style.root..s.etching)
    c.surface:SetVertexColor(s.secondary[1],s.secondary[2],s.secondary[3],v.contrast and 0 or .13)
    c.mark:SetTexture(F.style.root..s.mark)
    c.mark:SetVertexColor(unpack(s.accent))
    c.stamp:SetText(A.original and T("Saved") or T("Draft"))
    local group=A.section==3
    local unit=c.lead
    F.units.format(unit,v,410,96,false,false)
    F.preview.draw(unit,F.preview.self({name="Mira",class="MAGE",hp=.63,value=6300,maximum=10000,power=.42,   -- (previews show you)
        incoming=.22,shield=v.shields and .18 or nil},v))
    F.units.format(c.other,v,410,group and 70 or 96,true,group,group)
    local other={name=group and "Tess" or "Warden",class="WARRIOR",
        hp=group and .41 or .09,value=group and 4100 or 900,maximum=10000,power=.67,
        role=group and "HEALER" or nil,threshold=v.low,
        effect=group and v.debuff~="Off" and v.debuff or nil}
    -- (previews show you) the group sample: your first member; the pair's: your target
    F.preview.draw(c.other,group and F.preview.member(1,other,v) or F.preview.target(other,v))
    U.paint(c.cast,s.secondary)
    c.cast:SetWidth(v.cast and 274 or 1)
    c.spell:SetText(v.cast and "Rift Bolt     /     0.8 s" or T("Target cast").."   ·   "..T("Off"))
    c.description:SetText(group and "Group sample   /   Tess at 41%" or "Sample data    ·    "..v.quality.."    ·    "..v.font.."%")
end
render=function()
    local d=A.draft
    local proposed=S.effective(d.values)
    local v=A.original and S.effective(d.base) or proposed
    local s=F.style.forView(v)
    size(proposed)
    F.art.panel(p,s)
    for i,b in ipairs(p.tabs) do b:highlight(A.section==i) end
    local section=panels[A.section]
    for i,b in ipairs(p.rows) do
        local key=section[i+1]
        b.key=key
        local value=d.values[key]
        b.label:SetText(T(S.fields[key].label))
        b.value:SetText(S.display(key,value))
        local fs=math.min(20,F.style.forView(proposed).size+1)
        U.font(b.label,fs)
        U.font(b.value,fs)
        b:highlight(value~=d.base[key])
    end
    p.compare.caption:SetText(A.original and T("Show draft") or T("Show saved"))
    p.review.caption:SetText(T("Review").."    ("..#S.changed(d)..")")
    p.note:SetText(A.original and "Saved preview. Controls still edit the draft." or
        "Select a sample or section. Left click advances, right click goes back. Changes wait for Apply.")
    preview(v,s)
end
local function build()
    p=U.panel(954,596)
    A.panel=p
    local cold={.68,.86,.98}
    p.trim=W.art(p,"collar",14,240,60,60,cold,.6)
    p.tail=W.art(p,"star",546,240,58,58,cold,.6)
    F.art.heading(p,288,T("Interface Studio"),"banner")
    p.mode=U.button(p,0,0,124,40,"",function() edit("workMode") end)
    p.close=U.button(p,0,0,92,40,T("Back"),function() W.back("Studio") end)
    p.tabs={}
    for i,t in ipairs(panels) do
        local k=i
        p.tabs[i]=U.button(p,0,0,100,42,T(t[1]),function() choose(k) end)
    end
    local c=U.box(p,22,132,454,332)
    p.preview=c
    U.rect(c,0,0,454,332,{.014,.025,.045})
    c.surface=W.art(c,"const_ring",74,0,324,324,cold,.11)
    c.mark=W.art(c,"gem_star",15,8,34,34,cold)
    c.name=U.label(c,58,8,290,34,"","copy")
    c.stamp=U.label(c,344,8,90,34,"","label",cold,"RIGHT")
    c.lead=F.units.card(c)
    c.lead.previewMira=true
    c.other=F.units.card(c)
    W.move(c.lead,c,22,50)
    W.move(c.other,c,22,160)
    c.cast=U.rect(c,22,276,274,3,cold,"ARTWORK")
    c.spell=U.label(c,22,282,410,22,"","label")
    c.description=U.label(c,22,304,410,22,"","small",cold)
    local function hit(x,y,w,h,index)
        local b=U.box(c,x,y,w,h,"Button")
        b:SetScript("OnClick",function() choose(index) end)
    end
    -- The tabs provide keyboard equivalents for the sample hot spots.
    hit(22,50,82,96,1)
    hit(104,50,328,96,2)
    hit(22,160,410,96,3)
    hit(22,266,410,42,4)
    local controls=U.box(p,0,0,438,332)
    p.controls=controls
    controls.panel=p
    p.rows={}
    for i=1,5 do
        local b=U.button(controls,0,(i-1)*66,438,58,"",function(self,mouse)
            edit(self.key,mouse=="RightButton" and -1 or 1)
        end)
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        b.label=U.label(b,12,0,196,58,"","copy")
        b.value=U.label(b,212,0,210,58,"","copy",cold,"RIGHT")
        p.rows[i]=b
    end
    p.note=U.label(p,0,0,840,44,"","label",cold)
    p.history=U.button(p,0,0,136,46,T("Undo edit"),function()
        if #A.history>0 then
            A.draft.values=table.remove(A.history)
            A.original=false
            render()
        end
    end)
    p.compare=U.button(p,0,0,156,46,"",function() A.original=not A.original render() end)
    p.review=U.button(p,0,0,182,46,T("Review"),function() W.back("Review") end)
end
function A.open(hub)
    if not p then build() end
    A.draft,A.original,A.history=hub.draft,false,{}
    render()
end
function A.release()
    A.draft,A.history=nil,nil
end
-- (17.0 in Fantasy Glass UI: previews show you) a roster or target change while open redraws the preview
F.preview.watch(function() if W.active==A and A.draft and p and p:IsShown() then render() end end)
