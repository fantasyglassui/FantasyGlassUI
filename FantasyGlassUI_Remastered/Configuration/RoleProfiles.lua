local _,F=...
if F~=_G.FantasyGlassUI17 then return end
local S,D,C,R=F.settings,F.store,F.client,F.runtime
-- (17.0 in Fantasy Glass UI: role profiles) Layouts that switch with your role or spec. The player links one of their
-- saved profiles (the experience library, /fgui library save <name>; Configuration/Library.lua) to Tank, Healer and
-- Damage, and on clients with specializations to each spec. With profileByRole on (off by default), a change of role
-- or spec puts the linked profile on, the way /fgui library load does, but committed: linking it was the player's
-- review. Out of combat only: a change in a fight waits for its end. One chat line says which went on; /fgui undo goes
-- back. A link to a profile that is gone, or an unreadable library, changes nothing. Information only: nothing is
-- pressed or cast, and the game's own spec and role stay as they are.
local A={}
F.roleProfiles=A
A.roles={TANK={"roleTank","Tank"},HEALER={"roleHealer","Healer"},DAMAGER={"roleDamage","Damage"}}
A.specs={"roleSpec1","roleSpec2","roleSpec3","roleSpec4"}
-- The spec API, or nil where this client has none (WoW: Forever may lack it, or leave it a stub).
local function specApi() return C.method(_G.C_SpecializationInfo,"GetSpecialization") end
function A.hasSpecs() return specApi()~=nil end
function A.spec()
    local get=specApi()
    if not get then return nil end
    local i=C.number(get)
    if i and i>=1 and i<=4 and i%1==0 then return i end
    return false                                                    -- (the API is there; no spec yet)
end
function A.specName(i)
    local info=C.method(_G.C_SpecializationInfo,"GetSpecializationInfo")
    if info and i then
        local ok,_,name=pcall(info,i)
        if ok and F.clean(name,40) and not C.hidden(name) then return name end
    end
    return F.T("Spec").." "..tostring(i)
end
function A.role(i)
    local role
    if i then
        local get=_G.GetSpecializationRole
        if type(get)=="function" then role=C.get(get,i) end
    end
    if not A.roles[role] then role=C.get(_G.UnitGroupRolesAssigned,"player") end
    if A.roles[role] then return role end
end
local function linked(key)
    local v=F.saved and F.saved[key]
    if type(v)=="string" and v~="" then return v end
end
-- The profile linked to the current spec, or else its role; and what the player is now.
function A.target()
    local i=A.spec()
    local role=A.role(i or nil)
    local name,why
    if i then name,why=linked(A.specs[i]),A.specName(i) end
    if not name and role then name,why=linked(A.roles[role][1]),F.T(A.roles[role][2]) end
    return name,why,(i==false and "?" or tostring(i or "")).."/"..(role or "")
end
function A.reset() A.last,A.waiting=nil,nil end
local function apply(name,why)
    local copies=F.library.readAll()
    local entry=copies and copies[name]
    if type(entry)~="table" or not S.validate(entry) then
        F.say(string.format(F.T("The profile linked to %s, %s, is not saved any more. Nothing changed."),why,name))
        return true
    end
    local d=S.begin()
    for k,v in pairs(entry) do if not S.fields[k] or not S.edit(d,k,v) then return true end end
    d.values.experience="Custom"
    local same=true
    for _,def in ipairs(S.ordered) do if d.values[def.id]~=F.saved[def.id] then same=false break end end
    if same then return true end
    local ok=D.commit(d)
    if not ok then return false end
    F.say(string.format(F.T("%s: profile %s is on. /fgui undo goes back."),why,name))
    return true
end
-- Looks at the role and spec; on a change, the linked profile goes on, or waits for the end of a fight.
function A.check()
    if not F.saved or F.saved.profileByRole~=true or F.safe or not F.writable then A.waiting=nil return false end
    local name,why,key=A.target()
    if key:sub(1,1)=="?" then return false end                       -- (the client has not said which spec yet)
    if A.last==nil then A.last=key return false end                 -- (where the player starts: nothing to switch)
    if key==A.last then A.waiting=nil return false end
    if C.locked() then A.waiting=true return false end
    A.waiting=nil
    if not name then A.last=key return false end
    if apply(name,why) then A.last=key return true end
    A.waiting=true
    return false
end
local function start(o)
    A.reset()
    local function look() F.try("RoleProfiles","refresh",A.check) end
    for _,ev in ipairs({"PLAYER_SPECIALIZATION_CHANGED","ACTIVE_TALENT_GROUP_CHANGED","PLAYER_ROLES_ASSIGNED","GROUP_ROSTER_UPDATE",
        "PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED"}) do R.on(o,ev,look) end
    A.check()
end
R.register("RoleProfiles",{world=true,wanted=function()
    local v=F.current
    return type(v)=="table" and v.profileByRole==true
end,start=start,stop=A.reset})
