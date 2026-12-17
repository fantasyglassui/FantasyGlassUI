-- Isolated actual loader and group-size module; other modules' completion is simulated.
local count=0
local function test(name,fn) fn();count=count+1;print('PASS folder: '..name) end
local function fixture(fail)
 local combat=false;local commands={};local loads=0;local late=0;local hooks={}
 local ns={db={},errors={},healthOff={},healthChecked=true,IsSecret=function()return false end,Yes=function(v)return v==true end,Tr=function(_,s)return s end,Print=function()end,GuideRegisterAction=function()end,GuideRegisterCommand=function(k,f)commands[k]=f end,PlannerHook=function(p,k,f)hooks[k..p]=f end}
 function ns:GuideCommand(s)local k,rest=s:match('^(%S+)%s*(.*)$');return commands[k](rest)end
 function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
 function GetTime()return 1 end
 function IsLoggedIn()return true end
 function InCombatLockdown()return combat end
 _G.FantasyGlassUI=ns
 assert(loadfile('FantasyGlassUI/AddonLoader.lua'))('FantasyGlassUI',ns)
 assert(loadfile('FantasyGlassUI/Folders.lua'))('FantasyGlassUI',ns)
 C_AddOns={LoadAddOn=function(name)
  loads=loads+1;assert(name=='FantasyGlassUI_Planner')
  for _,file in ipairs(ns.FOLDERS.planner.files) do
   if file=='PlannerGroupSize155.lua' then if not fail then assert(loadfile('FantasyGlassUI_Planner/'..file))() end
   else ns.FolderFileDone('planner',file) end
  end
  ns.FolderLate('planner','test',function()late=late+1 end);return true
 end}
 return ns,commands,hooks,function()return loads,late end,function(v)combat=v end
end
test('cold groupsize command loads actual module and hands off once',function()
 local ns,c,h,stats=fixture(false);assert(c.groupsize('3'));assert(ns.folderReady.planner);assert(ns.db.plannerGroupSize==3);assert(h.groupSize155context and h.groupSize155candidate);local a,b=stats();assert(a==1 and b==1);assert(c.groupsize('5'));a,b=stats();assert(a==1 and b==1)
end)
test('missing group-size completion prevents ready flag and late work',function()
 local ns,c,h,stats=fixture(true);assert(not c.groupsize('3'));assert(not ns.folderReady.planner);assert(ns.folderBroken.planner[1]=='PlannerGroupSize155.lua');local a,b=stats();assert(a==1 and b==0);assert(not ns:LoadPlanner());assert(stats()==1)
end)
test('cold command does not load in combat',function()
 local ns,c,h,stats,set=fixture(false);set(true);assert(not c.groupsize('3'));assert(stats()==0);set(false);assert(c.groupsize('3'));assert(stats()==1)
end)
test('disabled gold is not enabled and can retry after user action',function()
 local ns=fixture(false);local calls=0;C_AddOns.EnableAddOn=function()error('must not enable')end
 C_AddOns.LoadAddOn=function(name)assert(name=='FantasyGlassUI_Gold');calls=calls+1;return false,'DISABLED'end
 assert(not ns:LoadGold(true));assert(not ns.folderBroken.gold);assert(not ns.folderReady.gold);assert(calls==1)
 C_AddOns.LoadAddOn=function(name)assert(name=='FantasyGlassUI_Gold');calls=calls+1;for _,f in ipairs(ns.FOLDERS.gold.files) do ns.FolderFileDone('gold',f) end;return true end
 assert(ns:LoadGold(true));assert(ns.folderReady.gold);assert(calls==2)
end)
test('recursive dependency cannot mark parent ready before loader returns',function()
 local ns=fixture(false);local late=0;local entered=0
 C_AddOns.LoadAddOn=function(name)
  entered=entered+1
  if name=='FantasyGlassUI_Planner' then
   for _,f in ipairs(ns.FOLDERS.planner.files) do ns.FolderFileDone('planner',f) end
   ns.FolderLate('planner','parent',function()late=late+1 end)
   assert(not ns:LoadPlanner(true));assert(ns:LoadGold(true));assert(not ns.folderReady.planner);assert(late==0)
  else
   for _,f in ipairs(ns.FOLDERS.gold.files) do ns.FolderFileDone('gold',f) end
  end
  return true
 end
 assert(ns:LoadPlanner(true));assert(ns.folderReady.planner and ns.folderReady.gold);assert(entered==2 and late==1)
end)
test('folder entry handles missing or throwing combat status without loading',function()
 local ns,_,_,stats=fixture(false);InCombatLockdown=nil;assert(not ns:LoadPlanner(true));assert(stats()==0);InCombatLockdown=function()error('unavailable')end;assert(not ns:LoadPlanner(true));assert(stats()==0)
 InCombatLockdown=function()return false end;assert(ns:LoadPlanner(true));assert(stats()==1)
end)
test('health-disabled optional dependency is not marked ready or initialized',function()
 local ns=fixture(false);ns.healthOff.gold=true;local late=0
 C_AddOns.LoadAddOn=function(name)
  assert(name=='FantasyGlassUI_Planner');for _,f in ipairs(ns.FOLDERS.planner.files) do ns.FolderFileDone('planner',f) end
  for _,f in ipairs(ns.FOLDERS.gold.files) do ns.FolderFileDone('gold',f) end;ns.FolderLate('gold','test',function()late=late+1 end);return true
 end
 assert(ns:LoadPlanner(true));assert(not ns.folderReady.gold and late==0);assert(not ns:LoadGold(true))
end)
test('retired auction sidebar cannot load gold even with legacy enabled profile',function()
 local ns,c,h,stats=fixture(false);ns.db.goldAuctionPanel=true;assert(not ns.GoldAuctionPanelOn());assert(not ns:GoldAuctionShow());assert(stats()==0);local hidden=false;ns.goldPanel={suiGoldOn=true,Hide=function()hidden=true end};assert(not ns:GoldAuctionApplySwitch());assert(hidden and not ns.goldPanel.suiGoldOn);local calls=0;ns.GoldOpen=function()calls=calls+1 end;assert(c.gold());assert(calls==1)
end)
print(count..' folder contract tests passed')
