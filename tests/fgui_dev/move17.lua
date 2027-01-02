-- (17.0 in Fantasy Glass UI: one Move for everything) /fgui move and the studio's Move shortcut open one clear Move
-- mode: no backdrop, a light handle with a name chip on each 17.0 piece (the whole HUD, your frame, the target, party,
-- linked rows, cast bars, the action bar, the raid roster, the boss and arena column, the retail Mythic+ timer), faint
-- samples only for pieces not on screen, and the 16.x panel movers opened with it. Each piece moves on its own, as its
-- own 17.0 settings in the studio's draft (Review and Apply keep it, /fgui undo goes back). This loads 17.0's files in a
-- small stand-in for the game and checks each of those, and that every way out clears every Move frame.
unpack=unpack or table.unpack
local n=0
local function test(name,fn) fn(); n=n+1; print('PASS move17: '..name) end

local combat=false
local shift=false
local methods={}
local made,textures={},{}
local function widget(kind,parent,template)
    local t={kind=kind,parent=parent,template=template,shown=true,w=1,h=1,alpha=1,attr={},events={},scripts={}}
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
function methods.SetPoint(t,point,rel,relPoint,x,y)
    if type(rel)=='number' then rel,relPoint,x,y=nil,nil,rel,relPoint end
    t.point,t.rel,t.relPoint,t.x,t.y=point,rel,relPoint,x,y
