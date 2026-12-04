local _, ns = ...

------------------------------------------------------------------------------------------
-- (14.5) Our writes to the game's own globals and tables, and our hooks on its functions and frames, each
-- through one helper that notes who asked (ideas 6, 14 and 18).
--
-- A value the add-on puts into a table the game owns (SlashCmdList, UISpecialFrames, a binding name, the font
-- of the numbers over heads) is "tainted": when the game's own protected code reads it later, the game can
-- refuse an action and blame this add-on. So no file writes such a value directly (tests/fgui_dev/game_writes_scan.py
-- fails on one): it goes through ns.GameSet, ns.GameGlobal or ns.GameInsert, which do the write and keep a line
-- for /fgui support taint and Report a problem. Hooks go through ns:SecureHook and ns:HookScriptOn, which keep
-- their owner the same way. Nothing here runs in a fight unless a feature writes then.
------------------------------------------------------------------------------------------
local MAX = 120                                              -- distinct places remembered per session

ns.gameWrites = { list = {}, byKey = {} }
ns.gameHooks = { list = {}, byKey = {}, total = 0 }

local function Owner(owner)
    if type(owner) == "string" and owner ~= "" then return owner end
    return ns.startingModule or "add-on"
end
-- Is this a name of the add-on's own (SLASH_FANTASYGLASSUI1, "FANTASYGLASSUISTORAGE", "FantasyGlassUIMenu")? Such a
-- key is new to the game's table, and nothing of the game's reads it in protected code; a write to one of the
-- game's own keys (DAMAGE_TEXT_FONT) is.
function ns.GameWriteOwnName(key)
    if type(key) ~= "string" then return false end
    local up = key:upper()
    return up:find("FANTASYGLASSUI", 1, true) ~= nil
end

