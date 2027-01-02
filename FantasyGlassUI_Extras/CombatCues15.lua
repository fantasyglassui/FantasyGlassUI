local ns = _G.FantasyGlassUI
if type(ns) ~= "table" then return end
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (15.0) Combat cues, section E of the 15.0 plan. None of these presses anything: each only shows.
--   procAlerts    (idea 80) a proc the game lights on your bars also flashes its icon mid-screen, with a sound
--   powerTicks    (idea 83) a spark riding your power bar to the next energy or mana tick, and the five-second rule
--   comboPlanner  (idea 84) rogues and druids: the combo bar lights when a finisher is worth it, a mark at its cost
--   rangeDot      (idea 89) green, yellow or red by your target: in range of your main spell, and usable
--   healAssign    (idea 92) the tanks you heal marked on the raid frames (/fgui assign)
-- What the game hides in a fight is never compared or worked out: it is handed to the game to draw, or nothing shows.
------------------------------------------------------------------------------------------

local function Plain(v, kind) return v ~= nil and not Secret(v) and type(v) == (kind or "number") end
local function Call(fn, ...)
    if type(fn) ~= "function" then return false end
    return pcall(fn, ...)
end
local function SpellTexture(id)
    if not (C_Spell and C_Spell.GetSpellTexture) then return nil end
    local ok, t = pcall(C_Spell.GetSpellTexture, id)
    if ok and t ~= nil and not Secret(t) then return t end
end
local function SpellID(name)
    if not (C_Spell and C_Spell.GetSpellInfo) or type(name) ~= "string" or name == "" then return nil end
    local ok, info = pcall(C_Spell.GetSpellInfo, name)
    if ok and type(info) == "table" and Plain(info.spellID) then return info.spellID end
end

------------------------------------------------------------------------------------------
-- 80. Proc alerts. The game says which spell it lights (SPELL_ACTIVATION_OVERLAY_GLOW_SHOW); its icon grows and fades
-- in the middle of the screen (still, then gone, with Reduce motion), and a short sound plays (procAlertSound).
-- The same proc again within PROC_ALERT.again seconds is not shown twice.
------------------------------------------------------------------------------------------
ns.PROC_ALERT = { again = 3, still = 1.4 }
function ns.ProcAlertWanted(seen, id, now, again)
    if type(seen) ~= "table" or not Plain(id) or not Plain(now) then return false end
    local last = seen[id]
    if type(last) == "number" and now - last < (again or ns.PROC_ALERT.again) then return false end
    seen[id] = now
    return true
