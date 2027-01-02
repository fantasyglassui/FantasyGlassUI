local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
-- (17.0 in Fantasy Glass UI: group cooldowns) A small panel in the 17.0 design, information only, with two rows:
--   Battle res: the charges left in the group's shared battle resurrection pool and the time to the next one. During
--   an encounter (and a whole Mythic+ run) retail answers C_Spell.GetSpellCharges(20484) (Rebirth) with that shared
--   pool for every class; outside one it has none, and the row shows a dash. WoW: Forever has no shared pool (each
--   resurrection keeps its own cooldown), so there the row is left out and the studio says why (foreverNote).
--   Bloodlust / Heroism: Ready while none of the Exhaustion kind is on you (Sated, Exhaustion, Temporal Displacement,
--   Fatigued, the evoker's Exhaustion), running while a lust buff is on you (with its own name and the time left),
--   otherwise Sated with the time until the group can lust again. Read with C_UnitAuras.GetPlayerAuraBySpellID.
-- groupCooldowns (Field, Off by default): Off / Dungeons and raids / Always in a group. Placed by Move (groupCdDX/DY).
-- A value the game hides (secret) is never compared or worked with: a count goes to SetFormattedText, a time to the
-- Cooldown swipe (the game's duration object, or its own times) with the game's countdown numbers; no "soon" then.
-- Nothing is pressed, cast or sent; the panel takes no clicks and nothing protected is touched.
local R,C,U=F.runtime,F.client,F.ui
local G={}
F.groupCd=G
G.REBIRTH=20484
-- Spell data only (the same ids on retail; WoW: Forever applies those of them it has).
G.sated={57724,57723,80354,264689,390435}     -- Sated, Exhaustion, Temporal Displacement, Fatigued, Exhaustion (evoker)
G.lust={2825,32182,80353,264667,390386}       -- Bloodlust, Heroism, Time Warp, Primal Rage, Fury of the Aspects
G.watched={}
for _,id in ipairs(G.sated) do G.watched[id]=true end
for _,id in ipairs(G.lust) do G.watched[id]=true end
G.tracked={}                                  -- aura instance ids seen at the last read (readable ones only)
G.modes={["Dungeons and raids"]=true,["Always in a group"]=true}
local W,ROW,TOP=224,24,28
G.size={W,TOP+2*ROW+4}
G.SOON=60

local function meaning(kind,key,typical) local m=F.style and F.style.meaning if m then return m(kind,key,nil,typical) end return typical end
-- A call whose result may be hidden: it comes back as it is (nil on a failed or missing call).
local function call(fn,...)
    if type(fn)~="function" then return end
    local ok,r=pcall(fn,...)
    if ok then return r end
end
local function plainNumber(x) if not C.hidden(x) and F.finite(x) then return x end end
-- A table's field, as it is (hidden or not); nil when the table itself is hidden or refuses.
local function raw(t,key)
    if type(t)~="table" or C.hidden(t) then return nil end
    local ok,x=pcall(function() return t[key] end)
    if ok then return x end
end
function G.clock(seconds)
    seconds=math.max(0,math.floor(seconds+.5))
    local h,m,s=math.floor(seconds/3600),math.floor(seconds/60)%60,seconds%60
    if h>0 then return string.format("%d:%02d:%02d",h,m,s) end
    return string.format("%d:%02d",m,s)
end

-- Where the panel should show now, for the values v.
local function instanceKind()
    local ok,inside,kind=pcall(_G.IsInInstance)
    if not ok or C.hidden(inside) or C.hidden(kind) then return nil end
    if inside and type(kind)=="string" then return kind end
end
function G.wanted(v)
    local mode=type(v)=="table" and v.groupCooldowns
    if not G.modes[mode] then return false end
    local kind=instanceKind()
    if kind=="party" or kind=="raid" then return true end
    return mode=="Always in a group" and C.get(_G.IsInGroup)==true
end

-- The shared battle res pool: nil when this game has none (WoW: Forever); {none=true}-style states otherwise.
function G.brez()
    if C.forever() then return nil end
    local info=call(C.method(rawget(_G,"C_Spell"),"GetSpellCharges"),G.REBIRTH)
    if info==nil then return {empty=true} end
    if C.hidden(info) or type(info)~="table" then return {hidden=true} end
    local st={charges=raw(info,"currentCharges"),max=raw(info,"maxCharges"),active=raw(info,"isActive"),
        start=raw(info,"cooldownStartTime"),duration=raw(info,"cooldownDuration")}
    local n,s,d=plainNumber(st.charges),plainNumber(st.start),plainNumber(st.duration)
    if n then
        st.count=n
        st.none=n<=0 or nil
    end
    if s and d and st.active==true and d>0 then st.ends=s+d end
    st.hidden=not n or (st.active==true and not st.ends) or nil
    return st
end
-- The group's lust: running (a lust buff on you), sated (an Exhaustion kind on you) or ready.
local function find(ids,tracked)
    local get=C.method(rawget(_G,"C_UnitAuras"),"GetPlayerAuraBySpellID")
    local first,firstId
    for _,id in ipairs(ids) do
        local aura=call(get,id)
        if aura~=nil then
            local inst=raw(aura,"auraInstanceID")
            if plainNumber(inst) then tracked[inst]=true end
            if first==nil then first,firstId=aura,id end
        end
    end
    return first,firstId
end
function G.lustState()
    local tracked={}
    local running,rid=find(G.lust,tracked)
    local sated,sid=find(G.sated,tracked)
    G.tracked=tracked
    local aura,id=running or sated,running and rid or sid
    if aura==nil then return {state="ready"} end
    local st={state=running and "running" or "sated",id=id,aura=aura,name=raw(aura,"name"),
        instance=raw(aura,"auraInstanceID"),expires=raw(aura,"expirationTime"),duration=raw(aura,"duration")}
    local e=plainNumber(st.expires)
    if e and e>0 then st.ends=e end
    return st
end

-- The panel ------------------------------------------------------------------------------------------------------
-- (one Move for everything) Where it stands: under the Mythic+ timer's place, moved by groupCdDX/groupCdDY (Move
-- mode), held on the screen. TOPRIGHT offsets from the screen's top right corner.
function G.height() return C.forever() and TOP+ROW+4 or G.size[2] end
function G.spot(v,sw,sh)
    local dx,dy=type(v)=="table" and v.groupCdDX or 0,type(v)=="table" and v.groupCdDY or 0
    local x,y=-86,-394
    if dx==0 and dy==0 then return x,y end
    sw=sw or UIParent:GetWidth()
    sh=sh or UIParent:GetHeight()
    local L=F.layout
    return x+L.hold(dx,sw+x-W,W,sw),y-L.hold(dy,-y,G.height(),sh)
end
local function place(p)
    p:ClearAllPoints()
    p:SetPoint("TOPRIGHT",UIParent,"TOPRIGHT",G.spot(F.current))
end
local function row(p,icon)
    local r={}
    r.row=U.box(p,0,TOP,W,ROW-2)
    r.row:EnableMouse(false)
    r.icon=r.row:CreateTexture(nil,"ARTWORK")
    r.icon:SetPoint("TOPLEFT",r.row,"TOPLEFT",12,-1)
    r.icon:SetSize(18,18)
    r.icon:SetTexCoord(.08,.92,.08,.92)
    local tex=call(C.method(rawget(_G,"C_Spell"),"GetSpellTexture"),icon)
    if tex~=nil then pcall(r.icon.SetTexture,r.icon,tex) end
    r.cd=CreateFrame("Cooldown",nil,r.row)
    r.cd:SetAllPoints(r.icon)
    r.cd:EnableMouse(false)
    pcall(r.cd.SetDrawEdge,r.cd,false)
    pcall(r.cd.SetSwipeColor,r.cd,0,0,0,.6)
    r.cd:Hide()
    r.name=U.label(r.row,38,0,104,ROW-2,"","label")
    r.value=U.label(r.row,142,0,W-154,ROW-2,"","label",nil,"RIGHT")
    return r
end
local function build()
    if G.panel then return G.panel end
    local p=U.box(UIParent,nil,nil,W,G.size[2])
    p:SetFrameStrata("MEDIUM")
    p:SetClampedToScreen(true)
    p:EnableMouse(false)
    p:Hide()
    p.bg=U.rect(p,0,0,W,G.size[2],{0,0,0})
    p.edge=U.rect(p,0,0,W,2,{1,1,1},"BORDER")
    p.title=U.label(p,12,6,W-24,18,F.T("Battle res and Bloodlust"),"small")
    p.brez=row(p,G.REBIRTH)
    p.lust=row(p,2825)
    place(p)
    G.panel=p
    return p
end
-- The rows in order: the battle res row only where the game has a shared pool.
local function arrange(p)
    local both=not C.forever()
    local h=G.height()
    p:SetSize(W,h)
    p.bg:SetSize(W,h)
    p.brez.row:SetShown(both)
    local y=TOP
    if both then
        p.brez.row:ClearAllPoints() p.brez.row:SetPoint("TOPLEFT",p,"TOPLEFT",0,-y)
        y=y+ROW
    end
    p.lust.row:ClearAllPoints() p.lust.row:SetPoint("TOPLEFT",p,"TOPLEFT",0,-y)
end
function G.paint(p,s)
    U.paint(p.bg,s.bg,.86)
    U.paint(p.edge,s.accent)
    F.type.set(p.title,"small",s)
    p.title:SetTextColor(unpack(s.muted or s.light))
    local number={kind="number"}
    for _,r in ipairs({p.brez,p.lust}) do
        F.type.set(r.name,"label",s)
        r.name:SetTextColor(unpack(s.light))
        F.type.set(r.value,"label",s,number)       -- tabular digits: the countdown never shifts
    end
end
-- The text written here, or by the game when a value is hidden.
local function put(label,fmt,x)
    if not C.hidden(x) then label:SetText(fmt:format(x)) return end
    if not pcall(label.SetFormattedText,label,fmt,x) then label:SetText("") end
end
local function colour(label,c) if c then label:SetTextColor(c[1],c[2],c[3]) end end
-- The swipe: the game's duration object first, then the times as they are (hidden or not). numbers: the game's own
-- countdown numbers (when our text cannot carry the time).
local function swipe(cd,object,start,duration,expires,numbers)
    pcall(cd.SetHideCountdownNumbers,cd,not numbers)
    if (object~=nil) and pcall(cd.SetCooldownFromDurationObject,cd,object) then cd:Show() return true end
    if expires~=nil and (C.hidden(expires) or C.hidden(duration)) then
        if pcall(cd.SetCooldownFromExpirationTime,cd,expires,duration) then cd:Show() return true end
    end
    if start~=nil and duration~=nil and pcall(cd.SetCooldown,cd,start,duration) then cd:Show() return true end
    pcall(cd.Clear,cd)
    cd:Hide()
    return false
end
local function stop(cd) pcall(cd.Clear,cd) cd:Hide() end
local function drawBrez(r,st,now,first)
    r.name:SetText(F.T("Battle res"))
    if not st then return end
    st.left=nil
    if st.empty then
        r.value:SetText("--")
        colour(r.value,{.6,.6,.6})
        stop(r.cd)
        return
    end
    if st.count then
        local text=tostring(st.count)
        if st.ends then
            st.left=math.max(0,st.ends-now)
            text=text.."   "..F.T("next").." "..G.clock(st.left)
        end
        r.value:SetText(text)
        colour(r.value,st.none and meaning("ready","notready",{1,.25,.25}) or meaning("ready","ready",{.30,.90,.40}))
    elseif st.charges~=nil then
        put(r.value,"%d",st.charges)
        colour(r.value,{1,1,1})
    else r.value:SetText("") end
    if not first then return end
    if st.ends and not st.hidden then
        swipe(r.cd,nil,st.start,st.duration,nil,false)
    elseif st.hidden then
        local object=call(C.method(rawget(_G,"C_Spell"),"GetSpellChargeDuration"),G.REBIRTH)
        if not swipe(r.cd,object,st.start,st.duration,nil,true) then stop(r.cd) end
    else stop(r.cd) end
end
local function drawLust(r,st,now,first)
    local T=F.T
    st.left,st.soon=nil,nil
    if st.state=="ready" then
        r.name:SetText(T("Bloodlust / Heroism"))
        r.value:SetText(T("Ready"))
        colour(r.value,meaning("ready","ready",{.30,.90,.40}))
        if first then stop(r.cd) end
        return
    end
    local word=st.state=="running" and T("Running") or T("Sated")
    if st.state=="running" and st.name~=nil and (C.hidden(st.name) or F.clean(st.name,64)) then put(r.name,"%s",st.name)
    else r.name:SetText(T("Bloodlust / Heroism")) end
    if st.ends then
        st.left=math.max(0,st.ends-now)
        st.soon=st.state=="sated" and st.left<=G.SOON or nil
        r.value:SetText(word.." "..G.clock(st.left))
    else r.value:SetText(word) end
    if st.state=="running" then colour(r.value,meaning("warning","info",{.59,.94,1}))
    else colour(r.value,st.soon and meaning("ready","waiting",{1,.85,.20}) or meaning("ready","notready",{1,.25,.25})) end
    if not first then return end
    local object
    if plainNumber(st.instance) then
        object=call(C.method(rawget(_G,"C_UnitAuras"),"GetAuraDuration"),"player",st.instance)
    end
    local d=st.duration
    local start=st.ends and plainNumber(d) and st.ends-d or nil
    if not swipe(r.cd,object,start,start and d or nil,st.expires,not st.ends) then stop(r.cd) end
end
-- first: a fresh read (the swipes set again); otherwise the countdown text only.
function G.draw(st,first)
    local p=build()
    local now=C.now()
    drawBrez(p.brez,st.brez,now,first)
    drawLust(p.lust,st.lust,now,first)
end

function G.hide()
    G.state=nil
    R.quiet("GroupCooldowns")
    if G.panel then G.panel:Hide() end
end
local function tick()
    local p,st=G.panel,G.state
    if not p or not st or not p:IsVisible() then return end
    -- A charge or an aura run out: read again; otherwise the countdown text only.
    if st.brez and st.brez.ends and st.brez.left and st.brez.left<=0 or st.lust.ends and st.lust.left and st.lust.left<=0 then
        G.refresh()
    else G.draw(st,false) end
end
function G.refresh()
    if not G.active or not G.wanted(F.current) then G.hide() return end
    local p=build()
    local st={brez=G.brez(),lust=G.lustState()}
    G.state=st
    if not p:IsShown() then
        G.paint(p,F.style.forView(F.current))
        arrange(p)
    end
    G.draw(st,true)
    if not p:IsShown() then
        p:Show()
        R.every("GroupCooldowns",.5,tick,G.owner)
    end
end
-- UNIT_AURA on you, read again only when a watched aura may have changed.
function G.auraChanged(unit,info)
    if C.hidden(unit) or unit~="player" then return false end
    if type(info)~="table" or C.hidden(info) then return true end
    local full=raw(info,"isFullUpdate")
    if C.hidden(full) or full==true then return true end
    local added=raw(info,"addedAuras")
    if C.hidden(added) then return true end
    if type(added)=="table" then
        for i=1,math.min(#added,64) do
            local id=raw(added[i],"spellId")
            if added[i]~=nil and (C.hidden(added[i]) or C.hidden(id) or G.watched[id]) then return true end
        end
    end
    for _,key in ipairs({"updatedAuraInstanceIDs","removedAuraInstanceIDs"}) do
        local list=raw(info,key)
        if C.hidden(list) then return true end
        if type(list)=="table" then
            for i=1,math.min(#list,64) do
                local id=list[i]
                if C.hidden(id) or G.tracked[id] then return true end
            end
        end
    end
    return false
end
local function start(o)
    G.active=true
    G.owner=o
    for _,ev in ipairs({"SPELL_UPDATE_CHARGES","ENCOUNTER_START","ENCOUNTER_END","PLAYER_ENTERING_WORLD","GROUP_ROSTER_UPDATE"}) do
        R.on(o,ev,G.refresh)
    end
    R.on(o,"UNIT_AURA",function(_,unit,info) if G.auraChanged(unit,info) then G.refresh() end end)
    R.on(o,"@settings",function()
        if G.panel then
            place(G.panel)
            if G.panel:IsShown() then G.paint(G.panel,F.style.forView(F.current)) end
        end
        G.refresh()
    end)
    G.refresh()
end
R.register("GroupCooldowns",{world=true,wanted=function()
    local v=F.current
    return type(v)=="table" and G.modes[v.groupCooldowns]==true
end,start=start,stop=function()
    G.active=false
    G.hide()
end})
-- (end group cooldowns)
