local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local C,R=F.client,F.runtime
local T={}
F.trial=T
local trial
local function number(x)
    return not C.hidden(x) and F.finite(x) and x>=0 and x<1e10 and x==math.floor(x) and x or nil
end
-- Read the client once so the displayed build and copied identifier agree.
local function digits(v)
    if C.hidden(v) then return "?" end
    if type(v)=="string" and #v<=12 and v:match("^%d+$") then return v end
    if F.finite(v) and v>=0 and v<1e12 and v%1==0 then return string.format("%.0f",v) end
    return "?"
end
-- Both game clients use the same code and storage schema. The interface
-- number selects a label only. Every API still needs a capability check.
local clients={["16001"]="Forever",["120107"]="Retail"}
local releases={["16001"]="1.60.1",["120107"]="12.1.7"}
function T.clientInfo()
    local unknown=F.T("Client build unavailable")
    if type(GetBuildInfo)~="function" then return "?/?",unknown,false end
    local ok,version,build,_,iface=pcall(GetBuildInfo)
    if not ok then return "?/?",unknown,false end
    local n,ui=digits(build),digits(iface)
    local id=n.."/"..ui
    if C.hidden(version) or not F.clean(version,32) or n=="?" or n:match("^0+$") then return id,unknown,false end
    -- A valid interface number can accompany stale or unavailable version data.
    -- Keep build numbers flexible for hotfixes to either supported release.
    local client=version==releases[ui] and clients[ui] or nil
    local label=(client and client.."  " or "")..version.."  /  "..id
    return id,label.."  ·  "..F.T(client and "Interface matches" or "Check interface"),client~=nil,client
end
function T.client(compact)
    local id,label,_,client=T.clientInfo()
    if compact and client then return client.."  ·  "..id end
    return label
end
function T.actions()
    local rows,known,bound={},0,0
    for i=1,12 do
        local slot,_,key=F.actionReadout.resolve(i,"Game buttons")
        local row={button=i,slot=slot,key=key}
        if slot then
            known=known+1
            if key then bound=bound+1 end
            local api=C_ActionBar
            local present=C.get(C.method(api,"HasAction"),slot)
            row.state=present==true and "Occupied" or present==false and "Empty" or "Unknown"
        else row.state="Unmapped" end
        rows[i]=row
    end
    return rows,known,bound
end
local events={
    PLAYER_REGEN_DISABLED="combat",PLAYER_REGEN_ENABLED="exits",GROUP_ROSTER_UPDATE="groups",
    PLAYER_TARGET_CHANGED="targets",ACTIONBAR_PAGE_CHANGED="pages",UPDATE_BINDINGS="bindings",
    UPDATE_VEHICLE_ACTIONBAR="vehicle",PLAYER_FOCUS_CHANGED="focus",PLAYER_ENTERING_WORLD="world",
    UPDATE_OVERRIDE_ACTIONBAR="override",UNIT_SPELLCAST_START="casts",UNIT_SPELLCAST_CHANNEL_START="casts"}
-- One opt-in trial keeps scalar counts only. A complete pull requires a
-- full, visible companion at both combat edges, with no observed loss of
-- membership between them. No per-frame sampling or per-member history.
local function fullRoster()
    local g=F.raid
    if not (F.current.raid and R.owners.Raid.state=="Active" and not g.pending
        and g.count==40 and C.get(IsInRaid)==true and C.number(GetNumGroupMembers)==40
        and g.root:IsVisible()) then return false end
    for i=1,40 do if not (g.cells[i] and g.cells[i]:IsVisible()) then return false end end   -- (17.0: clickable frames) a slot may wait
    return true
end
-- These subscriptions belong to Core, so they can be checked even after
-- the opt-in trial listeners retire. A repaired listener cannot fill a gap.
local coverage={"PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","GROUP_ROSTER_UPDATE",
    "PLAYER_ENTERING_WORLD","PLAYER_LEAVING_WORLD","ADDON_ACTION_BLOCKED","ADDON_ACTION_FORBIDDEN"}
local function verifyCoverage(t)
    for _,event in ipairs(coverage) do
        if not R.observing(event) then t.gap=true return end
    end
end
local function sampleClock(t)
    local now=C.number(GetTime)
    if not now or now<0 or not t.at or now<t.at then t.gap=true return end
    t.at=now
    return now
