local count=0
local function test(n,f) f();count=count+1;print('PASS DEV09: '..n) end
local function read(p)local f=assert(io.open(p));local s=f:read('*a');f:close();return s end
local function slice(p,a,b)local s=read(p);local i=assert(s:find(a,1,true));local j=assert(s:find(b,i+#a,true));return s:sub(i,j-1) end
local function exec(src,env)return assert(load(src,'dev09','t',setmetatable(env,{__index=_G})))() end
local base='FantasyGlassUI/'
test('shared renderer preserves full unit fill, thin trough alpha, black HUD and bare prediction layers',function()
 local n,borders=0,0
 local function obj()
  local a={}
  for _,k in ipairs({'SetStatusBarTexture','SetMinMaxValues','SetValue','SetAllPoints','SetTexture','SetVertexColor'}) do
   a[k]=function(self,...)self[k..'Args']={...}end
  end
  a.CreateTexture=function()n=n+1;return obj()end
  return a
 end
 local ns={BAR='fill',FLAT='flat',Paint=function(_,o,k,role,alpha)o.paint={role,alpha}end,AddBorder=function()borders=borders+1 end}
 exec(slice(base..'Skin.lua','function ns:NewStatusBar(parent, border','-- A one-line label.'),{ns=ns,CreateFrame=function()return obj()end,CreateColor=false})
 local b=ns:NewStatusBar({},nil,nil,1);assert(b.SetValueArgs[1]==1 and b.sheen and b.bg.paint[2]==.95 and n==2)
 b=ns:NewStatusBar({},true,true,0,.9);assert(not b.sheen and b.bg.paint[2]==.9 and n==3 and borders==1)
 b=ns:NewStatusBar({},true,true,0,.6,'black');assert(not b.bg and not b.sheen and n==4 and borders==2)
 b=ns:NewStatusBar({},nil,true,0,nil,false);assert(not b.bg and not b.sheen and n==4 and b.SetStatusBarTextureArgs[1]=='fill')
 for _,file in ipairs({'UnitFrames','ClassBar','More','Roles','PvPSecF15','PvPSecG155','BarExtras'})do assert(not read(base..file..'.lua'):find('CreateFrame("StatusBar"',1,true),file)end
end)
local function fixture()
 local now,combat,profile=0,false,'1'
 local folders={'FantasyGlassUI','FantasyGlassUI_Options','FantasyGlassUI_Locales','FantasyGlassUI_Planner','FantasyGlassUI_Gold','FantasyGlassUI_Analytics','FantasyGlassUI_Workbench'}
 local loaded={};for _,f in ipairs(folders)do loaded[f]=true end
 local builds={};for _,f in ipairs(folders)do builds[f]='Reforged DEV09'end
 local function ask(fn,...) if type(fn)=='function'then local ok,a,b,c,d=pcall(fn,...);if ok then return a,b,c,d end end end
 local function copy(t)if type(t)~='table'then return t end;local n={};for k,v in pairs(t)do n[k]=copy(v)end;return n end
 local callback,cancelled
 local R={ask=ask,boolean=function(v)if type(v)=='boolean'then return v end end,string=function(v)if type(v)=='string'then return v end end,number=function(v)if type(v)=='number'then return v end end,
 inCombat=function()return combat end,now=function()return now end,copy=copy,
 readable=function()return true end,lifecycle=function()return {calls=0,ms=0,errors=0,jobs=0}end,every=function(_,_,fn)callback=fn;return function()cancelled=true end end}
 local H={num=function(v,lo,hi)if type(v)=='number' and v>=lo and v<=hi then return v end end,conflicts=function()return {}end}
 local ns={nextRuntime=R,roadmap=H,api={RegisterCommand=function()end},version='15.5.0',reforgedBuild='Reforged DEV09',root={}}
 C_AddOns={IsAddOnLoaded=function(k)return loaded[k]end,GetAddOnMetadata=function(k)return builds[k]end,
 GetNumAddOns=function()return 7 end,GetAddOnInfo=function(i)return folders[i]end}
 GetCVar=function()return profile end;SetCVar=function()error('must never change profiling')end
 UpdateAddOnCPUUsage=function()end;GetAddOnCPUUsage=function()return 10+now end
 UpdateAddOnMemoryUsage=function()end;GetAddOnMemoryUsage=function()return 100+now end
 GetFramerate=function()return 60 end;GetBuildInfo=function()return '16','123',nil,16001 end;GetLocale=function()return 'enUS'end
 assert(loadfile(base..'ReleaseDiagnostics.lua'))('FantasyGlassUI',ns)
 return ns.releaseDiagnostics,loaded,builds,function(t)now=t;if callback then callback(t)end end,function(v)combat=v end,function(v)profile=v end,function()return cancelled end
end
test('all seven folders count in memory and CPU, missing packs do not create samples',function()
 local d,loaded=fixture();local a=d.memory();assert(a.totalMeasuredKB==700 and a.measuredFolders==7);local b=d.cpu();assert(b.totalMeasuredMS==70 and b.measuredFolders==7)
 loaded.FantasyGlassUI_Analytics=false;loaded.FantasyGlassUI_Workbench=false
 assert(d.memory().totalMeasuredKB==500 and d.cpu().measuredFolders==5)
end)
test('profiling disabled, missing or failing APIs and combat yield unavailable not zero',function()
 local d,_,_,_,combat,profile=fixture()
 profile('0');assert(not d.cpu());profile('1');combat(true);assert(not d.cpu() and not d.memory());combat(false)
 UpdateAddOnCPUUsage=nil;assert(not d.cpu());UpdateAddOnCPUUsage=function()error('unsupported')end;assert(not d.cpu())
end)
test('matched and mixed metadata reported without loading packs, actual timed report captures build and counter delta',function()
 local d,loaded,builds,advance,_,_,cancelled=fixture()
 builds.FantasyGlassUI_Workbench='Reforged DEV08';assert(d.builds().FantasyGlassUI_Workbench.status=='mismatch')
 assert(d.start(30,5));advance(5);advance(30);assert(cancelled());local x=d.result()
 assert(x.samples==3 and x.addonBuild=='Reforged DEV09' and x.metrics['CPU cumulative ms:FantasyGlassUI'].change==30)
 assert(x.metrics['memory:FantasyGlassUI_Analytics'].change==30)
 local report=table.concat(d.reportLines(),'\n');assert(report:find('Reforged DEV09',1,true) and report:find('mismatch',1,true) and report:find('CPU cumulative ms:',1,true))
end)
test('current acceptance checks are unique, old ticks remain but never count, invalid IDs cannot be added',function()
 local ns={root={liveAcceptance={me={['1dac98a8']=true,['dev09-01']=true,['sig06-01']=true,['sig07-01']=true}}},CharKey=function()return 'me'end}
 assert(loadfile(base..'LiveAcceptance15.lua'))('FantasyGlassUI',ns)
 exec(slice(base..'SelfTestLive15.lua','function ns.LiveAcceptanceTicks(create)','function ns.LiveAcceptanceTitle()'),{ns=ns})
 local items=ns.LIVE_ACCEPTANCE;assert(#items==26);local seen={}
 for _,it in ipairs(items)do assert(it.id:match('^ref05%-') and not seen[it.id]);seen[it.id]=true end
 assert(ns.LiveAcceptanceProgress(items,ns.LiveAcceptanceTicks(false))==0)
 assert(ns.LiveAcceptanceToggle('1dac98a8')==nil);assert(ns.LiveAcceptanceToggle(items[1].id)==true)
 assert(ns.LiveAcceptanceProgress(items,ns.LiveAcceptanceTicks(false))==1);assert(ns.LiveAcceptanceToggle(items[1].id)==false)
 assert(ns.root.liveAcceptance.me['1dac98a8'] and ns.root.liveAcceptance.me['dev09-01'] and ns.root.liveAcceptance.me['sig06-01'] and ns.root.liveAcceptance.me['sig07-01'])
end)
test('failed client API probe is pending rather than falsely successful',function()
 local ns={LiveLookup=function()return function()error('API unavailable now')end end}
 local src=slice(base..'SelfTestLive15.lua','local function Pack(...)','local function EventLine(event)')..'\nreturn CallShape("foo")'
 local state=exec(src,{ns=ns});assert(state=='wait')
end)
print(count..' DEV09 contracts passed')
