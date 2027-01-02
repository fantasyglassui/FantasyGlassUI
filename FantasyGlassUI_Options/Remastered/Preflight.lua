local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.preflight=B
local p
local D=F.store
local function jump(self)
    local a=B.pages[self.index]
    W.open(W.hub,F.clientChecks,a.failure or a.blocked or a.next or a.first)
end
local function refresh()
    local pages,totals=F.clientChecks.summary()
    B.pages,B.totals=pages,totals
    p.client:SetText(F.trial.client())
    p.status:SetText(T("Passed").."   "..totals[2].."     /     "..T("Failed").."   "..totals[3].."     /     "..T("Blocked").."   "..totals[4].."     /     "..T("Untested").."   "..totals[1])
    for i,b in ipairs(p.pages) do
        local a=pages[i]
        b.name:SetText(i.."    "..T(a.name))
        b.count:SetText(a[2].." / 6")
        b.state:SetText(T(a.failure and "Failed" or a.blocked and "Blocked" or a.next and "Untested" or "Passed"))
        b:highlight(a.failure~=nil or a.blocked~=nil)
        b.fill:SetWidth(math.max(1,544*a[2]/6))
        if a[2]>0 then b.fill:Show() else b.fill:Hide() end
    end
    local packs={}
    for _,name in ipairs(P.names) do packs[#packs+1]=name.."    /    "..T(P.status(name)) end
    p.packs:SetText(table.concat(packs,"\n"))
    -- (17.0 in Fantasy Glass UI: saved-data numbers, no alpha build names)
    local source=D.inherited and T("Saved data").." "..D.inherited.schema or D.row and T("Saved data").." "..D.schema or T("Defaults")
    p.source:SetText(T("Settings source").."    /    "..source.."     ·     "..T(F.writable and not F.safe and "Writable" or "Read only"))
    local checks={{"Journal",F.journal.get()},{"Gear snapshots",D.kits()},{"Recovery points",D.points()},{"Layouts",F.layout.entries()}}
    local issues={}
    for _,r in ipairs(checks) do if not r[2] then issues[#issues+1]=T(r[1]) end end
    p.data:SetText(#issues>0 and "Review    /    "..table.concat(issues," · ") or "Journal, kits, recovery points and layouts are readable.")
    p.health:SetText(T("Errors").."    "..F.health.errors.."    /    "..T("Pending").."    "..#S.changed(W.hub.draft))
    p.note:SetText("Choose a page to open the first failure, blocked check or untested step. Counts are manual and reset on reload. No version is certified here.")
end
local function build()
    p=U.panel(1130,696) B.panel=p
    F.art.heading(p,395,T("Session review"),"masthead")
    p.history=U.button(p,400,16,204,44,T("Upgrade review"),function() W.open(W.hub,F.handoff) end)
    p.refresh=U.button(p,616,16,142,44,T("Refresh"),refresh)
    p.checks=U.button(p,770,16,196,44,T("Client checks"),function() W.open(W.hub,F.clientChecks) end)
    p.back=U.button(p,978,16,127,44,T("Back"),function() W.back("Home") end)
    p.status=U.label(p,24,79,1080,51,"","section",muted)
    p.pages={}
    for i=1,18 do
        local b=U.button(p,24,125+(i-1)*26,570,24,"",jump) b.index=i
        b.name=U.label(b,14,0,299,24,"","entry")
        b.count=U.label(b,319,0,83,24,"","copy",nil,"CENTER")
        b.state=U.label(b,407,0,146,24,"","copy",amber,"RIGHT")
        b.fill=U.rect(b,13,24,1,2,{.32,.79,.71},"ARTWORK")
        p.pages[i]=b
    end
    p.client=U.label(p,620,142,483,53,"","subhead")
    p.source=U.label(p,620,197,483,51,"","copy",muted)
    p.data=U.label(p,620,248,483,64,"","copy")
    p.health=U.label(p,620,312,483,44,"","copy",amber)
    p.packs=U.label(p,620,361,483,123,"","entry",muted)
    p.install=U.button(p,620,489,485,42,T("Installation review"),function() W.open(W.hub,F.installView) end)
    p.compat=U.button(p,620,540,235,48,T("Client compatibility"),function() W.open(W.hub,F.compatibility) end)
    p.healthView=U.button(p,865,540,240,48,T("Module health"),function() W.open(W.hub,F.stability) end)
    p.note=U.label(p,24,604,810,74,"","copy",muted)
    p.retest=U.button(p,852,615,253,49,T("Trial comparison"),function() W.open(W.hub,F.retest) end)
end
function B.open(hub)
    if not p then build() end
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values))) refresh()
end
