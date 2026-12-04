-- Tests for the actual 14.0 preview's Starcut and automatic theme code. No live-client claims.
local ns={MEDIA='',db={starcutFacetLight=true,starcutGems=true},style='FANTASY',theme={accent={.2,.3,.4}}}
local frames, pending, hooks, clocks = {}, {}, {}, {}  -- luacheck: ignore clocks (filled by the fixture's clock stubs)
local moving, speed, combat, near, fpsFactor = true,1,false,false,1
local secret={}; function ns:IsSecret(v) return v==secret end
function ns.Yes(v) return not ns:IsSecret(v) and v and true or false end
function ns.Is(v,w) return not ns:IsSecret(v) and v==w end
function ns:Guard(_,f) return f end
function ns:Every(t,k,f) clocks[k]=f end
function ns:OnTheme(f) hooks[#hooks+1]=f end
function ns:After(t,f) pending[#pending+1]=f end
function ns:Motion() return moving end
function ns.StarcutMotion() return moving end
function ns.StarcutFrames() return true end
function ns.StarcutAnimated() return moving end
function ns.StarcutQuality() return 3 end
function ns.StarcutTime(t) return t/speed end
function ns.StarcutLive() return {shine={.7,.8,.9},ring={.2,.3,.4}} end
function ns.StarcutMask() return {} end
function ns.StarcutMasked() end
function ns.GemArt() return nil,nil end
function ns.GemOnto() end
function ns.VisualUpdateFactor() return fpsFactor end
function ns:Coins(n) return tostring(n) end
function ns:Font() end
function GetGameTime() return 12,0 end
function GetCursorPosition() if near==secret then return secret,secret end; return near and 30 or 500,0 end
function GetTime() return 100 end
function InCombatLockdown() return combat end
local M={}
local function make(kind,parent)
    return setmetatable({kind=kind,parent=parent,shown=true,visible=true,scripts={},calls={},animations={}}, {__index=M})
end
function CreateFrame(kind,_,parent) local f=make(kind,parent); frames[#frames+1]=f; return f end
function M:RegisterEvent() end
function M:SetScript(k,f) self.scripts[k]=f end
function M:IsShown() return self.shown end
function M:IsVisible() return self.visible end
function M:GetCenter() return 0,0 end
function M:GetEffectiveScale() return 1 end
function M:CreateTexture() return make('Texture',self) end
function M:CreateFontString() return make('FontString',self) end
function M:CreateAnimationGroup() return make('Group',self) end
function M:CreateAnimation() local a=make('Animation',self); self.animations[#self.animations+1]=a; return a end
function M:GetAnimations() return table.unpack(self.animations) end
function M:SetDuration(v) self.duration=v end
function M:SetStartDelay(v) self.delay=v end
function M:Play() self.playing=true end
function M:Stop() self.playing=false end
function M:IsPlaying() return self.playing end
function M:SetAlpha(v) self.calls.alpha=(self.calls.alpha or 0)+1; self.alpha=v end
function M:SetSize() self.calls.size=(self.calls.size or 0)+1 end
function M:SetPoint() self.calls.point=(self.calls.point or 0)+1 end
function M:SetVertexColor() self.calls.color=(self.calls.color or 0)+1 end
function M:Show() self.shown=true end
function M:Hide() self.shown=false end
function M:GetWidth() return 100 end
for _,name in ipairs({'SetBlendMode','SetTexture','ClearAllPoints','SetFromAlpha','SetToAlpha','SetOrder','SetSmoothing','SetTexCoord','SetOffset','SetOrigin','SetDegrees','SetLooping','SetText','SetTextColor'}) do M[name]=function() end end
local function loadModule(name) assert(loadfile('FantasyGlassUI/'..name..'.lua'))('FantasyGlassUI',ns) end
local function read(path) local f=assert(io.open(path));local s=f:read('*a');f:close();return s end
local compile=loadstring or load
local function source(code) assert(compile('local ns=...\n'..code))(ns) end
local n=0;local function test(name,fn) fn(); n=n+1; print('PASS '..name) end
local oldSecret,oldYes,oldIs=ns.IsSecret,ns.Yes,ns.Is
loadModule('ClientValues')   -- (14.5: the safe readers StarcutLight asks)
ns.IsSecret,ns.Yes,ns.Is=oldSecret,oldYes,oldIs   -- (the fixture's own readers stay)
loadModule('StarcutLight')
local f=make('Unit'); f.textLayer=make('Layer',f);f.portrait=make('Portrait',f);f.portrait.scSize=40;f.scParts={ring={},top={},bottom={},outer={},line=make('Line'),endStar={}}
ns.ufStarcutMain={player=f}
local function driver() for _,v in ipairs(frames) do if v.scripts.OnUpdate then return v end end end
test('Starcut driver survives 100 enable disable cycles',function()
 ns.StarcutFacetTick();local d=assert(driver());local count=#frames
 for i=1,100 do ns.db.starcutFacetLight=false;ns.StarcutFacetTick();assert(not d.scripts.OnUpdate);ns.db.starcutFacetLight=true;ns.StarcutFacetTick();assert(driver()==d and #frames==count) end
end)
test('unchanged facet does not allocate geometry or write color and alpha',function()
 assert(ns.StarcutFacetPlace(f,12,nil,nil,1));local t=f.scFacet.tex;local a,b,c,d=t.calls.size,t.calls.point,t.calls.color,t.calls.alpha
 for i=1,100 do assert(ns.StarcutFacetPlace(f,12,nil,nil,1)) end
 assert(t.calls.size==a and t.calls.point==b and t.calls.color==c and t.calls.alpha==d)
end)
test('hidden parent and disabled feature suspend cursor driver',function()
 f.visible=false;ns.StarcutFacetTick();assert(not driver() and f.scFacet.tex.alpha==0)
 f.visible=true;ns.StarcutFacetTick();assert(driver())
end)
test('cursor outside range settles and reenters on bounded idle poll',function()
 near=false;local d=assert(driver());d.scripts.OnUpdate(d,1);local t=f.scFacet.tex;local a=t.calls.point
 near=true;d.scripts.OnUpdate(d,.05);assert(t.calls.point==a);d.scripts.OnUpdate(d,.16);assert(t.calls.point>a)
end)
test('restricted cursor coordinates are ignored',function()
 near=secret;local d=assert(driver());d.scripts.OnUpdate(d,1);assert(f.scFacet.alpha>0);near=false
end)
test('replayed shine reuses group and recalculates speed and start delay',function()
 assert(ns.StarcutMoment(f,'rare',nil,100)=='shine');local m=f.scMoments.shine;local g=m[2].group;local a=g.animations[1];assert(math.abs(a.duration-.12)<.0001 and math.abs(a.delay-.1)<.0001)
 speed=2;assert(ns.StarcutMoment(f,'rare',nil,140)=='shine');assert(m[2].group==g and math.abs(a.duration-.06)<.0001 and math.abs(a.delay-.05)<.0001)
end)
test('target trail updates delayed fade after speed change',function()
 speed=1;assert(ns.StarcutTrail(f)=='ember');local g=f.scMoments.trail.group;local a=g.animations[3];assert(math.abs(a.delay-.45)<.0001);speed=2;assert(ns.StarcutTrail(f)=='ember');assert(f.scMoments.trail.group==g and math.abs(a.delay-.225)<.0001)
end)
test('reduced motion cancels playing groups and cursor following',function()
 moving=false;ns.StarcutFacetTick();assert(not driver());assert(not f.scMoments.trail.group:IsPlaying());assert(not f.scMoments.shine[1].group:IsPlaying());assert(not ns.StarcutTrail(f));moving=true;ns.StarcutFacetTick()
end)
-- Exercise the actual theme functions with mock client state.
ns.themes={HOME={accent='BLUE'},CITY={accent='GREEN'},RULE={accent='RED'},HOLIDAY={accent='GOLD',season=true},OTHER={accent='WHITE',style='GLASS'}}
ns.root={charThemes={Fixture={'HOME','CUSTOM'}}};function ns:CharKey() return 'Fixture' end
function ns:ThemeName(k) return k end;function ns:Tr(k) return k end
local holiday=false; function ns.SeasonOn() return holiday and 'holiday' or nil end;function ns.SeasonTheme(k) return k and 'HOLIDAY' end
function date(fmt) return ({['%m']='12',['%d']='2',['%Y']='2026'})[fmt] end
function IsInInstance() return false,'none' end;function IsResting() return false end
local hour=12;function GetGameTime() return hour,0 end
local changes, fail=0,false;function ns:Retheme() changes=changes+1;if fail then error('fixture repaint failed') end;return true end
loadModule('ThemeLooks');loadModule('ThemeRules');loadModule('ThemeReason')
local core=read('FantasyGlassUI/Core.lua');source(assert(core:match('(ns%.RETIRED_THEMES = {%s*[%s%S]-function ns%.RetiredTheme%([^\n]+end)')));source(assert(core:match('(function ns:UseTheme%([%s%S]-\nend)\n%-%- The theme "Back"')));source(assert(core:match('(function ns:CheckSeason%([%s%S]-\nend)\nfunction ns:ApplySeasonalThemes')))
function ns.NoteRecentTheme() end
local journey=read('FantasyGlassUI/Journey.lua');source('local Secret=function(v) return ns:IsSecret(v) end\n'..assert(journey:match('(function ns.PlaceNow%([%s%S]-function ns:NoteHomeTheme%([%s%S]-\n?)\n%s*do\n    local ev = CreateFrame')))
local function reset()
 ns.db={theme='HOME',accent='CUSTOM',themeRules=true,themeRuleList={{when='day',theme='RULE'}},themeNightFrom=20,themeNightTo=6};ns.themeRuleSeen=nil;ns.themeRuleHeld=nil;ns.themeRuleYield=nil;ns.charThemeShared=nil;holiday=false;combat=false;hour=12;changes=0;pending={}
end
test('permanent character theme resolves rule and saved accent',function()
 reset();ns.db.theme='RULE';ns.db.accent='RED';ns.db.themeRuleWorn='RULE';ns.db.themeBeforeRule={'HOME','CUSTOM'};local k,a=ns.OwnThemePair();assert(k=='HOME' and a=='CUSTOM')
end)
test('holiday preserves previous pair including custom accent',function()
 reset();ns.db.seasonalThemes=true;ns.db.theme='RULE';ns.db.accent='RED';ns.db.themeRuleWorn='RULE';ns.db.themeBeforeRule={'HOME','CUSTOM'};holiday=true;ns:CheckSeason(12,2);assert(ns.db.theme=='HOLIDAY' and ns.db.themeBeforeSeason=='HOME' and ns.db.accentBeforeSeason=='CUSTOM');holiday=false;ns:CheckSeason(12,3);assert(ns.db.theme=='HOME' and ns.db.accent=='CUSTOM')
end)
test('character logout persists own permanent pair and restores shared profile',function()
 reset();ns.db.theme='CITY';ns.db.accent='GREEN';ns.CharThemeLogin();assert(ns.db.theme=='HOME' and ns.db.accent=='CUSTOM');ns.db.theme='RULE';ns.db.accent='RED';ns.db.themeRuleWorn='RULE';ns.db.themeBeforeRule={'HOME','CUSTOM'};assert(ns.CharThemeLogout());assert(ns.root.charThemes.Fixture[1]=='HOME' and ns.root.charThemes.Fixture[2]=='CUSTOM');assert(ns.db.theme=='CITY' and ns.db.accent=='GREEN' and not ns.db.themeRuleWorn)
end)
test('automatic event bursts queue only one evaluation and prioritize rule',function()
 reset();ns.db.themeByPlace=true;ns.db.themeHome='HOME';ns.db.themeHomeAccent='CUSTOM';ns.db.placeThemes={world='CITY'};for i=1,50 do ns:QueueAutomaticThemes() end;assert(#pending==1);pending[1]();assert(ns.db.theme=='RULE' and changes==1)
end)
test('rule transition restores custom home accent and yields to place',function()
 reset();ns.db.themeByPlace=true;ns.db.themeHome='HOME';ns.db.themeHomeAccent='CUSTOM';assert(ns:ApplyThemeRules());hour=23;assert(ns:ApplyThemeRules());assert(ns.db.theme=='HOME' and ns.db.accent=='CUSTOM')
end)
test('place switching respects active holiday and cannot override it',function()
 reset();ns.db.themeByPlace=true;ns.db.seasonalThemes=true;ns.db.theme='HOLIDAY';ns.db.themeHome='HOME';holiday=true;assert(not ns:ApplyPlaceTheme());assert(ns.db.theme=='HOLIDAY' and changes==0)
end)
test('automatic switching defers during combat',function()
 reset();combat=true;assert(not ns:ApplyThemeRules() and ns.themeRulePending and changes==0);combat=false;assert(ns:ApplyThemeRules() and changes==1)
end)
test('failed automatic rule restores previous theme and metadata',function()
 reset();fail=true;assert(not ns:ApplyThemeRules());assert(ns.db.theme=='HOME' and ns.db.accent=='CUSTOM' and not ns.db.themeRuleWorn and not ns.placeSwitching);fail=false
end)
test('manual same-key theme choice clears temporary rule and yields',function()
 reset();assert(ns:ApplyThemeRules());assert(ns:UseTheme('RULE','CUSTOM'));assert(not ns.db.themeRuleWorn and ns.themeRuleYield);assert(not ns:ApplyThemeRules() and ns.db.accent=='CUSTOM')
end)
-- The preview code lives inside a very large options builder. Execute its actual comparison color statements
-- with fake textures, not the entire settings page. The fallback API audit also checks lexical scope.
test('comparison preview uses the shared paint helper and secondary accent',function()
 local code=read('FantasyGlassUI_Options/LookPage.lua');local helper=assert(code:match('(local function V%(x, col, a%).-end)\n    PaintSample ='));local branch=assert(code:match('local o = other\n(.-)\n            C.who:SetText'))
 ns.themes.RULE.accent='RED';ns.Accent2Color=function() return {.8,.7,.6} end
 local C=setmetatable({}, {__index=function(t,k) local v={SetVertexColor=function(self,r,g,b,a) self.color={r,g,b,a} end};t[k]=v;return v end});local o={border={1,0,0},bg={0,0,0},accent={.1,.2,.3},plate={.4,.5,.6}};local fn=assert(compile('local ns,C,c,o,picker=...\n'..helper..'\n'..branch));fn(ns,C,o,o,{compare='RULE'});assert(C.edge.color[1]==1 and C.mp.color[1]==.8)
end)
print(n..' preview polish tests passed')