end
ns:NewModule("procAlerts", function()
    local holder = CreateFrame("Frame", "FantasyGlassUIProcAlert", UIParent)
    holder:SetSize(56, 56)
    holder:SetPoint("CENTER", UIParent, "CENTER", 0, 150)
    holder:SetFrameStrata("HIGH")
    local glow = holder:CreateTexture(nil, "BACKGROUND")
    glow:SetTexture(ns.MEDIA .. "proc_glow")
    glow:SetPoint("TOPLEFT", -26, 26)
    glow:SetPoint("BOTTOMRIGHT", 26, -26)
    if glow.SetBlendMode then glow:SetBlendMode("ADD") end
    ns:Paint(glow, "SetVertexColor", "@accent", 0.9)
    local icon = holder:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    ns:AddBorder(holder, 0, 0, 0, 1)
    holder:SetAlpha(0)
    local seen, left, current = {}, 0, nil
    local function Show(id, texture, quiet)
        pcall(icon.SetTexture, icon, texture)
        current = id
        left = ns:Motion() and (ns.PULSE_TIME or 1.2) or ns.PROC_ALERT.still
        icon:ClearAllPoints(); icon:SetAllPoints()
        holder:SetAlpha(1)
        ns.procAlertCount = (ns.procAlertCount or 0) + 1
        if quiet or ns.db.procAlertSound == false then return end
        if not (ns.PlayPackSound and ns.PlayPackSound("warn")) and PlaySound and SOUNDKIT then
            local kit = SOUNDKIT.UI_70_ARTIFACT_FORGE_TOAST_TRAIT_AVAILABLE or SOUNDKIT.IG_ABILITY_OPEN
            if kit then pcall(PlaySound, kit, "SFX") end
        end
    end
    ns.procAlertShow = Show
    holder:SetScript("OnUpdate", function(self, elapsed)
        if ns.moving then
            if not self.suiSample then self.suiSample = true; pcall(icon.SetTexture, icon, "Interface\\Icons\\INV_Misc_QuestionMark"); self:SetAlpha(1) end
            return
        elseif self.suiSample then
            self.suiSample = nil
            self:SetAlpha(left > 0 and 1 or 0)
        end
        if left <= 0 then return end
        left = left - (tonumber(elapsed) or 0)
        if left <= 0 then self:SetAlpha(0); current = nil; icon:ClearAllPoints(); icon:SetAllPoints(); return end
        if not ns:Motion() then return end                  -- (Reduce motion: held still, then gone)
        local grow, alpha = (ns.PulseLook or function() return 0, 1 end)(left, true)
        icon:ClearAllPoints()
        icon:SetPoint("TOPLEFT", -grow, grow)
        icon:SetPoint("BOTTOMRIGHT", grow, -grow)
        self:SetAlpha(alpha)
    end)
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW")
    pcall(ev.RegisterEvent, ev, "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE")
    ev:SetScript("OnEvent", ns:Guard("Proc alerts", function(_, event, id)
        if not Plain(id) then return end                     -- (a hidden spell: nothing to show)
        if event == "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE" then
            if current == id and left > 0.2 then left = 0.2 end
            return
        end
        if not ns.ProcAlertWanted(seen, id, GetTime()) then return end
        local tex = SpellTexture(id)
        if tex then Show(id, tex) end
    end))
    local entry = ns:RegisterMovable(holder, "procAlert", "Proc alert")
    if type(entry) == "table" then entry.offPage = true end        -- (15.0) a small tool: scaled from its own right-click menu in move mode
    ns:RegisterPreview(function(on, mode)
        if on and mode ~= "showcase" then Show(0, 135812, true); left = 3 end
    end)
end)

------------------------------------------------------------------------------------------
-- 83. Power ticks and the five-second rule. On this game energy and mana come back in ticks two seconds apart; a
-- spark rides your power bar to the next one. The ticks are learned from your own bar: two gains a whole number
-- of ticks apart set the clock, a gain off the clock (a potion, a talent) is let be, and if the bar fills smoothly
-- (no ticks) the spark goes. After you spend mana a line along the top of the bar runs down the five seconds in
-- which your spirit brings little back. Hidden values (in some fights) are never read: the spark stops.
------------------------------------------------------------------------------------------
ns.POWER_TICK = { period = 2, slack = 0.2, smooth = 4, rule = 5 }
-- One gain of `gained` at `now`: the tick clock learned so far (st.period, nil while unknown) and where it stands.
function ns.PowerTickNote(st, now, gained)
    local P = ns.POWER_TICK
    if type(st) ~= "table" or not Plain(now) or not Plain(gained) or gained <= 0 then return st and st.period end
    if not st.last then st.last = now; return st.period end
    local gap = now - st.last
    if gap < 0.9 then                                          -- (gains closer than a tick: the game fills it smoothly)
        st.smooth = (st.smooth or 0) + 1
        if st.smooth >= P.smooth then st.period = nil end
        if not st.period then st.last = now end
        return st.period
    end
    local k = math.floor(gap / P.period + 0.5)
    local onClock = k >= 1 and math.abs(gap - k * P.period) <= P.slack
    if onClock then st.period, st.smooth, st.last = P.period, 0, now
    elseif not st.period then st.last = now end              -- (off the clock once it is known: a potion, let be)
    return st.period
