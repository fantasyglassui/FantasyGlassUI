local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (14.5) Reputation goals: pick a standing with a faction, and see the quickest way there.
--   /fgui repgoal <faction> [friendly|honored|revered|exalted]   a goal on the goals panel, and its ways
--   /fgui repgoal                                                 your reputation goals, each with its ways
-- The ways: the quests that give that reputation and that you have not done (from Questie, where it is
-- installed), the repeatable turn-ins and how many times each, and how long it takes at your own pace
-- (the reputation you gained with that faction lately, against the time you spent gaining it).
-- A goal of Honored, Revered or Exalted is also handed to the route planner, which then counts the quests
-- that give it for more. Items a repeatable reputation quest asks for say so on their tooltip.
------------------------------------------------------------------------------------------

-- Where each standing starts, counted from the start of Neutral (the game's own thresholds win where it gives them).
ns.GOALS14_REP_AT = { [1] = -42000, [2] = -6000, [3] = -3000, [4] = 0, [5] = 3000, [6] = 9000, [7] = 21000, [8] = 42000 }
local AT = ns.GOALS14_REP_AT
local WORDS = { "Hated", "Hostile", "Unfriendly", "Neutral", "Friendly", "Honored", "Revered", "Exalted" }

-- A standing's name, in the game's language where it says.
function ns.Goals14StandingName(standing)
    local label = _G["FACTION_STANDING_LABEL" .. tostring(standing)]
    if type(label) == "string" and label ~= "" and not Secret(label) then return label end
    return WORDS[standing] and ns:Tr(WORDS[standing]) or tostring(standing)
end

-- A standing from a word ("revered", or the game's own word for it), or nil.
function ns.Goals14StandingFromWord(word)
    if type(word) ~= "string" or word == "" then return nil end
    local low = word:lower()
    for i = 5, 8 do
        if WORDS[i]:lower() == low then return i end
        local label = _G["FACTION_STANDING_LABEL" .. i]
        if type(label) == "string" and not Secret(label) and label:lower() == low then return i end
    end
end

-- The faction's data (C_Reputation), or nil.
local function FactionData(id)
    local R = C_Reputation
    if type(id) ~= "number" or not (R and R.GetFactionDataByID) then return nil end
    local ok, d = pcall(R.GetFactionDataByID, id)
    if ok and type(d) == "table" then return d end
end
ns.Goals14FactionData = FactionData

-- Reputation still needed to reach `standing`: 0 when there, nil when the game does not say. `d` is the
-- faction's data (reaction, currentStanding, nextReactionThreshold).
function ns.Goals14RepLeft(d, standing)
    if type(d) ~= "table" or not AT[standing] then return nil end
    local reaction, now = d.reaction, d.currentStanding
    if type(reaction) ~= "number" or type(now) ~= "number" or Secret(reaction) or Secret(now) then return nil end
    if reaction >= standing then return 0 end
    local target = AT[standing]
    local nextAt = d.nextReactionThreshold
    if reaction == standing - 1 and type(nextAt) == "number" and not Secret(nextAt) and nextAt > now then target = nextAt end
    return math.max(0, target - now)
end

-- The goals panel's bar for a goal with a standing: done (0..1) and its text ("4,800 to Honored").
-- goal.from is where you stood when it was set.
function ns.Goals14RepProgress(goal, d)
    local left = ns.Goals14RepLeft(d, goal.standing)
    local word = ns.Goals14StandingName(goal.standing)
    if left == nil then return 0, "?" end
    if left <= 0 then return 1, word end
    local now = tonumber(d.currentStanding) or 0
    local from = tonumber(goal.from)
    if not from or from > now then from = now end
    local span = math.max(1, (now - from) + left)
    return math.max(0, math.min(1, (now - from) / span)), format(ns:Tr("%s to %s"), ns.Goals14Number(left), word)
end

function ns.Goals14Number(n)
    n = math.floor(tonumber(n) or 0)
    local ok, s = pcall(BreakUpLargeNumbers or tostring, n)
    return (ok and type(s) == "string") and s or tostring(n)
end

------------------------------------------------------------------------------------------
-- Your pace: per character and faction, the reputation gained and the time spent gaining it. A gain within
-- ten minutes of the one before adds the time between them; a longer gap starts a new stretch.
------------------------------------------------------------------------------------------
local GAP = 600
function ns.Goals14PaceAdd(rec, now, amount)
    if type(rec) ~= "table" or Secret(amount) or type(amount) ~= "number" or amount ~= amount or amount <= 0 or amount == math.huge
        or Secret(now) or type(now) ~= "number" or now ~= now or now < 0 or now == math.huge then return rec end
    local last = tonumber(rec.last)
    if last and now - last > 0 and now - last <= GAP then rec.secs = (tonumber(rec.secs) or 0) + (now - last) end
    rec.gained, rec.last = (tonumber(rec.gained) or 0) + amount, now
    return rec
end
-- Reputation an hour, or nil until there is a quarter of an hour of it.
function ns.Goals14PacePerHour(rec)
    local secs, gained = type(rec) == "table" and tonumber(rec.secs), type(rec) == "table" and tonumber(rec.gained)
    if not secs or not gained or secs < 900 then return nil end
    return gained / secs * 3600
end
local function PaceStore()
    if type(ns.root) ~= "table" then return {} end
    if type(ns.root.goals14Pace) ~= "table" then ns.root.goals14Pace = {} end
    local me = ns:CharKey()
    if type(ns.root.goals14Pace[me]) ~= "table" then ns.root.goals14Pace[me] = {} end
    return ns.root.goals14Pace[me]
end
ns.Goals14PaceStore = PaceStore

------------------------------------------------------------------------------------------
-- The quests that give each faction's reputation, read from Questie a little at a time once it is ready:
-- byFaction[fid] = { { id, value, rep = repeatable } }, turnIn[itemID] = { { fid, quest } }.
------------------------------------------------------------------------------------------
local index = { state = "none", byFaction = {}, turnIn = {} }
ns.goals14RepIndex = index
local function QuestieDB()
    local L = _G.QuestieLoader
    if not (type(L) == "table" and L.ImportModule) then return nil end
    local ok, db = pcall(L.ImportModule, L, "QuestieDB")
    if ok and type(db) == "table" and type(db.QueryQuestSingle) == "function" and type(db.QuestPointers) == "table" then return db end
end
local function QuestieReady()
    local Q = _G.Questie
    return type(Q) == "table" and type(Q.API) == "table" and Q.API.isReady == true
end
local function Field(db, id, key)
    local ok, v = pcall(db.QueryQuestSingle, id, key)
    if ok then return v end
end

-- One quest into the index (pure: db is anything with QueryQuestSingle).
function ns.Goals14IndexQuest(idx, db, id)
    local rewards = Field(db, id, "reputationReward")
    if type(rewards) ~= "table" or #rewards == 0 then return false end
    local flags = tonumber(Field(db, id, "specialFlags"))
    local repeatable = flags ~= nil and flags % 2 == 1
    local items
    if repeatable then
        local obj = Field(db, id, "objectives")
        if type(obj) == "table" and type(obj[3]) == "table" then
            for _, it in ipairs(obj[3]) do
                local item = type(it) == "table" and tonumber(it[1])
                if item then items = items or {}; items[#items + 1] = item end
            end
        end
    end
    for _, e in ipairs(rewards) do
        local fid, value = type(e) == "table" and tonumber(e[1]), type(e) == "table" and tonumber(e[2])
        if fid and value and value > 0 then
            idx.byFaction[fid] = idx.byFaction[fid] or {}
            local list = idx.byFaction[fid]
            list[#list + 1] = { id = id, value = value, rep = repeatable or nil }
            for _, item in ipairs(items or {}) do
                idx.turnIn[item] = idx.turnIn[item] or {}
                local t = idx.turnIn[item]
                if #t < 4 then t[#t + 1] = { fid = fid, quest = id } end
            end
        end
    end
    return true
end

local scanner
local BUDGET_MS = 3
local function StartScan()
    if index.state == "scanning" or index.state == "done" then return end
    local db = QuestieReady() and QuestieDB()
    if not db then index.state = "none"; return end
    index.state, index.byFaction, index.turnIn, index.n = "scanning", {}, {}, 0
    local t, key = db.QuestPointers, nil
    scanner = scanner or CreateFrame("Frame")
    scanner:SetScript("OnUpdate", ns:Guard("Reputation goals", function(self)
        if InCombatLockdown() then return end
        local clock = type(debugprofilestop) == "function" and debugprofilestop or nil
        local t0, steps = clock and clock() or 0, 0
        while true do
            local ok, k = pcall(next, t, key)
            if not ok or (k == nil) or db.QuestPointers ~= t then
                index.state = (ok and k == nil) and "done" or "none"   -- (the table changed under us: read again next time)
                self:SetScript("OnUpdate", nil)
                return
            end
            key = k
            if type(k) == "number" then ns.Goals14IndexQuest(index, db, k); index.n = index.n + 1 end
            steps = steps + 1
            if (clock and clock() - t0 >= BUDGET_MS) or (not clock and steps >= 100) then return end
        end
    end))
end
ns.Goals14RepScan = StartScan

-- The quest's name, level, zone and whether it is done.
local function QuestFacts(db, id)
    local f = { id = id }
    local name = db and Field(db, id, "name")
    f.name = (type(name) == "string" and name ~= "") and name or format(ns:Tr("Quest %d"), id)
    f.minLevel = tonumber(db and Field(db, id, "requiredLevel")) or 1
    f.level = tonumber(db and Field(db, id, "questLevel")) or f.minLevel
    local area = tonumber(db and Field(db, id, "zoneOrSort"))
    if area and area > 0 then
        local L = _G.QuestieLoader
        local okZ, zones = pcall(L.ImportModule, L, "ZoneDB")
        local okM, map = false, nil
        if okZ and type(zones) == "table" and type(zones.GetUiMapIdByAreaId) == "function" then okM, map = pcall(zones.GetUiMapIdByAreaId, zones, area) end
        if okM and type(map) == "number" and C_Map and C_Map.GetMapInfo then
            local okI, info = pcall(C_Map.GetMapInfo, map)
            if okI and type(info) == "table" and type(info.name) == "string" and not Secret(info.name) then f.zone = info.name end
        end
    end
    local QL = C_QuestLog
    if QL and QL.IsQuestFlaggedCompleted then local ok, v = pcall(QL.IsQuestFlaggedCompleted, id); f.done = ok and v == true end
    if not f.done and QL and QL.IsOnQuest then local ok, v = pcall(QL.IsOnQuest, id); f.inLog = ok and v == true end
    -- race and class (Questie's masks; 0 or none: anyone)
    local races, classes = tonumber(db and Field(db, id, "requiredRaces")), tonumber(db and Field(db, id, "requiredClasses"))
    local band = bit and bit.band
    if band then
        local _, _, raceID = UnitRace("player")
        local _, _, classID = UnitClass("player")
        if races and races > 0 and type(raceID) == "number" and band(races, 2 ^ (raceID - 1)) == 0 then f.notForYou = true end
        if classes and classes > 0 and type(classID) == "number" and band(classes, 2 ^ (classID - 1)) == 0 then f.notForYou = true end
    end
    return f
end

-- The ways to a standing (pure). left: reputation still needed; quests: { { id, name, value, rep, minLevel, done,
-- notForYou } }; perHour: your pace or nil; level: yours. Returns { once = quests to do once (best first: those you
-- can take now, then the most reputation), onceSum, rep = repeatables with .times, hours }.
function ns.Goals14RepPlan(left, quests, perHour, level)
    local plan = { once = {}, rep = {}, onceSum = 0 }
    left = tonumber(left) or 0
    level = tonumber(level) or 1
    for _, q in ipairs(quests or {}) do
        if not q.done and not q.notForYou then
            if q.rep then
                q.times = math.ceil(left / math.max(1, q.value))
                plan.rep[#plan.rep + 1] = q
            else
                q.now = (tonumber(q.minLevel) or 1) <= level
                plan.once[#plan.once + 1] = q
            end
        end
    end
    table.sort(plan.once, function(a, b)
        if a.now ~= b.now then return a.now end
        if a.value ~= b.value then return a.value > b.value end
        return a.id < b.id
    end)
    table.sort(plan.rep, function(a, b) if a.value ~= b.value then return a.value > b.value end return a.id < b.id end)
    for _, q in ipairs(plan.once) do plan.onceSum = plan.onceSum + q.value end
    if perHour and perHour > 0 and left > 0 then plan.hours = left / perHour end
    return plan
end

-- The reputation goals on the goals panel (with a standing), or all of them.
local function Goals()
    if type(ns.db) ~= "table" then return {} end
    if type(ns.db.goals) ~= "table" then ns.db.goals = {} end
    return ns.db.goals
end

-- Find a faction this character knows by (part of) its name: id, name.
local function FindFaction(text)
    local R = C_Reputation
    if not (R and R.GetNumFactions and R.GetFactionDataByIndex) then return nil end
    local want = tostring(text):lower()
    local okN, n = pcall(R.GetNumFactions)
    local found
    for i = 1, math.min(300, (okN and tonumber(n)) or 0) do
        local ok, d = pcall(R.GetFactionDataByIndex, i)
        if ok and type(d) == "table" and not ns.Yes(d.isHeader) and type(d.name) == "string" and not Secret(d.name) and type(d.factionID) == "number" then
            local low = d.name:lower()
            if low == want then return d.factionID, d.name end
            if not found and low:find(want, 1, true) then found = { d.factionID, d.name } end
        end
    end
    if found then return found[1], found[2] end
end
ns.Goals14FindFaction = FindFaction                  -- (15.5) for the reputation gear list (Endgame155Raid.lua)

-- The route planner counts quests for Honored, Revered or Exalted (its own record, kept in the main add-on).
local function TellPlanner(fid, standing)
    if not (standing and standing >= 6 and standing <= 8) then return false end
    if ns.PlannerSetRepGoal then ns.PlannerSetRepGoal(fid, standing); return true end
    local rec = ns.PlannerCharRecord and ns.PlannerCharRecord(true)
    if type(rec) ~= "table" then return false end
    if type(rec.repGoals) ~= "table" then rec.repGoals = {} end
    rec.repGoals[fid] = standing
    return true
end

-- Add (or change) a goal: a standing with a faction.
function ns:Goals14AddRepGoal(fid, name, standing)
    local goals = Goals()
    local d = FactionData(fid)
    local now = d and not Secret(d.currentStanding) and tonumber(d.currentStanding) or nil
    for _, g in ipairs(goals) do
        if g.kind == "rep" and g.id == fid then
            g.standing, g.from, g.reached = standing, now, nil
            g.name = format("%s: %s", name, ns.Goals14StandingName(standing))
            TellPlanner(fid, standing)
            return g, false
        end
    end
    local g = { kind = "rep", id = fid, standing = standing, from = now, name = format("%s: %s", name, ns.Goals14StandingName(standing)) }
    goals[#goals + 1] = g
    TellPlanner(fid, standing)
    return g, true
end

-- The ways window for one faction.
function ns:Goals14RepWays(fid, standing)
    local d = FactionData(fid)
    local name = d and type(d.name) == "string" and not Secret(d.name) and d.name or format(ns:Tr("Faction %d"), tonumber(fid) or 0)
    if not standing then
        local reaction = d and not Secret(d.reaction) and tonumber(d.reaction) or 4
        standing = math.min(8, math.max(5, reaction + 1))
    end
    local left = ns.Goals14RepLeft(d, standing)
    local lines = {}
    local word = ns.Goals14StandingName(standing)
    local dim = ns:ToneHex("dim")
    if left == nil then
        lines[#lines + 1] = { left = ns:Tr("The game does not say where you stand with this faction yet (open the reputation window once).") }
    elseif left <= 0 then
        lines[#lines + 1] = { left = ns:SignalHex("good") .. format(ns:Tr("You are %s already."), word) .. "|r" }
    else
        lines[#lines + 1] = { left = ns:AccentHex() .. format(ns:Tr("%s to %s"), ns.Goals14Number(left), word) .. "|r",
            right = dim .. ns.Goals14StandingName(tonumber(d.reaction) or 4) .. "|r" }
    end
    if left and left > 0 then
        local perHour = ns.Goals14PacePerHour(PaceStore()[fid])
        local db = QuestieDB()
        local quests = {}
        for _, e in ipairs(index.byFaction[fid] or {}) do
            local q = QuestFacts(db, e.id)
            q.value, q.rep = e.value, e.rep
            quests[#quests + 1] = q
        end
        local okL, level = pcall(UnitLevel, "player")
        level = (okL and type(level) == "number" and not Secret(level)) and level or 1
        local plan = ns.Goals14RepPlan(left, quests, perHour, level)
        if plan.hours then
            lines[#lines + 1] = { left = ns:Tr("At your own pace"), right = format(ns:Tr("about %s"), ns.ShortTime and ns.ShortTime(plan.hours * 3600) or format("%.1fh", plan.hours)),
                tip = { ns:Tr("At your own pace"), format(ns:Tr("%s reputation an hour, from what you gained with this faction lately."), ns.Goals14Number(perHour)) } }
        end
        if index.state == "scanning" then
            lines[#lines + 1] = { left = dim .. ns:Tr("Still reading Questie's quests: open this again in a moment.") .. "|r" }
        elseif not db then
            lines[#lines + 1] = { left = dim .. ns:Tr("Install Questie to see the quests that give this reputation.") .. "|r" }
        end
        if #plan.rep > 0 then
            lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("Repeatable turn-ins") .. "|r" }
            for i, q in ipairs(plan.rep) do
                if i > 8 then break end
                lines[#lines + 1] = { left = "    " .. q.name .. (q.zone and (dim .. "  " .. q.zone .. "|r") or ""),
                    right = format(ns:TrN(q.times, "%s each, about once", "%s each, about %d times"), ns.Goals14Number(q.value), q.times) }
            end
        end
        if #plan.once > 0 then
            local covered = plan.onceSum >= left
            lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("Quests you have not done") .. "|r",
                right = covered and ns:SignalHex("good") .. ns:Tr("enough to get there") .. "|r"
                    or format(ns:Tr("%s of %s"), ns.Goals14Number(plan.onceSum), ns.Goals14Number(left)) }
            for i, q in ipairs(plan.once) do
                if i > 30 then lines[#lines + 1] = { left = dim .. "    " .. format(ns:Tr("and %d more"), #plan.once - 30) .. "|r" }; break end
                local lvl = q.now and "" or (dim .. "  " .. format(ns:Tr("from level %d"), q.minLevel) .. "|r")
                lines[#lines + 1] = { left = "    " .. (q.inLog and ns:SignalHex("good") or "") .. q.name .. (q.inLog and "|r" or "") .. lvl,
                    right = "+" .. ns.Goals14Number(q.value) .. (q.zone and (dim .. "  " .. q.zone .. "|r") or ""),
                    tip = { q.name, q.inLog and ns:Tr("In your quest log.") or format(ns:Tr("Level %d quest."), q.level) } }
            end
        end
        if ns.RepRuns15Lines then for _, l in ipairs(ns.RepRuns15Lines(fid, left)) do lines[#lines + 1] = l end end     -- (15.0) runs that help
        if standing >= 6 then
            lines[#lines + 1] = { left = ns:Tr("Plan the route towards it"), action = true,
                right = dim .. ns:Tr("quests that give it count for more") .. "|r",
                click = function() if TellPlanner(fid, standing) then ns:Print("The route planner now counts %s reputation for more.", name) end end }
        end
    end
    return ns:ShowList("RepWays", format("%s: %s", name, word), lines,
        "Quests from Questie; your pace from what you gained lately. /fgui repgoal <faction> <standing> sets a goal.", 480, 420, { rawTitle = true })
end

-- /fgui repgoal [faction] [standing]
function ns:Goals14RepCommand(text)
    text = ns.Trim(text or "")
    StartScan()
    if text == "" then
        local lines = {}
        for _, g in ipairs(Goals()) do
            if g.kind == "rep" and g.standing then
                local done, label = ns.Goals14RepProgress(g, FactionData(g.id))
                lines[#lines + 1] = { left = tostring(g.name), right = label, bar = done, click = function() ns:Goals14RepWays(g.id, g.standing) end,
                    tip = { tostring(g.name), ns:Tr("Click: the ways there.") } }
            end
        end
        return ns:ShowList("RepGoals", "Reputation goals", lines, "/fgui repgoal <faction> <standing> adds one. Click one for the ways there.", 420, 300)
    end
    local standing
    local head, last = text:match("^(.-)%s+(%S+)$")
    if head and ns.Goals14StandingFromWord(last) then text, standing = head, ns.Goals14StandingFromWord(last) end
    local fid, name = FindFaction(text)
    if not fid then ns:Print("No reputation called \"%s\" (open the reputation window once, then try again).", text); return false end
    if not standing then
        local d = FactionData(fid)
        local reaction = d and not Secret(d.reaction) and tonumber(d.reaction) or 4
        standing = math.min(8, math.max(5, reaction + 1))
    end
    local g, new = ns:Goals14AddRepGoal(fid, name, standing)
    ns:Print(new and "Goal added: %s." or "Goal changed: %s.", g.name)
    if ns.goalsTest then pcall(ns.goalsTest.Update) end
    ns:Goals14RepWays(fid, standing)
    return true
end

------------------------------------------------------------------------------------------
-- Watching: gains with the factions you have goals for (your pace), and the index once Questie is ready.
-- Tooltips: an item a repeatable reputation quest asks for says which faction it is for.
------------------------------------------------------------------------------------------
local last = {}
function ns.Goals14RepWatch(now)
    local wanted = {}
    for _, g in ipairs(Goals()) do if g.kind == "rep" and type(g.id) == "number" then wanted[g.id] = true end end
    local pace = PaceStore()
    for fid in pairs(wanted) do
        local d = FactionData(fid)
        local v = d and d.currentStanding
        if type(v) == "number" and not Secret(v) then
            if last[fid] and v > last[fid] then pace[fid] = ns.Goals14PaceAdd(type(pace[fid]) == "table" and pace[fid] or {}, now, v - last[fid]) end
            last[fid] = v
        end
    end
end

ns:NewModule("goalsPanel", function()
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "UPDATE_FACTION", "PLAYER_ENTERING_WORLD" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Reputation goals", function(_, event)
        ns.Goals14RepWatch(time and time() or 0)
        if event == "PLAYER_ENTERING_WORLD" then ns:After(20, function() pcall(StartScan) end) end
    end))
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, ns:Guard("Reputation turn-in tooltip", function(tip, data)
            if (tip ~= GameTooltip and tip ~= _G.ItemRefTooltip) or type(data) ~= "table" then return end
            local id = data.id
            if type(id) ~= "number" or Secret(id) then return end
            local list = index.turnIn[id]
            if not list then return end
            local names, seen = {}, {}
            for _, e in ipairs(list) do
                local d = FactionData(e.fid)
                local n = d and type(d.name) == "string" and not Secret(d.name) and d.name
                if n and not seen[n] then seen[n] = true; names[#names + 1] = n end
            end
            if #names > 0 then tip:AddLine(format(ns:Tr("Turn in for reputation: %s"), table.concat(names, ", ")), 0.6, 0.85, 1, true) end
        end))
    end
end)
