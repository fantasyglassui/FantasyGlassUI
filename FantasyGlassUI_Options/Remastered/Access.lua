local F=_G.FantasyGlassUI17
if not F then return end
local U,S,W,T=F.ui,F.settings,F.workspace,F.T
local A={}
F.access=A
local p,draw
local steps={
    {"Text and reading","font","Read the unit name, health and warning together. Try a size you can read at a glance."},
    {"Separation","contrast","Compare the edge, text and backing. The Low label also identifies a warning without relying on colour."},
    {"Colour vision","colorVision","Health, warnings, casts and debuff kinds in colours kept apart for your colour vision. The design's own colours stay."},   -- (17.0 in Fantasy Glass UI: colour vision)
    {"Motion","motion","Still disables window entrance animation. No animation plays during setup."},
    {"Decoration","plain","Plain view removes portraits, locks motion to Still and enables strong contrast while active."},
    {"Keyboard","focusRing","Compare the focus bar below. Bind Previous choice, Next choice and Press choice in the game controls."},
}
local function brightness(rgb)
    local sum=0
    for i,k in ipairs({.2126,.7152,.0722}) do
        local c=rgb[i]
        sum=sum+k*(c<=.04045 and c/12.92 or ((c+.055)/1.055)^2.4)
    end
    return sum
end
local function inspect(v,s)
    local findings={}
    local function note(text) findings[#findings+1]=text end
    local checks,cut=0,0
    for _,pair in ipairs({{"Unit name",p.card.name},{"Health",p.card.amount},{"Party warning",p.group.low},{"Reading sample",p.reading}}) do
        local result=F.client.get(pair[2].IsTruncated,pair[2])
        if type(result)=="boolean" then
            checks=checks+1
            if result then cut=cut+1 note(pair[1].." clipped · try Plain view or more space") end
        end
    end
    if checks<4 then note("Some clipping checks unavailable · inspect by eye") end
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    if w<p:GetWidth()+16 or h<p:GetHeight()+16 then note("Scaled window · confirm the sample is legible") end
    local plan=F.layout.simulate(v,w,h,v.raid and 40 or 0)
    for _,msg in ipairs(plan.warnings) do note(msg) end
    if F.quiet then note("Quiet overrides contrast and motion") end
    if v.plain then note("Plain view overrides motion and portraits") end
    local ratio=1.05/(brightness(s.bg)+.05)
    A.result={measured=checks,cut=cut,ratio=ratio,findings=findings}
    p.metrics:SetText(string.format("White on sample backing  %.1f:1     /     Measured %d of 4",ratio,checks))
    p.detail:SetText(#findings==0 and "Check readability, focus and colour cues on your display. Sample checks cover only these labels."
        or table.concat(findings,"\n"))
end
draw=function()
    local v=S.effective(A.work.values)
    local s=F.style.forView(v)
    F.art.panel(p,s)
    U.paint(p.sampleBG,s.bg)
    p.caption:SetText(s.family.."   /   "..v.design.."   ·   "..v.font.."%   ·   "..v.motion)
    F.units.format(p.card,v,396,100,false,false)
    F.preview.draw(p.card,F.preview.self({name="Dawnwatcher",class="PRIEST",hp=.72,value=7200,maximum=10000,power=.48},v))   -- (previews show you)
    F.units.format(p.group,v,396,76,false,true,true)
    F.preview.draw(p.group,F.preview.member(1,{name="Tess",role="HEALER",hp=.29,value=2900,maximum=10000,threshold=45,effect="Magic"},v))
    U.font(p.reading,s.size)
    p.marker:SetWidth(v.focusRing=="Strong" and 10 or 4)
    local item=steps[A.index]
    p.title:SetText(item and T("Accessibility Setup") or T("Accessibility Inspector"))
    p.heading:SetText(item and (A.index.." / "..#steps.."     "..T(item[1])) or T("Preview checks"))
    p.next.caption:SetText(item and (A.index==#steps and T("Inspect") or T("Next")) or T("Check again"))
    p.previous.caption:SetText(A.index==1 and T("Skip") or T("Previous"))
    if item then
        p.detail:SetText(item[3])
        p.metrics:SetText(T(S.fields[item[2]].label).."    /    "..T(S.display(item[2],A.work.values[item[2]])))
        p.change.caption:SetText(T("Change"))
        p.option.caption:SetText(T("Reset step"))
    else
        p.change.caption:SetText(T("Try plain view"))
        p.option.caption:SetText(T("Undo suggestion"))
        inspect(v,s)
    end
end
local function build()
    p=U.panel(954,560)
    A.panel=p
    p.title=U.label(p,24,14,706,48,"","hero")
    W.art(p,"gem_star",876,16,40,40,{.65,.88,1})
    U.rect(p,22,76,438,380,{.012,.024,.043},"BORDER")
    p.caption=U.label(p,42,88,398,40,"","copy",{.67,.89,1})
    p.card=F.units.card(p)
    p.group=F.units.card(p)
    W.move(p.card,p,42,136)
    W.move(p.group,p,42,246)
    p.sampleBG=U.rect(p,42,336,396,96,{0,0,0},"ARTWORK")
    p.marker=U.rect(p,42,336,4,96,{1,.91,.42},"OVERLAY")
    p.reading=U.label(p,62,338,364,92,"Dawnwatcher   /   72%\nTess   ·   Low   ·   Magic","subhead")
    p.heading=U.label(p,486,76,440,54,"","banner")
    p.metrics=U.label(p,486,130,434,54,"","copy",{.71,.9,1})
    p.detail=U.label(p,486,184,438,186,"","copy")
    p.detail:SetJustifyV("TOP")
    p.change=U.button(p,486,390,202,54,"",function(_,mouse)
        local step=steps[A.index]
        if step then S.next(A.work,step[2],mouse=="RightButton" and -1 or 1)
        else
            if not A.suggestion then A.suggestion=F.copy(A.work.values) end
            S.edit(A.work,"plain",true)
            S.edit(A.work,"focusRing","Strong")
        end
        draw()
    end)
    p.change:RegisterForClicks("LeftButtonUp","RightButtonUp")
    p.option=U.button(p,702,390,222,54,"",function()
        local step=steps[A.index]
        if step then S.edit(A.work,step[2],W.hub.draft.values[step[2]])
        elseif A.suggestion then A.work.values=A.suggestion A.suggestion=nil end
        draw()
    end)
    p.cancel=U.button(p,22,484,180,52,T("Cancel setup"),function() W.back("Comfort") end)
    p.previous=U.button(p,330,484,184,52,"",function()
        A.suggestion=nil
        A.index=A.index==1 and #steps+1 or A.index-1
        draw()
    end)
    p.next=U.button(p,528,484,184,52,"",function()
        A.index=math.min(#steps+1,A.index+1)
        draw()
    end)
    p.review=U.previewButton(p,726,484,198,52,T("Review"),function()
        W.hub.draft.values=F.copy(A.work.values)
        W.back("Review")
    end)
end
function A.open(hub,section)
    if not p then build() end
    A.index=section=="Inspect" and #steps+1 or 1
    A.work=F.copy(hub.draft)
    draw()
end
function A.release() A.work,A.suggestion,A.result=nil,nil,nil end
-- (17.0 in Fantasy Glass UI: previews show you) a roster or target change while open redraws the sample cards
F.preview.watch(function() if W.active==A and A.work and p and p:IsShown() then draw() end end)
