-- (17.0 in Fantasy Glass UI: range fade) The 16.2 import (Configuration/Legacy.lua B.propose) carries 16.x's range fade
-- (rangeFade16, rangeFadeAlpha16) to 17.0's rangeFade and rangeAlpha, at the nearest opacity 17.0 offers.
unpack=unpack or table.unpack
local n=0
local function test(name,fn) fn(); n=n+1; print('PASS legacyrange17: '..name) end
local F={text={},store={},layout={},character='Mira-Realm'}
_G.FantasyGlassUI17=F
function F.T(k) return k end
function F.finite(v) return type(v)=='number' and v==v and v>-math.huge and v<math.huge end
function F.clean(s,max) return type(s)=='string' and #s>0 and #s<=(max or 64) end
function F.copy(t) if type(t)~='table' then return t end local c={} for k,v in pairs(t) do c[k]=F.copy(v) end return c end
for _,file in ipairs({'Client/Capabilities.lua','Configuration/Settings.lua','Configuration/Legacy.lua'}) do
    assert(loadfile('FantasyGlassUI_Remastered/'..file))('FantasyGlassUI_Remastered',F)
end
F.saved=F.settings.resolve({})
local function group(source) local r=assert(F.legacy.propose(source,'Profile')) return r.groups[4] end
test('16.x range fade on: 17.0 fades party and raid, at the nearest opacity it offers',function()
    local g=group({rangeFade16=true,rangeFadeAlpha16=45})
    assert(g.rangeFade=='Party and raid' and g.rangeAlpha==45)
    g=group({rangeFade16=true,rangeFadeAlpha16=12})
    assert(g.rangeAlpha==30,'below the lowest: the lowest, got '..tostring(g.rangeAlpha))
    g=group({rangeFade16=true,rangeFadeAlpha16=66})
    assert(g.rangeAlpha==70,'66 is nearest 70, got '..tostring(g.rangeAlpha))
    g=group({rangeFade16=true,rangeFadeAlpha16='x'})
    assert(g.rangeFade=='Party and raid' and g.rangeAlpha==nil,'an odd value: 17.0 keeps its own')
end)
test('16.x range fade off or missing: nothing proposed',function()
    assert(group({rangeFade16=false}).rangeFade==nil)
    assert(group({}).rangeFade==nil)
end)
assert(n==2)
