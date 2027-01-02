local F=_G.FantasyGlassUI17
if not F then return end
local S,U,T,A=F.settings,F.ui,F.T,F.art
local M={topics={},category={}}
F.menu=M
-- Keep saved IDs and search order stable. These are indexes into the registry.
local function group(page,title,ids)
    local section=M.topics[page] or {"All"}
    M.topics[page]=section
    section[#section+1]=title
    for id in ids:gmatch("%S+") do M.category[id]=#section end
end
group("Studio","Appearance","design quality motion finish material sky wellStyle starPattern")
group("Studio","Portraits","portraits portraitSize portraitShape portraitCrop targetCrop portraitSpace partyFaces portraitStyle portraitTrim portraitTone")
group("Studio","Information","displayHP growth barHeight auraTrim")
group("Studio","Menu style","menuDensity controlSkin selectionMark controlSize panelShade headerArt lineArt workMode")
group("Layout","Placement","hud layout offsetX offsetY snap links anchor edge frameWidth frameHeight pairGap leadX leadY targetX targetY pairMode bossFrames arenaFrames arenaDetails bossAuras bossAuraCount arenaAuras")   -- (17.0 in Fantasy Glass UI: boss and arena frames; boss debuffs)
group("Layout","Party and raid","party partySelf partyPets partyOrder groupSize groupSignal groupDetail raid roles raidCues raidColumns raidOrder roleArt raidEdge rangeFade rangeAlpha dispelCue aggroCue")   -- (17.0 in Fantasy Glass UI: range fade; group cues: the last two)
group("Layout","Health","low debuff shields forecast forecastText healthTicks healthSurface healthCue healthEdge")
group("Layout","Casting","cast linkedCasts opponentCasts playerCast castFlow castTime castCue castTicks castState castLatency castSurface castWeight castEdge interruptMark")
group("Layout","Action bars","buttons actionDetails actionSource actionPage barColumns barSize barGap barAlign barDock actionPriority")
group("Layout","Cooldowns","cooldowns cooldownStyle cooldownRail cooldownCue cooldownMin")
group("Layout","Auras","auraView auraOrder auraFilter auraCount auraClock auraUrgency targetMine auraPin auraPriority auraList")
group("Layout","Resources","resources pointShape pointText pointReverse pointCue pointGap goalCombo goalHoly goalArcane goalChi goalEssence goalShards pointRule")
group("Layout","Rules","adapt ruleMode ruleSolo ruleParty ruleRaid ruleHealer ruleTank ruleCombat profileByRole profileByContent profileOrder")   -- (17.0 in Fantasy Glass UI: role profiles; profiles by content)
group("Layout","Screen space","fieldDock raidDock reserveTop reserveBottom flexDock bandMetric alertMode alertRange")
group("Field","Navigation","guide guideStep showPin pinDirection mapPlaces mapStops mapPin mapLabels miniGuide pinStyle routeGuide routeRadius")
group("Field","Inventory","item inventorySort gearWear questFilter rateGoal")
group("Field","Target tracking","plateView plateFilter plateLimit plateDock castPriority castUrgency castMarkers watchCount watchFilter watchMode watchSpells")
group("Field","Activity","signals combatTrace encounterNotes companions pointLog captionMode captionLife")
group("Comfort","Reading","font contrast plain focusRing typeface hoverTips")
group("Comfort","Performance","adaptiveFX adaptive workBudget targetFPS")
-- (17.0 retail: Mythic+ timer and Edit Mode) joined to topics that are already there
local function join(page,title,ids)
    for i,name in ipairs(M.topics[page] or {}) do
        if name==title then for id in ids:gmatch("%S+") do M.category[id]=i end end
    end
end
join("Field","Activity","keystoneTimer")
join("Layout","Placement","editModeFollow")
-- (end 17.0 retail: Mythic+ timer and Edit Mode)
-- (17.0 in Fantasy Glass UI: one Move for everything) each piece's own place, found by search
join("Layout","Placement","partyDX partyDY linkDX linkDY castDX castDY barDX barDY raidDX raidDY opponentDX opponentDY keystoneDX keystoneDY")
-- (17.0 in Fantasy Glass UI: colour vision) with the other reading settings
join("Comfort","Reading","colorVision")
-- (17.0 in Fantasy Glass UI: quiet when idle) the HUD rests while nothing is happening
join("Comfort","Reading","restFade restAlpha")
-- (17.0 in Fantasy Glass UI: smooth bars) with the other bar settings
join("Studio","Information","barMotion damageTrail")
-- (17.0 in Fantasy Glass UI: previews show you) with the look of the studio
join("Studio","Appearance","previewSelf")
-- (17.0 in Fantasy Glass UI: member status) with the other party and raid settings
join("Layout","Party and raid","groupStatus")
-- (17.0 in Fantasy Glass UI: group cooldowns) with the other group activity; its Move offsets with the placement
join("Field","Activity","groupCooldowns")
join("Layout","Placement","groupCdDX groupCdDY")
-- (17.0 in Fantasy Glass UI: click-casting) with the party and raid settings; a binding list opens its page
join("Layout","Party and raid","clickCast clickSpec1 clickSpec2 clickSpec3 clickSpec4")

function M.count(v)
    if v.font>=175 or v.menuDensity=="Roomy" then return 4 end
    if v.menuDensity=="Compact" and v.font<150 then return 6 end
    return 5
end
function M.styleButton(b,s,normal,selected)
    b.normal,b.chosen=normal or s.button,s.selection
    U.decorate(b,s)
    A.font(b.caption,s.controlSize,s,false)
    b:highlight(selected)
end
-- Redraw the navigation with the active preview palette. Secondary windows
-- can change designs without leaving the editor or committing the Hub draft.
function M.pending(p)
    local bar=p.menuBar
    bar.draws=(bar.draws or 0)+1
    local editor=F.workspace.active
    local draft=p.previewReview and editor and editor.panel==p and (editor.work or editor.draft)
    local count=bar.count
    if type(draft)=="table" and draft.values and draft.base then
        count=0
        for _,field in ipairs(S.ordered) do
            local id=field.id
            if draft.values[id]~=draft.base[id] then count=count+1 end
        end
    end
    bar.pending:SetText(count==0 and T(p.previewReview and "Preview" or "No pending changes") or count.."  /  "..T("Pending changes"))
    bar.review.helpText=T("Review").."  /  "..bar.pending:GetText()
end
function M.colourBar(p,s)
    local bar=p.menuBar
    local Z=F.finishUI
    local w=p:GetWidth()
    U.paint(bar.bg,Z.mix(s.bg,s.button,.29))
    U.paint(bar.line,s.accent,.47)
    U.paint(bar.split,s.light,.28)
    U.paint(bar.splitEnd,s.light,.28)
    bar.pending:SetTextColor(unpack(s.light))
    M.pending(p)
    if w>=940 then
        bar.design:SetText(T(s.design))
        bar.design:SetTextColor(unpack(s.light))
        bar.design:Show()
        bar.split:Show()
        if Z.scenery(s) then
            Z.thumbnail(bar.image,s.design,s.family)
            bar.image:Show()
        else bar.image:Hide() end
    else
        bar.design:Hide()
        bar.split:Hide()
        bar.image:Hide()
    end
    for _,b in ipairs({bar.home,bar.back,bar.search,bar.review}) do
        if b.symbol then b.symbol:SetVertexColor(unpack(s.light)) end
    end
end
-- The navigation strip is outside the original content, but part of its
-- fitted bounds and keyboard traversal. Only explicit actions may commit.
function M.attach(hub,p)
    local w,h=p:GetWidth(),p:GetHeight()
    if w<540 or h<320 then return end
    local bar=p.menuBar
    if not bar then
        local previousLast=#p.buttons>1 and table.remove(p.buttons)
        local previousAction=#p.buttons>1 and table.remove(p.buttons)
        bar=U.box(p,0,h+4,w,52)
        p.menuBar,p.dockHeight=bar,56
        p:ClearAllPoints()
        p:SetPoint("CENTER",UIParent,"CENTER",0,28)
        bar.panel=p
        bar.bg=U.rect(bar,0,0,w,52,{0,0,0})
        bar.line=U.rect(bar,0,0,w,1,{1,1,1},"BORDER")
        local function leave(page)
            local active=F.workspace.active
            if active and active.pauseForNavigation then active.pauseForNavigation() end
            if page then hub.open(page,nil,hub.query) else hub.returnTo() end
        end
        bar.back=U.button(bar,8,7,106,38,T("Back"),function() leave() end)
        bar.home=U.button(bar,121,7,109,38,T("Home"),function() leave("Home") end)
        bar.search=U.button(bar,237,7,122,38,T("Search"),function() leave("Search") end)
        bar.split=U.rect(bar,374,12,1,28,{1,1,1},"ARTWORK")
        bar.splitEnd=U.rect(bar,w-158,12,1,28,{1,1,1},"ARTWORK")
        bar.image=U.rect(bar,397,9,46,34,{1,1,1},"ARTWORK")
        bar.image:SetTexture(F.finishUI.root.."Realms")
        bar.design=U.label(bar,454,4,146,44,"","lead",nil,"LEFT")
        bar.pending=U.label(bar,372,4,w-535,44,"","label",nil,"RIGHT")
        bar.review=U.button(bar,w-145,7,137,38,T("Review"),function()
            local action=p.previewReview
            if action and action:IsVisible() then
                if not F.client.locked() and not action.inactive and action:IsEnabled() then action:Click("LeftButton") end
                return
            end
            leave("Review")
        end)
        local function link(b,path,number)
            b.uiKind="link"
            local icon=F.finishUI.icon(b,number,8,8,22)
            if path then icon:SetTexture(F.finishUI.root..path) icon:SetTexCoord(0,1,0,1) end
            F.layout.place(b.caption,b,33,0)
            b.caption:SetWidth(b:GetWidth()-38)
        end
        link(bar.back,nil,25) link(bar.home,"Home",1) link(bar.search,"Search",19)
        bar.review.uiKind="section"
        F.finishUI.icon(bar.review,32,106,9,20)
        F.layout.place(bar.review.caption,bar.review,4,0)
        bar.review.caption:SetWidth(102)
        -- Keep the first and last legacy keyboard targets stable.
        if previousAction then p.buttons[#p.buttons+1]=previousAction end
        if previousLast then p.buttons[#p.buttons+1]=previousLast end
    end
    bar:SetSize(w,52)
    F.layout.place(bar,p,0,h+4)
    bar.bg:SetWidth(w) bar.line:SetWidth(w)
    local start=w>=940 and 606 or 372
    F.layout.place(bar.pending,bar,start,4)
    bar.pending:SetWidth(math.max(1,w-start-176))
    F.layout.place(bar.splitEnd,bar,w-158,12)
    if w<740 then bar.pending:Hide() else bar.pending:Show() end
    F.layout.place(bar.review,bar,w-145,7)
    local s=p.panelStyle or F.style.forView(S.effective(hub.draft.values))
    local count=#S.changed(hub.draft)
    bar.count=count
    M.colourBar(p,s)
    bar.back.helpText=T("Return to your last settings page")
    for _,b in ipairs({bar.home,bar.back,bar.search,bar.review}) do
        M.styleButton(b,s,nil,b==bar.review and (count>0 or p.previewReview~=nil))
    end
end
