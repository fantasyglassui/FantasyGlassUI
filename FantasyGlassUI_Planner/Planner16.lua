local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
------------------------------------------------------------------------------------------
-- (16.0) The route planner, batch E:
--   * Group route code (2; /fgui guide groupcode [add <code>|clear]): your level and the quests in your log as a
--     short code to copy and paste in chat yourself; paste your friends' codes back with add, and while any are
--     added (ns.db.plannerGroupCode, on from the first add until clear) the route keeps only the quests in your log
--     that everyone has, and new quests every one of you can take. Nothing is ever sent for you.
--   * Skip list with reasons (3; /fgui guide skips): the quests you told the planner to skip, each with a reason
--     you choose by clicking (kept per character with the day you skipped it), and Suggest again.
--   * Planned against played (6; /fgui guide planvs [today], ns.db.plannerReplayPlan): each plan you followed is
--     noted (its experience an hour and its zones); the page sets that against the path you really took, the time
--     lost standing and the time spent in zones no plan went to.
--   * Level-up preview (7; /fgui guide nextlevel): what your class trainer teaches at your next level (from the
--     trainer's list as you last opened it, recorded by FantasyGlassUI/Packs16E.lua with ns.db.plannerNextTrain),
--     and the class trainer on your route, else the nearest one.
--   * Choose your zone (8; /fgui guide comparezones [zone] / [zone]): two zones side by side: quests open to you,
--     their experience, the travel there, and the experience an hour you made there.
--   * Hand-ins batched (9; ns.db.plannerTurninBatch): a later hand-in at the very same quest giver, of a quest that
--     is already done, is moved up beside the first, so one visit hands in all.
--   * A lighter route for alts (10; ns.db.plannerAltLight): quests in zones where your other characters spent two
--     hours or more count for less, so the route leans to zones you have not played to death.
-- Advice only: nothing here accepts, hands in, buys or travels for you.
------------------------------------------------------------------------------------------
local format, floor, max, min = string.format, math.floor, math.max, math.min
local ipairs, pairs, type, tonumber, tostring, pcall = ipairs, pairs, type, tonumber, tostring, pcall

local function Num(v)
    if ns:IsSecret(v) or type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return nil end
    return v
end
local function Str(v)
    if ns:IsSecret(v) or type(v) ~= "string" or v == "" then return nil end
    return v
end
local function Clean(s)
    s = Str(s)
    if not s then return nil end
    s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("[|\r\n]", " "):gsub("^%s+", ""):gsub("%s+$", "")
    return s ~= "" and s or nil
end
local function Rec(create) return ns.PlannerCharRecord and ns.PlannerCharRecord(create) or nil end
local function Zone(map) return map and ns.PlannerMapName and ns.PlannerMapName(map) or "?" end
local function ZoneOf(map, x, y)
    map = tonumber(map)
    if not map then return nil end
    local z = ns.PlannerZoneAt and ns.PlannerZoneAt(map, x, y)
    if z then return z end
    local chain = ns.PlannerZoneMaps and ns.PlannerZoneMaps(map) or { map }
    return chain[#chain]
end
local function Today() return ns.Today and ns.Today() or 0 end
local function Now()
    local ok, t = pcall(time)
    return ok and Num(t) or 0
end
local function Replan(why) if ns.PlannerReplan then pcall(ns.PlannerReplan, ns, why) end end
local function Span(s)
    s = floor(tonumber(s) or 0)
    if s >= 3600 then return format(ns:Tr("%d h %d min"), floor(s / 3600), floor(s % 3600 / 60)) end
    return format(ns:Tr("%d min"), max(0, floor(s / 60)))
end
local function Big(n)
    n = floor(tonumber(n) or 0)
    if n >= 10000 then return format("%.1fk", n / 1000) end
    return tostring(n)
end
local function Accent(text) return ns:AccentHex() .. text .. "|r" end

------------------------------------------------------------------------------------------
-- 2: the group route code
------------------------------------------------------------------------------------------
ns.PLANNER_CODE_MAX = 40                -- quests a code carries at most
local DIGITS = "0123456789abcdefghijklmnopqrstuvwxyz"
local function To36(n)
    n = floor(n)
    if n <= 0 then return "0" end
    local s = ""
    while n > 0 do
        local d = n % 36
        s = DIGITS:sub(d + 1, d + 1) .. s
        n = floor(n / 36)
    end
    return s
end
-- "FGQ1-<level>-<ids in base 36, joined by dots>".
function ns.PlannerGroupCodeMake(level, ids)
    level = max(1, min(99, floor(tonumber(level) or 1)))
    local list, seen = {}, {}
    for _, id in ipairs(type(ids) == "table" and ids or {}) do
        id = Num(id)
        if id and id > 0 and id == floor(id) and not seen[id] then seen[id] = true; list[#list + 1] = id end
    end
    table.sort(list)
    local parts = {}
    for i = 1, min(#list, ns.PLANNER_CODE_MAX) do parts[i] = To36(list[i]) end
    return "FGQ1-" .. level .. "-" .. table.concat(parts, ".")
end
-- A code back: { level, ids = { [id] = true }, n }, or nil when it is not one.
function ns.PlannerGroupCodeRead(code)
    if Str(code) == nil then return nil end
    local level, body = code:match("FGQ1%-(%d+)%-([%w%.]*)")
    level = tonumber(level)
    if not level or level < 1 or level > 99 or #body > 400 then return nil end
    local ids, n = {}, 0
    for part in body:gmatch("[^%.]+") do
        local id = tonumber(part:lower(), 36)
        if not id or id <= 0 then return nil end
        if not ids[id] then ids[id] = true; n = n + 1 end
        if n > ns.PLANNER_CODE_MAX then return nil end
    end
    return { level = level, ids = ids, n = n }
end
local codes = {}                         -- the codes added this session: { { level, ids, n, code } }
function ns.PlannerGroupCodes() return codes end
-- The lowest level of the group (you and every code).
function ns.PlannerGroupLowest(myLevel, list)
    local low = tonumber(myLevel) or 1
    for _, c in ipairs(type(list) == "table" and list or {}) do low = min(low, tonumber(c.level) or low) end
    return low
end
-- May the route keep this quest when planning with `list` (the friends' codes)? logged: it is in your log.
-- A quest from your log only when every code has it too; a new one only when the lowest of you can take it.
function ns.PlannerGroupAllows(rec, logged, list, lowest)
    if type(rec) ~= "table" or type(list) ~= "table" or #list == 0 then return true end
    local id = tonumber(rec.id)
    if logged then
        for _, c in ipairs(list) do
            if not (id and type(c.ids) == "table" and c.ids[id]) then return false end
        end
        return true
    end
    if (tonumber(rec.minLevel) or 1) > (tonumber(lowest) or 1) then return false end
    return true
end
ns.PlannerHook("context", "groupCode16", function(ctx)
    if type(ctx) ~= "table" or not (ns.db and ns.db.plannerGroupCode == true) or #codes == 0 then return end
    ctx.groupCodes = codes
    ctx.groupLowest = ns.PlannerGroupLowest(ctx.level, codes)
end)
ns.PlannerHook("candidate", "groupCode16", function(rec, ctx, logged)
    if type(ctx) ~= "table" or not ctx.groupCodes then return nil end
    if ns.PlannerGroupAllows(rec, logged, ctx.groupCodes, ctx.groupLowest) == false then return false end
    return nil
end)
local function MyCode()
    local ids = {}
    for _, q in ipairs(ns.PlannerLvLogQuests and ns.PlannerLvLogQuests() or {}) do ids[#ids + 1] = q.id end
    local ok, level = pcall(UnitLevel, "player")
    return ns.PlannerGroupCodeMake(ok and Num(level) or 1, ids), #ids
end
function ns:PlannerGroupCodePage(rest)
    rest = ns.Trim(type(rest) == "string" and not ns:IsSecret(rest) and rest or "")
    local word, arg = rest:match("^(%S*)%s*(.*)$")
    word = (word or ""):lower()
    if word == "add" then
        local c = ns.PlannerGroupCodeRead(arg)
        if not c then ns:Print("That is not a group route code: it starts with FGQ1-."); return false end
        for _, old in ipairs(codes) do if old.code == arg then ns:Print("That code is added already."); return true end end
        if #codes >= 4 then ns:Print("A group has at most five players: clear the codes first."); return false end
        c.code = arg
        codes[#codes + 1] = c
        ns.db.plannerGroupCode = true
        ns:Print("Code added: the route now keeps the quests every one of you has, and new ones all of you can take.")
        Replan("settings")
        return true
    elseif word == "clear" or word == "off" then
        for i = #codes, 1, -1 do codes[i] = nil end
        ns.db.plannerGroupCode = false
        ns:Print("Group route codes cleared: the route is your own again.")
        Replan("settings")
        return true
    end
    local code, n = MyCode()
    local lines = {
        ns:Tr("Your group route code (copy it and paste it in chat yourself):"), "", code, "",
        format(ns:Tr("It carries your level and %d quests from your log."), min(n, ns.PLANNER_CODE_MAX)),
        ns:Tr("Each friend types /fgui guide groupcode add and your code; you add each of theirs the same way."),
        ns:Tr("/fgui guide groupcode clear makes the route your own again."),
    }
    if #codes > 0 then
        lines[#lines + 1] = ""
        lines[#lines + 1] = format(ns:Tr("Planning with %d codes: the lowest level is %d."), #codes, ns.PlannerGroupLowest(UnitLevel and UnitLevel("player") or 1, codes))
    end
    if ns.ShowTextWindow then ns:ShowTextWindow(ns:Tr("Group route code"), table.concat(lines, "\n")) end
    return true
end
ns.GuideRegisterCommand("groupcode", function(rest) return ns:PlannerGroupCodePage(rest) and true or false end)

------------------------------------------------------------------------------------------
-- 3: the skip list, with reasons (rec.skipWhy16 = { [questID] = { r = reason key, d = day } })
------------------------------------------------------------------------------------------
ns.PLANNER_SKIP_REASONS = { "none", "hard", "far", "group", "dull", "broken", "later" }
ns.PLANNER_SKIP_REASON_TEXT = {
    none = "No reason given (click to choose)", hard = "Too hard for me", far = "Too far out of the way", group = "Needs a group",
    dull = "Not worth the time", broken = "Broken or bugged", later = "Saving it for later",
}
function ns.PlannerSkipReasonNext(key)
    local list = ns.PLANNER_SKIP_REASONS
    for i, k in ipairs(list) do if k == key then return list[i % #list + 1] end end
    return list[2]
end
-- The skip list with what was kept for each: { { id, name, reason, day } }, by name. why = rec.skipWhy16.
function ns.PlannerSkipRows(skip, why, name)
    local out = {}
    for id, kept in pairs(type(skip) == "table" and skip or {}) do
        if type(id) == "number" then
            local w = type(why) == "table" and type(why[id]) == "table" and why[id] or {}
            local n = (name and name(id)) or (type(kept) == "string" and kept) or ("#" .. id)
            out[#out + 1] = { id = id, name = n, reason = ns.PLANNER_SKIP_REASON_TEXT[w.r] and w.r or "none", day = tonumber(w.d) }
        end
    end
    table.sort(out, function(a, b) if a.name ~= b.name then return a.name < b.name end return a.id < b.id end)
    return out
end
local function QuestTitle(id)
    local QL = C_QuestLog
    local ok, t = pcall(function() return QL and QL.GetTitleForQuestID and QL.GetTitleForQuestID(id) end)
    return ok and Clean(t) or nil
end
function ns:PlannerSkipsPage()
    local rec = Rec(false)
    local skip = ns.PlannerSkipList and ns.PlannerSkipList() or {}
    -- a quest skipped since the last look gets today's day
    if rec and next(skip) then
        rec.skipWhy16 = type(rec.skipWhy16) == "table" and rec.skipWhy16 or {}
        for id in pairs(skip) do
            if type(id) == "number" and type(rec.skipWhy16[id]) ~= "table" then rec.skipWhy16[id] = { r = "none", d = Today() } end
        end
        for id in pairs(rec.skipWhy16) do if skip[id] == nil then rec.skipWhy16[id] = nil end end
    end
    local rows = ns.PlannerSkipRows(skip, rec and rec.skipWhy16, QuestTitle)
    local lines = {}
    for _, r in ipairs(rows) do
        local day = r.day and format("%04d-%02d-%02d", floor(r.day / 10000), floor(r.day / 100) % 100, r.day % 100) or ""
        lines[#lines + 1] = { left = r.name, right = day, tone = "@accent" }
        lines[#lines + 1] = { left = ns:Tr(ns.PLANNER_SKIP_REASON_TEXT[r.reason]), tone = r.reason == "none" and "faint" or "dim", indent = 14,
            click = function()
                local mine = Rec(true)
                if not mine then return end
                mine.skipWhy16 = type(mine.skipWhy16) == "table" and mine.skipWhy16 or {}
                local w = type(mine.skipWhy16[r.id]) == "table" and mine.skipWhy16[r.id] or { d = Today() }
                w.r = ns.PlannerSkipReasonNext(w.r or "none")
                mine.skipWhy16[r.id] = w
                ns:PlannerSkipsPage()
            end }
        lines[#lines + 1] = { left = ns:Tr("Suggest again"), action = true, indent = 14, click = function()
            if ns.PlannerSkip then ns.PlannerSkip(r.id, false) end
            ns:PlannerSkipsPage()
        end }
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("You have not skipped a quest. A step's menu has Never suggest this quest."), tone = "dim", wrap = true } end
    return ns:ShowList("PlanSkips16", "Quests you skipped, and why", lines, "Click a reason to change it. Kept for this character.", 460, 400)
end
ns.GuideRegisterCommand("skips", function() return ns:PlannerSkipsPage() and true or false end)

------------------------------------------------------------------------------------------
-- 6: planned against played (rec.plans16 = { [day] = { { t, s, xp, z = { [zone] = true } } } }, today and yesterday)
------------------------------------------------------------------------------------------
ns.PLANNER_PLANS_PER_DAY = 40
function ns.PlannerPlanNote(store, day, summary, at)
    if type(store) ~= "table" or type(summary) ~= "table" then return false end
    local s, xp = Num(summary.seconds), Num(summary.xp)
    if not (s and xp) or s <= 0 then return false end
    local z = {}
    for _, t in ipairs(type(summary.taken) == "table" and summary.taken or {}) do
        local map = type(t) == "table" and Num(t.map)
        if map then z[map] = true end
    end
    if Num(summary.zone) then z[summary.zone] = true end
    local list = type(store[day]) == "table" and store[day] or {}
    store[day] = list
    list[#list + 1] = { t = at, s = s, xp = xp, z = z }
    while #list > ns.PLANNER_PLANS_PER_DAY do table.remove(list, 1) end
    for d in pairs(store) do if type(d) ~= "number" or ns.DaysBetween(d, day) > 1 then store[d] = nil end end
    return true
end
-- plans = a day's notes; r = ns.PlannerReplay(points); zoneOf(map) -> zone. Returns { planned (xp an hour, the middle of
-- the plans), played (xp an hour), stalled (seconds), away = { { zone, s } } (time in zones no plan went to), awayS, n }.
function ns.PlannerPlanVsPlayed(plans, r, zoneOf)
    local rates, inPlan = {}, {}
    for _, p in ipairs(type(plans) == "table" and plans or {}) do
        if type(p) == "table" and Num(p.s) and p.s > 0 and Num(p.xp) then rates[#rates + 1] = p.xp / p.s * 3600 end
        for map in pairs(type(p) == "table" and type(p.z) == "table" and p.z or {}) do
            local z = zoneOf and zoneOf(map) or map
            if z then inPlan[z] = true end
        end
    end
    table.sort(rates)
    local out = { n = #rates, stalled = 0, away = {}, awayS = 0 }
    if #rates > 0 then out.planned = rates[floor((#rates + 1) / 2)] end
    if type(r) ~= "table" then return out end
    local xp = 0
    for _, z in ipairs(type(r.zones) == "table" and r.zones or {}) do xp = xp + (tonumber(z.xp) or 0) end
    if (tonumber(r.s) or 0) > 0 then out.played = xp / r.s * 3600 end
    for _, s in ipairs(type(r.stalls) == "table" and r.stalls or {}) do out.stalled = out.stalled + (tonumber(s.s) or 0) end
    if next(inPlan) then
        local by = {}
        for _, z in ipairs(type(r.zones) == "table" and r.zones or {}) do
            local zone = zoneOf and zoneOf(z.map) or z.map
            if zone and not inPlan[zone] then by[zone] = (by[zone] or 0) + (tonumber(z.s) or 0) end
        end
        for zone, s in pairs(by) do
            if s >= 300 then out.away[#out.away + 1] = { zone = zone, s = s }; out.awayS = out.awayS + s end
        end
        table.sort(out.away, function(a, b) return a.s > b.s end)
    end
    return out
end
ns.PlannerHook("applied", "planVs16", function(_, summary)
    if not (ns.db and ns.db.plannerReplayPlan == true) then return end
    local rec = Rec(true)
    if not rec then return end
    rec.plans16 = type(rec.plans16) == "table" and rec.plans16 or {}
    ns.PlannerPlanNote(rec.plans16, Today(), summary, Now())
end)
function ns.PlannerPlanVsLines(v)
    local lines = {}
    if type(v) ~= "table" or (not v.planned and not v.played) then
        lines[1] = { left = ns:Tr(ns.db and ns.db.plannerReplayPlan == true and "Nothing to compare for that day yet: plans and your path are kept as you play."
            or "Switch on Planned against played (Quests and map) to keep each plan you follow."), tone = "dim", wrap = true }
        return lines
    end
    if v.planned then lines[#lines + 1] = { left = ns:Tr("The plans expected"), right = format(ns:Tr("%s xp an hour"), Big(v.planned)) } end
    if v.played then
        local tone = v.planned and (v.played >= v.planned * 0.9 and "good" or "bad") or nil
        lines[#lines + 1] = { left = ns:Tr("You made"), right = format(ns:Tr("%s xp an hour"), Big(v.played)), tone = tone }
    end
    if v.planned and v.played and v.planned > 0 then
        local pct = floor(v.played / v.planned * 100 + 0.5)
        lines[#lines + 1] = { left = format(ns:Tr("%d%% of the planned pace"), pct), tone = "dim", indent = 14 }
    end
    lines[#lines + 1] = { left = ns:Tr("Time lost standing (ten minutes or more with no experience)"), right = Span(v.stalled), wrap = true }
    if #v.away > 0 then
        lines[#lines + 1] = { left = ns:Tr("Time in zones no plan went to"), right = Span(v.awayS), wrap = true }
        for i, a in ipairs(v.away) do
            if i > 6 then break end
            lines[#lines + 1] = { left = Zone(a.zone), right = Span(a.s), indent = 14 }
        end
    end
    lines[#lines + 1] = { left = ns:Tr("Route replay"), action = true, click = function() if ns.PlannerReplayPage then ns:PlannerReplayPage() end end }
    return lines
end
function ns:PlannerPlanVsPage(rest)
    local today = type(rest) == "string" and rest:lower():match("today") ~= nil
    local trail = ns.PlannerTrailOf and ns.PlannerTrailOf() or nil
    local day
    if today then day = Today() elseif type(trail) == "table" then
        for d, pts in pairs(trail) do if type(d) == "number" and d < Today() and type(pts) == "table" and (not day or d > day) then day = d end end
    end
    local rec = Rec(false)
    local plans = day and rec and type(rec.plans16) == "table" and rec.plans16[day] or nil
    local r = (day and type(trail) == "table" and ns.PlannerReplay) and ns.PlannerReplay(trail[day]) or nil
    local v = ns.PlannerPlanVsPlayed(plans, r, function(map) return ZoneOf(map) end)
    return ns:ShowList("PlanVs16", today and "Planned against played: today" or "Planned against played: yesterday", ns.PlannerPlanVsLines(v),
        "The pace your plans expected against the pace you made, and where the time went.", 480, 340)
end
ns.GuideRegisterCommand("planvs", function(rest) return ns:PlannerPlanVsPage(rest) and true or false end)

------------------------------------------------------------------------------------------
-- 7: level-up preview (ns.root.trainList16[char] = { at, level, list = { { n = name, r = rank, l = level } } })
------------------------------------------------------------------------------------------
-- What the trainer teaches at `level`: { { n, r } }, and how many are still to learn below it.
function ns.PlannerTrainAt(list, level)
    local at, below = {}, 0
    level = tonumber(level) or 0
    for _, s in ipairs(type(list) == "table" and list or {}) do
        local l = type(s) == "table" and tonumber(s.l)
        if l and Str(s.n) then
            if l == level then at[#at + 1] = { n = s.n, r = Str(s.r) }
            elseif l < level and s.c == "available" then below = below + 1 end
        end
    end
    table.sort(at, function(a, b) return a.n < b.n end)
    return at, below
end
-- The class trainer step of the route you follow ({ step, at }), or nil.
local function RouteTrainer()
    local st = ns.GuideState and ns.GuideState()
    if not (ns.PlannerIsPlanned and ns.PlannerIsPlanned(st)) then return nil end
    local guide = ns:GuideGet(st.name)
    local steps = type(guide) == "table" and type(guide.steps) == "table" and guide.steps or {}
    for i = tonumber(st.at) or 1, #steps do
        local s = steps[i]
        if type(s) == "table" and s.kind == "train" and type(s.stopKey) == "string" and s.stopKey:find("^classTrainer") then return s, i end
    end
    return nil
end
local function NearestTrainer()
    local ctx = ns.PlannerContext and ns.PlannerContext()
    if type(ctx) ~= "table" or type(ctx.here) ~= "table" or not ns.PlannerPlaces or not ns.PlannerWorldPos then return nil end
    local c1, x1, y1 = ns.PlannerWorldPos(ctx.here.map, ctx.here.x, ctx.here.y)
    local best, bestD
    for _, p in ipairs(ns.PlannerPlaces(ctx, "classTrainer")) do
        local c2, x2, y2 = ns.PlannerWorldPos(p.map, p.x, p.y)
        if c1 and c2 and c1 == c2 then
            local d = ((x1 - x2) ^ 2 + (y1 - y2) ^ 2) ^ 0.5
            if not bestD or d < bestD then best, bestD = p, d end
        end
    end
    return best, bestD
end
function ns:PlannerNextLevelPage()
    local ok, level = pcall(UnitLevel, "player")
    level = ok and Num(level) or 1
    local store = type(ns.root) == "table" and type(ns.root.trainList16) == "table" and ns.root.trainList16[ns:CharKey()] or nil
    local lines = {}
    if type(store) ~= "table" or type(store.list) ~= "table" then
        lines[1] = { left = ns:Tr(ns.db and ns.db.plannerNextTrain == true and "Open your class trainer once: its list says what each level teaches."
            or "Switch on Level-up preview (Quests and map), then open your class trainer once."), tone = "dim", wrap = true }
    else
        local at, below = ns.PlannerTrainAt(store.list, level + 1)
        lines[#lines + 1] = { left = Accent(format(ns:Tr("At level %d your trainer teaches"), level + 1)) }
        for _, s in ipairs(at) do lines[#lines + 1] = { left = s.r and format("%s (%s)", s.n, s.r) or s.n, indent = 14 } end
        if #at == 0 then lines[#lines + 1] = { left = ns:Tr("Nothing new at that level."), tone = "dim", indent = 14 } end
        if below > 0 then lines[#lines + 1] = { left = format(ns:Tr("%d still to learn at your level when you last looked."), below), tone = "bad", wrap = true } end
        if Num(store.at) then lines[#lines + 1] = { left = format(ns:Tr("Trainer list from %s."), ns.Ago(Now() - store.at)), tone = "faint" } end
    end
    lines[#lines + 1] = { left = "" }
    local step, i = RouteTrainer()
    if step then
        local okT, text = pcall(ns.GuideStepBase, step)
        lines[#lines + 1] = { left = format(ns:Tr("On your route: step %d, %s"), i, (okT and Clean(text)) or Clean(step.title) or Zone(step.map)), wrap = true,
            click = function() if ns.SetWaypoint and step.map then pcall(ns.SetWaypoint, ns, step.x or 0, step.y or 0, Clean(step.title) or "", step.map, true) end end }
    else
        local p = NearestTrainer()
        if p then
            lines[#lines + 1] = { left = format(ns:Tr("Nearest class trainer: %s, %s"), Clean(p.name) or "?", Zone(p.map)), wrap = true,
                click = function() if ns.SetWaypoint then pcall(ns.SetWaypoint, ns, p.x, p.y, Clean(p.name) or "", p.map, true) end end }
        else
            lines[#lines + 1] = { left = ns:Tr("No class trainer known near you (needs Questie)."), tone = "dim" }
        end
    end
    return ns:ShowList("PlanNextLevel16", "Your next level", lines, "Click the trainer to point the arrow at it.", 440, 340)
end
ns.GuideRegisterCommand("nextlevel", function() return ns:PlannerNextLevelPage() and true or false end)

------------------------------------------------------------------------------------------
-- 8: choose your zone: two zones side by side
------------------------------------------------------------------------------------------
-- The experience an hour you (and your other characters) made in each zone: days = root.plannerDays (every character).
function ns.PlannerZoneRates(allDays, zoneOf)
    local by = {}
    for _, days in pairs(type(allDays) == "table" and allDays or {}) do
        for _, d in pairs(type(days) == "table" and days or {}) do
            for map, z in pairs(type(d) == "table" and type(d.z) == "table" and d.z or {}) do
                local zone = zoneOf and zoneOf(map) or map
                if zone and type(z) == "table" then
                    local e = by[zone] or { s = 0, xp = 0 }
                    e.s, e.xp = e.s + (tonumber(z.s or z[1]) or 0), e.xp + (tonumber(z.xp or z[2]) or 0)
                    by[zone] = e
                end
            end
        end
    end
    local out = {}
    for zone, e in pairs(by) do if e.s >= 600 then out[zone] = { rate = e.xp / e.s * 3600, s = e.s } end end
    return out
end
-- Find a zone by the start of its name among `maps` (a list of map ids): the map, or nil.
function ns.PlannerZoneByName(text, maps, name)
    text = Str(text) and ns.Trim(text):lower() or nil
    if not text or text == "" then return nil end
    local best
    for _, map in ipairs(type(maps) == "table" and maps or {}) do
        local n = name(map)
        n = Str(n) and n:lower() or nil
        if n == text then return map end
        if n and not best and n:find(text, 1, true) == 1 then best = map end
    end
    return best
end
local function KnownZones(ctx)
    local seen, out = {}, {}
    local function Add(map)
        local z = ZoneOf(map)
        if z and not seen[z] then seen[z] = true; out[#out + 1] = z end
    end
    if type(ctx) == "table" and type(ctx.here) == "table" then
        Add(ctx.here.map)
        local here = ZoneOf(ctx.here.map, ctx.here.x, ctx.here.y)
        local info = here and C_Map and C_Map.GetMapInfo and select(2, pcall(C_Map.GetMapInfo, here))
        local parent = type(info) == "table" and Num(info.parentMapID)
        if parent and C_Map.GetMapChildrenInfo then
            local okC, kids = pcall(C_Map.GetMapChildrenInfo, parent, 3)
            for _, k in ipairs(okC and type(kids) == "table" and kids or {}) do if type(k) == "table" and Num(k.mapID) then Add(k.mapID) end end
        end
    end
    for _, days in pairs(type(ns.root) == "table" and type(ns.root.plannerDays) == "table" and ns.root.plannerDays or {}) do
        for _, d in pairs(type(days) == "table" and days or {}) do
            for map in pairs(type(d) == "table" and type(d.z) == "table" and d.z or {}) do if Num(map) then Add(map) end end
        end
    end
    return out
end
local compareWant = { "", "" }
-- One zone's facts: { zone, open, xp, travel (seconds, or nil), rate (xp an hour, or nil) }.
local function ZoneFacts(ctx, zone, rates)
    local src = ctx.source
    local f = { zone = zone, open = 0, xp = 0 }
    local level = tonumber(ctx.level) or 1
    local skip = type(ctx.skip) == "table" and ctx.skip or {}
    local spot
    for _, id in ipairs(src.mapQuests(zone) or {}) do
        ns.PlannerYield()
        local q = src.quest(id)
        if type(q) == "table" and not q.repeatable and not ctx.done(id) then
            local reason = ns.PlannerLeftReason and ns.PlannerLeftReason(q, { level = level, lo = ctx.windowLo, hi = ctx.windowHi,
                logged = ctx.onQuest(id), skipped = skip[id] ~= nil, group = ns.db and ns.db.plannerGroup, avoidPvP = not (ns.db and ns.db.plannerAvoidPvP == false), xpMax = ctx.xpMax, preDone = true })
            if reason == "far" or reason == "logged" or reason == "small" then
                f.open, f.xp = f.open + 1, f.xp + (tonumber(q.xp) or 0)
                if not spot and type(q.starts) == "table" then spot = q.starts[1] end
            end
        end
    end
    if spot and ns.PlannerTravel then
        local okT, best = pcall(ns.PlannerTravel, ctx.here, spot, ctx)
        f.travel = okT and Num(best) or nil
    end
    local r = rates[zone]
    f.rate = r and r.rate or nil
    return f
end
local function CompareWork()
    local ctx = ns.PlannerContext and ns.PlannerContext()
    local src = type(ctx) == "table" and ctx.source
    if type(src) ~= "table" or src.kind ~= "questie" or type(src.mapQuests) ~= "function" or type(ctx.here) ~= "table" then return false end
    local zones = KnownZones(ctx)
    local here = ZoneOf(ctx.here.map, ctx.here.x, ctx.here.y)
    local a = ns.PlannerZoneByName(compareWant[1], zones, Zone) or here
    local b = ns.PlannerZoneByName(compareWant[2], zones, Zone)
    if not b then
        -- the zone the route goes to next, else the one you made the most experience an hour in
        local st = ns.GuideState and ns.GuideState()
        local guide = st and ns.PlannerIsPlanned and ns.PlannerIsPlanned(st) and ns:GuideGet(st.name)
        for i = st and tonumber(st.at) or 1, type(guide) == "table" and type(guide.steps) == "table" and #guide.steps or 0 do
            local s = guide.steps[i]
            local z = type(s) == "table" and s.map and ZoneOf(s.map, s.x, s.y)
            if z and z ~= a then b = z; break end
        end
    end
    local rates = ns.PlannerZoneRates(type(ns.root) == "table" and ns.root.plannerDays, function(map) return ZoneOf(map) end)
    if not b then
        local best
        for z, r in pairs(rates) do if z ~= a and (not best or r.rate > rates[best].rate) then best = z end end
        b = best
    end
    if not a or not b or a == b then return { none = true } end
    return { ZoneFacts(ctx, a, rates), ZoneFacts(ctx, b, rates) }
end
function ns.PlannerCompareLines(r)
    if type(r) ~= "table" then return { { left = ns:Tr("Comparing zones needs Questie's quest data, outdoors."), tone = "dim", wrap = true } } end
    if r.none then return { { left = ns:Tr("Name two zones: /fgui guide comparezones Westfall / Redridge Mountains."), tone = "dim", wrap = true } } end
    local A, B = r[1], r[2]
    local lines = { { left = Accent(Zone(A.zone)), right = Accent(Zone(B.zone)) } }
    local function Row(label, a, b, better)
        lines[#lines + 1] = { left = ns:Tr(label), tone = "dim" }
        local ta, tb = a or "-", b or "-"
        if better == "a" then ta = ns:SignalHex("good") .. ta .. "|r" elseif better == "b" then tb = ns:SignalHex("good") .. tb .. "|r" end
        lines[#lines + 1] = { left = ta, right = tb, indent = 14 }
    end
    local function Better(x, y, low)
        if not x or not y or x == y then return nil end
        if low then return x < y and "a" or "b" end
        return x > y and "a" or "b"
    end
    Row("Quests open to you", tostring(A.open), tostring(B.open), Better(A.open, B.open))
    Row("Their experience", Big(A.xp), Big(B.xp), Better(A.xp, B.xp))
    Row("Travel there", A.travel and Span(A.travel) or nil, B.travel and Span(B.travel) or nil, Better(A.travel, B.travel, true))
    Row("Experience an hour you made there", A.rate and Big(A.rate) or nil, B.rate and Big(B.rate) or nil, Better(A.rate, B.rate))
    local pick = (A.xp - B.xp) + ((A.rate or 0) - (B.rate or 0)) - ((A.travel or 0) - (B.travel or 0)) * 2
    lines[#lines + 1] = { left = "" }
    lines[#lines + 1] = { left = format(ns:Tr("On these numbers: %s."), Zone(pick >= 0 and A.zone or B.zone)), tone = "@accent", wrap = true }
    return lines
end
local COMPARE = { key = "PlanCompare16", title = "Choose your zone", note = "Quests you could do now, travel from where you stand, and your own pace there.",
    work = CompareWork, lines = function(r) return ns.PlannerCompareLines(r) end, keep = 0, width = 480, height = 320 }
function ns:PlannerCompareZonesPage(rest)
    rest = ns.Trim(type(rest) == "string" and not ns:IsSecret(rest) and rest or "")
    local a, b = rest:match("^(.-)%s*/%s*(.-)$")
    if not a then a, b = rest, "" end
    compareWant[1], compareWant[2] = a or "", b or ""
    if not ns.PlannerLvPage then return nil end
    return ns.PlannerLvPage(COMPARE, true)
end
ns.GuideRegisterCommand("comparezones", function(rest) return ns:PlannerCompareZonesPage(rest) and true or false end)

------------------------------------------------------------------------------------------
-- 9: hand-ins batched at the same quest giver
------------------------------------------------------------------------------------------
ns.PLANNER_BATCH_NEAR = 0.6             -- map units (percent of the map) that count as the same quest giver
-- Move each later hand-in at the same spot as an earlier one up beside it, when ready(questID) says it is done.
-- Returns how many moved.
function ns.PlannerBatchTurnins(steps, ready)
    if type(steps) ~= "table" or type(ready) ~= "function" then return 0 end
    local moved, i = 0, 1
    while i <= #steps do
        local s = steps[i]
        if type(s) == "table" and s.kind == "turnin" and Num(s.map) and Num(s.x) and Num(s.y) then
            local put = i + 1
            local j = i + 1
            while j <= #steps do
                local t = steps[j]
                if type(t) == "table" and t.kind == "turnin" and t.map == s.map and Num(t.x) and Num(t.y)
                    and math.abs(t.x - s.x) <= ns.PLANNER_BATCH_NEAR and math.abs(t.y - s.y) <= ns.PLANNER_BATCH_NEAR and t.quest and ready(t.quest) then
                    if j ~= put then
                        table.remove(steps, j)
                        table.insert(steps, put, t)
                        moved = moved + 1
                    end
                    put = put + 1
                end
                j = j + 1
            end
            i = put
        else
            i = i + 1
        end
    end
    return moved
end
ns.PlannerHook("route", "turninBatch16", function(guide, summary, ctx)
    if not (ns.db and ns.db.plannerTurninBatch == true) or type(guide) ~= "table" or type(ctx) ~= "table" then return end
    local onQuest, isReady = ctx.onQuest, ctx.ready
    if type(onQuest) ~= "function" or type(isReady) ~= "function" then return end
    local n = ns.PlannerBatchTurnins(guide.steps, function(q) return onQuest(q) and isReady(q) == true end)
    if n > 0 and type(summary) == "table" then summary.batched16 = n end
end)

------------------------------------------------------------------------------------------
-- 10: a lighter route for alts
------------------------------------------------------------------------------------------
ns.PLANNER_ALT_ZONE_SECONDS = 7200      -- time another character spent in a zone for it to count as done
ns.PLANNER_ALT_SHARE = 0.4              -- what a quest there loses of its worth
-- The zones your other characters spent `limit` seconds or more in: { [zone] = true }. allDays = root.plannerDays.
function ns.PlannerAltZones(allDays, me, zoneOf, limit)
    limit = tonumber(limit) or ns.PLANNER_ALT_ZONE_SECONDS
    local by = {}
    for char, days in pairs(type(allDays) == "table" and allDays or {}) do
        if char ~= me then
            for _, d in pairs(type(days) == "table" and days or {}) do
                for map, z in pairs(type(d) == "table" and type(d.z) == "table" and d.z or {}) do
                    local zone = zoneOf and zoneOf(map) or map
                    if zone and type(z) == "table" then by[zone] = (by[zone] or 0) + (tonumber(z.s or z[1]) or 0) end
                end
            end
        end
    end
    local out = {}
    for zone, s in pairs(by) do if s >= limit then out[zone] = true end end
    return out
end
ns.PlannerHook("context", "altLight16", function(ctx)
    if type(ctx) ~= "table" or not (ns.db and ns.db.plannerAltLight == true) then return end
    local zones = ns.PlannerAltZones(type(ns.root) == "table" and ns.root.plannerDays, ns:CharKey(), function(map) return ZoneOf(map) end)
    if next(zones) then ctx.altZones16, ctx.altZoneOf16 = zones, {} end
end)
ns.PlannerHook("xp", "altLight16", function(rec, ctx)
    if type(ctx) ~= "table" or not ctx.altZones16 or type(rec) ~= "table" then return 0 end
    if ctx.onQuest and ctx.onQuest(rec.id) then return 0 end
    local s = type(rec.starts) == "table" and rec.starts[1]
    local map = type(s) == "table" and Num(s.map)
    if not map then return 0 end
    local memo = ctx.altZoneOf16
    if memo[map] == nil then memo[map] = ZoneOf(map) or false end
    if memo[map] and ctx.altZones16[memo[map]] then return -(tonumber(rec.xp) or 0) * ns.PLANNER_ALT_SHARE end
    return 0
end)

ns.FolderFileDone("planner", "Planner16.lua")
