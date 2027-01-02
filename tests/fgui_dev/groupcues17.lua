-- (17.0 in Fantasy Glass UI: group cues) Party rows and raid cells can show two cues, both Off by default:
-- dispelCue, a border in the debuff type's colour (Magic, Curse, Poison, Disease, Bleed) on a member who carries a
-- debuff the player's own class and spec can remove right now, and aggroCue, a red edge along the top while a member
-- holds threat (UnitThreatSituation 2-3), a softer one at 1. Information only: only 17.0's plain cards change, never a
-- secure frame, so it works in a fight. A secret type or threat is never compared: the type's colour then comes from
-- the game's own colour curve (GetAuraDispelTypeColor), and a secret threat shows nothing.
-- This loads 17.0's settings, Group.lua and Units.lua in a small stand-in for the game.
unpack=unpack or table.unpack
local n=0
local function test(name,fn) fn(); n=n+1; print('PASS groupcues17: '..name) end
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

-- Widgets: a plain card with textures, and a protected frame that refuses in a fight.
local combat=false
local function texture(parent)
    local t={shown=true,parent=parent}
    local function guard() if parent.protected and combat then error('protected frame touched in combat') end end
    function t:SetColorTexture(r,g,b,a) guard() self.colour={r,g,b,a} end
    function t:SetVertexColor(r,g,b,a) guard() self.vertex={r,g,b,a} end
    function t:SetTexture(f) self.file=f end
    function t:SetPoint(_,_,_,x,y) self.x,self.y=x,y end
    function t:ClearAllPoints() end
    function t:SetSize(w,h) self.w,self.h=w,h end
    function t:SetDrawLayer(l) self.layer=l end
    function t:Show() guard() self.shown=true end
    function t:Hide() guard() self.shown=false end
    function t:IsShown() return self.shown end
    return t
