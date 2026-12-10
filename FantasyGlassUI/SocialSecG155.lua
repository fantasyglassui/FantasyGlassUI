local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end
local PREFIX = "FGUI"

------------------------------------------------------------------------------------------
-- (15.5) Groups, guilds and people: your party's quest progress on the guide panel, a party check at a
-- ready check (who has the add-on, who is on your guide step), group loot notes from what each player
-- shares of their wishlist, the guild's message of the day kept as a history, a guild bank log you can
-- search, guild event reminders at login, your notes on the friends list, why you ignored someone, and
-- chat filters you write yourself.
-- Nothing here writes in chat. What goes to your party is a hidden FGUI add-on message, and only once
-- you switch that sharing on (partyStepShare, lootNoteShare: both off as they come). What other players
-- send is checked first and kept for the session only.
------------------------------------------------------------------------------------------

local function Str(v) return type(v) == "string" and not Secret(v) and v or nil end
local function Num(v) return type(v) == "number" and not Secret(v) and v or nil end
local function ValidInt(v, lo, hi) return type(v) == "number" and not Secret(v) and v >= lo and v <= hi and v == math.floor(v) end
local function ValidName(who) return type(who) == "string" and not Secret(who) and who ~= "" and #who <= 64 and not who:find("[%c|]") end
local function Short(name) return ns.GroupShortName and ns.GroupShortName(name) or (Str(name) and (name:gsub("%-.*$", ""))) end
local function Now() return (time and time()) or 0 end
local function Me() local n = UnitName and UnitName("player"); return Str(n) end
local function InGroupSet()
    local set = {}
    for _, m in ipairs(ns.GroupMembers and ns:GroupMembers() or {}) do local s = Short(m.name); if s then set[s] = true end end
    return set
end
-- A party (or an instance group), never a raid: the channel to use, or nil.
local function PartyChannel()
    if ns.Yes(IsInRaid and IsInRaid()) then return nil end
    local ch = ns.GroupChannel and ns.GroupChannel()
    return (ch == "PARTY" or ch == "INSTANCE_CHAT") and ch or nil
end
-- The guide step you are on: step, steps, at (nil when you follow no guide).
local function MyStep()
    local st = ns.GuideState and ns.GuideState()
    if type(st) ~= "table" then return nil end
    local guide = type(st.plan) == "table" and st.plan or (ns.GuideGet and ns:GuideGet(st.name))
    local steps = type(guide) == "table" and guide.steps or nil
    local at = tonumber(st.at) or 1
    if type(steps) ~= "table" then return nil end
    return steps[at], steps, at
end
local function Redraw()
    if ns.GuideMarkDirty then ns.GuideMarkDirty() end
    if ns.GuideRedraw then pcall(ns.GuideRedraw, ns) end
end

