local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local C=F.client
local A={}
F.actionReadout=A
function A.resolve(i,source,page)
    if (source or F.current.actionSource)=="Fixed" then
        local n=((page or F.current.actionPage)-1)*12+i
        return n,"S"..n
    end
    local button=_G["ActionButton"..i]
    if not C.visible(button) then return nil,"B"..i end
    local ok,n=pcall(function() return button.action end)
    if not ok or C.hidden(n) or not F.finite(n) or n<=0 or n~=math.floor(n) then return nil,"B"..i end
    local key=C.get(GetBindingKey,"ACTIONBUTTON"..i)
    if F.clean(key,48) then return n,F.clean(key,5) and key or "B"..i,key end
    return n,"B"..i
end
local function expiry(slot,inspect)
    if not inspect and not F.current.cooldowns then return end
    local begin,duration,enabled,rate
    local modern=C.method(C_ActionBar,"GetActionCooldown")
    if modern then
        local t=C.get(modern,slot)
        if type(t)~="table" then return end
        local ok
        ok,begin,duration,enabled,rate=pcall(function()
            return t.startTime,t.duration,t.isEnabled,t.modRate
        end)
        if not ok then return end
    else return end                                   -- (17.0 in Fantasy Glass UI: Forever has C_ActionBar only)
    if C.hidden(begin) or C.hidden(duration) or C.hidden(enabled) or C.hidden(rate) then return end
    if not F.finite(begin) or not F.finite(duration) or duration<=0 or begin<0 then return end
    if enabled~=true and enabled~=1 or rate~=nil and rate~=1 then return end
    if duration<1.6 or duration>86400 then return end
    if not F.finite(begin+duration) then return end
    return begin+duration,duration
end
local function charges(api,slot)
    local used,max
    local modern=C.method(api,"GetActionCharges")
    if modern then
        local t=C.get(modern,slot)
        if type(t)=="table" then
            used=C.number(function() return t.currentCharges end)
            max=C.number(function() return t.maxCharges end)
        end
    end
    if F.finite(used) and F.finite(max) and max>1 and max<=99 and used>=0 and used<=max and max%1==0 and used%1==0 then
        return used,max
    end
end
local function range(slot)
    if C.get(UnitExists,"target")~=true then return end
    local v=C.get(C.method(C_ActionBar,"IsActionInRange"),slot)
    if v==true or v==1 then return true end
    if v==false or v==0 then return false end
end
local function details(b,api,slot,inspect)
    local usable=C.method(api,"IsUsableAction")
    if type(usable)=="function" then
        local ok,available,low=pcall(usable,slot)
        if ok and not C.hidden(available) and type(available)=="boolean" then
            b.usable=available
            b.lowPower=not available and not C.hidden(low) and low==true
        end
    end
    -- A recharge timer may be running while another charge is available.
    if inspect or F.current.actionDetails or F.current.cooldowns then
        b.charges,b.maxCharges=charges(api,slot)
    end
    if inspect or F.current.actionDetails then
        b.inRange=range(slot)
        local count=C.number(C.method(api,"GetActionCount"),slot)
        if count and count>0 and count%1==0 and count<1000000 then b.count=count end
    end
end
-- A single out-of-combat observation, shared with the monitor's readers.
-- No slot value, timer or key is an instruction to execute an action.
function A.inspect(i,v)
    local api=C_ActionBar
    local slot,label,key=A.resolve(i,v.actionSource,v.actionPage)
    local row={slot=slot,label=label,key=key}
    if not slot then return row end
    local present=C.get(C.method(api,"HasAction"),slot)
    if type(present)=="boolean" then row.present=present end
    if row.present then
        details(row,api,slot,true)
        local now=C.number(GetTime)
        local stop,span=expiry(slot,true)
        if now and stop and stop>now and stop-now<=span then row.left,row.span=stop-now,span end
        if A.resolve(i,v.actionSource,v.actionPage)~=slot then return {label="B"..i} end
    end
    return row
end
function A.summary(r)
    if not r.slot then return "Unmapped" end
    if r.present==false then return "Empty" end
    if not r.present then return "Unknown" end
    if r.charges==0 then return "No charges" end
    if r.lowPower then return "Low power" end
    if r.inRange==false then return "Out of range" end
    if r.left and not r.charges then return "Cooldown" end
    if r.usable==false then return "Unavailable" end
    if r.charges then return r.charges.." / "..r.maxCharges.." "..(F.text.Charges or "charges") end
    if r.usable==true then return "Usable flag" end
    return "Unknown"
