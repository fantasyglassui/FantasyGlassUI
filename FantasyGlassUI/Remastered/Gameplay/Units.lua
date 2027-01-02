local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local U,C,R,L=F.ui,F.client,F.runtime,F.layout
local art=F.style.root
local Units={cards={},party={},partyOrder={}}
F.units=Units
-- (17.0 in Fantasy Glass UI: colour vision) a meaning colour for colorVision (Style.lua); the call site's own colour without it
local function meaning(kind,key,v,typical) local m=F.style and F.style.meaning if m then return m(kind,key,v,typical) end return typical end

local function ratio(fn,cap,unit)
    local val,max=C.number(fn,unit),C.number(cap,unit)
    if val and max and max>0 and val>=0 then return math.min(1,val/max) end
end
local function read(unit,values,reuse)
    local name=C.get(UnitName,unit)
    if not F.clean(name,128) then name=F.T("Unknown") end
    local state
    if C.get(UnitIsConnected,unit)==false then state="Offline"
    elseif C.get(UnitIsDeadOrGhost,unit)==true then state="Dead" end
    local model=reuse or {}
    model.name,model.state,model.power=name,state,not state and ratio(UnitPower,UnitPowerMax,unit) or nil
    if reuse then
        model.role,model.hp,model.value,model.maximum=nil,nil,nil,nil
        model.incoming,model.excess,model.shield=nil,nil,nil
        -- (17.0 in Fantasy Glass UI: secret amounts) and the hidden amounts of the last read
        model.hiddenHealth,model.hiddenShield,model.hiddenPower,model.unit=nil,nil,nil,nil
        model.secretHealth,model.secretHealthMax,model.secretShield,model.secretPower,model.secretPowerMax=nil,nil,nil,nil,nil
    end
    if not state and not model.power then F.vitality.hiddenPower(unit,model) end   -- (17.0 in Fantasy Glass UI: secret amounts)
    if F.current.roles then model.role=C.get(UnitGroupRolesAssigned,unit) end
    F.vitality.health(unit,model,values)
    return model
end
Units.read=read
local function picture(parent,layer,file)
    local t=parent:CreateTexture(nil,layer)
    t:SetAllPoints(parent)
    t:SetTexture(art..file)
    return t
end
-- A positive type match only. Absence, restriction and unscanned effects grant no action.
local function dispel(aura) return aura.dispelName end
local function effect(unit)
    local wanted=F.current.debuff
    if wanted=="Off" then return end
    local query=C.method(C_UnitAuras,"GetAuraDataByIndex")
    if not query then return end
    for i=1,12 do
        local aura=C.get(query,unit,i,"HARMFUL")
        if type(aura)~="table" then break end
        local ok,kind=pcall(dispel,aura)
        if ok and not C.hidden(kind) and kind==wanted then return wanted end
    end
end
Units.effect=effect
function Units.card(parent)
    local f=U.box(parent,nil,nil,320,80)
    f:EnableMouse(false)
    f.base=U.rect(f,0,0,320,80,{0,0,0})
    f.top=U.rect(f,0,0,320,2,{1,1,1},"BORDER")
    f.baseEdge=U.rect(f,0,0,320,1,{1,1,1},"BORDER")
    f.inlay=U.rect(f,0,0,3,1,{1,1,1},"BORDER")
    f.lip=f.inlay
    f.name=U.label(f,0,0,190,28,"","name")
    f.amount=U.label(f,0,0,72,28,"","value",nil,"RIGHT")
    if f.amount.SetDrawLayer then f.amount:SetDrawLayer("OVERLAY",5) end
    f.track=U.rect(f,0,0,180,12,{.12,.18,.24},"BORDER")
    f.hp=U.rect(f,0,0,180,12,{.32,.84,.92},"ARTWORK")
    f.estimate=U.rect(f,0,0,1,12,{.46,.98,.64},"ARTWORK")
    f.estimate:Hide()
    f.absorb=U.rect(f,0,0,1,3,{.95,.96,1},"OVERLAY")
    f.absorb:Hide()
    f.power=U.rect(f,0,0,180,4,{.4,.49,.95},"ARTWORK")
    local p=U.box(f,nil,nil,72,72)
    f.portrait=p
    p.fill=picture(p,"BACKGROUND","diamond")
    p.image=picture(p,"ARTWORK","gem_star")
    p.masked=p.image
    p.rim=picture(p,"OVERLAY","ring")
    if p.CreateMaskTexture and p.image.AddMaskTexture then
        local ok=pcall(function()
            local mask=p:CreateMaskTexture()
            mask:SetAllPoints(p)
            local loaded=mask:SetTexture(art.."diamond","CLAMPTOBLACKADDITIVE","CLAMPTOBLACKADDITIVE")
            assert(not C.hidden(loaded) and loaded~=false)
            local attached=p.image:AddMaskTexture(mask)
            assert(not C.hidden(attached) and attached~=false)
            p.mask=mask
        end)
        if not ok then F.health.missing.portraitMask=true end
    end
    return f
