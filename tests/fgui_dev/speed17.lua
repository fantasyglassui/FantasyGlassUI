-- (17.0 in Fantasy Glass UI: speed) Three changes to 17.0's event and timer plumbing, and a cost report:
--  * One redraw per frame per unit: many events for the same unit in one frame (a big pull) mark it dirty once, and
--    one shared next-frame pass redraws it once. Different units each redraw; cast start and stop stay immediate.
--  * One shared ticker service (R.every / R.quiet): periodic work registers a name, an interval and a function; the
--    one driver runs only while something is registered, keeps going in a fight, and stops when empty.
--  * A Cost section: memory per add-on folder, the game's add-on profiler where the client has one (memory only and
--    said so where it does not), and the ten heaviest 17.0 features, timed only while a measurement is active.
-- This loads 17.0's own runtime, profiler and Group.lua in a small stand-in for the game, and 16.x's Check.lua.
unpack=unpack or table.unpack
local loadstring=loadstring or load
local n=0
local function test(name,fn) fn(); n=n+1; print('PASS speed17: '..name) end

-- The game.
local combat=false
local clock,profileCalls,profileStep=100,0,0
local frames={}
local function widget()
    local t={events={},shown=true,alpha=1}
    frames[#frames+1]=t
    return setmetatable(t,{__index=function(_,k)
        if k=='RegisterEvent' then return function(self,e) self.events[e]=true return true end end
        if k=='UnregisterEvent' then return function(self,e) self.events[e]=nil end end
        if k=='IsEventRegistered' then return function(self,e) return self.events[e]==true end end
        if k=='SetScript' then return function(self,s,fn) rawset(self,s,fn) end end
        if k=='IsShown' or k=='IsVisible' then return function(self) return self.shown end end
        if k=='Show' then return function(self) self.shown=true end end
        if k=='Hide' then return function(self) self.shown=false end end
        if k=='SetAlpha' then return function(self,a) self.alpha=a end end
        if type(k)=='string' and k:match('^%u') and not k:match('^On%u') then return function() end end
    end})
end
function CreateFrame() return widget() end
UIParent=widget()
SlashCmdList={}
DEFAULT_CHAT_FRAME={AddMessage=function() end}
function InCombatLockdown() return combat end
function UnitAffectingCombat() return combat end
function GetTime() return clock end
function debugprofilestop() profileCalls=profileCalls+1 profileStep=profileStep+.001 return profileStep end
function IsInGroup() return true end
function IsInRaid() return false end
function UnitExists() return true end
function UnitIsDeadOrGhost() return false end
function UnitIsConnected() return true end
function UnitThreatSituation() return 0 end
function UnitInRange() return true,true end
function GetBuildInfo() return '12.0.7','1','Jan 1 2027',120007 end

-- 17.0's own files, in the order its .toc loads them.
for _,file in ipairs({'Bootstrap/Start.lua','Client/Capabilities.lua','Foundation/Runtime.lua','Configuration/Settings.lua'}) do
    assert(loadfile('FantasyGlassUI_Remastered/'..file))('FantasyGlassUI_Remastered',_G.FantasyGlassUI17 or {})
end
local F=_G.FantasyGlassUI17
local R,C=F.runtime,F.client
F.safe=false
C.transitions=true
R.combatReady=function() return true end
F.current=F.settings.resolve({})
F.ui,F.layout={},{}
assert(loadfile('FantasyGlassUI_Remastered/Foundation/Profiler.lua'))('FantasyGlassUI_Remastered',F)
assert(loadfile('FantasyGlassUI_Remastered/Gameplay/Group.lua'))('FantasyGlassUI_Remastered',F)
local queue=R.frame                          -- the runtime's one next-frame pass
local function nextFrame() if queue.OnUpdate then queue.OnUpdate(queue,.016) end end
local function pulse(dt) local p=R.pulse if p and p.OnUpdate then p.OnUpdate(p,dt) end end

-- A feature of 17.0 that draws unit cards, subscribed the way Units, Raid and Opponents are.
local draws,casts={},0
local probe=R.register('Probe',{wanted=function() return true end,start=function(o)
    local readers={}
    for _,u in ipairs({'party1','party2','target'}) do readers[u]=function() draws[u]=(draws[u] or 0)+1 end end
    for _,event in ipairs({'UNIT_HEALTH','UNIT_MAXHEALTH','UNIT_POWER_UPDATE','UNIT_AURA','UNIT_THREAT_SITUATION_UPDATE'}) do
        R.on(o,event,function(_,u)
            if not R.mark(o,u,'card',readers[u]) then readers[u]() end
        end,nil,{party1=true,party2=true,target=true})
    end
    R.on(o,'UNIT_SPELLCAST_START',function() casts=casts+1 end)
    R.on(o,'UNIT_SPELLCAST_STOP',function() casts=casts+1 end)
end})
assert(R.start(probe))

test('N events for the same unit in one frame: one redraw, on the next frame',function()
    local before=R.coalesced or 0
    for i=1,40 do
        R.emit(({'UNIT_HEALTH','UNIT_MAXHEALTH','UNIT_POWER_UPDATE','UNIT_AURA','UNIT_THREAT_SITUATION_UPDATE'})[i%5+1],'party1')
    end
    assert((draws.party1 or 0)==0,'nothing redrawn inside the burst')
    assert(R.isDirty(probe,'party1','card'),'marked dirty once')
    nextFrame()
    assert(draws.party1==1,'one redraw for 40 events, got '..tostring(draws.party1))
    assert(not R.isDirty(probe,'party1','card'))
    assert(R.coalesced-before==39,'39 events folded into the first: '..tostring(R.coalesced-before))
    nextFrame()
    assert(draws.party1==1,'and nothing more on later frames')
end)
test('different units each redraw once; a unit the feature does not draw is never marked',function()
    draws={}
    for _=1,10 do R.emit('UNIT_HEALTH','party1') R.emit('UNIT_HEALTH','party2') R.emit('UNIT_HEALTH','target') R.emit('UNIT_HEALTH','raid9') end
    nextFrame()
    assert(draws.party1==1 and draws.party2==1 and draws.target==1,'one each')
    assert(draws.raid9==nil)
end)
test('cast start and stop are immediate, never folded',function()
    casts=0
    R.emit('UNIT_SPELLCAST_START','target') R.emit('UNIT_SPELLCAST_STOP','target') R.emit('UNIT_SPELLCAST_START','target')
    assert(casts==3,'each cast event handled as it comes')
end)
test('the same frame next time: a fresh burst redraws again (dirty is per frame, not forever)',function()
    draws={}
    R.emit('UNIT_HEALTH','party1') nextFrame()
    R.emit('UNIT_HEALTH','party1') R.emit('UNIT_HEALTH','party1') nextFrame()
    assert(draws.party1==2)
end)
test('a stopped feature forgets its dirty units',function()
    draws={}
    R.emit('UNIT_HEALTH','party2')
    R.stop(probe,'Dormant')
    nextFrame()
    assert(draws.party2==nil,'no redraw after the feature stopped')
    assert(R.start(probe))
end)

-- Group cues (dispel and aggro marks): the threat event for one member used to redraw at once, each time.
test('group cues: aura and threat bursts for one member redraw its marks once a frame',function()
    local G=F.group
    local card=widget() card.groupKind='Party' card.eligible=true
    F.units={party={party1=card},partyOrder={'player','party1'},cards={}}
    F.raid={cells={},count=0,tokens={}}
    local v=F.current
    v.dispelCue,v.aggroCue,v.hud,v.party=true,true,true,true
    local cues=0
    local real=G.cue
    G.cue=function(f,u,...) if u=='party1' then cues=cues+1 end end
    local o=R.owners.GroupCues
    assert(R.start(o),'group cues start')
    nextFrame() cues=0
    for _=1,12 do R.emit('UNIT_THREAT_SITUATION_UPDATE','party1') R.emit('UNIT_AURA','party1') end
    assert(cues==0,'not inside the burst')
    nextFrame()
    assert(cues==1,'one cue redraw, got '..cues)
    R.stop(o,'Dormant')
    G.cue=real
    v.dispelCue,v.aggroCue=false,false
end)

-- The aura strip under the target card: each UNIT_AURA cleared and repainted every strip, each time.
assert(loadfile('FantasyGlassUI_Remastered/Gameplay/Readouts.lua'))('FantasyGlassUI_Remastered',F)
test('aura strip: a burst of aura events clears the row once and redraws it once',function()
    local M=F.readouts
    local hides,drawn=0,0
    local row=widget() row.cells={}
    rawset(row,'Hide',function(self) hides=hides+1 self.shown=false end)
    M.rows.target=row M.plan=true F.current.auraView='Both'
    local auras=M.auras
    M.auras=function(u) if u=='target' then drawn=drawn+1 end end
    for _=1,15 do M.invalidate(probe,'target') end
    assert(hides==1,'cleared once inside the burst, got '..hides)
    nextFrame()
    assert(drawn==1,'redrawn once')
    row.shown=true
    M.invalidate(probe,'target') assert(hides==2,'a later aura clears it again')
    row.shown=true                               -- (something showed it again before the redraw)
    M.invalidate(probe,'target') assert(hides==3,'a shown row is always cleared')
    nextFrame()
    M.auras,M.rows.target,M.plan=auras,nil,nil
end)

test('the shared ticker: each job at its interval, one driver, gone when nothing is registered',function()
    local a,b,seen=0,0,nil
    R.every('test/a',.5,function(elapsed) a=a+1 seen=elapsed end)
    R.every('test/b',1,function() b=b+1 end)
    local p=assert(R.pulse,'one shared driver frame')
    assert(p.OnUpdate,'running while jobs are registered')
    for _=1,8 do pulse(.25) end                -- two seconds
    assert(a==4 and b==2,'a every half second, b every second: '..a..' '..b)
    assert(seen and math.abs(seen-.5)<1e-9,'the job is told how long it waited')
    R.emit('PLAYER_REGEN_DISABLED') combat=true
    pulse(.5)
    assert(a==5,'it keeps running in a fight')
    combat=false R.emit('PLAYER_REGEN_ENABLED')
    R.every('test/a',.5,function() a=a+100 end)
    pulse(.25) assert(a==5,'registering a name again replaces it and starts its wait again')
    pulse(.25) assert(a==105)
    assert(R.quiet('test/a') and R.quiet('test/b'))
    assert(not R.quiet('test/b'),'quiet twice: nothing to stop')
    assert(p.OnUpdate==nil,'no driver while nothing is registered')
end)
test('a ticker that fails is dropped; one tied to a feature stops with it',function()
    local good=0
    R.every('test/bad',.1,function() error('boom') end)
    R.every('test/good',.1,function() good=good+1 end)
    pulse(.1) pulse(.1)
    assert(good==2 and not R.tickers['test/bad'],'the failing job is dropped, the rest go on')
    R.quiet('test/good')
    local ran=0
    R.every('Probe/sweep',.2,function() ran=ran+1 end,probe)
    pulse(.2) assert(ran==1)
    R.stop(probe,'Dormant')
    assert(not R.tickers['Probe/sweep'] and R.pulse.OnUpdate==nil,'stopping the feature stops its ticker')
    assert(R.start(probe))
end)
test('range fade and group status use the shared ticker, not their own OnUpdate',function()
    local v=F.current
    v.rangeFade='Party and raid' v.hud=true v.party=true
    local o=R.owners.GroupRange
    assert(R.start(o))
    assert(R.tickers['GroupRange'],'range sweep registered while grouped')
    assert(not (F.group.rangeClock and F.group.rangeClock.OnUpdate),'no OnUpdate of its own')
    R.stop(o,'Dormant')
    assert(not R.tickers['GroupRange'])
    v.rangeFade='Off'
    v.groupDetail=true v.groupSignal='Role'
    local s=R.owners.GroupStatus
    assert(R.start(s))
    assert(R.tickers['GroupStatus'] and not (F.group.clock and F.group.clock.OnUpdate))
    R.stop(s,'Dormant')
    assert(not R.tickers['GroupStatus'])
end)

test('handler time is measured only while a measurement is active',function()
    local before=profileCalls
    for _=1,20 do R.emit('UNIT_SPELLCAST_START','target') end
    assert(profileCalls==before,'no clock reads while not measuring')
    R.measure(true)
    assert(R.measuring)
    for _=1,20 do R.emit('UNIT_SPELLCAST_START','target') end
    assert(profileCalls>before,'each handler timed while measuring')
    local rows=R.costs()
    assert(rows[1] and rows[1].name=='Probe' and rows[1].ms>0 and rows[1].calls==20,'the feature that ran is listed')
    R.measure(false)
    local at=profileCalls
    for _=1,20 do R.emit('UNIT_SPELLCAST_START','target') end
    assert(profileCalls==at,'and none after it stops')
    assert(R.costs()[1].calls==20,'the last measurement is kept for the report')
end)

-- The game's add-on list and memory for the report.
local addons={'FantasyGlassUI','FantasyGlassUI_Options','FantasyGlassUI_Remastered','FantasyGlassUI_Locales','SomeoneElse'}
local kb={FantasyGlassUI=5120,FantasyGlassUI_Options=800,FantasyGlassUI_Remastered=2300,FantasyGlassUI_Locales=0,SomeoneElse=99}
local updated=0
C_AddOns={GetNumAddOns=function() return #addons end,GetAddOnInfo=function(i) return addons[i],addons[i] end,
    IsAddOnLoaded=function(i) local name=type(i)=='number' and addons[i] or i return name~='FantasyGlassUI_Locales' end}
function UpdateAddOnMemoryUsage() updated=updated+1 end
function GetAddOnMemoryUsage(name) return kb[name] end
Enum={AddOnProfilerMetric={RecentAverageTime=3,PeakTime=1,SessionAverageTime=0}}

test('the report: memory per folder, the heaviest features (at most ten) and a hint',function()
    C_AddOnProfiler=nil
    R.measure(true)
    for i=1,14 do
        local o=R.register('Feature'..i,{wanted=function() return true end,start=function(me)
            R.on(me,'@probe'..i,function() end)
        end})
        assert(R.start(o))
        for _=1,i do R.emit('@probe'..i) end
    end
    R.measure(false)
    local text=table.concat(F.profiler.cost(),'\n')
    assert(text:find('Cost',1,true),'a Cost heading')
    assert(updated==1,'memory read on request')
    assert(text:find('FantasyGlassUI_Remastered',1,true) and text:find('2300',1,true),'memory of the 17.0 folder')
    assert(text:find('FantasyGlassUI_Options',1,true) and not text:find('SomeoneElse',1,true),'only our folders')
    assert(not text:find('FantasyGlassUI_Locales',1,true),'a folder that is not loaded is left out')
    assert(text:find('no add-on profiler',1,true),'no profiler here: memory only, and it says so')
    local listed=0
    for _ in text:gmatch('\n   %d+%. ') do listed=listed+1 end
    assert(listed==10,'the ten heaviest features: '..listed)
    assert(text:find('1. Feature14',1,true),'heaviest first')
    assert(text:find('extras',1,true),'a hint to turn off extras')
end)
test('with the game\'s add-on profiler: CPU per folder; switched off: memory only, said so',function()
    local enabled=true
    C_AddOnProfiler={IsEnabled=function() return enabled end,
        GetAddOnMetric=function(name,metric) if metric==3 then return name=='FantasyGlassUI' and .42 or .1 end return 2.5 end}
    local text=table.concat(F.profiler.cost(),'\n')
    assert(text:find('0.42 ms',1,true),'recent average per frame of the core')
    enabled=false
    text=table.concat(F.profiler.cost(),'\n')
    assert(text:find('profiler is off',1,true) and not text:find('0.42 ms',1,true))
    C_AddOnProfiler={IsEnabled=function() error('broken') end}
    text=table.concat(F.profiler.cost(),'\n')
    assert(text:find('memory only',1,true),'a profiler that errors: memory only')
    C_AddOnProfiler=nil
end)
test('no memory functions at all: the report still comes, and says so',function()
    local up,get=UpdateAddOnMemoryUsage,GetAddOnMemoryUsage
    UpdateAddOnMemoryUsage,GetAddOnMemoryUsage=nil,nil
    local text=table.concat(F.profiler.cost(),'\n')
    assert(text:find('Memory unavailable',1,true))
    UpdateAddOnMemoryUsage,GetAddOnMemoryUsage=up,get
    combat=true C.combat=true
    local was=updated
    text=table.concat(F.profiler.cost(),'\n')
    assert(text:find('out of combat',1,true) and updated==was,'no memory refresh in a fight')
    combat=false C.combat=nil
end)
test('a cost run measures for its time, then reports once and stops measuring',function()
    local got
    assert(F.profiler.costRun(2,function(lines) got=lines end))
    assert(R.measuring,'measuring during the run')
    assert(not F.profiler.costRun(2,function() end),'one run at a time')
    pulse(1) assert(not got)
    pulse(1)
    assert(got and table.concat(got,'\n'):find('Cost',1,true),'the report at the end')
    assert(not R.measuring and R.pulse.OnUpdate==nil,'measuring and the ticker stop after it')
end)
test('17.0 /fgui status cost starts a run',function()
    assert(F.profiler.command,'a command handler')
    local said=F.profiler.command('cost')
    assert(type(said)=='string' and R.measuring)
    pulse(20)
    assert(not R.measuring)
end)

-- 16.x: the self-check (/fgui check) and /fgui selftest cost gain the same section.
local ns={db={},version='16.2.1',author='DustyMouse',themes={},errors={},modules={},loaded={},healthOff={},steppedAside={}}
_G.FantasyGlassUI=ns
function format(...) return string.format(...) end
assert(loadfile('FantasyGlassUI_Options/Check.lua'))()
test('16.x: the Cost lines, with 17.0 there and without it',function()
    assert(ns.CostLines,'a Cost section for the self-check')
    R.measure(true) R.emit('@probe14') R.measure(false)
    local text=table.concat(ns.CostLines(),'\n')
    assert(text:find('COST',1,true) and text:find('FantasyGlassUI_Remastered',1,true),'memory per folder')
    assert(text:find('Feature14',1,true),'17.0\'s heaviest features')
    local keep=_G.FantasyGlassUI17
    _G.FantasyGlassUI17=nil
    text=table.concat(ns.CostLines(),'\n')
    assert(text:find('FantasyGlassUI_Options',1,true) and text:find('no add-on profiler',1,true),'16.x alone: memory, no profiler said')
    _G.FantasyGlassUI17=keep
end)
test('16.x /fgui selftest cost: measures 17.0 for a while, then shows the report',function()
    local shown,printed
    function ns:ShowTextWindow(title,text) shown={title,text} end
    function ns:Print(s) printed=s end
    function ns:After(_,fn) ns.later=fn end
    assert(ns.SelfTestCost)
    ns:SelfTestCost()
    assert(R.measuring and printed,'measuring, and says for how long')
    pulse(30)
    assert(shown and shown[2]:find('COST',1,true) and not R.measuring,'the report window at the end')
    local src=assert(io.open('FantasyGlassUI/SelfTestLive15.lua')):read('*a')
    assert(src:find('word == "cost"',1,true),'/fgui selftest cost reaches it')
end)

-- Nothing here may be drawn with characters the game font lacks (tests/fgui_dev/glyphs17.lua covers 17.0 files).
print('speed17: '..n..' passed')
