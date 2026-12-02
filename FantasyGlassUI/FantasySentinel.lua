-- 15.x shared data boundary, opt-in features and diagnostic services.
-- Everything Alerts and the Studio keep goes through here: S.clean takes only plain data (text without
-- control characters or "|", numbers, true/false, tables of those with simple keys, all capped), S.put
-- writes one capped section of the roadmap store (schema 1), and S.backup / S.restore keep a copy of one.
local _, ns = ...
local H, R = ns.roadmap, ns.nextRuntime
local S = { version = 1 }
ns.fantasy15 = S

local function valid(v, depth, budget, seen)
    budget.n = budget.n + 1
    if budget.n > 4096 or depth > 6 then return nil, "data limit" end
    if R.string(v) then
        budget.bytes = budget.bytes + #v
        if budget.bytes > 262144 or #v > 1024 or v:find("[%c|]") then return nil, "invalid text" end
        return v
    end
    if R.number(v) then return v end
    if not R.readable(v) then return nil, "restricted data" end
    if type(v) == "boolean" then return v end
    if type(v) ~= "table" or getmetatable(v) or seen[v] then return nil, "invalid data" end
    seen[v] = true
    local out = {}
    for k, x in pairs(v) do
        if not (H.key(k) or H.id(k)) then return nil, "invalid key" end
        local a, e = valid(x, depth + 1, budget, seen)
        if e then return nil, e end
        out[k] = a
    end
    seen[v] = nil
    return out
end
function S.clean(v) return valid(v, 0, { n = 0, bytes = 0 }, {}) end

function S.store(name)
    if not H.key(name) then return nil, "invalid section" end
    local s, e = H.store("fantasy15")
    if not s then return nil, e end
    if s.schema == nil then
        if next(s) then return nil, "unversioned data" end
        s.schema = 1
    end
    if s.schema ~= 1 then return nil, "unsupported schema" end
    if s[name] == nil then s[name] = {} end
    if not R.readable(s[name]) or type(s[name]) ~= "table" or getmetatable(s[name]) then return nil, "invalid section" end
    return s[name]
end
function S.put(section, key, value, cap)
    if not H.key(key) then return nil, "invalid key" end
    local v, e = S.clean(value)
    if e then return nil, e end
    local t, err = S.store(section)
    if not t then return nil, err end
    if t[key] == nil and H.count(t) >= (cap or 100) then return nil, "section limit" end
    t[key] = v
    return true
end

local flags = { rules = true, atlas = true, coach = true, inventory = true, ledger = true, studio = true, nexus = true, advisor = true }
function S.flag(key, on)
    if not flags[key] then return nil, "unknown feature" end
    local t, e = S.store("flags")
    if not t then return nil, e end
    if on ~= nil then
        if type(on) ~= "boolean" then return nil, "boolean required" end
        t[key] = on
    end
    return t[key] == true
end
-- (14.0) Switching Alerts (rules) or the map overlays (atlas) on or off: the one way both the command and
-- the Alerts page do it. Only out of a fight, only when asked; the flag is what the player chose.
local modules = { rules = "fg15rules", atlas = "fg15atlas" }
function S.switch(key, on)
    local id = modules[key]
    if not id then return nil, "Choose rules or atlas" end
    if R.inCombat() then return nil, "Outside combat only" end
    if on then
        local ok, e = H.enable(id)
        if not ok then return nil, e end
        H.start()
    else
        local ok, e = H.disable(id)
        if not ok then return nil, e end
    end
    return S.flag(key, on) == on
end
-- (14.0) After a reload, a feature the player switched on earlier starts again (out of a fight only).
function S.resume(key)
    local id = modules[key]
    if not id or R.inCombat() or S.flag(key) ~= true then return false end
    local state = H.modules()[id]
    if state and state.state == "on" then return true end
    local ok = H.enable(id)
    if not ok then return false end
    H.start()
    return true
end

function S.log(kind, message)
    if not H.key(kind) or not H.str(message, 200) then return nil, "invalid log" end
    local t = S.store("logs")
    if not t then return nil, "no storage" end
    H.push(t, { kind = kind, message = message, at = H.epoch() or 0 }, 100)
    return true
end
function S.report()
    local p = H.performance()
    return { version = S.version, client = R.capabilities(), mode = p.mode, fps = p.fps, modules = H.modules(), callbacks = R.stats(),
             logs = R.copy(S.store("logs") or {}), flags = R.copy(S.store("flags") or {}), scope = "local diagnostics; no automatic transmission" }
end
function S.backup(section)
    if section == "backups" then return nil, "invalid backup" end
    local t, e = S.store(section)
    if not t then return nil, e end
    return S.put("backups", section, t, 12)
