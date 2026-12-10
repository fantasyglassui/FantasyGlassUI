local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (15.5) PvP and party leading: the battleground's score on the battleground panel in the Starcut look,
-- a weekly honor goal, battleground call-outs you prepare and paste yourself, duel results by class, a
-- log of your recent PvP fights, and marking help for group leaders (what each marker means, a plan to
-- copy). All read from what the game shows; nothing is sent or said for you.
------------------------------------------------------------------------------------------

local function Str(v) return type(v) == "string" and not Secret(v) and v or nil end
local function Num(v) return type(v) == "number" and not Secret(v) and v or nil end
local function Now() return (time and time()) or 0 end
local function InstanceKind()
    if not IsInInstance then return nil end
    local ok, inside, kind = pcall(IsInInstance)
    if not ok or Secret(inside) or Secret(kind) then return nil end
    return inside and kind or "none"
end
-- A per-character record in the account's saved data: root[key][character], made when missing.
local function CharRecord(key, check)
    if type(ns.root) ~= "table" then return {} end
    if type(ns.root[key]) ~= "table" then ns.root[key] = {} end
    local me = ns:CharKey()
    local r = ns.root[key][me]
    if type(r) ~= "table" or (check and not check(r)) then r = {}; ns.root[key][me] = r end
    return r
end

