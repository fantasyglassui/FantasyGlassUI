local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- Accessibility, onboarding and help (15.5, ideas 161 to 179): every guide's steps said aloud, sound cues
-- for the guide (done, changed, wrong way), a glossary of the game's words, a "?" on the add-on's windows,
-- tutorial quests for the main tools, the change log by area, a troubleshooting guide, and a colour vision
-- check of every theme. Speech is the game's own text to speech, through ns:Speak (Alerts.lua).
------------------------------------------------------------------------------------------
local function On(key) return type(ns.db) == "table" and ns.db[key] == true end
local function Now() return GetTime and GetTime() or 0 end
local function Fight()
    local R = ns.nextRuntime
    if R and R.inCombat then return R.inCombat() end
    if type(InCombatLockdown) ~= "function" then return false end
    local ok, v = pcall(InCombatLockdown)
    return not ok or Secret(v) or v ~= false
end
local function Plain(text)
    if type(text) ~= "string" or Secret(text) then return nil end
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|H.-|h(.-)|h", "%1"):gsub("|n", " ")
    text = text:gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")
    return text ~= "" and text or nil
end
local function Lower(s) return (tostring(s or ""):gsub("[A-Z]", function(c) return string.char(c:byte() + 32) end)) end
local function Trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
-- Type a /fgui command for the player (a "Show me" or a click on a line). Not in a fight.
local function Run(cmd)
    if type(cmd) ~= "string" or Fight() then return false end
    local run = SlashCmdList and SlashCmdList.FANTASYGLASSUI
    if type(run) ~= "function" then return false end
    return (pcall(run, (cmd:gsub("^/fgui%s*", ""))))
end
ns.HelpRunCommand = Run

------------------------------------------------------------------------------------------
-- (15.5, idea 161) Guide steps said aloud (guideVoice): each new step of any guide, the planner's route or a
-- written one, with the planner's folder loaded or not. Not the step a login finds you on, and not in a zone
-- where you stopped the route being read. The planner says its own steps while reading aloud is on: then
-- this stays quiet, so a step is never said twice.
------------------------------------------------------------------------------------------
function ns.GuideVoiceLine(step, resumed)
    if resumed or type(step) ~= "table" or type(ns.GuideStepBase) ~= "function" then return nil end
    local ok, text = pcall(ns.GuideStepBase, step)
    if not ok then return nil end
    return Plain(text)
end
local function PlannerSays()
    return type(ns.PlannerKeyFrames) == "function" and On("readDialog") and ns.db.plannerSpeak ~= false
end
if ns.GuideRegisterAdvance then
    ns.GuideRegisterAdvance("guideVoice155", function(_, _, step, _, _, resumed)
        if not On("guideVoice") or PlannerSays() then return end
        if ns.PlannerRoute2Muted and ns.PlannerRoute2Muted() then return end
        local text = ns.GuideVoiceLine(step, resumed)
        if text then ns.guideVoiceSaid = text; ns:Speak(text) end
    end)
end

------------------------------------------------------------------------------------------
-- (15.5, idea 167) Sound cues for the guide (guideCues): a step done, the step changed without being done (a
-- skip or a new plan), and the wrong way (the waypoint more than WRONG_WAY_YARDS further than you had come,
-- at most once every WRONG_WAY_GAP seconds). Each in your theme family's own sound, and a caption with
-- captions on. With cues on, the guide's usual single chime gives way to them (Guide.lua).
------------------------------------------------------------------------------------------
ns.GUIDE_CUE_FILES = { done = "chime", changed = "click", wrong = "warn" }
ns.GUIDE_CUE_WORDS = { done = "Step done", changed = "Step changed", wrong = "Wrong way" }
ns.WRONG_WAY_YARDS, ns.WRONG_WAY_GAP, ns.WRONG_WAY_JUMP = 40, 20, 200
function ns.GuideCueFile(kind, style)
    local name = ns.GUIDE_CUE_FILES[kind]
    if not name then return nil end
    local family = (style == "GLASS" or style == "CELESTIAL" or style == "FANTASY") and Lower(style) or "glass"
    return (type(ns.MEDIA) == "string" and ns.MEDIA or "") .. "sounds\\" .. family .. "_" .. name .. ".ogg"
end
local cueAt = {}
function ns.PlayGuideCue(kind, force)
    local file = ns.GuideCueFile(kind, ns.style)
    if not file or not (force or On("guideCues")) then return false end
    local t = Now()
    if not force and cueAt[kind] and t - cueAt[kind] < 1 then return false end
    cueAt[kind] = t
    if ns.Caption then pcall(ns.Caption, ns, "alert", ns:Tr(ns.GUIDE_CUE_WORDS[kind])) end
    if type(PlaySoundFile) ~= "function" then return false end
    local ok, played = pcall(PlaySoundFile, file, "Master")
    return ok and played ~= false
end
if ns.GuideRegisterAdvance then
    ns.GuideRegisterAdvance("guideCues155", function(_, _, _, _, moved, resumed)
        if not On("guideCues") or resumed then return end
        ns.PlayGuideCue(moved and "done" or "changed")
    end)
