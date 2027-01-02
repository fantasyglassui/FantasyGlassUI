-- (17.0 retail: Mythic+ timer and Edit Mode) Two parts for retail World of Warcraft only. keystoneTimer: during a Mythic+
-- keystone run, a small 17.0 panel with the dungeon and key level, the time against the +1/+2/+3 marks (the map's time
-- limit, +2 at 80 %, +3 at 60 %), enemy forces, deaths and what they cost, and the affixes. editModeFollow: retail's Edit
-- Mode opening opens 17.0's own placement (/fgui move) and its closing closes it, applied after Edit Mode's Save,
-- otherwise kept as a draft in 17.0's Review. On WoW: Forever both load and do nothing. Hidden (secret) values go to
-- SetText / StatusBar only, and nothing protected is touched in a fight.
unpack=unpack or table.unpack
local n=0
local function test(name,fn) fn(); n=n+1; print('PASS retailx17: '..name) end

-- A secret: any comparison, sum, join or conversion of it is an error, as in the game.
local smt={}
local function boom() error('secret value used in arithmetic or a comparison',2) end
for _,k in ipairs({'__lt','__le','__add','__sub','__mul','__div','__mod','__pow','__unm','__concat','__len','__tostring','__call'}) do smt[k]=boom end
smt.__index=function() error('secret value indexed',2) end
local function secret(v) return setmetatable({v},smt) end
local function isSecret(v) return getmetatable(v)==smt end
local function plain(v,what) if isSecret(v) then error('a secret value reached '..what,3) end return v end
function issecretvalue(v) return isSecret(v) end

-- The client: WoW: Forever or retail.
local BUILD
local function client(kind)
    BUILD=kind=='retail' and {'12.1.7','71586','Dec  2 2026',120107} or {'1.60.1','71037','Dec  2 2026',16001}
end
function GetBuildInfo() return unpack(BUILD) end
client('forever')

local combat=false
function InCombatLockdown() return combat end
local touched={}                                              -- (game frames changed in a fight)
local methods={}
local function widget(kind,parent)
    local t={kind=kind,parent=parent,shown=true,alpha=1,w=1,h=1,events={}}
    return setmetatable(t,{__index=function(_,k)
        return methods[k] or (type(k)=='string' and k:match('^%u') and function() end) or nil
    end})
