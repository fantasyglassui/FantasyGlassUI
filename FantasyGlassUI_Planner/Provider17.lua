local ns = _G.FantasyGlassUI
if type(ns) ~= "table" then return end
------------------------------------------------------------------------------------------
-- (17.0) The planner pack as 17.0's "Planner" provider (FantasyGlassUI_Remastered/Integration/Providers.lua).
-- 17.0 follows a short list of stops (a name and a place on a map) with a cursor: the field panel's route guide,
-- Route progress, Map visits, Route order, Route sections, Compass, Atlas, Map floors, Quest objectives and the
-- shopping route read it. The list is filled from what 16.x already has: /fgui plan import copies the route you
-- follow (the planned route, or a written guide) from the stop you are on, with each step's place; a quest bookmark
-- or your pin from the 17.0 journal; or /fgui plan add NAME where you stand. Reordering only ever moves stops you
-- have not reached. Nothing here moves, clicks or targets anything for the player.
-- Data: FantasyGlassUI17Planner27DB.characters[character] = { { name, map, x, y, questID? }, ..., previous = {...}? }
-- and .progress[character] = { index = the current stop } (Providers.lua keeps them side by side).
-- (The store is declared in FantasyGlassUI_Remastered.toc, so 17.0 reads it before this pack loads.)
------------------------------------------------------------------------------------------
local F = _G.FantasyGlassUI17

local P = {}
local STOPS = 40
local max, min, sqrt = math.max, math.min, math.sqrt
local pending                                   -- progress that the running request asks for (extension takes it)
local preview                                   -- Route sections' proposal: { ref, source, after, order, edges, runs, improved }
local draftOrder                                -- Route order's draft once reviewed: { ref, order }

