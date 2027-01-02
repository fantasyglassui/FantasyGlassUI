local F=_G.FantasyGlassUI17
if not F then return end
local U,W,S,T=F.ui,F.workspace,F.settings,F.T
local A={}
F.setup=A
local p,draw
local tabs={"Comfort","Experience","Design","Layout"}
local names={"Readability first","Choose an experience","Choose a design","Choose a layout"}
local tips={
    "Combine reading presets. A smaller preset never reduces your current text size.",
    "Choose which readouts to enable. Custom restores the incoming experience choices.",
    "Preview all three families. This choice leaves the layout, text size and motion alone.",
    "Check the base placement on this display. Context rules can still choose another layout."}
local function same(a,b)
    for _,field in ipairs(S.ordered) do if a[field.id]~=b[field.id] then return false end end
    return true
end
local function selectOption(i)
    local d=A.work
    if A.page==1 then F.library.applyComfort(d,i)
    elseif A.page==2 then
        local name=S.fields.experience.choices[i]
        if name=="Custom" then
            for key in pairs(S.experienceFields) do d.values[key]=W.hub.draft.values[key] end
            d.values.experience=W.hub.draft.values.experience
        else S.edit(d,"experience",name) end
    elseif A.page==3 then S.edit(d,"design",S.fields.design.choices[i])
    else S.edit(d,"layout",S.fields.layout.choices[i]) end
    draw()
end
local function active(preset,v)
    for k,value in pairs(preset) do
        if k=="font" then
            if v.font<value then return false end
        elseif k~=1 and value~=v[k] then return false end
    end
    return true
