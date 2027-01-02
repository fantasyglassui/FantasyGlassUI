local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.swatches=B
local p,draw
local keys={"design","quality","contrast","font","typeface"}
local function stage()
    for _,k in ipairs(keys) do S.edit(W.hub.draft,k,B.work.values[k]) end
end
local function measure()
    local clipped,unknown=0,0
    for _,b in ipairs(p.cards) do
        local fit=C.get(b.sample.IsTruncated,b.sample)
        local state="Unknown"
        if fit==true then clipped=clipped+1 state="Clipped"
        elseif fit==false then state="Fits"
        else unknown=unknown+1 end
        b.fit:SetText(T(state))
    end
    p.status:SetText(T("Clipped").."   "..clipped.."     ·     "..T("Unknown").."   "..unknown)
end
draw=function()
    local v=S.effective(B.work.values)
    F.art.panel(p,F.style.forView(v))
    for _,b in ipairs(p.controls) do
        local val=S.display(b.key,B.work.values[b.key])
        b.caption:SetText(b.key=="contrast" and T("High contrast").."   /   "..val or T(val))
    end
    for _,b in ipairs(p.cards) do
        local active=b.key==v.design
        local prefs=F.copy(v) prefs.design=b.key
        local s=F.style.forView(prefs)
        local ratio=F.readingView.ratio
        local title,body,selected=ratio(s.accent,s.bg),ratio(s.light,s.bg),ratio({1,1,1},s.selection)
        b.minimum=math.min(title,body,selected)
        U.paint(b.bg,s.bg) U.paint(b.bar,s.accent) U.paint(b.selection,s.selection)
        b.title:SetText((active and ">   " or "")..T(b.key))
        b.title:SetTextColor(unpack(s.accent))
        F.art.font(b.title,"section",s,true)
        F.art.font(b.sample,math.floor(15*v.font/100+.5),s,false)
        b.sample:SetText(B.text)
        b.sample:SetTextColor(unpack(s.light))
        b.metrics:SetText(string.format("%.1f    /    %.1f    /    %.1f",title,body,selected))
        b:highlight(active)
        if s.rims and b.mark:SetTexture(F.style.root..s.mark)~=false then
            b.mark:SetVertexColor(unpack(s.accent)) b.mark:Show()
        else b.mark:Hide() end
    end
    p.note:SetText(T("Contrast ratios").."     ·     "..T("Heading").."    /    "..T("Body text").."    /    "..T("Selection")..
        "      ·      "..T(v.quality).."    ·    "..T(v.design))
    measure()
end
local function sample()
    local text=p.input:GetText()
    if text=="" then text=T("Group health").."    /    Dawnwatcher    84%" end
    if not F.clean(text,120) then p.note:SetText("Use plain text up to 120 bytes without formatting codes.") return end
    B.text=text p.input:ClearFocus() draw()
end
local function build()
    p=U.panel(1136,690) B.panel=p
    F.art.heading(p,325,T("Design comparison"),"poster")
    U.rect(p,355,16,536,44,{.012,.027,.047})
    p.input=U.box(p,369,16,509,44,"EditBox")
    p.input:SetFontObject(GameFontHighlight) p.input:SetAutoFocus(false) p.input:SetMaxLetters(120)
    p.hint=U.label(p,368,16,490,44,T("Group health").."    /    Dawnwatcher    84%","copy",muted)
    p.input:SetScript("OnTextChanged",function(self)
        if self:GetText()=="" and not self:HasFocus() then p.hint:Show() else p.hint:Hide() end
    end)
    p.input:SetScript("OnEditFocusGained",function() p.hint:Hide() end)
    p.input:SetScript("OnEditFocusLost",function(self) if self:GetText()=="" then p.hint:Show() end end)
    p.input:SetScript("OnEnterPressed",sample)
    p.input:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    p.try=U.button(p,904,16,208,44,T("Try text"),sample)
    p.controls,p.cards={},{}
    for i,k in ipairs({"quality","contrast","font","typeface"}) do
        local b=U.button(p,24+(i-1)*275,81,263,43,"",function(self,mouse)
            S.next(B.work,self.key,mouse=="RightButton" and -1 or 1) draw()
        end)
        b.key=k b:RegisterForClicks("LeftButtonUp","RightButtonUp") p.controls[i]=b
    end
    for i,k in ipairs(S.fields.design.choices) do
        local b=U.button(p,24+366*((i-1)%3),140+139*math.floor((i-1)/3),356,129,"",function(self)
            S.edit(B.work,"design",self.key) draw()
        end)
        b.key=k
        b.bg=U.rect(b,4,4,348,121,muted,"ARTWORK")
        b.bar=U.rect(b,4,4,4,121,amber,"ARTWORK")
        b.title=U.label(b,18,5,273,35,"","subhead")
        b.mark=b:CreateTexture(nil,"OVERLAY") W.move(b.mark,b,305,9) b.mark:SetSize(29,29)
        b.sample=U.label(b,18,40,317,47,"","copy")
        if b.sample.SetWordWrap then b.sample:SetWordWrap(false) end
        b.selection=U.rect(b,8,88,344,37,muted,"ARTWORK")
        b.metrics=U.label(b,18,88,197,37,"","lead")
        b.fit=U.label(b,215,88,120,37,"","lead",nil,"RIGHT")
        p.cards[i]=b
    end
    p.note=U.label(p,24,552,764,51,"","copy",muted)
    p.status=U.label(p,790,552,322,51,"","copy",amber,"RIGHT")
    p.cancel=U.button(p,24,617,157,47,T("Cancel"),function() W.back("Comfort") end)
    p.inspect=U.button(p,193,617,247,47,T("Reading comparison"),function() stage() W.open(W.hub,F.readingView) end)
    p.reset=U.button(p,696,617,179,47,T("Reset"),function() B.work=F.copy(W.hub.draft) draw() end)
    p.review=U.previewButton(p,887,617,225,47,T("Review"),function() stage() W.back("Review") end)
    p:SetScript("OnShow",measure)
end
function B.open(hub,args)
    if not p then build() end
    B.work=F.copy(hub.draft)
    p.input:SetText(F.clean(args,120) and args or "")
    if p.input:GetText()=="" then p.hint:Show() else p.hint:Hide() end
    sample()
end
function B.release()
    p.input:ClearFocus() p.input:SetText("")
    for _,b in ipairs(p.cards) do b.sample:SetText("") end
    B.work,B.text=nil,nil
end
