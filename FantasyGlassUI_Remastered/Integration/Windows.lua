local _,F=...
if F~=_G.FantasyGlassUI17 then return end
local R,C,L,U=F.runtime,F.client,F.layout,F.ui
local N={}
F.windows=N
-- Read-only observations. No hook, click forwarding, frame mutation or
-- protected anchor. Convert scaled window coordinates to UIParent units.
local sources={
    {"WorldMapFrame","Map","Map"},{"BankFrame","Bank","Inventory"},
    {"MerchantFrame","Merchant","Inventory"},{"CharacterFrame","Equipment","Inventory"},
    {"ContainerFrameCombinedBags","Bags","Inventory"},
}
for i=1,6 do sources[#sources+1]={"ContainerFrame"..i,"Bags","Inventory"} end
local visible=C.visible
-- No merchant operation is dispatched. The offer stays tied to one visible
-- merchant row and must be rechecked before showing a calculated total.
function N.merchant()
    local f=_G.MerchantFrame
    if C.locked() or F.safe or C.hidden(f) or not f then return false end
    local ok,on=pcall(visible,f)
    if not ok or on~=true then return false end
    local readable,tab=pcall(function() return f.selectedTab end)
    return readable and not C.hidden(tab) and (tab==nil or tab==1)
end
local function whole(n,lo,hi)
    return F.finite(n) and n%1==0 and n>=lo and n<=hi
end
function N.offer(i)
    if not N.merchant() or not whole(i,1,500) then return end
    local id=C.number(GetMerchantItemID,i)
    if not whole(id,1,2147483647) then return end
    local info=C.get(C.method(C_MerchantFrame,"GetItemInfo"),i)
    local row={id=id,index=i}
    if type(info)~="table" then return row end
    local ok,cost,qty,left,ext,more,can=pcall(function()
        return info.price,info.stackCount,info.numAvailable,info.extendedCost,info.hasExtendedCost,info.isPurchasable
    end)
    if not ok or C.hidden(cost) or C.hidden(qty) or C.hidden(left) or C.hidden(ext) or C.hidden(more) or C.hidden(can) then return row end
    if C.number(GetMerchantItemID,i)~=id then return end
    if not whole(qty,1,1000000) or not whole(cost,1,1e11) then return row end
    row.cost,row.qty=cost,qty
    if whole(left,-1,1e8) then row.stock=left end
    local extra=C.number(GetMerchantItemCostInfo,i)
    if (ext~=nil and ext~=false) or (more~=nil and more~=false) or extra~=0 and
        (type(GetMerchantItemCostInfo)=="function" or ext~=false and more~=false) then
        row.reason="Additional costs or unknown currency"
    elseif can==false then row.reason="Purchase unavailable"
    elseif row.stock==nil then row.reason="Stock unavailable" end
    return row
end
function N.bundle(row,missing)
    if not row or not row.cost or not whole(missing,1,1e8) then return nil,"No verified offer or known shortage" end
    if row.reason then return nil,row.reason end
    local packs=math.ceil(missing/row.qty)
    local units=packs*row.qty
    if row.stock~=-1 and row.stock<units then return nil,"Limited stock. Check the merchant." end
    local total=packs*row.cost
    if total>=9e15 then return nil,"Total out of range" end
    return {packs=packs,units=units,surplus=units-missing,cost=total}
end
-- Match a shortage to one merchant slot. Never combine currencies, slots or variants.
function N.consider(line,offer)
    if not offer or line.id~=offer.id then return end
    local bundle,why=N.bundle(offer,line.missing)
    if not bundle then line.reason=why return end
    local old=line.bundle
    if not old or bundle.cost<old.cost or bundle.cost==old.cost and bundle.surplus<old.surplus then
        line.bundle,line.offer=bundle,offer
    end
end
-- Compare combinations only within a single exact link with unlimited
-- copper stock. Limited listings may share a cap, so keep them separate.
-- dp[k] covers at least k units. Positive prices make each dependency smaller.
function N.mix(rows,link,qty)
    if not whole(qty,1,256) or type(link)~="string" or #rows>12 then return end
    local offers={}
    for _,r in ipairs(rows) do
        if r.link==link and not r.reason and r.stock==-1 and whole(r.cost,1,1e11)
            and whole(r.qty,1,1e6) and tonumber(link:match("item:(%d+)"))==r.id then
            offers[#offers+1]=r
        end
    end
    if #offers<2 then return end
    local dp={[0]={cost=0,units=0,packs=0}}
    for n=1,qty do
        local best
        for _,r in ipairs(offers) do
            local prev=dp[math.max(0,n-r.qty)]
            local cost,units=prev.cost+r.cost,prev.units+r.qty
            if not best or cost<best.cost or cost==best.cost and (units<best.units or units==best.units and prev.packs+1<best.packs) then
                best={cost=cost,units=units,packs=prev.packs+1,row=r.index,prior=prev}
            end
        end
        dp[n]=best
    end
    local last,counts=dp[qty],{}
    local at=last
    while at.row do counts[at.row]=(counts[at.row] or 0)+1 at=at.prior end
    return {cost=last.cost,units=last.units,surplus=last.units-qty,packs=last.packs,counts=counts}
end
-- Bounded covering knapsack. Each binary lot of a finite row may be used
-- once. Cap states at the target but keep actual units for surplus ties.
function N.limitedMix(rows,link,qty)
    if type(rows)~="table" or #rows>12 or type(link)~="string" or #link>2048 or not whole(qty,1,256) then return end
    local id=tonumber(link:match("item:(%d+)"))
    if not whole(id,1,2147483647) then return end
    local dp={[0]={cost=0,units=0,packs=0}}
    local seen={}
    for _,r in ipairs(rows) do
        if r.link==link and r.id==id and not r.reason and whole(r.stock,-1,1e8)
            and whole(r.cost,1,1e11) and whole(r.qty,1,1e6) then
            if not whole(r.index,1,500) or seen[r.index] then return end
            seen[r.index]=true
            local left,lot=math.ceil(qty/r.qty),1
            if r.stock~=-1 then left=math.min(left,math.floor(r.stock/r.qty)) end
            while left>0 do
                local n=math.min(left,lot)
                for j=qty-1,0,-1 do
                    local prev=dp[j]
                    if prev then
                        local units,cost,packs=prev.units+n*r.qty,prev.cost+n*r.cost,prev.packs+n
                        local k=math.min(units,qty)
                        local old=dp[k]
                        if not old or cost<old.cost or cost==old.cost and
                            (units<old.units or units==old.units and packs<old.packs) then
                            dp[k]={units=units,cost=cost,packs=packs,index=r.index,n=n,prev=prev}
                        end
                    end
                end
                left,lot=left-n,lot*2
            end
        end
    end
    local plan=dp[qty]
    if not plan then return end
    local counts,node={},plan
    while node.index do
        counts[node.index]=(counts[node.index] or 0)+node.n
        node=node.prev
    end
    return {counts=counts,units=plan.units,cost=plan.cost,packs=plan.packs,surplus=plan.units-qty}
end
function N.basket(lines)
    local result={count=0,matched=0,unknown=0,known=0}
    for _,line in ipairs(lines) do
        if not line.missing then result.unknown=result.unknown+1
        elseif line.missing>0 then
            result.count=result.count+1
            if line.bundle then
                result.matched=result.matched+1
                result.known=result.known+line.bundle.cost
                if result.known>=9e15 then return nil,"Total out of range." end
            end
        end
    end
    if result.count==result.matched and result.unknown==0 then result.total=result.known end
    return result
end
function N.bank()
    local frame=_G.BankFrame
    if C.hidden(frame) or not frame or C.locked() or F.safe then return false end
    local ok,on=pcall(visible,frame)
    return ok and on or false
end
function N.bankIDs()
    local ids,seen={},{}
    if not N.bank() then return ids end
    local function add(key)
        local n=C.number(function() return Enum.BagIndex[key] end)
        if n and n%1==0 and (n<0 or n>5) and not seen[n] then
            ids[#ids+1]=n
            seen[n]=true
        end
    end
    for i=1,12 do add("CharacterBankTab_"..i) end
    if #ids==0 then
        add("Bank")
        for i=1,7 do add("BankBag_"..i) end
    end
    return ids
end
-- Account tabs require explicit, distinct client bag identifiers. Never
-- guess offsets or combine their inventory with bags or personal storage.
function N.accountTabs()
    local tabs,used={},{}
    if not N.bank() then return tabs end
    for _,id in ipairs(N.bankIDs()) do used[id]=true end
    for i=1,12 do
        local id=C.number(function() return Enum.BagIndex["AccountBankTab_"..i] end)
        if whole(id,6,10000) and not used[id] then
            used[id]=true
            tabs[#tabs+1]={id=id,tab=i}
        end
    end
    return tabs
end
local function inspect(frame)
    if not visible(frame) then return end
    local left,top=C.number(frame.GetLeft,frame),C.number(frame.GetTop,frame)
    local w,h=C.number(frame.GetWidth,frame),C.number(frame.GetHeight,frame)
    local scale,root=C.number(frame.GetEffectiveScale,frame),C.number(UIParent.GetEffectiveScale,UIParent)
    if not left or not top or not w or not h or w<=0 or h<=0 or not scale or not root or scale<=0 or root<=0 then return false end
    local ratio=scale/root
    return {x=left*ratio,y=UIParent:GetHeight()-top*ratio,w=w*ratio,h=h*ratio}
end
local function fit(anchor,avoid,w,h)
    local sw,sh=UIParent:GetWidth(),UIParent:GetHeight()
    local margin=F.current.edge
    local form=L.forms[F.current.layout] or {}
    local left,right=math.max(margin,form.left or 0),math.max(margin,form.right or 0)
    local top=math.max(margin,math.min(anchor.y,sh-h-margin))
    local x=math.max(left,math.min(anchor.x,sw-w-right))
    for _,p in ipairs({{anchor.x+anchor.w+12,top},{anchor.x-w-12,top},{x,anchor.y+anchor.h+12},{x,anchor.y-h-12}}) do
        local b={x=p[1],y=p[2],w=w,h=h}
        if b.x>=left and b.y>=margin and b.x+w<=sw-right and b.y+h<=sh-margin
            and L.separate(b,F.encounter.plan) and L.separate(b,F.raid.bounds) and L.separate(b,F.field.bounds) then
            local good=true
            for _,other in ipairs(avoid) do if not L.separate(b,other) then good=false break end end
            if good then return b end
        end
    end
end
local function summary(kind)
    if kind=="Map" or kind=="Minimap" then
        local j=F.journal.get()
        local position=F.field.here()
        return (position or "Position unavailable").."\n"..F.journal.pin(j).."\n"..F.field.direction(j),kind=="Minimap" and "compass" or "atlas"
    elseif kind=="Bank" then
        return "Personal storage\n"..#N.bankIDs().." candidate containers\nCoverage depends on visible slots.","bank"
    elseif kind=="Merchant" then
        local count=C.number(GetMerchantNumItems)
        local balance=C.number(GetMoney)
        return (count and count.." merchant entries" or "Stock unknown").."\n"..(balance and string.format("%.0f copper on hand",balance) or "Balance unknown"),"market"
    elseif kind=="Equipment" then
        local low,number,slots=nil,0,0
        if type(GetInventoryItemDurability)=="function" then
            for slot=1,19 do
                local ok,a,b=pcall(GetInventoryItemDurability,slot)
                if ok and not C.hidden(a) and not C.hidden(b) and F.finite(a) and F.finite(b) and b>0 and a>=0 and a<=b then
                    if not low or a/b<low then low,number=a/b,slot end
                    slots=slots+1
                end
            end
        end
        return low and string.format("Lowest durability   %d%%\nSlot %d   /   %d readings",math.floor(low*100),number,slots) or "No visible durability readings.","compare"
    end
    local id=F.current.item
    return id>0 and F.field.holdings(id) or "Select a tracked item in the Fieldbook.","book"
end
local function hide(reason)
    if N.panel then N.panel:Hide() N.panel.body:SetText("") end
    N.bounds,N.kind,N.reason=nil,nil,reason
end
N.hide=hide
function N.refresh(force)
    local mode=F.current.companions
    if (mode=="Off" and not F.current.miniGuide) or F.safe or C.locked() or N.paused then hide("Paused") return end
    local hub=F.providers.providers.Options
    if (hub and hub.panel and (hub.panel:IsShown() or F.workspace.active or F.desk.active or F.rehearsal.active or hub.moving))
        or (F.recovery.panel and F.recovery.panel:IsShown()) or (F.inspect.box and F.inspect.box:IsShown()) then hide("Editor open") return end
    local anchor,kind
    local avoid={}
    for _,spec in ipairs(sources) do
        local frame=_G[spec[1]]
        if not C.hidden(frame) and frame then
            local ok,rect=pcall(inspect,frame)
            if not ok or rect==false then hide("Window bounds unavailable") return end
            if rect then
                avoid[#avoid+1]=rect
                if not anchor and (mode=="All" or mode==spec[3]) then anchor,kind=rect,spec[2] end
            end
        end
    end
    if F.current.miniGuide and not C.hidden(_G.Minimap) and _G.Minimap then
        local ok,mini=pcall(inspect,_G.Minimap)
        if not ok or mini==false then hide("Minimap bounds unavailable") return end
        if mini then
            avoid[#avoid+1]=mini
            if not anchor then anchor,kind=mini,"Minimap" end
        end
    end
    if not anchor then hide("Waiting for a supported window") return end
    local size=math.max(15,math.min(22,math.floor(F.current.font*.14)))
    local w,h=316,110+size*5
    local b=fit(anchor,avoid,w,h)
    if not b then hide("No clear space") return end
    local p=N.panel
    if not p then
        p=U.box(UIParent,nil,nil,w,h)
        p:EnableMouse(false)
        p.fill=U.rect(p,0,0,w,h,{0,0,0})
        p.line=U.rect(p,0,0,w,3,{1,1,1},"BORDER")
        p.title=U.label(p,18,10,w-36,36,"",20)
        p.body=U.label(p,18,48,w-36,h-90,"",size)
        p.link=U.label(p,18,h-38,w-36,28,"",15)
        N.panel=p
    end
    if not N.bounds or N.bounds.x~=b.x or N.bounds.y~=b.y or N.bounds.h~=b.h then
        L.place(p,UIParent,b.x,b.y)
        p:SetHeight(h)
        p.fill:SetHeight(h)
        p.body:SetHeight(h-90)
        L.place(p.link,p,18,h-38)
    end
    if force or kind~=N.kind then
        local s=F.style.forView(F.current)
        local info,key=summary(kind)
        U.paint(p.fill,s.bg)
        U.paint(p.line,s.accent)
        F.art.font(p.title,20,s,true)
        F.art.font(p.body,size,s,false)
        p.title:SetText(F.T(kind))
        p.body:SetText(info)
        p.link:SetText("/fgui "..key)
        p.link:SetTextColor(unpack(s.light))
    end
    N.bounds,N.kind,N.reason=b,kind,nil
    p:Show()
    if C.get(p.body.IsTruncated,p.body)==true then p.body:SetText("More details in /fgui "..(kind=="Map" and "atlas" or kind=="Minimap" and "compass" or "book")) end
end
R.register("Windows",{world=true,
    wanted=function() return F.current.companions~="Off" or F.current.miniGuide end,
    start=function(o)
        N.driver=N.driver or CreateFrame("Frame")
        local elapsed,pulse=0,0
        local function pause()
            N.paused=true
            N.driver:SetScript("OnUpdate",nil)
            hide("Combat or loading")
        end
        local function resume()
            if C.locked() then pause() return end
            N.paused=false
            N.driver:SetScript("OnUpdate",function(_,dt)
                elapsed=elapsed+dt
                if elapsed<.25 then return end
                elapsed=0
                pulse=(pulse+1)%8
                if not F.try("Windows","observe",N.refresh,pulse==0) then R.stop(o,"Failed") end
            end)
            N.refresh(true)
        end
        R.on(o,"PLAYER_REGEN_DISABLED",pause)
        R.on(o,"PLAYER_LEAVING_WORLD",pause)
        R.on(o,"PLAYER_ENTERING_WORLD",resume)
        R.on(o,"PLAYER_REGEN_ENABLED",resume)
        R.on(o,"@settings",function() N.refresh(true) end)
        R.on(o,"@raidBounds",function() if N.bounds then N.refresh(false) end end)
        for _,ev in ipairs({"@journal","PLAYER_EQUIPMENT_CHANGED","MERCHANT_UPDATE","PLAYER_MONEY","BAG_UPDATE","UI_SCALE_CHANGED","DISPLAY_SIZE_CHANGED"}) do
            R.on(o,ev,function()
                if not N.paused and N.kind then R.schedule(o,"window",2,function() N.refresh(true) end) end
            end)
        end
        R.on(o,"BANKFRAME_CLOSED",function() hide("Bank closed") end)
        R.on(o,"MERCHANT_CLOSED",function() hide("Merchant closed") end)
        resume()
    end,
    stop=function() if N.driver then N.driver:SetScript("OnUpdate",nil) end hide("Off") end
})