------------------------------------------------------------------------------------------
-- 121. Your party's quest progress on the guide panel: under the step you are on, who else in the party
-- has its quest and what they still need ("Party: Kaelith 3/8 · Sylvae ready"). From the quest progress
-- party members share (SocialSecF15.lua); shown while you share yours (partyQuestShare).
------------------------------------------------------------------------------------------
-- store: heard[who][quest] = { { done, need } }  ->  the line, or nil when nobody else has the quest.
function ns.PartyQuestGuideLine(store, questID)
    if type(store) ~= "table" or not ValidInt(questID, 1, 9999999) then return nil end
    local names = {}
    for who, list in pairs(store) do if type(list) == "table" and list[questID] then names[#names + 1] = who end end
    if #names == 0 then return nil end
    table.sort(names)
    local bits = {}
    for _, who in ipairs(names) do
        local need = {}
        for _, o in ipairs(store[who][questID]) do
            if type(o) == "table" and (o.done or 0) < (o.need or 0) then need[#need + 1] = format("%d/%d", o.done, o.need) end
        end
        bits[#bits + 1] = who .. " " .. (#need == 0 and (ns:SignalHex("good") .. ns:Tr("ready") .. "|r") or table.concat(need, ", "))
        if #bits >= 4 then break end
    end
    return format(ns:Tr("Party: %s"), table.concat(bits, "  ·  "))
end
if ns.GuideRegisterLine then
    ns.GuideRegisterLine("partyQuest155", function(_, steps, at)
        if not (ns.db and ns.db.partyQuestShare) or type(steps) ~= "table" then return nil end
        local s = steps[tonumber(at) or 1]
        local q = type(s) == "table" and tonumber(s.quest) or nil
        if not q then return nil end
        local heard = ns.partyQuestHeard or {}
        local line = ns.PartyQuestGuideLine(heard, q)
        if not line and ns.PlannerServerId then
            local ok, sid = pcall(ns.PlannerServerId, q)
            if ok and tonumber(sid) and sid ~= q then line = ns.PartyQuestGuideLine(heard, sid) end
        end
        return line
    end)
end

------------------------------------------------------------------------------------------
-- 122. Party check at a ready check: who in your party has the add-on, and who is on your guide step.
-- With partyStepShare on, a ready check (or /fgui partycheck) asks the party once; those who share
-- answer with the step they are on. One line in your own chat window, the list in /fgui partycheck.
-- Messages: PSQ  "who is where?"     PS:<quest>:<kind>:<title>  "here" (quest and kind may be empty)
------------------------------------------------------------------------------------------
ns.PARTY_STEP_WAIT = 4
function ns.PartyStepEncode(step)
    if type(step) ~= "table" then return "PS:::" end
    local q = ValidInt(tonumber(step.quest), 1, 9999999) and tonumber(step.quest) or ""
    local kind = type(step.kind) == "string" and step.kind:match("^%l+$") and #step.kind <= 12 and step.kind or ""
    local title = (ns.RouteShareClean and (ns.RouteShareClean(step.title) or ns.RouteShareClean(step.text) or ns.RouteShareClean(step.dungeon))) or ""
    return "PS:" .. q .. ":" .. kind .. ":" .. title
end
-- "ask", or "step" and { quest, kind, title }, or nil when it is not one or fails the checks.
function ns.PartyStepParse(msg)
    if type(msg) ~= "string" or Secret(msg) or #msg > 200 then return nil end
    if msg == "PSQ" then return "ask" end
    local q, kind, title = msg:match("^PS:(%d*):(%l*):(.*)$")
    if not q or #q > 7 or #kind > 12 or #title > (ns.ROUTE_SHARE_TITLE or 60) or title:find("[|%c]") then return nil end
    q = tonumber(q)
    if q and q < 1 then return nil end
    return "step", { quest = q, kind = kind ~= "" and kind or nil, title = title ~= "" and title or nil }
end
-- Is a heard step the same as mine (the same quest and kind, or else the same title)?
function ns.PartyStepSame(mine, theirs)
    if type(mine) ~= "table" or type(theirs) ~= "table" then return false end
    if mine.quest and theirs.quest then return mine.quest == theirs.quest and (mine.kind == theirs.kind or not mine.kind or not theirs.kind) end
    return mine.title ~= nil and mine.title == theirs.title
end
-- members: { short names }   heard: { [name] = step }   mine: my step as parsed (or nil)
-- -> lines for the list, and the one-line summary.
function ns.PartyStepLines(members, heard, mine)
    local lines, same, other, silent, have = {}, {}, {}, {}, 0
    for _, who in ipairs(members) do
        local h = heard[who]
        if h then
            have = have + 1
            local where = h.title or (h.quest and format(ns:Tr("Quest %d"), h.quest)) or ns:Tr("no guide step")
            if ns.PartyStepSame(mine, h) then
                same[#same + 1] = who
                lines[#lines + 1] = { left = who, right = ns:SignalHex("good") .. ns:Tr("on your step") .. "|r" }
            else
                other[#other + 1] = who .. " (" .. where .. ")"
                lines[#lines + 1] = { left = who, right = where }
            end
        else
            silent[#silent + 1] = who
            lines[#lines + 1] = { left = who, right = "|cff9aa4b4" .. ns:Tr("no answer: no add-on, or not sharing") .. "|r" }
        end
    end
    local parts = { format(ns:Tr("%d of %d use the add-on"), have, #members) }
    if #same > 0 then parts[#parts + 1] = ns:Tr("on your step:") .. " " .. table.concat(same, ", ") end
    if #other > 0 then parts[#parts + 1] = ns:Tr("elsewhere:") .. " " .. table.concat(other, ", ") end
    if #silent > 0 then parts[#parts + 1] = ns:Tr("no answer:") .. " " .. table.concat(silent, ", ") end
    return lines, table.concat(parts, "; ")
end
do
    local heard, asking, lastAnswer, lastAsk = {}, false, -60, -60
    ns.partyStepHeard = heard
    local function Members()
        local list = {}
        for name in pairs(InGroupSet()) do list[#list + 1] = name end
        table.sort(list)
        return list
    end
    local function Mine()
        local step = MyStep()
        local _, info = ns.PartyStepParse(ns.PartyStepEncode(step))
        return info
    end
    local function Answer()
        local ch = PartyChannel()
        if not (ch and ns.db and ns.db.partyStepShare and ns.GroupSend) or InCombatLockdown() then return false end
        lastAnswer = GetTime()
        return ns.GroupSend(ns.PartyStepEncode((MyStep())), ch)
    end
    function ns:ShowPartyCheck()
        local lines, summary = ns.PartyStepLines(Members(), heard, Mine())
        if #lines == 0 then lines[1] = { left = ns:Tr("You are not in a party.") } end
        if not (ns.db and ns.db.partyStepShare) then
            lines[#lines + 1] = { left = ns:Tr("Asking needs Party check: share my guide step (Chat and people › People)."), tone = "dim" }
        end
        return ns:ShowList("PartyCheck", "Party check", lines, "Party members with Fantasy Glass UI who share their guide step. Nothing is said in chat.", 420, 260), summary
    end
    -- Ask the party; the line comes a few seconds later. False when it could not ask.
    function ns.PartyCheckAsk(quiet)
        local ch = PartyChannel()
        if not (ns.db and ns.db.partyStepShare) then
            if not quiet then ns:Print("Switch on Party check: share my guide step first: asking your party sends a hidden add-on message.") end
            return false
        end
        if not ch or not ns.GroupSend then if not quiet then ns:Print("You are not in a party.") end; return false end
        if asking or GetTime() - lastAsk < 5 or InCombatLockdown() then return false end
        for k in pairs(heard) do heard[k] = nil end
        asking, lastAsk = true, GetTime()
        ns.GroupSend("PSQ", ch)
        Answer()
        ns:After(ns.PARTY_STEP_WAIT, function()
            asking = false
            local _, summary = ns.PartyStepLines(Members(), heard, Mine())
            ns:Print("Party check: %s.", summary)
            local w = _G.FantasyGlassUIListPartyCheck
            if w and ns.Yes(w:IsShown()) then ns:ShowPartyCheck() end
        end)
        return true
    end
    function ns:PartyCheckCommand()
        ns.PartyCheckAsk()
        return ns:ShowPartyCheck()
    end
    ns.partyStepTest = { Answer = Answer, heard = heard, Reset = function() asking, lastAsk, lastAnswer = false, -60, -60 end }
    local ev = CreateFrame("Frame")
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX) end
    for _, e in ipairs({ "CHAT_MSG_ADDON", "READY_CHECK", "GROUP_ROSTER_UPDATE" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Party check", function(_, event, a, b, _, d)
        if event == "READY_CHECK" then
            if ns.db and ns.db.partyStepShare and PartyChannel() then ns.PartyCheckAsk(true) end
            return
        end
        if event == "GROUP_ROSTER_UPDATE" then
            local set = InGroupSet()
            for who in pairs(heard) do if not set[who] then heard[who] = nil end end
            return
        end
        if Secret(a) or Secret(b) or a ~= PREFIX or type(b) ~= "string" or b:sub(1, 2) ~= "PS" then return end
        local from = Short(d)
        if not ValidName(from) or from == Me() or not InGroupSet()[from] then return end
        local kind, info = ns.PartyStepParse(b)
        if kind == "ask" then
            if GetTime() - lastAnswer > 5 then Answer() end
        elseif kind == "step" then
            heard[from] = info
        end
    end))
end

------------------------------------------------------------------------------------------
-- 123. Group loot notes: with lootNoteShare on, your wishlist (the loot browser's stars) goes to your
-- group when you join it, and you hear theirs. A drop that is on someone's list says so in the "Whose
-- upgrade" panel and in one line in your own chat window; /fgui lootnotes lists who wants what.
-- Messages: LNQ  "tell me yours"      LN:<item>,<item>,...  (at most 30; empty: nothing wanted)
------------------------------------------------------------------------------------------
ns.LOOT_NOTE_MAX = 30
function ns.LootNoteEncode(ids)
    local out = {}
    for _, id in ipairs(ids or {}) do
        if ValidInt(id, 1, 9999999) and #out < ns.LOOT_NOTE_MAX then out[#out + 1] = tostring(id) end
    end
    return "LN:" .. table.concat(out, ",")
end
function ns.LootNoteParse(msg)
    if type(msg) ~= "string" or Secret(msg) or #msg > 255 then return nil end
    if msg == "LNQ" then return "ask" end
    local rest = msg:match("^LN:([%d,]*)$")
    if not rest then return nil end
    local ids = {}
    if rest ~= "" then
        if rest:sub(1, 1) == "," or rest:sub(-1) == "," or rest:find(",,", 1, true) then return nil end
        for part in rest:gmatch("[^,]+") do
            local id = tonumber(part)
            if #part > 7 or not ValidInt(id, 1, 9999999) then return nil end
            ids[#ids + 1] = id
            if #ids > ns.LOOT_NOTE_MAX then return nil end
        end
    end
    return "list", ids
end
-- store[who] = { [item] = true }
function ns.LootNoteHear(store, who, ids)
    if not ValidName(who) or type(ids) ~= "table" then return false end
    local set = {}
    for _, id in ipairs(ids) do set[id] = true end
    store[who] = next(set) and set or nil
    return true
end
-- Who has this item on their list, by name.
function ns.LootNoteWho(store, id)
    local out = {}
    for who, set in pairs(store or {}) do if type(set) == "table" and set[id] then out[#out + 1] = who end end
    table.sort(out)
    return out
end
-- My wishlist's items, lowest first (at most 30).
function ns.LootNoteMine()
    local ids = {}
    local wish = type(ns.root) == "table" and type(ns.root.lootWish) == "table" and ns.root.lootWish or {}
    for id in pairs(wish) do if ValidInt(id, 1, 9999999) then ids[#ids + 1] = id end end
    table.sort(ids)
    while #ids > ns.LOOT_NOTE_MAX do table.remove(ids) end
    return ids
end
local lootNotes = {}
ns.lootNotesHeard = lootNotes
-- For GroupLoot.lua's panel: "wishlist: Bob, Ann", or nil.
function ns.LootNoteText(id)
    if not (ns.db and ns.db.lootNoteShare) then return nil end
    local who = ns.LootNoteWho(lootNotes, id)
    if #who == 0 then return nil end
    return format(ns:Tr("on the wishlist of %s"), table.concat(who, ", "))
end
do
    local lastSent, grouped = -60, false
    local function Send(ask)
        local ch = ns.GroupChannel and ns.GroupChannel()
        if not (ch and ns.db and ns.db.lootNoteShare and ns.GroupSend) or InCombatLockdown() then return false end
        if ask then ns.GroupSend("LNQ", ch) end
        lastSent = GetTime()
        return ns.GroupSend(ns.LootNoteEncode(ns.LootNoteMine()), ch)
    end
    local function ItemText(id)
        local link
        if C_Item and C_Item.GetItemInfo then local ok, _, l = pcall(C_Item.GetItemInfo, id); if ok then link = Str(l) end end
        return link or format(ns:Tr("item %d"), id)
    end
    function ns:ShowLootNotes()
        if ns.db and ns.db.lootNoteShare and GetTime() - lastSent > 10 then Send(true) end
        local lines = {}
        local set = InGroupSet()
        local names = {}
        for who in pairs(lootNotes) do if set[who] then names[#names + 1] = who end end
        table.sort(names)
        for _, who in ipairs(names) do
            lines[#lines + 1] = { left = ns:AccentHex() .. who .. "|r" }
            local ids = {}
            for id in pairs(lootNotes[who]) do ids[#ids + 1] = id end
            table.sort(ids)
            for _, id in ipairs(ids) do
                local link = ItemText(id)
                lines[#lines + 1] = { left = "   " .. link, link = link:find("|H", 1, true) and link or nil }
            end
        end
        if #lines == 0 then
            lines[1] = { left = ns:Tr(ns.db.lootNoteShare and "Nobody in your group has shared a wishlist yet." or "Group loot notes are off: switch on Share my wishlist with my group (Chat and people › People).") }
        end
        return ns:ShowList("LootNotes", "Group loot notes", lines, "What party members with Fantasy Glass UI chose to share: the items they starred in the loot browser. Nothing is said in chat.", 440, 340)
    end
    ns.lootNoteTest = { Send = Send }
    local ev = CreateFrame("Frame")
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX) end
    for _, e in ipairs({ "CHAT_MSG_ADDON", "GROUP_ROSTER_UPDATE", "START_LOOT_ROLL" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Group loot notes", function(_, event, a, b, _, d)
        if event == "GROUP_ROSTER_UPDATE" then
            local now = ns.GroupChannel and ns.GroupChannel() ~= nil
            if now and not grouped and ns.db and ns.db.lootNoteShare then ns:After(4, function() Send(true) end) end
            grouped = now and true or false
            local set = InGroupSet()
            for who in pairs(lootNotes) do if not now or not set[who] then lootNotes[who] = nil end end
            return
        end
        if not (ns.db and ns.db.lootNoteShare) then return end
        if event == "START_LOOT_ROLL" then
            if not GetLootRollItemLink then return end
            local ok, link = pcall(GetLootRollItemLink, a)
            link = ok and Str(link)
            local id = link and tonumber(link:match("item:(%d+)"))
            local who = id and ns.LootNoteWho(lootNotes, id) or {}
            if #who > 0 then ns:Print("%s is on the wishlist of %s.", link, table.concat(who, ", ")) end
            return
        end
        if Secret(a) or Secret(b) or a ~= PREFIX or type(b) ~= "string" or b:sub(1, 2) ~= "LN" then return end
        local from = Short(d)
        if not ValidName(from) or from == Me() or not InGroupSet()[from] then return end
        local kind, ids = ns.LootNoteParse(b)
        if kind == "ask" then
            if GetTime() - lastSent > 10 then Send(false) end
        elseif kind == "list" then
            ns.LootNoteHear(lootNotes, from, ids)
        end
    end))
end

------------------------------------------------------------------------------------------
-- 124. The guild's message of the day, kept as a history on your computer (the last 25 for each guild):
-- /fgui motd. Read when you log in and when it changes; nothing is shown until you ask.
------------------------------------------------------------------------------------------
ns.MOTD_KEEP = 25
-- Keep a message (newest first); the same as the newest is not kept twice. True when kept.
function ns.MotdKeep(list, text, at)
    if type(list) ~= "table" or type(text) ~= "string" or Secret(text) then return false end
    text = ns.Trim(text)
    if text == "" or #text > 512 then return false end
    local newest = list[1]
    if type(newest) == "table" and newest.text == text then return false end
    table.insert(list, 1, { text = text, at = tonumber(at) or 0 })
    while #list > ns.MOTD_KEEP do table.remove(list) end
    return true
end
local function GuildName()
    if not GetGuildInfo then return nil end
    local ok, name = pcall(GetGuildInfo, "player")
    name = ok and Str(name)
    return (name and name ~= "") and name or nil
end
local function MotdList(guild, create)
    if type(ns.root) ~= "table" or not guild then return nil end
    if type(ns.root.motdHistory) ~= "table" then
        if not create then return nil end
        ns.root.motdHistory = {}
    end
    local list = ns.root.motdHistory[guild]
    if type(list) ~= "table" then
        if not create then return nil end
        list = {}
        ns.root.motdHistory[guild] = list
    end
    for i = #list, 1, -1 do                                       -- (saved data checked before use)
        local e = list[i]
        if type(e) ~= "table" or type(e.text) ~= "string" then table.remove(list, i) end
    end
    return list
end
function ns:ShowMotdHistory()
    local guild = GuildName()
    if not guild then return ns:ShowList("MotdHistory", "Message of the day", { { left = ns:Tr("You are not in a guild.") } }) end
    local lines = {}
    for _, e in ipairs(MotdList(guild) or {}) do
        local when = (date and tonumber(e.at) and e.at > 0) and date("%Y-%m-%d %H:%M", e.at) or "?"
        local text = e.text
        lines[#lines + 1] = { left = text, right = "|cff9aa4b4" .. when .. "|r", tip = { when, text },
            click = function() ns:ShowCopyBox(text, ns:Tr("Ctrl+C to copy.")) end }
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("No message of the day kept yet: it is kept from your next login.") } end
    return ns:ShowList("MotdHistory", "Message of the day", lines, format(ns:Tr("%s: the messages of the day, newest first. Kept on your computer only. Click one to copy it."), guild), 520, 340, { rawNote = true })
end
do
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "GUILD_MOTD", "PLAYER_ENTERING_WORLD" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Guild message history", function(_, event, text)
        local function Keep(t)
            local guild = GuildName()
            if guild and Str(t) and t ~= "" then ns.MotdKeep(MotdList(guild, true), t, Now()) end
        end
        if event == "GUILD_MOTD" then Keep(text); return end
        ns:After(10, function()
            if C_GuildInfo and C_GuildInfo.GetMOTD then local ok, m = pcall(C_GuildInfo.GetMOTD); if ok then Keep(m) end end
        end)
    end))
end

------------------------------------------------------------------------------------------
-- 126. The guild bank log with search: /fgui gblog [words]. With the guild bank open, the log of each
-- tab and the gold log are read from the game (as its own Log tab does) and listed, newest first;
-- words narrow it to a name, an item, a tab or what was done. Kept for this session only.
------------------------------------------------------------------------------------------
ns.GB_LOG_WORDS = { deposit = "put in", withdraw = "took out", move = "moved", repair = "repairs", buyTab = "bought a tab",
    depositSummary = "put in" }
-- Hours ago from the game's "years, months, days, hours ago".
function ns.GBLogHours(y, mo, d, h)
    return (Num(y) or 0) * 8760 + (Num(mo) or 0) * 720 + (Num(d) or 0) * 24 + (Num(h) or 0)
end
-- One entry as words: { kind, name, item (link or coins text), count, tab, hours }.
function ns.GBLogText(e)
    local did = ns:Tr(ns.GB_LOG_WORDS[e.kind or ""] or tostring(e.kind or "?"))
    local what = e.item or ""
    if (tonumber(e.count) or 0) > 1 then what = e.count .. " x " .. what end
    return (e.name or ns:Tr("Someone")) .. " " .. did .. " " .. what
end
-- Entries that hold every word (in the name, item, tab or what was done).
function ns.GBLogFilter(list, words)
    words = ns.Trim(words or ""):lower()
    if words == "" then return list end
    local out = {}
    for _, e in ipairs(list) do
        local item = tostring(e.item or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h", ""):gsub("|h", "")
        local hay = table.concat({ e.name or "", item, e.tab or "", ns:Tr(ns.GB_LOG_WORDS[e.kind or ""] or ""), e.kind or "" }, " "):lower()
        local all = true
        for w in words:gmatch("%S+") do if not hay:find(w, 1, true) then all = false; break end end
        if all then out[#out + 1] = e end
    end
    return out
end
do
    local bank = { open = false, entries = {}, read = nil, words = "" }
    ns.gbLog = bank
    local function Tabs()
        local n = GetNumGuildBankTabs and select(2, pcall(GetNumGuildBankTabs))
        return Num(n) or 0
    end
    local function MoneyTab() return (Num(_G.MAX_GUILDBANK_TABS) or 6) + 1 end
    local function Read()
        local out = {}
        for tab = 1, math.min(Tabs(), 12) do
            local tabName = GetGuildBankTabInfo and select(2, pcall(GetGuildBankTabInfo, tab))
            tabName = Str(tabName) or format(ns:Tr("Tab %d"), tab)
            local okN, n = pcall(GetNumGuildBankTransactions, tab)
            for i = 1, math.min((okN and Num(n)) or 0, 50) do
                local ok, kind, name, link, count, _, _, y, mo, d, h = pcall(GetGuildBankTransaction, tab, i)
                if ok and Str(kind) then
                    out[#out + 1] = { kind = kind, name = Str(name), item = Str(link), count = Num(count), tab = tabName, hours = ns.GBLogHours(y, mo, d, h) }
                end
            end
        end
        if GetNumGuildBankMoneyTransactions and GetGuildBankMoneyTransaction then
            local okN, n = pcall(GetNumGuildBankMoneyTransactions)
            for i = 1, math.min((okN and Num(n)) or 0, 50) do
                local ok, kind, name, amount, y, mo, d, h = pcall(GetGuildBankMoneyTransaction, i)
                if ok and Str(kind) then
                    out[#out + 1] = { kind = kind, name = Str(name), item = Num(amount) and ns:Coins(amount) or "", tab = ns:Tr("Gold"), hours = ns.GBLogHours(y, mo, d, h) }
                end
            end
        end
        table.sort(out, function(a, b) return (a.hours or 0) < (b.hours or 0) end)
        if #out > 0 then bank.entries, bank.read = out, Now() end
        return #out
    end
    local function Query()
        if not (bank.open and QueryGuildBankLog) then return false end
        for tab = 1, math.min(Tabs(), 12) do pcall(QueryGuildBankLog, tab) end
        pcall(QueryGuildBankLog, MoneyTab())
        return true
    end
    function ns:ShowGuildBankLog(words)
        if words ~= nil then bank.words = ns.Trim(words) end
        local list = ns.GBLogFilter(bank.entries, bank.words)
        local lines = {}
        for i = 1, math.min(#list, 300) do
            local e = list[i]
            lines[#lines + 1] = { left = ns.GBLogText(e), right = "|cff9aa4b4" .. (e.tab or "") .. "  " .. ns.Ago((e.hours or 0) * 3600) .. "|r",
                link = (type(e.item) == "string" and e.item:find("|Hitem", 1, true)) and e.item or nil }
        end
        if #lines == 0 then
            lines[1] = { left = ns:Tr(#bank.entries == 0 and (bank.open and "Reading the log..." or "Open the guild bank, then /fgui gblog.") or "Nothing in the log matches that.") }
        end
        local note = bank.words ~= "" and format(ns:Tr("Showing what matches \"%s\". /fgui gblog alone shows everything."), bank.words)
            or ns:Tr("Newest first. /fgui gblog <words> finds a name, an item, a tab or what was done.")
        if not bank.open and bank.read then note = note .. " " .. ns:Tr("From when the guild bank was last open.") end
        return ns:ShowList("GuildBankLog", "Guild bank log", lines, note, 560, 420, { rawNote = true }), #list
    end
    function ns:GuildBankLogCommand(words)
        if bank.open then Query(); Read() end
        return ns:ShowGuildBankLog(words or "")
    end
    ns.gbLogTest = { Read = Read }
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "GUILDBANKFRAME_OPENED", "GUILDBANKFRAME_CLOSED", "GUILDBANKLOG_UPDATE" }) do pcall(ev.RegisterEvent, ev, e) end
    local pending = false
    ev:SetScript("OnEvent", ns:Guard("Guild bank log", function(_, event)
        if event == "GUILDBANKFRAME_OPENED" then bank.open = true; return end
        if event == "GUILDBANKFRAME_CLOSED" then bank.open = false; return end
        if pending then return end
        pending = true
        ns:After(0.5, function()
            pending = false
            Read()
            local w = _G.FantasyGlassUIListGuildBankLog
            if w and ns.Yes(w:IsShown()) then ns:ShowGuildBankLog() end
        end)
    end))
end

------------------------------------------------------------------------------------------
-- 127. Guild event reminders at login (guildEventRemind, off as it comes): one line each in your own
-- chat window for the guild's and your own calendar events today and tomorrow (three at most).
------------------------------------------------------------------------------------------
-- events: { { title, kind, inDays, hour, minute } } -> lines (soonest first), today and tomorrow only.
function ns.GuildEventReminderLines(events)
    local soon = {}
    for _, e in ipairs(events or {}) do
        if type(e) == "table" and type(e.title) == "string" and tonumber(e.inDays) and e.inDays <= 1 then soon[#soon + 1] = e end
    end
    table.sort(soon, function(a, b)
        if a.inDays ~= b.inDays then return a.inDays < b.inDays end
        return (a.hour or 0) * 60 + (a.minute or 0) < (b.hour or 0) * 60 + (b.minute or 0)
    end)
    local out = {}
    for i = 1, math.min(#soon, 3) do
        local e = soon[i]
        local day = ns:Tr(e.inDays == 0 and "today" or "tomorrow")
        if e.hour then out[#out + 1] = format(ns:Tr("Guild event %s at %02d:%02d: %s"), day, e.hour, e.minute or 0, e.title)
        else out[#out + 1] = format(ns:Tr("Guild event %s: %s"), day, e.title) end
    end
    if #soon > 3 then out[#out + 1] = format(ns:Tr("%d more: /fgui guildevents"), #soon - 3) end
    return out
end
do
    local told = false
    local function Remind()
        if told or not (ns.db and ns.db.guildEventRemind) or not ns.CalendarGuildEvents then return end
        local events = ns.CalendarGuildEvents(1)
        if not events then return end
        told = true
        for _, line in ipairs(ns.GuildEventReminderLines(events)) do ns:PrintRaw(line) end
    end
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_LOGIN", "CALENDAR_UPDATE_EVENT_LIST" }) do pcall(ev.RegisterEvent, ev, e) end
    local asked = false
    ev:SetScript("OnEvent", ns:Guard("Guild event reminders", function(_, event)
        if not (ns.db and ns.db.guildEventRemind) or told then return end
        if event == "PLAYER_LOGIN" then
            ns:After(12, function()
                asked = true
                if C_Calendar and C_Calendar.OpenCalendar then pcall(C_Calendar.OpenCalendar) end
                ns:After(4, function() pcall(Remind) end)              -- (in case the list came already)
            end)
        elseif asked then
            ns:After(1, function() pcall(Remind) end)
        end
    end))
end

------------------------------------------------------------------------------------------
-- 128. Your notes on the friends list: a friend you wrote a note on (/fgui note) shows it after their
-- zone or last-seen line. With Notes on players (playerNotes).
------------------------------------------------------------------------------------------
function ns.FriendInfoWithNote(text, note)
    if type(note) ~= "string" or note == "" then return text end
    if #note > 40 then note = note:sub(1, 38):gsub("[\128-\191]*$", ""):gsub("[\192-\255]$", "") .. "..." end
    local base = (type(text) == "string" and not Secret(text)) and text or ""
    if base:find(note, 1, true) then return base end                -- (drawn once already)
    return (base ~= "" and (base .. "  ") or "") .. "|cffffd24d" .. note .. "|r"
end
do
    local hooked = false
    local function Hook()
        if hooked or type(_G.FriendsFrame_UpdateFriendButton) ~= "function" or not (C_FriendList and C_FriendList.GetFriendInfoByIndex) then return end
        hooked = true
        ns:SecureHook("Friend notes", nil, "FriendsFrame_UpdateFriendButton", ns:Guard("Friend notes", function(button)
            if not (ns.db and ns.db.playerNotes ~= false) or type(button) ~= "table" or rawget(button, "buttonType") ~= _G.FRIENDS_BUTTON_TYPE_WOW then return end
            local id = rawget(button, "id")
            if type(id) ~= "number" then return end
            local ok, info = pcall(C_FriendList.GetFriendInfoByIndex, id)
            local name = ok and type(info) == "table" and Str(info.name)
            local note = name and ns:PlayerNote(name)
            local line = rawget(button, "info")
            if not note or type(line) ~= "table" or not line.SetText then return end
            local okT, cur = pcall(line.GetText, line)
            line:SetText(ns.FriendInfoWithNote(okT and cur or nil, note))
            ns.friendNotesShown = (ns.friendNotesShown or 0) + 1
        end))
    end
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "PLAYER_LOGIN")
    ev:SetScript("OnEvent", ns:Guard("Friend notes", function() Hook() end))
end

------------------------------------------------------------------------------------------
-- 129. Why you ignored someone: when you ignore a player, the add-on asks you (in one line) to note why,
-- and /fgui ignored lists your ignore list with the reasons. Ignoring from /fgui spam notes the line.
-- Kept on your computer (root.ignoreNotes), forgotten when you take them off the list.
------------------------------------------------------------------------------------------
function ns.IgnoreNoteSet(store, name, why, at)
    if type(store) ~= "table" or not ValidName(name) then return false end
    why = ns.Trim(type(why) == "string" and why or "")
    if #why > 120 then why = why:sub(1, 120) end
    local e = type(store[name]) == "table" and store[name] or {}
    e.why = why ~= "" and why or e.why
    e.at = e.at or tonumber(at) or 0
    store[name] = e
    return true
end
-- names: the ignore list -> lines with your reason and when, in the list's order.
function ns.IgnoreLines(names, store, now)
    local lines = {}
    for _, name in ipairs(names) do
        local e = type(store) == "table" and type(store[name]) == "table" and store[name] or nil
        local right = (e and e.why) and ("|cffffd24d" .. e.why .. "|r") or ("|cff9aa4b4" .. ns:Tr("no reason noted") .. "|r")
        if e and tonumber(e.at) and e.at > 0 then right = right .. "  |cff9aa4b4" .. ns.Ago((tonumber(now) or 0) - e.at) .. "|r" end
        lines[#lines + 1] = { left = name, right = right, name = name }
    end
    return lines
end
local function IgnoreStore()
    if type(ns.root) ~= "table" then return {} end
    if type(ns.root.ignoreNotes) ~= "table" then ns.root.ignoreNotes = {} end
    return ns.root.ignoreNotes
end
local function IgnoreNames()
    local out = {}
    if not (C_FriendList and C_FriendList.GetNumIgnores and C_FriendList.GetIgnoreName) then return out end
    local okN, n = pcall(C_FriendList.GetNumIgnores)
    for i = 1, math.min((okN and Num(n)) or 0, 100) do
        local ok, name = pcall(C_FriendList.GetIgnoreName, i)
        name = ok and Str(name)
        if name and name ~= "" then out[#out + 1] = name end
    end
    return out
end
function ns:IgnoredCommand(text)
    local name, why = ns.Trim(text or ""):match("^(%S*)%s*(.-)$")
    if name ~= "" then
        local found
        for _, n in ipairs(IgnoreNames()) do if n:lower() == name:lower() or n:gsub("%-.*$", ""):lower() == name:lower() then found = n end end
        found = found or name
        if why == "" then ns:Print("Give a reason too, such as /fgui ignored %s spams trade.", found); return false end
        ns.IgnoreNoteSet(IgnoreStore(), found, why, Now())
        ns:Print("Noted why you ignored %s: %s", found, why)
    end
    local lines = ns.IgnoreLines(IgnoreNames(), IgnoreStore(), Now())
    for _, l in ipairs(lines) do
        local who = l.name
        l.click = function() ns:ShowCopyBox("/fgui ignored " .. who .. " ", ns:Tr("Copy, add your reason and press Enter in chat.")) end
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("Your ignore list is empty.") } end
    return ns:ShowList("IgnoreNotes", "Ignore list", lines, "Why you ignored each player. /fgui ignored <name> <why> notes it. Kept on your computer only.", 460, 340)
end
do
    local function Added(name)
        name = Str(name)
        if not ValidName(name) then return end
        local store = IgnoreStore()
        local spam = ns.spamSuspects and ns.spamSuspects[name]
        local why = (type(spam) == "table" and Str(spam.text)) and (ns:Tr("Spam:") .. " " .. spam.text) or nil
        ns.IgnoreNoteSet(store, name, why, Now())
        if not store[name].why then ns:Print("You ignored %s. To note why: /fgui ignored %s <why>", name, name) end
    end
    local function Removed(name)
        name = Str(name)
        if name then IgnoreStore()[name] = nil end
    end
    ns.ignoreNoteTest = { Added = Added, Removed = Removed, Store = IgnoreStore }
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "PLAYER_LOGIN")
    ev:SetScript("OnEvent", ns:Guard("Ignore notes", function()
        if type(C_FriendList) ~= "table" then return end
        ns:SecureHook("Ignore notes", C_FriendList, "AddIgnore", function(n) pcall(Added, n) end)
        ns:SecureHook("Ignore notes", C_FriendList, "DelIgnore", function(n) if type(n) == "string" then pcall(Removed, n) end end)
    end))
end

------------------------------------------------------------------------------------------
-- 131. Chat filters you write (chatHide, off as it comes): lines holding a word you chose, or in a
-- channel you chose, are not shown. Your own lines and whispers are never hidden.
--   /fgui chathide <word>      /fgui chathide channel <name>      (the same again takes it off)
------------------------------------------------------------------------------------------
-- Should this line be hidden? `channel`: the channel's name for a channel line (else nil).
function ns.ChatHideCheck(msg, channel, words, channels)
    if type(msg) ~= "string" or Secret(msg) then return false end
    if type(channel) == "string" and not Secret(channel) and channel ~= "" then
        local c = channel:lower()
        for _, ch in ipairs(channels or {}) do
            if type(ch) == "string" and ch ~= "" and c:find(ch:lower(), 1, true) then return true, "channel" end
        end
    end
    local low = msg:lower()
    for _, w in ipairs(words or {}) do
        if type(w) == "string" and w ~= "" and low:find(w:lower(), 1, true) then return true, "word" end
    end
    return false
end
local HIDE_EVENTS = { "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_CHANNEL", "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER", "CHAT_MSG_PARTY",
    "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER", "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER", "CHAT_MSG_EMOTE" }
do
    local added, lastLine = false, nil
    local function Filter(_, event, msg, sender, _, chString, _, _, _, _, chBase, _, line)
        if not (ns.db and ns.db.chatHide) then return false end
        local me = Me()
        if type(sender) ~= "string" or (me and (sender == me or sender:sub(1, #me + 1) == me .. "-")) then return false end
        local channel = (event == "CHAT_MSG_CHANNEL") and (Str(chBase) or Str(chString)) or nil
        local hide = ns.ChatHideCheck(msg, channel, ns:SavedList("chatHideWords"), ns:SavedList("chatHideChannels"))
        if hide and line ~= lastLine then lastLine = line; ns.chatHidden = (ns.chatHidden or 0) + 1 end
        return hide and true or false
    end
    ns.ChatHideFilter = ns.SafeChatFilter and ns.SafeChatFilter("chatHide", Filter) or Filter
    local function Add()
        if added or type(ChatFrameUtil) ~= "table" or type(ChatFrameUtil.AddMessageEventFilter) ~= "function" then return end
        added = true
        for _, e in ipairs(HIDE_EVENTS) do pcall(ChatFrameUtil.AddMessageEventFilter, e, ns.ChatHideFilter) end
    end
    function ns:ChatHideCommand(text)
        local word, rest = ns.Trim(text or ""):match("^(%S*)%s*(.-)$")
        local low = word:lower()
        if low == "on" or low == "off" then
            ns.db.chatHide = (low == "on")
            ns:Print(ns.db.chatHide and "Chat filters you write are on." or "Chat filters you write are off.")
        elseif low == "channel" and rest ~= "" then
            local did = ns:ListCommand("chatHideChannels", rest, "Hidden channels")
            if did == "added" and not ns.db.chatHide then ns.db.chatHide = true; ns:Print("Chat filters you write are on.") end
        elseif word ~= "" then
            local did = ns:ListCommand("chatHideWords", ns.Trim(text), "Hidden words")
            if did == "added" and not ns.db.chatHide then ns.db.chatHide = true; ns:Print("Chat filters you write are on.") end
        end
        Add()
        local lines = {}
        local function redraw() ns:ChatHideCommand("") end
        lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr(ns.db.chatHide and "Chat filters: on" or "Chat filters: off") .. "|r", action = true,
            right = format(ns:Tr("%d lines hidden"), ns.chatHidden or 0),
            click = function() ns.db.chatHide = not ns.db.chatHide; redraw() end }
        for _, w in ipairs(ns:SavedList("chatHideWords")) do
            local word2 = w
            lines[#lines + 1] = { left = format(ns:Tr("Word: %s"), w), right = "|cff9aa4b4" .. ns:Tr("click to take it off") .. "|r",
                click = function() ns:ListCommand("chatHideWords", word2, "Hidden words"); redraw() end }
        end
        for _, c in ipairs(ns:SavedList("chatHideChannels")) do
            local ch = c
            lines[#lines + 1] = { left = format(ns:Tr("Channel: %s"), c), right = "|cff9aa4b4" .. ns:Tr("click to take it off") .. "|r",
                click = function() ns:ListCommand("chatHideChannels", ch, "Hidden channels"); redraw() end }
        end
        if #lines == 1 then lines[2] = { left = ns:Tr("No words or channels yet."), tone = "dim" } end
        return ns:ShowList("ChatHide", "Chat filters", lines, "/fgui chathide <word> hides lines with that word; /fgui chathide channel <name> hides a channel. Your own lines and whispers always show.", 440, 320)
    end
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "PLAYER_LOGIN")
    ev:SetScript("OnEvent", ns:Guard("Chat filters", function() Add() end))
end
