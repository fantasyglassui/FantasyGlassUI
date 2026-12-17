local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- Screen reader mode (15.0, idea 141): with screenReader on, the add-on's windows are read aloud
-- as the keys move through them. Opening one says its title and how many rows it has; each line or
-- button the keys reach is said with how it is set and where it is in the list. It switches on the
-- keyboard in the settings (keyNav) and in windows (windowKeys) and their speech, uses the game's
-- text to speech with the chosen voice and rate (ns:Speak), and never reads a long line in a fight.
------------------------------------------------------------------------------------------

-- The switches screen reader mode turns on with it.
ns.SCREEN_READER_KEYS = { keyNav = true, keyNavSay = true, windowKeys = true, windowKeysSay = true }
function ns.KeysOn(key, db)
    db = db or ns.db
    if type(db) ~= "table" then return false end
    if db[key] then return true end
    return db.screenReader == true and ns.SCREEN_READER_KEYS[key] == true
end

local function Clean(t)
    if Secret(t) or type(t) ~= "string" then return nil end
    t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|H.-|h(.-)|h", "%1")
    t = t:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
    return t ~= "" and t or nil
end
ns.ScreenReaderClean = Clean

-- What is said as a window opens. `unit`: "rows", "buttons" or "settings"; `fight`: only the title then.
function ns.ScreenReaderOpenLine(title, count, unit, fight)
    title = Clean(title) or ns:Tr("Window")
    if fight or type(count) ~= "number" or Secret(count) or count ~= count or math.abs(count) == math.huge then return title end
    count = math.max(0, math.floor(count))
    if count == 0 then return format(ns:Tr("%s, empty"), title) end
    if unit == "buttons" then
        return count == 1 and format(ns:Tr("%s, one button"), title) or format(ns:Tr("%s, %d buttons"), title, count)
    elseif unit == "settings" then
        return count == 1 and format(ns:Tr("%s, one setting"), title) or format(ns:Tr("%s, %d settings"), title, count)
    end
    return count == 1 and format(ns:Tr("%s, one row"), title) or format(ns:Tr("%s, %d rows"), title, count)
end

-- What is said for a line or button the keys reach: its name, how it is set, and where it is.
function ns.ScreenReaderLine(label, state, index, total)
    local text = ns.FocusSpeech and ns.FocusSpeech(Clean(label) or ns:Tr("Button"), Clean(state)) or (Clean(label) or "")
    if not Secret(index) and not Secret(total) and type(index) == "number" and type(total) == "number" and index == index and total == total and math.abs(index) < math.huge and total < math.huge and index == math.floor(index) and total == math.floor(total) and index >= 1 and index <= total then
        text = format(ns:Tr("%s, %d of %d"), text, index, total)
    end
    return text
end

-- How a control is set: its own word (suiNavState), on or off for a check box, or a list row's right side.
function ns.ScreenReaderState(b)
    if Secret(b) or type(b) ~= "table" then return nil end
    local own = Clean(rawget(b, "suiNavState"))
    if own then return own end
    if b.IsObjectType and b.GetChecked then
        local okT, isCheck = pcall(b.IsObjectType, b, "CheckButton")
        if okT and not Secret(isCheck) and isCheck == true then
            local ok, on = pcall(b.GetChecked, b)
            if ok and not Secret(on) then return ns:Tr(on and "on" or "off") end
        end
    end
    local line = rawget(b, "line")
    if not Secret(line) and type(line) == "table" and not rawget(line, "hasSecret") then
        local right = rawget(line, "right")
        if right == nil then right = rawget(line, 2) end
        return Clean(right)
    end
    return nil
end

-- Say one line: what was being said stops first. In a fight only short lines are said.
local function Fight()
    local R = ns.nextRuntime
    if R and R.inCombat then return R.inCombat() end
    if type(InCombatLockdown) ~= "function" then return false end
    local ok, v = pcall(InCombatLockdown)
    return not ok or Secret(v) or v ~= false
end
ns.SCREEN_READER_SHORT = 60
function ns.ScreenReaderSpeak(text)
    if not (ns.db and ns.db.screenReader) or type(text) ~= "string" or Secret(text) or text == "" then return false end
    if Fight() and #text > ns.SCREEN_READER_SHORT then return false end
    if ns.StopReading then pcall(ns.StopReading, ns) end
    ns.screenReaderSaid = text
    return ns.Speak and ns:Speak(text) or false
