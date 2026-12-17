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
local function walkData(v, clone)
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
        local out = clone and {} or x
        for k, y in pairs(x) do
            if not R.readable(k) or (type(k) ~= "string" and not R.number(k)) then error("invalid key") end
            local checkedKey, checkedValue = walk(k, depth + 1), walk(y, depth + 1)
            if clone then out[checkedKey] = checkedValue end
        end
        seen[x] = nil
        return out
    end
    local ok, out = pcall(walk, v, 0)
    if ok then return out, n, bytes end
    return nil, "invalid or oversized data"
end
function D.copy(v) return walkData(v,true) end
-- Read-only measurement uses the same limits and validation as copying.
function D.measure(v)
    local checked,n,bytes=walkData(v,false)
    if checked==nil then return nil,n end
    return n,bytes
end
-- Exact equality for bounded local data without allocating two deep copies.
-- Matching trees have identical node/text budgets; both sides are checked for
-- restricted values, unsupported keys, metatables and cycles. Aliases are allowed
-- on separate branches, just as in D.copy. Never cache mutable saved data.
function D.equal(a, b)
    if not R.readable(a) or not R.readable(b) then return false end
    if type(a) ~= type(b) then return false end
    if type(a) ~= "table" then
        if a == nil then return b == nil end
        if type(a) == "number" then return R.number(a) ~= nil and R.number(b) ~= nil and a == b end
        return (type(a) == "boolean" or type(a) == "string") and a == b
    end
    local left, right, nodes, bytes = {}, {}, 0, 0
    local function same(x,y,depth)
        nodes=nodes+1
        if nodes>45000 or depth>12 or not R.readable(x) or not R.readable(y) then return false end
        local t=type(x)
        if t~=type(y) then return false end
        if t=="string" then bytes=bytes+#x;return bytes<=524288 and x==y end
        if t=="boolean" then return x==y end
        if t=="number" then return R.number(x)~=nil and R.number(y)~=nil and x==y end
        if t~="table" or getmetatable(x)~=nil or getmetatable(y)~=nil or left[x] or right[y] then return false end
        left[x],right[y]=true,true
        local count=0
        for k,v in pairs(x) do
            if not R.readable(k) or (type(k)~="string" and not R.number(k)) then return false end
            -- Keys are already validated scalars. Charge the same budget as
            -- the recursive walk without rechecking the identical key twice.
            nodes=nodes+1
            if nodes>45000 or depth+1>12 then return false end
            if type(k)=="string" then bytes=bytes+#k;if bytes>524288 then return false end end
            if not same(v,rawget(y,k),depth+1) then return false end
            count=count+1
        end
        -- Equal keys already validated above; a second bounded key count rules
        -- out extra fields (including restricted keys) without allocating copies.
        for k in pairs(y) do
            if not R.readable(k) or (type(k)~="string" and not R.number(k)) then return false end
            count=count-1;if count<0 then return false end
        end
        left[x],right[y]=nil,nil
        return count==0
    end
    return same(a,b,0)
end
function D.store(name, create)
    local root, e = D.section(ns.root, "integration", "schema", 1, create)
    if not root then return nil, e end
    if name then return D.section(root, name, nil, nil, create) end
    return root
end
local caps = { characters = 40, guideVersions = 20 }
local historyWarning = false
local function blockedHistory()
    -- One warning per login until a character snapshot can be saved again. No character names.
    if not historyWarning and ns.Print then
        historyWarning = true
        ns:Print("History is full or cannot be summarized. Old records were kept; this snapshot was not saved. Review /fgui data history outside combat.")
    end
    return false
