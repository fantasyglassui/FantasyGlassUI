local function read(p)local f=assert(io.open(p,'rb'));local s=f:read('*a');f:close();return s end
local function block(s,a,b)local i=assert(s:find(a,1,true));local j=assert(s:find(b,i+#a,true));return s:sub(i,j-1)end
local function eq(a,b)assert(a==b,tostring(a)..' != '..tostring(b))end
strlower=string.lower
local ns={indexingTab='settings',Tr=function(_,s)return s end}
assert(load('local ns=...\n'..block(read('FantasyGlassUI/MoveMode.lua'),'ns.optionIndex = {}','-- The clock')))(ns)
local alias={key='meter'};local exact={key='meter'}
ns:IndexOption('Combat details',alias,'threat meter')
for i=1,40 do ns:IndexOption('Threat meter option '..i,{key='other'..i}) end
ns:IndexOption('Threat meter',exact)
eq(ns:SearchOptions('threat meter',1)[1].frame,exact)
local hits=ns:SearchOptions('threat meter',100);eq(#hits,41);eq(hits[1].frame,exact)
ns:IndexOption('Other exact',{key='otherexact'},'threat meter')
eq(#ns:SearchOptions('threat meter',2),2)
print('PASS duplicate aliases resolve to best rank before capped results')
local threat=read('FantasyGlassUI/ThreatMeter.lua')
local function box()
 return {SetHeight=function(self,h)self.h=h end,ClearAllPoints=function()end,SetPoint=function(self,...)self.point={...}end,SetText=function(self,t)self.text=t end}
end
local f=box();f.rows={};f.title=box()
for i=1,5 do local r=box();r.name=box();r.pct=box();f.rows[i]=r end
local repaints=0
ns.Font=function(self,fs,n)eq(self,ns);fs.font=n*(ns.fontScale or 1) end
ns.OnTheme=function(_,fn)ns.hook=fn end
local shape=assert(load('local ns,f,RefreshThreatColors=...;local C_ROW_H,C_GAP,ROW_H,GAP,C_ROWS,ROWS=10,2,16,3,3,5\n'..block(threat,'    local compactWas, scaleWas','    local function Draw')..'\nreturn Shape'))(ns,f,function()repaints=repaints+1 end)
shape(false);eq(f.rows[1].h,16);eq(f.h,117);eq(f.rows[1].name.font,11)
shape(true);eq(f.rows[1].h,10);eq(f.h,52);eq(f.title.text,'Next');eq(f.rows[1].name.font,9)
ns.fontScale=2;ns.hook();eq(f.rows[1].h,20);eq(f.rows[1].name.font,18);eq(f.h,96);eq(repaints,1)
shape(false);eq(f.rows[1].h,32);eq(f.rows[1].name.font,22);eq(f.h,217)
ns.fontScale=1;ns.hook();eq(f.h,117);eq(repaints,2)
assert(threat:find('}, ns.ThreatCompactOn())',1,true))
print('PASS normal and compact threat layout at 100% and 200%, live repaint and sample mode')
local raid=read('FantasyGlassUI/RaidFrames.lua')
local inRaid=false;IsInRaid=function()return inRaid end
ns.Yes=function(x)return x==true end;ns.Guard=function(_,_,fn)return fn end
local function widget()
 return {shown=true, scripts={},events={},Hide=function(self)self.shown=false end,Show=function(self)self.shown=true end,IsShown=function(self)return self.shown end,RegisterEvent=function(self,e)self.events[e]=true end,SetScript=function(self,k,v)self.scripts[k]=v end,HookScript=function(self,k,v)self.scripts[k]=v end}
end
local header,ticker=widget(),widget()
local b=widget();b.unit='raid1';local sample=widget();sample.unit='raid2';sample.suiSample=true
local calls=0
assert(load('local ns,header,ticker,cells,UpdateRange=...;local acc=0\n'..block(raid,'    local function RangeDriver()','    -- Put Blizzard')))(ns,header,ticker,{b,sample},function()calls=calls+1 end)
eq(ticker.shown,false);assert(ticker.events.GROUP_ROSTER_UPDATE and ticker.events.PLAYER_ENTERING_WORLD)
for i=1,600 do if ticker.shown then ticker.scripts.OnUpdate(ticker,1/60) end end
eq(calls,0)
inRaid=true;ticker.scripts.OnEvent();eq(ticker.shown,true)
ticker.scripts.OnUpdate(ticker,.25);eq(calls,0);ticker.scripts.OnUpdate(ticker,.25);eq(calls,1)
ticker.scripts.OnUpdate(ticker,.25);inRaid=false;ticker.scripts.OnEvent();eq(ticker.shown,false)
inRaid=true;ticker.scripts.OnEvent();ticker.scripts.OnUpdate(ticker,.25);eq(calls,1);ticker.scripts.OnUpdate(ticker,.25);eq(calls,2)
header.shown=false;header.scripts.OnHide();eq(ticker.shown,false)
print('PASS 600 solo frames -> zero callbacks, raid entry/exit, half-second cadence, preview exclusion, hidden header')
