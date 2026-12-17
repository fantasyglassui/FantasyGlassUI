local function read(p)local f=assert(io.open(p,'rb'));local s=f:read('*a');f:close();return s end
local function block(s,a,b)local i=assert(s:find(a,1,true));local j=assert(s:find(b,i+#a,true));return s:sub(i,j-1)end
local function eq(a,b)assert(a==b,tostring(a)..' != '..tostring(b))end
local ns={IsSecret=function(_,v)return v==123456 end,NewModule=function()end}
assert(loadfile('FantasyGlassUI/DamageMeter.lua'))('FantasyGlassUI',ns)
local base=ns.MeterGeometry(1)
eq(base.row,18);eq(base.header,22);eq(base.threat,14);eq(base.label,16)
eq(ns.MeterRowsThatFit(256,3,base),8)
eq(ns.MeterRowsThatFit(0,0,base),0)
eq(ns.MeterRowsThatFit(123456,0,base),8)
for _,scale in ipairs({.7,1,1.25,1.5,2,3}) do
 local g=ns.MeterGeometry(scale)
 for height=0,600 do
  local count=ns.MeterThreatRowsThatFit(height,3,g)
  local fit=ns.MeterRowsThatFit(height,count,g)
  assert(count>=0 and count<=3 and fit>=0 and fit<=12)
  if count>0 then assert(fit>=1) end
  if fit>0 then
   local required=g.header+fit*(g.row+2)+6
   if count>0 then required=required+g.label+count*(g.threat+2)+4 end
   assert(required<=height)
  end
  if count<3 then assert(ns.MeterRowsThatFit(height,count+1,g)<1) end
 end
end
print('PASS 3606 layout cases: 70–200% scaling, short drawers, damage priority, no reserved-space overlap')
local s=read('FantasyGlassUI/DamageMeter.lua')
local function frame()
 return {points={},clears=0,sets=0,SetHeight=function(self,h)self.h=h end,SetWidth=function(self,w)self.w=w end,ClearAllPoints=function(self)self.points={};self.clears=self.clears+1 end,SetPoint=function(self,...)self.points[#self.points+1]={...};self.sets=self.sets+1 end}
end
local header,empty,panel=frame(),frame(),frame()
local rows,threatRows={},{};
for i=1,12 do rows[i]=frame() end;for i=1,3 do threatRows[i]=frame() end
local layout=assert(load('local ns,header,empty,panel,rows,threatRows,docked=...;local ROW_GAP,THREAT_GAP,THREAT_MAX=2,2,3\n'..block(s,'    local geometry','    local function ShowThreat')..'\nreturn Layout'))(ns,header,empty,panel,rows,threatRows,false)
ns.fontScale=1;assert(layout());eq(panel.h,256);eq(header.h,18);eq(rows[1].h,18);eq(threatRows[1].h,14)
local clears=rows[1].clears;assert(not layout());eq(rows[1].clears,clears)
ns.fontScale=2;assert(layout());eq(panel.h,480);eq(header.h,40);eq(rows[1].h,36);eq(threatRows[1].h,28);eq(rows[2].points[1][3],-82)
ns.fontScale=1;assert(layout());eq(panel.h,256)
local dock=assert(load('local ns,header,empty,panel,rows,threatRows,docked=...;local ROW_GAP,THREAT_GAP,THREAT_MAX=2,2,3\n'..block(s,'    local geometry','    local function ShowThreat')..'\nreturn Layout'))(ns,header,empty,panel,rows,threatRows,true)
panel.h=140;ns.fontScale=2;assert(dock());eq(panel.h,140)
print('PASS actual layout function resizes standalone, respects drawer, ignores unchanged scale')
local body,chat=frame(),frame();panel=frame()
local place,side=assert(load('local panel,body,chat=...;local side="RIGHT"\n'..block(s,'    local placedSide','    -- the tab on its edge')..'\nreturn Place,function(v)side=v end'))(panel,body,chat)
for i=1,60 do place(i) end
eq(panel.clears,1);eq(body.clears,1);eq(panel.sets,2);eq(body.sets,2);eq(panel.w,60)
side('LEFT');place(20);eq(panel.clears,2);eq(body.clears,2);eq(panel.points[1][1],'TOPRIGHT');eq(body.points[1][1],'TOPLEFT')
place(0);eq(panel.w,1);eq(panel.clears,2)
print('PASS 60 animated width updates -> one anchor setup; side changes reanchor once')
assert(s:find('if Secret(src.isLocalPlayer) or src.isLocalPlayer ~= nil then return false end',1,true))
print('PASS protected local-player flag checked before comparison')
