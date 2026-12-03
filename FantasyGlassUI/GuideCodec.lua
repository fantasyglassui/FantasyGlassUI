local _, ns = ...
local QUEST_KIND = { accept = true, turnin = true, ["do"] = true }

-- (14.5) Guides anyone can write are words and numbers only: a guide is never run, and nothing in one is loaded as
-- code. What a pasted guide says is checked as it is read: the game's codes (colours, pictures, links: anything
-- after a |) are taken out of its words, each piece has a length it may not pass, and every number has a range.
ns.GUIDE_TEXT_MAX = 200                 -- a step's words, a quest's name
ns.GUIDE_NAME_MAX = 60                  -- a guide's name
ns.GUIDE_AUTHOR_MAX = 40
ns.GUIDE_PASTE_MAX_STEPS = 3000         -- a pasted or written guide (the ones that ship with the add-on are longer)
ns.GUIDE_LOCALES = { enUS = true, enGB = true, deDE = true, frFR = true, esES = true, esMX = true, ruRU = true, ptBR = true,
                     itIT = true, koKR = true, zhCN = true, zhTW = true }
-- The game's codes taken out of a line (a colour round words, a picture, a link, an atlas): a lone | stays, it is the
-- line's own mark before a step's words.
function ns.GuideStripCodes(s)
    if type(s) ~= "string" or not s:find("|[cTAKH]") then return s end
    s = s:gsub("|c%x%x%x%x%x%x%x%x(.-)|r", "%1"):gsub("|c%x%x%x%x%x%x%x%x", "")
    s = s:gsub("|T[^|]-|t", ""):gsub("|A[^|]-|a", ""):gsub("|K[^|]-|k", ""):gsub("|H[^|]-|h(.-)|h", "%1")
    return s
end
-- Words from a guide, as the panel may show them: no game codes, no control characters, at most `max` bytes (never
-- cutting a letter in two). Nil when nothing is left.
function ns.GuideCleanText(s, max)
    if type(s) ~= "string" or ns:IsSecret(s) then return nil end
    if s:find("|", 1, true) then
        s = ns.GuideStripCodes((s:gsub("||", "/")))
        s = s:gsub("|r", ""):gsub("|n", " "):gsub("|", "/")
    end
    s = ns.Trim((s:gsub("[%z\1-\31\127]", " ")))
    max = max or ns.GUIDE_TEXT_MAX
    if #s > max then s = ns.Trim((s:sub(1, max):gsub("[\192-\255][\128-\191]*$", ""))) end
    return s ~= "" and s or nil
end
-- A picture's address for a step (idea 129): http(s), no spaces, at most 200 bytes. Nil for anything else.
function ns.GuideCleanLink(s)
    if type(s) ~= "string" or ns:IsSecret(s) then return nil end
    s = ns.Trim(s)
    if #s > 200 or s:find("|", 1, true) or not s:match("^https?://[%w%-%.]+%.%a%a+[%w%-%._~:/%?#@!%$&'%(%)%*%+,;=%%]*$") then return nil end
    return s
