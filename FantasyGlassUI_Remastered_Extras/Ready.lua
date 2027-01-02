local F=_G.FantasyGlassUI17
if type(F)~="table" then return end
-- (17.0 in Fantasy Glass UI: extras on demand) The folder's last file: every extra above is there now. The loader
-- (FantasyGlassUI_Remastered/Foundation/Extras.lua) starts the ones that are switched on.
if type(F.extras)=="table" and type(F.extras.ready)=="function" then F.try("Extras","ready",F.extras.ready) end
