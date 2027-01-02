-- (17.0 in Fantasy Glass UI: range fade) Party and raid members you can't reach fade out (rangeFade, Off by default;
-- rangeAlpha is the faded opacity). UnitInRange decides; a secret answer is never compared: it goes to the game's
-- own SetAlphaFromBoolean, or the card stays at full opacity. The player's own row never fades, dead and offline
-- rows keep their look, a secure frame is never touched, and the ticker runs only while the setting is on in a group.
-- This loads 17.0's settings and Group.lua in a small stand-in for the game.
unpack=unpack or table.unpack
local n=0
local function test(name,fn) fn(); n=n+1; print('PASS range17: '..name) end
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

-- Widgets: a plain card (SetAlpha, maybe SetAlphaFromBoolean) and a protected one that refuses in a fight.
local combat=false
local clocks={}
local function frame(opts)
    local f={alpha=1,shown=true,sets=0}
    function f:SetAlpha(a) if self.protected and combat then error('protected frame touched in combat') end
        assert(type(a)=='number','plain alpha') self.alpha=a self.sets=self.sets+1 end
    function f:GetAlpha() return self.alpha end
    function f:IsShown() return self.shown end
    function f:IsVisible() return self.shown end
    function f:IsProtected() return self.protected==true end
    function f:SetScript(k,fn) self[k]=fn end
    function f:RegisterEvent() end
    function f:UnregisterEvent() end
    if opts and opts.boolean then
        function f:SetAlphaFromBoolean(v,yes,no) self.fromBool={v,yes,no} end
    end
    if opts and opts.protected then f.protected=true end
    return f