end
-- How far to the next tick, 0 to 1, or nil while no clock is known.
function ns.PowerTickWhere(st, now)
    if type(st) ~= "table" or not st.period or not Plain(st.last) or not Plain(now) or now < st.last then return nil end
    return ((now - st.last) % st.period) / st.period
end
-- Seconds of the five-second rule still to run after mana spent at `spentAt`, or nil.
function ns.FiveSecondLeft(spentAt, now)
    if not Plain(spentAt) or not Plain(now) then return nil end
    local left = ns.POWER_TICK.rule - (now - spentAt)
    return (left > 0 and left <= ns.POWER_TICK.rule) and left or nil
end
-- Does this cost list (C_Spell.GetSpellPowerCost) take some of power type `kind`? Its cost, or nil.
function ns.SpellCostOf(costs, kind)
    if type(costs) ~= "table" or Secret(costs) then return nil end
    for _, c in ipairs(costs) do
        if type(c) == "table" and Plain(c.type) and c.type == kind then
            local n = c.cost
            if Plain(n) and n > 0 then return n end
            n = c.minCost
            if Plain(n) and n > 0 then return n end
        end
    end
    return nil
end
local PT = Enum and Enum.PowerType or {}
local MANA, ENERGY, COMBO = PT.Mana or 0, PT.Energy or 3, PT.ComboPoints or 4
local function Power(kind)
    local ok, v = Call(UnitPower, "player", kind)
    if ok and Plain(v) then return v end
end
local function PowerMax(kind)
    local ok, v = Call(UnitPowerMax, "player", kind)
    if ok and Plain(v) and v > 0 then return v end
end
local function MainPower()
    local ok, v = Call(UnitPowerType, "player")
    if ok and Plain(v) then return v end
end
ns:NewModule("powerTicks", function()
    local player = _G.FantasyGlassUI_Player
    local bar = type(player) == "table" and player.power
    if type(bar) ~= "table" or not bar.CreateTexture then ns.powerTickState = "needs your own unit frames"; return end
    local layer = CreateFrame("Frame", nil, bar)
    layer:SetAllPoints(bar)
    layer:SetFrameLevel((bar:GetFrameLevel() or 1) + 3)
    local spark = layer:CreateTexture(nil, "OVERLAY")
    spark:SetTexture(ns.FLAT)
    spark:SetWidth(2)
    spark:SetPoint("TOP", bar, "TOPLEFT", 0, 0)
    spark:SetPoint("BOTTOM", bar, "BOTTOMLEFT", 0, 0)
    ns:Paint(spark, "SetVertexColor", "@light", 0.95)
    spark:Hide()
    local rule = layer:CreateTexture(nil, "OVERLAY")
    rule:SetTexture(ns.FLAT)
    rule:SetHeight(2)
    rule:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
    ns:Paint(rule, "SetVertexColor", "@accent", 0.9)
    rule:Hide()
    local clocks = { [MANA] = {}, [ENERGY] = {} }
    local last = {}
    local spentAt
    ns.powerTickClocks = clocks
    local function Note(kind)
        local v = Power(kind)
        local was = last[kind]
        last[kind] = v
        if not (v and was) then return end
        if v > was then ns.PowerTickNote(clocks[kind], GetTime(), v - was)
        elseif v < was and kind == MANA then spentAt = GetTime() end
    end
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterUnitEvent, ev, "UNIT_POWER_FREQUENT", "player")
    pcall(ev.RegisterUnitEvent, ev, "UNIT_SPELLCAST_SUCCEEDED", "player")
    ev:SetScript("OnEvent", ns:Guard("Power ticks", function(_, event, _, a, b)
        if event == "UNIT_SPELLCAST_SUCCEEDED" then
            local id = b
            if Plain(id) and C_Spell and C_Spell.GetSpellPowerCost then
                local ok, costs = pcall(C_Spell.GetSpellPowerCost, id)
                if ok and ns.SpellCostOf(costs, MANA) then spentAt = GetTime() end
            end
            return
        end
        if Secret(a) then return end
        if a == "MANA" then Note(MANA) elseif a == "ENERGY" then Note(ENERGY) end
    end))
    ns.powerTickState = "on"
    ns:VisibleEvery(layer, 0.03, "Power ticks", function()
        local now = GetTime()
        local kind = MainPower()
        local w = ns.SafeWidth(bar)
        local where = (kind == ENERGY or kind == MANA) and w and w > 0 and ns.PowerTickWhere(clocks[kind], now) or nil
        if where then
            spark:ClearAllPoints()
            spark:SetPoint("TOP", bar, "TOPLEFT", where * w, 0)
            spark:SetPoint("BOTTOM", bar, "BOTTOMLEFT", where * w, 0)
            spark:Show()
        else
            spark:Hide()
        end
        local left = kind == MANA and w and ns.FiveSecondLeft(spentAt, now) or nil
        if left then
            rule:SetWidth(math.max(1, w * left / ns.POWER_TICK.rule))
            rule:Show()
        else
            rule:Hide()
        end
    end)
