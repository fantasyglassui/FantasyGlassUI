local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- Threat meter (11.13): who has how much threat on your target, in a small panel of its own. In a
-- group, with a hostile target, it shows up to five of your group from most threat down; your own row
-- is marked, and turns the warning color near the top of the list and the danger color when you
-- would pull the target. A tank reads it the other way round: who is about to take it off them.
--
-- It works without the damage meter (whose own threat rows need a client that shares damage totals).
-- Hidden values, which the game uses in some fights, still fill the bars and print their numbers:
-- only the sorting and the colors need a plain value, and wait for one.
------------------------------------------------------------------------------------------
local ROWS, ROW_H, GAP, W = 5, 16, 3, 200
-- (14.5) Compact for tanks (threatCompact): while you tank, you hold the target, so your own row goes; the meter is
-- three slim rows of who comes next, under a small "Next" heading. Others' meters are as before.
local C_ROWS, C_ROW_H, C_GAP = 3, 12, 2
function ns.ThreatCompactOn() return ns.db and ns.db.threatCompact == true and ns.ThreatIsTank() or false end
-- The rows a tank's compact meter shows: everyone but you, most first, at most three.
function ns.ThreatCompactList(list)
    local out = {}
    for _, e in ipairs(type(list) == "table" and list or {}) do
        if not (e.unit == "player" or e.me) and #out < C_ROWS then out[#out + 1] = e end
    end
    return out
end

-- The color a row's bar takes: by its share of the top threat and whether it is you.
function ns.ThreatRowColor(pct, isMe)
    if Secret(pct) or type(pct) ~= "number" or not (pct > -math.huge and pct < math.huge) then return "@accent" end
    if isMe and pct >= 100 then return "bad" end
    if isMe and pct >= 80 then return "warn" end
    return isMe and "good" or "@accent"
end

-- Pooled rows switch between an accent and semantic warning colors. Only the former
-- belongs in the generic paint registry; semantic colors must follow Signal on repaint.
local function PaintThreatRow(bar, role)
    bar.threatColorRole = role
    if role == "@accent" then
        ns:Paint(bar, "SetStatusBarColor", "@accent")
    else
        ns:Unpaint(bar, "SetStatusBarColor")
        bar:SetStatusBarColor(ns:Signal(role))
    end
end
local function RefreshThreatColors(rows)
    for _,bar in ipairs(rows) do
        if bar.inUse and bar.threatColorRole and bar.threatColorRole ~= "@accent" then
            PaintThreatRow(bar, bar.threatColorRole)
        end
    end
end

