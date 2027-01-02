-- (17.0 in Fantasy Glass UI: colour vision) 17.0's colour-blind modes: colorVision (Typical / Protanopia / Deuteranopia /
-- Tritanopia, Typical by default, optional, in Comfort > Reading and the Accessibility Setup) remaps only the colours that
-- carry a meaning (F.style.meaning: health, reaction, threat, ready, warning, cast, debuff); a design's own accent and
-- backing stay. This simulates each kind of colour vision (Machado, Oliveira and Fernandes 2009, full strength, the same
-- matrices 16.x's colour check uses) and checks that every meaning group stays apart after simulation (CIE Lab
-- difference of MIN_APART or more) and readable on every design's backing; that Typical leaves every colour as it was;
-- that the call sites follow the setting; that 16.x's own colour-blind choice is honoured; and the words.
unpack=unpack or table.unpack
local load=loadstring or load
local n=0
local function test(name,fn) fn(); n=n+1; print('PASS colorblind17: '..name) end
local function read(p) local f=assert(io.open(p,'rb')) local s=f:read('*a') f:close() return s end
assert(load)

-------------------------------------------------------------------------------------------------------------------
-- Colour science, in the test itself: sRGB <-> linear, the Machado 2009 matrices (severity 1.0), CIE Lab (D65), dE76.
-------------------------------------------------------------------------------------------------------------------
local MACHADO={
    Protanopia={{0.152286,1.052583,-0.204868},{0.114503,0.786281,0.099216},{-0.003882,-0.048116,1.051998}},
    Deuteranopia={{0.367322,0.860646,-0.227968},{0.280085,0.672501,0.047413},{-0.011820,0.042940,0.968881}},
    Tritanopia={{1.255528,-0.076749,-0.178779},{-0.078411,0.930809,0.147602},{0.004733,0.691367,0.303900}},
}
local VISIONS={'Protanopia','Deuteranopia','Tritanopia'}
local MIN_APART=20          -- CIE76 difference: 2.3 is just noticeable; 20 reads at a glance as another colour
local MIN_READ=3            -- contrast against the design's backing after simulation (the WCAG floor for graphics)
local function lin(c) return c<=0.04045 and c/12.92 or ((c+0.055)/1.055)^2.4 end
local function gam(c) c=math.max(0,math.min(1,c)) return c<=0.0031308 and c*12.92 or 1.055*c^(1/2.4)-0.055 end
local function simulate(vision,c)
    local m=MACHADO[vision]
    if not m then return {c[1],c[2],c[3]} end
    local l={lin(c[1]),lin(c[2]),lin(c[3])}
    local out={}
    for i=1,3 do out[i]=gam(m[i][1]*l[1]+m[i][2]*l[2]+m[i][3]*l[3]) end
    return out
end
local function lab(c)
    local r,g,b=lin(c[1]),lin(c[2]),lin(c[3])
    local x=(0.4124*r+0.3576*g+0.1805*b)/0.95047
    local y=0.2126*r+0.7152*g+0.0722*b
    local z=(0.0193*r+0.1192*g+0.9505*b)/1.08883
    local function f(t) return t>0.008856 and t^(1/3) or 7.787*t+16/116 end
    local fx,fy,fz=f(x),f(y),f(z)
    return 116*fy-16,500*(fx-fy),200*(fy-fz)
end
local function apart(a,b)
    local l1,a1,b1=lab(a) local l2,a2,b2=lab(b)
    return math.sqrt((l1-l2)^2+(a1-a2)^2+(b1-b2)^2)
end
local function luminance(c) return 0.2126*lin(c[1])+0.7152*lin(c[2])+0.0722*lin(c[3]) end
local function contrast(a,b)
    local x,y=luminance(a)+0.05,luminance(b)+0.05
    return math.max(x,y)/math.min(x,y)
