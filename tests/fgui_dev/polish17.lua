-- (17.0 in Fantasy Glass UI: card polish) 17.0's unit cards, laid out by the real Units.format, Starcut and Vitality in
-- a small stand-in for the game that records every SetPoint/SetSize: the Starcut end glint is joined to the bar's end
-- (or hidden), the party status cue sits on the name line just left of the value, the value ends where the bar ends
-- (starts where it starts on mirrored cards), and no two lines of text overlap on any card kind at text sizes 100, 150
-- and 175, every group density, with portraits on and off, with and without a power reading.
unpack=unpack or table.unpack
local n,failed=0,nil
local function test(name,fn) local ok,e=pcall(fn) if not ok then print("FAIL polish17: "..name.."\n  "..tostring(e)) failed=(failed or 0)+1 return end n=n+1; print('PASS polish17: '..name) end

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
function methods.SetPoint(t,point,rel,relPoint,x,y)
    assert(point=='TOPLEFT' and (relPoint==nil or relPoint=='TOPLEFT'),'cards place from the top left')
    t.rel,t.x,t.y=rel,x or 0,-(y or 0)
end
function methods.ClearAllPoints() end
function methods.SetAllPoints(t,p) t.all=p end
function methods.SetTexture(t,file) t.file=file return true end
function methods.SetColorTexture(t) t.file='colour' end
function methods.SetTexCoord(t,a,b,c,d) t.coord={a,b,c,d} end
function methods.SetFont(t,file,size) t.font,t.size=file,size return true end
function methods.GetFont(t) return t.font or 'Fonts\\FRIZQT__.TTF',t.size or 12,'' end
function methods.SetText(t,s) t.text=s end
function methods.GetText(t) return t.text end
function methods.SetFormattedText(t,fmt,...) t.text={fmt,...} end
function methods.SetJustifyH(t,j) t.justify=j end
function methods.SetTextColor(t,r,g,b) t.colour={r,g,b} end
-- About the width the game's font gives a plain line (a secret one has no measure).
function methods.GetStringWidth(t) if type(t.text)=='string' then return math.ceil(#t.text*(t.size or 12)*.55) end end
function methods.SetParent(t,p) t.parent=p end
function methods.GetParent(t) return t.parent end
function methods.GetFrameLevel(t) return t.level end
function methods.CreateTexture(t) return widget('Texture',t) end
function methods.CreateFontString(t) return widget('FontString',t) end
function methods.CreateMaskTexture(t) return widget('MaskTexture',t) end
function methods.AddMaskTexture() return true end
function CreateFrame(kind,_,parent) return widget(kind,parent) end
UIParent=widget('Frame')
GameFontNormal=widget('FontString')
function GetLocale() return 'enUS' end

-- The game's units: plain amounts (the secret ones are secret17.lua's).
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
F.finishUI={root='x\\'}
F.stars={trace=function() end}
for _,file in ipairs({'Client/Capabilities.lua','Configuration/Settings.lua','Presentation/Style.lua','Presentation/Type.lua','Presentation/Controls.lua',
    'Presentation/Layout.lua','Presentation/Artwork.lua','Presentation/Starcut.lua','Gameplay/Readouts.lua','Gameplay/Encounter.lua',
    'Gameplay/Vitality.lua','Gameplay/Group.lua','Gameplay/Units.lua'}) do
    assert(loadfile('FantasyGlassUI_Remastered/'..file))('FantasyGlassUI_Remastered',F)
end
local U,L=F.units,F.layout

-- The card kinds as 17.0 lays them out (Units.lua, Raid.lua, Encounter.lua links, Opponents.lua).
local function view(over)
    local v=F.settings.resolve({})
    for k,x in pairs(over or {}) do v[k]=x end
    F.current=v
    return v
end
local kinds={'player','target','party','raid','linked','boss'}
local function lay(kind,v)
    local span,height=L.dimensions(v)
    local base=L.groupMetrics(v)
    local f=U.card(UIParent)
    if kind=='player' then U.format(f,v,span,height,false)
    elseif kind=='target' then U.format(f,v,span,height,true)
    elseif kind=='party' then U.format(f,v,span,base,false,true,true,'Party')
    elseif kind=='raid' then
        local width=math.max(160,math.ceil(v.font*1.32))
        if v.raidCues then width=math.max(width,math.ceil(v.font*1.68),224) end
        U.format(f,v,width,base,false,true,v.raidCues,'Raid')
    elseif kind=='linked' then U.format(f,v,span,base,false,true)
    else U.format(f,v,v.font>=150 and 300 or 260,base,true,true) end
    return f
end
local function box(t) return {x=t.x,y=t.y,w=t.w,h=t.h,r=t.x+t.w,b=t.y+t.h} end
local function draw(f,low,effect,power)
    world.hp=low and 1200 or 8600
    world.pp=power and 40 or 0
    f.matched=effect
    U.draw(f,U.read('party1'),'party1')
