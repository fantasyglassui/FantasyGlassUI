local function read(p) local f=assert(io.open(p,'rb'));local s=f:read('*a');f:close();return s end
local function block(s,a,b) local i=assert(s:find(a,1,true));local j=assert(s:find(b,i+#a,true));return s:sub(i,j-1) end
local n=0
local function test(name,fn) fn();n=n+1;print('PASS DEV02: '..name) end
local skin=read('FantasyGlassUI/Skin.lua')
local hidden=setmetatable({}, {__sub=function()error('hidden math')end,__lt=function()error('hidden compare')end})
local ns={IsSecret=function(_,v)return rawequal(v,hidden)end,Yes=function(v)return v==true end,NewModule=function()end}
assert(load('local ns=...\n'..block(skin,'local auraCooldownCache','-- Shared label geometry')))(ns)
local c={writes=0,shown=false}
function c:SetCooldownFromExpirationTime(e,d) self.writes=self.writes+1 end
function c:Show()self.shown=true end
function c:Hide()self.shown=false end
function c:IsShown()return self.shown end
test('malformed timing clears stale animation without sending invalid inputs',function()
 for _,v in ipairs({0/0,math.huge,-1,'bad',false}) do
  assert(ns.UpdateAuraCooldown(c,100,20))
  local old=c.writes
  assert(not ns.UpdateAuraCooldown(c,v,20) and not c.shown and c.writes==old)
  assert(not ns.UpdateAuraCooldown(c,hidden,v) and c.writes==old)
 end
 assert(not ns.UpdateAuraCooldown(c,100,nil))
 assert(ns.UpdateAuraCooldown(c,hidden,20))
end)
test('failed visibility check causes a fresh cooldown write',function()
 ns.UpdateAuraCooldown(c,100,20);local old=c.writes
 c.IsShown=function()error('unreadable')end
 assert(ns.UpdateAuraCooldown(c,100,20) and c.writes==old+1)
end)
local driver={SetScript=function(self,_,fn)self.fn=fn end}
ns.db={smoothBars=true}
ns.Motion=function()return true end
assert(load('local ns,CreateFrame=...\nlocal EASE=nil\n'..block(skin,'local gliding = {}','-- Windows fade in')))(ns,function()return driver end)
local b={v=0,GetValue=function(self)return self.v end,SetValue=function(self,v)self.v=v end,GetMinMaxValues=function()return hidden,100 end}
test('hidden minimum range cannot trigger fallback arithmetic',function()
 ns:SetBar(b,30);driver.fn(nil,1/60); assert(b.v>0 and b.v<30)
 driver.fn(nil,1);assert(b.v==30 and not driver.fn)
end)
test('invalid value cancels outstanding motion without invalid statusbar write',function()
 ns:SetBar(b,80);ns:SetBar(b,0/0);assert(b.v==30 and not driver.fn)
 ns:SetBar(b,math.huge);assert(b.v==30 and not driver.fn)
end)
test('in-flight motion honors changed preference and malformed elapsed',function()
 ns:SetBar(b,80);ns.db.smoothBars=false;driver.fn(nil,0.01);assert(b.v==80 and not driver.fn)
 ns.db.smoothBars=true;ns:SetBar(b,25);driver.fn(nil,0/0);assert(b.v==25 and not driver.fn)
end)
assert(loadfile('FantasyGlassUI/DamageMeter.lua'))('FantasyGlassUI',ns)
assert(loadfile('FantasyGlassUI/ThreatMeter.lua'))('FantasyGlassUI',ns)
test('meter rejects nonfinite figures and overflowing computed values',function()
 assert(ns.MeterPerSecond({amountPerSecond=0/0,totalAmount=100},{duration=2})==50)
 assert(ns.MeterPerSecond({totalAmount=math.huge},{duration=2})==nil)
 assert(ns.MeterPerSecond({totalAmount=1e308},{duration=1e-308})==nil)
 assert(rawequal(ns.MeterPerSecond({amountPerSecond=hidden}),hidden))
 assert(ns.MeterPerSecond({totalAmount=10},{durationSeconds=hidden})==nil)
end)
test('nonfinite geometry and counts fall back to safe bounded defaults',function()
 assert(ns.MeterGeometry(0/0).scale==1 and ns.MeterGeometry(hidden).scale==1)
 assert(ns.MeterRowsThatFit(200,0/0)==ns.MeterRowsThatFit(200,0))
 assert(ns.MeterThreatRowsThatFit(200,math.huge)==0)
end)
test('invalid threat percentages preserve original order and neutral color',function()
 local l={{pct=5},{pct=0/0},{pct=90}}
 local _,sorted=ns.SortThreat(l);assert(not sorted and l[1].pct==5)
 assert(ns.ThreatRowColor(math.huge,true)=='@accent')
 assert(ns.ThreatRowColor(0/0,true)=='@accent')
 assert(ns.ThreatRowColor(100,true)=='bad')
end)
test('negative threat limit terminates and malformed threat data is omitted',function()
 local saved={UnitExists=UnitExists,UnitCanAttack=UnitCanAttack,UnitDetailedThreatSituation=UnitDetailedThreatSituation,IsInRaid=IsInRaid,IsInGroup=IsInGroup}
 UnitExists=function()return true end;UnitCanAttack=function()return true end
 IsInRaid=function()return false end;IsInGroup=function()return true end
 UnitDetailedThreatSituation=function(u) return nil,nil,u=='party1' and math.huge or (u=='player' and 100 or 20) end
 assert(#ns:ThreatOnTarget(-1)==0)
 assert(#ns:ThreatOnTarget(40)==5)
 for _,k in ipairs({'UnitExists','UnitCanAttack','UnitDetailedThreatSituation','IsInRaid','IsInGroup'}) do _G[k]=saved[k] end
end)
print(n..' DEV02 contracts passed')
