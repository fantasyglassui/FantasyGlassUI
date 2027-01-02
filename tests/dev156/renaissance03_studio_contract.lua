-- Actual settings, palette, art lookup and Studio callbacks, with mock client frames.
local function read(p) local f=assert(io.open(p,'rb')); local s=f:read('*a'); f:close(); return s end
local function slice(s,a,b) local i=assert(s:find(a,1,true));local j=assert(s:find(b,i+1,true));return s:sub(i,j-1) end
local combat,contrast,vision,strong=false,false,nil,false
function InCombatLockdown() return combat end
local secret={};function issecretvalue(v)return rawequal(v,secret) end
local methods={}
local function frame(parent) local o=setmetatable({parent=parent,shown=true,enabled=true,hooks={},scripts={},children={}},{__index=methods}); if parent then table.insert(parent.children,o) end;return o end
function CreateFrame(_,_,parent) return frame(parent) end
function methods:SetSize(w,h)self.w,self.h=w,h end
function methods:GetWidth()return self.w or 100 end
function methods:GetHeight()return self.h or 20 end
function methods:SetWidth(w) self.w=w end
function methods:SetHeight(h) self.h=h end
function methods:SetPoint(...)self.point={...}end
function methods:ClearAllPoints()self.point=nil end
function methods:SetAllPoints()end
function methods:SetBackdrop()end
function methods:SetBackdropColor()end
function methods:SetBackdropBorderColor()end
function methods:SetTextColor(...)self.color={...}end
function methods:SetVertexColor(...)self.color={...}end
function methods:SetTexCoord(...)self.coords={...}end
function methods:SetTexture(v)self.file=v;self.setCount=(self.setCount or 0)+1 end
function methods:SetText(v)self.textValue=v end
function methods:GetText()return self.textValue end
function methods:SetJustifyH()end
function methods:SetWordWrap()end
function methods:SetBlendMode()end
function methods:SetEnabled(v)self.enabled=v end
function methods:EnableMouse()end
function methods:RegisterEvent()end
function methods:SetScript(k,f)self.scripts[k]=f end
function methods:HookScript(k,f)self.hooks[k]=self.hooks[k] or {};table.insert(self.hooks[k],f)end
function methods:Show()self:SetShown(true)end
function methods:Hide()self:SetShown(false)end
function methods:SetShown(v)
 if self.shown==v then return end;self.shown=v
 for _,f in ipairs(self.hooks[v and 'OnShow' or 'OnHide'] or {})do f(self)end
end
function methods:IsShown()return self.shown end
function methods:IsVisible()return self.shown and (not self.parent or self.parent:IsVisible())end
function methods:CreateTexture()return frame(self)end
function methods:CreateFontString()return frame(self)end
function methods:GetFrameLevel()return 1 end
function methods:SetFrameLevel()end
function methods:GetStatusBarTexture()return self.fill end
function methods:Click()if self.enabled then self.action()end end
local themeHooks,styleHooks={},{}
local ns={root={},profile='Main',db={},defaults={starcutDesign='LEGACY',starcutStrength=100,starcutGem=100,starcutRim=1,starcutCut=12,starcutDiamond=100,starcutZoom=100,starcutQuality='HIGH'},
 MEDIA='Media\\',FLAT='WHITE',FeatureExtras={},style='FANTASY',theme={accent={.3,.5,.8},border={.5,.6,.7},bg={.08,.09,.1},light={.8,.8,.9}},
 IsHighContrast=function()return contrast end,ColorVision=function()return vision end,StarcutStrong=function()return strong end,
 OnFrameStyle=function(_,fn)table.insert(styleHooks,fn)end,OnTheme=function(_,fn)table.insert(themeHooks,fn)end,
 Guard=function(_,_,f)return f end,StarcutFight=function()return false end,StarcutGlowShare=function()end,
 StarcutStrength=function()return 1 end,StarcutQuality=function()return 3 end,StarcutFrames=function()return true end,
 Font=function()end,Tr=function(_,s)return s end,Paint=function(_,o,m,_,a)o[m](o,1,1,1,a)end,Unpaint=function()end,
 Motion=function()return not ns.db.reduceMotion end}
