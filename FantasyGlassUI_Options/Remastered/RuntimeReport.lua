local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.runtimeView=B
local p,draw
local sorts={"delivered","jobs","merged"}
local names={"Deliveries","Jobs","Combined"}
local fields={"executed","merged","cancelled","deferred","rejected","reused"}
local labels={"Jobs","Combined","Cancelled","Deferrals","Queue full","Reused records"}
local white={1,1,1}
local function value(n)
    if n==nil then return T("Unknown") end
    if n>9999999 then return string.format("%.2g",n) end
    return tostring(n)
end
-- Only explicit button presses may request the client's memory refresh.
-- A partial sum or changed set of packages cannot support a comparison.
local packages={"Main","Options","Locales","Planner","Gold","Analytics","Workbench"}
local function selection()
    local mask=1
    for i=2,#packages do if P.providers[packages[i]] then mask=mask+2^(i-1) end end
    return mask
end
local function available(boundary)
    return not C.locked(boundary) and not F.safe and B.style and W.active==B
end
local function memory(boundary)
    if not available(boundary) then return end
    local original=selection()
    local refresh=C.method(C_AddOns,"UpdateAddOnMemoryUsage")
    local read=C.method(C_AddOns,"GetAddOnMemoryUsage")
    if type(refresh)~="function" or type(read)~="function" then return end
    if not available(boundary) then return end
    local ok,result=pcall(refresh)
    if not ok or C.hidden(result) or result==false or not available(boundary) or selection()~=original then return end
    local total,mask=0,0
    for i,pack in ipairs(packages) do
        if i==1 or P.providers[pack] then
            local key=i==1 and F.addon or F.addon.."_"..pack
            local kb=C.number(read,key)
            if not kb or kb<0 or kb>=1e9 or not available(boundary) then return end
            mask=mask+2^(i-1)
            total=total+kb
        end
    end
    if original==mask and selection()==original then return total,mask end
end
local function sample(action)
    local boundary=C.boundary
    if not available(boundary) then return end
    if action=="reset" then B.base=nil B.wantMemory=false end
    local now=R.snapshot()
    if B.wantMemory and (action=="refresh" or action=="baseline") then
        now.kb,now.loaded=memory(boundary)
    end
    if not available(boundary) then return end
    -- A failed refresh cannot silently replace a usable memory baseline.
    if action=="baseline" and (not B.wantMemory or now.kb) then B.base=now end
    B.now,B.page=now,1
    draw()
