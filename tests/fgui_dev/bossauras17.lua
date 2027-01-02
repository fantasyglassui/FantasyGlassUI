-- (17.0 in Fantasy Glass UI: boss debuffs) The debuffs the player (Mine) or their group (Group) put on each boss, as
-- a row of small icons under its 17.0 boss frame, with the game's cooldown swipe for the time left. bossAuras (Off by
-- default), bossAuraCount (most icons, 6), arenaAuras for the arena frames (Off). Secret aura fields go straight to
-- SetTexture, the Cooldown and SetText; nothing protected is touched in a fight. A small stand-in for the game.
unpack=unpack or table.unpack
local n=0
local function test(name,fn) fn(); n=n+1; print('PASS bossauras17: '..name) end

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
function RegisterUnitWatch() if combat then blocked[#blocked+1]='RegisterUnitWatch' end end
function UnregisterUnitWatch() if combat then blocked[#blocked+1]='UnregisterUnitWatch' end end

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
    'Gameplay/Readouts.lua','Gameplay/Encounter.lua','Gameplay/Vitality.lua','Gameplay/Units.lua','Gameplay/Opponents.lua','Gameplay/BossAuras.lua'}) do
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
local cc={}
C_PvP={GetArenaCrowdControlInfo=function(u) local t=cc[u] if t then return t.spell,t.start,t.duration end end,
    RequestCrowdControlSpell=function() end}
C_SpellDiminish={IsSystemSupported=function() return true end,GetSpellDiminishCategoryInfo=function(cat) return {name='DR',icon='dr'..cat} end}
local E=F.encounter
local function read(path) local f=assert(io.open(path,'rb')) local s=f:read('*a') f:close() return s end

-- The game's auras, per unit: each {id,icon,source,apps,expires,duration,harmful}. Any field may be secret.
local auras={}
local queries=0
local durationApi=true
C_UnitAuras={}
function C_UnitAuras.GetAuraDataByIndex(u,i,filter)
    queries=queries+1
    plain(u,'GetAuraDataByIndex') plain(i,'GetAuraDataByIndex')
    local mine=filter=='HARMFUL|PLAYER'
    assert(filter=='HARMFUL' or mine,'a harmful filter: '..tostring(filter))
    local k=0
    for _,a in ipairs(auras[u] or {}) do
        if not mine or a.mine then
            k=k+1
            if k==i then return {auraInstanceID=a.id,icon=a.icon,sourceUnit=a.source,applications=a.apps,
                expirationTime=a.expires,duration=a.duration,spellId=a.id} end
        end
    end
end
function C_UnitAuras.GetAuraDuration(u,id)
    if not durationApi then return nil end
    for _,a in ipairs(auras[u] or {}) do if a.id==id then return {durationObject=id} end end
end
function C_UnitAuras.GetAuraApplicationDisplayCount(u,id)
    for _,a in ipairs(auras[u] or {}) do if a.id==id then return isSecret(a.apps) and secret('n') or (a.apps and a.apps>1 and tostring(a.apps) or '') end end
end
local inGroup={party1=true,raid7=true,raidpet2=true,nameplate4=true}
function UnitPlayerOrPetInParty(u) return inGroup[plain(u,'UnitPlayerOrPetInParty')]==true end
function UnitPlayerOrPetInRaid(u) return inGroup[plain(u,'UnitPlayerOrPetInRaid')]==true end
function UnitIsUnit(a,b) return plain(a,'UnitIsUnit')==plain(b,'UnitIsUnit') end
function methods.SetCooldown(t,s,d) t.cd={plain(s,'SetCooldown'),plain(d,'SetCooldown')} end
function methods.SetCooldownFromDurationObject(t,o) t.cd={object=o} end
function methods.SetCooldownFromExpirationTime(t,e,d) t.cd={expires=e,duration=d} end
function methods.Clear(t) t.cd=nil end
function methods.SetHideCountdownNumbers(t,on) t.hideNumbers=on end
function methods.SetDrawEdge() end
function methods.SetSwipeColor() end
local function aura(id,source,extra)
    local a={id=id,icon='icon'..id,source=source,mine=source=='player' or source=='pet',apps=1,expires=130,duration=30}
    for k,x in pairs(extra or {}) do a[k]=x end
    return a