-- Lua local initialization cannot refer to itself; bind here.
ns.Motion=function()return not ns.db.reduceMotion end
ns.CreateButton=function(_,parent,text,w,h,fn)local b=frame(parent);b.text=frame(b);b.text:SetText(text);b:SetSize(w,h);b.action=fn;return b end
ns.ApplyFrameStyle=function()for _,f in ipairs(styleHooks)do f()end end
ns.ToggleConfig=function(_,page)ns.openPage=page end
assert(loadfile('FantasyGlassUI/ClientValues.lua'))('FantasyGlassUI',ns)
assert(loadfile('FantasyGlassUI/StarcutSettings.lua'))('FantasyGlassUI',ns)
local skin=read('FantasyGlassUI/Skin.lua')
assert(load('local ns=...\n'..slice(skin,'local SC_FAMILY =','-- One theme\'s rim as it comes')..slice(skin,'ns.STARCUT_CUTS =','-- The line inside the rim')))(ns)
ns.StarcutRimWidth=function()return strong and 3 or (ns.db.starcutRim or 1)end
assert(load('local ns=...;local function ScFighting()return InCombatLockdown() end\n'..slice(skin,'function ns.StarcutAnimated()','function ns.StarcutPart(')..slice(skin,'function ns.StarcutMotion()','-- (14.0, idea 140)')))(ns)
-- Use actual ownership implementation, including epoch invalidation.
ns.nexusStorage={};local R={readable=function(v)return v~=secret end,inCombat=InCombatLockdown}
assert(load('local ns,R=...;local function plain(v)return type(v)=="table" and v~=nil end\n'..slice(read('FantasyGlassUI/NexusStorage16.lua'),'local ownerEpoch={}','local known=')))(ns,R)
_G.FantasyGlassUI=ns
assert(loadfile('FantasyGlassUI_Options/StarcutPage.lua'))()
local f,h=ns.FeatureExtras.starcutStudio(frame());assert(h==630)
local count=0;local function test(n,fn)fn();count=count+1;print('PASS DEV03: '..n)end
local function eq(a,b)assert(a==b,tostring(a)..' ~= '..tostring(b))end
local function pick(d)f.cards[d]:Click()end
local function apply(d)pick(d);f.apply:Click();eq(ns.StarcutDesignNow(),d)end
local function slotless()assert(ns.db.starcutDesignSlots==nil)end

