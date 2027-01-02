local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local S,D,C=F.settings,F.store,F.client
local M={}
F.rules=M
-- Only change the effective geometry. Presets never turn on a HUD, load a pack
-- or grant permission to replace the client's frames or bindings.
function M.select(v,grouped,raid,role,combat)
    local layout,reason=v.layout,"Base"
    local function use(name)
        local choice=v["rule"..name]
        if choice~="Keep" then layout,reason=choice,name end
    end
    if not v.ruleMode or F.pauseRules then return layout,F.pauseRules and "Paused" or reason end
    if role==nil then role=C.get(UnitGroupRolesAssigned,"player") end
    if combat==nil then combat=C.combat==true or C.get(InCombatLockdown)==true end
    if raid==true then use("Raid")
    elseif grouped==true then use("Party")
    elseif grouped==false and raid==false then use("Solo") end
    if grouped==true or raid==true then
        if role=="HEALER" then use("Healer") elseif role=="TANK" then use("Tank") end
    end
    if combat then use("Combat") end
    return layout,reason
end
local allowed={
    ruleSets={"ruleMode","ruleSolo","ruleParty","ruleRaid","ruleHealer","ruleTank","ruleCombat"},
    auraSets={"auraOrder","auraFilter","auraCount","auraClock","auraUrgency","targetMine","auraTrim","auraPin"},
    componentSets={"controlSkin","selectionMark","controlSize","panelShade","headerArt"},
    barSets={"actionPage","actionSource","actionDetails","cooldowns","barSize","barGap","barColumns","barDock","barAlign","wellStyle"}
}
local function valid(entry,keys)
    if not S.validate(entry) then return false end
    local count=0
    for _ in pairs(entry) do count=count+1 end
    if count~=#keys then return false end
    for _,key in ipairs(keys) do if entry[key]==nil then return false end end
    return true
end
function M.entries(key,root)
    local keys=allowed[key]
    if not keys then return end
    local old=(root or D.root)[key]
    if old~=nil and (type(old)~="table" or getmetatable(old)) then return end
    local names={}
    for name,v in pairs(old or {}) do
        if #names>=40 or not F.clean(name,40) or not valid(v,keys) then return end
        names[#names+1]=name
    end
    table.sort(names)
    return old or {},names
end
function M.manage(key,args)
    local keys=allowed[key]
    local old=D.root[key]
    local _,names=M.entries(key)
    if not names then return "Invalid library preserved." end
    if args=="list" then
        for i,name in ipairs(names) do F.say(i.."   /   "..name) end
        return #names.." saved presets."
    end
    local op,name=args:match("^(%a+) (.+)$")
    if not F.clean(name,40) then return "Use save, replace, load, remove or list." end
    local item=old and old[name]
    if op=="load" then
        if not item then return "Preset missing." end
        local d=S.begin()
        for k,v in pairs(item) do S.edit(d,k,v) end
        return F.providers.open("Review",d)
    end
    if op=="save" then
        if item then return "Name in use. Use replace." end
        if #names>=40 then return "Library full." end
    elseif op=="replace" or op=="remove" then
        if not item then return "Preset missing." end
    else return "Use save, replace, load, remove or list." end
    local copy=F.copy(old or {})
    if op=="remove" then copy[name]=nil
    else
        copy[name]={}
        for _,k in ipairs(keys) do copy[name][k]=F.saved[k] end
    end
    local ok,why=D.putLibrary(key,copy,old)
    if not ok then return why end
    return (op=="remove" and "Removed " or "Saved applied settings / ")..name
end
