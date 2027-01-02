-- (17.0 in Fantasy Glass UI: icon tooltips, designer cues, test mode) Three parts, checked in a small stand-in for the game:
-- 1. The boss and arena debuff icons (Gameplay/BossAuras.lua) and the arena details strip (spec, trinket, DR icons in
--    Gameplay/Opponents.lua) show the game's tooltip on hover: GameTooltip:SetUnitDebuffByAuraInstanceID (SetUnitAura by
--    index when the client lacks it), SetSpellByID for the trinket, the spec's name and description for the spec. A
--    secret aura instance ID goes to the client as it is; refused, no tooltip. The icons take the mouse's motion only,
--    never its clicks, and stand outside the secure boss button, so a click still targets the boss.
-- 2. The Unit Frame Designer's previews (FantasyGlassUI_Options/Remastered/Frames.lua) draw the dispel border and aggro
--    edge on sample party and raid members, boss debuff icons under sample boss rows, the arena strip on sample arena
--    rows and the interrupt mark on a sample cast, each only while its setting is on; every tab keeps ten controls.
-- 3. /fgui preview frames (the test mode, FantasyGlassUI_Options/Remastered/TestMode.lua): every 17.0 frame drawn in
--    place with sample units on plain overlay frames; refused in a fight, ended by one, by Escape, Exit and the command
--    again; no secure attribute changes; nothing stays shown after it ends.
unpack=unpack or table.unpack
local n=0
local function test(name,fn) fn(); n=n+1; print('PASS icons17: '..name) end
local function read(path) local f=assert(io.open(path,'rb')) local s=f:read('*a') f:close() return s end

-- A secret: any comparison, sum, join or conversion of it is an error, as in the game.
local smt={}
local function boom() error('secret value used in arithmetic or a comparison',2) end
for _,k in ipairs({'__lt','__le','__add','__sub','__mul','__div','__mod','__pow','__unm','__concat','__len','__tostring','__call'}) do smt[k]=boom end
smt.__index=function() error('secret value indexed',2) end
local function secret(v) return setmetatable({v},smt) end
local function isSecret(v) return getmetatable(v)==smt end
local function plain(v,what) if isSecret(v) then error('a secret value reached '..what,3) end return v end

-- Frames. A protected frame (from a secure template) refuses these in a fight, as the game does.
local combat=false
local PROTECTED={Show=true,Hide=true,SetShown=true,SetPoint=true,ClearAllPoints=true,SetAllPoints=true,SetSize=true,SetWidth=true,
    SetHeight=true,SetParent=true,SetAttribute=true,RegisterForClicks=true,SetScale=true,EnableMouse=true,SetFrameLevel=true}
