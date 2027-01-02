local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local U,C,L,R=F.ui,F.client,F.layout,F.runtime
local G={}
F.group=G
local rank={TANK=1,HEALER=2,DAMAGER=3}
function G.duty(rows,low)
    local result={}
    local grouped={{},{},{},{}}
    for _,row in ipairs(rows) do
        local t=grouped[rank[row.role] or 4]
        t[#t+1]=row
    end
    for i,members in ipairs(grouped) do
        local stats=G.band(members,low)
        stats.rows=members
        result[i]=stats
    end
    return result
end
function G.order(list,mode,role)
    if mode~="Role" then return list end
    local keys,index={},{}
    for i,unit in ipairs(list) do
        local value
        if role then value=role[unit] else value=C.get(UnitGroupRolesAssigned,unit) end
        keys[unit],index[unit]=rank[value] or 4,i
    end
    table.sort(list,function(a,b)
        return keys[a]<keys[b] or keys[a]==keys[b] and index[a]<index[b]
    end)
    return list
end
-- Average the readable health fractions of living members equally.
-- A missing member still occupies a slot and never contributes zero HP.
function G.band(rows,low,reuse)
    local b=reuse or {}
    b.count,b.known,b.low,b.unknown,b.offline,b.dead,b.total=#rows,0,0,0,0,0,0
    b.lowest,b.mean=nil,nil
    for _,r in ipairs(rows) do
        if r.state=="Offline" then b.offline=b.offline+1
        elseif r.state=="Dead" then b.dead=b.dead+1
        elseif F.finite(r.hp) and r.hp>=0 and r.hp<=1 then
            b.known=b.known+1
            b.total=b.total+r.hp
            b.lowest=math.min(b.lowest or 1,r.hp)
            if low>0 and r.hp<=low/100 then b.low=b.low+1 end
        else b.unknown=b.unknown+1 end
    end
    if b.known>0 then b.mean=b.total/b.known end
    return b
end
function G.bandText(b,mode,low)
    if mode=="Off" then return "" end
    if b.known==0 or mode=="Low count" and low==0 then return "—" end
    local value=mode=="Low count" and (b.low.."!") or (math.floor((mode=="Lowest" and b.lowest or b.mean)*100+.5).."%")
    return value..(b.known<b.count and "*" or "")
end
function G.subgroup(i)
    if type(GetRaidRosterInfo)~="function" then return end
    local ok,_,_,n=pcall(GetRaidRosterInfo,i)
    if ok and not C.hidden(n) and F.finite(n) and n>=1 and n<=8 and n%1==0 then return n end
end
-- Stable indices keep each token's card independent from its display position.
function G.formation(n,mode,groups,roles,rect)
    local order,positions,weights={},{},{}
    for i=1,n do
        order[i]=i
        if mode=="Role" then weights[i]=rank[roles[i]] or 4
        elseif mode=="Group" or mode=="Bands" then weights[i]=groups[i] or 9
        else weights[i]=1 end
    end
    table.sort(order,function(a,b)
        return weights[a]<weights[b] or weights[a]==weights[b] and a<b
    end)
    if rect then
        local row,col=-1,0
        for pos,i in ipairs(order) do
            local x,y
            if rect.bands then
                if pos==1 or groups[i]~=groups[order[pos-1]] then row,col=row+1,0 end
                x,y=rect.gutter+col*(rect.width+6),row*(rect.height+10)
                col=col+1
            else
                x,y=((pos-1)%rect.columns)*(rect.width+6),math.floor((pos-1)/rect.columns)*(rect.height+6)
            end
            positions[i]={x=x,y=y}
        end
    end
    return order,positions
end
local marks={"Star","Circle","Diamond","Triangle","Moon","Square","Cross","Skull"}
function G.marker(unit)
    local id=C.number(GetRaidTargetIndex,unit)
    if id and id>=1 and id<=8 and id%1==0 then return marks[id] end
end
function G.petToken(u)
    if u=="player" then return "pet" end
    return "partypet"..u:sub(6)
end
-- Only a checked false means out of range. No range test grants an action.
local function range(unit)
    if type(UnitInRange)~="function" or unit=="player" then return end
    local ok,inside,checked=pcall(UnitInRange,unit)
    if not ok or C.hidden(inside) or C.hidden(checked) or checked~=true then return end
    if inside==false then return "Far" end
end
local checks={ready="Ready",notready="Not ready",waiting="Waiting"}
local icons={Low="low",Aggro="aggro",Far="far",Dead="dead",Offline="offline",Waiting="waiting",["Not ready"]="refused"}
function G.alertArt(icon,condition,visible)
    local key=icons[condition]
    if key and visible then
        if icon.key~=key then
            if icon:SetTexture("Interface\\AddOns\\FantasyGlassUI\\Alerts\\"..key)==false then
                icon.key=nil icon:Hide() return
            end
            icon.key=key
        end
        icon:Show()
        return true
    end
    icon:Hide()
end
function G.observe(unit,m)
    m.ready=checks[C.get(GetReadyCheckStatus,unit)]
    m.aggro=C.number(UnitThreatSituation,unit)==3
    m.far=range(unit)=="Far"
    return m
end
function G.alert(m,v)
    if not v.alertMode or v.alertMode=="Off" then return end
    if m.state then return m.state end
    local low=m.hp and v.low>0 and m.hp<=v.low/100
    local check=(m.ready=="Not ready" or m.ready=="Waiting") and m.ready
    if v.alertMode=="Ready" and check then return check end
    if v.alertMode=="Threat" and m.aggro then return "Aggro" end
    if low then return "Low" end
    if m.aggro then return "Aggro" end
    if check then return check end
    if v.alertRange and m.far then return "Far" end
end
function G.status(unit,priority)
    priority=priority or F.current.groupSignal
    if priority=="Health" then return F.vitality.healthText(F.units.read(unit),F.current.low) end
    local ready=checks[C.get(GetReadyCheckStatus,unit)]
    if priority=="Ready" and ready then return F.T(ready) end
    local parts={}
    if priority=="Markers" then
        local mark=G.marker(unit)
        if mark then parts[#parts+1]=mark end
    elseif priority=="Healers" and C.get(UnitGroupRolesAssigned,unit)=="HEALER" then
        local power,cap=C.number(UnitPower,unit),C.number(UnitPowerMax,unit)
        if power and cap and power>=0 and cap>0 and power<=cap then
            parts[#parts+1]=F.T("Power").." "..math.floor(100*power/cap+.5).."%"
        end
    end
    if C.get(UnitIsUnit,unit,"target")==true then parts[#parts+1]="Target" end
    if C.get(UnitIsUnit,unit,"focus")==true then parts[#parts+1]="Focus" end
    if ready then parts[#parts+1]=ready end
    local threat=C.number(UnitThreatSituation,unit)
    if threat==3 then parts[#parts+1]="Aggro" elseif threat==2 then parts[#parts+1]="Tanking" end
    local distance=range(unit)
    if distance then parts[#parts+1]=distance end
    for i=1,#parts do parts[i]=F.T(parts[i]) end
    return table.concat(parts,"  /  ")
end
local function foot(f,key,y,w,h,size,s)
    local label=f[key]
    if not label then label=U.label(f,0,0,1,1,"",size) f[key]=label end
    -- (17.0 in Fantasy Glass UI: card polish) the status lines start and end with the row's bar (12 px in)
    label:SetSize(w-24,h)
    L.place(label,f,12,y)
    label:SetTextColor(unpack(s.light))
    label:SetText("")
    U.font(label,size)
    label:Show()
end
function G.format(f,v,w,body,kind,style)
    f.groupKind,f.groupState=kind,nil
    f.alertData,f.alertKey=nil,nil
    if f.badge then f.badge:Hide() end
    if f.detail then f.detail:Hide() f.detail:SetText("") end
    if f.petRow then f.petRow:Hide() f.petRow:SetText("") end
    if f.statusWell then f.statusWell:Hide() end
    f.cueUnit=nil                                     -- (17.0 in Fantasy Glass UI: group cues) drawn again on the next reading
    if G.statusFormat then G.statusFormat(f,kind,style or kind and F.style.forView(v)) end   -- (17.0 in Fantasy Glass UI: member status)
    if not kind then return G.clearCue(f) end
    local _,line,size=L.groupMetrics(v)
    local s=style or F.style.forView(v)
    local height=body
    if v.groupDetail then
        foot(f,"detail",height,w,line,size,s)
        if v.alertMode~="Off" then
            f.alertData={}
            f.badge=f.badge or f:CreateTexture(nil,"ARTWORK")
            f.badge:SetSize(line-2,line-2)
            L.place(f.badge,f,6,height+1)
            f.badge:Hide()
            f.alertArt=s.rims
            f.alertY,f.alertWidth,f.alertLine=height,w,line
        end
        height=height+line
    end
    if kind=="Party" and v.partyPets then
        foot(f,"petRow",height,w,line,size,s)
        height=height+line
    end
    f:SetHeight(height)
    f.base:SetHeight(height)
    G.cueLayout(f,w,height)                           -- (17.0 in Fantasy Glass UI: group cues) the border to the card's size
    if f.sleek and height>body then
        f.statusWell=f.statusWell or U.rect(f,3,body,w-6,height-body,s.bg,"BACKGROUND")
        L.place(f.statusWell,f,3,body)
        f.statusWell:SetSize(w-6,height-body)
        U.paint(f.statusWell,s.bg,.84)
        f.statusWell:Show()
    end
end
local function applyAlert(f,unit)
    local v=F.current
    local data=f.alertData
    local key=G.alert(data,v)
    if key~=f.alertKey then
        local art=G.alertArt(f.badge,key,f.alertArt)
        local indent=art and f.alertLine+9 or 12
        f.detail:SetWidth(f.alertWidth-indent-12)
        L.place(f.detail,f,indent,f.alertY)
        f.alertKey=key
    end
    local text=key and ("!  "..F.T(key)) or (v.groupSignal=="Health" and F.vitality.healthText(data,v.low) or G.status(unit))
    if f.detail:GetText()~=text then f.detail:SetText(text) end
end
function G.updateAlert(f,unit,m)
    local data=f.alertData
    if not data or not unit then return end
    data.hp,data.state=m.hp,m.state
    if not data.observed then G.observe(unit,data) data.observed=true end
    applyAlert(f,unit)
end
function G.refresh(f,unit,identity)
    if not f or not f.groupKind or not f:IsShown() or not identity and not f:IsVisible() then return end
    if f.alertData then
        G.observe(unit,f.alertData)
        f.alertData.observed=true
        applyAlert(f,unit)
    elseif f.detail and f.detail:IsShown() and F.current.groupSignal~="Health" then
        local text=f.groupState and F.T(f.groupState) or G.status(unit)
        if f.detail:GetText()~=text then f.detail:SetText(text) end
        if not f.groupState and C.get(f.detail.IsTruncated,f.detail)==true then
            local ready=checks[C.get(GetReadyCheckStatus,unit)]
            local first=text:match("^[^/]+")
            if F.current.groupSignal=="Standard" then first=ready and F.T(ready) or first end
            f.detail:SetText(first or "")
        end
    end
    if f.petRow and f.petRow:IsShown() then
        local pet=G.petToken(unit)
        local name=C.get(UnitExists,pet)==true and C.get(UnitName,pet)
        local value=""
        if F.clean(name,128) then
            local m=F.units.read(pet)
            value=F.T("Pet").."   "..F.vitality.label(m,"Percent").."   "..name
        end
        if f.petRow:GetText()~=value then f.petRow:SetText(value) end
    end
end
-- A single low frequency observer covers range changes with no unit event.
-- Raid scans are staggered in four slices. No timer is retained while disabled.
local function sweep(part)
    local v=F.current
    if v.groupSignal=="Health" and v.alertMode=="Off" and not v.partyPets then return end
    if v.hud and v.party then
        for _,u in ipairs(F.units.partyOrder or {}) do G.refresh(F.units.party[u],u) end
    end
    if v.raid and v.groupDetail then
        for i=part or 1,F.raid.count or 0,part and 4 or 1 do
            local card=F.raid.cells[i]
            if card then G.refresh(card,card.raidToken) end   -- (17.0 in Fantasy Glass UI: clickable frames) a slot may wait for its button
        end
    end
end
G.sweep=sweep
R.register("GroupStatus",{world=true,
    wanted=function()
        local v=F.current
        local status=v.groupDetail and (v.groupSignal~="Health" or v.alertMode~="Off")
        return v.hud and v.party and (status or v.partyPets) or v.raid and status
    end,
    start=function(o)
        local part=1
        -- (17.0 speed) on the shared ticker; a failed sweep stops the owner, as before
        R.every("GroupStatus",.25,function()
            sweep(part)
            part=part%4+1
        end,o)
        -- A threat notification normally identifies just one slot. Collapse
        -- duplicates into one batch. A global event still requires a full sweep.
        local dirty,full={},false
        local function flush()
            if full then
                full=false
                for u in pairs(dirty) do dirty[u]=nil end
                sweep()
                return
            end
            for u in pairs(dirty) do
                dirty[u]=nil
                local i=F.raid.tokens[u]
                local card=i and F.raid.cells[i] or F.units.party[u]
                if card and (i and i<=F.raid.count and not F.raid.pending or not i and card.eligible) then
                    G.refresh(card,u)
                end
            end
        end
        local function changed(event,u)
            if event=="UNIT_THREAT_SITUATION_UPDATE" and not full then
                if C.hidden(u) then return end
                if type(u)=="string" then
                    local i=F.raid.tokens[u]
                    local card=F.units.party[u]
                    if not (i and i<=(F.raid.count or 0) or card and card.eligible) then return end
                    dirty[u]=true
                else full=true end
            else full=true end
            if not R.schedule(o,"refresh",2,flush) then flush() end
        end
        for _,event in ipairs({"PLAYER_TARGET_CHANGED","PLAYER_FOCUS_CHANGED","READY_CHECK",
            "RAID_TARGET_UPDATE","READY_CHECK_CONFIRM","READY_CHECK_FINISHED","UNIT_PET","UNIT_THREAT_SITUATION_UPDATE"}) do
            R.on(o,event,changed)
        end
    end,
    stop=function() R.quiet("GroupStatus") end})
-- (17.0 in Fantasy Glass UI: range fade) Members you can't reach fade to rangeAlpha %, so a healer sees at a glance
-- who is too far away. Only a checked "not in range" fades; a secret answer is never compared: it goes to the
-- game's own SetAlphaFromBoolean where the client has it, or the card stays at full opacity. The player's own row,
-- dead and offline rows never fade. Only 17.0's own plain cards change: a protected (secure) frame is never touched,
-- so this works in a fight. Information only.
function G.fadeAlpha(v)
    local a=v and v.rangeAlpha
    if C.hidden(a) or not F.finite(a) or a<10 or a>90 then return .45 end
    return a/100
end
local function setAlpha(f,a)
    local rest=F.rest and F.rest.factor(f) or 1       -- (17.0 in Fantasy Glass UI: quiet when idle) the two multiply
    if f.rangeAlpha~=a or f.restShown~=rest then f:SetAlpha(a*rest) f.rangeAlpha=a f.restShown=rest end
end
local function secure(f)
    local fn=f.IsProtected
    return C.hidden(fn) or type(fn)=="function" and C.get(fn,f)~=false
end
function G.fade(f,unit,v)
    if not f or secure(f) then return end
    v=v or F.current
    local mode=v and v.rangeFade
    local wanted=mode=="All" or mode=="Party and raid" and f.groupKind~=nil
    if not wanted or type(unit)~="string" or unit=="player" or f.groupState
        or C.get(UnitIsUnit,unit,"player")==true or C.get(UnitIsConnected,unit)==false
        or C.get(UnitIsDeadOrGhost,unit)==true or type(UnitInRange)~="function" then
        return setAlpha(f,1)
    end
    local faded=G.fadeAlpha(v)
    local ok,inside,checked=pcall(UnitInRange,unit)
    if not ok then return setAlpha(f,1) end
    if C.hidden(inside) or C.hidden(checked) then
        f.rangeAlpha=nil
        local fn=f.SetAlphaFromBoolean
        local rest=F.rest and F.rest.factor(f) or 1   -- (17.0 in Fantasy Glass UI: quiet when idle) both ends multiply
        if C.hidden(fn) or type(fn)~="function" or not pcall(fn,f,inside,rest,faded*rest) then setAlpha(f,1) else f.restShown=rest end
        return
    end
    setAlpha(f,(checked==true and inside==false) and faded or 1)
end
-- Every card once; reset puts them all back to full opacity.
function G.fadeAll(reset)
    local v=F.current
    local off={rangeFade="Off"}
    local use=reset and off or v
    local units=F.units
    if units then
        for u,card in pairs(units.party or {}) do
            if card.rangeAlpha~=1 or card.eligible then G.fade(card,u,(card.eligible and card:IsShown()) and use or off) end
        end
        local t=units.cards and units.cards.target
        if t then G.fade(t,"target",use) end
    end
    local raid=F.raid
    if raid and raid.cells then
        -- (17.0 in Fantasy Glass UI: clickable party and raid frames) every card (raid.all), in use when it is its token's cell
        for i,card in ipairs(raid.all or raid.cells) do
            local at=raid.all and raid.tokens[card.raidToken] or i
            if at and at<=(raid.count or 0) and raid.cells[at]==card and card:IsShown() then G.fade(card,card.raidToken,use)
            elseif card.rangeAlpha~=1 then G.fade(card,card.raidToken,off) end
        end
    end
end
local function fadeUnit(_,u)
    if C.hidden(u) or type(u)~="string" then return end
    local units,raid=F.units,F.raid
    local i=raid and raid.tokens and raid.tokens[u]
    if i and i<=(raid.count or 0) then G.fade(raid.cells[i],u) end
    local card=units and units.party and units.party[u]
    if card and card.eligible then G.fade(card,u) end
    if u=="target" and units and units.cards and units.cards.target then G.fade(units.cards.target,u) end
end
R.register("GroupRange",{world=true,
    wanted=function()
        local v=F.current
        return (v.rangeFade=="Party and raid" or v.rangeFade=="All") and (v.hud or v.raid) and true or false
    end,
    start=function(o)
        -- (17.0 speed) on the shared ticker; a failed sweep stops the owner, as before
        local function tick() R.every("GroupRange",.3,function() G.fadeAll() end,o) end
        -- A throttled sweep only while a group exists; the game's own range event covers the moments between.
        local function roster()
            local grouped=C.get(IsInGroup)==true or C.get(IsInRaid)==true
            if grouped then tick() G.fadeAll() else R.quiet("GroupRange") G.fadeAll(true) end
        end
        for _,event in ipairs({"GROUP_ROSTER_UPDATE","PLAYER_ENTERING_WORLD","@settings"}) do R.on(o,event,roster) end
        R.on(o,"UNIT_IN_RANGE_UPDATE",fadeUnit)
        R.on(o,"PLAYER_TARGET_CHANGED",function() fadeUnit(nil,"target") end)
        roster()
    end,
    stop=function()
        R.quiet("GroupRange")
        G.fadeAll(true)
    end})
-- (end range fade)
-- (17.0 in Fantasy Glass UI: group cues) Two cues on party rows and raid cells, both Off by default. dispelCue: a border
-- in the debuff type's colour (Units.effectInk: Magic, Curse, Poison, Disease, Bleed) on a member who carries a debuff
-- the player's own class and spec can remove right now. aggroCue: a red edge along the top while a member holds threat
-- on any enemy (UnitThreatSituation 2-3), a softer amber one at 1 (about to). Together the dispel colour keeps the
-- border and the aggro edge moves just inside its top line. Drawn on 17.0's own plain cards, never on a secure frame,
-- so they follow in a fight; the card's range fade dims them with it. Information only: nothing is cast.
-- What the player can remove: the class's dispel spells below that the spell book says are known (Encounter.lua
-- E.knows), each with the types it removes (classic= where a spell of the same id removes more on WoW: Forever), read
-- again when spells, talents or the spec change. Where the client offers it, the game's own "removable by me" filter
-- (HARMFUL|RAID) chooses the debuffs first. A secret type is never compared: its colour comes from the game
-- (C_UnitAuras.GetAuraDispelTypeColor through a colour curve that is clear for types the player can't remove); a
-- secret threat shows nothing.
G.dispelSpells={
    PRIEST={{527,"Magic"},{988,"Magic"},{32375,"Magic"},{390632,"Disease"},{213634,"Disease"},{528,"Disease"},{552,"Disease"}},
    PALADIN={{4987,"Magic",classic="Magic Poison Disease"},{393024,"Poison Disease"},{213644,"Poison Disease"},{1152,"Poison Disease"}},
    SHAMAN={{77130,"Magic"},{383016,"Curse"},{51886,"Curse"},{526,"Poison"},{2870,"Disease"},{383013,"Poison"}},
    DRUID={{88423,"Magic"},{392378,"Curse Poison"},{2782,"Curse Poison",classic="Curse"},{8946,"Poison"},{2893,"Poison"}},
    MAGE={{475,"Curse"}},                                          -- Remove Curse (Remove Lesser Curse)
    MONK={{115450,"Magic"},{388874,"Poison Disease"},{218164,"Poison Disease"}},
    EVOKER={{360823,"Magic Poison"},{365585,"Poison"},{374251,"Poison Curse Disease Bleed"}},
    WARLOCK={{89808,"Magic"},{19505,"Magic"},{19731,"Magic"},{19734,"Magic"},{19736,"Magic"}},   -- the imp's Singe Magic, the Felhunter's Devour Magic
}
-- The game's dispel type numbers, for its colour curve. Points for every number up to 12 keep a step curve from
-- lending one type's colour to the next.
local dispelIndex={Magic=1,Curse=2,Disease=3,Poison=4,Bleed=11}
local hardInk,softInk={1,.22,.18,1},{1,.64,.22,.7}
function G.forgetDispels() G.canDispel,G.dispelCurve=nil,nil end
function G.dispellable()
    if G.canDispel then return G.canDispel end
    local can={}
    G.canDispel=can
    local ok,_,class=pcall(UnitClass,"player")
    local knows=F.encounter and F.encounter.knows
    if not ok or C.hidden(class) or type(class)~="string" or type(knows)~="function" then return can end
    local classic=not C.retail()
    for _,row in ipairs(G.dispelSpells[class] or {}) do
        if knows(row[1]) then
            for kind in ((classic and row.classic) or row[2]):gmatch("%a+") do can[kind]=true end
        end
    end
    return can
end
local function ink(kind)
    local t=F.units and F.units.effectInk
    return t and t[kind] or {.59,.94,1}
end
-- The game's colour for a type, clear for every type the player can't remove. false when the client has no curves.
local function curve()
    if G.dispelCurve==nil then
        G.dispelCurve=false
        local make=C.method(rawget(_G,"C_CurveUtil"),"CreateColorCurve")
        local colour=rawget(_G,"CreateColor")
        if make and type(colour)=="function" then
            local can=G.dispellable()
            pcall(function()
                local c=make()
                local step=rawget(_G,"Enum") and Enum.LuaCurveType and Enum.LuaCurveType.Step
                if c.SetType and step then c:SetType(step) end
                local byIndex={}
                for kind,i in pairs(dispelIndex) do byIndex[i]=kind end
                for i=0,12 do
                    local kind=byIndex[i]
                    local t=kind and ink(kind) or {0,0,0}
                    c:AddPoint(i,colour(t[1],t[2],t[3],kind and can[kind] and 1 or 0))
                end
                G.dispelCurve=c
            end)
        end
    end
    return G.dispelCurve or nil
end
local function auraParts(a) return a.dispelName,a.auraInstanceID end
-- A removable type by name, or (nil, id) for a debuff the game calls removable whose type is secret.
function G.dispelOf(unit)
    local can=G.dispellable()
    if next(can)==nil then return end
    local query=C.method(rawget(_G,"C_UnitAuras"),"GetAuraDataByIndex")
    if not query then return end
    local filter=G.raidFilter==false and "HARMFUL" or "HARMFUL|RAID"
    local i=1
    while i<=40 do
        local ok,aura=pcall(query,unit,i,filter)
        if not ok and i==1 and filter~="HARMFUL" then
            G.raidFilter,filter=false,"HARMFUL"            -- this client refuses the filter: every debuff, the table decides
            ok,aura=pcall(query,unit,i,filter)
        end
        if not ok or C.hidden(aura) or type(aura)~="table" then return end
        local read,kind,id=pcall(auraParts,aura)
        if read then
            if C.hidden(kind) then
                if filter=="HARMFUL|RAID" and type(id)~="nil" then return nil,id,true end
            elseif type(kind)=="string" and can[kind] then return kind end
        end
        i=i+1
    end
end
local function edges(f)
    if f.cueRim then return f.cueRim end
    local rim={}
    for i=1,4 do
        local t=f:CreateTexture(nil,"OVERLAY")
        t:SetColorTexture(1,1,1,1)
        t:Hide()
        rim[i]=t
    end
    f.cueRim=rim
    f.cueEdge=f:CreateTexture(nil,"OVERLAY")
    f.cueEdge:SetColorTexture(1,1,1,1)
    f.cueEdge:Hide()
    if f.cueW then G.cueLayout(f,f.cueW,f.cueH) end
    return rim
end
local function put(t,f,x,y,w,h)
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT",f,"TOPLEFT",x,-y)
    t:SetSize(math.max(1,w),math.max(1,h))
end
-- The border's four lines (top, bottom, left, right) and the aggro edge, to the card's size. G.format calls it.
function G.cueLayout(f,w,h)
    if C.hidden(w) or C.hidden(h) or not F.finite(w) or not F.finite(h) then return end
    f.cueW,f.cueH=w,h
    local rim=f.cueRim
    if not rim then return end
    put(rim[1],f,0,0,w,2) put(rim[2],f,0,h-2,w,2)
    put(rim[3],f,0,0,2,h) put(rim[4],f,w-2,0,2,h)
    local inner=rim[1]:IsShown()
    put(f.cueEdge,f,inner and 2 or 0,inner and 2 or 0,inner and w-4 or w,inner and 2 or 3)
end
local function clear(f)
    f.cueUnit=nil                                     -- the next reading looks again
    if f.cueRim then for _,t in ipairs(f.cueRim) do t:Hide() end end
    if f.cueEdge then f.cueEdge:Hide() end
end
G.clearCue=clear
local function paintRim(rim,kind,unit,id)
    if kind then
        local c=ink(kind)
        for _,t in ipairs(rim) do t:SetVertexColor(c[1],c[2],c[3],1) end
        return true
    end
    local get=C.method(rawget(_G,"C_UnitAuras"),"GetAuraDispelTypeColor")
    local c=get and curve()
    if not c then return false end
    -- The colour may be secret: straight to the textures, never looked at.
    return pcall(function()
        local colour=get(unit,id,c)
        for _,t in ipairs(rim) do t:SetVertexColor(colour:GetRGBA()) end
    end)
end
function G.cue(f,unit,v)
    if not f or not f.groupKind then return end
    v=v or F.current
    if secure(f) then return end
    local dispel=v and v.dispelCue==true
    local aggro=v and v.aggroCue==true
    if not (dispel or aggro) or type(unit)~="string" or f.groupState or C.get(UnitIsDeadOrGhost,unit)==true
        or C.get(UnitIsConnected,unit)==false then
        return clear(f)
    end
    local rim=edges(f)
    local kind,id,hidden
    if dispel then kind,id,hidden=G.dispelOf(unit) end
    local bordered=(kind or hidden) and paintRim(rim,kind,unit,id)
    for _,t in ipairs(rim) do if bordered then t:Show() else t:Hide() end end
    local status
    if aggro then
        local ok,s=pcall(UnitThreatSituation,unit)
        if ok and not C.hidden(s) and F.finite(s) then status=s end
    end
    local e=f.cueEdge
    if status and status>=1 then
        local c=status>=2 and hardInk or softInk
        e:SetVertexColor(c[1],c[2],c[3],c[4])
        e:Show()
    else e:Hide() end
    if f.cueW then G.cueLayout(f,f.cueW,f.cueH) end
end
-- (17.0 in Fantasy Glass UI: designer cues and test mode) The cues on a sample member (the designer's preview and
-- /fgui preview frames), drawn with the live cue's own border and edge: kind, a debuff type for the dispel border (while
-- dispelCue is on); threat, a threat level 0-3 for the aggro edge (while aggroCue is on). No game data is read.
function G.cueSample(f,v,kind,threat)
    if not f or secure(f) then return end
    local dispel=type(v)=="table" and v.dispelCue==true and type(kind)=="string"
    local aggro=type(v)=="table" and v.aggroCue==true and F.finite(threat) and threat>=1
    if not dispel and not aggro then return clear(f) end
    local rim=edges(f)
    if dispel then paintRim(rim,kind) end
    for _,t in ipairs(rim) do if dispel then t:Show() else t:Hide() end end
    if aggro then
        local c=threat>=2 and hardInk or softInk
        f.cueEdge:SetVertexColor(c[1],c[2],c[3],c[4])
        f.cueEdge:Show()
    else f.cueEdge:Hide() end
    if f.cueW then G.cueLayout(f,f.cueW,f.cueH) end
end
-- (end designer cues and test mode)
-- Every shown party row and every raid cell inside the roster; reset clears them all.
function G.cueAll(reset)
    local off={}
    local v=reset and off or F.current
    local units=F.units
    for u,card in pairs(units and units.party or {}) do
        if card.eligible and card:IsShown() then G.cue(card,u,v) else clear(card) end
    end
    local raid=F.raid
    -- (17.0 in Fantasy Glass UI: clickable party and raid frames) every card (raid.all), in use when it is its token's cell
    for i,card in ipairs(raid and (raid.all or raid.cells) or {}) do
        local at=raid.all and raid.tokens[card.raidToken] or i
        if at and at<=(raid.count or 0) and raid.cells[at]==card and card:IsShown() then G.cue(card,card.raidToken,v) else clear(card) end
    end
end
-- A new reading (Units.draw): the cheap path, only when the member or their state changed since the last cue.
function G.cueDraw(f,unit)
    local v=F.current
    if not (v.dispelCue or v.aggroCue) then
        if f.cueUnit then f.cueUnit=nil clear(f) end
        return
    end
    if f.cueUnit==unit and f.cueState==f.groupState then return end
    f.cueUnit,f.cueState=unit,f.groupState
    G.cue(f,unit,v)
end
local function cueUnit(_,u)
    if C.hidden(u) or type(u)~="string" then return end
    local units,raid=F.units,F.raid
    local i=raid and raid.tokens and raid.tokens[u]
    if i and i<=(raid.count or 0) and raid.cells[i] and raid.cells[i]:IsShown() then G.cue(raid.cells[i],u) end
    local card=units and units.party and units.party[u]
    if card and card.eligible and card:IsShown() then G.cue(card,u) end
end
R.register("GroupCues",{world=true,
    wanted=function()
        local v=F.current
        return (v.dispelCue==true or v.aggroCue==true) and (v.hud and v.party or v.raid) and true or false
    end,
    start=function(o)
        local function all() if not R.schedule(o,"cues",2,G.cueAll) then G.cueAll() end end
        local function spells(_,u)
            if C.hidden(u) or u~=nil and u~="player" then return end
            G.forgetDispels()
            all()
        end
        for _,event in ipairs({"GROUP_ROSTER_UPDATE","PLAYER_ENTERING_WORLD","@settings","@raidBounds","UNIT_THREAT_LIST_UPDATE",
            "PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED"}) do R.on(o,event,all) end
        for _,event in ipairs({"SPELLS_CHANGED","PLAYER_SPECIALIZATION_CHANGED","PLAYER_TALENT_UPDATE","TRAIT_CONFIG_UPDATED","UNIT_PET"}) do
            R.on(o,event,spells)
        end
        local readers={}
        R.on(o,"UNIT_AURA",function(ev,u)
            if not F.current.dispelCue or C.hidden(u) or type(u)~="string" then return end
            local read=readers[u]
            if not read then read=function() cueUnit(ev,u) end readers[u]=read end
            if not R.schedule(o,"cue/"..u,1,read) then read() end
        end)
        R.on(o,"UNIT_THREAT_SITUATION_UPDATE",function(ev,u)
            if not F.current.aggroCue then return end
            if C.hidden(u) or type(u)~="string" then return all() end
            -- (17.0 speed) the same per-unit pass as UNIT_AURA: aura and threat bursts redraw the marks once a frame
            local read=readers[u]
            if not read then read=function() cueUnit(ev,u) end readers[u]=read end
            if not R.mark(o,u,"cue",read) then read() end
        end)
        G.forgetDispels()
        G.cueAll()
    end,
    stop=function()
        G.cueAll(true)
        local units=F.units
        for _,card in pairs(units and units.party or {}) do card.cueUnit=nil end
        for _,card in ipairs(F.raid and (F.raid.all or F.raid.cells) or {}) do card.cueUnit=nil end
    end})
-- (end group cues)
-- (17.0 in Fantasy Glass UI: member status) What every raid frame shows, on party rows and raid cells: an incoming
-- resurrection (UnitHasIncomingResurrection), an incoming summon (C_IncomingSummon: pending, accepted, declined), another
-- phase, shard, War Mode or instance group (UnitPhaseReason, UnitInOtherParty), away or busy (UnitIsAFK, UnitIsDND), as
-- one small game icon at the start of the name line, most pressing first: resurrection and summon, then phase, then
-- away. The leader's crown or an assistant's mark (UnitIsGroupLeader, UnitIsGroupAssistant) has its own small spot just
-- before it, in the design's accent. The name gives way to them as it does to the role emblem (Vitality.lua V.fitName),
-- and keeps a few letters: the crown is dropped first, then the icon, when the line is too short. So nothing lies over
-- the name, value or cue, and the cue border and aggro edge along the card's rim stay clear. f.statusReason holds a
-- short reason in words (for a tooltip, where a card has one). groupStatus (on) turns it all off. Each function is
-- looked up as the client offers it; a secret answer is never compared: it shows nothing (SetShown takes no secret,
-- and a hidden-by-alpha icon would still push the name). Drawn on 17.0's own plain cards, never a secure frame.
-- Information only.
local statusArt={
    res="raidframe-icon-rez",
    pending="raidframe-icon-summonpending",accepted="raidframe-icon-summonaccepted",declined="raidframe-icon-summondeclined",
    phase="raidframe-icon-phasing",away="friends-status-away",busy="friends-status-busy",
}
local crownFile={leader="Interface\\GroupFrame\\UI-Group-LeaderIcon",assist="Interface\\GroupFrame\\UI-Group-AssistantIcon"}
local summonWords={"Summon pending","Summon accepted","Summon declined"}
local phaseWords={Phasing="In another phase",Sharding="On another shard",WarMode="War Mode differs",
    ChromieTime="In another timeline",TimerunningHwt="In another world tier",RuleSet="Under other rules"}
local function yes(fn,unit) return C.get(fn,unit)==true end
local function enumName(kind,value)
    local e=rawget(_G,"Enum")
    local t=type(e)=="table" and e[kind]
    if type(t)~="table" or type(value)~="number" then return end
    for name,v in pairs(t) do if v==value then return name end end
end
-- The status icon's key and reason, and the crown's key, for a member; state: "Offline", "Dead" or nil.
function G.memberStatus(unit,state)
    local key,reason
    if yes(UnitHasIncomingResurrection,unit) then key,reason="res","Resurrection incoming" end
    local summon=rawget(_G,"C_IncomingSummon")
    if not key and yes(C.method(summon,"HasIncomingSummon"),unit) then
        local kind=enumName("SummonStatus",C.number(C.method(summon,"IncomingSummonStatus"),unit))
        local i=kind=="Pending" and 1 or kind=="Accepted" and 2 or kind=="Declined" and 3
        if i then key,reason=({"pending","accepted","declined"})[i],summonWords[i] end
    end
    if not key and state~="Offline" then
        local why=C.number(UnitPhaseReason,unit)
        if why then key,reason="phase",phaseWords[enumName("PhaseReason",why) or "Phasing"] or "In another phase"
        elseif yes(UnitInOtherParty,unit) then key,reason="phase","In another group"
        elseif yes(UnitIsAFK,unit) then key,reason="away","Away"
        elseif yes(UnitIsDND,unit) then key,reason="busy","Busy" end
    end
    local crown
    if yes(UnitIsGroupLeader,unit) then crown="leader" elseif yes(UnitIsGroupAssistant,unit) then crown="assist" end
    return key,reason,crown
end
-- The slot's size for this card's name line (G.format); nil where the card has no room or no name line.
function G.statusFormat(f,kind,style)
    f.statusSlot,f.statusInset,f.statusKey,f.statusCrownKey,f.statusReason,f.statusUnit=nil,0,nil,nil,nil,nil
    if f.statusIcon then f.statusIcon:Hide() end
    if f.statusCrown then f.statusCrown:Hide() end
    if not kind or f.mirrorText or not f.labelTop or not f.labelHeight then return end
    local h,top=f.labelHeight,f.labelTop
    local size=math.min(h-4,18)
    local y=top+math.floor((h-size)/2)
    if y<5 then size,y=size-(5-y)*2,5 end             -- below the aggro edge (the card's top 4 px)
    if size<10 then return end
    local small=math.max(10,math.floor(size*.8+.5))
    f.statusSlot={size=size,y=y,crown=small,crownY=top+math.floor((h-small)/2)}
    f.statusAccent=(style and style.accent) or {1,.85,.4}
end
local function art(t,key)
    if t.statusArt==key then return true end
    local ok,done
    if crownFile[key] then ok,done=pcall(t.SetTexture,t,crownFile[key])
    else ok,done=pcall(t.SetAtlas,t,statusArt[key]) end
    if not ok or done==false then t.statusArt=nil return false end
    t.statusArt=key
    return true
end
-- Where the crown and the icon go, and how much of the name's line they take (V.fitName calls it before it places the
-- name). The name keeps a few letters (as Units.cue): the crown goes first, then the icon.
function G.statusPlace(f)
    local slot=f.statusSlot
    if not slot or not (f.statusKey or f.statusCrownKey) then
        f.statusInset=0
        if f.statusIcon then f.statusIcon:Hide() end
        if f.statusCrown then f.statusCrown:Hide() end
        return
    end
    local keep=math.min(math.ceil((f.textSize or 12)*2.5),math.floor((f.labelWidth or 0)*.35))
    local room=(f.labelWidth or 0)-(f.roleInset or 0)-(f.cueRoom or 0)-keep
    local icon=f.statusKey and slot.size+3 or 0
    local crown=f.statusCrownKey and slot.crown+3 or 0
    if icon+crown>room then crown=0 end
    if icon>room then icon=0 end
    if crown==0 and f.statusCrownKey and icon==0 and slot.crown+3<=room then crown=slot.crown+3 end
    local x=f.nameX+(f.roleInset or 0)
    if crown>0 then
        L.place(f.statusCrown,f,x,slot.crownY)
        f.statusCrown:SetSize(slot.crown,slot.crown)
        f.statusCrown:Show()
    elseif f.statusCrown then f.statusCrown:Hide() end
    if icon>0 then
        L.place(f.statusIcon,f,x+crown,slot.y)
        f.statusIcon:SetSize(slot.size,slot.size)
        f.statusIcon:Show()
    elseif f.statusIcon then f.statusIcon:Hide() end
    f.statusInset=icon+crown
end
local function statusClear(f)
    local had=f.statusKey or f.statusCrownKey or (f.statusInset or 0)>0
    f.statusKey,f.statusCrownKey,f.statusReason=nil,nil,nil
    if f.statusIcon then f.statusIcon:Hide() end
    if f.statusCrown then f.statusCrown:Hide() end
    if had then f.statusInset=0 F.vitality.fitName(f) end
end
G.statusClear=statusClear
-- Read the member and draw both marks on the card.
function G.statusShow(f,unit,v)
    if not f or not f.groupKind then return end
    v=v or F.current
    if not (v and v.groupStatus) or not f.statusSlot or type(unit)~="string" or secure(f) then return statusClear(f) end
    local key,reason,crown=G.memberStatus(unit,f.groupState)
    if key then
        f.statusIcon=f.statusIcon or f:CreateTexture(nil,"ARTWORK")
        if not art(f.statusIcon,key) then key,reason=nil,nil end
    end
    if crown then
        local t=f.statusCrown
        if not t then
            t=f:CreateTexture(nil,"ARTWORK")
            f.statusCrown=t
        end
        if art(t,crown) then
            if t.SetDesaturated then t:SetDesaturated(true) end
            local c=f.statusAccent or {1,.85,.4}
            t:SetVertexColor(c[1],c[2],c[3],crown=="leader" and 1 or .8)
        else crown=nil end
    end
    reason=reason or (crown=="leader" and "Group leader" or crown=="assist" and "Assistant") or nil
    f.statusReason=reason and F.T(reason) or nil
    f.statusUnit,f.statusState=unit,f.groupState
    if key==f.statusKey and crown==f.statusCrownKey then return end
    f.statusKey,f.statusCrownKey=key,crown
    F.vitality.fitName(f)
end
-- A new reading (Units.draw): only when the member or their state changed since the last look.
function G.statusDraw(f,unit)
    local v=F.current
    if not (v and v.groupStatus) then
        if f.statusKey or f.statusCrownKey then statusClear(f) end
        return
    end
    if f.statusUnit==unit and f.statusState==f.groupState then return end
    G.statusShow(f,unit,v)
end
function G.statusAll(reset)
    local v=reset and {} or F.current
    local units,raid=F.units,F.raid
    for u,card in pairs(units and units.party or {}) do
        if card.eligible and card:IsShown() then G.statusShow(card,u,v) else statusClear(card) end
    end
    for i,card in ipairs(raid and raid.cells or {}) do
        if i<=(raid.count or 0) and card:IsShown() then G.statusShow(card,card.raidToken,v) else statusClear(card) end
    end
end
local function statusUnit(_,u)
    if C.hidden(u) or type(u)~="string" then return end
    local units,raid=F.units,F.raid
    local i=raid and raid.tokens and raid.tokens[u]
    if i and i<=(raid.count or 0) and raid.cells[i]:IsShown() then G.statusShow(raid.cells[i],u) end
    local card=units and units.party and units.party[u]
    if card and card.eligible and card:IsShown() then G.statusShow(card,u) end
end
R.register("GroupMemberStatus",{world=true,
    wanted=function()
        local v=F.current
        return v.groupStatus==true and (v.hud and v.party or v.raid) and true or false
    end,
    start=function(o)
        local function all() if not R.schedule(o,"status",2,G.statusAll) then G.statusAll() end end
        for _,event in ipairs({"GROUP_ROSTER_UPDATE","PARTY_LEADER_CHANGED","PLAYER_ENTERING_WORLD","@settings","@raidBounds"}) do
            R.on(o,event,all)
        end
        for _,event in ipairs({"INCOMING_RESURRECT_CHANGED","INCOMING_SUMMON_CHANGED","PLAYER_FLAGS_CHANGED","UNIT_PHASE",
            "UNIT_OTHER_PARTY_CHANGED"}) do
            R.on(o,event,function(ev,u)
                if C.hidden(u) or type(u)~="string" then return all() end
                statusUnit(ev,u)
            end)
        end
        G.statusAll()
    end,
    stop=function() G.statusAll(true) end})
-- (end member status)
