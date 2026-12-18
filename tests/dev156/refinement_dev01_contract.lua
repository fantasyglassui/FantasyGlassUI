local function read(p)local f=assert(io.open(p,'rb'));local s=f:read('*a');f:close();return s end
local function block(s,a,b)local i=assert(s:find(a,1,true));local j=assert(s:find(b,i+#a,true));return s:sub(i,j-1)end
local function eq(a,b)assert(a==b,tostring(a)..' != '..tostring(b))end
strlower=string.lower
local ns={indexingTab='settings',Tr=function(_,s)return s end,FeatureHidden=function(_,k)return k=='optional' end}
assert(load('local ns=...\n'..block(read('FantasyGlassUI/MoveMode.lua'),'ns.optionIndex = {}','-- The clock')))(ns)
ns:IndexOption('Damage meter details',{key='details'},'statistics')
ns:IndexOption('Damage meter',{key='damageMeter'},'combat data')
ns:IndexOption('Threat meter',{key='threatMeter'},'aggro percentage')
ns:IndexOption('Hidden pack',{key='optional'},'combat data')
ns:IndexOption('Damage meter',{key='damageMeter'},'combat data')
eq(ns:SearchOptions('damage meter')[1].frame.key,'damageMeter')
eq(ns:SearchOptions('meter threat')[1].frame.key,'threatMeter')
eq(ns:SearchOptions('percentage aggro')[1].frame.key,'threatMeter')
eq(#ns:SearchOptions('combat data'),1)
eq(#ns:SearchOptions('damage meter',1),1);eq(#ns:SearchOptions('damage meter',0),0)
for i=1,1000 do ns:IndexOption('A search result '..i,{},'common') end
eq(#ns:SearchOptions('common',7),7)
print('PASS exact and reordered-word search, registered descriptions, hidden packs, deduplication and bounded results')
local cfg=read('FantasyGlassUI_Options/Config.lua')
local O={NeedReload=function()end,NoteChange=function()end,RefreshAll=function()end}
local resets,hidden=0,0
ns.settingRows={shared={reset=function()resets=resets+1;return true end},optional={reset=function()hidden=hidden+1;return true end}}
ns.defaults={};ns.db={};ns.featureInstant={}
assert(load('local ns,O=...\n'..block(cfg,'function O.ResetCategory(cat)','-- Undo last change')))(ns,O)
eq(O.ResetCategory({sections={{rows={'shared','optional'}},{rows={'shared'}}}}),1)
eq(resets,1);eq(hidden,0)
assert(cfg:find('if section then O.Open(section.id) end',1,true))
assert(cfg:find('programmaticSearch=true;searchBox:SetText',1,true))
print('PASS duplicate reset and unavailable pack protection; direct Home navigation and search guards')
local tracker=read('FantasyGlassUI/Tracker.lua')
local f={scripts={},changes=0,SetScript=function(self,k,v)self.scripts[k]=v;self.changes=self.changes+1 end}
local updates,restores=0,0
local fail=false
ns.Guard=function(_,_,fn)return fn end;ns.Print=function()end;ns.OnTheme=function(_,fn)ns.themeHook=fn end
local mark=assert(load('local ns,f,Update,Restore=...;local MarkDirty\n'..block(tracker,'    -- Coalesce event bursts','    -- Hide Blizzard')..'\nreturn MarkDirty'))(ns,f,function()updates=updates+1;if fail then error('failure') end end,function()restores=restores+1 end)
assert(f.scripts.OnUpdate);mark();mark();eq(f.changes,2)
f.scripts.OnUpdate(f,.1);eq(updates,0)
f.scripts.OnUpdate(f,.15);eq(updates,1);assert(not f.scripts.OnUpdate)
-- Simulated 10 seconds at 60 fps: zero per-frame tracker callbacks while clean.
local calls=0;for i=1,600 do if f.scripts.OnUpdate then calls=calls+1;f.scripts.OnUpdate(f,1/60) end end
eq(calls,0)
ns.themeHook();f.scripts.OnUpdate(f,.25);eq(updates,2);assert(not f.scripts.OnUpdate)
fail=true;mark();f.scripts.OnUpdate(f,.25);eq(restores,1);assert(not f.scripts.OnUpdate);mark();assert(not f.scripts.OnUpdate)
print('PASS tracker event coalescing, 600 idle frames -> 0 tracker callbacks, theme redraw and failure fallback')
local plates,lit={},{}
local apiCalls,checks,scans=0,0,0
C_NamePlate={GetNamePlateForUnit=function()apiCalls=apiCalls+1;return {} end}
assert(load('local ns,plates,lit,Check,Selection=...\n'..block(read('FantasyGlassUI/Nameplates.lua'),'    local sweep = 0','    ns:Every(0.3, "Nameplate selection"')))(ns,plates,lit,function()checks=checks+1 end,function()scans=scans+1 end)
for i=1,100 do ns.PlateSelectionTick() end
eq(apiCalls,0);eq(scans,0)
local uf={};plates[uf]=false;lit[uf]=true
for i=1,10 do ns.PlateSelectionTick() end
eq(apiCalls,9);eq(checks,9);eq(scans,1)
print('PASS 100 empty nameplate ticks -> 0 API queries; occupied scan cadence preserved')
local look=read('FantasyGlassUI_Options/LookPage.lua')
local draw=assert(load('local ns,X,key=...\n'..block(look,'        local faceted = ns.StarcutOn()','        X.slotEdge:SetVertexColor')) )
local function tex()return {SetTexture=function(t,v)t.file=v end}end
ns.MEDIA='Media/';ns.FLAT='flat';ns.StarcutOn=function()return true end;ns.StarcutPart=function()return true end
ns.StarcutDesignNow=function()return 'ROYAL' end;ns.StarcutArt=function(_,_,design)return design..'/facet_ring' end
ns.SignatureTexturePath=function()return nil end
local x={slot=tex(),slotEdge=tex()};draw(ns,x,'LEGACY');assert(x.slot.file:find('facet',1,true));assert(x.slotEdge.file:find('ROYAL',1,true))
ns.BagFacetForce=function()return false end;draw(ns,x,'LEGACY');eq(x.slot.file,'flat');eq(x.slotEdge.file,'flat')
ns.BagFacetForce=function()return true end;ns.SignatureTexturePath=function()return 'signature-slot' end;draw(ns,x,'SIG_GLACIER');assert(x.slotEdge.file:find('signature-slot',1,true))
print('PASS theme bag preview honors manual/legacy fallback, forced square and Signature gem artwork')
