local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (15.5) More around the run log (RunLog.lua, Endgame15Runs.lua):
--   Splits (runSplits155): after each boss kill, one line with the time into the run against your best run there.
--   /fgui runcard [n]      the run on one card, ready to copy: time, each boss (time since the last kill, the fight,
--                          wipes, split), breaks, deaths, gold, repairs and loot. The raid leader's raid night timer:
--                          open it mid-raid for the night so far. n: an earlier run (2 = the one before).
--   Wipe-free streak       how many runs in a row at a place had no wipe: on the run's line and the card.
--   /fgui loothistory [name]  the rare and better loot each player got in your logged runs (yours too).
--   /fgui dungeonready [dungeon]  level, repairs, potions, reagents, bag space, quests and wanted loot before you go.
--   Entrance check (entranceCheck155): one line when you go into a dungeon or raid, only when something is short,
--                          with the loot on your wishlist that drops there.
--   Monster notes ahead (mobNoteNear155): a monster note (/fgui mobnote) is said when its nameplate comes into view.
-- Nothing here is sent to anyone.
------------------------------------------------------------------------------------------
local function Str(v) if type(v) == "string" and not Secret(v) and v ~= "" then return v end end
local function Num(v) if type(v) == "number" and not Secret(v) and v == v and v ~= math.huge and v ~= -math.huge then return v end end
local function Now() return time and time() or 0 end
local function Runs() return type(ns.root) == "table" and type(ns.root.runs) == "table" and ns.root.runs or {} end
local function CurrentRun()
    local now = type(ns.root) == "table" and ns.root.runNow
    local r = type(now) == "table" and now[ns:CharKey()]
    return type(r) == "table" and r or nil
end
local function Clock(s) return (ns.RunClock or ns.Clock)(s) end
local function Kills(r) return ns.RunKills and ns.RunKills(r) or 0 end
local function Wipes(r)
    local n = 0
    for _, w in pairs(type(r) == "table" and type(r.wipes) == "table" and r.wipes or {}) do n = n + (tonumber(w) or 0) end
    return n
end
local function Instance()
    if ns.Endgame15Instance then return ns.Endgame15Instance() end
end
local function ItemID(link)
    if type(link) ~= "string" or Secret(link) then return nil end
    return tonumber(link:match("|Hitem:(%d+)"))
end
-- Text with colors and links made plain ("[Item]"), for copying.
function ns.PlainText155(s)
    s = tostring(s or "")
    s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1"):gsub("|T.-|t", ""):gsub("|A.-|a", "")
    return s
end

------------------------------------------------------------------------------------------
-- (41) Splits: the run that sets the pace at a place is the run log's best (the quickest of the runs with the most
-- kills); each kill's time into the run is held against that run's time for the same boss.
------------------------------------------------------------------------------------------
function ns.RunSplitBest155(runs, instance)
    for _, p in ipairs(ns.RunPlaces and ns.RunPlaces(runs) or {}) do
        if p.instance == instance then return p.best end
    end
end
-- (pure) { at, best, diff, text } for a kill of `boss` in run `r`, or nil.
function ns.RunSplit155(r, best, boss, now)
    if type(r) ~= "table" or type(boss) ~= "string" then return nil end
    local at = type(r.kills) == "table" and tonumber(r.kills[boss]) or nil
    at = at or math.max(0, (tonumber(now) or 0) - (tonumber(r.start) or 0))
    local was = (type(best) == "table" and best ~= r and type(best.kills) == "table") and tonumber(best.kills[boss]) or nil
    local out = { at = at, best = was }
    if was then
        out.diff = at - was
        local ahead = out.diff <= 0
        out.text = format(ns:Tr("Split: %s at %s, %s %s than your best run"), boss, Clock(at), Clock(math.abs(out.diff)),
            ns:Tr(ahead and "quicker" or "slower"))
    else
        out.text = format(ns:Tr("Split: %s at %s"), boss, Clock(at))
    end
    return out
end

