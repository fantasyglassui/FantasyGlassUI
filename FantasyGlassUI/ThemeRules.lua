local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- Theme rules (14.0, theme ideas 201 and 214-222): an ordered list of "when <this> wear <that theme>".
-- The first rule that holds wins; when none holds the theme you chose yourself comes back
-- (themeBeforeRule, kept like themeBeforeSeason: a rule's theme is never written into it).
-- A holiday's theme (seasonalThemes) outranks the rules, and so does a theme picked by hand while a
-- rule holds: that one becomes your own, and the rule waits until the next time it starts.
-- Only within the family in use: another family takes a /reload, which the add-on never does, so
-- such a rule is skipped and said so (as Theme by place does, which waits while a rule holds).
-- Nothing is switched during a fight, and nothing is looked at every frame: events and a minute's tick.
--   ns.db.themeRuleList = { { when = "night", theme = "MIDNIGHT" }, { when = "zone", arg = "Elwynn Forest", theme = .. }, .. }
--   ns.db.themeRuleWorn = the theme a rule put on;  ns.db.themeBeforeRule = { your theme, its accent }
------------------------------------------------------------------------------------------
ns.THEME_RULE_MAX = 8
-- The conditions, in the order the options offer them. `arg`: what the rule also remembers.
ns.THEME_RULE_WHENS = {
    { "night",   "At night (%d:00 to %d:00)" },
    { "day",     "By day (%d:00 to %d:00)" },
    { "resting", "While resting" },
    { "bg",      "In a battleground or arena" },
    { "dungeon", "In a dungeon" },
    { "raid",    "In a raid" },
    { "spec",    "In the specialization %s", arg = "spec" },
    { "zone",    "In the zone %s", arg = "zone" },
    { "levelup", "For a minute after a level up" },
    { "daily",   "Always: the theme of the day" },
}
local WHEN = {}
for _, def in ipairs(ns.THEME_RULE_WHENS) do WHEN[def[1]] = def end

-- Night runs from one hour to another, and may cross midnight (20 to 6). The same hour twice: never night.
function ns.IsNight(hour, from, to)
    hour, from, to = tonumber(hour), tonumber(from) or 20, tonumber(to) or 6
    if not hour or from == to then return false end
    if from < to then return hour >= from and hour < to end
    return hour >= from or hour < to
end

-- Mood themes (idea 222): a theme's mood, from the color it leans to.
local MOOD = { green = "calm", teal = "calm", blue = "calm", neutral = "calm", gold = "cosy", orange = "cosy",
               red = "bold", violet = "bold", pink = "bold" }
ns.THEME_MOODS = { "any", "calm", "cosy", "bold" }
function ns:ThemeMood(key)
    if not ns.themes[key] then return nil end
    local ok, hue = pcall(ns.ThemeHue, ns, key)
    return MOOD[ok and hue or "neutral"] or "calm"
end

-- Theme of the day (idea 201): the themes of one family take turns, one each calendar day, so it is the
-- same all day and another tomorrow. Holiday and high-contrast themes stay out. `mood` narrows the
-- choice when the family has themes of that mood. Returns the key and how many take turns.
function ns.ThemeOfDay(family, day, mood)
    local pool, moody = {}, {}
    local contrast = {}
    for _, key in pairs(type(ns.CONTRAST_THEMES) == "table" and ns.CONTRAST_THEMES or {}) do contrast[key] = true end
    for _, key in ipairs(ns.themeOrder or {}) do
        local t = ns.themes[key]
        if t and not t.season and not contrast[key] and (t.style or "FANTASY") == (family or "FANTASY") then
            pool[#pool + 1] = key
            if mood and mood ~= "any" and ns:ThemeMood(key) == mood then moody[#moody + 1] = key end
        end
    end
    if #moody > 0 then pool = moody end
    if #pool == 0 then return nil, 0 end
    return pool[(math.floor(tonumber(day) or 0) % #pool) + 1], #pool
end
-- A number that goes up by one each calendar day (within a month; a new month skips a few, which is fine).
function ns.DayNumber(year, month, day)
    return (tonumber(year) or 0) * 372 + ((tonumber(month) or 1) - 1) * 31 + (tonumber(day) or 1)
end

-- Does this rule hold, given the facts in `state`?
function ns.ThemeRuleHolds(rule, state)
    if type(rule) ~= "table" or type(state) ~= "table" then return false end
    local when = rule.when
    if when == "night" then return state.hour ~= nil and ns.IsNight(state.hour, state.nightFrom, state.nightTo) end
    if when == "day" then return state.hour ~= nil and not ns.IsNight(state.hour, state.nightFrom, state.nightTo) end
    if when == "resting" then return state.resting == true end
    if when == "bg" then return state.instance == "pvp" or state.instance == "arena" end
    if when == "dungeon" then return state.instance == "party" or state.instance == "scenario" end
    if when == "raid" then return state.instance == "raid" end
    if when == "spec" then return rule.arg ~= nil and state.spec == rule.arg end
    if when == "zone" then return rule.arg ~= nil and state.zone == rule.arg end
    if when == "levelup" then return state.leveled == true end
    if when == "daily" then return true end
    return false
end
-- The theme a rule asks for (the theme of the day works its own out).
function ns.ThemeRuleTheme(rule, state)
    if type(rule) ~= "table" then return nil end
    if rule.when == "daily" then return (ns.ThemeOfDay(state and state.family, state and state.day, state and state.mood)) end
    return rule.theme
end
-- The first rule that holds and whose theme can be worn: its place in the list and the theme. A rule
-- that holds but cannot be worn is passed over; `skipped[i]` says why ("family" or "gone").
function ns.ThemeRuleFor(state, rules, after)
    local skipped = {}
    if type(state) ~= "table" or type(rules) ~= "table" then return nil, nil, skipped end
    for i, rule in ipairs(rules) do
        if i > (after or 0) and ns.ThemeRuleHolds(rule, state) then
            local key = ns.ThemeRuleTheme(rule, state)
            local t = key and ns.themes[key]
            if not t then skipped[i] = "gone"
            elseif (t.style or "FANTASY") ~= (state.family or "FANTASY") then skipped[i] = "family"
            else return i, key, skipped end
        end
    end
    return nil, nil, skipped
end

-- A rule's condition in words.
function ns:ThemeRuleText(rule, state)
    local def = type(rule) == "table" and WHEN[rule.when]
    if not def then return "?" end
    local text = ns:Tr(def[2])
    local ok, out
    if rule.when == "night" or rule.when == "day" then
        local from = tonumber(state and state.nightFrom) or tonumber(ns.db and ns.db.themeNightFrom) or 20
        local to = tonumber(state and state.nightTo) or tonumber(ns.db and ns.db.themeNightTo) or 6
        if rule.when == "day" then from, to = to, from end
        ok, out = pcall(format, text, from, to)
    elseif def.arg then
        ok, out = pcall(format, text, tostring(rule.name or rule.arg or "?"))
    else
        return text
    end
    return ok and out or text
end

-- The list itself (kept with the profile).
function ns:ThemeRuleList()
    if type(ns.db) ~= "table" then return {} end
    if type(ns.db.themeRuleList) ~= "table" then ns.db.themeRuleList = {} end
    return ns.db.themeRuleList
end
-- Adds a rule at the end, or gives the rule there already for the same condition its new theme.
-- Returns its place, or nil and why ("full", "what", "theme").
function ns:ThemeRuleAdd(when, theme, arg, name)
    local def = WHEN[when]
    if not def then return nil, "what" end
    if def.arg and arg == nil then return nil, "what" end
    if when ~= "daily" and not ns.themes[theme or ""] then return nil, "theme" end
    if when == "daily" then theme = nil end
    if not def.arg then arg, name = nil, nil end
    local list = ns:ThemeRuleList()
    for i, rule in ipairs(list) do
        if rule.when == when and rule.arg == arg then rule.theme, rule.name = theme, name; return i end
    end
    if #list >= ns.THEME_RULE_MAX then return nil, "full" end
    list[#list + 1] = { when = when, theme = theme, arg = arg, name = name }
    return #list
end
function ns:ThemeRuleRemove(i)
    local list = ns:ThemeRuleList()
    if not list[i] then return false end
    table.remove(list, i)
    return true
end
-- One place up (by = -1) or down (by = 1): earlier rules win.
function ns:ThemeRuleMove(i, by)
    local list = ns:ThemeRuleList()
    local j = i + (by or -1)
    if not (list[i] and list[j]) then return false end
    list[i], list[j] = list[j], list[i]
    return true
end

-- The facts the rules look at, read from the game now. Anything the game will not say stays nil.
function ns:ThemeRuleState()
    local db = type(ns.db) == "table" and ns.db or {}
    local s = { family = ns.style or "FANTASY", nightFrom = tonumber(db.themeNightFrom) or 20, nightTo = tonumber(db.themeNightTo) or 6,
                mood = db.themeDayMood or "any" }
    if type(GetGameTime) == "function" then
        local ok, h = pcall(GetGameTime)
        if ok and type(h) == "number" and not Secret(h) then s.hour = h end
    end
    s.resting = ns.Yes(IsResting and IsResting()) and true or false
    local okI, kind = pcall(function() return select(2, IsInInstance()) end)
    if okI and type(kind) == "string" and not Secret(kind) then s.instance = kind end
    if type(GetRealZoneText) == "function" then
        local ok, zone = pcall(GetRealZoneText)
        if ok and type(zone) == "string" and not Secret(zone) and zone ~= "" then s.zone = zone end
    end
    if type(C_SpecializationInfo) == "table" and type(C_SpecializationInfo.GetSpecialization) == "function" then
        local ok, index = pcall(C_SpecializationInfo.GetSpecialization)
        if ok and type(index) == "number" and not Secret(index) and index >= 1 then
            s.spec = index
            local okN, _, name = pcall(C_SpecializationInfo.GetSpecializationInfo, index)
            if okN and type(name) == "string" and not Secret(name) and name ~= "" then s.specName = name end
        end
    end
    local now = type(GetTime) == "function" and GetTime() or 0
    s.leveled = (ns.themeRuleLevelUntil and now < ns.themeRuleLevelUntil) and true or false
    local okD, y, m, d = pcall(function() return tonumber(date("%Y")), tonumber(date("%m")), tonumber(date("%d")) end)
    if okD and y and m and d then s.day, s.month, s.monthDay = ns.DayNumber(y, m, d), m, d end
    return s
end

-- Puts a theme on the one way there is (ns:UseTheme), without it counting as a pick of yours: your
-- own theme, "Back" and the recent ones stay as they were.
local function Wear(key, accent)
    local db = ns.db
    local back, recent = db.themeBefore, nil
    if type(db.recentThemes) == "table" then recent = { unpack(db.recentThemes) } end
    local was = ns.placeSwitching
    local previous, previousAccent = db.theme, db.accent
    local previousCustom = type(db.customAccent) == "table" and { unpack(db.customAccent) } or db.customAccent
    ns.placeSwitching = true
    local ok = pcall(ns.UseTheme, ns, key, accent)
    ns.placeSwitching = was
    db.themeBefore, db.recentThemes = back, recent
    if not ok or db.theme ~= (ns.RetiredTheme and ns.RetiredTheme(key) or key) then   -- (a retired key puts on its twin)
        db.theme, db.accent, db.customAccent = previous, previousAccent, previousCustom
        if ns.Retheme then pcall(ns.Retheme, ns) end
        ns.themeRuleWhy = { "Theme change failed; previous settings restored." }
        return false
    end
    local page = ns.lookPage                                    -- (the picker, if it is open, follows)
    if page and type(page.Refresh) == "function" then pcall(page.Refresh) end
    return true
end
-- Your own theme again (or the place's, with Theme by place on).
local function Restore()
    local db = ns.db
    local worn, before = db.themeRuleWorn, db.themeBeforeRule
    db.themeRuleWorn, db.themeBeforeRule = nil, nil
    if not worn or db.theme ~= worn then return false end
    if db.themeByPlace and ns.ApplyPlaceTheme then
        local ok, did = pcall(ns.ApplyPlaceTheme, ns)           -- (no rule holds any more: the place may choose)
        if ok and did then return true end
        if type(db.themeHome) == "string" and db.themeHome == db.theme and (not db.themeHomeAccent or db.themeHomeAccent == db.accent) then return false end
    end
    local key = type(before) == "table" and before[1]
    if type(key) ~= "string" or not ns.themes[key] or (key == db.theme and before[2] == db.accent) then return false end
    if Wear(key, type(before[2]) == "string" and before[2] or nil) then
        if ns.NoteThemeSource then ns:NoteThemeSource(nil) end  -- (14.0) yours again: ThemeReason.lua says whose
        return true
    end
    db.themeRuleWorn, db.themeBeforeRule = worn, before
    return false
end

-- Is a holiday's theme due now? The precedence list answers when ThemeReason.lua is loaded (season is its first).
function ns.HolidayThemeActive()
    local db = ns.db
    if not (db and (db.seasonalThemes or db.yearSeasonThemes)) then return false end      -- (15.0: or the season of the year)
    if ns.ThemeOutranked then return ns:ThemeOutranked("rule") == "season" end
    local ok, m, d = pcall(function() return tonumber(date("%m")), tonumber(date("%d")) end)
    return ok and m and d and ns.CalendarTheme(m, d) ~= nil or false
end
local function Evaluate()
    local db = ns.db
    if ns.Yes(InCombatLockdown and InCombatLockdown()) then
        ns.themeRulePending = true
        ns.themeRuleWhy = { "Waiting for the fight to end." }
        return false
    end
    ns.themeRulePending = nil
    local state = ns:ThemeRuleState()
    -- a holiday's theme outranks the rules; the theme to return to after it is yours, never a rule's
    -- (14.0: who outranks whom is written once, in ThemeReason.lua's ns.THEME_SOURCES)
    local above = ns.ThemeOutranked and ns:ThemeOutranked("rule", state)
    if above == "lock" then                                    -- (14.0) Theme lock in raids: the rules wait until you leave
        ns.themeRuleWhy = { "Theme lock in raids: the rules wait until you leave the raid." }
        return false
    end
    if above == "season" or (not ns.ThemeOutranked and state.month and ns.CalendarTheme(state.month, state.monthDay)) then
        local worn, before = db.themeRuleWorn, db.themeBeforeRule
        if worn and db.theme ~= worn then
            if db.themeBeforeSeason == worn and type(before) == "table" and ns.themes[before[1] or ""] then db.themeBeforeSeason, db.accentBeforeSeason = before[1], before[2] end
            db.themeRuleWorn, db.themeBeforeRule = nil, nil
        end
        ns.themeRuleHeld, ns.themeRuleYield = nil, nil
        ns.themeRuleWhy = { "A holiday's theme is worn: the rules wait until it is over." }
        return false
    end
    -- the theme changed since the rules last looked, and not by them: you picked one, and it is yours now
    local picked = ns.themeRuleSeen ~= nil and db.theme ~= ns.themeRuleSeen
    if db.themeRuleWorn and db.theme ~= db.themeRuleWorn then db.themeRuleWorn, db.themeBeforeRule = nil, nil end
    if picked and ns.themeRuleHeld then ns.themeRuleYield = ns.themeRuleHeld end
    if not db.themeRules then
        ns.themeRuleHeld, ns.themeRuleYield = nil, nil
        ns.themeRuleWhy = { "Theme rules are off." }
        return Restore()
    end
    local list = ns:ThemeRuleList()
    local i, key, skipped = ns.ThemeRuleFor(state, list)
    ns.themeRuleSkipped = skipped
    local id = i and (i .. ":" .. key) or nil
    ns.themeRuleHeld, ns.themeRuleIndex = id, i
    if id and id == ns.themeRuleYield then
        ns.themeRuleWhy = { "Rule %d holds (%s), but you chose another theme by hand. The rule returns the next time it starts.", i, ns:ThemeRuleText(list[i], state) }
        return false
    end
    ns.themeRuleYield = nil
    if not key then
        ns.themeRuleWhy = { (#list == 0) and "There are no rules yet: your own theme is worn." or "No rule holds now: your own theme is worn." }
        return Restore()
    end
    ns.themeRuleWhy = { "Rule %d holds: %s. Wearing %s.", i, ns:ThemeRuleText(list[i], state), ns:ThemeName(key, "plain") }
    if db.theme == key then return false end
    local previousWorn, previousBefore = db.themeRuleWorn, db.themeBeforeRule
    if not db.themeRuleWorn then db.themeBeforeRule = { db.theme, db.accent } end
    db.themeRuleWorn = key
    if Wear(key) then
        if ns.NoteThemeSource then ns:NoteThemeSource("rule", i) end   -- (14.0) ThemeReason.lua
        return true
    end
    db.themeRuleWorn, db.themeBeforeRule = previousWorn, previousBefore
    return false
end
-- Looks at the rules and wears what they say. Returns true when the theme changed.
function ns:ApplyThemeRules()
    if type(ns.db) ~= "table" then return false end
    local ok, did = pcall(Evaluate)
    ns.themeRuleSeen = ns.db.theme
    return ok and did or false
end

-- (14.0) "Stop this" (Look and themes, /fgui theme why): the rule that holds is put aside, as a pick by hand
-- puts it aside, and the theme under it comes back. The rule returns the next time it starts.
function ns:ThemeRulePause()
    local db = ns.db
    if type(db) ~= "table" or not (db.themeRuleWorn and ns.themeRuleHeld and db.theme == db.themeRuleWorn) then return false end
    if ns.Yes(InCombatLockdown and InCombatLockdown()) then return false end
    local i = ns.themeRuleIndex
    ns.themeRuleYield = ns.themeRuleHeld
    local ok, did = pcall(Restore)
    ns.themeRuleSeen = db.theme
    local list = ns:ThemeRuleList()
    if i and list[i] then ns.themeRuleWhy = { "Rule %d holds (%s), but you chose another theme by hand. The rule returns the next time it starts.", i, ns:ThemeRuleText(list[i]) } end
    return ok and did or false
end

-- Event bursts from both automatic sources share one pass. Explicit user actions stay synchronous.
-- (14.0) In ns.THEME_SOURCES order: the rules look first, then the place (which asks ns:ThemeOutranked).
local queued = false
function ns:QueueAutomaticThemes()
    if queued then return end
    queued = true
    ns:After(0.05, function()
        queued = false
        if not ns.db then return end
        if ns.db.themeRules or ns.db.themeRuleWorn then ns:ApplyThemeRules() end
        if ns.db.themeByPlace and ns.ApplyPlaceTheme then ns:ApplyPlaceTheme() end
    end)
end

-- /fgui themerules: the rules in their order, which one holds now, and why.
function ns:ThemeRulesCommand()
    ns:ApplyThemeRules()
    local list = ns:ThemeRuleList()
    local state = ns:ThemeRuleState()
    ns:Print("Theme rules: %s. The first rule that holds wins.", ns:Tr(ns.db.themeRules and "on" or "off"))
    for i, rule in ipairs(list) do
        local key = ns.ThemeRuleTheme(rule, state)
        local line = i .. ". " .. ns:ThemeRuleText(rule, state) .. ": " .. (key and ns.themes[key] and ns:ThemeName(key, "plain") or "?")
        local skip = ns.themeRuleSkipped and ns.themeRuleSkipped[i]
        if skip == "family" then line = line .. " " .. ns:Tr("(passed over: its theme is of another family, which takes a /reload)")
        elseif skip == "gone" then line = line .. " " .. ns:Tr("(passed over: its theme is gone)")
        elseif ns.db.themeRules and ns.themeRuleIndex == i then line = line .. " |cff7fff7f" .. ns:Tr("<- holds now") .. "|r" end
        ns:PrintRaw(line)
    end
    if #list == 0 then ns:Print("No rules yet. Add them in the options: Look and themes, Theme rules.") end
    local why = ns.themeRuleWhy
    if type(why) == "table" then ns:Print(unpack(why)) end
    return #list
end
-- The same reason as one line, for the options.
function ns:ThemeRulesWhy()
    local why = ns.themeRuleWhy
    if type(why) ~= "table" then return "" end
    local text = ns:Tr(why[1])
    if #why > 1 then
        local ok, out = pcall(format, text, unpack(why, 2))
        if ok then text = out end
    end
    return text
end

do
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PLAYER_UPDATE_RESTING", "PLAYER_REGEN_ENABLED", "PLAYER_LEVEL_UP",
                         "PLAYER_SPECIALIZATION_CHANGED", "ACTIVE_TALENT_GROUP_CHANGED" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Theme rules", function(_, event)
        if not (ns.db and (ns.db.themeRules or ns.db.themeRuleWorn)) then return end
        if event == "PLAYER_REGEN_ENABLED" then
            if ns.themeRulePending then ns:QueueAutomaticThemes() end
            return
        end
        if event == "PLAYER_LEVEL_UP" then
            ns.themeRuleLevelUntil = (type(GetTime) == "function" and GetTime() or 0) + 60
            ns:After(61, function() if ns.db and ns.db.themeRules then ns:QueueAutomaticThemes() end end)
        end
        ns:QueueAutomaticThemes()
    end))
    -- the clock and the calendar have no event: a look once a minute, and a switch only when night, day or the date turned
    ns:Every(60, "Theme rules", function()
        if not (ns.db and ns.db.themeRules) then return end
        local s = ns:ThemeRuleState()
        local mark = tostring(s.hour ~= nil and ns.IsNight(s.hour, s.nightFrom, s.nightTo)) .. ":" .. tostring(s.day)
        if mark ~= ns.themeRuleClock then
            ns.themeRuleClock = mark
            ns:QueueAutomaticThemes()
        end
    end)
end
