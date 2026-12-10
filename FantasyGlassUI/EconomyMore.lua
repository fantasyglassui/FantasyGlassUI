local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (14.5) Gold and the economy, more: the parts that must work while the gold folder is not loaded.
--   Price history in the tooltip on Shift, with patches and holidays marked (ideas 79, 88)
--   A reminder to scan when this auction house's prices are more than a day old (80)
--   Grey items kept from the junk sale: quest items, and greys worth keeping (82, 83)
--   Gold history: categories you can rename, and the whole of it as CSV text (86, 87)
--   Auction favorites with their last prices (90)
--   A sell plan at the vendor, reviewed before anything is sold (92)
--   Which price source counts first, per item type (95)
-- Nothing here posts, buys or bids at the auction house: those stay your own clicks.
------------------------------------------------------------------------------------------
local floor, max, min = math.floor, math.max, math.min

local function Num(v)
    if Secret(v) or type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return nil end
    return v
end
local function Str(v)
    if Secret(v) or type(v) ~= "string" or v == "" then return nil end
    return v
end
-- The first answer of a game call, through pcall; nil when it fails or is hidden.
local function Ask(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, ...)
    if ok and not Secret(v) then return v end
    return nil
end
local function DayLabel(d)
    d = Num(d) or 0
    return format("%02d-%02d", floor(d / 100) % 100, d % 100)
end

