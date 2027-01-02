local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local S,D=F.settings,F.store
local B={}
F.framePresets=B
-- Format order is fixed. Do not grant permissions or carry character settings in a style.
local keys={
    units={"portraitStyle","portraits","finish","growth","displayHP","barHeight","forecast","shields",
        "frameWidth","frameHeight","pairGap","auraView","resources","linkedCasts","portraitSize","portraitShape","portraitCrop","targetCrop","portraitSpace"},
    groups={"partyOrder","partyFaces","partySelf","partyPets","groupDetail","groupSize","roles","low",
        "debuff","raidOrder","raidCues","raidColumns","groupSignal","alertMode","alertRange","bandMetric"}}
local formats={units="FG17U2",groups="FG17G2"}
-- U2 retains the 160-byte copy limit. The ten positions and choices in
-- this suffix are part of the wire format, independent of UI order.
local extras={
    {"healthSurface","Family","Faceted","Banded","Solid"},
    {"healthCue","Off","Mark","Mark and colour"},{"healthEdge",false,true},
    {"healthTicks","Off","Quarters","Low","Both"},{"low",0,30,45,60},
    {"pointShape","Segments","Gems","Continuous"},{"pointText","Full","Numbers","Name"},
    {"pointReverse",false,true},{"pointGap",2,4,6,8},{"pointCue","Off","Full","One short","Empty"}
}
-- An explicit alphabet keeps 10 distinct from 1 and 0 within one cell.
-- The new suffix is appended only for U3, leaving U1/U2 imports partial.
local more={
    {"portraitTrim","Standard","Family","Bare"},{"portraitTone","Normal","Soft","Bright"},
    {"castSurface","Solid","Family","Segmented"},{"castWeight","Fine","Regular","Bold"},
    {"castEdge",false,true},{"pointRule","At least","At most","Exact"}
}
for _,name in ipairs({"Combo","Holy","Arcane","Chi","Essence","Shards"}) do
    more[#more+1]={"goal"..name,0,1,2,3,4,5,6,7,8,9,10}
end
local expanded={}
for _,row in ipairs(extras) do expanded[#expanded+1]=row end
for _,row in ipairs(more) do expanded[#expanded+1]=row end
local complete={}
for i,row in ipairs(expanded) do complete[i]=row end
complete[#complete+1]={"forecastText","Off","Projected","Remaining"}
local function advanced(v)
    for _,row in ipairs(more) do if v[row[1]]~=row[2] then return true end end
end
function B.encode(scope,v,full)
    if not keys[scope] or type(v)~="table" then return end
    local parts={formats[scope]}
    local count=#keys[scope]
    if scope=="groups" then
        if full or v.raidEdge then parts[1]="FG17G6"
        elseif v.roleArt and v.roleArt~="Text" then parts[1]="FG17G5"
        elseif v.bandMetric~="Off" then parts[1]="FG17G4"
        elseif v.alertMode=="Off" and not v.alertRange then count=13
        else count,parts[1]=15,"FG17G3" end
    end
    for i=1,count do
        local key=keys[scope][i]
        if not S.valid(key,v[key]) then return end
        parts[#parts+1]=tostring(v[key])
    end
    if parts[1]=="FG17G5" or parts[1]=="FG17G6" then
        if not S.valid("roleArt",v.roleArt) then return end
        parts[#parts+1]=v.roleArt
        if parts[1]=="FG17G6" then
            if not S.valid("raidEdge",v.raidEdge) then return end
            parts[#parts+1]=v.raidEdge and "1" or "0"
        end
    end
    if scope=="units" then
        local bits={}
        if full or v.forecastText and v.forecastText~="Off" then parts[1]="FG17U4"
        elseif advanced(v) then parts[1]="FG17U3" end
        for i,choices in ipairs(parts[1]=="FG17U4" and complete or parts[1]=="FG17U3" and expanded or extras) do
            for j=2,#choices do if v[choices[1]]==choices[j] then bits[i]=j==12 and "A" or tostring(j-2) break end end
            if not bits[i] then return end
        end
        parts[#parts+1]=table.concat(bits)
    end
    local code=table.concat(parts,";")
    if #code<=160 then return code end
end
function B.decode(text)
    if not F.clean(text,160) then return end
    local t={}
    for part in (text..";"):gmatch("(.-);") do t[#t+1]=part end
    -- G6 extends G5 by one binary flag. Earlier presets never alter it.
    local edge
    if t[1]=="FG17G6" then
        local flag=table.remove(t)
        if flag~="0" and flag~="1" then return end
        edge=flag=="1"
        t[1]="FG17G5"
    end
    local scope=(t[1]=="FG17U4" or t[1]=="FG17U3" or t[1]==formats.units or t[1]=="FG17U1") and "units" or (t[1]=="FG17G5" or t[1]=="FG17G1" or t[1]==formats.groups or t[1]=="FG17G3" or t[1]=="FG17G4") and "groups"
    if not scope then return end
    local count=t[1]=="FG17G1" and 12 or t[1]==formats.groups and 13 or t[1]=="FG17G3" and 15 or #keys[scope]
    local extra=t[1]==formats.units or t[1]=="FG17U3" or t[1]=="FG17U4"
    if #t~=count+((extra or t[1]=="FG17G5") and 2 or 1) then return end
    local result={raidEdge=edge}
    if t[1]=="FG17G5" then
        if not S.valid("roleArt",t[#t]) then return end
        result.roleArt=t[#t]
    end
    if scope=="groups" and count<16 then result.bandMetric="Off" end
    if scope=="groups" and count<15 then result.alertMode,result.alertRange="Off",false end
    if extra then
        local bits=t[#t]
        local spec=t[1]=="FG17U4" and complete or t[1]=="FG17U3" and expanded or extras
        if #bits~=#spec or bits:find("[^0-9A]") then return end
        for i,choices in ipairs(spec) do
            local v=choices[bits:byte(i)==65 and 12 or bits:byte(i)-48+2]
            if v==nil or not S.valid(choices[1],v) then return end
            result[choices[1]]=v
        end
    end
    for i=1,count do
        local k=keys[scope][i]
        local v=t[i+1]
        local kind=type(S.fields[k].default)
        if kind=="boolean" then
            if v~="true" and v~="false" then return end
            v=v=="true"
        elseif kind=="number" then
            if not v:match("^%d+$") then return end
            v=tonumber(v)
        end
        if not S.valid(k,v) then return end
        result[k]=v
    end
    return result,scope
end
function B.review(code)
    local fields=B.decode(code)
    if not fields then return "Invalid unit or group preset." end
    local d=S.begin()
    for key,value in pairs(fields) do S.edit(d,key,value) end
    return F.providers.open("Review",d)
end
-- Validate before copying either account library from the previous generation.
function B.validateEntries(db,kind)
    if type(db)~="table" or getmetatable(db) then return false end
    local total=0
    for k,v in pairs(db) do
        total=total+1
        if kind=="unitPresets" then
            local _,group=B.decode(v)
            if total>80 or not group or not F.clean(k,48) or k:sub(1,#group+1)~=group.."/"
                or not F.clean(k:sub(#group+2),40) then return false end
        else
            if total>24 or not F.clean(k,40) or type(v)~="table" or getmetatable(v) then return false end
            local n,last=0,0
            for i,id in pairs(v) do
                if not F.finite(i) or i%1~=0 or i<1 or i>24 or not B.case(id) then return false end
                n,last=n+1,math.max(last,i)
            end
            if n==0 or n~=last or n~=#v then return false end
        end
    end
    return true
end
function B.command(scope,args)
    if args=="" then return F.providers.open("Frames",nil,scope=="groups" and "Party" or "Frames") end
    local db=D.root.unitPresets
    if db~=nil and not B.validateEntries(db,"unitPresets") then return "Presets unavailable. Existing copies preserved." end
    local names,all={},0
    for k in pairs(db or {}) do
        all=all+1
        if k:sub(1,#scope+1)==scope.."/" then names[#names+1]=k:sub(#scope+2) end
    end
    if args=="list" then
        table.sort(names)
        for i,name in ipairs(names) do F.say(i.."  /  "..name) end
        return #names.." saved presets · "..scope
    end
    local op,name=args:match("^(%a+) (.+)$")
    if not F.clean(name,40) then return "Use save, load or replace and a name of up to 40 bytes." end
    local key=scope.."/"..name
    local previous=db and db[key]
    if op=="load" then
        if previous then return B.review(previous) end
        return "Preset not found."
    end
    if op~="save" and op~="replace" then return "Use save, load, list or replace." end
    if previous and op~="replace" then return "Name in use. Use replace for an existing copy." end
    if not previous and (#names>=40 or all>=80) then return "Preset library full." end
    local nextEntries=F.copy(db or {})
    nextEntries[key]=B.encode(scope,F.saved)
    if not nextEntries[key] then return "Unsupported preset values." end
    local ok,why=D.putLibrary("unitPresets",nextEntries,db)
    if not ok then return why end
    return "Saved applied "..scope.." · "..name
end
-- A rehearsal set contains only ordered references to built-in, fictional cases.
-- The draft, the real roster and the trial observations are deliberately absent.
local count={Frames=4,Portrait=4,Party=4,Raid=4,Linked=5}
function B.case(id)
    if type(id)~="string" then return end
    local tab,index=id:match("^(%a+)/([1-9])$")
    if tab and count[tab] and tonumber(index)<=count[tab] then return tab,tonumber(index) end
end
function B.scenes(args)
    local db=D.root.scenarios
    if db~=nil and not B.validateEntries(db,"scenarios") then return "Scenario sets unavailable. Unreadable sequence." end
    local names={}
    for name in pairs(db or {}) do names[#names+1]=name end
    if args=="list" or args=="" then
        table.sort(names)
        for _,name in ipairs(names) do F.say(name.."   /   "..#db[name].." scenes") end
        return #names.." sets. In Unit Frame Designer use /fgui scenes add NAME."
    end
    local op,name=args:match("^(%a+) (.+)$")
    if not F.clean(name,40) then return "Use scenes add, load or replace with a short name." end
    local prior=db and db[name]
    if op=="load" then
        if not prior then return "Unknown scenario set." end
        return F.providers.open("Frames",nil,{name=name,items=F.copy(prior)})
    end
    if op~="add" and op~="replace" then return "Use scenes add, load or replace." end
    local designer=F.frameDesigner
    if not designer or not F.workspace or F.workspace.active~=designer or not designer.tab then
        return "Open /fgui units and select a sample first."
    end
    if not prior and #names==24 then return "Scenario library full." end
    local nextDB=F.copy(db or {})
    local set=op=="add" and nextDB[name] or {}
    if #set>=24 then return "This set already has 24 scenes." end
    set[#set+1]=designer.tab.."/"..designer.index
    nextDB[name]=set
    local ok,why=D.putLibrary("scenarios",nextDB,db)
    if not ok then return why end
    return name.."   /   "..#set.." scenes saved. Settings unchanged."
end
