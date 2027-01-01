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

------------------------------------------------------------------------------------------
-- 94 and 96. Your fights.
------------------------------------------------------------------------------------------
ns.FIGHT_LOG = { keep = 10, abilities = 6, shortest = 4 }
-- Your own row among the meter's sources: the game marks it, or its GUID is yours.
function ns.FightOwnSource(sources, myGUID)
    if type(sources) ~= "table" then return nil end
    for _, src in ipairs(sources) do
        if type(src) == "table" then
            if ns.Is(src.isLocalPlayer, true) then return src end
            if myGUID and ns.Is(src.sourceGUID, myGUID) then return src end
        end
    end
    return nil
end
-- Interrupts tried and landed -> landed, missed (nil when the game gave no count of the landed ones).
function ns.FightKicks(tried, landed)
    tried = Plain(tried) and tried or 0
    if not Plain(landed) then return nil, nil end
    return landed, math.max(0, tried - landed)
end
-- A fight onto the log, newest first, at most `keep`.
function ns.FightLogAdd(log, rec, keep)
    if type(log) ~= "table" or type(rec) ~= "table" then return log end
    table.insert(log, 1, rec)
    while #log > (keep or ns.FIGHT_LOG.keep) do table.remove(log) end
    return log
end
-- Abilities from the meter's breakdown, plain amounts only: { { name, amount } ... }, and their sum.
function ns.FightAbilities(spells, most)
    local out, sum = {}, 0
    for _, sp in ipairs(type(spells) == "table" and spells or {}) do
        if type(sp) == "table" and Plain(sp.amount) and sp.amount > 0 and type(sp.name) == "string" then
            sum = sum + sp.amount
            if #out < (most or ns.FIGHT_LOG.abilities) then out[#out + 1] = { name = sp.name, amount = sp.amount } end
        end
    end
    return out, sum
end
function ns.FightLogLines(log)
    local lines = {}
    local dim = ns:ToneHex("dim")
    for i, f in ipairs(type(log) == "table" and log or {}) do
        local okD, when = pcall(date, "%H:%M", f.at)
        when = (okD and type(when) == "string") and when or ""
        lines[#lines + 1] = { left = ns:AccentHex() .. format(ns:Tr("Fight %d"), i) .. (f.label and (": " .. f.label) or "") .. "|r",
                              right = dim .. when .. "  " .. (ns.Clock or tostring)(f.length or 0) .. "|r" }
        if type(f.damageTotal) == "number" and f.damageTotal > 0 then
            local per = (f.length or 0) > 0 and format("  (%s %s)", Num(math.floor(f.damageTotal / f.length + 0.5)), ns:Tr("a second")) or ""
            lines[#lines + 1] = { left = "  " .. ns:Tr("Damage"), right = Num(f.damageTotal) .. per }
            local top = f.damage and f.damage[1] and f.damage[1].amount or 1
            for _, a in ipairs(f.damage or {}) do
                lines[#lines + 1] = { left = "    " .. a.name, right = Num(a.amount), bar = a.amount / math.max(top, 1) }
            end
        end
        if type(f.healingTotal) == "number" and f.healingTotal > 0 then
            lines[#lines + 1] = { left = "  " .. ns:Tr("Healing"), right = Num(f.healingTotal) }
            for _, a in ipairs(f.healing or {}) do lines[#lines + 1] = { left = "    " .. a.name, right = Num(a.amount) } end
        end
        if (f.kicksTried or 0) > 0 or (f.kicksLanded or 0) > 0 then
            local text = f.kicksLanded and format(ns:Tr("%d landed, %d missed"), f.kicksLanded, f.kicksMissed or 0) or format(ns:Tr("%d tried"), f.kicksTried or 0)
            lines[#lines + 1] = { left = "  " .. ns:Tr("Interrupts"), right = text }
        end
        if ns.FightDetailLines then for _, l in ipairs(ns.FightDetailLines(f)) do lines[#lines + 1] = l end end     -- (15.5)
        lines[#lines + 1] = { left = " " }
    end
    return lines
end
function ns:ShowFightLog(text)
    if ns.Trim and ns.Trim(text or ""):lower() == "clear" then ns.db.fightLog15 = {}; ns:Print("Fight log cleared."); return 0 end
    local lines = ns.FightLogLines(ns.db.fightLog15)
    ns:ShowList("FightLog15", "Your last fights", lines, "From the game's own damage meter, read after each fight. /fgui fights clear empties it.", 460, 420)
    return #lines
end

