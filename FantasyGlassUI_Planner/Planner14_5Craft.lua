local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
------------------------------------------------------------------------------------------
-- (14.5) Professions on the route: crafting for skill. The planner already trains your professions (a stop at
-- the trainer when a skill reaches its cap: PlannerStops.lua) and gathers on the way (the nodes you have
-- gathered before: PlannerPath.lua). This adds the third part: when you carry everything a recipe that still
-- gives skill takes (the recipes kept when you last opened that profession's window: PlannerRecords' skill-ups),
-- a "Craft ..." step goes into the route where you are in town anyway: right after the first trainer, vendor,
-- mailbox or hearthstone step, or the plan's stop place; with none of those, at the end of the plan.
-- One step a profession (two at most), orange recipes first, then yellow, then green, as many as the skill
-- you can still gain at this rank needs (an orange one gives a point each time, a yellow about every second, a
-- green about every fourth), and never more than you can make or ns.PLANNER_CRAFT_MAX.
-- Advice only: the add-on never crafts. The switch: plannerCraft (the planner window, "Stops on the way").
------------------------------------------------------------------------------------------
local ipairs, pairs, type, tonumber = ipairs, pairs, type, tonumber
local floor, min, ceil = math.floor, math.min, math.ceil
local format = string.format

ns.PLANNER_CRAFT_MAX = 20               -- crafts one step asks for, at most
ns.PLANNER_CRAFT_PROFESSIONS = 2        -- professions with a craft step in one plan, at most
-- (15.0) Cooking and first aid: quick skill-ups on the way, each with a step of its own beside the two above
ns.PLANNER_CRAFT_SECONDARY = { [185] = true, [129] = true }
local GAIN = { [0] = 1, [1] = 0.5, [2] = 0.25 }            -- skill a craft gives, on average, by its colour
local TOWN = { train = true, vendor = true, mail = true, bind = true }

local function On() return not (ns.db and ns.db.plannerCraft == false) end
local Num = ns.PlannerReadNumber

-- How many times you can make a recipe with what you carry: { { item, need }, ... } -> n (0 when any is short).
-- count(item) -> how many you carry (nil: unreadable, so 0).
function ns.PlannerCraftable(reagents, count)
    if type(reagents) ~= "table" or #reagents == 0 then return 0 end
    local required, n = {}, nil
    for _, r in ipairs(reagents) do
        local item, need = type(r) == "table" and tonumber(r[1]), type(r) == "table" and tonumber(r[2])
        if not (item and need and item >= 1 and item < math.huge and need > 0 and need < math.huge) then return 0 end
        required[item] = (required[item] or 0) + need
    end
    for item, need in pairs(required) do
        local have = Num(count(item)) or 0
        if have ~= have or have < 0 or have == math.huge then return 0 end
        local can = floor(have / need)
        n = n and min(n, can) or can
    end
    return n or 0
end

-- The craft for one profession: { name, count, prof } or nil. `kept`: the profession's kept skill-ups
-- ({ list = { { id, name, d, r } } }); `rank`, `maxRank`: its skill now.
function ns.PlannerCraftPick(kept, rank, maxRank, count)
    rank, maxRank = tonumber(rank), tonumber(maxRank)
    if type(kept) ~= "table" or type(kept.list) ~= "table" or not (rank and maxRank) or rank >= maxRank then return nil end
    local room = maxRank - rank
    for _, r in ipairs(kept.list) do
        local gain = type(r) == "table" and GAIN[tonumber(r.d)]
        if gain and type(r.name) == "string" then
            local can = ns.PlannerCraftable(r.r, count)
            if can > 0 then
                return { name = r.name, count = min(can, ceil(room / gain), ns.PLANNER_CRAFT_MAX) }
            end
        end
    end
    return nil
end

local function ItemCount(item)
    if type(C_Item) ~= "table" or type(C_Item.GetItemCount) ~= "function" then return 0 end
    local ok, n = pcall(C_Item.GetItemCount, item)
    return ok and Num(n) or 0
end

-- The craft steps for now: { step, ... } (each a "note" with its words and a stopKey).
function ns.PlannerCraftSteps()
    local rec = ns.PlannerCharRecord and ns.PlannerCharRecord(false)
    local kept = type(rec) == "table" and type(rec.skillUps) == "table" and rec.skillUps or nil
    if not kept or not ns.PlannerProfessions then return {} end
    local out, primary = {}, 0
    for _, p in ipairs(ns.PlannerProfessions() or {}) do
        local secondary = ns.PLANNER_CRAFT_SECONDARY[p.line] == true
        if secondary or primary < ns.PLANNER_CRAFT_PROFESSIONS then   -- (15.0: cooking and first aid beside the two)
            local mine = kept[p.name]
            if type(mine) ~= "table" then                         -- (kept under another name: matched by its skill line)
                for _, k in pairs(kept) do
                    if type(k) == "table" and tonumber(k.line) and k.line == p.line then mine = k; break end
                end
            end
            local pick = ns.PlannerCraftPick(mine, p.rank, p.maxRank, ItemCount)
            if pick then
                out[#out + 1] = { kind = "note", text = format(ns:Tr("Craft %d %s for %s skill (you carry what it takes)"), pick.count, pick.name, p.name),
                                  stopKey = "craft:" .. tostring(p.line) .. ":" .. tostring(p.rank), why = { craft = true } }
                if not secondary then primary = primary + 1 end
            end
        end
    end
    return out
end

-- Where in the route: after the first step in town (a trainer, vendor, mailbox or hearthstone step, or the stop
-- place's way there), else at the end. Returns the index to insert before.
function ns.PlannerCraftSlot(steps)
    for i, s in ipairs(steps) do
        if type(s) == "table" and (TOWN[s.kind] or (s.kind == "goto" and s.stopKey == "pace:stop")) then return i + 1 end
    end
    for i, s in ipairs(steps) do                              -- (the end: before the stop place's note, when there is one)
        if type(s) == "table" and s.kind == "note" and s.stopKey == "pace:stop" then return i end
    end
    return #steps + 1
end

-- "route": put the craft steps in, when the plan has any step at all.
local function RouteCraft(guide)
    if not On() or type(guide) ~= "table" or type(guide.steps) ~= "table" or #guide.steps == 0 then return end
    local adds = ns.PlannerCraftSteps()
    if #adds == 0 then return end
    local at = ns.PlannerCraftSlot(guide.steps)
    for n, s in ipairs(adds) do table.insert(guide.steps, at + n - 1, s) end
end
ns.PlannerHook("route", "craft14_5", RouteCraft)
ns.FolderFileDone("planner", "Planner14_5Craft.lua")
