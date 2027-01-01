local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
------------------------------------------------------------------------------------------
-- (14.5) Quest chains shown as a chain. After a route is made (a "route" hook), each quest step of a quest that
-- is part of a chain carries step.chain = { at, of, last }: which step of the chain it is, how many there are,
-- and the name of the chain's last quest (the source's quests, back through what each needs first and on
-- through the quest each leads to; ns.PLANNER_CHAIN_MAX each way at most). The panel says it in one faint line
-- for the step you are on, with "Show why each step is there" (plannerWhy) on.
-- Runs inside the planning coroutine (the source may yield as it reads): no pcall around the source.
------------------------------------------------------------------------------------------
local ipairs, type, tonumber, abs = ipairs, type, tonumber, math.abs
local format = string.format

ns.PLANNER_CHAIN_MAX = 12               -- quests followed each way from a step's quest, at most
local QUEST_KIND = { accept = true, ["do"] = true, turnin = true }

local function Clean(s)
    if type(s) ~= "string" or ns:IsSecret(s) then return nil end
    s = s:gsub("[|@\r\n]", " "):gsub("^%s+", ""):gsub("%s+$", "")
    return s ~= "" and s or nil
end

-- The quest before this one in its chain: the first it needs (pre, then preAny) that leads on to it, else the first it needs.
local function Before(rec, Get)
    local first
    for k = 1, 2 do
        local list = k == 1 and rec.pre or rec.preAny
        for _, id in ipairs(type(list) == "table" and list or {}) do
            id = tonumber(id) and abs(tonumber(id)) or nil
            local r = id and Get(id)
            if type(r) == "table" then
                if r.nextQuest == rec.id then return r end
                first = first or r
            end
        end
    end
    return first
end

-- { at, of, last } for a quest record, or nil when it is no chain. Get(id) -> record or nil.
function ns.PlannerChainOf(rec, Get)
    if type(rec) ~= "table" or type(rec.id) ~= "number" or type(Get) ~= "function" then return nil end
    local back, seen, r = 0, { [rec.id] = true }, rec
    for _ = 1, ns.PLANNER_CHAIN_MAX do
        local b = Before(r, Get)
        if type(b) ~= "table" or type(b.id) ~= "number" or seen[b.id] then break end
        seen[b.id], back, r = true, back + 1, b
    end
    local ahead, last = 0, rec
    r = rec
    for _ = 1, ns.PLANNER_CHAIN_MAX do
        local id = tonumber(r.nextQuest)
        local n = id and not seen[id] and Get(id) or nil
        if type(n) ~= "table" or type(n.id) ~= "number" or seen[n.id] then break end
        seen[n.id], ahead, r, last = true, ahead + 1, n, n
    end
    if back + ahead == 0 then return nil end
    return { at = back + 1, of = back + ahead + 1, last = Clean(last.name) }
end

-- "route": mark the quest steps (each quest's chain is worked out once a plan).
local function RouteChain(guide, summary, ctx)
    if type(guide) ~= "table" or type(guide.steps) ~= "table" or (ns.db and ns.db.plannerWhy == false) then return end
    local src = type(ctx) == "table" and ctx.source
    if type(src) ~= "table" or type(src.quest) ~= "function" then return end
    local cache, chains = {}, {}
    local function Get(id)
        ns.PlannerYield()
        if cache[id] == nil then cache[id] = src.quest(id) or false end
        return cache[id] or nil
    end
    for _, s in ipairs(guide.steps) do
        if type(s) == "table" and QUEST_KIND[s.kind] and type(s.quest) == "number" then
            if chains[s.quest] == nil then chains[s.quest] = ns.PlannerChainOf(Get(s.quest), Get) or false end
            s.chain = chains[s.quest] or nil
        end
    end
end
ns.PlannerHook("route", "chain14_5", RouteChain)

-- The panel's line for the step you are on.
function ns.PlannerChainLine(st, steps, at)
    if (ns.db and ns.db.plannerWhy == false) or type(st) ~= "table" or st.name == nil or st.name ~= ns.GUIDE_PLANNED or type(steps) ~= "table" then return nil end
    local s = steps[tonumber(at) or 1]
    local c = type(s) == "table" and s.chain
    if type(c) ~= "table" or not (tonumber(c.at) and tonumber(c.of)) then return nil end
    if c.at >= c.of then return format(ns:Tr("Quest chain: the last of %d steps"), c.of) end
    if c.last then return format(ns:Tr("Quest chain: step %d of %d, it ends with \"%s\""), c.at, c.of, c.last) end
    return format(ns:Tr("Quest chain: step %d of %d"), c.at, c.of)
end
ns.GuideRegisterLine("chain14_5", function(st, steps, at) return ns.PlannerChainLine(st, steps, at) end)
ns.FolderFileDone("planner", "Planner14_5Chain.lua")
