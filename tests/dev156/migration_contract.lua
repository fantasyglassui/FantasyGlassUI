-- Actual core, profile and backup code; minimal client mocks.
format=string.format
local count=0
local function test(name,fn) fn();count=count+1;print('PASS migration: '..name) end
local function fixture(root)
 local ns={};local login;local frames={}
 function CreateFrame() local f={};function f:RegisterEvent(e) if e=='PLAYER_LOGIN' then login=self end end;function f:SetScript(k,v) self[k]=v end;setmetatable(f,{__index=function()return function()end end});frames[#frames+1]=f;return f end
 SlashCmdList={};function GetBuildInfo()return '','','',16001 end
 function UnitName()return 'Tester'end;function GetRealmName()return 'Realm'end
 function InCombatLockdown()return false end
 DEFAULT_CHAT_FRAME={AddMessage=function()end};C_AddOns={IsAddOnLoaded=function()return false end}
 FantasyGlassUIDB=root
 ns.Guard=function(_,_,fn)return fn end
 for _,f in ipairs({'ClientValues','TaintLedger','AddonLoader','Core','Profiles'}) do assert(loadfile('FantasyGlassUI/'..f..'.lua'))('FantasyGlassUI',ns) end
 ns.Guard=function(_,_,fn)return fn end;ns.GoldJob=function(fn)fn()end;ns.GoldYield=function()end
 ns.DataKeys=function(t)local k={};for x in pairs(t)do k[#k+1]=x end;return k end;ns.DataSize=function()return 100 end
 assert(loadfile('FantasyGlassUI/Safety.lua'))('FantasyGlassUI',ns)
 return ns,login
end
test('old flat root preserves unknown and Nexus records',function()
 local data={theme='SMOKE',nexusWorkbench={schema=1},future={value=7}};local ns=fixture(data);assert(ns:InitDB()==data.profiles.Default);assert(data.future.value==7 and data.nexusWorkbench.schema==1 and data.theme=='SMOKE');assert(ns.settingsReset and ns.freshInstall);assert(ns:InitDB()==ns.db)
end)
test('malformed root sections preserved and default usable',function()
 local root={profiles='damaged',chars=false};local ns=fixture(root);assert(ns:InitDB());assert(root.damagedProfiles=='damaged' and root.damagedChars==false);assert(root.chars['Tester - Realm']=='Default')
 local r={profiles={Default=42},chars={['Tester - Realm']='missing'}};ns=fixture(r);assert(ns:InitDB());assert(r.damagedDefaultProfile==42 and ns.profile=='Default')
end)
test('invalid new character profile result safely falls back',function()
 local root={profiles={Default={design=4}},chars={}};local ns=fixture(root);ns.NewCharacterProfile=function()return 'missing' end;assert(ns:InitDB()==root.profiles.Default);assert(ns.profile=='Default')
end)
test('retired themes and bag migration preserve backup and are idempotent',function()
 local p={design=4,theme='C_QUIET',accent='PLATINUM',bagSecUpgrades=false,bagSecSets=false,bagSecBoE=false,bagSecMats=false,bagSecConsumables=false,bagSecRecipes=false};local root={seenVersion='14.6.0',profiles={Default=p},chars={}};local ns=fixture(root);ns:InitDB();assert(p.theme=='C_MOON' and p.bagSecUpgrades==true and p.bagSections1301);assert(root.retiredMoves['p:Default'][1]=='C_QUIET');assert(root.backups.update.profiles.Default.theme=='C_QUIET');assert(not ns.MigrateBagSections(p));ns.MigrateRetiredThemes(root);assert(p.theme=='C_MOON')
end)
test('Nexus records included in completed update and daily backups',function()
 local root={seenVersion='14.6.0',profiles={Default={}},chars={},nexusWorkbench={schema=1,notes={a={label='original'}}},prices={item=2}};local ns=fixture(root);ns:TakeBackups(root,123);local u=assert(ns.BackupRecords(root.backups,'update'));local d=assert(ns.BackupRecords(root.backups,'daily'));assert(u==d and u.nexusWorkbench.notes.a.label=='original' and u.prices==nil);root.nexusWorkbench.notes.a.label='changed';assert(u.nexusWorkbench.notes.a.label=='original')
end)
test('old StylishUI blocks before any database initialization',function()
 local root={legacy=true};local ns,login=fixture(root);C_AddOns.IsAddOnLoaded=function(name)return name=='StylishUI'end;login.OnEvent(login,'PLAYER_LOGIN');assert(ns.oldCopy and ns.db==nil and root.profiles==nil and root.backups==nil)
end)
test('safe-mode login handles unavailable addon API',function()
 local root={safeMode=true,profiles={Default={}},chars={}};local ns,login=fixture(root);C_AddOns=nil;ns.ApplyTheme=function()end;ns.After=function()end;login.OnEvent(login,'PLAYER_LOGIN');assert(ns.safeMode and ns.db==root.profiles.Default)
end)
test('restored Nexus data does not alias backup before reload',function()
 local root={seenVersion='14.6.0',profiles={Default={}},chars={},nexusWorkbench={schema=1,notes={a={label='original'}}}};local ns=fixture(root);ns:InitDB();local saved=assert(ns.BackupRecords(root.backups,'update'));root.nexusWorkbench.notes.a.label='live';assert(ns:RestoreBackup('update'));assert(root.nexusWorkbench.notes.a.label=='original');root.nexusWorkbench.notes.a.label='edited';assert(saved.nexusWorkbench.notes.a.label=='original');assert(root.backups.restore.records.nexusWorkbench.notes.a.label=='live')
end)
test('duplicate login cannot initialize database or theme twice',function()
 local root={safeMode=true,profiles={Default={}},chars={}};local ns,login=fixture(root);local hits=0;ns.ApplyTheme=function()hits=hits+1 end;ns.After=function()end;login.OnEvent(login,'PLAYER_LOGIN');login.OnEvent(login,'PLAYER_LOGIN');assert(hits==1 and ns.safeMode)
end)
print(count..' migration contract tests passed')
