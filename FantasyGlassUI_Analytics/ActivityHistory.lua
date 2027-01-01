local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
local Secret = function(v) return ns:IsSecret(v) end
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

