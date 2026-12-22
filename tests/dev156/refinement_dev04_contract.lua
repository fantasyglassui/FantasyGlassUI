local function read(p)local f=assert(io.open(p,'rb'));local s=f:read('*a');f:close();return s end
local function block(s,a,b)local i=assert(s:find(a,1,true));local j=assert(s:find(b,i+#a,true));return s:sub(i,j-1)end
local function eq(a,b)assert(a==b,tostring(a)..' != '..tostring(b))end
local raid=read('FantasyGlassUI/RaidFrames.lua')
local unit=read('FantasyGlassUI/UnitFrames.lua')
local restricted={}
local ns={IsSecret=function(_,v)return v==restricted end,Yes=function(v)return v==true end}
assert(load('local ns=...\n'..block(read('FantasyGlassUI/Skin.lua'),'local auraCooldownCache','-- Shared label geometry')))(ns)
assert(load('local ns=...\n'..block(raid,'function ns.RaidGridBounds','-- The game\'s own raid frame settings')))(ns)
local count=0
for per=1,10 do for gap=0,12 do for _,horizontal in ipairs({false,true}) do
 local w,h=ns.RaidGridBounds(78,38,{perColumn=per,gap=gap,horizontal=horizontal})
 local c,r=math.ceil(40/per),per;if horizontal then c,r=r,c end
 eq(w,c*78+(c-1)*gap);eq(h,r*38+(r-1)*gap);count=count+1
end end end
eq(count,260);print('PASS 260 raid grid bounds combinations')
assert(load('local ns=...;local Secret=function(v)return ns:IsSecret(v)end\n'..block(raid,'function ns.RaidFirstVisibleDebuff','-- (14.0) the switch for the diamonds')..'\nreturn UpdateDebuffs'))(ns)
local calls=0
ns.AuraBlocked=function(name)return name=='hide' end
local function get(_,i,filter)eq(filter,'HARMFUL');calls=calls+1;return i<=3 and {name='hide'} or i==4 and {name='visible'} or nil end
eq(ns.RaidFirstVisibleDebuff('raid1',get).name,'visible');eq(calls,4)
calls=0;eq(ns.RaidFirstVisibleDebuff('raid1',function()calls=calls+1;return {name='hide'}end),nil);eq(calls,40)
for width=40,200 do for requested=0,3 do for _,debuff in ipairs({false,true}) do
 local n=ns.RaidHotSlots(width,requested,debuff);assert(n>=0 and n<=requested)
 if n>0 then assert(2+(n-1)*13+11 <= width-2-(debuff and 15 or 0)) end
 if n<requested then assert(2+n*13+11 > width-2-(debuff and 15 or 0)) end
end end end
eq(ns.RaidHotSlots(78,3,true),3);eq(ns.RaidHotSlots(40,3,true),1)
eq(ns.RaidHotSlots(restricted,3,true),3)
print('PASS hidden debuff scan bounded at 40; 1288 HoT layout cases')
local function frame()
 return {shown=true,SetSize=function(self,w,h)self.w,self.h=w,h end,SetWidth=function(self,w)self.w=w end,SetAttribute=function(self,k,v)self[k]=v end,IsShown=function(self)return self.shown end}
end
local combat=true;InCombatLockdown=function()return combat end
ns.Print=function()end
ns.db={partyW=180,partyH=36,raidW=78,raidH=38}
ns.RaidDesign=function()return {perColumn=5,gap=4,horizontal=false}end
ns.RaidHealerModeOn=function()return false end
ns.RaidCellSize=function(w,h)return w,h end
local anchor,header=frame(),frame()
local b=frame();b.unit='raid1';b.incoming=frame()
local applied,place=0,0
assert(load('local ns,anchor,header,cells,samples,PlaceSample,UpdateDebuffs=...;local CELL_W,CELL_H,GAP=78,38,4\n'..block(raid,'    function ns:ResizeRaid()','    ns.PlaceRaidSamples =')))(ns,anchor,header,{b},{frame()},function()place=place+1 end,function()applied=applied+1 end)
eq(ns:ResizeRaid(),false);eq(ns.raidResizePending,true);eq(b.w,nil);eq(applied,0)
combat=false;eq(ns:ResizeRaid(),true);eq(ns.raidResizePending,nil);eq(b.w,78);eq(b.incoming.w,76);eq(place,1);eq(applied,1);eq(anchor.w,652);eq(anchor.h,206)
local f=frame();f.sizeKey='party';f.auras=frame()
local changed=0
assert(load('local ns,frames,Layout,UpdateAll=...\n'..block(unit,'    function ns:ResizeUnitFrames()','    -- Preview (/fgui test)')))(ns,{f},function()changed=changed+1 end,function()end)
combat=true;eq(ns:ResizeUnitFrames(),false);eq(ns.unitResizePending,true);eq(changed,0)
combat=false;eq(ns:ResizeUnitFrames(),true);eq(ns.unitResizePending,nil);eq(f.w,180);eq(f.auras.w,180);eq(changed,1)
assert(raid:find('event == "PLAYER_REGEN_ENABLED" and ns.raidResizePending then ns:ResizeRaid()',1,true))
assert(unit:find('if ns.unitResizePending then ns:ResizeUnitFrames() end',1,true))
print('PASS actual resize functions defer in combat, restore latest size and update aura geometry after combat')

local update=assert(load('local ns=...;local Secret=function(v)return ns:IsSecret(v)end\n'..block(raid,'function ns.RaidFirstVisibleDebuff','-- (14.0) the switch for the diamonds')..'\nreturn UpdateDebuffs'))(ns)
local function icon()
 return {shown=false,Show=function(self)self.shown=true end,Hide=function(self)self.shown=false end,SetTexture=function(self,v)self.tex=v end,SetText=function(self,v)self.text=v end,SetTextColor=function()end}
end
local function hot()
 local h=icon();h.tex=icon();h.cd=icon();h.cd.SetCooldownFromExpirationTime=function(self,t,d)self.expires=t;self.duration=d end;return h
end
local cell={unit='raid1',w=40,GetWidth=function(self)return self.w end,debuff=icon(),dispel=icon(),dispelMark=icon(),hots={hot(),hot(),hot()}}
cell.debuff.icon=icon()
ns.db.colorblind=false
ns.AuraDesign=function()return {hots=3,debuff=true,dispel=true}end
local helpful={{name='hide',icon=7},{name='okay',icon=8,expirationTime=20,duration=5},{name='okay2',icon=9,expirationTime=25,duration=7}}
local harmful={{name='hide',icon=1},{name='hide',icon=2},{name='okay',icon=3}}
ns.GetAura=function(_,i,filter)if filter=='HARMFUL' then return harmful[i] elseif filter=='HARMFUL|RAID' then return harmful[1] else return helpful[i] end end
update(cell);eq(cell.debuff.icon.tex,3);eq(cell.dispel.shown,true);eq(cell.hots[1].tex.tex,8);eq(cell.hots[1].cd.expires,20);eq(cell.hots[2].shown,false)
cell.w=78;update(cell);eq(cell.hots[2].shown,true);eq(cell.hots[2].tex.tex,9);eq(cell.hots[2].cd.duration,7)
helpful={};harmful={};update(cell);eq(cell.dispel.shown,false);eq(cell.debuff.shown,false);eq(cell.hots[1].shown,false);eq(cell.hots[2].shown,false)
print('PASS actual raid aura update filters blocked icons, retains dispel warning and native cooldowns, clears recycled icons')

-- Run the native-frame Style path with missing buff list and late-created lettering.
local nativeStyle=assert(load('local ns,done,barArt,IsTexture,RestyleBar=...;local EDGES={}\n'..block(raid,'    local function CropAuraList','    function ns:RestyleRaidLettering')..'\nreturn Style'))(ns,{}, {},function(o)return type(o)=='table' and o.isTexture end,function()end)
local cropped,fonts=0,0
ns.Font=function()fonts=fonts+1 end
ns.RaidDesign=function()return {nameSize=11,statusSize=10} end
local tex={isTexture=true,SetTexCoord=function()cropped=cropped+1 end}
local native={healthBar={SetStatusBarTexture=function()end},debuffFrames={{icon=tex}}}
nativeStyle(native);eq(cropped,1);eq(fonts,0)
native.name={};native.statusText={};nativeStyle(native);eq(cropped,1);eq(fonts,2)
nativeStyle(native);eq(fonts,2);eq(cropped,1)
native.debuffFrames[1].icon={isTexture=true,SetTexCoord=function()cropped=cropped+1 end};nativeStyle(native);eq(cropped,2)
print('PASS native compact frames crop debuffs without buff list; late fonts and replacement icons style once')
