local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.basket=B
local N=F.windows
local p,owner,refresh,draw
local function money(n)
    return n and string.format("%.0f",n) or "—"
end
local function clear(note)
    R.cancel(owner,"scan")
    B.scan,B.list,B.source,B.summary,B.quotes,B.count=nil,nil,nil,nil,nil,nil
    for _,b in ipairs(p.rows) do
        b:Hide() b.item=nil b.label:SetText("") b.hint:SetText("")
        for _,field in ipairs(b.cells) do field:SetText("") end
    end
    p.next:Hide() p.prev:Hide() p.page:SetText("") p.total:SetText("") p.compare:SetText("")
    p.info:SetText(note or "Source changed. Refresh the basket.")
end
local function fresh()
    if not B.count or not N.merchant() or C.number(GetMerchantNumItems)~=B.count
        or B.source~=P.data("Workbench") then return false end
    local q=B.quotes
    if q and q.untilTime then
        local now=C.number(time)
        if not now or now<q.at or now>q.untilTime then return false end
    end
    return true
end
local function inspect(self)
    local r=self.item
    if not r or not fresh() or C.count(r.id)~=r.actual then return clear() end
    if r.offer then
        local a=N.offer(r.offer.index)
        if not a or a.id~=r.id or a.qty~=r.offer.qty or a.cost~=r.offer.cost or a.stock~=r.offer.stock or a.reason then return clear() end
    end
    W.open(W.hub,F.market,r.id.." "..r.need)
