local _, ns = ...

------------------------------------------------------------------------------------------
-- (14.0) Two things the bars of your frames say besides their fill, in the theme's own shades:
--   * heals on their way, as a paler stretch of the bar's own color beginning where the health ends, and
--     shields (absorbs) after it, in the theme's highlight with a slow shimmer        (ufForecast)
--   * a cast that cannot be interrupted, by a heavier steel rim round the frame's cast bar
-- The amounts are handed straight to the game's bars and the rim's transparency is set by the game from
-- its own yes or no, so both work on values the add-on cannot read. This file only adds to the bars the
-- unit frames made; it changes nothing of the frames themselves.
------------------------------------------------------------------------------------------
local FRAMES = { "Player", "Target", "TargetTarget", "Focus", "FocusTarget", "Pet",
                 "Party1", "Party2", "Party3", "Party4", "Boss1", "Boss2", "Boss3", "Boss4", "Boss5",
                 "Arena1", "Arena2", "Arena3", "Arena4", "Arena5" }
ns.forecastFrames = FRAMES

-- The shade of a heal on its way: the bar's own color, lifted toward white.
function ns.ForecastHealColor(r, g, b)
    if ns:IsSecret(r) or ns:IsSecret(g) or ns:IsSecret(b) then r, g, b = nil, nil, nil end   -- (14.0: a hidden color can't be worked on)
    if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then r, g, b = 0.35, 0.8, 0.45 end
    return r + (1 - r) * 0.45, g + (1 - g) * 0.45, b + (1 - b) * 0.45, 0.6
end
-- The shade of a shield: the theme's highlight (Starcut's shine), or (14.0, theme idea 172) with Second
-- accent on, the accent's partner ("@second", ThemeAccentRoles.lua).
function ns.ForecastShieldColor()
    local second = ns.SecondAccentOn and ns.SecondAccentOn() and ns.theme and ns.theme.second
    if type(second) == "table" and type(second[1]) == "number" then return second[1], second[2], second[3], 0.55 end
    local c = ns.StarcutLive and ns.StarcutLive().shine
    if type(c) ~= "table" then return 1, 1, 1, 0.5 end
    return c[1], c[2], c[3], 0.5
end

local made = {}                                              -- [health bar] = { clip, heal, shield, unitFrame }
local function Recolor(fc, bar)
    local ok, r, g, b = pcall(bar.GetStatusBarColor, bar)
    if not ok then r = nil end
    if ok and (ns:IsSecret(r) or ns:IsSecret(g) or ns:IsSecret(b)) then
        -- (14.0) the game hides the bar's color here (in an encounter): the heal takes that color as it is, paler by
        -- its transparency, handed straight to the game; its own shade if even that is refused
        if pcall(fc.heal.SetStatusBarColor, fc.heal, r, g, b, 0.45) then
            fc.shield:SetStatusBarColor(ns.ForecastShieldColor())
            return
        end
        r = nil
    end
    fc.heal:SetStatusBarColor(ns.ForecastHealColor(r, g, b))
    fc.shield:SetStatusBarColor(ns.ForecastShieldColor())
end
-- The two extra bars on one health bar. Made once, out of a fight (the bar belongs to a protected frame).
function ns:BarForecast(bar, owner)
    if type(bar) ~= "table" or not bar.GetStatusBarTexture then return nil end
    if made[bar] then return made[bar] end
    if InCombatLockdown() then return nil end
    local clip = CreateFrame("Frame", nil, bar)
    clip:SetAllPoints(bar)
    if clip.SetClipsChildren then clip:SetClipsChildren(true) end              -- nothing runs past the end of the bar
    local fc = { clip = clip, owner = owner }
    local after = bar:GetStatusBarTexture()
    for _, key in ipairs({ "heal", "shield" }) do
        local b = CreateFrame("StatusBar", nil, clip)
        b:SetStatusBarTexture(ns.BAR or ns.FLAT)
        b:SetMinMaxValues(0, 1)
        b:SetValue(0)
        b:SetPoint("TOPLEFT", after, "TOPRIGHT", 0, 0)
        b:SetPoint("BOTTOMLEFT", after, "BOTTOMRIGHT", 0, 0)
        local w = ns.SafeWidth(bar)                         -- (14.5: nil when hidden)
        b:SetWidth((type(w) == "number" and w > 0) and w or 200)
        fc[key] = b
        after = b:GetStatusBarTexture()                        -- the shield begins where the heal ends
    end
    if bar.HookScript then
        bar:HookScript("OnSizeChanged", function(_, w)
            if type(w) == "number" and w > 0 then fc.heal:SetWidth(w); fc.shield:SetWidth(w) end
        end)
    end
    -- the shield's slow shimmer
    local tex = fc.shield:GetStatusBarTexture()
    if type(tex) == "table" and tex.CreateAnimationGroup then
        local grp = tex:CreateAnimationGroup()
        local a = grp:CreateAnimation("Alpha")
        a:SetFromAlpha(1); a:SetToAlpha(0.55); a:SetDuration(1.1)
        if a.SetSmoothing then a:SetSmoothing("IN_OUT") end
        if grp.SetLooping then grp:SetLooping("BOUNCE") end
        fc.shimmer = grp
    end
    if hooksecurefunc then hooksecurefunc(bar, "SetStatusBarColor", function(self) local f = made[self]; if f then Recolor(f, self) end end) end
    made[bar] = fc
    Recolor(fc, bar)
    return fc
