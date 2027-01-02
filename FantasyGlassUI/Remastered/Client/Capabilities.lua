local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local C={boundary=0}
F.client=C
function C.hidden(value)
    if type(issecretvalue)=="function" then
        local ok, result=pcall(issecretvalue,value)
        if not ok or result~=false then return true end
    elseif type(canaccessvalue)=="function" then
        local ok,readable=pcall(canaccessvalue,value)
        if not ok or readable~=true then return true end
    end
    if type(value)=="table" and type(issecrettable)=="function" then
        local ok, result=pcall(issecrettable,value)
        if not ok or result~=false then return true end
    end
    return false
end
-- Protect the query before testing, comparing, storing or formatting any return.
function C.get(fn,...)
    if type(fn)~="function" then return nil end
    local ok,v=pcall(fn,...)
    if ok and not C.hidden(v) then return v end
    return nil
end
function C.number(fn,...)
    local v=C.get(fn,...)
    if F.finite(v) then return v end
    return nil
end
-- A missing API, a failed call and a protected result must never unlock
-- an editor. Some clients return nil when idle. Require a second, explicit
-- player state and working transition subscriptions in that case.
function C.nativeLocked()
    if C.transitions==false or type(InCombatLockdown)~="function" then return true end
    if C.transitions and not F.runtime.combatReady() then return true end
    local ok,value=pcall(InCombatLockdown)
    if not ok or C.hidden(value) then return true end
    if value==nil then
        return not C.transitions or C.get(UnitAffectingCombat,"player")~=false
    end
    return value~=false
end
-- The epoch also catches an interruption that ended inside a nested client call.
function C.locked(boundary)
    if C.combat or C.departing or C.logout or F.runtime.loading then return true end
    boundary=boundary or C.boundary
    return C.nativeLocked() or boundary~=C.boundary
end
-- A partially exposed namespace may refuse indexing during a transition.
local function field(namespace,key) return namespace[key] end
function C.method(namespace,key,fallback)
    if type(namespace)=="table" and not C.hidden(namespace) then
        local fn=C.get(field,namespace,key)
        if type(fn)=="function" then return fn end
    end
    if type(fallback)=="function" and not C.hidden(fallback) then return fallback end
    return nil
end
-- Even looking up a method on a native widget can fail during transitions.
-- Never interpret a failed restriction probe as permission to inspect it.
local function visible(frame)
    local denied=frame.IsForbidden
    if C.hidden(denied) or denied~=nil and C.get(denied,frame)~=false then return false end
    local fn=frame.IsVisible
    if C.hidden(fn) or type(fn)~="function" then return false end
    return fn(frame)
end
function C.visible(frame)
    return not C.hidden(frame) and frame~=nil and C.get(visible,frame)==true
end
C.denied={blocked=0,forbidden=0}
function C.notice(event,addon)
    if C.hidden(addon) or type(addon)~="string" or addon=="" then
        -- Do not assign a private notice to any particular add-on.
        C.uncertain=C.uncertain or {}
        C.uncertain[event]=true
        return
    end
    local key="Core"
    if addon~=F.addon then
        key=addon:match("^FantasyGlassUI_(%a+)$")
        if not key or not ({Options=true,Locales=true,Planner=true,Gold=true,Analytics=true,Workbench=true})[key] then return end
    end
    C.lastRestriction=key
    local k=event=="ADDON_ACTION_BLOCKED" and "blocked" or "forbidden"
    C.denied[k]=math.min(99999,C.denied[k]+1)
end
-- A realm-less Forever login is a complete identity. Never apply this
-- namespace to Retail or to an unrecognised client.
local function forever()
    if type(GetBuildInfo)~="function" then return false end
    local ok,version,_,_,ui=pcall(GetBuildInfo)
    -- (rc.2.1 fix) Any Forever patch: the key must not change when 1.60.2 or later goes live.
    ui=not C.hidden(ui) and tonumber(ui) or nil
    return ok and ui~=nil and ui>=16000 and ui<17000
        and not C.hidden(version) and type(version)=="string" and version:match("^1%.")~=nil
end
C.forever=forever
-- (17.0) Retail World of Warcraft: interface 120000 and up (12.x). Neither this nor forever() on an unreadable build.
function C.retail()
    if type(GetBuildInfo)~="function" then return false end
    local ok,_,_,_,ui=pcall(GetBuildInfo)
    ui=ok and not C.hidden(ui) and tonumber(ui) or nil
    return ui~=nil and ui>=120000 and ui<1000000   -- retail 12.x
