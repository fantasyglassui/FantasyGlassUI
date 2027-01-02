-- Actual core, options registries and optional extension with minimal client stubs.
format=string.format
local count=0
local function test(name,fn) fn(); count=count+1; print('PASS Reforged: '..name) end
local combat=false
local function fixture(root)
 local ns={}; combat=false
 function CreateFrame() local f={};function f:RegisterEvent()end;function f:SetScript(k,v) self[k]=v end;setmetatable(f,{__index=function()return function()end end});return f end
 SlashCmdList={};function GetBuildInfo()return '','','',16001 end
 function UnitName()return 'Tester'end;function GetRealmName()return 'Realm'end
 function InCombatLockdown()return combat end
 DEFAULT_CHAT_FRAME={AddMessage=function()end}; C_AddOns={IsAddOnLoaded=function()return false end}
 FantasyGlassUIDB=root or {}; ns.Guard=function(_,_,fn)return fn end
 for _,f in ipairs({'ClientValues','TaintLedger','AddonLoader','Core'}) do assert(loadfile('FantasyGlassUI/'..f..'.lua'))('FantasyGlassUI',ns) end
 ns.Tr=function(_,s)return s end;ns.Print=function(self,s)self.lastPrint=s end; ns.optUI={}; ns:InitDB()
 return ns
end
local function loadOptions(ns)
 assert(loadfile('FantasyGlassUI_Options/FeatureList.lua'))()
 assert(loadfile('FantasyGlassUI_Options/Categories.lua'))()
end
local function loadPack(skip)
 local f=assert(io.open('FantasyGlassUI_Analytics/FantasyGlassUI_Analytics.toc'))
 for line in f:lines() do if line:match('%.lua$') and line~=skip then assert(loadfile('FantasyGlassUI_Analytics/'..line))() end end
 f:close()
