local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local L,S,D=F.layout,F.settings,F.store
-- Geometry only. Never copy feature enablement, context rules or personal limits.
local keys={"layout","anchor","edge","offsetX","offsetY","snap","fieldDock","raidDock","raidColumns","frameWidth","frameHeight","pairGap",
    "leadX","leadY","targetX","targetY","barColumns","barSize","barGap","barAlign","barDock","pairMode",
    "reserveTop","reserveBottom","flexDock"}
-- (17.0 in Fantasy Glass UI: one Move, finished) FG17L5 adds where each piece stands (Move's piece offsets). A new code
-- always holds them; an older code never did, so importing one leaves the pieces where they are.
local L4=#keys
for _,k in ipairs({"partyDX","partyDY","linkDX","linkDY","castDX","castDY","barDX","barDY","raidDX","raidDY",
    "opponentDX","opponentDY","keystoneDX","keystoneDY"}) do keys[#keys+1]=k end
-- (17.0 in Fantasy Glass UI: battle res and Bloodlust) FG17L6 adds that panel's place; an FG17L5 code leaves it where it is.
local L5=#keys
for _,k in ipairs({"groupCdDX","groupCdDY"}) do keys[#keys+1]=k end
local function decode(code)
    if not F.clean(code,400) then return end
    local parts={}
    for s in (code..";"):gmatch("(.-);") do parts[#parts+1]=s end
    local n=parts[1]=="FG17L1" and 9 or parts[1]=="FG17L2" and 12 or parts[1]=="FG17L3" and 22 or parts[1]=="FG17L4" and L4
        or parts[1]=="FG17L5" and L5 or parts[1]=="FG17L6" and #keys
    if not n or #parts~=n+1 then return end
    local values={}
    for i,key in ipairs(keys) do
        local default=S.fields[key].default
        local value=default
        if i>L4 and i>n then value=nil     -- (an older code: this piece keeps its place)
        elseif i<=n then
            value=parts[i+1]
            if type(default)=="number" then
                if not value:match("^%-?%d+$") then return end
                value=tonumber(value)
            elseif type(default)=="boolean" then
                if value~="true" and value~="false" then return end
                value=value=="true"
            end
            if not S.valid(key,value) then return end
        end
        values[key]=value
    end
    return values
end
function L.export(v)
    local parts={"FG17L6"}
    for _,key in ipairs(keys) do
        local value=v[key]
        if value==nil then value=S.fields[key].default end
        parts[#parts+1]=tostring(value)
    end
    return table.concat(parts,";")
end
function L.load(d,code)
    local values=decode(code)
    if not values then return nil,"Invalid layout." end
    for k,v in pairs(values) do S.edit(d,k,v) end
    return true
end
function L.entries(source)
    local t=(source or D.root).layouts
    if t==nil then return {},{} end
    if type(t)~="table" or getmetatable(t) then return end
    local names={}
    for k,code in pairs(t) do
        if not F.clean(k,40) or #names>=40 or not decode(code) then return end
        names[#names+1]=k
    end
    table.sort(names)
    return t,names
end
function L.library(args)
    local t,names=L.entries()
    if not t then return "Unreadable layout library preserved." end
    if args=="list" then return #names>0 and table.concat(names," / ") or "No saved layouts." end
    if args=="export" then return L.export(F.saved) end
    local op,name=args:match("^(%a+) (.+)$")
    if op=="load" or op=="import" then
        local draft=S.begin()
        local ok,why=L.load(draft,op=="load" and t[name] or (op=="import" and name))
        if not ok then return why end
        return F.providers.open("Review",draft)
    end
    if (op~="save" and op~="replace") or not F.clean(name,40) then return "Use layouts save, replace, list, load, export or import." end
    if op=="save" and t[name] then return "In use. Choose replace to update." end
    if op=="replace" and not t[name] then return "Unknown layout." end
    if not t[name] and #names>=40 then return "Library full." end
    local copy=F.copy(t)
    copy[name]=L.export(F.saved)
    local ok,why=D.putLibrary("layouts",copy,D.root.layouts)
    if not ok then return why end
    return "Saved applied geometry · "..name
end
