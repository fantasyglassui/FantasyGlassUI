local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (14.5) More from the goals panel (Journey.lua):
--   * reputation to a standing, battle pets, toys and professions as goals beside the others
--       /fgui goal pet <name>   /fgui goal toy <name or item>   /fgui goal prof <profession> 300
--   * ready-made sets of goals: /fgui goal template (mount, epicmount, raid, profession, fresh)
--   * goals as a code to share: /fgui goal share, /fgui goal import <code>
--   * a date for a goal: /fgui goal by 2 2026-12-24 (or 30d); /fgui goal dates lists them by month
--   * the goal closest to done: /fgui goal next, and once as you log out or quit
--   * a goal reached: a small burst of light on its bar (none with Reduce motion), and it is listed in the weekly recap
------------------------------------------------------------------------------------------

local function Goals()
    if type(ns.db) ~= "table" then return {} end
    if type(ns.db.goals) ~= "table" then ns.db.goals = {} end
    return ns.db.goals
end
local function Now() return time and time() or 0 end
local function Clean(text, most)
    text = tostring(text or ""):gsub("|", ""):gsub("[;,]", " "):gsub("%s+", " ")
    return ns.Trim(text):sub(1, most or 40)
end

------------------------------------------------------------------------------------------
-- Pets, toys and professions: what the game says about each.
------------------------------------------------------------------------------------------
-- A battle pet species: how many you have of it (nil where the game has no pet journal).
function ns.Goals14PetOwned(species)
    local P = C_PetJournal
    if not (type(P) == "table" and P.GetNumCollectedInfo) or type(species) ~= "number" then return nil end
    local ok, n = pcall(P.GetNumCollectedInfo, species)
    if ok and type(n) == "number" and not Secret(n) then return n end
end
local function FindPet(text)
    local P = C_PetJournal
    if not (type(P) == "table" and P.GetNumPets and P.GetPetInfoByIndex) then return nil end
    local want, found = tostring(text):lower(), nil
    local okN, n = pcall(P.GetNumPets)
    for i = 1, math.min(2000, (okN and tonumber(n)) or 0) do
        local ok, _, species, _, _, _, _, _, name = pcall(P.GetPetInfoByIndex, i)
        if ok and type(name) == "string" and not Secret(name) and type(species) == "number" then
            if name:lower() == want then return species, name end
            if not found and name:lower():find(want, 1, true) then found = { species, name } end
        end
    end
    if found then return found[1], found[2] end
end
function ns.Goals14HasToy(item)
    if type(PlayerHasToy) ~= "function" or type(item) ~= "number" then return nil end
    local ok, v = pcall(PlayerHasToy, item)
    if ok and type(v) == "boolean" and not Secret(v) then return v end
end
local function FindToy(text)
    local id = tonumber(tostring(text):match("|Hitem:(%d+)")) or tonumber(text)
    local T = C_ToyBox
    if id then
        local name
        if T and T.GetToyInfo then name = select(3, pcall(T.GetToyInfo, id)) end
        if (type(name) ~= "string" or Secret(name)) and C_Item.GetItemNameByID then name = select(2, pcall(C_Item.GetItemNameByID, id)) end
        return id, (type(name) == "string" and not Secret(name)) and name or format(ns:Tr("Item %d"), id)
    end
    if not (T and T.GetNumFilteredToys and T.GetToyFromIndex and T.GetToyInfo) then return nil end
    local want = tostring(text):lower()
    local okN, n = pcall(T.GetNumFilteredToys)
    for i = 1, math.min(2000, (okN and tonumber(n)) or 0) do
        local okI, item = pcall(T.GetToyFromIndex, i)
        if okI and type(item) == "number" and item > 0 then
            local ok, _, name = pcall(T.GetToyInfo, item)
            if ok and type(name) == "string" and not Secret(name) and name:lower():find(want, 1, true) then return item, name end
        end
    end
