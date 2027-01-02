local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local J,C,D=F.journal,F.client,F.store
local T={}
F.travel=T
local origins={Manual=true,Quest=true,Planner=true,Workbench=true,Import=true,Place=true,Earlier=true}
function T.valid(j)
    if j.origins~=nil then
        if type(j.origins)~="table" or getmetatable(j.origins) then return false end
        for i,source in pairs(j.origins) do
            if not F.finite(i) or i%1~=0 or not j.steps[i] or not origins[source] then return false end
        end
    end
    if j.places~=nil then
        if type(j.places)~="table" or getmetatable(j.places) then return false end
        local count,last=0,0
        for i,p in pairs(j.places) do
            if not F.finite(i) or i<1 or i>40 or i%1~=0 or type(p)~="table" or getmetatable(p) then return false end
            for k in pairs(p) do
                if k~="map" and k~="x" and k~="y" and k~="label" and k~="source" and k~="questID" then return false end
            end
            if p.source=="Quest" then
                if not F.finite(p.questID) or p.questID%1~=0 or p.questID<1 or p.questID>2147483647 then return false end
            elseif p.questID~=nil then return false end
            if not F.clean(p.label,48) or not F.finite(p.map) or p.map<1 or p.map>1e8 or p.map%1~=0
                or not F.finite(p.x) or not F.finite(p.y) or p.x<0 or p.x>1 or p.y<0 or p.y>1
                or not (p.source=="Typed" or p.source=="Here" or p.source=="Pin" or p.source=="Planner" or p.source=="Quest") then return false end
            count,last=count+1,math.max(last,i)
        end
        if count~=last then return false end
    end
    return true
end
function T.area(map)
    local info=C.get(C.method(C_Map,"GetMapInfo"),map)
    local name=info and C.get(function() return info.name end)
    if F.clean(name,96) then return name.."   /   "..map end
    return "Map "..map
end
function T.coordinates(p)
    return string.format("Map %d   %.2f, %.2f",p.map,100*p.x,100*p.y)
end
function T.new()
    local row,ref=J.get()
    if not row then return end
    local j=F.copy(row)
    j.places,j.origins=j.places or {},j.origins or {}
    for i=1,#j.steps do j.origins[i]=j.origins[i] or "Earlier" end
    return {j=j,ref=ref,character=F.character,undo={},dirty=false}
end
function T.current(d)
    local row,ref=J.get()
    return row and d and d.ref==ref and d.character==F.character and C.character()==d.character and not F.safe
end
function T.commit(d)
    if C.locked() or not T.current(d) then return nil,"Journal changed. Reopen to check the latest version." end
    if not d.dirty then return nil,"No edits to save." end
    local ok,why=D.putJournal(F.copy(d.j),d.ref)
    if not ok then return nil,why end
    return true,"Journal saved for this character."
