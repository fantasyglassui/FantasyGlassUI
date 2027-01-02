-- (17.0 in Fantasy Glass UI: arena details and the interrupt mark) Information only: nothing is cast or pressed.
-- Arena details (arenaDetails, off by default): on 17.0's arena frames, the enemy's spec icon, whether their PvP
-- trinket is ready, and diminishing returns for crowd control on them, each only where the client has the API.
-- The interrupt mark (interruptMark, off by default): on the target, linked and boss/arena cast lines, when the cast
-- can be interrupted, whether the player's own interrupt is ready. Secret values go to textures and cooldown swipes
-- only; nothing protected is touched in a fight. This loads 17.0's files in a small stand-in for the game.
unpack=unpack or table.unpack
local n=0
local function test(name,fn) fn(); n=n+1; print('PASS pvp17: '..name) end

-- A secret: any comparison, sum, join or conversion of it is an error, as in the game.
local smt={}
local function boom() error('secret value used in arithmetic or a comparison',2) end
for _,k in ipairs({'__lt','__le','__add','__sub','__mul','__div','__mod','__pow','__unm','__concat','__len','__tostring','__call'}) do smt[k]=boom end
smt.__index=function() error('secret value indexed',2) end
local function secret(v) return setmetatable({v},smt) end
local function isSecret(v) return getmetatable(v)==smt end
local function plain(v,what) if isSecret(v) then error('a secret value reached '..what,3) end return v end

-- The fight: a protected frame (one made from a secure template) refuses these while it lasts, as the game does.
local combat=false
local PROTECTED={Show=true,Hide=true,SetShown=true,SetPoint=true,ClearAllPoints=true,SetAllPoints=true,SetSize=true,SetWidth=true,
    SetHeight=true,SetParent=true,SetAttribute=true,RegisterForClicks=true,SetScale=true,EnableMouse=true,SetFrameLevel=true}
