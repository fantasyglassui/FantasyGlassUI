-- (17.0 in Fantasy Glass UI: secret amounts) On WoW Forever UnitHealth, UnitPower and the rest hand add-ons
-- "secret" values: they may be kept and handed to the game (StatusBar:SetMinMaxValues/SetValue, a label's
-- SetText/SetFormattedText), never compared, counted or used to size a texture. This builds a 17.0 unit card
-- in a small stand-in for the game whose amounts are secret, and checks the bars get them as they are.
unpack=unpack or table.unpack
local n=0
local function test(name,fn) fn(); n=n+1; print('PASS secret17: '..name) end

-- A secret: any comparison, sum, join or conversion of it is an error, as in the game.
local smt={}
local function boom() error('secret value used in arithmetic or a comparison',2) end
for _,k in ipairs({'__lt','__le','__add','__sub','__mul','__div','__mod','__pow','__unm','__concat','__len','__tostring','__call'}) do smt[k]=boom end
smt.__index=function() error('secret value indexed',2) end
local function secret(v) return setmetatable({v},smt) end
local function isSecret(v) return getmetatable(v)==smt end
local function plain(v,what) if isSecret(v) then error('a secret value reached '..what,3) end return v end

-- Widgets: a frame, texture, font string or status bar. Sizes, places and crops refuse secrets; bars and text take them.
local methods={}
local function widget(kind,parent)
    return setmetatable({kind=kind,parent=parent,shown=true,w=1,h=1,level=parent and (parent.level or 0)+1 or 0},{__index=function(_,k)
        if methods[k] then return methods[k] end
        if type(k)=='string' and k:match('^%u') then return function() end end  -- (any other widget method does nothing)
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
function methods.SetAllPoints() end
function methods.ClearAllPoints() end
function methods.SetTexCoord(t,a,b,c,d) plain(a,'SetTexCoord') plain(b,'SetTexCoord') plain(c,'SetTexCoord') plain(d,'SetTexCoord') end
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
function CreateFrame(kind,_,parent) return widget(kind,parent) end
UIParent=widget('Frame')

-- The game. Each amount below is either plain or secret.
local world={}
local function amount(key) return function() return world[key] end end
UnitHealth,UnitHealthMax=amount('hp'),amount('max')
UnitPower,UnitPowerMax=amount('pp'),amount('ppmax')
UnitGetTotalAbsorbs,UnitGetIncomingHeals=amount('shield'),amount('incoming')
UnitHealthMissing=amount('missing')
function UnitName() return 'Mira' end
function UnitIsConnected() return true end
function UnitIsDeadOrGhost() return false end
function UnitExists() return true end
function issecretvalue(v) return isSecret(v) end
CurveConstants={ScaleTo100='scale',ReverseTo100='reverse'}
function UnitHealthPercent(_,_,curve) return curve=='reverse' and secret(19) or secret(81) end
function AbbreviateNumbers(v) return isSecret(v) and secret('short') or tostring(v) end

-- 17.0's own files, the ones a unit card is made of. The rest of the add-on is a small stand-in.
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
F.style={root='Interface\\AddOns\\FantasyGlassUI\\Media\\starcut\\'}   -- (the real art root, Presentation/Style.lua)
for _,file in ipairs({'Client/Capabilities.lua','Presentation/Type.lua','Presentation/Controls.lua','Presentation/Starcut.lua','Gameplay/Readouts.lua','Gameplay/Encounter.lua','Gameplay/Vitality.lua','Gameplay/Units.lua'}) do
    assert(loadfile('FantasyGlassUI_Remastered/'..file))('FantasyGlassUI_Remastered',F)
end
local style={size=15,starcut=false,solid=false,family='Fantasy',design='Astral',bg={0,0,0},accent={.3,.8,.9},secondary={.4,.5,.9},
    light={1,1,1},rims=true,clean=false,mark='mark',ring='ring',path='p\\'}
F.style.forView=function() return style end
local view={portraitSize=64,portraitShape='Diamond',portraitCrop='Standard',targetCrop='Linked',displayHP='Percent',forecast=true,
    forecastText='Off',portraits=false,partyFaces=false,portraitSpace='None',growth='Left',quality='Balanced',finish='Clean',roles=false,
    roleArt='Text',healthTicks='Off',barHeight='Regular',healthSurface='Family',healthCue='Off',low=30,healthEdge=false,shields=true,
    design='Astral'}
F.current=view
local U,V=F.units,F.vitality
local function card()
    local f=U.card(UIParent)
    U.format(f,view,320,80,false)
    return f
end
local function draw(f)
    local ok,err=pcall(function() U.draw(f,U.read('player'),'player') end)
    assert(ok,err)
end

test('a secret health reaches the card\'s bar through SetValue, with no error',function()
    world={hp=secret(8100),max=secret(10000),pp=secret(40),ppmax=secret(100),shield=secret(500),incoming=secret(0),missing=secret(1900)}
    local f=card()
    draw(f)
    assert(f.hpFill and f.hpFill.kind=='StatusBar','the card has a health bar that takes the amounts')
    assert(f.hpFill.value==world.hp and f.hpFill.max==world.max and f.hpFill.min==0)
    assert(f.hpFill.shown and not f.hp.shown,'the bar is shown in place of the sized texture')
    assert(f.powerFill.value==world.pp and f.powerFill.max==world.ppmax and f.powerFill.shown)
    assert(f.absorbFill.value==world.shield and f.absorbFill.max==world.max and f.absorbFill.shown,'shields too: no arithmetic needed')
    assert(not f.estimate.shown,'the heal estimate needs arithmetic on the amount: hidden')
end)
test('the bar keeps the 17.0 look: the design\'s bar (or the family bar in the accent), in the chosen direction, where the texture was',function()
    local f=card()
    draw(f)
    assert(f.hpFill.file=='Interface\\AddOns\\FantasyGlassUI\\Frames\\bar_astral','design bar: '..tostring(f.hpFill.file))
    assert(f.hpFill.colour[1]==1 and f.hpFill.colour[3]==1)
    style.rims=false
    f=card() draw(f)
    assert(f.hpFill.file==F.art.media..'bar_fantasy','family bar: '..tostring(f.hpFill.file))
    assert(f.hpFill.colour[1]==style.accent[1] and f.hpFill.colour[3]==style.accent[3])
    style.rims=true
    f=card() draw(f)
    assert(f.hpFill.reverse==false,'grows as the texture does')
    view.growth='Right'
    f=card() draw(f)
    assert(f.hpFill.reverse==true and f.powerFill.reverse==true,'the "Right" growth is anchored on the right, as f.growLeft is')
    view.growth='Left'
    assert(f.hpFill.w==f.band and f.hpFill.x==f.origin and f.hpFill.y==-f.bandY)
    assert(f.powerFill.w==f.powerBand and f.powerFill.h==f.powerHeight)
    assert(f.lift and f.amount.parent==f.lift and f.lift.level>f.hpFill.level,'the text stays over the bar')
end)
test('the health text follows 16.x: the game writes the percentage',function()
    local f=card()
    draw(f)
    assert(type(f.amount.text)=='table' and f.amount.text[1]=='%.0f%%' and isSecret(f.amount.text[2]),'percentage written by the game')
    view.displayHP='Current'
    f=card() draw(f)
    assert(isSecret(f.amount.text),'the amount, shortened by the game')
    view.displayHP='Missing %'
    f=card() draw(f)
    assert(type(f.amount.text)=='table' and f.amount.text[1]=='-%.0f%%','missing percentage, by the game\'s reverse curve')
    view.displayHP='Deficit'
    f=card() draw(f)
    assert(type(f.amount.text)=='table' and f.amount.text[1]=='-%s' and isSecret(f.amount.text[2]),'the missing amount, by the game')
    view.displayHP='Percent'
end)
test('party and raid cards: a hidden sample is always redrawn, never compared',function()
    local f=U.card(UIParent)
    U.format(f,view,200,40,false,true,true,'Party')
    draw(f)
    assert(f.hpFill.shown and f.hpFill.value==world.hp)
    assert(f.low.text=='','a low cue needs a comparison: none')
end)
test('readable amounts draw as before, and the bars that take secrets stand aside',function()
    world={hp=5000,max=10000,pp=20,ppmax=100,shield=0,incoming=1000,missing=5000}
    local f=card()
    draw(f)                                                 -- (a secret read first on this card?)
    assert(f.hp.shown and math.abs(f.hp.w-f.band*.5)<1,'half a band: '..tostring(f.hp.w))
    assert(f.amount.text=='50%')
    assert(not f.hpFill or not f.hpFill.shown)
    world={hp=secret(1),max=secret(2),pp=secret(1),ppmax=secret(2)}
    draw(f)
    assert(f.hpFill.shown and not f.hp.shown)
    world={hp=5000,max=10000,pp=20,ppmax=100,shield=0,incoming=1000,missing=5000}
    draw(f)
    assert(f.hp.shown and not f.hpFill.shown and not f.powerFill.shown and not f.absorbFill.shown)
    assert(f.estimate.shown,'the forecast is back with readable amounts')
end)
test('a dead or offline unit shows its state, not a bar',function()
    world={hp=secret(0),max=secret(10)}
    local dead=UnitIsDeadOrGhost
    UnitIsDeadOrGhost=function() return true end
    local f=card()
    draw(f)
    assert(not f.hpFill or not f.hpFill.shown)
    assert(f.amount.text=='Dead')
    UnitIsDeadOrGhost=dead
end)
test('a cast whose name and times are secret shows on the cast bar, moved by the game',function()
    local E=F.encounter
    local start,finish=secret(99000),secret(101500)
    local now=100
    GetTime=function() return now end
    UnitCastingInfo=function() return secret('Fireball'),nil,nil,start,finish,nil,nil,secret(false),secret(133) end
    UnitChannelInfo=function() return nil end
    F.warnings={watched=function() return false end}
    F.units.root=widget('Frame')
    F.units.cards.target=card()
    E.plan,E.tokens={},{}
    view.cast=true
    local p=widget('Frame',F.units.root)
    p.w,p.h=320,36
    p.base,p.progress,p.delay=p:CreateTexture(),p:CreateTexture(),p:CreateTexture()
    p.caption,p.note=p:CreateFontString(),p:CreateFontString()
    E.track(p)
    p.accent={.6,.8,1}
    E.surface(p,view,style)
    E.castBars.target=p
    local ok,err=pcall(E.refreshCast,'target')
    assert(ok,err)
    local bar=p.secretBar
    assert(bar and bar.kind=='StatusBar' and bar.shown and p.shown,'a bar that takes the hidden times')
    assert(bar.min==start and bar.max==finish and bar.value==100000)
    assert(type(p.caption.text)=='table' and isSecret(p.caption.text[2]),'the name, written by the game')
    now=100.5
    ok,err=pcall(p.OnUpdate,p,.016)
    assert(ok,err)
    assert(bar.value==100500,'the bar moves every frame: '..tostring(bar.value))
    UnitCastingInfo=function() return nil end
    E.refreshCast('target')
    assert(not bar.shown and not p.shown,'no cast: no bar')
end)
test('class points the client hides fill one bar over the strip, written by the game',function()
    local M=F.readouts
    UnitClass=function() return 'Rogue','ROGUE',4 end
    Enum={PowerType={ComboPoints=4}}
    local points,most=secret(3),secret(5)
    UnitPower=function(_,kind) if kind==4 then return points end return world.pp end
    UnitPowerMax=function(_,kind) if kind==4 then return most end return world.ppmax end
    view.resources,view.pointText,view.pointShape,view.pointCue,view.pointGap='Both','Both','Gems','Off',4
    M.plan,M.style=M.plan or {},style
    M.strip=M.pointStrip(UIParent,320,24)
    local ok,err=pcall(M.power)
    assert(ok,err)
    local bar=M.strip.secretBar
    assert(bar and bar.shown and bar.value==points and bar.max==most and M.strip.shown)
    for _,t in ipairs(M.strip.ticks) do assert(not t.shown,'single gems need a count: hidden') end
    assert(type(M.strip.caption.text)=='table' and M.strip.caption.text[1]=='%s   %d / %d')
    points,most=3,5
    M.power()
    assert(not bar.shown and M.strip.ticks[5].shown and not M.strip.ticks[6].shown,'readable points: the gems as before')
end)
assert(n==8)
