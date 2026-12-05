-- SavedVariables regression tests using actual source excerpts and the full Prices module.
-- Synthetic data, no actual account information. All client functions below are mocks.
local function read(path) local f=assert(io.open(path,'r')); local s=f:read('*a');f:close();return s end
local core=read('FantasyGlassUI/Core.lua')
local function section(s,a,b) local i=assert(s:find(a,1,true),a);local j=assert(s:find(b,i+#a,true),b);return s:sub(i,j-1) end
local function tableSection(s,name) return assert(s:match('('..name:gsub('%.','%%.')..' = %{.-\n%})'),name) end
local function compile(s,ns) return assert((loadstring or load)('local ns=...\n'..s))(ns) end
local function copy(v) if type(v)~='table' then return v end;local out={};for k,x in pairs(v)do out[k]=copy(x)end;return out end
local function same(a,b) if type(a)~=type(b)then return false end;if type(a)~='table'then return a==b end;for k,v in pairs(a)do if not same(v,b[k])then return false end end;for k in pairs(b)do if a[k]==nil then return false end end;return true end
local function eq(a,b,msg) assert(same(a,b),msg or tostring(a)..' ~= '..tostring(b)) end
local passed,failed=0,0
local function test(name,fn) local ok,e=pcall(fn);if ok then passed=passed+1;print('PASS '..name)else failed=failed+1;print('FAIL '..name..' : '..tostring(e))end end
format=string.format
local clock=1733000000
local who='Tester';local combat=false
function time()return clock end
function GetBuildInfo()return 'Forever','1','date',16001 end
function UnitName()return who end
function GetRealmName()return 'FixtureRealm' end
function UnitClass()return 'Mage','MAGE' end
function UnitFactionGroup()return 'Alliance' end
function InCombatLockdown()return combat end
function CreateFrame()return {RegisterEvent=function()end,UnregisterEvent=function()end,SetScript=function()end,Hide=function()end,Show=function()end}end
local function noop()end
local function newns()
 local n={version='14.6.0',Guard=function(_,_,fn)return fn end,IsSecret=function()return false end,GoldYield=noop,Today=function()return 20261204 end,Print=noop,Tr=function(_,x)return x end,GoldJob=function(fn)fn()end,NewModule=noop,OnTheme=noop,AddReportSection=noop}
 compile(tableSection(core,'ns.defaults')..'\n'..tableSection(core,'ns.themes'),n)
 compile(section(core,'ns.RUNIC_TO_CELESTIAL =','-- /fgui theme <a retired theme'),n)
 n.ThemeName=function(_,k)return k end
 compile(section(core,'function ns:CharKey()','function ns:After('),n)
 compile(section(read('FantasyGlassUI/Profiles.lua'),'local function DeepCopy','-- Encoding:')..'\nns.DeepCopy=function(v)return DeepCopy(v)end',n)
 compile(section(read('FantasyGlassUI/AltSetup.lua'),'ns.CLASS_ROLES =','do  -- say what was done'),n)
 compile(section(read('FantasyGlassUI/Data.lua'),'local floor = math.floor','function ns:DataTidyShow'),n)
 n.builtinGuides={}
 compile(section(read('FantasyGlassUI/Safety.lua'),'local function Copy(v)','-- /fgui reset:'),n)
 compile(section(read('FantasyGlassUI/Economy.lua'),'function ns.AuctionHistoryAdd','function ns.AuctionSeenText'),n)
 assert(loadfile('FantasyGlassUI/Prices.lua'))('FantasyGlassUI',n)
 n.nextRuntime={readable=function()return true end,number=function(v)if type(v)=='number' and v==v and math.abs(v)<math.huge then return v end end,string=function(v)return type(v)=='string' and v or nil end}
 assert(loadfile('FantasyGlassUI/IntegrationData.lua'))('FantasyGlassUI',n)
 return n
end
local function init(n,root) FantasyGlassUIDB=root;n:InitDB();return FantasyGlassUIDB end
local function profile(n) local p=copy(n.defaults);p.design=4;p.bagSections1301=true;p.theme='MIDNIGHT';p.accent='CUSTOM';p.fontStyle='GLASS';p.reduceMotion=true;p.autoSell=false;p.crashReports=false;p.pos={Player={'CENTER','CENTER',40,70}};p.scale={Player=1.2};p.customThemes={MyTheme={style='GLASS',accent='AZURE'}};p.layouts={Custom={a={1,2,3}}};p.clickCast={LEFT='target'};p.futureSetting={nested={true,false,7}};return p end
local key='Tester - FixtureRealm';local alt='Alt - FixtureRealm'
local function account(p,version)
 return {seenVersion=version,profiles={Default=p,Alt={design=4,theme='FROSTED',accent='AZURE',bagSections1301=true,autoSell=false}},chars={[key]='Default',[alt]='Alt'},mainChar=key,altCopy=false,mailRules={['cloth']={to='Alt'}},mailTo={Alt='Alt'},guides={Custom={{kind='do',text='Find trainer'}}},guideState={Custom={step=2}},plannerProgress={level=30,done={[1]=true}},goldLedger={{day=20261201,amount=10000}},nextFishing={version=1,maps={[1]={windows=9}},sessions={{total=9}}},integration={schema=1,characters={Tester={level=30}}},prices={v=1,migrated=true,houses={['FixtureRealm|Alliance']={items={[7]={price=120,day=20261201}}}}},inventory={chars={Tester={bags={7}}}},futureUnknown={nested={a=false,b=42}}}
end
local untouched={'guides','guideState','plannerProgress','goldLedger','nextFishing','integration','prices','inventory','futureUnknown','mailRules','mailTo','chars','mainChar','altCopy'}
local stale={fadeMicro=true,ownFont=true,modernFont=true,hideGryphons=true,squareMinimap=true,hudPos=true,bagGrid=true,classColorHealth=true,darkFrames=true,castBar=true,buffs=true,bags=true,themeHideLookalikes=true}
test('fresh install fills defaults and records client schema',function()local n=newns();local root=init(n,nil);eq(n.freshInstall,true);eq(n.profile,'Default');eq(root.chars[key],'Default');eq(root.aurasLocked,true);eq(n.db.design,4)end)
test('modern custom profile retains explicit false, nested layouts and extension data',function()local n=newns();local root=account(profile(n),'14.5.0');local old=copy(root);init(n,root);for _,k in ipairs(untouched)do eq(root[k],old[k],k)end;for k,v in pairs(old.profiles.Default)do eq(n.db[k],v,'changed setting '..k)end;eq(type(n.db.bagAssign),'table');eq(type(n.db.classColors),'table')end)
test('active non-default profile selected without resetting other profiles',function()local n=newns();local root=account(profile(n),'14.5.0');root.chars[key]='Alt';local p=copy(root.profiles.Default);init(n,root);eq(n.profile,'Alt');eq(n.db,root.profiles.Alt);eq(root.profiles.Default,p)end)
test('repeat login after successful version update is idempotent',function()local n=newns();local root=account(profile(n),'14.5.0');init(n,root);root.seenVersion='14.6.0';local before=copy(root);init(newns(),root);eq(root,before)end)
test('same-day reload does not replace completed daily backup',function()local n=newns();local root=account(profile(n),'14.6.0');init(n,root);local b=copy(root.backups.daily);root.profiles.Default.autoSell=true;init(newns(),root);eq(root.backups.daily,b)end)
test('explicit all-off bag preferences remain off when migration already marked',function()local n=newns();local p=profile(n);for _,k in ipairs({'bagSecUpgrades','bagSecSets','bagSecBoE','bagSecMats','bagSecConsumables','bagSecRecipes'})do p[k]=false end;init(n,account(p,'14.5.0'));eq(n.db.bagSecUpgrades,false);eq(n.db.bagSecRecipes,false)end)
test('unmarked historical bag defaults migrate once',function()local n=newns();local p=profile(n);p.bagSections1301=nil;for _,k in ipairs({'bagSecUpgrades','bagSecSets','bagSecBoE','bagSecMats','bagSecConsumables','bagSecRecipes'})do p[k]=false end;local r=account(p,'13.0.0');init(n,r);eq(n.db.bagSecUpgrades,true);eq(n.db.bagSections1301,true);n.db.bagSecUpgrades=false;r.seenVersion='14.6.0';init(newns(),r);eq(r.profiles.Default.bagSecUpgrades,false)end)
test('retired themes map across profiles, lists and usage without losing custom accent',function()local n=newns();local p=profile(n);p.theme='AMETHYST';p.favoriteThemes={'AMETHYST','ORCHID'};p.placeThemes={city='JADE'};p.windowThemes={bag='C_QUIET'};local r=account(p,'13.5.23');r.profiles.Alt.theme='DEEPSEA';r.charThemes={[alt]={'AMETHYST','CUSTOM'}};r.themeUse={C_MOON=5,C_QUIET=3};init(n,r);eq(p.theme,'ORCHID');eq(p.accent,'CUSTOM');eq(p.favoriteThemes,{'ORCHID'});eq(p.placeThemes.city,'FERALAS');eq(p.windowThemes.bag,'C_MOON');eq(r.profiles.Alt.theme,'OCEAN');eq(r.charThemes[alt],{'ORCHID','CUSTOM'});eq(r.themeUse.C_MOON,8)end)
test('runic themes and custom runic definitions migrate',function()local n=newns();local p=profile(n);p.theme='R_JADE';p.placeThemes={city='R_FROST'};p.customThemes.MyTheme.style='RUNIC';init(n,account(p,'11.10'));eq(p.theme,'C_AURORA');eq(p.placeThemes.city,'C_WINTER');eq(p.customThemes.MyTheme.style,'CELESTIAL')end)
test('older design resets visual defaults deliberately but retains unrelated settings',function()local n=newns();local p=profile(n);p.design=3;p.fadeMicro=false;p.microMode=nil;init(n,account(p,'8.0'));eq(p.design,4);eq(p.theme,'SMOKE');eq(p.accent,'AZURE');eq(p.microMode,'SHOW');eq(p.autoSell,false);eq(p.fadeMicro,nil)end)
test('damaged containers quarantined while account data stays intact',function()local n=newns();local root={profiles='broken',chars=22,nextFishing={version=1,maps={}},futureUnknown={a=2}};init(n,root);eq(root.damagedProfiles,'broken');eq(root.damagedChars,22);eq(root.futureUnknown,{a=2});eq(root.nextFishing,{version=1,maps={}})end)
test('pre-profile settings remain at root rather than being discarded',function()local n=newns();local r={legacyFlag=false,legacyTheme='AMETHYST',futureUnknown={x=7}};init(n,r);eq(r.legacyFlag,false);eq(r.legacyTheme,'AMETHYST');eq(r.futureUnknown,{x=7});eq(n.settingsReset,true)end)
test('invalid default is quarantined and alternate profile retained',function()local n=newns();local r=account(profile(n),'14.5.0');r.profiles.Default='broken';r.chars[key]='Alt';local old=copy(r.profiles.Alt);init(n,r);eq(r.damagedDefaultProfile,'broken');eq(n.profile,'Alt');eq(n.db.theme,old.theme)end)
test('backups retain older settings and records independently; restore and undo',function()local n=newns();local r=account(profile(n),'14.5.0');local old=copy(r);init(n,r);local b=r.backups.update;eq(b.profiles,old.profiles);r.profiles.Default.autoSell=true;r.guides.Custom[1].text='Changed';eq(b.profiles.Default.autoSell,false);eq(b.records.guides,old.guides);assert(n:RestoreBackup('update'));eq(r.profiles,old.profiles);eq(r.guides,old.guides);assert(n:RestoreBackup('restore'));eq(r.profiles.Default.autoSell,true);eq(r.guides.Custom[1].text,'Changed')end)
test('combat prevents backup restoration',function()local n=newns();local r=account(profile(n),'14.5.0');init(n,r);combat=true;local before=copy(r);local ok=n:RestoreBackup('update');combat=false;eq(ok,false);eq(r,before)end)
test('unfinished record copy is not restored as complete data',function()local n=newns();local jobs={};n.GoldJob=function(fn)jobs[#jobs+1]=fn end;local r=account(profile(n),'14.5.0');init(n,r);eq(n.BackupRecords(r.backups,'update'),nil);r.guides.Custom[1].text='Live';assert(n:RestoreBackup('update'));eq(r.guides.Custom[1].text,'Live');assert(#jobs==1)end)
test('future schema store remains untouched and declined',function()local n=newns();local r=account(profile(n),'14.5.0');r.integration={schema=99,unknown={1,2,3}};r.nextFishing={version=99,unknown={9}};local old=copy(r);init(n,r);eq(n.integrationData.store(nil,true),nil);eq(n.integrationData.section(r,'nextFishing','version',1,true),nil);eq(r.integration,old.integration);eq(r.nextFishing,old.nextFishing)end)
test('legacy auction migration preserves latest price, merged history and other house',function()local n=newns();local other={items={[9]={price=50,day=20261201}}};local root={auctionSeen={[7]={price=80,day=20261203,hist={[20261202]=100,[20261203]=80}}},prices={v=1,houses={['FixtureRealm|Alliance']={items={[7]={price=90,day=20261202,hist={[20261202]=90},listed=2}}},['FixtureRealm|Horde']=other}}};eq(n.PricesMigrate(root,'FixtureRealm|Alliance'),1);local e=root.prices.houses['FixtureRealm|Alliance'].items[7];eq(e.price,80);eq(e.hist[20261202],90);eq(e.hist[20261203],80);eq(e.listed,2);eq(root.prices.houses['FixtureRealm|Horde'],other);eq(root.auctionSeen,nil);eq(n.PricesMigrate(root,'FixtureRealm|Alliance'),0)end)
test('legacy auction rows retained until house identity available',function()local n=newns();local r={auctionSeen={[7]={price=50,day=20261201}}};local before=copy(r);eq(n.PricesMigrate(r,nil),0);eq(r,before)end)
-- Additional fault-oriented assertions: distinguish actual failures from intentional migration policy.
test('retired active profile has the promised one-time migration notice',function()local n=newns();local p=profile(n);p.theme='AMETHYST';local r=account(p,'13.5.23');init(n,r);eq(p.theme,'ORCHID');assert(r.retiredMoves and r.retiredMoves['p:Default'],'active retired theme notice lost before migration records it')end)
test('malformed legacy auction rows are retained for recovery',function()local n=newns();local r={auctionSeen={[7]={price=50,day=20261201},[8]={price='bad',day=20261201}}};n.PricesMigrate(r,'FixtureRealm|Alliance');assert(r.auctionSeen and r.auctionSeen[8],'unmigratable row removed without recovery record')end)
test('active retired theme records old pair and uses matching twin accent',function()
 local n=newns();local p=profile(n);p.theme='AMETHYST';p.accent='ORCHID';local r=account(p,'14.5.0');init(n,r);eq(p.theme,'ORCHID');eq(p.accent,n.themes.ORCHID.accent);eq(r.retiredMoves['p:Default'],{'AMETHYST','ORCHID'});eq(r.backups.update.profiles.Default.theme,'AMETHYST');eq(r.backups.update.profiles.Default.accent,'ORCHID')
end)
test('retired notice is delivered only once and persisted through reload',function()
 local n=newns();local p=profile(n);p.theme='AMETHYST';local r=account(p,'14.5.0');init(n,r);local calls=0;n.Print=function(_,text,old,new)calls=calls+1;eq(old,'Glass: Amethyst');eq(new,'ORCHID')end;local old,new=n:RetiredThemeNote();eq(old,'AMETHYST');eq(new,'ORCHID');eq(n.retiredShowTwin,'AMETHYST');eq(r.retiredThemesTold,true);eq(r.retiredMoves,nil);eq(n:RetiredThemeNote(),nil);local n2=newns();n2.Print=n.Print;init(n2,r);eq(n2:RetiredThemeNote(),nil);eq(calls,1)
end)
test('failed retired notice delivery remains pending on reload',function()
 local n=newns();local p=profile(n);p.theme='JADE';local r=account(p,'14.5.0');init(n,r);n.Print=function()error('chat unavailable')end;eq(n:RetiredThemeNote(),nil);eq(r.retiredThemesTold,nil);eq(r.retiredMoves['p:Default'],{'JADE','FERALAS'});n.Print=function()return false end;eq(n:RetiredThemeNote(),nil);eq(r.retiredThemesTold,nil);local n2=newns();init(n2,r);eq(n2:RetiredThemeNote(),'JADE');eq(r.retiredThemesTold,true)
end)
test('intentional old-design reset does not create a misleading retirement notice',function()
 local n=newns();local p=profile(n);p.design=3;p.theme='AMETHYST';local r=account(p,'8.0');init(n,r);eq(p.theme,'SMOKE');eq(r.retiredMoves,nil);eq(n:RetiredThemeNote(),nil)
end)
test('active alternate profile retirement is recorded and inactive data preserved',function()
 local n=newns();local r=account(profile(n),'14.5.0');r.chars[key]='Alt';r.profiles.Alt.theme='DEEPSEA';r.profiles.Alt.accent='CUSTOM';local old=copy(r.profiles.Default);init(n,r);eq(n.profile,'Alt');eq(r.profiles.Default,old);eq(n.db.theme,'OCEAN');eq(n.db.accent,'CUSTOM');eq(r.retiredMoves['p:Alt'],{'DEEPSEA','OCEAN'});eq(n:RetiredThemeNote(),'DEEPSEA')
end)
test('character retirement takes precedence over profile notice',function()
 local n=newns();local p=profile(n);p.theme='AMETHYST';local r=account(p,'14.5.0');r.charThemes={[key]={'JADE','CUSTOM'}};init(n,r);eq(r.retiredMoves['c:'..key],{'JADE','FERALAS'});eq(n:RetiredThemeNote(),'JADE')
end)
test('already acknowledged accounts do not receive another retirement notice',function()
 local n=newns();local p=profile(n);p.theme='AMETHYST';local r=account(p,'14.5.0');r.retiredThemesTold=true;init(n,r);eq(p.theme,'ORCHID');eq(r.retiredMoves,nil);eq(n:RetiredThemeNote(),nil)
end)
test('mixed auction rows preserve invalid originals while migrating valid ones',function()
 local n=newns();local raw={price='bad',day=20261201};local r={auctionSeen={[7]={price=50,day=20261201},[8]=raw,[9]='broken'}};eq(n.PricesMigrate(r,'FixtureRealm|Alliance'),1);eq(r.prices.migrated,true);eq(r.prices.houses['FixtureRealm|Alliance'].items[7].price,50);eq(r.auctionSeen,{[8]=raw,[9]='broken'});eq(r.auctionSeen[8]==raw,true);n.root=r;eq(n.PriceItems()[8],nil);eq(n.PriceEntry(8),nil);eq(n.PriceEntry(7).price,50);local before=copy(r);eq(n.PricesMigrate(r,'FixtureRealm|Horde'),0);eq(r,before)
end)
test('partially malformed history preserves original and migrates usable history',function()
 local n=newns();local e={price=70,day=20261204,hist={[20261201]=90,[20261202]='bad',[20260229]=80,[20240229]=110,other=10},futureField={value=8}};local before=copy(e);local r={auctionSeen={[7]=e}};eq(n.PricesMigrate(r,'FixtureRealm|Alliance'),1);local clean=r.prices.houses['FixtureRealm|Alliance'].items[7];eq(clean,{price=70,day=20261204,hist={[20261201]=90,[20240229]=110}});eq(r.auctionSeen[7],before);clean.hist[20261201]=5;eq(r.auctionSeen[7],before)
end)
test('invalid item identifiers and dates never enter live price store',function()
 local n=newns();local old={['7']={price=50,day=20261201},[1.5]={price=50,day=20261201},[math.huge]={price=50,day=20261201},[0]={price=50,day=20261201},[8]={price=-1,day=20261201},[9]={price=math.huge,day=20261201},[10]={price=50,day=20261301},[11]={price=50,day=20260229},[12]={price=50,day=0},[13]={price=50,day=20261201.5}};local before=copy(old);local r={auctionSeen=old};eq(n.PricesMigrate(r,'FixtureRealm|Alliance'),0);eq(r.auctionSeen,before);eq(r.prices.houses,nil);eq(r.prices.migrated,true)
end)
test('nonfinite NaN price remains recovery-only',function()
 local n=newns();local raw={price=0/0,day=20261201};local r={auctionSeen={[7]=raw}};eq(n.PricesMigrate(r,'FixtureRealm|Alliance'),0);assert(r.auctionSeen[7]==raw and raw.price~=raw.price);eq(r.prices.houses,nil)
end)
test('malformed history container is not discarded',function()
 local n=newns();local raw={price=80,day=20261201,hist='broken'};local r={auctionSeen={[7]=raw}};eq(n.PricesMigrate(r,'FixtureRealm|Alliance'),1);eq(r.auctionSeen[7],raw);eq(r.prices.houses['FixtureRealm|Alliance'].items[7],{price=80,day=20261201})
end)
test('corrupted legacy container is retained across repeated migrations',function()
 local n=newns();for _,v in ipairs({'broken',false,42})do local r={auctionSeen=v};eq(n.PricesMigrate(r,'FixtureRealm|Alliance'),0);eq(r.auctionSeen,v);eq(r.prices.migrated,true);eq(n.PricesMigrate(r,'FixtureRealm|Horde'),0);eq(r.auctionSeen,v)end
end)
test('unknown house does not change legacy data or set completion marker',function()
 local n=newns();local r={auctionSeen={[7]={price=80,day=20261201}}};local before=copy(r);eq(n.PricesMigrate(r,''),0);eq(r,before);eq(n.PricesMigrate(r,nil),0);eq(r,before)
end)
test('character tidy cannot remove quarantined auction data',function()
 local n=newns();local raw={price='bad',day=20261201};local r={auctionSeen={[alt]=raw},prices={migrated=true},chars={[alt]='Alt'},charSeen={[alt]=1}};local now=1800000000;local finds=n.DataTidyFind(r,now,20261204,key);assert(#finds>0);for _,f in ipairs(finds)do for _,rec in ipairs(f.records or {})do assert(rec.store~='auctionSeen')end end;eq(n.DataPartOf('auctionSeen'),'prices');n.DataTidyRemove(r,finds,now,20261204,false);eq(r.auctionSeen[alt],raw)
end)
print('RESULT '..passed..' passed, '..failed..' failed');assert(failed==0,failed..' SavedVariables upgrade failures')
