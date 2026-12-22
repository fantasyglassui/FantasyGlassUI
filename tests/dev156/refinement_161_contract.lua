format = string.format
local function read(p) local f=assert(io.open(p,'rb')); local s=f:read('*a');f:close();return s end
local function block(s,a,b) local i=assert(s:find(a,1,true));local j=assert(s:find(b,i+#a,true));return s:sub(i,j-1) end
local n=0
local function test(name,fn) fn(); n=n+1; print('PASS 16.1 refinement: '..name) end
local skin=read('FantasyGlassUI/Skin.lua')
local hidden={}
local ns={IsSecret=function(_,v)return v==hidden end,Yes=function(v)return v==true end}
assert(load('local ns=...\n'..block(skin,'local auraCooldownCache','-- Shared label geometry')))(ns)
local function cd()
 local c={calls=0,legacy=0,shown=false}
 function c:SetCooldownFromExpirationTime(e,d) self.calls=self.calls+1; self.e=e;self.d=d;return self.answer end
 function c:SetCooldown(e,d) self.legacy=self.legacy+1;self.e=e;self.d=d;return self.legacyAnswer end
 function c:Show() self.shown=true end
 function c:Hide() self.shown=false end
 function c:IsShown() return self.shown end
 return c
end
test('unchanged readable timer draws once across 100 refreshes',function()
 local c=cd(); for _=1,100 do assert(ns.UpdateAuraCooldown(c,120,30)) end
 assert(c.calls==1 and c.legacy==0 and c.shown)
end)
test('expiration or duration change, hide and reuse, each redraw',function()
 local c=cd(); ns.UpdateAuraCooldown(c,120,30);ns.UpdateAuraCooldown(c,130,30);ns.UpdateAuraCooldown(c,130,20)
 c:Hide();ns.UpdateAuraCooldown(c,130,20);assert(c.calls==4 and c.shown)
end)
test('hidden values always pass directly, never cache or subtract',function()
 local c=cd();ns.UpdateAuraCooldown(c,100,10);ns.UpdateAuraCooldown(c,hidden,hidden);ns.UpdateAuraCooldown(c,hidden,hidden)
 ns.UpdateAuraCooldown(c,100,10);assert(c.calls==4 and c.legacy==0)
 c.answer=false;assert(not ns.UpdateAuraCooldown(c,hidden,hidden) and not c.shown and c.legacy==0)
end)
test('false or throwing modern setter falls back for plain values and retries failed writes',function()
 local c=cd();c.answer=false;c.legacyAnswer=false
 assert(not ns.UpdateAuraCooldown(c,100,10));assert(not ns.UpdateAuraCooldown(c,100,10)); assert(c.calls==2 and c.legacy==2)
 c.legacyAnswer=nil;assert(ns.UpdateAuraCooldown(c,100,10));assert(c.e==90)
 c:SetCooldownFromExpirationTime(100,10);c.SetCooldownFromExpirationTime=function() error('old client') end
 assert(ns.UpdateAuraCooldown(c,110,10));assert(c.e==100)
end)
test('without modern setter, malformed or hidden timing is never sent to legacy arithmetic',function()
 local c=cd();c.SetCooldownFromExpirationTime=nil;assert(not ns.UpdateAuraCooldown(c,hidden,30))
 assert(not ns.UpdateAuraCooldown(c,0/0,30));assert(not ns.UpdateAuraCooldown(c,math.huge,30))
 assert(c.legacy==0);assert(ns.UpdateAuraCooldown(c,120,30) and c.e==90)
end)
test('fallback smooth-bar driver arms on work and disarms once finished or canceled',function()
 local f={}
 function f:SetScript(_,fn) self.fn=fn end
 local n2={db={smoothBars=true},Motion=function()return true end,IsSecret=function(_,v)return v==hidden end}
 assert(load('local ns,CreateFrame=...\nlocal EASE=nil\n'..block(skin,'local gliding = {}','-- Windows fade in')))(n2,function()return f end)
 local b={v=0,GetValue=function(self)return self.v end,SetValue=function(self,v)self.v=v end,GetMinMaxValues=function()return 0,100 end}
 assert(f.fn==nil);n2:SetBar(b,40);assert(f.fn);f.fn(nil,1);assert(b.v==40 and f.fn==nil)
 n2:SetBar(b,80);assert(f.fn);n2.db.smoothBars=false;n2:SetBar(b,60);assert(not f.fn and b.v==60)
 n2.db.smoothBars=true;n2:SetBar(b,20);n2:SetBar(b,hidden);assert(not f.fn and b.v==hidden)
end)
test('all four aura surfaces use the shared timer and player and target poll use scheduler',function()
 for _,file in ipairs({'Auras','Nameplates','RaidFrames','UnitFrames'}) do assert(read('FantasyGlassUI/'..file..'.lua'):find('ns.UpdateAuraCooldown',1,true)) end
 assert(read('FantasyGlassUI/Auras.lua'):find('ns:Every(1, "Buff bar timers"',1,true))
 assert(read('FantasyGlassUI/UnitFrames.lua'):find('ns:Every(0.25, "Target-of-target refresh"',1,true))
end)
test('pack refusal never records a pending switch',function()
 local n2={IsSecret=function(_,v)return v==hidden end,Print=function()end,Tr=function(_,s)return s end,
 NewModule=function()end,AddReportSection=function()end,toolCommands={}}
 -- Run just the real pack switch and state reader in an isolated fixture.
 local p=read('FantasyGlassUI/Packs16.lua')
 local state=assert(load('local ns=...\nlocal pendingState={}\nlocal function Plain(v)return not ns:IsSecret(v)end\nlocal function Tr(s)return s end\n'..block(p,'function ns:SetPackEnabled16','-- The words for a pack')..'\nreturn pendingState'))(n2)
 n2.PackByID16=function()return{addon='Gold',label='Gold'}end
 local saved=0;local api={DisableAddOn=function()return false end,SaveAddOns=function()saved=saved+1 end}
 assert(not n2:SetPackEnabled16('gold',false,api) and not state.Gold and saved==0)
 api.DisableAddOn=function()return hidden end;assert(not n2:SetPackEnabled16('gold',false,api) and saved==0)
 api.DisableAddOn=function()end;assert(n2:SetPackEnabled16('gold',false,api) and state.Gold=='off' and saved==1)
end)
test('pack search asks the AddOns API only for matching packs',function()
 local queries=0
 local n2={IsSecret=function()return false end,Tr=function(_,s)return s end,featureLabels={fightLog='Fight history'}}
 local p=read('FantasyGlassUI/Packs16.lua')
 assert(load('local ns=...\nlocal function Tr(s)return s end\n'..block(p,'ns.PACKS16 = {','function ns.PackByID16')))(n2)
 n2.PackStatus16=function()queries=queries+1;return{installed=false}end
 assert(load('local ns=...\nlocal function Tr(s)return s end\n'..block(p,'function ns.PackSearchHits16','-- (idea 4)')))(n2)
 assert(#n2.PackSearchHits16('xyz-no-match')==0 and queries==0)
 assert(#n2.PackSearchHits16('fight history')==1 and queries==1)
 assert(#n2.PackSearchHits16('fight history',3,nil,{analytics={loaded=true}})==0 and queries==1)
end)
test('combined combat and general text scale is supported in meter rows',function()
 local m={IsSecret=function()return false end,NewModule=function()end}
 assert(loadfile('FantasyGlassUI/DamageMeter.lua'))('FantasyGlassUI',m)
 assert(m.MeterGeometry(1).row==18 and m.MeterGeometry(4).row==72 and m.MeterGeometry(5).row==72)
 for _,scale in ipairs({1,2,3,4}) do
  local g=m.MeterGeometry(scale)
  for h=0,800 do
   local threat=m.MeterThreatRowsThatFit(h,3,g);local fit=m.MeterRowsThatFit(h,threat,g)
   if threat>0 then assert(fit>0) end
   if fit>0 then assert(g.header+fit*(g.row+2)+6+(threat>0 and g.label+threat*(g.threat+2)+4 or 0)<=h) end
  end
 end
end)
print(n..' 16.1 refinement tests passed')