local function Note(where, key, kind, owner)
    local k = tostring(where) .. "|" .. tostring(key)
    local w = ns.gameWrites
    local e = w.byKey[k]
    if not e then
        if #w.list >= MAX then return nil end
        e = { where = tostring(where), key = tostring(key), kind = kind, owner = Owner(owner), count = 0, own = ns.GameWriteOwnName(key) }
        w.byKey[k] = e
        w.list[#w.list + 1] = e
    end
    e.count = e.count + 1
    local ok, combat = pcall(InCombatLockdown)
    if ok and combat == true and not (ns.IsSecret and ns:IsSecret(combat)) then e.combat = (e.combat or 0) + 1 end
    return e
end

-- tbl[key] = value, on a table of the game's (named `where` for the list). Returns the value.
function ns.GameSet(tbl, where, key, value, owner)
    if type(tbl) ~= "table" or key == nil then return nil end
    tbl[key] = value
    Note(where, key, "set", owner)
    return value
end
-- A global: _G[name] = value.
function ns.GameGlobal(name, value, owner)
    if type(name) ~= "string" then return nil end
    _G[name] = value
    Note("_G", name, "global", owner)
    return value
end
-- table.insert(tbl, value) on a game list (UISpecialFrames: the windows Escape closes). Never twice the same value.
function ns.GameInsert(tbl, where, value, owner)
    if type(tbl) ~= "table" or value == nil then return false end
    for _, v in ipairs(tbl) do if v == value then return false end end
    tbl[#tbl + 1] = value
    Note(where, value, "insert", owner)
    return true
end

-- The list, for /fgui support taint and Report a problem: the game's own keys first (the ones that can taint).
function ns.GameWriteLines()
    local list = {}
    for i, e in ipairs(ns.gameWrites.list) do list[i] = e end
    table.sort(list, function(a, b)
        if a.own ~= b.own then return not a.own end
        if a.where ~= b.where then return a.where < b.where end
        return a.key < b.key
    end)
    local out = { format(#list == 1 and "Writes to the game's globals and tables since login: %d place." or "Writes to the game's globals and tables since login: %d places.", #list) }
    local mine = 0
    for _, e in ipairs(list) do
        if e.own then mine = mine + 1 end
        out[#out + 1] = format("  %-9s %s[%s]  by %s%s%s", e.own and "own name" or "GAME KEY", e.where, e.key, e.owner,
            e.count > 1 and format(", %d times", e.count) or "", (e.combat or 0) > 0 and format(", %d in combat", e.combat) or "")
    end
    if #list > 0 then
        out[#out + 1] = format("  %d are the add-on's own names (new to the game: they cannot taint its code); %d are the game's own keys.", mine, #list - mine)
    end
    return out
end

------------------------------------------------------------------------------------------
-- Hooks (idea 18). ns:SecureHook(owner, tbl, name, fn) is hooksecurefunc(tbl, name, fn) (tbl nil: a global function);
-- ns:HookScriptOn(owner, frame, script, fn) is frame:HookScript(script, fn). Each runs fn guarded (one error is
-- reported, not one a frame) and counts the hook under its owner, for Report a problem.
------------------------------------------------------------------------------------------
local function NoteHook(owner, what)
    local h = ns.gameHooks
    owner = Owner(owner)
    local k = owner .. "|" .. what
    local e = h.byKey[k]
    if not e then
        if #h.list >= MAX then h.total = h.total + 1; return end
        e = { owner = owner, what = what, count = 0 }
        h.byKey[k] = e
        h.list[#h.list + 1] = e
    end
    e.count = e.count + 1
    h.total = h.total + 1
end
local function Wrap(owner, what, fn)
    if ns.Guard then return ns:Guard(Owner(owner) .. " hook " .. what, fn) end
    return fn
end
function ns:SecureHook(owner, tbl, name, fn)
    if type(hooksecurefunc) ~= "function" or type(name) ~= "string" or type(fn) ~= "function" then return false end
    local ok
    if tbl == nil then
        ok = pcall(hooksecurefunc, name, Wrap(owner, name, fn))
    else
        if type(tbl) ~= "table" or type(tbl[name]) ~= "function" then return false end
        ok = pcall(hooksecurefunc, tbl, name, Wrap(owner, name, fn))
    end
    if ok then NoteHook(owner, (tbl == nil and "" or ((ns.SafeName and ns.SafeName(tbl)) or "table") .. ".") .. name) end
    return ok
end
function ns:HookScriptOn(owner, frame, script, fn)
    if type(frame) ~= "table" or type(frame.HookScript) ~= "function" or type(script) ~= "string" or type(fn) ~= "function" then return false end
    local ok = pcall(frame.HookScript, frame, script, Wrap(owner, script, fn))
    if ok then NoteHook(owner, ((ns.SafeName and ns.SafeName(frame)) or "a frame") .. ":" .. script) end
    return ok
end
function ns.GameHookLines()
    local h = ns.gameHooks
    local byOwner, owners = {}, {}
    for _, e in ipairs(h.list) do
        if not byOwner[e.owner] then byOwner[e.owner] = 0; owners[#owners + 1] = e.owner end
        byOwner[e.owner] = byOwner[e.owner] + e.count
    end
    table.sort(owners, function(a, b) if byOwner[a] ~= byOwner[b] then return byOwner[a] > byOwner[b] end return a < b end)
    local out = { format("Hooks the add-on placed on the game's functions and windows: %d.", h.total) }
    for i, o in ipairs(owners) do
        if i > 12 then out[#out + 1] = format(#owners - 12 == 1 and "  ... and %d more owner" or "  ... and %d more owners", #owners - 12); break end
        out[#out + 1] = format("  %-24s %d", o, byOwner[o])
    end
    return out
end

------------------------------------------------------------------------------------------
-- (14.5, idea 7) Which file each feature is made in (ns:NewModule notes it as the file loads), so a place in a call
-- stack ("Tracker.lua:213") can be named by its feature in /fgui blocked and Report a problem.
------------------------------------------------------------------------------------------
ns.moduleFiles = {}
function ns.ModuleFileOf(stack)
    if type(stack) ~= "string" then return nil end
    for file in stack:gmatch("FantasyGlassUI[%w_]*[/\\]([%w_]+%.lua)") do
        if file ~= "TaintLedger.lua" and file ~= "Core.lua" then return file end
    end
    return nil
end
function ns.NoteModuleFile(key)
    if type(debugstack) ~= "function" or type(key) ~= "string" then return nil end
    local ok, stack = pcall(debugstack, 2, 4, 0)
    local file = ok and ns.ModuleFileOf(stack) or nil
    if not file then return nil end
    local list = ns.moduleFiles[file]
    if not list then list = {}; ns.moduleFiles[file] = list end
    for _, k in ipairs(list) do if k == key then return file end end
    list[#list + 1] = key
    return file
end
-- "Tracker.lua:213" (or "options: Config.lua:12") -> "tracker" (or "tracker, questLog"); nil when not known.
function ns.FeatureOfWhere(where)
    if type(where) ~= "string" then return nil end
    local file = where:match("([%w_]+%.lua)")
    local list = file and ns.moduleFiles[file]
    if not list or #list == 0 then return nil end
    return table.concat(list, ", ")
end
