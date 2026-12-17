local n=0
local function test(name,fn) fn(); n=n+1; print('PASS Reforged runtime: '..name) end
local function fixture(state)
 local ns={db={},root={},GuideRegisterLine=function()end,Guard=function(_,_,fn)return fn end}
 local frames,timers={},{}
 function CreateFrame() local f={events={},scripts={}}; function f:RegisterEvent(e)self.events[e]=true end;function f:RegisterUnitEvent(e)self.events[e]=true end;function f:SetScript(k,v)self.scripts[k]=v end;frames[#frames+1]=f;return f end
 function ns:Every(s,l,fn) timers[l]={s=s,fn=fn} end
 function GetTime()return 1 end
 function InCombatLockdown()return false end
 C_AddOns={GetAddOnInfo=function(name) return name,'','','',state[name] end}
 local function loadmod(name)assert(loadfile('FantasyGlassUI/'..name..'.lua'))('FantasyGlassUI',ns)end
 loadmod('ClientValues');loadmod('AddonLoader')
 return ns,frames,timers,loadmod
end
local P,G,A='FantasyGlassUI_Planner','FantasyGlassUI_Gold','FantasyGlassUI_Analytics'
test('only proven absent or disabled packs suppress recorders; uncertain APIs preserve behavior',function()
 local ns=fixture({[P]='MISSING',[G]='DISABLED'});assert(not ns:ReforgedRecorderWanted(P,G));assert(ns:ReforgedRecorderWanted(A));assert(ns:ReforgedRecorderWanted(P,A));C_AddOns=nil;assert(ns:ReforgedRecorderWanted(P));C_AddOns={DoesAddOnExist=function()return false end};assert(not ns:ReforgedRecorderWanted(P));C_AddOns.IsAddOnLoaded=function()return true end;assert(ns:ReforgedRecorderWanted(P));C_AddOns={GetAddOnInfo=function()error('unknown')end};assert(ns:ReforgedRecorderWanted(P))
end)
local modules={'PlannerRecorders','PlannerTravel','PlannerDays15','PlannerKills','RestedRecords','ProfLevelRecords'}
local function loadall(loadmod)for _,m in ipairs(modules)do loadmod(m)end end
test('core-only load creates no targeted recorder jobs or dedicated level OnUpdate',function()
 local ns,frames,timers,loadmod=fixture({[P]='MISSING',[G]='MISSING',[A]='MISSING'});loadall(loadmod);assert(next(timers)==nil);assert(not ns.PlannerKillsEvent and not ns.plannerRecordsFrame and not ns.profLevelTest);assert(ns.PlannerLevelSummary and ns.PlannerFlightPoints and ns.PlannerCharRecord); local found=false;for _,f in ipairs(frames)do assert(not f.scripts.OnUpdate);if f.events.TAXIMAP_OPENED then found=true end end;assert(found);print('Core-only recorder frames: '..#frames)
end)
test('installed optional packs keep all five periodic recorder jobs and profession listeners',function()
 local ns,frames,timers,loadmod=fixture({});loadall(loadmod);for _,label in ipairs({'Planner records','Planner seen','Planner docks','Planner days','Planner rested'})do assert(timers[label],label)end;assert(timers['Planner records'].s==10);assert(ns.PlannerKillsEvent and ns.profLevelTest and ns.plannerRecordsFrame);assert(not ns.plannerRecordsFrame.scripts.OnUpdate);print('Optional recorder frames: '..#frames)
end)
test('analytics-only keeps level history without planner polling',function()
 local ns,frames,timers,loadmod=fixture({[P]='DISABLED',[G]='MISSING'});loadall(loadmod);assert(timers['Planner records'] and not timers['Planner days'] and not timers['Planner docks'] and not timers['Planner seen'] and not timers['Planner rested']);assert(not ns.profLevelTest)
end)
print(n..' runtime reduction cases passed')