end
local function place(t,parent,x,y,w,h)
    L.place(t,parent,x,y)
    t:SetSize(w,h)
end
local function opening(p,shape,s)
    if p.square then p.square:Hide() end
    p.masked:Hide()
    p.image=p.masked
    p.rim:Show()
    local inside,edge=art.."diamond",art..s.ring
    if shape=="Clipped" then
        inside,edge=art.."cut\\chamfer12_mask",art.."cut\\chamfer12_edge"
    elseif shape=="Rounded" then
        inside,edge=F.art.media.."round",F.art.media.."round_edge"
    elseif shape=="Square" then
        p.square=p.square or picture(p,"ARTWORK","gem_star")
        p.image=p.square
        p.rim:Hide()
    end
    if shape=="Square" then U.paint(p.fill,s.secondary)
    else
        p.fill:SetTexture(inside)
        p.fill:SetVertexColor(unpack(s.secondary))
        p.rim:SetTexture(edge)
    end
    p.canPicture=shape=="Square"
    if not p.canPicture and p.mask then
        local ok,loaded=pcall(p.mask.SetTexture,p.mask,inside,"CLAMPTOBLACKADDITIVE","CLAMPTOBLACKADDITIVE")
        p.canPicture=ok and not C.hidden(loaded) and loaded~=false
    end
    p.image:Show()