end
local function observe(event,unit)
    local t=T.run
    if not t then return end
    local key=events[event]
    if key=="casts" and (C.hidden(unit) or unit~="target") then return end
    t[key]=math.min(t[key]+1,999999)
    if key=="combat" then
        verifyCoverage(t)
        if t.inside then t.gap=true end
        t.inside=true
        t.since=sampleClock(t)
        t.full=fullRoster()
    elseif key=="exits" then
        verifyCoverage(t)
        local now=sampleClock(t)
        if not t.inside then t.gap=true end
        if t.full and t.since and now and now>t.since and fullRoster() then
            t.pulls=t.pulls+1
            t.seconds=t.seconds+(now-t.since)
        end
        t.inside,t.full,t.since=nil,nil,nil
    elseif key=="groups" or key=="world" then
        local n=number(C.number(GetNumGroupMembers))
        if n and n<=40 then t.peak=math.max(t.peak or 0,n) end
        if key=="world" then t.gap=true end
        if t.full and (n~=40 or C.get(IsInRaid)~=true) then t.full=false end
    end
end
function T.evidence()
    local t=T.last
    if T.run then return "active" end
    if not t then return end
    verifyCoverage(t)
    if t.revision~=F.revision or t.boundary~=C.boundary or C.transitions~=true then return "?" end
    if t.gap or t.missing~=0 or t.inside or t.combat~=t.exits or not t.stop or
        t.pulls>99999 or t.combat>99999 or t.seconds>=1000000 then return "?" end
    return string.format("%d/%d/%d",t.pulls,math.floor(t.seconds),t.combat)
end
trial=R.register("ClientTrial",{
    wanted=function() return T.run~=nil end,
    start=function(o)
        for event in pairs(events) do
            if not R.on(o,event,observe) then T.run.missing=T.run.missing+1 end
        end
    end,
    stop=function() T.run=nil if F.safe then T.last=nil end end})
local function summary(t)
    if not t then return "No trial recorded. Start outside combat." end
    local at=t.stop
    if T.run then at=C.number(GetTime) end
    local seconds=at and t.start and at>=t.start and math.floor(at-t.start).."s" or "time unknown"
    return string.format("%s  %s  /  Group peak %s  /  Changes %d\nCombat %d in, %d out  /  Targets %d  /  Focus %d  /  Target cast starts %d\nPage %d  /  Bindings %d  /  Vehicle %d  /  Override %d  /  Missing events %d",
        T.run and "Recording" or "Stopped",seconds,t.peak or "?",t.groups,t.combat,t.exits,t.targets,t.focus,t.casts,
        t.pages,t.bindings,t.vehicle,t.override,t.missing)
end
-- Recovery may discard local observations even when user edits are locked.
function T.reset()
    R.stop(trial,"Dormant")
    T.last=nil
end
function T.command(args)
    local boundary=C.boundary
    local function interrupted()
        return F.safe or C.locked(boundary)
    end
    local function locked()
        return F.T("Restricted. Try again out of combat.")
    end
    if args=="start" then
        if T.run then return "Trial already running." end
        if interrupted() then return locked() end
        local n=number(C.number(GetNumGroupMembers))
        if interrupted() then return locked() end
        local at=C.number(GetTime)
        if interrupted() or T.run then return locked() end
        local t={start=at,at=at,revision=F.revision,gap=not at or at<0,missing=0,peak=n and n<=40 and n or nil,pulls=0,seconds=0}
        for _,key in pairs(events) do t[key]=0 end
        T.run=t
        verifyCoverage(t)
        if not R.start(trial) then T.run=nil return "Trial unavailable." end
        if interrupted() or T.run~=t then
            if T.run==t then R.stop(trial,"Dormant") end
            return locked()
        end
        T.last=nil
        return "Trial started. Counts only. /fgui trial stop"
    elseif args=="stop" then
        local t=T.run
        if not t then return "No trial running." end
        if interrupted() then return locked() end
        local at=C.number(GetTime)
        if interrupted() or T.run~=t then return locked() end
        if not at or not t.at or at<t.at or at<0 then t.gap=true end
        -- End a recording conservatively when a subscription silently
        -- disappeared. Recovery at world entry cannot recreate missed events.
        verifyCoverage(t)
        for event in pairs(events) do
            if not R.observing(event) then t.gap=true end
        end
        if interrupted() or T.run~=t then return locked() end
        t.stop,t.boundary=at,boundary
        T.last=t
        R.stop(trial,"Dormant")
    elseif args=="clear" then
        if interrupted() then return locked() end
        T.reset()
        return "Trial cleared."
    elseif args~="report" then return F.providers.open("Trial",nil,args) end
    return summary(T.run or T.last)
end

-- This optional, in-memory record contains counts and minima only. No combat log,
-- names, unit IDs, messages, positions or action payloads are retained.
local recap={}
F.recap=recap
-- Opt-in, session-only encounter history. Keep no names, spell IDs, links,
-- unit tokens or continuous timers. Each bin covers two elapsed seconds.
local function bin(t,at)
    if not t.bins or t.clockLost then return end
    local now=at or C.number(GetTime)
    if not now or not t.start or now<(t.at or t.start) or now-t.start>86400 then
        t.clockLost=true
        return
    end
    t.at=now
    local index=math.floor((now-t.start)/2)
    local slot=1+index%30
    local b=t.bins[slot]
    if not b or b.index~=index then
        b={index=index,gaps=0,casts=0,changes=0,swaps=0,pages=0}
        t.bins[slot]=b
    end
    t.index=index
    return b
