local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (15.0) Dungeons and raids, around the run log:
--   /fgui bosses [place]   the bosses of where you are, in the order you usually kill them: done, next, your note
--                          and what the next one drops from your wishlist. After a kill, one line when the next boss
--                          can drop something on your wishlist.
--   /fgui phase            mark a new phase in the boss fight (put it on a key with a macro); "list" shows what you
--                          learned and "clear <boss>" forgets one. At the pull: when its phases usually come.
--   /fgui tries [place]    tries per boss, the try it first died on, and how close you got (where the game says).
--   /fgui council          for the master looter or the leader: what the people in your group got in your logged runs.
--   /fgui mobnote <text>   a note on the monster you target (a pack to watch, what to interrupt), said when you
--                          target it inside; "list" shows them, alone: your target's note, "clear" forgets it.
--   /fgui repruns          the reputation each dungeon and raid gave you a run, against your reputation goals.
-- Also: one line after each run (time, bosses, deaths, wipes, gold and loot; runSummary15), and a heads-up when a
-- five-player group has no tank or no healer among the roles people chose (roleWarn15).
-- Nothing here is sent to anyone; other players are never asked for anything.
------------------------------------------------------------------------------------------
local function Str(v) if type(v) == "string" and not Secret(v) and v ~= "" then return v end end
local function Num(v) if type(v) == "number" and not Secret(v) and v == v and v ~= math.huge and v ~= -math.huge then return v end end
local function Now() return time and time() or 0 end
local function Store(key)
    if type(ns.root) ~= "table" then return {} end
    if type(ns.root[key]) ~= "table" then ns.root[key] = {} end
    return ns.root[key]
end
local function Runs() return type(ns.root) == "table" and type(ns.root.runs) == "table" and ns.root.runs or {} end
local function CurrentRun()
    local now = type(ns.root) == "table" and ns.root.runNow
    local r = type(now) == "table" and now[ns:CharKey()]
    return type(r) == "table" and r or nil
end
local function Clock(s) return (ns.RunClock or ns.Clock)(s) end
local function Kills(r) return ns.RunKills and ns.RunKills(r) or 0 end
local function Wipes(r)
    local n = 0
    for _, w in pairs(type(r) == "table" and type(r.wipes) == "table" and r.wipes or {}) do n = n + (tonumber(w) or 0) end
    return n
end
-- Where you are, when it is a dungeon or raid: name, "party"|"raid".
local function Instance()
    local ok, name, kind = pcall(GetInstanceInfo)
    if ok and Str(name) and not Secret(kind) and (kind == "party" or kind == "raid") then return name, kind end
end
ns.Endgame15Instance = Instance