end
test('32 unrelated defaults off, key core visual defaults intact',function()
 local ns=fixture();local n=0
 for k in pairs(ns.reforgedScope)do assert(ns.defaults[k]==false and ns.db[k]==false,k);n=n+1 end
 assert(n==32); for _,k in ipairs({'unitFrames','actionBars','raidFrames','minimap','chatSkin','bagWindow','damageMeter','threatMeter'})do assert(ns.defaults[k]==true,k)end
end)
test('existing explicit profile values and unknown data survive initialization',function()
 local p={design=4,damageMeter=true,weeklyRecap=false,starcutDesign='royal',future={x=8}}
 local ns=fixture({profiles={Default=p},chars={}});assert(ns.db==p and p.damageMeter==true and p.weeklyRecap==false and p.starcutDesign=='royal' and p.future.x==8)
end)
test('focused changes are selective and restore exactly the old optional switches',function()
 local ns=fixture();local p=ns.db;p.damageMeter=true;p.questGuide=true;p.starcutDesign='royal';p.starcutComponents={group='frost'}
 local old=p.starcutComponents;assert(ns:ReforgedFocusProfile(false)==1);assert(p.damageMeter and not p.questGuide and p.starcutDesign=='royal' and p.starcutComponents==old)
 assert(ns:ReforgedFocusProfile(false)==0);assert(ns:ReforgedFocusProfile(true)==1);assert(p.damageMeter and p.questGuide and not p.reforgedScopeBefore and p.starcutComponents==old)
end)
test('combat or missing combat status does not modify focused settings',function()
 local ns=fixture();ns.db.damageMeter=true;combat=true;assert(ns:ReforgedFocusProfile(false)==nil and ns.db.damageMeter and not ns.db.reforgedScopeBefore)
 combat=false;InCombatLockdown=nil;assert(ns:ReforgedFocusProfile(false)==nil and ns.db.damageMeter)
end)
test('core-only commands fail gracefully, optional defaults not erased',function()
 local ns=fixture();ns.db.damageMeter=true;assert(ns:ReforgedFeatureAvailable('damageMeter'));assert(ns:ReforgedFeatureAvailable('unitFrames'));assert(ns.db.damageMeter)
 for _,cmd in ipairs({'farm','stats','recap','briefing','ledger','wipe'})do ns.lastPrint=nil;assert(ns.toolCommands[cmd]('')==false,cmd);assert(ns.lastPrint:find('optional',1,true),cmd)end
end)
test('tank warning helper available without optional meter',function()
 local ns=fixture();assert(loadfile('FantasyGlassUI/Warnings.lua'))('FantasyGlassUI',ns)
 UnitGroupRolesAssigned=function()return 'TANK'end;assert(ns.ThreatIsTank());UnitGroupRolesAssigned=function()return 'HEALER'end;assert(not ns.ThreatIsTank());UnitGroupRolesAssigned=function()return 'NONE'end;ns.db.role='TANK';assert(ns.ThreatIsTank())
end)
test('nine actual extracted modules register once and expose their commands',function()
 local ns=fixture();assert(loadfile('FantasyGlassUI/Warnings.lua'))('FantasyGlassUI',ns);local before=#ns.modules;loadPack();assert(ns.reforgedAnalyticsReady and #ns.modules-before==17)     -- (16.0: nine, and eight more from Fights16.lua and Progress16.lua)
 local found={};for _,m in ipairs(ns.modules)do if ns.reforgedAnalyticsKeys[m.key]then assert(not found[m.key]);found[m.key]=true;assert(ns:ReforgedFeatureAvailable(m.key))end end
 for _,k in ipairs({'Farm','ShowLifetime','ShowRecap','ShowBriefing','ShowLedger','ShowWipeReview'})do assert(type(ns[k])=='function',k)end
 ns.ShowRecap=function(self,v)return v end;assert(ns.toolCommands.recap('this')=='this')
end)
test('incomplete optional addon does not mark itself ready',function()
 local ns=fixture();loadPack('Recap.lua');assert(not ns.reforgedAnalyticsReady);assert(ns:ReforgedFeatureAvailable('damageMeter'));assert(ns.toolCommands.farm('')==false)
end)
test('focused navigation has eight groups, stable unique section IDs and Starcut Studio',function()
 local ns=fixture();loadOptions(ns);local groups=ns:ReforgedNavigation();assert(#groups==9 and groups[1].home)
 local seen={};local n=0
 for i=2,#groups do local g=groups[i];assert(ns:ReforgedNavGroup(g.id)==g and #g.ids==#g.sections and #g.sections>0)
  for _,sec in ipairs(g.sections)do assert(not seen[sec.id]);seen[sec.id]=true;n=n+1;assert(ns:SettingsSection(sec.id)==sec and ns:ReforgedSectionGroup(sec)==g)end
 end
 assert(seen['combat:Damage and threat']);assert(seen['frames:Starcut Studio'] and seen['frames:Starcut'] and not seen['guide:Guide']);assert(ns:SettingsSection('guide:Guide'));assert(n>=30)
end)
test('focused switches hide extracted features only when pack missing; advanced preset stays available',function()
 local ns=fixture();loadOptions(ns);assert(not ns:FeatureHidden('damageMeter'));assert(not ns:FeatureHidden('unitFrames'));assert(ns.simpleFeatures.damageMeter and ns.simpleFeatures.unitFrames)
 assert(ns:PresetValue('STANDARD','damageMeter')==true and ns:PresetValue('EVERYTHING','damageMeter')==true);assert(ns:PresetValue('MINIMAL','damageMeter') and ns:PresetValue('MINIMAL','threatMeter'));assert(not ns:PresetValue('MINIMAL','minimapPlanner') and not ns:PresetValue('MINIMAL','minimapGold'));assert(ns.simpleFeatures.meterDock and ns.simpleFeatures.meterAuto and ns.simpleFeatures.threatCompact)
 loadPack();assert(not ns:FeatureHidden('damageMeter'))
end)
test('meters load and register without optional analytics; no duplicate registrations with pack',function()
 local ns=fixture();assert(loadfile('FantasyGlassUI/Warnings.lua'))('FantasyGlassUI',ns)
 for _,name in ipairs({'DamageMeter','ThreatMeter'}) do assert(loadfile('FantasyGlassUI/'..name..'.lua'))('FantasyGlassUI',ns) end
 assert(ns:ReforgedFeatureAvailable('damageMeter') and ns:ReforgedFeatureAvailable('threatMeter'))
 assert(type(ns.ThreatOnTarget)=='function' and type(ns.MeterRowsThatFit)=='function')
 loadPack();local counts={};for _,m in ipairs(ns.modules)do counts[m.key]=(counts[m.key] or 0)+1 end
 assert(counts.damageMeter==1 and counts.threatMeter==1)
end)
test('DEV01 snapshot restores previously enabled meters without disabling a current meter',function()
 local ns=fixture();ns.db.damageMeter=false;ns.db.threatMeter=true;ns.db.reforgedScopeBefore={damageMeter=true,threatMeter=false}
 assert(ns:ReforgedFocusProfile(true)==1 and ns.db.damageMeter and ns.db.threatMeter)
end)
test('missing optional analytics hidden from tool search; returns when installed',function()
 local ns=fixture();assert(loadfile('FantasyGlassUI/ToolRegistry.lua'))('FantasyGlassUI',ns)
 assert(#ns.toolsRegistry.search('briefing')==0);loadPack();assert(#ns.toolsRegistry.search('briefing')==1)
end)
print(count..' Reforged contract tests passed')
-- Locale table completeness check using the actual load-on-demand localization catalog.
local ns={locales={}};_G.FantasyGlassUI=ns;(function() for l in io.lines('FantasyGlassUI_Locales/FantasyGlassUI_Locales.toc') do local f=l:gsub('%s+$','') if f:match('%.lua$') then assert(loadfile((('FantasyGlassUI_Locales/'..f):gsub('\\','/'))))() end end end)()
for _,lang in ipairs({'deDE','frFR','esES','ruRU','ptBR','itIT','koKR','zhCN'})do
 for _,k in ipairs({'Appearance','HUD','World','System','Focus on interface','Restore previous switches','This tool requires the optional Fantasy Glass UI - analytics addon.'})do assert(type(ns.locales[lang][k])=='string' and ns.locales[lang][k]~='',lang..':'..k) end
end
print('PASS Reforged: focused labels available in eight base languages')