end
function Units.format(f,v,w,h,reverse,small,party,kind,style)
    local s=style or F.style.forView(v)
    local diameter=small and math.min(50,h-6) or math.min(v.portraitSize,h-8)
    f.diameter,f.opening=diameter,v.portraitShape
    f.crop=reverse and v.targetCrop~="Linked" and v.targetCrop or v.portraitCrop
    local allowance=math.ceil(s.size*((v.displayHP=="Percent" and not (v.forecast and v.forecastText~="Off") and 3.8 or 4.7)+4.4+4))+32
    local show=v.portraits and (not small or kind=="Party" and v.partyFaces and w>=allowance+diameter+8)
    local pad=(show or not small and v.portraitSpace=="Reserve") and diameter+8 or 0
    f.tail=(not small and s.starcut and not s.solid and w-pad>=205) and 20 or 0
    local left=reverse and 12+f.tail or 12+pad
    local band=w-pad-24-f.tail
    local size=s.size
    local valueWidth=math.ceil(size*(v.displayHP=="Percent" and not (v.forecast and v.forecastText~="Off") and 3.8 or 4.7))
    local cueWidth=party and math.ceil(size*4.4) or 0
    -- Reserve a name even on narrow group cards at large text scales.
    if band-valueWidth-cueWidth-4<math.min(size*3,band*.32) then
        valueWidth=math.min(valueWidth,math.floor(band*(party and .38 or .55)))
        cueWidth=math.min(cueWidth,math.floor(band*.29))
    end
    local y,bh=F.starcut.geometry(f,s,v,h,small,band,left)
    f.party=party
    f.small,f.reverse=small,reverse
    f.source,f.family,f.roles=v.portraitStyle,s.family,v.roles
    f.hpMode,f.prediction=v.displayHP,v.forecast
    f.forecastText=v.forecast and v.forecastText or nil
    f.growLeft=v.growth=="Right" or (v.growth=="Mirrored" and reverse)
    if f.low then f.low:Hide() f.effect:Hide() end
    -- (17.0 in Fantasy Glass UI: card polish) The status cue ("Low", or the matched effect) shares the name's line,
    -- just left of the value, and takes room from the name only while it has text (Units.draw, V.fitName). It had
    -- its own two-line column at the top right, which pushed the value toward the middle of the row.
    f.cueWidth,f.textSize=cueWidth,size
    if party and not f.low then
        f.low=U.label(f,0,0,70,18,"","body",{1,.76,.36},"RIGHT")
        f.effect=U.label(f,0,0,70,18,"","body",{.59,.94,1},"RIGHT")
    end
    f:SetSize(w,h)
    f.base:SetSize(w,h)
    U.paint(f.base,s.bg)
    f.top:SetSize(w,s.family=="Fantasy" and 3 or 1)
    U.paint(f.top,s.accent)
    f.baseEdge:Hide()
    f.inlay:Hide()
    if not small and s.rims and (v.quality=="High" or v.quality=="Ultra" or v.finish=="Ornate" and v.quality=="Balanced") then
        place(f.baseEdge,f,0,h-1,w,1)
        U.paint(f.baseEdge,s.secondary)
        f.baseEdge:Show()
    end
    if show then
        place(f.portrait,f,reverse and w-diameter-4 or 4,math.floor((h-diameter)/2+.5),diameter,diameter)
        opening(f.portrait,v.portraitShape,s)
        f.portrait.rim:SetVertexColor(unpack(s.accent))
        if v.portraitShape=="Square" then f.portrait.fill:SetVertexColor(1,1,1) end
        local p=f.portrait
        F.starcut.mount(p,v,s,diameter)
        p:Show()
    else f.portrait:Hide() end
    f.estimate:SetHeight(bh)
    U.paint(f.estimate,v.contrast and {.35,.8,1} or {.41,.97,.62})
    place(f.track,f,left,y,band,bh)
    place(f.hp,f,left,y,band,bh)
    place(f.absorb,f,left,y,band,small and 2 or 4)
    place(f.power,f,f.powerOrigin,f.powerY,f.powerBand,f.powerHeight)
    F.vitality.surface(f,v,s,band,left,y,bh)
    U.paint(f.power,s.secondary)
    f.powerFile,f.powerColour=nil,s.secondary            -- (17.0 in Fantasy Glass UI: secret amounts; F.art.card may change it)
    f.band,f.showPortrait,f.sampleArt=band,show,s.mark
    F.art.card(f,s,w,h,small)
    F.vitality.dress(f)                                   -- (17.0 in Fantasy Glass UI: the StatusBar fills follow the layout)
    local labelTop=small and 1 or math.max(0,y-size-9)
    f.labelTop=labelTop
    local labelHeight=y-labelTop-(small and 1 or 3)
    local labelWidth=band-(f.insetAmount and 0 or valueWidth+4)
    -- Text follows the portrait side. Resource fill direction is independent.
    f.mirrorText=reverse and not small and not party
    f.nameX=left+(f.mirrorText and not f.insetAmount and valueWidth+4 or 0)
    f.name:SetJustifyH(f.mirrorText and "RIGHT" or "LEFT")
    f.amount:SetJustifyH(f.mirrorText and "LEFT" or "RIGHT")
    place(f.name,f,f.nameX,labelTop,labelWidth,labelHeight)
    f.labelWidth,f.labelHeight,f.roleInset,f.cueRoom=labelWidth,labelHeight,0,0
    f.valueX=f.insetAmount and left+band or f.mirrorText and left or left+band-valueWidth
    if party then
        -- The cue's box ends where the value's box starts, on the same line and at the value's size.
        place(f.low,f,f.valueX-cueWidth-4,labelTop,cueWidth,labelHeight)
        place(f.effect,f,f.valueX-cueWidth-4,labelTop,cueWidth,labelHeight)
    end
    f.roleMode,f.roleShown=v.roleArt,nil
    f.roleFile=nil
    if f.roleIcon then f.roleIcon:Hide() end
    if v.roles and v.roleArt and v.roleArt~="Text" and s.rims and labelWidth>=84 then
        local n=math.min(labelHeight-2,small and 20 or 28)
        if n>=14 then
            f.roleIcon=f.roleIcon or f:CreateTexture(nil,"ARTWORK")
            place(f.roleIcon,f,f.mirrorText and left+band-n or left,labelTop+math.floor((labelHeight-n)/2),n,n)
            f.roleIcon:Hide()
            f.roleFile="Interface\\AddOns\\FantasyGlassUI\\Roles\\"..v.design:lower():gsub(" ","_").."_"
            f.roleSize=n+4
        end
    end
    if f.insetAmount then
        place(f.amount,f,f.mirrorText and left+6 or left+band-valueWidth-6,y,valueWidth,bh)
    else
        place(f.amount,f,f.valueX,labelTop,valueWidth,labelHeight)
    end
    F.vitality.ticks(f,v,band,left,y,bh)
    F.group.format(f,v,w,h,kind,s)
    f.portraitDirty=true