test('seven gallery cards preview without altering the live design or creating slots',function()
 eq(ns.StarcutDesignNow(),'LEGACY');slotless();local n=0
 for _,d in ipairs(ns.STARCUT_DESIGN_ORDER)do pick(d);n=n+1;eq(ns.StarcutDesignNow(),'LEGACY');slotless();assert(f.previewStatus:GetText():find('Starcut ',1,true));if d~='LEGACY'then eq(f.sampleRing.file,'Media\\starcut\\renaissance\\'..d:lower()..'\\ring')end end
 eq(n,7);f.cancel:Click();eq(f.sampleRing.file,'Media\\starcut\\ring');slotless()
end)
test('apply uses candidate geometry and round trips saved Legacy settings',function()
 ns.db.starcutStrength=137;apply('ROYAL');eq(ns.db.starcutStrength,115);ns.db.starcutStrength=145;apply('LEGACY');eq(ns.db.starcutStrength,137)
 pick('ROYAL');eq(ns.StarcutDesignPreview('ROYAL').starcutStrength,145);f.apply:Click();eq(ns.db.starcutStrength,145)
end)
test('combat, hidden window, and stale profile previews cannot apply',function()
 pick('FROST');combat=true;f.apply.action();eq(ns.StarcutDesignNow(),'ROYAL');combat=false
 f:Hide();f.apply.action();eq(ns.StarcutDesignNow(),'ROYAL');f:Show();eq(f.sampleRing.file,'Media\\starcut\\renaissance\\royal\\ring')
 pick('FROST');ns.nexusStorage.invalidateOwner();f.apply.action();eq(ns.StarcutDesignNow(),'ROYAL');f.Refresh();assert(not f.apply.enabled)
end)
test('profile switching resets preview and damaged geometry is not applied',function()
 pick('FROST');local old=ns.db;ns.db={};ns.profile='Alt';ns.nexusStorage.invalidateOwner();f.apply.action();eq(ns.StarcutDesignNow(),'LEGACY');f.Refresh();eq(f.sampleRing.file,'Media\\starcut\\ring')
 ns.db.starcutDesignSlots={FROST={starcutStrength=secret}};pick('FROST');assert(not f.apply.enabled);f.apply.action();eq(ns.StarcutDesignNow(),'LEGACY');eq(ns.db.starcutDesignSlots.FROST.starcutStrength,secret)
 ns.db=old;ns.profile='Main';ns.nexusStorage.invalidateOwner();f.Refresh()
end)
test('motion preference is independent by design and global accessibility wins',function()
 apply('CELESTIAL');f.motion:Click();eq(ns.StarcutDesignMotionAllowed(),false);assert(not ns.StarcutMotion());f.speed:Click();local enabled,pct=ns.StarcutDesignMotionPrefs('CELESTIAL');eq(enabled,false);eq(pct,75)
 apply('ROYAL');eq(ns.StarcutDesignMotionAllowed(),true);eq(ns.StarcutSpeed(),1);apply('CELESTIAL');f.motion:Click();eq(ns.StarcutSpeed(),.75);assert(ns.StarcutMotion());ns.db.reduceMotion=true;assert(not ns.StarcutMotion());ns.db.reduceMotion=false;ns.db.starcutMotion=false;assert(not ns.StarcutMotion());ns.db.starcutMotion=true
 combat=true;assert(not ns:SetStarcutDesignMotion('CELESTIAL',false,50));combat=false;assert(not ns:SetStarcutDesignMotion('LEGACY',false,50));eq(ns.StarcutDesignMotionPrefs('LEGACY'),true)
end)
test('restricted motion records fail closed without mutating original',function()
 local all=ns.db.starcutDesignMotion;local old=all.CELESTIAL;all.CELESTIAL=secret;assert(not ns.StarcutDesignMotionAllowed());assert(not ns:SetStarcutDesignMotion('CELESTIAL',true,100));eq(all.CELESTIAL,secret);all.CELESTIAL=old
end)
test('explicit sample art resolves all 24 new paths and respects accessibility',function()
 local roles={'map_cut_ring','gem_ring','aura_ring','bar_edge'};local fallback={aura_ring='facet_ring',bar_edge=''}
 for _,d in ipairs(ns.STARCUT_DESIGN_ORDER)do if d~='LEGACY'then for _,role in ipairs(roles)do local path=ns.StarcutArt(role,fallback[role],d);eq(path,'renaissance\\'..d:lower()..'\\'..role);local base='FantasyGlassUI/Media/starcut/'..path:gsub('\\','/');local f=io.open(base..'.blp') or assert(io.open(base..'.tga'));f:close()end end end
 contrast=true;eq(ns.StarcutArt('map_cut_ring',nil,'ROYAL'),'map_cut_ring');eq(ns.StarcutArt('aura_ring',nil,'ROYAL'),'facet_ring');eq(ns.StarcutArt('bar_edge','','ROYAL'),'');contrast=false
 vision='none';eq(ns.StarcutArt('gem_ring',nil,'ROYAL'),'gem_ring');vision=nil;strong=true;eq(ns.StarcutArt('ring',nil,'ROYAL'),'ring');strong=false
end)
test('group rim budget preserves Legacy and high contrast widths',function()
 apply('LEGACY');ns.db.starcutRim=3;eq(ns.StarcutBarRimWidth('raid'),3);apply('ROYAL');ns.db.starcutRim=3;eq(ns.StarcutBarRimWidth('player'),3);eq(ns.StarcutBarRimWidth('party'),2);eq(ns.StarcutBarRimWidth('raid'),1);strong=true;eq(ns.StarcutBarRimWidth('raid'),3);strong=false;apply('COMPETITIVE');ns.db.starcutRim=3;eq(ns.StarcutBarRimWidth('party'),1)
end)
-- Actual live decoration paths, isolated from client APIs by mock texture objects.
local controls=read('FantasyGlassUI/StarcutControls.lua')
assert(load('local ns=...;local SC=ns.MEDIA.."starcut\\\\"\n'..slice(controls,'local function Piece(','-- Buttons')..slice(controls,'local cutRim, cutArt, cutFile','function ns:StatusGemsTick()')))(ns)
Minimap=frame()
test('map and status gem textures change in place without changing fill semantics',function()
 apply('ROYAL');ns:StarcutMinimapRim(true);local mapFrame=Minimap.children[1];local mapArt=mapFrame.children[1];eq(mapArt.file,'Media\\starcut\\renaissance\\royal\\map_cut_ring');local host=frame();local g=ns.StatusGemFrame(host,1,'xp');local info={fill=.65,color={.2,.7,.4},cracked=false};ns.StatusGemShow(g,info);eq(g.ring.file,'Media\\starcut\\renaissance\\royal\\gem_ring');eq(g.fill.h,13*.65);eq(g.fill.color[2],.7)
 local same=g.ring;apply('FROST');ns:StarcutMinimapRim(true);eq(mapFrame,Minimap.children[1]);eq(mapArt,mapFrame.children[1]);eq(mapArt.file,'Media\\starcut\\renaissance\\frost\\map_cut_ring');ns.StatusGemShow(g,info);eq(g.ring,same);eq(g.ring.file,'Media\\starcut\\renaissance\\frost\\gem_ring');apply('LEGACY');ns:StarcutMinimapRim(true);eq(mapArt.file,'Media\\starcut\\map_cut_ring');ns.StatusGemShow(g,info);eq(g.ring.file,'Media\\starcut\\gem_ring');eq(g.fill.h,13*.65);eq(g.fill.color[2],.7)
end)
local aura=read('FantasyGlassUI/StarcutInfo.lua')
ns.StarcutAurasOn=function()return true end;ns.StarcutMask=function()return frame()end;ns.StarcutMasked=function()end;ns.BadgeGlyph=function()end
assert(load('local ns=...;local SC=ns.MEDIA.."starcut\\\\"\n'..'local Secret=function(v)return ns:IsSecret(v)end\n'..slice(aura,'local function AuraFontScale()','-- One row of a unit frame:')..slice(aura,'local auraButtons =','-- Both at once, from the aura itself.')))(ns)
test('existing aura rim swaps art while keeping dispel tint and mask',function()
 apply('ROYAL');local b=frame();local p={icon=frame()};ns:StarcutAura(b,p);ns.StarcutAuraRim(b,.64,.36,.95);eq(b.scAura.rim.file,'Media\\starcut\\renaissance\\royal\\aura_ring');local mask=b.scAura.mask;local rim=b.scAura.rim
 apply('FROST');ns:StarcutAura(b,p);eq(b.scAura.rim,rim);eq(b.scAura.mask,mask);eq(rim.file,'Media\\starcut\\renaissance\\frost\\aura_ring');eq(rim.color[2],.36)
 apply('LEGACY');ns:StarcutAura(b,p);eq(rim.file,'Media\\starcut\\facet_ring');eq(rim.color[3],.95)
 local tiny=frame();ns:StarcutAura(tiny,{icon=frame(),noRim=true});assert(not tiny.scAura.rim)
end)
local barSrc='local ns=...;local SC=ns.MEDIA.."starcut\\\\";local ScMask=function(_,file) return {file=file,ClearAllPoints=function()end,SetPoint=function()end} end;local ScMasked=function()end\n'..slice(skin,'local ScGlowFit','-- the glow takes the bar\'s color')..'\nreturn ScBar'
local ScBar=assert(load(barSrc))(ns)
test('regular bars use decorative edge without replacing fill or mask; raid stays flat',function()
 apply('ROYAL');local b=frame();b.fill=frame();b.fill:SetTexture('native fill');ScBar(b,true,false);eq(b.sc.edge.file,'Media\\starcut\\renaissance\\royal\\bar_edge');eq(b.sc.mask.file,'bar_mask');local fill,mask=b.fill,b.sc.mask
 apply('FROST');ScBar(b,true,false);eq(b.sc.edge.file,'Media\\starcut\\renaissance\\frost\\bar_edge');eq(b.fill,fill);eq(fill.file,'native fill');eq(b.sc.mask,mask)
 b.scKind='raid';ScBar(b,true,false);eq(b.sc.edge.file,'WHITE');eq(b.sc.rimW,1);apply('LEGACY');ScBar(b,true,false);eq(b.sc.edge.file,'WHITE');eq(b.sc.mask,mask)
end)
test('accessibility theme changes request a live style refresh only when fallback changes',function()
 local calls=0;local saved=ns.ApplyFrameStyle;ns.ApplyFrameStyle=function()calls=calls+1;saved()end
 local function repaint()for _,hook in ipairs(themeHooks)do hook()end end
 repaint();local before=calls;repaint();eq(calls,before);contrast=true;repaint();eq(calls,before+1);repaint();eq(calls,before+1);contrast=false;repaint();eq(calls,before+2)
 ns.ApplyFrameStyle=saved
end)
test('studio slash command and options category target the new real page',function()
 ns:StarcutCommand('studio');eq(ns.openPage,'frames:Starcut Studio');assert(read('FantasyGlassUI_Options/Categories.lua'):find('{ title = "Starcut Studio", blocks = { { extra = "starcutStudio" } } }',1,true))
end)
print(count..' Renaissance DEV03 studio and visual contracts passed')

