local _,F=...
if F~=_G.FantasyGlassUI17 then return end
-- (17.0 in Fantasy Glass UI: extras on demand) 17.0's optional extras that come switched off live in their own
-- load-on-demand folder, FantasyGlassUI_Remastered_Extras: the Mythic+ timer (Keystone.lua), Follow Edit Mode
-- (EditMode.lua), quiet when idle (Resting.lua), boss and arena debuffs (BossAuras.lua) and the "What changed" tour
-- (Tour.lua). Until one of them is wanted they cost no memory and no login time.
-- The folder loads, once a session:
--   * when the settings are read (R.reconcile: at login, and after every change) and one of its switches is on;
--   * at login for a 16.2 player who has not taken the tour yet (X.login, from Bootstrap/Launch.lua), and on /fgui tour.
-- Never in a fight or behind a loading screen: in a fight it waits, and Launch.lua's end-of-fight handler resumes it
-- (X.resume); behind a loading screen the next reconcile after it does it. Switched off again, the folder stays loaded
-- (the game cannot unload an add-on) and each extra's owner stops as before. A folder that is missing or switched off
-- in the AddOns list is said once, and not tried again this session.
local C,R=F.client,F.runtime
local X={addon="FantasyGlassUI_Remastered_Extras",loaded=false,loads=0}
F.extras=X
-- What each file of the folder is for: the folder is wanted while one of these is true (the same tests as each
-- owner's own wanted(), so the folder loads exactly when one of them would start).
X.needs={
    {file="Gameplay/Keystone.lua",wanted=function(v) return v.keystoneTimer==true and C.retail() end},
    {file="Integration/EditMode.lua",wanted=function(v) return v.editModeFollow==true and C.retail() end},
    {file="Gameplay/Resting.lua",wanted=function(v)
        return (v.restFade=="Frames" or v.restFade=="Frames and bars") and (v.hud or v.raid) and true or false
    end},
    {file="Gameplay/BossAuras.lua",wanted=function(v)
        local O=F.opponents
        return type(O)=="table" and type(O.auraMode)=="function" and (O.auraMode(v,"boss")~="Off" or O.auraMode(v,"arena")~="Off")
    end},
}
function X.wanted(v)
    if type(v)~="table" then return false end
    for _,need in ipairs(X.needs) do
        local ok,yes=pcall(need.wanted,v)
        if ok and yes==true then return true end
    end
    return false
end
-- The "What changed" tour is due: a character with a 16.2 profile, on an account that has not finished or skipped it
-- (the same test as Tour.lua's T.due, which needs the folder).
function X.tourDue()
    if F.safe then return false end
    local D=F.store
    if D and type(D.root)=="table" and D.root.tour~=nil then return false end
    local L=F.legacy
    if not (L and type(L.offer)=="function") then return false end
    local ok,offer=pcall(L.offer)
    return ok and offer~=nil
end
-- Load the folder now. True when its files are there. In a fight: queued (X.resume loads it after).
function X.load()
    if X.loaded then return true end
    if X.failed or F.safe or C.logout or C.departing or R.loading then return false end
    if C.locked() then X.queued=true return false end
    local ok,why,interrupted=C.load(X.addon)
    if not ok then
        if interrupted then X.queued=true return false end
        X.failed=true
        F.say(F.T("Some 17.0 extras could not be loaded:").." "..tostring(why).." "
            ..F.T("They are in the folder FantasyGlassUI_Remastered_Extras, which must sit beside FantasyGlassUI_Remastered in Interface/AddOns and be enabled."))
        return false
    end
    X.loads=X.loads+1
    if not X.loaded then X.ready() end   -- (a folder whose last file did not say so: treated as there)
    return true
end
-- The folder's last file (Ready.lua): its owners are registered. Start the ones that are on; boss debuffs ride on 17.0's
-- boss frames (Gameplay/Opponents.lua), which hand them their events at start: when those already run, now.
function X.ready()
    if X.loaded then return end
    X.loaded,X.queued=true,nil
    local o=R.owners and R.owners.Opponents
    if F.bossAuras and type(F.bossAuras.start)=="function" and o and o.state=="Active" and not o.listeners.UNIT_AURA then
        F.try("Extras","boss debuffs",F.bossAuras.start,o)
        if F.opponents and type(F.opponents.sync)=="function" then F.try("Extras","boss debuffs",F.opponents.sync) end
    end
    if type(F.current)=="table" then R.reconcile() end
end
-- The end of a fight (Bootstrap/Launch.lua): a load that waited for it.
function X.resume()
    if not X.queued or X.loaded then return end
    X.queued=nil
    local tour=X.tourWanted
    X.tourWanted=nil
    if not (X.wanted(F.current) or tour and X.tourDue()) then return end
    if X.load() and tour and F.tour and F.health.ready.core and not F.safe then F.try("Extras","tour",F.tour.login) end
end
-- The login (Bootstrap/Launch.lua, before the greeting names the tour): the tour is due, so its file is needed.
function X.login()
    if X.loaded or not X.tourDue() then return end
    if not X.load() and X.queued then X.tourWanted=true end
end
-- /fgui tour
function X.tour(args)
    if not F.tour then
        if C.locked() then return F.T("The tour waits until the fight is over.") end
        X.load()
        if not F.tour then return F.T("They are in the folder FantasyGlassUI_Remastered_Extras, which must sit beside FantasyGlassUI_Remastered in Interface/AddOns and be enabled.") end
    end
    return F.tour.command(args)
end
-- For the cost report (Foundation/Profiler.lua, 16.x's Check.lua): both extras folders and whether each is loaded.
local function loaded(name)
    local fn=C.method(C_AddOns,"IsAddOnLoaded")
    return fn~=nil and C.get(fn,name)==true
end
function X.costLines()
    local out={F.T("Extras folders (loaded only while an extra that needs them is on)")}
    for _,name in ipairs({"FantasyGlassUI_Extras",X.addon}) do
        local on=(name==X.addon and X.loaded) or loaded(name)
        out[#out+1]=string.format("   %-36s %s",name,F.T(on and "loaded" or "not loaded"))
    end
    return out
end
-- Every reconcile: load the folder first when a switch of it is on, so its owners start in the same pass. 16.x's
-- nameplate extras read 17.0's interrupt mark: that switch asks the core's extras folder (FantasyGlassUI/Folders.lua).
local reconcile=R.reconcile
function R.reconcile()
    local v=F.current
    if not X.loaded and not X.failed and not F.safe and type(v)=="table" and X.wanted(v) then X.load() end
    if type(v)=="table" and v.interruptMark==true then
        local ns=rawget(_G,"FantasyGlassUI")
        if type(ns)=="table" and type(ns.FolderExtrasCheck)=="function" then pcall(ns.FolderExtrasCheck) end
    end
    return reconcile()
end
