-- Set FGUI_BASE to a directory containing the first package's FantasyGlassUI folder.
local base='.'
local frames,clock,combat,fps={},100,false,60
function GetTime() return clock end
function time() return 1700000000+clock end
function GetFramerate() return fps end
function InCombatLockdown() return combat end
function debugprofilestop() return os.clock()*1000 end
function CreateFrame() local f={scripts={},events={}}; function f:SetScript(k,v) self.scripts[k]=v end; function f:RegisterEvent(k) self.events[k]=true end; function f:UnregisterEvent(k) self.events[k]=nil end; frames[#frames+1]=f; return f end
local ns={root={},api={},toolCommands={},PrintRaw=function() end}
local A=ns.api
function A.RegisterCommand(k,v) ns.toolCommands[k]=v end
function A.RegisterToolWindow() end
function A.RegisterInfoPiece() end
local alerts=0; function A.Toast() alerts=alerts+1 end
function ns.PriceHouseKey() return 'Realm|Alliance' end
function ns.PriceEntry(id) if id==1 then return {price=150,day=3,hist={[1]=100,[2]=125,[3]=150},listed=10} end end
function ns.Today() return 3 end
function ns.DaysBetween(a,b) return b-a end
function ns.GoldItemValue(id) if id==1 then return 100,'auction',3 end end
function ns.RunLogged() return {{instance='Test',difficulty=1,kills=2,seconds=100}} end
function ns.RunKills(r) return r.kills end
function ns.RunLength(r) return r.seconds end
-- (15.6) RoadmapMarket and FantasyMarketIntelligence are in the optional Workbench pack: like the game, the core's
-- namespace is already the global FantasyGlassUI when a pack file runs.
_G.FantasyGlassUI=ns
local function loadAt(path,name) assert(loadfile(path..'/FantasyGlassUI/'..name..'.lua'))('FantasyGlassUI',ns) end
for _,n in ipairs({'NextRuntime','NextGathering','NextEconomy','NextAPI'}) do loadAt(base,n) end
for _,n in ipairs({'RoadmapCore','RoadmapWorld','RoadmapGather','RoadmapCombat','RoadmapPlanner','RoadmapUI'}) do loadAt('.',n) end
-- The Workbench pack loads after the whole core, with its own folder name and table as `...`.
local function loadPack(pack,name) assert(loadfile(pack..'/'..name..'.lua'))(pack,{}) end
loadPack('FantasyGlassUI_Workbench','RoadmapMarket')
for _,n in ipairs({'FantasySentinel','FantasyRuleStudio','FantasyWorldAtlas','FantasyCombatCoach','FantasyInventory','FantasyIntelligence','FantasyNexus','FantasyUIStudio'}) do loadAt('.',n) end
loadPack('FantasyGlassUI_Workbench','FantasyMarketIntelligence')
local S,H=ns.fantasy15,ns.roadmap
local n=0; local function test(name,fn) fn(); n=n+1; print('PASS '..name) end
test('reject unsafe imports',function() local x={}; x.cycle=x; assert(not S.clean(x)); assert(not S.clean({code=function()end})); assert(not S.clean({bad='a|b'})); assert(S.clean({x=false}).x==false); assert(not S.clean(setmetatable({},{__index={}}))) end)
test('flags and scoped backups',function() assert(not S.flag('rules')); assert(S.flag('rules',true)); assert(S.backup('flags')); S.flag('rules',false); assert(S.restore('flags')); assert(S.flag('rules')); assert(not S.restore('backups')) end)
test('rule allowlist and cooldown',function() local Q=S.rules; assert(not Q.save('x',{source='unknown',op='lt',threshold=10,message='bad',cooldown=5})); assert(Q.save('x',{source='fps',op='lt',threshold=40,message='FPS low',cooldown=10})); fps=20; local before=alerts; assert(Q.evaluate(100)==1); assert(Q.evaluate(105)==0); assert(Q.evaluate(110)==1); assert(alerts==before+2); Q.remove('x'); assert(Q.evaluate(120)==0) end)
test('atlas grid and observed hazard',function() local W=S.atlas; assert(W.observe('death',7,.5,.5,'Death')); assert(not W.observe('death',7,2,0,'bad')); assert(W.grid(7,'death',10).counts['5:5']==1); assert(W.routeRisk(7,{{x=.5,y=.5}},.1).nearbyObservations==1) end)
test('ledger cash and weighted cost',function() local M=S.market; assert(M.record('buy',100,1,10)); assert(M.record('sell',80,1,4)); local s=M.statement(); assert(s.cashFlow==-20 and s.realizedMatchedProfit==40 and s.holdings[1].qty==6); assert(M.breakEven(100,10,.05,0)==11); assert(not M.breakEven(100,0,.05,0)); assert(M.risk(0,0,0).confidence==0) end)
test('coaching scenarios',function() local C=S.coach; assert(C.efficiency(100,10,20).perResource==8); assert(#C.gaps({1,2,6},2).gaps==1); assert(not C.gaps({2,1},2)); assert(C.timeToKill(1000,100).seconds==10); assert(C.score({{value=.5,weight=2}})==50) end)
test('inventory and planning',function() local I=S.inventory; assert(I.capture({{id=1,qty=3}},4)); assert(not I.capture({{id=1,qty=3},{id=1,qty=2}},4)); assert(I.summary().free==4); assert(I.reserve(1,2)); assert(I.restock(1,8,3).needed==5); assert(I.allocate(10,{{id='a',units=3,max=2,profit=10}}).remaining==4) end)
test('data-only community library',function() local N=S.nexus; assert(N.publish('a','guide',1,'Guide',{steps={'walk'}})); assert(not N.publish('a','guide',1,'Guide',{})); assert(not N.publish('b','guide',1,'Guide',{evil=function()end})); assert(N.review('a','flagged')); assert(N.list()[1].status=='flagged'); local v=N.export('a'); v.title='changed'; assert(N.export('a').title=='Guide'); assert(not N.negotiate('bad',2,{})); local p=assert(N.negotiate('good',1,{'widgets'})); assert(p.permissions.widgets); assert(not N.negotiate('good',1,{})); p.dispose() end)
test('layout validation and collision',function() local U=S.studio; assert(U.layout('test',{{id='a',x=0,y=0,w=.5,h=.5},{id='b',x=.4,y=.4,w=.5,h=.5}})); assert(#U.collisions('test')==1); assert(not U.layout('bad',{{id='x',x=.8,y=0,w=.5,h=.5}})) end)
test('recommendations remain advisory',function() local a=S.advisor.recommend(30,'gold'); local found=false; for _,v in ipairs(a) do if v.title=='Free bag space' then found=true end end; assert(found); assert(ns.api.Fantasy15.version==1) end)
test('storage schema refuses unknown version',function() local t=ns.root.roadmap14.fantasy15; t.schema=2; assert(not S.store('flags')); t.schema=1; assert(S.store('flags')) end)
print(n..' tests passed')
