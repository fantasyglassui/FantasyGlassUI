local _, ns = ...

------------------------------------------------------------------------------------------
-- Why is this theme on? (14.0) The theme can change by itself in several ways; this is the one
-- answer to which of them put it on, and what takes over when that ends.
-- The order they outrank each other in is written down once, here (ns.THEME_SOURCES), and the
-- switching systems ask it before they switch (ns:ThemeOutranked), so the two never disagree:
--   lock    (14.0, theme idea 190) Theme lock in raids (themeRaidLock): in a raid instance nothing below
--           changes the theme by itself; the theme worn as you went in stays until you leave. It puts no
--           theme on of its own, and a theme you pick by hand still goes on.
--   season  a holiday's theme (seasonalThemes, Core.lua CheckSeason), or (15.0) the season of the year's (yearSeasonThemes)
--   rule    the first theme rule that holds (ThemeRules.lua; the theme of the day is a rule too)
--   place   theme by place (Journey.lua ApplyPlaceTheme)
--   char    this character's own theme (ThemeLooks.lua, charThemes)
--   own     the one you picked (the picker, /fgui theme, Back, the theme of the week)
-- Each system notes what it put on where it puts it on (ns:NoteThemeSource); a note whose theme is
-- no longer worn, or whose system no longer holds, is not believed, and the state decides instead.
-- A theme lent to one window and the accent from gear or mount sit on top of all of these.
------------------------------------------------------------------------------------------
ns.THEME_SOURCES = { "lock", "season", "rule", "place", "char", "own" }

local PLACE_WORDS = { city = "in a city or inn", dungeon = "in a dungeon", raid = "in a raid", world = "everywhere else" }
local SETTING = { season = "look:Theme rules", rule = "look:Theme rules", place = "look:Theme by place", char = "look:Themes" }

-- The facts the sources look at (those the theme rules read: the hour, the date, the place).
function ns:ThemeReasonFacts()
    local ok, got = pcall(function() return ns.ThemeRuleState and ns:ThemeRuleState() end)
    local s = {}
    if ok and type(got) == "table" then for k, v in pairs(got) do s[k] = v end end
    if not s.month then
        local okD, m, d = pcall(function() return tonumber(date("%m")), tonumber(date("%d")) end)
        if okD then s.month, s.monthDay = m, d end
    end
    s.family = s.family or ns.style or "FANTASY"
    return s
end

local function Wearable(key, state)
    local t = type(key) == "string" and ns.themes[key]
    return t and (t.style or "FANTASY") == (state.family or "FANTASY") and true or false
end
-- The theme you chose yourself, under whatever wears another now.
local function OwnTheme()
    if ns.OwnThemePair then return (ns.OwnThemePair(ns.db)) end        -- (ThemeLooks.lua: the one resolver, with its accent)
    local db = ns.db
    local key = db.theme
    local t = key and ns.themes[key]
    if t and t.season and type(db.themeBeforeSeason) == "string" and ns.themes[db.themeBeforeSeason] then return db.themeBeforeSeason end
    local before = db.themeBeforeRule
    if db.themeRuleWorn and db.themeRuleWorn == key and type(before) == "table" and ns.themes[before[1] or ""] then return before[1] end
    if db.themeByPlace and type(db.themeHome) == "string" and ns.themes[db.themeHome] then return db.themeHome end
    return key
end

-- Each source: does it hold now, and the theme it wants (and a detail for the words).
local SOURCE = {}
-- (14.0) the lock holds in a raid instance with the switch on; what it "wants" is the theme worn now
SOURCE.lock = function(state)
    local db = ns.db
    if not (db.themeRaidLock and state.instance == "raid") then return nil end
    return db.theme or "SMOKE", "raid"
