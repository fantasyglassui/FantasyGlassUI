local ns = _G.FantasyGlassUI
if type(ns) ~= "table" then return end
local Secret = function(v) return ns:IsSecret(v) end
local floor, max, min = math.floor, math.max, math.min
local function Num(v)
    if Secret(v) or type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return nil end
    return v
end
local function Str(v)
    if Secret(v) or type(v) ~= "string" or v == "" then return nil end
    return v
end
local function Big(n)
    n = floor((Num(n) or 0) + 0.5)
    if type(BreakUpLargeNumbers) == "function" then local ok, s = pcall(BreakUpLargeNumbers, n); if ok and type(s) == "string" then return s end end
    return tostring(n)
end
local function Trim(s) return ns.Trim and ns.Trim(s or "") or (s or "") end
local function Clock(s) return (ns.Clock or tostring)(s or 0) end
local function Now() local ok, t = pcall(GetTime); return (ok and Num(t)) or 0 end
local function On(key) return type(ns.db) == "table" and ns.db[key] == true end

------------------------------------------------------------------------------------------
-- (16.0) More in the fight log (/fgui fights), in the analytics pack:
--   fightGaps16     rotation gaps: each stretch of a fight of more than two seconds with nothing cast, on a small
--                   timeline under the fight, and how much of the fight you were busy (auto attacks do not count)
--   fightTools16    /fgui fights compare: two fights side by side (the same boss or dummy where there is one), and
--                   /fgui fights copy: one line of text about a fight, in a box to copy (nothing is sent for you)
--   deathPatterns16 your last 20 deaths: what usually killed you, where, and what you still had ready (/fgui deaths)
-- Each fight's record gets its extras just before the fight log keeps it (ns.FightLogAdd, wrapped once below).
------------------------------------------------------------------------------------------
ns.FIGHT16 = { gap = 2, gapsKept = 8, track = 24, deaths = 20 }

-- The fight log's record, handed to each attacher before it is kept.
ns.fightAttach16 = ns.fightAttach16 or {}
if type(ns.FightLogAdd) == "function" and not ns.fightLogAdd16 then
    local baseAdd = ns.FightLogAdd
    ns.fightLogAdd16 = baseAdd
    function ns.FightLogAdd(log, rec, keep)
        if type(rec) == "table" then
            for _, fn in ipairs(ns.fightAttach16) do pcall(fn, rec) end
        end
        return baseAdd(log, rec, keep)
    end