------------------------------------------------------------------------------------------
-- (44) The wipe-free streak at a place: runs with a kill, newest back, until one with a wipe. Also the longest.
-- `extra`: a run not yet in the log (the one just finished), counted last.
------------------------------------------------------------------------------------------
function ns.WipeFreeStreak155(runs, instance, extra)
    local list = {}
    for _, r in ipairs(type(runs) == "table" and runs or {}) do list[#list + 1] = r end
    if type(extra) == "table" then
        local seen = false
        for _, r in ipairs(list) do if r == extra then seen = true end end
        if not seen then list[#list + 1] = extra end
    end
    local now, best, run = 0, 0, 0
    for _, r in ipairs(list) do
        if type(r) == "table" and r.instance == instance and Kills(r) > 0 then
            if Wipes(r) > 0 then run = 0 else run = run + 1 end
            if run > best then best = run end
        end
    end
    now = run
    return now, best
end
-- The words for the run's line: "3 runs here without a wipe", or nil under two.
function ns.WipeFreeWords155(n)
    if type(n) ~= "number" or n < 2 then return nil end
    return format(ns:TrN(n, "%d run here without a wipe", "%d runs here without a wipe"), n)
end

------------------------------------------------------------------------------------------
-- (53) Breaks: five minutes or more out of a fight inside the run. r.breaks155 = { { at, len } } (at most 30).
------------------------------------------------------------------------------------------
ns.RUN_BREAK155 = 300
function ns.RunBreakNote155(r, from, to, least)
    if type(r) ~= "table" or type(from) ~= "number" or type(to) ~= "number" then return false end
    least = least or ns.RUN_BREAK155
    local start = tonumber(r.start) or 0
    if from < start or to - from < least then return false end
    r.breaks155 = type(r.breaks155) == "table" and r.breaks155 or {}
    if #r.breaks155 >= 30 then return false end
    r.breaks155[#r.breaks155 + 1] = { at = from - start, len = to - from }
    return true
end

------------------------------------------------------------------------------------------
-- (60) Repairs paid during a run, or within the hour after it (the walk out to a repair merchant).
------------------------------------------------------------------------------------------
function ns.RunRepairTarget155(cur, runs, now)
    if type(cur) == "table" then return cur end
    local last = type(runs) == "table" and runs[#runs] or nil
    local left = type(last) == "table" and tonumber(last.left or last.lastKill) or nil
    if left and (now or 0) - left <= 3600 then return last end
end
function ns.RunRepairNote155(spent)
    spent = Num(spent)
    if not spent or spent <= 0 then return false end
    local r = ns.RunRepairTarget155(CurrentRun(), Runs(), Now())
    if not r then return false end
    r.repairs155 = (tonumber(r.repairs155) or 0) + math.floor(spent)
    return true
end

------------------------------------------------------------------------------------------
-- (42, 53, 60) The run card. (pure) Returns { title, lines = { { left, right } }, copy } for run `r`, with `best`
-- the place's best run (for splits) and `runs` the log (for the streak).
------------------------------------------------------------------------------------------
function ns.RunCard155(r, best, runs)
    if type(r) ~= "table" or type(r.instance) ~= "string" then return nil end
    local lines, copy = {}, {}
    local dim = ns:ToneHex("dim")
    local length = ns.RunLength and ns.RunLength(r) or 0
    local title = r.instance .. ((type(r.difficulty) == "string" and r.difficulty ~= "") and (" (" .. r.difficulty .. ")") or "")
    local bestLen = (type(best) == "table" and best ~= r and ns.RunLength) and ns.RunLength(best) or nil
    lines[#lines + 1] = { left = ns:Tr("Time"), right = Clock(length) .. (bestLen and (dim .. "  " .. format(ns:Tr("best %s"), Clock(bestLen)) .. "|r") or "") }
    copy[#copy + 1] = title .. " " .. Clock(length)
    -- each boss, in kill order: since the kill before, the fight, wipes and the split
    local order = {}
    for b, at in pairs(type(r.kills) == "table" and r.kills or {}) do order[#order + 1] = { b = b, at = tonumber(at) or 0 } end
    table.sort(order, function(a, b) if a.at ~= b.at then return a.at < b.at end return a.b < b.b end)
    if #order > 0 then lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("Bosses") .. "|r" } end
    local prev = 0
    local bossCopy = {}
    for _, e in ipairs(order) do
        local seg = math.max(0, e.at - prev)
        prev = e.at
        local bits = { format(ns:Tr("at %s"), Clock(e.at)), format(ns:Tr("%s since the last"), Clock(seg)) }
        local fight = type(r.fights) == "table" and tonumber(r.fights[e.b]) or nil
        if fight then bits[#bits + 1] = format(ns:Tr("fight %s"), Clock(fight)) end
        local w = type(r.wipes) == "table" and tonumber(r.wipes[e.b]) or 0
        if w > 0 then bits[#bits + 1] = format(ns:TrN(w, "%d wipe", "%d wipes"), w) end
        local split = ns.RunSplit155(r, best, e.b)
        local right = dim .. table.concat(bits, ", ") .. "|r"
        if split and split.diff then
            right = right .. "  " .. ns:SignalHex(split.diff <= 0 and "good" or "bad") .. (split.diff <= 0 and "-" or "+") .. Clock(math.abs(split.diff)) .. "|r"
        end
        lines[#lines + 1] = { left = "    " .. e.b, right = right }
        bossCopy[#bossCopy + 1] = e.b .. " " .. Clock(seg)
    end
    for b, n in pairs(type(r.wipes) == "table" and r.wipes or {}) do          -- (bosses wiped on and not killed)
        if not (type(r.kills) == "table" and r.kills[b]) and (tonumber(n) or 0) > 0 then
            lines[#lines + 1] = { left = "    " .. dim .. b .. "|r", right = ns:SignalHex("bad") .. format(ns:TrN(n, "%d wipe", "%d wipes"), n) .. "|r" }
        end
    end
    -- breaks
    local breaks = type(r.breaks155) == "table" and r.breaks155 or {}
    if #breaks > 0 then
        local sum = 0
        for _, b in ipairs(breaks) do sum = sum + (tonumber(b.len) or 0) end
        lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("Breaks") .. "|r", right = format(ns:TrN(#breaks, "%d break, %s", "%d breaks, %s"), #breaks, Clock(sum)) }
        for _, b in ipairs(breaks) do lines[#lines + 1] = { left = "    " .. dim .. format(ns:Tr("at %s"), Clock(b.at)) .. "|r", right = Clock(b.len) } end
        copy[#copy + 1] = format(ns:TrN(#breaks, "%d break, %s", "%d breaks, %s"), #breaks, Clock(sum))
    end
    -- the totals
    lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("The run") .. "|r" }
    local k, wipes, deaths = Kills(r), Wipes(r), tonumber(r.deaths) or 0
    lines[#lines + 1] = { left = "    " .. ns:Tr("Bosses killed"), right = tostring(k) }
    copy[#copy + 1] = format(ns:TrN(k, "%d boss", "%d bosses"), k)
    lines[#lines + 1] = { left = "    " .. ns:Tr("Wipes"), right = tostring(wipes) }
    if wipes > 0 then copy[#copy + 1] = format(ns:TrN(wipes, "%d wipe", "%d wipes"), wipes) end
    lines[#lines + 1] = { left = "    " .. ns:Tr("Your deaths"), right = tostring(deaths) }
    if deaths > 0 then copy[#copy + 1] = format(ns:TrN(deaths, "%d death", "%d deaths"), deaths) end
    local g0, g1 = tonumber(r.gold0), tonumber(r.goldEnd)
    if g0 and g1 then
        local d = g1 - g0
        lines[#lines + 1] = { left = "    " .. ns:Tr("Gold"), right = (d >= 0 and "+" or "-") .. ns:Coins(math.abs(d)) }
        if d ~= 0 then copy[#copy + 1] = (d >= 0 and "+" or "-") .. ns:Coins(math.abs(d)) end
    end
    local rep = tonumber(r.repairs155) or 0
    if rep > 0 then
        lines[#lines + 1] = { left = "    " .. ns:Tr("Repairs"), right = "-" .. ns:Coins(rep) }
        copy[#copy + 1] = format(ns:Tr("repairs %s"), ns:Coins(rep))
    end
    local streak = ns.WipeFreeStreak155(runs, r.instance, r)
    if streak >= 2 then lines[#lines + 1] = { left = "    " .. ns:SignalHex("good") .. ns.WipeFreeWords155(streak) .. "|r" } end
    -- loot
    local loot = type(r.loot) == "table" and r.loot or {}
    if #loot > 0 then
        lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("Your loot") .. "|r", right = tostring(#loot) }
        for _, l in ipairs(loot) do lines[#lines + 1] = { left = "    " .. tostring(l), link = l } end
        local names = {}
        for i = 1, math.min(5, #loot) do names[i] = tostring(loot[i]) end
        copy[#copy + 1] = table.concat(names, " ") .. (#loot > 5 and " ..." or "")
    end
    local text = copy[1] .. " - " .. table.concat(copy, ", ", 2)
    if #bossCopy > 0 then text = text .. "; " .. table.concat(bossCopy, ", ") end
    return { title = title, lines = lines, copy = ns.PlainText155(text) }
end
-- The run for /fgui runcard [n]: inside a run, that one first; then the log, newest first.
function ns.RunCardPick155(runs, cur, n)
    n = math.max(1, math.floor(tonumber(n) or 1))
    local list = {}
    if type(cur) == "table" then list[#list + 1] = cur end
    for i = #(type(runs) == "table" and runs or {}), 1, -1 do if runs[i] ~= cur then list[#list + 1] = runs[i] end end
    return list[n]
end
function ns:RunCardCommand155(text)
    local n = tonumber(ns.Trim(text or "")) or 1
    local runs = Runs()
    local r = ns.RunCardPick155(runs, CurrentRun(), n)
    if not r then ns:Print("No runs yet: each dungeon and raid you go into is noted (with the run log on)."); return false end
    local best = ns.RunSplitBest155(runs, r.instance)
    local card = ns.RunCard155(r, best, runs)
    if not card then return false end
    local lines = { { left = ns:AccentHex() .. ns:Tr("Copy this run") .. "|r", action = true, click = function()
        ns:ShowCopyBox(card.copy, ns:Tr("Ctrl+C to copy, then paste it where you like."))
    end } }
    for _, l in ipairs(card.lines) do lines[#lines + 1] = l end
    if n == 1 and runs[#runs] and (CurrentRun() or #runs > 1) then
        lines[#lines + 1] = { left = ns:ToneHex("dim") .. ns:Tr("The run before") .. "|r", click = function() ns:RunCardCommand155(tostring(n + 1)) end }
    end
    return ns:ShowList("RunCard155", card.title, lines, "Time per boss (since the kill before), breaks of 5 minutes or more out of a fight, and how it went. The split is against your best run here.", 520, 460, { rawTitle = true })
end

------------------------------------------------------------------------------------------
-- (55) Loot history per player: what each player got in your logged runs (the loot lines in chat), yours too.
-- (pure) { { name, items = { { link, instance, at } } } }, the most first.
------------------------------------------------------------------------------------------
function ns.LootHistory155(runs, me)
    local had = ns.Council15Had and ns.Council15Had(runs, nil) or {}
    me = Str(me)
    if me then
        for _, r in ipairs(type(runs) == "table" and runs or {}) do
            if type(r) == "table" and type(r.loot) == "table" and (r.char == nil or tostring(r.char):match("^([^ ]+)") == me) then
                for _, l in ipairs(r.loot) do
                    had[me] = had[me] or {}
                    table.insert(had[me], { link = l, instance = r.instance, at = tonumber(r.lastKill) or tonumber(r.start) or 0 })
                end
            end
        end
        if had[me] then table.sort(had[me], function(a, b) return a.at > b.at end) end
    end
    local out = {}
    for name, items in pairs(had) do out[#out + 1] = { name = name, items = items } end
    table.sort(out, function(a, b) if #a.items ~= #b.items then return #a.items > #b.items end return a.name < b.name end)
    return out
end
local function AllRuns()
    local all = {}
    for _, r in ipairs(Runs()) do all[#all + 1] = r end
    local cur = CurrentRun()
    if cur then all[#all + 1] = cur end
    return all
end
function ns:LootHistoryCommand155(text)
    text = ns.Trim(text or "")
    local okMe, me = pcall(UnitName, "player")
    local list = ns.LootHistory155(AllRuns(), okMe and me or nil)
    local dim = ns:ToneHex("dim")
    local lines = {}
    if text ~= "" then
        local want = text:lower()
        local found
        for _, p in ipairs(list) do
            if p.name:lower() == want then found = p; break end
            if not found and p.name:lower():find(want, 1, true) then found = p end
        end
        if not found then ns:Print("No loot noted for \"%s\" in your runs.", text); return false end
        lines[1] = { left = ns:AccentHex() .. "<  " .. ns:Tr("Everyone") .. "|r", click = function() ns:LootHistoryCommand155("") end }
        for _, e in ipairs(found.items) do
            local okD, day = pcall(date, "%d %b", e.at)
            lines[#lines + 1] = { left = tostring(e.link), link = e.link, right = dim .. tostring(e.instance or "") .. "  " .. (okD and day or "") .. "|r" }
        end
        return ns:ShowList("LootHistory155", found.name, lines, "Rare and better loot from your logged runs, newest first.", 500, 420, { rawTitle = true })
    end
    for _, p in ipairs(list) do
        lines[#lines + 1] = { left = p.name, right = dim .. format(ns:TrN(#p.items, "%d piece", "%d pieces"), #p.items) .. "|r", click = function() ns:LootHistoryCommand155(p.name) end }
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("No loot noted yet: the loot lines in chat are kept with each run (with the run log on)."), wrap = true } end
    return ns:ShowList("LootHistory155", "Loot history", lines, "Each player's rare and better loot in the runs you were in. Click a name for the list.", 460, 420)
end

------------------------------------------------------------------------------------------
-- (45) The loot on your wishlist that drops here: { { link, boss } } (pure: wish = root.lootWish, whereFrom(id)).
------------------------------------------------------------------------------------------
function ns.WishHere155(wish, whereFrom, instance)
    local out = {}
    if type(instance) ~= "string" or type(whereFrom) ~= "function" then return out end
    for id, w in pairs(type(wish) == "table" and wish or {}) do
        if type(w) == "table" and type(w.link) == "string" then
            for _, e in ipairs(whereFrom(id) or {}) do
                if e.instance == instance then out[#out + 1] = { link = w.link, boss = e.boss }; break end
            end
        end
    end
    table.sort(out, function(a, b) return tostring(a.boss) .. tostring(a.link) < tostring(b.boss) .. tostring(b.link) end)
    return out
end

------------------------------------------------------------------------------------------
-- (46, 47) Ready for a dungeon. facts = { level, minLevel, maxLevel, durability, potions, reagents = { { name, n } },
-- free, quests, raid, cons = { short, text }, wanted = { { link, boss } } }. (pure) Returns { { label, ok, text } }:
-- ok true / false (short) / nil (only to know).
------------------------------------------------------------------------------------------
function ns.DungeonReady155(f)
    local out = {}
    local function add(label, ok, text) out[#out + 1] = { label = label, ok = ok, text = text } end
    f = type(f) == "table" and f or {}
    if type(f.level) == "number" and type(f.minLevel) == "number" then
        add("Level", f.level >= f.minLevel, format(ns:Tr("%d (the place: %d to %d)"), f.level, f.minLevel, tonumber(f.maxLevel) or f.minLevel))
    end
    if type(f.durability) == "number" then add("Repair", f.durability >= 50, format("%d%%", math.floor(f.durability + 0.5))) end
    if type(f.potions) == "number" then add("Potions", f.potions > 0, tostring(f.potions)) end
    for _, r in ipairs(type(f.reagents) == "table" and f.reagents or {}) do add(r.name, (r.n or 0) > 0, tostring(r.n or 0)) end
    if type(f.free) == "number" then add("Bag space", f.free >= 5, format(ns:Tr("%d free"), f.free)) end
    if f.raid and type(f.cons) == "table" then add("Raid consumables", f.cons.short == 0, f.cons.text) end
    if type(f.quests) == "number" then add("Quests for here in your log", nil, tostring(f.quests)) end
    for _, w in ipairs(type(f.wanted) == "table" and f.wanted or {}) do add("Wanted here", nil, tostring(w.link) .. (w.boss and ("  " .. w.boss) or "")) end
    return out
end
-- The short ones as words for one line ("Repair 34%, Potions 0").
function ns.DungeonReadyShort155(rows)
    local out = {}
    for _, r in ipairs(type(rows) == "table" and rows or {}) do
        if r.ok == false then out[#out + 1] = ns:Tr(r.label) .. (r.text and (" " .. r.text) or "") end
    end
    return out
end
local function PlannerDungeon(name)
    local list = type(ns.PLANNER_DUNGEONS) == "table" and ns.PLANNER_DUNGEONS or {}
    if type(name) ~= "string" then return nil end
    local want, found = name:lower(), nil
    for _, d in ipairs(list) do
        if type(d) == "table" and type(d.name) == "string" then
            if d.name:lower() == want then return d end
            if not found and d.name:lower():find(want, 1, true) then found = d end
        end
    end
    return found
end
-- The quests in your log under the place's own heading (the game's log groups dungeon quests under its name).
local function QuestsUnder(place)
    if type(place) ~= "string" or not (C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo) then return nil end
    local okN, n = pcall(C_QuestLog.GetNumQuestLogEntries)
    n = okN and Num(n) or 0
    local under, count = false, 0
    for i = 1, math.min(n, 60) do
        local ok, info = pcall(C_QuestLog.GetInfo, i)
        if ok and type(info) == "table" then
            if ns.Yes(info.isHeader) then under = Str(info.title) == place
            elseif under then count = count + 1 end
        end
    end
    return count
end
local function Potions()
    if not ns.BagConsumables then return nil end
    local ok, list = pcall(ns.BagConsumables, ns)
    if not ok or type(list) ~= "table" then return nil end
    local n = 0
    for _, e in ipairs(list) do
        if e.sub == 1 and type(e.id) == "number" then
            local okC, c = pcall(C_Item.GetItemCount, e.id)
            n = n + ((okC and Num(c)) or 0)
        end
    end
    return n
end
-- The facts for `place` (a name; nil: no place-only checks), `kind` "party" | "raid".
function ns:DungeonReadyFacts155(place, kind)
    local f = { raid = kind == "raid" }
    local okL, level = pcall(UnitLevel, "player")
    f.level = okL and Num(level) or nil
    local d = PlannerDungeon(place)
    if d then f.minLevel, f.maxLevel = tonumber(d.minLevel), tonumber(d.maxLevel); place = d.name end
    if ns.LowestDurability then local ok, v = pcall(ns.LowestDurability, ns); if ok then f.durability = Num(v) end end
    f.potions = Potions()
    if ns.ReadyMeFacts then
        local ok, rf = pcall(ns.ReadyMeFacts, ns)
        if ok and type(rf) == "table" then f.reagents, f.free = rf.reagents, rf.free end
    end
    if f.raid and ns.RaidCons15Short then local ok, c = pcall(ns.RaidCons15Short); if ok then f.cons = c end end
    if place then
        f.quests = QuestsUnder(place)
        if ns.LootWhereFrom then
            local wish = type(ns.root) == "table" and ns.root.lootWish or nil
            local ok, list = pcall(ns.WishHere155, wish, ns.LootWhereFrom, place)
            if ok then f.wanted = list end
        end
    end
    return f, place
end
function ns:DungeonReadyCommand155(text)
    if ns.Yes(InCombatLockdown and InCombatLockdown()) then ns:Print("Not during a fight: the game hides buffs from add-ons until it is over."); return false end
    text = ns.Trim(text or "")
    local here, kind = Instance()
    local place = here
    if text ~= "" then
        if not ns.PLANNER_DUNGEONS and ns.LoadPlanner then pcall(ns.LoadPlanner, ns, true) end     -- (the places' levels)
        place, kind = text, nil
    end
    local f, name = ns:DungeonReadyFacts155(place, kind)
    local lines, short = {}, 0
    for _, l in ipairs(ns.DungeonReady155(f)) do
        local right
        if l.ok == true then right = ns:SignalHex("good") .. (l.text or ns:Tr("yes")) .. "|r"
        elseif l.ok == false then right = ns:SignalHex("bad") .. (l.text or ns:Tr("missing")) .. "|r"; short = short + 1
        else right = ns:ToneHex("dim") .. tostring(l.text or "") .. "|r" end
        local line = { left = ns:Tr(l.label), right = right }
        if l.label == "Wanted here" then line.link = l.text and l.text:match("(|c.-|r)") end
        lines[#lines + 1] = line
    end
    local title = name and format(ns:Tr("Ready for %s?"), name) or ns:Tr("Ready for a dungeon?")
    return ns:ShowList("DungeonReady155", title, lines, "Level, repairs, potions, reagents and bag space, the quests for it in your log and the loot on your wishlist that drops there.", 440, math.min(440, 90 + #lines * 18), { rawTitle = true }), short
end

------------------------------------------------------------------------------------------
-- Watching the runs: splits, breaks, the entrance check (all with the run log).
------------------------------------------------------------------------------------------
ns:NewModule("runLog", function()
    local calmSince                                  -- (time() when the last fight ended, inside a run)
    local checked = {}                               -- (the runs already checked at the door, by start)
    local function Live() local r = CurrentRun(); return (r and not r.left) and r or nil end
    local function Entrance()
        if not (ns.db and ns.db.entranceCheck155) then return end
        if ns.Yes(InCombatLockdown and InCombatLockdown()) then return end
        local r = Live()
        local place, kind = Instance()
        if not (r and place and r.instance == place) or checked[r.start] then return end
        checked[r.start] = true
        local f = ns:DungeonReadyFacts155(place, kind)
        local rows = ns.DungeonReady155(f)
        local short = ns.DungeonReadyShort155(rows)
        if #short > 0 then ns:Print("Before the first pull: %s. /fgui dungeonready", table.concat(short, ", ")) end
        local wanted = {}
        for _, w in ipairs(type(f.wanted) == "table" and f.wanted or {}) do wanted[#wanted + 1] = tostring(w.link) .. (w.boss and (" (" .. w.boss .. ")") or "") end
        if #wanted > 0 then ns:Print("On your wishlist here: %s", table.concat(wanted, ", ")) end
        return short, wanted
    end
    local function Split(boss)
        if not (ns.db and ns.db.runSplits155) then return end
        local r = Live()
        if not r then return end
        local s = ns.RunSplit155(r, ns.RunSplitBest155(Runs(), r.instance), boss, Now())
        if not s then return end
        local hex = s.diff and ns:SignalHex(s.diff <= 0 and "good" or "bad") or ns:AccentHex()
        ns:PrintRaw(hex .. s.text .. "|r")
        return s
    end
    ns.runCard155Test = { Entrance = Entrance, Split = Split, checked = checked }
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "ENCOUNTER_END", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Runs 15.5", function(_, event, _, name, _, _, success)
        if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then
            calmSince = Live() and Now() or nil
            ns:After(4, function() pcall(Entrance) end)                 -- (after the run log has started the run)
        elseif event == "ENCOUNTER_END" then
            local boss = Str(name)
            if boss and (ns.Is(success, 1) or ns.Is(success, true)) then ns:After(0.5, function() pcall(Split, boss) end) end
        elseif event == "PLAYER_REGEN_ENABLED" then
            calmSince = Live() and Now() or nil
        elseif event == "PLAYER_REGEN_DISABLED" then
            local r = Live()
            if r and calmSince then ns.RunBreakNote155(r, calmSince, Now()) end
            calmSince = nil
        end
    end))
end)

------------------------------------------------------------------------------------------
-- (43) Monster notes ahead: a note said when the monster's nameplate comes into view inside (once in five minutes
-- per monster), before you target it. Names hidden in a boss fight are left alone.
------------------------------------------------------------------------------------------
function ns.MobNoteNearDue155(said, key, now, every)
    if not key then return false end
    if said[key] and now - said[key] < (every or 300) then return false end
    said[key] = now
    return true
end
ns:NewModule("bossNotes", function()
    local said = {}
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "NAME_PLATE_UNIT_ADDED")
    ev:SetScript("OnEvent", ns:Guard("Monster notes ahead", function(_, _, unit)
        if not (ns.db and ns.db.mobNoteNear155) or type(unit) ~= "string" or Secret(unit) then return end
        if not Instance() or not ns.MobNote15 then return end
        local okP, isPlayer = pcall(UnitIsPlayer, unit)
        if not okP or ns.Is(isPlayer, true) then return end
        local okA, attackable = pcall(UnitCanAttack, "player", unit)
        if not (okA and ns.Is(attackable, true)) then return end
        local okN, n = pcall(UnitName, unit)
        local name = okN and Str(n) or nil
        local e = name and ns.MobNote15(name)
        if not e then return end
        if not ns.MobNoteNearDue155(ns.mobNoteSaid155 or said, ns.BossKey(name), GetTime and GetTime() or 0) then return end
        ns:PrintRaw(ns:AccentHex() .. name .. ":|r " .. tostring(e.text):gsub("|", "||"))
    end))
end)
