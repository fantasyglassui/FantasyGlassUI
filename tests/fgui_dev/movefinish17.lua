-- (17.0 in Fantasy Glass UI: one Move, finished) One Discard and one Undo for everything Move changes: the 17.0 pieces
-- (in the studio's draft) and the 16.x panels (saved by FantasyGlassUI/MoveMode.lua as they are dragged). Discard puts
-- both back; after Review and Apply, /fgui undo puts both back; the 16.x bar's own Ctrl+Z still works. And the piece
-- positions travel: the whole-profile share code, the Layout Library code (FG17L5; older codes still import, the pieces
-- they never held keep their places), the experience library and "Copy from a character".
-- Loads 17.0's and 16.x's own files in a small stand-in for the game.
unpack=unpack or table.unpack
local n=0
local function test(name,fn) fn(); n=n+1; print('PASS movefinish17: '..name) end

-- The game.
local combat=false
local said={}
local methods={}
local made={}
local function widget(kind,parent)
    local t={kind=kind,parent=parent,shown=true,w=1,h=1,alpha=1,attr={},events={},scripts={}}
    return setmetatable(t,{__index=function(_,k)
        local m=methods[k] or (type(k)=='string' and k:match('^%u') and function() end)
        return m
    end})
end
function methods.Show(t) t.shown=true end
function methods.Hide(t) t.shown=false end
function methods.IsShown(t) return t.shown end
function methods.IsVisible(t)
    local f=t
    while f do if not f.shown then return false end f=f.parent end
    return true
end
function methods.SetShown(t,v) t.shown=v and true or false end
function methods.SetSize(t,w,h) t.w,t.h=w,h end
function methods.SetWidth(t,w) t.w=w end
function methods.SetHeight(t,h) t.h=h end
function methods.GetWidth(t) return t.w end
function methods.GetHeight(t) return t.h end
function methods.ClearAllPoints(t) t.point=nil end
function methods.SetPoint(t,point,rel,relPoint,x,y)
    if type(rel)=='number' then rel,relPoint,x,y=nil,nil,rel,relPoint end
    if type(rel)=='string' then rel,relPoint,x,y=nil,rel,relPoint,x end
    t.point,t.rel,t.relPoint,t.x,t.y=point,rel,relPoint or point,x or 0,y or 0
end
function methods.GetPoint(t) if t.point then return t.point,t.rel,t.relPoint,t.x,t.y end end
function methods.GetLeft(t) return t.x or 0 end
function methods.GetTop(t) return 1080+(t.y or 0) end
function methods.SetAlpha(t,a) t.alpha=a end
function methods.GetAlpha(t) return t.alpha end
function methods.SetScale(t,s) t.scale=s end
function methods.GetScale(t) return t.scale or 1 end
function methods.SetColorTexture(t,r,g,b,a) t.colour={r,g,b,a or 1} end
function methods.SetVertexColor(t,r,g,b,a) t.colour={r,g,b,a or 1} end
function methods.GetFont() return 'Fonts\\FRIZQT__.TTF',12,'' end
function methods.SetText(t,s) t.text=s end
function methods.GetText(t) return t.text end
function methods.SetParent(t,p) t.parent=p end
function methods.GetParent(t) return t.parent end
function methods.CreateTexture(t) return widget('Texture',t) end
function methods.CreateFontString(t) return widget('FontString',t) end
function methods.SetScript(t,k,fn) t.scripts[k]=fn end
function methods.GetScript(t,k) return t.scripts[k] end
function methods.HookScript(t,k,fn) t.scripts[k]=fn end
function methods.RegisterEvent(t,e) t.events[e]=true return true end
function methods.UnregisterEvent(t,e) t.events[e]=nil end
function methods.IsEventRegistered(t,e) return t.events[e]==true end
function methods.UnregisterAllEvents(t) t.events={} end
function methods.EnableMouse(t,on) t.mouse=on end
function methods.EnableKeyboard(t,on) t.keyboard=on end
function methods.SetPropagateKeyboardInput(t,on) t.propagate=on end
function CreateFrame(kind,name,parent)
    local f=widget(kind,parent)
    f.name=name
    made[#made+1]=f
    if name then _G[name]=f end
    return f
end
UIParent=widget('Frame')
UIParent.w,UIParent.h=1920,1080
SlashCmdList={}
DEFAULT_CHAT_FRAME={AddMessage=function(_,s) said[#said+1]=s end}
format=format or string.format
function InCombatLockdown() return combat end
function UnitAffectingCombat() return combat end
function IsShiftKeyDown() return false end
function IsControlKeyDown() return true end
function GetTime() return 0 end
function UnitName() return 'Tester' end
function GetRealmName() return 'Realm' end
function GetNormalizedRealmName() return 'Realm' end
function UnitFullName() return 'Tester','Realm' end
function IsInGroup() return false end
function IsInRaid() return false end
function GetBuildInfo() return '12.0.7','1','Jan 1 2027',120007 end
function RegisterUnitWatch() end
function UnregisterUnitWatch() end
-- Every event frame the 16.x side made, told of an event.
local function fire16(event)
    for _,f in ipairs(made) do
        if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f,event) end
    end
end

-- 17.0's own files, in the order its .toc loads them.
for _,file in ipairs({'Bootstrap/Start.lua','Client/Capabilities.lua','Foundation/Runtime.lua','Configuration/Settings.lua',
    'Foundation/Storage.lua','Configuration/Presets.lua','Configuration/Library.lua','Configuration/Collections.lua',
    'Configuration/Profiles.lua','Configuration/Share.lua','Presentation/Type.lua','Presentation/Controls.lua','Presentation/Layout.lua',
    'Presentation/Docking.lua','Gameplay/Opponents.lua','Gameplay/Keystone.lua','Configuration/Layouts.lua'}) do
    assert(loadfile('FantasyGlassUI/Remastered/'..file))('FantasyGlassUI',_G.FantasyGlassUI17 or {})
end
local F=_G.FantasyGlassUI17
local S,D,R,C,L=F.settings,F.store,F.runtime,F.client,F.layout
F.providers={open=function(page,d,arg) F.opened={page=page,draft=d,arg=arg} return 'opened' end}
F.safe=false
C.transitions=true
R.combatReady=function() return true end
assert(D.inspect(),'a new character: writable')
F.current=S.effective()
F.units=F.units or {}
F.units.cards=F.units.cards or {}
F.units.card=F.units.card or function(parent) return CreateFrame('Frame',nil,parent) end
F.units.format=F.units.format or function() end
F.units.draw=F.units.draw or function() end
F.encounter=F.encounter or {additional={},slots={}}
local style={size=15,bg={0,0,0},accent={.3,.8,.9},secondary={.4,.5,.9},light={1,1,1},muted={.6,.6,.6},title={1,1,1},button={.1,.1,.15}}
F.style=F.style or {forView=function() return style end,finish=function() end}
F.finishUI=F.finishUI or {face=function() end,control=function() end}
F.art=F.art or {font=function() end}
-- (17.0 in Fantasy Glass UI: previews show you) the studio's preview helpers (Preview.lua): samples as they are
F.preview=F.preview or {draw=function(c,m) return F.units.draw(c,m) end,self=function(m) return m end,target=function(m) return m end,
    member=function(_,m) return m end,watch=function() end}
local Move=assert(loadfile('FantasyGlassUI_Options/Remastered/Move.lua'),'Move.lua')
Move('FantasyGlassUI_Options',F)
local M=assert(F.moveMode,'F.moveMode')

-- The 16.x core: its real panel movers (FantasyGlassUI/MoveMode.lua), with a few of their panels.
local ns={db={pos={},scale={},panelShow={}},theme={accent={1,1,1}}}
function ns:Print(fmt,...) said[#said+1]=select('#',...)>0 and string.format(fmt,...) or fmt end
function ns:Tr(s) return s end
function ns:Every() end
function ns:After(_,fn) fn() end
function ns.SafePoint(f,i) return f:GetPoint(i) end
assert(loadfile('FantasyGlassUI/MoveMode.lua'))('FantasyGlassUI',ns)
function ns:ToggleMove() ns.moving=not ns.moving end                -- (its grid and bar: not needed here)
function ns:PanelShowTick() end
_G.FantasyGlassUI=ns
local function panel(key,x,y)
    local f=CreateFrame('Frame') f:SetPoint('CENTER',UIParent,'CENTER',x,y)
    ns.movables[#ns.movables+1]={key=key,label=key,frame=f,overlay=CreateFrame('Frame'),home={'CENTER','CENTER',x,y}}
    return f
end
local minimap=panel('minimap',800,400)
local bags=panel('bags',700,-300)
local tracker=panel('tracker',-700,200)
ns.db.pos.minimap={'CENTER','CENTER',800,400}
ns.db.scale.bags=1.2
local function at(key) local p=ns.db.pos[key] return p and p[3],p and p[4] end
local function shown(f) return f.x,f.y end

local host
local function newHost(d)
    host={draft=d or S.begin(),ended={}}
    function host.finish(keep) M.close(keep) host.ended[#host.ended+1]=keep and 'review' or 'discard' end
    function host.pause() M.close(true) end
    return host
end
local function commit(values)
    local d=S.begin()
    for k,v in pairs(values) do assert(S.edit(d,k,v),k) end
    assert(D.commit(d))
end

test('Discard puts back the 16.x panels moved during Move, and the 17.0 pieces',function()
    local h=newHost()
    assert(M.open(h))
    assert(ns.moving,'the 16.x movers opened')
    M.drag('party',20,-10)
    assert(ns:NudgePanel('minimap',-50,0))
    assert(ns:NudgePanel('tracker',0,30))
    assert(ns:SetPanelScale({'bags'},0.8))
    ns.db.panelShow.bags='COMBAT'
    assert(at('minimap')==750 and select(2,at('tracker'))==230)
    h.finish(false)
    assert(h.draft.values.partyDX==0 and h.draft.values.partyDY==0,'the piece is back')
    assert(at('minimap')==800 and select(2,at('minimap'))==400,'the minimap is back')
    assert(ns.db.pos.tracker==nil,'a panel never moved before has no saved place again')
    assert(ns.db.scale.bags==1.2 and ns.db.panelShow.bags==nil,'its size and its show rule too')
    local x,y=shown(minimap)
    assert(x==800 and y==400,'and on screen')
    x,y=shown(tracker)
    assert(x==-700 and y==200,'the never-moved panel goes home')
    assert(bags.scale==1.2)
    assert(not ns.moving,'the movers closed')
    assert(h.draft.panels==nil,'nothing to carry')
end)

test('16.x Ctrl+Z still works in Move, and after a Discard it brings the moves back',function()
    local h=newHost()
    assert(M.open(h))
    assert(ns:NudgePanel('minimap',10,0))
    assert(at('minimap')==810)
    local keys=#ns.undoStack
    assert(ns:Undo(),'Ctrl+Z in Move')
    assert(at('minimap')==800 and #ns.undoStack==keys-1)
    assert(ns:NudgePanel('minimap',25,0))
    h.finish(false)
    assert(at('minimap')==800)
    assert(ns:Undo(),'Ctrl+Z after Discard')
    assert(at('minimap')==825,'the discarded move is one undo away')
    assert(ns:Undo())
    assert(at('minimap')==800)
end)

test('a Discard in a fight waits for the fight to end',function()
    local h=newHost()
    assert(M.open(h))
    assert(ns:NudgePanel('minimap',0,-40))
    combat=true
    M.close(false)
    assert(select(2,at('minimap'))==360,'nothing moves in combat')
    combat=false
    fire16('PLAYER_REGEN_ENABLED')
    assert(select(2,at('minimap'))==400,'back after the fight')
end)

test('Review carries the panel places; /fgui undo after Apply puts back both; a second undo comes back',function()
    commit({design='Obsidian'})
    local h=newHost()
    assert(M.open(h))
    M.drag('bar',-30,0)
    assert(ns:NudgePanel('minimap',-100,0))
    h.finish(true)
    assert(at('minimap')==700,'Review keeps the panels where they are')
    assert(type(h.draft.panels)=='table','the draft carries the places from when Move opened')
    assert(D.commit(h.draft))
    assert(F.saved.barDX==-30 and at('minimap')==700)
    assert(D.row.panels,'the commit keeps them for undo')
    assert(D.recordOK(D.row),'and the record stays valid')
    assert(D.undo())
    assert(F.saved.barDX==0,'the piece is back')
    assert(at('minimap')==800,'the minimap is back')
    assert(shown(minimap)==800)
    assert(D.undo(),'undo again: the Move again')
    assert(F.saved.barDX==-30 and at('minimap')==700)
    assert(D.undo())
    assert(F.saved.barDX==0 and at('minimap')==800)
end)

test('an unrelated commit forgets the Move panels; undo then leaves the panels alone',function()
    local h=newHost()
    assert(M.open(h))
    assert(ns:NudgePanel('minimap',0,50))
    M.drag('party',10,0)
    h.finish(true)
    assert(D.commit(h.draft))
    assert(D.row.panels)
    commit({design='Glacier'})
    assert(D.row.panels==nil,'forgotten')
    assert(D.undo())
    assert(select(2,at('minimap'))==450,'the panels stay where the Move left them')
    ns.db.pos.minimap={'CENTER','CENTER',800,400}
end)

test('a Move that changed only 17.0 pieces carries nothing for the panels',function()
    local h=newHost()
    assert(M.open(h))
    M.drag('cast',0,12)
    h.finish(true)
    assert(h.draft.panels==nil)
end)

test('the Review page Discard puts the panels back too (Hub.lua)',function()
    local hub=assert(io.open('FantasyGlassUI_Options/Remastered/Hub.lua')):read('*a')
    assert(hub:find('F.moveMode.restore(Hub.draft)',1,true),'Discard restores what the draft carries')
end)

local NEW={'partyDX','partyDY','linkDX','linkDY','castDX','castDY','barDX','barDY','raidDX','raidDY','opponentDX','opponentDY','keystoneDX','keystoneDY'}
local function pieces(base)
    local t={}
    for i,k in ipairs(NEW) do t[k]=(base or 0)+i*(i%2==0 and -1 or 1) end
    return t
end

test('the whole-profile share code carries every piece position',function()
    local d=S.begin()
    for k,v in pairs(pieces(10)) do assert(S.edit(d,k,v),k) end
    assert(D.commit(d))
    local code=S.exportProfile()
    local values=assert(S.readProfile(code))
    for k,v in pairs(pieces(10)) do assert(values[k]==v,k) end
end)

test('the Layout Library code carries the piece positions (FG17L6) and round-trips',function()
    local code=L.export(F.saved)
    assert(code:match('^FG17L6;'),code)
    local d=S.begin()
    for _,k in ipairs(NEW) do S.edit(d,k,0) end
    assert(L.load(d,code))
    for k,v in pairs(pieces(10)) do assert(d.values[k]==v,k..' '..tostring(d.values[k])) end
    local defaults={}
    for _,def in ipairs(S.ordered) do defaults[def.id]=def.default end
    local plain=L.export(defaults)
    assert(plain:match('^FG17L6;'),'a new code always says where the pieces are')
    local e=S.begin()
    assert(L.load(e,plain))
    for _,k in ipairs(NEW) do assert(e.values[k]==0,k) end
    -- saved in the library, it reads back
    D.root.layouts={Mine=code}
    local t,names=L.entries()
    assert(t and names[1]=='Mine')
end)

test('an older layout code still imports; the pieces it never held keep their places',function()
    local old={'layout','anchor','edge','offsetX','offsetY','snap','fieldDock','raidDock','raidColumns','frameWidth','frameHeight','pairGap',
        'leadX','leadY','targetX','targetY','barColumns','barSize','barGap','barAlign','barDock','pairMode','reserveTop','reserveBottom','flexDock'}
    local v=S.resolve({offsetX=40,leadX=-20})
    local parts={'FG17L4'}
    for _,k in ipairs(old) do parts[#parts+1]=tostring(v[k]) end
    local d=S.begin()
    S.edit(d,'partyDX',77) S.edit(d,'barDY',-5)
    assert(L.load(d,table.concat(parts,';')),'an FG17L4 code imports')
    assert(d.values.offsetX==40 and d.values.leadX==-20)
    assert(d.values.partyDX==77 and d.values.barDY==-5,'its pieces keep their places')
    local l1={'FG17L1'}
    for i=1,9 do l1[#l1+1]=tostring(v[old[i]]) end
    assert(L.load(d,table.concat(l1,';')),'an FG17L1 code imports')
    assert(d.values.partyDX==77)
    assert(not L.load(d,'FG17L6;1;2'),'a short new code is refused')
end)

test('(battle res and Bloodlust) an FG17L6 code carries that panel\'s place; an FG17L5 code leaves it where it is',function()
    local d0=S.begin() S.edit(d0,'groupCdDX',30) S.edit(d0,'groupCdDY',-12) assert(D.commit(d0))
    local code=L.export(F.saved)
    assert(code:match('^FG17L6;'),code)
    local parts={} for x in (code..';'):gmatch('(.-);') do parts[#parts+1]=x end
    local d=S.begin() S.edit(d,'groupCdDX',0) S.edit(d,'groupCdDY',0)
    assert(L.load(d,code))
    assert(d.values.groupCdDX==30 and d.values.groupCdDY==-12,'round-trips')
    local l5={} for i=1,#parts-2 do l5[i]=parts[i] end
    l5[1]='FG17L5'
    local e=S.begin() S.edit(e,'groupCdDX',5)
    assert(L.load(e,table.concat(l5,';')),'an FG17L5 code imports')
    assert(e.values.groupCdDX==5,'the panel keeps its place')
end)

test('the experience library keeps the piece positions',function()
    assert(F.library.manage('save Pieces')=='Applied experience saved · Pieces')
    local copies=F.library.readAll()
    for k,v in pairs(pieces(10)) do assert(copies.Pieces[k]==v,k) end
    commit({partyDX=0,barDX=0})
    assert(F.library.manage('load Pieces')=='opened')
    assert(F.opened.draft.values.partyDX==pieces(10).partyDX)
end)

test('Copy from a character carries the piece positions',function()
    local A=F.profiles
    local other=S.resolve(pieces(100))
    D.root.characters['Other - Realm']={rev=3,prefs=other}
    local list=assert(A.characters())
    local entry
    for _,e in ipairs(list) do if e.name=='Other - Realm' then entry=e end end
    assert(entry,'the other character is listed')
    local d=S.begin()
    local v=assert(A.preview('Characters',entry,d))
    local rows={}
    for _,r in ipairs(v.rows) do rows[r.key]=r end
    for _,k in ipairs(NEW) do assert(rows[k] and rows[k].group==2,k..' offered under placement') end
    for _,k in ipairs(NEW) do A.select(v,k,true) end
    local staged=assert(A.stage(v,d))
    for k,want in pairs(pieces(100)) do assert(staged.values[k]==want,k) end
    assert(staged.values.roleTank==d.values.roleTank,'links stay per character')
end)

test('a history row saved before the piece positions still reads',function()
    local A=F.profiles
    D.root.revisions=D.root.revisions or {}
    D.root.revisions[F.character]={enabled=true,rows={}}
    local cap=assert(A.capture(S.resolve({design='Glacier'})),'a ledger row')
    local row=cap.rows[1]
    assert(row.values.partyDX~=nil,'new rows hold the piece positions')
    row.rev=F.revision-1
    for _,k in ipairs(NEW) do row.values[k]=nil end
    D.root.revisions[F.character]=cap
    local list=A.history()
    assert(list and #list==1,'an older ledger row still reads')
    D.root.revisions[F.character]=nil
end)

print(('movefinish17: %d passed'):format(n))
