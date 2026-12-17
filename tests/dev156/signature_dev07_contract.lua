local function read(p)local f=assert(io.open(p,'rb'));local s=f:read('*a');f:close();return s end
local function block(s,a,b)local i=assert(s:find(a,1,true));local j=assert(s:find(b,i+#a,true));return s:sub(i,j-1)end
local ns={themes={},themeOrder={},db={theme='SIG_ASTRAL'},MEDIA='Media/'}
assert(loadfile('FantasyGlassUI/SignatureThemes.lua'))('FantasyGlassUI',ns)
for _,key in ipairs(ns.SIGNATURE_ORDER) do
 ns.db.theme=key
 for _,mode in ipairs({'BALANCED','MINIMAL','ORNATE','MANUAL'}) do
  ns.db.signatureArtMode=mode;assert(ns.SignatureQuiet('portraits')==(mode=='BALANCED' or mode=='MINIMAL'))
 end
end
ns.db.signatureArtMode='BALANCED'
ns.StarcutComponentOverride=function(part)return part=='bars' and 'LEGACY' or nil end
assert(not ns.SignatureQuiet('bars') and ns.SignatureQuiet('portraits'))
ns.StarcutComponentOverride=nil
for _,f in ipairs({'ColorVision','IsHighContrast','StarcutStrong'}) do ns[f]=function()return true end;assert(not ns.SignatureQuiet('portraits'));ns[f]=nil end
ns.db.theme='LEGACY';assert(not ns.SignatureQuiet('windows'))
print('PASS all 15 quiet-mode policies, legacy, overrides and accessibility')
ns.db.theme='SIG_GLACIER';ns.STARCUT_COMPONENTS={'bars','windows'}
ns.StarcutComponentOverride=function()return nil end
local inherited=ns.SignatureArtIdentity()
ns.StarcutComponentOverride=function(part)return part=='bars' and 'FROST' or nil end
assert(ns.SignatureArtIdentity()~=inherited)
ns.StarcutComponentOverride=function()return nil end;assert(ns.SignatureArtIdentity()==inherited)
ns.StarcutComponentOverride=nil;ns.db.theme='LEGACY'
print('PASS same-design explicit override invalidates authored-art cache')
local themes,styles={},{}
function ns:OnTheme(f)themes[#themes+1]=f end
function ns:OnFrameStyle(f)styles[#styles+1]=f end
function ns:Paint()end
local enabled=true
ns.StarcutOn=function()return enabled end
ns.StarcutPart=function(k)return ns.db[k]~=false end
local skin=read('FantasyGlassUI/Skin.lua')
assert(load('local ns=...\n'..block(skin,'do\nlocal signatureBoundArt','function ns:ApplyFrameStyle()')))(ns)
local function refresh(hooks)for _,f in ipairs(hooks) do f() end end
local function tex()
 return {n=0,shown=true,SetTexture=function(t,p)t.file=p;t.n=t.n+1 end,SetPoint=function()end,SetHeight=function()end,IsShown=function(t)return t.shown end,SetShown=function(t,on)t.shown=on end}
end
local t=tex();t.file='native';ns:SignatureBindArt(t,'control_ring','bars','native');assert(t.file=='native' and t.n==0)
ns.db.theme='SIG_ASTRAL';refresh(themes);assert(t.file:find('astral',1,true));local count=t.n
refresh(styles);refresh(themes);assert(t.n==count)
ns.db.theme='SIG_NEBULA';refresh(styles);assert(t.n==count+1 and t.file:find('nebula',1,true))
ns.StarcutComponentOverride=function(part)return part=='bars' and 'ROYAL' or nil end;refresh(styles);assert(t.file=='native')
ns.StarcutComponentOverride=nil
ns.db.signatureArtMode='MANUAL';refresh(themes);assert(t.file=='native')
print('PASS marker and plate texture binding: existing handles, no repeated writes, original fallback')
local header={made=0,CreateTexture=function(h)h.made=h.made+1;h.tex=tex();return h.tex end}
ns:SignatureMeterHeader(header);assert(header.made==0)
ns.db.signatureArtMode='BALANCED';refresh(themes);assert(header.made==1 and header.tex.shown)
count=header.tex.n;refresh(styles);ns:SignatureMeterHeader(header);assert(header.made==1 and header.tex.n==count)
ns.db.starcutBars=false;refresh(styles);assert(not header.tex.shown)
ns.db.starcutBars=true;refresh(styles);assert(header.tex.shown)
enabled=false;refresh(styles);assert(not header.tex.shown)
enabled=true;ns.ThemeDetailsOn=function()return false end;refresh(themes);assert(not header.tex.shown)
ns.ThemeDetailsOn=nil;refresh(themes);assert(header.tex.shown)
ns.db.theme='LEGACY';refresh(themes);assert(not header.tex.shown and header.made==1)
print('PASS lazy meter line, details and bar switch, exactly one texture, legacy hidden')
local bind=assert(load('local ns=...\n'..block(skin,'local signatureDividers =','-- A jewelled divider line,')..'\nreturn function(t,f)signatureDividers[t]=f;SignatureDivider(t,f)end'))(ns)
local d=tex();d.suiStar=tex();ns.db.theme='SIG_ASTRAL';bind(d,'native');assert(not d.suiStar.shown and d.scDividerOwnMotif)
ns.db.signatureArtMode='MANUAL';ns.RefreshSignatureDividers();assert(d.suiStar.shown and not d.scDividerOwnMotif)
d.shown=false;ns.RefreshSignatureDividers();assert(not d.suiStar.shown)
ns.db.signatureArtMode='ORNATE';d.shown=true;ns.RefreshSignatureDividers();assert(not d.suiStar.shown)
print('PASS celestial divider single motif, manual restore and hidden parent')
local uf=read('FantasyGlassUI/UnitFrames.lua')
assert(uf:find('not restrained or ns.db.starcutOrnaments',1,true))
assert(uf:find('not quiet and not restrained and ns.StarcutConstellation()',1,true))
assert(skin:find('not (ns.SignatureQuiet and ns.SignatureQuiet("windows"))',1,true))
assert(read('FantasyGlassUI/Nameplates.lua'):find('ns:SignatureBindArt(m.raidRing',1,true))
assert(read('FantasyGlassUI/StarcutControls.lua'):find('scope == "minimap" and "minimap" or "windows"',1,true))
print('PASS portrait, window, nameplate and header call-site guards')
