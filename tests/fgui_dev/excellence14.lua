-- Regression fixtures for integration hardening; no live-client claims.
local ns={root={},db={},toolCommands={},helpLines={},version='13.5.23',Tr=function(_,x)return x end,PrintRaw=function()end,Print=function()end}
local combat,now=false,100
function InCombatLockdown() return combat end
function GetTime() return now end
function time() return 1700000000 end
function GetBuildInfo() return '1.60.1','71037','date',16001 end
format=string.format
strtrim=function(s) return s:match("^%s*(.-)%s*$") end
local frames,Methods={},{}
function Methods:SetScript(k,v) self.scripts[k]=v end
function Methods:HookScript(k,v) local old=self.scripts[k]; self.scripts[k]=function(...) if old then old(...) end; v(...) end end
function Methods:RegisterEvent(k) self.events[k]=true end
function Methods:UnregisterEvent(k) self.events[k]=nil end
function Methods:SetSize(w,h) self.w=w; self.h=h end
function Methods:SetWidth(w) self.w=w end
function Methods:SetHeight(h) self.h=h end
function Methods:GetWidth() return self.w end
function Methods:GetHeight() return self.h end
function Methods:SetText(t) self.text=t end
function Methods:GetText() return self.text end
function Methods:Show() self.shown=true end
function Methods:Hide() self.shown=false end
function Methods:IsShown() return self.shown end
function Methods:SetShown(v) self.shown=v end
function Methods:IsForbidden() return false end
function Methods:IsProtected() return false end
function Methods:CreateTexture() return CreateFrame() end
function Methods:CreateFontString() return CreateFrame() end
for _,k in ipairs({'SetPoint','SetBackdrop','SetFrameStrata','SetClampedToScreen','EnableMouse','SetMovable','RegisterForDrag','SetWordWrap','SetMaxLines','SetTexture','SetAllPoints','RegisterForClicks','ClearAllPoints','SetVertexColor','StopMovingOrSizing','SetResizable','SetResizeBounds','SetNormalTexture','SetAlpha','StartSizing'}) do Methods[k]=function()end end
function CreateFrame() local f=setmetatable({scripts={},events={},w=100,h=100,shown=true},{__index=Methods}); frames[#frames+1]=f; return f end
UIParent=CreateFrame(); UIParent:SetSize(1920,1080)
ns.IsSecret=function() return false end
ns.CharKey=function() return 'PrivateName' end
ns.Guard=function(_,_,f)return f end
for _,k in ipairs({'Paint','Unpaint','Dress','UISound'}) do ns[k]=function()end end
ns.NewText=function()return CreateFrame()end; ns.CreateButton=ns.NewText
ns.ScrollArea=function(_,_,w,h) local a,b=CreateFrame(),CreateFrame(); a:SetSize(w,h); a.offset=0; function a:SetContentHeight(n) self.content=n end; return a,b end
local function load(n) assert(loadfile('FantasyGlassUI/'..n..'.lua'))('FantasyGlassUI',ns) end
for _,n in ipairs({'ToolRegistry','API','Profiles','NextRuntime','NextGathering','NextEconomy','NextAPI','RoadmapCore','IntegrationData','Lists','Safety','IntegrationServices','FinalIntegration'}) do load(n) end
local R,H,D,I,F,X=ns.nextRuntime,ns.roadmap,ns.integrationData,ns.integration,ns.finalIntegration,ns.api.Extensions
local n=0; local function test(name,fn) fn(); n=n+1; print('PASS excellence: '..name) end
local function reg(k,deps,start) assert(H.register(k,{requires=deps,start=start or function()end})) end
local function read(path) local f=assert(io.open(path));local s=f:read('*a');f:close();return s end
local compile=loadstring or _G.load
local function testSource(path,pattern,env,tail)
    local code=assert(read('FantasyGlassUI/'..path):match(pattern))
    return assert(compile('local ns, engine=...\n'..code..(tail or '')))(ns,env)
end
test('explicit false cleanup is retryable in reverse registration order',function()
 local trace,fail={},true;reg('cleanupOrder',{},function(own)
  own(function()trace[#trace+1]='first';if fail then return false end end)
  own(function()trace[#trace+1]='second';if fail then return false end end)
 end);assert(H.enable('cleanupOrder'));assert(not H.disable('cleanupOrder'));assert(H.modules().cleanupOrder.state=='cleanup-failed');fail=false;assert(H.disable('cleanupOrder'));assert(table.concat(trace,',')=='second,first,second,first')
end)
test('sparse and non-array dependencies rejected',function()
 for _,d in ipairs({{[2]='a'},{[1]='a',extra='b'},{[1]='a',[3]='b'},{[0]='a'}}) do assert(not H.register('badDeps',{requires=d,start=function()end})) end
end)
test('disabled scheduler callbacks remain suspended until explicit reset',function()
 local count=0;local off=R.every('broken-job',1,function()count=count+1;error('expected')end)
 for _=1,10 do now=now+1;R.tick() end;assert(count==3 and R.stats()['broken-job'].disabled);assert(R.reset('broken-job'));now=now+1;R.tick();assert(count==4);assert(off())
end)
test('exact equality preserves false and distinguishes typed keys',function()
 assert(D.equal(false,false) and D.equal(nil,nil) and not D.equal(false,nil) and D.equal({x={false,2}},{x={false,2}}));assert(not D.equal({[1]='x'},{['1']='x'}));assert(not D.equal({x={false}},{x={true}}))
end)
test('exact equality rejects cyclic or unsupported structures',function()local a={};a.a=a;assert(not D.equal(a,a));assert(not D.equal({f=function()end},{f=function()end}))end)
test('history snapshots follow selected profile rather than prior profile',function()
 ns.root.history=nil;ns.profile='One';ns.db={switch=false};ns:NoteSettingChanges();ns.profile='Two';ns.db={switch=true};assert(ns:NoteSettingChanges()==0);assert(#ns.root.history.Two.changes==0);ns.db.switch=false;assert(ns:NoteSettingChanges()==1);assert(ns:UndoSettingChange(1) and ns.db.switch==true)
end)
test('nested edits with identical abbreviated display are recorded',function()
 ns.profile='Nested';ns.db={group={inner={v={a=1}}}};ns:NoteSettingChanges();ns.db.group.inner.v.a=2;assert(ns:NoteSettingChanges()==1);assert(ns:UndoSettingChange(1));assert(ns.db.group.inner.v.a==1);assert(ns:RedoSettingChange() and ns.db.group.inner.v.a==2)
end)
test('deleted ambiguous numeric-string setting is not restored as numeric key',function()
 ns.profile='NumericString';ns.db={group={['1']=false}};ns:NoteSettingChanges();ns.db.group['1']=nil;assert(ns:NoteSettingChanges()==1);assert(not ns:UndoSettingChange(1));assert(next(ns.db.group)==nil)
end)
test('sparse histories rejected without append or backup mutation',function()
 ns.root.integration=nil;local a=assert(D.get('characters','Fixture',true));a[1]={day=1};a[3]={day=3};assert(not D.append('characters','Fixture',{day=4},true));assert(not D.backup('characters'));assert(a[1].day==1 and a[3].day==3 and a[2]==nil)
end)
test('invalid append does not create a storage root',function()ns.root.integration=nil;assert(not D.append('characters','Fixture',{day='bad'},true));assert(ns.root.integration==nil)end)
test('schema health rejects invalid preferences and archive rows',function()
 assert(D.validateSection('preferences',{characters=30,guideVersions=5,trackCharacters=false}));assert(not D.validateSection('preferences',{characters=61}));assert(not D.validateSection('preferences',{trackCharacters='yes'}));assert(not D.validateSection('weekly',{A={[1]={samples=1}}}));assert(D.validateSection('weekly',{A={[1]={samples=1,metrics={}}}}))
end)
-- (15.6) A malformed live section is no longer a dead end: a verified backup restores it, and the exact damaged
-- contents are kept in a recovery quarantine (one slot per section) instead of being overwritten or used as the undo backup.
test('restore of malformed destination needs a verified backup and keeps the damaged data in quarantine',function()
 ns.root.integration=nil;assert(D.append('characters','Fixture',{day=1},true));assert(D.backup('characters'));local a=D.get('characters','Fixture');a[3]={day=3};assert(D.report()[1].healthy==false)
 local root=ns.root.integration;local checks=root.backupChecksums;root.backupChecksums=nil
 assert(not D.restore('characters','CONFIRM'));assert(a[3].day==3 and D.get('characters','Fixture')==a)
 root.backupChecksums=checks;root.recoveryQuarantine={characters={data={},digest='occupied'}}
 assert(not D.restore('characters','CONFIRM'));assert(a[3].day==3 and D.get('characters','Fixture')==a)
 root.recoveryQuarantine=nil
 assert(D.restore('characters','CONFIRM'));assert(D.report()[1].healthy==true)
 local now=D.get('characters','Fixture');assert(now~=a and now[1].day==1 and now[3]==nil)
 local q=root.recoveryQuarantine.characters;assert(q.data.Fixture[3].day==3 and q.data.Fixture[1].day==1 and q.digest==D.digest(q.data))
 assert(root.backups.characters.Fixture[1].day==1 and root.backups.characters.Fixture[3]==nil)
 assert(D.restore('characters','CONFIRM'));assert(root.recoveryQuarantine.characters==q)
end)
test('compaction refuses nonnumeric metric rather than silently dropping it',function()
 ns.root.integration=nil;assert(D.append('characters','Fixture',{day=1,at=10,gold='bad'},true));assert(D.append('characters','Fixture',{day=2,at=20,gold=1},true));assert(not D.compactPreview('Fixture',1));assert(D.get('characters','Fixture')[1].gold=='bad')
end)
-- Test the real action index implementation in its lexical scope, with mock action attributes.
local engine={}; testSource('BarEngine.lua','(local function ActionOf.-engine.IndexButton, engine.RefreshSlot = IndexButton, RefreshSlot)',engine)
local secret={};ns.IsSecret=function(_,v)return v==secret end
local function button(a)return {action=a,GetAttribute=function(self)return self.action end}end
local hits={};engine.UpdateButton=function(b)hits[b]=(hits[b] or 0)+1;engine.IndexButton(b)end
test('slot index addresses only matching buttons',function()local a,b,c=button(1),button(1),button(2);engine.IndexButton(a);engine.IndexButton(b);engine.IndexButton(c);assert(engine.RefreshSlot(1));assert(hits[a]==1 and hits[b]==1 and hits[c]==nil)end)
test('slot index follows page changes and removes previous membership',function()local a=button(51);engine.IndexButton(a);a.action=52;engine.IndexButton(a);assert(not engine.RefreshSlot(51));assert(engine.RefreshSlot(52) and hits[a]==1)end)
test('slot index verifies attribute even if hook missed',function()local a=button(53);engine.IndexButton(a);a.action=54;assert(not engine.RefreshSlot(53) and hits[a]==nil);engine.IndexButton(a);assert(engine.RefreshSlot(54))end)
test('secret, nonfinite and zero actions are not indexed',function()for _,v in ipairs({secret,math.huge,0,0/0,-1}) do local b=button(v);b.suiAction=7;assert(engine.IndexButton(b)==nil) end end)
-- Load actual shared color math and window role module. Only data, no rendering claimed.
ns.OnTheme=function()end;ns.db={secondAccent=true};load('ThemeLooks');load('ThemeCharacter');load('ThemeEditor');load('ThemeAccentRoles')
local color={.2,.3,.4};local base={bg={.05,.05,.05},border=color,text={1,1,1},plate=color,btn=color,accent=color};ns.themes={Fixture={style='FANTASY',accent='BLUE'}};ns.ThemeColors=function(_,k) if ns.themes[k] then return base end end;ns.accents={};ns.Accent2Color=function()return {.2,.3,.4}end
local C=ns.ThemeLooksContrast
test('theme contrast is shared by all three callers',function()assert(ns.ThemeContrast==C and ns.LooksContrast==C);assert(math.abs(C({0,0,0},{1,1,1})-21)<1e-8)end)
test('secondary accent contrast holds across dark and light backgrounds',function()
 local cases=0;for i=0,20 do for j=0,10 do for k=0,4 do local bg={i/20,j/10,k/4};local result=ns.SecondAccentColor(bg,bg,bg,nil,false);assert(C(result,bg)>=4.5-1e-9);cases=cases+1 end end end;assert(cases==1155)
end)
test('window palette cache hit and independent public preview',function()local a=ns.CachedWindowThemeLook('Fixture');local b=ns.CachedWindowThemeLook('Fixture');assert(a==b);local v=ns.WindowThemeLook('Fixture');assert(v~=a and D.equal(v,a));v.bg[1]=1;assert(a.bg[1]~=1)end)
test('window palette invalidates when base colors mutate',function()local a=ns.CachedWindowThemeLook('Fixture');base.bg[1]=.1;local b=ns.CachedWindowThemeLook('Fixture');assert(a~=b and b.bg[1]==.1)end)
test('window palette invalidates on night and secondary role switches',function()local a=ns.CachedWindowThemeLook('Fixture');ns.db.nightMode=true;local b=ns.CachedWindowThemeLook('Fixture');assert(a~=b and D.equal(b,ns.WindowThemeLook('Fixture')));ns.db.secondAccent=false;local c=ns.CachedWindowThemeLook('Fixture');assert(c~=b and D.equal(c,ns.WindowThemeLook('Fixture')))end)
test('window palette cache stays bounded and handles deleted themes',function()for i=1,20 do local k='T'..i;ns.themes[k]={style='FANTASY'};assert(ns.CachedWindowThemeLook(k)) end;ns.themes.Fixture=nil;assert(not ns.CachedWindowThemeLook('Fixture'))end)
-- Load timer module with the existing mock frame and exercise the actual driver.
load('SharedTimers');local driver=frames[#frames];local function tick(dt)if driver.scripts.OnUpdate then driver.scripts.OnUpdate(driver,dt)end end
test('legacy timer preserves registration order and no catch-up',function()local trace={};local a=ns:Every(1,'a',function(dt)assert(dt==1);trace[#trace+1]='a'end);local b=ns:Every(1,'b',function()trace[#trace+1]='b'end);tick(5);assert(table.concat(trace)== 'ab');assert(a() and b() and not a());assert(not driver.scripts.OnUpdate and ns.LegacyTimerCount()==0)end)
test('legacy timer can cancel peer and itself during dispatch',function()local trace={};local a,b; a=ns:Every(1,'a',function()trace[#trace+1]='a';assert(a());assert(b())end);b=ns:Every(1,'b',function()error('canceled peer ran')end);tick(1);assert(table.concat(trace)=='a' and ns.LegacyTimerCount()==0 and not driver.scripts.OnUpdate)end)
test('timer added during dispatch runs only next tick',function()local a,b;local count=0;a=ns:Every(0,'a',function()a();b=ns:Every(0,'b',function()count=count+1 end)end);tick(1);assert(count==0);tick(1);assert(count==1);b();assert(ns.LegacyTimerCount()==0)end)
ns.root.listPos={};ns.IsSecret=function(_,v)return v==secret end
local function frame()local f=CreateFrame();f.clears=0;f.points=0;f.ClearAllPoints=function(self)self.clears=self.clears+1 end;f.SetPoint=function(self)self.points=self.points+1 end;return f end
test('position restore rejects malformed anchors and nonfinite offsets',function()for _,s in ipairs({{'INVALID','CENTER',1,2},{'CENTER','CENTER',math.huge,0},{'CENTER','CENTER',secret,0}}) do ns.root.listPos.Pos=s;local f=frame();ns:KeepPlace(f,'Pos');assert(f.clears==0 and f.points==0)end end)
test('position restore ignores metatable-backed saved entries',function()ns.root.listPos.Pos=setmetatable({},{__index=function()error('lookup')end});local f=frame();ns:KeepPlace(f,'Pos');assert(f.clears==0 and f.points==0)end)
test('position restore is skipped in combat or on protected frames',function()ns.root.listPos.Pos={'CENTER','CENTER',1,2};local f=frame();combat=true;ns:KeepPlace(f,'Pos');assert(f.points==0);combat=false;f.IsProtected=function()return true end;ns:KeepPlace(f,'Pos');assert(f.points==0);f.IsProtected=function()return false end;ns:KeepPlace(f,'Pos');assert(f.points==1)end)
test('prepared restore rejects stale source and stale target',function()
 ns.root.integration=nil;assert(D.append('characters','Fixture',{day=1},true));assert(D.backup('characters'));local p,commit=D.prepareRestore('characters');assert(p.verified and p.before==1 and p.after==1);assert(D.append('characters','Fixture',{day=2},true));assert(not commit('CONFIRM'));assert(#D.get('characters','Fixture')==2);p,commit=D.prepareRestore('characters');D.store('backups').characters.Fixture[1].day=99;assert(not commit('CONFIRM'))
end)
test('prepared restore confirmation, combat and one-shot transaction',function()
 ns.root.integration=nil;assert(D.append('characters','Fixture',{day=1},true));assert(D.backup('characters'));assert(D.append('characters','Fixture',{day=2},true));local _,commit=D.prepareRestore('characters');assert(not commit('yes'));combat=true;assert(not commit('CONFIRM'));combat=false;assert(commit('CONFIRM'));assert(not commit('CONFIRM'));assert(#D.get('characters','Fixture')==1);assert(D.restore('characters','CONFIRM'));assert(#D.get('characters','Fixture')==2)
end)
local foldCode=assert(read('FantasyGlassUI/GoldRecorders.lua'):match('(local function SameNode.-)\n%-%- Queue the fold'))
local fold=assert(compile('local ns,Root,Num=...\n'..foldCode..'\nreturn FoldNodes'))
local function node(x)return {name='A',skill='mining',x=x,y=2}end
test('legacy node migration retains near-only observations',function()
 local a,b=node(1),node(1.01);local root={plannerNodesSeen={[1]={a}},goldNodesSeen={[1]={b}}};local f={GoldYield=function()end,PlannerRecordNode=function()return false,'near'end};fold(f,function()return root end,tonumber)();assert(root.goldNodesSeen[1][1]==b)
end)
test('legacy migration verifies committed destination before removing',function()
 local a=node(1);local root={plannerNodesSeen={},goldNodesSeen={[1]={a}}};local f={GoldYield=function()end,PlannerRecordNode=function()return true end};fold(f,function()return root end,tonumber)();assert(root.goldNodesSeen[1][1]==a);f.PlannerRecordNode=function()root.plannerNodesSeen[1]={node(1)};return true end;fold(f,function()return root end,tonumber)();assert(root.goldNodesSeen==nil)
end)
test('legacy migration retains row modified during coroutine yield',function()
 local a=node(1);local root={plannerNodesSeen={[1]={node(1)}},goldNodesSeen={[1]={a}}};local f={GoldYield=function()a.x=3 end,PlannerRecordNode=function()return false end};fold(f,function()return root end,tonumber)();assert(root.goldNodesSeen[1][1]==a and a.x==3)
end)
test('virtualized list reflows at enlarged font scale without allocating all rows',function()
 ns.fontScale=1;local w=ns:ListWindow('ScaleFixture','Fixture',nil,380,320);local lines={};for i=1,2000 do lines[i]={left=tostring(i),wrap=true} end;w:SetLines(lines);w:Show();local before=w.offsets[#w.offsets];ns.fontScale=1.5;assert(w:RefreshFontLayout());assert(w.offsets[#w.offsets]>before and #w.rows<30);assert(not w:RefreshFontLayout())
end)
test('font layout refresh waits during combat',function()
 ns.fontScale=1;local w=ns:ListWindow('ScaleCombat','Fixture',nil,380,320);w:SetLines({{left='A'}});w:Show();ns.fontScale=1.5;combat=true;assert(not w:RefreshFontLayout());assert(w.layoutFontScale==1);combat=false;assert(w:RefreshFontLayout() and w.layoutFontScale==1.5)
end)
print(n..' excellence tests passed; includes 1155 contrast cases')
