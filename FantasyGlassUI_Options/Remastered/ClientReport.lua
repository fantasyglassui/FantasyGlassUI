local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client
local B={}
F.clientReport=B
local p
local fields={"Errors","Action blocked","Action forbidden","Rejected events","Queue full","Peak wait (frames)"}
local warning={1,.81,.49}
local quiet={.75,.84,.92}
-- Export only fixed identifiers and counters. Never copy error strings,
-- callback labels, chat, player identifiers or arguments from client events.
local function number(v)
    if not C.hidden(v) and F.finite(v) and v>=0 and v%1==0 and v<1e12 then
        return string.format("%.0f",v)
    end
    if not C.hidden(v) and type(v)=="string" and #v<=12 and v:match("^%d+$") then return v end
    return "?"
end
-- Snapshot existing frames only. Never ask for a new roster, load a pack or
-- identify a player while preparing a report.
local function coverage()
    local core=R.owners.Core
    local bindings=0
    for _,event in ipairs({"PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED"}) do
        if core.state=="Active" and core.listeners[event] and R.observing(event) then bindings=bindings+1 end
    end
    local g=F.raid
    local raid,incomplete="off",false
    if F.current.raid then
        raid="?"
        if R.owners.Raid.state=="Active" and not g.pending then
            if g.count==0 and not g.warning then raid="0/0"
            elseif g.count>0 and g.root:IsVisible() then
                local n=0
                for i=1,g.count do if g.cells[i] and g.cells[i]:IsVisible() then n=n+1 end end   -- (17.0: clickable frames)
                raid=n.."/"..g.count
                incomplete=n~=g.count
            end
        end
    end
    return bindings,raid,incomplete or raid=="?"
end
local function totals()
    local rejected=0
    for _,ok in pairs(R.registration) do if not ok then rejected=rejected+1 end end
    local function denied(k,event)
        if C.denied[k]>0 then return C.denied[k] end
        if R.observing(event) and not (C.uncertain and C.uncertain[event]) then return 0 end
        return "?"
    end
    return {F.health.errors,denied("blocked","ADDON_ACTION_BLOCKED"),
        denied("forbidden","ADDON_ACTION_FORBIDDEN"),rejected,R.rejected,R.measurements.wait}
end
local function snapshot()
    local id,label,valid,client=F.trial.clientInfo()
    local packages,problem=F.installation.coverage()
    local environment=(client and client:sub(1,1) or "?")..packages
    local a=totals()
    local area=F.health.lastArea or "-"
    local step=F.health.lastStep or "-"
    local combat,raid,incomplete=coverage()
    local source=C.lastRestriction or "-"
    local text=table.concat({"FGUI",F.version,id,"errors="..number(a[1]),"blocked="..number(a[2]),
        "forbidden="..number(a[3]),"registrationsFailed="..number(a[4]),"queueFull="..number(a[5]),
        "waitFrames="..number(a[6]),"last="..area.."/"..step,"combat="..combat.."/2",
        "raid="..raid,"env="..environment,"source="..source}," ")
    local evidence=F.trial.evidence()
    if evidence then
        -- Bound the copy even with maximum counters. A missing field cannot
        -- pass the strict review. Keep the original restriction identifier.
        local extra=" run="..evidence
        if #text+#extra<=256 then text=text..extra end
        if evidence=="?" then valid=false end
    end
    return a,text,label,valid,combat,raid,source,incomplete,problem
end
local function erase()
    p.copy:ClearFocus()
    p.copy:SetText("")