end
local function frame(opts)
    local f={alpha=1,shown=true,w=200,h=40,textures={}}
    function f:CreateTexture(_,layer) local t=texture(self) t.layer=layer self.textures[#self.textures+1]=t return t end
    function f:SetAlpha(a) self.alpha=a end
    function f:GetAlpha() return self.alpha end
    function f:GetWidth() return self.w end
    function f:GetHeight() return self.h end
    function f:IsShown() return self.shown end
    function f:IsVisible() return self.shown end
    function f:IsProtected() return self.protected==true end
    function f:SetScript(k,fn) self[k]=fn end
    function f:RegisterEvent() end
    function f:UnregisterEvent() end
    if opts and opts.protected then f.protected=true end
    return f
end
function CreateFrame() return frame() end
function InCombatLockdown() return combat end
function GetBuildInfo() return '12.0.7','1','x',120007 end

-- The game: the player's class and spells, each member's debuffs and threat.
local class='PRIEST'
local known={}
local auras={}             -- unit -> list of {dispelName=, auraInstanceID=, raid=true when the player can remove it}
local threat={}
local dead={}
local raidFilter=true      -- false: the client refuses "HARMFUL|RAID"
local queries=0
function UnitClass() return 'Class',class end
C_SpellBook={IsSpellKnown=function(id) return known[id]==true end}
Enum={SpellBookSpellBank={Player=0,Pet=1},LuaCurveType={Step=1}}
function UnitExists() return true end
function UnitIsDeadOrGhost(u) return dead[u]==true end
function UnitIsConnected() return true end
function UnitThreatSituation(u) return threat[u] end
function IsInGroup() return true end
function IsInRaid() return false end
C_UnitAuras={GetAuraDataByIndex=function(u,i,filter)
    queries=queries+1
    if filter=='HARMFUL|RAID' then
        if not raidFilter then error('bad filter') end
        local k=0
        for _,a in ipairs(auras[u] or {}) do if a.raid then k=k+1 if k==i then return a end end end
        return nil
    end
    return (auras[u] or {})[i]
end}
-- The game's colour of a (possibly secret) type: the curve's point for the type's index.
local index={Magic=1,Curse=2,Disease=3,Poison=4,Bleed=11}
function C_UnitAuras.GetAuraDispelTypeColor(u,id,curve)
    for _,a in ipairs(auras[u] or {}) do
        if a.auraInstanceID==id then
            local kind=a.dispelName
            if isSecret(kind) then kind=kind[1] end
            local c=curve.points[index[kind] or 0]
            return {GetRGBA=function() return secret(c[1]),secret(c[2]),secret(c[3]),secret(c[4]) end}
        end
    end
end
function CreateColor(r,g,b,a) return {r,g,b,a} end
C_CurveUtil={CreateColorCurve=function()
    local c={points={}}
    function c:SetType(t) self.type=t end
    function c:AddPoint(x,colour) self.points[x]=colour end
    return c
end}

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
function F.runtime.mark(_,_,_,fn) fn() return true end   -- (17.0 speed) one redraw per frame per unit
function F.runtime.cancel() end
function F.runtime.stop(o) o.stopped=true end
local function fire(ev,...) for _,fn in pairs(listeners[ev] or {}) do fn(ev,...) end end
F.ui,F.layout,F.style={},{},{root=''}
-- The player's spell book, as Encounter.lua reads it (E.knows).
F.encounter={knows=function(id) return known[id]==true end}
for _,file in ipairs({'Client/Capabilities.lua','Configuration/Settings.lua','Gameplay/Group.lua','Gameplay/Units.lua'}) do
    assert(loadfile('FantasyGlassUI_Remastered/'..file))('FantasyGlassUI_Remastered',F)
end
F.encounter={knows=function(id) return known[id]==true end}
local G=F.group
local fields=F.settings.fields
local ink=F.units.effectInk

local party={}
for i=1,4 do local f=frame() f.groupKind='Party' f.eligible=true party['party'..i]=f end
F.units.party=party
F.units.partyOrder={'party1','party2','party3','party4'}
local cells={}
for i=1,4 do local f=frame() f.groupKind='Raid' f.raidToken='raid'..i cells[i]=f end
F.raid={cells=cells,count=0,tokens={raid1=1,raid2=2,raid3=3,raid4=4}}
-- Units.format > G.format lays the cues out to each card's size.
for _,f in pairs(party) do G.cueLayout(f,200,40) end
for _,f in ipairs(cells) do G.cueLayout(f,120,30) end
F.current=F.settings.resolve({})
local v=F.current
v.hud,v.party,v.raid=true,true,true

local function rim(f) return f.cueRim end
local function rimShown(f) local r=rim(f) return r and r[1]:IsShown() end
local function rimColour(f) return rim(f)[1].vertex end
local function near(c,want) return math.abs(c[1]-want[1])<1e-6 and math.abs(c[2]-want[2])<1e-6 and math.abs(c[3]-want[3])<1e-6 end
local function edge(f) return f.cueEdge end
local function edgeShown(f) return f.cueEdge and f.cueEdge:IsShown() end

test('the settings: dispelCue and aggroCue, Off by default, optional, in the studio\'s Party and raid line',function()
    for _,k in ipairs({'dispelCue','aggroCue'}) do
        local d=assert(fields[k],'a '..k..' setting')
        assert(d.default==false and d.optional,k)
    end
    local menu=read('FantasyGlassUI_Remastered_Options/Menu.lua')
    local line=assert(menu:match('group%("Layout","Party and raid","([^"]*)"'))
    assert((' '..line..' '):find(' rangeFade rangeAlpha dispelCue aggroCue '),'appended after rangeAlpha')
end)

test('off by default: nothing shows, and the watcher is not wanted',function()
    known[527]=true
    auras.party1={{dispelName='Magic',auraInstanceID=1,raid=true}}
    threat.party1=3
    assert(not owners.GroupCues.spec.wanted())
    G.cue(party.party1,'party1')
    assert(not rimShown(party.party1) and not edgeShown(party.party1))
end)

test('the types a class removes follow the spells it knows',function()
    class='PRIEST' known={} G.forgetDispels()
    assert(next(G.dispellable())==nil,'nothing known: nothing removable')
    known={[527]=true} G.forgetDispels()
    local can=G.dispellable()
    assert(can.Magic and not can.Disease and not can.Curse)
    known={[527]=true,[390632]=true} G.forgetDispels()
    can=G.dispellable() assert(can.Magic and can.Disease)
    class='WARRIOR' known={[527]=true} G.forgetDispels()
    assert(next(G.dispellable())==nil,'another class\'s spell id grants nothing')
    class='PRIEST' known={[527]=true} G.forgetDispels()
end)

test('the dispel border shows only for a type the player can remove, in the type\'s colour',function()
    v.dispelCue=true
    auras.party1={{dispelName='Magic',auraInstanceID=1,raid=true}}
    auras.party2={{dispelName='Curse',auraInstanceID=2,raid=false}}
    G.cue(party.party1,'party1')
    assert(rimShown(party.party1),'Magic on a priest: border')
    assert(near(rimColour(party.party1),ink.Magic),'Magic colour')
    G.cue(party.party2,'party2')
    assert(not rimShown(party.party2),'a curse a priest cannot remove: no border')
    -- The filter says removable, but the player's spells don't cover it: still nothing.
    auras.party2={{dispelName='Curse',auraInstanceID=2,raid=true}}
    G.cue(party.party2,'party2')
    assert(not rimShown(party.party2),'the type table wins over a loose filter')
    auras.party1={}
    G.cue(party.party1,'party1')
    assert(not rimShown(party.party1),'the debuff fell off: border gone')
end)

test('a second debuff of a removable type is found past the first',function()
    known={[527]=true,[390632]=true} G.forgetDispels()
    auras.party3={{dispelName='Curse',auraInstanceID=7,raid=true},{dispelName='Disease',auraInstanceID=8,raid=true}}
    G.cue(party.party3,'party3')
    assert(rimShown(party.party3) and near(rimColour(party.party3),ink.Disease))
    known={[527]=true} G.forgetDispels()
end)

test('a client without the removable filter falls back to every debuff and the type table',function()
    raidFilter=false
    G.raidFilter=nil
    auras.party1={{dispelName='Curse',auraInstanceID=3},{dispelName='Magic',auraInstanceID=4}}
    G.cue(party.party1,'party1')
    assert(rimShown(party.party1) and near(rimColour(party.party1),ink.Magic))
    raidFilter=true G.raidFilter=nil
    auras.party1={}
    G.cue(party.party1,'party1')
end)

test('a spec or spell change updates what shows',function()
    class='PALADIN' known={[4987]=true} G.forgetDispels()
    auras.party4={{dispelName='Poison',auraInstanceID=5,raid=true}}
    local o=owners.GroupCues
    o.spec.start(o)
    G.cue(party.party4,'party4')
    assert(not rimShown(party.party4),'retail Cleanse alone: Magic only')
    known[393024]=true
    fire('PLAYER_SPECIALIZATION_CHANGED','player')
    assert(rimShown(party.party4) and near(rimColour(party.party4),ink.Poison),'Improved Cleanse: poison too')
    known[393024]=nil
    fire('SPELLS_CHANGED')
    assert(not rimShown(party.party4),'unlearned: gone again')
    class='PRIEST' known={[527]=true} G.forgetDispels()
    auras.party4={}
end)

test('aura events update that member\'s border',function()
    auras.party1={{dispelName='Magic',auraInstanceID=1,raid=true}}
    fire('UNIT_AURA','party1')
    assert(rimShown(party.party1))
    auras.party1={}
    fire('UNIT_AURA','party1')
    assert(not rimShown(party.party1))
    fire('UNIT_AURA',secret('party1'))
end)

test('a secret type is never compared: the game\'s colour, only for types the player removes',function()
    auras.party2={{dispelName=secret('Magic'),auraInstanceID=9,raid=true}}
    G.cue(party.party2,'party2')
    assert(rimShown(party.party2),'shown, coloured by the game')
    local c=rimColour(party.party2)
    assert(isSecret(c[1]) and isSecret(c[4]),'the secret colour goes straight to the texture')
    assert(c[1][1]==ink.Magic[1] and c[4][1]==1,'Magic, opaque')
    auras.party2={{dispelName=secret('Curse'),auraInstanceID=10,raid=true}}
    G.cue(party.party2,'party2')
    c=rimColour(party.party2)
    assert(c[4][1]==0,'a type the priest cannot remove is drawn clear')
    auras.party2={}
    G.cue(party.party2,'party2')
    assert(not rimShown(party.party2))
end)

test('aggro edge at threat 2-3, a softer one at 1, none at 0',function()
    v.dispelCue,v.aggroCue=false,true
    threat.party1=3 G.cue(party.party1,'party1')
    assert(edgeShown(party.party1))
    local hard=edge(party.party1).vertex
    assert(hard[4]==1 and hard[1]>hard[2],'red, full')
    threat.party1=2 G.cue(party.party1,'party1')
    assert(edgeShown(party.party1) and edge(party.party1).vertex[4]==1)
    threat.party1=1 G.cue(party.party1,'party1')
    local soft=edge(party.party1).vertex
    assert(edgeShown(party.party1) and soft[4]<1,'softer at 1')
    threat.party1=0 G.cue(party.party1,'party1')
    assert(not edgeShown(party.party1))
    threat.party1=nil G.cue(party.party1,'party1')
    assert(not edgeShown(party.party1))
end)

test('threat events update the edge; a secret threat is never compared and shows nothing',function()
    threat.party2=3
    fire('UNIT_THREAT_SITUATION_UPDATE','party2')
    assert(edgeShown(party.party2))
    threat.party2=secret(3)
    fire('UNIT_THREAT_SITUATION_UPDATE','party2')
    assert(not edgeShown(party.party2),'secret: nothing')
    threat.party2=3
    fire('UNIT_THREAT_LIST_UPDATE','target')
    assert(edgeShown(party.party2),'a threat list change sweeps every card')
    threat.party2=nil
    fire('UNIT_THREAT_LIST_UPDATE',secret('target'))
    assert(not edgeShown(party.party2))
end)

test('both together: dispel wins the border, aggro becomes a thin inner top edge',function()
    v.dispelCue,v.aggroCue=true,true
    auras.party3={{dispelName='Magic',auraInstanceID=11,raid=true}}
    threat.party3=3
    G.cue(party.party3,'party3')
    assert(rimShown(party.party3) and edgeShown(party.party3))
    local e,r=edge(party.party3),rim(party.party3)[1]
    assert(e.y<0 and -e.y>=r.h,'inside the border, below its top line')
    assert(e.h<=r.h,'thin')
    auras.party3={}
    G.cue(party.party3,'party3')
    assert(not rimShown(party.party3) and edgeShown(party.party3))
    assert(edge(party.party3).y==0,'alone it sits on the top edge')
    threat.party3=nil G.cue(party.party3,'party3')
end)

test('dead members show neither cue',function()
    auras.party1={{dispelName='Magic',auraInstanceID=1,raid=true}} threat.party1=3
    party.party1.groupState='Dead'
    G.cue(party.party1,'party1')
    assert(not rimShown(party.party1) and not edgeShown(party.party1))
    party.party1.groupState=nil
    G.cue(party.party1,'party1')
    assert(rimShown(party.party1) and edgeShown(party.party1))
    auras.party1={} threat.party1=nil G.cue(party.party1,'party1')
end)

test('faded members keep their cues, at the card\'s faded alpha',function()
    auras.party2={{dispelName='Magic',auraInstanceID=2,raid=true}}
    party.party2.alpha=.45
    G.cue(party.party2,'party2')
    assert(rimShown(party.party2) and party.party2.alpha==.45,'the cue does not reset the fade')
    for _,t in ipairs(rim(party.party2)) do assert(t.parent==party.party2,'drawn on the card, so it fades with it') end
    party.party2.alpha=1 auras.party2={} G.cue(party.party2,'party2')
end)

test('raid cells get the same cues by their raid token',function()
    F.raid.count=2
    auras.raid1={{dispelName='Magic',auraInstanceID=20,raid=true}}
    threat.raid2=3
    fire('GROUP_ROSTER_UPDATE')
    assert(rimShown(cells[1]) and not edgeShown(cells[1]))
    assert(edgeShown(cells[2]) and not rimShown(cells[2]))
    assert(not rimShown(cells[3]) and not edgeShown(cells[3]),'cells past the roster are untouched')
    fire('UNIT_AURA','raid1')
    auras.raid1={} fire('UNIT_AURA','raid1')
    assert(not rimShown(cells[1]))
    threat.raid2=nil
end)

test('works in combat: a secure frame is never touched, plain cards still update',function()
    combat=true
    local secure=frame({protected=true}) secure.groupKind='Party'
    auras.party9={{dispelName='Magic',auraInstanceID=30,raid=true}} threat.party9=3
    G.cue(secure,'party9')
    assert(#secure.textures==0,'nothing made on a secure frame')
    auras.party1={{dispelName='Magic',auraInstanceID=1,raid=true}}
    fire('PLAYER_REGEN_DISABLED')
    fire('UNIT_AURA','party1')
    assert(rimShown(party.party1),'plain cards update in a fight')
    combat=false
    auras.party1={}
end)

test('a new reading (Units.draw) looks again only when the member or their state changed',function()
    v.dispelCue,v.aggroCue=true,true
    local f=party.party4
    auras.party4={{dispelName='Magic',auraInstanceID=40,raid=true}}
    f.cueUnit=nil
    G.cueDraw(f,'party4')
    assert(rimShown(f))
    local before=queries
    G.cueDraw(f,'party4') G.cueDraw(f,'party4')
    assert(queries==before,'health ticks do not scan auras')
    f.groupState='Dead' G.cueDraw(f,'party4')
    assert(not rimShown(f),'a death clears it at once')
    f.groupState=nil G.cueDraw(f,'party4')
    assert(rimShown(f),'back to life: looked at again')
    auras.party4={} G.cue(f,'party4')
    v.dispelCue,v.aggroCue=false,false
    G.cueDraw(f,'party4')
    v.dispelCue,v.aggroCue=true,true
end)

test('turning the cues off clears every card',function()
    auras.party1={{dispelName='Magic',auraInstanceID=1,raid=true}} threat.party1=3
    G.cue(party.party1,'party1')
    assert(rimShown(party.party1) and edgeShown(party.party1))
    v.dispelCue,v.aggroCue=false,false
    assert(not owners.GroupCues.spec.wanted())
    owners.GroupCues.spec.stop(owners.GroupCues)
    assert(not rimShown(party.party1) and not edgeShown(party.party1))
    assert(not rimShown(cells[1]) and not edgeShown(cells[2]))
end)

test('the card layout places the cues to the card\'s size',function()
    local f=party.party1
    G.cueLayout(f,180,50)
    local r=rim(f)
    assert(r[1].w==180 and r[2].w==180,'top and bottom span the card')
    assert(r[3].h==50 and r[4].h==50,'the sides span its height')
    assert(edge(f).w==180)
end)

test('the words are translated (groupCueTerms)',function()
    local src=read('FantasyGlassUI_Remastered_Locales/Languages.lua')
    local block=assert(src:match('local groupCueTerms=(%b{})'),'a groupCueTerms table')
    for _,w in ipairs({'Dispel highlight','Aggro edge'}) do
        local row=assert(block:match('{"'..w..'",([^\n]*)}'),w)
        local k=0 for _ in row:gmatch('"[^"]+"') do k=k+1 end
        assert(k==8,w..': eight languages')
    end
    assert(src:find('for _,row in ipairs%(groupCueTerms%) do'),'its loop line')
end)

print('groupcues17: '..n..' passed')
