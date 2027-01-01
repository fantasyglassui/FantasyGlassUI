local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
local Secret = function(v) return ns:IsSecret(v) end
local floor, max, min = math.floor, math.max, math.min
local function Num(v)
    if Secret(v) or type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return nil end
    return v
end
local function Str(v)
    if Secret(v) or type(v) ~= "string" or v == "" then return nil end
    return v
end
local function Ask(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d = pcall(fn, ...)
    if not ok or Secret(a) then return nil end
    return a, b, c, d
end
local function Big(n)
    n = floor((Num(n) or 0) + 0.5)
    if type(BreakUpLargeNumbers) == "function" then local ok, s = pcall(BreakUpLargeNumbers, n); if ok and type(s) == "string" then return s end end
    return tostring(n)
end
local function Trim(s) return ns.Trim and ns.Trim(s or "") or (s or "") end
local function Now() return Num((Ask(time))) or 0 end
local function Uptime() return Num((Ask(GetTime))) or 0 end
local function On(key) return type(ns.db) == "table" and ns.db[key] == true end
local function Short(key) return type(key) == "string" and (key:match("^(.-) %- ") or key) or "?" end
-- 1 h 20 min, 12 min
local function Span(secs)
    secs = floor(Num(secs) or 0)
    local d, h, m = floor(secs / 86400), floor(secs % 86400 / 3600), floor(secs % 3600 / 60)
    if d > 0 then return format(ns:Tr("%d d %d h"), d, h) end
    if h > 0 then return format(ns:Tr("%d h %d min"), h, m) end
    return format(ns:Tr("%d min"), m)
end
local function Signed(c)
    c = Num(c) or 0
    if c == 0 then return ns:Coins(0) end
    return (c > 0 and (ns:SignalHex("good") .. "+") or (ns:SignalHex("bad") .. "-")) .. ns:Coins(math.abs(c)) .. "|r"
end
local function Day(at)
    local ok, d = pcall(date, "%d %b %Y", at)
    return (ok and type(d) == "string") and d or ""
end
-- A table under ns.root, then this character's under it; made only when `create` is set.
local function CharStore(name, create, key)
    local root = type(ns.root) == "table" and ns.root or nil
    if not root then return nil end
    if type(root[name]) ~= "table" then
        if not create then return nil end
        root[name] = {}
    end
    key = key or ns:CharKey()
    if type(root[name][key]) ~= "table" then
        if not create then return nil end
        root[name][key] = {}
    end
    return root[name][key]
end
ns.CharStore16 = CharStore

------------------------------------------------------------------------------------------
-- (16.0) Records and recaps, in the analytics pack. Each has its own switch and starts off.
--   sinceLast16     after a few days away, one card: your last stretch of play (level, gold, gear, reputation, quests)
--                   and who else you played meanwhile. /fgui sincelast
--   personalBests16 your personal bests with their dates: fastest level, best gold in an hour, best damage a second,
--                   most damage in a fight, longest fight survived, best dummy run. /fgui bests
--   sessionNudge16  a gentle line after a time you choose (two hours unless set), with the session so far
--   monthlyRecap16  each month: play time by day, gold and levels, for all your characters. /fgui month
--   zonePace16      experience an hour in each zone you level in. /fgui zonepace
-- They only watch and keep notes: nothing here acts for you.
------------------------------------------------------------------------------------------

------------------------------------------------------------------------------------------
-- Since last time
------------------------------------------------------------------------------------------
ns.SINCE16 = { days = 3, factions = 80, gear = 19 }
-- What this character is now: { at, level, gold, ilvl, quests, rep = { [id] = { v, r, n } }, gear = { [slot] = id } }.
function ns.SinceSnapshot16()
    local s = { at = Now() }
    s.level = Num((Ask(UnitLevel, "player")))
    s.gold = Num((Ask(GetMoney)))
    local _, worn = Ask(GetAverageItemLevel)
    s.ilvl = Num(worn) and floor(worn + 0.5) or nil
    local ids = C_QuestLog and C_QuestLog.GetAllCompletedQuestIDs and Ask(C_QuestLog.GetAllCompletedQuestIDs)
    if not Secret(ids) and type(ids) == "table" then local n = 0; for _ in pairs(ids) do n = n + 1 end; s.quests = n end
    s.rep = {}
    local R = C_Reputation
    if R and R.GetNumFactions and R.GetFactionDataByIndex then
        local n = Num((Ask(R.GetNumFactions))) or 0
        local kept = 0
        for i = 1, min(300, n) do
            local d = Ask(R.GetFactionDataByIndex, i)
            if type(d) == "table" and not ns.Yes(d.isHeader) and kept < ns.SINCE16.factions then
                local id, v, r = Num(d.factionID), Num(d.currentStanding), Num(d.reaction)
                if id and v then s.rep[id] = { v = v, r = r, n = Str(d.name) }; kept = kept + 1 end
            end
        end
    end
    s.gear = {}
    if type(GetInventoryItemID) == "function" then
        for slot = 1, ns.SINCE16.gear do
            local id = Num((Ask(GetInventoryItemID, "player", slot)))
            if id then s.gear[slot] = id end
        end
    end
    return s
end
local function Standing(r)
    r = Num(r)
    local word = r and _G["FACTION_STANDING_LABEL" .. r]
    return (type(word) == "string" and not Secret(word) and word ~= "") and word or (r and tostring(r) or "?")
end
-- What changed from a to b: { { label, text } } (empty when nothing did).
function ns.SinceDiff16(a, b)
    local rows = {}
    if type(a) ~= "table" or type(b) ~= "table" then return rows end
    if Num(a.level) and Num(b.level) and b.level ~= a.level then rows[#rows + 1] = { label = "Level", text = format("%d > %d", a.level, b.level) } end
    if Num(a.gold) and Num(b.gold) and b.gold ~= a.gold then rows[#rows + 1] = { label = "Gold", text = Signed(b.gold - a.gold) } end
    if Num(a.ilvl) and Num(b.ilvl) and b.ilvl ~= a.ilvl then rows[#rows + 1] = { label = "Item level", text = format("%d > %d", a.ilvl, b.ilvl) } end
    local new = 0
    for slot, id in pairs(type(b.gear) == "table" and b.gear or {}) do
        if type(a.gear) == "table" and a.gear[slot] ~= id then new = new + 1 end
    end
    if new > 0 then rows[#rows + 1] = { label = "New gear", text = format(ns:TrN(new, "%d piece", "%d pieces"), new) } end
    if Num(a.quests) and Num(b.quests) and b.quests > a.quests then rows[#rows + 1] = { label = "Quests done", text = "+" .. (b.quests - a.quests) } end
    local reps = {}
    for id, now in pairs(type(b.rep) == "table" and b.rep or {}) do
        local was = type(a.rep) == "table" and a.rep[id]
        if type(was) == "table" and type(now) == "table" and Num(was.v) and Num(now.v) and now.v ~= was.v then
            local text = (Num(was.r) and Num(now.r) and was.r ~= now.r) and (Standing(was.r) .. " > " .. Standing(now.r))
                or ((now.v > was.v and "+" or "") .. Big(now.v - was.v))
            reps[#reps + 1] = { label = now.n or was.n or tostring(id), text = text, d = math.abs(now.v - was.v), rep = true }
        end
    end
    table.sort(reps, function(x, y) if x.d ~= y.d then return x.d > y.d end return x.label < y.label end)
    for k = 1, min(5, #reps) do rows[#rows + 1] = reps[k] end
    return rows
end
-- The card's lines. a, b: snapshots; away: seconds away (nil: shown by hand); others: { { name, level } } played meanwhile.
function ns.SinceLines16(a, b, away, others)
    local lines, dim = {}, ns:ToneHex("dim")
    if Num(away) then lines[#lines + 1] = { left = ns:AccentHex() .. format(ns:TrN(floor(away / 86400), "Welcome back: %d day away.", "Welcome back: %d days away."), floor(away / 86400)) .. "|r" } end
    lines[#lines + 1] = { left = format(ns:Tr("Your last stretch of play, from %s:"), Day(a and a.at)), wrap = true }
    local rows = ns.SinceDiff16(a, b)
    if #rows == 0 then lines[#lines + 1] = { left = "  " .. dim .. ns:Tr("Nothing changed on this character.") .. "|r" } end
    local repHead = false
    for _, r in ipairs(rows) do
        if r.rep and not repHead then repHead = true; lines[#lines + 1] = { left = "  " .. ns:Tr("Reputation") } end
        lines[#lines + 1] = { left = (r.rep and "    " or "  ") .. (r.rep and r.label or ns:Tr(r.label)), right = r.text }
    end
    if type(others) == "table" and #others > 0 then
        lines[#lines + 1] = { left = " " }
        lines[#lines + 1] = { left = ns:Tr("Your other characters played meanwhile:") }
        for _, o in ipairs(others) do lines[#lines + 1] = { left = "  " .. tostring(o.name), right = Num(o.level) and format(ns:Tr("level %d"), o.level) or "" } end
    end
    return lines
end
local function SinceOthers(since)
    local out, me = {}, ns:CharKey()
    for key, c in pairs(type(ns.root) == "table" and type(ns.root.alts) == "table" and ns.root.alts or {}) do
        if key ~= me and type(c) == "table" and Num(c.at) and Num(since) and c.at > since and Str(c.name) then out[#out + 1] = { name = c.name, level = c.level } end
    end
    table.sort(out, function(x, y) return tostring(x.name) < tostring(y.name) end)
    return out
end
function ns:ShowSinceLast16(text)
    local word, rest = Trim(text):lower():match("^(%S*)%s*(.-)$")
    local me = CharStore("since16", true)
    if not me then return false end
    if word == "reset" then me.base = ns.SinceSnapshot16(); ns:Print("Since last time: counting again from now."); return true end
    if word == "days" then
        local n = tonumber(rest)
        if not n then ns:Print("Give the days away before the card shows, as /fgui sincelast days 3."); return false end
        ns.db.sinceLastDays16 = max(1, min(30, floor(n)))
        ns:Print("Since last time: the card shows after %d days away.", ns.db.sinceLastDays16)
        return true
    end
    if type(me.base) ~= "table" then me.base = ns.SinceSnapshot16() end
    local away = (Num(me.away) and me.away > 0) and me.away or nil
    ns:ShowList("SinceLast16", "Since last time", ns.SinceLines16(me.base, ns.SinceSnapshot16(), away, SinceOthers(me.base.at)),
        "From your last stretch of play. /fgui sincelast reset counts again from now.", 440, 360)
    return true
end
ns:NewModule("sinceLast16", function()
    local function Seen() local me = CharStore("since16", true); if me then me.seen = Now() end end
    ns:Every(60, "Since last time", Seen)
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "PLAYER_ENTERING_WORLD")
    pcall(ev.RegisterEvent, ev, "PLAYER_LOGOUT")
    local done = false
    ev:SetScript("OnEvent", ns:Guard("Since last time", function(_, event, isLogin)
        if event == "PLAYER_LOGOUT" then Seen(); return end
        if done or isLogin == false then return end
        done = true
        ns:After(6, function()
            local me = CharStore("since16", true)
            if not me then return end
            local now = Now()
            local snap = ns.SinceSnapshot16()
            if type(me.base) ~= "table" or not Num(me.seen) then me.base, me.seen = snap, now; return end
            local away = now - me.seen
            local days = tonumber(ns.db.sinceLastDays16) or ns.SINCE16.days
            if away >= days * 86400 then
                me.away = away
                local lines = ns.SinceLines16(me.base, snap, away, SinceOthers(me.seen))
                ns:ShowList("SinceLast16", "Since last time", lines, "From your last stretch of play. /fgui sincelast reset counts again from now.", 440, 360)
                me.base = snap
            end
            me.seen = now
        end)
    end))
end)

------------------------------------------------------------------------------------------
-- Personal bests: ns.root.bests16[charKey] = { [kind] = { v, at, n (a note: the level, the fight) }, clock = { level, s, partial } }
------------------------------------------------------------------------------------------
ns.BESTS16 = {
    { k = "fastLevel", label = "Fastest level", lower = true },
    { k = "goldHour", label = "Best gold in an hour" },
    { k = "dps", label = "Best damage a second in a fight" },
    { k = "damage", label = "Most damage in one fight" },
    { k = "longFight", label = "Longest fight survived" },
    { k = "dummy", label = "Best dummy run" },
}
ns.BESTS16_FIGHT = 10                                       -- (shorter fights are left out of the damage a second)
-- Keep v when it beats the best (lower for `lower`). Returns true when it did, and whether there was one before.
function ns.BestNote16(t, kind, v, at, note, lower)
    v = Num(v)
    if type(t) ~= "table" or not v or v <= 0 then return false end
    local was = t[kind]
    if type(was) == "table" and Num(was.v) and ((lower and v >= was.v) or (not lower and v <= was.v)) then return false end
    t[kind] = { v = v, at = Num(at) or 0, n = note }
    return true, type(was) == "table"
end
local function BestText(kind, e)
    if kind == "fastLevel" then return Span(e.v) .. (Num(e.n) and (" (" .. format(ns:Tr("level %d"), e.n) .. ")") or "") end
    if kind == "goldHour" then return ns:Coins(floor(e.v)) end
    if kind == "longFight" then return (ns.Clock or tostring)(e.v) .. (Str(e.n) and (" (" .. e.n .. ")") or "") end
    return Big(e.v) .. (Str(e.n) and (" (" .. e.n .. ")") or "")
end
ns.BestText16 = BestText
-- Lines: each best of this character, and the best of all your characters where another holds it.
function ns.BestLines16(all, me, names)
    local lines, dim = {}, ns:ToneHex("dim")
    local mine = type(all) == "table" and type(all[me]) == "table" and all[me] or {}
    local any = false
    for _, b in ipairs(ns.BESTS16) do
        local e = mine[b.k]
        local top, who
        for key, t in pairs(type(all) == "table" and all or {}) do
            local x = type(t) == "table" and t[b.k]
            if type(x) == "table" and Num(x.v) and (not top or (b.lower and x.v < top.v) or (not b.lower and x.v > top.v)) then top, who = x, key end
        end
        if type(e) == "table" and Num(e.v) then
            any = true
            lines[#lines + 1] = { left = ns:Tr(b.label), right = BestText(b.k, e) .. "  " .. dim .. Day(e.at) .. "|r" }
        else
            lines[#lines + 1] = { left = ns:Tr(b.label), right = dim .. ns:Tr("not yet") .. "|r" }
        end
        if top and who ~= me then
            any = true
            local name = type(names) == "table" and names[who] or Short(who)
            lines[#lines + 1] = { left = "    " .. dim .. format(ns:Tr("Best of all your characters: %s"), tostring(name)) .. "|r", right = dim .. BestText(b.k, top) .. "  " .. Day(top.at) .. "|r" }
        end
    end
    if not any then lines[#lines + 1] = { left = dim .. ns:Tr("Your bests are noted from now on: level, fight and earn as you do.") .. "|r", wrap = true } end
    return lines
end
local function Bests(create) return CharStore("bests16", create) end
function ns:ShowBests16()
    if not On("personalBests16") then ns:Print("Switch on \"Personal bests\" in Quests and map first: bests are noted from then on."); return false end
    local all = type(ns.root) == "table" and type(ns.root.bests16) == "table" and ns.root.bests16 or {}
    local names = {}
    for key, c in pairs(type(ns.root) == "table" and type(ns.root.alts) == "table" and ns.root.alts or {}) do if type(c) == "table" then names[key] = c.name end end
    ns:ShowList("Bests16", "Personal bests", ns.BestLines16(all, ns:CharKey(), names), "With the day each was set. Fights shorter than 10 seconds are left out of the damage a second.", 500, 320)
    return true
end
local function Told(b, was)
    if not was then return end                               -- (the first of its kind is no news)
    ns:Print("New personal best: %s, %s.", ns:Tr(b.label), BestText(b.k, Bests(false)[b.k]))
end
local function BestOf(k) for _, b in ipairs(ns.BESTS16) do if b.k == k then return b end end end
ns:NewModule("personalBests16", function()
    if ns.FightDeathWatch16 then ns.FightDeathWatch16() end
    -- (fights: the death is set by the first attacher, when the fight log is on)
    if ns.FightAttach16 then
        if ns.FightDiedAttach16 then ns.FightAttach16(ns.FightDiedAttach16) end
        ns.FightAttach16(function(rec)
            local t = Bests(true)
            if not t then return end
            local at, label, len = Now(), Str(rec.label), Num(rec.length) or 0
            if Num(rec.damageTotal) and len >= ns.BESTS16_FIGHT then
                local ok, was = ns.BestNote16(t, "dps", rec.damageTotal / len, at, label)
                if ok then Told(BestOf("dps"), was) end
            end
            local okD, wasD = ns.BestNote16(t, "damage", rec.damageTotal, at, label)
            if okD then Told(BestOf("damage"), wasD) end
            if not rec.died16 then
                local okL, wasL = ns.BestNote16(t, "longFight", len, at, label)
                if okL and len >= 30 then Told(BestOf("longFight"), wasL) end
            end
        end)
    end
    local mark = Uptime()
    local function Tick()
        local t = Bests(true)
        if not t then return end
        local now = Uptime()
        local dt = min(30, max(0, now - mark))
        mark = now
        local level = Num((Ask(UnitLevel, "player")))
        if level then
            local c = t.clock
            if type(c) ~= "table" or c.level ~= level then t.clock = { level = level, s = dt, partial = true }
            else c.s = (Num(c.s) or 0) + dt end
        end
        local life = type(ns.root) == "table" and type(ns.root.lifetime) == "table" and ns.root.lifetime[ns:CharKey()]
        local hour = type(life) == "table" and Num(life.bestHourGold)
        if hour then
            local ok, was = ns.BestNote16(t, "goldHour", hour, Now())
            if ok then Told(BestOf("goldHour"), was) end
        end
        local runs = type(ns.db.dummyRuns155) == "table" and ns.db.dummyRuns155 or {}
        for _, r in ipairs(runs) do
            if type(r) == "table" and Num(r.dps) then
                local ok, was = ns.BestNote16(t, "dummy", r.dps, r.at, format(ns:Tr("%d s"), floor((Num(r.over) or 0) + 0.5)))
                if ok then Told(BestOf("dummy"), was) end
            end
        end
    end
    ns.bestsTest16 = { Tick = Tick }
    ns:Every(10, "Personal bests", Tick)
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "PLAYER_LEVEL_UP")
    ev:SetScript("OnEvent", ns:Guard("Personal bests", function(_, _, newLevel)
        local t = Bests(true)
        newLevel = Num(newLevel)
        if not (t and newLevel) then return end
        local c = t.clock                                    -- (the game may say the new level already: the clock is read first)
        local now = Uptime()
        if type(c) == "table" and c.level == newLevel - 1 then c.s = (Num(c.s) or 0) + min(30, max(0, now - mark)) end
        mark = now
        if type(c) == "table" and c.level == newLevel - 1 and not c.partial and Num(c.s) and c.s > 0 then
            local ok, was = ns.BestNote16(t, "fastLevel", c.s, Now(), newLevel - 1, true)
            if ok then Told(BestOf("fastLevel"), was) end
        end
        t.clock = { level = newLevel, s = 0, partial = false }
    end))
end, nil, { "fightLog" })

------------------------------------------------------------------------------------------
-- Session length nudge: one gentle line after `sessionNudgeMinutes16` minutes (120 unless set), then again after
-- each as many more, with the session so far. Counted from the login, not from a /reload. Never in a fight.
------------------------------------------------------------------------------------------
ns.NUDGE16 = { minutes = 120, least = 15, most = 600 }
function ns.NudgeMinutes16(v)
    v = Num(tonumber(v))
    if not v then return ns.NUDGE16.minutes end
    return max(ns.NUDGE16.least, min(ns.NUDGE16.most, floor(v)))
end
-- Is a nudge due? played (seconds since the login), told (how many were said), minutes. Returns true and the count.
function ns.NudgeDue16(played, told, minutes)
    played, told = Num(played) or 0, Num(told) or 0
    local each = ns.NudgeMinutes16(minutes) * 60
    local due = floor(played / each)
    return due > told, due
end
local function SessionRecord()
    local me = CharStore("session16", true)
    return me
end
function ns:NudgeSay16(played)
    ns:Print("You have been playing for %s. A good moment to stand up and stretch.", Span(played))
    if ns.SessionStats then
        local ok, rows = pcall(ns.SessionStats, ns)
        if ok and type(rows) == "table" then for _, row in ipairs(rows) do ns:PrintRaw("  " .. tostring(row[1]) .. ":  |cffffffff" .. tostring(row[2]) .. "|r") end end
    end
end
function ns:NudgeCommand16(text)
    local t = Trim(text):lower()
    if t == "now" then
        local me = SessionRecord()
        ns:NudgeSay16(me and Num(me.loginAt) and (Now() - me.loginAt) or 0)
        return true
    end
    local n = tonumber(t)
    if n then
        ns.db.sessionNudgeMinutes16 = ns.NudgeMinutes16(n)
        ns:Print("Session nudge: after every %d minutes of play.", ns.db.sessionNudgeMinutes16)
        return true
    end
    ns:Print("Session nudge: after every %d minutes of play. /fgui sessionnudge 90 sets the time; /fgui sessionnudge now shows the session.",
        ns.NudgeMinutes16(ns.db.sessionNudgeMinutes16))
    if not On("sessionNudge16") then ns:Print("Switch on \"Session length nudge\" in Quests and map for it to say so by itself.") end
    return true
end
ns:NewModule("sessionNudge16", function()
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "PLAYER_ENTERING_WORLD")
    ev:SetScript("OnEvent", ns:Guard("Session nudge", function(_, _, isLogin)
        local me = SessionRecord()
        if not me then return end
        if (not Secret(isLogin) and isLogin == true) or not Num(me.loginAt) then me.loginAt, me.told = Now(), 0 end
    end))
    ns:Every(60, "Session nudge", function()
        local me = SessionRecord()
        if not (me and Num(me.loginAt)) then return end
        if ns.Yes((Ask(InCombatLockdown))) then return end
        local played = Now() - me.loginAt
        local due, n = ns.NudgeDue16(played, me.told, ns.db.sessionNudgeMinutes16)
        if due then me.told = n; ns:NudgeSay16(played) end
    end)
end)

------------------------------------------------------------------------------------------
-- Monthly recap: ns.root.days16[charKey][yyyymmdd] = { l (level), g (gold), s (seconds played) }, the last 400 days.
------------------------------------------------------------------------------------------
ns.MONTH16 = { keep = 400, tick = 60 }
function ns.MonthDayAdd16(days, day, secs, level, gold)
    if type(days) ~= "table" or not Num(day) then return false end
    local e = days[day]
    if type(e) ~= "table" then e = { s = 0 }; days[day] = e end
    e.s = (Num(e.s) or 0) + max(0, Num(secs) or 0)
    if Num(level) then e.l = level end
    if Num(gold) then e.g = gold end
    return true
end
function ns.MonthPrune16(days, keep)
    local list = {}
    for d in pairs(type(days) == "table" and days or {}) do if Num(d) then list[#list + 1] = d end end
    table.sort(list, function(a, b) return a > b end)
    for k = (keep or ns.MONTH16.keep) + 1, #list do days[list[k]] = nil end
    return #list
end
-- The month (yyyymm) for all characters: { days = { [d] = { s, gold } }, play, chars = { { key, play, l0, l1, g0, g1 } }, gold0, gold1 }.
function ns.MonthSummary16(all, month)
    local out = { days = {}, play = 0, chars = {}, gold0 = 0, gold1 = 0, month = month }
    local from, to = month * 100, month * 100 + 99
    for key, days in pairs(type(all) == "table" and all or {}) do
        if type(days) == "table" then
            local c = { key = key, play = 0 }
            local before, first, last
            local list = {}
            for d in pairs(days) do if Num(d) then list[#list + 1] = d end end
            table.sort(list)
            for _, d in ipairs(list) do
                local e = days[d]
                if type(e) == "table" then
                    if d < from then before = e
                    elseif d <= to then
                        first = first or e
                        last = e
                        c.play = c.play + (Num(e.s) or 0)
                        local day = d % 100
                        local x = out.days[day] or { s = 0 }
                        x.s = x.s + (Num(e.s) or 0)
                        out.days[day] = x
                    end
                end
            end
            if first then
                local start = before or first
                c.l0, c.l1 = Num(start.l), Num(last.l)
                c.g0, c.g1 = Num(start.g), Num(last.g)
                out.play = out.play + c.play
                out.gold0, out.gold1 = out.gold0 + (c.g0 or 0), out.gold1 + (c.g1 or 0)
                out.chars[#out.chars + 1] = c
            end
        end
    end
    table.sort(out.chars, function(a, b) if a.play ~= b.play then return a.play > b.play end return a.key < b.key end)
    return out
end
-- The play time of each of the last `n` months up to `month`: { { month, s } } oldest first.
function ns.MonthTotals16(all, month, n)
    local out = {}
    local y, m = floor(month / 100), month % 100
    for k = (n or 12) - 1, 0, -1 do
        local yy, mm = y, m - k
        while mm < 1 do mm = mm + 12; yy = yy - 1 end
        local key = yy * 100 + mm
        local s = 0
        for _, days in pairs(type(all) == "table" and all or {}) do
            for d, e in pairs(type(days) == "table" and days or {}) do
                if Num(d) and floor(d / 100) == key and type(e) == "table" then s = s + (Num(e.s) or 0) end
            end
        end
        out[#out + 1] = { month = key, s = s }
    end
    return out
end
local MONTHS = { "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December" }
local function MonthName(month) return ns:Tr(MONTHS[month % 100] or "?") .. " " .. floor(month / 100) end
ns.MonthName16 = MonthName
function ns.MonthLines16(sum, totals, names)
    local lines, dim = {}, ns:ToneHex("dim")
    lines[#lines + 1] = { left = ns:AccentHex() .. MonthName(sum.month) .. "|r", right = Span(sum.play) }
    if #sum.chars == 0 then
        lines[#lines + 1] = { left = dim .. ns:Tr("Nothing noted for this month yet: each day of play is noted as you play it.") .. "|r", wrap = true }
        return lines
    end
    lines[#lines + 1] = { left = ns:Tr("Gold, all your characters"), right = Signed(sum.gold1 - sum.gold0) }
    for _, c in ipairs(sum.chars) do
        local name = type(names) == "table" and names[c.key] or Short(c.key)
        local level = (c.l0 and c.l1 and c.l1 > c.l0) and (format(ns:Tr("level %d > %d"), c.l0, c.l1) .. "   ") or (c.l1 and (format(ns:Tr("level %d"), c.l1) .. "   ") or "")
        lines[#lines + 1] = { left = "  " .. tostring(name), right = dim .. level .. "|r" .. Span(c.play) .. "   " .. Signed((c.g1 or 0) - (c.g0 or 0)) }
    end
    lines[#lines + 1] = { left = " " }
    lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("Play time each day") .. "|r" }
    local most = 1
    for _, x in pairs(sum.days) do most = max(most, x.s) end
    for d = 1, 31 do
        local x = sum.days[d]
        if x and x.s >= 60 then lines[#lines + 1] = { left = "  " .. format("%02d", d), right = Span(x.s), bar = x.s / most } end
    end
    if type(totals) == "table" and #totals > 1 then
        lines[#lines + 1] = { left = " " }
        lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("Play time each month") .. "|r" }
        local top = 1
        for _, t in ipairs(totals) do top = max(top, t.s) end
        for _, t in ipairs(totals) do
            if t.s > 0 then lines[#lines + 1] = { left = "  " .. MonthName(t.month), right = Span(t.s), bar = t.s / top } end
        end
    end
    return lines
end
local function ThisMonth() return floor(ns.Today() / 100) end
function ns.MonthPick16(text, now)
    local t = Trim(text):lower()
    if t == "" then return now end
    if t == "last" then local y, m = floor(now / 100), now % 100 - 1; if m < 1 then m, y = 12, y - 1 end; return y * 100 + m end
    local y, m = t:match("^(%d%d%d%d)%-(%d%d?)$")
    y, m = tonumber(y), tonumber(m)
    if y and m and m >= 1 and m <= 12 then return y * 100 + m end
    return nil
end
function ns:ShowMonth16(text)
    if not On("monthlyRecap16") then ns:Print("Switch on \"Monthly recap\" in Quests and map first: each day is noted from then on."); return false end
    local month = ns.MonthPick16(text, ThisMonth())
    if not month then ns:Print("Name the month as /fgui month 2026-11, or /fgui month last."); return false end
    local all = type(ns.root) == "table" and type(ns.root.days16) == "table" and ns.root.days16 or {}
    local names = {}
    for key, c in pairs(type(ns.root) == "table" and type(ns.root.alts) == "table" and ns.root.alts or {}) do if type(c) == "table" then names[key] = c.name end end
    ns:ShowList("Month16", "Monthly recap", ns.MonthLines16(ns.MonthSummary16(all, month), ns.MonthTotals16(all, month, 12), names),
        "All your characters. /fgui month last shows the month before; /fgui month 2026-11 any other.", 480, 440)
    return true
end
ns:NewModule("monthlyRecap16", function()
    local mark = Uptime()
    local function Note()
        local days = CharStore("days16", true)
        if not days then return end
        local now = Uptime()
        local dt = min(ns.MONTH16.tick * 1.5, max(0, now - mark))
        mark = now
        ns.MonthDayAdd16(days, ns.Today(), dt, Num((Ask(UnitLevel, "player"))), Num((Ask(GetMoney))))
    end
    ns.monthTest16 = { Note = Note }
    ns:Every(ns.MONTH16.tick, "Monthly recap", Note)
    ns:After(8, function()
        local days = CharStore("days16", true)
        if days then ns.MonthPrune16(days) end
        Note()
        -- the first login of a month: the last one's recap is ready
        local month = ThisMonth()
        if type(ns.root) == "table" and ns.root.month16Told ~= month then
            local had = ns.root.month16Told ~= nil
            ns.root.month16Told = month
            if had then ns:Print("Your recap of %s is ready: /fgui month last.", MonthName(ns.MonthPick16("last", month))) end
        end
    end)
end)

------------------------------------------------------------------------------------------
-- Levelling pace by zone: ns.root.zonePace16[charKey][map] = { s, xp, lv (levels gained, in parts of a level), lo, hi, name }.
-- Time counts while you can still level, are not on a flight, dead or away.
------------------------------------------------------------------------------------------
ns.ZONEPACE16 = { least = 300 }
function ns.ZonePaceAdd16(store, map, secs, xp, part, level, name)
    map = Num(map)
    if type(store) ~= "table" or not map then return false end
    local e = store[map]
    if type(e) ~= "table" then e = { s = 0, xp = 0, lv = 0 }; store[map] = e end
    e.s = (Num(e.s) or 0) + max(0, Num(secs) or 0)
    e.xp = (Num(e.xp) or 0) + max(0, Num(xp) or 0)
    e.lv = (Num(e.lv) or 0) + max(0, Num(part) or 0)
    level = Num(level)
    if level then e.lo = min(Num(e.lo) or level, level); e.hi = max(Num(e.hi) or level, level) end
    if Str(name) then e.name = name end
    return true
end
-- Experience gained between two readings { level, xp, max } (over a level-up: the rest of the old level and the new one's).
function ns.ZonePaceGain16(a, b)
    if type(a) ~= "table" or type(b) ~= "table" or not (Num(a.xp) and Num(b.xp) and Num(a.max) and Num(b.max)) or a.max <= 0 or b.max <= 0 then return 0, 0 end
    if b.level == a.level then
        local d = max(0, b.xp - a.xp)
        return d, d / a.max
    elseif Num(b.level) and Num(a.level) and b.level == a.level + 1 then
        local rest = max(0, a.max - a.xp)
        return rest + b.xp, rest / a.max + b.xp / b.max
    end
    return 0, 0
end
-- Rows for the zones of these stores ({ store, ... }): { map, name, s, xp, xph, lvh, lo, hi } with time enough, fastest first.
function ns.ZonePaceRows16(stores)
    local by = {}
    for _, store in ipairs(type(stores) == "table" and stores or {}) do
        for map, e in pairs(type(store) == "table" and store or {}) do
            if type(e) == "table" and Num(map) then
                local r = by[map] or { map = map, s = 0, xp = 0, lv = 0 }
                r.s, r.xp, r.lv = r.s + (Num(e.s) or 0), r.xp + (Num(e.xp) or 0), r.lv + (Num(e.lv) or 0)
                if Num(e.lo) then r.lo = min(r.lo or e.lo, e.lo) end
                if Num(e.hi) then r.hi = max(r.hi or e.hi, e.hi) end
                r.name = r.name or Str(e.name)
                by[map] = r
            end
        end
    end
    local out = {}
    for _, r in pairs(by) do
        if r.s >= ns.ZONEPACE16.least and r.xp > 0 then
            r.xph, r.lvh = r.xp * 3600 / r.s, r.lv * 3600 / r.s
            out[#out + 1] = r
        end
    end
    table.sort(out, function(a, b) if a.xph ~= b.xph then return a.xph > b.xph end return a.map < b.map end)
    return out
end
function ns.ZonePaceLines16(rows)
    local lines, dim = {}, ns:ToneHex("dim")
    if #rows == 0 then return { { left = ns:Tr("No zone has enough time yet: five minutes of levelling in a zone are needed."), wrap = true } } end
    local top = rows[1].xph
    for _, r in ipairs(rows) do
        local levels = (r.lo and r.hi) and (r.lo == r.hi and format(ns:Tr("level %d"), r.lo) or format(ns:Tr("levels %d-%d"), r.lo, r.hi)) or ""
        lines[#lines + 1] = { left = tostring(r.name or r.map) .. "  " .. dim .. levels .. "|r", right = format(ns:Tr("%s xp an hour"), Big(r.xph)), bar = r.xph / max(1, top) }
        lines[#lines + 1] = { left = "    " .. dim .. format(ns:Tr("%d%% of a level an hour, over %s"), floor(r.lvh * 100 + 0.5), Span(r.s)) .. "|r" }
    end
    return lines
end
function ns:ShowZonePace16(text)
    if not On("zonePace16") then ns:Print("Switch on \"Levelling pace by zone\" in Quests and map first: zones are timed from then on."); return false end
    local all = Trim(text):lower() == "all"
    local stores = {}
    local root = type(ns.root) == "table" and type(ns.root.zonePace16) == "table" and ns.root.zonePace16 or {}
    if all then for _, s in pairs(root) do stores[#stores + 1] = s end else stores[1] = root[ns:CharKey()] end
    ns:ShowList("ZonePace16", all and "Levelling pace by zone: all characters" or "Levelling pace by zone", ns.ZonePaceLines16(ns.ZonePaceRows16(stores)),
        "Rested experience counts too. /fgui zonepace all adds your other characters.", 480, 400)
    return true
end
local function MapNow()
    local map = C_Map and C_Map.GetBestMapForUnit and Num((Ask(C_Map.GetBestMapForUnit, "player")))
    if not map then return nil end
    local info = Ask(C_Map.GetMapInfo, map)
    return map, type(info) == "table" and Str(info.name) or nil
end
local function Reading()
    local level, xp, xpMax = Num((Ask(UnitLevel, "player"))), Num((Ask(UnitXP, "player"))), Num((Ask(UnitXPMax, "player")))
    if not (level and xp and xpMax) then return nil end
    return { level = level, xp = xp, max = xpMax }
end
ns:NewModule("zonePace16", function()
    local mark, last = Uptime(), Reading()
    local function CanLevel()
        local level = Num((Ask(UnitLevel, "player")))
        local top = Num((Ask(GetMaxPlayerLevel))) or 60
        if not level or level >= top then return false end
        if ns.Yes((Ask(UnitOnTaxi, "player"))) or ns.Yes((Ask(UnitIsDeadOrGhost, "player"))) or ns.Yes((Ask(UnitIsAFK, "player"))) then return false end
        return true
    end
    local function Tick()
        local now = Uptime()
        local dt = min(30, max(0, now - mark))
        mark = now
        if not CanLevel() then return end
        local map, name = MapNow()
        local store = CharStore("zonePace16", true)
        if map and store then ns.ZonePaceAdd16(store, map, dt, 0, 0, Num((Ask(UnitLevel, "player"))), name) end
    end
    ns:Every(10, "Levelling pace by zone", Tick)
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "PLAYER_XP_UPDATE")
    ev:SetScript("OnEvent", ns:Guard("Levelling pace by zone", function()
        local r = Reading()
        if not r then return end
        local xp, part = ns.ZonePaceGain16(last, r)
        last = r
        if xp <= 0 then return end
        local map, name = MapNow()
        local store = CharStore("zonePace16", true)
        if map and store then ns.ZonePaceAdd16(store, map, 0, xp, part, r.level, name) end
    end))
end)

if type(ns.toolCommands) == "table" then
    local cmds = ns.toolCommands
    if cmds.sincelast == nil then cmds.sincelast = function(t) return ns:ShowSinceLast16(t) end end
    if cmds.bests == nil then cmds.bests = function() return ns:ShowBests16() end end
    if cmds.sessionnudge == nil then cmds.sessionnudge = function(t) return ns:NudgeCommand16(t) end end
    if cmds.month == nil then cmds.month = function(t) return ns:ShowMonth16(t) end end
    if cmds.zonepace == nil then cmds.zonepace = function(t) return ns:ShowZonePace16(t) end end
end
