local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (14.5) Gold and the economy, group C, in the gold folder:
--   A crafting queue: the crafts you mean to make, and the materials still to buy for all of them, each from its
--   cheapest source (an auction, the nearest vendor you have seen sell it, or one of your characters' recipes),
--   with what your bags, bank and other characters already hold (ideas 66, 75). /fgui craftqueue
--   Bank-alt view: what each of your other characters holds that is worth selling at the auction house (74).
--   /fgui altsell, and one idea a character in the gold window.
--   Gathering node values by zone, from your own gathering (77). /fgui nodevalues
-- Nothing here buys, posts or crafts: the queue is a list, and every purchase is your own click.
------------------------------------------------------------------------------------------
local floor, max, min, huge = math.floor, math.max, math.min, math.huge
local QUEUE_CAP = 30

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
local function ItemName(id, fallback)
    local ok, name = pcall(ns.GetItemInfo, ns, id)
    return (ok and Str(name)) or Str(fallback) or format(ns:Tr("item %d"), tonumber(id) or 0)
end
local function CharRecord(create, key)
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
    return rec
end
local function Short(key) return type(key) == "string" and (key:match("^(.-) %- ") or key) or "?" end

------------------------------------------------------------------------------------------
-- The crafting queue (66): ns.root.goldChars[key].craftQueue = { { recipe, n, name, out, reagents } }. The recipe
-- you know (the advisor's record) is read first; what was queued keeps a copy of its materials for when it is not.
------------------------------------------------------------------------------------------
function ns.GoldQueue(create)
    local rec = CharRecord(create)
    if not rec then return nil end
    if type(rec.craftQueue) ~= "table" then
        if not create then return nil end
        rec.craftQueue = {}
    end
    return rec.craftQueue
end
-- Add `n` of a recipe (more of one already queued adds to it). r = { name, out, reagents } when known. True when kept.
function ns.GoldQueueAdd(queue, recipe, n, r)
    recipe, n = Num(recipe), Num(n) or 1
    if type(queue) ~= "table" or not recipe or recipe < 1 or recipe ~= floor(recipe) or n < 1 then return false end
    n = min(999, floor(n))
    for _, q in ipairs(queue) do
        if type(q) == "table" and q.recipe == recipe then q.n = min(999, (Num(q.n) or 0) + n); return true end
    end
    if #queue >= QUEUE_CAP then return false end
    r = type(r) == "table" and r or {}
    local copy = {}
    for _, g in ipairs(type(r.reagents) == "table" and r.reagents or {}) do
        if type(g) == "table" and Num(g.id) and g.id > 0 and Num(g.need) and g.need > 0 then copy[#copy + 1] = { id = g.id, need = g.need } end
    end
    queue[#queue + 1] = { recipe = recipe, n = n, name = Str(r.name), out = Num(r.out), reagents = copy }
    return true
end
-- Take `n` (all, when nil) of the i-th craft off. True when something went.
function ns.GoldQueueTake(queue, i, n)
    local q = type(queue) == "table" and queue[i]
    if type(q) ~= "table" or (n ~= nil and (not Num(n) or n < 1 or n ~= floor(n))) then return false end
    q.n = (Num(q.n) or 1) - (Num(n) or huge)
    if q.n <= 0 then table.remove(queue, i) end
    return true
end
-- What the queue comes to. recipes = the recipes you know ({ [recipeID] = rec }); have(id) -> mine, others;
-- source(id) -> ns.MaterialSource's answer. Returns { crafts = { { q, rec, n, name, margin } }, mats = { { id, need,
-- mine, others, fromAlts, buy, src } } (most to pay first), cost (copper to buy what has a price), unpriced (how
-- many to buy have none), profit (the crafts' margins, where known) }.
function ns.GoldQueuePlan(queue, recipes, have, source, today)
    local plan = { crafts = {}, mats = {}, cost = 0, unpriced = 0, profit = 0 }
    local need, order = {}, {}
    for _, q in ipairs(type(queue) == "table" and queue or {}) do
        if type(q) == "table" and Num(q.recipe) and q.recipe > 0 and Num(q.n) and q.n > 0 and q.n <= 999 then
            local rec = type(recipes) == "table" and type(recipes[q.recipe]) == "table" and recipes[q.recipe] or q
            local margin = ns.GoldCraftMargin and type(rec.reagents) == "table" and (ns.GoldCraftMargin(rec, today)) or nil
            plan.crafts[#plan.crafts + 1] = { q = q, rec = rec, n = q.n, name = Str(rec.name) or Str(q.name), margin = Num(margin) }
            if Num(margin) then plan.profit = plan.profit + margin * q.n end
            for _, g in ipairs(type(rec.reagents) == "table" and rec.reagents or {}) do
                if type(g) == "table" and Num(g.id) and g.id > 0 and Num(g.need) and g.need > 0 then
                    if not need[g.id] then need[g.id] = 0; order[#order + 1] = g.id end
                    need[g.id] = need[g.id] + g.need * q.n
                end
            end
        end
    end
    for _, id in ipairs(order) do
        local mine, others = 0, 0
        if type(have) == "function" then mine, others = have(id) end
        mine, others = max(0, Num(mine) or 0), max(0, Num(others) or 0)
        local short = max(0, need[id] - mine)
        local m = { id = id, need = need[id], mine = mine, others = others, fromAlts = min(short, others), buy = max(0, short - others) }
        if m.buy > 0 then
            m.src = type(source) == "function" and source(id) or nil
            if type(m.src) == "table" and Num(m.src.price) and m.src.price > 0 then plan.cost = plan.cost + m.src.price * m.buy
            else plan.unpriced = plan.unpriced + 1 end
        end
        plan.mats[#plan.mats + 1] = m
    end
    table.sort(plan.mats, function(a, b)
        local x = a.buy * max(0, (type(a.src) == "table" and Num(a.src.price) or 0))
        local y = b.buy * max(0, (type(b.src) == "table" and Num(b.src.price) or 0))
        if x ~= y then return x > y end
        if a.buy ~= b.buy then return a.buy > b.buy end
        return a.id < b.id
    end)
    return plan
end
local function Have(id)
    local mine = Num((Ask(C_Item and C_Item.GetItemCount, id, true))) or 0
    local others = 0
    if ns.ItemOwners then
        local ok, owners, me = pcall(ns.ItemOwners, ns, id)
        for owner, o in pairs(ok and type(owners) == "table" and owners or {}) do
            if owner ~= me and type(o) == "table" then others = others + (Num(o.bags) or 0) + (Num(o.bank) or 0) end
        end
    end
    return mine, others
end
-- The list window's lines for a plan; redraw() after a click that changes the queue.
function ns.GoldQueueLines(plan, queue, redraw)
    local lines = {}
    local dim = ns:ToneHex("dim")
    lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("To make") .. "|r" }
    if #plan.crafts == 0 then
        lines[#lines + 1] = { left = dim .. ns:Tr("Nothing queued. Add one from a craft idea in the gold window, or select a recipe and type /fgui craftqueue add 5.") .. "|r", wrap = true }   -- (14.5 polish: two lines at Larger text)
    end
    for i, c in ipairs(plan.crafts) do
        local profit = c.margin and (c.margin >= 0 and (ns:SignalHex("good") .. "+" .. ns:Coins(c.margin)) or (ns:SignalHex("bad") .. "-" .. ns:Coins(-c.margin))) .. "|r " .. ns:Tr("each") or dim .. ns:Tr("no price") .. "|r"
        lines[#lines + 1] = { left = format("%d × %s", c.n, c.name or ns:Tr("Recipe")), right = profit,
            tip = { ns:Tr("Click to take one off the queue.") },
            click = function() ns.GoldQueueTake(queue, i, 1); if redraw then redraw() end end }
    end
    local buy, alts = {}, {}
    for _, m in ipairs(plan.mats) do
        if m.buy > 0 then buy[#buy + 1] = m end
        if m.fromAlts > 0 then alts[#alts + 1] = m end
    end
    lines[#lines + 1] = { left = " " }
    lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("Materials to buy") .. "|r", right = plan.cost > 0 and ns:Coins(plan.cost) or nil }
    if #buy == 0 and #plan.crafts > 0 then lines[#lines + 1] = { left = ns:SignalHex("good") .. ns:Tr("Nothing: you hold all of it.") .. "|r" } end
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
        lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("From your other characters") .. "|r" }
        for _, m in ipairs(alts) do lines[#lines + 1] = { left = format("%d × %s", m.fromAlts, ItemName(m.id)), right = dim .. format(ns:Tr("%d on other characters"), m.others) .. "|r" } end
    end
    if plan.unpriced > 0 then lines[#lines + 1] = { left = dim .. format(ns:TrN(plan.unpriced, "%d with no price seen: search for it at the auction house, or visit a vendor.", "%d with no price seen: search for them at the auction house, or visit a vendor."), plan.unpriced) .. "|r" } end
    if plan.profit ~= 0 then
        lines[#lines + 1] = { left = " " }
        lines[#lines + 1] = { left = ns:Tr("Profit, after the auction house's cut"), right = (plan.profit >= 0 and ns:SignalHex("good") or ns:SignalHex("bad")) .. ns:Coins(math.abs(plan.profit)) .. "|r" }
    end
    if #plan.crafts > 0 then
        lines[#lines + 1] = { left = " " }
        lines[#lines + 1] = ns.ConfirmLine(ns:AccentHex() .. ns:Tr("Clear the queue") .. "|r", ns:AccentHex() .. ns:Tr("Click again to clear it") .. "|r",
            function() for i = #queue, 1, -1 do queue[i] = nil end end, redraw)
    end
    return lines
end
function ns:GoldQueueShow()
    local queue = ns.GoldQueue(true)
    local rec = CharRecord(false)
    local function Draw()
        local plan = ns.GoldQueuePlan(queue, rec and rec.recipes, Have, function(id) return ns.MaterialSource and ns.MaterialSource(id) or nil end, ns.Today())
        ns.goldQueuePlan = plan
        return ns:ShowList("GoldCraftQueue", "Crafting queue", ns.GoldQueueLines(plan, queue, Draw),
            "What you mean to make, and what is still to buy for all of it, each from its cheapest source.", 520, 420)
    end
    return Draw()
end
-- A line for a craft idea's details: add it to the queue.
function ns.GoldQueueLine(recipe, n, rec)
    return { left = ns:AccentHex() .. format(ns:Tr("Add %d to the crafting queue"), n or 1) .. "|r", click = function()
        if ns.GoldQueueAdd(ns.GoldQueue(true), recipe, n or 1, rec) then
            ns:Print(format(ns:Tr("Queued. /fgui craftqueue shows the queue and what to buy.")))
        else ns:Print("The crafting queue is full.") end
    end }
end
-- /fgui craftqueue [add [n] | clear]
function ns:GoldQueueCommand(text)
    local t = ns.Trim(text or ""):lower()
    local word, rest = t:match("^(%S+)%s*(.-)$")
    if word == "clear" then
        local q = ns.GoldQueue(false)
        if q then for i = #q, 1, -1 do q[i] = nil end end
        ns:Print("Crafting queue cleared.")
        return true
    elseif word == "add" then
        local name, reagents, recipeID = ns:SelectedRecipe()
        if not name or not Num(recipeID) then ns:Print("Open a profession and select a recipe first, then /fgui craftqueue add (or add 5)."); return false end
        local n = max(1, floor(tonumber(rest) or 1))
        local known = CharRecord(false)
        known = known and type(known.recipes) == "table" and known.recipes[recipeID] or nil
        if not ns.GoldQueueAdd(ns.GoldQueue(true), recipeID, n, known or { name = name, reagents = reagents }) then ns:Print("The crafting queue is full."); return false end
        ns:Print(format(ns:Tr("Queued %d × %s."), n, name))
        return ns:GoldQueueShow()
    end
    return ns:GoldQueueShow()
end

------------------------------------------------------------------------------------------
-- Bank-alt view (74): what each of your other characters holds (bags and bank, as Storage last saw them) that is
-- worth selling at this auction house: priced here, worth half again what a vendor pays, and not bound on pickup.
------------------------------------------------------------------------------------------
-- chars = Storage's characters; me = this one's key (left out). Returns { { key, total, items = { { id, count, price, total } } } }
-- richest first. info(id) -> vendor price, bind type (1 = bound on pickup, 4 = a quest item).
function ns.GoldAltSell(chars, me, items, today, info)
    local out, keys = {}, {}
    for key in pairs(type(chars) == "table" and chars or {}) do keys[#keys + 1] = key end     -- (the keys first: walked a slice at a time)
    table.sort(keys)
    for _, key in ipairs(keys) do
        local c = chars[key]
        if key ~= me and type(c) == "table" then
            local merged, list = {}, {}
            for _, field in ipairs({ "bags", "bank" }) do
                for _, it in ipairs(type(c[field]) == "table" and c[field] or {}) do
                    local link = type(it) == "table" and it[1]
                    local id = type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
                    if id then
                        if not merged[id] then
                            local vendor, bind = 0, nil
                            if type(info) == "function" then vendor, bind = info(id) end
                            merged[id] = { id = id, count = 0, vendor = Num(vendor) or 0, bound = (bind == 1 or bind == 4) }
                            list[#list + 1] = merged[id]
                        end
                        merged[id].count = merged[id].count + (tonumber(it[2]) or 1)
                    end
                end
            end
            local worth = ns.WorthSelling and ns.WorthSelling(list, type(items) == "table" and items or {}, today) or {}
            if #worth > 0 then
                local alt = { key = key, total = 0, items = {} }
                for _, w in ipairs(worth) do
                    alt.items[#alt.items + 1] = { id = w.item.id, count = w.item.count, price = w.price, total = w.total }
                    alt.total = alt.total + w.total
                end
                out[#out + 1] = alt
            end
        end
        ns.GoldYield()
    end
    table.sort(out, function(a, b)
        if a.total ~= b.total then return a.total > b.total end
        return a.key < b.key
    end)
    return out
end
local function ItemFacts(id)
    local ok, _, _, _, _, _, _, _, _, _, _, vendor, _, _, bind = pcall(ns.GetItemInfo, ns, id)
    if not ok then return 0, nil end
    return Num(vendor) or 0, Num(bind)
end
local function AltChars()
    local inv = type(ns.root) == "table" and ns.root.inventory
    return type(inv) == "table" and inv.chars or nil
end
function ns:ShowAltSell()
    local alts = ns.GoldAltSell(AltChars(), ns:CharKey(), ns.PriceItems(), ns.Today(), ItemFacts)
    local lines = {}
    for _, alt in ipairs(alts) do
        lines[#lines + 1] = { left = ns:AccentHex() .. Short(alt.key) .. "|r", right = ns:Coins(alt.total) }
        for i, it in ipairs(alt.items) do
            if i > 12 then lines[#lines + 1] = { left = ns:ToneHex("dim") .. format(ns:Tr("and %d more"), #alt.items - 12) .. "|r" }; break end
            lines[#lines + 1] = { left = "    " .. ItemName(it.id) .. (it.count > 1 and (" x" .. it.count) or ""), right = ns:ToneHex("dim") .. ns:Coins(it.total) .. "|r" }
        end
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("Nothing your other characters hold is worth more at the auction house than at a vendor, from the prices you have seen."), tone = "dim", wrap = true } end   -- (14.5 polish: two lines at Larger text)
    return ns:ShowList("GoldAltSell", "Worth selling on your other characters", lines,
        "Their bags and bank as you last saw them, at this auction house's prices. Bound items are left out.", 520, 420)
end
-- The gold window: one idea a character (at most three), to log in and sell.
ns.GoldRegister("altsell", function(ctx, add)
    local alts = ns.GoldAltSell(AltChars(), ctx.charKey or ns:CharKey(), ns.PriceItems(), ctx.today, ItemFacts)
    for i = 1, min(3, #alts) do
        local alt = alts[i]
        if alt.total >= 100 then
            local detail = {}
            for j, it in ipairs(alt.items) do
                if j > 15 then break end
                detail[#detail + 1] = { left = ItemName(it.id) .. (it.count > 1 and (" x" .. it.count) or ""), right = ns:Coins(it.total) }
            end
            add({
                id = "altsell:" .. alt.key, kind = "sell", oneOff = true, total = floor(alt.total * 0.95), minutes = 5 + min(25, #alt.items),
                title = (#alt.items == 1) and format(ns:Tr("On %s: sell %s at the auction house"), Short(alt.key), ItemName(alt.items[1].id))
                    or format(ns:TrN(#alt.items, "On %s: sell %d item at the auction house", "On %s: sell %d items at the auction house"), Short(alt.key), #alt.items),
                ease = max(0, (ns.GOLD_EASE.sell or 95) - 25), safety = ns.GOLD_SAFETY.sell and ns.GOLD_SAFETY.sell.prices or 70,
                basis = "prices", where = "window", detail = detail,   -- (another character's: the window, not the panel at this auction house)
                steps = { { text = format(ns:Tr("Log in to %s"), Short(alt.key)) }, { text = ns:Tr("Sell them at the auction house") } },
            })
        end
    end
end)

------------------------------------------------------------------------------------------
-- Gathering node values by zone (77): for each zone you have gathered in, what an hour there brought (measured),
-- and each kind of node you know there with how many spots and what one gives you (once looted 3 times).
------------------------------------------------------------------------------------------
-- stores = node memories ({ [map] = { { name, skill, x, y } } }); nodeItems = goldNodeItems; gather = goldGather;
-- worth(id) -> copper. Returns { { map, perHour (or nil), gathers, nodes = { { name, spots, each (or nil), n } } } },
-- the best an hour first, then by the dearest node.
function ns.GoldNodeZones(stores, nodeItems, gather, worth)
    local zones = {}
    local function Zone(map)
        local z = zones[map]
        if not z then z = { map = map, nodes = {}, byName = {}, gathers = 0 }; zones[map] = z end
        return z
    end
    local function Each(name)
        local e = type(nodeItems) == "table" and nodeItems[name]
        local n = type(e) == "table" and Num(e.n)
        if not (n and type(e.items) == "table") then return nil, n or 0 end
        if n < 3 then return nil, n end
        local sum = 0
        for id, count in pairs(e.items) do if Num(id) and Num(count) then sum = sum + count * (Num((worth(id))) or 0) end end
        return floor(sum / n + 0.5), n
    end
    for _, store in ipairs(type(stores) == "table" and stores or {}) do
        for map, list in pairs(type(store) == "table" and store or {}) do
            if Num(map) and type(list) == "table" then
                for _, node in ipairs(list) do
                    local name = type(node) == "table" and Str(node.name)
                    if name and (node.skill == 182 or node.skill == 186) then
                        local z = Zone(map)
                        local k = z.byName[name]
                        if not k then k = { name = name, spots = 0 }; z.byName[name] = k; z.nodes[#z.nodes + 1] = k end
                        k.spots = k.spots + 1
                    end
                end
            end
            ns.GoldYield()
        end
    end
    for map, m in pairs(type(gather) == "table" and gather or {}) do
        if Num(map) and type(m) == "table" and Num(m.secs) and Num(m.n) then
            local z = Zone(map)
            z.gathers = m.n
            if m.secs >= 300 and type(m.items) == "table" then
                local sum = 0
                for id, count in pairs(m.items) do if Num(id) and Num(count) then sum = sum + count * (Num((worth(id))) or 0) end end
                z.perHour = floor(sum * 3600 / m.secs)
            end
        end
    end
    local list = {}
    for _, z in pairs(zones) do
        z.best = 0
        for _, k in ipairs(z.nodes) do
            k.each, k.n = Each(k.name)
            if k.each and k.each > z.best then z.best = k.each end
        end
        table.sort(z.nodes, function(a, b)
            local x, y = a.each or -1, b.each or -1
            if x ~= y then return x > y end
            return a.name < b.name
        end)
        z.byName = nil
        list[#list + 1] = z
    end
    table.sort(list, function(a, b)
        local x, y = a.perHour or -1, b.perHour or -1
        if x ~= y then return x > y end
        if a.best ~= b.best then return a.best > b.best end
        return a.map < b.map
    end)
    return list
end
function ns:ShowNodeValues()
    local root = type(ns.root) == "table" and ns.root or {}
    local stores = {}
    if type(root.goldNodesSeen) == "table" then stores[#stores + 1] = root.goldNodesSeen end
    if type(root.plannerNodesSeen) == "table" then stores[#stores + 1] = root.plannerNodesSeen end
    local today = ns.Today()
    local zones = ns.GoldNodeZones(stores, root.goldNodeItems, root.goldGather, function(id) return ns.GoldItemValue(id, today) end)
    local lines, dim = {}, ns:ToneHex("dim")
    for i, z in ipairs(zones) do
        if i > 25 then break end
        local info = Ask(C_Map and C_Map.GetMapInfo, z.map)
        local zone = type(info) == "table" and Str(info.name) or format(ns:Tr("map %d"), z.map)
        lines[#lines + 1] = { left = ns:AccentHex() .. zone .. "|r",
            right = z.perHour and format(ns:Tr("%s an hour, measured"), ns:Coins(floor(z.perHour / 100) * 100)) or (dim .. ns:Tr("not measured yet") .. "|r") }
        for j, k in ipairs(z.nodes) do
            if j > 8 then break end
            local right = k.each and format(ns:Tr("%s a node"), ns:Coins(k.each)) or (dim .. format(ns:Tr("learning (%d of 3)"), k.n or 0) .. "|r")
            lines[#lines + 1] = { left = "    " .. k.name .. "  " .. dim .. format(ns:TrN(k.spots, "%d spot", "%d spots"), k.spots) .. "|r", right = right }
        end
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("No gathering recorded yet: gather herbs or ore, and each node's worth is learned."), tone = "dim", wrap = true } end   -- (14.5 polish: two lines at Larger text)
    return ns:ShowList("GoldNodeValues", "Gathering node values by zone", lines,
        "From your own gathering: an hour's worth where measured, and what one node of each kind gave you, at your prices.", 520, 420)
end

ns.FolderFileDone("gold", "GoldCraftQueue.lua")
