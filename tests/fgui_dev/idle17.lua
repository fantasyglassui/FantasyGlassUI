-- (17.0 in Fantasy Glass UI: quiet when idle) Out of a fight, at full health and power, with no target, no cast,
-- nobody in the group fighting and the pointer off the HUD, 17.0's pieces rest at restAlpha % after a short delay,
-- and come back to full at once when anything happens. restFade: Off (default) / Frames / Frames and bars.
-- A secret amount counts as "something is happening". Range fade and this multiply. A secure frame is only
-- changed out of a fight and is back at full the moment one starts. The studio and Move keep everything at full.
-- This loads 17.0's settings, Group.lua and Gameplay/Resting.lua in a small stand-in for the game.
unpack=unpack or table.unpack
local n=0
local function test(name,fn) fn(); n=n+1; print('PASS idle17: '..name) end
local function read(p) local f=assert(io.open(p,'rb')) local s=f:read('*a') f:close() return s end

-- A secret: any comparison, sum, join or conversion of it is an error, as in the game.
local smt={}
local function boom() error('secret value used in a comparison',2) end
for _,k in ipairs({'__lt','__le','__add','__sub','__mul','__div','__mod','__pow','__unm','__concat','__len','__tostring','__call'}) do smt[k]=boom end
smt.__eq=boom
smt.__index=function() error('secret value indexed',2) end
local function secret(v) return setmetatable({v},smt) end
local function isSecret(v) return getmetatable(v)==smt end
function issecretvalue(v) return isSecret(v) end

-- Widgets: plain frames and regions record their alpha; a protected one refuses anything in a fight.
local combat=false
local function region()
    local r={alpha=1}
    function r:SetAlpha(a) assert(type(a)=='number','plain alpha') self.alpha=a end
    function r:GetAlpha() return self.alpha end
    return r
end
local function frame(opts)
    local f={alpha=1,shown=true,sets=0,over=false}
    function f:SetAlpha(a) if self.protected and combat then error('protected frame touched in combat') end
        assert(type(a)=='number','plain alpha') self.alpha=a self.sets=self.sets+1 end
    function f:GetAlpha() return self.alpha end
    function f:IsShown() return self.shown end
    function f:IsVisible() return self.shown end
    function f:IsMouseOver() return self.over end
    function f:IsProtected() return self.protected==true end
    function f:SetScript(k,fn) self[k]=fn end
    function f:RegisterEvent() end
    function f:UnregisterEvent() end
    function f:Show() self.shown=true end
    function f:Hide() self.shown=false end
    if opts and opts.protected then f.protected=true end
    if opts and opts.boolean then function f:SetAlphaFromBoolean(v,yes,no) self.fromBool={v,yes,no} end end
    if opts and opts.card then f.amount=region() f.power=region() end
    return f
end
function CreateFrame() return frame() end
function InCombatLockdown() return combat end

-- The game: the player, the target and the group.
local me={hp=1000,max=1000,pp=100,ppmax=100,kind='MANA',cast=nil,channel=nil,fighting=false}
local hasTarget=false
local grouped,raided=false,false
local groupFighting={}
local range={}
function UnitHealth(u) if u=='player' then return me.hp end return 1 end
function UnitHealthMax(u) if u=='player' then return me.max end return 1 end
function UnitPower(u) if u=='player' then return me.pp end return 1 end
function UnitPowerMax(u) if u=='player' then return me.ppmax end return 1 end
function UnitPowerType(u) if u=='player' then return 0,me.kind end end
function UnitCastingInfo(u) if u=='player' then return me.cast end end
function UnitChannelInfo(u) if u=='player' then return me.channel end end
function UnitAffectingCombat(u) if u=='player' then return me.fighting end return groupFighting[u]==true end
function UnitExists(u) if u=='target' then return hasTarget end return true end
function UnitIsUnit(a,b) return a==b end
function UnitIsDeadOrGhost() return false end
function UnitIsConnected() return true end
function UnitInRange(u) local r=range[u] if not r then return true,true end return r[1],r[2] end
function IsInGroup() return grouped end
function IsInRaid() return raided end
function GetNumGroupMembers() return grouped and 3 or 0 end

