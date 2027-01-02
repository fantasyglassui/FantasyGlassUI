-- (17.0 in Fantasy Glass UI: one type system) 17.0's text sizes and fonts come from one place, F.type (Presentation/Type.lua): named
-- steps that follow the Text size setting, one heading font and one number font for each design family (glass, fantasy,
-- celestial) shipped in FantasyGlassUI/Media under the SIL Open Font License, and the game's own locale fonts wherever a
-- shipped font lacks the client's alphabet (koKR, zhCN, zhTW always; ruRU for the Latin-only fonts). This checks:
--   every SetFont in 17.0 goes through F.type (a source scan); the steps grow with Text size and keep today's sizes at
--   100; the number fonts really have tabular (equal width) digits and each font really draws the alphabets it claims
--   (read from the .ttf files); the locales; and that the values on unit cards, cast lines and the Mythic+ timer use
--   the number font while names, headings and words do not. polish17.lua checks the card layout at 100/150/175.
unpack=unpack or table.unpack
local loadstring=loadstring or load
local n,failed=0,nil
local function test(name,fn) local ok,e=pcall(fn) if not ok then print("FAIL type17: "..name.."\n  "..tostring(e)) failed=(failed or 0)+1 return end n=n+1; print('PASS type17: '..name) end
local function read(p) local f=io.open(p,'rb') if not f then return nil end local s=f:read('*a') f:close() return s end

-- A small stand-in for the game (as polish17.lua), recording each font a text gets.
local methods={}
local function widget(kind,parent)
    local t={kind=kind,parent=parent,shown=true,w=1,h=1,x=0,y=0,level=parent and (parent.level or 0)+1 or 0}
    return setmetatable(t,{__index=function(_,k)
        local m=methods[k] or (type(k)=='string' and k:match('^%u') and function() end)
        return m
    end})
