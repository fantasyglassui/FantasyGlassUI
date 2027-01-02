local _, ns = ...

-- Secret values: in combat this client hides health, threat etc. from addons.
-- A secret value may be handed to SetValue/SetText but never compared or used in math.
function ns:IsSecret(v)
    if type(issecretvalue) == "function" then
        local ok, hidden = pcall(issecretvalue, v)
        if not ok or hidden ~= false then return true end
    end
    if type(v) == "table" and type(issecrettable) == "function" then
        local ok, hidden = pcall(issecrettable, v)
        if not ok or hidden ~= false then return true end
    end
    return false
end
-- (17.0) Which game this is: WoW: Forever (interface 16xxx, version 1.x) or retail World of Warcraft (interface
-- 120000 and up: retail 12.x). Read once, here, before any other file: ns.IsForever, ns.IsRetail, ns.interface, ns.clientName.
-- An unreadable build is neither (everything behaves as on Forever, as before).
do
    local version, toc
    if type(GetBuildInfo) == "function" then
        local ok, v, _, _, t = pcall(GetBuildInfo)
        if ok then version, toc = v, t end
    end
    toc = (not ns:IsSecret(toc)) and tonumber(toc) or nil
    version = (not ns:IsSecret(version)) and type(version) == "string" and version or nil
    ns.interface = toc
    ns.IsForever = toc ~= nil and toc >= 16000 and toc < 17000 and (version == nil or version:match("^1%.") ~= nil)
    ns.IsRetail = toc ~= nil and toc >= 120000 and toc < 1000000   -- (17.0) retail 12.x; an 11.x build reads as neither
    ns.clientName = ns.IsRetail and "Retail" or ns.IsForever and "WoW: Forever" or "unknown"
end
-- (17.0) Parts that cannot work on retail World of Warcraft, each with the one line the self-check shows. They are
-- not started there (ns:ReforgedFeatureAvailable), their folder is not loaded (ns:LoadFolder), and their switch is
-- left out of the options. Nothing here applies on WoW: Forever.
local RETAIL_PLANNER = "the quest planner and guides are made from WoW: Forever's quests and maps"
ns.RETAIL_OFF = {
    swingTimer = "retail has no swing timer events (PLAYER_SWING) and keeps the combat log from add-ons",
    planner = RETAIL_PLANNER, questGuide = RETAIL_PLANNER, minimapPlanner = RETAIL_PLANNER, shareRoute = RETAIL_PLANNER,
    followLeaderRoute = RETAIL_PLANNER, plannerGroupCode = RETAIL_PLANNER, plannerReplayPlan = RETAIL_PLANNER,
    plannerNextTrain = RETAIL_PLANNER, plannerTurninBatch = RETAIL_PLANNER, plannerAltLight = RETAIL_PLANNER,
}
-- The reason a part is off on this client, or nil when it may run here.
function ns:ClientOff(key)
    if not ns.IsRetail or type(key) ~= "string" then return nil end
    return ns.RETAIL_OFF[key]
end

-- WoW Forever stops add-ons messaging other players (add-on messages and chat) inside instances.
function ns:MessagingLocked()
    local fn = C_ChatInfo and C_ChatInfo.InChatMessagingLockdown
    if type(fn) ~= 'function' then return true end
    local ok, locked = pcall(fn)
    if not ok or ns:IsSecret(locked) or type(locked) ~= 'boolean' then return true end
    return locked
end
-- The same, said to the player when something they asked for could not be sent. True when locked.
function ns:SayMessagingLocked()
    if not ns:MessagingLocked() then return false end
    if ns.IsRetail then                                          -- (17.0) the same rule on retail World of Warcraft
        ns:Print("The game does not let add-ons send messages to other players here. Try again outside the instance.")
    else
        ns:Print("WoW Forever does not let add-ons send messages to other players here. Try again outside the instance.")
    end
    return true
