local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local P,C=F.providers,F.client
local I={keys={"Core","Options","Locales","Planner","Gold","Analytics","Workbench"}}
F.installation=I

-- Metadata is evidence of a build, not proof that the package will load.
local function inspect(key,i,shallow)
    local name=P.addonName(key)                                     -- (17.0: its own add-ons' names)
    local metadata=C.method(C_AddOns,"GetAddOnMetadata")
    local v=C.get(metadata,name,"Version")
    if not F.clean(v,40) or not v:match("^[%w.%-]+$") then v=nil end
    local state=not v and "Missing or unverified" or v~=F.version and "Version mismatch"
        or (i==1 or P.providers[key]) and "Loaded" or P.failures[key] and "Load failed" or "On demand"
    local row={key=key,version=v,state=state,required=i<=3,canLoad=state=="On demand" or state=="Load failed"}
    if not shallow and i>3 and state=="Loaded" then row.generation,row.origin=P.origin(key) end
    return row
end
-- Fixed positions follow I.keys. Do not read specialist data or load add-ons.
local symbols={Loaded="L",["On demand"]="D",["Load failed"]="!",["Version mismatch"]="X"}
function I.coverage()
    local status,first={}
    for i,key in ipairs(I.keys) do
        local state=inspect(key,i,true).state
        local expected=i<=3 or P.providers[key]~=nil or P.failures[key]
        local mark=symbols[state] or (expected and "?" or "-")
        if not first and (mark=="X" or mark=="!" or mark=="?") then first=key end
        status[i]=mark
    end
    return table.concat(status),first
end
function I.snapshot()
    local rows={}
    for i,key in ipairs(I.keys) do rows[i]=inspect(key,i) end
    return rows
end
function I.report(rows)
    local parts={"FGUI "..F.version}
    for _,r in ipairs(rows or I.snapshot()) do
        parts[#parts+1]=F.T(r.key).." "..F.T(r.state)..(r.state=="Version mismatch" and " "..r.version or "")..
            (r.origin and " ("..F.T(r.origin)..(r.generation and " A"..r.generation or "")..")" or "")
    end
    return table.concat(parts," / ")
end
function I.open(args)
    local boundary=C.boundary
    local rows=I.snapshot()
    if args=="report" or F.safe or C.locked(boundary) or rows[2].state=="Version mismatch" or not rows[2].version then
        return I.report(rows)
    end
    local msg=P.open("Installation")
    if msg then return msg.." "..I.report() end
end
function I.load(index,draft)
    local boundary=C.boundary
    if F.safe or C.locked() or not F.writable or F.character~=C.character()
        or not draft or draft.character~=F.character or draft.revision~=F.revision then
        return false,"Unavailable in recovery."
    end
    local row=I.snapshot()[index]
    if not row or not row.canLoad then return false,"Check the package version." end
    if F.safe or C.locked(boundary) or draft.revision~=F.revision then return false,F.T("Restricted. Try again out of combat.") end
    local provider,msg=P.require(row.key)
    if C.locked(boundary) then return false,F.T("Restricted. Try again out of combat.") end
    return provider~=nil,msg
end
