local F=_G.FantasyGlassUI17
if not F then return end
local U,W,T,I,R,C=F.ui,F.workspace,F.T,F.index,F.runtime,F.client
local B={}
F.comparison=B
local p,owner,scan,refresh,draw
local muted={.73,.84,.94}
local slots={{1,"Head"},{2,"Neck"},{3,"Shoulder"},{15,"Cloak"},{5,"Chest"},{9,"Wrist"},{10,"Hands"},{6,"Waist"},
    {7,"Legs"},{8,"Feet"},{11,"Ring 1"},{12,"Ring 2"},{13,"Trinket 1"},{14,"Trinket 2"},{16,"Main hand"},{17,"Off hand"}}
local names={}
for _,entry in ipairs(slots) do names[entry[1]]=entry[2] end
-- Inventory types indicate comparison candidates only. Neither slot matching
-- nor a higher level establishes eligibility or a recommendation to equip.
local match={HEAD={1},NECK={2},SHOULDER={3},CLOAK={15},CHEST={5},ROBE={5},WRIST={9},HAND={10},
    WAIST={6},LEGS={7},FEET={8},FINGER={11,12},TRINKET={13,14},WEAPON={16,17},WEAPONMAINHAND={16},
    WEAPONOFFHAND={17},["2HWEAPON"]={16},RANGED={16},RANGEDRIGHT={16},SHIELD={17},HOLDABLE={17}}
local function options(row)
    local get=C.method(C_Item,"GetItemInfoInstant")
    if type(get)~="function" then return end
    local ok,id,_,_,loc=pcall(get,row.link or row.id)
    if not ok or C.hidden(id) or id~=row.id or C.hidden(loc) then return end
    if loc=="" then return {} end
    if not F.clean(loc,60) then return end
    return match[loc:match("^INVTYPE_(%w+)$")]
end
local function supports(row,slot)
    for _,n in ipairs(options(row) or {}) do if n==slot then return true end end
end
local function condition(slot)
    if type(GetInventoryItemDurability)~="function" then return end
    local ok,a,b=pcall(GetInventoryItemDurability,slot)
    if ok and not C.hidden(a) and not C.hidden(b) and F.finite(a) and F.finite(b) and b>0 and a>=0 and a<=b then
        return string.format("Durability   %d / %d",a,b),a/b
    end
end
B.slots,B.options,B.condition=slots,options,condition
local function card(c,r,equipped)
    c.name:SetText(r and r.label or equipped and "No readable equipment" or "No selection")
    c.location:SetText(r and r.source.."    /    ID "..r.id or "")
    local n=r and I.level(r)
    c.level:SetText(n and "Item level   "..n or "Item level   —")
    c.extra:SetText(r and (equipped and (condition(r.slot) or "Durability unavailable") or
        ((r.bank and "Bank stack   " or "Bag stack   ")..(r.amount or "—"))) or "")
    c.icon:Hide()
    if r then
        local icon=F.finite(r.texture) and r.texture>0 and r.texture or F.style.root.."gem_diamond"
        c.icon:SetTexture(icon)
        c.icon:Show()
    end
    return n
end
local function clear()
    R.cancel(owner,"scan")
    B.pick,B.reference,B.checked=nil,nil,nil
    B.values,B.index,B.cursor,B.expected,B.partial,B.skipped={},1,nil,nil,false,0
    card(p.left,nil,true)
    card(p.right,nil,false)
    p.delta:SetText("Level difference unavailable")
    p.page:SetText("—")
end
local function stale()
    clear()
    p.note:SetText("Inventory changed. Refresh before comparing.")