end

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
    if line:find("|", 1, true) then                          -- (14.5: a | typed in a game box comes back doubled; no game codes)
        line = ns.GuideStripCodes((line:gsub("||", "|")))
    end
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
        if not step.x or not step.y or step.x > 100 or step.y > 100 or (step.map and step.map > 999999) then return nil, "The place after @ must be two numbers up to 100." end
    end
    local left, text = line:match("^(.-)%s*|%s*(.*)$")
    left = ns.Trim(left or line)
    if text and ns.Trim(text) ~= "" then step.text = ns.GuideCleanText(text) end
    local kind, rest = left:match("^(%S+)%s*(.*)$")
    kind = kind and kind:lower()
    if not kind or not ns.guideKinds[kind] then return nil, "A step starts with accept, turnin, do, goto, note, level, hearth, fly, learnflight, sail, bind, train, vendor, mail, explore, gather, group or dungeon." end
    step.kind = kind
    rest = ns.Trim(rest)
    if QUEST_KIND[kind] then
        local id, title = rest:match("^(%d+)%s*(.*)$")
        if not id then return nil, "%s needs the quest's number.", kind end
        step.quest = tonumber(id)
        if step.quest > 9999999 then return nil, "%s needs the quest's number.", kind end
        if title ~= "" then step.title = ns.GuideCleanText(title) end
    elseif kind == "level" then
        step.level = tonumber(rest:match("^(%d+)"))
        if not step.level or step.level < 1 or step.level > 200 then return nil, "Level needs a number." end
    elseif kind == "fly" or kind == "learnflight" then
        local node, more = rest:match("^(%d+)%s*(.*)$")
        if node then
            step.node = tonumber(node)
            rest = more
        elseif kind == "learnflight" then
            return nil, "Learnflight needs the flight point's number."
        end
        if rest ~= "" and not step.text then step.text = ns.GuideCleanText(rest) end
    elseif kind == "sail" then
        local crossing, more = rest:match("^(%S+)%s*(.*)$")
        crossing = ns.GuideCleanText(crossing, 40)
        if not crossing then return nil, "Sail needs the crossing's name." end
        step.crossing = crossing
        if more ~= "" and not step.text then step.text = ns.GuideCleanText(more) end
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
        if rest ~= "" and not step.text then step.text = ns.GuideCleanText(rest) end
    elseif rest ~= "" and not step.text then
        step.text = ns.GuideCleanText(rest)
    end
    if kind == "goto" and not step.x then return nil, "Goto needs a place: @ x,y." end
    return step
