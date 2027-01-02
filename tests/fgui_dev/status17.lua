-- (17.0 in Fantasy Glass UI: member status) Party rows and raid cells show what every raid frame shows, as small game
-- icons at the start of the name line (the name gives way, as it does for the role emblem): an incoming resurrection,
-- an incoming summon (pending, accepted, declined), another phase or instance group, away or busy, and the group
-- leader's or an assistant's crown on its own small spot. One status icon at a time: resurrection and summon, then
-- phase, then away. groupStatus (Layout > Party and raid) is on by default. A secret answer shows nothing; a client
-- without the function shows nothing. This lays cards out with the real Units.format and draws them with Units.draw
-- in a small stand-in for the game that records every SetPoint and SetSize.
unpack=unpack or table.unpack
local n,failed=0,nil
local function test(name,fn) local ok,e=pcall(fn) if not ok then print("FAIL status17: "..name.."\n  "..tostring(e)) failed=(failed or 0)+1 return end n=n+1; print('PASS status17: '..name) end
local function read(p) local f=assert(io.open(p,'rb')) local s=f:read('*a') f:close() return s end

-- A secret: any comparison, sum, join or conversion of it is an error, as in the game.
local smt={}
local function boom() error('secret value used',2) end
for _,k in ipairs({'__lt','__le','__add','__sub','__mul','__div','__mod','__pow','__unm','__concat','__len','__tostring','__call','__eq'}) do smt[k]=boom end
smt.__index=function() error('secret value indexed',2) end
local function secret(v) return setmetatable({v},smt) end
function issecretvalue(v) return getmetatable(v)==smt end

local methods={}
local function widget(kind,parent)
    local t={kind=kind,parent=parent,shown=true,w=1,h=1,x=0,y=0,level=parent and (parent.level or 0)+1 or 0}
    return setmetatable(t,{__index=function(_,k)
        return methods[k] or (type(k)=='string' and k:match('^%u') and function() end)
    end})
end
function methods.Show(t) t.shown=true end
function methods.Hide(t) t.shown=false end
function methods.IsShown(t) return t.shown end
function methods.IsVisible(t) return t.shown end
function methods.IsProtected() return false end
function methods.SetShown(t,v) t.shown=v and true or false end
function methods.SetSize(t,w,h) t.w,t.h=w,h end
function methods.SetWidth(t,w) t.w=w end
function methods.SetHeight(t,h) t.h=h end
function methods.GetWidth(t) return t.w end
function methods.GetHeight(t) return t.h end
function methods.SetPoint(t,point,rel,relPoint,x,y)
    assert(point=='TOPLEFT' and (relPoint==nil or relPoint=='TOPLEFT'),'cards place from the top left')
    t.rel,t.x,t.y=rel,x or 0,-(y or 0)
