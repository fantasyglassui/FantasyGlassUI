-- (17.0 in Fantasy Glass UI: boss and arena frames) 17.0's own boss (boss1-5) and arena (arena1-5) frames: secure unit
-- buttons, made and set up out of combat only, shown by the game's unit watch whenever the unit exists, stacked down the
-- right side, a click targets; inside each, a 17.0 unit card, whose hidden (secret) amounts go to StatusBar fills.
-- This loads 17.0's files in a small stand-in for the game and checks each of those, and that nothing protected is
-- touched in a fight.
unpack=unpack or table.unpack
local n=0
local function test(name,fn) fn(); n=n+1; print('PASS opponents17: '..name) end

-- A secret: any comparison, sum, join or conversion of it is an error, as in the game.
local smt={}
local function boom() error('secret value used in arithmetic or a comparison',2) end
for _,k in ipairs({'__lt','__le','__add','__sub','__mul','__div','__mod','__pow','__unm','__concat','__len','__tostring','__call'}) do smt[k]=boom end
smt.__index=function() error('secret value indexed',2) end
local function secret(v) return setmetatable({v},smt) end
local function isSecret(v) return getmetatable(v)==smt end
local function plain(v,what) if isSecret(v) then error('a secret value reached '..what,3) end return v end

-- The fight: a protected frame (one made from a secure template) refuses these while it lasts, as the game does.
local combat=false
local PROTECTED={Show=true,Hide=true,SetShown=true,SetPoint=true,ClearAllPoints=true,SetAllPoints=true,SetSize=true,SetWidth=true,
    SetHeight=true,SetParent=true,SetAttribute=true,RegisterForClicks=true,SetScale=true,EnableMouse=true,SetFrameLevel=true}
