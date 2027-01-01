local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (14.5) Wipe review: when a boss fight ends without the kill, one line in chat says so, and /fgui wipe shows what
-- went wrong, worked out only from what your own frames saw: who fell, in what order and when (a tank or a healer
-- first, many at once), and what killed you (the death recap). Nothing is asked of other players or sent to them.
-- During the fight it only notes who is dead, twice a second, from values the game always shows; names are read
-- after the fight, when they are plain again.
------------------------------------------------------------------------------------------
ns.WIPE_CLUSTER = 10                                         -- (this many seconds or fewer between falls: "at once")

-- The group's units: you, then your party or raid.
local function Units()
    local out = { "player" }
    local okR, raid = pcall(IsInRaid)
    local okN, n = pcall(GetNumGroupMembers)
    if not okN or Secret(n) or type(n) ~= "number" then n = 0 end
    if okR and ns.Yes(raid) then
        for i = 1, math.min(40, n) do out[#out + 1] = "raid" .. i end
    else
        for i = 1, 4 do out[#out + 1] = "party" .. i end
    end
    return out
end

-- One look at the group during the fight: the units newly dead are added to `deaths` with the time into the fight.
-- isDead(unit) -> true/false (a hidden answer is "no").
function ns.WipeNoteDeaths(state, now, units, isDead)
    if type(state) ~= "table" then return 0 end
    state.seen = state.seen or {}
    state.deaths = state.deaths or {}
    local n = 0
    for _, u in ipairs(units) do
        if not state.seen[u] and isDead(u) then
            state.seen[u] = true
            state.deaths[#state.deaths + 1] = { unit = u, at = math.max(0, now - (tonumber(state.start) or now)) }
            n = n + 1
        end
    end
    return n
end

-- The most that fell within WIPE_CLUSTER seconds of each other, and when that began.
function ns.WipeCluster(deaths)
    local best, from = 0, nil
    for i = 1, #deaths do
        local n = 0
        for j = i, #deaths do
            if deaths[j].at - deaths[i].at <= ns.WIPE_CLUSTER then n = n + 1 end
        end
        if n > best then best, from = n, deaths[i].at end
    end
    return best, from
end

-- What the review says: { { left, right, color } }, from review = { boss, length, attempt, deaths = { { name, role, at } },
-- size, mine = { at, what, source, amount } }. The reasons are plain rules on those facts; nothing is guessed beyond them.
function ns.WipeReviewLines(r)
    local lines = {}
    if type(r) ~= "table" then return lines end
    local clock = ns.RunClock or ns.Clock or tostring
    local head = format(ns:Tr("Wipe on %s after %s"), tostring(r.boss or ns:Tr("Boss")), clock(r.length or 0))
    if (tonumber(r.attempt) or 0) > 1 then head = head .. "  " .. ns:ToneHex("dim") .. format(ns:Tr("attempt %d"), r.attempt) .. "|r" end
    lines[#lines + 1] = { left = ns:AccentHex() .. head .. "|r" }
    local deaths = type(r.deaths) == "table" and r.deaths or {}
    local reasons = {}
    if #deaths == 0 then
        reasons[#reasons + 1] = ns:Tr("Nobody fell: the fight ran out of time or was reset (an enrage timer, or the boss left combat).")
    else
        local first = deaths[1]
        if first.role == "TANK" then
            reasons[#reasons + 1] = format(ns:Tr("The tank (%s) fell first, %s in: look at the tank's cooldowns and the healing on them then."), tostring(first.name), clock(first.at))
        elseif first.role == "HEALER" then
            reasons[#reasons + 1] = format(ns:Tr("A healer (%s) fell first, %s in: with less healing the others followed."), tostring(first.name), clock(first.at))
        else
            reasons[#reasons + 1] = format(ns:Tr("%s fell first, %s in."), tostring(first.name), clock(first.at))
        end
        local n, from = ns.WipeCluster(deaths)
        if n >= 3 then
            reasons[#reasons + 1] = format(ns:Tr("%d fell within %d seconds of each other from %s: most likely one thing hit everyone (something to dodge, spread for or soak)."), n, ns.WIPE_CLUSTER, clock(from))
        end
        local size = tonumber(r.size) or 0
        if size > 0 and #deaths < size and (r.length or 0) - deaths[#deaths].at > 20 then
            reasons[#reasons + 1] = format(ns:TrN(size - #deaths, "%d of %d was still standing at the end: the fight was lost with people up (a timer, or the boss too strong for those left).", "%d of %d were still standing at the end: the fight was lost with people up (a timer, or the boss too strong for those left)."), size - #deaths, size)
        end
    end
    local m = r.mine
    if type(m) == "table" then
        local what = m.what or ns:Tr("a hit")
        if m.source then what = format(ns:Tr("%s from %s"), what, m.source) end
        local amount = (type(m.amount) == "number" and not Secret(m.amount) and m.amount > 0) and (" (" .. ((type(BreakUpLargeNumbers) == "function" and BreakUpLargeNumbers(m.amount)) or tostring(m.amount)) .. ")") or ""
        reasons[#reasons + 1] = format(ns:Tr("You fell %s in, to %s."), clock(m.at or 0), what .. amount)
    end
    for _, t in ipairs(reasons) do lines[#lines + 1] = { left = t } end
    if #deaths > 0 then
        lines[#lines + 1] = { left = " " }
        lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("Who fell, in order") .. "|r" }
        local ROLE = { TANK = "tank", HEALER = "healer" }
        for _, d in ipairs(deaths) do
            local role = ROLE[d.role] and ("  " .. ns:ToneHex("dim") .. ns:Tr(ROLE[d.role]) .. "|r") or ""
            lines[#lines + 1] = { left = "    " .. tostring(d.name) .. role, right = clock(d.at), color = d.color }
        end
    end
    return lines
end

function ns:ShowWipeReview()
    local r = ns.lastWipe
    if not r then ns:Print("No wipe to look at yet this session."); return false end
    local lines = ns.WipeReviewLines(r)
    -- (14.5 polish) one height: a list window keeps the size it was first made with, and rows grow with Larger text,
    -- so a short first review must not leave a window too small for the next (the list scrolls when longer)
    ns:ShowList("WipeReview", "Wipe review", lines, "From what your own frames saw. Nothing is asked of other players.", 520, 400)
    return #lines
end

ns:NewModule("wipeReview", function()
    local state                                              -- the fight going on: { boss, start, deaths, seen, size }
    local attempts = {}                                      -- (this session: how many tries at each boss)
    local function Dead(u)
        local okE, e = pcall(UnitExists, u)
        if not okE or not ns.Yes(e) then return false end
        local ok, d = pcall(UnitIsDeadOrGhost, u)
        return ok and ns.Yes(d)
    end
    local function Look()
        if not state then return end
        ns.WipeNoteDeaths(state, GetTime(), Units(), Dead)
    end
    local function Name(u)
        local ok, n = pcall(UnitName, u)
        return (ok and type(n) == "string" and not Secret(n) and n ~= "") and n or ns:Tr("Someone")
    end
    local function Finish(was, now)
        local deaths = {}
        for _, d in ipairs(was.deaths or {}) do
            local role = ns.RaidRoleOf and ns.RaidRoleOf(d.unit) or nil
            local _, _, class = pcall(UnitClass, d.unit)
            local cr, cg, cb
            if type(class) == "string" and not Secret(class) then cr, cg, cb = ns:ClassRGB(class) end
            deaths[#deaths + 1] = { name = Name(d.unit), role = role, at = d.at, color = cr and { cr, cg, cb } or nil }
        end
        local review = { boss = was.boss, length = math.max(0, now - was.start), attempt = was.attempt, deaths = deaths, size = was.size }
        local dr = ns.deathRecap and ns.deathRecap.last
        if type(dr) == "table" and type(dr.at) == "number" and dr.at >= was.start and dr.at <= now + 1 then
            local hit = type(dr.hits) == "table" and dr.hits[1] or nil
            review.mine = { at = dr.at - was.start, what = hit and hit.spell, source = hit and hit.source, amount = hit and hit.amount }
        end
        ns.lastWipe = review
        ns:Print("Wipe on %s after %s. |cffffff00/fgui wipe|r shows what went wrong.", tostring(review.boss), (ns.RunClock or ns.Clock or tostring)(review.length))
        return review
    end
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "ENCOUNTER_START", "ENCOUNTER_END" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Wipe review", function(_, event, _, name, _, size, success)
        if event == "ENCOUNTER_START" then
            local boss = (type(name) == "string" and not Secret(name)) and name or ns:Tr("Boss")
            attempts[boss] = (attempts[boss] or 0) + 1
            state = { boss = boss, start = GetTime(), deaths = {}, seen = {}, attempt = attempts[boss],
                      size = (type(size) == "number" and not Secret(size)) and size or nil }
            return
        end
        local was = state
        state = nil
        if not was then return end
        if ns.Is(success, 1) or ns.Is(success, true) then attempts[was.boss] = nil; return end
        if Secret(success) then return end                     -- (no telling how it ended: say nothing)
        local now = GetTime()
        ns.WipeNoteDeaths(was, now, Units(), Dead)             -- (one last look as it ends)
        ns:After(1, function() pcall(Finish, was, now) end)    -- (the death recap is written by then)
    end))
    ns:Every(0.5, "Wipe review", function() if state then pcall(Look) end end)
    ns.wipeTest = { Finish = Finish, state = function() return state end }
end)