end, { "unitFrames" })

------------------------------------------------------------------------------------------
-- 84. Combo point planner (rogues and druids in cat form). The combo bar lights in your accent once you have the
-- points you finish at (5, or what /fgui finisher sets); a thin mark on the energy bar shows what the finisher
-- costs, so with the tick spark you can see when it can go. "ready": points and energy; "points": points, energy
-- still to come; "build": not yet; nil: the game hides the numbers (nothing is lit then).
------------------------------------------------------------------------------------------
ns.FINISHERS = { ROGUE = 2098, DRUID = 22568 }                -- Eviscerate, Ferocious Bite (any rank: by name)
function ns.FinisherState(combo, at, energy, cost)
    if not Plain(combo) or not Plain(at) then return nil end
    if combo < at then return "build" end
    if Plain(energy) and Plain(cost) and energy < cost then return "points" end
    return "ready"
end
-- "/fgui finisher Rupture 4" -> "Rupture", 4; "/fgui finisher" -> nil, nil
function ns.FinisherParse(text)
    text = type(text) == "string" and text:match("^%s*(.-)%s*$") or ""
    if text == "" then return nil, nil end
    local name, n = text:match("^(.-)%s+(%d+)$")
    if name and name ~= "" then
        n = tonumber(n)
        return name, (n and n >= 1 and n <= 10) and n or nil
    end
    local only = tonumber(text)
    if only then return nil, (only >= 1 and only <= 10) and only or nil end
    return text, nil
end
function ns:FinisherCommand(text)
    local name, n = ns.FinisherParse(text)
    if not name and not n then
        ns.db.finisherSpell, ns.db.finisherAt = nil, nil
        ns:Print("Finisher: back to your class's own, at 5 points.")
        return
    end
    if name then
        if not SpellID(name) then ns:Print("Finisher: no spell called \"%s\" in your spellbook.", name); return end
        ns.db.finisherSpell = name
    end
    if n then ns.db.finisherAt = n end
    ns:Print("Finisher: %s at %d points.", tostring(ns.db.finisherSpell or ns:Tr("your class's own")), ns.db.finisherAt or 5)
    if ns.ComboPlannerRefresh then ns.ComboPlannerRefresh() end
