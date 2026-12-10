local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- Waypoints: /fgui way 45 62 the cave      a pin, with an arrow and the distance.
--            /fgui way                     takes it away again.
------------------------------------------------------------------------------------------
-- "45 62 name", "45.5, 62.1 name" -> 45, 62, "name" (percent of the map). Nil when there are no two numbers.
function ns.ParseWay(text)
    if type(text) ~= "string" or Secret(text) or #text > 4096 then return nil end
    text = ns.Trim(text)
    local x, y, label = text:match("^(%d+%.?%d*)[%s,]+(%d+%.?%d*)%s*(.*)$")
    x, y = tonumber(x), tonumber(y)
    if not x or not y or x > 100 or y > 100 then return nil end
    return x, y, label or ""
end
-- Which way to turn the arrow (0 = straight ahead, turning left as it grows), and how far in yards.
-- Positions are fractions of the map; the map's y runs downward. `facing` is the game's: 0 north, growing to the left.
function ns.WayArrow(px, py, wx, wy, width, height, facing)
    local dx, dy = (wx - px) * width, (wy - py) * height
    local distance = math.sqrt(dx * dx + dy * dy)
    local bearing = (math.atan2 or math.atan)(-dx, -dy)
    return bearing - (facing or 0), distance
end

local arrow
local WAY_NEAR, WAY_ARRIVED, ARRIVED_PULSE = 30, 10, 0.3     -- yards: brighter within, there within; the pulse's seconds
local function Position(map, unit)
    if not (C_Map and C_Map.GetPlayerMapPosition) then return nil end
    local ok, pos = pcall(C_Map.GetPlayerMapPosition, map, unit)
    if not (ok and pos) then return nil end
    local x, y
    if type(pos) == "table" and pos.GetXY then local okX, a, b = pcall(pos.GetXY, pos); if okX then x, y = a, b end end
    if type(x) ~= "number" or type(y) ~= "number" or Secret(x) or Secret(y) then return nil end
    return x, y
end
ns.MapPosition = Position
local function MapSize(map)
    if C_Map and C_Map.GetMapWorldSize then
        local ok, w, h = pcall(C_Map.GetMapWorldSize, map)
        if ok and type(w) == "number" and type(h) == "number" and not Secret(w) and not Secret(h) and w > 0 and h > 0 then return w, h end
    end
    return 1000, 667                                          -- (no size known: the distance is then a rough one)
end
ns.MapWorldSize = MapSize
function ns:ClearWaypoint(quiet)
    ns.waypoint = nil
    if arrow then arrow:Hide() end
    if C_Map and C_Map.ClearUserWaypoint then pcall(C_Map.ClearUserWaypoint) end
    if not quiet then ns:Print("Waypoint cleared.") end
end
-- 14.0 (roadmap 13, accessibility round two) -------------------------------------------------------------
-- Directions in words from the arrow's turn (radians, + to the left) and the yards: "Ahead, 120 yards".
function ns.DirectionWords(turn, yards)
    local R = ns.nextRuntime
    turn = R and R.number(turn) or nil
    yards = R and R.number(yards) or nil
    if not turn or not yards or yards < 0 or yards > 1000000000 then return nil end
    if turn > math.pi or turn < -math.pi then turn = (turn + math.pi) % (2 * math.pi) - math.pi end
    local a = math.abs(turn)
    local way = (a < 0.4 and "Ahead") or (a > 2.5 and "Behind you") or (turn > 0 and "Turn left") or "Turn right"
    return format("%s, %d %s", ns:Tr(way), math.floor((tonumber(yards) or 0) + 0.5), ns:Tr("yards")), way
end
-- Spoken directions (speakDirections): when the way changes, every 100 yards, and on arriving; at most every 6 s.
local spoken = { way = nil, hundred = nil, at = -100 }
function ns.SpeakDirections(turn, distance, arrived)
    if not (ns.db and ns.db.speakDirections) then return false end
    local now = GetTime and GetTime() or 0
    if arrived then spoken.way = nil; spoken.hundred = nil; ns:Speak(ns:Tr("You have arrived.")); return true end
    local text, way = ns.DirectionWords(turn, distance)
    if not text then return false end
    local hundred = math.floor(distance / 100)
    if (way ~= spoken.way or hundred ~= spoken.hundred) and now - spoken.at >= 6 then
        spoken.way, spoken.hundred, spoken.at = way, hundred, now
        ns:Speak(text)
        return true
    end
    return false
