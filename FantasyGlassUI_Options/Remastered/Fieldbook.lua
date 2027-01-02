local F=_G.FantasyGlassUI17
if not F then return end
local U,W,I,T,R=F.ui,F.workspace,F.index,F.T,F.runtime
local B={page="Bags",generation=0}
F.fieldbook=B
local p,draw,refresh,owner
local function details()
    local r=B.selected
    if r then p.supplies:Show() p.supplies.caption:SetText(T(r.quest and "Mark here" or "Supplies")) else p.supplies:Hide() end
    if r and not r.quest or B.reference then p.compare:Show() else p.compare:Hide() end
    p.compare.caption:SetText(B.reference and T("Clear comparison") or T("Set reference"))
    if not r then
        p.name:SetText(T("Details"))
        p.description:SetText(B.cursor and "Scanning current entries…" or "Select a row to inspect it. Game actions remain in the original window.")
        p.use:Hide()
        p.more:Hide()
        return
    end
    p.name:SetText(r.label)
    local text=B.description or ""
    local pages,lines={},{}
    for s in (text.."\n"):gmatch("(.-)\n") do
        if #lines>0 and (#table.concat(lines)+#s>160 or #lines>=4) then
            pages[#pages+1]=table.concat(lines,"\n")
            lines={}
        end
        lines[#lines+1]=s
    end
    pages[#pages+1]=table.concat(lines,"\n")
    B.detailIndex=(B.detailIndex-1)%#pages+1
    p.description:SetText(pages[B.detailIndex])
    if #pages>1 then
        p.more:Show()
        p.more.caption:SetText(T("More").."  "..B.detailIndex.." / "..#pages)
    else p.more:Hide() end
    p.use.caption:SetText(r.quest and T("Copy to guide") or T("Review tracking"))
    p.use:Show()
end
local function stale()
    refresh()
    p.feedback:SetText("The selection changed. Select it again.")
end
local function choose(b)
    local row=b.row
    if not row or b.generation~=B.generation then return end
    local verified=I.recheck(row)
    if not verified then stale() return end
    B.selected,B.description,B.detailIndex=verified,I.details(verified),1
    if B.reference and not verified.quest then
        local text=I.compare(B.reference,verified)
        if text then B.description=text.."\n"..B.description
        elseif not I.recheck(B.reference) then B.reference=nil end
    end
    draw()
end
local function accept()
    if F.client.locked() or not B.selected then return end
    local r=I.recheck(B.selected)
    if not r or r.label~=B.selected.label then stale() return end
    if r.quest then
        if not F.clean(r.label,100) then p.feedback:SetText("Quest title exceeds the guide limit.") return end
        local msg=F.journal.change("guide","add "..r.label,"Quest")
        B.selected=nil
        details()
        p.feedback:SetText(msg)
    else
        F.settings.edit(W.hub.draft,"item",r.id)
        W.back("Review")
    end
end
draw=function()
    local rows=B.results
    local pages=math.max(1,math.ceil(#rows/5))
    B.index=math.max(1,math.min(pages,B.index))
    for page,button in pairs(p.tabs) do button:highlight(page==B.page) end
    for i,b in ipairs(p.rows) do
        local row=rows[(B.index-1)*5+i]
        b.row,b.generation=row,B.generation
        b.icon:Hide()
        if row then
            b:Show()
            b.label:SetText(row.label)
            b.source:SetText(row.source..(row.amount and "    × "..row.amount or ""))
            b:highlight(B.selected and B.selected.key==row.key)
            if F.finite(row.texture) or F.clean(row.texture,256) then
                b.icon:SetTexture(row.texture)
                b.icon:Show()
            end
        else b:Hide() end
    end
    p.empty:SetText(B.cursor and "Scanning…" or "No visible matching entries.")
    if #rows==0 then p.empty:Show() else p.empty:Hide() end
    p.pager:SetText(B.index.."   /   "..pages)
    p.feedback:SetText(#rows.."   ·   "..B.status)
    details()
end
local function filter()
    local query=F.search.fold(B.query)
    p.sort.caption:SetText(T(B.page=="Quests" and B.questFilter or B.sort))
    B.results={}
    for _,r in ipairs(B.all) do
        if (not r.quest or B.questFilter=="All" or B.questFilter==r.state) and
            (query=="" or F.search.fold(r.label):find(query,1,true) or tostring(r.id)==query) then
            B.results[#B.results+1]=r
        end
    end
    if B.page~="Quests" and B.sort~="Slot" then
        local function value(r)
            if B.sort=="Name" then return F.search.fold(r.label) end
            if B.sort=="Stack" then return -(r.amount or -1) end
            return -(r.rarity or -1)
        end
        table.sort(B.results,function(a,b)
            local left,right=value(a),value(b)
            if left~=right then return left<right end
            return a.key<b.key
        end)
    end
    draw()
end
local function chunk()
    if W.active~=B or F.client.locked() then return end
    local rows,status,nextCursor,incomplete=I.read(B.page,B.cursor)
    B.cursor=nextCursor
    B.partial=B.partial or incomplete
    B.status=B.partial and not nextCursor and "Partial scan" or status
    for _,row in ipairs(rows) do B.all[#B.all+1]=row end
    if not nextCursor then filter()
    elseif not R.schedule(owner,"scan",2,chunk) then B.status="Partial scan" B.cursor=nil filter() end
end
refresh=function(async)
    R.cancel(owner,"scan")
    B.generation=B.generation+1
    B.all,B.results,B.selected,B.index,B.description={}, {}, nil,1,nil
    B.cursor,B.status,B.partial=0,"Scanning",false
    draw()
    if async then R.schedule(owner,"scan",2,chunk) else chunk() end
end
local function closeBank()
    if B.page~="Bank" then return end
    R.cancel(owner,"scan")
    B.generation=B.generation+1
    B.reference,B.selected,B.description,B.cursor=nil,nil,nil,nil
    B.all,B.results,B.status={},{},"Bank closed. Reopen and refresh."
    draw()
end
local function switch(page)
    if B.page=="Bank" or page=="Bank" then B.reference=nil end
    B.page,B.query=page,""
    p.gear.caption:SetText(T(page=="Quests" and "Objectives" or "Compare"))
    p.input:ClearFocus()
    p.input:SetText("")
    U.unfocus(p)
    refresh()
end
local function search()
    B.query=p.input:GetText()
    B.index,B.selected=1,nil
    p.input:ClearFocus()
    filter()
end
local function build()
    p=U.panel(944,628)
    B.panel=p
    local light={.66,.85,.96}
    U.label(p,24,12,130,50,T("Fieldbook"),"banner")
    p.gear=U.button(p,152,18,95,42,T("Compare"),function()
        if B.page=="Quests" then return W.open(W.hub,F.objectiveView,B.selected and B.selected.id) end
        local r=B.selected
        if r and not r.quest then
            local fresh=I.recheck(r,true)
            if not fresh then stale() return end
            W.open(W.hub,F.comparison,fresh)
        else W.open(W.hub,F.comparison) end
    end)
    p.tabs={}
    for i,key in ipairs({"Bags","Equipment","Quests","Bank"}) do
        local page=key
        p.tabs[page]=U.button(p,254+(i-1)*133,18,127,42,T(key),function() switch(page) end)
    end
    U.button(p,792,18,128,42,T("Back"),function() W.back("Field") end)
    U.rect(p,24,82,396,42,{.012,.023,.045})
    p.input=U.box(p,36,82,370,42,"EditBox")
    p.input:SetFontObject(GameFontHighlight)
    p.input:SetAutoFocus(false)
    p.input:SetMaxLetters(80)
    p.input:SetScript("OnEnterPressed",search)
    p.input:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
    U.button(p,426,82,114,42,T("Search"),search)
    U.button(p,552,82,110,42,T("Refresh"),function() refresh() end)
    p.sort=U.button(p,671,82,112,42,"",function()
        if B.cursor then return end
        local key=B.page=="Quests" and "questFilter" or "inventorySort"
        local draft={values={[key]=key=="questFilter" and B.questFilter or B.sort}}
        F.settings.next(draft,key)
        if key=="questFilter" then B.questFilter=draft.values[key] else B.sort=draft.values[key] end
        B.index,B.selected=1,nil
        filter()
    end)
    p.compare=U.button(p,792,82,128,42,"",function()
        if B.reference then
            B.reference=nil
            if B.selected then B.description=I.details(B.selected) B.detailIndex=1 end
            draw()
            return
        end
        if not B.selected or B.selected.quest then return end
        B.reference=I.recheck(B.selected)
        if not B.reference then stale() return end
        details()
        p.feedback:SetText("Select another item, including on the other tab.")
    end)
    p.rows={}
    for i=1,5 do
        local b=U.button(p,24,146+76*(i-1),516,68,"",choose)
        b.icon=b:CreateTexture(nil,"ARTWORK")
        b.icon:SetSize(44,44)
        W.move(b.icon,b,12,12)
        b.label=U.label(b,68,2,438,38,"","copy")
        b.source=U.label(b,68,40,434,24,"","small",light)
        p.rows[i]=b
    end
    p.empty=U.label(p,42,250,480,92,"","entry",light,"CENTER")
    U.rect(p,552,146,368,372,{.012,.024,.047},"BORDER")
    p.name=U.label(p,570,158,332,76,"","subhead",light)
    p.description=U.label(p,570,236,332,212,"","lead")
    p.description:SetJustifyV("TOP")
    p.more=U.button(p,564,458,87,46,T("More"),function() B.detailIndex=B.detailIndex+1 details() end)
    p.use=U.button(p,657,458,142,46,"",accept)
    p.supplies=U.button(p,805,458,101,46,T("Supplies"),function()
        if not B.selected then return end
        local r=I.recheck(B.selected)
        if not r or r.label~=B.selected.label then stale() return end
        if r.quest then W.open(W.hub,F.compass,r) else W.open(W.hub,F.supplies,r.id.." 1") end
    end)
    U.button(p,24,550,162,48,T("Previous"),function() B.index=B.index-1 B.selected=nil draw() end)
    p.pager=U.label(p,188,550,180,48,"","copy",nil,"CENTER")
    U.button(p,378,550,162,48,T("Next"),function() B.index=B.index+1 B.selected=nil draw() end)
    p.feedback=U.label(p,556,532,362,82,"","lead",light)
end
owner=R.register("Fieldbook",{
    wanted=function() return W.active==B end,
    start=function(o)
        local function invalidate(event)
            if B.page=="Bank" then
                if event=="BANKFRAME_CLOSED" then closeBank() return end
                if event=="BAG_UPDATE" or event=="BANKFRAME_OPENED" or event=="PLAYERBANKSLOTS_CHANGED" or event=="BANK_TABS_CHANGED" then
                    B.reference=nil
                    refresh(true)
                    return
                end
            end
            if B.reference and (event=="BAG_UPDATE" or event=="PLAYER_EQUIPMENT_CHANGED") then
                B.reference=nil
                refresh(true)
                return
            end
            if B.page=="Bags" and event=="BAG_UPDATE" or B.page=="Equipment" and event=="PLAYER_EQUIPMENT_CHANGED"
                or B.page=="Quests" and event=="QUEST_LOG_UPDATE" or event=="GET_ITEM_INFO_RECEIVED" and B.page~="Quests" then
                refresh(true)
            end
        end
        for _,event in ipairs({"BAG_UPDATE","PLAYER_EQUIPMENT_CHANGED","QUEST_LOG_UPDATE","GET_ITEM_INFO_RECEIVED","BANKFRAME_CLOSED","BANKFRAME_OPENED","BANK_TABS_CHANGED","PLAYERBANKSLOTS_CHANGED"}) do
            R.on(o,event,invalidate)
        end
    end,
    stop=function()
        if p then
            p:SetScript("OnUpdate",nil)
            p.input:ClearFocus()
            p.input:SetText("")
            for _,b in ipairs(p.rows) do b.row=nil b.label:SetText("") b.source:SetText("") b.icon:Hide() end
            p.description:SetText("")
            p.name:SetText("")
        end
        B.reference=nil
        B.selected,B.description,B.all,B.results,B.query=nil,nil,nil,nil,nil
    end})
function B.open(hub,section)
    if not p then build() end
    B.sort,B.questFilter=F.saved.inventorySort,F.saved.questFilter
    local elapsed=0
    p:SetScript("OnUpdate",function(_,dt)
        if B.page~="Bank" or not (B.cursor or B.all and #B.all>0) then return end
        elapsed=elapsed+dt
        if elapsed>=.25 then
            elapsed=0
            if not F.windows.bank() then closeBank() end
        end
    end)
    local s=F.style.forView(F.settings.effective(hub.draft.values))
    F.art.panel(p,s)
    for _,b in ipairs(p.rows) do U.font(b.label,math.min(20,s.size+1)) end
    assert(R.start(owner))
    switch(section or "Bags")
end
function B.release() R.stop(owner,"Dormant") end
