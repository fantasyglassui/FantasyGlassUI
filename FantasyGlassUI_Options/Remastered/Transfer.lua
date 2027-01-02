local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.transfer=B
local p,draw
local labels={"Comfort","Visual design","Placement","Group","Adaptations","Approximate"}
local function rows(report)
    local list={}
    for i=1,6 do
        for _,field in ipairs(S.ordered) do
            local k=field.id
            local offer=i==6 and report.offers[k]
            local v
            if i<6 then v=report.groups[i][k] elseif offer then v=offer.value end
            if v~=nil then
                list[#list+1]={group=i,key=k,value=v,from=offer and offer.source or nil,
                    bundle=i==3 and k~="snap" and report.groups[3].anchor~=nil}
            end
        end
    end
    return list
end
local function candidate()
    local d=F.copy(W.hub.draft)
    local count,pair=0,false
    for _,r in ipairs(B.list) do
        if r.active then
            local v=r.key=="font" and math.max(r.value,d.values.font) or r.value
            if not S.edit(d,r.key,v) then return nil,"Unsupported value. Review your selections." end
            if r.bundle then pair=true end
            count=count+1
        end
    end
    if pair and B.report.distance then
        local gap=B.report.distance-F.layout.dimensions(d.values)
        if gap<=0 or not S.edit(d,"pairGap",gap) then return nil,"The selected size leaves too little room for this pair." end
    end
    if pair then
        local plan=F.layout.plan(d.values,UIParent:GetWidth(),UIParent:GetHeight(),d.values.party and 4 or 0)
        if not plan or plan.adjustment or plan.clamped or plan.stacked and d.values.layout~="Stacked" then
            return nil,"This pair needs adjustment on this display. Deselect placement to continue."
        end
    end
    return d,count
end
local function review()
    local now=F.legacy.read(B.code,true,B.selection)
    local same=now and B.report and now.kind==B.report.kind and now.distance==B.report.distance
    if same then
        local current=rows(now)
        same=#current==#B.list
        for i,r in ipairs(current) do
            local old=B.list[i]
            if not old or r.group~=old.group or r.key~=old.key or r.value~=old.value or r.from~=old.from then same=false break end
        end
    end
    if not same or C.character()~=W.hub.draft.character or C.locked() then
        p.note:SetText("Source changed. Reopen Field review.") p.review:Hide() return
    end
    local d,n=candidate()
    if d and n>0 then W.hub.draft.values=d.values W.back("Review") end
end
draw=function()
    local d,n=candidate()
    local pages=math.max(1,math.ceil(#B.list/7))
    p.page:SetText(B.page.." / "..pages)
    if pages>1 then p.next:Show() else p.next:Hide() end
    if d and n>0 then p.review:Show() else p.review:Hide() end
    p.note:SetText(B.reason or (d and (n.." selected. Paired geometry moves together. Approximate values require individual selection.") or n))
    for i,b in ipairs(p.rows) do
        local r=B.list[7*(B.page-1)+i]
        b.row=r
        if r then
            local text=r.from and (tostring(r.from).." > ") or ""
            if r.bundle then text="· " end
            b.mark:SetText(r.active and "[+]" or "[ ]")
            b.group:SetText(T(labels[r.group]))
            b.label:SetText(T(S.fields[r.key].label))
            b.before:SetText(T(S.display(r.key,W.hub.draft.values[r.key])))
            local v=r.value
            if r.key=="font" then v=math.max(v,W.hub.draft.values.font) end
            if r.active and d then v=d.values[r.key] end
            b.after:SetText(text..T(S.display(r.key,v)))
            b:highlight(r.active)
            b:Show()
        else b:Hide() end
    end
end
local function build()
    p=U.panel(1080,650) B.panel=p
    F.art.heading(p,388,T("Field review"),"masthead")
    p.exact=U.button(p,411,16,220,44,T("Select standard"),function()
        for _,r in ipairs(B.list) do r.active=r.group<=4 end draw()
    end)
    p.exact.helpText="Select the four standard migration groups. This clears optional adaptations and approximate alternatives."
    p.clear=U.button(p,644,16,159,44,T("Clear"),function() for _,r in ipairs(B.list) do r.active=false end draw() end)
    p.back=U.button(p,816,16,240,44,T("Migration"),function() W.open(W.hub,F.migration,B.code) end)
    p.source=U.label(p,24,80,1030,44,"","section")
    for _,f in ipairs({{65,204,"Category"},{276,308,"Setting"},{596,183,"Current draft"},{789,232,"Proposed"}}) do
        U.label(p,24+f[1],129,f[2],30,T(f[3]),"lead",muted)
    end
    p.rows={}
    for i=1,7 do
        local b=U.button(p,24,165+53*(i-1),1032,47,"",function(self)
            local r=self.row
            local use=not r.active
            for _,entry in ipairs(B.list) do
                if r==entry or r.bundle and entry.bundle then entry.active=use end
            end
            draw()
        end)
        b.mark=U.label(b,14,0,50,47,"","copy",amber)
        b.group=U.label(b,65,0,204,47,"","copy",muted)
        b.label=U.label(b,276,0,308,47,"","entry")
        b.before=U.label(b,596,0,183,47,"","copy",muted)
        b.after=U.label(b,789,0,232,47,"","entry",amber)
        p.rows[i]=b
    end
    p.note=U.label(p,24,534,1032,41,"","lead",muted)
    p.page=U.label(p,24,582,113,45,"","copy")
    p.next=U.button(p,149,582,157,45,T("Next"),function() B.page=B.page%math.ceil(#B.list/7)+1 draw() end)
    p.named=U.button(p,343,582,276,45,T("Legacy profiles"),function() W.open(W.hub,F.legacyProfiles) end)
    p.review=U.button(p,794,582,262,45,T("Review"),review)
end
function B.open(hub,arg)
    if not p then build() end
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values)))
    B.selection=type(arg)=="table" and arg or nil
    B.code=type(arg)=="string" and arg~="" and arg or nil
    B.report,B.reason=F.legacy.read(B.code,true,B.selection)
    B.list,B.page=B.report and rows(B.report) or {},1
    if B.report and #B.list==0 then B.reason="No supported fields in this source. Use Migration for the inspection notes." end
    p.source:SetText(B.report and ((B.selection and B.selection.name or B.report.kind).."    /    16.2.1    ·    "..#B.list.." available settings") or "Open Migration to inspect a pasted profile or layout.")
    draw()
end
function B.release()
    B.code,B.report,B.list,B.reason,B.selection=nil,nil,nil,nil,nil
    p.source:SetText("")
    for _,b in ipairs(p.rows) do b.row=nil b.before:SetText("") b.after:SetText("") end
end