ns:NewModule("threatMeter", function()
    local f = CreateFrame("Frame", "FantasyGlassUIThreat", UIParent)
    f:SetSize(W, 22 + ROWS * (ROW_H + GAP))
    f:SetPoint("CENTER", UIParent, "CENTER", 360, -40)
    f.title = ns:NewText(f, 12, "LEFT", true)
    f.title:SetPoint("TOPLEFT", 2, 0)
    f.title:SetText(ns:Tr("Threat"))
    ns:Paint(f.title, "SetTextColor", "@accent")
    f.rows = {}
    for i = 1, ROWS do
        local bar = ns:NewStatusBar(f, true)
        bar.scCompactMeter = true
        bar:SetSize(W, ROW_H)
        bar:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -(20 + (i - 1) * (ROW_H + GAP)))
        bar:SetMinMaxValues(0, 100)
        bar.name = ns:NewText(bar, 11, "LEFT")
        bar.pct = ns:NewText(bar, 11, "RIGHT")
        if ns.HaloNumber then ns.HaloNumber(bar.pct) end      -- (16.0) white with an outline, the combat number size (Readable16C.lua)
        bar.scOnStyle = function(self, on)
            local inset = ns.StarcutInset(on, 5)
            ns:AlignBarLabels(self.name, self.pct, inset, 6)
        end
        ns:StarcutStyleBar(bar, true)
        bar:Hide()
        f.rows[i] = bar
    end
    f:Hide()

    local sample = false
    local compactWas, scaleWas
    local function Shape(compact)
        local scale = math.max(1, math.min(4, (tonumber(ns.fontScale) or 1) * math.max(1, ns.CombatNumScale and ns.CombatNumScale() or 1)))
        if compactWas == compact and scaleWas == scale then return end
        local h, gap, top = compact and C_ROW_H or ROW_H, compact and C_GAP or GAP, compact and 14 or 20
        -- Preserve the normal footprint; enlarged accessibility text needs equally enlarged rows.
        h, top = math.ceil(h * scale), math.ceil(top * scale)
        for i, bar in ipairs(f.rows) do
            bar:SetHeight(h)
            bar:ClearAllPoints()
            bar:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -(top + (i - 1) * (h + gap)))
            ns:Font(bar.name, compact and 9 or 11); ns:Font(bar.pct, compact and 9 or 11)
        end
        ns:Font(f.title, compact and 10 or 12, true)
        f.title:SetText(compact and ns:Tr("Next") or ns:Tr("Threat"))
        f:SetHeight(top + 2 + (compact and C_ROWS or ROWS) * (h + gap))
        compactWas, scaleWas = compact, scale
    end
    ns:OnTheme(function()
        Shape(compactWas == true)
        RefreshThreatColors(f.rows)
    end)
    local function Draw(list, compact, alreadyFiltered)
        pcall(Shape, compact and true or false)
        if compact and not alreadyFiltered then list = ns.ThreatCompactList(list) end
        for i, bar in ipairs(f.rows) do
            local e = list and list[i]
            if e then
                local isMe = e.unit == "player" or e.me
                local okN, name = pcall(UnitName, e.unit)
                bar.name:SetText(e.name or ((okN and type(name) == "string") and name or e.unit))
                local r, g, b = ns:ClassColor(e.unit)
                if not Secret(e.class) and type(e.class) == "string" then
                    local cr, cg, cb = ns:ClassRGB(e.class)
                    if cr then r, g, b = cr, cg, cb end
                end
                if r then bar.name:SetTextColor(ns.ReadableRGB(r, g, b, bar.name)) else ns.PlainText(bar.name) end
                pcall(bar.SetValue, bar, e.pct)                         -- (a hidden value still fills the bar)
                if not pcall(bar.pct.SetFormattedText, bar.pct, "%d%%", e.pct) then bar.pct:SetText("") end
                local role = ns.ThreatRowColor(e.pct, isMe)
                PaintThreatRow(bar, role)
                bar:SetAlpha(isMe and 1 or 0.85)
                bar:Show(); bar.inUse = true
            else
                bar:Hide(); bar.inUse = false
            end
        end
    end
    local function Update()
        if sample then return end
        if ns.db.threatHidden then f:Hide(); f.inUse = false return end
        local ok, list = pcall(ns.ThreatOnTarget, ns, ROWS)
        local compact = ns.ThreatCompactOn()
        if compact and ok and type(list) == "table" then list = ns.ThreatCompactList(list) end
        if ok and type(list) == "table" and #list > 0 then Draw(list, compact, compact); f:Show(); f.inUse = true else f:Hide(); f.inUse = false end
    end
    local ev = CreateFrame("Frame")
    local events = { "PLAYER_TARGET_CHANGED", "UNIT_THREAT_LIST_UPDATE", "UNIT_THREAT_SITUATION_UPDATE", "GROUP_ROSTER_UPDATE", "PLAYER_REGEN_ENABLED" }
    local function SyncEvents()
        for _, e in ipairs(events) do
            if ns.db.threatHidden then pcall(ev.UnregisterEvent, ev, e)
            else pcall(ev.RegisterEvent, ev, e) end
        end
    end
    ev:SetScript("OnEvent", ns:Guard("Threat meter", Update))
    SyncEvents()
    ns.threatMeterTest = { frame = f, Update = Update, Draw = Draw, events = ev }
    function ns:ToggleThreatMeter()                               -- /fgui threat: hide it for now, or show it again
        ns.db.threatHidden = not ns.db.threatHidden or nil
        ns:Print(ns.db.threatHidden and "Threat meter hidden. /fgui threat shows it again." or "Threat meter shown (in a group, with a hostile target).")
        SyncEvents()
        Update()
    end

    ns:VisibleEvery(f, 1, "Threat meter", function() if f:IsShown() then Update() end end)    -- (and once a second while it shows)

    local entry = ns:RegisterMovable(f, "threatMeter", "Threat meter")
    if type(entry) == "table" then entry.offPage = true end        -- (scaled from its own right-click menu in move mode)
    ns:RegisterPreview(function(on)
        sample = on and true or false
        if on then
            Draw({ { unit = "player", me = true, pct = 86, name = UnitName and UnitName("player") or "You" },
                   { unit = "party1", name = "Brannoc", class = "WARRIOR", pct = 100 },
                   { unit = "party2", name = "Sylvae", class = "MAGE", pct = 64 },
                   { unit = "party3", name = "Kaelith", class = "PRIEST", pct = 31 } }, ns.ThreatCompactOn())
            f:Show()
        else
            Update()
        end
    end)
end)