------------------------------------------------------------------------------------------
-- 134. The battleground's score on the battleground panel (bgScore, with the panel): each side's
-- honorable kills and deaths as two Starcut bars, and your own line with your place in your team.
------------------------------------------------------------------------------------------
-- scores: { { name, faction (0 Horde, 1 Alliance), killingBlows, honorableKills, deaths, honorGained } }
-- -> { sides = { [0] = { players, kb, hk, deaths }, [1] = ... }, me = { kb, hk, deaths, honor, place, of } or nil }
function ns.BGScoreSummary(scores, me)
    local sides = { [0] = { players = 0, kb = 0, hk = 0, deaths = 0 }, [1] = { players = 0, kb = 0, hk = 0, deaths = 0 } }
    local mine, team = nil, {}
    for _, s in ipairs(scores or {}) do
        local side = type(s) == "table" and sides[s.faction]
        if side then
            side.players = side.players + 1
            side.kb = side.kb + (tonumber(s.killingBlows) or 0)
            side.hk = side.hk + (tonumber(s.honorableKills) or 0)
            side.deaths = side.deaths + (tonumber(s.deaths) or 0)
            if me and s.name and (s.name == me or s.name:gsub("%-.*$", "") == me) then mine = s end
        end
    end
    local out = { sides = sides }
    if mine then
        for _, s in ipairs(scores) do if type(s) == "table" and s.faction == mine.faction then team[#team + 1] = tonumber(s.honorableKills) or 0 end end
        local place = 1
        for _, hk in ipairs(team) do if hk > (tonumber(mine.honorableKills) or 0) then place = place + 1 end end
        out.me = { kb = tonumber(mine.killingBlows) or 0, hk = tonumber(mine.honorableKills) or 0, deaths = tonumber(mine.deaths) or 0,
            honor = tonumber(mine.honorGained) or 0, place = place, of = #team }
    end
    return out
end
local function ReadScores()
    local out = {}
    if not (GetNumBattlefieldScores and C_PvP and C_PvP.GetScoreInfo) then return out end
    local okN, n = pcall(GetNumBattlefieldScores)
    for i = 1, math.min((okN and Num(n)) or 0, 80) do
        local ok, s = pcall(C_PvP.GetScoreInfo, i)
        if ok and type(s) == "table" then
            out[#out + 1] = { name = Str(s.name), faction = Num(s.faction), killingBlows = Num(s.killingBlows), honorableKills = Num(s.honorableKills),
                deaths = Num(s.deaths), honorGained = Num(s.honorGained) }
        end
    end
    return out
end
local SIDE_RGB = { [1] = { 0.25, 0.5, 1 }, [0] = { 0.9, 0.2, 0.2 } }
-- Called by the battleground panel's Draw (PvPSecF15.lua) under its rows; `top` is where to start. Returns the height used.
function ns.BGScoreDraw(f, top)
    if type(f) ~= "table" then return 0 end
    local want = ns.db and ns.db.bgScore and (InstanceKind() == "pvp" or ns.previewing)
    local bars = rawget(f, "scoreBars")
    if not want then
        if bars then for _, b in ipairs(bars) do b:Hide() end; f.scoreMe:Hide() end
        return 0
    end
    if not bars then
        bars = {}
        for i = 1, 2 do
            local bar = CreateFrame("StatusBar", nil, f)
            bar:SetStatusBarTexture(ns.BAR or ns.FLAT)
            bar:SetHeight(14)
            bar.bg = bar:CreateTexture(nil, "BACKGROUND")
            bar.bg:SetAllPoints()
            bar.bg:SetTexture(ns.FLAT)
            ns:Paint(bar.bg, "SetVertexColor", "trough", 0.9)
            bar.label = ns:NewText(bar, 10, "LEFT")
            bar.label:SetPoint("LEFT", 5, 0)
            bar.value = ns:NewText(bar, 10, "RIGHT")
            bar.value:SetPoint("RIGHT", -5, 0)
            ns:StarcutStyleBar(bar, true)
            bars[i] = bar
        end
        f.scoreBars = bars
        f.scoreMe = ns:NewText(f, 10, "LEFT")
    end
    local sum = ns.BGScoreSummary(ReadScores(), UnitName and Str(UnitName("player")))
    if ns.previewing and sum.sides[0].players + sum.sides[1].players == 0 then
        sum = { sides = { [1] = { players = 15, kb = 31, hk = 212, deaths = 40 }, [0] = { players = 15, kb = 40, hk = 260, deaths = 31 } },
            me = { kb = 3, hk = 18, deaths = 2, honor = 140, place = 4, of = 15 } }
    end
    local most = math.max(1, sum.sides[0].hk, sum.sides[1].hk)
    local y = top - 4
    for i, faction in ipairs({ 1, 0 }) do
        local bar, s, c = bars[i], sum.sides[faction], SIDE_RGB[faction]
        bar:ClearAllPoints()
        bar:SetPoint("TOPLEFT", f, "TOPLEFT", 6, y - (i - 1) * 17)
        bar:SetPoint("RIGHT", f, "RIGHT", -6, 0)
        bar:SetMinMaxValues(0, most)
        bar:SetValue(s.hk)
        ns:Unpaint(bar, "SetStatusBarColor")
        bar:SetStatusBarColor(c[1], c[2], c[3], 0.85)
        bar.label:SetText(format("%s  |cffd0d6e0%d|r", ns:Tr(faction == 1 and "Alliance" or "Horde"), s.players))
        bar.value:SetText(format(ns:Tr("%d kills  %d deaths"), s.hk, s.deaths))
        bar:SetShown(s.players > 0 or ns.previewing)
    end
    local used = 4 + 2 * 17
    f.scoreMe:ClearAllPoints()
    f.scoreMe:SetPoint("TOPLEFT", f, "TOPLEFT", 8, y - 2 * 17 - 2)
    f.scoreMe:SetPoint("RIGHT", f, "RIGHT", -8, 0)
    if sum.me then
        f.scoreMe:SetText(format(ns:Tr("You: %d killing blows, %d kills, %d deaths, %d honor (%d of %d)"), sum.me.kb, sum.me.hk, sum.me.deaths, sum.me.honor, sum.me.place, sum.me.of))
        f.scoreMe:Show()
        used = used + 14
    else
        f.scoreMe:Hide()
    end
    return used
end
do
    local last = -60
    ns:Every(5, "Battleground score", function()
        if not (ns.db and ns.db.bgPanel and ns.db.bgScore) or InstanceKind() ~= "pvp" or InCombatLockdown() then return end
        if GetTime() - last >= 20 and RequestBattlefieldScoreData then last = GetTime(); pcall(RequestBattlefieldScoreData) end   -- (the scoreboard, as the game's own score window asks)
    end)
end

------------------------------------------------------------------------------------------
-- 135. A weekly honor goal: /fgui honorgoal 5000. Honor counted from the honor bar this week (from the
-- weekly reset), shown in /fgui honor with what is left, and one line when you reach it.
------------------------------------------------------------------------------------------
-- The start of this week: the last weekly reset (from the seconds until the next), else Monday-based weeks.
function ns.HonorWeekStart(now, untilReset)
    now = tonumber(now) or 0
    untilReset = tonumber(untilReset)
    if untilReset and untilReset > 0 and untilReset <= 7 * 86400 then
        return math.floor((now + untilReset - 7 * 86400) / 3600 + 0.5) * 3600
    end
    return math.floor((now - 345600) / 604800) * 604800 + 345600            -- (1970-01-05 was a Monday)
end
-- A new week starts the count again. Returns the record.
function ns.HonorWeekRoll(rec, start)
    if rec.start ~= start then rec.start, rec.honor, rec.told = start, 0, nil end
    rec.honor = tonumber(rec.honor) or 0
    return rec
end
-- The goal line: "1200 of 5000 honor this week (24%); 3800 to go, about 12 battlegrounds at your average".
function ns.HonorGoalLine(have, goal, perBG)
    have, goal = math.floor(tonumber(have) or 0), math.floor(tonumber(goal) or 0)
    if goal <= 0 then return nil end
    local pct = math.min(100, math.floor(have * 100 / goal))
    if have >= goal then return format(ns:Tr("%d of %d honor this week: goal reached."), have, goal) end
    local text = format(ns:Tr("%d of %d honor this week (%d%%); %d to go"), have, goal, pct, goal - have)
    perBG = tonumber(perBG)
    if perBG and perBG > 0 then text = text .. format(ns:Tr(", about %d battlegrounds at your average"), math.ceil((goal - have) / perBG)) end
    return text
end
local function UntilReset()
    if C_DateAndTime and C_DateAndTime.GetSecondsUntilWeeklyReset then
        local ok, s = pcall(C_DateAndTime.GetSecondsUntilWeeklyReset)
        return ok and Num(s) or nil
    end
    return nil
end
local function HonorWeek()
    local rec = CharRecord("honorWeek", function(r) return r.goal == nil or type(r.goal) == "number" end)
    return ns.HonorWeekRoll(rec, ns.HonorWeekStart(Now(), UntilReset()))
end
-- Called by the honor tracker (PvPSecF15.lua) with each gain.
function ns.HonorWeekAdd(d)
    d = tonumber(d) or 0
    if d <= 0 then return end
    local rec = HonorWeek()
    rec.honor = rec.honor + d
    if rec.goal and rec.honor >= rec.goal and not rec.told then
        rec.told = true
        ns:Print("Honor goal for the week reached: %d honor.", rec.honor)
    end
end
-- Lines for /fgui honor.
function ns.HonorGoalLines()
    local rec = HonorWeek()
    local lines = {}
    local avg
    local log = type(ns.root) == "table" and type(ns.root.honorLog) == "table" and ns.root.honorLog[ns:CharKey()]
    if type(log) == "table" and #log > 0 then
        local total = 0
        for _, r in ipairs(log) do total = total + (tonumber(type(r) == "table" and r.honor) or 0) end
        avg = total / #log
    end
    if rec.goal then
        lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("This week") .. "|r", right = ns.HonorGoalLine(rec.honor, rec.goal, avg) }
    else
        lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("This week") .. "|r", right = format(ns:Tr("%d honor (/fgui honorgoal <number> sets a goal)"), rec.honor) }
    end
    local left = UntilReset()
    if left then lines[#lines + 1] = { left = ns:Tr("Week ends in"), right = ns.TimeLeft(left), tone = "dim" } end
    return lines
end
function ns:HonorGoalCommand(text)
    local word = ns.Trim(text or ""):lower()
    local rec = HonorWeek()
    if word == "off" or word == "0" then rec.goal = nil; ns:Print("No weekly honor goal.")
    elseif tonumber(word) and tonumber(word) > 0 and tonumber(word) <= 10000000 then
        rec.goal, rec.told = math.floor(tonumber(word)), (rec.honor >= math.floor(tonumber(word))) or nil
        ns:Print("Weekly honor goal: %d.", rec.goal)
    elseif word ~= "" then
        ns:Print("Give the honor you want this week, such as /fgui honorgoal 5000 (off takes it away).")
        return false
    end
    if ns.ShowHonor then ns:ShowHonor() end
    return rec.goal
end

------------------------------------------------------------------------------------------
-- 136. Battleground call-outs you prepare: /fgui callouts. Click one to copy it with the place you are
-- in filled in ({place}); right-click puts it in your chat box, and you press Enter to send it yourself.
-- /fgui callouts add <text> adds your own (again: takes it away).
------------------------------------------------------------------------------------------
ns.BG_CALLOUTS = { "Incoming {place}!", "{place} needs help!", "{place} is clear.", "Enemy flag carrier at {place}",
    "Our flag carrier needs help at {place}", "Guarding {place}" }
-- The text with {place} filled in (a place with nothing in it: "here").
function ns.CalloutFill(text, place)
    if type(text) ~= "string" then return "" end
    place = (type(place) == "string" and not Secret(place) and place ~= "") and place or ns:Tr("here")
    local out = text:gsub("{place}", function() return place end)
    out = out:gsub("[%c|]", "")
    return out:sub(1, 255)
end
local function Place()
    for _, fn in ipairs({ GetSubZoneText, GetMinimapZoneText, GetRealZoneText }) do
        if type(fn) == "function" then
            local ok, t = pcall(fn)
            t = ok and Str(t)
            if t and t ~= "" then return t end
        end
    end
    return nil
end
function ns:CalloutsCommand(text)
    local word, rest = ns.Trim(text or ""):match("^(%S*)%s*(.-)$")
    if (word:lower() == "add" or word:lower() == "remove") and rest ~= "" then ns:ListCommand("bgCallouts", rest, "Call-outs") end
    local place = Place()
    local lines = {}
    local list = {}
    for _, t in ipairs(ns.BG_CALLOUTS) do list[#list + 1] = ns:Tr(t) end
    for _, t in ipairs(ns:SavedList("bgCallouts")) do if type(t) == "string" then list[#list + 1] = t end end
    for _, t in ipairs(list) do
        local line = ns.CalloutFill(t, place)
        lines[#lines + 1] = { left = line, click = function(button)
            if button == "RightButton" then
                local opener = type(ChatFrameUtil) == "table" and ChatFrameUtil.OpenChat
                if not (type(opener) == "function" and pcall(opener, line)) then ns:ShowCopyBox(line, ns:Tr("Ctrl+C to copy, then paste it in chat.")) end
            else
                ns:ShowCopyBox(line, ns:Tr("Ctrl+C to copy, then paste it in chat."))
            end
        end }
    end
    return ns:ShowList("Callouts", "Call-outs", lines, "Click: copy. Right-click: into your chat box, and you press Enter. {place} is where you are. /fgui callouts add <text> adds your own.", 440, 320), #lines
end

------------------------------------------------------------------------------------------
-- 137. Duel stats: wins and losses by class, from the game's "has defeated" and "has fled" lines when
-- you are one of the two. /fgui duels.
-- 138. Recent PvP fights: your last 30 battlegrounds, duels and honorable kills in the open world, with
-- where and when. /fgui pvplog. Both kept per character on your computer, without other players' names.
------------------------------------------------------------------------------------------
-- A game sentence with "%1$s" (or "%s") parts as a pattern, and which part each capture is.
function ns.DuelPattern(template)
    if type(template) ~= "string" then return nil end
    local order, n = {}, 0
    local p = template:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1")
    p = p:gsub("%%(%d)%%%$s", function(i) order[#order + 1] = tonumber(i); return "(.+)" end)
    p = p:gsub("%%s", function() n = n + 1; order[#order + 1] = n; return "(.+)" end)
    return "^" .. p .. "$", order
end
-- Winner and loser of a duel line, or nil.
function ns.DuelParse(msg, templates)
    if type(msg) ~= "string" or Secret(msg) then return nil end
    for _, t in ipairs(templates or {}) do
        local p, order = ns.DuelPattern(t)
        if p then
            local caps = { msg:match(p) }
            if #caps == #order and #caps >= 2 then
                local by = {}
                for k, i in ipairs(order) do by[i] = caps[k] end
                if by[1] and by[2] then return by[1], by[2] end
            end
        end
    end
    return nil
end
-- stats[class] = { w, l }: one more win or loss.
function ns.DuelCount(stats, class, won)
    class = (type(class) == "string" and class:match("^%u+$")) and class or "UNKNOWN"
    local e = type(stats[class]) == "table" and stats[class] or { w = 0, l = 0 }
    e.w, e.l = tonumber(e.w) or 0, tonumber(e.l) or 0
    if won then e.w = e.w + 1 else e.l = e.l + 1 end
    stats[class] = e
    return e
end
function ns.DuelLines(stats)
    local rows = {}
    for class, e in pairs(stats or {}) do
        if type(e) == "table" then rows[#rows + 1] = { class = class, w = tonumber(e.w) or 0, l = tonumber(e.l) or 0 } end
    end
    table.sort(rows, function(a, b) if a.w + a.l ~= b.w + b.l then return a.w + a.l > b.w + b.l end return a.class < b.class end)
    local lines, tw, tl = {}, 0, 0
    for _, r in ipairs(rows) do
        tw, tl = tw + r.w, tl + r.l
        local name = (r.class ~= "UNKNOWN" and type(_G.LOCALIZED_CLASS_NAMES_MALE) == "table" and _G.LOCALIZED_CLASS_NAMES_MALE[r.class]) or ns:Tr(r.class == "UNKNOWN" and "Unknown class" or r.class)
        local pct = math.floor(r.w * 100 / math.max(1, r.w + r.l) + 0.5)
        lines[#lines + 1] = { left = name, right = format(ns:Tr("%d won, %d lost (%d%%)"), r.w, r.l, pct), class = r.class }
    end
    if #rows > 0 then
        table.insert(lines, 1, { left = ns:AccentHex() .. ns:Tr("All duels") .. "|r", right = format(ns:Tr("%d won, %d lost (%d%%)"), tw, tl, math.floor(tw * 100 / math.max(1, tw + tl) + 0.5)) })
    end
    return lines
end
ns.PVP_LOG_KEEP = 30
function ns.PvPLogAdd(list, e)
    if type(list) ~= "table" or type(e) ~= "table" then return list end
    table.insert(list, 1, e)
    while #list > ns.PVP_LOG_KEEP do table.remove(list) end
    return list
end
function ns.PvPLogText(e)
    if e.kind == "bg" then
        return format(ns:Tr("Battleground: %s, %s, %d honor"), tostring(e.zone or "?"), ns.Clock(e.seconds or 0), tonumber(e.honor) or 0)
    elseif e.kind == "duel" then
        local class = (e.class and type(_G.LOCALIZED_CLASS_NAMES_MALE) == "table" and _G.LOCALIZED_CLASS_NAMES_MALE[e.class]) or ns:Tr("Unknown class")
        return format(ns:Tr(e.won and "Duel won against a %s" or "Duel lost against a %s"), class)
    elseif e.kind == "kill" then
        return format(ns:Tr("Honorable kill in %s"), tostring(e.zone or "?"))
    end
    return tostring(e.kind)
end
local function PvPLog()
    local rec = CharRecord("pvpLog", function(r) return type(r.list) == "table" end)
    rec.list = type(rec.list) == "table" and rec.list or {}
    for i = #rec.list, 1, -1 do if type(rec.list[i]) ~= "table" or type(rec.list[i].kind) ~= "string" then table.remove(rec.list, i) end end
    return rec.list
end
local function DuelStats()
    local rec = CharRecord("duelStats")
    rec.byClass = type(rec.byClass) == "table" and rec.byClass or {}
    return rec.byClass
end
-- For the honor tracker (PvPSecF15.lua): a battleground ended.
function ns.PvPLogBattleground(zone, honor, seconds, at)
    ns.PvPLogAdd(PvPLog(), { kind = "bg", zone = Str(zone), honor = tonumber(honor) or 0, seconds = tonumber(seconds) or 0, at = tonumber(at) or Now() })
end
function ns:ShowDuels()
    local lines = ns.DuelLines(DuelStats())
    if #lines == 0 then lines[1] = { left = ns:Tr("No duels yet with this character.") } end
    return ns:ShowList("Duels", "Duels", lines, "Wins and losses by your opponent's class, for this character.", 380, 300)
end
function ns:ShowPvPLog()
    local lines = {}
    local now = Now()
    for _, e in ipairs(PvPLog()) do
        lines[#lines + 1] = { left = ns.PvPLogText(e), right = "|cff9aa4b4" .. ns.Ago(now - (tonumber(e.at) or now)) .. "|r" }
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("No PvP fights yet with this character.") } end
    return ns:ShowList("PvPLog", "Recent PvP fights", lines, "Your last battlegrounds, duels and honorable kills in the open world, newest first.", 440, 340)
end
do
    local opponent = { name = nil, class = nil }
    local function ClassOf(name)
        for _, unit in ipairs({ "target", "mouseover", "focus" }) do
            local ok, n = pcall(UnitName, unit)
            if ok and Str(n) and n == name then
                local okC, _, class = pcall(UnitClass, unit)
                if okC and Str(class) then return class end
            end
        end
        return nil
    end
    local function Templates()
        local list = {}
        for _, k in ipairs({ "DUEL_WINNER_KNOCKOUT", "DUEL_WINNER_RETREAT" }) do if Str(_G[k]) then list[#list + 1] = _G[k] end end
        if #list == 0 then list = { "%1$s has defeated %2$s in a duel", "%2$s has fled from %1$s in a duel" } end
        return list
    end
    local function Duel(msg)
        local winner, loser = ns.DuelParse(msg, Templates())
        local me = UnitName and Str(UnitName("player"))
        if not winner or not me then return nil end
        winner, loser = winner:gsub("%-.*$", ""), loser:gsub("%-.*$", "")
        if winner ~= me and loser ~= me then return nil end                -- (someone else's duel)
        local won = winner == me
        local other = won and loser or winner
        local class = ClassOf(other) or (opponent.name == other and opponent.class) or nil
        ns.DuelCount(DuelStats(), class, won)
        ns.PvPLogAdd(PvPLog(), { kind = "duel", won = won, class = class, at = Now() })
        opponent.name, opponent.class = nil, nil
        return won
    end
    local function HonorKill(msg)
        if InstanceKind() == "pvp" then return false end                    -- (in a battleground the battleground's line says it)
        local kill = false                                                  -- (a kill's line, not "you have been awarded")
        for _, k in ipairs({ "COMBATLOG_HONORGAIN", "COMBATLOG_HONORGAIN_NO_RANK" }) do
            local p = Str(_G[k]) and ns.GamePattern(_G[k])
            if p and msg:match(p) then kill = true end
        end
        if not kill then return false end
        local zone = GetRealZoneText and Str(GetRealZoneText()) or nil
        ns.PvPLogAdd(PvPLog(), { kind = "kill", zone = zone, at = Now() })
        return true
    end
    ns.pvpRecordTest = { Duel = Duel, HonorKill = HonorKill, Log = PvPLog, Stats = DuelStats }
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "CHAT_MSG_SYSTEM", "DUEL_REQUESTED", "PLAYER_TARGET_CHANGED", "CHAT_MSG_COMBAT_HONOR_GAIN" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("PvP record", function(_, event, a)
        if event == "DUEL_REQUESTED" then
            local name = Str(a)
            if name then opponent.name, opponent.class = name:gsub("%-.*$", ""), ClassOf(name) end
        elseif event == "PLAYER_TARGET_CHANGED" then
            if opponent.name and not opponent.class then opponent.class = ClassOf(opponent.name) end
        elseif event == "CHAT_MSG_COMBAT_HONOR_GAIN" then
            local msg = Str(a)
            if msg and msg ~= "" then HonorKill(msg) end
        else
            local msg = Str(a)
            if msg and msg:find(" ", 1, true) then Duel(msg) end
        end
    end))
end

------------------------------------------------------------------------------------------
-- 139. Marking help for party and raid leaders: what each target marker means in your group (your own
-- words, or the usual ones), on the raid tools' marker buttons, and /fgui marks to see them, change
-- one (/fgui marks 8 kill first) and copy the plan to paste in chat yourself. (The pull timer on your
-- own screen only is /fgui pull me 10, or right-click Pull in 10.)
------------------------------------------------------------------------------------------
ns.MARK_DEFAULTS = { [8] = "Kill first", [7] = "Kill second", [2] = "Kill third", [5] = "Polymorph", [6] = "Freezing Trap",
    [1] = "Sap", [3] = "Banish or Shackle", [4] = "Off-tank" }
ns.MARK_WORDS = { "star", "circle", "diamond", "triangle", "moon", "square", "cross", "skull" }
function ns.MarkMeaning(i, own)
    i = tonumber(i)
    if not i or i < 1 or i > 8 then return nil end
    own = type(own) == "table" and own or (ns.db and type(ns.db.markNotes) == "table" and ns.db.markNotes) or {}
    local t = own[i]
    if type(t) == "string" and t ~= "" then return t end
    return ns:Tr(ns.MARK_DEFAULTS[i])
end
-- The plan as one line to paste: "{skull} Kill first, {cross} Kill second, ...", most important first.
function ns.MarkPlanLine(own)
    local bits = {}
    for _, i in ipairs({ 8, 7, 2, 4, 5, 6, 1, 3 }) do
        local m = ns.MarkMeaning(i, own)
        if m and m ~= "-" then bits[#bits + 1] = "{" .. ns.MARK_WORDS[i] .. "} " .. m end
    end
    return (table.concat(bits, ", "):gsub("[%c|]", "")):sub(1, 255)
end
function ns:MarksCommand(text)
    local n, rest = ns.Trim(text or ""):match("^(%S*)%s*(.-)$")
    n = tonumber(n)
    if type(ns.db.markNotes) ~= "table" then ns.db.markNotes = {} end
    if n and n >= 1 and n <= 8 and n == math.floor(n) then
        if rest == "" or rest:lower() == "clear" then ns.db.markNotes[n] = nil else ns.db.markNotes[n] = rest:gsub("[%c|]", ""):sub(1, 40) end
        ns:Print("%s: %s", ns.MARK_WORDS[n], ns.MarkMeaning(n))
    end
    local lines = {}
    local plan = ns.MarkPlanLine()
    lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("Copy the marking plan") .. "|r", action = true,
        click = function() ns:ShowCopyBox(plan, ns:Tr("Ctrl+C to copy, then paste it in party or raid chat yourself.")) end }
    for _, i in ipairs({ 8, 7, 2, 4, 5, 6, 1, 3 }) do
        lines[#lines + 1] = { left = "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_" .. i .. ":14:14|t  " .. ((type(_G["RAID_TARGET_" .. i]) == "string" and _G["RAID_TARGET_" .. i]) or ns.MARK_WORDS[i]),
            right = ns.MarkMeaning(i) .. ((ns.db.markNotes[i] and "") or "  |cff9aa4b4" .. ns:Tr("(usual)") .. "|r") }
    end
    return ns:ShowList("Marks", "Marking help", lines, "What each marker means in your group. /fgui marks 8 kill first changes one; - for none. The raid tools' marker buttons show it too.", 420, 320), plan
end