end
-- A length-prefixed sequence is inert. The only exported fields are the step texts.
function T.export(j)
    if #j.steps==0 then return end
    local codes={"FG17J1!"}
    for _,label in ipairs(j.steps) do codes[#codes+1]=#label..":"..label end
    return table.concat(codes)
end
function T.parse(code)
    if not F.clean(code,5210) or code:sub(1,7)~="FG17J1!" then return end
    local out,pos={},8
    while pos<=#code do
        local header=code:sub(pos,pos+3):match("^([1-9]%d?%d?):")
        if not header or #out>=50 then return end
        pos=pos+#header+1
        local n=tonumber(header)
        local label=code:sub(pos,pos+n-1)
        if #label~=n or not F.clean(label,100) then return end
        out[#out+1]=label
        pos=pos+n
    end
    if #out>0 then return out end
end
local function change(j,tab,index,op,input)
    local guide=tab=="Guide"
    local list=guide and j.steps or j.places
    local entry=list[index]
    if op=="import" and guide then
        local steps=T.parse(input)
        if not steps or #steps+#list>50 then return nil,"Invalid guide code or insufficient space." end
        local first=#list+1
        for _,s in ipairs(steps) do list[#list+1]=s j.origins[#list]="Import" end
        return first,"Imported "..#steps.." proposed steps. Read each page before saving."
    end
    if op=="add" and guide then
        if #list>=50 or not F.clean(input,100) then return nil,"Enter one step of up to 100 bytes. Limit 50." end
        list[#list+1]=input
        j.origins[#list]="Manual"
        return #list
    end
    if not guide and (op=="here" or op=="typed" or op=="pin" or op=="route") then
        if #list>=40 then return nil,"The 40-place library is full." end
        local map,x,y,label,source
        if op=="typed" then
            local m,a,b,s=input:match("^(%d+) +(%d+%.?%d*) +(%d+%.?%d*) +(.+)$")
            if not m then return nil,"Use map ID, X, Y and label. Example 84 12.5 50 East Gate" end
            map,x,y,label,source=tonumber(m),tonumber(a)/100,tonumber(b)/100,s,"Typed"
        elseif op=="here" then
            map,x,y=C.position()
            label,source=input,"Here"
        else
            local point=op=="route" and input or j.pin
            if not point then return nil,"No saved destination." end
            map,x,y,label=point.map,point.x,point.y,point.name or point.label
            source=op=="route" and "Planner" or "Pin"
        end
        if not map or not F.clean(label,48) then return nil,"Check the location and label (up to 48 bytes)." end
        list[#list+1]={map=map,x=x,y=y,label=label,source=source}
        return #list
    end
    if not entry then return nil,"Choose an entry first." end
    if op=="finish" and guide then j.index=#list+1 return index,"End of guide selected. Quest progress is unchanged." end
    if op=="rename" then
        if not F.clean(input,guide and 100 or 48) then return nil,"Empty or invalid label." end
        if guide then list[index],j.origins[index]=input,"Manual" else entry.label=input end
    elseif op=="follow" then
        if guide then j.index=index
        else j.pin={label=entry.label,map=entry.map,x=entry.x,y=entry.y} end
    elseif op=="up" or op=="down" then
        local nextIndex=index+(op=="up" and -1 or 1)
        if not list[nextIndex] then return nil,"Already at the edge." end
        list[index],list[nextIndex]=list[nextIndex],list[index]
        if guide then
            j.origins[index],j.origins[nextIndex]=j.origins[nextIndex],j.origins[index]
            if j.index==index then j.index=nextIndex elseif j.index==nextIndex then j.index=index end
        end
        index=nextIndex
    elseif op=="remove" then
        table.remove(list,index)
        if guide then
            table.remove(j.origins,index)
            if j.index>index then j.index=j.index-1 end
        end
        index=math.max(1,math.min(index,#list))
    elseif op=="step" and not guide then
        if #j.steps>=50 then return nil,"Guide full." end
        j.steps[#j.steps+1]=entry.label.."  /  "..T.coordinates(entry)
        j.origins[#j.steps]="Place"
    else return nil,"Unknown change." end
    return index
end
function T.edit(d,tab,index,op,input)
    if C.locked() or not d then return nil,"Review outside combat." end
    if op=="undo" then
        local previous=table.remove(d.undo)
        if not previous then return nil,"No earlier edit." end
        d.j,d.dirty=previous,#d.undo>0 or d.trimmed==true
        return index
    end
    local copy=F.copy(d.j)
    local selected,msg=change(copy,tab,index,op,input)
    if not selected then return nil,msg end
    if not J.valid(copy) then return nil,"Check the map ID, coordinate range 0–100 and text limits." end
    if #d.undo>=12 then table.remove(d.undo,1) d.trimmed=true end
    d.undo[#d.undo+1]=d.j
    d.j,d.dirty=copy,true
    return selected,msg
end
function T.group()
    if C.get(IsInRaid)==true then return "Raid" end
    if C.get(IsInGroup)==true and C.get(IsInRaid)==false then return "Party" end
    return "Local"
end
