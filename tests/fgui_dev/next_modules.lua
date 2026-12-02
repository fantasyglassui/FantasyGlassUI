-- Run from the package root: texlua tests/next_modules.lua (or lua tests/next_modules.lua).
local ns={root={},api={},PrintRaw=function() end}
local clock, combat, fishing = 10,false,true
local frames={}
function GetTime() return clock end
function debugprofilestop() return clock*1000 end
function InCombatLockdown() return combat end
local hidden={}
function issecretvalue(v) return v==hidden end
function CreateFrame()
    local f={scripts={},events={}}
    function f:SetScript(k,v) self.scripts[k]=v end
    function f:RegisterEvent(e) if e=='UNKNOWN' then error('bad event') end; self.events[e]=true end
    function f:UnregisterEvent(e) self.events[e]=nil end
    frames[#frames+1]=f; return f
end
function IsFishingLoot() return fishing end
function GetNumLootItems() return 2 end
function GetLootSlotLink(i) return i==1 and '|Hitem:123:0|h[Fish]|h' or '|Hitem:456:0|h[Fish 2]|h' end
function GetLootSlotInfo(i) return nil,nil,i end
C_Map={GetBestMapForUnit=function() return 7 end,GetPlayerMapPosition=function() return {x=.25,y=.5} end}
ns.PriceEntry=function() return {price=120,day=20261201,hist={[20261129]=80,[20261130]=100,[20261201]=120}} end
ns.PriceHouseKey=function() return 'Realm|Alliance' end
ns.Today=function() return 20261201 end
ns.DaysBetween=function() return 0 end
ns.GoldItemValue=function(id) if id==123 then return 100,'ah',20261201 end return 0 end
local function loadModule(n) assert(loadfile('FantasyGlassUI/'..n..'.lua'))('FantasyGlassUI',ns) end
for _,name in ipairs({'NextRuntime','NextGathering','NextEconomy','NextAPI'}) do loadModule(name) end
local R,G,E,X=ns.nextRuntime,ns.nextGathering,ns.nextEconomy,ns.api.Extensions
local passed=0
local function check(name,fn) fn(); passed=passed+1; print('PASS '..name) end
local function fire(e,...) for _,f in ipairs(frames) do if f.events[e] then f.scripts.OnEvent(f,e,...) end end end
check('secret and nonfinite values rejected',function() assert(R.number(hidden)==nil and R.number(math.huge)==nil and R.number(2)==2) end)
check('unknown event is isolated',function() assert(R.subscribe('bad','UNKNOWN',function() end)==nil) end)
check('circuit opens after three consecutive errors and can be reset',function()
    for i=1,4 do R.invoke('failure',function() error('bad') end) end
    local s=R.stats().failure; assert(s.calls==3 and s.errors==3 and s.disabled); assert(R.reset('failure')); assert(R.invoke('failure',function() end)); assert(not R.stats().failure.disabled)
end)
check('scheduler defers combat jobs and cancels cleanly',function()
    local calls=0; local stop=R.every('job',1,function() calls=calls+1 end,true)
    clock=clock+1; combat=true; R.tick(); assert(calls==0); combat=false; R.tick(); assert(calls==1); R.tick(); assert(calls==1); assert(stop()); clock=clock+2; R.tick(); assert(calls==1 and not frames[1].scripts.OnUpdate)
end)
check('plugin registration, duplicate protection, unsubscribe and dispose',function()
    local p=assert(X.RegisterPlugin('sample','1')); assert(not X.RegisterPlugin('sample','1')); local calls=0
    local cancel=assert(p.Subscribe('loot','LOOT_OPENED',function() calls=calls+1 end)); assert(not p.Subscribe('loot','LOOT_OPENED',function() end)); fire('LOOT_OPENED'); assert(calls==1); assert(cancel()); fire('LOOT_OPENED'); assert(calls==1); assert(p.Subscribe('loot','LOOT_OPENED',function() calls=calls+1 end)); assert(p.Dispose()); fire('LOOT_OPENED'); assert(calls==1 and #X.ListPlugins()==0)
end)
check('plugin event boundary strips secrets and opaque objects, preserves nil slots',function()
    local p=assert(X.RegisterPlugin('filtered','1')); local n,a,b,c,d,e,f
    assert(p.Subscribe('event','LOOT_OPENED',function(ev,...) assert(ev=='LOOT_OPENED'); n=select('#',...); a,b,c,d,e,f=... end))
    fire('LOOT_OPENED','readable',hidden,17,{},false,nil)
    assert(n==6 and a=='readable' and b==nil and c==17 and d==nil and e==false and f==nil); p.Dispose()
end)
check('API reads filter individual restricted returns; copy never indexes secret keys',function()
    local a,b,c=R.ask(function() return 'a',hidden,42 end); assert(a=='a' and b==nil and c==42)
    assert(R.copy({visible=4,hidden=hidden}).visible==4); assert(R.copy({[hidden]=3})==nil)
    local t=setmetatable({x=3},{__pairs=function() error('must not invoke __pairs') end}); assert(R.copy(t).x==3)
    local original=issecretvalue; issecretvalue=function() error('probe failed') end; assert(R.number(4)==nil and not R.readable('x')); issecretvalue=original
end)
check('shared client helpers decline secret and uncertain chat lockdown',function()
    loadModule('ClientValues'); local original=C_ChatInfo; assert(ns:IsSecret(hidden)); assert(not ns.Is(hidden,hidden)); assert(not ns.Yes(hidden))
    C_ChatInfo=nil; assert(ns:MessagingLocked()); C_ChatInfo={InChatMessagingLockdown=function() return hidden end}; assert(ns:MessagingLocked()); C_ChatInfo.InChatMessagingLockdown=function() return false end; assert(not ns:MessagingLocked()); C_ChatInfo=original
end)
check('fishing uses client signal and deduplicates loot windows',function()
    assert(G.start()); fishing=false; fire('LOOT_OPENED'); assert(G.session().windows==0); fishing=true; fire('LOOT_OPENED'); fire('LOOT_OPENED'); assert(G.session().windows==1 and G.session().items[456]==2); fire('LOOT_CLOSED'); clock=clock+30; fire('LOOT_OPENED'); assert(G.session().windows==2); local s=G.stop(); assert(s.items[123]==2 and #G.history()==1); assert(G.fishingMaps()[7].cells['5:10']==2); G.disable()
end)
check('gather heatmap and pricing use existing records without mutating them',function()
    ns.root.goldGather={[7]={secs=60,n=2,items={[123]=4,[456]=2}}}; ns.root.plannerNodesSeen={[7]={{x=25,y=50},{x=100,y=100}}}
    local g=G.gatherMap(7); assert(g.nodes['5:10']==1 and g.nodes['19:19']==1); g.items[123]=0; assert(ns.root.goldGather[7].items[123]==4); local row=E.gatherRanking()[1]; assert(row.copperPerHour==24000 and row.unpricedUnits==2)
end)
check('historical median and volatility',function() local p=assert(E.price(123)); assert(p.samples==3 and p.median==100 and p.mad==20 and p.changePct==50 and p.house=='Realm|Alliance') end)
check('expected profit and crafting calculations',function()
    local p=assert(E.scenario(100,200,.5,.05,10)); assert(p.expected==-10 and p.profitIfSold==90); assert(not E.scenario(100,200,2,.05,10)); local c=assert(E.craft({{quantity=2,unitCost=50}},{{quantity=1,unitPrice=200}},1,.05,10)); assert(c.expected==90)
end)
check('shared timer preserves callback cadence',function()
    ns.Guard=function(_,_,f) return f end; loadModule('SharedTimers'); local calls=0; local f=frames[#frames]; ns:Every(1,'one',function(v) assert(v==1); calls=calls+1 end); local tick=f.scripts.OnUpdate; tick(f,.5); assert(calls==0); tick(f,.5); assert(calls==1); tick(f,5); assert(calls==2)
end)
check('legacy lockdown helper and public panel API reject protected or forbidden frames',function()
    ns.Guard=function(_,_,f) return f end; loadModule('Blocked'); local f={IsForbidden=function() return false end,IsProtected=function() return false end,SetPoint=function() end,SetBackdrop=function() error('protected style attempted') end}
    combat=true; assert(not ns:Locked(f)); f.IsProtected=function() return true end; assert(ns:Locked(f)); combat=false; f.IsForbidden=function() return hidden end; assert(ns:Locked(f))
    f.IsForbidden=function() return false end; loadModule('API'); local calls=0; ns.RegisterMovable=function() calls=calls+1; return {} end; assert(not ns.api.RegisterPanel(f,'test','test')); assert(not ns.api.Style(f)); assert(calls==0); f.IsProtected=function() return false end; assert(ns.api.RegisterPanel(f,'test','test') and calls==1); combat=true; assert(not ns.api.RegisterPanel(f,'test2','test2') and calls==1); combat=false
end)
print(passed..' tests passed')
