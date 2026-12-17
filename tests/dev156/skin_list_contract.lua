-- Execute the actual list-update block with a fixture that discovers a new target.
local f=assert(io.open('FantasyGlassUI/Skin.lua','r'));local s=f:read('*a');f:close()
local start=assert(s:find('do\n    -- A row is styled once',1,true));local finish=assert(s:find('\nfunction ns:AutoSkin',start,true))
local block=s:sub(start,finish-1)
local lists,ns,callback,seen={}, {},nil,{}
local function target(id)
 local t={row={id=id}};t.IsVisible=function()return true end;t.GetNumChildren=function()return 1 end;t.GetChildren=function()return t.row end;return t
end
local a,b=target('a'),target('b')
function ns:ScopedEvery(_,_,fn)return function()callback=fn;return true end,function()callback=nil;return true end end
local env=setmetatable({lists=lists,ns=ns,CreateFrame=function()return {SetScript=function(_,_,fn)callback=fn end}end,StyleRow=function(row)seen[#seen+1]=row.id;row.suiRow=true;if row.id=='a' then lists[b]=true end end},{__index=_G})
assert(load(block,'skin-list-contract','t',env))();assert(not callback);ns:WatchStyledList(a);assert(callback);callback(nil,.5);assert(#seen==1 and seen[1]=='a');callback(nil,.5);assert(#seen==2 and seen[2]=='b');callback(nil,.5);assert(#seen==2);print('skin list snapshot contract passed')

-- Same-count replacement and reparented rows must be detected, but old rows stay styled.
a.row={id='replacement'};callback(nil,.5);assert(#seen==3 and seen[3]=='replacement');callback(nil,.5);assert(#seen==3);print('skin list equal-count replacement contract passed')