end
local B=F.bossAuras
local function row(unit) return button(unit).card.auras end
local function shown(unit)
    local r=row(unit)
    if not r or not r:IsShown() then return {} end
    local list={}
    for _,slot in ipairs(r.slots) do if slot:IsShown() then list[#list+1]=slot.icon.file end end
    return list
end
local function same(a,b) return table.concat(a,',')==table.concat(b,',') end

test('the settings: off by default, optional, next to bossFrames in the studio; the designer keeps ten',function()
    local S=F.settings
    local d=S.fields.bossAuras
    assert(d and d.default=='Off' and d.group=='Layout' and same(d.choices,{'Off','Mine','Group'}) and d.optional)
    local a=S.fields.arenaAuras
    assert(a and a.default=='Off' and a.group=='Layout' and same(a.choices,{'Off','Mine','Group'}) and a.optional)
    local c=S.fields.bossAuraCount
    assert(c and c.default==6 and c.group=='Layout' and c.optional and same(c.choices,{4,6,8}))
    assert(v.bossAuras=='Off' and v.arenaAuras=='Off' and v.bossAuraCount==6)
    local menu=read('FantasyGlassUI_Remastered_Options/Menu.lua')
    assert(menu:find('group%("Layout","Placement","[^"]*bossFrames[^"]*bossAuras bossAuraCount arenaAuras"'),'on the Placement line')
    local list=read('FantasyGlassUI_Remastered_Options/Frames.lua'):match('Opponents=(%b{})')
    local count=0 for _ in list:gmatch('"%w+"') do count=count+1 end
    assert(count==10,'the Opponents tab keeps ten controls: '..count)
    assert(B,'the boss debuffs part is loaded')
end)

owner.spec.start(owner)
exists.boss1,exists.boss2,exists.arena1=true,true,true
auras.boss1={aura(1,'player'),aura(2,'party1'),aura(3,'boss2'),aura(4,'pet'),aura(5,'raid7'),aura(6,'nameplate4'),aura(7,nil)}
auras.arena1={aura(11,'player'),aura(12,'party1')}

test('off by default: no icons on any boss',function()
    fire('@settings')
    fire('UNIT_AURA','boss1',{isFullUpdate=true})
    assert(#shown('boss1')==0 and #shown('arena1')==0)
    local _,base,step,_,_,line=O.geometry(v)
    assert(step==base+line+8,'no room kept for a row that is off')
end)

test('Mine: only the debuffs the player (and their pet) cast',function()
    v.bossAuras='Mine' fire('@settings')
    assert(same(shown('boss1'),{'icon1','icon4'}),table.concat(shown('boss1'),','))
    assert(#shown('arena1')==0,'the arena frames have their own choice')
end)

test('Group: the player and any group member, never the boss or an unknown source',function()
    v.bossAuras='Group' fire('@settings')
    assert(same(shown('boss1'),{'icon1','icon2','icon4','icon5','icon6'}),table.concat(shown('boss1'),','))
end)

test('Group with a secret source falls back to the player\'s own',function()
    auras.boss1[3].source=secret('boss2')
    fire('UNIT_AURA','boss1',{isFullUpdate=true})
    assert(same(shown('boss1'),{'icon1','icon4'}),table.concat(shown('boss1'),','))
    auras.boss1[3].source='boss2'
    fire('UNIT_AURA','boss1',{isFullUpdate=true})
    assert(#shown('boss1')==5)
end)

test('the icon cap: bossAuraCount icons at most',function()
    local many={}
    for i=1,12 do many[i]=aura(100+i,'player') end
    auras.boss2=many
    fire('UNIT_AURA','boss2')
    assert(#shown('boss2')==6,'six by default: '..#shown('boss2'))
    for _,cap in ipairs({4,8}) do
        v.bossAuraCount=cap fire('@settings')
        assert(#shown('boss2')==cap,cap..': '..#shown('boss2'))
    end
    v.bossAuraCount=6 fire('@settings')
end)

test('timers go to the Cooldown; secret fields are never compared or added',function()
    local slot=row('boss1').slots[1]
    assert(slot.cd.cd and slot.cd.cd.object.durationObject==1,'the game\'s duration object')
    assert(slot.cd.hideNumbers==false,'the game\'s own countdown numbers')
    durationApi=false
    fire('UNIT_AURA','boss1',{isFullUpdate=true})
    assert(slot.cd.cd[1]==100 and slot.cd.cd[2]==30,'a readable start and length')
    auras.boss1[1]=aura(1,'player',{icon=secret('sicon'),expires=secret(130),duration=secret(30),apps=secret(3),id=1})
    fire('UNIT_AURA','boss1',{isFullUpdate=true})
    assert(isSecret(slot.icon.file),'the secret icon goes to the texture')
    assert(isSecret(slot.cd.cd.expires) and isSecret(slot.cd.cd.duration),'secret times go to the Cooldown as they are')
    assert(isSecret(slot.count.text),'a secret count goes to SetText')
    durationApi=true
    fire('UNIT_AURA','boss1',{isFullUpdate=true})
    assert(slot.cd.cd.object.durationObject==1)
    auras.boss1[1]=aura(1,'player',{expires=0,duration=0})
    durationApi=false
    fire('UNIT_AURA','boss1',{isFullUpdate=true})
    assert(slot.cd.cd==nil,'no timer for a debuff without one')
    durationApi=true
    auras.boss1[1]=aura(1,'player',{apps=4})
    fire('UNIT_AURA','boss1',{isFullUpdate=true})
    assert(slot.count.text=='4')
end)

test('UNIT_AURA\'s update info skips work that changes nothing',function()
    queries=0
    fire('UNIT_AURA','boss1',{isFullUpdate=false,addedAuras={{isHarmful=false,auraInstanceID=90}}})
    fire('UNIT_AURA','boss1',{isFullUpdate=false,updatedAuraInstanceIDs={3}})
    fire('UNIT_AURA','boss1',{isFullUpdate=false,removedAuraInstanceIDs={77}})
    assert(queries==0,'nothing to read: '..queries)
    fire('UNIT_AURA','boss1',{isFullUpdate=false,updatedAuraInstanceIDs={2}})
    assert(queries>0,'a shown debuff changed')
    queries=0
    fire('UNIT_AURA','boss1',{isFullUpdate=false,addedAuras={{isHarmful=true,auraInstanceID=91}}})
    assert(queries>0,'a new debuff')
    queries=0
    fire('UNIT_AURA','boss1',{isFullUpdate=false,addedAuras={{isHarmful=secret(true)}}})
    assert(queries>0,'a secret answer is read')
    queries=0
    fire('UNIT_AURA','boss1',{isFullUpdate=false,removedAuraInstanceIDs={secret(1)}})
    assert(queries>0,'a secret id is read')
    queries=0
    fire('UNIT_AURA','target',{isFullUpdate=true})
    fire('UNIT_AURA',secret('boss1'),{isFullUpdate=true})
    assert(queries==0,'other units are not read')
end)

test('in a fight the icons update and nothing protected is touched',function()
    combat=true
    blocked={}
    table.insert(auras.boss1,1,aura(50,'player'))
    fire('UNIT_AURA','boss1',{isFullUpdate=true})
    assert(shown('boss1')[1]=='icon50','updated in the fight')
    v.bossAuraCount=4 fire('@settings')
    assert(#shown('boss1')==6,'a new layout waits for the fight to end')
    assert(#blocked==0,'nothing protected: '..table.concat(blocked,','))
    combat=false
    for _,f in ipairs(made) do if f.events and f.events.PLAYER_REGEN_ENABLED and f.OnEvent then f.OnEvent(f,'PLAYER_REGEN_ENABLED') end end
    assert(#shown('boss1')==4,'laid out after it: '..#shown('boss1'))
    v.bossAuraCount=6 fire('@settings')
    table.remove(auras.boss1,1)
end)

test('rows never overlap the next boss frame',function()
    for _,casts in ipairs({true,false}) do
        for _,size in ipairs({100,150,200}) do
            v.opponentCasts,v.font=casts,size fire('@settings')
            local _,base,step,_,_,line=O.geometry(v)
            local r=row('boss1')
            assert(r.y and r.h,'placed')
            local top=-r.y
            local bottom=top+r.h
            assert(bottom<=step,'row bottom '..bottom..' past the next frame at '..step)
            assert(top>=base+line*(casts and 1 or 0),'below the card and its cast line')
            local b1,b2=button('boss1'),button('boss2')
            assert(b1.y-b2.y==step,'the next frame one step down')
            for _,slot in ipairs(r.slots) do if slot:IsShown() then assert(slot.x+slot.w<=b1.w,'inside the frame\'s width') end end
        end
    end
    v.opponentCasts,v.font=true,100 fire('@settings')
end)

test('arena frames: their own choice, the same code',function()
    v.arenaAuras='Mine' fire('@settings')
    fire('UNIT_AURA','arena1')
    assert(same(shown('arena1'),{'icon11'}))
    v.arenaAuras='Group' fire('@settings')
    assert(same(shown('arena1'),{'icon11','icon12'}))
    v.arenaAuras,v.bossAuras='Off','Off' fire('@settings')
    assert(#shown('arena1')==0 and #shown('boss1')==0,'off again: cleared')
    local _,base,step,_,_,line=O.geometry(v)
    assert(step==base+line+8)
end)

test('a boss that leaves takes its row with it',function()
    v.bossAuras='Mine' fire('@settings')
    assert(#shown('boss1')>0)
    exists.boss1=false fire('INSTANCE_ENCOUNTER_ENGAGE_UNIT')
    assert(not button('boss1').card:IsShown())
    v.bossAuras='Off' fire('@settings')
end)
print(n..' boss debuff checks passed')

