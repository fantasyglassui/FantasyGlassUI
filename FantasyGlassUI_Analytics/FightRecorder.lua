local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
local Secret = function(v) return ns:IsSecret(v) end
local function Plain(v, kind)
    if Secret(v) or type(v) ~= (kind or "number") then return false end
    return type(v) ~= "number" or (v == v and math.abs(v) < math.huge)
end
local kickNames
local function KickNames()
    if kickNames then return kickNames end
    kickNames = {}
    for _, def in ipairs(ns.GROUP_CDS or {}) do
        if def[2] == "kick" and C_Spell and C_Spell.GetSpellName then
            local ok, n = pcall(C_Spell.GetSpellName, def[1])
            if ok and Plain(n, "string") then kickNames[n] = true end
        end
    end
    return kickNames
end
ns:NewModule("fightLog", function()
    local DM, T, S = C_DamageMeter, Enum and Enum.DamageMeterType, Enum and Enum.DamageMeterSessionType
    local fight
    local function Own(kind)                               -- your own source in this fight's meter, and its breakdown
        if not (type(DM) == "table" and type(T) == "table" and type(S) == "table" and T[kind] and DM.GetCombatSessionFromType) then return nil end
        local ok, data = pcall(DM.GetCombatSessionFromType, S.Current, T[kind])
        if not ok or type(data) ~= "table" then return nil end
        local okG, me = pcall(UnitGUID, "player")
        local src = ns.FightOwnSource(data.combatSources, okG and not Secret(me) and me or nil)
        if not src then return nil end
        local spells
        if DM.GetCombatSessionSourceFromType then
            local okD, detail = pcall(DM.GetCombatSessionSourceFromType, S.Current, T[kind], src.sourceGUID, src.sourceCreatureID)
            if okD and ns.MeterSpells then spells = ns.MeterSpells(detail, false, 12) end
        end
        return src, spells
    end
    local function Finish(was, now)
        local rec = { at = time(), length = math.max(0, now - was.start), label = was.label }
        local dSrc, dSpells = Own("DamageDone")
        rec.damage, rec.damageTotal = ns.FightAbilities(dSpells)
        if dSrc and Plain(dSrc.totalAmount) then rec.damageTotal = dSrc.totalAmount end
        local hSrc, hSpells = Own("HealingDone")
        rec.healing, rec.healingTotal = ns.FightAbilities(hSpells, 4)
        if hSrc and Plain(hSrc.totalAmount) then rec.healingTotal = hSrc.totalAmount end
        local kSrc = Own("Interrupts")
        local landed = kSrc and Plain(kSrc.totalAmount) and kSrc.totalAmount or ((DM and T and T.Interrupts) and 0 or nil)
        rec.kicksTried = was.kicks
        rec.kicksLanded, rec.kicksMissed = ns.FightKicks(was.kicks, landed)
        if rec.length < ns.FIGHT_LOG.shortest and (rec.damageTotal or 0) == 0 and (rec.healingTotal or 0) == 0 then return nil end
        if ns.DummyFightDone then pcall(ns.DummyFightDone, rec) end                -- (15.5) a timed dummy run ends with this fight
        if ns.db.fightDetails and ns.FightDetailsAttach then pcall(ns.FightDetailsAttach, rec) end     -- (15.5) what you pressed, and more
        ns.db.fightLog15 = ns.FightLogAdd(type(ns.db.fightLog15) == "table" and ns.db.fightLog15 or {}, rec)
        if ns.db.interruptLine and was.kicks > 0 then
            if rec.kicksLanded then ns:Print("Interrupts this fight: %d landed, %d missed.", rec.kicksLanded, rec.kicksMissed)
            else ns:Print("Interrupts this fight: %d tried.", was.kicks) end
        end
        return rec
    end
    ns.fightLogTest = { Finish = Finish }
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do pcall(ev.RegisterEvent, ev, e) end
    pcall(ev.RegisterUnitEvent, ev, "UNIT_SPELLCAST_SUCCEEDED", "player")
    ev:SetScript("OnEvent", ns:Guard("Fight log", function(_, event, _, _, id)
        if event == "PLAYER_REGEN_DISABLED" then
            local okN, name = pcall(UnitName, "target")
            fight = { start = GetTime(), kicks = 0, label = (okN and Plain(name, "string") and name ~= "") and name or nil }
        elseif event == "PLAYER_REGEN_ENABLED" then
            local was, now = fight, GetTime()
            fight = nil
            if was then ns:After(1.5, function() pcall(Finish, was, now) end) end      -- (the meter has caught up by then)
        elseif fight and Plain(id) and C_Spell and C_Spell.GetSpellName then
            local ok, n = pcall(C_Spell.GetSpellName, id)
            if ok and Plain(n, "string") and KickNames()[n] then fight.kicks = fight.kicks + 1 end
        end
    end))
end)