end
function methods.ClearAllPoints() end
function methods.SetAllPoints(t,p) t.all=p end
function methods.SetTexture(t,file) t.file,t.atlas=file,nil return true end
function methods.SetAtlas(t,name) t.atlas,t.file=name,nil return true end
function methods.SetColorTexture(t) t.file='colour' end
function methods.SetVertexColor(t,r,g,b,a) t.vertex={r,g,b,a} end
function methods.SetDesaturated(t,d) t.desaturated=d end
function methods.SetTexCoord(t,a,b,c,d) t.coord={a,b,c,d} end
function methods.SetFont(t,file,size) t.font,t.size=file,size return true end
function methods.GetFont(t) return t.font or 'Fonts\\FRIZQT__.TTF',t.size or 12,'' end
function methods.SetText(t,s) t.text=s end
function methods.GetText(t) return t.text end
function methods.SetFormattedText(t,fmt,...) t.text={fmt,...} end
function methods.SetJustifyH(t,j) t.justify=j end
function methods.SetTextColor(t,r,g,b) t.colour={r,g,b} end
function methods.GetStringWidth(t) if type(t.text)=='string' then return math.ceil(#t.text*(t.size or 12)*.55) end end
function methods.SetParent(t,p) t.parent=p end
function methods.GetParent(t) return t.parent end
function methods.GetFrameLevel(t) return t.level end
function methods.CreateTexture(t) return widget('Texture',t) end
function methods.CreateFontString(t) return widget('FontString',t) end
function methods.CreateMaskTexture(t) return widget('MaskTexture',t) end
function methods.AddMaskTexture() return true end
function CreateFrame(kind,_,parent) return widget(kind,parent) end
UIParent=widget('Frame')
GameFontNormal=widget('FontString')
function GetLocale() return 'enUS' end

-- The game: each member's health and the states this feature reads.
local world={hp=8600,max=10000,pp=40,ppmax=100}
UnitHealth=function() return world.hp end
UnitHealthMax=function() return world.max end
UnitPower=function() return world.pp end
UnitPowerMax=function() return world.ppmax end
function UnitName() return 'Tess' end
function UnitIsConnected() return true end
local dead={}
function UnitIsDeadOrGhost(u) return dead[u]==true end
function UnitExists() return true end
function UnitGroupRolesAssigned() return 'HEALER' end
function IsInGroup() return true end
function IsInRaid() return false end
Enum={SummonStatus={None=0,Pending=1,Accepted=2,Declined=3},
    PhaseReason={Phasing=0,Sharding=1,WarMode=2,ChromieTime=3,TimerunningHwt=4,RuleSet=5}}
local st={}          -- unit -> {res=,summon=,summonStatus=,phase=,other=,afk=,dnd=,leader=,assist=}
local function s(u) st[u]=st[u] or {} return st[u] end
local calls=0
local function api()
    function UnitHasIncomingResurrection(u) calls=calls+1 return s(u).res or false end
    C_IncomingSummon={
        HasIncomingSummon=function(u) return s(u).summon or false end,
        IncomingSummonStatus=function(u) return s(u).summonStatus or 0 end}
    function UnitPhaseReason(u) return s(u).phase end
    function UnitInOtherParty(u) return s(u).other or false end
    function UnitIsAFK(u) return s(u).afk or false end
    function UnitIsDND(u) return s(u).dnd or false end
    function UnitIsGroupLeader(u) return s(u).leader or false end
    function UnitIsGroupAssistant(u) return s(u).assist or false end
end
api()

local F={text={},health={missing={},ready={}}}
_G.FantasyGlassUI17=F
function F.T(k) return k end
function F.finite(v) return type(v)=='number' and v==v and v>-math.huge and v<math.huge end
function F.clean(x,max) return type(x)=='string' and #x>0 and #x<=(max or 64) end
function F.copy(t) if type(t)~='table' then return t end local c={} for k,v in pairs(t) do c[k]=F.copy(v) end return c end
local owners,listeners={},{}
F.runtime={owners=owners}
function F.runtime.register(name,spec) local o={name=name,spec=spec,jobs={}} owners[name]=o return o end
function F.runtime.on(o,ev,fn) listeners[ev]=listeners[ev] or {} listeners[ev][o.name]=fn return true end
function F.runtime.schedule(_,_,_,fn) fn() return true end
function F.runtime.mark(_,_,_,fn) fn() return true end
function F.runtime.cancel() end
function F.runtime.every() end
function F.runtime.quiet() end
function F.runtime.emit() end
local function fire(ev,...) for _,fn in pairs(listeners[ev] or {}) do fn(ev,...) end end
F.finishUI={root='x\\'}
F.stars={trace=function() end}
for _,file in ipairs({'Client/Capabilities.lua','Configuration/Settings.lua','Presentation/Style.lua','Presentation/Type.lua','Presentation/Controls.lua',
    'Presentation/Layout.lua','Presentation/Artwork.lua','Presentation/Starcut.lua','Gameplay/Readouts.lua','Gameplay/Encounter.lua',
    'Gameplay/Vitality.lua','Gameplay/Group.lua','Gameplay/Units.lua'}) do
    assert(loadfile('FantasyGlassUI/Remastered/'..file))('FantasyGlassUI',F)
end
local U,L,G=F.units,F.layout,F.group

local function view(over)
    local v=F.settings.resolve({})
    v.hud,v.party,v.raid=true,true,true
    for k,x in pairs(over or {}) do v[k]=x end
    F.current=v
    return v
end
local function lay(kind,v)
    local span=L.dimensions(v)
    local base=L.groupMetrics(v)
    local f=U.card(UIParent)
    if kind=='party' then U.format(f,v,span,base,false,true,true,'Party')
    else
        local width=math.max(160,math.ceil(v.font*1.32))
        if v.raidCues then width=math.max(width,math.ceil(v.font*1.68),224) end
        U.format(f,v,width,base,false,true,v.raidCues,'Raid')
    end
    return f
end
local function draw(f,unit,low)
    world.hp=low and 1200 or 8600
    U.draw(f,U.read(unit),unit)
end
local function icon(f) return f.statusIcon and f.statusIcon.shown and (f.statusIcon.atlas or f.statusIcon.file) or nil end
local function crown(f) return f.statusCrown and f.statusCrown.shown and (f.statusCrown.atlas or f.statusCrown.file) or nil end
local function box(t) return {x=t.x,y=t.y,w=t.w,h=t.h,r=t.x+t.w,b=t.y+t.h} end
local function reset() st={} dead={} end

test('the setting: groupStatus, on by default, optional, in Layout > Party and raid',function()
    local d=assert(F.settings.fields.groupStatus,'a groupStatus setting')
    assert(d.default==true and d.optional,'on by default and optional')
    local menu=read('FantasyGlassUI_Options/Remastered/Menu.lua')
    local found=false
    for ids in menu:gmatch('join%("Layout","Party and raid","([^"]*)"%)') do
        if (' '..ids..' '):find(' groupStatus ',1,true) then found=true end
    end
    local line=menu:match('group%("Layout","Party and raid","([^"]*)"')
    if line and (' '..line..' '):find(' groupStatus ',1,true) then found=true end
    assert(found,'groupStatus listed with Party and raid')
    local langs=read('FantasyGlassUI_Locales/Remastered/Languages.lua')
    assert(langs:find('local statusTerms={',1,true) and langs:find('ipairs(statusTerms)',1,true),'its own translation table and loop line')
end)

test('each state shows its game icon, says why, and clears',function()
    local v=view({})
    for _,kind in ipairs({'party','raid'}) do
        local unit=kind=='party' and 'party1' or 'raid1'
        local f=lay(kind,v)
        local cases={
            {function() s(unit).res=true dead[unit]=true end,'raidframe-icon-rez','Resurrection incoming'},
            {function() s(unit).summon=true s(unit).summonStatus=1 end,'raidframe-icon-summonpending','Summon pending'},
            {function() s(unit).summon=true s(unit).summonStatus=2 end,'raidframe-icon-summonaccepted','Summon accepted'},
            {function() s(unit).summon=true s(unit).summonStatus=3 end,'raidframe-icon-summondeclined','Summon declined'},
            {function() s(unit).phase=0 end,'raidframe-icon-phasing','In another phase'},
            {function() s(unit).phase=1 end,'raidframe-icon-phasing','On another shard'},
            {function() s(unit).phase=2 end,'raidframe-icon-phasing','War Mode differs'},
            {function() s(unit).other=true end,'raidframe-icon-phasing','In another group'},
            {function() s(unit).afk=true end,'friends-status-away','Away'},
            {function() s(unit).dnd=true end,'friends-status-busy','Busy'},
        }
        for i,c in ipairs(cases) do
            reset() c[1]()
            -- the first from a new reading (Units.draw); the rest as their events read them
            if i==1 then draw(f,unit) else G.statusShow(f,unit) end
            assert(icon(f)==c[2],kind..': '..c[3]..' shows '..c[2]..' (got '..tostring(icon(f))..')')
            assert(f.statusReason==c[3],kind..': the reason '..c[3]..' (got '..tostring(f.statusReason)..')')
            assert(f.statusInset>0,'the name gives way')
            reset()
            G.statusShow(f,unit)
            assert(not icon(f) and f.statusInset==0 and f.statusReason==nil,kind..': '..c[3]..' clears')
        end
        reset() s(unit).leader=true draw(f,unit)
        assert(crown(f)=='Interface\\GroupFrame\\UI-Group-LeaderIcon','the leader\'s crown: '..kind)
        assert(f.statusCrown.desaturated and f.statusCrown.vertex,'the crown in the design\'s colour')
        reset() s(unit).assist=true G.statusShow(f,unit)
        assert(crown(f)=='Interface\\GroupFrame\\UI-Group-AssistantIcon','an assistant\'s mark: '..kind)
        reset() G.statusShow(f,unit)
        assert(not crown(f) and f.statusInset==0,'the crown clears: '..kind)
    end
end)

test('priority: resurrection and summon, then phase, then away; the crown on its own spot beside them',function()
    local v=view({})
    local f=lay('party',v)
    reset()
    local u=s('party1')
    u.res,u.summon,u.summonStatus,u.phase,u.afk,u.leader=true,true,1,0,true,true
    draw(f,'party1')
    assert(icon(f)=='raidframe-icon-rez' and crown(f),'resurrection first, the crown as well')
    u.res=false G.statusShow(f,'party1')
    assert(icon(f)=='raidframe-icon-summonpending','then the summon')
    u.summon=false G.statusShow(f,'party1')
    assert(icon(f)=='raidframe-icon-phasing','then the phase')
    u.phase=nil G.statusShow(f,'party1')
    assert(icon(f)=='friends-status-away','then away')
    u.afk=false G.statusShow(f,'party1')
    assert(not icon(f) and crown(f),'the crown alone')
    local a,c=box(f.statusCrown),box(f.statusIcon)
    u.afk=true G.statusShow(f,'party1')
    a,c=box(f.statusCrown),box(f.statusIcon)
    assert(a.r<=c.x or c.r<=a.x,'the crown and the status icon sit side by side')
    -- offline: no phase or away, only the crown
    reset() s('party1').phase=0 s('party1').afk=true s('party1').leader=true
    UnitIsConnected=function() return false end
    draw(f,'party1')
    UnitIsConnected=function() return true end
    assert(not icon(f) and crown(f),'an offline member shows no phase or away')
end)

test('events update party rows and raid cells; the watcher follows the setting',function()
    local v=view({})
    local party,cells={},{}
    for i=1,4 do party['party'..i]=lay('party',v) party['party'..i].eligible=true end
    for i=1,3 do cells[i]=lay('raid',v) cells[i].raidToken='raid'..i end
    U.party=party U.partyOrder={'party1','party2','party3','party4'}
    F.raid={cells=cells,count=3,tokens={raid1=1,raid2=2,raid3=3}}
    reset()
    local o=assert(owners.GroupMemberStatus,'a GroupMemberStatus watcher')
    assert(o.spec.wanted(),'wanted while on')
    o.spec.start(o)
    for _,ev in ipairs({'INCOMING_RESURRECT_CHANGED','INCOMING_SUMMON_CHANGED','PARTY_LEADER_CHANGED','GROUP_ROSTER_UPDATE',
        'PLAYER_FLAGS_CHANGED','UNIT_PHASE'}) do assert(listeners[ev] and listeners[ev].GroupMemberStatus,'listens to '..ev) end
    s('party2').res=true fire('INCOMING_RESURRECT_CHANGED','party2')
    assert(icon(party.party2)=='raidframe-icon-rez' and not icon(party.party1),'one row, from its event')
    s('raid3').summon=true s('raid3').summonStatus=1 fire('INCOMING_SUMMON_CHANGED','raid3')
    assert(icon(cells[3])=='raidframe-icon-summonpending','a raid cell, from its event')
    s('raid3').summonStatus=2 fire('INCOMING_SUMMON_CHANGED','raid3')
    assert(icon(cells[3])=='raidframe-icon-summonaccepted','accepted')
    s('raid1').afk=true fire('PLAYER_FLAGS_CHANGED','raid1')
    assert(icon(cells[1])=='friends-status-away')
    s('raid1').afk=false fire('PLAYER_FLAGS_CHANGED','raid1')
    assert(not icon(cells[1]),'back from away')
    s('party4').phase=2 fire('UNIT_PHASE','party4')
    assert(icon(party.party4)=='raidframe-icon-phasing')
    s('party3').leader=true fire('PARTY_LEADER_CHANGED')
    assert(crown(party.party3) and not crown(party.party1),'a new leader')
    s('party3').leader=false s('raid2').assist=true fire('GROUP_ROSTER_UPDATE')
    assert(not crown(party.party3) and crown(cells[2]),'the roster event reads every card')
    -- a secret unit token is ignored, no error
    fire('UNIT_PHASE',secret('party1'))
    v.groupStatus=false
    assert(not o.spec.wanted(),'not wanted while off')
    o.spec.stop(o)
    for _,c in pairs(party) do assert(not icon(c) and not crown(c),'stop clears the rows') end
    for _,c in ipairs(cells) do assert(not icon(c) and not crown(c),'stop clears the cells') end
    v.groupStatus=true
end)

test('secret answers show nothing and are never compared',function()
    local v=view({})
    for _,kind in ipairs({'party','raid'}) do
        local unit=kind=='party' and 'party1' or 'raid1'
        local f=lay(kind,v)
        reset()
        UnitHasIncomingResurrection=function() return secret(true) end
        C_IncomingSummon={HasIncomingSummon=function() return secret(true) end,IncomingSummonStatus=function() return secret(1) end}
        UnitPhaseReason=function() return secret(0) end
        UnitInOtherParty=function() return secret(true) end
        UnitIsAFK=function() return secret(true) end
        UnitIsDND=function() return secret(true) end
        UnitIsGroupLeader=function() return secret(true) end
        UnitIsGroupAssistant=function() return secret(true) end
        draw(f,unit)
        assert(not icon(f) and not crown(f) and f.statusInset==0,'nothing shows: '..kind)
        -- a readable summon with a secret status: nothing either
        C_IncomingSummon={HasIncomingSummon=function() return true end,IncomingSummonStatus=function() return secret(1) end}
        G.statusShow(f,unit)
        assert(not icon(f),'a secret summon status shows nothing')
        api()
    end
end)

test('a client without these functions shows nothing, without an error',function()
    local v=view({})
    local f=lay('party',v)
    UnitHasIncomingResurrection,C_IncomingSummon,UnitPhaseReason,UnitInOtherParty=nil,nil,nil,nil
    UnitIsAFK,UnitIsDND,UnitIsGroupLeader,UnitIsGroupAssistant=nil,nil,nil,nil
    draw(f,'party1')
    assert(not icon(f) and not crown(f))
    api()
end)

test('setting off: nothing shows, and a card that showed clears',function()
    local v=view({})
    local f=lay('party',v)
    reset() s('party1').res=true s('party1').leader=true
    draw(f,'party1')
    assert(icon(f) and crown(f))
    v.groupStatus=false
    draw(f,'party1')
    assert(not icon(f) and not crown(f) and f.statusInset==0,'off hides all')
    G.statusShow(f,'party1')
    assert(not icon(f),'a direct read hides too')
    v.groupStatus=true
    -- the player and target cards never carry it
    local p=U.card(UIParent)
    local span,height=L.dimensions(v)
    U.format(p,v,span,height,false)
    draw(p,'player')
    assert(not icon(p) and not crown(p),'not on the player card')
end)

test('no overlap with the name, value, cue, role, status lines or the cue border, at text sizes 100, 150 and 175',function()
    local seen=0
    for _,kind in ipairs({'party','raid'}) do
        for _,font in ipairs({100,150,175}) do
            for _,density in ipairs({'Compact','Regular','Roomy'}) do
                for _,faces in ipairs({true,false}) do
                    for _,finish in ipairs({'Refined','Minimal'}) do
                        local v=view({font=font,groupSize=density,portraits=faces,partyFaces=faces,finish=finish,debuff='Magic',
                            raidCues=true,groupDetail=true,partyPets=true,roles=true,roleArt='Both',dispelCue=true,aggroCue=true})
                        local label=kind..' '..font..' '..density..(faces and ' portraits' or ' bare')..' '..finish
                        local f=lay(kind,v)
                        local unit=kind=='party' and 'party1' or 'raid1'
                        for _,lowState in ipairs({true,false}) do
                            reset() s(unit).summon=true s(unit).summonStatus=1 s(unit).leader=true
                            f.matched=lowState and nil or 'Magic'
                            draw(f,unit,lowState)
                            if f.detail and f.detail.shown then f.detail:SetText('Full health') end
                            if f.petRow and f.petRow.shown then f.petRow:SetText('Pet   90%   Rex') end
                            local regions={}
                            for _,k in ipairs({'name','amount','low','effect','detail','petRow'}) do
                                local t=f[k]
                                if t and t.shown and type(t.text)=='string' and t.text~='' then regions[#regions+1]={k,box(t)} end
                            end
                            if f.roleIcon and f.roleIcon.shown then regions[#regions+1]={'roleIcon',box(f.roleIcon)} end
                            local mine={}
                            if icon(f) then mine[#mine+1]={'statusIcon',box(f.statusIcon)} end
                            if crown(f) then mine[#mine+1]={'statusCrown',box(f.statusCrown)} end
                            assert(#mine>=1,'at least the status icon fits: '..label)
                            for _,m in ipairs(mine) do
                                local a=m[2]
                                assert(a.x>=3 and a.r<=f.w-3 and a.y>=5 and a.b<=f.h-3,m[1]..' stays clear of the cue border and aggro edge ('..a.x..','..a.y..','..a.w..'): '..label)
                                assert(a.w>=10,m[1]..' readable: '..label)
                                for _,r in ipairs(regions) do
                                    local b=r[2]
                                    assert(a.r<=b.x or b.r<=a.x or a.b<=b.y or b.b<=a.y,m[1]..' overlaps '..r[1]..': '..label)
                                end
                                for _,o in ipairs(mine) do
                                    if o~=m then local b=o[2] assert(a.r<=b.x or b.r<=a.x or a.b<=b.y or b.b<=a.y,'the two icons overlap: '..label) end
                                end
                            end
                            local nb=box(f.name)
                            assert(nb.w>=math.min(math.ceil(f.textSize*2.5),math.floor(f.labelWidth*.35)),'the name keeps a few letters ('..nb.w..'): '..label)
                            seen=seen+1
                        end
                    end
                end
            end
        end
    end
    assert(seen>0)
end)

print("status17: "..n.." passed")
if failed then error(failed.." status17 test(s) failed") end
