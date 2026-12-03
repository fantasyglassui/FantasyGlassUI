local ns = _G.FantasyGlassUI
if type(ns) ~= "table" then return end

------------------------------------------------------------------------------------------
-- (14.5) More along the route (group B of the 14.5 ideas), each on the planner's and the guide's seams:
--   * a warning before you take an escort, a quest with a clock on it, or one that flags you for PvP;
--   * bag space before a long run of quests, with the junk worth selling first;
--   * after a death, the route planned again from where you come back to life, when that is far away;
--   * quests that flag you for PvP left out of the route (plannerAvoidPvP), unless you are flagged already;
--   * reading the route aloud muted in a zone of your choice (the panel's "..." menu).
-- Advice only: nothing here sells, abandons or travels for you.
------------------------------------------------------------------------------------------
local type, ipairs, pairs, tonumber, pcall, format, floor = type, ipairs, pairs, tonumber, pcall, string.format, math.floor

ns.PLANNER_ROUTE2_AHEAD = 2             -- steps after the one you are on that the warning looks at
ns.PLANNER_ROUTE2_LOOP = 4              -- quests to do before the next vendor that make a long run
ns.PLANNER_ROUTE2_LOOK = 25             -- steps looked at for that run, at most
ns.PLANNER_ROUTE2_BAG_FREE = 8          -- bag slots free at most for the bag line (3 or fewer: the vendor stop's job)
ns.PLANNER_ROUTE2_JUNK = 3              -- junk items named, at most
ns.PLANNER_ROUTE2_RES_YARDS = 150       -- back on your feet this far from where you died: the route is planned again

local function Num(v) if type(v) == "number" and not ns:IsSecret(v) then return v end end
local function Clean(s)
    if type(s) ~= "string" or ns:IsSecret(s) then return nil end
    s = ns.Trim((s:gsub("[|\r\n]", " ")))
    return s ~= "" and s or nil
end
local function Flag(fn, ...)
    if type(fn) ~= "function" then return false end
    local ok, v = pcall(fn, ...)
    return ok and ns.Is(v, true)
end
local function Planned(st) return type(st) == "table" and st.name ~= nil and st.name == ns.GUIDE_PLANNED end
local function QuestName(step)
    return Clean(step.title) or (tonumber(step.quest) and ("#" .. step.quest)) or "?"
end

------------------------------------------------------------------------------------------
-- Quests that flag you for PvP: their kill or loot targets are the other faction's people (PlannerSource.lua marks
-- the record rec.pvp). Left out unless Keep away from PvP quests is off, or you are flagged already (a PvP realm's
-- contested zone, or flagged by hand): then they stay, and the warning names them.
------------------------------------------------------------------------------------------
ns.plannerRoute2PvP = ns.plannerRoute2PvP or {}       -- { [questID] = true }: PvP quests the planner has seen kept
function ns.PlannerRoute2PvPKeep(rec, flagged, avoid)
    if type(rec) ~= "table" or not rec.pvp then return true end
    if avoid and not flagged then return false end
    if tonumber(rec.id) then ns.plannerRoute2PvP[rec.id] = true end
    return true
end
ns.PlannerHook("candidate", "route2PvP", function(rec, ctx, logged)
    if logged or type(rec) ~= "table" or not rec.pvp then return nil end   -- (one in your log stays: you took it)
    if type(ctx) == "table" and ctx.route2Flagged == nil then ctx.route2Flagged = Flag(UnitIsPVP, "player") end
    local avoid = not (type(ns.db) == "table" and ns.db.plannerAvoidPvP == false)
    if not ns.PlannerRoute2PvPKeep(rec, type(ctx) == "table" and ctx.route2Flagged, avoid) then return false end
    return nil
end)

------------------------------------------------------------------------------------------
-- Before you take it: an escort, a quest with a clock, a PvP quest (the step you are on and the next two)
------------------------------------------------------------------------------------------
-- The warning for the first such accept from `at` on, or nil. `timed(id)` -> seconds or nil; `escort(id)` and
-- `pvp(id)` -> true or false (the tests give their own).
function ns.PlannerRoute2Warning(steps, at, timed, escort, pvp)
    if type(steps) ~= "table" then return nil end
    at = tonumber(at) or 1
    for i = at, at + ns.PLANNER_ROUTE2_AHEAD do
        local s = steps[i]
        local q = type(s) == "table" and s.kind == "accept" and tonumber(s.quest)
        if q then
            local name = QuestName(s)
            local okT, secs = false, nil
            if type(timed) == "function" then okT, secs = pcall(timed, q) end
            secs = okT and tonumber(secs or nil) or nil              -- (no value at all is no clock)
            if type(escort) == "function" and escort(q) then
                return format(ns:Tr("Escort ahead: %s. Take it with full health and mana; it fails if the one you guard dies."), name)
            elseif secs and secs > 0 then
                return format(ns:Tr("Timed quest ahead: %s gives you %d min once taken. The route goes straight on."), name, math.max(1, floor(secs / 60 + 0.5)))
            elseif type(pvp) == "function" and pvp(q) then
                return format(ns:Tr("PvP ahead: %s has you fight the other faction, which flags you for PvP."), name)
            end
        end
    end
    return nil
end
local function IsEscort(q) return ns.PlannerIsEscort and ns.PlannerIsEscort({ id = q }) or false end
local function IsPvP(q) return ns.plannerRoute2PvP[q] == true end
ns.GuideRegisterLine("route2Warn", function(st, steps, at)
    if not (ns.GuideOn and ns:GuideOn()) then return nil end
    return ns.PlannerRoute2Warning(steps, at, ns.PlannerTimedQuest, IsEscort, IsPvP)
end)

------------------------------------------------------------------------------------------
-- Bag space before a long run of quests, and the junk worth selling first
------------------------------------------------------------------------------------------
-- How many quests to do from `at` on before the next vendor stop (or the end of the look).
function ns.PlannerRoute2RunLength(steps, at)
    local n = 0
    if type(steps) ~= "table" then return 0 end
    at = tonumber(at) or 1
    for i = at, math.min(#steps, at + ns.PLANNER_ROUTE2_LOOK - 1) do
        local s = steps[i]
        if type(s) == "table" then
            if s.kind == "vendor" then break end
            if s.kind == "do" then n = n + 1 end
        end
    end
    return n
end
-- The gray items in your bags, the most a vendor pays first: { { name, count, value, slots } }; nil when a read fails.
function ns.PlannerRoute2Junk()
    local C = C_Container
    if not (type(C) == "table" and C.GetContainerNumSlots and C.GetContainerItemInfo) then return nil end
    local byName, list = {}, {}
    for bag = 0, 4 do
        local okN, n = pcall(C.GetContainerNumSlots, bag)
        n = okN and Num(n) or 0
        for slot = 1, n do
            local ok, info = pcall(C.GetContainerItemInfo, bag, slot)
            if ok and type(info) == "table" and Num(info.quality) == 0 and not ns.Is(info.hasNoValue, true) then
                local id, count = Num(info.itemID), Num(info.stackCount) or 1
                local link = (type(info.hyperlink) == "string" and not ns:IsSecret(info.hyperlink)) and info.hyperlink or nil
                local name = link and ns.GetItemInfo and Clean((ns:GetItemInfo(link))) or (link and Clean(link:match("%[(.-)%]")))
                local okP, price = pcall(function() return (select(11, ns:GetItemInfo(link or id))) end)
                price = okP and Num(price) or 0
                name = name or (id and ("#" .. id))
                if name then
                    local e = byName[name]
                    if not e then e = { name = name, count = 0, value = 0, slots = 0 }; byName[name] = e; list[#list + 1] = e end
                    e.count, e.value, e.slots = e.count + count, e.value + price * count, e.slots + 1
                end
            end
        end
    end
    table.sort(list, function(a, b)
        if a.value ~= b.value then return a.value > b.value end
        return a.name < b.name
    end)
    return list
end
-- The bag line: `free` slots, `run` quests ahead, `junk` as PlannerRoute2Junk gives it. nil when there is room,
-- or so little that the vendor stop is already on its way (3 or fewer), or the run is short.
function ns.PlannerRoute2BagLine(free, run, junk)
    free, run = tonumber(free), tonumber(run) or 0
    if not free or free > ns.PLANNER_ROUTE2_BAG_FREE or free <= (ns.PLANNER_VENDOR_SLOTS or 3) or run < ns.PLANNER_ROUTE2_LOOP then return nil end
    local names = {}
    for i, e in ipairs(type(junk) == "table" and junk or {}) do
        if i > ns.PLANNER_ROUTE2_JUNK then break end
        names[#names + 1] = (e.count or 1) > 1 and format("%s x%d", e.name, e.count) or e.name
    end
    if #names == 0 then
        return format(ns:Tr("Bags: %d free before %d quests. Make room before you go."), free, run)
    end
    return format(ns:Tr("Bags: %d free before %d quests. Sell first: %s"), free, run, table.concat(names, ", "))
end
do
    local cache, cacheAt
    ns.GuideRegisterLine("route2Bags", function(st, steps, at)
        if not Planned(st) or (type(ns.db) == "table" and ns.db.plannerVendor == false) then return nil end
        local run = ns.PlannerRoute2RunLength(steps, at)
        if run < ns.PLANNER_ROUTE2_LOOP then return nil end
        local okT, now = pcall(GetTime)
        now = okT and Num(now) or 0
        if not cacheAt or now - cacheAt > 3 then                  -- (the bags read at most every 3 s: the panel draws often)
            cacheAt = now
            local free = ns.PlannerBagFree and ns.PlannerBagFree()
            local junk = (free and free <= ns.PLANNER_ROUTE2_BAG_FREE) and ns.PlannerRoute2Junk() or nil
            cache = { free = free, junk = junk }
        end
        return ns.PlannerRoute2BagLine(cache.free, run, cache.junk)
    end)
end

------------------------------------------------------------------------------------------
-- After a death: back on your feet far from where you fell (a spirit healer, a soulstone, a graveyard), the
-- route is planned again from there. Near your body it simply goes on.
------------------------------------------------------------------------------------------
-- Is `b` far enough from `a` (each { map, x, y }) to plan again? A different continent is; a place that can't be
-- placed is not (the route then goes on as it was).
function ns.PlannerRoute2FarFrom(a, b)
    if type(a) ~= "table" or type(b) ~= "table" or not ns.PlannerWorldPos then return false end
    local ca, ax, ay = ns.PlannerWorldPos(a.map, a.x, a.y)
    local cb, bx, by = ns.PlannerWorldPos(b.map, b.x, b.y)
    if ca == nil or cb == nil then return false end
    if ca ~= cb then return true end
    return ((ax - bx) ^ 2 + (ay - by) ^ 2) ^ 0.5 >= ns.PLANNER_ROUTE2_RES_YARDS
end
do
    local fell                                                  -- where you died (until you are back on your feet)
    local function Here()
        if not ns.GuideHere then return nil end
        local map, x, y = ns.GuideHere()
        if map and x and y then return { map = map, x = x, y = y } end
    end
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Planner death", function(_, event)
        if event == "PLAYER_DEAD" then
            fell = Here() or false
            if ns.GuideRedraw then ns:GuideRedraw() end
            return
        end
        if Flag(UnitIsDeadOrGhost, "player") then                -- (released: a ghost on the way back)
            if ns.GuideRedraw then ns:GuideRedraw() end
            return
        end
        local from = fell
        fell = nil
        if ns.GuideRedraw then ns:GuideRedraw() end
        local st = ns.GuideState and ns.GuideState()
        if not (from and Planned(st) and ns:GuideOn()) then return end
        local now = Here()
        if now and ns.PlannerRoute2FarFrom(from, now) and ns.PlannerReplan then ns:PlannerReplan("resurrected") end
    end))
end
ns.GuideRegisterLine("route2Dead", function(st)
    if not Planned(st) or not Flag(UnitIsGhost, "player") then return nil end
    return ns:Tr("Dead: the route goes on from where you come back to life.")
end)

------------------------------------------------------------------------------------------
-- Reading the route aloud, muted in a zone (kept for the character: ns.root.planner[char].speakMuted[zoneMap])
------------------------------------------------------------------------------------------
local function MutedList(create)
    local rec = ns.PlannerCharRecord and ns.PlannerCharRecord(create)
    if type(rec) ~= "table" then return nil end
    if type(rec.speakMuted) ~= "table" then
        if not create then return nil end
        rec.speakMuted = {}
    end
    return rec.speakMuted
end
-- The zone you are in: its map and name, or nil.
local function HereZone()
    local map = ns.GuideHere and ns.GuideHere()
    if not (map and ns.PlannerRoute2Zone) then return nil end
    return ns.PlannerRoute2Zone(map)
end
-- Is reading the route aloud muted where you are (or in `zone`)?
function ns.PlannerRoute2Muted(zone)
    zone = zone or HereZone()
    local list = zone and MutedList(false)
    return (list and list[zone] == true) and true or false
end
function ns.PlannerRoute2SetMuted(zone, on)
    if type(zone) ~= "number" then return end
    local list = MutedList(on and true or false)
    if list then list[zone] = on and true or nil end
end
local function SpeakOn() return type(ns.db) == "table" and ns.db.readDialog and ns.db.plannerSpeak ~= false end
ns.GuideRegisterAction("panel", "route2Mute", function()
    local zone, name = HereZone()
    name = name or "?"
    return format(ns:Tr(ns.PlannerRoute2Muted(zone) and "Read the route aloud in %s again" or "Stop reading the route aloud in %s"), name)
end, function()
    local zone, name = HereZone()
    if not zone then return end
    local muted = not ns.PlannerRoute2Muted(zone)
    ns.PlannerRoute2SetMuted(zone, muted)
    ns:Print(muted and "The route is not read aloud in %s." or "The route is read aloud in %s again.", name or "?")
end, function() return SpeakOn() and HereZone() ~= nil end)

ns.FolderFileDone("planner", "PlannerRoute2.lua")
