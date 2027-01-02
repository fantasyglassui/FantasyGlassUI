-- (17.0) The four 16.x packs as 17.0's providers (FantasyGlassUI_<Pack>/Provider17.lua). The real Providers.lua and
-- Field.lua load into a stand-in 17.0 (F) and a stand-in 16.x namespace; each 17.0 caller's call is made as the
-- caller makes it (Field.lua, Inspect.lua, Launch.lua and the studio pages), and the fields it reads are checked.
unpack = unpack or table.unpack
local n = 0
local function test(name, fn) fn() n = n + 1 print('PASS providers17: ' .. name) end

NOW, CLOCK, MONEY = 1798761600, 100, 50000
function time() return NOW end
function GetTime() return CLOCK end
function GetMoney() return MONEY end
BAGS, POS, LOCKED = {}, { map = 1429, x = .5, y = .5 }, false

-- 16.x, as the packs see it: guides, prices, recipes, owners and the gold ledger.
GUIDE_STATE, GUIDES, PRICES, VENDOR, RECIPES, OWNERS = nil, {}, {}, {}, {}, {}
local ns16 = { root = {} }
FOLDER_DONE = {}
function ns16.FolderFileDone(key, file) FOLDER_DONE[key .. '/' .. file] = true end
function ns16.GuideState() return GUIDE_STATE end
function ns16:GuideGet(name) return GUIDES[name] end
function ns16.GuideStepBase(s) return (s.kind or 'goto') .. ' ' .. (s.text or '') end
function ns16.Today() return 20270101 end
function ns16.PriceEntry(id) return PRICES[id] end
function ns16.AuctionUsual(e) return e.usual end
function ns16.GoldVendorBuy(id) return VENDOR[id] end
function ns16.CraftRecipes16() return RECIPES end
function ns16:CharKey() return 'Tester - Forever' end
function ns16:ItemOwners(id) return OWNERS[id], 'Tester - Forever' end
function ns16.LedgerDays() return {} end
function ns16.LedgerTotals() return {}, 1200, 300 end
FantasyGlassUI = ns16

