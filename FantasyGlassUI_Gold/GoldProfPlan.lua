local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (15.0) Profession levelling planner (idea 41). /fgui profplan [profession] [skill]
-- The cheapest way from your skill now to the one you name, step by step ("120-135: make 18 × Heavy Linen
-- Bandage"), from the recipes you know and those a trainer showed you (ProfLevelRecords.lua keeps both), with
-- the materials your bags, bank and other characters already hold taken first, and the rest from its cheapest
-- source (the crafting queue's ns.MaterialSource: an auction, a vendor you have seen, a recipe of yours).
-- Where a recipe turns yellow, green and grey is learned from the colours the game showed you; until then it
-- is estimated. Each skill point goes to the recipe that costs least for it at that point, after what a vendor
-- pays for what it makes. Nothing is bought, learned or crafted: it is a list, and every click is yours.
------------------------------------------------------------------------------------------
local floor, ceil, max, min, huge = math.floor, math.ceil, math.max, math.min, math.huge
ns.PROF_PLAN_OFF = { 20, 35, 50 }          -- (an estimate: points from learning a recipe to yellow, green, grey)
ns.PROF_PLAN_RANK = 75                     -- (a rank's cap goes up this much when the next rank is trained)
local MAX_POINTS = 300

local function Num(v)
    if Secret(v) or type(v) ~= "number" or v ~= v or v == huge or v == -huge then return nil end
    return v
end
local function Str(v)
    if Secret(v) or type(v) ~= "string" or v == "" then return nil end
    return v
end

-- Where a recipe turns yellow, green and grey: { t1, t2, t3 }, and true when all three were seen (not estimated).
-- `learn`: the skill a trainer asks for it. Each estimate stays inside what the game's colours showed.
function ns.GoldProfThresholds(r, learn)
    r = type(r) == "table" and r or {}
    local lo = type(r.lo) == "table" and r.lo or {}
    local hi = type(r.hi) == "table" and r.hi or {}
    local OFF = ns.PROF_PLAN_OFF
    local L = Num(learn)
    if not L and type(r.first) == "table" and Num(r.first[1]) and Num(r.first[2]) then
        local d = min(3, max(0, r.first[2]))
        L = r.first[1] - (d == 0 and 0 or OFF[d])
    end
    L = L or 1
    local t, prev, sure = {}, L, true
    for k = 1, 3 do
        local g = L + OFF[k]
        local a, b = Num(lo[k]) and lo[k] + 1, Num(hi[k])
        if a and g < a then g = a end
        if b and g > b then g = b end
        if not (a and b and a == b) then sure = false end
        if g <= prev then g = prev + 1 end
        t[k], prev = g, g
    end
    return t, sure
end
-- The chance of a point from one craft at `skill`: 1 while orange, then falling to 0 at grey (the game's rule).
function ns.GoldProfChance(t, skill)
    if skill < t[1] then return 1 end
    if skill >= t[3] then return 0 end
    return (t[3] - skill) / (t[3] - t[1])
end
-- Its colour at `skill`: 0 orange, 1 yellow, 2 green, 3 grey.
function ns.GoldProfColour(t, skill)
    if skill < t[1] then return 0 elseif skill < t[2] then return 1 elseif skill < t[3] then return 2 end
    return 3
end

-- The plan. a = { from, to, cap (your rank's cap, or nil), prof = a ProfLevelRecords record, have(id) -> mine,
-- others; price(id) -> { price, ... } (cheapest source) or nil; value(id) -> copper a vendor pays for one made }.
-- Returns { steps = { { id, name, from, to, crafts, cost, colour, learnCost, known, sure } or { train, at, name, cost } },
-- reached, stuck (the skill where no recipe gives a point), learnCost, trainCost, craftCost }.
function ns.GoldProfPlan(a)
    local p = type(a) == "table" and type(a.prof) == "table" and a.prof or {}
    local from, to = Num(a and a.from), Num(a and a.to)
    local plan = { steps = {}, learnCost = 0, trainCost = 0, craftCost = 0, reached = from }
    if not from or not to or to <= from then return plan end
    to = min(to, from + MAX_POINTS)
    local trainer = type(p.trainer) == "table" and p.trainer or {}
    local byOut = {}
    for _, tr in pairs(trainer) do if type(tr) == "table" and Num(tr.out) then byOut[tr.out] = tr end end
    local cands = {}
    for id, r in pairs(type(p.recipes) == "table" and p.recipes or {}) do
        if Num(id) and type(r) == "table" and type(r.reagents) == "table" and #r.reagents > 0 then
            local tr = (not r.known) and (trainer[r.name] or (Num(r.out) and byOut[r.out])) or nil
            local learn = type(tr) == "table" and Num(tr.learn) or nil
            if r.known or learn then
                local t, sure = ns.GoldProfThresholds(r, learn)
                local made = ((Num(r.nMin) or 1) + (Num(r.nMax) or Num(r.nMin) or 1)) / 2
                cands[#cands + 1] = { id = id, r = r, learn = learn or -huge, cost = r.known and 0 or (Num(tr.cost) or 0), t = t, sure = sure,
                    ups = max(1, Num(r.ups) or 1), made = made }
            end
        end
    end
    table.sort(cands, function(x, y) return x.id < y.id end)
    local stock, prices, values = {}, {}, {}
    local function Stock(id)
        local s = stock[id]
        if not s then
            local mine, others = 0, 0
            if type(a.have) == "function" then mine, others = a.have(id) end
            s = { mine = max(0, Num(mine) or 0), alts = max(0, Num(others) or 0) }
            stock[id] = s
        end
        return s
    end
    local function Price(id)
        if prices[id] == nil then
            local src = type(a.price) == "function" and a.price(id) or nil
            prices[id] = (type(src) == "table" and Num(src.price) and src.price > 0) and src.price or false
        end
        return prices[id] or nil
    end
    local function Value(id)
        if not Num(id) then return 0 end
        if values[id] == nil then values[id] = max(0, Num(type(a.value) == "function" and a.value(id) or 0) or 0) end
        return values[id]
    end
    local learned, cap, last = {}, Num(a.cap), nil
    local ranks = type(p.ranks) == "table" and p.ranks or {}
    local s = from
    while s < to do
        if cap and s >= cap then                              -- (the next rank, from a trainer, before going on)
            local rank
            for _, r in ipairs(ranks) do
                if type(r) == "table" and Num(r.learn) and r.learn < cap + 1 and r.learn >= cap - ns.PROF_PLAN_RANK then rank = r end
            end
            local cost = rank and Num(rank.cost) or 0
            plan.steps[#plan.steps + 1] = { train = true, at = s, name = rank and Str(rank.name) or nil, cost = cost }
            plan.trainCost = plan.trainCost + cost
            cap, last = cap + ns.PROF_PLAN_RANK, nil
        end
        local best, bestCost, bestChance
        for _, c in ipairs(cands) do
            local chance = s >= c.learn and ns.GoldProfChance(c.t, s) or 0
            if chance > 0 then
                local per = 1 / (chance * c.ups)
                local cost, ok = 0, true
                for _, g in ipairs(c.r.reagents) do
                    local need = (Num(g.need) or 0) * per
                    local st = Stock(g.id)
                    local buy = need - min(need, st.mine + st.alts)
                    if buy > 0 then
                        local each = Price(g.id)
                        if not each then ok = false; break end
                        cost = cost + buy * each
                    end
                end
                if ok then
                    cost = max(0, cost - Value(c.r.out) * c.made * per)
                    if not learned[c.id] and c.cost > 0 then cost = cost + c.cost / max(1, c.t[2] - s) end
                    if not best or cost < bestCost - 1e-6 or (math.abs(cost - bestCost) <= 1e-6 and chance > bestChance) then
                        best, bestCost, bestChance = c, cost, chance
                    end
                end
            end
        end
        if not best then plan.stuck = s; break end
        local per = 1 / (bestChance * best.ups)
        for _, g in ipairs(best.r.reagents) do                -- (what you hold goes first)
            local st, need = Stock(g.id), (Num(g.need) or 0) * per
            local take = min(need, st.mine); st.mine = st.mine - take; need = need - take
            st.alts = st.alts - min(need, st.alts)
        end
        local firstUse = not learned[best.id]
        learned[best.id] = true
        if last and last.id == best.id then
            last.to, last.crafts, last.cost = s + 1, last.crafts + per, last.cost + bestCost
        else
            last = { id = best.id, name = Str(best.r.name) or "?", from = s, to = s + 1, crafts = per, cost = bestCost,
                colour = ns.GoldProfColour(best.t, s), known = best.r.known and true or false, sure = best.sure, r = best.r,
                learnCost = (firstUse and not best.r.known) and best.cost or nil }
            plan.steps[#plan.steps + 1] = last
            if last.learnCost then plan.learnCost = plan.learnCost + last.learnCost end
        end
        s = s + 1
    end
    for _, st in ipairs(plan.steps) do
        if not st.train then st.crafts = max(1, ceil(st.crafts - 1e-6)); plan.craftCost = plan.craftCost + st.cost end
    end
    plan.reached = s
    return plan
end

------------------------------------------------------------------------------------------
-- The window
------------------------------------------------------------------------------------------
local COLOUR = { [0] = "|cffff8040", [1] = "|cffffff00", [2] = "|cff40c040", [3] = "|cff808080" }
local function ItemName(id)
    local ok, name = pcall(ns.GetItemInfo, ns, id)
    return (ok and Str(name)) or format(ns:Tr("item %d"), tonumber(id) or 0)
end
local function Have(id)
    local mine = 0
    if C_Item and type(C_Item.GetItemCount) == "function" then
        local ok, n = pcall(C_Item.GetItemCount, id, true)
        mine = ok and Num(n) or 0
    end
    local others = 0
    if ns.ItemOwners then
        local ok, owners, me = pcall(ns.ItemOwners, ns, id)
        for owner, o in pairs(ok and type(owners) == "table" and owners or {}) do
            if owner ~= me and type(o) == "table" then others = others + (Num(o.bags) or 0) + (Num(o.bank) or 0) end
        end
    end
    return mine, others
end
local function VendorPays(id)
    local ok, _, _, _, _, _, _, _, _, _, _, vendor = pcall(ns.GetItemInfo, ns, id)
    return ok and Num(vendor) or 0
end
local function OpenProfName()
    local T = C_TradeSkillUI
    if type(T) ~= "table" or type(T.GetBaseProfessionInfo) ~= "function" then return nil end
    local ok, base = pcall(T.GetBaseProfessionInfo)
    return ok and type(base) == "table" and Str(base.professionName) or nil
end

-- Which recorded profession `query` means (a part of its name), else the open one, else the latest seen.
function ns.GoldProfPick(store, query, open)
    if type(store) ~= "table" then return nil end
    query = Str(query) and query:lower() or nil
    local names = {}
    for name, p in pairs(store) do if Str(name) and type(p) == "table" and Num(p.skill) then names[#names + 1] = name end end
    table.sort(names)
    if query then
        for _, name in ipairs(names) do if name:lower() == query then return name end end
        for _, name in ipairs(names) do if name:lower():find(query, 1, true) then return name end end
        return nil
    end
    if open and type(store[open]) == "table" and Num(store[open].skill) then return open end
    local best
    for _, name in ipairs(names) do
        if not best or (Num(store[name].day) or 0) > (Num(store[best].day) or 0) then best = name end
    end
    return best
end
-- "tailoring 150" -> "tailoring", 150; "150" -> nil, 150.
function ns.GoldProfPlanArgs(text)
    local t = ns.Trim(Str(text) or "")
    local rest, n = t:match("^(.-)%s*(%d+)$")
    if n then return Str(ns.Trim(rest)), tonumber(n) end
    return Str(t), nil
end

-- The window's lines for a plan.
function ns.GoldProfPlanLines(plan, mats, prof)
    local lines, dim = {}, ns:ToneHex("dim")
    local accent = ns:AccentHex()
    lines[#lines + 1] = { left = accent .. ns:Tr("Steps") .. "|r", right = dim .. ns:Tr("cost, after what a vendor pays for what you make") .. "|r" }
    local anyGuess = false
    for _, st in ipairs(plan.steps) do
        if st.train then
            lines[#lines + 1] = { left = format(ns:Tr("At %d: train the next rank at a trainer"), st.at) .. (st.name and ("  " .. dim .. "(" .. st.name .. ")|r") or ""),
                right = (st.cost or 0) > 0 and ns:Coins(st.cost) or nil }
        else
            if not st.sure then anyGuess = true end
            local tip = { st.name, format(ns:Tr("Skill %d to %d: about %d crafts."), st.from, st.to, st.crafts) }
            if not st.known then tip[#tip + 1] = ns:Tr("You don't know it yet: learn it from a trainer first.") end
            if not st.sure then tip[#tip + 1] = ns:Tr("Where it turns yellow, green and grey is estimated until the game shows you.") end
            local made = st.crafts
            local line = { left = format("%d-%d: ", st.from, st.to) .. format(ns:Tr("make %d × %s"), made, (COLOUR[st.colour] or "") .. st.name .. "|r")
                .. (st.known and "" or ("  " .. dim .. ns:Tr("(learn it)") .. "|r")),
                right = ns:Coins(floor(st.cost + 0.5)) .. (st.learnCost and st.learnCost > 0 and ("  " .. dim .. "+" .. ns:Coins(st.learnCost) .. "|r") or ""),
                tip = tip }
            if st.known and C_TradeSkillUI and type(C_TradeSkillUI.OpenRecipe) == "function" then
                tip[#tip + 1] = ns:Tr("Click to bring it up in the profession window.")
                line.click = function() pcall(C_TradeSkillUI.OpenRecipe, st.id) end
            end
            lines[#lines + 1] = line
        end
    end
    if plan.stuck then
        lines[#lines + 1] = { left = ns:SignalHex("bad") .. format(ns:Tr("At %d nothing you know or have seen at a trainer gives a point with prices you have seen. Visit your trainer, or the auction house for prices."), plan.stuck) .. "|r", wrap = true }
    end
    -- the shopping list (the crafting queue's: GoldCraftQueue.lua)
    local buy, alts = {}, {}
    for _, m in ipairs(type(mats) == "table" and mats.mats or {}) do
        if m.buy > 0 then buy[#buy + 1] = m end
        if m.fromAlts > 0 then alts[#alts + 1] = m end
    end
    lines[#lines + 1] = { left = " " }
    lines[#lines + 1] = { left = accent .. ns:Tr("Shopping list") .. "|r", right = type(mats) == "table" and mats.cost > 0 and ns:Coins(mats.cost) or nil }
    if #buy == 0 then lines[#lines + 1] = { left = ns:SignalHex("good") .. ns:Tr("Nothing: you hold all of it.") .. "|r" } end
    for _, m in ipairs(buy) do
        local src = m.src
        local line = { left = format("%d × %s  %s(%d)|r", m.buy, ItemName(m.id), dim, m.mine),
            right = dim .. (ns.MaterialSourceText and ns.MaterialSourceText(src) or "") .. "|r" }
        if type(src) == "table" and src.from == "vendor" and type(src.at) == "table" and Num(src.at.map) and ns.MerchantGo then
            line.tip = { ns:Tr("Click to go to the merchant.") }
            line.click = function() ns.MerchantGo(src.at, ItemName(m.id)) end
        end
        lines[#lines + 1] = line
    end
    if #alts > 0 then
        lines[#lines + 1] = { left = " " }
        lines[#lines + 1] = { left = accent .. ns:Tr("From your other characters") .. "|r" }
        for _, m in ipairs(alts) do lines[#lines + 1] = { left = format("%d × %s", m.fromAlts, ItemName(m.id)), right = dim .. format(ns:Tr("%d on other characters"), m.others) .. "|r" } end
    end
    lines[#lines + 1] = { left = " " }
    if plan.learnCost > 0 then lines[#lines + 1] = { left = ns:Tr("Recipes to learn"), right = ns:Coins(plan.learnCost) } end
    if plan.trainCost > 0 then lines[#lines + 1] = { left = ns:Tr("Ranks to train"), right = ns:Coins(plan.trainCost) } end
    local total = (type(mats) == "table" and mats.cost or 0) + plan.learnCost + plan.trainCost
    lines[#lines + 1] = { left = accent .. ns:Tr("Total to spend") .. "|r", right = ns:Coins(total) }
    if anyGuess then lines[#lines + 1] = { left = dim .. ns:Tr("Some colours are estimated: open the profession window as you level and the plan gets sharper.") .. "|r", wrap = true } end
    -- into the crafting queue, to work through
    local queueable = {}
    for _, st in ipairs(plan.steps) do if not st.train and st.known then queueable[#queueable + 1] = st end end
    if #queueable > 0 and ns.GoldQueueAdd then
        lines[#lines + 1] = { left = accent .. ns:Tr("Put the steps you know in the crafting queue") .. "|r", action = true, click = function()
            local q, n = ns.GoldQueue(true), 0
            for _, st in ipairs(queueable) do if ns.GoldQueueAdd(q, st.id, st.crafts, st.r) then n = n + 1 end end
            ns:Print(n > 0 and "Queued. /fgui craftqueue shows the queue and what to buy." or "The crafting queue is full.")
        end }
    end
    return lines
end

-- /fgui profplan [profession] [skill]
function ns:GoldProfPlanCommand(text)
    local store = ns.ProfLevelStore and ns.ProfLevelStore(false)
    local query, target = ns.GoldProfPlanArgs(text)
    local name = ns.GoldProfPick(store, query, OpenProfName())
    if not name then
        if query and store then ns:Print("No profession called %s on record. Open its window once, then try again.", query)
        else ns:Print("Open your profession window once (and its trainer, for recipes to learn), then try again.") end
        return false
    end
    local p = store[name]
    local skill, cap = Num(p.skill), Num(p.max)
    if not target then target = (cap and cap > skill) and cap or (skill + ns.PROF_PLAN_RANK) end
    if target <= skill then ns:Print("Your %s is already %d.", name, skill); return false end
    target = min(target, skill + MAX_POINTS)
    local today = ns.Today()
    local price = function(id) return ns.MaterialSource and ns.MaterialSource(id, today) or nil end
    local plan = ns.GoldProfPlan({ from = skill, to = target, cap = cap, prof = p, have = Have, price = price, value = VendorPays })
    local queue = {}
    for _, st in ipairs(plan.steps) do
        if not st.train then queue[#queue + 1] = { recipe = st.id, n = min(999, st.crafts), name = st.name, reagents = st.r.reagents } end
    end
    local mats = ns.GoldQueuePlan and ns.GoldQueuePlan(queue, {}, Have, price, today) or nil
    ns.goldProfPlan = plan
    return ns:ShowList("GoldProfPlan", format(ns:Tr("%s: %d to %d"), name, skill, target), ns.GoldProfPlanLines(plan, mats, p),
        "The cheapest way there, from the recipes you know and those your trainer showed you, using what you hold first. Nothing is bought for you.",
        560, 460, { rawTitle = true })
end

ns.FolderFileDone("gold", "GoldProfPlan.lua")
