local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client
local B={}
F.gearView=B
local I,G=F.index,F.comparison
local p,owner,step,draw,refresh
local muted={.73,.84,.94}
local function clear(reason)
    R.cancel(owner,"scan")
    B.items,B.cursor,B.source,B.ready=nil,nil,nil,nil
    for _,b in ipairs(p.rows) do
        b:Hide() b.title:SetText("") b.badge:SetText("") b.bags:SetText("") b.bank:SetText("")
    end
    p.status:SetText(reason or "")
    p.badge:SetText("") p.page:SetText("")
end
local function stale()
    clear("Inventory changed. Refresh for current readings.")
end
local function valid(r)
    local now=I.equipped(r.slot)
    if not r.worn then return not now end
    return now and now.key==r.worn.key and now.link==r.worn.link and I.level(now)==r.level
end
local function open(b)
    if not B.ready then return end
    local r=B.items[b.slot]
    local best=r[B.pick]
    if not valid(r) then stale() return end
    if best then
        local now=I.recheck(best.row,true)
        if not now or now.link~=best.row.link or I.level(now)~=best.level then stale() return end
    end
    W.open(W.hub,G,{gearSlot=b.slot,bank=B.pick=="Bank",pick=best and best.row})
end
local function summary(c,r)
    if not c then return "—" end
    local delta=c.level and r.level and string.format("  (%+.1f)",c.level-r.level) or ""
    return (c.level or "?")..delta
