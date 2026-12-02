-- (14.0) Saved data for the newer tools: each part checked against its schema before use, histories with
-- a cap and a retention, backups that need CONFIRM to restore. Older saved data is never replaced.
local _, ns = ...
local R = ns.nextRuntime
local D = { version = 1 }
ns.integrationData = D
local function plain(v) return R.readable(v) and type(v) == "table" and getmetatable(v) == nil end
local function key(v) return R.string(v) and #v > 0 and #v <= 200 and not v:find("%c") end
function D.section(parent, name, versionKey, version, create)
    if not plain(parent) or not key(name) then return nil, "storage unavailable" end
    local s = rawget(parent, name)
    if not R.readable(s) then return nil, "restricted storage" end
    if s == nil and create then
        s = versionKey and { [versionKey] = version } or {}
        parent[name] = s
    end
    if not plain(s) or (versionKey and R.number(rawget(s, versionKey)) ~= version) then
        return nil, "unsupported storage schema"
    end
    return s
end
-- Bounded exact copies, never silently drop malformed values. Saved-variable text may contain guide delimiters.
function D.copy(v)
    local seen, n, bytes = {}, 0, 0
    local function walk(x, depth)
        n = n + 1
        if n > 45000 or depth > 12 or not R.readable(x) then error("data limit") end
        local t = type(x)
        if t == "string" then
            bytes = bytes + #x
            if bytes > 524288 then error("text limit") end
            return x
        end
        if t == "boolean" then return x end
        if R.number(x) then return x end
        if not plain(x) or seen[x] then error("invalid data") end
        seen[x] = true
        local out = {}
        for k, y in pairs(x) do
            if not R.readable(k) or (type(k) ~= "string" and not R.number(k)) then error("invalid key") end
            out[walk(k, depth + 1)] = walk(y, depth + 1)
        end
        seen[x] = nil
        return out
    end
    local ok, out = pcall(walk, v, 0)
    if ok then return out, n, bytes end
    return nil, "invalid or oversized data"
end
function D.store(name, create)
    local root, e = D.section(ns.root, "integration", "schema", 1, create)
    if not root then return nil, e end
    if name then return D.section(root, name, nil, nil, create) end
    return root
end
local caps = { characters = 40, guideVersions = 20 }
local function count(t)
    local n = 0
    for _ in pairs(t) do
        n = n + 1
        if n > 10000 then break end
    end
    return n
end
function D.get(name, id, create)
    if not caps[name] or not key(id) then return nil, "invalid section or key" end
    local s, e = D.store(name, create)
    if not s then return nil, e end
    if not R.readable(rawget(s, id)) then return nil, "restricted record" end
    if s[id] == nil and create and count(s) >= caps[name] then return nil, "section full" end
    return D.section(s, id, nil, nil, create)
end
function D.retention(name)
    local p = D.store("preferences", false)
    local n = p and R.number(p[name])
    local max = name == "guideVersions" and 10 or 60
    return n and n >= 1 and n <= max and math.floor(n) or (name == "guideVersions" and 5 or 30)
end
function D.setRetention(name, n)
    n = R.number(n)
    if not (name == "characters" or name == "guideVersions") or not n or n < 1 or n > (name == "guideVersions" and 10 or 60) or n ~= math.floor(n) or R.inCombat() then
        return false
    end
    local p = D.store("preferences", true)
    if not p then return false end
    p[name] = n
    return true  -- applied only on next append
