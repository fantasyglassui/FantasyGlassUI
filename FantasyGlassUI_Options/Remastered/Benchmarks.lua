local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.benchmarks=B
local A=F.profiler
local p,draw
local function sample(t)
    if not t or t.frames==0 then return "—" end
    return string.format("%d frames   ·   %.1f s   ·   %.1f%% late",t.frames,t.elapsed,t.over*100/t.frames)
end
local function rate(v)
    return v and string.format("%.4f",v) or "—"
end
local function delta(v)
    if not v then return "—" end
    if math.abs(v)<.00005 then return "0.0000" end
    return string.format("%+.4f",v)
end
local function fill(bar,label,row)
    if not row then label:SetText("—") bar:Hide() return end
    label:SetText(string.format("%.1f%%",row.pct))
    if row.count>0 then bar:SetWidth(math.max(1,row.pct*1.68)) bar:Show() else bar:Hide() end
end
draw=function()
    B.last,B.prior=A.last,A.previous
    local x,y=A.distribution(B.prior),A.distribution(B.last)
    p.first:SetText(T("Previous").."    "..sample(B.prior))
    p.last:SetText(T("Latest").."    "..sample(B.last))
    for i,r in ipairs(p.bands) do
        local a,b=x and x[i],y and y[i]
        r.title:SetText((a or b) and (a or b).label or "")
        fill(r.left,r.first,a)
        fill(r.right,r.last,b)
    end
    local d=B.result
    local count=d and #d.rows or 0
    if count>7 then p.next:Show() else p.next:Hide() end
    for i,r in ipairs(p.rows) do
        local item=d and d.rows[(B.page-1)*7+i]
        if item then
            local value=B.events and "events" or "rate"
            local change=item.change
            if B.events then change=item.events end
            r.name:SetText(item.name)
            r.first:SetText(rate(item.before and item.before[value]))
            r.last:SetText(rate(item.now and item.now[value]))
            r.change:SetText(change and delta(change) or not item.before and T("New") or not item.now and T("Prior only") or "—")
            r:Show()
        else r:Hide() r.name:SetText("") end
    end
    p.mode.caption:SetText(T(B.events and "Events / frame" or "Queue ms / frame"))
    p.message:SetText(B.reason or (d and string.format("Late frames   %+.2f pp    /    Queue   %s ms per frame",d.over,delta(d.cost)))
        or "Finish two recordings and select Compare for owner changes.")
    p.info:SetText(A.current and "Recording in progress. Only finished samples are shown." or
        "Frame intervals in ms, rounded up. Bars cover all client frames. Owner time covers measured queue jobs only.")
end
local function reset()
    B.page,B.result,B.reason=1,nil,nil
    draw()
end
local function build()
    p=U.panel(1152,682) B.panel=p
    F.art.heading(p,359,T("Benchmarks"),"masthead")
    p.record=U.button(p,402,16,169,44,T("Profiler"),function() W.open(W.hub,F.profileView) end)
    p.compare=U.button(p,582,16,152,44,T("Compare"),function()
        local a,why=P.require("Analytics")
        B.page=1
        if a then B.result,B.reason=a.ownerComparison(A.last,A.previous)
        else B.result,B.reason=nil,why or "Analytics unavailable." end
        draw()
    end)
    p.mode=U.button(p,745,16,235,44,"",function() B.events=not B.events draw() end)
    p.back=U.button(p,991,16,137,44,T("Back"),function() W.back("Home") end)
    p.first=U.label(p,24,81,535,49,"","entry",muted)
    p.last=U.label(p,565,81,561,49,"","entry",amber)
    U.label(p,24,143,425,40,T("Frame intervals"),"headline")
    p.bands={}
    for i=1,8 do
        local y=190+(i-1)*45
        local r={}
        r.title=U.label(p,24,y,87,41,"","copy")
        r.first=U.label(p,112,y,80,41,"","lead",muted,"RIGHT")
        r.last=U.label(p,383,y,84,41,"","lead",amber,"RIGHT")
        U.rect(p,203,y+9,168,9,{.09,.13,.18},"BORDER")
        U.rect(p,203,y+23,168,9,{.09,.13,.18},"BORDER")
        r.left=U.rect(p,203,y+9,1,9,muted,"ARTWORK")
        r.right=U.rect(p,203,y+23,1,9,amber,"ARTWORK")
        p.bands[i]=r
    end
    for _,c in ipairs({{"Owner",500,235},{"Previous",743,112},{"Latest",866,116},{"Change",995,119}}) do
        U.label(p,c[2],141,c[3],39,T(c[1]),"copy",muted,c[2]==500 and "LEFT" or "RIGHT")
    end
    p.rows={}
    for i=1,7 do
        local r=U.box(p,nil,nil,627,44)
        W.move(r,p,495,190+(i-1)*50)
        r.name=U.label(r,5,0,232,44,"","copy")
        r.first=U.label(r,248,0,112,44,"","copy",muted,"RIGHT")
        r.last=U.label(r,371,0,116,44,"","copy",amber,"RIGHT")
        r.change=U.label(r,500,0,119,44,"","copy",nil,"RIGHT")
        p.rows[i]=r
    end
    p.message=U.label(p,24,552,868,48,"","subhead")
    p.next=U.button(p,930,552,191,46,T("Next"),function() B.page=B.page%math.ceil(#B.result.rows/7)+1 draw() end)
    p.info=U.label(p,24,606,856,58,"","copy",muted)
    p.pressure=U.button(p,900,613,221,44,T("Queue pressure"),function() W.open(W.hub,F.pressure) end)
end
function B.open(hub)
    if not p then build() end
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values)))
    B.events=false reset()
    local current=A.current
    p:SetScript("OnUpdate",function()
        if current~=A.current or B.last~=A.last or B.prior~=A.previous then current=A.current reset() end
    end)
end
function B.release()
    p:SetScript("OnUpdate",nil)
    B.result,B.last,B.prior=nil,nil,nil
end
