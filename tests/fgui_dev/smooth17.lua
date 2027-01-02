-- (17.0 in Fantasy Glass UI: smooth bars) Health and power ease to a new value with the game's own StatusBar
-- interpolation (StatusBar:SetValue(value, Enum.StatusBarInterpolation.ExponentialEaseOut)), never a glide worked out
-- in Lua: the amounts may be secret. Behind the health fill a second StatusBar (the damage trail) takes the same value
-- a moment later (one C_Timer per pending update), so a big hit leaves a chunk that drains away. Settings: barMotion
-- (Smooth / Instant, Smooth) and damageTrail (on); Motion "Still" (the reduce-motion choice) forces Instant and no trail.
-- A client without the interpolation draws the bars exactly as before.
unpack=unpack or table.unpack
local n=0
local function test(name,fn) fn(); n=n+1; print('PASS smooth17: '..name) end

-- A secret: any comparison, sum, join or conversion of it is an error, as in the game.
local smt={}
local function boom() error('secret value used in arithmetic or a comparison',2) end
for _,k in ipairs({'__lt','__le','__add','__sub','__mul','__div','__mod','__pow','__unm','__concat','__len','__tostring','__call'}) do smt[k]=boom end
smt.__index=function() error('secret value indexed',2) end
local function secret(v) return setmetatable({v},smt) end
local function isSecret(v) return getmetatable(v)==smt end
local function plain(v,what) if isSecret(v) then error('a secret value reached '..what,3) end return v end

local methods={}
local function widget(kind,parent)
    return setmetatable({kind=kind,parent=parent,shown=true,w=1,h=1,level=parent and (parent.level or 0)+1 or 0},{__index=function(_,k)
        if methods[k] then return methods[k] end
        if type(k)=='string' and k:match('^%u') then return function() end end
    end})
end
function methods.Show(t) t.shown=true end
function methods.Hide(t) t.shown=false end
function methods.IsShown(t) return t.shown end
function methods.IsVisible(t) return t.shown end
function methods.SetShown(t,v) t.shown=v and true or false end
function methods.SetSize(t,w,h) t.w,t.h=plain(w,'SetSize'),plain(h,'SetSize') end
function methods.SetWidth(t,w) t.w=plain(w,'SetWidth') end
function methods.SetHeight(t,h) t.h=plain(h,'SetHeight') end
function methods.GetWidth(t) return t.w end
function methods.GetHeight(t) return t.h end
function methods.SetPoint(t,_,_,_,x,y) plain(x,'SetPoint') plain(y,'SetPoint') t.x,t.y=x,y end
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
-- The bar notes each value and how it was asked to move: nil is a plain SetValue (the game snaps).
function methods.SetValue(t,v,how)
    if t.kind~='StatusBar' then error('not a bar') end
    t.value,t.how=v,how
    t.calls=(t.calls or 0)+1
end
function methods.SetStatusBarTexture(t,file) t.file=file end
function methods.SetStatusBarColor(t,r,g,b,a) t.colour={plain(r,'colour'),g,b,a} end
function methods.SetReverseFill(t,on) t.reverse=on end
function methods.SetScript(t,k,fn) if k=='OnUpdate' and fn then t.onUpdate=true end t[k]=fn end
function CreateFrame(kind,_,parent) return widget(kind,parent) end
UIParent=widget('Frame')

