-- Targeted fixtures: actual palette definitions, shared data and keyboard dispatch.
local ns={root={},db={},theme={},OnTheme=function()end,Guard=function(_,_,f)return f end, Tr=function(_,x)return x end,Print=function()end,PrintRaw=function()end}
local combat, typing, shift, hidden = false,false,false,{}
function InCombatLockdown() return combat end
function GetCurrentKeyBoardFocus() return typing and {} or nil end
function IsShiftKeyDown() return shift end
function issecretvalue(v) return v==hidden end
function issecrettable(v) return v==hidden end
function GetTime() return 100 end
function UnitClass() return 'Warrior','WARRIOR' end
function ns:ClassRGB() return .78,.61,.43 end
function strtrim(s)return s:match('^%s*(.-)%s*$')end
format=string.format
local Methods={}
local function noop()end
function Methods:SetScript(k,v) self.scripts[k]=v end
function Methods:HookScript(k,v) local old=self.scripts[k];self.scripts[k]=function(...)if old then old(...)end;v(...)end end
function Methods:RegisterEvent()end
function Methods:UnregisterEvent()end
function Methods:IsProtected()return self.protected==true end
function Methods:IsForbidden()return self.forbidden==true end
function Methods:IsVisible()return self.visible end
function Methods:IsShown()return self.visible end
function Methods:IsObjectType(t)return self.kind==t end
function Methods:IsEnabled()return self.enabled end
function Methods:IsMouseClickEnabled()return self.enabled end
function Methods:GetChildren()return (unpack or table.unpack)(self.children)end
function Methods:GetRegions()return end
function Methods:GetTop()return self.top end
function Methods:GetBottom()return self.top-self.h end
function Methods:GetLeft()return self.left end
function Methods:GetWidth()return self.w end
function Methods:GetHeight()return self.h end
function Methods:Click()self.clicks=self.clicks+1 end
function Methods:Show()self.visible=true;if self.scripts.OnShow then self.scripts.OnShow(self)end end
function Methods:Hide()self.visible=false;if self.scripts.OnHide then self.scripts.OnHide(self)end end
function Methods:CreateTexture()return CreateFrame()end
function Methods:GetText()return self.label end
for _,k in ipairs({'SetPoint','ClearAllPoints','SetFrameStrata','SetTexture','SetWidth','SetHeight','EnableKeyboard','SetPropagateKeyboardInput'})do Methods[k]=noop end
function CreateFrame(kind,_,parent) local f=setmetatable({kind=kind or 'Frame',children={},scripts={},top=100,left=0,w=100,h=20,visible=true,enabled=true,clicks=0},{__index=Methods});if parent then parent.children[#parent.children+1]=f end;return f end
UIParent=CreateFrame();ns.Paint=noop;ns.FLAT='flat';ns.StopReading=noop;ns.Speak=noop
local function load(n)assert(loadfile('FantasyGlassUI/'..n..'.lua'))('FantasyGlassUI',ns)end
for _,n in ipairs({'ClientValues','NextRuntime','IntegrationData','ThemeLooks','ThemePalette','LightPanels','WindowKeys'})do load(n)end
local D=ns.integrationData
local count=0;local function test(name,fn)fn();count=count+1;print('PASS remaining: '..name)end
local function read(p)local f=assert(io.open(p));local s=f:read('*a');f:close();return s end
local core=read('FantasyGlassUI/Core.lua');local compile=loadstring or _G.load
local themes=assert(core:match('(ns%.themes = {%s*[%s%S]-ns%.colors = {})'))
local classes=assert(core:match('(local function ClassTheme%([%s%S]-function ns%.CelestialFor%([^\n]+end)'))
local defs=assert(core:match('(local function Triple%([%s%S]-)\nfunction ns:SaveCustomTheme'))
local build=assert(core:match('(function ns:BuildPalette%([%s%S]-\nend)\n\n%-%- Font and bar texture'))
assert(compile('local ns=...\n'..themes..'\n'..classes..'\n'..assert(core:match('(ns%.RETIRED_THEMES = {%s*[%s%S]-function ns%.RetiredTheme%([^\n]+end)'))..'\n'..defs..'\n'..build))(ns)
local function reference(t,f,night)
 local function c(x)return {x[1],x[2],x[3],x[4]}end
 local function scaled(x,k)return {math.min(1,x[1]*k),math.min(1,x[2]*k),math.min(1,x[3]*k)}end
 local th={bg=c(t.bg),border=c(t.border),rim=c(t.rim),grain=t.grain,light=t.light,btn=t.btn}
 local C={bg=t.bg,bg2=scaled(t.bg,.80),bg3=scaled(t.bg,.67),bg4=scaled(t.bg,.53),window=t.bg,inset=scaled(t.bg,.55),field=scaled(t.bg,1.45),trough=scaled(t.bg,1.30),plate=t.plate,plate2=scaled(t.plate,.82),border=t.border,text=t.text,dim=t.dim,faint=t.faint}
 local edge=t.style=='CELESTIAL' and c(t.border) or nil
 -- Independent reference to the preview's brightness/night formulas.
 if f~=1 or night then
   local ef=(1+(f-1)*.6)*(night and ns.NIGHT.border or 1)
   if f~=1 then for _,k in ipairs({'bg','bg2','bg3','bg4','window','inset','field','trough','plate','plate2'})do C[k]=scaled(C[k],f)end;th.bg=scaled(th.bg,f)end
   th.border=scaled(th.border,ef);C.border=c(th.border);if edge then edge=scaled(edge,ef)end
   if night then for _,k in ipairs({'text','dim','faint'})do C[k]=scaled(C[k],ns.NIGHT.text)end;th.light=scaled(th.light,ns.NIGHT.light);th.btn=scaled(th.btn,ns.NIGHT.btn)end
 end
 return th,C,edge
end
local cases=0
local function equalColor(a,b) assert(D.equal(a,b),'palette mismatch')end
test('actual built-in theme palette equivalence matrix including adjusted cache hits',function()
 for k,t in pairs(ns.themes)do if (not os.getenv("FGUI_LINE_HITS") or cases < 36) and t.bg and t.border and t.rim and t.grain and t.light and t.plate and t.text and t.dim and t.faint and t.btn then
  for _,f in ipairs({.7,1,1.3})do for _,night in ipairs({false,true})do
    local th,C,e=reference(t,f,night)
    for _=1,2 do local x,y,z=ns.BuildBasePalette(t,f,night);equalColor(th,x);equalColor(C,y);equalColor(e,z);cases=cases+1 end
  end end
 end end
 assert(cases>(os.getenv("FGUI_LINE_HITS") and 0 or 1000));print('Palette equivalence cases: '..cases)
end)
test('cache copies are independent and source palette untouched',function()
 local t=ns.themes.SMOKE;local old=t.bg[1];local x,y=ns.BuildBasePalette(t,.7,true);y.bg[1]=.99;x.grain[1]=.2;local a,b=ns.BuildBasePalette(t,.7,true);assert(b.bg[1]~=.99 and a.grain[1]~= .2 and t.bg[1]==old)
end)
test('default path bypasses expensive cloning',function()local s=ns.MainPaletteStats();ns.BuildBasePalette(ns.themes.SMOKE,1,false);assert(ns.MainPaletteStats().bypasses==s.bypasses+1)end)
test('brightness cache detects mutable input colors',function()local t=ns.themes.SMOKE;local old=t.bg[1];ns.BuildBasePalette(t,1.3,false);t.bg[1]=.6;local _,c=ns.BuildBasePalette(t,1.3,false);assert(math.abs(c.bg[1]-.78)<1e-9);t.bg[1]=old end)
test('cache detects night factor changes and retains one entry',function()local t=ns.themes.SMOKE;ns.BuildBasePalette(t,.7,true);local s=ns.MainPaletteStats();local old=ns.NIGHT.text;ns.NIGHT.text=.75;local _,C=ns.BuildBasePalette(t,.7,true);assert(ns.MainPaletteStats().misses==s.misses+1 and math.abs(C.text[1]-t.text[1]*.75)<1e-9);ns.NIGHT.text=old;assert(ns.MainPaletteStats().entries==1)end)
local function liveTheme()ns.theme={bg={0,0,0,1},border={0,0,0,1},rim={0,0,0,1}}end
test('actual core palette selects all three class variants and preserves live array identities',function()
 for _,k in ipairs({'CLASS','GCLASS','CCLASS'})do ns.db={theme=k};liveTheme();local b=ns.theme.bg;ns:BuildPalette();assert(ns.theme.bg==b and ns.colors.text and ns.theme.bg[4]==1);assert(ns.style==({CLASS='FANTASY',GCLASS='GLASS',CCLASS='CELESTIAL'})[k])end
end)
test('custom registrations skip identical rebuild and detect in-place edits',function()
 ns.db={customThemes={Fixture={panel={.1,.2,.3},rim={.3,.4,.5},accent={.6,.7,.8}}}};ns:RegisterCustomThemes();local t=ns.themes['U:Fixture'];ns:RegisterCustomThemes();assert(ns.themes['U:Fixture']==t);ns.db.customThemes.Fixture.panel[1]=.4;ns:RegisterCustomThemes();assert(ns.themes['U:Fixture']~=t and ns.themes['U:Fixture'].bg[1]==.4)
end)
test('equivalent profile custom theme uses the current profile definition',function()local t=ns.themes['U:Fixture'];local d=D.copy(ns.db.customThemes);ns.db={customThemes=d};ns:RegisterCustomThemes();assert(ns.themes['U:Fixture']==t and t.custom==d.Fixture)end)
test('profile with no custom themes clears stale user registration but keeps plugin theme',function()ns.themes['P:Fixture']={plugin=true};ns.themeOrder[#ns.themeOrder+1]='P:Fixture';ns.db={};ns:RegisterCustomThemes();assert(not ns.themes['U:Fixture'] and ns.themes['P:Fixture']);for _,k in ipairs(ns.themeOrder)do assert(k~='U:Fixture')end end)
test('light palette keeps game palette dark and uses shared luminance',function()ns.colors={bg={.9,.9,.9}};ns.theme={border={.3,.3,.3},light={1,1,1}};ns.LightPalette();assert(ns.themeLight and ns.gameLook and ns.ThemeLuminance(ns.gameLook.bg)<.18);ns.colors.bg={.1,.1,.1};ns.LightPalette();assert(not ns.themeLight and not ns.gameLook)end)
local function setupData()ns.root={};combat=false;for i=1,6 do assert(D.append('characters','Fixture',{day=i,at=i,gold=i},true))end;assert(D.setRetention('characters',3))end
test('retention preview does not mutate source or create undo',function()setupData();local p,c=D.prepareRetention('characters');assert(p.removed==3 and p.limit==3 and type(c)=='function');assert(#D.history('characters','Fixture')==6 and not D.store('retentionUndo',false))end)
test('retention confirmation and combat gate',function()setupData();local _,c=D.prepareRetention('characters');assert(not c('no'));combat=true;assert(not c('CONFIRM'));combat=false;assert(c('CONFIRM'));assert(#D.history('characters','Fixture')==3 and not c('CONFIRM'))end)
test('retention stale source and changed preference rejected',function()setupData();local _,c=D.prepareRetention('characters');D.get('characters','Fixture',false)[1].gold=99;assert(not c('CONFIRM'));local _,d=D.prepareRetention('characters');assert(D.setRetention('characters',2));assert(not d('CONFIRM'))end)
test('retention undo restores exact contents and refuses replay',function()setupData();local before=D.history('characters','Fixture');local _,c=D.prepareRetention('characters');assert(c('CONFIRM'));assert(not D.undoRetention('characters','wrong'));assert(D.undoRetention('characters','CONFIRM'));assert(D.equal(before,D.history('characters','Fixture')) and not D.undoRetention('characters','CONFIRM'))end)
test('retention rejects stale undo after new recording and preserves recovery copy',function()setupData();local _,c=D.prepareRetention('characters');assert(c('CONFIRM'));assert(D.append('characters','Fixture',{day=7,at=7,gold=7},true));assert(not D.undoRetention('characters','CONFIRM'));assert(D.store('retentionUndo',false).characters);assert(not D.prepareRetention('characters'))end)
test('retention refuses invalid arrays and future schema',function()setupData();D.get('characters','Fixture',false)[2]=nil;assert(not D.prepareRetention('characters'));ns.root.integration.schema=99;assert(not D.prepareRetention('characters'));assert(ns.root.integration.schema==99)end)
test('privacy removal also removes retained recovery character history',function()setupData();local _,c=D.prepareRetention('characters');assert(c('CONFIRM'));D.forgetCharacter('Fixture');local u=D.store('retentionUndo',false).characters;assert(not u.before.Fixture and not u.after.Fixture and #D.history('characters','Fixture')==0)end)
test('legacy storage catalog is read-only and reports unsupported versions',function()ns.root={goldNodesSeen={[1]={{x=1}}},nextFishing={version=9},profiles={Default={}},private='untouched'};local before=D.copy(ns.root);local found={};for _,r in ipairs(D.storageInventory())do found[r.name]=r end;assert(found.goldNodesSeen.available and not found.nextFishing.available and found.profiles.count==1 and D.equal(before,ns.root));assert(not found.private)end)
test('non-data scalar comparisons cannot validate restore',function()local f=function()end;assert(not D.equal(f,f));assert(not D.equal(math.huge,math.huge));assert(D.equal(false,false) and D.equal(nil,nil))end)
ns.db={windowKeys=true};ns.root={}
local function win()local f=CreateFrame();f:Hide();assert(ns.RegisterOwnedKeyWindow(f));f:Show();return f end
local function button(f,label,top,left)local b=CreateFrame('Button',nil,f);b.suiNavLabel=label;b.top=top or 100;b.left=left or 0;return b end
local w,b1,b2
local function keys()if w then w:Hide()end;w=win();b1=button(w,'First',120,0);b2=button(w,'Second',100,0);ns.WindowKeysPress('ESCAPE')end
test('owned windows opt in once and keyboard selects explicit visible control',function()keys();assert(not ns.RegisterOwnedKeyWindow(w));assert(ns.WindowKeysFront()==w);assert(ns.WindowKeysPress('TAB'));assert(ns.windowKeysFocus==b1);assert(ns.WindowKeysPress('ENTER') and b1.clicks==1);assert(not ns.WindowKeysPress('ENTER'))end)
test('keyboard backward traversal and stable ordering',function()keys();shift=true;assert(ns.WindowKeysPress('TAB') and ns.windowKeysFocus==b2);shift=false;assert(ns.WindowKeysPress('UP') and ns.windowKeysFocus==b1)end)
test('keyboard skips disabled protected forbidden or hidden controls',function()keys();b1.enabled=false;b2.protected=true;local b=button(w,'Third',80);local x=button(w,'Fourth',60);x.forbidden=true;local y=button(w,'Hidden',40);y:Hide();local a=ns.WindowKeysButtons(w);assert(#a==1 and a[1]==b);assert(ns.WindowKeysPress('TAB') and ns.windowKeysFocus==b)end)
test('keyboard cannot activate recycled row or stale focus',function()keys();b1.line={};assert(ns.WindowKeysPress('TAB'));b1.line={};assert(not ns.WindowKeysPress('ENTER') and b1.clicks==0);assert(ns.WindowKeysPress('TAB'));b1:Hide();assert(not ns.WindowKeysPress('SPACE') and b1.clicks==0)end)
test('keyboard skips clipped list rows',function()keys();w.area=CreateFrame();w.area.top=110;w.area.h=50;b1.line={};b1.top=140;b2.line={};b2.top=100;local a=ns.WindowKeysButtons(w);assert(#a==1 and a[1]==b2)end)
test('typing combat and settings navigation retain input ownership',function()keys();typing=true;assert(not ns.WindowKeysPress('TAB'));typing=false;combat=true;assert(not ns.WindowKeysPress('TAB'));combat=false;FantasyGlassUIConfig=CreateFrame();ns.db.keyNav=true;assert(ns.WindowKeysFront()==nil);ns.db.keyNav=false;assert(ns.WindowKeysFront()==w);FantasyGlassUIConfig=nil end)
test('popup retains original priority and owned windows are latest-first',function()keys();local v=win();assert(ns.WindowKeysFront()==v);StaticPopup1=CreateFrame();assert(ns.WindowKeysFront()==StaticPopup1);StaticPopup1=nil;v:Hide();assert(ns.WindowKeysFront()==w)end)
test('restricted visibility and labels are never used',function()keys();b1.visible=hidden;b2.suiNavLabel=hidden;assert(#ns.WindowKeysButtons(w)==1);assert(ns.WindowKeysLabel(b2)=='Button')end)
test('discarding stale retention undo requires explicit confirmation and preserves live history',function()setupData();local _,c=D.prepareRetention('characters');assert(c('CONFIRM'));assert(D.append('characters','Fixture',{day=7,at=7,gold=7},true));local live=D.history('characters','Fixture');assert(not D.discardRetentionUndo('characters','no'));combat=true;assert(not D.discardRetentionUndo('characters','CONFIRM'));combat=false;assert(D.discardRetentionUndo('characters','CONFIRM') and D.equal(live,D.history('characters','Fixture')));assert(not D.discardRetentionUndo('characters','CONFIRM'))end)
test('owned window hook failure is retryable',function()keys();local f=CreateFrame();local hook=f.HookScript;f.HookScript=function()error('fixture')end;assert(not ns.RegisterOwnedKeyWindow(f));f.HookScript=hook;assert(ns.RegisterOwnedKeyWindow(f))end)
test('forbidden popup is not selected by keyboard navigation',function()keys();StaticPopup1=CreateFrame();StaticPopup1.forbidden=true;assert(ns.WindowKeysFront()==w);StaticPopup1=nil end)
test('owned keyboard buttons with hidden or nonfinite size are not actionable',function()keys();b1.GetWidth=function()return math.huge end;local a=ns.WindowKeysButtons(w);assert(#a==1 and a[1]==b2);b2.GetHeight=function()return hidden end;assert(#ns.WindowKeysButtons(w)==0)end)
print(count..' remaining-priority tests passed')