------------------------------------------------------------------------------------------
-- Market events (idea 88): ns.root.marketEvents = { [yyyymmdd] = { "p:1.60.1", "h:Winter Veil" } },
-- the last 90 days. A new patch is seen at login (the game's version changed); a holiday is read from
-- the game's calendar once a day. Kept as codes, put in words when shown.
------------------------------------------------------------------------------------------
local EVENT_DAYS, EVENT_CAP = 90, 4
function ns.MarketEventAdd(day, code, root)
    root = root or ns.root
    if type(root) ~= "table" or not Num(day) or not Str(code) then return false end
    local ev = root.marketEvents
    if type(ev) ~= "table" then ev = {}; root.marketEvents = ev end
    local list = ev[day]
    if type(list) ~= "table" then list = {}; ev[day] = list end
    for _, c in ipairs(list) do if c == code then return false end end
    if #list >= EVENT_CAP then return false end
    list[#list + 1] = code
    for d in pairs(ev) do                                         -- (clearing a key while walking is allowed)
        if not Num(d) or ns.DaysBetween(d, day) > EVENT_DAYS then ev[d] = nil end
    end
    return true
end
function ns.MarketEventText(code)
    if not Str(code) then return "" end
    local kind, rest = code:match("^(%a):(.+)$")
    if kind == "p" then return format(ns:Tr("New patch %s"), rest) end
    if kind == "h" then return rest end                           -- (the game's own name of the holiday)
    return code
end
-- The game's version, seen at login: a change is a new patch on that day. True when one was noted.
function ns.MarketNotePatch(version, today, root)
    root = root or ns.root
    if type(root) ~= "table" or not Str(version) then return false end
    local was = root.marketBuild
    root.marketBuild = version
    if type(was) == "string" and was ~= version then return ns.MarketEventAdd(today, "p:" .. version, root) end
    return false
end
-- Today's holidays from the game's calendar (it must have been opened once this session).
function ns.MarketNoteHolidays(today)
    local C, D = C_Calendar, C_DateAndTime
    if type(C) ~= "table" or type(D) ~= "table" then return 0 end
    local now = Ask(D.GetCurrentCalendarTime)
    local day = type(now) == "table" and Num(now.monthDay)
    if not day then return 0 end
    local n, added = Num(Ask(C.GetNumDayEvents, 0, day)) or 0, 0
    for i = 1, min(n, 20) do
        local e = Ask(C.GetDayEvent, 0, day, i)
        if type(e) == "table" and not Secret(e.calendarType) and e.calendarType == "HOLIDAY" then
            local title = Str(e.title)
            if title and ns.MarketEventAdd(today, "h:" .. title) then added = added + 1 end
        end
    end
    return added
end

------------------------------------------------------------------------------------------
-- Price history in the tooltip (idea 79): hold Shift over an item for its lowest price each day
-- (the last 14 days on record, Economy.lua; (15.0) then one low for every 4 days, back to 30 days), as bars in
-- your accent, with the market's events.
------------------------------------------------------------------------------------------
-- The chart's rows, oldest first: { day, price, frac (0-1 of the dearest day), events = { codes } }; a day
-- with an event and no price is a row too (price nil). Nil with fewer than two days of prices.
function ns.PriceChartRows(entry, events)
    if type(entry) ~= "table" or type(entry.hist) ~= "table" then return nil end
    local days, most = {}, 0
    for d, p in pairs(entry.hist) do
        if Num(d) and Num(p) and p > 0 then days[#days + 1] = d; most = max(most, p) end
    end
    local older = {}                                          -- (15.0) the lows from before the two weeks, a span each
    for d, p in pairs(type(entry.old) == "table" and entry.old or {}) do
        if Num(d) and Num(p) and p > 0 and not entry.hist[d] then days[#days + 1] = d; older[d] = p; most = max(most, p) end
    end
    if #days < 2 then return nil end
    table.sort(days)
    local first, last = days[1], days[#days]
    local at = {}
    for _, d in ipairs(days) do at[d] = true end
    events = type(events) == "table" and events or {}
    for d, list in pairs(events) do
        if Num(d) and not at[d] and d >= first and d <= last and type(list) == "table" and #list > 0 then days[#days + 1] = d end
    end
    table.sort(days)
    local rows = {}
    for _, d in ipairs(days) do
        local p = Num(entry.hist[d]) or older[d]
        local ev = events[d]
        rows[#rows + 1] = { day = d, price = p, frac = p and (p / most) or nil, events = (type(ev) == "table" and #ev > 0) and ev or nil,
            old = older[d] ~= nil or nil }
    end
    return rows
end

local BAR_W = 70
local function Bar(frac)
    local a = type(ns.theme) == "table" and type(ns.theme.accent) == "table" and ns.theme.accent or { 1, 0.82, 0.2 }
    local function c(v) return max(0, min(255, floor((tonumber(v) or 1) * 255 + 0.5))) end
    return format("|T%s:8:%d:0:0:8:8:0:8:0:8:%d:%d:%d|t", ns.FLAT, max(2, floor(BAR_W * (frac or 0) + 0.5)), c(a[1]), c(a[2]), c(a[3]))
end
local function ShiftDown()
    local v = Ask(IsShiftKeyDown)
    return v == true
end
-- The chart lines added to an item tooltip; how many (0 when none). `shift` is for the tests.
function ns.PriceChartTooltip(tooltip, id, shift)
    if type(ns.db) ~= "table" or not (ns.db.goldPriceChart and ns.db.auctionMemory) then return 0 end
    if type(tooltip) ~= "table" or not Num(id) then return 0 end
    local rows = ns.PriceChartRows(ns.PriceEntry(id), type(ns.root) == "table" and ns.root.marketEvents or nil)
    if not rows then return 0 end
    if shift == nil then shift = ShiftDown() end
    if not shift then
        tooltip:AddLine(ns:Tr("Shift: its price day by day"), 0.55, 0.6, 0.7)
        return 1
    end
    local n, olds = 0, 0
    for _, r in ipairs(rows) do if r.price then n = n + 1; if r.old then olds = olds + 1 end end end
    tooltip:AddLine(format(ns:TrN(n, "Lowest price each day (%d day)", "Lowest price each day (%d days)"), n), 0.6, 0.8, 1)
    local added = 1
    if olds > 0 then                                          -- (15.0) up to 30 days: the older lows, one for every few days
        tooltip:AddLine(format(ns:Tr("Older than two weeks: the lowest of every %d days"), ns.AUCTION_OLD_STEP or 4), 0.55, 0.6, 0.7)
        added = added + 1
    end
    for _, r in ipairs(rows) do
        if r.price then
            local shade = r.old and 0.6 or 0.8
            tooltip:AddDoubleLine(DayLabel(r.day) .. "  " .. Bar(r.frac), ns:Coins(r.price), shade, shade, shade, shade + 0.2, shade + 0.2, shade + 0.2)
            added = added + 1
        end
        for _, code in ipairs(r.events or {}) do
            tooltip:AddLine("    " .. DayLabel(r.day) .. "  " .. ns.MarketEventText(code), 1, 0.82, 0.3)
            added = added + 1
        end
    end
    return added
end

ns:NewModule("goldPriceChart", function()
    ns.PriceTooltipHook()                                       -- (the lines: ns.PriceTooltip in Prices.lua calls ns.PriceChartTooltip)
    -- Shift pressed or let go over an item: the tooltip is read again, so the chart comes and goes
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "MODIFIER_STATE_CHANGED")
    pcall(ev.RegisterEvent, ev, "CALENDAR_UPDATE_EVENT_LIST")
    local calendarAsked = false
    ev:SetScript("OnEvent", ns:Guard("Price history", function(_, event, key)
        if event == "CALENDAR_UPDATE_EVENT_LIST" then
            if calendarAsked then calendarAsked = false; ns.MarketNoteHolidays(ns.Today()) end
            return
        end
        if Secret(key) or type(key) ~= "string" or not key:find("SHIFT", 1, true) then return end
        local tip = GameTooltip
        if type(tip) ~= "table" or not ns.Yes(Ask(tip.IsShown, tip)) or type(tip.RefreshData) ~= "function" then return end
        local ok, _, link = pcall(tip.GetItem, tip)
        if ok and not Secret(link) and type(link) == "string" then pcall(tip.RefreshData, tip) end
    end))
    -- once a session, a little after login: the game's version, and today's holidays from its calendar
    ns:After(20, function()
        if InCombatLockdown() then return end
        local version = Ask(GetBuildInfo)
        ns.MarketNotePatch(version, ns.Today())
        if type(C_Calendar) == "table" and type(C_Calendar.OpenCalendar) == "function" then
            calendarAsked = true
            pcall(C_Calendar.OpenCalendar)
        end
    end)
end)

------------------------------------------------------------------------------------------
-- Scan reminder (idea 80): opening the auction house with prices here more than a day old (or none)
-- says so in one line, once a session for each auction house.
------------------------------------------------------------------------------------------
function ns.PriceScanStale(house, now)
    local at = type(house) == "table" and Num(house.scanAt)
    if not at then return true end
    now = Num(now) or time()
    return now - at > 86400
end
local reminded = {}
function ns.PriceScanRemind(now)
    if type(ns.db) ~= "table" or not (ns.db.goldScanRemind and ns.db.auctionScan) then return false end
    local key = ns.PriceHouseKey()
    if not key or reminded[key] then return false end
    local house = ns.PriceHouse()
    now = Num(now) or time()
    if not ns.PriceScanStale(house, now) then return false end
    reminded[key] = true
    ns:Print("%s: Scan prices, beside the auction house, brings your prices up to date.", ns.PriceFreshText(house, now))
    return true
end
ns:NewModule("goldScanRemind", function()
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "AUCTION_HOUSE_SHOW")
    ev:SetScript("OnEvent", ns:Guard("Scan reminder", function() ns:After(1, function() ns.PriceScanRemind() end) end))
    ns.scanRemindTest = { Forget = function() reminded = {} end }
end)

------------------------------------------------------------------------------------------
-- Greys kept from the junk sale (ideas 82, 83). Selling junk sells every grey item; with this on, a grey
-- one is kept when an open quest still asks for it, when it fetches at least three times what a vendor
-- pays at the auction house (and a gold more), or when a vendor sells it for four times what it pays
-- (you would lose buying it back). The keep and sell lists still win: an item on the sell list goes.
------------------------------------------------------------------------------------------
-- The lower-case texts of the item objectives your open quests still ask for; read again after the
-- quest log changes.
local questTexts
function ns.QuestItemTexts()
    if questTexts then return questTexts end
    local out, Q = {}, C_QuestLog
    if type(Q) == "table" then
        local n = Num(Ask(Q.GetNumQuestLogEntries)) or 0
        for i = 1, min(n, 100) do
            local info = Ask(Q.GetInfo, i)
            local qid = type(info) == "table" and not Secret(info.isHeader) and info.isHeader ~= true and Num(info.questID)
            if qid then
                local objs = Ask(Q.GetQuestObjectives, qid)
                for _, o in ipairs(type(objs) == "table" and objs or {}) do
                    if type(o) == "table" and not Secret(o.type) and o.type == "item" and not Secret(o.finished) and o.finished ~= true then
                        local text = Str(o.text)
                        if text then out[#out + 1] = text:lower() end
                    end
                end
            end
        end
    end
    questTexts = out
    return out
end
do
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "QUEST_LOG_UPDATE")
    ev:SetScript("OnEvent", function() questTexts = nil end)            -- (plain and cheap: read again when next asked)
end

-- Why a grey item is kept: "quest", "auction", "bought" or nil. Pure: `texts` from ns.QuestItemTexts, `usual`
-- its auction price (nil: none), `buy` what a vendor asks for one (nil: none seen).
function ns.SellProtectWhy(name, vendor, texts, usual, buy)
    vendor = Num(vendor) or 0
    name = Str(name)
    if name then
        local low = name:lower()
        for _, t in ipairs(type(texts) == "table" and texts or {}) do
            if type(t) == "string" and t:find(low, 1, true) then return "quest" end
        end
    end
    usual = Num(usual)
    if usual and vendor >= 0 then
        local net = floor(usual * 0.95)
        if net >= 3 * vendor and net - vendor >= 10000 then return "auction" end
    end
    buy = Num(buy)
    if buy and vendor > 0 and buy >= 4 * vendor then return "bought" end
    return nil
end
ns.SELL_PROTECT_WORDS = { quest = "an open quest asks for it", auction = "worth far more at the auction house", bought = "a vendor sells it for much more" }
-- The same for an item in your bags (link or id), from the game, the quest log and the price stores.
function ns.SellProtectFor(link)
    local id = ns:ItemIDOf(link)
    if not id then return nil end
    local ok, name, _, _, _, _, _, _, _, _, _, vendor = pcall(ns.GetItemInfo, ns, id)
    if not ok then return nil end
    local usual
    local e = ns.PriceEntry and ns.PriceEntry(id)
    if e and ns.DaysBetween(e.day, ns.Today()) <= 14 then usual = ns.AuctionUsual(e) or Num(e.price) end
    local buy = ns.GoldVendorBuy and ns.GoldVendorBuy(id) or nil
    return ns.SellProtectWhy(name, vendor, ns.QuestItemTexts(), usual, Num(buy))
end

------------------------------------------------------------------------------------------
-- The sell plan (idea 92): everything in your bags a vendor would take that you seem not to need, in a
-- list to look over first. Ticked: the greys and your sell list. Unticked: what a vendor pays about as
-- much for (Vendor it), to tick yourself. Kept, with why. A click ticks or unticks; the last line sells
-- the ticked ones (two clicks), with the vendor open. Only what is still in the same slot is sold.
------------------------------------------------------------------------------------------
-- Sort items into the plan. Each item: { bag, slot, id, link, name, count, quality, vendor, list = "sell"|"keep"|nil,
-- inSet, protect = why|nil, hint = "vendor"|... }. Returns the plan's rows, each the item with .state
-- ("sell"|"maybe"|"kept") and .why (a key of SELL_PLAN_WHY), in that order, the dearest first.
ns.SELL_PLAN_WHY = { junk = "grey", list = "on your sell list", hint = "a vendor pays about as much", keep = "on your keep list",
    set = "in a gear set", quest = ns.SELL_PROTECT_WORDS.quest, auction = ns.SELL_PROTECT_WORDS.auction, bought = ns.SELL_PROTECT_WORDS.bought }
function ns.SellPlanSort(items)
    local out = {}
    for _, it in ipairs(type(items) == "table" and items or {}) do
        local vendor = (type(it) == "table" and Num(it.vendor)) or 0
        if vendor > 0 then
            local state, why
            if it.list == "keep" then state, why = "kept", "keep"
            elseif it.inSet then state, why = "kept", "set"
            elseif it.list == "sell" then state, why = "sell", "list"
            elseif it.quality == 0 then
                if it.protect then state, why = "kept", it.protect else state, why = "sell", "junk" end
            elseif it.hint == "vendor" then state, why = "maybe", "hint" end
            if state then
                it.state, it.why = state, why
                it.value = vendor * max(1, Num(it.count) or 1)
                out[#out + 1] = it
            end
        end
    end
    local order = { sell = 1, maybe = 2, kept = 3 }
    table.sort(out, function(a, b)
        if a.state ~= b.state then return order[a.state] < order[b.state] end
        if a.value ~= b.value then return a.value > b.value end
        if a.bag ~= b.bag then return (a.bag or 0) < (b.bag or 0) end
        return (a.slot or 0) < (b.slot or 0)
    end)
    return out
end
-- Your bags as the plan reads them.
function ns.SellPlanItems()
    local items = {}
    for bag = 0, 5 do
        for slot = 1, (Num(Ask(ns.NumSlots, ns, bag)) or 0) do
            local okB, link, count, quality = pcall(ns.BagItem, ns, bag, slot)
            if okB and Str(link) then
                local id = ns:ItemIDOf(link)
                local ok, name, _, q, _, _, _, _, _, _, _, vendor = pcall(ns.GetItemInfo, ns, link)
                if id and ok then
                    quality = Num(quality) or Num(q)
                    local it = { bag = bag, slot = slot, id = id, link = link, name = Str(name) or link, count = Num(count) or 1,
                        quality = quality, vendor = Num(vendor) or 0, list = ns:ItemListState(link) }
                    local okS, inSet = pcall(ns.InGearSet, ns, link)
                    it.inSet = okS and ns.Yes(inSet) or false
                    if quality == 0 and ns.db.sellProtect then it.protect = ns.SellProtectFor(link) end
                    if quality ~= 0 and ns.SellHintFor then it.hint = ns.SellHintFor(id) end
                    items[#items + 1] = it
                end
            end
        end
    end
    return items
end

local function MerchantOpen()
    local f = _G.MerchantFrame
    return type(f) == "table" and ns.Yes(Ask(f.IsShown, f))
end
local CHECK_ON, CHECK_OFF = "|TInterface\\Buttons\\UI-CheckBox-Check:14:14|t", "|TInterface\\Buttons\\UI-CheckBox-Up:14:14|t"
local plan                                                   -- { rows, picked = { [row] = true } }
-- Sell the ticked rows: each only while its slot still holds the same item. Returns the count and the copper.
function ns.SellPlanSell(p)
    p = p or plan
    if type(p) ~= "table" then return 0, 0 end
    if InCombatLockdown() then ns:Print("Not during a fight."); return 0, 0 end
    if not MerchantOpen() then ns:Print("Open a vendor first."); return 0, 0 end
    local n, total = 0, 0
    for _, row in ipairs(p.rows) do
        if p.picked[row] then
            local ok, link, count = pcall(ns.BagItem, ns, row.bag, row.slot)
            if row.state ~= "kept" and ok and not Secret(link) and link == row.link and Num(count) and count > 0 and count == row.count then
                local okList, list = pcall(ns.ItemListState, ns, link)
                local okSet, inSet = pcall(ns.InGearSet, ns, link)
                local protected = ns.db.sellProtect and ns.SellProtectFor(link)
                if okList and list ~= "keep" and okSet and inSet == false and not protected then
                    local sent = pcall(ns.UseBagItem, ns, row.bag, row.slot)
                    if sent then n, total = n + 1, total + row.value end
                end
            end
        end
    end
    if n > 0 then ns:Print(n == 1 and "Requested sale of %d stack (estimated %s)." or "Requested sale of %d stacks (estimated %s).", n, ns:Coins(total)) end
    return n, total
end
-- (15.5, idea 84) Sell just this one, at the player's own right-click on its line: the same checks as above.
function ns.SellPlanSellOne(p, row)
    p = p or plan
    if type(p) ~= "table" or type(row) ~= "table" then return false end
    local n = ns.SellPlanSell({ rows = { row }, picked = { [row] = true } })
    if n ~= 1 then
        if not InCombatLockdown() and MerchantOpen() then ns:Print("That item has moved or is kept: nothing sold.") end
        return false
    end
    p.sold = p.sold or {}
    p.sold[row], p.picked[row] = true, nil
    return true
end
-- The plan's list lines (for the window and the tests).
function ns.SellPlanLines(p)
    p = p or plan
    local lines = {}
    if type(p) ~= "table" then return lines end
    local heads = { sell = "To sell", maybe = "Could sell (tick to add)", kept = "Kept" }
    local last, n, total = nil, 0, 0
    local atVendor = MerchantOpen()
    for _, row in ipairs(p.rows) do
        if row.state ~= last then
            last = row.state
            lines[#lines + 1] = { left = ns:Tr(heads[row.state]), color = { 1, 0.82, 0.3 } }
        end
        local on = p.picked[row] == true
        local sold = type(p.sold) == "table" and p.sold[row]
        if on then n, total = n + 1, total + row.value end
        local mark = (row.state == "kept" and not on) and "     " or ((on and CHECK_ON or CHECK_OFF) .. " ")
        lines[#lines + 1] = {
            left = mark .. format("%s ×%d", row.name, row.count) .. "  " .. ns:ToneHex("dim") .. "(" .. ns:Tr(sold and "sale asked" or (ns.SELL_PLAN_WHY[row.why] or row.why)) .. ")|r",
            right = ns:Coins(row.value), link = row.link, row = row, tone = sold and "faint" or nil,
            -- a click ticks or unticks; (15.5, idea 84) at a vendor, a right-click sells just this one
            click = (row.state ~= "kept" and not sold) and function(button)
                if button == "RightButton" and atVendor then ns.SellPlanSellOne(p, row)
                else p.picked[row] = (not on) or nil end
                if p.redraw then p.redraw() end
            end or nil,
        }
    end
    lines[#lines + 1] = { left = "" }
    if n == 0 then
        lines[#lines + 1] = { left = ns:Tr("Nothing ticked: click an item to add it."), tone = "dim" }
    else
        if n > 12 then lines[#lines + 1] = { left = ns:Tr("The vendor can buy back only your last 12 sales."), tone = "warn" } end
        lines[#lines + 1] = ns.ConfirmLine(format(ns:Tr("Sell the %d ticked for %s"), n, ns:Coins(total)), ns:Tr("Click again to sell them"),
            function() ns.SellPlanSell(p); ns:After(0.6, function() if p.redraw then p.reload() end end) end, function() if p.redraw then p.redraw() end end)
    end
    p.count, p.total = n, total
    return lines
end
-- Make a plan from rows (sorted by ns.SellPlanSort): the "sell" rows ticked.
function ns.SellPlanMake(rows)
    local p = { rows = rows or {}, picked = {} }
    for _, row in ipairs(p.rows) do if row.state == "sell" then p.picked[row] = true end end
    return p
end
function ns:ShowSellPlan()
    plan = ns.SellPlanMake(ns.SellPlanSort(ns.SellPlanItems()))
    local p = plan
    local w
    p.redraw = function() if plan == p and w and ns.Yes(w:IsShown()) then w:SetLines(ns.SellPlanLines(p)) end end
    p.reload = function() if plan == p and w and ns.Yes(w:IsShown()) then ns:ShowSellPlan() end end
    local note = MerchantOpen() and "Look it over: only the ticked items are sold. Right-click a line to sell just that one." or "Open a vendor to sell: this is what would go."
    w = ns:ShowList("SellPlan", "Sell plan", #p.rows > 0 and ns.SellPlanLines(p) or nil, note, 480, 420)
    return w
end
ns:NewModule("sellPlan", function()
    local button
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "MERCHANT_SHOW")
    ev:SetScript("OnEvent", ns:Guard("Sell plan", function()
        local mf = _G.MerchantFrame
        if button or type(mf) ~= "table" or InCombatLockdown() then return end
        button = ns:CreateButton(mf, "Sell plan", 110, 22, function() ns:ShowSellPlan() end)
        button.ignoreInLayout = true                                    -- (ours, on the game's window: never part of its layout)
        button:SetPoint("TOPLEFT", mf, "TOPRIGHT", 6, -40)
        ns:ButtonTip(button, function() return ns:Tr("What you could sell here, to look over before anything is sold.") end)
    end))
end)

------------------------------------------------------------------------------------------
-- Gold history, more (ideas 86, 87): the categories of where gold came from and went (Economy.lua's
-- ns.MoneySource) can take your own names, and the history copies out as CSV text.
------------------------------------------------------------------------------------------
ns.GOLD_CATEGORIES = { "Vendors and repairs", "Auction house", "Mail", "Trade", "Training", "Flights", "Quests", "Loot", "Other" }
-- Every category there is: the session's and the ledger's kinds (EconomyLedger.lua), once each.
function ns.GoldCategoryList()
    local out, seen = {}, {}
    for _, list in ipairs({ ns.GOLD_CATEGORIES, type(ns.LEDGER_KINDS) == "table" and ns.LEDGER_KINDS or {} }) do
        for _, c in ipairs(list) do if type(c) == "string" and not seen[c] then seen[c] = true; out[#out + 1] = c end end
    end
    return out
end
function ns.GoldCategoryName(source)
    local t = type(ns.root) == "table" and ns.root.goldCategoryNames
    local own = type(t) == "table" and Str(t[source])
    return own or ns:Tr(tostring(source))
end
-- "/fgui goldname Vendors and repairs = Upkeep": that category's name; nothing after "=": its own name back.
-- Returns the category and the new name, or nil and why.
function ns.GoldRenameCategory(text)
    if type(ns.root) ~= "table" or not Str(text) then return nil, "usage" end
    local from, to = text:match("^%s*(.-)%s*=%s*(.-)%s*$")
    if not from or from == "" then return nil, "usage" end
    local low, found = from:lower(), nil
    for _, c in ipairs(ns.GoldCategoryList()) do
        if c:lower() == low or ns:Tr(c):lower() == low or ns.GoldCategoryName(c):lower() == low then found = c end
    end
    if not found then return nil, "unknown" end
    to = to:gsub("[|\r\n]", ""):sub(1, 40)
    if type(ns.root.goldCategoryNames) ~= "table" then ns.root.goldCategoryNames = {} end
    ns.root.goldCategoryNames[found] = (to ~= "") and to or nil
    return found, to
end
function ns:GoldNameCommand(text)
    text = ns.Trim(text or "")
    if text == "" then
        local names = {}
        for _, c in ipairs(ns.GoldCategoryList()) do names[#names + 1] = ns.GoldCategoryName(c) end
        ns:Print("Gold categories: %s. Rename one: /fgui goldname <category> = <new name>.", table.concat(names, ", "))
        return
    end
    local cat, to = ns.GoldRenameCategory(text)
    if not cat then
        if to == "unknown" then ns:Print("No gold category by that name: /fgui goldname lists them.")
        else ns:Print("Rename one: /fgui goldname <category> = <new name>.") end
    elseif to == "" then ns:Print("%s has its own name again.", ns:Tr(cat))
    else ns:Print("%s is now called %s.", ns:Tr(cat), to) end
end

-- CSV: a field in quotes when it holds a comma, a quote or a line break.
local function Field(v)
    v = tostring(v == nil and "" or v)
    if v:find('[",\r\n]') then v = '"' .. v:gsub('"', '""') .. '"' end
    return v
end
local function DateText(d) local s = tostring(d); return s:sub(1, 4) .. "-" .. s:sub(5, 6) .. "-" .. s:sub(7, 8) end
-- The gold history as CSV text: every character's gold each day, then the ledger (EconomyLedger.lua: each day's
-- gold in and out by kind, every character), then this session by category.
function ns.GoldCSV(root, session)
    root = root or ns.root
    session = session or ns.sessionMoney
    local lines = { "character,date,gold_copper,change_copper" }
    local all = type(root) == "table" and type(root.goldDays) == "table" and root.goldDays or {}
    local chars = {}
    for key in pairs(all) do if type(key) == "string" then chars[#chars + 1] = key end end
    table.sort(chars)
    for _, key in ipairs(chars) do
        local days = all[key]
        local list = {}
        for d, g in pairs(type(days) == "table" and days or {}) do if Num(d) and Num(g) then list[#list + 1] = d end end
        table.sort(list)
        local prev
        for _, d in ipairs(list) do
            local s = tostring(d)
            local g = days[d]
            lines[#lines + 1] = table.concat({ Field(key), DateText(s), tostring(g), prev and tostring(g - prev) or "" }, ",")
            prev = g
        end
    end
    local ledger = type(root) == "table" and type(root.goldLedger) == "table" and root.goldLedger or {}
    local rows = {}
    for key, days in pairs(ledger) do
        if type(key) == "string" and type(days) == "table" then
            for d, kinds in pairs(days) do
                if Num(d) and type(kinds) == "table" then
                    for kind, t in pairs(kinds) do
                        if type(kind) == "string" and type(t) == "table" then
                            rows[#rows + 1] = { key, d, kind, Num(t.e) or 0, Num(t.s) or 0 }
                        end
                    end
                end
            end
        end
    end
    if #rows > 0 then
        table.sort(rows, function(a, b)
            if a[1] ~= b[1] then return a[1] < b[1] end
            if a[2] ~= b[2] then return a[2] < b[2] end
            return a[3] < b[3]
        end)
        lines[#lines + 1] = ""
        lines[#lines + 1] = "ledger_character,date,kind,earned_copper,spent_copper"
        for _, r in ipairs(rows) do
            lines[#lines + 1] = table.concat({ Field(r[1]), DateText(r[2]), Field(ns.GoldCategoryName(r[3])), tostring(r[4]), tostring(r[5]) }, ",")
        end
    end
    local cats = {}
    for c in pairs(type(session) == "table" and session or {}) do cats[#cats + 1] = c end
    table.sort(cats)
    if #cats > 0 then
        lines[#lines + 1] = ""
        lines[#lines + 1] = "session_category,earned_copper,spent_copper"
        for _, c in ipairs(cats) do
            local s = session[c]
            if type(s) == "table" then
                lines[#lines + 1] = table.concat({ Field(ns.GoldCategoryName(c)), tostring(Num(s.earned) or 0), tostring(Num(s.spent) or 0) }, ",")
            end
        end
    end
    return table.concat(lines, "\n")
end
function ns:ShowGoldCSV()
    if ns.RecordGold then pcall(ns.RecordGold) end
    return ns:ShowTextWindow(ns:Tr("Gold history as CSV"), ns.GoldCSV())
end

------------------------------------------------------------------------------------------
-- Auction favorites (idea 90): items you watch, account-wide, with their prices from the last scan.
--   /fgui goldfav [item]  (shift-click it in) adds or takes off one; /fgui goldfav alone: the list
------------------------------------------------------------------------------------------
local FAV_CAP = 100
local function Favorites(create)
    if type(ns.root) ~= "table" then return nil end
    local t = ns.root.goldFavorites
    if type(t) ~= "table" then
        if not create then return nil end
        t = {}
        ns.root.goldFavorites = t
    end
    return t
end
-- Add or take off an item. Returns "added", "removed", "full" or nil (no item).
function ns.GoldFavToggle(item)
    local id = ns:ItemIDOf(item)
    if not Num(id) then return nil end
    local t = Favorites(true)
    if not t then return nil end
    if t[id] then
        t[id] = nil
        if ns.GoldFavSetAlert then ns.GoldFavSetAlert(id, nil) end   -- (15.0) its alert goes with it
        return "removed"
    end
    local n = 0
    for _ in pairs(t) do n = n + 1 end
    if n >= FAV_CAP then return "full" end
    t[id] = true
    return "added"
end
-- (15.5, idea 66) The trend of a price entry's daily lows (the two weeks, and the older lows back to 30 days): the
-- straight line that fits them best. { pct (the change over the span, from the line), days (the span), n (days with
-- a price), dir = "up"|"down"|"flat", from, to (the line's price at the first and the last day) }, or nil with
-- fewer than four days.
ns.PRICE_TREND_FLAT = 5                                      -- (a change under this many percent is steady)
function ns.PriceTrend(entry)
    if type(entry) ~= "table" or not ns.DaysBetween then return nil end
    local pts, first = {}, nil
    for _, t in ipairs({ entry.hist, entry.old }) do
        for d, p in pairs(type(t) == "table" and t or {}) do
            if Num(d) and Num(p) and p > 0 and not (t == entry.old and type(entry.hist) == "table" and entry.hist[d]) then
                pts[#pts + 1] = { d = d, p = p }
                if not first or d < first then first = d end
            end
        end
    end
    if #pts < 4 then return nil end
    local n, sx, sy, sxx, sxy, span = 0, 0, 0, 0, 0, 0
    for _, q in ipairs(pts) do
        local x = ns.DaysBetween(first, q.d)
        if Num(x) and x >= 0 then
            n, sx, sy, sxx, sxy = n + 1, sx + x, sy + q.p, sxx + x * x, sxy + x * q.p
            span = max(span, x)
        end
    end
    local den = n * sxx - sx * sx
    if n < 4 or den <= 0 or span <= 0 then return nil end
    local slope = (n * sxy - sx * sy) / den
    local a = (sy - slope * sx) / n
    local from, to = max(1, a), max(1, a + slope * span)
    local pct = floor((to / from - 1) * 100 + 0.5)
    local dir = (pct >= ns.PRICE_TREND_FLAT and "up") or (pct <= -ns.PRICE_TREND_FLAT and "down") or "flat"
    return { pct = pct, days = span, n = n, dir = dir, from = floor(from + 0.5), to = floor(to + 0.5) }
end
-- The trend in a few words, coloured: "rising 12%", "falling 8%", "steady".
function ns.PriceTrendWords(t)
    if type(t) ~= "table" then return nil end
    if t.dir == "up" then return ns:AccentHex() .. format(ns:Tr("rising %d%%"), t.pct) .. "|r" end
    if t.dir == "down" then return ns:AccentHex() .. format(ns:Tr("falling %d%%"), -t.pct) .. "|r" end
    return ns:ToneHex("dim") .. ns:Tr("steady") .. "|r"
end
-- The favorites as list lines, the newest price first: name, last price (and how old), usual price.
function ns.GoldFavLines()
    local lines, t = {}, Favorites(false) or {}
    local ids = {}
    for id in pairs(t) do if Num(id) then ids[#ids + 1] = id end end
    local function Name(id)
        local ok, name, link = pcall(ns.GetItemInfo, ns, id)
        return ok and Str(name) or ("item:" .. id), ok and Str(link) or nil
    end
    table.sort(ids, function(a, b) return Name(a):lower() < Name(b):lower() end)
    local today = ns.Today()
    for _, id in ipairs(ids) do
        local name, link = Name(id)
        local e = ns.PriceEntry(id)
        local when = ns.AuctionSeenText(e, today)
        local right = when and (ns:Coins(e.price) .. "  " .. ns:ToneHex("dim") .. when .. "|r") or (ns:ToneHex("dim") .. ns:Tr("no price yet") .. "|r")
        local usual, days = ns.AuctionUsual(e)
        local tip = { name }
        if usual and days >= 2 then tip[#tip + 1] = format(ns:Tr("Usual price (%d days)"), days) .. ": " .. ns:Coins(usual) end
        local listed = e and Num(e.listed)
        if listed then tip[#tip + 1] = ns:Tr("Listed in the last scan") .. ": " .. listed end
        local trend = ns.PriceTrend(e)                                    -- (15.5, idea 66) its trend line, in words
        if trend then
            right = right .. "  " .. ns.PriceTrendWords(trend)
            tip[#tip + 1] = format(ns:Tr("Trend over %d days: from about %s to %s (Shift over the item: each day)."), trend.days, ns:Coins(trend.from), ns:Coins(trend.to))
        end
        local alert = ns.GoldFavAlertOf and ns.GoldFavAlertOf(id)            -- (15.0) your price for a market alert
        if alert then
            tip[#tip + 1] = format(ns:Tr("Alert: after a scan, a line when it is listed at %s or less."), ns:Coins(alert))
            right = right .. "  " .. ns:ToneHex("dim") .. format(ns:Tr("alert %s"), ns:Coins(alert)) .. "|r"
        end
        tip[#tip + 1] = ns:Tr("Right-click to take it off.")
        lines[#lines + 1] = { left = link or name, right = right, tip = tip, id = id,
            click = function(button) if button == "RightButton" then ns.GoldFavToggle(id); ns:GoldFavShow() end end }
    end
    return lines
end
function ns:GoldFavShow()
    local lines = ns.GoldFavLines()
    if #lines == 0 then lines = { { left = ns:Tr("No favorites yet: /fgui goldfav and shift-click an item."), tone = "dim", wrap = true } } end
    return ns:ShowList("GoldFavorites", "Auction favorites", lines, ns.PriceFreshText(ns.PriceHouse(), time()), 460, 360, { rawNote = true })
end
function ns:GoldFavCommand(text)
    text = ns.Trim(text or "")
    if text == "" then return ns:GoldFavShow() end
    do                                                        -- (15.0) an item and a price: a market alert (off: none)
        local id, price
        if text:find("|Hitem:", 1, true) then id, price = ns:ItemIDOf(text), text:match("|h|r%s*(.-)%s*$")
        else id, price = text:match("^(%d+)%s+(.+)$"); id = tonumber(id) end
        if Num(id) and Str(price) then
            if price:lower() == "off" then
                ns.GoldFavSetAlert(id, nil)
                ns:Print("Market alert off: %s", text:match("^(.-|h|r)") or tostring(id))
                return "alert off"
            end
            local copper = ns.CoinsFromText(price)
            if not copper then ns:Print("A price in gold, silver and copper, like 5g 20s, after the item."); return nil end
            local t = Favorites(true)
            if t and not t[id] and ns.GoldFavToggle(id) == "full" then ns:Print("Your auction favorites are full (100): take one off first."); return "full" end
            ns.GoldFavSetAlert(id, copper)
            ns:Print("Market alert: after each Scan prices, a line when %s is listed at %s or less.", text:match("^(.-|h|r)") or tostring(id), ns:Coins(copper))
            return "alert"
        end
    end
    local id = ns:ItemIDOf(text) or tonumber(text)
    local r = ns.GoldFavToggle(id)
    if r == "added" then ns:Print("Added to your auction favorites: %s", text)
    elseif r == "removed" then ns:Print("Taken off your auction favorites: %s", text)
    elseif r == "full" then ns:Print("Your auction favorites are full (100): take one off first.")
    else ns:Print("Shift-click an item into the chat line after /fgui goldfav.") end
    return r
end

------------------------------------------------------------------------------------------
-- (15.0) Market alerts (idea 47): your own price for a favorite (/fgui goldfav <item> 5g 20s). After each Scan
-- prices, one line for each favorite listed today at that price or less; once a session for each price seen.
--   ns.root.goldFavAlerts = { [itemID] = copper }
------------------------------------------------------------------------------------------
-- Copper from words: "5g 20s", "5g20s3c", "45s", "12c", or a plain number of gold ("2.5"). Nil when not one.
function ns.CoinsFromText(text)
    text = (tostring(text or ""):lower():gsub("%s+", ""))
    if text == "" then return nil end
    if text:match("^%d+%.?%d*$") then
        local g = tonumber(text)
        local c = g and floor(g * 10000 + 0.5)
        return (c and c > 0 and c < 1e13) and c or nil
    end
    if (text:gsub("%d+[gsc]", "")) ~= "" then return nil end
    local total, seen = 0, {}
    for n, unit in text:gmatch("(%d+)([gsc])") do
        if seen[unit] then return nil end
        seen[unit] = true
        total = total + (tonumber(n) or 0) * ((unit == "g" and 10000) or (unit == "s" and 100) or 1)
    end
    return (total > 0 and total < 1e13) and total or nil
end
local function Alerts(create)
    if type(ns.root) ~= "table" then return nil end
    local t = ns.root.goldFavAlerts
    if type(t) ~= "table" then
        if not create then return nil end
        t = {}
        ns.root.goldFavAlerts = t
    end
    return t
end
function ns.GoldFavAlertOf(id)
    local t = Alerts(false)
    return t and Num(id) and Num(t[id]) or nil
end
function ns.GoldFavSetAlert(id, copper)
    if not Num(id) then return false end
    local t = Alerts(copper ~= nil)
    if not t then return false end
    t[id] = (Num(copper) and copper > 0) and floor(copper) or nil
    if next(t) == nil then ns.root.goldFavAlerts = nil end
    return true
end
-- The alerts met: { { id, price, want } }, cheapest under its price first. entryOf(id) -> the price entry; only a
-- price from `today` counts (a scan's or what you saw browsing today).
function ns.GoldFavAlertHits(alerts, entryOf, today)
    local out = {}
    for id, want in pairs(type(alerts) == "table" and alerts or {}) do
        local e = Num(id) and Num(want) and entryOf(id)
        local p = type(e) == "table" and Num(e.price)
        if p and p > 0 and e.day == today and p <= want then out[#out + 1] = { id = id, price = p, want = want } end
    end
    table.sort(out, function(a, b)
        local x, y = a.price / a.want, b.price / b.want
        if x ~= y then return x < y end
        return a.id < b.id
    end)
    return out
end
local alertTold = {}                                          -- [id] = the price already told this session
function ns.GoldFavAlertCheck()
    local hits = ns.GoldFavAlertHits(Alerts(false), ns.PriceEntry, ns.Today())
    local said = 0
    for _, h in ipairs(hits) do
        if alertTold[h.id] ~= h.price then
            alertTold[h.id] = h.price
            said = said + 1
            if said <= 5 then
                local ok, name, link = pcall(ns.GetItemInfo, ns, h.id)
                ns:Print("Under your price: %s at %s (yours: %s).", (ok and (Str(link) or Str(name))) or ("item:" .. h.id), ns:Coins(h.price), ns:Coins(h.want))
            end
        end
    end
    if said > 5 then ns:Print("And %d more under your price: /fgui goldfav lists them.", said - 5) end
    return said
end
ns.goldFavAlertTest = { Forget = function() alertTold = {} end }

------------------------------------------------------------------------------------------
-- Price source per item type (idea 95): for each kind of item (the game's item classes), whose price
-- counts first in tooltips: your own scans (the default), Auctionator's or TSM's (when it is loaded and
-- Prices from Auctionator and TSM is on). ns.root.priceSources = { [classID] = "Auctionator"|"TSM" }.
------------------------------------------------------------------------------------------
ns.PRICE_SOURCE_ORDER = { "own", "Auctionator", "TSM" }
ns.PRICE_CLASSES = { 0, 1, 2, 3, 4, 5, 7, 8, 9, 12, 15, 16, 17, 19 }
local function ClassOf(id)
    local I = C_Item
    if type(I) ~= "table" or type(I.GetItemInfoInstant) ~= "function" then return nil end
    local ok, _, _, _, _, _, class = pcall(I.GetItemInfoInstant, id)
    return ok and Num(class) or nil
end
function ns.PriceSourceForClass(class)
    local t = type(ns.root) == "table" and ns.root.priceSources
    local s = type(t) == "table" and t[class]
    if s == "Auctionator" or s == "TSM" then return s end
    return "own"
end
function ns.PriceSourceOf(id)
    if not Num(id) then return "own" end
    local class = ClassOf(id)
    if not class then return "own" end
    return ns.PriceSourceForClass(class)
end
-- The next source for a class (own, Auctionator, TSM, round again). Returns the new one.
function ns.PriceSourceCycle(class)
    if not Num(class) or type(ns.root) ~= "table" then return nil end
    local cur, nextOne = ns.PriceSourceForClass(class), "own"
    for i, s in ipairs(ns.PRICE_SOURCE_ORDER) do if s == cur then nextOne = ns.PRICE_SOURCE_ORDER[i % #ns.PRICE_SOURCE_ORDER + 1] end end
    if type(ns.root.priceSources) ~= "table" then ns.root.priceSources = {} end
    ns.root.priceSources[class] = (nextOne ~= "own") and nextOne or nil
    return nextOne
end
function ns:ShowPriceSources()
    local lines = {}
    local function Word(s) return s == "own" and ns:Tr("Your own scans") or s end
    for _, class in ipairs(ns.PRICE_CLASSES) do
        local name = C_Item and type(C_Item.GetItemClassInfo) == "function" and Str(Ask(C_Item.GetItemClassInfo, class)) or nil
        if name then
            lines[#lines + 1] = { left = name, right = Word(ns.PriceSourceForClass(class)), class = class,
                tip = { name, ns:Tr("Click: your own scans, Auctionator or TSM first for this kind of item.") },
                click = function() ns.PriceSourceCycle(class); ns:ShowPriceSources() end }
        end
    end
    local note = (type(ns.db) == "table" and ns.db.otherAddonPrices) and "Whose price shows first in tooltips, by kind of item." or "Prices from Auctionator and TSM is off: only your own scans show."
    return ns:ShowList("PriceSources", "Price source by item type", lines, note, 420, 380)
end
