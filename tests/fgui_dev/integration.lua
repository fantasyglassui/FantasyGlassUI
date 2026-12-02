-- Source-level regression tests for the consolidation. Real-client UI/taint testing is separate.
local ns={root={},db={},toolCommands={},helpLines={},version='13.5.23',Tr=function(_,x)return x end,PrintRaw=function()end,Print=function()end}
local combat=false
function InCombatLockdown() return combat end
function GetTime() return 100 end
function time() return 1700000000 end
function CreateFrame() local f={}; function f:SetScript() end; function f:RegisterEvent() end; function f:UnregisterEvent() end; return f end
ns.IsSecret=function() return false end
ns.Trim=function(s) return s:match('^%s*(.-)%s*$') end
ns.CharKey=function() return 'Test - Realm' end
local function load(n) assert(loadfile('FantasyGlassUI/'..n..'.lua'))('FantasyGlassUI',ns) end
for _,n in ipairs({'ToolRegistry','API','NextRuntime','IntegrationData'}) do load(n) end
local T,D,A=ns.toolsRegistry,ns.integrationData,ns.api
local n=0; local function test(name,fn) fn(); n=n+1; print('PASS integration: '..name) end
test('original menu and options identities preserved',function()
    assert(#ns.TOOL_MENU==49 and #T.windows()==40)
    assert(ns.TOOL_MENU[11][1]=='Your characters' and ns.TOOL_MENU_GROUPS[37]=='The world')
    local seen={}; for _,v in ipairs(T.list()) do assert(not seen[v.id]); seen[v.id]=true end
    assert(seen['cmd:gold'] and not seen['cmd:equipbest'])
end)
test('stable API registration, legacy alias and duplicate rejection',function()
    local called=0; local alias=A.RegisterToolWindow('New chart',function() called=called+1 end,{id='test:chart',category='Your characters'})
    assert(alias=='plugin1' and #T.search('New chart')==1 and T.open('plugin:test:chart') and called==1)
    local ok=pcall(A.RegisterToolWindow,'Duplicate',function()end,{id='test:chart'}); assert(not ok and ns.apiToolCount==1)
    local transient=A.RegisterToolWindow('Legacy',function()end); assert(transient=='plugin2' and T.favorite('session:plugin2')==nil)
end)
test('late registration is searchable without reload; extras hide and remove',function()
    local show=false; local calls=0
    assert(T.extra('planner','Planner','/fgui plan',function() calls=calls+1 end,function() return show end))
    assert(#T.search('Planner')==0 and not T.open('extra:planner')); show=true
    assert(#T.search('Planner')==1 and T.open('extra:planner') and calls==1)
    assert(T.extra('planner','Planner revised','/fgui plan',function() calls=calls+10 end)); assert(T.open('extra:planner') and calls==11)
    T.extra('planner',nil,nil,nil); assert(#T.search('Planner')==0)
end)
test('favorites recents and combat fail closed',function()
    ns.toolCommands.gold=function()return true end
    assert(T.favorite('cmd:gold')==true and T.isFavorite('cmd:gold'))
    assert(T.open('cmd:gold') and T.list(nil,'recent')[1].id=='cmd:gold')
    assert(T.favorite('cmd:gold')==false and not T.isFavorite('cmd:gold'))
    combat=true; assert(not T.open('cmd:gold') and T.favorite('cmd:gold')==nil); combat=false
    assert(T.clearRecent(true)); assert(T.open('cmd:gold') and #T.list(nil,'recent')==0)
    assert(T.clearRecent(false)); T.noteCommand('gold',''); assert(#T.list(nil,'recent')==1)
end)
test('malformed preference storage is retained',function()
    local old=ns.root.toolPreferences; local bad={version=2,recent={},favorites={}}; ns.root.toolPreferences=bad
    assert(T.favorite('cmd:gold')==nil and ns.root.toolPreferences==bad); ns.root.toolPreferences=old
end)
test('copy keeps false and guide delimiters, rejects cycles and functions',function()
    local a={a=false,b='goto | example',c={1,2}}; local b=assert(D.copy(a)); assert(b.a==false and b.b==a.b and b.c~=a.c)
    local cycle={}; cycle.self=cycle; assert(not D.copy(cycle) and not D.copy({bad=function()end}))
end)
test('unsupported schema preserved; absent store created only explicitly',function()
    assert(D.store('characters',false)==nil and ns.root.integration==nil)
    ns.root.integration={schema=3,keep='data'}; assert(not D.store('characters',true) and ns.root.integration.keep=='data')
    ns.root.integration=nil; assert(D.store('characters',true))
end)
test('daily replacement and bounded configurable retention',function()
    assert(D.setRetention('characters',3)); for i=1,6 do assert(D.append('characters','Fixture',{day=i,level=i},true)) end
    assert(D.append('characters','Fixture',{day=6,level=10},true)); local a=D.history('characters','Fixture'); assert(#a==3 and a[1].day==4 and a[3].level==10)
    a[1].level=999; assert(D.history('characters','Fixture')[1].level==4)
    assert(not D.setRetention('guideVersions',11))
end)
test('scoped backup restore requires explicit confirmation',function()
    assert(D.backup('characters')); assert(D.append('characters','Fixture',{day=7},true)); assert(not D.restore('characters','yes'))
    assert(D.restore('characters','CONFIRM')); assert(D.history('characters','Fixture')[3].day==6)
    assert(D.restore('characters','CONFIRM')); assert(D.history('characters','Fixture')[3].day==7)
    combat=true; assert(not D.backup('characters')); combat=false
end)
ns.profile='Default'; ns.root.profiles={Default={a=false,b=1,private=true,complex={1}},Other={a=true,b=2,private=false,complex={2}}}; ns.defaults={a=false,b=1,private=true,complex={}}
ns.NotShared=function(k) return k=='private' end
ns.NewProfile=function(_,name,data) if ns.root.profiles[name] then return false end; ns.root.profiles[name]=data; return true end
ns.ProfileList=function()return {'Default','Other'}end
ns.ShowList=function(_,key,title,rows) return {key=key,title=title,rows=rows} end
ns.RecordCharacter=function() return {at=1700000000,level=12,gold=40000,ilvl=30} end
ns.GuideLine=function(step) if not step.kind then error('invalid') end; return step.kind end
ns.GuideParseLine=function(line) return line~='bad' and {kind=line} or nil end
ns.GuideText=function(g) local a={g.name}; for _,s in ipairs(g.steps) do a[#a+1]=s.kind end; return table.concat(a,'\n') end
ns.GroupMembers=function() return {{name='Player',class='MAGE',online=true}} end
load('IntegrationServices'); local I=ns.integration
test('profile comparison excludes personal and nested settings; merge is a copy',function()
    local a=assert(I.compareProfiles('Default','Other')); assert(#a==2 and a[1].key=='a' and a[2].key=='b')
    assert(not I.mergeProfile('Bad','Default','Other',{'private'})); assert(I.mergeProfile('Merged','Default','Other',{'a'}))
    local p=ns.root.profiles.Merged; assert(p.a and p.b==1 and p.private==true and p.complex~=ns.root.profiles.Default.complex and ns.profile=='Default' and ns.root.profiles.Default.a==false)
    assert(not I.mergeProfile('Merged','Default','Other',{'b'}))
end)
test('character capture is opt-in except explicit user snapshot',function()
    local e=ns:RecordCharacter(); assert(not I.captureCharacter('New',e)); assert(I.captureCharacter('New',e,true)); assert(#I.characterHistory('New')==1)
    assert(A and ns.toolCommands.characterhistory); local w=I.showCharacters(); assert(w.title=='Character progression')
    D.forgetCharacter('New'); assert(#I.characterHistory('New')==0)
end)
test('guide structural validation and deduplicated revision history',function()
    local g={name='Example',steps={{kind='accept',quest=1},{kind='turnin',quest=1},{kind='turnin',quest=2},{kind='bad'}}}
    assert(#I.validateGuide(g)==2); assert(I.recordGuide(g) and I.recordGuide(g)); assert(#D.history('guideVersions','Example')==1)
    g.steps[#g.steps+1]={kind='note'}; assert(I.recordGuide(g) and #D.history('guideVersions','Example')==2)
    assert(#I.guideVersions('Example')==2)
end)
test('read-only roster and data views reuse shared list UI',function()
    local w=I.showGroup(); assert(w.rows[1].left=='Player' and w.rows[1].right=='MAGE / Online')
    assert(I.showData().title=='Gameplay history' and #D.report()>0)
    combat=true; assert(not I.showCharacters() and not I.showGroup() and not I.showProfileCompare('Other')); combat=false
end)
print(n..' integration tests passed')
