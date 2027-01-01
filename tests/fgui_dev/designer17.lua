-- (17.0 in Fantasy Glass UI: boss and arena frames) The Unit Frame Designer (FantasyGlassUI_Remastered_Options/Frames.lua):
-- every tab has ten controls that are real 17.0 settings, its own preview and scenes, and the tabs fit the window.
-- The Opponents tab holds the boss and arena switches and their cast line.
local n=0
local function test(name,fn) fn(); n=n+1; print('PASS designer17: '..name) end
local function read(p) local f=assert(io.open(p,'rb')) local s=f:read('*a') f:close() return s end

-- 17.0's settings, loaded as the game would (a tiny stand-in for what Settings.lua reads at load).
local F={text={}}
_G.FantasyGlassUI17=F
function F.T(k) return k end
function F.finite(v) return type(v)=='number' and v==v and v>-math.huge and v<math.huge end
function F.clean(s,max) return type(s)=='string' and #s>0 and #s<=(max or 64) end
function F.copy(t) if type(t)~='table' then return t end local c={} for k,v in pairs(t) do c[k]=F.copy(v) end return c end
for _,file in ipairs({'Client/Capabilities.lua','Configuration/Settings.lua'}) do
    assert(loadfile('FantasyGlassUI_Remastered/'..file))('FantasyGlassUI_Remastered',F)
end
local fields=F.settings.fields

-- The designer's own tables, read from its source (the file needs the whole studio to run).
local src=read('FantasyGlassUI_Remastered_Options/Frames.lua')
local function tableAt(name)
    local start=assert(src:find('local '..name..'={'),name)
    local depth,i=0,src:find('{',start)
    local j=i
    repeat
        local c=src:sub(j,j)
        if c=='{' then depth=depth+1 elseif c=='}' then depth=depth-1 end
        j=j+1
    until depth==0
    return assert((loadstring or load)('return '..src:sub(i,j-1)))()
end
local tabs,controls,scenes=tableAt('tabs'),tableAt('controls'),tableAt('scenes')

test('every tab: ten controls, each a real 17.0 setting, and at least one scene',function()
    for _,tab in ipairs(tabs) do
        local list=assert(controls[tab],'controls for '..tab)
        assert(#list==10,tab..' has '..#list..' controls; the designer shows ten')
        for _,key in ipairs(list) do assert(fields[key],tab..': '..key..' is not a setting') end
        assert(scenes[tab] and #scenes[tab]>=1,'scenes for '..tab)
        assert(src:find(tab..'=%a+',1) and src:match('local samples={[^\n]*'..tab..'=%a+'),'a preview for '..tab)
    end
end)
test('the boss and arena switches and their cast line are on the designer',function()
    local list=controls.Opponents
    assert(list,'an Opponents tab')
    local have={}
    for _,k in ipairs(list) do have[k]=true end
    assert(have.bossFrames and have.arenaFrames and have.opponentCasts)
    assert(fields.opponentCasts.default==true and fields.opponentCasts.optional)
end)
test('the tabs fit the window (1136 wide) without touching',function()
    local x,step,w=src:match('U%.button%(p,(%d+)%+%(i%-1%)%*(%d+),16,(%d+),44,T%(name%)')
    x,step,w=tonumber(x),tonumber(step),tonumber(w)
    assert(x and step>w,'tabs spaced apart')
    assert(x+(#tabs-1)*step+w<=1136-24,'the last tab ends inside the window')
end)
assert(n==3)
