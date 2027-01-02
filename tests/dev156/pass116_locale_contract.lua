-- Exercises actual language and formatting services without the game client.
local function read(path) local f=assert(io.open(path,'r'));local s=f:read('*a');f:close();return s end
local ns={root={},IsSecret=function()return false end,AddonLoadClock=function()return 0 end,GameGlobal=function(k,v)_G[k]=v end}
_G.FantasyGlassUI=ns
local loads=0; ns.TryLoadAddon=function()loads=loads+1;(function() for l in io.lines('FantasyGlassUI_Locales/FantasyGlassUI_Locales.toc') do local f=l:gsub('%s+$','') if f:match('%.lua$') then assert(loadfile((('FantasyGlassUI_Locales/'..f):gsub('\\','/'))))() end end end)();return true,'OK'end
local code='enUS';GetLocale=function()return code end
local skin=read('FantasyGlassUI/Skin.lua');local a=assert(skin:find('ns.locales = {}',1,true));local b=assert(skin:find('-- Looks (12.3)',a,true));assert(load('local ns=...\n'..skin:sub(a,b-1)))(ns)
local core=read('FantasyGlassUI/Core.lua');a=assert(core:find('function ns:Print(msg, ...)',1,true));b=assert(core:find('-- Settings live in named profiles',a,true));assert(load('local ns=...;local format=string.format\n'..core:sub(a,b-1)))(ns)
local last;ns.PrintRaw=function(_,v)last=v end
BINDING_NAME_FANTASYGLASSUI_OPTIONS='Open options'
assert(ns:LoadLocale()=='enUS' and loads==0);print('PASS English keeps locale addon unloaded')
local keys={};for k in io.lines('tests/dev156/pass116_locale_keys.txt')do keys[#keys+1]=k end
for _,lang in ipairs({'deDE','frFR','esES','ruRU','ptBR','itIT','koKR','zhCN'})do
 assert(ns:SetLanguage(lang));local t=assert(ns.locales[lang]);local n=0;for k,v in pairs(t)do assert(type(k)=='string' and type(v)=='string');n=n+1 end
 for _,k in ipairs(keys)do assert(type(t[k])=='string' and t[k]~='',lang..' missing '..k);assert(ns:Tr(k)==t[k]);if k:sub(-1)==' 'then assert(t[k]:sub(-1)==' ',lang..' prefix '..k)end end
 assert(BINDING_NAME_FANTASYGLASSUI_OPTIONS==ns:Tr('Open options'));print('PASS catalog',lang,#keys,n)
end
assert(loads==1);assert(ns.locales.esMX==ns.locales.esES and ns.locales.ptPT==ns.locales.ptBR);print('PASS regional aliases share base catalogs')
ns:Print('Sell %d for %s',3,'4g');assert(last=='出售 3 件，获得 4g',last);print('PASS Chinese sell formatting')
ns.L['Test %d']='invalid %q %d';ns:Print('Test %d',7);assert(last=='Test 7',last);print('PASS English format fallback')
assert(ns:SetLanguage('enUS'));assert(BINDING_NAME_FANTASYGLASSUI_OPTIONS=='Open options');assert(ns:Tr('Missing label')=='Missing label');print('PASS English restores binding and text')
assert(ns:SetLanguage('auto'));code='esMX';ns:LoadLocale();assert(ns:Tr('Open options')==ns.locales.esES['Open options']);code='ptPT';ns:LoadLocale();assert(ns:Tr('Open options')==ns.locales.ptBR['Open options']);print('PASS automatic regional language selection')
code='zhTW';ns:LoadLocale();assert(BINDING_NAME_FANTASYGLASSUI_OPTIONS=='Open options');print('PASS unsupported locale falls back')
code='ruRU';ns:LoadLocale();local t=assert(ns.pluralRussian);local n=0;for one,forms in pairs(t)do assert(ns:TrN(1,one,one)==forms[1]);assert(ns:TrN(2,one,one)==forms[2]);assert(ns:TrN(5,one,one)==forms[3]);assert(ns:TrN(11,one,one)==forms[3]);assert(ns:TrN(21,one,one)==forms[1]);n=n+1 end;print('PASS Russian plurals',n)
assert(ns:TrimLocales()>0);assert(ns.locales.ruRU and not ns.locales.deDE);ns:SetLanguage('deDE');assert(BINDING_NAME_FANTASYGLASSUI_OPTIONS=='Open options');print('PASS trim and pending reload fallback')
