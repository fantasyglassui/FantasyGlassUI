local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.batches=B
local p,owner,refresh
local function amount(n) return n and string.format("%.0f",n) or "?" end
local function clear(reason)
    B.result,B.from,B.deadline=nil,nil,nil
    p.project.caption:SetText(T("Project")) p.target.caption:SetText(T("Target"))
    p.input:ClearFocus() p.input:SetText("") p.volume:SetText("") p.capacity.caption:SetText(T("Capacity"))
    p.more:Hide()
    for _,b in ipairs(p.items) do b.row=nil b:Hide() end
    for _,v in ipairs(p.values) do v:SetText("—") end
    p.info:SetText(reason or "Snapshot changed. Refresh to update materials and quotes.")
end
local function expired()
    if not B.deadline then return false end
    local now=C.number(time)
    return not now or now<B.from or now>B.deadline
end
local function inspect(self)
    local r=self.row
    if not r or expired() or B.source~=P.data("Workbench") or C.count(r.id)~=r.held then return clear() end
    if r.missing and r.missing>0 and r.missing<=10000 then W.open(W.hub,F.market,r.id.." "..r.missing)
    else W.open(W.hub,F.stock,tostring(r.id)) end
end
local function draw()
    local a=B.result
    p.project.caption:SetText(B.names[B.index].."    /    "..B.index.." · "..#B.names)
    p.input:SetText(tostring(B.n))
    p.volume:SetText(T("Output").."    "..a.produced..(a.output and "   #"..a.output or ""))
    p.target.caption:SetText(T("Target").."   × "..B.target)
    p.capacity.caption:SetText(T("Capacity").."   × "..amount(a.capacity))
    for i,b in ipairs(p.items) do
        local r=a.rows[(B.page-1)*6+i] b.row=r
        if r then
            b.title:SetText(F.index.title(r.id)) b.id:SetText("#"..r.id.."    ·    × "..r.qty)
            b.held:SetText(amount(r.held)) b.need:SetText(amount(r.need)) b.short:SetText(amount(r.missing))
            b.buy:SetText(amount(r.buy)) b.full:SetText(amount(r.full)) b:Show()
        else b:Hide() end
    end
    if #a.rows>6 then p.more:Show() p.more.caption:SetText(T("Next").."    "..B.page.." / 2") else p.more:Hide() end
    for i,k in ipairs({"buy","full","unit","sale","margin"}) do p.values[i]:SetText(amount(a[k])) end
end
refresh=function()
    clear()
    p.prices:highlight(B.prices)
    local w,why=P.require("Workbench")
    if not w then return clear(why or "Workbench unavailable.") end
    local t=P.data("Workbench")
    if not t or not w.valid(t) or not t.id then return clear("Create a recipe with /fgui workbench need ITEM COUNT NAME.") end
    if B.source~=t then B.source,B.names,B.index,B.n,B.page=t,w.titles(t),1,nil,1 end
    local row=B.index==1 and t or t.projects[B.names[B.index]]
    B.target=math.ceil((row.target or 1)/(row.yield or 1))
    B.n=B.n or B.target
    local price,age
    if B.prices then
        local g=P.require("Gold")
        if g then price,why,age=g.estimator() end
    end
    B.result,why=w.batch(row,B.n,nil,price)
    if not B.result then return clear(why) end
    if age then B.from,B.deadline=age() end
    draw()
    p.info:SetText(not B.prices and "Direct inputs in bags. Select Prices to include Gold quotes. Select a material to inspect it." or
        not price and "Gold unavailable. Counts still work." or
        "Manual quotes in copper, before fees. Margin uses replacement cost. ? means stock or a fresh quote is unavailable.")
end
local function adjust(n)
    if not B.result then return end
    B.n=math.min(10000,math.max(1,n)) refresh()
end
local function build()
    p=U.panel(1144,700) B.panel=p
    F.art.heading(p,335,T("Batch costs"),"masthead")
    p.project=U.button(p,356,16,329,44,"",function()
        if not B.result then return end
        B.index,B.page,B.n=B.index%#B.names+1,1,nil refresh()
    end)
    p.prices=U.button(p,697,16,139,44,T("Prices"),function() B.prices=not B.prices refresh() end)
    p.refresh=U.button(p,848,16,137,44,T("Refresh"),refresh)
    p.back=U.button(p,997,16,123,44,T("Back"),function() W.back("Field") end)
    -- The pending quantity never changes the project record.
    p.less=U.button(p,24,85,62,46,"-",function() adjust((B.n or 1)-1) end)
    U.label(p,100,85,99,46,T("Batches"),"copy",muted)
    U.rect(p,202,85,84,46,{.012,.025,.048})
    p.input=U.box(p,214,85,62,46,"EditBox")
    p.input:SetFontObject(GameFontHighlight) p.input:SetAutoFocus(false) p.input:SetMaxLetters(10)
    p.input:SetScript("OnEnterPressed",function(self)
        local text=self:GetText()
        local n=text:match("^[1-9]%d*$") and tonumber(text)
        if not n or n>10000 then p.info:SetText("Enter 1 to 10000 batches and press Enter.") return end
        if not B.result then self:ClearFocus() self:SetText("") return end
        adjust(n)
    end)
    p.input:SetScript("OnEscapePressed",function(self) self:ClearFocus() self:SetText(B.result and tostring(B.n) or "") end)
    p.input:SetScript("OnEditFocusLost",function(self) self:SetText(B.result and tostring(B.n) or "") end)
    p.volume=U.label(p,293,85,247,46,"","copy",nil,"CENTER")
    p.plus=U.button(p,547,85,62,46,"+",function() adjust((B.n or 1)+1) end)
    p.target=U.button(p,623,85,216,46,"",function() adjust(B.target) end)
    p.capacity=U.button(p,851,85,269,46,"",function()
        if not B.result then return end
        local n=B.result.capacity
        if not n or n==0 then p.info:SetText("Capacity requires enough known stock for one batch.") return end
        adjust(n)
        if n>10000 then p.info:SetText("Preview limited to 10000 batches.") end
    end)
    local cols={{"Material",15,252},{"Bags",272,116},{"Required",396,106},{"Missing",513,113},{"Purchase cost",634,211},{"Replacement",853,218}}
    for i,c in ipairs(cols) do U.label(p,24+c[2],141,c[3],34,T(c[1]),"lead",muted,i>1 and "RIGHT" or "LEFT") end
    p.items,p.values={},{}
    for i=1,6 do
        local b=U.button(p,24,180+(i-1)*57,1096,52,"",inspect)
        b.title=U.label(b,15,0,252,27,"","copy") b.id=U.label(b,15,25,252,24,"","small",muted)
        for j,k in ipairs({"held","need","short","buy","full"}) do
            local c=cols[j+1]
            b[k]=U.label(b,c[2],0,c[3],52,"","copy",j==3 and amber or nil,"RIGHT")
        end
        p.items[i]=b
    end
    for i,k in ipairs({"Purchase cost","Replacement","Break-even / unit","Output value","Margin"}) do
        local x=24+(i-1)*221
        U.rect(p,x,536,212,76,{.013,.03,.055})
        U.label(p,x+12,541,190,29,T(k),"lead",muted)
        p.values[i]=U.label(p,x+12,570,190,36,"","subhead",amber)
    end
    p.info=U.label(p,24,623,896,61,"","copy",muted)
    p.more=U.button(p,940,630,180,45,"",function() if B.result then B.page=3-B.page draw() end end)
end
owner=R.register("BatchCosts",{wanted=function() return W.active==B end,start=function(o)
    for _,ev in ipairs({"@projects","BAG_UPDATE","BAG_UPDATE_DELAYED","BANKFRAME_CLOSED","PLAYER_ENTERING_WORLD"}) do R.on(o,ev,function() clear() end) end
    local elapsed=0
    p:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed>=.5 then elapsed=0 if expired() then clear() end end
    end)
end,stop=function() p:SetScript("OnUpdate",nil) end})
function B.open(hub)
    if not p then build() end
    B.prices=false
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values))) assert(R.start(owner)) refresh()
end
function B.release()
    R.stop(owner,"Dormant") clear("") B.source,B.names,B.n=nil,nil,nil
end