end
draw=function()
    if not B.list or not fresh() then return clear() end
    local last=math.max(1,math.ceil(#B.list/6))
    p.page:SetText(B.page.." / "..last)
    if B.page>1 then p.prev:Show() else p.prev:Hide() end
    if B.page<last then p.next:Show() else p.next:Hide() end
    for i,b in ipairs(p.rows) do
        local r=B.list[(B.page-1)*6+i]
        b.item=r
        if r then
            b.label:SetText(F.index.title(r.id))
            local a=r.bundle
            b.hint:SetText("#"..r.id.."    "..(a and (T("Offer").." "..r.offer.index) or
                not r.missing and "Bags unknown" or r.missing==0 and "Covered" or r.reason or "No verified offer"))
            b.cells[1]:SetText(money(r.missing))
            b.cells[2]:SetText(a and (a.packs.." × "..r.offer.qty) or "—")
            b.cells[3]:SetText(money(a and a.surplus))
            b.cells[4]:SetText(money(a and a.cost))
            b.cells[5]:SetText(money(r.cost))
            b:Show()
        else b:Hide() end
    end
end
local function finish(scan)
    B.scan=nil
    local totals,why=N.basket(scan.rows)
    if not totals then return clear(why) end
    B.summary,B.list=totals,scan.rows
    local note="Select Prices for manual quotes and available balance."
    if B.prices then
        local g,reason=P.require("Gold")
        if g then B.quotes,reason=g.basket(B.list,totals) end
        local q=B.quotes
        if not q then
            for _,r in ipairs(B.list) do r.cost=nil end
            note=reason or "Gold unavailable."
        else
            note=T("Manual").."   "..money(q.total).."   ·   "..q.priced.." / "..q.short.." priced"
            if q.difference then note=note..string.format("   ·   Merchant %+.0f",q.difference) end
            note=note..(q.balance or "")
        end
    end
    p.total:SetText(T(totals.total and "Total" or "Subtotal").."   "..money(totals.known).." "..T("copper")..
        "   ·   "..totals.matched.." / "..totals.count.." matched   ·   "..totals.unknown.." unknown")
    p.compare:SetText(note)
    p.info:SetText("Lowest cost from a single offer per item ID. Check variants and charges at the merchant. Select a row for details.")
    draw()
end
refresh=function()
    clear()
    B.page=1
    p.mode.caption:SetText(T(B.mode))
    p.prices:highlight(B.prices)
    if not N.merchant() then return clear("Open the merchant's selling tab first.") end
    local n=C.number(GetMerchantNumItems)
    if not n or n<0 or n>500 or n%1~=0 then return clear("Merchant listing unavailable or too large.") end
    local w,why=P.require("Workbench")
    if not w then return clear(why or "Workbench unavailable.") end
    local source=P.data("Workbench")
    local rows,msg=w.shopping(source,B.mode)
    if not rows then return clear(msg) end
    if #rows==0 then return clear("All components covered by bags.") end
    local scan={rows=rows,map={},next=1}
    for _,r in ipairs(rows) do if r.missing and r.missing>0 then scan.map[r.id]=r end end
    B.source,B.count,B.scan=source,n,scan
    local function batch()
        if B.scan~=scan then return end
        if not fresh() then return clear() end
        local stop=math.min(scan.next+15,n)
        for i=scan.next,stop do
            local a=N.offer(i)
            if a and scan.map[a.id] then N.consider(scan.map[a.id],a) end
        end
        scan.next=stop+1
        if stop==n then finish(scan)
        else
            p.info:SetText(T("Offers").."   "..stop.." / "..n)
            if not R.schedule(owner,"scan",2,batch) then clear() end
        end
    end
    batch()
end
local function build()
    p=U.panel(1144,696) B.panel=p
    F.art.heading(p,373,T("Merchant basket"),"masthead")
    p.mode=U.button(p,406,16,127,44,"",function() B.mode=({Project="All",All="Chain",Chain="Project"})[B.mode] refresh() end)
    p.recipes=U.button(p,544,16,161,44,T("Recipe steps"),function() W.open(W.hub,F.recipeView) end)
    p.prices=U.button(p,716,16,123,44,T("Prices"),function() B.prices=not B.prices refresh() end)
    p.refresh=U.button(p,850,16,137,44,T("Refresh"),refresh)
    p.back=U.button(p,998,16,122,44,T("Back"),function() W.back("Field") end)
    local cols={{"Short",370,93},{"Bundles",478,143},{"Surplus",635,110},{"Merchant",754,153},{"Manual",919,160}}
    U.label(p,40,82,325,38,T("Material"),"entry",muted)
    for _,v in ipairs(cols) do U.label(p,24+v[2],82,v[3],38,T(v[1]),"copy",muted,"RIGHT") end
    p.rows={}
    for i=1,6 do
        local b=U.button(p,24,128+(i-1)*68,1096,61,"",inspect)
        b.label=U.label(b,16,3,350,29,"","entry")
        b.hint=U.label(b,16,32,350,24,"","label",muted)
        b.cells={}
        for j,v in ipairs(cols) do b.cells[j]=U.label(b,v[2],0,v[3],61,"","entry",j==4 and amber or nil,"RIGHT") end
        p.rows[i]=b
    end
    p.total=U.label(p,24,544,724,38,"","subhead",amber)
    p.compare=U.label(p,24,582,745,35,"","copy")
    p.prev=U.button(p,778,551,122,45,T("Previous"),function() B.page=B.page-1 draw() end)
    p.page=U.label(p,917,551,73,45,"","copy",muted)
    p.next=U.button(p,998,551,122,45,T("Next"),function() B.page=B.page+1 draw() end)
    p.info=U.label(p,24,626,1096,54,"","copy",muted)
end
owner=R.register("MerchantBasket",{wanted=function() return W.active==B end,start=function(o)
    for _,ev in ipairs({"@projects","PLAYER_MONEY","BAG_UPDATE","BAG_UPDATE_DELAYED","PLAYER_ENTERING_WORLD","MERCHANT_SHOW","MERCHANT_UPDATE","MERCHANT_CLOSED"}) do
        R.on(o,ev,function() clear() end)
    end
    local elapsed=0
    p:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed>=1 then elapsed=0 if B.count and not fresh() then clear() end end
    end)
end,stop=function() p:SetScript("OnUpdate",nil) end})
function B.open(hub,args)
    if not p then build() end
    B.mode,B.prices=args=="all" and "All" or args=="chain" and "Chain" or "Project",false
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values)))
    assert(R.start(owner)) refresh()
end
function B.release() R.stop(owner,"Dormant") clear("") end
