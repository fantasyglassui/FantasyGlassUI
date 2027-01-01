local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
------------------------------------------------------------------------------------------
-- (15.5) Levelling and the route, part one (ideas 21, 22, 26, 27, 28, 31, 34, 35, 38):
--   * Rebuild after a jump (21): a hearthstone, a portal or a summons puts you far from where you were: the route is
--     planned again from where you land (as after a death). With Keep my route on, the panel says so instead, and the
--     panel's "..." menu has "Rebuild the route from here" (Plan again, one click, also when the footer has no room).
--   * Quest levels (22, ns.db.plannerChallenge, the planner window): Safer moves the level window of the quests
--     planned down (more quests at or below your level), Faster moves it up (higher zones sooner). 0 is as before.
--   * What's left here (26, 27, 31; /fgui guide left): every quest of the zone you stand in that you have not done,
--     whether it is on your route, and if not, why (opens later, too hard, too low, a group quest, you skipped it, too
--     far...). Quests that open a chain come first, so a breadcrumb is not missed. A click points the arrow at its start.
--   * Quest chain (28; /fgui guide chain [quest], a step's menu): the quests before and after one, done or not, and
--     the quests of its zone it opens.
--   * Next leg (34; /fgui guide leg): walking against the best way to the next place of the route (a flight, a boat,
--     the hearthstone), and what the flight costs when you have opened that flight master's map.
--   * Together (35): with party members who share their quest progress (Share quest progress with my party), the
--     panel says when one of them is on a quest of the next steps too.
--   * Route as text (38; /fgui guide text, the panel's menu): the route's next steps as plain text to copy.
-- Advice only: nothing here travels, accepts or sends for you.
------------------------------------------------------------------------------------------
local format, floor, max, min, ceil = string.format, math.floor, math.max, math.min, math.ceil
local ipairs, pairs, type, tonumber, tostring, pcall = ipairs, pairs, type, tonumber, tostring, pcall

local Num = ns.PlannerReadNumber
local Planned = ns.PlannerIsPlanned
local function Clean(s)
    if type(s) ~= "string" or ns:IsSecret(s) then return nil end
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
local function RouteSteps()
    local st = ns.GuideState and ns.GuideState()
    if not Planned(st) then return nil end
    local guide = ns:GuideGet(st.name)
    if type(guide) ~= "table" or type(guide.steps) ~= "table" then return nil end
    return guide.steps, tonumber(st.at) or 1, st
end
local function Point(name, spot)
    if type(spot) == "table" and ns.SetWaypoint then pcall(ns.SetWaypoint, ns, tonumber(spot.x) or 0, tonumber(spot.y) or 0, name, tonumber(spot.map), true) end
end
local function Fighting() return InCombatLockdown ~= nil and InCombatLockdown() == true end
local function Flag(fn, ...)
    if type(fn) ~= "function" then return false end
    local ok, v = pcall(fn, ...)
    return ok and ns.Is(v, true)
end

------------------------------------------------------------------------------------------
-- 21: rebuild the route after a jump
------------------------------------------------------------------------------------------
ns.PLANNER_JUMP_YARDS = 400             -- moved this far between two looks (a few seconds apart): a jump, not a run
ns.PLANNER_JUMP_EVERY = 3               -- seconds between looks
ns.PLANNER_JUMP_SHOWN = 300             -- the "far from the route" line stays this long after a jump
ns.PLANNER_JUMP_LOADING = 120           -- seconds a jump to another continent may take (its loading screen)

-- Was this a jump? Two looks { c = continent, x, y, t } (world yards, seconds): another continent (within
-- ns.PLANNER_JUMP_LOADING), or farther than ns.PLANNER_JUMP_YARDS in at most three looks' time. A look that can't be
-- placed (in a dungeon) is never a jump. (A loading screen plans again by itself, Planner.lua: a jump on the same
-- continent, a hearthstone or a portal there, has none.)
function ns.PlannerJumped(a, b)
    if type(a) ~= "table" or type(b) ~= "table" or a.c == nil or b.c == nil then return false end
    local dt = (tonumber(b.t) or 0) - (tonumber(a.t) or 0)
    if dt < 0 then return false end
    if a.c ~= b.c then return dt <= ns.PLANNER_JUMP_LOADING end      -- (a loading screen stops the looks for a while)
    if dt > ns.PLANNER_JUMP_EVERY * 3 then return false end
    local d = (((tonumber(a.x) or 0) - (tonumber(b.x) or 0)) ^ 2 + ((tonumber(a.y) or 0) - (tonumber(b.y) or 0)) ^ 2) ^ 0.5
    return d >= ns.PLANNER_JUMP_YARDS
end
local jumpedAt                          -- when the last jump was seen and the route was kept (the panel line)
local function JumpLook()
    if not (ns.GuideHere and ns.PlannerWorldPos) then return nil end
    local ok, map, x, y = pcall(ns.GuideHere)
    if not ok or not (Num(map) and Num(x) and Num(y)) then return nil end
    local c, wx, wy = ns.PlannerWorldPos(map, x, y)
    local okT, t = pcall(GetTime)
    if not (c and wx and wy and okT and Num(t)) then return nil end
    return { c = c, x = wx, y = wy, t = t }
end
local lastLook
function ns.PlannerJumpCheck()
    if Fighting() or Flag(UnitOnTaxi, "player") or Flag(UnitIsDeadOrGhost, "player") then lastLook = nil; return false end
    local now = JumpLook()
    local was = lastLook
    lastLook = now
    if not (now and was and ns.PlannerJumped(was, now)) then return false end
    if not RouteSteps() then return false end
    local ok, why = false, nil
    if ns.PlannerReplan then ok, why = ns:PlannerReplan("moved") end
    if not ok and why == "refused" then jumpedAt = now.t end         -- (Keep my route, or on the way back to a saved point)
    if ok then jumpedAt = nil end
    return ok and true or false
end
do
    local f, wait = CreateFrame("Frame"), 0
    f:SetScript("OnUpdate", function(_, elapsed)
        wait = wait + (tonumber(elapsed) or 0)
        if wait < ns.PLANNER_JUMP_EVERY then return end
        wait = 0
        local ok, err = pcall(ns.PlannerJumpCheck)
        if not ok and type(ns.errors) == "table" and #ns.errors < 60 then ns.errors[#ns.errors + 1] = "Planner jump: " .. tostring(err) end
    end)
end
ns.GuideRegisterLine("jump155", function(st)
    if not (jumpedAt and Planned(st)) then return nil end
    local okT, t = pcall(GetTime)
    if not (okT and Num(t)) or t - jumpedAt > ns.PLANNER_JUMP_SHOWN then jumpedAt = nil; return nil end
    return ns:Tr("You are far from where the route was: \"Rebuild the route from here\" in the ... menu plans it from where you are.")
end)
ns.GuideRegisterAction("panel", "rebuild155", "Rebuild the route from here", function()
    jumpedAt = nil
    ns:GuidePlanAgain()
end, function() return RouteSteps() ~= nil end)
ns.GuideRegisterCommand("rebuild", function()
    if not RouteSteps() then ns:Print("Follow the planned route first: /fgui guide plan."); return false end
    jumpedAt = nil
    return ns:GuidePlanAgain() and true or false
end)

------------------------------------------------------------------------------------------
-- 22: quest levels, safer or faster (ns.db.plannerChallenge: -2 to 2)
------------------------------------------------------------------------------------------
ns.PLANNER_CHALLENGE_CHOICES = { -2, -1, 0, 1, 2 }
ns.PLANNER_CHALLENGE_WORDS = { [-2] = "Much safer", [-1] = "Safer", [0] = "As planned", [1] = "Faster", [2] = "Much faster" }
function ns.PlannerChallenge()
    local v = type(ns.db) == "table" and tonumber(ns.db.plannerChallenge) or 0
    if not v or v ~= v then return 0 end
    return max(-2, min(2, floor(v + 0.5)))
end
-- The level window moved by `c` levels (both ends: Safer reaches lower and stops lower, Faster the other way).
function ns.PlannerChallengeWindow(lo, hi, c)
    c = tonumber(c) or 0
    return (tonumber(lo) or 0) + c, (tonumber(hi) or 0) + c
end
ns.PlannerHook("context", "challenge155", function(ctx)
    local c = ns.PlannerChallenge()
    if c == 0 or type(ctx) ~= "table" then return end
    ctx.windowLo, ctx.windowHi = ns.PlannerChallengeWindow(ctx.windowLo, ctx.windowHi, c)
    ctx.challenge = c
end)
ns.PlannerHook("window", "challenge155", function(_, ctx, lo, hi)
    local c = type(ctx) == "table" and tonumber(ctx.challenge) or 0
    if c == 0 then return nil end
    return ns.PlannerChallengeWindow(lo, hi, c)
end)
function ns.PlannerSetChallenge(v)
    v = tonumber(v) or 0
    if type(ns.db) ~= "table" or v ~= v or math.abs(v) == math.huge then return false end
    ns.db.plannerChallenge = max(-2, min(2, floor(v + 0.5)))
    if ns.PlannerReplan then ns:PlannerReplan("settings") end
    return true
end

------------------------------------------------------------------------------------------
-- 26, 27, 31: what's left in this zone, and why the route leaves a quest out
------------------------------------------------------------------------------------------
-- Why a quest you have not done is not on the route: a reason word, and a number for it (a level), or "route".
-- q = the source's record; s = { level, lo, hi, onRoute, logged, skipped, group ("solo"...), avoidPvP, minXP (percent),
-- xpMax, preDone (its earlier quests are done) }.
function ns.PlannerLeftReason(q, s)
    if type(q) ~= "table" or type(s) ~= "table" then return "unknown" end
    if s.onRoute then return "route" end
    if s.skipped then return "skipped" end
    if s.logged then return "logged" end
    local level = tonumber(s.level) or 1
    if not q.doable and not s.preDone then return "needs" end
    if not q.doable then return "closed" end
    if (tonumber(q.minLevel) or 1) > level then return "opens", tonumber(q.minLevel) end
    if q.dungeon then return "dungeon" end
    if (q.elite or q.group) and (s.group or "solo") == "solo" then return "group" end
    if q.pvp and s.avoidPvP then return "pvp" end
    local lv = tonumber(q.level) or level
    if s.hi and lv > s.hi then return "hard", lv end
    if s.lo and lv < s.lo then return "low", lv end
    local pct = tonumber(s.minXP) or 0
    local xp, xpMax = tonumber(q.xp), tonumber(s.xpMax)
    if pct > 0 and xp and xpMax and xpMax > 0 and xp < xpMax * pct / 100 and not q.nextQuest then return "small" end
    return "far"
end
local REASON_TEXT = {
    route = "On your route", skipped = "You skipped it", logged = "In your log, not on the route for now",
    needs = "Needs an earlier quest first", closed = "Not open to this character", opens = "Opens at level %d",
    dungeon = "A dungeon quest", group = "A group quest (Group quests: Solo)", pvp = "Flags you for PvP",
    hard = "Too hard for now (level %d)", low = "Too low for much experience (level %d)",
    small = "Small reward (Leave out small quests)", far = "Too far, or not worth the trip yet", unknown = "Not known",
}
function ns.PlannerLeftReasonText(reason, n)
    local t = ns:Tr(REASON_TEXT[reason] or REASON_TEXT.unknown)
    if n and t:find("%%d") then return format(t, n) end
    return t
end
-- How many quests a chain has from this one on (nextQuest), at most ns.PLANNER_CHAIN_MAX.
function ns.PlannerChainLength(id, Get)
    local n, seen = 0, {}
    while type(id) == "number" and not seen[id] and n < (ns.PLANNER_CHAIN_MAX or 12) do
        seen[id] = true
        n = n + 1
        local r = Get(id)
        id = type(r) == "table" and tonumber(r.nextQuest) or nil
    end
    return n
end
-- The quest ids the route you follow still has (Questie's and the game's): { [id] = true }.
local function RouteIds()
    local steps, at = RouteSteps()
    local out = {}
    for i = at or 1, steps and #steps or 0 do
        local q = type(steps[i]) == "table" and tonumber(steps[i].quest)
        if q then
            out[q] = true
            local m = ns.PlannerMappedId and ns.PlannerMappedId(q)
            if type(m) == "number" then out[m] = true end
        end
    end
    return out
end
local function LeftWork()
    local ctx = ns.PlannerContext and ns.PlannerContext()
    local src = type(ctx) == "table" and ctx.source
    if type(src) ~= "table" or src.kind ~= "questie" or type(src.mapQuests) ~= "function" or type(ctx.here) ~= "table" then return false end
    local zone = ZoneOf(ctx.here.map, ctx.here.x, ctx.here.y)
    if not zone then return false end
    local route = RouteIds()
    local level = tonumber(ctx.level) or 1
    local db = ns.db or {}
    local skip = type(ctx.skip) == "table" and ctx.skip or {}
    local cache = {}
    local function Get(id)
        if cache[id] == nil then cache[id] = src.quest(id) or false end
        return cache[id] or nil
    end
    local out = { zone = zone, chains = {}, left = {}, done = 0, onRoute = 0 }
    for _, id in ipairs(src.mapQuests(zone) or {}) do
        ns.PlannerYield()
        local q = Get(id)
        if type(q) == "table" and not q.repeatable then
            if ctx.done(id) then out.done = out.done + 1
            else
                local preDone = true
                for _, p in ipairs(type(q.pre) == "table" and q.pre or {}) do
                    if type(p) == "number" and not ctx.done(math.abs(p)) then preDone = false end
                end
                local reason, n = ns.PlannerLeftReason(q, { level = level, lo = ctx.windowLo, hi = ctx.windowHi, onRoute = route[id], logged = ctx.onQuest(id),
                    skipped = skip[id] ~= nil, group = db.plannerGroup, avoidPvP = db.plannerAvoidPvP ~= false, minXP = db.plannerMinXP, xpMax = ctx.xpMax, preDone = preDone })
                if reason ~= "closed" then                                 -- (another class's or race's quest: not yours to do)
                    local e = { id = id, name = Clean(q.name) or ("#" .. id), level = tonumber(q.level) or 0, reason = reason, n = n,
                        start = type(q.starts) == "table" and q.starts[1] or nil, xp = tonumber(q.xp) or 0 }
                    if reason == "route" then out.onRoute = out.onRoute + 1 end
                    -- (27) a chain starter: nothing before it, more after, open to you now, and not on the route
                    local starts = q.nextQuest and (type(q.pre) ~= "table" or #q.pre == 0) and (type(q.preAny) ~= "table" or #q.preAny == 0)
                    if starts and reason ~= "route" and reason ~= "logged" and reason ~= "needs" and reason ~= "opens" then
                        e.chain = ns.PlannerChainLength(id, Get)
                    end
                    if e.chain and e.chain >= 2 then out.chains[#out.chains + 1] = e else out.left[#out.left + 1] = e end
                end
            end
        end
    end
    local ORDER = { route = 1, logged = 2, far = 3, small = 4, low = 5, hard = 6, group = 7, dungeon = 8, pvp = 9, skipped = 10, opens = 11, needs = 12 }
    table.sort(out.left, function(a, b)
        local ra, rb = ORDER[a.reason] or 20, ORDER[b.reason] or 20
        if ra ~= rb then return ra < rb end
        if a.level ~= b.level then return a.level < b.level end
        return a.name < b.name
    end)
    table.sort(out.chains, function(a, b) if a.chain ~= b.chain then return a.chain > b.chain end return a.name < b.name end)
    return out
end
ns.PLANNER_LEFT_SHOWN = 40              -- quests listed at most
function ns.PlannerLeftLines(r)
    if type(r) ~= "table" then return { { left = ns:Tr("What's left here needs Questie's quest data, outdoors."), tone = "dim", wrap = true } } end
    local lines = { { left = format(ns:Tr("%s: %d done, %d left"), Zone(r.zone), r.done, #r.left + #r.chains),
        right = format(ns:Tr("%d on your route"), r.onRoute) } }
    if #r.left + #r.chains == 0 then
        lines[#lines + 1] = { left = ns:Tr("Nothing left here for you."), tone = "good" }
        return lines
    end
    local shown = 0
    local function Add(e, extra)
        shown = shown + 1
        if shown > ns.PLANNER_LEFT_SHOWN then return end
        lines[#lines + 1] = { left = format("%s (%d)", e.name, e.level), right = extra, indent = 8, click = function() Point(e.name, e.start) end }
        lines[#lines + 1] = { left = ns.PlannerLeftReasonText(e.reason, e.n), tone = e.reason == "route" and "good" or "dim", indent = 22 }
    end
    if #r.chains > 0 then
        lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("These start a quest chain") .. "|r" }
        for _, e in ipairs(r.chains) do Add(e, format(ns:Tr("%d quests"), e.chain)) end
    end
    if #r.left > 0 then
        lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("The other quests here") .. "|r" }
        for _, e in ipairs(r.left) do Add(e, e.xp > 0 and format(ns:Tr("%d xp"), e.xp) or nil) end
    end
    if shown > ns.PLANNER_LEFT_SHOWN then lines[#lines + 1] = { left = format(ns:Tr("and %d more"), shown - ns.PLANNER_LEFT_SHOWN), tone = "faint" } end
    lines[#lines + 1] = { left = ns:Tr("Click a quest to point the arrow at where it starts."), tone = "faint" }
    return lines
end
local LEFT = { key = "PlanLeft155", title = "What's left here", note = "Quests of this zone you have not done, and why the route leaves each out.",
    work = LeftWork, lines = function(r) return ns.PlannerLeftLines(r) end, keep = 60, width = 540, height = 420 }
function ns:PlannerLeftPage() return ns.PlannerLvPage(LEFT, true) end
ns.GuideRegisterCommand("left", function() return ns:PlannerLeftPage() and true or false end)

------------------------------------------------------------------------------------------
-- 28: a quest's chain
------------------------------------------------------------------------------------------
-- The chain around a quest: { before = { ids, first first }, at = id, after = { ids } }. Get(id) -> record.
-- Before: the first earlier quest (pre, then preAny) that leads on to it, else the first it needs; after: nextQuest.
function ns.PlannerChainAround(id, Get)
    local out = { before = {}, at = id, after = {} }
    if type(id) ~= "number" or type(Get) ~= "function" then return out end
    local seen, most = { [id] = true }, ns.PLANNER_CHAIN_MAX or 12
    local cur = Get(id)
    while type(cur) == "table" and #out.before < most do
        local pick, first
        for k = 1, 2 do
            for _, raw in ipairs(type(k == 1 and cur.pre or cur.preAny) == "table" and (k == 1 and cur.pre or cur.preAny) or {}) do
                local p = tonumber(raw) and math.abs(tonumber(raw)) or nil
                local r = p and not seen[p] and Get(p)
                if type(r) == "table" then
                    first = first or p
                    if not pick and tonumber(r.nextQuest) == cur.id then pick = p end
                end
            end
        end
        pick = pick or first
        if not pick then break end
        seen[pick] = true
        table.insert(out.before, 1, pick)
        cur = Get(pick)
    end
    cur = Get(id)
    while type(cur) == "table" and cur.nextQuest and #out.after < most do
        local n = tonumber(cur.nextQuest)
        if not n or seen[n] then break end
        seen[n] = true
        out.after[#out.after + 1] = n
        cur = Get(n)
    end
    return out
end
local chainAsk                          -- the quest the chain page was asked for
local function ChainWork()
    local ctx = ns.PlannerContext and ns.PlannerContext()
    local src = type(ctx) == "table" and ctx.source
    if type(src) ~= "table" or type(src.quest) ~= "function" or not chainAsk then return false end
    local cache = {}
    local function Get(id)
        if cache[id] == nil then ns.PlannerYield(); cache[id] = src.quest(id) or false end
        return cache[id] or nil
    end
    local id = chainAsk
    local q = Get(id)
    if type(q) ~= "table" then return { missing = id } end
    local c = ns.PlannerChainAround(id, Get)
    local route = RouteIds()
    local function Entry(x)
        local r = Get(x)
        return { id = x, name = type(r) == "table" and Clean(r.name) or ("#" .. x), level = type(r) == "table" and tonumber(r.level) or nil,
            done = ctx.done(x), logged = ctx.onQuest(x), route = route[x] and true or false, start = type(r) == "table" and type(r.starts) == "table" and r.starts[1] or nil }
    end
    local out = { list = {}, opens = {} }
    for _, x in ipairs(c.before) do out.list[#out.list + 1] = Entry(x) end
    local me = Entry(id); me.here = true
    out.list[#out.list + 1] = me
    for _, x in ipairs(c.after) do out.list[#out.list + 1] = Entry(x) end
    -- what the chain's quests open: the quests of the zone it starts in that need one of them (other than the next step)
    local inChain = {}
    for _, e in ipairs(out.list) do inChain[e.id] = true end
    local s = me.start or (out.list[1] and out.list[1].start)
    local zone = type(s) == "table" and ZoneOf(s.map, s.x, s.y)
    if zone and type(src.mapQuests) == "function" then
        for _, other in ipairs(src.mapQuests(zone) or {}) do
            if not inChain[other] then
                local r = Get(other)
                if type(r) == "table" then
                    for k = 1, 2 do
                        for _, raw in ipairs(type(k == 1 and r.pre or r.preAny) == "table" and (k == 1 and r.pre or r.preAny) or {}) do
                            local p = tonumber(raw) and math.abs(tonumber(raw)) or nil
                            if p and inChain[p] and #out.opens < 10 then
                                out.opens[#out.opens + 1] = { id = other, name = Clean(r.name) or ("#" .. other), after = p, done = ctx.done(other) }
                                inChain[other] = true
                            end
                        end
                    end
                end
            end
        end
    end
    return out
end
function ns.PlannerChainLines(r)
    if type(r) ~= "table" then return { { left = ns:Tr("The chain needs Questie's quest data."), tone = "dim" } } end
    if r.missing then return { { left = format(ns:Tr("Questie does not know quest %s."), tostring(r.missing)), tone = "dim" } } end
    local lines = {}
    for i, e in ipairs(r.list) do
        local state = (e.done and ns:Tr("done")) or (e.logged and ns:Tr("in your log")) or (e.route and ns:Tr("on your route")) or nil
        local name = format("%d. %s%s", i, e.name, e.level and format(" (%d)", e.level) or "")
        lines[#lines + 1] = { left = e.here and (ns:AccentHex() .. name .. "|r") or name, right = state, tone = e.done and "dim" or nil,
            click = function() Point(e.name, e.start) end }
    end
    if #r.list <= 1 then lines[#lines + 1] = { left = ns:Tr("This quest is not part of a chain."), tone = "dim" } end
    if #r.opens > 0 then
        lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("It also opens") .. "|r" }
        for _, o in ipairs(r.opens) do
            lines[#lines + 1] = { left = o.name, right = o.done and ns:Tr("done") or nil, indent = 14, tone = o.done and "dim" or nil }
        end
    end
    return lines
end
-- The quest for the chain page: a number, words of a quest in your log, or the step you are on.
function ns.PlannerChainFind(rest, logQuests, step)
    rest = type(rest) == "string" and rest:gsub("^%s+", ""):gsub("%s+$", "") or ""
    local n = tonumber(rest)
    if n then return n end
    if rest ~= "" then
        local want = rest:lower()
        for _, q in ipairs(type(logQuests) == "table" and logQuests or {}) do
            if type(q.name) == "string" and q.name:lower():find(want, 1, true) then return q.id end
        end
        -- (15.5) then by word, singular or plural: "wolf" finds "Wolves of the Hills", "spider" finds "Spiders"
        local stems = {}
        for w in want:gmatch("%a+") do
            local stem = w:gsub("ies$", ""):gsub("ves$", ""):gsub("es$", ""):gsub("s$", ""):gsub("fe?$", ""):gsub("y$", "")
            if #stem < 3 then stem = w end
            stems[#stems + 1] = stem
        end
        if #stems == 0 then return nil end
        for _, q in ipairs(type(logQuests) == "table" and logQuests or {}) do
            if type(q.name) == "string" then
                local name, all = " " .. q.name:lower():gsub("%A+", " "), true
                for _, stem in ipairs(stems) do
                    if not name:find(" " .. stem, 1, true) then all = false; break end
                end
                if all then return q.id end
            end
        end
        return nil
    end
    return type(step) == "table" and tonumber(step.quest) or nil
end
local CHAIN = { key = "PlanChain155", title = "Quest chain", note = "The quests before and after this one, and what they open. Click one for the arrow.",
    work = ChainWork, lines = function(r) return ns.PlannerChainLines(r) end, keep = 0, width = 480, height = 360 }
function ns:PlannerChainPage(rest, step)
    if step == nil then
        local steps, at = RouteSteps()
        step = steps and steps[at] or nil
    end
    local logq = ns.PlannerLvLogQuests and ns.PlannerLvLogQuests() or {}
    local id = ns.PlannerChainFind(rest, logq, step)
    if not id then ns:Print("Name a quest in your log, or a quest number: /fgui guide chain <quest>."); return nil end
    chainAsk = id
    return ns.PlannerLvPage(CHAIN, true)
end
ns.GuideRegisterCommand("chain", function(rest) return ns:PlannerChainPage(rest) and true or false end)
ns.GuideRegisterAction("step", "chain155", "Show the quest chain", function(step) ns:PlannerChainPage(nil, step) end,
    function(step) return type(step) == "table" and type(step.quest) == "number" end)

------------------------------------------------------------------------------------------
-- 34: the next leg, flying or walking
------------------------------------------------------------------------------------------
-- What a flight costs, kept when a flight master's map is open: rec.flightCost155["from-to"] = copper (this character).
ns.PLANNER_FLIGHT_COST_KEEP = 400
local function RecordCosts()
    if not (C_TaxiMap and C_TaxiMap.GetAllTaxiNodes and NumTaxiNodes and TaxiNodeGetType and TaxiNodeCost) then return end
    local okM, map = pcall(function() return (GetTaxiMapID and GetTaxiMapID()) or nil end)
    local okL, list = pcall(C_TaxiMap.GetAllTaxiNodes, okM and Num(map) or nil)
    if not okL or type(list) ~= "table" then return end
    local bySlot, from = {}, nil
    for _, n in ipairs(list) do
        local id, slot = type(n) == "table" and Num(n.nodeID), type(n) == "table" and Num(n.slotIndex)
        if id and slot then bySlot[slot] = id end
    end
    local okN, count = pcall(NumTaxiNodes)
    count = okN and Num(count) or 0
    for i = 1, min(count, 200) do
        local okT, t = pcall(TaxiNodeGetType, i)
        if okT and not ns:IsSecret(t) and t == "CURRENT" then from = bySlot[i] end
    end
    if not from then return end
    local r = Rec(true)
    if not r then return end
    if type(r.flightCost155) ~= "table" then r.flightCost155 = {} end
    local kept = 0
    for _ in pairs(r.flightCost155) do kept = kept + 1 end
    for i = 1, min(count, 200) do
        local to = bySlot[i]
        local okT, t = pcall(TaxiNodeGetType, i)
        if to and okT and not ns:IsSecret(t) and t == "REACHABLE" then
            local okC, cost = pcall(TaxiNodeCost, i)
            cost = okC and Num(cost) or nil
            local key = tostring(from) .. "-" .. tostring(to)
            if cost and cost >= 0 and (r.flightCost155[key] or kept < ns.PLANNER_FLIGHT_COST_KEEP) then
                if not r.flightCost155[key] then kept = kept + 1 end
                r.flightCost155[key] = cost
            end
        end
    end
end
do
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "TAXIMAP_OPENED")
    ev:SetScript("OnEvent", ns:Guard("Planner flight costs", function() RecordCosts() end))
end
function ns.PlannerFlightCost(from, to)
    local r = Rec(false)
    local t = type(r) == "table" and type(r.flightCost155) == "table" and r.flightCost155 or nil
    return t and tonumber(t[tostring(from) .. "-" .. tostring(to)]) or nil
end
-- The leg compared: walk = seconds on foot (or your mount), best = the planner's best way and its legs.
-- { walk, best, saves, fly = { from, to, seconds } or nil, sail, hearth }.
function ns.PlannerLegCompare(walk, best, legs)
    local out = { walk = tonumber(walk), best = tonumber(best) }
    for _, l in ipairs(type(legs) == "table" and legs or {}) do
        if l.kind == "fly" then out.fly = { to = l.node, seconds = tonumber(l.seconds) or 0 }
        elseif l.kind == "sail" then out.sail = true
        elseif l.kind == "hearth" then out.hearth = true end
    end
    for i, l in ipairs(type(legs) == "table" and legs or {}) do
        if l.kind == "fly" and i > 1 and legs[i - 1].node then out.fly.from = legs[i - 1].node end
    end
    if out.walk and out.best and out.walk < math.huge then out.saves = max(0, out.walk - out.best) end
    return out
end
ns.PLANNER_LEG_NEAR = 200              -- yards: a place this close is not a leg
-- The first placed step from `at` that is not close by: step, its index, and the yards to it (nil: another continent).
local function NextPlace(steps, at, here)
    local c1, x1, y1 = ns.PlannerWorldPos(here.map, here.x, here.y)
    if not c1 then return nil end
    for i = at or 1, #steps do
        local s = steps[i]
        if type(s) == "table" and s.map and s.x and s.y then
            local c2, x2, y2 = ns.PlannerWorldPos(s.map, s.x, s.y)
            if c2 and c2 ~= c1 then return s, i, nil end
            if c2 then
                local d = ((x1 - x2) ^ 2 + (y1 - y2) ^ 2) ^ 0.5
                if d > ns.PLANNER_LEG_NEAR then return s, i, d end
            end
        end
    end
    return nil
end
local function LegWork()
    local steps, at = RouteSteps()
    if not steps then return { none = true } end
    local ctx = ns.PlannerContext and ns.PlannerContext()
    if type(ctx) ~= "table" or type(ctx.here) ~= "table" or not ns.PlannerWorldPos(ctx.here.map, ctx.here.x, ctx.here.y) then return false end
    local s, i, yards = NextPlace(steps, at, ctx.here)
    if not s then return { near = true } end
    local best, legs = ns.PlannerTravel(ctx.here, s, ctx)
    local speed = tonumber(ctx.speed) or (ns.PLANNER_SPEED and ns.PLANNER_SPEED.run) or 7
    local r = ns.PlannerLegCompare(yards and yards / speed or math.huge, best, legs)
    r.step, r.at = s, i
    local okT, text = pcall(ns.GuideStepBase, s)
    r.text = okT and Clean(text) or nil
    if r.fly and r.fly.from and r.fly.to then r.cost = ns.PlannerFlightCost(r.fly.from, r.fly.to) end
    local names = {}
    for _, f in ipairs(ctx.flights or {}) do if f.node then names[f.node] = Clean(f.name) end end
    if r.fly then r.fly.fromName, r.fly.toName = names[r.fly.from], names[r.fly.to] end
    return r
end
local function Mins(s) return max(1, ceil((tonumber(s) or 0) / 60)) end
function ns.PlannerLegLines(r)
    if type(r) ~= "table" then return { { left = ns:Tr("The planner can't work this out just now."), tone = "dim" } } end
    if r.none then return { { left = ns:Tr("Plan your route first."), tone = "dim" } } end
    if r.near then return { { left = ns:Tr("The next steps are close by: walk."), tone = "good" } } end
    local lines = { { left = format(ns:Tr("Next: %s (step %d)"), r.text or "?", tonumber(r.at) or 0), wrap = true } }
    if r.walk and r.walk < math.huge then
        lines[#lines + 1] = { left = ns:Tr("Walk or ride"), right = format(ns:Tr("about %d min"), Mins(r.walk)) }
    else
        lines[#lines + 1] = { left = ns:Tr("Walk or ride"), right = ns:Tr("not on this continent"), tone = "dim" }
    end
    if r.fly then
        local name = (r.fly.fromName and r.fly.toName) and format(ns:Tr("Fly %s to %s"), r.fly.fromName, r.fly.toName) or ns:Tr("Fly")
        lines[#lines + 1] = { left = name, right = format(ns:Tr("about %d min"), Mins(r.best)), wrap = true }
        lines[#lines + 1] = { left = r.cost and format(ns:Tr("The flight costs %s."), ns.PlannerGoldText(r.cost))
            or ns:Tr("The cost shows once you have opened that flight master's map."), tone = "dim", indent = 14, wrap = true }
    elseif r.sail then
        lines[#lines + 1] = { left = ns:Tr("By boat or zeppelin"), right = format(ns:Tr("about %d min"), Mins(r.best)) }
    elseif r.hearth then
        lines[#lines + 1] = { left = ns:Tr("Hearthstone, then walk"), right = format(ns:Tr("about %d min"), Mins(r.best)) }
    end
    if r.saves and r.saves >= 60 and (r.fly or r.sail or r.hearth) then
        lines[#lines + 1] = { left = format(ns:Tr("Faster by about %d min."), floor(r.saves / 60)), tone = "good" }
    elseif r.walk and r.walk < math.huge then
        lines[#lines + 1] = { left = ns:Tr("Walking is as quick: save the gold."), tone = "good" }
    end
    return lines
end
local LEG = { key = "PlanLeg155", title = "Next leg: fly or walk", work = LegWork, lines = function(r) return ns.PlannerLegLines(r) end, keep = 0, width = 460, height = 240 }
function ns:PlannerLegPage() return ns.PlannerLvPage(LEG, true) end
ns.GuideRegisterCommand("leg", function() return ns:PlannerLegPage() and true or false end)

------------------------------------------------------------------------------------------
-- 35: party members on the same quest (from the shared quest progress, SocialSecF15.lua)
------------------------------------------------------------------------------------------
ns.PLANNER_TOGETHER_AHEAD = 4           -- quest steps looked at, from the one you are on
-- The line: the first quest of `ids` (in order) that someone in `heard` ({ [who] = { [quest] = objs } }) still works on.
function ns.PlannerTogetherLine(heard, ids, titleOf)
    if type(heard) ~= "table" or type(ids) ~= "table" then return nil end
    for _, q in ipairs(ids) do
        local who = {}
        for name, list in pairs(heard) do
            local objs = type(list) == "table" and list[q]
            if type(objs) == "table" and #objs > 0 then
                local open = false
                for _, o in ipairs(objs) do if type(o) == "table" and (tonumber(o.done) or 0) < (tonumber(o.need) or 0) then open = true end end
                if open and type(name) == "string" then who[#who + 1] = name end
            end
        end
        if #who > 0 then
            table.sort(who)
            local title = type(titleOf) == "function" and titleOf(q) or ("#" .. tostring(q))
            local names = #who > 3 and format(ns:Tr("%s and %d more"), table.concat(who, ", ", 1, 3), #who - 3) or table.concat(who, ", ")
            return format(ns:Tr("%s: on %s too. Do it together."), names, title)
        end
    end
    return nil
end
ns.GuideRegisterLine("together155", function(st, steps, at)
    local heard = ns.partyQuestHeard
    if not (Planned(st) and type(heard) == "table" and next(heard)) then return nil end
    steps, at = type(steps) == "table" and steps or nil, tonumber(at) or tonumber(st.at) or 1
    if not steps then steps = RouteSteps() end
    if type(steps) ~= "table" then return nil end
    local ids, titles, seen = {}, {}, {}
    for i = at, min(#steps, at + ns.PLANNER_TOGETHER_AHEAD) do
        local s = steps[i]
        local q = type(s) == "table" and (s.kind == "do" or s.kind == "accept") and tonumber(s.quest)
        if q and not seen[q] then
            seen[q] = true
            local m = ns.PlannerMappedId and ns.PlannerMappedId(q)
            local key = (type(m) == "number" and m) or q                 -- (the id the game knows it by: the one shared)
            ids[#ids + 1] = key
            titles[key] = Clean(s.title)
        end
    end
    return ns.PlannerTogetherLine(heard, ids, function(q) return titles[q] or ("#" .. tostring(q)) end)
end)

------------------------------------------------------------------------------------------
-- 38: the route as text
------------------------------------------------------------------------------------------
ns.PLANNER_TEXT_STEPS = 60              -- steps written at most
-- The route's steps from `at` as text, one numbered line each, with the zone and place. mapName(map) -> name.
function ns.PlannerRouteText(steps, at, level, mapName, stepText)
    local out = { format(ns:Tr("Fantasy Glass UI route from level %s"), tostring(level or "?")) }
    if type(steps) ~= "table" then return out[1] end
    local n = 0
    for i = tonumber(at) or 1, #steps do
        local s = steps[i]
        if type(s) == "table" then
            local text = stepText(s)
            if type(text) == "string" and text ~= "" then
                n = n + 1
                if n > ns.PLANNER_TEXT_STEPS then
                    out[#out + 1] = format(ns:Tr("... and %d more steps"), #steps - i + 1)
                    break
                end
                local where = ""
                if s.map and s.x and s.y then where = format(" (%s %d, %d)", mapName(s.map) or "?", floor(tonumber(s.x) or 0), floor(tonumber(s.y) or 0)) end
                out[#out + 1] = format("%d. %s%s", n, text, where)
            end
        end
    end
    return table.concat(out, "\n")
end
function ns:PlannerRouteTextShow()
    local steps, at = RouteSteps()
    if not steps then ns:Print("Follow the planned route first: /fgui guide plan."); return false end
    local okL, level = pcall(UnitLevel, "player")
    level = okL and Num(level) or nil
    local text = ns.PlannerRouteText(steps, at, level, Zone, function(s)
        local ok, t = pcall(ns.GuideStepBase, s)
        return ok and Clean(t) or nil
    end)
    if ns.ShowTextWindow then ns:ShowTextWindow(ns:Tr("Your route as text"), text) end   -- (select it and copy it, Ctrl-C)
    return true
end
ns.GuideRegisterCommand("text", function() return ns:PlannerRouteTextShow() end)
ns.GuideRegisterAction("panel", "routeText155", "Copy the route as text", function() ns:PlannerRouteTextShow() end, function() return RouteSteps() ~= nil end)

ns.FolderFileDone("planner", "Planner155Route.lua")
