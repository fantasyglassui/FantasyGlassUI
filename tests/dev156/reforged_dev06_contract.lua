-- Actual source execution with mock client APIs. Run from the development root.
format=string.format
local count=0
local function test(name,fn) fn();count=count+1;print('PASS DEV06: '..name) end
local function loadmod(path,ns) return assert(loadfile(path))('FantasyGlassUI',ns) end
local function fixture(present)
 local stats={loads=0,frames={},starts=0,stops=0}; local ns={db={questGuide=true},root={},MEDIA='Media\\',theme={},style='FANTASY',FLAT='white',BAR='status',
 Tr=function(_,s)return s end, IsSecret=function()return false end, Yes=function(v)return v==true end, Guard=function(_,_,fn)return fn end,
 ReforgedRecorderWanted=function()return present end, Print=function()end, GameGlobal=function()end, NewModule=function()end, OnTheme=function()end, OnFrameStyle=function()end,
 Every=function()end, After=function()end, GuideRegisterAdvance=function()end, GuideRegisterLine=function()end,GuideRegisterAction=function()end,GuideRegisterCommand=function()end,
 CharKey=function()return 'me' end, Trim=function(s)return s:match('^%s*(.-)%s*$')end, GoldYield=function()end, Coins=function(_,x)return tostring(x)end}
 function CreateFrame()local f={events={},scripts={}};function f:RegisterEvent(e)self.events[e]=true end;function f:RegisterUnitEvent(e)self.events[e]=true end;function f:UnregisterEvent(e)self.events[e]=nil end;function f:SetScript(k,v)self.scripts[k]=v end;stats.frames[#stats.frames+1]=f;return f end
 function GetTime()return 1 end;function InCombatLockdown()return false end;function GetMoney()return 100 end;function hooksecurefunc()end;function TakeTaxiNode()end
 ns.CanColdLoadAddon=function()return not InCombatLockdown()end
 ns.AddonLoadClock=function()return GetTime()end
 ns.folderReady={};ns.FolderFileDone=function()end
 _G.FantasyGlassUI=ns;loadmod('FantasyGlassUI/GuideCodec.lua',ns)
 function ns:LoadPlanner()stats.loads=stats.loads+1;if not present then return false end;assert(loadfile('FantasyGlassUI_Planner/GuidesAlliance.lua'))();assert(loadfile('FantasyGlassUI_Planner/GuidesHorde.lua'))();ns.folderReady.planner=true;return true end
 return ns,stats
end
test('Core keeps built-in names but not campaign text and never loads absent planner',function()
 local ns,s=fixture(false);loadmod('FantasyGlassUI/Guide.lua',ns)
 assert(ns.GuideBuiltinKnown('Human 1-14 (Northshire)'));assert(ns.GuideBuiltinKnown('Horde 14-60'));assert(not ns.GuideBuiltinKnown('unknown'));assert(next(ns.builtinGuides)==nil)
 assert(ns:GuideGet('Human 1-14 (Northshire)')==nil);assert(#ns:GuideNames()==0);assert(s.loads==0)
 ns.root.guides={Mine={name='Mine',steps={{kind='note'}}}};assert(ns:GuideGet('Mine').name=='Mine');assert(#ns:GuideNames()==1)
end)
test('installed planner cold-loads exact authored data once, not in combat',function()
 local ns,s=fixture(true);loadmod('FantasyGlassUI/Guide.lua',ns);InCombatLockdown=function()return true end
 assert(not ns:GuideGet('Horde 14-60'));assert(s.loads==0);InCombatLockdown=function()return false end
 local guide=assert(ns:GuideGet('Horde 14-60'));assert(guide.builtin and guide.faction=='Horde');assert(type(guide.steps)=='table' and #guide.steps>100);assert(s.loads==1)
 assert(ns:GuideGet('Human 1-14 (Northshire)').faction=='Alliance');local n=0;for _ in pairs(ns.builtinGuides)do n=n+1 end;assert(n==10 and s.loads==1)
end)
test('failed passive planner loads are throttled',function()
 local ns,s=fixture(true);loadmod('FantasyGlassUI/Guide.lua',ns);ns.LoadPlanner=function()s.loads=s.loads+1;return false end
 assert(not ns:GuideGet('Horde 14-60'));assert(not ns:GuideGet('Alliance 14-60'));assert(s.loads==1);GetTime=function()return 12 end;assert(not ns:GuideGet('Alliance 14-60'));assert(s.loads==2)
end)
test('saved built-in progress is not reported as deleted when planner absent',function()
 local ns,s=fixture(false);loadmod('FantasyGlassUI/Guide.lua',ns);loadmod('FantasyGlassUI/Data.lua',ns)
 ns.root.guideState={other={name='Horde 14-60',at=8,written={['Alliance 14-60']={at=5},['Removed custom']={at=1}}}}
 local finds=ns.DataTidyFind(ns.root,1000,1,'me',{});local found=false
 for _,f in ipairs(finds)do assert(f.kind~='guide');if f.kind=='written' then assert(#f.names==1 and f.names[1]=='Removed custom');found=true end end
 assert(found and s.loads==0 and ns.root.guideState.other.at==8)
end)
test('missing optional ancestors hide nested controls without disabling core meters',function()
 local ns=fixture(false);ns.optUI={};ns.reforgedScope={questGuide=true};ns.ReforgedFeatureAvailable=function(_,key)return key~='fightLog'end
 assert(loadfile('FantasyGlassUI_Options/FeatureList.lua'))();ns.featureNeeds.dev06_child='dev06_parent';ns.featureNeeds.dev06_parent='questGuide'
 assert(ns:FeatureHidden('dev06_child'));assert(not ns:ReforgedFocusedFeature('dev06_child'));assert(not ns:FeatureHidden('damageMeter'));assert(not ns:FeatureHidden('threatMeter'))
 ns.featureNeeds.dev06_parent='dev06_child';assert(not ns:FeatureHidden('dev06_child'));assert(ns:ReforgedFocusedFeature('dev06_child'))
end)
test('weekly gold goal timer dormant until existing or explicitly selected goal, stops on clear',function()
 local ns,s=fixture(false);local running=false
 ns.ScopedEvery=function(_,_,label,fn)assert(label=='Weekly gold gem');return function()if not running then s.starts=s.starts+1;running=true end end,function()if running then s.stops=s.stops+1;running=false end end end
 loadmod('FantasyGlassUI/EconomyActivity.lua',ns);assert(s.starts==0)
 local frame;for _,f in ipairs(s.frames)do if f.events.PLAYER_ENTERING_WORLD then frame=f end end;assert(frame)
 frame.scripts.OnEvent();assert(s.starts==0 and not frame.events.PLAYER_MONEY);assert(ns:GoldWeekCommand('500'));assert(running and s.starts==1 and frame.events.PLAYER_MONEY);frame.scripts.OnEvent();assert(s.starts==1);assert(ns:GoldWeekCommand('off'));assert(not running and s.stops==1 and not frame.events.PLAYER_MONEY)
 ns.root.goldWeek={goal=1000};frame.scripts.OnEvent();assert(running and s.starts==2)
end)
print(count..' DEV06 contracts passed')
