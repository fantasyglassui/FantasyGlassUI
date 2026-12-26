-- Regression fixtures for 14.0.0-1dc33b42. Client values are simulated, not Blizzard secret values.
local ns={db={speechNotes=true,bubbleWhisperPeek=true,bubbleGroupNotes=true,bubbleMyEmotes=true,chatBubbles=true}, themes={},style='FANTASY'}
local clock,combat,stream,reads=100,false,false,0
local hidden='restricted-fixture'
function ns:IsSecret(v) return v==hidden end
function ns.Yes(v) return not ns:IsSecret(v) and v and true or false end
function ns:Guard(_,f) return f end
function ns:Tr(x) return x end
function ns:OnTheme() end
function ns:RegisterPreview() end
function ns:Usable() return true end
function ns.Streaming() return stream end
function ns:Motion() return false end
function ns:Print() end
function ns:ThemeName(k) return k end
function ns:CharKey() return 'Fixture' end
function ns:FillDefaults(p) return p end
local jobs,events={},{}
function ns:Every(_,label,f)
 assert(not jobs[label], 'duplicate ticker'); jobs[label]=f
 return function() jobs[label]=nil;return true end
end
function CreateFrame()
 local f={events={},scripts={}}
 function f:RegisterEvent(k) self.events[k]=true end
 function f:SetScript(k,v) self.scripts[k]=v end
 events[#events+1]=f;return f
end
function GetTime() return clock end
function InCombatLockdown() return combat end
function UnitAffectingCombat() return combat end
local names={player='Me',party1='Alice',raid1='Alice'}
function UnitName(unit) reads=reads+1;return names[unit] end
function GetCVarBool() return true end
format=string.format
local function load(n) assert(loadfile('FantasyGlassUI/'..n..'.lua'))('FantasyGlassUI',ns) end
local function fire(event,...)
 for _,f in ipairs(events) do if f.events[event] and f.scripts.OnEvent then f.scripts.OnEvent(f,event,...) end end
end
local n=0
local function test(name,fn)fn();n=n+1;print('PASS latest14: '..name)end
function issecretvalue(v)return v==hidden end
load('ClientValues');load('SpeechNotes');load('BubbleNotesExtra')
local function reset()
 ns.SpeechNoteClear(); ns.SpeechRosterInvalidate(); stream=false;combat=false;clock=100; ns.db={speechNotes=true,bubbleWhisperPeek=true,bubbleGroupNotes=true,bubbleMyEmotes=true,chatBubbles=true};ns.quietOn=false
end
local function whisper() return assert(ns.BubbleWhisperNote('Alice-Realm','private content')) end
local function push(note) assert(ns.SpeechNotePush(note));return note end
local function row(note)
 local function text()return {value='private content',SetText=function(self,v)self.value=v end}end
 local r={note=note,text=text(),name=text(),Hide=function(self)self.hidden=true end};note.row=r;return r
end
test('whisper creation rejects streaming',function()reset();stream=true;assert(not ns.BubbleWhisperNote('Alice','private content'))end)
test('queued whispers are removed before rendering even with speech notes enabled',function()reset();push(whisper());stream=true;assert(ns.SpeechNoteStep(clock,false)==0 and #ns.SpeechNoteQueue()==0)end)
test('visible whisper hidden and font strings scrubbed immediately',function()reset();local a=push(whisper());ns.SpeechNoteStep(clock,false);local r=row(a);stream=true;ns.SpeechNoteRevalidate();assert(#ns.SpeechNoteShown()==0 and r.hidden and r.text.value=='' and r.name.value=='' and not r.note and not a.row)end)
test('privacy transition removes already formatted public notes too',function()reset();local a=push({kind='roll',name='Alice',text='Alice rolled'});ns.SpeechNoteStep(clock,false);local r=row(a);stream=true;ns.SpeechNoteRevalidate();assert(r.hidden and #ns.SpeechNoteShown()==0)end)
test('whisper renderer fails closed during streaming',function()reset();local a=whisper();stream=true;assert(ns.SpeechNoteText(a)=='' and ns.BubbleSpeakText('Alice','private content','WHISPER','Me')==nil)end)
test('speech notes off blocks every note, its own switch or not (16.2.1)',function()reset();local a=whisper();ns.db.bubbleWhisperPeek=false;assert(not ns.SpeechNotePush(a));ns.db.speechNotes=false;ns.db.bubbleGroupNotes=true;assert(not ns.SpeechNotePush({kind='party',switch='bubbleGroupNotes',text='party'}));ns.db.speechNotes=true;assert(ns.SpeechNotePush({kind='party',switch='bubbleGroupNotes',text='party'}));ns.SpeechNoteClear()end)
test('disabling group notes purges queued and visible entries',function()reset();local a=push({kind='party',switch='bubbleGroupNotes',text='party'});ns.SpeechNoteStep(clock,false);local r=row(a);push({kind='guild',switch='bubbleGroupNotes',text='guild'});ns.db.bubbleGroupNotes=false;ns.SpeechNoteStep(clock,true);assert(r.hidden and #ns.SpeechNoteQueue()==0 and #ns.SpeechNoteShown()==0)end)
test('master chat bubble setting blocks separate speech notes',function()reset();local a=whisper();ns.db.chatBubbles=false;assert(not ns.SpeechNotePush(a));assert(ns.SpeechNotePush({kind='roll',text='roll'}));ns.SpeechNoteClear()end)
test('restricted mocked chat strings fail closed',function()reset();assert(not ns.BubbleWhisperNote(hidden,'hello'));assert(not ns.BubbleWhisperNote('Alice',hidden));assert(not ns.SpeechNotePush({kind='roll',text=hidden}));assert(not ns.SpeechNotePattern(hidden));assert(not ns.SpeechNoteLevel(hidden,3));assert(ns.SpeechNoteSafe(hidden,{})=='')end)
test('speech note timer is lazy, singular and disposed on clear',function()reset();assert(not jobs['Speech notes']);push(whisper());local a=jobs['Speech notes'];assert(a);push(whisper());assert(jobs['Speech notes']==a);ns.SpeechNoteClear();assert(not jobs['Speech notes'])end)
test('blocked queue expires stale notes and disposes timer',function()reset();push(whisper());combat=true;clock=131;jobs['Speech notes']();assert(not jobs['Speech notes'] and #ns.SpeechNoteQueue()==0)end)
test('roster cache shares results across repeated lookups and invalidates on event',function()reset();reads=0;assert(ns.SpeechRosterContains('Alice-Realm'));local first=reads;for i=1,100 do assert(ns.SpeechRosterContains('Alice')) end;assert(reads==first and first==45);names.party1='Bob';names.raid1=nil;fire('GROUP_ROSTER_UPDATE');assert(not ns.SpeechRosterContains('Alice') and ns.SpeechRosterContains('Bob'));assert(reads==first+45)end)
test('roster cache expires and does not reuse restricted combat identity',function()reset();names.party1='Bob';assert(ns.SpeechRosterContains('Bob'));names.party1=hidden;combat=true;fire('PLAYER_REGEN_DISABLED');assert(not ns.SpeechRosterContains('Bob'));combat=false;fire('PLAYER_REGEN_ENABLED');names.party1='Alice';assert(ns.SpeechRosterContains('Alice'));names.party1='Bob';clock=106;assert(ns.SpeechRosterContains('Bob'))end)
test('nameplate collection shared within one scan',function()reset();local calls=0;local p={namePlateUnitToken='party1',IsVisible=function()return true end};local q={namePlateUnitToken='raid1',IsVisible=function()return true end};names.party1='Alice';names.raid1='Bob';C_NamePlate={GetNamePlates=function()calls=calls+1;return {p,q} end};local scan={};assert(ns.SpeechNotePlateFor('Alice',scan)==p and ns.SpeechNotePlateFor('Bob',scan)==q and calls==1);assert(ns.SpeechNotePlateFor('Alice',{})==p and calls==2)end)
test('chimes enforce separate cooldowns',function()reset();ns.db.bubbleChimes=true;ns.db.soundPack=true;ns.BubbleChimeForget();assert(ns.BubbleChimeFor('PARTY','hello','Alice','Me',100,false)=='party');assert(not ns.BubbleChimeFor('PARTY','hello','Alice','Me',101,false));assert(ns.BubbleChimeFor('RAID_WARNING','hello','Alice','Me',101,false)=='warn');assert(ns.BubbleChimeFor('PARTY','hello','Alice','Me',108,false)=='party')end)
local function read(p)local f=assert(io.open(p));local s=f:read('*a');f:close();return s end
local core=read('FantasyGlassUI/Core.lua')
local compile=loadstring or _G.load
local function source(s)assert(compile('local ns=...\n'..s))(ns)end
source(assert(core:match('(function ns%.PruneBeforeProfiles%([^\n]+end)')))
source(assert(core:match('(local BAG_SECTION_KEYS =.-)\n%-%- Said once after login'))..'\n'..assert(core:match('(function ns:InitDB%(%).-[\n]end)\n\nfunction ns:After')))
function GetBuildInfo()return '1.60.1','71037','',16001 end
local function init(root) FantasyGlassUIDB=root;ns.db=nil;return ns:InitDB()end
test('damaged missing profile preserves all known and unknown historical roots',function()local hist={x=1};local old={goldNodesSeen=hist,plannerSeen={42},futureStore={x=2},beforeProfiles={when=1,fields={old=1}}};assert(init(old)==old.profiles.Default);assert(old.goldNodesSeen==hist and old.plannerSeen[1]==42 and old.futureStore.x==2 and old.beforeProfiles.fields.old==1)end)
test('recovery never expires automatically',function()local old={beforeProfiles={when=1,fields={goldNodesSeen={42}}}};assert(ns.PruneBeforeProfiles(old,999999999)==false and old.beforeProfiles.fields.goldNodesSeen[1]==42)end)
source(assert(core:match('(ns%.RETIRED_THEMES = {%s*[%s%S]-function ns%.MigrateRetiredThemes%([%s%S]-\nend)\n%-%- The chat line')))
ns.themes={ORCHID={accent='VIOLET',style='GLASS'},FERALAS={accent='GREEN'},C_MOON={accent='SILVER',style='CELESTIAL'},HOME={},RULE={},RULE2={}}
test('retired themes migrate references, preserve custom accent, dedupe lists and sum history',function()local p={theme='AMETHYST',accent='CUSTOM',favoriteThemes={'AMETHYST','ORCHID'},placeThemes={city='JADE'},windowThemes={bags='C_QUIET'},themeRuleList={{theme='AMETHYST'}},themeBeforeRule={'C_QUIET','PLATINUM'}};local root={profiles={Default=p},charThemes={Fixture={'AMETHYST','ORCHID'}},themeUse={C_QUIET=3,C_MOON=5}};ns.MigrateRetiredThemes(root);assert(p.theme=='ORCHID' and p.accent=='CUSTOM' and #p.favoriteThemes==1 and p.placeThemes.city=='FERALAS' and p.windowThemes.bags=='C_MOON' and p.themeRuleList[1].theme=='ORCHID' and p.themeBeforeRule[2]=='SILVER' and root.charThemes.Fixture[2]=='VIOLET' and root.themeUse.C_MOON==8);ns.MigrateRetiredThemes(root);assert(root.themeUse.C_MOON==8)end)
load('ThemeRules');load('ThemeReason')
local state={family='FANTASY',hour=12,nightFrom=20,nightTo=6,instance='none',resting=true}
local function ruleReset()ns.db={theme='RULE',themeRules=true,themeRuleWorn='RULE',themeBeforeRule={'HOME','CUSTOM'},themeRuleList={{when='day',theme='RULE'},{when='resting',theme='RULE2'}}};ns.themeSource=nil;ns.themeRuleYield=nil;ns.themeRuleIndex=1 end
test('explanation selects next eligible rule before lower sources',function()ruleReset();local r=ns:ThemeReason(state);assert(r.source=='rule' and r.next and r.next.source=='rule' and r.next.theme=='RULE2');local i,k=ns.ThemeRuleFor(state,ns.db.themeRuleList,1);assert(i==2 and k=='RULE2')end)
test('yielded first rule matches actual resolver instead of claiming second rule active',function()ruleReset();ns.themeRuleYield='1:RULE';assert(ns:ThemeOutranked('place',state)==nil)end)
test('raid theme lock outranks all automatic sources',function()ruleReset();ns.db.themeRaidLock=true;local raid={family='FANTASY',instance='raid',hour=12,resting=true};assert(ns:ThemeRaidLocked(raid) and ns:ThemeOutranked('rule',raid)=='lock');assert(ns:ThemeReason(raid).locked)end)
test('nameplate positions use readable coordinates and parent scale only',function()
 local p={IsVisible=function()return true end,GetCenter=function()return 200,300 end,GetTop=function()return 350 end,GetEffectiveScale=function()return .5 end}
 local root={GetEffectiveScale=function()return .8 end};local x,y=ns.SpeechNotePlatePosition(p,root);assert(x==125 and y==218.75);p.GetTop=function()return hidden end;assert(not ns.SpeechNotePlatePosition(p,root));p.GetTop=function()return 0/0 end;assert(not ns.SpeechNotePlatePosition(p,root));p.GetTop=function()error('forbidden')end;assert(not ns.SpeechNotePlatePosition(p,root))
end)
test('whisper without explicit switch cannot bypass disabled setting',function()reset();ns.db.bubbleWhisperPeek=false;assert(not ns.SpeechNotePush({kind='whisper',text='private'}))end)
print(n..' latest14 tests passed')
