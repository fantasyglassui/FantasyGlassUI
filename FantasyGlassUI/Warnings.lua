local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

-- Shared threat-role interpretation: must remain available without Analytics.
function ns.ThreatIsTank()
    local ok, role = pcall(UnitGroupRolesAssigned, "player")
    if ok and not Secret(role) and role == "TANK" then return true end
    if ok and not Secret(role) and (role == "HEALER" or role == "DAMAGER") then return false end
    return ns.db and ns.db.role == "TANK" or false
end

-- Aggro warning: when a monster turns on you and you are not the tank. Only inside a group (alone,
-- everything attacks you), and only when the game lets us read the threat state.
-- (15.0, idea 95) By role (aggroByRole): a healer is warned from THREAT_WARN.HEALER percent of the tank's threat on
-- your target, damage from THREAT_WARN.DAMAGER, before the monster turns ("THREAT HIGH"); a tank is warned when a
-- target it held is taken from it ("AGGRO LOST"). Threat the game hides in a fight is never compared: then only the
-- game's own state (if readable) counts, and nothing at all when that is hidden too.
ns.THREAT_WARN = { HEALER = 80, DAMAGER = 90 }
-- role "TANK" / "HEALER" / "DAMAGER"; status 0-3 (UnitDetailedThreatSituation) or nil; pct of the pull or nil;
-- held: you held this target before. -> "aggro", "near", "lost" or nil
function ns.ThreatWarnKind(role, status, pct, held)
    if Secret(status) or type(status) ~= "number" then status = nil end
    if Secret(pct) or type(pct) ~= "number" then pct = nil end
    if role == "TANK" then
        if held and status and status <= 1 then return "lost" end
        return nil
    end
    if status and status >= 2 then return "aggro" end
    local at = ns.THREAT_WARN[role] or ns.THREAT_WARN.DAMAGER
    if status == 1 or (pct and pct >= at) then return "near" end
    return nil
end
local WARN_WORDS = { aggro = "AGGRO", near = "THREAT HIGH", lost = "AGGRO LOST" }
local WARN_SAY = { aggro = "A monster is attacking you", near = "Your threat is close to pulling the monster", lost = "Your target has turned away from you" }
ns:NewModule("aggroWarn", function()
    if not UnitThreatSituation then return end
    local f = CreateFrame("Frame", "FantasyGlassUIAggro", UIParent)
    f:SetSize(220, 36)
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 170)
    local text = ns:NewText(f, 26, "CENTER", true)
    text:SetPoint("CENTER")
    text:SetText(ns:Tr("AGGRO"))
    text:SetTextColor(ns:Signal("bad"))
    local pulse = f:CreateAnimationGroup()
    local a = pulse:CreateAnimation("Alpha")
    a:SetFromAlpha(1); a:SetToAlpha(0.35); a:SetDuration(0.35)
    if pulse.SetLooping then pulse:SetLooping("BOUNCE") end
    f:Hide()

    local preview, was = false, false
    local held = false                                         -- (15.0) a tank held its target
    local function ByRole()                                    -- (15.0) the kind of warning, or false
        local role = (ns.ThreatIsTank and ns.ThreatIsTank()) and "TANK" or nil
        if not role then
            local ok, r = pcall(UnitGroupRolesAssigned, "player")
            role = (ok and not Secret(r) and r == "HEALER") and "HEALER" or (ns.db.role == "HEALER" and "HEALER") or "DAMAGER"
        end
        local okE, exists = pcall(UnitExists, "target")
        local okA, hostile = pcall(UnitCanAttack, "player", "target")
        if not (okE and ns.Yes(exists) and okA and ns.Yes(hostile)) or type(UnitDetailedThreatSituation) ~= "function" then held = false; return false end
        local ok, tanking, status, pct = pcall(UnitDetailedThreatSituation, "player", "target")
        if not ok then return false end
        if role == "TANK" and ns.Yes(tanking) then held = true end
        return ns.ThreatWarnKind(role, status, pct, held) or false
    end
    local function Check()
        if preview then return end
        local on = false
        if IsInGroup and IsInGroup() and InCombatLockdown() then
            if ns.db.aggroByRole ~= false then
                on = ByRole()
            elseif ns.db.role ~= "TANK" then
                local ok, status = pcall(UnitThreatSituation, "player")
                if ok and not Secret(status) and type(status) == "number" and status >= 2 then on = "aggro" end
            end
        else
            held = false
        end
        if on and on ~= was then
            text:SetText(ns:Tr(WARN_WORDS[on]))
            f:Show()
            text:SetTextColor(ns:Signal(on == "near" and "warn" or "bad"))
            if ns:Flashy() then pulse:Play() end
            if not was and not ns.db.combatCues and PlaySound and SOUNDKIT and SOUNDKIT.RAID_WARNING then pcall(PlaySound, SOUNDKIT.RAID_WARNING) end   -- (15.0: with combat cues, their own aggro sound instead)
            if ns.Caption then ns:Caption("aggro", ns:Tr(WARN_SAY[on])) end
        elseif was and not on then
            pulse:Stop(); f:Hide()
        end
        was = on
    end
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterUnitEvent, ev, "UNIT_THREAT_SITUATION_UPDATE", "player")
    pcall(ev.RegisterEvent, ev, "PLAYER_TARGET_CHANGED")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED")
    ev:SetScript("OnEvent", ns:Guard("Aggro warning", function(_, event)
        if event == "PLAYER_TARGET_CHANGED" then held = false end
        Check()
    end))
    ns:Every(0.5, "Aggro warning", Check)

    ns:RegisterPreview(function(on, mode)
        if on and mode == "showcase" then return end           -- (screenshot mode keeps the screen clear)
        preview = on
        was = false
        if on then text:SetText(ns:Tr("AGGRO")); f:Show(); pulse:Play() else pulse:Stop(); f:Hide() end
    end)
    ns:RegisterMovable(f, "aggro", "Aggro warning")