end
local function refresh(copy)
    if C.locked() or R.loading or not B.style then return end
    erase()
    local boundary=C.boundary
    local a,line,label,valid,combat,raid,source,incomplete,problem=snapshot()
    if C.locked(boundary) or not B.style then return end
    local s=B.style
    local issues=not valid or problem or combat~=2 or incomplete or source~="-" or F.health.lastArea~=nil
    for i,b in ipairs(p.stats) do
        local v=a[i]
        local warn=i<6 and (v=="?" or v>0)
        if warn then issues=true end
        U.paint(b.bg,F.finishUI.mix(s.bg,s.button,.44))
        U.paint(b.line,warn and warning or s.accent,.7)
        b.value:SetText(tostring(v))
        b.value:SetTextColor(unpack(warn and warning or s.light))
    end
    p.build:SetText(label)
    p.coverage[1]:SetText(T("Combat events").."    "..combat.."/2")
    p.coverage[2]:SetText(T("Raid frames").."    "..(raid=="off" and T("Off") or raid=="0/0" and "—" or raid))
    p.coverage[3]:SetText(T("Last restriction").."    "..(source=="-" and "—" or T(source)))
    for i,field in ipairs(p.coverage) do
        local warn=i==1 and combat~=2 or i==2 and incomplete or i==3 and source~="-"
        field:SetTextColor(unpack(warn and warning or s.light))
    end
    p.result:SetText(T(issues and "Review this session" or "No issues recorded"))
    p.result:SetTextColor(unpack(issues and warning or s.light))
    p.latest:SetText(T("Last issue").."    /    "..(F.health.lastArea or "—").."    "..(F.health.lastStep or ""))
    p.install:highlight(problem~=nil)
    p.status:SetText(problem and T("Installation review").."    /    "..T(problem) or
        T(issues and "Open Compatibility and Module health to investigate." or "These counters cannot confirm live compatibility."))
    if copy==true and B.style and not C.locked(boundary) then
        p.copy:SetText(line)
        p.copy:SetFocus()
        p.copy:HighlightText()
    end
end
local function build()
    p=U.panel(1120,660)
    B.panel=p
    F.art.heading(p,432,T("Client report"),"masthead")
    p.refresh=U.button(p,453,16,170,44,T("Refresh"),function() refresh(false) end)
    p.compat=U.button(p,635,16,231,44,T("Compatibility"),function() W.open(W.hub,F.compatibility) end)
    p.runtime=U.button(p,878,16,218,44,T("Runtime report"),function() W.open(W.hub,F.runtimeView) end)
    p.result=U.label(p,28,80,518,47,"","feature")
    p.build=U.label(p,554,80,540,47,"","copy",quiet,"RIGHT")
    p.stats={}
    for i,k in ipairs(fields) do
        local x=24+((i-1)%3)*362
        local y=142+math.floor((i-1)/3)*86
        local b={}
        b.bg=U.rect(p,x,y,348,75,quiet,"BORDER")
        b.line=U.rect(p,x,y,3,75,quiet,"ARTWORK")
        b.value=U.label(p,x+235,y+8,97,59,"","hero",nil,"RIGHT")
        U.label(p,x+18,y+8,215,59,T(k),"copy",quiet)
        p.stats[i]=b
    end
    p.latest=U.label(p,29,323,407,48,"","copy")
    p.install=U.button(p,446,324,222,45,T("Installation review"),function() W.open(W.hub,F.installView) end)
    p.health=U.button(p,680,324,198,45,T("Module health"),function() W.open(W.hub,F.stability) end)
    p.trial=U.button(p,890,324,206,45,T("Client checks"),function() W.open(W.hub,F.clientChecks) end)
    p.coverage={}
    for i=1,3 do p.coverage[i]=U.label(p,29+(i-1)*362,374,345,42,"","copy") end
    p.rule=U.rect(p,25,421,1070,1,quiet,"ARTWORK")
    p.status=U.label(p,29,427,1060,36,"","copy",quiet)
    U.label(p,29,464,1060,37,T("Local report only. No character names or chat."),"copy")
    p.well=U.rect(p,24,506,811,54,quiet,"BORDER")
    p.copy=U.box(p,38,508,779,50,"EditBox")
    p.copy:SetFontObject(GameFontHighlight)
    p.copy:SetAutoFocus(false)
    p.copy:SetMaxLetters(256)
    p.copy:SetScript("OnEscapePressed",erase)
    p.prepare=U.button(p,848,506,248,54,T("Prepare report"),function() refresh(true) end)
    p.prepare.uiKind="primary"
    U.label(p,29,575,1062,60,T("Press Ctrl+C to copy. Closing this window clears the text."),"copy",quiet)
end
function B.open(hub)
    if not p then build() end
    B.style=F.style.forView(S.effective(hub.draft.values))
    F.art.panel(p,B.style)
    U.paint(p.rule,B.style.accent,.32)
    U.paint(p.well,F.finishUI.mix(B.style.bg,B.style.button,.22))
    refresh(false)
end
function B.release()
    B.style=nil
    erase()
end
