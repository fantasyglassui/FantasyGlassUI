local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C,P=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client,F.providers
local muted={.72,.84,.94}
local amber={1,.82,.5}
local B={}
F.compatibility=B
local p,draw
-- No probes into unit, bag or quest contents. Registration is the last result
-- from normal startup or feature use, not a synthetic event subscription.
local checks={
    {"Cast bars","UnitCastingInfo","UNIT_SPELLCAST_START","/fgui casts live"},
    {"Channels","UnitChannelInfo","UNIT_SPELLCAST_CHANNEL_START","/fgui casts live"},
    {"Latency marker","GetNetStats",nil,"/fgui casts"},
    {"Cooldown text","C_ActionBar.GetActionCooldown","ACTIONBAR_UPDATE_COOLDOWN","/fgui cooldowns live","GetActionCooldown"},
    {"Charges","C_ActionBar.GetActionCharges","SPELL_UPDATE_CHARGES","/fgui actions","GetActionCharges"},
    {"Auras","C_UnitAuras.GetAuraDataByIndex","UNIT_AURA","/fgui auras live"},
    {"Compass","C_Map.GetPlayerMapPosition","ZONE_CHANGED_NEW_AREA","/fgui compass",nil,"C_Map.GetBestMapForUnit"},
    {"Quests","C_QuestLog.GetInfo","QUEST_LOG_UPDATE","/fgui quests",nil,"C_QuestLog.GetNumQuestLogEntries"},
    {"Stock finder","C_Container.GetContainerItemInfo","BAG_UPDATE","/fgui stock","GetContainerItemInfo"},
    {"Supplies","C_Item.GetItemCount","BAG_UPDATE_DELAYED","/fgui supplies","GetItemCount"},
    {"Balance","GetMoney","PLAYER_MONEY","/fgui budgetbook"},
    {"Performance profiler","debugprofilestop",nil,"/fgui profiler"},
    {"Combat start","InCombatLockdown","PLAYER_REGEN_DISABLED","/fgui checks"},
    {"Combat end","InCombatLockdown","PLAYER_REGEN_ENABLED","/fgui checks"},
    {"Add-on loader","C_AddOns.LoadAddOn","ADDON_LOADED","/fgui install","LoadAddOn"},
    {"Package metadata","C_AddOns.GetAddOnMetadata",nil,"/fgui install","GetAddOnMetadata"},
    {"Action blocked","issecretvalue","ADDON_ACTION_BLOCKED","/fgui compatibility"},
    {"Action forbidden","issecretvalue","ADDON_ACTION_FORBIDDEN","/fgui compatibility"}
}
local function available(path)
    if not path then return false end
    local ns,key=path:match("^([^.]+)%.(.+)$")
    local root=ns and C.get(function() return _G[ns] end) or nil
    if ns and type(root)~="table" then return false end
    local fn=C.get(function()
        if ns then return root[key] end
        return _G[path]
    end)
    return type(fn)=="function"
