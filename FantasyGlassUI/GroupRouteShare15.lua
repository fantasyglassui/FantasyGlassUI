local ADDON, ns = ...
local routeAvailable = not ns.ReforgedRecorderWanted or ns:ReforgedRecorderWanted("FantasyGlassUI_Planner")

------------------------------------------------------------------------------------------
-- (15.0, idea 101) Group route sharing. With "Share my route step with my party" on (shareRoute, off as it
-- comes: sending is the owner's choice), the party leader's add-on tells the party which step of the guide it is
-- on: its kind, quest, map and place. Party members who use the add-on with "Show the leader's route step"
-- (followLeaderRoute, on) see it as one faint line on the guide panel, with the zone and how far it is, and
-- "Follow the leader's route" (the panel's menu, or /fgui guide leader) points their arrow there.
-- One hidden add-on message ("FGUI" prefix), PARTY only (never a raid, never chat), only when the step changes,
-- at most once every 5 s, never in a fight or during the game's chat lockdown. What is heard is read by one
-- pattern and checked: a known kind, plain numbers in range, a short title with no escape codes.
-- Message: GRS1:<kind>:<map>:<x>:<y>:<quest>:<title>   (x, y in tenths of a percent; empty when not known)
--          GRS1:-                                       (no step: the leader stopped following a guide)
------------------------------------------------------------------------------------------
local PREFIX, TAG = "FGUI", "GRS1:"
ns.ROUTE_SHARE_EVERY = 5               -- seconds between two messages, at the least
ns.ROUTE_SHARE_TITLE = 60              -- bytes of a title, at most
ns.ROUTE_SHARE_KEEP = 30 * 60          -- a heard step is forgotten after this long with no word
local format, floor, tonumber, type = string.format, math.floor, tonumber, type

-- A title as sent: no escape codes, control characters or line breaks, cut short (never half a letter). nil if empty.
function ns.RouteShareClean(s, most)
    if type(s) ~= "string" or ns:IsSecret(s) then return nil end
    most = most or ns.ROUTE_SHARE_TITLE
    s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|H.-|h", ""):gsub("|h", "")
    s = s:gsub("|", ""):gsub("%c", " "):gsub("%s+", " ")
    s = s:match("^%s*(.-)%s*$")
    if #s > most then s = s:sub(1, most):gsub("[\192-\255][\128-\191]*$", "") end
    return s ~= "" and s or nil
end
local function Whole(v, lo, hi)
    if type(v) ~= "number" or ns:IsSecret(v) or v ~= v then return nil end
    v = floor(v + 0.5)
    return (v >= lo and v <= hi) and v or nil
end
-- The message for a step (nil step: "no step"). `here`: the map the leader is on, for a step that names none.
function ns.RouteShareMessage(step, here)
    if type(step) ~= "table" then return TAG .. "-" end
    local kind = step.kind
    if type(kind) ~= "string" or not (ns.guideKinds and ns.guideKinds[kind]) or not kind:match("^%l+$") then return nil end
    local function Coordinate(v)
        if ns:IsSecret(v) or (type(v) ~= "number" and type(v) ~= "string") then return nil end
        local n = tonumber(v)
        return n and Whole(n * 10, 0, 1000) or nil
    end
    local x, y = Coordinate(step.x), Coordinate(step.y)
    local map = (x and y) and Whole(step.map or here, 1, 999999) or nil
    if not map then x, y = nil, nil end
    local quest = Whole(step.quest, 1, 9999999)
    local title = ns.RouteShareClean(step.title) or ns.RouteShareClean(step.text) or ns.RouteShareClean(step.dungeon) or ""
    return TAG .. table.concat({ kind, map or "", x or "", y or "", quest or "", title }, ":")
end
-- What a heard message says: a table { kind, map, x, y, quest, title }, false for "no step", nil when it is not one
-- or does not pass the checks.
function ns.RouteShareParse(text)
    if type(text) ~= "string" or ns:IsSecret(text) or #text > 200 or text:sub(1, #TAG) ~= TAG then return nil end
    if text == TAG .. "-" then return false end
    local kind, map, x, y, quest, title = text:match("^GRS1:(%l+):(%d*):(%d*):(%d*):(%d*):(.*)$")
    if not kind or not (ns.guideKinds and ns.guideKinds[kind]) or #kind > 12 then return nil end
    if #map > 6 or #x > 4 or #y > 4 or #quest > 7 then return nil end
    if #title > ns.ROUTE_SHARE_TITLE or title:find("[|%c]") then return nil end
    map, x, y, quest = tonumber(map), tonumber(x), tonumber(y), tonumber(quest)
    if (x == nil) ~= (y == nil) or (x and not map) then return nil end
    if (map and map < 1) or (x and (x > 1000 or y > 1000)) or (quest and quest < 1) then return nil end
    return { kind = kind, map = map, x = x and x / 10 or nil, y = y and y / 10 or nil, quest = quest, title = title ~= "" and title or nil }
end
-- May a message go now? `s`: { sent = last message, at = when }. Returns true, or the seconds to wait, or nil (nothing to send).
function ns.RouteShareDue(s, msg, now)
    if type(msg) ~= "string" or msg == s.sent then return nil end
    local wait = s.at and (s.at + ns.ROUTE_SHARE_EVERY - now) or 0
    if wait > 0 then return wait end
    return true
end
-- Yards from the player to a heard step (nil when on another map or not known).
local function Yards(info)
    if not (info and info.map and info.x and ns.MapPosition and ns.WayArrow) then return nil end
    local px, py = ns.MapPosition(info.map, "player")
    if not px then return nil end
    local w, h = 1000, 667
    if ns.MapWorldSize then w, h = ns.MapWorldSize(info.map) end
    local _, d = ns.WayArrow(px, py, info.x / 100, info.y / 100, w, h, 0)
    return (type(d) == "number" and d == d) and floor(d + 0.5) or nil
end
ns.RouteShareYards = Yards
-- The guide panel's line for a heard step: "Leader (Name): Turn in · The Fargodeep Mine · Elwynn Forest · 120 yd".
function ns.RouteShareLine(info, yards)
    if type(info) ~= "table" or not info.kind then return nil end
    local def = ns.guideKinds and ns.guideKinds[info.kind]
    local parts = { ns:Tr(def and def[3] or info.kind) }
    if info.title then parts[#parts + 1] = info.title elseif info.quest then parts[#parts + 1] = "#" .. info.quest end
    local zone = info.map and ns.MapName and ns.MapName(info.map)
    if zone then parts[#parts + 1] = zone end
    if type(yards) == "number" then parts[#parts + 1] = format("%d %s", yards, ns:Tr("yd")) end
    return format(ns:Tr("Leader (%s): %s"), tostring(info.from or "?"), table.concat(parts, " · "))
end

-- Sending (the leader) -------------------------------------------------------------------
local out = { sent = nil, at = nil, want = nil, waiting = false, members = 0 }
ns.routeShareOut = out
local function Members()
    local n = GetNumGroupMembers and GetNumGroupMembers()
    return (type(n) == "number" and not ns:IsSecret(n)) and n or 0
end
local function CanSend()
    if not routeAvailable or not (ns.db and ns.db.shareRoute == true) then return false end
    if not (C_ChatInfo and C_ChatInfo.SendAddonMessage) then return false end
    if not ns.Yes(IsInGroup and IsInGroup()) or ns.Yes(IsInRaid and IsInRaid()) then return false end   -- (a party only)
    return ns.Yes(UnitIsGroupLeader and UnitIsGroupLeader("player"))
end
local Try
Try = function()
    out.waiting = false
    if not CanSend() then return end
    local now = GetTime and GetTime() or 0
    local due = ns.RouteShareDue(out, out.want, now)
    if due == nil then return end
    if due ~= true then out.waiting = true; ns:After(due, Try); return end         -- (the throttle: the newest step, a little later)
    if InCombatLockdown() or ns:MessagingLocked() then return end                -- (after the fight, or out of the lockdown: the events below)
    local ok, result = pcall(C_ChatInfo.SendAddonMessage, PREFIX, out.want, "PARTY")
    if ok and result ~= false then out.sent, out.at = out.want, now end
end
-- The step you are on changed (the guide's advance hook), or you stopped following a guide.
function ns.RouteShareStep(step)
    local here = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    if ns:IsSecret(here) then here = nil end
    local msg = ns.RouteShareMessage(step, here)
    if not msg then return end
    out.want = msg
    if not out.waiting then Try() end
end
if routeAvailable and ns.GuideRegisterAdvance then
    ns.GuideRegisterAdvance("shareRoute", function(_, _, step) ns.RouteShareStep(step) end)
end

-- Hearing (a party member) ---------------------------------------------------------------
local function Roster()
    local list = {}
    for i = 1, 4 do
        local unit = "party" .. i
        local ok, name, realm = pcall(UnitName, unit)
        if ok and type(name) == "string" and not ns:IsSecret(name) and not ns:IsSecret(realm) then
            list[#list + 1] = { unit = unit, name = name, realm = type(realm) == "string" and realm or nil }
        end
    end
    return list
end
local following = false
local function Point(info)
    if not (info and info.x and info.map and ns.SetWaypoint) then return false end
    local label = format(ns:Tr("Leader (%s): %s"), tostring(info.from or "?"), info.title or ns:Tr((ns.guideKinds[info.kind] or {})[3] or info.kind))
    return ns:SetWaypoint(info.x, info.y, label, info.map, true) and true or false
end
local function Changed()
    if ns.GuideMarkDirty then ns.GuideMarkDirty() end
    if ns.GuideRedraw then pcall(ns.GuideRedraw, ns) end
end
-- A message heard: kept when it is from your party leader and passes the checks. True when kept.
function ns.RouteShareHeard(text, channel, sender, roster)
    if not (ns.db and ns.db.followLeaderRoute ~= false) then return false end
    if channel ~= "PARTY" or ns:IsSecret(sender) then return false end
    local info = ns.RouteShareParse(text)
    if info == nil then return false end
    local unit = ns.TypingUnitFor and ns.TypingUnitFor(sender, roster or Roster())
    if not unit or not ns.Yes(UnitIsGroupLeader and UnitIsGroupLeader(unit)) then return false end
    if info == false then
        ns.routeShareLeader = nil
    else
        info.unit, info.from, info.at = unit, (ns.GroupShortName and ns.GroupShortName(sender)) or sender, GetTime and GetTime() or 0
        ns.routeShareLeader = info
        if following then Point(info) end
    end
    Changed()
    return true
end
-- The heard step, while it is still the leader's and not too old.
function ns.RouteShareLeader()
    local info = ns.routeShareLeader
    if not info then return nil end
    local now = GetTime and GetTime() or 0
    if now - (info.at or 0) > ns.ROUTE_SHARE_KEEP or not ns.Yes(UnitIsGroupLeader and UnitIsGroupLeader(info.unit)) then
        ns.routeShareLeader, following = nil, false
        return nil
    end
    return info
end
-- Point the arrow at the leader's step, and again at each new one (false: stop). True when it points.
function ns.RouteShareFollow(on)
    if on == false then
        local was = following
        following = false
        if was and ns.waypoint and ns.waypoint.quiet and ns.ClearWaypoint then ns:ClearWaypoint(true) end
        return false
    end
    local info = ns.RouteShareLeader()
    if not info then ns:Print("Your party leader has not shared a route step."); return false end
    if not info.x then ns:Print("The leader's step has no place on the map."); return false end
    following = Point(info)
    if following then ns:Print("Following the leader's route. /fgui guide leader off stops it.") end
    return following
end
function ns.RouteShareFollowing() return following end

if routeAvailable and ns.GuideRegisterLine then
    ns.GuideRegisterLine("leaderRoute", function()
        if not (ns.db and ns.db.followLeaderRoute ~= false) then return nil end
        local info = ns.RouteShareLeader()
        return info and ns.RouteShareLine(info, Yards(info)) or nil
    end)
end
if routeAvailable and ns.GuideRegisterAction then
    ns.GuideRegisterAction("panel", "followLeaderRoute", function() return following and "Stop following the leader" or "Follow the leader's route" end,
        function() ns.RouteShareFollow(not following) end,
        function() local info = ns.db and ns.db.followLeaderRoute ~= false and ns.RouteShareLeader(); return info and info.x ~= nil or false end, true)
end
if routeAvailable and ns.GuideRegisterCommand then
    ns.GuideRegisterCommand("leader", function(rest)
        if type(rest) == "string" and rest:lower():match("^%s*off") then
            ns.RouteShareFollow(false)
            ns:Print("No longer following the leader's route.")
            return true
        end
        if not (ns.db and ns.db.followLeaderRoute ~= false) then
            ns:Print("\"Show the leader's route step\" is switched off.")
            return false
        end
        local info = ns.RouteShareLeader()
        local line = info and ns.RouteShareLine(info, Yards(info))
        if line then ns:PrintRaw(line) end
        return ns.RouteShareFollow(true)
    end)
end

if routeAvailable then
    local ev = CreateFrame("Frame")
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX) end
    for _, e in ipairs({ "CHAT_MSG_ADDON", "GROUP_ROSTER_UPDATE", "PARTY_LEADER_CHANGED", "PLAYER_REGEN_ENABLED", "ZONE_CHANGED_NEW_AREA" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Group route sharing", function(_, event, prefix, text, channel, sender)
        if event == "CHAT_MSG_ADDON" then
            if ns:IsSecret(prefix) or prefix ~= PREFIX or ns:IsSecret(text) or ns:IsSecret(channel) then return end
            if type(text) == "string" and text:sub(1, #TAG) == TAG then ns.RouteShareHeard(text, channel, sender) end
        elseif event == "PLAYER_REGEN_ENABLED" or event == "ZONE_CHANGED_NEW_AREA" then
            if out.want and not out.waiting then Try() end
        else
            local n = Members()                                           -- (someone joined, or a new leader: they hear the step you are on)
            if n == 0 then out.sent = nil
            elseif n > out.members or event == "PARTY_LEADER_CHANGED" then out.sent = nil end
            out.members = n
            if ns.routeShareLeader and not ns.RouteShareLeader() then Changed() end
            if out.want and not out.waiting then Try() end
        end
    end))
end
