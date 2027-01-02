local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local S=F.settings
local D={schema=27}
F.store=D
-- (17.0 in Fantasy Glass UI: one Move, finished) A commit from a Move draft keeps the 16.x panel places from when that
-- Move opened (row.panels: {pos={key={point,relPoint,x,y}},scale={key=n},show={key=rule}}), so /fgui undo puts the
-- panels back with the pieces. The 16.x core (FantasyGlassUI/MoveMode.lua) reads and places them.
local function panelsOK(t)
    if type(t)~="table" or getmetatable(t) then return false end
    for k in pairs(t) do if k~="pos" and k~="scale" and k~="show" then return false end end
    local n=0
    for _,part in ipairs({"pos","scale","show"}) do
        local p=t[part]
        if type(p)~="table" or getmetatable(p) then return false end
        for key,v in pairs(p) do
            n=n+1
            if n>600 or type(key)~="string" or #key>64 then return false end
            if part=="pos" then
                if type(v)~="table" or type(v[1])~="string" or type(v[2])~="string" or not F.finite(v[3]) or not F.finite(v[4]) then return false end
            elseif part=="scale" then
                if not F.finite(v) then return false end
            elseif type(v)~="string" then return false end
        end
    end
    return true
end
local function panelCore()
    local c=rawget(_G,"FantasyGlassUI")
    if type(c)=="table" and type(c.PanelPlaces17)=="function" and type(c.RestorePanels17)=="function" then return c end
end
local function recordOK(row)
    return type(row)=="table" and getmetatable(row)==nil and F.finite(row.rev)
        and row.rev>=0 and row.rev<1e12 and row.rev==math.floor(row.rev)
        and S.validate(row.prefs) and (row.undo==nil or S.validate(row.undo))
        and (row.point==nil or S.validate(row.point))
        and (row.safe==nil or type(row.safe)=="boolean")
        and (row.panels==nil or panelsOK(row.panels))
end
local function validRoot(db,schema)
    return type(db)=="table" and not getmetatable(db) and db.schema==(schema or D.schema)
        and type(db.characters)=="table" and not getmetatable(db.characters)
end
D.recordOK,D.validRoot=recordOK,validRoot
-- Limit historical comparisons to appearance fields actually present in the
-- earlier record. No implicit defaults or account-wide values are imported.
local lookKeys={"design","finish","material","controlSkin","selectionMark","panelShade","wellStyle",
    "portraitStyle","portraitShape","portraitSize","portraitTrim","portraitTone","growth","barHeight",
    "healthSurface","healthEdge","castSurface","castWeight","castEdge","pointShape","roleArt"}