end
-- Your professions: { { name, rank, max } } (nil where the game does not say).
function ns.Goals14Professions()
    if type(GetProfessions) ~= "function" or type(GetProfessionInfo) ~= "function" then return nil end
    local ok, a, b, c, d, e = pcall(GetProfessions)
    if not ok then return nil end
    local out = {}
    local indices = { a, b, c, d, e }
    for i = 1, 5 do
        local index = indices[i]
        if type(index) == "number" and not Secret(index) and index > 0 and index < math.huge and index == math.floor(index) then
            local okI, name, _, rank, max = pcall(GetProfessionInfo, index)
            if okI and type(name) == "string" and not Secret(name) and type(rank) == "number" and not Secret(rank) and rank >= 0 and rank < math.huge then
                if type(max) ~= "number" or Secret(max) or not (max >= rank and max < math.huge) then max = rank end
                out[#out + 1] = { name = name, rank = rank, max = max }
            end
        end
    end
    return out
end
local function ProfRank(name)
    for _, p in ipairs(ns.Goals14Professions() or {}) do if p.name:lower() == tostring(name):lower() then return p.rank end end
end
local function FindProf(text)
    local want = tostring(text):lower()
    for _, p in ipairs(ns.Goals14Professions() or {}) do if p.name:lower():find(want, 1, true) then return p.name end end
end

------------------------------------------------------------------------------------------
-- Dates: "2026-12-24", "30d" or "30" (days from now) -> the end of that day.
------------------------------------------------------------------------------------------
function ns.Goals14ParseDate(text, now)
    text = ns.Trim(tostring(text or ""))
    now = now or Now()
    local y, m, d = text:match("^(%d%d%d%d)%-(%d%d?)%-(%d%d?)$")
    if y then
        y, m, d = tonumber(y), tonumber(m), tonumber(d)
        if m < 1 or m > 12 or d < 1 or d > 31 or y < 2000 or y > 2100 then return nil end
        local ok, t = pcall(time, { year = y, month = m, day = d, hour = 23, min = 59, sec = 0 })
        if not ok or type(t) ~= "number" then return nil end
        local valid, actual = pcall(date, "*t", t)
        if valid and type(actual) == "table" and actual.year == y and actual.month == m and actual.day == d then return t end
        return nil
    end
    local n = tonumber(text:match("^(%d+)d?$"))
    if n and n >= 0 and n <= 3650 then
        local okD, t = pcall(date, "*t", now + n * 86400)
        if not okD or type(t) ~= "table" then return nil end
        t.hour, t.min, t.sec = 23, 59, 0
        local ok, v = pcall(time, t)
        return ok and v or nil
    end
end
-- "5 days left", "today", "2 days late".
function ns.Goals14DaysText(by, now)
    local days = math.floor(((tonumber(by) or 0) - (now or Now())) / 86400)
    if days < 0 then return format(ns:TrN(-days, "%d day late", "%d days late"), -days) end
    if days == 0 then return ns:Tr("today") end
    return format(days == 1 and ns:Tr("%d day left") or ns:Tr("%d days left"), days)
end

------------------------------------------------------------------------------------------
-- The goals' progress, with the new kinds (the rest stays with Journey.lua's own).
------------------------------------------------------------------------------------------
local base = ns.GoalProgress
local function Progress(goal, read)
    read = read or {}
    if goal.kind == "rep" and goal.standing and ns.Goals14RepProgress then
        return ns.Goals14RepProgress(goal, (read.faction or ns.Goals14FactionData)(goal.id))
    elseif goal.kind == "pet" then
        local n = (read.pet or ns.Goals14PetOwned)(goal.id)
        if n == nil then return 0, "?" end
        return n > 0 and 1 or 0, n > 0 and ns:Tr("done") or ns:Tr("not yet")
    elseif goal.kind == "toy" then
        local has = (read.toy or ns.Goals14HasToy)(goal.id)
        if has == nil then return 0, "?" end
        return has and 1 or 0, has and ns:Tr("done") or ns:Tr("not yet")
    elseif goal.kind == "prof" then
        local rank = (read.prof or ProfRank)(goal.prof)
        local need = math.max(1, tonumber(goal.need) or 1)
        if rank == nil then return 0, "?" end
        return math.min(1, rank / need), format("%d / %d", math.min(rank, need), need)
    end
    return base(goal, read)
end
ns.GoalProgress = function(goal, read)
    local done, label = Progress(goal, read)
    if type(goal) == "table" and goal.by and type(done) == "number" and done < 1 then
        label = tostring(label or "") .. "  (" .. ns.Goals14DaysText(goal.by) .. ")"
    end
    return done, label
end

-- The goal closest to done (not yet reached, of this character), its done and label.
function ns.Goals14Closest(goals, progress, me)
    local best, bestDone, bestLabel
    for i, g in ipairs(goals or {}) do
        if not (g.char and g.char ~= me) then
            local ok, done, label = pcall(progress or ns.GoalProgress, g, {})
            if ok and type(done) == "number" and done < 1 and (not bestDone or done > bestDone) then best, bestDone, bestLabel = i, done, label end
        end
    end
    if best then return goals[best], bestDone, bestLabel, best end
