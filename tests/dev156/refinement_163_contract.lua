-- Exercise the live periodic aura callback without building the protected UI.
local f=assert(io.open('FantasyGlassUI/Auras.lua','rb'))
local s=f:read('*a');f:close()
local i=assert(s:find('local slow, lastEnchants, lastFull',1,true))
local j=assert(s:find('    end)\n    refresh()',i,true))
local code=s:sub(i,j+7)
local now,full,buff,poll=100,0,0,nil
local hidden={}
local ns={
    Guard=function(_,_,fn)return fn end,
    Every=function(_,seconds,_,fn)assert(seconds==1);poll=fn end,
    WeaponEnchantInfo=function()return false,nil,nil,nil,false,nil,nil,nil,false end
}
local function reset()
    full,buff=0,0;now=100
    assert(load('local ns,Secret,GetTime,refresh,buffs=...\n'..code))(
       ns,function(v)return rawequal(v,hidden)end,function()return now end,
       function()full=full+1 end,{Update=function()buff=buff+1 end})
end
reset()
for x=1,4 do now=100+x;poll();assert(full==0)end
now=105;poll();assert(full==1)
print('PASS DEV03: normal five-second aura refresh')
reset()
now=112;poll();assert(full==1)
now=113;poll();assert(full==1)
print('PASS DEV03: missed shared ticks cause one full refresh without catch-up burst')
reset()
now=hidden;for _=1,5 do poll()end;assert(full==1)
print('PASS DEV03: unreadable clock falls back to counted ticks')
reset()
now=80;poll();assert(full==0)
for _=1,4 do poll()end;assert(full==1)
print('PASS DEV03: backward clock falls back and resets baseline')
print('4 DEV03 contracts passed')
