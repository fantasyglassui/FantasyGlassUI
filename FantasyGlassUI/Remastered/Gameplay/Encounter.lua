local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
local U,C,L,R=F.ui,F.client,F.layout,F.runtime
local E={additional={},castBars={},slots={}}
F.encounter=E
-- (17.0 in Fantasy Glass UI: colour vision) a meaning colour for colorVision (Style.lua); the call site's own colour without it
local function meaning(kind,key,v,typical) local m=F.style and F.style.meaning if m then return m(kind,key,v,typical) end return typical end
local function clean(t)
    t.generation=(t.generation or 0)+1
    t:SetScript("OnUpdate",nil)
    t:Hide()
    t.caption:SetText("")
    t.note:SetText("")
    t.progress:Hide()
    t.marked,t.warning,t.lastNote,t.lastName=nil,nil,nil,nil
    t.delay:Hide()
    if t.secretBar then t.secretBar:Hide() end          -- (17.0 in Fantasy Glass UI: secret cast timing)
    if t.endpoint then t.endpoint:Hide() end
    for _,tick in ipairs(t.dividers or {}) do tick:Hide() end
    for _,mark in ipairs(t.marks) do mark:Hide() end
    if t.kick then t.kick:Hide() end                    -- (17.0 in Fantasy Glass UI: the interrupt mark)
    t.kickWant,t.kickAt=nil,nil
    if E.kickPanels then E.kickPanels[t]=nil end
end
function E.stop()
    F.readouts.stop()
    F.actionReadout.stop()
    for _,t in pairs(E.castBars) do clean(t) end
    for _,card in ipairs(E.additional) do
        if card.cast then clean(card.cast) end
        card:Hide()
    end
    for _,b in ipairs(E.slots) do F.actionReadout.clear(b) b.number:SetText("") b:Hide() end
    E.tokens,E.plan={},nil
end
local function castPanel(parent)
    local p=U.box(parent,nil,nil,320,36)
    p:EnableMouse(false)
    p.base=U.rect(p,0,0,320,36,{.065,.075,.115})
    p.caption=U.label(p,7,0,200,31,"","body")
    p.note=U.label(p,208,0,104,31,"","value",{1,.87,.55},"RIGHT")
    p.progress=U.rect(p,0,32,1,3,{.6,.83,1},"ARTWORK")
    E.track(p)
    clean(p)
    return p
end
local function castState(unit)
    for i=1,2 do
        local fn
        if i==1 then fn=UnitCastingInfo else fn=UnitChannelInfo end
        if type(fn)=="function" then
            local ok,name,_,_,startMS,endMS,_,seven,eight,nine=pcall(fn,unit)
            if ok and not C.hidden(name) and F.clean(name,128) then
                local blocked
                if i==1 then blocked=eight else blocked=seven end
                local state={name=name,channel=i==2,flag="?"}
                local spell
                if i==1 then spell=nine else spell=eight end
                if not C.hidden(spell) and F.finite(spell) and spell%1==0 and spell>0 and spell<=2147483647 then state.id=spell end
                if not C.hidden(blocked) and type(blocked)=="boolean" then
                    state.flag=blocked and "Locked" or "Open"
                end
                if not C.hidden(startMS) and not C.hidden(endMS) and F.finite(startMS)
                    and F.finite(endMS) and endMS>startMS and C.number(GetTime) then
                    state.start,state.finish=startMS/1000,endMS/1000
                end
                return state
            end
        end
    end
end
E.observeCast=castState
-- (17.0 in Fantasy Glass UI: secret cast timing) On WoW Forever a cast's name and times can be secret values.
-- castState (which other readers share) then sees no cast or no timing. This reads the cast as it is, for the
-- live bar alone: the name goes to the caption as it is and the times to a StatusBar, as 16.x's cast bars do.
-- Nothing is compared or counted on a hidden part; the cast is observed afresh four times a second.
local function hiddenCast(unit)
    for i=1,2 do
        local fn
        if i==1 then fn=UnitCastingInfo else fn=UnitChannelInfo end
        if type(fn)=="function" then
            local ok,name,_,_,startMS,endMS=pcall(fn,unit)
            if ok then
                local hidName,hidStart,hidEnd=C.hidden(name),C.hidden(startMS),C.hidden(endMS)
                if hidName or F.clean(name,128) then
                    if not hidName and not hidStart and not hidEnd then return end
                    local timed=(hidStart or F.finite(startMS)) and (hidEnd or F.finite(endMS))
                    return {name=name,hiddenName=hidName,channel=i==2,start=startMS,finish=endMS,timed=timed}
                end
            end
        end
    end
