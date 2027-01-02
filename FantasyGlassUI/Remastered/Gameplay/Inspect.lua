local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local C=F.client
local Inspect={}
F.inspect=Inspect
local function integer(value,min,max)
    local n=tonumber(value)
    if F.finite(n) and n==math.floor(n) and n>=min and n<=max then return n end
end
-- This inspects a numbered slot. Never infer the binding or currently displayed page.
function Inspect.action(arg)
    local n=integer(arg,1,180)
    if not n then return "Use /fgui slot <1-180> for a numbered action slot." end
    local api=C_ActionBar
    local present=C.get(C.method(api,"HasAction"),n)
    local prefix="Action slot "..n.."   ·   "
    if present==false then return prefix.."Empty" end
    if present~=true then return prefix.."Availability unknown" end
    local usable=C.get(C.method(api,"IsUsableAction"),n)
    local state=usable==false and "Unusable" or usable==true and "Usable flag set" or "Usability unknown"
    local timer="Cooldown unknown"
    local cd=C.get(C.method(api,"GetActionCooldown"),n)         -- (17.0 in Fantasy Glass UI: C_ActionBar's, a table)
    if type(cd)=="table" then
        local ok,start,duration=pcall(function() return cd.startTime,cd.duration end)
        if ok and not C.hidden(start) and not C.hidden(duration) and F.finite(start) and F.finite(duration) and duration>=0 then
            timer=duration==0 and "No reported timer" or string.format("Timer length %.1f s",duration)
        end
    end
    return prefix..state.."   ·   "..timer
end
function Inspect.equipment(arg)
    local slot=integer(arg,1,19)
    if not slot then return "Use /fgui equipped <1-19>." end
    local id=C.number(GetInventoryItemID,"player",slot)
    if not id or id<1 then return "Equipment slot empty or unavailable." end
    local s="Slot "..slot.."   ·   Item "..id
    if type(GetInventoryItemDurability)=="function" then
        local ok,value,limit=pcall(GetInventoryItemDurability,slot)
        if ok and not C.hidden(value) and not C.hidden(limit) and F.finite(value) and F.finite(limit)
            and value>=0 and limit>0 then return s.."   ·   Durability "..value.."/"..limit end
    end
    return s.."   ·   Durability unavailable"
end
-- Copy only by deliberate selection. There is no send API, target lookup or private draft history.
function Inspect.copy(kind)
    Inspect.close()
    if C.locked() then return "Open a local copy out of combat." end
    local payload,title
    if kind=="needs" or kind=="all needs" or kind=="chain" then
        local w,why=F.providers.require("Workbench")
        if not w then return why end
        local data=F.providers.data("Workbench")
        if not data or not w.valid(data) or not data.id then return "No current project." end
        local summary,_,lines=w.summary(data,"",kind=="all needs",kind=="chain")
        if not lines then return summary end
        local missing={}
        for _,row in ipairs(lines) do
            if row.missing==nil then return "Bag coverage incomplete. No copy prepared." end
            if row.missing>0 then missing[#missing+1]=row.id.." x "..row.missing end
        end
        if #missing==0 then return "No missing materials." end
        payload=table.concat(missing,", ")
        if #payload>160 then return "List too long. Review individual projects." end
        title="Item IDs and shortages only  /  Local copy"
    elseif kind=="units" or kind=="groups" then
        payload=F.framePresets.encode(kind,F.saved)
        title="Applied "..kind.."   /   No bindings, character names or action slots"
    elseif kind=="layout" then
        payload=F.layout.export(F.saved)
        title="Applied geometry   /   Local copy"
    elseif kind=="pin" then
        local j=F.journal.get()
        if not j or not j.pin then return "No saved pin." end
        local point=j.pin
        payload=string.format("Map %d   %.1f, %.1f",point.map,point.x*100,point.y*100)
        title="Saved position only   /   Private label excluded"
    elseif kind=="map" then
        payload=F.field.here()
        if not payload then return "Position unavailable." end
        title="Current position   /   Local copy"
    elseif kind=="design" or kind=="" then
        payload=F.settings.export()
        title="Applied appearance and placement   /   Local copy"
    else return "/fgui copy design   ·   /fgui copy map   ·   /fgui copy pin   ·   needs   ·   all needs" end
    local U=F.ui
    if not Inspect.box then
        local p=U.panel(610,216)
        Inspect.box=p
        p.title=U.label(p,22,16,566,38,"",18)
        U.rect(p,22,70,566,44,{.01,.02,.04})
        local edit=U.box(p,32,70,546,44,"EditBox")
        p.input=edit
        edit:SetAutoFocus(false)
        edit:SetFontObject(GameFontHighlight)
        edit:SetMaxLetters(240)
        local function close() p:Hide() end
        edit:SetScript("OnEscapePressed",close)
        edit:SetScript("OnEnterPressed",close)
        p:SetScript("OnEvent",close)
        p:SetScript("OnHide",function()
            if p.watched then p:UnregisterEvent(p.watched) p.watched=nil end
            edit:ClearFocus()
            edit:SetText("")
        end)
        U.label(p,22,124,402,72,"Ctrl+C to copy. Choose the destination yourself. Nothing is sent.",15)
        U.button(p,446,144,142,46,F.T("Close"),close)
    end
    local p=Inspect.box
    p.title:SetText(title)
    U.fit(p)
    local watch=(kind=="needs" or kind=="all needs" or kind=="chain") and "BAG_UPDATE"
        or kind=="map" and "ZONE_CHANGED_NEW_AREA"
    if watch then
        local ok,accepted=pcall(p.RegisterEvent,p,watch)
        if ok and accepted~=false then p.watched=watch
        elseif watch=="BAG_UPDATE" then return "Bag changes cannot be monitored. No copy prepared." end
    end
    p:Show()
    p.input:SetText(payload)
    p.input:SetFocus()
    p.input:HighlightText()
end
function Inspect.close()
    if Inspect.box then Inspect.box:Hide() end
end