end
-- The high-contrast arrow (contrastArrow): bright yellow with a black outline, on a darker band.
function ns.ContrastArrow()
    local a = ns.waypointArrow
    if not a then return end
    local on = ns.db and ns.db.contrastArrow
    if on then
        if not a.edge then
            a.edge = a:CreateTexture(nil, "BORDER")
            a.edge:SetTexture("Interface\\Minimap\\MinimapArrow")
            a.edge:SetPoint("CENTER", a.tex, "CENTER")
            a.edge:SetSize(46, 46)
            if a.edge.SetDesaturated then pcall(a.edge.SetDesaturated, a.edge, true) end
            a.edge:SetVertexColor(0, 0, 0, 1)
        end
        a.edge:Show()
        ns:Unpaint(a.tex, "SetVertexColor")
        a.tex:SetVertexColor(1, 0.92, 0.1, 1)
        a.tex:SetSize(40, 40)
    else
        if a.edge then a.edge:Hide() end
        a.tex:SetSize(36, 36)
        ns:Paint(a.tex, "SetVertexColor", "@accent", 0.85)
    end
    if ns.StarcutArrowLook then ns.StarcutArrowLook(a) end
    if ns.WaypointFit then pcall(ns.WaypointFit) end
    if ns.PlannerMapRecolor then pcall(ns.PlannerMapRecolor) end
end

