local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.pressure=B
local A=F.profiler
local p,draw
local labels={"0","1","2–3","4–7","8–11","12+"}
draw=function()
    local result
    if B.earlier then result=A.previous else result=A.read() end
    local t=A.pressure(result)
    B.data=t
    p.mode.caption:SetText(T(B.earlier and "Previous" or A.current and "Recording" or "Latest"))
    p.summary:SetText(t and string.format("%s   %.3f ms       /       %s   %d       /       %s   %d",T("Queue target"),result.budget,T("Jobs"),t.analysed,T("Delayed"),t.waiting)
        or "Start a recording in Profiler to inspect queued work.")
    local v=t and result.pressure
    local stats=v and {v.depth,v.deferred,v.over,t.slow,result.unknown} or {}
    for i,b in ipairs(p.stats) do b:SetText(tostring(stats[i] or "—")) end
    for i,b in ipairs(p.bins) do
        local n=t and t.bins[i]
        b.count:SetText(tostring(n or "—"))
        if n and n>0 then b.bar:SetWidth(math.max(1,n/t.analysed*255)) b.bar:Show() else b.bar:Hide() end
    end
    local pages=t and math.ceil(#t.owners/6) or 0
    if pages>1 then
        B.page=math.min(pages,B.page)
        p.next.caption:SetText(T("Next").."   "..B.page.." / "..pages) p.next:Show()
    else B.page=1 p.next:Hide() end
    for i,b in ipairs(p.rows) do
        local r=t and t.owners[i+(B.page-1)*6]
        b.owner:SetText(r and r.name or "")
        b.values:SetText(r and string.format("%d     /     %d     /     %d",r.count,r.count-r.delays[1],r.wait) or "")
    end
    p.note:SetText(t and t.analysed==0 and "No queued callbacks in this recording. Synchronous events and client rendering are outside these counts." or
        "Wait counts dispatcher updates before a job ran. Long jobs exceeded the whole queue target. Unknown timings still contribute to the wait chart.")
end
local function build()
    p=U.panel(1136,688) B.panel=p
    F.art.heading(p,388,T("Queue pressure"),"masthead")
    p.mode=U.button(p,409,16,186,44,"",function() B.earlier=not B.earlier B.page=1 draw() end)
    p.profiler=U.button(p,606,16,166,44,T("Profiler"),function() W.open(W.hub,F.profileView) end)
    p.bench=U.button(p,783,16,182,44,T("Benchmarks"),function() W.open(W.hub,F.benchmarks) end)
    p.back=U.button(p,976,16,136,44,T("Back"),function() W.back("Home") end)
    p.summary=U.label(p,25,79,1085,50,"","subhead")
    p.stats,p.bins,p.rows={},{},{}
    for i,key in ipairs({"Peak depth","Deferrals","Over budget","Long jobs","Untimed jobs"}) do
        local x=24+(i-1)*220
        U.rect(p,x,137,207,94,{.012,.027,.048})
        U.label(p,x+8,141,191,37,T(key),"copy",muted,"CENTER")
        p.stats[i]=U.label(p,x+9,178,189,46,"","hero",amber,"CENTER")
    end
    U.label(p,24,244,414,43,T("Wait in frames"),"subhead",muted)
    U.label(p,504,244,244,43,T("Owner"),"subhead",muted)
    U.label(p,749,244,358,43,T("Jobs / delayed / max wait"),"copy",muted,"RIGHT")
    for i,label in ipairs(labels) do
        local y=294+(i-1)*43
        U.label(p,25,y,73,38,label,"entry")
        U.rect(p,105,y+14,255,9,{.10,.15,.22})
        p.bins[i]={bar=U.rect(p,105,y+14,1,9,amber,"ARTWORK"),count=U.label(p,365,y,96,38,"","copy",nil,"RIGHT")}
        if i%2==1 then U.rect(p,493,y,619,41,{.014,.032,.055}) end
        p.rows[i]={owner=U.label(p,505,y,267,40,"","entry"),values=U.label(p,778,y,318,40,"","entry",amber,"RIGHT")}
    end
    p.runtime=U.button(p,24,558,232,44,T("Runtime report"),function() W.open(W.hub,F.runtimeView) end)
    p.next=U.button(p,884,558,228,44,"",function() B.page=B.page%math.ceil(#B.data.owners/6)+1 draw() end)
    p.note=U.label(p,24,611,1088,58,"","copy",muted)
end
function B.open(hub)
    if not p then build() end
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values)))
    B.earlier,B.page=false,1 draw()
    local elapsed,active=0,A.current
    p:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed>=.5 and (active or A.current) then
            active=A.current elapsed=0 draw()
        end
    end)
end
function B.release() p:SetScript("OnUpdate",nil) B.data=nil end