local blocked={}
local methods={}
local attributeWrites=0
local function widget(kind,parent,template)
    local t={kind=kind,parent=parent,template=template,shown=true,w=1,h=1,alpha=1,attr={},events={},level=parent and (parent.level or 0)+1 or 0}
    return setmetatable(t,{__index=function(self,k)
        local m=methods[k] or (type(k)=='string' and k:match('^%u') and function() end)
        if not m then return nil end
        if PROTECTED[k] and rawget(self,'template') then
            return function(...)
                if combat then blocked[#blocked+1]=k return end
                return m(...)
            end
        end
        return m
    end})
end
function methods.Show(t) t.shown=true if t.OnShow then t.OnShow(t) end for _,h in ipairs(t.hooks or {}) do h(t) end end
function methods.Hide(t) t.shown=false end
function methods.IsShown(t) return t.shown end
function methods.IsVisible(t)
    local f=t
    while f do if not f.shown then return false end f=f.parent end
    return true
end
function methods.SetShown(t,v) t.shown=v and true or false end
function methods.SetSize(t,w,h) t.w,t.h=plain(w,'SetSize'),plain(h,'SetSize') end
function methods.SetWidth(t,w) t.w=plain(w,'SetWidth') end
function methods.SetHeight(t,h) t.h=plain(h,'SetHeight') end
function methods.GetWidth(t) return t.w end
function methods.GetHeight(t) return t.h end
function methods.SetPoint(t,point,rel,relPoint,x,y)
    if type(rel)=='number' then rel,relPoint,x,y=nil,nil,rel,relPoint end
    plain(x,'SetPoint') plain(y,'SetPoint') t.point,t.rel,t.relPoint,t.x,t.y=point,rel,relPoint,x,y
end
function methods.GetLeft(t) return t.x or 0 end
function methods.GetTop(t) return 1080+(t.y or 0) end
function methods.SetAllPoints(t,other) t.all=other end
function methods.ClearAllPoints() end
function methods.SetTexCoord(_,a,b,c,d) plain(a,'SetTexCoord') plain(b,'SetTexCoord') plain(c,'SetTexCoord') plain(d,'SetTexCoord') end
function methods.SetTexture(t,file) t.file=file return true end
function methods.SetColorTexture(t,r,g,b,a) t.file='colour' t.colour={r,g,b,a} end
function methods.SetVertexColor(t,r,g,b,a) t.colour={r,g,b,a} end
function methods.GetFont() return 'Fonts\\FRIZQT__.TTF',12,'' end
function methods.SetText(t,s) t.text=s end
function methods.GetText(t) return t.text end
function methods.SetFormattedText(t,fmt,...) t.text={fmt,...} end
function methods.GetTextColor() return 1,1,1,1 end
function methods.SetParent(t,p) t.parent=p end
function methods.GetParent(t) return t.parent end
function methods.GetFrameLevel(t) return t.level end
function methods.SetFrameLevel(t,l) t.level=plain(l,'SetFrameLevel') end
function methods.SetFrameStrata(t,s) t.strata=s end
function methods.CreateTexture(t) return widget('Texture',t) end
function methods.CreateFontString(t) return widget('FontString',t) end
function methods.CreateMaskTexture(t) return widget('MaskTexture',t) end
function methods.SetMinMaxValues(t,a,b) if t.kind~='StatusBar' then error('not a bar') end t.min,t.max=a,b end
function methods.SetValue(t,v) if t.kind~='StatusBar' then error('not a bar') end t.value=v end
function methods.SetStatusBarTexture(t,file) t.file=file end
function methods.SetStatusBarColor(t,r,g,b) t.colour={plain(r,'colour'),g,b} end
function methods.SetReverseFill(t,on) t.reverse=on end
function methods.SetScript(t,k,fn) t[k]=fn end
function methods.GetScript(t,k) return t[k] end
function methods.HookScript(t,k,fn) if k=='OnShow' then t.hooks=t.hooks or {} t.hooks[#t.hooks+1]=fn else t[k]=fn end end
function methods.SetAttribute(t,k,v) if rawget(t,'template') then attributeWrites=attributeWrites+1 end t.attr[k]=v end
function methods.GetAttribute(t,k) return t.attr[k] end
function methods.RegisterForClicks(t,...) t.clicks={...} end
function methods.RegisterEvent(t,e) t.events[e]=true end
function methods.UnregisterEvent(t,e) t.events[e]=nil end
function methods.EnableMouse(t,on) t.mouse=on end
function methods.SetMouseClickEnabled(t,on) t.mouseClick=on end
function methods.SetMouseMotionEnabled(t,on) t.mouseMotion=on end
function methods.EnableKeyboard(t,on) t.keyboard=on end
function methods.SetPropagateKeyboardInput(t,on) if combat then error('SetPropagateKeyboardInput in combat') end t.propagate=on end
function methods.SetAlpha(t,a) t.alpha=plain(a,'SetAlpha') end
function methods.GetAlpha(t) return t.alpha end
function methods.SetScale(t,s) t.scale=s end
function methods.SetDesaturated(t,on) t.desat=on and true or false end
function methods.SetCooldown(t,s,d) t.cd={plain(s,'SetCooldown'),plain(d,'SetCooldown')} end
function methods.SetCooldownFromDurationObject(t,o) t.cd={object=o} end
function methods.SetCooldownFromExpirationTime(t,e,d) t.cd={expires=e,duration=d} end
function methods.Clear(t) t.cd=nil end
function methods.SetHideCountdownNumbers(t,on) t.hideNumbers=on end
function methods.SetVertexColorFromBoolean(t,b,yes,no) t.fromBoolean={b,yes,no} end
function methods.StopMovingOrSizing() end
function methods.IsProtected(t) return rawget(t,'template')~=nil and rawget(t,'template'):find('Secure')~=nil end
local made={}
local secureMade=0
function CreateFrame(kind,name,parent,template)
    if template and template:find('Secure') then secureMade=secureMade+1 end
    local f=widget(kind,parent,template)
    f.name=name
    made[#made+1]=f
    if name then _G[name]=f end
    return f
end
UIParent=widget('Frame')
UIParent.w,UIParent.h=1920,1080
function InCombatLockdown() return combat end
local watches=0
function RegisterUnitWatch() watches=watches+1 if combat then blocked[#blocked+1]='RegisterUnitWatch' end end
function UnregisterUnitWatch() watches=watches+1 if combat then blocked[#blocked+1]='UnregisterUnitWatch' end end
function IsShiftKeyDown() return false end
function IsInGroup() return false end
function IsInRaid() return false end
local build=120107
function GetBuildInfo() return '12.0.7','1','Jan 1 2027',build end

-- The game's tooltip: every call is kept. refuse[name]: that method errors; missing[name]: the client lacks it.
local tip={calls={},shown=false,refuse={},missing={}}
GameTooltip=setmetatable({},{__index=function(_,k)
    if tip.missing[k] then return nil end
    return function(_,...)
        if tip.refuse[k] then error('the client refused '..k) end
        tip.calls[#tip.calls+1]={k,...}
        if k=='Show' then tip.shown=true elseif k=='Hide' or k=='SetOwner' then tip.shown=(k~='Hide') and tip.shown or false end
        if k=='SetOwner' then tip.owner=... end
    end
end})
local function called(name)
    for i=#tip.calls,1,-1 do local c=tip.calls[i] if c[1]==name then return c end end
end
local function resetTip() tip.calls={} tip.shown=false tip.refuse={} tip.missing={} end

-- The game's units.
local exists={}
local world={hp=8100,max=10000,pp=40,ppmax=100,shield=0,incoming=0}
local function amount(key) return function() return world[key] end end
UnitHealth,UnitHealthMax=amount('hp'),amount('max')
UnitPower,UnitPowerMax=amount('pp'),amount('ppmax')
UnitGetTotalAbsorbs,UnitGetIncomingHeals=amount('shield'),amount('incoming')
function UnitName(u) return u=='boss1' and 'Ragnaros' or 'Foe' end
function UnitIsConnected() return true end
function UnitIsDeadOrGhost() return false end
function UnitExists(u) return exists[u]==true end
function issecretvalue(v) return isSecret(v) end
function UnitClass() return 'Mage','MAGE' end
function UnitCanAttack() return true end
function UnitThreatSituation() return 0 end
function UnitCastingInfo() end
function UnitChannelInfo() end
local clock=100
function GetTime() return clock end
local specs={}
function GetArenaOpponentSpec(i) return specs[i] end
function GetSpecializationInfoByID(id)
    if isSecret(id) then return id,secret('Frost'),secret('Ice and more ice'),secret('specicon') end
    return id,'Frost','Ice and more ice','specicon'..id,'DAMAGER','MAGE'
end
local cc={}
C_PvP={GetArenaCrowdControlInfo=function(u) local t=cc[u] if t then return t.spell,t.start,t.duration end end,
    RequestCrowdControlSpell=function() end}
C_SpellDiminish={IsSystemSupported=function() return true end,GetSpellDiminishCategoryInfo=function(cat) return {name='Stuns '..cat,icon='dr'..cat} end}
Enum={SpellDiminishCategory={Stun=2,Incapacitate=4,Disorient=5,Silence=6,Root=0}}
local known={[2139]=true,[475]=true}
C_SpellBook={IsSpellKnown=function(id) return known[plain(id,'IsSpellKnown')]==true end}
C_Spell={GetSpellCooldown=function() return {startTime=0,duration=0,isEnabled=true} end,
    GetSpellTexture=function(id) return isSecret(id) and secret('icon') or 'icon'..id end}
function CreateColor(r,g,b,a) return {r=r,g=g,b=b,a=a} end

-- 17.0's own files, and a small stand-in for the rest of it (its runtime keeps the listeners here).
local F={text={},current={},health={missing={},ready={}},saved={}}
_G.FantasyGlassUI17=F
F.api=1
F.version='17.0.0'
local said={}
function F.T(k) return k end
function F.say(s) said[#said+1]=s end
function F.finite(v) return type(v)=='number' and v==v and v>-math.huge and v<math.huge end
function F.clean(s,max) return type(s)=='string' and #s>0 and #s<=(max or 64) end
function F.copy(t) if type(t)~='table' then return t end local c={} for k,v in pairs(t) do c[k]=F.copy(v) end return c end
function F.try(_,_,fn,...) local r={pcall(fn,...)} if not r[1] then print('TRY ERROR',r[2]) end return unpack(r) end
local owners,listeners={},{}
F.runtime={owners=owners,combatReady=function() return true end}
function F.runtime.register(name,spec) local o={name=name,spec=spec} owners[name]=o return o end
function F.runtime.on(o,ev,fn) listeners[ev]=listeners[ev] or {} listeners[ev][o.name]=fn return true end
function F.runtime.schedule(_,_,_,fn) fn() return true end
function F.runtime.mark(_,_,_,fn) fn() return true end
function F.runtime.every() return true end
function F.runtime.quiet() end
function F.runtime.cancel() end
function F.runtime.emit() end
function F.runtime.start() end
function F.runtime.stop() end
local function fire(ev,...) for _,fn in pairs(listeners[ev] or {}) do fn(ev,...) end end
F.art={media='Interface\\AddOns\\FantasyGlassUI\\Media\\',layer=function() return nil end,font=function() end,card=function() end,
    panel=function() end,heading=function() end}
F.finishUI={face=function() end,control=function() end}
local style={size=15,starcut=false,solid=false,family='Fantasy',design='Astral',bg={0,0,0},accent={.3,.8,.9},secondary={.4,.5,.9},
    light={1,1,1},muted={.6,.6,.6},title={1,1,1},button={.1,.1,.15},rims=true,clean=false,mark='mark',ring='ring',path='p\\',surface='s'}
F.style={root='Interface\\AddOns\\FantasyGlassUI\\Media\\starcut\\',forView=function() return style end,finish=function() end,enter=function() end}
F.warnings={watched=function() return false end}
F.readouts={stop=function() end}
F.actionReadout={stop=function() end}
for _,file in ipairs({'Client/Capabilities.lua','Configuration/Settings.lua','Presentation/Type.lua','Presentation/Controls.lua','Presentation/Layout.lua',
    'Presentation/Docking.lua','Presentation/Starcut.lua','Gameplay/Readouts.lua','Gameplay/Encounter.lua','Gameplay/Vitality.lua','Gameplay/Units.lua',
    'Gameplay/Group.lua','Gameplay/Opponents.lua','Gameplay/BossAuras.lua','Gameplay/Keystone.lua'}) do
    assert(loadfile('FantasyGlassUI/Remastered/'..file))('FantasyGlassUI',F)
end
F.client.transitions=true
local S=F.settings
F.current=S.resolve({})
F.saved=F.current
local v=F.current
local O,B,G,E,K=F.opponents,F.bossAuras,F.group,F.encounter,F.keystone
local owner=owners.Opponents
local function button(unit) return O.buttons[unit] end

-- The game's auras, per unit: each {id,icon,source,mine}. Any field may be secret.
local auras={}
C_UnitAuras={}
function C_UnitAuras.GetAuraDataByIndex(u,i,filter)
    local mine=filter=='HARMFUL|PLAYER'
    local k=0
    for _,a in ipairs(auras[u] or {}) do
        if not mine or a.mine then
            k=k+1
            if k==i then return {auraInstanceID=a.id,icon=a.icon,sourceUnit=a.source,applications=1,expirationTime=130,duration=30,dispelName=a.kind} end
        end
    end
end
local function aura(id,extra)
    local a={id=id,icon=isSecret(id) and 'iconS' or 'icon'..id,source='player',mine=true}
    for k,x in pairs(extra or {}) do a[k]=x end
    return a
end

---------------------------------------------------------------------------------------------------------------------
-- 1. Tooltips on the icons
---------------------------------------------------------------------------------------------------------------------
owner.spec.start(owner)
exists.boss1,exists.boss2,exists.arena1=true,true,true
auras.boss1={aura(1),aura(2,{kind='Magic'})}
auras.arena1={aura(11)}
v.bossAuras,v.arenaAuras,v.arenaDetails='Mine','Mine',true
fire('@settings')
local function slots(unit)
    local row=button(unit).card.auras
    local list={}
    if row and row:IsShown() then for _,s in ipairs(row.slots) do if s:IsShown() then list[#list+1]=s end end end
    return list
end

test('a boss debuff icon takes the mouse\'s motion, never its clicks, and shows the game\'s tooltip for that debuff',function()
    local s=slots('boss1')
    assert(#s==2,'two icons: '..#s)
    for _,slot in ipairs(s) do
        assert(slot.mouseMotion==true,'hover reaches the icon')
        assert(slot.mouseClick==false,'a click goes through it')
        assert(type(rawget(slot,'OnEnter'))=='function' and type(rawget(slot,'OnLeave'))=='function','hover scripts')
        assert(rawget(slot,'OnClick')==nil and rawget(slot,'OnMouseDown')==nil and rawget(slot,'OnMouseUp')==nil,'no click script')
    end
    resetTip()
    s[2].OnEnter(s[2])
    local c=called('SetUnitDebuffByAuraInstanceID')
    assert(c and c[2]=='boss1' and c[3]==2 and c[4]=='HARMFUL|PLAYER','the debuff by its instance ID: '..tostring(c and c[3]))
    assert(tip.shown and tip.owner==s[2],'shown, owned by the icon')
    s[2].OnLeave(s[2])
    assert(not tip.shown,'gone on leaving')
end)

test('a client without the instance ID call: the debuff by its index, with the same filter',function()
    resetTip()
    tip.missing.SetUnitDebuffByAuraInstanceID=true
    local s=slots('boss1')
    s[2].OnEnter(s[2])
    local c=called('SetUnitAura')
    assert(c and c[2]=='boss1' and c[3]==2 and c[4]=='HARMFUL|PLAYER','SetUnitAura(boss1, 2, HARMFUL|PLAYER)')
    assert(tip.shown)
    resetTip()
end)

test('a secret aura instance ID goes to the client as it is; refused, there is no tooltip and nothing is guessed',function()
    local id=secret(7)
    auras.boss1[1]=aura(id)
    fire('UNIT_AURA','boss1',{isFullUpdate=true})
    local s=slots('boss1')
    resetTip()
    s[1].OnEnter(s[1])
    local c=called('SetUnitDebuffByAuraInstanceID')
    assert(c and c[3]==id,'the secret ID passed straight through')
    assert(tip.shown)
    resetTip()
    tip.refuse.SetUnitDebuffByAuraInstanceID=true
    s[1].OnEnter(s[1])
    assert(not tip.shown,'refused: no tooltip')
    assert(not called('SetUnitAura'),'no index guess for a secret debuff')
    resetTip()
    auras.boss1[1]=aura(1)
    fire('UNIT_AURA','boss1',{isFullUpdate=true})
end)

test('arena debuffs: the same tooltip, the arena unit',function()
    local s=slots('arena1')
    assert(#s==1)
    resetTip()
    s[1].OnEnter(s[1])
    local c=called('SetUnitDebuffByAuraInstanceID')
    assert(c and c[2]=='arena1' and c[3]==11)
    resetTip()
end)

test('clicks still reach the boss buttons: their attributes and clicks as before, the icons outside their rectangle',function()
    local b=button('boss1')
    assert(b.attr.unit=='boss1' and b.attr['*type1']=='target','a click targets the boss')
    assert(b.clicks and b.clicks[1]=='AnyUp')
    assert(b.card.mouse==false,'the card inside takes no mouse')
    local row=b.card.auras
    assert(row.mouse==false,'the row takes no mouse')
    assert(-row.y>=b.h,'the row stands below the button, outside its click area: '..tostring(-row.y)..' / '..b.h)
    local a=button('arena1')
    local strip=a.card.pvp
    assert(strip and strip:IsShown(),'the arena strip shows')
    assert(strip.mouse==false,'the strip takes no mouse')
    assert(strip.point=='TOPRIGHT' and strip.relPoint=='TOPLEFT','the strip stands left of the card, outside the button')
end)

specs[1]=62
cc.arena1={spell=336126,start=0,duration=0}
fire('ARENA_PREP_OPPONENT_SPECIALIZATIONS')
O.diminish('arena1',{category=2,startTime=clock,duration=18,isImmune=false})
O.diminish('arena1',{category=6,startTime=clock,duration=18,isImmune=true})

test('the arena strip: each icon has a hover area (motion only) that shows the game\'s tooltip',function()
    local p=button('arena1').card.pvp
    local spec,trinket=p.spec.hit,p.trinket.hit
    assert(spec and trinket,'hover areas on the spec and trinket icons')
    for _,hit in ipairs({spec,trinket,p.dr[1].hit,p.dr[4].hit}) do
        assert(hit.mouseMotion==true and hit.mouseClick==false,'motion only')
        assert(hit.all~=nil,'over its icon')
        assert(hit:IsShown(),'shown with its icon')
    end
    assert(not p.dr[2].hit:IsShown(),'an empty DR slot has no hover area')
    resetTip()
    spec.OnEnter(spec)
    assert(called('SetText') and called('SetText')[2]=='Frost','the spec name')
    local line=called('AddLine')
    assert(line and line[2]=='Ice and more ice','the spec description')
    assert(tip.shown)
    resetTip()
    trinket.OnEnter(trinket)
    local c=called('SetSpellByID')
    assert(c and c[2]==336126,'the trinket spell')
    resetTip()
    local dr=p.dr[1].hit
    dr.OnEnter(dr)
    assert(called('SetText')[2]=='Stuns 2','the category as the game names it')
    assert(called('AddLine')[2]=='Diminished: the next one is shorter')
    resetTip()
    p.dr[4].hit.OnEnter(p.dr[4].hit)
    assert(called('AddLine')[2]=='Immune')
    resetTip()
end)

test('secret spec, trinket spell and immunity go to the tooltip as they are',function()
    specs[1]=secret(62)
    cc.arena1={spell=secret(336126),start=0,duration=0}
    O.diminish('arena1',{category=2,startTime=clock,duration=18,isImmune=secret(true)})
    local p=button('arena1').card.pvp
    resetTip()
    p.spec.hit.OnEnter(p.spec.hit)
    assert(isSecret(called('SetText')[2]),'the secret name straight to SetText')
    resetTip()
    p.trinket.hit.OnEnter(p.trinket.hit)
    assert(isSecret(called('SetSpellByID')[2]),'the secret spell straight to SetSpellByID')
    resetTip()
    p.dr[1].hit.OnEnter(p.dr[1].hit)
    assert(called('SetText') and not called('AddLine'),'a secret immunity is not read: the name alone')
    resetTip()
    specs[1]=62
    cc.arena1={spell=336126,start=0,duration=0}
    fire('ARENA_PREP_OPPONENT_SPECIALIZATIONS')
end)

test('in a fight the tooltips still work and nothing protected is touched',function()
    combat=true
    blocked={}
    local s=slots('boss1')
    resetTip()
    s[1].OnEnter(s[1])
    assert(tip.shown)
    fire('UNIT_AURA','boss1',{isFullUpdate=true})
    assert(#blocked==0,table.concat(blocked,','))
    combat=false
    resetTip()
end)
v.bossAuras,v.arenaAuras,v.arenaDetails='Off','Off',false
exists.boss1,exists.boss2,exists.arena1=false,false,false
fire('@settings')

---------------------------------------------------------------------------------------------------------------------
-- 2. The designer's previews
---------------------------------------------------------------------------------------------------------------------
assert(loadfile('FantasyGlassUI_Options/Remastered/Preview.lua'))('FantasyGlassUI_Options',F)
local hub={draft={values=S.resolve({})}}
F.workspace={move=function(o,p,x,y) F.layout.place(o,p,x,y) end,hub=hub,back=function() end,open=function() end}
F.framePresets={case=function() return 'Frames',1 end}
F.menu={pending=function() end}
assert(loadfile('FantasyGlassUI_Options/Remastered/Frames.lua'))('FantasyGlassUI_Options',F)
local D=F.frameDesigner
local function open(tab,values,index)
    hub.draft={values=S.resolve(values)}
    F.workspace.hub=hub
    D.open(hub,tab)
    local p=D.panel
    p:Show()
    for _=2,index or 1 do p.case.OnClick(p.case,'LeftButton') end
    return p
end
local function visible(f) return f~=nil and f:IsVisible() end
local function cue(p)
    local rim,edge=0,0
    for _,c in ipairs(p.cards) do
        if c:IsShown() then
            if c.cueRim and visible(c.cueRim[1]) then rim=rim+1 end
            if c.cueEdge and visible(c.cueEdge) then edge=edge+1 end
        end
    end
    return rim,edge
end

test('party and raid previews: the dispel border and aggro edge on sample members, only while each is on',function()
    for _,tab in ipairs({'Party','Raid'}) do
        local p=open(tab,{dispelCue=true,aggroCue=true})
        local rim,edge=cue(p)
        assert(rim>0,tab..': a dispel border')
        assert(edge>0,tab..': an aggro edge')
        p=open(tab,{dispelCue=true,aggroCue=false})
        rim,edge=cue(p)
        assert(rim>0 and edge==0,tab..': the border alone')
        p=open(tab,{dispelCue=false,aggroCue=true})
        rim,edge=cue(p)
        assert(rim==0 and edge>0,tab..': the edge alone')
        p=open(tab,{})
        rim,edge=cue(p)
        assert(rim==0 and edge==0,tab..': neither when both are off')
    end
end)

test('the boss preview: debuff icons under the sample boss rows while Boss debuffs is on',function()
    local p=open('Opponents',{bossFrames=true,arenaFrames=true,bossAuras='Mine'},1)
    local rows=0
    for _,c in ipairs(p.cards) do
        if c:IsShown() and c.auras and c.auras:IsShown() then
            rows=rows+1
            local icons=0
            for _,s in ipairs(c.auras.slots) do if s:IsShown() then icons=icons+1 assert(s.icon.file,'a sample icon') end end
            assert(icons>0,'sample icons in the row')
        end
    end
    assert(rows==3,'each sample boss row: '..rows)
    p=open('Opponents',{bossFrames=true,arenaFrames=true,bossAuras='Off'},1)
    for _,c in ipairs(p.cards) do assert(not visible(c.auras),'off: no icons') end
end)

test('the arena preview: the spec, trinket and DR icons on sample arena rows while Arena details is on',function()
    local p=open('Opponents',{bossFrames=true,arenaFrames=true,arenaDetails=true},2)
    local strips=0
    for _,c in ipairs(p.cards) do
        if c:IsShown() and visible(c.pvp) then
            strips=strips+1
            assert(c.pvp.spec:IsShown() and c.pvp.trinket:IsShown(),'spec and trinket samples')
            local dr=0
            for _,t in ipairs(c.pvp.dr) do if t:IsShown() then dr=dr+1 end end
            assert(dr>0,'a DR sample')
        end
    end
    assert(strips==3,'each sample arena row: '..strips)
    p=open('Opponents',{bossFrames=true,arenaFrames=true,arenaDetails=false},2)
    for _,c in ipairs(p.cards) do assert(not visible(c.pvp),'off: no strip') end
    p=open('Opponents',{bossFrames=true,arenaFrames=true,arenaDetails=true,bossAuras='Mine'},1)
    for _,c in ipairs(p.cards) do if c:IsShown() then assert(not visible(c.pvp),'boss rows never get the arena strip') end end
end)

test('the interrupt mark on a sample cast while Interrupt ready mark is on',function()
    local p=open('Opponents',{bossFrames=true,opponentCasts=true,interruptMark=true},1)
    assert(p.castMark and visible(p.castMark) and visible(p.castMark.kick),'the mark on the sample boss cast')
    p=open('Opponents',{bossFrames=true,opponentCasts=true,interruptMark=false},1)
    assert(not (p.castMark and visible(p.castMark.kick)),'off: no mark')
    p=open('Frames',{cast=true,interruptMark=true},1)
    assert(visible(p.bar) and visible(p.bar.kick),'the mark on the sample target cast')
    p=open('Frames',{cast=true,interruptMark=false},1)
    assert(not visible(p.bar.kick),'off: no mark')
    p=open('Linked',{linkedCasts=true,interruptMark=true},1)
    assert(visible(p.castMark) and visible(p.castMark.kick),'the mark on the sample focus cast')
end)

test('a card reused on another tab keeps none of these samples',function()
    open('Opponents',{bossFrames=true,arenaFrames=true,bossAuras='Mine',arenaDetails=true},3)
    local p=open('Party',{})
    for _,c in ipairs(p.cards) do
        if c:IsShown() then assert(not visible(c.auras) and not visible(c.pvp),'no boss icons or arena strip on a party row') end
    end
    assert(cue(p)==0)
end)

test('every designer tab keeps exactly ten controls',function()
    local src=read('FantasyGlassUI_Options/Remastered/Frames.lua')
    local body=src:match('local controls=(%b{})')
    local tabs=0
    for name,list in body:gmatch('(%w+)=(%b{})') do
        local count=0 for _ in list:gmatch('"%w+"') do count=count+1 end
        assert(count==10,name..' has '..count)
        tabs=tabs+1
    end
    assert(tabs==6,'six tabs: '..tabs)
end)

---------------------------------------------------------------------------------------------------------------------
-- 3. The test mode
---------------------------------------------------------------------------------------------------------------------
assert(loadfile('FantasyGlassUI_Options/Remastered/Move.lua'))('FantasyGlassUI_Options',F)
assert(loadfile('FantasyGlassUI_Options/Remastered/TestMode.lua'),'TestMode.lua: the test mode')('FantasyGlassUI_Options',F)
local Tm=assert(F.testMode,'F.testMode')
local function countShown(list)
    local k=0
    for _,f in ipairs(list or {}) do if visible(f) then k=k+1 end end
    return k
end
local function use(values)
    local keep={}
    for key,x in pairs(values) do keep[key]=v[key] v[key]=x end
    return function() for key,x in pairs(keep) do v[key]=x end end
end

test('it starts out of combat and shows every 17.0 frame kind with samples',function()
    local undo=use({hud=true,party=true,raid=true,links='All',cast=true,playerCast=true,bossFrames=true,arenaFrames=true,
        opponentCasts=true,keystoneTimer=true,raidColumns=8})
    local before=#made
    attributeWrites,watches,secureMade=0,0,0
    local msg=Tm.start()
    assert(Tm.active,'on: '..tostring(msg))
    local sm=Tm.samples
    assert(countShown(sm.target)==1,'the target')
    assert(countShown(sm.party)==4,'four party rows: '..countShown(sm.party))
    assert(countShown(sm.raid)==40,'a 40 raid for eight columns: '..countShown(sm.raid))
    assert(countShown(sm.boss)==5,'boss 1-5: '..countShown(sm.boss))
    assert(countShown(sm.arena)==3,'arena 1-3: '..countShown(sm.arena))
    assert(countShown(sm.links)==3,'focus, pet and target of target: '..countShown(sm.links))
    assert(countShown(sm.cast)>=2,'the player and target cast bars')
    for _,bar in ipairs(sm.cast) do
        if visible(bar) then assert(visible(bar.progress) and bar.progress.w>1 and bar.progress.w<bar.w,'mid-cast') end
    end
    for _,c in ipairs(sm.boss) do assert(c.cast and visible(c.cast) and visible(c.cast.progress),'each boss mid-cast') end
    assert(countShown(sm.keystone)==1,'the Mythic+ timer on retail')
    assert(visible(Tm.bar) and Tm.bar.title.text=='Test mode: all frames shown with samples','the bar at the top')
    assert(Tm.bar.point=='TOP' and Tm.bar.exit,'at the top, with Exit')
    assert(attributeWrites==0 and watches==0 and secureMade==0,'no secure frame touched')
    for i=before+1,#made do assert(not made[i].template,'only plain frames') end
    for _,b in pairs(O.buttons) do assert(not b:IsShown(),'the real boss and arena buttons stay as they were') end
    Tm.stop()
    assert(not Tm.active)
    for i=before+1,#made do assert(not made[i]:IsVisible(),'nothing stays shown: frame '..i) end
    assert(attributeWrites==0 and watches==0)
    undo()
end)

test('a raid of twenty for fewer columns, and a piece that is off is not drawn',function()
    local undo=use({hud=true,raid=true,raidColumns=5,party=false,arenaFrames=false,bossFrames=true,keystoneTimer=false})
    Tm.start()
    assert(countShown(Tm.samples.raid)==20,'twenty: '..countShown(Tm.samples.raid))
    assert(countShown(Tm.samples.party)==0,'party off')
    assert(countShown(Tm.samples.arena)==0,'arena off')
    assert(countShown(Tm.samples.keystone)==0,'the timer off')
    Tm.stop()
    undo()
end)

test('Mythic+ timer: retail only',function()
    local undo=use({hud=true,keystoneTimer=true})
    build=11507
    Tm.start()
    assert(countShown(Tm.samples.keystone)==0,'not on WoW: Forever')
    Tm.stop()
    build=120107
    undo()
end)

test('the cues show in test mode when their settings are on, and not when off',function()
    local undo=use({hud=true,party=true,raid=true,bossFrames=true,arenaFrames=true,dispelCue=true,aggroCue=true,
        bossAuras='Group',arenaAuras='Mine',arenaDetails=true,interruptMark=true,opponentCasts=true})
    Tm.start()
    local rim,edge=0,0
    for _,list in ipairs({Tm.samples.party,Tm.samples.raid}) do
        for _,c in ipairs(list) do
            if c.cueRim and visible(c.cueRim[1]) then rim=rim+1 end
            if c.cueEdge and visible(c.cueEdge) then edge=edge+1 end
        end
    end
    assert(rim>0 and edge>0,'dispel border and aggro edge')
    for _,c in ipairs(Tm.samples.boss) do assert(visible(c.auras),'boss debuff icons') assert(visible(c.cast.kick),'the interrupt mark') end
    for _,c in ipairs(Tm.samples.arena) do assert(visible(c.pvp) and visible(c.auras),'arena strip and debuffs') end
    Tm.stop()
    v.dispelCue,v.aggroCue,v.bossAuras,v.arenaAuras,v.arenaDetails,v.interruptMark=false,false,'Off','Off',false,false
    Tm.start()
    for _,list in ipairs({Tm.samples.party,Tm.samples.raid}) do
        for _,c in ipairs(list) do
            assert(not (c.cueRim and visible(c.cueRim[1])) and not (c.cueEdge and visible(c.cueEdge)),'no cues when off')
        end
    end
    for _,c in ipairs(Tm.samples.boss) do assert(not visible(c.auras) and not visible(c.cast.kick)) end
    for _,c in ipairs(Tm.samples.arena) do assert(not visible(c.pvp) and not visible(c.auras)) end
    Tm.stop()
    undo()
end)

test('refused in a fight; a fight starting ends it at once',function()
    combat=true
    local msg=Tm.start()
    assert(not Tm.active and msg=='Test mode waits until the fight ends.','refused: '..tostring(msg))
    assert(not visible(Tm.bar),'nothing shown')
    combat=false
    Tm.start()
    assert(Tm.active)
    combat=true
    local k=Tm.keys
    assert(k.events.PLAYER_REGEN_DISABLED,'listens for a fight')
    k.OnEvent(k,'PLAYER_REGEN_DISABLED')
    assert(not Tm.active and not visible(Tm.root) and not visible(Tm.bar),'ended')
    assert(said[#said]=='Test mode ended: a fight started.')
    combat=false
end)

test('Escape, Exit and the command again end it; nothing is left after any of them',function()
    local function started()
        local mark=#made
        Tm.start()
        assert(Tm.active)
        return mark
    end
    local function clean(mark)
        assert(not Tm.active)
        assert(not visible(Tm.root) and not visible(Tm.bar) and not visible(Tm.keys),'overlay, bar and keys gone')
        for _,list in pairs(Tm.samples) do for _,f in ipairs(list) do assert(not visible(f),'a sample stayed') end end
        for i=mark+1,#made do assert(not made[i]:IsVisible(),'a frame stayed') end
        assert(not Tm.keys.events.PLAYER_REGEN_DISABLED,'no listener left')
    end
    local mark=started()
    Tm.keys.OnKeyDown(Tm.keys,'ESCAPE')
    clean(mark)
    mark=started()
    Tm.keys.OnKeyDown(Tm.keys,'W')
    assert(Tm.active and Tm.keys.propagate==true,'other keys go on to the game')
    Tm.bar.exit.OnClick(Tm.bar.exit,'LeftButton')
    clean(mark)
    mark=started()
    Tm.toggle()
    clean(mark)
    Tm.toggle()
    assert(Tm.active,'the command again starts it')
    Tm.toggle()
    clean(mark)
end)

test('it waits for Move to close, and the studio\'s Move never meets it',function()
    F.moveMode.active=true
    local msg=Tm.start()
    assert(not Tm.active and msg=='Close Move first, then type /fgui preview frames.')
    F.moveMode.active=false
    Tm.start()
    assert(Tm.active)
    assert(F.moveMode.open({draft={values=F.copy(v)},finish=function() end}),'Move opens')
    assert(not Tm.active and not visible(Tm.root),'Move opening ends the test mode')
    F.moveMode.close(true)
end)

test('the command: /fgui preview frames (the 16.x /fgui test and /fgui preview stay the 16.x preview)',function()
    local launch=read('FantasyGlassUI/Remastered/Bootstrap/Launch.lua')
    assert(launch:find('cmd=="preview"',1,true) and launch:find('F.testMode',1,true),'17.0 answers /fgui preview frames')
    local core=read('FantasyGlassUI/Remaster17.lua')
    assert(core:find('preview = function(rest) return rest == "frames" end',1,true),'the core hands only "preview frames" to 17.0')
    assert(core:find(' preview ',1,true),'preview is a word 17.0 answers')
    assert(core:find('{ "/fgui preview frames", ',1,true),'a /fgui help line')
    assert(read('FantasyGlassUI/Core.lua'):find('msg == "test" or msg == "preview"',1,true),'16.x keeps /fgui test')
    assert(read('FantasyGlassUI/README.md'):find('| `/fgui preview frames` |',1,true),'the README Commands row')
    assert(read('FantasyGlassUI_Options/FantasyGlassUI_Options.toc'):find('Remastered\\TestMode.lua',1,true),'in the toc')
    local words=read('FantasyGlassUI_Locales/Remastered/Languages.lua')
    assert(words:find('local iconsTerms={',1,true) and words:find('ipairs(iconsTerms)',1,true),'its own translations')
    for _,key in ipairs({'Test mode: all frames shown with samples','Exit','Test mode waits until the fight ends.','Test mode ended: a fight started.',
        'Immune','Diminished: the next one is shorter','Close Move first, then type /fgui preview frames.'}) do
        assert(words:find('{"'..key..'",',1,true),'translated: '..key)
    end
    local old=read('FantasyGlassUI_Locales/Locales17.lua')
    assert(old:find('(17.0 in Fantasy Glass UI: test mode)',1,true),'the help line in eight languages')
end)
print(n..' icon, designer and test mode checks passed')
