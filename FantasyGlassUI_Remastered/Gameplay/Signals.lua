local _,F=...
if F~=_G.FantasyGlassUI17 then return end
local R,C=F.runtime,F.client
local A={counts={},plates={}}
F.signals=A
-- Deliberately ignore all chat arguments. Retain only a source category and count.
local channels={CHAT_MSG_PARTY="Party",CHAT_MSG_PARTY_LEADER="Party",
    CHAT_MSG_RAID="Raid",CHAT_MSG_RAID_LEADER="Raid",CHAT_MSG_RAID_WARNING="Warnings",
    CHAT_MSG_INSTANCE_CHAT="Instance",CHAT_MSG_INSTANCE_CHAT_LEADER="Instance"}
local function changed()
    if F.current.plateView~="Off" then F.warnings.draw(A.plates,C.number(GetTime)) end
    R.emit("@signals")
end
-- Fixed-size ring. Missing samples do not imply an observed quiet interval.
local function window()
    local time=C.number(GetTime)
    if not time or time<0 then A.recent,A.bucket=nil,nil return end
    local stamp=math.floor(time/10)
    if not A.bucket or stamp<A.bucket or stamp-A.bucket>=12 then A.recent={} end
    A.bucket=stamp
    return stamp
end
local function record(name)
    local stamp=window()
    if not stamp then return end
    local slot=1+stamp%12
    local row=A.recent[slot]
    if not row or row.stamp~=stamp then
        row={stamp=stamp,total=0}
        A.recent[slot]=row
    end
    row[name]=math.min(999999,(row[name] or 0)+1)
    row.total=math.min(3999996,row.total+1)
end
function A.history()
    if A.mode~="Group" and A.mode~="Both" then return end
    local now=window()
    if not now then return end
    local result={}
    for i=1,12 do
        local stamp=now+i-12
        local row=A.recent[1+stamp%12]
        result[i]=row and row.stamp==stamp and F.copy(row) or {}
    end
    return result
end
-- Captions use only the event category. Never capture the chat payload.
local function notice(name)
    local mode=F.current.captionMode
    if A.paused or mode=="Off" or mode=="Warnings" and name~="Warnings" then return end
    local now=C.number(GetTime)
    if not now or now<0 then A.cue=nil return end
    local last=A.cue
    local active=last and now>=last.at and now<last.untilTime
    if active and last.name=="Warnings" and name~="Warnings" then return end
    local count=active and last.name==name and math.min(999,last.count+1) or 1
    A.cue={name=name,at=now,untilTime=now+F.current.captionLife,count=count}
end
function A.caption()
    local row=A.cue
    if not row then return end
    local now=C.number(GetTime)
    if A.paused or not now or now<row.at or now>=row.untilTime or F.current.captionMode=="Off"
        or F.current.captionMode=="Warnings" and row.name~="Warnings" then A.cue=nil return end
    return (row.name=="Warnings" and "!  " or "")..F.T(row.name).."    × "..row.count
end
local function clear()
    A.cue=nil
    A.recent,A.bucket=nil,nil
    F.warnings.clear()
    A.counts,A.plates,A.last,A.paused={}, {},nil,nil
    if A.timer then A.timer:SetScript("OnUpdate",nil) A.running=nil end
end
local function prune()
    local now=C.number(GetTime)
    local removed=false
    local snapshot={}
    for key,expiry in pairs(A.plates) do
        local discard=not now or expiry<=now
        if not discard and F.current.plateView~="Off" then
            local state=F.encounter.observeCast(key)
            discard=C.get(UnitExists,key)~=true or C.get(UnitCanAttack,"player",key)~=true
                or not state or state.finish~=expiry or state.start>now
            if not discard then snapshot[key]=state end
        end
        if discard then A.plates[key]=nil removed=true end
    end
    if not next(A.plates) and A.timer then A.timer:SetScript("OnUpdate",nil) A.running=nil end
    if F.current.plateView~="Off" then F.warnings.draw(A.plates,now,snapshot) end
    if removed then R.emit("@signals") end
end
local function refresh(token)
    if C.get(UnitExists,token)~=true or C.get(UnitCanAttack,"player",token)~=true then return end
    local state=F.encounter.observeCast(token)
    local now=C.number(GetTime)
    if not now or not state or not state.finish or state.start>now or state.finish<=now or state.finish-now>120 then return end
    A.plates[token]=state.finish
    if not A.timer then A.timer=CreateFrame("Frame") end
    if not A.running then
        local dt=0
        A.timer:SetScript("OnUpdate",function(_,elapsed)
            dt=dt+elapsed
            if dt>=.2 then
                dt=0
                if not F.try("Signals","update",prune) then R.stop(R.owners.Signals,"Failed") end
            end
        end)
        A.running=true
    end
    if F.current.plateView=="Off" then changed()
    else R.schedule(R.owners.Signals,"paint",1,changed) end
end
local function valid(token)
    if C.hidden(token) or type(token)~="string" then return end
    local n=tonumber(token:match("^nameplate(%d%d?)$"))
    return n and n>=1 and n<=40 and token=="nameplate"..n