end
-- A control the keys reached in a window with its own keys (the planner): said with its state.
function ns.ScreenReaderSay(b, index, total)
    if not (ns.db and ns.db.screenReader) then return nil end
    local label = ns.WindowKeysLabel and ns.WindowKeysLabel(b) or nil
    local text = ns.ScreenReaderLine(label, ns.ScreenReaderState(b), index, total)
    ns.ScreenReaderSpeak(text)
    return text
end

-- A window has opened -------------------------------------------------------------------------
ns.SCREEN_READER_NAMES = { FantasyGlassUIConfig = "Fantasy Glass UI settings", FantasyGlassUIPlanner = "Route planner",
                           FantasyGlassUIGold = "Ways to make gold", FantasyGlassUIQuickSetup = "Welcome to Fantasy Glass UI" }     -- (15.5: the quick setup)
local function TitleOf(f)
    local title = rawget(f, "titleText")
    if Clean(title) then return title end
    local name = ns.SafeName and ns.SafeName(f)
    if type(name) == "string" and ns.SCREEN_READER_NAMES[name] then return ns:Tr(ns.SCREEN_READER_NAMES[name]) end
    local fs = rawget(f, "title")
    if not Secret(fs) and type(fs) == "table" and fs.GetText then
        local ok, t = pcall(fs.GetText, fs)
        if ok then return Clean(t) end
    end
    return nil
end
-- What a window says as it opens. Returns the line (also for the tests).
function ns.ScreenReaderOpened(f)
    if not (ns.db and ns.db.screenReader) or Secret(f) or type(f) ~= "table" then return nil end
    local name = ns.SafeName and ns.SafeName(f)
    local count, unit
    local lines = rawget(f, "lines")
    if name == "FantasyGlassUIConfig" then
        local page = ns.optUI and ns.optUI.sections
        local keys = type(page) == "table" and rawget(page, "shownKeys")
        if type(keys) == "table" then count, unit = #keys, "settings" end
    elseif type(lines) == "table" and rawget(f, "SetLines") then           -- (a list window)
        count, unit = lines.suiEmpty and 0 or #lines, "rows"
    elseif not Fight() and ns.WindowKeysButtons then
        local ok, list = pcall(ns.WindowKeysButtons, f)
        if ok and type(list) == "table" then count, unit = #list, "buttons" end
    end
    local text = ns.ScreenReaderOpenLine(TitleOf(f), count, unit, Fight())
    ns.ScreenReaderSpeak(text)
    return text
end

-- The add-on's windows that are not made by its list or window makers: hooked once, out of a fight.
-- The gold window takes the window keys too; the settings and the planner have their own keys.
ns.SCREEN_READER_WINDOWS = { FantasyGlassUIConfig = "hook", FantasyGlassUIPlanner = "hook", FantasyGlassUIGold = "keys",
                              FantasyGlassUIQuickSetup = "keys" }      -- (15.5) the quick setup's answers reached and said by the keys too
local hooked = setmetatable({}, { __mode = "k" })
function ns.ScreenReaderWatch()
    if not (ns.db and ns.db.screenReader) or Fight() then return 0 end
    local n = 0
    for name, how in pairs(ns.SCREEN_READER_WINDOWS) do
        local f = _G[name]
        if not Secret(f) and type(f) == "table" and not hooked[f] and f.HookScript then
            if how == "keys" and ns.RegisterOwnedKeyWindow then
                hooked[f] = ns.RegisterOwnedKeyWindow(f) and true or nil      -- (its OnShow says the title through the window keys' hook)
            else
                local ok, accepted = pcall(f.HookScript, f, "OnShow", function(self)
                    ns:After(0.2, function() pcall(ns.ScreenReaderOpened, self) end)   -- (after the window has drawn its lines)
                end)
                hooked[f] = ok and not Secret(accepted) and accepted ~= false or nil
            end
            if hooked[f] then n = n + 1 end
        end
    end
    return n
end
local start = CreateFrame("Frame")
start:RegisterEvent("PLAYER_LOGIN")
start:SetScript("OnEvent", function()
    ns:Every(1, "Screen reader", function() if ns.db and ns.db.screenReader then ns.ScreenReaderWatch() end end)
end)
