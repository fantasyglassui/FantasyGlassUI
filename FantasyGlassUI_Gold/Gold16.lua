local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (16.0) Gold, batch E, in the gold folder. Lists that read what the main add-on already keeps:
--   /fgui goldplan [hours]   this week's three best gold activities for your professions, prices and play time (11)
--   /fgui priceage [days|on|off]  how old this auction house's prices are, and the days below (12)
--   prices too old            Leave out ideas from old prices (ns.db.goldStaleHide, ns.db.goldStaleDays): the gold
--                             window stops suggesting from auction prices older than that many days (12)
--   /fgui bankworth          every character's bank by worth, each item with Sell now, Hold or Vendor it (13)
--   /fgui farmspots [note <text>|clear]   your farming and gathering spots by gold an hour, with your notes (15)
--   /fgui craftcost [name]   what each recipe's materials cost against what it sells for (16); with
--                             ns.db.goldReagentCheck, one line when a profession window opens (FantasyGlassUI/Packs16E.lua)
--   /fgui markettime         the weekdays prices ran highest, from your own scans (17)
--   /fgui goldby <gold> <date|days>   a gold goal with a date, and what to put aside each week (18)
--   /fgui vendorfinds        vendor items in limited supply worth reselling at the auction house (19)
-- Nothing here buys, sells, posts, mails or crafts: each list is advice, and every click in the game is yours.
------------------------------------------------------------------------------------------
local floor, max, min, huge = math.floor, math.max, math.min, math.huge
local format = string.format

local function Num(v)
    if Secret(v) or type(v) ~= "number" or v ~= v or v == huge or v == -huge then return nil end
    return v
end
local function Str(v)
    if Secret(v) or type(v) ~= "string" or v == "" then return nil end
    return v
end
local function Root() return type(ns.root) == "table" and ns.root or nil end
local function Short(key) return type(key) == "string" and (key:match("^(.-) %- ") or key) or "?" end
local function Today() return ns.Today and ns.Today() or 0 end
local function Days(a, b) return ns.DaysBetween and ns.DaysBetween(a, b) or 0 end
local function ItemName(id)
    local ok, name = pcall(ns.GetItemInfo, ns, id)
    return (ok and Str(name)) or format(ns:Tr("item %d"), tonumber(id) or 0)
end
local function ItemId(link)
    if type(link) == "number" then return Num(link) end
    if Secret(link) or type(link) ~= "string" then return nil end
    return tonumber(link:match("item:(%d+)"))
end
local function Coins(c) return ns:Coins(floor(max(0, tonumber(c) or 0) / 100) * 100) end
local function Sorted(t, less) table.sort(t, less); return t end
local function Dim(text) return ns:ToneHex("dim") .. text .. "|r" end
local function Good(text) return ns:SignalHex("good") .. text .. "|r" end
local function Bad(text) return ns:SignalHex("bad") .. text .. "|r" end