------------------------------------------------------------------------------------------
-- (38) The run's line: "The Deadmines: 41:20, 6 bosses, 1 death, +3g 20s, 2 pieces of loot: [..] [..]".
------------------------------------------------------------------------------------------
function ns.RunSummary15Line(r)
    if type(r) ~= "table" or type(r.instance) ~= "string" then return nil end
    local bits = { Clock(ns.RunLength and ns.RunLength(r) or 0), format(ns:TrN(Kills(r), "%d boss", "%d bosses"), Kills(r)) }
    local wipes = Wipes(r)
    if wipes > 0 then bits[#bits + 1] = format(ns:TrN(wipes, "%d wipe", "%d wipes"), wipes) end
    local deaths = tonumber(r.deaths) or 0
    if deaths > 0 then bits[#bits + 1] = format(ns:TrN(deaths, "%d death", "%d deaths"), deaths) end
    local g0, g1 = tonumber(r.gold0), tonumber(r.goldEnd)
    if g0 and g1 and g1 ~= g0 then bits[#bits + 1] = (g1 > g0 and "+" or "-") .. ns:Coins(math.abs(g1 - g0)) end
    local rep = tonumber(r.repairs155) or 0                                    -- (15.5) repairs paid for it
    if rep > 0 then bits[#bits + 1] = format(ns:Tr("repairs %s"), ns:Coins(rep)) end
    local loot = type(r.loot) == "table" and r.loot or {}
    local text = r.instance .. ": " .. table.concat(bits, ", ")
    if #loot > 0 then
        local shown = {}
        for i = 1, math.min(3, #loot) do shown[i] = tostring(loot[i]) end
        text = text .. ", " .. format(ns:TrN(#loot, "%d piece of loot", "%d pieces of loot"), #loot) .. ": " .. table.concat(shown, " ") .. (#loot > 3 and " ..." or "")
    end
    return text
end

------------------------------------------------------------------------------------------
-- (34) Tries per boss: root.tries15[place][boss] = { tries, kills, killTry (the try of the first kill), best (the
-- least health left on a wipe, in %, where the game said), last }.
------------------------------------------------------------------------------------------
function ns.Tries15Add(rec, success, low, now)
    rec = type(rec) == "table" and rec or {}
    rec.tries = (tonumber(rec.tries) or 0) + 1
    rec.last = now
    if success then
        rec.kills = (tonumber(rec.kills) or 0) + 1
        if not rec.killTry then rec.killTry = rec.tries end
    elseif type(low) == "number" and low >= 0 and low <= 100 and (not rec.best or low < rec.best) then
        rec.best = low
    end
    return rec
end
function ns.Tries15Text(rec)
    if type(rec) ~= "table" then return "" end
    local tries = tonumber(rec.tries) or 0
    local out = format(ns:TrN(tries, "%d try", "%d tries"), tries)
    if rec.killTry then
        out = out .. ", " .. format(ns:Tr("first killed on try %d"), rec.killTry)
        if (tonumber(rec.kills) or 0) > 1 then out = out .. ", " .. format(ns:TrN(rec.kills, "%d kill", "%d kills"), rec.kills) end
    elseif rec.best then
        out = out .. ", " .. format(ns:Tr("closest: %d%% left"), math.floor(rec.best + 0.5))
    end
    return out
end

------------------------------------------------------------------------------------------
-- (29) Phase timings: root.phases15[boss key] = { name, kills, phases = { { sum, n } }, fight = { sum, n } }, learned
-- only from kills. A mark is the seconds into the fight when you said a new phase began.
------------------------------------------------------------------------------------------
function ns.Phases15Learn(store, name, marks, length)
    local key = ns.BossKey and ns.BossKey(name)
    if not key then return nil end
    local rec = type(store[key]) == "table" and store[key] or { name = name, kills = 0, phases = {}, fight = { sum = 0, n = 0 } }
    rec.kills = (tonumber(rec.kills) or 0) + 1
    if type(length) == "number" and length > 0 then rec.fight.sum, rec.fight.n = rec.fight.sum + length, rec.fight.n + 1 end
    for i, at in ipairs(type(marks) == "table" and marks or {}) do
        local p = rec.phases[i] or { sum = 0, n = 0 }
        p.sum, p.n = p.sum + at, p.n + 1
        rec.phases[i] = p
    end
    store[key] = rec
    return rec
end
-- "phase 2 at about 1:40, phase 3 at about 3:05; the kill at about 4:30" or nil when nothing was marked.
function ns.Phases15Line(rec)
    if type(rec) ~= "table" or type(rec.phases) ~= "table" or #rec.phases == 0 then return nil end
    local bits = {}
    for i, p in ipairs(rec.phases) do
        if (tonumber(p.n) or 0) > 0 then bits[#bits + 1] = format(ns:Tr("phase %d at about %s"), i + 1, Clock(p.sum / p.n)) end
    end
    if #bits == 0 then return nil end
    local text = table.concat(bits, ", ")
    local f = rec.fight
    if type(f) == "table" and (tonumber(f.n) or 0) > 0 then text = text .. "; " .. format(ns:Tr("the kill at about %s"), Clock(f.sum / f.n)) end
    return text
end

------------------------------------------------------------------------------------------
-- (23, 37) The bosses of a place in the order you usually kill them: by the average time into the run of each
-- kill in your logged runs, then bosses you have only wiped on, then those the loot browser knows.
------------------------------------------------------------------------------------------
function ns.Bosses15Order(runs, instance, book)
    local at, seen, order = {}, {}, {}
    for _, r in ipairs(type(runs) == "table" and runs or {}) do
        if type(r) == "table" and r.instance == instance then
            for b, t in pairs(type(r.kills) == "table" and r.kills or {}) do
                local e = at[b] or { sum = 0, n = 0 }
                e.sum, e.n = e.sum + (tonumber(t) or 0), e.n + 1
                at[b] = e
            end
        end
    end
    local killed = {}
    for b, e in pairs(at) do killed[#killed + 1] = { b = b, t = e.sum / e.n } end
    table.sort(killed, function(x, y) if x.t ~= y.t then return x.t < y.t end return x.b < y.b end)
    for _, e in ipairs(killed) do order[#order + 1] = e.b; seen[e.b] = true end
    local rest = {}
    for _, r in ipairs(type(runs) == "table" and runs or {}) do
        if type(r) == "table" and r.instance == instance then
            for b in pairs(type(r.wipes) == "table" and r.wipes or {}) do if not seen[b] then seen[b] = true; rest[#rest + 1] = b end end
        end
    end
    for b in pairs(type(book) == "table" and type(book[instance]) == "table" and book[instance] or {}) do
        if type(b) == "string" and not seen[b] then seen[b] = true; rest[#rest + 1] = b end
    end
    table.sort(rest)
    for _, b in ipairs(rest) do order[#order + 1] = b end
    return order
end
-- The first boss in `order` not in `killed` (a set), or nil.
function ns.Bosses15Next(order, killed)
    for _, b in ipairs(order or {}) do if not (killed and killed[b]) then return b end end
end
local function Wished(boss, instance)
    local out = {}
    if not ns.LootForBoss then return out end
    local ok, list = pcall(ns.LootForBoss, boss, instance)
    for _, e in ipairs(ok and type(list) == "table" and list or {}) do if e.wish then out[#out + 1] = e.link end end
    return out
end
local function Book() return type(ns.root) == "table" and type(ns.root.lootBook) == "table" and ns.root.lootBook or {} end
-- The kills of this run in `instance` (a set): the run log's, or those seen this session with the log off.
local sessionKills = {}
local function KilledHere(instance)
    local r = CurrentRun()
    if r and r.instance == instance and not r.left and type(r.kills) == "table" then return r.kills end
    return sessionKills[instance] or {}
end

local function NoteText(boss)
    if not ns.BossNote then return nil end
    local mine, sent = ns:BossNote(boss)
    local n = (type(mine) == "table" and Str(mine.text)) or (type(sent) == "table" and Str(sent.text))
    if not n then return nil end
    n = n:gsub("|", "||"):gsub("[\r\n]+", "  ")
    return #n > 140 and (n:sub(1, 137) .. "...") or n
end

function ns:Bosses15(text)
    text = ns.Trim(text or "")
    local here = Instance()
    local place = here
    if text ~= "" then
        place = nil
        local want = text:lower()
        local names = {}
        for _, p in ipairs(ns.RunPlaces and ns.RunPlaces(Runs()) or {}) do names[#names + 1] = p.instance end
        for inst in pairs(Book()) do names[#names + 1] = inst end
        for _, n in ipairs(names) do
            if type(n) == "string" then
                if n:lower() == want then place = n; break end
                if not place and n:lower():find(want, 1, true) then place = n end
            end
        end
        if not place then ns:Print("No dungeon or raid called \"%s\" in your runs or the loot browser yet.", text); return false end
    end
    local lines = {}
    local dim = ns:ToneHex("dim")
    if not place then
        local seen = {}
        for _, p in ipairs(ns.RunPlaces and ns.RunPlaces(Runs()) or {}) do
            seen[p.instance] = true
            lines[#lines + 1] = { left = p.instance, right = dim .. format(ns:TrN(p.runs, "%d run", "%d runs"), p.runs) .. "|r", click = function() ns:Bosses15(p.instance) end }
        end
        for inst in pairs(Book()) do
            if type(inst) == "string" and not seen[inst] then lines[#lines + 1] = { left = inst, click = function() ns:Bosses15(inst) end } end
        end
        if #lines == 0 then lines[1] = { left = ns:Tr("No dungeons or raids yet: the bosses of each place are learned as you kill them."), wrap = true } end
        return ns:ShowList("Bosses15", "Bosses", lines, "Inside a dungeon or raid, /fgui bosses shows its bosses in the order you usually kill them.", 480, 360)
    end
    local order = ns.Bosses15Order(Runs(), place, Book())
    local killed = (place == here) and KilledHere(place) or {}
    local nextBoss = (place == here) and ns.Bosses15Next(order, killed) or nil
    local tries = Store("tries15")[place] or {}
    for _, b in ipairs(order) do
        local wished = Wished(b, place)
        local right = tries[b] and (dim .. ns.Tries15Text(tries[b]) .. "|r") or ""
        if #wished > 0 then right = (ns.LOOT_STAR or "*") .. " " .. #wished .. "  " .. right end
        if killed[b] then
            lines[#lines + 1] = { left = ns:SignalHex("good") .. b .. "|r", right = right, tip = { b, ns:Tr("Killed this run.") } }
        elseif b == nextBoss then
            lines[#lines + 1] = { left = ns:AccentHex() .. ">  " .. b .. "|r", right = right }
            local note = NoteText(b)
            if note then lines[#lines + 1] = { left = "    " .. dim .. note .. "|r", wrap = true, click = function() if ns.ShowBossNote then ns:ShowBossNote(b) end end } end
            for _, link in ipairs(wished) do lines[#lines + 1] = { left = "    " .. (ns.LOOT_STAR or "*") .. " " .. tostring(link), link = link } end
        else
            lines[#lines + 1] = { left = b, right = right, click = function() if ns.ShowBossNote then ns:ShowBossNote(b) end end }
        end
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("No bosses known here yet: they are learned as you kill them."), wrap = true } end
    return ns:ShowList("Bosses15", place, lines, "In the order you usually kill them. The next one shows your note and what it drops from your wishlist.", 480, 400, { rawTitle = true })
end

------------------------------------------------------------------------------------------
-- (34) /fgui tries
------------------------------------------------------------------------------------------
function ns:Tries15(text)
    local store = Store("tries15")
    text = ns.Trim(text or ""):lower()
    local places = {}
    for inst, bosses in pairs(store) do
        if type(inst) == "string" and type(bosses) == "table" and (text == "" or inst:lower():find(text, 1, true)) then places[#places + 1] = inst end
    end
    table.sort(places)
    local lines = {}
    local dim = ns:ToneHex("dim")
    for _, inst in ipairs(places) do
        lines[#lines + 1] = { left = ns:AccentHex() .. inst .. "|r" }
        local order = ns.Bosses15Order(Runs(), inst, store)
        for _, b in ipairs(order) do
            local rec = store[inst][b]
            if type(rec) == "table" then
                local color = rec.killTry and ns:SignalHex("good") or ""
                lines[#lines + 1] = { left = "    " .. color .. b .. (rec.killTry and "|r" or ""), right = dim .. ns.Tries15Text(rec) .. "|r" }
            end
        end
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("No boss fights yet: every pull of a boss is counted here."), wrap = true } end
    return ns:ShowList("Tries15", "Tries per boss", lines, "Every pull counts as a try. How close you got is shown where the game told the add-on the boss's health.", 500, 400)
end

------------------------------------------------------------------------------------------
-- (29) /fgui phase
------------------------------------------------------------------------------------------
local fight                          -- the boss fight going on: { boss, instance, start, marks, low }
function ns.Phases15Fight() return fight end
function ns:Phase15Command(text)
    text = ns.Trim(text or "")
    local store = Store("phases15")
    local low = text:lower()
    if low == "list" then
        local lines = {}
        local keys = {}
        for k in pairs(store) do keys[#keys + 1] = k end
        table.sort(keys)
        for _, k in ipairs(keys) do
            local rec = store[k]
            local line = type(rec) == "table" and ns.Phases15Line(rec)
            if line then lines[#lines + 1] = { left = tostring(rec.name or k), right = ns:ToneHex("dim") .. format(ns:TrN(rec.kills or 0, "%d kill", "%d kills"), rec.kills or 0) .. "|r" }
                lines[#lines + 1] = { left = "    " .. line, wrap = true } end
        end
        if #lines == 0 then lines[1] = { left = ns:Tr("Nothing learned yet: type /fgui phase (or press a macro with it) when a new phase begins, and the kill teaches it."), wrap = true } end
        return ns:ShowList("Phases15", "Boss phases", lines, "Learned from your kills: the average time of each phase you marked.", 480, 360)
    elseif low:sub(1, 6) == "clear " then
        local key = ns.BossKey and ns.BossKey(text:sub(7))
        if key and store[key] then store[key] = nil; ns:Print("Forgot the phases of %s.", text:sub(7)) else ns:Print("No phases learned for \"%s\".", text:sub(7)) end
        return true
    end
    if not fight then ns:Print("Not in a boss fight: /fgui phase marks a new phase during one (put it in a macro on a key)."); return false end
    local at = Now() - fight.start
    fight.marks[#fight.marks + 1] = at
    ns:Print("Phase %d marked at %s.", #fight.marks + 1, Clock(at))
    return true
end

------------------------------------------------------------------------------------------
-- (30) /fgui council: who already has what, from the run log (the loot others got is noted from the loot lines in
-- chat that the game shows everyone, while you are in the run).
------------------------------------------------------------------------------------------
local function ShortName(n) n = Str(n); return n and (n:match("^([^%-]+)") or n) or nil end
-- { [short name] = { { link, instance, at } } } from the runs (pure), newest first; only those in `names` when given.
function ns.Council15Had(runs, names)
    local out = {}
    for _, r in ipairs(type(runs) == "table" and runs or {}) do
        for _, g in ipairs(type(r) == "table" and type(r.given15) == "table" and r.given15 or {}) do
            local who = type(g) == "table" and ShortName(g.who)
            if who and (not names or names[who]) then
                out[who] = out[who] or {}
                table.insert(out[who], { link = g.link, instance = r.instance, at = tonumber(g.at) or tonumber(r.start) or 0 })
            end
        end
    end
    for _, list in pairs(out) do table.sort(list, function(a, b) return a.at > b.at end) end
    return out
end
local function HandsOutLoot()
    if IsMasterLooter then local ok, v = pcall(IsMasterLooter); if ok and ns.Is(v, true) then return true end end
    if UnitIsGroupLeader then local ok, v = pcall(UnitIsGroupLeader, "player"); if ok and ns.Is(v, true) then return true end end
    return false
end
function ns:Council15()
    if not (IsInGroup and ns.Yes(IsInGroup())) then ns:Print("Not in a group."); return false end
    if not HandsOutLoot() then ns:Print("This is for whoever hands out the loot: the master looter or the group's leader."); return false end
    local names = {}
    for _, m in ipairs(ns:GroupMembers()) do local s = ShortName(m.name); if s then names[s] = m.class or true end end
    local all = {}
    for _, r in ipairs(Runs()) do all[#all + 1] = r end
    local cur = CurrentRun()
    if cur then all[#all + 1] = cur end
    local had = ns.Council15Had(all, names)
    local who = {}
    for n in pairs(names) do who[#who + 1] = n end
    table.sort(who)
    local lines = {}
    local dim = ns:ToneHex("dim")
    for _, n in ipairs(who) do
        local list = had[n] or {}
        local r, g, b = ns:ClassRGB(type(names[n]) == "string" and names[n] or nil)
        lines[#lines + 1] = { left = n, right = dim .. format(ns:TrN(#list, "%d piece", "%d pieces"), #list) .. "|r", color = r and { r, g, b } or nil }
        for i, e in ipairs(list) do
            if i > 6 then lines[#lines + 1] = { left = "    " .. dim .. format(ns:Tr("and %d more"), #list - 6) .. "|r" }; break end
            lines[#lines + 1] = { left = "    " .. tostring(e.link), link = e.link, right = dim .. tostring(e.instance or "") .. "|r" }
        end
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("Nobody else in your group yet.") } end
    return ns:ShowList("Council15", "Loot so far", lines, "Rare and better loot each player got in your logged runs, from the loot lines in chat.", 500, 420)
end

------------------------------------------------------------------------------------------
-- (35) Monster notes: root.mobNotes15[key] = { name, text, t }.
------------------------------------------------------------------------------------------
local function MobTarget()
    if not ns.Yes(UnitExists("target")) or ns.Yes(UnitIsPlayer("target")) then return nil end
    local okA, attackable = pcall(UnitCanAttack, "player", "target")
    if not (okA and ns.Is(attackable, true)) then return nil end
    local ok, name = pcall(UnitName, "target")
    return ok and Str(name) or nil
end
function ns.MobNote15(name)
    local key = ns.BossKey and ns.BossKey(name)
    local e = key and Store("mobNotes15")[key]
    return type(e) == "table" and e or nil
end
function ns.SetMobNote15(name, text)
    local key = ns.BossKey and ns.BossKey(name)
    if not key then return false end
    text = ns.Trim(tostring(text or "")):gsub("[%c]", " ")
    if #text > 300 then text = text:sub(1, 300) end
    Store("mobNotes15")[key] = (text ~= "") and { name = ns.Trim(name), text = text, t = Now() } or nil
    return true
end
function ns:MobNote15Command(text)
    text = ns.Trim(text or "")
    local low = text:lower()
    if low == "list" then
        local lines, keys, store = {}, {}, Store("mobNotes15")
        for k in pairs(store) do keys[#keys + 1] = k end
        table.sort(keys)
        for _, k in ipairs(keys) do
            local e = store[k]
            if type(e) == "table" then
                lines[#lines + 1] = { left = tostring(e.name), right = ns:ToneHex("dim") .. ns:Tr("right-click to forget") .. "|r" }
                lines[#lines + 1] = { left = "    " .. tostring(e.text):gsub("|", "||"), wrap = true }
            end
        end
        if #lines == 0 then lines[1] = { left = ns:Tr("No monster notes yet: target one and type /fgui mobnote <text>."), wrap = true } end
        return ns:ShowList("MobNotes15", "Monster notes", lines, "Said once when you target one of these inside a dungeon or raid. /fgui mobnote clear forgets your target's.", 480, 360)
    end
    local name = MobTarget()
    if not name then ns:Print("Target the monster first (one you can attack, not a player)."); return false end
    if text == "" then
        local e = ns.MobNote15(name)
        if e then ns:PrintRaw(ns:AccentHex() .. name .. ":|r " .. tostring(e.text):gsub("|", "||")) else ns:Print("No note on %s yet: /fgui mobnote <text>.", name) end
        return true
    end
    if low == "clear" then ns.SetMobNote15(name, ""); ns:Print("Note on %s forgotten.", name); return true end
    ns.SetMobNote15(name, text)
    ns:Print("Note kept for %s.", name)
    return true
end

------------------------------------------------------------------------------------------
-- (33) Role warnings: the roles people chose (group finder or role check). Nothing is said unless everyone in the
-- group has chosen one, so a group that never did a role check is never told it lacks a healer.
-- roles: one of "TANK" / "HEALER" / "DAMAGER" / "NONE" per member. Returns the missing ones ({ "TANK", "HEALER" }).
------------------------------------------------------------------------------------------
function ns.RoleWarn15Missing(roles)
    local have = {}
    if type(roles) ~= "table" or #roles == 0 then return {} end
    for _, r in ipairs(roles) do
        if r == "TANK" or r == "HEALER" or r == "DAMAGER" then have[r] = true else return {} end
    end
    local out = {}
    if not have.TANK then out[#out + 1] = "TANK" end
    if not have.HEALER then out[#out + 1] = "HEALER" end
    return out
end

------------------------------------------------------------------------------------------
-- (40) Reputation from dungeons: each run keeps what it gave (r.rep15[faction id] = gained); the names are kept in
-- root.repNames15. By place (pure): { { instance, runs, perRun } }, the most a run first.
------------------------------------------------------------------------------------------
function ns.RepRuns15ByInstance(runs, fid)
    local by = {}
    for _, r in ipairs(type(runs) == "table" and runs or {}) do
        if type(r) == "table" and type(r.instance) == "string" and type(r.rep15) == "table" then
            local e = by[r.instance] or { instance = r.instance, runs = 0, sum = 0 }
            e.runs = e.runs + 1
            e.sum = e.sum + math.max(0, tonumber(r.rep15[fid]) or 0)
            by[r.instance] = e
        end
    end
    local out = {}
    for _, e in pairs(by) do if e.sum > 0 then e.perRun = e.sum / e.runs; out[#out + 1] = e end end
    table.sort(out, function(a, b) if a.perRun ~= b.perRun then return a.perRun > b.perRun end return a.instance < b.instance end)
    return out
end
local function AllRuns()
    local all = {}
    for _, r in ipairs(Runs()) do all[#all + 1] = r end
    local cur = CurrentRun()
    if cur then all[#all + 1] = cur end
    return all
end
-- Lines for the reputation goal window (Goals14Rep.lua): the runs that help, and how many are left at that rate.
function ns.RepRuns15Lines(fid, left)
    local out = {}
    local list = ns.RepRuns15ByInstance(AllRuns(), fid)
    if #list == 0 then return out end
    local dim = ns:ToneHex("dim")
    out[#out + 1] = { left = ns:AccentHex() .. ns:Tr("Dungeon and raid runs") .. "|r" }
    for i, e in ipairs(list) do
        if i > 6 then break end
        local runs = (type(left) == "number" and left > 0) and math.ceil(left / e.perRun) or nil
        out[#out + 1] = { left = "    " .. e.instance .. dim .. "  " .. format(ns:TrN(e.runs, "%d run seen", "%d runs seen"), e.runs) .. "|r",
            right = format(ns:Tr("%s a run"), ns.Goals14Number and ns.Goals14Number(math.floor(e.perRun + 0.5)) or tostring(math.floor(e.perRun + 0.5)))
                .. (runs and (dim .. "  " .. format(ns:TrN(runs, "about %d run", "about %d runs"), runs) .. "|r") or "") }
    end
    return out
end
function ns:RepRuns15()
    local names = Store("repNames15")
    local goals = {}
    for _, g in ipairs(type(ns.db) == "table" and type(ns.db.goals) == "table" and ns.db.goals or {}) do
        if type(g) == "table" and g.kind == "rep" and type(g.id) == "number" then goals[g.id] = g end
    end
    local fids, seen = {}, {}
    for fid in pairs(goals) do fids[#fids + 1] = fid; seen[fid] = true end
    for _, r in ipairs(AllRuns()) do
        for fid in pairs(type(r) == "table" and type(r.rep15) == "table" and r.rep15 or {}) do
            if type(fid) == "number" and not seen[fid] then seen[fid] = true; fids[#fids + 1] = fid end
        end
    end
    table.sort(fids, function(a, b)
        if (goals[a] ~= nil) ~= (goals[b] ~= nil) then return goals[a] ~= nil end
        return tostring(names[a] or a) < tostring(names[b] or b)
    end)
    local lines = {}
    local R = C_Reputation
    for _, fid in ipairs(fids) do
        local g = goals[fid]
        local left
        if g and g.standing and R and R.GetFactionDataByID and ns.Goals14RepLeft then
            local ok, d = pcall(R.GetFactionDataByID, fid)
            left = ok and type(d) == "table" and ns.Goals14RepLeft(d, g.standing) or nil
        end
        local list = ns.RepRuns15Lines(fid, left)
        if #list > 0 then
            lines[#lines + 1] = { left = (g and (ns.LOOT_STAR or "*") .. " " or "") .. tostring(g and g.name or names[fid] or fid),
                right = (left and left > 0) and (ns:ToneHex("dim") .. format(ns:Tr("%s to go"), ns.Goals14Number and ns.Goals14Number(left) or tostring(left)) .. "|r") or "",
                click = (g and ns.Goals14RepWays) and function() ns:Goals14RepWays(fid, g.standing) end or nil }
            for i = 2, #list do lines[#lines + 1] = list[i] end
        end
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("No reputation from dungeons or raids yet: each run notes what it gave you."), wrap = true } end
    return ns:ShowList("RepRuns15", "Reputation from runs", lines, "What a run of each place gave you, on average. Your reputation goals come first, with the runs left.", 500, 400)
end

-- All the factions' standing now: { [id] = value }, the names into root.repNames15.
local function RepSnapshot()
    local R = C_Reputation
    local out = {}
    if not (R and R.GetNumFactions and R.GetFactionDataByIndex) then return out end
    local okN, n = pcall(R.GetNumFactions)
    n = okN and Num(n) or 0
    local names = Store("repNames15")
    for i = 1, math.min(300, n) do
        local ok, d = pcall(R.GetFactionDataByIndex, i)
        if ok and type(d) == "table" and not ns.Yes(d.isHeader) then
            local id, v = Num(d.factionID), Num(d.currentStanding)
            if id and v then out[id] = v; if Str(d.name) then names[id] = d.name end end
        end
    end
    return out
end
-- What a run gained since rep0 (pure): r.rep15[id] = base + (now - at start), the gains only.
function ns.RepRuns15Gain(r, nowValues)
    if type(r) ~= "table" or type(r.rep0) ~= "table" then return end
    r.rep15 = type(r.rep15) == "table" and r.rep15 or {}
    local base = type(r.repBase15) == "table" and r.repBase15 or {}
    for id, v in pairs(nowValues) do
        local start = tonumber(r.rep0[id])
        if start and v > start then r.rep15[id] = (tonumber(base[id]) or 0) + (v - start) end
    end
end

------------------------------------------------------------------------------------------
-- Watching the runs (with the run log): gold, the run's line, others' loot, tries, phases and reputation.
------------------------------------------------------------------------------------------
ns:NewModule("runLog", function()
    local watched                                -- the run you were last seen inside
    local otherPatterns = ns.LootPatterns({ LOOT_ITEM_MULTIPLE or "%s receives loot: %sx%d.", LOOT_ITEM or "%s receives loot: %s." })
    local function Money() local ok, m = pcall(GetMoney); return ok and Num(m) or nil end
    local function Say(was)
        was.rep0, was.repBase15 = nil, nil                -- (only what it gave is kept)
        local said = Kills(was) + #(type(was.loot) == "table" and was.loot or {}) + (tonumber(was.deaths) or 0) + Wipes(was)
        if ns.db.runSummary15 and said > 0 and was.said15 ~= said then
            was.said15 = said
            local line = ns.RunSummary15Line(was)
            local streak = ns.WipeFreeStreak155 and ns.WipeFreeWords155(ns.WipeFreeStreak155(Runs(), was.instance, was))     -- (15.5)
            if line and streak then line = line .. ", " .. streak end
            if line then ns:PrintRaw(ns:AccentHex() .. ns:Tr("Run") .. ":|r " .. line) end
        end
    end
    local function Look()
        local r = CurrentRun()
        local inside = r and not r.left and r or nil
        if watched and not inside then                     -- (a ghost on the way back in after a wipe: still the run)
            local okD, dead = pcall(UnitIsDeadOrGhost, "player")
            if okD and ns.Is(dead, true) then return end
        end
        if watched and watched ~= inside then local was = watched; watched = nil; Say(was) end   -- (out, or straight into another place)
        if not inside then return end
        local _, kind = Instance()
        if kind and inside.instance then Store("placeKinds15")[inside.instance] = kind end      -- (pre-raid gear leaves raids out)
        if inside.gold0 == nil then inside.gold0 = Money(); inside.goldEnd = inside.gold0 end
        if type(inside.rep0) ~= "table" then
            inside.rep0 = RepSnapshot()
            local base = {}
            for id, v in pairs(type(inside.rep15) == "table" and inside.rep15 or {}) do base[id] = v end
            inside.repBase15 = base
        end
        watched = inside
    end
    ns.endgame15Look = Look
    local repWait = false
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PLAYER_MONEY", "CHAT_MSG_LOOT", "ENCOUNTER_START", "ENCOUNTER_END", "UPDATE_FACTION" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    ev:SetScript("OnEvent", ns:Guard("Runs 15", function(_, event, a, b, _, _, e)
        if event == "PLAYER_ENTERING_WORLD" or event == "ZONE_CHANGED_NEW_AREA" then ns:After(2, function() pcall(Look) end) return end
        local r = CurrentRun()
        local live = r and not r.left and r or nil
        if event == "PLAYER_MONEY" then
            if live then live.goldEnd = Money() or live.goldEnd end
        elseif event == "CHAT_MSG_LOOT" then
            if not live or type(a) ~= "string" or Secret(a) then return end
            local who, link
            for _, p in ipairs(otherPatterns) do
                local x, y = a:match(p)
                if x and type(y) == "string" and y:find("|Hitem:", 1, true) then who, link = x, y; break end
            end
            if not (who and link) then return end
            local function Keep(again)
                local _, _, q = ns:GetItemInfo(link)
                if type(q) == "number" and not Secret(q) then
                    if q >= 3 then
                        live.given15 = type(live.given15) == "table" and live.given15 or {}
                        if #live.given15 < 60 then live.given15[#live.given15 + 1] = { who = who, link = link, at = Now() } end
                    end
                elseif again then ns:After(2, function() pcall(Keep, false) end) end
            end
            Keep(true)
        elseif event == "ENCOUNTER_START" then
            local inst = Instance()
            local name = Str(b)
            if not (inst and name) then fight = nil return end
            fight = { boss = name, instance = inst, start = Now(), marks = {} }
            local rec = Store("phases15")[ns.BossKey(name) or ""]
            local line = ns.Phases15Line(rec)
            if line then ns:PrintRaw(ns:AccentHex() .. name .. ":|r " .. line) end
        elseif event == "ENCOUNTER_END" then
            local was = fight
            fight = nil
            local name = Str(b)
            if not (was and name and name == was.boss) then return end
            local won = ns.Is(e, 1) or ns.Is(e, true)
            local places = Store("tries15")
            places[was.instance] = type(places[was.instance]) == "table" and places[was.instance] or {}
            places[was.instance][name] = ns.Tries15Add(places[was.instance][name], won, was.low, Now())
            if won then ns.Phases15Learn(Store("phases15"), name, was.marks, Now() - was.start) end
        elseif event == "UPDATE_FACTION" then
            if not live or repWait then return end
            repWait = true
            ns:After(1, function()
                repWait = false
                local now = CurrentRun()
                if now and not now.left and type(now.rep0) == "table" then pcall(ns.RepRuns15Gain, now, RepSnapshot()) end
            end)
        end
    end))
    -- How close a wipe came: the boss's health, only where the game gives it as a number.
    ns:Every(1, "Tries", function()
        if not fight then return end
        local okE, exists = pcall(UnitExists, "boss1")
        if not (okE and ns.Is(exists, true)) then return end
        local okH, h = pcall(UnitHealth, "boss1")
        local okM, m = pcall(UnitHealthMax, "boss1")
        h, m = okH and Num(h), okM and Num(m)
        if h and m and m > 0 then
            local pct = h / m * 100
            if not fight.low or pct < fight.low then fight.low = pct end
        end
    end)
end)

------------------------------------------------------------------------------------------
-- (37) After a kill: the next boss, when it can drop something on your wishlist (with the loot browser).
------------------------------------------------------------------------------------------
ns:NewModule("lootBook", function()
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "ENCOUNTER_END")
    ev:SetScript("OnEvent", ns:Guard("Next boss", function(_, _, _, name, _, _, success)
        local boss = Str(name)
        local inst = Instance()
        if not (boss and inst) or not (ns.Is(success, 1) or ns.Is(success, true)) then return end
        sessionKills[inst] = sessionKills[inst] or {}
        sessionKills[inst][boss] = true
        ns:After(1, function()
            local nextBoss = ns.Bosses15Next(ns.Bosses15Order(Runs(), inst, Book()), KilledHere(inst))
            if not nextBoss then return end
            local wished = Wished(nextBoss, inst)
            if #wished > 0 then ns:Print("Next boss, %s, can drop from your wishlist: %s", nextBoss, table.concat(wished, ", ")) end
        end)
    end))
end)

------------------------------------------------------------------------------------------
-- (35) A monster's note when you target it inside a dungeon or raid: once in five minutes per monster.
------------------------------------------------------------------------------------------
ns:NewModule("bossNotes", function()
    local said = {}
    ns.mobNoteSaid155 = said                         -- (15.5) shared with the notes said as a nameplate comes into view
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "PLAYER_TARGET_CHANGED")
    ev:SetScript("OnEvent", ns:Guard("Monster notes", function()
        if not Instance() then return end
        local name = MobTarget()
        local e = name and ns.MobNote15(name)
        if not e then return end
        local now = GetTime and GetTime() or 0
        local key = ns.BossKey(name)
        if said[key] and now - said[key] < 300 then return end
        said[key] = now
        ns:PrintRaw(ns:AccentHex() .. name .. ":|r " .. tostring(e.text):gsub("|", "||"))
    end))
end)

------------------------------------------------------------------------------------------
-- (33) A heads-up when a five-player group has no tank or no healer: once for each line-up.
------------------------------------------------------------------------------------------
ns:NewModule("roleWarn15", function()
    local lastSaid, wait = nil, false
    local WORDS = { TANK = "tank", HEALER = "healer" }
    local function Check()
        wait = false
        if not (IsInGroup and ns.Yes(IsInGroup())) or (IsInRaid and ns.Yes(IsInRaid())) then lastSaid = nil; return end
        local okN, n = pcall(GetNumGroupMembers)
        n = okN and Num(n) or 0
        local _, kind = Instance()
        if not (n >= 5 or (kind == "party" and n >= 3)) then return end
        local roles, units = {}, { "player", "party1", "party2", "party3", "party4" }
        for _, u in ipairs(units) do
            local okE, exists = pcall(UnitExists, u)
            if okE and ns.Is(exists, true) then
                local ok, r = pcall(UnitGroupRolesAssigned, u)
                roles[#roles + 1] = (ok and type(r) == "string" and not Secret(r)) and r or "NONE"
            end
        end
        local missing = ns.RoleWarn15Missing(roles)
        local key = table.concat(missing, ",") .. ":" .. table.concat(roles, ",")
        if #missing == 0 then lastSaid = key; return end
        if key == lastSaid then return end
        lastSaid = key
        local words = {}
        for _, m in ipairs(missing) do words[#words + 1] = ns:Tr(WORDS[m]) end
        ns:Print("Heads-up: this group has no %s.", table.concat(words, " " .. ns:Tr("and") .. " "))
    end
    ns.roleWarn15Check = Check
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "GROUP_ROSTER_UPDATE", "PLAYER_ROLES_ASSIGNED", "PLAYER_ENTERING_WORLD" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Role warning", function()
        if wait then return end
        wait = true
        ns:After(3, function() pcall(Check) end)
    end))
end)
