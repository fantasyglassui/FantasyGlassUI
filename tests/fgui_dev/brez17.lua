-- (17.0 in Fantasy Glass UI: group cooldowns) A small 17.0 panel, information only: the group's battle resurrections
-- (charges left in the shared encounter pool, C_Spell.GetSpellCharges(20484), and the time to the next one) and
-- whether the group's Bloodlust / Heroism is ready, running (the buff on you) or spent (Sated and its kin on you).
-- groupCooldowns: Off (default) / Dungeons and raids / Always in a group. Placed by a Move piece (groupCdDX/DY).
-- Hidden (secret) values go to SetText / SetFormattedText and the Cooldown swipe only; nothing protected is touched.
-- This loads 17.0's files in a small stand-in for the game and checks each of those.
unpack=unpack or table.unpack
local n=0
local function test(name,fn) fn(); n=n+1; print('PASS brez17: '..name) end

-- A secret: any comparison, sum, join or conversion of it is an error, as in the game.
local smt={}
local function boom() error('secret value used in arithmetic or a comparison',2) end
for _,k in ipairs({'__lt','__le','__add','__sub','__mul','__div','__mod','__pow','__unm','__concat','__len','__tostring','__call'}) do smt[k]=boom end
smt.__index=function() error('secret value indexed',2) end
local function secret(v) return setmetatable({v},smt) end
local function isSecret(v) return getmetatable(v)==smt end
local function plain(v,what) if isSecret(v) then error('a secret value reached '..what,3) end return v end
function issecretvalue(v) return isSecret(v) end

local BUILD
local function client(kind)
    BUILD=kind=='retail' and {'12.1.7','71586','Dec  2 2026',120107} or {'1.60.1','71037','Dec  2 2026',16001}
end
function GetBuildInfo() return unpack(BUILD) end
client('retail')

local combat=false
function InCombatLockdown() return combat end
local protectedCalls={}
local methods={}
local function widget(kind,parent,template)
    local t={kind=kind,parent=parent,template=template,shown=true,alpha=1,w=1,h=1,events={}}
    return setmetatable(t,{__index=function(_,k)
        return methods[k] or (type(k)=='string' and k:match('^%u') and function() end) or nil
    end})
