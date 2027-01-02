local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,B,S=F.workspace,F.ui,F.T,F.legacy,F.settings
local M={}
F.migration=M
local p
local function reset()
    M.proposal,M.export,M.enabled,M.original=nil,nil,{},nil
    M.list,M.skip,M.page,M.details={}, {},1,false
    p.details:Hide() p.prev:Hide() p.next:Hide() p.page:Hide()
    for _,b in ipairs(p.fields) do b:Hide() end
    p.notes:Show()
    p.input:ClearFocus()
    p.input:SetText("")
    p.review:Hide()
    p.copy:Hide()
    for _,b in ipairs(p.groups) do b:Hide() end
end
local function update()
    local total=0
    for i,values in ipairs(M.proposal.groups) do
        local b=p.groups[i]
        local n=0
        for k in pairs(values) do if i~=5 or not M.skip[k] then n=n+1 end end
        b:Show()
        b:highlight(M.enabled[i])
        if M.enabled[i] then total=total+n end
        b.value:SetText(n==0 and "—" or n.."    /    "..T(M.enabled[i] and "On" or "Off"))
    end
    if #M.list>0 then p.details:Show() end
    if M.details then p.notes:Hide() else p.notes:Show() end
    p.details.caption:SetText(T(M.details and "Show notes" or "Choose fields"))
    local pages=math.ceil(#M.list/4)
    p.page:SetText(M.page.." / "..pages)
    if M.details then p.page:Show() else p.page:Hide() end
    if M.details and M.page>1 then p.prev:Show() else p.prev:Hide() end
    if M.details and M.page<pages then p.next:Show() else p.next:Hide() end
    for i,b in ipairs(p.fields) do
        local k=M.list[4*(M.page-1)+i]
        b.key=k
        if M.details and k then
            local active=M.enabled[5] and not M.skip[k]
            b:highlight(active)
            local state=active and "[+]  " or "[ ]  "
            b.caption:SetText(state..T(S.fields[k].label).."    /    "..S.display(k,M.proposal.groups[5][k]))
            b:Show()
        else b:Hide() end
    end
    p.status:SetText(M.proposal.kind.."    /    "..total..(total==1 and " eligible field selected." or " eligible fields selected.").." Review shows differences only.")
    if total>0 then p.review:Show() else p.review:Hide() end
end
local function inspect(text)
    reset()
    local report,why=B.read(text)
    if not report then
        p.status:SetText(why)
        p.notes:SetText("Paste a complete 16.2.1 export or use the linked profile. Nothing has been saved.")
        return
    end
    if text then p.input:SetText(text) end
    M.proposal,M.original=report,text
    for i,row in ipairs(report.groups) do M.enabled[i]=i~=5 and next(row)~=nil end
    for _,field in ipairs(S.ordered) do
        if report.groups[5][field.id]~=nil then M.list[#M.list+1]=field.id end
    end
    local notes=table.concat(report.notes,"\n")
    p.notes:SetText((notes~="" and notes.."\n" or "").."Skipped · other frames, rules, bindings, features, private records and custom artwork.")
    update()
end
local function review()
    if not M.proposal or F.client.locked() then return end
    local current=B.read(M.original and p.input:GetText() or nil)
    local same=current and current.kind==M.proposal.kind and current.distance==M.proposal.distance
    if same then
        for i,row in ipairs(current.groups) do
            for _,field in ipairs(S.ordered) do
                if row[field.id]~=M.proposal.groups[i][field.id] then same=false break end
            end
        end
    end
    if not same then
        p.status:SetText("Migration source changed. Inspect it again before review.")
        p.review:Hide()
        return
    end
    local d=F.copy(W.hub.draft)
    for i,values in ipairs(M.proposal.groups) do
        if M.enabled[i] then
            for key,value in pairs(values) do
                if i~=5 or not M.skip[key] then
                    if key=="font" then value=math.max(value,d.values.font) end
                    if not S.edit(d,key,value) then p.status:SetText("Unsupported field. Draft retained.") return end
                end
            end
        end
    end
    if M.enabled[3] and M.proposal.distance then
        local gap=M.proposal.distance-F.layout.dimensions(d.values)
        if gap<=0 or not S.edit(d,"pairGap",gap) then
            p.status:SetText("Reading size or frame width leaves too little room. Deselect Placement to continue.")
            return
        end
    end
    W.hub.draft.values=d.values
    W.back("Review")
end
local function export()
    reset()
    local text,reference=B.replacement()
    if not text then p.notes:SetText(reference) p.status:SetText("Replacement unavailable.") return end
    M.export={text=text,revision=F.revision,reference=reference,w=UIParent:GetWidth(),h=UIParent:GetHeight(),
        scale=F.client.number(UIParent.GetEffectiveScale,UIParent)}
    p.status:SetText(reference)
    p.notes:SetText("REPLACEMENT WARNING\n16.2.1 replaces all position and scale records. Other panel positions and scales may be lost.\n\nOnly player and target centres, sizes and unit scales are included. No docking, adaptive rules, group frames or theme. Back up the receiving installation first.")
    p.copy:Show()
end
local function prepare()
    local e=M.export
    if not e then return end
    local text,reference=B.replacement()
    if not text or e.revision~=F.revision or e.reference~=reference or e.text~=text
        or e.w~=UIParent:GetWidth() or e.h~=UIParent:GetHeight()
        or e.scale~=F.client.number(UIParent.GetEffectiveScale,UIParent) then
        reset()
        p.notes:SetText("Display or settings changed. Review a fresh replacement.")
        p.status:SetText("Earlier preview expired.")
        return
    end
    p.input:SetText(text)
    p.input:SetFocus()
    p.input:HighlightText()
    p.copy:Hide()
    p.status:SetText("Press Ctrl+C to copy the 16.2.1 replacement. Nothing sent.")
    M.export=nil
end
local function build()
    p=U.panel(946,598)
    M.panel=p
    F.art.heading(p,334,T("Migration").."    /    16.2.1","hero")
    p.transfer=U.button(p,361,16,178,44,T("Field review"),function()
        local code=p.input:GetText()
        W.open(W.hub,F.transfer,code~="" and code or nil)
    end)
    p.recovery=U.button(p,550,16,218,44,T("Recovery points"),function() W.open(W.hub,F.recoveryView) end)
    p.back=U.button(p,778,16,144,44,T("Back"),function() W.back("Home") end)
    p.linked=U.button(p,24,80,278,48,T("Linked profile"),function() inspect() end)
    p.inspect=U.button(p,312,80,288,48,T("Inspect pasted data"),function() inspect(p.input:GetText()) end)
    p.export=U.button(p,610,80,312,48,T("Review replacement export"),export)
    U.rect(p,24,146,898,46,{.012,.023,.04})
    p.input=U.box(p,36,146,874,46,"EditBox")
    p.input:SetFontObject(GameFontHighlight)
    p.input:SetAutoFocus(false)
    p.input:SetMaxLetters(98305)
    p.input:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    p.input:SetScript("OnEnterPressed",function(self) inspect(self:GetText()) end)
    p.status=U.label(p,26,198,892,54,"","copy",{.8,.91,1})
    p.groups={}
    for i,label in ipairs({"Comfort","Visual design","Placement","Group","Adaptations"}) do
        local index=i
        local b=U.button(p,24,258+(i-1)*49,362,44,"",function()
            if next(M.proposal.groups[index]) then
                M.enabled[index]=not M.enabled[index]
                if index==5 then M.skip={} end
                update()
            end
        end)
        U.label(b,12,0,202,44,T(label),"copy")
        b.value=U.label(b,222,0,124,44,"","lead",nil,"RIGHT")
        p.groups[i]=b
    end
    U.rect(p,404,258,518,238,{.012,.023,.046},"BORDER")
    p.notes=U.label(p,420,264,486,226,"","lead")
    p.notes:SetJustifyV("TOP")
    p.fields={}
    for i=1,4 do
        p.fields[i]=U.button(p,414,264+(i-1)*46,498,41,"",function(self)
            if not M.details or not self.key then return end
            if not M.enabled[5] then
                for _,k in ipairs(M.list) do M.skip[k]=true end
                M.enabled[5]=true
            end
            M.skip[self.key]=not M.skip[self.key]
            M.enabled[5]=false
            for _,k in ipairs(M.list) do if not M.skip[k] then M.enabled[5]=true break end end
            if not M.enabled[5] then M.skip={} end
            update()
        end)
    end
    p.prev=U.button(p,414,451,138,39,T("Previous"),function() M.page=M.page-1 update() end)
    p.page=U.label(p,558,451,209,39,"","lead",nil,"CENTER")
    p.next=U.button(p,774,451,138,39,T("Next"),function() M.page=M.page+1 update() end)
    p.details=U.button(p,24,518,192,52,T("Choose fields"),function() M.details=not M.details update() end)
    p.pair=U.button(p,228,518,389,52,T("Pair review"),function()
        W.open(W.hub,F.pairReview,p.input:GetText())
    end)
    p.pair.helpText="Preview a pasted SUIL1! pair. Leave the field empty to compare an export of the applied placement."
    p.review=U.button(p,630,518,292,52,T("Review"),review)
    p.copy=U.button(p,630,518,292,52,T("Prepare replacement"),prepare)
end
function M.open(hub,arg)
    if not p then build() end
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values)))
    if arg=="export" then export()
    elseif arg and arg~="" then inspect(arg)
    else inspect() end
end
function M.release()
    if p then reset() p.notes:SetText("") p.status:SetText("") end
end
