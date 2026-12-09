local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (15.0) Professions, gold and the auction house (ideas 42-60): the parts that must work while the gold folder
-- is not loaded. The lists that read them are in FantasyGlassUI_Gold/GoldTrade15.lua.
--   Profession trainers you visit, what each teaches and for what skill: "learn now, and where" (42)
--   The enchants you know, with their materials, for the enchant price list (56)
--   The herb and ore nodes you tap, and how long one at the same spot took to be back (44)
--   Your auction sales and purchases, from the auction house's letters (49, 60)
--   What fishing catches where, at your skill (57)
--   A warning when something worth more is in a merchant's buyback (50)
--   One line as you log out: today's gold earned and spent (51)
--   Saving towards an item as a goal (55), and the guide's quest items you can buy, as a shopping list (52)
-- Nothing here buys, sells, posts or crafts: those stay your own clicks.
------------------------------------------------------------------------------------------
local floor, max, min, abs = math.floor, math.max, math.min, math.abs
local format = string.format

local function Num(v)
    if Secret(v) or type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return nil end
    return v
end
local function Str(v)
    if Secret(v) or type(v) ~= "string" or v == "" then return nil end
    return v
end
-- The first answers of a game call, through pcall; nil when it fails or the first is hidden.
local function Ask(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d, e = pcall(fn, ...)
    if not ok or Secret(a) then return nil end
    return a, b, c, d, e
end
local function Root() return type(ns.root) == "table" and ns.root or nil end
local function Now() return Num((Ask(time))) or 0 end
local function InFight() return ns.Yes((Ask(InCombatLockdown))) end
local function Count(t) local n = 0; for _ in pairs(t) do n = n + 1 end; return n end
-- A table under ns.root, made only when `create` is set.
local function Store(key, create)
    local root = Root()
    if not root then return nil end
    if type(root[key]) ~= "table" then
        if not create then return nil end
        root[key] = {}
    end
    return root[key]
end
ns.ProfTradeStore = Store

------------------------------------------------------------------------------------------
-- Profession trainers (42): ns.root.profTrainers = { [name@map] = { name, map, x, y, prof, day, services = { { n, r
-- (skill needed), l (level needed), c (cost) } }, seen = { [charKey] = { [service] = "a"|"u"|"n" } } } }. A visit
-- replaces the trainer's list; at most TRAINER_CAP trainers (the longest unvisited go first).
------------------------------------------------------------------------------------------
local TRAINER_CAP, SERVICE_CAP = 60, 200
local STATE = { available = "a", used = "u", unavailable = "n" }
-- Note a visit. at = { name, map, x, y }; services = { { n, r, l, c, state } }; prof = the skill they teach.
function ns.ProfTrainerNote(store, at, prof, services, char, today)
    if type(store) ~= "table" or type(at) ~= "table" or not Str(at.name) or not Str(prof) or type(services) ~= "table" then return false end
    local key = at.name .. "@" .. tostring(Num(at.map) or 0)
    local t = store[key]
    if type(t) ~= "table" then
        local keys = {}
        for k in pairs(store) do keys[#keys + 1] = k end
        if #keys >= TRAINER_CAP then
            table.sort(keys, function(a, b)
                local x, y = type(store[a]) == "table" and Num(store[a].day) or 0, type(store[b]) == "table" and Num(store[b].day) or 0
                if x ~= y then return x < y end
                return a < b
            end)
            store[keys[1]] = nil
        end
        t = { seen = {} }
        store[key] = t
    end
    t.name, t.map, t.x, t.y, t.prof, t.day = at.name, Num(at.map), Num(at.x), Num(at.y), prof, Num(today) or ns.Today()
    local list, states = {}, {}
    for _, s in ipairs(services) do
        if #list >= SERVICE_CAP then break end
        if type(s) == "table" and Str(s.n) then
            list[#list + 1] = { n = s.n, r = Num(s.r), l = Num(s.l), c = Num(s.c) }
            if STATE[s.state] then states[s.n] = STATE[s.state] end
        end
    end
    t.services = list
    if type(t.seen) ~= "table" then t.seen = {} end
    if Str(char) then t.seen[char] = states end
    return true
end
-- What a trainer's window lists now: prof, { { n, r, l, c, state } }.
local function ReadTrainer()
    local n = Num((Ask(GetNumTrainerServices))) or 0
    local out, prof, votes = {}, nil, {}
    for i = 1, min(n, SERVICE_CAP) do
        local name, a, b = Ask(GetTrainerServiceInfo, i)              -- (older clients: name, rank, state; newer: name, state)
        local state = (STATE[a] and a) or (STATE[b] and b) or nil
        name = Str(name)
        if name and state then
            local skill, rank = Ask(GetTrainerServiceSkillReq, i)
            skill, rank = Str(skill), Num(rank)
            if skill then votes[skill] = (votes[skill] or 0) + 1 end
            out[#out + 1] = { n = name, r = rank, l = Num((Ask(GetTrainerServiceLevelReq, i))), c = Num((Ask(GetTrainerServiceCost, i))), state = state }
        end
    end
    local most = 0
    for skill, v in pairs(votes) do if v > most or (v == most and prof and skill < prof) then prof, most = skill, v end end
    return prof, out
end

------------------------------------------------------------------------------------------
-- Enchants you know (56): an enchant makes no item, so the advisor's recipe record leaves it out. Read when the
-- profession window opens: ns.root.goldChars[charKey].enchants = { [recipeID] = { name, reagents = { { id, need } } } }.
------------------------------------------------------------------------------------------
local ENCHANT_CAP = 300
local function GoldChar(create, key)
    local all = Store("goldChars", create)
    if not all then return nil end
    key = key or ns:CharKey()
    if type(all[key]) ~= "table" then
        if not create then return nil end
        all[key] = {}
    end
    return all[key]
end
local function TradeReady()
    local T = C_TradeSkillUI
    if type(T) ~= "table" or not ns.Yes((Ask(T.IsTradeSkillReady))) then return false end
    for _, f in ipairs({ "IsTradeSkillLinked", "IsTradeSkillGuild", "IsNPCCrafting" }) do
        if ns.Yes((Ask(T[f]))) then return false end
    end
    return true
end
local function ReadEnchants()
    if not TradeReady() then return end
    local T = C_TradeSkillUI
    local base = Ask(T.GetBaseProfessionInfo)
    local profID = type(base) == "table" and Num(base.professionID)
    if profID and profID ~= 333 then return end                    -- (only Enchanting's enchants make no item)
    local ids = Ask(T.GetAllRecipeIDs)
    if type(ids) ~= "table" then return end
    local found, n = {}, 0
    for _, id in ipairs(ids) do
        id = Num(id)
        local info = id and Ask(T.GetRecipeInfo, id)
        if type(info) == "table" and ns.Is(info.learned, true) and n < ENCHANT_CAP then
            local s = Ask(T.GetRecipeSchematic, id, false)
            local out = type(s) == "table" and Num(s.outputItemID)
            if type(s) == "table" and (not out or out <= 0) then
                local reagents = {}
                for _, slot in ipairs(type(s.reagentSlotSchematics) == "table" and s.reagentSlotSchematics or {}) do
                    local first = type(slot) == "table" and type(slot.reagents) == "table" and slot.reagents[1]
                    local item, need = type(first) == "table" and Num(first.itemID), type(slot) == "table" and Num(slot.quantityRequired)
                    if item and need and need > 0 then reagents[#reagents + 1] = { id = item, need = need } end
                end
                if #reagents > 0 then
                    found[id] = { name = Str(info.name) or Str(s.name) or ("#" .. id), reagents = reagents }
                    n = n + 1
                end
            end
        end
        if ns.GoldYield then ns.GoldYield() end
    end
    if n == 0 or not TradeReady() then return end
    local rec = GoldChar(true)
    if rec then rec.enchants, rec.enchantsDay = found, ns.Today() end
end

------------------------------------------------------------------------------------------
-- Node timers (44): the herb and ore nodes you tap, and for each kind of node on a map, how long one at the same
-- spot took to be back (you tapped it again: it was back by then, so this is "back within").
--   ns.root.nodeTaps = { [map] = { { x, y, n (node name), s (skill), at (time()) } } }   (the newest NODE_TAPS per map)
--   ns.root.nodeBack = { [map] = { [node name] = { seconds, ... } } }                    (the last BACK_KEEP gaps)
------------------------------------------------------------------------------------------
local NODE_TAPS, NODE_MAPS, BACK_KEEP = 40, 20, 12
local SAME_SPOT = 1.0                  -- map percent: the same node
local BACK_MIN, BACK_MAX = 60, 3 * 3600
function ns.NodeTapNote(taps, back, map, x, y, name, skill, at)
    map, x, y, at = Num(map), Num(x), Num(y), Num(at)
    if type(taps) ~= "table" or type(back) ~= "table" or not (map and x and y and at) or not Str(name) then return false end
    local list = taps[map]
    if type(list) ~= "table" then
        if Count(taps) >= NODE_MAPS then                         -- (full: the map tapped longest ago goes)
            local oldest, oldAt
            for m, l in pairs(taps) do
                local last = type(l) == "table" and l[#l] and Num(l[#l].at) or 0
                if not oldAt or last < oldAt then oldest, oldAt = m, last end
            end
            if oldest then taps[oldest] = nil; back[oldest] = nil end
        end
        list = {}
        taps[map] = list
    end
    -- the same node tapped before: how long it took to be back
    for i = #list, 1, -1 do
        local t = list[i]
        if type(t) == "table" and t.n == name and Num(t.x) and Num(t.y) and abs(t.x - x) <= SAME_SPOT and abs(t.y - y) <= SAME_SPOT then
            local gap = at - (Num(t.at) or at)
            if gap >= BACK_MIN and gap <= BACK_MAX then
                back[map] = type(back[map]) == "table" and back[map] or {}
                local g = type(back[map][name]) == "table" and back[map][name] or {}
                back[map][name] = g
                g[#g + 1] = floor(gap)
                while #g > BACK_KEEP do table.remove(g, 1) end
            end
            table.remove(list, i)
            break
        end
    end
    list[#list + 1] = { x = x, y = y, n = name, s = Num(skill), at = floor(at) }
    while #list > NODE_TAPS do table.remove(list, 1) end
    return true
end
-- How long a node is likely to take, from gaps: the middle one, with two or more; nil with fewer.
function ns.NodeBackEstimate(gaps)
    local list = {}
    for _, g in ipairs(type(gaps) == "table" and gaps or {}) do if Num(g) and g > 0 then list[#list + 1] = g end end
    if #list < 2 then return nil, #list end
    table.sort(list)
    local mid = floor((#list + 1) / 2)
    return (#list % 2 == 1) and list[mid] or floor((list[mid] + list[mid + 1]) / 2), #list
end

------------------------------------------------------------------------------------------
-- Auction history (49, 60): your sales and purchases, read from the auction house's letters as the mailbox shows
-- them (each letter once). ns.root.auctionHistory = { [houseKey] = { { k = "s"|"b", item, id, count, money, at,
-- day, char } } }, the newest HISTORY_CAP per house. A sale's money is what the letter brings (after the house's
-- cut); a purchase's is what you paid.
------------------------------------------------------------------------------------------
local HISTORY_CAP = 1000
local LETTER_DAYS = 30                 -- (an auction house letter is kept this long: its age is read from what is left)
function ns.AuctionHistoryNote(list, rec)
    if type(list) ~= "table" or type(rec) ~= "table" or (rec.k ~= "s" and rec.k ~= "b") or not Str(rec.item) or not Num(rec.money) or not Num(rec.at) then return false end
    for i = #list, max(1, #list - 200), -1 do                    -- (the same letter read again: within two hours of when it came)
        local r = list[i]
        if type(r) == "table" and r.k == rec.k and r.item == rec.item and r.money == rec.money and r.char == rec.char
            and abs((Num(r.at) or 0) - rec.at) <= 7200 then return false end
    end
    list[#list + 1] = rec
    table.sort(list, function(a, b) return (Num(a.at) or 0) < (Num(b.at) or 0) end)
    while #list > HISTORY_CAP do table.remove(list, 1) end
    return true
end
function ns.AuctionHistoryList(create, key)
    local all = Store("auctionHistory", create)
    key = key or (ns.PriceHouseKey and ns.PriceHouseKey())
    if not all or type(key) ~= "string" then return nil end
    if type(all[key]) ~= "table" then
        if not create then return nil end
        all[key] = {}
    end
    return all[key]
end
local function ReadLetters()
    if type(GetInboxNumItems) ~= "function" or type(GetInboxHeaderInfo) ~= "function" then return 0 end
    local patterns = ns.MailPatterns and ns.MailPatterns() or {}
    if not (patterns.sold or patterns.won) then return 0 end
    local n = Num((Ask(GetInboxNumItems))) or 0
    local now, me, kept = Now(), ns:CharKey(), 0
    for i = 1, min(n, 100) do
        local okH, _, _, _, subject, money, _, daysLeft = pcall(GetInboxHeaderInfo, i)
        subject, money, daysLeft = okH and Str(subject), okH and Num(money), okH and Num(daysLeft)
        if subject and daysLeft then
            local kind, item
            if patterns.sold then item = subject:match(patterns.sold); if item then kind = "s" end end
            if not kind and patterns.won then item = subject:match(patterns.won); if item then kind = "b" end end
            if kind then
                local okI, kindI, invItem, _, bid, _, _, _, _, _, _, count = pcall(GetInboxInvoiceInfo, i)
                if not okI or Secret(kindI) then invItem, bid, count = nil, nil, nil end
                invItem, bid, count = not Secret(invItem) and invItem or nil, not Secret(bid) and bid or nil, not Secret(count) and count or nil
                local paid = (kind == "b") and Num(bid) or money
                local at = floor(now - max(0, LETTER_DAYS - daysLeft) * 86400)
                local rec = { k = kind, item = Str(invItem) or item, count = Num(count) or 1, money = paid, at = at, char = me }
                if kind == "b" then
                    local link = Str((Ask(GetInboxItemLink, i, 1)))
                    rec.id = link and tonumber(link:match("item:(%d+)")) or nil
                end
                rec.day = tonumber(date("%Y%m%d", at))
                if rec.money and rec.money > 0 and ns.AuctionHistoryNote(ns.AuctionHistoryList(true) or {}, rec) then kept = kept + 1 end
            end
        end
    end
    return kept
end

------------------------------------------------------------------------------------------
-- Fishing (57): what you catch where, and the skill you had: ns.root.fishBook = { [map] = { n (catches), lo, hi
-- (your skill then), items = { [id] = count } } }, at most FISH_MAPS maps and FISH_ITEMS kinds of catch each.
------------------------------------------------------------------------------------------
local FISH_MAPS, FISH_ITEMS = 60, 40
function ns.FishBookNote(book, map, skill, items)
    map, skill = Num(map), Num(skill)
    if type(book) ~= "table" or not map or type(items) ~= "table" then return false end
    local m = book[map]
    if type(m) ~= "table" then
        if Count(book) >= FISH_MAPS then return false end
        m = { n = 0, items = {} }
        book[map] = m
    end
    if type(m.items) ~= "table" then m.items = {} end
    m.n = (Num(m.n) or 0) + 1
    if skill then
        m.lo = Num(m.lo) and min(m.lo, skill) or skill
        m.hi = Num(m.hi) and max(m.hi, skill) or skill
    end
    for id, q in pairs(items) do
        if Num(id) and Num(q) and q > 0 and (m.items[id] or Count(m.items) < FISH_ITEMS) then m.items[id] = (Num(m.items[id]) or 0) + q end
    end
    return true
end
-- Your fishing skill now, or nil.
function ns.FishingSkill()
    if type(GetProfessions) ~= "function" or type(GetProfessionInfo) ~= "function" then return nil end
    local list = { pcall(GetProfessions) }
    if not list[1] then return nil end
    local index = list[5]                                          -- (archaeology, then fishing: the fourth answer)
    if not Num(index) then return nil end
    local _, _, rank = Ask(GetProfessionInfo, index)
    return Num(rank)
end

------------------------------------------------------------------------------------------
-- Buyback (50): selling something worth more than a vendor paid for it puts it in the merchant's buyback, and the
-- game sells it back for what it paid only until you log out. A line says so when it goes there, and again as you
-- close the merchant if it is still there.
------------------------------------------------------------------------------------------
ns.BUYBACK_WORTH = 5000                -- copper over what the vendor paid, at the least
-- Is this buyback slot worth a word? slot = { price (what the vendor paid for the stack), count, worth (one's
-- worth, the better of the auction house and a vendor), quality }. The worth over the price, or nil.
function ns.BuybackWorthMore(slot)
    if type(slot) ~= "table" then return nil end
    local price, count, worth, quality = Num(slot.price) or 0, max(1, Num(slot.count) or 1), Num(slot.worth) or 0, Num(slot.quality) or 1
    if quality < 1 then return nil end                             -- (grey: junk sold on purpose)
    local total = worth * count
    local more = total - price
    if quality >= 4 then return max(more, 0) end                   -- (epic and above: always worth a word)
    if more >= ns.BUYBACK_WORTH and total >= price * 1.5 then return more end
    return nil
end
local function ReadBuyback()
    local out = {}
    local n = Num((Ask(GetNumBuybackItems))) or 0
    for i = 1, min(n, 12) do
        local name, _, price, count = Ask(GetBuybackItemInfo, i)
        local link = Str((Ask(GetBuybackItemLink, i)))
        local id = link and ns:ItemIDOf(link)
        if Str(name) and id then
            local _, _, quality = Ask(ns.GetItemInfo, ns, id)
            local worth = ns.GoldItemValue and Num((ns.GoldItemValue(id))) or 0
            local slot = { link = link, id = id, price = Num(price), count = Num(count), worth = worth, quality = Num(quality) }
            slot.more = ns.BuybackWorthMore(slot)
            if slot.more then out[#out + 1] = slot end
        end
    end
    return out
end

------------------------------------------------------------------------------------------
-- The day's gold as you log out (51): from the ledger (EconomyLedger.lua), one line.
------------------------------------------------------------------------------------------
function ns.LogoutGoldLine(days, today)
    if type(days) ~= "table" or not ns.LedgerTotals then return nil end
    local list, earned, spent = ns.LedgerTotals(days, today, 1)
    if #list == 0 or (earned == 0 and spent == 0) then return nil end
    local net = earned - spent
    local text = format(ns:Tr("Today's gold: earned %s, spent %s, %s %s."), ns:Coins(earned), ns:Coins(spent),
        ns:Tr("net"), (net >= 0 and "+" or "-") .. ns:Coins(abs(net)))
    local top, topE = nil, 0
    for _, t in ipairs(list) do if t.e > topE then top, topE = t.kind, t.e end end
    if top then text = text .. " " .. format(ns:Tr("Most from %s."), ns.GoldCategoryName and ns.GoldCategoryName(top) or ns:Tr(top)) end
    return text
end

------------------------------------------------------------------------------------------
-- The recorders
------------------------------------------------------------------------------------------
ns:NewModule("profTrade15", function()
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "TRAINER_SHOW", "TRADE_SKILL_SHOW", "TRADE_SKILL_LIST_UPDATE", "MAIL_SHOW", "MAIL_INBOX_UPDATE", "LOOT_OPENED",
        "MERCHANT_SHOW", "MERCHANT_UPDATE", "MERCHANT_CLOSED", "PLAYER_CAMPING", "PLAYER_QUITING", "LOGOUT_CANCEL" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    do                                                             -- (the player's casts only; the handler checks the unit too)
        local ok = type(ev.RegisterUnitEvent) == "function" and pcall(ev.RegisterUnitEvent, ev, "UNIT_SPELLCAST_SUCCEEDED", "player")
        if not ok then pcall(ev.RegisterEvent, ev, "UNIT_SPELLCAST_SUCCEEDED") end
    end
    -- the node a gathering spell is cast on: the planner's one UNIT_SPELLCAST_SENT recorder hands it on here
    local pendingNode
    local prevSent = ns.GoldGatherSent
    ns.GoldGatherSent = function(name, skill, spellID)
        if prevSent then prevSent(name, skill, spellID) end
        pendingNode = (skill == 182 or skill == 186) and { name = Str(name), skill = skill } or nil
    end
    local tradeGen, mailGen, merchantOpen, warned, toldLogout = 0, 0, false, {}, false
    local function Buyback(closing)
        if not (ns.db and ns.db.goldBuybackWarn) then return end
        local slots = ReadBuyback()
        local still = {}
        for _, s in ipairs(slots) do
            local key = tostring(s.id) .. ":" .. tostring(s.price)
            if closing then
                if warned[key] then still[#still + 1] = s end
            elseif not warned[key] then
                warned[key] = true
                ns:Print("Sold: %s is worth %s more than the vendor paid. Buy it back from the merchant's Buyback tab before you go?", s.link, ns:Coins(s.more))
            end
        end
        if closing and #still > 0 then
            ns:Print("Still in buyback: %s. Any merchant sells it back for what you were paid, until you log out.", still[1].link .. (#still > 1 and format(" (+%d)", #still - 1) or ""))
        end
    end
    ns.profTrade15Test = { Buyback = Buyback, ReadBuyback = ReadBuyback, ReadLetters = ReadLetters, ReadTrainer = ReadTrainer,
        Forget = function() warned, toldLogout = {}, false end }
    ev:SetScript("OnEvent", ns:Guard("Professions and gold", function(_, event, unit, _, spellID)
        if event == "TRAINER_SHOW" then
            ns:After(0.5, function()
                if InFight() or not ns.Yes((Ask(IsTradeskillTrainer))) then return end
                local prof, services = ReadTrainer()
                local at = ns.GoldMerchantHere and ns.GoldMerchantHere()
                if prof and #services > 0 and at then ns.ProfTrainerNote(Store("profTrainers", true), at, prof, services, ns:CharKey(), ns.Today()) end
            end)
        elseif event == "TRADE_SKILL_SHOW" or event == "TRADE_SKILL_LIST_UPDATE" then
            tradeGen = tradeGen + 1
            local mine = tradeGen
            ns:After(1.2, function()
                if mine ~= tradeGen or InFight() or not TradeReady() then return end
                if ns.GoldJob then ns.GoldJob(ReadEnchants, "enchants15") else pcall(ReadEnchants) end
            end)
        elseif event == "MAIL_SHOW" or event == "MAIL_INBOX_UPDATE" then
            mailGen = mailGen + 1
            local mine = mailGen
            ns:After(1, function() if mine == mailGen and not InFight() then pcall(ReadLetters) end end)
        elseif event == "LOOT_OPENED" then
            if not ns.Yes((Ask(IsFishingLoot))) then return end
            local map = Num((Ask(C_Map and C_Map.GetBestMapForUnit, "player")))
            local items = {}
            local n = Num((Ask(GetNumLootItems))) or 0
            for slot = 1, min(n, 20) do
                local link = Str((Ask(GetLootSlotLink, slot)))
                local _, _, qty = Ask(GetLootSlotInfo, slot)
                local id = link and tonumber(link:match("item:(%d+)"))
                if id and Num(qty) and qty > 0 then items[id] = (items[id] or 0) + qty end
            end
            if map and next(items) then ns.FishBookNote(Store("fishBook", true), map, ns.FishingSkill(), items) end
        elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
            if Secret(unit) or unit ~= "player" then return end
            local p = pendingNode
            pendingNode = nil
            if not (p and p.name and ns.PlannerGatherSkill and ns.PlannerGatherSkill(spellID) == p.skill and ns.GuideHere) then return end
            local map, x, y = ns.GuideHere()
            if map and x and y then ns.NodeTapNote(Store("nodeTaps", true), Store("nodeBack", true), map, x, y, p.name, p.skill, Now()) end
        elseif event == "MERCHANT_SHOW" then
            merchantOpen = true
            ns:After(0.5, function() pcall(Buyback, false) end)
        elseif event == "MERCHANT_UPDATE" then
            if merchantOpen then ns:After(0.3, function() if merchantOpen then pcall(Buyback, false) end end) end
        elseif event == "MERCHANT_CLOSED" then
            if merchantOpen then merchantOpen = false; pcall(Buyback, true) end
        elseif event == "LOGOUT_CANCEL" then
            toldLogout = false
        elseif event == "PLAYER_CAMPING" or event == "PLAYER_QUITING" then
            if toldLogout or not (ns.db and ns.db.goldLogoutLine and ns.db.goldLedger) then return end
            toldLogout = true
            local line = ns.LogoutGoldLine(ns.LedgerDays and ns.LedgerDays(false), ns.Today())
            if line then ns:PrintRaw(line) end
        end
    end))
end)

------------------------------------------------------------------------------------------
-- Saving towards an item (55): /fgui goal save <item> [price]. The price is yours, or else what it is listed for
-- at the auction house (today's lowest, or the usual), or what a vendor you have seen asks. Progress is this
-- character's gold against it, kept on the goals panel with the others.
------------------------------------------------------------------------------------------
-- What an item costs to buy: copper and where from ("auction" or "vendor"), or nil.
function ns.GoalItemPrice(id, today)
    if not Num(id) then return nil end
    local e = ns.PriceEntry and ns.PriceEntry(id)
    local p = type(e) == "table" and Num(e.price)
    if p and e.day ~= (today or ns.Today()) then p = Num((ns.AuctionUsual(e))) or p end
    if p and p > 0 then return floor(p), "auction" end
    local buy = ns.GoldVendorBuy and Num((ns.GoldVendorBuy(id)))
    if buy and buy > 0 then return floor(buy), "vendor" end
    return nil
end
do
    local prevProgress = ns.GoalProgress
    ns.GoalProgress = function(goal, read)
        if type(goal) == "table" and goal.kind == "save" then
            read = read or {}
            local have = (read.money or function() return Num((Ask(GetMoney))) or 0 end)()
            local need = max(1, Num(goal.need) or 1)
            local done = max(0, min(1, have / need))
            local label = format("%s / %s", ns:Coins(min(have, need)), ns:Coins(need))
            if goal.by and done < 1 and ns.Goals14DaysText then label = label .. "  (" .. ns.Goals14DaysText(goal.by) .. ")" end
            return done, label
        end
        return prevProgress(goal, read)
    end
    local prevCommand = ns.GoalCommand
    ns.GoalCommand = function(self, text)
        local t = ns.Trim(text or "")
        local first, rest = t:match("^(%S+)%s*(.*)$")
        if not (first and first:lower() == "save") then return prevCommand(self, text) end
        local id = ns:ItemIDOf(rest)
        if not id then ns:Print("Which item? /fgui goal save and shift-click it in (a price after it is yours to set, like 250g)."); return end
        local priceText = rest:match("|h|r%s*(.-)%s*$")
        local need, from = nil, nil
        if Str(priceText) then need, from = ns.CoinsFromText and ns.CoinsFromText(priceText), "yours" end
        if not need then need, from = ns.GoalItemPrice(id) end
        if not need then ns:Print("No price seen for it yet: add one after the item, like /fgui goal save [item] 250g."); return end
        local goals = (type(ns.db) == "table") and ns.db.goals
        if type(goals) ~= "table" then if type(ns.db) ~= "table" then return end; ns.db.goals = {}; goals = ns.db.goals end
        if #goals >= 40 then ns:Print("You have 40 goals: remove one first (/fgui goal remove <number>)."); return end
        local ok, name = pcall(ns.GetItemInfo, ns, id)
        name = (ok and Str(name)) or rest:match("%[(.-)%]") or ("item:" .. id)
        local g = { kind = "save", id = id, need = need, char = ns:CharKey(), name = format(ns:Tr("Save for %s"), name), from = from }
        goals[#goals + 1] = g
        ns:Print("Goal added: %s (%s, %s).", g.name, ns:Coins(need), ns:Tr(from == "yours" and "your price" or from == "vendor" and "a vendor's price" or "the auction house's price"))
        if ns.goalsTest then pcall(ns.goalsTest.Update) end
        return g
    end
end

------------------------------------------------------------------------------------------
-- A shopping list from the guide (52): /fgui shop guide. The quests of the guide you follow, from your step on,
-- that are in your quest log and still ask for items: those a vendor you have seen sells, or the auction house
-- lists, with what is still needed and the cheapest place to get it.
------------------------------------------------------------------------------------------
-- An objective's words "Linen Cloth: 2/10" (or the counts beside it): the item's name, how many, how many in all.
function ns.ObjectiveItem(o)
    if type(o) ~= "table" or o.type ~= "item" or ns.Is(o.finished, true) then return nil end
    local text = Str(o.text)
    if not text then return nil end
    local name, have, need = text:match("^(.-):%s*(%d+)%s*/%s*(%d+)")
    if not name then name, have, need = text:match("^(%d+)%s*/%s*(%d+)%s+(.+)$"); if name then name, have, need = need, name, have end end
    name = Str(name and ns.Trim(name))
    have, need = Num(o.numFulfilled) or tonumber(have), Num(o.numRequired) or tonumber(need)
    if not (name and have and need) or have >= need then return nil end
    return name, need - have
end
-- The guide's quests from step `from` on (at most 400 steps): { questID, ... } in order, each once.
function ns.GuideQuestsAhead(steps, from)
    local out, seen = {}, {}
    if type(steps) ~= "table" then return out end
    for i = max(1, Num(from) or 1), min(#steps, (Num(from) or 1) + 400) do
        local s = steps[i]
        local q = type(s) == "table" and Num(s.quest)
        if q and not seen[q] then seen[q] = true; out[#out + 1] = q end
    end
    return out
end
-- An item's id by its name: the game's cache first, then the items of the merchants you have seen.
local function IdByName(name)
    local ok, _, link = pcall(ns.GetItemInfo, ns, name)
    local id = ok and ns:ItemIDOf(Str(link))
    if id then return id end
    local want = name:lower()
    for _, m in pairs(ns.MerchantStore and ns.MerchantStore(false) or {}) do
        for item in pairs(type(m) == "table" and type(m.items) == "table" and m.items or {}) do
            local okI, n = pcall(ns.GetItemInfo, ns, item)
            if okI and Str(n) and n:lower() == want then return item end
        end
    end
    return nil
end
function ns:ShowGuideShopping()
    local st = ns.GuideState and ns.GuideState()
    local guide = type(st) == "table" and st.name ~= nil and ns:GuideGet(st.name) or nil
    if not (type(guide) == "table" and type(guide.steps) == "table") then
        ns:Print("Follow a guide or a planned route first: its quests' items make the list.")
        return nil
    end
    local QL = C_QuestLog
    local lines, other, n = {}, 0, 0
    for _, q in ipairs(ns.GuideQuestsAhead(guide.steps, st.at)) do
        local on = type(QL) == "table" and ns.Yes((Ask(QL.IsOnQuest, q)))
        local list = on and Ask(QL.GetQuestObjectives, q)
        for _, o in ipairs(type(list) == "table" and list or {}) do
            local name, left = ns.ObjectiveItem(o)
            if name then
                local id = IdByName(name)
                local line, s
                if id and ns.ShoppingSourceLine then line, s = ns.ShoppingSourceLine(id, left) end
                if s and (s.from == "vendor" or s.from == "auction") then
                    local title = Str((Ask(QL.GetTitleForQuestID, q))) or ("#" .. q)
                    lines[#lines + 1] = { left = format("%d × %s", left, name), right = ns:ToneHex("dim") .. title .. "|r" }
                    lines[#lines + 1] = line
                    n = n + 1
                else other = other + 1 end
            end
        end
        if n >= 30 then break end
    end
    if n == 0 then lines[1] = { left = ns:Tr("Nothing to buy: the quests ahead in your log ask for items that drop or that no merchant you have seen sells."), tone = "dim", wrap = true } end
    if other > 0 and n > 0 then lines[#lines + 1] = { left = format(ns:TrN(other, "%d more item drops or is found in the world.", "%d more items drop or are found in the world."), other), tone = "dim" } end
    return ns:ShowList("GuideShopping", "Shopping list for the guide", lines,
        "The quests ahead in your guide that are in your log, and the items they ask for that you can buy.", 460, 340)
end
do
    local prevShop = ns.ShowShopping
    function ns:ShowShopping(text)
        if ns.Trim(text or ""):lower() == "guide" then return ns:ShowGuideShopping() end
        return prevShop(self, text)
    end
end
