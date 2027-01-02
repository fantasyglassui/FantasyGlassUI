local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
-- (17.0 in Fantasy Glass UI: boss debuffs) Under each of 17.0's boss frames (Gameplay/Opponents.lua), a row of small
-- icons for the debuffs on that boss: the player's own (bossAuras Mine) or the whole group's (Group), so a raider can
-- watch dots, armor and damage debuffs on every boss at once. arenaAuras does the same on the arena frames;
-- bossAuraCount is the most icons in a row. Each icon has the game's cooldown swipe and countdown for the time left,
-- and its stack count.
-- Secret aura data (Forever and retail 12.x): an icon goes straight to SetTexture, a duration to the Cooldown (the
-- game's duration object where the client has one, else its start and length, else the raw expiry and length through
-- SetCooldownFromExpirationTime), a count to SetText; nothing is compared or worked out from a secret field. A group
-- source the client keeps secret cannot be told from a stranger's, so the row falls back to the player's own.
-- The row is a plain frame on the 17.0 card, never protected: it updates in a fight. Its layout (sizes and places) is
-- set out of combat only, in Opponents' O.sync, and the column's step keeps room for it (O.auraRow).
-- Information only: nothing is cast or pressed.
local C,L,U,R=F.client,F.layout,F.ui,F.runtime
local B={shown={}}
F.bossAuras=B
local O=F.opponents
-- A field of a client aura table, as it is (it may be secret); nothing when it cannot be read.
local function get(t,k)
    local ok,v=pcall(function() return t[k] end)
    if ok then return v end
end
local function mode(unit)
    local k=O.tokens[unit]
    return k and O.auraMode(F.current,k.kind) or "Off"
end
-- The player, their pet or vehicle, a party or raid member or their pets. A readable name only.
local function grouped(source)
    if type(source)~="string" then return false end
    if source=="player" or source=="pet" or source=="vehicle" then return true end
    if source:match("^party%d") or source:match("^raid%d") or source:match("^partypet%d") or source:match("^raidpet%d") then return true end
    return C.get(UnitIsUnit,source,"player")==true or C.get(UnitPlayerOrPetInRaid,source)==true
        or C.get(UnitPlayerOrPetInParty,source)==true
