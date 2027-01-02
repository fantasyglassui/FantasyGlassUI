local F=_G.FantasyGlassUI17   -- (17.0: three core folders) its own table, not the core add-on's private one
if not F then return end
-- (17.0 in Fantasy Glass UI: boss and arena frames) 17.0's own frames for boss1-5 and arena1-5, in place of 16.x's and the
-- game's. Each is a secure unit button (a click targets it; an arena enemy's right-click sets focus, as 16.x did), made,
-- placed and given its attributes out of combat only, and shown by the game's unit watch whenever its unit exists, so it
-- comes and goes in a fight by itself. Inside is a 17.0 unit card (Units.card), drawn by 17.0's own code and art: a
-- hidden (secret) amount goes to its StatusBar fills (Vitality.lua). They stack down the right side, one column, where
-- 16.x's stood. bossFrames and arenaFrames (Layout) turn each set on; the core puts the game's frames away while they
-- show (ns.REPLACED17, FantasyGlassUI/Remaster17.lua). A change asked for in a fight waits for it to end.
-- (boss and arena casts) With opponentCasts on, each frame has 17.0's cast line under it (Encounter.lua E.fitCast), and
-- the rows make room for it. When both sets are on, the arena column stands one column in from the bosses', so the two
-- never share a spot.
local R,C,L=F.runtime,F.client,F.layout
local O={buttons={},order={},tokens={},readers={},on={}}
F.opponents=O
-- (17.0 in Fantasy Glass UI: colour vision) a meaning colour for colorVision (Style.lua); the call site's own colour without it
local function meaning(kind,key,v,typical) local m=F.style and F.style.meaning if m then return m(kind,key,v,typical) end return typical end
local kinds={{kind="boss",setting="bossFrames",name="Boss"},{kind="arena",setting="arenaFrames",name="Arena"}}
for _,k in ipairs(kinds) do
    for i=1,5 do
        local unit=k.kind..i
        O.order[#O.order+1]={unit=unit,kind=k,index=i}
        O.tokens[unit]=k
        O.readers[unit]=function() O.update(unit) end
    end
end
-- A fight, or no way to tell: nothing protected is touched.
local function locked() return C.get(InCombatLockdown)~=false end
-- Whether a set shows: the HUD is up (and not in safe mode) and its setting is on.
function O.wanted(setting)
    local v=F.current
    return O.active==true and not F.safe and type(v)=="table" and v.hud==true and v[setting]==true
end
-- One column down the right side, where 16.x's boss and arena frames stood. Rows are 17.0's group rows.
-- (one Move for everything) opponentDX/opponentDY (Move mode) move the column, held on the screen (sw, sh: its size).
function O.geometry(v,sw,sh)
    local base,line=L.groupMetrics(v)
    local w=v.font>=150 and 300 or 260
    local edge=v.edge or 12
    local cast=v.opponentCasts==true and line or 0
    local step=base+cast+8
    step=step+O.auraRow(v,line)      -- (17.0 in Fantasy Glass UI: boss debuffs) room for the icon row under each frame
    local x,y=-(edge+98),180
    local dx,dy=v.opponentDX or 0,v.opponentDY or 0
    if dx~=0 or dy~=0 then
        sw=sw or UIParent:GetWidth()
        sh=sh or UIParent:GetHeight()
        local wide=(v.bossFrames==true and v.arenaFrames==true) and 2*w+12 or w
        x=x+L.hold(dx,sw+x-wide,wide,sw)
        y=y-L.hold(dy,sh/2-y,5*step-8,sh)
    end
    return w,base,step,x,y,cast
end
-- (17.0 in Fantasy Glass UI: boss debuffs) The debuff choice for a set (Off, Mine, Group), and the room its icon row
-- takes under each frame (Gameplay/BossAuras.lua): one group line when either set shows a row.
function O.auraMode(v,kind)
    local mode=type(v)=="table" and v[kind=="arena" and "arenaAuras" or "bossAuras"]
    if (mode=="Mine" or mode=="Group") and v[kind=="arena" and "arenaFrames" or "bossFrames"]==true then return mode end
    return "Off"
end
function O.auraRow(v,line)
    if O.auraMode(v,"boss")=="Off" and O.auraMode(v,"arena")=="Off" then return 0 end
    return line
end
-- (end boss debuffs)
-- The column a set stands in: the arena one moves in when the boss frames are on too.
function O.column(kind,v,w)
    local x=select(4,O.geometry(v))
    if kind=="arena" and v.bossFrames==true then return x-w-12 end
    return x
end
-- (boss and arena casts) 17.0's cast line for one opponent: readable casts as 17.0's own meter, hidden (secret) ones
-- through its StatusBar (Encounter.lua), observed again while they run; nothing is worked out from a hidden value.
function O.cast(unit)
    local b=O.buttons[unit]
    local k=O.tokens[unit]
    local p=b and b.card and b.card.cast
    if not p then return end
    local E=F.encounter
    E.clearMeter(p)
    local v=F.current
    if not k or not O.on[k.setting] or type(v)~="table" or v.opponentCasts~=true or not b.card:IsShown() then return end
    local state=E.observeCast(unit)
    local secret=(not state or not state.finish) and E.hiddenCast(unit) or nil
    if not state and not secret then return end
    p:Show()
    local function draw()
        if state then E.drawMeter(p,v,state,C.number(GetTime),nil) end
        if secret then E.drawSecret(p,state,secret) end
        if p:IsShown() then E.kickMark(p,v,state,unit) end     -- (17.0 in Fantasy Glass UI: the interrupt mark)
    end
    draw()
    if not p:IsShown() then return end
    local serial,elapsed,finish=p.generation,0,state and state.finish
    p:SetScript("OnUpdate",function(_,dt)
        if p.generation~=serial then return end
        if secret and secret.timed and p.secretBar then
            local now=C.number(GetTime)
            if now then pcall(p.secretBar.SetValue,p.secretBar,now*1000) end
        end
        elapsed=elapsed+dt
        if elapsed>=(finish and .08 or .25) then
            elapsed=0
            if not finish then O.cast(unit) else draw() end
        end
    end)
end
function O.update(unit)
    local b=O.buttons[unit]
    local k=O.tokens[unit]
    if not b or not k or not O.on[k.setting] then return end
    local f=b.card
    if C.get(UnitExists,unit)~=true then
        f:Hide()
        f.portraitDirty=true
        if f.cast then F.encounter.clearMeter(f.cast) end
        if f.pvp then f.pvp:Hide() end
        return
    end
    F.units.draw(f,F.units.read(unit),unit)
    O.cast(unit)
    O.details(unit)
    if F.bossAuras then F.bossAuras.draw(unit) end   -- (17.0 in Fantasy Glass UI: boss debuffs)
end
-- (17.0 in Fantasy Glass UI: arena details) With arenaDetails on (off by default), each arena frame has a small strip
-- at its left: the enemy's spec icon (GetArenaOpponentSpec, GetSpecializationInfoByID), their PvP trinket (the game's
-- C_PvP.GetArenaCrowdControlInfo: bright when ready, grey with the game's swipe when used), and diminishing returns
-- for crowd control on them (C_SpellDiminish and UNIT_SPELL_DIMINISH_CATEGORY_STATE_UPDATED: stun, incapacitate,
-- disorient, silence, root; an immune one in red). Each part only where the client has its API. The strip is a plain
-- frame on the 17.0 card, never protected, so it changes in a fight too. A secret spec, icon or DR timing goes straight
-- to the texture and the game's cooldown swipe; a secret trinket timing shows nothing rather than a guess.
-- Information only: nothing is cast or pressed.
O.dr={}
O.diminishing={{"Stun",2,"Interface\\Icons\\Ability_Rogue_KidneyShot"},{"Incapacitate",4,"Interface\\Icons\\Spell_Nature_Polymorph"},
    {"Disorient",5,"Interface\\Icons\\Spell_Shadow_Possession"},{"Silence",6,"Interface\\Icons\\Spell_Shadow_ImpPhaseShift"},
    {"Root",0,"Interface\\Icons\\Spell_Nature_StrangleVines"}}
local function detailsOn()
    local v=F.current
    return type(v)=="table" and v.arenaDetails==true and O.on.arenaFrames==true
end
local function drApi()
    local api=rawget(_G,"C_SpellDiminish")
    if type(api)~="table" or C.hidden(api) then return end
    local supported=C.method(api,"IsSystemSupported")
    if supported and C.get(supported)~=true then return end
    return api
end
local function enumCategory(name) return Enum.SpellDiminishCategory[name] end
local function categoryOf(d)
    local n=C.get(enumCategory,d[1])
    if F.finite(n) then return n end
    return d[2]
end
local function texture(t,file)
    if not pcall(t.SetTexture,t,file) then return false end
    return true
end
local function swipe(parent,over,unit,done)
    local cd=CreateFrame("Cooldown",nil,parent)
    cd:SetAllPoints(over)
    cd:EnableMouse(false)
    pcall(cd.SetDrawEdge,cd,false)
    pcall(cd.SetSwipeColor,cd,0,0,0,.65)
    cd:SetScript("OnCooldownDone",function() done(unit) end)
    cd:Hide()
    return cd
end
-- (17.0 in Fantasy Glass UI: icon tooltips) The game's tooltip on a small icon: a plain child frame that takes the
-- mouse's motion only, never its clicks (SetMouseClickEnabled false), so a click still goes to what is under it; the
-- icons stand outside the secure button's rectangle anyway (below it, or left of it). A client without the two calls:
-- no mouse at all, no tooltip. The tooltip writers get the game's values as they are (a secret one too), in a pcall.
local function tooltip() local t=rawget(_G,"GameTooltip") if type(t)=="table" then return t end end
function O.untip()
    local t=tooltip()
    if t and t.Hide then pcall(t.Hide,t) end
end
function O.hover(f,enter)
    local click,motion=f.SetMouseClickEnabled,f.SetMouseMotionEnabled
    if type(click)~="function" or type(motion)~="function" or not pcall(click,f,false) or not pcall(motion,f,true) then
        pcall(f.EnableMouse,f,false)
        return false
    end
    f:SetScript("OnEnter",enter)
    f:SetScript("OnLeave",O.untip)
    return true
end
-- Opens the tooltip on f; fill(t) writes it and returns true, or false to show nothing.
function O.tip(f,fill)
    local t=tooltip()
    if not t then return end
    local ok,shown=pcall(function()
        t:SetOwner(f,"ANCHOR_BOTTOMRIGHT")
        return fill(t)
    end)
    if ok and shown then pcall(t.Show,t) else O.untip() end
end
local function specTip(hit)
    local id=hit.icon.specID
    local info=rawget(_G,"GetSpecializationInfoByID")
    if id==nil or type(info)~="function" then return end
    O.tip(hit,function(t)
        local _,name,description=info(id)
        if not C.hidden(name) and type(name)~="string" then return false end
        t:SetText(name)
        if C.hidden(description) or type(description)=="string" then t:AddLine(description,1,1,1,true) end
        return true
    end)
end
local function trinketTip(hit)
    local spell=hit.icon.spell
    if spell==nil then return end
    O.tip(hit,function(t) t:SetSpellByID(spell) return true end)
end
local function drTip(hit)
    local t0=hit.icon
    local entry,slot=t0.entry,t0.slot
    if not entry or not slot then return end
    O.tip(hit,function(t)
        local api=drApi()
        local getInfo=api and C.method(api,"GetSpellDiminishCategoryInfo")
        local data=getInfo and C.get(getInfo,categoryOf(O.diminishing[slot]))
        local name
        if type(data)=="table" then
            local ok,n=pcall(function() return data.name end)
            if ok and (C.hidden(n) or F.clean(n,64)) then name=n end
        end
        t:SetText(name or F.T(O.diminishing[slot][1]))
        local immune=entry.immune
        if not C.hidden(immune) then
            t:AddLine(F.T(immune==true and "Immune" or "Diminished: the next one is shorter"),1,1,1,true)
        end
        return true
    end)
end
local function hit(p,t,enter)
    local h=CreateFrame("Frame",nil,p)
    h:SetAllPoints(t)
    h.icon=t
    t.hit=h
    if not O.hover(h,enter) then t.hit=nil h:Hide() return end
    h:Hide()
end
-- Each hover area shows with its icon (O.details and the samples call it after drawing).
local function hits(p)
    for _,t in ipairs({p.spec,p.trinket,unpack(p.dr)}) do
        if t.hit then t.hit:SetShown(t:IsShown() and not p.sample) end
    end
end
-- (end icon tooltips)
local function strip(f,unit)
    local p=CreateFrame("Frame",nil,f)
    p:EnableMouse(false)
    p.spec=p:CreateTexture(nil,"ARTWORK")
    p.trinket=p:CreateTexture(nil,"ARTWORK")
    p.trinket.cd=swipe(p,p.trinket,unit,O.details)
    p.dr={}
    for i=1,#O.diminishing do
        local t=p:CreateTexture(nil,"ARTWORK")
        t:SetTexCoord(.08,.92,.08,.92)
        t.cd=swipe(p,t,unit,function(u)
            if not u then return end
            local list=O.dr[u]
            if list then list[i]=nil end
            O.details(u)
        end)
        t:Hide()
        p.dr[i]=t
        hit(p,t,drTip)                                    -- (17.0 in Fantasy Glass UI: icon tooltips)
    end
    for _,t in ipairs({p.spec,p.trinket}) do t:SetTexCoord(.08,.92,.08,.92) t:Hide() end
    hit(p,p.spec,specTip) hit(p,p.trinket,trinketTip)    -- (17.0 in Fantasy Glass UI: icon tooltips)
    f.pvp=p
    return p
end
local function spec(t,index)
    local find,info=rawget(_G,"GetArenaOpponentSpec"),rawget(_G,"GetSpecializationInfoByID")
    if type(find)~="function" or type(info)~="function" then return t:Hide() end
    local ok,id=pcall(find,index)
    if not ok or not C.hidden(id) and not (F.finite(id) and id>0) then return t:Hide() end
    local okInfo,_,_,_,icon=pcall(info,id)
    if not okInfo or not C.hidden(icon) and not icon or not texture(t,icon) then return t:Hide() end
    t.specID=id                                          -- (17.0 in Fantasy Glass UI: icon tooltips) as the game gave it
    t:Show()
end
local function count(...) return select("#",...),... end
local function trinket(t,unit)
    local get=C.method(rawget(_G,"C_PvP"),"GetArenaCrowdControlInfo")
    local n,ok,a,b,c,d
    if get then n,ok,a,b,c,d=count(pcall(get,unit)) end
    if not ok then t.cd:Hide() return t:Hide() end
    local spell,start,duration=a,b,c
    if n>=5 then start,duration=c,d end                          -- (spellID, itemID, start, duration on some clients)
    if not C.hidden(spell) and not F.finite(spell) or C.hidden(start) or C.hidden(duration)
        or not F.finite(start) or not F.finite(duration) then
        t.cd:Hide()
        return t:Hide()
    end
    local fn=C.method(rawget(_G,"C_Spell"),"GetSpellTexture")
    local okIcon,icon=false,nil
    if fn then okIcon,icon=pcall(fn,spell) end
    if not okIcon or not C.hidden(icon) and not icon then icon="Interface\\Icons\\INV_Jewelry_TrinketPVP_01" end
    if not texture(t,icon) then t.cd:Hide() return t:Hide() end
    t.spell=spell                                        -- (17.0 in Fantasy Glass UI: icon tooltips) as the game gave it
    local now=C.number(GetTime)
    local used=start>0 and duration>0 and now and now<(start+duration)/1000
    t:SetDesaturated(used and true or false)
    if used then
        t:SetVertexColor(.7,.7,.7)
        if t.start~=start or t.duration~=duration then
            t.start,t.duration=start,duration
            pcall(t.cd.SetCooldown,t.cd,start/1000,duration/1000)
        end
        t.cd:Show()
    else
        t:SetVertexColor(1,1,1)
        t.start,t.duration=nil,nil
        t.cd:Hide()
    end
    t:Show()
end
local immuneColour,halfColour={1,.35,.3},{1,.82,.35}
local function diminished(t,entry,category)
    if not entry then
        t.entry=nil
        t.cd:Hide()
        return t:Hide()
    end
    if t.entry==entry then return end
    t.entry=entry
    local api=drApi()
    local getInfo=api and C.method(api,"GetSpellDiminishCategoryInfo")
    local data=getInfo and C.get(getInfo,category)
    local okIcon,icon=false,nil
    if type(data)=="table" then okIcon,icon=pcall(function() return data.icon end) end
    if not okIcon or not C.hidden(icon) and not icon or not texture(t,icon) then texture(t,O.diminishing[t.slot or 1][3]) end
    local immune=entry.immune
    -- (17.0 in Fantasy Glass UI: colour vision) immune and halved, in the colour vision's urgent and caution colours
    local full,half=meaning("warning","urgent",nil,immuneColour),meaning("warning","caution",nil,halfColour)
    if C.hidden(immune) then
        local okColour=type(CreateColor)=="function" and pcall(t.SetVertexColorFromBoolean,t,immune,
            CreateColor(full[1],full[2],full[3],1),CreateColor(half[1],half[2],half[3],1))
        if not okColour then t:SetVertexColor(1,1,1) end
    elseif immune==true then t:SetVertexColor(unpack(full))
    else t:SetVertexColor(unpack(half)) end
    if pcall(t.cd.SetCooldown,t.cd,entry.start,entry.duration) then t.cd:Show() else t.cd:Hide() end
    t:Show()
end
local function lay(p,f)
    local h=f:GetHeight()
    local s=math.max(12,math.floor((h-2)/2))
    p:ClearAllPoints()
    p:SetPoint("TOPRIGHT",f,"TOPLEFT",-4,0)
    p:SetSize(6*s+10,h)
    L.place(p.spec,p,5*s+10,0) p.spec:SetSize(s,s)
    L.place(p.trinket,p,5*s+10,s+2) p.trinket:SetSize(s,s)
    local x=5*s+8
    for _,t in ipairs(p.dr) do                                   -- (the shown ones side by side, nearest the card)
        t:SetSize(s,s)
        if t:IsShown() then
            x=x-s-2
            L.place(t,p,x,0)
        end
    end
end
-- Draws one arena frame's strip from what the game says now. Out of the way when the setting is off.
function O.details(unit)
    local b=O.buttons[unit]
    local k=O.tokens[unit]
    if not b or not k or k.kind~="arena" then return end
    local f=b.card
    if not detailsOn() or not f:IsShown() or C.get(UnitExists,unit)~=true then
        if f.pvp then f.pvp:Hide() end
        return
    end
    local p=f.pvp or strip(f,unit)
    p.dr.unit=unit
    spec(p.spec,tonumber(unit:match("%d+$")))
    trinket(p.trinket,unit)
    local list=drApi() and O.dr[unit] or {}
    for i,t in ipairs(p.dr) do
        t.slot=i
        diminished(t,list[i],categoryOf(O.diminishing[i]))
    end
    lay(p,f)
    p.sample=nil
    hits(p)                                              -- (17.0 in Fantasy Glass UI: icon tooltips)
    p:Show()
end
-- (17.0 in Fantasy Glass UI: designer cues and test mode) The strip on a sample arena row (the designer's preview and
-- /fgui preview frames): a sample spec, a ready trinket and two DR icons (one halved, one immune), drawn with the live
-- strip's own parts, only while arenaDetails is on. No game data is read; the sample has no tooltips.
O.sampleArt={spec="Interface\\Icons\\Spell_Frost_FrostBolt02",trinket="Interface\\Icons\\INV_Jewelry_TrinketPVP_01"}
function O.detailsSample(f,v)
    if type(v)~="table" or v.arenaDetails~=true or v.arenaFrames~=true then
        if f.pvp then f.pvp:Hide() end
        return false
    end
    local p=f.pvp or strip(f)
    p.sample=true
    texture(p.spec,O.sampleArt.spec) p.spec:Show()
    texture(p.trinket,O.sampleArt.trinket)
    p.trinket:SetDesaturated(false) p.trinket:SetVertexColor(1,1,1) p.trinket.cd:Hide() p.trinket:Show()
    local full,half=meaning("warning","urgent",v,immuneColour),meaning("warning","caution",v,halfColour)
    for i,t in ipairs(p.dr) do
        t.entry=nil
        t.cd:Hide()
        if i==1 or i==4 then
            texture(t,O.diminishing[i][3])
            t:SetVertexColor(unpack(i==4 and full or half))
            t:Show()
        else t:Hide() end
    end
    lay(p,f)
    hits(p)
    p:Show()
    return true
end
-- (end designer cues and test mode)
-- The game's report of one crowd control category on an enemy. A secret category cannot be placed: left out.
function O.diminish(unit,info)
    if C.hidden(unit) or not O.tokens[unit] or O.tokens[unit].kind~="arena" or not detailsOn() or not drApi() then return end
    if C.hidden(info) or type(info)~="table" then return end
    local ok,category,start,duration,immune=pcall(function() return info.category,info.startTime,info.duration,info.isImmune end)
    if not ok or C.hidden(category) or not F.finite(category) then return end
    local slot
    for i,d in ipairs(O.diminishing) do if categoryOf(d)==category then slot=i end end
    if not slot then return end
    local list=O.dr[unit] or {}
    O.dr[unit]=list
    local plain=not C.hidden(start) and not C.hidden(duration) and F.finite(start) and F.finite(duration)
    local now=C.number(GetTime)
    if plain and (duration<=0 or now and start+duration<=now) then list[slot]=nil     -- (reset)
    else list[slot]={start=start,duration=duration,immune=immune} end
    O.details(unit)
end
local function arenaDetails()
    for i=1,5 do O.details("arena"..i) end
end
local function tip(self)
    local t=rawget(_G,"GameTooltip")
    if type(t)~="table" or not self.unit17 then return end
    pcall(function()
        if type(GameTooltip_SetDefaultAnchor)=="function" then GameTooltip_SetDefaultAnchor(t,self) else t:SetOwner(self,"ANCHOR_LEFT") end
        t:SetUnit(self.unit17)
        t:Show()
    end)
end
local function untip()
    local t=rawget(_G,"GameTooltip")
    if type(t)=="table" and t.Hide then pcall(t.Hide,t) end
end
-- Out of combat only (the caller checks).
local function build()
    if O.built then return true end
    for _,e in ipairs(O.order) do
        local b=CreateFrame("Button","FantasyGlassUI17"..e.kind.name..e.index,UIParent,"SecureUnitButtonTemplate")
        b.unit17=e.unit
        b:SetAttribute("unit",e.unit)
        b:SetAttribute("*type1","target")
        b:SetAttribute("*type2",e.kind.kind=="arena" and "focus" or "togglemenu")
        b:RegisterForClicks("AnyUp")
        b:SetSize(260,48)
        b:Hide()
        local f=F.units.card(b)
        f:EnableMouse(false)
        L.place(f,b,0,0)
        b.card=f
        local unit=e.unit
        b:HookScript("OnShow",function() O.update(unit) end)
        b:SetScript("OnEnter",tip)
        b:SetScript("OnLeave",untip)
        O.buttons[unit]=b
    end
    O.built=true
    return true
end
-- Waits for the end of a fight with its own frame, so a stop asked for in one (safe mode, the HUD off) still lands.
local function wait()
    if not O.waiter then
        O.waiter=CreateFrame("Frame")
        O.waiter:SetScript("OnEvent",function(self)
            self:UnregisterEvent("PLAYER_REGEN_ENABLED")
            if O.dirty then F.try("Opponents","refresh",O.sync) end
        end)
    end
    O.waiter:RegisterEvent("PLAYER_REGEN_ENABLED")
end
-- Puts each set up or down as the settings say. Out of combat; in one, it is done when the fight ends.
function O.sync()
    local want={}
    local any=false
    for _,k in ipairs(kinds) do
        want[k.setting]=O.wanted(k.setting)
        any=any or want[k.setting]
    end
    if not O.built and not any then O.on={} return true end
    if locked() then O.dirty=true wait() return false end
    O.dirty=nil
    if not build() then return false end
    local v=F.current
    local w,h,step,_,y,line=O.geometry(v)
    local style=F.style.forView(v)
    for _,e in ipairs(O.order) do
        local b=O.buttons[e.unit]
        if want[e.kind.setting] then
            b:ClearAllPoints()
            b:SetPoint("TOPRIGHT",UIParent,"RIGHT",O.column(e.kind.kind,v,w),y-(e.index-1)*step)
            b:SetSize(w,h)
            F.units.format(b.card,v,w,h,true,true,nil,nil,style)
            if line>0 then F.encounter.fitCast(b.card,w,line,h)
            elseif b.card.cast then F.encounter.clearMeter(b.card.cast) end
            if F.bossAuras then F.bossAuras.fit(b.card,e.unit,v,w,h+line) end   -- (17.0 in Fantasy Glass UI: boss debuffs)
            b.card.portraitDirty=true
            if not b.watched then RegisterUnitWatch(b) b.watched=true end
        else
            if b.watched then UnregisterUnitWatch(b) b.watched=nil end
            if b.card.cast then F.encounter.clearMeter(b.card.cast) end
            if F.bossAuras then F.bossAuras.fit(b.card,e.unit,nil) end   -- (17.0 in Fantasy Glass UI: boss debuffs)
            b:Hide()
        end
    end
    O.on=want
    for _,e in ipairs(O.order) do O.update(e.unit) end
    return true
end
local function refresh(kind)
    for _,e in ipairs(O.order) do
        if not kind or e.kind.kind==kind then O.update(e.unit) end
    end
end
local function start(o)
    O.active=true
    for _,ev in ipairs({"@settings","UI_SCALE_CHANGED","DISPLAY_SIZE_CHANGED"}) do R.on(o,ev,O.sync) end
    R.on(o,"PLAYER_ENTERING_WORLD",function() O.dr={} O.sync() end)
    R.on(o,"INSTANCE_ENCOUNTER_ENGAGE_UNIT",function() refresh("boss") end)
    R.on(o,"ARENA_OPPONENT_UPDATE",function(_,u,reason)
        -- (arena details) a new enemy starts clean; a seen one has its trinket asked for (the game answers with an event)
        if not C.hidden(u) and O.tokens[u] then
            if not C.hidden(reason) and (reason=="cleared" or reason=="destroyed") then O.dr[u]=nil
            elseif detailsOn() then
                local ask=C.method(rawget(_G,"C_PvP"),"RequestCrowdControlSpell")
                if ask then pcall(ask,u) end
            end
        end
        refresh("arena")
    end)
    R.on(o,"ARENA_PREP_OPPONENT_SPECIALIZATIONS",arenaDetails)
    for _,ev in ipairs({"ARENA_COOLDOWNS_UPDATE","ARENA_CROWD_CONTROL_SPELL_UPDATE"}) do
        R.on(o,ev,function(_,u) if not C.hidden(u) and O.tokens[u] then O.details(u) end end)
    end
    R.on(o,"UNIT_SPELL_DIMINISH_CATEGORY_STATE_UPDATED",function(_,u,info) O.diminish(u,info) end)
    R.on(o,"UNIT_TARGETABLE_CHANGED",function(_,u) if not C.hidden(u) and O.tokens[u] then O.update(u) end end)
    for _,event in ipairs({"UNIT_HEALTH","UNIT_MAXHEALTH","UNIT_POWER_UPDATE","UNIT_MAXPOWER","UNIT_CONNECTION","UNIT_NAME_UPDATE",
        "UNIT_PORTRAIT_UPDATE","UNIT_MODEL_CHANGED","UNIT_DISPLAYPOWER","UNIT_FLAGS","UNIT_ABSORB_AMOUNT_CHANGED"}) do
        R.on(o,event,function(ev,u)
            if C.hidden(u) or not O.tokens[u] then return end
            local b=O.buttons[u]
            if ev=="UNIT_NAME_UPDATE" or ev=="UNIT_PORTRAIT_UPDATE" or ev=="UNIT_MODEL_CHANGED" then
                if b then b.card.portraitDirty=true end
                O.update(u)
            elseif not R.schedule(o,u,1,O.readers[u]) then O.update(u) end
        end,(event=="UNIT_HEALTH" or event=="UNIT_MAXHEALTH" or event=="UNIT_ABSORB_AMOUNT_CHANGED") and O.readers or nil,O.tokens)
    end
    for _,suffix in ipairs({"START","STOP","FAILED","INTERRUPTED","DELAYED","CHANNEL_START","CHANNEL_STOP","CHANNEL_UPDATE","INTERRUPTIBLE","NOT_INTERRUPTIBLE"}) do
        R.on(o,"UNIT_SPELLCAST_"..suffix,function(_,u)
            if not C.hidden(u) and O.tokens[u] then O.cast(u) end
        end)
    end
    if F.bossAuras then F.bossAuras.start(o) end   -- (17.0 in Fantasy Glass UI: boss debuffs) UNIT_AURA for boss1-5, arena1-5
    O.sync()
end
R.register("Opponents",{world=true,wanted=function()
    local v=F.current
    return type(v)=="table" and v.hud==true and (v.bossFrames==true or v.arenaFrames==true)
end,start=start,stop=function()
    O.active=false
    O.sync()
end})
