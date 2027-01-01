local _,F=...
if F~=_G.FantasyGlassUI17 then return end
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
    if not kind then return end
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
            G.refresh(card,card.raidToken)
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
        G.clock=G.clock or CreateFrame("Frame")
        local elapsed,part=0,1
        G.clock:SetScript("OnUpdate",function(_,dt)
            elapsed=elapsed+dt
            if elapsed<.25 then return end
            elapsed=0
            if not F.try("GroupStatus","sample",sweep,part) then R.stop(o,"Failed") end
            part=part%4+1
        end)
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
    stop=function() if G.clock then G.clock:SetScript("OnUpdate",nil) end end})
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
    if f.rangeAlpha~=a then f:SetAlpha(a) f.rangeAlpha=a end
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
        if C.hidden(fn) or type(fn)~="function" or not pcall(fn,f,inside,1,faded) then setAlpha(f,1) end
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
        for i,card in ipairs(raid.cells) do
            if i<=(raid.count or 0) and card:IsShown() then G.fade(card,card.raidToken,use)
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
        G.rangeClock=G.rangeClock or CreateFrame("Frame")
        local clock=G.rangeClock
        local function tick()
            local elapsed=0
            clock:SetScript("OnUpdate",function(_,dt)
                elapsed=elapsed+dt
                if elapsed<.3 then return end
                elapsed=0
                if not F.try("GroupRange","sample",G.fadeAll) then clock:SetScript("OnUpdate",nil) R.stop(o,"Failed") end
            end)
        end
        -- A throttled sweep only while a group exists; the game's own range event covers the moments between.
        local function roster()
            local grouped=C.get(IsInGroup)==true or C.get(IsInRaid)==true
            if grouped then tick() G.fadeAll() else clock:SetScript("OnUpdate",nil) G.fadeAll(true) end
        end
        for _,event in ipairs({"GROUP_ROSTER_UPDATE","PLAYER_ENTERING_WORLD","@settings"}) do R.on(o,event,roster) end
        R.on(o,"UNIT_IN_RANGE_UPDATE",fadeUnit)
        R.on(o,"PLAYER_TARGET_CHANGED",function() fadeUnit(nil,"target") end)
        roster()
    end,
    stop=function()
        if G.rangeClock then G.rangeClock:SetScript("OnUpdate",nil) end
        G.fadeAll(true)
    end})
-- (end range fade)
