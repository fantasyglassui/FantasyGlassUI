-- Compare recognized printf conversions in every loaded catalog. Literal percent prose is not a format.
local ns={locales={}};FantasyGlassUI=ns;(function() for l in io.lines('FantasyGlassUI_Locales/FantasyGlassUI_Locales.toc') do local f=l:gsub('%s+$','') if f:match('%.lua$') then assert(loadfile((('FantasyGlassUI_Locales/'..f):gsub('\\','/'))))() end end end)()
local function signature(s)
 local out={};local i=1
 while i<=#s do
  local p=s:find('%',i,true);if not p then break end
  if s:sub(p+1,p+1)=='%' then out[#out+1]='%%';i=p+2 else
   local f=s:sub(p):match('^%%[-+#0]*%d*%.?%d*[cdiouxXeEfgGaAqs]')
   if f then out[#out+1]=f:sub(-1);i=p+#f else i=p+1 end
  end
 end
 return table.concat(out,',')
end
local total=0
for _,code in ipairs({'deDE','frFR','esES','ruRU','ptBR','itIT','koKR','zhCN'})do
 local n=0;for k,v in pairs(ns.locales[code])do local expected=signature(k);if expected~='' then local actual=signature(v);assert(actual==expected,code..' '..k..' ['..expected..'] vs ['..actual..']');n=n+1 end end
 print('PASS format signatures',code,n);total=total+n
end
print('TOTAL formatted entries',total)