local originalCount=count
local function step(part,n)
 for _=1,n do f.partButtons[part]:Click() end
end
local function path(design,role) return 'Media\\starcut\\renaissance\\'..design:lower()..'\\'..role end
test('mixed artwork is staged and applied in one refresh without moving the base design',function()
 assert(ns:SelectStarcutDesign('LEGACY',{}));f.Refresh()
 local calls=0;local fn=ns.ApplyFrameStyle
 ns.ApplyFrameStyle=function()calls=calls+1;fn()end
 step('portraits',3);step('minimap',6);step('windows',4);step('auras',5)
 eq(f.sampleRing.file,path('ROYAL','ring'));eq(f.sampleMapRim.file,path('FROST','map_cut_ring'))
 eq(f.sampleWindow.file,path('CELESTIAL','star'));eq(f.sampleAuras[1].file,path('OBSIDIAN','aura_ring'))
 eq(calls,0);eq(next(ns.db.starcutComponentDesigns),nil);eq(ns.StarcutArt('ring'),'ring')
 f.apply:Click();eq(calls,1);eq(ns.StarcutDesignNow(),'LEGACY');eq(ns.StarcutArt('ring'),'renaissance\\royal\\ring')
 eq(ns.StarcutArt('map_cut_ring'),'renaissance\\frost\\map_cut_ring')
 eq(ns.StarcutCutLook('FANTASY','window',300,200,12),'soft')
 eq(ns.StarcutArt('bar_edge',''),'');eq(ns.StarcutArt('aura_ring'),'renaissance\\obsidian\\aura_ring')
 assert(not f.apply.enabled);ns.ApplyFrameStyle=fn
end)
test('gallery filters compact visible cards without changing either design or staged work',function()
 step('buttons',3);local before=f.sampleRing.file
 local function visible() local n=0;for _,card in pairs(f.cards)do if card:IsShown() then n=n+1 end end;return n end
 eq(visible(),7);f.galleryFilter:Click();eq(visible(),3);eq(f.cards.COMPETITIVE.point[2],212)
 f.galleryFilter:Click();eq(visible(),4);eq(f.cards.ROYAL.point[2],0)
 f.galleryFilter:Click();eq(visible(),7);eq(f.sampleRing.file,before);eq(ns.StarcutComponentOverride('buttons'),nil)
 assert(f.apply.enabled);f.cancel:Click();assert(not f.apply.enabled)
end)
test('inheritance follows a new base while explicit Original stays pinned',function()
 assert(ns:SelectStarcutDesign('ROYAL',{portraits='LEGACY',windows='FROST'}));f.Refresh()
 eq(ns.StarcutArt('ring'),'ring');eq(ns.StarcutArt('facet_ring'),'renaissance\\royal\\facet_ring')
 assert(ns:SelectStarcutDesign('CELESTIAL'));f.Refresh()
 eq(ns.StarcutArt('ring'),'ring');eq(ns.StarcutArt('facet_ring'),'renaissance\\celestial\\facet_ring')
 eq(ns.StarcutArt('ring','ring_bevel',nil,'windows'),'renaissance\\frost\\ring')
 contrast=true;f.Refresh();eq(f.sampleWindow.file,'Media\\starcut\\star')
 eq(ns.StarcutCutLook('FANTASY','window',300,200,12),'notch')
 eq(ns.StarcutArt('facet_ring'),'facet_ring');contrast=false;f.Refresh()
end)
test('cancel, clear, close and combat never leak staged overrides',function()
 local old=ns.db.starcutComponentDesigns
 step('auras',3);assert(f.apply.enabled);combat=true;f.apply.action();eq(ns.db.starcutComponentDesigns,old);combat=false
 f:Hide();f.apply.action();f:Show();assert(not f.apply.enabled)
 f.clearParts:Click();eq(ns.db.starcutComponentDesigns,old);assert(f.apply.enabled)
 f.cancel:Click();eq(ns.StarcutComponentOverride('windows'),'FROST');assert(not f.apply.enabled)
 f.clearParts:Click();f.apply:Click();eq(next(ns.db.starcutComponentDesigns),nil);eq(ns.StarcutDesignNow(),'CELESTIAL')
end)
test('switching profile or editing live components invalidates stale preview',function()
 step('buttons',4);local main=ns.db;ns.db={};ns.profile='Other';ns.nexusStorage.invalidateOwner()
 f.apply.action();eq(ns.db.starcutComponentDesigns,nil);f.Refresh();assert(not f.apply.enabled)
 ns.db=main;ns.profile='Main';ns.nexusStorage.invalidateOwner();f.Refresh()
 step('buttons',4);main.starcutComponentDesigns={bars='FROST'}
 f.apply.action();eq(ns.StarcutComponentOverride('bars'),'FROST');eq(ns.StarcutComponentOverride('buttons'),nil)
end)
test('invalid overrides do not mutate profile or base settings; known values survive copies',function()
 local old=ns.db.starcutComponentDesigns
 for _,bad in ipairs({{fake='ROYAL'},{bars='INVALID'},{bars=secret},{[secret]='ROYAL'},secret,'ROYAL'})do
   assert(not ns:SelectStarcutDesign('ROYAL',bad));eq(ns.db.starcutComponentDesigns,old);eq(ns.StarcutDesignNow(),'CELESTIAL')
 end
 local input={bars='FROST',portraits='ROYAL'};assert(ns:SelectStarcutDesign('MINIMAL',input));input.bars='LEGACY';eq(ns.StarcutComponentOverride('bars'),'FROST')
 assert(loadfile('FantasyGlassUI/Profiles.lua'))('FantasyGlassUI',ns)
 ns.defaults.starcutComponentDesigns={};ns.root.profiles={};strtrim=function(v)return v:match('^%s*(.-)%s*$')end
 format=string.format
 local packed=ns:ExportProfile();local decoded=assert(ns.ShareDecode(packed,6));eq(decoded.starcutComponentDesigns.bars,'FROST')
 local copy=ns.DeepCopy(ns.db);ns.db=copy;eq(ns.StarcutComponentOverride('portraits'),'ROYAL')
 copy.starcutComponentDesigns.bars=secret;eq(ns.StarcutComponentDesign('bars'),'MINIMAL')
 assert(ns:SelectStarcutDesign('LEGACY',{}));eq(next(copy.starcutComponentDesigns),nil);eq(ns.StarcutArt('ring'),'ring')
end)
test('party and raid use a dedicated style without touching player fill or the raid edge',function()
 assert(ns:SelectStarcutDesign('ROYAL',{bars='FROST',groups='COMPETITIVE'}));ns.db.starcutRim=3
 local b=frame();b.fill=frame();b.fill:SetTexture('native fill')
 ScBar(b,true,false);local mask=b.sc.mask;eq(b.sc.edge.file,path('FROST','bar_edge'));eq(b.sc.rimW,3)
 b.scKind='party';ScBar(b,true,false);eq(b.sc.edge.file,path('COMPETITIVE','bar_edge'));eq(b.sc.rimW,1)
 b.scKind='raid';ScBar(b,true,false);eq(b.sc.edge.file,'WHITE');eq(b.sc.rimW,1);eq(b.fill.file,'native fill');eq(b.sc.mask,mask)
end)
print((count-originalCount)..' additional Renaissance DEV04 contracts passed')

