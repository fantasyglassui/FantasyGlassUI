-- (17.0 in Fantasy Glass UI: clickable party and raid frames; click-casting) 17.0's party rows and raid cells sit in
-- secure unit buttons made by the game's own group headers (SecureGroupHeaderTemplate): a left click targets, a right
-- click opens the unit menu, the pointer over one shows the unit's tooltip. The game gives each button its unit, also
-- in a fight (a roster change), and the 17.0 card in it draws whatever unit its button has. Click-casting (clickCast,
-- off by default): spells or macros on mouse buttons with modifiers, per spec (clickSpec1-4), put on the buttons as
-- secure attributes out of combat only (a change in a fight waits for it to end), and on the header so a button made
-- in a fight has them too. This loads 17.0's files in a small stand-in for the game, with a stand-in group header that
-- runs the header's setup snippet as the game does (no add-on globals there), and checks each of those.
unpack=unpack or table.unpack
local loadstring=loadstring or load
local n=0
local function test(name,fn) fn(); n=n+1; print('PASS clickcast17: '..name) end
local function read(p) local f=assert(io.open(p,'rb')) local s=f:read('*a') f:close() return s end

-- A secret: any comparison, sum, join or conversion of it is an error, as in the game.
local smt={}
local function boom() error('secret value used in arithmetic or a comparison',2) end
for _,k in ipairs({'__lt','__le','__add','__sub','__mul','__div','__mod','__pow','__unm','__concat','__len','__tostring','__call'}) do smt[k]=boom end
smt.__index=function() error('secret value indexed',2) end
local function secret(v) return setmetatable({v},smt) end
local function isSecret(v) return getmetatable(v)==smt end
function issecretvalue(v) return isSecret(v) end