end
-- One look at the distance to the waypoint. `st` keeps the nearest you have come (best), the last distance
-- and when the cue last played. A jump (a hearthstone, a portal) starts afresh. True: the wrong way.
function ns.WrongWayStep(st, distance, now)
    if type(st) ~= "table" or type(distance) ~= "number" or Secret(distance) or distance ~= distance or type(now) ~= "number" then return false end
    local last = st.last
    st.last = distance
    if not st.best or (last and math.abs(distance - last) > ns.WRONG_WAY_JUMP) or distance < st.best then st.best = distance; return false end
    if distance - st.best < ns.WRONG_WAY_YARDS then return false end
    st.best = distance                                         -- (heard once: armed again from here)
    if st.at and now - st.at < ns.WRONG_WAY_GAP then return false end
    st.at = now
    return true
end
-- From the waypoint arrow (MapExtras.lua), each time it is drawn and you have not arrived.
function ns.GuideWrongWayTick(w, distance, now)
    if not On("guideCues") or type(w) ~= "table" then return false end
    if type(UnitOnTaxi) == "function" then
        local ok, taxi = pcall(UnitOnTaxi, "player")
        if ok and not Secret(taxi) and taxi == true then w.wrongWay = nil; return false end
    end
    w.wrongWay = type(w.wrongWay) == "table" and w.wrongWay or {}
    if ns.WrongWayStep(w.wrongWay, distance, now or Now()) then return ns.PlayGuideCue("wrong") or true end
    return false
end