local before05=count
test('late native countdown discovery retries after safe repaint and restores native placement',function()
 local b,cd=frame(),frame(); local fs,lookups=nil,0
 cd.GetCountdownFontString=function()lookups=lookups+1;return fs end
 cd.SetHideCountdownNumbers=function(self,v)self.hideNumbers=v end
 cd.SetSwipeTexture=function(self,v)self.swipe=v end
 local enabled=true;ns.StarcutAurasOn=function()return enabled end
 local parts={icon=frame(),cooldown=cd,numbers=false}
 ns:StarcutAura(b,parts);eq(lookups,1);eq(b.scAura.timeText,false);eq(cd.hideNumbers,false)
 fs=frame();fs.GetFont=function()return 'native',11,'OUTLINE'end;fs.SetFont=function(self,...)self.font={...}end
 combat=true;ns:StarcutAura(b,parts);eq(lookups,1);combat=false
 ns:StarcutAura(b,parts);eq(lookups,2);eq(b.scAura.timeText,fs);eq(fs.point[2],b);eq(fs.point[3],'BOTTOM')
 ns:StarcutAura(b,parts);eq(lookups,2)
 enabled=false;ns:StarcutAura(b,parts);eq(fs.point[2],cd);eq(fs.point[3],'CENTER');eq(fs.font[1],'native');eq(cd.hideNumbers,true)
 ns.StarcutAurasOn=function()return true end
end)
test('compact noTimer aura never looks up or enables native countdown',function()
 local b,cd=frame(),frame();local calls=0;cd.GetCountdownFontString=function()calls=calls+1 end
 cd.SetHideCountdownNumbers=function()calls=calls+1 end
 local p={icon=frame(),cooldown=cd,noTimer=true,noRim=true}
 ns:StarcutAura(b,p);eq(b.scAura.timeText,nil);eq(b.scAura.plate,nil);eq(b.scAura.rim,nil);eq(calls,0)
end)
print((count-before05)..' additional Renaissance DEV05 contracts passed')