-- 17.0's own files, and a small stand-in for the rest of it.
local F={text={},health={missing={},ready={}}}
_G.FantasyGlassUI17=F
function F.T(k) return k end
function F.finite(v) return type(v)=='number' and v==v and v>-math.huge and v<math.huge end
function F.clean(s,max) return type(s)=='string' and #s>0 and #s<=(max or 64) end
function F.copy(t) if type(t)~='table' then return t end local c={} for k,v in pairs(t) do c[k]=F.copy(v) end return c end
function F.try(_,_,fn,...) return pcall(fn,...) end
local owners,listeners={},{}
F.runtime={owners=owners}
function F.runtime.register(name,spec) local o={name=name,spec=spec} owners[name]=o return o end
function F.runtime.on(o,ev,fn) listeners[ev]=listeners[ev] or {} listeners[ev][o.name]=fn return true end
function F.runtime.schedule(_,_,_,fn) fn() return true end
function F.runtime.cancel() end
function F.runtime.stop(o) o.stopped=true end
function F.runtime.combatReady() return true end
local function fire(ev,...)
    if ev=='PLAYER_REGEN_DISABLED' then F.client.combat=true elseif ev=='PLAYER_REGEN_ENABLED' then F.client.combat=nil end
    for _,fn in pairs(listeners[ev] or {}) do fn(ev,...) end
end
F.ui,F.layout={},{}
for _,file in ipairs({'Client/Capabilities.lua','Configuration/Settings.lua','Gameplay/Group.lua','Gameplay/Resting.lua'}) do
    assert(loadfile('FantasyGlassUI_Remastered/'..file),file)('FantasyGlassUI_Remastered',F)
end
local G,Rest=F.group,assert(F.rest,'F.rest: the resting module')
local fields=F.settings.fields

-- The HUD: player and target cards, a party row, the player's own party row, a linked card, the cast bars, the
-- class point strip, the aura rows, the action monitor, the raid grid and a secure boss frame.
local player,target=frame({card=true}),frame({card=true})
target.shown=false
local party1=frame({card=true}) party1.groupKind='Party' party1.eligible=true party1.shown=false
local selfRow=frame({card=true}) selfRow.groupKind='Party' selfRow.eligible=true selfRow.shown=false
local linked=frame({card=true})
F.units={root=frame(),cards={player=player,target=target,party1=party1},party={party1=party1,player=selfRow},partyOrder={}}
local playerCast,targetCast=frame(),frame()
playerCast.shown=false targetCast.shown=false
local slot=frame()
F.encounter={castBars={player=playerCast,target=targetCast},slots={slot},additional={linked},tokens={focus=1}}
local strip,buffs=frame(),frame()
F.readouts={strip=strip,rows={player=buffs}}
local raidRoot=frame()
raidRoot.shown=false
F.raid={root=raidRoot,cells={},count=0,tokens={}}
local boss=frame({protected=true})
F.opponents={buttons={boss1=boss}}
local hub={panel=frame(),moving=false}
hub.panel.shown=false
F.providers={providers={Options=hub}}
F.current=F.settings.resolve({})
local v=F.current
v.hud,v.party,v.raid=true,true,true
local o=owners.RestFade

local function quiet(seconds) for _=1,math.floor(seconds/.05+.5) do Rest.tick(.05) end end
local function start() v.restFade='Frames and bars' if o.stopped or not Rest.active then o.stopped=nil o.spec.start(o) end end
local function reset()
    me.hp,me.max,me.pp,me.ppmax,me.kind,me.cast,me.channel,me.fighting=1000,1000,100,100,'MANA',nil,nil,false
    hasTarget,grouped,raided,combat,F.client.combat=false,false,false,false,nil
    groupFighting={} hub.panel.shown,hub.moving=false,false player.over=false
    v.restFade,v.restAlpha,v.rangeFade,v.motion='Frames and bars',40,'Off','Subtle'
    Rest.wake(true)
end

