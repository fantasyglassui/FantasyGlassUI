-- Isolated contract for the actual art resolver, portrait gem registry, and window geometry selector.
local function read(p) local f=assert(io.open(p,'rb')); local s=f:read('*a'); f:close(); return s end
local skin=read('FantasyGlassUI/Skin.lua')
local design,vision,contrast,strong='LEGACY',nil,false,false
local hook
local ns={db={},style='GLASS',StarcutDesignNow=function()return design end,ColorVision=function()return vision end,
 IsHighContrast=function()return contrast end,StarcutStrong=function()return strong end,OnTheme=function(_,f)hook=f end,
 CornerArt=function()return nil,'crystal'end,MaterialArt=function()return nil,'metal'end}
local function extract(a,b) local i=assert(skin:find(a,1,true));local j=assert(skin:find(b,i+1,true));return skin:sub(i,j-1) end
-- Keep the actual lexical SC_DESIGN table in scope for both functions.
local src='local ns=...\nlocal SC="Media\\\\starcut\\\\"\n'..
 extract('local SC_FAMILY =','function ns.StarcutPalette(')..
 extract('local GEM =','-- (14.0, ideas 116 and 118)')..
 extract('ns.STARCUT_CUTS =','-- The line inside the rim')
assert(load(src,'renaissance-art'))(ns)
local styles={'MINIMAL','ROYAL','CELESTIAL','OBSIDIAN','FROST','COMPETITIVE'}
local roles={'ring','ring_shine','facet_ring','bar_glow','star','map_cut_ring','gem_ring','aura_ring','bar_edge'}
local count=0
local function test(n,f)f();count=count+1;print('PASS renaissance art: '..n)end
local function eq(a,b)assert(a==b,tostring(a)..' ~= '..tostring(b))end
local function assertFile(path)
 local base='FantasyGlassUI/Media/starcut/'..path:gsub('\\','/');local f=io.open(base..'.blp','rb') or assert(io.open(base..'.tga','rb'));f:close()
end
test('all 54 design-specific texture paths resolve to shipped files',function()
 for _,d in ipairs(styles)do design=d;for _,r in ipairs(roles)do local art=ns.StarcutArt(r);eq(art,'renaissance\\'..d:lower()..'\\'..r);assertFile(art)end end
end)
test('legacy and unknown choices preserve original paths',function()
 for _,d in ipairs({'LEGACY','unknown'})do design=d;for _,r in ipairs(roles)do eq(ns.StarcutArt(r,r=='ring_shine' and 'ring_bevel' or nil),r=='ring_shine' and 'ring_bevel' or (r=='aura_ring' and 'facet_ring' or r))end end
 design='ROYAL';eq(ns.StarcutArt('bar_mask'),'bar_mask');eq(ns.StarcutArt('facet'),'facet');eq(ns.StarcutArt('diamond'),'diamond')
end)
test('accessible modes do not select decorative new texture treatments',function()
 design='ROYAL';vision='none';eq(ns.StarcutArt('ring'),'ring');vision='redgreen';eq(ns.StarcutArt('star'),'star');vision=nil
 contrast=true;eq(ns.StarcutArt('ring_shine','ring_bevel'),'ring_bevel');contrast=false
 strong=true;eq(ns.StarcutArt('bar_glow'),'bar_glow');strong=false;eq(ns.StarcutArt('ring'),'renaissance\\royal\\ring')
end)
local function tex()return {SetTexture=function(self,x)self.file=x end,SetTexCoord=function(self,...)self.coords={...}end}end
test('portrait gems switch custom files and restore original atlas coordinates',function()
 design='LEGACY';local p,o=tex(),tex();ns.SetGem(p,true);ns.SetGem(o);local legacy=p.file;local coords=p.coords;eq(legacy,o.file);assert(coords[1]~=0)
 for _,d in ipairs(styles)do design=d;ns.RefreshStarcutPortraitGems();eq(p.file,'Media\\starcut\\renaissance\\'..d:lower()..'\\star');eq(p.coords[1],0);eq(p.coords[2],1);eq(o.file,legacy);eq(o.coords[1],coords[1])end
 vision='none';hook();eq(p.file,legacy);eq(p.coords[1],coords[1]);vision=nil;design='ROYAL';hook();assert(p.file~=legacy)
 design='LEGACY';ns.RefreshStarcutPortraitGems();eq(p.file,legacy);for i=1,4 do eq(p.coords[i],coords[i])end
end)
test('design window geometry resolves only existing cut textures at all sizes',function()
 for _,d in ipairs(styles)do design=d;for _,base in ipairs({6,9,12,15,18})do for _,size in ipairs({100,300,600})do
  for _,kind in ipairs({'window','tip'})do local shape,depth=ns.StarcutCutLook('FANTASY',kind,size,size,base);for _,part in ipairs({'mask','edge','bevel','inner'})do assertFile('cut\\'..shape..depth..'_'..part)end end
 end end end
 design='LEGACY';local shape,depth=ns.StarcutCutLook('FANTASY','window',300,300,12);eq(shape,'notch');eq(depth,16)
 design='MINIMAL';shape,depth=ns.StarcutCutLook('FANTASY','window',300,300,12);eq(shape,'chamfer');eq(depth,8)
 design='CELESTIAL';shape,depth=ns.StarcutCutLook('FANTASY','window',300,300,12);eq(shape,'soft');eq(depth,12)
 contrast=true;shape,depth=ns.StarcutCutLook('FANTASY','window',300,300,12);eq(shape,'notch');eq(depth,16);contrast=false
end)
print(count..' renaissance artwork contract tests passed')