end
function methods.Show(t) t.shown=true end
function methods.Hide(t) t.shown=false end
function methods.IsShown(t) return t.shown end
function methods.IsVisible(t) return t.shown end
function methods.SetSize(t,w,h) t.w,t.h=plain(w,'SetSize'),plain(h,'SetSize') end
function methods.SetWidth(t,w) t.w=plain(w,'SetWidth') end
function methods.SetHeight(t,h) t.h=plain(h,'SetHeight') end
function methods.GetWidth(t) return t.w end
function methods.GetHeight(t) return t.h end
function methods.SetPoint(t,point,rel,relPoint,x,y) t.point,t.rel,t.relPoint,t.x,t.y=point,rel,relPoint,plain(x,'SetPoint'),plain(y,'SetPoint') end
function methods.SetText(t,s) if type(s)=='string' or s==nil then t.text=s elseif isSecret(s) then t.text=s else t.text=tostring(s) end end
function methods.GetText(t) return t.text end
function methods.SetFormattedText(t,fmt,...) t.text={fmt,...} end
function methods.SetTextColor(t,r,g,b) t.colour={plain(r,'colour'),plain(g,'colour'),plain(b,'colour')} end
function methods.CreateTexture(t) return widget('Texture',t) end
function methods.CreateFontString(t) return widget('FontString',t) end
function methods.SetMinMaxValues(t,a,b) if t.kind~='StatusBar' then error('not a bar') end t.min,t.max=a,b end
function methods.SetValue(t,v) if t.kind~='StatusBar' then error('not a bar') end t.value=v end
function methods.SetScript(t,k,fn) t[k]=fn end
function methods.RegisterEvent(t,e) t.events[e]=true end
function methods.UnregisterEvent(t,e) t.events[e]=nil end
function methods.SetAlpha(t,a) if t.game and combat then touched[#touched+1]='SetAlpha' end t.alpha=a end
function methods.GetAlpha(t) return t.alpha end
function methods.IsProtected() return false end
function CreateFrame(kind,name,parent) local f=widget(kind,parent) if name then _G[name]=f end return f end
UIParent=widget('Frame')
UIParent.w,UIParent.h=1920,1080
local clock=1000
function GetTime() return clock end

-- 17.0's own files, and a small stand-in for the rest of it (its runtime keeps the listeners here).
local F={text={},health={missing={},ready={}},providers={providers={}}}
_G.FantasyGlassUI17=F
function F.T(k) return k end
function F.finite(v) return type(v)=='number' and v==v and v>-math.huge and v<math.huge end
function F.clean(s,max) return type(s)=='string' and #s>0 and #s<=(max or 64) end
function F.try(_,_,fn,...) local r={pcall(fn,...)} if not r[1] then error(r[2],0) end return unpack(r) end
function F.say() end
local owners,listeners={},{}
F.runtime={owners=owners,combatReady=function() return true end}
function F.runtime.register(name,spec) local o={name=name,spec=spec} owners[name]=o return o end
function F.runtime.on(o,ev,fn) listeners[ev]=listeners[ev] or {} listeners[ev][o.name]=fn return true end
function F.runtime.schedule(_,_,_,fn) fn() return true end
function F.runtime.cancel() end
function F.runtime.emit() end
-- (17.0 speed) the runtime's shared ticker: R.every(name, seconds, fn) / R.quiet(name)
local tickers={}
function F.runtime.every(name,sec,fn) tickers[name]={every=sec,fn=fn,waited=0} return true end
function F.runtime.quiet(name) local had=tickers[name]~=nil tickers[name]=nil return had end
local function tick(name,dt)
    local t=tickers[name]
    if t then t.waited=t.waited+dt if t.waited>=t.every then local w=t.waited t.waited=0 t.fn(w) end end
end
local function fire(ev,...) for _,fn in pairs(listeners[ev] or {}) do fn(ev,...) end end
-- 17.0's runtime starts an owner while it is wanted and stops it when it is not.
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
local style={size=15,bg={0,0,0},accent={.3,.8,.9},secondary={.4,.5,.9},light={1,1,1},title={1,1,.9},muted={.6,.6,.6}}
F.style={forView=function() return style end}
local moves={}
F.dispatch=function(cmd) moves[#moves+1]=cmd end
for _,file in ipairs({'Client/Capabilities.lua','Configuration/Settings.lua','Presentation/Type.lua','Presentation/Controls.lua',
    'Gameplay/Keystone.lua','Integration/EditMode.lua'}) do
    assert(loadfile('FantasyGlassUI_Remastered/'..file))('FantasyGlassUI_Remastered',F)
end
F.client.transitions=true
F.current=F.settings.resolve({})
local v=F.current
local K,E=F.keystone,F.editFollow
assert(K and E,'both parts load')

-- The game's Mythic+ run, all plain (readable) to start with.
local run={map=375,name='Mists of Tirna Scithe',limit=1800,level=12,affixes={9,10},elapsed=300,deaths=2,lost=10,forces=42.5}
local affixNames={[9]='Tyrannical',[10]='Fortified'}
Enum={WorldElapsedTimerTypes={ChallengeMode=1,ProvingGround=2}}
C_ChallengeMode={
    GetActiveChallengeMapID=function() return run.map end,
    GetMapUIInfo=function(id) if id==run.map then return run.name,id,run.limit,1,2,99 end end,
    GetActiveKeystoneInfo=function() return run.level,run.affixes,true end,
    GetDeathCount=function() return run.deaths,run.lost end,
    GetAffixInfo=function(id) return affixNames[id],'',123 end,
}
function GetWorldElapsedTimers() return 7 end
function GetWorldElapsedTime(id) if id==7 and run.elapsed~=nil then return 0,run.elapsed,1 end return 0,0,0 end
C_ScenarioInfo={
    GetScenarioStepInfo=function() return {numCriteria=2} end,
    GetCriteriaInfo=function(i)
        if i==1 then return {description='Boss',quantity=0,totalQuantity=1,isWeightedProgress=false} end
        return {description='Enemy Forces',quantity=run.forces,totalQuantity=100,isWeightedProgress=true}
    end,
}
-- The game's own timer block, in its quest list.
local block=widget('Frame') block.game=true
ScenarioObjectiveTracker={ChallengeModeBlock=block}
-- Retail's Edit Mode and its callbacks.
local callbacks={}
EventRegistry={
    RegisterCallback=function(_,ev,fn,owner) callbacks[ev]=callbacks[ev] or {} callbacks[ev][owner]=fn end,
    UnregisterCallback=function(_,ev,owner) if callbacks[ev] then callbacks[ev][owner]=nil end end,
}
local function trigger(ev,...) for owner,fn in pairs(callbacks[ev] or {}) do fn(owner,...) end end
local function registered() local c=0 for _,l in pairs(callbacks) do for _ in pairs(l) do c=c+1 end end return c end
local hub={moving=false,ended={}}
function hub.placing() return hub.moving end
function hub.endMove(apply) hub.ended[#hub.ended+1]=apply==true and 'apply' or 'review' hub.moving=false return true end
F.dispatch=function(cmd) moves[#moves+1]=cmd if cmd=='move' then hub.moving=true end end
F.providers.providers.Options=hub

local function panel() return K.panel end

test('two settings, off by default, marked retail only; a saved record without them still reads',function()
    for _,k in ipairs({'keystoneTimer','editModeFollow'}) do
        local d=F.settings.fields[k]
        assert(d and d.default==false and d.choices[1]==false and d.choices[2]==true,k)
        assert(d.optional and d.retail,k..': optional and retail only')
    end
    assert(F.settings.fields.keystoneTimer.group=='Field' and F.settings.fields.editModeFollow.group=='Layout')
end)
test('WoW: Forever: both load and do nothing, even switched on',function()
    v.keystoneTimer,v.editModeFollow=true,true
    reconcile()
    assert(not owners.Keystone.active and not owners.EditModeFollow.active,'never started on Forever')
    fire('CHALLENGE_MODE_START')
    trigger('EditMode.Enter')
    assert(not panel() or not panel().shown,'no timer')
    assert(#moves==0 and registered()==0,'no Edit Mode callbacks, no placement')
    assert(block.alpha==1,'the game\'s own block untouched')
    v.keystoneTimer,v.editModeFollow=false,false
end)
client('retail')
test('retail with the settings off: nothing happens',function()
    reconcile()
    assert(not owners.Keystone.active and not owners.EditModeFollow.active)
    fire('CHALLENGE_MODE_START')
    trigger('EditMode.Enter') trigger('EditMode.Exit')
    assert(not panel() or not panel().shown)
    assert(#moves==0 and registered()==0)
end)
test('a keystone run starts: the panel shows the dungeon, level, time and the +3/+2/+1 marks',function()
    v.keystoneTimer=true
    reconcile()
    assert(owners.Keystone.active)
    fire('CHALLENGE_MODE_START',run.map)
    local p=panel()
    assert(p and p.shown,'shown')
    assert(p.title.text=='Mists of Tirna Scithe   +12',tostring(p.title.text))
    assert(p.clock.text=='05:00  /  30:00',tostring(p.clock.text))
    local marks=K.state.marks
    assert(marks[1].plus==3 and marks[1].at==1080 and marks[2].plus==2 and marks[2].at==1440 and marks[3].plus==1 and marks[3].at==1800)
    assert(p.marks.text=='+3  13:00    +2  19:00    +1  25:00',tostring(p.marks.text))
    assert(p.timeBar.kind=='StatusBar' and p.timeBar.max==1800 and p.timeBar.value==300)
    assert(p.forces.text=='Enemy forces   42.5%',tostring(p.forces.text))
    assert(p.forceBar.value==42.5 and p.forceBar.max==100)
    assert(p.affixes.text=='Tyrannical  ·  Fortified',tostring(p.affixes.text))
    assert(p.point=='TOPRIGHT' and p.rel==UIParent,'near the quest list')
end)
test('deaths and the time they cost',function()
    local p=panel()
    assert(p.deaths.text=='Deaths 2   -10 s',tostring(p.deaths.text))
    run.deaths,run.lost=3,15
    fire('CHALLENGE_MODE_DEATH_COUNT_UPDATED')
    assert(p.deaths.text=='Deaths 3   -15 s',tostring(p.deaths.text))
end)
test('time moves on; a passed mark is shown as passed; forces update',function()
    local p=panel()
    run.elapsed=1200 clock=clock+1
    tick('Keystone',1)
    assert(p.clock.text=='20:00  /  30:00',tostring(p.clock.text))
    assert(p.marks.text=='+3  --:--    +2  04:00    +1  10:00',tostring(p.marks.text))
    run.forces=100
    fire('SCENARIO_CRITERIA_UPDATE')
    assert(p.forces.text=='Enemy forces   100.0%')
end)
test('the game\'s own timer block is put away while ours shows, out of combat',function()
    assert(block.alpha==0,'faded out')
end)
test('hidden (secret) time and forces: to SetText and the StatusBar only, no marks',function()
    local p=panel()
    combat=true
    run.elapsed,run.limit,run.forces=secret(600),secret(1800),secret(50)
    fire('SCENARIO_CRITERIA_UPDATE')
    assert(p.shown)
    assert(p.timeBar.value==run.elapsed and p.timeBar.max==run.limit,'the bar takes them as they are')
    assert(type(p.clock.text)=='table' and p.clock.text[2]==run.elapsed,'the game writes the time')
    assert(p.marks.text=='' and K.state.marks==nil,'no marks from hidden values')
    assert(p.forceBar.value==run.forces and type(p.forces.text)=='table' and p.forces.text[3]==run.forces)
    tick('Keystone',1)
    run.level,run.deaths,run.name=secret(12),secret(1),secret('Hidden')
    fire('CHALLENGE_MODE_DEATH_COUNT_UPDATED')
    assert(type(p.deaths.text)=='table' and type(p.title.text)=='table')
    assert(#touched==0,'nothing of the game\'s touched in a fight')
    combat=false
    run.elapsed,run.limit,run.forces,run.level,run.deaths,run.name=1200,1800,100,12,3,'Mists of Tirna Scithe'
end)
test('the run completes: hidden, and the game\'s block comes back (after the fight, if in one)',function()
    combat=true
    fire('CHALLENGE_MODE_COMPLETED')
    assert(not panel().shown,'hidden on completion')
    assert(block.alpha==0 and #touched==0,'waits for the fight to end')
    combat=false
    K.waiter.OnEvent(K.waiter,'PLAYER_REGEN_ENABLED')
    assert(block.alpha==1,'back')
    fire('SCENARIO_CRITERIA_UPDATE')
    assert(not panel().shown,'stays hidden after completion')
end)
test('a reset hides it; a new start shows it again; a stopped world timer hides it',function()
    fire('CHALLENGE_MODE_START')
    assert(panel().shown)
    fire('CHALLENGE_MODE_RESET')
    assert(not panel().shown and block.alpha==1)
    fire('CHALLENGE_MODE_START')
    assert(panel().shown)
    run.elapsed=nil
    fire('WORLD_STATE_TIMER_STOP',7)
    assert(not panel().shown)
    run.elapsed=60
    fire('WORLD_STATE_TIMER_START',7)
    assert(panel().shown)
end)
test('outside a run nothing shows',function()
    run.map=nil
    fire('PLAYER_ENTERING_WORLD')
    assert(not panel().shown)
    run.map=375
end)
test('the setting turned off: the panel goes and the game\'s block comes back',function()
    fire('CHALLENGE_MODE_START')
    assert(panel().shown and block.alpha==0)
    v.keystoneTimer=false reconcile()
    assert(not panel().shown and block.alpha==1)
    fire('CHALLENGE_MODE_START')
    assert(not panel().shown)
end)
test('Edit Mode opens: 17.0\'s placement opens; it closes: placement closes, kept for Review',function()
    v.editModeFollow=true reconcile()
    assert(owners.EditModeFollow.active and registered()>=3,'follows Enter, Exit and Save')
    trigger('EditMode.Enter')
    assert(moves[#moves]=='move' and hub.moving,'the same as /fgui move')
    trigger('EditMode.Exit')
    assert(hub.ended[#hub.ended]=='review' and not hub.moving,'closed; the draft waits in Review')
end)
test('Edit Mode saved, then closed: the placement is applied',function()
    trigger('EditMode.Enter')
    trigger('EditMode.SavedLayouts')
    trigger('EditMode.Exit')
    assert(hub.ended[#hub.ended]=='apply')
    trigger('EditMode.Enter') trigger('EditMode.Exit')
    assert(hub.ended[#hub.ended]=='review','a save counts for that session only')
end)
test('closed placement by hand first: Edit Mode closing leaves it alone',function()
    local before=#hub.ended
    trigger('EditMode.Enter')
    hub.moving=false
    trigger('EditMode.Exit')
    assert(#hub.ended==before)
end)
test('in a fight nothing opens or closes',function()
    local before,ended=#moves,#hub.ended
    combat=true
    trigger('EditMode.Enter')
    assert(#moves==before and not hub.moving)
    combat=false
    trigger('EditMode.Enter')
    combat=true
    trigger('EditMode.Exit')
    assert(#hub.ended==ended and hub.moving,'left to 17.0, which pauses its editor in a fight')
    combat=false
    hub.moving=false
end)
test('the setting turned off: the callbacks go',function()
    v.editModeFollow=false reconcile()
    assert(registered()==0)
    local before=#moves
    trigger('EditMode.Enter')
    assert(#moves==before)
end)
test('the studio shows "Retail only" for them on Forever; Hub closes placement on request',function()
    local src=assert(io.open('FantasyGlassUI_Remastered_Options/Hub.lua')):read('*a')
    assert(src:find('function Hub.endMove',1,true) and src:find('function Hub.placing',1,true))
    assert(src:find('T("Retail only")',1,true) and src:find('def.retail',1,true))
    local menu=assert(io.open('FantasyGlassUI_Remastered_Options/Menu.lua')):read('*a')
    assert(menu:find('keystoneTimer',1,true) and menu:find('editModeFollow',1,true))
end)
assert(n==18,n)