end
local function label(b,text) b.caption:SetText(T(text)) end
draw=function()
    local now,base=B.now,B.base
    local v=R.compare(now,base,sorts[B.sort])
    B.report=v
    local s=B.style
    local period=base and T("Since baseline") or T("Since login")
    if base and v.elapsed then period=period..string.format("     /     %.1f s",v.elapsed) end
    p.period:SetText(period)
    p.widgets:SetText(T("Widgets built").."    "..value(v.created))
    local metrics={now.login and string.format("%.2f ms",now.login) or T("Unknown"),value(now.active),
        value(now.subscriptions),value(now.pending),value(now.wait)}
    for i,card in ipairs(p.values) do card:SetText(metrics[i]) end
    for i,n in ipairs(p.queue) do n:SetText(value(v[fields[i]])) end
    label(p.sort,names[B.sort])
    local maxPage=math.max(1,math.ceil(#v.rows/6))
    B.page=math.min(maxPage,B.page)
    local peak=math.max(1,v.rows[1] and v.rows[1][sorts[B.sort]] or 1)
    for i,row in ipairs(p.rows) do
        local r=v.rows[(B.page-1)*6+i]
        if row.band then
            if r then U.paint(row.band,s.button,.38) row.band:Show() else row.band:Hide() end
        end
        row.name:SetText(r and r.name or "")
        for j,key in ipairs(sorts) do
            row.values[j]:SetText(r and value(r[key]) or "")
            row.values[j]:SetTextColor(unpack(j==B.sort and s.light or white))
        end
        local n=r and r[sorts[B.sort]] or 0
        if n>0 then
            U.paint(row.track,s.accent)
            row.track:SetWidth(math.max(1,220*n/peak)) row.track:Show()
        else row.track:Hide() end
    end
    if #v.rows==0 then p.empty:Show() else p.empty:Hide() end
    if maxPage>1 then
        p.next.caption:SetText(T("Next").."   "..B.page.." / "..maxPage) p.next:Show()
    else p.next:Hide() end
    p.memory.caption:SetText(T("Memory sample").."   /   "..T(B.wantMemory and "On" or "Off"))
    p.memory:highlight(B.wantMemory)
    local m
    if not B.wantMemory then m=T("Optional client reading")
    elseif not now.kb then m=T("Unknown")
    elseif base and base.kb and base.loaded==now.loaded then
        m=string.format("%.1f KB   /   %+.1f KB",now.kb,now.kb-base.kb)
    else
        m=string.format("%.1f KB",now.kb).."   /   "..T("No comparison")
    end
    p.kb:SetText(m)
    p.note:SetText(T("Set a baseline, play, then refresh. Top values cover the session."))
end
local function build()
    p=U.panel(1136,688) B.panel=p
    F.art.heading(p,410,T("Runtime report"),"masthead")
    p.mark=U.button(p,440,16,202,44,T("Set baseline"),function() sample("baseline") end)
    p.refresh=U.button(p,653,16,157,44,T("Refresh"),function() sample("refresh") end)
    p.reset=U.button(p,821,16,130,44,T("Reset"),function() sample("reset") end)
    p.back=U.button(p,962,16,149,44,T("Back"),function() W.back("Home") end)
    p.values,p.queue,p.rows,p.edges={},{},{},{}
    for i,k in ipairs({"Core startup","Active modules","Subscriptions","Pending jobs","Peak wait (frames)"}) do
        local x=24+(i-1)*219
        U.rect(p,x,92,211,91,{.018,.032,.055},"BORDER")
        p.edges[i]=U.rect(p,x,92,211,2,muted,"ARTWORK")
        U.label(p,x+9,98,193,36,T(k),"lead",muted,"CENTER")
        p.values[i]=U.label(p,x+7,132,197,42,"","feature",nil,"CENTER")
    end
    p.period=U.label(p,25,194,439,49,"","section")
    p.widgets=U.label(p,468,194,273,49,"","copy",muted,"RIGHT")
    U.label(p,771,194,337,49,T("Queue activity"),"section")
    U.rect(p,24,248,722,36,{.029,.052,.081},"BORDER")
    U.label(p,40,247,218,37,T("Owner"),"lead",muted)
    for j,k in ipairs(names) do U.label(p,276+151*(j-1),247,143,37,T(k),"lead",muted,"RIGHT") end
    p.empty=U.label(p,44,349,679,74,T("No activity in this interval"),"entry",muted,"CENTER")
    for i,k in ipairs(labels) do
        local y=286+(i-1)*43
        local row={values={}}
        if i%2==0 then row.band=U.rect(p,24,y,722,42,{.015,.027,.044},"BORDER") end
        row.name=U.label(p,40,y,223,39,"","copy")
        row.track=U.rect(p,40,y+38,1,2,amber,"ARTWORK")
        for j=1,3 do row.values[j]=U.label(p,276+151*(j-1),y,143,40,"","copy",nil,"RIGHT") end
        p.rows[i]=row
        local ry=248+(i-1)*39
        U.label(p,773,ry,206,38,T(k),"copy",muted)
        p.queue[i]=U.label(p,982,ry,123,38,"","entry",nil,"RIGHT")
    end
    p.kb=U.label(p,765,490,348,48,"","entry",nil,"CENTER")
    p.sort=U.button(p,24,557,169,44,"",function() B.sort=B.sort%3+1 B.page=1 draw() end)
    p.sort.helpText=T("Change the ranking column")
    p.next=U.button(p,203,557,158,44,"",function() B.page=B.page%math.max(1,math.ceil(#B.report.rows/6))+1 draw() end)
    p.pressure=U.button(p,373,557,181,44,T("Queue pressure"),function() W.open(W.hub,F.pressure) end)
    p.health=U.button(p,565,557,181,44,T("Module health"),function() W.open(W.hub,F.stability) end)
    p.memory=U.button(p,770,557,341,44,"",function()
        B.wantMemory=not B.wantMemory
        sample("refresh")
    end)
    p.memory.helpText=T("Read loaded packages only on request.")
    p.note=U.label(p,26,611,612,61,"","copy",muted)
    -- (17.0 speed) the Cost report (memory, CPU where the game offers it, the heaviest features) into chat
    p.cost=U.button(p,649,617,218,44,T("Cost"),function() F.say(table.concat(F.profiler.cost(),"\n")) end)
    p.cost.helpText=T("Features are timed while this page is open.")
    p.diagnostics=U.button(p,879,617,232,44,T("Client report"),function() W.open(W.hub,F.clientReport) end)
end
function B.open(hub)
    if not p then build() end
    B.style=F.style.forView(S.effective(hub.draft.values))
    F.art.panel(p,B.style)
    for _,edge in ipairs(p.edges) do U.paint(edge,B.style.accent) end
    B.sort=1 sample("open")
    F.profiler.hold("report",true)   -- (17.0 speed) time the features only while this page is open
end
function B.release()
    F.profiler.hold("report",false)
    B.now,B.report,B.style=nil,nil,nil
end
