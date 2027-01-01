local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet

------------------------------------------------------------------------------------------
-- (15.0) Dungeon quest bundles (/fgui dungeonquests [dungeon]): every quest for a dungeon, gathered before you go,
-- with where each one starts. Alone: the dungeons for your level, click one for its quests. Click a quest for the
-- arrow to its giver. From Questie (the planner's source), read a slice at a time while the planner is idle.
------------------------------------------------------------------------------------------
local Num = ns.PlannerReadNumber or function(v) return (type(v) == "number" and not ns:IsSecret(v)) and v or nil end

local function QuestFlag(fn, id)
    if type(fn) ~= "function" then return false end
    local ok, v = pcall(fn, id)
    return ok and ns.Is(v, true)
end

-- Sort one dungeon's quests (pure). recs: Questie records; level; done(id), onQuest(id).
-- Returns { take = { rec } (you can take now), logged = { rec } (in your log), later = { rec } (not yet your level) },
-- each by level then name. Done quests, repeatable ones and those whose earlier quests are not done are left out.
function ns.DungeonQuests15Sort(recs, level, done, onQuest)
    done = type(done) == "function" and done or function() return false end
    onQuest = type(onQuest) == "function" and onQuest or function() return false end
    level = tonumber(level) or 1
    local out = { take = {}, logged = {}, later = {} }
    local function PreDone(rec)
        for _, q in ipairs(type(rec.pre) == "table" and rec.pre or {}) do if not done(math.abs(tonumber(q) or 0)) then return false end end
        return true
    end
    for _, rec in ipairs(type(recs) == "table" and recs or {}) do
        if type(rec) == "table" and rec.id ~= nil and not rec.repeatable then
            if onQuest(rec.id) then out.logged[#out.logged + 1] = rec
            elseif not done(rec.id) and PreDone(rec) then
                if (tonumber(rec.minLevel) or 1) <= level then out.take[#out.take + 1] = rec else out.later[#out.later + 1] = rec end
            end
        end
    end
    local function By(a, b)
        local la, lb = tonumber(a.level) or 0, tonumber(b.level) or 0
        if la ~= lb then return la < lb end
        return tostring(a.name) < tostring(b.name)
    end
    table.sort(out.take, By); table.sort(out.logged, By); table.sort(out.later, By)
    return out
end

-- The dungeons for a level (pure): those whose range holds it, then the next two above, by their lowest level.
function ns.DungeonQuests15ForLevel(list, level)
    level = tonumber(level) or 1
    local here, above = {}, {}
    for _, d in ipairs(type(list) == "table" and list or {}) do
        local lo, hi = tonumber(d.minLevel), tonumber(d.maxLevel)
        if lo and hi then
            if lo <= level and level <= hi then here[#here + 1] = d elseif lo > level then above[#above + 1] = d end
        end
    end
    local function By(a, b) return (tonumber(a.minLevel) or 0) < (tonumber(b.minLevel) or 0) end
    table.sort(here, By); table.sort(above, By)
    for i = 1, math.min(2, #above) do here[#here + 1] = above[i] end
    return here
end

-- The dungeon whose name holds `text` (any case), or nil.
function ns.DungeonQuests15Find(list, text)
    local want = tostring(text or ""):lower()
    if want == "" then return nil end
    local found
    for _, d in ipairs(type(list) == "table" and list or {}) do
        local name = type(d.name) == "string" and d.name:lower() or ""
        if name == want then return d end
        if not found and name:find(want, 1, true) then found = d end
    end
    return found
end

local function MapName(map)
    if not (map and C_Map and C_Map.GetMapInfo) then return nil end
    local ok, info = pcall(C_Map.GetMapInfo, map)
    local n = ok and type(info) == "table" and info.name
    return (type(n) == "string" and not ns:IsSecret(n)) and n or nil
end
local function Level()
    local ok, l = pcall(UnitLevel, "player")
    return (ok and Num(l)) or 1
end

local function QuestLine(rec, extra)
    local spot = type(rec.starts) == "table" and rec.starts[1] or nil
    local where = spot and MapName(Num(spot.map))
    local name = (type(rec.name) == "string" and rec.name:gsub("|", "")) or ("#" .. tostring(rec.id))
    local dim = ns:ToneHex("dim")
    local line = { left = "    " .. name .. dim .. "  [" .. tostring(tonumber(rec.level) or "?") .. "]|r" .. (extra or ""),
                   right = where and (dim .. format("%s  %d, %d", where, math.floor((Num(spot.x) or 0) + 0.5), math.floor((Num(spot.y) or 0) + 0.5)) .. "|r")
                       or (dim .. ns:Tr("start not known") .. "|r") }
    if spot and Num(spot.map) and Num(spot.x) and Num(spot.y) and ns.SetWaypoint then
        line.click = function() ns:SetWaypoint(spot.x, spot.y, name, spot.map) end
        line.tip = { name, ns:Tr("Click: the arrow points to where it starts.") }
    end
    return line
end

-- One dungeon's bundle, once its quests have been read.
local function ShowBundle(d, recs)
    local QL = C_QuestLog or {}
    local sorted = ns.DungeonQuests15Sort(recs, Level(), function(id) return QuestFlag(QL.IsQuestFlaggedCompleted, id) end,
        function(id) return QuestFlag(QL.IsOnQuest, id) end)
    local lines = {}
    local function Head(text, n) if n > 0 then lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr(text) .. "|r", right = tostring(n) } end end
    Head("To pick up before you go", #sorted.take)
    for _, rec in ipairs(sorted.take) do lines[#lines + 1] = QuestLine(rec) end
    Head("Already in your quest log", #sorted.logged)
    for _, rec in ipairs(sorted.logged) do lines[#lines + 1] = QuestLine(rec, ns:SignalHex("good") .. "  " .. ns:Tr("in log") .. "|r") end
    Head("Later, at a higher level", #sorted.later)
    for _, rec in ipairs(sorted.later) do lines[#lines + 1] = QuestLine(rec, ns:ToneHex("dim") .. "  " .. format(ns:Tr("from level %d"), tonumber(rec.minLevel) or 0) .. "|r") end
    if #lines == 0 then lines[1] = { left = ns:Tr("No quests for this dungeon that you can still do."), wrap = true } end
    table.insert(lines, 1, { left = ns:AccentHex() .. "<  " .. ns:Tr("Back") .. "|r", click = function() ns:DungeonQuests15("") end })
    return ns:ShowList("DungeonQuests15", d.name, lines, "Every quest for this dungeon, with where it starts (from Questie). Click one for the arrow.", 520, 420, { rawTitle = true })
end

-- /fgui dungeonquests [dungeon]
function ns:DungeonQuests15(text)
    local src, why
    if ns.PlannerSource then src, why = ns.PlannerSource() end
    if type(src) ~= "table" or type(src.dungeons) ~= "function" or type(src.zoneQuests) ~= "function" or type(src.quest) ~= "function" then
        if why == "waiting" then ns:Print("Questie is still loading: try again in a moment.")
        else ns:Print("Dungeon quests need Questie, which is not installed or can't be read.") end
        return false
    end
    local list = src.dungeons() or {}
    text = ns.Trim(text or "")
    if text == "" then
        local lines = {}
        for _, d in ipairs(ns.DungeonQuests15ForLevel(list, Level())) do
            lines[#lines + 1] = { left = tostring(d.name), right = ns:ToneHex("dim") .. format("%d-%d", d.minLevel, d.maxLevel) .. "|r",
                                  click = function() ns:DungeonQuests15(d.name) end }
        end
        return ns:ShowList("DungeonQuests15", "Dungeon quests", lines, "The dungeons for your level. Click one for every quest to take before you go.", 420, 320)
    end
    local d = ns.DungeonQuests15Find(list, text)
    if not d then ns:Print("No dungeon called \"%s\".", text); return false end
    local queued = ns.PlannerJob and ns.PlannerJob(function()
        local recs = {}
        for _, id in ipairs(src.zoneQuests(d.zone) or {}) do
            ns.PlannerYield()
            local ok, rec = pcall(src.quest, id)
            if ok and type(rec) == "table" then recs[#recs + 1] = rec end
        end
        ShowBundle(d, recs)
    end, "dungeonQuests15")
    if queued then ns:Print("Gathering the quests for %s...", d.name) end
    return true
end

ns.FolderFileDone("planner", "Planner15DungeonQuests.lua")
