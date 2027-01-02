-- (17.0 in Fantasy Glass UI: previews show you) The studio's previews (Unit Frame Designer, the studio's own preview,
-- Setup, Gallery, Design, Access, Controls, Move) show the real player in place of the sample people: your name, class
-- colour, level, class medallion, role, and your power type's colour; your group's members (names, classes, roles),
-- topped up with samples; your target when one is selected. Health and power stay fixed sample fractions: no real
-- amount is ever read. A secret name goes straight to the game's text writers. previewSelf (on, optional) turns it
-- off for players who stream or record. The previews follow GROUP_ROSTER_UPDATE and PLAYER_TARGET_CHANGED only while
-- the studio is open.
unpack=unpack or table.unpack
local n=0
local function test(name,fn) fn(); n=n+1; print('PASS preview17: '..name) end
local function read(p) local f=assert(io.open(p,'rb')) local s=f:read('*a') f:close() return s end

-- A secret: any comparison, sum, join or conversion of it is an error, as in the game.
local smt={}
local function boom() error('secret value used in arithmetic or a comparison',2) end
for _,k in ipairs({'__lt','__le','__add','__sub','__mul','__div','__mod','__pow','__unm','__concat','__len','__tostring','__call','__eq'}) do smt[k]=boom end
smt.__index=function() error('secret value indexed',2) end
local function secret(v) return setmetatable({v},smt) end
local function isSecret(v) return getmetatable(v)==smt end

-- Widgets: just enough for 17.0's unit card.
local methods={}
local function widget(kind,parent)
    local t={kind=kind,parent=parent,shown=true,w=1,h=1,level=parent and (parent.level or 0)+1 or 0}
    return setmetatable(t,{__index=function(_,k)
        return methods[k] or (type(k)=='string' and k:match('^%u') and function() end) or nil
    end})
end
function methods.Show(t) t.shown=true end
function methods.Hide(t) t.shown=false end
function methods.IsShown(t) return t.shown end
function methods.SetSize(t,w,h) t.w,t.h=w,h end
function methods.SetWidth(t,w) t.w=w end
function methods.SetHeight(t,h) t.h=h end
function methods.GetWidth(t) return t.w end
function methods.GetHeight(t) return t.h end
function methods.SetTexture(t,file) t.file=file return true end
function methods.SetColorTexture(t,r,g,b) t.file='colour' t.colour={r,g,b} end
function methods.SetVertexColor(t,r,g,b) t.colour={r,g,b} end
function methods.SetTextColor(t,r,g,b) t.ink={r,g,b} end
function methods.GetTextColor(t) local c=t.ink or {1,1,1} return c[1],c[2],c[3],1 end
function methods.GetFont() return 'Fonts\\FRIZQT__.TTF',12,'' end
function methods.SetText(t,s) if s~=nil and type(s)~='string' and not isSecret(s) then s=tostring(s) end t.text=s t.formatted=nil end
function methods.GetText(t) return t.text end
function methods.SetFormattedText(t,fmt,...) t.text=nil t.formatted={fmt,...} end
function methods.GetFrameLevel(t) return t.level end
function methods.CreateTexture(t) return widget('Texture',t) end
function methods.CreateFontString(t) return widget('FontString',t) end
function CreateFrame(kind,_,parent) return widget(kind,parent) end
UIParent=widget('Frame')
function InCombatLockdown() return false end

-- The game: who is here. Health and power are never to be read by a preview.
local function never(name) return function() error('a preview read a real amount: '..name,2) end end
UnitHealth,UnitHealthMax,UnitPower,UnitPowerMax=never('UnitHealth'),never('UnitHealthMax'),never('UnitPower'),never('UnitPowerMax')
UnitGetTotalAbsorbs,UnitGetIncomingHeals=never('UnitGetTotalAbsorbs'),never('UnitGetIncomingHeals')
local world
local function reset()
    world={units={player={name='Elowen',class='MAGE',level=70,role='NONE',power='MANA',player=true}},raid=false,spec=1,specRole='HEALER'}
