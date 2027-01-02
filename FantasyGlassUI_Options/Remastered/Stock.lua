local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.stock=B
local I=F.index
local p,owner,draw,scan
local function empty(msg)
    R.cancel(owner,"scan")
    B.index,B.list,B.selected,B.source,B.cursor=nil,nil,nil,nil,nil
    for _,b in ipairs(p.rows) do b:Hide() b.row=nil b.name:SetText("") b.count:SetText("") end
    for _,b in ipairs({p.market,p.supplies,p.next,p.location}) do b:Hide() end
    p.detail:SetText("") p.page:SetText("") p.number:SetText("")
    p.note:SetText(msg or "")
end
local function stale()
    empty("Stock changed. Refresh to see available stacks.")
end
local function selection()
    local item=B.selected
    if not item then
        p.detail:SetText("") p.number:SetText("")
        p.market:Hide() p.supplies:Hide() p.location:Hide()
        return
    end
    local r=item.stacks[B.slot]
    p.detail:SetText(item.label.."    /    #"..r.id)
    p.number:SetText(r.source.."    ·    × "..(r.amount or "?"))
    p.location.caption:SetText(T("Stack").."   "..B.slot.." / "..#item.stacks)
    p.market:Show() p.supplies:Show() p.location:Show()
end
local function handoff(view)
    local r=B.selected and B.selected.stacks[B.slot]
    if not r or not I.recheck(r,true) then return stale() end
    W.open(W.hub,view,r.id.." 1")
end
draw=function()
    if not B.list then return end
    local pages=math.max(1,math.ceil(#B.list/6))
    if pages>1 then p.next:Show() else p.next:Hide() end
    p.page:SetText(#B.list.."   /   "..T("Page").." "..B.page.." / "..pages)
    for i,b in ipairs(p.rows) do
        local r=B.list[(B.page-1)*6+i]
        b.row=r
        if r then
            b.name:SetText(r.label)
            b.id:SetText("#"..r.id)
            b.count:SetText((r.unknown and "?" or tostring(r.qty)).."   /   "..#r.stacks)
            b:highlight(r==B.selected)
            b:Show()
        else b:Hide() end
    end
    selection()
end
local function search()
    p.input:ClearFocus()
    if B.source or not B.index then return end
    local q=F.search.fold(p.input:GetText())
    local rows={}
    for id,row in pairs(B.index) do
        if q=="" or q==tostring(id) or F.search.fold(row.label):find(q,1,true) then rows[#rows+1]=row end
    end
    table.sort(rows,function(a,b)
        if B.quantity then
            if a.unknown~=b.unknown then return not a.unknown end
            if not a.unknown and a.qty~=b.qty then return a.qty>b.qty end
        end
        if a.label==b.label then return a.id<b.id end
        return a.label<b.label
    end)
    B.list,B.selected,B.page,B.slot=rows,rows[1],1,1
    draw()
end
scan=function()
    if B.bank and not F.windows.bank() then return empty("Open the personal bank, then refresh.") end
    local why=I.stockBatch(B)
    if why then
        p.note:SetText(why.."    ·    Unknown quantities are marked ?.")
        return search()
    end
    R.schedule(owner,"scan",2,scan)
end
local function refresh()
    empty("Scanning visible containers…")
    B.index,B.source,B.cursor,B.partial={},"Bags",0,false
    p.scope.caption:SetText(T(B.bank and "Bags + bank" or "Bags"))
    scan()
end
local function build()
    p=U.panel(1070,646) B.panel=p
    F.art.heading(p,357,T("Stock finder"),"masthead")
    p.scope=U.button(p,392,16,187,44,"",function() B.bank=not B.bank refresh() end)
    p.scope.helpText="Add visible personal bank containers for this scan. Closing the bank discards the combined results."
    p.sort=U.button(p,590,16,147,44,T("Name"),function(self)
        B.quantity=not B.quantity self.caption:SetText(T(B.quantity and "Quantity" or "Name")) search()
    end)
    p.refresh=U.button(p,748,16,143,44,T("Refresh"),refresh)
    p.back=U.button(p,902,16,144,44,T("Back"),function() W.back("Field") end)
    U.rect(p,24,85,456,45,{.02,.04,.065})
    p.hint=U.label(p,36,85,415,45,T("Name or item ID"),"copy",muted)
    p.input=U.box(p,36,85,430,45,"EditBox")
    p.input:SetFontObject(GameFontHighlight)
    p.input:SetAutoFocus(false) p.input:SetMaxLetters(80)
    p.input:SetScript("OnEditFocusGained",function() p.hint:Hide() end)
    p.input:SetScript("OnEditFocusLost",function(self) if self:GetText()=="" then p.hint:Show() end end)
    p.input:SetScript("OnEnterPressed",search)
    p.input:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    p.search=U.button(p,492,85,136,45,T("Search"),search)
    p.search.helpText="Find a name or exact item ID. Different variants of the same ID are grouped. Choose a stack for its location."
    U.label(p,38,138,290,36,T("Item"),"lead",muted)
    U.label(p,333,138,120,36,"ID","lead",muted)
    U.label(p,437,138,177,36,T("Quantity").." / "..T("Stacks"),"lead",muted,"RIGHT")
    p.rows={}
    for i=1,6 do
        local b=U.button(p,24,177+(i-1)*58,604,51,"",function(self)
            B.selected,B.slot=self.row,1 draw()
        end)
        b.name=U.label(b,14,0,290,51,"","entry")
        b.id=U.label(b,309,0,130,51,"","lead",muted)
        b.count=U.label(b,441,0,149,51,"","copy",amber,"RIGHT")
        p.rows[i]=b
    end
    U.label(p,662,87,381,43,T("Locations"),"banner")
    p.detail=U.label(p,662,155,376,74,"","subhead")
    p.number=U.label(p,662,244,376,65,"","entry",muted)
    p.location=U.button(p,662,324,384,49,"",function()
        B.slot=B.slot%#B.selected.stacks+1 selection()
    end)
    p.location.helpText="Cycle through the visible locations of this item."
    p.supplies=U.button(p,662,393,186,49,T("Supplies"),function() handoff(F.supplies) end)
    p.market=U.button(p,860,393,186,49,T("Market"),function() handoff(F.market) end)
    U.label(p,662,454,384,70,"Open a separate review for one unit. No items are moved or purchased.","copy",muted)
    p.vault=U.button(p,662,534,384,45,T("Account bank"),function() W.open(W.hub,F.vault) end)
    p.page=U.label(p,25,534,311,45,"","copy",muted)
    p.next=U.button(p,451,534,177,45,T("Next"),function()
        B.page=B.page%math.ceil(#B.list/6)+1 B.slot=1 B.selected=B.list[(B.page-1)*6+1] draw()
    end)
    p.note=U.label(p,25,585,1016,45,"","copy",muted)
end
owner=R.register("Stock",{wanted=function() return W.active==B end,start=function(o)
    for _,ev in ipairs({"BAG_UPDATE","BAG_UPDATE_DELAYED","PLAYERBANKSLOTS_CHANGED","BANK_TABS_CHANGED","BANKFRAME_CLOSED","PLAYER_ENTERING_WORLD"}) do
        R.on(o,ev,function(event)
            if B.bank or event~="PLAYERBANKSLOTS_CHANGED" and event~="BANK_TABS_CHANGED" and event~="BANKFRAME_CLOSED" then stale() end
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
function B.open(hub,args)
    if not p then build() end
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values)))
    B.quantity,B.bank=false,false
    p.sort.caption:SetText(T("Name"))
    p.input:SetText(args or "")
    if not args or args=="" then p.hint:Show() else p.hint:Hide() end
    assert(R.start(owner))
    refresh()
end
function B.release() empty() R.stop(owner,"Dormant") p.input:ClearFocus() p.input:SetText("") end
