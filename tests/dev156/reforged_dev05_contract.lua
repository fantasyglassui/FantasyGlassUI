-- Real source execution, mocked client APIs. Run from development archive root.
local count=0
local function test(name,fn) fn();count=count+1;print('PASS DEV05: '..name) end
local function file(path) local f=assert(io.open(path,'rb'));local s=f:read('*a');f:close();return s end
local function slice(path,start,finish)
 local s=file(path);local a=assert(s:find(start,1,true));local b=assert(s:find(finish,a+#start,true));return s:sub(a,b-1)
end
local function eq(a,b)assert(a==b,tostring(a)..' ~= '..tostring(b))end
local function loadmod(path,ns) return assert(loadfile(path))('FantasyGlassUI',ns) end
local function stubFixture(present)
 local stat={frames=0,timers=0,onupdates=0,events=0,hooks=0,actions=0}
 local ns={db={questGuide=true},root={},MEDIA='Media\\',theme={},style='FANTASY',FLAT='white',BAR='status',
 Tr=function(_,s)return s end, IsSecret=function()return false end, Yes=function(v)return v==true end,
 ReforgedRecorderWanted=function()return present end, Guard=function(_,_,fn)return fn end,
 Print=function()end,GameGlobal=function()end,NewModule=function()end,OnTheme=function()end,OnFrameStyle=function()end,
 Every=function()stat.timers=stat.timers+1 end, After=function()end,
 GuideRegisterAdvance=function()stat.actions=stat.actions+1 end, GuideRegisterLine=function()stat.actions=stat.actions+1 end,
 GuideRegisterAction=function()stat.actions=stat.actions+1 end,GuideRegisterCommand=function()stat.actions=stat.actions+1 end}
 function CreateFrame()
  stat.frames=stat.frames+1
  return {RegisterEvent=function()stat.events=stat.events+1 end,RegisterUnitEvent=function()stat.events=stat.events+1 end,
    SetScript=function(_,k,v)if k=='OnUpdate'then stat.onupdates=stat.onupdates+1 end end}
 end
 function GetTime()return 1 end; function InCombatLockdown()return false end
 function hooksecurefunc()stat.hooks=stat.hooks+1 end; function TakeTaxiNode()end
 return ns,stat
end
local root='FantasyGlassUI/'
-- Run the actual five source files with no event delivery. Pure guide helpers stay available.
local function routes(present)
 local ns,s=stubFixture(present)
 for _,name in ipairs({'Guide','GuideEditor','GuideAuthoring','Route2Main','GroupRouteShare15'})do loadmod(root..name..'.lua',ns)end
 return ns,s
end
test('route observers absent in core-only mode, native zone-level observer retained',function()
 local ns,s=routes(false);assert(not ns:GuideOn());eq(s.frames,1);eq(s.timers,0);eq(s.onupdates,0);eq(s.hooks,0);assert(ns.PlannerRoute2RangeText and ns.GuideState and ns.RouteShareParse)
 local opt,t=routes(true);assert(opt:GuideOn());assert(t.frames>s.frames and t.timers>s.timers and t.onupdates>s.onupdates);assert(opt.routeMapUpdate and opt.guideTickTest);print('MEASURE routes core/all frames '..s.frames..'/'..t.frames..' timers '..s.timers..'/'..t.timers..' OnUpdate '..s.onupdates..'/'..t.onupdates..' event registrations '..s.events..'/'..t.events)
end)
test('economy listeners gated without dropping shared pricing/job API',function()
 local a,x=stubFixture(false);loadmod(root..'GoldRecorders.lua',a)
 local b,y=stubFixture(true);loadmod(root..'GoldRecorders.lua',b)
 assert(a.GoldJob and a.GoldRecipesRead and a.ChatLinkPriceText);eq(y.frames-x.frames,6);print('MEASURE gold core/all frames '..x.frames..'/'..y.frames..' event registrations '..x.events..'/'..y.events)
end)
test('cast palette bounds finite white, saturated colors and invalid values',function()
 local ns=stubFixture(false);loadmod(root..'CastBar.lua',ns)
 local r,g,b=ns.CastReadableColor(1,1,1);eq(r,.76);eq(g,.76);eq(b,.76)
 r,g,b=ns.CastReadableColor(1,.5,0);eq(r,.76);eq(g,.38);eq(b,0)
 r,g,b=ns.CastReadableColor(.2,.4,.5);eq(r,.2);eq(g,.4);eq(b,.5)
 r,g,b=ns.CastReadableColor(0/0,1,1);eq(r,.25);eq(g,.55);eq(b,.75)
 r,g,b=ns.CastReadableColor(2,-1,1);eq(r,.76);eq(g,0);eq(b,.76)
 local role=slice(root..'Skin.lua','function ns:Role(role, alpha, obj)','function ns:Paint(obj, method, role, alpha)')
 ns.theme={accent={1,1,1},accent2={1,.5,0}};ns.LookOf=function()end
 assert(load(role,'roles','t',setmetatable({ns=ns,DIRECT={['@accent']='accent',['@accent2']='accent2'},SC_ROLE={}},{__index=_G})))()
 r,g,b=ns:Role('@castAccent');eq(r,.76);eq(g,.76);eq(b,.76)
 r,g,b=ns:Role('@castAccent2');eq(r,.76);eq(g,.38);eq(b,0)
 ns.theme.accent={.1,.2,.3};r,g,b=ns:Role('@castAccent');eq(r,.1);eq(g,.2);eq(b,.3)
end)
test('ordinary status bar retains sheen; cast-specific path allocates one fewer texture',function()
 local ns=stubFixture(false);local textures=0
 local function obj()return setmetatable({},{__index=function()return function()end end})end
 function CreateFrame()local o=obj();o.CreateTexture=function()textures=textures+1;return obj()end;return o end
 ns.Paint=function()end;ns.AddBorder=function()end
 local f=slice(root..'Skin.lua','function ns:NewStatusBar(parent, border','-- A one-line label.')
 assert(load(f,'statusbar','t',setmetatable({ns=ns},{__index=_G})))()
 local a=ns:NewStatusBar({},true);eq(textures,2);assert(type(a.sheen)=='table');textures=0
 local b=ns:NewStatusBar({},true,true);eq(textures,1);assert(rawget(b,'sheen')==nil)
 print('MEASURE status bar texture allocations standard/opt-out 2/1')
end)
test('focused setup role selection does not toggle unrelated saved feature choices',function()
 local ns=stubFixture(false);ns.db.role='TANK';ns.db.questGuide=true;ns.roles={TANK={},HEALER={}}
 ns.SetRole=function(self,v)self.db.role=v end;ns.SetPlayStyle=function()error('quick role must not activate feature bundles')end
 _G.FantasyGlassUI=ns;assert(loadfile('FantasyGlassUI_Options/SetupQuick15.lua'))()
 eq(ns:QuickSetupPick('role','HEALER'),1);eq(ns.db.role,'HEALER');eq(ns.db.questGuide,true)
 eq(ns.QUICK_SETUP[1].choices[3][1],'MINIMAL')
end)
test('actual cast module: start, channel, completion, interruption, next cast and timer reuse',function()
 local ns=stubFixture(false)
 local frames,animations,textures={}, {}, {}
 local noop=function()end
 local methods={}
 local function obj(kind)
  return setmetatable({kind=kind,shown=true,alpha=1,w=260,h=20,flags='',fontSize=12,children={},scripts={},events={}}, {__index=function(_,k)return methods[k] or nil end})
 end
 function methods:CreateTexture(_,layer,_,sub)
  local t=obj('texture');t.layer,t.sub=layer,sub;self.children[#self.children+1]=t;textures[#textures+1]=t;return t
 end
 function methods:CreateAnimationGroup()
  local g={animations={},stops=0,plays=0}
  function g:CreateAnimation(kind)
   local a={kind=kind};for _,k in ipairs({'FromAlpha','ToAlpha','Order','Duration','Smoothing','Offset','Degrees','Origin'})do a['Set'..k]=function(self,...)self[k]={...}end end
   self.animations[#self.animations+1]=a;return a
  end
  function g:Stop()self.stops=self.stops+1 end;function g:Play()self.plays=self.plays+1 end
  animations[#animations+1]=g;return g
 end
 for _,k in ipairs({'SetPoint','ClearAllPoints','SetAllPoints','SetTexCoord','SetFrameStrata','SetGradient','SetShadowColor','SetShadowOffset','SetJustifyH','SetWordWrap','SetMinMaxValues'})do methods[k]=noop end
 function methods:SetSize(w,h)self.w,self.h=w,h end;function methods:SetWidth(w)self.w=w end
 function methods:GetWidth()return self.w end;function methods:GetHeight()return self.h end
 function methods:Hide()self.shown=false end;function methods:Show()self.shown=true end;function methods:IsShown()return self.shown end
 function methods:SetAlpha(a)self.alpha=a end;function methods:SetTexture(t)self.file=t end
 function methods:SetBlendMode(m)self.blend=m end;function methods:SetVertexColor(...)self.color={...}end
 function methods:SetTextColor(...)self.textColor={...}end
 function methods:SetText(t)self.text=t end
 function methods:SetFormattedText(f,...)self.text=string.format(f,...);self.formatCalls=(self.formatCalls or 0)+1 end
 function methods:GetFont()return 'font',self.fontSize,self.flags end
 function methods:SetFont(_,size,flags)self.fontSize,self.flags=size,flags end
 function methods:SetStatusBarTexture(t)self.fill=obj('fill');self.fill.file=t end
 function methods:GetStatusBarTexture()return self.fill end
 function methods:SetStatusBarColor(...)self.statusColor={...}end
 function methods:SetValue(v)self.value=v end
 function methods:SetScript(k,v)self.scripts[k]=v end
 function methods:RegisterEvent(e)self.events[e]=true end
 function methods:RegisterUnitEvent(e)self.events[e]=true end
 function CreateFrame(kind)local f=obj(kind);frames[#frames+1]=f;return f end
 local init;ns.NewModule=function(_,k,f)eq(k,'playerCast');init=f end
 ns.AddBorder=noop;ns.Unpaint=function(_,o,k)if o.paint then o.paint[k]=nil end end
 ns.NewText=function()return obj('font')end;ns.RegisterMovable=noop;ns.RegisterPreview=function(_,f)ns.preview=f end
 ns.StarcutStyleBar=function(_,bar,glow)bar.sc={edge=obj('edge'),mask=obj('mask')};eq(glow,false)end
 ns.StarcutMasked=noop;ns.StarcutMotion=function()return true end;ns.StarcutBudget=function()return true end
 ns.SafeWidth=function(bar)return bar.w end;ns.StarcutLive=function()return {shine={1,1,1}}end
 ns.Signal=function()return 1,.3,.3 end;ns.LookOf=function()end;ns.T=function()return .1,.1,.1,.95 end
 ns.theme={accent={1,1,1},accent2={1,.5,0}}
 ns.Paint=function(_,o,k,role,a)o.paint=o.paint or {};o.paint[k]=role;o[k](o,ns:Role(role,a))end
 local role=slice(root..'Skin.lua','function ns:Role(role, alpha, obj)','function ns:Paint(obj, method, role, alpha)')
 assert(load(role,'roles','t',setmetatable({ns=ns,DIRECT={['@accent']='accent',['@accent2']='accent2'},SC_ROLE={},GAME_PANES={}},{__index=_G})))()
 local status=slice(root..'Skin.lua','function ns:NewStatusBar(parent, border','-- A one-line label.')
 assert(load(status,'statusbar','t',setmetatable({ns=ns},{__index=_G})))()
 UIParent=obj('root');PlayerCastingBarFrame=nil;hooksecurefunc=nil
 local now,mode=10,'cast'
 function GetTime()return now end
 function UnitCastingInfo()if mode=='cast'then return 'Immolate',nil,123,10000,12000,false,nil,nil,348 end end
 function UnitChannelInfo()if mode=='channel'then return 'Drain Life',nil,321,10000,12000,nil,nil,234153 end end
 loadmod(root..'CastBar.lua',ns);init()
 local b=ns.castBarFrame;assert(b.scNoGlow and not b.sheen)
 local e;for _,f in ipairs(frames)do if f.events.UNIT_SPELLCAST_START then e=f end end;assert(e)
 local function event(k)e.scripts.OnEvent(e,k)end;local function tick(t)now=t;b.scripts.OnUpdate(b)end
 event('UNIT_SPELLCAST_START');eq(b.statusColor[1],.76);eq(b.suiCastParts.name.text,'Immolate');assert(b.suiCastParts.name.flags:find('OUTLINE'));eq(b.suiCastParts.name.textColor[1],1)
 tick(10.01);tick(10.02);eq(b.suiCastParts.timer.formatCalls,1);tick(10.11);eq(b.suiCastParts.timer.formatCalls,2)
 -- Actual cast event path ends whole, uses non-additive capped flash, then clears it on the next cast.
 event('UNIT_SPELLCAST_SUCCEEDED');mode='none';now=12;event('UNIT_SPELLCAST_STOP');assert(b.scFlashed)
 eq(#animations,2);for _,g in ipairs(animations)do eq(g.animations[1].ToAlpha[1],.18)end
 for _,t in ipairs(textures)do assert(t.blend~='ADD')end
 mode='cast';event('UNIT_SPELLCAST_START');assert(not b.scFlashed);eq(b.fill.alpha,1)
 for _,g in ipairs(animations)do assert(g.stops>=2)end
 event('UNIT_SPELLCAST_INTERRUPTED');eq(b.suiCastParts.name.text,'Interrupted');assert(not b.paint.SetStatusBarColor)
 mode='channel';event('UNIT_SPELLCAST_CHANNEL_START');eq(b.statusColor[1],.76);eq(b.statusColor[2],.38);eq(b.suiCastParts.name.text,'Drain Life');eq(b.fill.alpha,1);assert(not b.scShattered)
 print('MEASURE cast timer writes across three updates 2 (baseline would write 3)')
end)

print(count..' DEV05 targeted cases passed')
