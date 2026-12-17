-- Actual PlannerSource with simulated optional provider; no live Questie claims.
local hidden={};local ns={root={},IsSecret=function(_,x)return rawequal(x,hidden)end,FolderFileDone=function()end,PlannerYield=function()end};FantasyGlassUI=ns
local ready,loaded,contract=true,true,'6';local callbacks={};local replans=0
local db={QuestPointers={[101]=true},GetQuest=function()end,IsDoable=function()return true end,QueryNPCSingle=function()end,QueryQuestSingle=function()return 1 end}
local modules={QuestieDB=db,QuestXP={GetQuestLogRewardXP=function()end},ZoneDB={GetUiMapIdByAreaId=function()end}}
C_AddOns={IsAddOnLoaded=function()return loaded end,GetAddOnMetadata=function()return contract end};QuestieLoader={ImportModule=function(_,k)return modules[k]end};Questie={API={isReady=true,RegisterOnReady=function(cb)callbacks[#callbacks+1]=cb end}}
ns.PlannerReplan=function()replans=replans+1 end
assert(loadfile('FantasyGlassUI_Planner/PlannerSource.lua'))()
local count=0;local function test(n,f)f();count=count+1;print('PASS questie: '..n)end
local function why(expected)local a,b=ns.PlannerSource();assert(a==nil and b==expected,tostring(b))end
test('missing and unsupported provider fallback',function()loaded=false;why('missing');loaded=true;contract='99';why('changed');contract='6';assert(ns.PlannerSource())end)
test('provider ready callback registered once and stale callback ignored',function()ns.PlannerSourceReset();Questie.API.isReady=false;why('waiting');why('waiting');assert(#callbacks==1);local old=callbacks[1];ns.PlannerSourceReset();why('waiting');old();assert(replans==0);callbacks[2]();assert(replans==1);Questie.API.isReady=true end)
test('throwing import and hidden provider fall back',function()local f=QuestieLoader.ImportModule;QuestieLoader.ImportModule=function()error('missing')end;why('changed');QuestieLoader.ImportModule=function()return hidden end;why('changed');QuestieLoader.ImportModule=f;assert(ns.PlannerSource())end)
test('unchanged provider reuses source; replacement invalidates it',function()local a=assert(ns.PlannerSource());assert(a==ns.PlannerSource());db.QuestPointers={[102]=true};local b=assert(ns.PlannerSource());assert(a~=b);assert(b==ns.PlannerSource());contract='5';assert(b~=ns.PlannerSource());contract='6' end)
test('provider replacement clears derived state',function()local a=assert(ns.PlannerSource());ns.plannerInns={1};ns.plannerExploreMaps={a=true};modules.QuestXP={GetQuestLogRewardXP=function()end};local b=assert(ns.PlannerSource());assert(a~=b and ns.plannerInns==nil and next(ns.plannerExploreMaps)==nil)end)
test('hidden repeatable flag is never interpreted as true',function()local a=assert(ns.PlannerSource());local f=db.QueryQuestSingle;db.QueryQuestSingle=function()return hidden end;assert(a.repeatable(101)==false);db.QueryQuestSingle=f;assert(a.repeatable(101)==true)end)
print(count..' questie contract tests passed')