end
-- (17.0 in Fantasy Glass UI: card polish) One cue on the name line. "Low" wins over the matched effect, and then
-- wears the effect's colour; an effect alone shows its name in that colour. Nothing reserves room while empty.
local effectInk={Magic={.35,.7,1},Curse={.78,.45,1},Poison={.4,.88,.4},Disease={.9,.66,.3},Bleed={1,.45,.45}}
local lowInk,infoInk={1,.76,.36},{.59,.94,1}
Units.effectInk=effectInk                             -- (the Typical inks; F.style.meaning("debuff",kind) follows colorVision)
function Units.cue(f,low,effectText,kind)
    if not f.low or not f.valueX then return end
    f.cueLow=low
    -- (17.0 in Fantasy Glass UI: colour vision) the effect's and Low's colours for the colour vision in use
    local view=f.meaningValues
    local ink=meaning("debuff",kind,view,effectInk[kind]) or meaning("warning","info",view,infoInk)
    local lowColour=meaning("health","low",view,lowInk)
    f.low:SetText(low)
    f.effect:SetText(low=="" and effectText or "")
    local shown=low~="" and f.low or effectText~="" and f.effect or nil
    if low~="" then f.low:SetTextColor(unpack(kind and ink or lowColour)) f.low:Show() else f.low:Hide() end
    if shown==f.effect then f.effect:SetTextColor(unpack(ink)) f.effect:Show() else f.effect:Hide() end
    local room=0
    if shown then
        local used=C.number(shown.GetStringWidth,shown)
        room=math.min(f.cueWidth,used and used>0 and math.ceil(used)+2 or f.cueWidth)
        -- The name is cut first, down to a few letters; past that the cue is cut too.
        local keep=math.min(math.ceil(f.textSize*2.5),math.floor(f.labelWidth*.35))
        room=math.max(1,math.min(room,f.labelWidth-(f.roleInset or 0)-(f.statusInset or 0)-keep-4))   -- (17.0 member status: its icons too)
        local x=f.valueX-room-4
        place(shown,f,x,f.labelTop,room,f.labelHeight)
        room=room+4
    end
    if room~=f.cueRoom then
        f.cueRoom=room
        F.vitality.fitName(f)
    end
