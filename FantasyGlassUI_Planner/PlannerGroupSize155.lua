local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet

------------------------------------------------------------------------------------------
-- (15.5, idea 140) Plan for a group of 2 to 5: "Plan for a group of" in the planner's Group section (or
-- /fgui guide groupsize 3; 0 or "me" plans for you as you are). With a size chosen the route takes the
-- elite and group quests a group that size can do (by ns.PlannerGroupSize, Planner15LvLog.lua; dungeon
-- quests only with five), kills and drops go faster with more hands, and the experience from kills is
-- shared out as the game does (a bonus for three and more). Your own group setting still applies when it
-- lets more through (Everything). Nothing is sent: tell your group yourself.
------------------------------------------------------------------------------------------
local floor, max, min = math.floor, math.max, math.min

-- The chosen size: 2 to 5, or nil (as you are).
function ns.PlannerPlannedSize()
    local n = tonumber(ns.db and ns.db.plannerGroupSize)
    if not n or n ~= n or math.abs(n) == math.huge or n < 2 then return nil end
    return min(5, floor(n))
end
-- What a member gets of a kill's experience in a group of n (the game's group bonus: 3 +16.6%, 4 +30%, 5 +40%).
ns.PLANNER_GROUP_XP_BONUS = { [1] = 1, [2] = 1, [3] = 1.166, [4] = 1.3, [5] = 1.4 }
function ns.PlannerKillShare(n)
    n = tonumber(n) or 1
    if n ~= n or math.abs(n) == math.huge or n <= 1 then return 1 end
    n = min(5, floor(n))
    return ns.PLANNER_GROUP_XP_BONUS[n] / n
end
-- The time kills and drops take with n players (each one more helps a little less): 1, 0.65, 0.5, 0.42, 0.37.
function ns.PlannerGroupPace(n)
    n = tonumber(n) or 1
    if n ~= n or math.abs(n) == math.huge or n <= 1 then return 1 end
    n = min(5, floor(n))
    return 1 / (1 + (n - 1) * 0.6) + (n - 1) * 0.02
end
-- May a group of n take this quest? (nil: the size has nothing to say about it.)
function ns.PlannerSizeAllows(rec, n, level)
    if type(rec) ~= "table" or not n then return nil end
    if rec.dungeon then return n >= 5 end
    if not (rec.elite or rec.group) then return nil end
    local need = ns.PlannerGroupSize and ns.PlannerGroupSize(rec, level) or 5
    return (tonumber(need) or 5) <= n
end

ns.PlannerHook("context", "groupSize155", function(ctx)
    if type(ctx) ~= "table" then return end
    local n = ns.PlannerPlannedSize()
    if not n then return end
    local mine = ctx.group
    ctx.groupOwn = mine                                     -- (what your own setting said, for the candidate check)
    ctx.group = "all"
    ctx.plannedSize = n
    ctx.groupSize = max(tonumber(ctx.groupSize) or 0, n)    -- (a group that size needs no waiting for a dungeon group)
    ctx.killShare = ns.PlannerKillShare(n)
    ctx.groupPace = ns.PlannerGroupPace(n)
end)
ns.PlannerHook("candidate", "groupSize155", function(rec, ctx, logged)
    if logged or type(ctx) ~= "table" or not ctx.plannedSize then return nil end
    local own = ctx.groupOwn
    if own == "all" or (own == "grouped" and ctx.inGroup) then return nil end       -- (your own setting lets it through)
    if ns.PlannerSizeAllows(rec, ctx.plannedSize, ctx.level) == false then return false end
    return nil
end)

local LABELS = { [0] = "As I am", [2] = "2 players", [3] = "3 players", [4] = "4 players", [5] = "5 players" }
function ns.PlannerGroupSizeLabel()
    return ns:Tr(LABELS[ns.PlannerPlannedSize() or 0])
end
-- Set the size (0 or nil: as you are) and plan again. Returns the size kept.
function ns.PlannerSetGroupSize(n)
    n = tonumber(n) or 0
    if n ~= n or math.abs(n) == math.huge or n < 2 then n = 0 else n = min(5, floor(n)) end
    ns.db.plannerGroupSize = n
    if ns.PlannerReplan then pcall(ns.PlannerReplan, ns, "groupSize") end
    return n
end
ns.GuideRegisterCommand("groupsize", function(rest)
    local word = (type(rest) == "string" and rest or ""):lower():match("^%s*(%S*)") or ""
    if word == "" then
        ns:Print("Planning for: %s. /fgui guide groupsize 2 to 5, or 0 for you as you are.", ns.PlannerGroupSizeLabel())
        return true
    end
    local n = (word == "me" or word == "off") and 0 or tonumber(word)
    if not n or n < 0 or n > 5 then ns:Print("A group of 2 to 5, or 0 for you as you are."); return false end
    ns.PlannerSetGroupSize(n)
    ns:Print("Planning for: %s.", ns.PlannerGroupSizeLabel())
    return true
end)

ns.FolderFileDone("planner", "PlannerGroupSize155.lua")