-- The game's timers: C_Timer.After queues; run() fires what is due.
local timers={}
local function gameTimers() return {After=function(delay,fn) timers[#timers+1]={delay=delay,fn=fn} end} end
C_Timer=gameTimers()
local function run() local due=timers timers={} for _,t in ipairs(due) do t.fn() end end
local EASE=1
local function withEase() Enum={StatusBarInterpolation={Immediate=0,ExponentialEaseOut=EASE}} end
withEase()

local world={}
local function amount(key) return function() return world[key] end end
UnitHealth,UnitHealthMax=amount('hp'),amount('max')
UnitPower,UnitPowerMax=amount('pp'),amount('ppmax')
UnitGetTotalAbsorbs,UnitGetIncomingHeals=amount('shield'),amount('incoming')
UnitHealthMissing=amount('missing')
local who='Player-1'
function UnitGUID() return who end
function UnitName() return 'Mira' end
function UnitIsConnected() return true end
function UnitIsDeadOrGhost() return false end
function UnitExists() return true end
function issecretvalue(v) return isSecret(v) end
CurveConstants={ScaleTo100='scale',ReverseTo100='reverse'}
function UnitHealthPercent(_,_,curve) return curve=='reverse' and secret(19) or secret(81) end
function AbbreviateNumbers(v) return isSecret(v) and secret('short') or tostring(v) end

local F={text={},current={},health={missing={}},ui=nil}
_G.FantasyGlassUI17=F
function F.T(k) return k end
function F.finite(v) return type(v)=='number' and v==v and v>-math.huge and v<math.huge end
function F.clean(s,max) return type(s)=='string' and #s>0 and #s<=(max or 64) end
F.layout={place=function(t,p,x,y) t:ClearAllPoints() t:SetPoint('TOPLEFT',p,'TOPLEFT',x,-y) end}
F.runtime={register=function() end,owners={}}
F.encounter={}
F.group={format=function() end}
F.art={media='Interface\\AddOns\\FantasyGlassUI\\Media\\',layer=function() return nil end,font=function() end}
F.style={root='Interface\\AddOns\\FantasyGlassUI\\Media\\starcut\\'}
for _,file in ipairs({'Client/Capabilities.lua','Configuration/Settings.lua','Presentation/Type.lua','Presentation/Controls.lua','Presentation/Starcut.lua',
    'Gameplay/Readouts.lua','Gameplay/Encounter.lua','Gameplay/Vitality.lua','Gameplay/Units.lua'}) do
    assert(loadfile('FantasyGlassUI_Remastered/'..file))('FantasyGlassUI_Remastered',F)
end
local S,U,V=F.settings,F.units,F.vitality
local style={size=15,starcut=false,solid=false,family='Fantasy',design='Astral',bg={0,0,0},accent={.3,.8,.9},secondary={.4,.5,.9},
    light={1,1,1},rims=true,clean=false,mark='mark',ring='ring',path='p\\'}
F.style.forView=function() return style end
local view
local function reset(extra)
    view=S.resolve({})
    view.portraits,view.forecastText,view.healthSurface,view.displayHP=false,'Off','Family','Percent'
    for k,v in pairs(extra or {}) do view[k]=v end
    F.current=view
    timers={}
    who='Player-1'
end
local function card(w,h,small,party,kind)
    local f=U.card(UIParent)
    U.format(f,view,w or 320,h or 80,false,small,party,kind)
    return f
end
local function draw(f,unit)
    local ok,err=pcall(function() U.draw(f,U.read(unit or 'player'),unit or 'player') end)
    assert(ok,err)
end
local function readable(hp,pp) world={hp=hp,max=10000,pp=pp or 50,ppmax=100,shield=0,incoming=0,missing=10000-hp} end
local function read(path) local h=assert(io.open(path,'rb')) local s=h:read('*a') h:close() return s end

test('the settings: barMotion Smooth / Instant (Smooth) and damageTrail (on), optional, in the studio with the bar settings',function()
    local d=assert(S.fields.barMotion,'a barMotion setting')
    assert(d.default=='Smooth' and d.choices[1]=='Smooth' and d.choices[2]=='Instant' and #d.choices==2)
    assert(d.optional,'saved data from before lacks it')
    local t=assert(S.fields.damageTrail,'a damageTrail setting')
    assert(t.default==true and t.optional)
    assert(S.valid('barMotion','Instant') and not S.valid('barMotion','Slow'))
    local v=S.resolve({})
    assert(v.barMotion=='Smooth' and v.damageTrail==true,'a saved record without them reads the defaults')
    local menu=read('FantasyGlassUI_Remastered_Options/Menu.lua')
    assert(menu:find('join("Studio","Information","barMotion damageTrail")',1,true),'listed with the other bar settings')
    local words=read('FantasyGlassUI_Remastered_Locales/Languages.lua')
    assert(words:find('local smoothTerms={',1,true) and words:find('ipairs(smoothTerms)',1,true),'its own translation table')
    for _,k in ipairs({'"Bar motion"','"Smooth"','"Instant"','"Damage trail"'}) do
        assert(words:find('{'..k..',',1,true),'translated: '..k)
    end
end)
test('Smooth, on a client with the interpolation: health and power ease with the game\'s SetValue(value, ExponentialEaseOut)',function()
    reset()
    readable(8000,60)
    local f=card()
    draw(f)
    assert(f.hpFill and f.hpFill.shown and not f.hp.shown,'the bar that the game moves stands in for the sized texture')
    assert(f.hpFill.value==.8 and f.hpFill.min==0 and f.hpFill.max==1)
    assert(f.hpFill.how==nil,'a new card starts where it is: no ease from nothing')
    assert(f.powerFill.shown and not f.power.shown and f.powerFill.value==.6)
    readable(5000,40)
    draw(f)
    assert(f.hpFill.value==.5 and f.hpFill.how==EASE,'eases: '..tostring(f.hpFill.how))
    assert(f.powerFill.value==.4 and f.powerFill.how==EASE)
    assert(not f.onUpdate and not f.hpFill.onUpdate,'no per-frame script: the game moves the bar')
end)
test('Instant, or a client without the interpolation: plain SetValue; without it the bars are drawn exactly as before',function()
    reset({barMotion='Instant',damageTrail=false})
    readable(8000) local f=card() draw(f)
    readable(5000) draw(f)
    assert(f.hp.shown and (not f.hpFill or not f.hpFill.shown),'Instant with no trail: the sized texture, as before')
    world={hp=secret(8),max=secret(10),pp=secret(1),ppmax=secret(2),shield=secret(0)}
    draw(f)
    world={hp=secret(5),max=secret(10),pp=secret(1),ppmax=secret(2),shield=secret(0)}
    draw(f)
    assert(f.hpFill.value==world.hp and f.hpFill.how==nil,'Instant: a secret amount, plain SetValue')
    reset()
    Enum=nil
    readable(8000) f=card() draw(f)
    readable(5000) draw(f)
    assert(f.hp.shown and math.abs(f.hp.w-f.band*.5)<1,'the sized texture, as before')
    assert(not f.hpFill or not f.hpFill.shown,'no bar in its place')
    assert(not f.chipFill or not f.chipFill.shown,'no trail')
    assert(#timers==0,'no timers')
    world={hp=secret(8),max=secret(10),pp=secret(1),ppmax=secret(2),shield=secret(0)}
    draw(f)
    world={hp=secret(5),max=secret(10),pp=secret(1),ppmax=secret(2),shield=secret(0)}
    draw(f)
    assert(f.hpFill.shown and f.hpFill.value==world.hp and f.hpFill.how==nil,'a secret amount: plain SetValue, as today')
    assert(not f.chipFill or not f.chipFill.shown)
    assert(#timers==0)
    withEase()
end)
test('the damage trail: a second bar behind health takes the same value a moment later, then eases; one timer, reused',function()
    reset()
    readable(9000) local f=card() draw(f)
    local chip=assert(f.chipFill,'a trail bar')
    assert(chip.kind=='StatusBar' and chip.shown and chip.value==.9,'it starts with the health')
    assert(chip.level<f.hpFill.level and f.lift.level>f.hpFill.level,'behind the health fill, under the text')
    assert(chip.min==f.hpFill.min and chip.max==f.hpFill.max,'both bars share min and max')
    assert(chip.colour and chip.colour[1]>chip.colour[3],'a damage tint')
    readable(4000) draw(f)
    assert(f.hpFill.value==.4 and chip.value==.9,'the chunk stays for a moment')
    assert(#timers==1 and timers[1].delay>=.4 and timers[1].delay<=.6,'one timer, about half a second')
    local fire=timers[1].fn
    readable(3000) draw(f)
    assert(#timers==1,'a second hit while it waits: the same timer, no new one')
    run()
    assert(chip.value==.3 and chip.how==EASE,'then drains to the latest value with the game\'s ease')
    readable(2000) draw(f)
    assert(#timers==1 and timers[1].fn==fire,'the next hit reuses the same callback')
    run()
    assert(chip.value==.2)
end)
test('a heal: the health rises and the trail goes with it at once (readable amounts)',function()
    reset()
    readable(3000) local f=card() draw(f)
    readable(7000) draw(f)
    assert(f.hpFill.value==.7 and f.hpFill.how==EASE)
    assert(f.chipFill.value==.7 and f.chipFill.how==EASE,'the trail rises with it, hidden behind it')
    assert(#timers==0,'no trail on a heal')
    readable(6000) draw(f)
    readable(9000) draw(f)
    assert(f.chipFill.value==.9,'a heal while a drain waits: the trail is up with the health')
    run()
    assert(f.chipFill.value==.9,'and the waiting update brings the latest value, not the old one')
end)
test('secret amounts are only passed through: the trail gets the same secret after the delay, a heal too',function()
    reset()
    local hp1,hp2,top=secret(9000),secret(4000),secret(10000)
    world={hp=hp1,max=top,pp=secret(50),ppmax=secret(100),shield=secret(0),incoming=secret(0),missing=secret(1000)}
    local f=card() draw(f)
    assert(f.hpFill.value==hp1 and f.hpFill.max==top and f.hpFill.how==nil)
    assert(f.chipFill.shown and f.chipFill.value==hp1 and f.chipFill.max==top)
    world.hp=hp2
    draw(f)
    assert(f.hpFill.value==hp2 and f.hpFill.how==EASE,'the secret, eased by the game')
    assert(f.chipFill.value==hp1 and #timers==1,'no comparison: always a moment later')
    run()
    assert(f.chipFill.value==hp2 and f.chipFill.how==EASE)
    local healed=secret(9500)
    world.hp=healed
    draw(f)
    assert(#timers==1,'a secret heal is delayed too (the trail is behind the fill, so it does not show)')
    run()
    assert(f.chipFill.value==healed)
end)
test('reduced motion (Motion Still, plain view, quiet in groups) forces Instant and no trail',function()
    reset({motion='Still'})
    readable(9000) local f=card() draw(f)
    readable(4000) draw(f)
    assert(f.hp.shown and math.abs(f.hp.w-f.band*.4)<1 and (not f.hpFill or not f.hpFill.shown),'Instant: the bars as before')
    world={hp=secret(9),max=secret(10),pp=secret(1),ppmax=secret(2),shield=secret(0)} draw(f)
    world={hp=secret(4),max=secret(10),pp=secret(1),ppmax=secret(2),shield=secret(0)} draw(f)
    assert(f.hpFill.how==nil and f.hpFill.value==world.hp,'Instant with a secret too')
    assert(not f.chipFill.shown and #timers==0,'no trail')
    reset() readable(9000) f=card() draw(f)
    view.motion='Still'
    readable(4000) draw(f)
    assert(not f.hpFill.shown and not f.chipFill.shown and f.hp.shown and #timers==0,'turned on while a card is up: as before at once')
    reset({damageTrail=false})
    readable(9000) f=card() draw(f)
    readable(4000) draw(f)
    assert(f.hpFill.how==EASE and (not f.chipFill or not f.chipFill.shown) and #timers==0,'trail off: smooth, no chunk')
    reset({barMotion='Instant'})
    readable(9000) f=card() draw(f)
    readable(4000) draw(f)
    assert(f.hpFill.how==nil and f.chipFill.shown and f.chipFill.value==.9 and #timers==1,'Instant with the trail: the chunk still drains')
    run()
    assert(f.chipFill.value==.4 and f.chipFill.how==EASE)
end)
test('a card that shows another unit, comes back, or switches between readable and secret amounts snaps',function()
    reset()
    readable(9000) local f=card() draw(f,'target')
    who='Creature-2'
    readable(2000) draw(f,'target')
    assert(f.hpFill.how==nil and f.chipFill.value==.2 and #timers==0,'a new target: no ease, no trail from the last one')
    f:Hide()
    readable(6000) draw(f,'target')
    assert(f.hpFill.how==nil and f.chipFill.value==.6,'a card coming back starts where it is')
    world={hp=secret(1),max=secret(2),pp=secret(1),ppmax=secret(2),shield=secret(0)}
    draw(f,'target')
    assert(f.hpFill.how==nil and f.chipFill.value==world.hp and #timers==0,'a new scale (amount, not share): snap')
    run()
    f.chipFill.value=nil
    C_Timer=nil
    readable(1000) draw(f,'target')
    readable(500) draw(f,'target')
    assert(f.chipFill.value==.05 or not f.chipFill.shown,'no timer in the client: the trail keeps up or stands aside')
    C_Timer=gameTimers()
end)
test('the trail hides with the health: a dead unit, a disabled setting',function()
    reset()
    readable(5000) local f=card() draw(f)
    local dead=UnitIsDeadOrGhost
    UnitIsDeadOrGhost=function() return true end
    draw(f)
    assert(not f.hpFill.shown and not f.chipFill.shown)
    UnitIsDeadOrGhost=dead
    readable(5000) draw(f)
    assert(f.chipFill.shown)
    view.damageTrail=false
    readable(3000) draw(f)
    assert(not f.chipFill.shown)
    run()
    assert(not f.chipFill.shown,'a waiting update does not bring it back')
end)
test('every card kind: player, target, party rows, raid cells, linked rows, boss and arena cards',function()
    reset()
    for _,shape in ipairs({{320,80},{200,40,true,true,'Party'},{90,36,false,true,'Raid'},{200,30,true}}) do
        readable(9000) local f=card(unpack(shape)) draw(f,'party1')
        readable(4000) draw(f,'party1')
        assert(f.hpFill.how==EASE and f.chipFill.value==.9,'card '..tostring(shape[5] or shape[1]))
        run()
        assert(f.chipFill.value==.4)
    end
    -- The other kinds are U.card cards drawn by U.draw, which hands V.draw the unit.
    for file,needle in pairs({['Gameplay/Raid.lua']='U.draw(card,model,token)',['Gameplay/Opponents.lua']='F.units.draw(f,F.units.read(unit),unit)',
        ['Gameplay/Encounter.lua']='F.units.draw(f,data,unit)'}) do
        assert(read('FantasyGlassUI_Remastered/'..file):find(needle,1,true),file)
    end
    assert(read('FantasyGlassUI_Remastered/Gameplay/Units.lua'):find('F.vitality.draw(f,model,unit)',1,true),'the unit reaches the bars')
end)
test('the cursor and the shield stay visible over a bar the game moves',function()
    reset({healthEdge=true,shields=true})
    world={hp=5000,max=10000,pp=50,ppmax=100,shield=2000,incoming=0,missing=5000}
    local f=card() draw(f)
    assert(f.absorbFill.shown and f.absorbFill.value==.2 and not f.absorb.shown,'the shield is a bar over the health')
    assert(f.cursor and f.cursor.parent==f.lift and f.cursor.shown,'the edge marker is over the fill')
end)
test('the 16.2 import: 16.x\'s Smooth bars turned off proposes Instant (an adaptation to review)',function()
    F.saved=S.resolve({})
    assert(loadfile('FantasyGlassUI_Remastered/Configuration/Legacy.lua'))('FantasyGlassUI_Remastered',F)
    local function proposed(source)
        local plan=assert(F.legacy.propose(source,'Profile'))
        for _,g in pairs(plan.groups) do
            local values=g.values or g
            if type(values)=='table' and values.barMotion~=nil then return values.barMotion end
        end
    end
    assert(proposed({smoothBars=false})=='Instant')
    assert(proposed({smoothBars=true})==nil,'on in 16.x: the 17.0 default stands')
end)
assert(n==12)
