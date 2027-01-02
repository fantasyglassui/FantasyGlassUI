local ns={locales={}}; _G.FantasyGlassUI=ns
;(function() for l in io.lines('FantasyGlassUI_Locales/FantasyGlassUI_Locales.toc') do local f=l:gsub('%s+$','') if f:match('%.lua$') then assert(loadfile((('FantasyGlassUI_Locales/'..f):gsub('\\','/'))))() end end end)()
local n=0
for _,lang in ipairs({'deDE','frFR','esES','ruRU','ptBR','itIT','koKR','zhCN'}) do
 for _,key in ipairs({'Component artwork','Follow base','Clear component overrides','All designs','Understated designs','Decorative designs','Health and resource bars'}) do
  assert(type(ns.locales[lang][key])=='string' and ns.locales[lang][key]~='',lang..' '..key)
  n=n+1
 end
end
print(n..' DEV04 locale entries checked')
