local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.offerView=B
local N=F.windows
local p,owner,draw,scan
local function clear(reason)
    R.cancel(owner,"merchant")
    B.count,B.items,B.cursor,B.selected,B.mix,B.id,B.qty=nil,nil,nil,nil,nil,nil,nil
    for _,r in ipairs(p.rows) do r:Hide() r.row=nil r.cost:SetText("") r.total:SetText("") end
    for _,r in ipairs({p.title,p.detail,p.plan,p.price,p.money,p.label}) do r:SetText("") end
    p.next:Hide() p.market:Hide()
    p.note:SetText(reason or "")
end
local function stale() clear("Merchant or offer changed. Refresh to recalculate.") end
local function observe(i)
    local r=N.offer(i)
    if not r then return end
    local link=C.get(GetMerchantItemLink,i)
    if type(link)=="string" and #link<=2048 and tonumber(link:match("item:(%d+)"))==r.id then r.link=link end
    return r
end
local function valid()
    if not B.items or not N.merchant() or B.count~=C.number(GetMerchantNumItems) then return false end
    for _,r in ipairs(B.items) do
        local t=observe(r.index)
        if not t or t.id~=r.id or t.cost~=r.cost or t.qty~=r.qty or t.stock~=r.stock or t.link~=r.link or t.reason~=r.reason then return false end
    end
    return true
