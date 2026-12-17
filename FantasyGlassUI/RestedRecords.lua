local _, ns = ...

------------------------------------------------------------------------------------------
-- (14.5) What the route planner's 14.5 pages learn as you play, kept in the main add-on so it is
-- recorded while the planner's folder is not loaded:
--   * rested experience: how it grows (5% of a level every 8 hours in an inn or a city, a quarter of
--     that anywhere else, up to a level and a half), and what each character had when it logged out,
--     and whether it was resting there (ns.root.planner[charKey].rest);
--   * the kind of each zone you entered, as the game says it ("contested", "friendly", "hostile"...:
--     ns.root.plannerZonePvP[zoneMap]), for the route's danger marks;
--   * the recipes of your professions that still give skill, with what they take
--     (ns.root.planner[charKey].skillUps), read when you open a profession window.
-- Nothing here sends, buys, crafts or moves anything. Every read is pcall'd and a hidden value is nothing.
------------------------------------------------------------------------------------------
local type, tonumber, ipairs, pcall = type, tonumber, ipairs, pcall
local floor, min, max = math.floor, math.min, math.max

local function Num(v) if type(v) == "number" and not ns:IsSecret(v) and v == v then return v end end
local function Str(v) if type(v) == "string" and not ns:IsSecret(v) and v ~= "" then return v end end
local function Call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c = pcall(fn, ...)
    if ok then return a, b, c end
end
local function Now() return Num(Call(time)) or 0 end
local function Rec(create) return ns.PlannerCharRecord and ns.PlannerCharRecord(create) or nil end

------------------------------------------------------------------------------------------
-- Rested experience
------------------------------------------------------------------------------------------
ns.PLANNER_RESTED_RATE = 0.05           -- of a level, every 8 hours in an inn or a city
ns.PLANNER_RESTED_AWAY = 0.25           -- outside one: this share of that
ns.PLANNER_RESTED_CAP = 1.5             -- the most you can have: a level and a half
local EIGHT_HOURS = 8 * 3600

-- The rested pool after `seconds` logged out (resting: in an inn or a city), never above the cap.
function ns.PlannerRestedForecast(pool, xpMax, seconds, resting)
    pool, xpMax, seconds = max(0, tonumber(pool) or 0), tonumber(xpMax), max(0, tonumber(seconds) or 0)
    if not xpMax or xpMax <= 0 then return pool end
    local rate = ns.PLANNER_RESTED_RATE * (resting and 1 or ns.PLANNER_RESTED_AWAY)
    return min(xpMax * ns.PLANNER_RESTED_CAP, pool + xpMax * rate * seconds / EIGHT_HOURS)
end

-- Seconds logged out until the pool is full (0: full already); nil when it can't be told.
function ns.PlannerRestedFullIn(pool, xpMax, resting)
    pool, xpMax = max(0, tonumber(pool) or 0), tonumber(xpMax)
    if not xpMax or xpMax <= 0 then return nil end
    local missing = xpMax * ns.PLANNER_RESTED_CAP - pool
    if missing <= 0 then return 0 end
    local rate = ns.PLANNER_RESTED_RATE * (resting and 1 or ns.PLANNER_RESTED_AWAY)
    return missing / (xpMax * rate) * EIGHT_HOURS
end

-- What the game says now: pool, xpMax, resting (true/false), level; nil when it can't say.
function ns.PlannerRestedNow()
    local xpMax = Num(Call(UnitXPMax, "player"))
    if not xpMax or xpMax <= 0 then return nil end
    local pool = Num(Call(GetXPExhaustion)) or 0           -- (nil from the game: no rest at all)
    local resting = Call(IsResting)
    return pool, xpMax, resting == true, Num(Call(UnitLevel, "player"))
end

-- Is this level the most a character can reach (rest does nothing there)?
function ns.PlannerMaxLevel(level)
    level = tonumber(level)
    local top = Num(Call(GetMaxLevelForPlayerExpansion)) or Num(Call(GetMaxPlayerLevel))
    return level ~= nil and top ~= nil and level >= top
end

-- Keep what this character has now (at logout, and every minute): its pool as a share of a level, resting or not.
function ns.PlannerRestedSave()
    local pool, xpMax, resting, level = ns.PlannerRestedNow()
    if not pool then return nil end
    local rec = Rec(true)
    if not rec then return nil end
    rec.rest = { share = floor(pool / xpMax * 1000 + 0.5) / 1000, resting = resting or nil, t = Now(), level = level }
    return rec.rest
end

-- A character's rested share of a level now, from what it kept when it was last played (forecast since then).
function ns.PlannerRestedShareOf(rest, now)
    if type(rest) ~= "table" or not tonumber(rest.share) then return nil end
    local away = max(0, (tonumber(now) or Now()) - (tonumber(rest.t) or 0))
    return ns.PlannerRestedForecast(rest.share, 1, away, rest.resting == true)
end

