local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.allocation=B
local p,owner,refresh,draw
local function clear(reason)
    R.cancel(owner,"count")
    B.result,B.scan=nil,nil
    for _,list in ipairs({p.projects,p.items}) do
        for _,b in ipairs(list) do b:Hide() b.row=nil b.title:SetText("") b.note:SetText("") end
    end
    for _,b in ipairs({p.more,p.next,p.raise,p.lower}) do b:Hide() end
    p.title:SetText("") p.total:SetText("")
    p.info:SetText(reason or "Inventory or projects changed. Refresh the simulation.")
end
local function stale(_,key)
    if key=="Workbench" then B.source,B.order=nil,nil end
    clear()
end
local function expired()
    local t=B.result and B.result.totals
    if not t or not t.untilTime then return false end
    local now=C.number(time)
    return not now or now<t.at or now>t.untilTime
end
local function openStock(self)
    local r=self.row
    if not r or expired() or B.source~=P.data("Workbench") or C.count(r.id)~=r.actual then return clear() end
    W.open(W.hub,F.stock,tostring(r.id))
end
local function amount(n)
    return n and string.format("%.0f",n) or "?"
end
draw=function()
    if not B.result then return end
    local list=B.result.projects
    local start=math.floor((B.selected-1)/6)*6
    if #list>6 then p.next:Show() else p.next:Hide() end
    for i,b in ipairs(p.projects) do
        local index=start+i
        local row=list[index]
        if row then
            b.index=index
            b.title:SetText(index.."    "..row.name)
            b.note:SetText(row.covered.." / "..#row.rows.." "..T("Covered").."    ·    "..row.short.." "..T("Short")..(row.unknown>0 and "    ·    "..row.unknown.." ?" or ""))
            b:highlight(index==B.selected)
            b:Show()
        else b:Hide() end
    end
    if B.selected>1 then p.raise:Show() else p.raise:Hide() end
    if B.selected<#list then p.lower:Show() else p.lower:Hide() end
    local row=list[B.selected]
    p.title:SetText(row.name.."    /    × "..row.batches..(B.prices and "    ·    "..amount(row.cost).." "..T("copper") or ""))
    if #row.rows>6 then p.more:Show() else p.more:Hide() end
    for i,b in ipairs(p.items) do
        local r=row.rows[(B.page-1)*6+i]
        b.row=r
        if r then
            b.title:SetText(F.index.title(r.id))
            b.note:SetText("#"..r.id.."    ·    "..T("Bags").." "..amount(r.actual).."    /    "..T("All").." "..r.goal)
            b.use:SetText(amount(r.taken).." / "..r.need)
            b.missing:SetText(amount(r.missing))
            b.money:SetText(B.prices and amount(r.cost) or "–")
            if r.taken and r.taken>0 then b.fill:SetWidth(208*r.taken/r.need) b.fill:Show() else b.fill:Hide() end
            b:Show()
        else b:Hide() end
    end
    local t=B.result.totals
    p.total:SetText(t and ((t.total and T("Total") or T("Subtotal")).."   "..amount(t.known).." "..T("copper").."    ·    "..t.priced.." / "..t.short.." priced") or B.result.reason or "Select Prices to request Gold.")
    p.info:SetText(B.result.funded and ("At current quotes, your balance covers the first "..B.result.funded.." of "..#list.." projects in this order, before fees. Select an item to find it.")
        or "Move projects to change priority. Only direct materials in bags are counted. Select an item to find its stacks.")
end
refresh=function()
    clear()
    p.prices:highlight(B.prices)
    local w,why=P.require("Workbench")
    if not w then return clear(why or "Workbench unavailable.") end
    local source=P.data("Workbench")
    if not source or not w.valid(source) or not source.id then return clear("Add a Workbench project first.") end
    if B.source~=source then B.source,B.order,B.selected,B.page=source,w.titles(source),1,1 end
    local ids=w.materialIDs(source)
    local progress={next=1,observed={}}
    B.scan=progress
    local function batch()
        if B.scan~=progress then return end
        if source~=P.data("Workbench") or C.locked() then return clear() end
        local last=math.min(#ids,progress.next+23)
        for i=progress.next,last do
            local id=ids[i]
            progress.observed[id]=C.count(id)
        end
        progress.next=last+1
        if last<#ids then
            p.info:SetText("Reading bag counts    /    "..last.." of "..#ids)
            if not R.schedule(owner,"count",2,batch) then clear("Queue busy. Refresh to try again.") end
            return
        end
        B.scan=nil
        B.result,why=w.allocate(source,B.order,B.prices,progress.observed)
        if not B.result then return clear(why) end
        draw()
    end
    batch()
end
local function shift(n)
    if not B.result then return end
    local i=B.selected
    local j=i+n
    if not B.order[j] then return end
    B.order[i],B.order[j]=B.order[j],B.order[i]
    B.selected,B.page=j,1
    refresh()
end
local function build()
    p=U.panel(1136,688) B.panel=p
    F.art.heading(p,423,T("Material allocation"),"masthead")
    p.prices=U.button(p,448,16,139,44,T("Prices"),function() B.prices=not B.prices refresh() end)
    p.prices.helpText="Load Gold for current manual shortage prices. A question mark means cost or coverage is unknown."
    p.budget=U.button(p,599,16,194,44,T("Project budget"),function() W.open(W.hub,F.budgetBook,"all") end)
    p.refresh=U.button(p,805,16,153,44,T("Refresh"),refresh)
    p.back=U.button(p,970,16,142,44,T("Back"),function() W.back("Field") end)
    U.label(p,24,83,368,43,T("Project priority"),"banner")
    p.title=U.label(p,440,83,668,43,"","headline")
    U.label(p,24,128,380,32,"Simulation only    /    First project uses stock first","lead",muted)
    for i,col in ipairs({{"Item",12,213},{"Assigned / need",242,175},{"Short",427,87},{"Cost",524,130}}) do
        U.label(p,440+col[2],128,col[3],32,T(col[1]),"lead",muted,i==1 and "LEFT" or "RIGHT")
    end
    p.projects,p.items={},{}
    for i=1,6 do
        local y=170+(i-1)*66
        local b=U.button(p,24,y,389,60,"",function(self) B.selected,B.page=self.index,1 draw() end)
        b.title=U.label(b,14,1,357,30,"","entry")
        b.note=U.label(b,14,31,357,25,"","lead",muted)
        p.projects[i]=b
        local r=U.button(p,440,y,672,60,"",openStock)
        r.title=U.label(r,12,1,228,28,"","entry")
        r.note=U.label(r,12,29,239,24,"","label",muted)
        r.use=U.label(r,256,0,161,60,"","entry",nil,"RIGHT")
        r.missing=U.label(r,427,0,87,60,"","entry",amber,"RIGHT")
        r.money=U.label(r,524,0,130,60,"","copy",muted,"RIGHT")
        r.fill=U.rect(r,12,54,1,3,muted,"ARTWORK")
        p.items[i]=r
    end
    p.raise=U.button(p,24,578,123,45,T("Move up"),function() shift(-1) end)
    p.lower=U.button(p,156,578,136,45,T("Move down"),function() shift(1) end)
    p.next=U.button(p,301,578,112,45,T("Next"),function() B.selected=B.selected<=6 and 7 or 1 B.page=1 draw() end)
    p.total=U.label(p,440,578,492,45,"","copy",amber)
    p.more=U.button(p,949,578,163,45,T("More"),function() B.page=3-B.page draw() end)
    p.info=U.label(p,24,630,1088,44,"","copy",muted)
end
owner=R.register("Allocation",{wanted=function() return W.active==B end,start=function(o)
    for _,ev in ipairs({"BAG_UPDATE","BAG_UPDATE_DELAYED","@projects","PLAYER_ENTERING_WORLD","PLAYER_MONEY"}) do R.on(o,ev,stale) end
    local elapsed=0
    p:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed>=1 then elapsed=0 if expired() then clear() end end
    end)
end,stop=function() p:SetScript("OnUpdate",nil) end})
function B.open(hub,args)
    if not p then build() end
    local s=F.style.forView(S.effective(hub.draft.values))
    F.art.panel(p,s)
    for _,b in ipairs(p.items) do U.paint(b.fill,s.accent) end
    B.prices=args=="prices"
    assert(R.start(owner))
    refresh()
end
function B.release() R.stop(owner,"Dormant") clear("") B.order,B.source=nil,nil end
