local _, ns = ...

------------------------------------------------------------------------------------------
-- (15.0) Profession levelling records, for the levelling planner (/fgui profplan, the gold folder's
-- GoldProfPlan.lua). Light, and in the main add-on, since the folder is not loaded when a profession opens:
--   * your own profession window: each recipe it lists (known, or shown as one to learn) with its
--     materials and what it makes, and for the known ones the colour the game gives it at your skill now.
--     Each colour seen narrows where the recipe turns yellow, green and grey, so the plan gets sharper
--     as you level;
--   * a profession trainer: the skill each recipe (and each rank) needs, and what it costs.
-- ns.root.goldChars[charKey].profLevel[profession] = { skill, max, day,
--   recipes = { [recipeID] = { name, out, nMin, nMax, reagents = { { id, need } }, known, ups, lo = {}, hi = {}, first } },
--   trainer = { [name] = { learn, cost, out } }, ranks = { { name, learn, cost } } }
-- Nothing here learns, buys or crafts.
------------------------------------------------------------------------------------------
local Secret = function(v) return ns:IsSecret(v) end
local huge, floor = math.huge, math.floor
local RECIPES_CAP, TRAINER_CAP = 400, 300

local function Num(v)
    if Secret(v) or type(v) ~= "number" or v ~= v or v == huge or v == -huge then return nil end
    return v
end
local function Str(v)
    if Secret(v) or type(v) ~= "string" or v == "" then return nil end
    return v
