local _, ns = ...

------------------------------------------------------------------------------------------
-- (14.5, idea 118) Which of your characters is closest to a goal. A level goal is measured on each
-- character's level and its experience into that level, a profession goal on its skill, from what was
-- last seen of each (the character records of Alts.lua, which keep level, experience and professions).
-- Pointing at such a goal on the goals panel lists the closest few. Gold goals count all your
-- characters together already, and the other kinds are not kept per character, so they show nothing.
------------------------------------------------------------------------------------------
local format, floor, min, max = string.format, math.floor, math.min, math.max
local ipairs, pairs, type, tonumber, tostring = ipairs, pairs, type, tonumber, tostring

ns.GOAL_ALTS_SHOWN = 3

-- One character's progress to a goal: done (0..1) and its words, or nil when it cannot be told.
function ns.GoalAltsProgress(goal, e)
    local R = ns.nextRuntime
    if not R.readable(goal) or not R.readable(e) or type(goal) ~= "table" or type(e) ~= "table" then return nil end
    local function number(v)
        if not R.readable(v) then return nil end
        return R.number(tonumber(v))
    end
    local need = number(R.field(goal, "need"))
    if not need or need < 1 or need ~= floor(need) then return nil end
    local kind = R.field(goal, "kind")
    if kind == "level" then
        local level = number(R.field(e, "level"))
        if not level or level < 0 or level ~= floor(level) then return nil end
        local xp = number(R.field(e, "xpPct"))
        local into = min(99, max(0, xp or 0)) / 100
        local have = level >= need and need or level + into
        local label = (xp and level < need) and format("%d (%d%%)", level, floor(into * 100)) or tostring(min(level, need))
        return min(1, have / need), label
    elseif kind == "prof" and R.string(R.field(goal, "prof")) then
        local want = goal.prof:lower()
        local professions = R.field(e, "professions")
        for _, p in ipairs(type(professions) == "table" and professions or {}) do
            local name, skill = R.string(R.field(p, "name")), number(R.field(p, "skill"))
            if name and name:lower() == want and skill and skill >= 0 and skill == floor(skill) then
                return min(1, skill / need), format("%d / %d", min(skill, need), need)
            end
        end
        return nil
    end
end

-- Your characters by how close each is to the goal, closest first: { { key, name, done, label, current } }.
-- `alts` is the characters' records (ns.root.alts), `me` the character you play.
function ns.GoalAltsClosest(goal, alts, me)
    local out = {}
    local R = ns.nextRuntime
    for key, e in pairs(R.readable(alts) and type(alts) == "table" and alts or {}) do
        if R.string(key) and R.string(R.field(e, "name")) then
            local done, label = ns.GoalAltsProgress(goal, e)
            if done then out[#out + 1] = { key = key, name = e.name, done = done, label = label, current = key == me } end
        end
    end
    table.sort(out, function(a, b)
        if a.done ~= b.done then return a.done > b.done end
        return tostring(a.key) < tostring(b.key)
    end)
    return out
end

-- The goals panel's tooltip for a goal (owner: its row). True when it showed one: two or more characters to compare.
function ns.GoalAltsTip(owner, goal)
    if not (GameTooltip and type(goal) == "table" and (goal.kind == "level" or goal.kind == "prof")) then return false end
    local list = ns.GoalAltsClosest(goal, type(ns.root) == "table" and ns.root.alts, ns:CharKey())
    if #list < 2 then return false end
    GameTooltip:SetOwner(owner, "ANCHOR_LEFT")
    GameTooltip:AddLine(tostring(goal.name or ""), 1, 1, 1)
    GameTooltip:AddLine(ns:Tr("Closest of your characters"), 0.6, 0.85, 1)
    for i, c in ipairs(list) do
        if i > ns.GOAL_ALTS_SHOWN then break end
        local name = c.current and format(ns:Tr("%s (you)"), c.name) or c.name
        local right = c.done >= 1 and ns:Tr("done") or format("%s  %d%%", tostring(c.label), floor(c.done * 100))
        GameTooltip:AddDoubleLine(name, right, 1, 1, 1, 0.8, 0.8, 0.8)
    end
    GameTooltip:Show()
    return true
end