end
reset()
local function u(unit) return world.units[unit] end
function UnitExists(unit) return u(unit)~=nil end
function UnitName(unit) local t=u(unit) if t and t.broken then error('not now') end return t and t.name end
function UnitClass(unit) local t=u(unit) if t then return t.class and t.class:sub(1,1)..t.class:sub(2):lower(),t.class end end
function UnitLevel(unit) local t=u(unit) return t and t.level or 0 end
function UnitGroupRolesAssigned(unit) local t=u(unit) return t and t.role or 'NONE' end
function UnitPowerType(unit) local t=u(unit) if t then return ({MANA=0,RAGE=1,ENERGY=3})[t.power] or 0,t.power end end
function UnitIsPlayer(unit) local t=u(unit) return t and t.player==true end
function UnitReaction(unit) local t=u(unit) return t and t.reaction end
function UnitIsUnit(a,b) return a==b or (world.units[a] and world.units[a]==world.units[b]) or false end
function UnitIsConnected() return true end
function UnitIsDeadOrGhost() return false end
function IsInGroup() return world.raid or world.units.party1~=nil end
function IsInRaid() return world.raid end
function GetNumGroupMembers()
    if world.raid then local c=0 for i=1,40 do if world.units['raid'..i] then c=c+1 end end return c end
    local c=0 for i=1,4 do if world.units['party'..i] then c=c+1 end end
    return c>0 and c+1 or 0
