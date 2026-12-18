-- (15.7) The middle of a Starcut diamond portrait never washes out: every class emblem, with the facet light on
-- or off, in every design, stays inside the light budget (StarcutLight.lua). 15.6.0 shipped a Priest's white
-- emblem glow at 95% that filled the diamond; this would have caught it.
local count=0
local function test(name,fn) fn();count=count+1;print('PASS light budget: '..name) end
local ns=setmetatable({MEDIA='',IsSecret=function()return false end},{__index=function(t,k)
  return function() end end})
GetTime=function()return 0 end
local stub=setmetatable({},{__index=function() return function() return stub end end})
CreateFrame=function() return stub end
assert(loadfile('FantasyGlassUI/StarcutLight.lua'))('FantasyGlassUI',ns)
local CLASSES={ -- the game's class colors (RAID_CLASS_COLORS)
 WARRIOR={0.78,0.61,0.43},PALADIN={0.96,0.55,0.73},HUNTER={0.67,0.83,0.45},ROGUE={1.00,0.96,0.41},
 PRIEST={1.00,1.00,1.00},DEATHKNIGHT={0.77,0.12,0.23},SHAMAN={0.00,0.44,0.87},MAGE={0.25,0.78,0.92},
 WARLOCK={0.53,0.53,0.93},MONK={0.00,1.00,0.60},DRUID={1.00,0.49,0.04},DEMONHUNTER={0.64,0.19,0.79},EVOKER={0.20,0.58,0.50}}
local DESIGNS={false,'MINIMAL','ROYAL','CELESTIAL','OBSIDIAN','FROST','COMPETITIVE'}
test('every class, facet light on and off, every design',function()
 for class,c in pairs(CLASSES) do
  for _,facet in ipairs({false,true}) do
   for _,d in ipairs(DESIGNS) do
    local v=ns.StarcutCentreLight(c,facet,d or nil)
    assert(v<=ns.STARCUT_CENTRE_LIGHT,('%s facet=%s design=%s: %.2f over %.2f'):format(class,tostring(facet),tostring(d),v,ns.STARCUT_CENTRE_LIGHT))
   end
  end
 end
end)
test('the 15.6.0 glow (no dimming in the shape) breaks the budget for a Priest',function()
 local keep=ns.EmblemShapeGlow
 ns.EmblemShapeGlow=function() return 1 end
 local v=ns.StarcutCentreLight(CLASSES.PRIEST,true)
 ns.EmblemShapeGlow=keep
 assert(v>ns.STARCUT_CENTRE_LIGHT,('the old glow should fail, got %.2f'):format(v))
end)
test('a pale class colour is dimmed more than a dark one',function()
 assert(ns.EmblemShapeGlow(1,1,1)<ns.EmblemShapeGlow(0.77,0.12,0.23))
 assert(ns.EmblemShapeGlow(0.77,0.12,0.23)==ns.EMBLEM_SHAPE_GLOW)
end)
test('no emblem and no facet light: no light in the middle',function()
 assert(ns.StarcutCentreLight(nil,false)==0)
end)
print(('light budget: %d passed'):format(count))
