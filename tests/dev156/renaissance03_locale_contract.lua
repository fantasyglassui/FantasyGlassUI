local ns={locales={}}; _G.FantasyGlassUI=ns
;(function() for l in io.lines('FantasyGlassUI_Locales/FantasyGlassUI_Locales.toc') do local f=l:gsub('%s+$','') if f:match('%.lua$') then assert(loadfile((('FantasyGlassUI_Locales/'..f):gsub('\\','/'))))() end end end)()
local count=0
for _,lang in ipairs({'deDE','frFR','esES','ruRU','ptBR','itIT','koKR','zhCN'}) do
 local n=0
 for key in io.lines('tests/dev156/renaissance03_locale_keys.txt') do
  assert(type(ns.locales[lang][key])=='string' and ns.locales[lang][key]~='',lang..' '..key)
  n=n+1
 end
 print('PASS DEV03 studio locale '..lang..' '..n);count=count+n
end
print('Total studio translations: '..count)
