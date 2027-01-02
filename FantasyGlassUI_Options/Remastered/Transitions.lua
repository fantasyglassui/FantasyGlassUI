local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.transitionView=B
local state=F.transitions
local keys={"Combat start","Combat end","Vehicle in","Vehicle out","Control lost","Control gained","Form","Roster","World entry"}
local p,owner
local function summary()
    for i,k in ipairs(keys) do p.counts[i]:SetText(tostring(state.counts[k] or 0)) end
    p.last:SetText(T("Latest event").."     /     "..(state.last and T(state.last) or "—"))
    p.info:SetText(T("Applied").."    /    "..T(F.current.actionSource).."    ·    "..T("Page").." "..F.current.actionPage)
end
local function clear(msg)
    B.snapshot=nil
    for _,r in ipairs(p.rows) do
        r.native:SetText("—") r.fixed:SetText("—") r.diff:SetText("")
        r.dot:Hide()
    end
    p.note:SetText(msg or "")
end
local function stale()
    summary()
    clear("Mapping changed. Choose Snapshot to read the current buttons.")
end
local function snapshot()
    clear()
    if C.locked() or R.loading then return stale() end
    local rows={}
    for i=1,12 do
        local slot=F.actionReadout.resolve(i,"Game buttons",1)
        local fixed=F.actionReadout.resolve(i,"Fixed",F.current.actionPage)
        rows[i]={slot=slot,fixed=fixed}
    end
    for i,item in ipairs(rows) do
        if F.actionReadout.resolve(i,"Game buttons",1)~=item.slot then return stale() end
    end
    B.snapshot=rows
    summary()
    for i,item in ipairs(rows) do
        local r=p.rows[i]
        r.native:SetText(item.slot and tostring(item.slot) or "—")
        r.fixed:SetText(tostring(item.fixed))
        r.diff:SetText(T(not item.slot and "Unknown" or item.slot==item.fixed and "Same" or "Different"))
        if item.slot and item.slot~=item.fixed then r.dot:Show() end
    end
    p.note:SetText("Snapshot of readable action slots against the applied fixed page. A difference can be normal in a new form. Bindings and actions stay with the game.")
end
local function build()
    p=U.panel(1136,688) B.panel=p
    F.art.heading(p,440,T("Gameplay transitions"),"poster")
    p.sample=U.button(p,475,16,150,44,T("Snapshot"),snapshot)
    p.clear=U.button(p,636,16,154,44,T("Reset counts"),function()
        state.counts,state.last={},nil summary()
    end)
    p.actions=U.button(p,801,16,172,44,T("Action review"),function() W.open(W.hub,F.actionView) end)
    p.back=U.button(p,984,16,128,44,T("Back"),function() W.back("Home") end)
    U.label(p,24,87,336,45,T("Session events"),"headline",amber)
    p.info=U.label(p,395,87,717,45,"","subhead",amber)
    p.counts={}
    for i,k in ipairs(keys) do
        local y=145+(i-1)*45
        U.rect(p,24,y,331,42,{.022,.035,.058})
        U.label(p,41,y,233,42,T(k),"copy",muted)
        p.counts[i]=U.label(p,270,y,69,42,"","subhead",nil,"RIGHT")
    end
    p.last=U.label(p,24,552,420,44,"","copy",muted)
    p.rows={}
    for i=1,12 do
        local x=383+math.floor((i-1)/6)*373
        local y=194+(i-1)%6*59
        if (i-1)%6==0 then
            U.label(p,x+12,136,85,43,T("Button"),"lead",muted)
            U.label(p,x+98,136,75,43,T("Game"),"lead",muted)
            U.label(p,x+180,136,74,43,T("Fixed"),"lead",muted)
        end
        U.rect(p,x,y,356,54,{.013,.027,.049})
        U.label(p,x+15,y,70,54,"B"..i,"copy",muted)
        local r={native=U.label(p,x+98,y,77,54,"","entry"),fixed=U.label(p,x+180,y,70,54,"","entry"),
            diff=U.label(p,x+240,y,112,54,"","label",muted,"CENTER"),dot=U.rect(p,x,y,3,54,amber,"ARTWORK")}
        p.rows[i]=r
    end
    p.note=U.label(p,25,603,1080,63,"","copy",muted)
end
owner=R.register("TransitionView",{wanted=function() return W.active==B end,start=function(o)
    R.on(o,"@transitions",summary)
    for _,event in ipairs({"@control","@settings","ACTIONBAR_PAGE_CHANGED","ACTIONBAR_SLOT_CHANGED",
        "UPDATE_VEHICLE_ACTIONBAR","UPDATE_OVERRIDE_ACTIONBAR","UPDATE_BONUS_ACTIONBAR","PLAYER_ENTERING_WORLD"}) do
        R.on(o,event,stale)
    end
end})
function B.open(hub)
    if not p then build() end
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values)))
    assert(R.start(owner)) summary() snapshot()
end
function B.release() R.stop(owner,"Dormant") clear() end