end
local function Call(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c = pcall(fn, ...)
    if not ok or Secret(a) then return nil end
    return a, b, c
end
local function InFight()
    local ok, v = pcall(InCombatLockdown)
    return ok and ns.Yes(v)
end
local function Yield() if ns.GoldYield then ns.GoldYield() end end

-- This character's profession records; made only when `create` is set.
function ns.ProfLevelStore(create, key)
    local root = type(ns.root) == "table" and ns.root or nil
    if not root then return nil end
    if type(root.goldChars) ~= "table" then
        if not create then return nil end
        root.goldChars = {}
    end
    key = key or ns:CharKey()
    local rec = root.goldChars[key]
    if type(rec) ~= "table" then
        if not create then return nil end
        rec = {}
        root.goldChars[key] = rec
    end
    if type(rec.profLevel) ~= "table" then
        if not create then return nil end
        rec.profLevel = {}
    end
    return rec.profLevel
end

-- One colour seen at one skill: 0 orange, 1 yellow, 2 green, 3 grey. Threshold k (1 yellow, 2 green, 3 grey)
-- is above every skill seen under it (lo[k]) and at or below every skill seen at or past it (hi[k]).
function ns.ProfLevelObserve(r, skill, diff)
    skill, diff = Num(skill), Num(diff)
    if type(r) ~= "table" or not skill or not diff or diff < 0 or diff > 3 or diff ~= floor(diff) then return false end
    r.lo = type(r.lo) == "table" and r.lo or {}
    r.hi = type(r.hi) == "table" and r.hi or {}
    for k = 1, 3 do
        if diff >= k then
            if not Num(r.hi[k]) or skill < r.hi[k] then r.hi[k] = skill end
        else
            if not Num(r.lo[k]) or skill > r.lo[k] then r.lo[k] = skill end
        end
    end
    if type(r.first) ~= "table" or not Num(r.first[1]) or skill < r.first[1] then r.first = { skill, diff } end
    return true
end

------------------------------------------------------------------------------------------
-- The profession window
------------------------------------------------------------------------------------------
local function OwnWindow()
    local T = C_TradeSkillUI
    if type(T) ~= "table" or not ns.Yes(Call(T.IsTradeSkillReady)) then return false end
    if ns.Yes(Call(T.IsTradeSkillLinked)) or ns.Yes(Call(T.IsTradeSkillGuild)) or ns.Yes(Call(T.IsNPCCrafting)) then return false end
    return true
end
-- The open profession: its name, skill and the cap of its rank.
local function OpenProfession()
    local T = C_TradeSkillUI
    local base = Call(T.GetBaseProfessionInfo)
    local prof = type(base) == "table" and Str(base.professionName) or nil
    local skill, max
    for _, getter in ipairs({ T.GetChildProfessionInfo, T.GetBaseProfessionInfo }) do
        local p = Call(getter)
        if type(p) == "table" and Num(p.skillLevel) and Num(p.maxSkillLevel) and p.maxSkillLevel > 0 then
            skill, max = p.skillLevel, p.maxSkillLevel
            prof = prof or Str(p.professionName)
            break
        end
    end
    return prof, skill, max
end
local function Reagents(s)
    local out, incomplete = {}, false
    for _, slot in ipairs(type(s.reagentSlotSchematics) == "table" and s.reagentSlotSchematics or {}) do
        if type(slot) == "table" then
            local rt = slot.reagentType
            if Secret(rt) or Secret(slot.required) then incomplete = true
            elseif rt == nil or rt == 1 or ns.Is(slot.required, true) then
                local first = type(slot.reagents) == "table" and slot.reagents[1]
                local id = type(first) == "table" and Num(first.itemID)
                local need = Num(slot.quantityRequired)
                if not id or not need then incomplete = true
                elseif need > 0 then out[#out + 1] = { id = id, need = need } end
            end
        end
    end
    return out, incomplete
end

local function ReadWindow()
    if InFight() or not OwnWindow() then return end
    local T = C_TradeSkillUI
    local prof, skill, max = OpenProfession()
    local ids = Call(T.GetAllRecipeIDs)
    if not prof or not skill or type(ids) ~= "table" then return end
    local store = ns.ProfLevelStore(true)
    if not store then return end
    local p = type(store[prof]) == "table" and store[prof] or {}
    store[prof] = p
    p.skill, p.max, p.day = skill, max, ns.Today()
    p.recipes = type(p.recipes) == "table" and p.recipes or {}
    local n = 0
    for _ in pairs(p.recipes) do n = n + 1 end
    for _, id in ipairs(ids) do
        id = Num(id)
        local info = id and Call(T.GetRecipeInfo, id)
        if type(info) == "table" then
            local r = p.recipes[id]
            if not r and n < RECIPES_CAP then
                local s = Call(T.GetRecipeSchematic, id, false)
                local out = type(s) == "table" and Num(s.outputItemID)
                local reagents, incomplete = {}, true
                if type(s) == "table" then reagents, incomplete = Reagents(s) end
                local name = Str(info.name) or (type(s) == "table" and Str(s.name))
                if name and not incomplete and #reagents > 0 then
                    local nMin = Num(type(s) == "table" and s.quantityMin) or 1
                    local nMax = Num(type(s) == "table" and s.quantityMax) or nMin
                    r = { name = name, out = out, nMin = math.max(1, nMin), nMax = math.max(nMin, nMax), reagents = reagents }
                    p.recipes[id] = r
                    n = n + 1
                end
            end
            if r then
                r.known = ns.Is(info.learned, true) or nil
                r.ups = Num(info.numSkillUps) or r.ups
                if r.known then ns.ProfLevelObserve(r, skill, info.relativeDifficulty) end
            end
        end
        Yield()
    end
end

------------------------------------------------------------------------------------------
-- A profession trainer: the skill each recipe and rank needs, and its cost
------------------------------------------------------------------------------------------
-- One service, as read: name, its skill line, the skill it needs, cost, what it makes. Stored in `store`.
-- A service that makes nothing and is named after its profession ("Journeyman Tailoring") is a rank.
function ns.ProfLevelTrainerKeep(store, name, line, learn, cost, out)
    name, line, learn = Str(name), Str(line), Num(learn)
    if type(store) ~= "table" or not name or not line or not learn then return false end
    local p = type(store[line]) == "table" and store[line] or {}
    store[line] = p
    p.trainer = type(p.trainer) == "table" and p.trainer or {}
    p.ranks = type(p.ranks) == "table" and p.ranks or {}
    if not Num(out) and name ~= line and name:sub(-#line) == line then
        for _, r in ipairs(p.ranks) do if r.name == name then r.learn, r.cost = learn, Num(cost) or 0; return true end end
        p.ranks[#p.ranks + 1] = { name = name, learn = learn, cost = Num(cost) or 0 }
        table.sort(p.ranks, function(a, b) return a.learn < b.learn end)
        return true
    end
    local n = 0
    for _ in pairs(p.trainer) do n = n + 1 end
    if not p.trainer[name] and n >= TRAINER_CAP then return false end
    p.trainer[name] = { learn = learn, cost = Num(cost) or 0, out = Num(out) }
    return true
end
local function ReadTrainer()
    if InFight() or not ns.Yes(Call(IsTradeskillTrainer)) then return end
    local total = Num(Call(GetNumTrainerServices)) or 0
    local store
    for i = 1, math.min(total, 400) do
        local name, a, b = Call(GetTrainerServiceInfo, i)
        local kind = (a == "available" or a == "unavailable" or a == "used") and a or b
        if Str(name) and kind ~= "header" then
            local skillName, learn = Call(GetTrainerServiceSkillReq, i)
            local line = Str((Call(GetTrainerServiceSkillLine, i))) or Str(skillName)
            local link = Str((Call(GetTrainerServiceItemLink, i)))
            local out = link and tonumber(link:match("item:(%d+)")) or nil
            if line and Num(learn) then
                store = store or ns.ProfLevelStore(true)
                if store then ns.ProfLevelTrainerKeep(store, name, line, learn, Call(GetTrainerServiceCost, i), out) end
            end
        end
        Yield()
    end
end

if ns:ReforgedRecorderWanted("FantasyGlassUI_Gold") then
    local ev, gen = CreateFrame("Frame"), 0
    for _, e in ipairs({ "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "TRAINER_SHOW", "TRAINER_UPDATE" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Profession levelling records", function(_, event)
        gen = gen + 1
        local mine = gen
        local trainer = event == "TRAINER_SHOW" or event == "TRAINER_UPDATE"
        ns:After(1, function()                                 -- (one read, a second after the list stops filling)
            if mine ~= gen or InFight() or not ns.GoldJob then return end
            ns.GoldJob(trainer and ReadTrainer or ReadWindow, trainer and "profLevelTrainer" or "profLevelWindow")
        end)
    end))
    ns.profLevelTest = { ReadWindow = ReadWindow, ReadTrainer = ReadTrainer }
end
