local F=_G.FantasyGlassUI17
if not F then return end
local C=F.client
local I={}
F.index=I
local function access(t,key) return t[key] end
local function field(t,key)
    if type(t)~="table" or C.hidden(t) then return nil end
    local ok,v=pcall(access,t,key)
    if ok and not C.hidden(v) then return v end
    return nil
end
local function id(n) return F.finite(n) and n>0 and n<2147483648 and n==math.floor(n) end
local function titleReader()
    return C.method(C_Item,"GetItemNameByID") or C.method(C_Item,"GetItemInfo") or false
end
local function title(n,reader)
    if reader==nil then reader=titleReader() end
    local s=C.get(reader,n)
    if F.clean(s,256) then return s end
    return F.T("Item").." "..n
end
I.title=title
-- Capture available variant identity only for the active scan. A link is never
-- written to saved variables or used to invoke an item.
local function linkFor(n,bag,slot,reader)
    local link
    if bag~=nil then
        link=C.get(reader,bag,slot)
    else link=C.get(GetInventoryItemLink,"player",slot) end
    if type(link)=="string" and #link<=2048 and tonumber(link:match("item:(%d+)"))==n then return link end
end
-- Resolve methods once per synchronous batch. Never carry them across a yield.
local function readers()
    return {info=C.method(C_Container,"GetContainerItemInfo"),
        link=C.method(C_Container,"GetContainerItemLink"),title=titleReader()}
end
local function item(bag,slot,batch)
    batch=batch or readers()
    local getInfo=batch.info
    local itemID,quantity,texture,rarity
    if type(getInfo)=="function" then
        local t=C.get(getInfo,bag,slot)
        if not t then return nil end
        itemID,quantity=field(t,"itemID"),field(t,"stackCount")
        texture,rarity=field(t,"iconFileID"),field(t,"quality")
    end                                               -- (17.0 in Fantasy Glass UI: Forever has C_Container only)
    if not id(itemID) then itemID=C.number(C.method(C_Container,"GetContainerItemID"),bag,slot) end
    if not id(itemID) then return nil end
    local key=bag.."/"..slot.."/"..itemID
    return {bag=bag,slot=slot,id=itemID,key=key,link=linkFor(itemID,bag,slot,batch.link),label=title(itemID,batch.title),texture=texture,
        amount=id(quantity) and quantity or nil,rarity=F.finite(rarity) and rarity or nil,
        source=F.T("Bag").." "..bag.."  ·  "..F.T("Slot").." "..slot}
end
-- Account storage is read only while the bank is open. A tab descriptor
-- and size must still agree when a row is revisited.
function I.tabSize(tab)
    for _,t in ipairs(F.windows.accountTabs()) do
        if t.id==tab.id and t.tab==tab.tab then
            local n=C.number(C.method(C_Container,"GetContainerNumSlots"),t.id)
            if n and n>=1 and n<=128 and n%1==0 then return n end
        end
    end