end
ns:NewModule("comboPlanner", function()
    local _, class = UnitClass("player")
    local player = _G.FantasyGlassUI_Player
    local combo = type(player) == "table" and player.combo
    if not ns.FINISHERS[class] or type(combo) ~= "table" then ns.comboPlannerState = "not for this class, or no combo bar"; return end
    local layer = CreateFrame("Frame", nil, combo)
    layer:SetAllPoints(combo)
    layer:SetFrameLevel((combo:GetFrameLevel() or 1) + 3)
    local lit = layer:CreateTexture(nil, "OVERLAY")
    lit:SetTexture(ns.FLAT)
    lit:SetPoint("TOPLEFT", -1, 1)
    lit:SetPoint("BOTTOMRIGHT", 1, -1)
    if lit.SetBlendMode then lit:SetBlendMode("ADD") end
    ns:Paint(lit, "SetVertexColor", "@accent", 0.55)
    lit:Hide()
    local pulse = lit:CreateAnimationGroup()
    local fade = pulse:CreateAnimation("Alpha")
    fade:SetFromAlpha(1); fade:SetToAlpha(0.35); fade:SetDuration(0.5)
    if pulse.SetLooping then pulse:SetLooping("BOUNCE") end
    local power = player.power
    local mark
    if type(power) == "table" and power.CreateTexture then
        local pl = CreateFrame("Frame", nil, power)
        pl:SetAllPoints(power)
        pl:SetFrameLevel((power:GetFrameLevel() or 1) + 2)
        mark = pl:CreateTexture(nil, "OVERLAY")
        mark:SetTexture(ns.FLAT)
        mark:SetWidth(1)
        mark:SetVertexColor(1, 1, 1, 0.75)
        mark:Hide()
    end
    local function Finisher()
        local id = ns.db.finisherSpell and SpellID(ns.db.finisherSpell) or nil
        if not id and C_Spell and C_Spell.GetSpellName then         -- (the class's own, by name: any rank you know)
            local ok, n = pcall(C_Spell.GetSpellName, ns.FINISHERS[class])
            id = ok and Plain(n, "string") and SpellID(n) or nil
        end
        return id
    end
    local state
    local function Update()
        local kind = MainPower()
        if kind ~= ENERGY then lit:Hide(); pulse:Stop(); if mark then mark:Hide() end; state = nil; return end
        local id = Finisher()
        local cost
        if id and C_Spell and C_Spell.GetSpellPowerCost then
            local ok, costs = pcall(C_Spell.GetSpellPowerCost, id)
            cost = ok and ns.SpellCostOf(costs, ENERGY) or nil
        end
        local max, w = PowerMax(ENERGY), mark and ns.SafeWidth(power)
        if mark and cost and max and w and cost < max then
            mark:ClearAllPoints()
            mark:SetPoint("TOP", power, "TOPLEFT", w * cost / max, 0)
            mark:SetPoint("BOTTOM", power, "BOTTOMLEFT", w * cost / max, 0)
            mark:Show()
        elseif mark then
            mark:Hide()
        end
        local now = ns.FinisherState(Power(COMBO), ns.db.finisherAt or 5, Power(ENERGY), cost)
        if now == state then return end
        state = now
        if now == "ready" or now == "points" then
            lit:SetAlpha(now == "ready" and 1 or 0.45)
            lit:Show()
            if now == "ready" and ns:Flashy() then pulse:Play() else pulse:Stop() end
        else
            pulse:Stop(); lit:Hide()
        end
    end
    ns.ComboPlannerRefresh = function() state = "again"; Update() end
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterUnitEvent, ev, "UNIT_POWER_FREQUENT", "player")
    pcall(ev.RegisterUnitEvent, ev, "UNIT_DISPLAYPOWER", "player")
    pcall(ev.RegisterEvent, ev, "PLAYER_TARGET_CHANGED")
    ev:SetScript("OnEvent", ns:Guard("Combo planner", Update))
    ns.comboPlannerState = "on"
    Update()
end, { "unitFrames" })

------------------------------------------------------------------------------------------
-- 89. Range dot: a small diamond by your target. Green: your main spell reaches and can be cast; yellow: it reaches
-- but can't be cast now (cooldown, power); red: out of its range. The main spell is the one you name
-- (/fgui rangespell Frostbolt) or the first action on bar 1 that has a range. In a fight the game may hide the
-- answer: then the game itself shows green or red from it, and yellow is left out.
------------------------------------------------------------------------------------------
function ns.RangeColor(inRange, usable)
    if not Plain(inRange, "boolean") then return nil end
    if not inRange then return "bad" end
    if usable == false then return "warn" end
    return "good"
