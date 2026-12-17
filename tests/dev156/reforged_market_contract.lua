local ns={root={},db={},toolCommands={},helpLines={},toolWindows={},errors={},Tr=function(_,s)return s end,PrintRaw=function(self,s)self.lastPrint=s end,Print=function(self,s)self.lastPrint=s end,GuideRegisterLine=function()end}
function CreateFrame() return {SetScript=function()end,RegisterEvent=function()end,UnregisterEvent=function()end} end
function InCombatLockdown() return false end
function GetTime()return 1 end
function time()return 1000 end
_G.FantasyGlassUI=ns
local function loadmod(n,folder)assert(loadfile((folder or 'FantasyGlassUI')..'/'..n..'.lua'))('FantasyGlassUI',ns)end
for _,n in ipairs({'ClientValues','ToolRegistry','API','NextRuntime','IntegrationData','NextGathering','NextEconomy','NextAPI','RoadmapCore','RoadmapWorld','RoadmapGather','RoadmapCombat','RoadmapPlanner','RoadmapUI','FantasySentinel','FantasyRuleStudio','FantasyWorldAtlas','FantasyCombatCoach','FantasyInventory','FantasyIntelligence','FantasyNexus','FantasyUIStudio','CommandRegistry'}) do loadmod(n) end
local H,S,C=ns.roadmap,ns.fantasy15,ns.commandRegistry
local function visible(p) for _,v in ipairs(C.search('')) do if v.path==p then return true end end;return false end
assert(not H.market and not S.market and not ns.api.Roadmap.Market and not ns.api.Fantasy15.Market)
assert(not visible('market trend') and not visible('gold ledger') and not C.available(C.resolve('market trend')))
assert(ns.toolCommands.fg14 and ns.toolCommands.fg15)
ns.toolCommands.fg14('trend 1');assert(ns.lastPrint=='Unavailable')
ns.toolCommands.fg15('ledger');assert(ns.lastPrint=='Unavailable')
assert(H.ui.export()=='performance,market,fishing,world,combat,planner');assert(H.ui.move(1,2));assert(H.ui.export()=='fishing,market,performance,world,combat,planner')
assert(ns.root.roadmap14.fantasy15==nil or ns.root.roadmap14.fantasy15.ledger==nil)
print('PASS Core only: actual SDK, command registry, legacy handlers and widget layout without optional market')
loadmod('RoadmapMarket','FantasyGlassUI_Workbench');loadmod('FantasyMarketIntelligence','FantasyGlassUI_Workbench')
assert(H.market and S.market and ns.api.Roadmap.Market==H.market and ns.api.Fantasy15.Market.Statement==S.market.statement)
assert(visible('market trend') and visible('gold ledger') and C.available(C.resolve('market trend')))
assert(H.modules().market.state=='off');assert(S.market.record('income',500,nil,nil,'Test'));assert(ns.api.Fantasy15.Market.Statement().cashFlow==500)
local w=false;for _,r in ipairs(H.ui.snapshot())do if r.id=='market'then w=true end end;assert(w)
assert(H.ui.move(2,1));assert(H.ui.export()=='market,fishing,performance,world,combat,planner')
print('PASS optional market: API and routes appear, ledger round trip, disabled-by-default marketwatch, preserved layout')
