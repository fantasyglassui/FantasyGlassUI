local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,P,R=F.workspace,F.ui,F.T,F.providers,F.runtime
local B={}
F.trends=B
local p,draw,owner
local muted,up,down={.7,.83,.94},{.44,.89,.84},{1,.64,.43}
local function sample()
    local data={}
    for i,n in ipairs({13,48,-25,37,0,84,-24,42,61,51,8,-16,88,98,30,0,-23,75,61,43}) do
        local row={at=1000*i,duration=300+i*20,net=n*100}
        if i==4 then row.net=nil elseif i==6 then row.duration=0 end
        data[i]=row
    end
    return data
end
local function choose(i)
    if not B.data or not B.data[i] then return end
    B.index=i
    for k,b in ipairs(p.bars) do b:highlight(k==i) end
    local r=B.data[i]
    local amount=r.net and string.format("%+.0f copper",r.net) or "Balance unknown"
    local group=i>=B.report.recent.first and "Recent" or i>=B.report.prior.first and "Prior" or "Earlier"
    p.detail:SetText(string.format("#%d    /    %s    /    %.0f seconds    /    %s",i,T(group),r.duration,amount))
end
local function card(b,w)
    b.rate:SetText(w.rate and string.format("%+.0f copper/hour",w.rate) or "Rate unavailable")
    b.caption:SetText(string.format("%d of %d covered   /   %.0f seconds   /   %d missing   /   %d untimed",w.used,w.count,w.seconds,w.missing,w.zero))
end
draw=function()
    local pack,why=P.require("Analytics")
    local data=pack and (B.sample and sample() or P.data("Analytics"))
    if not data or not pack.valid(data) then data={} why=why or "Records unavailable. Earlier data preserved." end
    B.data=data
    B.report=pack and pack.windows(data,B.n)
    p.sample:highlight(B.sample)
    p.saved:highlight(not B.sample)
    p.size:SetText(B.n.." + "..B.n)
    p.empty:SetText(why or (#data==0 and "Start a manual interval in the Ledger, then stop to record it." or ""))
    p.detail:SetText("")
    p.delta:SetText(B.report and pack.changeText(B.report) or "")
    p.label:SetText(B.sample and T("Sample data") or T("Intervals"))
    for _,k in ipairs({"recent","prior"}) do
        if B.report then card(p[k],B.report[k]) p[k]:Show() else p[k]:Hide() end
    end
    local peak=1
    for _,r in ipairs(data) do if r.duration>0 and r.net then peak=math.max(peak,math.abs(r.net)) end end
    for i,b in ipairs(p.bars) do
        local r=data[i]
        if r then
            local v=r.duration>0 and r.net
            b.symbol:SetText(r.net==nil and "?" or r.duration==0 and "×" or v==0 and "0" or v>0 and "+" or "-")
            if v and v~=0 then
                local height=math.max(2,math.floor(math.abs(v)/peak*67+.5))
                b.bar:SetHeight(height)
                W.move(b.bar,b,11,v>0 and 96-height or 99)
                U.paint(b.bar,v>0 and up or down)
                b.bar:Show()
            else b.bar:Hide() end
            U.paint(b.group,i>=B.report.recent.first and up or i>=B.report.prior.first and {.79,.71,1} or {.23,.29,.36})
            b:Show()
        else b:Hide() end
    end
    choose(math.min(B.index or #data,#data))
end
local function source(sampleMode)
    B.sample,B.index=sampleMode,nil
    draw()
end
local function build()
    p=U.panel(1080,678)
    B.panel=p
    F.art.heading(p,424,T("Interval trends"),"marquee")
    p.sample=U.button(p,547,16,146,44,T("Sample"),function() source(true) end)
    p.saved=U.button(p,704,16,169,44,T("Intervals"),function() source(false) end)
    p.ledger=U.button(p,885,16,171,44,T("Ledger"),function() W.open(W.hub,F.ledger,"Analytics") end)
    p.label=U.label(p,24,79,271,48,"","headline")
    U.label(p,287,79,460,48,"Net copper    /    Oldest to newest","copy",muted)
    p.less=U.button(p,822,79,54,44,"-",function() B.n=math.max(1,B.n-1) draw() end)
    p.size=U.label(p,878,79,122,44,"","entry",muted,"CENTER")
    p.more=U.button(p,1002,79,54,44,"+",function() B.n=math.min(10,B.n+1) draw() end)
    p.bars={}
    for i=1,20 do
        local n=i
        local b=U.button(p,24+(i-1)*52,142,44,205,"",function() choose(n) end)
        b.group=U.rect(b,6,194,32,3,muted,"ARTWORK")
        U.rect(b,0,97,44,1,muted,"BORDER")
        b.bar=U.rect(b,11,0,22,1,up,"ARTWORK")
        b.symbol=U.label(b,0,3,44,24,"","copy",nil,"CENTER")
        U.label(b,0,168,44,25,tostring(i),"label",muted,"CENTER")
        p.bars[i]=b
    end
    p.empty=U.label(p,28,148,1020,185,"","subhead",muted,"CENTER")
    p.detail=U.label(p,24,351,1032,51,"","entry")
    for i,k in ipairs({"prior","recent"}) do
        local b=U.box(p,24+(i-1)*525,405,507,132)
        p[k]=b
        U.rect(b,0,0,507,132,{.02,.036,.065})
        U.rect(b,0,0,5,132,i==1 and {.79,.71,1} or up,"BORDER")
        U.label(b,22,7,463,33,T(i==1 and "Prior" or "Recent"),"copy",muted)
        b.rate=U.label(b,22,39,463,44,"","feature")
        b.caption=U.label(b,22,83,466,44,"","lead",muted)
    end
    p.delta=U.label(p,24,542,1032,50,"","headline")
    U.label(p,24,588,831,68,"?  Unknown balance     ×  Untimed     0  Flat\nRates use covered seconds only. Compare two complete windows of equal record count.","lead",muted)
    p.back=U.button(p,885,600,171,46,T("Back"),function() W.back("Field") end)
end
owner=R.register("Trends",{wanted=function() return W.active==B end,
    start=function(o)
        R.on(o,"@ledger",function(_,key) if key=="Analytics" and not B.sample then source(false) end end)
    end})
function B.open(hub,query)
    if not p then build() end
    F.art.panel(p,F.style.forView(F.settings.effective(hub.draft.values)))
    assert(R.start(owner))
    B.n=5
    source(query=="sample")
end
function B.release()
    R.stop(owner,"Dormant")
    B.data,B.report,B.index=nil,nil,nil
    p.detail:SetText("")
    p.delta:SetText("")
    for _,b in ipairs(p.bars) do b:Hide() end
    p.recent:Hide() p.prior:Hide()
end
