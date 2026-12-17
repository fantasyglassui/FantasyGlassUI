-- Exercise the actual shared loader, and the exact Options and Locales definitions
-- from Core/Skin without initializing unrelated game frames.
local count=0
local function test(name,fn) fn();count=count+1;print('PASS loader: '..name) end
local function slice(path,first,last,ns)
 local f=assert(io.open(path));local s=f:read('*a');f:close();local a=assert(s:find(first,1,true));local b=assert(s:find(last,a, true));assert(load('local ns=...\n'..s:sub(a,b-1),path))(ns)
end
local function fixture()
 local t,combat,loads,warns=1,false,0,0
 local ns={IsSecret=function()return false end,PrintRaw=function()warns=warns+1 end}
 GetTime=function()return t end;InCombatLockdown=function()return combat end
 C_AddOns={EnableAddOn=function()error('must not enable')end,LoadAddOn=function()loads=loads+1;return false,'DISABLED'end}
 assert(loadfile('FantasyGlassUI/AddonLoader.lua'))('FantasyGlassUI',ns)
 slice('FantasyGlassUI/Core.lua','local OPTIONS =','ns.defaults =',ns)
 slice('FantasyGlassUI/Skin.lua','ns.locales = {}','ns.seenStrings = {}',ns)
 return ns,function(v)t=v end,function(v)combat=v end,function()return loads,warns end
end
test('disabled Options stays disabled; warning throttled; retry succeeds',function()
 local ns,time,combat,stats=fixture();assert(not ns:LoadOptions());assert(not ns:LoadOptions());local l,w=stats();assert(l==2 and w==1);time(12);assert(not ns:LoadOptions());l,w=stats();assert(l==3 and w==2)
 C_AddOns.LoadAddOn=function()ns.optionsLoaded=true;return true end;assert(ns:LoadOptions());combat(true);assert(ns:LoadOptions())
end)
test('disabled locale retries after cooldown without enabling',function()
 local ns,time,_,stats=fixture();assert(not ns:NeedLocale('enUS'));assert(not ns:NeedLocale('frFR'));assert(not ns:NeedLocale('frFR'));local l,w=stats();assert(l==1 and w==1);time(12);C_AddOns.LoadAddOn=function()ns.locales.frFR={hello='bonjour'};return true end;assert(ns:NeedLocale('frFR'));assert(not ns:NeedLocale('xxXX'));assert(ns.localesFolderLoaded)
end)
test('recursive same-addon load rejected, subsequent retry allowed',function()
 local ns=fixture();C_AddOns.LoadAddOn=function(name)local ok,why=ns:TryLoadAddon(name);assert(not ok and why=='BUSY');error('load failed')end;local ok,why=ns:TryLoadAddon('test');assert(not ok and why=='ERROR');C_AddOns.LoadAddOn=function()return true end;assert(ns:TryLoadAddon('test'))
end)
test('combat and missing client API prevent cold load',function()
 local ns,_,combat,stats=fixture();combat(true);assert(not ns:LoadOptions());assert(not ns:NeedLocale('deDE'));assert(stats()==0);combat(false);C_AddOns=nil;local ok,why=ns:TryLoadAddon('test');assert(not ok and why=='UNAVAILABLE')
end)
test('Options API success without completion is rejected',function()
 local ns=fixture();C_AddOns.LoadAddOn=function()return true end;assert(not ns:LoadOptions());assert(not ns.optionsLoaded)
end)
test('hidden and malformed load results fail closed',function()
 local ns=fixture();local hidden={};ns.IsSecret=function(_,v)return v==hidden end;C_AddOns.LoadAddOn=function()return hidden end;assert(not ns:TryLoadAddon('test'));C_AddOns.LoadAddOn=function()return 1 end;assert(not ns:TryLoadAddon('test'));InCombatLockdown=function()return hidden end;local ok,why=ns:TryLoadAddon('test');assert(not ok and why=='COMBAT')
end)
test('unavailable combat API never authorizes a cold load',function()
 local ns,_,_,stats=fixture();InCombatLockdown=nil;local ok,why=ns:TryLoadAddon('test');assert(not ok and why=='COMBAT');assert(not ns:LoadOptions());assert(stats()==0)
 InCombatLockdown=function()error('unavailable')end;assert(not ns:TryLoadAddon('test'));assert(stats()==0)
 InCombatLockdown=function()return false end;C_AddOns.LoadAddOn=function()return true end;assert(ns:TryLoadAddon('test'))
end)
print(count..' addon loader tests passed')
