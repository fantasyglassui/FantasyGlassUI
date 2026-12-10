local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end
local PREFIX = "FGUI"

------------------------------------------------------------------------------------------
-- (15.0) Groups and people: who in your party still needs which quest objective, the loot rules
-- when you join a group, spam you may want to ignore (you confirm each), the guild roster and the
-- guild's calendar in the add-on's style, whispers kept between sessions, chat tab presets, your
-- note on an enemy player when you target them, and group finder tags to copy.
-- Nothing here writes in chat for you. Quest progress goes out on the add-on's hidden FGUI
-- messages, to your party only, and only once you switch it on; what comes in is checked first.
-- Other players' names are kept for the session only (the whispers, if you keep them, are yours).
------------------------------------------------------------------------------------------

local function Str(v) return type(v) == "string" and not Secret(v) and v or nil end
local function Num(v) return type(v) == "number" and not Secret(v) and v or nil end
local function ValidInt(v, lo, hi) return type(v) == "number" and not Secret(v) and v >= lo and v <= hi and v == math.floor(v) end
local function ValidName(who) return type(who) == "string" and not Secret(who) and who ~= "" and #who <= 64 and not who:find("[%c|]") end
local function Short(name) return ns.GroupShortName and ns.GroupShortName(name) or (Str(name) and name:gsub("%-.*$", "")) end
local function Now() return (time and time()) or 0 end

