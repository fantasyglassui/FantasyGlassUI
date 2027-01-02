local F=_G.FantasyGlassUI17
if not F then return end
local S,U,T=F.settings,F.ui,F.T
local Desk={active=false}
F.desk=Desk
local p,show
local Z=F.finishUI
local symbols={2,30,16,10,4,14,8,28}
local tabs={"Experiences","Layouts","Comfort","Journal","Projects","Activity"}
local function feedback(text)
    if text then
        if p.vista then p.vista:Hide() end
        F.layout.place(p.side,p,584,192)
        F.layout.place(p.readout,p,584,230)
        p.readout:SetHeight(266)
        p.readout:SetText(text)
    end
end
local function back(page)
    local hub=Desk.hub
    Desk.close()
    hub.open(page or "Home")
end
local function set(k,v)
    S.edit(Desk.hub.draft,k,v)
    show(Desk.tab)
end
local function typed()
    p.input:ClearFocus()
    return p.input:GetText():match("^%s*(.-)%s*$")
end
local function actions(tab)
    local list={}
    local function add(name,fn,selected)
        list[#list+1]={name=name,fn=fn,selected=selected}
    end
    local d=Desk.hub.draft
    if tab=="Experiences" or tab=="Layouts" then
        local key=tab=="Experiences" and "experience" or "layout"
        for i,name in ipairs(S.fields[key].choices) do
            local value=name
            if key=="experience" or i<=12 then
                add(value,function() set(key,value) end,d.values[key]==value)
            end
        end
    elseif tab=="Comfort" then
        for i,preset in ipairs(F.library.comfort) do
            local index=i
            add(preset[1],function()
                F.library.applyComfort(d,index)
                show(tab)
            end)
        end
    elseif tab=="Journal" then
        local function journal(title,cmd,prefix)
            add(title,function()
                local arg=prefix or ""
                if prefix=="add " or prefix=="input" then
                    local text=typed()
                    if text=="" then return "Enter a value in the field first." end
                    arg=(prefix=="input" and "" or prefix)..text
                end
                return F.journal.change(cmd,arg)
            end)
        end
        journal("Current step","guide","show")
        journal("Add step","guide","add ")
        journal("Previous step","guide","back")
        journal("Next step","guide","next")
        journal("Show pin","pin")
        journal("Pin here","pin","input")
        journal("Remember item","remember","input")
        journal("Find holdings","holdings","input")
        add("Copy position",function() return F.inspect.copy("pin") end)
        add("Where am I?",function() local here,why=F.field.here() return here or why end)
    elseif tab=="Projects" then
        local function pack(label,key,op,withInput)
            add(label,function()
                local text=withInput and typed() or ""
                if withInput and text=="" then return "This request needs a value." end
                return F.providers.run(key,op..text)
            end)
        end
        pack("Copy pin to route","Planner","pin")
        pack("Suggest order","Planner","suggest")
        pack("Step to guide","Planner","guide")
        pack("Current stop","Planner","")
        pack("Current project","Workbench","")
        pack("Estimate cost","Workbench","cost")
        pack("Other characters","Workbench","locations")
        pack("Check unit price","Gold","show ",true)
        pack("Last interval","Analytics","last")
        pack("Compare intervals","Analytics","compare")
    elseif tab=="Activity" then
        add("Refresh",F.library.report)
        add("Start sample",function()
            local r=F.runtime
            Desk.measure={at=F.client.now(),events=r.events,jobs=r.executed,merged=r.replaced}
            return "Counters captured. End the sample to compare. No continuous profiler is running."
        end)
        add("End sample",function()
            local a,r=Desk.measure,F.runtime
            if not a then return "Start a sample first." end
            Desk.measure=nil
            local t=F.client.now()-a.at
            if t<=0 then return "Clock interval unavailable." end
            return string.format("%.1f seconds\n%d event deliveries\n%d jobs\n%d combined requests\n\nWork counts only. CPU and frame time are unmeasured.",t,r.events-a.events,r.executed-a.jobs,r.replaced-a.merged)
        end)
        add("Package status",function() return F.command("packs","") end)
        add("Frame intervals",F.performance.status)
        add("Calibrate",function() return F.performance.calibrate("start") end)
        add("Cancel trial",function() return F.performance.calibrate("cancel") end)
        add("Review trial",function() return F.performance.calibrate("review") end)
        add("Next owner",function()
            Desk.owner=(Desk.owner or 0)%#F.runtime.names()+1
            return F.runtime.inspect(Desk.owner)
        end)
        add("Refresh owner",function() return F.runtime.inspect(Desk.owner or 1) end)
        add("Last incident",function() return F.health.issues[#F.health.issues] or "No captured incidents." end)
        add("Placement",function()
            local v=F.current
            local geom,why=F.layout.plan(v,UIParent:GetWidth(),UIParent:GetHeight(),v.party and 4 or 0)
            if not geom then return why end
            return string.format("%s\n%d by %d\nLeft %d   /   Top %d\n%s\n%s",v.layout,geom.w,geom.h,geom.x,geom.y,
                geom.stacked and "Stacked" or "Side by side",geom.clamped and "Fitted inside display bounds" or "Saved offsets fit")
        end)
    end
    return list
end
show=function(tab)
    Desk.tab=tab
    local d=Desk.hub.draft
    local v=S.effective(d.values)
    local s=F.style.forView(v)
    p.input:ClearFocus()
    p.input:SetText("")
    F.art.panel(p,s)
    p.title:SetText(T(tab))
    p.title:SetTextColor(unpack(s.accent))
    for name,b in pairs(p.tabs) do b:highlight(tab==name) end
    local list=actions(tab)
    for i,b in ipairs(p.rows) do
        local item=list[i]
        b.choice=item
        if item then
            b.caption:SetText(T(item.name))
            U.font(b.caption,math.min(19,s.size+1))
            local icon=tab=="Experiences" and symbols[i]
            if icon then b.symbol:Show() else b.symbol:Hide() end
            F.layout.place(b.caption,b,icon and 52 or 7,0)
            b.caption:SetWidth(icon and 194 or 242)
            b.caption:SetJustifyH(icon and "LEFT" or "CENTER")
            b:highlight(item.selected)
            b:Show()
        else b:Hide() end
    end
    local note=tab=="Journal" or tab=="Projects"
    if note then p.entry:Show() else p.entry:Hide() end
    p.hint:SetText(note and (tab=="Journal" and "Enter a step, pin label or item ID. Journal edits save immediately." or "Enter an item ID for a price. The other actions use saved data.") or
        tab=="Activity" and "Session counters only. Select a report for a fresh reading." or
        "Choose a proposal. Review shows every pending change before Apply.")
    p.side:SetText(note and "LOCAL RECORDS" or tab=="Activity" and "CORE HEALTH" or "DRAFT PREVIEW")
    p.pending:SetText(#S.changed(d).."   ·   "..T("Pending changes"))
    local summary=table.concat({v.design.."   /   "..v.quality,v.layout.."   /   "..v.font.."%",v.motion,
        "HUD   "..S.display("hud",v.hud),"Party   "..S.display("party",v.party),"Raid   "..S.display("raid",v.raid),
        "Linked units   "..v.links,"Monitor   "..S.display("buttons",v.buttons)},"\n")
    U.font(p.readout,math.min(18,s.size+1))
    if tab=="Journal" then
        local j=F.journal.get()
        summary=F.journal.step(j).."\n\n"..F.journal.pin(j)
    elseif tab=="Projects" then summary=F.command("packs","")
    elseif tab=="Activity" then summary=F.library.report() end
    feedback(summary)
    U.paint(p.base,Z.mix(s.bg,{0,0,0},.34))
    Z.tint(p.rim,s.light,.5)
    p.side:SetTextColor(unpack(s.light))
    if tab=="Experiences" or tab=="Layouts" or tab=="Comfort" then
        local t=F.art.layer(p,"vista",Z.scenery(s),565,183,358,92,1,"BORDER")
        if t then
            t:SetTexCoord(0,1,.11,.32)
            F.layout.place(p.readout,p,584,314)
            p.readout:SetHeight(188)
        end
    end
    F.layout.place(p.side,p,584,p.vista and p.vista:IsShown() and 277 or 192)
end
local function build()
    p=U.panel(948,620)
    Desk.panel=p
    F.art.heading(p,347,"","poster")
    p.title=p.crestTitle
    p.ledger=U.button(p,398,16,148,40,T("Ledger"),function()
        local msg=F.command("ledger","")
        if msg then feedback(msg) end
    end)
    p.board=U.button(p,558,16,198,40,T("Project board"),function()
        local msg=F.command("projects","")
        if msg then feedback(msg) end
    end)
    U.button(p,772,16,152,40,T("Back"),function() back() end)
    p.tabs={}
    for i,name in ipairs(tabs) do
        local tab=name
        p.tabs[tab]=U.button(p,24+(i-1)*151,72,145,44,T(tab),function()
            U.unfocus(p)
            show(tab)
        end)
    end
    p.hint=U.label(p,24,124,884,48,"","lead",{.74,.88,.98})
    p.rows={}
    for i=1,12 do
        p.rows[i]=U.button(p,24+((i-1)%2)*266,182+math.floor((i-1)/2)*56,256,48,"",function(b)
            if b.choice then feedback(b.choice.fn()) end
        end)
        local b=p.rows[i]
        b.uiKind="choice"
        Z.icon(b,symbols[i] or 1,14,12,24)
    end
    p.base=U.rect(p,564,182,360,328,{.016,.034,.056},"BACKGROUND")
    p.rim=Z.edge(p,564,182,360,328)
    p.side=U.label(p,584,192,320,34,"","label",{.58,.81,.96})
    p.readout=U.label(p,584,230,320,266,"","copy")
    p.readout:SetJustifyV("TOP")
    p.entry=U.box(p,24,466,520,46)
    U.rect(p.entry,0,0,520,46,{.012,.024,.052})
    p.input=U.box(p.entry,10,0,500,46,"EditBox")
    p.input:SetFontObject(GameFontHighlight)
    p.input:SetAutoFocus(false)
    p.input:SetMaxLetters(100)
    local function leave(e) e:ClearFocus() end
    p.input:SetScript("OnEscapePressed",leave)
    p.input:SetScript("OnEnterPressed",leave)
    p.pending=U.label(p,26,546,480,44,"","copy")
    U.button(p,564,544,166,48,T("Rehearse"),function()
        local hub=Desk.hub
        Desk.close()
        F.rehearsal.open(hub)
    end)
    local review=U.button(p,742,544,182,48,T("Review"),function() back("Review") end)
    review.uiKind,review.captionFloor="primary",16
end
function Desk.open(hub,tab)
    if not p then build() end
    Desk.active,Desk.hub=true,hub
    hub.panel:Hide()
    U.unfocus(p)
    F.menu.attach(hub,p)
    U.fit(p)
    show(tab or "Experiences")
    p:Show()
end
function Desk.close()
    if p then
        p.input:ClearFocus()
        p.input:SetText("")
        p.readout:SetText("")
        p:Hide()
    end
    Desk.active,Desk.measure=false,nil
end
