-- (14.0) Encounters you were in, kept briefly (/fgui combat history), and a loot chance worked out from the
-- numbers you give (/fgui combat loot chance). Watches only; never acts.
local unpack = unpack or rawget(table, "unpack")
local _, ns = ...
local H, R = ns.roadmap, ns.nextRuntime
local C = {}
H.combat = C
local live
local MAX = 600
local function begin(_, id, name, difficulty)
    id = H.id(id)
    name = H.str(name, 100)
    difficulty = H.num(difficulty, 0, 1000)
    if not (id and name and difficulty) then return end
    local character=R.ask(ns.CharKey,ns)
    local _,equipped=R.ask(GetAverageItemLevel)
    local equipment
    if H.str(character,128) and not character:match('^Unknown %-') and H.num(equipped,1,10000) then equipment={character=character,equipped=equipped} end
    live = {
        id = id,
        equipment = equipment,
        name = name,
        difficulty = difficulty,
        start = R.now(),
        timeline = {},
        interrupts = 0,
        damage = 0,
        healing = 0,
        consumables = 0,
        procs = 0,
        dropped = 0,
        observations = 0,
        source = "explicit observations; no restricted combat log",
    }
end
function C.note(kind, spell, amount)
    if not live then return nil, "no encounter" end
    local kinds = {
        interrupt = true,
        damage = true,
        healing = true,
        consumables = true,
        procs = true,
        mechanic = true,
    }
    if not kinds[kind] then return nil, "invalid event" end
    spell = H.id(spell)
    amount = H.num(amount, 0, 1e12) or 0
    if not spell then return nil, "invalid spell" end
    if kind == "damage" or kind == "healing" then
        live[kind] = live[kind] + amount
    elseif kind == "interrupt" then
        live.interrupts = live.interrupts + 1
    elseif kind == "consumables" or kind == "procs" then
        live[kind] = live[kind] + 1
    end
    live.observations = live.observations + 1
    if #live.timeline < MAX then
        live.timeline[#live.timeline + 1] = { t = math.max(0, R.now() - live.start), kind = kind, spell = spell, amount = amount }
    else
        live.dropped = live.dropped + 1
    end
    return true
end
local function finish(_, id, _, _, _, success)
    id = H.id(id)
    success = H.num(success, 0, 1)
    if not live or live.id ~= id or success == nil then return end
    local s = H.store("encounters")
    if s then
        live.seconds = math.max(0, R.now() - live.start)
        live.success = success == 1
        H.push(s, live, 30)
    end
    live = nil
end
function C.history()
    local s = H.store("encounters")
    return R.copy(s or {})
end
function C.compare(id, difficulty)
    local a = {}
    local interrupts, damage, healing, observed = 0, 0, 0, 0
    for _, r in ipairs(C.history()) do
        if r.id == id and r.difficulty == difficulty and r.success and r.seconds > 0 then
            a[#a + 1] = r.seconds
            if (r.observations or 0) > 0 then
                observed = observed + 1
                interrupts = interrupts + r.interrupts
                damage = damage + r.damage
                healing = healing + r.healing
            end
        end
    end
    if #a == 0 then return nil, "no successful observed encounters" end
    return {
        samples = #a,
        observedSamples = observed,
        medianSeconds = H.median(a),
        bestSeconds = math.min(unpack(a)),
        interruptsPerRun = observed > 0 and interrupts / observed or nil,
        observedDamagePerRun = observed > 0 and damage / observed or nil,
        observedHealingPerRun = observed > 0 and healing / observed or nil,
        label = "partial explicit observations, not complete combat totals",
    }
end
function C.replay(index, from, to)
    local a = C.history()
    local r = a[index]
    if not r then return nil, "unknown encounter" end
    from, to = H.num(from) or 0, H.num(to) or r.seconds
    local out = {}
    for _, e in ipairs(r.timeline) do
        if e.t >= from and e.t <= to then out[#out + 1] = e end
    end
    return { events = out, dropped = r.dropped, seconds = r.seconds }
end
function C.lootChance(p, runs)
    p, runs = H.num(p, 0, 1), H.num(runs, 0, 100000)
    if not (p and runs) or runs ~= math.floor(runs) then return nil, "invalid chance or run count" end
    return {
        chance = 1 - (1 - p) ^ runs,
        expected = runs * p,
        assumption = "independent runs; user supplied rate",
    }
end
function C.runEstimate(instance, difficulty, kills)
    local a = {}
    for _, r in ipairs(R.ask(ns.RunLogged) or {}) do
        if r.instance == instance and r.difficulty == difficulty and R.ask(ns.RunKills, r) == kills then
            local t = H.num(R.ask(ns.RunLength, r), 1)
            if t then a[#a + 1] = t end
        end
    end
    if #a == 0 then return nil, "no comparable runs" end
    return { samples = #a, medianSeconds = H.median(a), bestSeconds = math.min(unpack(a)) }
end
function C.threat(current, rate, limit)
    current, rate, limit = H.num(current), H.num(rate, 0.001), H.num(limit)
    if not (current and rate and limit) then return nil, "invalid inputs" end
    return {
        seconds = math.max(0, limit - current) / rate,
        label = "constant-rate scenario; not live threat prediction",
    }
end
H.register("combat", {
    start = function(own)
        local events = { { "encstart", "ENCOUNTER_START", begin }, { "encend", "ENCOUNTER_END", finish } }
        for _, v in ipairs(events) do
            local cancel = R.subscribe("roadmap:" .. v[1], v[2], v[3])
            if not cancel then return false end
            own(cancel)
        end
        own(function() live = nil end)
        return true
    end,
})
