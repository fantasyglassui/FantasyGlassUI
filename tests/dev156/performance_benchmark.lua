-- Isolated public-service fixture, actual runtime, storage, layout and new workbench.
local combat=false; function InCombatLockdown() return combat end
function GetTime() return 1 end; function time() return 1000 end
function CreateFrame() return {SetScript=function()end,RegisterEvent=function()end,UnregisterEvent=function()end} end
local hidden={}; function issecretvalue(v) return v==hidden end
local commands,windows={},{}; local ns={root={},defaults={size=1,on=true,secret='x'},db={},api={},Tr=function(_,s)return s end,PrintRaw=function()end,NotShared=function(k)return k=='secret'end}
ns.api.RegisterCommand=function(k,f) commands[k]=f end; ns.api.RegisterToolWindow=function(k,f) windows[k]=f end
local function loadmod(n)
 local f=loadfile('FantasyGlassUI/'..n..'.lua')
 if not f then f=assert(loadfile('FantasyGlassUI_Workbench/'..n..'.lua')); _G.FantasyGlassUI=ns end
 f('FantasyGlassUI',ns)
end
for _,n in ipairs({'NextRuntime','NextEconomy','IntegrationData','RoadmapCore','FantasySentinel','FantasyMarketIntelligence'}) do loadmod(n) end
local S,H=ns.fantasy15,ns.roadmap
S.workbench={validate=function(p)return S.layoutCheck(p,{fewest=1,least=.12,kinds={fps=true,bags=true}})end,load=function()return {{id='fps',kind='fps',x=0,y=0,w=.4,h=.4}}end,save=function(p)ns.saved=p;return true end}
ns.integration={compareProfiles=function()return {{key='size',from=1,to=2}}end,mergeProfile=function(...)ns.merged={...};return true end}
S.coach={review=function(i)if i==1 then return {seconds=10,observedDps=5} elseif i==2 then return {seconds=8,observedDps=8,observedHps=1}end end}
ns.ShowList=function(_,key,title,rows)ns.rows=rows;return true end
loadmod('NexusStorage16');loadmod('NexusDiagnostics16');loadmod('NexusPlanning16');loadmod('NexusView16');loadmod('NexusMarket16');loadmod('NexusActions16');loadmod('NexusProgress16');loadmod('NexusCombat16');loadmod('NexusRecipes16');loadmod('NexusLayout16');loadmod('NexusWorkbench16'); local N=ns.nexusWorkbench
-- Same workload against each archive. CPU time is process-local, not client FPS.
local function measure(label,iterations,fn)
 collectgarbage('collect');collectgarbage('stop');local before=collectgarbage('count');local start=os.clock()
 for i=1,iterations do fn() end
 local elapsed=os.clock()-start;local growth=collectgarbage('count')-before;collectgarbage('restart');collectgarbage('collect')
 print(string.format('BENCH %s %d %.9f %.3f',label,iterations,elapsed,growth))
end
local D=ns.integrationData
local data={};for i=1,450 do data[i]={key='profile'..i,enabled=i%2==0,value=i,layout={x=.25,y=.5,w=.2,h=.4}} end
local copy=assert(D.copy(data));assert(D.equal(data,copy))
local modules={};for i=1,300 do local k=string.format('node%03d',i);local deps={};if i>1 then deps[1]=string.format('node%03d',math.floor(i/2)) end;modules[k]={state='on',requires=deps}end
H.modules=function()return modules end;assert(#N.dependencyPlan('node001')==300)
local history={};for i=1,30 do local rows={};for j=1,30 do rows[j]={day=j,level=30,money=1000,zone='Test zone'}end;history['player'..i]=rows end
ns.root={integration={schema=1,characters=history}};assert(D.report()[1].healthy)
for i=1,5 do
 measure('equal_snapshot',100,function()assert(D.equal(data,copy))end)
 measure('dependency_plan',100,function()assert(#N.dependencyPlan('node001')==300)end)
 measure('storage_report',40,function()assert(D.report()[1].healthy)end)
end