end
draw=function()
    local list={}
    for _,entry in ipairs(G.slots) do
        local r=B.items[entry[1]]
        if B.filter=="All" or B.filter=="Condition" and r.condition and r.condition<B.threshold
            or B.filter=="Candidates" and r[B.pick] or B.filter=="Unknown" and not r.level then list[#list+1]=r end
    end
    local pages=math.max(1,math.ceil(#list/6))
    B.page=math.min(pages,math.max(1,B.page))
    p.page:SetText(B.page.." / "..pages)
    p.origin.caption:SetText(T("Compare").."  /  "..T(B.pick))
    p.filter.caption:SetText(T(B.filter))
    local function pct(d) return d and math.floor(d*100).."%" or "—" end
    for i,b in ipairs(p.rows) do
        local r=list[(B.page-1)*6+i]
        if r then
            b.slot=r.slot
            b.slotLabel:SetText(T(r.name))
            b.title:SetText(r.worn and r.worn.label or "No item confirmed")
            b.level:SetText(r.level or "—")
            b.badge:SetText(pct(r.condition))
            b.badge:SetTextColor(unpack(r.condition and r.condition<B.threshold and {1,.68,.31} or muted))
            b.bags:SetText(summary(r.Bags,r))
            b.bank:SetText(B.bank and summary(r.Bank,r) or T("Off"))
            b:highlight(false)
            b:Show()
        else b:Hide() end
    end
    p.status:SetText(#list.." slots    /    "..B.known.." equipped levels    /    "..B.worn.." below "..F.saved.gearWear.."% durability")
    p.badge:SetText(B.partial and "Partial scan. Verify in game." or "Observed items only")
end
local function schedule()
    if not R.schedule(owner,"scan",2,step) then clear("Scan interrupted. Refresh to retry.") end
end
step=function()
    if W.active~=B or not B.source then return end
    if C.locked() or B.bank and not F.windows.bank() then stale() return end
    local rows,why,nextIndex,limited=I.read(B.source,B.cursor,32)
    if limited or not nextIndex and why~="Visible entries only" and why~="Visible personal bank slots only" then B.partial=true end
    for _,r in ipairs(rows) do
        local slots=G.options(r)
        if not slots then B.partial=true
        elseif #slots>0 then
            local level=I.level(r)
            if not level then B.partial=true end
            for _,slot in ipairs(slots) do
                local current=B.items[slot][B.source]
                if not current or level and (not current.level or level>current.level) then
                    B.items[slot][B.source]={row=r,level=level}
                end
            end
        end
    end
    B.cursor=nextIndex
    if B.cursor then schedule()
    elseif B.source=="Bags" and B.bank then
        B.source="Bank"
        p.status:SetText("Reading visible personal bank slots…")
        schedule()
    else
        B.source=nil
        for _,r in pairs(B.items) do if not valid(r) then stale() return end end
        B.ready=true
        draw()
    end
end
refresh=function()
    clear()
    B.page=1
    p.scope:highlight(B.bank)
    p.origin.caption:SetText(T("Compare").."  /  "..T(B.pick))
    p.filter.caption:SetText(T(B.filter))
    if B.bank and not F.windows.bank() then clear("Open your personal bank and refresh, or turn off Include bank.") return end
    B.threshold=F.saved.gearWear/100
    B.known,B.worn,B.items,B.partial=0,0,{},false
    for _,entry in ipairs(G.slots) do
        local slot=entry[1]
        local r=I.equipped(slot)
        local _,d=G.condition(slot)
        local level=r and I.level(r)
        if level then B.known=B.known+1 end
        if r and d and d<B.threshold then B.worn=B.worn+1 end
        B.items[slot]={name=entry[2],slot=slot,worn=r,level=level,condition=r and d}
    end
    p.status:SetText("Reading accessible bags…")
    B.source="Bags" step()
end
local function build()
    p=U.panel(1156,674)
    B.panel=p
    F.art.heading(p,324,T("Gear review"),"masthead")
    p.filter=U.button(p,363,16,139,44,"",function()
        B.filter=({All="Candidates",Candidates="Condition",Condition="Unknown",Unknown="All"})[B.filter]
        B.page=1
        if B.ready then draw() else refresh() end
    end)
    p.scope=U.button(p,511,16,153,44,T("Include bank"),function()
        B.bank=not B.bank B.pick=B.bank and "Bank" or "Bags" refresh()
    end)
    p.origin=U.button(p,673,16,194,44,"",function()
        if not B.bank then p.badge:SetText("Enable Include bank first.") return end
        B.pick=B.pick=="Bank" and "Bags" or "Bank"
        B.page=1
        if B.ready then draw() else refresh() end
    end)
    p.refresh=U.button(p,876,16,123,44,T("Refresh"),refresh)
    p.back=U.button(p,1008,16,124,44,T("Back"),function() W.back("Field") end)
    p.status=U.label(p,24,79,775,48,"","entry")
    p.badge=U.label(p,804,79,326,48,"","copy",muted,"RIGHT")
    local columns={{16,143,"Slot"},{164,318,"Equipped"},{491,100,"Level"},{603,142,"Durability"},{756,165,"Bags"},{933,163,"Bank"}}
    for _,c in ipairs(columns) do U.label(p,c[1]+24,129,c[2],38,T(c[3]),"lead",muted) end
    p.rows={}
    for i=1,6 do
        local b=U.button(p,24,171+(i-1)*63,1108,55,"",open)
        for j,k in ipairs({"slotLabel","title","level","badge","bags","bank"}) do
            local c=columns[j]
            b[k]=U.label(b,c[1],0,c[2],55,"","copy",j==1 and muted or nil)
        end
        p.rows[i]=b
    end
    p.prev=U.button(p,24,577,134,47,T("Previous"),function() if B.ready then B.page=B.page-1 draw() end end)
    p.page=U.label(p,163,577,100,47,"","copy",muted,"CENTER")
    p.next=U.button(p,267,577,134,47,T("Next"),function() if B.ready then B.page=B.page+1 draw() end end)
    U.label(p,424,550,456,103,"Highest readable level per slot and change from equipped gear. Select a row to inspect it. Check eligibility in game.","lead",muted)
    p.kits=U.button(p,892,577,240,47,T("Gear snapshots"),function() W.open(W.hub,F.kitView) end)
end
owner=R.register("GearView",{wanted=function() return W.active==B end,
    start=function(o)
        for _,ev in ipairs({"PLAYER_EQUIPMENT_CHANGED","BAG_UPDATE","UPDATE_INVENTORY_DURABILITY","PLAYER_ENTERING_WORLD"}) do R.on(o,ev,stale) end
        for _,ev in ipairs({"PLAYERBANKSLOTS_CHANGED","BANKFRAME_CLOSED"}) do
            R.on(o,ev,function() if B.bank then stale() end end)
        end
        local elapsed=0
        p:SetScript("OnUpdate",function(_,dt)
            elapsed=elapsed+dt
            if elapsed<.25 then return end
            elapsed=0
            if B.items and B.bank and not F.windows.bank() then stale() end
        end)
    end})
function B.open(hub,request)
    if not p then build() end
    B.filter,B.bank="All",request=="bank"
    B.pick=B.bank and "Bank" or "Bags"
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values)))
    assert(R.start(owner))
    refresh()
end
function B.release()
    p:SetScript("OnUpdate",nil)
    R.stop(owner,"Dormant")
    clear()
end
