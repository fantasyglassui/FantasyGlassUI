local function read(p)local f=assert(io.open(p,'rb'));local s=f:read('*a');f:close();return s end
local function eq(a,b)assert(a==b,tostring(a)..' ~= '..tostring(b))end
local count=0;local function test(n,f)f();count=count+1;print('PASS DEV06: '..n)end
local combat,contrast,vision,strong=false,false,nil,false
local secret={};function issecretvalue(v)return rawequal(v,secret)end
function InCombatLockdown()return combat end
local frames={};function CreateFrame()local f={scripts={},RegisterEvent=function()end,SetScript=function(self,k,v)self.scripts[k]=v end};frames[#frames+1]=f;return f end
local ns={db={},defaults={},MEDIA='Media\\',style='FANTASY',OnFrameStyle=function()end,OnTheme=function()end,
 Guard=function(_,_,f)return f end,StarcutFight=function()return false end,StarcutGlowShare=function()end,
 ApplyFrameStyle=function()end,StarcutStrength=function()return 1 end,StarcutQuality=function()return 3 end,
 Print=function()end,TrN=function(_,n,a,b)return n==1 and a or b end,IsHighContrast=function()return contrast end,
 ColorVision=function()return vision end,StarcutStrong=function()return strong end,Every=function()end,
 StarcutMotion=function()return true end,GemArt=function()return 'gems','diamond'end,StarcutFrames=function()return true end}
-- Read scalar Starcut defaults from the actual core, without initializing a live client.
for key,value in read('FantasyGlassUI/Core.lua'):gmatch('(starcut%w+)%s*=%s*([^,\n]+),') do
 local v=value:match('^%s*(.-)%s*$');if v=='true' or v=='false' then ns.defaults[key]=v=='true'
 elseif v:match('^"[%w_]+"$')then ns.defaults[key]=v:sub(2,-2) elseif tonumber(v)then ns.defaults[key]=tonumber(v)end
end
assert(loadfile('FantasyGlassUI/ClientValues.lua'))('FantasyGlassUI',ns)
assert(loadfile('FantasyGlassUI/StarcutSettings.lua'))('FantasyGlassUI',ns)
local paints=0;ns.Repaint=function()paints=paints+1 end
local function reset()ns.db={};for k,v in pairs(ns.defaults)do ns.db[k]=v end end
reset()
local code
local function selectd(d,o)assert(ns:SelectStarcutDesign(d,o))end
test('full collection export round-trips all designs and shared controls',function()
 ns.db.starcutStrength=137;ns.db.starcutGem=120;ns.db.starcutZoom=130
 selectd('ROYAL');ns.db.starcutStrength=145;assert(ns:SetStarcutDesignMotion('ROYAL',false,75))
 selectd('FROST');ns.db.starcutStrength=85;assert(ns:SetStarcutDesignMotion('FROST',true,50))
 selectd('CELESTIAL',{portraits='ROYAL',bars='FROST',buttons='LEGACY',windows='OBSIDIAN',minimap='MINIMAL',auras='CELESTIAL',groups='COMPETITIVE'})
 ns.db.starcutMotionSpeed=150;ns.db.starcutFacetLight=true;ns.db.starcutOutline='DOUBLE';ns.db.starcutAuras=false
 code=assert(ns:StarcutExport());eq(code:sub(1,6),'FGSC2:');assert(#code<8192)
 reset();ns.db.unrelated='preserve';assert(ns:StarcutImport(code));eq(ns.db.unrelated,'preserve');eq(ns.StarcutDesignNow(),'CELESTIAL')
 for part,design in pairs({portraits='ROYAL',bars='FROST',buttons='LEGACY',windows='OBSIDIAN',minimap='MINIMAL',auras='CELESTIAL',groups='COMPETITIVE'})do eq(ns.StarcutComponentOverride(part),design)end
 eq(ns.db.starcutMotionSpeed,150);eq(ns.db.starcutFacetLight,true);eq(ns.db.starcutOutline,'DOUBLE');eq(ns.db.starcutAuras,false)
 eq(ns:StarcutExport(),code);selectd('ROYAL');eq(ns.db.starcutStrength,145);local on,speed=ns.StarcutDesignMotionPrefs('ROYAL');eq(on,false);eq(speed,75)
 selectd('FROST');on,speed=ns.StarcutDesignMotionPrefs('FROST');eq(on,true);eq(speed,50)
 selectd('LEGACY',{});eq(ns.db.starcutStrength,137);eq(ns.db.starcutGem,120);eq(ns.db.starcutZoom,130);eq(next(ns.db.starcutComponentDesigns),nil)
end)
test('malformed or incomplete full codes cannot change the profile',function()
 local before=assert(ns:StarcutExport());local slots=ns.db.starcutDesignSlots
 local variants={code..';design=ROYAL',code..';foo=1',code:gsub('design=CELESTIAL','design=UNKNOWN',1),code:gsub('component_bars=FROST','component_bars=WRONG',1),code:gsub('ROYAL_speed=75','ROYAL_speed=120',1),code:gsub('starcutStrength=105','starcutStrength=151',1),code:gsub(';component_auras=CELESTIAL','',1),code..';',code:gsub('FGSC2:','FGSC2:;',1),'FGSC2:'..string.rep('x',8192),secret}
 for _,v in ipairs(variants)do assert(not ns:StarcutImport(v));eq(ns.db.starcutDesignSlots,slots);eq(ns:StarcutExport(),before)end
 combat=true;assert(not ns:StarcutImport(code));combat=false;eq(ns:StarcutExport(),before)
end)
test('legacy FGSC1 imports remain partial and never alter Renaissance slots',function()
 selectd('ROYAL',{bars='FROST'});local slots=ns.db.starcutDesignSlots;local prefs=ns.db.starcutDesignMotion
 assert(ns:StarcutImport('FGSC1:starcutStrength=99;starcutBars=0'));eq(ns.db.starcutStrength,100);eq(ns.db.starcutBars,false);eq(ns.StarcutDesignNow(),'ROYAL');eq(ns.StarcutComponentOverride('bars'),'FROST');eq(ns.db.starcutDesignSlots,slots);eq(ns.db.starcutDesignMotion,prefs)
end)
test('export rejects damaged motion, override and geometry data',function()
 local overrides=ns.db.starcutComponentDesigns;ns.db.starcutComponentDesigns={bad='ROYAL'};assert(not ns:StarcutExport());ns.db.starcutComponentDesigns=overrides
 local motion=ns.db.starcutDesignMotion.FROST;ns.db.starcutDesignMotion.FROST={enabled=true,speed=15};assert(not ns:StarcutExport());ns.db.starcutDesignMotion.FROST=motion
 local saved=ns.db.starcutDesignSlots.LEGACY.starcutStrength;ns.db.starcutDesignSlots.LEGACY.starcutStrength=999;assert(not ns:StarcutExport());ns.db.starcutDesignSlots.LEGACY.starcutStrength=saved
end)
test('component-only changes repaint and repeat identical settings do not',function()
 selectd('ROYAL',{bars='FROST'});local n=paints;selectd('ROYAL',{bars='CELESTIAL'});eq(paints,n+1);selectd('ROYAL',{bars='CELESTIAL'});eq(paints,n+1)
end)
assert(loadfile('FantasyGlassUI/StarcutLight.lua'))('FantasyGlassUI',ns)
test('lighting follows base design with Legacy and accessibility fallbacks',function()
 local expected={LEGACY={1,'ember'},MINIMAL={.65,'frost'},ROYAL={.9,'ember'},CELESTIAL={1,'star'},OBSIDIAN={.75,'ember'},FROST={.8,'frost'},COMPETITIVE={.5,'frost'}}
 for _,d in ipairs(ns.STARCUT_DESIGN_ORDER)do selectd(d);eq(ns.StarcutLightScale(),expected[d][1]);eq(ns.StarcutTrailKind(),expected[d][2])end
 contrast=true;eq(ns.StarcutLightScale(),1);eq(ns.StarcutTrailKind(),'ember');contrast=false
 strong=true;eq(ns.StarcutLightScale(),1);strong=false;vision='none';eq(ns.StarcutLightScale(),1);vision=nil
 ns.GemArt=function()return 'gems','pumpkin'end;eq(ns.StarcutTrailKind(),'gem');ns.GemArt=function()return 'gems','diamond'end
end)
print(count..' Renaissance DEV06 contracts passed')