------------------------------------------------------------------------------------------
-- 18: a gold goal with a date (kept beside the gold window's goal in ns.root.goldChars[char].goalBy)
------------------------------------------------------------------------------------------
-- A yyyymmdd day `n` days after `day`.
function ns.GoldDayAdd(day, n)
    day, n = tonumber(day), floor(tonumber(n) or 0)
    if not day or not ns.DaysBetween then return day end
    local y, m, d = floor(day / 10000), floor(day / 100) % 100, day % 100
    local t = time and time({ year = y, month = m, day = d, hour = 12 }) or nil
    if t then
        local ok, s = pcall(date, "%Y%m%d", t + n * 86400)
        if ok and tonumber(s) then return tonumber(s) end
    end
    return day
end
-- "2027-01-15", "2027/1/15", "20270115" or a number of days ("30", "30d") -> yyyymmdd, or nil.
function ns.GoldParseDate(text, today)
    if Secret(text) or type(text) ~= "string" then return nil end
    text = ns.Trim(text):lower()
    today = tonumber(today) or Today()
    local n = text:match("^(%d+)%s*d?a?y?s?$")
    if n and #n <= 3 then return ns.GoldDayAdd(today, tonumber(n)) end
    local y, m, d = text:match("^(%d%d%d%d)[%-/%.](%d%d?)[%-/%.](%d%d?)$")
    if not y then y, m, d = text:match("^(%d%d%d%d)(%d%d)(%d%d)$") end
    y, m, d = tonumber(y), tonumber(m), tonumber(d)
    if not (y and m and d) or m < 1 or m > 12 or d < 1 or d > 31 then return nil end
    return y * 10000 + m * 100 + d
end
-- What to put aside to reach `goal` (copper) from `money` by day `by`: { left, days, weeks, perWeek, perDay },
-- or nil without a goal or a date. left 0: reached; days < 0: the date has passed.
function ns.GoldWeeklyTarget(goal, money, today, by)
    goal, money, by = Num(goal), Num(money) or 0, Num(by)
    if not goal or not by then return nil end
    local left = max(0, goal - money)
    local days = Days(today or Today(), by)
    local out = { left = left, days = days }
    if left <= 0 or days <= 0 then out.perWeek, out.perDay, out.weeks = left, left, 0; return out end
    out.weeks = days / 7
    out.perDay = left / days
    out.perWeek = left / max(1, out.weeks)
    if days < 7 then out.perWeek = left end
    return out
end
local function CharRec(create)
    local root = Root()
    if not root then return nil end
    if type(root.goldChars) ~= "table" then
        if not create then return nil end
        root.goldChars = {}
    end
    local key = ns:CharKey()
    if type(root.goldChars[key]) ~= "table" then
        if not create then return nil end
        root.goldChars[key] = {}
    end
    return root.goldChars[key]
end
function ns.GoldGoalBy()
    local rec = CharRec(false)
    return rec and Num(rec.goalBy) or nil
end
local function Money()
    local ok, m = pcall(GetMoney)
    return ok and Num(m) or 0
end
-- The goal's lines: what is left, by when, and each week's share.
function ns.GoldGoalByLines()
    local goal = ns.GoldGoal and ns.GoldGoal() or nil
    local by = ns.GoldGoalBy()
    local t = ns.GoldWeeklyTarget(goal, Money(), Today(), by)
    if not t then return nil end
    local when = format("%04d-%02d-%02d", floor(by / 10000), floor(by / 100) % 100, by % 100)
    if t.left <= 0 then return { { left = format(ns:Tr("Gold goal %s by %s: reached."), Coins(goal), when), tone = "good" } } end
    if t.days <= 0 then return { { left = format(ns:Tr("Gold goal %s by %s: the date has passed, %s still to go."), Coins(goal), when, Coins(t.left)), tone = "bad", wrap = true } } end
    return { { left = format(ns:Tr("Gold goal %s by %s: %s to go in %d days."), Coins(goal), when, Coins(t.left), t.days), wrap = true },
             { left = format(ns:Tr("Put aside about %s a week (%s a day)."), Coins(t.perWeek), Coins(t.perDay)), tone = "@accent", indent = 14 } }
end
function ns:GoldByCommand(text)
    text = ns.Trim(type(text) == "string" and not Secret(text) and text or "")
    local word = text:lower()
    if word == "clear" or word == "off" then
        local rec = CharRec(false)
        if rec then rec.goalBy = nil end
        ns:Print("Gold goal date cleared; the goal itself stays in the gold window.")
        return true
    end
    if word == "" then
        local lines = ns.GoldGoalByLines()
        if not lines then ns:Print("No gold goal with a date. /fgui goldby 500 2027-03-01 (or 500 30 for thirty days)."); return false end
        for _, l in ipairs(lines) do ns:Print(l.left) end
        return true
    end
    local amount, rest = text:match("^([%d%.]+)%s*[gG]?%s+(.+)$")
    local gold = tonumber(amount)
    local by = rest and ns.GoldParseDate(rest)
    if not gold or gold <= 0 or not by then ns:Print("Write the gold, then the date or the days: /fgui goldby 500 2027-03-01, or /fgui goldby 500 30."); return false end
    if Days(Today(), by) <= 0 then ns:Print("That date is not in the future."); return false end
    if ns.GoldSetGoal then ns.GoldSetGoal(floor(gold * 10000 + 0.5), nil) end
    local rec = CharRec(true)
    if rec then rec.goalBy = by end
    if ns.GoldRefresh then pcall(ns.GoldRefresh, ns) end
    for _, l in ipairs(ns.GoldGoalByLines() or {}) do ns:Print(l.left) end
    return true
end

------------------------------------------------------------------------------------------
-- 11: the weekly plan
------------------------------------------------------------------------------------------
ns.GOLD_WEEK_DEFAULT_HOURS = 5
ns.GOLD_WEEK_PICKS = 3
-- What an idea makes an hour (a one-off: its total over the minutes it takes).
function ns.GoldIdeaRate(idea)
    if type(idea) ~= "table" then return 0 end
    if idea.oneOff then
        local m = Num(idea.minutes) or 0
        return m > 0 and (Num(idea.total) or 0) * 60 / m or 0
    end
    return Num(idea.perHour) or 0
end
-- The three best activities for `hours` this week: one of each kind, the best by gold an hour (weighed by how
-- sure it is: idea.safetyNow or idea.safety), one-offs taking their own minutes and the rest of the time shared
-- by the others. Returns { { idea, minutes, gold, rate } }, and the gold for the week.
function ns.GoldWeekPlan(ideas, hours, picks)
    hours = Num(hours) or ns.GOLD_WEEK_DEFAULT_HOURS
    picks = Num(picks) or ns.GOLD_WEEK_PICKS
    local list = {}
    for _, idea in ipairs(type(ideas) == "table" and ideas or {}) do
        local rate = ns.GoldIdeaRate(idea)
        if rate > 0 and not (type(idea.needs) == "table" and ns.GoldNeedsUnmet and #ns.GoldNeedsUnmet(idea) > 0) then
            local sure = (Num(idea.safetyNow) or Num(idea.safety) or 50) / 100
            list[#list + 1] = { idea = idea, rate = rate, weight = rate * (0.5 + 0.5 * sure) }
        end
    end
    Sorted(list, function(a, b)
        if a.weight ~= b.weight then return a.weight > b.weight end
        return tostring(a.idea.id) < tostring(b.idea.id)
    end)
    local out, kinds, total = {}, {}, 0
    local left = max(0, hours * 60)
    for _, e in ipairs(list) do
        if #out >= picks then break end
        local kind = e.idea.kind or "?"
        if not kinds[kind] then
            local m = e.idea.oneOff and (Num(e.idea.minutes) or 0) or nil
            if not m or m <= left then
                kinds[kind] = true
                out[#out + 1] = { idea = e.idea, rate = e.rate, minutes = m }
                if m then left = left - m end
            end
        end
    end
    local open = 0
    for _, p in ipairs(out) do if not p.minutes then open = open + 1 end end
    for _, p in ipairs(out) do
        if not p.minutes then p.minutes = open > 0 and left / open or 0 end
        p.gold = p.idea.oneOff and (Num(p.idea.total) or 0) or p.rate * p.minutes / 60
        total = total + p.gold
    end
    return out, total
end
-- This character's play time in the last seven days (the planner's day book), in hours, or nil.
function ns.GoldWeekHoursPlayed(days, today)
    if type(days) ~= "table" then return nil end
    today = tonumber(today) or Today()
    local s = 0
    for day, d in pairs(days) do
        local ago = type(day) == "number" and Days(day, today)
        if ago and ago >= 1 and ago <= 7 and type(d) == "table" then s = s + (Num(d.s) or 0) end
    end
    return s >= 1800 and floor(s / 360 + 0.5) / 10 or nil
end
local function PlanLines(plan, total, hours, guessed)
    local lines = {}
    lines[1] = { left = format(ns:Tr("For %s hours of play this week"), tostring(hours)), right = Coins(total), tone = "@accent" }
    if guessed then lines[#lines + 1] = { left = ns:Tr("(the hours you played last week; /fgui goldplan 3 plans for three)"), tone = "faint", indent = 14 } end
    for i, p in ipairs(plan) do
        local idea = p.idea
        lines[#lines + 1] = { left = format("%d. %s", i, Str(idea.title) or "?"), right = Coins(p.gold), wrap = true,
            click = (ns.GoldGo and type(idea.steps) == "table" and #idea.steps > 0) and function() ns.GoldGo(idea) end or nil }
        local how = format(ns:Tr("%s, about %s an hour"), ns.GoldTimeText and ns.GoldTimeText(p.minutes) or format("%d min", floor(p.minutes)), Coins(p.rate))
        if ns.GoldFreshText then how = how .. " · " .. ns.GoldFreshText(idea) end
        lines[#lines + 1] = { left = how, tone = "dim", indent = 18, wrap = true }
    end
    if #plan == 0 then lines[#lines + 1] = { left = ns:Tr("No gold idea fits yet: scan prices at the auction house, and open your profession windows once."), tone = "dim", wrap = true } end
    for _, l in ipairs(ns.GoldGoalByLines() or {}) do lines[#lines + 1] = l end
    return lines
end
function ns:ShowGoldPlan16(text)
    local hours = tonumber(ns.Trim(type(text) == "string" and not Secret(text) and text or ""):match("^([%d%.]+)"))
    local guessed = false
    if not hours or hours <= 0 then
        hours = ns.GoldWeekHoursPlayed(ns.PlannerDaysOf and ns.PlannerDaysOf() or nil)
        guessed = hours ~= nil
        hours = hours or ns.GOLD_WEEK_DEFAULT_HOURS
    end
    hours = min(100, hours)
    local title, note = "This week's gold plan", "The three best ways for you this week, one of each kind, from your professions, prices and play time. Click one for its steps."
    ns:ShowList("GoldPlan16", title, { { left = ns:Tr("Working it out..."), tone = "faint" } }, note, 500, 320)
    local started = ns.GoldCollect and ns.GoldCollect(ns.GoldContext and ns.GoldContext("window") or nil, function(ideas)
        if ns.GoldRank and ns.GoldWeights then pcall(ns.GoldRank, ideas, { ns.GoldWeights() }, nil, Today()) end
        if ns.GoldMoreFilter then ideas = ns.GoldMoreFilter(ideas, 0) or ideas end
        local plan, total = ns.GoldWeekPlan(ideas, hours)
        ns:ShowList("GoldPlan16", title, PlanLines(plan, total, hours, guessed), note, 500, 320)
    end)
    if started == false then ns:Print("The gold ideas are being worked out already; try again in a moment.") end
    return true
end

------------------------------------------------------------------------------------------
-- 12: leave out ideas from old prices (wraps the gold window's filter)
------------------------------------------------------------------------------------------
ns.GOLD_STALE_DEFAULT = 7
function ns.GoldStaleDays()
    local n = tonumber(ns.db and ns.db.goldStaleDays)
    if not n or n ~= n or n < 1 then return ns.GOLD_STALE_DEFAULT end
    return min(60, floor(n))
end
-- Ideas without the ones priced from auction prices more than `days` days old; and how many went.
function ns.GoldDropStale(ideas, days, today)
    if type(ideas) ~= "table" then return ideas, 0 end
    today = tonumber(today) or Today()
    local out, gone = {}, 0
    for _, idea in ipairs(ideas) do
        local day = type(idea) == "table" and Num(idea.priceDay)
        if day and Days(day, today) > days then gone = gone + 1 else out[#out + 1] = idea end
    end
    return out, gone
end
do
    local prevFilter = ns.GoldMoreFilter
    if prevFilter then
        ns.GoldMoreFilter = function(ideas, minutes)
            local out = prevFilter(ideas, minutes)
            ns.goldStaleHidden = 0
            if not (ns.db and ns.db.goldStaleHide == true) then return out end
            local kept, gone = ns.GoldDropStale(out, ns.GoldStaleDays())
            ns.goldStaleHidden = gone
            return kept
        end
    end
    local prevDraw = ns.GoldMoreDraw
    if prevDraw then
        ns.GoldMoreDraw = function(f, ...)
            local drawn = prevDraw(f, ...)
            local n = tonumber(ns.goldStaleHidden) or 0
            if n > 0 and type(drawn) == "table" and type(drawn.footer) == "string" then
                drawn.footer = drawn.footer .. " · " .. format(ns:Tr("%d left out: prices older than %d days"), n, ns.GoldStaleDays())
                if type(f) == "table" and f.footer and f.footer.SetText then f.footer:SetText(drawn.footer) end
            end
            return drawn
        end
    end
end

-- How old the prices are: { today, week (1-7 days), month (8-30), older }, and how many items.
ns.PRICE_AGE_BUCKETS = { { 0, "today" }, { 7, "in the last week" }, { 30, "in the last month" }, { huge, "longer ago" } }
function ns.PriceAgeCounts(items, today)
    local out, n = { 0, 0, 0, 0 }, 0
    today = tonumber(today) or Today()
    for _, e in pairs(type(items) == "table" and items or {}) do
        local day = type(e) == "table" and Num(e.day)
        if day then
            local age = max(0, Days(day, today))
            for i, b in ipairs(ns.PRICE_AGE_BUCKETS) do
                if age <= b[1] then out[i] = out[i] + 1; break end
            end
            n = n + 1
        end
    end
    return out, n
end
function ns:PriceAgeCommand16(text)
    local word = ns.Trim(type(text) == "string" and not Secret(text) and text or ""):lower()
    local days = tonumber(word:match("^(%d+)"))
    if days and days >= 1 and days <= 60 then
        ns.db.goldStaleDays, ns.db.goldStaleHide = floor(days), true
        ns:Print("Gold ideas from prices older than %d days are left out.", floor(days))
    elseif word == "on" then ns.db.goldStaleHide = true; ns:Print("Gold ideas from prices older than %d days are left out.", ns.GoldStaleDays())
    elseif word == "off" then ns.db.goldStaleHide = false; ns:Print("Gold ideas are suggested from prices of any age again.")
    elseif word ~= "" then ns:Print("A number of days from 1 to 60, or on, or off."); return false end
    if word ~= "" and ns.GoldRefresh then pcall(ns.GoldRefresh, ns) end
    local counts, n = ns.PriceAgeCounts(ns.PriceItems and ns.PriceItems() or {}, Today())
    local lines = {}
    local house = ns.PriceHouse and ns.PriceHouse() or nil
    if ns.PriceFreshText then lines[1] = { left = ns.PriceFreshText(house, time()), tone = "@accent", wrap = true } end
    for i, b in ipairs(ns.PRICE_AGE_BUCKETS) do
        lines[#lines + 1] = { left = format(ns:Tr("Prices seen %s"), ns:Tr(b[2])), right = tostring(counts[i]), indent = 14, tone = (i == 4 and counts[i] > 0) and "bad" or nil }
    end
    lines[#lines + 1] = { left = format(ns:Tr("%d items priced at this auction house."), n), tone = "faint" }
    lines[#lines + 1] = { left = ns.db.goldStaleHide == true and format(ns:Tr("Gold ideas from prices older than %d days are left out."), ns.GoldStaleDays())
        or ns:Tr("Gold ideas are suggested from prices of any age (/fgui priceage 7 leaves out older ones)."), tone = "dim", wrap = true }
    return ns:ShowList("PriceAge16", "How old my prices are", lines, "Scan prices at the auction house to bring them up to date.", 420, 280)
end

------------------------------------------------------------------------------------------
-- 13: what's in every bank worth (Storage.lua's ns.root.inventory.chars[char].bank)
------------------------------------------------------------------------------------------
-- chars = inventory.chars; value(id) -> copper each; hint(id) -> "sell"|"hold"|"vendor"|nil.
-- Returns { { key, total, at, items = { { id, link, count, each, worth, hint } } } }, the richest bank first, and
-- the total of every bank.
function ns.BankWorthRows(chars, value, hint)
    local out, all = {}, 0
    for key, c in pairs(type(chars) == "table" and chars or {}) do
        local bank = type(c) == "table" and type(c.bank) == "table" and c.bank or nil
        if type(key) == "string" and bank then
            local by = {}
            for _, slot in ipairs(bank) do
                local link = type(slot) == "table" and slot[1]
                local id = ItemId(link)
                local count = type(slot) == "table" and Num(slot[2]) or 1
                if id then
                    local e = by[id]
                    if not e then e = { id = id, link = Str(link), count = 0 }; by[id] = e end
                    e.count = e.count + max(1, count or 1)
                end
            end
            local row = { key = key, total = 0, at = Num(c.bankTime), items = {} }
            for id, e in pairs(by) do
                e.each = Num(value and value(id)) or 0
                e.worth = e.each * e.count
                e.hint = hint and hint(id) or nil
                if e.worth > 0 then row.items[#row.items + 1] = e; row.total = row.total + e.worth end
            end
            Sorted(row.items, function(a, b) if a.worth ~= b.worth then return a.worth > b.worth end return a.id < b.id end)
            if #row.items > 0 then out[#out + 1] = row; all = all + row.total end
        end
    end
    return Sorted(out, function(a, b) if a.total ~= b.total then return a.total > b.total end return a.key < b.key end), all
end
local HINT_WORDS = { sell = "Sell now", hold = "Hold", vendor = "Vendor it" }
ns.BANK_WORTH_SHOWN = 12
function ns:ShowBankWorth16()
    local root = Root() or {}
    local inv = type(root.inventory) == "table" and root.inventory or {}
    local rows, all = ns.BankWorthRows(inv.chars, function(id) return ns.GoldItemValue and (ns.GoldItemValue(id)) or 0 end,
        function(id) return ns.SellHintFor and (ns.SellHintFor(id)) or nil end)
    local lines = {}
    if #rows > 0 then lines[1] = { left = ns:Tr("Every bank together"), right = Coins(all), tone = "@accent" } end
    for _, r in ipairs(rows) do
        lines[#lines + 1] = { left = "" }
        lines[#lines + 1] = { left = Short(r.key), right = Coins(r.total), tone = "@accent" }
        if r.at then lines[#lines + 1] = { left = format(ns:Tr("bank seen %s"), ns.Ago(time() - r.at)), tone = "faint", indent = 14 } end
        for i, e in ipairs(r.items) do
            if i > ns.BANK_WORTH_SHOWN then lines[#lines + 1] = { left = format(ns:Tr("and %d more"), #r.items - ns.BANK_WORTH_SHOWN), tone = "faint", indent = 14 }; break end
            local word = e.hint and ns:Tr(HINT_WORDS[e.hint]) or nil
            if word then word = (e.hint == "sell" and Good(word)) or (e.hint == "hold" and ns:SignalHex("warn") .. word .. "|r") or Dim(word) end
            lines[#lines + 1] = { left = format("%s x%d", e.link or ItemName(e.id), e.count), right = (word and (word .. "  ") or "") .. Coins(e.worth), indent = 14 }
        end
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("No bank noted yet: open the bank once on each character (Storage on)."), tone = "dim", wrap = true } end
    return ns:ShowList("BankWorth16", "What's in my banks worth", lines,
        "From each bank as you last saw it, at this auction house's prices or a vendor's. The hints are advice: selling is yours to do.", 520, 460)
end

------------------------------------------------------------------------------------------
-- 15: farm spot notes (Analytics' farmZones by zone name, gathering's goldGather by map, notes in goldSpotNotes)
------------------------------------------------------------------------------------------
-- farm = root.farmZones { [zone] = { { secs, gold, value } } }; gather = root.goldGather { [map] = { secs, items } };
-- notes = { [zone] = text }; name(map) -> zone name; worth(id) -> copper each.
-- Returns { { zone, perHour, secs, times, kind ("farm"|"gather"|"both"), note } }, the best an hour first.
function ns.FarmSpotRows(farm, gather, notes, name, worth)
    local by = {}
    local function Spot(zone)
        local e = by[zone]
        if not e then e = { zone = zone, made = 0, secs = 0, times = 0 }; by[zone] = e end
        return e
    end
    for zone, list in pairs(type(farm) == "table" and farm or {}) do
        if Str(zone) and type(list) == "table" then
            local e = Spot(zone)
            for _, r in ipairs(list) do
                if type(r) == "table" then
                    e.secs = e.secs + (Num(r.secs) or 0)
                    e.made = e.made + (Num(r.gold) or 0) + (Num(r.value) or 0)
                    e.times = e.times + 1
                end
            end
            e.farm = true
        end
    end
    for map, g in pairs(type(gather) == "table" and gather or {}) do
        local zone = Num(map) and name and name(map)
        if Str(zone) and type(g) == "table" and (Num(g.secs) or 0) > 0 then
            local e = Spot(zone)
            e.secs = e.secs + g.secs
            for id, n in pairs(type(g.items) == "table" and g.items or {}) do
                if Num(id) and Num(n) then e.made = e.made + (Num(worth and worth(id)) or 0) * n end
            end
            e.times = e.times + 1
            e.gather = true
        end
    end
    for zone in pairs(type(notes) == "table" and notes or {}) do if Str(zone) then Spot(zone) end end
    local out = {}
    for zone, e in pairs(by) do
        e.perHour = e.secs >= 60 and e.made / e.secs * 3600 or 0
        e.kind = (e.farm and e.gather) and "both" or e.gather and "gather" or e.farm and "farm" or nil
        e.note = type(notes) == "table" and Str(notes[zone]) or nil
        if e.secs >= 60 or e.note then out[#out + 1] = e end
    end
    return Sorted(out, function(a, b) if a.perHour ~= b.perHour then return a.perHour > b.perHour end return a.zone < b.zone end)
end
local function MapName(map)
    local ok, info = pcall(function() return C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(map) end)
    return ok and type(info) == "table" and Str(info.name) or nil
end
local function HereZone()
    local ok, z = pcall(GetRealZoneText)
    return ok and Str(z) or nil
end
local KIND_WORDS = { farm = "farming", gather = "gathering", both = "farming and gathering" }
function ns:ShowFarmSpots16(text)
    text = ns.Trim(type(text) == "string" and not Secret(text) and text or "")
    local root = Root()
    local word, rest = text:match("^(%S+)%s*(.*)$")
    word = word and word:lower()
    if word == "note" or word == "clear" then
        local zone = HereZone()
        if not (zone and root) then ns:Print("Your zone can't be read here."); return false end
        root.goldSpotNotes = type(root.goldSpotNotes) == "table" and root.goldSpotNotes or {}
        if word == "clear" or rest == "" then root.goldSpotNotes[zone] = nil; ns:Print("Note for %s removed.", zone)
        else root.goldSpotNotes[zone] = rest:gsub("[|\r\n]", " "):sub(1, 200); ns:Print("Note kept for %s.", zone) end
    end
    root = root or {}
    local rows = ns.FarmSpotRows(root.farmZones, root.goldGather, root.goldSpotNotes, MapName,
        function(id) return ns.GoldItemValue and (ns.GoldItemValue(id)) or 0 end)
    local lines = {}
    for i, r in ipairs(rows) do
        if i > 25 then break end
        local right = r.secs >= 60 and format(ns:Tr("%s an hour"), Coins(r.perHour)) or Dim(ns:Tr("no time noted"))
        lines[#lines + 1] = { left = r.zone, right = right, tone = i == 1 and r.secs >= 60 and "good" or nil }
        if r.secs >= 60 then
            lines[#lines + 1] = { left = format(ns:Tr("%s of %s"), ns.TimeLeft(r.secs), ns:Tr(KIND_WORDS[r.kind] or "farming")), tone = "dim", indent = 14 }
        end
        if r.note then lines[#lines + 1] = { left = r.note, tone = "@accent", indent = 14, wrap = true } end
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("No farming spots yet: /fgui farm starts a session, and gathering is noted as you gather."), tone = "dim", wrap = true } end
    return ns:ShowList("FarmSpots16", "Farming spots", lines,
        "Gold an hour from your farming sessions and gathering. /fgui farmspots note <text> keeps a note on the zone you stand in.", 480, 420)
end

------------------------------------------------------------------------------------------
-- 16: what a recipe's materials cost (GoldCraft.lua's ns.root.goldChars[char].recipes)
------------------------------------------------------------------------------------------
-- The cheapest place for one of an item: a vendor you have seen sell it, or the auction house's usual price. copper, "vendor"|"ah".
function ns.GoldCheapest(id, vendorBuy, entry)
    local v = Num(vendorBuy)
    local ah
    if type(entry) == "table" then ah = Num(ns.AuctionUsual and ns.AuctionUsual(entry)) or Num(entry.price) end
    if v and v > 0 and (not ah or v <= ah) then return v, "vendor" end
    if ah and ah > 0 then return ah, "ah" end
    return nil
end
-- recipe = { name, out, nMin, nMax, reagents = { { id, need } } }; cost(id) -> copper|nil; worth(id) -> copper.
-- Returns { name, cost, worth, gain, missing (materials with no price) } or nil.
function ns.CraftCostRow(recipe, cost, worth)
    if type(recipe) ~= "table" or not Str(recipe.name) then return nil end
    local total, missing = 0, 0
    for _, r in ipairs(type(recipe.reagents) == "table" and recipe.reagents or {}) do
        local id, need = type(r) == "table" and Num(r.id or r[1]), type(r) == "table" and Num(r.need or r[2]) or 1
        local each = id and cost(id)
        if each then total = total + each * (need or 1) else missing = missing + 1 end
    end
    local made = ((Num(recipe.nMin) or 1) + (Num(recipe.nMax) or Num(recipe.nMin) or 1)) / 2
    local out = Num(recipe.out)
    local value = out and (Num(worth(out)) or 0) * made or 0
    return { name = recipe.name, cost = total, worth = value, gain = value - total, missing = missing, prof = Str(recipe.prof) }
end
local function CostOf(id)
    local buy = ns.GoldVendorBuy and ns.GoldVendorBuy(id) or nil
    return ns.GoldCheapest(id, buy, ns.PriceEntry and ns.PriceEntry(id) or nil)
end
local function WorthOf(id) return ns.GoldItemValue and (ns.GoldItemValue(id)) or 0 end
function ns.CraftCostRows(recipes, want)
    local out = {}
    want = type(want) == "string" and want:lower() or ""
    for _, r in pairs(type(recipes) == "table" and recipes or {}) do
        if type(r) == "table" and Str(r.name) and (want == "" or r.name:lower():find(want, 1, true)) then
            local row = ns.CraftCostRow(r, CostOf, WorthOf)
            if row and (row.cost > 0 or row.worth > 0) then out[#out + 1] = row end
        end
    end
    return Sorted(out, function(a, b) if a.gain ~= b.gain then return a.gain > b.gain end return a.name < b.name end)
end
local function MyRecipes()
    local rec = CharRec(false)
    return rec and rec.recipes or nil
end
function ns:ShowCraftCost16(text)
    local want = ns.Trim(type(text) == "string" and not Secret(text) and text or "")
    local rows = ns.CraftCostRows(MyRecipes(), want)
    local lines = {}
    for i, r in ipairs(rows) do
        if i > 40 then lines[#lines + 1] = { left = format(ns:Tr("and %d more"), #rows - 40), tone = "faint" }; break end
        local gain = r.gain >= 0 and Good("+" .. Coins(r.gain)) or Bad("-" .. Coins(-r.gain))
        lines[#lines + 1] = { left = r.name, right = gain }
        local sub = format(ns:Tr("materials %s, sells for %s"), Coins(r.cost), Coins(r.worth))
        if r.missing > 0 then sub = sub .. "  " .. format(ns:Tr("(%d with no price)"), r.missing) end
        lines[#lines + 1] = { left = sub, tone = "dim", indent = 14 }
    end
    if #lines == 0 then lines[1] = { left = ns:Tr(want == "" and "No recipes noted yet: open each profession's window once." or "No recipe of yours has that name."), tone = "dim", wrap = true } end
    return ns:ShowList("CraftCost16", "Materials against what it sells for", lines,
        "Each material at its cheapest: a vendor you have seen, or its usual auction price. Check before you craft; crafting is yours to do.", 480, 420)
end
-- One line for a profession window that opened (ns.db.goldReagentCheck): how many of its recipes lose gold.
function ns.CraftCostLine16()
    local rows = ns.CraftCostRows(MyRecipes(), "")
    local losing = 0
    for _, r in ipairs(rows) do if r.gain < 0 and r.missing == 0 and r.worth > 0 then losing = losing + 1 end end
    if losing == 0 then return nil end
    return format(ns:Tr("%d of your recipes cost more in materials than they sell for: /fgui craftcost lists them."), losing)
end

------------------------------------------------------------------------------------------
-- 17: market timing: the weekdays prices ran highest, from your own scans (the daily lows of Prices.lua)
------------------------------------------------------------------------------------------
-- The weekday of a yyyymmdd day: 1 Sunday .. 7 Saturday (by the calendar's own rule, no clock needed).
function ns.Weekday(day)
    day = tonumber(day)
    if not day then return nil end
    local y, m, d = floor(day / 10000), floor(day / 100) % 100, day % 100
    if m < 3 then m, y = m + 12, y - 1 end
    local k, j = y % 100, floor(y / 100)
    local h = (d + floor(13 * (m + 1) / 5) + k + floor(k / 4) + floor(j / 4) + 5 * j) % 7   -- (0 Saturday, 1 Sunday...)
    return (h + 6) % 7 + 1
end
-- items = a house's items { [id] = { hist = { [day] = low }, old = ... } }. For each item with at least four days,
-- each day's low against that item's own middle price; then by weekday the average of those ratios.
-- Returns { [1..7] = { ratio, n } }, and how many items counted.
function ns.MarketTiming(items)
    local sum, cnt, used = {}, {}, 0
    for _, e in pairs(type(items) == "table" and items or {}) do
        if type(e) == "table" then
            local pts = {}
            for _, t in ipairs({ e.hist, e.old }) do
                for d, p in pairs(type(t) == "table" and t or {}) do
                    if Num(d) and Num(p) and p > 0 and not (t == e.old and type(e.hist) == "table" and e.hist[d]) then pts[#pts + 1] = { d = d, p = p } end
                end
            end
            if #pts >= 4 then
                local ps = {}
                for _, q in ipairs(pts) do ps[#ps + 1] = q.p end
                table.sort(ps)
                local mid = ps[floor((#ps + 1) / 2)]
                if mid and mid > 0 then
                    used = used + 1
                    for _, q in ipairs(pts) do
                        local w = ns.Weekday(q.d)
                        if w then sum[w] = (sum[w] or 0) + q.p / mid; cnt[w] = (cnt[w] or 0) + 1 end
                    end
                end
            end
        end
    end
    local out = {}
    for w = 1, 7 do if cnt[w] then out[w] = { ratio = sum[w] / cnt[w], n = cnt[w] } end end
    return out, used
end
ns.WEEKDAY_NAMES = { "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" }
function ns:ShowMarketTiming16()
    local items = ns.PriceItems and ns.PriceItems() or {}
    local by, used = ns.MarketTiming(items)
    local order = {}
    for w = 1, 7 do if by[w] then order[#order + 1] = w end end
    table.sort(order, function(a, b) return by[a].ratio > by[b].ratio end)
    local lines = {}
    if used > 0 and #order >= 2 then
        lines[1] = { left = format(ns:Tr("Best day to sell: %s. Best day to buy: %s."), ns:Tr(ns.WEEKDAY_NAMES[order[1]]), ns:Tr(ns.WEEKDAY_NAMES[order[#order]])), tone = "@accent", wrap = true }
        for _, w in ipairs(order) do
            local pct = floor((by[w].ratio - 1) * 100 + 0.5)
            local word = pct > 0 and Good(format("+%d%%", pct)) or pct < 0 and Bad(format("%d%%", pct)) or "0%"
            lines[#lines + 1] = { left = ns:Tr(ns.WEEKDAY_NAMES[w]), right = word .. "  " .. Dim(format(ns:Tr("%d prices"), by[w].n)), indent = 14 }
        end
        lines[#lines + 1] = { left = format(ns:Tr("From %d items you have seen on four days or more."), used), tone = "faint", wrap = true }
    else
        lines[1] = { left = ns:Tr("Not enough prices yet: scan the auction house on different days of the week."), tone = "dim", wrap = true }
    end
    return ns:ShowList("MarketTiming16", "Prices by weekday", lines,
        "How each day's lowest prices compare with each item's usual price, at this auction house. A few percent is noise.", 420, 330)
end

------------------------------------------------------------------------------------------
-- 19: vendor finds: limited supply (GoldRecorders.lua's goldVendor.items[id].limited)
------------------------------------------------------------------------------------------
-- store = goldVendor.items; entry(id) -> price entry; today. Returns { { id, name, buy, usual, gain, count, at, day } },
-- the biggest gain for the whole stock first. Only items a merchant had in limited supply, a usual auction price
-- from three days or more, and at least 30% and 1 silver above what the vendor asks after the auction house's cut.
function ns.VendorFindRows(store, entry, today)
    local out = {}
    today = tonumber(today) or Today()
    for id, v in pairs(type(store) == "table" and store or {}) do
        if Num(id) and type(v) == "table" and Num(v.limited) and v.limited > 0 and Num(v.buy) and v.buy > 0
            and Num(v.day) and Days(v.day, today) <= 60 then
            local e = entry(id)
            local usual, n = nil, 0
            if type(e) == "table" and ns.AuctionUsual then usual, n = ns.AuctionUsual(e) end
            usual = Num(usual)
            if usual and (n or 0) >= 3 then
                local gain = floor(usual * 0.95) - v.buy
                if gain >= 100 and usual >= v.buy * 1.3 then
                    out[#out + 1] = { id = id, name = Str(v.name), buy = v.buy, usual = usual, gain = gain, count = v.limited,
                        at = type(v.at) == "table" and v.at or nil, day = v.day }
                end
            end
        end
    end
    return Sorted(out, function(a, b)
        local x, y = a.gain * a.count, b.gain * b.count
        if x ~= y then return x > y end
        return a.id < b.id
    end)
end
function ns:ShowVendorFinds16()
    local root = Root() or {}
    local store = type(root.goldVendor) == "table" and root.goldVendor.items or nil
    local rows = ns.VendorFindRows(store, function(id) return ns.PriceEntry and ns.PriceEntry(id) or nil end, Today())
    local lines = {}
    for i, r in ipairs(rows) do
        if i > 25 then break end
        local who = r.at and Str(r.at.name)
        local where = r.at and Num(r.at.map) and MapName(r.at.map)
        lines[#lines + 1] = { left = format("%s x%d", r.name or ItemName(r.id), r.count), right = Good("+" .. Coins(r.gain * r.count)),
            click = (r.at and Num(r.at.map) and Num(r.at.x) and ns.SetWaypoint) and function()
                pcall(ns.SetWaypoint, ns, r.at.x, r.at.y, who or r.name or "", r.at.map, true)
            end or nil }
        lines[#lines + 1] = { left = format(ns:Tr("vendor asks %s, usually sells for %s"), Coins(r.buy), Coins(r.usual)), tone = "dim", indent = 14 }
        if who or where then lines[#lines + 1] = { left = (who or "?") .. (where and (", " .. where) or "") .. "  " .. Dim(ns.AuctionSeenText and ns.AuctionSeenText({ price = 1, day = r.day }, Today()) or ""), tone = "faint", indent = 14 } end
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("No limited-supply find yet: they are noted as you open merchants, and priced by your scans."), tone = "dim", wrap = true } end
    return ns:ShowList("VendorFinds16", "Vendor finds", lines,
        "Items merchants sell in limited supply that the auction house pays more for. They come back over time. Buying is yours to do.", 480, 420)
end

ns.FolderFileDone("gold", "Gold16.lua")
