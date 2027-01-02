local F=_G.FantasyGlassUI17
if not F then return end
local W,U,R,C,P,T,I=F.workspace,F.ui,F.runtime,F.client,F.providers,F.T,F.index
local B={}
F.supplies=B
local p,owner,refresh
local light={.76,.86,.94}
local function quantity(n)
    return F.finite(n) and n>0 and n%1==0 and n<=100000000
end
local function setRequest(id,qty,fee)
    if not F.settings.valid("item",id) or id==0 or not quantity(qty)
        or fee~=nil and not (F.finite(fee) and fee>=0 and fee<=1e11 and fee%1==0) then
        p.note:SetText("Enter a positive item ID and quantity. Optional total fee is in copper.")
        return false
    end
    B.id,B.need,B.fee=id,qty,fee
    p.input:SetText(id.." "..qty..(fee and " "..fee or ""))
    return true
end
local function request()
    p.input:ClearFocus()
    local id,need,fee=p.input:GetText():match("^ *(%d+) +(%d+) *(%d*) *$")
    if setRequest(tonumber(id),tonumber(need),tonumber(fee)) then
        B.project,B.index=nil,nil
        refresh()
    else
        p.input:SetText(B.id and (B.id.." "..B.need..(B.fee and " "..B.fee or "")) or "")
    end
end
local function project(nextItem)
    local pack,why=P.require("Workbench")
    if not pack then p.note:SetText(why) return end
    local data=P.data("Workbench")
    if not data or not pack.valid(data) or not data.id then
        p.note:SetText("Open a valid Workbench project first.")
        return
    end
    local _,_,lines=pack.summary(data,"")
    if not lines or #lines==0 then return end
    local index=nextItem and B.index and B.index%#lines+1 or 1
    local row=lines[index]
    if setRequest(row.id,row.need) then
        B.project,B.index=data,index
        refresh()
    end
end
local function quote(left)
    if not left then return "No estimate. Bag count unavailable." end
    if left==0 then return "Covered by current bags." end
    if B.bankOn then return "Select bags alone for a price. Bank access and transfer remain unverified." end
    if not B.gold then return "Choose Prices for a manual quote on the bag shortage." end
    local msg,total=B.gold.price(B.id,left)
    if not total then return msg end
    if B.fee then
        if total+B.fee>=9e15 then return "Total exceeds the supported range." end
        return string.format("%.0f subtotal + %.0f fee = %.0f copper",total,B.fee,total+B.fee)
    end
    return msg
end
local function draw()
    p.scope:highlight(B.bankOn)
    p.prices:highlight(B.gold~=nil)
    p.scope.caption:SetText(T(B.bankOn and "Include bank" or "Bags only"))
    p.project.caption:SetText(T(B.project and "Next material" or "Load project"))
    if not B.id then
        p.title:SetText(T("Choose an item"))
        p.summary:SetText("Enter an item ID and quantity, or load a project.")
        p.fill:Hide()
        for _,cell in ipairs(p.cards) do cell.value:SetText("—") end
        return
    end
    p.title:SetText((B.project and B.project.label.."    /    " or "")..I.title(B.id).."    ·    "..B.id)
    local available=B.bags
    local left=available and math.max(0,B.need-available)
    local progress=available and math.min(1,available/B.need) or 0
    if progress>0 then p.fill:SetWidth(958*progress) p.fill:Show() else p.fill:Hide() end
    local status=not left and "Unknown supply" or left==0 and "Covered in bags" or
        (B.bankOn and B.bank~=nil and B.bank>=left and "Check transfer before gathering" or
        B.bankOn and ("May need "..math.max(0,left-(B.bank or 0))) or ("Short "..left.." in bags"))
    p.summary:SetText((available or "?").." / "..B.need.." available here     ·     "..status)
    p.cards[1].value:SetText(available and (available.." currently in bags") or "Current count withheld.")
    p.cards[2].value:SetText(B.bankStatus or "Excluded")
    p.cards[3].value:SetText(F.journal.history(B.id))
    p.cards[4].value:SetText(quote(left))
    local j=F.journal.get()
    p.cards[5].value:SetText(F.journal.step(j))
    p.cards[6].value:SetText(F.journal.pin(j))
    p.note:SetText("Only bags count as available. Bank matches and earlier holdings do not establish a transfer.")
