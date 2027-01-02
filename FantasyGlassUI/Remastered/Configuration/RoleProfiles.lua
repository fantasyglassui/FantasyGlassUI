local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local S,D,C,R=F.settings,F.store,F.client,F.runtime
-- (17.0 in Fantasy Glass UI: role profiles) Layouts that switch with your role or spec. The player links one of their
-- saved profiles (the experience library, /fgui library save <name>; Configuration/Library.lua) to Tank, Healer and
-- Damage, and on clients with specializations to each spec. With profileByRole on (off by default), a change of role
-- or spec puts the linked profile on, the way /fgui library load does, but committed: linking it was the player's
-- review. Out of combat only: a change in a fight waits for its end. One chat line says which went on; /fgui undo goes
-- back. A link to a profile that is gone, or an unreadable library, changes nothing. Information only: nothing is
-- pressed or cast, and the game's own spec and role stay as they are.
-- (17.0 in Fantasy Glass UI: profiles by content) The same for Dungeon, Raid, Arena, Battleground and Open world, with
-- profileByContent, on the same path (A.check, apply). Which link wins when both are on: profileOrder, "Content first"
-- (content > spec > role, the default) or "Role first" (spec > role > content).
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
    local name,why,from
    if i then name,why,from=linked(A.specs[i]),A.specName(i),"spec"..i end
    if not name and role then name,why,from=linked(A.roles[role][1]),F.T(A.roles[role][2]),role end
    return name,why,(i==false and "?" or tostring(i or "")).."/"..(role or ""),from
end
-- (17.0 in Fantasy Glass UI: profiles by content) Dungeon, Raid, Arena, Battleground and Open world, from the
-- instance type (IsInInstance, or GetInstanceInfo where that is missing). A scenario (delves, island expeditions)
-- counts as a dungeon; a type the add-on does not know changes nothing.
A.contents={{"Dungeon","contentDungeon","Dungeon"},{"Raid","contentRaid","Raid"},{"Arena","contentArena","Arena"},
    {"Battleground","contentBattleground","Battleground"},{"World","contentWorld","Open world"}}
local kinds={none="World",party="Dungeon",scenario="Dungeon",raid="Raid",arena="Arena",pvp="Battleground"}
local byKind={}
for _,c in ipairs(A.contents) do byKind[c[1]]=c end
local function instanceType(fn)
    if type(fn)~="function" then return nil end
    local ok,_,kind=pcall(fn)
    if ok and type(kind)=="string" and not C.hidden(kind) then return kind end
end
function A.content()
    local kind=instanceType(_G.IsInInstance) or instanceType(_G.GetInstanceInfo)   -- (both: the type is the 2nd value)
    return kind and kinds[kind]
end
function A.contentTarget()
    local kind=A.content()
    if not kind then return nil,nil,"?" end
    local c=byKind[kind]
    return linked(c[2]),F.T(c[3]),kind,kind
end
-- Both together: which switches are on, where the player is, and the link that wins (profileOrder).
function A.pick()
    local v=F.saved
    local byRole,byContent=v.profileByRole==true,v.profileByContent==true
    local roleFirst=v.profileOrder=="Role first"
    local mode=(byRole and "R" or "-")..(byContent and "C" or "-")..(roleFirst and "r" or "c")
    local list,key={},mode
    if byContent then
        local name,why,at,from=A.contentTarget()
        key=key.."|"..at
        list[#list+1]={name,why,from}
    end
    if byRole then
        local name,why,at,from=A.target()
        key=key.."|"..at
        table.insert(list,roleFirst and 1 or #list+1,{name,why,from})
    end
    for _,t in ipairs(list) do if t[1] then return t[1],t[2],key,mode,t[3]..":"..t[1] end end
    return nil,nil,key,mode
end
-- (end profiles by content)
function A.reset() A.last,A.waiting,A.mode,A.winner=nil,nil,nil,nil end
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
-- Looks at the role, spec and content; on a change, the winning linked profile goes on, or waits for the end of a fight.
-- Where the player is when it starts (login, /reload, a switch turned on, the order changed) is only recorded. A change
-- that leaves the same link winning (a spec change inside a dungeon that has its own link) puts nothing on again.
function A.check()
    local v=F.saved
    if not v or (v.profileByRole~=true and v.profileByContent~=true) or F.safe or not F.writable then A.waiting=nil return false end
    local name,why,key,mode,winner=A.pick()
    if key:find("?",1,true) then return false end                   -- (the client has not said which spec or place yet)
    if A.last==nil or A.mode~=mode then A.last,A.mode,A.winner=key,mode,winner return false end
    if key==A.last then A.waiting=nil return false end
    if C.locked() then A.waiting=true return false end
    A.waiting=nil
    if winner==A.winner or not name then A.last,A.winner=key,winner return false end
    if apply(name,why) then A.last,A.winner=key,winner return true end
    A.waiting=true
    return false
end
local function start(o)
    A.reset()
    local function look() F.try("RoleProfiles","refresh",A.check) end
    for _,ev in ipairs({"PLAYER_SPECIALIZATION_CHANGED","ACTIVE_TALENT_GROUP_CHANGED","PLAYER_ROLES_ASSIGNED","GROUP_ROSTER_UPDATE",
        "PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","ZONE_CHANGED_NEW_AREA"}) do R.on(o,ev,look) end
    A.check()
end
R.register("RoleProfiles",{world=true,wanted=function()
    local v=F.current
    return type(v)=="table" and (v.profileByRole==true or v.profileByContent==true)   -- (17.0 in Fantasy Glass UI: profiles by content)
end,start=start,stop=A.reset})
