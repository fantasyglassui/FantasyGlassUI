local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
------------------------------------------------------------------------------------------
-- (15.0) Levelling, part one: the quest log and the quests on the way (ideas A2, A8, A9, A10, A16).
--   * Quest log clean-up (/fgui guide cleanup): every quest in your log that is worth abandoning, and why: gray,
--     far away, or poor experience a minute next to the rest of your log. A quest on your route is never named.
--   * Group quests (/fgui guide groups): elite and group quests you could take, with how many players each needs
--     (the game's own number for one in your log), the most experience a player first. On the route (When grouped
--     or Everything), the panel says how many players the group quest ahead wants.
--   * Escort tips: the escort warning (PlannerRoute2.lua) gets a line with where that escort usually goes wrong,
--     and where you failed it before (kept per character when the game marks an escort failed).
--   * Bag space before a hub: when the next quest hub's quests give more items than you have free slots for.
--   * Leave out small quests (plannerMinXP): side quests below a share of a level are not planned (off by default).
-- Advice only: nothing here abandons, invites or travels for you.
------------------------------------------------------------------------------------------
local format, floor, max, min = string.format, math.floor, math.max, math.min
local ipairs, pairs, type, tonumber, pcall = ipairs, pairs, type, tonumber, pcall

local Num = ns.PlannerReadNumber
local Planned = ns.PlannerIsPlanned
local function Clean(s)
    if type(s) ~= "string" or ns:IsSecret(s) then return nil end
    s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("[|\r\n]", " "):gsub("^%s+", ""):gsub("%s+$", "")
    return s ~= "" and s or nil
end
local function Read(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, ...)
    return ok and Num(v) or nil
end

------------------------------------------------------------------------------------------
-- A page whose lines take work: shown at once ("Working it out..."), the work done as a planner job (a slice a
-- frame, never in a fight), then shown again while it is open. Shared by the Planner15Lv*.lua pages.
-- spec = { key, title, note, width, height, work = fn() -> result, lines = fn(result) -> lines, keep = seconds }
------------------------------------------------------------------------------------------
local pages = {}
local function Now() local ok, t = pcall(GetTime); return ok and Num(t) or 0 end
function ns.PlannerLvPage(spec, again)
    if type(spec) ~= "table" or type(spec.key) ~= "string" then return nil end
    local p = pages[spec.key] or {}
    pages[spec.key] = p
    local fresh = p.result ~= nil and not again and Now() - (p.t or 0) <= (spec.keep or 30)
    local lines = fresh and spec.lines(p.result) or { { left = ns:Tr("Working it out..."), tone = "faint" } }
    local w = ns:ShowList(spec.key, spec.title, lines, spec.note, spec.width or 520, spec.height or 380)
    p.window = w
    if not fresh and ns.PlannerJob then
        ns.PlannerJob(function()
            local ok, result = pcall(spec.work)
            if not ok then
                if type(ns.errors) == "table" and #ns.errors < 60 then ns.errors[#ns.errors + 1] = "Planner page " .. spec.key .. ": " .. tostring(result) end
                result = false
            end
            p.result, p.t = result, Now()
            if p.window and p.window.IsShown and ns.Yes(p.window:IsShown()) then
                ns:ShowList(spec.key, spec.title, spec.lines(p.result), spec.note, spec.width or 520, spec.height or 380)
            end
            return true
        end, "lv15:" .. spec.key)
    end
    return w
end
function ns.PlannerLvPageResult(key) return pages[key] and pages[key].result end   -- (the tests)