end
local function dump(f,label)
    print('--',label,'w',f.w,'h',f.h,'band',f.band,'origin',f.origin,'tail',f.tail)
    for _,k in ipairs({'name','amount','low','effect','track','power','capLeft','capRight','powerLeft','powerRight','endInlay','portrait','roleIcon','detail'}) do
        local t=f[k]
        if t then print(k,t.shown and 'shown' or 'hidden',t.x,t.y,t.w,t.h,t.text and tostring(t.text) or '',t.justify or '') end
    end
end
if os.getenv('POLISH_DUMP') then
    for _,kind in ipairs(kinds) do
        for _,font in ipairs({100,150,175}) do
            local v=view({font=font,debuff='Magic'})
            local f=lay(kind,v)
            draw(f,true,'Magic',true)
            dump(f,kind..' '..font)
        end
    end
    return
end

-- Every combination the audit covers: the text sizes, the group densities, portraits on and off (and party portraits),
-- the health band heights, the finishes (the Starcut art and the flat look), roles, status lines, and a power reading.
local function each(fn)
    for _,kind in ipairs(kinds) do
        for _,font in ipairs({100,150,175}) do
            for _,density in ipairs({'Compact','Regular','Roomy'}) do
                for _,faces in ipairs({true,false}) do
                    for _,finish in ipairs({'Refined','Minimal'}) do
                        for _,band in ipairs({'Thin','Regular','Bold'}) do
                            local v=view({font=font,groupSize=density,portraits=faces,partyFaces=faces,finish=finish,barHeight=band,
                                debuff='Magic',raidCues=true})
                            fn(kind,v,kind..' font '..font..' '..density..(faces and ' portraits' or ' bare')..' '..finish..' '..band)
                        end
                    end
                end
            end
        end
    end
end
local function shown(t) return t and t.shown and t.text~=nil and t.text~='' end

test('the Starcut end glint is joined to the end of the bar (mirrored on the target) or hidden',function()
    local seen={}
    each(function(kind,v,label)
        local f=lay(kind,v)
        draw(f,false,nil,true)
        local t=f.endInlay
        if not (t and t.shown) then return end
        assert(kind=='player' or kind=='target','the glint is only on the pair: '..label)
        local cap=f.reverse and f.capLeft or f.capRight
        assert(cap and cap.shown,'the glint sits on a Starcut bar with its end caps: '..label)
        local socket=box(f.socket)
        if f.reverse then
            local start=cap.x
            assert(t.x+t.w>=start and t.x+t.w<=start+2,'the glint touches the bar\'s start (x '..t.x..' w '..t.w..' bar '..start..'): '..label)
        else
            local stop=cap.x+cap.w
            assert(t.x<=stop and t.x>=stop-2,'the glint touches the bar\'s end (x '..t.x..' bar '..stop..'): '..label)
        end
        assert(t.x>=0 and t.x+t.w<=f.w,'inside the card: '..label)
        local mid=socket.y+socket.h/2
        assert(math.abs(t.y+t.h/2-mid)<=1,'centred on the bar: '..label)
        assert(t.h<=socket.h and t.h>=10,'sized to the bar ('..t.h..' in '..socket.h..'): '..label)
        assert(t.coord,'cropped to its spark')
        assert((t.coord[1]<t.coord[2])==(not f.reverse),'mirrored on the target: '..label)
        seen[kind]=true
    end)
    assert(seen.player and seen.target,'the glint still shows on the default player and target cards')
end)

