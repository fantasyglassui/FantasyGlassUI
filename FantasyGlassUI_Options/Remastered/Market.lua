local F=_G.FantasyGlassUI17
if not F then return end
local W,U,R,T,C,P,N=F.workspace,F.ui,F.runtime,F.T,F.client,F.providers,F.windows
local B={}
F.market=B
local p,owner,draw,refresh
local muted={.7,.83,.93}
local function withdraw(reason)
    R.cancel(owner,"offers")
    B.cursor,B.offers,B.offer,B.total,B.count=nil,{},1,nil,nil
    p.vendor:SetText(reason or "Open the merchant and refresh.")
    p.result:SetText("No verified total")
    p.balance:SetText("")
    p.manual:SetText("")
    p.more:Hide()
end
local function quote()
    local r=B.list[B.index]
    if not r then return end
    p.manual:SetText(B.gold and r.missing and r.missing>0 and B.gold.compareOffer(r.id,r.missing,B.total)
        or "Manual price comparison requires Gold and a known shortage.")
end
local function show()
    local row=B.offers[B.offer]
    local r=B.list[B.index]
    B.total=nil
    p.balance:SetText("")
    if not row then
        withdraw(B.partial and "No match confirmed. Partial inventory." or "No matching merchant row observed.")
        quote()
        return
    end
    local now=N.offer(row.index)
    if not now or now.id~=row.id or now.qty~=row.qty or now.cost~=row.cost or now.stock~=row.stock or now.reason~=row.reason
        or C.count(r.id)~=r.actual then withdraw("Offer or bags changed. Refresh.") return end
    local stock=now.stock==-1 and "Unlimited" or now.stock or "?"
    p.vendor:SetText("Offer "..B.offer.." / "..#B.offers.."    ·    Row "..row.index.."    ·    Stock "..stock..
        "\n"..(now.cost and string.format("%d per bundle    /    %.0f copper",now.qty,now.cost) or "Price unavailable"))
    if #B.offers>1 then p.more:Show() else p.more:Hide() end
    local total,why=N.bundle(now,r.missing)
    B.total=total
    if total then
        p.result:SetText(string.format("%d bundles   /   %d units   /   %d extra\n%.0f copper",total.packs,total.units,total.surplus,total.cost))
        local balance=C.number(GetMoney)
        local known=balance and balance>=0 and balance<9e15 and balance%1==0
        p.balance:SetText(known and string.format("%s %.0f copper",balance>=total.cost and "Remaining" or "Short",math.abs(balance-total.cost)) or "Balance unavailable")
    else p.result:SetText(why) end
    quote()
