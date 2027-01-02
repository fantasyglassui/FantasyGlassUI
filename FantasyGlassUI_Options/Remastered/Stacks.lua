local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.stacks=B
local I=F.index
local owner,p,draw,scan
local filters={"Repeated IDs","Matching links","All"}
local function empty(msg)
    R.cancel(owner,"scan")
    B.index,B.list,B.selected,B.source,B.cursor=nil,nil,nil,nil,nil
    for _,b in ipairs(p.rows) do b.row=nil b:Hide() b.name:SetText("") end
    for _,b in ipairs(p.slots) do b:Hide() b.location:SetText("") end
    for _,b in ipairs({p.next,p.more,p.stock,p.market}) do b:Hide() end
    p.note:SetText(msg or "") p.title:SetText("") p.summary:SetText("") p.page:SetText("")
end
local function stale() empty("Containers changed. Refresh to review the new slots.") end
local function group(item)
    local byLink={}
    item.links,item.unreadable,item.matches=0,0,0
    for _,r in ipairs(item.stacks) do
        if r.link then
            local group=byLink[r.link]
            if not group then
                item.links=item.links+1
                group={index=item.links,count=0} byLink[r.link]=group
            end
            r.group=group
            group.count=group.count+1
            if group.count==2 then item.matches=item.matches+1 end
        else item.unreadable=item.unreadable+1 end
    end
end
local function handoff(view)
    local item=B.selected
    if not item then return end
    -- Recheck the displayed page. The destination starts its own fresh
    -- item-ID lookup, never a slot operation or a transfer of quantities.
    for i=1,5 do
        local r=item.stacks[(B.slot-1)*5+i]
        if r then
            local current=I.recheck(r,true)
            if not current or current.link~=r.link then return stale() end
        end
    end
    W.open(W.hub,view,tostring(item.id)..(view==F.market and " 1" or ""))
