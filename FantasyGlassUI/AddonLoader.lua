local _, ns = ...
-- Shared cold-load boundary. Never enable an addon on the player's behalf.
local busy = {}
-- A missing, failing, hidden or non-boolean combat status is not clearance.
function ns:CanColdLoadAddon()
    if type(InCombatLockdown) ~= 'function' then return false end
    local ok, locked = pcall(InCombatLockdown)
    return ok and not ns:IsSecret(locked) and locked == false
end
function ns:TryLoadAddon(name)
    if type(name) ~= 'string' or name == '' then return false, 'INVALID' end
    if busy[name] then return false, 'BUSY' end
    if not ns:CanColdLoadAddon() then return false, 'COMBAT' end
    local load = C_AddOns and C_AddOns.LoadAddOn
    if type(load) ~= 'function' then return false, 'UNAVAILABLE' end
    busy[name] = true
    local ok, loaded, reason = pcall(load, name)
    busy[name] = nil
    if not ok then return false, 'ERROR' end
    if ns:IsSecret(loaded) or ns:IsSecret(reason) then return false, 'UNAVAILABLE' end
    if loaded == true then return true end
    return false, type(reason) == 'string' and reason or 'INCOMPLETE'
end
function ns:AddonLoadClock()
    local ok, t = pcall(GetTime)
    if ok and not ns:IsSecret(t) and type(t) == 'number' and t == t and math.abs(t) < math.huge then return t end
    return 0
end

-- Reforged optional recorders are startup-only; reload after changing the AddOns list.
-- LoadOnDemand is NOT absence: installed optional packs need history from login.
-- Unknown, hidden or failed metadata is not proof of absence. Preserve old behavior.
function ns:ReforgedRecorderWanted(...)
    local api = C_AddOns
    for i = 1, select("#", ...) do
        local addon = select(i, ...)
        -- (17.0) a pack made for WoW: Forever alone is never wanted on retail (ClientValues.lua: ns.RETAIL_OFF)
        local absent = ns.IsRetail and addon == "FantasyGlassUI_Planner" and self.ClientOff ~= nil and self:ClientOff("planner") ~= nil
        if not absent and api and type(api.IsAddOnLoaded) == "function" then
            local ok, loaded = pcall(api.IsAddOnLoaded, addon)
            if ok and not self:IsSecret(loaded) and loaded == true then return true end
        end
        if not absent and api and type(api.DoesAddOnExist) == "function" then
            local ok, exists = pcall(api.DoesAddOnExist, addon)
            absent = ok and not self:IsSecret(exists) and exists == false
        end
        if not absent and api and type(api.GetAddOnInfo) == "function" then
            local ok, _, _, _, _, reason = pcall(api.GetAddOnInfo, addon)
            absent = ok and not self:IsSecret(reason) and (reason == "MISSING" or reason == "DISABLED")
        end
        if not absent then return true end
    end
    return false
end

-- (15.7) Planner and Gold left the core download in 15.6. A player who had the add-on before and now has
-- either folder missing (not switched off: missing) is told once per account where to get it back.
-- A fresh install says nothing: the CurseForge page lists the packs. Hidden or failed answers say nothing.
ns.MOVED_PACKS = {
    { "FantasyGlassUI_Planner", "The quest route planner is now a separate download: search \"Fantasy Glass UI Planner\" in the CurseForge app to get it back. Your routes and settings are kept." },
    { "FantasyGlassUI_Gold", "Gold ideas and auction house hints are now a separate download: search \"Fantasy Glass UI Gold\" in the CurseForge app to get them back. Your settings are kept." },
}
function ns:AddonMissing(addon)
    local api = C_AddOns
    if not api then return false end
    if type(api.DoesAddOnExist) == "function" then
        local ok, exists = pcall(api.DoesAddOnExist, addon)
        if ok and not self:IsSecret(exists) and type(exists) == "boolean" then return exists == false end
    end
    if type(api.GetAddOnInfo) == "function" then
        local ok, _, _, _, _, reason = pcall(api.GetAddOnInfo, addon)
        return ok and not self:IsSecret(reason) and reason == "MISSING"
    end
    return false
end
-- (17.0: three core folders) The 17.0 previews came as three folders of their own; 17.0 is inside the core's three
-- now. A copy of an old one left in Interface/AddOns does not run: FantasyGlassUI_Remastered needs FantasyGlassUI, so
-- it loads after this core, finds 17.0 already started (_G.FantasyGlassUI17) and stops; its Options and Locales are
-- only ever loaded by it. The player is told once per session which folders to delete. Nothing is loaded to find out,
-- and a hidden or failed answer is not an old folder.
ns.OLD_FOLDERS17 = { "FantasyGlassUI_Remastered", "FantasyGlassUI_Remastered_Options", "FantasyGlassUI_Remastered_Locales" }
ns.OLD_FOLDERS17_NOTE = "An old copy of Fantasy Glass UI 17.0 is still in your AddOns folder. It does not run, but delete it: remove %s from Interface/AddOns, then type /reload."
local function Present(api, addon)
    if type(api.IsAddOnLoaded) == "function" then
        local ok, loaded = pcall(api.IsAddOnLoaded, addon)
        if ok and not ns:IsSecret(loaded) and loaded == true then return true end
    end
    if type(api.DoesAddOnExist) == "function" then
        local ok, exists = pcall(api.DoesAddOnExist, addon)
        if ok and not ns:IsSecret(exists) and type(exists) == "boolean" then return exists end
    end
    if type(api.GetAddOnInfo) == "function" then
        local ok, name, _, _, _, reason = pcall(api.GetAddOnInfo, addon)
        if ok and not ns:IsSecret(name) and not ns:IsSecret(reason) then
            return type(name) == "string" and name ~= "" and reason ~= "MISSING"
        end
    end
    return false
end
-- The old 17.0 folders still installed, in the order above.
function ns:OldFolders17()
    local api, out = C_AddOns, {}
    if type(api) ~= "table" then return out end
    for _, addon in ipairs(ns.OLD_FOLDERS17) do
        if Present(api, addon) then out[#out + 1] = addon end
    end
    return out
end
-- Once per session: true when the line was printed.
function ns:OldFoldersNote()
    if ns.oldFoldersSaid then return false end
    local old = ns:OldFolders17()
    if #old == 0 then return false end
    ns.oldFoldersSaid = true
    ns:Print(ns.OLD_FOLDERS17_NOTE, table.concat(old, ", "))
    return true
end
-- `root` is the account's saved table, `fresh` true on a first install. Returns how many notes were printed.
function ns:PackMovedNote(root, fresh)
    if type(root) ~= "table" or fresh or root.seenVersion == nil then return 0 end
    root.packMovedNote = type(root.packMovedNote) == "table" and root.packMovedNote or {}
    local n = 0
    for _, p in ipairs(ns.MOVED_PACKS) do
        if not root.packMovedNote[p[1]] and self:AddonMissing(p[1]) then
            root.packMovedNote[p[1]] = true
            self:Print(p[2])
            n = n + 1
        end
    end
    return n
end