end
draw=function()
    if not valid() then return stale() end
    local r=B.selected
    if not r then return clear("No matching offer was observed. Check the item ID and merchant.") end
    local pages=math.ceil(#B.items/6)
    if pages>1 then p.next:Show() else p.next:Hide() end
    p.label:SetText(F.index.title(B.id).."    ·    × "..B.qty.."      /      "..B.page.." / "..pages)
    for i,b in ipairs(p.rows) do
        local x=B.items[(B.page-1)*6+i]
        b.row=x
        if x then
            b.rowID:SetText("#"..x.index)
            b.cost:SetText(x.cost and string.format("%d ×    /    %.0f",x.qty,x.cost) or "—")
            b.total:SetText(x.single and string.format("%.0f",x.single.cost) or "—")
            b:highlight(x==r) b:Show()
        else b:Hide() end
    end
    p.title:SetText(T("Merchant row").."   "..r.index.."    /    "..T("Stock").."   "..(r.stock==-1 and T("Unlimited") or r.stock or "?"))
    p.detail:SetText(r.single and string.format("%d bundles    ·    %d extra    /    %.0f copper",r.single.packs,r.single.surplus,r.single.cost) or r.reason or r.why)
    local solve=B.limited and N.limitedMix or N.mix
    B.mix=solve(B.items,r.link,B.qty)
    if B.mix then
        local plan={}
        for _,x in ipairs(B.items) do
            local count=B.mix.counts[x.index]
            if count then plan[#plan+1]="#"..x.index.." × "..count end
        end
        p.plan:SetText(table.concat(plan,"    "))
        p.price:SetText(string.format("%.0f copper    /    %d extra",B.mix.cost,B.mix.surplus))
        local diff=r.single and B.mix.cost-r.single.cost
        p.money:SetText(diff and string.format("%+.0f copper vs. selected row",diff) or "")
    else
        p.price:SetText("") p.money:SetText("")
        p.plan:SetText(B.limited and "No verified copper combination covers this quantity. Select a matching link with sufficient stock." or "Choose a link with at least two unlimited copper offers. Limited stock and other currencies are excluded from combinations.")
    end
    p.market:Show()
    local message=B.limited and "Stock counts are treated as units. Check shared limits and currencies at the merchant. No purchase is made."
        or "Enter item ID and additional quantity (1–256). Compare only. Verify variants, prices and restrictions in game."
    p.note:SetText((B.partial and "Some rows unreadable. " or "")..message)
end
scan=function()
    if not N.merchant() or C.number(GetMerchantNumItems)~=B.count then return stale() end
    local stop=math.min(B.cursor+15,B.count)
    for i=B.cursor,stop do
        local id=C.number(GetMerchantItemID,i)
        if not id then B.partial=true end
        if id==B.id then
            local r=observe(i)
            if not r or r.id~=id then return stale() end
            if #B.items>=12 then return clear("More than 12 matching rows. Check offers directly at the merchant.") end
            r.single,r.why=N.bundle(r,B.qty)
            B.items[#B.items+1]=r
        end
    end
    if stop<B.count then
        B.cursor=stop+1
        if not R.schedule(owner,"merchant",2,scan) then stale() end
    else
        B.cursor=nil B.selected=B.items[1] B.page=1 draw()
    end
end
local function refresh()
    p.input:ClearFocus() clear()
    local id,n=p.input:GetText():match("^%s*(%d+)%s+(%d+)%s*$")
    id,n=tonumber(id),tonumber(n)
    if not id or id<1 or id>2147483647 or n<1 or n>256 then
        return clear("Enter an item ID and additional quantity from 1 to 256. Example   551 12")
    end
    if not N.merchant() then return clear("Open the merchant's purchase tab, then refresh.") end
    local count=C.number(GetMerchantNumItems)
    if not count or count<1 or count>500 or count%1~=0 then return clear("Merchant list unavailable or outside the 500-row limit.") end
    B.count,B.id,B.qty,B.items,B.cursor,B.partial=count,id,n,{},1,false
    p.note:SetText("Reading merchant prices…") scan()
end
local function build()
    p=U.panel(1124,671) B.panel=p
    F.art.heading(p,408,T("Bundle comparison"),"poster")
    U.rect(p,430,15,276,45,{.02,.04,.06})
    p.input=U.box(p,442,15,252,45,"EditBox")
    p.input:SetFontObject(GameFontHighlight) p.input:SetAutoFocus(false) p.input:SetMaxLetters(32)
    p.input:SetScript("OnEnterPressed",refresh)
    p.input:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    p.input:SetScript("OnTextChanged",function() clear("Select Refresh to compare the new quantity.") end)
    p.refresh=U.button(p,717,16,182,44,T("Refresh"),refresh)
    p.back=U.button(p,910,16,190,44,T("Back"),function() W.back("Field") end)
    p.label=U.label(p,25,82,524,53,"","section")
    p.title=U.label(p,586,82,512,53,"","section")
    U.label(p,40,143,97,37,T("Row"),"lead",muted)
    U.label(p,132,143,249,37,T("Units / copper"),"lead",muted)
    U.label(p,386,143,146,37,T("Total"),"lead",muted,"RIGHT")
    p.rows={}
    for i=1,6 do
        local b=U.button(p,24,186+(i-1)*56,525,49,"",function(self) B.selected=self.row draw() end)
        b.rowID=U.label(b,16,0,90,49,"","entry")
        b.cost=U.label(b,108,0,245,49,"","copy",muted)
        b.total=U.label(b,355,0,153,49,"","entry",amber,"RIGHT") p.rows[i]=b
    end
    p.detail=U.label(p,586,137,513,77,"","entry")
    p.mode=U.button(p,586,236,513,46,"",function()
        B.limited=not B.limited
        p.mode.caption:SetText(T("Same link").."   /   "..T(B.limited and "Include limited stock" or "Unlimited"))
        if B.selected then draw() end
    end)
    U.rect(p,586,295,513,111,{.014,.034,.054})
    p.plan=U.label(p,603,299,478,102,"","entry")
    p.price=U.label(p,586,418,513,48,"","section",amber)
    p.money=U.label(p,586,472,513,41,"","entry")
    p.next=U.button(p,24,537,525,48,T("Next"),function()
        B.page=B.page%math.ceil(#B.items/6)+1 B.selected=B.items[6*(B.page-1)+1] draw()
    end)
    p.market=U.button(p,586,537,513,48,T("Market"),function()
        if not valid() then return stale() end
        local count=C.count(B.id)
        if not count or count+B.qty>1e8 then p.note:SetText("Current holdings unavailable for a total goal.") return end
        W.open(W.hub,F.market,B.id.." "..(count+B.qty))
    end)
    p.note=U.label(p,24,597,1074,57,"","copy",muted)
end
owner=R.register("Offers",{wanted=function() return W.active==B end,start=function(o)
    for _,ev in ipairs({"MERCHANT_SHOW","MERCHANT_CLOSED","MERCHANT_UPDATE","PLAYER_ENTERING_WORLD"}) do R.on(o,ev,stale) end
    local elapsed=0
    p:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed>=1 then
            elapsed=0
            if B.items and not B.cursor and not valid() then stale() end
        end
    end)
end,stop=function() p:SetScript("OnUpdate",nil) end})
function B.open(hub,args)
    B.limited=type(args)=="table"
    if B.limited then args=args.input end
    if not p then build() end
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values))) assert(R.start(owner))
    p.mode.caption:SetText(T("Same link").."   /   "..T(B.limited and "Include limited stock" or "Unlimited"))
    p.input:SetText(args or "") refresh()
end
function B.release() p.input:ClearFocus() p.input:SetText("") clear() R.stop(owner,"Dormant") end