end
-- Is this value plainly equal to that one? In combat the game hands add-ons values they may hold but
-- not look at, and comparing one of those is an error - even after a pcall that fetched it. So anything
-- the game returns about a unit, a spell or an item is compared through here: a hidden value is
-- simply "not equal".
function ns.Is(v, want)
    if ns:IsSecret(v) or ns:IsSecret(want) then return false end
    return v == want
end
-- Is this plainly a "yes"? A hidden yes/no cannot even be tested ("if afk then" is an error when the
-- game is hiding afk), so an answer from the game about a unit is tested through here: hidden is "no".
function ns.Yes(v)
    if ns:IsSecret(v) then return false end
    return v and true or false
end

-- (14.0) A region's draw layer as plain words, or nil: the game can hide it (a secret string) on its own windows in an
-- encounter, and comparing a hidden one stops the code.
function ns.DrawLayer(r)
    if type(r) ~= "table" or not r.GetDrawLayer then return nil end
    local ok, layer = pcall(r.GetDrawLayer, r)
    if not ok or ns:IsSecret(layer) or type(layer) ~= "string" then return nil end
    return layer
end

-- (14.5) One safe reader per kind, like ns.DrawLayer: each asks the game through a pcall and hands back plain values, or
-- nil when the game refused or hid the answer (in an encounter its own frames' colors, sizes, points and names can be
-- hidden, and type() of a hidden number is still "number": only ns:IsSecret tells). A caller never does maths on what the
-- game said without one of these.
local function Plain(v, kind)
    if ns:IsSecret(v) or type(v) ~= kind then return false end
    return kind ~= "number" or (v == v and math.abs(v) < math.huge)
end
local function Read(obj, method, ...)
    if ns.Usable and not ns:Usable(obj) then return nil end
    local fn = obj[method]
    if not Plain(fn, "function") then return nil end
    return fn(obj, ...)
end
local function Ask(obj, method, ...)
    if ns:IsSecret(obj) or type(obj) ~= "table" then return false end
    return pcall(Read, obj, method, ...)
end
-- A color getter's r, g, b, a ("GetVertexColor" by default; "GetStatusBarColor", "GetTextColor"...): nil if any is hidden.
function ns.SafeColor(obj, method)
    local ok, r, g, b, a = Ask(obj, method or "GetVertexColor")
    if not ok or not (Plain(r, "number") and Plain(g, "number") and Plain(b, "number")) then return nil end
    if not Plain(a, "number") then a = 1 end
    return r, g, b, a
end
-- Width and height as plain numbers, or nil.
function ns.SafeSize(obj)
    local okW, w = Ask(obj, "GetWidth")
    local okH, h = Ask(obj, "GetHeight")
    if not (okW and okH and Plain(w, "number") and Plain(h, "number")) then return nil end
    return w, h
end
function ns.SafeWidth(obj)
    local ok, w = Ask(obj, "GetWidth")
    if ok and Plain(w, "number") then return w end
end
function ns.SafeHeight(obj)
    local ok, h = Ask(obj, "GetHeight")
    if ok and Plain(h, "number") then return h end
end
-- An anchor (GetPoint(i)): point, relativeTo, relativePoint, x, y; nil if the game hid any of it.
function ns.SafePoint(obj, i)
    local ok, p, rel, rp, x, y = Ask(obj, "GetPoint", i or 1)
    if not ok or not Plain(p, "string") or ns:IsSecret(rel) or ns:IsSecret(rp) or (rp ~= nil and not Plain(rp, "string")) then return nil end
    if ns:IsSecret(x) or ns:IsSecret(y) or (x ~= nil and not Plain(x, "number")) or (y ~= nil and not Plain(y, "number")) then return nil end
    return p, rel, rp, x or 0, y or 0
end
-- A frame's name (GetName) as plain text, or nil.
function ns.SafeName(obj)
    local ok, n = Ask(obj, "GetName")
    if ok and Plain(n, "string") then return n end
