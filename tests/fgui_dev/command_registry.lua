-- Execute actual core slash dispatcher (the isolated command section) and registry in a mock client.
local ns={root={},db={},version='13.5.23',Tr=function(_,x)return x end}
local combat,secret,clock=false,nil,100
function InCombatLockdown() return combat end
function issecretvalue(v) return secret~=nil and v==secret end
function GetTime() return clock end
function CreateFrame() return {SetScript=function()end,RegisterEvent=function()end,UnregisterEvent=function()end} end
function strtrim(s) return (s:gsub('^%s+',''):gsub('%s+$','')) end
strlower=string.lower; format=string.format; SlashCmdList={}
local sent,printed,opened,rows,init={},{},nil,nil,0
function ns:Print(v) printed[#printed+1]=v end
ns.PrintRaw=ns.Print; ns.Trim=strtrim; function ns:InitDB() init=init+1 end
function ns:AccentHex()return ''end
function ns:ShowList(_,_,r) rows=r; return true end
function ns:ToggleConfig(p) sent[#sent+1]='config:'..(p or '') end
function ns:GuideCommand(p) sent[#sent+1]='guide:'..p end
function ns:GuideGet(name) if name=='versions' then return {} end end
function ns:PerfCommand(p) sent[#sent+1]='perf:'..p end
function ns:DataCommand(p) sent[#sent+1]='data:'..p end
function ns:ShowGold() sent[#sent+1]='gold' end
function ns:HiddenCommand(p) if p=='plan' then sent[#sent+1]='plan';return true end end
-- Existing hidden command is invoked as a plain function, not a method.
ns.HiddenCommand=function(p) if p=='plan' then sent[#sent+1]='plan';return true end end
ChatFrameUtil={OpenChat=function(s) opened=s end}
assert(loadfile('FantasyGlassUI/TaintLedger.lua'))('FantasyGlassUI',ns)
local file=assert(io.open('FantasyGlassUI/Core.lua')); local src=file:read('*a'); file:close()
local commandSection=assert(src:find('function ns.HelpMatches',1,true)); assert((loadstring or load)('local ns=...\n'..src:sub(commandSection)))(ns)
local function module(n) assert(loadfile('FantasyGlassUI/'..n..'.lua'))('FantasyGlassUI',ns) end
module('ToolRegistry'); module('API'); module('NextRuntime'); ns.nextGathering={}; ns.nextEconomy={}; module('NextAPI')
local A=ns.api
-- Use actual registered command names from the source, excluding API's definition, with recorder stubs.
local files={'NextTools','RoadmapUI','FantasyUIStudio','StudioWorkbench','AtlasOverlay','CoachSessions','NexusExchange','FinishBenchmark','ReleaseDiagnostics','IntegrationServices','FinalIntegration'}
for _,name in ipairs(files) do
    local f=assert(io.open('FantasyGlassUI/'..name..'.lua')); local content=f:read('*a'); f:close()
    for word in content:gmatch([=[RegisterCommand%(['"]([%w]+)['"]]=]) do
        A.RegisterCommand(word,function(rest) sent[#sent+1]=word..':'..rest; return true end,'fixture help '..word)
    end
end
module('CommandRegistry'); local C=ns.commandRegistry
-- (15.6) The market and gold-ledger routes need the optional Workbench pack (ns.roadmap.market and
-- ns.fantasy15.market). The dispatch tests below run as with the pack enabled; the last test removes it.
local workbench={roadmap={market={}},fantasy15={market={}}}
ns.roadmap,ns.fantasy15=workbench.roadmap,workbench.fantasy15
local function run(s) local before=#sent; SlashCmdList.FANTASYGLASSUI(s); return #sent>before and sent[#sent] or nil end
local n=0; local function test(name,fn) fn(); n=n+1;print('PASS commands: '..name) end
local function eq(s,want) assert(run(s)==want,s..' -> '..tostring(sent[#sent])..' expected '..tostring(want)) end
test('all canonical targets resolve to actual core or registered developer command names',function() local e=C.audit(); assert(#e==0,table.concat(e,'; ')); assert(#C.search('')>=100) end)
test('legacy root and profile defaults',function() eq('', 'config:'); eq('profile','config:profiles'); eq('combat','config:combat'); eq('tools','config:tools'); eq('gold','gold'); eq('data','data:'); eq('perf','perf:'); eq('guide','guide:'); eq('plan','plan') end)
test('initialization once for both legacy and canonical',function() local a=init;run('perf 12');assert(init==a+1);run('perf session report');assert(init==a+2) end)
test('legacy command arguments and casing remain intact',function() eq('fg14 trend 42 7','fg14:trend 42 7'); eq('fg15 observe hazard North Road','fg15:observe hazard North Road'); eq('perf fight','perf:fight'); eq('data tidy','data:tidy'); eq('guide follow My Name','guide:follow My Name') end)
test('longest path match and case preservation',function() eq('PROFILE  MERGE GROUPS New | Base | Source | fontScale','profilemergegroups:New | Base | Source | fontScale'); eq('world ATLAS OBSERVE hazard North Road','fg15:observe hazard North Road'); eq('fishing START','fishstats:start') end)
test('guide names are not shadowed',function() eq('guide versions','guide:versions');eq('guide versions My Guide','guideversions:My Guide') end)
test('numeric validation before dispatch',function() eq('market trend 42 7','fg14:trend 42 7'); assert(not run('market trend 42 31'));assert(not run('market trend 1e5 7'));assert(not run('market history -1'));assert(not run('market watch 42 100 50'));eq('market watch 42 10 50','fg14:watch 42 10 50') end)
test('benchmark bounds and strict argument count',function() eq('perf session start 14400 15','fgrelease:start 14400 15');assert(not run('perf session start 2 15'));assert(not run('perf session start 30 5 extra'));assert(not run('perf session stop extra'));eq('perf session stop','fgrelease:stop') end)
test('probability fraction matches underlying API',function() eq('combat loot chance 0.15 10','fg14:chance 0.15 10');assert(not run('combat loot chance 15 10')) end)
test('plan and ledger validation',function() eq('tools advisor 30 balanced','fg15:advisor 30 balanced');assert(not run('tools advisor 30 xp'));eq('gold record income 100','fg15:record income 100');eq('gold record buy 100 50 2','fg15:record buy 100 50 2');assert(not run('gold record buy 100')) end)
test('restore confirmation and data export exact payload',function() assert(not run('data history restore characters'));eq('data history restore characters CONFIRM','historydata:restore characters CONFIRM');assert(not run('data extension restore ledger'));eq('data extension restore ledger CONFIRM','fg15:restore ledger CONFIRM');eq('data history export guideVersions','historydata:export guideVersions') end)
test('ambiguous unknown new path never executes parent',function() assert(not run('fishing starte'));assert(not run('market bogus'));assert(not run('profile merge groups garbage'));eq('perf load','perf:load') end)
test('canonical routes fail closed during combat; legacy semantics unchanged',function() combat=true;assert(not run('perf benchmark'));assert(not run('fishing start'));eq('perf fight','perf:fight');combat=false end)
test('unreadable and oversized commands never dispatch',function() secret='fishing start';assert(not run(secret));secret=nil;assert(not run('market history '..string.rep('a',2097152)));assert(not run('tools search '..string.rep('a ',257))) end)
test('search and generated help contain canonical and old commands',function() local a=C.search('fishstats');assert(#a>=4);local d=C.directory('equipbest');assert(#d>0);local found={}; for _,line in ipairs(C.helpLines()) do if line[2] then assert(not found[line[1]],line[1]);found[line[1]]=true end end; assert(found['/fgui fishing start'] and found['/fgui move']); eq('help fishing',nil);assert(rows and #rows>1) end)
test('settings and directory prepare commands without executing',function() assert(C.prepare('fishing start'));assert(opened=='/fgui fishing start ');assert(C.prepare('move'));assert(opened=='/fgui move ');assert(not C.prepare('invalid'));assert(C.show('fishing'));local before=#sent;rows[1].click('LeftButton');assert(#sent==before and opened:find('/fgui fishing',1,true)) end)
test('favorites can include original commands; recents opt in and never save arguments',function() assert(C.favorite('move'));assert(C.favorite('fishing start'));assert(#C.directory('','favorites')==2);assert(#C.directory('','recent')==0);assert(C.tracking(true));eq('guide versions Private Guide Name','guideversions:Private Guide Name');local r=C.directory('','recent');assert(r[1].path=='guide versions' and ns.root.commandPreferences.recent[1]=='guide versions');assert(C.tracking(false));assert(#C.directory('','recent')==0) end)
test('malformed preferences retained',function() local old=ns.root.commandPreferences;local bad={schema=3};ns.root.commandPreferences=bad;assert(not C.favorite('move'));assert(ns.root.commandPreferences==bad);ns.root.commandPreferences=old end)
test('late legacy plugin commands accepted except reserved words',function() local rev=C.revision;A.RegisterCommand('fixturecmd',function(s)sent[#sent+1]='fixture:'..s end,'fixture command help');eq('fixturecmd Mixed Text','fixture:Mixed Text');assert(C.revision>rev and #C.directory('fixturecmd')==1);for _,word in ipairs({'fishing','profile','help','plugin','plan','world'}) do assert(not pcall(A.RegisterCommand,word,function()end)) end end)
test('namespaced plugin command disposal, raw arguments, and collision protection',function() local h=assert(A.Extensions.RegisterPlugin('fixture','1'));local stop=assert(h.RegisterCommand('hello',function(s)sent[#sent+1]='plugin:'..s end,'Hello from plugin'));eq('plugin fixture hello Mixed Case','plugin:Mixed Case');assert(not h.RegisterCommand('hello',function()end,'duplicate'));assert(not h.RegisterCommand('Bad',function()end,'bad'));assert(stop());assert(not run('plugin fixture hello'));local stop2=assert(h.RegisterCommand('next',function()end,'Next'));assert(h.Dispose());assert(not stop2());assert(#C.search('plugin fixture')==0) end)
test('plugin callback failures trip circuit and cancellation releases diagnostic records',function() local h=assert(A.Extensions.RegisterPlugin('broken','1'));local calls=0;local stop=assert(h.RegisterCommand('boom',function()calls=calls+1;error('fixture')end,'Broken'));for _=1,4 do run('plugin broken boom')end;assert(calls==3);assert(h.Reset('cmd-boom'));run('plugin broken boom');assert(calls==4);assert(stop());assert(not ns.nextRuntime.stats()['plugin:broken:cmd-boom']);h.Dispose() end)
test('public metadata copied and inspector never invokes handlers',function() local a=A.Commands.List('fishing start');assert(#a>0);a[1].path='tampered';assert(C.search('fishing start')[1].path=='fishing start');local before=#sent;assert(C.inspect('market'));assert(#sent==before);assert(#A.Commands.Audit()==0) end)
test('validation API checks arguments without invoking command',function()local before=#sent;local x=assert(A.Commands.Validate('market trend 42 7'));assert(x.valid and x.available);assert(not A.Commands.Validate('market trend 42 31').valid);assert(#sent==before)end)
test('validation API reports combat availability independently',function()combat=true;local x=assert(A.Commands.Validate('fishing start'));assert(x.valid and not x.available);combat=false;assert(not A.Commands.Validate('notacommand'))end)
test('legacy audit reports unlisted handlers without executing them',function()local before=#sent;A.RegisterCommand('unlistedfixture',function()error('must not execute')end);local audit=A.Commands.LegacyAudit();local found=false;for _,v in ipairs(audit.undocumented)do if v=='unlistedfixture' then found=true end end;assert(found and #sent==before);audit.undocumented[1]='tampered';assert(A.Commands.LegacyAudit().undocumented[1]~='tampered')end)
test('legacy audit lists routed and documented commands separately',function()local a=A.Commands.LegacyAudit();local r,d={},{};for _,v in ipairs(a.routed)do r[v]=true end;for _,v in ipairs(a.documented)do d[v]=true;assert(not r[v])end;assert(r.fg14 and d.fixturecmd)end)
test('legacy audit reports invalid keys without dispatch',function() local before=#sent; ns.toolCommands['123']=function()error('must not execute')end; local a=A.Commands.LegacyAudit();local found=false;for _,v in ipairs(a.invalid)do if v=='123' then found=true end end;assert(found and #sent==before);ns.toolCommands['123']=nil end)
test('legacy audit reports non-callable and reserved-overlap records without dispatch',function()local before=#sent;ns.toolCommands.fixturebad=7;local a=A.Commands.LegacyAudit();local found=false;for _,v in ipairs(a.invalidHandlers)do if v=='fixturebad' then found=true end end;assert(found and #sent==before);ns.toolCommands.fixturebad=nil;assert(type(a.reservedOverlaps)=='table')end)
test('preflight agrees with legacy guide-name precedence',function()
 local before=#sent;local result,why=A.Commands.Validate('  guide versions  ');assert(result==nil and why=='legacy guide command');assert(#sent==before);eq('guide versions','guide:versions');assert(A.Commands.Validate('guide versions Fixture Guide').valid)
end)
-- Test all literal canonical route dispatch paths with recorder targets. This does not
-- execute the game actions behind those legacy handlers (including destructive ones).
test('all 110 canonical routes have a valid mock-dispatch example and combat gate',function()
 local samples={
 ['<new | base | source | keys>']='New | Base | Source | fontScale',['<new | base | source | groups>']='New | Base | Source | fonts',
 ['<name>']='Fixture Guide',['<index>']='1',['<probability 0–1> <attempts>']='0.5 10',
 ['<income|expense|buy|sell> <copper> [itemID quantity]']='income 100',['<itemID>']='42',['<itemID> [days]']='42 7',
 ['<itemID> <below> <above>']='42 10 50',['<skill> [mapID]']='100 12',['<mapID> <itemID> <skill> <season> <lure>']='12 42 100 summer worm',
 ['<kind> <id> <label>']='hazard 42 North Road',['<kind> <label>']='hazard North Road',['<code>']='fixture-code',['<id>']='sample',
 ['<query>']='North Road',['<on|off>']='off',['<on|off|clear>']='off',['<section> <days>']='characters 7',['<section>']='characters',
 ['<section> CONFIRM']='characters CONFIRM',['<days>']='7',['<days> <token>']='7 token',['CONFIRM']='CONFIRM',
 ['<seconds> <interval>']='30 5',['<normal|adaptive|light>']='adaptive',['<key>']='fixture',
 ['[arguments]']='',['[mapID] [kind]']='',['[code]']='',['[kind]']='',['[minutes] [goal]']='',['[query]']='',
 }
 local f=assert(io.open('FantasyGlassUI/CommandRegistry.lua'));local count=0
 for line in f:lines() do
  local path,target,label,usage=line:match('^add%("([^"]+)", "([^"]+)", "([^"]+)", "([^"]*)"')
  if not path then path,target,label=line:match('^add%("([^"]+)", "([^"]+)", "([^"]+)"') end
  if not path then path,label,usage=line:match('^route%("([^"]+)", nil, "([^"]+)", "([^"]*)"') end
  if not path then path,label=line:match('^route%("([^"]+)", nil, "([^"]+)"') end
  if path then
   local tail=usage and assert(samples[usage],path..': no sample for '..usage) or ''
   local raw=path..(tail~='' and ' '..tail or '')
   local v=assert(A.Commands.Validate(raw),path);assert(v.valid and v.available,path..': invalid fixture or unavailable')
   local dispatched={};assert(C.dispatch(raw,function(t)dispatched[#dispatched+1]=t end),path)
   if target then assert(#dispatched==1 and dispatched[1]==target..(tail~='' and ' '..tail or ''),path..': wrong target') else assert(#dispatched==0,path) end
   combat=true;local cv=assert(A.Commands.Validate(raw),path);assert(cv.valid and not cv.available,path..': combat gate');local prev=#dispatched;assert(C.dispatch(raw,function(t)dispatched[#dispatched+1]=t end));assert(#dispatched==prev,path);combat=false
   count=count+1
  end
 end
 f:close();assert(count==110,tostring(count));print('Canonical dispatch matrix: '..count..' routes, valid arguments and combat gate')
end)

test('without the optional Workbench the market and ledger routes are not offered or dispatched',function()
 ns.roadmap,ns.fantasy15=nil,nil
 local before=#sent
 assert(not run('market trend 42 7')); assert(not run('market watch 42 10 50')); assert(not run('gold record income 100'))
 assert(#sent==before)
 local v=A.Commands.Validate('market trend 42 7'); assert(not (v and v.available))
 local optional={['market trend']=true,['market chart']=true,['market supply']=true,['market watch']=true,['market unwatch']=true,['gold ledger']=true,['gold record']=true}
 local core=false; for _,r in ipairs(C.search('')) do assert(not optional[r.path],r.path); core=core or r.path=='market history' end; assert(core)
 assert(not C.prepare('market trend'))
 ns.roadmap,ns.fantasy15=workbench.roadmap,workbench.fantasy15
 eq('market trend 42 7','fg14:trend 42 7')
end)
-- (17.0 in Fantasy Glass UI) With the 17.0 build loaded: the words 17.0 answers go to it, the 16.x pack words and
-- hidden commands stay ahead of it, only 17.0's own words fall through, and /fgui classic runs the 16.x command.
test('17.0 gets its own words; the core keeps its packs, hidden commands and the rest',function()
 ns.MEDIA=ns.MEDIA or ''
 assert(loadfile('FantasyGlassUI/Remaster17.lua'))('FantasyGlassUI',ns)
 local oldClosest=ns.ClosestCommand; ns.ClosestCommand=function() return nil end
 _G.FantasyGlassUI17={dispatch=function(m) sent[#sent+1]='17:'..m end,settings={fields={hud={default=true},offsetX={default=0}}},health={ready={}}}
 eq('','17:'); eq('status','17:status'); eq('tools','17:tools'); eq('layout','17:layout'); eq('profiles','17:profiles')
 eq('units','17:units'); eq('formation raid','17:formation raid'); eq('set offsetX 40','17:set offsetX 40')
 eq('plan','plan'); eq('guide','guide:'); eq('gold','gold'); eq('perf','perf:'); eq('classic tools','config:tools'); eq('classic','config:')
 eq('tools advisor 30 balanced','fg15:advisor 30 balanced')
 local before=#sent; run('notacommandatall'); assert(#sent==before or not tostring(sent[#sent]):find('^17:'))
 before=#sent; run('help'); assert(#sent==before and rows and rows[1].left:find('17.0',1,true))
 _G.FantasyGlassUI17=nil; ns.ClosestCommand=oldClosest
 eq('tools','config:tools'); eq('','config:')
end)
print(n..' command registry tests passed')
