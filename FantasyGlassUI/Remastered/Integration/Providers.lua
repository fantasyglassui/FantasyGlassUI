local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local C=F.client
local P={failures={},providers={},loading={},names={"Planner","Gold","Analytics","Workbench"}}
F.providers=P
-- (17.0: three core folders) 17.0 is part of the core's three folders: its studio is in FantasyGlassUI_Options and
-- its words in FantasyGlassUI_Locales (each in a Remastered subfolder, loaded with the 16.x ones); the packs keep their names.
local OWN={Core="FantasyGlassUI"}
function P.addonName(key) return OWN[key] or ("FantasyGlassUI_"..key) end
local allowed={Options=true,Locales=true,Planner=true,Gold=true,Analytics=true,Workbench=true}
function P.register(key,version,value)
    if not allowed[key] or version~=F.version or type(value)~="table" or P.providers[key] then
        return false
    end
    P.providers[key]=value
    P.failures[key]=nil
    return true
end
-- (17.0) Packs made for WoW: Forever alone: never loaded on retail World of Warcraft (the core's ns.RETAIL_OFF).
local FOREVER_ONLY={Planner=true}
function P.status(key)
    if not allowed[key] then return "Unknown" end
    if FOREVER_ONLY[key] and C.retail and C.retail() then return "Made for WoW: Forever" end
    local metadata=C.method(C_AddOns,"GetAddOnMetadata")
    local version=C.get(metadata,P.addonName(key),"Version")   -- (17.0: the core's Options and Locales folders)
    if not version then return "Missing or unverified" end
    if version~=F.version then return "Version mismatch" end
    return P.providers[key] and "Loaded" or "On demand"
end
function P.require(key)
    if F.safe then return nil,F.T("Safe Mode is active.") end
    local boundary=C.boundary
    if P.loading[key] then return nil,F.T("Already opening.") end
    local status=P.status(key)
    if C.boundary~=boundary or C.departing or C.logout or F.runtime.loading then return nil,F.T("Restricted. Try again out of combat.") end
    if status=="Loaded" then return P.providers[key] end
    if status~="On demand" then return nil,F.T(key).." · "..F.T(status) end
    P.loading[key]=true
    local ok,why,interrupted=C.load(P.addonName(key),boundary)
    P.loading[key]=nil
    if not ok or not P.providers[key] then
        if not interrupted and not C.locked() then P.failures[key]=true end
        return nil,why or F.T("Package did not register.")
    end
    if P.status(key)~="Loaded" then return nil,F.T("Check the package version.") end
    if C.locked(boundary) then return nil,F.T("Restricted. Try again out of combat.") end
    return P.providers[key]
end
function P.language()
    local locale=C.get(GetLocale)
    if not locale or locale=="enUS" or locale=="enGB" then return end
    if C.locked() then P.pendingLanguage=true return end
    P.pendingLanguage=nil
    local boundary=C.boundary
    local l=P.require("Locales")
    if C.locked(boundary) then P.pendingLanguage=true return end
    if l and type(l[locale])=="table" then F.text=l[locale] F.health.english=nil else F.health.english=true end
    if F.nameBindings then F.try("Locales","activate",F.nameBindings) end   -- (17.0 in Fantasy Glass UI: the key names in the player's language)
end
function P.open(page,draft,query)
    local boundary=C.boundary
    F.inspect.close()
    if C.locked() then return F.T("Open the editor out of combat. Use /fgui help for recovery.") end
    if P.pendingLanguage then P.language() end
    if C.locked(boundary) then return F.T("Restricted. Try again out of combat.") end
    local view,why=P.require("Options")
    if C.locked(boundary) then return F.T("Restricted. Try again out of combat.") end
    if not view then return why.." "..F.T("Use /fgui comfort or /fgui help.") end
    if F.recovery.panel then F.ui.unfocus(F.recovery.panel) F.recovery.panel:Hide() end
    F.windows.hide("Editor open")
    if C.locked(boundary) then return F.T("Restricted. Try again out of combat.") end
    local ok,message=F.try("Options","open",view.open,page,draft,query)
    if C.locked(boundary) then
        F.try("Options","pause",view.pause)
        return F.T("Restricted. Try again out of combat.")
    end
    if ok then return message end
    return F.T("Editor failed. Use /fgui comfort.")
end
function P.close()
    F.inspect.close()
    local view=P.providers.Options
    if view then F.try("Options","close",view.close) end
end
function P.suspend()
    P.close()
    if F.setup then F.setup.session=nil end
    for _,key in ipairs(P.names) do
        local provider=P.providers[key]
        if provider and provider.cancel then F.try(key,"suspend",provider.cancel) end
    end
end
-- Specialist stores have their own schema and live only in their own package.
local function lookup(key)
    for _,suffix in ipairs({"27DB","26DB","25DB","24DB","23DB","22DB","21DB","20DB","19DB","18DB","17DB","16DB","15DB","14DB","13DB","12DB","11DB","10DB","9DB","8DB","7DB","6DB","5DB","4DB","3DB","2DB","DB"}) do
        local db=_G["FantasyGlassUI17"..key..suffix]
        if db~=nil then
            if type(db)~="table" or getmetatable(db) or db.schema~=1 or type(db.characters)~="table" or getmetatable(db.characters) then return end
            local row=db.characters[F.character]
            if row~=nil then
                if type(row)=="table" and not getmetatable(row) then return row,tonumber(suffix:match("^%d+")) or 1 end
                return
            end
        end
    end
    return {}
end
function P.data(key)
    local row=lookup(key)
    return row
end
function P.origin(key)
    local pack=P.providers[key]
    if not pack then return nil,"Not loaded" end
    local row,version=lookup(key)
    if not row then return nil,"Unreadable" end
    local ok,valid=pcall(pack.valid,row)
    if not ok or not valid then return nil,"Unreadable" end
    if not version then return nil,"Empty" end
    return version,version==F.store.schema and "Current" or "Inherited"
end
function P.run(key,args)
    local boundary=C.boundary
    if not F.writable or F.character~=C.character() or F.safe then return "Unavailable in recovery." end
    local recording=key=="Analytics" and (args=="start" or args=="stop" or args=="clear confirm")
    if recording and C.locked(boundary) then return F.T("Restricted. Try again out of combat.") end
    local pack,why=P.require(key)
    if not pack then return why end
    if C.boundary~=boundary or F.safe then return F.T("Restricted. Try again out of combat.") end
    local data=P.data(key)
    if not data or not pack.valid(data) then return "Unrecognised specialist data. Kept unchanged." end
    local generation=recording and pack.generation
    local ok,msg,candidate=F.try(key,"request",pack.run,args,F.copy(data),boundary)
    if not ok then return key.." failed. No records written." end
    if key=="Analytics" and (args=="start" or args=="cancel") then F.runtime.emit("@ledger",key) end
    if candidate then
        if C.locked(boundary) or F.safe or not F.writable then return F.T("Restricted. Try again out of combat.") end
        if not pack.valid(candidate) or F.character~=C.character() then return "Result rejected." end
        local id="FantasyGlassUI17"..key.."27DB"
        local db=_G[id] or {schema=1,characters={}}
        if key=="Workbench" then F.inspect.close() end
        local progress
        if key=="Planner" then
            local valid
            valid,progress=pack.extension(data,candidate)
            if not valid then return progress end
            if db.progress~=nil and (type(db.progress)~="table" or getmetatable(db.progress)) then
                return "Progress storage unavailable. Route unchanged."
            end
        end
        if C.locked(boundary) or F.safe or not F.writable then return F.T("Restricted. Try again out of combat.") end
        if recording and generation~=pack.generation then return "Interval changed. Review again." end
        if key=="Planner" then
            if progress then db.progress=db.progress or {} end
            if db.progress then db.progress[F.character]=progress end
        end
        db.characters[F.character]=candidate
        _G[id]=db
        -- A rejected stop or clear leaves the live interval available for retry.
        if recording and (args=="stop" or args=="clear confirm") then pack.cancel() end
        if key=="Planner" then
            F.runtime.emit("@route")
        end
        if key=="Workbench" or key=="Gold" then F.runtime.emit("@projects",key) end
        if key=="Analytics" or key=="Gold" then F.runtime.emit("@ledger",key) end
    end
    return msg
end
