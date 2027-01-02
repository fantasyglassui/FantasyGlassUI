local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.funding=B
local p,owner,refresh,draw
local reserves={0,10,25,50}
local windows={false,3,5,10}
local function money(value)
    return value and string.format("%.0f",value).."  "..T("Copper") or "—"
end
local function clear(reason)
    B.view,B.probe,B.project=nil,nil,nil
    p.page:Hide() p.fill:Hide()
    for _,r in ipairs(p.rows) do
        r:Hide() r.title:SetText("") r.count:SetText("") r.cost:SetText("") r.id,r.item=nil,nil
    end
    for _,v in ipairs(p.values) do v:SetText("—") end
    p.title:SetText("") p.pace:SetText("") p.note:SetText(reason or "")
end
local function stale()
    clear("Source changed. Refresh to read current counts, prices and balance.")
end
local function validate()
    local v=B.view
    if not v or B.project~=P.data("Workbench") then return end
    if v.funds and C.number(GetMoney)~=v.funds.balance then return end
    if v.totals and v.totals.untilTime then
        local now=C.number(time)
        if not now or now<v.totals.at or now>v.totals.untilTime then return end
    end
    return true
end
local function inspect(self)
    if not validate() or not self.id then return stale() end
    local row=self.item
    if row.need>100000000 then p.note:SetText("Quantity outside the market view range.") return end
    if C.count(row.id)~=row.actual then return stale() end
    W.open(W.hub,F.market,row.id.." "..row.need)
end
draw=function()
    local v=B.view
    if not validate() then return stale() end
    local totals=v.totals
    local funds=v.funds
    local pages=math.max(1,math.ceil(#v.rows/6))
    p.title:SetText(v.title)
    if pages>1 then p.page:Show() p.page.caption:SetText(T("Next").."    "..B.page.." / "..pages) end
    for i,r in ipairs(p.rows) do
        local row=v.rows[(B.page-1)*6+i]
        r.item,r.id=row,row and row.id
        if row then
            if C.count(row.id)~=row.actual then return stale() end
            r.title:SetText(F.index.title(row.id))
            r.count:SetText(row.missing and tostring(row.missing) or "—")
            r.cost:SetText(money(row.cost))
            r:Show()
        else r:Hide() end
    end
    p.values[1]:SetText(money(totals and totals.total))
    p.values[2]:SetText(money(funds and funds.balance))
    p.values[3]:SetText(money(funds and funds.keep))
    p.values[4]:SetText(money(funds and funds.available))
    p.values[5]:SetText(money(funds and funds.short))
    if funds and funds.covered>0 then
        p.fill:SetWidth(math.max(1,411*funds.covered)) p.fill:Show()
    else p.fill:Hide() end
    local pace=v.pace
    if pace then
        p.pace:SetText(T("Estimated time").."   /   "..math.ceil(pace.estimate/60).." min\n"..T("Net per hour").."   /   "..money(pace.rate))
    else p.pace:SetText(funds and funds.short==0 and T("Fully covered") or v.reason or "Choose a recent interval count to estimate time.") end
    p.note:SetText("Uses recent manual quotes before fees. The reserve is a share of carried copper. Time assumes the same measured net rate. No purchases or transfers.")
end
refresh=function()
    clear()
    B.page=1
    local n=windows[B.window]
    p.reserve.caption:SetText(T("Reserve").."   "..reserves[B.reserve].."%")
    p.window.caption:SetText("Analytics   /   "..(n or T("Off")))
    p.mode.caption:SetText(T(B.mode=="Active" and "Active project" or "All projects"))
    local w,why=P.require("Workbench")
    if not w then return clear(why) end
    B.project=P.data("Workbench")
    local view,msg=w.funding(B.project,B.mode,reserves[B.reserve],n)
    if not view then return clear(msg) end
    B.view,B.probe=view,1
    draw()
end
local function build()
    p=U.panel(1136,688) B.panel=p
    F.art.heading(p,329,T("Project funding"),"poster")
    p.mode=U.button(p,353,16,171,44,"",function() B.mode=B.mode=="Active" and "All" or "Active" refresh() end)
    p.reserve=U.button(p,534,16,158,44,"",function() B.reserve=B.reserve%#reserves+1 refresh() end)
    p.window=U.button(p,702,16,164,44,"",function() B.window=B.window%#windows+1 refresh() end)
    p.refresh=U.button(p,876,16,114,44,T("Refresh"),refresh)
    p.back=U.button(p,1000,16,112,44,T("Back"),function() W.back("Field") end)
    p.title=U.label(p,24,83,1076,48,"","section",muted)
    U.label(p,39,138,267,44,T("Material"),"copy",muted)
    U.label(p,331,138,88,44,T("Short"),"copy",muted,"RIGHT")
    U.label(p,430,138,182,44,T("Estimated cost"),"copy",muted,"RIGHT")
    p.rows={}
    for i=1,6 do
        local b=U.button(p,24,190+(i-1)*61,601,56,"",inspect)
        b.title=U.label(b,14,0,280,56,"","copy")
        b.count=U.label(b,303,0,90,56,"","entry",amber,"RIGHT")
        b.cost=U.label(b,405,0,182,56,"","lead",nil,"RIGHT")
        p.rows[i]=b
    end
    U.rect(p,654,139,458,409,{.014,.025,.044})
    p.values={}
    for i,k in ipairs({"Project estimate","Balance","Reserved","Available","Funding gap"}) do
        local y=147+(i-1)*50
        U.label(p,674,y,202,48,T(k),"copy",muted)
        p.values[i]=U.label(p,855,y,234,48,"","entry",i==5 and amber or nil,"RIGHT")
    end
    U.rect(p,676,409,411,7,{.08,.14,.23},"BORDER")
    p.fill=U.rect(p,676,409,1,7,amber,"ARTWORK")
    p.pace=U.label(p,676,430,411,99,"","subhead",amber)
    p.page=U.button(p,24,566,190,46,"",function()
        B.page=B.page%math.ceil(#B.view.rows/6)+1 draw()
    end)
    p.budget=U.button(p,228,566,397,46,T("Project budget"),function()
        W.open(W.hub,F.budgetBook,B.mode=="All" and "all" or nil)
    end)
    p.runs=U.button(p,654,566,458,46,T("Session history"),function() W.open(W.hub,F.runView) end)
    p.note=U.label(p,24,620,1088,53,"","copy",muted)
end
owner=R.register("FundingView",{wanted=function() return W.active==B end,start=function(o)
    for _,ev in ipairs({"@ledger","@projects","BAG_UPDATE","BAG_UPDATE_DELAYED","PLAYER_MONEY","PLAYER_ENTERING_WORLD","BANKFRAME_CLOSED","MERCHANT_CLOSED"}) do
        R.on(o,ev,stale)
    end
    local elapsed=0
    p:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if not B.view or elapsed<.5 then return end
        elapsed=0
        if not validate() then return stale() end
        local rows=B.view.rows
        for i=1,math.min(4,#rows) do
            local row=rows[B.probe]
            if C.count(row.id)~=row.actual then return stale() end
            B.probe=B.probe%#rows+1
        end
    end)
end,stop=function() p:SetScript("OnUpdate",nil) end})
function B.open(hub,args)
    if not p then build() end
    local s=F.style.forView(S.effective(hub.draft.values))
    F.art.panel(p,s) U.paint(p.fill,s.accent)
    B.mode,B.reserve,B.window=args=="all" and "All" or "Active",1,1
    assert(R.start(owner)) refresh()
end
function B.release() R.stop(owner,"Dormant") clear() end
