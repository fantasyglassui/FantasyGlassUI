local F=_G.FantasyGlassUI17
if not F then return end
local W,U,T,S,R,C=F.workspace,F.ui,F.T,F.settings,F.runtime,F.client
local B={}
F.clientChecks=B
local p,draw
local muted={.73,.84,.94}
-- Manual observations are private to this UI session. Only short, known codes
-- and numeric build identifiers go into the copy field.
local trials={
    {"AU","Aura timing","/fgui auras live","Compare a timed effect against the native icon and change target. Confirm the old target's effects disappear."},
    {"HP","Roster health","/fgui roster live","Compare a low-health member, a disconnected member and a member with absorbs. Verify missing readings stay separate."},
    {"RA","Raid formation","/fgui formation live","Move a player between subgroups. Refresh and compare names and subgroup order with the native roster."},
    {"GE","Gear review","/fgui gear","Check a ring against both equipped slots. Swap a bag item, then check the previous result clears."},
    {"BK","Personal bank","/fgui gear bank","Open the personal bank and compare an item. Close it during another scan. Confirm the bank candidate clears."},
    {"AC","Action review","/fgui actions","Compare a mapped key, range and charges. Switch action pages. Confirm the snapshot expires and native keys still work."},
    {"FX","Signature trim","/fgui signatures","Check all nine designs. Test a plain or high-contrast profile and verify the decorative trim disappears."},
    {"KB","Keyboard focus","/fgui studio","Navigate with the configured focus bindings at your preferred scale. Inspect selected, hovered and focused buttons."},
    {"MI","Migration","/fgui migrate","Use a separate test profile. Select one adaptation and inspect Review. Cancel, reopen and verify the applied settings are unchanged."},
    {"PR","Recovery points","/fgui recovery","Check inherited points on a test copy. Stage one category and inspect the proposed settings. Verify the original point remains available."},
    {"CB","Combat transition","/fgui auras","Enter combat with a sample open. Check the editor closes and native interactions remain available. Reopen after combat."},
    {"PF","Frame performance","/fgui performance","Observe queue waits during a group change and after leaving. Compare with the same scene at a lower rendering level."},
    {"CD","Cooldown studio","/fgui cooldowns live","Compare a timed action and one with available charges. Change pages. Check the previous timer clears and the native action still works."},
    {"CP","Compass","/fgui compass","Choose a same-map place. Compare the heading, change map and refresh. Verify no wrong-map direction appears. Check the minimap guide in combat."},
    {"QM","Mark here","/fgui quests","Select a quest and choose Mark here. Compare the captured position with your own. Save, reopen Places and check the quest log stays unchanged."},
    {"GN","Group notices","/fgui notices","Enable group cues and pause. Resume after a group message. Check only counts appear. Clear them and verify no message content appears."},
    {"ST","Stock finder","/fgui stock","Compare a split stack with bag and personal bank quantities. Close the bank and check the combined result disappears."},
    {"PB","Project budget","/fgui budgetbook","Check one shortage with two known prices. Add a shortage with no quote and verify that an incomplete budget hides the projected balance."},
    {"CS","Cast studio","/fgui casts live","Check one normal cast and one channel. Compare timing and interrupt text with the native display. Confirm no marker appears on other units."},
    {"RP","Route progress","/fgui itinerary","Complete two stops on a test route. Reload and verify progress. Undo a stop and check route order and the personal pin."},
    {"MA","Material allocation","/fgui allocation","Use two projects sharing a stack. Move the second one up. Compare allocated totals and review the unchanged project order after reopening."},
    {"QP","Performance profiler","/fgui profiler","Record two similar scenes at the same target. Check the timer, owner rows and changes after clearing. Compare results with client observations."},
    {"FR","Field review","/fgui transfer","Inspect a trusted test export. Select only one supported setting, inspect Review and cancel. Check all saved preferences are unchanged."},
    {"AP","Client compatibility","/fgui compatibility","Review API availability and event registration before and after opening a relevant view. Verify the corresponding feature on this build."},
    {"RS","Resource studio","/fgui resources","Compare class points at zero and full, then change specialisation. Verify the old values clear and the plain style retains the count."},
    {"QO","Quest objectives","/fgui objectives","Save a favorite, change an objective and refresh. Mark your position with consent, then check the optional route preview and cancel."},
    {"RC","Recipe steps","/fgui recipes","Select a multi-step recipe, compare held components with From scratch and verify the saved project stays unchanged."},
    {"MB","Merchant basket","/fgui basket","Compare bundles, currency and stock against the open merchant. Change tabs and close the window. Check that totals disappear."},
    {"RF","Restore fields","/fgui restoreview","Choose a recovery point, select one field and inspect the proposed changes. Cancel and verify that saved preferences are unchanged."},
    {"BM","Benchmarks","/fgui benchmarks","Compare two finished recordings. Check interval percentages, owner measurements, unknown values and clearing from the profiler."},
    {"VS","Vitality studio","/fgui vitality","Test low and restored health with a mirrored fill. Check the edge, forecast, absorbs and plain rendering on the player and target."},
    {"QW","Quest watch","/fgui watch","Choose two favorites. Change progress, complete one and cross a zone. Check that missing and restricted readings clear."},
    {"RG","Route guide","/fgui course","Compare map direction and the active stop. Change maps, approach a stop and mark it visited. Verify manual Undo and the existing pin."},
    {"RV","Recipe comparison","/fgui alternatives","Use two recipes with the same output and different yields. Compare against one target. Move a stack and verify outdated totals clear."},
    {"LP","Legacy profiles","/fgui profiles16","Inspect a named test profile, review one change and cancel. Verify that links and both sets of saved preferences stay unchanged."},
    {"MH","Module health","/fgui stability","Inspect the active list and issue filter. Verify a known test fault with recoverable cleanup and compare module state before and after retry."},
    {"GA","Group alerts","/fgui alerts live","Compare group status with a ready check and low health. Check text with decorative art disabled and verify that changing the roster clears the snapshot."},
    {"CW","Cast watch","/fgui castwatch","Try a spell ID and a channel. Verify the star and warning order. Change target before adding a cast and confirm stale details disappear."},
    {"LF","Layout fit","/fgui fit","Reserve space above and below. Compare a preview to the HUD at the same UI scale. Check a crowded raid with flexible docking on and off."},
    {"SR","Stack review","/fgui stacks","Compare repeated item IDs with distinct links. Move one item, then close the bank during a combined scan. Confirm old results clear."},
    {"QH","Quote history","/fgui quotes","Compare entries against two test prices. Check missing project materials and verify stale prices cannot produce a cost."},
    {"PL","Pair review","/fgui pairreview","Compare a trusted SUIL1! layout with the applied pair. Verify centre offsets at the current scale, cancel and check the original saved layout."},
    {"BH","Subgroup health","/fgui bands live","Compare two subgroups with the game roster. Verify the lowest and mean readings after a disconnect and a group change."},
    {"CA","Cast artwork","/fgui castart","Compare design tracks, reduced quality and high contrast. Check thin linked bars and the last progress marker on a real channel."},
    {"JM","Quest maps","/fgui questmap","Save quest bookmarks on two map levels. Compare both diagrams, confirm one pin and check that the other floor has no player cross."},
    {"KS","Gear snapshots","/fgui kits","Save a named snapshot on a test character. Change equipment, reload, inspect the differences and verify isolation on another character."},
    {"OC","Bundle comparison","/fgui offers","Compare two unlimited copper offers for one link by hand. Confirm limited and extra-cost rows stay separate and closing the vendor clears results."},
    {"SV","Session review","/fgui preflight","Review the client build and settings origin. Open an unfinished check. Verify recorded results and review the local report for private information."},
    {"BZ","Portrait gallery","/fgui bezels","Try Family frames with each shape on both sides. Check the opening, class seal and live portrait. Try Plain view and reload."},
    {"AW","Aura priorities","/fgui aurawatch","Add observed IDs, reorder them and try First and Only with a pin. Change target and let a timed effect expire. Inspect the actual strip."},
    {"BC","Batch costs","/fgui batches","Compare target, capacity and manual prices. Change bags or a quote. Verify that earlier estimates clear and no purchase or craft occurs."},
    {"HG","Session goals","/fgui goals","Record gains, losses and a zero duration. Check weighted rates, change the goal and verify that Cancel leaves it untouched."},
    {"LY","Collection layers","/fgui layers","Create or select a collection. Keep one personal field, confirm, reload and check a second character. Detach and verify the current look."},
    {"RD","Reading comparison","/fgui reading","Inspect long text in your locale at several sizes. Compare game and selected fonts. Check reported truncation, then cancel and reopen."},
    {"DU","Role overview","/fgui duty live","Inspect party and raid roles. Refresh after a change and compare unknown, dead and offline members. Check emblem fallback on small frames."},
    {"TH","Resource thresholds","/fgui thresholds","Try a target below, equal to and above the available maximum. Change fill direction, class or form. Verify that missing points clear the strip."},
    {"FS","Frame presets","/fgui styles","Save a unit draft under a new name. Inspect an older code. Keep one difference and apply another. Verify the saved copy and personal IDs remain intact."},
    {"ER","Shopping route","/fgui errands","Assign a shortage to a stop. Move a stack before confirmation. Refresh, review and confirm a fresh list. Check the guide against the unchanged route."},
    {"SG","Session groups","/fgui runs","Record intervals with a gap. Compare zero and five minutes. Check net per covered hour and verify that missing balance data adds no copper."},
    {"UR","Upgrade review","/fgui handoff","Compare an older appearance with the draft. Stage one difference. Cancel and reopen. Check specialist sources before and after a save and reload."},
    {"RH","Raid health","/fgui triage live","Inspect a raid, including dead, offline and unknown members. Change groups. Apply the optional edge. Compare health at and below both boundaries."},
    {"PH","Resource history","/fgui pulse","Opt in before combat. Gain and spend points. Change form, inspect gaps after combat, clear the history and disable recording."},
    {"AB","Account bank","/fgui vault","Open the bank. Check account tab amounts and variants against the client. Move a stack or close the bank. Confirm the snapshot clears."},
    {"LB","Limited bundles","/fgui bundles","Enter an item ID and quantity. Compare limited and unlimited offers. Change stock or close the merchant. Verify costs clear and no purchase occurs."},
    {"MF","Map floors","/fgui floors","Check two floors and return to the first. Compare identical coordinates. Verify bearings only on the same map and confirm a replacement pin."},
    {"DC","Design comparison","/fgui swatches","Try a long label across all nine designs. Cycle quality, font and contrast. Check clipping, cancel, reopen and review one design."},
    {"FP","Heal display","/fgui vitality","Compare projected health and remaining deficit with the native values, a shield and incoming heals. Verify low health stays tied to current health."},
    {"GC","Group captions","/fgui notices","Enable group cues and warnings. Check caption expiry, bursts, pause and resume. Confirm no sender or message content appears."},
    {"RO","Route order","/fgui reorder","Visit a stop, then reorder two remaining stops in one map visit. Verify the visited prefix, cursor, pin and guide before and after reload."},
    {"MS","Material sources","/fgui pantry","Compare a project with two account tabs. Include a stack, change it in the bank and verify the estimate clears. Confirm no transfer occurs."},
    {"QD","Queue pressure","/fgui pressure","Record a busy scene in Profiler. Compare delays and peak depth with an idle interval. Check unknown timings separately."},
    {"RT","Trial comparison","/fgui retest","Compare an earlier local report with the current marks. Open a changed check. Verify the old report cannot overwrite this session or survive closing."},
    {"PS","Profiles","/fgui profiles","Check settings source, collection, saved revision and recovery counts on two characters. Verify unopened packs remain unloaded."},
    {"CC","Copy settings","/fgui copyfrom","Copy selected differences from a linked character. Preserve local exceptions, pending edits and the original source after reload."},
    {"VH","Revision history","/fgui versions","Enable history, change six settings in separate saves and reload. Verify five entries, pause and restore a single field."},
    {"LC","Legacy review","/fgui legacyreview","Inspect a linked and a named 16.2.1 profile. Review approximate fields and compare the earlier saved variables before and after."},
    {"CU","Checkpoint recovery","/fgui recover","Restore an earlier checkpoint with missing fields. Confirm later settings stay unchanged, then test Undo on a disposable profile."},
    {"BR","Backup rehearsal","/fgui preflight","Exit the game. Snapshot a test Account folder, verify its archive and extract to a new folder. Trial the restored copy in isolation."},
    {"VT","Vehicle transitions","/fgui transitions","Compare action pages before and after a vehicle, a form change and lost control. Check cast bars and resource strips for stale values. Leave native buttons untouched."},
    {"WG","World changes","/fgui transitions","Cross a loading screen with unsaved settings and a pending copy. Verify the copy closes, the Hub draft survives and the HUD returns with fresh values."},
    {"RR","Roster changes","/fgui duty","Exercise role changes, party vehicles, 40-member roster churn and combat entry. Check that retired names and health readings disappear."},
    {"LV","Route visits","/fgui legs","Return to one map after visiting another. Confirm only the current stop, append a stop and verify progress before and after reload."},
    {"BF","Bank refresh","/fgui pantry","Change a selected bank stack or close the bank mid-scan. Confirm the estimate clears and no items move. Repeat with a closed merchant."},
    {"FG","Project funding","/fgui funding","Compare active and all projects, change the reserve, then test missing quotes, insufficient intervals, bag changes and a balance update. Verify no purchases occur."},
    {"XS","Design preview","/fgui showcase","Cycle through all nine designs. Stage one and cancel the Hub draft, then reopen to check the saved design."},
    {"SF","Starcut frames","/fgui showcase","Compare crystal facets, forged trim and orbital details at five quality levels. Check sharp edges and clear text at small and wide sizes."},
    {"HT","Focus reading","/fgui showcase","Use mouse and keyboard to inspect button captions. Verify long labels, keyboard focus, help text and the exit path without a mouse."},
    {"TC","Contrast review","/fgui ink","Review every palette. Compare the selected text, accent and secondary text against the visible surface. Repeat in high contrast."},
    {"LT","Localised text","/fgui ink","Check translated labels and the selected typeface in the active locale. Try long text and verify the game font fallback on unsupported faces."},
    {"SM","Still and plain","/fgui showcase","Try reduced motion, plain surfaces and high contrast. Verify decorations disappear where requested and do not return after switching designs."},
    {"LG","Login cost","/fgui runtime","Log in on an isolated copy. Check the startup time and active modules after a fresh start and after an upgrade. Record unavailable clocks."},
    {"ID","Idle work","/fgui runtime","Take a baseline, close the Hub and wait in a quiet area. Reopen and refresh. Compare jobs and deliveries with optional monitors off and on."},
    {"EV","Event bursts","/fgui runtime","Compare a busy raid with quiet play. Repeat roster changes, join and leave a party, change roles and check for stale unit readings."},
    {"JW","Job delays","/fgui pressure","Record a profile during combat and check queue depth, deferrals and waits. Repeat with the other work budget and let the queue drain."},
    {"MR","Repeated visits","/fgui runtime","Alternate the design and contrast previews. Repeat the same sequence after warm-up. Compare retained objects, event subscriptions and client memory if available."},
    {"IR","Interrupted work","/fgui runtime","Close the bank while a scan is pending. Enter combat, change zones and try Safe Mode. Check obsolete readings clear and no jobs return after cancellation."},
    {"IN","Installation review","/fgui install","Start with a clean Core installation. Check build numbers and add one matching pack at a time. Only selected packs should load."},
    {"MX","Mixed versions","/fgui install report","Try a mismatched or disabled pack on a test copy. Verify that the report identifies the problem and leaves its data untouched."},
    {"ON","First setup","/fgui setup","Choose a design and layout. Pause setup, reopen it, review and cancel. Repeat and apply. Compare the result after a reload."},
    {"EX","Design exchange","/fgui exchange","Preview a shared design. Stage only the desired categories. Check unrelated settings, cancel, then repeat and save."},
    {"UP","Upgrade continuity","/fgui handoff","Upgrade a copy of two characters from an earlier version. Compare preferences, revision history, routes, prices, intervals and projects before and after a reload."},
    {"RB","Rollback rehearsal","/fgui install","With the test client closed, return to a matching copy of the earlier build and account data. Verify your earlier settings and specialist records."},
    {"NV","Navigation","/fgui","Open a detail view from page two of a search. Return and check your query, page, focus and pending changes."},
    {"DS","Menu density","/fgui studio","Compare Compact, Regular and Roomy in all three families. Test a narrow display and long labels at large text sizes."},
    {"KC","Keyboard controls","/fgui layout","Navigate by keyboard, change a switch and a numeric setting, then inspect focus, hover and disabled states."},
    {"DR","Draft review","/fgui","Change two settings, review the old and new values, restore one and apply the other. Confirm after a reload."},
    {"SP","Specialist menus","/fgui install","Visit setup, recovery and the four optional packs. Check shortcuts, missing pack guidance and keyboard return."},
    {"BT","Beta handoff","/fgui checks","Compare all nine designs and review a prior session report. Log visual, interaction and client issues with reproduction steps."}
}
local marks={}
local states={"Untested","Passed","Failed","Blocked"}
local codes={"?","P","F","B"}
local function buildID()
    local id=F.trial.clientInfo()
    return id
