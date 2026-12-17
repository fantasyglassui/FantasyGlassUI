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
        local absent = false
        if api and type(api.IsAddOnLoaded) == "function" then
            local ok, loaded = pcall(api.IsAddOnLoaded, addon)
            if ok and not self:IsSecret(loaded) and loaded == true then return true end
        end
        if api and type(api.DoesAddOnExist) == "function" then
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