end
draw=function()
    if B.bank and not F.windows.bank() then stale() p.note:SetText("Open the personal bank to compare.") return end
    local old=B.values[B.index]
    local candidate=old and I.recheck(old,true)
    if old and (not candidate or not supports(candidate,B.slot)) then stale() return end
    local reference=I.equipped(B.slot)
    if B.checked and ((B.reference and (not reference or B.reference.key~=reference.key or B.reference.link~=reference.link))
        or (not B.reference and reference)) then stale() return end
    B.reference,B.checked=reference,true
    local a=card(p.left,reference,true)
    local b=card(p.right,candidate,false)
    B.expected=candidate
    p.delta:SetText(a and b and string.format("%s item minus %s     %+.1f levels",B.bank and "Bank" or "Bag",names[B.slot],b-a) or "Level difference unavailable")
    p.page:SetText((candidate and B.index or 0).." / "..#B.values)
    local message=B.cursor and "Reading inventory…" or #B.values==0 and "No matching item confirmed." or "Check effects and requirements in game."
    if B.partial or B.skipped>0 then message=message.." Partial coverage." end
    p.note:SetText(message)
end
scan=function()
    if W.active~=B or C.locked() then return end
    if B.bank and not F.windows.bank() then stale() p.note:SetText("Open the personal bank to compare.") return end
    local rows,reason,cursor,partial=I.read(B.bank and "Bank" or "Bags",B.cursor,32)
    B.partial=B.partial or partial or reason=="Bag lookup unavailable." or reason=="Partial scan" or reason=="Partial bank scan" or reason=="Bank containers unavailable."
    for _,r in ipairs(rows) do
        local candidates=options(r)
        if not candidates then B.skipped=B.skipped+1 end
        for _,id in ipairs(candidates or {}) do
            if id==B.slot then
                B.values[#B.values+1]=r
                if B.pick and r.key==B.pick.key and r.link==B.pick.link and r.amount==B.pick.amount then
                    B.index=#B.values
                    B.pick=nil
                end
            end
        end
    end
    B.cursor=cursor
    if cursor and not R.schedule(owner,"scan",2,scan) then B.cursor=nil B.partial=true end
    if not B.cursor and B.pick then stale() return end
    if B.pick then p.note:SetText("Checking the selected slot…") else draw() end
end
refresh=function(slot,pick)
    clear()
    B.checked,B.reference,B.pick=false,nil,pick
    B.slot=slot
    p.scope.caption:SetText(T(B.bank and "Bank" or "Bags"))
    p.scope:highlight(B.bank)
    p.right.heading:SetText(T(B.bank and "Bank candidate" or "Bag candidate"))
    for id,b in pairs(p.slots) do b:highlight(slot==id) end
    p.slot:SetText(T(names[slot]))
    scan()
end
local function browse(direction)
    if #B.values==0 or B.pick then return end
    B.index=(B.index-1+direction)%#B.values+1
    draw()
end
local function build()
    p=U.panel(1080,655)
    B.panel=p
    F.art.heading(p,418,T("Equipment comparison"),"poster")
    p.matrix=U.button(p,441,16,145,44,T("Gear review"),function() W.open(W.hub,F.gearView,B.bank and "bank" or nil) end)
    p.scope=U.button(p,595,16,104,44,"",function() B.bank=not B.bank refresh(B.slot) end)
    p.refresh=U.button(p,707,16,100,44,T("Refresh"),function() refresh(B.slot) end)
    p.book=U.button(p,815,16,117,44,T("Fieldbook"),function() W.open(W.hub,F.fieldbook,"Bags") end)
    p.back=U.button(p,940,16,114,44,T("Back"),function() W.back("Field") end)
    p.slots={}
    for i,entry in ipairs(slots) do
        local slot=entry[1]
        p.slots[slot]=U.button(p,24+(i-1)%8*130,81+math.floor((i-1)/8)*52,122,45,T(entry[2]),function()
            local keep=B.expected and supports(B.expected,slot) and B.expected
            refresh(slot,keep)
        end)
    end
    local function panel(x,heading)
        local t={}
        U.rect(p,x,205,505,246,{.012,.027,.049})
        t.heading=U.label(p,x+19,212,470,43,T(heading),"entry",muted)
        t.icon=p:CreateTexture(nil,"ARTWORK")
        t.icon:SetSize(42,42)
        W.move(t.icon,p,x+19,268)
        t.name=U.label(p,x+72,253,416,68,"","section")
        t.location=U.label(p,x+19,319,465,32,"","lead",muted)
        t.level=U.label(p,x+19,353,465,45,"","feature")
        t.extra=U.label(p,x+19,399,465,34,"","copy",muted)
        return t
    end
    p.left,p.right=panel(24,"Equipped"),panel(550,"Bag candidate")
    p.slot=U.label(p,221,212,287,42,"","copy",muted,"RIGHT")
    p.delta=U.label(p,25,466,516,60,"","section")
    p.previous=U.button(p,550,475,144,46,T("Previous"),function() browse(-1) end)
    p.page=U.label(p,704,475,185,46,"","copy",muted,"CENTER")
    p.next=U.button(p,904,475,150,46,T("Next"),function() browse(1) end)
    p.note=U.label(p,26,537,1026,48,"","copy")
    U.label(p,26,586,1026,42,"Slot type only. Compare rings and trinkets separately. No equip, sale or transfer actions.","lead",muted)
end
owner=R.register("GearComparison",{
    wanted=function() return W.active==B end,
    start=function(o)
        for _,event in ipairs({"BAG_UPDATE","PLAYER_EQUIPMENT_CHANGED","UPDATE_INVENTORY_DURABILITY","PLAYER_ENTERING_WORLD"}) do
            R.on(o,event,stale)
        end
        for _,ev in ipairs({"PLAYERBANKSLOTS_CHANGED","BANKFRAME_CLOSED"}) do
            R.on(o,ev,function() if B.bank then stale() end end)
        end
        local elapsed=0
        p:SetScript("OnUpdate",function(_,dt)
            elapsed=elapsed+dt
            if elapsed<.25 then return end
            elapsed=0
            if B.bank and (B.cursor or B.checked) and not F.windows.bank() then stale() end
        end)
    end})
function B.open(hub,request)
    if not p then build() end
    F.art.panel(p,F.style.forView(F.settings.effective(hub.draft.values)))
    assert(R.start(owner))
    B.bank=type(request)=="table" and request.bank==true or false
    p.scope.caption:SetText(T(B.bank and "Bank" or "Bags"))
    p.scope:highlight(B.bank)
    p.right.heading:SetText(T(B.bank and "Bank candidate" or "Bag candidate"))
    if type(request)=="table" and names[request.gearSlot] then
        local pick=request.pick
        if pick and (not I.recheck(pick,true) or not supports(pick,request.gearSlot)) then
            B.slot=request.gearSlot
            stale()
            p.slot:SetText(T(names[B.slot]))
            for id,b in pairs(p.slots) do b:highlight(id==B.slot) end
            return
        end
        refresh(request.gearSlot,pick)
    elseif type(request)=="table" then
        local row=I.recheck(request,true)
        local ids=row and options(row)
        if not row or not ids or not ids[1] then
            B.slot=1
            for id,b in pairs(p.slots) do b:highlight(id==1) end
            p.slot:SetText(T(names[1]))
            stale()
            p.note:SetText("No supported slot type. Refresh a slot or return to Fieldbook.")
            return
        end
        if row.bag then refresh(ids[1],row) else refresh(names[row.slot] and row.slot or ids[1]) end
    else
        local slot=tonumber(request)
        refresh(names[slot] and slot or 1)
    end
end
function B.release()
    p:SetScript("OnUpdate",nil)
    R.stop(owner,"Dormant")
    clear()
    B.pick,B.reference,B.checked=nil,nil,nil
end
