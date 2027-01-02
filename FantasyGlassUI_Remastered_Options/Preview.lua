local F=_G.FantasyGlassUI17
if not F then return end
-- (17.0 in Fantasy Glass UI: previews show you) The studio's previews show the real player in place of the sample
-- people: your name, class colour, level, class medallion (Vitality's emblem path), role and your power type's colour;
-- your group's members (names, classes, roles), topped up with samples to fill the layout; your target when one is
-- selected; boss and arena rows stay labelled samples unless such a fight is on. Health and power stay the sample's
-- fixed fractions: no real amount is read here. Names are read with UnitName alone; a secret name is kept as it is and
-- only ever handed to the game's text writers (Vitality's V.draw), never joined or compared; an unreadable one falls
-- back to the sample. previewSelf (Studio > Appearance, on) turns it all off for players who stream or record.
-- While the studio is open (Hub.lua P.begin / P.finish) GROUP_ROSTER_UPDATE and PLAYER_TARGET_CHANGED redraw the
-- open preview; closed, nothing listens.
local C,R=F.client,F.runtime
local P={watchers={}}
F.preview=P
local roles={TANK=true,HEALER=true,DAMAGER=true}
function P.on(v)
    v=v or F.current
    return type(v)~="table" or v.previewSelf~=false
end
-- A name as the game gives it: a plain name, or a secret one kept as it is (true second); nil when unreadable.
local function nameOf(unit)
    if type(UnitName)~="function" then return end
    local ok,name=pcall(UnitName,unit)
    if not ok then return end
    if C.hidden(name) then return name,true end
    if F.clean(name,128) then return name end
end
local function colour(t,key)
    local c=type(t)=="table" and type(key)=="string" and t[key] or nil
    if type(c)=="table" and F.finite(c.r) and F.finite(c.g) and F.finite(c.b) then return {c.r,c.g,c.b} end
end
local function roleOf(unit)
    local r=C.get(UnitGroupRolesAssigned,unit)
    if roles[r] then return r end
end
local function ownRole()
    local r=roleOf("player")
    if r then return r end
    local A=F.roleProfiles                      -- (solo: the role of your spec, as role profiles read it)
    if A and A.role then
        local ok,role=pcall(function() return A.role(A.spec() or nil) end)
        if ok and roles[role] then return role end
    end
end
local function levelOf(unit)
    local n=C.number(UnitLevel,unit)
    if n and n>0 and n<1000 and n%1==0 then return n end
end
local function powerOf(unit)
    if type(UnitPowerType)~="function" then return end
    local ok,_,token=pcall(UnitPowerType,unit)
    if not ok or C.hidden(token) or type(token)~="string" or not token:match("^[%u_]+$") then return end
    return token,colour(rawget(_G,"PowerBarColor"),token)
end
local reactions={"hostile","hostile","hostile","neutral","friendly","friendly","friendly","friendly"}
local reactionInk={hostile={1,.32,.28},neutral={1,.84,.3},friendly={.38,.9,.44}}
local function reactionOf(unit,v)
    local n=C.number(UnitReaction,unit,"player")
    local key=n and reactions[n]
    if not key then return end
    local m=F.style and F.style.meaning
    local ink=m and m("reaction",key,v,reactionInk[key]) or reactionInk[key]
    return key,ink
end
-- One person on a copy of the sample: who they are is real, the amounts stay the sample's. nil when unreadable.
local function person(unit,base,full,v)
    local name=nameOf(unit)
    if name==nil then return nil end
    local m=F.copy(base)
    m.name,m.real,m.unit,m.sample=name,true,unit,nil
    m.class=F.vitality and F.vitality.class(unit) or nil
    m.nameColour=m.class and colour(rawget(_G,"RAID_CLASS_COLORS"),m.class) or nil
    m.role=unit=="player" and ownRole() or roleOf(unit)
    m.level,m.powerType,m.powerColour,m.reaction=nil,nil,nil,nil
    if full then
        m.level=levelOf(unit)
        m.powerType,m.powerColour=powerOf(unit)
    end
    if unit=="target" and C.get(UnitIsPlayer,unit)~=true then
        m.class=nil
        m.reaction,m.nameColour=reactionOf(unit,v)
    end
    return m
end
-- Your frame's sample: you.
function P.self(base,v)
    if not P.on(v) then return base end
    return person("player",base,true,v) or base
end
-- The target's sample: the target you have, or the sample.
function P.target(base,v)
    if not P.on(v) or C.get(UnitExists,"target")~=true then return base end
    return person("target",base,true,v) or base
