local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local S=F.settings
-- (17.0 in Fantasy Glass UI: share your setup) The whole 17.0 profile as one code: FG17P1;key=value;...;~count.
-- Only the settings that differ from their defaults are written; a key the code leaves out is the default. The player's
-- own links (role profiles, which name their own library) stay theirs and are neither written nor read.
-- A code is text, read field by field: every key must be one of 17.0's settings, every value one it accepts (S.valid:
-- its choices or its range), nothing is repeated and nothing is run. A pasted code goes through a preview and Review;
-- only the player applies it (Design exchange, FantasyGlassUI_Options/Remastered/Exchange.lua).
S.SHARE_CAP=8192
local HEADER="FG17P1"
local function personal(def) return def.link or def.id=="profileByRole" or def.personal end   -- (17.0 in Fantasy Glass UI: profiles by content) def.personal
S.shareLocal=personal
local function escape(v)
    return (tostring(v):gsub("[^%w ._,%-]",function(c) return string.format("%%%02X",c:byte()) end))
end
function S.exportProfile()
    local t={HEADER}
    local count=0
    for _,def in ipairs(S.ordered) do
        local v=F.saved[def.id]
        if not personal(def) and v~=nil and v~=def.default then
            t[#t+1]=def.id.."="..escape(v)
            count=count+1
        end
    end
    t[#t+1]="~"..count
    return table.concat(t,";")
end
-- One value, by its setting's kind, or nil.
local function value(def,raw)
    local kind=type(def.default)
    if kind=="boolean" then
        if raw=="true" then return true elseif raw=="false" then return false end
        return nil
    end
    if kind=="number" then
        if not raw:match("^%-?%d+$") and not raw:match("^%-?%d+%.%d+$") then return nil end
        return tonumber(raw)
    end
    if raw:find("%%") then
        if raw:find("%%%X") or raw:find("%%%x%X") or raw:find("%%.?$") then return nil end
        raw=raw:gsub("%%(%x%x)",function(h) return string.char(tonumber(h,16)) end)
    end
    return raw
end
-- The values a code holds: every shareable setting (the code's, or its default), or nil and why.
function S.readProfile(code)
    if type(code)~="string" or code=="" then return nil,"Paste a Fantasy Glass UI code." end
    if #code>S.SHARE_CAP then return nil,"This code is too long." end
    code=code:match("^%s*(.-)%s*$")
    if code:find("[^%w ._,%%=;~%-]") then return nil,"This code has characters a Fantasy Glass UI code never has." end
    local parts={}
    for p in (code..";"):gmatch("(.-);") do parts[#parts+1]=p end
    if parts[1]~=HEADER then return nil,"Expected a Fantasy Glass UI profile code." end
    local count=parts[#parts]:match("^~(%d+)$")
    if not count or tonumber(count)~=#parts-2 then return nil,"This code is incomplete. Copy it again." end
    local values,seen={},{}
    for i=2,#parts-1 do
        local k,raw=parts[i]:match("^(%w+)=(.*)$")
        if not k then return nil,"This code is damaged. Copy it again." end
        local def=S.fields[k]
        if not def or personal(def) then return nil,F.T("Unknown setting in this code:").." "..k end
        if seen[k] then return nil,F.T("A setting appears twice in this code:").." "..k end
        seen[k]=true
        local v=value(def,raw)
        if v==nil or not S.valid(k,v) then return nil,F.T("Unsupported value in this code:").." "..k end
        values[k]=v
    end
    for _,def in ipairs(S.ordered) do
        if not personal(def) and values[def.id]==nil then values[def.id]=def.default end
    end
    return values
end
-- What the code would change in a draft: a private copy with the code's values, and each change. Applies nothing.
local portrait={portraits=true,portraitStyle=true,portraitSize=true,portraitShape=true,portraitCrop=true,targetCrop=true,
    portraitSpace=true,portraitTrim=true,portraitTone=true,partyFaces=true}
function S.profilePreview(code,base,include)
    local values,why=S.readProfile(code)
    if not values then return nil,why end
    local draft=F.copy(base)
    local changes={}
    for _,def in ipairs(S.ordered) do
        local k=def.id
        local prior,after=base.values[k],values[k]
        local group=portrait[k] and 2 or def.group=="Studio" and 1 or 3
        if after~=nil and prior~=after and (not include or include[group]) then
            draft.values[k]=after
            changes[#changes+1]={id=k,before=prior,after=after,group=group}
        end
    end
    if not S.validate(draft.values) then return nil,"This code is damaged. Copy it again." end
    return {draft=draft,changes=changes}
end