end
function I.accountBatch(tab,first)
    if I.tabSize(tab)~=tab.size or not tab.size or first<1 or first>tab.size then return end
    local rows,batch={},readers()
    for k=first,math.min(first+31,tab.size) do
        local r=item(tab.id,k,batch)
        if r then r.account=tab rows[#rows+1]=r end
    end
    return rows,first+31<tab.size and first+32 or nil
end
local function equipped(slot)
    local n=C.number(GetInventoryItemID,"player",slot)
    if not id(n) then return end
    return {slot=slot,id=n,key=slot.."/"..n,link=linkFor(n,nil,slot),label=title(n),
        source=F.T("Slot").." "..slot,texture=C.get(GetInventoryItemTexture,"player",slot)}
end
I.equipped=equipped
local quest=F.questWatch.quest
function I.read(page,cursor,budget)
    local rows={}
    cursor,budget=cursor or 0,budget or 32
    local index,batch=0
    local function scan(fn,a,b)
        index=index+1
        if index<=cursor then return true end
        if index>cursor+budget then return false end
        local row=fn(a,b,batch)
        if row then rows[#rows+1]=row end
        return true
    end
    local limited=false
    if page=="Bags" or page=="Bank" then batch=readers() end
    if page=="Bags" then
        local size=C.method(C_Container,"GetContainerNumSlots")
        if type(size)~="function" then return rows,"Bag lookup unavailable." end
        local bags=C.get(function() return NUM_BAG_SLOTS end)
        bags=F.finite(bags) and math.min(5,bags) or 4
        for bag=0,bags do
            local n=C.number(size,bag)
            if n and n>=0 and n<=100 then
                for slot=1,n do if not scan(item,bag,slot) then return rows,"Scanning",index-1,limited end end
            else limited=true end
        end
    elseif page=="Bank" then
        if not F.windows.bank() then return rows,"Open the personal bank first." end
        local ids=F.windows.bankIDs()
        local size=C.method(C_Container,"GetContainerNumSlots")
        if #ids==0 or type(size)~="function" then return rows,"Bank containers unavailable." end
        local function stored(bag,slot)
            local r=item(bag,slot,batch)
            if r then r.bank=true r.source=F.T("Bank").." "..r.source end
            return r
        end
        for _,bag in ipairs(ids) do
            local n=C.number(size,bag)
            if n and n>0 and n<=128 and n%1==0 then
                for slot=1,n do if not scan(stored,bag,slot) then return rows,"Scanning",index-1,limited end end
            else limited=true end
        end
        return rows,limited and "Partial bank scan" or "Visible personal bank slots only"
    elseif page=="Equipment" then
        if type(GetInventoryItemID)~="function" then return rows,"Equipment lookup unavailable." end
        for i=1,19 do scan(equipped,i) end
    else
        local n=C.number(C.method(C_QuestLog,"GetNumQuestLogEntries"))
        if not n or n<0 or not C.method(C_QuestLog,"GetInfo") then return rows,"Quest log unavailable." end
        limited=n>400
        for i=1,math.min(400,n) do if not scan(quest,i) then return rows,"Scanning",index-1,limited end end
    end
    return rows,limited and "Partial scan" or "Visible entries only"
end
function I.recheck(row,strictLink)
    local current
    if row.account then
        local size=I.tabSize(row.account)
        if not size or row.account.size~=size or row.bag~=row.account.id or row.slot>size then return end
        current=item(row.bag,row.slot)
        if current and current.link~=row.link then return end
        if current then current.account=row.account end
    elseif row.bank then
        if not F.windows.bank() then return end
        local exposed=false
        for _,id in ipairs(F.windows.bankIDs()) do if id==row.bag then exposed=true end end
        if not exposed then return end
        current=item(row.bag,row.slot)
        if current then current.bank=true current.source=F.T("Bank").." "..current.source end
    elseif row.quest then current=quest(row.slot)
    elseif row.bag~=nil then current=item(row.bag,row.slot)
    else current=equipped(row.slot) end
    if current and current.key==row.key and current.amount==row.amount then
        if row.link and (current.link or strictLink) and row.link~=current.link then return end
        return current
    end
end
I.objectives=F.questWatch.objectives
function I.details(row)
    if row.quest then
        local t=C.get(C.method(C_QuestLog,"GetQuestObjectives"),row.id)
        local lines={row.source.."   /   ID "..row.id}
        for i=1,8 do
            local o=field(t,i)
            if not o then break end
            local text=field(o,"text")
            if F.clean(text,240) then lines[#lines+1]=(field(o,"finished")==true and "|TInterface\\RaidFrame\\ReadyCheck-Ready:0|t " or "· ")..text end
        end
        if #lines==1 then lines[2]="No visible objectives." end
        return table.concat(lines,"\n")
    end
    local details={row.source.."   /   ID "..row.id}
    if row.bag~=nil then
        local grade=({[0]="Poor","Common","Uncommon","Rare","Epic","Legendary","Artifact","Heirloom"})[row.rarity]
        details[#details+1]="Stack "..(row.amount or "?").."   ·   "..(grade or "Quality unknown")
    else details[#details+1]=F.inspect.equipment(tostring(row.slot)) end
    details[#details+1]=F.field.holdings(row.id)
    details[#details+1]=F.journal.history(row.id)
    return table.concat(details,"\n")
end
-- Read the slot link once for the detailed level. Do not use a base item
-- template for differently upgraded copies or retain a link in the journal.
function I.level(r)
    local link=r.link
    if not link then return end
    local n=C.number(C.method(C_Item,"GetDetailedItemLevelInfo"),link)
    if n and n>0 and n<100000 then return n end
end
function I.compare(a,b)
    local x,y=I.recheck(a),I.recheck(b)
    if not x or not y or x.key==y.key and x.bag==y.bag then return end
    local l,r=I.level(x),I.level(y)
    local delta=l and r and string.format("Selected level difference   %+.1f",r-l) or "Level difference unavailable"
    return "Reference  ·  "..x.label.."   /   "..(l or "?").."\nSelected  ·  "..y.label.."   /   "..(r or "?").."\n"..delta.."\nReview slot and effects in game."
end
-- Both inventory reports advance the same bounded cursor and retain the
-- original slot evidence only for the lifetime of the active view.
function I.stockBatch(B)
    local rows,why,cursor,limited=I.read(B.source,B.cursor,32)
    for _,r in ipairs(rows) do
        local item=B.index[r.id] or {id=r.id,label=r.label,qty=0,stacks={}}
        item.stacks[#item.stacks+1]=r
        if r.amount then item.qty=item.qty+r.amount else item.unknown=true end
        B.index[r.id]=item
    end
    if limited then B.partial=true end
    if cursor then B.cursor=cursor
    elseif B.source=="Bags" and B.bank then
        if why~="Visible entries only" then B.partial=true end
        B.source,B.cursor="Bank",0
    else
        B.source,B.cursor=nil,nil
        return B.partial and "Partial scan" or why
    end
end
