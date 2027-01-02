local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local C,D=F.client,F.store
local J={}
F.journal=J
local function integer(n,lo,hi)
    return F.finite(n) and n>=lo and n<=hi and n==math.floor(n)
end
function J.valid(t)
    if type(t)~="table" or getmetatable(t) then return false end
    for k in pairs(t) do
        if k~="favorites" and k~="places" and k~="origins" and k~="steps" and k~="index" and k~="pin" and k~="holdings" then return false end
    end
    if t.favorites~=nil then
        if type(t.favorites)~="table" or getmetatable(t.favorites) then return false end
        local seen,n={},0
        for i,id in pairs(t.favorites) do
            if not integer(i,1,8) or not integer(id,1,2147483647) or seen[id] then return false end
            seen[id]=true n=n+1
        end
        for i=1,n do if not t.favorites[i] then return false end end
    end
    if type(t.steps)~="table" or getmetatable(t.steps) or type(t.holdings)~="table" or getmetatable(t.holdings) or not integer(t.index,1,#t.steps+1) then return false end
    local n=0
    for i,s in pairs(t.steps) do
        if not integer(i,1,50) or not F.clean(s,100) then return false end
        n=n+1
    end
    if n~=#t.steps or not F.travel.valid(t) then return false end
    for i=1,n do if not t.steps[i] then return false end end
    n=0
    for id,entry in pairs(t.holdings) do
        if not integer(id,1,2147483647) or type(entry)~="table" or getmetatable(entry) then return false end
        for k in pairs(entry) do if k~="qty" and k~="at" then return false end end
        if not integer(entry.qty,0,1e10) or not integer(entry.at,1,1e11) then return false end
        n=n+1
        if n>100 then return false end
    end
    if t.pin~=nil then
        local p=t.pin
        if type(p)~="table" or getmetatable(p) or not F.clean(p.label,48) or not integer(p.map,1,1e8)
            or not F.finite(p.x) or not F.finite(p.y) or p.x<0 or p.x>1 or p.y<0 or p.y>1 then return false end
        for k in pairs(p) do if k~="map" and k~="label" and k~="x" and k~="y" then return false end end
    end
    return true
end
function J.get()
    local all=D.root and D.root.journals
    if all~=nil and type(all)~="table" then return end
    local row=all and all[F.character]
    if row==nil then return {index=1,steps={},holdings={}},nil end
    if J.valid(row) then return row,row end
end
function J.step(j)
    if not j then return "Guide unavailable" end
    if #j.steps==0 then return "No guide steps" end
    if j.index>#j.steps then return "Guide finished" end
    return j.index.."/"..#j.steps.."   "..j.steps[j.index]
end
function J.pin(j)
    if not j or not j.pin then return "No saved pin" end
    local p=j.pin
    return string.format("%s  ·  Map %d   %.1f, %.1f",p.label,p.map,p.x*100,p.y*100)
end
-- Cross-character scope is local, explicitly requested and read-only. Stored quantities
-- must never drive a live purchase quantity or be interpreted as transfer success.
function J.history(id)
    local all=D.root and D.root.journals
    local amount,n,oldest=0,0,nil
    if type(all)=="table" then
        for character,row in pairs(all) do
            if character~=F.character and J.valid(row) and row.holdings[id] then
                local entry=row.holdings[id]
                amount,n=amount+entry.qty,n+1
                oldest=math.min(oldest or entry.at,entry.at)
            end
        end
    end
    if n==0 then return "No other character snapshots." end
    local now=C.number(time)
    local age=now and now>=oldest and math.floor((now-oldest)/60).." min" or "unknown"
    return amount.." previously seen on "..n.." other characters · oldest "..age.." · access unverified"
end
function J.change(command,args,origin)
    local row,expected=J.get()
    if not row then return "Journal unavailable. Existing data preserved." end
    local j=F.copy(row)
    local result
    if command=="guide" then
        local label=args:match("^add (.+)$")
        local dest=tonumber(args:match("^go (%d+)$"))
        if args=="" or args=="show" then return J.step(j)
        elseif label and F.clean(label,100) and #j.steps<50 then
            j.steps[#j.steps+1]=label
            j.origins=j.origins or {}
            j.origins[#j.steps]=origin or "Manual"
        elseif args=="next" then j.index=math.min(#j.steps+1,j.index+1)
        elseif args=="back" then j.index=math.max(1,j.index-1)
        elseif dest and dest>=1 and dest<=#j.steps then j.index=dest
        elseif args=="clear confirm" then j.steps,j.index,j.origins={},1,nil
        else return "/fgui guide add <step>  ·  next  ·  back  ·  go <number>  ·  show" end
        result=J.step(j)
    elseif command=="pin" then
        if args=="" then return J.pin(j) end
        if args=="clear confirm" then j.pin=nil
        elseif F.clean(args,48) then
            local map,x,y=C.position()
            if not map then return "Map unknown. Pin unchanged." end
            j.pin={map=map,x=x,y=y,label=args}
        else return "Enter a label of up to 48 bytes." end
        result=J.pin(j)
    else
        local id=tonumber(args)
        if not integer(id,1,2147483647) then return "Enter a numeric item ID." end
        if command=="holdings" then return F.field.holdings(id).."   /   "..J.history(id) end
        if command=="forget" then j.holdings[id]=nil result="Item snapshot removed."
        else
            local qty,at=C.count(id),C.number(time)
            if not qty or not at then return "No observation. Previous count retained." end
            j.holdings[id]={qty=qty,at=at}
            result="Saved personal bag count · "..qty.." of item "..id
        end
    end
    local ok,why=D.putJournal(j,expected)
    if not ok then return why end
    return result
end