local function old() local ns = _G.FantasyGlassUI return type(ns) == "table" and ns or nil end
local function finite(v) return type(v) == "number" and v == v and v > -math.huge and v < math.huge end
local function integer(v, lo, hi) return finite(v) and v >= lo and v <= hi and v % 1 == 0 end
local function clean(s, n) return F.clean and F.clean(s, n) end
local function ask(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c = pcall(fn, ...)
    if ok then return a, b, c end
end
-- A name the journal and the studio accept: no escape codes or bars, at most `n` bytes, never half a letter.
local function tidy(s, n)
    if type(s) ~= "string" then return nil end
    s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("[%z\1-\31\127|]", " ")
    s = s:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
    if #s > n then s = s:sub(1, n):gsub("[\192-\255][\128-\191]*$", ""):gsub(" $", "") end
    if clean(s, n) then return s end
end

local function stop(s)
    if type(s) ~= "table" or getmetatable(s) or not clean(s.name, 48) or not integer(s.map, 1, 1e8)
        or not finite(s.x) or not finite(s.y) or s.x < 0 or s.x > 1 or s.y < 0 or s.y > 1
        or s.questID ~= nil and not integer(s.questID, 1, 2147483647) then return false end
    for k in pairs(s) do if k ~= "name" and k ~= "map" and k ~= "x" and k ~= "y" and k ~= "questID" then return false end end
    return true
end
local function list(t)
    local n = 0
    for k, s in pairs(t) do
        if k ~= "previous" then
            n = n + 1
            if not integer(k, 1, STOPS) or not stop(s) then return false end
        end
    end
    return n == #t
end
function P.valid(t)
    if type(t) ~= "table" or getmetatable(t) or not list(t) then return false end
    local p = t.previous
    return p == nil or type(p) == "table" and not getmetatable(p) and p.previous == nil and list(p)
end

local function store()
    local db = _G.FantasyGlassUI17Planner27DB
    return type(db) == "table" and not getmetatable(db) and db or nil
end
local function saved()
    local db = store()
    local p = db and type(db.progress) == "table" and db.progress[F.character]
    return type(p) == "table" and integer(p.index, 1, STOPS + 1) and p.index or 1
end
local function same(a, b)
    return a.name == b.name and a.map == b.map and a.x == b.x and a.y == b.y and a.questID == b.questID
end
function P.sameRoute(a, b)
    if type(a) ~= "table" or type(b) ~= "table" or #a ~= #b then return false end
    for i = 1, #a do if type(a[i]) ~= "table" or type(b[i]) ~= "table" or not same(a[i], b[i]) then return false end end
    return true
end

-- The current stop: 1 to #t, or #t + 1 once every stop is visited.
function P.journey(t)
    if not P.valid(t) then return nil, "Route unavailable. Earlier data preserved." end
    if #t == 0 then return nil, "No saved stops. Use /fgui plan import or /fgui plan add NAME." end
    return min(saved(), #t + 1)
end
local function dist(a, b)
    if not a or not b or a.map ~= b.map then return nil end
    local dx, dy = a.x - b.x, a.y - b.y
    return sqrt(dx * dx + dy * dy)
end
function P.leg(t, i)
    local s = t and t[i]
    if not s then return "" end
    local prev = t[i - 1]
    local text = "Stop " .. i .. " / " .. #t
    if not prev then return text .. "   ·   First stop" end
    local d = dist(prev, s)
    if not d then return text .. "   ·   Map change from " .. prev.map end
    return text .. string.format("   ·   %.1f%% from stop %d", 100 * d, i - 1)
end

-- Progress changes go through Providers.run, so they keep its checks (recovery, combat, another character).
local function request(args)
    local msg = F.providers.run("Planner", args)
    return msg
end
function P.advance(t, index, op)
    if t ~= F.providers.data("Planner") or P.journey(t) ~= index then return nil, "Route changed. Refresh first." end
    if op ~= "done" and op ~= "undo" and op ~= "reset" then return nil, "Unknown change." end
    local msg = request("visit " .. op)
    local now = F.providers.data("Planner")
    local index2 = P.journey(now)
    if not index2 or index2 == index and op ~= "reset" then return nil, msg end
    return index2
end

-- Map visits: each run of stops on one map.
function P.visits(t)
    local index, why = P.journey(t)
    if not index then return nil, why end
    local v = { ref = t, order = t, index = index, visits = {} }
    local cur
    for i, s in ipairs(t) do
        if not cur or cur.map ~= s.map then
            cur = { map = s.map, first = i, last = i, done = 0, remaining = 0, length = 0 }
            v.visits[#v.visits + 1] = cur
        else
            local d = dist(t[i - 1], s) or 0
            cur.length = cur.length + d
            if i > index then cur.remaining = cur.remaining + d end
        end
        cur.last = i
        if i < index then cur.done = cur.done + 1 end
        if i == index then v.active = #v.visits end
    end
    return v
end
function P.advanceVisit(v)
    if type(v) ~= "table" or not v.active then return nil, "Route complete." end
    return P.advance(v.ref, v.index, "done")
end

-- Stops on the map you are on, nearest first (Compass).
function P.nearby(t, map, x, y)
    local out = {}
    if not P.valid(t) or not map then return out end
    local here = { map = map, x = x or 0, y = y or 0 }
    for _, s in ipairs(t) do
        if s.map == map then
            local heading = F.field and F.field.vector and F.field.vector(s, map, x, y)
            out[#out + 1] = { point = s, heading = heading or "?", d = dist(s, here) or 0 }
        end
    end
    table.sort(out, function(a, b) if a.d ~= b.d then return a.d < b.d end return a.point.name < b.point.name end)
    for _, r in ipairs(out) do r.d = nil end
    return out
end

-- A quest bookmark saved in the 17.0 journal's places, ready to append.
function P.bookmark(t, questID)
    if not P.valid(t) or not integer(questID, 1, 2147483647) then return nil, "Route or quest unavailable." end
    if #t >= STOPS then return nil, "Route full. Remove a stop first." end
    local j = F.journal and F.journal.get and F.journal.get()
    for _, p in ipairs(j and j.places or {}) do
        if p.questID == questID and p.source == "Quest" then
            return { name = p.label, map = p.map, x = p.x, y = p.y, questID = questID }
        end
    end
    return nil, "Save a bookmark for this quest first (Compass › Save here)."
end

-- The remaining length of `t` from `cursor`, along same-map legs only.
local function remaining(t, cursor)
    local sum = 0
    for i = max(2, cursor + 1), #t do sum = sum + (dist(t[i - 1], t[i]) or 0) end
    return sum
end
local function visitOf(t)
    local section, n = {}, 0
    for i, s in ipairs(t) do
        if i == 1 or t[i - 1].map ~= s.map then n = n + 1 end
        section[i] = n
    end
    return section
end

-- Route order: a draft of the order (indices into the saved route) that Reorder moves about.
function P.orderDraft()
    local t = F.providers.data("Planner")
    local cursor, why = P.journey(t)
    if not cursor then return nil, why end
    draftOrder = nil
    local order = {}
    for i = 1, #t do order[i] = i end
    return { ref = t, route = F.copy(t), cursor = cursor, order = order, section = visitOf(t) }
end
local function current(d)
    local t = F.providers.data("Planner")
    return type(d) == "table" and d.ref == t and P.sameRoute(t, d.route) and P.journey(t) == d.cursor and t
end
function P.orderPreview(d)
    local t = current(d)
    if not t then return nil end
    local stops, changed = {}, 0
    for i, k in ipairs(d.order) do
        stops[i] = t[k]
        if k ~= i then changed = changed + 1 end
    end
    return { stops = stops, changed = changed, before = remaining(t, d.cursor), after = remaining(stops, d.cursor) }
end
function P.commitOrder(d, reviewed)
    local view = P.orderPreview(d)
    if not view or not P.sameRoute(view.stops, reviewed) then return nil, "The route changed. Refresh to edit again." end
    for i = 1, d.cursor - 1 do if d.order[i] ~= i then return nil, "Visited stops cannot move." end end
    draftOrder = { ref = d.ref, order = F.copy(d.order) }
    local msg = request("order confirm")
    draftOrder = nil
    if F.providers.data("Planner") == d.ref then return nil, msg end
    return true, msg
end

-- Route sections: within each visit, shorten the pending stops' order, keeping the visit's ends where they are.
local function shortest(t, ids)
    -- Nearest neighbour from the first, the last kept fixed, then 2-opt on the inner stops.
    local first, last = ids[1], ids[#ids]
    local left, path = {}, { first }
    for i = 2, #ids - 1 do left[#left + 1] = ids[i] end
    while #left > 0 do
        local best, bi
        for i, k in ipairs(left) do
            local d = dist(t[path[#path]], t[k]) or 0
            if not best or d < best then best, bi = d, i end
        end
        path[#path + 1] = table.remove(left, bi)
    end
    path[#path + 1] = last
    local function len(p) local s = 0 for i = 2, #p do s = s + (dist(t[p[i - 1]], t[p[i]]) or 0) end return s end
    local better = true
    while better do
        better = false
        for i = 2, #path - 2 do
            for j = i + 1, #path - 1 do
                local a, b, c, e = t[path[i - 1]], t[path[i]], t[path[j]], t[path[j + 1]]
                if (dist(a, c) or 0) + (dist(b, e) or 0) < (dist(a, b) or 0) + (dist(c, e) or 0) - 1e-9 then
                    local k, m = i, j
                    while k < m do path[k], path[m] = path[m], path[k] k, m = k + 1, m - 1 end
                    better = true
                end
            end
        end
    end
    return path, len(path), len(ids)
end
function P.sections(t, fresh)
    preview = nil
    local cursor, why = P.journey(t)
    if not cursor then return why end
    if cursor > #t then return "Route complete. Nothing left to order." end
    local order, edges, runs, improved = {}, {}, 0, 0
    for i = 1, #t do order[i] = i end
    local i = cursor
    while i <= #t do
        local j = i
        while j < #t and t[j + 1].map == t[i].map do j = j + 1 end
        edges[i], edges[j] = true, true
        if j - i >= 3 then
            runs = runs + 1
            local ids = {}
            for k = i, j do ids[#ids + 1] = k end
            local path, after, before = shortest(t, ids)
            if after < before - 1e-9 then
                improved = improved + 1
                for k, id in ipairs(path) do order[i + k - 1] = id end
            end
        end
        i = j + 1
    end
    if improved == 0 then
        return runs == 0 and "No visit has four or more pending stops to reorder." or "The saved order is already the shortest found."
    end
    local after = {}
    for k, id in ipairs(order) do after[k] = t[id] end
    preview = { ref = t, source = t, after = after, order = order, edges = edges, runs = runs, improved = improved }
    return improved .. " / " .. runs .. " sections can be shorter."
end
function P.preview() return preview end
function P.discard(v) if v == nil or v == preview then preview = nil end end
function P.dismiss() preview, draftOrder = nil, nil end

-- Shopping route: guide steps for chosen shortages, in route order, appended to the 17.0 journal by the page.
local function title(id)
    local I = F.index
    local name = I and I.title and ask(I.title, id)
    return tidy(type(name) == "string" and name or nil, 40) or ("Item " .. id)
end
function P.errands(t, rows, chosen)
    if not P.valid(t) or type(rows) ~= "table" or type(chosen) ~= "table" then return nil, "Route or project unavailable." end
    local T = F.travel
    local d = T and T.new and T.new()
    if not d then return nil, "Journal unavailable." end
    local plan = { steps = {}, draft = d, stops = F.copy(t) }
    for k, s in ipairs(t) do
        for _, r in ipairs(rows) do
            if chosen[r.id] == k and integer(r.missing, 1, 1e9) then
                local label = tidy("Buy " .. r.missing .. " × " .. title(r.id) .. " at " .. s.name, 100)
                if label then plan.steps[#plan.steps + 1] = { label = label, stop = k, id = r.id } end
            end
        end
    end
    if #plan.steps == 0 then return nil, "Choose a stop for at least one shortage." end
    if #d.j.steps + #plan.steps > 50 then return nil, "The guide holds 50 steps. Remove some first." end
    for _, e in ipairs(plan.steps) do
        d.j.steps[#d.j.steps + 1] = e.label
        d.j.origins[#d.j.steps] = "Planner"
    end
    d.dirty = true
    return plan
end

-- The route you follow in 16.x (the planned route, a trip or a written guide), from the step you are on.
local function imported()
    local ns = old()
    local st = ns and ask(ns.GuideState)
    if type(st) ~= "table" or st.name == nil then return nil, "Follow a planned route or a guide first (/fgui guide)." end
    local guide = ask(ns.GuideGet, ns, st.name)
    local steps = type(guide) == "table" and type(guide.steps) == "table" and guide.steps
    if not steps then return nil, "The guide you follow has no steps." end
    local out = {}
    for i = max(1, tonumber(st.at) or 1), #steps do
        local s = steps[i]
        if type(s) == "table" and integer(s.map, 1, 1e8) and finite(s.x) and finite(s.y) and s.x >= 0 and s.x <= 100 and s.y >= 0 and s.y <= 100 then
            local name = tidy(ask(ns.GuideStepBase, s) or s.text, 48) or ("Step " .. i)
            local q = integer(s.quest, 1, 2147483647) and s.quest or nil
            local row = { name = name, map = s.map, x = s.x / 100, y = s.y / 100, questID = q }
            local prev = out[#out]
            if not (prev and same(prev, row)) then out[#out + 1] = row end
            if #out >= STOPS then break end
        end
    end
    if #out == 0 then return nil, "No steps with a place ahead in the guide you follow." end
    return out
end

local function here(name)
    local C = F.client
    local map, x, y = C.position()
    if not map then return nil, "Current position unknown." end
    return { name = name, map = map, x = x, y = y }
end
local function replaced(t, new, index)
    local keep = {}
    for i, s in ipairs(t) do keep[i] = s end
    new.previous = #keep > 0 and keep or nil
    pending = { index = index or 1 }
    return new
end
local function apply(t, order)
    local new = {}
    for i, k in ipairs(order) do new[i] = F.copy(t[k]) end
    return replaced(t, new, saved())
end

-- /fgui plan ...
function P.run(args, t)
    pending = nil
    args = type(args) == "string" and args:gsub("^%s+", ""):gsub("%s+$", "") or ""
    local cmd, rest = args:match("^(%S*)%s*(.-)$")
    cmd = cmd:lower()
    local index = min(saved(), #t + 1)
    if cmd == "" or cmd == "status" then
        if #t == 0 then return "No saved stops. Use /fgui plan import or /fgui plan add NAME." end
        local s = t[index]
        return s and ("Stop " .. index .. " / " .. #t .. "   " .. s.name .. "   ·   " .. F.travel.coordinates(s)) or "Route complete."
    elseif cmd == "visit" then
        if #t == 0 then return "No saved stops." end
        local n = rest == "done" and index + 1 or rest == "undo" and index - 1 or rest == "reset" and 1 or nil
        if not n then return "Unknown change." end
        if n < 1 or n > #t + 1 then return rest == "done" and "Route complete." or "Already at the first stop." end
        pending = { index = n }
        return n > #t and "Route complete." or ("Current stop " .. n .. " / " .. #t), t
    elseif cmd == "add" then
        local name = tidy(rest, 48)
        if not name then return "Use /fgui plan add NAME (up to 48 letters)." end
        if #t >= STOPS then return "Route full. Remove a stop first." end
        local s, why = here(name)
        if not s then return why end
        t[#t + 1] = s
        pending = { index = index }
        return "Stop " .. #t .. " added   /   " .. name, t
    elseif cmd == "pin" then
        local j = F.journal and F.journal.get and F.journal.get()
        local p = j and j.pin
        if not p then return "No personal pin. Set one with /fgui pin." end
        if #t >= STOPS then return "Route full. Remove a stop first." end
        t[#t + 1] = { name = p.label, map = p.map, x = p.x, y = p.y }
        pending = { index = index }
        return "Pin copied to stop " .. #t .. ".", t
    elseif cmd == "bookmark" then
        local id, confirm = rest:match("^(%d+)%s*(%a*)$")
        local s, why = P.bookmark(t, tonumber(id))
        if not s then return why end
        if confirm ~= "confirm" then return "Append " .. s.name .. "? Use /fgui plan bookmark " .. id .. " confirm." end
        t[#t + 1] = s
        pending = { index = index }
        return "Bookmark added as stop " .. #t .. ". Earlier visits stay completed.", t
    elseif cmd == "import" then
        local new, why = imported()
        if not new then return why end
        if #t > 0 and rest ~= "confirm" then
            return "Replace " .. #t .. " saved stops with " .. #new .. " from the guide you follow? Use /fgui plan import confirm."
        end
        return #new .. " stops copied from the guide you follow. /fgui plan undo puts back the earlier list.", replaced(t, new, 1)
    elseif cmd == "remove" then
        local n = tonumber(rest)
        if not integer(n, 1, #t) then return "Use /fgui plan remove STOP_NUMBER." end
        local name = t[n].name
        local new = {}
        for i, s in ipairs(t) do if i ~= n then new[#new + 1] = s end end
        return "Stop " .. n .. " removed   /   " .. name, replaced(t, new, n < index and index - 1 or index)
    elseif cmd == "clear" then
        if rest ~= "confirm" then return "Remove every stop? Use /fgui plan clear confirm." end
        return "Route cleared. /fgui plan undo puts it back.", replaced(t, {}, 1)
    elseif cmd == "undo" then
        local p = t.previous
        if not p or #p == 0 then return "No earlier route to restore." end
        local new = F.copy(p)
        pending = { index = min(index, #new + 1) }
        return "Earlier route restored   /   " .. #new .. " stops.", new
    elseif cmd == "order" and rest == "confirm" then
        local d = draftOrder
        draftOrder = nil
        if not d or d.ref ~= F.providers.data("Planner") or #d.order ~= #t then return "Order expired. Refresh to edit again." end
        return "Order saved. Visited stops are unchanged.", apply(t, d.order)
    elseif cmd == "apply" then
        local v = preview
        preview = nil
        if not v or v.ref ~= F.providers.data("Planner") or #v.order ~= #t then return "Preview expired. Refresh to compare again." end
        return "Shorter order applied to " .. v.improved .. (v.improved == 1 and " section." or " sections.") .. " /fgui plan undo restores it.", apply(t, v.order)
    elseif cmd == "suggest" then
        local msg = P.sections(t, true)
        preview = nil
        return msg .. "   Review it in Atlas › Route sections."
    elseif cmd == "guide" then
        local s = t[index]
        if not s then return #t == 0 and "No saved stops." or "Route complete." end
        local T = F.travel
        local d = T and T.new and T.new()
        if not d then return "Journal unavailable." end
        if #d.j.steps >= 50 then return "The guide holds 50 steps. Remove some first." end
        d.j.steps[#d.j.steps + 1] = tidy("Go to " .. s.name .. " (" .. T.coordinates(s) .. ")", 100) or ("Go to stop " .. index)
        d.j.origins[#d.j.steps] = "Planner"
        d.dirty = true
        local ok, why = T.commit(d)
        return ok and ("Stop " .. index .. " added to your guide.") or why
    elseif cmd == "list" then
        if #t == 0 then return "No saved stops." end
        local parts = {}
        for i = index, min(#t, index + 4) do parts[#parts + 1] = i .. " " .. t[i].name end
        return table.concat(parts, "   /   ")
    end
    return "/fgui plan   ·   import   ·   add NAME   ·   pin   ·   remove N   ·   undo   ·   list   ·   guide   ·   suggest   ·   clear confirm"
end

-- Providers.run: the candidate's progress (the stop it asks for, or the same stop clamped to the new list).
function P.extension(data, candidate)
    local p = pending
    pending = nil
    if not P.valid(candidate) then return false, "Route rejected." end
    local index = p and p.index or min(saved(), #candidate + 1)
    return true, { index = max(1, min(index, #candidate + 1)) }
end

if type(F) == "table" and type(F.providers) == "table" and type(F.providers.register) == "function" then
    F.providers.register("Planner", F.version, P)
end
ns.FolderFileDone("planner", "Provider17.lua")