end
-- The closest two colours of a group, as the vision sees them.
local function closest(vision,group)
    local list,names={},{}
    for k,c in pairs(group) do list[#list+1]=c names[#names+1]=k end
    local best,pair=math.huge,nil
    for i=1,#list do for j=i+1,#list do
        local d=apart(simulate(vision,list[i]),simulate(vision,list[j]))
        if d<best then best,pair=d,names[i]..'/'..names[j] end
    end end
    return best,pair
end
test('the colour science: grey stays grey, pure red darkens for protanopia, white stays white',function()
    for _,v in ipairs(VISIONS) do
        local w=simulate(v,{1,1,1})
        assert(math.abs(w[1]-1)<.02 and math.abs(w[2]-1)<.02 and math.abs(w[3]-1)<.02,v)
    end
    assert(luminance(simulate('Protanopia',{1,0,0}))<luminance({1,0,0}))
    assert(apart({1,1,1},{0,0,0})>99)
end)

-------------------------------------------------------------------------------------------------------------------
-- 17.0's own files in a small stand-in for the game.
-------------------------------------------------------------------------------------------------------------------
local F={text={},health={missing={},ready={}}}
_G.FantasyGlassUI17=F
function F.T(k) return k end
function F.finite(v) return type(v)=='number' and v==v and v>-math.huge and v<math.huge end
function F.clean(s,max) return type(s)=='string' and #s>0 and #s<=(max or 64) end
function F.copy(t) if type(t)~='table' then return t end local c={} for k,v in pairs(t) do c[k]=F.copy(v) end return c end
function F.try(_,_,fn,...) return pcall(fn,...) end
F.runtime={owners={}}
function F.runtime.register(name,spec) local o={name=name,spec=spec} F.runtime.owners[name]=o return o end
function F.runtime.on() return true end
F.store,F.character={},'Mira-Realm'
F.layout={place=function(t,_,x,y) t.x,t.y=x,y end}
F.ui={created=0}
function F.ui.paint(t,c,a) t.colour={c[1],c[2],c[3]} t.alpha=a or 1 end
F.starcut={update=function() end}
for _,file in ipairs({'Client/Capabilities.lua','Configuration/Settings.lua','Presentation/Style.lua','Presentation/Type.lua','Configuration/Legacy.lua'}) do
    assert(loadfile('FantasyGlassUI_Remastered/'..file))('FantasyGlassUI_Remastered',F)
end
local S,St=F.settings,F.style
F.current=S.resolve({})
F.saved=F.current

test('the setting: colorVision, Typical / Protanopia / Deuteranopia / Tritanopia, Typical by default, optional, Comfort',function()
    local d=assert(S.fields.colorVision,'a colorVision setting')
    assert(d.default=='Typical' and d.optional==true and d.group=='Comfort')
    assert(#d.choices==4 and d.choices[1]=='Typical' and d.choices[2]=='Protanopia' and d.choices[3]=='Deuteranopia'
        and d.choices[4]=='Tritanopia')
    assert(S.valid('colorVision','Tritanopia') and not S.valid('colorVision','Sepia'))
    assert(F.current.colorVision=='Typical')
    local menu=read('FantasyGlassUI_Remastered_Options/Menu.lua')
    assert(menu:find('join%("Comfort","Reading","colorVision"%)'),'listed with the other reading settings')
    local access=read('FantasyGlassUI_Remastered_Options/Access.lua')
    assert(access:find('{"Colour vision","colorVision",',1,true),'a step of the Accessibility Setup')
    local profiles=read('FantasyGlassUI_Remastered/Configuration/Profiles.lua')
    assert(profiles:find('"motion contrast plain font typeface focusRing hoverTips colorVision"',1,true),'copied with the comfort group')
end)

local KINDS={
    health={'high','mid','low'}, reaction={'friendly','neutral','hostile'}, threat={'safe','losing','lost'},
    ready={'ready','waiting','notready'}, warning={'info','caution','urgent'}, cast={'open','locked'},
    debuff={'Magic','Curse','Poison','Disease','Bleed'},
}
local function group(kind,v)
    local g={}
    for _,key in ipairs(KINDS[kind]) do
        local c=St.meaning(kind,key,v)
        assert(type(c)=='table' and #c==3,kind..' '..key)
        for i=1,3 do assert(type(c[i])=='number' and c[i]>=0 and c[i]<=1,kind..' '..key) end
        g[key]=c
    end
    return g
end

test('F.style.meaning answers every kind and key with {r,g,b}, for every vision; unknown ones give the fallback or nil',function()
    assert(type(St.meaning)=='function' and type(St.vision)=='function')
    for _,name in ipairs({'Typical','Protanopia','Deuteranopia','Tritanopia'}) do
        for kind in pairs(KINDS) do group(kind,{colorVision=name}) end
    end
    local fallback={.1,.2,.3}
    assert(St.meaning('debuff','Enrage',{colorVision='Tritanopia'},fallback)==fallback)
    assert(St.meaning('debuff',nil,{colorVision='Tritanopia'})==nil)
    assert(St.meaning('sparkle','x',{colorVision='Protanopia'})==nil)
    assert(St.vision({colorVision='Typical'})==nil and St.vision({colorVision='Protanopia'})=='Protanopia')
    assert(St.vision({colorVision='Sepia'})==nil,'a strange saved value reads Typical')
end)

test('Typical: every colour as before (the call site\'s own colour wins, and the table keeps 17.0\'s debuff inks)',function()
    local t={colorVision='Typical'}
    local own={1,.55,.35}
    for kind,keys in pairs(KINDS) do for _,key in ipairs(keys) do assert(St.meaning(kind,key,t,own)==own,kind..key) end end
    local old={Magic={.35,.7,1},Curse={.78,.45,1},Poison={.4,.88,.4},Disease={.9,.66,.3},Bleed={1,.45,.45}}
    for k,c in pairs(old) do
        local got=St.meaning('debuff',k,t)
        assert(got[1]==c[1] and got[2]==c[2] and got[3]==c[3],k)
    end
    assert(St.vision(F.current)==nil,'the default is Typical')
end)

test('each vision: every meaning group stays apart after simulation (Machado 2009), and the modes really differ',function()
    for _,vision in ipairs(VISIONS) do
        local v={colorVision=vision}
        local changed=0
        for kind in pairs(KINDS) do
            local g=group(kind,v)
            local d,pair=closest(vision,g)
            assert(d>=MIN_APART,string.format('%s %s: %s only %.1f apart',vision,kind,pair,d))
            local typical=group(kind,{colorVision='Typical'})
            for key,c in pairs(g) do
                local t=typical[key]
                if c[1]~=t[1] or c[2]~=t[2] or c[3]~=t[3] then changed=changed+1 end
            end
        end
        assert(changed>=10,vision..' changes the meaning colours')
    end
end)

test('why the modes exist: 17.0\'s usual debuff colours run together for each of these visions',function()
    local typical=group('debuff',{colorVision='Typical'})
    for _,vision in ipairs(VISIONS) do
        local d=closest(vision,typical)
        assert(d<MIN_APART,vision..': the usual debuff inks are already apart?')
    end
end)

test('each vision: every meaning colour still reads on every design\'s backing, as that vision sees both',function()
    for _,vision in ipairs(VISIONS) do
        for kind in pairs(KINDS) do
            for key,c in pairs(group(kind,{colorVision=vision})) do
                for design,d in pairs(St.designs) do
                    local r=contrast(simulate(vision,c),simulate(vision,d[3]))
                    assert(r>=MIN_READ,string.format('%s %s %s on %s: %.2f',vision,kind,key,design,r))
                end
            end
        end
    end
end)

test('designs keep their look: forView gives the same accent, backing and secondary band in every vision',function()
    local seen={}
    F.art={describe=function(spec) seen[#seen+1]=spec return spec end}
    for _,vision in ipairs({'Typical','Protanopia','Deuteranopia','Tritanopia'}) do
        local v=S.resolve({colorVision=vision})
        St.forView(v,'Dragonfire')
    end
    for i=2,#seen do
        for _,k in ipairs({'accent','bg','secondary'}) do
            for j=1,3 do assert(seen[i][k][j]==seen[1][k][j],k) end
        end
    end
end)

-------------------------------------------------------------------------------------------------------------------
-- 16.x's colour-blind option (ns.db.colorblind with colorVision redgreen / blueyellow / none) is the same choice.
-------------------------------------------------------------------------------------------------------------------
test('16.x\'s colour-blind choice is honoured while 17.0 says Typical; a 17.0 choice of its own wins',function()
    local kind16
    _G.FantasyGlassUI={ColorVision=function(self) assert(self==_G.FantasyGlassUI) return kind16 end}
    local v={colorVision='Typical'}
    kind16=nil assert(St.vision(v)==nil)
    kind16='redgreen' assert(St.vision(v)=='Deuteranopia')
    kind16='blueyellow' assert(St.vision(v)=='Tritanopia')
    kind16='none' assert(St.vision(v)==nil,'no colour at all has no 17.0 palette: its contrast setting serves it')
    kind16='redgreen' assert(St.vision({colorVision='Protanopia'})=='Protanopia')
    _G.FantasyGlassUI={ColorVision=function() error('broken') end}
    assert(St.vision(v)==nil,'a failing 16.x answer reads Typical')
    _G.FantasyGlassUI=nil
    assert(St.vision(v)==nil)
end)

test('the palettes share 16.x\'s signal colours where they stay apart (Core.lua VISION)',function()
    local core=read('FantasyGlassUI/Core.lua')
    local function set(name)
        local line=assert(core:match('\n%s*'..name..'%s*=%s*(%b{})'),name)
        local t=assert(load('return '..line))()
        return t
    end
    local rg,by=set('redgreen'),set('blueyellow')
    local function same(a,b) return math.abs(a[1]-b[1])<1e-9 and math.abs(a[2]-b[2])<1e-9 and math.abs(a[3]-b[3])<1e-9 end
    for _,vision in ipairs({'Protanopia','Deuteranopia'}) do
        local v={colorVision=vision}
        assert(same(St.meaning('health','high',v),rg.good) and same(St.meaning('health','mid',v),rg.warn))
    end
    local v={colorVision='Tritanopia'}
    assert(same(St.meaning('health','high',v),by.good) and same(St.meaning('health','mid',v),by.warn)
        and same(St.meaning('health','low',v),by.bad))
end)

test('the 16.2 import carries 16.x\'s colour-blind choice into the accessibility group',function()
    local function access(source) return assert(F.legacy.propose(source,'Profile')).groups[1] end
    assert(access({colorblind=true,colorVision='redgreen'}).colorVision=='Deuteranopia')
    assert(access({colorblind=true,colorVision='blueyellow'}).colorVision=='Tritanopia')
    assert(access({colorblind=true}).colorVision=='Deuteranopia','16.x reads redgreen when the kind is missing')
    assert(access({colorblind=true,colorVision='none'}).colorVision==nil)
    assert(access({colorblind=false,colorVision='blueyellow'}).colorVision==nil)
end)

-------------------------------------------------------------------------------------------------------------------
-- The call sites: health low, the party cue, raid low edge, cast running out, interruptible or locked, DR colours.
-------------------------------------------------------------------------------------------------------------------
local methods={}
local function widget()
    return setmetatable({shown=true,w=100,h=20},{__index=function(_,k)
        return methods[k] or (type(k)=='string' and k:match('^%u') and function() end) or nil
    end})
end
function methods.SetText(t,s) t.text=s end
function methods.GetText(t) return t.text end
function methods.SetTextColor(t,r,g,b) t.ink={r,g,b} end
function methods.SetVertexColor(t,r,g,b) t.colour={r,g,b} end
function methods.SetColorTexture(t,r,g,b) t.colour={r,g,b} end
function methods.Show(t) t.shown=true end
function methods.Hide(t) t.shown=false end
function methods.IsShown(t) return t.shown end
function methods.GetStringWidth() return 30 end
function methods.GetWidth(t) return t.w end
function methods.GetHeight(t) return t.h end
function methods.SetSize(t,w,h) t.w,t.h=w,h end
function methods.SetWidth(t,w) t.w=w end
function methods.SetHeight(t,h) t.h=h end
function CreateFrame() return widget() end
function F.ui.rect(_,_,_,_,_,c) local t=widget() F.ui.paint(t,c) return t end
UIParent=widget()
for _,file in ipairs({'Gameplay/Vitality.lua','Gameplay/Units.lua','Gameplay/Warnings.lua','Gameplay/Encounter.lua'}) do
    assert(loadfile('FantasyGlassUI_Remastered/'..file))('FantasyGlassUI_Remastered',F)
end
local function eq(a,b) return type(a)=='table' and type(b)=='table' and a[1]==b[1] and a[2]==b[2] and a[3]==b[3] end
local function with(vision,fn) F.current=S.resolve({colorVision=vision}) fn(F.current) F.current=S.resolve({}) end
local BAD=St.meaning('health','low',{colorVision='Deuteranopia'})

test('the party cue: the matched debuff and Low follow the setting',function()
    local f=widget()
    f.low,f.effect=widget(),widget()
    f.valueX,f.cueWidth,f.textSize,f.labelWidth,f.labelTop,f.labelHeight,f.nameX=200,70,12,180,0,18,0
    f.name=widget()
    F.units.cue(f,'','Poison','Poison')
    assert(eq(f.effect.ink,{.4,.88,.4}),'Typical: as before')
    F.units.cue(f,'Low','',nil)
    assert(eq(f.low.ink,{1,.76,.36}),'Typical Low: as before')
    with('Deuteranopia',function(v)
        F.units.cue(f,'','Poison','Poison')
        assert(eq(f.effect.ink,St.meaning('debuff','Poison',v)))
        F.units.cue(f,'Low','',nil)
        assert(eq(f.low.ink,BAD))
        F.units.cue(f,'Low','','Curse')
        assert(eq(f.low.ink,St.meaning('debuff','Curse',v)),'Low with an effect wears the effect\'s colour')
    end)
end)

test('the health band: the low cue (Mark and colour) and the low threshold tick follow the setting',function()
    local function card(surface)
        local f=widget()
        f.name,f.amount,f.hp,f.absorb,f.estimate,f.power=widget(),widget(),widget(),widget(),widget(),widget()
        f.cue,f.limit,f.ink,f.tint,f.surface='Mark and colour',45,{1,1,1},{.36,.86,1},surface
        f.band,f.origin,f.bandY,f.powerBand,f.powerOrigin,f.powerY=180,0,10,180,0,20
        return f
    end
    local m={name='Tess',hp=.2,value=2000,maximum=10000}
    local f=card('Solid')
    F.vitality.draw(f,m)
    assert(eq(f.amount.ink,{1,.81,.47}) and eq(f.hp.colour,{1,.49,.24}),'Typical: as before')
    local g=card('Faceted')
    F.vitality.draw(g,m)
    assert(eq(g.hp.colour,{1,.60,.54}),'Typical faceted tint: as before')
    with('Protanopia',function(v)
        local low=St.meaning('health','low',v)
        f=card('Solid') F.vitality.draw(f,m)
        assert(eq(f.amount.ink,low) and eq(f.hp.colour,low))
        g=card('Faceted') F.vitality.draw(g,m)
        assert(eq(g.hp.colour,low))
        assert(f.name.text:find('^! '),'the mark is there as well: a second cue')
    end)
    local t=card('Solid')
    F.vitality.ticks(t,S.resolve({healthTicks='Low',low=45}),180,0,0,10)
    assert(eq(t.healthGuides[4].colour,{1,.73,.31}),'Typical tick: as before')
    local v=S.resolve({healthTicks='Low',low=45,colorVision='Tritanopia'})
    t=card('Solid')
    F.vitality.ticks(t,v,180,0,0,10)
    assert(eq(t.healthGuides[4].colour,St.meaning('health','low',v)))
end)

test('the nameplate cast lines: interruptible, locked and running out follow the setting; unknown keeps the accent',function()
    local s={accent={.36,.86,1},bg={0,0,0},size=15}
    local function line() local p=widget() p.bg,p.progress,p.tag,p.name,p.time=widget(),widget(),widget(),widget(),widget() return p end
    local function paint(flag,v,finish)
        local p=line()
        F.warnings.paint(p,{name='Bolt',flag=flag,start=0,finish=finish or 4},0,s,v)
        return p.progress.colour,p.tag.ink
    end
    local typical=S.resolve({castUrgency=1})
    assert(eq(paint('Open',typical),{1,.78,.34}) and eq(paint('Locked',typical),s.accent) and eq(paint('Open',typical,.5),{1,.55,.35}))
    for _,vision in ipairs(VISIONS) do
        local v=S.resolve({castUrgency=1,colorVision=vision})
        local open,ink=paint('Open',v)
        assert(eq(open,St.meaning('cast','open',v)) and eq(ink,open))
        assert(eq(paint('Locked',v),St.meaning('cast','locked',v)))
        assert(eq(paint('?',v),s.accent),'unknown: no meaning, the accent')
        assert(eq(paint('Open',v,.5),St.meaning('warning','urgent',v)))
    end
end)

test('the cast bars: the running-out colour follows the setting',function()
    local function bar(textured)
        local p=widget()
        p.note,p.caption,p.progress,p.marks,p.delay=widget(),widget(),widget(),{},widget()
        p.textured,p.accent,p.lastName=textured,{.36,.86,1},true
        return p
    end
    local v=S.resolve({castCue=1,castTime='Remaining'})
    local p=bar(false) F.encounter.drawMeter(p,v,{name='Bolt',flag='Open',start=0,finish=4},3.5)
    assert(eq(p.progress.colour,{1,.46,.25}),'Typical: as before')
    p=bar(true) F.encounter.drawMeter(p,v,{name='Bolt',flag='Open',start=0,finish=4},3.5)
    assert(eq(p.progress.colour,{1,.52,.28}),'Typical textured: as before')
    v=S.resolve({castCue=1,castTime='Remaining',colorVision='Deuteranopia'})
    p=bar(false) F.encounter.drawMeter(p,v,{name='Bolt',flag='Open',start=0,finish=4},3.5)
    assert(eq(p.progress.colour,St.meaning('warning','urgent',v)))
    assert(p.note.text:find('^! '),'the mark is there as well: a second cue')
end)

test('the other call sites read F.style.meaning (raid low edge, arena diminishing returns)',function()
    local raid=read('FantasyGlassUI_Remastered/Gameplay/Raid.lua')
    assert(raid:find('meaning("health","low",nil,{1,.77,.32})',1,true))
    local opp=read('FantasyGlassUI_Remastered/Gameplay/Opponents.lua')
    assert(opp:find('meaning("warning","urgent",nil,immuneColour)',1,true)
        and opp:find('meaning("warning","caution",nil,halfColour)',1,true))
    for _,file in ipairs({'Raid','Opponents','Units','Vitality','Warnings','Encounter'}) do
        local src=read('FantasyGlassUI_Remastered/Gameplay/'..file..'.lua')
        assert(src:find('local function meaning(kind,key,v,typical) local m=F.style and F.style.meaning',1,true),file..' asks Style.lua')
    end
end)

test('the words: colorTerms in all eight languages',function()
    local words=read('FantasyGlassUI_Remastered_Locales/Languages.lua')
    assert(words:find('local colorTerms={',1,true) and words:find('for _,row in ipairs(colorTerms) do',1,true))
    local registered
    local L={api=1,version='x',text={},ui={},providers={register=function(_,_,t) registered=t end}}
    function L.T(k) return k end
    function L.try(_,_,fn,...) return pcall(fn,...) end
    _G.FantasyGlassUI17=L
    assert(loadfile('FantasyGlassUI_Remastered_Locales/Languages.lua'))('FantasyGlassUI_Remastered_Locales',L)
    _G.FantasyGlassUI17=F
    local access=read('FantasyGlassUI_Remastered_Options/Access.lua')
    local step=assert(access:match('{"Colour vision","colorVision","([^"]+)"}'))
    for _,code in ipairs({'deDE','frFR','esES','itIT','ptBR','ruRU','koKR','zhCN'}) do
        local t=assert(registered[code],code)
        for _,k in ipairs({'Colour vision','Typical','Protanopia','Deuteranopia','Tritanopia',step}) do
            assert(type(t[k])=='string' and t[k]~='',code..': '..k)
        end
        assert(t['Colour vision']~='Colour vision' and t[step]~=step,code)
    end
end)
assert(n==17,n)