end
function E.secretBar(p)
    if not p.secretBar then
        local bar=CreateFrame("StatusBar",nil,p)
        bar:SetFrameLevel(p:GetFrameLevel()+1)
        bar:EnableMouse(false)
        bar:SetMinMaxValues(0,1)
        bar:SetValue(0)
        bar:Hide()
        p.secretBar=bar
    end
    local bar,h,w=p.secretBar,p:GetHeight(),p:GetWidth()
    local height=p.trackHeight or 2
    L.place(bar,p,0,h-height)
    bar:SetSize(math.max(1,w),height)
    local colour=p.accent or {1,1,1}
    if p.textured then
        bar:SetStatusBarTexture(p.progressFile)
        bar:SetStatusBarColor(1,1,1,1)
    else
        bar:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
        bar:SetStatusBarColor(colour[1],colour[2],colour[3],1)
    end
    return bar
end
function E.drawSecret(p,state,secret)
    if secret.hiddenName then
        if not pcall(function() p.caption:SetFormattedText(secret.channel and "» %s" or "%s",secret.name) end) then
            pcall(p.caption.SetText,p.caption,secret.name)
        end
        p.note:SetText("")
        p.lastName=true
    elseif not state then return end
    if not secret.timed then return end
    local bar=E.secretBar(p)
    local now=C.number(GetTime)
    if now and pcall(function() bar:SetMinMaxValues(secret.start,secret.finish) bar:SetValue(now*1000) end) then
        bar:Show()
        p.progress:Hide()
    else bar:Hide() end
end
-- The same reader feeds the live bars and the outside-combat inspector.
-- This is an observed network delay, never a suggested keypress time.
function E.latency()
    if type(GetNetStats)~="function" then return end
    local n=C.number(function() return select(4,GetNetStats()) end)
    if n and n>0 and n<=10000 then return n end
end
function E.meter(state,now,v,latency)
    local flag=state.flag or "?"
    if v.castState=="Short" then flag=({Open="O",Locked="L"})[flag] or "?"
    elseif v.castState=="Off" then flag="" else flag=F.T(flag) end
    if not state.finish then return flag end
    if not F.finite(now) or now<state.start or now>=state.finish then return end
    local span=state.finish-state.start
    local left=state.finish-now
    local draining=v.castFlow=="Remaining" or v.castFlow=="Natural" and state.channel
    local ratio=draining and left/span or 1-left/span
    local warn=v.castCue>0 and left<=v.castCue
    local text=""
    if v.castTime=="Percent" then text=math.ceil(100*left/span).."%"
    elseif v.castTime~="Off" then text=string.format("%.1f s",v.castTime=="Elapsed" and now-state.start or left) end
    local note=flag..(flag~="" and text~="" and "   " or "")..text
    local zone
    if v.castLatency and F.finite(latency) and latency>0 and latency<span*1000 then zone=latency/(span*1000) end
    return (warn and "! " or "")..note,ratio,warn,zone,draining
end
function E.track(p)
    p.marks={}
    for i=1,3 do p.marks[i]=U.rect(p,0,0,2,6,{.92,.97,1},"OVERLAY") end
    p.delay=U.rect(p,0,0,1,5,{1,.64,.19},"OVERLAY")