end
-- The debuffs to show on a unit, in the game's order, at most cap. Mine: the client's own "HARMFUL|PLAYER" filter.
-- Group: "HARMFUL" with a group source; a secret source anywhere sends the whole row back to Mine.
-- The client's tables are used at once and never kept.
function B.scan(unit,wanted,cap,paint)
    local query=C.method(rawget(_G,"C_UnitAuras"),"GetAuraDataByIndex")
    if not query then return 0 end
    local filter=wanted=="Group" and "HARMFUL" or "HARMFUL|PLAYER"
    local list,index={},{}
    for i=1,40 do
        local ok,r=pcall(query,unit,i,filter)
        if not ok then break end
        if not C.hidden(r) then
            if type(r)~="table" then break end
            local include=true
            if wanted=="Group" then
                local source=get(r,"sourceUnit")
                if C.hidden(source) then return B.scan(unit,"Mine",cap,paint) end
                include=grouped(source)
            end
            if include then
                list[#list+1]=r
                index[#list]=i                           -- (17.0 in Fantasy Glass UI: icon tooltips) the game's index
                if #list>=cap then break end
            end
        end
    end
    for i,r in ipairs(list) do paint(i,r,index[i],filter) end
    return #list
end
-- The time left: the game's swipe and countdown numbers. Returns whether a timer shows.
local function timer(cd,unit,r,id,known)
    local api=rawget(_G,"C_UnitAuras")
    local getDuration=C.method(api,"GetAuraDuration")
    if getDuration and known then
        local ok,object=pcall(getDuration,unit,id)
        if ok and (C.hidden(object) or object) and pcall(cd.SetCooldownFromDurationObject,cd,object) then return true end
    end
    local expires,duration=get(r,"expirationTime"),get(r,"duration")
    if C.hidden(expires) or C.hidden(duration) then
        return pcall(cd.SetCooldownFromExpirationTime,cd,expires,duration)
    end
    if F.finite(expires) and F.finite(duration) and duration>0 and expires>0 then
        return pcall(cd.SetCooldown,cd,expires-duration,duration)
    end
    return false
end
local function count(slot,unit,r,id,known)
    local display=C.method(rawget(_G,"C_UnitAuras"),"GetAuraApplicationDisplayCount")
    if display and known then
        local ok,text=pcall(display,unit,id,2,99)
        if ok and pcall(slot.count.SetText,slot.count,text) then return end
    end
    local n=get(r,"applications")
    if not C.hidden(n) and F.finite(n) and n>1 then slot.count:SetText(tostring(math.floor(n)))
    else slot.count:SetText("") end
end
-- One icon: texture, timer and count from the aura as the game gives them. Remembers a readable instance id, so a
-- UNIT_AURA about something else can be skipped; a secret one means the row is always read again.
local function paint(slot,unit,r,seen,index,filter)
    local icon=get(r,"icon")
    if not C.hidden(icon) and not icon or not pcall(slot.icon.SetTexture,slot.icon,icon) then return false end
    local id=get(r,"auraInstanceID")
    slot.unit,slot.auraID,slot.index,slot.filter=unit,id,index,filter   -- (17.0 in Fantasy Glass UI: icon tooltips)
    local known=C.hidden(id) or id~=nil
    if C.hidden(id) or not F.finite(id) then seen.opaque=true else seen[id]=true end
    if timer(slot.cd,unit,r,id,known) then slot.cd:Show()
    else
        pcall(slot.cd.Clear,slot.cd)
        slot.cd:Hide()
    end
    count(slot,unit,r,id,known)
    B.ink(slot,r)
    slot:Show()
    return true
end
-- (17.0 in Fantasy Glass UI: icons that match) An icon's border: the design's aura ring (auraTrim, with rims) just
-- outside it, or a thin edge in the design's accent (its 1 px backing); the time left in 17.0's timer text (U.font at
-- 12, as the aura rows' times, smaller on a small icon). Out of combat, with the layout (B.fit).
local white={1,1,1}
function B.dress(s,st,v,size)
    s.style=st
    local file=type(st)=="table" and st.rims and v and v.auraTrim~=false and type(st.path)=="string" and st.path.."aura_ring" or nil
    s.ringed=F.art.layer(s,"trim",file,-2,-2,size+4,size+4,.92,"OVERLAY") and true or false
    U.paint(s.base,s.ringed and {0,0,0} or (type(st)=="table" and st.accent) or {0,0,0},.85)
    local get=s.cd.GetCountdownFontString
    if type(get)=="function" then
        local ok,fs=pcall(get,s.cd)
        if ok and type(fs)=="table" and fs.SetFont then U.font(fs,math.min(12,math.max(8,size-6))) end
    end
end
-- A debuff of a kind the game says plainly: its border (the ring, or the thin edge) in its meaning colour (colour
-- vision, F.style.meaning); a secret or unknown kind: the design's own border. Works in a fight (textures only).
function B.ink(s,r)
    local kind=get(r,"dispelName")
    local c
    if not C.hidden(kind) and type(kind)=="string" then
        local typical=F.units and F.units.effectInk and F.units.effectInk[kind]
        local m=F.style and F.style.meaning
        if m then c=m("debuff",kind,nil,typical) else c=typical end
    end
    if s.ringed and s.trim then
        local k=c or white
        s.trim:SetVertexColor(k[1],k[2],k[3],1)
    elseif not s.ringed then
        U.paint(s.base,c or (type(s.style)=="table" and s.style.accent) or {0,0,0},.85)
    end
end
-- (17.0 in Fantasy Glass UI: icon tooltips) Hovering an icon shows the game's tooltip for that debuff: by its aura
-- instance ID (SetUnitDebuffByAuraInstanceID, the ID passed as the game gave it, a secret one too), else by its index
-- with the row's filter (SetUnitAura) on a client without that call. A secret ID the client refuses: no tooltip (the
-- index is never used for a debuff whose ID cannot be read). Motion only: a click goes through (O.hover).
function B.tip(s)
    local unit,id,index,filter=s.unit,s.auraID,s.index,s.filter
    if type(unit)~="string" or id==nil and index==nil then return end
    O.tip(s,function(t)
        local byID=t.SetUnitDebuffByAuraInstanceID
        if id~=nil and type(byID)=="function" and pcall(byID,t,unit,id,filter) then return true end
        if C.hidden(id) or not F.finite(index) then return false end
        return pcall(t.SetUnitAura,t,unit,index,filter)
    end)
end
-- (end icon tooltips)
local function slot(row)
    local s=CreateFrame("Frame",nil,row)
    if not (O.hover and O.hover(s,B.tip)) then s:EnableMouse(false) end   -- (17.0 in Fantasy Glass UI: icon tooltips)
    s.base=s:CreateTexture(nil,"BACKGROUND")
    s.base:SetAllPoints(s)
    U.paint(s.base,{0,0,0},.85)
    s.icon=s:CreateTexture(nil,"ARTWORK")
    s.icon:SetTexCoord(.08,.92,.08,.92)
    s.cd=CreateFrame("Cooldown",nil,s)
    s.cd:SetAllPoints(s.icon)
    s.cd:EnableMouse(false)
    pcall(s.cd.SetDrawEdge,s.cd,false)
    pcall(s.cd.SetSwipeColor,s.cd,0,0,0,.6)
    pcall(s.cd.SetHideCountdownNumbers,s.cd,false)
    s.cd:Hide()
    s.count=s:CreateFontString(nil,"OVERLAY","GameFontHighlight")
    s.count:SetJustifyH("RIGHT")
    s:Hide()
    return s
end
B.slot=slot
-- Out of combat only (O.sync): the row's place under the card (and its cast line) and its icons' sizes. v nil: off.
function B.fit(card,unit,v,w,y)
    B.layout(card,v and O.auraMode(v,O.tokens[unit].kind) or "Off",v,w,y)
    B.shown[unit]=nil
end
-- The row's layout for a choice (Off: hidden). B.fit and the samples below.
function B.layout(card,wanted,v,w,y)
    local row=card.auras
    if wanted=="Off" then
        if row then row.mode=nil row:Hide() end
        return
    end
    if not row then
        row=CreateFrame("Frame",nil,card)
        row:EnableMouse(false)
        row.slots={}
        card.auras=row
    end
    local okStyle,style=pcall(F.style.forView,v)
    if not okStyle then style=nil end
    local line=select(2,L.groupMetrics(v))
    local size=line-2
    local cap=math.min(v.bossAuraCount or 6,math.floor((w+2)/(size+2)))
    for i=#row.slots+1,cap do row.slots[i]=slot(row) end
    for i,s in ipairs(row.slots) do
        L.place(s,row,(i-1)*(size+2),0)
        s:SetSize(size,size)
        s.icon:ClearAllPoints()
        s.icon:SetPoint("TOPLEFT",s,"TOPLEFT",1,-1)
        s.icon:SetSize(size-2,size-2)
        s.count:ClearAllPoints()
        s.count:SetPoint("BOTTOMRIGHT",s,"BOTTOMRIGHT",1,0)
        s.count:SetSize(size,math.floor(size/2)+2)
        U.font(s.count,math.max(9,math.floor(size/2)))
        B.dress(s,style,v,size)
        s:Hide()
    end
    L.place(row,card,0,y+2)
    row:SetSize(w,size)
    row.mode,row.cap=wanted,cap
    return row
end
-- (17.0 in Fantasy Glass UI: designer cues and test mode) A sample row under a sample boss or arena row (the designer's
-- preview and /fgui preview frames), while its setting (bossAuras or arenaAuras) is on: sample debuff icons drawn with
-- the live row's own parts (borders in their debuff type's colour, a stack count). No game data is read; no tooltips.
B.samples={{"Interface\\Icons\\Spell_Shadow_AbominationExplosion","Magic"},{"Interface\\Icons\\Ability_Warrior_Sunder",nil,3},
    {"Interface\\Icons\\Spell_Shadow_CurseOfTounges","Curse"},{"Interface\\Icons\\Ability_Hunter_Pet_Spider","Poison"}}
function B.sample(card,kind,v,w,y)
    local row=B.layout(card,O.auraMode(v,kind),v,w,y)
    if not row then return 0 end
    local used=0
    for i,s in ipairs(row.slots) do
        local d=B.samples[(i-1)%#B.samples+1]
        s.unit,s.auraID,s.index,s.filter=nil,nil,nil,nil
        if i<=math.min(row.cap,3) and pcall(s.icon.SetTexture,s.icon,d[1]) then
            pcall(s.cd.Clear,s.cd)
            s.cd:Hide()
            s.count:SetText(d[3] and tostring(d[3]) or "")
            B.ink(s,{dispelName=d[2]})
            s:Show()
            used=used+1
        else s:Hide() end
    end
    row:SetShown(used>0)
    return used
end
-- (end designer cues and test mode)
-- Draws a unit's row from what the game says now, with the layout O.sync last set. Works in a fight.
function B.draw(unit)
    local b=O.buttons[unit]
    local row=b and b.card.auras
    if not row then return end
    local wanted=row.mode
    if not wanted or mode(unit)=="Off" or not b.card:IsShown() or C.get(UnitExists,unit)~=true then
        for _,s in ipairs(row.slots) do s:Hide() end
        row:Hide()
        B.shown[unit]=nil
        return
    end
    local seen={}
    local used=0
    B.scan(unit,wanted,row.cap,function(_,r,index,filter)
        local s=row.slots[used+1]
        if s and paint(s,unit,r,seen,index,filter) then used=used+1 end
    end)
    for i=used+1,#row.slots do row.slots[i]:Hide() end
    B.shown[unit]=seen
    row:SetShown(used>0)
end
-- Whether a UNIT_AURA can change the row: a full update, a new harmful (or unreadable) aura, or a change to one shown.
function B.needed(unit,info)
    local seen=B.shown[unit]
    if not seen or seen.opaque or C.hidden(info) or type(info)~="table" then return true end
    local ok,full,added,removed,updated=pcall(function()
        return info.isFullUpdate,info.addedAuras,info.removedAuraInstanceIDs,info.updatedAuraInstanceIDs
    end)
    if not ok or C.hidden(full) or full then return true end
    if C.hidden(added) or C.hidden(removed) or C.hidden(updated) then return true end
    if type(added)=="table" then
        for _,a in ipairs(added) do
            if C.hidden(a) or type(a)~="table" then return true end
            local harmful=get(a,"isHarmful")
            if C.hidden(harmful) or harmful~=false then return true end
        end
    end
    for _,ids in pairs({removed or false,updated or false}) do
        if type(ids)=="table" then
            for _,id in ipairs(ids) do
                if C.hidden(id) or seen[id] then return true end
            end
        end
    end
    return false
end
function B.start(o)
    B.readers=B.readers or {}
    R.on(o,"UNIT_AURA",function(_,unit,info)
        if C.hidden(unit) or not O.tokens[unit] or mode(unit)=="Off" then return end
        if not B.needed(unit,info) then return end
        B.readers[unit]=B.readers[unit] or function() B.draw(unit) end
        if not R.schedule(o,"bossAuras/"..unit,2,B.readers[unit]) then B.draw(unit) end
    end)
end