end
function D.append(name, id, value, replaceDay)
    local copy = D.copy(value)
    if not plain(copy) then return false end
    local a = D.get(name, id, true)
    if not a then return false end
    local cap = D.retention(name)
    if #a > 90 then return false end
    for k, v in pairs(a) do
        if not R.number(k) or k ~= math.floor(k) or k < 1 or k > #a or not plain(v) then return false end
    end  -- do not rewrite unexpectedly oversized storage
    local old = a[#a]
    if old ~= nil and not plain(old) then return false end
    if replaceDay and plain(old) and old.day == copy.day then
        a[#a] = copy
    else
        a[#a + 1] = copy
    end
    while #a > cap do table.remove(a, 1) end
    return true
end
function D.history(name, id)
    local a = D.get(name, id, false)
    return a and D.copy(a) or {}
end
function D.forgetCharacter(id)
    for _, name in ipairs({ "characters", "weekly" }) do
        local t = D.store(name, false)
        if t then t[id] = nil end
    end
    local u = D.store("compactionUndo", false)
    if u and type(u.latest) == "table" and u.latest.id == id then u.latest = nil end
    local b = D.store("backups", false)
    if b then
        for _, name in ipairs({ "characters", "weekly" }) do
            if plain(b[name]) then
                b[name][id] = nil
                local h = D.store("backupChecksums", false)
                if h and D.digest then h[name] = D.digest(b[name]) end
            end
        end
    end
end
-- Explicit local backup/export. No network, no implicit restoration or cleanup of existing systems.
local managed = { characters = true, guideVersions = true, preferences = true, weekly = true }
function D.backup(name)
    if not managed[name] or R.inCombat() then return false end
    local t = D.store(name, false)
    if not t then return false end
    local c = D.copy(t)
    if not c then return false end
    local b = D.store("backups", true)
    local h = D.store("backupChecksums", true)
    local digest = D.digest and D.digest(c)
    if not b or not h or not digest then return false end
    b[name] = c
    h[name] = digest
    return true
end
function D.restore(name, confirm)
    if not managed[name] or confirm ~= "CONFIRM" or R.inCombat() then return false end
    local root = D.store(nil, false)
    local b = D.store("backups", false)
    if not root or not b or not plain(b[name]) then return false end
    local copy = D.copy(b[name])
    local h = D.store("backupChecksums", false)
    if not copy or (h and h[name] ~= nil and D.digest(copy) ~= h[name]) then return false end
    -- Do not replace damaged or changed schema; retain a copy of current valid records.
    local current = root[name]
    if current ~= nil and not plain(current) then return false end
    local old = current and D.copy(current)
    if current and not old then return false end
    if not h then
        h = D.store("backupChecksums", true)
        if not h then return false end
    end
    root[name] = copy
    b[name] = old
    h[name] = old and D.digest(old) or nil
    return true
end
function D.report()
    local out = {}
    for name in pairs(managed) do
        local t = D.store(name, false)
        if t then
            local _, nodes, bytes = D.copy(t)
            out[#out + 1] = {
                name = name,
                count = count(t),
                nodes = type(nodes) == "number" and nodes or nil,
                textBytes = bytes,
            }
        end
    end
    table.sort(out, function(a, b) return a.name < b.name end)
    return out
end

-- Stable integrity token for bounded local data. This is accidental-corruption detection,
-- not a cryptographic signature. Never use it to authenticate third-party content.
function D.digest(value)
    local c = D.copy(value)
    if c == nil then return nil end
    local h = 1
    local function feed(s)
        for i = 1, #s do h = (h * 131 + s:byte(i)) % 2147483647 end
    end
    local function visit(v)
        local t = type(v)
        if t ~= "table" then
            local s = t == "number" and ("%.17g"):format(v) or tostring(v)
            feed(t .. ":" .. #s .. ":")
            feed(s)
            return
        end
        local keys = {}
        for k in pairs(v) do keys[#keys + 1] = k end
        table.sort(keys, function(a, b)
            if type(a) ~= type(b) then return type(a) < type(b) end
            return a < b
        end)
        feed("{")
        for _, k in ipairs(keys) do
            visit(k)
            visit(v[k])
        end
        feed("}")
    end
    visit(c)
    return ("%08x"):format(h)
end
-- Explicit, bounded weekly compaction of older character snapshots. No estimate of missing days.
-- Preview returns a token tied to the exact input; apply rejects stale previews or damaged storage.
function D.compactPreview(id, keep)
    keep = R.number(keep)
    if not key(id) or not keep or keep ~= math.floor(keep) or keep < 1 or keep > 60 then
        return nil, "invalid selection"
    end
    local history = D.get("characters", id, false)
    if not history then return nil, "no history" end
    local a = D.copy(history)
    if not a or #a > 90 then return nil, "invalid history" end
    for k, v in pairs(a) do
        if not R.number(k) or k ~= math.floor(k) or k < 1 or k > #a or not plain(v) then
            return nil, "invalid history"
        end
    end
    local remove = #a - keep
    if remove <= 0 then return nil, "nothing to compact" end
    local root = D.store(nil, false)
    local existing = rawget(root, "weekly")
    if existing ~= nil and not plain(existing) then return nil, "invalid archive" end
    local old = existing and rawget(existing, id)
    if old ~= nil and not plain(old) then return nil, "invalid archive" end
    local weeks = old and D.copy(old) or {}
    if old and not weeks then return nil, "invalid archive" end
    local before = 0
    for _, v in pairs(weeks) do
        if not plain(v) or not R.number(v.samples) or v.samples < 1 then return nil, "invalid archive" end
        before = before + 1
    end
    local fields = { "level", "ilvl", "rested", "gold" }
    local lastDay = -1
    for i, row in ipairs(a) do
        if not plain(row) or not R.number(row.day) or row.day ~= math.floor(row.day) or row.day <= lastDay or row.day < 0 or not R.number(row.at) then
            return nil, "invalid daily snapshots"
        end
        lastDay = row.day
        if i <= remove then
            for k in pairs(row) do
                if not ({ day = true, at = true, level = true, ilvl = true, rested = true, gold = true })[k] then
                    return nil, "unknown daily fields; preserve raw record"
                end
            end
            local week = math.floor(row.day / 7)
            local w = weeks[week]
            if not w then
                w = { samples = 0, firstDay = row.day, lastDay = row.day, metrics = {} }
                weeks[week] = w
            end
            if not plain(w.metrics) or not R.number(w.lastDay) or not R.number(w.firstDay) or (w.samples > 0 and row.day <= w.lastDay) then
                return nil, "overlapping or damaged archive"
            end
            w.samples = w.samples + 1
            w.lastDay = row.day
            for _, k in ipairs(fields) do
                local v = R.number(row[k])
                if v then
                    local m = w.metrics[k]
                    if not m then
                        m = { first = v, last = v, min = v, max = v, n = 1 }
                        w.metrics[k] = m
                    else
                        if not plain(m) or not R.number(m.first) or not R.number(m.last) or not R.number(m.min) or not R.number(m.max) or not R.number(m.n) then
                            return nil, "invalid archive metrics"
                        end
                        m.last = v
                        m.min = math.min(m.min, v)
                        m.max = math.max(m.max, v)
                        m.n = m.n + 1
                    end
                end
            end
        end
    end
    if count(weeks) > 52 then return nil, "archive budget reached; export before further compaction" end
    local recent = {}
    for i = remove + 1, #a do recent[#recent + 1] = a[i] end
    local token = D.digest({ history = a, archive = old or {}, keep = keep })
    if not token or not D.copy(weeks) then return nil, "data limit" end
    return {
        token = token,
        removed = remove,
        retained = #recent,
        weeks = count(weeks),
        addedWeeks = count(weeks) - before,
    }, recent, weeks
end
function D.compactCharacter(id, keep, token)
    if R.inCombat() then return nil, "outside combat only" end
    local p, recent, weeks = D.compactPreview(id, keep)
    if not p then return nil, recent end
    if token ~= p.token then return nil, "preview changed or missing" end
    local hist = D.store("characters", false)
    local old = D.copy(hist[id])
    if not old then return nil, "backup failed" end
    local archive = D.store("weekly", true)
    local undo = D.store("compactionUndo", true)
    if not archive or not undo or (archive[id] == nil and count(archive) >= 40) then
        return nil, "storage unavailable or full"
    end
    local prev = archive[id] and D.copy(archive[id]) or {}
    if not prev then return nil, "backup failed" end
    local saved = { id = id, history = old, archive = prev, after = D.digest({ history = recent, archive = weeks }) }
    if not saved.after or not D.copy(saved) then return nil, "backup limit" end
    -- One bounded undo record, and atomic replacement of the selected character's tables.
    undo.latest = saved
    hist[id] = recent
    archive[id] = weeks
    return p
end
function D.undoCompaction(confirm)
    if R.inCombat() or confirm ~= "CONFIRM" then return false end
    local undo = D.store("compactionUndo", false)
    local v = undo and D.copy(undo.latest)
    if not plain(v) or not key(v.id) then return false end
    local hist, archive = D.store("characters", false), D.store("weekly", false)
    if not hist or not archive or not plain(v.history) or not plain(v.archive) or D.digest({ history = hist[v.id], archive = archive[v.id] }) ~= v.after then
        return false
    end
    hist[v.id] = v.history
    archive[v.id] = v.archive
    undo.latest = nil
    return true
end
function D.weekly(id)
    local a = D.store("weekly", false)
    return a and D.copy(rawget(a, id)) or {}
end