end
local function refresh()
    B.rows={}
    local present,issues=0,0
    for i,c in ipairs(checks) do
        local api=available(c[2]) and (not c[6] or available(c[6])) and "Present" or available(c[5]) and "Fallback" or "Unavailable"
        local event=not c[3] and "–" or R.registration[c[3]]==true and "Accepted" or R.registration[c[3]]==false and "Rejected" or "Not tried"
        local issue=event=="Rejected" or api=="Unavailable"
        if c[3]=="ADDON_ACTION_BLOCKED" and C.denied.blocked>0 or c[3]=="ADDON_ACTION_FORBIDDEN" and C.denied.forbidden>0 then issue=true end
        if api~="Unavailable" then present=present+1 end
        if issue then issues=issues+1 end
        if not B.filter or issue then B.rows[#B.rows+1]={spec=c,api=api,event=event,issue=issue} end
    end
    B.page=1
    p.build:SetText(F.trial.client())
    p.summary:SetText(present.." / "..#checks.."  "..T("Available").."    ·    "..T("Issues").."  "..issues)
    local blocked,forbidden=C.denied.blocked,C.denied.forbidden
    p.notice:SetText(T("Action blocked").."   "..blocked.."      /      "..T("Action forbidden").."   "..forbidden)
    p.notice:SetTextColor(unpack(blocked+forbidden>0 and amber or p.panelStyle.light))
    draw()
end
draw=function()
    local pages=math.max(1,math.ceil(#B.rows/6))
    p.filter:highlight(B.filter)
    p.page:SetText(B.page.." / "..pages)
    if pages>1 then p.next:Show() else p.next:Hide() end
    for i,b in ipairs(p.rows) do
        local r=B.rows[(B.page-1)*6+i]
        if r then
            local c=r.spec
            b.title:SetText(T(c[1]))
            b.title:SetTextColor(unpack(r.issue and amber or p.panelStyle.light))
            b.api:SetText(T(r.api))
            b.status:SetText(T(r.event))
            b.command:SetText(c[4])
            b.info:SetText(c[2]..(c[6] and " + "..c[6] or c[5] and "  /  "..c[5] or "")..(c[3] and "    ·    "..c[3] or ""))
            b.api:SetTextColor(unpack(r.api=="Unavailable" and amber or muted))
            b.status:SetTextColor(unpack(r.event=="Rejected" and amber or muted))
            b:Show()
        else b:Hide() end
    end
    p.none:SetText(#B.rows==0 and T("No problems found in these checks.") or "")
end
local function build()
    p=U.panel(1120,674) B.panel=p
    F.art.heading(p,443,T("Client compatibility"),"poster")
    p.filter=U.button(p,460,16,167,44,T("Issues only"),function() B.filter=not B.filter refresh() end)
    p.refresh=U.button(p,638,16,138,44,T("Refresh"),refresh)
    p.profiler=U.button(p,787,16,138,44,T("Profiler"),function() W.open(W.hub,F.profileView) end)
    p.checks=U.button(p,936,16,160,44,T("Client checks"),function() W.open(W.hub,F.clientChecks) end)
    p.build=U.label(p,24,84,512,41,"","entry")
    p.summary=U.label(p,549,84,547,41,"","entry",muted,"RIGHT")
    for _,h in ipairs({{"Feature",40,330},{"Function",412,181},{"Event",608,184},{"Command",815,276}}) do
        U.label(p,h[2],133,h[3],34,T(h[1]),"lead",muted)
    end
    p.rows={}
    p.none=U.label(p,24,212,1072,82,"","subhead",muted,"CENTER")
    p.bands={}
    for i=1,6 do
        local b=U.box(p,24,175+(i-1)*65,1072,59)
        p.bands[i]=U.rect(b,0,0,1072,59,{.019,.042,.069})
        b.title=U.label(b,16,0,354,33,"","entry")
        b.api=U.label(b,388,0,184,33,"","copy")
        b.status=U.label(b,584,0,194,33,"","copy")
        b.command=U.label(b,791,0,274,59,"","copy",muted)
        b.info=U.label(b,16,32,758,26,"","small",muted)
        p.rows[i]=b
    end
    p.modules=U.button(p,24,596,213,46,T("Module health"),function() W.open(W.hub,F.stability) end)
    p.notice=U.label(p,250,578,535,40,"","copy",muted,"CENTER")
    U.label(p,250,618,535,36,T("Session totals for Fantasy Glass UI only."),"label",muted,"CENTER")
    p.page=U.label(p,790,596,120,46,"","copy",nil,"CENTER")
    p.next=U.button(p,924,596,172,46,T("Next"),function() B.page=B.page%math.max(1,math.ceil(#B.rows/6))+1 draw() end)
end
function B.open(hub)
    if not p then build() end
    B.filter=false
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values)))
    local s=p.panelStyle
    for i,t in ipairs(p.bands) do U.paint(t,F.finishUI.mix(s.bg,s.button,i%2==0 and .46 or .25)) end
    refresh()
end
function B.release() B.rows=nil end
