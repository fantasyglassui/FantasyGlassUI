local function read(p)local f=assert(io.open(p));local s=f:read('*a');f:close();return s end
local core=read('FantasyGlassUI/Core.lua')
local combat=read('FantasyGlassUI/Combat.lua')
local ns={defaults={},CelestialFor=function(x)return x end}
local a=assert(core:find('function ns:FillDefaults(profile)',1,true))
local b=assert(core:find('-- 13.0.1:',a,true))
assert(load('local ns=...\n'..core:sub(a,b-1)))(ns)
local p=ns:FillDefaults({design=4,cooldowns=true,cdGrouped=true,cooldownSpells={'Fire'},pos={cooldowns={1},other={2}},scale={cooldowns=2,other=1},panelShow={cooldowns='COMBAT',other='ALWAYS'}})
assert(p.cooldowns==nil and p.cdGrouped==nil and p.cooldownSpells[1]=='Fire')
assert(not p.pos.cooldowns and not p.scale.cooldowns and not p.panelShow.cooldowns and p.pos.other[1]==2 and p.scale.other==1 and p.panelShow.other=='ALWAYS')
assert(not combat:find('FantasyGlassUICooldowns',1,true) and not combat:find('NewModule("cooldowns"',1,true))
for _,f in ipairs({'FeatureList','Setup','Categories'}) do
 local s=read('FantasyGlassUI_Options/'..f..'.lua');assert(not s:find('"cooldowns"',1,true) and not s:find('cdGrouped',1,true))
end
print('PASS old row and grouping retired from profiles, modules, settings and role setup')
local time=0
local state={startTime=0,duration=10,isOnGCD=false,isEnabled=true}
C_Spell={GetSpellInfo=function(n)if n=='Fire' then return {spellID=1,iconID=501} end end,GetSpellCooldown=function(id)if id==1 then return state end return {startTime=0,duration=0} end}
GetTime=function()return time end
UIParent={}
local frames={}
CreateFrame=function(kind,name,parent)
 local f={kind=kind,name=name,parent=parent}
 function f:SetAlpha(x)self.alpha=x end
 function f:SetSize(x,y)self.size={x,y}end
 function f:SetPoint()end
 function f:SetHideCountdownNumbers()end
 function f:SetDrawEdge()end
 function f:HookScript(k,fn)self.done=fn end
 function f:Clear()if self.done then self.done() end end
 function f:SetCooldown()end
 function f:RegisterEvent()end
 function f:SetScript(k,fn)self.event=fn end
 frames[#frames+1]=f;return f
end
ns.db={cooldownPulse=true,cooldownSpells={'Fire','Fire','Unknown'}}
ns.IsSecret=function()return false end
ns.Is=function(a,b)return a==b end
ns.Guard=function(_,_,f)return f end
ns.Every=function(_,_,_,f)ns.tick=f end
local hits=0
ns.CooldownPulse=function(_,icon)assert(icon==501);hits=hits+1 end
a=assert(combat:find('local function SpellInfo',1,true))
b=assert(combat:find('local function Icon',a,true))
local m=assert(combat:find('local GCD = 61304',1,true))
local e=assert(combat:find('-- Buff alerts:',m,true))
assert(load('local ns=...\nlocal Secret=function(v)return ns:IsSecret(v)end\n'..combat:sub(a,b-1)..combat:sub(m,e-1)..'\nStartPulseMonitor()'))(ns)
assert(ns:PulseWatchCount()==1 and #frames==3 and frames[1].alpha==0 and frames[3].kind=='Cooldown' and frames[3].parent==frames[1])
assert(hits==0)
time=11;ns.tick();assert(hits==1);ns.tick();assert(hits==1)
ns.db.cooldownSpells={};ns:RebuildPulseWatch();assert(ns:PulseWatchCount()==0 and hits==1)
print('PASS pulse monitor uses invisible cooldown handle, deduplicates spells and fires once; no displayed tracker')
