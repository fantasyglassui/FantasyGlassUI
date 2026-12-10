local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (15.0) PvP: a battleground panel (each base or flag, what it is doing, and a bar for its
-- timer, with the game's score lines), the arena trinket from the game's own timer, an honor
-- tracker (per hour and per battleground), and a heads-up when an enemy player flagged for PvP
-- comes near in the open world. All read from what the game shows; nothing is sent or said.
------------------------------------------------------------------------------------------

local function Str(v) return type(v) == "string" and not Secret(v) and v or nil end
local function Num(v) return type(v) == "number" and not Secret(v) and v or nil end
local function InstanceKind()
    if not IsInInstance then return nil end
    local ok, inside, kind = pcall(IsInInstance)
    if not ok or Secret(inside) or Secret(kind) then return nil end
    return inside and kind or "none"
end

------------------------------------------------------------------------------------------
-- Battleground objectives and timers (ideas 111 and 112)
------------------------------------------------------------------------------------------
-- Whose a base is, from the map pin's art or words: "Alliance", "Horde" or nil.
function ns.BGOwner(atlas, description)
    local a = (Str(atlas) or ""):lower()
    if a:find("alliance", 1, true) then return "Alliance" end
    if a:find("horde", 1, true) then return "Horde" end
    local d = (Str(description) or ""):lower()
    local fa, fh = Str(FACTION_ALLIANCE), Str(FACTION_HORDE)
    if fa and d:find(fa:lower(), 1, true) then return "Alliance" end
    if fh and d:find(fh:lower(), 1, true) then return "Horde" end
    return nil
end
-- pois: { { id, name, description, atlas, left } } -> rows { name, owner, state, left }, timers first.
function ns.BGObjectiveRows(pois)
    local rows = {}
    for _, p in ipairs(pois) do
        local name = Str(p.name)
        if name and name ~= "" then
            local left = Num(p.left)
            rows[#rows + 1] = { id = p.id, name = name, owner = ns.BGOwner(p.atlas, p.description), state = Str(p.description),
                left = (left and left > 0) and left or nil }
        end
    end
    table.sort(rows, function(a, b)
        if (a.left ~= nil) ~= (b.left ~= nil) then return a.left ~= nil end
        if a.left and b.left and a.left ~= b.left then return a.left < b.left end
        return a.name < b.name
    end)
    return rows
end
-- A widget's words without the game's inline pictures.
function ns.BGWidgetText(text)
    text = Str(text)
    if not text then return nil end
    text = text:gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("^%s+", ""):gsub("%s+$", "")
    return text ~= "" and text or nil
end
local function MapPOIs()
    local out = {}
    if not (C_Map and C_Map.GetBestMapForUnit and C_AreaPoiInfo and C_AreaPoiInfo.GetAreaPOIForMap and C_AreaPoiInfo.GetAreaPOIInfo) then return out end
    local okM, map = pcall(C_Map.GetBestMapForUnit, "player")
    map = okM and Num(map)
    if not map then return out end
    local ok, ids = pcall(C_AreaPoiInfo.GetAreaPOIForMap, map)
    if not ok or type(ids) ~= "table" then return out end
    for i = 1, math.min(#ids, 30) do
        local id = Num(ids[i])
        local okI, info
        if id then okI, info = pcall(C_AreaPoiInfo.GetAreaPOIInfo, map, id) end
        if okI and type(info) == "table" then
            local left
            if C_AreaPoiInfo.GetAreaPOISecondsLeft then local okL, s = pcall(C_AreaPoiInfo.GetAreaPOISecondsLeft, id); if okL then left = Num(s) end end
            out[#out + 1] = { id = id, name = info.name, description = info.description, atlas = info.atlasName, left = left }
        end
    end
    return out
end
local function WidgetLines()
    local out = {}
    local W = C_UIWidgetManager
    if type(W) ~= "table" or not (W.GetTopCenterWidgetSetID and W.GetAllWidgetsBySetID) then return out end
    local okS, set = pcall(W.GetTopCenterWidgetSetID)
    set = okS and Num(set)
    if not set then return out end
    local ok, widgets = pcall(W.GetAllWidgetsBySetID, set)
    if not ok or type(widgets) ~= "table" then return out end
    local T = (Enum and type(Enum.UIWidgetVisualizationType) == "table") and Enum.UIWidgetVisualizationType or {}
    local ICON, BAR, DOUBLE = T.IconAndText or 0, T.StatusBar or 2, T.DoubleStatusBar or 3
    for i = 1, math.min(#widgets, 12) do
        local w = widgets[i]
        local id, kind = type(w) == "table" and Num(w.widgetID), type(w) == "table" and Num(w.widgetType)
        local text
        if id and kind == ICON and W.GetIconAndTextWidgetVisualizationInfo then
            local okI, info = pcall(W.GetIconAndTextWidgetVisualizationInfo, id)
            if okI and type(info) == "table" and info.shownState ~= 0 then text = ns.BGWidgetText(info.text) end
        elseif id and kind == BAR and W.GetStatusBarWidgetVisualizationInfo then
            local okI, info = pcall(W.GetStatusBarWidgetVisualizationInfo, id)
            if okI and type(info) == "table" and info.shownState ~= 0 then
                local v, m = Num(info.barValue), Num(info.barMax)
                text = ns.BGWidgetText(info.text) or ns.BGWidgetText(info.overrideBarText)
                if v and m and m > 0 then text = (text and (text .. "  ") or "") .. format("%d / %d", v, m) end
            end
        elseif id and kind == DOUBLE and W.GetDoubleStatusBarWidgetVisualizationInfo then
            local okI, info = pcall(W.GetDoubleStatusBarWidgetVisualizationInfo, id)
            if okI and type(info) == "table" and info.shownState ~= 0 then
                local l, r = Num(info.leftBarValue), Num(info.rightBarValue)
                if l and r then text = (ns.BGWidgetText(info.text) and (ns.BGWidgetText(info.text) .. "  ") or "") .. format("%d  -  %d", l, r) end
            end
        end
        if text then out[#out + 1] = text end
    end
    return out
end

do
    local ROWS = 10
    local f, forced = nil, false
    local longest = {}                                    -- (the most time we have seen on each timer: the bar's full length)
    local function Build()
        f = CreateFrame("Frame", "FantasyGlassUIBattleground15", UIParent, ns.template)
        f:SetSize(240, 40)
        f:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -230, -200)
        f:SetBackdrop(ns.BACKDROP)
        ns:Paint(f, "SetBackdropColor", "bg", 0.8)
        ns:Paint(f, "SetBackdropBorderColor", "@border", 1)
        ns:Dress(f, true)
        f.title = ns:NewText(f, 11, "LEFT", true)
        f.title:SetPoint("TOPLEFT", 8, -6)
        f.title:SetText(ns:Tr("Battleground"))
        ns:Paint(f.title, "SetTextColor", "@accent")
        f.score = ns:NewText(f, 10, "LEFT")
        f.score:SetPoint("TOPLEFT", 8, -22)
        f.score:SetPoint("RIGHT", f, "RIGHT", -8, 0)
        f.rows = {}
        for i = 1, ROWS do
            local bar = CreateFrame("StatusBar", nil, f)
            bar:SetStatusBarTexture(ns.BAR or ns.FLAT)
            bar:SetHeight(16)
            bar.bg = bar:CreateTexture(nil, "BACKGROUND")
            bar.bg:SetAllPoints()
            bar.bg:SetTexture(ns.FLAT)
            ns:Paint(bar.bg, "SetVertexColor", "trough", 0.9)
            bar.label = ns:NewText(bar, 10, "LEFT")
            bar.label:SetPoint("LEFT", 5, 0)
            bar.time = ns:NewText(bar, 10, "RIGHT")
            bar.time:SetPoint("RIGHT", -5, 0)
            ns:StarcutStyleBar(bar, false)
            bar:Hide()
            f.rows[i] = bar
        end
        f:Hide()
        local entry = ns:RegisterMovable(f, "bgPanel15", "Battleground objectives")
        if type(entry) == "table" then entry.offPage = true end
    end
    local SIDE = { Alliance = { 0.25, 0.5, 1 }, Horde = { 0.9, 0.2, 0.2 } }
    local function Draw()
        if not f then return 0 end
        local rows, lines = ns.BGObjectiveRows(MapPOIs()), WidgetLines()
        if ns.previewing and #rows == 0 then
            rows = { { id = -1, name = ns:Tr("Stables"), owner = "Alliance", state = ns:Tr("Controlled by the Alliance") },
                     { id = -2, name = ns:Tr("Lumber Mill"), owner = "Horde", left = 41, state = ns:Tr("In conflict") } }
            lines = { "450  -  390" }
        end
        f.score:SetText(table.concat(lines, "   "))
        local top = (#lines > 0) and -38 or -22
        local n = 0
        for i, bar in ipairs(f.rows) do
            local r = rows[i]
            if r then
                n = i
                bar:ClearAllPoints()
                bar:SetPoint("TOPLEFT", f, "TOPLEFT", 6, top - (i - 1) * 19)
                bar:SetPoint("RIGHT", f, "RIGHT", -6, 0)
                bar.label:SetText(r.name)
                local c = SIDE[r.owner or ""]
                if r.left then
                    longest[r.id or r.name] = math.max(longest[r.id or r.name] or 0, r.left)
                    bar:SetMinMaxValues(0, longest[r.id or r.name])
                    bar:SetValue(r.left)
                    bar.time:SetText(ns.Clock(r.left))
                else
                    longest[r.id or r.name] = nil
                    bar:SetMinMaxValues(0, 1); bar:SetValue(c and 1 or 0)
                    bar.time:SetText(r.state and r.state:sub(1, 28) or "")
                end
                if c then ns:Unpaint(bar, "SetStatusBarColor"); bar:SetStatusBarColor(c[1], c[2], c[3], r.left and 0.9 or 0.45)
                else ns:Paint(bar, "SetStatusBarColor", "@accent", 0.8) end
                bar:Show()
            else
                bar:Hide()
            end
        end
        local score = ns.BGScoreDraw and ns.BGScoreDraw(f, top - n * 19) or 0     -- (15.5) the score, with bgScore
        f:SetHeight(-top + 6 + n * 19 + score)
        return n
    end
    local function Want()
        return forced or ns.previewing or ns.moving or (ns.db and ns.db.bgPanel and InstanceKind() == "pvp")
    end
    local function Update()
        if not Want() then if f then f:Hide() end; return 0 end
        if not f then Build() end
        f:Show()
        return Draw()
    end
    function ns:ToggleBattlegroundPanel()
        forced = not (f and f:IsShown() and forced)
        Update()
        if forced and InstanceKind() ~= "pvp" then ns:Print("The battleground panel fills in once you are in a battleground.") end
        return forced
    end
    ns.bgPanelTest = { Update = Update, Draw = Draw, frame = function() return f end, Force = function(v) forced = v end }
    ns:Every(1, "Battleground objectives", function() if f and f:IsShown() or Want() then Update() end end)
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Battleground objectives", function() for k in pairs(longest) do longest[k] = nil end; Update() end))
end

------------------------------------------------------------------------------------------
-- Arena trinkets from the game's own timer (idea 113: the arena frames, their cast bars and the
-- trinket, interrupt and dispel icons are Arena.lua's; this gives the trinket its real time left).
------------------------------------------------------------------------------------------
-- spellID, start and duration (milliseconds) -> { id, ends } in GetTime() seconds, or nil.
function ns.ArenaTrinketFrom(spellID, start, duration)
    spellID, start, duration = Num(spellID), Num(start), Num(duration)
    if not (spellID and start and duration) or start <= 0 or duration <= 0 then return nil end
    return { id = spellID, ends = (start + duration) / 1000 }
end
do
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "ARENA_COOLDOWNS_UPDATE", "ARENA_CROWD_CONTROL_SPELL_UPDATE", "ARENA_OPPONENT_UPDATE" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Arena trinkets", function(_, event, unit)
        if not (ns.db and ns.db.enemyCDs) or type(ns.enemyCDs) ~= "table" then return end
        unit = Str(unit)
        if not unit or not unit:match("^arena%d$") or not C_PvP then return end
        if event == "ARENA_OPPONENT_UPDATE" then
            if C_PvP.RequestCrowdControlSpell then pcall(C_PvP.RequestCrowdControlSpell, unit) end
            return
        end
        if not C_PvP.GetArenaCrowdControlInfo then return end
        local ok, spellID, _, start, duration = pcall(C_PvP.GetArenaCrowdControlInfo, unit)
        if not ok then return end
        local t = ns.ArenaTrinketFrom(spellID, start, duration)
        local seen = ns.enemyCDs[unit] or {}
        if t then seen.trinket = t elseif seen.trinket and Num(spellID) then seen.trinket = nil end      -- (ready again)
        ns.enemyCDs[unit] = seen
    end))
end

------------------------------------------------------------------------------------------
-- Honor tracker (idea 114): honor this session and an hour, and per battleground (the last 20
-- kept for each of your characters).
------------------------------------------------------------------------------------------
-- How much honor came in between two readings of the honor bar (it starts again at each new level).
function ns.HonorDelta(old, new, oldMax)
    old, new, oldMax = Num(old), Num(new), Num(oldMax)
    if not old or not new then return 0 end
    if new >= old then return new - old end
    if oldMax and oldMax >= old then return (oldMax - old) + new end
    return new
end
function ns.HonorPerHour(honor, seconds)
    seconds = tonumber(seconds) or 0
    if seconds < 60 then return 0 end
    return math.floor((tonumber(honor) or 0) * 3600 / seconds + 0.5)
end
-- Keep a battleground's record (newest first, 20 at most).
function ns.HonorKeep(list, rec)
    table.insert(list, 1, rec)
    while #list > 20 do table.remove(list) end
    return list
end
local honor = { session = 0, since = nil, last = nil, lastMax = nil, bg = nil }
ns.honorTrack = honor
local function HonorLog()
    if type(ns.root) ~= "table" then return {} end
    if type(ns.root.honorLog) ~= "table" then ns.root.honorLog = {} end
    local key = ns:CharKey()
    local list = ns.root.honorLog[key]
    if type(list) ~= "table" then list = {}; ns.root.honorLog[key] = list end
    for i = #list, 1, -1 do                                             -- (saved data checked before use)
        local r = list[i]
        if type(r) ~= "table" or type(r.honor) ~= "number" or type(r.seconds) ~= "number" then table.remove(list, i) end
    end
    return list
end
local function ReadHonor()
    if not UnitHonor then return end
    local okV, v = pcall(UnitHonor, "player")
    local okM, m = pcall(UnitHonorMax, "player")
    v, m = okV and Num(v), okM and Num(m)
    if not v then return end
    if honor.last then
        local d = ns.HonorDelta(honor.last, v, honor.lastMax)
        if d > 0 and d < 100000 then
            honor.session = honor.session + d
            if honor.bg then honor.bg.honor = honor.bg.honor + d end
            if ns.HonorWeekAdd then pcall(ns.HonorWeekAdd, d) end            -- (15.5) the weekly honor goal
        end
    end
    honor.last, honor.lastMax = v, m
end
local function Zone()
    local kind = InstanceKind()
    if kind == "pvp" and not honor.bg then
        local zone = GetRealZoneText and Str(GetRealZoneText()) or "?"
        honor.bg = { zone = zone, honor = 0, start = GetTime(), at = time and time() or 0 }
    elseif kind ~= "pvp" and kind ~= nil and honor.bg then
        local b = honor.bg
        honor.bg = nil
        local seconds = GetTime() - b.start
        if seconds >= 60 then
            ns.HonorKeep(HonorLog(), { zone = b.zone, honor = b.honor, seconds = math.floor(seconds), at = b.at })
            if ns.PvPLogBattleground then pcall(ns.PvPLogBattleground, b.zone, b.honor, math.floor(seconds), b.at) end   -- (15.5) recent PvP fights
        end
    end
end
function ns:ShowHonor()
    ReadHonor()
    local now = GetTime()
    local lines = {}
    local secs = honor.since and (now - honor.since) or 0
    lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("This session") .. "|r",
        right = format(ns:Tr("%d honor, %d an hour"), honor.session, ns.HonorPerHour(honor.session, secs)) }
    if honor.bg then
        lines[#lines + 1] = { left = honor.bg.zone .. "  |cff9aa4b4" .. ns:Tr("now") .. "|r",
            right = format(ns:Tr("%d honor, %d an hour"), honor.bg.honor, ns.HonorPerHour(honor.bg.honor, now - honor.bg.start)) }
    end
    if ns.HonorGoalLines then for _, l in ipairs(ns.HonorGoalLines()) do lines[#lines + 1] = l end end   -- (15.5) the weekly goal
    local log = HonorLog()
    if #log > 0 then
        lines[#lines + 1] = { left = " " }
        lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("Last battlegrounds") .. "|r" }
        local total, spent = 0, 0
        for _, r in ipairs(log) do
            total, spent = total + r.honor, spent + r.seconds
            lines[#lines + 1] = { left = tostring(r.zone or "?") .. "  |cff9aa4b4" .. ns.Clock(r.seconds) .. "  " .. ns.Ago(((time and time()) or 0) - (tonumber(r.at) or 0)) .. "|r",
                right = format(ns:Tr("%d honor, %d an hour"), r.honor, ns.HonorPerHour(r.honor, r.seconds)) }
        end
        lines[#lines + 1] = { left = ns:Tr("Average"), right = format(ns:Tr("%d honor a battleground, %d an hour"), math.floor(total / #log + 0.5), ns.HonorPerHour(total, spent)) }
    end
    if UnitHonorLevel then
        local okL, lv = pcall(UnitHonorLevel, "player")
        lv = okL and Num(lv)
        if lv and honor.last and honor.lastMax then
            lines[#lines + 1] = { left = format(ns:Tr("Honor level %d"), lv), right = format("%d / %d", honor.last, honor.lastMax) }
        end
    end
    return ns:ShowList("Honor", "Honor", lines, "Honor from the game's honor bar, this session and per battleground.", 440, 360)
end
do
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "HONOR_XP_UPDATE", "PLAYER_PVP_KILLS_CHANGED", "CHAT_MSG_COMBAT_HONOR_GAIN" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Honor tracker", function(_, event)
        if not honor.since then honor.since = GetTime() end
        if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then ReadHonor(); Zone(); return end
        ns:After(0.5, function() pcall(ReadHonor) end)                       -- (the bar moves just after the message)
    end))
    ns.honorTest = { Read = ReadHonor, Zone = Zone, Log = HonorLog }
end

------------------------------------------------------------------------------------------
-- Enemy players near you in the open world (idea 116): a line on screen and a sound when one
-- flagged for PvP comes into view (their nameplate shows). Not in instances or while resting.
------------------------------------------------------------------------------------------
-- Should this one warn? (all values already read safely)
function ns.PvPNearWarn(isPlayer, isEnemy, flagged, canAttack, kind, resting)
    if kind ~= "none" or resting then return false end
    return isPlayer == true and isEnemy == true and flagged == true and canAttack == true
end
do
    local told, toldCount, last = {}, 0, -60
    local function Bool(fn, ...)
        if type(fn) ~= "function" then return nil end
        local ok, v = pcall(fn, ...)
        if not ok or Secret(v) then return nil end
        return v and true or false
    end
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "NAME_PLATE_UNIT_ADDED")
    ev:SetScript("OnEvent", ns:Guard("Enemy players near", function(_, _, unit)
        if not (ns.db and ns.db.pvpNearWarn) then return end
        unit = Str(unit)
        if not unit then return end
        if not ns.PvPNearWarn(Bool(UnitIsPlayer, unit), Bool(UnitIsEnemy, "player", unit), Bool(UnitIsPVP, unit),
            Bool(UnitCanAttack, "player", unit), InstanceKind(), Bool(IsResting)) then return end
        local name = Str(UnitName(unit))
        local now = GetTime()
        if name and told[name] and now - told[name] < 120 then return end          -- (the same player: once in two minutes)
        if now - last < 8 then return end
        last = now
        if name then
            if toldCount > 200 then told, toldCount = {}, 0 end                      -- (this session only, and kept small)
            told[name] = now; toldCount = toldCount + 1
        end
        local level = Num(UnitLevel(unit))
        local who = name and (name .. (level and level > 0 and (" (" .. level .. ")") or "")) or ns:Tr("someone")
        ns:Flash(ns:Tr("Enemy player near: %s"), 1, 0.35, 0.3, who)
        if PlaySound and SOUNDKIT then pcall(PlaySound, SOUNDKIT.RAID_WARNING or 8959) end
    end))
end
