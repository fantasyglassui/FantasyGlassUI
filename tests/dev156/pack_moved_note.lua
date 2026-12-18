-- (15.7) The once-per-account note when Planner or Gold is missing after the 15.6 split.
local count=0
local function test(name,fn) fn();count=count+1;print('PASS pack note: '..name) end
local function fixture(exists)
 local printed={}
 local ns={IsSecret=function(_,v)return type(v)=='table' and v.secret end,Print=function(_,m)printed[#printed+1]=m end}
 C_AddOns={DoesAddOnExist=function(name)return exists[name] end}
 InCombatLockdown=function()return false end;GetTime=function()return 1 end
 assert(loadfile('FantasyGlassUI/AddonLoader.lua'))('FantasyGlassUI',ns)
 return ns,printed
end
test('an upgrading player with both packs missing hears about each once',function()
 local ns,printed=fixture({FantasyGlassUI_Planner=false,FantasyGlassUI_Gold=false})
 local root={seenVersion='15.5.1'}
 assert(ns:PackMovedNote(root,false)==2 and #printed==2)
 assert(printed[1]:find('Fantasy Glass UI Planner',1,true) and printed[2]:find('Fantasy Glass UI Gold',1,true))
 assert(ns:PackMovedNote(root,false)==0 and #printed==2)
end)
test('installed packs and a fresh install say nothing',function()
 local ns,printed=fixture({FantasyGlassUI_Planner=true,FantasyGlassUI_Gold=true})
 assert(ns:PackMovedNote({seenVersion='15.6.0'},false)==0)
 local ns2,printed2=fixture({FantasyGlassUI_Planner=false,FantasyGlassUI_Gold=false})
 assert(ns2:PackMovedNote({},true)==0 and ns2:PackMovedNote({seenVersion=nil},false)==0)
 assert(#printed==0 and #printed2==0)
end)
test('only the missing pack is named',function()
 local ns,printed=fixture({FantasyGlassUI_Planner=true,FantasyGlassUI_Gold=false})
 assert(ns:PackMovedNote({seenVersion='15.6.1'},false)==1 and printed[1]:find('Gold',1,true))
end)
test('hidden, failing or missing answers never print',function()
 local ns,printed=fixture({FantasyGlassUI_Planner={secret=true},FantasyGlassUI_Gold={secret=true}})
 C_AddOns.GetAddOnInfo=nil
 assert(ns:PackMovedNote({seenVersion='15.5.0'},false)==0)
 C_AddOns={DoesAddOnExist=function()error('no')end}
 assert(ns:PackMovedNote({seenVersion='15.5.0'},false)==0)
 C_AddOns=nil
 assert(ns:PackMovedNote({seenVersion='15.5.0'},false)==0 and #printed==0)
end)
test('GetAddOnInfo MISSING counts; DISABLED does not',function()
 local ns,printed=fixture({})
 C_AddOns={GetAddOnInfo=function(n)return n,'','',false,n=='FantasyGlassUI_Gold' and 'MISSING' or 'DISABLED' end}
 assert(ns:PackMovedNote({seenVersion='15.5.0'},false)==1 and printed[1]:find('Gold',1,true))
end)
print(('pack moved note: %d passed'):format(count))