end
function methods.Show(t) t.shown=true end
function methods.Hide(t) t.shown=false end
function methods.IsShown(t) return t.shown end
function methods.IsVisible(t) return t.shown end
function methods.SetShown(t,on) t.shown=on and true or false end
function methods.SetSize(t,w,h) t.w,t.h=plain(w,'SetSize'),plain(h,'SetSize') end
function methods.SetWidth(t,w) t.w=plain(w,'SetWidth') end
function methods.SetHeight(t,h) t.h=plain(h,'SetHeight') end
function methods.GetWidth(t) return t.w end
function methods.GetHeight(t) return t.h end
function methods.ClearAllPoints(t) t.point=nil end
function methods.SetPoint(t,point,rel,relPoint,x,y) t.point,t.rel,t.relPoint,t.x,t.y=point,rel,relPoint,plain(x,'SetPoint'),plain(y,'SetPoint') end
function methods.SetText(t,s) if type(s)=='string' or s==nil then t.text=s elseif isSecret(s) then t.text=s else t.text=tostring(s) end end
function methods.GetText(t) return t.text end
function methods.SetFormattedText(t,fmt,...) t.text={fmt,...} end
function methods.SetTextColor(t,r,g,b) t.colour={plain(r,'colour'),plain(g,'colour'),plain(b,'colour')} end
function methods.SetTexture(t,tex) t.texture=tex end
function methods.CreateTexture(t) return widget('Texture',t) end
function methods.CreateFontString(t) return widget('FontString',t) end
function methods.SetScript(t,k,fn) t[k]=fn end
function methods.RegisterEvent(t,e) t.events[e]=true end
function methods.UnregisterEvent(t,e) t.events[e]=nil end
function methods.IsProtected(t) return t.template~=nil and t.template:find('Secure')~=nil end
function methods.SetAttribute(t) protectedCalls[#protectedCalls+1]='SetAttribute' end
-- The game's Cooldown swipe: takes hidden values as they are.
function methods.SetCooldown(t,start,duration) t.cd={'start',start,duration} t.shown=true end
function methods.SetCooldownFromDurationObject(t,obj) t.cd={'object',obj} t.shown=true end
function methods.SetCooldownFromExpirationTime(t,e,d) t.cd={'expires',e,d} t.shown=true end
function methods.SetHideCountdownNumbers(t,on) t.hideNumbers=on end
function methods.Clear(t) t.cd=nil end
local made={}
function CreateFrame(kind,name,parent,template)
    if template and template:find('Secure') then protectedCalls[#protectedCalls+1]='secure '..template end
    local f=widget(kind,parent,template) made[#made+1]=f if name then _G[name]=f end return f
end
UIParent=widget('Frame')
UIParent.w,UIParent.h=1920,1080
local clock=1000
function GetTime() return clock end

-- The game's data: the instance, the group, the shared battle res pool and the auras on you.
local where={inside=false,kind='none'}
function IsInInstance() return where.inside,where.kind end
local grouped=false
function IsInGroup() return grouped end
local pool=nil                                                 -- C_Spell.GetSpellCharges(20484)
local durationObject={kind='duration'}
local chargeCalls=0
C_Spell={
    GetSpellCharges=function(id) chargeCalls=chargeCalls+1 if id==20484 then return pool end end,
    GetSpellChargeDuration=function(id) if id==20484 and pool then return durationObject end end,
    GetSpellTexture=function(id) return 'icon'..id end,
}
local auras={}                                                 -- [spellID]=aura data
local auraCalls=0
C_UnitAuras={
    GetPlayerAuraBySpellID=function(id) auraCalls=auraCalls+1 return auras[id] end,
    GetAuraDuration=function(unit,inst) if unit=='player' then return {kind='aura duration',id=inst} end end,
}

-- 17.0's own files, and a small stand-in for the rest of it (its runtime keeps the listeners here).
local F={text={},health={missing={},ready={}},providers={providers={}},api=1}
_G.FantasyGlassUI17=F
function F.T(k) return k end
function F.finite(v) return type(v)=='number' and v==v and v>-math.huge and v<math.huge end
function F.clean(s,max) return type(s)=='string' and #s>0 and #s<=(max or 64) end
function F.copy(t) if type(t)~='table' then return t end local c={} for k,v in pairs(t) do c[k]=F.copy(v) end return c end
function F.try(_,_,fn,...) local r={pcall(fn,...)} if not r[1] then error(r[2],0) end return unpack(r) end
function F.say() end
local owners,listeners={},{}
F.runtime={owners=owners,combatReady=function() return true end}
function F.runtime.register(name,spec) local o={name=name,spec=spec} owners[name]=o return o end
function F.runtime.on(o,ev,fn) listeners[ev]=listeners[ev] or {} listeners[ev][o.name]=fn return true end
function F.runtime.schedule(_,_,_,fn) fn() return true end
function F.runtime.cancel() end
function F.runtime.emit() end
local tickers={}
function F.runtime.every(name,sec,fn) tickers[name]={every=sec,fn=fn,waited=0} return true end
function F.runtime.quiet(name) local had=tickers[name]~=nil tickers[name]=nil return had end
local function tick(name,dt)
    local t=tickers[name]
    if t then t.waited=t.waited+dt if t.waited>=t.every then local w=t.waited t.waited=0 t.fn(w) end end
end
local function fire(ev,...) for _,fn in pairs(listeners[ev] or {}) do fn(ev,...) end end
local function reconcile()
    for _,o in pairs(owners) do
        local want=o.spec.wanted()
        if want and not o.active then
            o.active=true o.spec.start(o)
        elseif not want and o.active then
            o.active=false
            for _,l in pairs(listeners) do l[o.name]=nil end
            o.spec.stop(o)
        end
    end
end
F.art={font=function() end}
local style={size=15,bg={0,0,0},accent={.3,.8,.9},secondary={.4,.5,.9},light={1,1,1},title={1,1,.9},muted={.6,.6,.6},button={.1,.1,.1}}
F.style={forView=function() return style end,finish=function() end}
for _,file in ipairs({'Client/Capabilities.lua','Configuration/Settings.lua','Presentation/Type.lua','Presentation/Controls.lua',
    'Presentation/Layout.lua','Gameplay/GroupCooldowns.lua'}) do
    assert(loadfile('FantasyGlassUI/Remastered/'..file))('FantasyGlassUI',F)
end
F.client.transitions=true
local S=F.settings
F.current=S.resolve({})
local v=F.current
local G=assert(F.groupCd,'F.groupCd loads')
local function panel() return G.panel end
local function shownNow() return G.panel~=nil and G.panel.shown end

test('groupCooldowns: Off by default, three choices, optional, in Field; its Move offsets are placement shifts',function()
    local d=S.fields.groupCooldowns
    assert(d and d.default=='Off' and d.group=='Field' and d.optional,'Off, Field, optional')
    assert(d.choices[1]=='Off' and d.choices[2]=='Dungeons and raids' and d.choices[3]=='Always in a group')
    assert(type(d.foreverNote)=='string' and #d.foreverNote>0,'a short reason for WoW: Forever')
    for _,k in ipairs({'groupCdDX','groupCdDY'}) do
        assert(S.fields[k] and S.fields[k].default==0 and S.fields[k].optional and S.placementShift[k],k)
        assert(S.valid(k,150) and not S.valid(k,5000),k..' validated as an offset')
    end
    assert(S.resolve({}).groupCooldowns=='Off','a saved record without it reads Off')
end)
test('off: nothing starts and nothing shows, even in a raid',function()
    where.inside,where.kind=true,'raid'
    reconcile()
    assert(not owners.GroupCooldowns.active,'not started while Off')
    fire('PLAYER_ENTERING_WORLD')
    assert(not shownNow())
    where.inside,where.kind=false,'none'
end)
test('on (Dungeons and raids): shown in a dungeon and a raid, not in the open world nor in an arena',function()
    v.groupCooldowns='Dungeons and raids'
    reconcile()
    assert(owners.GroupCooldowns.active)
    assert(not shownNow(),'open world: hidden')
    grouped=true fire('GROUP_ROSTER_UPDATE')
    assert(not shownNow(),'a group in the open world: hidden in this mode')
    where.inside,where.kind=true,'party' fire('PLAYER_ENTERING_WORLD')
    assert(shownNow(),'a dungeon')
    assert(tickers.GroupCooldowns,'the countdown ticker runs while shown')
    where.kind='raid' fire('PLAYER_ENTERING_WORLD')
    assert(shownNow(),'a raid')
    where.kind='arena' fire('PLAYER_ENTERING_WORLD')
    assert(not shownNow(),'an arena: hidden')
    assert(not tickers.GroupCooldowns,'no ticker while hidden')
end)
test('on (Always in a group): also shown in a group outside, hidden solo outside',function()
    v.groupCooldowns='Always in a group'
    where.inside,where.kind=false,'none'
    fire('@settings')
    assert(shownNow(),'grouped in the open world')
    grouped=false fire('GROUP_ROSTER_UPDATE')
    assert(not shownNow(),'solo outside')
    where.inside,where.kind=true,'party' fire('PLAYER_ENTERING_WORLD')
    assert(shownNow(),'a dungeon solo still shows')
    grouped=true
end)
test('battle res from readable values: charges and the time to the next one',function()
    pool={currentCharges=2,maxCharges=5,cooldownStartTime=900,cooldownDuration=600,chargeModRate=1,isActive=true}
    fire('ENCOUNTER_START',1,'Boss',16,20)
    local p=panel()
    assert(p.brez.row.shown,'the battle res row shows on retail')
    assert(p.brez.name.text=='Battle res',tostring(p.brez.name.text))
    assert(p.brez.value.text=='2   next 8:20',tostring(p.brez.value.text))
    assert(p.brez.cd.cd and p.brez.cd.cd[1]=='start' and p.brez.cd.cd[2]==900 and p.brez.cd.cd[3]==600,'the swipe too')
    assert(p.brez.cd.hideNumbers==true,'readable: our text carries the time')
    clock=clock+100
    tick('GroupCooldowns',1)
    assert(p.brez.value.text=='2   next 6:40',tostring(p.brez.value.text))
    pool={currentCharges=5,maxCharges=5,cooldownStartTime=0,cooldownDuration=600,chargeModRate=1,isActive=false}
    fire('SPELL_UPDATE_CHARGES')
    assert(p.brez.value.text=='5',tostring(p.brez.value.text))
    pool={currentCharges=0,maxCharges=1,cooldownStartTime=1000,cooldownDuration=600,chargeModRate=1,isActive=true}
    fire('SPELL_UPDATE_CHARGES')
    assert(p.brez.value.text=='0   next 8:20',tostring(p.brez.value.text))
    assert(G.state.brez.none==true,'none left: marked for its colour')
end)
test('battle res outside an encounter (no shared pool): a dash, no swipe',function()
    pool=nil
    fire('ENCOUNTER_END',1,'Boss',16,20,1)
    local p=panel()
    assert(p.brez.value.text=='--',tostring(p.brez.value.text))
    assert(p.brez.cd.cd==nil,'no swipe')
end)
test('battle res with hidden (secret) values: passed through, never worked with',function()
    combat=true
    pool={currentCharges=secret(1),maxCharges=3,cooldownStartTime=secret(950),cooldownDuration=secret(600),chargeModRate=secret(1),isActive=true}
    fire('SPELL_UPDATE_CHARGES')
    local p=panel()
    assert(type(p.brez.value.text)=='table' and p.brez.value.text[1]=='%d' and p.brez.value.text[2]==pool.currentCharges,'the game writes the count')
    assert(p.brez.cd.cd[1]=='object' and p.brez.cd.cd[2]==durationObject,'the swipe from the game\'s duration')
    assert(p.brez.cd.hideNumbers==false,'the game\'s countdown numbers carry the time')
    assert(G.state.brez.left==nil and G.state.brez.none==nil,'no "next" or "none" from hidden values')
    clock=clock+1 tick('GroupCooldowns',1)
    -- the whole table hidden
    pool=secret({})
    fire('SPELL_UPDATE_CHARGES')
    assert(p.brez.cd.cd[1]=='object','still the game\'s swipe')
    combat=false
end)
test('lust ready: none of the Exhaustion kind on you',function()
    pool=nil
    auras={}
    fire('UNIT_AURA','player',{isFullUpdate=true})
    local p=panel()
    assert(p.lust.name.text=='Bloodlust / Heroism',tostring(p.lust.name.text))
    assert(p.lust.value.text=='Ready',tostring(p.lust.value.text))
    assert(G.state.lust.state=='ready')
    assert(p.lust.cd.cd==nil)
end)
test('lust running: the buff, its own name and the time left',function()
    auras[80353]={name='Time Warp',spellId=80353,auraInstanceID=41,expirationTime=clock+32,duration=40}
    auras[80354]={name='Temporal Displacement',spellId=80354,auraInstanceID=42,expirationTime=clock+600,duration=600}
    fire('UNIT_AURA','player',{addedAuras={auras[80353],auras[80354]}})
    local p=panel()
    assert(G.state.lust.state=='running')
    assert(p.lust.name.text=='Time Warp',tostring(p.lust.name.text))
    assert(p.lust.value.text=='Running 0:32',tostring(p.lust.value.text))
    clock=clock+2 tick('GroupCooldowns',1)
    assert(p.lust.value.text=='Running 0:30',tostring(p.lust.value.text))
end)
test('lust spent: Sated (and kin) with the time until the group can lust again',function()
    auras[80353]=nil
    fire('UNIT_AURA','player',{removedAuraInstanceIDs={41}})
    local p=panel()
    assert(G.state.lust.state=='sated')
    assert(p.lust.name.text=='Bloodlust / Heroism')
    assert(p.lust.value.text=='Sated 9:58',tostring(p.lust.value.text))
    assert(not G.state.lust.soon)
    auras={[57724]={name='Sated',spellId=57724,auraInstanceID=50,expirationTime=clock+45,duration=600}}
    fire('UNIT_AURA','player',{isFullUpdate=true})
    assert(p.lust.value.text=='Sated 0:45' and G.state.lust.soon,'soon, from a readable time')
    for _,id in ipairs({57723,264689,390435}) do
        auras={[id]={spellId=id,auraInstanceID=60,expirationTime=clock+300,duration=600}}
        fire('UNIT_AURA','player',{isFullUpdate=true})
        assert(G.state.lust.state=='sated',id)
    end
    for _,id in ipairs({2825,32182,264667,390386}) do
        auras={[id]={spellId=id,auraInstanceID=61,expirationTime=clock+30,duration=40}}
        fire('UNIT_AURA','player',{isFullUpdate=true})
        assert(G.state.lust.state=='running',id)
    end
end)
test('lust with hidden (secret) time: the state in words, the time by the swipe, no "soon"',function()
    combat=true
    auras={[57724]={name=secret('Sated'),spellId=57724,auraInstanceID=70,expirationTime=secret(clock+30),duration=secret(600)}}
    fire('UNIT_AURA','player',{isFullUpdate=true})
    local p=panel()
    assert(p.lust.value.text=='Sated',tostring(p.lust.value.text))
    assert(p.lust.cd.cd[1]=='object' and p.lust.cd.cd[2].id==70,'the game\'s aura duration to the swipe')
    assert(p.lust.cd.hideNumbers==false)
    assert(not G.state.lust.soon and G.state.lust.left==nil)
    auras={[2825]={name=secret('Bloodlust'),spellId=2825,auraInstanceID=secret(71),expirationTime=secret(clock+30),duration=secret(40)}}
    fire('UNIT_AURA','player',{isFullUpdate=true})
    assert(G.state.lust.state=='running')
    assert(type(p.lust.name.text)=='table' and p.lust.name.text[2]==auras[2825].name,'the game writes its name')
    assert(p.lust.cd.cd[1]=='expires','a hidden aura id: the swipe from its hidden times')
    auras={[2825]=secret({})}
    fire('UNIT_AURA','player',{isFullUpdate=true})
    assert(G.state.lust.state=='running' and p.lust.value.text=='Running','a hidden aura: still running')
    combat=false
    auras={}
    fire('UNIT_AURA','player',{isFullUpdate=true})
end)
test('UNIT_AURA filtered by its update info: unrelated changes read nothing',function()
    local before=auraCalls
    fire('UNIT_AURA','target',{isFullUpdate=true})
    assert(auraCalls==before,'another unit')
    fire('UNIT_AURA','player',{addedAuras={{spellId=1459,auraInstanceID=90}}})
    assert(auraCalls==before,'an unrelated aura added')
    fire('UNIT_AURA','player',{updatedAuraInstanceIDs={90},removedAuraInstanceIDs={91}})
    assert(auraCalls==before,'unrelated ids updated and removed')
    fire('UNIT_AURA','player',{addedAuras={{spellId=57724,auraInstanceID=92}}})
    assert(auraCalls>before,'a Sated added: read')
    before=auraCalls
    fire('UNIT_AURA','player',{addedAuras={{spellId=secret(1),auraInstanceID=93}}})
    assert(auraCalls>before,'a hidden spell id: read (cannot tell)')
    before=auraCalls
    fire('UNIT_AURA','player')
    assert(auraCalls>before,'no update info: read')
end)
test('Move: groupCdDX/DY move the panel, held on the screen',function()
    local x0,y0=G.spot(S.resolve({}),1920,1080)
    local x1,y1=G.spot(S.resolve({groupCdDX=-100,groupCdDY=50}),1920,1080)
    assert(x1==x0-100 and y1==y0-50,'left 100, down 50')
    local x2,y2=G.spot(S.resolve({groupCdDX=2000,groupCdDY=2000}),1920,1080)
    assert(x2==0 and -y2+G.size[2]<=1080,'held on the screen')
    v.groupCdDX,v.groupCdDY=-100,50
    fire('@settings')
    local p=panel()
    assert(p.point=='TOPRIGHT' and p.rel==UIParent and p.x==x1 and p.y==y1,'placed by the offsets')
    v.groupCdDX,v.groupCdDY=0,0
    fire('@settings')
    assert(p.x==x0 and p.y==y0)
end)
test('Move piece: listed, drawn where the panel stands, with a sample',function()
    local src=assert(io.open('FantasyGlassUI_Options/Remastered/Move.lua')):read('*a')
    assert(src:find('key="groupCd",label="Battle res and Bloodlust",x="groupCdDX",y="groupCdDY"',1,true),'in Move\'s pieces')
    local menu=assert(io.open('FantasyGlassUI_Options/Remastered/Menu.lua')):read('*a')
    assert(menu:find('join%("Field","Activity","groupCooldowns"%)'),'in Field > Activity')
    assert(menu:find('join%("Layout","Placement","groupCdDX groupCdDY"%)'),'its offsets in Placement')
    F.saved=S.resolve({})
    F.preview=F.preview or {watch=function() end,draw=function() end}
    assert(loadfile('FantasyGlassUI_Options/Remastered/Move.lua'))('FantasyGlassUI_Options',F)
    local M=assert(F.moveMode)
    assert(M.byKey.groupCd and M.keys.groupCdDX and M.keys.groupCdDY)
    local vals=S.resolve({hud=false,raid=false,bossFrames=false,arenaFrames=false,groupCooldowns='Dungeons and raids',groupCdDX=-100,groupCdDY=50})
    local out=M.places(vals,1920,1080)
    local gx,gy=G.spot(vals,1920,1080)
    assert(out.groupCd and out.groupCd.x==1920+gx-G.size[1] and out.groupCd.y==-gy and out.groupCd.h==G.height(),'the handle over the panel')
    assert(out.groupCd.samples and out.groupCd.samples[1].kind=='panel')
    assert(not M.places(S.resolve({hud=false,raid=false,bossFrames=false,arenaFrames=false}),1920,1080).groupCd,'no handle while Off')
end)
test('WoW: Forever: no shared battle res pool, so that row is left out; the lust row still works',function()
    client('forever')
    G.hide() G.panel=nil
    pool={currentCharges=1,maxCharges=1,cooldownStartTime=0,cooldownDuration=0,chargeModRate=1,isActive=false}
    local before=chargeCalls
    fire('PLAYER_ENTERING_WORLD')
    local p=panel()
    assert(p and p.shown,'shown')
    assert(not p.brez.row.shown,'no battle res row on Forever')
    assert(chargeCalls==before,'the pool is not even asked for')
    assert(p.lust.row.y==p.brez.row.y,'the lust row moves up')
    assert(p.h<G.size[2] and G.height()==p.h,'a shorter panel (and its Move handle)')
    assert(p.lust.value.text=='Ready')
    local hub=assert(io.open('FantasyGlassUI_Options/Remastered/Hub.lua')):read('*a')
    assert(hub:find('def.foreverNote',1,true),'the studio shows the reason on Forever')
    client('retail')
end)
test('the setting turned Off: hidden, the ticker stops, events go',function()
    v.groupCooldowns='Off'
    reconcile()
    assert(not owners.GroupCooldowns.active and not shownNow() and not tickers.GroupCooldowns)
    fire('PLAYER_ENTERING_WORLD')
    assert(not shownNow())
end)
test('nothing protected touched: no secure frames, no attributes, no mouse; never presses anything',function()
    assert(#protectedCalls==0,table.concat(protectedCalls,','))
    local src=assert(io.open('FantasyGlassUI/Remastered/Gameplay/GroupCooldowns.lua')):read('*a')
    for _,bad in ipairs({'Secure','SetAttribute','CastSpell','UseAction','SendChatMessage','SendAddonMessage','RunMacro','ReloadUI'}) do
        assert(not src:find(bad,1,true),bad)
    end
    assert(src:find('EnableMouse(false)',1,true),'the panel lets clicks through')
    local toc=assert(io.open('FantasyGlassUI/FantasyGlassUI.toc')):read('*a')
    assert(toc:find('Remastered\\Gameplay\\GroupCooldowns.lua',1,true),'in the core\'s file list')
end)
assert(n==17,n)