end
draw=function()
    local all=B.list
    if not all then return end
    local pages=math.max(1,math.ceil(#all/7))
    p.page:SetText(#all.."   /   "..T("Page").." "..B.page.." / "..pages)
    if pages>1 then p.next:Show() else p.next:Hide() end
    for i,b in ipairs(p.rows) do
        local item=all[(B.page-1)*7+i]
        b.row=item
        if item then
            b.name:SetText(item.label) b.qty:SetText(item.unknown and "?" or item.qty)
            b.slots:SetText(#item.stacks) b:highlight(item==B.selected) b:Show()
        else b:Hide() end
    end
    local item=B.selected
    local num=item and math.ceil(#item.stacks/5) or 0
    if num>1 then p.more.caption:SetText(T("Locations").."   "..B.slot.." / "..num) p.more:Show() else p.more:Hide() end
    for i,f in ipairs(p.slots) do
        local r=item and item.stacks[(B.slot-1)*5+i]
        if r then
            f.location:SetText(r.source)
            f.qty:SetText("× "..(r.amount or "?"))
            f.variant:SetText(r.group and T("Link").." "..r.group.index..(r.group.count>1 and "  *" or "") or "—")
            f:Show()
        else f:Hide() end
    end
    if not item then
        p.title:SetText(T("No matches")) p.summary:SetText("") p.stock:Hide() p.market:Hide() return
    end
    p.title:SetText("#"..item.id.."    "..item.label)
    p.summary:SetText(T("Distinct links").."   "..item.links.."      /      "..T("Unknown").."   "..item.unreadable)
    p.stock:Show() p.market:Show()
end
local function filter()
    p.filter.caption:SetText(T(filters[B.mode]))
    p.sort.caption:SetText(T(B.qty and "Quantity" or "Locations"))
    if B.source or not B.index then return end
    local all={}
    for _,item in pairs(B.index) do
        if B.mode==3 or B.mode==2 and item.matches>0 or B.mode==1 and #item.stacks>1 then all[#all+1]=item end
    end
    table.sort(all,function(a,b)
        local x=B.qty and (a.unknown and -1 or a.qty) or #a.stacks
        local y=B.qty and (b.unknown and -1 or b.qty) or #b.stacks
        if x~=y then return x>y end
        return a.id<b.id
    end)
    B.list,B.selected,B.page,B.slot=all,all[1],1,1 draw()
end
scan=function()
    if B.bank and not F.windows.bank() then return empty("Open the personal bank and refresh.") end
    local why=I.stockBatch(B)
    if why then
        for _,item in pairs(B.index) do group(item) end
        p.note:SetText(why..".  * means the exact slot link repeats. This does not establish stackability. Unknown quantities show ?.")
        return filter()
    end
    if not R.schedule(owner,"scan",2,scan) then stale() end
end
local function refresh()
    empty("Scanning visible slots…")
    B.index,B.source,B.cursor,B.partial={},"Bags",0,false
    p.scope.caption:SetText(T(B.bank and "Bags + bank" or "Bags"))
    scan()
end
local function build()
    p=U.panel(1136,675) B.panel=p
    F.art.heading(p,295,T("Stack review"),"masthead")
    p.scope=U.button(p,324,16,163,44,"",function() B.bank=not B.bank refresh() end)
    p.filter=U.button(p,497,16,193,44,"",function() B.mode=B.mode%3+1 filter() end)
    p.sort=U.button(p,700,16,142,44,"",function() B.qty=not B.qty filter() end)
    p.refresh=U.button(p,852,16,132,44,T("Refresh"),refresh)
    p.back=U.button(p,994,16,118,44,T("Back"),function() W.back("Field") end)
    U.label(p,38,86,237,42,T("Item"),"entry",muted)
    U.label(p,288,86,129,42,T("Quantity"),"copy",muted,"RIGHT")
    U.label(p,420,86,110,42,T("Stacks"),"copy",muted,"RIGHT")
    p.rows,p.slots={},{}
    for i=1,7 do
        local b=U.button(p,24,138+(i-1)*59,522,52,"",function(self) B.selected,B.slot=self.row,1 draw() end)
        b.name=U.label(b,14,0,266,52,"","entry")
        b.qty=U.label(b,285,0,108,52,"","entry",muted,"RIGHT")
        b.slots=U.label(b,399,0,106,52,"","entry",amber,"RIGHT")
        p.rows[i]=b
    end
    p.title=U.label(p,577,82,533,47,"","headline")
    p.summary=U.label(p,577,135,533,46,"","copy",muted)
    for i=1,5 do
        local f=U.box(p,nil,nil,534,49) W.move(f,p,577,193+(i-1)*57)
        U.rect(f,0,0,534,49,{.022,.046,.076})
        f.location=U.label(f,12,0,266,49,"","copy")
        f.qty=U.label(f,280,0,106,49,"","copy",muted,"RIGHT")
        f.variant=U.label(f,389,0,130,49,"","copy",amber,"RIGHT")
        p.slots[i]=f
    end
    p.more=U.button(p,577,491,534,48,"",function() B.slot=B.slot%math.ceil(#B.selected.stacks/5)+1 draw() end)
    p.page=U.label(p,29,563,313,38,"","copy",muted)
    p.next=U.button(p,358,558,188,47,T("Next"),function()
        B.page=B.page%math.ceil(#B.list/7)+1 B.selected,B.slot=B.list[(B.page-1)*7+1],1 draw()
    end)
    p.stock=U.button(p,577,558,261,47,T("Stock finder"),function() handoff(F.stock) end)
    p.market=U.button(p,850,558,261,47,T("Market"),function() handoff(F.market) end)
    p.note=U.label(p,24,610,1087,55,"","lead",muted)
end
owner=R.register("Stacks",{wanted=function() return W.active==B end,start=function(o)
    for _,ev in ipairs({"BAG_UPDATE","BAG_UPDATE_DELAYED","PLAYERBANKSLOTS_CHANGED","BANK_TABS_CHANGED","BANKFRAME_CLOSED","PLAYER_ENTERING_WORLD"}) do
        R.on(o,ev,function(event)
            if B.bank or event:find("^BAG_") or event=="PLAYER_ENTERING_WORLD" then stale() end
        end)
    end
    local elapsed=0
    p:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed>=.25 then
            elapsed=0
            if B.bank and B.index and not F.windows.bank() then stale() end
        end
    end)
end,stop=function() p:SetScript("OnUpdate",nil) end})
function B.open(hub)
    if not p then build() end
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values)))
    B.mode,B.qty,B.bank=1,false,false
    assert(R.start(owner)) filter() refresh()
end
function B.release() empty() R.stop(owner,"Dormant") end