local blocked={}
local methods={}
local function widget(kind,parent,template)
    local t={kind=kind,parent=parent,template=template,shown=true,w=1,h=1,attr={},events={},level=parent and (parent.level or 0)+1 or 0}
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
function methods.IsVisible(t) return t.shown end
function methods.SetShown(t,v) t.shown=v and true or false end
function methods.SetSize(t,w,h) t.w,t.h=plain(w,'SetSize'),plain(h,'SetSize') end
function methods.SetWidth(t,w) t.w=plain(w,'SetWidth') end
function methods.SetHeight(t,h) t.h=plain(h,'SetHeight') end
function methods.GetWidth(t) return t.w end
function methods.GetHeight(t) return t.h end
function methods.SetPoint(t,point,rel,relPoint,x,y) plain(x,'SetPoint') plain(y,'SetPoint') t.point,t.rel,t.relPoint,t.x,t.y=point,rel,relPoint,x,y end
function methods.SetAllPoints() end
function methods.ClearAllPoints() end
function methods.SetTexCoord(_,a,b,c,d) plain(a,'SetTexCoord') plain(b,'SetTexCoord') plain(c,'SetTexCoord') plain(d,'SetTexCoord') end
function methods.SetTexture(t,file) t.file=file return true end
function methods.SetColorTexture(t,r,g,b) t.file='colour' t.colour={r,g,b} end
function methods.SetVertexColor(t,r,g,b) t.colour={r,g,b} end
function methods.GetFont() return 'Fonts\\FRIZQT__.TTF',12,'' end
function methods.SetText(t,s) t.text=s end
function methods.GetText(t) return t.text end
function methods.SetFormattedText(t,fmt,...) t.text={fmt,...} end
function methods.SetParent(t,p) t.parent=p end
function methods.GetParent(t) return t.parent end
function methods.GetFrameLevel(t) return t.level end
function methods.SetFrameLevel(t,l) t.level=plain(l,'SetFrameLevel') end
function methods.CreateTexture(t) return widget('Texture',t) end
function methods.CreateFontString(t) return widget('FontString',t) end
function methods.CreateMaskTexture(t) return widget('MaskTexture',t) end
function methods.SetMinMaxValues(t,a,b) if t.kind~='StatusBar' then error('not a bar') end t.min,t.max=a,b end
function methods.SetValue(t,v) if t.kind~='StatusBar' then error('not a bar') end t.value=v end
function methods.SetStatusBarTexture(t,file) t.file=file end
function methods.SetStatusBarColor(t,r,g,b) t.colour={plain(r,'colour'),g,b} end
function methods.SetReverseFill(t,on) t.reverse=on end
function methods.SetScript(t,k,fn) t[k]=fn end
function methods.HookScript(t,k,fn) if k=='OnShow' then t.hooks=t.hooks or {} t.hooks[#t.hooks+1]=fn else t[k]=fn end end
function methods.SetAttribute(t,k,v) t.attr[k]=v end
function methods.GetAttribute(t,k) return t.attr[k] end
function methods.RegisterForClicks(t,...) t.clicks={...} end
function methods.RegisterEvent(t,e) t.events[e]=true end
function methods.UnregisterEvent(t,e) t.events[e]=nil end
function methods.EnableMouse(t,on) t.mouse=on end
local made={}
function CreateFrame(kind,name,parent,template)
    local f=widget(kind,parent,template)
    f.name=name
    made[#made+1]=f
    if name then _G[name]=f end
    return f
end
UIParent=widget('Frame')
function InCombatLockdown() return combat end
local watched={}
function RegisterUnitWatch(f) if combat then blocked[#blocked+1]='RegisterUnitWatch' return end watched[f]=true end
function UnregisterUnitWatch(f) if combat then blocked[#blocked+1]='UnregisterUnitWatch' return end watched[f]=nil end

-- The game's units. Each amount is either plain or secret.
local exists={}
local world={hp=secret(8100),max=secret(10000),pp=secret(40),ppmax=secret(100),shield=secret(0),incoming=secret(0)}
local function amount(key) return function() return world[key] end end
UnitHealth,UnitHealthMax=amount('hp'),amount('max')
UnitPower,UnitPowerMax=amount('pp'),amount('ppmax')
UnitGetTotalAbsorbs,UnitGetIncomingHeals=amount('shield'),amount('incoming')
UnitHealthMissing=amount('missing')
function UnitName(u) return u=='boss1' and 'Ragnaros' or 'Foe' end
function UnitIsConnected() return true end
function UnitIsDeadOrGhost() return false end
function UnitExists(u) return exists[u]==true end
function issecretvalue(v) return isSecret(v) end
CurveConstants={ScaleTo100='scale',ReverseTo100='reverse'}
function UnitHealthPercent(_,_,curve) return curve=='reverse' and secret(19) or secret(81) end
function AbbreviateNumbers(v) return isSecret(v) and secret('short') or tostring(v) end

-- 17.0's own files, and a small stand-in for the rest of it (its runtime keeps the listeners here).
local F={text={},current={},health={missing={},ready={}},ui=nil}
_G.FantasyGlassUI17=F
function F.T(k) return k end
function F.finite(v) return type(v)=='number' and v==v and v>-math.huge and v<math.huge end
function F.clean(s,max) return type(s)=='string' and #s>0 and #s<=(max or 64) end
function F.copy(t) if type(t)~='table' then return t end local c={} for k,v in pairs(t) do c[k]=F.copy(v) end return c end
function F.try(_,_,fn,...) local r={pcall(fn,...)} if not r[1] then print("TRY ERROR",r[2]) end return unpack(r) end
local owners,listeners={},{}
F.runtime={owners=owners}
function F.runtime.register(name,spec) local o={name=name,spec=spec} owners[name]=o return o end
function F.runtime.on(o,ev,fn) listeners[ev]=listeners[ev] or {} listeners[ev][o.name]=fn return true end
function F.runtime.schedule(_,_,_,fn) fn() return true end
function F.runtime.cancel() end
function F.runtime.emit() end
local function fire(ev,...) for _,fn in pairs(listeners[ev] or {}) do fn(ev,...) end end
F.group={format=function() end}
F.art={media='Interface\\AddOns\\FantasyGlassUI\\Media\\',layer=function() return nil end,font=function() end,card=function() end}
F.style={root='Interface\\AddOns\\FantasyGlassUI\\Media\\starcut\\'}
F.warnings={watched=function() return false end}
for _,file in ipairs({'Client/Capabilities.lua','Configuration/Settings.lua','Presentation/Type.lua','Presentation/Controls.lua','Presentation/Layout.lua','Presentation/Starcut.lua',
    'Gameplay/Readouts.lua','Gameplay/Encounter.lua','Gameplay/Vitality.lua','Gameplay/Units.lua','Gameplay/Opponents.lua'}) do
    assert(loadfile('FantasyGlassUI_Remastered/'..file))('FantasyGlassUI_Remastered',F)
end
F.client.transitions=true
local style={size=15,starcut=false,solid=false,family='Fantasy',design='Astral',bg={0,0,0},accent={.3,.8,.9},secondary={.4,.5,.9},
    light={1,1,1},button={.1,.1,.15},rims=true,clean=false,mark='mark',ring='ring',path='p\\'}
F.style.forView=function() return style end
F.current=F.settings.resolve({})
local v=F.current
local O=F.opponents
local owner=owners.Opponents
local function button(unit) return O.buttons[unit] end
-- More of the game, for these two features.
function methods.SetDesaturated(t,on) t.desat=on and true or false end
function methods.SetAlpha(t,a) t.alpha=plain(a,'SetAlpha') end
function methods.SetCooldown(t,s,d) t.cd={s,d} end
function methods.Clear(t) t.cd=nil end
function methods.SetVertexColorFromBoolean(t,b,yes,no) t.fromBoolean={b,yes,no} end
function CreateColor(r,g,b,a) return {r=r,g=g,b=b,a=a} end
local class='ROGUE'
function UnitClass() return 'Class',class end
local known={}
C_SpellBook={IsSpellKnown=function(id) return known[plain(id,'IsSpellKnown')]==true end}
local cooldowns={}
C_Spell={GetSpellCooldown=function(id) return cooldowns[id] end,GetSpellTexture=function(id) return isSecret(id) and secret('icon') or 'icon'..id end}
local hostile={}
function UnitCanAttack(_,u) return hostile[u]~=false end
local casting={}
function UnitCastingInfo(u) local c=casting[u] if c then return c.name,nil,nil,c.start,c.finish,nil,nil,c.locked,77 end end
function UnitChannelInfo() end
local clock=100
function GetTime() return clock end
local specs={}
function GetArenaOpponentSpec(i) return specs[i] end
function GetSpecializationInfoByID(id) return id,'Spec','',isSecret(id) and secret('specicon') or 'specicon'..id,'DAMAGER','MAGE' end
local cc,requested={},{}
C_PvP={GetArenaCrowdControlInfo=function(u) local t=cc[u] if t then return t.spell,t.start,t.duration end end,
    RequestCrowdControlSpell=function(u) requested[u]=true end}
C_SpellDiminish={IsSystemSupported=function() return true end,GetSpellDiminishCategoryInfo=function(cat) return {name='DR',icon='dr'..cat} end}
local E=F.encounter
local function read(path) local f=assert(io.open(path,'rb')) local s=f:read('*a') f:close() return s end

test('two new settings, off by default, optional, in the studio next to arenaFrames and in Casting',function()
    local S=F.settings
    for _,k in ipairs({'arenaDetails','interruptMark'}) do
        local d=S.fields[k]
        assert(d and d.default==false and d.group=='Layout' and d.choices[1]==false and d.choices[2]==true,k)
        assert(d.optional,'a saved record from before lacks it: '..k)
        assert(v[k]==false,'off in a fresh profile: '..k)
    end
    local menu=read('FantasyGlassUI_Remastered_Options/Menu.lua')
    assert(menu:find('group%("Layout","Placement","[^"]*arenaFrames arenaDetails'),'next to arenaFrames')
    assert(menu:find('group%("Layout","Casting","[^"]*interruptMark'),'in the Casting group')
    local frames=read('FantasyGlassUI_Remastered_Options/Frames.lua')
    local list=frames:match('Opponents=(%b{})')
    assert(list and list:find('"arenaDetails"'),'on the designer\'s Opponents tab')
    local count=0 for _ in list:gmatch('"%w+"') do count=count+1 end
    assert(count==10,'the Opponents tab keeps ten controls: '..count)
end)

owner.spec.start(owner)
E.listen(owners.Units)
exists.arena1,exists.boss1=true,true
specs[1]=62
cc.arena1={spell=42292,start=0,duration=0}
known[1766]=true
cooldowns[1766]={startTime=0,duration=0,isEnabled=true,isActive=false}
local function card(unit) return button(unit).card end
local function show(unit) button(unit):Show() end
show('arena1') show('boss1')

test('off by default: no spec, trinket or DR marks, and no interrupt mark',function()
    fire('ARENA_OPPONENT_UPDATE','arena1','seen')
    fire('UNIT_SPELL_DIMINISH_CATEGORY_STATE_UPDATED','arena1',{category=2,startTime=clock,duration=18,isImmune=false,showCountdown=true})
    local p=card('arena1').pvp
    assert(not p or not p.shown,'nothing on the arena card')
    assert(not requested.arena1,'nothing asked of the game while it is off')
    casting.boss1={name='Lava Burst',start=99000,finish=101000,locked=false}
    fire('UNIT_SPELLCAST_START','boss1')
    local c=card('boss1').cast
    assert(c.shown and (not c.kick or not c.kick.shown),'no interrupt mark')
    casting.boss1=nil fire('UNIT_SPELLCAST_STOP','boss1')
end)

v.arenaDetails=true
fire('@settings')
test('spec icon: only with the setting on and the API there, and only on arena frames',function()
    fire('ARENA_OPPONENT_UPDATE','arena1','seen')
    assert(requested.arena1,'the trinket is asked for when the enemy is seen')
    assert(watched[button('arena1')],'the arena frame itself is still the game\'s unit watch\'s')
    local p=card('arena1').pvp
    assert(p and p.shown and p.spec.shown and p.spec.file=='specicon62','the enemy\'s spec icon')
    assert(p.parent==card('arena1'),'on the 17.0 card, not the secure button')
    assert(not card('boss1').pvp or not card('boss1').pvp.shown,'bosses get none')
    specs[1]=secret(63)
    fire('ARENA_PREP_OPPONENT_SPECIALIZATIONS')
    assert(p.spec.shown and isSecret(p.spec.file),'a secret spec: its icon goes straight to the texture')
    specs[1]=0 fire('ARENA_OPPONENT_UPDATE','arena1','seen')
    assert(not p.spec.shown,'no spec known: none shown')
    local saved=GetArenaOpponentSpec
    GetArenaOpponentSpec=nil specs[1]=62 fire('ARENA_OPPONENT_UPDATE','arena1','seen')
    assert(not p.spec.shown,'no API: left out')
    GetArenaOpponentSpec=saved fire('ARENA_OPPONENT_UPDATE','arena1','seen')
    assert(p.spec.shown)
    v.arenaDetails=false fire('@settings')
    assert(not p.shown,'setting off: gone')
    v.arenaDetails=true fire('@settings')
    assert(p.shown)
end)
test('PvP trinket: ready, used (with the game\'s swipe), and ready again when it ends',function()
    local t=card('arena1').pvp.trinket
    fire('ARENA_COOLDOWNS_UPDATE','arena1')
    assert(t.shown and t.file=='icon42292' and not t.desat,'ready: bright')
    cc.arena1={spell=42292,start=90000,duration=120000}
    fire('ARENA_COOLDOWNS_UPDATE','arena1')
    assert(t.shown and t.desat,'used: grey')
    assert(t.cd and t.cd.shown and t.cd.cd[1]==90 and t.cd.cd[2]==120,'the swipe from the game\'s own timer')
    clock=211 cc.arena1={spell=42292,start=0,duration=0}
    t.cd.OnCooldownDone(t.cd)
    assert(not t.desat,'ready again')
    clock=100
    cc.arena1={spell=42292,start=secret(90000),duration=secret(120000)}
    fire('ARENA_CROWD_CONTROL_SPELL_UPDATE','arena1',42292)
    assert(not t.shown,'secret timing: no guess, nothing shown')
    cc.arena1=nil fire('ARENA_COOLDOWNS_UPDATE','arena1')
    assert(not t.shown,'unknown trinket: nothing')
    local saved=C_PvP C_PvP=nil
    fire('ARENA_COOLDOWNS_UPDATE','arena1')
    assert(not t.shown,'no API: left out')
    C_PvP=saved cc.arena1={spell=42292,start=0,duration=0}
    fire('ARENA_COOLDOWNS_UPDATE','arena1')
    assert(t.shown)
end)
test('diminishing returns: stun, incapacitate, disorient, silence and root, as the game reports them',function()
    local dr=card('arena1').pvp.dr
    assert(#dr==5)
    for _,s in ipairs(dr) do assert(not s.shown) end
    fire('UNIT_SPELL_DIMINISH_CATEGORY_STATE_UPDATED','arena1',{category=2,startTime=100,duration=18,isImmune=false,showCountdown=true})
    assert(dr[1].shown and dr[1].file=='dr2','stun: shown with the game\'s icon')
    assert(dr[1].cd.cd[1]==100 and dr[1].cd.cd[2]==18,'its reset timer as a swipe')
    local half=dr[1].colour[1]..','..dr[1].colour[2]
    fire('UNIT_SPELL_DIMINISH_CATEGORY_STATE_UPDATED','arena1',{category=2,startTime=101,duration=18,isImmune=true,showCountdown=true})
    assert(dr[1].colour[1]..','..dr[1].colour[2]~=half,'immune: another colour')
    fire('UNIT_SPELL_DIMINISH_CATEGORY_STATE_UPDATED','arena1',{category=6,startTime=100,duration=18,isImmune=false,showCountdown=true})
    assert(dr[4].shown,'silence')
    fire('UNIT_SPELL_DIMINISH_CATEGORY_STATE_UPDATED','arena1',{category=0,startTime=100,duration=18,isImmune=false,showCountdown=true})
    assert(dr[5].shown,'root')
    dr[5].cd.OnCooldownDone(dr[5].cd)
    assert(not dr[5].shown,'gone when the game\'s timer ends')
    fire('UNIT_SPELL_DIMINISH_CATEGORY_STATE_UPDATED','arena1',{category=2,startTime=0,duration=0,isImmune=false,showCountdown=false})
    assert(not dr[1].shown,'reset: gone')
    fire('UNIT_SPELL_DIMINISH_CATEGORY_STATE_UPDATED','arena1',{category=1,startTime=100,duration=18,isImmune=false,showCountdown=true})
    for _,s in ipairs(dr) do assert(s==dr[4] or not s.shown,'taunt is not one of them') end
    -- secret payload: straight to the texture and the swipe
    local info={category=4,startTime=secret(100),duration=secret(18),isImmune=secret(true),showCountdown=secret(true)}
    fire('UNIT_SPELL_DIMINISH_CATEGORY_STATE_UPDATED','arena1',info)
    assert(dr[2].shown and dr[2].cd.cd[1]==info.startTime and dr[2].cd.cd[2]==info.duration,'incapacitate, timed by the game')
    assert(dr[2].fromBoolean and dr[2].fromBoolean[1]==info.isImmune,'immunity coloured by the game')
    fire('UNIT_SPELL_DIMINISH_CATEGORY_STATE_UPDATED','arena1',{category=secret(5),startTime=100,duration=18})
    assert(not dr[3].shown,'a secret category cannot be placed: nothing')
    fire('UNIT_SPELL_DIMINISH_CATEGORY_STATE_UPDATED','boss1',{category=5,startTime=100,duration=18})
    fire('UNIT_SPELL_DIMINISH_CATEGORY_STATE_UPDATED',secret('arena1'),{category=5,startTime=100,duration=18})
    assert(not dr[3].shown,'other units and secret tokens: ignored')
    local saved=C_SpellDiminish C_SpellDiminish=nil
    fire('UNIT_SPELL_DIMINISH_CATEGORY_STATE_UPDATED','arena1',{category=5,startTime=100,duration=18,isImmune=false})
    assert(not dr[3].shown,'no API: left out')
    C_SpellDiminish=saved
    exists.arena1=false fire('ARENA_OPPONENT_UPDATE','arena1','cleared')
    exists.arena1=true show('arena1')
    for _,s in ipairs(dr) do assert(not s.shown,'a new enemy starts clean') end
end)
test('in a fight all of it updates and nothing protected is touched',function()
    combat=true
    specs[1]=secret(64)
    cc.arena1={spell=secret(42292),start=90000,duration=120000}
    fire('ARENA_OPPONENT_UPDATE','arena1','seen')
    fire('ARENA_COOLDOWNS_UPDATE','arena1')
    fire('UNIT_SPELL_DIMINISH_CATEGORY_STATE_UPDATED','arena1',{category=2,startTime=secret(1),duration=secret(2),isImmune=secret(false)})
    fire('UNIT_HEALTH','arena1')
    local p=card('arena1').pvp
    assert(p.spec.shown and p.dr[1].shown and p.trinket.shown and p.trinket.desat)
    assert(#blocked==0,'blocked: '..table.concat(blocked,', '))
    combat=false
end)

-- The interrupt mark.
v.interruptMark=true fire('@settings')
local units=F.units
units.root=CreateFrame('Frame') units.root:Show()
local tcard=units.card(units.root) units.cards.target=tcard tcard:Show()
E.castBars.target=E.fitCast(tcard,300,30,50)
local fcard=units.card(units.root) fcard:Show()
E.fitCast(fcard,300,30,50)
E.additional[1],E.tokens,E.plan=fcard,{focus=1},{}
v.cast,v.linkedCasts=true,true
local function mark(unit)
    local p=unit=='target' and E.castBars.target or unit=='focus' and fcard.cast or card(unit).cast
    return p,p.kick
end
local function cast(unit,locked)
    casting[unit]={name='Fireball',start=99000,finish=102000,locked=locked}
    if unit=='boss1' then fire('UNIT_SPELLCAST_START',unit) else E.refreshCast(unit) end
end
test('interrupt mark: ready, cooling, on the global cooldown only, on target, focus and boss lines',function()
    for _,unit in ipairs({'target','focus','boss1'}) do
        cooldowns[1766]={startTime=0,duration=0,isEnabled=true,isActive=false}
        cast(unit,false)
        local p,k=mark(unit)
        assert(p.shown and k and k.shown and not k.desat and k.file=='icon1766',unit..': ready, your Kick bright')
        cooldowns[1766]={startTime=98,duration=15,isEnabled=true,isActive=true}
        fire('SPELL_UPDATE_COOLDOWN')
        assert(k.shown and k.desat,unit..': cooling, grey')
        cooldowns[1766]={startTime=100,duration=1.5,isEnabled=true,isActive=true,isOnGCD=true}
        fire('SPELL_UPDATE_COOLDOWN')
        assert(k.shown and not k.desat,unit..': the global cooldown alone is ready')
        casting[unit]=nil
    end
end)
test('secret cooldown numbers: the isActive flag when readable, else nothing',function()
    cooldowns[1766]={startTime=secret(98),duration=secret(15),isEnabled=true,isActive=true,isOnGCD=false}
    cast('target',false)
    local _,k=mark('target')
    assert(k.shown and k.desat,'active: not ready')
    cooldowns[1766]={startTime=secret(0),duration=secret(0),isEnabled=true,isActive=false}
    fire('SPELL_UPDATE_COOLDOWN')
    assert(k.shown and not k.desat,'not active: ready')
    cooldowns[1766]={startTime=secret(98),duration=secret(15),isActive=secret(true)}
    fire('SPELL_UPDATE_COOLDOWN')
    assert(not k.shown,'all secret: no guess')
    cooldowns[1766]=secret({})
    fire('SPELL_UPDATE_COOLDOWN')
    assert(not k.shown,'a secret record: nothing')
    cooldowns[1766]={startTime=0,duration=0,isActive=false}
end)
test('a locked cast, an unknown one, a friendly caster: no mark',function()
    cast('target',true)
    local _,k=mark('target')
    assert(not k.shown,'cannot be interrupted')
    cast('target',secret(false))
    assert(not k.shown,'unknown: skipped')
    cast('target',nil)
    assert(not k.shown,'unknown: skipped')
    hostile.target=false cast('target',false)
    assert(not k.shown,'a friend casting')
    hostile.target=nil cast('target',false)
    assert(k.shown)
    casting.target={name=secret('x'),start=secret(1),finish=secret(2),locked=false}
    E.refreshCast('target')
    assert(not k.shown,'a secret cast: the flag is not read')
    casting.target=nil
end)
test('no interrupt known: nothing; a warlock\'s Felhunter counts; learning one shows it',function()
    known[1766]=nil fire('SPELLS_CHANGED')
    cast('target',false)
    local _,k=mark('target')
    assert(not k or not k.shown,'no interrupt known')
    class='WARLOCK' known[19647]=true fire('SPELLS_CHANGED')
    cooldowns[19647]={startTime=0,duration=0,isActive=false}
    cast('target',false)
    assert(k.shown and k.file=='icon19647','Spell Lock')
    class='ROGUE' known[19647]=nil known[1766]=true fire('SPELLS_CHANGED')
    cast('target',false)
    assert(k.shown and k.file=='icon1766')
end)
test('the mark is off by default and goes with the setting; in a fight nothing protected is touched',function()
    combat=true
    cast('boss1',false)
    fire('SPELL_UPDATE_COOLDOWN')
    assert(#blocked==0,'blocked: '..table.concat(blocked,', '))
    combat=false
    v.interruptMark=false fire('@settings')
    cast('target',false) cast('boss1',false)
    assert(not mark('target').kick.shown and not card('boss1').cast.kick.shown,'off: no mark')
end)
test('information only: nothing is cast, pressed or used for the player',function()
    for _,file in ipairs({'FantasyGlassUI_Remastered/Gameplay/Opponents.lua','FantasyGlassUI_Remastered/Gameplay/Encounter.lua'}) do
        local s=read(file)
        for _,bad in ipairs({'CastSpell','UseAction','RunMacro','SpellStopCasting','UseItem','TargetUnit','"*type1","spell"','"spell"'}) do
            assert(not s:find(bad,1,true),file..' uses '..bad)
        end
    end
end)
assert(n==12,n)
