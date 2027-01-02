local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.vault=B
local I,N=F.index,F.windows
local p,owner,draw,scan
local function clear(why)
    R.cancel(owner,"tab")
    B.tab,B.items,B.cursor,B.list,B.selected=nil,nil,nil,nil,nil
    for _,r in ipairs(p.rows) do r:Hide() r.item=nil r.name:SetText("") end
    for _,r in ipairs(p.slots) do r:SetText("") end
    for _,t in ipairs({p.summary,p.title,p.detail,p.page}) do t:SetText("") end
    for _,b in ipairs({p.next,p.each,p.market,p.stock}) do b:Hide() end
    p.note:SetText(why or "")
end
local function stale()
    if B.tab then clear("Bank data changed. Refresh the account tab to continue.") end
end
local function current()
    local a=B.selected
    if not B.tab or not a or I.tabSize(B.tab)~=B.tab.size then return end
    for i=1+6*(B.part-1),math.min(#a.rows,B.part*6) do
        if not I.recheck(a.rows[i],true) then return end
    end
    return true
end
local function handoff(view)
    if not current() then return stale() end
    W.open(W.hub,view,tostring(B.selected.id)..(view==F.market and " 1" or ""))
end
draw=function()
    if not B.list then return end
    if #B.list==0 then p.note:SetText("No readable stacks. Check tab access and container support in game.") return end
    if not current() then return stale() end
    local a=B.selected
    local pages=math.ceil(#B.list/6)
    p.summary:SetText(T("Visible items").."   "..#B.list.."        /        "..T("Slots").."   "..B.tab.size)
    for i,b in ipairs(p.rows) do
        local row=B.list[(B.page-1)*6+i]
        b.item=row
        if row then
            b.name:SetText(row.label)
            b.qty:SetText(row.unknown and "?" or tostring(row.qty))
            b:highlight(row==a) b:Show()
        else b:Hide() b.name:SetText("") end
    end
    p.page:SetText(B.page.." / "..pages)
    if pages>1 then p.next:Show() else p.next:Hide() end
    p.title:SetText(a.label.."    ·    #"..a.id)
    p.detail:SetText(T("In bags").."   "..(C.count(a.id) or "?").."      /      "..T("On this tab").."   "..(a.unknown and "?" or a.qty))
    for i,label in ipairs(p.slots) do
        local n=i+(B.part-1)*6
        local row=a.rows[n]
        label:SetText(row and (T("Slot").."   "..row.slot.."       × "..(row.amount or "?").."       "..T("Variant").."   "..(row.variant or "?")) or "")
    end
    if #a.rows>6 then p.each.caption:SetText(T("Stacks").."    "..B.part.." / "..math.ceil(#a.rows/6)) p.each:Show() else p.each:Hide() end
    p.market:Show() p.stock:Show()
    p.note:SetText("Visible stacks on this account tab only. Variants use exact links within each item. ? means unreadable. Bag goals exclude bank items.")
end
scan=function()
    local tab=B.tab
    if not tab then return end
    local rows,nextSlot=I.accountBatch(tab,B.cursor)
    if not rows then return stale() end
    for _,r in ipairs(rows) do
        local a=B.items[r.id]
        if not a then
            a={id=r.id,label=r.label,qty=0,rows={},links={},variants=0}
            B.items[r.id]=a
        end
        if r.amount then a.qty=a.qty+r.amount else a.unknown=true end
        if r.link then
            if not a.links[r.link] then a.variants=a.variants+1 a.links[r.link]=a.variants end
            r.variant=a.links[r.link]
        end
        a.rows[#a.rows+1]=r
    end
    B.cursor=nextSlot
    if nextSlot then
        p.note:SetText(T("Slots").."    "..(nextSlot-1).." / "..tab.size)
        if not R.schedule(owner,"tab",2,scan) then clear("Queue busy. Please refresh.") end
        return
    end
    B.list={}
    local q=F.search.fold(p.input:GetText()):match("^%s*(.-)%s*$")
    for _,a in pairs(B.items) do
        if q=="" or tonumber(q)==a.id or F.search.fold(a.label):find(q,1,true) then B.list[#B.list+1]=a end
    end
    table.sort(B.list,function(a,b) return a.label<b.label or a.label==b.label and a.id<b.id end)
    B.selected,B.page,B.part=B.list[1],1,1 draw()
    if q~="" and not B.selected then p.note:SetText("No matching readable stacks on this tab.") end
end
local function refresh(advance)
    clear() p.input:ClearFocus()
    local tabs=N.accountTabs()
    p.tab.caption:SetText(T("Tab").."    —")
    if #tabs==0 then return clear("Open your bank. This view needs explicit account tab identifiers from the client.") end
    local pos=1
    for i,r in ipairs(tabs) do if r.tab==B.number then pos=i end end
    if advance then pos=pos%#tabs+1 end
    local t=tabs[pos]
    B.number=t.tab p.tab.caption:SetText(T("Tab").."   "..t.tab)
    t.size=I.tabSize(t)
    if not t.size then return clear("This tab is unavailable. Try another tab or check access in game.") end
    B.tab,B.items,B.cursor=t,{},1 scan()
end
local function build()
    p=U.panel(1136,688) B.panel=p
    F.art.heading(p,320,T("Account bank"),"poster")
    p.tab=U.button(p,341,16,164,44,"",function() refresh(true) end)
    U.rect(p,517,16,224,44,{.012,.025,.044})
    p.input=U.box(p,527,16,204,44,"EditBox") p.input:SetFontObject(GameFontHighlight) p.input:SetAutoFocus(false)
    p.input:SetMaxLetters(64)
    p.hint=U.label(p,527,16,204,44,T("ID or name"),"copy",muted)
    p.input:SetScript("OnEditFocusGained",function() p.hint:Hide() end)
    p.input:SetScript("OnEditFocusLost",function(self) if self:GetText()=="" then p.hint:Show() end end)
    p.input:SetScript("OnTextChanged",function() p.hint:Hide() clear("Refresh to search this tab by item ID or name.") end)
    p.input:SetScript("OnEnterPressed",function() refresh() end)
    p.input:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    p.refresh=U.button(p,753,16,167,44,T("Refresh"),function() refresh() end)
    p.back=U.button(p,932,16,180,44,T("Back"),function() W.back("Field") end)
    p.summary=U.label(p,28,82,506,54,"","subhead",muted)
    p.title=U.label(p,591,82,521,54,"","section",amber)
    p.rows,p.slots={},{}
    U.rect(p,580,145,532,381,{.013,.029,.051})
    p.detail=U.label(p,598,152,496,48,"","subhead")
    for i=1,6 do
        local b=U.button(p,24,145+65*(i-1),528,57,"",function(self)
            B.selected,B.part=self.item,1 draw()
        end)
        b.name=U.label(b,16,0,375,57,"","entry")
        b.qty=U.label(b,395,0,117,57,"","entry",amber,"RIGHT")
        p.rows[i]=b
        p.slots[i]=U.label(p,598,209+(i-1)*51,496,48,"","copy",muted)
    end
    p.page=U.label(p,31,544,83,45,"","entry")
    p.materials=U.button(p,115,544,207,45,T("Material sources"),function() W.open(W.hub,F.pantry) end)
    p.next=U.button(p,334,544,218,45,T("Next"),function()
        B.page=B.page%math.ceil(#B.list/6)+1 B.part=1 B.selected=B.list[6*(B.page-1)+1] draw()
    end)
    p.each=U.button(p,580,544,198,45,"",function() B.part=B.part%math.ceil(#B.selected.rows/6)+1 draw() end)
    p.stock=U.button(p,788,544,150,45,T("Stock"),function() handoff(F.stock) end)
    p.market=U.button(p,948,544,164,45,T("Market"),function() handoff(F.market) end)
    p.note=U.label(p,24,605,1088,60,"","copy",muted)
end
owner=R.register("AccountStock",{wanted=function() return W.active==B end,start=function(o)
    for _,ev in ipairs({"BAG_UPDATE","BAG_UPDATE_DELAYED","BANKFRAME_OPENED","BANKFRAME_CLOSED","BANK_TABS_CHANGED","PLAYERBANKSLOTS_CHANGED","PLAYER_ENTERING_WORLD"}) do R.on(o,ev,stale) end
    local elapsed=0
    p:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed>=.5 then
            elapsed=0
            if B.tab and (I.tabSize(B.tab)~=B.tab.size or B.selected and not current()) then stale() end
        end
    end)
end,stop=function() p:SetScript("OnUpdate",nil) end})
function B.open(hub,args)
    if not p then build() end
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values))) assert(R.start(owner))
    B.number=type(args)=="table" and args.tab or nil
    if type(args)=="table" then args=tostring(args.id) end
    p.input:SetText(args or "")
    if p.input:GetText()=="" then p.hint:Show() else p.hint:Hide() end
    refresh()
end
function B.release() R.stop(owner,"Dormant") clear() p.input:ClearFocus() p.input:SetText("") end