end
function GetNumSubgroupMembers() local c=0 for i=1,4 do if world.units['party'..i] then c=c+1 end end return c end
C_SpecializationInfo={GetSpecialization=function() return world.spec end}
function GetSpecializationRole() return world.specRole end
function issecretvalue(v) return isSecret(v) end
RAID_CLASS_COLORS={MAGE={r=.25,g=.78,b=.92},PRIEST={r=1,g=1,b=1},WARRIOR={r=.78,g=.61,b=.43},ROGUE={r=1,g=.96,b=.41}}
PowerBarColor={MANA={r=0,g=0,b=1},RAGE={r=1,g=0,b=0},ENERGY={r=1,g=1,b=0}}
local portraits={}
function SetPortraitTexture(texture,unit) portraits[#portraits+1]={texture,unit} return true end
local medals={}
_G.FantasyGlassUI={CreateEmblem=function(_,parent)
    local m=widget('Frame',parent)
    m.SetClass=function(_,class,r,g,b) medals[#medals+1]={class,r,g,b} end
    m.FillShape=function() end
    return m
end}

-- 17.0's own files, and a small stand-in for the rest of it (its runtime keeps the listeners here).
local F={text={},current={},health={missing={},ready={}},store={}}
_G.FantasyGlassUI17=F
function F.T(k) return k end
function F.finite(v) return type(v)=='number' and v==v and v>-math.huge and v<math.huge end
function F.clean(s,max) return type(s)=='string' and #s>0 and #s<=(max or 64) end
function F.copy(t) if type(t)~='table' then return t end local c={} for k,v in pairs(t) do c[k]=F.copy(v) end return c end
function F.try(_,_,fn,...) local r={pcall(fn,...)} if not r[1] then error(r[2]) end return unpack(r) end
local owners,listeners={},{}
F.runtime={owners=owners}
local R=F.runtime
function R.register(name,spec) local o={name=name,spec=spec,state='Registered'} owners[name]=o return o end
function R.start(o) if o.state=='Active' then return true end o.state='Active' o.spec.start(o) return true end
function R.stop(o) if o.state~='Active' then return end o.state='Dormant'
    for _,list in pairs(listeners) do list[o.name]=nil end
    if o.spec.stop then o.spec.stop(o) end end
function R.on(o,ev,fn) assert(o.state=='Active','listening while stopped') listeners[ev]=listeners[ev] or {} listeners[ev][o.name]=fn return true end
function R.schedule(o,_,_,fn) if o.state=='Active' then fn() end return true end
function R.cancel() end
function R.emit() end
local function fire(ev,...) for _,fn in pairs(listeners[ev] or {}) do fn(ev,...) end end
local function listening(ev) return listeners[ev] and listeners[ev].StudioPreview~=nil end
F.group={format=function() end,order=function(list) return list end}
F.art={media='Interface\\AddOns\\FantasyGlassUI\\Media\\',layer=function() return nil end,font=function() end,card=function() end}
F.style={root='Interface\\AddOns\\FantasyGlassUI\\Media\\starcut\\'}
F.warnings={watched=function() return false end}
F.finishUI={root='Interface\\AddOns\\FantasyGlassUI\\Media\\finish\\'}
for _,file in ipairs({'Client/Capabilities.lua','Configuration/Settings.lua','Configuration/RoleProfiles.lua','Presentation/Type.lua','Presentation/Controls.lua',
    'Presentation/Layout.lua','Presentation/Starcut.lua','Gameplay/Readouts.lua','Gameplay/Encounter.lua','Gameplay/Vitality.lua','Gameplay/Units.lua'}) do
    assert(loadfile('FantasyGlassUI_Remastered/'..file))('FantasyGlassUI_Remastered',F)
end
F.client.transitions=true
local style={size=15,starcut=false,solid=false,family='Fantasy',design='Astral',bg={0,0,0},accent={.3,.8,.9},secondary={.4,.5,.9},
    light={1,1,1},button={.1,.1,.15},rims=true,clean=false,mark='mark',ring='ring',path='p\\'}
F.style.forView=function() return style end
F.current=F.settings.resolve({})
local v=F.current
assert(loadfile('FantasyGlassUI_Remastered_Options/Preview.lua'),'the studio\'s preview file')()
local P=assert(F.preview,'F.preview')
local mira={name='Mira',hp=.78,value=7800,maximum=10000,power=.64,class='MAGE'}
local warden={name='Warden',hp=.09,power=.29,class='WARRIOR'}

test('previewSelf: a 17.0 setting in the studio\'s Look area, on, optional, translated',function()
    local d=F.settings.fields.previewSelf
    assert(d and d.default==true and d.choices[1]==false and d.choices[2]==true,'a switch, on')
    assert(d.optional,'saved data from before lacks it')
    assert(d.group=='Studio','with the look of the studio')
    local menu=read('FantasyGlassUI_Remastered_Options/Menu.lua')
    assert(menu:find('join%("Studio","Appearance","previewSelf"%)'),'listed with Appearance')
    local words=read('FantasyGlassUI_Remastered_Locales/Languages.lua')
    assert(words:find('local previewTerms={',1,true) and words:find('ipairs(previewTerms)',1,true),'its own table and loop line')
    local block=assert(words:match('local previewTerms={(.-)\n}'))
    local rows=0
    for row in block:gmatch('{(.-)}') do
        rows=rows+1
        local count=0
        for _ in row:gmatch('"[^"]*"') do count=count+1 end
        assert(count==9,'English and eight languages: '..row:sub(1,40))
    end
    assert(rows>=3 and block:find('{"'..d.label..'",',1,true),'the label and the notes')
    local frames=read('FantasyGlassUI_Remastered_Options/Frames.lua')
    for row in block:gmatch('{"([^"]*)"') do
        if row~=d.label then assert(frames:find('T("'..row..'")',1,true),'used, translated: '..row) end
    end
end)
test('your frame sample: your name, class and its colour, level, role and power colour; fixed sample amounts',function()
    local m=P.self(mira,v)
    assert(m.name=='Elowen' and m.class=='MAGE' and m.level==70,'name, class and level')
    assert(m.role=='HEALER','solo: the role of your spec')
    assert(m.nameColour[1]==.25 and m.nameColour[3]==.92,'class colour')
    assert(m.powerType=='MANA' and m.powerColour[3]==1,'power type and its colour')
    assert(m.hp==.78 and m.power==.64 and m.value==7800,'health and power stay the sample\'s')
    assert(mira.name=='Mira','the sample itself is left as it was')
    world.units.player.role='TANK'
    assert(P.self(mira,v).role=='TANK','in a group: the role you were given')
    world.units.player.role='NONE'
    world.units.player.class,world.units.player.power='WARRIOR','RAGE'
    local w=P.self(mira,v)
    assert(w.class=='WARRIOR' and w.powerColour[1]==1 and w.powerColour[3]==0,'rage, red')
    reset()
end)
test('drawn: the name and level on the card, the class colour, the power colour, the medallion',function()
    local c=F.units.card(UIParent)
    v.portraitStyle='Class' v.portraitShape='Square'
    F.units.format(c,v,352,96,false,false)
    local m=P.self(mira,v)
    P.draw(c,m)
    assert(c.name.formatted and c.name.formatted[3]=='Elowen' and c.name.formatted[4]==70,'name and level')
    assert(c.name.ink[1]==.25,'in the class colour')
    assert(c.power.colour[3]==1 and c.power.colour[1]==0,'power in the mana colour')
    assert(medals[#medals] and medals[#medals][1]=='MAGE','the class medallion')
    -- a sample after a real one: the card's own ink again
    F.units.format(c,v,352,96,false,false)
    P.draw(c,mira)
    assert(c.name.text=='Mira' and c.name.ink[1]~=.25,'sample ink restored')
    -- Portrait: your own portrait, by the game
    v.portraitStyle='Portrait'
    F.units.format(c,v,352,96,false,false)
    P.draw(c,P.self(mira,v))
    assert(portraits[#portraits] and portraits[#portraits][2]=='player','the game draws your portrait')
    v.portraitStyle,v.portraitShape='Portrait','Diamond'
end)
test('party and raid: your group members first, samples fill the rest; solo: you and samples',function()
    local samples={{name='Tess',class='PRIEST',role='HEALER',hp=.41},{name='Rowan',class='HUNTER',role='DAMAGER',hp=.89},
        {name='Linden',class='WARRIOR',role='TANK',hp=.95},{name='Nessa',class='ROGUE',role='DAMAGER',hp=.73}}
    local solo=P.party(samples,v,true)
    assert(#solo==5 and solo[1].name=='Elowen' and solo[2].name=='Tess' and solo[5].name=='Nessa','solo: you, then samples')
    assert(not solo[2].real and solo[1].real,'samples marked as samples')
    assert(#P.party(samples,v,false)==4 and P.party(samples,v,false)[1].name=='Tess','without yourself: samples only')
    world.units.party1={name='Aldo',class='PRIEST',role='HEALER',player=true}
    world.units.party2={name='Bex',class='WARRIOR',role='TANK',player=true}
    local g=P.party(samples,v,false)
    assert(#g==4 and g[1].name=='Aldo' and g[1].class=='PRIEST' and g[1].role=='HEALER' and g[2].name=='Bex' and g[2].role=='TANK')
    assert(g[1].hp==.41 and g[2].hp==.89,'their health stays the sample\'s')
    assert(g[3].name=='Linden' and g[4].name=='Nessa' and not g[3].real,'samples fill the rest')
    assert(g[1].nameColour and g[1].nameColour[1]==1,'class colour')
    -- a raid: raid1-40 in order, yourself once
    world.raid=true
    world.units.raid1=world.units.player world.units.raid2=world.units.party1 world.units.raid3={name='Cato',class='ROGUE',role='DAMAGER',player=true}
    local cells=P.raid(function(j) return {name='Sample '..j,hp=.5} end,10,v)
    assert(#cells==10 and cells[1].name=='Elowen' and cells[2].name=='Aldo' and cells[3].name=='Cato' and cells[4].name=='Sample 4')
    local members=P.members(v,4)
    for _,unit in ipairs(members) do assert(not UnitIsUnit(unit,'player'),'yourself is left out of the others') end
    reset()
end)
test('target: the real target\'s name, class or reaction when one is selected; else the sample',function()
    assert(P.target(warden,v)==warden,'no target: the sample')
    world.units.target={name='Defias Thug',class='ROGUE',level=18,reaction=2}
    local t=P.target(warden,v)
    assert(t.name=='Defias Thug' and t.reaction=='hostile' and t.class==nil,'a hostile NPC: no class medallion')
    assert(t.nameColour and t.nameColour[1]>t.nameColour[2],'hostile colour')
    world.units.target={name='Aldo',class='PRIEST',level=70,reaction=5,player=true}
    t=P.target(warden,v)
    assert(t.name=='Aldo' and t.class=='PRIEST' and t.nameColour[1]==1 and t.level==70,'a player: their class')
    assert(t.hp==warden.hp,'sample amounts')
    reset()
end)
test('boss and arena samples stay labelled samples unless such a fight is on',function()
    local rows=P.opponents('boss',{'Onyxia','Whelp','Whelp'},v)
    assert(#rows==3 and rows[1].sample and rows[1].name=='Boss 1   /   Onyxia','labelled samples')
    world.units.boss1={name='Ragnaros',reaction=2}
    rows=P.opponents('boss',{'Onyxia','Whelp','Whelp'},v)
    assert(rows[1].name=='Boss 1   /   Ragnaros' and not rows[1].sample and rows[2].sample,'the real boss')
    world.units.boss1={name=secret('Hidden'),reaction=2}
    rows=P.opponents('boss',{'Onyxia','Whelp','Whelp'},v)
    assert(isSecret(rows[1].name),'a secret boss name goes on unjoined')
    reset()
end)
test('a secret name goes straight to the game\'s text writers; unreadable falls back to the sample',function()
    world.units.player.name=secret('Elowen')
    local m=P.self(mira,v)
    assert(isSecret(m.name),'kept as it is')
    local c=F.units.card(UIParent)
    F.units.format(c,v,352,96,false,false)
    P.draw(c,m)
    assert(c.name.formatted and isSecret(c.name.formatted[3]),'handed to SetFormattedText')
    m.level=nil
    P.draw(c,m)
    assert(isSecret(c.name.text),'or straight to SetText')
    world.units.party1={name=secret('Aldo'),class='PRIEST',role='HEALER'}
    local g=P.party({{name='Tess'},{name='Rowan'},{name='Linden'},{name='Nessa'}},v,false)
    assert(isSecret(g[1].name) and g[2].name=='Rowan')
    world.units.player.broken=true
    assert(P.self(mira,v).name=='Mira','unreadable: the sample')
    world.units.player.broken=nil world.units.player.name=''
    assert(P.self(mira,v).name=='Mira','empty: the sample')
    reset()
end)
test('previewSelf off: samples only',function()
    v.previewSelf=false
    world.units.party1={name='Aldo',class='PRIEST',role='HEALER'}
    world.units.target={name='Aldo',class='PRIEST',reaction=5,player=true}
    assert(P.self(mira,v)==mira and P.target(warden,v)==warden)
    local g=P.party({{name='Tess'},{name='Rowan'},{name='Linden'},{name='Nessa'}},v,true)
    for _,m in ipairs(g) do assert(not m.real,'samples only') end
    assert(g[1].name=='Mira' or g[1].name=='Tess')
    assert(P.raid(function(j) return {name='S'..j} end,3,v)[1].name=='S1')
    v.previewSelf=true
    reset()
end)
test('the previews follow the group and target only while the studio is open',function()
    local calls=0
    P.watch(function() calls=calls+1 end)
    assert(not listening('GROUP_ROSTER_UPDATE') and not listening('PLAYER_TARGET_CHANGED'),'closed: nothing registered')
    fire('GROUP_ROSTER_UPDATE') assert(calls==0)
    P.begin()
    assert(listening('GROUP_ROSTER_UPDATE') and listening('PLAYER_TARGET_CHANGED'),'open: both watched')
    fire('GROUP_ROSTER_UPDATE') assert(calls==1,'roster change: redrawn')
    fire('PLAYER_TARGET_CHANGED') assert(calls==2,'new target: redrawn')
    P.finish()
    assert(not listening('GROUP_ROSTER_UPDATE') and not listening('PLAYER_TARGET_CHANGED'),'closed: nothing left listening')
    fire('GROUP_ROSTER_UPDATE') fire('PLAYER_TARGET_CHANGED')
    assert(calls==2,'no updates while the studio is closed')
    assert(owners.StudioPreview.spec.wanted()==false)
end)
test('the studio\'s previews use it: designer, studio preview, Setup, Gallery, Design, Access, Controls, Move',function()
    for _,f in ipairs({'Frames','Hub','Setup','Gallery','Composer','Access','Controls','Move'}) do
        local src=read('FantasyGlassUI_Remastered_Options/'..f..'.lua')
        assert(src:find('F.preview',1,true) or src:find('F%.preview'),f..' uses F.preview')
    end
    local frames=read('FantasyGlassUI_Remastered_Options/Frames.lua')
    assert(not frames:find('c.previewMira=m.name=="Mira"',1,true),'no comparison of a name that may be secret')
    local hub=read('FantasyGlassUI_Remastered_Options/Hub.lua')
    assert(hub:find('F.preview.begin()',1,true) and hub:find('F.preview.finish()',1,true),'the studio opens and closes it')
    local toc=read('FantasyGlassUI_Remastered_Options/FantasyGlassUI_Remastered_Options.toc')
    assert(toc:find('\nPreview.lua',1,true),'in the studio\'s file list')
end)
assert(n==10)
