local function read(p)local f=assert(io.open(p,'rb'));local s=f:read('*a');f:close();return s end
local function block(s,a,b)local i=assert(s:find(a,1,true));local j=assert(s:find(b,i+#a,true));return s:sub(i,j-1)end
local ns={themes={},themeOrder={},db={theme='SIG_GLACIER'},MEDIA='Media/'}
local core=read('FantasyGlassUI/Core.lua')
local function tableBlock(key)
 local i=assert(core:find(key..' = {',1,true));local j=assert(core:find('\n}',i,true))
 assert(load('local ns=...\n'..core:sub(i,j+1)))(ns)
end
tableBlock('ns.accents');tableBlock('ns.fontStyles')
assert(loadfile('FantasyGlassUI/SignatureThemes.lua'))('FantasyGlassUI',ns)
local function lum(c)
 local function q(v)return v<=.04045 and v/12.92 or ((v+.055)/1.055)^2.4 end
 return .2126*q(c[1])+.7152*q(c[2])+.0722*q(c[3])
end
local character=read('FantasyGlassUI/ThemeCharacter.lua')
assert(load('local ns=...\n'..block(character,'ns.ACCENT_PAIR = {','function ns.Accent2Color')))(ns)
local n=0
for _,key in ipairs(ns.SIGNATURE_ORDER) do
 local meta,t=ns.SignatureTheme(key),ns.themes[key]
 assert(meta.description and ns.accents[meta.secondary] and ns.fontStyles[t.font])
 assert(ns.Accent2Key(key,t.accent)==meta.secondary)
 -- Custom/class accents and existing general pairing are not forced.
 assert(ns.Accent2Key(key,'CUSTOM')==nil)
 for _,role in ipairs({'text','dim','faint','btn'}) do
  for _,ground in ipairs({'bg','plate'}) do
   assert((lum(t[role])+.05)/(lum(t[ground])+.05)>=4.5,key..' '..role..' '..ground)
   n=n+1
  end
 end
end
assert(n==120)
print('PASS 120 palette contrast pairs (4.5:1), all secondary accents and font references; custom accent fallback')
local fam,available={},{}
for _,k in ipairs({'GLASS','FANTASY','CELESTIAL','LEGACY','FAVORITE','RECENT','MOSTUSED','FORCLASS','SEASON','MINE','HIDDEN','QUIZ'})do fam[#fam+1]={k,k};available[k]=true end
local a,b=ns.SignaturePickerNav(fam,available,false),ns.SignaturePickerNav(fam,available,true)
assert(#a==5 and #b==7 and a[1]=='GLASS' and a[4]=='LEGACY')
available.FAVORITE=false;available.HIDDEN=false
assert(#ns.SignaturePickerNav(fam,available,false)==4 and #ns.SignaturePickerNav(fam,available,true)==6)
assert(ns.SignatureVisiblePick({'SIG_ASTRAL','SIG_ECLIPSE'},'SIG_ECLIPSE')=='SIG_ECLIPSE')
assert(ns.SignatureVisiblePick({'SIG_ASTRAL','SIG_ECLIPSE'},'SIG_GLACIER')=='SIG_ASTRAL')
assert(ns.SignatureVisiblePick({},'SIG_GLACIER')=='SIG_GLACIER')
local source=read('FantasyGlassUI_Options/LookPage.lua')
local buttons={};local function btn()
 local x={text={SetText=function(self,v)self.label=v end}}
 function x:SetShown(v)self.shown=v end
 function x:SetWidth(w)self.w=w end
 function x:ClearAllPoints()end
 function x:SetPoint(_,x)self.x=x end
 return x
end
for _,v in ipairs(fam)do buttons[v[1]]=btn()end
local more=btn();local picker={width=736,family='GLASS'}
local O={LabelWidth=function()return 44 end,RowWidths=function(w,room,gap)local each=math.floor((room-(#w-1)*gap)/#w);for i=1,#w do w[i]=each end;return w end}
ns.Tr=function(_,v)return v end
assert(load('local ns,picker,FAMILIES,familyShown,familyButtons,more,O=...\n'..block(source,'function picker.LayFamilies()','-- (14.0) the second row:')))(ns,picker,fam,available,buttons,more,O)
picker.LayFamilies();assert(buttons.GLASS.shown and not buttons.RECENT.shown and more.text.label=='More...' and picker.familyRight<=736)
picker.moreFamilies=true;picker.LayFamilies();assert(not buttons.GLASS.shown and buttons.RECENT.shown and more.text.label=='Back' and picker.familyRight<=736)
print('PASS curated navigation keeps secondary groups accessible and fits the existing row; selection follows visible list without applying')
local O2={}
ns.themes.OLD={style='GLASS',accent='ICE',bg={0,0,0},border={.5,.5,.5},plate={.1,.1,.1}}
ns.ThemeColors=function(_,k)local t=ns.themes[k];return {style=t.style,bg=t.bg,border=t.border,accent=ns.accents[t.accent]} end
local function tex()
 return {SetVertexColor=function()end,SetAllPoints=function()end,SetTexture=function(self,v)self.path=v end,SetTexCoord=function()end,SetShown=function(self,v)self.shown=v end,Show=function(self)self.shown=true end,Hide=function(self)self.shown=false end}
end
local swatch={tile=true,fill=tex(),top=tex(),bars={tex(),tex()},stars={tex()},Show=function()end,Hide=function()end,n=0,CreateTexture=function(self)self.n=self.n+1;return tex()end}
assert(load('local ns,O=...\n'..block(read('FantasyGlassUI_Options/Shared.lua'),'function O.ShowThemeSwatch(s, key)','-- (14.0) How wide words')))(ns,O2)
O2.ShowThemeSwatch(swatch,'OLD');assert(swatch.n==0)
O2.ShowThemeSwatch(swatch,'SIG_GLACIER');assert(swatch.n==1 and swatch.surface.shown and swatch.surface.path:find('glacier',1,true))
O2.ShowThemeSwatch(swatch,'SIG_ASTRAL');assert(swatch.n==1 and swatch.surface.path:find('astral',1,true))
O2.ShowThemeSwatch(swatch,'OLD');assert(swatch.n==1 and not swatch.surface.shown)
print('PASS lazy real-art swatches reuse one surface, restore plain legacy tile')
