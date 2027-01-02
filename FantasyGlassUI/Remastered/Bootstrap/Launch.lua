local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local R,C,D,S,P,H=F.runtime,F.client,F.store,F.settings,F.providers,F.recovery
local function inspectCharacter()
    if F.health.ready.inspected then return end
    F.health.startup=F.health.startup+1
    F.health.phase="Inspecting"
    D.waiting,D.reason=nil,nil
    local ok,writable=F.try("Storage","inspect",D.inspect)
    F.health.ready.inspected=true
    if not ok or not writable then
        -- Safe Mode already supplies the comfort limits. Do not leave Quiet
        -- enabled after an otherwise successful retry.
        F.writable,F.safe=false,true
        if not ok then D.reason="Storage inspection failed." end
        F.saved,F.revision=S.resolve(),0
        F.health.phase="Recovery"
        S.refresh()
        F.say(H.reason())
        return
    end
    F.health.phase="Personal limits"
    F.safe=H.sessionSafe or D.row and D.row.safe==true or false
    if not F.safe then F.try("Locales","activate",P.language) end
    F.health.phase="Game controls retained"
    S.refresh()
    -- (rc.2.1 fix) packs from 16.x still load after this core and stop with errors: name them once
    local old={}
    for _,key in ipairs(P.names) do if P.status(key)=="Version mismatch" then old[#old+1]=F.T(key) end end
    if #old>0 then F.say(F.T("These packs are from an older version and do not work with 17.0:").." "..table.concat(old,", ")..". "..F.T("Update them, or turn them off in the add-on list.")) end
    F.health.ready.core=true
    -- (17.0) A character with a 16.2 profile hears where to review it (Profiles > Legacy): nothing is applied
    -- until the player reviews it there.
    -- (17.0 in Fantasy Glass UI: the "What changed" tour) A 16.2 player who has not taken the tour hears it here, next
    -- to the setup, in place of the 16.2 step: the tour opens a moment later and its last card offers that step.
    local tour=F.tour and F.tour.due() and "    ·    "..F.T("Take the tour").."  /fgui tour"
    local legacy=not D.row and (tour or F.legacy and F.legacy.offer and F.legacy.offer()
        and "    ·    "..F.T("Bring your 16.2 settings").."  /fgui legacyreview") or ""
    if F.safe then F.say("Safe Mode. /fgui resume to return.")
    elseif not D.row and not F.current.hud then
        -- A fresh character keeps native controls. Make the opt-in path
        -- discoverable even when no options package has been loaded yet.
        F.say(F.version.."    ·    "..F.T("Companion HUD").."  "..F.T("Off")..
            "    ·    Starcut  /fgui hud on    ·    "..F.T("Guided setup").."  /fgui setup"..legacy)
    elseif not D.row then
        -- (17.0 in Fantasy Glass UI: the greeting) The HUD is on from the start, and 16.x's setup stays quiet while
        -- 17.0 is loaded: a new character still hears where the setup is.
        F.say(F.version.."    ·    "..F.T("Guided setup").."  /fgui setup"..legacy)
    end
    if F.tour and not F.safe then F.tour.login() end   -- (17.0 in Fantasy Glass UI: the "What changed" tour)
end
-- This spans only core initialisation, never time waiting for PLAYER_LOGIN.
local function startup()
    if F.health.ready.inspected then return end
    local start=C.number(debugprofilestop)
    inspectCharacter()
    local stop=start and C.number(debugprofilestop)
    if stop and start>=0 and stop>start and F.finite(stop-start) then
        F.health.loginMS=stop-start
    else F.health.loginMS=nil end
end
-- A normal login can finish before either player or realm information is
-- available. Retry only a missing identity. Invalid data stays read-only.
function H.retry()
    if F.writable or not D.waiting or H.retrying or not F.health.ready.inspected then return end
    local boundary=C.boundary
    if C.locked(boundary) then return end
    H.retrying=true
    local who=C.character()
    if who and not C.locked(boundary) then
        F.health.ready.inspected=nil
        local ok=F.try("Core","startup",startup)
        if not ok then
            F.safe,F.writable=true,false
            F.health.ready.inspected=true
            D.reason="Core startup failed."
        end
    end
    H.retrying=nil
end
local T={counts={}}
F.transitions=T
local function record(key)
    T.counts[key]=math.min(99999,(T.counts[key] or 0)+1)
    T.last=key
    R.emit("@transitions")
end
local function pauseEditors()
    F.inspect.close()
    local view=P.providers.Options
    if view then F.try("Options","pause",view.pause) end
    for _,key in ipairs({"Planner","Workbench"}) do
        local pack=P.providers[key]
        if pack and pack.dismiss then F.try(key,"cancel preview",pack.dismiss) end
    end
    if H.panel then H.panel:Hide() end
end
local function lifecycle(o)
    R.on(o,"ADDON_LOADED",function(_,name)
        if not C.hidden(name) and name==F.addon then F.health.phase="Awaiting character" end
    end)
    R.on(o,"PLAYER_LOGIN",startup)
    R.on(o,"PLAYER_ALIVE",H.retry)
    R.on(o,"UI_SCALE_CHANGED",F.ui.refit)
    R.on(o,"DISPLAY_SIZE_CHANGED",F.ui.refit)
    R.on(o,"GROUP_ROSTER_UPDATE",function()
        record("Roster")
        S.refreshGroup()
    end)
    local controls={UNIT_ENTERED_VEHICLE="Vehicle in",UNIT_EXITED_VEHICLE="Vehicle out",
        PLAYER_CONTROL_LOST="Control lost",PLAYER_CONTROL_GAINED="Control gained",UPDATE_SHAPESHIFT_FORM="Form"}
    for event in pairs(controls) do
        R.on(o,event,function(ev,token)
            if R.loading or F.safe then return end
            if ev:sub(1,5)=="UNIT_" and (C.hidden(token) or token~="player" and token~="vehicle") then return end
            R.emit("@control")
            record(controls[ev])
        end)
    end
    local function refreshRules()
        if F.saved and F.saved.ruleMode and not F.pauseRules and not F.safe then S.refresh() end
    end
    R.on(o,"PLAYER_ROLES_ASSIGNED",refreshRules)
    R.on(o,"ADDON_ACTION_BLOCKED",C.notice)
    R.on(o,"ADDON_ACTION_FORBIDDEN",C.notice)
    local function onExit()
        H.retry()
        if P.pendingLanguage and not F.safe then F.try("Locales","resume",P.language) end
        record("Combat end")
        refreshRules()
    end
    local function suspendEdits()
        if F.tour then F.tour.pause("combat") end   -- (the "What changed" tour: /fgui tour picks up the same step)
        H.pending,F.collections.pending=nil,nil
        pauseEditors()
    end
    R.on(o,"@combatUnavailable",suspendEdits)
    local function onEnter()
        suspendEdits()
        record("Combat start")
        refreshRules()
    end
    local function subscribe()
        local exit=R.ensure(o,"PLAYER_REGEN_ENABLED",onExit)
        local enter=R.ensure(o,"PLAYER_REGEN_DISABLED",onEnter)
        C.transitions=enter and exit
    end
    subscribe()
    R.on(o,"PLAYER_LEAVING_WORLD",function()
        R.loading=true
        if F.tour then F.tour.close() end
        pauseEditors()
        H.pending,F.collections.pending=nil,nil
        if F.current then R.reconcile() end
    end)
    R.on(o,"PLAYER_ENTERING_WORLD",function()
        -- A manually invalidated latch needs new evidence. A cached listener
        -- alone cannot clear it on clients without a verification API.
        if C.transitions~=false or not R.registration.PLAYER_REGEN_ENABLED
            or not R.registration.PLAYER_REGEN_DISABLED or not o.listeners.PLAYER_REGEN_ENABLED
            or not o.listeners.PLAYER_REGEN_DISABLED or R.hasInspector() then
            subscribe()
        end
        R.ensure(o,"ADDON_ACTION_BLOCKED",C.notice)
        R.ensure(o,"ADDON_ACTION_FORBIDDEN",C.notice)
        if not C.transitions then
            C.boundary=C.boundary+1
            H.pending,F.collections.pending=nil,nil
            pauseEditors()
        end
        if F.trial.last then F.trial.last.gap=true end
        local returning=R.loading
        R.loading,C.departing=nil,nil
        if C.combat and not C.nativeLocked() and C.get(UnitAffectingCombat,"player")==false then C.combat=nil end
        if P.pendingLanguage and not F.safe then F.try("Locales","resume",P.language) end
        record("World entry")
        if not F.health.ready.inspected then startup()
        elseif D.waiting then H.retry()
        elseif returning then S.refresh()
        else refreshRules() end
    end)
    R.on(o,"PLAYER_LOGOUT",function()
        F.safe=true
        P.suspend()
        H.pending=nil
        R.reconcile()
    end)
end
R.start(R.register("Core",{essential=true,start=lifecycle}))
local function commit(key,value)
    local d=S.begin()
    if not S.edit(d,key,value) then return "Invalid "..key end
    local _,msg=D.commit(d)
    return msg
end
function F.command(cmd,args)
    if cmd=="client" then return F.trial.client() end
    if D.waiting and (cmd=="" or cmd=="status" or cmd=="check" or cmd=="hud" or cmd=="setup" or cmd=="studio") then
        H.retry()
    end
    if cmd=="status" and args=="cost" then return F.profiler.command("cost") end   -- (17.0 speed) the Cost report
    if cmd=="status" or cmd=="check" or cmd=="diagnose" then return H.status() end
    if (R.loading or C.departing or C.logout) and cmd~="cancel" and cmd~="safe" then return F.T("Waiting for world entry.") end
    if not F.health.ready.inspected then return "Waiting for character login. /fgui help" end
    if cmd=="profiler" and args=="stop" then return F.profiler.finish() end
    if cmd=="profiler" and args:match("^start") then return F.profiler.begin(tonumber(args:match("^start (%d+)$")) or (args=="start" and 30)) end
    if cmd=="budget" then return R.budgetReport() end
    if cmd=="activity" then
        if args=="list" then return table.concat(R.names(),"   /   ") end
        return R.inspect(args=="" and "Core" or args)
    end
    if cmd=="install" then return F.installation.open(args) end
    if cmd=="comfort" then return H.open() end
    if cmd=="safe" then return H.mode(true) end
    if cmd=="resume" then return H.mode(false) end
    if cmd=="quiet" then return H.quiet() end
    if (cmd=="undo" or cmd=="backup" or cmd=="recover" or cmd=="restore") and C.locked() then
        H.pending=nil
        return F.T("Restricted. Try again out of combat.")
    end
    if cmd=="undo" then local _,msg=D.undo() return msg end
    if cmd=="backup" then
        if D.row and D.row.point and args~="replace" then return "A point exists. Use /fgui backup replace to replace it." end
        local _,msg=D.checkpoint()
        return msg
    end
    if cmd=="recover" then return H.requestRestore() end
    if cmd=="restore" and args=="confirm" then return H.restore() end
    if cmd=="cancel" then
        if F.setup then F.setup.session=nil end
        F.collections.pending=nil
        H.pending=nil
        for _,key in ipairs({"Planner","Workbench"}) do
            local pack=P.providers[key]
            if pack and pack.dismiss then pack.dismiss() end
        end
        P.close()
        return "Pending review cancelled."
    end
    if F.safe then return H.reason() end
    local tab=({bars="Bars",bindings="Bindings",warnings="Warnings",position="Position",rules="Rules"})[cmd]
    if tab and args=="" then return P.open("Controls",nil,tab) end
    if cmd=="bars" then return F.rules.manage("barSets",args) end
    if cmd=="trial" then return F.trial.command(args) end
    if cmd=="scenes" then return F.framePresets.scenes(args) end
    if cmd=="recap" then return F.recap.command(args) end
    if cmd=="units" or cmd=="groups" then return F.framePresets.command(cmd,args) end
    if cmd=="import" and (args:match("^FG17U[1234];") or args:match("^FG17G[123456];")) then return F.framePresets.review(args) end
    if cmd=="signals" then return F.signals.report(args) end
    if cmd=="overview" then return P.open("Overview") end
    local travel=({places="Places",journal="Guide",shareview="Share"})[cmd]
    if travel then return P.open("Journey",nil,travel) end
    if cmd=="atlas" then return P.open("Atlas") end
    if cmd=="bearing" then return F.field.direction(F.journal.get()) end
    if cmd=="slot" then return F.inspect.action(args) end
    if cmd=="equipped" then return F.inspect.equipment(args) end
    if cmd=="copy" then return F.inspect.copy(args) end
    if cmd=="hud" then
        if args=="" then return H.status() end
        if args~="on" and args~="off" then return "/fgui hud on   ·   /fgui hud off" end
        if C.locked() then return F.T("Restricted. Try again out of combat.") end
        local enabled=args=="on"
        -- A retry must preserve the previous undo point and pending drafts.
        if F.writable and F.saved.hud==enabled then return H.status() end
        local msg=commit("hud",enabled)
        if enabled and F.current.hud and F.units.warning then return H.status() end
        return msg
    end
    if cmd=="textsize" then return commit("font",tonumber(args)) end
    if cmd=="track" then return commit("item",args=="off" and 0 or tonumber(args)) end
    if cmd=="bags" and S.valid("item",tonumber(args)) then return F.field.holdings(tonumber(args)) end
    if cmd=="guide" or cmd=="pin" or cmd=="remember" or cmd=="forget" or cmd=="holdings" then
        return F.journal.change(cmd,args)
    end
    if cmd=="where" then
        local here,why=F.field.here()
        return here or why
    end
    if cmd=="perf" then
        local r=F.runtime
        return string.format("%d deliveries · %d jobs · %d combined · %d pending",r.events,r.executed,r.replaced,r.pending)
    end
    if cmd=="packs" then
        local entries={}
        for _,key in ipairs(P.names) do entries[#entries+1]=F.T(key).." · "..F.T(P.status(key)) end
        return table.concat(entries,"   /   ")
    end
    if cmd=="gold" and args=="" then
        local copper=C.number(GetMoney)
        return copper and string.format("%.2f gold",copper/10000) or "Balance unavailable."
    end
    local pack=({plan="Planner",gold="Gold",analytics="Analytics",workbench="Workbench"})[cmd]
    if pack then return P.run(pack,args) end
    -- (17.0 in Fantasy Glass UI: share your setup) /fgui share: Design exchange with the whole profile's code ready to copy;
    -- /fgui share design: the short appearance code, as before. A pasted code: its preview, then Review.
    if cmd=="share" and args=="design" then return S.export().."   (appearance and placement only)" end
    if cmd=="share" then return P.open("Exchange",nil,"profile") end
    if cmd=="import" and args:match("^FG17P%d;") then return P.open("Exchange",nil,args) end
    if cmd=="roles" then return P.open("ProfileDesk",nil,"Roles") end   -- (17.0 in Fantasy Glass UI: role profiles)
    if cmd=="preset" then return F.preset(args) end
    if cmd=="library" then return F.library.manage(args) end
    if cmd=="tools" or cmd=="performance" then return P.open("Tools",nil,cmd) end
    if cmd=="wizard" or cmd=="inspector" then return P.open("Access",nil,cmd=="inspector" and "Inspect" or "Setup") end
    if cmd=="access" then
        local d=S.begin()
        if not F.library.applyComfort(d,tonumber(args)) then return "Choose an access preset 1–10." end
        return P.open("Review",d)
    end
    if cmd=="rehearse" then return P.open("Rehearse") end
    if cmd=="collection" then return F.collections.command(args) end
    if cmd=="layouts" then
        if args=="" then return P.open("Arrange") end
        return F.layout.library(args)
    end
    if cmd=="migrate" or cmd=="import" and (args:sub(1,6)=="SUIL1!" or args:sub(1,5)=="SUI1!") then
        return P.open("Migration",nil,args)
    end
    if cmd=="formation" then return P.open("Formation",nil,args) end
    if cmd=="timeline" then return P.open("Timeline",nil,args) end
    if cmd=="compare" then return P.open("Comparison",nil,args) end
    if cmd=="recovery" then return P.open("Recovery",nil,args) end
    if cmd=="actions" then return P.open("ActionReview",nil,args) end
    if cmd=="market" then return P.open("Market",nil,args) end
    if cmd=="components" and args~="" then return F.rules.manage("componentSets",args) end
    if cmd=="components" then return P.open("Components",nil,args) end
    if cmd=="sections" then return P.open("Sections",nil,args) end
    if cmd=="trends" then return P.open("Trends",nil,args) end
    if cmd=="auras" and args~="" and args~="sample" and args~="live" and args~="target" then
        return F.rules.manage("auraSets",args)
    end
    if cmd=="auras" then return P.open("Auras",nil,args) end
    if cmd=="roster" then return P.open("Health",nil,args) end
    if cmd=="gear" then return P.open("Gear",nil,args) end
    if cmd=="signatures" then return P.open("Signatures",nil,args) end
    if cmd=="checks" then return P.open("Checks",nil,args) end
    if cmd=="cooldowns" then return P.open("Cooldowns",nil,args) end
    if cmd=="compass" then return P.open("Compass",nil,args) end
    if cmd=="notices" then return P.open("Notices",nil,args) end
    if cmd=="stock" then return P.open("Stock",nil,args) end
    if cmd=="budgetbook" then return P.open("BudgetBook",nil,args) end
    if cmd=="casts" then return P.open("Casts",nil,args) end
    if cmd=="transfer" then return P.open("Transfer",nil,args) end
    if cmd=="profiler" then return P.open("Profiler",nil,args) end
    if cmd=="itinerary" then return P.open("Itinerary",nil,args) end
    if cmd=="allocation" then return P.open("Allocation",nil,args) end
    if cmd=="compatibility" then return P.open("Compatibility",nil,args) end
    if cmd=="resources" then return P.open("Resources",nil,args) end
    if cmd=="objectives" then return P.open("Objectives",nil,args) end
    if cmd=="recipes" then return P.open("Recipes",nil,args) end
    if cmd=="basket" then return P.open("Basket",nil,args) end
    if cmd=="restoreview" then return P.open("RestoreView",nil,args) end
    if cmd=="benchmarks" then return P.open("Benchmarks",nil,args) end
    if cmd=="vitality" then return P.open("VitalityStudio",nil,args) end
    if cmd=="watch" then return P.open("Watch",nil,args) end
    if cmd=="course" then return P.open("Course",nil,args) end
    if cmd=="alternatives" then return P.open("Alternatives",nil,args) end
    if cmd=="profiles16" then return P.open("LegacyProfiles",nil,args) end
    if cmd=="stability" then return P.open("Stability",nil,args) end
    if cmd=="alerts" then return P.open("Alerts",nil,args) end
    if cmd=="castwatch" then return P.open("CastWatch",nil,args) end
    if cmd=="fit" then return P.open("Fit",nil,args) end
    if cmd=="stacks" then return P.open("Stacks",nil,args) end
    if cmd=="quotes" then return P.open("Quotes",nil,args) end
    if cmd=="pairreview" then return P.open("PairReview",nil,args) end
    if cmd=="bands" then return P.open("Bands",nil,args) end
    if cmd=="castart" then return P.open("CastArt",nil,args) end
    if cmd=="questmap" then return P.open("QuestMap",nil,args) end
    if cmd=="kits" then return P.open("Kits",nil,args) end
    if cmd=="offers" then return P.open("Offers",nil,args) end
    if cmd=="preflight" then return P.open("Preflight",nil,args) end
    if cmd=="bezels" then return P.open("Bezels",nil,args) end
    if cmd=="aurawatch" then return P.open("AuraWatch",nil,args) end
    if cmd=="batches" then return P.open("Batches",nil,args) end
    if cmd=="goals" then return P.open("Goals",nil,args) end
    if cmd=="layers" then return P.open("Layers",nil,args) end
    if cmd=="reading" then return P.open("Reading",nil,args) end
    if cmd=="duty" then return P.open("Duty",nil,args) end
    if cmd=="thresholds" then return P.open("Thresholds",nil,args) end
    if cmd=="styles" then return P.open("Styles",nil,args) end
    if cmd=="errands" then return P.open("Errands",nil,args) end
    if cmd=="runs" then return P.open("Runs",nil,args) end
    if cmd=="handoff" then return P.open("Handoff",nil,args) end
    if cmd=="triage" then return P.open("Triage",nil,args) end
    if cmd=="pulse" then return P.open("Pulse",nil,args) end
    if cmd=="vault" then return P.open("Vault",nil,args) end
    if cmd=="bundles" then return P.open("Bundles",nil,args) end
    if cmd=="floors" then return P.open("Floors",nil,args) end
    if cmd=="swatches" then return P.open("Swatches",nil,args) end
    if cmd=="reorder" then return P.open("Reorder",nil,args) end
    if cmd=="pantry" then return P.open("Pantry",nil,args) end
    if cmd=="pressure" then return P.open("Pressure",nil,args) end
    if cmd=="retest" then return P.open("Retest",nil,args) end
    if cmd=="profiles" then return P.open("ProfileDesk",nil,"Overview") end
    if cmd=="copyfrom" then return P.open("ProfileDesk",nil,"Characters") end
    if cmd=="versions" then return P.open("ProfileDesk",nil,"History") end
    if cmd=="legacyreview" then return P.open("ProfileDesk",nil,"Legacy") end
    if cmd=="transitions" then return P.open("Transitions",nil,args) end
    if cmd=="legs" then return P.open("Legs",nil,args) end
    if cmd=="funding" then return P.open("Funding",nil,args) end
    if cmd=="ink" then return P.open("Ink",nil,args) end
    if cmd=="showcase" then return P.open("Showcase",nil,args) end
    if cmd=="report" then return P.open("ClientReport",nil,args) end
    if cmd=="runtime" then return P.open("RuntimeReport",nil,args) end
    if cmd=="exchange" then return P.open("Exchange",nil,args) end
    if cmd=="setup" then return P.open("Setup") end
    -- (17.0 in Fantasy Glass UI: test mode) /fgui preview frames: every 17.0 frame drawn with samples (the studio's
    -- TestMode.lua); again, it ends. Out of combat only. (The 16.x /fgui test and /fgui preview stay the 16.x preview.)
    if cmd=="preview" then
        if args~="frames" then return "/fgui preview frames" end
        if F.testMode and F.testMode.active then return F.testMode.stop() end
        if C.locked() then return F.T("Test mode waits until the fight ends.") end
        local view,why=P.require("Options")
        if not view or not F.testMode then return why or F.T("Editor failed. Use /fgui comfort.") end
        return F.testMode.start()
    end
    if cmd=="tour" then return F.tour.command(args) end   -- (17.0 in Fantasy Glass UI: the "What changed" tour)
    if cmd=="stars" then return P.open("Stars") end
    if cmd=="gallery" then return P.open("Gallery") end
    if cmd=="design" then return P.open("Design") end
    if cmd=="ledger" then return P.open("Ledger",nil,args=="gold" and "Gold" or "Analytics") end
    if cmd=="projects" or cmd=="board" then
        local pack,why=P.require("Workbench")
        if not pack then return why end
        return P.open("Board")
    end
    if cmd=="calibrate" then return F.performance.calibrate(args) end
    if cmd=="windows" then
        if args=="" then return "Window companion · "..F.current.companions.." · "..(F.windows.kind or F.windows.reason or "Off") end
        return F.command("set","companions "..args:sub(1,1):upper()..args:sub(2):lower())
    end
    if cmd=="supplies" then return P.open("Supplies",nil,args) end
    if cmd=="bank" then return P.open("Book",nil,"Bank") end
    if cmd=="book" or cmd=="quests" or cmd=="equipment" then
        return P.open("Book",nil,cmd=="quests" and "Quests" or cmd=="equipment" and "Equipment" or "Bags")
    end
    if cmd=="rules" and (args=="pause" or args=="resume") then
        F.pauseRules=args=="pause"
        S.refresh()
        return F.pauseRules and "Group rules paused for this session." or "Group rules resumed."
    end
    if cmd=="rules" then return F.rules.manage("ruleSets",args) end
    if cmd=="experience" then cmd,args="set","experience "..args end
    if cmd=="import" or cmd=="legacy" then
        local draft,why
        if cmd=="legacy" then draft,why=D.from("legacy") else draft,why=S.import(args) end
        if not draft then return why end
        return P.open("Review",draft)
    end
    if cmd=="set" then
        local key,value=args:match("^(%w+)%s+(.+)$")
        local def=key and S.fields[key]
        if not def then return "Use /fgui search followed by a setting." end
        if type(def.default)=="number" then value=tonumber(value)
        elseif type(def.default)=="boolean" then
            value=value:lower()
            if value~="on" and value~="off" then return "Use on or off." end
            value=value=="on"
        end
        local d=S.begin()
        if not S.edit(d,key,value) then return "Unsupported value." end
        return P.open("Review",d)
    end
    local page=({[""]="Home",review="Review",studio="Studio",layout="Layout",move="Layout",settings="Studio",search="Search",field="Field"})[cmd]
    if page then
        if H.panel then H.panel:Hide() end
        return P.open(page,nil,cmd=="search" and args or cmd=="move" and "@move" or nil)
    end
    return "Unknown command. Use /fgui help or /fgui search."
end
