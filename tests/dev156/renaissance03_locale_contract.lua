local ns={locales={}}; _G.FantasyGlassUI=ns
assert(loadfile('FantasyGlassUI_Locales/Locales.lua'))()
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
