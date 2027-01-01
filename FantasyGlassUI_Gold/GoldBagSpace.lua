local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (15.0) Bag space planner (idea 61). /fgui bagspace [n], and "Free space" at the foot of the bag window.
-- What to do to free n bag slots, the cheapest first: stacks the game's Sort would put together, greys to
-- sell, quest items no quest in your log asks for, gear bound to you that no gear set uses, then the rest
-- by what it is worth (auction prices you have seen, what a vendor pays): sell at a vendor, sell at the
-- auction house, or put in the bank. A click on a line shows the item in your bags. Nothing is sold,
-- moved or destroyed for you: each line is advice, and every click on an item is your own.
------------------------------------------------------------------------------------------
local floor, max, min, huge = math.floor, math.max, math.min, math.huge
-- Never offered: the hearthstone, profession tools, fishing poles (the ids of WoW Forever's items).
ns.BAG_SPACE_KEEP = { [6948] = true, [2901] = true, [7005] = true, [5956] = true, [6219] = true, [6218] = true, [6339] = true,
    [11130] = true, [11145] = true, [16207] = true, [6256] = true, [6365] = true, [6366] = true, [6367] = true, [12225] = true,
    [19022] = true, [19970] = true, [5060] = true, [4471] = true }
local KEEP_CLASS = { [5] = true, [6] = true, [11] = true }   -- (class reagents, ammunition, quivers)
local TIER = { stack = 1, junk = 2, quest = 3, gear = 4, other = 5, use = 6 }

local function Num(v)
    if Secret(v) or type(v) ~= "number" or v ~= v or v == huge or v == -huge then return nil end
    return v
end
local function Str(v)
    if Secret(v) or type(v) ~= "string" or v == "" then return nil end
    return v
end
local function Ask(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c = pcall(fn, ...)
    if not ok or Secret(a) then return nil end
    return a, b, c
end

-- One bag slot's row: what to do with it, and why. it = { id, count, quality, vendor (each), worth (an auction
-- price each, after the house's cut, or nil), bound, classID, gear, inSet, list ("keep"|"sell"|nil), protect,
-- questItem, questNeeded, startsQuest }. nil: leave it alone.
function ns.GoldBagSpaceRow(it)
    if type(it) ~= "table" or not Num(it.id) then return nil end
    if ns.BAG_SPACE_KEEP[it.id] or it.list == "keep" or it.inSet or it.startsQuest or it.questNeeded then return nil end
    local count = max(1, Num(it.count) or 1)
    local vendor = (Num(it.vendor) or 0) * count
    local worth = Num(it.worth) and it.worth * count or nil
    if it.quality == 0 or it.list == "sell" then
        if it.protect and it.list ~= "sell" then return nil end
        if vendor > 0 then return { kind = "junk", action = "sell", value = vendor } end
        return { kind = "junk", action = "destroy", value = 0 }
    end
    if it.questItem then return { kind = "quest", action = vendor > 0 and "sell" or "destroy", value = vendor } end
    if KEEP_CLASS[it.classID] then return nil end
    if it.bound and it.gear then return { kind = "gear", action = vendor > 0 and "sell" or "destroy", value = vendor } end
    if it.bound and vendor <= 0 then return nil end           -- (bound, worth nothing, not gear: a key or a token)
    local kind = it.classID == 0 and "use" or "other"
    if not it.bound and worth and worth >= 100 and worth >= vendor * 1.5 then return { kind = kind, action = "auction", value = worth } end
    if it.classID == 7 or vendor >= 10000 or (worth and worth >= 10000) or vendor <= 0 then
        return { kind = kind, action = "bank", value = max(vendor, worth or 0) }
    end
    return { kind = kind, action = "sell", value = vendor }
end

-- The plan for `n` slots. items: as above, each with bag, slot, link, name, maxStack. Returns { rows = { { kind,
-- action, value, slots, it } }, upTo (how many rows free n), freed (slots those rows free) }, cheapest first.
function ns.GoldBagSpacePlan(items, n)
    n = max(1, floor(Num(n) or 1))
    local rows, byId = {}, {}
    for _, it in ipairs(type(items) == "table" and items or {}) do
        if type(it) == "table" and Num(it.id) then
            local g = byId[it.id]
            if not g then g = { slots = 0, count = 0, it = it }; byId[it.id] = g end
            g.slots, g.count = g.slots + 1, g.count + max(1, Num(it.count) or 1)
            local row = ns.GoldBagSpaceRow(it)
            if row then row.it, row.slots = it, 1; rows[#rows + 1] = row end
        end
    end
    for _, g in pairs(byId) do                                 -- (two part stacks of one thing: Sort puts them together)
        local most = Num(g.it.maxStack) or 1
        local spare = most > 1 and g.slots - math.ceil(g.count / most) or 0
        if spare > 0 then rows[#rows + 1] = { kind = "stack", action = "stack", value = 0, slots = spare, it = g.it } end
    end
    table.sort(rows, function(a, b)
        if TIER[a.kind] ~= TIER[b.kind] then return TIER[a.kind] < TIER[b.kind] end
        if a.value ~= b.value then
            if a.kind == "junk" then return a.value > b.value end
            return a.value < b.value
        end
        if (a.it.bag or 0) ~= (b.it.bag or 0) then return (a.it.bag or 0) < (b.it.bag or 0) end
        return (a.it.slot or 0) < (b.it.slot or 0)
    end)
    local freed, upTo = 0, 0
    for i, r in ipairs(rows) do
        if freed >= n then break end
        freed, upTo = freed + r.slots, i
    end
    return { rows = rows, upTo = upTo, freed = freed, n = n }
end

------------------------------------------------------------------------------------------
-- Your bags, as the plan reads them
------------------------------------------------------------------------------------------
-- Every item objective in your quest log, finished or not (its items are still to hand in): lower case.
local function QuestTexts()
    local out, Q = {}, C_QuestLog
    if type(Q) ~= "table" then return out end
    for i = 1, min(Num(Ask(Q.GetNumQuestLogEntries)) or 0, 100) do
        local info = Ask(Q.GetInfo, i)
        local qid = type(info) == "table" and not Secret(info.isHeader) and info.isHeader ~= true and Num(info.questID)
        local objs = qid and Ask(Q.GetQuestObjectives, qid)
        for _, o in ipairs(type(objs) == "table" and objs or {}) do
            local text = type(o) == "table" and not Secret(o.type) and o.type == "item" and Str(o.text)
            if text then out[#out + 1] = text:lower() end
        end
    end
    return out
end
local function AuctionEach(id, today)
    local e = ns.PriceEntry and ns.PriceEntry(id)
    if type(e) ~= "table" then return nil end
    local p = e.price
    if e.day ~= today then p = ns.AuctionUsual(e) or e.price end
    p = Num(p)
    return (p and p > 0) and floor(p * 0.95) or nil
end
function ns.GoldBagSpaceItems()
    local items, total = {}, 0
    local base = ns.SellPlanItems and ns.SellPlanItems() or {}
    local texts, today = QuestTexts(), ns.Today()
    local C = C_Container
    for bag = 0, 5 do total = total + (Num(Ask(ns.NumSlots, ns, bag)) or 0) end
    for _, it in ipairs(base) do
        local info = C and Ask(C.GetContainerItemInfo, it.bag, it.slot)
        local ok, _, _, _, _, _, _, _, maxStack, equipLoc, _, _, classID = pcall(ns.GetItemInfo, ns, it.id)
        it.bound = type(info) == "table" and ns.Is(info.isBound, true) or false
        it.maxStack = ok and Num(maxStack) or 1
        it.classID = ok and Num(classID) or nil
        it.gear = ok and (classID == 2 or classID == 4) and Str(equipLoc) ~= nil and equipLoc ~= "INVTYPE_BAG" or false
        it.worth = AuctionEach(it.id, today)
        local q = C and Ask(C.GetContainerItemQuestInfo, it.bag, it.slot)
        if type(q) == "table" then
            local starts = Num(q.questID)
            if starts and not ns.Is(q.isActive, true) and not ns.Yes(Ask(C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted, starts)) then it.startsQuest = true end
            if ns.Is(q.isQuestItem, true) or it.classID == 12 then it.questItem = true end
        elseif it.classID == 12 then it.questItem = true end
        if it.questItem and Str(it.name) then
            local low = it.name:lower()
            for _, t in ipairs(texts) do if t:find(low, 1, true) then it.questNeeded = true; break end end
        end
        items[#items + 1] = it
    end
    return items, total - #base
end

------------------------------------------------------------------------------------------
-- The window
------------------------------------------------------------------------------------------
ns.BAG_SPACE_WORDS = {
    stack = "Sort your bags: these stacks go together", junk = "grey", quest = "no quest in your log asks for it",
    gear = "bound to you, in no gear set", other = "", use = "use it up, or %s",
}
ns.BAG_SPACE_ACTIONS = { sell = "sell at a vendor", auction = "sell at the auction house", bank = "put in the bank",
    destroy = "destroy it, it is worth nothing", stack = "Sort" }
-- Show an item in the bag window: the window opens and its search finds the item.
function ns.GoldBagSpaceShow(it)
    if type(it) ~= "table" then return false end
    local w = _G.FantasyGlassUIBags
    if type(w) == "table" and type(w.suiRow) == "table" and w.suiRow.search then
        if not ns.Yes(Ask(w.IsShown, w)) then
            if type(OpenAllBags) == "function" then pcall(OpenAllBags) elseif type(ToggleAllBags) == "function" then pcall(ToggleAllBags) end
        end
        if Str(it.name) then pcall(w.suiRow.search.SetText, w.suiRow.search, it.name) end
        return true
    end
    ns:Print("%s: bag %d, slot %d.", tostring(it.link or it.name or "?"), (Num(it.bag) or 0) + 1, Num(it.slot) or 0)
    return true
end
function ns.GoldBagSpaceLines(plan, free)
    local lines, dim, accent = {}, ns:ToneHex("dim"), ns:AccentHex()
    lines[#lines + 1] = { left = format(ns:TrN(free or 0, "%d slot free now.", "%d slots free now."), free or 0) .. "  "
        .. format(ns:Tr("To free %d more:"), plan.n), right = dim .. ns:Tr("what you give up") .. "|r" }
    local function Row(r, faint)
        local it = r.it
        local what = ns:Tr(ns.BAG_SPACE_ACTIONS[r.action] or r.action)
        local why = ns.BAG_SPACE_WORDS[r.kind]
        local left
        if r.kind == "stack" then
            left = format(ns:TrN(r.slots, "%s: %d slot", "%s: %d slots"), tostring(it.name or it.link or "?"), r.slots) .. "  " .. dim .. "(" .. ns:Tr(why) .. ")|r"
        else
            local say = what
            if why and why:find("%s", 1, true) then say = format(ns:Tr(why), what)
            elseif why and why ~= "" then say = ns:Tr(why) .. ": " .. what end
            left = tostring(it.name or it.link or "?") .. ((Num(it.count) or 1) > 1 and (" ×" .. it.count) or "") .. "  " .. dim .. "(" .. say .. ")|r"
        end
        local value = r.value > 0 and ns:Coins(r.value) or (dim .. "-|r")
        return { left = faint and (dim .. left .. "|r") or left, right = value, link = it.link,
            click = function() ns.GoldBagSpaceShow(it) end }
    end
    if #plan.rows == 0 then
        lines[#lines + 1] = { left = ns:Tr("Nothing to suggest: everything in your bags looks needed. A bigger bag, or the bank, is the way."), tone = "dim", wrap = true }
        return lines
    end
    for i = 1, plan.upTo do lines[#lines + 1] = Row(plan.rows[i]) end
    if plan.freed < plan.n then
        lines[#lines + 1] = { left = ns:SignalHex("warn") .. format(ns:Tr("That frees %d: the rest looks needed."), plan.freed) .. "|r" }
    end
    if plan.upTo < #plan.rows then
        lines[#lines + 1] = { left = " " }
        lines[#lines + 1] = { left = accent .. ns:Tr("More, if you need them") .. "|r" }
        for i = plan.upTo + 1, min(#plan.rows, plan.upTo + 15) do lines[#lines + 1] = Row(plan.rows[i], true) end
    end
    lines[#lines + 1] = { left = " " }
    lines[#lines + 1] = { left = dim .. ns:Tr("Click a line to see the item in your bags. Nothing is sold, moved or destroyed for you.") .. "|r", wrap = true }
    return lines
end
-- /fgui bagspace [n]
function ns:GoldBagSpaceCommand(text)
    local n = tonumber((ns.Trim(Str(text) or "")):match("^(%d+)")) or 5
    n = max(1, min(200, floor(n)))
    local items, free = ns.GoldBagSpaceItems()
    local plan = ns.GoldBagSpacePlan(items, n)
    ns.goldBagSpacePlan = plan
    return ns:ShowList("GoldBagSpace", "Free bag space", ns.GoldBagSpaceLines(plan, free),
        "What to sell, bank or destroy to free bag slots, what you give up least first. You do the selling.", 540, 440)
end

ns.FolderFileDone("gold", "GoldBagSpace.lua")