end
-- (14.0) a theme change, or Second accent switched: the shields take the new shade
ns:OnTheme(function()
    for bar, fc in pairs(made) do Recolor(fc, bar) end
end)
-- Fill them for a unit. Returns false when they are put away (switched off, or nobody there).
function ns:BarForecastUpdate(bar, unit)
    local fc = made[bar]
    if not fc then return false end
    local on = not (ns.db and ns.db.ufForecast == false) and type(unit) == "string"
    fc.clip:SetShown(on)
    if fc.shimmer then
        if on and ns:Motion() then if not fc.playing then fc.playing = true; fc.shimmer:Play() end
        elseif fc.playing then fc.playing = nil; fc.shimmer:Stop() end
    end
    if not on then return false end
    local sc = rawget(bar, "sc")                               -- Starcut: cut to the bar's points with it
    if type(sc) == "table" and sc.mask and ns.StarcutMasked then
        local cut = ns.Yes(sc.dark:IsShown())
        ns.StarcutMasked(fc.heal:GetStatusBarTexture(), sc.mask, cut)
        ns.StarcutMasked(fc.shield:GetStatusBarTexture(), sc.mask, cut)
    end
    pcall(function()
        local max = UnitHealthMax(unit)
        fc.heal:SetMinMaxValues(0, max)
        fc.shield:SetMinMaxValues(0, max)
    end)
    for _, key in ipairs({ "heal", "shield" }) do             -- (a missing function must still empty its bar: no pairs over it)
        local fn = UnitGetTotalAbsorbs
        if key == "heal" then fn = UnitGetIncomingHeals end
        local ok, v
        if type(fn) == "function" then ok, v = pcall(fn, unit) end
        if not (ok and (ns:IsSecret(v) or type(v) == "number") and pcall(fc[key].SetValue, fc[key], v)) then pcall(fc[key].SetValue, fc[key], 0) end
    end
    return true
end

-- The frames the add-on made, by the unit each shows now.
local function EachFrame(fn)
    for _, key in ipairs(FRAMES) do
        local f = _G["FantasyGlassUI_" .. key]
        if type(f) == "table" then
            local unit = rawget(f, "unit")
            if type(unit) == "string" then fn(f, unit) end
        end
    end
end
local function Forecast(f, unit)
    local bar = rawget(f, "health")
    if type(bar) ~= "table" then return end
    if not made[bar] and not ns:BarForecast(bar, f) then return end
    ns:BarForecastUpdate(bar, rawget(f, "showcase") ~= true and unit or nil)
end
-- A frame's cast bar: is what its unit casts safe from interrupts?
local function CastLock(f, unit)
    local bar = rawget(f, "cast")
    if type(bar) ~= "table" then return end
    local ok, locked = pcall(function()
        local name, _, _, _, _, _, _, noInterrupt = UnitCastingInfo(unit)
        if ns:IsSecret(name) or name ~= nil then return noInterrupt end
        local channel, _, _, _, _, _, noInterruptChannel = UnitChannelInfo(unit)
        if ns:IsSecret(channel) or channel ~= nil then return noInterruptChannel end
        return false
    end)
    ns:StarcutBarLock(bar, ok and locked or false)
end
function ns:RefreshBarExtras(unit)
    EachFrame(function(f, u)
        if unit == nil or u == unit then
            pcall(Forecast, f, u)
            if u ~= "player" then pcall(CastLock, f, u) end       -- (nobody interrupts your own cast for you)
        end
    end)
end

-- These listeners only serve the addon-owned unit frames. Do not allocate or poll when that feature is off.
ns:NewModule("unitFrames", function()
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED", "GROUP_ROSTER_UPDATE", "PLAYER_REGEN_ENABLED",
                         "UNIT_HEAL_PREDICTION", "UNIT_ABSORB_AMOUNT_CHANGED", "UNIT_PET",
                         "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_INTERRUPTIBLE", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE",
                         "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_CHANNEL_STOP" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    if ns.TrackStartupResource then ns:TrackStartupResource(function()
        ev:UnregisterAllEvents(); ev:SetScript("OnEvent", nil); return true
    end) end
    ev:SetScript("OnEvent", ns:Guard("Bar extras", function(_, event, unit)
        if type(event) ~= "string" or not (ns.loaded and ns.loaded.unitFrames) then return end
        if event:sub(1, 5) == "UNIT_" and event ~= "UNIT_PET" then
            if ns:IsSecret(unit) or type(unit) ~= "string" then return end
            ns:RefreshBarExtras(unit)
            if unit == "target" then ns:RefreshBarExtras("targettarget") end
        else
            ns:RefreshBarExtras()
        end
    end))
    -- (targets of targets send no events of their own, and a switch changed in the options shows within a moment)
    ns:Every(0.5, "Bar extras", function() if ns.loaded and ns.loaded.unitFrames then ns:RefreshBarExtras() end end)
end)