-- The quests in your log: { { id, name, level, complete } }.
function ns.PlannerLvLogQuests()
    local QL = C_QuestLog
    local out = {}
    if type(QL) ~= "table" or type(QL.GetNumQuestLogEntries) ~= "function" or type(QL.GetInfo) ~= "function" then return out end
    local num = Read(QL.GetNumQuestLogEntries) or 0
    for i = 1, min(num, 100) do
        local ok, info = pcall(QL.GetInfo, i)
        if ok and type(info) == "table" and not ns.Yes(info.isHeader) and Num(info.questID) then
            local id = info.questID
            local done = false
            for _, fn in ipairs({ QL.ReadyForTurnIn, QL.IsComplete }) do
                if type(fn) == "function" then
                    local okC, v = pcall(fn, id)
                    if okC and ns.Is(v, true) then done = true end
                end
            end
            out[#out + 1] = { id = id, name = Clean(info.title) or ("#" .. id), level = Num(info.level) or 0, complete = done }
        end
    end
    return out
end

-- The quests the route you follow still has (by the id the game knows them by, and their own): { [id] = true }.
local function PlannedIds()
    local st = ns.GuideState and ns.GuideState()
    local out = {}
    if not Planned(st) then return out end
    local guide = ns:GuideGet(st.name)
    local steps = type(guide) == "table" and type(guide.steps) == "table" and guide.steps or {}
    for i = tonumber(st.at) or 1, #steps do
        local q = type(steps[i]) == "table" and tonumber(steps[i].quest)
        if q then
            out[q] = true
            local m = ns.PlannerMappedId and ns.PlannerMappedId(q)
            if type(m) == "number" then out[m] = true end
        end
    end
    return out
end

------------------------------------------------------------------------------------------
-- A2: quest log clean-up
------------------------------------------------------------------------------------------
ns.PLANNER_CLEANUP_FAR = 900            -- seconds of travel (straight, at your speed) that make a quest far away
ns.PLANNER_CLEANUP_POOR = 0.4           -- experience a minute below this share of your log's middle is poor
ns.PLANNER_CLEANUP_HANDLE = 60          -- seconds counted for taking and handing in a quest

-- Rank the log. quests = { { id, name, level, xp, seconds (to do it, travel included), far, planned } }, level = yours.
-- Returns the quests worth abandoning, gray first, then far away, then poor, then the lowest rate, each with its
-- reason ("gray", "far away" or "poor experience a minute") and rate (experience a minute), and the middle rate.
function ns.PlannerCleanupRank(quests, level)
    level = tonumber(level) or 1
    local rates = {}
    for _, q in ipairs(type(quests) == "table" and quests or {}) do
        local secs = max(ns.PLANNER_CLEANUP_HANDLE, tonumber(q.seconds) or 0)
        q.rate = (tonumber(q.xp) or 0) * 60 / secs
        if (tonumber(q.xp) or 0) > 0 then rates[#rates + 1] = q.rate end
    end
    table.sort(rates)
    local middle = #rates > 0 and rates[floor((#rates + 1) / 2)] or nil
    local out = {}
    for _, q in ipairs(type(quests) == "table" and quests or {}) do
        local rank, reason
        if q.planned then
        elseif (tonumber(q.level) or 0) > 0 and q.level <= level - ns.PLANNER_GRAY_GAP then rank, reason = 1, "gray"
        elseif q.far then rank, reason = 2, "far away"
        elseif middle and #rates >= 3 and (tonumber(q.xp) or 0) > 0 and q.rate < middle * ns.PLANNER_CLEANUP_POOR then rank, reason = 3, "poor experience a minute" end
        if rank then out[#out + 1] = { id = q.id, name = q.name, level = q.level, reason = reason, rank = rank, rate = q.rate } end
    end
    table.sort(out, function(a, b)
        if a.rank ~= b.rank then return a.rank < b.rank end
        if a.rate ~= b.rate then return a.rate < b.rate end
        return (tonumber(a.id) or 0) < (tonumber(b.id) or 0)
    end)
    return out, middle
end

-- Where a quest takes you next: the hand-in when it is done, else its objectives. The nearest such spot: seconds
-- (straight line at your speed) and whether it is on another continent.
local function Distance(rec, complete, here, speed)
    if type(rec) ~= "table" or type(here) ~= "table" or not ns.PlannerWorldPos then return nil end
    local hc, hx, hy = ns.PlannerWorldPos(here.map, here.x, here.y)
    if not hc then return nil end
    local spots = {}
    if complete then spots = type(rec.ends) == "table" and rec.ends or {}
    else
        for _, o in ipairs(type(rec.objectives) == "table" and rec.objectives or {}) do
            for _, s in ipairs(type(o) == "table" and type(o.spots) == "table" and o.spots or {}) do spots[#spots + 1] = s end
        end
        if #spots == 0 then spots = type(rec.ends) == "table" and rec.ends or {} end
    end
    local best, other
    for i, s in ipairs(spots) do
        if i % 50 == 0 then ns.PlannerYield() end
        local c, x, y = ns.PlannerWorldPos(s.map, s.x, s.y)
        if c and c == hc then
            local d = ((x - hx) ^ 2 + (y - hy) ^ 2) ^ 0.5
            if not best or d < best then best = d end
        elseif c then other = true end
    end
    if best then return best / max(1, tonumber(speed) or 7), false end
    if other then return math.huge, true end
    return nil
end

local function CleanupWork()
    local ctx = ns.PlannerContext and ns.PlannerContext()
    if type(ctx) ~= "table" then return false end
    local src = ctx.source
    local planned = PlannedIds()
    local list = {}
    for _, q in ipairs(ns.PlannerLvLogQuests()) do
        ns.PlannerYield()
        local rec = type(src) == "table" and type(src.quest) == "function" and src.quest(q.id) or nil
        local secs, away = Distance(rec, q.complete, ctx.here, ctx.speed)
        local work = (type(rec) == "table" and not q.complete) and (ns.PlannerQuestTime(rec, ctx) or 0) or 0
        local xp = type(rec) == "table" and (select(3, ns.PlannerQuestXP(rec, ctx)) or rec.xp) or 0
        list[#list + 1] = { id = q.id, name = q.name, level = q.level, xp = xp,
            seconds = (secs and secs < math.huge and secs or 0) + work + ns.PLANNER_CLEANUP_HANDLE,
            far = away or (secs ~= nil and secs > ns.PLANNER_CLEANUP_FAR), planned = planned[q.id] or false }
    end
    local out, middle = ns.PlannerCleanupRank(list, ctx.level)
    return { drop = out, total = #list, middle = middle }
end

function ns.PlannerCleanupLines(r)
    if type(r) ~= "table" then return { { left = ns:Tr("The quest log can't be read just now."), tone = "dim" } } end
    local lines = {}
    if #r.drop == 0 then
        lines[1] = { left = format(ns:TrN(r.total, "Your 1 quest is worth keeping.", "All %d of your quests are worth keeping."), r.total), tone = "good" }
        return lines
    end
    lines[1] = { left = format(ns:TrN(#r.drop, "1 quest worth abandoning, of %d:", "%d quests worth abandoning, of %d:"), #r.drop, r.total), tone = "dim" }
    for _, q in ipairs(r.drop) do
        local right = q.rate and q.rate > 0 and format(ns:Tr("%d xp a minute"), floor(q.rate + 0.5)) or nil
        lines[#lines + 1] = { left = format("%s (%d): %s", q.name, tonumber(q.level) or 0, ns:Tr(q.reason)), right = right }
    end
    if r.middle then lines[#lines + 1] = { left = format(ns:Tr("Your log's middle: %d xp a minute"), floor(r.middle + 0.5)), tone = "faint" } end
    return lines
end

local CLEANUP = { key = "PlanCleanup", title = "Quest log clean-up", note = "Abandon them yourself in the quest log. Quests on your route are never named.",
    work = CleanupWork, lines = function(r) return ns.PlannerCleanupLines(r) end }
function ns:PlannerCleanupPage() return ns.PlannerLvPage(CLEANUP, true) end
ns.GuideRegisterCommand("cleanup", function() return ns:PlannerCleanupPage() and true or false end)

------------------------------------------------------------------------------------------
-- A8: group quests and how many players each needs
------------------------------------------------------------------------------------------
-- Players a quest wants: the game's suggested size for one in your log; else 5 for a group or raid quest, and for an
-- elite one by how far above you it is (at or below you 2, up to 2 above 3, more 5).
function ns.PlannerGroupSize(rec, level, suggested)
    suggested = tonumber(suggested)
    if suggested and suggested > 1 then return min(40, suggested) end
    if type(rec) ~= "table" or not (rec.elite or rec.group) or rec.dungeon then return nil end
    if rec.group and not rec.elite then return 5 end
    local above = (tonumber(rec.level) or 0) - (tonumber(level) or 0)
    if above <= 0 then return 2 elseif above <= 2 then return 3 end
    return 5
end
local function Suggested(id)
    local QL = C_QuestLog
    if type(QL) ~= "table" or type(QL.GetSuggestedGroupSize) ~= "function" then return nil end
    local sid = ns.PlannerServerId and ns.PlannerServerId(id) or nil
    if not sid then return nil end
    return Read(QL.GetSuggestedGroupSize, sid)
end

-- "route": each accept or do step of an elite or group quest (not a dungeon's) carries step.groupSize.
ns.PlannerHook("route", "groups15", function(guide, _, ctx, c)
    if type(guide) ~= "table" or type(guide.steps) ~= "table" then return end
    c = type(c) == "table" and c or ctx
    local Candidate = type(c) == "table" and type(c.candidate) == "function" and c.candidate or nil
    if not Candidate then return end
    local level = type(ctx) == "table" and tonumber(ctx.level) or 1
    for _, s in ipairs(guide.steps) do
        ns.PlannerYield()
        if type(s) == "table" and (s.kind == "accept" or s.kind == "do") and type(s.quest) == "number" then
            local rec = Candidate(s.quest)
            s.groupSize = ns.PlannerGroupSize(rec, level, Suggested(s.quest))
        end
    end
end)

-- The panel's line: a group quest on the step you are on or the next two.
-- (Its own name: ns.PlannerGroupLine is the find-a-group line's, PlannerGroup.lua, and must stay it.)
function ns.PlannerGroupSizeLine(st, steps, at)
    if not Planned(st) or type(steps) ~= "table" then return nil end
    at = tonumber(at) or 1
    for i = at, min(#steps, at + 2) do
        local s = steps[i]
        local n = type(s) == "table" and tonumber(s.groupSize)
        if n then
            local name = Clean(s.title) or ("#" .. tostring(s.quest))
            return format(ns:Tr("Group quest: %s is best with about %d players."), name, n)
        end
    end
    return nil
end
ns.GuideRegisterLine("groups15", function(st, steps, at) return ns.PlannerGroupSizeLine(st, steps, at) end)

local function GroupsWork()
    local ctx = ns.PlannerContext and ns.PlannerContext()
    local src = type(ctx) == "table" and ctx.source
    if type(src) ~= "table" or type(src.ids) ~= "function" or type(src.quest) ~= "function" then return false end
    local level = tonumber(ctx.level) or 1
    local here = ctx.here
    local hc, hx, hy
    if type(here) == "table" and ns.PlannerWorldPos then hc, hx, hy = ns.PlannerWorldPos(here.map, here.x, here.y) end
    local list = {}
    for _, id in ipairs(src.ids()) do
        ns.PlannerYield()
        local logged = ctx.onQuest(id)
        if logged or not src.inRange or src.inRange(id, level, level - 2, level + 4) then
            local rec = src.quest(id)
            if type(rec) == "table" and (rec.elite or rec.group) and not rec.dungeon and not rec.repeatable
                and (logged or (rec.doable and not ctx.done(id) and (tonumber(rec.minLevel) or 1) <= level)) then
                local n = ns.PlannerGroupSize(rec, level, logged and Suggested(id) or nil)
                local d
                local s = type(rec.starts) == "table" and rec.starts[1]
                if hc and type(s) == "table" then
                    local c, x, y = ns.PlannerWorldPos(s.map, s.x, s.y)
                    if c == hc then d = ((x - hx) ^ 2 + (y - hy) ^ 2) ^ 0.5 end
                end
                list[#list + 1] = { id = id, name = Clean(rec.name) or ("#" .. id), level = tonumber(rec.level) or 0, players = n or 2,
                    xp = tonumber(rec.xp) or 0, zone = s and ns.PlannerMapName and ns.PlannerMapName(s.map) or nil, yards = d, logged = logged }
            end
        end
    end
    -- the most experience a player first; the near ones before those on another continent at the same worth
    table.sort(list, function(a, b)
        local ra, rb = a.xp / a.players, b.xp / b.players
        if ra ~= rb then return ra > rb end
        if (a.yards ~= nil) ~= (b.yards ~= nil) then return a.yards ~= nil end
        return a.id < b.id
    end)
    return list
end
function ns.PlannerGroupsLines(list)
    if type(list) ~= "table" then return { { left = ns:Tr("Quest data is not ready yet. Questie gives the most."), tone = "dim" } } end
    if #list == 0 then return { { left = ns:Tr("No group quests at your level near you."), tone = "dim" } } end
    local lines = {}
    for i, q in ipairs(list) do
        if i > 25 then break end
        lines[#lines + 1] = { left = format("%s (%d)%s", q.name, q.level, q.logged and ("  " .. ns:Tr("in your log")) or ""),
            right = format(ns:Tr("%d players"), q.players) }
        local more = {}
        if q.xp > 0 then more[#more + 1] = format(ns:Tr("%d xp"), q.xp) end
        if q.zone then more[#more + 1] = q.zone end
        if #more > 0 then lines[#lines + 1] = { left = table.concat(more, ", "), tone = "dim", indent = 14 } end
    end
    return lines
end
local GROUPS = { key = "PlanGroups", title = "Group quests", note = "Elite and group quests at your level, the most experience a player first.",
    work = GroupsWork, lines = function(r) return ns.PlannerGroupsLines(r) end, keep = 120 }
function ns:PlannerGroupsPage() return ns.PlannerLvPage(GROUPS) end
ns.GuideRegisterCommand("groups", function() return ns:PlannerGroupsPage() and true or false end)

------------------------------------------------------------------------------------------
-- A9: escort tips. The escorts the planner knows (PlannerSource.lua's list, more added here), where each usually
-- goes wrong, and where you failed it before.
------------------------------------------------------------------------------------------
-- From memory, like the list they join: CHECK THESE IN THE GAME.
local MORE_ESCORTS = { 155, 309, 435, 648, 660, 667, 731, 836, 898, 945, 1144, 1440, 2742, 2767, 2845, 2904, 4245, 4770, 4904, 4966, 5321, 6482, 6523, 6641 }
if type(ns.PLANNER_ESCORTS) == "table" then
    for _, id in ipairs(MORE_ESCORTS) do ns.PLANNER_ESCORTS[id] = true end
end
ns.PLANNER_ESCORT_NOTES = {
    [219] = "Defias ambush on the road; stay close and pull them off him.",
    [155] = "Defias come at him along the road to Moonbrook; keep his health up.",
    [309] = "Dark Iron dwarves rush in from the far side once the crate is reached.",
    [1222] = "Murlocs and raptors on the way; Stinky walks into them.",
    [898] = "He walks slowly out of the keep; guards come in pairs at the gate.",
    [4770] = "Grimtotem attack in waves on the path down.",
    [4904] = "Three Grimtotem ambushes on the way out of the camp.",
    [2742] = "Trolls ambush at the end of the path out of the cave.",
    [836] = "The robot draws wildkin and ambushes on the long walk; rest before you start.",
    [2767] = "Yetis and an ambush near the end; the robot is slow.",
    [648] = "Two ambushes on the beach; the robot runs ahead into them.",
}
-- An escort's tip, and where you failed it before: text, or nil.
function ns.PlannerEscortTip(id, fails)
    id = tonumber(id)
    if not id then return nil end
    local parts = {}
    local note = ns.PLANNER_ESCORT_NOTES[id]
    if note then parts[#parts + 1] = ns:Tr(note) end
    local f = type(fails) == "table" and fails[id]
    if type(f) == "table" and tonumber(f.n) and f.n > 0 then
        local where = f.map and ns.PlannerMapName and ns.PlannerMapName(f.map) or "?"
        local x, y = floor(tonumber(f.x) or 0), floor(tonumber(f.y) or 0)
        if f.n == 1 then parts[#parts + 1] = format(ns:Tr("You failed it once, near %s (%d, %d)."), where, x, y)
        else parts[#parts + 1] = format(ns:Tr("You failed it %d times, last near %s (%d, %d)."), f.n, where, x, y) end
    end
    if #parts == 0 then return nil end
    return format(ns:Tr("Escort tip: %s"), table.concat(parts, " "))
end
local function Fails(create)
    local rec = ns.PlannerCharRecord and ns.PlannerCharRecord(create)
    if type(rec) ~= "table" then return nil end
    if type(rec.escortFails) ~= "table" then
        if not create then return nil end
        rec.escortFails = {}
    end
    return rec.escortFails
end
-- An escort failed where you stand: counted, with the place.
function ns.PlannerEscortFailed(id, map, x, y)
    id = tonumber(id)
    local list = id and Fails(true)
    if not list then return false end
    local f = type(list[id]) == "table" and list[id] or { n = 0 }
    f.n, f.map, f.x, f.y = (tonumber(f.n) or 0) + 1, tonumber(map), tonumber(x), tonumber(y)
    list[id] = f
    return true
end
ns.GuideRegisterLine("escort15", function(st, steps, at)
    if not Planned(st) or type(steps) ~= "table" then return nil end
    at = tonumber(at) or 1
    for i = at, min(#steps, at + (ns.PLANNER_ROUTE2_AHEAD or 2)) do
        local s = steps[i]
        local q = type(s) == "table" and (s.kind == "accept" or s.kind == "do") and tonumber(s.quest)
        if q and ns.PlannerIsEscort and ns.PlannerIsEscort({ id = q }) then return ns.PlannerEscortTip(q, Fails(false)) end
    end
    return nil
end)
-- Watch the escorts in your log: one the game marks failed is noted once (a look every 5 s, never in a fight).
do
    local told = {}
    ns:Every(5, "Planner escorts", function()
        if InCombatLockdown and InCombatLockdown() then return end
        local QL = C_QuestLog
        if not (ns.PLANNER_ESCORTS and type(QL) == "table" and type(QL.IsFailed) == "function") then return end
        local seen = {}
        for _, q in ipairs(ns.PlannerLvLogQuests()) do
            if ns.PLANNER_ESCORTS[q.id] then
                seen[q.id] = true
                local ok, failed = pcall(QL.IsFailed, q.id)
                if ok and ns.Is(failed, true) then
                    if not told[q.id] then
                        told[q.id] = true
                        local map, x, y
                        if ns.GuideHere then map, x, y = ns.GuideHere() end
                        ns.PlannerEscortFailed(q.id, Num(map), Num(x), Num(y))
                    end
                else
                    told[q.id] = nil
                end
            end
        end
        for id in pairs(told) do if not seen[id] then told[id] = nil end end
    end)
end

------------------------------------------------------------------------------------------
-- A10: bag space before the next hub
------------------------------------------------------------------------------------------
ns.PLANNER_HUB_ITEMS_LOOK = 30          -- steps looked at for the next hub

-- Items a quest puts in your bags: one slot for each item objective, and its starting item.
function ns.PlannerQuestItems(rec)
    if type(rec) ~= "table" then return 0 end
    local n = 0
    for _, o in ipairs(type(rec.objectives) == "table" and rec.objectives or {}) do
        if type(o) == "table" and o.kind == "item" then n = n + 1 end
    end
    if type(rec.fromItem) == "table" then n = n + 1 end
    return n
end
ns.PlannerHook("route", "hubItems15", function(guide, _, ctx, c)
    if type(guide) ~= "table" or type(guide.steps) ~= "table" then return end
    c = type(c) == "table" and c or ctx
    local Candidate = type(c) == "table" and type(c.candidate) == "function" and c.candidate or nil
    if not Candidate then return end
    for _, s in ipairs(guide.steps) do
        ns.PlannerYield()
        if type(s) == "table" and s.kind == "accept" and type(s.quest) == "number" then
            local n = ns.PlannerQuestItems(Candidate(s.quest))
            s.items = n > 0 and n or nil
        end
    end
end)
-- The next hub after the one you are on (within the look): its first step and the items its quests give.
function ns.PlannerNextHubItems(steps, at)
    if type(steps) ~= "table" then return nil end
    at = tonumber(at) or 1
    local cur = type(steps[at]) == "table" and steps[at].hub or nil
    local hub, first, items
    for i = at, min(#steps, at + ns.PLANNER_HUB_ITEMS_LOOK) do
        local s = steps[i]
        if type(s) == "table" and s.hub ~= nil then
            if hub == nil and s.hub ~= cur then hub, first, items = s.hub, s, 0 end
            if hub ~= nil then
                if s.hub ~= hub then break end
                items = items + (tonumber(s.items) or 0)
            end
        end
    end
    if not hub or items == 0 then return nil end
    return first, items
end
-- The line: `free` bag slots, the next hub's items. Nil when there is room.
function ns.PlannerHubBagLine(steps, at, free)
    free = tonumber(free)
    if not free then return nil end
    local first, items = ns.PlannerNextHubItems(steps, at)
    if not first or items <= free then return nil end
    local where = first.map and ns.PlannerMapName and ns.PlannerMapName(first.map) or ns:Tr("the next hub")
    return format(ns:Tr("Free %d bag slots before %s: its quests give %d items."), items - free, where, items)
end
do
    local cache, cacheAt
    ns.GuideRegisterLine("hubBags15", function(st, steps, at)
        if not Planned(st) then return nil end
        local now = Now()
        if not cacheAt or now - cacheAt > 3 then cacheAt, cache = now, ns.PlannerBagFree and ns.PlannerBagFree() end   -- (bags read every 3 s at most)
        return ns.PlannerHubBagLine(steps, at, cache)
    end)
end

------------------------------------------------------------------------------------------
-- A16: leave out small side quests (ns.db.plannerMinXP: a share of a level, in percent; 0 is off)
------------------------------------------------------------------------------------------
ns.PLANNER_MIN_XP_CHOICES = { 0, 2, 4, 6, 10 }

-- Is this record a small side quest to leave out? Not in a chain, not a class quest, not one for a reputation you
-- want, its reward known and under `pct`% of `xpMax`.
function ns.PlannerMinXPDrops(rec, xpMax, pct, keep)
    pct, xpMax = tonumber(pct) or 0, tonumber(xpMax)
    if pct <= 0 or not xpMax or xpMax <= 0 or type(rec) ~= "table" then return false end
    if type(keep) == "table" and keep[rec.id] then return false end
    if rec.nextQuest or (type(rec.pre) == "table" and #rec.pre > 0) or (type(rec.preAny) == "table" and #rec.preAny > 0) then return false end
    if rec.xpGuess then return false end
    local xp = tonumber(rec.xp)
    if not xp or xp <= 0 then return false end
    return xp < xpMax * pct / 100
end
ns.PlannerHook("candidate", "minXP15", function(rec, ctx, logged)
    if logged or type(ctx) ~= "table" then return nil end                -- (one in your log stays: you took it)
    local pct = type(ns.db) == "table" and tonumber(ns.db.plannerMinXP) or 0
    if pct <= 0 then return nil end
    if ctx.minXPKeep == nil then
        local keep = {}
        for _, e in ipairs(type(ctx.classQuests) == "table" and ctx.classQuests or {}) do if type(e) == "table" and e.id then keep[e.id] = true end end
        ctx.minXPKeep = keep
    end
    if type(rec.reputation) == "table" and type(ctx.repGoals) == "table" then
        for _, e in ipairs(rec.reputation) do if type(e) == "table" and ctx.repGoals[e[1]] then return nil end end
    end
    if ns.PlannerMinXPDrops(rec, ctx.xpMax, pct, ctx.minXPKeep) then return false end
    return nil
end)

ns.FolderFileDone("planner", "Planner15LvLog.lua")
