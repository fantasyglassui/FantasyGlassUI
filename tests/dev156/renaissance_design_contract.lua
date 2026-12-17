local function read(p)local f=assert(io.open(p));local s=f:read('*a');f:close();return s end
local combat=false;function InCombatLockdown()return combat end
local secret={};function issecretvalue(v)return v==secret end
function CreateFrame()return {RegisterEvent=function()end,SetScript=function()end}end
local ns={db={},defaults={starcutDesign='LEGACY',starcutStrength=100,starcutGem=100,starcutRim=1,starcutCut=12,starcutDiamond=100,starcutZoom=100,starcutQuality='HIGH'},OnFrameStyle=function()end,OnTheme=function()end,Guard=function(_,_,f)return f end,StarcutFight=function()return false end,StarcutGlowShare=function()end,ApplyFrameStyle=function()end,StarcutStrength=function()return 1 end,StarcutQuality=function()return 3 end}
assert(loadfile('FantasyGlassUI/ClientValues.lua'))('FantasyGlassUI',ns)
assert(loadfile('FantasyGlassUI/StarcutSettings.lua'))('FantasyGlassUI',ns)
local count=0;local function test(n,f)f();count=count+1;print('PASS renaissance: '..n)end
local repaint=0;ns.Repaint=function()repaint=repaint+1 end
local function eq(a,b)assert(a==b,tostring(a)..' ~= '..tostring(b))end
local function selectd(d)assert(ns:SelectStarcutDesign(d));eq(ns.StarcutDesignNow(),d)end
local old=ns.db
local function reset()ns.db={};for k,v in pairs(ns.defaults)do ns.db[k]=v end end
reset()
test('unmodified and absent selections use legacy',function()eq(ns.StarcutDesignNow(),'LEGACY');ns.db.starcutDesign=nil;eq(ns.StarcutDesignNow(),'LEGACY');ns.db.starcutDesign='unknown';eq(ns.StarcutDesignNow(),'LEGACY');ns.db.starcutDesign=secret;eq(ns.StarcutDesignNow(),'LEGACY');ns.db.starcutDesign=nil end)
test('all seven options and legacy round trip',function()ns.db.starcutStrength=137;ns.db.starcutGem=120;ns.db.starcutQuality='AUTO';ns.db.starcutZoom=130;ns.db.starcutMotion=false;for _,d in ipairs(ns.STARCUT_DESIGN_ORDER)do selectd(d)end;selectd('LEGACY');eq(ns.db.starcutStrength,137);eq(ns.db.starcutGem,120);eq(ns.db.starcutQuality,'AUTO');eq(ns.db.starcutZoom,130);eq(ns.db.starcutMotion,false)end)
test('each design keeps independent slider adjustments',function()selectd('ROYAL');ns.db.starcutStrength=145;selectd('FROST');ns.db.starcutStrength=55;selectd('ROYAL');eq(ns.db.starcutStrength,145);selectd('FROST');eq(ns.db.starcutStrength,55);assert(ns:ResetStarcutDesign());eq(ns.db.starcutStrength,85);selectd('ROYAL');eq(ns.db.starcutStrength,145)end)
test('competitive quality and dimensions',function()selectd('COMPETITIVE');eq(ns.db.starcutQuality,'LOW');eq(ns.db.starcutDiamond,70);eq(ns.db.starcutGem,60)end)
test('combat invalid and malformed choices do not mutate active design',function()local slots=ns.db.starcutDesignSlots;local strength=ns.db.starcutStrength;combat=true;assert(not ns:SelectStarcutDesign('ROYAL'));assert(not ns:ResetStarcutDesign());combat=false;assert(not ns:SelectStarcutDesign('unknown'));assert(not ns:SelectStarcutDesign(secret));eq(ns.db.starcutDesignSlots,slots);eq(ns.db.starcutStrength,strength);slots.ROYAL.starcutStrength=secret;assert(not ns:SelectStarcutDesign('ROYAL'));eq(ns.StarcutDesignNow(),'COMPETITIVE');slots.ROYAL.starcutStrength=145 end)
test('profiles retain independent choices and saved slots',function()local a=ns.db;reset();local b=ns.db;selectd('MINIMAL');eq(b.starcutStrength,65);ns.db=a;eq(ns.StarcutDesignNow(),'COMPETITIVE');selectd('ROYAL');eq(a.starcutStrength,145);ns.db=b;eq(ns.StarcutDesignNow(),'MINIMAL');eq(b.starcutStrength,65)end)
-- Load the actual palette and its cache as used by the renderer.
local skin=read('FantasyGlassUI/Skin.lua');local a=assert(skin:find('local SC_FAMILY =',1,true));local b=assert(skin:find('-- One theme\'s rim as it comes',a,true));assert(load('local ns=...\n'..skin:sub(a,b-1)))(ns)
ns.theme={accent={.3,.5,.8},border={.5,.6,.7},bg={.08,.09,.1},light={.8,.8,.9}};ns.style='FANTASY';ns.IsHighContrast=function()return false end
local function color(p)return string.format('%.5f/%.5f/%.5f/%s',p.rim[1],p.rim[2],p.rim[3],p.file)end
test('legacy palette matches original and new styles have distinct palettes',function()selectd('LEGACY');local original=ns.StarcutPalette(ns.style,ns.theme.bg,ns.theme.border,ns.theme.light,ns.theme.accent,nil,false);local first=color(ns.StarcutLive());eq(first,color(original));local seen={[first]=true};for _,d in ipairs(ns.STARCUT_DESIGN_ORDER)do if d~='LEGACY'then selectd(d);local c=color(ns.StarcutLive());assert(not seen[c],d..' duplicate palette');seen[c]=true end end;selectd('LEGACY');eq(color(ns.StarcutLive()),first)end)
test('high contrast and color vision override decorative palette',function()selectd('ROYAL');ns.IsHighContrast=function()return true end;local p=ns.StarcutLive();eq(p.rim[1],ns.theme.border[1]);eq(p.rim[4],1);ns.IsHighContrast=function()return false end;ns.ColorVision=function()return 'none'end;p=ns.StarcutLive();eq(p.rim[1],p.rim[2]);eq(p.rim[2],p.rim[3]);ns.ColorVision=nil end)
test('design controls are reachable in existing Starcut section',function()local s=read('FantasyGlassUI_Options/Categories.lua');assert(s:find('first = { "starcutDesign", "starcutDesignReset"',1,true));assert(s:find('choices=ns.STARCUT_DESIGN_ORDER',1,true));assert(s:find('set=function(v) ns:SelectStarcutDesign(v) end',1,true))end)
print(count..' renaissance design tests passed')
