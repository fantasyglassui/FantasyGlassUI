local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.stability=B
local p,draw,filter,refresh
local modes={"All","Active","Issues only","Pending"}
draw=function()
    B.armed=nil
    p.retry.caption:SetText(T("Retry"))
    p.retry:Hide()
    local s=B.snapshot
    p.summary:SetText(s.active.." active   /   "..s.failed.." failed   /   "..s.pending.." pending   /   "..s.rejected.." rejected events")
    p.filter.caption:SetText(T(modes[B.mode]))
    local pages=math.max(1,math.ceil(#B.rows/7))
    p.page:SetText(B.page.." / "..pages)
    if B.page>1 then p.prev:Show() else p.prev:Hide() end
    if B.page<pages then p.next:Show() else p.next:Hide() end
    for i,b in ipairs(p.rows) do
        local r=B.rows[(B.page-1)*7+i]
        b.item=r
        if r then
            local values={r.name,T(r.state),r.starts,r.failures,r.subscriptions,r.delivered,r.pending,r.wait}
            for k,v in ipairs(values) do b.cells[k]:SetText(tostring(v)) end
            b:Show() b:highlight(r==B.selected)
        else b:Hide() end
    end
    local r=B.selected
    if not r then p.note:SetText("No modules match this filter.") return end
    if r.retry then p.retry:Show() end
    p.note:SetText(r.name.."    ·    "..r.merged.." merged    /    "..r.cancelled.." cancelled    ·    "..
        (r.unsafe and "Cleanup failed. Restart unavailable." or r.retry and "Retry requires confirmation." or "Wait is in frames. Refresh for a new snapshot."))
end
filter=function()
    B.rows={}
    for _,r in ipairs(B.snapshot.rows) do
        if B.mode==1 or B.mode==2 and r.state=="Active" or B.mode==3 and (r.failures>0 or r.unsafe) or B.mode==4 and r.pending>0 then
            B.rows[#B.rows+1]=r
        end
    end
    B.page,B.selected=1,B.rows[1] draw()
end
refresh=function() B.snapshot=R.stability() filter() end
local function retry()
    local r=B.selected
    if not r or not r.retry then return end
    if B.armed~=r then
        B.armed=r p.retry.caption:SetText(T("Confirm"))
        p.note:SetText("Restart "..r.name.." once using applied settings? The error history is preserved.") return
    end
    local ok,why=R.retry(r.name,r.epoch)
    refresh()
    p.note:SetText(ok and r.name.." restarted. Verify its behaviour." or why)
end
local function build()
    p=U.panel(1148,689) B.panel=p
    F.art.heading(p,361,T("Module health"),"masthead")
    p.filter=U.button(p,381,16,167,44,"",function() B.mode=B.mode%4+1 filter() end)
    p.compat=U.button(p,559,16,173,44,T("Compatibility"),function() W.open(W.hub,F.compatibility) end)
    p.profile=U.button(p,743,16,119,44,T("Profiler"),function() W.open(W.hub,F.profileView) end)
    p.refresh=U.button(p,873,16,133,44,T("Refresh"),refresh)
    p.back=U.button(p,1017,16,107,44,T("Back"),function() W.back("Home") end)
    p.summary=U.label(p,24,80,1100,42,"","headline")
    local cols={{"Owner",14,219},{"State",242,141},{"Starts",390,79},{"Failures",481,99},{"Listeners",589,121},{"Events",724,129},{"Pending",868,111},{"Wait",992,91}}
    for i,c in ipairs(cols) do U.label(p,24+c[2],130,c[3],33,T(c[1]),"lead",muted,i>2 and "RIGHT" or "LEFT") end
    p.rows={}
    for i=1,7 do
        local b=U.button(p,24,171+(i-1)*53,1100,46,"",function(self) B.selected=self.item draw() end)
        b.cells={}
        for j,c in ipairs(cols) do b.cells[j]=U.label(b,c[2],0,c[3],46,"","copy",j==4 and amber or nil,j>2 and "RIGHT" or "LEFT") end
        p.rows[i]=b
    end
    p.note=U.label(p,24,548,1100,47,"","copy",muted)
    local function step(n) B.page=B.page+n B.selected=B.rows[(B.page-1)*7+1] draw() end
    p.prev=U.button(p,24,609,158,47,T("Previous"),function() step(-1) end)
    p.page=U.label(p,198,609,107,47,"","copy",nil,"CENTER")
    p.next=U.button(p,322,609,153,47,T("Next"),function() step(1) end)
    p.retry=U.button(p,889,609,235,47,T("Retry"),retry)
end
function B.open(hub,args)
    if not p then build() end
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values)))
    B.mode=args=="issues" and 3 or 1 refresh()
end
function B.release() B.armed,B.rows,B.selected,B.snapshot=nil,nil,nil,nil end