end
function S.restore(section)
    if R.inCombat() or section == "backups" then return nil, "unavailable" end
    local b = S.store("backups")
    if not b or not b[section] then return nil, "no backup" end
    local c, e = S.clean(b[section])
    if e then return nil, e end
    local root = H.store("fantasy15")
    root[section] = c
    return true
end

-- (14.0) The numbers Alerts and the Studio dashboard read: one list. Each has a name, a reader (a plain number
-- or nil when the game will not say), how many of what it counts make one of what the player types (gold:
-- 10000 copper), and how it is written on a panel. The built-in four can be dashboard panels; others
-- (S.rules.provider) only feed alerts.
local sources, sourceOrder = {}, {}
local sessionStart = R.now()
function S.source(key, def)
    if not H.key(key) or type(def) ~= "table" or type(def.read) ~= "function" or sources[key] or H.count(sources) >= 32 then return nil, "invalid provider" end
    sources[key] = { key = key, label = H.str(def.label, 60) or key, unit = H.str(def.unit, 30), scale = H.num(def.scale, 1, 1e9) or 1,
                     read = def.read, show = def.show, panel = def.panel == true }
    sourceOrder[#sourceOrder + 1] = key
    return function()
        if sources[key] then
            sources[key] = nil
            for i, k in ipairs(sourceOrder) do if k == key then table.remove(sourceOrder, i); break end end
        end
    end
end
function S.sourceInfo(key) return type(key) == "string" and sources[key] or nil end
function S.sourceList()
    local a = {}
    for i, k in ipairs(sourceOrder) do a[i] = k end
    return a
end
-- Its value now (protected: a reader that fails three times in a row is paused), or nil.
function S.read(key)
    local s = S.sourceInfo(key)
    if not s then return nil end
    local ok, v = R.invoke("fg15:source:" .. key, s.read)
    return ok and R.number(v) or nil
end
-- As written on a panel or in an alert's line; nil when it can't be read.
function S.showValue(key, v)
    local s = S.sourceInfo(key)
    v = R.number(v)
    if not s or not v then return nil end
    if type(s.show) == "function" then
        local ok, text = pcall(s.show, v)
        if ok and R.string(text) then return text end
    end
    return ("%g"):format(v / s.scale)
end
local function freeBagSlots()
    local api = C_Container and C_Container.GetContainerNumFreeSlots
    local total = 0
    for bag = 0, 4 do
        local n = H.num(R.ask(api, bag), 0, 1000)
        if not n then return nil end
        total = total + n
    end
    return total
end
S.source("fps", { label = "Frame rate", unit = "fps", panel = true, read = function() return R.number(R.ask(GetFramerate)) end,
                  show = function(v) return ("%.0f"):format(v) end })
S.source("bags", { label = "Free bag slots", unit = "slots", panel = true, read = freeBagSlots, show = function(v) return tostring(v) end })
S.source("gold", { label = "Gold", unit = "gold", scale = 10000, panel = true, read = function() return R.number(R.ask(GetMoney)) end,
                   show = function(v) return ("%.2f"):format(v / 10000) end })
S.source("clock", { label = "Session time", unit = "minutes", panel = true, read = function() return math.floor(math.max(0, R.now() - sessionStart) / 60) end,
                    show = function(v) return ("%d"):format(v) end })

-- (14.0) The one check for a layout of panels, used by FantasyUIStudio (S.studio.layout) and the Studio designer
-- (S.workbench): at most 16 panels, each a simple id once, inside the 0..1 square. opts: fewest (panels at
-- least), least (smallest width or height, a share), kinds (allowed panel kinds; the kind is then kept).
function S.layoutCheck(panels, opts)
    opts = type(opts) == "table" and opts or {}
    local least = opts.least or 0.01
    if type(panels) ~= "table" or #panels > 16 or #panels < (opts.fewest or 0) then return nil, "invalid layout" end
    local out, seen = {}, {}
    for _, p in ipairs(panels) do
        if type(p) ~= "table" or not H.key(p.id) or seen[p.id] or (opts.kinds and not opts.kinds[p.kind])
            or not H.num(p.x, 0, 1) or not H.num(p.y, 0, 1) or not H.num(p.w, least, 1) or not H.num(p.h, least, 1)
            or p.x + p.w > 1.000001 or p.y + p.h > 1.000001 then
            return nil, "invalid panel"
        end
        seen[p.id] = true
        out[#out + 1] = { id = p.id, kind = opts.kinds and p.kind or nil, x = p.x, y = p.y, w = p.w, h = p.h }
    end
    return out
end
-- Which panels overlap: a list of { first = id, second = id }.
function S.overlaps(panels)
    local out = {}
    for i, p in ipairs(panels or {}) do
        for j = i + 1, #panels do
            local q = panels[j]
            if p.x < q.x + q.w and q.x < p.x + p.w and p.y < q.y + q.h and q.y < p.y + p.h then out[#out + 1] = { first = p.id, second = q.id } end
        end
    end
    return out
end