end
function CreateFrame() local f=frame() clocks[#clocks+1]=f return f end
function InCombatLockdown() return combat end

-- The game's group.
local range={}          -- unit -> {inside, checked}
local grouped,raided=true,false
local dead,offline={},{}
function UnitInRange(u) local r=range[u] if not r then return false,false end return r[1],r[2] end
function UnitIsUnit(a,b) return a==b or (a=='raid3' and b=='player') end
function UnitExists() return true end
function UnitIsDeadOrGhost(u) return dead[u]==true end
function UnitIsConnected(u) return not offline[u] end
function IsInGroup() return grouped end
function IsInRaid() return raided end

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
-- (17.0 speed) the runtime's shared ticker: R.every(name, seconds, fn) / R.quiet(name)
local tickers={}
function F.runtime.every(name,s,fn) tickers[name]={every=s,fn=fn,waited=0} return true end
function F.runtime.quiet(name) local had=tickers[name]~=nil tickers[name]=nil return had end
local function tick(name,dt)
    local t=tickers[name]
    if t then t.waited=t.waited+dt if t.waited>=t.every then local w=t.waited t.waited=0 t.fn(w) end end
end
local function fire(ev,...) for _,fn in pairs(listeners[ev] or {}) do fn(ev,...) end end
F.ui,F.layout={},{}
for _,file in ipairs({'Client/Capabilities.lua','Configuration/Settings.lua','Gameplay/Group.lua'}) do
    assert(loadfile('FantasyGlassUI_Remastered/'..file))('FantasyGlassUI_Remastered',F)
end
local G=F.group
local fields=F.settings.fields

-- The cards: four party rows (party1..4), the player's own row, a raid of four and the target card.
local party={}
for i=1,4 do party['party'..i]=frame() party['party'..i].groupKind='Party' party['party'..i].eligible=true end
party.player=frame() party.player.groupKind='Party' party.player.eligible=true
party.party2=frame({boolean=true}) party.party2.groupKind='Party' party.party2.eligible=true
local target=frame() target.eligible=true
F.units={party=party,partyOrder={'player','party1','party2','party3','party4'},cards={target=target,party1=party.party1}}
local cells={}
for i=1,4 do cells[i]=frame() cells[i].groupKind='Raid' cells[i].raidToken='raid'..i end
F.raid={cells=cells,count=0,tokens={raid1=1,raid2=2,raid3=3,raid4=4}}
F.current=F.settings.resolve({})
local v=F.current
v.hud,v.party,v.raid=true,true,true

test('the settings: rangeFade Off / Party and raid / All, Off by default; rangeAlpha 45 by default; both optional',function()
    local d=assert(fields.rangeFade,'a rangeFade setting')
    assert(d.default=='Off' and d.optional)
    local seen={}
    for _,c in ipairs(d.choices) do seen[c]=true end
    assert(seen.Off and seen['Party and raid'] and seen.All and #d.choices==3)
    local a=assert(fields.rangeAlpha,'a rangeAlpha setting')
    assert(a.default==45 and a.optional)
    for _,c in ipairs(a.choices) do assert(c>=30 and c<=80) end
    assert(F.settings.valid('rangeAlpha',45) and not F.settings.valid('rangeAlpha',5))
    assert(G.fadeAlpha(v)==.45)
    v.rangeAlpha=30 assert(G.fadeAlpha(v)==.3)
    v.rangeAlpha=secret(30) assert(G.fadeAlpha(v)==.45,'a strange value reads the default')
    v.rangeAlpha=45
end)

test('off by default: nothing fades, and no ticker runs',function()
    range.party1={false,true}
    assert(not owners.GroupRange.spec.wanted(),'not wanted while Off')
    G.fade(party.party1,'party1')
    assert(party.party1.alpha==1)
end)

test('in range full opacity, out of range faded to rangeAlpha; unchecked stays full',function()
    v.rangeFade='Party and raid'
    range.party1={false,true} range.party3={true,true} range.party4={false,false}
    G.fade(party.party1,'party1') assert(party.party1.alpha==.45,'far member fades')
    G.fade(party.party3,'party3') assert(party.party3.alpha==1,'near member stays')
    G.fade(party.party4,'party4') assert(party.party4.alpha==1,'no range check: no guess')
    v.rangeAlpha=60 G.fade(party.party1,'party1') assert(party.party1.alpha==.6)
    range.party1={true,true} G.fade(party.party1,'party1') assert(party.party1.alpha==1,'back in range')
    v.rangeAlpha=45
end)

test('the player never fades, by token or as a raid member',function()
    range.player={false,true} range.raid3={false,true}
    G.fade(party.player,'player') assert(party.player.alpha==1)
    G.fade(cells[3],'raid3') assert(cells[3].alpha==1)
end)

test('dead and offline rows keep their own look',function()
    range.party1={false,true}
    party.party1.groupState='Dead' G.fade(party.party1,'party1') assert(party.party1.alpha==1)
    party.party1.groupState=nil
    offline.party1=true G.fade(party.party1,'party1') assert(party.party1.alpha==1)
    offline.party1=nil dead.party1=true G.fade(party.party1,'party1') assert(party.party1.alpha==1)
    dead.party1=nil
end)

test('a secret range answer is never compared: the game\'s boolean alpha, or full opacity',function()
    range.party2={secret(false),secret(true)}
    G.fade(party.party2,'party2')
    local b=assert(party.party2.fromBool,'SetAlphaFromBoolean used')
    assert(isSecret(b[1]) and b[2]==1 and b[3]==.45)
    range.party3={secret(false),secret(true)}
    party.party3.alpha=.45
    G.fade(party.party3,'party3')
    assert(party.party3.alpha==1,'no boolean alpha: full opacity')
    range.party3={true,true}
end)

test('target card only with All; party and raid only with Party and raid',function()
    range.target={false,true}
    v.rangeFade='Party and raid' G.fade(target,'target') assert(target.alpha==1)
    v.rangeFade='All' G.fade(target,'target') assert(target.alpha==.45)
    v.rangeFade='Party and raid' G.fade(target,'target') assert(target.alpha==1)
end)

test('the ticker runs only while the setting is on and a group exists, and stops when it is off',function()
    v.rangeFade='Party and raid'
    local o=owners.GroupRange
    assert(o.spec.wanted())
    o.spec.start(o)
    assert(tickers.GroupRange,'ticking in a group (the shared ticker)')
    range.party1={true,true} tick('GroupRange',.5) range.party1={false,true}
    tick('GroupRange',.1) assert(party.party1.alpha==1,'throttled')
    tick('GroupRange',.25) assert(party.party1.alpha==.45,'swept after the throttle')
    grouped=false fire('GROUP_ROSTER_UPDATE')
    assert(tickers.GroupRange==nil,'no group: no ticker')
    assert(party.party1.alpha==1,'leaving the group restores opacity')
    grouped=true fire('GROUP_ROSTER_UPDATE')
    assert(tickers.GroupRange,'back in a group')
    range.party1={false,true} fire('UNIT_IN_RANGE_UPDATE','party1')
    assert(party.party1.alpha==.45,'the range event updates that card')
    fire('UNIT_IN_RANGE_UPDATE',secret('party1'))
    v.rangeFade='Off'
    assert(not o.spec.wanted())
    o.spec.stop(o)
    assert(tickers.GroupRange==nil,'setting off: no ticker')
    assert(party.party1.alpha==1,'turning it off restores every card')
end)

test('raid cells fade by their raid token',function()
    v.rangeFade='Party and raid' raided=true
    F.raid.count=2
    range.raid1={false,true} range.raid2={true,true}
    G.fadeAll()
    assert(cells[1].alpha==.45 and cells[2].alpha==1)
    assert(cells[4].alpha==1,'cells past the roster are untouched')
    raided=false F.raid.count=0
    G.fadeAll(true)
    assert(cells[1].alpha==1,'reset')
end)

test('works in combat: a secure frame is never touched, plain cards still fade',function()
    combat=true
    local secure=frame({protected=true}) secure.groupKind='Party'
    range.party1={false,true}
    G.fade(secure,'party1')
    assert(secure.sets==0,'secure frame left alone')
    G.fade(party.party1,'party1')
    assert(party.party1.alpha==.45)
    combat=false
    v.rangeFade='Off' G.fadeAll(true)
end)

test('the studio, the designer and the words',function()
    local menu=read('FantasyGlassUI_Remastered_Options/Menu.lua')
    local line=assert(menu:match('group%("Layout","Party and raid","([^"]*)"'))
    assert((' '..line..' '):find(' rangeFade ') and (' '..line..' '):find(' rangeAlpha '))
    local frames=read('FantasyGlassUI_Remastered_Options/Frames.lua')
    assert(frames:match('Party={[^}]*"rangeFade"') and frames:match('Raid={[^}]*"rangeFade"'))
    assert(frames:find('F%.group%.fadeAlpha'),'the designer preview fades a sample member')
    local words=read('FantasyGlassUI_Remastered_Locales/Languages.lua')
    assert(words:find('local rangeTerms={',1,true) and words:find('ipairs(rangeTerms)',1,true))
    for _,k in ipairs({'Range fade','Faded opacity %'}) do
        local row=assert(words:match('\n%s*{"'..k:gsub('%%','%%%%')..'",([^\n]*)},'),k)
        local count=1
        for _ in row:gmatch('","') do count=count+1 end
        assert(count==8,k..' in eight languages')
    end
end)
assert(n==11)
