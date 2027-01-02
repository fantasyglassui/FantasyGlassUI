-- (17.0 in Fantasy Glass UI) The seams between the 16.x core and the 17.0 build: what each side hands the other.
local n=0
local function test(name,fn) fn(); n=n+1; print('PASS integration17: '..name) end
local function read(p) local f=assert(io.open(p)); local s=f:read('*a'); f:close(); return s end

-- a frame that answers every method, and remembers whether it is shown
local function Mock()
 local f={shown=true}
 return setmetatable(f,{__index=function(_,k)
  if k=='Show' then return function(self) self.shown=true end end
  if k=='Hide' then return function(self) self.shown=false end end
  if k=='IsShown' then return function(self) return self.shown end end
  if k=='GetFrameLevel' then return function() return 1 end end
  if k=='CreateTexture' or k=='CreateFontString' then return function() return Mock() end end
  return function() end
 end})
end

test('17.0 checks its own Options and Locales folders, and the packs by their names',function()
 local asked={}
 _G.C_AddOns={GetAddOnMetadata=function(name) asked[#asked+1]=name; return '16.2.1' end}
 local F={version='16.2.1',client={method=function(t,k) return t[k] end,get=function(fn,...) return fn(...) end}}
 _G.FantasyGlassUI17=F
 assert(loadfile('FantasyGlassUI/Remastered/Integration/Providers.lua'))('FantasyGlassUI',F)
 F.providers.status('Options'); F.providers.status('Locales'); F.providers.status('Planner')
 assert(asked[1]=='FantasyGlassUI_Options' and asked[2]=='FantasyGlassUI_Locales' and asked[3]=='FantasyGlassUI_Planner')
 _G.C_AddOns=nil; _G.FantasyGlassUI17=nil
end)

test('/fgui17 help shows the one list the core keeps, with 17.0 first',function()
 local got
 _G.SlashCmdList={FANTASYGLASSUI=function(m) got=m end}
 _G.FantasyGlassUI17=nil
 assert(loadfile('FantasyGlassUI/Remastered/Bootstrap/Start.lua'))('FantasyGlassUI',{})
 local F=_G.FantasyGlassUI17   -- (three core folders: Start.lua makes 17.0's own table)
 F.dispatch('help bags')
 assert(got=='help bags')
 got=nil; F.command=function(cmd) return 'ran '..cmd end
 local said; F.say=function(s) said=s end
 F.dispatch('units'); assert(got==nil and said=='ran units')
 _G.SlashCmdList=nil; _G.FantasyGlassUI17=nil
end)

test('16.x\'s buff row stands aside while 17.0\'s aura strip shows your buffs; the debuff row stays',function()
 local ns={db={},theme={},hidden=Mock()}
 local modules={}
 function ns:NewModule(key,fn) modules[key]=fn end
 function ns:Guard(_,fn) return fn end
 function ns:Every() end
 function ns:NewText() return Mock() end
 function ns:AddBorder(f) rawset(f,"suiBorder",Mock()) end
 function ns:RegisterMovable() end
 function ns:Silence() end
 function ns:Paint() end
 function ns:IsSecret() return false end
 function ns:DebuffColor() return 1,0,0 end
 function ns:DispelLetter() return '' end
 function ns.UpdateAuraCooldown() end
 ns.WeaponEnchantInfo=function() return nil end
 local auras={HELPFUL={{icon=1,applications=1},{icon=2,applications=1}},HARMFUL={{icon=3,applications=1}}}
 ns.GetAura=function(_,i,filter) return auras[filter][i] end
 local replaced=true
 ns.Replaced17=function(key) return key=='auraBuffs' and replaced end
 _G.CreateFrame=function() local m=Mock(); m.buttons=nil; return m end
 _G.UIParent=Mock(); _G.GetTime=function() return 1 end; _G.format=string.format
 _G.GetInventoryItemTexture=function() end
 local rows={}
 _G.CreateFrame=function(_,name) local m=Mock(); if name then rows[name]=m end; return m end
 assert(loadfile('FantasyGlassUI/Auras.lua'))('FantasyGlassUI',ns)
 modules.auraBars()
 local buffs,debuffs=rows.FantasyGlassUIBuffs,rows.FantasyGlassUIDebuffs
 local function shown(h) local k=0; for _,b in ipairs(h.buttons) do if b.shown then k=k+1 end end; return k end
 assert(shown(buffs)==0 and shown(debuffs)==1)
 replaced=false; buffs.Update()
 assert(shown(buffs)==2)
 replaced=true; buffs.Update()
 assert(shown(buffs)==0)
 _G.CreateFrame=nil; _G.UIParent=nil; _G.GetTime=nil; _G.GetInventoryItemTexture=nil
end)

test('16.x extras drawn on 16.x unit frames stay quietly off when those frames stood aside',function()
 for _,m in ipairs({{'FantasyGlassUI/Frames16C.lua','rangeFade16'},{'FantasyGlassUI/Reminders.lua','executeLine'}}) do
  local s=read(m[1])
  local at=assert(s:find('ns:NewModule("'..m[2]..'"',1,true))
  local close=s:match('\nend[^\n]*',at)
  assert(close:find('{ "unitFrames" }',1,true),m[2])
 end
end)

test('with the 17.0 build loaded only its greeting greets: 16.x\'s quick setup stays closed',function()
 local core=read('FantasyGlassUI/Core.lua')
 local at=assert(core:find('elseif not ns.db.role then',1,true))
 local branch=core:sub(at,at+800)
 assert(branch:find('if not (ns.Remastered17 and ns.Remastered17()) then',1,true) and branch:find('ShowQuickSetup',1,true))
 assert(branch:find('seenVersion',1,true))                            -- (and a first run still gets no release notes)
 local launch=read('FantasyGlassUI/Remastered/Bootstrap/Launch.lua')
 assert(launch:find('elseif not D.row then',1,true))
end)

assert(n==5)