end
local function scan()
    if W.active~=B or C.locked() or not B.bankOn or not F.windows.bank() then
        B.cursor,B.bank,B.bankStatus=nil,nil,"Open the personal bank and refresh."
        draw()
        return
    end
    local rows,status,cursor,partial=I.read("Bank",B.cursor,32)
    B.partial=B.partial or partial or status=="Partial bank scan"
    for _,row in ipairs(rows) do
        if row.id==B.id then
            if row.amount then B.found=B.found+row.amount else B.partial=true end
        end
    end
    B.cursor=cursor
    if cursor then
        if R.schedule(owner,"bank",2,scan) then return end
        B.partial=true
        B.cursor=nil
    end
    if status=="Bank containers unavailable." then B.bankStatus=status
    else
        B.bank=B.found
        B.bankStatus=B.bank.." observed in visible slots"..(B.partial and "   /   Partial scan" or "   /   Personal bank")
    end
    draw()
end
refresh=function()
    R.cancel(owner,"bank")
    R.cancel(owner,"refresh")
    B.cursor,B.bank,B.found,B.partial=nil,nil,0,false
    if B.project and B.project~=P.data("Workbench") then
        B.project,B.id,B.index=nil,nil,nil
        p.input:SetText("")
        draw()
        p.note:SetText("Project changed. Load the current material again.")
        return
    end
    B.bags=B.id and C.count(B.id)
    B.bankStatus=B.bankOn and "Checking visible slots…" or nil
    draw()
    if B.id and B.bankOn then scan() end
end
local function build()
    p=U.panel(1038,666)
    B.panel=p
    U.label(p,26,12,150,52,T("Supplies"),"poster")
    p.market=U.button(p,178,16,126,44,T("Market"),function()
        W.open(W.hub,F.market,B.id and (B.id.." "..B.need) or "")
    end)
    p.project=U.button(p,315,16,170,44,"",function() project(true) end)
    p.scope=U.button(p,495,16,162,44,"",function() B.bankOn=not B.bankOn refresh() end)
    p.prices=U.button(p,667,16,154,44,T("Prices"),function()
        if B.gold then B.gold=nil else
            local gold,why=P.require("Gold")
            if not gold then p.note:SetText(why) return end
            B.gold=gold
        end
        refresh()
    end)
    p.back=U.button(p,831,16,181,44,T("Back"),function() W.back("Field") end)
    U.label(p,28,78,618,34,"Item ID, quantity and optional total fee in copper. Example 551 3 100","lead",light)
    U.rect(p,26,116,439,46,{.01,.02,.04},"BORDER")
    p.input=U.box(p,40,116,412,46,"EditBox")
    p.input:SetAutoFocus(false)
    p.input:SetMaxLetters(48)
    p.input:SetFontObject(GameFontHighlight)
    p.input:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    p.input:SetScript("OnEnterPressed",request)
    p.check=U.button(p,474,116,138,46,T("Check"),request)
    p.refresh=U.button(p,622,116,150,46,T("Refresh"),refresh)
    p.track=U.button(p,782,116,230,46,T("Review tracking"),function()
        if B.id and (not B.project or B.project==P.data("Workbench")) then
            F.settings.edit(W.hub.draft,"item",B.id)
            W.back("Review")
        end
    end)
    p.title=U.label(p,30,182,980,45,"","banner")
    p.summary=U.label(p,30,231,978,37,"","entry")
    U.rect(p,40,277,958,8,{.075,.126,.184},"BORDER")
    p.fill=U.rect(p,40,277,1,8,light,"ARTWORK")
    p.cards={}
    for i,name in ipairs({"Bags","Bank","Earlier holdings","Prices","Current step","Saved pin"}) do
        local c=U.box(p,26+(i-1)%2*498,308+math.floor((i-1)/2)*93,488,84)
        c.bg=U.rect(c,0,0,488,84,{0,0,0})
        c.name=U.label(c,15,4,458,26,T(name),"label")
        c.value=U.label(c,15,28,458,50,"","lead")
        p.cards[i]=c
    end
    p.note=U.label(p,26,595,988,55,"","lead",light)