end
function B.report()
    local words={"A27",buildID()}
    -- A27 identifies each immutable page by its first ID, then six marks.
    -- 18 groups still fit in 191 bytes with two 12-digit build identifiers.
    for i,row in ipairs(trials) do
        if (i-1)%6==0 then words[#words+1]=row[1] end
        words[#words]=words[#words]..codes[marks[i] or 1]
    end
    return table.concat(words," ")
end
-- Accept only reports with the exact ordered IDs and grouping produced
-- by these releases. The parser never updates a mark or restores a setting.
function B.compare(text)
    if type(text)~="string" or #text>256 then return end
    local version,build,ui,payload=text:match("^(A2[01234567]) ([^ /]+)/([^ /]+) (.+)$")
    local function token(s)
        return s=="?" or #s<=12 and s:match("^%d+$")
    end
    if not version or not token(build) or not token(ui) then return end
    local count=version=="A20" and 66 or version=="A21" and 72 or version=="A22" and 78 or version=="A23" and 84 or version=="A24" and 90 or version=="A25" and 96 or version=="A26" and 102 or 108
    local group=version=="A21" and 12 or 6
    local report={version=version,build=build.."/"..ui,current=buildID(),rows={},changes=0,added=#trials-count}
    local pos=1
    local map={["?"]=1,P=2,F=3,B=4}
    for i,r in ipairs(trials) do
        local prior
        if i<=count then
            if i>1 and (i-1)%group==0 then
                if payload:sub(pos,pos)~=" " then return end
                pos=pos+1
            end
            if version=="A20" or version=="A21" or (i-1)%6==0 then
                if payload:sub(pos,pos+1)~=r[1] then return end
                pos=pos+2
            end
            prior=map[payload:sub(pos,pos)]
            if not prior then return end
            pos=pos+1
        end
        local now=marks[i] or 1
        if prior and prior~=now then report.changes=report.changes+1 end
        report.rows[i]={id=r[1],label=r[2],index=i,prior=prior and states[prior],now=states[now],
            changed=now~=prior,issue=now>=3 or prior and prior>=3}
    end
    if pos~=#payload+1 then return end
    return report
end
function B.summary()
    local pages,totals={}, {0,0,0,0}
    for i,row in ipairs(trials) do
        local page=math.ceil(i/6)
        local a=pages[page] or {0,0,0,0,first=i,name=row[2]}
        local n=marks[i] or 1
        if n==1 and not a.next then a.next=i end
        if n==3 and not a.failure then a.failure=i end
        if n==4 and not a.blocked then a.blocked=i end
        a[n],totals[n]=a[n]+1,totals[n]+1
        pages[page]=a
    end
    for _,a in ipairs(pages) do a.name=trials[a.failure or a.blocked or a.next or a.first][2] end
    return pages,totals
end
local function erase()
    p.copy:ClearFocus()
    p.copy:SetText("")
end
draw=function()
    erase()
    B.confirm=false
    p.reset.caption:SetText(T("Reset checks"))
    local counters={0,0,0,0}
    for i=1,#trials do
        local k=marks[i] or 1
        counters[k]=counters[k]+1
    end
    p.status:SetText(string.format(T("%d passed    /    %d failed    /    %d blocked    /    %d untested"),counters[2],counters[3],counters[4],counters[1]))
    p.pending.inactive=counters[1]==0
    p.pending.caption:SetText(T(counters[1]==0 and "All reviewed" or "Next untested"))
    local offset=math.floor((B.index-1)/6)*6
    for i,b in ipairs(p.rows) do
        local k=i+offset
        local row=trials[k]
        b.index=k
        b.label:SetText(row[1].."     "..T(row[2]))
        b.result:SetText(T(states[marks[k] or 1]))
        b:highlight(k==B.index)
    end
    p.page:SetText((offset/6+1).." / "..math.ceil(#trials/6))
    local r=trials[B.index]
    p.title:SetText(T(r[2]))
    p.command:SetText(r[3])
    p.detail:SetText(F.text and F.text["Check "..r[1]] or r[4])
    for i,b in ipairs(p.states) do b:highlight(i==(marks[B.index] or 1)) end
end
local function build()
    p=U.panel(1116,680)
    B.panel=p
    F.art.heading(p,402,T("Client checks"),"masthead")
    p.compat=U.button(p,420,16,184,44,T("Compatibility"),function() W.open(W.hub,F.compatibility) end)
    p.build=U.label(p,614,16,295,44,"","copy",muted,"RIGHT")
    p.back=U.button(p,930,16,162,44,T("Back"),function() W.open(W.hub,F.trialView) end)
    p.status=U.label(p,24,81,638,44,"","copy")
    p.pending=U.button(p,674,81,203,44,T("Next untested"),function()
        for step=1,#trials do
            local i=(B.index+step-1)%#trials+1
            if (marks[i] or 1)==1 then B.index=i break end
        end
        draw()
    end)
    p.reset=U.button(p,889,81,203,44,T("Reset checks"),function()
        if B.confirm then marks={} draw() else B.confirm=true p.reset.caption:SetText(T("Confirm reset")) end
    end)
    p.rows,p.states={},{}
    for i=1,6 do
        local b=U.button(p,24,142+(i-1)*54,448,48,"",function(self) B.index=self.index draw() end)
        b.label=U.label(b,14,0,293,48,"","copy")
        b.result=U.label(b,308,0,125,48,"","lead",muted,"RIGHT")
        p.rows[i]=b
    end
    p.card=U.rect(p,493,142,599,318,{.014,.026,.046})
    p.title=U.label(p,515,154,551,45,"","feature")
    p.command=U.label(p,515,200,551,39,"","entry",{1,.83,.52})
    p.detail=U.label(p,515,235,550,108,"","entry")
    U.label(p,515,342,541,46,T("Record your observation"),"lead",muted)
    for i,k in ipairs(states) do
        local index=i
        p.states[i]=U.button(p,514+(i-1)*141,392,133,48,T(k),function() marks[B.index]=index draw() end)
    end
    p.prev=U.button(p,24,477,142,44,T("Previous"),function() B.index=math.max(1,B.index-6) draw() end)
    p.page=U.label(p,170,477,158,44,"","lead",nil,"CENTER")
    p.next=U.button(p,330,477,142,44,T("Next"),function() B.index=math.min(#trials,B.index+6) draw() end)
    U.label(p,497,468,594,65,T("Copy your results before logout or reload."),"lead",muted)
    U.rect(p,24,552,826,51,{.01,.02,.04})
    p.copy=U.box(p,37,552,799,51,"EditBox")
    p.copy:SetFontObject(GameFontHighlight)
    p.copy:SetAutoFocus(false)
    p.copy:SetMaxLetters(256)
    p.copy:SetScript("OnEscapePressed",erase)
    p.prepare=U.button(p,864,552,228,51,T("Prepare report"),function()
        B.confirm=false p.reset.caption:SetText(T("Reset checks"))
        local boundary=C.boundary
        local line=B.report()
        if C.locked(boundary) or W.active~=B or not p:IsVisible() then return end
        p.copy:SetText(line) p.copy:SetFocus() p.copy:HighlightText()
    end)
    U.label(p,25,609,814,52,T("Each page has six marks. Press Ctrl+C to copy."),"lead",muted)
    p.session=U.button(p,864,610,228,45,T("Session review"),function() W.open(W.hub,F.preflight) end)
end
function B.open(hub,request)
    if not p then build() end
    F.art.panel(p,F.style.forView(S.effective(hub.draft.values)))
    U.paint(p.card,F.finishUI.mix(p.panelStyle.bg,p.panelStyle.button,.38))
    p.build:SetText(F.trial.client(true))
    if type(request)=="string" and #request==2 then
        local id=request:upper()
        for i,row in ipairs(trials) do if row[1]==id then request=i break end end
    end
    B.index=type(request)=="number" and trials[request] and request or B.index or 1
    draw()
end
function B.release() B.confirm=false erase() end
