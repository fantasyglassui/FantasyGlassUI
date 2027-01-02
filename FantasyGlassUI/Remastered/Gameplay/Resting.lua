local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
-- (17.0 in Fantasy Glass UI: quiet when idle) When nothing is happening, 17.0's HUD rests at restAlpha % and comes
-- back to full the moment anything does. restFade: Off (default, a new extra) / Frames / Frames and bars.
--
-- Quiet means all of these, read every 0.15 s by one shared ticker (and at once on the game's own events):
--   out of a fight (the player and, in a group, every member), no target, no cast or channel, the player's health
--   full and the power at its rest value (full; 0 for rage, runic power and the other kinds that drain away), the
--   pointer over none of the pieces, and neither the studio nor Move open. An amount or answer the game keeps
--   secret is never compared: it counts as "something is happening", so the HUD stays at full.
-- After 2 s of quiet the pieces ease down to restAlpha (a jump with Still motion); any change brings them back at
-- once. While resting, the player's full-health number and a power line that means nothing at rest (any kind but
-- mana) step aside (alpha 0), and come back with the rest. The party area is already hidden when solo
-- (Units.lua arrange: no group, no party rows).
--
-- The pieces that count:
--   Frames:          the player and target cards, party rows (and the player's own row), linked cards
--                    (focus, pet, target of target), the raid grid, and 17.0's boss and arena frames.
--   Frames and bars: those, and the cast bars, the class point strip, the buff and debuff rows and the
--                    action monitor.
-- Only alpha changes, on 17.0's own frames. A protected (secure) frame (the boss and arena buttons) is only changed
-- out of a fight, and is put back at full the moment a fight begins (PLAYER_REGEN_DISABLED), so in a fight it is
-- always at full and never touched. Range fade (Group.lua) and this multiply: a card's opacity is its range
-- opacity times the resting one, whichever changes.
local C,R=F.client,F.runtime
local Rest={level=1,calm=0,wait=0,members=setmetatable({},{__mode="k"})}
F.rest=Rest
local DELAY,EASE,EVERY=2,.5,.15
-- Power kinds whose rest value is empty; the others (mana, energy, focus) rest full.
local EMPTY={RAGE=true,RUNIC_POWER=true,LUNAR_POWER=true,MAELSTROM=true,INSANITY=true,FURY=true,PAIN=true}

function Rest.alpha(v)
    local a=v and v.restAlpha
    if C.hidden(a) or not F.finite(a) or a<20 or a>80 then return .4 end
    return a/100
end
-- The resting share a piece wears now (1 unless it counts and the HUD rests). Group.lua multiplies by it.
function Rest.factor(f)
    return f and Rest.members[f] and Rest.level or 1
end

-- A yes/no the game answers: true, false, or nil when it is secret or the call failed (treated as "yes").
local function ask(fn,...)
    if type(fn)~="function" then return false end
    local ok,v=pcall(fn,...)
    if not ok or C.hidden(v) then return nil end
    return v and true or false
end
local function studioOpen()
    local hub=F.providers and F.providers.providers and F.providers.providers.Options
    if type(hub)=="table" and (hub.moving==true or hub.panel and C.visible(hub.panel)) then return true end
    return type(F.moveMode)=="table" and F.moveMode.active==true
end
local function groupFighting()
    if ask(IsInRaid)~=false then
        local count=C.number(GetNumGroupMembers) or 0
        for i=1,math.min(40,count) do if ask(UnitAffectingCombat,"raid"..i)~=false then return true end end
    elseif ask(IsInGroup)~=false then
        for i=1,4 do if ask(UnitAffectingCombat,"party"..i)~=false then return true end end
    end
    return false
end
-- Health full and power at its rest value; nil when any of it is secret. The second answer: the power line means
-- nothing at rest (not mana).
local function vitals()
    local hp,max=C.number(UnitHealth,"player"),C.number(UnitHealthMax,"player")
    if not hp or not max or hp<max then return nil end
    if type(UnitPowerType)~="function" then return true,false end
    local ok,_,kind=pcall(UnitPowerType,"player")
    if not ok or C.hidden(kind) then return nil end
    local pp,top=C.number(UnitPower,"player"),C.number(UnitPowerMax,"player")
    if not pp or not top then return nil end
    if top<=0 then return true,false end
    if EMPTY[kind] then return pp==0 or nil,true end
    if pp<top then return nil end
    return true,kind~="MANA"
end
local function casting()
    for _,fn in ipairs({rawget(_G,"UnitCastingInfo"),rawget(_G,"UnitChannelInfo")}) do
        if type(fn)=="function" then
            local ok,name=pcall(fn,"player")
            if not ok or C.hidden(name) or name~=nil then return true end
        end
    end
    return false
end

-- Every piece that may count, with its unit (cards) and kind: card, frame, secure or bar. Reused lists.
local pieces,units,kinds,count={},{},{},0
local function add(f,unit,kind)
    if type(f)~="table" or type(f.SetAlpha)~="function" then return end
    local fn=f.IsProtected
    if C.hidden(fn) or type(fn)=="function" and C.get(fn,f)~=false then kind="secure" end
    count=count+1
    pieces[count],units[count],kinds[count]=f,unit,kind
end
local function collect(v)
    for i=1,count do pieces[i],units[i],kinds[i]=nil,nil,nil end
    count=0
    local u,E,M=F.units,F.encounter,F.readouts
    if u then
        for unit,card in pairs(u.cards or {}) do add(card,unit,"card") end
        for unit,card in pairs(u.party or {}) do if not (u.cards and u.cards[unit]==card) then add(card,unit,"card") end end
    end
    if E then
        local byIndex={}
        for unit,i in pairs(E.tokens or {}) do byIndex[i]=unit end
        for i,card in ipairs(E.additional or {}) do add(card,byIndex[i],"card") end
        for _,bar in pairs(E.castBars or {}) do add(bar,nil,"bar") end
        for _,slot in ipairs(E.slots or {}) do add(slot,nil,"bar") end
    end
    if M then
        add(M.strip,nil,"bar")
        for _,row in pairs(M.rows or {}) do add(row,nil,"bar") end
    end
    if F.raid then add(F.raid.root,nil,"frame") end
    -- (17.0 in Fantasy Glass UI: clickable party and raid frames) the raid cards sit in secure buttons now: each card itself
    for _,card in ipairs(F.raid and F.raid.all or {}) do add(card,card.raidToken,"card") end
    if F.opponents then for unit,b in pairs(F.opponents.buttons or {}) do add(b,unit,"secure") end end
    local bars=v and v.restFade=="Frames and bars"
    local framesOn=v and (v.restFade=="Frames" or bars)
    for i=1,count do
        local kind=kinds[i]
        Rest.members[pieces[i]]=(kind=="bar" and bars or kind~="bar" and framesOn) or nil
    end
end
-- Puts each piece at its opacity. A secure one only out of a fight (or at the moment one begins: restore).
local function paint(restore)
    local v=F.current or {}
    local ranged=(v.rangeFade=="Party and raid" or v.rangeFade=="All") and F.group and F.group.fade
    local locked=C.locked()
    for i=1,count do
        local f,kind=pieces[i],kinds[i]
        local want=Rest.factor(f)
        if f.restShown~=want then
            if kind=="secure" then
                if not locked or restore and want==1 then
                    if pcall(f.SetAlpha,f,want) then f.restShown=want end
                end
            elseif kind=="card" then
                f.restShown=want
                if F.finite(f.rangeAlpha) then f:SetAlpha(f.rangeAlpha*want)
                elseif ranged and units[i] then ranged(f,units[i])
                else f:SetAlpha(want) end
            else
                f.restShown=want
                f:SetAlpha(want)
            end
        end
    end
end
-- The player's full-health number and a meaningless power line step aside while resting.
local function tuck(on)
    if Rest.tucked==on and not on then return end
    Rest.tucked=on
    local u=F.units
    if not u then return end
    for _,card in ipairs({u.cards and u.cards.player,u.party and u.party.player}) do
        if type(card)=="table" then
            if card.amount then card.amount:SetAlpha(on and 0 or 1) end
            if card.power then card.power:SetAlpha(on and Rest.tuckPower and 0 or 1) end
        end
    end
end

-- Whether all is quiet now (see the top of the file).
function Rest.quiet()
    local v=F.current
    if type(v)~="table" or v.restFade~="Frames" and v.restFade~="Frames and bars" then return false end
    if C.locked() or ask(UnitAffectingCombat,"player")~=false then return false end
    if studioOpen() then return false end
    if ask(UnitExists,"target")~=false then return false end
    local full,tuckPower=vitals()
    if not full then return false end
    if casting() or groupFighting() then return false end
    for i=1,count do
        local f=pieces[i]
        if Rest.members[f] and C.visible(f) and type(f.IsMouseOver)=="function" and C.get(f.IsMouseOver,f)~=false then return false end
    end
    Rest.tuckPower=tuckPower
    return true
end
-- Back to full at once. restore: a fight is beginning; a secure piece is put back too.
function Rest.wake(restore)
    Rest.calm,Rest.still=0,false
    collect(F.current)
    if Rest.level~=1 or restore then
        Rest.level=1
        paint(restore)
    end
    tuck(false)
end
-- Reads the game again; anything happening wakes the HUD.
function Rest.check()
    collect(F.current)
    Rest.still=Rest.quiet()
    if not Rest.still then Rest.wake() return false end
    return true
end
-- The shared ticker's step.
function Rest.tick(dt)
    if not F.finite(dt) or dt<0 then return end
    Rest.wait=Rest.wait+dt
    if Rest.wait>=EVERY-1e-6 then
        Rest.wait=0
        if not Rest.check() then return end
    end
    if not Rest.still then return end
    Rest.calm=Rest.calm+dt
    if Rest.calm<DELAY then return end
    local floor=Rest.alpha(F.current)
    if Rest.level~=floor then
        local v=F.current
        if v.motion=="Still" or Rest.level<floor then Rest.level=floor
        else Rest.level=math.max(floor,Rest.level-dt*(1-floor)/EASE) end
        if not Rest.tucked then tuck(true) end
        paint()
    end
end

R.register("RestFade",{world=true,
    wanted=function()
        local v=F.current
        return (v.restFade=="Frames" or v.restFade=="Frames and bars") and (v.hud or v.raid) and true or false
    end,
    start=function(o)
        Rest.active=true
        Rest.clock=Rest.clock or CreateFrame("Frame")
        Rest.wait,Rest.calm=0,0
        Rest.clock:SetScript("OnUpdate",function(clock,dt)
            if not F.try("RestFade","tick",Rest.tick,dt) then clock:SetScript("OnUpdate",nil) R.stop(o,"Failed") end
        end)
        R.on(o,"PLAYER_REGEN_DISABLED",function() Rest.wake(true) end)
        for _,event in ipairs({"PLAYER_TARGET_CHANGED","@settings","PLAYER_ENTERING_WORLD","GROUP_ROSTER_UPDATE"}) do
            R.on(o,event,function() Rest.check() end)
        end
        for _,event in ipairs({"UNIT_HEALTH","UNIT_MAXHEALTH","UNIT_POWER_UPDATE","UNIT_MAXPOWER","UNIT_DISPLAYPOWER",
            "UNIT_SPELLCAST_START","UNIT_SPELLCAST_CHANNEL_START"}) do
            R.on(o,event,function(_,u)
                if C.hidden(u) or u~="player" then return end
                Rest.check()
            end)
        end
        Rest.wake()
    end,
    stop=function()
        Rest.active=false
        if Rest.clock then Rest.clock:SetScript("OnUpdate",nil) end
        Rest.still,Rest.calm=false,0
        collect(F.current)
        for f in pairs(Rest.members) do Rest.members[f]=nil end
        Rest.level=1
        paint(true)
        tuck(false)
    end})
-- (end quiet when idle)