end
owner=R.register("Supplies",{
    wanted=function() return W.active==B end,
    start=function(o)
        local function invalidate(event)
            if event=="@projects" and B.project and B.project~=P.data("Workbench") then refresh() return end
            if not B.bankOn and (event=="BANKFRAME_CLOSED" or event=="PLAYERBANKSLOTS_CHANGED" or event=="BANKFRAME_OPENED" or event=="BANK_TABS_CHANGED") then return end
            R.cancel(o,"bank")
            B.cursor,B.bags,B.bank=nil,nil,nil
            B.bankStatus=B.bankOn and "Check bank access" or nil
            if event=="BANKFRAME_CLOSED" then
                R.cancel(o,"refresh")
                B.bankStatus="Bank closed. Refresh after reopening."
                B.bags=B.id and C.count(B.id)
                draw()
            elseif B.id then
                -- Clear stale quantities immediately. Coalesce reads and history
                -- queries until the queue grants this view a refresh.
                p.fill:Hide()
                p.summary:SetText("Checking supplies…")
                for _,cell in ipairs(p.cards) do cell.value:SetText("—") end
                R.schedule(o,"refresh",2,refresh)
            end
        end
        for _,event in ipairs({"BAG_UPDATE","PLAYERBANKSLOTS_CHANGED","BANKFRAME_CLOSED","BANKFRAME_OPENED",
            "BANK_TABS_CHANGED","@projects","@journal","PLAYER_ENTERING_WORLD"}) do R.on(o,event,invalidate) end
        local elapsed,priced=0,0
        p:SetScript("OnUpdate",function(_,dt)
            if not (B.bankOn or B.gold) then return end
            elapsed,priced=elapsed+dt,priced+dt
            if elapsed<.25 then return end
            elapsed=0
            if B.bankOn and (B.cursor or B.bank) and not F.windows.bank() then invalidate("BANKFRAME_CLOSED") end
            if priced>=1 and B.gold and B.id and not B.bankOn and B.bags then
                priced=0
                p.cards[4].value:SetText(quote(math.max(0,B.need-B.bags)))
            end
        end)
    end,
    stop=function()
        p:SetScript("OnUpdate",nil)
        p.input:ClearFocus()
        p.input:SetText("")
        B.id,B.project,B.index,B.gold,B.bank,B.cursor,B.bags=nil,nil,nil,nil,nil,nil,nil
        for _,cell in ipairs(p.cards) do cell.value:SetText("") end
        p.title:SetText("") p.summary:SetText("")
    end})
function B.open(hub,requestText)
    if not p then build() end
    local style=F.style.forView(F.settings.effective(hub.draft.values))
    F.art.panel(p,style)
    U.paint(p.fill,style.accent)
    for _,c in ipairs(p.cards) do U.paint(c.bg,style.button) c.name:SetTextColor(unpack(style.light)) end
    B.bankOn=false
    assert(R.start(owner))
    draw()
    p.note:SetText("Review supplies here. Item actions stay in the game windows.")
    if requestText=="project" then project()
    elseif requestText and requestText~="" then p.input:SetText(requestText) request()
    elseif F.saved.item>0 then setRequest(F.saved.item,1) refresh() end
end
function B.release() R.stop(owner,"Dormant") end