end
local function isSelf(unit) return C.get(UnitIsUnit,unit,"player")==true end
-- Your group's other members, in roster order: raid1-40 in a raid, party1-4 in a party; none alone.
function P.members(v,limit)
    local list={}
    if not P.on(v) then return list end
    limit=limit or 40
    local raid=C.get(IsInRaid)==true
    for i=1,raid and 40 or 4 do
        if #list>=limit then break end
        local unit=(raid and "raid" or "party")..i
        if C.get(UnitExists,unit)==true and not isSelf(unit) then list[#list+1]=unit end
    end
    return list
end
-- Your i-th member on sample base, or the sample.
function P.member(i,base,v)
    local unit=P.members(v,i)[i]
    return unit and person(unit,base,false,v) or base
end
-- Party rows: yourself first when asked (from selfSample), then your members, then the samples to fill the rest.
P.sampleSelf={name="Mira",class="MAGE",role="DAMAGER",hp=.78,power=.64}
function P.party(samples,v,withSelf,selfSample)
    local out={}
    if withSelf then out[1]=P.self(selfSample or P.sampleSelf,v) end
    local members=P.members(v,#samples)
    local used=0
    for _,base in ipairs(samples) do
        local m
        while not m and used<#members do
            used=used+1
            m=person(members[used],base,false,v)
        end
        out[#out+1]=m or base
    end
    return out
end
-- Raid cells: the real roster (yourself included, once) in roster order, then samples; sample(j) makes cell j's.
function P.raid(sample,count,v)
    local units={}
    if P.on(v) then
        if C.get(IsInRaid)==true then
            for i=1,40 do
                local unit="raid"..i
                if C.get(UnitExists,unit)==true then units[#units+1]=unit end
            end
        else
            units[1]="player"
            for _,unit in ipairs(P.members(v,4)) do units[#units+1]=unit end
        end
    end
    local out,k={},1
    for j=1,count do
        local base=sample(j)
        local m
        while not m and k<=#units do
            m=person(units[k],base,false,v)
            k=k+1
        end
        out[j]=m or base
    end
    return out
end
-- Boss and arena rows: labelled samples ("Boss 1   /   Onyxia"), or the real one while boss1-5 / arena1-5 exists. A
-- secret name stands alone (it cannot be joined to the label).
function P.opponents(kind,names,v)
    local label=kind=="boss" and "Boss " or "Arena "
    local out={}
    for i,sample in ipairs(names) do
        local unit=kind..i
        local name,hidden
        if P.on(v) and C.get(UnitExists,unit)==true then name,hidden=nameOf(unit) end
        if name==nil then out[i]={name=label..i.."   /   "..sample,sample=true}
        elseif hidden then out[i]={name=name,real=true}
        else out[i]={name=label..i.."   /   "..name,real=true} end
    end
    return out
end
-- Draw a preview card: the unit card as the HUD draws it (with no unit, so nothing live is read), then the class
-- colour on the name and the power type's colour on the power line; a sample gets the card's own inks back.
function P.draw(card,m)
    local unit=m.real and m.unit or nil
    if unit then
        if card.previewUnit==nil then card.previewKept=card.previewMira end
        card.previewMira=false
    elseif card.previewUnit then
        card.previewMira=card.previewKept
    end
    if card.previewUnit~=unit then card.portraitDirty=true end
    card.previewUnit=unit
    F.units.draw(card,m)
    local name=card.name
    if m.nameColour then
        if not card.previewInk then card.previewInk={name:GetTextColor()} end
        name:SetTextColor(unpack(m.nameColour))
    elseif card.previewInk then
        name:SetTextColor(unpack(card.previewInk))
        card.previewInk=nil
    end
    local power=card.power
    if power and m.powerColour then
        if card.powerFile then power:SetVertexColor(unpack(m.powerColour)) else F.ui.paint(power,m.powerColour) end
        card.previewPower=true
    elseif power and card.previewPower then
        if card.powerFile then power:SetVertexColor(1,1,1) else F.ui.paint(power,card.powerColour or {1,1,1}) end
        card.previewPower=nil
    end
    return card
end
-- While the studio is open: a roster or target change redraws what is open (each watcher checks it is showing).
function P.watch(fn) P.watchers[#P.watchers+1]=fn end
function P.redraw()
    if not P.active then return end
    if P.isOpen and not P.isOpen() then P.finish() return end      -- (the studio went without its close: stop)
    for _,fn in ipairs(P.watchers) do F.try("StudioPreview","redraw",fn) end
end
local owner=R.register("StudioPreview",{wanted=function() return P.active==true end,
    start=function(o)
        for _,ev in ipairs({"GROUP_ROSTER_UPDATE","PLAYER_TARGET_CHANGED"}) do
            R.on(o,ev,function() R.schedule(o,"redraw",2,P.redraw) end)
        end
    end})
function P.begin()
    P.active=true
    R.start(owner)
end
function P.finish()
    P.active=false
    R.stop(owner,"Dormant")
end
