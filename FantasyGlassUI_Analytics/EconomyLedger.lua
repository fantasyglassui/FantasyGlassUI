local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (14.5) Where your gold went: a ledger kept by day and by kind (repairs, training, auction deposits,
-- purchases, sales, mail, flights...), for each character, from every change in your gold and what was
-- open when it happened. Gold history (/fgui gold) keeps the day's end; this keeps where it came and went.
-- /fgui ledger shows it. It only watches: it never takes, buys or sells anything.
------------------------------------------------------------------------------------------
local floor = math.floor
ns.LEDGER_DAYS = 60                          -- (days kept per character; the oldest go first)

-- The kinds, in the order the ledger lists them when they are equal.
ns.LEDGER_KINDS = { "Repairs", "Vendor purchases", "Vendor sales", "Training", "Auction deposits", "Auction purchases",
    "Auction sales", "Auction house", "Mail", "Flights", "Quests", "Loot", "Trade", "Bank", "Barber and looks", "Other" }

-- What kind a change in gold was, by what was open (ctx) and whether it was gained. ctx: merchant, repairAt,
-- auction, postAt, mail, trainer, taxi, trade, bank, barber, quest, loot (true when open or just seen).
function ns.LedgerKind(ctx, gained)
    ctx = type(ctx) == "table" and ctx or {}
    if ctx.merchant then
        if gained then return "Vendor sales" end
        return ctx.repair and "Repairs" or "Vendor purchases"
    end
    if ctx.auction then
        if gained then return "Auction house" end
        return ctx.post and "Auction deposits" or "Auction purchases"
    end
    if ctx.mail then return "Mail" end
    if ctx.trainer then return gained and "Other" or "Training" end
    if ctx.trade then return "Trade" end
    if ctx.taxi then return "Flights" end
    if ctx.bank then return "Bank" end
    if ctx.barber then return "Barber and looks" end
    if ctx.quest then return "Quests" end
    if ctx.loot then return "Loot" end
    return "Other"
end

