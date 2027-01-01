-- (17.0 in Fantasy Glass UI: profiles by content) Layouts that switch with what you are doing: the player links one of
-- their saved 17.0 profiles (the experience library) to Dungeon, Raid, Arena, Battleground and Open world; when the
-- instance type changes (IsInInstance / GetInstanceInfo, on PLAYER_ENTERING_WORLD and ZONE_CHANGED_NEW_AREA), the
-- linked profile goes on, out of combat only, with one chat line. Off by default (profileByContent). With role profiles
-- also on, profileOrder decides: "Content first" (default: content > spec > role) or "Role first" (spec > role >
-- content). And "Save current as" on the Profiles page's Roles and content tab: the applied settings saved as a library
-- profile, the name checked, an existing one replaced only after Overwrite, and a Delete with a confirm.
unpack=unpack or table.unpack
local n=0
local function test(name,fn) fn(); n=n+1; print('PASS content17: '..name) end

-- The game.
local combat=false
local said={}
local spec,specRole,groupRole=1,{'DAMAGER','HEALER','TANK','DAMAGER'},'NONE'
local where='none'          -- IsInInstance's instance type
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
function IsInInstance() return where~='none',where end
function GetInstanceInfo() return 'Somewhere',where end
C_SpecializationInfo={GetSpecialization=function() return spec end,
    GetSpecializationInfo=function(i) return 100+i,'Spec '..i end}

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
local function go(kind,ev)
    where=kind
    fire(ev or 'ZONE_CHANGED_NEW_AREA')
end

-- Four saved profiles, as the player saves them (/fgui library save <name>).
commit({design='Emerald Grove',layout='Raid'})
assert(F.library.manage('save Raiding')=='Applied experience saved · Raiding')
commit({design='Dragonfire',layout='Dungeon'})
assert(F.library.manage('save Dungeons')=='Applied experience saved · Dungeons')
commit({design='Astral',layout='Centred'})
assert(F.library.manage('save Questing')=='Applied experience saved · Questing')
commit({design='Glacier',layout='Centred'})
assert(F.library.manage('save Tanking')=='Applied experience saved · Tanking')
commit({design='Obsidian',layout='Centred'})

