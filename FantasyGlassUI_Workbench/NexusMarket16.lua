-- Market and inventory services. No new timers or writes at load.
local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
local R,H,S,B=ns.nextRuntime,ns.roadmap,ns.fantasy15,ns.nexusStorage
local plain,number,array=B.plain,B.number,B.array
function ns.nexusInstallMarket(N)
function N.priceQuality(samples) if not array(samples,128) or #samples<2 then return nil,'need two or more prices' end; local sum=0; for _,p in ipairs(samples) do if not number(p,1,1e12) then return nil,'invalid price' end; sum=sum+p end; local mean=sum/#samples; local v=0; for _,p in ipairs(samples) do v=v+(p-mean)^2 end; return {mean=mean,volatility=math.sqrt(v/#samples)/mean,samples=#samples} end
local function validDay(v)
    if not H.id(v) or v<10000101 or v>99991231 then return false end
    local y,m,d=math.floor(v/10000),math.floor(v/100)%100,v%100
    local leap=y%4==0 and (y%100~=0 or y%400==0)
    return m>=1 and m<=12 and d>=1 and d<=(m==2 and (leap and 29 or 28) or ((m==4 or m==6 or m==9 or m==11) and 30 or 31))
end
local function validAge(age)
    age=number(age,0,3650);if age and age%1==0 then return age end
end
function N.houseMarket(item,summaryOnly)
    if not H.id(item) or R.inCombat() then return nil,'invalid item or combat' end
    local house=R.ask(ns.PriceHouseKey); if not (R.string(house) and #house<=128 and house:match('^[^|%c]+|%a+$')) then return nil,'house unavailable' end
    local record=R.ask(ns.PriceHouse,false);local items=plain(record) and R.field(record,'items');local entry=plain(items) and R.field(items,item);local today=R.ask(ns.Today)
    if not plain(entry) or not validDay(today) or not validDay(R.field(entry,'day')) or entry.day>today or not number(R.field(entry,'price'),1,1e12)  then return nil,'no valid local price' end
    local hist=rawget(entry,'hist');if not R.readable(hist) or (hist~=nil and not plain(hist)) then return nil,'malformed history' end
    local rows=not summaryOnly and {} or nil;local count=0
    for day,price in pairs(hist or {}) do
        count=count+1;if count>512 then return nil,'history limit' end
        if not validDay(day) or day>entry.day or not number(price,1,1e12)  then return nil,'malformed history' end
        if rows then rows[#rows+1]={day=day,price=price} end
    end
    if summaryOnly then return {house=house,latest=entry.price,day=entry.day,age=validAge(R.ask(ns.DaysBetween,entry.day,today))} end
    table.sort(rows,function(a,b)return a.day<b.day end)
    if #rows>128 then local kept={};for i=#rows-127,#rows do kept[#kept+1]=rows[i] end;rows=kept end
    local prices={};for _,r in ipairs(rows) do prices[#prices+1]=r.price end
    local quality=N.priceQuality(prices);local age=R.ask(ns.DaysBetween,entry.day,today)
    local confidence=quality and validAge(age) and S.market.risk(quality.samples,age,quality.volatility)
    return {house=house,latest=entry.price,day=entry.day,age=validAge(age),history=rows,quality=quality,confidence=confidence and confidence.confidence}
end

-- Bank use is explicitly requested; only recorded personal-bank inventory is considered.
function N.inventorySupply(item,qty,maxAge,bankAge)
    if R.inCombat() then return nil,'outside combat only' end
    if maxAge~=nil and (not number(maxAge,0,30) or maxAge%1~=0) then return nil,'invalid price age' end
    if bankAge~=nil and (not number(bankAge,0,30) or bankAge%1~=0) then return nil,'invalid bank age' end
    local bank,bankError
    if bankAge~=nil then bank,bankError=ns.nexusPlanning.bankSnapshot(bankAge) end
    local getter=R.field(C_Item,'GetItemCount');local counts={}
    local function carried(k)
        if counts[k]==nil then
            local v=R.ask(getter,k,false,false,false);v=number(v,0,2147483647)
            counts[k]=(v and v%1==0) and v or false
        end
        if counts[k]~=false then return counts[k] end
    end
    local function available(k)
        local c=carried(k);if c==nil then return nil end
        return c+(bank and (bank.counts[k] or 0) or 0)
    end
    local v,e=N.savedSupply(item,qty,available);if not v then return nil,e end
    local missing=v.unknownIntermediate;local complete=missing==0;local cost=0;local withdrawals={};local uncertainBank=0
    local function allocate(m,required)
        local c=carried(m.item);if c==nil then return nil end
        m.bagCount=c
        local need=math.max(0,required-c)
        if bank then
            m.bankCount=bank.counts[m.item] or 0;m.withdraw=math.min(need,m.bankCount)
            if m.withdraw>0 then withdrawals[#withdrawals+1]={item=m.item,qty=m.withdraw} end
            need=need-m.withdraw
        elseif bankAge~=nil and need>0 then uncertainBank=uncertainBank+1 end
        return need
    end
    for _,m in ipairs(v.intermediate) do allocate(m,m.required) end
    for _,m in ipairs(v.materials) do
        local count=carried(m.item);if count~=nil then
            m.carried=count;m.shortfall=allocate(m,m.qty)
            if m.shortfall>0 then
                local unit=m.unitCost;m.purchaseSource=unit~=nil and 'manual' or nil
                if maxAge~=nil then
                    local cached=N.houseMarket(m.item,true)
                    unit=cached and number(cached.age,0,maxAge) and number(cached.latest,1,1e12) or nil
                    m.purchaseSource=unit and 'cached auction' or nil
                end
                -- Keep exact copper arithmetic within the safe integer range for Lua doubles.
                if unit and unit<=(1e15-cost)/m.shortfall then m.purchaseUnitCost=unit;cost=cost+m.shortfall*unit else complete=false;m.purchaseSource=nil end
            end
        else missing=missing+1;complete=false end
    end
    table.sort(withdrawals,function(a,b)return a.item<b.item end)
    v.knownPurchaseCost=cost;v.unknownCounts=missing;v.purchaseComplete=complete and uncertainBank==0
    v.withdrawals=withdrawals;v.bankAge=bank and bank.age;v.bankError=bankError;v.unknownBank=uncertainBank
    return v
end

function N.purchaseEstimate(item,qty,maxAge)
    if R.inCombat() or not H.id(item) or not H.id(qty) or qty>10000000 or not number(maxAge,0,30) or maxAge%1~=0 then return nil,'invalid estimate or combat' end
    local count=R.ask(R.field(C_Item,'GetItemCount'),item,false,false,false)
    if not number(count,0,2147483647) or count%1~=0 then return nil,'carried quantity unavailable' end
    local missing=math.max(0,qty-count);local result={item=item,carried=count,shortfall=missing}
    if missing==0 then result.cost=0;return result end
    local v=N.houseMarket(item,true)
    if v and number(v.age,0,maxAge) and number(v.latest,1,1e12) and v.latest<=1e15/missing then result.unitCost=v.latest;result.age=v.age;result.cost=missing*v.latest end
    return result
end

end