end
function recap.series(t)
    if not t or not t.bins or not t.index then return end
    local list={}
    for i=math.max(0,t.index-29),t.index do
        local b=t.bins[1+i%30]
        list[#list+1]=b and b.index==i and b or {index=i}
    end
    return list
end
local function countEvent(key)
    local t=recap.active
    if not t then return end
    local b=bin(t)
    if b then b[key]=b[key]+1 end
end
local function sample(unit)
    local t=recap.active
    if not t then return end
    if C.get(UnitExists,unit)~=true then return end
    local current,cap=C.number(UnitHealth,unit),C.number(UnitHealthMax,unit)
    local b=bin(t)
    if not current or not cap or cap<=0 or current<0 or current>cap or C.get(UnitIsConnected,unit)==false then
        t.gaps=t.gaps+1
        if b then b.gaps=b.gaps+1 end
        return
    end
    local pct=math.floor(current*100/cap+.5)
    local field=unit=="player" and "personal" or "party"
    t[field]=math.min(t[field] or 100,pct)
    if b then b[field]=math.min(b[field] or 100,pct) end
end
local function begin()
    if recap.active then return end
    recap.last=nil
    recap.active={bins=F.current.combatTrace and {} or nil,start=C.number(GetTime),gaps=0,casts=0,changes=0,raid=C.get(IsInRaid)==true}
    sample("player")
    if not recap.active.raid then for i=1,4 do sample("party"..i) end end
end
local function finish()
    local t=recap.active
    if not t then return end
    t.stop=C.number(GetTime)
    bin(t,t.stop)
    recap.last,recap.active=t,nil
end
local function reset()
    recap.last,recap.active=nil,nil
    R.emit("@recapCleared")
end
function recap.report()
    if not F.current.encounterNotes then return "Recap off. Review /fgui recap on to keep one local combat summary." end
    local t=recap.active or recap.last
    if not t then return "Waiting for a new combat interval." end
    local at=recap.active and C.number(GetTime) or t.stop
    local duration=t.start and at and at>=t.start and math.floor(at-t.start).."s" or "time unknown"
    local function value(n) return n and n.."%" or "unknown" end
    return (recap.active and "In combat" or "Last combat").."   /   "..duration..
        "\nLowest observed health   ·   You "..value(t.personal).."   /   Party "..(t.raid and "outside scope" or value(t.party))..
        "\nTarget cast starts "..t.casts.."   /   Roster changes "..t.changes.."   /   Unreadable samples "..t.gaps
end
function recap.command(args)
    if args=="clear" then reset() return "Recap cleared." end
    if args=="on" or args=="off" then return F.command("set","encounterNotes "..args) end
    return recap.report()
end
R.register("Recap",{
    wanted=function() return F.current.encounterNotes end,
    start=function(o)
        assert(R.on(o,"PLAYER_REGEN_DISABLED",begin))
        assert(R.on(o,"PLAYER_REGEN_ENABLED",finish))
        R.on(o,"@settings",function()
            if F.current.combatTrace then return end
            if recap.active then recap.active.bins=nil end
            if recap.last then recap.last.bins=nil end
            R.emit("@recapCleared")
        end)
        R.on(o,"PLAYER_TARGET_CHANGED",function() countEvent("swaps") end)
        R.on(o,"ACTIONBAR_PAGE_CHANGED",function() countEvent("pages") end)
        R.on(o,"PLAYER_LEAVING_WORLD",reset)
        R.on(o,"PLAYER_ENTERING_WORLD",reset)
        R.on(o,"GROUP_ROSTER_UPDATE",function()
            local t=recap.active
            if not t then return end
            t.changes=t.changes+1
            countEvent("changes")
            if C.get(IsInRaid)==true then
                t.raid=true
                t.party=nil
                for _,b in pairs(t.bins or {}) do b.party=nil end
            end
        end)
        for _,event in ipairs({"UNIT_HEALTH","UNIT_MAXHEALTH"}) do
            R.on(o,event,function(_,u)
                local t=recap.active
                if not t or C.hidden(u) or type(u)~="string" then return end
                if u=="player" or not t.raid and u:match("^party[1-4]$") then sample(u) end
            end)
        end
        for _,event in ipairs({"UNIT_SPELLCAST_START","UNIT_SPELLCAST_CHANNEL_START"}) do
            R.on(o,event,function(_,u)
                local t=recap.active
                if t and not C.hidden(u) and u=="target" then t.casts=t.casts+1 countEvent("casts") end
            end)
        end
    end,
    stop=reset})
