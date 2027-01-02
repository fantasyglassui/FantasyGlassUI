local F=_G.FantasyGlassUI17
if not F then return end
local W,U,P,C,R,T=F.workspace,F.ui,F.providers,F.client,F.runtime,F.T
local V={}
F.overview=V
local owner,p,refresh
local cards={
    {"Navigation","atlas","Planner"},
    {"Journal","journal"},
    {"Bags","book"},
    {"Activity","warnings"},
    {"Project board","projects","Workbench"},
    {"Prices","ledger","Gold","gold"},
    {"Analytics","ledger","Analytics"},
    {"Position","position"}}
local function specialist(key)
    local pack=P.providers[key]
    if not pack then return nil,nil,"Use Load packs to check "..key.."." end
    local data=P.data(key)
    if not data or not pack.valid(data) then return nil,nil,"Earlier records need review." end
    return pack,data
end
local function describe(i)
    local item=F.saved.item
    if i==1 then
        local loc=F.field.here() or "Current map unavailable"
        local pack,route,why=specialist("Planner")
        if not pack or #route==0 then return loc.."\n"..(why or "No saved stops.") end
        return #route..(#route==1 and " stop" or " stops").."   /   "..route[1].name.."\n"..F.field.direction({pin=route[1]})
    elseif i==2 then
        local j=F.journal.get()
        if not j then return "Journal unavailable." end
        return F.journal.step(j).."\n"..F.journal.pin(j)
    elseif i==3 then
        return item>0 and F.field.holdings(item) or "Select an item in Fieldbook to track its bag count."
    elseif i==4 then return F.signals.summary()
    elseif i==5 then
        local pack,data,why=specialist("Workbench")
        if not pack then return why end
        local summary,_,lines=pack.summary(data,"")
        if not lines then return summary end
        local n=0
        for _,line in ipairs(lines) do
            if line.missing==nil then return "Bags unavailable. Check the project again." end
            if line.missing>0 then n=n+1 end
        end
        return data.label.."\n".."Materials short   /   "..n.." of "..#lines
    elseif i==6 then
        local pack,data,why=specialist("Gold")
        if not pack then return why end
        local n=0
        for _ in pairs(data) do n=n+1 end
        return n..(n==1 and " manual quote\n" or " manual quotes\n")..(item>0 and "Item "..item.."   /   "..pack.price(item,1) or "Choose a tracked item for a unit price.")
    elseif i==7 then
        local pack,data,why=specialist("Analytics")
        if not pack then return why end
        return pack.run("status",data).."\n"..pack.rate(data)
    end
    local v=F.current
    local status=F.pauseRules and "Rules paused" or v.ruleMode and "Custom rules" or v.adapt and "Follow group" or "Manual"
    return v.layout.."   /   "..status.."\n"..(v.hud and F.units.warning or (v.hud and "Companion HUD enabled" or "Companion HUD off"))
end
refresh=function()
    if W.active~=V or C.locked() then return end
    R.cancel(owner,"refresh")
    for i,b in ipairs(p.cards) do
        local ok,detail=F.try("Overview","card",describe,i)
        b.detail:SetText(ok and detail or "Unavailable")
        local key=cards[i][3]
        b.state:SetText(key and key.."   /   "..P.status(key) or "Core")
    end
    p.pause.caption:SetText(T(F.signals.paused and "Resume cues" or "Pause cues"))
end
local function build()
    p=U.panel(1060,666)
    V.panel=p
    F.art.heading(p,352,T("Overview"),"masthead")
    p.load=U.button(p,382,16,170,44,T("Load packs"),function()
        local n=0
        for _,key in ipairs(P.names) do if P.require(key) then n=n+1 end end
        refresh()
        p.note:SetText(n.." of 4 packs available. Opening the overview never starts recording.")
    end)
    p.refresh=U.button(p,562,16,133,44,T("Refresh"),refresh)
    p.pause=U.button(p,705,16,172,44,"",function()
        p.note:SetText(F.signals.report(F.signals.paused and "resume" or "pause"))
        refresh()
    end)
    p.back=U.button(p,887,16,149,44,T("Back"),function() W.back("Home") end)
    p.cards={}
    for i,info in ipairs(cards) do
        local id=i
        local b=U.button(p,24+(i-1)%2*512,88+math.floor((i-1)/2)*126,500,115,"",function()
            local c=cards[id]
            local status=F.command(c[2],c[4] or "")
            if status and W.active==V then p.note:SetText(status) end
        end)
        b.name=U.label(b,14,6,234,32,T(info[1]),"subhead")
        b.state=U.label(b,249,6,236,32,"","label",{.76,.87,1},"RIGHT")
        b.detail=U.label(b,14,35,470,73,"","lead")
        p.cards[i]=b
    end
    p.note=U.label(p,26,597,1008,52,"","lead",{.79,.9,1})
end
owner=R.register("Overview",{
    wanted=function() return W.active==V end,
    start=function(o)
        local function invalidate(event)
            if event=="@signals" then p.cards[4].detail:SetText(F.signals.summary()) return end
            -- Never leave old counts visible while the next bag snapshot waits.
            if event=="BAG_UPDATE" or event=="@projects" then
                p.cards[3].detail:SetText("Checking bags…")
                p.cards[5].detail:SetText("Checking materials…")
            end
            R.schedule(o,"refresh",2,refresh)
        end
        for _,event in ipairs({"@journal","@ledger","@projects","@route","@signals","@settings",
            "BAG_UPDATE","ZONE_CHANGED_NEW_AREA","PLAYER_ENTERING_WORLD"}) do R.on(o,event,invalidate) end
    end,
    stop=function()
        for _,b in ipairs(p.cards) do b.detail:SetText("") end
        p.note:SetText("")
    end})
function V.open(hub)
    if not p then build() end
    F.art.panel(p,F.style.forView(F.settings.effective(hub.draft.values)))
    p.note:SetText("Applied settings. Select a card for details. Refresh after moving. Optional packs load on request.")
    assert(R.start(owner))
    refresh()
end
function V.release() R.stop(owner,"Dormant") end
