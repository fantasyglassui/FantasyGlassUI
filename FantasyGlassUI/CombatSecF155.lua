local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (15.5) Combat, classes and frames, section F of the 15.5 plan. Everything here shows something; nothing
-- casts, presses, buys or sends anything for you.
--   fightDetails     (ideas 101, 102, 103, 114) more in /fgui fights: what you pressed and what on your rotation
--                    list you did not, time spent with full energy, rage or mana, when your cooldowns went, and
--                    the healing you received
--   dummy runs       (idea 116) /fgui dummy 60: damage per second over a set time, with a bell when it is up
--   death export     (idea 115) /fgui death export: the death recap as plain text to copy and paste yourself
--   castWatch        (idea 111) your own list of enemy spells worth interrupting: a warning when one begins
--   myAggroRim       (idea 110) in a group, your own frame's rim lights while monsters attack you
--   groupLowSound    (idea 108) a sound you choose when a party or raid member's health runs low (raidLowHealth,
--                    the red wash on raid cells, is in RaidFrames.lua; party frames had it already)
--   talent plan      (idea 117) /fgui talentplan: your own notes per level, said when you reach it (a plan only)
--   class guide      (idea 118) /fgui classguide: a page for your class written for WoW: Forever
--   leaveTownCheck   (ideas 119, 120) as you leave a town: ammo and pet food, soul shards, poisons running low
-- (Party pets, idea 106, are in UnitFrames.lua.) A value the game hides in a fight is left out, never worked out.
------------------------------------------------------------------------------------------

local function Plain(v, kind) return v ~= nil and not Secret(v) and type(v) == (kind or "number") end
local function Num(n)
    if type(BreakUpLargeNumbers) == "function" then local ok, s = pcall(BreakUpLargeNumbers, n); if ok and type(s) == "string" then return s end end
    return tostring(n)
end
local function Trim(s) return ns.Trim and ns.Trim(s or "") or (s or "") end
local function SpellName(id)
    if not (Plain(id) and C_Spell and C_Spell.GetSpellName) then return nil end
    local ok, n = pcall(C_Spell.GetSpellName, id)
    if ok and Plain(n, "string") and n ~= "" then return n end
end
local function MyClass()
    local ok, _, class = pcall(UnitClass, "player")
    if ok and Plain(class, "string") then return class end
end
local function MyLevel()
    local ok, level = pcall(UnitLevel, "player")
    return (ok and Plain(level)) and level or 1
end
-- Words a player typed, safe to keep and show: no game codes, one line, at most `most` letters.
local function Clean(text, most)
    if not Plain(text, "string") then return "" end
    text = text:gsub("|", ""):gsub("[\r\n]+", " ")
    text = Trim(text)
    if #text > (most or 120) then text = text:sub(1, most or 120) end
    return text
end

