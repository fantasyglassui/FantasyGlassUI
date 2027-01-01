------------------------------------------------------------------------------------------
-- (17.0) The Workbench pack as 17.0's "Workbench" provider (FantasyGlassUI_Remastered/Integration/Providers.lua).
-- 17.0's project board and its pages (Supplies, Market review, Allocation, Recipe steps, Recipe comparison, Merchant
-- basket, Batch costs, Project budget, Project funding, Account bank pantry, Shopping route, Quote history) read a
-- small list of crafting projects: a main material, more materials per batch, how many batches, and what it makes.
-- What 16.x already knows fills in the rest: the production chain uses the recipes your characters know
-- (ns.CraftRecipes16: the gold advisor's and the levelling records), "Other characters" reads where your items are
-- (ns:ItemOwners, bags, banks and mail as last seen), and prices come from the Gold provider (your quotes, then
-- 16.x vendor and auction prices). Counting and arithmetic only: nothing is crafted, bought, mailed or moved.
-- Data: FantasyGlassUI17Workbench27DB.characters[character] = the current project
--   { label, id, need, parts = { [itemID] = per batch }, target, yield, output, projects = { [label] = project } }
-- or {} before the first project.
-- (The store is declared in FantasyGlassUI_Remastered.toc, so 17.0 reads it before this pack loads.)
------------------------------------------------------------------------------------------
local F = _G.FantasyGlassUI17
if type(F) ~= "table" or type(F.providers) ~= "table" or type(F.providers.register) ~= "function" then return end

local W = {}
local PROJECTS, PARTS, DEPTH = 12, 24, 3
local floor, ceil, max, min = math.floor, math.ceil, math.max, math.min

local function old() local ns = _G.FantasyGlassUI return type(ns) == "table" and ns or nil end
local function finite(v) return type(v) == "number" and v == v and v > -math.huge and v < math.huge end
local function integer(v, lo, hi) return finite(v) and v >= lo and v <= hi and v % 1 == 0 end
local function item(v) return integer(v, 1, 2147483647) end
local function ask(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c = pcall(fn, ...)
    if ok then return a, b, c end
end
local function count(id) local C = F.client return C and C.count and C.count(id) end
local function money() local m = F.client and F.client.number and F.client.number(GetMoney) if integer(m, 0, 9e15) then return m end end
local function copper(n) return n and string.format("%.0f", n) or "?" end
local function title(id)
    local I = F.index
    local name = I and I.title and ask(I.title, id)
    if type(name) ~= "string" and F.client and F.client.method then name = F.client.get(F.client.method(_G.C_Item, "GetItemInfo"), id) end
    if type(name) == "string" then
        name = name:gsub("|", "")
        if F.clean(name, 80) then return name end
    end
    return "Item " .. id
end

local function project(p, nested)
    if type(p) ~= "table" or getmetatable(p) or not F.clean(p.label, 32) or not item(p.id) or not integer(p.need, 1, 1e6)
        or p.target ~= nil and not integer(p.target, 1, 1e6) or p.yield ~= nil and not integer(p.yield, 1, 1000)
        or p.output ~= nil and not item(p.output) or p.parts ~= nil and (type(p.parts) ~= "table" or getmetatable(p.parts)) then return false end
    for k in pairs(p) do
        if k ~= "label" and k ~= "id" and k ~= "need" and k ~= "parts" and k ~= "target" and k ~= "yield" and k ~= "output"
            and not (k == "projects" and not nested) then return false end
    end
    local n = 0
    for id, qty in pairs(p.parts or {}) do
        n = n + 1
        if n > PARTS or not item(id) or not integer(qty, 1, 1e6) then return false end
    end
    return true
end
function W.valid(t)
    if type(t) ~= "table" or getmetatable(t) then return false end
    if next(t) == nil then return true end
    if not project(t) then return false end
    if t.projects == nil then return true end
    if type(t.projects) ~= "table" or getmetatable(t.projects) then return false end
    local n = 1
    for name, p in pairs(t.projects) do
        n = n + 1
        if n > PROJECTS or not project(p, true) or p.label ~= name or name == t.label then return false end
    end
    return true
end

-- The project names, the current one first, then the others by name.
function W.titles(t)
    if not W.valid(t) or not t.id then return {} end
    local names = {}
    for name in pairs(t.projects or {}) do names[#names + 1] = name end
    table.sort(names)
    table.insert(names, 1, t.label)
    return names
end
local function all(t)
    local out = {}
    for i, name in ipairs(W.titles(t)) do out[i] = i == 1 and t or t.projects[name] end
    return out
end
local function batches(p) return ceil((p.target or 1) / (p.yield or 1)) end
-- A project's materials per batch, the main one first: { { id, per } }.
local function materials(p)
    local out, at = { { id = p.id, per = p.need } }, { [p.id] = 1 }
    local ids = {}
    for id in pairs(p.parts or {}) do ids[#ids + 1] = id end
    table.sort(ids)
    for _, id in ipairs(ids) do
        if at[id] then out[at[id]].per = out[at[id]].per + p.parts[id]
        else out[#out + 1] = { id = id, per = p.parts[id] } at[id] = #out end
    end
    return out
end
-- Requirements as an ordered list: add(id, n) keeps the first order an item is met in.
local function needs()
    local r = { list = {}, at = {} }
    function r.add(id, n)
        local i = r.at[id]
        if i then r.list[i].need = r.list[i].need + n
        else r.list[#r.list + 1] = { id = id, need = n } r.at[id] = #r.list end
    end
    return r
end
local function direct(p, r, n)
    n = n or batches(p)
    for _, m in ipairs(materials(p)) do r.add(m.id, m.per * n) end
end

-- The recipes your characters know (16.x), and the one that makes `id` (this character's first).
local function recipes()
    local ns = old()
    if not (ns and ns.CraftRecipes16) then return {} end
    local list = ask(ns.CraftRecipes16, ns.root)
    return type(list) == "table" and list or {}
end
local function maker(list, id)
    local ns = old()
    local me = ns and ask(ns.CharKey, ns)
    local best
    for _, r in ipairs(list) do
        if r.out == id and type(r.reagents) == "table" and #r.reagents > 0 then
            if r.char == me then return r end
            best = best or r
        end
    end
    return best
end

-- The production chain: craft steps for materials one of your characters can make, and what is left to gather or buy.
-- rows = { { label, output, target, held, batches, produced, surplus, inputs = { { id, per, need } } } }, the project first.
local function chain(t, scratch)
    local rows, leaves = {}, needs()
    local known = recipes()
    local held = (not scratch and t.output) and count(t.output) or 0
    local want = max(0, (t.target or 1) - (held or 0))
    local n = ceil(want / (t.yield or 1))
    local top = { label = t.label, output = t.output, target = t.target or 1, held = held or 0, batches = n,
        produced = n * (t.yield or 1), inputs = {} }
    top.surplus = top.produced - want
    rows[1] = top
    local level = needs()
    for _, m in ipairs(materials(t)) do
        top.inputs[#top.inputs + 1] = { id = m.id, per = m.per, need = m.per * n }
        if n > 0 then level.add(m.id, m.per * n) end
    end
    local left = {}                                 -- bag stock not yet used by an earlier step
    for depth = 1, DEPTH + 1 do
        local nextLevel = needs()
        for _, e in ipairs(level.list) do
            local have = left[e.id]
            if have == nil then have = scratch and 0 or count(e.id) end
            local used = have and min(have, e.need) or 0
            if have then left[e.id] = have - used end
            local short = e.need - used
            local r = short > 0 and depth <= DEPTH and maker(known, e.id)
            if r then
                local each = max(1, floor(tonumber(r.nMin) or 1))
                local crafts = ceil(short / each)
                local step = { label = "Make " .. title(e.id), output = e.id, target = short, held = used, batches = crafts,
                    produced = crafts * each, surplus = crafts * each - short, inputs = {} }
                for _, g in ipairs(r.reagents) do
                    step.inputs[#step.inputs + 1] = { id = g.id, per = g.need, need = g.need * crafts }
                    nextLevel.add(g.id, g.need * crafts)
                end
                rows[#rows + 1] = step
                leaves.add(e.id, used)
            else
                leaves.add(e.id, e.need)
            end
        end
        level = nextLevel
        if #level.list == 0 then break end
    end
    return rows, leaves.list
end

local function line(id, need)
    local actual = count(id)
    return { id = id, need = need, actual = actual, missing = actual and max(0, need - actual) or nil }
end
-- The shopping list: rows { id, need, actual, missing }, a note, how many are short and how many unknown.
function W.shopping(t, mode)
    if not W.valid(t) then return nil, "Project data unreadable. Earlier data preserved." end
    if not t.id then return nil, "Add a Workbench project first. /fgui workbench need ITEM COUNT NAME" end
    local list
    if mode == "Chain" then
        local _, leaves = chain(t)
        list = leaves
    else
        local r = needs()
        if mode == "All" then for _, p in ipairs(all(t)) do direct(p, r) end else direct(t, r) end
        list = r.list
    end
    local rows, short, unknown = {}, 0, 0
    for _, e in ipairs(list) do
        if e.need > 0 then
            local row = line(e.id, e.need)
            if row.missing == nil then unknown = unknown + 1 elseif row.missing > 0 then short = short + 1 end
            rows[#rows + 1] = row
        end
    end
    return rows, (mode or "Project") .. "   /   " .. #rows .. (#rows == 1 and " material" or " materials"), short, unknown
end
function W.materialIDs(t)
    local ids, seen = {}, {}
    if not W.valid(t) or not t.id then return ids end
    for _, p in ipairs(all(t)) do
        for _, m in ipairs(materials(p)) do
            if not seen[m.id] then seen[m.id] = true ids[#ids + 1] = m.id end
        end
    end
    return ids
end

-- Gold, for prices: loaded on demand, never in combat (Providers.require refuses then).
local function gold()
    local P = F.providers
    if P.providers.Gold then return P.providers.Gold end
    return P.require("Gold")
end
local function estimator(wanted)
    if not wanted then return nil end
    local g, why = gold()
    if not g then return nil, why or "Gold unavailable." end
    local price, reason, age = g.estimator()
    return price, reason, age, g
end
local function priced(price, id, qty)
    if qty == 0 then return 0 end
    if not price or not qty then return nil end
    local _, cost = price(id, qty)
    return cost
end

function W.summary(t, mode, allProjects, chained)
    if not W.valid(t) then return "Project data unreadable. Earlier data preserved.", {} end
    if not t.id then return "No current project. Use /fgui workbench need ITEM COUNT NAME.", {} end
    local rows = W.shopping(t, chained and "Chain" or allProjects and "All" or "Project")
    local price = mode == "cost" and estimator(true) or nil
    local details, short, unknown, total = {}, 0, 0, 0
    for i, r in ipairs(rows) do
        if r.missing == nil then unknown = unknown + 1 elseif r.missing > 0 then short = short + 1 end
        local cost = mode == "cost" and priced(price, r.id, r.missing)
        if total and cost then total = total + cost elseif mode == "cost" then total = nil end
        details[i] = "Item " .. r.id .. "   ·   " .. title(r.id) .. "   ·   " .. (r.actual or "?") .. " / " .. r.need ..
            (cost and cost > 0 and ("   ·   " .. copper(cost) .. " copper") or "")
    end
    local summary = #rows .. " materials   ·   " .. short .. " short   ·   " .. unknown .. " unknown"
    if mode == "cost" then summary = summary .. "   ·   " .. (total and (copper(total) .. " copper to buy") or "some prices unknown") end
    local steps
    if chained then
        steps = {}
        local list = chain(t)
        for i = 2, #list do
            local s = list[i]
            steps[#steps + 1] = s.label .. " × " .. s.produced .. "   (" .. s.batches .. (s.batches == 1 and " craft)" or " crafts)")
        end
    end
    return summary, details, rows, steps
end

function W.chain(t, scratch)
    if not W.valid(t) then return nil, "Project data unreadable. Earlier data preserved." end
    if not t.id then return nil, "Add a Workbench project first." end
    local rows, leaves = chain(t, scratch)
    local lines = {}
    for _, e in ipairs(leaves) do if e.need > 0 then lines[#lines + 1] = line(e.id, e.need) end end
    local msg = #rows == 1 and "No material here is one your characters can make." or (#rows - 1) .. " craft steps before the project."
    return #rows .. " steps", msg, lines, rows
end

-- Allocation: projects in the given order take from the same bag counts (observed[id]).
function W.allocate(t, order, prices, observed)
    if not W.valid(t) or not t.id then return nil, "Add a Workbench project first." end
    if type(order) ~= "table" or type(observed) ~= "table" then return nil, "Refresh the simulation." end
    local byName, goal = {}, {}
    for _, p in ipairs(all(t)) do
        byName[p.label] = p
        for _, m in ipairs(materials(p)) do goal[m.id] = (goal[m.id] or 0) + m.per * batches(p) end
    end
    local price, why, age = estimator(prices)
    local stock = {}
    for id, n in pairs(observed) do stock[id] = n end
    local result = { projects = {} }
    local known, allPriced, nPriced, nShort = 0, true, 0, 0
    for _, name in ipairs(order) do
        local p = byName[name]
        if not p then return nil, "Projects changed. Refresh the simulation." end
        local n = batches(p)
        local row = { name = name, rows = {}, covered = 0, short = 0, unknown = 0, batches = n, cost = 0 }
        for _, m in ipairs(materials(p)) do
            local need, have = m.per * n, stock[m.id]
            local r = { id = m.id, actual = observed[m.id], goal = goal[m.id], need = need }
            if have == nil then row.unknown = row.unknown + 1
            else
                r.taken = min(have, need)
                stock[m.id] = have - r.taken
                r.missing = need - r.taken
                if r.missing == 0 then row.covered = row.covered + 1 else row.short = row.short + 1 end
            end
            if price then
                r.cost = priced(price, m.id, r.missing)
                if r.missing and r.missing > 0 then
                    nShort = nShort + 1
                    if r.cost then nPriced, known = nPriced + 1, known + r.cost else allPriced = false end
                end
            end
            if row.cost and r.cost then row.cost = row.cost + r.cost else row.cost = nil end
            row.rows[#row.rows + 1] = r
        end
        result.projects[#result.projects + 1] = row
    end
    if price then
        local at, untilTime = age()
        result.totals = { known = known, total = allPriced or nil, priced = nPriced, short = nShort, at = at, untilTime = untilTime }
        local balance, sum = money(), 0
        if balance then
            result.funded = 0
            for _, row in ipairs(result.projects) do
                if not row.cost or sum + row.cost > balance then break end
                sum = sum + row.cost
                result.funded = result.funded + 1
            end
        end
    elseif prices then result.reason = why end
    return result
end

-- Recipe comparison: every project making the same output, each on its own against the same bag counts.
function W.alternatives(t, counts, prices)
    if not W.valid(t) or not t.id then return nil, "Add a Workbench project first." end
    if not t.output then return nil, "Set an output with /fgui workbench output ITEM." end
    counts = type(counts) == "table" and counts or {}
    local price, why, age = estimator(prices)
    local target = t.target or 1
    local report = { output = t.output, target = target, projects = {} }
    for _, p in ipairs(all(t)) do
        if p.output == t.output then
            local n = ceil(target / (p.yield or 1))
            local r = { label = p.label, root = { batches = n, surplus = n * (p.yield or 1) - target }, lines = {}, short = 0, unknown = 0, cost = 0 }
            for _, m in ipairs(materials(p)) do
                local need, have = m.per * n, counts[m.id]
                local l = { id = m.id, actual = have, need = need, missing = have and max(0, need - have) or nil }
                if l.missing == nil then r.unknown = r.unknown + 1 elseif l.missing > 0 then r.short = r.short + 1 end
                l.cost = price and priced(price, m.id, l.missing) or nil
                if r.cost and l.cost then r.cost = r.cost + l.cost else r.cost = nil end
                r.lines[#r.lines + 1] = l
            end
            report.projects[#report.projects + 1] = r
        end
    end
    local active = report.projects[1]
    for i = 2, #report.projects do
        local r = report.projects[i]
        if r.cost and active.cost then r.delta = r.cost - active.cost end
    end
    if price then local at, untilTime = age() report.quotes = { at = at, untilTime = untilTime }
    elseif prices then report.reason = why end
    return report
end

-- Batch costs: one project at `n` batches, with prices from `price` (Gold's estimator) when given.
function W.batch(p, n, _, price)
    if type(p) ~= "table" or not project(p, p.projects == nil) then return nil, "Project unavailable." end
    if not integer(n, 1, 10000) then return nil, "Enter 1 to 10000 batches." end
    local a = { rows = {}, produced = n * (p.yield or 1), output = p.output, buy = 0, full = 0 }
    for _, m in ipairs(materials(p)) do
        local held = count(m.id)
        local r = { id = m.id, qty = m.per, held = held, need = m.per * n }
        r.missing = held and max(0, r.need - held) or nil
        r.buy = priced(price, m.id, r.missing)
        r.full = priced(price, m.id, r.need)
        if a.buy and r.buy then a.buy = a.buy + r.buy else a.buy = nil end
        if a.full and r.full then a.full = a.full + r.full else a.full = nil end
        local can = held and floor(held / m.per)
        if a.capacity ~= false then a.capacity = can and (a.capacity and min(a.capacity, can) or can) or false end
        a.rows[#a.rows + 1] = r
    end
    if a.capacity == false then a.capacity = nil end
    if a.full and a.produced > 0 then a.unit = a.full / a.produced end
    if p.output then a.sale = priced(price, p.output, a.produced) end
    if a.sale and a.full then a.margin = a.sale - a.full end
    return a
end

local function balanceText(total)
    local m = money()
    if not m or not total then return nil end
    return "    /    " .. (m >= total and "Balance covers it" or ("Short " .. copper(total - m)))
end
-- Project budget: the shopping list priced, with the change since each item's previous quote.
function W.budget(t, mode)
    local rows, why = W.shopping(t, mode)
    if not rows then return nil, why end
    local book = { rows = rows, title = mode == "All" and "All projects" or mode == "Chain" and (t.label .. "   /   chain") or t.label }
    local price, reason, age, g = estimator(true)
    if not price then book.reason = reason return book end
    local s = { known = 0, priced = 0, short = 0, matched = 0, unknown = 0 }
    local change
    for _, r in ipairs(rows) do
        if r.missing == nil then s.unknown = s.unknown + 1 r.explanation = "Bag count unavailable."
        elseif r.missing == 0 then r.cost = 0
        else
            s.short = s.short + 1
            r.cost = priced(price, r.id, r.missing)
            if r.cost then s.priced, s.known = s.priced + 1, s.known + r.cost else r.explanation = "No recent price." end
            r.change = g.change and g.change(r.id, r.missing) or nil
            if r.change then s.matched, change = s.matched + 1, (change or 0) + r.change end
        end
    end
    for _, r in ipairs(rows) do if r.cost and s.known > 0 then r.share = r.cost / s.known end end
    s.total = s.priced == s.short or nil
    s.change = change
    s.balance = balanceText(s.known)
    s.at, s.untilTime = age()
    book.totals = s
    return book
end

-- Project funding: the priced shortages against carried copper less a reserve, and the time at a measured rate.
function W.funding(t, mode, reserve, n)
    local rows, why = W.shopping(t, mode == "All" and "All" or "Project")
    if not rows then return nil, why end
    local view = { rows = {}, title = mode == "All" and "All projects" or t.label }
    for _, r in ipairs(rows) do if r.missing ~= 0 then view.rows[#view.rows + 1] = r end end
    local price, reason, age = estimator(true)
    if not price then view.reason = reason return view end
    local total, unknown = 0, false
    for _, r in ipairs(view.rows) do
        r.cost = priced(price, r.id, r.missing)
        if r.missing == nil then unknown = true end
        if total and r.cost then total = total + r.cost else total = nil end
    end
    local at, untilTime = age()
    view.totals = { total = total, at = at, untilTime = untilTime }
    local balance = money()
    if not total then view.reason = unknown and "Some bag counts are unknown. Refresh." or "Some shortages have no recent price." return view end
    if not balance then view.reason = "Balance unavailable." return view end
    reserve = finite(reserve) and max(0, min(100, reserve)) or 0
    local keep = floor(balance * reserve / 100)
    local available = balance - keep
    view.funds = { balance = balance, keep = keep, available = available, short = max(0, total - available),
        covered = total > 0 and min(1, available / total) or 1 }
    if n and view.funds.short > 0 then
        local P = F.providers
        local a, msg = P.providers.Analytics, nil
        if not a then a, msg = P.require("Analytics") end
        local rep = a and a.goal(P.data("Analytics"), n, 0)
        if rep and rep.rate and rep.rate > 0 then view.pace = { rate = rep.rate, estimate = view.funds.short / rep.rate * 3600 }
        else view.reason = msg or "No positive net rate in the recent intervals." end
    end
    return view
end

local function parse(rest)
    local a, b, c = rest:match("^(%d+)%s+(%d+)%s*(.-)$")
    return tonumber(a), tonumber(b), c
end
local function others(t)
    local n = 0
    for _ in pairs(t.projects or {}) do n = n + 1 end
    return n
end
local function swap(t, name)
    local p = t.projects and t.projects[name]
    if not p then return nil end
    local new = {}
    for k, v in pairs(p) do new[k] = v end
    new.projects = {}
    for k, v in pairs(t.projects) do if k ~= name then new.projects[k] = v end end
    if t.id then
        local cur = {}
        for k, v in pairs(t) do if k ~= "projects" then cur[k] = v end end
        new.projects[t.label] = cur
    end
    if next(new.projects) == nil then new.projects = nil end
    return new
end
local function named(t, text)
    if t.label == text or t.projects and t.projects[text] then return text end
    text = text:lower()
    if t.label and t.label:lower() == text then return t.label end
    for name in pairs(t.projects or {}) do if name:lower() == text then return name end end
end

-- /fgui workbench ...
function W.run(args, t)
    args = type(args) == "string" and args:gsub("^%s+", ""):gsub("%s+$", "") or ""
    local cmd, rest = args:match("^(%S*)%s*(.-)$")
    cmd = cmd:lower()
    if cmd == "need" or cmd == "new" then
        local id, qty, name = parse(rest)
        if not item(id) or not integer(qty, 1, 1e6) then return "Use /fgui workbench need ITEM COUNT NAME." end
        name = name ~= "" and name or ("Project " .. (others(t) + (t.id and 2 or 1)))
        if not F.clean(name, 32) then return "Use a project name of up to 32 letters." end
        local found = named(t, name)
        if found and found ~= t.label then t = swap(t, found) end
        if found then
            t.id, t.need = id, qty
            return "Project " .. t.label .. "   /   main material " .. id .. " × " .. qty, t
        end
        if t.id and others(t) + 1 >= PROJECTS then return "Twelve projects saved. Delete one first." end
        local new = { label = name, id = id, need = qty }
        if t.id then
            local cur = {}
            for k, v in pairs(t) do if k ~= "projects" then cur[k] = v end end
            new.projects = t.projects or {}
            new.projects[t.label] = cur
        end
        return "New project " .. name .. "   /   " .. id .. " × " .. qty, new
    end
    if cmd == "use" then
        local name = named(t, rest)
        if not name then return "No project called " .. rest .. "." end
        if name == t.label then return "Already the current project." end
        return "Current project   /   " .. name, swap(t, name)
    end
    if cmd == "delete" or cmd == "remove" then
        local name = named(t, rest)
        if not name then return "No project called " .. rest .. "." end
        if name ~= t.label then
            t.projects[name] = nil
            if next(t.projects) == nil then t.projects = nil end
            return "Project " .. name .. " deleted.", t
        end
        local names = W.titles(t)
        if #names < 2 then return "Project " .. name .. " deleted.", {} end
        local new = swap(t, names[2])
        new.projects = new.projects or {}
        new.projects[name] = nil
        if next(new.projects) == nil then new.projects = nil end
        return "Project " .. name .. " deleted   /   current   " .. new.label, new
    end
    if not t.id then
        if cmd == "" or cmd == "status" then return "No current project. Use /fgui workbench need ITEM COUNT NAME." end
        return "Add a project first with /fgui workbench need ITEM COUNT NAME."
    end
    if cmd == "add" or cmd == "material" then
        local id, qty = parse(rest)
        if not item(id) or not integer(qty, 0, 1e6) then return "Use /fgui workbench add ITEM COUNT (0 removes it)." end
        if id == t.id then
            if qty == 0 then return "The main material stays. Change it with need." end
            t.need = qty
            return "Main material   " .. id .. " × " .. qty, t
        end
        t.parts = t.parts or {}
        local n = 0
        for _ in pairs(t.parts) do n = n + 1 end
        if qty > 0 and not t.parts[id] and n >= PARTS then return "24 materials per project. Remove one first." end
        t.parts[id] = qty > 0 and qty or nil
        if next(t.parts) == nil then t.parts = nil end
        return (qty > 0 and ("Material " .. id .. " × " .. qty .. " per batch") or ("Material " .. id .. " removed")), t
    end
    if cmd == "batch" then
        local a, b = rest:match("^(%d+)%s*(%d*)$")
        local target, yield = tonumber(a), tonumber(b) or 1
        if not integer(target, 1, 1e6) or not integer(yield, 1, 1000) then return "Use /fgui workbench batch TARGET [MADE_PER_BATCH]." end
        t.target, t.yield = target > 1 and target or nil, yield > 1 and yield or nil
        return "Target " .. target .. "   /   " .. yield .. " per batch   /   " .. batches(t) .. " batches", t
    end
    if cmd == "output" then
        if rest == "off" then t.output = nil return "Output cleared.", t end
        local id = tonumber(rest)
        if not item(id) then return "Use /fgui workbench output ITEM or off." end
        t.output = id
        return "Makes " .. id, t
    end
    if cmd == "" or cmd == "status" then
        local summary = W.summary(t, "")
        return t.label .. "   /   " .. summary
    end
    if cmd == "cost" then return t.label .. "   /   " .. (W.summary(t, "cost")) end
    if cmd == "chain" then
        local _, _, _, steps = W.summary(t, "", false, true)
        return #steps == 0 and "No material here is one your characters can make." or table.concat(steps, "   /   ")
    end
    if cmd == "locations" then
        local ns = old()
        if not (ns and ns.ItemOwners) then return "Other characters' items are not recorded." end
        local rows = W.shopping(t, "Project")
        local parts = {}
        local me = ask(ns.CharKey, ns)
        for _, r in ipairs(rows) do
            local owners = ask(ns.ItemOwners, ns, r.id)
            local who = {}
            for owner, o in pairs(type(owners) == "table" and owners or {}) do
                local n = type(o) == "table" and ((tonumber(o.bags) or 0) + (tonumber(o.bank) or 0) + (tonumber(o.mail) or 0)) or 0
                if owner ~= me and n > 0 and not tostring(owner):find("^guild:") then
                    who[#who + 1] = tostring(owner):gsub(" %- .*$", "") .. " " .. n
                end
            end
            table.sort(who)
            if #who > 0 then parts[#parts + 1] = title(r.id) .. ": " .. table.concat(who, ", ") end
            if #parts >= 4 then break end
        end
        return #parts > 0 and table.concat(parts, "   /   ") or "No other character holds these materials (as last seen)."
    end
    if cmd == "guide" then
        local rows = W.shopping(t, rest == "chain" and "Chain" or rest == "all" and "All" or "Project")
        local steps = {}
        for _, r in ipairs(rows) do
            if r.missing and r.missing > 0 then steps[#steps + 1] = "Get " .. r.missing .. " × " .. title(r.id) end
        end
        if #steps == 0 then return "Guide preview   /   nothing missing in bags." end
        return "Guide preview   /   " .. table.concat(steps, "   ·   ", 1, min(#steps, 6)) .. (#steps > 6 and "   ·   …" or "")
    end
    return "/fgui workbench need ITEM COUNT NAME   ·   add ITEM COUNT   ·   batch TARGET YIELD   ·   output ITEM|off   ·   use NAME   ·   delete NAME   ·   cost   ·   chain   ·   locations   ·   guide"
end
function W.dismiss() end

F.providers.register("Workbench", F.version, W)
