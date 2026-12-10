local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (14.5) Gold and the economy, group C: the parts that must work while the gold folder is not loaded.
--   Bags in each section by what a stack is worth: at a vendor, or the better of the auction house and a vendor (65)
--   The merchants you visit, and what each sells, so a flip or a shopping list names the nearest one (70)
--   "Undercut by" on your own auctions, beside the auction house's Auctions tab, from today's prices (72)
--   The cheapest way to get a material: auction, vendor (the nearest) or made by one of your characters (75)
--   Disenchant or sell?: what disenchanting is likely to give, with an enchanter on the account (76)
-- Nothing here buys, sells, posts or crafts: those stay your own clicks.
------------------------------------------------------------------------------------------
local floor, max, min, huge, sqrt = math.floor, math.max, math.min, math.huge, math.sqrt

local function Num(v)
    if Secret(v) or type(v) ~= "number" or v ~= v or v == huge or v == -huge then return nil end
    return v
end
local function Str(v)
    if Secret(v) or type(v) ~= "string" or v == "" then return nil end
    return v
end
-- The first answers of a game call, through pcall; nil when it fails or the first is hidden.
local function Ask(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c = pcall(fn, ...)
    if not ok or Secret(a) then return nil end
    return a, b, c
end
local function ItemName(id)
    local ok, name = pcall(ns.GetItemInfo, ns, id)
    return ok and Str(name) or format(ns:Tr("item %d"), tonumber(id) or 0)
end
-- What a vendor pays for one (0 for nothing).
local function VendorPays(id)
    local ok, _, _, _, _, _, _, _, _, _, _, vendor = pcall(ns.GetItemInfo, ns, id)
    return (ok and Num(vendor) and vendor > 0) and vendor or 0
end
local function Root() return type(ns.root) == "table" and ns.root or nil end
local function Now() local t = Num((Ask(GetTime))); return t or 0 end

------------------------------------------------------------------------------------------
-- Sorting by value (65): bagSortBy = "quality" (the window's own order), "worth" or "vendor".
------------------------------------------------------------------------------------------
ns.BAG_SORT_BY = { "quality", "worth", "vendor" }
-- What a stack is worth for the bag order: "vendor" what a vendor pays; otherwise the better of the
-- auction house (after its cut) and a vendor.
function ns.BagStackWorth(id, count, by, today)
    id = Num(id)
    if not id then return 0 end
    count = max(1, Num(count) or 1)
    local each = 0
    if by == "vendor" then each = VendorPays(id)
    elseif ns.GoldItemValue then each = Num((ns.GoldItemValue(id, today))) or 0 end
    return each * count
end
local worthMemo, worthAt, worthBy = {}, -100, nil
local function StackWorth(info, by)
    local id, n = Num(info.itemID), Num(info.stackCount) or 1
    if not id then return 0 end
    local now = Now()
    if by ~= worthBy or now - worthAt > 30 then worthMemo, worthAt, worthBy = {}, now, by end   -- (prices change: asked again after 30 s)
    local each = worthMemo[id]
    if not each then each = ns.BagStackWorth(id, 1, by); worthMemo[id] = each end
    return each * n
end
-- The bag window's order inside a section: the dearest stack first. nil (the window's own order) when the
-- setting is "quality", or when both are worth the same.
function ns.BagWorthLess(a, b)
    local by = type(ns.db) == "table" and ns.db.bagSortBy or nil
    if (by ~= "worth" and by ~= "vendor") or type(a) ~= "table" or type(b) ~= "table" then return nil end
    local wa, wb = StackWorth(a, by), StackWorth(b, by)
    if wa ~= wb then return wa > wb end
    return nil
end

------------------------------------------------------------------------------------------
-- The merchants you visit (70): ns.root.goldMerchants = { [name@map] = { name, map, x, y, visits, last,
-- items = { [itemID] = true } } }, at most MERCHANT_CAP (the longest unvisited go first), each with at most
-- MERCHANT_ITEMS items sold for copper. Read at each visit; nothing is asked of the game away from a merchant.
------------------------------------------------------------------------------------------
local MERCHANT_CAP, MERCHANT_ITEMS = 150, 200
function ns.MerchantStore(create)
    local root = Root()
    if not root then return nil end
    if type(root.goldMerchants) ~= "table" then
        if not create then return nil end
        root.goldMerchants = {}
    end
    return root.goldMerchants
end
-- Note a visit: at = { name, map, x, y }, ids = the items it sells for copper. True when kept.
function ns.MerchantNote(store, at, ids, today)
    if type(store) ~= "table" or type(at) ~= "table" or not Str(at.name) then return false end
    local map = Num(at.map)
    local key = at.name .. "@" .. tostring(map or 0)
    local m = store[key]
    if type(m) ~= "table" then
        local keys = {}
        for k in pairs(store) do keys[#keys + 1] = k end
        if #keys >= MERCHANT_CAP then                              -- (full: the longest unvisited goes)
            table.sort(keys, function(a, b)
                local la, lb = type(store[a]) == "table" and Num(store[a].last) or 0, type(store[b]) == "table" and Num(store[b].last) or 0
                if la ~= lb then return la < lb end
                return a < b
            end)
            store[keys[1]] = nil
        end
        m = { name = at.name, visits = 0, items = {} }
        store[key] = m
    end
    m.map, m.x, m.y = map, Num(at.x), Num(at.y)
    m.visits = (Num(m.visits) or 0) + 1
    m.last = Num(today) or ns.Today()
    local items, n = {}, 0
    for _, id in ipairs(type(ids) == "table" and ids or {}) do
        if Num(id) and not items[id] and n < MERCHANT_ITEMS then items[id] = true; n = n + 1 end
    end
    if n > 0 then m.items = items end
    return true
end
-- The merchants you have seen sell item `id`.
function ns.MerchantsSelling(id, store)
    store = store or ns.MerchantStore(false)
    local out = {}
    if type(store) ~= "table" or not Num(id) then return out end
    for _, m in pairs(store) do
        if type(m) == "table" and type(m.items) == "table" and m.items[id] then out[#out + 1] = m end
    end
    return out
end
-- Of these merchants, the nearest to `here` ({ map, x, y }): the same continent by world yards (worldPos(map, x, y)
-- -> continent, wx, wy), else the same map by map percent; with no way to tell, the one you visit most.
-- Returns the merchant and the distance (yards, or nil).
function ns.MerchantPick(list, here, worldPos)
    if type(list) ~= "table" or #list == 0 then return nil end
    local best, bestD, bestKind
    local hc, hx, hy
    if type(here) == "table" and type(worldPos) == "function" then hc, hx, hy = worldPos(here.map, here.x, here.y) end
    for _, m in ipairs(list) do
        local d, kind
        if hc and Num(m.map) and Num(m.x) and Num(m.y) then
            local c, wx, wy = worldPos(m.map, m.x, m.y)
            if c ~= nil and c == hc and Num(wx) and Num(wy) then d, kind = sqrt((wx - hx) ^ 2 + (wy - hy) ^ 2), 1 end
        end
        if not d and type(here) == "table" and Num(here.map) and m.map == here.map and Num(m.x) and Num(m.y) and Num(here.x) and Num(here.y) then
            d, kind = sqrt((m.x - here.x) ^ 2 + (m.y - here.y) ^ 2) * 10, 2       -- (map percent x 10: a rough yard)
        end
        if not d then d, kind = -(Num(m.visits) or 0), 3 end            -- (no telling: the most visited)
        if not best or kind < bestKind or (kind == bestKind and (d < bestD or (d == bestD and tostring(m.name) < tostring(best.name)))) then
            best, bestD, bestKind = m, d, kind
        end
    end
    return best, (bestKind and bestKind < 3) and floor(bestD + 0.5) or nil
end
local function Here()
    local map = Num((Ask(C_Map and C_Map.GetBestMapForUnit, "player")))
    if not map or not ns.MapPosition then return map and { map = map } or nil end
    local ok, x, y = pcall(ns.MapPosition, map, "player")
    x, y = ok and Num(x), ok and Num(y)
    if not (x and y) then return { map = map } end
    return { map = map, x = x * 100, y = y * 100 }
end
-- The nearest merchant you have seen sell item `id`, as { name, map, x, y } (a step Go can take), how many
-- sell it, and the distance in yards (nil when not known).
function ns.MerchantNearest(id, here)
    local list = ns.MerchantsSelling(id)
    if #list == 0 then return nil, 0 end
    local m, d = ns.MerchantPick(list, here or Here(), ns.PlannerWorldPos)
    if not m then return nil, #list end
    return { name = m.name, map = m.map, x = m.x, y = m.y, visits = m.visits }, #list, d
end

do
    -- the recorder: a moment after the merchant window opens, what it sells for copper
    local function CostsMore(i)
        local n = Num((Ask(GetMerchantItemCostInfo, i)))
        return n ~= nil and n > 0
    end
    local function Record()
        if ns.Yes(Ask(InCombatLockdown)) then return end
        local at = ns.GoldMerchantHere and ns.GoldMerchantHere() or nil
        if type(at) ~= "table" then return end
        local n = Num((Ask(GetMerchantNumItems))) or 0
        local ids = {}
        local M = C_MerchantFrame
        for i = 1, min(n, 300) do
            local id = Num((Ask(GetMerchantItemID, i)))
            local info = id and type(M) == "table" and Ask(M.GetItemInfo, i)
            local price = type(info) == "table" and Num(info.price)
            if price and price > 0 and not ns.Yes(info.hasExtendedCost) and not CostsMore(i) then ids[#ids + 1] = id end
        end
        ns.MerchantNote(ns.MerchantStore(true), at, ids, ns.Today())
    end
    local ev, gen = CreateFrame("Frame"), 0
    pcall(ev.RegisterEvent, ev, "MERCHANT_SHOW")
    ev:SetScript("OnEvent", ns:Guard("Merchants", function(_, event)
        if event ~= "MERCHANT_SHOW" then return end
        gen = gen + 1
        local mine = gen
        ns:After(0.6, function() if mine == gen then pcall(Record) end end)
    end))
end

------------------------------------------------------------------------------------------
-- The cheapest source of a material (75): an auction (today's lowest, else the usual), a vendor (the nearest you
-- have seen sell it) or made by one of your characters from a recipe they know (its reagents at their cheapest,
-- for one made). { price, from = "auction"|"vendor"|"craft", day, at = merchant, who = character } or nil.
------------------------------------------------------------------------------------------
local function AuctionEach(id, today)
    local e = ns.PriceEntry and ns.PriceEntry(id)
    if type(e) ~= "table" then return nil end
    local p = e.price
    if e.day ~= today then p = ns.AuctionUsual(e) or e.price end
    p = Num(p)
    if not p or p <= 0 then return nil end
    return p, Num(e.day)
end
local function VendorEach(id)
    if type(ns.GoldVendorBuy) ~= "function" then return nil end
    local ok, buy = pcall(ns.GoldVendorBuy, id)
    buy = ok and Num(buy) or nil
    return (buy and buy > 0) and buy or nil
end
-- The recipes your characters know that make item `id`: { { rec, who } } (from the gold advisor's recipe record).
local recipeIndex, indexAt = nil, -100
function ns.RecipesMaking(id, chars)
    local fresh = chars ~= nil
    chars = chars or (Root() and Root().goldChars)
    if not fresh and recipeIndex and Now() - indexAt < 10 then return recipeIndex[id] or {} end
    local index = {}
    for key, c in pairs(type(chars) == "table" and chars or {}) do
        for _, rec in pairs(type(c) == "table" and type(c.recipes) == "table" and c.recipes or {}) do
            local out = type(rec) == "table" and Num(rec.out)
            if out and not rec.incomplete and type(rec.reagents) == "table" and #rec.reagents > 0 then
                index[out] = index[out] or {}
                local list = index[out]
                list[#list + 1] = { rec = rec, who = tostring(key) }
            end
        end
    end
    if not fresh then recipeIndex, indexAt = index, Now() end
    return index[id] or {}
end
function ns.MaterialSource(id, today, chars)
    id = Num(id)
    if not id then return nil end
    today = today or ns.Today()
    local best
    local function Offer(s) if s.price and s.price > 0 and (not best or s.price < best.price) then best = s end end
    local v = VendorEach(id)
    if v then Offer({ price = v, from = "vendor", at = (ns.MerchantNearest(id)) }) end
    for _, r in ipairs(ns.RecipesMaking(id, chars)) do
        local cost, ok = 0, true
        for _, g in ipairs(r.rec.reagents) do
            local need = type(g) == "table" and Num(g.need)
            local each = need and (VendorEach(g.id) or AuctionEach(g.id, today))
            if not each then ok = false; break end
            cost = cost + each * need
        end
        local made = ((Num(r.rec.nMin) or 1) + (Num(r.rec.nMax) or Num(r.rec.nMin) or 1)) / 2
        if ok and made > 0 then Offer({ price = floor(cost / made + 0.5), from = "craft", who = r.who }) end
    end
    local a, day = AuctionEach(id, today)
    if a then Offer({ price = a, from = "auction", day = day }) end
    return best
end
-- A source in words: "vendor 5s (Name)", "auction 8s", "make it 6s (Alt)".
function ns.MaterialSourceText(s)
    if type(s) ~= "table" or not Num(s.price) then return ns:Tr("no price seen") end
    if s.from == "vendor" then
        local who = type(s.at) == "table" and Str(s.at.name)
        return who and format(ns:Tr("vendor %s (%s)"), ns:Coins(s.price), who) or format(ns:Tr("vendor %s"), ns:Coins(s.price))
    elseif s.from == "craft" then
        local who = Str(s.who) and (s.who:match("^(.-) %- ") or s.who)
        return who and format(ns:Tr("make it %s (%s)"), ns:Coins(s.price), who) or format(ns:Tr("make it %s"), ns:Coins(s.price))
    end
    return format(ns:Tr("auction %s"), ns:Coins(s.price))
end
-- Take me to a merchant: the gold advisor's Go (the planner's travel, or the steps in a list).
function ns.MerchantGo(at, what)
    if type(at) ~= "table" or not Str(at.name) then return false end
    if not (ns:LoadGold() and ns.GoldGo) then return false end
    local step = { text = format(ns:Tr("Buy %s from %s"), tostring(what or "?"), at.name), map = Num(at.map), x = Num(at.x), y = Num(at.y) }
    return ns.GoldGo({ title = at.name, steps = { step } })
end
-- The shopping list's line under a material still to buy: its cheapest source, and what `n` of them cost.
-- A vendor's line takes you to the merchant.
function ns.ShoppingSourceLine(id, n, today)
    local s = ns.MaterialSource(id, today)
    local line = { left = "    " .. ns:ToneHex("dim") .. ns:Tr("cheapest:") .. " " .. ns.MaterialSourceText(s) .. "|r", right = s and (ns:ToneHex("dim") .. ns:Coins(s.price * (Num(n) or 1)) .. "|r") or nil }
    if s and s.from == "vendor" and type(s.at) == "table" and Num(s.at.map) then
        line.click = function() ns.MerchantGo(s.at, ItemName(id)) end
    end
    return line, s
end

------------------------------------------------------------------------------------------
-- Disenchant or sell? (76) What disenchanting an uncommon, rare or epic weapon or armor is likely to give (the
-- game's usual table, by item level), valued at your prices, beside what selling it brings. Shown only with an
-- enchanter on the account (one of your characters with Enchanting, noted at login), and it is a guess.
------------------------------------------------------------------------------------------
local ENCHANTING = 333
local D = { strange = 10940, soul = 11083, vision = 11137, dream = 11176, illusion = 16204,
    lmagic = 10938, gmagic = 10939, lastral = 10998, gastral = 11082, lmystic = 11134, gmystic = 11135,
    lnether = 11174, gnether = 11175, leternal = 16202, geternal = 16203,
    sglim = 10978, lglim = 11084, sglow = 11138, lglow = 11139, srad = 11177, lrad = 11178, sbril = 14343, lbril = 14344, nexus = 20725 }
-- Uncommon: { up to this item level, dust, how many, lesser/greater essence, how many, shard, skill needed }.
local UNCOMMON = {
    { 15, D.strange, 1.5, D.lmagic, 1.5, nil, 1 }, { 20, D.strange, 2.5, D.gmagic, 1.5, D.sglim, 1 },
    { 25, D.strange, 5, D.lastral, 1.5, D.sglim, 25 }, { 30, D.soul, 1.5, D.gastral, 1.5, D.lglim, 50 },
    { 35, D.soul, 3.5, D.lmystic, 1.5, D.sglow, 75 }, { 40, D.vision, 1.5, D.gmystic, 1.5, D.lglow, 100 },
    { 45, D.vision, 3.5, D.lnether, 1.5, D.srad, 125 }, { 50, D.dream, 1.5, D.gnether, 1.5, D.lrad, 150 },
    { 55, D.dream, 3.5, D.leternal, 1.5, D.sbril, 175 }, { 60, D.illusion, 1.5, D.geternal, 1.5, D.lbril, 200 },
    { 65, D.illusion, 3.5, D.geternal, 2.5, D.lbril, 225 },
}
-- Rare: { up to this item level, shard, skill needed }; epic: { up to, what, how many, skill }.
local RARE = { { 25, D.sglim, 25 }, { 30, D.lglim, 50 }, { 35, D.sglow, 75 }, { 40, D.lglow, 100 }, { 45, D.srad, 125 },
    { 50, D.lrad, 150 }, { 55, D.sbril, 175 }, { 65, D.lbril, 200 } }
local EPIC = { { 45, D.srad, 3, 125 }, { 50, D.lrad, 3, 150 }, { 55, D.sbril, 3, 175 }, { 60, D.nexus, 1, 200 }, { 65, D.nexus, 1.5, 225 } }
-- The likely yield: { { id, n (on average) } }, and the skill it needs; nil when it cannot be disenchanted
-- (quality 2 uncommon, 3 rare, 4 epic; classID 2 weapon, 4 armor).
function ns.DisenchantYield(quality, ilvl, classID)
    quality, ilvl, classID = Num(quality), Num(ilvl), Num(classID)
    if not (quality and ilvl and classID) or (classID ~= 2 and classID ~= 4) or ilvl < 5 then return nil end
    if quality == 2 then
        for _, row in ipairs(UNCOMMON) do
            if ilvl <= row[1] then
                local dust, ess = 0.75, 0.2                         -- (armor: mostly dust; a weapon: mostly essence)
                if classID == 2 then dust, ess = 0.2, 0.75 end
                local out = { { id = row[2], n = row[3] * dust }, { id = row[4], n = row[5] * ess } }
                if row[6] then out[#out + 1] = { id = row[6], n = 0.05 } end
                return out, row[7]
            end
        end
    elseif quality == 3 then
        for _, row in ipairs(RARE) do
            if ilvl <= row[1] and ilvl >= 11 then return { { id = row[2], n = 1 } }, row[3] end
        end
    elseif quality == 4 then
        for _, row in ipairs(EPIC) do
            if ilvl <= row[1] and ilvl >= 40 then return { { id = row[2], n = row[3] } }, row[4] end
        end
    end
    return nil
end
-- What disenchanting one is worth (worth(id) -> copper for one material), the skill it needs, and the oldest
-- price used; nil when it cannot be disenchanted or a material has no price.
function ns.DisenchantValue(quality, ilvl, classID, worth)
    local yield, skill = ns.DisenchantYield(quality, ilvl, classID)
    if not yield or type(worth) ~= "function" then return nil end
    local sum = 0
    for _, y in ipairs(yield) do
        local each = Num((worth(y.id)))
        if not each or each <= 0 then return nil end
        sum = sum + each * y.n
    end
    return floor(sum + 0.5), skill
end
-- Your characters' professions, noted at login and when they change: ns.root.goldChars[key].profs = { [skillLine] = level }.
local function NoteProfessions()
    local root = Root()
    if not root or type(GetProfessions) ~= "function" or type(GetProfessionInfo) ~= "function" then return end
    local ok, p1, p2 = pcall(GetProfessions)
    if not ok then return end
    local profs = {}
    for _, index in ipairs({ Num(p1) or false, Num(p2) or false }) do
        if index then
            local okI, _, _, level, _, _, _, line = pcall(GetProfessionInfo, index)
            level, line = okI and Num(level), okI and Num(line)
            if level and line then profs[line] = level end
        end
    end
    if type(root.goldChars) ~= "table" then root.goldChars = {} end
    local key = ns:CharKey()
    if type(root.goldChars[key]) ~= "table" then root.goldChars[key] = {} end
    root.goldChars[key].profs = profs
end
ns.NoteProfessions = NoteProfessions
-- The enchanter on the account with the most skill: name (the character's key) and skill; nil with none.
function ns.EnchanterOnAccount(chars)
    chars = chars or (Root() and Root().goldChars)
    local who, best
    for key, c in pairs(type(chars) == "table" and chars or {}) do
        local level = type(c) == "table" and type(c.profs) == "table" and Num(c.profs[ENCHANTING])
        if level and (not best or level > best) then who, best = tostring(key), level end
    end
    return who, best
end
local function Worth(id) return ns.GoldItemValue and (ns.GoldItemValue(id)) or 0 end
-- For one item: { sell = what selling brings (the better of an auction and a vendor), de = what disenchanting
-- is likely to give, skill, better = "disenchant"|"sell" } or nil.
function ns.DisenchantOrSell(id)
    id = Num(id)
    if not id then return nil end
    local ok, _, _, quality, ilvl, _, _, _, _, _, _, _, classID = pcall(ns.GetItemInfo, ns, id)
    if not ok then return nil end
    local de, skill = ns.DisenchantValue(quality, ilvl, classID, Worth)
    if not de then return nil end
    local sell = Num((Worth(id))) or 0
    return { sell = sell, de = de, skill = skill, better = (de > sell) and "disenchant" or "sell" }
end
-- The tooltip line (Prices.lua's item tooltip calls this): only with an enchanter on the account.
function ns.DisenchantTooltip(tooltip, id)
    if type(tooltip) ~= "table" or not (type(ns.db) == "table" and ns.db.auctionMemory) then return 0 end
    local who, level = ns.EnchanterOnAccount()
    if not who then return 0 end
    local r = ns.DisenchantOrSell(id)
    if not r then return 0 end
    local left = ns:AccentHex() .. ns:Tr("Disenchant, about") .. "|r"
    if level < r.skill then left = left .. " " .. ns:ToneHex("dim") .. format(ns:Tr("(needs %d)"), r.skill) .. "|r" end
    local right = ns:Coins(r.de)
    if r.better == "disenchant" then right = ns:SignalHex("good") .. "+|r " .. right end
    tooltip:AddDoubleLine(left, right, 1, 1, 1, 1, 1, 1)
    return 1
end
-- /fgui disenchant: what in your bags is worth more disenchanted than sold, and the other way round.
function ns:ShowDisenchant()
    local who, level = ns.EnchanterOnAccount()
    if not who then
        ns:Print("No enchanter on this account yet: log in to a character with Enchanting once, and it is noted.")
        return nil
    end
    local rows, seen = {}, {}
    for _, bag in ipairs(ns.BagList or { 0, 1, 2, 3, 4 }) do
        local n = Num((Ask(C_Container and C_Container.GetContainerNumSlots, bag))) or 0
        for slot = 1, n do
            local info = Ask(C_Container.GetContainerItemInfo, bag, slot)
            local id = type(info) == "table" and Num(info.itemID)
            if id and not seen[id] then
                seen[id] = true
                local r = ns.DisenchantOrSell(id)
                if r then r.id = id; rows[#rows + 1] = r end
            end
        end
    end
    table.sort(rows, function(a, b)
        local x, y = a.de - a.sell, b.de - b.sell
        if x ~= y then return x > y end
        return a.id < b.id
    end)
    local lines = {}
    for _, r in ipairs(rows) do
        local word = r.better == "disenchant" and (ns:SignalHex("good") .. ns:Tr("Disenchant") .. "|r") or ns:Tr("Sell")
        local need = (level < r.skill) and ("  " .. ns:ToneHex("dim") .. format(ns:Tr("(needs %d)"), r.skill) .. "|r") or ""
        lines[#lines + 1] = { left = ItemName(r.id) .. need, right = format(ns:Tr("%s: disenchant %s, sell %s"), word, ns:Coins(r.de), ns:Coins(r.sell)) }
    end
    local enchanter = who:match("^(.-) %- ") or who
    return ns:ShowList("GoldDisenchant", "Disenchant or sell?", lines,
        format(ns:Tr("Enchanter: %s (%d). What disenchanting gives is a guess from the usual table, at your prices."), enchanter, level), 520, 380, { rawNote = true })
end

------------------------------------------------------------------------------------------
-- Undercut by (72): your own auctions beside the auction house's Auctions tab, each with today's lowest price
-- from your scan or searches, and how far under yours it is. Read only: cancelling and posting again are yours.
------------------------------------------------------------------------------------------
-- owned = { { id, unit (your price for one), qty } }; items = this house's prices. Rows for those with a price
-- today: { id, mine, lowest, by (0 when yours is the lowest), qty }, undercut ones first (the most first);
-- and how many had no price today.
function ns.UndercutRows(owned, items, today)
    local rows, unknown = {}, 0
    for _, o in ipairs(type(owned) == "table" and owned or {}) do
        local id, mine = type(o) == "table" and Num(o.id), type(o) == "table" and Num(o.unit)
        if id and mine and mine > 0 then
            local e = type(items) == "table" and items[id]
            local low = type(e) == "table" and e.day == today and Num(e.price) or nil
            if low and low > 0 then rows[#rows + 1] = { id = id, mine = mine, lowest = low, by = max(0, mine - low), qty = Num(o.qty) or 1 }
            else unknown = unknown + 1 end
        end
    end
    table.sort(rows, function(a, b)
        if a.by ~= b.by then return a.by > b.by end
        return a.id < b.id
    end)
    return rows, unknown
end
local function OwnedAuctions()
    local A = C_AuctionHouse
    local list = type(A) == "table" and Ask(A.GetOwnedAuctions)
    local out = {}
    if type(list) ~= "table" then return out end
    local active = Enum and Enum.AuctionStatus and Enum.AuctionStatus.Active or 0
    local commodity = Enum and Enum.ItemCommodityStatus and Enum.ItemCommodityStatus.Commodity
    for _, a in ipairs(list) do
        if type(a) == "table" and ns.Is(a.status, active) then
            local key = a.itemKey
            local id = type(key) == "table" and Num(key.itemID)
            local buy, qty = Num(a.buyoutAmount), Num(a.quantity) or 1
            if id and buy and buy > 0 then
                local isCommodity = commodity ~= nil and ns.Is((Ask(A.GetItemCommodityStatus, id)), commodity)
                out[#out + 1] = { id = id, unit = isCommodity and buy or floor(buy / max(1, qty)), qty = qty }
            end
        end
    end
    return out
end
ns.GoldOwnedAuctions = OwnedAuctions                                 -- (15.5) for "undercut since your last visit" (GoldRecorders.lua)
-- (15.5, idea 70) Is an undercut auction still worth leaving up? r = a row of UndercutRows, vendor = what a vendor
-- pays for one. Returns "cancel" (cancel it and post again at the lowest less 1c), "vendor" (cancel it and sell it
-- at a vendor: the auction price is no better now), "wait" (too close or too little to lose a deposit over), or nil
-- for one that is still the lowest. A reason in words follows. Cancelling is your own click on the game's button.
ns.CANCEL_PCT, ns.CANCEL_MIN = 0.1, 2000
function ns.AuctionCancelAdvice(r, vendor)
    if type(r) ~= "table" or not Num(r.by) or r.by <= 0 or not Num(r.mine) or not Num(r.lowest) then return nil end
    vendor = Num(vendor) or 0
    local qty = max(1, Num(r.qty) or 1)
    if vendor > 0 and (r.lowest - 1) * 0.95 <= vendor then
        return "vendor", format(ns:Tr("A vendor pays %s each, about what it would bring now: cancel and sell it there."), ns:Coins(vendor))
    end
    local pct, lose = r.by / r.mine, r.by * qty
    if pct >= ns.CANCEL_PCT and lose >= ns.CANCEL_MIN then
        return "cancel", format(ns:Tr("%d%% under yours: cancel it and post again at %s."), floor(pct * 100 + 0.5), ns:Coins(max(1, r.lowest - 1)))
    end
    return "wait", ns:Tr("Close enough: let it run, and post the next one lower.")
end
function ns.UndercutLines(rows, unknown, panel)
    local lines = {}
    for _, r in ipairs(rows) do
        local text
        if r.by > 0 then text = ItemName(r.id) .. ": " .. ns:SignalHex("bad") .. format(ns:Tr("undercut by %s"), ns:Coins(r.by)) .. "|r"
        else text = ItemName(r.id) .. ": " .. ns:SignalHex("good") .. ns:Tr("still the lowest") .. "|r" end
        text = text .. "  " .. ns:ToneHex("dim", panel) .. format(ns:Tr("yours %s, lowest %s"), ns:Coins(r.mine), ns:Coins(r.lowest)) .. "|r"
        local word, why = ns.AuctionCancelAdvice(r, VendorPays(r.id))     -- (15.5, idea 70)
        if word then text = text .. "  " .. (word == "wait" and ns:ToneHex("dim", panel) or ns:AccentHex()) .. why .. "|r" end
        lines[#lines + 1] = text
    end
    if (unknown or 0) > 0 then lines[#lines + 1] = ns:ToneHex("dim", panel) .. format(ns:Tr("%d with no price today: Scan prices first."), unknown) .. "|r" end
    return lines
end
do
    local panel, rows = nil, {}
    local function AuctionsShown()
        local ahf = _G.AuctionHouseFrame
        local af = type(ahf) == "table" and ahf.AuctionsFrame
        if type(af) ~= "table" or type(af.IsVisible) ~= "function" then return false end
        local ok, v = pcall(af.IsVisible, af)
        return ok and ns.Yes(v)
    end
    local function Build()
        if panel then return panel end
        local ahf = _G.AuctionHouseFrame
        if type(ahf) ~= "table" then return nil end
        panel = CreateFrame("Frame", "FantasyGlassUIUndercut", ahf, ns.template)
        if ns.SetLook then ns:SetLook(panel, "settings") end                               -- (14.5 polish: dressed as the gold panel it hangs under)
        panel:SetSize(300, 60)
        panel:SetBackdrop(ns.BACKDROP)
        ns:Paint(panel, "SetBackdropColor", "window", 0.95)
        ns:Paint(panel, "SetBackdropBorderColor", "@rim", 1)
        if ns.ToolWindowDress then ns.ToolWindowDress(panel) end
        if ns.After then ns:After(0, function() if ns.StarcutWindow then pcall(ns.StarcutWindow, panel) end end) end
        panel:EnableMouse(true)
        panel.title = ns:NewText(panel, 13, "LEFT", true)
        panel.title:SetPoint("TOPLEFT", 12, -10)
        panel.title:SetPoint("RIGHT", panel, "RIGHT", -12, 0)        -- (14.5 polish: wraps at larger text, never past the edge)
        panel.title:SetWordWrap(true)
        panel.title:SetText(ns:Tr("Your auctions, today's prices"))
        ns:Paint(panel.title, "SetTextColor", "@accent")
        panel:Hide()
        return panel
    end
    local function Draw()
        if InCombatLockdown() or not AuctionsShown() or not Build() then return nil end
        local found, unknown = ns.UndercutRows(OwnedAuctions(), ns.PriceItems(), ns.Today())
        local texts = ns.UndercutLines(found, unknown, panel)
        if #texts == 0 then texts[1] = ns:ToneHex("dim", panel) .. ns:Tr("No auctions of yours on sale.") .. "|r" end
        local y = -(10 + max(14, Num((Ask(panel.title.GetStringHeight, panel.title))) or 14) + 7)   -- (14.5 polish: under the title at any text size)
        for i, t in ipairs(texts) do
            if i > 14 then break end
            local fs = rows[i]
            if not fs then
                fs = ns:NewText(panel, 11, "LEFT")
                fs:SetWidth(276)
                fs:SetWordWrap(true)
                ns:Paint(fs, "SetTextColor", "text")
                rows[i] = fs
            end
            fs:ClearAllPoints()
            fs:SetPoint("TOPLEFT", 12, y)
            fs:SetText(t)
            fs:Show()
            local h = Num((Ask(fs.GetStringHeight, fs))) or 14
            y = y - max(14, h) - 3
        end
        for i = min(#texts, 14) + 1, #rows do rows[i]:Hide() end
        panel:SetHeight(-y + 8)
        panel:ClearAllPoints()
        local gp = ns.goldPanel
        if type(gp) == "table" and ns.Yes(Ask(gp.IsShown, gp)) then panel:SetPoint("TOPLEFT", gp, "BOTTOMLEFT", 0, -6)
        else panel:SetPoint("TOPLEFT", _G.AuctionHouseFrame, "TOPRIGHT", 6, 0) end
        panel:Show()
        ns.undercutDrawn = texts
        return texts
    end
    ns.UndercutDraw = Draw
    local shown, acc = false, 0
    local driver = CreateFrame("Frame")
    driver:Hide()
    driver:SetScript("OnUpdate", ns:Guard("Undercut", function(_, elapsed)
        if InCombatLockdown() then return end
        acc = acc + (tonumber(elapsed) or 0)
        if acc < 0.5 then return end
        acc = 0
        if not (ns.db and ns.db.auctionHelper) then
            if panel and shown then panel:Hide() end
            shown = false
            return
        end
        local now = AuctionsShown()
        if now and not shown then shown = Draw() ~= nil
        elseif not now then
            if panel and shown then panel:Hide() end
            shown = false
        end
    end))
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "AUCTION_HOUSE_SHOW", "AUCTION_HOUSE_CLOSED", "OWNED_AUCTIONS_UPDATED" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Undercut", function(_, event)
        -- Close always stops the driver, even after the setting was changed.
        if event == "AUCTION_HOUSE_CLOSED" then driver:Hide(); shown = false; if panel then panel:Hide() end; return end
        if event == "AUCTION_HOUSE_SHOW" then shown = false; driver:Show(); return end
        if not (type(ns.db) == "table" and ns.db.auctionHelper) then return end
        if event == "OWNED_AUCTIONS_UPDATED" and shown then
            -- Redraw on the next unlocked polling pass if the event landed during combat.
            if InCombatLockdown() then shown = false else Draw() end
        end
    end))
end

------------------------------------------------------------------------------------------
-- At login and when a profession is learned or dropped: the professions (for Disenchant or sell?), and the
-- tooltip hook the line rides on.
------------------------------------------------------------------------------------------
do
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "PLAYER_ENTERING_WORLD")
    pcall(ev.RegisterEvent, ev, "SKILL_LINES_CHANGED")
    local hooked = false
    ev:SetScript("OnEvent", ns:Guard("Professions noted", function(_, event)
        if event ~= "PLAYER_ENTERING_WORLD" and event ~= "SKILL_LINES_CHANGED" then return end
        ns:After(2, function() pcall(NoteProfessions) end)
        if not hooked and type(ns.db) == "table" and ns.db.auctionMemory and ns.PriceTooltipHook then
            hooked = true
            pcall(ns.PriceTooltipHook)
        end
    end))
end