end)

------------------------------------------------------------------------------------------
-- Combat timer: how long the fight has lasted, for any role. It counts from the moment you enter
-- combat, stays on screen for a few seconds after the fight with the final time dimmed, then goes.
-- Only the start and end of combat are needed, which the game always tells add-ons.
------------------------------------------------------------------------------------------
-- 83 -> "1:23", 3725 -> "1:02:05"
function ns.CombatTimerText(seconds)
    seconds = math.max(0, math.floor(tonumber(seconds) or 0))
    if seconds >= 3600 then return format("%d:%02d:%02d", math.floor(seconds / 3600), math.floor(seconds % 3600 / 60), seconds % 60) end
    return format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

ns:NewModule("combatTimer", function()
    local LINGER = 8                                        -- seconds the final time stays up
    -- the holder is what gets moved and is always there; the box inside it comes and goes
    local holder = CreateFrame("Frame", "FantasyGlassUICombatTimer", UIParent)
    holder:SetSize(86, 28)
    holder:SetPoint("TOP", UIParent, "TOP", 0, -200)
    local box = CreateFrame("Frame", nil, holder, ns.template)
    box:SetAllPoints()
    box:SetBackdrop(ns.BACKDROP)
    ns:Paint(box, "SetBackdropColor", "window", (ns.db.panelAlpha or 78) / 100)
    ns:Paint(box, "SetBackdropBorderColor", "@border", 1)
    box.text = ns:NewText(box, 15, "CENTER", true)
    box.text:SetPoint("CENTER")
    box:Hide()

    local startedAt, endedAt, last = nil, nil, 0
    local preview = false
    local function Draw()
        local now = GetTime()
        if preview then
            box.text:SetText("1:23")
            ns:Paint(box.text, "SetTextColor", "@accent")
            box:Show()
            return "preview"
        elseif startedAt then
            box.text:SetText(ns.CombatTimerText(now - startedAt))
            ns:Paint(box.text, "SetTextColor", "@accent")
            box:Show()
            return "counting"
        elseif endedAt and now - endedAt < LINGER then
            box.text:SetText(ns.CombatTimerText(last))
            ns:Paint(box.text, "SetTextColor", "dim")
            box:Show()
            return "final"
        end
        endedAt = nil
        box:Hide()
        return "hidden"
    end
    ns.CombatTimerDraw = Draw
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_REGEN_DISABLED")
    ev:RegisterEvent("PLAYER_REGEN_ENABLED")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:SetScript("OnEvent", ns:Guard("Combat timer", function(_, event)
        if event == "PLAYER_REGEN_DISABLED" then
            startedAt, endedAt = GetTime(), nil
        elseif event == "PLAYER_REGEN_ENABLED" then
            if startedAt then last = GetTime() - startedAt; endedAt = GetTime() end
            startedAt = nil
        elseif InCombatLockdown() and not startedAt then      -- logged in or reloaded mid-fight
            startedAt = GetTime()
        end
        Draw()
    end))
    ns:VisibleEvery(box, 0.2, "Combat timer", function() if startedAt or endedAt or preview then Draw() end end)
    ns:RegisterPreview(function(on, mode) preview = (on and mode ~= "showcase") and true or false; Draw() end)
    ns:RegisterMovable(holder, "combatTimer", "Combat timer")
end)