------------------------------------------------------------------------------------------
-- (15.5, idea 170) The glossary: the game's words in plain language. /fgui glossary [word].
------------------------------------------------------------------------------------------
ns.GLOSSARY = {
    { "Add", "An extra monster that joins a fight, often called in by a boss." },
    { "Aggro", "A monster's attention. The one with aggro is the one it hits." },
    { "Alt", "Another character of yours, besides your main." },
    { "AoE", "Area of effect: a spell that hits everything in an area." },
    { "Bind on Pickup", "An item that becomes yours alone as soon as you loot it. It cannot be traded or sold on the auction house." },
    { "Bind on Equip", "An item that can be traded until someone wears it. Then it is theirs alone." },
    { "Buff", "A good effect on a character, such as more stamina. It shows as an icon by the frame." },
    { "Cooldown", "The time before an ability can be used again." },
    { "Crowd control", "Stopping a monster for a while: putting it to sleep, freezing it or making it flee." },
    { "Debuff", "A bad effect on a character, such as a poison or a curse." },
    { "DPS", "Damage per second. Also the role of the players whose job is to do damage." },
    { "Dungeon", "A place for a group of five, with its own monsters and bosses, apart from the world." },
    { "Elite", "A monster much stronger than others of its level, with a gold dragon round its portrait. Best fought in a group." },
    { "Hearthstone", "A stone in your bags that takes you to the inn you chose, once an hour." },
    { "Instance", "A copy of a dungeon or raid made just for your group." },
    { "Kite", "To keep a monster chasing you while you hurt it from a distance." },
    { "Lockout", "A raid or dungeon you have already done this week. It resets on a set day." },
    { "Mana", "What spells cost for casters. It comes back slowly, faster when you rest or drink." },
    { "Mob", "Any monster in the game." },
    { "Need and Greed", "Rolling for loot: Need if you will use it, Greed if you want it to sell, Pass if not." },
    { "Off-tank", "A second tank who takes adds or swaps with the main tank." },
    { "Proc", "A chance effect that happens by itself, such as an extra attack." },
    { "Pull", "Starting a fight with a monster or a group of them." },
    { "Raid", "A big group of up to forty players, for the hardest bosses." },
    { "Rested", "Experience you earn faster after logging out in an inn or a city." },
    { "Respawn", "A monster coming back to life a while after it was killed." },
    { "Spec", "Your choice of talents: how your class plays." },
    { "Tank", "The player whose job is to hold the monsters' attention and take the hits." },
    { "Healer", "The player whose job is to keep the group alive." },
    { "Threat", "How much a monster wants to attack you. The tank should have the most." },
    { "Trash", "The ordinary monsters between bosses in a dungeon or raid." },
    { "Wipe", "When the whole group dies in a fight. Run back and try again." },
    { "Quest giver", "A character with a yellow ! over their head has a quest for you; a yellow ? wants one back." },
    { "Flight master", "A character who flies you between places you have already visited." },
    { "Profession", "A trade you learn, such as mining or tailoring, to gather or make things." },
    { "Reputation", "How much a group of people in the game likes you. More brings better rewards." },
}
-- The entries whose word or meaning holds `word` (all of them for none), the matches on the word first.
function ns.GlossaryFind(word)
    word = Lower(Trim(word))
    local first, later = {}, {}
    for _, e in ipairs(ns.GLOSSARY) do
        local w, m = Lower(ns:Tr(e[1])), Lower(ns:Tr(e[2]))
        if word == "" or w:find(word, 1, true) then first[#first + 1] = e
        elseif m:find(word, 1, true) or Lower(e[1]):find(word, 1, true) then later[#later + 1] = e end
    end
    if word == "" then table.sort(first, function(a, b) return Lower(ns:Tr(a[1])) < Lower(ns:Tr(b[1])) end) end
    for _, e in ipairs(later) do first[#first + 1] = e end
    return first
end
function ns:ShowGlossary(word)
    local found = ns.GlossaryFind(word)
    local lines = {}
    for _, e in ipairs(found) do
        local w, m = ns:Tr(e[1]), ns:Tr(e[2])
        lines[#lines + 1] = { left = ns:AccentHex() .. w .. "|r  " .. m, wrap = true, tip = { w, m },
            click = function() if ns.Speak then ns:Speak(w .. ". " .. m) end end }
    end
    if #lines == 0 then lines[1] = { left = format(ns:Tr("No word in the glossary matches \"%s\"."), Trim(word)), tone = "dim" } end
    return ns:ShowList("Glossary", "Glossary", lines, "The game's words in plain language. Click one to hear it. /fgui glossary <word> looks one up.", 520, 420)
end

------------------------------------------------------------------------------------------
-- (15.5, idea 171) A "?" on the add-on's windows: what this window is for, its keys, and where to go next.
-- ns.WINDOW_HELP holds the words for a window by its list key or frame name; any other list window
-- explains itself from its title and its note.
------------------------------------------------------------------------------------------
ns.WINDOW_HELP = {
    FantasyGlassUIConfig = "Every setting, in categories down the left. Type a word in the search at the top to find one. Simple or All at the top shows the everyday settings or every one. Right-click a setting to keep its explanation open.",
    FantasyGlassUIAlts = "All your characters, with their level, gold and when you last played them. Right-click a line twice to forget a character.",
    Help = "Every command, in groups. Type a word after /fgui help to keep the ones that mention it. Click a command to put it in the chat box.",
    SettingGoals = "Change several settings at once for one goal. Point at a goal to see what it changes; Back puts every one as it was.",
    Glossary = "The game's words, each explained in plain language. Click one to hear it read aloud.",
    TutorialQuests = "Small tasks that show you the add-on's main tools. Each ticks itself off when you do it. Click one to be shown.",
    ChangeLogAreas = "Every change, sorted by the part of the add-on it is about. Click an area to see only its changes.",
    Troubleshoot = "Common problems and what to do. Click a problem to see its steps; a line with a command runs it.",
    ColorCheck = "How each theme looks to players with red-green or blue-yellow color vision: whether the accent still stands out from the panel and the words still read. Click a theme to put it on.",
    ColorVisions = "Good, caution and bad in the usual colors and in each color vision mode. Click a mode to use it.",
}
function ns.WindowHelpLines(key, title, note)
    local lines = {}
    title = Plain(title)
    if title then lines[#lines + 1] = { left = ns:AccentHex() .. title .. "|r" } end
    local own = ns.WINDOW_HELP[key]
    if own then lines[#lines + 1] = { left = ns:Tr(own), wrap = true }
    else lines[#lines + 1] = { left = ns:Tr("A list from Fantasy Glass UI. Point at a line to read more about it; a line in the accent color does something when clicked."), wrap = true } end
    note = Plain(note)
    if note then lines[#lines + 1] = { left = note, wrap = true, tone = "dim" } end
    lines[#lines + 1] = { left = ns:Tr("Drag the title to move the window. Esc closes it."), wrap = true, tone = "dim" }
    lines[#lines + 1] = { left = ns:Tr("With the keyboard in windows on (Accessibility), Tab moves through it and Enter clicks."), wrap = true, tone = "dim" }
    lines[#lines + 1] = { left = ns:Tr("Words you may not know: the glossary"), action = true, click = function() ns:ShowGlossary() end }
    lines[#lines + 1] = { left = ns:Tr("Something not working? Troubleshooting"), action = true, click = function() ns:ShowTroubleshoot() end }
    lines[#lines + 1] = { left = ns:Tr("Every command"), action = true, click = function() if ns.ShowHelp then ns:ShowHelp() end end }
    return lines
end
function ns:ShowWindowHelp(key, title, note)
    if not Plain(title) and ns.SCREEN_READER_NAMES and ns.SCREEN_READER_NAMES[key] then title = ns:Tr(ns.SCREEN_READER_NAMES[key]) end
    local w = ns:ShowList("WindowHelp", "About this window", ns.WindowHelpLines(key, title, note), nil, 420, 300)
    if ns.ScreenReaderSpeak and title then
        local own = ns.WINDOW_HELP[key]
        ns.ScreenReaderSpeak((Plain(title) or "") .. ". " .. ns:Tr(own or "A list from Fantasy Glass UI."))
    end
    return w
end
-- A "?" button left of `anchor` (the window's X) on `frame`. Returns it.
local function TextOf(fs)
    if Secret(fs) or type(fs) ~= "table" or type(fs.GetText) ~= "function" then return nil end
    local ok, t = pcall(fs.GetText, fs)
    return (ok and not Secret(t) and type(t) == "string") and t or nil
end
function ns.AddWindowHelp(frame, key, anchor, w, h)
    if type(frame) ~= "table" or key == "WindowHelp" or not ns.CreateButton then return nil end
    local b = ns:CreateButton(frame, "?", w or 22, h or 20, function()
        local title = rawget(frame, "titleText") or TextOf(rawget(frame, "title"))
        ns:ShowWindowHelp(key, title, TextOf(rawget(frame, "note")))
    end)
    b.suiNavLabel = ns:Tr("Help")
    b.suiWindowHelp = key
    if anchor then b:SetPoint("RIGHT", anchor, "LEFT", -4, 0) else b:SetPoint("TOPRIGHT", -8, -8) end
    if ns.ButtonTip then ns:ButtonTip(b, "What this window is for, and its keys.") end
    return b
end

------------------------------------------------------------------------------------------
-- (15.5, idea 172) Tutorial quests: small tasks that show the main tools, each ticked off when you really do
-- it (a window of ours seen open, or one of our commands used). /fgui tutorial; kept per account in
-- ns.root.tutorialQuests = { started, done = { [key] = true } }.
------------------------------------------------------------------------------------------
ns.TUTORIAL_QUESTS = {
    { key = "settings", title = "Open the settings", text = "Type /fgui, or click the minimap button.", cmd = "", frames = { "FantasyGlassUIConfig" } },
    { key = "help", title = "Ask a window for help", text = "Press the ? at the top of one of the add-on's windows.", hook = "ShowWindowHelp" },
    { key = "bags", title = "Open your bags", text = "Press B: one bag window that sorts, searches and marks what is new.", frames = { "FantasyGlassUIBags" } },
    { key = "move", title = "Move a panel", text = "Type /fgui move, drag a panel where you like it, then /fgui move again to lock them.", cmd = "move", hook = "ToggleMove" },
    { key = "goals", title = "Change settings by goal", text = "Type /fgui want: less clutter, more information or a calmer screen in one click.", cmd = "want", hook = "ShowSettingGoals" },
    { key = "ask", title = "Ask the way", text = "Type /fgui ask where is the nearest innkeeper.", cmd = "ask where is the nearest innkeeper", hook = "AskPlace" },
    { key = "plan", title = "Plan your route", text = "Type /fgui plan: the route planner plans your levelling around your character.", cmd = "plan", frames = { "FantasyGlassUIPlanner" } },
    { key = "alts", title = "See your characters", text = "Type /fgui alts: every character with their level and gold.", cmd = "alts", frames = { "FantasyGlassUIAlts" } },
    { key = "glossary", title = "Look up a word", text = "Type /fgui glossary: the game's words in plain language.", cmd = "glossary", hook = "ShowGlossary" },
    { key = "commands", title = "Find a command", text = "Type /fgui help: every command, in a window you can search.", cmd = "help", hook = "ShowHelp" },
}
function ns.TutorialState(root, make)
    if type(root) ~= "table" then return nil end
    local st = root.tutorialQuests
    if type(st) ~= "table" then
        if not make then return nil end
        st = {}
        root.tutorialQuests = st
    end
    if type(st.done) ~= "table" then st.done = {} end
    return st
end
-- Tick one off. True when it was not done before.
function ns.TutorialMark(st, key)
    if type(st) ~= "table" or type(st.done) ~= "table" or st.done[key] then return false end
    for _, q in ipairs(ns.TUTORIAL_QUESTS) do
        if q.key == key then st.done[key] = true; return true end
    end
    return false
end
function ns.TutorialCount(st)
    local done = 0
    for _, q in ipairs(ns.TUTORIAL_QUESTS) do if type(st) == "table" and type(st.done) == "table" and st.done[q.key] then done = done + 1 end end
    return done, #ns.TUTORIAL_QUESTS
end
local tutorialHooked = {}
local function TutorialDone(key)
    local st = ns.TutorialState(ns.root)
    if not (st and st.started) or not ns.TutorialMark(st, key) then return end
    local done, total = ns.TutorialCount(st)
    local title = key
    for _, q in ipairs(ns.TUTORIAL_QUESTS) do if q.key == key then title = ns:Tr(q.title) end end
    ns:Print("Tutorial quest done: %s (%d of %d).", title, done, total)
    if type(PlaySoundFile) == "function" then pcall(PlaySoundFile, ns.GuideCueFile("done", ns.style), "Master") end
    if done >= total then st.finished = true; ns:Print("Every tutorial quest is done. Well played!") end
    local w = _G.FantasyGlassUIListTutorialQuests
    if not Secret(w) and type(w) == "table" and w.IsShown and w:IsShown() then pcall(ns.ShowTutorial, ns) end
end
ns.TutorialDone = TutorialDone
-- Watch for the tasks not done yet: the windows that are open, and the hooks (made once).
function ns.TutorialWatch()
    local st = ns.TutorialState(ns.root)
    if not (st and st.started) or st.finished then return end
    for _, q in ipairs(ns.TUTORIAL_QUESTS) do
        if not st.done[q.key] then
            for _, name in ipairs(q.frames or {}) do
                local f = _G[name]
                if not Secret(f) and type(f) == "table" and f.IsShown then
                    local ok, shown = pcall(f.IsShown, f)
                    if ok and not Secret(shown) and shown == true then TutorialDone(q.key) end
                end
            end
            local fn = q.hook
            if fn and not tutorialHooked[fn] and type(ns[fn]) == "function" and ns.SecureHook then
                tutorialHooked[fn] = ns:SecureHook("Tutorial quests", ns, fn, function() TutorialDone(q.key) end)
            end
        end
    end
end
function ns:ShowTutorial()
    local st = ns.TutorialState(ns.root, true)
    if not st then return nil end
    st.started = true
    ns.TutorialWatch()
    local tick = "|TInterface\\RaidFrame\\ReadyCheck-Ready:0|t"
    if ns.GemTick then local ok, t = pcall(ns.GemTick, tick); if ok and type(t) == "string" then tick = t end end
    local lines = {}
    for _, q in ipairs(ns.TUTORIAL_QUESTS) do
        local done = st.done[q.key]
        lines[#lines + 1] = { left = (done and (tick .. " ") or "    ") .. ns:Tr(q.title), tone = done and "dim" or nil, action = not done and q.cmd ~= nil,
            right = done and ns:Tr("done") or (q.cmd and ns:Tr("Show me") or ""), tip = { ns:Tr(q.title), ns:Tr(q.text) },
            click = (not done and q.cmd) and function() Run(q.cmd) end or nil }
    end
    local done, total = ns.TutorialCount(st)
    lines[#lines + 1] = { left = ns:Tr("Start again"), action = true, click = function() st.done, st.finished = {}, nil; ns:ShowTutorial() end }
    local w = ns:ShowList("TutorialQuests", "Tutorial quests", lines, format(ns:Tr("%d of %d done. Each ticks itself off when you do it; point at one for how."), done, total), 420, 360)
    return w, done, total
end
function ns:TutorialCommand(text)
    local w = Lower(Trim(text)):match("^(%S*)")
    local st = ns.TutorialState(ns.root, true)
    if w == "stop" and st then st.started = nil; ns:Print("The tutorial quests are put away. /fgui tutorial brings them back."); return end
    if w == "reset" and st then st.done, st.finished = {}, nil end
    return ns:ShowTutorial()
end
do
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:SetScript("OnEvent", ns:Guard("Tutorial quests", function(self)
        self:UnregisterEvent("PLAYER_ENTERING_WORLD")
        if ns.Every then ns:Every(2, "Tutorial quests", function() if not Fight() then ns.TutorialWatch() end end) end
    end))
end

------------------------------------------------------------------------------------------
-- (15.5, idea 176) The change log by area: every release's lines sorted by the part of the add-on they are
-- about, from the words in them. /fgui changes [area]. A line about two parts is under both.
------------------------------------------------------------------------------------------
ns.CHANGE_AREAS = {
    { id = "route", label = "Levelling and the route", words = { "route", "guide", "quest", "level", "planner", "flight", "hearth", "waypoint", "arrow", "zone" } },
    { id = "dungeons", label = "Dungeons and raids", words = { "dungeon", "raid", "boss", "lockout", "pull", "master loot" } },
    { id = "gold", label = "Gold and professions", words = { "gold", "auction", "profession", "craft", "recipe", "vendor", "price", "market", "sell" } },
    { id = "bags", label = "Bags, mail and characters", words = { "bag", "bank", "mail", "alt", "character", "items" } },
    { id = "fights", label = "Fights and frames", words = { "frame", "action bar", "nameplate", "cast", "cooldown", "aura", "buff", "health", "fight", "combat", "threat", "damage", "heal" } },
    { id = "groups", label = "Groups, chat and PvP", words = { "group", "party", "guild", "chat", "whisper", "bubble", "friend", "battleground", "honour", "honor", "pvp", "arena" } },
    { id = "look", label = "Look and themes", words = { "theme", "starcut", "look", "accent", "lettering", "font", "minimap", "glass", "fantasy", "celestial" } },
    { id = "access", label = "Accessibility", words = { "aloud", "speech", "screen reader", "contrast", "color-blind", "color vision", "caption", "motion", "flash", "larger text", "keyboard", "dyslexi", "accessib" } },
    { id = "fixes", label = "Fixes", words = { "fix", "no longer", "lua error", "works again" } },
}
function ns.ChangeArea(id)
    id = Lower(Trim(id))
    if id == "" then return nil end
    for _, a in ipairs(ns.CHANGE_AREAS) do
        if a.id == id or Lower(a.label):sub(1, #id) == id then return a end
    end
    return nil
end
-- Is this change line about this area?
function ns.ChangeInArea(line, area)
    if type(line) ~= "string" or type(area) ~= "table" then return false end
    local l = Lower(line)
    for _, w in ipairs(area.words) do if l:find(w, 1, true) then return true end end
    return false
end
-- The releases with only the lines of that area (none: every line), and how many lines that is.
function ns.ChangesByArea(entries, area)
    local out, n = {}, 0
    for _, e in ipairs(type(entries) == "table" and entries or {}) do
        if type(e) == "table" and type(e[2]) == "table" then
            local keep = {}
            for _, line in ipairs(e[2]) do
                if not area or ns.ChangeInArea(line, area) then keep[#keep + 1] = line end
            end
            if #keep > 0 then out[#out + 1] = { e[1], keep }; n = n + #keep end
        end
    end
    return out, n
end
ns.CHANGE_LINES_MAX = 160
function ns:ShowChangesByArea(id)
    local area = ns.ChangeArea(id)
    local lines = {}
    lines[#lines + 1] = { left = (area and "" or ns:AccentHex()) .. ns:Tr("Every change") .. (area and "" or "|r"), action = area ~= nil,
        right = select(2, ns.ChangesByArea(ns.whatsNew)) .. "", click = function() ns:ShowChangesByArea() end }
    for _, a in ipairs(ns.CHANGE_AREAS) do
        local _, n = ns.ChangesByArea(ns.whatsNew, a)
        local mine = area == a
        lines[#lines + 1] = { left = (mine and ns:AccentHex() or "") .. ns:Tr(a.label) .. (mine and "|r" or ""), action = not mine,
            right = tostring(n), indent = 10, click = function() ns:ShowChangesByArea(a.id) end }
    end
    local list = ns.ChangesByArea(ns.whatsNew, area)
    local shown = 0
    for _, e in ipairs(list) do
        if shown >= ns.CHANGE_LINES_MAX then break end
        lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("Version") .. " " .. tostring(e[1]) .. "|r" }
        for _, line in ipairs(e[2]) do
            if shown >= ns.CHANGE_LINES_MAX then break end
            shown = shown + 1
            local text = ns:Tr(line)
            lines[#lines + 1] = { left = text, wrap = true, indent = 10, tip = { ns:Tr("Version") .. " " .. tostring(e[1]), text } }
        end
    end
    local title = area and (ns:Tr("Changes") .. ": " .. ns:Tr(area.label)) or ns:Tr("Changes by area")
    return ns:ShowList("ChangeLogAreas", title, lines, "Click an area to see only its changes. /fgui changes <area> too, such as /fgui changes gold.",
        560, 460, { rawTitle = true })
end

------------------------------------------------------------------------------------------
-- (15.5, idea 177) Troubleshooting: the common problems, each with its steps and the command that helps.
-- /fgui troubleshoot. What the add-on can see for itself (errors this session, safe mode, a fight) comes first.
------------------------------------------------------------------------------------------
ns.TROUBLESHOOT = {
    { id = "error", title = "An error message appeared", cmd = "/fgui report",
      steps = { "Type /fgui errors to see the errors of this session.", "Type /fgui report (or press Report a problem in /fgui): everything needed to report it, as text to copy.", "Take a screenshot of the error too: the report says what to capture." } },
    { id = "broken", title = "The screen is broken or the settings will not open", cmd = "/fgui safe",
      steps = { "Type /fgui safe, then /reload: only the core starts, with every feature off.", "Fix what you need in /fgui, then /fgui safe and /reload again to leave safe mode." } },
    { id = "lost", title = "A panel is lost or in the wrong place", cmd = "/fgui move",
      steps = { "Type /fgui move: every panel shows its name and can be dragged. /fgui move again locks them.", "In move mode, right-click a panel to reset or scale it.", "/fgui resetpart frames puts only the unit frames back as they came." } },
    { id = "fight", title = "Nothing moves or opens during a fight",
      steps = { "The game lets no add-on move or open some frames in a fight. Wait for it to end: what you asked for happens then." } },
    { id = "nothing", title = "A feature does nothing", cmd = "/fgui switches",
      steps = { "Type /fgui switches: is it on?", "Some switches work only after a /reload.", "Type /fgui status: every feature and whether it started.", "Another add-on may do that job already: Fantasy Glass UI then leaves it to that add-on." } },
    { id = "undo", title = "I changed something and want it back", cmd = "/fgui history",
      steps = { "Type /fgui history: what you changed and when. Click a change to undo it.", "Type /fgui backup: the backups made before each update and once a day." } },
    { id = "slow", title = "The game feels slow", cmd = "/fgui want light",
      steps = { "Type /fgui perf load: what each feature costs.", "Type /fgui want light: the glows, frost and animations left out." } },
    { id = "small", title = "The words are too small or hard to read", cmd = "/fgui textsize 150",
      steps = { "Type /fgui textsize 150 for larger lettering (up to 200).", "Accessibility › Seeing: Readable lettering, high contrast and color-blind safe colors." } },
    { id = "speech", title = "Nothing is read aloud", cmd = "/fgui speak",
      steps = { "The game's own text to speech must be on: Options, Accessibility, Text to Speech.", "Type /fgui speak to hear the voice.", "Accessibility › Hearing: the voice, its speed and how loud it is." } },
    { id = "update", title = "Something is missing after an update",
      steps = { "Quit and start the game again once: new pictures and sounds load only then, not with /reload.", "Type /fgui new for what changed." } },
}
-- What the add-on sees now: { text, cmd } lines to put first.
function ns.TroubleshootNotes(state)
    state = type(state) == "table" and state or {}
    local out = {}
    if state.safe then out[#out + 1] = { text = "Safe mode is on: every feature is off. /fgui safe and /reload start them again.", cmd = "/fgui safe" } end
    if (tonumber(state.errors) or 0) > 0 then
        out[#out + 1] = { text = format(ns:TrN(state.errors, "%d error this session: /fgui report gathers it.", "%d errors this session: /fgui report gathers them."), state.errors), cmd = "/fgui report" }
    end
    if state.fight then out[#out + 1] = { text = "You are in a fight: some things wait for it to end." } end
    return out
end
function ns:ShowTroubleshoot(id)
    local lines = {}
    local notes = ns.TroubleshootNotes({ safe = ns.safeMode == true, errors = type(ns.errors) == "table" and #ns.errors or 0, fight = Fight() })
    for _, n in ipairs(notes) do
        lines[#lines + 1] = { left = ns:Tr(n.text), tone = "warn", wrap = true, click = n.cmd and function() Run(n.cmd) end or nil }
    end
    for _, p in ipairs(ns.TROUBLESHOOT) do
        local open = p.id == id
        lines[#lines + 1] = { left = (open and ns:AccentHex() or "") .. ns:Tr(p.title) .. (open and "|r" or ""), action = not open, wrap = true,
            click = function() ns:ShowTroubleshoot(not open and p.id or nil) end }
        if open then
            for i, s in ipairs(p.steps) do lines[#lines + 1] = { left = i .. ". " .. ns:Tr(s), wrap = true, indent = 14 } end
            if p.cmd then lines[#lines + 1] = { left = format(ns:Tr("Run %s"), p.cmd), action = true, indent = 14, click = function() Run(p.cmd) end } end
        end
    end
    return ns:ShowList("Troubleshoot", "Troubleshooting", lines, "Click a problem for what to do. /fgui ask answers questions in plain words too.", 480, 420)
end

------------------------------------------------------------------------------------------
-- (15.5, idea 178) What to capture in a screenshot for a report: at the top of Report a problem (Check.lua).
------------------------------------------------------------------------------------------
function ns.ReportScreenshotTips(key)
    local where = ns:Tr("the Print Screen key")
    if type(GetBindingKey) == "function" then
        local ok, k = pcall(GetBindingKey, "SCREENSHOT")
        if ok and not Secret(k) and type(k) == "string" and k ~= "" then where = k end
    end
    return {
        format(ns:Tr("A SCREENSHOT HELPS: press %s. The game saves it in the Screenshots folder of its own folder."), where),
        "  " .. ns:Tr("- Show the whole screen, with the part that looks wrong in view and the mouse away from it."),
        "  " .. ns:Tr("- An error: the error window with its first lines. A wrong look: the same place with /fgui safe, if you can."),
        "  " .. ns:Tr("- Something that moves or flashes: two screenshots a moment apart."),
    }
end

------------------------------------------------------------------------------------------
-- (15.5, idea 179) The color vision check of every theme: the theme's colors as a player with red-green or
-- blue-yellow color vision sees them (Machado, Oliveira and Fernandes, 2009, at full strength). The accent
-- should still stand out from the panel (a Lab difference of COLOR_CHECK_ACCENT or more), the words should
-- still read (COLOR_CHECK_WORDS to 1), and an accent apart from the warning red and the all-clear green should
-- not come closer to them than COLOR_CHECK_SAME. /fgui colorcheck, or the button in Accessibility › Seeing.
------------------------------------------------------------------------------------------
ns.CVD_MATRIX = {
    protan = { { 0.152286, 1.052583, -0.204868 }, { 0.114503, 0.786281, 0.099216 }, { -0.003882, -0.048116, 1.051998 } },
    deutan = { { 0.367322, 0.860646, -0.227968 }, { 0.280085, 0.672501, 0.047413 }, { -0.011820, 0.042940, 0.968881 } },
    tritan = { { 1.255528, -0.076749, -0.178779 }, { -0.078411, 0.930809, 0.147602 }, { 0.004733, 0.691367, 0.303900 } },
}
ns.CVD_ORDER = { "protan", "deutan", "tritan" }
ns.CVD_NAMES = { protan = "Red-weak", deutan = "Green-weak", tritan = "Blue-weak" }
ns.COLOR_CHECK_ACCENT, ns.COLOR_CHECK_WORDS = 20, 4.5
ns.COLOR_CHECK_SAME = 6                                       -- (closer than this: easily taken for one another)
ns.COLOR_CHECK_SIGNALS = { { 1.00, 0.25, 0.25 }, { 0.30, 0.90, 0.40 } }     -- (the usual bad and good: ns:Signal without color-blind colors)
local function Num(v) return (type(v) == "number" and not Secret(v) and v == v) and math.max(0, math.min(1, v)) or nil end
local function ToLinear(c) return c <= 0.04045 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4 end
local function ToGamma(c) c = math.max(0, math.min(1, c)); return c <= 0.0031308 and c * 12.92 or 1.055 * c ^ (1 / 2.4) - 0.055 end
function ns.SimulateVision(kind, r, g, b)
    local m = ns.CVD_MATRIX[kind]
    r, g, b = Num(r), Num(g), Num(b)
    if not (m and r and g and b) then return nil end
    local lr, lg, lb = ToLinear(r), ToLinear(g), ToLinear(b)
    local out = {}
    for i = 1, 3 do out[i] = ToGamma(m[i][1] * lr + m[i][2] * lg + m[i][3] * lb) end
    return out[1], out[2], out[3]
end
local function Lab(c)
    local r, g, b = ToLinear(c[1]), ToLinear(c[2]), ToLinear(c[3])
    local x = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047
    local y = 0.2126 * r + 0.7152 * g + 0.0722 * b
    local z = (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883
    local function f(t) return t > 0.008856 and t ^ (1 / 3) or 7.787 * t + 16 / 116 end
    return 116 * f(y) - 16, 500 * (f(x) - f(y)), 200 * (f(y) - f(z))
end
function ns.ColorDifference(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then return nil end
    for i = 1, 3 do if not (Num(a[i]) and Num(b[i])) then return nil end end
    local l1, a1, b1 = Lab(a)
    local l2, a2, b2 = Lab(b)
    return math.sqrt((l1 - l2) ^ 2 + (a1 - a2) ^ 2 + (b1 - b2) ^ 2)
end
local function Contrast(a, b)
    local function L(c) return 0.2126 * ToLinear(c[1]) + 0.7152 * ToLinear(c[2]) + 0.0722 * ToLinear(c[3]) end
    local x, y = L(a), L(b)
    if x < y then x, y = y, x end
    return (x + 0.05) / (y + 0.05)
end
-- A theme seen by each kind of color vision: { ok, [kind] = { accent = difference, words = ratio, ok } }, or nil.
function ns.ThemeVisionCheck(colors)
    if type(colors) ~= "table" or type(colors.accent) ~= "table" or type(colors.bg) ~= "table" or type(colors.text) ~= "table" then return nil end
    local out = { ok = true }
    for _, kind in ipairs(ns.CVD_ORDER) do
        local function Sim(c) local r, g, b = ns.SimulateVision(kind, c[1], c[2], c[3]); return r and { r, g, b } or nil end
        local acc, bg, text = Sim(colors.accent), Sim(colors.bg), Sim(colors.text)
        if not (acc and bg and text) then return nil end
        local row = { accent = ns.ColorDifference(acc, bg) or 0, words = Contrast(text, bg) }
        row.accentOk, row.wordsOk = row.accent >= ns.COLOR_CHECK_ACCENT, row.words >= ns.COLOR_CHECK_WORDS
        -- the accent beside the warning red and the all-clear green: apart to usual eyes, apart to these too?
        row.signalsOk = true
        for _, sig in ipairs(ns.COLOR_CHECK_SIGNALS) do
            local seen = Sim(sig)
            local usual, now = ns.ColorDifference(colors.accent, sig) or 0, seen and ns.ColorDifference(acc, seen) or 0
            if usual >= ns.COLOR_CHECK_ACCENT and now < ns.COLOR_CHECK_SAME then row.signalsOk = false end
        end
        row.ok = row.accentOk and row.wordsOk and row.signalsOk
        if not row.ok then out.ok = false end
        out[kind] = row
    end
    return out
end
-- What a check found, in a few words ("fine", or who would find what hard).
function ns.ThemeVisionWords(check)
    if type(check) ~= "table" then return ns:Tr("cannot be checked") end
    if check.ok then return ns:Tr("fine for every color vision") end
    local parts = {}
    for _, kind in ipairs(ns.CVD_ORDER) do
        local row = check[kind]
        if row and not row.ok then
            local what = (not row.accentOk and not row.wordsOk) and ns:Tr("accent and words faint") or (not row.accentOk and ns:Tr("accent blends in"))
                or (not row.wordsOk and ns:Tr("words faint")) or ns:Tr("accent looks like the warning colors")
            parts[#parts + 1] = ns:Tr(ns.CVD_NAMES[kind]) .. ": " .. what
        end
    end
    return table.concat(parts, "; ")
end
function ns:ShowColorCheck()
    local first, weak, fine = {}, {}, {}                  -- (yours first, then the themes that miss a check)
    local mine = ns.db and ns.db.theme
    for _, key in ipairs(ns.themeOrder or {}) do
        if ns.themes and ns.themes[key] then
            local check = ns.ThemeVisionCheck(ns:ThemeColors(key))
            local name = ns:ThemeName(key, "plain") or key
            if key == mine then name = ns:AccentHex() .. name .. "|r  " .. ns:Tr("(in use)") end
            local line = { left = name, right = ns.ThemeVisionWords(check), tone = (check and check.ok) and "good" or "warn",
                click = function() ns:UseTheme(key); ns:ShowColorCheck() end }
            local into = (key == mine and first) or ((check and check.ok) and fine) or weak
            into[#into + 1] = line
        end
    end
    for _, list in ipairs({ weak, fine }) do for _, line in ipairs(list) do first[#first + 1] = line end end
    return ns:ShowList("ColorCheck", "Color vision check of every theme", first,
        "Each theme as red-weak, green-weak and blue-weak eyes see it. Click one to put it on. Color-blind safe colors (Accessibility) also move an accent you mix up.",
        620, 460)
end