end
local function watch(o)
    local function onPlate(ev,unit)
        if not valid(unit) then return end
        local key="cast/"..unit
        if A.plates[unit] then A.plates[unit]=nil prune() R.emit("@signals") end
        if ev=="NAME_PLATE_UNIT_REMOVED" or ev:find("_STOP$") or ev:find("_FAILED$") or ev:find("_INTERRUPTED$") then R.cancel(o,key)
        else R.schedule(o,key,1,function() refresh(unit) end) end
    end
    for _,event in ipairs({"NAME_PLATE_UNIT_ADDED","NAME_PLATE_UNIT_REMOVED","UNIT_SPELLCAST_START",
        "UNIT_SPELLCAST_STOP","UNIT_SPELLCAST_INTERRUPTED","UNIT_SPELLCAST_FAILED","UNIT_SPELLCAST_DELAYED",
        "UNIT_SPELLCAST_CHANNEL_START","UNIT_SPELLCAST_CHANNEL_UPDATE","UNIT_SPELLCAST_CHANNEL_STOP","UNIT_SPELLCAST_INTERRUPTIBLE","UNIT_SPELLCAST_NOT_INTERRUPTIBLE","UNIT_FACTION"}) do
        R.on(o,event,onPlate)
    end
end
function A.summary()
    local line={}
    if A.mode=="Combat" or A.mode=="Both" then
        local n=0
        for _ in pairs(A.plates) do n=n+1 end
        line[#line+1]=n>0 and ("Observed hostile casts · "..n) or "No timed casts observed"
    end
    if A.mode=="Group" or A.mode=="Both" then
        local count=0
        for _,n in pairs(A.counts) do count=count+n end
        line[#line+1]=A.caption() or A.paused and "Group cues paused" or count>0 and ("Group chat · "..count.."  /  "..A.last) or "Group chat · 0"
    end
    return #line>0 and table.concat(line,"\n") or "Activity cues off."
end
function A.report(args)
    if args=="pause" then
        if A.mode~="Group" and A.mode~="Both" then return "Group cues are off." end
        if not A.paused then A.cue=nil A.paused={} changed() end
        return "Group cues paused. Use /fgui signals resume for a count by category."
    elseif args=="resume" then
        if not A.paused then return "No paused group cues." end
        local report={}
        for _,key in ipairs({"Party","Raid","Instance","Warnings"}) do
            if A.paused[key] then report[#report+1]=key.." "..A.paused[key] end
        end
        A.paused=nil
        changed()
        return "Group cues resumed · "..(#report>0 and table.concat(report," / ") or "No new activity.")
    elseif args=="clear" then
        A.cue=nil
        A.recent,A.bucket=nil,nil
        A.counts,A.last,A.paused={},nil,A.paused and {} or nil
        changed()
    end
    if args=="group" or args=="combat" or args=="both" or args=="off" then
        return F.command("set","signals "..args:sub(1,1):upper()..args:sub(2))
    end
    local parts={A.summary()}
    for _,k in ipairs({"Party","Raid","Instance","Warnings"}) do
        if A.counts[k] then parts[#parts+1]=k.." "..A.counts[k] end
    end
    return table.concat(parts,"   ·   ")
end
R.register("Signals",{
    wanted=function() return F.current.signals~="Off" or F.current.plateView~="Off" end,
    start=function(o)
        A.mode,A.view=F.current.signals,F.current.plateView
        if A.mode=="Group" or A.mode=="Both" then
            local function count(event)
                local name=channels[event]
                A.last=name
                record(name) notice(name)
                A.counts[name]=math.min(999999,(A.counts[name] or 0)+1)
                if A.paused then A.paused[name]=math.min(999999,(A.paused[name] or 0)+1)
                else R.emit("@signals") end
            end
            for event in pairs(channels) do R.on(o,event,count) end
        end
        if A.mode=="Combat" or A.mode=="Both" or A.view~="Off" then watch(o) end
        for _,event in ipairs({"PLAYER_TARGET_CHANGED","PLAYER_FOCUS_CHANGED","RAID_TARGET_UPDATE"}) do
            R.on(o,event,function() if A.view~="Off" then changed() end end)
        end
        R.on(o,"PLAYER_ENTERING_WORLD",function() R.cancel(o) clear() changed() end)
        R.on(o,"@settings",function()
            A.cue=nil
            if A.mode~=F.current.signals then
                R.stop(o,"Dormant")
                R.start(o)
            elseif (A.view=="Off")~=(F.current.plateView=="Off") and A.mode=="Group" then
                -- Changing plate visibility must not reset or resume chat counters.
                local counts,last,paused,history,bucket=A.counts,A.last,A.paused,A.recent,A.bucket
                R.stop(o,"Dormant")
                R.start(o)
                A.counts,A.last,A.paused=counts,last,paused
                A.recent,A.bucket=history,bucket
                R.emit("@signals")
            else
                A.view=F.current.plateView
                if A.view=="Off" then F.warnings.clear() else changed() end
            end
        end)
    end,
    stop=function() A.mode=nil clear() end})