end
draw=function()
    local values=A.work.values
    local v=S.effective(values)
    local s=F.style.forView(v)
    F.art.panel(p,s)
    for i,b in ipairs(p.tabs) do b:highlight(A.page==i) end
    p.title:SetText(T(names[A.page]))
    local key=({false,"experience","design","layout"})[A.page]
    local list=key and S.fields[key].choices or F.library.comfort
    for i,b in ipairs(p.options) do
        if list[i] then
            local name=key and list[i] or list[i][1]
            local designs=A.page==3
            local width,height=designs and 175 or 268,designs and 118 or 49
            local cols=designs and 3 or 2
            local x,y=24+(i-1)%cols*(width+9),140+math.floor((i-1)/cols)*(height+7)
            W.move(b,p,x,y)
            U.sizeButton(b,width,height)
            local scene=designs and F.finishUI.scenery(s) and F.finishUI.root.."Realms"
            local image=F.art.layer(b,"landscape",scene,3,3,169,73,1,"BORDER")
            if image then
                F.finishUI.thumbnail(image,name,F.style.designs[name][1])
                W.move(b.caption,b,4,76)
                b.caption:SetHeight(38)
            else W.move(b.caption,b,4,0) end
            b.caption:SetText(T(name))
            b.helpText=designs and T(F.style.designs[name][1]).."  /  "..T(name) or nil
            b:highlight(key and values[key]==name or not key and active(list[i],values))
            b:Show()
        else b:Hide() end
    end
    local landscape=F.art.layer(p,"vista",F.finishUI.scenery(s),592,88,464,324,1,"BORDER")
    if landscape then
        landscape:SetTexCoord(0,1,0,.55)
        F.finishUI.skin(p.shadow,"Shade",s.bg)
        p.shadow:Show()
    else p.shadow:Hide() end
    F.finishUI.tint(p.border,s.light,.35)
    F.units.format(p.card,v,402,116,false,false)
    F.preview.draw(p.card,F.preview.self({name="Mira",hp=.78,value=7800,maximum=10000,power=.64,class="MAGE"},v))   -- (previews show you)
    local result=F.layout.simulate(v,UIParent:GetWidth(),UIParent:GetHeight(),v.raid and 40 or 0)
    local warning=table.concat(result.warnings,"   /   ")
    p.fit:SetText(#warning>0 and warning or T(v.hud and "HUD fits the current display." or "Sample only. Companion HUD is off."))
    p.hud.caption:SetText(T("Companion HUD").."    /    "..S.display("hud",values.hud))
    p.hud:highlight(values.hud)
    if F.legacy and F.legacy.offer() then p.legacy:Show() else p.legacy:Hide() end
    p.family:SetText(T(s.family).."    /    "..T(v.design))
    p.family:SetTextColor(unpack(s.light))
    p.details:SetText(T(values.experience).."    /    "..T(values.layout)..(values.layout~=v.layout and "  >  "..T(v.layout) or "")
        .."\n"..v.font.."%    /    "..T(v.motion).."    /    "..T(v.quality)
        .."\nHUD "..T(S.display("hud",v.hud)).."    /    "..T("Party").." "..T(S.display("party",v.party)).."    /    "..T("Raid").." "..T(S.display("raid",v.raid)))
    p.tip:SetText(T(tips[A.page]))
    p.next.caption:SetText(A.page==4 and T("First step") or T("Next"))
    p.review.caption:SetText(T("Review").."    /    "..#S.changed(A.work))
    p.status:SetText(T(A.message or "Your current settings stay active until Apply. Pause saves this draft for the session."))
end
local function build()
    p=U.panel(1080,660)
    A.panel=p
    F.art.heading(p,331,T("Guided setup"),"poster")
    p.tabs,p.options={},{}
    for i,name in ipairs(tabs) do
        local page=i
        p.tabs[i]=U.button(p,368+(i-1)*174,16,166,44,T(name),function()
            A.page,A.message=page,nil
            U.unfocus(p)
            draw()
        end)
    end
    p.title=U.label(p,26,79,544,48,"","banner")
    for i=1,14 do
        local id=i
        p.options[i]=U.button(p,24+(i-1)%2*277,140+math.floor((i-1)/2)*56,268,49,"",function()
            A.message=nil
            selectOption(id)
        end)
    end
    p.tip=U.label(p,26,530,542,63,"","lead",{.77,.87,.98})
    U.rect(p,592,88,464,436,{.011,.025,.05},"BORDER")
    p.shadow=U.rect(p,592,88,464,324,{0,0,0},"ARTWORK")
    p.border=F.finishUI.edge(p,592,88,464,436)
    p.hud=U.button(p,617,107,414,44,"",function()
        if W.active~=A or not A.work or F.client.locked() then return end
        S.edit(A.work,"hud",not A.work.values.hud)
        A.message=nil
        draw()
    end)
    p.hud.captionFloor=16
    -- (17.0) A 16.2 profile for this character: a step that opens its review (Profiles > Legacy). The setup draft
    -- is paused as on any other way out; nothing of 16.2 is applied before its own review.
    p.legacy=U.button(p,617,159,414,44,T("Bring your 16.2 settings"),function()
        if W.active~=A or F.client.locked() or not (F.legacy and F.legacy.offer()) then return end
        A.pauseForNavigation()
        W.open(W.hub,F.profileDesk,"Legacy")
    end)
    p.legacy.captionFloor=16
    p.legacy.helpText=T("Review your 16.2 profile for this character. Nothing changes until you apply it.")
    p.family=U.label(p,617,248,414,42,"","banner")
    p.card=F.units.card(p)
    p.card.previewMira=true
    W.move(p.card,p,623,292)
    p.details=U.label(p,616,409,418,76,"","copy")
    p.fit=U.label(p,616,480,418,42,"","lead",{1,.84,.53})
    p.status=U.label(p,595,530,458,64,"","label",{.84,.9,1})
    p.cancel=U.button(p,24,599,136,44,T("Cancel"),function() A.session=nil W.back("Home") end)
    p.pause=U.button(p,170,599,151,44,T("Pause"),function()
        A.session={work=A.work,page=A.page,base=A.base}
        W.back("Home")
    end)
    p.reset=U.button(p,331,599,192,44,T("Reset preview"),function()
        A.base=F.copy(W.hub.draft.values)
        A.work=F.copy(W.hub.draft)
        A.message=nil
        draw()
    end)
    for _,tab in ipairs(p.tabs) do tab.captionFloor=16 end
    for _,button in ipairs(p.options) do button.captionFloor=16 end
    p.next=U.button(p,602,599,158,44,"",function()
        A.page,A.message=A.page%4+1,nil
        U.unfocus(p)
        draw()
    end)
    p.review=U.previewButton(p,770,599,286,44,T("Review"),function()
        local draft=W.hub.draft
        if not F.writable or F.safe or F.client.locked() or F.character~=F.client.character()
            or A.work.character~=F.character or A.work.revision~=F.revision or draft.revision~=F.revision
            or draft.character~=F.character or not same(A.base,draft.values) then
            A.message=T("Draft changed. Reopen setup.")
            draw()
            return
        end
        draft.values=A.work.values
        A.session=nil
        W.back("Review")
    end)
    p.review.uiKind,p.review.captionFloor="primary",17
end
function A.open(hub)
    if not p then build() end
    local held=A.session
    A.session,A.message=nil,nil
    A.base=F.copy(hub.draft.values)
    A.page,A.work=1,F.copy(hub.draft)
    if held and held.work.character==F.character and held.work.revision==F.revision and same(held.base,hub.draft.values) then
        A.page,A.work,A.message=held.page,held.work,"Resumed your paused draft."
    elseif held then A.message="Settings changed. Starting with your latest draft." end
    draw()
end
-- Returning through the shared navigation keeps the same safeguards as Pause.
function A.pauseForNavigation()
    if A.work and not same(A.base,A.work.values) then
        A.session={work=A.work,page=A.page,base=A.base}
    end
end
function A.release() A.base,A.work,A.message=nil,nil,nil end
-- (17.0 in Fantasy Glass UI: previews show you) a roster or target change while open redraws the sample card
F.preview.watch(function() if W.active==A and A.work and p and p:IsShown() then draw() end end)