------------------------------------------------------------------------------------------
-- Shared quest progress (idea 102)
-- Messages: PQ:<quest>:<done>/<need>,<done>/<need>...   one quest; nothing after the second ":" means
--           it was handed in or dropped.      PQQ: "tell me yours" (answered only by those who share).
------------------------------------------------------------------------------------------
ns.PQ_MAX_OBJ, ns.PQ_MAX_QUESTS = 10, 40
function ns.PQEncode(questID, objs)
    if not ValidInt(questID, 1, 9999999) or type(objs) ~= "table" then return nil end
    local bits = {}
    for i = 1, math.min(#objs, ns.PQ_MAX_OBJ) do
        local o = objs[i]
        local d = math.max(0, math.min(9999, math.floor(tonumber(type(o) == "table" and o.done) or 0)))
        local n = math.max(0, math.min(9999, math.floor(tonumber(type(o) == "table" and o.need) or 0)))
        bits[#bits + 1] = math.min(d, n) .. "/" .. n
    end
    return "PQ:" .. questID .. ":" .. table.concat(bits, ",")
end
function ns.PQParse(msg)
    if type(msg) ~= "string" or Secret(msg) or #msg > 255 then return nil end
    if msg == "PQQ" then return "ask" end
    local id, rest = msg:match("^PQ:(%d+):([%d/,]*)$")
    id = tonumber(id)
    if not ValidInt(id, 1, 9999999) then return nil end
    local objs = {}
    if rest ~= "" then
        if rest:sub(1, 1) == "," or rest:sub(-1) == "," or rest:find(",,", 1, true) then return nil end
        for part in rest:gmatch("[^,]+") do
            local d, n = part:match("^(%d+)/(%d+)$")
            d, n = tonumber(d), tonumber(n)
            if not (ValidInt(d, 0, 9999) and ValidInt(n, 0, 9999) and d <= n) then return nil end
            objs[#objs + 1] = { done = d, need = n }
            if #objs > ns.PQ_MAX_OBJ then return nil end
        end
    end
    return "quest", id, objs
end
-- What we have heard, this session only: heard[who][quest] = objs.
local heardPQ = {}
ns.partyQuestHeard = heardPQ
function ns.PQHear(store, who, questID, objs)
    if not ValidName(who) or not ValidInt(questID, 1, 9999999) or type(objs) ~= "table" then return false end
    local mine = store[who]
    if #objs == 0 then if mine then mine[questID] = nil end; return true end
    if not mine then mine = {}; store[who] = mine end
    if not mine[questID] then
        local n = 0
        for _ in pairs(mine) do n = n + 1 end
        if n >= ns.PQ_MAX_QUESTS then return false end
    end
    mine[questID] = objs
    return true
end
-- Forget those who are no longer in the group (`inGroup`: { [short name] = true }).
function ns.PQPrune(store, inGroup)
    for who in pairs(store) do if not inGroup[who] then store[who] = nil end end
end
-- The list: each quest someone still works on, and who still needs what.
--   mine: { [quest] = objs }   titleOf(quest) -> title   objText(quest, i) -> the objective's words or nil
function ns.PQLines(store, mine, myName, titleOf, objText)
    local quests, people = {}, {}
    local function add(who, list)
        for q, objs in pairs(list or {}) do
            quests[q] = quests[q] or {}
            quests[q][#quests[q] + 1] = { who = who, objs = objs }
        end
    end
    if mine then add(myName or "", mine) end
    for who, list in pairs(store) do add(who, list); people[#people + 1] = who end
    local order = {}
    for q, list in pairs(quests) do
        table.sort(list, function(a, b) return a.who < b.who end)
        order[#order + 1] = { id = q, title = titleOf(q) or format(ns:Tr("Quest %d"), q), list = list, mine = mine and mine[q] ~= nil }
    end
    table.sort(order, function(a, b) if a.mine ~= b.mine then return a.mine end return a.title < b.title end)
    local lines = {}
    for _, q in ipairs(order) do
        if #q.list > (q.mine and 1 or 0) then                        -- (a quest only you have says nothing about the group)
            lines[#lines + 1] = { left = ns:AccentHex() .. q.title .. "|r", questID = q.id }
            for _, e in ipairs(q.list) do
                local need = {}
                for i, o in ipairs(e.objs) do
                    if o.done < o.need then need[#need + 1] = format("%d/%d %s", o.done, o.need, objText(q.id, i) or format(ns:Tr("objective %d"), i)) end
                end
                local name = (e.who == myName) and ns:Tr("You") or e.who
                lines[#lines + 1] = { left = "   " .. name, who = e.who,
                    right = (#need == 0) and (ns:SignalHex("good") .. ns:Tr("ready to hand in") .. "|r") or table.concat(need, ", ") }
            end
        end
    end
    return lines, #people
end

-- My own quests, as objectives: { [quest] = { { done, need } } }.
local function ObjectivesOf(questID)
    if not (C_QuestLog and C_QuestLog.GetQuestObjectives) then return nil end
    local ok, list = pcall(C_QuestLog.GetQuestObjectives, questID)
    return ok and type(list) == "table" and list or nil
end
function ns.PQMine()
    local out = {}
    if not (C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo) then return out end
    local okN, n = pcall(C_QuestLog.GetNumQuestLogEntries)
    n = okN and Num(n) or 0
    local count = 0
    for i = 1, math.min(n, 80) do
        local ok, info = pcall(C_QuestLog.GetInfo, i)
        if ok and type(info) == "table" and not info.isHeader and ValidInt(info.questID, 1, 9999999) and count < ns.PQ_MAX_QUESTS then
            local objs = {}
            for _, o in ipairs(ObjectivesOf(info.questID) or {}) do
                if type(o) == "table" and #objs < ns.PQ_MAX_OBJ then
                    local need, done = Num(o.numRequired), Num(o.numFulfilled)
                    if not need or need <= 0 then need, done = 1, (o.finished == true) and 1 or 0 end
                    objs[#objs + 1] = { done = math.min(done or 0, need), need = need }
                end
            end
            if #objs == 0 then objs[1] = { done = 0, need = 1 } end
            out[info.questID] = objs
            count = count + 1
        end
    end
    return out
end
local function QuestTitle(q)
    if C_QuestLog and C_QuestLog.GetTitleForQuestID then
        local ok, t = pcall(C_QuestLog.GetTitleForQuestID, q)
        if ok and Str(t) and t ~= "" then return t end
    end
    return nil
end
local function ObjectiveText(q, i)
    local o = (ObjectivesOf(q) or {})[i]
    local t = type(o) == "table" and Str(o.text)
    if not t or t == "" then return nil end
    t = t:gsub("^%s*%d+%s*/%s*%d+%s*", ""):gsub(":?%s*%d+%s*/%s*%d+%s*$", "")
    return t ~= "" and t or nil
end
local function InGroupSet()
    local set = {}
    for _, m in ipairs(ns.GroupMembers and ns:GroupMembers() or {}) do local s = Short(m.name); if s then set[s] = true end end
    return set
end
function ns:ShowPartyQuests()
    ns.PQPrune(heardPQ, InGroupSet())
    local me = UnitName and Str(UnitName("player")) or "?"
    local lines, people = ns.PQLines(heardPQ, ns.PQMine(), me, QuestTitle, ObjectiveText)
    if #lines == 0 then
        lines[1] = { left = ns:Tr(people == 0 and "Nobody in your party has told you their quests yet." or "Nobody in your party is on a quest with you.") }
        if not ns.db.partyQuestShare then lines[2] = { left = ns:Tr("They see yours once you switch on Share quest progress with my party (Chat and people › People).") , tone = "dim" } end
    end
    return ns:ShowList("PartyQuests", "Party quest progress", lines,
        "Party members with Fantasy Glass UI who share their quest progress. Nothing is said in chat.", 460, 360)
end

do
    local lastSent, queue, flushing, lastAnswer, grouped = {}, {}, false, -60, false
    local function Channel()
        if ns.Yes(IsInRaid and IsInRaid()) then return nil end                  -- (a raid is too many: parties only)
        local ch = ns.GroupChannel and ns.GroupChannel()
        return (ch == "PARTY" or ch == "INSTANCE_CHAT") and ch or nil
    end
    local function Pump()
        local ch = Channel()
        if not ch or not ns.db.partyQuestShare then queue = {}; flushing = false; return end
        if InCombatLockdown() then flushing = false; return end                 -- (after the fight)
        local msg = table.remove(queue, 1)
        if not msg then flushing = false; return end
        if ns.GroupSend then ns.GroupSend(msg, ch) end
        ns:After(0.4, Pump)                                                    -- (a few a second at most)
    end
    -- What changed since we last told: queued, then sent a few a second.
    local function Share(all)
        if not (ns.db and ns.db.partyQuestShare) or not Channel() then return 0 end
        if all then lastSent = {} end
        local mine, n = ns.PQMine(), 0
        for q, objs in pairs(mine) do
            local msg = ns.PQEncode(q, objs)
            if msg and lastSent[q] ~= msg then lastSent[q] = msg; queue[#queue + 1] = msg; n = n + 1 end
        end
        for q in pairs(lastSent) do
            if not mine[q] then lastSent[q] = nil; queue[#queue + 1] = "PQ:" .. q .. ":"; n = n + 1 end
        end
        if n > 0 and not flushing then flushing = true; Pump() end
        return n
    end
    ns.partyQuestTest = { Share = Share, queue = function() return queue end, Reset = function() lastSent, queue, flushing = {}, {}, false end }
    local ev = CreateFrame("Frame")
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX) end
    for _, e in ipairs({ "CHAT_MSG_ADDON", "QUEST_LOG_UPDATE", "GROUP_ROSTER_UPDATE", "PLAYER_REGEN_ENABLED" }) do pcall(ev.RegisterEvent, ev, e) end
    local pending = false
    ev:SetScript("OnEvent", ns:Guard("Party quest progress", function(_, event, a, b, _, d)
        if event == "CHAT_MSG_ADDON" then
            if Secret(a) or Secret(b) or a ~= PREFIX or type(b) ~= "string" or b:sub(1, 2) ~= "PQ" then return end
            local from = Short(d)
            if not from or from == UnitName("player") or not InGroupSet()[from] then return end     -- (only your party)
            local kind, q, objs = ns.PQParse(b)
            if kind == "quest" then ns.PQHear(heardPQ, from, q, objs)
            elseif kind == "ask" and GetTime() - lastAnswer > 10 then lastAnswer = GetTime(); Share(true) end
            return
        end
        if event == "GROUP_ROSTER_UPDATE" then
            local now = Channel() ~= nil
            if now and not grouped and ns.db and ns.db.partyQuestShare and ns.GroupSend then
                lastSent = {}
                ns:After(3, function() if Channel() then ns.GroupSend("PQQ", Channel()); Share(true) end end)
            end
            grouped = now
            if not now then for k in pairs(heardPQ) do heardPQ[k] = nil end else ns.PQPrune(heardPQ, InGroupSet()) end
            return
        end
        if event == "PLAYER_REGEN_ENABLED" and #queue > 0 and not flushing then flushing = true; Pump(); return end
        if pending then return end                                            -- (the quest log sends many at once)
        pending = true
        ns:After(2, function() pending = false; pcall(Share) end)
    end))
end

------------------------------------------------------------------------------------------
-- The loot rules, when you join a group (idea 103): one line in your own chat window.
------------------------------------------------------------------------------------------
local LOOT_NAMES = { Freeforall = "LOOT_FREE_FOR_ALL", Roundrobin = "LOOT_ROUND_ROBIN", Masterlooter = "LOOT_MASTER_LOOTER",
    Group = "LOOT_GROUP_LOOT", Needbeforegreed = "LOOT_NEED_BEFORE_GREED", Personal = "LOOT_PERSONAL_LOOT",
    freeforall = "LOOT_FREE_FOR_ALL", roundrobin = "LOOT_ROUND_ROBIN", master = "LOOT_MASTER_LOOTER", group = "LOOT_GROUP_LOOT",
    needbeforegreed = "LOOT_NEED_BEFORE_GREED", personalloot = "LOOT_PERSONAL_LOOT" }
local LOOT_DEFAULT = { [0] = "Freeforall", [1] = "Roundrobin", [2] = "Masterlooter", [3] = "Group", [4] = "Needbeforegreed", [5] = "Personal" }
-- The method's name in the game's words (nil when unknown), and whether a threshold applies.
function ns.LootMethodName(method)
    if Secret(method) then return nil end
    local key = method
    if type(method) == "number" then
        key = nil
        local enum = Enum and Enum.LootMethod
        if type(enum) == "table" then for k, v in pairs(enum) do if v == method then key = k end end end
        key = key or LOOT_DEFAULT[method]
    end
    local global = type(key) == "string" and LOOT_NAMES[key]
    if not global then return nil end
    local text = Str(_G[global])
    return text or key, global ~= "LOOT_PERSONAL_LOOT" and global ~= "LOOT_FREE_FOR_ALL"
end
function ns.LootRulesLine(method, threshold)
    local name, usesThreshold = ns.LootMethodName(method)
    if not name then return nil end
    threshold = Num(threshold)
    if usesThreshold and threshold and threshold >= 0 and threshold <= 7 then
        local q = Str(_G["ITEM_QUALITY" .. threshold .. "_DESC"]) or tostring(threshold)
        local c = type(ITEM_QUALITY_COLORS) == "table" and ITEM_QUALITY_COLORS[threshold]
        local hex = type(c) == "table" and Str(c.hex)
        if hex and hex:find("^|c%x%x%x%x%x%x%x%x$") then q = hex .. q .. "|r" end
        return format(ns:Tr("Loot: %s, %s and better."), name, q)
    end
    return format(ns:Tr("Loot: %s."), name)
end
do
    local said
    local function Say()
        if not (ns.db and ns.db.lootRulesNote) then return end
        if not ns.Yes(IsInGroup and IsInGroup()) then said = nil; return end
        local method
        if C_PartyInfo and C_PartyInfo.GetLootMethod then local ok, m = pcall(C_PartyInfo.GetLootMethod); if ok then method = m end end
        local threshold
        if GetLootThreshold then local ok, t = pcall(GetLootThreshold); if ok then threshold = t end end
        local line = ns.LootRulesLine(method, threshold)
        if line and line ~= said then said = line; ns:PrintRaw(line) end
        return line
    end
    ns.lootRulesTest = { Say = Say, Forget = function() said = nil end }
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "GROUP_ROSTER_UPDATE", "PARTY_LOOT_METHOD_CHANGED", "PLAYER_ENTERING_WORLD" }) do pcall(ev.RegisterEvent, ev, e) end
    local queued = false
    ev:SetScript("OnEvent", ns:Guard("Loot rules", function()
        if queued then return end
        queued = true
        ns:After(1.5, function() queued = false; pcall(Say) end)
    end))
end

------------------------------------------------------------------------------------------
-- Spam to ignore (idea 106): lines that look like gold selling or adverts are noted, and
-- /fgui spam lists who sent them. You click twice to ignore someone; nothing is done for you.
------------------------------------------------------------------------------------------
ns.SPAM_SCORE = 3
function ns.SpamScore(text)
    if type(text) ~= "string" or Secret(text) then return 0 end
    local t = text:lower():gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|h.-|h", " ")
    local s = 0
    local function has(p) return t:find(p) ~= nil end
    if has("www%.") or has("https?://") or has("%w%s*[%.,]%s*c%s*o%s*m%f[%W]") or has("dot%s*com") then s = s + 2 end
    if has("gold") and (has("cheap") or has("sell") or has("price") or has("deliver") or has("stock")) then s = s + 2 end
    if has("%$%s*%d") or has("%d%s*%$") or has("%f[%a]usd%f[%A]") or has("%f[%a]eur%f[%A]") then s = s + 1 end
    if has("power%s*level") or (has("boost") and (has("gold") or has("price") or has("%$"))) then s = s + 1 end
    if has("discount") or has("coupon") or has("promo") or has("%d+%s*%%%s*off") then s = s + 1 end
    if has("instant%s+deliver") or has("fast%s+deliver") or has("safe%s+and%s+fast") or has("24/7") then s = s + 2 end
    if has("skype") or has("telegram") or has("whatsapp") or has("discord%.gg") then s = s + 1 end
    return s
end
local suspects, suspectOrder = {}, {}
ns.spamSuspects = suspects
-- Note a suspect (session only). Returns true the first time we see them.
function ns.SpamNote(name, text, now)
    if not ValidName(name) then return false end
    local e = suspects[name]
    if e then e.count = e.count + 1; e.at = now; return false end
    if #suspectOrder >= 50 then suspects[table.remove(suspectOrder, 1)] = nil end
    suspects[name] = { name = name, text = (Str(text) or ""):sub(1, 160), count = 1, at = now }
    suspectOrder[#suspectOrder + 1] = name
    return true
end
function ns.SpamForget(name)
    if name == nil then
        for k in pairs(suspects) do suspects[k] = nil end
        for i = #suspectOrder, 1, -1 do suspectOrder[i] = nil end
        return
    end
    suspects[name] = nil
    for i = #suspectOrder, 1, -1 do if suspectOrder[i] == name then table.remove(suspectOrder, i) end end
end
local function Ignored(name)
    if not (C_FriendList and C_FriendList.IsIgnored) then return false end
    local ok, v = pcall(C_FriendList.IsIgnored, name)
    return ok and ns.Yes(v)
end
function ns:SpamCommand(text)
    local word = ns.Trim(text or ""):lower()
    if word == "clear" then ns.SpamForget(); ns:Print("The spam list is empty again."); return end
    local lines = {}
    local function redraw() ns:SpamCommand("") end
    for i = #suspectOrder, 1, -1 do
        local e = suspects[suspectOrder[i]]
        if e then
            local who = e.name
            local line = ns.ConfirmLine(format(ns:Tr("Ignore %s"), who), format(ns:Tr("Click again to ignore %s"), who), function()
                if C_FriendList and C_FriendList.AddIgnore then pcall(C_FriendList.AddIgnore, who) end
                ns.SpamForget(who)
                ns:Print("Ignored %s.", who)
            end, redraw)
            local confirm = line.click
            line.click = function(button, at)
                if button == "RightButton" then ns.SpamForget(who); redraw() else confirm(button, at) end
            end
            line.right = "|cff9aa4b4" .. (e.count > 1 and format("x%d  ", e.count) or "") .. ns.Ago(Now() - (e.at or Now())) .. "|r"
            line.tip = { who, e.text }
            lines[#lines + 1] = line
        end
    end
    if #lines == 0 then
        lines[1] = { left = ns:Tr(ns.db.spamSuggest and "No spam seen this session." or "Spotting spam is off: switch on Suggest spammers to ignore (Chat and people › Chat).") }
    end
    return ns:ShowList("Spam", "Spam to ignore", lines, "Click twice to ignore that player. Right-click: not spam. Nothing is ignored unless you click.", 440, 320)
end
do
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "CHAT_MSG_WHISPER", "CHAT_MSG_CHANNEL", "CHAT_MSG_SAY", "CHAT_MSG_YELL" }) do pcall(ev.RegisterEvent, ev, e) end
    local lastTold, recent, kept = -120, {}, 0
    ev:SetScript("OnEvent", ns:Guard("Spam to ignore", function(_, _, message, sender, ...)
        if not (ns.db and ns.db.spamSuggest) then return end
        local text, who = Str(message), Str(sender)
        if not text or not who or #text < 12 then return end
        if Short(who) == UnitName("player") then return end
        local score = ns.SpamScore(text)
        local key = who .. "\1" .. text                                       -- (the same line again and again counts too)
        if not recent[key] then
            kept = kept + 1
            if kept > 300 then recent, kept = {}, 1 end                           -- (kept small)
        end
        recent[key] = (recent[key] or 0) + 1
        if recent[key] >= 3 then score = score + 1 end
        if score < ns.SPAM_SCORE then return end
        local guid = select(10, ...)
        if ns.IsKnownPerson and ns:IsKnownPerson(who, Str(guid)) then return end          -- (never a friend or guildmate)
        if InGroupSet()[Short(who) or ""] or Ignored(who) then return end
        if ns.SpamNote(who, text, Now()) and GetTime() - lastTold > 60 then
            lastTold = GetTime()
            ns:Print("%s's message looks like spam. /fgui spam to ignore them, if you agree.", who)
        end
    end))
end

------------------------------------------------------------------------------------------
-- The guild roster (idea 107) and your notes on friends and guildmates (104): name, level, class,
-- professions, where they are or when last seen, and your own note. Read live, never kept.
------------------------------------------------------------------------------------------
-- members: { name, level, class, className, zone, online, rank, hours (offline), profs = { } }
-- (15.5, idea 125) The filter's words: "online" or "offline", a level ("60") or a range ("50-60"), last seen
-- within days ("7d"), and any other word is looked for in the name, class, zone, rank, professions and note.
function ns.GuildRosterFilter(text)
    local spec = { words = {} }
    for w in ns.Trim(text or ""):lower():gmatch("%S+") do
        local lo, hi = w:match("^(%d+)%-(%d+)$")
        local days = w:match("^(%d+)d$")
        if w == "online" or w == ns:Tr("online"):lower() then spec.online = true
        elseif w == "offline" or w == ns:Tr("offline"):lower() then spec.online = false
        elseif lo then spec.lo, spec.hi = math.min(tonumber(lo), tonumber(hi)), math.max(tonumber(lo), tonumber(hi))
        elseif w:match("^%d+$") and tonumber(w) <= 100 then spec.lo, spec.hi = tonumber(w), tonumber(w)
        elseif days then spec.days = tonumber(days)
        else spec.words[#spec.words + 1] = w end
    end
    return spec
end
function ns.GuildRosterMatch(m, spec)
    if spec.online ~= nil and (m.online and true or false) ~= spec.online then return false end
    if spec.lo and not (m.level and m.level >= spec.lo and m.level <= spec.hi) then return false end
    if spec.days and not m.online and not (m.hours and m.hours <= spec.days * 24) then return false end
    if #spec.words > 0 then
        local hay = table.concat({ m.name or "", m.className or "", m.zone or "", m.rank or "", table.concat(m.profs or {}, " "), m.note or "" }, " "):lower()
        for _, w in ipairs(spec.words) do if not hay:find(w, 1, true) then return false end end
    end
    return true
end
function ns.GuildRosterLines(members, filter)
    local spec = ns.GuildRosterFilter(filter)
    local rows = {}
    for _, m in ipairs(members) do
        if ns.GuildRosterMatch(m, spec) then rows[#rows + 1] = m end
    end
    table.sort(rows, function(a, b)
        if (a.online and true or false) ~= (b.online and true or false) then return a.online and true or false end
        if not a.online and (a.hours or 0) ~= (b.hours or 0) then return (a.hours or 0) < (b.hours or 0) end
        if (a.level or 0) ~= (b.level or 0) then return (a.level or 0) > (b.level or 0) end
        return (a.name or "") < (b.name or "")
    end)
    local lines = {}
    for _, m in ipairs(rows) do
        local r, g, b = 1, 1, 1
        if m.class then local ok, cr, cg, cb = pcall(function() return ns:ClassRGB(m.class) end); if ok and type(cr) == "number" then r, g, b = cr, cg, cb end end
        local left = m.name .. "  |cff9aa4b4" .. tostring(m.level or "?") .. (m.className and (" " .. m.className) or "") .. "|r"
        if m.profs and #m.profs > 0 then left = left .. "  |cffd8c8a0" .. table.concat(m.profs, ", ") .. "|r" end
        if m.note then left = left .. "  |cffffd24d" .. m.note .. "|r" end
        local right = m.online and (ns:SignalHex("good") .. (m.zone or ns:Tr("online")) .. "|r")
            or ("|cff9aa4b4" .. (m.hours and ns.Ago(m.hours * 3600) or ns:Tr("offline")) .. "|r")
        lines[#lines + 1] = { left = left, right = right, color = { r, g, b }, name = m.name,
            tip = { m.name, m.rank or "", m.note and (ns:Tr("Note") .. ": " .. m.note) or "" } }
    end
    return lines, #rows
end
local function GuildProfessions()
    local out = {}
    if not (GetNumGuildTradeSkill and GetGuildTradeSkillInfo) then return out end
    local okN, n = pcall(GetNumGuildTradeSkill)
    local header
    for i = 1, math.min((okN and Num(n)) or 0, 2000) do
        local ok, _, _, _, headerName, _, _, _, playerName, _, _, _, _, skill = pcall(GetGuildTradeSkillInfo, i)
        if ok then
            if Str(headerName) then header = headerName
            elseif header and Str(playerName) then
                local list = out[playerName] or {}
                list[#list + 1] = header .. (Num(skill) and (" " .. skill) or "")
                out[playerName] = list
            end
        end
    end
    return out
end
function ns:ShowGuildRoster(filter)
    if not ns.Yes(IsInGuild and IsInGuild()) then return ns:ShowList("GuildRoster", "Guild", { { left = ns:Tr("You are not in a guild.") } }) end
    if C_GuildInfo and C_GuildInfo.GuildRoster then pcall(C_GuildInfo.GuildRoster) end
    local profs, members = GuildProfessions(), {}
    local okN, n = pcall(GetNumGuildMembers)
    for i = 1, math.min((okN and Num(n)) or 0, 1000) do
        local ok, name, rank, _, level, className, zone, _, _, online, _, class = pcall(GetGuildRosterInfo, i)
        name = ok and Str(name)
        if name then
            local short = name:gsub("%-.*$", "")
            local hours
            if not online and GetGuildRosterLastOnline then
                local okL, y, mo, d, h = pcall(GetGuildRosterLastOnline, i)
                if okL and (Num(y) or Num(mo) or Num(d) or Num(h)) then hours = (Num(y) or 0) * 8760 + (Num(mo) or 0) * 720 + (Num(d) or 0) * 24 + (Num(h) or 0) end
            end
            members[#members + 1] = { name = short, level = Num(level), class = Str(class), className = Str(className), zone = Str(zone),
                online = ns.Yes(online), rank = Str(rank), hours = hours, profs = profs[name] or profs[short],
                note = ns.PlayerNote and ns:PlayerNote(name) }
        end
    end
    local lines, shown = ns.GuildRosterLines(members, filter)
    for _, l in ipairs(lines) do
        local who = l.name
        l.click = function(button)
            if button == "RightButton" then if ns.InvitePlayer then ns.InvitePlayer(who) end
            elseif ChatFrameUtil and ChatFrameUtil.SendTell then pcall(ChatFrameUtil.SendTell, who) end
        end
    end
    if #lines == 0 then lines[1] = { left = ns:Tr(#members == 0 and "The guild list is on its way: try again in a moment." or "Nobody in the guild matches that.") } end
    local online = 0
    for _, m in ipairs(members) do if m.online then online = online + 1 end end
    local w = ns:ShowList("GuildRoster", "Guild", lines, format(ns:Tr("%d online of %d. Click a name to whisper, right-click to invite. Filter: /fgui guild online 50-60 7d alchemy."), online, #members), 560, 440, { rawNote = true })
    return w, shown
end

------------------------------------------------------------------------------------------
-- Guild events (idea 108): the game's calendar, the guild's and your own events, in our style.
------------------------------------------------------------------------------------------
ns.GUILD_EVENT_KINDS = { GUILD_EVENT = "guild", GUILD_ANNOUNCEMENT = "guild", PLAYER = "yours", COMMUNITY_EVENT = "community" }
-- events: { { title, kind, inDays, hour, minute } } -> lines, soonest first
function ns.GuildEventLines(events)
    table.sort(events, function(a, b)
        if a.inDays ~= b.inDays then return a.inDays < b.inDays end
        if (a.hour or 0) ~= (b.hour or 0) then return (a.hour or 0) < (b.hour or 0) end
        return (a.minute or 0) < (b.minute or 0)
    end)
    local lines = {}
    for _, e in ipairs(events) do
        local when = (e.inDays == 0) and ns:Tr("today") or format(ns:TrN(e.inDays, "in %d day", "in %d days"), e.inDays)
        if e.hour then when = when .. format("  %02d:%02d", e.hour, e.minute or 0) end
        lines[#lines + 1] = { left = (e.inDays == 0 and ns:SignalHex("good") or "|cffffffff") .. e.title .. "|r  |cff9aa4b4" .. ns:Tr(e.kind) .. "|r", right = when }
    end
    return lines
end
local function CalendarGuildEvents(days)
    local C = C_Calendar
    if type(C) ~= "table" or not (C.GetNumDayEvents and C.GetDayEvent) then return nil end
    local out = {}
    local today = C_DateAndTime and C_DateAndTime.GetCurrentCalendarTime and C_DateAndTime.GetCurrentCalendarTime()
    local d0 = (type(today) == "table" and Num(today.monthDay)) or (type(date) == "function" and tonumber(date("%d"))) or nil
    if not Num(d0) then return nil end          -- (15.0: no day of the month to count from: no calendar to read)
    local lengths = {}
    for m = 0, 2 do
        lengths[m] = 31
        if C.GetMonthInfo then local ok, info = pcall(C.GetMonthInfo, m); if ok and type(info) == "table" and Num(info.numDays) then lengths[m] = info.numDays end end
    end
    for k = 0, days do
        local day, offset = d0 + k, 0
        while offset < 2 and day > lengths[offset] do day, offset = day - lengths[offset], offset + 1 end
        local okN, n = pcall(C.GetNumDayEvents, offset, day)
        for i = 1, math.min((okN and Num(n)) or 0, 30) do
            local ok, e = pcall(C.GetDayEvent, offset, day, i)
            local kind = ok and type(e) == "table" and ns.GUILD_EVENT_KINDS[Str(e.calendarType) or ""]
            if kind and Str(e.title) then
                local st = type(e.startTime) == "table" and e.startTime or {}
                out[#out + 1] = { title = e.title, kind = kind, inDays = k, hour = Num(st.hour), minute = Num(st.minute) }
            end
        end
    end
    return out
end
ns.CalendarGuildEvents = CalendarGuildEvents                           -- (15.5) for the reminders at login (SocialSecG155.lua)
function ns:ShowGuildEvents()
    if C_Calendar and C_Calendar.OpenCalendar then pcall(C_Calendar.OpenCalendar) end
    local events = CalendarGuildEvents(30)
    local lines
    if not events then lines = { { left = ns:Tr("This game client does not tell add-ons about the calendar.") } }
    else
        lines = ns.GuildEventLines(events)
        if #lines == 0 then lines[1] = { left = ns:Tr("No guild or own events in the next 30 days.") } end
        for _, l in ipairs(lines) do l.click = function() if ToggleCalendar then pcall(ToggleCalendar) end end end
    end
    return ns:ShowList("GuildEvents", "Guild events", lines, "From the game's calendar. Click a line to open the calendar and sign up there.", 460, 340)
end

------------------------------------------------------------------------------------------
-- Whispers kept between sessions (idea 109): with Keep whispers on, the whisper window's
-- conversations are saved, per person, until you clear them (/fgui whispers clear [name]).
------------------------------------------------------------------------------------------
-- A saved store made safe: names and lines that are not what we wrote are dropped.
function ns.WhisperStoreClean(s)
    if type(s) ~= "table" or type(s.order) ~= "table" or type(s.by) ~= "table" then return nil end
    local order, by = {}, {}
    for _, name in ipairs(s.order) do
        local c = s.by[name]
        if ValidName(name) and type(c) == "table" and type(c.lines) == "table" and not by[name] and #order < 12 then
            local lines = {}
            for _, l in ipairs(c.lines) do
                if type(l) == "table" and type(l.text) == "string" and #l.text <= 512 then
                    lines[#lines + 1] = { text = l.text, mine = l.mine == true, at = tonumber(l.at) or 0 }
                end
            end
            while #lines > 100 do table.remove(lines, 1) end
            by[name] = { name = name, lines = lines, unread = 0 }
            order[#order + 1] = name
        end
    end
    s.order, s.by = order, by
    return s
end
function ns.WhisperKeepSync()
    if type(ns.root) ~= "table" or type(ns.db) ~= "table" or type(ns.whispers) ~= "table" then return end
    if not ns.db.whisperKeep then
        if ns.root.whisperHistory ~= nil then ns.root.whisperHistory = nil end      -- (switched off: forgotten at logout)
        return
    end
    local saved = ns.root.whisperHistory
    if saved == ns.whispers then return end
    saved = ns.WhisperStoreClean(saved)
    if saved and ns.WhisperAdd then
        local session = ns.whispers                                          -- (this session's on top of the saved ones)
        for i = #session.order, 1, -1 do
            local name = session.order[i]
            for _, l in ipairs(session.by[name] and session.by[name].lines or {}) do ns.WhisperAdd(saved, name, l.text, l.mine, l.at) end
            if saved.by[name] then saved.by[name].unread = 0 end
        end
        ns.whispers = saved
    end
    ns.root.whisperHistory = ns.whispers
end
function ns:WhispersCommand(text)
    pcall(ns.WhisperKeepSync)
    local word, rest = ns.Trim(text or ""):match("^(%S*)%s*(.-)$")
    local store = ns.whispers
    if word:lower() == "clear" then
        if rest ~= "" then
            local found
            for name in pairs(store.by) do if name:lower() == rest:lower() or name:gsub("%-.*$", ""):lower() == rest:lower() then found = name end end
            if not found then ns:Print("No whispers with %s.", rest); return end
            store.by[found] = nil
            for i = #store.order, 1, -1 do if store.order[i] == found then table.remove(store.order, i) end end
            ns:Print("Whispers with %s cleared.", found)
        else
            for k in pairs(store.by) do store.by[k] = nil end
            for i = #store.order, 1, -1 do store.order[i] = nil end
            ns:Print("All whispers cleared.")
        end
        local w = _G.FantasyGlassUIWhispers
        if w and ns.Yes(w:IsShown()) then ns:ShowWhispers() end
        return
    end
    local name
    if word ~= "" then
        for n in pairs(store.by) do if n:lower() == word:lower() or n:gsub("%-.*$", ""):lower() == word:lower() then name = n end end
    end
    return ns:ShowWhispers(name)
end
do
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_LOGOUT", "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Keep whispers", function(_, event)
        if event == "PLAYER_LOGIN" then ns:After(2, function() pcall(ns.WhisperKeepSync) end) else pcall(ns.WhisperKeepSync) end
    end))
end

------------------------------------------------------------------------------------------
-- Chat tab presets (idea 110): /fgui chattabs questing | raiding | trading.
------------------------------------------------------------------------------------------
local LOOT_TAB = { name = "Loot", groups = { "LOOT", "MONEY", "CURRENCY", "COMBAT_XP_GAIN", "COMBAT_FACTION_CHANGE", "SKILL", "TRADESKILLS" } }
local WHISPER_TAB = { name = "Whispers", groups = { "WHISPER", "BN_WHISPER" } }
ns.CHAT_TAB_PRESETS = {
    questing = { LOOT_TAB, { name = "NPCs", groups = { "MONSTER_SAY", "MONSTER_YELL", "MONSTER_EMOTE", "MONSTER_WHISPER" } }, WHISPER_TAB },
    raiding = { { name = "Group", groups = { "PARTY", "PARTY_LEADER", "RAID", "RAID_LEADER", "RAID_WARNING", "INSTANCE_CHAT", "INSTANCE_CHAT_LEADER" } },
                { name = "Boss", groups = { "RAID_BOSS_EMOTE", "RAID_BOSS_WHISPER", "MONSTER_YELL" } }, LOOT_TAB },
    trading = { { name = "Trade", groups = { "TRADESKILLS" }, channels = { "trade" } }, LOOT_TAB, WHISPER_TAB },
}
-- The channels you have joined whose names hold one of these words (the game's own word for Trade too).
function ns.JoinedChannelsLike(words)
    local out = {}
    if type(GetChannelList) ~= "function" then return out end
    local want = {}
    for _, w in ipairs(words or {}) do
        want[#want + 1] = w:lower()
        if w == "trade" and Str(TRADE) then want[#want + 1] = TRADE:lower() end
    end
    local list = { pcall(GetChannelList) }
    if not table.remove(list, 1) then return out end
    for i = 2, #list, 3 do
        local name = Str(list[i])
        if name then
            for _, w in ipairs(want) do if name:lower():find(w, 1, true) then out[#out + 1] = name; break end end
        end
    end
    return out
end
function ns:ChatTabsCommand(text)
    local word = ns.Trim(text or ""):lower()
    if word == "" then return ns:SetupChatTabs() end
    local plans = ns.CHAT_TAB_PRESETS[word]
    if not plans then ns:Print("Chat tab presets: questing, raiding or trading. Alone: a Loot and a Whispers tab."); return 0 end
    return ns:SetupChatTabs(plans)
end

------------------------------------------------------------------------------------------
-- Notes on players you face (idea 115): your note on an enemy player shows once a session when
-- you target them (the note itself is /fgui note, with them targeted).
------------------------------------------------------------------------------------------
do
    local told = {}
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "PLAYER_TARGET_CHANGED")
    ev:SetScript("OnEvent", ns:Guard("PvP notes", function()
        if not (ns.db and ns.db.playerNotes and ns.PlayerNote) then return end
        if not (ns.Yes(UnitExists("target")) and ns.Yes(UnitIsPlayer("target")) and ns.Yes(UnitCanAttack("player", "target"))) then return end
        local name, realm = UnitName("target")
        name, realm = Str(name), Str(realm)
        if not name then return end
        if realm and realm ~= "" then name = name .. "-" .. realm end
        local note = ns:PlayerNote(name)
        if note and not told[name] then told[name] = true; ns:Print("Note on %s: %s", name, note) end
    end))
end

------------------------------------------------------------------------------------------
-- Group finder tags (idea 117): click tags on and off, then copy the line into the group finder.
------------------------------------------------------------------------------------------
ns.LFG_TAGS = { "LFG", "LFM", "Need tank", "Need healer", "Need DPS", "Tank", "Healer", "DPS", "Quests", "Dungeon", "Elites",
    "Relaxed", "Fast run", "New players welcome", "Learning the fights" }
local chosenTags = {}
ns.lfgChosen = chosenTags
-- The line to copy: the chosen tags in order, then level and place when asked for.
function ns.LfgTagLine(tags, chosen, level, zone)
    local bits = {}
    for _, t in ipairs(tags) do if chosen[t] then bits[#bits + 1] = ns:Tr(t) end end
    if chosen["@level"] and level then bits[#bits + 1] = format(ns:Tr("level %d"), level) end
    if chosen["@zone"] and zone then bits[#bits + 1] = zone end
    return table.concat(bits, ", ")
end
-- (15.5) The roles a party still lacks among those chosen (pure): roles = { "TANK" | "HEALER" | "DAMAGER" | "NONE" }.
-- Returns the tags to suggest ("Need tank", "Need healer"); none for a group of one or a full party.
function ns.LfgRoleHint155(roles)
    local out = {}
    if type(roles) ~= "table" or #roles < 2 or #roles >= 5 then return out end
    local have = {}
    for _, r in ipairs(roles) do have[r] = true end
    if not have.TANK then out[#out + 1] = "Need tank" end
    if not have.HEALER then out[#out + 1] = "Need healer" end
    return out
end
local function PartyRoles()
    local roles = {}
    if not ns.Yes(IsInGroup and IsInGroup()) or ns.Yes(IsInRaid and IsInRaid()) then return roles end
    for _, u in ipairs({ "player", "party1", "party2", "party3", "party4" }) do
        local okE, exists = pcall(UnitExists, u)
        if okE and ns.Is(exists, true) then
            local ok, r = pcall(UnitGroupRolesAssigned, u)
            roles[#roles + 1] = (ok and Str(r)) or "NONE"
        end
    end
    return roles
end
function ns:LfgTagsCommand(text)
    local word, rest = ns.Trim(text or ""):match("^(%S*)%s*(.-)$")
    word = word:lower()
    if word == "add" or word == "remove" then
        if rest ~= "" then ns:ListCommand("lfgTagsOwn", rest, "Group finder tags") end
    elseif word == "clear" then
        for k in pairs(chosenTags) do chosenTags[k] = nil end
    end
    local tags = {}
    for _, t in ipairs(ns.LFG_TAGS) do tags[#tags + 1] = t end
    for _, t in ipairs(ns:SavedList("lfgTagsOwn")) do if type(t) == "string" then tags[#tags + 1] = t end end
    local level = UnitLevel and Num(UnitLevel("player"))
    local zone = GetRealZoneText and Str(GetRealZoneText())
    local line = ns.LfgTagLine(tags, chosenTags, level, zone)
    local function redraw() ns:LfgTagsCommand("") end
    local lines = {
        { left = ns:AccentHex() .. ns:Tr("Copy this line") .. "|r", right = line ~= "" and line or ("|cff9aa4b4" .. ns:Tr("(pick some tags)") .. "|r"), action = true,
          click = function() if line ~= "" then ns:ShowCopyBox(line, ns:Tr("Ctrl+C to copy, then paste it in the group finder.")) end end },
    }
    local function Tag(key, label)
        lines[#lines + 1] = { left = (chosenTags[key] and (ns:SignalHex("good") .. "[x]|r ") or "|cff9aa4b4[ ]|r ") .. label,
            click = function() chosenTags[key] = not chosenTags[key] or nil; redraw() end }
    end
    for _, need in ipairs(ns.LfgRoleHint155(PartyRoles())) do     -- (15.5) "no healer yet": one click ticks the tag
        local word = need == "Need tank" and "tank" or "healer"
        if not chosenTags[need] then
            lines[#lines + 1] = { left = ns:SignalHex("warn") .. format(ns:Tr("Your group has no %s yet"), ns:Tr(word)) .. "|r", right = "|cff9aa4b4" .. format(ns:Tr("click to add \"%s\""), ns:Tr(need)) .. "|r",
                click = function() chosenTags[need] = true; redraw() end }
        end
    end
    for _, t in ipairs(tags) do Tag(t, ns:Tr(t)) end
    if level then Tag("@level", format(ns:Tr("level %d"), level)) end
    if zone then Tag("@zone", zone) end
    return ns:ShowList("LfgTags", "Group finder tags", lines, "Click tags on and off, then Copy. /fgui lfgtags add <words> makes a tag of your own.", 420, 420), line
end