-- Add one change to a character's days: days[day][kind] = { e = earned, s = spent }. Keeps ns.LEDGER_DAYS days.
function ns.LedgerAdd(days, day, kind, delta)
    if type(days) ~= "table" or Secret(day) or type(day) ~= "number" or day ~= day or day < 1 or day >= math.huge or day ~= floor(day) or type(kind) ~= "string" then return false end
    if Secret(delta) or type(delta) ~= "number" or delta ~= delta or delta == 0 or delta == math.huge or delta == -math.huge then return false end
    local d = days[day]
    if d ~= nil and type(d) ~= "table" then return false end
    if not d then
        d = {}
        days[day] = d
        local keys = {}
        for k in pairs(days) do if type(k) == "number" then keys[#keys + 1] = k end end
        if #keys > ns.LEDGER_DAYS then
            table.sort(keys)
            for i = 1, #keys - ns.LEDGER_DAYS do days[keys[i]] = nil end
        end
    end
    -- An out-of-order observation can be older than the retention window.
    if days[day] ~= d then return false end
    local c = d[kind]
    if c ~= nil and type(c) ~= "table" then return false end
    if not c then c = { e = 0, s = 0 }; d[kind] = c end
    if delta > 0 then c.e = (tonumber(c.e) or 0) + delta else c.s = (tonumber(c.s) or 0) - delta end
    return true
end

-- Of gold gained at the mailbox, how much was auction sales: the drop in the sales money still waiting in the
-- inbox (soldBefore -> soldAfter), at most the gain. Returns sales, the rest.
function ns.LedgerSaleSplit(gain, soldBefore, soldAfter)
    gain = tonumber(gain) or 0
    if gain <= 0 then return 0, 0 end
    local drop = (tonumber(soldBefore) or 0) - (tonumber(soldAfter) or 0)
    local sale = math.max(0, math.min(gain, drop))
    return sale, gain - sale
end

-- The totals over the last `n` days up to `today` (yyyymmdd): { { kind, e, s } } biggest first, and the sums.
function ns.LedgerTotals(days, today, n)
    local by, earned, spent = {}, 0, 0
    for day, d in pairs(type(days) == "table" and days or {}) do
        if type(day) == "number" and type(d) == "table" and ns.DaysBetween(day, today) < (n or 7) and ns.DaysBetween(day, today) >= 0 then
            for kind, c in pairs(d) do
                if type(c) == "table" then
                    local t = by[kind] or { kind = kind, e = 0, s = 0 }
                    by[kind] = t
                    t.e, t.s = t.e + (tonumber(c.e) or 0), t.s + (tonumber(c.s) or 0)
                end
            end
        end
    end
    local order = {}
    for i, k in ipairs(ns.LEDGER_KINDS) do order[k] = i end
    local list = {}
    for _, t in pairs(by) do list[#list + 1] = t; earned, spent = earned + t.e, spent + t.s end
    table.sort(list, function(a, b)
        local x, y = a.e + a.s, b.e + b.s
        if x ~= y then return x > y end
        return (order[a.kind] or 99) < (order[b.kind] or 99)
    end)
    return list, earned, spent
end

-- This character's days (created when asked to).
function ns.LedgerDays(create, key)
    local root = ns.root
    if type(root) ~= "table" then return nil end
    if type(root.goldLedger) ~= "table" then
        if not create then return nil end
        root.goldLedger = {}
    end
    key = key or ns:CharKey()
    local days = root.goldLedger[key]
    if type(days) ~= "table" then
        if not create then return nil end
        days = {}
        root.goldLedger[key] = days
    end
    return days
end

local function DayText(day)
    local s = tostring(day)
    return s:sub(1, 4) .. "-" .. s:sub(5, 6) .. "-" .. s:sub(7, 8)
end
local function Plus(c) return ns:SignalHex("good") .. "+" .. ns:Coins(c) .. "|r" end
local function Minus(c) return ns:SignalHex("bad") .. "-" .. ns:Coins(c) .. "|r" end
local function Both(e, s)
    local parts = {}
    if e > 0 then parts[#parts + 1] = Plus(e) end
    if s > 0 then parts[#parts + 1] = Minus(s) end
    return table.concat(parts, "  ")
end

-- The ledger's lines for the list window: the last 7 days by kind, the last 30 in one line, then each day.
function ns.LedgerLines(days, today, dayCount)
    local lines = {}
    local week, e7, s7 = ns.LedgerTotals(days, today, 7)
    if #week == 0 then
        lines[1] = { left = ns:Tr("Nothing noted yet: each change in your gold is noted with what was open when it happened."), tone = "dim", wrap = true }   -- (14.5 polish: two lines at Larger text)
        return lines
    end
    lines[#lines + 1] = { left = ns:Tr("The last 7 days"), tone = "@accent", right = Both(e7, s7) }
    local most = 1
    for _, t in ipairs(week) do most = math.max(most, t.e, t.s) end
    for _, t in ipairs(week) do
        lines[#lines + 1] = { left = "    " .. (ns.GoldCategoryName and ns.GoldCategoryName(t.kind) or ns:Tr(t.kind)), right = Both(t.e, t.s), bar = math.max(t.e, t.s) / most }
    end
    local _, e30, s30 = ns.LedgerTotals(days, today, 30)
    local net = e30 - s30
    lines[#lines + 1] = { left = ns:Tr("The last 30 days"), right = Both(e30, s30) .. "   " .. ns:Tr("net") .. " " .. (net >= 0 and Plus(net) or Minus(-net)) }
    local keys = {}
    for day in pairs(days) do if type(day) == "number" then keys[#keys + 1] = day end end
    table.sort(keys, function(a, b) return a > b end)
    for i = 1, math.min(#keys, dayCount or 14) do
        local list, e, s = ns.LedgerTotals({ [keys[i]] = days[keys[i]] }, keys[i], 1)
        if #list > 0 then
            lines[#lines + 1] = { left = "" }
            lines[#lines + 1] = { left = DayText(keys[i]), tone = "@accent", right = Both(e, s) }
            for _, t in ipairs(list) do lines[#lines + 1] = { left = "    " .. (ns.GoldCategoryName and ns.GoldCategoryName(t.kind) or ns:Tr(t.kind)), right = Both(t.e, t.s) } end
        end
    end
    return lines
end

function ns:ShowLedger()
    local days = ns.LedgerDays(false) or {}
    local lines = ns.LedgerLines(days, ns.Today(), 14)
    if not (type(ns.db) == "table" and ns.db.goldLedger) then
        table.insert(lines, 1, { left = ns:Tr("The ledger is switched off: see \"Gold: where it went\" in Bags and items › Gold and farming."), tone = "dim", wrap = true })
    end
    return ns:ShowList("GoldLedger", "Where your gold went", lines,
        "Each change in your gold, by what was open when it happened. Kept for 60 days.", 460, 460)
end

------------------------------------------------------------------------------------------
-- The recorder: which windows are open (from the game's own open and close events, so a bag or bank add-on's
-- own windows count too), and each PLAYER_MONEY's change put under its kind.
------------------------------------------------------------------------------------------
-- Sales money still waiting in the inbox: the money of letters whose subject is "Auction successful: ...".
function ns.LedgerInboxSold()
    if type(GetInboxNumItems) ~= "function" or type(GetInboxHeaderInfo) ~= "function" then return 0 end
    local pattern = ns.GamePattern(_G.AUCTION_SOLD_MAIL_SUBJECT)
    local ok, n = pcall(GetInboxNumItems)
    if not ok or Secret(n) or type(n) ~= "number" then return 0 end
    local sum = 0
    for i = 1, math.min(n, 100) do
        local okH, _, _, _, subject, money = pcall(GetInboxHeaderInfo, i)
        if okH and not Secret(subject) and not Secret(money) and type(money) == "number" and money > 0
            and type(subject) == "string" and pattern and subject:match(pattern) then
            sum = sum + money
        end
    end
    return sum
end

ns:NewModule("goldLedger", function()
    local open = {}                               -- [what] = true while its window is open
    local seen = { quest = 0, loot = 0, repair = 0, post = 0 }
    local OPEN = { MERCHANT_SHOW = "merchant", AUCTION_HOUSE_SHOW = "auction", MAIL_SHOW = "mail", TRAINER_SHOW = "trainer",
        TAXIMAP_OPENED = "taxi", TRADE_SHOW = "trade", BANKFRAME_OPENED = "bank", GUILDBANKFRAME_OPENED = "bank", BARBER_SHOP_OPEN = "barber",
        TRANSMOGRIFY_OPEN = "barber" }
    local CLOSE = { MERCHANT_CLOSED = "merchant", AUCTION_HOUSE_CLOSED = "auction", MAIL_CLOSED = "mail", TRAINER_CLOSED = "trainer",
        TAXIMAP_CLOSED = "taxi", TRADE_CLOSED = "trade", BANKFRAME_CLOSED = "bank", GUILDBANKFRAME_CLOSED = "bank", BARBER_SHOP_CLOSE = "barber",
        TRANSMOGRIFY_CLOSE = "barber" }
    local last                                    -- (gold at the last look)
    local sold, pendingMail = 0, 0                -- (sales money waiting in the inbox; mail gains not yet split)
    local pendingAH = 0                           -- (spent at the auction house: a deposit or a purchase, told a moment later)
    local function Now() local ok, t = pcall(GetTime); return (ok and type(t) == "number" and not Secret(t)) and t or 0 end
    local function Money()
        local ok, m = pcall(GetMoney)
        if not ok or Secret(m) or type(m) ~= "number" then return nil end
        return m
    end
    local function Add(kind, delta)
        if kind == "Repairs" and delta < 0 and ns.RunRepairNote155 then pcall(ns.RunRepairNote155, -delta) end     -- (15.5) a run's repairs
        if not ns.db.goldLedger then return end
        ns.LedgerAdd(ns.LedgerDays(true), ns.Today(), kind, delta)
    end
    local function SplitMail()
        local gain = pendingMail
        pendingMail = 0
        local after = ns.LedgerInboxSold()
        local sale, rest = ns.LedgerSaleSplit(gain, sold, after)
        sold = after
        if sale > 0 then Add("Auction sales", sale) end
        if rest > 0 then Add("Mail", rest) end
    end
    local function SortAH()                       -- (the game says a listing was made just after the deposit is paid)
        local spent = pendingAH
        pendingAH = 0
        if spent ~= 0 then Add((Now() - seen.post < 3) and "Auction deposits" or "Auction purchases", spent) end
    end
    local function Changed()
        local m = Money()
        if not m then return end
        if last and m ~= last then
            local now, delta = Now(), m - last
            local ctx = { merchant = open.merchant, auction = open.auction, mail = open.mail, trainer = open.trainer, taxi = open.taxi,
                trade = open.trade, bank = open.bank, barber = open.barber, quest = now - seen.quest < 2, loot = now - seen.loot < 2,
                repair = now - seen.repair < 2, post = now - seen.post < 3 }
            local kind = ns.LedgerKind(ctx, delta > 0)
            if kind == "Mail" and delta > 0 then
                pendingMail = pendingMail + delta                    -- (split once the inbox has caught up)
                ns:After(0.8, SplitMail)
            elseif ctx.auction and delta < 0 and not ctx.post then
                pendingAH = pendingAH + delta
                ns:After(1, SortAH)
            else
                Add(kind, delta)
            end
        end
        last = m
    end
    ns.ledgerTest = { Changed = Changed, open = open, seen = seen, SplitMail = SplitMail, SortAH = SortAH,
        Reset = function(m) last, sold, pendingMail, pendingAH = m, 0, 0, 0 end }
    if type(RepairAllItems) == "function" then                       -- (the money goes after the call: the change follows it)
        pcall(hooksecurefunc, "RepairAllItems", function() seen.repair = Now() end)
    end
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_MONEY", "QUEST_TURNED_IN", "LOOT_OPENED", "CHAT_MSG_MONEY",
        "UPDATE_INVENTORY_DURABILITY", "AUCTION_HOUSE_AUCTION_CREATED", "MAIL_INBOX_UPDATE" }) do pcall(ev.RegisterEvent, ev, e) end
    for e in pairs(OPEN) do pcall(ev.RegisterEvent, ev, e) end
    for e in pairs(CLOSE) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Gold ledger", function(_, event)
        if OPEN[event] then
            open[OPEN[event]] = true
            if event == "MAIL_SHOW" then sold = ns.LedgerInboxSold() end
        elseif CLOSE[event] then
            if event == "MAIL_CLOSED" and pendingMail > 0 then SplitMail() end
            if event == "AUCTION_HOUSE_CLOSED" and pendingAH ~= 0 then SortAH() end
            open[CLOSE[event]] = nil
        elseif event == "QUEST_TURNED_IN" then seen.quest = Now()
        elseif event == "LOOT_OPENED" or event == "CHAT_MSG_MONEY" then seen.loot = Now()
        elseif event == "UPDATE_INVENTORY_DURABILITY" then if open.merchant then seen.repair = Now() end
        elseif event == "AUCTION_HOUSE_AUCTION_CREATED" then seen.post = Now()
        elseif event == "MAIL_INBOX_UPDATE" then
            if pendingMail == 0 then sold = ns.LedgerInboxSold() end
        elseif event == "PLAYER_MONEY" then Changed()
        else last = Money() end                                       -- (login: where the count starts)
    end))
end)
