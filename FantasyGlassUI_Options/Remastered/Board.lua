local F=_G.FantasyGlassUI17
if not F then return end
local U,W,R,P,T=F.ui,F.workspace,F.runtime,F.providers,F.T
local B={}
F.board=B
local p,owner
local function refresh()
    R.cancel(owner,"materials")
    local t=P.data("Workbench")
    for _,row in ipairs(p.rows) do row:Hide() end
    if not t or not B.provider.valid(t) then
        p.title:SetText("Project data unavailable")
        p.summary:SetText("Earlier records are held for review.")
        p.pager:SetText("")
        B.names=nil
        return
    end
    B.names=B.provider.titles(t)
    local summary,details,lines,steps=B.provider.summary(t,B.prices and "cost" or "",B.all,B.chain)
    p.chain:highlight(B.chain)
    if B.chain then p.tip:SetText(steps and (steps[1] or "All intermediate needs covered.").."   /   Use /fgui workbench chain for all steps." or summary)
    elseif t.output then summary="Makes "..t.output.."  /  "..summary end
    p.title:SetText(B.all and T("All projects") or t.label or T("New project"))
    p.summary:SetText(summary)
    p.range.caption:SetText(B.all and T("Current project") or T("All projects"))
    p.cost:highlight(B.prices)
    local pages=math.max(1,math.ceil(#(lines or {})/5))
    B.page=math.max(1,math.min(B.page,pages))
    p.pager:SetText(B.page.." / "..pages)
    for i,b in ipairs(p.rows) do
        local k=(B.page-1)*5+i
        local line=lines and lines[k]
        if line then
            b.id:SetText(tostring(line.id))
            b.label:SetText((details[k]:gsub("^Item %d+%s*·%s*","")))
            local width=math.floor(142*math.min(1,(line.actual or 0)/line.need))
            if width>0 then b.fill:SetWidth(width) b.fill:Show() else b.fill:Hide() end
            b.state:SetText(not line.actual and T("Unknown") or line.missing==0 and T("Ready") or "-"..line.missing)
            b:Show()
        end
    end
end
local function edit(action)
    local value=p.input:GetText()
    p.input:ClearFocus()
    if value=="" then p.tip:SetText("Enter an item ID, quantity and optional project name first.") return end
    local command=action.." "..value
    local answer=P.run(action=="quote" and "Gold" or "Workbench",command)
    p.tip:SetText(answer)
    B.page=1
    refresh()
end
local function build()
    p=U.panel(968,678)
    B.panel=p
    local tint={.65,.86,.97}
    W.art(p,"gem_lantern",22,14,42,42,tint)
    U.label(p,74,12,134,46,T("Workbench"),"banner")
    p.supplies=U.button(p,211,16,120,42,T("Supplies"),function()
        W.open(W.hub,F.supplies,"project")
    end)
    p.cycle=U.button(p,342,16,160,42,T("Next project"),function()
        if not B.names or #B.names<2 then p.tip:SetText("Create another named project first.") return end
        local current=B.names[1]
        local sorted=F.copy(B.names)
        table.sort(sorted)
        for i,name in ipairs(sorted) do
            if current==name then
                p.tip:SetText(P.run("Workbench","use "..sorted[i%#sorted+1]))
                break
            end
        end
        B.page,B.all,B.chain=1,false,false
        refresh()
    end)
    p.range=U.button(p,512,16,164,42,"",function() B.all=not B.all B.chain=false B.page=1 refresh() end)
    p.cost=U.button(p,686,16,138,42,T("Prices"),function() B.prices=not B.prices refresh() end)
    U.button(p,834,16,110,42,T("Back"),function() W.back() end)
    p.title=U.label(p,24,70,360,62,"","headline",tint)
    p.summary=U.label(p,392,68,552,64,"","copy",nil,"RIGHT")
    U.label(p,34,140,140,26,T("Item"),"label",tint)
    U.label(p,184,140,490,26,"Accessible bags   /   Current requirements","label",tint)
    U.label(p,772,140,154,26,T("Coverage"),"label",tint,"CENTER")
    p.rows={}
    for i=1,5 do
        local b=U.box(p,24,172+(i-1)*58,920,54)
        U.rect(b,0,0,920,54,{.025,.045,.075})
        b.id=U.label(b,10,0,136,54,"","copy",tint)
        b.label=U.label(b,160,0,560,54,"","lead")
        U.rect(b,754,39,142,5,{.17,.22,.27},"BORDER")
        b.fill=U.rect(b,754,39,142,5,{.33,.87,.78},"ARTWORK")
        b.state=U.label(b,740,0,170,36,"","lead",nil,"CENTER")
        p.rows[i]=b
    end
    U.button(p,24,468,98,40,T("Previous"),function() B.page=B.page-1 refresh() end)
    p.pager=U.label(p,125,470,64,38,"","copy",tint,"CENTER")
    p.next=U.button(p,192,468,86,40,T("Next"),function() B.page=B.page+1 refresh() end)
    p.chain=U.button(p,286,468,90,40,T("Chain"),function()
        B.chain=not B.chain
        B.all,B.page=false,1
        p.tip:SetText("")
        refresh()
    end)
    p.output=U.button(p,384,468,100,40,T("Output"),function() edit("output") end)
    U.button(p,492,468,116,40,T("Refresh"),refresh)
    p.guide=U.button(p,616,468,154,40,T("Guide preview"),function()
        p.tip:SetText(P.run("Workbench",B.chain and "guide chain" or B.all and "guide all" or "guide"))
    end)
    U.button(p,778,468,166,40,T("Copy shortages"),function()
        local err=F.inspect.copy(B.chain and "chain" or B.all and "all needs" or "needs")
        if err then p.tip:SetText(err) end
    end)
    U.rect(p,24,526,368,46,{.009,.016,.032})
    p.input=U.box(p,34,526,348,46,"EditBox")
    p.input:SetAutoFocus(false)
    p.input:SetFontObject(GameFontHighlight)
    p.input:SetMaxLetters(84)
    local function done(e) e:ClearFocus() end
    p.input:SetScript("OnEnterPressed",done)
    p.input:SetScript("OnEscapePressed",done)
    for i,pair in ipairs({{"New project","need"},{"Material","add"},{"Batch","batch"},{"Quote","quote"}}) do
        local op=pair[2]
        local b=U.button(p,404+(i-1)*137,526,130,46,T(pair[1]),function() edit(op) end)
        p[op]=b
    end
    U.label(p,24,580,920,38,"New · ID qty name      Material · ID qty      Batch · target yield      Quote · ID copper      Output · ID or off","lead",tint)
    p.tip=U.label(p,24,620,920,42,"","lead")
end
owner=R.register("ProjectsView",{
    wanted=function() return W.active==B end,
    start=function(o)
        local function invalidate()
            F.inspect.close()
            p.summary:SetText("Checking holdings…")
            for _,b in ipairs(p.rows) do b:Hide() end
            if not R.schedule(o,"materials",2,refresh) then p.summary:SetText("Refresh to check holdings.") end
        end
        R.on(o,"BAG_UPDATE",invalidate)
        R.on(o,"@projects",invalidate)
    end,
    stop=function()
        if p then
            p.input:ClearFocus()
            p.input:SetText("")
            p.title:SetText("")
            p.tip:SetText("")
            p.summary:SetText("")
        end
    end})
function B.open(hub)
    B.provider=assert(P.providers.Workbench)
    if not p then build() end
    assert(R.start(owner))
    B.page,B.all,B.prices,B.chain=1,false,false,false
    p.tip:SetText("Project and quote edits save immediately. No purchases or crafting actions.")
    local style=F.style.forView(F.settings.effective(hub.draft.values))
    F.art.panel(p,style)
    refresh()
end
function B.release()
    F.inspect.close()
    R.stop(owner,"Dormant")
    B.names,B.provider=nil,nil
end