end
local function HasRange(id)
    if not (C_Spell and C_Spell.SpellHasRange) then return true end
    local ok, r = pcall(C_Spell.SpellHasRange, id)
    return ok and ns.Yes(r)
end
function ns.RangeSpell()
    local named = ns.db and ns.db.rangeSpell
    if type(named) == "string" and named ~= "" then return SpellID(named) end
    local engine = ns.engine
    local pick = engine and engine.ActionSpell
    for slot = 1, 12 do
        local id
        if pick then id = pick(slot)
        elseif GetActionInfo then
            local ok, kind, v = pcall(GetActionInfo, slot)
            if ok and ns.Is(kind, "spell") and Plain(v) then id = v end
        end
        if id and HasRange(id) then return id end
    end
end
function ns:RangeSpellCommand(text)
    text = type(text) == "string" and text:match("^%s*(.-)%s*$") or ""
    if text == "" then ns.db.rangeSpell = nil; ns:Print("Range dot: the first spell with a range on bar 1."); return end
    if not SpellID(text) then ns:Print("Range dot: no spell called \"%s\" in your spellbook.", text); return end
    ns.db.rangeSpell = text
    ns:Print("Range dot: %s.", text)
end
ns:NewModule("rangeDot", function()
    local holder = CreateFrame("Frame", "FantasyGlassUIRangeDot", UIParent)
    holder:SetSize(14, 14)
    holder:SetPoint("CENTER", UIParent, "CENTER", 250, -140)
    local dots = {}
    for _, tone in ipairs({ "good", "warn", "bad" }) do
        local t = holder:CreateTexture(nil, "ARTWORK")
        t:SetTexture(ns.FLAT)
        t:SetSize(10, 10)
        t:SetPoint("CENTER")
        if t.SetRotation then t:SetRotation(math.pi / 4) end      -- (a small diamond)
        t:SetVertexColor(ns:Signal(tone))
        t:SetAlpha(0)
        dots[tone] = t
    end
    ns:OnTheme(function() for tone, t in pairs(dots) do t:SetVertexColor(ns:Signal(tone)) end end)
    local preview = false
    local function Set(tone)
        for k, t in pairs(dots) do t:SetAlpha(k == tone and 1 or 0) end
    end
    local function Update()
        if preview then Set("good"); return "preview" end
        local okE, exists = Call(UnitExists, "target")
        local okD, dead = Call(UnitIsDeadOrGhost, "target")
        if not (okE and ns.Yes(exists)) or (okD and ns.Yes(dead)) then Set(nil); return "no target" end
        local id = ns.RangeSpell()
        if not id or not (C_Spell and C_Spell.IsSpellInRange) then Set(nil); return "no spell" end
        local ok, inRange = pcall(C_Spell.IsSpellInRange, id, "target")
        if not ok or inRange == nil then Set(nil); return "no answer" end
        if Secret(inRange) then                                 -- (the game shows it: green or red, never worked out here)
            dots.warn:SetAlpha(0)
            local g = dots.good.SetAlphaFromBoolean and pcall(dots.good.SetAlphaFromBoolean, dots.good, inRange, 1, 0)
            local r = dots.bad.SetAlphaFromBoolean and pcall(dots.bad.SetAlphaFromBoolean, dots.bad, inRange, 0, 1)
            if not (g and r) then Set(nil) end
            return "hidden"
        end
        local usable
        if C_Spell.IsSpellUsable then
            local okU, u = pcall(C_Spell.IsSpellUsable, id)
            if okU and Plain(u, "boolean") then usable = u end
        end
        local tone = ns.RangeColor(inRange, usable)
        Set(tone)
        return tone
    end
    ns.RangeDotUpdate = Update
    ns:Every(0.2, "Range dot", Update)
    local entry = ns:RegisterMovable(holder, "rangeDot", "Range dot")
    if type(entry) == "table" then entry.offPage = true end        -- (15.0) a small tool: scaled from its own right-click menu in move mode
    ns:RegisterPreview(function(on) preview = on and true or false; Update() end)
end)

