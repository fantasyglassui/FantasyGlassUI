local F=_G.FantasyGlassUI17
if not F then return end
local U,W,R,P,T=F.ui,F.workspace,F.runtime,F.providers,F.T
local B={}
F.ledger=B
local p,owner,draw
local function loadSeries()
    local pack,why=P.require(B.source)
    if not pack then return {},why end
    local data=P.data(B.source)
    if not data or not pack.valid(data) then return {},"Records unavailable. Earlier data preserved." end
    if B.source=="Analytics" then
        return data,pack.rate(data).."   /   "..P.run("Analytics","status")
    end
    if not B.id then return {},"Enter an item ID to view its manual price history." end
    if not data[B.id] then return {},"No quotes saved for item "..B.id.."." end
    return pack.series(data[B.id]),"Item "..B.id.."    /    "..P.run("Gold","history "..B.id)
end
draw=function()
    local gold=B.source=="Gold"
    local data,summary=loadSeries()
    p.summary:SetText(summary)
    p.money:highlight(gold)
    p.runs:highlight(not gold)
    p.header:SetText(gold and "Entry      /      Quote age" or "Interval      /      Elapsed")
    p.measure:SetText(gold and "Copper per item" or "Net copper")
    if gold then p.entry:Show() else p.entry:Hide() end
    for _,b in pairs(p.actions) do if gold then b:Hide() else b:Show() end end
    local pages=math.max(1,math.ceil(#data/5))
    B.page=math.max(1,math.min(B.page,pages))
    p.page:SetText(B.page.." / "..pages)
    local maximum=1
    for _,r in ipairs(data) do maximum=math.max(maximum,math.abs(r.cost or r.net or 0)) end
    local now=F.client.number(time)
    for i,b in ipairs(p.rows) do
        local n=#data-(B.page-1)*5-i+1
        local r=data[n]
        b:Hide()
        if r then
            local units
            if gold then units=now and now>=r.at and math.floor((now-r.at)/60).." min ago" or "Age unknown"
            else units=string.format("%.0f s",r.duration) end
            b.label:SetText(n.."      /      "..units)
            local value=r.cost or r.net
            b.value:SetText(value and string.format(gold and "%.0f" or "%+.0f",value) or "Unknown")
            b.bar:Hide()
            if value and value~=0 then
                local span=math.max(1,math.abs(value)/maximum*194)
                b.bar:SetWidth(span)
                W.move(b.bar,b,value<0 and 418-span or 418,19)
                U.paint(b.bar,value<0 and {1,.56,.39} or gold and {.98,.8,.44} or {.35,.85,.84})
                b.bar:Show()
            end
            b:Show()
        end
    end
    if #data==0 then p.empty:Show() else p.empty:Hide() end
end
local function switch(source)
    p.input:ClearFocus()
    B.source,B.page=source,1
    p.tip:SetText(source=="Gold" and "Latest eight manual entries per item. Use /fgui gold quote ID COPPER to record a price."
        or "Newest first. Bar length shows net balance change. Unknown balances are excluded from the hourly rate.")
    draw()
end
local function submit()
    p.input:ClearFocus()
    local id=tonumber(p.input:GetText():match("^%s*(%d+)%s*$"))
    if not F.settings.valid("item",id) or id==0 then p.tip:SetText("Enter a positive item ID.") return end
    B.id=id
    switch("Gold")
end
local function build()
    p=U.panel(888,612)
    B.panel=p
    F.art.heading(p,240,T("Ledger"),"hero")
    p.runs=U.button(p,284,16,139,44,T("Intervals"),function() switch("Analytics") end)
    p.money=U.button(p,433,16,134,44,T("Prices"),function() switch("Gold") end)
    p.trends=U.button(p,577,16,139,44,T("Trends"),function() W.open(W.hub,F.trends) end)
    p.back=U.button(p,726,16,138,44,T("Back"),function() W.back("Home") end)
    p.summary=U.label(p,24,66,840,64,"","copy")
    local tint={.69,.88,1}
    p.header=U.label(p,36,130,356,28,"","label",tint)
    p.measure=U.label(p,644,130,206,28,"","label",tint,"RIGHT")
    p.rows={}
    for i=1,5 do
        local b=U.box(p,24,164+(i-1)*55,840,49)
        U.rect(b,0,0,840,49,{.014,.028,.052})
        b.label=U.label(b,12,0,204,49,"","copy")
        U.rect(b,224,23,388,2,{.15,.24,.32},"BORDER")
        U.rect(b,417,7,2,35,{.48,.59,.71},"BORDER")
        b.bar=U.rect(b,418,19,10,10,tint,"ARTWORK")
        b.value=U.label(b,620,0,206,49,"","copy",nil,"RIGHT")
        p.rows[i]=b
    end
    p.empty=U.label(p,24,206,840,94,"No entries to display.","subhead",tint,"CENTER")
    p.previous=U.button(p,24,456,118,44,T("Previous"),function() B.page=B.page-1 draw() end)
    p.page=U.label(p,148,456,80,44,"","copy",nil,"CENTER")
    p.next=U.button(p,234,456,118,44,T("Next"),function() B.page=B.page+1 draw() end)
    p.actions={}
    for i,op in ipairs({"start","stop","cancel"}) do
        local key=op
        p.actions[key]=U.button(p,384+(i-1)*164,456,152,44,T(({"Start","Stop","Cancel"})[i]),function()
            local report=P.run("Analytics",key)
            B.page=1
            draw()
            p.tip:SetText(report)
        end)
    end
    p.entry=U.box(p,388,456,476,44)
    p.entry.panel=p
    U.rect(p.entry,0,0,290,44,{.012,.024,.045})
    p.input=U.box(p.entry,12,0,264,44,"EditBox")
    p.input:SetAutoFocus(false)
    p.input:SetFontObject(GameFontHighlight)
    p.input:SetMaxLetters(12)
    p.input:SetScript("OnEnterPressed",submit)
    p.input:SetScript("OnEscapePressed",function(e) e:ClearFocus() end)
    p.find=U.button(p.entry,302,0,172,44,T("Find item"),submit)
    p.tip=U.label(p,24,520,836,68,"","lead",tint)
end
owner=R.register("Ledger",{
    wanted=function() return W.active==B end,
    start=function(o)
        R.on(o,"@ledger",function(_,key) if key==B.source then B.page=1 draw() end end)
    end})
function B.open(hub,section)
    if not p then build() end
    local s=F.style.forView(F.settings.effective(hub.draft.values))
    F.art.panel(p,s)
    assert(R.start(owner))
    switch(section=="Gold" and "Gold" or "Analytics")
end
function B.release()
    R.stop(owner,"Dormant")
    B.id,B.source=nil,nil
    if p then
        p.input:ClearFocus()
        p.input:SetText("")
        p.summary:SetText("")
        p.tip:SetText("")
        for _,b in ipairs(p.rows) do b:Hide() b.value:SetText("") b.label:SetText("") end
    end
end