------------------------------------------------------------------------------------------
-- 101, 102, 103 and 114. More in each fight of /fgui fights (fightDetails, off as it comes).
------------------------------------------------------------------------------------------
ns.FIGHT_DETAILS = { casts = 8, forgot = 4, longEnough = 15, cooldown = 10000, cooldowns = 6, keep = 300, track = 24 }
ns.FIGHT_AUTO = { [75] = true, [6603] = true, [5019] = true }       -- Auto Shot, Attack, Shoot (a wand): not pressed each time
-- Casts, oldest first ({ id, name, t }) -> { { name, n } } most first, and how many in all.
function ns.FightCastCounts(casts, most)
    local by, order = {}, {}
    for _, c in ipairs(type(casts) == "table" and casts or {}) do
        if type(c) == "table" and type(c.name) == "string" then
            if not by[c.name] then by[c.name] = { name = c.name, n = 0 }; order[#order + 1] = by[c.name] end
            by[c.name].n = by[c.name].n + 1
        end
    end
    table.sort(order, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.name < b.name end)
    local out, total = {}, 0
    for i, e in ipairs(order) do
        total = total + e.n
        if i <= (most or ns.FIGHT_DETAILS.casts) then out[#out + 1] = e end
    end
    return out, total
end
-- Your rotation list's entries you know and did not use. entries: { { id, buff, below, form, off } }; name(id) gives
-- a spell's name, known(name) whether you have it; used = { [name] = n }. Spells that wait for something (a buff kept
-- up before the pull, a target low on health, a form) are passed by: not using those says nothing.
function ns.FightForgot(entries, used, name, known, most)
    local out, seen = {}, {}
    for _, e in ipairs(type(entries) == "table" and entries or {}) do
        if type(e) == "table" and not e.off and not e.buff and not e.below and not e.form then
            local n = name(e.id)
            if n and not seen[n] and not (used and used[n]) and known(n) then
                seen[n] = true
                out[#out + 1] = n
                if #out >= (most or ns.FIGHT_DETAILS.forgot) then break end
            end
        end
    end
    return out
end
-- Each cooldown's uses: casts { id, name, t }, base(id) its cooldown in ms (nil: unknown) -> { { name, times } }.
function ns.FightCooldownTimes(casts, base, at, most)
    local by, order = {}, {}
    for _, c in ipairs(type(casts) == "table" and casts or {}) do
        if type(c) == "table" and type(c.name) == "string" and type(c.t) == "number" then
            local ms = base(c.id)
            if type(ms) == "number" and ms >= (at or ns.FIGHT_DETAILS.cooldown) then
                if not by[c.name] then by[c.name] = { name = c.name, times = {} }; order[#order + 1] = by[c.name] end
                table.insert(by[c.name].times, c.t)
            end
        end
    end
    local out = {}
    for i = 1, math.min(#order, most or ns.FIGHT_DETAILS.cooldowns) do out[i] = order[i] end
    return out
end
-- A cooldown's uses on a line of `width` marks: "o" where it went, "-" elsewhere.
function ns.FightTrack(times, length, width)
    width = width or ns.FIGHT_DETAILS.track
    local marks = {}
    for i = 1, width do marks[i] = "-" end
    if type(length) == "number" and length > 0 then
        for _, t in ipairs(type(times) == "table" and times or {}) do
            local i = math.max(1, math.min(width, math.floor(t / length * width) + 1))
            marks[i] = "o"
        end
    end
    return "[" .. table.concat(marks) .. "]"
end
-- One look at your power while you fight: adds `dt` to the time at full (and what that cost, from the regeneration
-- the game gives) for its kind. state = { [kind] = { full, lost } }. Hidden values add nothing.
function ns.FightPowerStep(state, kind, power, max, dt, regen)
    if not (Plain(kind) and Plain(power) and Plain(max) and Plain(dt)) or max <= 0 or dt <= 0 then return false end
    if power < max then return false end
    local s = state[kind] or { full = 0, lost = 0 }
    state[kind] = s
    s.full = s.full + dt
    if Plain(regen) and regen > 0 then s.lost = s.lost + regen * dt end
    return true
end
ns.FIGHT_POWER_WORD = { [0] = "Mana", [1] = "Rage", [3] = "Energy", [6] = "Runic power" }
-- The kind you spent longest at full -> { kind, word, full, lost }, or nil (none worth a line: under two seconds).
function ns.FightPowerWaste(state)
    local best
    for kind, s in pairs(type(state) == "table" and state or {}) do
        if ns.FIGHT_POWER_WORD[kind] and s.full >= 2 and (not best or s.full > best.full) then
            best = { kind = kind, word = ns.FIGHT_POWER_WORD[kind], full = s.full, lost = math.floor(s.lost + 0.5) }
        end
    end
    return best
end
-- A heal you received (UNIT_COMBAT "HEAL"): heal = { total, n, big, crits, hidden }.
function ns.FightHealIn(heal, amount, flag)
    heal.n = heal.n + 1
    if not Plain(amount) then heal.hidden = heal.hidden + 1; return heal end
    heal.total = heal.total + amount
    if amount > heal.big then heal.big = amount end
    if not Secret(flag) and flag == "CRITICAL" then heal.crits = heal.crits + 1 end
    return heal
end
-- The lines /fgui fights adds under one fight.
function ns.FightDetailLines(f)
    local lines, dim = {}, ns:ToneHex("dim")
    if type(f) ~= "table" then return lines end
    if type(f.casts) == "table" and #f.casts > 0 then
        local parts = {}
        for _, c in ipairs(f.casts) do parts[#parts + 1] = c.name .. " x" .. c.n end
        lines[#lines + 1] = { left = "  " .. ns:Tr("You pressed"), right = format(ns:TrN(f.castsTotal or 0, "%d cast", "%d casts"), f.castsTotal or 0) }
        lines[#lines + 1] = { left = "    " .. table.concat(parts, ", "), wrap = true }
    end
    if type(f.forgot) == "table" and #f.forgot > 0 then
        lines[#lines + 1] = { left = "  " .. ns:SignalHex("warn") .. ns:Tr("On your rotation list, not used:") .. "|r " .. table.concat(f.forgot, ", "), wrap = true }
    end
    if type(f.cds) == "table" and #f.cds > 0 then
        lines[#lines + 1] = { left = "  " .. ns:Tr("Cooldowns") }
        for _, c in ipairs(f.cds) do
            local at = {}
            for _, t in ipairs(c.times) do at[#at + 1] = ns.Clock(t) end
            lines[#lines + 1] = { left = "    " .. c.name .. "  " .. dim .. ns.FightTrack(c.times, f.length) .. "|r", right = table.concat(at, ", ") }
        end
    end
    if type(f.waste) == "table" then
        local text = format(ns:Tr("%s at full: %d s"), ns:Tr(f.waste.word), math.floor(f.waste.full + 0.5))
        if (f.waste.lost or 0) > 0 then text = text .. " " .. format(ns:Tr("(about %s lost)"), Num(f.waste.lost)) end
        lines[#lines + 1] = { left = "  " .. text }
    end
    local h = f.healIn
    if type(h) == "table" and h.n > 0 then
        local right = (h.total > 0) and Num(h.total) or ""
        local text = format(ns:TrN(h.n, "Healing you received: %d heal", "Healing you received: %d heals"), h.n)
        if h.big > 0 then text = text .. ", " .. format(ns:Tr("the biggest %s"), Num(h.big)) end
        if h.crits > 0 then text = text .. ", " .. format(ns:TrN(h.crits, "%d critical", "%d critical"), h.crits) end
        if h.hidden > 0 then text = text .. " " .. dim .. format(ns:Tr("(%d the game kept hidden)"), h.hidden) .. "|r" end
        lines[#lines + 1] = { left = "  " .. text, right = right, color = { 0.4, 1, 0.5 } }
    end
    return lines
end

local KnownByName
do
    local cache = {}
    function KnownByName(name)
        if cache[name] ~= nil then return cache[name] end
        local found = false
        if C_Spell and C_Spell.GetSpellInfo then
            local ok, info = pcall(C_Spell.GetSpellInfo, name)
            local sid = ok and type(info) == "table" and not Secret(info) and rawget(info, "spellID") or nil
            if Plain(sid) then
                for _, fn in ipairs({ C_SpellBook and C_SpellBook.IsSpellKnown, C_SpellBook and C_SpellBook.IsSpellInSpellBook }) do
                    if type(fn) == "function" then
                        local okK, v = pcall(fn, sid)
                        if okK and ns.Is(v, true) then found = true; break end
                    end
                end
            end
        end
        cache[name] = found
        return found
    end
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "SPELLS_CHANGED", "LEARNED_SPELL_IN_TAB" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", function() for k in pairs(cache) do cache[k] = nil end end)
end
local function BaseCooldown(id)
    if not (Plain(id) and type(GetSpellBaseCooldown) == "function") then return nil end
    local ok, ms = pcall(GetSpellBaseCooldown, id)
    return (ok and Plain(ms)) and ms or nil
end

local lastFight                                              -- (what fightDetails saw in the fight just ended)
ns:NewModule("fightDetails", function()
    local cur
    local ticker = CreateFrame("Frame")
    ticker:Hide()
    local acc = 0
    ticker:SetScript("OnUpdate", ns:Guard("Fight details", function(_, e)
        acc = acc + (e or 0)
        if acc < 0.25 or not cur then return end
        local dt = acc
        acc = 0
        local okT, kind = pcall(UnitPowerType, "player")
        if not okT or not Plain(kind) then return end
        local okP, p = pcall(UnitPower, "player", kind)
        local okM, m = pcall(UnitPowerMax, "player", kind)
        local regen
        if type(GetPowerRegen) == "function" then
            local okR, idle, active = pcall(GetPowerRegen)
            if okR then regen = Plain(active) and active or (Plain(idle) and idle or nil) end
        end
        if kind == 1 then regen = nil end                       -- (rage does not come back by itself: only the time is said)
        if okP and okM then ns.FightPowerStep(cur.power, kind, p, m, dt, regen) end
    end))
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do pcall(ev.RegisterEvent, ev, e) end
    pcall(ev.RegisterUnitEvent, ev, "UNIT_SPELLCAST_SUCCEEDED", "player")
    pcall(ev.RegisterUnitEvent, ev, "UNIT_COMBAT", "player")
    ev:SetScript("OnEvent", ns:Guard("Fight details", function(_, event, _, a2, a3, a4)
        if event == "PLAYER_REGEN_DISABLED" then
            cur = { start = GetTime(), casts = {}, power = {}, healIn = { total = 0, n = 0, big = 0, crits = 0, hidden = 0 } }
            acc = 0
            ticker:Show()
        elseif event == "PLAYER_REGEN_ENABLED" then
            ticker:Hide()
            if cur then cur.ended = GetTime(); lastFight = cur end
            cur = nil
        elseif not cur then
            return
        elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
            local id = a3
            if not Plain(id) or ns.FIGHT_AUTO[id] or #cur.casts >= ns.FIGHT_DETAILS.keep then return end
            local name = SpellName(id)
            if name then cur.casts[#cur.casts + 1] = { id = id, name = name, t = GetTime() - cur.start } end
        elseif event == "UNIT_COMBAT" then
            if not Secret(a2) and a2 == "HEAL" then ns.FightHealIn(cur.healIn, a4, a3) end
        end
    end))
end, { "fightLog" })
-- Called by the fight log (CombatReview15.lua) with a fight's record before it is kept.
function ns.FightDetailsAttach(rec, seen)
    seen = seen or lastFight
    if type(rec) ~= "table" or type(seen) ~= "table" then return rec end
    if not seen.ended or math.abs(GetTime() - seen.ended) > 10 then return rec end     -- (another fight's)
    lastFight = nil
    rec.casts, rec.castsTotal = ns.FightCastCounts(seen.casts)
    local used = {}
    for _, c in ipairs(seen.casts) do used[c.name] = true end
    if (rec.length or 0) >= ns.FIGHT_DETAILS.longEnough and ns.RotationMine and ns.RotationSpellName then
        local okL, list = pcall(ns.RotationMine)
        if okL then rec.forgot = ns.FightForgot(list, used, ns.RotationSpellName, KnownByName) end
    end
    rec.cds = ns.FightCooldownTimes(seen.casts, BaseCooldown)
    rec.waste = ns.FightPowerWaste(seen.power)
    if seen.healIn and seen.healIn.n > 0 then rec.healIn = seen.healIn end
    return rec
end

------------------------------------------------------------------------------------------
-- 116. Dummy runs (/fgui dummy 60): the next fight is timed; a bell rings when the time is up (stop then), and when
-- the fight ends its damage (the game's meter, as in /fgui fights) over the time makes your damage per second.
------------------------------------------------------------------------------------------
ns.DUMMY = { default = 60, least = 10, most = 600, keep = 10 }
-- seconds asked for -> a number in range, or nil
function ns.DummySeconds(text)
    text = Trim(text)
    if text == "" then return ns.DUMMY.default end
    local n = tonumber(text:match("^(%d+)%s*s?$") or "")
    if not n then return nil end
    return math.max(ns.DUMMY.least, math.min(ns.DUMMY.most, n))
end
-- A run from a fight's record: damage over the time asked (or the fight, when it was shorter). nil: no damage known.
function ns.DummyResult(rec, seconds)
    if type(rec) ~= "table" or type(rec.damageTotal) ~= "number" or rec.damageTotal <= 0 then return nil end
    local over = math.max(1, math.min(rec.length or seconds, seconds))
    return { at = rec.at or time(), seconds = seconds, over = over, damage = rec.damageTotal,
             dps = math.floor(rec.damageTotal / over + 0.5), label = rec.label }
end
function ns.DummyKeep(list, run, keep)
    table.insert(list, 1, run)
    while #list > (keep or ns.DUMMY.keep) do table.remove(list) end
    return list
end
local dummy = { armed = nil, started = nil }
ns.dummyState = dummy
local dummyFrame
local function DummyFrame()
    if dummyFrame then return dummyFrame end
    dummyFrame = CreateFrame("Frame")
    pcall(dummyFrame.RegisterEvent, dummyFrame, "PLAYER_REGEN_DISABLED")
    dummyFrame:SetScript("OnEvent", ns:Guard("Dummy run", function()
        if not dummy.armed or dummy.started then return end
        dummy.started = GetTime()
        local mine = dummy.started
        ns:Print("Dummy run: started, %d seconds.", dummy.armed)
        ns:After(dummy.armed, function()
            if dummy.started ~= mine then return end
            ns:Flash(ns:Tr("Time: stop attacking"), 1, 0.82, 0.2)
            if PlaySound and SOUNDKIT then pcall(PlaySound, SOUNDKIT.READY_CHECK or 8960, "Master") end
        end)
    end))
    return dummyFrame
end
-- The fight log hands every fight here; one started by an armed run becomes its result.
function ns.DummyFightDone(rec)
    if not (dummy.armed and dummy.started) then return nil end
    local seconds = dummy.armed
    dummy.armed, dummy.started = nil, nil
    local run = ns.DummyResult(rec, seconds)
    if not run then ns:Print("Dummy run: the game did not share your damage, so there is nothing to show."); return nil end
    ns.DummyKeep(ns:SavedList("dummyRuns155"), run)
    ns:Print("Dummy run: %s damage a second over %d seconds (%s in all).", Num(run.dps), math.floor(run.over + 0.5), Num(run.damage))
    return run
end
function ns.DummyLines(list)
    local lines, best = {}, 0
    for _, r in ipairs(type(list) == "table" and list or {}) do if type(r.dps) == "number" and r.dps > best then best = r.dps end end
    for _, r in ipairs(type(list) == "table" and list or {}) do
        local okD, when = pcall(date, "%d %b %H:%M", r.at)
        local mark = (r.dps == best) and (" " .. ns:AccentHex() .. ns:Tr("best") .. "|r") or ""
        lines[#lines + 1] = { left = ((okD and type(when) == "string") and when or "") .. "  " .. format(ns:Tr("%d s"), math.floor((r.over or 0) + 0.5)) .. mark,
                              right = Num(r.dps), bar = best > 0 and r.dps / best or nil }
    end
    return lines
end
function ns:DummyCommand(text)
    local word = Trim(text):lower()
    if word == "list" then
        return ns:ShowList("DummyRuns155", "Dummy runs", ns.DummyLines(ns:SavedList("dummyRuns155")),
            "Damage a second in each timed run, newest first. /fgui dummy 60 starts another.", 400, 320)
    elseif word == "clear" then
        local list = ns:SavedList("dummyRuns155")
        for i = #list, 1, -1 do list[i] = nil end
        ns:Print("Dummy runs cleared.")
        return true
    elseif word == "stop" then
        dummy.armed, dummy.started = nil, nil
        ns:Print("Dummy run: stopped.")
        return true
    end
    if not ns.db.fightLog then ns:Print("Dummy runs read the fight log: switch on \"Fight log\" in Combat first."); return false end
    local seconds = ns.DummySeconds(text)
    if not seconds then ns:Print("Dummy run: give the time in seconds, as /fgui dummy 60."); return false end
    DummyFrame()
    dummy.armed, dummy.started = seconds, nil
    ns:Print("Dummy run: start attacking when ready; the next %d seconds of the fight count. A bell rings when to stop.", seconds)
    return true
end

------------------------------------------------------------------------------------------
-- 115. The death recap as text to copy (/fgui death export): the hits with who dealt them, then what your own frame
-- saw. Copy it and paste it where you like; nothing is sent to anyone.
------------------------------------------------------------------------------------------
local function Amount(v)
    if Plain(v) and v > 0 then return Num(v) end
    return Secret(v) and "?" or ""
end
function ns.DeathExportText(d, who, when)
    if type(d) ~= "table" then return nil end
    local out = { format(ns:Tr("Death log: %s, %s"), who or "?", when or "") }
    if type(d.hits) == "table" and #d.hits > 0 then
        out[#out + 1] = ns:Tr("The last hits, newest first:")
        for _, h in ipairs(d.hits) do
            local what = h.spell or ns:Tr("Hit")
            if h.source then what = format(ns:Tr("%s from %s"), what, h.source) end
            local row = format("  -%.1fs  %s  %s", tonumber(h.ago) or 0, what, Amount(h.amount))
            if h.school then row = row .. " (" .. h.school .. ")" end
            if h.crit then row = row .. " " .. ns:Tr("critical") end
            out[#out + 1] = row
        end
    end
    if type(d.events) == "table" and #d.events > 0 and type(d.at) == "number" then
        out[#out + 1] = ns:Tr("What my frame saw, oldest first:")
        local taken = 0
        for _, e in ipairs(d.events) do
            local row = format("  -%.1fs  %s  %s", math.max(0, d.at - (tonumber(e.t) or d.at)), ns:Tr(e.kind or "Hit"), Amount(e.amount))
            if e.school then row = row .. " (" .. e.school .. ")" end
            if e.crit then row = row .. " " .. ns:Tr("critical") end
            out[#out + 1] = row
            if e.kind == "Hit" and Plain(e.amount) then taken = taken + e.amount end
        end
        if taken > 0 then out[#out + 1] = format(ns:Tr("Damage taken in these seconds: %s"), Num(taken)) end
    end
    if #out == 1 then out[#out + 1] = ns:Tr("Nothing was seen before this death.") end
    return table.concat(out, "\n")
end
function ns:ShowDeathExport()
    local d = ns.deathRecap and ns.deathRecap.last
    if not d then ns:Print("Nothing to show yet: you have not died this session."); return false end
    local okN, me = pcall(UnitName, "player")
    local okD, when = pcall(date, "%Y-%m-%d %H:%M")
    local text = ns.DeathExportText(d, (okN and Plain(me, "string")) and me or nil, (okD and type(when) == "string") and when or "")
    if ns.ShowTextWindow then ns:ShowTextWindow("Death log", text) end
    return text
end

------------------------------------------------------------------------------------------
-- 111. Cast watch (castWatch, off as it comes): enemy spells worth interrupting, from your own list
-- (/fgui castwatch Shadow Bolt Volley = kick it or step out of sight). When your target, focus or an enemy with a
-- nameplate begins one, its name and your note show in the middle of the screen with a sound. Where the game hides
-- a cast's name (boss fights), nothing can be compared, so nothing is said there.
------------------------------------------------------------------------------------------
-- "Spell name = note" -> name, note (or nil when there is no name)
function ns.CastWatchParse(text)
    text = Clean(text, 160)
    local name, note = text:match("^(.-)%s*=%s*(.*)$")
    name = Trim(name or text)
    if name == "" then return nil end
    note = Trim(note or "")
    return name:sub(1, 60), note ~= "" and note:sub(1, 80) or nil
end
function ns.CastWatchFind(list, name)
    if not Plain(name, "string") or type(list) ~= "table" then return nil end
    local low = name:lower()
    for i, e in ipairs(list) do
        if type(e) == "table" and type(e.name) == "string" and e.name:lower() == low then return e, i end
    end
    return nil
end
function ns.CastWatchUnit(unit)
    if not Plain(unit, "string") then return false end
    return unit == "target" or unit == "focus" or unit:match("^nameplate%d+$") ~= nil
end
local function CastList() return ns:SavedList("castWatch155", true) end
function ns:CastWatchCommand(text)
    local list = CastList()
    local raw = Trim(text)
    local verb, rest = raw:match("^(%S+)%s*(.*)$")
    verb = verb and verb:lower()
    if raw == "" then
        local lines = {}
        for _, e in ipairs(list) do lines[#lines + 1] = { left = e.name, right = e.note or "" } end
        ns:ShowList("CastWatch155", "Casts to interrupt", lines,
            "/fgui castwatch <spell> = <note> adds one; /fgui castwatch remove <spell> takes it off. Needs Cast watch on.", 420, 320)
        return #list
    end
    if verb == "remove" then
        local e, i = ns.CastWatchFind(list, Trim(rest))
        if not i then ns:Print("Cast watch: \"%s\" is not on the list.", Trim(rest)); return false end
        table.remove(list, i)
        ns:Print("Cast watch: removed \"%s\".", e.name)
        return true
    end
    local name, note = ns.CastWatchParse(raw)
    if not name then return false end
    local e = ns.CastWatchFind(list, name)
    if e then e.note = note
    elseif #list >= 60 then ns:Print("Cast watch: the list is full (60)."); return false
    else list[#list + 1] = { name = name, note = note } end
    ns:Print("Cast watch: \"%s\" added.", name)
    if not ns.db.castWatch then ns:Print("Switch on \"Cast watch\" in Combat for the warnings.") end
    return true
end
ns:NewModule("castWatch", function()
    local said = {}
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_CHANNEL_START" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Cast watch", function(_, event, unit)
        if not ns.CastWatchUnit(unit) or #CastList() == 0 then return end
        if not ns.Yes(UnitCanAttack("player", unit)) then return end
        local ok, name = pcall(event == "UNIT_SPELLCAST_START" and UnitCastingInfo or UnitChannelInfo, unit)
        if not ok or not Plain(name, "string") then return end           -- (hidden by the game: nothing to compare)
        local e = ns.CastWatchFind(CastList(), name)
        if not e then return end
        local now = GetTime()
        if said[e.name] and now - said[e.name] < 2 then return end
        said[e.name] = now
        local r, g, b = ns:Signal("warn")
        ns:Flash(format(ns:Tr("Interrupt: %s"), e.name) .. (e.note and (" - " .. e.note) or ""), r, g, b)
        if not (ns.PlayCombatCue and ns.PlayCombatCue("kick", true)) and PlaySound and SOUNDKIT then pcall(PlaySound, SOUNDKIT.RAID_WARNING or 8959, "Master") end
    end))
end)

------------------------------------------------------------------------------------------
-- 110. Your own frame's rim while monsters attack you (myAggroRim, off as it comes): only in a group, where it
-- means something. The warning color as you are about to pull them, the danger color with aggro; a tank's is the
-- good color. A threat the game hides in a fight shows nothing.
------------------------------------------------------------------------------------------
function ns.MyAggroTone(status, inGroup, tank)
    if not inGroup or not Plain(status) or status < 2 then return nil end
    if tank then return "good" end
    return status >= 3 and "bad" or "warn"
end
ns:NewModule("myAggroRim", function()
    local function Update()
        local f = ns.ufStarcutMain and ns.ufStarcutMain.player
        if type(f) ~= "table" or type(f.health) ~= "table" or not ns.FrameRim then return end
        local ok, s = pcall(UnitThreatSituation, "player")
        local tone = ns.MyAggroTone(ok and s or nil, ns.Yes(IsInGroup and IsInGroup()), ns.db.role == "TANK")
        if tone then
            local r, g, b = ns:Signal(tone)
            ns.FrameRim(f, f.health, "threat", r, g, b)
        else
            ns.FrameRim(f, f.health, "threat")
        end
        return tone
    end
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterUnitEvent, ev, "UNIT_THREAT_SITUATION_UPDATE", "player")
    for _, e in ipairs({ "PLAYER_REGEN_ENABLED", "GROUP_ROSTER_UPDATE" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Aggro rim", function() Update() end))
    ns.myAggroRimTest = { Update = Update }
end, nil, { "unitFrames" })

------------------------------------------------------------------------------------------
-- 108. A sound you choose (groupLowSoundPick) when someone in your party or raid falls low in a fight
-- (groupLowSound, off as it comes): once as they fall under a third of their health, again only after they are
-- back over half. Health the game hides (boss fights) is not read, so it stays quiet there.
------------------------------------------------------------------------------------------
ns.GROUP_LOW_SOUNDS = { cue = true, warning = true, bell = true, theme = true }
-- The sound to play: "file", path or "kit", id.
function ns.GroupLowSoundFor(pick, style)
    if pick == "warning" then return "kit", (SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959 end
    if pick == "bell" then return "kit", (SOUNDKIT and SOUNDKIT.ALARM_CLOCK_WARNING_3) or 12889 end
    if pick == "theme" then return "file", ns.MEDIA .. "sounds\\" .. (type(style) == "string" and style:lower() or "glass") .. "_warn.ogg" end
    return "file", ns.MEDIA .. "sounds\\cue_lowhealth.ogg"
end
function ns.PlayGroupLowSound()
    local pick = ns.db and ns.db.groupLowSoundPick
    local how, what = ns.GroupLowSoundFor(ns.GROUP_LOW_SOUNDS[pick] and pick or "cue", ns.style)
    if how == "kit" then return PlaySound and pcall(PlaySound, what, "Master") end
    return PlaySoundFile and pcall(PlaySoundFile, what, "Master")
end
function ns.GroupLowUnit(unit)
    if not Plain(unit, "string") then return false end
    return unit:match("^party%d$") ~= nil or unit:match("^raid%d+$") ~= nil
end
ns:NewModule("groupLowSound", function()
    local armed, last = {}, 0
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "UNIT_HEALTH", "PLAYER_REGEN_ENABLED" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Group low health sound", function(_, event, unit)
        if event == "PLAYER_REGEN_ENABLED" then armed = {}; return end
        if not ns.GroupLowUnit(unit) or not InCombatLockdown() then return end
        if ns.Yes(UnitIsUnit(unit, "player")) or ns.Yes(UnitIsDeadOrGhost(unit)) then return end
        local hp, max = UnitHealth(unit), UnitHealthMax(unit)
        if not (Plain(hp) and Plain(max)) or max <= 0 then return end
        local fire
        fire, armed[unit] = ns.CueLowHealthStep(hp / max, armed[unit])
        local now = GetTime()
        if fire and now - last >= 2 then last = now; ns.PlayGroupLowSound() end
    end))
end)

------------------------------------------------------------------------------------------
-- 117. Talent plan (/fgui talentplan): your own notes for the levels ahead ("12 Improved Rend"), kept for this
-- character and said in chat as you reach each level. A plan only: your talents are yours to choose in the game.
------------------------------------------------------------------------------------------
ns.TALENT_PLAN = { first = 10, last = 60 }
local function PlanStore()
    if type(ns.root) ~= "table" then return {} end
    if type(ns.root.talentPlan155) ~= "table" then ns.root.talentPlan155 = {} end
    local me = ns:CharKey()
    if type(ns.root.talentPlan155[me]) ~= "table" then ns.root.talentPlan155[me] = {} end
    return ns.root.talentPlan155[me]
end
ns.TalentPlanStore = PlanStore
-- "12 Improved Rend" -> 12, "Improved Rend"; "12" -> 12, "" (take it off); else nil
function ns.TalentPlanParse(text)
    local level, note = Trim(text):match("^(%d+)%s*(.*)$")
    level = tonumber(level or "")
    if not level or level < ns.TALENT_PLAN.first or level > ns.TALENT_PLAN.last then return nil end
    return level, Clean(note, 120)
end
function ns.TalentPlanLines(plan, level)
    local lines = {}
    for lv = ns.TALENT_PLAN.first, ns.TALENT_PLAN.last do
        local note = type(plan) == "table" and plan[lv]
        if type(note) == "string" and note ~= "" then
            local tone = (lv <= (level or 0)) and ns:ToneHex("dim") or (lv == (level or 0) + 1 and ns:AccentHex() or "")
            lines[#lines + 1] = { left = tone .. format(ns:Tr("Level %d"), lv) .. (tone ~= "" and "|r" or ""), right = note }
        end
    end
    return lines
end
function ns:TalentPlanCommand(text)
    local plan = PlanStore()
    local raw = Trim(text)
    if raw == "" then
        return ns:ShowList("TalentPlan155", "Your talent plan", ns.TalentPlanLines(plan, MyLevel()),
            "/fgui talentplan <level> <note> writes one; the level alone takes it off. Your next level is lit. A plan only: nothing is learned for you.", 440, 360)
    end
    if raw:lower() == "clear" then
        for k in pairs(plan) do plan[k] = nil end
        ns:Print("Talent plan cleared.")
        return true
    end
    local level, note = ns.TalentPlanParse(raw)
    if not level then ns:Print("Talent plan: start with a level from %d to %d, as /fgui talentplan 12 Improved Rend.", ns.TALENT_PLAN.first, ns.TALENT_PLAN.last); return false end
    if note == "" then plan[level] = nil; ns:Print("Talent plan: level %d taken off.", level)
    else plan[level] = note; ns:Print("Talent plan: level %d, %s.", level, note) end
    return true
end
do
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "PLAYER_LEVEL_UP")
    ev:SetScript("OnEvent", ns:Guard("Talent plan", function(_, _, level)
        if not Plain(level) or type(ns.root) ~= "table" or type(ns.root.talentPlan155) ~= "table" then return end
        local note = PlanStore()[level]
        if type(note) == "string" and note ~= "" then ns:Print("Your talent plan for level %d: %s", level, note) end
    end))
end

------------------------------------------------------------------------------------------
-- 118. Class guide (/fgui classguide [class]): one page for a class, written for WoW: Forever. What the class does,
-- its main abilities (the rotation helper's list, by the game's own names), its class quests from the built-in
-- guides of your faction, and the class tips (/fgui classtips) for every level.
------------------------------------------------------------------------------------------
ns.CLASS_GUIDE = {
    WARRIOR = { roles = "Tank or melee damage.", power = "Rage: it comes from hitting and being hit, and drains away out of a fight.",
                more = { "Three stances: Battle to open, Defensive with a shield to tank, Berserker (level 30 quest) for damage.", "No healing of your own: carry food, bandages and potions." } },
    PALADIN = { roles = "Healer, tank or melee damage.", power = "Mana.",
                more = { "Seals and Judgement are your damage; Blessings and Auras help the whole group.", "You can heal yourself between fights and bring the dead back." } },
    HUNTER = { roles = "Ranged damage, with a pet.", power = "Mana; arrows or bullets for every shot.",
               more = { "Tame your pet at level 10 and keep it fed: an unhappy pet deals less damage.", "Stay out of melee reach: Wing Clip and traps keep monsters away." } },
    ROGUE = { roles = "Melee damage.", power = "Energy, and combo points on your target spent by finishers.",
              more = { "Open from Stealth; keep poisons on your weapons from level 20.", "Sap, Gouge and Blind take monsters out of a fight; Vanish saves a bad pull." } },
    PRIEST = { roles = "Healer, or ranged damage in Shadowform.", power = "Mana.",
               more = { "Power Word: Fortitude for everyone and Shield on whoever takes the hits.", "A wand is your damage early on and costs no mana." } },
    SHAMAN = { roles = "Healer, melee damage or ranged damage.", power = "Mana.",
               more = { "Totems from your class quests: place them before a pull and stay near.", "Weapon imbues and shocks are your quick damage; Ghost Wolf from level 20." } },
    MAGE = { roles = "Ranged damage.", power = "Mana.",
             more = { "Conjure food and water, and frost spells to keep monsters away.", "Polymorph takes one monster out; Counterspell interrupts casters." } },
    WARLOCK = { roles = "Ranged damage, with a demon.", power = "Mana, Life Tap for more; soul shards for some spells.",
                more = { "Demons from class quests: Imp at 1, Voidwalker at 10, Succubus at 20, Felhunter at 30.", "Damage over time on several monsters at once; Drain Soul as one dies gives a shard." } },
    DRUID = { roles = "Healer, tank (Bear) or damage (Cat, or Moonkin at range).", power = "Mana; rage as a Bear, energy as a Cat.",
              more = { "Bear Form (level 10) and Aquatic Form (16) come from class quests; Cat Form (20) and Travel Form (30) from your trainer.", "Innervate and Rebirth help a group as much as any heal." } },
}
-- Class quest notes from guide steps ("[ROGUE] note Class quests: X (level 10)") -> { { name, level } } by level.
function ns.ClassGuideQuests(steps, class)
    local out, seen = {}, {}
    for _, s in ipairs(type(steps) == "table" and steps or {}) do
        if type(s) == "table" and s.kind == "note" and type(s.only) == "table" and s.only[class] and type(s.text) == "string" then
            local name, level = s.text:match("^Class quests: (.-) %(level (%d+)%)$")
            if name and not seen[name] then
                seen[name] = true
                out[#out + 1] = { name = name, level = tonumber(level) }
            end
        end
    end
    table.sort(out, function(a, b) if a.level ~= b.level then return a.level < b.level end return a.name < b.name end)
    return out
end
local questCache = {}
local function FactionQuests(class)
    if questCache[class] then return questCache[class] end
    local okF, faction = pcall(UnitFactionGroup, "player")
    faction = (okF and Plain(faction, "string")) and faction or nil
    local all, seen = {}, {}
    for _, g in pairs(type(ns.builtinGuides) == "table" and ns.builtinGuides or {}) do
        if type(g) == "table" and (not faction or rawget(g, "faction") == faction) then
            local okS, steps = pcall(function() return g.steps end)
            for _, q in ipairs(okS and ns.ClassGuideQuests(steps, class) or {}) do
                if not seen[q.name] then seen[q.name] = true; all[#all + 1] = q end
            end
        end
    end
    table.sort(all, function(a, b) if a.level ~= b.level then return a.level < b.level end return a.name < b.name end)
    questCache[class] = all
    return all
end
function ns.ClassGuideLines(class, level, quests, abilities)
    local g = ns.CLASS_GUIDE[class]
    local lines = {}
    if not g then return lines end
    local acc, dim = ns:AccentHex(), ns:ToneHex("dim")
    local function Head(text) if #lines > 0 then lines[#lines + 1] = { left = " " } end; lines[#lines + 1] = { left = acc .. ns:Tr(text) .. "|r" } end
    Head("What it does")
    lines[#lines + 1] = { left = ns:Tr(g.roles), wrap = true }
    lines[#lines + 1] = { left = ns:Tr(g.power), wrap = true }
    for _, t in ipairs(g.more) do lines[#lines + 1] = { left = ns:Tr(t), wrap = true } end
    if type(abilities) == "table" and #abilities > 0 then
        Head("Main abilities, most important first")
        for _, a in ipairs(abilities) do
            lines[#lines + 1] = { left = (a.known and "" or dim) .. a.name .. (a.known and "" or "|r"), right = a.known and ns:Tr("learned") or (dim .. ns:Tr("not yet") .. "|r") }
        end
    end
    if type(quests) == "table" and #quests > 0 then
        Head("Class quests on your way")
        for _, q in ipairs(quests) do
            local soon = q.level <= (level or 0)
            lines[#lines + 1] = { left = (soon and "" or dim) .. q.name .. (soon and "" or "|r"), right = format(ns:Tr("level %d"), q.level) }
        end
    end
    Head("Tips")
    for _, t in ipairs(ns.ClassTipsFor and ns.ClassTipsFor(class, level) or {}) do
        lines[#lines + 1] = { left = (t.here and "" or dim) .. format("%d-%d  ", t.from, t.to) .. ns:Tr(t.text) .. (t.here and "" or "|r"), wrap = true }
    end
    Head("More")
    lines[#lines + 1] = { left = ns:Tr("/fgui rotation: the rotation helper's list. /fgui talentplan: your talent notes. /fgui fights: your last fights."), wrap = true }
    return lines
end
function ns:ShowClassGuide(text)
    local want = Trim(text):upper():gsub("%s", "")
    local mine = MyClass()
    local class = want ~= "" and want or mine
    if not class or not ns.CLASS_GUIDE[class] then
        ns:Print("Class guide: no class called \"%s\". Try warrior, paladin, hunter, rogue, priest, shaman, mage, warlock or druid.", Trim(text))
        return false
    end
    local abilities = {}
    for _, e in ipairs(ns.ROTATION_DEFAULTS and ns.ROTATION_DEFAULTS[class] or {}) do
        local n = SpellName(e.id)
        if n then
            local dup = false
            for _, a in ipairs(abilities) do if a.name == n then dup = true end end
            if not dup then abilities[#abilities + 1] = { name = n, known = class == mine and KnownByName(n) or false } end
        end
    end
    local quests = InCombatLockdown() and {} or FactionQuests(class)       -- (the guides are read out of a fight only)
    local lines = ns.ClassGuideLines(class, class == mine and MyLevel() or 0, quests, abilities)
    local name = (LOCALIZED_CLASS_NAMES_MALE and LOCALIZED_CLASS_NAMES_MALE[class]) or class
    ns:ShowList("ClassGuide155", format(ns:Tr("Class guide: %s"), name), lines,
        "Written for WoW: Forever. Ability names come from the game; nothing is done for you.", 500, 460, { rawTitle = true })
    return #lines
end

------------------------------------------------------------------------------------------
-- 119 and 120. Leaving town (leaveTownCheck, off as it comes): as you leave a resting place, one line in chat when
-- something your class needs is low: a hunter's arrows or bullets and pet food, a warlock's soul shards, a rogue's
-- poisons. At most once every ten minutes, never in a fight. Buying stays yours to do.
------------------------------------------------------------------------------------------
ns.LEAVE_TOWN = { ammo = 400, food = 10, shards = 3, poisons = 5, every = 600 }
ns.ROGUE_POISONS = { 6947, 6949, 6950, 8926, 8927, 8928, 2892, 2893, 8984, 8985, 20844, 3775, 3776, 5237, 6951, 9186, 10918, 10920, 10921, 10922 }
-- What is low: class, level, have = { ammo, food, pet, shards, poisons } (nil: unknown) -> { words }
function ns.LeaveTownNeeds(class, level, have)
    local out, L = {}, ns.LEAVE_TOWN
    have = type(have) == "table" and have or {}
    if class == "HUNTER" then
        if type(have.ammo) == "number" and have.ammo < L.ammo then out[#out + 1] = format(ns:Tr("arrows or bullets: %d"), have.ammo) end
        if have.pet and type(have.food) == "number" and have.food < L.food then
            out[#out + 1] = have.food == 0 and ns:Tr("no food your pet eats") or format(ns:Tr("pet food: %d"), have.food)
        end
    elseif class == "WARLOCK" then
        if type(have.shards) == "number" and have.shards < L.shards and (level or 0) >= 10 then out[#out + 1] = format(ns:Tr("soul shards: %d"), have.shards) end
    elseif class == "ROGUE" then
        if type(have.poisons) == "number" and have.poisons < L.poisons and (level or 0) >= 20 then out[#out + 1] = format(ns:Tr("poisons: %d"), have.poisons) end
    end
    return out
end
local function Count(id)
    local ok, n = pcall(C_Item.GetItemCount, id)
    return (ok and Plain(n)) and n or nil
end
local function Have(class)
    local have = {}
    if class == "HUNTER" then
        local ammo, kinds = 0, {}
        for bag = 0, 4 do
            local okN, slots = pcall(C_Container.GetContainerNumSlots, bag)
            for slot = 1, (okN and Plain(slots)) and slots or 0 do
                local ok, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
                local id = ok and type(info) == "table" and info.itemID
                if Plain(id) then
                    if kinds[id] == nil then
                        local okI, _, _, _, _, _, classID = pcall(C_Item.GetItemInfoInstant, id)
                        kinds[id] = (okI and Plain(classID)) and classID or false
                    end
                    if kinds[id] == 6 and Plain(info.stackCount) then ammo = ammo + info.stackCount end
                end
            end
        end
        have.ammo = ammo
        have.pet = ns.Yes(UnitExists("pet"))
        local food = ns.Goals14PetFood and ns.Goals14PetFood()
        if type(food) == "table" then
            local n = 0
            for _, f in ipairs(food) do n = n + (tonumber(f.n) or 0) end
            have.food = n
        end
    elseif class == "WARLOCK" then
        have.shards = Count(6265)
    elseif class == "ROGUE" then
        local n, known = 0, false
        for _, id in ipairs(ns.ROGUE_POISONS) do local c = Count(id); if c then known = true; n = n + c end end
        have.poisons = known and n or nil
    end
    return have
end
ns:NewModule("leaveTownCheck", function()
    local class = MyClass()
    if class ~= "HUNTER" and class ~= "WARLOCK" and class ~= "ROGUE" then return end
    local resting, lastSaid = ns.Yes(IsResting and IsResting()), nil
    local function Check()
        local now = ns.Yes(IsResting and IsResting())
        local left = resting and not now
        resting = now
        if not left or InCombatLockdown() or ns.Yes(UnitIsDeadOrGhost("player")) then return nil end
        if lastSaid and GetTime() - lastSaid < ns.LEAVE_TOWN.every then return nil end
        local need = ns.LeaveTownNeeds(class, MyLevel(), Have(class))
        if #need == 0 then return need end
        lastSaid = GetTime()
        ns:Print("Before you leave town: %s.", table.concat(need, ", "))
        return need
    end
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "PLAYER_UPDATE_RESTING")
    ev:SetScript("OnEvent", ns:Guard("Leaving town", function() Check() end))
    ns.leaveTownTest = { Check = Check, Have = Have, Set = function(v) resting = v; lastSaid = nil end }
end)