test('the party status cue sits on the name line, right of the name and left of the value, only when it has text',function()
    for _,font in ipairs({100,150,175}) do
        for _,kind in ipairs({'party','raid'}) do
            local v=view({font=font,debuff='Magic',raidCues=true})
            local f=lay(kind,v)
            local label=kind..' '..font
            local function check(cue,other)
                local n,a,c=box(f.name),box(f.amount),box(cue)
                assert(shown(cue) and not (other.shown and other.text~=''),'one cue at a time: '..label)
                assert(c.y==n.y and c.h==n.h,'on the name line (same top and height as the name): '..label)
                assert(cue.justify=='RIGHT','right aligned: '..label)
                assert(c.x>=n.r,'right of the name (name ends '..n.r..', cue starts '..c.x..'): '..label)
                assert(c.r<=a.x,'left of the value (cue ends '..c.r..', value starts '..a.x..'): '..label)
                assert((cue.size or 0)>=11 and c.h>=cue.size,'readable: '..label)
                assert(n.w>=math.min(math.ceil(f.textSize*2.5),math.floor(f.labelWidth*.35)),'the name keeps a few letters: '..label)
            end
            draw(f,true,nil,true)
            check(f.low,f.effect)
            assert(f.low.text=='Low')
            local plain={f.low.colour and f.low.colour[1],f.low.colour and f.low.colour[2]}
            draw(f,false,'Magic',true)
            check(f.effect,f.low)
            assert(f.effect.text=='Magic')
            draw(f,true,'Magic',true)
            check(f.low,f.effect)
            assert(f.low.colour and (f.low.colour[1]~=plain[1] or f.low.colour[2]~=plain[2]),'the effect tints the Low cue: '..label)
            draw(f,false,'Magic',true)
            f.matched=nil
            U.effectCue(f)   -- an aura event (or the raid's reuse path) takes the effect away without a new reading
            assert(not shown(f.low) and not f.effect.shown,'the effect cue leaves with the effect: '..label)
            draw(f,false,nil,true)
            assert(not shown(f.low) and not shown(f.effect),'no cue without text: '..label)
            local n,a=box(f.name),box(f.amount)
            assert(a.x-n.r<=6,'with no cue the name runs up to the value: '..label)
        end
    end
end)

test('the health value ends where the bar ends (starts where it starts on mirrored cards), on the name\'s line',function()
    each(function(kind,v,label)
        local f=lay(kind,v)
        draw(f,true,'Magic',true)
        local a,n=box(f.amount),box(f.name)
        local start,stop=f.origin,f.origin+f.band
        if f.insetAmount then
            -- Inside a Starcut bar thick enough for the text: held off the bar's ends by the same margin.
            assert(a.y==f.bandY,'inside the bar: '..label)
            if f.mirrorText then assert(a.x==start+6,label) else assert(a.r==stop-6,label) end
        else
            assert(a.y==n.y and a.h==n.h,'on the name line: '..label)
            if f.mirrorText then
                assert(a.x==start and f.amount.justify=='LEFT','left edge on the bar\'s start: '..label)
            else
                assert(a.r==stop and f.amount.justify=='RIGHT','right edge on the bar\'s end ('..a.r..' vs '..stop..'): '..label)
            end
        end
    end)
end)

test('no two lines of text overlap, none is cut by its own box, and all stay on the card',function()
    each(function(kind,v,label)
        v.groupDetail,v.partyPets,v.roles,v.roleArt=true,true,true,'Both'
        local f=lay(kind,v)
        for _,state in ipairs({{true,'Magic',true},{false,nil,false},{true,nil,true},{false,'Magic',true}}) do
            draw(f,state[1],state[2],state[3])
            if f.detail and f.detail.shown then f.detail:SetText('Full health') end
            if f.petRow and f.petRow.shown then f.petRow:SetText('Pet   90%   Rex') end
            local regions={}
            for _,k in ipairs({'name','amount','low','effect','detail','petRow'}) do
                local t=f[k]
                if shown(t) then regions[#regions+1]={k,box(t),t} end
            end
            if f.roleIcon and f.roleIcon.shown then regions[#regions+1]={'roleIcon',box(f.roleIcon)} end
            for i=1,#regions do
                local ka,a,ta=regions[i][1],regions[i][2],regions[i][3]
                assert(a.x>=0 and a.r<=f.w+.01 and a.y>=0 and a.b<=f.h+.01,ka..' stays on the card: '..label)
                if ta and ta.size then assert(a.h>=ta.size,ka..' box ('..a.h..') holds its '..ta.size..' text: '..label) end
                for j=i+1,#regions do
                    local kb,b=regions[j][1],regions[j][2]
                    local apart=a.r<=b.x or b.r<=a.x or a.b<=b.y or b.b<=a.y
                    assert(apart,ka..' overlaps '..kb..': '..label)
                end
            end
        end
    end)
end)

test('the status and pet lines start and end with the row\'s bar',function()
    for _,font in ipairs({100,150,175}) do
        for _,kind in ipairs({'party','raid'}) do
            local v=view({font=font,groupDetail=true,partyPets=true,portraits=false,partyFaces=false})
            local f=lay(kind,v)
            draw(f,false,nil,true)
            for _,k in ipairs({'detail','petRow'}) do
                local t=f[k]
                if t and t.shown then
                    assert(t.x==f.origin and t.x+t.w==f.origin+f.band,k..' lines up with the bar: '..kind..' '..font)
                    assert(t.x==f.name.x,k..' starts under the name: '..kind..' '..font)
                end
            end
        end
    end
end)

test('the power line follows the health bar: inset between Starcut end caps, flush in the flat look',function()
    each(function(kind,v,label)
        local f=lay(kind,v)
        draw(f,false,nil,true)
        if f.sleek then
            local hl,hr=f.capLeft.x,f.capRight.x+f.capRight.w
            local pl,pr=f.powerLeft.x,f.powerRight.x+f.powerRight.w
            assert(pl>hl and pr<hr and math.abs((pl-hl)-(hr-pr))<=.01,'nested evenly inside the health bar: '..label)
        else
            assert(f.power.x==f.origin and f.powerBand==f.band,'flush with the health bar in the flat look: '..label)
        end
    end)
end)

print("polish17: "..n.." passed")
if failed then error(failed.." polish17 test(s) failed") end
