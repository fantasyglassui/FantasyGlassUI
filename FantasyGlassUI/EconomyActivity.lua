local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (14.5) Gold and the economy, group C, more:
--   Gold an hour by activity: questing, farming, gathering, crafting and dungeons, each with its time (68)
--   A weekly gold goal, with its progress as a gem under the minimap (Starcut's status gems) (69)
--   What repairs will cost before a dungeon: your gear now, and what a run usually wears off (73)
-- They only watch: nothing is bought, sold or repaired here.
------------------------------------------------------------------------------------------
local floor, max, min, huge = math.floor, math.max, math.min, math.huge

local function Num(v)
    if Secret(v) or type(v) ~= "number" or v ~= v or v == huge or v == -huge then return nil end
    return v
end
local function Ask(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c = pcall(fn, ...)
    if not ok or Secret(a) then return nil end
    return a, b, c
end
local function Root() return type(ns.root) == "table" and ns.root or nil end
local function Clock() return Num((Ask(GetTime))) or 0 end
local function Money() return Num((Ask(GetMoney))) end
local function Week() return ns.WeekNumber and ns.WeekNumber() or 0 end
local function Gold(c) return ns:Coins(floor(max(0, c or 0) / 100) * 100) end       -- (gold and silver)

------------------------------------------------------------------------------------------
-- Gold an hour by activity (68). The activity is the latest sign of one within ACT_SECONDS (a dungeon while you
-- are in one): a quest taken, done or moved on; a gathering cast; a craft; a loot window that is not a gathering.
-- Time counts to it while it lasts; gold you are given (not at a vendor, the auction house, the mail, a trade or
-- a bank) and what you loot (valued as you loot it) count to it, a quest's reward to questing, and a craft its
-- product's worth less its materials'. Sales later are not counted again.
--   ns.root.goldActivity[charKey] = { [week] = { [act] = { secs, gold, items } } }   (ACT_WEEKS weeks kept)
------------------------------------------------------------------------------------------
ns.ACTIVITIES = { "quest", "farm", "gather", "craft", "dungeon" }
ns.ACTIVITY_NAMES = { quest = "Questing", farm = "Farming", gather = "Gathering", craft = "Crafting", dungeon = "Dungeons" }
local ACT_SECONDS, ACT_WEEKS = 180, 8
-- Which activity is on: signs = { [act] = GetTime of its latest sign }, `inside` = in a dungeon or raid.
function ns.ActivityNow(signs, now, inside)
    if inside then return "dungeon" end
    local best, at
    for _, act in ipairs(ns.ACTIVITIES) do
        local t = type(signs) == "table" and Num(signs[act])
        if t and now >= t and now - t <= ACT_SECONDS and (not at or t > at) then best, at = act, t end
    end
    return best
end
-- Add to an activity's week: store = { [week] = { [act] = { secs, gold, items } } }. Keeps ACT_WEEKS weeks.
function ns.ActivityAdd(store, week, act, secs, gold, items)
    if type(store) ~= "table" or not Num(week) or not ns.ACTIVITY_NAMES[act] then return false end
    local w = store[week]
    if type(w) ~= "table" then
        w = {}
        store[week] = w
        local keys = {}
        for k in pairs(store) do if Num(k) then keys[#keys + 1] = k end end
        table.sort(keys)
        for i = 1, #keys - ACT_WEEKS do store[keys[i]] = nil end
    end
    local a = w[act]
    if type(a) ~= "table" then a = { secs = 0, gold = 0, items = 0 }; w[act] = a end
    a.secs = (Num(a.secs) or 0) + (Num(secs) or 0)
    a.gold = (Num(a.gold) or 0) + (Num(gold) or 0)
    a.items = (Num(a.items) or 0) + (Num(items) or 0)
    return true
end
-- Each activity over the weeks from `from` to `to`: { { act, secs, gold, items, perHour } } best an hour first.
function ns.ActivityTotals(store, from, to)
    local by = {}
    for week, w in pairs(type(store) == "table" and store or {}) do
        if Num(week) and week >= from and week <= to and type(w) == "table" then
            for act, a in pairs(w) do
                if ns.ACTIVITY_NAMES[act] and type(a) == "table" then
                    local t = by[act] or { act = act, secs = 0, gold = 0, items = 0 }
                    by[act] = t
                    t.secs, t.gold, t.items = t.secs + (Num(a.secs) or 0), t.gold + (Num(a.gold) or 0), t.items + (Num(a.items) or 0)
                end
            end
        end
    end
    local list = {}
    for _, t in pairs(by) do
        t.perHour = (t.secs >= 60) and floor((t.gold + t.items) * 3600 / t.secs) or nil
        list[#list + 1] = t
    end
    table.sort(list, function(a, b)
        local x, y = a.perHour or -1, b.perHour or -1
        if x ~= y then return x > y end
        return a.act < b.act
    end)
    return list
end
function ns.ActivityStore(create, key)
    local root = Root()
    if not root then return nil end
    if type(root.goldActivity) ~= "table" then
        if not create then return nil end
        root.goldActivity = {}
    end
    key = key or ns:CharKey()
    if type(root.goldActivity[key]) ~= "table" then
        if not create then return nil end
        root.goldActivity[key] = {}
    end
    return root.goldActivity[key]
end
-- /fgui farm activities: this week, and the last four, by activity.
function ns.ActivityLines(store, week)
    local lines = {}
    local function Block(title, list)
        lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr(title) .. "|r" }
        if #list == 0 then lines[#lines + 1] = { left = ns:ToneHex("dim") .. ns:Tr("Nothing yet.") .. "|r" } end
        for _, t in ipairs(list) do
            local hour = t.perHour and format(ns:Tr("%s an hour"), Gold(t.perHour)) or "—"
            lines[#lines + 1] = { left = ns:Tr(ns.ACTIVITY_NAMES[t.act]) .. "  " .. ns:ToneHex("dim") .. ns.Clock(t.secs) .. "|r",
                right = hour .. "  " .. ns:ToneHex("dim") .. format(ns:Tr("%s gold, %s in items"), Gold(t.gold), Gold(t.items)) .. "|r" }
        end
    end
    Block("This week", ns.ActivityTotals(store, week, week))
    lines[#lines + 1] = { left = " " }
    Block("The last four weeks", ns.ActivityTotals(store, week - 3, week))
    return lines
end
function ns:ShowActivities()
    local lines = ns.ActivityLines(ns.ActivityStore(false) or {}, Week())
    if not (type(ns.db) == "table" and ns.db.goldActivity) then
        table.insert(lines, 1, { left = ns:Tr("Gold by activity is switched off: see Bags and items › Gold and farming."), tone = "dim" })
    end
    return ns:ShowList("GoldActivities", "Gold an hour by activity", lines,
        "Time counts while you quest, farm, gather, craft or run a dungeon; loot at what it was worth when you looted it.", 520, 360)
end

ns:NewModule("goldActivity", function()
    local signs, last, lastMoney, open = {}, Clock(), Money(), {}
    local questAt, gatherAt = -100, -100
    local function Inside()
        local inside, kind = Ask(IsInInstance)
        return ns.Yes(inside) and (ns.Is(kind, "party") or ns.Is(kind, "raid"))
    end
    local function Add(act, secs, gold, items)
        if act then ns.ActivityAdd(ns.ActivityStore(true), Week(), act, secs, gold, items) end
    end
    local function Tick()                                           -- (time to the activity on since the last look)
        local now = Clock()
        local gap = now - last
        last = now
        if gap <= 0 or gap > 60 then return end                     -- (a loading screen or a long stop: not counted)
        Add(ns.ActivityNow(signs, now, Inside()), gap, 0, 0)
    end
    local function Sign(act) Tick(); signs[act] = Clock() end
    local function LootValue()
        local n = Num((Ask(GetNumLootItems))) or 0
        local sum = 0
        for slot = 1, min(n, 20) do
            local link = Ask(GetLootSlotLink, slot)
            local id = type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
            local _, _, qty = Ask(GetLootSlotInfo, slot)
            qty = Num(qty)
            if id and qty and qty > 0 and ns.GoldItemValue then sum = sum + (Num((ns.GoldItemValue(id))) or 0) * qty end
        end
        return sum
    end
    -- a craft: the recipe you know by its spell, its product's worth less its materials'
    local function CraftValue(spellID)
        local root = Root()
        local rec = root and type(root.goldChars) == "table" and root.goldChars[ns:CharKey()]
        rec = type(rec) == "table" and type(rec.recipes) == "table" and rec.recipes[spellID]
        if type(rec) ~= "table" or not ns.GoldItemValue then return nil end
        local made = ((Num(rec.nMin) or 1) + (Num(rec.nMax) or Num(rec.nMin) or 1)) / 2
        local v = (Num((ns.GoldItemValue(rec.out))) or 0) * made
        for _, r in ipairs(type(rec.reagents) == "table" and rec.reagents or {}) do
            v = v - (Num((ns.GoldItemValue(r.id))) or 0) * (Num(r.need) or 0)
        end
        return floor(v)
    end
    local OPEN = { MERCHANT_SHOW = "merchant", AUCTION_HOUSE_SHOW = "auction", MAIL_SHOW = "mail", TRADE_SHOW = "trade", BANKFRAME_OPENED = "bank", GUILDBANKFRAME_OPENED = "bank" }
    local CLOSE = { MERCHANT_CLOSED = "merchant", AUCTION_HOUSE_CLOSED = "auction", MAIL_CLOSED = "mail", TRADE_CLOSED = "trade", BANKFRAME_CLOSED = "bank", GUILDBANKFRAME_CLOSED = "bank" }
    ns.activityTest = { signs = signs, Add = Add, Now = function() return ns.ActivityNow(signs, Clock(), Inside()) end }
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_MONEY", "QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_WATCH_UPDATE", "LOOT_OPENED", "PLAYER_ENTERING_WORLD" }) do pcall(ev.RegisterEvent, ev, e) end
    for e in pairs(OPEN) do pcall(ev.RegisterEvent, ev, e) end
    for e in pairs(CLOSE) do pcall(ev.RegisterEvent, ev, e) end
    do
        local ok = type(ev.RegisterUnitEvent) == "function" and pcall(ev.RegisterUnitEvent, ev, "UNIT_SPELLCAST_SUCCEEDED", "player")
        if not ok then pcall(ev.RegisterEvent, ev, "UNIT_SPELLCAST_SUCCEEDED") end
    end
    ev:SetScript("OnEvent", ns:Guard("Gold by activity", function(_, event, a1, _, a3)
        if not ns.db.goldActivity then return end
        if OPEN[event] then open[OPEN[event]] = true; return end
        if CLOSE[event] then open[CLOSE[event]] = nil; return end
        if event == "PLAYER_ENTERING_WORLD" then Tick(); lastMoney = Money(); return end
        if event == "QUEST_ACCEPTED" or event == "QUEST_WATCH_UPDATE" then Sign("quest")
        elseif event == "QUEST_TURNED_IN" then Sign("quest"); questAt = Clock()
        elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
            if Secret(a1) or a1 ~= "player" or not Num(a3) then return end
            if type(ns.PlannerGatherSkill) == "function" and ns.PlannerGatherSkill(a3) then Sign("gather"); gatherAt = Clock(); return end
            local v = CraftValue(a3)
            if v then Sign("craft"); Add("craft", 0, 0, v) end
        elseif event == "LOOT_OPENED" then
            local gathering = Clock() - gatherAt <= 5
            if not gathering and not Inside() then Sign("farm") else Tick() end
            local v = LootValue()
            if v > 0 then Add(gathering and "gather" or ns.ActivityNow(signs, Clock(), Inside()), 0, 0, v) end
        elseif event == "PLAYER_MONEY" then
            local m = Money()
            local was = lastMoney
            lastMoney = m
            if not (m and was) or m <= was or next(open) then return end
            Tick()
            local act = (Clock() - questAt <= 2) and "quest" or ns.ActivityNow(signs, Clock(), Inside())
            Add(act, 0, m - was, 0)
        end
    end))
    ns:Every(5, "Gold by activity", function() if ns.db.goldActivity then Tick() end end)
end)

------------------------------------------------------------------------------------------
-- A weekly gold goal (69): ns.root.goldWeek = { goal = copper, week, start = { [charKey] = gold at the week's first
-- login } }. Progress is what each character that played this week has now (Storage's record for the others) less
-- what it had then; gold mailed between your own characters nets out. /fgui goldweek 500 sets it, off clears it.
------------------------------------------------------------------------------------------
-- made, goal, fraction (0-1) for these records; chars = Storage's characters, live = this one's gold now.
function ns.GoldWeekProgress(rec, week, chars, me, live)
    if type(rec) ~= "table" or not Num(rec.goal) or rec.goal <= 0 then return nil end
    if rec.week ~= week or type(rec.start) ~= "table" then return 0, rec.goal, 0 end
    local made = 0
    for key, start in pairs(rec.start) do
        local now = (key == me and Num(live)) or (type(chars) == "table" and type(chars[key]) == "table" and Num(chars[key].money)) or nil
        if now and Num(start) then made = made + (now - start) end
    end
    return made, rec.goal, max(0, min(1, made / rec.goal))
end
-- A new week starts afresh; this character's starting gold is noted once a week. True when something changed.
function ns.GoldWeekNote(rec, week, me, money)
    if type(rec) ~= "table" or not Num(money) then return false end
    local changed = false
    if rec.week ~= week or type(rec.start) ~= "table" then rec.week, rec.start, changed = week, {}, true end
    if rec.start[me] == nil then rec.start[me] = money; changed = true end
    return changed
end
local function WeekRecord(create)
    local root = Root()
    if not root then return nil end
    if type(root.goldWeek) ~= "table" then
        if not create then return nil end
        root.goldWeek = {}
    end
    return root.goldWeek
end
function ns.GoldWeekNow()
    local rec = WeekRecord(false)
    if not rec then return nil end
    local inv = Root().inventory
    local live = Money()
    if live then ns.GoldWeekNote(rec, Week(), ns:CharKey(), live) end
    return ns.GoldWeekProgress(rec, Week(), type(inv) == "table" and inv.chars or nil, ns:CharKey(), live)
end
function ns:GoldWeekCommand(text)
    local t = ns.Trim(text or ""):lower()
    if t == "off" or t == "0" or t == "clear" then
        local rec = WeekRecord(false)
        if rec then rec.goal = nil end
        ns:Print("Weekly gold goal cleared.")
        if ns.GoldWeekGem then pcall(ns.GoldWeekGem) end
        return true
    end
    local gold = tonumber((t:gsub("g$", "")))
    if gold and gold > 0 then
        local rec = WeekRecord(true)
        rec.goal = floor(gold) * 10000
        local live = Money()
        if live then ns.GoldWeekNote(rec, Week(), ns:CharKey(), live) end
        ns:Print(format(ns:Tr("Weekly gold goal: %s. Its gem sits under the minimap with Starcut's status gems."), ns:Coins(rec.goal)))
        if ns.GoldWeekGem then pcall(ns.GoldWeekGem) end
        return true
    end
    local made, goal, frac = ns.GoldWeekNow()
    if not made then ns:Print("No weekly gold goal. /fgui goldweek 500 sets one of 500 gold."); return false end
    ns:Print(format(ns:Tr("This week: %s of %s (%d%%)."), Gold(made), ns:Coins(goal), floor(frac * 100 + 0.5)))
    return true
end
-- The gem: a fourth beside Starcut's status gems under the minimap, filled as the week's gold grows.
do
    local GEM = 13
    function ns.GoldWeekGem()
        local host = ns.statusGems
        if type(host) ~= "table" or not ns.StatusGemFrame or not ns.StatusGemShow then return nil end
        local made, goal, frac = ns.GoldWeekNow()
        local gem = rawget(host, "goldweek")
        if not made then
            if gem then gem:Hide(); if ns.StatusGemsWidth155 then ns.StatusGemsWidth155(host) else pcall(host.SetWidth, host, GEM * 3 + 8) end end     -- (15.5: the lockout gem too)
            return nil
        end
        if not gem then gem = ns.StatusGemFrame(host, 4, "goldweek") end
        gem:Show()
        if ns.StatusGemsWidth155 then ns.StatusGemsWidth155(host) else pcall(host.SetWidth, host, GEM * 4 + 12) end     -- (15.5: the lockout gem too)
        local r, g, b = 1, 0.82, 0.25
        if frac >= 1 then r, g, b = ns:Signal("good") end
        ns.StatusGemShow(gem, { fill = max(0.1, frac), color = { r, g, b } })
        gem.tip = format(ns:Tr("Weekly gold: %d%%"), floor(frac * 100 + 0.5))
        gem.tip2 = format(ns:Tr("%s of %s"), Gold(made), ns:Coins(goal))
        return frac
    end
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "PLAYER_MONEY")
    pcall(ev.RegisterEvent, ev, "PLAYER_ENTERING_WORLD")
    ev:SetScript("OnEvent", ns:Guard("Weekly gold", function()
        if WeekRecord(false) then pcall(ns.GoldWeekGem) end
    end))
    ns:Every(10, "Weekly gold gem", function() if WeekRecord(false) then pcall(ns.GoldWeekGem) end end)
end

------------------------------------------------------------------------------------------
-- Repairs before a dungeon (73). Learned as you play, per character (ns.root.goldChars[key].repairs):
--   rate   copper a point of durability costs to repair, read at a merchant who repairs (the game's own price)
--   runs   [instance] = { n, lost }: the durability points a run there wore off, and all = every run together
-- The forecast: what your gear needs now, and after one more run. When you join a group or the group finder
-- offers a place, one line says so if the run would leave your gear low; /fgui repair says it any time.
------------------------------------------------------------------------------------------
-- The durability points missing, and in all, over the equipped slots.
local function Points()
    local missing, total = 0, 0
    if type(GetInventoryItemDurability) ~= "function" then return nil end
    for slot = 1, 18 do
        local ok, cur, most = pcall(GetInventoryItemDurability, slot)
        cur, most = ok and Num(cur), ok and Num(most)
        if cur and most and most > 0 then missing, total = missing + (most - cur), total + most end
    end
    return missing, total
end
ns.RepairPoints = Points
local function Repairs(create)
    local root = Root()
    if not root then return nil end
    if type(root.goldChars) ~= "table" then
        if not create then return nil end
        root.goldChars = {}
    end
    local key = ns:CharKey()
    local c = root.goldChars[key]
    if type(c) ~= "table" then
        if not create then return nil end
        c = {}
        root.goldChars[key] = c
    end
    if type(c.repairs) ~= "table" then
        if not create then return nil end
        c.repairs = { runs = {} }
    end
    if type(c.repairs.runs) ~= "table" then c.repairs.runs = {} end
    return c.repairs
end
-- The forecast from these records: { now, run, after, pct (0-100 left after the run), lost (points a run wears) } or nil.
function ns.RepairForecast(rec, missing, total, place)
    if type(rec) ~= "table" or not Num(rec.rate) or not Num(missing) or not Num(total) or total <= 0 then return nil end
    local runs = type(rec.runs) == "table" and rec.runs or {}
    local r = (place and type(runs[place]) == "table" and Num(runs[place].n) and runs[place].n > 0) and runs[place] or runs.all
    local lost = (type(r) == "table" and Num(r.n) and r.n > 0 and Num(r.lost)) and (r.lost / r.n) or nil
    local out = { now = floor(missing * rec.rate + 0.5) }
    if lost then
        out.lost = lost
        out.run = floor(lost * rec.rate + 0.5)
        out.after = out.now + out.run
        out.pct = max(0, floor((total - missing - lost) * 100 / total + 0.5))
    end
    return out
end
-- Note a merchant's repair price (cost for `missing` points). True when kept.
function ns.RepairNoteRate(rec, cost, missing)
    if type(rec) ~= "table" or not Num(cost) or not Num(missing) or cost <= 0 or missing <= 0 then return false end
    local rate = cost / missing
    rec.rate = Num(rec.rate) and (rec.rate * 0.5 + rate * 0.5) or rate       -- (gear changes: the newer counts half)
    rec.day = ns.Today()
    return true
end
-- Note a run's wear (points lost between going in and coming out). True when kept.
function ns.RepairNoteRun(rec, place, lost)
    if type(rec) ~= "table" or not Num(lost) or lost < 0 then return false end
    for _, key in ipairs({ place or false, "all" }) do
        if key then
            local r = rec.runs[key]
            if type(r) ~= "table" then r = { n = 0, lost = 0 }; rec.runs[key] = r end
            if r.n >= 10 then r.lost, r.n = r.lost * 9 / 10, 9 end           -- (the last ten or so runs)
            r.n, r.lost = r.n + 1, r.lost + lost
        end
    end
    return true
end
function ns.RepairLines(f, place)
    local lines = {}
    if not f then
        lines[1] = { left = ns:Tr("Not known yet: visit a merchant who repairs once while your gear is worn."), tone = "dim", wrap = true }   -- (14.5 polish: two lines at Larger text)
        return lines
    end
    lines[#lines + 1] = { left = ns:Tr("Your gear needs now"), right = ns:Coins(f.now) }
    if f.run then
        lines[#lines + 1] = { left = place and format(ns:Tr("A run of %s wears"), place) or ns:Tr("A run usually wears"), right = ns:Coins(f.run) }
        lines[#lines + 1] = { left = ns:Tr("After one more run"), right = ns:Coins(f.after) .. "  " .. ns:ToneHex("dim") .. format(ns:Tr("(gear at about %d%%)"), f.pct) .. "|r" }
    else
        lines[#lines + 1] = { left = ns:ToneHex("dim") .. ns:Tr("What a run wears is learned after your first dungeon.") .. "|r", wrap = true }
    end
    return lines
end
function ns:ShowRepairForecast()
    local missing, total = Points()
    local f = ns.RepairForecast(Repairs(false), missing, total)
    local lines = ns.RepairLines(f)
    if ns.RepairWeekLinesNow15 then                                 -- (15.0) and what repairs cost week by week
        local ok, weeks = pcall(ns.RepairWeekLinesNow15, ns)
        for _, l in ipairs(ok and weeks or {}) do lines[#lines + 1] = l end
    end
    return ns:ShowList("RepairForecast", "Repairs before a dungeon", lines, "From what merchants charged you and what your runs wore off.", 420, math.min(400, math.max(200, 80 + #lines * 20)))
end

ns:NewModule("repairForecast", function()
    local inside                                                    -- { place, missing } while in a dungeon or raid
    local saidAt = -10000
    local function Place()
        local name, kind = Ask(GetInstanceInfo)
        if type(name) ~= "string" or not (ns.Is(kind, "party") or ns.Is(kind, "raid")) then return nil end
        return name
    end
    local function Say()
        if Clock() - saidAt < 1200 then return end
        local missing, total = Points()
        local f = ns.RepairForecast(Repairs(false), missing, total)
        if not (f and f.run and f.pct < 50) then return end         -- (only when the run would leave your gear low)
        saidAt = Clock()
        ns:Print(format(ns:Tr("Before the run: repairs cost about %s now, about %s after a run (gear near %d%%). /fgui repair"), ns:Coins(f.now), ns:Coins(f.after), f.pct))
    end
    ns.repairTest = { Say = Say }
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "MERCHANT_SHOW", "PLAYER_ENTERING_WORLD", "GROUP_JOINED", "LFG_PROPOSAL_SHOW" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Repair forecast", function(_, event)
        if event == "MERCHANT_SHOW" then
            ns:After(0.5, function()
                if not ns.Yes(Ask(CanMerchantRepair)) then return end
                local cost = Ask(GetRepairAllCost)
                local missing = Points()
                if Num(cost) and Num(missing) then ns.RepairNoteRate(Repairs(true), cost, missing) end
            end)
        elseif event == "PLAYER_ENTERING_WORLD" then
            local place = Place()
            local missing = Points()
            if place and not inside then inside = { place = place, missing = missing }
            elseif not place and inside then
                if Num(missing) and Num(inside.missing) and missing >= inside.missing then ns.RepairNoteRun(Repairs(true), inside.place, missing - inside.missing) end
                inside = nil
            end
        elseif event == "GROUP_JOINED" or event == "LFG_PROPOSAL_SHOW" then
            Say()
        end
    end))
end)
