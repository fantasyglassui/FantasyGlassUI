local function read(p) local f=assert(io.open(p,'rb'));local s=f:read('*a');f:close();return s end
local function block(s,a,b) local i=assert(s:find(a,1,true));local j=assert(s:find(b,i+#a,true));return s:sub(i,j-1) end
local hidden={}
local ns={IsSecret=function(_,v)return rawequal(v,hidden)end}
local fights=read('FantasyGlassUI_Analytics/Fights16.lua')
local source='local ns=...\nlocal Secret=function(v)return ns:IsSecret(v)end\n'
    ..block(fights,'local function Num(v)','local function Big(n)')
    ..block(fights,'local function SpellName(id)','local function ItemName(id)')
    ..'\nreturn SpellName,SpellKnown,SpellReady,ItemReady'
local name,known,ready,item=assert(load(source))(ns)
C_SpellBook={IsSpellKnown=function(id)return id==10 end}
C_Spell={GetSpellName=function(id)return id==10 and 'Shield' or hidden end,GetSpellCooldown=function()return {startTime=0,duration=0}end}
assert(known(10) and not known(20) and name(10)=='Shield' and name(20)==nil and ready(10))
print('PASS DEV04: current spellbook and cooldown APIs recognize known ready defensive spell')
C_SpellBook={IsSpellInSpellBook=function(id)return id==10 end}
assert(known(10))
C_SpellBook.IsSpellKnown=function()return hidden end;assert(not known(20))
C_SpellBook.IsSpellInSpellBook=function()error('unavailable')end;assert(not known(10))
print('PASS DEV04: missing, hidden and throwing spellbook probes fail safely')
for _,v in ipairs({-1,0/0,math.huge,hidden}) do C_Spell.GetSpellCooldown=function()return {startTime=0,duration=v}end;assert(not ready(10)) end
C_Spell.GetSpellCooldown=function()return hidden end;assert(not ready(10))
C_Spell.GetSpellCooldown=function()return {startTime=5,duration=30}end;assert(not ready(10))
print('PASS DEV04: hidden or malformed cooldown cannot report a ready defensive')
C_Container=nil; C_Item={GetItemCooldown=function()return 0,0 end};assert(item(1))
C_Item.GetItemCooldown=function()return 12,30 end;assert(not item(1))
print('PASS DEV04: supported item cooldown fallback')
local bars=read('FantasyGlassUI/Bars16.lua')
local texture,spell=assert(load('local ns=...\n'..block(bars,'local function ActionTexture(slot)','-- The pages the game swaps')..'\nreturn ActionTexture,SpellName'))(ns)
C_ActionBar={GetActionTexture=function(id)return id==1 and 123 or hidden end}
C_Spell.GetSpellName=function(id)return id==1 and 'Stance' or hidden end
assert(texture(1)==123 and texture(2)==nil and spell(1)=='Stance' and spell(2)==nil)
C_ActionBar=nil;C_Spell=nil;assert(texture(1)==nil and spell(1)==nil)
print('PASS DEV04: action preview tolerates absent modern APIs without legacy globals')
print('5 DEV04 contracts passed')
