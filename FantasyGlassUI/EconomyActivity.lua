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

-- Keep stable activity identifiers for existing saved character summaries.
ns.ACTIVITIES = { "quest", "farm", "gather", "craft", "dungeon" }
ns.ACTIVITY_NAMES = { quest = "Questing", farm = "Farming", gather = "Gathering", craft = "Crafting", dungeon = "Dungeons" }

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
local RefreshWeekPolling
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
        if RefreshWeekPolling then RefreshWeekPolling() end
        ns:Print("Weekly gold goal cleared.")
        if ns.GoldWeekGem then pcall(ns.GoldWeekGem) end
        return true
    end
    local gold = tonumber((t:gsub("g$", "")))
    if gold and gold > 0 then
        local rec = WeekRecord(true)
        rec.goal = floor(gold) * 10000
        if RefreshWeekPolling then RefreshWeekPolling() end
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
    pcall(ev.RegisterEvent, ev, "PLAYER_ENTERING_WORLD")
    local start, stop, moneyRegistered
    local function Active()
        local rec = WeekRecord(false)
        return rec and Num(rec.goal) and rec.goal > 0
    end
    if ns.ScopedEvery then
        start, stop = ns:ScopedEvery(10, "Weekly gold gem", function()
            if Active() then pcall(ns.GoldWeekGem) elseif stop then stop() end
        end)
        RefreshWeekPolling = function()
            if Active() then
                start()
                if not moneyRegistered then
                    local ok, result = pcall(ev.RegisterEvent, ev, "PLAYER_MONEY")
                    moneyRegistered = ok and not Secret(result) and result ~= false
                end
            else
                stop()
                if moneyRegistered then
                    local ok, result = pcall(ev.UnregisterEvent, ev, "PLAYER_MONEY")
                    if ok and not Secret(result) and result ~= false then moneyRegistered = false end
                end
            end
        end
        -- SavedVariables are ready at login, not at file execution.
        ev:SetScript("OnEvent", ns:Guard("Weekly gold", function()
            RefreshWeekPolling()
            if Active() then pcall(ns.GoldWeekGem) end
        end))
    else
        pcall(ev.RegisterEvent, ev, "PLAYER_MONEY")
        ev:SetScript("OnEvent", ns:Guard("Weekly gold", function()
            if Active() then pcall(ns.GoldWeekGem) end
        end))
        ns:Every(10, "Weekly gold gem", function() if Active() then pcall(ns.GoldWeekGem) end end)
    end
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