end
-- Is the theme locked now (themeRaidLock, in a raid)? The automatic systems ask ns:ThemeOutranked; this is for the rest.
function ns:ThemeRaidLocked(state)   -- (not ns:ThemeLocked: that one is a saved theme's edit lock, ThemeEditor.lua)
    if type(ns.db) ~= "table" or not ns.db.themeRaidLock then return false end
    local ok, key = pcall(SOURCE.lock, state or ns:ThemeReasonFacts())
    return ok and key ~= nil or false
end
SOURCE.season = function(state)
    local db = ns.db
    if not ((db.seasonalThemes or db.yearSeasonThemes) and state.month and ns.CalendarTheme) then return nil end
    local key = ns.CalendarTheme(state.month, state.monthDay or 1)          -- (15.0: or the season of the year)
    if key then return key, key end
end
-- `from`: look only at the rules after this place in the list (what follows when this one ends).
SOURCE.rule = function(state, from)
    local db = ns.db
    if not (db.themeRules and ns.ThemeRuleList and ns.ThemeRuleHolds) then return nil end
    local i, key = ns.ThemeRuleFor(state, ns:ThemeRuleList(), from)
    -- A yielded first rule blocks the whole rule source, matching Evaluate().
    if key and not (from == nil and (i .. ":" .. key) == ns.themeRuleYield) then return key, i end
end
SOURCE.place = function(state)
    local db = ns.db
    if not (db.themeByPlace and ns.PlaceNow) then return nil end
    local place = ns.PlaceNow(state.instance, state.resting)
    local want = type(db.placeThemes) == "table" and db.placeThemes[place] or nil
    if Wearable(want, state) then return want, place end
end
SOURCE.char = function()
    if ns.CharTheme and ns:CharTheme() then return OwnTheme(), true end
end
SOURCE.own = function() return OwnTheme(), true end

-- Does a source higher in the list hold now? Returns its name (the switching systems wait for it).
function ns:ThemeOutranked(source, state)
    if type(ns.db) ~= "table" then return nil end
    state = state or ns:ThemeReasonFacts()
    for _, name in ipairs(ns.THEME_SOURCES) do
        if name == source then return nil end
        local ok, key = pcall(SOURCE[name], state)
        if ok and key then return name end
    end
    return nil
end

-- What a system notes where it puts a theme on: its source and a detail (rule: its place in the list;
-- place: which place; season: the holiday theme; own: "week" or "back"). nil: forget the note.
function ns:NoteThemeSource(source, detail)
    if not (source and ns.db) then ns.themeSource = nil; return end
    ns.themeSource = { source = source, key = ns.db.theme, detail = detail }
end

-- Is a note still true? Its theme is worn, and its system still has it on.
local function Believe(rec, key)
    local db = ns.db
    if type(rec) ~= "table" or rec.key ~= key then return false end
    local t = ns.themes[key or ""]
    if rec.source == "season" then return t and t.season and true or false end
    if rec.source == "rule" then return db.themeRuleWorn == key and rec.detail == ns.themeRuleIndex end
    if rec.source == "place" then return db.themeByPlace and true or false end
    if rec.source == "char" then return (ns.CharTheme and ns:CharTheme()) and true or false end
    return rec.source == "own"
end

-- The words for a source.
local function Words(source, key, detail, state)
    if source == "season" then
        local t = ns.themes[key or ""]
        if t and t.yearSeason then return format(ns:Tr("Season: %s"), ns:ThemeName(key, "short")) end     -- (15.0)
        return format(ns:Tr("Holiday: %s"), ns:ThemeName(key, "short"))
    elseif source == "rule" then
        local list = ns.ThemeRuleList and ns:ThemeRuleList() or {}
        local i = tonumber(detail)
        local rule = i and list[i]
        if not rule then return ns:Tr("A theme rule") end
        local text = ns:ThemeRuleText(rule, state)
        if rule.when == "daily" and ns.db.themeDayMood and ns.db.themeDayMood ~= "any" then text = text .. " (" .. ns:Tr(ns.db.themeDayMood) .. ")" end
        return format(ns:Tr("Theme rule %d: %s"), i, text)
    elseif source == "place" then
        return format(ns:Tr("Theme by place: %s"), ns:Tr(PLACE_WORDS[detail] or "everywhere else"))
    elseif source == "char" then
        return ns:Tr("This character's own theme")
    elseif detail == "week" then
        return ns:Tr("Your choice: the theme of the week")
    end
    return ns:Tr("Your choice")
end

-- Which source has the theme on now, worked out from the state when no note is believed.
local function Derive(key, state)
    local db = ns.db
    local t = ns.themes[key or ""]
    if t and t.season then
        local want = SOURCE.season(state)
        if want == key or db.themeBeforeSeason then return "season", key end
    end
    if db.themeRuleWorn and db.themeRuleWorn == key then
        local i = ns.themeRuleIndex
        if not i then local _; _, i = SOURCE.rule(state) end
        return "rule", i
    end
    if db.themeByPlace then
        local want, place = SOURCE.place(state)
        if want == key and key ~= db.themeHome then return "place", place end
    end
    if ns.CharTheme and ns:CharTheme() and ns:CharTheme()[1] == key then return "char", true end
    return "own", nil
end

-- The one answer. Returns a table:
--   source ("season", "rule", "place", "char" or "own"), theme (its key), text (the reason in a few words),
--   line ("Wearing <theme> because: <reason>"), next = { source, theme, text } or nil (what takes over when
--   this ends), setting (the settings section of the source, or nil), stop (true when "Stop this" can end it),
--   notes = { lines } (a rule waiting, a window's own theme, the accent from gear or mount, a switch waiting for a fight).
function ns:ThemeReason(state)
    local db = ns.db
    if type(db) ~= "table" then return nil end
    state = state or ns:ThemeReasonFacts()
    local key = db.theme or "SMOKE"
    local source, detail
    local rec = ns.themeSource
    if Believe(rec, key) then source, detail = rec.source, rec.detail
    else source, detail = Derive(key, state) end
    if source == "own" and ns.CharTheme and ns:CharTheme() then source, detail = "char", true end   -- (with a theme of its own, a pick is this character's)
    if source == "own" and detail == nil and rec and rec.key == key and rec.source == "own" then detail = rec.detail end
    local r = { source = source, theme = key, detail = detail, notes = {} }
    r.text = Words(source, key, detail, state)
    r.line = format(ns:Tr("Wearing %s because: %s"), ns:ThemeName(key, "short"), r.text)
    r.setting = SETTING[source]
    r.stop = (source == "season" or source == "rule" or source == "char") or nil
    -- what takes over when this ends: the first source below it that holds
    local below = false
    if source == "rule" and tonumber(detail) then
        local ok, want, d = pcall(SOURCE.rule, state, tonumber(detail))
        if ok and want and ns.themes[want] then
            r.next = { source = "rule", theme = want, text = Words("rule", want, d, state), same = (want == key) or nil }
        end
    end
    for _, name in ipairs(ns.THEME_SOURCES) do
        if r.next then break end
        if below then
            local ok, want, d = pcall(SOURCE[name], state)
            if ok and want and ns.themes[want] then
                r.next = { source = name, theme = want, text = Words(name, want, d, state), same = (want == key) or nil }
                break
            end
        end
        if name == source then below = true end
    end
    if source == "own" or source == "char" then r.next = nil end
    -- the rest of the picture
    if (source == "own" or source == "char") and ns.themeRuleYield and db.themeRules then
        local i = tonumber(tostring(ns.themeRuleYield):match("^(%d+):"))
        if i then r.notes[#r.notes + 1] = format(ns:Tr("Theme rule %d holds, but waits: it returns the next time it starts."), i) end
    end
    if ns.themeRulePending or ns.placePending then r.notes[#r.notes + 1] = ns:Tr("A switch waits for the fight to end.") end
    if SOURCE.lock(state) then                                   -- (14.0) Theme lock in raids
        r.locked = true
        table.insert(r.notes, 1, ns:Tr("Theme lock in raids: nothing changes the theme by itself until you leave this raid."))
    end
    if type(db.windowThemes) == "table" and ns.WINDOW_THEME_ORDER then
        for _, slot in ipairs(ns.WINDOW_THEME_ORDER) do
            local k = db.windowThemes[slot]
            local def = ns.WINDOW_THEME_SLOTS and ns.WINDOW_THEME_SLOTS[slot]
            if type(k) == "string" and ns.themes[k] and def then
                r.notes[#r.notes + 1] = format(ns:Tr("%s: %s, lent to that window (/fgui windowtheme)."), ns:Tr(def.label), ns:ThemeName(k, "plain"))
            end
        end
    end
    if db.accentFrom == "gear" then r.notes[#r.notes + 1] = ns:Tr("The accent comes from your best gear.")
    elseif db.accentFrom == "mount" then r.notes[#r.notes + 1] = ns:Tr("The accent comes from your mount's color.") end
    return r
end

-- "When that ends: <theme> (<why>)", or nil.
function ns:ThemeReasonNext(r)
    r = r or ns:ThemeReason()
    local n = r and r.next
    if not n then return nil end
    if n.same then return format(ns:Tr("When that ends: the same theme stays (%s)."), n.text) end
    return format(ns:Tr("When that ends: %s (%s)."), ns:ThemeName(n.theme, "plain"), n.text)
end

-- The reason's lines on a tooltip (the picker's preview and its tile of the theme in use).
function ns:ThemeReasonTip(tip, r)
    r = r or ns:ThemeReason()
    if not (r and tip and tip.AddLine) then return false end
    tip:AddLine(r.line, 1, 1, 1, true)
    local nextLine = ns:ThemeReasonNext(r)
    if nextLine then tip:AddLine(nextLine, 0.6, 0.6, 0.6, true) end
    for _, line in ipairs(r.notes) do tip:AddLine(line, 0.6, 0.6, 0.6, true) end
    return true
end

-- "Stop this": the holiday themes off, the rule put aside until it starts again, or the character's own
-- theme off (the profile's again). Returns true when something was stopped.
function ns:ThemeReasonStop()
    local r = ns:ThemeReason()
    if not (r and r.stop) then return false end
    if ns.Yes(InCombatLockdown and InCombatLockdown()) then ns:Print("Not during a fight."); return false end
    if r.source == "season" then
        local t = ns.themes[r.theme or ""]
        if t and t.yearSeason then ns.db.yearSeasonThemes = false else ns.db.seasonalThemes = false end    -- (15.0: the one that put it on)
        ns:NoteThemeSource(nil)
        ns:ApplySeasonalThemes()
        if ns.ApplyThemeRules then ns:ApplyThemeRules() end              -- (the rules and the place may choose again)
        if ns.db.themeByPlace and ns.ApplyPlaceTheme then ns:ApplyPlaceTheme() end
        return true
    elseif r.source == "rule" then
        return ns.ThemeRulePause and ns:ThemeRulePause() or false
    elseif r.source == "char" then
        ns:ToggleCharTheme()
        return true
    end
    return false
end

-- /fgui theme why
function ns:ThemeWhyCommand()
    local r = ns:ThemeReason()
    if not r then return nil end
    ns:PrintRaw(r.line)
    local nextLine = ns:ThemeReasonNext(r)
    if nextLine then ns:PrintRaw("  " .. nextLine) end
    for _, line in ipairs(r.notes) do ns:PrintRaw("  " .. line) end
    return r
end
