local addon = ...
-- A second physical copy must not register commands or touch either saved variable.
-- (17.0) Part of Fantasy Glass UI: the core's 16.x files load first; this is the 17.0 build, under its own global
-- so the two never share a table.
-- (17.0: three core folders) 17.0 is inside the FantasyGlassUI folder now (FantasyGlassUI/Remastered), so the
-- add-on's private table (the second value of ...) is the 16.x core's: 17.0 makes its own, and every other 17.0 file
-- reads it from _G.FantasyGlassUI17. An old 17.0 folder left behind loads after this one (it needs FantasyGlassUI),
-- finds _G.FantasyGlassUI17 taken and stops; AddonLoader.lua names it in chat (ns.OldFoldersNote).
if addon ~= "FantasyGlassUI" or _G.FantasyGlassUI17 ~= nil then
    -- (17.0 in Fantasy Glass UI: the add-on's own name, no build label)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("Fantasy Glass UI · conflicting copy, startup stopped.") end
    return
end
local F = {}
_G.FantasyGlassUI17 = F
F.addon, F.version, F.api = addon, "16.2.1", 1   -- (set by tools/set_version.py with the core's)
F.health = {phase="Bootstrap", issues={}, errors=0, missing={}, ready={}, startup=0}
F.safe = true
F.text = {}
function F.T(key) return F.text[key] or key end
function F.say(s)
    -- (17.0 in Fantasy Glass UI: the add-on's own name in chat, no build label)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cff8bdffbFantasy Glass UI|r   "..s) end
end

-- Evidence stays in memory. Never put raw errors, unit names or chat in the log.
local areas={Core=true,Units=true,Raid=true,GroupStatus=true,Options=true,Storage=true,Controls=true,
    Workspace=true,Planner=true,Analytics=true,Gold=true,Workbench=true,Locales=true,Signals=true,
    Settings=true,Runtime=true,Main=true,Windows=true,Actions=true,Performance=true,Opponents=true}   -- (17.0 in Fantasy Glass UI: boss and arena frames)
local phases={startup=true,cleanup=true,open=true,close=true,inspect=true,activate=true,
    ["queue capacity"]=true,["sample"]=true,["refresh"]=true}
function F.issue(owner, operation)
    local h = F.health
    h.errors = h.errors + 1
    h.lastArea=areas[owner] and owner or "Other"
    h.lastStep=phases[operation] and operation:gsub(" ","-") or
        (type(operation)=="string" and operation:match("^UNIT_") and "unit" or "update")
    if #h.issues >= 24 then table.remove(h.issues, 1) end
    h.issues[#h.issues+1] = owner.." / "..operation
end
function F.try(owner, operation, fn, ...)
    local ok, a, b = pcall(fn, ...)
    if not ok then F.issue(owner, operation) end
    return ok, a, b
end
function F.finite(v) return type(v)=="number" and v==v and v>-math.huge and v<math.huge end
function F.copy(t)
    if type(t)~="table" then return t end
    local n={}
    for k,v in pairs(t) do n[k]=F.copy(v) end
    return n
end
-- The C locale can classify UTF-8 continuation bytes as control characters.
function F.clean(s, max)
    return type(s)=="string" and #s>0 and #s<=(max or 64) and not s:find("[%z\1-\31\127|]") and s:match("%S")~=nil
end

-- Plain recovery is registered before the editor, the renderer or SavedVariables.
local function dispatch(input)
    -- Alias callbacks may be invoked without a chat argument. Never inspect
    -- a restricted value or send it on to the editor.
    if F.client and F.client.hidden(input) then return end
    if type(input)=="nil" then input="" end
    if type(input)~="string" then return end
    local command, args = input:match("^%s*(%S*)%s*(.-)%s*$")
    command = command:lower()
    -- Fold only switches. Preset names, imports and searches are case sensitive.
    if command=="hud" or command=="trial" or command=="recap" or command=="profiler"
        or command=="ledger" then args=args:lower() end
    -- (17.0 in Fantasy Glass UI: one help) /fgui17 help shows the core's list, where 17.0's commands come first
    local core=SlashCmdList and SlashCmdList.FANTASYGLASSUI
    if command=="help" and type(core)=="function" and core~=dispatch then core(input) return end
    if command=="help" or not F.command then
        -- (17.0 in Fantasy Glass UI: the real version, kept in step by tools/set_version.py)
        F.say(F.version.."   /fgui   ·   /fgui setup   ·   /fgui studio   ·   /fgui search   ·   /fgui hud on / off")
        F.say("/fgui units   ·   /fgui groups   ·   /fgui formation   ·   /fgui review   ·   /fgui trial start / stop")
        F.say("/fgui client   ·   /fgui install   ·   /fgui compatibility   ·   /fgui report   ·   /fgui checks")
        F.say("/fgui status   ·   /fgui comfort   ·   /fgui safe   ·   /fgui resume   ·   /fgui recover   ·   /fgui undo")
        return
    end
    local ok, message = F.try("Main","command",F.command,command,args)
    if not ok then F.say("Command unavailable. Try /fgui safe or /fgui status.")
    elseif message then F.say(message) end
end
-- The client concatenates SLASH_, the exact handler key and the alias
-- number. Keep all three contiguous and match the established UI command.
-- (17.0) /fgui belongs to the core, which hands the 17.0 commands here (F.dispatch); /fgui17 reaches them too.
F.dispatch=dispatch
SLASH_FANTASYGLASSUIREMASTERED1="/fgui17"
SlashCmdList.FANTASYGLASSUIREMASTERED=dispatch
F.health.ready.recovery=true
