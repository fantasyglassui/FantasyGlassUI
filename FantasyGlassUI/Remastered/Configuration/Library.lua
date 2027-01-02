local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local S,D=F.settings,F.store
local Library={}
F.library=Library
-- Experience copies are account-local. Only these fields can be copied between characters.
local allow={}
for k in pairs(S.experienceFields) do allow[k]=true end
for _,k in ipairs({"layout","offsetX","offsetY","snap","low","debuff","shields","design","quality","portraits","portraitStyle","finish","displayHP","growth","barHeight","forecast","roles","raidCues","raidColumns","actionSource","cooldowns","anchor","edge","fieldDock","raidDock","raidOrder","sky","starPattern","material","frameWidth","frameHeight","pairGap","auraView","resources","portraitSize","portraitShape","portraitCrop","targetCrop","portraitSpace","groupSize","partyFaces","partyOrder","partySelf","partyPets","groupDetail","linkedCasts","actionDetails","actionPage","wellStyle","barGap","barSize","barAlign","barColumns","barDock","leadX","leadY","targetX","targetY",
    -- (17.0 in Fantasy Glass UI: one Move, finished) where each piece stands
    "partyDX","partyDY","linkDX","linkDY","castDX","castDY","barDX","barDY","raidDX","raidDY","opponentDX","opponentDY","keystoneDX","keystoneDY"}) do allow[k]=true end
allow.groupCdDX,allow.groupCdDY=true,true   -- (17.0 in Fantasy Glass UI: group cooldowns) where its panel stands
local function readAll(root)
    local t=(root or D.root).experiences
    if t==nil then return {},{} end
    if type(t)~="table" or getmetatable(t) then return end
    local names={}
    for name,v in pairs(t) do
        if not F.clean(name,40) or not S.validate(v) or #names>=40 then return end
        for k in pairs(v) do if not allow[k] then return end end
        names[#names+1]=name
    end
    table.sort(names)
    return t,names
end
Library.readAll=readAll
function Library.manage(args)
    local copies,names=readAll()
    if not copies then return "Unreadable experience library preserved." end
    if args=="list" or args=="" then return #names>0 and table.concat(names," / ") or "No personal experiences." end
    local op,name=args:match("^(%a+) (.+)$")
    if not F.clean(name,40) then return "Use save, replace or load and a short name." end
    if op=="load" then
        local value=copies[name]
        if not value then return "Unknown experience." end
        local d=S.begin()
        for k,v in pairs(value) do S.edit(d,k,v) end
        d.values.experience="Custom"
        return F.providers.open("Review",d)
    end
    if op~="save" and op~="replace" then return "Unknown library action." end
    local _,msg=Library.save(name,op=="replace")   -- (17.0 in Fantasy Glass UI: profiles by content) shared with Save current as
    return msg
end
-- (17.0 in Fantasy Glass UI: profiles by content) Save the applied settings under a name (save, or replace when
-- replace is true), and delete one: /fgui library save and replace, and the Profiles page's Save current as and Delete.
-- Each returns ok and the message.
function Library.save(name,replace)
    local copies,names=readAll()
    if not copies then return nil,"Unreadable experience library preserved." end
    if not F.clean(name,40) then return nil,"Use save, replace or load and a short name." end
    if not replace and copies[name] then return nil,"Already saved. Use replace to update it." end
    if not copies[name] and #names>=40 then return nil,"Library full." end
    local entry={}
    for k in pairs(allow) do entry[k]=F.saved[k] end
    local nextEntries=F.copy(copies)
    nextEntries[name]=entry
    local ok,why=D.putLibrary("experiences",nextEntries,D.root.experiences)
    if not ok then return nil,why end
    return true,"Applied experience saved · "..name
end
function Library.remove(name)
    local copies=readAll()
    if not copies then return nil,"Unreadable experience library preserved." end
    if not F.clean(name,40) or not copies[name] then return nil,"Unknown experience." end
    local nextEntries=F.copy(copies)
    nextEntries[name]=nil
    local ok,why=D.putLibrary("experiences",nextEntries,D.root.experiences)
    if not ok then return nil,why end
    return true
end
-- (end profiles by content)
Library.comfort={
    {"Clear reading",contrast=true,font=110},
    {"Large text",font=150},
    {"High contrast",contrast=true},
    {"Colour independent",contrast=true,plain=true},
    {"Still",motion="Still"},
    {"Low stimulation",motion="Still",plain=true},
    {"No portraits",portraits=false},
    {"Readable roster",font=125,contrast=true},
    {"Static surfaces",quality="Static"},
    {"Maximum text",font=200,contrast=true}
}
function Library.applyComfort(d,index)
    local preset=Library.comfort[index]
    if not preset then return false end
    for k,v in pairs(preset) do
        if k~=1 then
            if k=="font" then v=math.max(v,d.values.font) end
            assert(S.edit(d,k,v))
        end
    end
    return true
end
function Library.report()
    local r=F.runtime
    local h=F.health
    local missing=0
    for _ in pairs(h.missing) do missing=missing+1 end
    local lines={F.version.."    /    "..(F.safe and "Safe Mode" or "Game controls retained"),
        "Events "..r.events.."    ·    Jobs "..r.executed.."    ·    Combined "..r.replaced,
        "Pending "..r.pending.."    ·    Peak "..r.peak.."    ·    Cancelled "..r.cancelled,
        "Missing capabilities "..missing.."    ·    Incidents "..h.errors}
    for _,owner in ipairs({"Units","Raid","Field"}) do
        local o=r.owners[owner]
        lines[#lines+1]=owner.."    /    "..o.state.."    ·    "..o.runs.." jobs"
    end
    lines[#lines+1]=F.current.quality.."   ·   "..F.current.layout..(F.pauseRules and "   ·   Rules paused" or "")
    if h.issues[#h.issues] then lines[#lines+1]=h.issues[#h.issues] end
    return table.concat(lines,"\n")
end