-- 17.0, as far as the providers reach into it.
EMITS = {}
local F = { version = '16.2.1', text = {}, character = 'Tester - Forever', writable = true, safe = false, store = { schema = 27 },
    runtime = { loading = false, emit = function(...) EMITS[#EMITS + 1] = { ... } end, register = function() return {} end, on = function() end },
    inspect = { close = function() end }, current = { pinStyle = 'Both' } }
FantasyGlassUI17 = F
function F.T(k) return k end
function F.finite(v) return type(v) == 'number' and v == v and v > -math.huge and v < math.huge end
function F.copy(t) if type(t) ~= 'table' then return t end local c = {} for k, v in pairs(t) do c[k] = F.copy(v) end return c end
function F.clean(s, max) return type(s) == 'string' and #s > 0 and #s <= (max or 64) and not s:find('[%z\1-\31\127|]') and s:match('%S') ~= nil end
function F.issue() end
function F.try(owner, op, fn, ...)
    local ok, a, b = pcall(fn, ...)
    if not ok then error(owner .. ' ' .. op .. ': ' .. tostring(a), 0) end
    return ok, a, b
end
local C = { boundary = 1 }
F.client = C
function C.hidden() return false end
function C.get(fn, ...) if type(fn) ~= 'function' then return nil end local ok, v = pcall(fn, ...) if ok then return v end end
function C.number(fn, ...) local v = C.get(fn, ...) if F.finite(v) then return v end end
function C.method(t, k, fb) if type(t) == 'table' and type(t[k]) == 'function' then return t[k] end if type(fb) == 'function' then return fb end end
function C.locked() return LOCKED end
function C.character() return F.character end
function C.count(id) return BAGS[id] end
function C.position() return POS.map, POS.x, POS.y end
LOADED, MISSING = {}, {}
C_AddOns = { GetAddOnMetadata = function() return '16.2.1' end,
    LoadAddOn = function(name)
        if MISSING[name] then return false end
        if not LOADED[name] then LOADED[name] = true assert(loadfile(name .. '/Provider17.lua'))(name, ns16) end
        return true
    end }
function C.load(name) if not C_AddOns.LoadAddOn(name) then return false, 'Missing or disabled package.' end return true end
JOURNAL = { index = 1, steps = {}, holdings = {}, places = {}, pin = { label = 'Camp', map = 1429, x = .4, y = .6 } }
F.journal = { get = function() return JOURNAL end }
F.travel = {
    coordinates = function(p) return string.format('Map %d   %.2f, %.2f', p.map, 100 * p.x, 100 * p.y) end,
    new = function()
        local j = F.copy(JOURNAL) j.places, j.origins = j.places or {}, j.origins or {}
        return { j = j, ref = JOURNAL, character = F.character, undo = {}, dirty = false }
    end,
    current = function(d) return d and d.ref == JOURNAL end,
    commit = function(d) if d.ref ~= JOURNAL or not d.dirty then return nil, 'Journal changed.' end JOURNAL = F.copy(d.j) return true, 'Journal saved for this character.' end }
assert(loadfile('FantasyGlassUI/Remastered/Integration/Providers.lua'))('FantasyGlassUI', F)
assert(loadfile('FantasyGlassUI/Remastered/Gameplay/Field.lua'))('FantasyGlassUI', F)
local P = F.providers

local function keys(t) local s = {} for k in pairs(t) do s[#s + 1] = tostring(k) end table.sort(s) return table.concat(s, ',') end
local function has(t, fields) for _, k in ipairs(fields) do assert(t[k] ~= nil, 'missing field ' .. k .. ' in {' .. keys(t) .. '}') end end
local function toc(folder)
    local text = assert(io.open(folder .. '/' .. folder .. '.toc')):read('a')
    return text
end

test('each pack lists its provider, the packs loaded at login load after 17.0, and 17.0 declares the stores', function()
    local remastered = toc('FantasyGlassUI')
    local folders = assert(io.open('FantasyGlassUI/Folders.lua')):read('a')
    for _, key in ipairs({ 'Planner', 'Gold', 'Analytics', 'Workbench' }) do
        local folder = 'FantasyGlassUI_' .. key
        local text = toc(folder)
        assert(text:match('\nProvider17%.lua\n'), folder .. ': Provider17.lua is not listed')
        local lod = text:match('\n## LoadOnDemand: 1') ~= nil
        -- (17.0: three core folders) 17.0 is inside FantasyGlassUI, so needing the core is loading after 17.0
        assert(text:match('\n## RequiredDeps: FantasyGlassUI\r?\n'), folder .. ': loads after the core, and so after 17.0')
        assert(not text:match('SavedVariables'), folder .. ': the 17.0 store belongs to 17.0')
        assert(remastered:match('\n## SavedVariables:[^\n]*FantasyGlassUI17' .. key .. '27DB'), 'FantasyGlassUI17' .. key .. '27DB not declared')
        if lod then
            local block = folders:match(key:lower() .. ' = { addon = "' .. folder .. '", files = (%b{})')
            assert(block and block:find('"Provider17.lua"', 1, true), folder .. ': Provider17.lua not in ns.FOLDERS')
        end
    end
end)

test('nothing registers without 17.0, and each pack registers on load when 17.0 is there', function()
    FantasyGlassUI17 = nil
    for _, key in ipairs({ 'Planner', 'Gold', 'Analytics', 'Workbench' }) do
        assert(loadfile('FantasyGlassUI_' .. key .. '/Provider17.lua'))('FantasyGlassUI_' .. key, ns16)
        assert(P.providers[key] == nil)
    end
    assert(FOLDER_DONE['planner/Provider17.lua'] and FOLDER_DONE['gold/Provider17.lua'])   -- the folder still counts as loaded
    FantasyGlassUI17 = F
    for _, key in ipairs({ 'Planner', 'Gold', 'Analytics', 'Workbench' }) do
        local pack, why = P.require(key)
        assert(pack, key .. ': ' .. tostring(why))
        assert(P.status(key) == 'Loaded')
        assert(pack.valid(P.data(key)), key .. ' rejects an empty store')
        assert(type(pack.run) == 'function')
    end
    -- a second registration is refused
    assert(P.register('Gold', F.version, {}) == false)
end)

-- Providers.run writes here: keep the store across requests as the game keeps SavedVariables.
local function row(key) local db = _G['FantasyGlassUI17' .. key .. '27DB'] return db and db.characters[F.character] end

test('Planner: the route readout (Field.route, Field.course) reports why before any stop, then follows the stops', function()
    local route, why = F.field.route(true)
    assert(route == nil and why:find('No saved stops'), tostring(why))
    assert(P.run('Planner', 'add Brook') :find('Stop 1 added'))
    POS.x = .6
    assert(P.run('Planner', 'add Mill'):find('Stop 2 added'))
    route, why = F.field.route(true)
    assert(route, why)
    assert(route.index == 1 and #route.plan == 2 and route.point.name == 'Brook')
    local text = F.field.course(route, 5)
    assert(type(text) == 'string')
    assert(EMITS[#EMITS][1] == '@route')
end)

test('Planner: /fgui plan import copies the 16.x route you follow, from your step, with its places', function()
    GUIDE_STATE = { name = '\1planned', at = 2 }
    GUIDES['\1planned'] = { steps = {
        { kind = 'accept', quest = 7, text = 'Kobold Camp', map = 1429, x = 48.9, y = 41.6 },
        { kind = 'do', quest = 7, text = 'Kill |cffff0000kobolds|r', map = 1429, x = 40, y = 60 },
        { kind = 'note', text = 'Sell and repair' },
        { kind = 'turnin', quest = 7, text = 'Kobold Camp', map = 1429, x = 48.9, y = 41.6 } } }
    local msg = P.run('Planner', 'import')
    assert(msg:find('import confirm'), msg)                 -- two stops saved already: it asks first
    msg = P.run('Planner', 'import confirm')
    assert(msg:find('2 stops copied'), msg)
    local t = P.data('Planner')
    assert(#t == 2 and t[1].name == 'do Kill kobolds' and t[1].questID == 7 and t[1].x == .4 and math.abs(t[2].x - .489) < 1e-9)
    assert(#t.previous == 2)
    assert(P.providers.Planner.journey(t) == 1)
    assert(P.run('Planner', 'undo'):find('Earlier route restored'))
    assert(P.data('Planner')[1].name == 'Brook')
    P.run('Planner', 'import confirm')
end)

test('Planner: Route progress and Route guide advance and undo through Providers.run', function()
    local pack = P.require('Planner')
    local route = P.data('Planner')
    local index = pack.journey(route)
    assert(type(pack.leg(route, 2)) == 'string' and pack.leg(route, 2):find('Stop 2'))
    local nextIndex, why = pack.advance(route, index, 'done')
    assert(nextIndex == 2, why)
    assert(FantasyGlassUI17Planner27DB.progress[F.character].index == 2)
    nextIndex = pack.advance(P.data('Planner'), 2, 'undo')
    assert(nextIndex == 1)
    nextIndex, why = pack.advance(route, 1, 'done')              -- a stale route: refused
    assert(nextIndex == nil and why:find('changed'))
    LOCKED = true
    nextIndex, why = pack.advance(P.data('Planner'), 1, 'done')
    assert(nextIndex == nil and why:find('combat'), why)
    LOCKED = false
end)

test('Planner: Map visits, Compass, Quest objectives and Map floors', function()
    local pack = P.require('Planner')
    local t = P.data('Planner')
    local v = pack.visits(t)
    has(v, { 'ref', 'order', 'index', 'visits', 'active' })
    local visit = v.visits[v.active]
    has(visit, { 'map', 'first', 'last', 'done', 'remaining', 'length' })
    assert(pack.sameRoute(v.ref, v.order) and pack.journey(v.ref) == v.index)
    assert(pack.advanceVisit(v) == 2)
    pack.advance(P.data('Planner'), 2, 'undo')
    local near = pack.nearby(P.data('Planner'), 1429, .5, .5)
    assert(#near == 2 and near[1].point.name and near[1].heading)
    local point, msg = pack.bookmark(P.data('Planner'), 783)
    assert(point == nil and msg:find('bookmark'))
    JOURNAL.places = { { label = 'Willem', map = 1429, x = .48, y = .43, source = 'Quest', questID = 783 } }
    point = pack.bookmark(P.data('Planner'), 783)
    assert(point.name == 'Willem' and point.questID == 783)
    assert(P.run('Planner', 'bookmark 783 confirm'):find('stop 3'))
    assert(#P.data('Planner') == 3 and pack.valid(P.data('Planner')))
end)

test('Planner: Route order moves only unvisited stops, previews the length and saves through Providers.run', function()
    local pack = P.require('Planner')
    POS.x = .9
    P.run('Planner', 'add Far')
    local d = assert(pack.orderDraft())
    has(d, { 'cursor', 'order', 'section' })
    d.order[3], d.order[4] = d.order[4], d.order[3]
    local out = pack.orderPreview(d)
    has(out, { 'stops', 'changed', 'before', 'after' })
    assert(out.changed == 2 and out.stops[3].name == 'Far')
    local ok, why = pack.commitOrder(d, out.stops)
    assert(ok, why)
    assert(P.data('Planner')[3].name == 'Far')
    assert(pack.orderPreview(d) == nil)                           -- the draft is stale now
end)

test('Planner: Route sections proposes a shorter order per visit and applies it, undo restores it', function()
    local pack = P.require('Planner')
    P.run('Planner', 'clear confirm')
    for i, x in ipairs({ .1, .9, .2, .8, .3, .7 }) do POS.x = x P.run('Planner', 'add S' .. i) end
    local t = P.data('Planner')
    local msg = pack.sections(t, true)
    local v = pack.preview()
    assert(v, msg)
    has(v, { 'source', 'after', 'order', 'edges', 'improved', 'runs' })
    assert(v.edges[1] and v.edges[6] and v.order[1] == 1 and v.order[6] == 6)
    assert(P.run('Planner', 'apply'):find('applied'))
    assert(pack.preview() == nil and P.data('Planner')[6].name == 'S6')
    assert(P.run('Planner', 'undo'):find('restored'))
    assert(P.data('Planner')[2].name == 'S2')
    assert(P.run('Planner', 'suggest'):find('sections'))
    pack.dismiss()
end)

test('Planner: the Projects tab requests and the shopping route add steps to the 17.0 journal only when asked', function()
    local pack = P.require('Planner')
    assert(P.run('Planner', ''):find('Stop 1'))
    assert(P.run('Planner', 'pin'):find('Pin copied'))
    assert(P.run('Planner', 'guide'):find('added to your guide'))
    assert(#JOURNAL.steps == 1 and JOURNAL.origins[1] == 'Planner')
    local t = P.data('Planner')
    local plan, why = pack.errands(t, { { id = 2589, missing = 4, buy = 40 } }, { [2589] = 2 })
    assert(plan, why)
    assert(#plan.steps == 1 and plan.steps[1].label:find('Buy 4') and pack.sameRoute(t, plan.stops))
    assert(#JOURNAL.steps == 1)                                   -- the page commits the draft, not the provider
    assert(F.travel.commit(plan.draft))
    assert(#JOURNAL.steps == 2)
    assert(P.run('Planner', 'nonsense'):find('/fgui plan'))
end)

test('Gold: a quote, 16.x vendor and auction prices, Supplies, Market review and Overview', function()
    local g = P.require('Gold')
    local msg, total = g.price(2589, 3)
    assert(total == nil and msg:find('quote'))
    VENDOR[2589] = 60
    msg, total = g.price(2589, 3)
    assert(total == 180 and msg:find('vendor'), msg)
    PRICES[2592] = { price = 900, day = 20261230, usual = 1000 }
    msg, total = g.price(2592, 2)
    assert(total == 2000 and msg:find('auction'), msg)
    assert(P.run('Gold', 'quote 2589 50'):find('Quote saved'))
    msg, total = g.price(2589, 3)
    assert(total == 150 and msg:find('manual'), msg)
    NOW = NOW + 86401                                            -- a day later the vendor's price is used again
    msg, total = g.price(2589, 3)
    assert(total == 180, msg)
    NOW = NOW - 86401
    assert(type(g.compareOffer(2589, 3, { packs = 1, units = 3, surplus = 0, cost = 120 })) == 'string')
    assert(type(g.compareOffer(2589, 3, nil)) == 'string')
    local data = P.data('Gold')
    local count = 0
    for _ in pairs(data) do count = count + 1 end
    assert(count == 1 and type(g.price(2589, 1)) == 'string')    -- Overview: pairs(data) and pack.price(item, 1)
end)

test('Gold: Ledger, Quote history, Merchant basket and the estimator', function()
    local g = P.require('Gold')
    NOW = NOW + 60
    P.run('Gold', 'quote 2589 60')
    local data = P.data('Gold')
    local series = g.series(data[2589])
    assert(#series == 2 and series[2].cost == 60 and series[2].at == NOW)
    assert(P.run('Gold', 'history 2589'):find('2 manual quotes'))
    for _, mode in ipairs({ 'Newest', 'Movers', 'Stale' }) do
        local list, why, expiry = g.notebook(data, NOW, mode)
        assert(list, why)
        if mode ~= 'Stale' then
            assert(#list == 1 and list[1].fresh and list[1].percent == 20 and list[1].delta == 10 and #list[1].series == 2)
            assert(expiry == NOW + 86400)
        else assert(#list == 0) end
    end
    local list = g.notebook(data, NOW, 'Project', { { id = 2589, missing = 2 }, { id = 2592, missing = 1 } })
    assert(list[1].estimate == 120 and list[2].series and #list[2].series == 0)
    local rows = { { id = 2589, missing = 2, actual = 0 }, { id = 2592, missing = 0, actual = 5 } }
    local q = g.basket(rows, { known = 100 })
    has(q, { 'total', 'priced', 'short', 'at', 'untilTime', 'balance' })
    assert(rows[1].cost == 120 and rows[2].cost == 0 and q.difference == -20)
    local price, _, age = g.estimator()
    local _, cost = price(2592, 1)
    assert(cost == 1000)
    local from, deadline = age()
    assert(from == NOW and deadline > NOW)
end)

test('Analytics: start, stop and cancel through Providers.run, with Ledger, Trends and Overview', function()
    local a = P.require('Analytics')
    assert(P.run('Analytics', 'stop'):find('No interval'))
    assert(P.run('Analytics', 'start'):find('started'))
    CLOCK, MONEY = CLOCK + 600, MONEY + 1200
    assert(P.run('Analytics', 'status'):find('running'))
    assert(P.run('Analytics', 'stop'):find('recorded'))
    assert(#P.data('Analytics') == 1 and P.data('Analytics')[1].net == 1200 and P.data('Analytics')[1].duration == 600)
    assert(P.run('Analytics', 'stop'):find('No interval'))       -- Providers.run cancelled the live interval
    P.run('Analytics', 'start')
    assert(P.run('Analytics', 'cancel'):find('cancelled'))
    LOCKED = true
    assert(P.run('Analytics', 'start'):find('combat'))
    LOCKED = false
    for i = 1, 4 do P.run('Analytics', 'start') CLOCK, MONEY, NOW = CLOCK + 300, MONEY + i * 100, NOW + 400 P.run('Analytics', 'stop') end
    local data = P.data('Analytics')
    assert(a.valid(data) and #data == 5)
    assert(type(a.rate(data)) == 'string' and a.rate(data):find('ledger'))
    assert(type(a.run('status', data)) == 'string')               -- Overview calls it directly
    local r = a.windows(data, 2)
    has(r.recent, { 'first', 'used', 'count', 'seconds', 'missing', 'zero', 'rate' })
    has(r.prior, { 'first', 'used', 'count', 'seconds', 'missing', 'zero' })
    assert(r.recent.first == 4 and r.prior.first == 2)
    assert(type(a.changeText(r)) == 'string')
    assert(P.run('Analytics', 'compare'):find('change'))
end)

test('Analytics: Session goals, Session groups, Group notices, Profiler and Benchmarks', function()
    local a = P.require('Analytics')
    local data = P.data('Analytics')
    local r = a.goal(data, 5, 3000)
    has(r, { 'rows', 'count', 'used', 'seconds', 'rate', 'delta', 'met', 'peak', 'missing', 'zero', 'goal' })
    assert(r.count == 5 and r.rows[1].index == 1 and r.rows[1].value)
    local groups = a.runs(data, 900)
    assert(#groups >= 1)
    has(groups[1], { 'first', 'last', 'span', 'pause', 'elapsed', 'stats', 'rows' })
    has(groups[1].stats, { 'seconds', 'net', 'rate', 'used', 'count' })
    has(groups[1].rows[1], { 'index', 'gap', 'duration', 'amount' })
    local h = {}
    for i = 1, 12 do h[i] = { total = i == 7 and 9 or (i % 3 == 0 and 2 or nil) } end
    local act = a.activity(h)
    assert(act.index == 7 and act.peak == 9 and act.active == 5 and act.total == 17)
    local last = { frames = 100, over = 10, total = 50, timed = 4, rows = { { name = 'Field', count = 4, unknown = 0, total = 50, delivered = 20 } } }
    local prev = { frames = 100, over = 5, total = 40, timed = 4, rows = { { name = 'Field', count = 4, unknown = 0, total = 40, delivered = 10 }, { name = 'Gone', count = 1, unknown = 1, total = 0, delivered = 1 } } }
    local d = a.profileDelta(last, prev)
    assert(d.over == 5 and math.abs(d.cost - .1) < 1e-9)
    assert(a.profileDelta(nil, prev) == nil)
    local cmp = a.ownerComparison(last, prev)
    assert(#cmp.rows == 2 and cmp.rows[1].name == 'Field' and math.abs(cmp.rows[1].change - .1) < 1e-9 and cmp.rows[2].now == nil)
    assert(P.run('Analytics', 'clear'):find('confirm'))
end)

local function project()
    P.run('Workbench', 'need 2589 10 Bandages')
    P.run('Workbench', 'add 2592 2')
    P.run('Workbench', 'batch 4 2')
    P.run('Workbench', 'output 1251')
end

test('Workbench: the project board, Inspect copy and the Overview card', function()
    local w = P.require('Workbench')
    local t = P.data('Workbench')
    local summary, details, lines = w.summary(t, '')
    assert(type(summary) == 'string' and lines == nil and #details == 0)
    assert(#w.titles(t) == 0)
    assert(P.run('Workbench', ''):find('No current project'))
    project()
    t = P.data('Workbench')
    assert(w.valid(t) and t.id == 2589 and t.label == 'Bandages' and t.output == 1251)
    BAGS[2589], BAGS[2592] = 12, nil
    local steps
    summary, details, lines, steps = w.summary(t, 'cost', false, false)
    assert(#lines == 2 and details[1]:match('^Item 2589%s*·%s*') and lines[1].need == 20 and lines[1].missing == 8)
    assert(lines[2].missing == nil and lines[2].actual == nil)
    assert(steps == nil)
    local names = w.titles(t)
    assert(#names == 1 and names[1] == 'Bandages')
    -- Inspect.copy("needs") stops at an unknown count
    local _, _, rows = w.summary(t, '', false, false)
    local unknown = false
    for _, r in ipairs(rows) do if r.missing == nil then unknown = true end end
    assert(unknown)
    -- a second project and Next project
    assert(P.run('Workbench', 'need 2996 4 Wool'):find('New project'))
    t = P.data('Workbench')
    names = w.titles(t)
    assert(#names == 2 and names[1] == 'Wool' and t.projects.Bandages)
    assert(P.run('Workbench', 'use Bandages'):find('Current project'))
    t = P.data('Workbench')
    assert(t.label == 'Bandages' and t.projects.Wool and t.projects.Bandages == nil)
    assert(P.run('Workbench', 'cost'):find('Bandages'))
    assert(P.run('Workbench', 'guide'):find('Guide preview'))
end)

test('Workbench: Supplies, Market review, Quote history, Merchant basket and Pantry shopping lists', function()
    local w = P.require('Workbench')
    local t = P.data('Workbench')
    BAGS[2592] = 1
    for _, mode in ipairs({ 'Project', 'All', 'Chain', 'Active' }) do
        local rows, note, missing, unknown = w.shopping(t, mode)
        assert(rows, note)
        assert(type(note) == 'string' and type(missing) == 'number' and type(unknown) == 'number')
        for _, r in ipairs(rows) do has(r, { 'id', 'need' }) end
    end
    local rows = w.shopping(t, 'All')
    local ids = {}
    for _, r in ipairs(rows) do ids[r.id] = r.need end
    assert(ids[2589] == 20 and ids[2996] == 4 and ids[2592] == 4)
    assert(w.shopping({}, 'Project') == nil)
end)

test('Workbench: the production chain uses the recipes 16.x records (Recipe steps, chain lists)', function()
    local w = P.require('Workbench')
    RECIPES = { { char = 'Tester - Forever', recipe = 1, out = 2592, nMin = 1, reagents = { { id = 2589, need = 2 } } } }
    BAGS[2592], BAGS[2589] = 1, 12
    local t = P.data('Workbench')
    local summary, msg, lines, rows = w.chain(t, false)
    assert(rows, msg)
    assert(#rows == 2 and rows[2].output == 2592 and rows[2].batches == 3 and rows[2].inputs[1].need == 6)
    has(rows[1], { 'label', 'target', 'held', 'batches', 'produced', 'surplus', 'inputs' })
    local _, _, chainLines, steps = w.summary(t, '', false, true)
    assert(#steps == 1 and steps[1]:find('Make'))
    local need = {}
    for _, r in ipairs(chainLines) do need[r.id] = r.need end
    assert(need[2589] == 26, tostring(need[2589]))               -- 20 for the project and 6 for three crafts
    local _, _, _, scratch = w.chain(t, true)
    assert(scratch[2].batches == 4)
    assert(P.run('Workbench', 'chain'):find('Make'))
    RECIPES = {}
end)

test('Workbench: Allocation, Recipe comparison and Batch costs, with and without Gold prices', function()
    local w = P.require('Workbench')
    local t = P.data('Workbench')
    local ids = w.materialIDs(t)
    local observed = {}
    for _, id in ipairs(ids) do observed[id] = BAGS[id] end
    local result, why = w.allocate(t, w.titles(t), false, observed)
    assert(result, why)
    has(result.projects[1], { 'name', 'rows', 'covered', 'short', 'unknown', 'batches' })
    has(result.projects[1].rows[1], { 'id', 'goal', 'need', 'taken', 'missing' })
    result = w.allocate(t, w.titles(t), true, observed)
    has(result.totals, { 'known', 'priced', 'short', 'at', 'untilTime' })
    assert(result.funded)
    P.run('Workbench', 'need 2589 6 Rival')
    P.run('Workbench', 'output 1251')
    t = P.data('Workbench')
    local report, msg = w.alternatives(t, observed, true)
    assert(report, msg)
    has(report, { 'output', 'target', 'projects', 'quotes' })
    assert(#report.projects == 2 and report.projects[2].delta)
    has(report.projects[1], { 'label', 'root', 'lines', 'short', 'unknown' })
    local price = P.require('Gold').estimator()
    local a = w.batch(t, 3, nil, price)
    has(a, { 'rows', 'produced', 'capacity', 'buy', 'full', 'unit' })
    has(a.rows[1], { 'id', 'qty', 'held', 'need', 'missing', 'buy', 'full' })
    local other = t.projects[w.titles(t)[2]]
    local b = w.batch(other, 1, nil, nil)
    assert(b.rows[1].buy == 0 and b.rows[2].buy == nil and b.buy == nil)
end)

test('Workbench: Project budget and Project funding, the funding pace from Analytics intervals', function()
    local w = P.require('Workbench')
    local t = P.data('Workbench')
    for _, mode in ipairs({ 'Project', 'All', 'Chain' }) do
        local book, why = w.budget(t, mode)
        assert(book, why)
        has(book, { 'title', 'rows', 'totals' })
        has(book.totals, { 'known', 'priced', 'short', 'matched', 'unknown', 'at', 'untilTime' })
    end
    MONEY, BAGS[2589] = 10, 0
    local view, why = w.funding(t, 'Active', 10, 5)
    assert(view, why)
    has(view, { 'title', 'rows', 'totals', 'funds' })
    has(view.funds, { 'balance', 'keep', 'available', 'short', 'covered' })
    assert(view.funds.balance == 10 and view.funds.short > 0)
    assert(view.pace and view.pace.estimate > 0 and view.pace.rate > 0, view.reason)
    MONEY, VENDOR[2996], BAGS[2996] = 1e7, 5, 0
    view = w.funding(t, 'All', 0, false)
    assert(view.funds.short == 0 and view.pace == nil)
    MISSING.FantasyGlassUI_Gold = true
    P.providers.Gold = nil
    local book = w.budget(t, 'Project')
    assert(book.totals == nil and book.reason)
    MISSING.FantasyGlassUI_Gold = nil
    LOADED.FantasyGlassUI_Gold = nil
    assert(P.require('Gold'))
end)

test('Workbench: edits refuse what would break the record, and the 16.x locations request reads other characters', function()
    local w = P.require('Workbench')
    assert(P.run('Workbench', 'need 0 1 X'):find('Use'))
    assert(P.run('Workbench', 'add 123'):find('Use'))
    assert(P.run('Workbench', 'batch 0'):find('Use'))
    assert(P.run('Workbench', 'use Nobody'):find('No project'))
    OWNERS[2589] = { ['Alt - Forever'] = { bags = 3, bank = 2, guild = 0 }, ['Tester - Forever'] = { bags = 12, bank = 0, guild = 0 } }
    local msg = P.run('Workbench', 'locations')
    assert(msg:find('Alt 5'), msg)
    assert(P.run('Workbench', 'delete Rival'):find('deleted'))
    assert(w.valid(P.data('Workbench')) and P.data('Workbench').label ~= 'Rival')
end)

test('Launch: /fgui plan, gold, analytics and workbench go to the provider; projects opens only with Workbench', function()
    for cmd, key in pairs({ plan = 'Planner', gold = 'Gold', analytics = 'Analytics', workbench = 'Workbench' }) do
        local msg = P.run(key, 'help')
        assert(type(msg) == 'string' and msg:find('/fgui ' .. cmd), key .. ': ' .. tostring(msg))
    end
    F.safe = true
    assert(P.run('Gold', 'quote 1 1') == 'Unavailable in recovery.')
    F.safe = false
    -- a store written by something else is kept, and requests refuse to overwrite it
    FantasyGlassUI17Gold27DB.characters[F.character] = { [5] = 'bad' }
    assert(P.run('Gold', 'quote 5 1'):find('Unrecognised'))
    FantasyGlassUI17Gold27DB.characters[F.character] = {}
end)

print('providers17: ' .. n .. ' passed')
