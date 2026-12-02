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
local n=0; local function test(name,fn) fn(); n=n+1; print('PASS final: '..name) end
local function reg(k,deps,start) assert(H.register(k,{requires=deps,start=start or function()end})) end
test('missing dependency preflight has no side effects',function() local calls=0; reg('missing',{'absent'},function()calls=calls+1 end); assert(not H.enable('missing') and calls==0) end)
test('cycle detected before startup',function() reg('cycle1',{'cycle2'}); reg('cycle2',{'cycle1'}); assert(not H.enable('cycle1')); assert(H.modules().cycle1.starts==0) end)
test('failed startup unwinds only newly started dependencies',function() local trace={}; reg('active',{},function()end); assert(H.enable('active')); reg('temporary',{},function(own) own(function()trace[#trace+1]='dep' end)end); reg('fail',{'active','temporary'},function(own) own(function()trace[#trace+1]='main' end); error('expected') end); assert(not H.enable('fail')); assert(table.concat(trace,',')=='main,dep'); local m=H.modules(); assert(m.active.state=='on' and m.temporary.state=='off' and m.fail.state=='failed') end)
test('cleanup failure retained and retryable',function() local calls=0; reg('cleanup',{},function(own)own(function()calls=calls+1;if calls==1 then error('once') end end)end); assert(H.enable('cleanup')); assert(not H.disable('cleanup')); assert(H.modules().cleanup.state=='cleanup-failed' and not H.enable('cleanup')); assert(H.disable('cleanup') and calls==2) end)
test('active dependent prevents teardown',function() reg('parent',{'active'}); assert(H.enable('parent')); assert(not H.disable('active')); assert(H.disable('parent') and H.disable('active')) end)
test('reentrant startup and combat blocked',function() reg('nested',{},function()assert(not H.enable('temporary')) end); assert(H.enable('nested')); combat=true; assert(not H.disable('nested')); combat=false; assert(H.disable('nested')) end)
test('provider profiling records released',function() local stop=assert(H.provider('fixture',function()return {n=1}end)); assert(H.read('fixture').n==1 and R.stats()['roadmap:provider:fixture']); assert(stop()); assert(not R.stats()['roadmap:provider:fixture']) end)
test('plugin version negotiation and burst limit',function() assert(not X.RegisterPlugin('bad','1',{minAPI=2,maxAPI=3})); local p=assert(X.RegisterPlugin('quota','1',{minAPI=1,maxAPI=1})); for i=1,64 do local off=assert(p.Every('slot',1,function()end)); assert(off()) end; assert(not p.Every('slot',1,function()end)); now=now+1; local off=assert(p.Every('slot',1,function()end)); off(); assert(p.Dispose()); assert(F.negotiate(1,1).version==1 and not F.negotiate(2,3)) end)
test('shared event kind budget and cleanup',function() local off={}; for i=1,128 do off[i]=assert(R.subscribe('event'..i,'TEST_EVENT_'..i,function()end)) end; assert(not R.subscribe('extra','TEST_EXTRA',function()end)); for _,f in ipairs(off) do f() end; assert(R.lifecycle().events==0 and R.lifecycle().subscriptions==0) end)
test('share codec preserves false and rejects duplicate keys',function() local s=ns.ShareEncode({a=false,b=2,c={3,4}}); local v,stop=ns.ShareDecode(s); assert(v.a==false and v.c[2]==4 and stop==#s+1); assert(not ns.ShareDecode('{S1:aFS1:aT}')) end)
test('share decoder rejects malformed or nonfinite input',function() for _,s in ipairs({'N1e999;','Nnan;','S1.5:x','S4097:'..string.rep('x',4097),'S3:a','{S1:a','{TF}','N;','S-1:x',string.rep('{S1:a',25)..'T'..string.rep('}',25),string.rep('T',2097153)}) do assert(ns.ShareDecode(s)==nil,s:sub(1,40)) end end)
test('truncated valid encodings never yield partial tables',function() local s=ns.ShareEncode({alpha={1,2,3},beta='hello',gamma=false}); for i=0,#s-1 do assert(ns.ShareDecode(s:sub(1,i))==nil,i) end end)
test('deterministic malformed import fuzz: 300 cases',function() local seed=12345; local function rand(k) seed=(seed*48271)%2147483647; return seed%k+1 end; local alphabet='TFNS{}:;ab123-'; for i=1,300 do local a={'{'}; for j=1,rand(100) do local k=rand(#alphabet); a[#a+1]=alphabet:sub(k,k) end; local text=table.concat(a); local v,stop=ns.ShareDecode(text); if v~=nil then assert(type(v)=='table' and stop>=3 and stop<=#text+1 and text:sub(stop-1,stop-1)=='}') end end end)
ns.profile='Default'; ns.defaults={switch=false,settings={}}; ns.db={switch=false}; ns.root.profiles={Default={switch=false,settings={a={one=1},arr={1,2}}},Other={switch=true,settings={a={two=2},arr={3}}}}
test('setting history false-valued undo and redo',function() ns:NoteSettingChanges(); ns.db.switch=true; assert(ns:NoteSettingChanges()==1); assert(ns:UndoSettingChange(1) and ns.db.switch==false); assert(ns:RedoSettingChange() and ns.db.switch==true) end)
test('stale history refuses to overwrite new setting',function() ns.db.switch=false; assert(not ns:UndoSettingChange(1) and ns.db.switch==false); combat=true; assert(not ns:UndoSettingChange(1)); combat=false end)
test('nested profile merge replaces arrays and preserves maps',function() assert(I.mergeNestedProfile('Merged','Default','Other',{'settings'})); local p=ns.root.profiles.Merged; assert(p.settings.a.one==1 and p.settings.a.two==2 and #p.settings.arr==1 and p.settings.arr[1]==3 and p.switch==false); assert(ns.root.profiles.Default.settings.a.two==nil and ns.profile=='Default'); assert(not I.mergeNestedProfile('Merged','Default','Other',{'settings'})) end)
local function history(id,n) for i=1,n do assert(D.append('characters',id,{day=i,at=i*86400,level=i,gold=i*10},true)) end end
test('stale compaction preview rejected',function() history('stale',12); local p=assert(D.compactPreview('stale',3)); assert(D.append('characters','stale',{day=13,at=13*86400,level=13},true)); assert(not D.compactCharacter('stale',3,p.token)); assert(#D.history('characters','stale')==13) end)
test('weekly compaction preserves observed metrics and supports undo',function() history('PrivateName',12); local p=assert(D.compactPreview('PrivateName',3)); assert(p.removed==9 and p.retained==3); assert(D.compactCharacter('PrivateName',3,p.token)); local w=D.weekly('PrivateName'); assert(w[0].samples==6 and w[0].metrics.gold.min==10 and w[0].metrics.gold.max==60 and w[1].samples==3); assert(#D.history('characters','PrivateName')==3); assert(not D.undoCompaction('yes')); assert(D.undoCompaction('CONFIRM')); assert(#D.history('characters','PrivateName')==12 and next(D.weekly('PrivateName'))==nil) end)
test('compaction undo rejects post-apply changes',function() history('modified',10); local p=assert(D.compactPreview('modified',3)); assert(D.compactCharacter('modified',3,p.token)); assert(D.append('characters','modified',{day=11,at=11*86400,level=11},true)); assert(not D.undoCompaction('CONFIRM')) end)
test('backup corruption fails closed',function() assert(D.backup('characters')); local b=D.store('backups',false); b.characters.PrivateName[1].level=999; assert(not D.restore('characters','CONFIRM')); assert(D.history('characters','PrivateName')[1].level==1); assert(D.backup('characters')) end)
test('archive and scoped backup forget character',function() history('forget',10); local p=assert(D.compactPreview('forget',3)); assert(D.compactCharacter('forget',3,p.token)); assert(D.backup('weekly')); D.forgetCharacter('forget'); assert(next(D.weekly('forget'))==nil and #D.history('characters','forget')==0 and not D.store('backups',false).weekly.forget and not D.store('compactionUndo',false).latest) end)
test('observed progression compares real endpoints',function() local p=F.progression('PrivateName'); assert(p.samples==12 and p.metrics.level.delta==11 and p.metrics.gold.delta==110 and not p.metrics.rested) end)
test('guide prerequisite adapter distinguishes unknown and conditional completion',function() local g={steps={{kind='turnin',quest=1,only='conditional'},{kind='accept',quest=2},{kind='accept',quest=3}}}; local s={kind='questie',quest=function(id)if id==2 then return {pre={1},preAny={8,9}}end end}; local p=F.guidePrerequisites(g,s,function(id)return id==8 end); assert(p.checked==1 and p.unknown==1 and #p.rows==1 and p.rows[1].required==1); g.steps[1].only=nil; assert(#F.guidePrerequisites(g,s,function(id)return id==8 end).rows==0); assert(F.guidePrerequisites(g,{kind='other'}).unavailable) end)
test('support export excludes player names, raw errors, plugin keys',function() R.invoke('PrivatePlugin',function()error('PrivateError')end); local report=assert(F.support()); local text=ns.ShareEncode(report); assert(report.clientBuild=='71037' and report.errorGroups>=1); for _,s in ipairs({'PrivateName','PrivatePlugin','PrivateError'}) do assert(not text:find(s,1,true)) end end)
test('viewport bounds and variable row heights',function() local a,b=ns.ListViewport({0,22,55,77,100},54,20); assert(a==1 and b==4); local x,y=ns.ListViewport({0},0,100); assert(x==1 and y==0) end)
test('large passive list reuses viewport row pool',function() local w=ns:ListWindow('Fixture','Fixture',nil,380,320); local lines={}; for i=1,5000 do lines[i]={left=tostring(i)} end; w:SetLines(lines); assert(w.virtual and #w.rows<20); w:Show(); w.area.offset=22000; w.area.OnViewportChanged(); assert(w.first>900 and #w.rows<20 and w.rows[1].line==lines[w.first]); assert(ns.ListStudioFrame('Fixture')==w and ns.ListStudioFrame('NonOwned')==nil) end)
test('interactive rows retain original layout',function() local w=ns:ListWindow('Interactive','Interactive'); local lines={}; for i=1,150 do lines[i]={left=tostring(i),click=function()end} end; w:SetLines(lines); assert(not w.virtual and #w.rows==150) end)
test('legacy node fold preserves capacity overflow, unknown metadata and failed writes',function()
    local f=assert(io.open('FantasyGlassUI/GoldRecorders.lua')); local src=f:read('*a'); f:close()
    local code=assert(src:match('(local function SameNode.-)\n%-%- Queue the fold'))
    local compile=loadstring or _G.load
    local fold=assert(compile('local ns,Root,Num=...\n'..code..'\nreturn FoldNodes'))
    local a={name='A',skill='mining',x=1,y=2}; local b={name='B',skill='mining',x=3,y=4}; local extra={name='A',skill='mining',x=1,y=2,note='retain'}
    local root={plannerNodesSeen={[1]={a}},goldNodesSeen={[1]={a,extra,b},[2]={b}}}; local fixture={PLANNER_NODE_CAP=1,PLANNER_NODES_TOTAL=10,GoldYield=function()end,PlannerRecordNode=function() return false end}
    fold(fixture,function()return root end,tonumber)(); assert(#root.goldNodesSeen[1]==2 and root.goldNodesSeen[1][1]==extra and root.goldNodesSeen[1][2]==b and root.goldNodesSeen[2][1]==b)
end)
print(n..' final hardening tests passed (plus deterministic import fixtures)')
