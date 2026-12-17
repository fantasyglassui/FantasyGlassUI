local _, ns = ...
local routeAvailable = not ns.ReforgedRecorderWanted or ns:ReforgedRecorderWanted("FantasyGlassUI_Planner")

------------------------------------------------------------------------------------------
-- (14.5) Along the route, in the main add-on (so it works whether or not the planner folder is loaded):
--   * this session on the route: time, levels, quests, gold and guide steps done; one line in chat as you log
--     out or quit while following a guide, and a page from the guide panel's "..." menu ("This session");
--   * a zone's level range under the minimap's zone name for a few seconds as you cross into it, and in a
--     tooltip over the zone name (minimapZoneLevels; our own minimap only).
------------------------------------------------------------------------------------------
local type, tonumber, format, floor, pcall = type, tonumber, string.format, math.floor, pcall

local Num = ns.PlannerReadNumber
local function Read(f, ...)
    if type(f) ~= "function" then return nil end
    local ok, v = pcall(f, ...)
    return ok and Num(v) or nil
end

------------------------------------------------------------------------------------------
-- This session on the route
------------------------------------------------------------------------------------------
ns.route2Session = ns.route2Session or { steps = 0 }

-- "1h 05m" or "12m 30s" (the session window's own words).
local function Duration(seconds)
    seconds = math.max(0, floor(tonumber(seconds) or 0))
    local h, m = floor(seconds / 3600), floor(seconds % 3600 / 60)
    if h > 0 then return format(ns:Tr("%dh %02dm"), h, m) end
    return format(ns:Tr("%dm %02ds"), m, seconds % 60)
end

-- The one line: s = { start, levels, quests, money } as ns.session keeps them, `now` (GetTime), `money` (your copper
-- now) and `steps` (guide steps done this session). nil when nothing happened worth saying (no quest, no step).
function ns.PlannerRoute2SummaryText(s, now, money, steps)
    if type(s) ~= "table" then return nil end
    local quests, levels, start = tonumber(s.quests) or 0, tonumber(s.levels) or 0, tonumber(s.start)
    steps = tonumber(steps) or 0
    if quests <= 0 and steps <= 0 then return nil end
    local elapsed = (tonumber(now) and start) and (now - start) or 0
    local change = (tonumber(money) and tonumber(s.money)) and (money - s.money) or 0
    local gold = (change >= 0 and "+" or "-") .. (ns.Coins and ns:Coins(math.abs(change)) or tostring(math.abs(change)))
    return format(ns:Tr("This session: %s, levels +%d, quests %d, gold %s, guide steps %d"), Duration(elapsed), levels, quests, gold, steps)
end

-- The page: the session's rows (Session.lua) and the guide steps done.
function ns.PlannerRoute2SessionLines()
    local lines = {}
    local rows = ns.SessionStats and ns:SessionStats() or {}
    for _, row in ipairs(rows) do lines[#lines + 1] = { left = row[1], right = row[2] } end
    lines[#lines + 1] = { left = ns:Tr("Guide steps done"), right = tostring(ns.route2Session.steps or 0) }
    return lines
end

local function Following()
    if not (ns.GuideOn and ns:GuideOn()) then return false end
    local st = ns.GuideState and ns.GuideState()
    return type(st) == "table" and st.name ~= nil
end

-- A step done (not the one a login finds you on): counted.
if routeAvailable then
ns.GuideRegisterAdvance("route2Session", function(_, _, _, _, moved, resumed)
    if moved and not resumed then ns.route2Session.steps = (ns.route2Session.steps or 0) + 1 end
end)
ns.GuideRegisterAction("panel", "route2Session", "This session", function()
    ns:ShowList("Route2Session", "This session", ns.PlannerRoute2SessionLines(), nil, 360, 260)
end, nil, true)

    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_CAMPING", "PLAYER_QUITING", "PLAYER_LOGOUT", "PLAYER_ENTERING_WORLD" }) do pcall(ev.RegisterEvent, ev, e) end
    local said, restored = false, false
    ev:SetScript("OnEvent", ns:Guard("Route session", function(_, event)
        if event == "PLAYER_ENTERING_WORLD" then               -- (a /reload, or a quick relog, picks the count up where it was, as Session.lua does)
            if restored then return end
            restored = true
            local saved = type(FantasyGlassUIDB) == "table" and FantasyGlassUIDB.route2Steps
            if type(saved) == "table" then
                FantasyGlassUIDB.route2Steps = nil
                local fresh = type(saved.at) == "number" and time and (time() - saved.at) < 180
                if fresh and saved.char == ns:CharKey() and tonumber(saved.steps) then ns.route2Session.steps = tonumber(saved.steps) end
            end
            return
        end
        if event == "PLAYER_LOGOUT" then                       -- (a /reload carries the count on, as the session does)
            if type(FantasyGlassUIDB) == "table" and time then
                FantasyGlassUIDB.route2Steps = { at = time(), char = ns:CharKey(), steps = ns.route2Session.steps or 0 }
            end
            return
        end
        if said or not Following() then return end            -- (logging out, or quitting: once, while following a guide)
        local text = ns.PlannerRoute2SummaryText(ns.session, Read(GetTime), Read(GetMoney), ns.route2Session.steps)
        if text then said = true; ns:PrintRaw(text) end
    end))
end

------------------------------------------------------------------------------------------
-- Zone level ranges on the minimap
------------------------------------------------------------------------------------------
ns.ROUTE2_ZONE_SHOWN = 8                -- seconds the range stays under the zone name after you cross a border

-- The zone a map belongs to (a town or a cave climbs to its zone): its map id and name, or nil.
function ns.PlannerRoute2Zone(map)
    local M = C_Map
    if not (type(M) == "table" and type(M.GetMapInfo) == "function") then return nil end
    local zoneType = (Enum and Enum.UIMapType and Enum.UIMapType.Zone) or 3
    map = Num(map)
    for _ = 1, 6 do
        if not map then return nil end
        local ok, info = pcall(M.GetMapInfo, map)
        if not (ok and type(info) == "table") then return nil end
        local kind = Num(info.mapType)
        if kind == zoneType then
            local name = info.name
            return map, (type(name) == "string" and not ns:IsSecret(name)) and name or nil
        end
        if not kind or kind < zoneType then return nil end   -- (a continent or the world: no zone)
        map = Num(info.parentMapID)
    end
    return nil
end

-- The words for a range at your level: "Levels 10-20 (your level)", coloured by how it suits you. nil with no range.
function ns.PlannerRoute2RangeText(lo, hi, level)
    lo, hi = Num(lo), Num(hi)
    if not (lo and hi and lo > 0 and hi > 0) then return nil end
    local range = lo == hi and tostring(lo) or (lo .. "-" .. hi)
    local text = format(ns:Tr("Levels %s"), range)
    level = Num(level)
    if not level then return text end
    local fit = ns.ZoneFit and ns.ZoneFit(level, lo, hi)
    if level >= lo and level <= hi then return ns:SignalHex("good") .. text .. "  " .. ns:Tr("(your level)") .. "|r" end
    if lo > level then return ns:SignalHex(fit == "soon" and "warn" or "bad") .. text .. "  " .. ns:Tr("(above you)") .. "|r" end
    return text .. "  " .. ns:Tr("(below you)")
end

-- The zone you are in now: its map, name and range text.
local function Here()
    local map = C_Map and C_Map.GetBestMapForUnit and Read(C_Map.GetBestMapForUnit, "player")
    local zone, name = ns.PlannerRoute2Zone(map)
    if not zone then return nil end
    local okL, lo, hi = pcall(C_Map.GetMapLevels, zone)
    if not okL then return zone, name, nil end
    return zone, name, ns.PlannerRoute2RangeText(lo, hi, Read(UnitLevel, "player"))
end

local function On() return type(ns.db) == "table" and ns.db.minimap ~= false and ns.db.minimapZoneLevels ~= false end

do
    local line, hover, lastZone, shown = nil, nil, nil, 0
    -- Our minimap's own frame gets a line under its zone name and a hover strip over it (made once, out of a fight).
    local function Build()
        local box = _G.FantasyGlassUIMinimap
        if line or type(box) ~= "table" or not box.CreateFontString or InCombatLockdown() then return line ~= nil end
        line = box:CreateFontString(nil, "OVERLAY")
        ns:Font(line, 11, true)
        line:SetPoint("TOP", box, "TOP", 0, -24)
        ns:Paint(line, "SetTextColor", "text")
        if line.SetShadowOffset then line:SetShadowOffset(1, -1) end
        line:Hide()
        hover = CreateFrame("Frame", nil, box)
        hover:SetPoint("TOPLEFT", box, "TOPLEFT", 4, 0)
        hover:SetPoint("TOPRIGHT", box, "TOPRIGHT", -4, 0)
        hover:SetHeight(22)
        hover:EnableMouse(true)
        hover:SetScript("OnEnter", function(self)
            if not On() then return end
            local _, name, text = Here()
            if not name then return end
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
            GameTooltip:AddLine(name, 1, 1, 1)
            GameTooltip:AddLine(text or ns:Tr("No level range known for this zone"), 0.85, 0.85, 0.85)
            GameTooltip:Show()
        end)
        hover:SetScript("OnLeave", function() GameTooltip:Hide() end)
        return true
    end
    local function Crossed()
        if not On() or not Build() then return end
        local zone, _, text = Here()
        if not zone or zone == lastZone then return end
        local first = lastZone == nil
        lastZone = zone
        if first or not text then return end                   -- (the login's own zone: not a crossing)
        line:SetText(text)
        line:Show()
        shown = shown + 1
        local mine = shown                                     -- (a later crossing keeps its own time)
        ns:After(ns.ROUTE2_ZONE_SHOWN, function() if shown == mine and line then line:Hide() end end)
    end
    ns.PlannerRoute2ZoneCrossed = Crossed                      -- (the tests' way in)
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "ZONE_CHANGED_NEW_AREA")
    pcall(ev.RegisterEvent, ev, "PLAYER_ENTERING_WORLD")
    ev:SetScript("OnEvent", ns:Guard("Zone levels", function(_, event)
        if event == "PLAYER_ENTERING_WORLD" then ns:After(2, ns:Guard("Zone levels", Crossed)) else Crossed() end
    end))
end