local blocked={}
local methods={}
local function widget(kind,parent,template)
    local t={kind=kind,parent=parent,template=template,shown=true,w=1,h=1,attr={},events={},level=parent and (parent.level or 0)+1 or 0}
    return setmetatable(t,{__index=function(self,k)
        local m=methods[k] or (type(k)=='string' and k:match('^%u') and function() end)
        if not m then return nil end
        if PROTECTED[k] and rawget(self,'template') then
            return function(...)
                if combat then blocked[#blocked+1]=k return end
                return m(...)
            end
        end
        return m
    end})
end
function methods.Show(t) t.shown=true if t.OnShow then t.OnShow(t) end for _,h in ipairs(t.hooks or {}) do h(t) end end
function methods.Hide(t) t.shown=false end
function methods.IsShown(t) return t.shown end
function methods.IsVisible(t) return t.shown end
function methods.SetShown(t,v) t.shown=v and true or false end
function methods.SetSize(t,w,h) t.w,t.h=plain(w,'SetSize'),plain(h,'SetSize') end
function methods.SetWidth(t,w) t.w=plain(w,'SetWidth') end
function methods.SetHeight(t,h) t.h=plain(h,'SetHeight') end
function methods.GetWidth(t) return t.w end
function methods.GetHeight(t) return t.h end
function methods.SetPoint(t,point,rel,relPoint,x,y) plain(x,'SetPoint') plain(y,'SetPoint') t.point,t.rel,t.relPoint,t.x,t.y=point,rel,relPoint,x,y end
function methods.SetAllPoints() end
function methods.ClearAllPoints() end
function methods.SetTexCoord(_,a,b,c,d) plain(a,'SetTexCoord') plain(b,'SetTexCoord') plain(c,'SetTexCoord') plain(d,'SetTexCoord') end
function methods.SetTexture(t,file) t.file=file return true end
function methods.SetColorTexture(t,r,g,b) t.file='colour' t.colour={r,g,b} end
function methods.SetVertexColor(t,r,g,b) t.colour={r,g,b} end
function methods.GetFont() return 'Fonts\\FRIZQT__.TTF',12,'' end
function methods.SetText(t,s) t.text=s end
function methods.GetText(t) return t.text end
function methods.SetFormattedText(t,fmt,...) t.text={fmt,...} end
function methods.SetParent(t,p) t.parent=p end
function methods.GetParent(t) return t.parent end
function methods.GetFrameLevel(t) return t.level end
function methods.SetFrameLevel(t,l) t.level=plain(l,'SetFrameLevel') end
function methods.CreateTexture(t) return widget('Texture',t) end
function methods.CreateFontString(t) return widget('FontString',t) end
function methods.CreateMaskTexture(t) return widget('MaskTexture',t) end
function methods.SetMinMaxValues(t,a,b) if t.kind~='StatusBar' then error('not a bar') end t.min,t.max=a,b end
function methods.SetValue(t,v) if t.kind~='StatusBar' then error('not a bar') end t.value=v end
function methods.SetStatusBarTexture(t,file) t.file=file end
function methods.SetStatusBarColor(t,r,g,b) t.colour={plain(r,'colour'),g,b} end
function methods.SetReverseFill(t,on) t.reverse=on end
function methods.SetScript(t,k,fn) t[k]=fn end
function methods.HookScript(t,k,fn) if k=='OnShow' then t.hooks=t.hooks or {} t.hooks[#t.hooks+1]=fn else t[k]=fn end end
function methods.SetAttribute(t,k,v) t.attr[k]=v end
function methods.GetAttribute(t,k) return t.attr[k] end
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
    return f
end
UIParent=widget('Frame')
function InCombatLockdown() return combat end
local watched={}
function RegisterUnitWatch(f) if combat then blocked[#blocked+1]='RegisterUnitWatch' return end watched[f]=true end
function UnregisterUnitWatch(f) if combat then blocked[#blocked+1]='UnregisterUnitWatch' return end watched[f]=nil end

-- The game's units. Each amount is either plain or secret.
local exists={}
local world={hp=secret(8100),max=secret(10000),pp=secret(40),ppmax=secret(100),shield=secret(0),incoming=secret(0)}
local function amount(key) return function() return world[key] end end
UnitHealth,UnitHealthMax=amount('hp'),amount('max')
UnitPower,UnitPowerMax=amount('pp'),amount('ppmax')
UnitGetTotalAbsorbs,UnitGetIncomingHeals=amount('shield'),amount('incoming')
UnitHealthMissing=amount('missing')
function UnitName(u) return u=='boss1' and 'Ragnaros' or 'Foe' end
function UnitIsConnected() return true end
function UnitIsDeadOrGhost() return false end
function UnitExists(u) return exists[u]==true end
function issecretvalue(v) return isSecret(v) end
CurveConstants={ScaleTo100='scale',ReverseTo100='reverse'}
function UnitHealthPercent(_,_,curve) return curve=='reverse' and secret(19) or secret(81) end
function AbbreviateNumbers(v) return isSecret(v) and secret('short') or tostring(v) end

-- 17.0's own files, and a small stand-in for the rest of it (its runtime keeps the listeners here).
local F={text={},current={},health={missing={},ready={}},ui=nil}
_G.FantasyGlassUI17=F
function F.T(k) return k end
function F.finite(v) return type(v)=='number' and v==v and v>-math.huge and v<math.huge end
function F.clean(s,max) return type(s)=='string' and #s>0 and #s<=(max or 64) end
function F.copy(t) if type(t)~='table' then return t end local c={} for k,v in pairs(t) do c[k]=F.copy(v) end return c end
function F.try(_,_,fn,...) local r={pcall(fn,...)} if not r[1] then print("TRY ERROR",r[2]) end return unpack(r) end
local owners,listeners={},{}
F.runtime={owners=owners}
function F.runtime.register(name,spec) local o={name=name,spec=spec} owners[name]=o return o end
function F.runtime.on(o,ev,fn) listeners[ev]=listeners[ev] or {} listeners[ev][o.name]=fn return true end
function F.runtime.schedule(_,_,_,fn) fn() return true end
function F.runtime.cancel() end
function F.runtime.emit() end
local function fire(ev,...) for _,fn in pairs(listeners[ev] or {}) do fn(ev,...) end end
F.group={format=function() end}
F.art={media='Interface\\AddOns\\FantasyGlassUI\\Media\\',layer=function() return nil end,font=function() end,card=function() end}
F.style={root='Interface\\AddOns\\FantasyGlassUI\\Media\\starcut\\'}
F.warnings={watched=function() return false end}
for _,file in ipairs({'Client/Capabilities.lua','Configuration/Settings.lua','Presentation/Type.lua','Presentation/Controls.lua','Presentation/Layout.lua','Presentation/Starcut.lua',
    'Gameplay/Readouts.lua','Gameplay/Encounter.lua','Gameplay/Vitality.lua','Gameplay/Units.lua','Gameplay/Opponents.lua'}) do
    assert(loadfile('FantasyGlassUI_Remastered/'..file))('FantasyGlassUI_Remastered',F)
end
F.client.transitions=true
local style={size=15,starcut=false,solid=false,family='Fantasy',design='Astral',bg={0,0,0},accent={.3,.8,.9},secondary={.4,.5,.9},
    light={1,1,1},button={.1,.1,.15},rims=true,clean=false,mark='mark',ring='ring',path='p\\'}
F.style.forView=function() return style end
F.current=F.settings.resolve({})
local v=F.current
local O=F.opponents
local owner=owners.Opponents
local function button(unit) return O.buttons[unit] end

test('two 17.0 settings in Layout turn them on, on by default; a saved record without them still reads',function()
    local S=F.settings
    for _,k in ipairs({'bossFrames','arenaFrames'}) do
        local d=S.fields[k]
        assert(d and d.default==true and d.group=='Layout' and d.choices[1]==false and d.choices[2]==true,k)
        assert(d.optional,'a saved row or recovery point from before may lack it: '..k)
    end
    assert(owner and owner.spec.wanted()==true,'wanted while the HUD and either frame set is on')
    v.bossFrames,v.arenaFrames=false,false
    assert(owner.spec.wanted()==false)
    v.bossFrames,v.arenaFrames=true,true
    v.hud=false assert(owner.spec.wanted()==false) v.hud=true
end)
test('in a fight nothing protected is made or touched: the frames are built when it ends',function()
    combat=true
    owner.spec.start(owner)
    assert(next(O.buttons)==nil,'no secure frame made in a fight')
    assert(#blocked==0,'blocked: '..table.concat(blocked,', '))
    combat=false
    local waiter=O.waiter
    assert(waiter and waiter.events.PLAYER_REGEN_ENABLED,'waits for the fight to end')
    waiter.OnEvent(waiter,'PLAYER_REGEN_ENABLED')
    assert(button('boss1') and button('arena5'),'made once the fight is over')
    assert(not waiter.events.PLAYER_REGEN_ENABLED,'and stops waiting')
end)
test('boss1-5 and arena1-5: secure unit buttons, a click targets, shown by the game\'s unit watch',function()
    for _,kind in ipairs({'boss','arena'}) do
        for i=1,5 do
            local b=button(kind..i)
            assert(b.template=='SecureUnitButtonTemplate' and b.kind=='Button',kind..i)
            assert(b.attr.unit==kind..i and b.attr['*type1']=='target',kind..i)
            assert(b.clicks and b.clicks[1]=='AnyUp')
            assert(watched[b],'the unit watch shows it while '..kind..i..' exists')
            assert(b.parent==UIParent and b.rel==UIParent,'anchored to the screen, never to a 17.0 frame')
        end
    end
    assert(button('arena1').attr['*type2']=='focus','right-click an arena enemy: focus, as 16.x')
end)
test('stacked down the right side, one under the other; with both sets on, the arena column stands one in',function()
    for _,kind in ipairs({'boss','arena'}) do
        local last
        for i=1,5 do
            local b=button(kind..i)
            assert(b.point=='TOPRIGHT' and b.relPoint=='RIGHT' and b.x<0,'on the right')
            if last then assert(b.y<last.y and last.y-b.y>=b.h,'under the one before') end
            last=b
        end
    end
    -- (boss and arena casts) the two sets never share a spot
    assert(button('boss3').y==button('arena3').y and button('arena3').x<=button('boss3').x-button('boss3').w,'arena one column in')
    v.bossFrames=false fire('@settings')
    assert(button('arena3').x==O.column('boss',v,button('arena3').w),'boss frames off: the arena ones stand at the edge')
    v.bossFrames=true fire('@settings')
end)
test('each holds a 17.0 unit card, whose secret amounts go to StatusBar fills',function()
    exists.boss1=true
    local b=button('boss1')
    b:Show()                                                   -- (the unit watch shows it: the card is drawn)
    local f=b.card
    assert(f and f.parent==b and f.hp and f.track,'a 17.0 card inside the button')
    assert(f.mouse==false,'clicks go through to the button')
    assert(f.hpFill and f.hpFill.kind=='StatusBar' and f.hpFill.shown and f.hpFill.value==world.hp and f.hpFill.max==world.max)
    assert(f.powerFill.value==world.pp and not f.hp.shown)
    assert(f.name.text=='Ragnaros')
    assert(type(f.amount.text)=='table' and isSecret(f.amount.text[2]),'the percentage, written by the game')
end)
test('in a fight, health and a boss coming in redraw the card, and nothing protected is touched',function()
    combat=true
    world.hp=secret(4000)
    fire('UNIT_HEALTH','boss1')
    assert(button('boss1').card.hpFill.value==world.hp)
    exists.boss2=true
    fire('INSTANCE_ENCOUNTER_ENGAGE_UNIT')
    assert(button('boss2').card.name.text=='Foe' and button('boss2').card.shown)
    fire('UNIT_HEALTH','party1')
    fire('UNIT_HEALTH',secret('boss1'))                       -- (a hidden token: ignored)
    world.hp,world.max=3000,10000                             -- (readable again: the card's own fill)
    fire('UNIT_HEALTH','boss1')
    assert(button('boss1').card.hp.shown and not button('boss1').card.hpFill.shown)
    assert(#blocked==0,'blocked: '..table.concat(blocked,', '))
    combat=false
end)
test('a setting turned off hides its set out of combat; in a fight it waits',function()
    v.bossFrames=false
    combat=true
    fire('@settings')
    assert(watched[button('boss1')] and #blocked==0,'nothing protected in a fight')
    combat=false
    O.waiter.OnEvent(O.waiter,'PLAYER_REGEN_ENABLED')
    assert(not watched[button('boss1')] and not button('boss1').shown,'boss frames down')
    assert(watched[button('arena1')],'arena frames stay')
    v.bossFrames=true
    fire('@settings')
    assert(watched[button('boss1')],'and back')
end)
test('the HUD turned off or safe mode: all of them down, out of combat',function()
    owner.spec.stop(owner)
    for _,kind in ipairs({'boss','arena'}) do
        for i=1,5 do assert(not watched[button(kind..i)] and not button(kind..i).shown) end
    end
    owner.spec.start(owner)
    assert(watched[button('boss1')])
end)
test('linked opponent rows leave out the units that have their own frames',function()
    local E=F.encounter
    v.links='Opponents'
    assert(#E.opponents()==0,'bosses have frames')
    v.bossFrames=false
    assert(#E.opponents()==5 and E.opponents()[1]=='boss1')
    exists.arena1=true
    assert(#E.opponents()==0,'arena enemies have frames')
    v.arenaFrames=false
    assert(E.opponents()[1]=='arena1')
    v.bossFrames,v.arenaFrames,v.links=true,true,'All'
    exists.arena1=nil
end)
-- (boss and arena casts) the game's casts, readable or secret
local casting={}
function UnitCastingInfo(u) local c=casting[u] if c then return c.name,nil,nil,c.start,c.finish,nil,nil,false,77 end end
function UnitChannelInfo() end
local clock=100
function GetTime() return clock end
test('a cast line under each, on by default; the rows make room for it',function()
    local d=F.settings.fields.opponentCasts
    assert(d and d.default==true and d.group=='Layout' and d.optional)
    local _,base,step,_,_,line=O.geometry(v)
    assert(line>0 and step==base+line+8,'the rows leave room for the cast line')
    local p=button('boss1').card.cast
    assert(p and p.parent==button('boss1').card,'17.0 cast line on the card')
    assert(p.mouse==false,'clicks go through to the button')
    v.opponentCasts=false fire('@settings')
    local _,b2,s2,_,_,l2=O.geometry(v)
    assert(l2==0 and s2==b2+8,'off: the rows close up')
    v.opponentCasts=true fire('@settings')
end)
test('a boss casting: the line shows its spell and time; it stops with the cast',function()
    exists.boss1=true
    button('boss1'):Show()
    casting.boss1={name='Lava Burst',start=99000,finish=101000}
    fire('UNIT_SPELLCAST_START','boss1')
    local p=button('boss1').card.cast
    assert(p.shown and p.caption.text=='Lava Burst','the spell name')
    assert(p.note.text and p.note.text:find('1.0 s'),'time left: '..tostring(p.note.text))
    assert(p.OnUpdate,'kept moving while it runs')
    casting.boss1=nil
    fire('UNIT_SPELLCAST_STOP','boss1')
    assert(not p.shown,'gone when it ends')
end)
test('a secret cast goes to a StatusBar, and in a fight nothing protected is touched',function()
    combat=true
    casting.boss1={name=secret('Hidden'),start=secret(99000),finish=secret(101000)}
    fire('UNIT_SPELLCAST_START','boss1')
    local p=button('boss1').card.cast
    assert(p.shown and p.secretBar and p.secretBar.kind=='StatusBar' and p.secretBar.shown,'the game fills the bar')
    assert(p.secretBar.min==casting.boss1.start and p.secretBar.value==clock*1000)
    clock=100.5 p.OnUpdate(p,.1)
    assert(p.secretBar.value==100500,'moved with the clock')
    assert(#blocked==0,'blocked: '..table.concat(blocked,', '))
    combat=false
    casting.boss1=nil fire('UNIT_SPELLCAST_STOP','boss1')
    fire('UNIT_SPELLCAST_START','party1')                      -- (not an opponent: ignored)
end)
test('with the cast line off, a cast shows nothing',function()
    v.opponentCasts=false fire('@settings')
    casting.boss1={name='Lava Burst',start=99000,finish=101000}
    fire('UNIT_SPELLCAST_START','boss1')
    local p=button('boss1').card.cast
    assert(not p or not p.shown)
    casting.boss1=nil v.opponentCasts=true fire('@settings')
end)
assert(n==13)
