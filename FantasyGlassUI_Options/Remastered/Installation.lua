local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.installView=B
local I=F.installation
local p
local function draw()
    local rows=I.snapshot()
    for i,row in ipairs(rows) do
        local b=p.rows[i]
        b.key:SetText(T(row.key))
        b.state:SetText(T(row.state))
        local style=p.panelStyle
        local issue=row.state=="Version mismatch" or row.state=="Load failed" or row.state=="Missing or unverified"
        b.state:SetTextColor(unpack(issue and amber or row.state=="Loaded" and style.activeInk or style.light))
        U.paint(b.rail,issue and amber or style.accent,i==B.index and 1 or .18)
        b.version:SetText(row.version or "—")
        b:highlight(i==B.index)
    end
    local row=rows[B.index]
    p.title:SetText(T(row.key))
    p.kind:SetText(T(row.required and "Base package" or "Optional pack"))
    p.build:SetText(T(row.state).."   /   "..(row.version or "—"))
    local status=row.origin and (T(row.origin)..(row.generation and "   /   A"..row.generation or "")) or ""
    p.origin:SetText(status)
    local message="No action needed."
    if row.state=="Version mismatch" then message="Replace with the matching build."
    elseif row.state=="Missing or unverified" or row.state=="Load failed" then message="Check folder and enable this package."
    elseif row.canLoad then message="Load to check registration."
    elseif row.origin=="Unreadable" then message="Check backups before making changes." end
    p.action:SetText(T(message))
    if row.canLoad then p.load:Show() else p.load:Hide() end
    p.note:SetText(B.message or T("Select a package to inspect it.").."    /    "..F.version)
end
local function choose(b) B.index,B.message=b.rank,nil draw() end
local function build()
    p=U.panel(1136,688) B.panel=p
    F.art.heading(p,510,T("Installation review"),"masthead")
    p.refresh=U.button(p,530,16,180,44,T("Refresh"),function() B.message=nil draw() end)
    p.setup=U.button(p,720,16,190,44,T("Setup"),function() W.open(W.hub,F.setup) end)
    p.back=U.button(p,920,16,192,44,T("Home"),function() W.back("Home") end)
    U.label(p,42,82,170,36,T("Package"),"lead",muted)
    U.label(p,221,82,200,36,T("Version"),"lead",muted)
    U.label(p,436,82,255,36,T("Status"),"lead",muted)
    p.rows={}
    for i=1,7 do
        local b=U.button(p,24,125+(i-1)*61,684,54,"",choose)
        b.rail=U.rect(b,1,5,3,44,muted,"ARTWORK")
        b.key=U.label(b,18,0,174,54,"","subhead")
        b.version=U.label(b,197,0,204,54,"","copy",muted)
        b.state=U.label(b,412,0,262,54,"","copy")
        b.rank=i p.rows[i]=b
    end
    p.summaryBase=U.rect(p,728,92,384,453,{.012,.025,.044},"BORDER")
    p.summaryEdge=F.finishUI.edge(p,728,92,384,453)
    p.summaryRule=U.rect(p,752,269,336,1,muted,"ARTWORK")
    p.kind=U.label(p,752,110,336,37,"","copy",muted)
    p.title=U.label(p,752,149,336,54,"","poster")
    p.build=U.label(p,752,211,336,53,"","copy")
    p.origin=U.label(p,752,278,336,52,"","entry",amber)
    p.action=U.label(p,752,337,336,94,"","entry",muted)
    p.load=U.button(p,752,467,336,52,T("Load selected"),function()
        local ok,msg=I.load(B.index,W.hub.draft)
        B.message=ok and T("Loaded") or T(msg)
        draw()
    end)
    p.load.uiKind="primary"
    p.load.captionFloor=16
    p.note=U.label(p,26,553,1084,49,"","copy",muted)
    p.handoff=U.button(p,24,612,350,52,T("Upgrade review"),function() F.command("handoff","") end)
    p.exchange=U.button(p,392,612,350,52,T("Design exchange"),function() F.command("exchange","") end)
    p.checks=U.button(p,760,612,352,52,T("Client checks"),function() W.open(W.hub,F.clientChecks) end)
end
function B.open(hub)
    if not p then build() end
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values)))
    U.paint(p.summaryBase,F.finishUI.mix(p.panelStyle.bg,p.panelStyle.button,.32))
    F.finishUI.tint(p.summaryEdge,p.panelStyle.accent,.32)
    U.paint(p.summaryRule,p.panelStyle.light,.26)
    B.index,B.message=1,nil
    draw()
end
function B.release() B.message=nil end
