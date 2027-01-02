local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.pantry=B
local I,N=F.index,F.windows
local p,owner,scan,draw,refresh,watch
local elapsed=0
local function clear(why)
    R.cancel(owner,"sweep")
    p:SetScript("OnUpdate",nil)
    elapsed=0
    B.tabs,B.project,B.list,B.locations,B.byId,B.selected,B.cursor,B.deadline,B.start,B.total=nil,nil,nil,nil,nil,nil,nil,nil,nil,nil
    for _,b in ipairs(p.rows) do b.row=nil b:Hide() b.name:SetText("") b.qty:SetText("") end
    for _,t in ipairs({p.status,p.title,p.goal,p.slots,p.price,p.total,p.page}) do t:SetText("") end
    for _,b in ipairs({p.next,p.stack,p.use,p.reset,p.single}) do b:Hide() end
    p.note:SetText(why or "")
end
local function stale()
    if B.tabs then clear("Source changed. Refresh before comparing material counts.") end
end
local function valid()
    if not B.tabs or not N.bank() or P.data("Workbench")~=B.project then return end
    local tabs=N.accountTabs()
    if #tabs~=#B.tabs then return end
    for i,t in ipairs(B.tabs) do
        if tabs[i].id~=t.id or tabs[i].tab~=t.tab then return end
    end
    if B.deadline then
        local t=C.number(time)
        if not t or t<B.start or t>B.deadline then return end
    end
    return true
end
local function selected()
    local a=B.selected
    return a and a.stacks[a.pos]
end
local function use()
    local r=selected()
    if not r or not valid() or not I.recheck(r,true) then return stale() end
    if not r.link or not r.amount or not B.selected.missing then return end
    if not r.include and B.included>=16 then
        p.note:SetText("Up to 16 stacks per preview. Exclude a stack or reset the selection.") return
    end
    r.include=not r.include draw()