end
local function scan()
    if W.active~=B or not B.cursor then return end
    if not N.merchant() or B.count~=C.number(GetMerchantNumItems) then withdraw("Merchant changed. Refresh.") return end
    local first=B.cursor
    local id=B.list[B.index].id
    for i=first,math.min(first+15,B.count) do
        local seen=C.number(GetMerchantItemID,i)
        if not seen then B.partial=true end
        if seen==id then
            local row=N.offer(i)
            if row and row.id==id then B.offers[#B.offers+1]=row else B.partial=true end
        end
    end
    if first+16<=B.count then
        B.cursor=first+16
        if not R.schedule(owner,"offers",2,scan) then withdraw("Refresh to retry.") end
    else B.cursor=nil show() end
end
local function inspect()
    withdraw()
    local r=B.list[B.index]
    p.item:SetText(r and F.index.title(r.id).."    /    "..r.id or T("Choose an item"))
    if not r then return end
    if not r.missing then withdraw("Bag count unavailable.") return end
    if r.missing==0 then withdraw("Already covered by bags.") return end
    quote()
    if not N.merchant() then return end
    local count=C.number(GetMerchantNumItems)
    if not count or count<0 or count>500 or count%1~=0 then p.vendor:SetText("Merchant size unavailable or above 500.") return end
    B.count,B.partial,B.cursor=count,false,1
    p.vendor:SetText("Reading visible offers…")
    scan()
end
draw=function()
    local offset=math.floor((B.index-1)/5)*5
    for i,b in ipairs(p.rows) do
        local k=offset+i
        local r=B.list[k]
        b.index=k
        if r then
            b.name:SetText(F.index.title(r.id).."   /   "..r.id)
            b.amount:SetText("Bags "..(r.actual or "?").."   /   Need "..r.need)
            b.state:SetText(not r.missing and "Unknown" or r.missing==0 and "Covered" or "Short  "..r.missing)
            b:highlight(k==B.index)
            b:Show()
        else b:Hide() end
    end
    p.page:SetText((#B.list>0 and B.index or 0).." / "..#B.list)
    p.mode.caption:SetText(T(B.mode or "Project"))
    p.gold:highlight(B.gold~=nil)
    inspect()
end
local function invalidate(message)
    B.list,B.index={},1
    draw()
    p.info:SetText(message)
end
refresh=function()
    p.input:ClearFocus()
    local rows,note,missing,unknown
    if B.mode then
        local pack,why=P.require("Workbench")
        if not pack then invalidate(why) return end
        rows,note,missing,unknown=pack.shopping(P.data("Workbench"),B.mode)
        if not rows then invalidate(note) return end
        p.info:SetText(B.mode.."    /    "..missing.." short    /    "..unknown.." unknown")
    elseif B.id then
        local n=C.count(B.id)
        rows={{id=B.id,need=B.need,actual=n,missing=n and math.max(0,B.need-n)}}
        p.info:SetText("Manual requirement   /   Accessible bags")
    else invalidate("Enter item ID and quantity, or load Workbench.") return end
    B.list=rows
    B.index=math.max(1,math.min(B.index,#rows))
    draw()
end
local function request()
    if p.input:GetText()~="" then p.hint:Hide() end
    local a,b=p.input:GetText():match("^ *(%d+) +(%d+) *$")
    local id,n=tonumber(a),tonumber(b)
    if not F.settings.valid("item",id) or id==0 or not F.finite(n) or n<1 or n>1e8 then
        B.mode,B.id=nil,nil
        invalidate("Use a positive item ID and quantity.")
        return
    end
    B.mode,B.id,B.need,B.index=nil,id,n,1
    refresh()
end
local function build()
    p=U.panel(1110,666)
    B.panel=p
    F.art.heading(p,384,T("Market review"),"poster")
    p.project=U.button(p,414,16,149,44,T("Workbench"),function() B.mode,B.index="Project",1 refresh() end)
    p.mode=U.button(p,572,16,118,44,"",function()
        B.mode=({Project="All",All="Chain",Chain="Project"})[B.mode] or "Project"
        B.index=1
        refresh()
    end)
    p.gold=U.button(p,700,16,110,44,T("Prices"),function()
        if B.gold then B.gold=nil else
            local pack,why=P.require("Gold")
            if not pack then p.info:SetText(why) return end
            B.gold=pack
        end
        refresh()
    end)
    p.refresh=U.button(p,820,16,126,44,T("Refresh"),refresh)
    p.back=U.button(p,956,16,130,44,T("Back"),function() W.back("Field") end)
    U.rect(p,24,82,308,45,{.01,.02,.04})
    p.input=U.box(p,36,82,284,45,"EditBox")
    p.input:SetAutoFocus(false)
    p.input:SetFontObject(GameFontHighlight)
    p.input:SetMaxLetters(38)
    p.hint=U.label(p.input,0,0,284,45,"Item ID   +   quantity","lead",muted)
    p.input:SetScript("OnTextChanged",function(self)
        if self:GetText()=="" then p.hint:Show() else p.hint:Hide() end
    end)
    p.input:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    p.input:SetScript("OnEnterPressed",request)
    p.check=U.button(p,343,82,154,45,T("Check"),request)
    p.info=U.label(p,525,79,561,51,"","copy",muted)
    p.rows={}
    for i=1,5 do
        local b=U.button(p,24,152+(i-1)*76,472,68,"",function(self) B.index=self.index draw() end)
        b.name=U.label(b,16,2,438,34,"","copy")
        b.amount=U.label(b,16,34,260,29,"","lead",muted)
        b.state=U.label(b,280,34,176,29,"","lead",{1,.82,.49},"RIGHT")
        p.rows[i]=b
    end
    p.prev=U.button(p,24,541,138,45,T("Previous"),function() B.index=math.max(1,B.index-5) draw() end)
    p.page=U.label(p,170,541,178,45,"","copy",muted,"CENTER")
    p.next=U.button(p,358,541,138,45,T("Next"),function() B.index=math.max(1,math.min(#B.list,B.index+5)) draw() end)
    U.rect(p,520,152,566,434,{.012,.023,.042})
    p.item=U.label(p,542,159,518,58,"","banner")
    p.vendor=U.label(p,542,221,518,65,"","copy",muted)
    p.result=U.label(p,542,292,518,95,"","banner")
    p.balance=U.label(p,542,384,518,38,"","copy",muted)
    p.manual=U.label(p,542,425,518,77,"","copy")
    p.stock=U.button(p,747,516,144,48,T("Stock finder"),function()
        local row=B.list and B.list[B.index or 1]
        W.open(W.hub,F.stock,row and tostring(row.id) or "")
    end)
    p.budget=U.button(p,899,516,165,48,T("Project budget"),function()
        W.open(W.hub,F.budgetBook,B.mode and B.mode:lower() or "")
    end)
    p.more=U.button(p,542,516,197,48,T("Next offer"),function() if #B.offers<2 then return end B.offer=B.offer%#B.offers+1 show() end)
    U.label(p,26,601,571,49,"Item ID and goal, e.g. 551 8. Check variants and stock at the merchant.","lead",muted)
    p.offers=U.button(p,604,600,247,46,T("Bundle comparison"),function()
        local r=B.list and B.list[B.index or 1]
        W.open(W.hub,F.offerView,r and r.missing and r.missing>0 and (r.id.." "..r.missing) or "")
    end)
    p.basket=U.button(p,862,600,224,46,T("Merchant basket"),function()
        W.open(W.hub,F.basket,B.mode and B.mode:lower() or "")
    end)
end
owner=R.register("Market",{
    wanted=function() return W.active==B end,
    start=function(o)
        for _,event in ipairs({"BAG_UPDATE","PLAYER_ENTERING_WORLD","@projects","PLAYER_MONEY","MERCHANT_UPDATE","MERCHANT_SHOW","MERCHANT_CLOSED"}) do
            R.on(o,event,function(ev)
                if ev=="MERCHANT_CLOSED" then withdraw("Merchant closed.") return end
                invalidate("Source changed. Refresh to recheck quantities and prices.")
            end)
        end
        local elapsed=0
        p:SetScript("OnUpdate",function(_,dt)
            elapsed=elapsed+dt
            if elapsed<1 then return end
            elapsed=0
            if B.count and not N.merchant() then withdraw("Merchant closed.") end
            if B.gold then quote() end
        end)
    end,
    stop=function()
        p:SetScript("OnUpdate",nil)
        p.input:ClearFocus()
        p.input:SetText("")
        B.id,B.mode,B.list,B.offers,B.cursor,B.gold,B.total,B.count=nil,nil,nil,nil,nil,nil,nil,nil
    end})
function B.open(hub,requestText)
    if not p then build() end
    F.art.panel(p,F.style.forView(F.settings.effective(hub.draft.values)))
    assert(R.start(owner))
    B.index=1
    p.hint:Show()
    if requestText=="project" then B.mode="Project" refresh()
    elseif requestText and requestText~="" then p.input:SetText(requestText) request()
    elseif F.saved.item>0 then p.input:SetText(F.saved.item.." 1") request()
    else refresh() end
end
function B.release() R.stop(owner,"Dormant") end
