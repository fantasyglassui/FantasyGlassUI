-- Optional-provider contract tests against actual source slices, not installed third-party addons.
local function read(path) local f=assert(io.open(path,'r'));local s=f:read('*a');f:close();return s end
local function slice(path,first,last) local s=read(path);local a=assert(s:find(first,1,true));local b=assert(s:find(last,a,true));return s:sub(a,b-1) end
local secret={};local ns={db={otherAddonPrices=true},IsSecret=function(_,v)return rawequal(v,secret)end}
local function eq(a,b)assert(a==b,tostring(a)..' ~= '..tostring(b))end
local function test(name,f)f();print('PASS provider: '..name)end
assert(load('local ns=...;local Secret=function(v)return ns:IsSecret(v)end\n'..slice('FantasyGlassUI/Prices.lua','local function AddOnLoaded(name)','-- A price seen while browsing')))(ns)
local loaded,asked={},0
C_AddOns={IsAddOnLoaded=function(name)return loaded[name]end}
Auctionator={API={v1={GetAuctionPriceByItemID=function(name,id)eq(name,'FantasyGlassUI');eq(id,42);asked=asked+1;return 123.9 end}}}
TSM_API={GetCustomPriceValue=function(kind,item)eq(kind,'DBMarket');eq(item,'i:42');asked=asked+1;return 456 end}
test('unloaded price providers not queried',function()eq(ns.OtherAddonPrice(42),nil);eq(asked,0)end)
loaded.Auctionator=true;loaded.TradeSkillMaster=true
test('valid provider selection and price normalization',function()local p,s=ns.OtherAddonPrice(42);eq(p,123);eq(s,'Auctionator');ns.PriceSourceOf=function()return 'TSM'end;p,s=ns.OtherAddonPrice(42);eq(p,456);eq(s,'TSM');ns.PriceSourceOf=nil end)
test('throwing, restricted and malformed provider fallback',function()local original=Auctionator.API.v1.GetAuctionPriceByItemID;for _,f in ipairs({function()error('provider unavailable')end,function()return secret end,function()return math.huge end,function()return -10 end,function()return '123'end})do Auctionator.API.v1.GetAuctionPriceByItemID=f;local p,s=ns.OtherAddonPrice(42);eq(p,456);eq(s,'TSM')end;Auctionator.API.v1.GetAuctionPriceByItemID=original;ns.PriceSourceOf=function()return secret end;eq(ns.OtherAddonPrice(42),123);ns.PriceSourceOf=nil end)
test('price lookup rejects invalid inputs and disabled preference',function()local a=asked;for _,id in ipairs({secret,0,-1,42.5,math.huge,'42'})do eq(ns.OtherAddonPrice(id),nil)end;ns.db.otherAddonPrices=false;eq(ns.OtherAddonPrice(42),nil);eq(asked,a);ns.db.otherAddonPrices=true end)
local detect,clear,set=assert(load('local ns=...\n'..slice('FantasyGlassUI/Guide.lua','local tomUid, tomOwner, tomRemove','local pointed, legMap')..'\nreturn TomTomAddon,TomTomClear,TomTomSet'))(ns)
local uid={};local fail=false;local removals=0
local original={AddWaypoint=function(_,map,x,y,options)eq(map,1);eq(x,.25);eq(y,.5);eq(options.persistent,false);return uid end,RemoveWaypoint=function(self,id)eq(self,original);eq(id,uid);removals=removals+1;if fail then return false end end}
-- Lua local initializer cannot reference its own local; set closure after construction.
original.RemoveWaypoint=function(self,id)eq(self,original);eq(id,uid);removals=removals+1;if fail then return false end end
TomTom=nil
test('TomTom absent, preference disabled and malformed methods',function()eq(detect(),nil);TomTom=original;eq(detect(),original);ns.db.plannerTomTom=false;eq(detect(),nil);ns.db.plannerTomTom=true;TomTom=setmetatable({},{__index=function()error('unavailable')end});eq(detect(),nil);TomTom=original end)
test('TomTom validates coordinates and opaque return values',function()assert(not set(original,1.5,25,50,'name'));assert(not set(original,1,101,50,'name'));assert(not set(original,1,secret,50,'name'));local f=original.AddWaypoint;original.AddWaypoint=function()return secret end;assert(not set(original,1,25,50,'name'));original.AddWaypoint=f end)
test('TomTom owner replacement and failed cleanup',function()assert(set(original,1,25,50,'name'));TomTom={AddWaypoint=function()error('wrong owner')end,RemoveWaypoint=function()error('wrong owner')end};fail=true;assert(not clear());assert(not set(TomTom,1,25,50,'name'));fail=false;assert(clear());eq(removals,2);assert(clear());TomTom=original end)
local login,printed
ns.MEDIA='media/';ns.FONT='default font';ns.TITLEFONT='default title';ns.BAR='default bar';ns.FONTFLAGS='OUTLINE';ns.db.sharedFont='Example';ns.db.sharedBar='Example'
ns.Print=function(_,...)printed={...}end;ns.PrintRaw=function(_,v)printed=v end;ns.Tr=function(_,v)return v end;ns.Trim=function(v)return v end;ns.Guard=function(_,_,f)return f end
CreateFrame=function()return{RegisterEvent=function()end,SetScript=function(_,_,f)login=f end}end
assert(load('local ns=...;local Secret=function(v)return ns:IsSecret(v)end\n'..slice('FantasyGlassUI/System.lua','local function MediaMethod(lib, key)','-- Mute sounds:')))(ns)
local lib={Fetch=function(_,kind,name)eq(name,'Example');return kind..'/example'end,List=function()return {'Example'}end,Register=function()end}
local function enable(v)LibStub=function()return v end end
test('optional shared media unavailable or throws safely',function()LibStub=nil;assert(not ns:ApplySharedMedia());LibStub=function()error('missing')end;assert(not ns:ApplySharedMedia());enable(secret);assert(not ns:ApplySharedMedia());enable(setmetatable({},{__index=function()error('bad provider')end}));assert(not ns:ApplySharedMedia());eq(ns.FONT,'default font');eq(ns.BAR,'default bar')end)
test('shared media valid path and list selection',function()enable(lib);assert(ns:ApplySharedMedia());eq(ns.FONT,'font/example');eq(ns.BAR,'statusbar/example');assert(ns:MediaCommand('font','example'));eq(ns.db.sharedFont,'Example');assert(ns:MediaCommand('list',''));assert(login);login()end)
test('shared media rejects restricted/empty paths and malformed names',function()lib.Fetch=function()return secret end;assert(not ns:ApplySharedMedia());lib.Fetch=function()return ''end;assert(not ns:ApplySharedMedia());eq(ns.FONT,'font/example');lib.List=function()return {'Example',secret}end;assert(ns:MediaCommand('list',''));eq(printed,'Bar textures: -');assert(not ns:MediaCommand('font','example'));eq(ns.db.sharedFont,'Example');lib.List=function()return setmetatable({},{__index=function()error('bad list')end})end;assert(ns:MediaCommand('list',''));eq(printed,'Bar textures: -')end)
