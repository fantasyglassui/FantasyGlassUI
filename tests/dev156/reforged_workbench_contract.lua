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
for _,n in ipairs({'NextRuntime','NextEconomy','IntegrationData','RoadmapCore','FantasySentinel'}) do loadmod(n) end
local S,H=ns.fantasy15,ns.roadmap
local actualModules=H.modules
local originalReport=ns.integrationData.report
S.workbench={validate=function(p)return S.layoutCheck(p,{fewest=1,least=.12,kinds={fps=true,bags=true}})end,load=function()return {{id='fps',kind='fps',x=0,y=0,w=.4,h=.4}}end,save=function(p)ns.saved=p;return true end}
ns.integration={compareProfiles=function()return {{key='size',from=1,to=2}}end,mergeProfile=function(...)ns.merged={...};return true end}
S.coach={review=function(i)if i==1 then return {seconds=10,observedDps=5} elseif i==2 then return {seconds=8,observedDps=8,observedHps=1}end end}
ns.ShowList=function(_,key,title,rows)ns.rows=rows;return true end

-- Real core registries and the public API, rather than mocked command registration.
ns.toolCommands={}; ns.helpLines={}; ns.toolWindows={}; ns.errors={}
loadmod('ToolRegistry'); loadmod('API')
S.overlay={points=function() return {} end}; loadmod('FinishBenchmark'); loadmod('CommandRegistry'); loadmod('NexusStorage16')
assert(ns.nexusStorage.captureOwner and ns.nexusStorage.sameOwner)
assert(not ns.nexusWorkbench and not S.sessions and not S.exchange and not S.market and not H.market)
assert(not ns.toolCommands.nexus and not ns.toolCommands.coach and not ns.toolCommands.nexuswork)
local api=ns.api.Workbench
assert(api.GetLayout()[1].id=='fps')
for _,k in ipairs({'AvailableSessions','CaptureSession','CompareSessions','Encode','Decode'}) do local v,e=api[k](); assert(v==nil and e=='Unavailable',k) end
print('PASS Core-only: absent optional services, stable UI layout API, safe optional API responses')
_G.FantasyGlassUI=ns
local f=assert(io.open('FantasyGlassUI_Workbench/FantasyGlassUI_Workbench.toc'))
for line in f:lines() do if line:match('%.lua$') then assert(loadfile('FantasyGlassUI_Workbench/'..line))() end end
f:close()
assert(type(ns.toolCommands.nexus)=='function' and type(ns.toolCommands.coach)=='function' and type(ns.toolCommands.nexuswork)=='function')
assert(ns.nexusWorkbench and S.sessions and S.exchange and S.market and H.market)
assert(type(api.AvailableSessions())=='table')
local code=assert(api.Encode('layout',api.GetLayout())); assert(api.Decode(code).kind=='layout')
assert(ns.commandRegistry.resolve('nexus library') ~= nil)
local r=ns.commandRegistry.resolve('combat coach'); assert(r and ns.commandRegistry.available(r))
print('PASS Optional Workbench: actual API and registry accept late registrations, layout codes round trip')
