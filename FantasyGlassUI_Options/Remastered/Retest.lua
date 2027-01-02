local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.retest=B
local p,draw
local modes={"All","Changes","Needs attention"}
local function clear(reason)
    B.report,B.list,B.page=nil,nil,1
    for _,b in ipairs(p.rows) do
        b.index=nil b:Hide()
        b.label:SetText("") b.before:SetText("") b.after:SetText("")
    end
    p.next:Hide() p.prev:Hide() p.page:SetText("")
    p.from:SetText("") p.to:SetText("") p.summary:SetText("")
    p.note:SetText(reason or "Paste a complete local A20, A21, A22, A23, A24, A25, A26 or A27 report. It will be compared with this session without changing the marks.")
end
local function open(b)
    if b.index then W.open(W.hub,F.clientChecks,b.index) end
end
draw=function()
    local r=B.report
    p.filter.caption:SetText(T(modes[B.mode]))
    if not r then return end
    local rows={}
    for _,x in ipairs(r.rows) do
        if B.mode==1 or B.mode==2 and x.changed or B.mode==3 and x.issue then rows[#rows+1]=x end
    end
    B.list=rows
    p.from:SetText(T("Earlier report").."   ·   "..r.version.."   "..r.build)
    p.to:SetText(T("Current session").."   ·   A27   "..r.current)
    p.summary:SetText(T("Changes").."    "..r.changes.."      ·      "..T("New checks").."    "..r.added.."      ·      "..T("Shown").."    "..#rows)
    for i,b in ipairs(p.rows) do
        local x=rows[(B.page-1)*6+i]
        if x then
            b.index=x.index
            b.label:SetText(x.id.."     "..T(x.label))
            b.before:SetText(x.prior and T(x.prior) or "—")
            b.after:SetText(T(x.now)) b:highlight(x.changed) b:Show()
        else b:Hide() b.index=nil end
    end
    local pages=math.ceil(#rows/6)
    if B.page>1 then p.prev:Show() else p.prev:Hide() end
    if pages>B.page then p.next:Show() else p.next:Hide() end
    p.page:SetText(pages>0 and B.page.." / "..pages or "—")
    local warning=r.current:find("?",1,true) or r.build:find("?",1,true)
    p.note:SetText((warning and "Client metadata incomplete. " or r.current~=r.build and "Different client builds. " or "")..
        "Select a row to open that check. A dash means the check was absent in the earlier report. Closing discards the comparison.")
end
local function compare()
    local result=F.clientChecks.compare(p.input:GetText())
    p.input:ClearFocus() p.input:SetText("")
    if not result then return clear("Unrecognised report. Check the build fields, check order and complete status groups.") end
    B.report,B.page=result,1 draw()
end
local function build()
    p=U.panel(1136,688) B.panel=p
    F.art.heading(p,376,T("Trial comparison"),"masthead")
    p.filter=U.button(p,406,16,225,44,"",function() B.page,B.mode=1,B.mode%3+1 draw() end)
    p.clear=U.button(p,642,16,174,44,T("Clear"),function() p.input:ClearFocus() p.input:SetText("") clear() end)
    p.back=U.button(p,827,16,285,44,T("Session review"),function() W.open(W.hub,F.preflight) end)
    U.rect(p,24,86,829,46,{.012,.025,.044})
    p.input=U.box(p,36,86,805,46,"EditBox") p.input:SetFontObject(GameFontHighlight) p.input:SetAutoFocus(false)
    p.input:SetMaxLetters(257)
    p.hint=U.label(p,36,86,805,46,T("Paste report").."     ·     A20 / A21 / A22 / A23 / A24 / A25 / A26 / A27","copy",muted)
    p.input:SetScript("OnEditFocusGained",function() p.hint:Hide() end)
    p.input:SetScript("OnEditFocusLost",function(self) if self:GetText()=="" then p.hint:Show() end end)
    p.input:SetScript("OnTextChanged",function(self)
        if self:GetText()=="" and not self:HasFocus() then p.hint:Show() else p.hint:Hide() end
        if B.report then clear() end
    end)
    p.input:SetScript("OnEnterPressed",compare)
    p.input:SetScript("OnEscapePressed",function(self) self:ClearFocus() self:SetText("") end)
    p.compare=U.button(p,865,86,247,46,T("Compare"),compare)
    U.label(p,36,145,408,43,T("Client checks"),"subhead",muted)
    p.from=U.label(p,448,145,316,43,"","copy",muted,"CENTER")
    p.to=U.label(p,775,145,324,43,"","copy",amber,"CENTER")
    p.rows={}
    for i=1,6 do
        local b=U.button(p,24,193+(i-1)*55,1088,48,"",open)
        b.label=U.label(b,15,0,400,48,"","entry")
        b.before=U.label(b,424,0,316,48,"","entry",muted,"CENTER")
        b.after=U.label(b,751,0,324,48,"","entry",amber,"CENTER")
        p.rows[i]=b
    end
    p.summary=U.label(p,24,540,623,48,"","copy")
    p.prev=U.button(p,663,540,161,48,T("Previous"),function() B.page=B.page-1 draw() end)
    p.page=U.label(p,834,540,108,48,"","copy",nil,"CENTER")
    p.next=U.button(p,953,540,159,48,T("Next"),function() B.page=B.page+1 draw() end)
    p.note=U.label(p,24,606,1088,65,"","copy",muted)
end
function B.open(hub)
    if not p then build() end
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values)))
    B.mode=1 p.hint:Show() clear() draw()
end
function B.release() p.input:ClearFocus() p.input:SetText("") clear() end
