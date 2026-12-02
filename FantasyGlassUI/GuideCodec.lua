local _, ns = ...
local QUEST_KIND = { accept = true, turnin = true, ["do"] = true }

-- One line of a guide -> a step. Nil for an empty line or a comment; nil, why and what to put in it for a line
-- that is wrong (why: an English sentence, its %s filled with the third value: ns.GuideParseWhy says it in your language).
function ns.GuideParseWhy(why, arg)
    if type(why) ~= "string" then return "" end
    local text = ns:Tr(why)
    if arg ~= nil then local ok, t = pcall(format, text, tostring(arg)); if ok then text = t end end
    return text
end
function ns.GuideParseLine(line)
    line = ns.Trim(line)
    if line == "" or line:sub(1, 1) == "#" then return nil end
    local step = {}
    -- (13.5.8) "[WARRIOR,HUMAN] accept ...": a step only for those classes or races (the game's English
    -- class and race names, in capitals, no spaces); anyone else passes it by
    local only, after = line:match("^%[([%u%d_, ]+)%]%s*(.+)$")
    if only then
        step.only = {}
        for word in only:gmatch("[%u%d_]+") do
            local zone = word:match("^DUNGEON(%d+)$")       -- (13.5.12) [DUNGEON1581]: part of that dungeon's quests (its area id)
            if zone then step.dungeonZone, step.dungeonMarked = tonumber(zone), true else step.only[word] = true end
        end
        if next(step.only) == nil then step.only = nil end
        line = after
    end
    local body, map, x, y = line:match("^(.-)%s*@%s*(%d+):([%d%.]+)%s*,%s*([%d%.]+)$")
    if not body then body, x, y = line:match("^(.-)%s*@%s*([%d%.]+)%s*,%s*([%d%.]+)$") end
    if body then
        line = ns.Trim(body)
        step.map, step.x, step.y = tonumber(map), tonumber(x), tonumber(y)
        if not step.x or not step.y or step.x > 100 or step.y > 100 then return nil, "The place after @ must be two numbers up to 100." end
    end
    local left, text = line:match("^(.-)%s*|%s*(.*)$")
    left = ns.Trim(left or line)
    if text and ns.Trim(text) ~= "" then step.text = ns.Trim(text) end
    local kind, rest = left:match("^(%S+)%s*(.*)$")
    kind = kind and kind:lower()
    if not kind or not ns.guideKinds[kind] then return nil, "A step starts with accept, turnin, do, goto, note, level, hearth, fly, learnflight, sail, bind, train, vendor, mail, explore, gather, group or dungeon." end
    step.kind = kind
    rest = ns.Trim(rest)
    if QUEST_KIND[kind] then
        local id, title = rest:match("^(%d+)%s*(.*)$")
        if not id then return nil, "%s needs the quest's number.", kind end
        step.quest = tonumber(id)
        if title ~= "" then step.title = title end
    elseif kind == "level" then
        step.level = tonumber(rest:match("^(%d+)"))
        if not step.level then return nil, "Level needs a number." end
    elseif kind == "fly" or kind == "learnflight" then
        local node, more = rest:match("^(%d+)%s*(.*)$")
        if node then
            step.node = tonumber(node)
            rest = more
        elseif kind == "learnflight" then
            return nil, "Learnflight needs the flight point's number."
        end
        if rest ~= "" and not step.text then step.text = rest end
    elseif kind == "sail" then
        local crossing, more = rest:match("^(%S+)%s*(.*)$")
        if not crossing then return nil, "Sail needs the crossing's name." end
        step.crossing = crossing
        if more ~= "" and not step.text then step.text = more end
    elseif ns.GUIDE_RUN_KINDS[kind] then                    -- (the instance's number is optional; then the dungeon's area id, the planner's)
        local id, more = rest:match("^(%d+)%s*(.*)$")
        if id then
            step.instance = tonumber(id); rest = more
            local zone, after = rest:match("^(%d+)%s*(.*)$")
            if zone then
                step.zone, rest = tonumber(zone), after
                step.stopKey = "dungeon:" .. step.zone .. ":" .. (kind == "group" and "group" or "run")   -- (as the planner names them)
                for _, d in ipairs(type(ns.PLANNER_DUNGEONS) == "table" and ns.PLANNER_DUNGEONS or {}) do
                    if type(d) == "table" and d.zone == step.zone and type(d.name) == "string" then step.dungeon = d.name end
                end
            end
        end
        if rest ~= "" and not step.text then step.text = rest end
    elseif rest ~= "" and not step.text then
        step.text = rest
    end
    if kind == "goto" and not step.x then return nil, "Goto needs a place: @ x,y." end
    return step
end
-- A whole guide from text. Returns the guide and a list of the lines that were not understood.
function ns.GuideParse(text, name)
    local guide, problems, n = { name = name, steps = {} }, {}, 0
    for line in (tostring(text or "") .. "\n"):gmatch("(.-)\r?\n") do
        n = n + 1
        local named = line:match("^%s*[Gg]uide:%s*(.-)%s*$")
        if named and named ~= "" then
            guide.name = named
        else
            local step, why, arg = ns.GuideParseLine(line)
            if step then guide.steps[#guide.steps + 1] = step
            elseif why then problems[#problems + 1] = format(ns:Tr("Line %d: %s"), n, ns.GuideParseWhy(why, arg)) end
        end
    end
    return guide, problems
end
function ns.GuideLine(step)
    local out = step.kind
    local words
    if type(step.only) == "table" then
        words = {}
        for w in pairs(step.only) do words[#words + 1] = tostring(w) end
        table.sort(words)
    end
    if type(step.dungeonZone) == "number" then                -- (13.5.12: the dungeon's mark first)
        words = words or {}
        table.insert(words, 1, "DUNGEON" .. step.dungeonZone)
    end
    if words then
        if #words > 0 then out = "[" .. table.concat(words, ",") .. "] " .. out end
    end
    if step.quest then out = out .. " " .. step.quest .. (step.title and (" " .. step.title) or "") end
    if step.level then out = out .. " " .. step.level end
    if step.node then out = out .. " " .. step.node end
    if step.crossing then out = out .. " " .. step.crossing end
    if step.instance and ns.GUIDE_RUN_KINDS[step.kind] then
        out = out .. " " .. step.instance
        if type(step.zone) == "number" then out = out .. " " .. step.zone end   -- (the dungeon's area id: a friend's copy keeps it)
    end
    if step.text then out = out .. " | " .. step.text end
    if step.x and step.y then
        out = out .. " @ " .. (step.map and (step.map .. ":") or "") .. format("%.1f,%.1f", step.x, step.y)
    end
    return out
end
function ns.GuideText(guide)
    local lines = { "guide: " .. tostring(guide.name or "") }
    for _, step in ipairs(guide.steps or {}) do lines[#lines + 1] = ns.GuideLine(step) end
    return table.concat(lines, "\n")
end