end
local function Attach(fn)
    for _, f in ipairs(ns.fightAttach16) do if f == fn then return end end
    ns.fightAttach16[#ns.fightAttach16 + 1] = fn
end
ns.FightAttach16 = Attach

------------------------------------------------------------------------------------------
-- Did you die in the fight just ended? One small watcher, made by whichever part needs it first.
------------------------------------------------------------------------------------------
local deathAt
local watcher
local function DeathWatch()
    if watcher then return end
    watcher = CreateFrame("Frame")
    pcall(watcher.RegisterEvent, watcher, "PLAYER_DEAD")
    watcher:SetScript("OnEvent", ns:Guard("Fight deaths", function() deathAt = Now() end))
end
ns.FightDeathWatch16 = DeathWatch
-- A death at `died` falls in a fight that lasted `length` and was kept at `now` (the log keeps a fight 1.5 s after it).
function ns.FightDiedIn16(died, length, now)
    died, length, now = Num(died), Num(length) or 0, Num(now)
    if not (died and now) then return false end
    return died <= now + 0.5 and died >= now - length - 3
end
ns.fightDeathTest16 = function(t) deathAt = t end
local function DiedAttach(rec)
    if ns.FightDiedIn16(deathAt, rec.length, Now()) then rec.died16 = true end
end
ns.FightDiedAttach16 = DiedAttach

------------------------------------------------------------------------------------------
-- Rotation gaps. The state follows your casts: a cast or a channel keeps you busy until it ends; an instant spell
-- is a moment's work. A gap is the time from the end of one to the start of the next, when it is over FIGHT16.gap.
--   s = { start, lastEnd, casting, channel, gaps = { { t, len } }, idle, n }
------------------------------------------------------------------------------------------
function ns.FightGapState(now)
    now = Num(now) or 0
    return { start = now, lastEnd = now, casting = false, channel = false, gaps = {}, idle = 0, n = 0 }
end
local function AddGap(s, from, len)
    s.idle, s.n = s.idle + len, s.n + 1
    local keep = ns.FIGHT16.gapsKept
    if #s.gaps < keep then s.gaps[#s.gaps + 1] = { t = from - s.start, len = len }; return end
    local least, at = math.huge, nil                         -- (full: the shortest kept gives way to a longer one)
    for i, g in ipairs(s.gaps) do if g.len < least then least, at = g.len, i end end
    if at and len > least then s.gaps[at] = { t = from - s.start, len = len } end
end
local function Begin(s, now)
    if s.casting or s.channel then return end
    local gap = now - (s.lastEnd or now)
    if gap > ns.FIGHT16.gap then AddGap(s, s.lastEnd, gap) end
end
-- kind: "start" (a cast begins), "chanstart", "chanstop", "stop" (a cast ended, failed or was stopped), "done" (a
-- spell went off: an instant, or the end of a cast).
function ns.FightGapEvent(s, kind, now)
    now = Num(now)
    if type(s) ~= "table" or not now then return false end
    if kind == "start" then
        Begin(s, now); s.casting = true
    elseif kind == "chanstart" then
        Begin(s, now); s.channel = true; s.casting = false
    elseif kind == "chanstop" then
        if s.channel then s.channel = false; s.lastEnd = now end
    elseif kind == "stop" then
        if s.casting then s.casting = false; s.lastEnd = now end
    elseif kind == "done" then
        if s.channel then return true end                    -- (a channel's spell goes off as it starts)
        if s.casting then s.casting = false; s.lastEnd = now; return true end
        Begin(s, now)
        s.lastEnd = now
    else
        return false
    end
    return true
end
-- The fight's end: the last gap counts too. Returns { gaps (in time order), idle, n, active (0 to 1), length }.
function ns.FightGapFinish(s, now)
    now = Num(now) or 0
    if type(s) ~= "table" then return nil end
    if not (s.casting or s.channel) then
        local gap = now - s.lastEnd
        if gap > ns.FIGHT16.gap then AddGap(s, s.lastEnd, gap) end
    end
    local length = max(0, now - s.start)
    table.sort(s.gaps, function(a, b) return a.t < b.t end)
    local active = length > 0 and max(0, min(1, 1 - s.idle / length)) or 1
    return { gaps = s.gaps, idle = s.idle, n = s.n, active = active, length = length }
end
-- A fight's gaps on a line of `width` marks: "=" busy, "_" a gap.
function ns.FightGapTrack(gaps, length, width)
    width = Num(width) and max(4, min(80, floor(width))) or ns.FIGHT16.track
    local marks = {}
    for i = 1, width do marks[i] = "=" end
    length = Num(length)
    if length and length > 0 then
        for _, g in ipairs(type(gaps) == "table" and gaps or {}) do
            local a = Num(g.t) and Num(g.len) and floor(g.t / length * width) + 1
            local b = a and floor((g.t + g.len) / length * width)
            if a then for i = max(1, a), min(width, max(a, b)) do marks[i] = "_" end end
        end
    end
    return "[" .. table.concat(marks) .. "]"
end
local lastGaps                                               -- (the fight just ended: { ended, result })
ns:NewModule("fightGaps16", function()
    DeathWatch()
    Attach(DiedAttach)
    Attach(function(rec)
        local g = lastGaps
        if not g or math.abs(Now() - g.ended) > 10 then return end
        lastGaps = nil
        local r = g.result
        if r and (rec.length or 0) >= 5 then
            rec.gaps16 = { n = r.n, idle = floor(r.idle + 0.5), active = floor(r.active * 100 + 0.5), list = {} }
            for i, x in ipairs(r.gaps) do rec.gaps16.list[i] = { t = floor(x.t * 10 + 0.5) / 10, len = floor(x.len * 10 + 0.5) / 10 } end
        end
    end)
    local cur
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do pcall(ev.RegisterEvent, ev, e) end
    for _, e in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED",
                         "UNIT_SPELLCAST_SUCCEEDED", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP" }) do
        pcall(ev.RegisterUnitEvent, ev, e, "player")
    end
    local KIND = { UNIT_SPELLCAST_START = "start", UNIT_SPELLCAST_STOP = "stop", UNIT_SPELLCAST_FAILED = "stop", UNIT_SPELLCAST_INTERRUPTED = "stop",
                   UNIT_SPELLCAST_SUCCEEDED = "done", UNIT_SPELLCAST_CHANNEL_START = "chanstart", UNIT_SPELLCAST_CHANNEL_STOP = "chanstop" }
    ev:SetScript("OnEvent", ns:Guard("Rotation gaps", function(_, event, unit, _, id)
        if event == "PLAYER_REGEN_DISABLED" then
            cur = ns.FightGapState(Now())
        elseif event == "PLAYER_REGEN_ENABLED" then
            if cur then lastGaps = { ended = Now(), result = ns.FightGapFinish(cur, Now()) } end
            cur = nil
        elseif cur and not Secret(unit) and unit == "player" then
            if event == "UNIT_SPELLCAST_SUCCEEDED" and (not Num(id) or (ns.FIGHT_AUTO and ns.FIGHT_AUTO[id])) then return end   -- (auto attacks, and what the game hides)
            ns.FightGapEvent(cur, KIND[event], Now())
        end
    end))
    ns.fightGapsTest16 = { State = function() return cur end }
end, { "fightLog" })

------------------------------------------------------------------------------------------
-- Compare two fights, and one line about a fight.
------------------------------------------------------------------------------------------
local function Label(f) return type(f) == "table" and Str(f.label) and f.label:lower() or nil end
-- Which two fights: i (newest, 1, when not given) and the next older one on the same boss or dummy, else the one after.
function ns.FightComparePick(log, i, j)
    if type(log) ~= "table" or #log < 2 then return nil end
    i = Num(i) and floor(i) or 1
    if i < 1 or i > #log then return nil end
    if Num(j) then
        j = floor(j)
        if j < 1 or j > #log or j == i then return nil end
        return i, j
    end
    local want = Label(log[i])
    if want then for k = i + 1, #log do if Label(log[k]) == want then return i, k end end end
    if i + 1 <= #log then return i, i + 1 end
    return i, i - 1
end
local function Dps(f) return (Num(f.damageTotal) and (f.length or 0) > 0) and f.damageTotal / f.length or nil end
-- The rows: { label, a (text), b (text), better = "a" | "b" | nil }.
function ns.FightCompareRows(a, b)
    local rows = {}
    local function Row(label, va, vb, text, higher)
        local better
        if Num(va) and Num(vb) and va ~= vb and higher ~= nil then
            if higher then better = va > vb and "a" or "b" else better = va < vb and "a" or "b" end
        end
        rows[#rows + 1] = { label = label, a = va ~= nil and text(va) or "-", b = vb ~= nil and text(vb) or "-", better = better }
    end
    local function Pct(v) return format("%d%%", v) end
    Row("Length", Num(a.length), Num(b.length), Clock, nil)
    Row("Damage", Num(a.damageTotal), Num(b.damageTotal), Big, true)
    Row("Damage a second", Dps(a), Dps(b), Big, true)
    Row("Healing", Num(a.healingTotal), Num(b.healingTotal), Big, true)
    Row("Busy", a.gaps16 and Num(a.gaps16.active), b.gaps16 and Num(b.gaps16.active), Pct, true)
    Row("Gaps over 2 s", a.gaps16 and Num(a.gaps16.n), b.gaps16 and Num(b.gaps16.n), tostring, false)
    Row("Casts", Num(a.castsTotal), Num(b.castsTotal), tostring, nil)
    Row("Interrupts landed", Num(a.kicksLanded), Num(b.kicksLanded), tostring, true)
    Row("Died", a.died16 and 1 or 0, b.died16 and 1 or 0, function(v) return v > 0 and ns:Tr("yes") or ns:Tr("no") end, false)
    return rows
end
local function FightName(f, i)
    local okD, when = pcall(date, "%d %b %H:%M", f.at)
    return format(ns:Tr("Fight %d"), i) .. (Str(f.label) and (": " .. f.label) or ""), (okD and type(when) == "string") and when or ""
end
function ns.FightCompareLines(log, i, j)
    local a, b = log[i], log[j]
    local na, wa = FightName(a, i)
    local nb, wb = FightName(b, j)
    local dim = ns:ToneHex("dim")
    local lines = {
        { left = ns:AccentHex() .. "A|r  " .. na, right = dim .. wa .. "|r" },
        { left = ns:AccentHex() .. "B|r  " .. nb, right = dim .. wb .. "|r" },
        { left = " " },
        { left = dim .. ns:Tr("What") .. "|r", right = dim .. "A   |   B|r" },
    }
    local good = ns:SignalHex("good")
    for _, r in ipairs(ns.FightCompareRows(a, b)) do
        local ta = r.better == "a" and (good .. r.a .. "|r") or r.a
        local tb = r.better == "b" and (good .. r.b .. "|r") or r.b
        lines[#lines + 1] = { left = ns:Tr(r.label), right = ta .. "   |   " .. tb }
    end
    -- the abilities both used, by their share of the damage
    local function Shares(f)
        local out, total = {}, Num(f.damageTotal) or 0
        for _, d in ipairs(type(f.damage) == "table" and f.damage or {}) do
            if total > 0 and Num(d.amount) then out[d.name] = floor(d.amount / total * 100 + 0.5) end
        end
        return out
    end
    local sa, sb = Shares(a), Shares(b)
    local names = {}
    for n in pairs(sa) do names[#names + 1] = n end
    for n in pairs(sb) do if not sa[n] then names[#names + 1] = n end end
    table.sort(names, function(x, y) local p, q = sa[x] or sb[x] or 0, sa[y] or sb[y] or 0; if p ~= q then return p > q end return x < y end)
    if #names > 0 then
        lines[#lines + 1] = { left = " " }
        lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("Share of the damage") .. "|r" }
        for k = 1, min(8, #names) do
            local n = names[k]
            lines[#lines + 1] = { left = "  " .. n, right = (sa[n] and format("%d%%", sa[n]) or "-") .. "   |   " .. (sb[n] and format("%d%%", sb[n]) or "-") }
        end
    end
    return lines
end
local function NeedTools()
    if On("fightTools16") then return true end
    ns:Print("Switch on \"Fight log: compare and copy fights\" in Combat first.")
    return false
end
function ns:FightCompare16(text)
    if not NeedTools() then return false end
    local log = type(ns.db.fightLog15) == "table" and ns.db.fightLog15 or {}
    local a, b = Trim(text):match("^(%d*)%s*(%d*)$")
    local i, j = ns.FightComparePick(log, tonumber(a or ""), tonumber(b or ""))
    if not i then ns:Print("Two fights are needed to compare: fight once more, then try again."); return false end
    ns:ShowList("FightCompare16", "Fight compare", ns.FightCompareLines(log, i, j),
        "Better in green. /fgui fights compare 1 3 picks the fights by their number in /fgui fights.", 500, 400)
    return true
end
-- One line about a fight, for chat or Discord: plain text, no colours, no links.
function ns.FightOneLine(f)
    if type(f) ~= "table" then return nil end
    local parts = {}
    local head = (Str(f.label) or ns:Tr("A fight")) .. ", " .. Clock(f.length)
    parts[1] = head
    local dps = Dps(f)
    if Num(f.damageTotal) and f.damageTotal > 0 then
        parts[#parts + 1] = format(ns:Tr("%s damage (%s a second)"), Big(f.damageTotal), Big(dps or 0))
        local top = {}
        for k, d in ipairs(type(f.damage) == "table" and f.damage or {}) do
            if k > 3 then break end
            if Num(d.amount) then top[#top + 1] = format("%s %d%%", d.name, floor(d.amount / f.damageTotal * 100 + 0.5)) end
        end
        if #top > 0 then parts[#parts + 1] = table.concat(top, ", ") end
    end
    if Num(f.healingTotal) and f.healingTotal > 0 then parts[#parts + 1] = format(ns:Tr("%s healing"), Big(f.healingTotal)) end
    if f.gaps16 and Num(f.gaps16.active) then parts[#parts + 1] = format(ns:Tr("busy %d%%"), f.gaps16.active) end
    if Num(f.kicksLanded) then parts[#parts + 1] = format(ns:Tr("%d interrupts landed"), f.kicksLanded) end
    if f.died16 then parts[#parts + 1] = ns:Tr("died") end
    local text = table.concat(parts, "; ")
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|", "/")
    return text
end
function ns:FightCopy16(text)
    if not NeedTools() then return false end
    local log = type(ns.db.fightLog15) == "table" and ns.db.fightLog15 or {}
    local i = tonumber(Trim(text):match("^(%d+)") or "") or 1
    local line = ns.FightOneLine(log[i])
    if not line then ns:Print("No fight with that number: /fgui fights lists them."); return false end
    ns:ShowCopyBox(line, ns:Tr("Copy with Ctrl+C, then paste it where you like."))
    return line
end
-- /fgui fights compare | copy, then the log as before.
if type(ns.ShowFightLog) == "function" and not ns.showFightLog16 then
    local baseShow = ns.ShowFightLog
    ns.showFightLog16 = baseShow
    function ns:ShowFightLog(text)
        local word, rest = Trim(text):lower():match("^(%S*)%s*(.-)$")
        if word == "compare" then return ns:FightCompare16(rest) end
        if word == "copy" then return ns:FightCopy16(rest) end
        return baseShow(self, text)
    end
end
-- The lines under each fight in /fgui fights: the gaps, a death, and the two tools.
if type(ns.FightDetailLines) == "function" and not ns.fightDetailLines16 then
    local baseLines = ns.FightDetailLines
    ns.fightDetailLines16 = baseLines
    function ns.FightDetailLines(f)
        local lines = baseLines(f)
        if type(f) ~= "table" or type(lines) ~= "table" then return lines end
        local g = f.gaps16
        if type(g) == "table" and Num(g.n) then
            local dim = ns:ToneHex("dim")
            local text = g.n > 0 and format(ns:TrN(g.n, "%d gap over 2 s with nothing cast, %d s in all", "%d gaps over 2 s with nothing cast, %d s in all"), g.n, g.idle or 0)
                or ns:Tr("No gaps over 2 s: always casting something")
            lines[#lines + 1] = { left = "  " .. text, right = format(ns:Tr("busy %d%%"), g.active or 0) }
            if g.n > 0 then
                local at = {}
                for k, x in ipairs(g.list or {}) do if k <= 4 then at[#at + 1] = format("%s (%d s)", Clock(x.t), floor((x.len or 0) + 0.5)) end end
                lines[#lines + 1] = { left = "    " .. dim .. ns.FightGapTrack(g.list, f.length) .. "|r", right = table.concat(at, ", ") }
            end
        end
        if f.died16 then lines[#lines + 1] = { left = "  " .. ns:SignalHex("bad") .. ns:Tr("You died in this fight.") .. "|r" } end
        if On("fightTools16") and type(ns.db.fightLog15) == "table" then
            local index
            for k, x in ipairs(ns.db.fightLog15) do if x == f then index = k; break end end
            if index then
                lines[#lines + 1] = { left = "  " .. ns:AccentHex() .. ns:Tr("Copy as one line") .. "|r", click = function() ns:FightCopy16(tostring(index)) end }
                if #ns.db.fightLog15 >= 2 then
                    lines[#lines + 1] = { left = "  " .. ns:AccentHex() .. ns:Tr("Compare with another fight") .. "|r", click = function() ns:FightCompare16(tostring(index)) end }
                end
            end
        end
        return lines
    end
end
ns:NewModule("fightTools16", function()
    DeathWatch()
    Attach(DiedAttach)
end, { "fightLog" })

------------------------------------------------------------------------------------------
-- Death patterns: each death of this character (the last 20), with what killed you (the game's own death recap,
-- where the death recap part is on), where, at what level, and the ways out you still had ready: a healing potion
-- or a healthstone in your bags off cooldown, and your class's own life-savers you know and had not used.
--   ns.root.deaths16[charKey] = { { at, level, zone, killer, spell, school, unused = { name, ... } } }  (newest first)
------------------------------------------------------------------------------------------
ns.DEATH16_POTIONS = { 13446, 3928, 1710, 929, 858, 118 }                                  -- (best first)
ns.DEATH16_STONES = { 9421, 19012, 19013, 5510, 19010, 19011, 5509, 19008, 19009, 5511, 19006, 19007, 5512, 19004, 19005 }
ns.DEATH16_SPELLS = {
    WARRIOR = { 871, 12975, 5246, 20230 },               -- Shield Wall, Last Stand, Intimidating Shout, Retaliation
    PALADIN = { 642, 498, 633, 1022 },                    -- Divine Shield, Divine Protection, Lay on Hands, Blessing of Protection
    HUNTER = { 5384, 19263 },                             -- Feign Death, Deterrence
    ROGUE = { 5277, 1856, 2983 },                         -- Evasion, Vanish, Sprint
    PRIEST = { 17, 8122, 586, 13908 },                    -- Power Word: Shield, Psychic Scream, Fade, Desperate Prayer
    SHAMAN = { 16188, 8177, 2645 },                       -- Nature's Swiftness, Grounding Totem, Ghost Wolf
    MAGE = { 11958, 122, 1953, 11426 },                   -- Ice Block, Frost Nova, Blink, Ice Barrier
    WARLOCK = { 6789, 5484, 6229 },                       -- Death Coil, Howl of Terror, Shadow Ward
    DRUID = { 22812, 22842, 17116 },                      -- Barkskin, Frenzied Regeneration, Nature's Swiftness
}
-- What you still had: a = { class, known(id), ready(id), count(item), itemReady(item), spellName(id), itemName(item) }.
-- Returns names, the potion and the stone first.
function ns.DeathUnused16(a)
    local out = {}
    local function Item(list, fallback)
        for _, id in ipairs(list) do
            if (Num(a.count(id)) or 0) > 0 then
                if a.itemReady(id) == true then out[#out + 1] = a.itemName(id) or ns:Tr(fallback) end
                return
            end
        end
    end
    Item(ns.DEATH16_POTIONS, "Healing potion")
    Item(ns.DEATH16_STONES, "Healthstone")
    for _, id in ipairs(ns.DEATH16_SPELLS[a.class or ""] or {}) do
        if a.known(id) == true and a.ready(id) == true then
            local n = a.spellName(id)
            if n then out[#out + 1] = n end
        end
    end
    return out
end
function ns.DeathPatternAdd(list, rec, keep)
    if type(list) ~= "table" or type(rec) ~= "table" then return list end
    table.insert(list, 1, rec)
    while #list > (keep or ns.FIGHT16.deaths) do table.remove(list) end
    return list
end
-- The counts over the list: { n, killers, schools, zones, unused } each { { name, n } } most first.
function ns.DeathPatternSummary(list)
    local out = { n = 0 }
    local tallies = { killers = {}, schools = {}, zones = {}, unused = {} }
    local function Add(t, name) if Str(name) then t[name] = (t[name] or 0) + 1 end end
    for _, d in ipairs(type(list) == "table" and list or {}) do
        if type(d) == "table" then
            out.n = out.n + 1
            Add(tallies.killers, d.killer)
            Add(tallies.schools, d.school)
            Add(tallies.zones, d.zone)
            for _, u in ipairs(type(d.unused) == "table" and d.unused or {}) do Add(tallies.unused, u) end
        end
    end
    for k, t in pairs(tallies) do
        local rows = {}
        for name, n in pairs(t) do rows[#rows + 1] = { name = name, n = n } end
        table.sort(rows, function(x, y) if x.n ~= y.n then return x.n > y.n end return x.name < y.name end)
        out[k] = rows
    end
    return out
end
local function DeathStore(create)
    local root = type(ns.root) == "table" and ns.root or nil
    if not root then return nil end
    if type(root.deaths16) ~= "table" then
        if not create then return nil end
        root.deaths16 = {}
    end
    local key = ns:CharKey()
    if type(root.deaths16[key]) ~= "table" then
        if not create then return nil end
        root.deaths16[key] = {}
    end
    return root.deaths16[key]
end
function ns.DeathPatternLines(list)
    local s = ns.DeathPatternSummary(list)
    local lines, dim = {}, ns:ToneHex("dim")
    if s.n == 0 then return { { left = ns:Tr("No deaths noted yet. Each death of this character is noted from now on."), wrap = true } } end
    local function Top(title, rows, most)
        if #rows == 0 then return end
        lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr(title) .. "|r" }
        local first = rows[1].n
        for k = 1, min(most or 3, #rows) do
            lines[#lines + 1] = { left = "  " .. rows[k].name, right = format(ns:TrN(rows[k].n, "%d time", "%d times"), rows[k].n), bar = rows[k].n / max(1, first) }
        end
    end
    lines[#lines + 1] = { left = format(ns:TrN(s.n, "Your last death", "Your last %d deaths"), s.n) }
    Top("What killed you most", s.killers)
    Top("The kind of damage", s.schools)
    Top("Where", s.zones)
    Top("Still ready when you died", s.unused, 4)
    if #s.unused > 0 then
        lines[#lines + 1] = { left = dim .. format(ns:Tr("Next time things go wrong, try %s sooner."), s.unused[1].name) .. "|r", wrap = true }
    end
    lines[#lines + 1] = { left = " " }
    lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("Each death, newest first") .. "|r" }
    for _, d in ipairs(list) do
        local okD, when = pcall(date, "%d %b %H:%M", d.at)
        local what = Str(d.killer) and (Str(d.spell) and format(ns:Tr("%s from %s"), d.spell, d.killer) or d.killer) or ns:Tr("not known")
        lines[#lines + 1] = { left = ((okD and type(when) == "string") and when or "") .. "  " .. what, right = dim .. tostring(d.zone or "") .. (Num(d.level) and ("  " .. d.level) or "") .. "|r" }
        if type(d.unused) == "table" and #d.unused > 0 then
            lines[#lines + 1] = { left = "    " .. dim .. ns:Tr("Still ready:") .. " " .. table.concat(d.unused, ", ") .. "|r", wrap = true }
        end
    end
    return lines
end
function ns:ShowDeathPatterns16(text)
    if Trim(text):lower() == "clear" then
        local list = DeathStore(false)
        if list then for k = #list, 1, -1 do list[k] = nil end end
        ns:Print("Death patterns cleared.")
        return true
    end
    if not On("deathPatterns16") then ns:Print("Switch on \"Death patterns\" in Combat first: deaths are noted from then on."); return false end
    ns:ShowList("DeathPatterns16", "Death patterns", ns.DeathPatternLines(DeathStore(false) or {}),
        "From your own frames and the game's death recap. /fgui deaths clear empties the list.", 480, 420)
    return true
end
local function SpellName(id)
    if C_Spell and C_Spell.GetSpellName then local ok, n = pcall(C_Spell.GetSpellName, id); if ok and Str(n) then return n end end
    local old = _G.GetSpellInfo
    if type(old) == "function" then local ok, n = pcall(old, id); if ok and Str(n) then return n end end
end
local function SpellKnown(id)
    for _, fn in ipairs({ _G.IsPlayerSpell, _G.IsSpellKnown }) do
        if type(fn) == "function" then
            local ok, v = pcall(fn, id)
            if ok and not Secret(v) and v then return true end
        end
    end
    return false
end
local function CooldownReady(start, duration)
    start, duration = Num(start), Num(duration)
    if not start then return false end
    return start == 0 or (duration ~= nil and duration <= 1.5)
end
local function SpellReady(id)
    if C_Spell and C_Spell.GetSpellCooldown then
        local ok, cd = pcall(C_Spell.GetSpellCooldown, id)
        if ok and type(cd) == "table" then return CooldownReady(cd.startTime, cd.duration) end
    end
    local old = _G.GetSpellCooldown
    if type(old) == "function" then
        local ok, start, duration = pcall(old, id)
        if ok then return CooldownReady(start, duration) end
    end
    return false
end
local function ItemCount(id)
    if C_Item and C_Item.GetItemCount then local ok, n = pcall(C_Item.GetItemCount, id); if ok then return Num(n) end end
end
local function ItemReady(id)
    local fn = (C_Container and C_Container.GetItemCooldown) or _G.GetItemCooldown
    if type(fn) ~= "function" then return false end
    local ok, start, duration = pcall(fn, id)
    return ok and CooldownReady(start, duration) or false
end
local function ItemName(id)
    local ok, n = pcall(ns.GetItemInfo, ns, id)
    return ok and Str(n) or nil
end
ns:NewModule("deathPatterns16", function()
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "PLAYER_DEAD")
    ev:SetScript("OnEvent", ns:Guard("Death patterns", function()
        local okC, _, class = pcall(UnitClass, "player")
        local unused = ns.DeathUnused16({ class = okC and Str(class) or nil, known = SpellKnown, ready = SpellReady, count = ItemCount,
            itemReady = ItemReady, spellName = SpellName, itemName = ItemName })
        local okL, level = pcall(UnitLevel, "player")
        local okZ, zone = pcall(GetRealZoneText)
        local rec = { at = time and time() or 0, level = okL and Num(level) or nil, zone = okZ and Str(zone) or nil, unused = unused }
        ns:After(1.2, function()                                 -- (the death recap has read the game's own by then)
            local d = ns.deathRecap and ns.deathRecap.last
            local hit = type(d) == "table" and type(d.hits) == "table" and d.hits[1] or nil
            if type(hit) == "table" then
                rec.killer, rec.spell, rec.school = Str(hit.source), Str(hit.spell), Str(hit.school)
            elseif type(d) == "table" and type(d.events) == "table" then
                for k = #d.events, 1, -1 do
                    local e = d.events[k]
                    if type(e) == "table" and e.kind == "Hit" then rec.school = Str(e.school); break end
                end
            end
            local list = DeathStore(true)
            if list then ns.DeathPatternAdd(list, rec) end
        end)
    end))
end, nil, { "deathRecap" })

if type(ns.toolCommands) == "table" and ns.toolCommands.deaths == nil then
    ns.toolCommands.deaths = function(t) return ns:ShowDeathPatterns16(t) end
end