end
-- Configure once per layout. Moving the fill crops its texture rather than
-- squeezing the artwork into the remaining space on every frame.
function E.surface(p,v,s)
    local h,w=p:GetHeight(),p:GetWidth()
    local compact=h<32
    local tall=h>43
    local height=compact and 2 or v.castWeight=="Bold" and (tall and 13 or 8)
        or v.castWeight=="Regular" and (tall and 9 or 5) or tall and 6 or 3
    p.trackHeight=height
    p.caption:SetHeight(h-height) p.note:SetHeight(h-height)
    L.place(p.progress,p,0,h-height) p.progress:SetHeight(height)
    p.progress:SetTexCoord(0,1,0,1) p.progress:SetVertexColor(1,1,1,1)
    p.textured,p.segmented,p.markEnd,p.warning=false,false,v.castEdge,nil
    if s.rims and v.castSurface=="Family" and not compact then
        local asset="Interface\\AddOns\\FantasyGlassUI\\CastTracks\\"..v.design:lower():gsub(" ","_")
        p.textured=p.progress:SetTexture(asset)~=false
        p.progressFile=asset                             -- (17.0 in Fantasy Glass UI: the look of a hidden cast's bar)
    elseif v.castSurface=="Segmented" and not compact then
        p.segmented=true p.dividers=p.dividers or {}
        for i=1,9 do
            local mark=p.dividers[i] or U.rect(p,0,0,2,1,{.025,.035,.055},"OVERLAY")
            mark:SetHeight(height) L.place(mark,p,math.floor(i*w/10)-1,h-height)
            p.dividers[i]=mark mark:Hide()
        end
    end
    if v.castEdge and not p.endpoint then
        p.endpoint=U.rect(p,0,0,3,4,{1,1,1},"OVERLAY") p.endpoint:Hide()
    end
    for _,mark in ipairs(p.marks) do mark:SetHeight(math.max(6,height)) end
end
function E.drawMeter(p,v,state,now,latency)
    local note,ratio,warn,zone,draining=E.meter(state,now,v,latency)
    if not note then clean(p) return end
    if note~=p.lastNote then p.note:SetText(note) p.lastNote=note end
    if not p.lastName then
        p.caption:SetText((F.warnings.watched(state,v) and "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_1:0|t " or "")..(state.channel and "» " or "")..state.name)
        p.lastName=true
    end
    local w,h=p:GetWidth(),p:GetHeight()
    if not ratio then return end
    p.progress:SetWidth(math.max(1,ratio*w))
    if p.warning~=warn then
        if p.textured then
            -- (17.0 in Fantasy Glass UI: colour vision) running out, in the colour vision's urgent colour
            if warn then local c=meaning("warning","urgent",v,{1,.52,.28}) p.progress:SetVertexColor(c[1],c[2],c[3],1)
            else p.progress:SetVertexColor(1,1,1,1) end
        else U.paint(p.progress,warn and meaning("warning","urgent",v,{1,.46,.25}) or p.accent) end
        p.warning=warn
    end
    if p.textured then p.progress:SetTexCoord(0,math.max(1/w,ratio),0,1) end
    if p.markEnd then
        local size=math.max(4,p.trackHeight)
        p.endpoint:SetHeight(size)
        L.place(p.endpoint,p,math.min(w-3,math.max(0,ratio*w-1)),h-size) p.endpoint:Show()
    end
    p.progress:Show()
    if not p.marked then
        if p.segmented then for _,tick in ipairs(p.dividers) do tick:Show() end end
        p.marked=true
        for i,t in ipairs(p.marks) do
            if v.castTicks=="Quarters" or v.castTicks=="Half" and i==2 then
                L.place(t,p,i*w/4-1,h-math.max(6,p.trackHeight or 6)) t:Show()
            end
        end
        if zone then
            local pixels=math.max(1,w*zone)
            L.place(p.delay,p,draining and 0 or w-pixels,h-5)
            p.delay:SetSize(pixels,5) p.delay:Show()
        end
    end
end
E.clearMeter=clean
-- (17.0 in Fantasy Glass UI: the interrupt mark) With interruptMark on, a cast line whose cast can be interrupted (the
-- notInterruptible flag read as "Open" by castState; an unknown or secret flag is skipped) shows a small mark: the
-- icon of the player's own interrupt, bright when it is ready right now, grey while it cools down. Information only:
-- nothing is cast or pressed. The interrupt is the first spell on the class's list that the spell book says is known
-- (a warlock's is the Felhunter's). Readiness comes from C_Spell.GetSpellCooldown: plain numbers, or, when those are
-- secret, the cooldown's own isActive flag; when neither is readable the mark is left out rather than guessed.
E.interrupts={
    ROGUE={1766,1767,1768,1769},                          -- Kick
    MAGE={2139},                                          -- Counterspell
    WARRIOR={6552,6554,72,1671,1672},                     -- Pummel, Shield Bash
    SHAMAN={57994,8042,8044,8045,8046,10412,10413,10414}, -- Wind Shear; Earth Shock where there is no Wind Shear
    PALADIN={96231},                                      -- Rebuke
    DEATHKNIGHT={47528},                                  -- Mind Freeze
    DRUID={106839,78675,16979},                           -- Skull Bash, Solar Beam, Feral Charge
    HUNTER={147362,187707},                               -- Counter Shot, Muzzle
    MONK={116705},                                        -- Spear Hand Strike
    PRIEST={15487},                                       -- Silence
    DEMONHUNTER={183752},                                 -- Disrupt
    EVOKER={351338},                                      -- Quell
    WARLOCK={119910,132409,19647,19244},                  -- Spell Lock (the Felhunter's, by command or sacrifice)
}
E.kickPanels=setmetatable({},{__mode="k"})
local function petBank() return Enum.SpellBookSpellBank.Pet end
local function knows(id)
    local book=rawget(_G,"C_SpellBook")
    local pet=C.get(petBank)
    for _,name in ipairs({"IsSpellKnownOrInSpellBook","IsSpellKnown","IsSpellInSpellBook"}) do
        local fn=C.method(book,name)
        if fn and (C.get(fn,id)==true or pet~=nil and C.get(fn,id,pet)==true) then return true end
    end
    return false
end
E.knows=knows                                           -- (17.0 in Fantasy Glass UI: group cues) the dispel spells too
-- The player's interrupt spell, or false when none is known. Kept until spells change.
function E.myInterrupt()
    if E.kickID==nil then
        E.kickID=false
        local ok,_,class=pcall(UnitClass,"player")
        if ok and not C.hidden(class) and type(class)=="string" then
            for _,id in ipairs(E.interrupts[class] or {}) do
                if knows(id) then E.kickID=id break end
            end
        end
    end
    return E.kickID
end
local function cooldownParts(cd) return cd.startTime,cd.duration,cd.isActive,cd.isOnGCD,cd.isEnabled end
-- true (ready), false (cooling down) or nil (the game will not say). Nothing secret is compared.
function E.interruptReady(id)
    local get=C.method(rawget(_G,"C_Spell"),"GetSpellCooldown")
    local cd=get and C.get(get,id)
    if type(cd)~="table" then return end
    local ok,start,duration,active,gcd,enabled=pcall(cooldownParts,cd)
    if not ok then return end
    if not C.hidden(enabled) and enabled==false then return false end
    if not C.hidden(gcd) and gcd==true then return true end       -- (only the global cooldown)
    if not C.hidden(start) and not C.hidden(duration) and F.finite(start) and F.finite(duration) then
        return start<=0 or duration<=1.5
    end
    if not C.hidden(active) and type(active)=="boolean" then return not active end
end
local function spellIcon(id)
    local fn=C.method(rawget(_G,"C_Spell"),"GetSpellTexture")
    local icon=fn and C.get(fn,id)
    if icon then return icon end
    return "Interface\\Icons\\INV_Misc_QuestionMark"
end
-- Looked at again at most five times a second while a cast runs, and at once on a cooldown or spell change.
function E.kickMark(p,v,state,unit,now)
    local clock=C.number(GetTime)
    if not now and p.kickAt and clock and clock-p.kickAt<.2 then return end
    p.kickAt=clock
    local want=type(v)=="table" and v.interruptMark==true and type(state)=="table" and state.flag=="Open"
        and C.get(UnitCanAttack,"player",unit)==true
    p.kickWant=want and {unit=unit,state=state} or nil
    E.kickPanels[p]=want or nil
    local id=want and E.myInterrupt()
    local ready
    if id then ready=E.interruptReady(id) end
    E.kickDraw(p,id,ready)
end
-- The mark itself: the spell's icon on the cast line, bright when ready, grey while it cools down; ready nil: hidden.
function E.kickDraw(p,id,ready,icon)
    local k=p.kick
    if ready==nil then
        if k then k:Hide() end
        return
    end
    if not k then
        k=p:CreateTexture(nil,"OVERLAY")
        k:SetTexCoord(.08,.92,.08,.92)
        p.kick=k
    end
    if k.spell~=id then k:SetTexture(icon or spellIcon(id)) k.spell=id end
    local h=p:GetHeight()
    local size=math.max(8,math.min(22,h-(p.trackHeight or 2)-6))
    k:SetSize(size,size)
    L.place(k,p,math.max(0,p:GetWidth()-120-size),math.max(0,math.floor((h-(p.trackHeight or 2)-size)/2)))
    k:SetDesaturated(not ready)
    k:SetAlpha(ready and 1 or .45)
    k:Show()
end
-- (17.0 in Fantasy Glass UI: designer cues and test mode) The mark on a sample cast (the designer's preview and
-- /fgui preview frames) while interruptMark is on: the player's own interrupt's icon when one is known, else a
-- sample one, drawn ready. No cooldown is read.
E.sampleKick="Interface\\Icons\\Ability_Kick"
function E.kickSample(p,v)
    if type(v)~="table" or v.interruptMark~=true then return E.kickDraw(p,nil,nil) end
    local id=E.myInterrupt()
    E.kickDraw(p,id or "sample",true,not id and E.sampleKick or nil)
end
-- A sample cast on a cast line made by E.fitCast: the caption, time and a bar part way through, as a live one looks.
function E.castSample(p,v,name,ratio)
    clean(p)
    local now=C.number(GetTime) or 0
    local span=2.5
    local state={name=name or "Rift Bolt",flag="Open",start=now-span*(ratio or .6),finish=now+span*(1-(ratio or .6))}
    p:Show()
    E.drawMeter(p,v,state,now)
    E.kickSample(p,v)
    return state
end
-- (end designer cues and test mode)
function E.kickRefresh()
    for p in pairs(E.kickPanels) do
        local w=p.kickWant
        if w and p:IsShown() then E.kickMark(p,F.current,w.state,w.unit,true) end
    end
end
function E.refreshCast(unit)
    local v=F.current
    local linked=E.tokens and E.tokens[unit]
    local card=linked and E.additional[linked] or F.units.cards[unit]
    local panel=linked and card.cast or E.castBars[unit]
    if not panel then return end
    clean(panel)
    if linked and not v.linkedCasts then return end
    if not E.plan or not F.units.root:IsShown() or not card or not card:IsShown() then return end
    local serial=panel.generation
    if unit=="target" and not v.cast or unit=="player" and not v.playerCast then return end
    local state=castState(unit)
    -- (17.0 in Fantasy Glass UI: secret cast timing) a cast whose name or times are hidden
    local secret=(not state or not state.finish) and hiddenCast(unit) or nil
    if not state and not secret then return end
    panel:Show()
    local latency=v.castLatency and unit=="player" and state and state.finish and E.latency()
    local function refresh()
        if state then E.drawMeter(panel,v,state,C.number(GetTime),latency) end
        if secret then E.drawSecret(panel,state,secret) end
        if unit~="player" and panel:IsShown() then E.kickMark(panel,v,state,unit) end   -- (the interrupt mark)
    end
    refresh()
    if not panel:IsShown() then return end
    local elapsed=0
    local finish=state and state.finish
    panel:SetScript("OnUpdate",function(_,dt)
        if panel.generation~=serial then return end
        if secret and secret.timed and panel.secretBar then     -- (the game moves the bar; GetTime is readable)
            local now=C.number(GetTime)
            if now then pcall(panel.secretBar.SetValue,panel.secretBar,now*1000) end
        end
        elapsed=elapsed+dt
        if elapsed>=(finish and .08 or .25) then
            elapsed=0
            if not finish then
                -- Unknown timing requires a fresh observation. Never extrapolate from an earlier cast.
                E.refreshCast(unit)
            else refresh() end
        end
    end)
end
function E.opponents()
    local prefix,count="boss",5
    for i=1,5 do
        if C.get(UnitExists,"arena"..i)==true then prefix="arena" break end
    end
    if prefix=="boss" then
        for i=6,8 do if C.get(UnitExists,"boss"..i)==true then count=i end end
    end
    -- (17.0 in Fantasy Glass UI: boss and arena frames) the units that have their own frames (boss1-5, arena1-5) get
    -- no linked row as well; bosses 6-8, which have none, still do
    local v=F.current
    local own=type(v)=="table" and v.hud==true and v[prefix=="arena" and "arenaFrames" or "bossFrames"]==true
    local list={}
    for i=own and 6 or 1,count do list[#list+1]=prefix..i end
    return list
end
local function tokens(mode)
    if mode=="Focus" then return {"focus"} end
    if mode=="Pet" then return {"pet"} end
    if mode=="Target of target" then return {"targettarget"} end
    if mode=="All" then return {"focus","pet","targettarget"} end
    if mode=="Opponents" then return E.plan.opponents or {} end
    return {}
end
local labels={focus="Focus",pet="Pet",targettarget="ToT"}
function E.link(unit)
    local i=E.tokens and E.tokens[unit]
    if not i then return end
    local f=E.additional[i]
    f:Hide()
    if C.get(UnitExists,unit)~=true then
        if f.cast then clean(f.cast) end
        return
    end
    local data=F.units.read(unit)
    data.name=F.T(labels[unit] or unit).."  ·  "..data.name
    F.units.draw(f,data,unit)
    if F.current.linkedCasts then E.refreshCast(unit) end
end
-- (17.0 in Fantasy Glass UI: boss and arena casts) a row's cast line, w by h at (0,row) of its card; the boss and
-- arena frames (Opponents.lua) use it as the linked rows do.
function E.fitCast(f,w,h,row)
    local s=F.style.forView(F.current)
    local p=f.cast or castPanel(f)
    f.cast=p
    clean(p)
    L.place(p,f,0,row)
    p:SetSize(w,h)
    p.base:SetSize(w,h)
    p.caption:SetSize(w-127,h-2)
    L.place(p.note,p,w-116,0)
    p.note:SetSize(108,h-2)
    L.place(p.progress,p,0,h-2)
    p.progress:SetHeight(2)
    F.type.set(p.note,"value",s,{max=15})      -- (17.0 in Fantasy Glass UI: one type system) the time: tabular digits
    F.type.set(p.caption,"body",s,{max=18})
    U.paint(p.base,s.button)
    p.accent=s.accent
    E.surface(p,F.current,s)
    return p
end
local function secondary(f,plan) return E.fitCast(f,plan.span,plan.groupLine,plan.baseRow) end
E.hiddenCast=hiddenCast
function E.links()
    if not E.plan then return end
    local plan=E.plan
    E.tokens={}
    for _,f in ipairs(E.additional) do if f.cast then clean(f.cast) end f:Hide() end
    for i,unit in ipairs(tokens(F.current.links)) do
        local f=E.additional[i] or F.units.card(F.units.root)
        E.additional[i],E.tokens[unit]=f,i
        L.place(f,F.units.root,plan.linkX,plan.linkY+(i-1)*(plan.linkRow+8))
        F.units.format(f,F.current,plan.span,plan.baseRow,false,true)
        if F.current.linkedCasts then secondary(f,plan) end
        E.link(unit)
    end
end
-- A fixed slot monitor has no activation scripts and never claims to mirror a vehicle page.
local function newSlot(parent)
    local b=U.box(parent,nil,nil,40,40)
    b:EnableMouse(false)
    b.surface=U.rect(b,0,0,40,40,{.045,.065,.11})
    b.icon=b:CreateTexture(nil,"ARTWORK")
    b.icon:SetSize(38,26)
    L.place(b.icon,b,1,0)
    b.icon:SetTexCoord(.07,.93,.2,.8)
    b.number=U.label(b,1,25,38,15,"",12,nil,"CENTER")
    b.extra=U.label(b,0,40,40,18,"",12,{.89,.94,1},"CENTER")
    b.foot=U.rect(b,0,40,40,18,{.045,.065,.11})
    b.status=U.label(b,0,0,40,25,"",16,{1,.87,.47},"CENTER")
    return b
end
E.newSlot=newSlot
function E.styleSlot(b,v,s)
    local size=v.barSize
    b:SetSize(size,size)
    b.surface:SetSize(size,size)
    b.icon:SetSize(size-2,size-14)
    b.number:SetWidth(size-2)
    L.place(b.number,b,1,size-15)
    b.extra:SetWidth(size)
    b.foot:SetWidth(size)
    L.place(b.extra,b,0,size)
    L.place(b.foot,b,0,size)
    b.status:SetSize(size,size-15)
    b.tint=s.accent
    if v.cooldownRail~="Off" and not b.rail then b.rail=U.rect(b,2,size-17,1,3,s.accent,"OVERLAY") end
    if b.rail then L.place(b.rail,b,2,size-17) b.rail:Hide() end
    local trim=s.rims and v.wellStyle~="Clean"
    F.art.layer(b,"trim",trim and s.path.."action_ring",0,0,size,size,.88,"OVERLAY")
    F.art.layer(b,"notch",trim and v.wellStyle=="Starcut" and s.path.."star",size-12,0,12,12,.96,"OVERLAY")
    if v.actionDetails then b.extra:Show() b.foot:Show() else b.extra:Hide() b.foot:Hide() end
end
function E.actions()
    if not E.plan or not F.current.buttons then return end
    F.actionReadout.update(E.slots,F.units.root)
end
function E.arrange(plan)
    E.stop()
    E.plan=plan
    local v,s=F.current,F.style.forView(F.current)
    local parent=F.units.root
    for _,unit in ipairs({"player","target"}) do
        local p=E.castBars[unit] or castPanel(parent)
        E.castBars[unit]=p
        if unit=="target" then F.units.cast=p end
        p:SetWidth(plan.span)
        p.base:SetWidth(plan.span)
        L.place(p,parent,unit=="player" and (plan.playerCastX or plan.px) or (plan.targetCastX or plan.tx),unit=="player" and plan.playerY or plan.castY)   -- (one Move for everything: castDX)
        p.caption:SetWidth(plan.span-128)
        L.place(p.note,p,plan.span-116,0)
        F.type.set(p.caption,"body",s,{max=21})   -- (17.0 in Fantasy Glass UI: one type system)
        F.type.set(p.note,"value",s,{max=15})
        U.paint(p.base,s.bg)
        p.accent=s.accent
        E.surface(p,v,s)
        E.refreshCast(unit)
    end
    F.readouts.arrange(plan,s)
    E.links()
    if v.buttons then
        for i=1,12 do
            local b=E.slots[i] or newSlot(parent)
            E.slots[i]=b
            E.styleSlot(b,v,s)
            local x,y=L.slot(plan.bar,i)
            L.place(b,parent,x,plan.actionY+8+y)
            b:Show()
        end
        E.actions()
    end
end
function E.listen(o)
    -- Units.arrange refreshes all visible evidence at combat boundaries.
    R.on(o,"PLAYER_FOCUS_CHANGED",E.links)
    R.on(o,"UNIT_PET",function(...)
        E.kickID=nil                                    -- (the interrupt mark: a warlock's Felhunter came or went)
        E.links(...)
        E.kickRefresh()
    end)
    -- (17.0 in Fantasy Glass UI: the interrupt mark) a cooldown started or ended; spells learned or a spec changed
    R.on(o,"SPELL_UPDATE_COOLDOWN",function() E.kickRefresh() end)
    R.on(o,"SPELLS_CHANGED",function() E.kickID=nil E.kickRefresh() end)
    R.on(o,"UNIT_TARGET",function(_,u) if not C.hidden(u) and u=="target" then E.link("targettarget") end end)
    for _,event in ipairs({"ACTIONBAR_SLOT_CHANGED","ACTIONBAR_UPDATE_USABLE","ACTIONBAR_PAGE_CHANGED","UPDATE_OVERRIDE_ACTIONBAR","UPDATE_VEHICLE_ACTIONBAR","UPDATE_BONUS_ACTIONBAR","UPDATE_BINDINGS","ACTIONBAR_UPDATE_COOLDOWN","SPELL_UPDATE_CHARGES","BAG_UPDATE_DELAYED"}) do
        R.on(o,event,function(ev,slot)
            if F.current.buttons and E.plan then
                if not F.current.actionDetails and (ev=="BAG_UPDATE_DELAYED" or ev=="SPELL_UPDATE_CHARGES" and not F.current.cooldowns) then return end
                if C.hidden(slot) or ev~="ACTIONBAR_SLOT_CHANGED" then slot=nil end
                local first=(F.current.actionPage-1)*12+1
                if F.current.actionSource=="Fixed" and F.finite(slot) and slot~=0 and (slot<first or slot>first+11) then return end
                local remap=ev~="ACTIONBAR_UPDATE_USABLE" and ev~="ACTIONBAR_UPDATE_COOLDOWN"
                if remap then
                    for i,b in ipairs(E.slots) do
                        if not slot or slot==0 or b.observed==slot or not b.observed then
                            F.actionReadout.clear(b)
                            b.number:SetText(F.current.actionSource=="Fixed" and "S"..(first+i-1) or "B"..i)
                        end
                    end
                end
                R.schedule(o,"actions",1,E.actions)
            end
        end)
    end
end
