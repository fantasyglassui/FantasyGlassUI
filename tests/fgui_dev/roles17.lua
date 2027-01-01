-- (17.0 in Fantasy Glass UI: role profiles and share codes) Two 17.0 features, loaded from 17.0's own files in a small
-- stand-in for the game:
--  * Layouts that switch with your role or spec: the player links one of their saved 17.0 profiles (the experience
--    library, /fgui library save <name>) to Tank, Healer, Damage and to each spec; when the role or spec changes, the
--    linked profile goes on, out of combat only (a change in a fight waits for its end), with one chat line. Off by
--    default (profileByRole).
--  * Share your setup with a code: the whole 17.0 profile as one string (FG17P1), pasted back through 17.0's preview and
--    Review; a malformed, oversized or unknown code is refused, and nothing in a code is ever run.
unpack=unpack or table.unpack
local n=0
local function test(name,fn) fn(); n=n+1; print('PASS roles17: '..name) end

-- The game.
local combat=false
local said={}
local spec,specRole,groupRole=1,{'DAMAGER','HEALER','TANK','DAMAGER'},'NONE'
local function widget()
    local t={events={},shown=true}
    return setmetatable(t,{__index=function(_,k)
        if k=='RegisterEvent' then return function(self,e) self.events[e]=true return true end end
        if k=='UnregisterEvent' then return function(self,e) self.events[e]=nil end end
        if k=='IsEventRegistered' then return function(self,e) return self.events[e]==true end end
        if k=='SetScript' then return function(self,s,fn) self[s]=fn end end
        if type(k)=='string' and k:match('^%u') then return function() end end
    end})
