local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (15.0) Professions, gold and the auction house, in the gold folder: the lists that read what
-- FantasyGlassUI/ProfTrade15.lua records.
--   /fgui recipes       the recipes you know, the ones you can learn now and where, and recipes at vendors (42)
--   /fgui nodetimers    the nodes you tapped, and when one is likely back (44)
--   /fgui profprofit    what each character's professions brought in this month at the auction house (49)
--   /fgui reagentplan   which materials to keep on which character (53)
--   /fgui sellwell      crafts that sell well at this auction house, from your scans and your own sales (54)
--   /fgui enchantlist   your enchants with what their materials cost, to make your own offer in trade chat (56)
--   /fgui fishspots     where to fish for your skill, and the catches worth selling (57)
--   /fgui ahhistory     your auction sales and purchases as text to copy (60)
--   and a word on gold ideas whose prices are too old to trust (59)
-- Nothing here buys, sells, posts or crafts, and nothing is said in chat for you.
------------------------------------------------------------------------------------------
local floor, max, min = math.floor, math.max, math.min
local format = string.format

local function Num(v)
    if Secret(v) or type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return nil end
    return v
end
local function Str(v)
    if Secret(v) or type(v) ~= "string" or v == "" then return nil end
    return v
end
local function Ask(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d = pcall(fn, ...)
    if not ok or Secret(a) then return nil end
    return a, b, c, d
end
local function Root() return type(ns.root) == "table" and ns.root or nil end
local function Short(key) return type(key) == "string" and (key:match("^(.-) %- ") or key) or "?" end
local function ItemName(id)
    local ok, name = pcall(ns.GetItemInfo, ns, id)
    return (ok and Str(name)) or format(ns:Tr("item %d"), tonumber(id) or 0)
end
-- An item's class, subclass and the name of its subclass (a recipe's is its profession's name).
local function ItemKind(id)
    local ok, _, _, _, _, _, _, subType, _, _, _, _, classID, subID = pcall(ns.GetItemInfo, ns, id)
    if not ok then return nil end
    return Num(classID), Num(subID), Str(subType)
end
local function ZoneName(map)
    local info = Num(map) and Ask(C_Map and C_Map.GetMapInfo, map)
    return type(info) == "table" and Str(info.name) or format(ns:Tr("map %d"), tonumber(map) or 0)
end
local function Here()
    local map, x, y
    if ns.GuideHere then map, x, y = ns.GuideHere() end
    return Num(map) and { map = map, x = Num(x), y = Num(y) } or nil
end
local function Go(title, text, at)
    if type(at) ~= "table" or not Num(at.map) or not ns.GoldGo then return end
    ns.GoldGo({ title = title, steps = { { text = text, map = at.map, x = Num(at.x), y = Num(at.y) } } })
end
local function MonthStart(today) return floor((Num(today) or ns.Today()) / 100) * 100 + 1 end

------------------------------------------------------------------------------------------
-- Recipe tracker (42)
------------------------------------------------------------------------------------------
-- The recipe names a character knows in a profession (from /fgui crafts' record): { [lower name] = true }, count.
local function Known(char, prof)
    local crafts = Root() and Root().crafts
    local list = type(crafts) == "table" and type(crafts[char]) == "table" and crafts[char][prof]
    local out, n = {}, 0
    for _, r in pairs(type(list) == "table" and list or {}) do
        if type(r) == "table" and Str(r.n) then out[r.n:lower()] = true; n = n + 1 end
    end
    return out, n
end
-- What a character can learn now, and what comes later, from the trainers seen:
--   trainers = ns.root.profTrainers, prof = the profession's name, skill, level, known = Known(), char.
-- Returns now = { { n, c, r, at = { trainer... } } } (cheapest place first) and later = { { n, r } } (by skill).
function ns.RecipeLearnable(trainers, prof, skill, level, known, char)
    local now, later, seenNow, seenLater = {}, {}, {}, {}
    skill, level = Num(skill) or 0, Num(level) or 1
    known = type(known) == "table" and known or {}
    for _, t in pairs(type(trainers) == "table" and trainers or {}) do
        if type(t) == "table" and t.prof == prof and type(t.services) == "table" then
            local mine = type(t.seen) == "table" and type(t.seen[char]) == "table" and t.seen[char] or {}
            for _, s in ipairs(t.services) do
                local name = type(s) == "table" and Str(s.n)
                if name and not known[name:lower()] and mine[name] ~= "u" then
                    local r, l = Num(s.r) or 0, Num(s.l) or 0
                    if r <= skill and l <= level then
                        local e = seenNow[name]
                        if not e then e = { n = name, c = Num(s.c) or 0, r = r, places = {} }; seenNow[name] = e; now[#now + 1] = e end
                        e.places[#e.places + 1] = t
                    elseif not seenLater[name] then
                        seenLater[name] = true
                        later[#later + 1] = { n = name, r = r }
                    end
                end
            end
        end
    end
    table.sort(now, function(a, b) if a.r ~= b.r then return a.r < b.r end return a.n < b.n end)
    table.sort(later, function(a, b) if a.r ~= b.r then return a.r < b.r end return a.n < b.n end)
    return now, later
end
-- Recipe items the merchants you have seen sell, for this profession, that you do not know: { { id, name, at } }.
local function VendorRecipes(prof, known)
    local out, seen = {}, {}
    local want = prof:lower()
    for _, m in pairs(ns.MerchantStore and ns.MerchantStore(false) or {}) do
        for id in pairs(type(m) == "table" and type(m.items) == "table" and m.items or {}) do
            if not seen[id] then
                seen[id] = true
                local class, _, subType = ItemKind(id)
                if class == 9 and subType and subType:lower() == want then
                    local name = ItemName(id)
                    local plain = name:match("^[^:]+:%s*(.+)$") or name
                    if not known[plain:lower()] then
                        local at = ns.MerchantNearest and ns.MerchantNearest(id)
                        out[#out + 1] = { id = id, name = name, at = at, price = ns.GoldVendorBuy and Num((ns.GoldVendorBuy(id))) }
                    end
                end
            end
        end
    end
    table.sort(out, function(a, b) return a.name < b.name end)
    return out
end
function ns:ShowRecipeTracker()
    local me = ns:CharKey()
    local alts = Root() and type(Root().alts) == "table" and Root().alts or {}
    local trainers = Root() and Root().profTrainers
    local lines = {}
    local function Character(char, full)
        local a = alts[char]
        local level = type(a) == "table" and Num(a.level) or 1
        for _, p in ipairs(type(a) == "table" and type(a.professions) == "table" and a.professions or {}) do
            local prof, skill = type(p) == "table" and Str(p.name), type(p) == "table" and Num(p.skill)
            if prof and skill then
                local known, n = Known(char, prof)
                local now, later = ns.RecipeLearnable(trainers, prof, skill, level, known, char)
                if full then
                    lines[#lines + 1] = { left = ns:AccentHex() .. format("%s %d/%d", prof, skill, Num(p.max) or skill) .. "|r",
                        right = format(ns:TrN(n, "%d recipe known", "%d recipes known"), n) }
                    for i, e in ipairs(now) do
                        if i > 12 then lines[#lines + 1] = { left = "    " .. format(ns:Tr("and %d more"), #now - 12), tone = "dim" }; break end
                        local t = ns.MerchantPick and ns.MerchantPick(e.places, Here(), ns.PlannerWorldPos) or e.places[1]
                        lines[#lines + 1] = { left = "    " .. ns:SignalHex("good") .. ns:Tr("learn now") .. "|r  " .. e.n,
                            right = ns:ToneHex("dim") .. format("%s (%s)  %s", tostring(t.name), ZoneName(t.map), ns:Coins(e.c)) .. "|r",
                            tip = { e.n, format(ns:Tr("Taught by %s in %s for %s."), tostring(t.name), ZoneName(t.map), ns:Coins(e.c)), ns:Tr("Click: the way there.") },
                            click = function() Go(t.name, format(ns:Tr("Learn %s from %s"), e.n, tostring(t.name)), t) end }
                    end
                    for i, e in ipairs(later) do
                        if i > 5 then break end
                        lines[#lines + 1] = { left = "    " .. ns:ToneHex("dim") .. format(ns:Tr("at %d: %s"), e.r, e.n) .. "|r" }
                    end
                    for i, r in ipairs(VendorRecipes(prof, known)) do
                        if i > 6 then break end
                        local at = r.at
                        lines[#lines + 1] = { left = "    " .. r.name, right = ns:ToneHex("dim") .. (at and Str(at.name) or "?") .. (r.price and ("  " .. ns:Coins(r.price)) or "") .. "|r",
                            tip = { r.name, ns:Tr("Sold by a merchant you have seen. Click: the way there.") },
                            click = function() if at then Go(at.name, format(ns:Tr("Buy %s from %s"), r.name, tostring(at.name)), at) end end }
                    end
                    if #now == 0 and not trainers then
                        lines[#lines + 1] = { left = "    " .. ns:Tr("Visit a trainer of this profession once: what they teach is noted for every character."), tone = "dim", wrap = true }
                    end
                elseif #now > 0 then
                    lines[#lines + 1] = { left = "    " .. format("%s %d", prof, skill), right = format(ns:TrN(#now, "%d to learn now", "%d to learn now"), #now) }
                end
            end
        end
    end
    Character(me, true)
    local others = {}
    for char in pairs(alts) do if char ~= me then others[#others + 1] = char end end
    table.sort(others)
    local header = false
    for _, char in ipairs(others) do
        local before = #lines
        Character(char, false)
        if #lines > before then
            table.insert(lines, before + 1, { left = Short(char), tone = "@accent" })
            if not header then table.insert(lines, before + 1, { left = "" }); header = true end
        end
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("No professions noted yet: log in, open each profession's window once and visit its trainer."), tone = "dim", wrap = true } end
    return ns:ShowList("RecipeTracker", "Recipes", lines, "Known from your profession windows; to learn from the trainers you have visited and the merchants you have seen.", 520, 460)
end

------------------------------------------------------------------------------------------
-- Node timers (44)
------------------------------------------------------------------------------------------
-- The nodes tapped in the last `window` seconds: { { name, map, x, y, ago, back (seconds left, 0 = likely back,
-- nil = not known), samples } }, the soonest back first.
function ns.NodeTimerRows(taps, back, now, window)
    local out = {}
    window = Num(window) or 3 * 3600
    for map, list in pairs(type(taps) == "table" and taps or {}) do
        for _, t in ipairs(type(list) == "table" and list or {}) do
            local at = type(t) == "table" and Num(t.at)
            if at and now - at >= 0 and now - at <= window and Str(t.n) then
                local gaps = type(back) == "table" and type(back[map]) == "table" and back[map][t.n] or nil
                local est, samples = ns.NodeBackEstimate(gaps)
                out[#out + 1] = { name = t.n, map = map, x = t.x, y = t.y, ago = now - at, back = est and max(0, est - (now - at)) or nil, samples = samples or 0 }
            end
        end
    end
    table.sort(out, function(a, b)
        local x, y = a.back or math.huge, b.back or math.huge
        if x ~= y then return x < y end
        return a.ago > b.ago
    end)
    return out
end
function ns:ShowNodeTimers()
    local root = Root() or {}
    local rows = ns.NodeTimerRows(root.nodeTaps, root.nodeBack, (Num((Ask(time))) or 0))
    local here = Here()
    local lines = {}
    for _, r in ipairs(rows) do
        local when
        if r.back == nil then when = ns:ToneHex("dim") .. ns:Tr("not measured yet") .. "|r"
        elseif r.back <= 0 then when = ns:SignalHex("good") .. ns:Tr("likely back now") .. "|r"
        else when = format(ns:Tr("back in about %s"), ns.TimeLeft(r.back)) end
        local place = (here and here.map == r.map) and "" or ("  " .. ns:ToneHex("dim") .. ZoneName(r.map) .. "|r")
        lines[#lines + 1] = { left = r.name .. place, right = ns.Ago(r.ago) .. "  ·  " .. when,
            tip = { r.name, r.samples > 0 and format(ns:TrN(r.samples, "From %d time you tapped one here again.", "From the %d times you tapped one here again."), r.samples)
                or ns:Tr("Tap the same node again when it is back, and the add-on learns how long it takes here."), ns:Tr("Click: the way there.") },
            click = function() Go(r.name, r.name, r) end }
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("No nodes tapped in the last three hours."), tone = "dim" } end
    return ns:ShowList("NodeTimers", "Node timers", lines,
        "Nodes you gathered lately. \"Back within\" is learned from the times you tapped the same node again; another player may take it first.", 480, 360)
end

------------------------------------------------------------------------------------------
-- Profit by profession (49): this month's auction sales, by character and by what made them.
------------------------------------------------------------------------------------------
-- Where a sale came from: a profession's name (a character's craft), or "Herbs", "Ore and stone", "Leather", "Other".
-- made = { [lower item name] = profession } for the character who sold it.
function ns.SaleSource(item, made, kind)
    local p = type(made) == "table" and Str(item) and made[item:lower()]
    if p then return p end
    if kind == 9 then return "Herbs" elseif kind == 7 then return "Ore and stone" elseif kind == 6 then return "Leather" end
    return "Other"
end
local GATHER_SUB = { [9] = 9, [7] = 7, [6] = 6 }       -- (trade goods: herb, metal and stone, leather)
local function MadeBy(char)
    local out = {}
    local crafts = Root() and Root().crafts
    for prof, list in pairs(type(crafts) == "table" and type(crafts[char]) == "table" and crafts[char] or {}) do
        for _, r in pairs(type(list) == "table" and list or {}) do
            local id = type(r) == "table" and Num(r.i)
            if id then
                local ok, name = pcall(ns.GetItemInfo, ns, id)
                if ok and Str(name) then out[name:lower()] = prof end
            end
        end
    end
    return out
end
-- sales (the history's "s" rows from `since` on) -> { { char, total, by = { { source, money, n } } } }, the richest first.
function ns.ProfitByProfession(list, since, madeOf, kindOf)
    local chars = {}
    for _, r in ipairs(type(list) == "table" and list or {}) do
        if type(r) == "table" and r.k == "s" and Num(r.day) and r.day >= since and Num(r.money) and Str(r.char) then
            local c = chars[r.char]
            if not c then c = { char = r.char, total = 0, src = {}, made = madeOf(r.char) }; chars[r.char] = c end
            local _, sub = kindOf(r.item)
            local source = ns.SaleSource(r.item, c.made, sub and GATHER_SUB[sub])
            local s = c.src[source]
            if not s then s = { source = source, money = 0, n = 0, items = {} }; c.src[source] = s end
            s.money, s.n = s.money + r.money, s.n + 1
            s.items[r.item] = (s.items[r.item] or 0) + r.money
            c.total = c.total + r.money
        end
    end
    local out = {}
    for _, c in pairs(chars) do
        c.by = {}
        for _, s in pairs(c.src) do c.by[#c.by + 1] = s end
        table.sort(c.by, function(a, b) if a.money ~= b.money then return a.money > b.money end return a.source < b.source end)
        c.src, c.made = nil, nil
        out[#out + 1] = c
    end
    table.sort(out, function(a, b) if a.total ~= b.total then return a.total > b.total end return a.char < b.char end)
    return out
end
-- What one made item's materials cost now (the character's recipe for it), or nil.
local function MaterialCost(char, item)
    local rec = Root() and type(Root().goldChars) == "table" and Root().goldChars[char]
    for _, r in pairs(type(rec) == "table" and type(rec.recipes) == "table" and rec.recipes or {}) do
        if type(r) == "table" and Num(r.out) and ItemName(r.out):lower() == item:lower() and ns.GoldCraftMargin then
            local margin, cost = ns.GoldCraftMargin(r)
            if margin and cost then return floor(cost / max(1, ((Num(r.nMin) or 1) + (Num(r.nMax) or Num(r.nMin) or 1)) / 2)) end
        end
    end
    return nil
end
function ns:ShowProfessionProfit()
    local list = ns.AuctionHistoryList and ns.AuctionHistoryList(false) or {}
    local today = ns.Today()
    local rows = ns.ProfitByProfession(list, MonthStart(today), MadeBy, function(name)
        local ok, _, _, _, _, _, _, _, _, _, _, _, classID, subID = pcall(ns.GetItemInfo, ns, name)
        if ok and Num(classID) == 7 then return 7, Num(subID) end
        return nil
    end)
    local lines = {}
    for _, c in ipairs(rows) do
        lines[#lines + 1] = { left = ns:AccentHex() .. Short(c.char) .. "|r", right = ns:Coins(c.total) }
        for _, s in ipairs(c.by) do
            local cost, costed = 0, false
            for item, money in pairs(s.items) do
                local each = MaterialCost(c.char, item)
                if each then
                    local n = 0
                    for _, r in ipairs(list) do if r.k == "s" and r.char == c.char and r.item == item and Num(r.day) and r.day >= MonthStart(today) then n = n + (Num(r.count) or 1) end end
                    cost, costed = cost + each * n, true
                end
            end
            local right = ns:Coins(s.money)
            if costed then right = right .. "  " .. ns:ToneHex("dim") .. format(ns:Tr("materials about %s"), ns:Coins(cost)) .. "|r" end
            lines[#lines + 1] = { left = "    " .. ns:Tr(s.source) .. "  " .. ns:ToneHex("dim") .. format(ns:TrN(s.n, "%d sale", "%d sales"), s.n) .. "|r", right = right }
        end
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("No auction sales noted this month at this auction house. Sales are read from their letters as you open the mailbox."), tone = "dim", wrap = true } end
    return ns:ShowList("ProfessionProfit", "Profit by profession this month", lines,
        "What sold, after the auction house's cut, by what made it: a profession's craft, or what you gathered. Materials at today's prices.", 500, 400)
end

------------------------------------------------------------------------------------------
-- Reagent bank planner (53): who uses each material (their recipes and enchants) and who holds it.
------------------------------------------------------------------------------------------
-- users = { [itemID] = { [char] = recipes using it } }; holds = { [char] = { [itemID] = n } }.
-- Returns { { id, keep (the character to keep it on), moves = { { from, n } } } } where some is on another character.
function ns.ReagentPlan(users, holds)
    local out = {}
    for id, who in pairs(type(users) == "table" and users or {}) do
        local keep, most = nil, 0
        for char, n in pairs(who) do if n > most or (n == most and keep and char < keep) then keep, most = char, n end end
        if keep then
            local moves = {}
            for char, items in pairs(type(holds) == "table" and holds or {}) do
                local n = type(items) == "table" and Num(items[id])
                if n and n > 0 and char ~= keep and not who[char] then moves[#moves + 1] = { from = char, n = n } end
            end
            if #moves > 0 then
                table.sort(moves, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.from < b.from end)
                out[#out + 1] = { id = id, keep = keep, moves = moves }
            end
        end
    end
    table.sort(out, function(a, b) if a.keep ~= b.keep then return a.keep < b.keep end return a.id < b.id end)
    return out
end
local function Users()
    local users = {}
    for char, rec in pairs(Root() and type(Root().goldChars) == "table" and Root().goldChars or {}) do
        for _, list in ipairs({ type(rec) == "table" and rec.recipes, ns.KnownEnchants and (ns.KnownEnchants(char)) }) do
            for _, r in pairs(type(list) == "table" and list or {}) do
                for _, g in ipairs(type(r) == "table" and type(r.reagents) == "table" and r.reagents or {}) do
                    local id = type(g) == "table" and Num(g.id)
                    if id then users[id] = users[id] or {}; users[id][char] = (users[id][char] or 0) + 1 end
                end
            end
        end
    end
    return users
end
local function Holds()
    local out = {}
    local inv = Root() and Root().inventory
    for char, c in pairs(type(inv) == "table" and type(inv.chars) == "table" and inv.chars or {}) do
        local items = {}
        for _, where in ipairs({ "bags", "bank" }) do
            for _, slot in ipairs(type(c) == "table" and type(c[where]) == "table" and c[where] or {}) do
                local id = type(slot) == "table" and ns:ItemIDOf(slot[1])
                if id then items[id] = (items[id] or 0) + (Num(slot[2]) or 1) end
            end
        end
        out[char] = items
    end
    return out
end
function ns:ShowReagentPlan()
    local plan = ns.ReagentPlan(Users(), Holds())
    local lines, last = {}, nil
    for _, p in ipairs(plan) do
        if p.keep ~= last then
            last = p.keep
            if #lines > 0 then lines[#lines + 1] = { left = "" } end
            lines[#lines + 1] = { left = ns:AccentHex() .. format(ns:Tr("Keep on %s"), Short(p.keep)) .. "|r" }
        end
        local from = {}
        for i, m in ipairs(p.moves) do if i <= 3 then from[#from + 1] = format("%s %d", Short(m.from), m.n) end end
        lines[#lines + 1] = { left = "    " .. ItemName(p.id), right = ns:ToneHex("dim") .. format(ns:Tr("mail from %s"), table.concat(from, ", ")) .. "|r" }
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("Every material is already on a character whose recipes use it, as far as your bags, banks and profession windows were last seen."), tone = "dim", wrap = true } end
    return ns:ShowList("ReagentPlan", "Materials: keep them where they are used", lines,
        "Each material on the character whose recipes and enchants use it most. Bags and banks as you last saw them; you do the mailing.", 500, 420)
end

------------------------------------------------------------------------------------------
-- Craft-to-sell ideas for this auction house (54): every character's crafts here, ranked by margin and by how well
-- they sell: your own sales this last month, how many days a price was seen, and how many are listed.
------------------------------------------------------------------------------------------
-- c = { margin, sold (your sales in 30 days), days (days with a price), listed }. A score (0 when not worth it).
function ns.SellWellScore(c)
    local margin = type(c) == "table" and Num(c.margin)
    if not margin or margin <= 0 then return 0 end
    local sold, days, listed = Num(c.sold) or 0, Num(c.days) or 0, Num(c.listed)
    local steady = (days >= 7 and 1) or (days >= 3 and 0.7) or 0.4      -- (a price seen on many days: a market that keeps going)
    local crowd = (listed and listed > 40) and 0.6 or 1                   -- (many listed: slow to sell)
    return floor(margin * (1 + min(sold, 10) * 0.5) * steady * crowd)
end
function ns:ShowSellWell()
    local today = ns.Today()
    local sold = {}
    for _, r in ipairs(ns.AuctionHistoryList and ns.AuctionHistoryList(false) or {}) do
        if type(r) == "table" and r.k == "s" and Num(r.day) and ns.DaysBetween(r.day, today) <= 30 and Str(r.item) then
            sold[r.item:lower()] = (sold[r.item:lower()] or 0) + (Num(r.count) or 1)
        end
    end
    local seen, rows = {}, {}
    for char, rec in pairs(Root() and type(Root().goldChars) == "table" and Root().goldChars or {}) do
        for _, r in pairs(type(rec) == "table" and type(rec.recipes) == "table" and rec.recipes or {}) do
            local out = type(r) == "table" and Num(r.out)
            if out and not seen[out] and ns.GoldCraftMargin then
                seen[out] = true
                local margin, cost, _, day = ns.GoldCraftMargin(r, today)
                if margin and margin > 0 then
                    local e = ns.PriceEntry(out)
                    local _, days = ns.AuctionUsual(e)
                    local name = ItemName(out)
                    local c = { id = out, name = name, char = char, margin = margin, cost = cost, day = day, sold = sold[name:lower()] or 0,
                        days = days or 0, listed = type(e) == "table" and Num(e.listed) or nil }
                    c.score = ns.SellWellScore(c)
                    if c.score > 0 then rows[#rows + 1] = c end
                end
            end
        end
    end
    table.sort(rows, function(a, b) if a.score ~= b.score then return a.score > b.score end return a.name < b.name end)
    local lines = {}
    for i, c in ipairs(rows) do
        if i > 20 then break end
        local words = {}
        if c.sold > 0 then words[#words + 1] = format(ns:TrN(c.sold, "%d of yours sold this month", "%d of yours sold this month"), c.sold) end
        words[#words + 1] = format(ns:TrN(c.days, "a price on %d day", "a price on %d days"), c.days)
        if c.listed then words[#words + 1] = format(ns:Tr("%d listed"), c.listed) end
        lines[#lines + 1] = { left = c.name .. "  " .. ns:ToneHex("dim") .. Short(c.char) .. "|r", right = format(ns:Tr("%s each"), ns:Coins(c.margin)),
            tip = { c.name, table.concat(words, " · "), format(ns:Tr("Materials %s; the price is the usual one after the house's cut."), ns:Coins(c.cost)),
                c.day and ns.DaysBetween(c.day, today) > 7 and ns:Tr("Prices more than a week old: scan before you craft.") or nil } }
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("No craft of yours sells for more than its materials here, from the prices you have seen. Open your profession windows and scan prices first."), tone = "dim", wrap = true } end
    return ns:ShowList("SellWell", "Crafts that sell well here", lines,
        "Your characters' crafts, by what each makes over its materials, and how well it sells at this auction house: your own sales, the days a price was seen, how many are listed.", 520, 420)
end

------------------------------------------------------------------------------------------
-- Enchant price list (56): as text to copy, for an offer you type yourself.
------------------------------------------------------------------------------------------
-- enchants = { [id] = { name, reagents } }; source(id) -> { price } or nil. Returns the text and how many were priced.
function ns.EnchantListText(enchants, source, header)
    local rows = {}
    for _, e in pairs(type(enchants) == "table" and enchants or {}) do
        if type(e) == "table" and Str(e.name) and type(e.reagents) == "table" then
            local cost, parts, priced = 0, {}, true
            for _, g in ipairs(e.reagents) do
                local s = source(g.id)
                local each = type(s) == "table" and Num(s.price)
                if each then cost = cost + each * (Num(g.need) or 1) else priced = false end
                parts[#parts + 1] = format("%d %s", Num(g.need) or 1, ItemName(g.id))
            end
            rows[#rows + 1] = { name = e.name, cost = priced and cost or nil, parts = table.concat(parts, ", ") }
        end
    end
    table.sort(rows, function(a, b) return a.name < b.name end)
    local out, n = { header }, 0
    for _, r in ipairs(rows) do
        if r.cost then n = n + 1 end
        out[#out + 1] = format("%s - %s (%s)", r.name, r.cost and ns:CoinsPlain(r.cost) or ns:Tr("materials not priced"), r.parts)
    end
    return table.concat(out, "\n"), n
end
-- Copper as plain text, for a chat line: "1g 20s 5c".
function ns:CoinsPlain(c)
    c = floor(Num(c) or 0)
    local g, s, k = floor(c / 10000), floor(c / 100) % 100, c % 100
    local parts = {}
    if g > 0 then parts[#parts + 1] = g .. "g" end
    if s > 0 then parts[#parts + 1] = s .. "s" end
    if k > 0 or #parts == 0 then parts[#parts + 1] = k .. "c" end
    return table.concat(parts, " ")
end
function ns:ShowEnchantList()
    local all = Root() and type(Root().goldChars) == "table" and Root().goldChars or {}
    local me = ns:CharKey()
    local who, list = nil, nil
    local mine, n = ns.KnownEnchants(me)
    if n > 0 then who, list = me, mine end
    if not who then
        local keys = {}
        for char in pairs(all) do keys[#keys + 1] = char end
        table.sort(keys)
        for _, char in ipairs(keys) do
            local l, c = ns.KnownEnchants(char)
            if c > 0 then who, list = char, l; break end
        end
    end
    if not who then ns:Print("No enchants noted yet: open Enchanting's window once on your enchanter."); return nil end
    local text = ns.EnchantListText(list, function(id) return ns.MaterialSource and ns.MaterialSource(id) end,
        format(ns:Tr("%s's enchants, with what their materials cost at your prices. Copy what you like and type your own offer: nothing is sent for you."), Short(who)))
    return ns:ShowTextWindow(ns:Tr("Enchant price list"), text)
end

------------------------------------------------------------------------------------------
-- Fishing helper (57): where to fish for your skill, and the catches worth selling.
------------------------------------------------------------------------------------------
-- The skill a zone's waters ask, by map (the usual classic values; WoW: Forever may differ). Below it you catch
-- little; under it + 95, fish get away.
ns.FISH_ZONES = {}
do
    local bands = {
        { 1, { 1429, 1411, 1412, 1438, 1426, 1420, 1453, 1455, 1457, 1454, 1456, 1458 } },
        { 55, { 1436, 1432, 1413, 1439, 1421 } },
        { 130, { 1433, 1431, 1437, 1440, 1442, 1424, 1443, 1441, 1416, 1417, 1445, 1434, 1435 } },
        { 205, { 1447, 1444, 1425, 1446, 1448, 1449, 1422, 1419 } },
        { 330, { 1428, 1423, 1430, 1450, 1451, 1452 } },
    }
    for _, b in ipairs(bands) do for _, map in ipairs(b[2]) do ns.FISH_ZONES[map] = b[1] end end
end
-- The rows: { { map, need, catches, value (per catch, copper), best = { { id, worth } } } }: the zones your skill
-- fishes without fish getting away first, the dearest catch per cast first; then those you can fish at all.
function ns.FishSpotRows(skill, book, worth)
    skill = Num(skill) or 0
    local rows, seen = {}, {}
    local function Row(map, need)
        if seen[map] then return end
        seen[map] = true
        local m = type(book) == "table" and type(book[map]) == "table" and book[map] or nil
        local catches = m and Num(m.n) or 0
        local total, best = 0, {}
        for id, q in pairs(m and type(m.items) == "table" and m.items or {}) do
            local w = Num(id) and Num(q) and worth(id)
            if w then
                total = total + w * q
                if w > 0 then best[#best + 1] = { id = id, worth = w, n = q } end
            end
        end
        table.sort(best, function(a, b) if a.worth * a.n ~= b.worth * b.n then return a.worth * a.n > b.worth * b.n end return a.id < b.id end)
        need = need or (m and Num(m.lo)) or nil
        local secs = m and Num(m.secs) or 0                                 -- (15.5, idea 78) an hour's catches and worth, after 10 minutes
        rows[#rows + 1] = { map = map, need = need, catches = catches, value = catches > 0 and floor(total / catches) or nil, best = best,
            fits = need == nil or skill >= need, clean = need ~= nil and skill >= need + 95,
            secs = secs, perHour = secs >= 600 and floor(total * 3600 / secs) or nil, catchesHour = secs >= 600 and floor(catches * 3600 / secs + 0.5) or nil }
    end
    for map, need in pairs(ns.FISH_ZONES) do if skill + 30 >= need or (type(book) == "table" and book[map]) then Row(map, need) end end
    for map in pairs(type(book) == "table" and book or {}) do if Num(map) then Row(map, ns.FISH_ZONES[map]) end end
    table.sort(rows, function(a, b)
        if a.fits ~= b.fits then return a.fits end
        if a.clean ~= b.clean then return a.clean end
        local x, y = a.value or -1, b.value or -1
        if x ~= y then return x > y end
        if (a.need or 0) ~= (b.need or 0) then return (a.need or 0) > (b.need or 0) end
        return a.map < b.map
    end)
    return rows
end
function ns:ShowFishSpots()
    local skill = ns.FishingSkill and ns.FishingSkill()
    local book = {}
    for map, m in pairs(Root() and type(Root().fishBook) == "table" and Root().fishBook or {}) do book[map] = m end
    local next14 = Root() and Root().nextFishing                           -- (the 14.0 fishing statistics, when kept)
    for map, m in pairs(type(next14) == "table" and type(next14.maps) == "table" and next14.maps or {}) do
        if Num(map) and map > 0 and not book[map] and type(m) == "table" then book[map] = { n = Num(m.windows) or 0, items = m.items } end
    end
    local rows = ns.FishSpotRows(skill, book, function(id) return ns.GoldItemValue and Num((ns.GoldItemValue(id))) or 0 end)
    local lines = {}
    if not skill then lines[#lines + 1] = { left = ns:Tr("No fishing skill: a fishing trainer teaches it in every capital."), tone = "dim", wrap = true } end
    for i, r in ipairs(rows) do
        if i > 25 then break end
        local need = r.need and (r.clean and ns:SignalHex("good") .. format(ns:Tr("skill %d"), r.need) .. "|r"
            or r.fits and format(ns:Tr("skill %d, fish get away below %d"), r.need, r.need + 95)
            or ns:SignalHex("bad") .. format(ns:Tr("skill %d"), r.need) .. "|r") or ns:ToneHex("dim") .. ns:Tr("skill not known") .. "|r"
        local tip = { ZoneName(r.map) }
        if r.catches > 0 then
            tip[#tip + 1] = format(ns:TrN(r.catches, "%d catch of yours here, about %s each.", "%d catches of yours here, about %s each."), r.catches, ns:Coins(r.value or 0))
            if r.perHour then tip[#tip + 1] = format(ns:Tr("About %d catches and %s an hour, over %s of fishing here."), r.catchesHour, ns:Coins(r.perHour), ns.TimeLeft(r.secs)) end   -- (15.5)
            for j, b in ipairs(r.best) do
                if j > 5 then break end
                tip[#tip + 1] = format("%s  %s", ItemName(b.id), ns:Coins(b.worth))
            end
        else tip[#tip + 1] = ns:Tr("You have not fished here yet.") end
        local best = r.best[1] and ItemName(r.best[1].id) or nil
        local hour = r.perHour and ("  " .. ns:ToneHex("dim") .. format(ns:Tr("%s an hour"), ns:Coins(r.perHour)) .. "|r") or ""     -- (15.5)
        lines[#lines + 1] = { left = ZoneName(r.map) .. (best and ("  " .. ns:ToneHex("dim") .. best .. "|r") or "") .. hour, right = need, tip = tip }
    end
    return ns:ShowList("FishSpots", format("%s: %s", ns:Tr("Fishing"), skill and tostring(skill) or "-"), lines,
        "Zones by the skill their waters ask (the usual values; WoW: Forever may differ), and what your own catches there are worth.", 500, 420, { rawTitle = true })
end

------------------------------------------------------------------------------------------
-- Auction history as text (60)
------------------------------------------------------------------------------------------
local function CsvField(v)
    v = tostring(v == nil and "" or v)
    if v:find("[,\"\n]") then v = "\"" .. v:gsub("\"", "\"\"") .. "\"" end
    return v
end
function ns.AuctionHistoryCSV(list)
    local out = { "kind,date,character,item,count,copper" }
    for _, r in ipairs(type(list) == "table" and list or {}) do
        if type(r) == "table" and (r.k == "s" or r.k == "b") then
            local d = tostring(Num(r.day) or 0)
            out[#out + 1] = table.concat({ r.k == "s" and "sale" or "purchase", d:sub(1, 4) .. "-" .. d:sub(5, 6) .. "-" .. d:sub(7, 8),
                CsvField(r.char), CsvField(r.item), tostring(Num(r.count) or 1), tostring(Num(r.money) or 0) }, ",")
        end
    end
    return table.concat(out, "\n"), #out - 1
end
function ns:ShowAuctionHistory()
    local text, n = ns.AuctionHistoryCSV(ns.AuctionHistoryList and ns.AuctionHistoryList(false) or {})
    if n == 0 then ns:Print("No auction sales or purchases noted yet at this auction house: they are read from their letters as you open the mailbox."); return nil end
    return ns:ShowTextWindow(ns:Tr("Auction history as CSV"), text)
end

------------------------------------------------------------------------------------------
-- Prices too old to trust (59): a gold idea priced from auction prices more than a week old says so, in its words.
------------------------------------------------------------------------------------------
ns.GOLD_TRUST_DAYS = 7
function ns.GoldTooOld(idea, today)
    local day = type(idea) == "table" and Num(idea.priceDay)
    return day ~= nil and ns.DaysBetween(day, today or ns.Today()) > ns.GOLD_TRUST_DAYS
end
do
    local prevWords = ns.GoldMoreWords
    if prevWords then
        ns.GoldMoreWords = function(idea, text, today)
            local out = prevWords(idea, text, today)
            if ns.GoldTooOld(idea, today) then out = out .. " · " .. ns:SignalHex("bad") .. ns:Tr("prices too old to trust: scan first") .. "|r" end
            return out
        end
    end
end

ns.FolderFileDone("gold", "GoldTrade15.lua")
