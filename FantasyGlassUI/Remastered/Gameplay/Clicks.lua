local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
-- (17.0 in Fantasy Glass UI: clickable party and raid frames; click-casting) 17.0's party rows (Units.lua) and raid
-- cells (Raid.lua) each sit in a secure unit button (SecureUnitButtonTemplate) made by the game's own group header
-- (SecureGroupHeaderTemplate), as the game's raid frames and 16.x's raid frames (FantasyGlassUI/RaidFrames.lua) do:
-- a left click targets, a right click opens the unit menu, the pointer over one shows the unit's tooltip. The header
-- gives each button its unit and places it, in a fight too (a roster change), so a button never targets someone
-- else; the 17.0 card inside draws whatever unit its button has (the "unit" attribute, followed by OnAttributeChanged).
-- The add-on itself only makes, sets up, places, shows and hides a header out of combat; a state driver (the game's)
-- shows it in a party or raid and hides it otherwise, in a fight too. Every button is made out of combat
-- (startingIndex, see K.prime) so none has to be made in a fight; one the game makes anyway gets its setup from the
-- header's snippet (initialConfigFunction, run by the game in its restricted code).
-- Click-casting (clickCast, off by default): the player puts spells, macros (by name), Target or Menu on the mouse
-- buttons with or without Shift, Ctrl or Alt, per spec (clickSpec1-4, Configuration/Settings.lua S.clickList; the
-- studio page is FantasyGlassUI_Options/Remastered/ClickCasting.lua). They go on the buttons as the game's secure
-- attributes (shift-type1 "spell", shift-spell1 774, ...), out of combat only: a change asked for in a fight waits for
-- PLAYER_REGEN_ENABLED. The header carries them too, so a button made in a fight has them. The player clicks; the game
-- casts. Nothing is ever cast, targeted or pressed by the add-on.
local C=F.client
local K={headers={},pending=nil,late={}}
F.clicks=K
K.PARTY="[group:raid] hide; [group:party] show; hide"
K.RAID="[group:raid] show; hide"
K.MODS={[""]="",s="shift-",c="ctrl-",a="alt-"}
-- The setup each button gets, in the game's restricted code: its size, target and menu, the header's bindings, then
-- 17.0's card (CallMethod, plain code). Only its own frame handles, no add-on name.
K.INIT=[[
local header=self:GetParent()
self:SetWidth(header:GetAttribute("fguiW") or 100)
self:SetHeight(header:GetAttribute("fguiH") or 40)
self:SetAttribute("*type1","target")
self:SetAttribute("*type2","togglemenu")
local n=header:GetAttribute("fguiClicks") or 0
for i=1,n do
    local k=header:GetAttribute("fguiClickKey"..i)
    if k then self:SetAttribute(k,header:GetAttribute("fguiClickValue"..i)) end
end
header:CallMethod("fguiInit",self:GetName())
]]
-- The game's own answer (as Opponents.lua): at PLAYER_REGEN_DISABLED a secure frame can still be set up; at
-- PLAYER_REGEN_ENABLED it can again, whichever listener hears the event first.
local function locked() return C.get(InCombatLockdown)~=false end
K.locked=locked

-- The children the header has made, in order.
function K.each(header,fn)
    if not header then return end
    local i=1
    while true do
        local b=header:GetAttribute("child"..i)
        if type(b)~="table" then return end
        fn(b,i)
        i=i+1
    end
end
local function tip(self)
    local t=rawget(_G,"GameTooltip")
    local unit=self:GetAttribute("unit")
    if type(t)~="table" or type(unit)~="string" then return end
    pcall(function()
        if type(GameTooltip_SetDefaultAnchor)=="function" then GameTooltip_SetDefaultAnchor(t,self) else t:SetOwner(self,"ANCHOR_LEFT") end
        t:SetUnit(unit)
        t:Show()
    end)
end
local function untip()
    local t=rawget(_G,"GameTooltip")
    if type(t)=="table" and t.Hide then pcall(t.Hide,t) end
end
-- A button's 17.0 card, made the first time the button has a unit (a plain frame: fine in a fight too), so a player
-- who never raids never pays for forty raid cards.
function K.card(b)
    if not b.card17 then
        b.card17=b.header17.fguiSpec.card(b)
        b.card17.button17=b
    end
    return b.card17
end
-- A new button (plain code, from the snippet): the unit it follows, the tooltip. RegisterForClicks is the add-on's
-- call, so out of combat only; a button made in a fight clicks left only until the fight ends.
local function init(header,name)
    local b=type(name)=="string" and _G[name]
    if type(b)~="table" or b.fguiReady then return end
    b.fguiReady,b.header17=true,header
    local spec=header.fguiSpec
    b:HookScript("OnAttributeChanged",function(self,key,value)
        if key~="unit" then return end
        if type(value)=="string" then K.card(self) spec.assign(self,value)
        elseif self.card17 then spec.assign(self,nil) end
    end)
    b:HookScript("OnEnter",tip)
    b:HookScript("OnLeave",untip)
    if locked() then
        -- (made in a fight: the snippet gave it the header's set; remember which, to take it off later)
        K.late[#K.late+1]=b
        b.fguiClickKeys,b.fguiClickSig=header.fguiClickKeys,header.fguiClickSig
    else
        b:RegisterForClicks("AnyUp")
        K.dress(b,header)
    end
    local unit=b:GetAttribute("unit")
    if type(unit)=="string" then K.card(b) spec.assign(b,unit) end
end
-- Makes a header (out of combat). spec: size (how many buttons), card(button) -> a 17.0 card, assign(button,unit).
function K.header(name,spec)
    if locked() then return end
    local h=CreateFrame("Frame",name,UIParent,"SecureGroupHeaderTemplate")
    h.fguiSpec=spec
    h.fguiInit=init
    h:SetAttribute("template","SecureUnitButtonTemplate")
    h:SetAttribute("initialConfigFunction",K.INIT)
    h:SetAttribute("fguiW",100)
    h:SetAttribute("fguiH",40)
    h:SetAttribute("sortMethod","INDEX")
    K.headers[#K.headers+1]=h
    K.bind(h)
    K.prime(h,spec.size)
    K.listen()
    return h
end
-- Every button made now, out of combat: the header makes as many as a startingIndex below 1 asks for, then goes
-- back to 1 and hides the ones without a unit (the game's own code, SecureGroupHeaders.lua configureChildren).
function K.prime(h,size)
    if locked() or not F.finite(size) or size<1 then return end
    local shown=h:IsShown()
    h:SetAttribute("unitsPerColumn",nil)
    h:Show()
    h:SetAttribute("startingIndex",1-size)
    h:SetAttribute("startingIndex",1)
    if not shown then h:Hide() end
end
-- Sets a header up (out of combat): its attributes (nil removes one), the buttons' size, where it stands (TOP or
-- TOPLEFT of it, from the screen's top left) and whether the game shows it (a state driver) or it stays hidden.
-- In a fight the last wish is kept and put in place when the fight ends. Returns true when done now.
function K.config(h,want)
    if not h then return false end
    if locked() then h.fguiWaiting,h.fguiWant=true,want K.wait() return false end
    h.fguiWaiting,h.fguiWant=nil,nil
    if not want or not want.show then
        if h.fguiDriven then h.fguiDriven=nil UnregisterStateDriver(h,"visibility") end
        h:Hide()
        return true
    end
    local changed=false
    h:SetAttribute("_ignore","attributeChanges")
    for k,value in pairs(want.attrs) do
        if value==false then value=nil end
        if h:GetAttribute(k)~=value then h:SetAttribute(k,value) changed=true end
    end
    h:SetAttribute("_ignore",nil)
    local w,hh=want.attrs.fguiW,want.attrs.fguiH
    K.each(h,function(b) if b:GetWidth()~=w or b:GetHeight()~=hh then b:SetSize(w,hh) changed=true end end)
    h:ClearAllPoints()
    h:SetPoint(want.point,UIParent,"TOPLEFT",want.x,-want.y)
    if h.fguiDriven~=want.show then
        h.fguiDriven=want.show                  -- (first: the driver may show it at once, and its buttons' units count)
        RegisterStateDriver(h,"visibility",want.show)
    end
    if changed and h:IsVisible() then           -- (the header lays its buttons out again, once)
        h.fguiRev=(h.fguiRev or 0)+1
        h:SetAttribute("fguiRev",h.fguiRev)
    end
    return true
end
-- Whether a header is set to show (the driver is on): its buttons' units count.
function K.active(h) return h and h.fguiDriven~=nil end

-- The bindings -------------------------------------------------------------------------------------------------
function K.spec()
    local get=C.method(rawget(_G,"C_SpecializationInfo"),"GetSpecialization")
    local i=get and C.number(get)
    if i and i>=1 and i<=4 and i%1==0 then return i end
    return 1
end
-- The list for the current spec while clickCast is on; empty while it is off (or the string is not valid).
function K.list(v)
    v=v or F.current
    if type(v)~="table" or v.clickCast~=true then return {} end
    return F.settings.clickList(v["clickSpec"..K.spec()]) or {}
end
-- The attributes a list asks for, as key/value pairs in order.
function K.attributes(list)
    local out={}
    for _,b in ipairs(list) do
        local prefix,n=K.MODS[b.mod] or "",b.button
        if b.kind=="spell" then
            out[#out+1]={prefix.."type"..n,"spell"} out[#out+1]={prefix.."spell"..n,b.value}
        elseif b.kind=="macro" then
            out[#out+1]={prefix.."type"..n,"macro"} out[#out+1]={prefix.."macro"..n,b.value}
        elseif b.kind=="target" then out[#out+1]={prefix.."type"..n,"target"}
        elseif b.kind=="menu" then out[#out+1]={prefix.."type"..n,"togglemenu"} end
    end
    return out
end
local function signature(pairs_)
    local t={}
    for i,p in ipairs(pairs_) do t[i]=p[1].."="..tostring(p[2]) end
    return table.concat(t,";")
end
-- One button: the old set off, the new one on (out of combat; the caller checks).
function K.dress(b,header)
    local set=K.current or {}
    local sig=K.currentSig or ""
    if b.fguiClickSig==sig then return end
    for _,key in ipairs(b.fguiClickKeys or {}) do b:SetAttribute(key,nil) end
    b:SetAttribute("*type1","target")
    b:SetAttribute("*type2","togglemenu")
    local keys={}
    for i,p in ipairs(set) do b:SetAttribute(p[1],p[2]) keys[i]=p[1] end
    b.fguiClickKeys,b.fguiClickSig=keys,sig
end
-- The header's copy, for buttons the game makes later.
function K.bind(h)
    local set=K.current or {}
    local sig=K.currentSig or ""
    if h.fguiClickSig==sig then return end
    h:SetAttribute("_ignore","attributeChanges")
    for i=1,math.max(tonumber(h:GetAttribute("fguiClicks")) or 0,#set) do   -- (a number or nothing; anything else counts as none)
        local p=set[i]
        h:SetAttribute("fguiClickKey"..i,p and p[1] or nil)
        h:SetAttribute("fguiClickValue"..i,p and p[2] or nil)
    end
    h:SetAttribute("fguiClicks",#set)
    h:SetAttribute("_ignore",nil)
    local keys={}
    for i,p in ipairs(set) do keys[i]=p[1] end
    h.fguiClickSig,h.fguiClickKeys=sig,keys
end
-- Puts the current bindings on every header and button. Out of combat; in a fight it waits. Returns true when done.
function K.apply()
    local set=K.attributes(K.list())
    K.current,K.currentSig=set,signature(set)
    if locked() then
        local stale=false
        for _,h in ipairs(K.headers) do if h.fguiClickSig~=K.currentSig then stale=true end end
        if stale then K.pending=true K.wait() end
        return false
    end
    K.pending=nil
    for _,h in ipairs(K.headers) do
        K.bind(h)
        K.each(h,function(b) K.dress(b,h) end)
    end
    return true
end

-- The end of a fight (and a spec change): what waited is put in place.
function K.finish()
    if locked() then return end
    if K.waiter then K.waiter:UnregisterEvent("PLAYER_REGEN_ENABLED") end
    for _,b in ipairs(K.late) do b:RegisterForClicks("AnyUp") end
    K.late={}
    for _,h in ipairs(K.headers) do if h.fguiWaiting then K.config(h,h.fguiWant) end end
    K.apply()
end
function K.wait()
    K.listen()
    K.waiter:RegisterEvent("PLAYER_REGEN_ENABLED")
end
function K.listen()
    if K.waiter then return end
    K.waiter=CreateFrame("Frame")
    K.waiter:RegisterEvent("PLAYER_SPECIALIZATION_CHANGED")
    K.waiter:SetScript("OnEvent",function(_,event,unit)
        if event=="PLAYER_SPECIALIZATION_CHANGED" and (C.hidden(unit) or unit~=nil and unit~="player") then return end
        F.try("Clicks","finish",K.finish)
    end)
end

-- The studio's list: the player's known helpful spells from the spell book (C_SpellBook), no passive, off-spec or
-- future ones, each once, by name. Each {id=, name=, icon=}. Empty where the client has no spell book API.
function K.spells()
    local out,seen={},{}
    local book=rawget(_G,"C_SpellBook")
    local lines=C.method(book,"GetNumSpellBookSkillLines")
    local lineInfo=C.method(book,"GetSpellBookSkillLineInfo")
    local itemInfo=C.method(book,"GetSpellBookItemInfo")
    local helpful=C.method(book,"IsSpellBookItemHelpful")
    local bank=rawget(_G,"Enum") and Enum.SpellBookSpellBank and Enum.SpellBookSpellBank.Player
    local spellType=rawget(_G,"Enum") and Enum.SpellBookItemType and Enum.SpellBookItemType.Spell
    local count=lines and C.number(lines)
    if not (count and lineInfo and itemInfo and helpful) then return out end
    for l=1,math.min(count,40) do
        local info=C.get(lineInfo,l)
        local first,size=type(info)=="table" and info.itemIndexOffset,type(info)=="table" and info.numSpellBookItems
        if F.finite(first) and F.finite(size) then
            for slot=first+1,first+math.min(size,500) do
                local item=C.get(itemInfo,slot,bank)
                if type(item)=="table" and (not spellType or item.itemType==spellType) and item.isPassive~=true and item.isOffSpec~=true
                    and C.get(helpful,slot,bank)==true then
                    local id,name=item.spellID,item.name
                    if F.finite(id) and id>0 and id%1==0 and not seen[id] and F.clean(name,64) then
                        seen[id]=true
                        out[#out+1]={id=id,name=name,icon=item.iconID}
                    end
                end
            end
        end
    end
    table.sort(out,function(a,b) return a.name<b.name end)
    return out
end
-- A binding's words for the studio: Target, Menu, a spell's name (or #id), a macro's name.
function K.describe(b)
    if not b then return "" end
    if b.kind=="target" then return F.T("Target") end
    if b.kind=="menu" then return F.T("Menu") end
    if b.kind=="macro" then return F.T("Macro").." "..b.value end
    if type(b.value)=="number" then
        local get=C.method(rawget(_G,"C_Spell"),"GetSpellName")
        local name=get and C.get(get,b.value)
        if F.clean(name,64) then return name end
        return "#"..b.value
    end
    return b.value
end
-- (end clickable party and raid frames; click-casting)
