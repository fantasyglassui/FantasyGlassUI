-- (16.0, batch E) The gold folder's Gold16.lua: the pure parts, with the folder's seams stubbed.
local count = 0
local function test(name, fn) fn(); count = count + 1; print('PASS gold16: ' .. name) end
local printed, lists = {}, {}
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
    Coins = function(_, c) return tostring(c) .. 'c' end, ToneHex = function() return '' end, SignalHex = function() return '' end, AccentHex = function() return '' end,
    CharKey = function() return 'Me - Realm' end, Today = function() return 20261219 end, DaysBetween = DaysBetween,
    Trim = function(s) return (tostring(s):gsub('^%s+', ''):gsub('%s+$', '')) end,
    ShowList = function(_, key, title, l) lists[key] = { title = title, lines = l }; return true end,
    FolderFileDone = function() end, GetItemInfo = function() return nil end,
    AuctionUsual = function(_, e) return nil end,
}
ns.AuctionUsual = function(e)
    local l = {}
    for _, p in pairs(e.hist or {}) do l[#l + 1] = p end
    if #l == 0 then return nil, 0 end
    table.sort(l)
    return l[math.floor((#l + 1) / 2)], #l
end
-- the seams Gold16 wraps
local filtered = 0
ns.GoldMoreFilter = function(ideas) filtered = filtered + 1; return ideas end
ns.GoldMoreDraw = function() return { footer = 'prices from today' } end
_G.FantasyGlassUI = ns
time = os.time; date = os.date
assert(loadfile('FantasyGlassUI_Gold/Gold16.lua'))()

test('weekday by the calendar', function()
    assert(ns.Weekday(20261219) == 7, 'Saturday')
    assert(ns.Weekday(20270104) == 2, 'Monday')
    assert(ns.Weekday(20240229) == 5, 'Thursday')
end)
test('dates and day counts are read', function()
    assert(ns.GoldParseDate('2027-03-01', 20261219) == 20270301)
    assert(ns.GoldParseDate('20270301', 20261219) == 20270301)
    assert(ns.GoldParseDate('30', 20261219) == 20270118)
    assert(ns.GoldParseDate('2027-13-01', 20261219) == nil and ns.GoldParseDate('soon', 20261219) == nil)
    assert(ns.GoldParseDate({ secret = true }) == nil)
end)
test('weekly target from a goal and a date', function()
    local t = ns.GoldWeeklyTarget(1000000, 300000, 20261219, 20270102)   -- 14 days, 70g to go
    assert(t.days == 14 and t.left == 700000 and math.abs(t.perWeek - 350000) < 1 and math.abs(t.perDay - 50000) < 1)
    assert(ns.GoldWeeklyTarget(1000, 5000, 20261219, 20270102).left == 0)
    assert(ns.GoldWeeklyTarget(1000, 0, 20261219, 20261201).days < 0)
    assert(ns.GoldWeeklyTarget(nil, 0, 20261219, 20270102) == nil)
end)
test('goldby keeps the date beside the goal and refuses the past', function()
    local goal
    ns.GoldSetGoal = function(c) goal = c; return true end
    ns.GoldGoal = function() return goal end
    GetMoney = function() return 0 end
    assert(ns:GoldByCommand('500 2027-03-01'))
    assert(goal == 5000000 and ns.root.goldChars['Me - Realm'].goalBy == 20270301)
    assert(not ns:GoldByCommand('500 2026-01-01'))
    assert(not ns:GoldByCommand('lots'))
    assert(ns:GoldByCommand('clear') and ns.root.goldChars['Me - Realm'].goalBy == nil)
end)
test('weekly plan: one of each kind, one-offs take their minutes', function()
    local ideas = {
        { id = 'a', kind = 'farm', perHour = 50000, safety = 80, title = 'Farm' },
        { id = 'b', kind = 'farm', perHour = 40000, safety = 80, title = 'Farm 2' },
        { id = 'c', kind = 'sell', oneOff = true, total = 30000, minutes = 30, safety = 100, title = 'Sell' },
        { id = 'd', kind = 'gather', perHour = 20000, safety = 50, title = 'Herbs' },
        { id = 'e', kind = 'craft', perHour = 10000, safety = 50, title = 'Craft' },
    }
    local plan, total = ns.GoldWeekPlan(ideas, 5)
    assert(#plan == 3)
    local kinds = {}
    for _, p in ipairs(plan) do kinds[p.idea.kind] = (kinds[p.idea.kind] or 0) + 1 end
    assert(kinds.farm == 1 and kinds.sell == 1 and kinds.gather == 1 and not kinds.craft)
    for _, p in ipairs(plan) do if p.idea.id == 'c' then assert(p.minutes == 30 and p.gold == 30000) else assert(math.abs(p.minutes - 135) < 0.01) end end
    assert(math.abs(total - (30000 + 50000 * 2.25 + 20000 * 2.25)) < 1)
    assert(#ns.GoldWeekPlan({}, 5) == 0)
end)
test('played hours from the day book, last seven days only', function()
    assert(ns.GoldWeekHoursPlayed({ [20261218] = { s = 3600 }, [20261212] = { s = 3600 }, [20261201] = { s = 99999 } }, 20261219) == 2)
    assert(ns.GoldWeekHoursPlayed({ [20261218] = { s = 60 } }, 20261219) == nil)
end)
test('old prices left out only with the switch on', function()
    local ideas = { { id = 'x', priceDay = 20261201 }, { id = 'y', priceDay = 20261218 }, { id = 'z' } }
    assert(#ns.GoldMoreFilter(ideas) == 3 and filtered == 1)
    ns.db.goldStaleHide = true
    local kept = ns.GoldMoreFilter(ideas)
    assert(#kept == 2 and ns.goldStaleHidden == 1)
    local drawn = ns.GoldMoreDraw({})
    assert(drawn.footer:find('1 left out', 1, true))
    ns.db.goldStaleDays = 30
    assert(#ns.GoldMoreFilter(ideas) == 3)
    ns.db.goldStaleDays = 'x'
    assert(ns.GoldStaleDays() == 7)
end)
test('price ages are counted by bucket', function()
    local c, n = ns.PriceAgeCounts({ { day = 20261219 }, { day = 20261215 }, { day = 20261201 }, { day = 20250101 }, { price = 1 } }, 20261219)
    assert(n == 4 and c[1] == 1 and c[2] == 1 and c[3] == 1 and c[4] == 1)
end)
test('bank worth per character, richest first, stacks joined', function()
    local chars = {
        ['A - R'] = { bank = { { 'item:10', 5 }, { 'item:10', 3 }, { 'item:20', 1 } }, bankTime = 5 },
        ['B - R'] = { bank = { { 'item:30', 1 } } },
        ['C - R'] = { bags = {} },
    }
    local rows, all = ns.BankWorthRows(chars, function(id) return ({ [10] = 100, [20] = 0, [30] = 5000 })[id] end,
        function(id) return id == 30 and 'sell' or nil end)
    assert(#rows == 2 and rows[1].key == 'B - R' and rows[1].items[1].hint == 'sell')
    assert(rows[2].total == 800 and rows[2].items[1].count == 8 and #rows[2].items == 1 and all == 5800)
end)
test('farm spots join farming and gathering, with notes', function()
    local rows = ns.FarmSpotRows(
        { Westfall = { { secs = 1800, gold = 10000, value = 5000 } } },
        { [52] = { secs = 3600, items = { [2] = 10 } } },
        { Duskwood = 'spiders by the road' },
        function(map) return map == 52 and 'Westfall' or nil end,
        function() return 100 end)
    assert(#rows == 2 and rows[1].zone == 'Westfall' and rows[1].kind == 'both')
    assert(math.abs(rows[1].perHour - (16000 / 5400 * 3600)) < 0.01)
    assert(rows[2].zone == 'Duskwood' and rows[2].note == 'spiders by the road' and rows[2].perHour == 0)
end)
test('craft cost: cheapest source, missing prices counted', function()
    assert(ns.GoldCheapest(1, 50, { hist = { [1] = 80 } }) == 50)
    local c, src = ns.GoldCheapest(1, 90, { hist = { [1] = 80, [2] = 70, [3] = 60 } })
    assert(c == 70 and src == 'ah')
    local row = ns.CraftCostRow({ name = 'Potion', out = 9, nMin = 1, nMax = 3, reagents = { { id = 1, need = 2 }, { id = 2, need = 1 } } },
        function(id) return id == 1 and 100 or nil end, function() return 150 end)
    assert(row.cost == 200 and row.worth == 300 and row.gain == 100 and row.missing == 1)
end)
test('market timing averages each weekday against each item', function()
    local items = {
        [1] = { hist = { [20261214] = 100, [20261215] = 100, [20261216] = 100, [20261219] = 200 } },   -- Mon Tue Wed, Sat high
        [2] = { hist = { [20261219] = 5 } },
    }
    local by, used = ns.MarketTiming(items)
    assert(used == 1 and by[7].ratio == 2 and by[2].ratio == 1 and by[1] == nil)
end)
test('vendor finds: limited, priced, worth it, old merchants forgotten', function()
    local store = {
        [1] = { buy = 1000, limited = 2, day = 20261210, name = 'Recipe', at = { name = 'Bob', map = 1, x = 1, y = 1 } },
        [2] = { buy = 1000, day = 20261210 },                              -- not limited
        [3] = { buy = 1000, limited = 1, day = 20261210 },                 -- too small a gain
        [4] = { buy = 1000, limited = 1, day = 20250101 },                 -- seen too long ago
    }
    local prices = { hist = { [1] = 5000, [2] = 5000, [3] = 5000 } }
    local small = { hist = { [1] = 1100, [2] = 1100, [3] = 1100 } }
    local rows = ns.VendorFindRows(store, function(id) return id == 3 and small or prices end, 20261219)
    assert(#rows == 1 and rows[1].id == 1 and rows[1].gain == 3750 and rows[1].count == 2)
end)
test('pages open with nothing recorded', function()
    ns.PriceItems = function() return {} end
    for _, f in ipairs({ 'ShowBankWorth16', 'ShowFarmSpots16', 'ShowCraftCost16', 'ShowMarketTiming16', 'ShowVendorFinds16', 'PriceAgeCommand16' }) do
        assert(ns[f](ns, ''), f)
    end
    assert(lists.BankWorth16 and #lists.BankWorth16.lines == 1)
end)
print(count .. ' gold16 tests passed')
