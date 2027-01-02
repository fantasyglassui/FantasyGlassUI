local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local S=F.settings
-- These proposals deliberately exclude art, personal limits, position and external providers.
S.experienceFields={hud=true,party=true,raid=true,links=true,cast=true,playerCast=true,buttons=true,guide=true}
S.experiences={}
local function experience(name,party,raid,links,cast,player,buttons,map)
    S.experiences[name]={hud=true,party=party,raid=raid,links=links,cast=cast,playerCast=player,buttons=buttons,guide=map}
end
experience("Essential",false,false,"Off",true,false,false,false)
experience("Adventurer",true,false,"Pet",true,true,false,true)
experience("Immersive",false,false,"Off",false,false,false,false)
experience("Dungeon",true,false,"Focus",true,true,true,false)
experience("Raider",false,true,"Focus",true,true,false,false)
experience("PvP",true,false,"Opponents",true,true,true,false)
experience("Artisan",false,false,"Pet",false,false,false,true)
-- Private named copies contain only an allowlisted design code, never linked player records.
function F.preset(args)
    local D,S=F.store,F.settings
    local library=D.root.designs
    if library==nil then library={} end
    if type(library)~="table" or getmetatable(library) then return "Unrecognised library." end
    local names={}
    for name,code in pairs(library) do
        if not F.clean(name,40) or type(code)~="string" or not S.import(code) then return "Library needs review." end
        names[#names+1]=name
    end
    local op,name=args:match("^(%a+) (.+)$")
    if args=="list" or args=="" then
        table.sort(names)
        return #names>0 and table.concat(names,"   /   ") or "No saved designs. /fgui preset save <name>"
    end
    if not F.clean(name,40) then return "Use save, replace or load followed by a short name." end
    if op=="load" then
        if not library[name] then return "Design not found." end
        local d,err=S.import(library[name])
        if not d then return err end
        return F.providers.open("Review",d)
    end
    if op=="save" or op=="replace" then
        if #names>=40 and not library[name] then return "Library full." end
        if library[name] and op~="replace" then return "Name in use. Use preset replace to overwrite." end
        local nextEntries=F.copy(library)
        nextEntries[name]=S.export()
        local ok,why=D.putLibrary("designs",nextEntries,D.root.designs)
        if not ok then return why end
        return "Design saved · "..name
    end
    return "/fgui preset list, save, replace or load"
end