------------------------------------------------------------------------------------------
-- The kind of each zone you enter (the game's own word), for the danger marks
------------------------------------------------------------------------------------------
ns.PLANNER_ZONE_KINDS = { contested = true, friendly = true, hostile = true, sanctuary = true, combat = true, arena = true }

-- The zone map you stand in: the map the game gives, up through caves and buildings (mapType 4 and above) to it.
local function ZoneHere()
    local map = Num(Call(C_Map and C_Map.GetBestMapForUnit, "player"))
    for _ = 1, 4 do
        if not map then return nil end
        local info = Call(C_Map and C_Map.GetMapInfo, map)
        local kind = type(info) == "table" and Num(info.mapType) or nil
        if not kind or kind <= 3 then return map end
        map = Num(info.parentMapID)
    end
    return map
end

function ns.PlannerZoneKindSave()
    if type(ns.root) ~= "table" or not (C_PvP and C_PvP.GetZonePVPInfo) then return nil end
    local kind = Str((Call(C_PvP.GetZonePVPInfo)))
    local map = ZoneHere()
    if not map then return nil end
    if type(ns.root.plannerZonePvP) ~= "table" then ns.root.plannerZonePvP = {} end
    local store = ns.root.plannerZonePvP
    if kind and ns.PLANNER_ZONE_KINDS[kind] then store[map] = kind else store[map] = nil end   -- (nothing said: a zone of no side)
    return store[map]
end

------------------------------------------------------------------------------------------
-- Recipes that still give skill (crafting on the route)
------------------------------------------------------------------------------------------
ns.PLANNER_SKILLUP_CAP = 30            -- recipes kept per profession, the best for skill first
local reading = false
-- Is your own profession window open and filled (not a link, a guild's or an NPC's list)?
local function OwnTradeSkill()
    local T = C_TradeSkillUI
    if type(T) ~= "table" or Call(T.IsTradeSkillReady) ~= true then return false end
    for _, name in ipairs({ "IsTradeSkillLinked", "IsTradeSkillGuild", "IsNPCCrafting" }) do
        if Call(T[name]) == true then return false end
    end
    return true
end

-- The basic reagents of a recipe: { { id, need } }, or nil when one that counts can't be read.
local function Reagents(id)
    local s = Call(C_TradeSkillUI.GetRecipeSchematic, id, false)
    if type(s) ~= "table" or type(s.reagentSlotSchematics) ~= "table" then return nil end
    local out = {}
    for _, slot in ipairs(s.reagentSlotSchematics) do
        if type(slot) == "table" then
            local rt = slot.reagentType
            if ns:IsSecret(rt) or ns:IsSecret(slot.required) then return nil end
            if rt == nil or rt == 1 or slot.required == true then
                local first = type(slot.reagents) == "table" and slot.reagents[1]
                local item, need = type(first) == "table" and Num(first.itemID), Num(slot.quantityRequired)
                if not (item and need) then return nil end
                if need > 0 then out[#out + 1] = { item, need } end
            end
        end
    end
    return #out > 0 and out or nil
end

-- Read the open profession's recipes that still give skill: orange (0), yellow (1) and green (2), and keep them.
function ns.PlannerSkillUpsRead()
    if reading or not OwnTradeSkill() then return nil end
    local T = C_TradeSkillUI
    local base = Call(T.GetBaseProfessionInfo)
    local prof = type(base) == "table" and Str(base.professionName) or nil
    local ids = Call(T.GetAllRecipeIDs)
    if not prof or type(ids) ~= "table" then return nil end
    reading = true
    local found = {}
    for _, id in ipairs(ids) do
        id = Num(id)
        local info = id and Call(T.GetRecipeInfo, id)
        local diff = type(info) == "table" and Num(info.relativeDifficulty) or nil
        if diff and diff >= 0 and diff <= 2 and info.learned == true then
            local name, reagents = Str(info.name), Reagents(id)
            if name and reagents then found[#found + 1] = { id = id, name = name, d = diff, r = reagents } end
        end
    end
    reading = false
    table.sort(found, function(a, b) if a.d ~= b.d then return a.d < b.d end return a.id < b.id end)
    while #found > ns.PLANNER_SKILLUP_CAP do found[#found] = nil end
    local rec = Rec(true)
    if not rec then return nil end
    if type(rec.skillUps) ~= "table" then rec.skillUps = {} end
    rec.skillUps[prof] = { line = Num(base.parentProfessionID) or Num(base.professionID), t = Now(), list = found }
    return rec.skillUps[prof]
end

------------------------------------------------------------------------------------------
-- Events: logout and every minute (the rest), entering a zone (its kind), a profession window (its recipes)
------------------------------------------------------------------------------------------
if ns:ReforgedRecorderWanted("FantasyGlassUI_Planner") then
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_LOGOUT", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PLAYER_UPDATE_RESTING",
                         "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE" }) do pcall(ev.RegisterEvent, ev, e) end
    local waiting = false
    ev:SetScript("OnEvent", ns:Guard("Route planner records", function(_, event)
        if type(ns.root) ~= "table" then return end
        if event == "TRADE_SKILL_SHOW" or event == "TRADE_SKILL_LIST_UPDATE" then
            if waiting then return end
            waiting = true                                    -- (one read, a second after the list stops filling)
            ns:After(1, function()
                waiting = false
                if not (InCombatLockdown and InCombatLockdown()) then ns.PlannerSkillUpsRead() end
            end)
            return
        end
        if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then ns.PlannerZoneKindSave() end
        ns.PlannerRestedSave()
    end))
    ns:Every(60, "Planner rested", function()
        if type(ns.root) == "table" then ns.PlannerRestedSave() end
    end)
end