end
function A.detail(b,preferred)
    local line="?"
    if b.present==false then line=""
    elseif b.present then
        if preferred=="Charges" and b.charges then line=b.charges.."/"..b.maxCharges
        elseif preferred=="Range" and b.inRange~=nil then line=b.inRange and "Near" or "Far"
        elseif preferred=="Count" and b.count then line=b.count>999 and "999+" or "x"..b.count
        elseif b.lowPower then line="PWR"
        elseif b.inRange==false then line="Far"
        elseif b.charges then line=b.charges.."/"..b.maxCharges
        elseif b.count then line=b.count>999 and "999+" or "x"..b.count
        elseif b.inRange then line="Near" end
    end
    return F.T(line)
end
local function extra(b)
    if b.extra and b.extra:IsShown() then b.extra:SetText(A.detail(b,F.current.actionPriority)) end
end
function A.clear(b)
    b.icon:Hide()
    b.status:SetText("?")
    b.expires,b.span,b.usable,b.observed=nil,nil,nil,nil
    if b.rail then b.rail:Hide() end
    b.charges,b.maxCharges,b.count,b.inRange,b.lowPower,b.present=nil,nil,nil,nil,nil,nil
    if b.extra then b.extra:SetText("") end
end
function A.countdown(left,span,v)
    if not F.finite(left) or not F.finite(span) or span<v.cooldownMin or left<=0 or left>span then return end
    local n=math.ceil(left)
    local text=v.cooldownStyle=="Tenths" and left<10 and string.format("%.1f",math.ceil(left*10)/10)
        or v.cooldownStyle=="Auto" and n>=60 and math.ceil(n/60).."m" or n>9999 and "9999+" or tostring(n)
    local cue=v.cooldownCue>0 and left<=v.cooldownCue
    local fraction=left/span
    if v.cooldownRail=="Elapsed" then fraction=1-fraction end
    return (cue and "!" or "")..text,v.cooldownRail~="Off" and fraction or nil,cue
end
local function paint(b,now)
    if b.expires and now then
        local label,ratio,cue=A.countdown(b.expires-now,b.span,F.current)
        if label then
            if b.status:GetText()~=label then b.status:SetText(label) end
            if ratio and b.rail then
                b.rail:SetWidth(math.max(1,(b:GetWidth()-4)*ratio))
                F.ui.paint(b.rail,cue and {1,.51,.24} or b.tint)
                b.rail:Show()
            end
            return true
        end
    end
    if b.rail then b.rail:Hide() end
    if b.expires then
        b.expires=nil
        b.usable,b.lowPower=nil,nil -- expiry does not establish usability
        b.charges,b.maxCharges=nil,nil
        extra(b)
    end
    b.status:SetText(b.usable==false and "×" or b.usable==true and b.icon:IsShown() and "" or "?")
end
function A.stop()
    if A.clock then A.clock:SetScript("OnUpdate",nil) end
    A.serial=(A.serial or 0)+1
end
function A.update(slots,parent)
    A.stop()
    local timer,poll=false,false
    local serial=A.serial
    local api=C_ActionBar
    local now=C.number(GetTime)
    for i,b in ipairs(slots) do
        A.clear(b)
        local slot,label=A.resolve(i)
        b.number:SetText(label)
        b.observed=slot
        if slot then
            local present=C.get(C.method(api,"HasAction"),slot)
            b.present=present
            if present==true then
                local icon=C.get(C.method(api,"GetActionTexture"),slot)
                if F.finite(icon) or F.clean(icon,256) then b.icon:SetTexture(icon) b.icon:Show() end
                details(b,api,slot)
                if F.current.actionDetails and type(C.method(api,"IsActionInRange"))=="function" then poll=true end
                if not b.charges or b.charges==0 then
                    local stop,span=expiry(slot)
                    if span and span>=F.current.cooldownMin then b.expires,b.span=stop,span end
                end
                if paint(b,now) then timer=true end
            elseif present==false then b.status:SetText("–") end
        end
        extra(b)
    end
    if not timer and not poll then return end
    A.clock=A.clock or CreateFrame("Frame",nil,parent)
    local elapsed,scan=0,0
    A.clock:SetScript("OnUpdate",function(_,dt)
        if serial~=A.serial then return end
        scan=scan+dt
        elapsed=elapsed+dt
        if elapsed<.2 then return end
        elapsed=0
        local active,at=false,C.number(GetTime)
        for _,b in ipairs(slots) do
            if b.expires and paint(b,at) then active=true end
        end
        if poll and scan>=.4 then
            scan=0
            for i,b in ipairs(slots) do
                if b.observed and b.present then
                    if A.resolve(i)==b.observed then
                        local inside=range(b.observed)
                        if b.inRange~=inside then b.inRange=inside extra(b) end
                    else A.clear(b) b.number:SetText("B"..i) end
                end
            end
        end
        if not active and not poll then A.stop() end
    end)
end