end
-- Any other plain answer: ns.SafeNumber(bar, "GetValue"), ns.SafeText(fs, "GetText"), ns.SafeBool(f, "IsShown").
function ns.SafeNumber(obj, method, ...)
    local ok, v = Ask(obj, method, ...)
    if ok and Plain(v, "number") then return v end
end
function ns.SafeText(obj, method, ...)
    local ok, v = Ask(obj, method or "GetText", ...)
    if ok and Plain(v, "string") then return v end
end
function ns.SafeBool(obj, method, ...)
    local ok, v = Ask(obj, method, ...)
    if ok and not ns:IsSecret(v) and type(v) == "boolean" then return v end
    return nil
end

-- (14.5) Chat filters run inside the game's own chat handler, once for every line and every chat tab. One that errors
-- breaks that line, and one that hands back changed text while the game is hiding things puts our values where the
-- game's should be. So every filter of ours (names, keywords, links, spam) goes through this: in a boss fight, or when
-- any part of the line is hidden (who spoke, the text, its number), it steps aside and changes nothing, before reading
-- a thing; otherwise it runs in a pcall, and an error leaves the line as the game made it (counted, for support).
local inEncounter = false
do
    local f = CreateFrame("Frame")
    pcall(f.RegisterEvent, f, "ENCOUNTER_START")
    pcall(f.RegisterEvent, f, "ENCOUNTER_END")
    pcall(f.RegisterEvent, f, "PLAYER_ENTERING_WORLD")
    f:SetScript("OnEvent", function(_, event) inEncounter = (event == "ENCOUNTER_START") end)
end
function ns.InEncounter() return inEncounter end
ns.chatFilterErrors = {}
local function AnyHidden(...)
    for i = 1, select("#", ...) do if ns:IsSecret((select(i, ...))) then return true end end
    return false
end
function ns.SafeChatFilter(name, fn)
    local function Finish(ok, ...)
        if ok then return ... end
        ns.chatFilterErrors[name] = (ns.chatFilterErrors[name] or 0) + 1
        return false
    end
    return function(self, event, ...)
        if inEncounter or AnyHidden(event, ...) then return false end
        return Finish(pcall(fn, self, event, ...))
    end
end

-- Saved layout settings: accept legacy numeric strings, reject hidden and nonfinite
-- values, and normalize integer-only dimensions before clamping.
function ns.LayoutNumber(value, low, high, fallback, integer)
    if not ns:IsSecret(value) then
        local n = tonumber(value)
        if n and n == n and math.abs(n) < math.huge then
            if integer then n = math.floor(n + (integer == "floor" and 0 or 0.5)) end
            return math.max(low, math.min(high, n))
        end
    end
    return fallback
end

-- Common object-kind check used by three skinning modules. Unknown/hidden kinds are not textures.
function ns.IsTextureObject(obj)
    return ns.SafeText(obj, "GetObjectType") == "Texture"
end

-- Shared plain name reader for speech notes and nearby speaker matching.
function ns.ReadUnitName(unit)
    if type(UnitName) ~= "function" then return nil end
    local ok, name = pcall(UnitName, unit)
    if ok and type(name) == "string" and not ns:IsSecret(name) and name ~= "" then return name end
end

-- Shared gold farming position. The recorder and the optional Gold folder use
-- the same one-decimal percent coordinates and map-only fallback.
function ns.GoldFarmPosition()
    local function Number(v)
        if Plain(v, "number") then return v end
    end
    local ok, map = pcall(function() return C_Map and C_Map.GetBestMapForUnit("player") end)
    map = ok and Number(map)
    if not map then return nil end
    local here = { map = map }
    local got, x, y = pcall(function()
        local pos = C_Map.GetPlayerMapPosition(map, "player")
        if type(pos) == "table" and not ns:IsSecret(pos) and type(pos.GetXY) == "function" then return pos:GetXY() end
    end)
    x, y = got and Number(x), got and Number(y)
    if x and y and x > 0 and y > 0 then
        here.x, here.y = math.floor(x * 1000 + 0.5) / 10, math.floor(y * 1000 + 0.5) / 10
    end
    return here
end
