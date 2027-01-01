local _, ns = ...
local routeAvailable = not ns.ReforgedRecorderWanted or ns:ReforgedRecorderWanted("FantasyGlassUI_Planner", "FantasyGlassUI_Gold")
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- Quest guide: follow a route one step at a time. The panel shows the step you are on, the arrow
-- points to it, and the guide moves on by itself when the step is done (a quest accepted, its
-- objectives finished, the quest handed in, a place reached, a level gained).
--
-- A guide is a list of steps, written one to a line:
--     guide: Riverglades 1-6
--     accept 123 A Fine Start | Marshal Dunn @ 37:45.2,62.1
--     do 123 A Fine Start | Kill 8 young wolves @ 37:40,60
--     turnin 123 A Fine Start | Marshal Dunn @ 37:45.2,62.1
--     goto | Cross the bridge @ 37:50,50
--     note Sell and repair
--     level 6
-- "@ map:x,y" is where (the map's number, then percent across and down); "@ x,y" means the map you
-- are on. Guides come from three places: you record one as you play (/fgui guide record My route),
-- you paste one someone gave you (/fgui guide edit), or one ships with the add-on.
------------------------------------------------------------------------------------------
ns.guideKinds = {
    accept = { "!", { 1, 0.82, 0.2 }, "Accept" },   turnin = { "?", { 1, 0.82, 0.2 }, "Turn in" },
    ["do"] = { "*", { 0.92, 0.92, 0.92 }, "Do" },   ["goto"] = { ">", { 0.5, 0.8, 1 }, "Go to" },
    note = { "-", { 0.8, 0.8, 0.8 }, "Note" },      level = { "^", { 0.5, 1, 0.5 }, "Reach level" },
    hearth = { "H", { 0.6, 0.85, 1 }, "Hearth" },   fly = { "F", { 0.6, 0.85, 1 }, "Fly" },
    learnflight = { "L", { 0.6, 0.85, 1 }, "Learn the flight point" },
    sail = { "S", { 0.6, 0.85, 1 }, "Sail" },       bind = { "B", { 0.6, 0.85, 1 }, "Set your hearthstone" },
    -- stops on the way (PlannerStops.lua): a few words and a place, nothing else
    train = { "T", { 0.85, 0.7, 1 }, "Learn from your trainer" },     vendor = { "V", { 0.85, 0.7, 1 }, "Visit the vendor" },
    mail = { "M", { 0.85, 0.7, 1 }, "Check your mail" },
    explore = { "E", { 0.5, 1, 0.7 }, "Explore" },  gather = { "G", { 0.5, 1, 0.7 }, "Gather" },
    -- a dungeon run (PlannerDungeons.lua): find a group, then run it. step.instance (the instance id), step.zone (the
    -- dungeon's area id), step.dungeon (its name), step.stopKey ("dungeon:<zone>:group" / "dungeon:<zone>:run")
    group = { "P", { 0.85, 0.7, 1 }, "Find a group" },
    dungeon = { "D", { 0.85, 0.7, 1 }, "Run the dungeon" },
}
-- Stops done when their window closes while they are the step you are on (Planner.lua ticks them).
ns.GUIDE_WINDOW_KINDS = { train = "TRAINER_CLOSED", vendor = "MERCHANT_CLOSED", mail = "MAIL_CLOSED" }
ns.GUIDE_STOP_KINDS = { train = true, vendor = true, mail = true, explore = true, gather = true }   -- (the kinds a planner stop may be)
ns.GUIDE_RUN_KINDS = { group = true, dungeon = true }   -- (a dungeon run's two steps: the inside mark, st.inside, is kept while one is up)
-- Does the inside mark (st.inside: the instance you went into while a run step was ahead) belong to this run step?
-- Its instance's, or for a written step with no number, any dungeon's. (Planned route and written guides alike.)
function ns.GuideInsideMatches(step, st)
    if type(step) ~= "table" or not ns.GUIDE_RUN_KINDS[step.kind] or type(st) ~= "table" or st.inside == nil then return false end
    if step.instance == nil then return true end
    return st.inside == step.instance
end
ns.GUIDE_PLANNED = "\1planned"          -- the planned route's name: one no saved guide can have (guide names come from a line of text)
ns.GUIDE_TRIP = "\1trip"                -- a trip followed for a while (a gold idea's Go): the plan waits, and comes back after it
local QUEST_KIND = { accept = true, turnin = true, ["do"] = true }
ns.builtinGuides = ns.builtinGuides or {}
-- Reforged: campaign text is owned by the optional planner. Preserve identifiers
-- in Core so cleanup never mistakes an uninstalled campaign for deleted user data.
local builtinCatalog = {
    ["Human 1-14 (Northshire)"] = true,
    ["Dwarf and Gnome 1-14 (Coldridge Valley)"] = true,
    ["Night Elf 1-14 (Shadowglen)"] = true,
    ["Skyborne 1-14 (Zephras Isle)"] = true,
    ["Alliance 14-60"] = true,
    ["Orc and Troll 1-14 (Valley of Trials)"] = true,
    ["Tauren 1-14 (Camp Narache)"] = true,
    ["Undead 1-14 (Deathknell)"] = true,
    ["Skyborne Horde 1-14 (Zephras Isle)"] = true,
    ["Horde 14-60"] = true,
}
function ns.GuideBuiltinKnown(name)
    return type(name) == "string" and (builtinCatalog[name] == true or ns.builtinGuides[name] ~= nil)
end
local guideLoadRetry = 0
local function LoadBuiltinCatalog(quiet)
    if ns.folderReady and ns.folderReady.planner then return true end
    if not routeAvailable or not ns.LoadPlanner then return false end
    if ns.ReforgedRecorderWanted and not ns:ReforgedRecorderWanted("FantasyGlassUI_Planner") then return false end
    if ns.CanColdLoadAddon and not ns:CanColdLoadAddon() then return false end
    -- Passive queries can occur many times per second after a failed load.
    local now = ns.AddonLoadClock and ns:AddonLoadClock() or 0
    if quiet and now < guideLoadRetry then return false end
    guideLoadRetry = now + 10
    return ns:LoadPlanner(quiet) == true
end

-- Why a planned step is there: what an accept is worth, or the time a trip saves. Only on the planned guide, only if switched on.
local function WhyText(step, guide)
    if not (type(guide) == "table" and guide.name ~= nil and guide.name == ns.GUIDE_PLANNED and ns.db and ns.db.plannerWhy ~= false) then return "" end
    if step.timed then return "  " .. ns:Tr("(timed: go straight on)") end
    local why = type(step.why) == "table" and step.why
    if not why then return "" end
    local xp, saves = tonumber(why.xp), tonumber(why.saves)
    if why.held then return "  " .. ns:Tr("(held for your trainer)") end
    if why.skin then return "  " .. ns:Tr("(skin them)") end
    if why.noPlace then return "  " .. ns:Tr("(no place known: follow the game's quest marker)") end
    if xp and xp > 0 then
        local n = xp - xp % 1
        local good, nice = pcall(BreakUpLargeNumbers or tostring, n)
        if not (good and type(nice) == "string") then nice = tostring(n) end
        return "  " .. format(ns:Tr("(+%s xp)"), nice)
    end
    if saves and saves > 0 then return "  " .. format(ns:Tr("(saves ~%d min)"), math.max(1, math.floor(saves / 60 + 0.5))) end
    local detour = tonumber(why.detour)
    if detour and detour > 0 then return "  " .. format(ns:Tr("(+%d s detour)"), math.floor(detour + 0.5)) end
    return ""
end
-- What the panel says for a step. `guide`: the guide it is on, for the planned one's "why".
function ns.GuideStepText(step, guide)
    return ns.GuideStepBase(step) .. WhyText(step, guide)
end
-- The id the game knows a step's quest by in your log (Questie may number it otherwise: PlannerRecorders.lua), or nil.
local LogId                                         -- (below, with the guide's state)
-- Has the game marked this quest failed (a timed or escort quest)? `step`: the step it is for (its title, for a
-- quest the game numbers otherwise).
local function Failed(q, step)
    local f = type(q) == "number" and C_QuestLog and C_QuestLog.IsFailed
    if type(f) ~= "function" then return false end
    local ok, v = pcall(f, (LogId and LogId(q, step)) or q)
    return ok and ns.Is(v, true)
end
ns.GuideQuestFailed = Failed
-- A quest step's progress in your log, as the log counts it: each objective's own text ("Gnoll Paw: 3/8"), or the bare
-- "3/8" when the log gives no readable text; a finished one ends in a check mark. At most four, each cut short. nil
-- when the quest is not in your log or nothing has a count. (The panel's line only: never the step's text, which
-- goes into shared plans and waypoint labels.)
local PROGRESS_TEXT = 40                            -- characters of an objective's text, at most
local function Short(t, n)
    if #t <= n then return t end
    local cut = t:sub(1, n):gsub("[\192-\255][\128-\191]*$", "")   -- (never half a letter)
    return ns.Trim(cut) .. "…"
end
local DONE_TICK = "|TInterface\\RaidFrame\\ReadyCheck-Ready:0|t"   -- (the ready-check tick the raid frames use: the game font has no check mark)
local function Progress(step)
    local sid = type(step) == "table" and LogId and LogId(step.quest, step)
    local f = sid and C_QuestLog and C_QuestLog.GetQuestObjectives
    if type(f) ~= "function" then return nil end
    local ok, list = pcall(f, sid)
    if not ok or type(list) ~= "table" or Secret(list) then return nil end
    local parts = {}
    for _, o in ipairs(list) do
        if #parts >= 4 then break end
        local a, b = type(o) == "table" and o.numFulfilled, type(o) == "table" and o.numRequired
        if type(a) == "number" and type(b) == "number" and not Secret(a) and not Secret(b) and b > 0 then
            local text = o.text
            if type(text) == "string" and not Secret(text) then
                text = ns.Trim((text:gsub("[\r\n|]", " ")))
                text = text ~= "" and Short(text, PROGRESS_TEXT) or nil
            else
                text = nil
            end
            text = text or format("%d/%d", math.min(a, b), b)
            local fin = o.finished
            if (type(fin) == "boolean" and not Secret(fin) and fin) or a >= b then text = text .. " " .. (ns.GemTick and ns.GemTick(DONE_TICK) or DONE_TICK) end
            parts[#parts + 1] = text
        end
    end
    return #parts > 0 and table.concat(parts, ", ") or nil
end
ns.GuideProgress = Progress
function ns.GuideStepBase(step)
    local k = step.kind
    local mine = ns.GuideLocalText and ns.GuideLocalText(step)          -- (14.5: the step's words in your language, when its guide has them)
    if mine then step = setmetatable({ text = mine }, { __index = step }) end
    if k == "do" and Failed(step.quest, step) then
        return (step.text or (step.title or ("#" .. step.quest))) .. "  " .. ns:Tr("(failed: abandon it and take it again)")
    end
    if k == "accept" and Failed(step.quest, step) then         -- (planned again from its giver, F9: abandon it first)
        return ns:Tr("Accept") .. ": " .. (step.title or ("#" .. step.quest)) .. "  " .. ns:Tr("(failed: abandon it and take it again)")
    end
    if k == "accept" then return ns:Tr("Accept") .. ": " .. (step.title or ("#" .. step.quest)) .. (step.text and ("  (" .. step.text .. ")") or "") end
    if k == "turnin" then return ns:Tr("Turn in") .. ": " .. (step.title or ("#" .. step.quest)) .. (step.text and ("  (" .. step.text .. ")") or "") end
    if k == "do" then return step.text or (step.title or ("#" .. step.quest)) end
    if k == "goto" then return step.text or format("%s %.0f, %.0f", ns:Tr("Go to"), step.x, step.y) end
    if k == "level" then return ns:Tr("Reach level") .. " " .. step.level end
    if k == "hearth" then return step.text or ns:Tr("Use your hearthstone") end
    if k == "fly" then return step.text or ns:Tr("Take the flight") end
    if k == "learnflight" then return step.text or ns:Tr("Learn the flight point") end
    if k == "sail" then return step.text or ns:Tr("Take the boat") end
    if k == "bind" then return step.text or ns:Tr("Set your hearthstone here") end
    if ns.GUIDE_STOP_KINDS[k] or ns.GUIDE_RUN_KINDS[k] then return step.text or ns:Tr(ns.guideKinds[k][3]) end   -- (a stop's words say what it is)
    return step.text or ""
end

-- The dock a sail step's crossing takes you to: the one farther from the step's own place (where you board), or nil.
function ns.GuideFarDock(step)
    if type(step) ~= "table" or not (step.x and step.y) then return nil end
    for _, c in ipairs(ns.PLANNER_CROSSINGS or {}) do
        if c.id == step.crossing and type(c.a) == "table" and type(c.b) == "table" then
            local function Off(d) return (d.map == step.map) and ((d.x - step.x) ^ 2 + (d.y - step.y) ^ 2) or math.huge end
            return Off(c.a) <= Off(c.b) and c.b or c.a
        end
    end
    return nil
end
-- Is this step done? `world` answers the questions about the game; `ticked` = you ticked it off yourself.
-- Is a step for this character? Steps marked for some classes or races ([WARRIOR], [NIGHTELF]) are passed
-- by everyone else; with the class and race unknown, every step is kept.
local GUIDE_CLASSES = { WARRIOR = true, PALADIN = true, HUNTER = true, ROGUE = true, PRIEST = true, SHAMAN = true,
    MAGE = true, WARLOCK = true, DRUID = true, DEATHKNIGHT = true, MONK = true }
ns.GUIDE_CLASSES = GUIDE_CLASSES
function ns.GuideStepMine(step, world)
    if type(step.only) ~= "table" or type(world) ~= "table" then return true end
    local class, race = world.classFile, world.raceFile
    local wantsClass, wantsRace, classOk, raceOk = false, false, false, false
    for word in pairs(step.only) do
        if GUIDE_CLASSES[word] then
            wantsClass = true
            if class == nil or word == class then classOk = true end
        else
            wantsRace = true
            if race == nil or word == race then raceOk = true end
        end
    end
    return (not wantsClass or classOk) and (not wantsRace or raceOk)   -- (a Human Warrior step: both must fit)
end
-- (13.5.12) The dungeon a step belongs to (its area id): a quest step marked [DUNGEON<id>], or a run step's own.
function ns.GuideDungeonOf(step)
    if type(step) ~= "table" then return nil end
    if type(step.dungeonZone) == "number" then return step.dungeonZone end
    if ns.GUIDE_RUN_KINDS[step.kind] and type(step.zone) == "number" then return step.zone end
    return nil
end
-- (13.5.15) The planner window's Group quests and Stops switches hold for written guides too:
--   Dungeon runs in my route (plannerDungeons) off: the steps marked [DUNGEON<id>] are passed by (a marked run step,
--     "[DUNGEON1581] dungeon 36 1581 ...", goes with them);
--   Plan class quests (plannerClassQuests) off: a step marked for a class ([WARRIOR]) is passed by;
--   Learn new flight points on the way (plannerLearnFlights) off: a learnflight step is passed by.
local function Off(key) return type(ns.db) == "table" and ns.db[key] == false end
function ns.GuideDungeonsOn() return not Off("plannerDungeons") end
local function ClassStep(step)
    if type(step.only) ~= "table" then return false end
    for word in pairs(step.only) do if ns.GUIDE_CLASSES[word] then return true end end
    return false
end
function ns.GuideStepDone(step, world, ticked)
    if ticked then return true end
    if not ns.GuideStepMine(step, world) then return true end       -- (another class's or race's step)
    if step.dungeonMarked and not ns.GuideDungeonsOn() then return true end    -- (the planner window's switches, 13.5.15)
    if Off("plannerClassQuests") and ClassStep(step) then return true end
    if step.kind == "learnflight" and Off("plannerLearnFlights") then return true end
    local k, q = step.kind, step.quest
    if k == "accept" then   -- (a failed quest in your log is not taken yet: abandon it and take it again, F9)
        return (world.onQuest(q, step) and not (type(world.failed) == "function" and world.failed(q, step) == true)) or world.completed(q, step)
    end
    if k == "turnin" then return world.completed(q, step) end
    if k == "do" then return world.completed(q, step) or world.ready(q, step) end
    if k == "goto" then return world.near(step) end
    if k == "level" then return (world.level or 0) >= step.level end
    local function Ask1(fn, arg) return type(fn) == "function" and fn(arg) == true end
    local function Landed(to)                                 -- (where a flight or the hearthstone takes you: within 60 yards)
        return type(to) == "table" and type(world.near) == "function" and world.near(to, 60) == true
    end
    if k == "fly" then
        if step.node and Ask1(world.landedAt, step.node) then return true end
        if Landed(step.to) then return true end
        return not step.node and step.x ~= nil and Ask1(world.near, step)
    end
    if k == "hearth" then return Landed(step.to) or Ask1(world.hearthed, step) end
    if k == "learnflight" then return Ask1(world.knownFlight, step.node) end
    if k == "sail" then return Ask1(world.crossed, step.crossing) or Landed(ns.GuideFarDock(step)) end   -- (or at the far dock: a crossing with no loading screen, after a /reload on board)
    if k == "bind" then return world.bind ~= nil and world.bind == step.text end
    if k == "explore" or k == "gather" then return step.x ~= nil and Ask1(world.near, step) end   -- (passing it is enough)
    if k == "group" then                                      -- (three in your group, or already inside the dungeon)
        local n = type(world.groupSize) == "function" and tonumber(world.groupSize()) or 0
        if n and n >= 3 then return true end
        local st = ns.GuideState and ns.GuideState()
        return ns.GuideInsideMatches(step, st)
    end
    if k == "dungeon" then return Ask1(world.ranDungeon, step) end   -- (been inside, and out again alive)
    return false                                              -- (train, vendor, mail: ticked when the window closes)
end
-- The first step from `from` on that is not done (one past the end when all are).
-- `skipped`: steps you skipped (passed over, never counted as done).
function ns.GuideNext(steps, from, world, ticked, skipped)
    local i = math.max(1, from or 1)
    while steps[i] and ((skipped and skipped[i]) or ns.GuideStepDone(steps[i], world, ticked and ticked[i])) do i = i + 1 end
    return i
end

-- The game, as the guide sees it --------------------------------------------------------------
local function Ask(fn, id)
    if type(fn) ~= "function" then return false end
    local ok, v = pcall(fn, id)
    return ok and ns.Is(v, true)
end
local function Here()
    local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    if type(map) ~= "number" or Secret(map) then return nil end
    local x, y = nil, nil
    if ns.MapPosition then x, y = ns.MapPosition(map, "player") end
    if not x then return map end
    return map, math.floor(x * 1000 + 0.5) / 10, math.floor(y * 1000 + 0.5) / 10
end
ns.GuideHere = Here
ns.GUIDE_NEAR = 15                                            -- yards: close enough to count as "there"
-- (one table, made once: each look refreshes its level and hearthstone; the questions read C_QuestLog as it is then)
local theWorld
local function Planner(fn, arg)
    if type(fn) ~= "function" then return false end
    local ok, v = pcall(fn, arg)
    return ok and v == true
end
local function QL() return C_QuestLog or {} end
local State                                         -- (below, with the guide's state)
-- How many are in your group (0 when it can't be read).
local function GroupSize()
    if type(GetNumGroupMembers) ~= "function" then return 0 end
    local ok, n = pcall(GetNumGroupMembers)
    if not ok or type(n) ~= "number" or Secret(n) then return 0 end
    return n
end
-- Are you in a dungeon or raid instance: true, its instance id and its name (GetInstanceInfo's name and 8th value).
local function InInstance()
    if type(IsInInstance) ~= "function" then return false, nil, nil end
    local ok, inside, kind = pcall(IsInInstance)
    if not ok or Secret(inside) or Secret(kind) or inside ~= true or not (kind == "party" or kind == "raid") then return false, nil, nil end
    if type(GetInstanceInfo) ~= "function" then return true, nil, nil end
    local got = { pcall(GetInstanceInfo) }
    if not got[1] then return true, nil, nil end
    local name, id = got[2], got[9]
    if Secret(name) or type(name) ~= "string" then name = nil end
    if Secret(id) or type(id) ~= "number" then id = nil end
    return true, id, name
end
-- Out in the open world and alive (a release at the graveyard is not leaving; nor is another instance, a ghost
-- through the wrong portal, or this one with its id unread).
local function OutAlive()
    if InInstance() then return false end
    return not ns.Yes(UnitIsDeadOrGhost and UnitIsDeadOrGhost("player"))
end
-- The dungeon you have run: the inside mark's instance once you are out again, alive; nil otherwise. `st`: the guide
-- state (else yours; on a trip, the plan that waits keeps the mark).
function ns.GuideLeftDungeon(st)
    st = st or (State and State())
    if type(st) ~= "table" then return nil end
    local mark = st.inside
    if mark == nil and type(st.resume) == "table" then mark = st.resume.inside end
    if type(mark) ~= "number" then return nil end
    return OutAlive() and mark or nil
end
-- Your class and race as the guide's step marks name them ("WARRIOR", "NIGHTELF"), or nil.
local function Who()
    local class, race
    local okC, _, cf = pcall(UnitClass, "player")
    if okC and type(cf) == "string" and not Secret(cf) and cf ~= "" then class = cf:upper():gsub("%s", "") end
    local okR, _, rf = pcall(UnitRace, "player")
    if okR and type(rf) == "string" and not Secret(rf) and rf ~= "" then race = rf:upper():gsub("[%s_]", "") end
    if race and race:find("^SKYBORNE") then race = "SKYBORNE" end      -- (WoW: Forever's Skyborne, either side)
    if race == "SCOURGE" then race = "UNDEAD" end                      -- (13.5.14: the game's own word for the Undead)
    return class, race
end
function ns:GuideWorld()
    local level = UnitLevel and UnitLevel("player")
    local bind
    if GetBindLocation then
        local ok, v = pcall(GetBindLocation)
        if ok and type(v) == "string" and not Secret(v) and v ~= "" then bind = v end
    end
    if theWorld then
        theWorld.bind, theWorld.level = bind, (type(level) == "number" and not Secret(level)) and level or 0
        if not theWorld.classFile then theWorld.classFile, theWorld.raceFile = Who() end
        return theWorld
    end
    local classFile, raceFile = Who()
    theWorld = {
        bind = bind, classFile = classFile, raceFile = raceFile,
        knownFlight = function(node) return Planner(ns.PlannerKnownFlight, node) end,
        landedAt = function(node) return Planner(ns.PlannerLandedAt, node) end,
        crossed = function(crossing) return Planner(ns.PlannerCrossed, crossing) end,
        -- (a step's quest by the id the game knows it by: LogId; done also by the hand-ins kept, PlannerRecorders.lua)
        onQuest = function(id, step) return LogId(id, step) ~= nil end,
        failed = function(id, step) return Failed(id, step) end,
        completed = function(id) return (ns.PlannerQuestDone and ns.PlannerQuestDone(id)) or Ask(QL().IsQuestFlaggedCompleted, id) end,
        ready = function(id, step)
            local sid = LogId(id, step) or id
            return Ask(QL().IsComplete, sid) or Ask(QL().ReadyForTurnIn, sid)
        end,
        level = (type(level) == "number" and not Secret(level)) and level or 0,
        hearthed = function(step) return ns.GuideHearthed(step, theWorld.bind) end,
        groupSize = function() return GroupSize() end,
        inInstance = function() return InInstance() end,
        ranDungeon = function(step)                           -- (inside it once, out in the open world now, and not a ghost)
            if not ns.GuideInsideMatches(step, State()) then return false end
            return OutAlive()
        end,
        near = function(step, radius)
            if not (step.x and step.y and ns.MapPosition and ns.WayArrow) then return false end
            if ns.Yes(UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")) then return false end   -- (a ghost running to its body passes places, never reaches them)
            local map = step.map or Here()
            if not map then return false end
            local px, py = ns.MapPosition(map, "player")
            if not px then return false end
            local w, h = 1000, 667
            if ns.MapWorldSize then w, h = ns.MapWorldSize(map) end
            local _, distance = ns.WayArrow(px, py, step.x / 100, step.y / 100, w, h, 0)
            return distance < (tonumber(radius) or ns.GUIDE_NEAR)
        end,
    }
    return theWorld
end
-- The hearth step without a place: done once you stand where your hearthstone is set (by the place's name, as the
-- game gives it) after being somewhere else while the step was up. `hearthFrom`: that step, and whether you were away.
local hearthFrom
local function ZoneTexts()
    local out = {}
    for _, f in ipairs({ GetMinimapZoneText, GetSubZoneText, GetZoneText }) do
        if type(f) == "function" then
            local ok, t = pcall(f)
            if ok and type(t) == "string" and not Secret(t) and t ~= "" then out[#out + 1] = t end
        end
    end
    return out
end
function ns.GuideHearthed(step, bind)
    if type(bind) ~= "string" then return false end
    local here = false
    for _, t in ipairs(ZoneTexts()) do if t == bind then here = true end end
    if not (hearthFrom and hearthFrom.step == step) then hearthFrom = { step = step, away = not here } end
    if not here then hearthFrom.away = true; return false end
    return hearthFrom.away == true
end

-- Guides kept with the settings (for every character), and the one this character is following ----
-- (made in the saved settings only when something is written: reading, as every quest event does, makes nothing,
-- so a character that never followed a guide saves nothing of it)
local function Store(create)
    if type(ns.root) ~= "table" then return {}, {} end
    if create then
        if type(ns.root.guides) ~= "table" then ns.root.guides = {} end
        if type(ns.root.guideState) ~= "table" then ns.root.guideState = {} end
    end
    return type(ns.root.guides) == "table" and ns.root.guides or {}, type(ns.root.guideState) == "table" and ns.root.guideState or {}
end
function ns:GuideGet(name)
    local guides, state = Store()
    if name ~= nil and name == ns.GUIDE_PLANNED then                -- the planned route: kept with your place in it
        local st = state[ns:CharKey()]
        local plan = type(st) == "table" and st.name == name and st.plan
        return (type(plan) == "table" and type(plan.steps) == "table") and plan or nil
    end
    if name ~= nil and name == ns.GUIDE_TRIP then                   -- a trip: kept with the state it paused (st.trip)
        local st = state[ns:CharKey()]
        local trip = type(st) == "table" and st.name == name and st.trip
        return (type(trip) == "table" and type(trip.steps) == "table") and trip or nil
    end
    if guides[name] then return guides[name] end
    if not ns.builtinGuides[name] and ns.GuideBuiltinKnown(name) then LoadBuiltinCatalog(true) end
    return ns.builtinGuides[name]
end
-- A hidden name ("\1planned", "\1trip"): the plan's and a trip's, never a saved guide's.
local function HiddenName(name) return type(name) == "string" and name:sub(1, 1) == "\1" end
ns.GuideHiddenName = HiddenName
-- (13.5.14) A guide that ships with the add-on for one faction ("Alliance" / "Horde"): listed for that faction's
-- characters only. Your own guides, and any guide while the faction can't be read, are listed for everyone.
function ns.GuideForFaction(guide)
    if type(guide) ~= "table" or type(rawget(guide, "faction")) ~= "string" or type(UnitFactionGroup) ~= "function" then return true end
    local ok, mine = pcall(UnitFactionGroup, "player")
    if not ok or type(mine) ~= "string" or Secret(mine) or (mine ~= "Alliance" and mine ~= "Horde") then return true end
    return rawget(guide, "faction") == mine
end
function ns:GuideNames()
    local guides = Store()
    local names, seen = {}, {}
    for _, source in ipairs({ guides, ns.builtinGuides }) do
        for name, guide in pairs(source) do   -- (a hidden name, or a record with no steps, from before 13.0: not listed)
            if not seen[name] and type(name) == "string" and not HiddenName(name) and type(guide) == "table"
                and (source == guides or ns.GuideForFaction(guide)) and type(guide.steps) == "table" then
                seen[name] = true; names[#names + 1] = name
            end
        end
    end
    table.sort(names)
    return names
end
function ns:GuideSave(guide)
    if type(guide) ~= "table" or type(guide.name) ~= "string" or ns.Trim(guide.name) == "" then return false, "The guide needs a name (a first line such as \"guide: My route\")." end
    if HiddenName(guide.name) then return false, "Give the guide a name of its own." end   -- (the plan's or a trip's: GuideGet never reads it from here)
    local guides = Store(true)
    guides[guide.name] = { name = guide.name, steps = guide.steps or {}, author = guide.author, version = guide.version, lang = guide.lang }   -- (14.5: who wrote it, its version, its language)
    return true
end
-- Saved before 13.0.1: a guide stored under a hidden name by the route editor's Save. Removed at login.
function ns.GuideForgetHidden()
    local guides = Store()
    local gone = 0
    for name in pairs(guides) do                       -- (clearing a field while walking the table is allowed in Lua)
        if HiddenName(name) then guides[name] = nil; gone = gone + 1 end
    end
    return gone
end
if routeAvailable then
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "PLAYER_LOGIN")
    ev:SetScript("OnEvent", function(_, event) if event == "PLAYER_LOGIN" then pcall(ns.GuideForgetHidden) end end)
end
function ns:GuideDelete(name)
    local guides, state = Store()
    if not guides[name] then return false end
    guides[name] = nil
    local mine = state[ns:CharKey()]
    if mine and mine.name == name and not ns.GuideBuiltinKnown(name) then state[ns:CharKey()] = nil end
    return true
end
State = function()
    local _, state = Store()
    return state[ns:CharKey()]
end
ns.GuideState = State
-- The steps of the guide you follow (the plan, a trip or a written guide): their quests are never matched to one another,
-- and a log entry that is one of them is never matched to another (PlannerRecorders.lua).
local function GuideSteps()
    local st = State()
    local guide = type(st) == "table" and st.name ~= nil and ns:GuideGet(st.name) or nil
    return type(guide) == "table" and type(guide.steps) == "table" and guide.steps or nil
end
LogId = function(id, step)
    if type(id) ~= "number" then return nil end
    if not ns.PlannerServerId then return Ask(QL().IsOnQuest, id) and id or nil end
    local name, level
    if type(step) == "table" and step.quest == id then name, level = step.title, step.qlevel end
    return ns.PlannerServerId(id, name, level, name and GuideSteps() or nil)
end
-- On a trip (Go: a gold idea's way there): the trip is followed under ns.GUIDE_TRIP, and the state you were in
-- (the planned route, a written guide, or none) waits in st.resume, one level deep.
local function OnTrip(st)
    return type(st) == "table" and st.name ~= nil and st.name == ns.GUIDE_TRIP and type(st.trip) == "table" and type(st.trip.steps) == "table"
end
function ns.GuideOnTrip() return OnTrip(State()) end

local panel
local Draw
local FailedCheck, NotHere                          -- (the guide's events and its 1 s look, below)

-- Seams (what the planner uses of the guide):
--   GUIDE_PLANNED
--   GUIDE_RUN_KINDS
--   GUIDE_STOP_KINDS
--   GUIDE_TRIP
--   GUIDE_WINDOW_KINDS
--   GuideAdvance
--   GuideEndTrip
--   GuideFollow
--   GuideGet
--   GuideHere
--   GuideKeepRoute
--   GuideLeftDungeon
--   GuideLine
--   GuideList
--   GuideMenu
--   GuideMovedText
--   GuideOn
--   GuideOnTrip
--   GuidePanelEntries
--   GuidePanelShown
--   GuideParse
--   GuideParseLine
--   GuidePlanAgain
--   GuidePlanFailed
--   GuideRedraw
--   GuideRegisterAction
--   GuideRegisterAdvance
--   GuideRegisterCommand
--   GuideRegisterLine
--   GuideRegisterTitle
--   GuideReputation
--   GuideSave
--   GuideSaySent
--   GuideSetPlan
--   GuideShowPanel
--   GuideSkip
--   GuideSkipQuest
--   GuideSkipped
--   GuideSkippedText
--   GuideStartTrip
--   GuideState
--   GuideStepBase
--   GuideStop
--   GuideText
--   GuideWorld
-- end of seams
-- (Every ns.Guide* and ns.GUIDE_* a Planner*.lua file uses is listed here and defined in this file: the small API the
-- planner may lean on; tests/test_addon.py::test_guide_seams_listed keeps it true. No file wraps a ns.Guide* function.)
--
-- What other files add to the panel (each list in the order first added; the same key again replaces
-- in place, fn nil removes):
--   ns.GuideRegisterLine(key, fn(st, steps, at) -> text|nil)    a faint line under the advice
--   ns.GuideRegisterTitle(key, fn(st) -> text|nil)              " · text" after the title
--   ns.GuideRegisterAction("step"|"panel", key, label, fn(step), shown(step), anyGuide)   a menu entry (label: English, or fn(step)
--                                                                -> text); anyGuide: a panel entry offered whatever guide you follow,
--                                                                not only the planned route (the "..." then shows for any guide)
--   ns.GuideRegisterAdvance(key, fn(st, guide, step, at, moved, resumed))  the step you are on changed (resumed: the
--                                                                first advance after a login or /reload, the step you were on: not new)
--   ns.GuideRegisterCommand(word, fn(rest))                      /fgui guide <word> ...
-- Each is called through pcall (a command word too); a failure goes to ns.errors as "Guide hook <key>: <error>".
-- Menu labels stay English (or text a label fn made) until ns:GuideMenu, the one place they go through ns:Tr.
local extraLines, titleParts, stepActions, panelActions, advanceHooks, commands = {}, {}, {}, {}, {}, {}
local function Register(list, key, entry)
    if key == nil then return end
    for i, e in ipairs(list) do
        if e.key == key then
            if entry then entry.key = key; list[i] = entry else table.remove(list, i) end
            return
        end
    end
    if entry then entry.key = key; list[#list + 1] = entry end
end
local function Hook(key, fn, ...)
    local ok, v = pcall(fn, ...)
    if ok then return v end
    if type(ns.errors) == "table" and #ns.errors < 60 then ns.errors[#ns.errors + 1] = "Guide hook " .. tostring(key) .. ": " .. tostring(v) end
    return nil
end
local function Fn(fn, entry) return type(fn) == "function" and entry or nil end
function ns.GuideRegisterLine(key, fn) Register(extraLines, key, Fn(fn, { fn = fn })) end
function ns.GuideRegisterTitle(key, fn) Register(titleParts, key, Fn(fn, { fn = fn })) end
function ns.GuideRegisterAction(where, key, label, fn, shown, anyGuide)
    local list = (where == "step" and stepActions) or (where == "panel" and panelActions) or nil
    if list then Register(list, key, Fn(fn, { label = label, fn = fn, shown = shown, any = anyGuide and true or nil })) end
end
function ns.GuideRegisterAdvance(key, fn) Register(advanceHooks, key, Fn(fn, { fn = fn })) end
function ns.GuideRegisterCommand(word, fn)
    if type(word) ~= "string" or word == "" then return end
    commands[word:lower()] = type(fn) == "function" and fn or nil
end
-- Is an action's entry shown for this step (no shown(): always)? Its label.
local function ActionShown(e, step)
    if type(e.shown) ~= "function" then return true end
    return Hook(e.key, e.shown, step) == true
end
local function ActionLabel(e, step)
    if type(e.label) == "function" then
        local t = Hook(e.key, e.label, step)
        return type(t) == "string" and t or tostring(e.key)
    end
    return tostring(e.label)
end
local function StepEntries(step)
    local out = {}
    for _, e in ipairs(stepActions) do
        if ActionShown(e, step) then out[#out + 1] = { ActionLabel(e, step), function() e.fn(step) end } end
    end
    return out
end
-- (anyOnly: following a guide that is not the planned route, only the entries offered for any guide)
local function PanelEntries(step, anyOnly)
    local out = {}
    for _, e in ipairs(panelActions) do
        if (e.any or not anyOnly) and ActionShown(e, step) then out[#out + 1] = { ActionLabel(e, step), function() e.fn(step) end } end
    end
    return out
end
-- Is any entry of `list` shown for this step? (No tables made: the panel asks on every draw.)
local function HasEntries(list, step, anyOnly)
    for _, e in ipairs(list) do if (e.any or not anyOnly) and ActionShown(e, step) then return true end end
    return false
end
-- The entries shown for a step: { { label, fn } } (labels as registered: ns:GuideMenu translates them).
ns.GuideStepEntries = StepEntries          -- the registered step actions only (not the built-in skip entry)
ns.GuidePanelEntries = PanelEntries        -- the registered panel actions shown now (what the "..." button lists)
-- Where the step is, for the arrow: its own place, or where the game says the quest goes next.
local function PlaceOf(step)
    if step.x and step.y then return step.map, step.x, step.y end
    if step.quest and step.kind ~= "accept" and C_QuestLog and C_QuestLog.GetNextWaypoint then
        local ok, map, x, y = pcall(C_QuestLog.GetNextWaypoint, step.quest)
        if ok and type(map) == "number" and type(x) == "number" and type(y) == "number" and not Secret(map) and not Secret(x) and not Secret(y) then return map, x * 100, y * 100 end
    end
end
-- A step on a map you are not on: the arrow points at the next leg of the way there, from the planner's travel:
-- the flight master, the dock, or where your way leaves the map you are on.
-- (A planned route's own travel steps, a flight, a boat, the hearthstone, come before such a step and are pointed
-- at as they are; this is the walk between maps a plan leaves out, and a written guide's steps.)
-- Fractions of `map` for a world spot on continent c (off the map: below 0 or above 1), or nil.
local function MapFraction(map, c, wx, wy)
    local c0, ax, ay = ns.PlannerWorldPos(map, 0, 0)
    local c1, bx, by = ns.PlannerWorldPos(map, 100, 0)
    local c2, dx, dy = ns.PlannerWorldPos(map, 0, 100)
    if not (c0 ~= nil and c0 == c and c1 == c and c2 == c) then return nil end
    local e1x, e1y, e2x, e2y, px, py = bx - ax, by - ay, dx - ax, dy - ay, wx - ax, wy - ay
    local det = e1x * e2y - e1y * e2x
    if det == 0 then return nil end
    return (px * e2y - py * e2x) / det, (e1x * py - e1y * px) / det
end
-- Where the straight way from (fx, fy) to (u, v) leaves the map (fractions); the spot itself when it is on it.
local function MapEdge(fx, fy, u, v)
    local t = 1
    for _, a in ipairs({ { fx, u }, { fy, v } }) do
        local from, to = a[1], a[2]
        if to > 1 and to ~= from then t = math.min(t, (1 - from) / (to - from)) end
        if to < 0 and to ~= from then t = math.min(t, (0 - from) / (to - from)) end
    end
    t = math.max(0, t)
    return fx + (u - fx) * t, fy + (v - fy) * t
end
-- map, x, y (percent), the leg's words (nil: the step's own), and whether reaching it switches to another kind of
-- travel (a walk to the flight master, the dock or the place you hearth from); nil when the arrow points at the step.
-- A walk to the map's edge does not switch: it is worked out again once you are on another map. The last value:
-- a spot you pass through, not one to arrive at (the map's edge, or where you stand when you are there already).
local function LegPlace(map, x, y)
    if not (type(map) == "number" and ns.PlannerTravel and ns.PlannerWorldPos and ns.MapPosition) then return nil end
    if ns.MapPosition(map, "player") then return nil end            -- (on its map, or on one it holds: the arrow points there itself)
    local hereMap, hx, hy = Here()
    if not (hereMap and hx and hereMap ~= map) then return nil end
    local okF, faction = pcall(UnitFactionGroup, "player")
    local ctx = { speed = ns.PLANNER_SPEED and ns.PLANNER_SPEED.run or 7, crossings = ns.PLANNER_CROSSINGS or {},
        flights = ns.PlannerFlightPoints and ns.PlannerFlightPoints() or {}, faction = (okF and type(faction) == "string" and not Secret(faction)) and faction or nil }
    local ok, _, legs = pcall(ns.PlannerTravel, { map = hereMap, x = hx, y = hy }, { map = map, x = x, y = y }, ctx)
    local leg, after = ok and type(legs) == "table" and legs[1], ok and type(legs) == "table" and legs[2]
    if type(leg) ~= "table" or type(leg.to) ~= "table" then return nil end   -- (no way there known: the arrow says "another map")
    local to, label, there = leg.to, nil, false
    if leg.kind ~= "run" then to, after, there = { map = hereMap, x = hx, y = hy }, leg, true end   -- (at the flight master or the dock already)
    if leg.kind == "run" and type(after) == "table" and after.kind ~= "run" then  -- (a few yards from it: there already)
        local c1, ax, ay = ns.PlannerWorldPos(hereMap, hx, hy)
        local c2, bx, by = ns.PlannerWorldPos(to.map, to.x, to.y)
        if c1 ~= nil and c1 == c2 and ((bx - ax) ^ 2 + (by - ay) ^ 2) ^ 0.5 < ns.GUIDE_NEAR then
            to, leg, there = { map = hereMap, x = hx, y = hy }, after, true
        end
    end
    local kind = type(after) == "table" and after.kind or nil
    if kind == "fly" then label = ns:Tr("Take the flight")
    elseif kind == "sail" then label = (ns.PlannerSailText and ns.PlannerSailText(after)) or ns:Tr("Take the boat")
    elseif kind == "hearth" then label = ns:Tr("Use your hearthstone") end
    local switches = leg.kind == "run" and (kind == "fly" or kind == "sail" or kind == "hearth")
    if ns.MapPosition(to.map, "player") then return to.map, to.x, to.y, label, switches, there end   -- (there already: no arrival)
    local c, wx, wy = ns.PlannerWorldPos(to.map, to.x, to.y)
    local u, v
    if c then u, v = MapFraction(hereMap, c, wx, wy) end
    if not u then return nil end
    local inside = u >= 0 and u <= 1 and v >= 0 and v <= 1
    u, v = MapEdge(hx / 100, hy / 100, u, v)
    return hereMap, u * 100, v * 100, label, switches and inside, not inside
end
-- TomTom (the optional waypoint add-on, when it is loaded and its switch is on): the guide's waypoint goes there, and
-- our own arrow stays hidden (TomTom shows its own: crazy = true).
local tomUid, tomOwner, tomRemove
local function TomTomMethod(owner, key)
    if ns:IsSecret(owner) or type(owner) ~= "table" then return nil end
    local ok, fn = pcall(function() return owner[key] end)
    if ok and not ns:IsSecret(fn) and type(fn) == "function" then return fn end
end
local function TomTomAddon()
    if not (ns.db and ns.db.plannerTomTom ~= false) then return nil end
    if TomTomMethod(TomTom, "AddWaypoint") and TomTomMethod(TomTom, "RemoveWaypoint") then return TomTom end
end
local function TomTomClear()
    if tomUid == nil then return true end
    -- Keep the original owner, not the current global, if another addon replaced it.
    local ok, removed = pcall(tomRemove, tomOwner, tomUid)
    if not ok or ns:IsSecret(removed) or removed == false then return false end
    tomUid, tomOwner, tomRemove = nil, nil, nil
    return true
end
local function TomTomSet(tt, map, x, y, title)
    if tomUid ~= nil then return false end        -- failed cleanup: native arrow remains available
    if ns:IsSecret(map) or ns:IsSecret(x) or ns:IsSecret(y) or ns:IsSecret(title) then return false end
    if type(map) ~= "number" or map <= 0 or map >= math.huge or map ~= math.floor(map)
        or type(x) ~= "number" or x ~= x or x < 0 or x > 100
        or type(y) ~= "number" or y ~= y or y < 0 or y > 100 then return false end
    if title ~= nil and type(title) ~= "string" then return false end
    local add, remove = TomTomMethod(tt, "AddWaypoint"), TomTomMethod(tt, "RemoveWaypoint")
    if not add or not remove then return false end
    local ok, uid = pcall(add, tt, map, x / 100, y / 100, { title = title, persistent = false, crazy = true, from = "Fantasy Glass UI" })
    if not ok or ns:IsSecret(uid) or uid == nil or uid == false then return false end
    tomUid, tomOwner, tomRemove = uid, tt, remove
    return true
end
local pointed, legMap, legSpot, pointedTomTom      -- (legSpot: a leg that switches to another kind of travel when reached)
local legReached                                    -- (the last leg spot reached, and the map you were on: never pointed at again there)
local legCache                                      -- (the leg worked out for one step on one map: { step, index, here, result })
local pointPending                                  -- (a leg not worked out in a fight: the 1 s look points once the fight is over)
-- LegPlace, kept per step and map (worked out again after a leg is reached); in a fight, false when not yet known.
local function LegFor(step, index, map, x, y)
    local here = Here()
    local c = legCache
    if c and c.step == step and c.index == index and c.here == here then return unpack(c.result, 1, 6) end
    if (ns.MapPosition and ns.MapPosition(map, "player")) or here == map then return nil end   -- (on its map: the arrow points there itself)
    if InCombatLockdown() then return false end              -- (no travel worked out in a fight: the arrow keeps what it shows)
    local result = { LegPlace(map, x, y) }
    legCache = { step = step, index = index, here = here, result = result }
    return unpack(result, 1, 6)
end
-- (13.5.1) The quest's mobs: on a "do" step the arrow points to the nearest spawn, in yards, of a creature or object
-- the step still needs (an objective not yet complete in your quest log), from Questie's spawns through the planner
-- (ns.PlannerQuestTargets). Only spawns on a map you are on count: none there, and the arrow points at the step's own
-- spot, as it does without Questie, for a quest Questie does not know, or with "Arrow points to the nearest quest mob" off.
-- The nearest is picked again every GUIDE_MOB_EVERY seconds or GUIDE_MOB_MOVE yards (the 1 s look asks), and at once when
-- the quest log changes; never every frame. Each step's targets are read once (none known: asked again after a while).
ns.GUIDE_MOB_EVERY, ns.GUIDE_MOB_MOVE, ns.GUIDE_MOB_RETRY = 2, 20, 15
ns.guideMobPicks = 0                                -- (how many picks were made: the smoke test counts them)
local mobList, mobPick, pointedMob                  -- (one step's targets; the last pick; the spot the arrow was given)
local function MobOn() return not (ns.db and ns.db.guideMobArrow == false) end
local function Now() return GetTime and GetTime() or 0 end
local function MobTargets(step)
    local c, now = mobList, Now()
    if c and c.step == step and (c.targets or (now >= c.at and now - c.at < ns.GUIDE_MOB_RETRY)) then return c.targets end
    local targets
    if type(step.quest) == "number" and ns.PlannerQuestTargets then
        local ok, v = pcall(ns.PlannerQuestTargets, step.quest)
        if ok and type(v) == "table" and #v > 0 then targets = v end
    end
    mobList = { step = step, targets = targets, at = now }
    return targets
end
-- The quest log's objectives of the step's quest (nil when it is not in your log, or the game hides them).
local function MobLog(step)
    local sid = LogId(step.quest, step)
    local f = QL().GetQuestObjectives
    if not sid or type(f) ~= "function" then return nil end
    local ok, list = pcall(f, sid)
    if not ok or type(list) ~= "table" or Secret(list) then return nil end
    return list
end
local function ObjectiveDone(o)
    if type(o) ~= "table" then return false end
    local fin = o.finished
    if type(fin) == "boolean" and not Secret(fin) then return fin end
    local need, have = o.numRequired, o.numFulfilled
    if type(need) == "number" and type(have) == "number" and not Secret(need) and not Secret(have) and need > 0 then return have >= need end
    return false                                    -- (hidden: still needed)
end
-- Is this target done? Its log objective by its name in the objective's words, else the one in its place.
local function TargetDone(t, log)
    if not log then return false end
    for _, word in ipairs({ t.name, t.text }) do
        if type(word) == "string" and word ~= "" then
            local low = word:lower()
            for _, o in ipairs(log) do
                local text = type(o) == "table" and o.text
                if type(text) == "string" and not Secret(text) and text:lower():find(low, 1, true) then return ObjectiveDone(o) end
            end
        end
    end
    return ObjectiveDone(log[t.index])
end
-- The nearest spawn still needed, on a map you are on: { map, x, y, name }, or nil.
local function MobNearest(step, targets)
    local log = MobLog(step)
    local best, bestD
    local at, size = {}, {}                         -- (your place on each map asked once a pick, and its size)
    for _, t in ipairs(targets) do
        if type(t) == "table" and type(t.spawns) == "table" and not TargetDone(t, log) then
            for _, s in ipairs(t.spawns) do
                local m = type(s) == "table" and s.map
                if type(m) == "number" and type(s.x) == "number" and type(s.y) == "number" then
                    if at[m] == nil then
                        local px, py = ns.MapPosition(m, "player")
                        at[m] = px and { px, py } or false
                        if px then size[m] = { ns.MapWorldSize(m) } end
                    end
                    local p = at[m]
                    if p then
                        local _, d = ns.WayArrow(p[1], p[2], s.x / 100, s.y / 100, size[m][1], size[m][2], 0)
                        if not bestD or d < bestD then
                            best, bestD = s, d
                            if not s.name then s.name = t.name end      -- (no name of its own: the objective's)
                        end
                    end
                end
            end
        end
    end
    return best
end
-- The spot the arrow points to for a step's mobs (the last pick while it is fresh), or nil for the step's own spot.
local function MobSpot(step)
    if not (type(step) == "table" and step.kind == "do" and MobOn() and ns.MapPosition and ns.WayArrow and ns.MapWorldSize) then mobPick = nil; return nil end
    local now, p = Now(), mobPick
    if p and p.step == step and not p.stale and now >= p.at and now - p.at < ns.GUIDE_MOB_EVERY then
        local moved = false                         -- (a pick stands until you have moved far enough from where it was made)
        if p.map then
            local x, y = ns.MapPosition(p.map, "player")
            if not x then moved = true
            else
                local w, h = ns.MapWorldSize(p.map)
                local _, d = ns.WayArrow(p.px, p.py, x, y, w, h, 0)
                moved = d >= ns.GUIDE_MOB_MOVE
            end
        end
        if not moved then return p.spot end
    end
    local targets = MobTargets(step)
    local spot = targets and MobNearest(step, targets) or nil
    local map = Here()
    local px, py
    if map then px, py = ns.MapPosition(map, "player") end
    mobPick = { step = step, at = now, map = px and map or nil, px = px, py = py, spot = spot }
    ns.guideMobPicks = ns.guideMobPicks + 1
    return spot
end
-- The quest log changed (a kill, a pelt looted): the next look picks again, whatever the time.
function ns.GuideMobStale() if mobPick then mobPick.stale = true end end
local function Point(step, index)
    if not step then
        if pointed and ns.waypoint and ns.waypoint.quiet then ns:ClearWaypoint(true) end
        TomTomClear()
        pointed, legMap, legSpot, legReached, legCache, pointPending = nil, nil, nil, nil, nil, nil
        mobPick, pointedMob = nil, nil
        return
    end
    local tt = TomTomAddon()                                  -- (pointed again: a new step, a leg on another map, TomTom on or off, another mob)
    local mob = MobSpot(step)
    if pointed == index and mob == pointedMob and not (legMap and Here() ~= legMap) and rawequal(tt, pointedTomTom) then return end
    local map, x, y = PlaceOf(step)
    if mob then map, x, y = mob.map, mob.x, mob.y end         -- (on a map you are on: no leg to work out)
    local lm, lx, ly, words, switches, atEdge
    if x and not mob then
        lm, lx, ly, words, switches, atEdge = LegFor(step, index, map, x, y)
        if lm == false then pointPending = true; return end
    end
    pointPending = nil
    if legReached and legReached.here ~= Here() then legReached = nil end   -- (on another map: a spot may be pointed at again)
    pointed, legMap, legSpot, pointedTomTom, pointedMob = index, nil, nil, tt, mob
    local label = ns.GuideStepText(step)
    local edge = false
    if lm then
        map, x, y, label, legMap, edge = lm, lx, ly, words or label, Here(), atEdge == true
        local seen = legReached and legReached.map == lm and math.abs(legReached.x - lx) < 0.05 and math.abs(legReached.y - ly) < 0.05
        if switches and not seen then legSpot = { map = lm, x = lx, y = ly } end
    end
    TomTomClear()
    if tt and x then
        local title = (mob and mob.name) and (mob.name .. " · " .. tostring(label)) or label
        if TomTomSet(tt, map or Here(), x, y, title) then
            if ns.waypoint and ns.waypoint.quiet then ns:ClearWaypoint(true) end
            return
        end
    end
    if x and ns.SetWaypoint then
        ns:SetWaypoint(x, y, label, map, true)
        if edge and ns.waypoint then ns.waypoint.passing = true end      -- (a spot on the way, not one to arrive at: no pulse)
        if mob and ns.waypoint then ns.waypoint.mob = mob.name end       -- (the arrow says the mob's name with the yards)
    elseif ns.waypoint and ns.waypoint.quiet then ns:ClearWaypoint(true) end
end
-- A leg that switches to another kind of travel (the flight master, the dock, the hearth) was reached: the next one.
-- (Whether our own arrow or TomTom points. A walk to the map's edge waits for the map to change.)
local function LegReached()
    local spot = legSpot
    if not (spot and pointed and ns.MapPosition) then return false end
    local px, py = ns.MapPosition(spot.map, "player")
    if not px then return false end
    local width, height = 1000, 667
    if ns.MapWorldSize then width, height = ns.MapWorldSize(spot.map) end
    local _, distance = ns.WayArrow(px, py, spot.x / 100, spot.y / 100, width, height, 0)
    if distance >= ns.GUIDE_NEAR then return false end
    legReached = { map = spot.map, x = spot.x, y = spot.y, here = Here() }
    legMap, legSpot, legCache = -1, nil, nil                  -- (not a map: the next Point works the leg out again)
    return true
end

local StepKey
local seenKey, freshPlan = nil, false               -- (the last step the advance hooks saw; a new plan's first advance)
-- A planned route that ran out (its last step was not a hand-in, or one handed in far away): plan what is next, at
-- most once a minute (a plan that is all done already does not plan again and again).
local endReplanAt
local function EndReplan()
    local now = GetTime and GetTime() or 0
    if endReplanAt and now >= endReplanAt and now - endReplanAt < 60 then return end
    endReplanAt = now
    ns:GuidePlanAgain("end")
end
-- Move on to the first step that is not done. Returns the step and its number (nil at the end).
-- `quiet` (the 1 s look): the panel is drawn again only when the step changed, something marked it dirty
-- (ns.GuideMarkDirty), or its last drawing is 10 s old (lines that count time down); every other call draws it.
local drawDirty, drawnAt, drawnAtStep, drawnGuide = true, nil, nil, nil
function ns.GuideMarkDirty() drawDirty = true end
function ns:GuideAdvance(quiet)
    local st = State()
    if not st or not ns:GuideOn() then return nil end
    local guide = ns:GuideGet(st.name)
    if not guide then return nil end
    st.ticked = type(st.ticked) == "table" and st.ticked or {}
    local skipped = type(st.skipped) == "table" and st.skipped or nil
    local before = st.at or 1
    local world = ns:GuideWorld()
    -- The inside mark (saved with the guide state): inside the dungeon of a run step that is still ahead, whichever
    -- step you are on (an open pick-up too). Out in the open world again, alive, with the mark: the run is done, and
    -- the planner hears it at once (ns.PlannerDungeonLeft), whatever the steps or a replan do next.
    local inside, id = false, nil
    if type(world.inInstance) == "function" then inside, id = world.inInstance() end
    if inside == true then
        for i = before, #guide.steps do
            local s = guide.steps[i]
            if type(s) == "table" and ns.GUIDE_RUN_KINDS[s.kind] and not (skipped and skipped[i]) and (s.instance == nil or (id ~= nil and s.instance == id)) then
                if id ~= nil or st.inside == nil then st.inside = id or true end   -- (an unread id: only a step with no number takes it)
                break
            end
        end
    end
    local left = ns.GuideLeftDungeon(st)
    if left and ns.PlannerDungeonLeft then pcall(ns.PlannerDungeonLeft, left, guide.steps) end
    st.at = ns.GuideNext(guide.steps, before, world, st.ticked, skipped)
    if st.inside ~= nil then
        for i = before, st.at - 1 do                          -- (a run step done by the mark spends it: the walk goes on without it)
            local s = guide.steps[i]
            if type(s) == "table" and s.kind == "dungeon" and not (skipped and skipped[i]) and not st.ticked[i] then
                st.inside = nil
                st.at = ns.GuideNext(guide.steps, i + 1, world, st.ticked, skipped)
                break
            end
        end
    end
    if st.inside ~= nil then                                  -- (no run step ahead it belongs to: it goes)
        local wanted = false
        for i = st.at, #guide.steps do
            if not (skipped and skipped[i]) and ns.GuideInsideMatches(guide.steps[i], st) then wanted = true; break end
        end
        if not wanted then st.inside = nil end
    end
    local done = false                                        -- (passed a step that was done, not only skipped ones)
    for i = before, st.at - 1 do
        if not (skipped and skipped[i]) then done = true end
    end
    if st.name == ns.GUIDE_PLANNED and ns.PlannerExploreReached then      -- (an explore spot reached: not asked again)
        for i = before, st.at - 1 do
            local s = guide.steps[i]
            if type(s) == "table" and s.kind == "explore" and not st.ticked[i] and not (skipped and skipped[i]) then ns.PlannerExploreReached(s) end
        end
    end
    local step = guide.steps[st.at]
    if st.at ~= before and PlaySound and SOUNDKIT and ns.db.guideSound ~= false and not ns.db.guideCues then pcall(PlaySound, SOUNDKIT.IG_QUEST_LIST_SELECT or 875) end   -- (15.5: guideCues has its own)
    local planned = st.name == ns.GUIDE_PLANNED
    if not step and OnTrip(st) then                           -- (the trip's last step done: what it paused comes back)
        ns:GuideEndTrip("done")
        return nil
    end
    if not step and not st.finished then
        st.finished = true
        if not planned then ns:Print("Guide finished: %s", tostring(guide.name))
        elseif #guide.steps > 0 and not (type(st.summary) == "table" and st.summary.empty) then
            if ns.GuideKeepRoute() then ns:Print("Your route is done. Press Plan again for a new one.")   -- (kept: said once, no new plan)
            else EndReplan() end                                                                         -- (the plan ran out: the next one)
        end
    end
    if planned and step then                                  -- (past the hearthstone: plan from where it took you)
        for i = before, st.at - 1 do
            local s = guide.steps[i]
            if type(s) == "table" and s.kind == "hearth" and not (skipped and skipped[i]) and not st.ticked[i] then ns:GuidePlanAgain("hearth"); break end
        end
    end
    Point(step, st.at)
    if Draw then
        local now = GetTime and GetTime() or 0
        if not quiet or drawDirty or st.at ~= before or drawnAtStep ~= st.at or drawnGuide ~= guide
            or not drawnAt or now < drawnAt or now - drawnAt >= 10 then
            drawDirty, drawnAt, drawnAtStep, drawnGuide = false, now, st.at, guide
            Draw()
        end
    end
    local key = step and StepKey(step) or "\1end"           -- (the step you are on changed: the advance hooks; nil step at the end)
    if key ~= seenKey then
        local resumed = seenKey == nil and not freshPlan and st.at == before   -- (the first look after a load: the step you left off on)
        seenKey = key
        local moved = st.at ~= before and not freshPlan and done   -- (a skipped step is not a step done)
        for _, e in ipairs(advanceHooks) do Hook(e.key, e.fn, st, guide, step, st.at, moved, resumed) end
    end
    freshPlan = false
    return step, st.at
end
function ns:GuideFollow(name)
    if not routeAvailable then if ns.LoadPlanner then ns:LoadPlanner() end; return false end
    if ns.GuideOnTrip() and not (name ~= nil and name == ns.GUIDE_TRIP) then   -- (another guide during a trip: the trip goes, and
        ns:GuideEndTrip("other")                                         --  what it paused is no longer waiting: you chose)
    end
    if name ~= nil and name == ns.GUIDE_PLANNED then return ns.PlannerStart ~= nil and ns:PlannerStart() end
    if ns.GuideBuiltinKnown(name) and not ns.builtinGuides[name] then LoadBuiltinCatalog(false) end
    local guide = ns:GuideGet(name)
    if not guide then ns:Print("There is no guide called \"%s\". /fgui guide lists them.", tostring(name)); return false end
    local _, state = Store(true)
    local old = state[ns:CharKey()]
    local kept = type(old) == "table" and type(old.written) == "table" and old.written[name]   -- (where you were in it before a plan took over)
    state[ns:CharKey()] = (old and old.name == name) and old
        or { name = name, at = (type(kept) == "table" and tonumber(kept.at)) or 1, ticked = (type(kept) == "table" and type(kept.ticked) == "table") and kept.ticked or {} }
    state[ns:CharKey()].finished = nil
    if ns.PlannerStop then ns:PlannerStop() end
    pointed, freshPlan = nil, true
    ns:GuideShowPanel()
    ns:GuideAdvance()
    ns:Print(#guide.steps == 1 and "Following \"%s\": %d step." or "Following \"%s\": %d steps.", name, #guide.steps)
    return true
end
-- A step as the same thing to do, wherever it sits in a plan.
StepKey = function(step)
    -- (a planner stop is known by its stopKey: its words, such as what to buy, may change between plans)
    return table.concat({ tostring(step.kind), tostring(step.quest), tostring(step.node), tostring(step.crossing), step.stopKey and "" or tostring(step.text), tostring(step.stopKey) }, "\1")
end
-- Follow a new plan (Planner.lua), from its first step; nil = an empty one until the first is ready.
-- Steps you ticked off yourself in the old plan stay ticked where the new plan has them too (a
-- planner stop by its stopKey, so the next visit to the same trainer is a new step).
function ns:GuideSetPlan(guide, summary)
    local _, state = Store(true)
    local cur = state[ns:CharKey()]
    local trip = OnTrip(cur)
    local old = trip and cur.resume or cur                    -- (on a trip: the plan goes where it waits, never over the trip)
    local plan = guide or { name = ns.GUIDE_PLANNED, steps = {} }
    local ticked, had = {}, {}
    if type(old) == "table" and old.name == ns.GUIDE_PLANNED and type(old.plan) == "table" and type(old.plan.steps) == "table" and type(old.ticked) == "table" then
        for i, on in pairs(old.ticked) do
            local step = on and old.plan.steps[i]
            if type(step) == "table" then local k = StepKey(step); had[k] = (had[k] or 0) + 1 end
        end
    end
    for i, step in ipairs(plan.steps) do
        local k = StepKey(step)
        -- (a quest step is never carried: the game says whether you have it, finished it or handed it in, and a
        -- tick left from a quest you could not take would hold its steps for good)
        if (had[k] or 0) > 0 and not QUEST_KIND[step.kind] then had[k] = had[k] - 1; ticked[i] = true end
    end
    local written = type(old) == "table" and type(old.written) == "table" and old.written or nil
    if type(old) == "table" and old.name ~= nil and old.name ~= ns.GUIDE_PLANNED and ns:GuideGet(old.name) then   -- (a written guide: its place kept)
        written = { [old.name] = { at = old.at, ticked = old.ticked } }
    end
    local new = { name = ns.GUIDE_PLANNED, at = 1, ticked = ticked, summary = summary, plan = plan, written = written }
    if type(old) == "table" then                              -- (the inside mark and the wait for a group are the world's, not the plan's:
        new.inside, new.dungeonWait = old.inside, old.dungeonWait   --  a replan on the way out of a dungeon keeps them)
    end
    if trip then cur.resume = new; return end
    state[ns:CharKey()] = new
    pointed, freshPlan = nil, true
    ns:GuideShowPanel()
    ns:GuideAdvance()
end
-- Planning failed: keep the plan you have, and say so on the panel.
function ns:GuidePlanFailed()
    local st = State()
    if OnTrip(st) then st = st.resume end                     -- (on a trip: said on the plan that waits)
    if not (type(st) == "table" and st.name == ns.GUIDE_PLANNED) then return end
    st.planFailed = true
    if Draw then Draw() end
end
function ns:GuideStop()
    if ns.PlannerStop then ns:PlannerStop() end
    local _, state = Store()
    state[ns:CharKey()] = nil
    Point(nil)
    seenKey = nil
    if panel then panel:Hide() end
end
-- A trip (Go, PlannerGo.lua): follow `guide`'s steps for a while; the state you are in waits in resume and comes
-- back when the trip is done or stopped. info = { title, id, minutes|nil }. A trip during a trip replaces it and
-- keeps the first resume. False (and nothing changed) while the guide is off or with no steps.
function ns:GuideStartTrip(guide, info)
    if not ns:GuideOn() or type(guide) ~= "table" or type(guide.steps) ~= "table" or #guide.steps == 0 then return false end
    info = type(info) == "table" and info or {}
    local title = (type(info.title) == "string" and not Secret(info.title)) and info.title or ""
    local _, state = Store(true)
    local key = ns:CharKey()
    local old = state[key]
    local resume = old
    if OnTrip(old) then resume = old.resume end              -- (one level deep)
    if type(resume) ~= "table" then resume = nil end
    state[key] = { name = ns.GUIDE_TRIP, at = 1, ticked = {}, resume = resume,
        trip = { name = ns.GUIDE_TRIP, steps = guide.steps, title = title, id = info.id, minutes = tonumber(info.minutes) } }
    if ns.PlannerStop then ns:PlannerStop() end               -- (no plan is made over a trip: one asked for later waits in resume)
    Point(nil)
    pointed, freshPlan = nil, true
    ns.GuideMarkDirty()
    ns:GuideShowPanel()
    ns:GuideAdvance()
    return true
end
-- The trip ends ("done": its last step; "stop": Stop this trip, /fgui guide stop or off; "other": another guide
-- is followed, quietly) and the state it paused comes back. Back on the planned route: said, and planned again
-- from where you are. False when not on a trip.
function ns:GuideEndTrip(why)
    local _, state = Store()
    local key = ns:CharKey()
    local st = state[key]
    if not OnTrip(st) then return false end
    local trip, back = st.trip, st.resume
    if type(back) ~= "table" then back = nil end
    state[key] = back
    if back and not ns:GuideGet(back.name) and not ns.GuideBuiltinKnown(back.name) then state[key] = nil; back = nil end   -- (its guide deleted meanwhile)
    Point(nil)
    pointed, freshPlan = nil, true
    ns.GuideMarkDirty()
    if why == "other" then return true end
    if not back then
        seenKey = nil
        if panel then panel:Hide() end
        if why == "done" then ns:Print("Guide finished: %s", tostring(trip.title or "")) else ns:Print("No longer following a guide.") end
        return true
    end
    if ns:GuideOn() then ns:GuideShowPanel(); ns:GuideAdvance() end
    if back.name == ns.GUIDE_PLANNED then
        ns:Print("Back to your levelling plan.")
        if ns.PlannerReplan then Hook("trip", ns.PlannerReplan, ns, "trip over") end
    else
        ns:Print("Back to \"%s\".", tostring(back.name))
    end
    return true
end
-- Keep my route (ns.db.plannerKeepRoute, the planner window): only Plan my route and Plan again make a new plan
-- (ns:PlannerReplan refuses every other reason, Planner.lua).
function ns.GuideKeepRoute() return type(ns.db) == "table" and ns.db.plannerKeepRoute == true end
-- A quest that left the kept route's reach (abandoned, failed, skipped): its steps still to come are skipped, where a
-- route that is not kept would be planned again. `q`: a step's quest id, or the id the game knows it by. true when one was.
function ns.GuideSkipQuest(q)
    local st = State()
    if type(q) ~= "number" or not (st and st.name == ns.GUIDE_PLANNED and ns:GuideOn()) then return false end
    local guide = ns:GuideGet(st.name)
    if not guide then return false end
    st.skipped = type(st.skipped) == "table" and st.skipped or {}
    local any = false
    for i = st.at or 1, #guide.steps do
        local s = guide.steps[i]
        if type(s) == "table" and type(s.quest) == "number" and not st.skipped[i]
            and (s.quest == q or (ns.PlannerMappedId and ns.PlannerMappedId(s.quest) == q)) then
            st.skipped[i], any = true, true
        end
    end
    if any then ns:GuideAdvance() end
    return any
end
-- (13.5.12) Skip this dungeon, in a written guide: every step of that dungeon from here on (its quests, the group and the
-- run, the hand-ins) is passed over. (The planned route has its own, PlannerDungeons.lua, which plans again.)
function ns.GuideSkipDungeon(step)
    local zone = ns.GuideDungeonOf(step)
    local st = State()
    if zone == nil or not st or st.name == ns.GUIDE_PLANNED then return false end
    local guide = ns:GuideGet(st.name)
    if not (guide and type(guide.steps) == "table") then return false end
    st.skipped = type(st.skipped) == "table" and st.skipped or {}
    local any = false
    for i = st.at or 1, #guide.steps do
        if ns.GuideDungeonOf(guide.steps[i]) == zone then st.skipped[i], any = true, true end
    end
    if any then ns:GuideAdvance() end
    return any
end
local function WrittenDungeonStep(step)
    local st = State()
    return st ~= nil and st.name ~= ns.GUIDE_PLANNED and ns.GuideDungeonOf(step) ~= nil
end
ns.GuideRegisterAction("panel", "skipGuideDungeon", "Skip this dungeon", function(step) ns.GuideSkipDungeon(step) end, WrittenDungeonStep, true)
ns.GuideRegisterAction("step", "skipGuideDungeon", "Skip this dungeon", function(step) ns.GuideSkipDungeon(step) end, WrittenDungeonStep)
-- Tick the step you are on off yourself (a note, or one the game cannot check), or step back one.
function ns:GuideSkip(back)
    local st = State()
    if not st then return end
    st.ticked = type(st.ticked) == "table" and st.ticked or {}
    if back then
        st.at = math.max(1, (st.at or 1) - 1)
        st.ticked[st.at] = nil
        if type(st.skipped) == "table" then st.skipped[st.at] = nil end
        st.finished = nil
        pointed = nil
        local guide = ns:GuideGet(st.name)
        local step = guide and guide.steps[st.at]
        Point(step, st.at)
        seenKey = step and StepKey(step) or seenKey        -- (no advance hook for Back; the next step is new to them again)
        if Draw then Draw() end
    else
        st.ticked[st.at or 1] = true
        ns:GuideAdvance()
    end
end

-- Skip the step you are on: passed over, never counted as done (not ticked). On the planned route a skipped quest
-- step leaves that quest out of this session's plans (never the permanent "never suggest"), and the route is planned
-- again from here; a skipped step of another kind is simply passed over.
function ns:GuideSkipStep()
    local st = State()
    if not st then return end
    local guide = ns:GuideGet(st.name)
    local at = st.at or 1
    local step = guide and guide.steps[at]
    if not step then return end
    st.skipped = type(st.skipped) == "table" and st.skipped or {}
    st.skipped[at] = true
    ns:GuideAdvance()
    if st.name == ns.GUIDE_PLANNED and type(step.quest) == "number" then
        if ns.PlannerDuoRole and ns.PlannerDuoRole() == "friend" then     -- (planning together: the leader plans, so only passed over here)
            ns:Print("Skipped here; %s plans the route.", tostring(ns.PlannerDuoPartner and ns.PlannerDuoPartner() or "?"))
            return
        end
        if ns.PlannerSessionSkip then pcall(ns.PlannerSessionSkip, step.quest) end
        if ns.GuideKeepRoute() then ns.GuideSkipQuest(step.quest); return end   -- (a kept route: the quest's other steps go too, no new plan)
        ns:GuidePlanAgain("skip")
    end
end

-- The panel -------------------------------------------------------------------------------------
local function LevelText(v)
    v = tonumber(v)
    if not v then return "?" end
    return (v == math.floor(v)) and format("%d", v) or format("%.1f", v)
end
local function ZoneName(map)
    if not (map and C_Map and C_Map.GetMapInfo) then return nil end
    local ok, info = pcall(C_Map.GetMapInfo, map)
    local name = ok and type(info) == "table" and info.name
    if type(name) == "string" and not Secret(name) and name ~= "" then return name end
end
local function Planned(st) return st.name ~= nil and st.name == ns.GUIDE_PLANNED end
local TitleBase
local function Title(st, guide)
    local text = TitleBase(st, guide)
    if Planned(st) and (ns.plannerQueued or ns.plannerBusy) then text = text .. " · " .. ns:Tr("planning...") end   -- (Plan again was heard)
    for _, e in ipairs(titleParts) do
        local t = Hook(e.key, e.fn, st)
        if type(t) == "string" and t ~= "" then text = text .. " · " .. t end
    end
    return text
end
TitleBase = function(st, guide)
    if OnTrip(st) then return format(ns:Tr("Gold trip: %s"), tostring(st.trip.title or "")) end
    if not Planned(st) then return guide.name end
    local s = type(st.summary) == "table" and st.summary
    local zone = s and ZoneName(s.zone)
    if not zone then return ns:Tr("Quest guide") end
    return format(ns:Tr("Planned: %s, level %s to %s"), zone, LevelText(s.fromLevel), LevelText(s.toLevel))
end
-- What the panel says when the guide has no step left: a plan still being made, or nothing worth doing.
local function EndText(st)
    if not Planned(st) then return ns:Tr("This guide is finished.") end
    local s = type(st.summary) == "table" and st.summary
    if not s then return ns:Tr("Planning your route...") end
    if s.empty and s.source == "log" then return ns:Tr("Install Questie to plan new quests; your quest log has none to plan") end   -- (not the world's fault)
    if s.empty then return ns:Tr("No quests left worth the trip; grinding or a dungeon may be faster") end
    if ns.plannerQueued or ns.plannerBusy then return ns:Tr("Planning what's next...") end   -- (only while a plan is really being made)
    return ns:Tr("End of the route. Press Plan again for what's next.")   -- (held back, refused, or the new plan is done already)
end
-- (from a plan's summary: the planner's preview shows the same line)
function ns.GuideSkippedText(s)
    local n = type(s) == "table" and type(s.skipped) == "table" and tonumber(s.skipped.group) or 0
    if n <= 0 then return nil end
    local group = ns.db and ns.db.plannerGroup
    local solo = group == nil or group == "solo"
    if n == 1 then return format(ns:Tr(solo and "Skipped: %d group quest (Solo is on)" or "Skipped: %d group quest"), n) end
    return format(ns:Tr(solo and "Skipped: %d group quests (Solo is on)" or "Skipped: %d group quests"), n)
end
local function SkippedText(st)
    return Planned(st) and ns.GuideSkippedText(st.summary) or nil
end
-- The talent and riding lines read the game's talents, spells and money: kept until one of those changes (or the
-- panel is shown afresh), not read again on every quest event.
local cached = {}
local function Cached(key, fn)
    local c = cached[key]
    if c == nil then c = fn() or false; cached[key] = c end
    return c or nil
end
function ns.GuideForget() cached = {} end
-- "2 talent points to spend", when the game says there are some.
local function TalentText()
    local n = ns.PlannerUnspentTalents and ns.PlannerUnspentTalents()
    if type(n) ~= "number" or n <= 0 then return nil end
    return format(ns:TrN(n, "%d talent point to spend", "%d talent points to spend"), n)
end
-- "Riding: 40g to go", at level 40 or more while you can't yet afford the trainer (and your mount).
local function RidingText()
    local level = UnitLevel and UnitLevel("player")
    local r = ns.PlannerRiding and type(level) == "number" and not ns:IsSecret(level) and ns.PlannerRiding(level)
    if not r or r.short <= 0 or not ns.PlannerGoldText then return nil end
    return format(ns:Tr("Riding: %s to go"), ns.PlannerGoldText(r.short))
end
-- "Stormwind: 2,300 to Honored": a faction you want that a quest in the plan gives reputation with.
local function RepText(st)
    local sum = Planned(st) and type(st.summary) == "table" and st.summary.reputation
    local goals = ns.PlannerRepGoals and ns.PlannerRepGoals()
    if type(sum) ~= "table" or type(goals) ~= "table" or not ns.PlannerRepNeeded then return nil end
    local best, bestValue                           -- (the wanted faction the plan gives most with)
    for id, value in pairs(sum) do
        value = tonumber(value)
        if type(id) == "number" and goals[id] and value and (not bestValue or value > bestValue or (value == bestValue and id < best)) then
            local need = ns.PlannerRepNeeded(id, goals[id])
            local name = ns.PlannerRepName and ns.PlannerRepName(id)
            local standing = ns.PlannerRepStandingName and ns.PlannerRepStandingName(goals[id])
            if need and name and standing then best, bestValue = id, value end
        end
    end
    if not best then return nil end
    local need = ns.PlannerRepNeeded(best, goals[best])
    local good, nice = pcall(BreakUpLargeNumbers or tostring, math.floor(need))
    if not (good and type(nice) == "string") then nice = tostring(math.floor(need)) end
    return format(ns:Tr("%s: %s reputation to %s"), ns.PlannerRepName(best), nice, ns.PlannerRepStandingName(goals[best]))
end
-- "Moved: you died twice here; only the quests you have are kept (back at level 14)": a hub left out of this plan
-- because you died twice there (its quests already in your log still are planned).
function ns.GuideMovedText(s)
    local lv = type(s) == "table" and tonumber(s.moved)
    if not lv then return nil end
    return format(ns:Tr("Moved: you died twice here; only the quests you have are kept (back at level %d)"), lv)
end
local function MovedText(st)
    return Planned(st) and ns.GuideMovedText(st.summary) or nil
end
-- "Class quest ready: Name (3 parts, about 20 min)": one you could start that the plan does not take.
local function ClassText(st)
    local s = Planned(st) and ns.db and ns.db.plannerClassQuests ~= false and type(st.summary) == "table" and st.summary
    local r = s and type(s.classReady) == "table" and s.classReady
    if not (r and type(r.name) == "string") then return nil end
    local text = format(ns:Tr("Class quest ready: %s"), r.name)
    if tonumber(r.parts) and r.parts > 1 and tonumber(r.minutes) then
        text = text .. " " .. format(ns:Tr("(%d parts, about %d min)"), r.parts, r.minutes)
    end
    return text
end
local function QuestName(id)
    local f = C_QuestLog and C_QuestLog.GetTitleForQuestID
    if type(f) == "function" then
        local ok, t = pcall(f, id)
        if ok and type(t) == "string" and not Secret(t) and t ~= "" then return t end
    end
    return "#" .. tostring(id)
end
-- The quests you told the planner never to suggest, each to click to allow again.
function ns:GuideSkipped()
    local lines, ids = {}, {}
    for id in pairs(ns.PlannerSkipList and ns.PlannerSkipList() or {}) do if type(id) == "number" then ids[#ids + 1] = id end end
    table.sort(ids)
    local list = ns.PlannerSkipList and ns.PlannerSkipList() or {}
    for _, id in ipairs(ids) do
        local kept = list[id]                                 -- (the name kept with the skip, for a quest no longer in your log)
        local name = QuestName(id)
        if name:sub(1, 1) == "#" and type(kept) == "string" and kept ~= "" then name = kept end
        lines[#lines + 1] = { left = name, right = ns:Tr("Suggest again"),
            click = function()
                if ns.PlannerSkip then ns.PlannerSkip(id, false) end
                ns:GuideSkipped()
            end }
    end
    return ns:ShowList("Skipped", "Quests you skipped", lines, "Click a quest to suggest it again.", 400, 340)
end
-- The guide's small menu (one frame, FantasyGlassUIGuideMenu): entries = { { label, fn } }, a 192x20 button
-- each (labels are English phrases or text already in your language). A click runs fn after the menu closes;
-- Escape or a click anywhere else closes it. Nil (and nothing shown) for no entries.
local stepMenu
local function MenuOver()
    if not stepMenu then return false end
    if stepMenu:IsMouseOver() then return true end
    for _, b in ipairs(stepMenu.buttons) do if b:IsShown() and b:IsMouseOver() then return true end end
    return false
end
function ns:GuideMenu(entries)
    if type(entries) ~= "table" or #entries == 0 then
        if stepMenu then stepMenu:Hide() end
        return nil
    end
    if not stepMenu then
        stepMenu = CreateFrame("Frame", "FantasyGlassUIGuideMenu", UIParent, ns.template)
        stepMenu:SetSize(200, 26)
        stepMenu:SetFrameStrata("DIALOG")
        if stepMenu.SetClampedToScreen then stepMenu:SetClampedToScreen(true) end      -- (opened near an edge: still all on the screen)
        stepMenu:SetBackdrop(ns.BACKDROP)
        ns:Paint(stepMenu, "SetBackdropColor", "window", 0.95)
        ns:Paint(stepMenu, "SetBackdropBorderColor", "@border", 1)
        stepMenu.buttons = {}
        stepMenu:SetScript("OnLeave", function(self) if not MenuOver() then self:Hide() end end)
        stepMenu:Hide()
        if type(UISpecialFrames) == "table" then ns.GameInsert(UISpecialFrames, "UISpecialFrames", "FantasyGlassUIGuideMenu") end   -- (Escape closes it)
        ns.guideStepMenu = stepMenu
        local away = CreateFrame("Frame")                    -- (a click anywhere else closes it: heard only while it is open)
        away:SetScript("OnEvent", ns:Guard("Guide menu", function()
            if stepMenu:IsShown() and not MenuOver() then stepMenu:Hide() end
        end))
        stepMenu:SetScript("OnShow", function() pcall(away.RegisterEvent, away, "GLOBAL_MOUSE_DOWN") end)
        stepMenu:SetScript("OnHide", function() pcall(away.UnregisterEvent, away, "GLOBAL_MOUSE_DOWN") end)
        stepMenu.away = away
    end
    -- as wide as its longest label (at least 200), each button at least 24 high (larger with "Bigger controls")
    local bh = math.floor(24 * ((ns.db and ns.db.bigControls) and 1.3 or 1) + 0.5)
    local width = 200
    for i, e in ipairs(entries) do
        local b = stepMenu.buttons[i]
        if not b then
            b = ns:CreateButton(stepMenu, "", 192, 24, function(self)
                local fn = self.entryFn
                stepMenu:Hide()
                if type(fn) == "function" then fn() end
            end)
            b:HookScript("OnLeave", ns:Guard("Guide menu", function() if not MenuOver() then stepMenu:Hide() end end))
            stepMenu.buttons[i] = b
        end
        b.entryFn, b.entryLabel = e[2], ns:Tr(tostring(e[1]))
        b.text:SetText(b.entryLabel)
        width = math.max(width, ns.GuideFitButton(b, 192) + 8)
        b:Show()
    end
    for i, e in ipairs(entries) do
        local b = stepMenu.buttons[i]
        b:SetSize(width - 8, bh)
        if b.text.suiFit then b.text.suiFit() end
        b:ClearAllPoints()
        b:SetPoint("TOP", stepMenu, "TOP", 0, -3 - (i - 1) * (bh + 2))
    end
    for i = #entries + 1, #stepMenu.buttons do stepMenu.buttons[i]:Hide() end
    stepMenu.button = stepMenu.buttons[1]
    stepMenu:SetSize(width, 6 + #entries * bh + (#entries - 1) * 2)
    stepMenu:ClearAllPoints()
    local ok, cx, cy = pcall(GetCursorPosition)
    local scale = UIParent and UIParent.GetEffectiveScale and UIParent:GetEffectiveScale() or 1
    if ok and type(cx) == "number" and type(cy) == "number" and not Secret(cx) and not Secret(cy) and scale > 0 then
        stepMenu:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", cx / scale - 10, cy / scale + 10)
    else
        stepMenu:SetPoint("CENTER", UIParent, "CENTER")
    end
    stepMenu:Show()
    return stepMenu
end
-- The menu on a step (right click): on a quest step, never suggest the quest (or allow it again), then the
-- registered step actions shown for it. Nil when there is nothing to offer.
function ns:GuideStepMenu(step)
    if type(step) ~= "table" then return nil end
    local entries, quest, skipped = {}, nil, false
    if type(step.quest) == "number" then
        quest = step.quest
        skipped = (ns.PlannerSkipList and ns.PlannerSkipList()[quest]) and true or false
        entries[1] = { skipped and "Suggest again" or "Never suggest this quest", function()
            if ns.PlannerSkip then ns.PlannerSkip(quest, not skipped, step.title) end
        end }
        local st = State()
        local guide = st and Planned(st) and ns:GuideGet(st.name)
        if guide and guide.steps[st.at or 1] == step then           -- (the step you are on: this session's plans leave it out)
            entries[#entries + 1] = { "Skip this quest for now", function() ns:GuideSkipStep() end }
        end
    end
    for _, e in ipairs(StepEntries(step)) do entries[#entries + 1] = e end
    local menu = ns:GuideMenu(entries)
    if menu and quest then menu.quest, menu.skipped = quest, skipped end
    return menu
end
-- Redraw the panel, if it is there.
function ns:GuideRedraw()
    if panel and Draw then Draw() end
end
-- The factions you want reputation with: a list to click, each cycling Honored, Revered, Exalted, off.
function ns:GuideReputation()
    local lines = {}
    local goals = ns.PlannerRepGoals and ns.PlannerRepGoals() or {}
    for _, f in ipairs(ns.PlannerKnownFactions and ns.PlannerKnownFactions() or {}) do
        local now = goals[f.id]
        local at = 0
        for i, s in ipairs(ns.PLANNER_REP_STANDINGS or {}) do if s == now then at = i end end
        local nextStanding = (ns.PLANNER_REP_STANDINGS or {})[at + 1]
        lines[#lines + 1] = { left = f.name, right = now and ns.PlannerRepStandingName(now) or (ns:ToneHex("dim") .. ns:Tr("off") .. "|r"),
            tone = now and "@accent" or nil,
            click = function()
                if ns.PlannerSetRepGoal then ns.PlannerSetRepGoal(f.id, nextStanding) end
                ns:GuideReputation()
            end }
    end
    return ns:ShowList("Reputation", "Reputation I want", lines, "Click a faction to cycle: Honored, Revered, Exalted, off. Quests that give it count for more.", 400, 340)
end
-- The panel's measures. Its width grows a little with the lettering (up to 1.25 times); every line sits under the
-- one before by its measured height, so nothing overlaps at any font scale; the panel grows downward only (its top
-- stays put); the footer's buttons are at least 24 x 22, larger with "Bigger controls".
local PANEL_W, FOOTER_H = 280, 22
local LINE_KEYS = { "skipped", "talent", "riding", "rep", "moved", "classq", "advice", "extra" }
-- (14.5) In a fight the panel is one line, its step (guideCompactCombat): the rest comes back when the fight ends.
local fighting = false
function ns.GuideCompactNow() return fighting and not (type(ns.db) == "table" and ns.db.guideCompactCombat == false) end
local UNKNOWN_KIND = { "-", { 0.8, 0.8, 0.8 }, "Note" }     -- (a step kind this version does not know: a saved guide from a newer one)
local function KindOf(step) return ns.guideKinds[step.kind] or UNKNOWN_KIND end
local function FontScale() return math.max(0.7, math.min(2, tonumber(ns.fontScale) or 1)) end       -- (15.0, idea 144: up to 200%)
local function PanelWidth()                                  -- (15.0, idea 144: past 150% the panel grows again, to half as wide again at 200%)
    local s = FontScale()
    local k = (s <= 1.5) and math.min(1.25, math.max(1, s)) or (1.25 + (s - 1.5) * 0.5)
    return math.floor(PANEL_W * k + 0.5)
end
local function Big() return (ns.db and ns.db.bigControls) and 1.3 or 1 end
-- A text's height on screen in whole pixels (what `size` points take on one line when the game can't say).
local function TextHeight(fs, size)
    local ok, h = pcall(fs.GetStringHeight, fs)
    h = (ok and not Secret(h)) and tonumber(h) or nil
    if not h or h <= 0 then h = (size or 10) * FontScale() end
    return math.ceil(h)
end
-- A button as wide as its whole label needs, at least `least`; returns that width.
local function FitButton(b, least)
    local w = least
    if b.text then
        pcall(b.text.SetWidth, b.text, 0)
        ns:Font(b.text, 12)                                  -- (the label at its full size, to measure it)
        local ok, sw = pcall(b.text.GetStringWidth, b.text)
        sw = (ok and not Secret(sw)) and tonumber(sw) or nil
        if sw then w = math.max(least, math.ceil(sw) + 14) end
    end
    b:SetWidth(w)
    b.suiW = w
    if b.text and b.text.suiFit then b.text.suiFit() end
    return w
end
ns.GuideFitButton = FitButton
-- The accent as text on the panel: lightened toward white (or darkened, on a pale panel) until it reads at 4.5:1
-- against the panel's fill, so a dark accent (Midnight, Scarlet) still reads as a title.
local function Lum(r, g, b)
    local function c(v) return v <= 0.03928 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4 end
    return 0.2126 * c(r) + 0.7152 * c(g) + 0.0722 * c(b)
end
function ns.GuideAccentText()
    local ar, ag, ab = ns:Role("@accent")
    local ok, wr, wg, wb = pcall(ns.Role, ns, "window")
    if not (type(ar) == "number" and ok and type(wr) == "number" and type(wg) == "number" and type(wb) == "number") then return ar, ag, ab end
    local bg = Lum(wr, wg, wb)
    local to = bg > 0.4 and 0 or 1                           -- (toward black on a pale panel, toward white on a dark one)
    local r, g, b = ar, ag, ab
    for _ = 1, 10 do
        local l = Lum(r, g, b)
        if (math.max(l, bg) + 0.05) / (math.min(l, bg) + 0.05) >= 4.5 then break end
        r, g, b = r + (to - r) * 0.15, g + (to - g) * 0.15, b + (to - b) * 0.15
    end
    return r, g, b
end
-- Badge colours read on dark panels; on a pale one (a light theme of your own) they are darkened, so they still read.
local function BadgeColor(c)
    local ok, r, g, b = pcall(ns.Role, ns, "window")
    if ok and type(r) == "number" and type(g) == "number" and type(b) == "number" and 0.2126 * r + 0.7152 * g + 0.0722 * b > 0.55 then
        return c[1] * 0.55, c[2] * 0.55, c[3] * 0.55
    end
    return c[1], c[2], c[3]
end
-- The footer: "<" ">" "Plan again" on the left, "..." "Guides" on the right; Plan again is left out when the two
-- sides would meet (a long word in another language): the key binding and the preview still have it.
local function Footer()
    local W, big = panel.drawnWidth or PanelWidth(), Big()
    local bh, sq = math.floor(FOOTER_H * big + 0.5), math.floor(24 * big + 0.5)
    for _, b in ipairs({ panel.back, panel.skip, panel.more }) do b:SetSize(sq, bh); b.suiW = sq end
    panel.again:SetHeight(bh)
    panel.list:SetHeight(bh)
    local pw = math.floor(44 * big + 0.5)
    panel.planner:SetSize(pw, bh)
    panel.planner:ClearAllPoints()                          -- (left of "...", or of Guides when there is no menu)
    panel.planner:SetPoint("RIGHT", panel.moreShown and panel.more or panel.list, "LEFT", -4, 0)
    local right = 8 + (panel.listW or 64) + (panel.moreShown and (4 + sq) or 0) + (panel.plannerShown and (4 + pw) or 0)
    local room = W - (8 + sq + 4 + sq + 4) - 6 - right       -- (what is left for Plan again between the two sides)
    local want = panel.againW or 72
    panel.againFits = room >= math.min(want, 56)
    local target = math.max(0, math.min(want, room))        -- (a long word in another language: drawn smaller, or cut with its tooltip)
    if panel.againFits and target ~= panel.againSetW then
        panel.againSetW = target
        panel.again:SetWidth(target)
        if panel.again.text and panel.again.text.suiFit then panel.again.text.suiFit() end
    end
    panel.hover:ClearAllPoints()
    panel.hover:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, 0)
    panel.hover:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", 0, bh + 10)
    return bh
end
-- Every line in its place, top to bottom, and the panel as tall as they need.
local function Layout()
    local W, s, big = PanelWidth(), FontScale(), Big()
    if W ~= panel.drawnWidth then panel.drawnWidth = W; panel:SetWidth(W) end
    local inner = W - 22
    local compact = panel.compact                          -- (14.5) one line in a fight: no title, bar or footer
    panel.title:SetWidth(W - 64)
    local y = compact and -6 or (-8 - TextHeight(panel.title, 12) - 3)
    panel.bar:ClearAllPoints()
    panel.bar:SetPoint("TOPLEFT", 10, y)
    panel.bar:SetPoint("TOPRIGHT", -10, y)
    if not compact then y = y - 3 - 6 end
    local bw = math.ceil(20 * s)
    panel.badge:SetWidth(bw)
    panel.badge:ClearAllPoints()
    panel.badge:SetPoint("TOPLEFT", 10, y)
    local nx = 10 + bw + 6
    panel.now:ClearAllPoints()
    panel.now:SetPoint("TOPLEFT", nx, y)
    panel.now:SetWidth(W - nx - 10)
    local nh = math.max(TextHeight(panel.now, 12), math.ceil(20 * s))
    panel.stepButton:ClearAllPoints()
    panel.stepButton:SetPoint("TOPLEFT", nx, y)
    panel.stepButton:SetSize(W - nx - 10, nh)
    y = y - nh - 4
    for i = 1, 2 do
        local fs = panel.later[i]
        fs:SetWidth(inner)
        fs:ClearAllPoints()
        fs:SetPoint("TOPLEFT", 12, y)
        if panel.laterShown[i] then y = y - TextHeight(fs, 10) - 1 end
    end
    y = y - 4
    local tb = panel.talentButton
    local th = math.floor(20 * big + 0.5)
    for _, key in ipairs(LINE_KEYS) do
        local fs = panel[key]
        if panel.lineShown[key] then
            fs:SetWidth(key == "talent" and (inner - (tb.suiW or 56) - 6) or inner)
            fs:ClearAllPoints()
            fs:SetPoint("TOPLEFT", 12, y)
            local h = TextHeight(fs, 10)
            if key == "talent" then
                tb:SetHeight(th)
                tb:ClearAllPoints()
                tb:SetPoint("RIGHT", panel, "TOPRIGHT", -8, y - h / 2)          -- (beside its line, at its middle)
                h = math.max(h, th)
            end
            y = y - h - 3
        end
    end
    local bh = Footer()
    if compact then panel.hover:SetAllPoints(panel) end     -- (no footer to keep clear of)
    local h = compact and math.ceil(-y + 4) or math.ceil(-y + 6 + bh + 6)
    if h ~= panel.drawnHeight then panel.drawnHeight = h; panel:SetHeight(h) end   -- (only when it changes: a resize redraws the frame)
end
-- The whole of what the panel says, in a tooltip: a line cut short on the panel is read here.
local function PanelTip(owner, menuHint)
    if not (panel and GameTooltip and type(panel.tipLines) == "table") then return end
    GameTooltip:SetOwner(owner, "ANCHOR_LEFT")
    for i, t in ipairs(panel.tipLines) do
        if i == 1 then GameTooltip:AddLine(ns:AccentHex() .. t .. "|r") else GameTooltip:AddLine(t, 1, 1, 1, true) end
    end
    if menuHint then GameTooltip:AddLine(ns:Tr("Right-click: more for this step"), 0.75, 0.75, 0.75, true) end
    GameTooltip:Show()
end
Draw = function()
    if not panel then return end
    local st = State()
    local guide = st and ns:GuideGet(st.name)
    if not guide then panel:Hide(); return end
    local at, steps = st.at or 1, guide.steps
    local planned = Planned(st)
    panel.title:SetText(Title(st, guide))
    panel.title:SetTextColor(ns.GuideAccentText())
    local texts = {}
    texts.skipped = (planned and st.planFailed) and ns:Tr("Could not plan the route; trying again after your next quest") or SkippedText(st)
    texts.talent = planned and Cached("talent", TalentText) or nil          -- (talent points waiting; the planned guide only)
    texts.riding = (planned and ns.db and ns.db.plannerMount ~= false) and Cached("riding", RidingText) or nil
    texts.rep = planned and RepText(st) or nil
    texts.moved = planned and MovedText(st) or nil
    texts.classq = ClassText(st)
    local advice = (planned and ns.PlannerAdviceLines) and ns.PlannerAdviceLines(steps, at, st.summary) or {}
    texts.advice = #advice > 0 and table.concat(advice, "\n") or nil
    local extra = {}                                -- (lines other files add: GuideRegisterLine)
    for _, e in ipairs(extraLines) do
        local t = Hook(e.key, e.fn, st, steps, at)
        if type(t) == "string" and t ~= "" then extra[#extra + 1] = t end
    end
    if planned and st.notHere then table.insert(extra, 1, ns:Tr("Not here? Right-click: skip this quest for now")) end
    texts.extra = #extra > 0 and table.concat(extra, "\n") or nil
    if ns.SpeechNoteGuide then ns.SpeechNoteGuide(texts) end        -- (14.0) new lines as speech notes too, when that is on
    if panel.advice.SetMaxLines then panel.advice:SetMaxLines(math.max(2, #advice * 2)) end   -- (each advice line may take two)
    if panel.extra.SetMaxLines then panel.extra:SetMaxLines(math.max(2, #extra * 2)) end
    panel.lineShown = {}
    for _, key in ipairs(LINE_KEYS) do
        panel[key]:SetText(texts[key] or "")
        panel[key]:SetShown(texts[key] ~= nil)
        panel.lineShown[key] = texts[key] ~= nil
    end
    local compact = ns.GuideCompactNow() and steps[at] ~= nil   -- (14.5) a fight: the step line only
    panel.compact = compact
    if compact then
        panel.lineShown = {}
        for _, key in ipairs(LINE_KEYS) do panel[key]:Hide() end
    end
    panel.title:SetShown(not compact)
    panel.count:SetShown(not compact)
    for _, b in ipairs({ panel.back, panel.skip, panel.list }) do b:SetShown(not compact) end
    panel.talentButton:SetShown(texts.talent ~= nil and not compact)
    panel.count:SetText(math.min(at, #steps) .. "/" .. #steps)
    local step = steps[at]
    if panel.stepButton then                        -- (it takes the mouse only while a planned step with a menu is shown)
        panel.stepButton:SetShown(planned and type(step) == "table" and (type(step.quest) == "number" or HasEntries(stepActions, step)))
    end
    panel.moreShown = not compact and (OnTrip(st) or HasEntries(panelActions, step, not planned))   -- (the panel's menu: some entry is there; another guide: those for
                                                                                   --  any guide; a trip: Stop this trip)
    panel.more:SetShown(panel.moreShown)
    panel.plannerShown = not compact                                -- (the route planner's own window)
    panel.planner:SetShown(panel.plannerShown)
    if panel.ridingButton then panel.ridingButton:SetShown(texts.riding ~= nil and not compact) end   -- (the riding line: a click saves for it)
    local nowText, progress
    if step then
        local kind = KindOf(step)
        panel.badge:SetText(kind[1])
        panel.badge:SetTextColor(BadgeColor(kind[2]))
        nowText = ns.GuideStepText(step, guide)
        progress = step.kind == "do" and not compact and Progress(step) or nil   -- (the log's count of a quest you are doing, a line of its own)
        if progress then nowText = nowText .. "\n" .. progress end
    else
        panel.badge:SetText("")
        nowText = EndText(st)
    end
    if panel.now.SetMaxLines then panel.now:SetMaxLines(compact and 1 or progress and 4 or 2) end   -- (two for the step, two for its count)
    panel.now:SetText(nowText)
    local tip = { tostring(Title(st, guide)), nowText }
    panel.laterShown = {}
    for i = 1, 2 do
        local nextStep = steps[at + i]
        local text = nextStep and (KindOf(nextStep)[1] .. "  " .. ns.GuideStepText(nextStep, guide)) or ""
        if nextStep and type(st.skipped) == "table" and st.skipped[at + i] then text = ns:ToneHex("faint") .. text .. "  (" .. ns:Tr("skipped") .. ")|r" end   -- (fainter, and said)
        if compact then text = "" end
        panel.later[i]:SetText(text)
        panel.laterShown[i] = text ~= ""
        if text ~= "" then tip[#tip + 1] = text end
    end
    for _, key in ipairs(LINE_KEYS) do if texts[key] then tip[#tip + 1] = texts[key] end end
    panel.tipLines = tip
    panel.bar:SetMinMaxValues(0, math.max(1, #steps))
    panel.bar:SetValue(math.min(at - 1, #steps))
    panel.bar:SetShown(not planned and not compact) -- (a plan starts again at 1 with each replan: its bar would never move on)
    -- (placed again only when something that moves a line changed: the width, the lettering, a text, a line shown)
    local sig = { PanelWidth(), FontScale(), Big(), tostring(compact), tostring(panel.moreShown), tostring(panel.plannerShown), tostring(panel.againW), tostring(panel.listW), tostring(panel.againSetW) }
    for _, t in ipairs(tip) do sig[#sig + 1] = t end
    for _, key in ipairs(LINE_KEYS) do sig[#sig + 1] = texts[key] and key or "-" end
    sig = table.concat(sig, "\1")
    if sig ~= panel.layoutSig or panel.drawnWidth == nil or panel.drawnHeight == nil then   -- (a size forgotten: placed again)
        Footer()
        panel.layoutSig = sig
        Layout()
    end
    panel.again:SetShown(planned and ns.PlannerReplan ~= nil and panel.againFits ~= false and not compact)   -- (Plan again: only while following the plan)
end
-- (the lettering or the theme changed: the buttons measured again, the fill's strength, every line placed again)
local function Restyle()
    if not panel then return end
    ns:Paint(panel, "SetBackdropColor", "window", ns:IsHighContrast() and 1 or 0.95)   -- (high contrast: no world showing through)
    panel.againW = FitButton(panel.again, 72)
    panel.listW = FitButton(panel.list, 64)
    FitButton(panel.talentButton, 56)
    panel.drawnHeight, panel.drawnWidth, panel.againSetW, panel.layoutSig = nil, nil, nil, nil
    if panel:IsShown() then Draw() end
end
ns:OnTheme(function() pcall(Restyle) end)
-- (14.5) A fight begins or ends: the panel one line, or whole again (guideCompactCombat). Our own frame, never protected.
if routeAvailable then
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_DISABLED")
    pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_ENABLED")
    ev:SetScript("OnEvent", ns:Guard("Guide compact", function(_, event)
        fighting = event == "PLAYER_REGEN_DISABLED"
        if panel and panel:IsShown() and (fighting or panel.compact) then Draw() end
    end))
end
-- A saved place from before the panel grew downward (its middle, or the screen's right edge), made a top-left one
-- where its top edge is now; so is the place a drag in move mode leaves (the middle), so lines added below never
-- move its top.
local function PinTop()
    local pos = ns.db and type(ns.db.pos) == "table" and ns.db.pos.questGuide
    if type(pos) ~= "table" or pos[1] == "TOPLEFT" then return end
    local okL, l = pcall(panel.GetLeft, panel)
    local okT, t = pcall(panel.GetTop, panel)
    if not (okL and okT and type(l) == "number" and type(t) == "number") or Secret(l) or Secret(t) then return end
    l, t = math.floor(l + 0.5), math.floor(t + 0.5)
    panel:ClearAllPoints()
    panel:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l, t)
    ns.db.pos.questGuide = { "TOPLEFT", "BOTTOMLEFT", l, t }
end
local function Line(size)
    local fs = ns:NewText(panel, size or 10, "LEFT")
    fs:SetPoint("TOPLEFT", 12, -92)
    fs:SetWidth(258)
    if fs.SetWordWrap then fs:SetWordWrap(true) end
    if fs.SetMaxLines then fs:SetMaxLines(2) end
    ns:Paint(fs, "SetTextColor", "dim")
    fs:Hide()
    return fs
end
function ns:GuideShowPanel()
    if not ns:GuideOn() then return nil end
    if not panel then
        panel = CreateFrame("Frame", "FantasyGlassUIGuide", UIParent, ns.template)
        panel:SetSize(PanelWidth(), 118)
        panel:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -290, -300)   -- (left of the quest tracker, growing down)
        panel:SetBackdrop(ns.BACKDROP)
        ns:Paint(panel, "SetBackdropColor", "window", ns:IsHighContrast() and 1 or 0.95)
        ns:Paint(panel, "SetBackdropBorderColor", "@border", 1)
        ns:Dress(panel)
        panel.hover = CreateFrame("Frame", nil, panel)               -- (the whole of every line in a tooltip; clicks go through)
        if panel.hover.SetMouseMotionEnabled and panel.hover.SetMouseClickEnabled then
            pcall(panel.hover.SetMouseMotionEnabled, panel.hover, true)
            pcall(panel.hover.SetMouseClickEnabled, panel.hover, false)
            panel.hover:SetScript("OnEnter", function(self) PanelTip(self) end)
            panel.hover:SetScript("OnLeave", function() GameTooltip:Hide() end)
        end
        panel.title = ns:NewText(panel, 12, "LEFT", true)
        panel.title:SetPoint("TOPLEFT", 10, -8)
        panel.title:SetWidth(216)
        if panel.title.SetWordWrap then panel.title:SetWordWrap(false) end
        panel.count = ns:NewText(panel, 10, "RIGHT")
        panel.count:SetPoint("TOPRIGHT", -10, -9)
        ns:Paint(panel.count, "SetTextColor", "faint")
        panel.bar = ns:NewStatusBar(panel, false)
        panel.bar:SetHeight(3)
        panel.bar:SetPoint("TOPLEFT", 10, -25)
        panel.bar:SetPoint("TOPRIGHT", -10, -25)
        ns:Paint(panel.bar, "SetStatusBarColor", "@accent")
        panel.badge = ns:NewText(panel, 20, "CENTER", true)
        panel.badge:SetPoint("TOPLEFT", 10, -34)
        panel.badge:SetWidth(20)
        panel.now = ns:NewText(panel, 12, "LEFT")
        panel.now:SetPoint("TOPLEFT", 36, -34)
        panel.now:SetWidth(234)
        if panel.now.SetWordWrap then panel.now:SetWordWrap(true) end
        if panel.now.SetMaxLines then panel.now:SetMaxLines(2) end
        panel.later = {}
        for i = 1, 2 do
            local fs = ns:NewText(panel, 10, "LEFT")
            fs:SetPoint("TOPLEFT", 12, -66 - (i - 1) * 13)
            fs:SetWidth(258)
            if fs.SetWordWrap then fs:SetWordWrap(false) end
            ns:Paint(fs, "SetTextColor", "dim")
            panel.later[i] = fs
        end
        panel.laterShown, panel.lineShown = {}, {}
        panel.skipped = Line()              -- (a planned route: quests left out by the group setting)
        panel.talent = Line()               -- (a planned route: talent points waiting)
        panel.talentButton = ns:CreateButton(panel, "Talents", 56, 20, function()
            if ns.TalentCommand then ns:TalentCommand("") end         -- (your talent builds, as /fgui talents)
        end)
        panel.talentButton:SetPoint("TOPRIGHT", -8, -90)
        panel.talentButton:Hide()
        panel.riding = Line()               -- (a planned route: gold still to find for riding)
        panel.rep = Line()                  -- (a planned route: a wanted faction's reputation a quest gives)
        panel.moved = Line()                -- (a planned route: a hub left out because you died twice there)
        panel.classq = Line()               -- (a planned route: a class quest you could start now)
        panel.advice = Line()               -- (a planned route: quests worth abandoning, an inn to log out at)
        panel.extra = Line()                -- (lines other files add: GuideRegisterLine)
        panel.stepButton = CreateFrame("Button", nil, panel)         -- (right click on a quest step: its menu)
        panel.stepButton:SetPoint("TOPLEFT", 36, -34)
        panel.stepButton:SetSize(234, 30)
        panel.stepButton:SetFrameLevel((tonumber(panel:GetFrameLevel()) or 1) + 3)
        panel.stepButton:RegisterForClicks("RightButtonUp")
        panel.stepButton:SetScript("OnClick", function(_, button)
            if button ~= "RightButton" then return end
            local st = State()
            local guide = st and Planned(st) and ns:GuideGet(st.name)
            local step = guide and guide.steps[st.at or 1]
            if type(step) == "table" then ns:GuideStepMenu(step) end
        end)
        panel.stepButton:SetScript("OnEnter", function(self) PanelTip(self, true) end)
        panel.stepButton:SetScript("OnLeave", function() GameTooltip:Hide() end)
        local back = ns:CreateButton(panel, "<", 24, FOOTER_H, function() ns:GuideSkip(true) end)
        back:SetPoint("BOTTOMLEFT", 8, 6)
        local skip = ns:CreateButton(panel, ">", 24, FOOTER_H, function() ns:GuideNextButton() end)
        skip:SetPoint("LEFT", back, "RIGHT", 4, 0)
        panel.back, panel.skip = back, skip
        panel.again = ns:CreateButton(panel, "Plan again", 72, FOOTER_H, function() ns:GuidePlanAgain() end)
        panel.again:SetPoint("LEFT", skip, "RIGHT", 4, 0)
        panel.again:Hide()
        local list = ns:CreateButton(panel, "Guides", 64, FOOTER_H, function() ns:GuideList() end)
        list:SetPoint("BOTTOMRIGHT", -8, 6)
        panel.list = list
        panel.more = ns:CreateButton(panel, "...", 24, FOOTER_H, function()   -- (the panel's menu: GuideRegisterAction("panel", ...))
            local st = State()
            local planned = st and Planned(st)
            local guide = planned and ns:GuideGet(st.name)
            local entries = PanelEntries(guide and guide.steps[st.at or 1] or nil, not planned)   -- (another guide: the entries for any guide)
            if OnTrip(st) then table.insert(entries, 1, { "Stop this trip", function() ns:GuideEndTrip("stop") end }) end   -- (a trip: and its own end)
            ns:GuideMenu(entries)
        end)
        panel.more:SetPoint("RIGHT", list, "LEFT", -4, 0)
        panel.more:Hide()
        panel.planner = ns:CreateButton(panel, "Planner", 44, FOOTER_H, function() ns:PlannerOpen() end)   -- (the planner's own window)
        panel.planner:SetPoint("RIGHT", panel.more, "LEFT", -4, 0)
        panel.planner:Hide()
        panel.ridingButton = CreateFrame("Button", nil, panel)    -- (over the riding line: ways to make gold, saving for riding)
        panel.ridingButton:SetAllPoints(panel.riding)
        panel.ridingButton:SetFrameLevel((tonumber(panel:GetFrameLevel()) or 1) + 3)
        panel.ridingButton:SetScript("OnClick", function() ns:GoldOpen({ goalName = "mount" }) end)
        panel.ridingButton:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(ns:Tr("Save for riding: ways to make gold"), 1, 1, 1)
            GameTooltip:Show()
        end)
        panel.ridingButton:SetScript("OnLeave", function() GameTooltip:Hide() end)
        panel.ridingButton:Hide()
        panel.againW = FitButton(panel.again, 72)
        panel.listW = FitButton(list, 64)
        FitButton(panel.talentButton, 56)
        local function NextTip() return ns.GuideNextSkips() and "Skip this step" or "Tick this step off and move on" end
        for _, def in ipairs({ { back, "Back one step" }, { skip, NextTip }, { list, "Your guides: follow another, record, write or paste one" }, { panel.planner, "Your route planner: the plan and its settings" }, { panel.talentButton, "Open your talent builds" }, { panel.again, "Plan the route again from where you are now" } }) do
            def[1]:HookScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                GameTooltip:AddLine(ns:Tr(type(def[2]) == "function" and def[2]() or def[2]), 1, 1, 1)
                GameTooltip:Show()
            end)
            def[1]:HookScript("OnLeave", function() GameTooltip:Hide() end)
        end
        local watch = CreateFrame("Frame")                         -- (money, talents and skills: the talent and riding lines again)
        for _, e in ipairs({ "PLAYER_MONEY", "CHARACTER_POINTS_CHANGED", "TRAIT_CONFIG_UPDATED", "SKILL_LINES_CHANGED" }) do pcall(watch.RegisterEvent, watch, e) end
        watch:SetScript("OnEvent", ns:Guard("Guide panel", function()
            cached = {}
            if panel:IsShown() and not InCombatLockdown() then Draw() end
        end))
        local entry = ns:RegisterMovable(panel, "questGuide", "Quest guide")
        if type(entry) == "table" then
            entry.offPage = true
            entry.onMoved = function() pcall(PinTop) end
        end
        pcall(PinTop)
    end
    panel.drawnHeight, panel.layoutSig = nil, nil                       -- (shown afresh: its height is set once more; a redraw sets it only when it changes)
    cached = {}
    panel:Show()
    Draw()
    return panel
end
function ns:GuidePanelShown() return (panel and ns.Yes(panel:IsShown())) or false end
-- What the panel says, as one text to read aloud (the read key, /fgui read guide): the title, the step, the next
-- steps and every line shown. Nil while the guide is off or the panel hidden.
function ns.GuideReadText()
    if not (ns:GuideOn() and ns:GuidePanelShown() and type(panel.tipLines) == "table" and #panel.tipLines > 0) then return nil end
    local parts = {}
    for _, t in ipairs(panel.tipLines) do parts[#parts + 1] = (tostring(t):gsub("\n", ". ")) end
    return table.concat(parts, ". ")
end
function ns.GuidePanelUnderMouse()
    return ns:GuidePanelShown() and panel.IsMouseOver ~= nil and ns.Yes(panel:IsMouseOver()) or false
end
-- Plan the route again from where you are (the panel's button, the key binding): no preview, your pace mark
-- kept. A "replan" hook may refuse it (a duo friend's sends its state, so the leader plans again).
local toldFriend
function ns:GuidePlanAgain(reason)
    local st = State()
    if not (st and Planned(st) and ns:GuideOn() and ns.PlannerReplan) then return false end
    local ok = Hook("again", ns.PlannerReplan, ns, reason or "again") == true
    if not ok and (reason == nil or reason == "again") then ns.GuideSaySent() end
    if Draw then Draw() end                                  -- (the title says it is planning)
    return ok
end
-- Planning together, as the friend: what you asked for went to your partner, who plans (said at most once a minute).
function ns.GuideSaySent()
    if not (ns.PlannerDuoRole and ns.PlannerDuoRole() == "friend") then return false end
    local now = GetTime and GetTime() or 0
    if toldFriend and now - toldFriend < 60 then return false end
    toldFriend = now
    ns:Print("Sent to %s, who plans the route.", tostring(ns.PlannerDuoPartner and ns.PlannerDuoPartner() or "?"))
    return true
end
-- The panel's ">": on a planned quest step, skip it for this session (a tick would hold that quest's steps); on any
-- other step, tick it off.
function ns.GuideNextSkips()
    local st = State()
    if not (st and Planned(st)) then return false end
    local guide = ns:GuideGet(st.name)
    local step = guide and guide.steps[st.at or 1]
    return type(step) == "table" and type(step.quest) == "number"
end
function ns:GuideNextButton()
    if ns.GuideNextSkips() then return ns:GuideSkipStep() end
    return ns:GuideSkip(false)
end

-- Key bindings (Bindings.xml): next step (tick it off), skip step (ns:GuideSkipStep: passed over, not done), plan
-- again (as the panel's button). Each does nothing while the guide is off, and nothing in combat. Their tokens in
-- Bindings.xml stay FANTASYGLASSUI_EXTRA1 to 3, so keys bound to them before 13.0 still work; their names in the key
-- bindings window are "Guide: ...".
local EXTRA_KEYS = { { "NEXT", "Guide: next step" }, { "SKIP", "Guide: skip step" }, { "AGAIN", "Guide: plan again" } }
function ns.GuideBindingNames()
    for i, e in ipairs(EXTRA_KEYS) do
        ns.GameGlobal("BINDING_NAME_FANTASYGLASSUI_EXTRA" .. i, ns:Tr(e[2]), "bindings")
    end
end
ns.GuideBindingNames()
if routeAvailable then
    local names = CreateFrame("Frame")                         -- (the translations are known at login)
    names:RegisterEvent("PLAYER_LOGIN")
    names:SetScript("OnEvent", ns:Guard("Guide keys", function() ns.GuideBindingNames() end))
end
FantasyGlassUI_ExtraBinding = ns:Guard("Guide keys", function(which)
    if not (ns.db and ns:GuideOn()) or InCombatLockdown() then return end
    local st = State()
    if not st then return end
    which = EXTRA_KEYS[tonumber(which) or 0] and EXTRA_KEYS[tonumber(which)][1] or which
    if which == "NEXT" then ns:GuideSkip(false)
    elseif which == "SKIP" then ns:GuideSkipStep()
    elseif which == "AGAIN" then ns:GuidePlanAgain("again") end
end)

-- Recording: play as usual and every quest you take, finish and hand in becomes a step -----------
local rec
local function QuestTitle(id)
    local f = C_QuestLog and C_QuestLog.GetTitleForQuestID
    if type(f) == "function" then local ok, t = pcall(f, id); if ok and type(t) == "string" and not Secret(t) and t ~= "" then return t end end
    return nil
end
local function Speaker()
    for _, unit in ipairs({ "npc", "questnpc", "target" }) do
        if ns.Yes(UnitExists(unit)) then
            local name = UnitName(unit)
            if type(name) == "string" and not Secret(name) and name ~= "" then return name end
        end
    end
end
local function Objectives(id)
    local f = C_QuestLog and C_QuestLog.GetQuestObjectives
    if type(f) ~= "function" then return nil end
    local ok, list = pcall(f, id)
    if not (ok and type(list) == "table") then return nil end
    local parts = {}
    for _, o in ipairs(list) do
        if type(o) == "table" and type(o.text) == "string" and not Secret(o.text) and o.text ~= "" then parts[#parts + 1] = o.text end
    end
    return (#parts > 0) and table.concat(parts, ", ") or nil
end
-- Add a step to a recording, unless the same one was just added.
ns.GUIDE_RECORD_MAX = 500                                  -- (a recording left on for weeks stops growing here, and says so once)
function ns.GuideRecordStep(recording, step)
    for i = #recording.steps, math.max(1, #recording.steps - 40), -1 do
        local s = recording.steps[i]
        if s.kind == step.kind and s.quest == step.quest and (step.quest or s.text == step.text) then return false end
    end
    if #recording.steps >= ns.GUIDE_RECORD_MAX then
        if not recording.full then
            recording.full = true
            ns:Print("Recording \"%s\" is full (%d steps): start another to go on.", tostring(recording.name), ns.GUIDE_RECORD_MAX)
        end
        return false
    end
    recording.steps[#recording.steps + 1] = step
    return true
end
function ns:GuideRecordEvent(kind, id)
    if not rec or type(id) ~= "number" then return false end
    local map, x, y = Here()
    local step = { kind = kind, quest = id, title = QuestTitle(id), map = map, x = x, y = y }
    if kind == "do" then step.text = Objectives(id) else step.text = Speaker() end
    if kind == "accept" then rec.open[id] = true elseif kind ~= "accept" then rec.open[id] = (kind == "do") and "done" or nil end
    local added = ns.GuideRecordStep(rec, step)
    if added then ns:GuideSave(rec) end
    return added
end
function ns:GuideRecord(name)
    if not routeAvailable then if ns.LoadPlanner then ns:LoadPlanner() end; return false end
    name = ns.Trim(name)
    if name == "" then ns:Print("Give the guide a name: /fgui guide record My route."); return false end
    local old = ns:GuideGet(name)
    rec = { name = name, steps = (old and not ns.builtinGuides[name]) and old.steps or {}, open = {} }
    ns.guideRecording = rec
    ns:GuideSave(rec)
    ns:Print("Recording \"%s\". Play as usual: every quest you accept, finish and hand in becomes a step. /fgui guide stop ends it.", name)
    return rec
end
function ns:GuideRecordStop()
    if not rec then return false end
    local done = rec
    rec, ns.guideRecording = nil, nil
    ns:GuideSave(done)
    ns:Print(#done.steps == 1 and "Recording stopped: \"%s\" has %d step. /fgui guide edit %s shows it." or "Recording stopped: \"%s\" has %d steps. /fgui guide edit %s shows them.", done.name, #done.steps, done.name)
    return done
end

-- The step you are on is a quest the game now marks failed: plan again once (the panel says to abandon and retake it).
local failedSeen = {}
FailedCheck = function(st)
    local guide = ns:GuideGet(st.name)
    local step = guide and guide.steps[st.at or 1]
    local q = type(step) == "table" and step.quest
    if type(q) ~= "number" or not Failed(q, step) then return end
    if ns.PlannerNoteFailed then ns.PlannerNoteFailed(q) end     -- (abandoning it now is to take it again, not a skip: every time it is seen)
    if failedSeen[q] then return end
    failedSeen[q] = true
    if ns.GuideKeepRoute() then ns.GuideSkipQuest(q); return end     -- (a kept route: the quest's steps are skipped, not planned again)
    ns:GuidePlanAgain("failed")
end
-- The quest left your log or was taken again: a later failure plans again too. (`q` as the game knows it: a step's
-- quest matched to it is forgotten too.)
function ns.GuideFailedForget(q)
    if type(q) ~= "number" then return end
    failedSeen[q] = nil
    for k in pairs(failedSeen) do if ns.PlannerMappedId and ns.PlannerMappedId(k) == q then failedSeen[k] = nil end end
end
-- Standing at an accept step's place for a minute without the quest: its giver may not be there (old quest data).
local notHereAt
NotHere = function(st, step)
    if not (Planned(st) and type(step) == "table" and step.kind == "accept" and step.x and ns:GuideWorld().near(step)) then
        if notHereAt then notHereAt = nil; if st.notHere then st.notHere = nil; if Draw then Draw() end end end
        return
    end
    local now = GetTime and GetTime() or 0
    if not (notHereAt and notHereAt.step == step) then notHereAt = { step = step, at = now }; return end
    if now - notHereAt.at >= 60 and not st.notHere then st.notHere = true; if Draw then Draw() end end
end
if routeAvailable then
    local ev = CreateFrame("Frame")
    ns.GUIDE_EVENTS = { "QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_REMOVED", "QUEST_LOG_UPDATE", "PLAYER_LEVEL_UP", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA",
                        "GROUP_ROSTER_UPDATE" }               -- (13.5: a group step ticks once three are in your group)
    for _, e in ipairs(ns.GUIDE_EVENTS) do pcall(ev.RegisterEvent, ev, e) end
    -- every event in a burst (QUEST_LOG_UPDATE comes several times a kill) asks for one advance, 0.3 s on
    local advancePending = false
    local function AdvanceSoon()
        if advancePending then return end
        advancePending = true
        ns:After(0.3, function() advancePending = false; pcall(ns.GuideAdvance, ns) end)      -- (once the game has caught up)
    end
    local function Id(v) return (type(v) == "number" and not Secret(v)) and v or nil end
    ev:SetScript("OnEvent", ns:Guard("Guide events", function(_, event, a, b)
        if event == "PLAYER_LEVEL_UP" and Id(a) then ns.guideLevelUp = Id(a) end   -- (the new level, before UnitLevel says it: the panel's lines)
        if not ns:GuideOn() then return end
        if event == "GROUP_ROSTER_UPDATE" then                -- (only while a group step is up: a raid's roster changes often)
            local cs = State()
            local g = cs and ns:GuideGet(cs.name)
            local cur = g and type(g.steps) == "table" and g.steps[cs.at or 1]
            if not (type(cur) == "table" and cur.kind == "group") then return end
        end
        if event == "QUEST_ACCEPTED" then ns.GuideFailedForget(Id(b) or Id(a))
        elseif event == "QUEST_REMOVED" or event == "QUEST_TURNED_IN" then ns.GuideFailedForget(Id(a)) end
        if event ~= "QUEST_LOG_UPDATE" and event ~= "ZONE_CHANGED_NEW_AREA" and event ~= "GROUP_ROSTER_UPDATE" then cached = {} end   -- (a level, a quest: the talent and riding lines again)
        if rec then
            if event == "QUEST_ACCEPTED" then ns:GuideRecordEvent("accept", Id(b) or Id(a))
            elseif event == "QUEST_TURNED_IN" then ns:GuideRecordEvent("turnin", Id(a))
            elseif event == "QUEST_LOG_UPDATE" then
                local Q = C_QuestLog or {}
                for id, state in pairs(rec.open) do
                    if state == true and (Ask(Q.IsComplete, id) or Ask(Q.ReadyForTurnIn, id)) then ns:GuideRecordEvent("do", id) end
                end
            end
        end
        local st = State()
        if st then
            if event == "PLAYER_ENTERING_WORLD" then ns:GuideShowPanel() end
            -- a kept route: a quest abandoned skips its steps (a second on: Forever may say QUEST_REMOVED before the hand-in)
            if event == "QUEST_REMOVED" and Planned(st) and ns.GuideKeepRoute() and Id(a) then
                local q = Id(a)
                ns:After(1, function()
                    local done = (ns.PlannerQuestDone and ns.PlannerQuestDone(q)) or Ask((C_QuestLog or {}).IsQuestFlaggedCompleted, q)
                    if not done and ns.GuideKeepRoute() and not (LogId and LogId(q)) then pcall(ns.GuideSkipQuest, q) end
                end)
            end
            if event == "QUEST_LOG_UPDATE" then ns.GuideMobStale() end   -- (an objective done: its mob is not pointed at again)
            AdvanceSoon()
            if event == "QUEST_LOG_UPDATE" and Planned(st) then FailedCheck(st) end
        end
    end))
    -- a place is reached without any event: look once a second while following
    local wait = 0
    local function Tick(_, elapsed)
        wait = wait + (elapsed or 0)
        if wait < 1 then return end
        wait = 0
        if not ns:GuideOn() then return end
        local st = State and State()
        if not st or st.finished then return end
        local guide = ns:GuideGet(st.name)
        local step = guide and guide.steps[st.at or 1]
        local reached = LegReached()                          -- (a leg reached: the arrow's next one, on any kind of step)
        if pointPending and not InCombatLockdown() then reached = true end   -- (a leg left for after the fight)
        if step and (reached or step.kind == "goto" or step.kind == "level" or step.kind == "explore" or step.kind == "gather" or step.kind == "hearth" or step.kind == "fly") then pcall(ns.GuideAdvance, ns, true)
        elseif step and step.kind == "do" and MobOn() then pcall(Point, step, st.at or 1) end   -- (13.5.1: the nearest mob as you move)
        NotHere(st, step)
    end
    ev:SetScript("OnUpdate", ns:Guard("Guide tick", Tick))    -- (a bad saved step says so once, never once a second)
    ns.guideTickTest = Tick
end

-- The list of guides, and the page where one is written, pasted or copied ------------------------
local editor
function ns:GuideEdit(name)
    if not routeAvailable then if ns.LoadPlanner then ns:LoadPlanner() end; return false end
    if not editor then
        local w = CreateFrame("Frame", "FantasyGlassUIGuideEditor", UIParent, ns.template)
        w:SetSize(560, 420)
        w:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
        w:SetFrameStrata("DIALOG")
        w:SetBackdrop(ns.BACKDROP)
        ns:Paint(w, "SetBackdropColor", "window", 0.97)
        ns:Paint(w, "SetBackdropBorderColor", "@border", 1)
        ns:Dress(w)
        w:EnableMouse(true); w:SetMovable(true); if w.SetClampedToScreen then w:SetClampedToScreen(true) end; w:RegisterForDrag("LeftButton")
        w:SetScript("OnDragStart", function(self) self:StartMoving() end)
        if ns.SnapWindow then ns:SnapWindow(w) end      -- (14.5, idea 202: snaps to the add-on's other windows)
        w:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
        if type(UISpecialFrames) == "table" then ns.GameInsert(UISpecialFrames, "UISpecialFrames", "FantasyGlassUIGuideEditor") end
        w.title = ns:NewText(w, 14, "LEFT", true)
        w.title:SetPoint("TOPLEFT", 14, -12)
        ns:Paint(w.title, "SetTextColor", "@accent")
        w.title:SetText(ns:Tr("Quest guide"))
        local close = ns:CreateButton(w, "X", 22, 20, function() w:Hide() end)
        close:SetPoint("TOPRIGHT", -8, -8)
        ns:KeepPlace(w, "GuideEditor")                         -- (where you drag it, it stays)
        w.note = ns:NewText(w, 11, "LEFT")
        w.note:SetPoint("TOPLEFT", 14, -34)
        w.note:SetWidth(530)
        if w.note.SetWordWrap then w.note:SetWordWrap(true) end
        if w.note.SetMaxLines then w.note:SetMaxLines(3) end
        ns:Paint(w.note, "SetTextColor", "dim")
        w.note:SetText(ns:Tr("One step to a line: accept, do or turnin, the quest's number and name; goto, note, level. \"| text\" adds a few words, \"@ map:x,y\" a place. Ctrl+A and Ctrl+C copy a guide; Ctrl+V pastes one."))
        local scroll = CreateFrame("ScrollFrame", "FantasyGlassUIGuideEditorScroll", w, "UIPanelScrollFrameTemplate")
        w.scroll = scroll
        function w:Place()                                     -- (the box starts under the help, however many lines it takes)
            local okH, nh = pcall(self.note.GetStringHeight, self.note)
            nh = (okH and not Secret(nh)) and tonumber(nh) or nil
            if not nh or nh <= 0 then nh = 11 * (tonumber(ns.fontScale) or 1) * 2 end
            self.scroll:ClearAllPoints()
            self.scroll:SetPoint("TOPLEFT", 14, -(34 + math.ceil(nh) + 8))
            self.scroll:SetPoint("BOTTOMRIGHT", -32, 64)       -- (14.5: room for the message over the buttons)
        end
        w:Place()
        local box = CreateFrame("EditBox", nil, scroll)
        box:SetMultiLine(true)
        box:SetAutoFocus(false)
        box:SetWidth(506)
        if box.SetFontObject and _G.ChatFontNormal then box:SetFontObject(_G.ChatFontNormal) end
        box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        scroll:SetScrollChild(box)
        w.box = box
        w.status = ns:NewText(w, 11, "LEFT")
        w.status:SetPoint("BOTTOMLEFT", 14, 44)                -- (14.5: over the buttons, the window's width)
        w.status:SetPoint("BOTTOMRIGHT", -14, 44)
        function w:Read()
            local guide, problems = ns.GuideParse(self.box:GetText(), self.name, ns.GUIDE_PASTE_MAX_STEPS)
            return guide, problems
        end
        local function Save(follow)
            local guide, problems = w:Read()
            -- (14.5, idea 131) the same name as a guide you have: an older version, or someone else's, is saved on a second click
            local old = type(guide.name) == "string" and ns:GuideGet(guide.name) or nil
            local check = old and ns.GuideUpdateCheck(old, guide)
            local ask = (check == "older" or check == "author") and (guide.name .. "\1" .. tostring(guide.version) .. "\1" .. tostring(guide.author)) or nil
            if ask and w.asked ~= ask then
                w.asked = ask
                w.status:SetText(ns:SignalHex("warn") .. (check == "older"
                    and format(ns:Tr("You have version %d of this guide and this is version %d: Save again to go back to it."), old.version, guide.version)
                    or format(ns:Tr("Your \"%s\" was written by %s: Save again to put this one in its place."), guide.name, old.author)) .. "|r")
                return false
            end
            w.asked = nil
            local ok, why = ns:GuideSave(guide)
            if not ok then w.status:SetText(ns:SignalHex("bad") .. ns:Tr(why) .. "|r"); return false end
            w.name = guide.name
            local more = #problems - 1
            w.status:SetText((#problems > 0) and (ns:SignalHex("warn") .. problems[1] .. ((more > 0) and (" " .. format(ns:TrN(more, "(and %d more line)", "(and %d more lines)"), more)) or "") .. "|r")
                or (check == "newer" and format(ns:Tr("Updated to version %d (you had version %d)."), guide.version, old.version))
                or format(ns:TrN(#guide.steps, "Saved: %d step.", "Saved: %d steps."), #guide.steps))
            if follow then ns:GuideFollow(guide.name) end
            return true
        end
        w.Save = Save
        local follow = ns:CreateButton(w, "Save and follow", 150, 24, function() Save(true) end)
        follow:SetPoint("BOTTOMRIGHT", -14, 12)
        local save = ns:CreateButton(w, "Save", 80, 24, function() Save(false) end)
        save:SetPoint("RIGHT", follow, "LEFT", -6, 0)
        local delete = ns:CreateButton(w, "Delete", 80, 24, function()
            if w.name and ns:GuideDelete(w.name) then w.status:SetText(ns:Tr("Deleted.")); w.box:SetText(""); w.name = nil end
        end)
        delete:SetPoint("RIGHT", save, "LEFT", -6, 0)
        -- (14.5, idea 121) the same guide in the route editor: a form for each step, Here for the place
        local steps = ns:CreateButton(w, "Step by step", 110, 24, function()
            if Save(false) and w.name and ns.GuideRouteEditor then w:Hide(); ns:GuideRouteEditor(w.name) end
        end)
        steps:SetPoint("RIGHT", delete, "LEFT", -6, 0)
        for _, b in ipairs({ follow, save, delete, steps }) do ns.GuideFitButton(b, b.suiW or 80) end   -- (as wide as their labels)
        editor = w
    end
    local guide = name and ns:GuideGet(name)
    editor.name = guide and guide.name or nil
    editor.box:SetText(guide and ns.GuideText(guide) or ("guide: " .. ((name and name ~= "") and name or ns:Tr("My route")) .. "\n"))
    editor.status:SetText("")
    editor.asked = nil
    editor:Place()
    editor:Show()
    return editor
end
function ns:GuideList()
    if not routeAvailable then if ns.LoadPlanner then ns:LoadPlanner() end; return false end
    LoadBuiltinCatalog(false)
    local st = State()
    local lines = {}
    if ns.PlannerStart then                -- (the planned route first: following it starts a plan)
        local mine = st and Planned(st)
        lines[1] = { left = ns:Tr("Plan my route") .. (mine and ("  " .. ns:SignalHex("good") .. ns:Tr("following") .. "|r") or ""), tone = mine and "@accent" or nil,
            click = function()
                if mine then if ns.HideLists then ns:HideLists() end; return end   -- (following it already: just close the list)
                ns:GuideFollow(ns.GUIDE_PLANNED); ns:GuideList()
            end }
    end
    for _, name in ipairs(ns:GuideNames()) do
        local guide = ns:GuideGet(name)
        local mine = st and st.name == name
        if type(guide) == "table" and type(guide.steps) == "table" then lines[#lines + 1] = { left = name .. (mine and ("  " .. ns:SignalHex("good") .. ns:Tr("following") .. "|r") or "") .. ((rec and rec.name == name) and ("  " .. ns:SignalHex("bad") .. ns:Tr("recording") .. "|r") or ""),
            right = format(ns:TrN(#guide.steps, "%d step", "%d steps"), #guide.steps), tone = mine and "@accent" or nil,
            tip = ns.GuideSummaryLines and ns.GuideSummaryLines(guide) or nil,          -- (14.5: how long it is and what it asks, before you start)
            click = function(button) if button == "RightButton" then ns:GuideEdit(name) else ns:GuideFollow(name); ns:GuideList() end end } end
    end
    lines[#lines + 1] = { left = "" }
    lines[#lines + 1] = { left = "+ " .. ns:Tr("Write or paste a guide"), action = true, click = function() ns:GuideEdit("") end }
    if ns.GuideBuild then lines[#lines + 1] = { left = "+ " .. ns:Tr("Make a guide step by step"), action = true, click = function() ns:GuideBuild() end } end   -- (14.5)
    if st then lines[#lines + 1] = { left = "x " .. ns:Tr("Stop following"), action = true, click = function() if not ns:GuideEndTrip("stop") then ns:GuideStop() end; ns:GuideList() end } end   -- (a trip: what it paused comes back)
    lines[#lines + 1] = { left = ns:Tr("Record one as you play: /fgui guide record My route"), tone = "dim", wrap = true }   -- (a hint, not a button)
    return ns:ShowList("Guides", "Quest guides", lines, "Click a guide to follow it. Right-click to read, change, copy or delete it.", 460, 340)
end

-- Quest guides, the route planner and the gold advisor are for everyone since 13.0.
function ns:GuideOn() return routeAvailable and not (ns.db and ns.db.questGuide == false) and not (ns.ClientOff and ns:ClientOff("questGuide")) end
-- The switch (on the Guide tab, and in the setup) was changed: put that into effect.
function ns:GuideApplySwitch()
    if ns.ApplyMinimapExtras then pcall(ns.ApplyMinimapExtras, ns) end   -- (the planner's minimap button shows only with guides on)
    if ns:GuideOn() then
        if State() then ns:GuideShowPanel(); ns:GuideAdvance() end
        if ns.FolderFollowCheck then ns.FolderFollowCheck() end   -- (following the plan or a trip: the planner's folder loads, as at login)
        return true
    end
    if rec then ns:GuideRecordStop() end                      -- (a recording is kept, and ends)
    Point(nil)
    if panel then panel:Hide() end
    return false
end

-- /fgui guide ...
function ns:GuideCommand(text)
    text = ns.Trim(text)
    if not routeAvailable then
        if ns.LoadPlanner then ns:LoadPlanner() end
        return false
    end
    if not ns:GuideOn() then
        ns:Print("Quest guides are switched off. Switch them on under Guide in /fgui, or in the setup.")
        return false
    end
    local word, rest = text:match("^(%S+)%s*(.*)$")
    word = word and word:lower() or ""
    if commands[word] then return Hook(word, commands[word], rest) end      -- (a word another file registered comes first)
    if word == "" or word == "list" then return ns:GuideList()
    elseif word == "record" then return ns:GuideRecord(rest)
    elseif word == "stop" then
        if not ns:GuideRecordStop() and not ns:GuideEndTrip("stop") then ns:GuideStop(); ns:Print("No longer following a guide.") end   -- (a trip: what it paused comes back)
        if ns.PlannerInnSuggest then ns.PlannerInnSuggest() end
    elseif word == "edit" or word == "new" or word == "paste" then return ns:GuideEdit(rest)
    elseif word == "route" then return ns.GuideRouteEditor and ns:GuideRouteEditor(rest ~= "" and rest or nil)
    elseif word == "build" then return ns.GuideBuild and ns:GuideBuild(rest)                  -- (14.5: a new guide in the step form)
    elseif word == "next" or word == "skip" then ns:GuideSkip(false)
    elseif word == "back" then ns:GuideSkip(true)
    elseif word == "off" then if not ns:GuideEndTrip("stop") then ns:GuideStop(); ns:Print("No longer following a guide.") end
    elseif word == "follow" then return ns:GuideFollow(rest)
    elseif word == "plan" then return ns.PlannerStart ~= nil and ns:PlannerStart()
    elseif ns:GuideGet(text) then return ns:GuideFollow(text)
    else ns:Print("Quest guide: /fgui guide (your guides), record <name>, stop, edit <name>, build <name>, route <name>, follow <name>, plan, next, back, off.") end
end
