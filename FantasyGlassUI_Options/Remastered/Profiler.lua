local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.profileView=B
local A=F.profiler
local p,draw
local function amount(n) return string.format("%.3f",n) end
local sorts={"total","delivered","wait","merged"}
local names={"Time","Events","Wait","Combined"}
local function compare()
    if A.current then return "Stop recording to compare." end
    local analytics,why=P.require("Analytics")
    if not analytics then return why end
    local d,reason=analytics.profileDelta(A.last,A.previous)
    if not d then return reason end
    return string.format("Against previous    ·    Late frames %+.1f percentage points    ·    ",d.over)..
        (d.cost and string.format("Queue %+.3f ms per frame",d.cost) or "Queue comparison unavailable.")
end
local function reset()
    B.confirm=nil p.clear.caption:SetText(T("Clear"))
end
draw=function()
    local t=A.read()
    p.toggle.caption:SetText(T(A.current and "Stop" or "Record"))
    p.toggle:highlight(A.current~=nil)
    p.duration.caption:SetText(B.duration.." s")
    p.sort.caption:SetText(T(names[B.sort]))
    local rows=t and t.rows or {}
    local key=sorts[B.sort]
    table.sort(rows,function(a,b)
        if a[key]==b[key] then return a.name<b.name end
        return a[key]>b[key]
    end)
    local values={"–","–","–","–"}
    if t then
        values[1]=string.format("%.1f s   /   %d",t.elapsed,t.frames)
        if t.frames>0 then
            values[2]=(t.p95>250 and ">250" or t.p95).." ms"
            values[3]=string.format("%.1f%%  /  %d FPS",100*t.over/t.frames,t.limit)
        end
        if t.timed>0 then values[4]=amount(t.total).." ms" end
    end
    for i,v in ipairs(values) do p.values[i]:SetText(v) end
    p.status:SetText(t and string.format("%s   ·   %d measured jobs    /    %d unknown    ·    Peak wait %d frames",
        A.current and T("Recording") or t.reason,t.timed,t.unknown,t.wait) or "Start a recording, close this window and play. Reopen to inspect the result.")
    B.pages=math.max(1,math.ceil(#rows/6))
    B.page=math.min(B.page,B.pages)
    p.page:SetText(B.page.." / "..B.pages)
    if B.pages>1 then p.next:Show() else p.next:Hide() end
    for i,b in ipairs(p.rows) do
        local r=rows[(B.page-1)*6+i]
        if r then
            local data={r.name,r.delivered,r.merged,r.count,r.cancelled,r.wait,
                r.count>r.unknown and amount(r.peak) or "–",r.count>r.unknown and amount(r.total) or "–"}
            for j,value in ipairs(data) do b.cells[j]:SetText(tostring(value)) end
            if t.total>0 and r.total>0 then
                b.bar:SetWidth(math.max(1,215*r.total/t.total)) b.bar:Show()
            else b.bar:Hide() end
            b:Show()
        else b:Hide() end
    end
end
local function build()
    p=U.panel(1130,676) B.panel=p
    F.art.heading(p,434,T("Performance profiler"),"poster")
    p.duration=U.button(p,458,16,105,44,"",function()
        if not A.current then B.duration=({[15]=30,[30]=60,[60]=15})[B.duration] draw() end
    end)
    p.toggle=U.button(p,575,16,131,44,"",function()
        reset()
        p.note:SetText(A.current and A.finish() or A.begin(B.duration))
        B.page=1 draw()
    end)
    p.toggle.helpText="Records frame intervals and queue counters in memory. Two results are kept until you clear them or reload."
    p.sort=U.button(p,718,16,138,44,"",function() B.sort=B.sort%4+1 B.page=1 draw() end)
    p.clear=U.button(p,868,16,107,44,T("Clear"),function()
        if B.confirm then A.clear() reset() p.note:SetText("Recordings cleared.") draw()
        else B.confirm=true p.clear.caption:SetText(T("Confirm")) p.note:SetText("Stop recording and clear both results?") end
    end)
    p.back=U.button(p,987,16,119,44,T("Back"),function() W.back("Home") end)
    p.values={}
    for i,title in ipairs({"Time / frames","Frame p95","Late frames","Timed queue"}) do
        local x=24+273*(i-1)
        U.rect(p,x,88,262,92,{.014,.027,.047},"BORDER")
        U.label(p,x+14,93,230,33,T(title),"lead",muted)
        p.values[i]=U.label(p,x+14,125,234,48,"","headline")
    end
    p.status=U.label(p,24,187,1082,38,"","entry")
    local cols={{"Owner",10,218},{"Events",235,93},{"Combined",332,119},{"Jobs",459,80},{"Cancelled",548,113},{"Wait",671,86},{"Peak ms",763,140},{"Total ms",913,152}}
    for i,col in ipairs(cols) do U.label(p,24+col[2],231,col[3],34,T(col[1]),"lead",muted,i==1 and "LEFT" or "RIGHT") end
    p.rows={}
    for i=1,6 do
        local row=U.box(p,24,272+(i-1)*43,1082,39)
        U.rect(row,0,0,1082,39,{.03,.068,.105})
        row.cells={}
        for j,col in ipairs(cols) do row.cells[j]=U.label(row,col[2],0,col[3],38,"","copy",j==8 and amber or nil,j==1 and "LEFT" or "RIGHT") end
        row.bar=U.rect(row,10,36,1,3,muted,"ARTWORK")
        p.rows[i]=row
    end
    p.note=U.label(p,24,533,1082,45,"","copy",amber)
    p.compare=U.button(p,24,593,199,48,T("Compare"),function() reset() p.note:SetText(compare() or "Analytics unavailable.") end)
    p.compare.helpText="Load Analytics to compare the latest two recordings with matching frame and queue targets."
    p.benchmarks=U.button(p,235,593,179,48,T("Benchmarks"),function() W.open(W.hub,F.benchmarks) end)
    U.label(p,430,576,371,87,"p95 covers all client frames. Time covers measured queue jobs. Wait is in frames.","lead",muted)
    p.page=U.label(p,816,594,104,45,"","copy",nil,"CENTER")
    p.next=U.button(p,938,593,168,48,T("Next"),function() B.page=B.page%B.pages+1 draw() end)
end
function B.open(hub)
    if not p then build() end
    local s=F.style.forView(S.effective(hub.draft.values))
    F.art.panel(p,s)
    for _,b in ipairs(p.rows) do U.paint(b.bar,s.accent) end
    B.page,B.sort,B.duration=1,1,A.current and A.current.duration or 30
    p.note:SetText("Record comparable scenes with the same settings. No names or event content are captured.")
    reset() draw()
    local elapsed,was=0,A.current
    p:SetScript("OnUpdate",function(_,dt)
        elapsed=elapsed+dt
        if elapsed>=.5 and (was or A.current) then elapsed=0 was=A.current draw() end
    end)
end
function B.release() p:SetScript("OnUpdate",nil) B.confirm=nil end