test('the settings: restFade Off / Frames / Frames and bars, Off by default; restAlpha 40, 20-80; both optional, in Comfort',function()
    local d=assert(fields.restFade,'a restFade setting')
    assert(d.default=='Off' and d.optional and d.group=='Comfort')
    assert(#d.choices==3 and d.choices[1]=='Off' and d.choices[2]=='Frames' and d.choices[3]=='Frames and bars')
    local a=assert(fields.restAlpha,'a restAlpha setting')
    assert(a.default==40 and a.optional and a.group=='Comfort')
    for _,c in ipairs(a.choices) do assert(c>=20 and c<=80) end
    assert(Rest.alpha({restAlpha=40})==.4 and Rest.alpha({restAlpha=20})==.2)
    assert(Rest.alpha({restAlpha=5})==.4 and Rest.alpha({restAlpha=secret(30)})==.4,'a strange value reads the default')
end)

test('off by default: not wanted, nothing fades however long it is quiet',function()
    assert(v.restFade=='Off')
    assert(not o.spec.wanted(),'not wanted while Off')
    o.spec.start(o)
    quiet(5)
    assert(player.alpha==1 and strip.alpha==1 and boss.alpha==1)
    o.spec.stop(o)
end)

test('all quiet: nothing before the delay, then the pieces rest at restAlpha',function()
    reset() start()
    assert(o.spec.wanted())
    quiet(1)
    assert(player.alpha==1,'still full inside the delay')
    quiet(3)
    assert(math.abs(player.alpha-.4)<1e-6,'player card rests: '..player.alpha)
    assert(math.abs(strip.alpha-.4)<1e-6 and math.abs(slot.alpha-.4)<1e-6 and math.abs(buffs.alpha-.4)<1e-6,'bars rest too')
    assert(math.abs(linked.alpha-.4)<1e-6 and math.abs(raidRoot.alpha-.4)<1e-6)
    assert(math.abs(boss.alpha-.4)<1e-6,'a secure frame out of a fight: alpha only')
end)

test('the fade is smooth (a shared ticker), or a jump with Still motion',function()
    reset() start()
    quiet(2.4)
    local mid=player.alpha
    assert(mid<1 and mid>.4,'between full and resting: '..mid)
    quiet(2)
    assert(math.abs(player.alpha-.4)<1e-6)
    reset() v.motion='Still' quiet(2.5)
    assert(math.abs(player.alpha-.4)<1e-6,'Still: straight to rest')
end)

test('Frames alone leaves the bars at full',function()
    reset() v.restFade='Frames'
    quiet(4)
    assert(math.abs(player.alpha-.4)<1e-6)
    assert(strip.alpha==1 and slot.alpha==1 and buffs.alpha==1 and playerCast.alpha==1,'bars stay')
end)

test('resting hides the full-health value and a power line that means nothing at rest; waking brings them back',function()
    reset() me.kind='ENERGY'
    quiet(4)
    assert(player.amount.alpha==0,'full-health number hidden')
    assert(player.power.alpha==0,'full energy line hidden')
    hasTarget=true fire('PLAYER_TARGET_CHANGED')
    assert(player.amount.alpha==1 and player.power.alpha==1,'back at once')
    reset() me.kind='RAGE' me.pp=0
    quiet(4)
    assert(math.abs(player.alpha-.4)<1e-6,'no rage at rest is quiet')
    assert(player.power.alpha==0)
    reset() me.kind='MANA'
    quiet(4)
    assert(player.amount.alpha==0 and player.power.alpha==1,'a full mana line stays')
    reset()
end)

test('every trigger restores full opacity at once',function()
    local function rested() reset() quiet(4) assert(math.abs(player.alpha-.4)<1e-6) end
    local function full(why) assert(player.alpha==1 and strip.alpha==1 and slot.alpha==1,why) end
    rested() hasTarget=true fire('PLAYER_TARGET_CHANGED') full('a target')
    rested() combat=true fire('PLAYER_REGEN_DISABLED') full('combat') combat=false fire('PLAYER_REGEN_ENABLED')
    rested() me.hp=900 fire('UNIT_HEALTH','player') full('health below full')
    rested() me.pp=50 fire('UNIT_POWER_UPDATE','player') full('power below full')
    rested() me.cast='Fireball' fire('UNIT_SPELLCAST_START','player') full('a cast')
    rested() me.channel='Drain' fire('UNIT_SPELLCAST_CHANNEL_START','player') full('a channel')
    rested() player.over=true Rest.tick(.2) full('the pointer over a piece')
    rested() grouped=true groupFighting.party2=true Rest.tick(.2) full('the group fights')
    rested() me.fighting=true Rest.tick(.2) full('the player is in combat')
    reset()
    quiet(4) me.kind='RAGE' me.pp=20 Rest.tick(.2) full('rage above its rest')
    reset()
end)

test('a secret amount or answer counts as something happening: full opacity, never compared',function()
    reset()
    me.hp=secret(1000) quiet(5) assert(player.alpha==1,'secret health') me.hp=1000
    reset() me.max=secret(1000) quiet(5) assert(player.alpha==1,'secret maximum') me.max=1000
    reset() me.pp=secret(100) quiet(5) assert(player.alpha==1,'secret power') me.pp=100
    reset() me.cast=secret('x') quiet(5) assert(player.alpha==1,'secret cast') me.cast=nil
    reset() hasTarget=secret(false) quiet(5) assert(player.alpha==1,'secret target answer') hasTarget=false
    reset() me.kind=secret('MANA') quiet(5) assert(player.alpha==1,'secret power kind') me.kind='MANA'
    reset() fire('UNIT_HEALTH',secret('player')) quiet(5) assert(math.abs(player.alpha-.4)<1e-6,'a secret unit token is ignored')
    reset()
end)

test('range fade and resting multiply; neither undoes the other',function()
    reset() grouped=true v.rangeFade='Party and raid' v.rangeAlpha=50
    party1.shown=true range.party1={false,true}
    G.fade(party1,'party1')
    assert(party1.alpha==.5,'range fade alone')
    quiet(4)
    assert(math.abs(party1.alpha-.2)<1e-6,'0.5 x 0.4: '..party1.alpha)
    G.fade(party1,'party1')
    assert(math.abs(party1.alpha-.2)<1e-6,'a range sweep keeps the rest')
    range.party1={true,true} G.fade(party1,'party1')
    assert(math.abs(party1.alpha-.4)<1e-6,'in range: the rest alone')
    range.party1={false,true} G.fade(party1,'party1')
    hasTarget=true fire('PLAYER_TARGET_CHANGED')
    assert(party1.alpha==.5,'waking leaves the range fade: '..party1.alpha)
    hasTarget=false
    -- a secret range answer: the game's boolean alpha gets both ends multiplied
    local p2=frame({card=true,boolean=true}) p2.groupKind='Party' p2.eligible=true
    F.units.party.party2,F.units.cards.party2=p2,p2
    range.party2={secret(false),secret(true)}
    reset() grouped=true v.rangeFade='Party and raid' v.rangeAlpha=50
    quiet(4)
    local b=assert(p2.fromBool,'boolean alpha used')
    assert(isSecret(b[1]) and math.abs(b[2]-.4)<1e-6 and math.abs(b[3]-.2)<1e-6,'both ends rest')
    F.units.party.party2,F.units.cards.party2=nil,nil
    party1.shown=false
    reset()
end)

test('nothing secure is touched in a fight; at its start the secure frame is already back at full',function()
    reset() quiet(4)
    assert(math.abs(boss.alpha-.4)<1e-6)
    -- the game sends PLAYER_REGEN_DISABLED just before its lockdown begins
    fire('PLAYER_REGEN_DISABLED') combat=true
    assert(boss.alpha==1,'full the moment a fight begins')
    local sets=boss.sets
    quiet(5) player.over=true Rest.tick(.2) player.over=false
    hasTarget=true fire('PLAYER_TARGET_CHANGED') hasTarget=false fire('PLAYER_TARGET_CHANGED')
    assert(boss.sets==sets,'no secure change while the fight lasts')
    assert(player.alpha==1,'and nothing rests in a fight')
    combat=false fire('PLAYER_REGEN_ENABLED')
    reset()
end)

test('the studio or Move open keeps everything at full',function()
    reset() quiet(4) assert(math.abs(player.alpha-.4)<1e-6)
    hub.panel.shown=true Rest.tick(.2)
    assert(player.alpha==1,'studio open: at once')
    quiet(5) assert(player.alpha==1,'and it stays')
    hub.panel.shown=false hub.moving=true quiet(5) assert(player.alpha==1,'Move')
    hub.moving=false F.moveMode={active=true} quiet(5) assert(player.alpha==1,'Move mode')
    F.moveMode=nil
    reset()
end)

test('turning it off puts everything back and stops the ticker',function()
    reset() quiet(4)
    v.restFade='Off'
    assert(not o.spec.wanted())
    o.spec.stop(o)
    assert(player.alpha==1 and strip.alpha==1 and boss.alpha==1 and player.amount.alpha==1)
    assert(not Rest.clock or Rest.clock.OnUpdate==nil,'no ticker')
end)

test('the studio menu, the load order and the words',function()
    local menu=read('FantasyGlassUI_Remastered_Options/Menu.lua')
    assert(menu:find('join("Comfort","Reading","restFade restAlpha")',1,true),'joined to Comfort')
    local toc=read('FantasyGlassUI_Remastered_Extras/FantasyGlassUI_Remastered_Extras.toc')   -- (17.0: the extras folder, load on demand)
    assert(toc:find('Gameplay\\Resting.lua',1,true),'listed in the toc')
    local words=read('FantasyGlassUI_Remastered_Locales/Languages.lua')
    assert(words:find('local idleTerms={',1,true) and words:find('ipairs(idleTerms)',1,true))
    for _,k in ipairs({'Quiet when idle','Resting opacity %','Frames and bars'}) do
        local row=assert(words:match('\n%s*{"'..k:gsub('%%','%%%%')..'",([^\n]*)},'),k)
        local count=1
        for _ in row:gmatch('","') do count=count+1 end
        assert(count==8,k..' in eight languages')
    end
end)
assert(n==13)