local before06=count
test('aura plate waits for native timer and scales with accessibility font size',function()
 local b,cd=frame(),frame();local fs=nil
 cd.GetCountdownFontString=function()return fs end
 cd.SetHideCountdownNumbers=function(self,v)self.hideNumbers=v end
 ns.StarcutAurasOn=function()return true end
 local parts={icon=frame(),cooldown=cd,numbers=false}
 ns.fontScale=1;ns:StarcutAura(b,parts);ns.StarcutAuraSet(b,true,false,false,false)
 assert(not b.scAura.plate:IsShown());eq(ns.AuraLead(true),6)
 fs=frame();fs.GetFont=function()return 'native',11,'OUTLINE'end;fs.SetFont=function(self,...)self.font={...}end
 ns:StarcutAura(b,parts);assert(b.scAura.plate:IsShown());eq(b.scAura.plate.h,9)
 ns.fontScale=2;ns:StarcutAura(b,parts);eq(b.scAura.plate.h,18);eq(ns.AuraLead(true),12)
 ns.StarcutAuraSet(b,false,false,false,false);assert(not b.scAura.plate:IsShown());ns.fontScale=1
end)
test('compact group art suppresses decorative glows and repeated sizing skips reanchoring',function()
 apply('ROYAL');assert(ns:SelectStarcutDesign('ROYAL',{groups='COMPETITIVE'}));local b=frame();b.fill=frame();b.scKind='party'
 ScBar(b,true,true);assert(not b.sc.glow);local mask=b.sc.mask
 assert(ns:SelectStarcutDesign('ROYAL',{groups='LEGACY'}));ScBar(b,true,true);assert(b.sc.glow:IsShown());eq(b.sc.mask,mask)
 local calls=0;local set=b.sc.glow.SetPoint;b.sc.glow.SetPoint=function(self,...)calls=calls+1;set(self,...)end
 ScBar(b,true,true);eq(calls,0);b:SetSize(140,20);ScBar(b,true,true);eq(calls,2);ScBar(b,true,true);eq(calls,2)
end)
print((count-before06)..' additional Renaissance DEV06 visual contracts passed')

local beforeGroup=count
-- Exercise the actual warning and range functions, not a duplicate implementation.
assert(load('local ns=...;local SC=ns.MEDIA.."starcut\\\\";local Secret=function(v)return ns:IsSecret(v)end\n'..slice(aura,'local RIM_ORDER =','-- The color of "you can remove this"')))(ns)
local raid=read('FantasyGlassUI/RaidFrames.lua')
assert(load('local ns=...;local Secret=function(v)return ns:IsSecret(v)end\n'..slice(raid,'ns.RANGE_WASH =','local function UpdateRange(b)')))(ns)
function methods:SetAlpha(v) self.alpha=v;self.alphaCalls=(self.alphaCalls or 0)+1 end
function methods:SetAlphaFromBoolean(v,t,f) self.nativeAlphaCalls=(self.nativeAlphaCalls or 0)+1; self.alpha=v==secret and f or (v and t or f) end
function methods:SetBackdropBorderColor(...) self.borderColor={...}; self.borderCalls=(self.borderCalls or 0)+1 end
function methods:SetVertexColor(...)self.color={...};self.colorCalls=(self.colorCalls or 0)+1 end
local cut=true;local oldFrames=ns.StarcutFrames;ns.StarcutFrames=function()return cut end
local function group(kind)
 local o=frame();o.health=frame(o);o.health.scKind=kind;o.health.fill=frame(o.health);o.health.fill:SetTexture('native fill');o.suiBorder=frame(o)
 if kind=='raid'then o.dispel=frame(o);o.dispel:Hide() end
 ScBar(o.health,true,kind~='raid');return o,o.health