end
function methods.GetLeft(t) return t.x or 0 end
function methods.GetTop(t) return 1080+(t.y or 0) end
function methods.SetAlpha(t,a) t.alpha=a end
function methods.GetAlpha(t) return t.alpha end
function methods.SetColorTexture(t,r,g,b,a) t.colour={r,g,b,a or 1} end
function methods.SetVertexColor(t,r,g,b,a) t.colour={r,g,b,a or 1} end
function methods.GetFont() return 'Fonts\\FRIZQT__.TTF',12,'' end
function methods.SetText(t,s) t.text=s end
function methods.GetText(t) return t.text end
function methods.SetParent(t,p) t.parent=p end
function methods.GetParent(t) return t.parent end
function methods.CreateTexture(t) local x=widget('Texture',t) textures[#textures+1]=x return x end
function methods.CreateFontString(t) return widget('FontString',t) end
function methods.SetScript(t,k,fn) t.scripts[k]=fn end
function methods.GetScript(t,k) return t.scripts[k] end
function methods.HookScript(t,k,fn) t.scripts[k]=fn end
function methods.RegisterEvent(t,e) t.events[e]=true end
function methods.UnregisterEvent(t,e) t.events[e]=nil end
function methods.UnregisterAllEvents(t) t.events={} end
function methods.EnableMouse(t,on) t.mouse=on end
function methods.EnableKeyboard(t,on) t.keyboard=on end
function methods.IsKeyboardEnabled(t) return t.keyboard==true end
function methods.SetPropagateKeyboardInput(t,on) if combat then error('SetPropagateKeyboardInput in combat') end t.propagate=on end
function methods.SetFrameStrata(t,s) t.strata=s end
function methods.SetScale(t,s) t.scale=s end
function methods.SetAttribute(t,k,v) if combat and t.template then error('secure in combat') end t.attr[k]=v end
local secureTouched=0
function CreateFrame(kind,name,parent,template)
    if template and template:find('Secure') then
        if combat then error('secure frame made in combat') end
        secureTouched=secureTouched+1
    end
    local f=widget(kind,parent,template)
    f.name=name
    made[#made+1]=f
    if name then _G[name]=f end
    return f
end
UIParent=widget('Frame')
UIParent.w,UIParent.h=1920,1080
function InCombatLockdown() return combat end
function IsShiftKeyDown() return shift end
function UnitAffectingCombat() return combat end
function GetTime() return 0 end
function IsInGroup() return false end
function IsInRaid() return false end
function RegisterUnitWatch() if combat then error('unit watch in combat') end end
function UnregisterUnitWatch() end

-- 17.0's own files, and a small stand-in for the rest of it.
local F={text={},current={},health={missing={},ready={}},saved={}}
_G.FantasyGlassUI17=F
F.api=1
F.version='17.0.0'
local said={}
function F.T(k) return k end
function F.say(s) said[#said+1]=s end
function F.finite(v) return type(v)=='number' and v==v and v>-math.huge and v<math.huge end
function F.clean(s,max) return type(s)=='string' and #s>0 and #s<=(max or 64) end
function F.copy(t) if type(t)~='table' then return t end local c={} for k,v in pairs(t) do c[k]=F.copy(v) end return c end
function F.try(_,_,fn,...) local r={pcall(fn,...)} if not r[1] then print('TRY ERROR',r[2]) end return unpack(r) end
local owners={}
F.runtime={owners=owners,combatReady=function() return true end}
function F.runtime.register(name,spec) local o={name=name,spec=spec} owners[name]=o return o end
function F.runtime.on() return true end
function F.runtime.schedule(_,_,_,fn) fn() return true end
function F.runtime.cancel() end
function F.runtime.emit() end
F.finishUI={face=function() end,control=function() end}
local style={size=15,bg={0,0,0},accent={.3,.8,.9},secondary={.4,.5,.9},light={1,1,1},muted={.6,.6,.6},title={1,1,1},button={.1,.1,.15}}
F.style={forView=function() return style end,finish=function() end}
F.art={font=function() end}
local cards={}
F.units={cards={},card=function(parent) local c=CreateFrame('Frame',nil,parent) cards[#cards+1]=c return c end,
    format=function() end,draw=function(c,d) c.drawn=d end}
F.encounter={additional={},slots={}}
for _,file in ipairs({'Client/Capabilities.lua','Configuration/Settings.lua','Configuration/Presets.lua','Presentation/Type.lua','Presentation/Controls.lua','Presentation/Layout.lua',
    'Presentation/Docking.lua','Gameplay/Opponents.lua','Gameplay/Keystone.lua'}) do
    assert(loadfile('FantasyGlassUI_Remastered/'..file))('FantasyGlassUI_Remastered',F)
end
local S,L,O,K=F.settings,F.layout,F.opponents,F.keystone
F.client.transitions=true
F.saved=S.resolve({buttons=true})
F.current=S.resolve({})
-- (17.0 in Fantasy Glass UI: previews show you) the studio's preview helpers (Preview.lua): samples as they are
F.preview=F.preview or {draw=function(c,m) return F.units.draw(c,m) end,self=function(m) return m end,target=function(m) return m end,
    member=function(_,m) return m end,watch=function() end}
local Move=assert(loadfile('FantasyGlassUI_Remastered_Options/Move.lua'),'Move.lua: the one Move mode')
Move('FantasyGlassUI_Remastered_Options',F)
local M=assert(F.moveMode,'F.moveMode')

-- The 16.x core's side: its panel movers (FantasyGlassUI/MoveMode.lua ns:MovePanels17 / ns:ShowMovePanels17).
local core={moving=false,calls={}}
function core:MovePanels17(on) self.calls[#self.calls+1]=on and 'open' or 'close' self.moving=on==true self.showing=on==true return true end
function core:ShowMovePanels17(show) self.showing=show==true end
_G.FantasyGlassUI=core

local NEW={'partyDX','partyDY','linkDX','linkDY','castDX','castDY','barDX','barDY','raidDX','raidDY','opponentDX','opponentDY','keystoneDX','keystoneDY'}

-- A small studio host, as Hub.lua is: the draft, and what Review, Discard and a pause do.
local host
local function newHost()
    local d=S.begin()
    host={draft=d,ended={}}
    function host.finish(keep) M.close(keep) host.ended[#host.ended+1]=keep and 'review' or 'discard' end
    function host.pause() M.close(true) host.ended[#host.ended+1]='pause' F.say(M.WAIT) end
    return host
end
local function moveFrames()
    local list={}
    for _,f in ipairs(M.frames()) do list[#list+1]=f end
    return list
end
local function anyShown()
    for _,f in ipairs(moveFrames()) do if f:IsShown() then return f end end
end

test('the new placement settings: numbers, default 0, optional, -2000..2000, in Layout > Placement',function()
    for _,k in ipairs(NEW) do
        local d=assert(S.fields[k],k)
        assert(d.default==0 and d.optional==true and d.group=='Layout',k)
        assert(S.valid(k,2000) and S.valid(k,-2000) and S.valid(k,0) and S.valid(k,37),k)
        assert(not S.valid(k,2001) and not S.valid(k,1.5) and not S.valid(k,'x'),k)
    end
    assert(S.fields.keystoneDX.retail and S.fields.keystoneDY.retail)
    local menu=assert(io.open('FantasyGlassUI_Remastered_Options/Menu.lua')):read('*a')
    for _,k in ipairs(NEW) do assert(menu:find('join%("Layout","Placement","[^"]*'..k),k..' in Placement') end
end)

test('piece offsets flow into L.plan; the root and the fit do not change',function()
    local v=S.resolve({})
    local a=assert(L.plan(v,1920,1080,4))
    local w=S.resolve({partyDX=30,partyDY=-20,linkDX=-15,linkDY=12,castDX=7,castDY=9,barDX=-40,barDY=-25})
    local b=assert(L.plan(w,1920,1080,4))
    assert(a.x==b.x and a.y==b.y and a.w==b.w and a.h==b.h,'the block stays')
    assert(b.partyX==a.partyX+30 and b.partyY==a.partyY-20)
    assert(b.linkX==a.linkX-15 and b.linkY==a.linkY+12)
    assert(b.playerCastX==a.px+7 and b.targetCastX==a.tx+7 and b.castY==a.castY+9 and b.playerY==a.playerY+9)
    assert(b.bar.x==a.bar.x-40 and b.actionY==a.actionY-25)
    assert(b.px==a.px and b.tx==a.tx,'your frame and the target stay')
    assert(a.playerCastX==a.px and a.targetCastX==a.tx)
end)

test('a piece offset never makes the plan fail; pieces are clamped to the screen',function()
    local w=S.resolve({partyDX=2000,partyDY=2000,linkDX=-2000,linkDY=-2000,castDX=2000,castDY=-2000,barDX=-2000,barDY=2000})
    local b=assert(L.plan(w,1920,1080,4))
    assert(not b.adjustment)
    local function inside(x,y,wd,ht) return x>=0 and y>=0 and x+wd<=1920 and y+ht<=1080 end
    assert(inside(b.x+b.partyX,b.y+b.partyY,b.span,4*(b.row+8)-8),'party inside')
    assert(inside(b.x+b.linkX,b.y+b.linkY,b.span,b.linkRows*(b.linkRow+8)-8),'links inside')
    assert(inside(b.x+b.playerCastX,b.y+b.playerY,b.span,36),'cast inside')
    assert(inside(b.x+b.bar.x,b.y+b.actionY+8,b.bar.w,b.bar.h),'bar inside')
end)

test('the raid roster, boss and arena column and Mythic+ timer take their offsets, clamped',function()
    local v=S.resolve({})
    local lead=L.plan(v,1920,1080,0)
    local a=assert(L.roster(v,1920,1080,20,lead))
    local b=assert(L.roster(S.resolve({raidDX=25,raidDY=-10}),1920,1080,20,lead))
    assert(b.x==a.x+25 and b.y==a.y-10 and b.w==a.w)
    local c=assert(L.roster(S.resolve({raidDX=-2000,raidDY=-2000}),1920,1080,20,lead))
    assert(c.x==0 and c.y==0,'clamped to the screen')
    local _,_,_,x0,y0=O.geometry(v,1920,1080)
    local _,_,_,x1,y1=O.geometry(S.resolve({opponentDX=-40,opponentDY=30}),1920,1080)
    assert(x1==x0-40 and y1==y0-30,'left 40, down 30')
    local wd=O.geometry(v,1920,1080)
    local _,_,_,x2=O.geometry(S.resolve({opponentDX=2000}),1920,1080)
    assert(x2==0,'the right edge stays on screen')
    local _,_,_,x3=O.geometry(S.resolve({opponentDX=-2000}),1920,1080)
    assert(1920+x3-wd>=0,'the left edge stays on screen')
    local kx,ky=K.spot(v,1920,1080)
    assert(kx==-86 and ky==-236)
    local kx2,ky2=K.spot(S.resolve({keystoneDX=-100,keystoneDY=50}),1920,1080)
    assert(kx2==-186 and ky2==-286)
    local kx3,ky3=K.spot(S.resolve({keystoneDX=2000,keystoneDY=2000}),1920,1080)
    assert(kx3==0 and ky3==-(1080-150))
end)

test('Move opens clear: no opaque backdrop, a handle with a name chip on each piece',function()
    F.current=S.resolve({})
    local h=newHost()
    assert(M.open(h))
    assert(M.active)
    for _,t in ipairs(textures) do
        local c=t.colour
        local up,inBar=t.parent,false
        while up do if up==M.bar then inBar=true end up=up.parent end
        if c and not inBar and t.w*t.h>60000 and t.parent and t.parent:IsVisible() then
            assert(c[4]<=.3,'no opaque box: a '..t.w..'x'..t.h..' texture at alpha '..tostring(c[4]))
        end
    end
    local names={}
    for _,hd in pairs(M.handles) do
        if hd:IsShown() then
            names[hd.piece.label]=true
            assert(hd.fill.colour[4]>=.08 and hd.fill.colour[4]<=.16,'a light fill')
            assert(#hd.edges==4 and hd.chip:IsShown() and hd.chip.text.text==hd.piece.label)
        end
    end
    for _,label in ipairs({'Whole HUD','Your frame','Target','Party','Focus and linked rows','Cast bars','Action bar','Raid roster','Boss and arena'}) do
        assert(names[label],label..' has a handle')
    end
    assert(not names['Mythic+ timer'],'retail only, and the timer is off')
    assert(core.calls[#core.calls]=='open' and core.showing,'the 16.x panel movers open with it')
    M.close(true)
end)

test('samples only for pieces not on screen, faint',function()
    local h=newHost()
    F.units.cards.party1=CreateFrame('Frame') F.units.cards.party1.shown=false
    F.units.cards.target=CreateFrame('Frame') F.units.cards.target.shown=true
    assert(M.open(h))
    local party,target=M.handles.party,M.handles.target
    assert(party.sample:IsShown() and party.sample.alpha>=.4 and party.sample.alpha<=.6,'party sample when solo')
    assert(not target.sample:IsShown(),'the target is on screen: no sample')
    assert(M.handles.opponents.sample:IsShown(),'boss frames: sample')
    assert(not M.handles.hud.sample:IsShown(),'the whole HUD has no sample')
    M.close(true)
end)

test('each piece drag writes its own settings in the draft; nothing is applied',function()
    local h=newHost()
    local before=F.copy(F.saved)
    assert(M.open(h))
    local pairs_={hud={'offsetX','offsetY'},lead={'leadX','leadY'},target={'targetX','targetY'},party={'partyDX','partyDY'},
        links={'linkDX','linkDY'},cast={'castDX','castDY'},bar={'barDX','barDY'},raid={'raidDX','raidDY'},opponents={'opponentDX','opponentDY'}}
    for key,ks in pairs(pairs_) do
        local was={}
        for k,v in pairs(h.draft.values) do was[k]=v end
        M.drag(key,-12,6)
        for k,v in pairs(h.draft.values) do
            if k==ks[1] then assert(v==was[k]-12,key..' x '..tostring(v))
            elseif k==ks[2] then assert(v==was[k]+6,key..' y')
            else assert(v==was[k],key..' moved '..k) end
        end
    end
    for k,v in pairs(before) do assert(F.saved[k]==v,'applied '..k) end
    M.close(true)
end)

test('nudges: 1 px, Shift 10 px, arrow keys move the selected piece; snap rounds',function()
    local h=newHost()
    assert(M.open(h))
    M.select('party')
    assert(M.bar.readout.text:find('Party',1,true) and M.bar.readout.text:find('0 , 0',1,true))
    M.nudge(1,0)
    assert(h.draft.values.partyDX==1)
    shift=true M.nudge(0,1) shift=false
    assert(h.draft.values.partyDY==10)
    local keys=M.keyFrame
    assert(keys:IsShown() and keys.keyboard,'keys only while open')
    keys.scripts.OnKeyDown(keys,'LEFT')
    assert(h.draft.values.partyDX==0)
    keys.scripts.OnKeyDown(keys,'UP')
    assert(h.draft.values.partyDY==9)
    assert(keys.propagate==false)
    keys.scripts.OnKeyDown(keys,'W')
    assert(keys.propagate==true,'other keys go on to the game')
    S.edit(h.draft,'snap',8)
    M.drag('party',13,0)
    assert(h.draft.values.partyDX==16,'snapped to 8: '..h.draft.values.partyDX)
    M.close(true)
    assert(not keys:IsShown() and not keys.keyboard,'no keyboard after close')
end)

test('Your frame and Target follow Move frames: Locked holds them, Linked moves both',function()
    local h=newHost()
    assert(M.open(h))
    S.edit(h.draft,'pairMode','Locked')
    M.drag('lead',10,10)
    assert(h.draft.values.leadX==0)
    S.edit(h.draft,'pairMode','Linked')
    M.drag('lead',10,0)
    assert(h.draft.values.leadX==10 and h.draft.values.targetX==10)
    M.close(true)
end)

test('Reset piece and Reset all touch only the placement settings',function()
    local h=newHost()
    assert(M.open(h))
    S.edit(h.draft,'design','Glacier')
    M.drag('party',30,30) M.drag('bar',-20,0) M.drag('hud',50,0)
    M.select('party') M.resetPiece()
    assert(h.draft.values.partyDX==0 and h.draft.values.partyDY==0 and h.draft.values.barDX==-20)
    M.resetAll()
    assert(h.draft.values.barDX==0 and h.draft.values.offsetX==S.fields.offsetX.default and h.draft.values.offsetY==S.fields.offsetY.default)
    assert(h.draft.values.design=='Glacier','other settings stay')
    M.close(true)
end)

test('filters: Frames, Panels, All',function()
    local h=newHost()
    assert(M.open(h))
    assert(M.view=='All')
    M.filter('Frames')
    assert(M.handles.party:IsShown() and not core.showing)
    M.filter('Panels')
    assert(not M.handles.party:IsShown() and not M.handles.hud:IsShown() and core.showing)
    M.filter('All')
    assert(M.handles.party:IsShown() and core.showing)
    M.close(true)
    assert(core.calls[#core.calls]=='close' and not core.moving,'the 16.x movers close with it')
end)

test('the grid overlay follows Snap and clears',function()
    local h=newHost()
    assert(M.open(h))
    M.toggleGrid()
    assert(M.grid:IsShown())
    M.close(true)
    assert(not M.grid:IsShown())
end)

test('every way out clears every Move frame',function()
    local exits={
        review=function() M.bar.review.scripts.OnClick(M.bar.review,'LeftButton') end,
        discard=function() M.bar.discard.scripts.OnClick(M.bar.discard,'LeftButton') end,
        escape=function() M.keyFrame.scripts.OnKeyDown(M.keyFrame,'ESCAPE') end,
        studio=function() M.close(true) end,
        again=function() M.toggle() end,
        combat=function() combat=true M.keyFrame.scripts.OnEvent(M.keyFrame,'PLAYER_REGEN_DISABLED') end,
        editmode=function() host.finish(true) end,
    }
    for _,name in ipairs({'review','discard','escape','studio','again','combat','editmode'}) do
        local h=newHost()
        assert(M.open(h),name)
        M.toggleGrid()
        M.drag('party',5,5)
        exits[name]()
        combat=false
        local left=anyShown()
        assert(not left,name..': a Move frame stays shown ('..tostring(left and (left.name or left.kind))..')')
        assert(not M.active and not M.keyFrame.keyboard,name)
        assert(core.calls[#core.calls]=='close',name..': panels closed')
        if name=='discard' then assert(h.draft.values.partyDX==0,'discard puts it back')
        else assert(h.draft.values.partyDX==5,name..': the draft is kept') end
        if name=='combat' then assert(said[#said]==M.WAIT and h.ended[#h.ended]=='pause') end
        if name=='review' or name=='escape' or name=='again' then assert(h.ended[#h.ended]=='review',name) end
    end
end)

test('nothing opens in combat; nothing secure moves in combat',function()
    combat=true
    local h=newHost()
    assert(not M.open(h))
    assert(not M.active and not anyShown())
    F.current=S.resolve({opponentDX=-50})
    O.active=true
    local made0=secureTouched
    assert(O.sync()==false and O.dirty,'queued for the end of the fight')
    assert(secureTouched==made0)
    combat=false
    O.active=false
    F.current=S.resolve({})
end)

test('Hub and the core wire the one Move',function()
    local hub=assert(io.open('FantasyGlassUI_Remastered_Options/Hub.lua')):read('*a')
    assert(not hub:find('ghost.bg',1,true) and not hub:find('"Mira","Warden"',1,true),'the old opaque ghost is gone')
    assert(hub:find('F.moveMode',1,true) and hub:find('function Hub.placing',1,true) and hub:find('function Hub.endMove',1,true))
    local toc=assert(io.open('FantasyGlassUI_Remastered_Options/FantasyGlassUI_Remastered_Options.toc')):read('*a')
    assert(toc:find('Move.lua\r?\n.-Hub.lua'),'Move.lua before Hub.lua')
    local mm=assert(io.open('FantasyGlassUI/MoveMode.lua')):read('*a')
    assert(mm:find('function ns:MovePanels17',1,true) and mm:find('function ns:ShowMovePanels17',1,true))
    local enc=assert(io.open('FantasyGlassUI_Remastered/Gameplay/Encounter.lua')):read('*a')
    assert(enc:find('plan.playerCastX',1,true) and enc:find('plan.targetCastX',1,true))
end)

assert(n==15,n)
