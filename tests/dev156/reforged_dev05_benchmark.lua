-- Execute identical source-loading fixtures in each archive. Counts are deterministic work proxies,
-- not in-game frame rate or client memory. The optional add-on API reports all packs absent.
local function measure(label, modules)
 local s={frames=0,events=0,timers=0,onupdates=0,hooks=0}
 local ns={db={questGuide=true},root={},MEDIA='Media\\',theme={},style='FANTASY',FLAT='white',BAR='status',
 Tr=function(_,x)return x end,IsSecret=function()return false end,Yes=function(v)return v==true end,
 ReforgedRecorderWanted=function()return false end,Guard=function(_,_,f)return f end,Print=function()end,
 GameGlobal=function()end,NewModule=function()end,OnTheme=function()end,OnFrameStyle=function()end,
 Every=function()s.timers=s.timers+1 end,After=function()end,
 GuideRegisterAdvance=function()end,GuideRegisterLine=function()end,GuideRegisterAction=function()end,GuideRegisterCommand=function()end}
 function CreateFrame()
  s.frames=s.frames+1
  return {RegisterEvent=function()s.events=s.events+1 end,RegisterUnitEvent=function()s.events=s.events+1 end,
   SetScript=function(_,k)if k=='OnUpdate'then s.onupdates=s.onupdates+1 end end}
 end
 function GetTime()return 1 end;function InCombatLockdown()return false end
 function hooksecurefunc()s.hooks=s.hooks+1 end;function TakeTaxiNode()end
 for _,m in ipairs(modules)do assert(loadfile('FantasyGlassUI/'..m..'.lua'))('FantasyGlassUI',ns)end
 print(string.format('%s frames=%d events=%d timers=%d onupdates=%d hooks=%d',label,s.frames,s.events,s.timers,s.onupdates,s.hooks))
end
measure('route',{'Guide','GuideEditor','GuideAuthoring','Route2Main','GroupRouteShare15'})
measure('economy',{'GoldRecorders'})