local links={'contentDungeon','contentRaid','contentArena','contentBattleground','contentWorld'}
test('off by default: the setting, the order and five links, all optional, links kept out of share codes',function()
    local d=S.fields.profileByContent
    assert(d and d.default==false and d.group=='Layout' and d.optional and d.choices[1]==false and d.choices[2]==true)
    local o=S.fields.profileOrder
    assert(o and o.default=='Content first' and o.optional and o.choices[1]=='Content first' and o.choices[2]=='Role first' and #o.choices==2)
    for _,k in ipairs(links) do
        local f=S.fields[k]
        assert(f and f.default=='' and f.optional and f.link and f.group=='Profiles',k)
        assert(S.valid(k,'') and S.valid(k,'Raiding') and not S.valid(k,'a|b') and not S.valid(k,('x'):rep(41)) and not S.valid(k,3),k)
    end
    assert(S.display('contentRaid','')=='None')
    assert(owner and owner.spec.wanted()==false,'not running while off')
    commit({contentDungeon='Dungeons'})
    local code=S.exportProfile()
    assert(not code:find('contentDungeon',1,true) and not code:find('profileByContent',1,true) and not code:find('profileOrder',1,true),
        'your links and switches stay yours')
end)
test('off, entering a dungeon does nothing, even with a profile linked',function()
    R.reconcile()
    local rev=F.revision
    go('party')
    assert(F.revision==rev and F.saved.design=='Obsidian' and #said==0)
    assert(RP.check()==false and F.revision==rev)
    go('none')
end)
test('on: where you are when it starts is only recorded; entering a dungeon puts its profile on, one chat line',function()
    commit({profileByContent=true})
    R.reconcile()
    assert(owner.state=='Active')
    local rev=F.revision
    said={}
    go('none','PLAYER_ENTERING_WORLD')
    assert(F.revision==rev and #said==0,'nothing at start')
    go('party')
    assert(F.revision==rev+1,'one commit')
    assert(F.saved.design=='Dragonfire' and F.saved.layout=='Dungeon','the Dungeons profile is on')
    assert(F.saved.profileByContent==true and F.saved.contentDungeon=='Dungeons','switch and links kept')
    assert(#said==1 and said[1]:find('Dungeons',1,true) and said[1]:find('Dungeon',1,true),tostring(said[1]))
    go('party','PLAYER_ENTERING_WORLD')
    fire('ZONE_CHANGED_NEW_AREA')
    assert(F.revision==rev+1 and #said==1,'the same place again: nothing more')
    go('none')
    assert(F.revision==rev+1 and #said==1,'open world with no link: nothing')
    assert(D.undo(),'one /fgui undo goes back')
    assert(F.saved.design=='Obsidian')
end)
test('at login in the same place: nothing; only a real change of content switches',function()
    go('party')
    commit({design='Obsidian'})
    RP.reset()
    said={}
    local rev=F.revision
    go('party','PLAYER_ENTERING_WORLD')
    assert(F.revision==rev and #said==0 and F.saved.design=='Obsidian','a login or /reload inside the dungeon changes nothing')
    go('none')
    assert(F.revision==rev)
end)
test('in combat it waits; when the fight ends the linked profile goes on',function()
    commit({contentRaid='Raiding'})
    said={}
    fight(true)
    local rev=F.revision
    go('raid')
    assert(F.revision==rev and F.saved.design=='Obsidian' and #said==0,'nothing in a fight')
    assert(RP.waiting,'waits')
    fight(false)
    assert(F.revision==rev+1 and F.saved.design=='Emerald Grove' and F.saved.layout=='Raid','the Raiding profile after the fight')
    assert(#said==1 and said[1]:find('Raiding',1,true))
    assert(not RP.waiting)
end)
test('an open world link: leaving the raid puts it on',function()
    commit({contentWorld='Questing'})
    said={}
    go('none')
    assert(F.saved.design=='Astral' and #said==1 and said[1]:find('Questing',1,true),tostring(said[1]))
end)
test('arena, battleground and scenario are read; an unknown type waits',function()
    commit({contentArena='Tanking',contentBattleground='Raiding'})
    go('arena') assert(F.saved.design=='Glacier','arena')
    go('pvp') assert(F.saved.design=='Emerald Grove','battleground')
    go('none') assert(F.saved.design=='Astral')
    go('scenario') assert(F.saved.design=='Dragonfire','a scenario counts as a dungeon')
    local rev=F.revision
    go('bogus') assert(F.revision==rev,'unknown: nothing')
    go('none') assert(F.saved.design=='Astral')
    local keep=IsInInstance
    IsInInstance=nil
    go('party') assert(F.saved.design=='Dragonfire','GetInstanceInfo when IsInInstance is missing')
    IsInInstance=keep
    go('none')
    commit({contentArena='',contentBattleground=''})
end)
test('precedence, Content first (default): content > spec > role',function()
    commit({profileByRole=true,roleTank='Tanking',roleSpec3='Tanking',contentDungeon='Dungeons',contentWorld=''})
    R.reconcile()
    spec=1 fire('PLAYER_SPECIALIZATION_CHANGED','player')
    said={}
    local rev=F.revision
    spec=3 fire('PLAYER_SPECIALIZATION_CHANGED','player')
    assert(F.saved.design=='Glacier','open world has no link now: the spec link')
    go('party')
    assert(F.saved.design=='Dragonfire','in the dungeon the content link wins over the spec link')
    rev=F.revision
    spec=2 fire('PLAYER_SPECIALIZATION_CHANGED','player')
    assert(F.revision==rev and F.saved.design=='Dragonfire','a spec change inside the dungeon keeps the dungeon profile')
    spec=3 fire('PLAYER_SPECIALIZATION_CHANGED','player')
    assert(F.revision==rev)
    go('none')
    assert(F.saved.design=='Glacier','back out: the spec link again')
end)
test('precedence, Role first: spec > role > content',function()
    commit({profileOrder='Role first'})
    said={}
    local rev=F.revision
    fire('ZONE_CHANGED_NEW_AREA')
    assert(F.revision==rev,'changing the order only records')
    go('party')
    assert(F.saved.design=='Glacier','the spec link wins in the dungeon')
    spec=2 fire('PLAYER_SPECIALIZATION_CHANGED','player')
    assert(F.saved.design=='Dragonfire','a spec with no link: the content link')
    go('none')
    commit({profileOrder='Content first',profileByRole=false,roleTank='',roleSpec3=''})
    spec=1
    fire('ZONE_CHANGED_NEW_AREA')
end)
test('a missing link is ignored safely: nothing changes, nothing breaks',function()
    commit({contentRaid='Gone',design='Obsidian'})
    said={}
    local rev=F.revision
    go('raid')
    assert(F.revision==rev and F.saved.design=='Obsidian','nothing applied')
    assert(#said<=1 and (not said[1] or said[1]:find('Gone',1,true)))
    go('none')
    local keep=D.root.experiences
    D.root.experiences={Raiding='not a profile'}
    commit({contentRaid='Raiding'})
    go('raid')
    assert(F.saved.design=='Obsidian')
    D.root.experiences=keep
    go('none')
    assert(#F.health.issues==0,'no errors: '..tostring(F.health.issues[1]))
    commit({profileByContent=false})
    R.reconcile()
end)

-- The studio: the Roles and content tab, in a small stand-in for 17.0's controls.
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
assert(loadfile('FantasyGlassUI_Remastered_Options/ProfileDesk.lua'))('FantasyGlassUI_Remastered_Options',F)
local B=F.profileDesk
test('the tab is Roles and content; /fgui roles still opens it; its content rows link through Review',function()
    W.hub={draft=S.begin()}
    B.open(W.hub,'Roles')
    assert(find('Roles and content'),'the tab is renamed')
    local launch=io.open('FantasyGlassUI_Remastered/Bootstrap/Launch.lua'):read('*a')
    assert(launch:find('if cmd=="roles" then return P.open("ProfileDesk",nil,"Roles") end',1,true))
    local keys={}
    for _,r in ipairs(B.links) do keys[r.key]=true end
    for _,k in ipairs(links) do assert(keys[k],k) end
    assert(keys.roleTank and keys.roleSpec1)
    B.cycle('contentArena',1)
    assert(W.hub.draft.values.contentArena=='Dungeons','the first saved profile')
    B.toggleContent()
    assert(W.hub.draft.values.profileByContent==true)
    B.order()
    assert(W.hub.draft.values.profileOrder=='Role first')
    assert(F.saved.contentArena=='' and F.saved.profileByContent==false,'nothing saved yet')
    assert(B.panel.roleReview.shown)
end)
test('Save current as: a library profile, linkable at once',function()
    W.hub={draft=S.begin()}
    B.open(W.hub,'Roles')
    commit({design='Aurora'})
    local p=B.panel
    p.saveName:SetText('  Arena night  ')
    p.saveButton.click(p.saveButton)
    local copies,names=F.library.readAll()
    assert(copies['Arena night'] and copies['Arena night'].design=='Aurora','saved, trimmed: '..table.concat(names,','))
    assert(p.saveStatus:GetText():find('Arena night',1,true),p.saveStatus:GetText())
    local seen
    for _=1,#names+1 do
        B.cycle('contentArena',1)
        if W.hub.draft.values.contentArena=='Arena night' then seen=true break end
    end
    assert(seen,'the new profile can be linked at once')
    assert(p.roleRows[1].value, 'rows drawn')
end)
test('a duplicate name needs Overwrite',function()
    local p=B.panel
    commit({design='Eclipse'})
    p.saveName:SetText('Arena night')
    p.saveButton.click(p.saveButton)
    assert(F.library.readAll()['Arena night'].design=='Aurora','not replaced on the first click')
    assert(p.saveButton.caption:GetText()=='Overwrite',p.saveButton.caption:GetText())
    p.saveName.OnTextChanged(p.saveName,true)
    assert(p.saveButton.caption:GetText()=='Save','typing again asks again')
    p.saveButton.click(p.saveButton)
    p.saveButton.click(p.saveButton)
    assert(F.library.readAll()['Arena night'].design=='Eclipse','replaced after Overwrite')
    assert(p.saveButton.caption:GetText()=='Save')
end)
test('bad names are refused',function()
    local p=B.panel
    local _,before=F.library.readAll()
    for _,bad in ipairs({'','   ',('x'):rep(41),'a|b','tab\there'}) do
        p.saveName:SetText(bad)
        p.saveButton.click(p.saveButton)
        local _,after=F.library.readAll()
        assert(#after==#before,'refused: '..bad)
        assert(p.saveStatus:GetText()~='')
    end
    combat=true
    p.saveName:SetText('In a fight')
    p.saveButton.click(p.saveButton)
    assert(not F.library.readAll()['In a fight'],'not in combat')
    combat=false
end)
test('Delete a saved profile, with a confirm',function()
    local p=B.panel
    p.saveName:SetText('Arena night')
    p.deleteButton.click(p.deleteButton)
    assert(F.library.readAll()['Arena night'],'not on the first click')
    assert(p.deleteButton.caption:GetText()=='Confirm delete')
    p.deleteButton.click(p.deleteButton)
    assert(not F.library.readAll()['Arena night'],'deleted')
    p.saveName:SetText('Never saved')
    p.deleteButton.click(p.deleteButton)
    p.deleteButton.click(p.deleteButton)
    assert(p.saveStatus:GetText()~='')
end)
test('the Rules page and search list it',function()
    local menu=io.open('FantasyGlassUI_Remastered_Options/Menu.lua'):read('*a')
    assert(menu:find('profileByRole profileByContent profileOrder"',1,true))
    local search=io.open('FantasyGlassUI_Remastered_Options/Search.lua'):read('*a')
    assert(search:find('{"Content profiles","roles",',1,true))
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
    local words={'Profile by content','Profile order','Content first','Role first','Dungeon profile','Raid profile',
        'Arena profile','Battleground profile','Open world profile','Dungeon','Raid','Arena','Battleground','Open world',
        'Roles and content','Content profiles','Save current as','Overwrite','Confirm delete','Save','Delete',
        'Saved as %s.','Deleted %s.','%s is already saved. Click Overwrite to replace it.','Delete %s? Click again to confirm.',
        'Use a short name (up to 40 letters) with no special characters.','No saved profile is called %s.'}
    for _,code in ipairs({'deDE','frFR','esES','itIT','ptBR','ruRU','koKR','zhCN'}) do
        for _,k in ipairs(words) do
            local t=registered[code][k]
            assert(type(t)=='string' and t~='' and (t~=k or k=='Dungeon' or k=='Arena' or k=='Raid'),code..': '..k)
            if k:find('%s',1,true) then assert(select(2,t:gsub('%%s',''))==1,code..': one %s') end
        end
    end
end)
assert(n==17,n)