end
test('compact raid semantic warnings keep priority, allocate no glow, and restore classic outline',function()
 assert(ns:SelectStarcutDesign('ROYAL',{groups='COMPETITIVE'}));local o,b=group('raid')
 assert(not b.sc.glow);ns.FrameRim(o,b,'threat',1,.2,.1);ns.FrameRim(o,b,'dispel',.2,.6,1)
 eq(b.scRimShown,'dispel');eq(b.sc.edge.color[3],1);assert(not b.scDispelGlow);assert(not o.dispel:IsShown())
 local calls=b.sc.edge.colorCalls;ns.FrameRim(o,b,'dispel',.2,.6,1);eq(b.sc.edge.colorCalls,calls)
 cut=false;ScBar(b,false,false);ns.RefreshFrameRim(o,b);assert(o.dispel:IsShown());eq(o.dispel.borderColor[3],1);eq(o.suiBorder.borderColor[1],1)
 cut=true;ScBar(b,true,false);assert(not o.dispel:IsShown());ns.FrameRim(o,b,'dispel');eq(b.scRimShown,'threat');eq(b.sc.edge.color[1],1)
 ns.FrameRim(o,b,'threat');eq(b.scRimShown,'plain');eq(b.fill.file,'native fill')
end)
test('party warning replaces decorative edge and restores artwork; Legacy warning glow is retained',function()
 assert(ns:SelectStarcutDesign('ROYAL',{groups='MINIMAL'}));local o,b=group('party');local art=b.sc.edge.file
 ns.FrameRim(o,b,'dispel',.3,.4,.9);eq(b.sc.edge.file,'WHITE');assert(not b.scDispelGlow)
 ns.FrameRim(o,b,'dispel');eq(b.sc.edge.file,art)
 assert(ns:SelectStarcutDesign('LEGACY',{}));ScBar(b,true,true);ns.FrameRim(o,b,'dispel',.3,.4,.9);assert(b.scDispelGlow:IsShown());local g=b.scDispelGlow
 ns.FrameRim(o,b,'dispel');assert(not g:IsShown());eq(b.fill.file,'native fill')
end)
test('range wash allocates only when needed, caches alpha, masks immediately and handles protected values',function()
 local o,b=group('raid');local masks=0;local previous=ns.StarcutMasked;ns.StarcutMasked=function(w,m,on)masks=masks+1;eq(m,b.sc.mask);eq(on,true)end
 eq(ns.RangeWash(o,b,true,true),0);assert(not o.rangeWash)
 eq(ns.RangeWash(o,b,false,true),.6);local w=o.rangeWash;eq(w.alpha,.6);eq(masks,1);eq(b.scAlso[1],w)
 local calls=w.alphaCalls;ns.RangeWash(o,b,false,true);eq(w.alphaCalls,calls);eq(o.rangeWash,w)
 ns.RangeWash(o,b,secret,secret);eq(w.nativeAlphaCalls,1);eq(w.scAlpha,nil)
 ns.RangeWash(o,b,nil,nil,true);eq(w.alpha,0);eq(w.scAlpha,0);calls=w.alphaCalls;ns.RangeWash(o,b,nil,nil,true);eq(w.alphaCalls,calls)
 ns.StarcutMasked=previous
end)
test('recycled raid cells clear old warnings, range and ready state before reassignment',function()
 local src='local ns=...;local Secret=function(v)return ns:IsSecret(v)end;local UNIT_EVENTS={};local UpdateAll=function(b)b.updated=true end\n'..slice(raid,'local function SetUnit(b, unit)','local function OnEvent(self, event)')..'\nreturn SetUnit'
 local setUnit=assert(load(src))(ns);local o,b=group('raid');o.unit='raid1';o.ready=frame(o);o.dispelMark=frame(o);o.debuff=frame(o);o.hots={frame(o)};o.UnregisterAllEvents=function()end;o.RegisterEvent=function()end;o.RegisterUnitEvent=function()end;o.suiBadges={unit='raid1',offline=true,state={old=true}};o.readyRound=2
 ns.FrameRim(o,b,'dispel',.2,.6,1);ns.RangeWash(o,b,false,true);o.suiRangeAlpha=.45
 setUnit(o,'raid2');eq(o.unit,'raid2');eq(o.readyRound,3);assert(not o.ready:IsShown());assert(not o.dispelMark:IsShown());assert(not o.debuff:IsShown());assert(not o.hots[1]:IsShown());eq(o.rangeWash.alpha,0);eq(o.alpha,1);eq(b.scRimShown,'plain');eq(next(o.suiBadges.state),nil);assert(o.updated)
 setUnit(o,secret);eq(o.unit,'raid2')
end)
ns.StarcutFrames=oldFrames
print((count-beforeGroup)..' additional Renaissance DEV06 group contracts passed')
local beforeResize=count
test('Legacy raid warning glow follows resize even without decorative glow',function()
 assert(ns:SelectStarcutDesign('LEGACY',{}));local o,b=group('raid');assert(not b.sc.glow)
 ns.FrameRim(o,b,'dispel',.2,.6,1);local g=b.scDispelGlow;assert(g:IsShown());eq(g.scW,100)
 b:SetSize(130,28);for _,fn in ipairs(b.hooks.OnSizeChanged or {})do fn(b,130,28)end
 eq(g.scW,130);eq(g.scH,28);eq(#b.hooks.OnSizeChanged,1)
end)
print((count-beforeResize)..' additional Renaissance DEV06 resize contracts passed')
local beforeLast=count
test('raid style refresh retains healer mana thickness and does not reanchor unchanged geometry',function()
 local o,b=group('raid');o.bg=frame(o);o.power=frame(o);o.unit='raid1';local healer=true
 local oldRole,oldMode,oldShown=ns.RaidRoleOf,ns.RaidHealerModeOn,ns.RaidPowerShown
 ns.RaidRoleOf=function()return 'HEALER'end;ns.RaidHealerModeOn=function()return healer end
 assert(load('local ns=...\n'..slice(raid,'function ns.RaidPowerShown','local function UpdatePower')))(ns)
 assert(load('local ns,b=...\n'..slice(raid,'    local incMask, lastCut','    b.health.scFrame,')))(ns,o)
 local calls=0;local point=b.SetPoint;b.SetPoint=function(self,...)calls=calls+1;point(self,...)end
 b.scOnStyle(b,true);eq(o.power:GetHeight(),4);eq(calls,2)
 b.scOnStyle(b,true);eq(o.power:GetHeight(),4);eq(calls,2)
 healer=false;b.scOnStyle(b,true);eq(o.power:GetHeight(),3);eq(calls,2)
 b.scOnStyle(b,false);eq(calls,4)
 ns.RaidRoleOf,ns.RaidHealerModeOn,ns.RaidPowerShown=oldRole,oldMode,oldShown
end)
test('native raid texture cache recognizes resolved paths and re-applies after client reset',function()
 local src='local ns=...;local Secret=function(v)return ns:IsSecret(v)end;local barArt=setmetatable({}, {__mode="k"})\n'..slice(raid,'    local function ReadArt(bar)','    local function Style(f)')..'\nreturn RestyleBar'
 local restyle=assert(load(src))(ns);local b=frame();b.fill=frame();b.fill.file='native';b.fill.GetTexture=function(self)return self.file end
 local calls=0;b.SetStatusBarTexture=function(self,file)calls=calls+1;self.fill.file='resolved:'..file end
 restyle(b);eq(calls,1);restyle(b);eq(calls,1);b.fill.file='native';restyle(b);eq(calls,2)
 local old=ns.BAR;ns.BAR='new style';restyle(b);eq(calls,3);restyle(b);eq(calls,3);ns.BAR=old
end)
print((count-beforeLast)..' additional Renaissance DEV06 raid layout and native texture contracts passed')

-- Reforged DEV05: ordinary no-glow and low-detail bars do not allocate hidden effects;
-- the same mask/edge objects survive quality changes. Nameplate target/threat highlighting
-- still has its pre-existing shared glow texture available.
test('DEV05 shared glow allocation and reuse preserves nameplate highlighting',function()
 apply('LEGACY');local b=frame();b.fill=frame();ScBar(b,true,false);assert(not b.sc.glow);local mask,edge=b.sc.mask,b.sc.edge
 local previous=ns.StarcutQuality;ns.StarcutQuality=function()return 1 end
 ScBar(b,true,true);assert(not b.sc.glow);ns.StarcutQuality=function()return 3 end
 ScBar(b,true,true);assert(b.sc.glow:IsShown());local g=b.sc.glow
 ScBar(b,true,false);assert(not g:IsShown());ScBar(b,true,true);eq(b.sc.glow,g);eq(b.sc.mask,mask);eq(b.sc.edge,edge)
 local plate=frame();plate.fill=frame();plate.scKind='plates';ScBar(plate,true,false);assert(plate.sc.glow and not plate.sc.glow:IsShown())
 ns.StarcutQuality=previous
end)

test('Signature DEV07 compact meter preserves native fill and mask, restores ornate and manual glow',function()
 apply('ROYAL'); local old=ns.SignatureQuiet
 ns.SignatureQuiet=function(part) return part=='bars' end
 local b=frame();b.fill=frame();b.fill.file='native fill';b.scCompactMeter=true
 ScBar(b,true,true);local mask,edge=b.sc.mask,b.sc.edge
 assert(not b.sc.glow);eq(edge.file,'WHITE');eq(b.sc.rimW,1);eq(b.fill.file,'native fill')
 ns.SignatureQuiet=function()return false end
 ScBar(b,true,true);assert(b.sc.glow and b.sc.glow:IsShown());local g=b.sc.glow
 ns.SignatureQuiet=function()return true end
 ScBar(b,true,true);assert(not g:IsShown());eq(b.sc.mask,mask);eq(b.sc.edge,edge);eq(b.fill.file,'native fill')
 ns.SignatureQuiet=old
end)
