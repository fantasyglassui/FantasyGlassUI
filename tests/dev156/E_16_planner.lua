-- (16.0, batch E) The planner folder's Planner16.lua and the core's Packs16E.lua: the pure parts and the hooks.
local count = 0
local function test(name, fn) fn(); count = count + 1; print('PASS planner16: ' .. name) end
local hooks, words, printed, lists = {}, {}, {}, {}
local rec = {}
local function DaysBetween(a, b)
    local function n(d)
        d = tonumber(d) or 0
        local y, m, day = math.floor(d / 10000), math.floor(d / 100) % 100, d % 100
        if m <= 2 then y, m = y - 1, m + 12 end
        return 365 * y + math.floor(y / 4) - math.floor(y / 100) + math.floor(y / 400) + math.floor((153 * (m - 3) + 2) / 5) + day
    end
    return n(b) - n(a)
end
local ns = {
    db = {}, root = {}, IsSecret = function(_, v) return type(v) == 'table' and v.secret == true end,
    Tr = function(_, s) return s end, Print = function(_, m, ...) printed[#printed + 1] = select('#', ...) > 0 and string.format(m, ...) or m end,
    AccentHex = function() return '' end, ToneHex = function() return '' end, SignalHex = function() return '' end,
    CharKey = function() return 'Me - R' end, Today = function() return 20261219 end, DaysBetween = DaysBetween,
    Trim = function(s) return (tostring(s):gsub('^%s+', ''):gsub('%s+$', '')) end,
    ShowList = function(_, key, title, l) lists[key] = { title = title, lines = l }; return true end,
    ShowTextWindow = function(_, title, text) lists.text = text; return true end,
    PlannerHook = function(point, key, fn) hooks[point .. ':' .. key] = fn end,
    GuideRegisterCommand = function(w, fn) words[w] = fn end,
    FolderFileDone = function() end, PlannerCharRecord = function() return rec end,
    PlannerSkipList = function() return rec.skip or {} end,
    PlannerMapName = function(map) return 'Zone ' .. tostring(map) end,
    PlannerZoneAt = function(map) return map end,
    Ago = function() return 'a while ago' end,
}
local replans = 0
function ns:PlannerReplan() replans = replans + 1 end
_G.FantasyGlassUI = ns
UnitLevel = function() return 12 end
C_QuestLog = { GetTitleForQuestID = function(id) return 'Quest ' .. id end }
assert(loadfile('FantasyGlassUI_Planner/Planner16.lua'))()

test('every guide word and hook is registered', function()
    for _, w in ipairs({ 'groupcode', 'skips', 'planvs', 'nextlevel', 'comparezones' }) do assert(words[w], w) end
    for _, h in ipairs({ 'context:groupCode16', 'candidate:groupCode16', 'applied:planVs16', 'route:turninBatch16', 'context:altLight16', 'xp:altLight16' }) do assert(hooks[h], h) end
    local folders = io.open('FantasyGlassUI/Folders.lua'):read('*a')
    for _, w in ipairs({ 'groupcode', 'skips', 'planvs', 'nextlevel', 'comparezones', 'Planner16.lua', 'Gold16.lua' }) do assert(folders:find('"' .. w .. '"', 1, true), w) end
end)
test('group code round trip', function()
    local code = ns.PlannerGroupCodeMake(23, { 783, 5, 783, 'x', 1e9 })
    assert(code:match('^FGQ1%-23%-'))
    local c = ns.PlannerGroupCodeRead('Here is mine: ' .. code)
    assert(c.level == 23 and c.ids[5] and c.ids[783] and c.ids[1e9] and c.n == 3)
    assert(ns.PlannerGroupCodeRead('FGQ2-1-a') == nil and ns.PlannerGroupCodeRead('FGQ1-0-a') == nil and ns.PlannerGroupCodeRead({ secret = true }) == nil)
    local many = {}
    for i = 1, 60 do many[i] = i end
    assert(ns.PlannerGroupCodeRead(ns.PlannerGroupCodeMake(10, many)).n == ns.PLANNER_CODE_MAX)
end)
test('group code keeps shared logged quests and ones the lowest can take', function()
    local list = { { level = 10, ids = { [1] = true, [2] = true } }, { level = 14, ids = { [1] = true } } }
    assert(ns.PlannerGroupAllows({ id = 1 }, true, list, 10) == true)
    assert(ns.PlannerGroupAllows({ id = 2 }, true, list, 10) == false)
    assert(ns.PlannerGroupAllows({ id = 9, minLevel = 12 }, false, list, 10) == false)
    assert(ns.PlannerGroupAllows({ id = 9, minLevel = 8 }, false, list, 10) == true)
    assert(ns.PlannerGroupLowest(12, list) == 10)
end)
test('group code command adds, plans again and clears', function()
    ns.PlannerLvLogQuests = function() return { { id = 7 } } end
    assert(words.groupcode('') and lists.text:find('FGQ1-12-7', 1, true))
    assert(not words.groupcode('add nonsense'))
    assert(words.groupcode('add FGQ1-9-7') and ns.db.plannerGroupCode == true and replans == 1)
    local ctx = { level = 12 }
    hooks['context:groupCode16'](ctx)
    assert(ctx.groupLowest == 9 and hooks['candidate:groupCode16']({ id = 8 }, ctx, true) == false and hooks['candidate:groupCode16']({ id = 7 }, ctx, true) == nil)
    assert(words.groupcode('clear') and ns.db.plannerGroupCode == false and #ns.PlannerGroupCodes() == 0)
    local quiet = { level = 12 }
    hooks['context:groupCode16'](quiet)
    assert(quiet.groupCodes == nil)
end)
test('skip reasons cycle and are kept per quest', function()
    rec.skip = { [100] = 'Kill rats', [200] = true }
    assert(words.skips())
    assert(rec.skipWhy16[100].r == 'none' and rec.skipWhy16[100].d == 20261219)
    local lines = lists.PlanSkips16.lines
    assert(#lines == 6 and lines[1].left == 'Quest 100')
    lines[2].click()
    assert(rec.skipWhy16[100].r == 'hard')
    assert(ns.PlannerSkipReasonNext('later') == 'none' and ns.PlannerSkipReasonNext('bogus') == 'hard')
    rec.skip[200] = nil
    words.skips()
    assert(rec.skipWhy16[200] == nil and rec.skipWhy16[100].r == 'hard')
end)
test('plans noted only with the switch, two days kept', function()
    rec.plans16 = nil
    hooks['applied:planVs16'](nil, { seconds = 3600, xp = 9000, taken = { { map = 40 } } })
    assert(rec.plans16 == nil)
    ns.db.plannerReplayPlan = true
    hooks['applied:planVs16'](nil, { seconds = 3600, xp = 9000, taken = { { map = 40 } } })
    assert(#rec.plans16[20261219] == 1 and rec.plans16[20261219][1].z[40])
    local store = { [20261201] = {} }
    ns.PlannerPlanNote(store, 20261219, { seconds = 10, xp = 1 }, 1)
    assert(store[20261201] == nil and store[20261219])
    assert(not ns.PlannerPlanNote(store, 20261219, { seconds = 0, xp = 1 }, 1))
end)
test('planned against played', function()
    local plans = { { s = 3600, xp = 10000, z = { [40] = true } }, { s = 3600, xp = 12000, z = { [40] = true } }, { s = 3600, xp = 20000, z = {} } }
    local r = { s = 7200, zones = { { map = 40, s = 3600, xp = 6000 }, { map = 41, s = 3600, xp = 2000 } }, stalls = { { s = 900 } } }
    local v = ns.PlannerPlanVsPlayed(plans, r, function(m) return m end)
    assert(v.planned == 12000 and v.played == 4000 and v.stalled == 900 and v.awayS == 3600 and v.away[1].zone == 41)
    local lines = ns.PlannerPlanVsLines(v)
    assert(#lines >= 5)
    assert(#ns.PlannerPlanVsLines(nil) == 1)
end)
test('next level from the trainer list', function()
    local list = { { n = 'Frostbolt', r = 'Rank 3', l = 14 }, { n = 'Blink', l = 20 }, { n = 'Arcane', l = 10, c = 'available' }, { n = 'Old', l = 12, c = 'used' } }
    local at, below = ns.PlannerTrainAt(list, 14)
    assert(#at == 1 and at[1].n == 'Frostbolt' and at[1].r == 'Rank 3' and below == 1)
    assert(words.nextlevel() and lists.PlanNextLevel16)
end)
test('zone rates and alt zones from the day book', function()
    local days = { ['Me - R'] = { [20261218] = { z = { [40] = { s = 3600, xp = 9000 } } } },
                   ['Alt - R'] = { [20261210] = { z = { [40] = { s = 3600, xp = 3000 }, [44] = { s = 8000, xp = 1 } } } } }
    local rates = ns.PlannerZoneRates(days, function(m) return m end)
    assert(rates[40].rate == 12000 / 7200 * 3600 and rates[44])
    local alts = ns.PlannerAltZones(days, 'Me - R', function(m) return m end)
    assert(alts[44] and not alts[40])
    assert(ns.PlannerZoneByName('west', { 1, 2 }, function(m) return m == 2 and 'Westfall' or 'Elwynn Forest' end) == 2)
    assert(ns.PlannerZoneByName('elwynn forest', { 1, 2 }, function(m) return m == 2 and 'Westfall' or 'Elwynn Forest' end) == 1)
end)
test('alt light lowers new quests in played zones only, with the switch', function()
    ns.root.plannerDays = { ['Alt - R'] = { [20261210] = { z = { [44] = { s = 9000, xp = 1 } } } } }
    local ctx = { onQuest = function(id) return id == 2 end }
    hooks['context:altLight16'](ctx)
    assert(ctx.altZones16 == nil)
    ns.db.plannerAltLight = true
    hooks['context:altLight16'](ctx)
    assert(ctx.altZones16[44])
    assert(hooks['xp:altLight16']({ id = 1, xp = 1000, starts = { { map = 44 } } }, ctx) == -400)
    assert(hooks['xp:altLight16']({ id = 2, xp = 1000, starts = { { map = 44 } } }, ctx) == 0)
    assert(hooks['xp:altLight16']({ id = 3, xp = 1000, starts = { { map = 45 } } }, ctx) == 0)
end)
test('hand-ins at one quest giver are batched when done', function()
    local steps = {
        { kind = 'turnin', quest = 1, map = 5, x = 50, y = 50 },
        { kind = 'accept', quest = 9, map = 5, x = 50, y = 50 },
        { kind = 'do', quest = 9, map = 5, x = 70, y = 70 },
        { kind = 'turnin', quest = 2, map = 5, x = 50.2, y = 49.9 },     -- done: moves up
        { kind = 'turnin', quest = 9, map = 5, x = 50, y = 50 },         -- not done yet: stays
        { kind = 'turnin', quest = 3, map = 6, x = 50, y = 50 },         -- another map
    }
    local n = ns.PlannerBatchTurnins(steps, function(q) return q == 2 or q == 3 end)
    assert(n == 1 and steps[2].quest == 2 and steps[3].kind == 'accept' and steps[5].quest == 9 and steps[6].quest == 3)
    local guide = { steps = { { kind = 'turnin', quest = 1, map = 5, x = 1, y = 1 }, { kind = 'do', quest = 4 }, { kind = 'turnin', quest = 2, map = 5, x = 1, y = 1 } } }
    local ctx = { onQuest = function() return true end, ready = function() return true end }
    hooks['route:turninBatch16'](guide, {}, ctx)
    assert(guide.steps[2].kind == 'do')
    ns.db.plannerTurninBatch = true
    local summary = {}
    hooks['route:turninBatch16'](guide, summary, ctx)
    assert(guide.steps[2].quest == 2 and summary.batched16 == 1)
end)
test('compare lines say which zone is better', function()
    local lines = ns.PlannerCompareLines({ { zone = 1, open = 10, xp = 9000, travel = 60, rate = 5000 }, { zone = 2, open = 3, xp = 2000, travel = 600 } })
    assert(lines[#lines].left:find('Zone 1', 1, true))
    assert(#ns.PlannerCompareLines(nil) == 1 and #ns.PlannerCompareLines({ none = true }) == 1)
end)

-- The core's ways in (Packs16E.lua)
local core = { IsSecret = ns.IsSecret, Tr = ns.Tr, Print = ns.Print, Yes = function(v) return v == true end, toolCommands = { goldplan = 'taken' }, helpLines = {},
    NewModule = function(self, key, fn) self.modules = self.modules or {}; self.modules[key] = fn end }
local loads = 0
function core:LoadGold() loads = loads + 1; return true end
InCombatLockdown = function() return false end
assert(loadfile('FantasyGlassUI/Packs16E.lua'))('FantasyGlassUI', core)
test('core: gold commands registered once, a taken word left alone', function()
    assert(core.toolCommands.goldplan == 'taken' and type(core.toolCommands.bankworth) == 'function' and type(core.toolCommands.priceage) == 'function')
    local called
    core.ShowBankWorth16 = function(_, t) called = t; return true end
    assert(core.toolCommands.bankworth('x') and called == 'x' and loads == 1)
    InCombatLockdown = function() return true end
    assert(core.toolCommands.bankworth('y') == false and called == 'x')
    InCombatLockdown = function() return false end
    assert(#core.helpLines >= 12)
    assert(core.modules.plannerNextTrain and core.modules.goldReagentCheck)
end)
test('core: trainer lines read either way the client gives them', function()
    local n, r, c = core.TrainerLine16('Frostbolt', 'Rank 2', 'available')
    assert(n == 'Frostbolt' and r == 'Rank 2' and c == 'available')
    n, r, c = core.TrainerLine16('Blink', 'unavailable')
    assert(n == 'Blink' and r == nil and c == 'unavailable')
    assert(core.TrainerLine16({ secret = true }) == nil)
    local names = core.TrainerNamesAt16({ { n = 'B', l = 10 }, { n = 'A', l = 10 }, { n = 'A', l = 10 }, { n = 'C', l = 12 } }, 10)
    assert(#names == 2 and names[1] == 'A')
end)
test('core: a profession trainer is not read', function()
    GetNumTrainerServices = function() return 1 end
    GetTrainerServiceInfo = function() return 'Thing', 'Rank 1', 'available' end
    GetTrainerServiceLevelReq = function() return 10 end
    IsTradeskillTrainer = function() return true end
    assert(core.ReadTrainer16() == nil)
    IsTradeskillTrainer = function() return false end
    local list = core.ReadTrainer16()
    assert(#list == 1 and list[1].l == 10 and list[1].c == 'available')
end)
print(count .. ' planner16 tests passed')
