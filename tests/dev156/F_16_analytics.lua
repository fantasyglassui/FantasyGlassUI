-- (16.0, batch F) The analytics pack's extras: rotation gaps, fight compare and copy, death patterns, since last time,
-- personal bests, the session nudge, the monthly recap and the levelling pace by zone.
local count = 0
local function test(name, fn) fn(); count = count + 1; print("PASS analytics16: " .. name) end
format = string.format
date = os.date
time = os.time
local clock = 100
GetTime = function() return clock end
local frames = {}
CreateFrame = function()
    local f = { events = {} }
    function f.RegisterEvent(self, e) self.events[e] = true end
    function f.RegisterUnitEvent(self, e) self.events[e] = true end
    function f.SetScript(self, k, fn) self[k] = fn end
    function f.Hide() end
    function f.Show() end
    frames[#frames + 1] = f
    return f
end
UnitLevel = function() return 20 end
UnitClass = function() return "Mage", "MAGE" end
GetMoney = function() return 12345 end
GetRealZoneText = function() return "Westfall" end
InCombatLockdown = function() return false end
local printed, shown, copied = {}, {}, {}
local ns = { modules = {}, db = {}, root = {} }
_G.FantasyGlassUI = ns
function ns:IsSecret(v) return type(v) == "table" and v.secret == true end
function ns:Tr(t) return t end
function ns:TrN(n, one, many) return n == 1 and one or many end
function ns:NewModule(key, fn, requires, optional) self.modules[#self.modules + 1] = { key = key, fn = fn, requires = requires, optional = optional } end
function ns:Guard(_, fn) return fn end
function ns:Coins(c) return tostring(c) .. "c" end
function ns:SignalHex() return "|cff00ff00" end
function ns:ToneHex() return "|cff888888" end
function ns:AccentHex() return "|cff3399ff" end
function ns:CharKey() return "Ilsa - Realm" end
function ns:Print(msg, ...) printed[#printed + 1] = select("#", ...) > 0 and format(msg, ...) or msg end
function ns:PrintRaw(msg) printed[#printed + 1] = msg end
function ns:ShowList(key, title, lines, note) shown[#shown + 1] = { key = key, title = title, lines = lines, note = note }; return {} end
function ns:ShowCopyBox(text) copied[#copied + 1] = text end
function ns:Every() end
function ns:After(_, fn) fn() end
function ns:SavedList(key) self.db[key] = self.db[key] or {}; return self.db[key] end
function ns.Today() return 20261219 end
function ns.Trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
function ns.Yes(v) return v == true end
function ns.Is(a, b) return a == b end
function ns.Clock(s) s = math.floor((s or 0) + 0.5); return format("%d:%02d", math.floor(s / 60), s % 60) end
function ns:GetItemInfo() return nil end
ns.toolCommands = {}
for _, f in ipairs({ "FightHistory.lua", "FightDetails.lua", "Fights16.lua", "Progress16.lua" }) do
    assert(loadfile("FantasyGlassUI_Analytics/" .. f))()
end
local function Module(key) for _, m in ipairs(ns.modules) do if m.key == key then return m end end end

test("every 16.0 switch has a module, off in Core's defaults and in the analytics list", function()
    local core = io.open("FantasyGlassUI/Core.lua"):read("*a")
    for _, key in ipairs({ "fightGaps16", "fightTools16", "deathPatterns16", "sinceLast16", "personalBests16", "sessionNudge16", "monthlyRecap16", "zonePace16" }) do
        assert(Module(key), key)
        assert(core:find("\n    " .. key .. "%s*= false,"), key .. " default")
        assert(core:find(key .. " = true", 1, true), key .. " in reforgedAnalyticsKeys")
    end
    local toc = io.open("FantasyGlassUI_Analytics/FantasyGlassUI_Analytics.toc"):read("*a")
    assert(toc:find("Fights16.lua\nProgress16.lua\nAnalyticsReady.lua", 1, true), "loaded before the ready marker")
end)

test("rotation gaps follow casts, channels and instants", function()
    local s = ns.FightGapState(0)
    ns.FightGapEvent(s, "done", 1)                 -- an instant at 1
    ns.FightGapEvent(s, "done", 5)                 -- 4 s with nothing: a gap from 1
    ns.FightGapEvent(s, "start", 6)                -- a cast
    ns.FightGapEvent(s, "done", 8.5)
    ns.FightGapEvent(s, "stop", 8.5)
    ns.FightGapEvent(s, "chanstart", 12)           -- 3.5 s: a gap
    ns.FightGapEvent(s, "done", 12)                -- (a channel's own spell: nothing)
    ns.FightGapEvent(s, "chanstop", 15)
    local r = ns.FightGapFinish(s, 20)             -- 5 s at the end
    assert(r.n == 3, r.n)
    assert(math.abs(r.idle - 12.5) < 1e-9)
    assert(r.gaps[1].t == 1 and r.gaps[2].t == 8.5 and r.gaps[3].t == 15)
    assert(math.abs(r.active - (1 - 12.5 / 20)) < 1e-9)
    local track = ns.FightGapTrack(r.gaps, 20, 20)
    assert(#track == 22 and track:find("_", 1, true) and track:sub(1, 1) == "[")
    -- a gap of exactly the threshold is not one; casting through the end leaves no last gap
    local t = ns.FightGapState(0)
    ns.FightGapEvent(t, "done", 2)
    ns.FightGapEvent(t, "start", 3)
    local r2 = ns.FightGapFinish(t, 30)
    assert(r2.n == 0 and r2.active == 1)
    assert(ns.FightGapEvent(t, "nonsense", 4) == false)
end)

test("the fight log's record gets the extras before it is kept", function()
    Module("fightGaps16").fn()
    local f = frames[#frames]
    f.OnEvent(f, "PLAYER_REGEN_DISABLED")
    clock = 101; f.OnEvent(f, "UNIT_SPELLCAST_SUCCEEDED", "player", nil, 133)
    clock = 106; f.OnEvent(f, "UNIT_SPELLCAST_SUCCEEDED", "player", nil, 6603)   -- (auto attack: not a cast)
    clock = 110; f.OnEvent(f, "UNIT_SPELLCAST_SUCCEEDED", "player", nil, 133)
    clock = 112; f.OnEvent(f, "PLAYER_REGEN_ENABLED")
    clock = 113.5
    local log = ns.FightLogAdd({}, { at = 1, length = 12, label = "Training Dummy", damageTotal = 1200, damage = { { name = "Fireball", amount = 1200 } } })
    local rec = log[1]
    assert(rec.gaps16 and rec.gaps16.n == 1 and rec.gaps16.idle == 9, rec.gaps16 and rec.gaps16.n)
    assert(not rec.died16)
    -- a death in the fight is marked
    ns.fightDeathTest16(110)
    local log2 = ns.FightLogAdd({}, { at = 2, length = 12 })
    assert(log2[1].died16 == true)
    ns.fightDeathTest16(nil)
end)

test("compare picks the same boss, and marks what was better", function()
    local log = { { label = "Hogger", length = 30, damageTotal = 3000 }, { label = "Wolf", length = 5, damageTotal = 100 },
                  { label = "hogger", length = 40, damageTotal = 3200, died16 = true } }
    local i, j = ns.FightComparePick(log)
    assert(i == 1 and j == 3)
    assert(select(2, ns.FightComparePick(log, 2)) == 3)
    assert(ns.FightComparePick(log, 1, 1) == nil and ns.FightComparePick({ log[1] }) == nil)
    local rows = ns.FightCompareRows(log[1], log[3])
    local by = {}
    for _, r in ipairs(rows) do by[r.label] = r end
    assert(by["Damage a second"].better == "a" and by["Damage"].better == "b" and by["Died"].better == "a")
    assert(by["Length"].better == nil and by["Busy"].a == "-")
end)

test("the commands: compare and copy need their switch; copy gives one plain line", function()
    ns.db.fightLog15 = { { label = "Hogger", length = 30, damageTotal = 3000, damage = { { name = "Fireball", amount = 2000 }, { name = "Frostbolt", amount = 1000 } }, kicksLanded = 2 },
                         { label = "Hogger", length = 32, damageTotal = 2800 } }
    ns.db.fightTools16 = false
    assert(ns:ShowFightLog("compare") == false and printed[#printed]:find("compare and copy", 1, true))
    ns.db.fightTools16 = true
    assert(ns:ShowFightLog("compare") == true and shown[#shown].key == "FightCompare16")
    local line = ns:ShowFightLog("copy 1")
    assert(type(line) == "string" and copied[#copied] == line)
    assert(line:find("Hogger, 0:30", 1, true) and line:find("Fireball 67%", 1, true) and not line:find("|", 1, true), line)
    assert(ns:ShowFightLog("copy 9") == false)
    -- the plain log still opens, with a copy line under each fight
    ns:ShowFightLog("")
    local found = false
    for _, l in ipairs(shown[#shown].lines) do if tostring(l.left):find("Copy as one line", 1, true) and l.click then found = true end end
    assert(found)
    ns.db.fightTools16 = false
end)

test("death patterns: what you still had, and what keeps killing you", function()
    local unused = ns.DeathUnused16({ class = "MAGE", known = function(id) return id == 11958 or id == 1953 end,
        ready = function(id) return id == 11958 end, count = function(id) return id == 929 and 2 or 0 end,
        itemReady = function() return true end, spellName = function(id) return id == 11958 and "Ice Block" or "Blink" end,
        itemName = function() return nil end })
    assert(#unused == 2 and unused[1] == "Healing potion" and unused[2] == "Ice Block")
    local list = {}
    for k = 1, 25 do ns.DeathPatternAdd(list, { at = k, killer = k % 3 == 0 and "Defias Thug" or "Gnoll", zone = "Westfall", unused = k % 2 == 0 and { "Ice Block" } or {} }) end
    assert(#list == 20 and list[1].at == 25)
    local s = ns.DeathPatternSummary(list)
    assert(s.n == 20 and s.killers[1].name == "Gnoll" and s.zones[1].n == 20 and s.unused[1].name == "Ice Block" and s.unused[1].n == 10)
    local lines = ns.DeathPatternLines(list)
    assert(#lines > 10)
    -- a death is noted with the death recap's killer
    ns.deathRecap = { last = { hits = { { source = "Hogger", spell = "Strike", school = "Physical" } } } }
    Module("deathPatterns16").fn()
    local f = frames[#frames]
    f.OnEvent(f, "PLAYER_DEAD")
    local mine = ns.root.deaths16["Ilsa - Realm"]
    assert(mine[1].killer == "Hogger" and mine[1].zone == "Westfall" and mine[1].level == 20)
    assert(ns.toolCommands.deaths)
end)

test("since last time: what changed over your last stretch", function()
    local a = { at = 0, level = 30, gold = 1000, ilvl = 30, quests = 100, gear = { [1] = 5, [5] = 6 }, rep = { [72] = { v = 3000, r = 5, n = "Stormwind" }, [69] = { v = 100, r = 4, n = "Darnassus" } } }
    local b = { at = 9, level = 33, gold = 900, ilvl = 31, quests = 140, gear = { [1] = 5, [5] = 7 }, rep = { [72] = { v = 9000, r = 6, n = "Stormwind" }, [69] = { v = 150, r = 4, n = "Darnassus" } } }
    local rows = ns.SinceDiff16(a, b)
    local by = {}
    for _, r in ipairs(rows) do by[r.label] = r.text end
    assert(by.Level == "30 > 33" and by["Quests done"] == "+40" and by["New gear"] == "1 piece" and by["Item level"] == "30 > 31")
    assert(by.Stormwind:find(">", 1, true) and by.Darnassus == "+50")
    assert(#ns.SinceDiff16(a, a) == 0)
    local lines = ns.SinceLines16(a, b, 4 * 86400, { { name = "Bram", level = 12 } })
    assert(lines[1].left:find("4 days", 1, true))
end)

test("personal bests: higher wins, or lower for the fastest level", function()
    local t = {}
    assert(ns.BestNote16(t, "dps", 100, 1, "Hogger") == true)
    assert(ns.BestNote16(t, "dps", 90, 2) == false)
    local ok, was = ns.BestNote16(t, "dps", 120, 3)
    assert(ok and was and t.dps.v == 120 and t.dps.at == 3)
    assert(ns.BestNote16(t, "fastLevel", 600, 1, 10, true) and not ns.BestNote16(t, "fastLevel", 700, 2, 11, true))
    assert(ns.BestNote16(t, "fastLevel", 500, 2, 11, true) and t.fastLevel.n == 11)
    assert(ns.BestNote16(t, "dps", { secret = true }, 1) == false and ns.BestNote16(t, "x", 0, 1) == false)
    local lines = ns.BestLines16({ ["Ilsa - Realm"] = t, ["Bram - Realm"] = { dps = { v = 500, at = 1 } } }, "Ilsa - Realm", { ["Bram - Realm"] = "Bram" })
    local other = false
    for _, l in ipairs(lines) do if l.left:find("Bram", 1, true) then other = true end end
    assert(other)
    -- the module notes a fight and a level
    ns.root.alts = {}
    Module("personalBests16").fn()
    ns.FightLogAdd({}, { at = 1, length = 20, label = "Dummy", damageTotal = 4000 })
    local mine = ns.root.bests16["Ilsa - Realm"]
    assert(mine.dps.v == 200 and mine.damage.v == 4000 and mine.longFight.v == 20)
    ns.bestsTest16.Tick()
    mine.clock = { level = 20, s = 900, partial = false }
    local f = frames[#frames]
    UnitLevel = function() return 21 end
    f.OnEvent(f, "PLAYER_LEVEL_UP", 21)
    assert(mine.fastLevel and mine.fastLevel.n == 20 and mine.clock.level == 21 and mine.clock.partial == false)
    UnitLevel = function() return 20 end
end)

test("the session nudge counts whole times past the login", function()
    assert(ns.NudgeMinutes16(nil) == 120 and ns.NudgeMinutes16(5) == 15 and ns.NudgeMinutes16(9999) == 600)
    assert(ns.NudgeDue16(119 * 60, 0, 120) == false)
    local due, n = ns.NudgeDue16(121 * 60, 0, 120)
    assert(due and n == 1)
    assert(ns.NudgeDue16(130 * 60, 1, 120) == false)
    assert(select(2, ns.NudgeDue16(250 * 60, 1, 120)) == 2)
end)

test("session nudge keeps an existing session for hidden or non-login events", function()
    local originalTime = time
    local now = 1000
    time = function() return now end
    Module("sessionNudge16").fn()
    local f = frames[#frames]
    assert(f.events.PLAYER_ENTERING_WORLD and type(f.OnEvent) == "function")
    f.OnEvent(f, "PLAYER_ENTERING_WORLD", true)
    local me = ns.root.session16[ns:CharKey()]
    assert(me.loginAt == 1000 and me.told == 0)
    me.told = 2
    now = 2000
    f.OnEvent(f, "PLAYER_ENTERING_WORLD", { secret = true })
    assert(me.loginAt == 1000 and me.told == 2)
    f.OnEvent(f, "PLAYER_ENTERING_WORLD", false)
    f.OnEvent(f, "PLAYER_ENTERING_WORLD", "true")
    assert(me.loginAt == 1000 and me.told == 2)
    f.OnEvent(f, "PLAYER_ENTERING_WORLD", true)
    assert(me.loginAt == 2000 and me.told == 0)
    me.loginAt = nil
    f.OnEvent(f, "PLAYER_ENTERING_WORLD", { secret = true })
    assert(me.loginAt == 2000 and me.told == 0)
    time = originalTime
end)

test("the monthly recap adds days and sums the month", function()
    local a, b = {}, {}
    ns.MonthDayAdd16(a, 20261130, 600, 10, 100)
    ns.MonthDayAdd16(a, 20261201, 3600, 11, 300)
    ns.MonthDayAdd16(a, 20261201, 60, 12, 350)
    ns.MonthDayAdd16(b, 20261215, 1800, 40, 5000)
    local sum = ns.MonthSummary16({ A = a, B = b }, 202612)
    assert(sum.play == 3660 + 1800 and #sum.chars == 2 and sum.chars[1].key == "A")
    assert(sum.chars[1].l0 == 10 and sum.chars[1].l1 == 12 and sum.gold1 - sum.gold0 == 250)
    assert(sum.days[1].s == 3660 and sum.days[15].s == 1800)
    local totals = ns.MonthTotals16({ A = a }, 202612, 3)
    assert(#totals == 3 and totals[3].month == 202612 and totals[2].month == 202611 and totals[2].s == 600)
    assert(ns.MonthPick16("last", 202601) == 202512 and ns.MonthPick16("2026-3", 202601) == 202603 and ns.MonthPick16("x", 202601) == nil)
    local days = {}
    for d = 1, 30 do ns.MonthDayAdd16(days, 20260100 + d, 1) end
    assert(ns.MonthPrune16(days, 10) == 30)
    local n = 0
    for _ in pairs(days) do n = n + 1 end
    assert(n == 10 and days[20260130] and not days[20260101])
    assert(#ns.MonthLines16(sum, totals, {}) > 5)
end)

test("levelling pace by zone: experience over a level-up, fastest zone first", function()
    local xp, part = ns.ZonePaceGain16({ level = 10, xp = 900, max = 1000 }, { level = 11, xp = 200, max = 2000 })
    assert(xp == 300 and math.abs(part - 0.2) < 1e-9)
    assert(ns.ZonePaceGain16({ level = 10, xp = 5, max = 10 }, { level = 13, xp = 1, max = 10 }) == 0)
    local s = {}
    ns.ZonePaceAdd16(s, 1, 600, 6000, 0.5, 10, "Elwynn")
    ns.ZonePaceAdd16(s, 2, 600, 12000, 0.6, 12, "Westfall")
    ns.ZonePaceAdd16(s, 3, 100, 99999, 1, 12, "Short")
    local rows = ns.ZonePaceRows16({ s })
    assert(#rows == 2 and rows[1].name == "Westfall" and rows[1].xph == 72000 and rows[2].lo == 10)
    assert(#ns.ZonePaceLines16(rows) == 4)
end)

test("every player-facing string of the analytics extras is translated", function()
    FantasyGlassUI = { locales = {} }
    for l in io.lines("FantasyGlassUI_Locales/FantasyGlassUI_Locales.toc") do
        local f = l:gsub("%s+$", "")
        if f:match("%.lua$") then assert(loadfile((("FantasyGlassUI_Locales/" .. f):gsub("\\", "/"))))() end
    end
    local L = FantasyGlassUI.locales
    FantasyGlassUI = ns
    local missing = {}
    for _, file in ipairs({ "FantasyGlassUI_Analytics/Fights16.lua", "FantasyGlassUI_Analytics/Progress16.lua" }) do
        local text = io.open(file):read("*a"):gsub("%-%-[^\n]*", "")
        for _, pat in ipairs({ 'ns:Tr%("(.-)"%)', 'ns:Print%("(.-)"[,%)]', 'ns:TrN%([^,]+, "(.-)", "', 'ns:TrN%([^,]+, ".-", "(.-)"%)', 'label = "([^"\n]+)"', 'Row%("([^"\n]+)"', 'Top%("([^"\n]+)"' }) do
            for raw in text:gmatch(pat) do
                local key = raw:gsub('\\"', '"')
                for _, lang in ipairs({ "deDE", "frFR", "esES", "ruRU", "ptBR", "itIT", "koKR", "zhCN" }) do
                    if type(L[lang][key]) ~= "string" or L[lang][key] == "" then missing[#missing + 1] = lang .. ": " .. key end
                end
            end
        end
    end
    assert(#missing == 0, table.concat(missing, "\n", 1, math.min(#missing, 10)))
end)
print(("analytics 16.0 extras: %d passed"):format(count))