end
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
    if not plain(copy) or (replaceDay and not R.number(copy.day)) then return false end
    local a = D.get(name, id, true)
    if not a then return false end
    local cap = D.retention(name)
    if #a > 90 then return false end
    for k, v in pairs(a) do
        if not R.number(k) or k ~= math.floor(k) or k < 1 or k > #a or not plain(v) then return false end
    end  -- do not rewrite unexpectedly oversized storage
    local length = #a
    for i = 1, length do if not plain(rawget(a, i)) then return false end end
    local old = a[length]
    if old ~= nil and not plain(old) then return false end
    if replaceDay and plain(old) and not R.number(old.day) then return false end
    local sameDay = replaceDay and plain(old) and old.day == copy.day
    -- With automatic archiving enabled, never discard unsummarized records. If
    -- archiving is blocked (combat, damaged data, archive full), preserve history
    -- and reject this append rather than silently trimming it.
    if name == "characters" and ns.db and ns.db.autoCompact and (#a > cap or (not sameDay and #a >= cap)) then
        if not ns.AutoCompact or not ns:AutoCompact(nil, id, true) then return blockedHistory() end
        a = D.get(name, id, false)
        if not a or #a >= cap then return blockedHistory() end
    end
    if sameDay then
        a[#a] = copy
    else
        a[#a + 1] = copy
    end
    while #a > cap do table.remove(a, 1) end
    if name == "characters" then historyWarning = false end
    return true
end
function D.history(name, id)
    local a = D.get(name, id, false)
    return a and D.copy(a) or {}
end
function D.forgetCharacter(id)
    if not key(id) then return false end
    if type(ns.root) == "table" and type(ns.root.autoCompactByCharacter) == "table" then ns.root.autoCompactByCharacter[id] = nil end
    if type(ns.root) == "table" and type(ns.root.liveAcceptance) == "table" then ns.root.liveAcceptance[id] = nil end   -- (15.0) its acceptance ticks
    for _, name in ipairs({ "characters", "weekly" }) do
        local t = D.store(name, false)
        if t then t[id] = nil end
    end
    local retention = D.store("retentionUndo", false)
    if retention and plain(rawget(retention, "characters")) then
        local rec = retention.characters
        if plain(rec.before) then rec.before[id] = nil end
        if plain(rec.after) then rec.after[id] = nil end
    end
    local u = D.store("compactionUndo", false)
    if u and type(u.latest) == "table" and u.latest.id == id then u.latest = nil end
    if u and plain(u.byCharacter) then u.byCharacter[id] = nil end
    local q=D.store("recoveryQuarantine",false)
    if q then
        for _,name in ipairs({"characters","weekly"}) do
            local rec=rawget(q,name)
            if plain(rec) and plain(rawget(rec,"data")) then
                rec.data[id]=nil;rec.digest=D.digest(rec.data)
            end
        end
    end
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
local function validateShape(name, value)
    if name == "characters" or name == "guideVersions" then
        if count(value) > caps[name] then return false, "section capacity" end
        for id, records in pairs(value) do
            if not key(id) or not plain(records) or #records > 90 then return false, "invalid history" end
            local n = #records
            for k, record in pairs(records) do
                if not R.number(k) or k < 1 or k > n or k ~= math.floor(k) or not plain(record) then return false, "invalid history row" end
            end
            for i = 1, n do if not plain(rawget(records, i)) then return false, "sparse history" end end
        end
    elseif name == "weekly" then
        if count(value) > 40 then return false, "archive capacity" end
        for id, records in pairs(value) do
            if not key(id) or not plain(records) or count(records) > 52 then return false, "invalid archive" end
            for week, record in pairs(records) do
                if not R.number(week) or week < 0 or week ~= math.floor(week) or not plain(record)
                    or not R.number(record.samples) or record.samples < 1 or not plain(record.metrics) then return false, "invalid archive row" end
            end
        end
    else
        for _, k in ipairs({ "characters", "guideVersions" }) do
            local n = rawget(value, k)
            if n ~= nil and (not R.number(n) or n < 1 or n ~= math.floor(n) or n > (k == "characters" and 60 or 10)) then return false, "invalid retention" end
        end
        if value.trackCharacters ~= nil and R.boolean(value.trackCharacters) == nil then return false, "invalid tracking preference" end
    end
    return true
end
function D.validateSection(name,value)
    if not managed[name] or not plain(value) or not D.measure(value) then return false,"invalid or oversized section" end
    return validateShape(name,value)
end
function D.backup(name)
    if not managed[name] or R.inCombat() then return false end
    local t = D.store(name, false)
    if not t or not D.validateSection(name, t) then return false end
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
function D.prepareRestore(name)
    if not managed[name] or R.inCombat() then return nil end
    local root = D.store(nil, false)
    local b = D.store("backups", false)
    if not root or not b or not plain(rawget(b,name)) then return nil end
    local copy = D.copy(b[name])
    local rawChecks=rawget(root,"backupChecksums")
    if not R.readable(rawChecks) or (rawChecks~=nil and not plain(rawChecks)) then return nil end
    local h=rawChecks
    local checksum=h and rawget(h,name)
    if not R.readable(checksum) or not copy or not D.validateSection(name,copy) or (checksum~=nil and (not R.string(checksum) or D.digest(copy)~=checksum)) then return nil end
    local current=rawget(root,name)
    if not R.readable(current) then return nil end
    local old,oldDigest,damaged
    if current~=nil then
        old=D.copy(current);if old==nil then return nil end
        damaged=not D.validateSection(name,current)
        oldDigest=D.digest(old);if not oldDigest then return nil end
    end
    local quarantine=rawget(root,"recoveryQuarantine")
    if damaged then
        -- A malformed live section can be recovered only from a verified backup,
        -- and only when its exact old contents can be retained in a free slot.
        if not checksum or not R.readable(quarantine) or (quarantine~=nil and not plain(quarantine)) then return nil end
        if quarantine and (not R.readable(rawget(quarantine,name)) or rawget(quarantine,name)~=nil) then return nil end
    end
    local used=false
    local function commit(confirm)
        if used or confirm~="CONFIRM" or R.inCombat() then return false end
        if D.store(nil,false)~=root or D.store("backups",false)~=b or not rawequal(rawget(root,"backupChecksums"),h) then return false end
        if not D.equal(rawget(root,name),old) or not D.equal(rawget(b,name),copy) or (h and not D.equal(rawget(h,name),checksum)) then return false end
        if damaged and (not rawequal(rawget(root,"recoveryQuarantine"),quarantine) or (quarantine and (not R.readable(rawget(quarantine,name)) or rawget(quarantine,name)~=nil))) then return false end
        if damaged then
            local q=quarantine or {};q[name]={data=old,digest=oldDigest};root.recoveryQuarantine=q
            root[name]=copy -- retain verified backup, never replace it with corrupted data
        else
            local checks=h or D.store("backupChecksums",true);if not checks then return false end
            root[name],b[name],checks[name]=copy,old,oldDigest
        end
        used=true;return true
    end
    return {name=name,before=plain(old) and count(old) or 0,after=count(copy),verified=checksum~=nil,quarantine=damaged==true},commit
end
-- Explicitly free a quarantine slot only after verified recovery. Never delete
-- the active section or its backup; recheck exact snapshots at confirmation.
function D.prepareQuarantineRemoval(name)
    if not managed[name] or R.inCombat() then return nil end
    local root=D.store(nil,false);local q=D.store("recoveryQuarantine",false)
    local b=D.store("backups",false);local h=D.store("backupChecksums",false)
    if not root or not q or not b or not h then return nil end
    local rec=rawget(q,name);local current=rawget(root,name);local backup=rawget(b,name)
    if not plain(rec) or not D.validateSection(name,current) or not D.validateSection(name,backup) then return nil end
    local data=rawget(rec,"data");local digest=rawget(rec,"digest");local checksum=rawget(h,name)
    if not R.string(digest) or not R.string(checksum) or D.digest(data)~=digest or D.digest(backup)~=checksum then return nil end
    local saved=D.copy(rec);local live=D.copy(current);local safe=D.copy(backup)
    if not saved or not live or not safe then return nil end
    local nodes,bytes=D.measure(data);if not nodes then return nil end
    local used=false
    local function commit(confirm)
        if used or confirm~="CONFIRM" or R.inCombat() or D.store(nil,false)~=root or D.store("recoveryQuarantine",false)~=q or D.store("backups",false)~=b or D.store("backupChecksums",false)~=h then return false end
        if not D.equal(rawget(q,name),saved) or not D.equal(rawget(root,name),live) or not D.equal(rawget(b,name),safe) or not D.equal(rawget(h,name),checksum) then return false end
        q[name]=nil;used=true;return true
    end
    return {name=name,nodes=nodes,textBytes=bytes,digest=digest},commit
end
function D.restore(name, confirm)
    if confirm ~= "CONFIRM" then return false end
    local _, commit = D.prepareRestore(name)
    return commit and commit(confirm) or false
end
function D.report()
    local out = {}
    for name in pairs(managed) do
        local t = D.store(name, false)
        if t then
            local nodes, bytes = D.measure(t)
            out[#out + 1] = {
                name = name,
                count = count(t),
                nodes = type(nodes) == "number" and nodes or nil,
                textBytes = nodes and bytes or nil,
                healthy = nodes~=nil and validateShape(name,t)==true,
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
    for i = 1, #a do if not plain(rawget(a, i)) then return nil, "sparse history" end end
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
    for week, v in pairs(weeks) do
        if not R.number(week) or week < 0 or week ~= math.floor(week) or not plain(v) or not R.number(v.samples)
            or v.samples < 1 or v.samples ~= math.floor(v.samples) or not plain(v.metrics)
            or not R.number(v.firstDay) or not R.number(v.lastDay) or v.firstDay > v.lastDay
            or math.floor(v.firstDay / 7) ~= week or math.floor(v.lastDay / 7) ~= week then return nil, "invalid archive" end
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
                if row[k] ~= nil and not v then return nil, "invalid daily metric" end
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
-- Aggregate recovery limits supplement the per-record copy limit. Never delete old backups
-- to make room. Check only at compaction, not in the per-frame or append hot path.
function D.recoveryBudget(records)
    if not plain(records) then return nil, "invalid recovery history" end
    local nodes, bytes, n = 0, 0, 0
    for id, record in pairs(records) do
        if not key(id) or not plain(record) or record.id ~= id then return nil, "invalid recovery history" end
        local copy, rn, rb = D.copy(record)
        if not copy then return nil, "invalid recovery record" end
        nodes, bytes, n = nodes + rn, bytes + rb, n + 1
        if nodes > 450000 or bytes > 8388608 or n > caps.characters then return nil, "recovery budget reached" end
    end
    return { records = n, nodes = nodes, textBytes = bytes }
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
    saved.afterHistory, saved.afterArchive = D.copy(recent), D.copy(weeks)
    if not saved.after or not saved.afterHistory or not saved.afterArchive or not D.copy(saved) then return nil, "backup limit" end
    -- Retain one bounded undo record per character. The latest record stays in its
    -- legacy slot; older records live in a separate map, without duplicate copies.
    local others = rawget(undo, "byCharacter")
    if others ~= nil and not plain(others) then return nil, "invalid recovery history" end
    others = others or {}
    local previous = rawget(undo, "latest")
    if previous ~= nil and (not plain(previous) or not key(previous.id) or not D.copy(previous)) then
        return nil, "invalid recovery history"
    end
    local n = count(others) - (others[id] ~= nil and 1 or 0)
    if previous and previous.id ~= id and others[previous.id] == nil then n = n + 1 end
    if n >= caps.characters then return nil, "recovery budget reached" end
    local proposed = {}
    for k, v in pairs(others) do proposed[k] = v end
    if previous then proposed[previous.id] = previous end
    proposed[id] = saved
    local budget, why = D.recoveryBudget(proposed)
    if not budget then return nil, why end
    if previous and previous.id ~= id then others[previous.id] = previous end
    others[id] = nil
    undo.byCharacter = others
    undo.latest = saved
    hist[id] = recent
    archive[id] = weeks
    return p
end
local function undoMatches(v, hist, archive)
    if not hist or not archive or type(v.after) ~= "string"
        or D.digest({ history = hist[v.id], archive = archive[v.id] }) ~= v.after then return false end
    -- Old records had only a digest. New ones include exact independent snapshots.
    if v.afterHistory == nil and v.afterArchive == nil then return true end
    return plain(v.afterHistory) and plain(v.afterArchive)
        and D.equal(hist[v.id], v.afterHistory) and D.equal(archive[v.id], v.afterArchive)
end
function D.hasCompactionUndo(id)
    if not key(id) then return false end
    local undo = D.store("compactionUndo", false)
    if not undo then return false end
    local latest, others = rawget(undo, "latest"), rawget(undo, "byCharacter")
    local v = (plain(latest) and latest.id == id) and latest or (plain(others) and rawget(others, id))
    if not plain(v) or v.id ~= id or not plain(v.history) or not plain(v.archive) then return false end
    local hist, archive = D.store("characters", false), D.store("weekly", false)
    return undoMatches(v, hist, archive)
end
function D.undoCompaction(confirm, id)
    if R.inCombat() or confirm ~= "CONFIRM" or (id ~= nil and not key(id)) then return false end
    local undo = D.store("compactionUndo", false)
    if not undo then return false end
    local latest = rawget(undo, "latest")
    local useLatest = id == nil or (plain(latest) and latest.id == id)
    local others = rawget(undo, "byCharacter")
    local source = useLatest and latest or (not useLatest and plain(others) and rawget(others, id))
    local v = D.copy(source)
    if not plain(v) or not key(v.id) or (id and id ~= v.id) then return false end
    local hist, archive = D.store("characters", false), D.store("weekly", false)
    if not hist or not archive or not plain(v.history) or not plain(v.archive) or not undoMatches(v, hist, archive) then
        return false
    end
    hist[v.id] = v.history
    archive[v.id] = v.archive
    if useLatest then undo.latest = nil else others[id] = nil end
    return true
end
function D.weekly(id)
    local a = D.store("weekly", false)
    return a and D.copy(rawget(a, id)) or {}
end

-- Catalog existing authoritative storage without copying it into competing stores.
-- Legacy entries remain in place and are never implicitly deleted or interpreted.
local legacyStores = {
    { "profiles", "Profiles" }, { "chars", "Your characters" },
    { "goldVendor", "Vendor prices" }, { "goldMobs", "Monster loot" },
    { "goldChars", "Professions" }, { "goldNodesSeen", "Gathering" },
    { "plannerNodesSeen", "Gathering" }, { "plannerSeen", "Quest history" },
    { "plannerTimed", "Quest history" }, { "plannerLevels", "Character progression" },
    { "plannerQuestIds", "Quest history" }, { "plannerQuestIdTitles", "Quest history" },
    { "nextFishing", "Fishing statistics", "version", 1 },
    { "roadmap14", "Gameplay history", "version", 1 },
    { "integration", "Gameplay history", "schema", 1 },
}
function D.storageInventory()
    local rows = {}
    if not plain(ns.root) then return rows end
    for _, def in ipairs(legacyStores) do
        local v = rawget(ns.root, def[1])
        if R.readable(v) and v ~= nil then
            local valid = plain(v) and (not def[3] or R.number(rawget(v, def[3])) == def[4])
            local n = valid and count(v) or nil
            rows[#rows+1] = { name = def[1], label = def[2], available = valid, count = n, truncated = n and n > 10000 or false }
        end
    end
    return rows
end
-- Explicit retention preview for existing histories. Never remove unknown fields or overwrite an existing backup.
-- Retention applies to record count, not wall-clock age; archive compaction is a separate operation.
function D.prepareRetention(name)
    if R.inCombat() or not caps[name] then return nil end
    local root = D.store(nil, false)
    local current = D.store(name, false)
    if not root or not current or not D.validateSection(name, current) then return nil end
    local before = D.copy(current)
    local after = D.copy(current)
    if not before or not after then return nil end
    local limit, removed = D.retention(name), 0
    for _, history in pairs(after) do
        while #history > limit do table.remove(history, 1); removed = removed + 1 end
    end
    if removed == 0 or not D.validateSection(name, after) then return nil end
    local undo = D.store("retentionUndo", false)
    if rawget(root, "retentionUndo") ~= nil and not undo then return nil end
    -- One outstanding undo per section. Do not silently replace a player's prior recovery point.
    if undo and rawget(undo, name) ~= nil then return nil end
    local record = { before = before, after = D.copy(after) }
    if not record.after or not D.copy(record) then return nil end
    local used = false
    local function commit(confirm)
        if used or confirm ~= "CONFIRM" or R.inCombat() or D.store(nil, false) ~= root
            or D.store(name, false) ~= current or D.retention(name) ~= limit
            or not D.equal(current, before) or D.store("retentionUndo", false) ~= undo
            or (undo and rawget(undo, name) ~= nil) then return false end
        local u = undo or D.store("retentionUndo", true)
        if not u then return false end
        u[name], root[name], used = record, after, true
        return true
    end
    return { section = name, removed = removed, limit = limit }, commit
end
function D.undoRetention(name, confirm)
    if confirm ~= "CONFIRM" or R.inCombat() or not caps[name] then return false end
    local root, undo, current = D.store(nil, false), D.store("retentionUndo", false), D.store(name, false)
    local rec = undo and D.copy(rawget(undo, name))
    if not root or not current or not plain(rec) or not D.validateSection(name, rec.before)
        or not D.validateSection(name, rec.after) or not D.equal(current, rec.after) then return false end
    root[name], undo[name] = rec.before, nil
    return true
end

-- The user may explicitly discard a stale undo record after exporting or reviewing it.
function D.discardRetentionUndo(name, confirm)
    if not caps[name] or confirm ~= "CONFIRM" or R.inCombat() then return false end
    local undo = D.store("retentionUndo", false)
    if not undo or rawget(undo, name) == nil then return false end
    undo[name] = nil
    return true
end