end
draw=function()
    local a,r=B.selected,selected()
    if not valid() or not a or r and not I.recheck(r,true) then return stale() end
    B.start,B.deadline,B.included=nil,nil,0
    local price,age
    if B.gold then
        local g=P.require("Gold")
        if g then
            local why
            price,why,age=g.estimator()
        end
    end
    local total=0
    for _,line in ipairs(B.list) do
        if C.count(line.id)~=line.actual then return stale() end
        local included=0
        for _,stack in ipairs(line.stacks) do
            if stack.include then
                if not I.recheck(stack,true) then return stale() end
                B.included=B.included+1
                included=included+stack.amount
            end
        end
        line.used=line.missing and math.min(line.missing,included)
        line.left=line.missing and line.missing-line.used
        line.cost=nil
        if line.left==0 then line.cost=0
        elseif price and line.left then local _,cost=price(line.id,line.left) line.cost=cost end
        if total and line.cost and total+line.cost<9e15 then total=total+line.cost else total=nil end
    end
    if age then B.start,B.deadline=age() end
    B.total=total
    p.status:SetText(T("Readable tabs").."    "..B.access.." / "..#B.tabs.."       ·       "..T("Visible stacks").."    "..#B.locations)
    p.title:SetText(I.title(a.id).."    #"..a.id)
    p.goal:SetText(T("Required").."   "..a.need.."      /      "..T("In bags").."   "..(a.actual or "?").."      /      "..T("Short").."   "..(a.missing or "?"))
    for i,b in ipairs(p.rows) do
        local t=B.list[i+(B.page-1)*6]
        b.row=t
        if t then
            b.name:SetText(I.title(t.id))
            b.qty:SetText((t.missing or "?").."       /       "..(t.used or "?").."       /       "..(t.left or "?"))
            b:highlight(t==a) b:Show()
        else b:Hide() b.name:SetText("") end
    end
    local pages=math.ceil(#B.list/6)
    p.page:SetText(B.page.." / "..pages)
    if pages>1 then p.next:Show() else p.next:Hide() end
    if r then
        local variant=r.variant and T("Variant").."  "..r.variant or T("Unknown")
        p.slots:SetText(T("Tab").."  "..r.account.tab.."      "..T("Slot").."  "..r.slot..
            "      × "..(r.amount or "?").."      "..variant)
        p.stack.caption:SetText(T("Next stack").."    "..a.pos.." / "..#a.stacks)
        if #a.stacks>1 then p.stack:Show() else p.stack:Hide() end
        if r.amount and r.link and a.missing and a.missing>0 then
            p.use.caption:SetText(T(r.include and "Exclude stack" or "Include stack"))
            p.use:highlight(r.include) p.use:Show()
        else p.use:Hide() end
        p.single:Show()
    else
        p.slots:SetText(T("No visible stack")) p.stack:Hide() p.use:Hide() p.single:Hide()
    end
    local function amount(n)
        return n and string.format("%.0f",n).."  "..T("Copper") or "—"
    end
    p.price:SetText(T("Remaining cost").."     "..amount(a.cost))
    p.total:SetText(T("Project estimate").."     "..amount(total))
    p.note:SetText(B.gold and not price and "Gold unavailable. Counts still work." or
        "Include only stacks you can use. This is a simulation by item ID. No transfers or purchases occur. Dashes mean missing quotes or incomplete bag data.")
    p.reset:Show()
end
scan=function()
    if not valid() then return stale() end
    local tab=B.tabs[B.index]
    if tab then
        if not B.cursor then
            tab.size=I.tabSize(tab)
            if tab.size then B.cursor=1 B.access=B.access+1 end
        end
        if B.cursor then
            local rows,nextSlot=I.accountBatch(tab,B.cursor)
            if not rows then return stale() end
            for _,r in ipairs(rows) do
                local line=B.byId[r.id]
                if line then
                    if r.link then
                        if not line.links[r.link] then
                            line.variants=line.variants+1 line.links[r.link]=line.variants
                        end
                        r.variant=line.links[r.link]
                    end
                    line.stacks[#line.stacks+1]=r
                    B.locations[#B.locations+1]=r
                end
            end
            B.cursor=nextSlot
        end
        if not B.cursor then B.index=B.index+1 end
        if B.tabs[B.index] then
            p.note:SetText(T("Tab").."   "..B.index.." / "..#B.tabs)
            if not R.schedule(owner,"sweep",2,scan) then clear("Queue busy. Refresh to retry.") end
            return
        end
    end
    if B.access==0 then return clear("No readable account tabs. Check bank access first.") end
    B.selected,B.page,B.probe=B.list[1],1,1 draw()
    if B.selected then p:SetScript("OnUpdate",watch) end
end
refresh=function()
    clear()
    p.gold.caption:SetText("Gold    /    "..S.display("enabled",B.gold))
    local tabs=N.accountTabs()
    if #tabs==0 then return clear("Open a bank with accessible account tabs and select Refresh.") end
    local api=P.require("Workbench")
    if not api then return clear("Enable Workbench to compare the active project.") end
    local project=P.data("Workbench")
    local rows,why=api.shopping(project,"Active")
    if not rows or not rows[1] then return clear(why or "Select an active Workbench project.") end
    B.project,B.tabs,B.list,B.locations,B.byId=project,tabs,rows,{},{}
    for _,a in ipairs(rows) do
        a.pos,a.stacks,a.links,a.variants=1,{},{},0
        B.byId[a.id]=a
    end
    B.index,B.access=1,0 scan()
end
local function build()
    p=U.panel(1136,688) B.panel=p
    F.art.heading(p,366,T("Material sources"),"poster")
    p.gold=U.button(p,393,16,164,44,"",function()
        B.gold=not B.gold p.gold.caption:SetText("Gold    /    "..S.display("enabled",B.gold))
        if B.selected then draw() end
    end)
    p.refresh=U.button(p,569,16,157,44,T("Refresh"),refresh)
    p.vault=U.button(p,738,16,205,44,T("Account bank"),function() W.open(W.hub,F.vault) end)
    p.back=U.button(p,955,16,157,44,T("Back"),function() W.back("Field") end)
    p.status=U.label(p,26,81,533,48,"","entry",muted)
    p.title=U.label(p,593,81,516,48,"","section")
    U.label(p,34,135,511,39,T("Short").."      /      "..T("Included").."      /      "..T("Remaining"),"copy",muted,"RIGHT")
    p.rows={}
    for i=1,6 do
        local b=U.button(p,24,182+(i-1)*60,534,53,"",function(self) B.selected=self.row draw() end)
        b.name=U.label(b,13,0,282,53,"","entry")
        b.qty=U.label(b,301,0,217,53,"","copy",amber,"RIGHT") p.rows[i]=b
    end
    p.page=U.label(p,26,556,85,44,"","copy")
    p.reset=U.button(p,120,556,215,44,T("Reset"),function()
        for _,r in ipairs(B.locations) do r.include=nil end draw()
    end)
    p.next=U.button(p,346,556,212,44,T("Next"),function()
        B.page=B.page%math.ceil(#B.list/6)+1 B.selected=B.list[1+6*(B.page-1)] draw()
    end)
    p.goal=U.label(p,593,130,518,52,"","copy",muted)
    U.rect(p,590,185,522,87,{.012,.022,.04})
    p.slots=U.label(p,605,192,492,70,"","entry")
    p.stack=U.button(p,590,287,255,47,"",function()
        local a=B.selected a.pos=a.pos%#a.stacks+1 draw()
    end)
    p.use=U.button(p,857,287,255,47,"",use)
    p.price=U.label(p,593,365,517,53,"","subhead")
    p.total=U.label(p,593,422,517,68,"","banner",amber)
    p.single=U.button(p,590,552,522,48,T("Inspect tab"),function()
        if not selected() or not valid() or not I.recheck(selected(),true) then return stale() end
        W.open(W.hub,F.vault,{id=B.selected.id,tab=selected().account.tab})
    end)
    p.note=U.label(p,24,610,1088,64,"","copy",muted)
end
-- A pending scan has its own queued work. Only observe completed readings.
watch=function(_,dt)
    elapsed=elapsed+dt
    if elapsed<.5 or not B.selected then return end
    elapsed=0
    if not valid() or selected() and not I.recheck(selected(),true) then return stale() end
    if C.count(B.selected.id)~=B.selected.actual then return stale() end
    for i=1,math.min(4,#B.locations) do
        if not I.recheck(B.locations[B.probe],true) then return stale() end
        B.probe=B.probe%#B.locations+1
    end
end
owner=R.register("MaterialSources",{wanted=function() return W.active==B end,start=function(o)
    for _,ev in ipairs({"@projects","BAG_UPDATE","BAG_UPDATE_DELAYED","BANKFRAME_OPENED","BANKFRAME_CLOSED","PLAYERBANKSLOTS_CHANGED","BANK_TABS_CHANGED","PLAYER_ENTERING_WORLD"}) do R.on(o,ev,stale) end
end,stop=function() p:SetScript("OnUpdate",nil) end})
function B.open(hub)
    if not p then build() end
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values))) assert(R.start(owner))
    B.gold=false refresh()
end
function B.release() R.stop(owner,"Dormant") clear() end