------------------------------------------------------------------------------------------
-- 92. Healing assignments: the tanks you are to heal (/fgui assign <name> <name>; again to take one off) wear a
-- mark in your accent on the raid frames, the game's restyled ones or ours. With nobody named, the raid's main tanks
-- (set by the leader) are marked. Laid out only out of a fight (names can be hidden in one, and the frames are the
-- game's); in a fight what was marked stays.
------------------------------------------------------------------------------------------
-- Is `name` (a unit's name, maybe "Name-Realm") one of `list`? Case and the realm are let be.
function ns.AssignedName(list, name)
    if type(list) ~= "table" or not Plain(name, "string") or name == "" then return false end
    local short = name:gsub("%-.*$", ""):lower()
    for _, n in ipairs(list) do
        if type(n) == "string" and n:gsub("%-.*$", ""):lower() == short then return true end
    end
    return false
end
local assignMarks = setmetatable({}, { __mode = "k" })
ns:NewModule("healAssign", function()
    local function Frames()
        local out = {}
        for i = 1, 40 do local f = _G["CompactRaidFrame" .. i]; if f then out[#out + 1] = f end end
        for g = 1, 8 do for m = 1, 5 do local f = _G["CompactRaidGroup" .. g .. "Member" .. m]; if f then out[#out + 1] = f end end end
        for i = 1, 5 do local f = _G["CompactPartyFrameMember" .. i]; if f then out[#out + 1] = f end end
        for _, f in ipairs(ns.raidCellList or {}) do out[#out + 1] = f end
        return out
    end
    local function Mark(f)
        local m = assignMarks[f]
        if m == nil then
            assignMarks[f] = false
            local okT, t = pcall(f.CreateTexture, f, nil, "OVERLAY", nil, 6)
            if not okT or not t then return nil end
            t:SetTexture(ns.FLAT)
            t:SetWidth(3)
            t:SetPoint("TOPLEFT", f, "TOPLEFT", 1, -1)
            t:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 1, 1)
            t.ignoreInLayout = true
            ns:Paint(t, "SetVertexColor", "@accent", 1)
            t:Hide()
            assignMarks[f], m = t, t
        end
        return m or nil
    end
    local function MainTank(unit)
        if type(GetPartyAssignment) ~= "function" then return false end
        local ok, yes = pcall(GetPartyAssignment, "MAINTANK", unit)
        return ok and ns.Yes(yes)
    end
    local function Update()
        if InCombatLockdown() then return nil end
        local list = ns:SavedList("healAssign")
        local n = 0
        for _, f in ipairs(Frames()) do
            local unit = rawget(f, "unit") or f.unit
            local on = false
            if type(unit) == "string" and not Secret(unit) and f:IsVisible() then
                local ok, name = Call(UnitName, unit)
                if #list > 0 then on = ok and ns.AssignedName(list, name) or false
                else on = MainTank(unit) end
            end
            local m = on and Mark(f) or assignMarks[f]
            if m then m:SetShown(on); if on then n = n + 1 end end
        end
        ns.assignMarked = n
        return n
    end
    ns.healAssignTest = { Update = Update, Mark = function(f) return assignMarks[f] end }
    ns.HealAssignRefresh = Update
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "GROUP_ROSTER_UPDATE", "PLAYER_REGEN_ENABLED", "PLAYER_ENTERING_WORLD", "PLAYER_ROLES_ASSIGNED" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Healing assignments", function() ns:After(0.5, Update) end))
    ns:Every(3, "Healing assignments", Update)
end)
function ns:AssignCommand(text)
    ns:ListCommand("healAssign", text, "Tanks I heal")
    if ns.HealAssignRefresh then pcall(ns.HealAssignRefresh) end
end
ns.FolderFileDone("extras", "CombatCues15.lua")