-- The fight: a protected frame (made from a secure template, or the game's header) refuses these while it lasts,
-- unless the game's own secure code (the header, a state driver) is the one asking.
local combat=false
local secureDepth=0
local PROTECTED={Show=true,Hide=true,SetShown=true,SetPoint=true,ClearAllPoints=true,SetAllPoints=true,SetSize=true,SetWidth=true,
    SetHeight=true,SetParent=true,SetAttribute=true,RegisterForClicks=true,SetScale=true,EnableMouse=true,SetFrameLevel=true,SetAlpha=true}
local blocked,manualUnit={},{}
local methods={}
local function widget(kind,parent,template)
    local t={kind=kind,parent=parent,template=template,shown=true,w=1,h=1,attr={},events={},hooks={},alpha=1,level=parent and (parent.level or 0)+1 or 0}
    return setmetatable(t,{__index=function(self,k)
        local m=methods[k] or (type(k)=='string' and k:match('^%u') and function() end)
        if not m then return nil end
        if PROTECTED[k] and rawget(self,'template') then
            return function(...)
                if combat and secureDepth==0 then blocked[#blocked+1]=k..' '..tostring(rawget(self,'name')) return end
                return m(...)
            end
        end
        return m
    end})
end
local function script(t,k,...)
    local s=rawget(t,'scripts') and t.scripts[k]
    if s then s(t,...) end
    for _,h in ipairs(t.hooks[k] or {}) do h(t,...) end
end
local headerUpdate
function methods.Show(t) local was=t.shown t.shown=true if not was then script(t,'OnShow') if t.isHeader then headerUpdate(t) end end end
function methods.Hide(t) local was=t.shown t.shown=false if was then script(t,'OnHide') end end
function methods.IsShown(t) return t.shown end
function methods.IsVisible(t) local f=t while f do if not f.shown then return false end f=f.parent end return true end
function methods.SetShown(t,v) if v then t:Show() else t:Hide() end end
function methods.SetSize(t,w,h) assert(not isSecret(w) and not isSecret(h)) t.w,t.h=w,h end
function methods.SetWidth(t,w) t.w=w end
function methods.SetHeight(t,h) t.h=h end
function methods.GetWidth(t) return t.w end
function methods.GetHeight(t) return t.h end
function methods.SetPoint(t,point,rel,relPoint,x,y) t.point,t.rel,t.relPoint,t.x,t.y=point,rel,relPoint,x,y end
function methods.ClearAllPoints(t) t.point=nil end
function methods.SetTexture(t,file) t.file=file return true end
function methods.SetColorTexture(t,r,g,b) t.file='colour' t.colour={r,g,b} end
function methods.SetVertexColor(t,r,g,b) t.colour={r,g,b} end
function methods.GetFont() return 'Fonts\\FRIZQT__.TTF',12,'' end
function methods.SetText(t,s) t.text=s end
function methods.GetText(t) return t.text end
function methods.SetFormattedText(t,fmt,...) t.text={fmt,...} end
function methods.SetParent(t,p) t.parent=p end
function methods.GetParent(t) return t.parent end
function methods.GetName(t) return t.name end
function methods.GetFrameLevel(t) return t.level end
function methods.SetAlpha(t,a) assert(type(a)=='number','plain alpha') t.alpha=a end
function methods.GetAlpha(t) return t.alpha end
function methods.IsProtected(t) return rawget(t,'template')~=nil,rawget(t,'template')~=nil end
function methods.CreateTexture(t) return widget('Texture',t) end
function methods.CreateFontString(t) return widget('FontString',t) end
function methods.CreateMaskTexture(t) return widget('MaskTexture',t) end
function methods.SetMinMaxValues(t,a,b) t.min,t.max=a,b end
function methods.SetValue(t,v) t.value=v end
function methods.SetScript(t,k,fn) t.scripts=t.scripts or {} t.scripts[k]=fn end
function methods.HookScript(t,k,fn) t.hooks[k]=t.hooks[k] or {} table.insert(t.hooks[k],fn) end
function methods.GetAttribute(t,k) return t.attr[k] end
function methods.SetAttribute(t,k,v)
    if k=='unit' and t.kind=='Button' and t.parent and t.parent.isHeader and secureDepth==0 then manualUnit[#manualUnit+1]=t.name end
    t.attr[k]=v
    script(t,'OnAttributeChanged',k,v)
    if t.isHeader and k~='_ignore' and not t.attr._ignore and t:IsVisible() then headerUpdate(t) end
end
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
    if template=='SecureGroupHeaderTemplate' or template=='SecurePartyHeaderTemplate' or template=='SecureRaidGroupHeaderTemplate' then
        f.isHeader=true f.shown=false
    end
    return f
end
UIParent=widget('Frame')
UIParent.w,UIParent.h=1920,1080
function InCombatLockdown() return combat end

-- The game's group: solo, a party (party1-4) or a raid (raid1-40).
local roster={party=false,raid=false,members={},playerRole='HEALER',names={}}
local function memberOf(unit)
    if unit=='player' then return {name='Me',role=roster.playerRole,group=1} end
    local i=tonumber(unit:match('^party(%d)$') or '')
    if i and roster.party and not roster.raid then return roster.members[i] end
    i=tonumber(unit:match('^raid(%d+)$') or '')
    if i and roster.raid then return roster.members[i] end
end
function UnitExists(u) return memberOf(u)~=nil or u=='player' end
function UnitName(u) local m=memberOf(u) return m and m.name or nil end
function UnitIsConnected() return true end
function UnitIsDeadOrGhost() return false end
function UnitIsUnit(a,b) return a==b end
function UnitGroupRolesAssigned(u) local m=memberOf(u) return m and m.role or 'NONE' end
function UnitHealth() return 800 end
function UnitHealthMax() return 1000 end
function UnitPower() return 50 end
function UnitPowerMax() return 100 end
function UnitClass() return 'Priest','PRIEST' end
function IsInGroup() return roster.party or roster.raid end
function IsInRaid() return roster.raid end
function GetNumGroupMembers() return roster.raid and #roster.members or roster.party and #roster.members+1 or 0 end
function GetNumSubgroupMembers() return roster.party and #roster.members or 0 end
function GetRaidRosterInfo(i) local m=roster.raid and roster.members[i] if m then return m.name,0,m.group end end
function UnitInRange(u) return u~='party3',true end
local tooltip={}
GameTooltip={SetOwner=function(_,o) tooltip.owner=o end,SetUnit=function(_,u) tooltip.unit=u end,Show=function() tooltip.shown=true end,
    Hide=function() tooltip.shown=false end}
-- The spell book: two helpful spells, a harmful one and a passive one.
local book={{id=774,name='Rejuvenation',help=true},{id=8936,name='Regrowth',help=true},{id=5176,name='Wrath',help=false},{id=1,name='Passive',help=true,passive=true}}
Enum={SpellBookSpellBank={Player=0,Pet=1},SpellBookItemType={Spell=1,Flyout=4}}
C_SpellBook={
    GetNumSpellBookSkillLines=function() return 1 end,
    GetSpellBookSkillLineInfo=function() return {itemIndexOffset=0,numSpellBookItems=#book} end,
    GetSpellBookItemInfo=function(slot) local s=book[slot] return s and {spellID=s.id,name=s.name,itemType=1,isPassive=s.passive==true,isOffSpec=false,iconID=136081} end,
    IsSpellBookItemHelpful=function(slot) return book[slot] and book[slot].help end,
}
C_Spell={GetSpellName=function(id) for _,s in ipairs(book) do if s.id==id then return s.name end end end}
local spec=1
C_SpecializationInfo={GetSpecialization=function() return spec end}

-- The game's state drivers: "[group:raid] hide; [group:party] show; hide", evaluated by the game (secure).
local drivers={}
local drive
function RegisterStateDriver(f,state,expr) if combat then blocked[#blocked+1]='RegisterStateDriver' return end drivers[f]={state,expr} drive() end
function UnregisterStateDriver(f) if combat then blocked[#blocked+1]='UnregisterStateDriver' return end drivers[f]=nil end
drive=function()
    secureDepth=secureDepth+1
    for f,d in pairs(drivers) do
        local pick
        for clause in (d[2]..';'):gmatch('%s*(.-);') do
            local cond,act=clause:match('^%[(.-)%]%s*(%a+)$')
            if not cond then act=clause:match('^(%a+)$') end
            local ok=not cond or cond=='group:raid' and roster.raid or cond=='group:party' and (roster.party or roster.raid)
            if ok and act then pick=act break end
        end
        if pick=='show' then f:Show() else f:Hide() end
    end
    secureDepth=secureDepth-1
end
-- The header's setup snippet, in a sandbox with nothing but its frame handles (as the game's restricted code).
local function handle(f)
    return {GetParent=function() return handle(f.parent) end,GetAttribute=function(_,k) return f.attr[k] end,
        SetAttribute=function(_,k,v) f:SetAttribute(k,v) end,SetWidth=function(_,w) f.w=w end,SetHeight=function(_,h) f.h=h end,
        GetName=function() return f.name end,CallMethod=function(_,m,...) return f[m](f,...) end}
end
local function runInit(h,b)
    local code=h.attr.initialConfigFunction
    assert(type(code)=='string','the header has its setup snippet')
    local fn=assert(loadstring(code))
    local env={self=handle(b)}
    if setfenv then setfenv(fn,env) else fn=assert(load(code,'init','t',env)) end
    fn()
end
headerUpdate=function(h)
    secureDepth=secureDepth+1
    local a=h.attr
    local units={}
    local kind=roster.raid and a.showRaid and 'RAID' or (roster.party or roster.raid) and a.showParty and 'PARTY' or nil
    if kind=='RAID' then
        for i,m in ipairs(roster.members) do
            local ok=true
            if a.groupFilter then ok=false for g in tostring(a.groupFilter):gmatch('[^,]+') do if tonumber(g)==m.group then ok=true end end end
            if ok then units[#units+1]={unit='raid'..i,i=i,group=tostring(m.group),role=m.role} end
        end
    elseif kind=='PARTY' then
        if a.showPlayer then units[#units+1]={unit='player',i=0,role=roster.playerRole,group='1'} end
        for i=1,4 do if memberOf('party'..i) then units[#units+1]={unit='party'..i,i=i,role=roster.members[i].role,group='1'} end end
    end
    if a.groupBy then
        local order={}
        local k=0
        for g in tostring(a.groupingOrder):gmatch('[^,]+') do k=k+1 order[g]=k end
        table.sort(units,function(x,y)
            local gx=order[a.groupBy=='GROUP' and x.group or x.role or 'NONE'] or 99
            local gy=order[a.groupBy=='GROUP' and y.group or y.role or 'NONE'] or 99
            return gx<gy or gx==gy and x.i<y.i
        end)
    end
    local start=a.startingIndex or 1
    local need=math.max(1,#units-(start-1))
    for i=1,need do
        if not a['child'..i] then
            local b=CreateFrame(a.templateType or 'Button',h.name..'UnitButton'..i,h,a.template)
            h[i]=b a['child'..i]=b
            runInit(h,b)
        end
    end
    local shown=0
    for i=start,#units do
        shown=shown+1
        local b=a['child'..shown]
        b:ClearAllPoints() b:SetPoint(a.point or 'TOP',h,'TOP',0,0) b.slot=shown
        b:SetAttribute('unit',units[i] and units[i].unit)
        b:Show()
    end
    local j=shown+1
    while a['child'..j] do local b=a['child'..j] b:Hide() b:SetAttribute('unit',nil) j=j+1 end
    secureDepth=secureDepth-1
end
local function children(h) local t,i={},1 while h and h.attr['child'..i] do t[#t+1]=h.attr['child'..i] i=i+1 end return t end

-- 17.0's own files, and a small stand-in for the rest of it (its runtime keeps the listeners here).
local F={text={},current={},health={missing={},ready={}},ui=nil}
_G.FantasyGlassUI17=F
function F.T(k) return k end
function F.finite(v) return type(v)=='number' and v==v and v>-math.huge and v<math.huge end
function F.clean(s,max) return type(s)=='string' and #s>0 and #s<=(max or 64) end
function F.copy(t) if type(t)~='table' then return t end local c={} for k,v in pairs(t) do c[k]=F.copy(v) end return c end
function F.try(_,_,fn,...) local r={pcall(fn,...)} if not r[1] then error(r[2]) end return unpack(r) end
function F.say() end
local owners,listeners={},{}
F.runtime={owners=owners,replaced=0}
function F.runtime.register(name,spec) local o={name=name,spec=spec,jobs={},merged=0} owners[name]=o return o end
function F.runtime.on(o,ev,fn) listeners[ev]=listeners[ev] or {} listeners[ev][o.name]=fn return true end
function F.runtime.schedule(_,_,_,fn) fn() return true end
function F.runtime.mark(_,_,_,fn) fn() return true end
function F.runtime.cancel() end
function F.runtime.emit() end
function F.runtime.every() return true end
function F.runtime.quiet() end
function F.runtime.combatReady() return true end
local function fire(ev,...)
    if ev=='PLAYER_REGEN_DISABLED' then F.client.combat=true elseif ev=='PLAYER_REGEN_ENABLED' then F.client.combat=nil end
    for _,fn in pairs(listeners[ev] or {}) do fn(ev,...) end
    for _,f in ipairs(made) do if f.events[ev] and f.scripts and f.scripts.OnEvent then f.scripts.OnEvent(f,ev,...) end end
end
F.art={media='Interface\\AddOns\\FantasyGlassUI\\Media\\',layer=function() return nil end,font=function() end,card=function() end}
F.style={root='Interface\\AddOns\\FantasyGlassUI\\Media\\starcut\\'}
F.warnings={watched=function() return false end}
F.trial={}
for _,file in ipairs({'Client/Capabilities.lua','Configuration/Settings.lua','Presentation/Type.lua','Presentation/Controls.lua','Presentation/Layout.lua',
    'Presentation/Starcut.lua','Presentation/Docking.lua','Gameplay/Readouts.lua','Gameplay/Encounter.lua','Gameplay/Vitality.lua','Gameplay/Group.lua',
    'Gameplay/Resting.lua','Gameplay/Clicks.lua','Gameplay/Units.lua','Gameplay/Raid.lua'}) do
    local chunk=loadfile('FantasyGlassUI/Remastered/'..file)
    assert(chunk,'missing or broken: '..file)
    chunk('FantasyGlassUI',F)
end
F.client.transitions=true
-- (the linked rows, cast bars and action monitor are not this test's: quiet stand-ins)
for _,k in ipairs({'stop','arrange','listen','link','refreshCast','actions'}) do F.encounter[k]=function() end end
F.encounter.opponents=function() return {} end
local style={size=15,starcut=false,solid=false,family='Fantasy',design='Astral',bg={0,0,0},accent={.3,.8,.9},secondary={.4,.5,.9},
    light={1,1,1},button={.1,.1,.15},rims=true,clean=false,mark='mark',ring='ring',path='p\\'}
F.style.forView=function() return style end
F.current=F.settings.resolve({})
local v=F.current
v.raid,v.hud,v.party=true,true,true
local K=assert(F.clicks,'F.clicks: the click module (Gameplay/Clicks.lua)')
local S=F.settings

-- A party of three and the player.
roster.party=true
roster.members={{name='Tank',role='TANK'},{name='Mage',role='DAMAGER'},{name='Rogue',role='DAMAGER'}}
local units,grid=F.units,F.raid
owners.Units.spec.start(owners.Units)
owners.Raid.spec.start(owners.Raid)
local party=K.party and K.party.header or _G.FantasyGlassUI17Party
local function byUnit(h,u) for _,b in ipairs(children(h)) do if b.attr.unit==u then return b end end end

test('settings: clickCast off by default; four per-spec binding strings, personal, in Party and raid',function()
    local d=S.fields.clickCast
    assert(d and d.default==false and d.group=='Layout' and d.optional,'clickCast: a new extra, off')
    for i=1,4 do
        local s=S.fields['clickSpec'..i]
        assert(s and s.default=='' and s.optional and s.personal,'clickSpec'..i)
    end
    local M=read('FantasyGlassUI_Options/Remastered/Menu.lua')
    assert(M:find('join%("Layout","Party and raid","clickCast clickSpec1 clickSpec2 clickSpec3 clickSpec4"%)'),'in the Party and raid topic')
end)
test('the binding string: spell IDs, spell or macro names, Target and Menu; junk is refused',function()
    local list=S.clickList('s1=774;2=menu;c2=m:Heals;3=Renew;a5=target')
    assert(list and #list==5)
    assert(list[1].mod=='s' and list[1].button==1 and list[1].kind=='spell' and list[1].value==774)
    assert(list[2].kind=='menu' and list[3].kind=='macro' and list[3].value=='Heals' and list[4].value=='Renew' and list[5].kind=='target')
    assert(S.valid('clickSpec1','') and S.valid('clickSpec1','s1=774'))
    for _,bad in ipairs({'s1=774;s1=775','x1=774','6=774','1=/cast Heal','1=a|cffff0000','1=Heal\nMe','1=m:/run x','1=[@mouseover] Heal','1=',
        '1=Heal;;2=menu','1=99999999999',string.rep('1=target;',200),'1=say "hi"'}) do
        assert(not S.valid('clickSpec1',bad),'refused: '..bad)
    end
    assert(not S.valid('clickSpec1',5) and not S.valid('clickCast','yes'))
end)
test('party rows: a secure group header the game fills; each row a secure unit button with its card',function()
    assert(party and party.isHeader and party.template=='SecureGroupHeaderTemplate','a secure group header')
    assert(party.attr.template=='SecureUnitButtonTemplate' and party.attr.showParty==true and not party.attr.showRaid)
    assert(drivers[party] and drivers[party][2]:find('%[group:raid%] hide'),'the game shows it in a party and hides it in a raid')
    assert(party:IsVisible(),'shown in a party')
    for _,u in ipairs({'party1','party2','party3'}) do
        local b=byUnit(party,u)
        assert(b and b.template=='SecureUnitButtonTemplate' and b.kind=='Button',u)
        assert(b.attr['*type1']=='target' and b.attr['*type2']=='togglemenu','left targets, right opens the menu: '..u)
        assert(b.clicks and b.clicks[1]=='AnyUp','every mouse button')
        local card=b.card17
        assert(card and card.parent==b and card.mouse==false,'the card sits in the button; clicks go to the button')
        assert(units.party[u]==card and units.cards[u]==card,'F.units.party follows the button')
        assert(card.name.text==memberOf(u).name,'the card draws its button\'s unit: '..u)
        assert(card.shown)
    end
    assert(#manualUnit==0,'the game gives units, not the add-on: '..table.concat(manualUnit,', '))
end)
test('the rows keep 17.0\'s layout: the plan\'s column, row height and gap, and Move\'s partyDX',function()
    local plan=F.layout.plan(v,UIParent:GetWidth(),UIParent:GetHeight(),4)
    assert(party.point=='TOP' and party.rel==UIParent and party.relPoint=='TOPLEFT')
    assert(party.x==plan.x+plan.partyX+plan.span/2 and party.y==-(plan.y+plan.partyY),'where the plan puts the rows')
    assert(party.attr.point=='TOP' and party.attr.yOffset==-8)
    local b=byUnit(party,'party1')
    assert(b.w==plan.span and b.h==plan.row,'the plan\'s row size')
    v.partyDX=50 fire('@settings')
    local moved=F.layout.plan(v,UIParent:GetWidth(),UIParent:GetHeight(),4)
    assert(party.x==moved.x+moved.partyX+moved.span/2 and moved.partyX==plan.partyX+50,'Move shifts it')
    v.partyDX=0 fire('@settings')
end)
test('Role order: the header groups by role, as 17.0 sorts',function()
    v.partyOrder='Role' fire('@settings')
    assert(party.attr.groupBy=='ASSIGNEDROLE' and party.attr.groupingOrder=='TANK,HEALER,DAMAGER,NONE')
    v.partyOrder='Roster' fire('@settings')
    assert(party.attr.groupBy==nil)
end)
test('the pointer over a row shows the unit\'s tooltip',function()
    local b=byUnit(party,'party2')
    script(b,'OnEnter') assert(tooltip.unit=='party2' and tooltip.shown)
    script(b,'OnLeave') assert(not tooltip.shown)
end)
test('a roster change in a fight: the game moves the units, the cards follow, nothing protected is touched',function()
    combat=true fire('PLAYER_REGEN_DISABLED')
    local b2=byUnit(party,'party2')
    table.remove(roster.members,1)                       -- the tank leaves: party1 is now the mage
    drive() headerUpdate(party) fire('GROUP_ROSTER_UPDATE')
    assert(#blocked==0,'blocked: '..table.concat(blocked,', '))
    assert(#manualUnit==0,'no SetAttribute("unit") from the add-on')
    local b1=byUnit(party,'party1')
    assert(b1 and b1.card17.name.text=='Mage' and units.party.party1==b1.card17,'party1\'s card draws the mage')
    assert(not byUnit(party,'party3'),'two members left')
    for _,b in ipairs(children(party)) do
        if b:IsVisible() then assert(b.card17.name.text==memberOf(b.attr.unit).name,'each shown row draws its button\'s unit') end
    end
    assert(b2.attr.unit==nil or b2.card17.name.text==memberOf(b2.attr.unit).name)
    for u,card in pairs(units.party) do assert(card.button17.attr.unit==u,'no card claims a unit its button lacks: '..u) end
    combat=false fire('PLAYER_REGEN_ENABLED')
    table.insert(roster.members,1,{name='Tank',role='TANK'})
    drive() headerUpdate(party) fire('GROUP_ROSTER_UPDATE')
end)
test('range fade and quiet-when-idle change the inner card only, never the secure button',function()
    v.rangeFade='Party and raid'
    local b=byUnit(party,'party3')
    F.group.fade(b.card17,'party3')
    assert(b.card17.alpha==.45 and b.alpha==1,'the card fades, the button stays')
    combat=true
    F.group.fadeAll()
    assert(#blocked==0,'nothing protected: '..table.concat(blocked,', '))
    combat=false
    v.rangeFade='Off' F.group.fadeAll(true)
    assert(b.card17.alpha==1)
end)

-- The raid.
local function raidOf(count)
    roster.party,roster.raid=false,true
    roster.members={}
    for i=1,count do roster.members[i]={name='R'..i,group=math.ceil(i/5),role=i<=2 and 'TANK' or i<=5 and 'HEALER' or 'DAMAGER'} end
    drive()
    for _,f in ipairs(made) do if f.isHeader and f:IsVisible() then headerUpdate(f) end end
    fire('GROUP_ROSTER_UPDATE')
end
test('raid cells: a secure raid header the game fills; each cell its own secure unit button',function()
    raidOf(12)
    assert(not party:IsVisible(),'party rows step aside in a raid')
    local h=K.raid and K.raid.all
    assert(h and h.isHeader and h.attr.showRaid==true and h:IsVisible(),'the raid header')
    assert(drivers[h] and drivers[h][2]:find('%[group:raid%] show'))
    for i=1,12 do
        local card=grid.cells[i]
        assert(card and card.raidToken=='raid'..i,'cell '..i)
        local b=card.button17
        assert(b and b.template=='SecureUnitButtonTemplate' and b.attr.unit=='raid'..i and card.parent==b)
        assert(b.attr['*type1']=='target' and b.attr['*type2']=='togglemenu')
        assert(card.name.text=='R'..i)
    end
    assert(#children(h)>=40,'all forty buttons made out of combat, none needed in a fight')
    assert(not children(h)[40].card17,'a card only for a button that has had a unit')
    local rect=grid.bounds
    assert(h.point=='TOPLEFT' and h.x==rect.x and h.y==-rect.y,'at the roster\'s dock')
    assert(h.attr.point=='LEFT' and h.attr.unitsPerColumn==rect.columns and h.attr.columnAnchorPoint=='TOP' and h.attr.xOffset==6 and h.attr.columnSpacing==6)
    assert(children(h)[1].w==rect.width and children(h)[1].h==rect.height)
    assert(#manualUnit==0)
end)
test('raid order: Role and Group group the header; Bands use one header per subgroup',function()
    v.raidOrder='Role' fire('@settings')
    assert(K.raid.all.attr.groupBy=='ASSIGNEDROLE')
    v.raidOrder='Group' fire('@settings')
    assert(K.raid.all.attr.groupBy=='GROUP' and K.raid.all.attr.groupingOrder=='1,2,3,4,5,6,7,8')
    v.raidOrder='Bands' fire('@settings')
    assert(not K.raid.all:IsVisible(),'the one header steps aside')
    for g=1,3 do
        local h=K.raid.bands[g]
        assert(h and h:IsVisible() and h.attr.groupFilter==tostring(g),'band '..g)
    end
    for i=1,12 do assert(grid.cells[i] and grid.cells[i].button17.attr.unit=='raid'..i and grid.cells[i].button17.parent==K.raid.bands[math.ceil(i/5)],'cell '..i) end
    v.raidOrder='Roster' fire('@settings')
    for i=1,12 do assert(grid.cells[i].button17.parent==K.raid.all) end
end)
test('a raid member leaving in a fight: the header reassigns, the cells follow, nothing protected is touched',function()
    combat=true fire('PLAYER_REGEN_DISABLED')
    table.remove(roster.members,3)
    for _,f in ipairs(made) do if f.isHeader and f:IsVisible() then headerUpdate(f) end end
    fire('GROUP_ROSTER_UPDATE')
    assert(#blocked==0,'blocked: '..table.concat(blocked,', '))
    assert(#manualUnit==0)
    for i=1,11 do
        local card=grid.cells[i]
        assert(card and card.button17.attr.unit=='raid'..i and card.name.text==roster.members[i].name,'cell '..i..' draws raid'..i)
    end
    for _,card in ipairs(grid.all) do
        if card.raidToken then assert(card.button17.attr.unit==card.raidToken,'a card follows its own button') end
    end
    F.group.sweep() F.group.cueAll() F.group.fadeAll()
    combat=false fire('PLAYER_REGEN_ENABLED')
end)

-- Click-casting.
local function everyButton()
    local t={}
    for _,f in ipairs(made) do if f.isHeader then for _,b in ipairs(children(f)) do t[#t+1]=b end end end
    return t
end
test('off by default: no spell on any button, target and menu still there',function()
    assert(v.clickCast==false)
    v.clickSpec1='s1=774;2=8936'
    fire('@settings')
    for _,b in ipairs(everyButton()) do
        assert(b.attr['shift-type1']==nil and b.attr['type2']==nil and b.attr['shift-spell1']==nil,'nothing while off')
        assert(b.attr['*type1']=='target' and b.attr['*type2']=='togglemenu')
    end
end)
test('on: the current spec\'s bindings go on every button as secure attributes, out of combat',function()
    v.clickCast=true
    v.clickSpec1='s1=774;2=menu;c2=m:Heals;3=Renew;a4=target'
    fire('@settings')
    for _,b in ipairs(everyButton()) do
        local a=b.attr
        assert(a['shift-type1']=='spell' and a['shift-spell1']==774,'shift-left casts Rejuvenation')
        assert(a['type2']=='togglemenu' and a['ctrl-type2']=='macro' and a['ctrl-macro2']=='Heals')
        assert(a['type3']=='spell' and a['spell3']=='Renew' and a['alt-type4']=='target')
        assert(a['*type1']=='target' and a['*type2']=='togglemenu','the defaults stay for the rest')
    end
    spec=2 v.clickSpec2='1=8936' fire('PLAYER_SPECIALIZATION_CHANGED','player')
    local b=everyButton()[1]
    assert(b.attr['type1']=='spell' and b.attr['spell1']==8936 and b.attr['shift-type1']==nil,'spec 2 has its own set; the old one is gone')
    spec=1 fire('PLAYER_SPECIALIZATION_CHANGED','player')
    assert(b.attr['shift-spell1']==774 and b.attr['type1']==nil)
end)
test('a change in a fight waits for the fight to end; nothing protected is touched meanwhile',function()
    combat=true fire('PLAYER_REGEN_DISABLED')
    v.clickSpec1='s1=8936'
    fire('@settings')
    assert(#blocked==0,'blocked: '..table.concat(blocked,', '))
    local b=everyButton()[1]
    assert(b.attr['shift-spell1']==774,'unchanged in the fight')
    assert(K.pending,'queued')
    combat=false fire('PLAYER_REGEN_ENABLED')
    assert(b.attr['shift-spell1']==8936 and b.attr['type3']==nil,'in place once it ends')
end)
test('a button the game makes in a fight gets the bindings from the header\'s snippet',function()
    local h=K.raid.all
    assert(h.attr.fguiClicks and h.attr.fguiClicks>0,'the header carries the bindings')
    local code=h.attr.initialConfigFunction
    for name in code:gmatch('([%a_][%w_]*)%s*[%(%.:=]') do
        assert(({self=true,header=true,local_=true,['local']=true,i=true,k=true,n=true,['for']=true,['do']=true,['if']=true,['then']=true,['end']=true})[name]
            or name:match('^[A-Z]') or name=='GetParent','the snippet uses only its frame handles: '..name)
    end
    combat=true
    local b=CreateFrame('Button','FantasyGlassUI17RaidLate',h,'SecureUnitButtonTemplate')
    secureDepth=secureDepth+1 runInit(h,b) secureDepth=secureDepth-1
    assert(b.attr['shift-type1']=='spell' and b.attr['shift-spell1']==8936 and b.attr['*type1']=='target' and b.attr['*type2']=='togglemenu')
    assert(b.w==h.attr.fguiW and b.h==h.attr.fguiH and not b.card17,'sized; its card waits for a unit')
    secureDepth=secureDepth+1 b:SetAttribute('unit','raid40') secureDepth=secureDepth-1
    assert(b.card17 and b.card17.parent==b,'a unit: its card made, in the fight')
    secureDepth=secureDepth+1 b:SetAttribute('unit',nil) secureDepth=secureDepth-1
    assert(#blocked==0,'blocked: '..table.concat(blocked,', '))
    combat=false
end)
test('turned off again: the spell attributes go, target and menu stay',function()
    v.clickCast=false fire('@settings')
    for _,b in ipairs(everyButton()) do assert(b.attr['shift-type1']==nil and b.attr['shift-spell1']==nil and b.attr['*type1']=='target') end
    assert((K.raid.all.attr.fguiClicks or 0)==0)
end)
test('the raid turned off in a fight: its headers stay until the fight ends, then go; nothing protected is touched',function()
    combat=true fire('PLAYER_REGEN_DISABLED')
    owners.Raid.spec.stop(owners.Raid)
    for _,list in pairs(listeners) do list.Raid=nil end          -- (the runtime drops a stopped owner's listeners)
    assert(#blocked==0,'blocked: '..table.concat(blocked,', '))
    assert(K.raid.all:IsVisible() and drivers[K.raid.all],'still there in the fight')
    combat=false fire('PLAYER_REGEN_ENABLED')
    assert(not K.raid.all:IsVisible() and not drivers[K.raid.all],'down once it ends')
    for _,card in ipairs(grid.all) do assert(not card:IsVisible()) end
    owners.Raid.spec.start(owners.Raid)
    assert(K.raid.all:IsVisible() and grid.cells[1] and grid.cells[1].name.text=='R1','back')
end)
test('solo, then a party forms in a fight: the game shows the armed header, the rows draw, nothing protected is touched',function()
    roster.party,roster.raid,roster.members=false,false,{}
    drive() fire('GROUP_ROSTER_UPDATE')
    assert(not party:IsVisible() and drivers[party],'solo: hidden, but armed')
    assert(not K.raid.all:IsVisible() and drivers[K.raid.all],'the raid headers too')
    combat=true fire('PLAYER_REGEN_DISABLED')
    roster.party=true roster.members={{name='Healer',role='HEALER'},{name='Hunter',role='DAMAGER'}}
    drive() fire('GROUP_ROSTER_UPDATE')
    assert(party:IsVisible(),'shown by the game')
    local b=byUnit(party,'party1')
    assert(b and b.card17.name.text=='Healer' and b.card17.shown and b.card17.eligible)
    assert(#blocked==0,'blocked: '..table.concat(blocked,', '))
    combat=false fire('PLAYER_REGEN_ENABLED')
end)
test('the studio lists the player\'s known helpful spells from the spell book, plus Target and Menu',function()
    local list=K.spells()
    local ids={}
    for _,s in ipairs(list) do ids[s.id]=s.name end
    assert(ids[774]=='Rejuvenation' and ids[8936]=='Regrowth','helpful spells')
    assert(not ids[5176] and not ids[1],'no harmful or passive spell')
    local page=read('FantasyGlassUI_Options/Remastered/ClickCasting.lua')
    assert(page:find('"Target"') and page:find('"Menu"') and page:find('F.clicks.spells'),'the page offers Target, Menu and the spell book')
    assert(read('FantasyGlassUI_Options/FantasyGlassUI_Options.toc'):find('Remastered\\ClickCasting.lua',1,true))
    assert(read('FantasyGlassUI/FantasyGlassUI.toc'):find('Remastered\\Gameplay\\Clicks.lua\r?\nRemastered\\Gameplay\\Units.lua'),'loaded before the party rows')
end)
test('every word of the page, the module and the settings is translated in all eight languages (clickTerms)',function()
    local registered
    local L={api=1,version='x',text={},ui={},providers={register=function(_,_,t) registered=t end}}
    function L.T(k) return k end
    function L.try(_,_,fn,...) return pcall(fn,...) end
    local keep=_G.FantasyGlassUI17
    _G.FantasyGlassUI17=L
    assert(loadfile('FantasyGlassUI_Locales/Remastered/Languages.lua'))('FantasyGlassUI_Locales',L)
    _G.FantasyGlassUI17=keep
    local src=read('FantasyGlassUI_Locales/Remastered/Languages.lua')
    assert(src:find('local clickTerms={',1,true) and src:find('for _,row in ipairs(clickTerms) do',1,true),'its own table and loop line')
    local words={}
    for _,file in ipairs({'FantasyGlassUI_Options/Remastered/ClickCasting.lua','FantasyGlassUI/Remastered/Gameplay/Clicks.lua'}) do
        for w in read(file):gmatch('T%("([^"]+)"%)') do words[w]=true end
    end
    for _,w in ipairs({'Left button','Right button','Middle button','Button 4','Button 5','No modifier','Shift','Ctrl','Alt'}) do words[w]=true end
    words[S.fields.clickCast.label]=true
    for i=1,4 do words[S.fields['clickSpec'..i].label]=true end
    for _,code in ipairs({'deDE','frFR','esES','itIT','ptBR','ruRU','koKR','zhCN'}) do
        local t=assert(registered[code],code)
        for w in pairs(words) do assert(type(t[w])=='string' and t[w]~='',code..': '..w) end
        for _,w in ipairs({'%d bindings brought over from 16.x.','Spec %d'}) do assert(select(2,t[w]:gsub('%%d',''))==1,code..': one %d in '..w) end
    end
end)
assert(n==20,'all tests ran: '..n)
