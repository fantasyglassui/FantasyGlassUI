local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.readingView=B
local p,draw
local keys={"font","typeface","contrast","plain"}
B.ratio=F.art.ratio
local function measure(card)
    for i,row in ipairs(card.rows) do
        local fs=row.sample
        local cut=C.get(fs.IsTruncated,fs)
        local w=C.number(fs.GetStringWidth,fs)
        local report=cut==true and "Clipped" or cut==false and "Fits" or "Unknown"
        row.metric:SetText(T(report)..(w and w>=0 and w<1e6 and string.format("   ·   %.0f UI",w) or ""))
    end
end
local function stage()
    for _,k in ipairs(keys) do S.edit(W.hub.draft,k,B.work.values[k]) end
end
draw=function()
    local v=S.effective(B.work.values)
    local s=F.style.forView(v)
    F.art.panel(p,s)
    for i,k in ipairs(keys) do p.controls[i].caption:SetText(T(S.fields[k].label).."   /   "..T(S.display(k,B.work.values[k]))) end
    for i,card in ipairs(p.cards) do
        local style=F.copy(s)
        if i==2 then style.typeface="Game" end
        card.title:SetText(T(i==1 and "Selected font" or "Game font").."    /    "..T(style.typeface))
        local labels={T("Heading"),T("Body text"),T("Selection")}
        for j,row in ipairs(card.rows) do
            local colour=j==1 and s.accent or j==2 and s.light or {1,1,1}
            local bg=j==3 and s.selection or s.bg
            local size=math.max(j==1 and 18 or 12,math.floor((j==1 and 21 or 14)*v.font/100+.5))
            U.paint(row.bg,bg)
            row.sample:SetTextColor(unpack(colour))
            F.art.font(row.sample,size,style,j==1)
            row.sample:SetText(B.text)
            row.info:SetText(labels[j].."   "..size..string.format("   /   %.2f : 1",B.ratio(colour,bg)))
        end
        measure(card)
    end
    p.note:SetText(T("Solid colours only. Check text fit in the game."))
end
local function example()
    local message=p.input:GetText()
    if message=="" then message=T("Group health").."    /    Dawnwatcher    84%" end
    if not F.clean(message,120) then p.note:SetText("Use plain text up to 120 bytes without formatting codes.") return end
    B.text=message p.input:ClearFocus() draw()
end
local function build()
    p=U.panel(1136,692) B.panel=p
    F.art.heading(p,457,T("Reading comparison"),"masthead")
    U.rect(p,500,16,427,44,{.012,.027,.047})
    p.input=U.box(p,513,16,402,44,"EditBox")
    p.input:SetFontObject(GameFontHighlight) p.input:SetAutoFocus(false) p.input:SetMaxLetters(120)
    p.input:SetScript("OnEnterPressed",example)
    p.input:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    p.sample=U.button(p,938,16,174,44,T("Try text"),example)
    p.controls,p.cards={},{}
    for i,k in ipairs(keys) do
        local b=U.button(p,24+(i-1)*275,83,263,47,"",function(self,mouse)
            S.next(B.work,self.key,mouse=="RightButton" and -1 or 1) draw()
        end)
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        b.key=k p.controls[i]=b
    end
    for i=1,2 do
        local x=24+(i-1)*550
        local card={rows={},title=U.label(p,x+8,146,512,44,"","subhead",amber)}
        for j=1,3 do
            local y=194+(j-1)*115
            local row={bg=U.rect(p,x,y,538,70,muted,"ARTWORK"),sample=U.label(p,x+15,y,508,70,"","copy")}
            if row.sample.SetWordWrap then row.sample:SetWordWrap(false) end
            row.info=U.label(p,x+10,y+72,288,35,"","lead",muted)
            row.metric=U.label(p,x+301,y+72,226,35,"","lead",muted,"RIGHT")
            card.rows[j]=row
        end
        p.cards[i]=card
    end
    p.note=U.label(p,26,548,819,53,"","copy",muted)
    p.ink=U.button(p,854,549,258,46,T("Contrast review"),function() W.open(W.hub,F.ink,B.work) end)
    p.cancel=U.button(p,24,619,166,47,T("Cancel"),function() W.back("Comfort") end)
    p.inspect=U.button(p,202,619,219,47,T("Inspect"),function() stage() W.open(W.hub,F.access,"Inspect") end)
    p.swatches=U.button(p,433,619,259,47,T("Design comparison"),function() stage() W.open(W.hub,F.swatches,B.text) end)
    p.reset=U.button(p,704,619,178,47,T("Reset"),function() B.work=F.copy(W.hub.draft) draw() end)
    p.review=U.previewButton(p,894,619,218,47,T("Review"),function() stage() W.back("Review") end)
    p:SetScript("OnShow",function() for _,card in ipairs(p.cards) do measure(card) end end)
end
function B.open(hub)
    if not p then build() end
    B.work=F.copy(hub.draft)
    p.input:SetText("") example()
end
function B.release()
    p.input:ClearFocus() p.input:SetText("")
    for _,c in ipairs(p.cards) do for _,r in ipairs(c.rows) do r.sample:SetText("") end end
    B.text,B.work=nil,nil
end