end

------------------------------------------------------------------------------------------
-- Ready-made goals.
------------------------------------------------------------------------------------------
ns.GOALS14_TEMPLATES = {
    { key = "mount", label = "Your first mount", goals = { { kind = "level", need = 40 }, { kind = "gold", need = 120 } } },
    { key = "epicmount", label = "An epic mount", goals = { { kind = "level", need = 60 }, { kind = "gold", need = 1000 } } },
    { key = "raid", label = "Ready for a raid", goals = { { kind = "level", need = 60 }, { kind = "own", need = 8, name = "Gear upgrades from dungeons" },
        { kind = "gold", need = 200 } } },
    { key = "profession", label = "Your professions to the top", profs = 300 },
    { key = "fresh", label = "A fresh start (a new season or server)", goals = { { kind = "level", need = 10 }, { kind = "gold", need = 10 },
        { kind = "own", need = 2, name = "Learn two professions" }, { kind = "own", need = 4, name = "Four bags" },
        { kind = "own", need = 1, name = "Set your hearthstone" } } },
}
-- The goals a template makes (pure: profs is the list of your professions).
function ns.Goals14TemplateGoals(t, me, profs)
    local out = {}
    for _, g in ipairs(t.goals or {}) do
        local n = { kind = g.kind, need = g.need }
        if g.kind == "level" then n.char, n.name = me, format(ns:Tr("Level %d"), g.need)
        elseif g.kind == "gold" then n.name = format(ns:Tr("%s gold on all characters"), tostring(g.need))
        elseif g.kind == "own" then n.name, n.have = ns:Tr(g.name), 0 end
        out[#out + 1] = n
    end
    if t.profs then
        for _, p in ipairs(profs or {}) do
            if p.rank < t.profs then out[#out + 1] = { kind = "prof", prof = p.name, need = t.profs, name = format("%s %d", p.name, t.profs) } end
        end
    end
    return out
end

------------------------------------------------------------------------------------------
-- Goals as a code to share: "FGGOALS1:" and one entry for each, "kind,field,field;..." (names travel only for
-- goals of your own; the rest are named by the game when they are taken in).
------------------------------------------------------------------------------------------
local CODE = "FGGOALS1:"
function ns.Goals14Encode(goals)
    local parts = {}
    for _, g in ipairs(goals or {}) do
        local k = g.kind
        if k == "rep" then parts[#parts + 1] = format("rep,%d,%d", tonumber(g.id) or 0, tonumber(g.standing) or 0)
        elseif k == "gold" or k == "level" then parts[#parts + 1] = format("%s,%d", k, tonumber(g.need) or 1)
        elseif k == "mount" or k == "ach" or k == "pet" or k == "toy" then parts[#parts + 1] = format("%s,%d", k, tonumber(g.id) or 0)
        elseif k == "item" then parts[#parts + 1] = format("item,%d,%d", tonumber(g.id) or 0, tonumber(g.need) or 1)
        elseif k == "own" then parts[#parts + 1] = format("own,%d,%s", tonumber(g.need) or 1, Clean(g.name))
        elseif k == "prof" then parts[#parts + 1] = format("prof,%d,%s", tonumber(g.need) or 1, Clean(g.prof)) end
    end
    return CODE .. table.concat(parts, ";")
end
-- The goals in a code (unnamed: Goals14Name names them), or nil and why.
function ns.Goals14Decode(text)
    text = ns.Trim(tostring(text or ""))
    if text:sub(1, #CODE) ~= CODE then return nil, "not a goals code" end
    local out = {}
    for entry in text:sub(#CODE + 1):gmatch("[^;]+") do
        local f = {}
        for v in entry:gmatch("[^,]+") do f[#f + 1] = v end
        local k, a, b = f[1], tonumber(f[2]), f[3]
        local g
        if k == "rep" and a and tonumber(b) and tonumber(b) >= 5 and tonumber(b) <= 8 then g = { kind = "rep", id = a, standing = tonumber(b) }
        elseif k == "gold" and a and a >= 1 and a <= 100000000 then g = { kind = "gold", need = a }
        elseif k == "level" and a and a >= 2 and a <= 200 then g = { kind = "level", need = a }
        elseif (k == "mount" or k == "ach" or k == "pet" or k == "toy") and a and a > 0 then g = { kind = k, id = a }
        elseif k == "item" and a and a > 0 and tonumber(b) then g = { kind = "item", id = a, need = math.max(1, math.min(100000, tonumber(b))) }
        elseif k == "own" and a and b then g = { kind = "own", need = math.max(1, math.min(100000, a)), name = Clean(b), have = 0 }
        elseif k == "prof" and a and b then g = { kind = "prof", need = math.max(1, math.min(1000, a)), prof = Clean(b) } end
        if g then out[#out + 1] = g end
        if #out >= 30 then break end
    end
    if #out == 0 then return nil, "no goals in it" end
    return out
end
-- A name for a goal taken in from a code.
local function Name(g, me)
    if g.name then return g.name end
    if g.kind == "rep" then
        local d = ns.Goals14FactionData and ns.Goals14FactionData(g.id)
        local n = d and type(d.name) == "string" and not Secret(d.name) and d.name or format(ns:Tr("Faction %d"), g.id)
        return format("%s: %s", n, ns.Goals14StandingName(g.standing))
    elseif g.kind == "gold" then return format(ns:Tr("%s gold on all characters"), tostring(g.need))
    elseif g.kind == "level" then g.char = me; return format(ns:Tr("Level %d"), g.need)
    elseif g.kind == "prof" then return format("%s %d", g.prof, g.need)
    elseif g.kind == "mount" then
        local M = C_MountJournal
        local ok, n = false, nil
        if type(M) == "table" and M.GetMountInfoByID then ok, n = pcall(M.GetMountInfoByID, g.id) end
        return (ok and type(n) == "string" and not Secret(n)) and n or format(ns:Tr("Mount %d"), g.id)
    elseif g.kind == "ach" then
        local ok, _, n = false, nil, nil
        if type(GetAchievementInfo) == "function" then ok, _, n = pcall(GetAchievementInfo, g.id) end
        return (ok and type(n) == "string") and n or format(ns:Tr("Achievement %d"), g.id)
    elseif g.kind == "pet" then
        local P = C_PetJournal
        local ok, n = false, nil
        if type(P) == "table" and P.GetPetInfoBySpeciesID then ok, n = pcall(P.GetPetInfoBySpeciesID, g.id) end
        return (ok and type(n) == "string" and not Secret(n)) and n or format(ns:Tr("Pet %d"), g.id)
    end
    local ok, n = pcall(C_Item.GetItemNameByID, g.id)
    return (ok and type(n) == "string" and not Secret(n)) and n or format(ns:Tr("Item %d"), tonumber(g.id) or 0)
end

------------------------------------------------------------------------------------------
-- The commands.
------------------------------------------------------------------------------------------
local function Refresh() if ns.goalsTest then pcall(ns.goalsTest.Update) end end
local function Add(g, quiet)
    local goals = Goals()
    if #goals >= 40 then ns:Print("You have 40 goals: remove one first (/fgui goal remove <number>)."); return false end
    goals[#goals + 1] = g
    local okP, done = pcall(ns.GoalProgress, g, {})
    if okP and type(done) == "number" and done >= 1 then g.reached = true end
    if not quiet then ns:Print(g.reached and "Goal added: %s (already reached)." or "Goal added: %s.", tostring(g.name)) end
    return true
end

function ns:Goals14ShowDates()
    local goals = Goals()
    local dated = {}
    for i, g in ipairs(goals) do if g.by then dated[#dated + 1] = { i = i, g = g } end end
    table.sort(dated, function(a, b) return a.g.by < b.g.by end)
    local lines, month = {}, nil
    local now = Now()
    for _, e in ipairs(dated) do
        local okM, m = pcall(date, "%B %Y", e.g.by)
        if okM and m ~= month then month = m; lines[#lines + 1] = { left = ns:AccentHex() .. tostring(m) .. "|r" } end
        local okP, done, label = pcall(ns.GoalProgress, e.g, {})
        done = okP and type(done) == "number" and done or 0
        local okD, day = pcall(date, "%d", e.g.by)
        local late = done < 1 and e.g.setAt and e.g.by > e.g.setAt and (now - e.g.setAt) / (e.g.by - e.g.setAt) > done + 0.25
        lines[#lines + 1] = { left = "    " .. (okD and tostring(day) or "") .. "  " .. tostring(e.g.name), bar = done,
            right = (done >= 1 and ns:SignalHex("good") .. ns:Tr("done") .. "|r") or ((late and ns:SignalHex("warn") or "") .. tostring(label) .. (late and "|r" or "")),
            tip = { tostring(e.g.name), late and ns:Tr("Behind: less done than the time gone by.") or ns:Tr("Right-click: no date.") },
            click = function(button) if button == "RightButton" then e.g.by, e.g.setAt = nil, nil; ns:Goals14ShowDates(); Refresh() end end }
    end
    return ns:ShowList("GoalDates", "Goals by date", lines, "/fgui goal by <number> 2026-12-24 (or 30d) gives a goal a date.", 440, 360)
end

local baseCommand = ns.GoalCommand
ns.GoalCommand = function(_, text)
    text = ns.Trim(text or "")
    local first, rest = text:match("^(%S+)%s*(.*)$")
    first = first and first:lower()
    local goals = Goals()
    local me = ns:CharKey()
    if first == "rep" and rest ~= "" and ns.Goals14RepCommand then
        local word = rest:match("%s(%S+)$")
        if word and ns.Goals14StandingFromWord(word) then return ns:Goals14RepCommand(rest) end
    elseif first == "pet" and rest ~= "" then
        local species, name = FindPet(rest)
        if not species then ns:Print(type(C_PetJournal) == "table" and "No pet called \"%s\" in your pet journal's list." or "This game client has no pet journal.", rest); return end
        Add({ kind = "pet", id = species, name = name }); Refresh(); return
    elseif first == "toy" and rest ~= "" then
        local item, name = FindToy(rest)
        if not item then ns:Print(type(C_ToyBox) == "table" and "No toy called \"%s\" in your toy box's list." or "This game client has no toy box.", rest); return end
        Add({ kind = "toy", id = item, name = name }); Refresh(); return
    elseif first == "prof" or first == "profession" then
        local what, need = rest:match("^(.-)%s+(%d+)$")
        local prof = what and FindProf(what)
        if not prof then
            ns:Print(ns.Goals14Professions() and "Which profession? /fgui goal prof <profession> 300 (one you have)." or "This game client does not tell add-ons your profession skill.")
            return
        end
        need = math.max(1, math.min(1000, tonumber(need)))
        Add({ kind = "prof", prof = prof, need = need, name = format("%s %d", prof, need) }); Refresh(); return
    elseif first == "template" or first == "templates" then
        local want = rest:lower()
        for _, t in ipairs(ns.GOALS14_TEMPLATES) do
            if t.key == want then
                local made = ns.Goals14TemplateGoals(t, me, ns.Goals14Professions())
                if #made == 0 then ns:Print("Nothing to add: you are there already."); return end
                for _, g in ipairs(made) do Add(g, true) end
                ns:Print("Goals added: %s (%d).", ns:Tr(t.label), #made); Refresh(); return
            end
        end
        local lines = {}
        for _, t in ipairs(ns.GOALS14_TEMPLATES) do
            lines[#lines + 1] = { left = ns:Tr(t.label), right = ns:ToneHex("dim") .. "/fgui goal template " .. t.key .. "|r", action = true,
                click = function() ns:GoalCommand("template " .. t.key) end }
        end
        return ns:ShowList("GoalTemplates", "Ready-made goals", lines, "Click one to add its goals to the goals panel.", 420, 220)
    elseif first == "share" then
        if #goals == 0 then ns:Print("No goals to share yet."); return end
        if ns.ShowCopyBox then ns:ShowCopyBox(ns.Goals14Encode(goals), ns:Tr("Your goals as a code: copy it, and /fgui goal import <code> takes them in.")) end
        return
    elseif first == "import" then
        local list, why = ns.Goals14Decode(rest)
        if not list then ns:Print("That is not a goals code (%s).", ns:Tr(why)); return end
        local n = 0
        for _, g in ipairs(list) do g.name = Name(g, me); if Add(g, true) then n = n + 1 end end
        ns:Print("Goals added from the code: %d.", n); Refresh(); return
    elseif first == "by" then
        local i, when = rest:match("^(%d+)%s+(%S+)$")
        local g = goals[tonumber(i or 0)]
        if not g then ns:Print("There is no goal %s. /fgui goal lists them, numbered.", i or "?"); return end
        if when == "off" then g.by, g.setAt = nil, nil; ns:Print("No date for %s.", tostring(g.name)); Refresh(); return end
        local by = ns.Goals14ParseDate(when)
        if not by then ns:Print("A date like 2026-12-24, or a number of days like 30d."); return end
        g.by, g.setAt = by, Now()
        ns:Print("%s: by %s.", tostring(g.name), tostring(date("%Y-%m-%d", by))); Refresh(); return
    elseif first == "dates" or first == "calendar" then
        return ns:Goals14ShowDates()
    elseif first == "next" then
        local g, done, label = ns.Goals14Closest(goals, nil, me)
        if not g then ns:Print("No goal left to work on."); return end
        ns:Print("Closest to done: %s, %d%% (%s).", tostring(g.name), math.floor(done * 100), tostring(label)); return
    end
    return baseCommand(ns, text)
end

------------------------------------------------------------------------------------------
-- A goal reached: noted for the weekly recap, and a small burst of light on its bar.
------------------------------------------------------------------------------------------
function ns:Goals14OnReached(g, row)
    if type(ns.root) == "table" and ns.RecapWeek and ns.RecapEntry then
        local untilWeekly
        local D = C_DateAndTime
        if D and D.GetSecondsUntilWeeklyReset then local ok, v = pcall(D.GetSecondsUntilWeeklyReset); if ok and type(v) == "number" and not Secret(v) then untilWeekly = v end end
        if type(ns.root.weeks) ~= "table" then ns.root.weeks = {} end
        local e = ns.RecapEntry(ns.root.weeks, ns.RecapWeek(Now(), untilWeekly), ns:CharKey(), Now())
        e.goals = type(e.goals) == "table" and e.goals or {}
        if #e.goals < 20 then e.goals[#e.goals + 1] = tostring(g.name) end
    end
    if not (row and row.bar and ns:Motion() and ns.Sparkle) then return end       -- (Reduce motion: no burst at all)
    local s = rawget(row, "goals14Burst")
    if not s then
        s = ns:Sparkle(row, row.bar, "RIGHT", 28, 0, 0, 1)
        local ag = s.CreateAnimationGroup and s:CreateAnimationGroup()
        if ag then
            local grow = ag:CreateAnimation("Scale")
            if grow.SetScaleFrom then grow:SetScaleFrom(0.4, 0.4); grow:SetScaleTo(1.6, 1.6) end
            grow:SetDuration(0.9)
            local fade = ag:CreateAnimation("Alpha")
            fade:SetFromAlpha(1); fade:SetToAlpha(0); fade:SetDuration(0.9)
            ag:SetScript("OnFinished", function() s:Hide() end)
            s.goals14Anim = ag
        end
        row.goals14Burst = s
    end
    s:Show()
    if s.goals14Anim then s.goals14Anim:Stop(); s.goals14Anim:Play() else s:Hide() end
end

-- The weekly recap's lines for the goals reached that week, and what is next (Recap.lua's ShowRecap).
function ns.Goals14RecapLines(week, lines, names, current)
    local any = false
    for key, e in pairs(type(week) == "table" and type(week.chars) == "table" and week.chars or {}) do
        if type(e) == "table" and type(e.goals) == "table" and #e.goals > 0 then
            if not any then any = true; lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("Goals reached") .. "|r" } end
            local who = type(names) == "table" and type(names[key]) == "table" and names[key].name or tostring(key):gsub(" %- .*$", "")
            for _, n in ipairs(e.goals) do lines[#lines + 1] = { left = "    " .. tostring(n), right = ns:ToneHex("dim") .. tostring(who) .. "|r" } end
        end
    end
    if current then
        local g, done = ns.Goals14Closest(Goals(), nil, ns:CharKey())
        if g then lines[#lines + 1] = { left = ns:Tr("Next") .. ": " .. tostring(g.name), right = format("%d%%", math.floor(done * 100)), bar = done } end
    end
    return lines
end

-- As you log out or quit: the goal closest to done, once.
ns:NewModule("goalsPanel", function()
    local told = false
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_CAMPING", "PLAYER_QUITING", "LOGOUT_CANCEL" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Goals", function(_, event)
        if event == "LOGOUT_CANCEL" then told = false; return end
        if told then return end
        told = true
        local g, done, label = ns.Goals14Closest(Goals(), nil, ns:CharKey())
        if g and done >= 0.5 then ns:Print("One more thing before you go: %s is %d%% done (%s).", tostring(g.name), math.floor(done * 100), tostring(label)) end
    end))
end)