end
function methods.Show(t) t.shown=true end
function methods.Hide(t) t.shown=false end
function methods.IsShown(t) return t.shown end
function methods.IsVisible(t) return t.shown end
function methods.SetShown(t,v) t.shown=v and true or false end
function methods.SetSize(t,w,h) t.w,t.h=w,h end
function methods.SetWidth(t,w) t.w=w end
function methods.SetHeight(t,h) t.h=h end
function methods.GetWidth(t) return t.w end
function methods.GetHeight(t) return t.h end
function methods.SetPoint(t,_,rel,_,x,y) t.rel,t.x,t.y=rel,x or 0,-(y or 0) end
function methods.SetTexture(t,file) t.file=file return true end
function methods.SetFont(t,file,size,flags) t.font,t.size,t.flags=file,size,flags return true end
function methods.GetFont(t) return t.font or 'Fonts\\FRIZQT__.TTF',t.size or 12,t.flags or '' end
function methods.SetText(t,s) t.text=s end
function methods.GetText(t) return t.text end
function methods.SetFormattedText(t,fmt,...) t.text={fmt,...} end
function methods.GetStringWidth(t) if type(t.text)=='string' then return math.ceil(#t.text*(t.size or 12)*.55) end end
function methods.GetParent(t) return t.parent end
function methods.GetFrameLevel(t) return t.level end
function methods.CreateTexture(t) return widget('Texture',t) end
function methods.CreateFontString(t) return widget('FontString',t) end
function methods.CreateMaskTexture(t) return widget('MaskTexture',t) end
function methods.AddMaskTexture() return true end
function CreateFrame(kind,_,parent) return widget(kind,parent) end
UIParent=widget('Frame')
-- The game's own fonts, per client language (as the real clients name them).
local gameFonts={
    enUS={'Fonts\\FRIZQT__.TTF','Fonts\\FRIZQT__.TTF','Fonts\\ARIALN.TTF'},
    ruRU={'Fonts\\FRIZQT___CYR.TTF','Fonts\\FRIZQT___CYR.TTF','Fonts\\ARIALN.TTF'},
    koKR={'Fonts\\2002.TTF','Fonts\\2002.TTF','Fonts\\2002.TTF'},
    zhCN={'Fonts\\ARKai_T.ttf','Fonts\\ARHei.ttf','Fonts\\ARHei.ttf'},
    zhTW={'Fonts\\bLEI00D.ttf','Fonts\\bHEI01B.ttf','Fonts\\bHEI01B.ttf'},
}
local locale='enUS'
local function useLocale(code)
    locale=code
    local g=gameFonts[code] or gameFonts.enUS
    STANDARD_TEXT_FONT,UNIT_NAME_FONT=g[1],g[2]
    GameFontNormal={GetFont=function() return g[1],12,'' end}
    NumberFontNormal={GetFont=function() return g[3],12,'OUTLINE' end}
end
useLocale('enUS')
function GetLocale() return locale end
local world={hp=4100,max=10000,pp=40,ppmax=100}
UnitHealth=function() return world.hp end
UnitHealthMax=function() return world.max end
UnitPower=function() return world.pp end
UnitPowerMax=function() return world.ppmax end
function UnitName() return 'Tess' end
function UnitIsConnected() return true end
function UnitIsDeadOrGhost() return false end
function UnitExists() return true end

local F={text={},health={missing={},ready={}}}
_G.FantasyGlassUI17=F
function F.T(k) return k end
function F.finite(v) return type(v)=='number' and v==v and v>-math.huge and v<math.huge end
function F.clean(s,max) return type(s)=='string' and #s>0 and #s<=(max or 64) end
function F.copy(t) if type(t)~='table' then return t end local c={} for k,v in pairs(t) do c[k]=F.copy(v) end return c end
F.runtime={register=function() end,owners={},on=function() return true end}
F.finishUI={root='x\\',frame=function() end,control=function() end,face=function() end,mix=function(a) return a end}
F.stars={trace=function() end}
for _,file in ipairs({'Client/Capabilities.lua','Configuration/Settings.lua','Presentation/Style.lua','Presentation/Type.lua',
    'Presentation/Controls.lua','Presentation/Layout.lua','Presentation/Artwork.lua','Presentation/Starcut.lua','Gameplay/Readouts.lua','Gameplay/Encounter.lua',
    'Gameplay/Vitality.lua','Gameplay/Group.lua','Gameplay/Units.lua'}) do
    assert(loadfile('FantasyGlassUI_Remastered/'..file))('FantasyGlassUI_Remastered',F)
end
local function view(over)
    local v=F.settings.resolve({})
    for k,x in pairs(over or {}) do v[k]=x end
    F.current=v
    return v
end
view()
local T=F.type

-- The .ttf files themselves: their character map (formats 4 and 12) and each glyph's advance width.
local function u16(s,i) local a,b=s:byte(i,i+1) return a*256+b end
local function u32(s,i) local a,b,c,d=s:byte(i,i+3) return ((a*256+b)*256+c)*256+d end
local fonts={}
local function ttf(stem)
    if fonts[stem] then return fonts[stem] end
    local data=assert(read('FantasyGlassUI/Media/'..stem..'.ttf'),'the font ships with the add-on: '..stem)
    local tables={}
    for k=0,u16(data,5)-1 do
        local o=13+k*16
        tables[data:sub(o,o+3)]={off=u32(data,o+8)+1}
    end
    local c=tables.cmap.off
    local lookup
    for k=0,u16(data,c+2)-1 do
        local e=c+4+k*8
        local pid,eid,st=u16(data,e),u16(data,e+2),c+u32(data,e+4)
        local fmt=u16(data,st)
        if fmt==12 then
            local groups=u32(data,st+12)
            lookup=function(code)
                for g=0,groups-1 do
                    local o=st+16+g*12
                    local a,b=u32(data,o),u32(data,o+4)
                    if code>=a and code<=b then return u32(data,o+8)+code-a end
                end
                return 0
            end
            break
        elseif fmt==4 and pid==3 and eid==1 and not lookup then
            local seg=u16(data,st+6)/2
            local ends,starts,deltas,ranges=st+14,st+16+seg*2,st+16+seg*4,st+16+seg*6
            lookup=function(code)
                for i=0,seg-1 do
                    if u16(data,ends+i*2)>=code then
                        local first=u16(data,starts+i*2)
                        if first>code then return 0 end
                        local delta,range=u16(data,deltas+i*2),u16(data,ranges+i*2)
                        if range==0 then return (code+delta)%65536 end
                        local g=u16(data,ranges+i*2+range+2*(code-first))
                        return g==0 and 0 or (g+delta)%65536
                    end
                end
                return 0
            end
        end
    end
    assert(lookup,'a Unicode character map: '..stem)
    local metrics=u16(data,tables.hhea.off+34)
    local h=tables.hmtx.off
    local font={has=function(code) return lookup(code)~=0 end,
        advance=function(code) local g=lookup(code) if g>=metrics then g=metrics-1 end return u16(data,h+g*4) end}
    fonts[stem]=font
    return font
end
local function stem(path) return path and path:match('([^\\/]+)%.ttf$') end

test('F.type has the named steps, and at Text size 100 they keep 17.0\'s sizes of today',function()
    assert(type(T)=='table' and type(T.steps)=='table' and T.size and T.face and T.set,'F.type with steps, size, face and set')
    for _,k in ipairs({'caption','body','label','value','title','display','name','heading','figure','readout','small','lead'}) do
        assert(T.steps[k],'a step: '..k)
    end
    local v=view({font=100})
    local want={body=13,name=14,value=13,caption=12,small=13,label=14,lead=15,heading=15,readout=15,title=20,figure=20,display=29}
    for k,px in pairs(want) do assert(T.size(k,v)==px,k..' is '..px..' at 100, not '..tostring(T.size(k,v))) end
    -- The card text follows the same rule as before (the cards' layout is sized from it).
    for _,font in ipairs({100,110,125,150,175,200}) do
        local old=math.max(12,math.floor(13*font/100+.5))
        local vv=view({font=font})
        assert(T.size('body',vv)==old and T.size('value',vv)==old and T.size('name',vv)==old+1,'card text as before at '..font)
        assert(F.style.forView(vv).size==old,'the style\'s text size is the body step at '..font)
        local _,_,size=F.layout.groupMetrics(vv)
        assert(size==old,'the group rows\' text size is the body step at '..font)
    end
    assert(T.size(17,v)==17,'a number is a pinned pixel size')
    assert(T.size('value',v,{max=12})==12,'a cap')
end)

test('every step grows with the Text size setting',function()
    for k in pairs(T.steps) do
        local last
        for _,font in ipairs({100,110,125,150,175,200}) do
            local px=T.size(k,view({font=font}))
            assert(not last or px>=last,k..' never shrinks as the text grows ('..font..')')
            last=px
        end
        assert(T.size(k,view({font=200}))>T.size(k,view({font=100})),k..' is larger at 200 than at 100')
    end
    -- From a style too (previews draw with the draft's Text size, not the saved one).
    local s=F.style.forView(view({font=175}))
    view({font=100})
    assert(T.size('title',s)>T.size('title',view({font=100})),'a style carries its own Text size')
end)

test('one heading and one number font per design family, shipped under the OFL, numbers with tabular digits',function()
    for _,family in ipairs({'Glass','Fantasy','Celestial'}) do
        local set=assert(T.faces[family],'faces for '..family)
        assert(set.heading and set.number,'a heading and a number font for '..family)
        for _,file in ipairs({set.heading,set.number}) do
            assert(read('FantasyGlassUI/Media/'..file..'.ttf'),file..' ships in FantasyGlassUI/Media')
            local licence=read('FantasyGlassUI/Media/'..file:gsub('%-.*$','')..'-OFL.txt')
            assert(licence and licence:find('SIL OPEN FONT LICENSE',1,true),file..' has its OFL licence beside it')
        end
        local f=ttf(set.number)
        local w=f.advance(48)
        for d=49,57 do assert(f.advance(d)==w,set.number..': the digit '..string.char(d)..' is as wide as 0 (tabular)') end
        assert(T.tabular[set.number],set.number..' is listed as tabular')
    end
    for file in pairs(T.tabular) do
        local f=ttf(file)
        for d=49,57 do assert(f.advance(d)==f.advance(48),file..' claims tabular digits') end
    end
end)

test('each shipped font draws the whole alphabet it claims (and every letter 17.0\'s translations use)',function()
    local words=read('FantasyGlassUI_Remastered_Locales/Languages.lua')
    local latin,cyrillic={},{}
    for c in words:gmatch('[\194-\223][\128-\191]') do
        local code=(c:byte(1)%32)*64+c:byte(2)%64
        if code>=0xC0 and code<0x250 then latin[code]=true elseif code>=0x400 and code<0x500 then cyrillic[code]=true end
    end
    for code=0xC0,0xFF do if code~=0xD7 and code~=0xF7 then latin[code]=true end end
    latin[0x152],latin[0x153]=true,true
    for code=0x410,0x44F do cyrillic[code]=true end
    cyrillic[0x401],cyrillic[0x451]=true,true
    for file,scripts in pairs(T.scripts) do
        local f=ttf(file)
        assert(scripts.Latn,file..' is a Latin font')
        for code=32,126 do assert(f.has(code),file..' draws ASCII '..code) end
        for code in pairs(latin) do assert(f.has(code),string.format('%s draws U+%04X',file,code)) end
        local all=true
        for code in pairs(cyrillic) do if not f.has(code) then all=false end end
        assert(all==(scripts.Cyrl==true),file..(all and ' draws Cyrillic: list it' or ' lacks Cyrillic: it must not claim it'))
    end
end)

test('Latin clients get the design\'s fonts; koKR, zhCN and zhTW the game\'s locale fonts; ruRU the game\'s where a font is Latin only',function()
    for _,family in ipairs({'Glass','Fantasy','Celestial'}) do
        local set=T.faces[family]
        local s={family=family,typeface='Family',font=100}
        for _,code in ipairs({'enUS','enGB','deDE','frFR','esES','esMX','itIT','ptBR'}) do
            useLocale(code)
            assert(stem(T.face('heading',s))==set.heading,family..' heading in '..code)
            assert(stem(T.face('number',s))==set.number,family..' numbers in '..code)
            assert(T.face('text',s)==gameFonts.enUS[1],'words stay in the game font in '..code)
        end
        for _,code in ipairs({'koKR','zhCN','zhTW'}) do
            useLocale(code)
            local g=gameFonts[code]
            assert(T.face('heading',s)==g[1],family..' heading uses the game font in '..code)
            assert(T.face('text',s)==g[1],'words use the game font in '..code)
            assert(T.face('name',s)==g[2],'names use the game\'s unit name font in '..code)
            assert(T.face('number',s)==g[3],'numbers use the game\'s number font in '..code)
        end
        useLocale('ruRU')
        local g=gameFonts.ruRU
        for kind,file in pairs({heading=set.heading,number=set.number}) do
            if T.scripts[file].Cyrl then assert(stem(T.face(kind,s))==file,file..' draws Cyrillic: kept in ruRU')
            else assert(T.face(kind,s)==(kind=='number' and g[3] or g[1]),file..' is Latin only: the game font in ruRU') end
        end
    end
    -- Atkinson Hyperlegible is Latin only; the Game typeface is the game's fonts everywhere.
    useLocale('deDE')
    assert(stem(T.face('text',{family='Glass',typeface='Atkinson'}))=='AtkinsonHyperlegible-Regular')
    assert(T.face('number',{family='Glass',typeface='Atkinson'})==gameFonts.enUS[3],'Atkinson\'s digits are not tabular: the game\'s numbers')
    useLocale('ruRU')
    assert(T.face('text',{family='Glass',typeface='Atkinson'})==gameFonts.ruRU[1])
    useLocale('enUS')
    for _,kind in ipairs({'heading','number','text','name'}) do
        local file=T.face(kind,{family='Fantasy',typeface='Game'})
        assert(not file:find('AddOns',1,true),'Game typeface: the game\'s own font for '..kind)
    end
    assert(T.face('number',{family='Fantasy',typeface='Game'})==gameFonts.enUS[3],'Game typeface numbers: the game\'s number font')
    -- Player names come from every realm: a name takes a shipped font only when it draws Cyrillic too.
    for _,family in ipairs({'Glass','Fantasy','Celestial'}) do
        local file=stem(T.face('name',{family=family,typeface='Family'}))
        if T.scripts[T.faces[family].heading].Cyrl then assert(file==T.faces[family].heading,family..' names')
        else assert(file==nil,family..': a Latin-only heading font never draws player names') end
    end
end)

test('a shipped font the client refuses falls back to the game font',function()
    useLocale('enUS')
    local fs=widget('FontString')
    fs.SetFont=function(t,file,size,flags) if file:find('AddOns',1,true) then return false end t.font,t.size,t.flags=file,size,flags return true end
    assert(T.set(fs,'title',{family='Glass',typeface='Family',font=100})=='Game')
    assert(fs.font==gameFonts.enUS[1] and fs.size==20)
end)

-- The cards as polish17.lua lays them out.
local U,L=F.units,F.layout
local function card(kind,v)
    local span,height=L.dimensions(v)
    local base=L.groupMetrics(v)
    local f=U.card(UIParent)
    if kind=='player' then U.format(f,v,span,height,false)
    elseif kind=='party' then U.format(f,v,span,base,false,true,true,'Party')
    else U.format(f,v,v.font>=150 and 300 or 260,base,true,true) end
    world.hp=1200
    f.matched='Magic'
    U.draw(f,U.read('party1'),'party1')
    return f
end

test('unit card values (player, party, boss and arena rows) use the number font; names and cues do not',function()
    for _,design in ipairs({'Obsidian','Royal Sovereign','Astral'}) do
        for _,font in ipairs({100,150,175}) do
            for _,kind in ipairs({'player','party','boss'}) do
                local v=view({font=font,design=design,debuff='Magic'})
                local s=F.style.forView(v)
                local f=card(kind,v)
                local label=kind..' '..design..' '..font
                assert(f.amount.font==T.face('number',s),'the value in the number font: '..label..' ('..tostring(f.amount.font)..')')
                assert(f.amount.size==T.size('value',s),'the value at the value step: '..label)
                assert(f.name.font~=T.face('number',s) or T.face('number',s)==T.face('name',s),'the name is not in the number font: '..label)
                assert(f.name.size==T.size(kind=='player' and 'name' or 'body',s),'the name step: '..label)
                if f.low then assert(f.low.font==T.face('text',s) and f.low.size==T.size('body',s),'the cue is a word: '..label) end
                if f.sleek then assert(f.amount.flags=='OUTLINE' and f.name.flags=='OUTLINE','outlined over the Starcut bar: '..label) end
            end
        end
    end
    view()
end)

test('the cast line\'s time uses the number font and its spell name the body step',function()
    local v=view({font=150,design='Obsidian'})
    local s=F.style.forView(v)
    local f=card('boss',v)
    local p=F.encounter.fitCast(f,260,24,60)
    assert(p.note.font==T.face('number',s),'the cast time in the number font')
    assert(p.caption.font==T.face('text',s),'the spell name in the words font')
    assert(p.caption.size==math.min(18,T.size('body',s)) and p.note.size==math.min(15,T.size('value',s)),'sizes as before')
    view()
end)

test('the Mythic+ timer\'s clock and counts use the number font',function()
    F.client.retail=function() return true end
    assert(loadfile('FantasyGlassUI_Remastered/Gameplay/Keystone.lua'))('FantasyGlassUI_Remastered',F)
    local K=F.keystone
    local p={}
    for _,k in ipairs({'bg','edge','title','clock','marks','forces','deaths','affixes'}) do p[k]=widget('FontString') end
    p.timeBar,p.forceBar=widget('StatusBar'),widget('StatusBar')
    p.timeBar.track,p.forceBar.track=widget('Texture'),widget('Texture')
    local s=F.style.forView(view({design='Royal Sovereign'}))
    K.paint(p,s)
    assert(p.clock.font==T.face('number',s) and p.clock.size==T.size('figure',s),'the clock')
    for _,k in ipairs({'marks','forces','deaths'}) do assert(p[k].font==T.face('number',s),k) end
    assert(p.title.font==T.face('heading',s) and p.title.size==T.size('heading',s),'the dungeon name is a heading')
    assert(p.affixes.font==T.face('text',s),'the affixes are words')
end)

-- The source: 17.0's files (as its TOCs list them) and the core files that feed it.
local files={}
for _,toc in ipairs({'FantasyGlassUI_Remastered/FantasyGlassUI_Remastered.toc','FantasyGlassUI_Remastered_Options/FantasyGlassUI_Remastered_Options.toc',
    'FantasyGlassUI_Remastered_Locales/FantasyGlassUI_Remastered_Locales.toc'}) do
    local folder=toc:match('^[^/]+')
    for line in assert(read(toc),toc):gmatch('[^\r\n]+') do
        if line:match('%.lua%s*$') and not line:match('^#') then files[#files+1]=folder..'/'..line:gsub('\\','/'):gsub('%s+$','') end
    end
end
for _,f in ipairs({'FantasyGlassUI/Remaster17.lua','FantasyGlassUI/Look17.lua','FantasyGlassUI/Look17Art.lua'}) do files[#files+1]=f end

test('every 17.0 SetFont goes through F.type (no other font setting in 17.0\'s files)',function()
    -- The allow list: only the type system itself. (Edit boxes take the game's GameFontHighlight object with
    -- SetFontObject, so typed text keeps every alphabet the client has; that is not a SetFont.)
    local allowed={['FantasyGlassUI_Remastered/Presentation/Type.lua']=true}
    local bad={}
    for _,f in ipairs(files) do
        local text=assert(read(f),f)
        local inType=false
        local number=0
        for line in (text..'\n'):gmatch('([^\n]*)\n') do
            number=number+1
            if line:find('(17.0 in Fantasy Glass UI: one type system)',1,true) then inType=true end
            if line:find('(end one type system)',1,true) then inType=false end
            local code=line:gsub('%-%-.*$','')
            -- (icons that match) Look17Art puts 16.x's own saved font back when following ends: a restore, not a 17.0 font
            local restore=f=='FantasyGlassUI/Look17Art.lua' and code:find('fs.SetFont, fs, keep[1], keep[2], keep[3]',1,true)
            if code:find('[:%.]SetFont%s*[%(,]') and not (allowed[f] and inType) and not restore then bad[#bad+1]=f..':'..number..': '..line end
        end
    end
    assert(#bad==0,'SetFont outside F.type:\n'..table.concat(bad,'\n'))
end)

test('the unit cards, Mythic+ timer, tour, Move bar and cast lines name their steps (no loose pixel sizes)',function()
    local checks={
        {'FantasyGlassUI_Remastered/Gameplay/Units.lua','U%.label%b()'},
        {'FantasyGlassUI_Remastered/Gameplay/Keystone.lua','U%.label%b()'},
        {'FantasyGlassUI_Remastered/Presentation/Tour.lua','U%.label%b()'},
        {'FantasyGlassUI_Remastered_Options/Move.lua','U%.label%b()'},
    }
    for _,c in ipairs(checks) do
        local text=assert(read(c[1]))
        local seen=0
        for call in text:gmatch(c[2]) do
            seen=seen+1
            local args={}
            for a in call:sub(2,-2):gmatch('[^,]+') do args[#args+1]=a end
            local size=args[7]
            assert(size and size:match('^%s*"%l+"%s*$') and T.steps[size:match('"(%l+)"')],c[1]..': '..call..' names a step')
        end
        assert(seen>0,c[1])
    end
    local starcut=read('FantasyGlassUI_Remastered/Presentation/Starcut.lua')
    assert(not starcut:find('A%.font%(') and not starcut:find('U%.font%('),'Starcut sets card text through F.type')
    local encounter=read('FantasyGlassUI_Remastered/Gameplay/Encounter.lua')
    assert(not encounter:find('U%.font%(p%.note') and not encounter:find('U%.font%(p%.caption'),'the cast lines through F.type')
    local keystone=read('FantasyGlassUI_Remastered/Gameplay/Keystone.lua')
    assert(not keystone:find('A%.font%('),'the Mythic+ timer through F.type')
end)

print("type17: "..n.." passed")
if failed then error(failed.." type17 test(s) failed") end
