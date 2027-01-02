local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.pairReview=B
local p
local function reset(msg)
    B.result,B.code,B.base,B.accept=nil,nil,nil,false
    p.review:Hide() p.accept:Hide()
    p.source:Hide() p.input:Show()
    if p.input:GetText()=="" then p.hint:Show() else p.hint:Hide() end
    p.status:SetText(msg or "")
    p.note:SetText("")
    for _,f in ipairs(p.sides) do f.map:Hide() f.info:SetText("") end
end
local function paint(side,plan,w,h)
    if not plan then side.map:Hide() side.info:SetText("Pair unavailable.") return end
    local f=side.map
    local scale=math.min(518/w,236/h)
    f:SetSize(w*scale,h*scale) W.move(f,side,(528-w*scale)/2,44+(236-h*scale)/2) f:Show()
    for i,b in ipairs(f.units) do
        local x=plan.x+(i==1 and plan.px or plan.tx)
        local y=plan.y+(i==1 and plan.py or plan.ty)
        W.move(b,f,x*scale,y*scale) b:SetSize(plan.span*scale,plan.height*scale)
        b.text:SetText(plan.height*scale>=16 and plan.span*scale>=62 and T(i==1 and "Player" or "Target") or "")
    end
    side.info:SetText(string.format("%d × %d    /    %s",plan.span,plan.height,T(plan.stacked and "Stacked" or "Side by side")))
end
local function compare(code)
    reset() p.input:ClearFocus()
    local result,why=F.legacy.comparePair(code,W.hub.draft)
    if not result then p.status:SetText(why) return end
    B.result,B.code,B.base,B.revision=result,code,F.copy(W.hub.draft.values),F.revision
    if p.input:GetText()~="" then
        p.hint:Hide() p.input:Hide()
        p.source.caption:SetText("SUIL1!    /    "..#code.." bytes      ·      "..T("Edit"))
        p.source:Show()
    end
    paint(p.sides[1],result.before,result.w,result.h)
    paint(p.sides[2],result.after,result.w,result.h)
    local a,b=result.delta[1],result.delta[2]
    p.status:SetText(string.format("%.0f × %.0f    /    %s    ΔX %+.2f   ΔY %+.2f       %s    ΔX %+.2f   ΔY %+.2f",
        result.w,result.h,T("Player"),a.x,a.y,T("Target"),b.x,b.y))
    if result.different then
        p.accept:Show() p.accept:highlight(false)
        p.note:SetText(result.sizeKnown and "The converted centres differ from the source. Check both offsets before review." or
            "The source size is different or unknown. Check the fitted size and centre offsets before review.")
    else
        p.note:SetText("Both frame sizes and centres match on this display. The source display is unknown. Review changes before applying.")
        p.review:Show()
    end
end
local function applied()
    p.input:SetText("")
    local code,why=F.legacy.replacement()
    if code then compare(code) else reset(why) end
end
local function review()
    local old=B.result
    if not old or old.different and not B.accept then return end
    local now=F.legacy.comparePair(B.code,W.hub.draft)
    local same=now and B.revision==F.revision and old.w==now.w and old.h==now.h
    for _,field in ipairs(S.ordered) do
        local k=field.id
        if B.base[k]~=W.hub.draft.values[k] or not now or now.draft.values[k]~=old.draft.values[k] then same=false break end
    end
    if not same then return reset("Display, draft or character changed. Compare again.") end
    W.hub.draft.values=now.draft.values W.back("Review")
end
local function build()
    p=U.panel(1136,683) B.panel=p
    F.art.heading(p,399,T("Pair review"),"masthead")
    p.applied=U.button(p,445,16,263,44,T("Applied pair"),applied)
    p.legacy=U.button(p,720,16,211,44,T("Migration"),function() W.open(W.hub,F.migration,p.input:GetText()) end)
    p.back=U.button(p,943,16,169,44,T("Cancel"),function() W.back("Home") end)
    U.rect(p,24,84,838,46,{.015,.032,.058})
    p.hint=U.label(p,37,84,798,46,"Paste a 16.2.1 SUIL1! layout here","copy",muted)
    p.input=U.box(p,37,84,810,46,"EditBox") p.input:SetFontObject(GameFontHighlight)
    p.input:SetAutoFocus(false) p.input:SetMaxLetters(98305)
    p.source=U.button(p,24,84,838,46,"",function()
        reset("Compare again after editing.") p.input:SetFocus() p.input:HighlightText()
    end)
    p.input:SetScript("OnTextChanged",function(self)
        reset("Select Compare to preview this layout.")
    end)
    p.input:SetScript("OnEditFocusGained",function() p.hint:Hide() end)
    p.input:SetScript("OnEditFocusLost",function(self) if self:GetText()=="" then p.hint:Show() end end)
    p.input:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    p.input:SetScript("OnEnterPressed",function(self) compare(self:GetText()) end)
    p.compare=U.button(p,874,84,238,46,T("Compare"),function() compare(p.input:GetText()) end)
    p.sides={}
    for i=1,2 do
        local f=U.box(p,nil,nil,528,338) W.move(f,p,24+(i-1)*559,152)
        U.label(f,4,0,520,40,T(i==1 and "Current draft" or "Converted pair"),"section")
        local map=U.box(f,nil,nil,518,236) f.map=map
        U.rect(map,0,0,518,236,{.012,.026,.05}):SetAllPoints(map)
        map.units={}
        for j=1,2 do
            local b=U.box(map,nil,nil,1,1)
            U.rect(b,0,0,1,1,j==1 and {.1,.44,.54} or {.4,.26,.52}):SetAllPoints(b)
            b.text=U.label(b,0,0,1,1,"","small",nil,"CENTER") b.text:SetAllPoints(b)
            map.units[j]=b
        end
        f.info=U.label(f,4,287,520,46,"","entry",muted) p.sides[i]=f
    end
    p.status=U.label(p,27,495,1084,63,"","entry",amber)
    p.note=U.label(p,27,563,548,94,"","copy",muted)
    p.accept=U.button(p,592,587,267,51,T("Accept differences"),function(self)
        B.accept=not B.accept self:highlight(B.accept)
        if B.accept then p.review:Show() else p.review:Hide() end
    end)
    p.review=U.button(p,871,587,240,51,T("Review"),review)
end
function B.open(hub,code)
    if not p then build() end
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values)))
    if code and code~="" then p.input:SetText(code) p.hint:Hide() compare(code)
    else applied() p.hint:Show() end
end
function B.release() p.input:ClearFocus() p.input:SetText("") reset() end