end
-- The matched effect changed without a new health reading (an aura event, the raid's reuse path).
function Units.effectCue(f)
    if not f.party or not f.low then return end
    local kind=not f.groupState and f.matched or nil
    Units.cue(f,f.cueLow or "",kind and F.T(kind) or "",kind)
end
function Units.draw(f,model,unit)
    F.vitality.draw(f,model,unit)                         -- (17.0 in Fantasy Glass UI: smooth bars: a new unit snaps)
    if f.groupKind and unit then
        local previous=f.groupState
        f.groupState=model.state
        if f.alertData then F.group.updateAlert(f,unit,model)
        elseif f.detail and f.detail:IsShown() then
            if model.state or F.current.groupSignal=="Health" then
                f.detail:SetText(F.vitality.healthText(model,F.current.low))
            elseif previous or F.current.groupSignal=="Healers" then
                f.detail:SetText(F.group.status(unit))
            end
        end
    elseif f.groupKind and f.detail and f.detail:IsShown() and F.current.groupSignal=="Health" then
        f.detail:SetText(F.vitality.healthText(model,F.current.low))
    end
    if f.party then
        local threshold=model.threshold or F.current.low
        local low=not model.state and model.hp and threshold>0 and model.hp<=threshold/100
        local kind=not model.state and (model.effect or f.matched) or nil
        Units.cue(f,low and F.T("Low") or "",kind and F.T(kind) or "",kind)
    end
    F.vitality.picture(f,model,unit)
    -- (17.0 in Fantasy Glass UI: range fade) a new reading (a death, a reconnect, a new member) updates the fade at once
    local fade=F.current.rangeFade
    if unit and f.groupKind and F.group.cueDraw then F.group.cueDraw(f,unit) end   -- (17.0 in Fantasy Glass UI: group cues)
    if unit and f.groupKind and F.group.statusDraw then F.group.statusDraw(f,unit) end   -- (17.0 in Fantasy Glass UI: member status)
    if unit and F.group.fade and (fade=="Party and raid" or fade=="All" or f.rangeAlpha and f.rangeAlpha~=1) then F.group.fade(f,unit) end
    f:Show()
end

local E=F.encounter
local tokens={"player","target"}   -- (17.0 in Fantasy Glass UI: clickable party and raid frames) party rows: the header's buttons
local function update(unit,identity,override)
    local f=override or Units.cards[unit]
    if not f then return end
    if unit=="player" and not override and Units.party.player and Units.party.player.eligible then
        update("player",identity,Units.party.player)
    end
    if identity then f:Hide() f.portraitDirty=true f.matched=nil end
    if not f.eligible or C.get(UnitExists,unit)~=true then
        f:Hide()
        f.portraitDirty=true
        f.matched=nil
        f.wasMissing=true
        return
    end
    local model=read(unit)
    local newIdentity=identity or f.wasMissing or f.groupState~=model.state
    if newIdentity and f.alertData then f.alertData.observed=nil end
    if f.party and newIdentity then
        f.matched=not model.state and effect(unit) or nil
    end
    f.wasMissing=nil
    Units.draw(f,model,unit)
    if f.groupKind and newIdentity and (not f.alertData or f.petRow) then F.group.refresh(f,unit,true) end
end
-- (17.0 in Fantasy Glass UI: clickable party and raid frames) The party rows are the cards in the party header's secure
-- buttons (Gameplay/Clicks.lua). Units.party[token] and Units.cards[token] (party1-4) are the card whose button has
-- that unit now, kept by the button's "unit" (the game's header sets it, in a fight too); the player's own row is
-- Units.party.player. The header stands where the plan puts the rows (plan.partyX/Y, with Move's partyDX/DY) and
-- sorts as partyOrder does (Role: the game's ASSIGNEDROLE grouping); its buttons are plan.span x plan.row, 8 apart.
local P={}
Units.partyHeader=P
if F.clicks then F.clicks.party=P end
local function partyCards(fn) if P.header then F.clicks.each(P.header,function(b) if b.card17 then fn(b.card17,b) end end) end end
Units.partyCards=partyCards
local function remember()
    local order={}
    partyCards(function(card,b)
        local u=card.unit17
        if u and b:IsShown() then order[#order+1]=u end
    end)
    Units.partyOrder=order
end
function P.assign(b,unit)
    local card=b.card17
    if not card then return end
    local old=card.unit17
    if old and old~=unit then
        if Units.party[old]==card then Units.party[old]=nil end
        if old~="player" and Units.cards[old]==card then Units.cards[old]=nil end
    end
    card.unit17=unit
    if P.dress and card.dressed~=P.dress then P.dress(card) end   -- (a card made since the last arrange, in a fight too)
    if unit then
        Units.party[unit]=card
        if unit~="player" then Units.cards[unit]=card end
    end
    remember()
    card.wasMissing=true
    if not unit or not card.eligible then card:Hide() return end
    P.update(unit,true,card)
end
function P.card(b)
    local f=Units.card(b)
    f:EnableMouse(false)
    L.place(f,b,0,0)
    f.eligible=P.eligible==true
    f:Hide()
    return f
end
-- The header's wish: where, how big, in which order, and whether the game shows it (in a party) or not at all. With
-- party rows on it stays armed while solo or in a raid too (laid out as for a party of four): the game's driver shows
-- it the moment a party forms, in a fight as well, where the add-on could not.
function P.sync(plan,v,shown)
    F.clicks.apply()                               -- (the bindings, from the settings: out of combat, or after it)
    if not P.header then
        if not shown then return end
        P.header=F.clicks.header("FantasyGlassUI17Party",{size=5,card=P.card,assign=P.assign})
        if not P.header then return end
    end
    if not shown or not plan then F.clicks.config(P.header,nil) return end
    F.clicks.config(P.header,{show=F.clicks.PARTY,point="TOP",x=plan.x+plan.partyX+plan.span/2,y=plan.y+plan.partyY,attrs={
        showParty=true,showRaid=false,showSolo=false,showPlayer=v.partySelf==true,point="TOP",xOffset=0,yOffset=-8,
        groupBy=v.partyOrder=="Role" and "ASSIGNEDROLE" or false,groupingOrder=v.partyOrder=="Role" and "TANK,HEALER,DAMAGER,NONE" or false,
        fguiW=plan.span,fguiH=plan.row}})
end
-- (end clickable party and raid frames)
P.update=update
local function arrange()
    Units.switching=nil
    R.cancel(R.owners.Units)
    Units.partyOrder={}
    partyCards(function(card) card.eligible=false card:Hide() end)   -- (17.0 in Fantasy Glass UI: clickable party and raid frames)
    local v=F.current
    local n=v.party and C.get(IsInRaid)~=true and C.get(IsInGroup)~=false and 4 or 0
    local opponents=v.links=="Opponents" and E.opponents() or nil
    local plan,reason=L.plan(v,UIParent:GetWidth(),UIParent:GetHeight(),n,opponents)
    if not plan and opponents then
        plan=L.plan(v,UIParent:GetWidth(),UIParent:GetHeight(),n,{})
        if plan then reason=F.T("Opponent rows do not fit. Native encounter frames retained.") end
    end
    Units.warning=reason or plan and (plan.adjustment or plan.reflow and F.T("Monitor reflowed to fit the available height."))
    Units.root:Hide()
    E.stop()
    if not plan then P.sync(nil,v,false) return end   -- (clickable party and raid frames: the header too, out of combat)
    L.place(Units.root,UIParent,plan.x,plan.y)
    Units.root:SetSize(plan.w,plan.h)
    local style=F.style.forView(v)
    for i,u in ipairs(tokens) do
        local f=Units.cards[u]
        f.eligible=true
        L.place(f,Units.root,i==1 and plan.px or plan.tx,i==1 and plan.py or plan.ty)
        Units.format(f,v,plan.span,plan.height,i==2,nil,nil,nil,style)
        update(u,true)
    end
    -- (17.0 in Fantasy Glass UI: clickable party and raid frames) the rows: the header's buttons, each card its button's unit
    P.sync(n>0 and plan or v.party and L.plan(v,UIParent:GetWidth(),UIParent:GetHeight(),4,opponents) or nil,v,v.party==true)
    local dress
    dress=function(card)
        Units.format(card,v,plan.span,plan.baseRow,false,true,true,"Party",style)
        card.dressed=dress
    end
    P.dress,P.eligible=dress,n>0
    partyCards(function(card,b)
        card.eligible=n>0
        dress(card)
        local u=card.unit17
        if n>0 and u and b:IsShown() then update(u,true,card) else card:Hide() end
    end)
    remember()
    Units.root:Show()
    E.arrange(plan)
    if n>0 and (v.groupDetail or v.partyPets or v.alertMode~="Off") then
        for _,u in ipairs(Units.partyOrder) do F.group.refresh(Units.party[u],u) end
    end
end
-- Only the six known card tokens get a reusable deferred reader.
local readers={}
for _,key in ipairs({"player","target","party1","party2","party3","party4"}) do
    local unit=key
    readers[unit]=function() update(unit) end
end
local function rosterChanged()
    -- A raid member shuffle cannot move the solo pair. Still rebuild on
    -- departure, party transitions and changes to linked opponents.
    if not Units.switching and F.current.links=="Off" and #Units.partyOrder==0
        and C.get(IsInRaid)==true and Units.root:IsShown() then return end
    arrange()
end
local function start(o)
    if not Units.root then
        Units.root=U.box(UIParent,nil,nil,1,1)
        Units.root:EnableMouse(false)
        for _,unit in ipairs(tokens) do Units.cards[unit]=Units.card(Units.root) end
    end
    for _,ev in ipairs({"@settings","PLAYER_ENTERING_WORLD","UI_SCALE_CHANGED","DISPLAY_SIZE_CHANGED","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED"}) do
        R.on(o,ev,arrange)
    end
    R.on(o,"GROUP_ROSTER_UPDATE",rosterChanged)
    R.on(o,"PLAYER_ROLES_ASSIGNED",arrange)
    for _,ev in ipairs({"ARENA_OPPONENT_UPDATE","INSTANCE_ENCOUNTER_ENGAGE_UNIT"}) do
        R.on(o,ev,function()
            if F.current.links=="Opponents" then
                arrange()
                R.emit("@encounterBounds")
            end
        end)
    end
    E.listen(o)
    -- The vehicle and form notifications can precede the replacement unit
    -- and action page. Retire the old evidence synchronously, then sample once.
    for _,event in ipairs({"UNIT_ENTERED_VEHICLE","UNIT_EXITED_VEHICLE"}) do
        R.on(o,event,function(_,u)
            if C.hidden(u) or Units.switching then return end
            local card=Units.party[u]
            if u~="player" and card and card.eligible then
                card:Hide()
                local function readVehicle()
                    if card.eligible then update(u,true) end
                end
                if not R.schedule(o,"partyVehicle/"..u,1,readVehicle) then readVehicle() end
            end
        end)
    end
    R.on(o,"@control",function()
        if Units.switching then return end
        Units.switching=true
        R.cancel(o)
        Units.root:Hide()
        partyCards(function(card) card:Hide() end)   -- (17.0 in Fantasy Glass UI: clickable party and raid frames) in their buttons
        E.stop()
        if not R.schedule(o,"control",1,arrange) then arrange() end
    end)
    assert(R.on(o,"PLAYER_TARGET_CHANGED",function()
        update("target",true)
        E.link("targettarget")
        E.refreshCast("target")
        F.readouts.auras("target")
        if F.current.buttons and F.current.actionDetails then E.actions() end
    end))
    R.on(o,"UNIT_AURA",function(_,u)
        if C.hidden(u) then return end
        F.readouts.invalidate(o,u)
        if F.current.debuff=="Off" then return end
        local card=Units.party[u]
        if card and card.eligible and card.party and not card.groupState then
            card.matched=nil
            Units.effectCue(card)
            R.schedule(o,"effect/"..u,1,function()
                if card.eligible then card.matched=effect(u) update(u) end
            end)
        end
    end)
    for _,event in ipairs({"UNIT_HEALTH","UNIT_MAXHEALTH","UNIT_POWER_UPDATE","UNIT_MAXPOWER","UNIT_CONNECTION",
        "UNIT_NAME_UPDATE","UNIT_PORTRAIT_UPDATE","UNIT_MODEL_CHANGED","UNIT_DISPLAYPOWER","UNIT_FLAGS","UNIT_ABSORB_AMOUNT_CHANGED","UNIT_HEAL_PREDICTION"}) do
        R.on(o,event,function(ev,u)
            if E.tokens and E.tokens[u] then
                if ev=="UNIT_NAME_UPDATE" or ev=="UNIT_CONNECTION" then E.link(u)
                else R.schedule(o,"linked/"..u,1,function() E.link(u) end) end
                return
            end
            if not Units.cards[u] then return end
            if u=="player" and F.current.resources and (ev=="UNIT_DISPLAYPOWER" or ev=="UNIT_POWER_UPDATE" or ev=="UNIT_MAXPOWER") then
                if F.readouts.strip then F.readouts.strip:Hide() end
                R.schedule(o,"classPoints",1,F.readouts.power)
            end
            if ev=="UNIT_NAME_UPDATE" or ev=="UNIT_PORTRAIT_UPDATE" or ev=="UNIT_MODEL_CHANGED" or ev=="UNIT_CONNECTION" then
                update(u,true)
            elseif not R.schedule(o,u,1,readers[u]) then update(u) end
        end,(event=="UNIT_HEALTH" or event=="UNIT_MAXHEALTH" or event=="UNIT_ABSORB_AMOUNT_CHANGED" or event=="UNIT_HEAL_PREDICTION") and readers or nil,Units.cards,E)
    end
    R.on(o,"PLAYER_SPECIALIZATION_CHANGED",function(_,unit)
        if C.hidden(unit) or unit and unit~="player" or not F.current.resources then return end
        if F.readouts.strip then F.readouts.strip:Hide() end
        R.schedule(o,"classPoints",1,F.readouts.power)
    end)
    for _,suffix in ipairs({"START","STOP","FAILED","INTERRUPTED","DELAYED","CHANNEL_START","CHANNEL_STOP","CHANNEL_UPDATE","INTERRUPTIBLE","NOT_INTERRUPTIBLE"}) do
        R.on(o,"UNIT_SPELLCAST_"..suffix,function(_,u)
            if not C.hidden(u) and (u=="target" or u=="player" or E.tokens and E.tokens[u] and F.current.linkedCasts) then E.refreshCast(u) end
        end)
    end
    arrange()
end
R.register("Units",{world=true,wanted=function() return F.current.hud end,start=start,stop=function()
    E.stop()
    Units.switching=nil
    Units.partyOrder={}
    if Units.root then Units.root:Hide() end
    -- (17.0 in Fantasy Glass UI: clickable party and raid frames) the rows and their header (out of combat; in one, after it)
    partyCards(function(card) card.eligible=false card:Hide() end)
    if P.header then F.clicks.config(P.header,nil) end
end})