function D.appearance(version,base)
    if not F.finite(version) or version<1 or version>D.schema or version%1~=0 then return end
    local db=_G["FantasyGlassUIRemastered"..(version==1 and "" or version).."DB"]
    if db==nil then return nil,"Absent" end
    if not validRoot(db,version) then return nil,"Unreadable" end
    local row=db.characters[F.character]
    if row==nil then return nil,"Other characters" end
    if not recordOK(row) then return nil,"Unreadable" end
    local view={db=db,ref=row,rev=row.rev,version=version,who=F.character,values={},diff={},count=0}
    for _,k in ipairs(lookKeys) do
        local value=row.prefs[k]
        if value~=nil then
            view.count=view.count+1 view.values[k]=value
            if value~=base[k] then view.diff[#view.diff+1]=k end
        end
    end
    return view,db==D.inherited and "Inherited" or version==D.schema and "Current" or "Earlier"
end
function D.stageAppearance(view,picks,draft)
    if not view or F.safe or F.client.locked() or not F.writable or view.who~=F.character or F.client.character()~=F.character
        or draft.character~=F.character or draft.revision~=F.revision then return nil,"Check character and recovery state." end
    local now=D.appearance(view.version,draft.values)
    if not now or now.db~=view.db or now.ref~=view.ref or now.rev~=view.rev then return nil,"Record changed. Refresh before review." end
    local candidate=F.copy(draft)
    for _,k in ipairs(lookKeys) do
        if now.values[k]~=view.values[k] then return nil,"Appearance changed. Refresh before review." end
        if picks[k] and now.values[k]~=nil then S.edit(candidate,k,now.values[k]) end
    end
    return candidate
end
-- Import the selected historical profile only. Never run its initialisers or follow a broken link.
function D.legacy()
    local root=_G.FantasyGlassUIDB
    if root==nil then return nil,"No prior database." end
    if type(root)~="table" or getmetatable(root) or type(root.chars)~="table" or getmetatable(root.chars)
        or type(root.profiles)~="table" or getmetatable(root.profiles) then
        return nil,"Unrecognised prior database."
    end
    local key=F.client.legacyProfile(root)
    if not F.clean(key,128) or type(root.profiles[key])~="table" or getmetatable(root.profiles[key]) then
        return nil,"No verified profile link."
    end
    local source=root.profiles[key]
    local mapped={}
    if S.valid("font",source.fontScale) then mapped.font=source.fontScale end
    if source.largerText==true then
        local size=S.valid("font",source.largerTextSize) and source.largerTextSize or 125
        mapped.font=math.max(mapped.font or 100,size,125)
    end
    if source.reduceMotion==true then mapped.motion="Still" end
    if source.sigHighContrast16==true then mapped.contrast=true end
    return mapped,"Read-only profile. Only text size, Still and stronger contrast are eligible."
end
function D.inspect()
    local who,why=F.client.character()
    F.character=who
    D.waiting=not who or nil
    F.saved,F.revision,F.writable=S.resolve(),0,false
    D.root,D.row,D.reason=nil,nil,nil
    if not F.character then D.reason=why or "Character identity unavailable." return false end
    local db=_G.FantasyGlassUIRemastered27DB
    D.published=db
    D.inherited=nil
    if db==nil then db={schema=D.schema,characters={}} end
    if not validRoot(db) then D.reason="Unrecognised schema 27 data. Writes are blocked." return false end
    local row=db.characters[F.character]
    local history={_G.FantasyGlassUIRemasteredDB}
    for v=2,D.schema-1 do history[v]=_G["FantasyGlassUIRemastered"..v.."DB"] end
    D.inheritedKey=nil
    for version=D.schema-1,1,-1 do
        local previous=history[version]
        if row==nil and previous~=nil then
            if not validRoot(previous,version) then D.reason="Unrecognised schema "..version.." data. Writes blocked." return false end   -- (17.0 in Fantasy Glass UI: no alpha build names)
            row=previous.characters[F.character]
            if row~=nil then
                D.inherited=previous
                D.inheritedKey="FantasyGlassUIRemastered"..(version==1 and "" or version).."DB"
            end
        end
    end
    if row~=nil and not recordOK(row) then D.reason="Character data needs review. Writes are blocked." return false end
    -- Copy only validated account libraries on first use. Old character settings
    -- are resolved lazily, so a second character need not have logged into the last alpha.
    if not D.published then
        local from
        for generation=D.schema-1,1,-1 do
            if history[generation]~=nil then
                if validRoot(history[generation],generation) then from=history[generation] end
                break
            end
        end
        if from and from.schema>=22 and from.revisions~=nil then
            db.revisions=F.profiles.upgradeHistory(from)
        end
        if from and from.schema>=17 and from.kits~=nil then
            db.kits=D.importKits(from.kits)
        end
        if from and from.schema>=9 and from.recoveryPoints~=nil then
            db.recoveryPoints=D.upgradePoints(from.recoveryPoints,from.schema)
        end
        if from and type(from.designs)=="table" then
            local library,n={},0
            for name,code in pairs(from.designs) do
                n=n+1
                if n>40 or not F.clean(name,40) or type(code)~="string" or not S.import(code) then
                    library=nil
                    F.issue("Storage","Earlier designs skipped")
                    break
                end
                library[name]=code
            end
            db.designs=library
        end
        if from and from.schema>=7 then
            local keys={"barSets","ruleSets"}
            if from.schema>=10 then keys[3]="componentSets" end
            if from.schema>=11 then keys[4]="auraSets" end
            for _,k in ipairs(keys) do
                if from[k]~=nil then
                    local entries=F.rules.entries(k,from)
                    if entries then db[k]=F.copy(entries)
                    else db[k]=false F.health.missing[k]=true end
                end
            end
        end
        if from and from.schema>=6 then
            for _,key in ipairs({"unitPresets","scenarios"}) do
                if from[key]~=nil then
                    if F.framePresets.validateEntries(from[key],key) then db[key]=F.copy(from[key])
                    else db[key]=false F.health.missing[key]=true end
                end
            end
        end
        if from and from.schema>=4 then
            if from.collections~=nil then
                if F.collections.valid(from.collections) then db.collections=F.copy(from.collections)
                else db.collections=false F.health.missing.collections=true end
            end
            if from.layouts~=nil then
                local layouts=F.layout.entries(from)
                if layouts then db.layouts=F.copy(layouts)
                else db.layouts=false F.health.missing.layouts=true end
            end
        end
        if from and from.schema>=2 then
            local experiences=F.library.readAll(from)
            if experiences then db.experiences=F.copy(experiences)
            else F.issue("Storage","Earlier experience library unavailable") end
            if from.journals~=nil and type(from.journals)~="table" then
                -- Preserve the older root. Do not silently create an empty journal over this fault.
                db.journals=false
                F.health.missing.legacyJournal=true
            elseif type(from.journals)=="table" then
                db.journals={}
                for who,entry in pairs(from.journals) do
                    if F.clean(who,164) and F.journal.valid(entry) then db.journals[who]=F.copy(entry)
                    elseif F.clean(who,164) then db.journals[who]=false F.health.missing.legacyJournal=true end
                end
            end
        end
    end
    D.root,D.row=db,row
    D.baseline=row and F.copy(row.prefs)
    D.origin=D.inherited and D.inherited.schema
    F.writable=true
    if row then
        F.saved,F.revision=S.resolve(row.prefs),row.rev
        -- Before Alpha 18 a character had the standard rim implicitly.
        -- Keep that appearance on first import. New characters use Family.
        if D.origin and D.origin<18 and row.prefs.portraitTrim==nil then
            F.saved.portraitTrim="Standard"
        end
    elseif _G.FantasyGlassUIDB~=nil then
        -- Readability protections are effective immediately, without converting a profile on login.
        local p=D.legacy()
        if p then
            F.saved.motion=p.motion or F.saved.motion
            F.saved.font=math.max(p.font or 100,100)
            if p.contrast then F.saved.contrast=true end
        else
            F.quiet=true
        end
    end
    F.collections.resolve()
    return true
end
local function unchanged(row)
    if not recordOK(row) or row.rev~=F.revision or not D.baseline then return false end
    for k,v in pairs(D.baseline) do if row.prefs[k]~=v then return false end end
    for k,v in pairs(row.prefs) do if D.baseline[k]~=v then return false end end
    return true
end
local function validate(d)
    local boundary=F.client.boundary
    if F.runtime.loading or F.client.departing or F.client.logout then return nil,F.T("Waiting for world entry.") end
    if not F.writable or not validRoot(D.root) then return nil,"Read-only recovery." end
    if F.client.locked(boundary) then return nil,F.T("Restricted. Try again out of combat.") end
    if d.character~=F.character or F.client.character()~=F.character then return nil,"Character changed." end
    if F.client.locked(boundary) then return nil,F.T("Restricted. Try again out of combat.") end
    local db=_G.FantasyGlassUIRemastered27DB
    local source=D.inherited or D.root
    if db~=D.published or (db and db~=D.root) or not validRoot(source,D.origin) or source.characters[F.character]~=D.row
        or (D.inherited and (D.inherited~=_G[D.inheritedKey] or D.root.characters[F.character]~=nil))
        or (D.row and not unchanged(D.row))
        or d.revision~=F.revision then return nil,"Revision changed. Discard and reopen." end
    if not S.validate(d.values) then return nil,"Review invalid fields." end
    return true
end
D.canWrite=validate
-- Separate personal records have their own lifetime. They do not move the settings undo point.
function D.putLibrary(key,entries,expected)
    local ok,why=validate(S.begin())
    if not ok then return nil,why end
    if key~="ruleSets" and key~="barSets" and key~="componentSets" and key~="auraSets" and key~="scenarios" and key~="unitPresets" and key~="layouts" and key~="designs" and key~="experiences" then return nil,"Unsupported library." end
    if type(entries)~="table" or D.root[key]~=expected then return nil,"Library changed." end
    D.root[key]=entries
    D.published=D.root
    _G.FantasyGlassUIRemastered27DB=D.root
    return true
end
-- Three independent personal setting snapshots. A capture publishes only the
-- point library. It cannot commit a pending Hub draft or advance Undo.
local function pointIndex(i)
    return F.finite(i) and i%1==0 and i>=1 and i<=3
end
local function availableIn(def,generation)
    if not generation then return true end
    return not (generation<27 and def.since27 or generation<21 and def.since21 or generation<20 and def.since20 or generation<19 and def.since19 or generation<18 and def.since18 or generation<17 and def.since17 or generation<16 and def.since16 or generation<15 and def.since15 or generation<14 and def.since14 or generation<13 and def.since13
        or generation<12 and def.since12 or generation<11 and def.since11 or generation==9 and def.since10)
end
function D.pointHasField(point,def)
    -- (17.0 in Fantasy Glass UI: settings added in the add-on) a point saved before an optional field lacks it
    if def.optional and not (point and type(point.prefs)=="table" and point.prefs[def.id]~=nil) then return false end
    return availableIn(def,point and point.origin)
end
local function readPoints(all,who,earlier)
    if all==nil then return {} end
    if type(all)~="table" or getmetatable(all) then return end
    local list=all[who]
    if list==nil then return {} end
    if type(list)~="table" or getmetatable(list) then return end
    for i,r in pairs(list) do
        if not pointIndex(i) or type(r)~="table" or getmetatable(r) then return end
        -- Alpha 14 introduced origin metadata for already imported points.
        -- A carried point must predate its containing store, even across hops.
        for k in pairs(r) do if k~="rev" and k~="prefs" and k~="at" and k~="origin" then return end end
        if r.origin~=nil and (not F.finite(r.origin) or r.origin<9 or (earlier or D.schema)<14 or r.origin>=(earlier or D.schema) or r.origin%1~=0) then return end
        if not F.finite(r.rev) or r.rev<0 or r.rev%1~=0 or r.rev>=1e12 or not S.validate(r.prefs) then return end
        if r.at~=nil and (not F.finite(r.at) or r.at<1 or r.at>=1e11 or r.at%1~=0) then return end
        for _,def in ipairs(S.ordered) do if r.prefs[def.id]==nil and not def.optional and availableIn(def,earlier) then return end end
    end
    return list
end
function D.points()
    if not D.root or not F.character then return end
    return readPoints(D.root.recoveryPoints,F.character)
end
function D.upgradePoints(all,generation)
    if type(all)~="table" or getmetatable(all) then F.health.missing.points=true return false end
    local copy={}
    for who in pairs(all) do
        if F.clean(who,164) then
            local list=readPoints(all,who,generation or 9)
            if list then
                copy[who]={}
                for i,r in pairs(list) do
                    copy[who][i]={rev=r.rev,at=r.at,prefs=S.resolve(r.prefs),origin=r.origin or generation or 9}
                end
            else copy[who]=false F.health.missing.points=true end
        end
    end
    return copy
end
function D.putPoint(index,expected,base,replace)
    local boundary=F.client.boundary
    if F.safe or F.client.locked() or not pointIndex(index) then return nil,"Recovery unavailable." end
    local ok,why=validate(base)
    if not ok then return nil,why end
    local list=D.points()
    if not list or list[index]~=expected or expected and not replace then
        return nil,"Recovery points changed or unavailable. Reopen to inspect."
    end
    if not S.validate(F.saved) then return nil,"Saved preferences unavailable." end
    local at=F.client.number(time)
    if F.client.locked(boundary) then return nil,F.T("Restricted. Try again out of combat.") end
    if at and (at<1 or at>=1e11 or at%1~=0) then at=nil end
    local nextList={}
    for i,v in pairs(list) do nextList[i]=v end
    nextList[index]={rev=F.revision,prefs=F.copy(F.saved),at=at}
    D.root.recoveryPoints=D.root.recoveryPoints or {}
    D.root.recoveryPoints[F.character]=nextList
    D.published=D.root
    _G.FantasyGlassUIRemastered27DB=D.root
    return true
end
-- A kit contains only per-slot item IDs, observed item levels and condition.
-- Never copy links, equipped actions, names of other characters or macros.
local function plain(t) return type(t)=="table" and not getmetatable(t) end
local function index(n,max) return F.finite(n) and n%1==0 and n>0 and n<=max end
local function validKit(item)
    if not plain(item) or not F.clean(item.name,36) or not plain(item.slots) or not next(item.slots) then return false end
    for k in pairs(item) do if k~="name" and k~="slots" then return false end end
    for n,r in pairs(item.slots) do
        if not index(n,17) or n==4 or not plain(r) or not index(r.id,2147483647) then return false end
        for k in pairs(r) do if k~="id" and k~="level" and k~="wear" then return false end end
        if r.level~=nil and not (F.finite(r.level) and r.level>0 and r.level<100000) then return false end
        if r.wear~=nil and not (F.finite(r.wear) and r.wear>=0 and r.wear<=1) then return false end
    end
    return true
end
local function validKits(t)
    if not plain(t) then return false end
    for i,x in pairs(t) do if not index(i,6) or not validKit(x) then return false end end
    return true
end
function D.importKits(db)
    if not plain(db) then F.health.missing.kits=true return false end
    local out={}
    for who,items in pairs(db) do
        if F.clean(who,164) then
            if validKits(items) then out[who]=F.copy(items)
            else out[who]=false F.health.missing.kits=true end
        else F.health.missing.kits=true end
    end
    return out
end
function D.kits()
    if not D.root then return end
    local db=D.root.kits
    if db==nil then return {},nil end
    if not plain(db) then return end
    local t=db[F.character]
    if t==nil then return {},nil end
    if validKits(t) then return t,t end
end
function D.putKit(i,item,expected,who)
    local ok,why=validate(S.begin())
    if not ok then return nil,why end
    local all,ref=D.kits()
    if who~=F.character or F.safe or F.client.locked() or not all or ref~=expected then return nil,"Kit library changed or unavailable." end
    if not index(i,6) or item~=nil and not validKit(item) or not item and not all[i] then return nil,"Invalid kit." end
    local copy=F.copy(all)
    copy[i]=item and F.copy(item) or nil
    D.root.kits=D.root.kits or {}
    D.root.kits[who]=copy
    D.published=D.root
    _G.FantasyGlassUIRemastered27DB=D.root
    F.runtime.emit("@kits")
    return true
end
function D.putJournal(row,expected)
    local ok,why=validate(S.begin())
    if not ok then return nil,why end
    local journals=D.root.journals
    if journals==nil then journals={} end
    if type(journals)~="table" or journals[F.character]~=expected then return nil,"Journal changed." end
    if not F.journal.valid(row) then return nil,"Check entry limits." end
    journals[F.character]=row
    D.root.journals=journals
    D.published=D.root
    _G.FantasyGlassUIRemastered27DB=D.root
    F.runtime.emit("@journal")
    return true
end
function D.commit(d,kind,collection)
    local boundary=F.client.boundary
    local ok,why=validate(d)
    if not ok then return nil,why end
    local row={}
    if D.row then
        if D.inherited then
            row.undo,row.point,row.safe,row.panels=F.copy(D.row.undo),F.copy(D.row.point),D.row.safe,F.copy(D.row.panels)
        else
            for k,v in pairs(D.row) do row[k]=v end
        end
    end
    row.rev,row.prefs=F.revision+1,S.resolve(d.values)
    if kind=="backup" then
        row.point=F.copy(F.saved)
    elseif kind=="safe" then
        row.safe=d.safe
    else
        row.undo=F.copy(F.saved)
        row.panels=panelsOK(d.panels) and F.copy(d.panels) or nil      -- (one Move, finished: any other commit forgets them)
    end
    if not recordOK(row) then return nil,"Candidate failed validation." end
    local layers
    if kind=="collection" then
        if not F.collections.valid(collection) then return nil,"Collection validation failed." end
        layers=collection
    else layers=F.collections.personal(row.prefs) end
    local capture=F.profiles.capture(row.prefs)
    if F.client.locked(boundary) then return nil,F.T("Restricted. Try again out of combat.") end
    if capture then D.root.revisions[F.character]=capture end
    if layers then D.root.collections=layers end
    F.collections.pending=nil
    -- One replacement per character. The previous record and the legacy root stay untouched.
    D.root.characters[F.character]=row
    _G.FantasyGlassUIRemastered27DB=D.root
    D.inherited,D.origin,D.baseline=nil,nil,F.copy(row.prefs)
    D.published,D.row,F.revision,F.saved=D.root,row,row.rev,F.copy(row.prefs)
    if kind=="safe" then F.safe=row.safe end
    S.refresh()
    return true,"Character revision "..row.rev
end
function D.checkpoint() return D.commit(S.begin(),"backup") end
function D.from(source)
    local d=S.begin()
    local values,msg
    if source=="legacy" then
        values,msg=D.legacy()
        if not values then return nil,msg end
        if values.font then values.font=math.max(values.font,F.saved.font) end
    elseif D.row and (source=="undo" or source=="point") then
        values=D.row[source]
    end
    if not values or not S.validate(values) then return nil,"No usable "..source.." yet." end
    if source=="legacy" then
        for k,v in pairs(values) do d.values[k]=v end
    else
        -- Missing keys predate this generation. A legacy checkpoint must
        -- never reset later choices to their defaults.
        for k,v in pairs(values) do d.values[k]=v end
        if values.experience==nil then
            for k in pairs(S.experienceFields) do
                if values[k]~=nil and values[k]~=d.base[k] then d.values.experience="Custom" break end
            end
        end
    end
    return d,msg
end
function D.undo()
    local d,why=D.from("undo")
    if not d then return nil,why end
    -- (one Move, finished) after a Move: the 16.x panels go back too, and their places now go with this undo, so undo
    -- again brings the Move back whole.
    local back,c=D.row and D.row.panels,panelCore()
    if back and c then
        local ok,now=pcall(c.PanelPlaces17,c)
        if ok and panelsOK(now) then d.panels=now end
    end
    local ok,msg=D.commit(d,"undo")
    if ok and back and c then pcall(c.RestorePanels17,c,back,"putting the panels back") end
    return ok,msg
end