end
-- A whole guide from text. Returns the guide and a list of the lines that were not understood.
-- (14.5) Besides "guide: name", a guide may say who wrote it and which version it is ("author: Name", "version: 3")
-- and the language its words are in ("language: deDE"). Under a step, "picture: https://..." gives it a picture to
-- look at, and "deDE: words" its words in another language (the game's language codes). `limit`: the most steps
-- read (a pasted guide: ns.GUIDE_PASTE_MAX_STEPS); the rest are left out, and that is said.
local function Header(guide, key, value)
    if key == "author" then guide.author = ns.GuideCleanText(value, ns.GUIDE_AUTHOR_MAX); return true end
    if key == "version" then
        local v = tonumber(value:match("^(%d+)$") or "")
        if not v or v < 1 or v > 9999 then return false, "A version is a whole number, such as 2." end
        guide.version = v; return true
    end
    if key == "language" then
        if not ns.GUIDE_LOCALES[value] then return false, "Write a language as the game does: enUS, deDE, frFR, esES, ruRU, ptBR, itIT, koKR or zhCN." end
        guide.lang = value; return true
    end
end
function ns.GuideParse(text, name, limit)
    local guide, problems, n = { name = name, steps = {} }, {}, 0
    local last, cut = nil, false
    local function Problem(why, arg) problems[#problems + 1] = format(ns:Tr("Line %d: %s"), n, ns.GuideParseWhy(why, arg)) end
    for line in (tostring(text or "") .. "\n"):gmatch("(.-)\r?\n") do
        n = n + 1
        local named = line:match("^%s*[Gg]uide:%s*(.-)%s*$")
        local key, value = line:match("^%s*(%a+):%s*(.-)%s*$")
        local lower = key and key:lower()
        if named and named ~= "" then
            guide.name = ns.GuideCleanText(named, ns.GUIDE_NAME_MAX) or guide.name
        elseif lower == "author" or lower == "version" or lower == "language" then
            local ok, why = Header(guide, lower, value)
            if not ok and why then Problem(why) end
        elseif lower == "picture" or (key and ns.GUIDE_LOCALES[key]) then
            if not last then
                Problem("A picture or a translation goes under the step it belongs to.")
            elseif lower == "picture" then
                local link = ns.GuideCleanLink(value)
                if link then last.link = link else Problem("A picture is a web address that starts with https:// and has no spaces.") end
            else
                local words = ns.GuideCleanText(value)
                if words then last.texts = last.texts or {}; last.texts[key] = words end
            end
        else
            local step, why, arg = ns.GuideParseLine(line)
            if step then
                if limit and #guide.steps >= limit then cut = true
                else guide.steps[#guide.steps + 1] = step; last = step end
            elseif why then Problem(why, arg) end
        end
    end
    if cut then problems[#problems + 1] = format(ns:Tr("Only the first %d steps were kept."), limit) end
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
    if type(guide.author) == "string" then lines[#lines + 1] = "author: " .. guide.author end     -- (14.5)
    if type(guide.version) == "number" then lines[#lines + 1] = "version: " .. guide.version end
    if type(guide.lang) == "string" then lines[#lines + 1] = "language: " .. guide.lang end
    for _, step in ipairs(guide.steps or {}) do
        lines[#lines + 1] = ns.GuideLine(step)
        if type(step.link) == "string" then lines[#lines + 1] = "  picture: " .. step.link end
        if type(step.texts) == "table" then
            local codes = {}
            for code in pairs(step.texts) do if ns.GUIDE_LOCALES[code] then codes[#codes + 1] = code end end
            table.sort(codes)
            for _, code in ipairs(codes) do lines[#lines + 1] = "  " .. code .. ": " .. tostring(step.texts[code]) end
        end
    end
    return table.concat(lines, "\n")
end

-- (14.5, idea 137) The words a step shows in your language: its translation for the game's language, else its own.
function ns.GuideLocalText(step)
    if type(step) ~= "table" or type(step.texts) ~= "table" then return nil end
    local ok, code = pcall(GetLocale)
    if not ok or type(code) ~= "string" or ns:IsSecret(code) then return nil end
    local t = step.texts[code] or (code == "enGB" and step.texts.enUS) or (code == "esMX" and step.texts.esES) or nil
    return type(t) == "string" and t or nil
end

-- (14.5, idea 135) How long a guide is and what it asks of you, before you start: its steps, quests and places, the
-- levels it is for (from its name, "Riverglades 1-6", and its level steps), and its dungeon runs (they need a group).
function ns.GuideSummary(guide)
    local out = { steps = 0, quests = 0, places = 0, runs = 0 }
    if type(guide) ~= "table" or type(guide.steps) ~= "table" then return out end
    local quests, maps = {}, {}
    for _, s in ipairs(guide.steps) do
        if type(s) == "table" then
            out.steps = out.steps + 1
            if type(s.quest) == "number" and not quests[s.quest] then quests[s.quest] = true; out.quests = out.quests + 1 end
            if type(s.map) == "number" and not maps[s.map] then maps[s.map] = true; out.places = out.places + 1 end
            if s.kind == "dungeon" then out.runs = out.runs + 1 end
            if s.kind == "level" and type(s.level) == "number" then out.to = math.max(out.to or 0, s.level) end
        end
    end
    local a, b = tostring(guide.name or ""):match("(%d+)%s*%-%s*(%d+)")
    a, b = tonumber(a), tonumber(b)
    if a and b and a >= 1 and a < b and b <= 200 then out.from, out.to = a, math.max(b, out.to or 0) end
    return out
end
-- The summary as lines for a tooltip (the first is the guide's name).
function ns.GuideSummaryLines(guide)
    local s = ns.GuideSummary(guide)
    local lines = { tostring(type(guide) == "table" and guide.name or "") }
    if type(guide) == "table" and (guide.author or guide.version) then
        local by = guide.author and format(ns:Tr("By %s"), guide.author) or nil
        local v = guide.version and format(ns:Tr("version %d"), guide.version) or nil
        lines[#lines + 1] = (by and v) and (by .. ", " .. v) or by or v
    end
    lines[#lines + 1] = format(ns:TrN(s.steps, "%d step", "%d steps"), s.steps) .. ", " .. format(ns:TrN(s.quests, "%d quest", "%d quests"), s.quests)
    if s.from and s.to then lines[#lines + 1] = format(ns:Tr("Levels %d to %d"), s.from, s.to)
    elseif s.to then lines[#lines + 1] = format(ns:Tr("Up to level %d"), s.to) end
    if s.runs > 0 then lines[#lines + 1] = format(ns:TrN(s.runs, "%d dungeon run: you need a group for it.", "%d dungeon runs: you need a group for them."), s.runs) end
    if type(guide) == "table" and type(guide.lang) == "string" then lines[#lines + 1] = format(ns:Tr("Written in %s"), guide.lang) end
    return lines
end

-- (14.5, idea 131) A guide you paste over one you have of the same name: nil when that is fine, else why to ask
-- first ("older": yours is a later version; "author": someone else wrote it). "newer": a later version than yours.
function ns.GuideUpdateCheck(old, new)
    if type(old) ~= "table" or type(new) ~= "table" then return nil end
    if type(old.author) == "string" and type(new.author) == "string" and old.author ~= new.author then return "author" end
    local a, b = tonumber(old.version), tonumber(new.version)
    if a and b and b < a then return "older" end
    if a and b and b > a then return "newer" end
    return nil
end

-- (14.5, idea 121) The step form of the route editor: a step's kind, its number, a name, a note and a place, made
-- into the guide's line (so every check of a written line holds for it too), and back.
ns.GUIDE_FORM_KINDS = { "accept", "do", "turnin", "goto", "note", "level", "hearth", "bind", "fly", "learnflight", "sail",
                        "train", "vendor", "mail", "explore", "gather", "group", "dungeon" }
ns.GUIDE_FORM_HINTS = {
    accept = "Number: the quest's number. Name: the quest's name. Note: who gives it.",
    ["do"] = "Number: the quest's number. Note: what to do, such as Kill 8 wolves.",
    turnin = "Number: the quest's number. Name: the quest's name. Note: who takes it.",
    ["goto"] = "Place: where to go. Here writes where you stand.",
    level = "Number: the level to reach.",
    fly = "Number: the flight point's number (it may be left out). Name: where to.",
    learnflight = "Number: the flight point's number.",
    sail = "Name: the crossing, in one word.",
    group = "Number: the dungeon's instance number (it may be left out).",
    dungeon = "Number: the dungeon's instance number (it may be left out).",
}
ns.GUIDE_FORM_HINT = "Note: a few words. Place: where (it may be left out)."
local function Field(v)
    v = type(v) == "string" and ns.Trim(v) or ""
    return (v:gsub("[|@]", " "))                    -- (the line's own marks: a field never splits the line)
end
function ns.GuideFormLine(f)
    if type(f) ~= "table" or not ns.guideKinds[f.kind] then return "" end
    local line = (type(f.prefix) == "string" and f.prefix or "") .. f.kind
    local number, name, note, place = Field(f.number), Field(f.name), Field(f.note), ns.Trim(type(f.place) == "string" and f.place or "")
    if number ~= "" then line = line .. " " .. number end
    if name ~= "" then line = line .. " " .. name end
    if note ~= "" then line = line .. " | " .. note end
    if place ~= "" then line = line .. " @ " .. place end
    return line
end
function ns.GuideFormStep(f)
    local line = ns.GuideFormLine(f)
    if line == "" then return nil, "Not a step." end
    return ns.GuideParseLine(line)
end
function ns.GuideStepForm(step)
    local f = { kind = "note", number = "", name = "", note = "", place = "", prefix = "" }
    if type(step) ~= "table" or not ns.guideKinds[step.kind] then return f end
    f.kind = step.kind
    local line = ns.GuideLine(step)
    f.prefix = line:match("^(%[[^%]]*%]%s*)") or ""
    local n = step.quest or step.level or step.node or (ns.GUIDE_RUN_KINDS[step.kind] and step.instance) or nil
    if n then f.number = tostring(n) .. ((ns.GUIDE_RUN_KINDS[step.kind] and type(step.zone) == "number") and (" " .. step.zone) or "") end
    f.name = step.title or step.crossing or ""
    f.note = step.text or ""
    if step.x and step.y then f.place = (step.map and (step.map .. ":") or "") .. format("%.1f,%.1f", step.x, step.y) end
    return f
end
