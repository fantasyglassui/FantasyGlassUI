local function read(p)local f=assert(io.open(p,"rb"));local s=f:read("*a");f:close();return s end
local function block(s,a,b)local i=assert(s:find(a,1,true));local j=assert(s:find(b,i+#a,true));return s:sub(i,j-1)end
local function eq(a,b)assert(a==b,tostring(a).." != "..tostring(b))end
local ns={themes={},themeOrder={},db={theme='SIG_GLACIER'},MEDIA='Media/'}
assert(loadfile('FantasyGlassUI/SignatureThemes.lua'))('FantasyGlassUI',ns)
-- Run the actual meter color helpers with an independently simulated paint registry.
local paint={}
local palette={accent=.3,good=.2,warn=.7,bad=.9}
function ns:Paint(b,m,role)paint[b]=role;b[m](b,palette.accent,0,0)end
function ns:Unpaint(b,m)paint[b]=nil end
function ns:Signal(role)return palette[role],0,0 end
function ns:ClassRGB(class)if class=='MAGE' then return .4,.6,.8 end end
local function bar()return {inUse=true,SetStatusBarColor=function(self,r,g,b)self.color={r,g,b} end}end
local function repaint()for b in pairs(paint)do b:SetStatusBarColor(palette.accent,0,0)end end
local damage=assert(load('local ns=...\n'..block(read('FantasyGlassUI/DamageMeter.lua'),'    local function Color(bar, classFile)','    local function ShowThreat')..'\nreturn Color'))(ns)
local d=bar();damage(d,nil);eq(paint[d],'@accent')
damage(d,'MAGE');assert(not paint[d]);palette.accent=.8;repaint();eq(d.color[1],.4);eq(d.color[3],.8)
damage(d,nil);eq(paint[d],'@accent');palette.accent=.1;repaint();eq(d.color[1],.1)
print('PASS pooled damage row restores class color ownership across accent repaint and reuse')
local threat,refresh=assert(load('local ns=...\n'..block(read('FantasyGlassUI/ThreatMeter.lua'),'local function PaintThreatRow','ns:NewModule("threatMeter"')..'\nreturn PaintThreatRow,RefreshThreatColors'))(ns)
local t=bar();threat(t,'@accent');assert(paint[t]);threat(t,'bad');assert(not paint[t]);repaint();eq(t.color[1],.9)
palette.bad=.6;refresh({t});eq(t.color[1],.6)
threat(t,'warn');refresh({t});eq(t.color[1],.7)
threat(t,'good');t.inUse=false;palette.good=.5;refresh({t});eq(t.color[1],.2)
threat(t,'@accent');palette.accent=.9;repaint();eq(t.color[1],.9)
assert(read('FantasyGlassUI/ThreatMeter.lua'):find('RefreshThreatColors(f.rows)',1,true))
print('PASS semantic threat colors survive repaint and update with accessible palette; hidden rows skipped')
local hooks={}
function ns:OnTheme(f)hooks[#hooks+1]=f end
function ns:OnFrameStyle(f)end
ns.StarcutOn=function()return true end
ns.StarcutPart=function()return true end
function ns:Paint()end
local skin=read('FantasyGlassUI/Skin.lua')
assert(load('local ns=...\n'..block(skin,'do\nlocal signatureBoundArt','function ns:ApplyFrameStyle()')))(ns)
local function tex()
 return {n=0,shown=true,SetTexture=function(t,p)t.file=p;t.n=t.n+1 end,SetPoint=function()end,SetHeight=function()end,IsShown=function(t)return t.shown end,SetShown=function(t,on)t.shown=on end}
end
local h={made=0,CreateTexture=function(self)self.made=self.made+1;self.tex=tex();return self.tex end}
ns:SignatureMeterHeader(h);eq(h.made,1);assert(h.tex.shown)
local detail=read('FantasyGlassUI/ThemeCharacter.lua')
assert(load('local ns=...;local details,gradTex={},{}\n'..block(detail,'function ns:ApplyThemeDetails()','ns:OnTheme(function() ns:ApplyThemeDetails() end)')))(ns)
ns.ThemeDetailsOn=function()return false end;ns:ApplyThemeDetails();assert(not h.tex.shown)
ns.ThemeDetailsOn=function()return true end;ns:ApplyThemeDetails();assert(h.tex.shown);eq(h.made,1)
print('PASS direct Theme Details toggle hides and restores existing damage header without full repaint')
local slots={}
for i=1,40 do local t=tex();t.file='native';slots[i]=t;ns:SignatureBindArt(t,'control_ring','bars','native') end
local resolver=ns.SignatureTexturePath;local calls=0
ns.SignatureTexturePath=function(...)calls=calls+1;return resolver(...)end
ns.db.theme='SIG_NEBULA';hooks[1]();eq(calls,1)
for _,t in ipairs(slots)do eq(t.n,2);assert(t.file:find('nebula',1,true))end
calls=0;hooks[1]();eq(calls,1);for _,t in ipairs(slots)do eq(t.n,2)end
ns.db.theme='LEGACY';calls=0;hooks[1]();eq(calls,1);for _,t in ipairs(slots)do eq(t.file,'native')end
print('PASS pooled nameplate art resolves once per role/component, no redundant texture writes, legacy fallback')
local init=assert(load('local ns=...\n'..block(skin,'local signatureDividers =','-- A jewelled divider line,')..'\nreturn function(t,f)signatureDividers[t]=f;SignatureDivider(t,f)end'))(ns)
local animated=0;ns.SkyBreathe=function()animated=animated+1 end
local divider=tex();divider.suiStar=tex();ns.db.theme='SIG_ASTRAL';init(divider,'native');eq(animated,0);assert(not divider.suiStar.shown)
ns.db.signatureArtMode='MANUAL';divider.shown=false;ns.RefreshSignatureDividers();eq(animated,0)
divider.shown=true;ns.RefreshSignatureDividers();eq(animated,1);assert(divider.suiStar.shown)
ns.RefreshSignatureDividers();eq(animated,1)
ns.db.signatureArtMode='BALANCED';ns.RefreshSignatureDividers();assert(not divider.suiStar.shown)
ns.db.signatureArtMode='MANUAL';ns.RefreshSignatureDividers();eq(animated,1);assert(divider.suiStar.shown)
print('PASS authored divider never starts legacy breathing; fallback starts only when shown and only once')