end
local function compactRealm(realm)
    return (realm:gsub("%s+",""))
end
local mega
local function realmFor(n)
    -- Resolve the client once at first login. Forever can return an empty
    -- name, a temporary label or no realm API at all. None changes its key.
    if mega==nil then mega=forever() end
    if mega then return "Forever" end
    local realm=C.get(GetRealmName)
    if F.clean(realm,96) then return realm end
    if not F.character and forever() then mega=true return "Forever" end
    -- A normalized realm may outlive the display-name API. The server
    -- returned by UnitFullName is usable only for this exact player.
    local normalized=C.get(GetNormalizedRealmName)
    if not F.clean(normalized,96) then normalized=nil end
    if type(UnitFullName)=="function" then
        local ok,player,server=pcall(UnitFullName,"player")
        if ok and not C.hidden(player) and not C.hidden(server) and F.clean(server,96) then
            if player~=n or normalized and compactRealm(server)~=compactRealm(normalized) then
                return nil,"Character and realm disagree."
            end
            return normalized or server
        end
    end
    return normalized
end
local function matchCharacter(n,realm)
    local prefix=n.." - "
    local key=prefix..realm
    if key==F.character then return key end
    -- Keep existing display spelling when only the space-free name is
    -- available, and vice versa. Never match by player name alone.
    local db=_G.FantasyGlassUIRemastered27DB
    local rows=type(db)=="table" and not getmetatable(db) and db.characters
    if type(rows)~="table" or getmetatable(rows) or rows[key]~=nil then return key end
    local normalized=compactRealm(realm)
    local prior
    for candidate in pairs(rows) do
        if F.clean(candidate,164) and candidate:sub(1,#prefix)==prefix
            and compactRealm(candidate:sub(#prefix+1))==normalized then
            if prior then return nil,"Ambiguous character records. Writes blocked." end
            prior=candidate
        end
    end
    return prior or key
end
function C.character()
    local n
    if type(UnitName)=="function" then
        local ok,value=pcall(UnitName,"player")
        if not ok or C.hidden(value) then return nil,"Player name unavailable." end
        n=value
    end
    if n==nil or n=="" then n=C.get(UnitFullName,"player") end
    if not F.clean(n,64) then return nil,"Player name unavailable." end
    local r,why=realmFor(n)
    if not r then return nil,why or "Realm name unavailable." end
    return matchCharacter(n,r)
end
-- (rc.2.1 fix) 16.2.1 links a character to its profile as UnitName.." - "..GetRealmName(), so on Forever its key
-- is not "Name - Forever". Read-only: used to find a 16.2.1 profile, never to store anything.
function C.legacyKey()
    local ok,n=pcall(UnitName,"player")
    if not ok or C.hidden(n) or type(n)~="string" or n=="" then return nil end
    local realm=C.get(GetRealmName)
    if C.hidden(realm) or type(realm)~="string" then realm="" end
    return n.." - "..realm
end
function C.legacyProfile(root)
    if type(root)~="table" or type(root.chars)~="table" then return nil end
    local key=root.chars[F.character]
    if key==nil then local old=C.legacyKey() if old then key=root.chars[old] end end
    return key
end
function C.now() return C.number(GetTime) or 0 end
function C.load(name,boundary)
    boundary=boundary or C.boundary
    local loader=C.method(C_AddOns,"LoadAddOn")
    if C.locked(boundary) then return false,F.T("Restricted. Try again out of combat."),true end
    if type(loader)~="function" then return false,F.T("No add-on loader.") end
    local ok, loaded = pcall(loader,name)
    if C.locked(boundary) then return false,F.T("Restricted. Try again out of combat."),true end
    if not ok or C.hidden(loaded) or not loaded then return false,F.T("Missing or disabled package.") end
    return true
end
function C.count(id)
    local fn=C.method(C_Item,"GetItemCount")
    local count=C.number(fn,id,false,false,false,false)
    if count and count>=0 and count==math.floor(count) then return count end
end
function C.position()
    local map=C.number(C.method(C_Map,"GetBestMapForUnit"),"player")
    if not map or map<=0 or map>1e8 or map%1~=0 then return end
    local p=C.get(C.method(C_Map,"GetPlayerMapPosition"),map,"player")
    if not p then return end
    local ok,x,y=pcall(function() return p:GetXY() end)
    if ok and not C.hidden(x) and not C.hidden(y) and F.finite(x) and F.finite(y)
        and x>=0 and x<=1 and y>=0 and y<=1 then return map,x,y end
end
