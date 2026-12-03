local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (14.5) Class helpers.
-- Hunter pet and warlock demon helper (/fgui pet): a hunter's pet with its family, level, experience, happiness,
-- loyalty, training points, abilities, what it eats and which of your food it can have; a warlock's demons, which
-- you have and from which level the next one's quest comes, and your soul shards.
-- Pet care (petCare): when a hunter's pet drops below happy, one line in chat says what in your bags it can eat
-- (at most once every ten minutes, never in a fight). Feeding stays yours to do.
-- Reagent watch (reagentWatch): the class reagents you carry (Raid.lua's ns.CLASS_REAGENTS) say once when they run
-- low, and a merchant that sells one you are low on says so as its window opens. Buying stays yours to do.
------------------------------------------------------------------------------------------

local function Call(fn, ...)
    if type(fn) ~= "function" then return false end
    return pcall(fn, ...)
end
local function Count(id)
    local ok, n = Call(C_Item.GetItemCount, id)
    return (ok and type(n) == "number" and not Secret(n)) and n or nil
end
local function ItemName(id)
    local ok, n = Call(C_Item.GetItemNameByID, id)
    return (ok and type(n) == "string" and not Secret(n)) and n or format(ns:Tr("Item %d"), id)
end
local function Readable(v) return v ~= nil and not Secret(v) end

-- The warlock's demons: spell, the level its quest comes at, and its name.
ns.GOALS14_DEMONS = {
    { spell = 688, level = 1, name = "Imp" }, { spell = 697, level = 10, name = "Voidwalker" }, { spell = 712, level = 20, name = "Succubus" },
    { spell = 691, level = 30, name = "Felhunter" }, { spell = 5784, level = 40, name = "Felsteed" }, { spell = 1122, level = 50, name = "Infernal" },
    { spell = 18540, level = 60, name = "Doomguard" }, { spell = 23161, level = 60, name = "Dreadsteed" },
}
local SOUL_SHARD = 6265

-- The demons' lines (pure): known(spell) -> true, false or nil (the game does not say); level: yours.
-- Returns { { name, level, state = "have" | "ready" | "later" | "?" } } and the next one to get.
function ns.Goals14Demons(known, level)
    local out, nextOne = {}, nil
    for _, d in ipairs(ns.GOALS14_DEMONS) do
        local k = known(d.spell)
        local state = (k == true and "have") or (k == nil and "?") or ((level or 0) >= d.level and "ready") or "later"
        out[#out + 1] = { name = d.name, level = d.level, state = state }
        if not nextOne and (state == "ready" or state == "later") then nextOne = out[#out] end
    end
    return out, nextOne
end
local function SpellKnown(id)
    local S = C_SpellBook
    if not (type(S) == "table" and S.IsSpellKnown) then return nil end
    local ok, v = pcall(S.IsSpellKnown, id)
    if ok and type(v) == "boolean" and not Secret(v) then return v end
end

-- Pet food in your bags: { { id, name, n } } of what the pet can eat (nil where the game can't say).
local function PetFood()
    local P = C_PetInfo
    if not (type(P) == "table" and P.CanPetEatItem) then return nil end
    local out, seen, readable = {}, {}, false
    for bag = 0, 4 do
        local okN, slots = Call(C_Container.GetContainerNumSlots, bag)
        for slot = 1, (okN and tonumber(slots)) or 0 do
            local ok, info = Call(C_Container.GetContainerItemInfo, bag, slot)
            local id = ok and type(info) == "table" and info.itemID
            if type(id) == "number" and not Secret(id) and not seen[id] then
                seen[id] = true
                local okE, eats = pcall(P.CanPetEatItem, id)
                if okE and type(eats) == "boolean" then
                    readable = true
                    if eats then out[#out + 1] = { id = id, name = ItemName(id), n = Count(id) or 0 } end
                end
            end
        end
    end
    if not readable and next(seen) then return nil end
    table.sort(out, function(a, b) return a.n > b.n end)
    return out
end
ns.Goals14PetFood = PetFood

local HAPPY = { [1] = "unhappy", [2] = "content", [3] = "happy" }
local function Happiness()
    local ok, level, damage = Call(C_PetInfo and C_PetInfo.GetPetHappiness)
    if ok and type(level) == "number" and not Secret(level) then return level, (type(damage) == "number" and not Secret(damage)) and damage or nil end
end

function ns:ShowPetHelper()
    local _, class = UnitClass("player")
    local lines = {}
    local dim = ns:ToneHex("dim")
    local okL, level = pcall(UnitLevel, "player")
    level = (okL and type(level) == "number" and not Secret(level)) and level or 1
    if class == "WARLOCK" then
        local list, nextOne = ns.Goals14Demons(SpellKnown, level)
        for _, d in ipairs(list) do
            local right = (d.state == "have" and ns:SignalHex("good") .. ns:Tr("yours") .. "|r")
                or (d.state == "ready" and ns:SignalHex("warn") .. ns:Tr("ready: ask your class trainer for its quest") .. "|r")
                or (d.state == "later" and dim .. format(ns:Tr("from level %d"), d.level) .. "|r") or dim .. "?" .. "|r"
            lines[#lines + 1] = { left = ns:Tr(d.name), right = right }
        end
        local shards = Count(SOUL_SHARD)
        if shards then lines[#lines + 1] = { left = ItemName(SOUL_SHARD), right = tostring(shards) } end
        if nextOne then lines[#lines + 1] = { left = dim .. format(ns:Tr("Next: the %s at level %d."), ns:Tr(nextOne.name), nextOne.level) .. "|r" } end
        return ns:ShowList("PetHelper", "Your demons", lines, "Demons come from quests your class trainer gives from their level on.", 420, 300)
    end
    if class ~= "HUNTER" then ns:Print("The pet helper is for hunters and warlocks."); return false end
    if not ns.Yes(UnitExists("pet")) then
        lines[#lines + 1] = { left = level >= 10 and ns:Tr("No pet out. Tame one with Tame Beast (from level 10), or call yours.") or ns:Tr("Hunters tame their first pet at level 10, through their class trainer's quests."), wrap = true }
        return ns:ShowList("PetHelper", "Your pet", lines, nil, 420, 200)
    end
    local name = UnitName("pet")
    local family = UnitCreatureFamily and UnitCreatureFamily("pet")
    local plevel = UnitLevel("pet")
    lines[#lines + 1] = { left = ns:AccentHex() .. (Readable(name) and tostring(name) or ns:Tr("Your pet")) .. "|r",
        right = (Readable(family) and tostring(family) or "") .. (Readable(plevel) and ("  " .. format(ns:Tr("level %d"), plevel)) or "") }
    local okX, cur, need = Call(GetPetExperience)
    if okX and type(cur) == "number" and type(need) == "number" and Readable(cur) and Readable(need) and need > 0 then
        lines[#lines + 1] = { left = ns:Tr("Experience"), right = format("%d / %d", cur, need), bar = cur / need }
    end
    local mood, damage = Happiness()
    if mood then
        local right = ns:SignalHex(mood >= 3 and "good" or mood == 2 and "warn" or "bad") .. ns:Tr(HAPPY[mood] or "?") .. "|r"
        if damage then right = right .. dim .. "  " .. format(ns:Tr("%d%% damage"), damage) .. "|r" end
        lines[#lines + 1] = { left = ns:Tr("Happiness"), right = right }
    end
    local okY, loyalty = Call(C_PetInfo and C_PetInfo.GetPetLoyalty)
    if okY and Readable(loyalty) and (type(loyalty) == "number" or type(loyalty) == "string") then lines[#lines + 1] = { left = ns:Tr("Loyalty"), right = tostring(loyalty) } end
    local okT, total, spent = Call(C_PetInfo and C_PetInfo.GetPetTrainingPoints)
    if okT and type(total) == "number" and Readable(total) then
        local free = (type(spent) == "number" and Readable(spent)) and (total - spent) or total
        lines[#lines + 1] = { left = ns:Tr("Training points"), right = free > 0 and ns:SignalHex("good") .. format(ns:Tr("%d free"), free) .. "|r" or "0",
            tip = { ns:Tr("Training points"), ns:Tr("Spend them at the Beast Training window (from your spellbook) on abilities your pet knows ranks of.") } }
    end
    local okF, a, b, c, d, e, f = Call(C_PetInfo and C_PetInfo.GetPetFoodTypes)
    local foods = {}
    for _, t in ipairs(okF and { a, b, c, d, e, f } or {}) do if type(t) == "string" and not Secret(t) then foods[#foods + 1] = t end end
    if #foods > 0 then lines[#lines + 1] = { left = ns:Tr("Eats"), right = table.concat(foods, ", ") } end
    local mine = PetFood()
    if mine then
        if #mine == 0 then lines[#lines + 1] = { left = ns:SignalHex("warn") .. ns:Tr("Nothing in your bags it can eat.") .. "|r" } end
        for _, it in ipairs(mine) do lines[#lines + 1] = { left = "    " .. it.name, right = tostring(it.n), link = "item:" .. it.id } end
    end
    local abilities = {}
    for i = 1, 10 do
        local okA, aname, _, isToken = Call(GetPetActionInfo, i)
        if okA and type(aname) == "string" and not Secret(aname) and not isToken then abilities[#abilities + 1] = aname end
    end
    if #abilities > 0 then lines[#lines + 1] = { left = ns:Tr("Abilities"), right = table.concat(abilities, ", ") } end
    return ns:ShowList("PetHelper", "Your pet", lines, "Feeding, taming and training stay yours to do.", 440, 340)
end

-- When to remind (pure): state = { last = time, mood = last mood }. Returns true when the pet has just dropped below
-- happy and the last reminder was ten minutes or more ago.
function ns.Goals14PetRemind(state, mood, now)
    local before = state.mood
    state.mood = mood
    if not mood or mood >= 3 then return false end
    if before and before <= mood then return false end
    if state.last and now - state.last < 600 then return false end
    state.last = now
    return true
end

ns:NewModule("petCare", function()
    local _, class = UnitClass("player")
    if class ~= "HUNTER" then return end
    local state = {}
    local function Check()
        if InCombatLockdown() or not ns.Yes(UnitExists("pet")) then return end
        local mood = Happiness()
        if not ns.Goals14PetRemind(state, mood, GetTime()) then return end
        local food = PetFood()
        if food and food[1] then ns:Print("Your pet is %s: feed it %s (%d in your bags).", ns:Tr(HAPPY[mood]), food[1].name, food[1].n)
        elseif food then ns:Print("Your pet is %s, and you carry nothing it can eat.", ns:Tr(HAPPY[mood]))
        else ns:Print("Your pet is %s: feed it.", ns:Tr(HAPPY[mood])) end
    end
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "UNIT_HAPPINESS", "UNIT_PET", "PLAYER_REGEN_ENABLED" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Pet care", function() Check() end))
    ns:Every(30, "Pet care", Check)
    ns.petCareTest = { Check = Check, state = state }
end)

------------------------------------------------------------------------------------------
-- Reagent watch.
------------------------------------------------------------------------------------------
-- How many is low, by item (the rest: 5).
ns.GOALS14_RESTOCK = { [17020] = 10, [17028] = 10, [17029] = 10, [17026] = 2, [17030] = 2, [21177] = 20, [17033] = 2, [6265] = 3, [5140] = 5, [5530] = 5,
    [17031] = 3, [17032] = 3, [17034] = 2, [17035] = 2, [17036] = 2, [17037] = 2, [17038] = 2 }

-- What to say (pure): counts = { [id] = n }, seen = { [id] = true } (carried before), told = { [id] = true }.
-- Returns the ids now low that have not been said, and clears the told mark of those restocked.
function ns.Goals14ReagentsLow(counts, seen, told)
    local out = {}
    for id, n in pairs(counts) do
        local low = ns.GOALS14_RESTOCK[id] or 5
        if n > 0 then seen[id] = true end
        if n > low then told[id] = nil
        elseif seen[id] and not told[id] then told[id] = true; out[#out + 1] = id end
    end
    table.sort(out)
    return out
end

ns:NewModule("reagentWatch", function()
    local _, class = UnitClass("player")
    local list = ns.CLASS_REAGENTS and ns.CLASS_REAGENTS[class]
    if not list then return end
    local function Seen()
        if type(ns.root) ~= "table" then return {} end
        if type(ns.root.goals14Reagents) ~= "table" then ns.root.goals14Reagents = {} end
        local me = ns:CharKey()
        if type(ns.root.goals14Reagents[me]) ~= "table" then ns.root.goals14Reagents[me] = {} end
        return ns.root.goals14Reagents[me]
    end
    local told = {}
    local function Counts()
        local c = {}
        for _, id in ipairs(list) do local n = Count(id); if n then c[id] = n end end
        return c
    end
    local function Bags()
        for _, id in ipairs(ns.Goals14ReagentsLow(Counts(), Seen(), told)) do
            ns:Print("Running low: %s, %d left.", ItemName(id), Count(id) or 0)
        end
    end
    local function Merchant()
        if type(GetMerchantNumItems) ~= "function" or type(GetMerchantItemID) ~= "function" then return end
        local counts, seen = Counts(), Seen()
        local kept = (ns.db.restockOn and ns.SavedList) and ns:SavedList("restock") or {}     -- (on your restock list: bought for you already)
        local okN, n = pcall(GetMerchantNumItems)
        for i = 1, math.min(200, (okN and tonumber(n)) or 0) do
            local ok, id = pcall(GetMerchantItemID, i)
            if ok and type(id) == "number" and counts[id] and seen[id] and not kept[id] and counts[id] <= (ns.GOALS14_RESTOCK[id] or 5) then
                ns:Print("Restock: this merchant sells %s (you have %d). /fgui restock keeps some for you.", ItemName(id), counts[id])
            end
        end
    end
    local pending
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "BAG_UPDATE_DELAYED", "MERCHANT_SHOW", "PLAYER_ENTERING_WORLD" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Reagent watch", function(_, event)
        if event == "MERCHANT_SHOW" then Merchant(); return end
        if pending then return end
        pending = true
        ns:After(1, function() pending = nil; pcall(Bags) end)
    end))
    ns.reagentWatchTest = { Bags = Bags, Merchant = Merchant }
end)