end
function CreateFrame() return widget() end
UIParent=widget()
SlashCmdList={}
DEFAULT_CHAT_FRAME={AddMessage=function(_,s) said[#said+1]=s end}
function InCombatLockdown() return combat end
function UnitAffectingCombat() return combat end
function UnitName() return 'Tester' end
function GetRealmName() return 'Realm' end
function GetNormalizedRealmName() return 'Realm' end
function UnitFullName() return 'Tester','Realm' end
function IsInGroup() return false end
function IsInRaid() return false end
function GetBuildInfo() return '12.0.7','1','Jan 1 2027',120007 end
function UnitGroupRolesAssigned(u) if u=='player' then return groupRole end end
function GetSpecializationRole(i) return specRole[i] end
C_SpecializationInfo={GetSpecialization=function() return spec end,
    GetSpecializationInfo=function(i) return 100+i,'Spec '..i end}

-- 17.0's own files, in the order its .toc loads them.
for _,file in ipairs({'Bootstrap/Start.lua','Client/Capabilities.lua','Foundation/Runtime.lua','Configuration/Settings.lua',
    'Foundation/Storage.lua','Configuration/Presets.lua','Configuration/Library.lua','Configuration/Collections.lua',
    'Configuration/Profiles.lua','Configuration/Share.lua','Configuration/RoleProfiles.lua'}) do
    assert(loadfile('FantasyGlassUI_Remastered/'..file))('FantasyGlassUI_Remastered',_G.FantasyGlassUI17 or {})
end
local F=_G.FantasyGlassUI17
local S,D,R,C=F.settings,F.store,F.runtime,F.client
F.providers={open=function(page,d,arg) F.opened={page=page,draft=d,arg=arg} return 'opened' end}
F.safe=false
C.transitions=true
R.combatReady=function() return true end
assert(D.inspect(),'a new character: writable')
F.current=S.effective()
local RP=F.roleProfiles
local owner=R.owners.RoleProfiles
local function fire(ev,...) R.emit(ev,...) end
local function commit(values)
    local d=S.begin()
    for k,v in pairs(values) do assert(S.edit(d,k,v),k) end
    assert(D.commit(d))
end
local function fight(on)
    combat=on
    fire(on and 'PLAYER_REGEN_DISABLED' or 'PLAYER_REGEN_ENABLED')
end

-- Two saved profiles, as the player saves them (/fgui library save <name>).
commit({design='Emerald Grove',layout='Raid'})
assert(F.library.manage('save Healing')=='Applied experience saved · Healing')
commit({design='Dragonfire',layout='Dungeon'})
assert(F.library.manage('save Tanking')=='Applied experience saved · Tanking')
commit({design='Obsidian',layout='Centred'})

test('off by default: a setting in Layout > Rules, and the links in their own group, all optional',function()
    local d=S.fields.profileByRole
    assert(d and d.default==false and d.group=='Layout' and d.optional and d.choices[1]==false and d.choices[2]==true)
    for _,k in ipairs({'roleTank','roleHealer','roleDamage','roleSpec1','roleSpec2','roleSpec3','roleSpec4'}) do
        local f=S.fields[k]
        assert(f and f.default=='' and f.optional and f.link and f.group=='Profiles',k)
        assert(S.valid(k,'') and S.valid(k,'Healing') and not S.valid(k,'a|b') and not S.valid(k,('x'):rep(41)) and not S.valid(k,3),k)
    end
    assert(S.display('roleTank','')=='None' and S.display('roleTank','Tanking')=='Tanking')
    assert(owner and owner.spec.wanted()==false,'not running while off')
end)
test('off, a role change does nothing, even with a profile linked',function()
    commit({roleHealer='Healing'})
    R.reconcile()
    local rev=F.revision
    spec=2 fire('PLAYER_SPECIALIZATION_CHANGED','player')
    assert(F.revision==rev and F.saved.design=='Obsidian' and #said==0)
    assert(RP.check()==false)
    assert(F.revision==rev and F.saved.design=='Obsidian')
    spec=1
end)
test('on: out of combat, the role change puts the linked profile on, with one chat line',function()
    commit({profileByRole=true,roleTank='Tanking'})
    R.reconcile()
    assert(owner.state=='Active')
    local rev=F.revision
    said={}
    spec=2 fire('PLAYER_SPECIALIZATION_CHANGED','player')
    assert(F.revision==rev+1,'one commit')
    assert(F.saved.design=='Emerald Grove' and F.saved.layout=='Raid','the Healing profile is on')
    assert(F.saved.profileByRole==true and F.saved.roleHealer=='Healing' and F.saved.roleTank=='Tanking','links kept')
    assert(#said==1 and said[1]:find('Healing',1,true) and said[1]:find('Healer',1,true),tostring(said[1]))
    fire('PLAYER_SPECIALIZATION_CHANGED','player')
    fire('GROUP_ROSTER_UPDATE')
    assert(F.revision==rev+1 and #said==1,'the same role again: nothing more')
    assert(D.undo(),'one /fgui undo goes back')
    assert(F.saved.design=='Obsidian')
end)
test('in combat it waits; when the fight ends the linked profile goes on',function()
    said={}
    fight(true)
    local rev=F.revision
    spec=3 fire('PLAYER_SPECIALIZATION_CHANGED','player')
    assert(F.revision==rev and F.saved.design=='Obsidian' and #said==0,'nothing in a fight')
    assert(RP.waiting,'waits')
    fight(false)
    assert(F.revision==rev+1 and F.saved.design=='Dragonfire' and F.saved.layout=='Dungeon','the Tanking profile after the fight')
    assert(#said==1 and said[1]:find('Tanking',1,true))
    assert(not RP.waiting)
end)
test('a change and back inside one fight: nothing to do when it ends',function()
    said={}
    local rev=F.revision
    fight(true)
    spec=2 fire('PLAYER_SPECIALIZATION_CHANGED','player')
    spec=3 fire('PLAYER_SPECIALIZATION_CHANGED','player')
    fight(false)
    assert(F.revision==rev and #said==0)
end)
test('a spec link wins over the role link',function()
    commit({roleSpec2='Tanking',design='Obsidian'})
    said={}
    spec=2 fire('PLAYER_SPECIALIZATION_CHANGED','player')
    assert(F.saved.design=='Dragonfire' and said[1]:find('Spec 2',1,true),tostring(said[1]))
    commit({roleSpec2=''})
end)
test('a missing or deleted profile link is ignored safely: nothing changes, nothing breaks',function()
    commit({roleDamage='Gone',design='Obsidian'})
    said={}
    local rev=F.revision
    spec=1 fire('PLAYER_SPECIALIZATION_CHANGED','player')
    assert(F.revision==rev and F.saved.design=='Obsidian','nothing applied')
    assert(#said<=1 and (not said[1] or said[1]:find('Gone',1,true)))
    -- an unreadable library: also ignored
    local keep=D.root.experiences
    D.root.experiences={Healing='not a profile'}
    spec=2 fire('PLAYER_SPECIALIZATION_CHANGED','player')
    assert(F.revision==rev and F.saved.design=='Obsidian')
    D.root.experiences=keep
    assert(#F.health.issues==0,'no errors: '..tostring(F.health.issues[1]))
end)
test('no specializations (WoW: Forever): the group role, read with type checks',function()
    local api,role=C_SpecializationInfo,GetSpecializationRole
    C_SpecializationInfo,GetSpecializationRole=nil,nil
    said={}
    commit({design='Obsidian'})
    RP.reset()
    groupRole='NONE' fire('PLAYER_ROLES_ASSIGNED')
    groupRole='TANK' fire('PLAYER_ROLES_ASSIGNED')
    assert(F.saved.design=='Dragonfire','the Tank link')
    C_SpecializationInfo={GetSpecialization='not a function'}
    groupRole='HEALER' fire('PLAYER_ROLES_ASSIGNED')
    assert(F.saved.design=='Emerald Grove')
    C_SpecializationInfo,GetSpecializationRole=api,role
    groupRole='NONE'
    RP.reset()
end)

-- Share codes.
local function draft() return S.begin() end
test('share code round-trips the whole profile',function()
    commit({design='Astral',font=150,contrast=true,auraList='774,8936',displayHP='Missing %',castCue=1.5,offsetX=-32})
    local code=S.exportProfile()
    assert(type(code)=='string' and code:sub(1,7)=='FG17P1;' and #code<=S.SHARE_CAP)
    assert(not code:find('Healing',1,true) and not code:find('roleTank',1,true),'your links stay yours')
    local same=S.profilePreview(code,draft())
    assert(same and #same.changes==0,'nothing changes on the same profile')
    local before=F.copy(F.saved)
    commit({design='Obsidian',font=100,contrast=false,auraList='',displayHP=S.fields.displayHP.default,castCue=S.fields.castCue.default,offsetX=0})
    local v=assert(S.profilePreview(code,draft()))
    for _,def in ipairs(S.ordered) do
        if not def.link and def.id~='profileByRole' then assert(v.draft.values[def.id]==before[def.id],def.id) end
    end
    assert(#v.changes>=7)
    for _,c in ipairs(v.changes) do assert(S.fields[c.id] and c.before~=c.after and c.group) end
end)
test('the longest possible profile still fits under the cap',function()
    local d=S.begin()
    for _,def in ipairs(S.ordered) do
        if def.choices then
            local long
            for _,c in ipairs(def.choices) do if c~=def.default and (not long or #tostring(c)>#tostring(long)) then long=c end end
            if long~=nil then d.values[def.id]=long end
        end
    end
    d.values.auraList='2147483647,2147483646,2147483645,2147483644,2147483643,2147483642,2147483641,2147483640'
    d.values.watchSpells=d.values.auraList
    d.values.item,d.values.auraPin,d.values.starPattern=2147483647,2147483647,'ABCDEFGHIJKL'
    assert(S.validate(d.values))
    local keep=F.saved
    F.saved=d.values
    local code=S.exportProfile()
    F.saved=keep
    assert(#code<=S.SHARE_CAP,#code)
    assert(S.profilePreview(code,draft()),'and reads back')
end)
test('malformed, oversized and unknown codes are refused with a message',function()
    commit({design='Astral',font=150})
    local good=S.exportProfile()
    assert(good:find('design=Astral',1,true) and good:find('font=150',1,true))
    local bad={
        '',
        'hello',
        'FG17P9;design=Astral;~1.0',
        good:sub(1,#good-3),                                        -- cut short
        good:gsub('design=Astral','design=Pink'),                   -- an unknown value
        good:gsub('design=Astral','bogus=Astral'),                  -- an unknown key
        good:gsub('design=Astral','roleTank=Healing'),              -- a local key
        good:gsub('font=150','font=abc'),
        good:gsub('font=150','font=150;font=150'),                  -- twice
        'FG17P1;design=Astral|cffff0000;~1.0',
        'FG17P1;design=os.exit();~1.0',
        'FG17P1;'..('design=Astral;'):rep(800)..'~800.0',           -- oversized
    }
    local ran=false
    local real=_G.loadstring
    _G.loadstring=function() ran=true return real and real('') end
    for i,code in ipairs(bad) do
        local v,why=S.profilePreview(code,draft())
        assert(v==nil and type(why)=='string' and why~='','code '..i..' was taken')
    end
    _G.loadstring=real
    assert(not ran,'no code is ever run')
    local _,why=S.profilePreview('FG17P1;'..('x'):rep(S.SHARE_CAP),draft())
    assert(why:find('long',1,true),why)
    _,why=S.profilePreview(good:gsub('design=Astral','bogus=Astral'),draft())
    assert(why:find('bogus',1,true),why)
end)

-- The studio: Design exchange and the Profiles page, in a small stand-in for 17.0's controls.
local function control()
    local t={text='',shown=true}
    return setmetatable(t,{__index=function(_,k)
        if k=='SetText' then return function(self,s) self.text=s end end
        if k=='GetText' then return function(self) return self.text end end
        if k=='Show' then return function(self) self.shown=true end end
        if k=='Hide' then return function(self) self.shown=false end end
        if k=='SetScript' then return function(self,s,fn) self[s]=fn end end
        if k=='highlight' then return function(self,on) self.lit=on end end
        if type(k)=='string' and k:match('^%u') then return function() end end
    end})
end
local buttons={}
F.ui={panel=function() return control() end,rect=function() return control() end,box=function() return control() end,
    label=function() return control() end,
    button=function(_,_,_,_,_,caption,fn) local b=control() b.caption=control() b.label=caption b.click=fn buttons[#buttons+1]=b return b end}
F.art={heading=function() end,panel=function() end}
F.style={forView=function() return {} end}
GameFontHighlight={}
local W={}
F.workspace=W
function W.back(page) W.went=page end
function W.open(hub,view,arg) view.open(hub,arg) end
local function find(label) for _,b in ipairs(buttons) do if b.label==label then return b end end end
for _,file in ipairs({'Exchange.lua','ProfileDesk.lua'}) do
    assert(loadfile('FantasyGlassUI_Remastered_Options/'..file))('FantasyGlassUI_Remastered_Options',F)
end
test('importing goes through preview and Review; nothing is applied before the player applies it',function()
    local code=S.exportProfile()
    commit({design='Obsidian',font=100})
    local saved,rev=F.copy(F.saved),F.revision
    W.hub={draft=S.begin()}
    F.exchange.open(W.hub,code)
    local p=F.exchange.panel
    assert(p.input:GetText()==code,'a pasted code lands in the box')
    assert(p.review.shown,'its changes previewed')
    assert(F.revision==rev and F.saved.design==saved.design,'a preview applies nothing')
    p.review.click(p.review)
    assert(W.went=='Review' and W.hub.draft.values.design=='Astral' and W.hub.draft.values.font==150,'staged in the draft')
    assert(F.revision==rev and F.saved.design=='Obsidian' and F.saved.font==100,'still nothing applied')
    assert(D.commit(W.hub.draft),'the player applies it in Review')
    assert(F.saved.design=='Astral' and F.saved.font==150)
end)
test('the exchange page copies the whole profile; /fgui share opens it with the code ready',function()
    W.hub={draft=S.begin()}
    F.exchange.open(W.hub,'profile')
    assert(F.exchange.panel.input:GetText()==S.exportProfile())
    local b=find('Copy whole profile')
    F.exchange.panel.input:SetText('')
    b.click(b)
    assert(F.exchange.panel.input:GetText()==S.exportProfile())
    F.exchange.open(W.hub,'FG17P1;bogus=1;~1.0')
    assert(not F.exchange.panel.review.shown,'a bad code: nothing to review')
end)
test('the Profiles page links a saved profile to a role, through Review',function()
    W.hub={draft=S.begin()}
    W.went=nil
    F.profileDesk.open(W.hub,'Roles')
    local B=F.profileDesk
    assert(B.mode=='Roles' and #B.links>=3)
    local row
    for _,r in ipairs(B.links) do if r.key=='roleDamage' then row=r end end
    assert(row,'a Damage row')
    B.cycle(row.key,1)
    assert(W.hub.draft.values.roleDamage=='Healing','the first saved profile')
    B.cycle(row.key,1)
    assert(W.hub.draft.values.roleDamage=='Tanking')
    B.cycle(row.key,1)
    assert(W.hub.draft.values.roleDamage=='','and back to none')
    B.toggle()
    assert(W.hub.draft.values.profileByRole==(not F.saved.profileByRole))
    assert(F.saved.roleDamage=='Gone','nothing saved yet')
    local review=F.profileDesk.panel.roleReview
    assert(review.shown,'changes to review')
    review.click()
    assert(W.went=='Review')
end)
test('its words are in all eight languages',function()
    local registered
    local L={api=1,version='x',text={},ui={},providers={register=function(_,_,t) registered=t end}}
    function L.T(k) return k end
    function L.try(_,_,fn,...) return pcall(fn,...) end
    local keep=_G.FantasyGlassUI17
    _G.FantasyGlassUI17=L
    assert(loadfile('FantasyGlassUI_Remastered_Locales/Languages.lua'))('FantasyGlassUI_Remastered_Locales',L)
    _G.FantasyGlassUI17=keep
    local words={'Profile by role','Tank profile','Spec 4 profile','None','Roles','Copy whole profile','Everything else',
        'Share your setup','Role profiles','%s: profile %s is on. /fgui undo goes back.',
        'The profile linked to %s, %s, is not saved any more. Nothing changed.','Unknown setting in this code:',
        'This code is too long.','This code is incomplete. Copy it again.'}
    for _,code in ipairs({'deDE','frFR','esES','itIT','ptBR','ruRU','koKR','zhCN'}) do
        for _,k in ipairs(words) do
            local t=registered[code][k]
            assert(type(t)=='string' and t~='' and t~=k,code..': '..k)
            if k:find('%s',1,true) then assert(select(2,t:gsub('%%s',''))==2,code..': two %s') end
        end
    end
end)
assert(n==15,n)