-- (onMap: a map other than the one you are on. quiet: for the quest guide, which says its own things.)
function ns:SetWaypoint(x, y, label, onMap, quiet)
    local map = (type(onMap) == "number") and onMap or (C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player"))
    if type(map) ~= "number" or Secret(map) then
        if not quiet then ns:Print("The game does not say which map you are on here.") end
        return false
    end
    ns.waypoint = { map = map, x = x / 100, y = y / 100, label = label or "", quiet = quiet }
    -- the game's own pin on the map, where it has one
    if C_Map.SetUserWaypoint and UiMapPoint and UiMapPoint.CreateFromCoordinates then
        pcall(function()
            C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(map, x / 100, y / 100))
            if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then C_SuperTrack.SetSuperTrackedUserWaypoint(true) end
        end)
    end
    if not arrow then
        arrow = CreateFrame("Frame", "FantasyGlassUIWaypoint", UIParent)
        arrow:SetSize(240, 66)
        arrow:SetPoint("TOP", UIParent, "TOP", 0, -345)           -- (under the stack of toasts, which reaches down to 330)
        arrow.tex = arrow:CreateTexture(nil, "ARTWORK")
        arrow.tex:SetSize(36, 36)
        arrow.tex:SetPoint("TOP")
        arrow.tex:SetTexture("Interface\\Minimap\\MinimapArrow")
        if ns.StarcutArrow then ns:StarcutArrow(arrow) end        -- (14.0, Starcut: the arrow sits in a diamond)
        local pulse = arrow:CreateAnimationGroup()                -- (one short pulse when you arrive)
        local grow = pulse:CreateAnimation("Scale")
        if grow.SetScaleFrom then grow:SetScaleFrom(1.35, 1.35); grow:SetScaleTo(1, 1) end
        grow:SetDuration(ARRIVED_PULSE)
        if grow.SetSmoothing then grow:SetSmoothing("OUT") end
        arrow.pulse = pulse
        -- under the arrow, top to bottom: the distance, then the label, on a dark band so both read over snow or sand
        arrow.text = ns:NewText(arrow, 12, "CENTER")
        arrow.text:SetPoint("TOP", arrow.tex, "BOTTOM", 0, -2)
        arrow.name = ns:NewText(arrow, 10, "CENTER")
        arrow.name:SetPoint("TOP", arrow.text, "BOTTOM", 0, -1)
        ns:Paint(arrow.name, "SetTextColor", "dim")
        arrow.name.suiWayRole = "dim"
        arrow.band = arrow:CreateTexture(nil, "BACKGROUND")
        arrow.band:SetTexture(ns.FLAT)
        arrow.band:SetPoint("TOP", arrow.text, "TOP", 0, 3)
        arrow:SetScript("OnUpdate", ns:Throttle("Waypoint", 0.05, function(self)
            local w = ns.waypoint
            if not w then self:Hide() return end
            local px, py = Position(w.map, "player")
            if not px then                                        -- (on another map: said once, with the map's name)
                if not w.offMap then
                    w.offMap, w.shownYards = true, nil
                    self.tex:Hide()
                    local name = ns.MapName and ns.MapName(w.map)
                    self.text:SetText(name and format(ns:Tr("On another map: %s"), name) or ns:Tr("another map"))
                    pcall(ns.WaypointFit)                         -- (the longer line: the band made wide enough for it)
                end
                return
            end
            local back = w.offMap                                 -- (back on the map: the band fitted to the yards again)
            w.offMap = nil
            if not w.width then w.width, w.height = MapSize(w.map) end   -- (asked once per waypoint)
            local facing = GetPlayerFacing and GetPlayerFacing()
            if type(facing) ~= "number" or Secret(facing) then facing = 0 end
            local turn, distance = ns.WayArrow(px, py, w.x, w.y, w.width, w.height, facing)
            local near = distance <= WAY_NEAR                     -- (the theme's accent, brighter once you are close)
            if near ~= w.near and not (ns.db and ns.db.contrastArrow) then w.near = near; ns:Paint(self.tex, "SetVertexColor", "@accent", near and 1 or 0.85) end
            local now = GetTime and GetTime() or 0
            -- arrived: one pulse (the guide's waypoint where it counts you there; none at a spot you only pass through)
            if distance < (w.quiet and ns.GUIDE_NEAR or WAY_ARRIVED) and not w.arrived and not w.passing then
                w.arrived = true
                local motion = ns:Motion()
                if motion and self.pulse then self.pulse:Stop(); self.pulse:Play() end
                if not w.quiet then ns:Print("You have arrived."); w.leaveAt = now + (motion and ARRIVED_PULSE or 0) end
                ns.SpeakDirections(nil, nil, true)
            elseif not w.arrived then
                ns.SpeakDirections(turn, distance)               -- (14.0: spoken, when asked for)
                if ns.GuideWrongWayTick then ns.GuideWrongWayTick(w, distance, now) end   -- (15.5, idea 167: the wrong way, heard)
            end
            if w.leaveAt and now >= w.leaveAt then ns:ClearWaypoint(true); return end
            self.tex:Show()
            if self.tex.SetRotation then self.tex:SetRotation(turn) end
            local yards = math.floor((tonumber(distance) or 0) + 0.5)
            if yards ~= w.shownYards then                         -- (only when the number changes)
                w.shownYards = yards
                local line = format("%d %s", yards, ns:Tr("yd"))
                if type(w.mob) == "string" and w.mob ~= "" then      -- (13.5.1: the guide's quest mob, "Mottled Boar · 45 yd")
                    line = w.mob .. " · " .. line
                    if #line ~= w.shownLength then w.shownLength = #line; back = true end   -- (a longer line: the band refitted)
                end
                self.text:SetText(line)
            end
            if back then pcall(ns.WaypointFit) end
        end))
        ns.waypointArrow = arrow
        local entry = ns:RegisterMovable(arrow, "waypoint", "Waypoint")
        if type(entry) == "table" then entry.offPage = true end        -- (scaled from its own right-click menu in move mode)
        ns:OnTheme(function() if ns.waypoint and arrow:IsShown() then pcall(ns.WaypointFit) end end)
    end
    if not arrow.tex.suiPlain then                            -- (the gold arrow made grey once, so the accent tint reads true)
        arrow.tex.suiPlain = true
        if arrow.tex.SetDesaturated then pcall(arrow.tex.SetDesaturated, arrow.tex, true) end
    end
    if ns.db and ns.db.contrastArrow and not arrow.edge then ns.ContrastArrow() end
    arrow.name:SetText(ns.waypoint.label)
    arrow.text:SetText("")
    ns.WaypointFit()
    arrow:Show()
    if not quiet then ns:Print("Waypoint set at %s, %s.", tostring(x), tostring(y)) end
    return true
end
-- A text's size on screen, or what `size` points take when the game can't say.
local function Measure(fs, method, fallback)
    local ok, v = pcall(fs[method], fs)
    v = (ok and not Secret(v)) and tonumber(v) or nil
    return (v and v > 0) and math.ceil(v) or fallback
end
-- The label at most 240 wide (cut short with "..."), the band behind both lines, the frame as tall as they are.
function ns.WaypointFit()
    if not arrow then return end
    local scale = tonumber(ns.fontScale) or 1
    pcall(arrow.name.SetWidth, arrow.name, 0)
    local nw = Measure(arrow.name, "GetStringWidth", 0)
    if nw > 240 then arrow.name:SetWidth(240); nw = 240 end
    local th, nh = Measure(arrow.text, "GetStringHeight", math.ceil(12 * scale)), Measure(arrow.name, "GetStringHeight", math.ceil(10 * scale))
    local tw = Measure(arrow.text, "GetStringWidth", 0)     -- (the top line: the yards, or "On another map: …", which is longer)
    if nw == 0 then nh = 0 end
    arrow.band:SetSize(math.max(nw, tw, math.ceil(70 * scale)) + 16, th + 1 + nh + 6)
    local bandAlpha = (ns.db and (ns.db.contrastArrow and 0.88 or ns.db.textBands and 0.72)) or 0.55   -- (stronger with "Dark band behind messages", strongest with the high-contrast arrow)
    if ns.WaypointBand then ns.WaypointBand(arrow.band, bandAlpha, { arrow.text, arrow.name })   -- (14.0, idea 283: the theme's panel and words; black with the high-contrast arrow)
    else arrow.band:SetVertexColor(0, 0, 0, bandAlpha) end
    arrow:SetHeight(36 + 2 + th + 1 + nh + 4)
end
-- A map's name, or nil.
function ns.MapName(map)
    if type(map) ~= "number" or not (C_Map and C_Map.GetMapInfo) then return nil end
    local ok, info = pcall(C_Map.GetMapInfo, map)
    local name = ok and type(info) == "table" and info.name
    if type(name) == "string" and not Secret(name) and name ~= "" then return name end
    return nil
end
function ns:WayCommand(text)
    if ns.Trim(text) == "" then
        if ns.waypoint then ns:ClearWaypoint() else ns:Print("Set a waypoint with /fgui way 45 62 (and a name, if you like).") end
        return
    end
    local x, y, label = ns.ParseWay(text)
    if not x then ns:Print("That is not a place on the map. Try /fgui way 45 62."); return end
    return ns:SetWaypoint(x, y, label)
end

------------------------------------------------------------------------------------------
-- Flight timer: a bar for the time left on a flight path. A route's time is learned the first
-- time you fly it; until then the bar counts up.
------------------------------------------------------------------------------------------
function ns.FlightKey(from, to) return tostring(from or "?") .. " > " .. tostring(to or "?") end
ns:NewModule("flightTimer", function()
    if type(ns.root) ~= "table" then return end
    if type(ns.root.flights) ~= "table" then ns.root.flights = {} end
    local known = ns.root.flights
    local trip, flying                                        -- { key, to, start, length }
    local bar = ns:NewStatusBar(UIParent, true)
    bar:SetSize(220, 16)
    bar:SetPoint("TOP", UIParent, "TOP", 0, -120)
    ns:Paint(bar, "SetStatusBarColor", "@accent")
    bar.name = ns:NewText(bar, 11, "LEFT"); bar.name:SetPoint("LEFT", 6, 0)
    bar.time = ns:NewText(bar, 11, "RIGHT"); bar.time:SetPoint("RIGHT", -6, 0)
    bar:Hide()
    ns.flightState = "on"

    local function Now() return (GetTime and GetTime()) or 0 end
    local function Chosen(index)
        if type(index) ~= "number" or not (TaxiNodeName and NumTaxiNodes and TaxiNodeGetType) then return end
        local from
        local count = NumTaxiNodes()
        count = (type(count) == "number" and not Secret(count)) and count or 0
        for i = 1, count do if ns.Is(TaxiNodeGetType(i), "CURRENT") then from = TaxiNodeName(i) end end
        local to = TaxiNodeName(index)
        if type(to) ~= "string" or Secret(to) then return end
        if type(from) ~= "string" or Secret(from) then from = "?" end
        trip = { key = ns.FlightKey(from, to), to = to }
        return trip
    end
    local function Tick()
        local onTaxi = ns.Yes(UnitOnTaxi and UnitOnTaxi("player"))
        if onTaxi and not flying then
            flying = trip or { key = nil, to = ns:Tr("Flight") }
            flying.start, flying.length = Now(), flying.key and known[flying.key] or nil
            trip = nil
            bar.name:SetText(flying.to)
            bar:SetMinMaxValues(0, flying.length or 1)
            bar:Show()
        elseif not onTaxi and flying then
            local took = Now() - flying.start
            if flying.key and took > 5 and not flying.cut then known[flying.key] = took end
            ns.flightLast = flying
            flying = nil
            bar:Hide()
        end
        if flying then
            local gone = Now() - flying.start
            if flying.length then
                bar:SetValue(math.max(0, flying.length - gone))
                bar.time:SetText(ns.Clock(math.max(0, flying.length - gone)))
            else
                bar:SetValue(1)
                bar.time:SetText(ns.Clock(gone))
            end
        end
        return flying
    end
    ns.flightTest = { Chosen = Chosen, Tick = Tick, known = known, Trip = function(t) trip = t end }
    if hooksecurefunc and type(TakeTaxiNode) == "function" then pcall(hooksecurefunc, "TakeTaxiNode", function(index) pcall(Chosen, index) end) end
    ns:Every(0.5, "Flight timer", function() Tick() end)
    local entry = ns:RegisterMovable(bar, "flight", "Flight timer")
    if type(entry) == "table" then entry.offPage = true end        -- (scaled from its own right-click menu in move mode)
end)

------------------------------------------------------------------------------------------
-- Fishing mode: while a fishing pole is in your hands the splash is loud, music and background
-- noise are turned down, and auto-loot is on. Everything goes back when the pole comes off.
------------------------------------------------------------------------------------------
ns.FISHING = { Sound_EnableSFX = "1", Sound_SFXVolume = "1", Sound_MusicVolume = "0", Sound_AmbienceVolume = "0.1", autoLootDefault = "1" }
function ns.IsFishingPole(class, sub) return class == 2 and sub == 20 end
ns:NewModule("fishingMode", function()
    if type(ns.root) ~= "table" then return end
    local Get = (C_CVar and C_CVar.GetCVar) or GetCVar
    local Set = (C_CVar and C_CVar.SetCVar) or SetCVar
    if type(Get) ~= "function" or type(Set) ~= "function" then return end
    local function HoldingPole()
        local id = GetInventoryItemID and GetInventoryItemID("player", 16)
        if type(id) ~= "number" or Secret(id) then return false end
        local Instant = C_Item.GetItemInfoInstant
        if type(Instant) ~= "function" then return false end
        local ok, _, _, _, _, _, class, sub = pcall(Instant, id)
        return ok and ns.IsFishingPole(class, sub)
    end
    local function Apply()
        local pole = HoldingPole()
        local before = ns.root.fishingBefore
        if pole and not before then
            before = {}
            for cvar, value in pairs(ns.FISHING) do
                local ok, now = pcall(Get, cvar)
                if ok and now ~= nil and not Secret(now) then before[cvar] = tostring(now); pcall(Set, cvar, value) end
            end
            ns.root.fishingBefore = before
            ns:Print("Fishing mode on: the splash is loud and auto-loot is on.")
        elseif not pole and before then
            for cvar, value in pairs(before) do pcall(Set, cvar, value) end
            ns.root.fishingBefore = nil
            ns:Print("Fishing mode off: your sound and loot settings are back.")
        end
        ns.fishingState = pole and "on, fishing now" or "on"
        return pole
    end
    ns.fishingTest = { Apply = Apply }
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_EQUIPMENT_CHANGED", "PLAYER_ENTERING_WORLD" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("MapExtras events", function() ns:After(0.5, function() pcall(Apply) end) end))
end)

------------------------------------------------------------------------------------------
-- A smaller world map that fades while you move (so you can walk with it open).
------------------------------------------------------------------------------------------
function ns.MapScale(percent) return math.max(40, math.min(100, tonumber(percent) or 75)) / 100 end
ns:NewModule("smallMap", function()
    local map = _G.WorldMapFrame
    if type(map) ~= "table" or not map.SetScale then ns.smallMapState = "this game client has no world map window an add-on can size"; return end
    local moving = false
    -- (13.0.2) The game's full-screen map (the button at its top right; the game remembers the choice):
    -- its blackout covers the screen, and our smaller scale shrank the map inside it, leaving black
    -- borders. The smaller, fading map is for the windowed map only; full screen is left at its size.
    local function Maximized()
        if type(map.IsMaximized) == "function" then
            local ok, on = pcall(map.IsMaximized, map)
            if ok then return ns.Is(on, true) end
        end
        return ns.Is(rawget(map, "isMaximized"), true)
    end
    local function Apply()
        if ns:Locked(map) then return false end
        local full = Maximized()
        local ok = pcall(map.SetScale, map, full and 1 or ns.MapScale(ns.db.mapSize))
        pcall(map.SetAlpha, map, (moving and not full) and 0.45 or 1)
        ns.smallMapState = full and "on (the full-screen map keeps its size)" or format("on, at %d%%", ns.MapScale(ns.db.mapSize) * 100)
        return ok
    end
    ns.smallMapTest = { Apply = Apply, Moving = function(m) moving = m; return Apply() end }
    if map.HookScript then pcall(map.HookScript, map, "OnShow", function() pcall(Apply) end) end
    -- switching between full screen and the window: sized again once the game has done its part
    if hooksecurefunc then
        for _, name in ipairs({ "Maximize", "Minimize" }) do
            if type(map[name]) == "function" then pcall(hooksecurefunc, map, name, function() pcall(Apply) end) end
        end
    end
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_STARTED_MOVING", "PLAYER_STOPPED_MOVING" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("MapExtras events", function(_, event)
        moving = (event == "PLAYER_STARTED_MOVING")
        if map.IsShown and ns.Yes(map:IsShown()) then pcall(Apply) end
    end))
end)
------------------------------------------------------------------------------------------
-- (13.5.1) Always open the world map windowed. The game itself picks windowed or full screen when the map
-- shows, from its setting miniWorldMap ("1" windowed, "0" full screen: Blizzard_WorldMap's OnShow, Forever
-- 1.60.1 too), and the button at the map's top right writes it. So this only puts the setting back to "1": at
-- login and each time the map closes, out of combat. The map is never minimized or maximized from here (that
-- would taint it); full screen chosen with the game's button lasts until you close the map. A map add-on that
-- keeps a window setting of its own may still decide otherwise.
------------------------------------------------------------------------------------------
ns:NewModule("mapWindowed", function()
    local waiting = false                                     -- (a close in a fight: set once the fight is over)
    local function Apply()
        if not (ns.db and ns.db.mapWindowed) then waiting = false; return false end
        if InCombatLockdown() then waiting = true; return false end
        waiting = false
        local get = (C_CVar and C_CVar.GetCVar) or GetCVar
        local set = (C_CVar and C_CVar.SetCVar) or SetCVar
        if type(get) ~= "function" or type(set) ~= "function" then return false end
        local ok, v = pcall(get, "miniWorldMap")
        if not ok or ns:IsSecret(v) then return false end    -- (hidden: left alone)
        if v == "1" then return false end
        return (pcall(set, "miniWorldMap", "1"))
    end
    local hooked = false
    local function Hook()                                     -- (the map's own frame: once it is there)
        local map = _G.WorldMapFrame
        if hooked or type(map) ~= "table" or not map.HookScript then return end
        hooked = pcall(map.HookScript, map, "OnHide", function() pcall(Apply) end)
    end
    Hook()
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "ADDON_LOADED" }) do pcall(ev.RegisterEvent, ev, e) end
    local function OnEvent(_, event)
        if event == "ADDON_LOADED" then Hook(); return end
        if event == "PLAYER_ENTERING_WORLD" then Hook(); Apply()
        elseif event == "PLAYER_REGEN_ENABLED" and waiting then Apply() end
    end
    ev:SetScript("OnEvent", ns:Guard("Windowed map", OnEvent))
    ns.mapWindowedTest = { Apply = Apply, Event = function(e) return OnEvent(nil, e) end, Waiting = function() return waiting end }
    ns.mapWindowedState = "on"
end)
function ns:MapSizeCommand(text)
    local n = tonumber((ns.Trim(text):gsub("%%", "")))
    if n then ns.db.mapSize = math.floor(ns.MapScale(n) * 100) end
    ns:Print("The world map opens at %d%% of its size.", math.floor(ns.MapScale(ns.db.mapSize) * 100))
    if not ns.db.smallMap then ns:Print("It is switched off: see \"Smaller world map\" in Quests and map › World map and travel.") end
    if ns.smallMapTest then pcall(ns.smallMapTest.Apply) end
end

------------------------------------------------------------------------------------------
-- Your group on the world map, as dots in class colors.
------------------------------------------------------------------------------------------
-- Where a dot goes on a canvas this size, for a dot drawn at this scale.
function ns.MapDotOffset(x, y, width, height, scale)
    scale = (type(scale) == "number" and scale > 0) and scale or 1
    return x * width / scale, -y * height / scale
end
ns:NewModule("mapGroup", function()
    local map = _G.WorldMapFrame
    local canvas = type(map) == "table" and ((map.ScrollContainer and map.ScrollContainer.Child) or (map.GetCanvas and map:GetCanvas()))
    if type(canvas) ~= "table" or not canvas.GetWidth then ns.mapGroupState = "this game client's world map has no canvas an add-on can draw on"; return end
    ns.mapGroupState = "on"
    local dots = {}
    local function Dot(i)
        local d = CreateFrame("Frame", nil, canvas)
        d:SetSize(12, 12)
        d:SetFrameLevel((canvas:GetFrameLevel() or 1) + 20)
        d.rim = d:CreateTexture(nil, "BACKGROUND")
        d.rim:SetAllPoints()
        d.rim:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMaskSmall")
        d.rim:SetVertexColor(0, 0, 0, 1)
        d.tex = d:CreateTexture(nil, "ARTWORK")
        d.tex:SetPoint("TOPLEFT", 2, -2)
        d.tex:SetPoint("BOTTOMRIGHT", -2, 2)
        d.tex:SetTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMaskSmall")
        d:EnableMouse(true)
        d:SetScript("OnEnter", function(self)
            if not self.name then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(self.name, self.r or 1, self.g or 1, self.b or 1)
            GameTooltip:Show()
        end)
        d:SetScript("OnLeave", function() GameTooltip:Hide() end)
        dots[i] = d
        return d
    end
    local function Update()
        local shown = 0
        local mapID = map.GetMapID and map:GetMapID()
        if type(mapID) == "number" and not Secret(mapID) then
            local w, h, scale = canvas:GetWidth(), canvas:GetHeight(), canvas.GetScale and canvas:GetScale() or 1
            if type(w) == "number" and type(h) == "number" then
                local size = (type(scale) == "number" and scale > 0) and (1 / scale) or 1
                for _, m in ipairs(ns:GroupMembers()) do
                    local x, y = Position(mapID, m.unit)
                    if x and (x > 0 or y > 0) then
                        shown = shown + 1
                        local d = dots[shown] or Dot(shown)
                        d:SetScale(size)
                        d:ClearAllPoints()
                        d:SetPoint("CENTER", canvas, "TOPLEFT", ns.MapDotOffset(x, y, w, h, size))
                        local r, g, b = 1, 1, 1
                        if m.class then local ok, cr, cg, cb = pcall(function() return ns:ClassRGB(m.class) end); if ok and type(cr) == "number" then r, g, b = cr, cg, cb end end
                        d.tex:SetVertexColor(r, g, b, 1)
                        d.name, d.r, d.g, d.b = m.name, r, g, b
                        d:Show()
                    end
                end
            end
        end
        for i = shown + 1, #dots do dots[i]:Hide() end
        return shown
    end
    ns.mapGroupTest = { Update = Update, dots = dots }
    ns:Every(0.5, "Group on the map", function()
        if map.IsShown and ns.Yes(map:IsShown()) then Update() end
    end)
end)

------------------------------------------------------------------------------------------
-- Minimap: right-click for the tracking menu, and the name of whoever pinged it.
------------------------------------------------------------------------------------------
-- The game's newer menu (a tracking button with OpenMenu, as WoW Forever's has: MiniMapTrackingButtonMixin with its
-- menu descriptions) is opened when it is there. A client without it keeps what this did before: its button is clicked.
function ns:OpenTrackingMenu()
    local cluster = _G.MinimapCluster
    local button = cluster and ((cluster.Tracking and cluster.Tracking.Button) or (cluster.TrackingFrame and cluster.TrackingFrame.Button))
    if type(button) == "table" and type(button.OpenMenu) == "function" then return pcall(button.OpenMenu, button) and "menu" or false end
    if type(button) == "table" and type(button.Click) == "function" then return pcall(button.Click, button) and "click" or false end
    return false
end
ns:NewModule("mapTracking", function()
    local mini = _G.Minimap
    if type(mini) ~= "table" or not mini.HookScript then return end
    pcall(mini.HookScript, mini, "OnMouseUp", ns:Guard("Tracking menu", function(_, button)
        if button == "RightButton" then ns.trackingOpened = ns:OpenTrackingMenu() end
    end))
end)
ns:NewModule("mapPing", function()
    local mini = _G.Minimap
    if type(mini) ~= "table" then return end
    local f = CreateFrame("Frame", nil, mini)
    f:SetSize(120, 14)
    f:SetPoint("TOP", mini, "TOP", 0, -14)
    f:SetFrameLevel((mini.GetFrameLevel and mini:GetFrameLevel() or 1) + 10)
    f.text = ns:NewText(f, 11, "CENTER")
    f.text:SetPoint("CENTER")
    if f.text.SetShadowOffset then f.text:SetShadowOffset(1, -1); f.text:SetShadowColor(0, 0, 0, 1) end
    f:Hide()
    f:SetScript("OnUpdate", function(self, elapsed)
        self.left = (self.left or 0) - (elapsed or 0)
        if self.left <= 0 then self:Hide() end
    end)
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "MINIMAP_PING")
    ev:SetScript("OnEvent", ns:Guard("Minimap ping", function(_, _, unit)
        if type(unit) ~= "string" or ns.Yes(UnitIsUnit(unit, "player")) then return end
        local name = UnitName(unit)
        if name == nil then return end
        if not pcall(f.text.SetText, f.text, name) then return end
        local r, g, b = 1, 1, 1
        local _, class = UnitClass(unit)
        if type(class) == "string" and not Secret(class) then local ok, cr, cg, cb = pcall(function() return ns:ClassRGB(class) end); if ok and type(cr) == "number" then r, g, b = cr, cg, cb end end
        f.text:SetTextColor(r, g, b)
        f.left = 3
        f:Show()
        ns.pingCount = (ns.pingCount or 0) + 1
    end))
end)
