local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
local Secret = function(v) return ns:IsSecret(v) end
local function Plain(v, kind)
    if Secret(v) or type(v) ~= (kind or "number") then return false end
    return type(v) ~= "number" or (v == v and math.abs(v) < math.huge)
end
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
local function KnownByName(name) return ns.CombatKnownByName and ns.CombatKnownByName(name) or false end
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
    width = Plain(width) and math.max(1, math.min(120, math.floor(width))) or ns.FIGHT_DETAILS.track
    local marks = {}
    for i = 1, width do marks[i] = "-" end
    if Plain(length) and length > 0 then
        for _, t in ipairs(type(times) == "table" and times or {}) do
            if Plain(t) then
                local i = math.max(1, math.min(width, math.floor(t / length * width) + 1))
                marks[i] = "o"
            end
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

