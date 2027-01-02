local _, ns = ...
local format, type, pairs, ipairs, tostring, pcall = format, type, pairs, ipairs, tostring, pcall

------------------------------------------------------------------------------------------
-- (15.0, idea 171) /fgui selftest live: what this game client really offers the features of 14.5 and 14.6 that
-- were built from the API dump and still "need a look in the real game". Each probe only reads: is the function
-- there, which fields a sample call gives back (names and types, never the values), and which events came this
-- session. Never in a fight. Nothing about other players: no names, no chat, no values from their data.
-- (15.0, idea 172) /fgui acceptance: specs/plans/LIVE_ACCEPTANCE.md as steps to tick, kept per character.
-- (15.0, idea 173) Report a problem gains the self-test, the probes and the acceptance progress.
------------------------------------------------------------------------------------------
ns.SELFTEST_LIVE_CODE = "FGL1!"

local function Secret(v) return ns.IsSecret and ns:IsSecret(v) or false end

-- A table in the game's globals by its dotted name ("C_PetInfo.CanPetEatItem"), read without erroring.
function ns.LiveLookup(path, root)
    local at = root or _G
    for part in tostring(path):gmatch("[^%.]+") do
        if type(at) ~= "table" or Secret(at) then return nil end
        local ok, v = pcall(function() return at[part] end)
        if not ok then return nil end
        at = v
    end
    return at
end

-- What a value is, in words, never what it holds: "number", "string", "hidden", or for a table its field names
-- with their types ("{ buyoutAmount: number, itemKey: { itemID: number } }"), sorted, at most `most` fields.
function ns.LiveShape(v, depth, most)
    depth, most = depth or 2, most or 24
    if Secret(v) then return "hidden" end
    local kind = type(v)
    if kind ~= "table" then return kind end
    local keys, n = {}, 0
    local ok = pcall(function()
        for k in pairs(v) do
            n = n + 1
            if n > 200 then break end
            if not Secret(k) and (type(k) == "string" or type(k) == "number") then keys[#keys + 1] = k end
        end
    end)
    if not ok then return "table (unreadable)" end
    if #keys == 0 then return "{}" end
    local list = {}
    for _, k in ipairs(keys) do if type(k) == "number" then list[#list + 1] = k end end
    if #list == #keys and #keys > 0 then                    -- a list: the shape of its first entry
        local okF, first = pcall(function() return v[1] end)
        return format("list of %d: %s", #keys, (okF and depth > 0) and ns.LiveShape(first, depth - 1, most) or "?")
    end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    local parts = {}
    for i, k in ipairs(keys) do
        if i > most then parts[#parts + 1] = "..."; break end
        local okV, value = pcall(function() return v[k] end)
        local shape = not okV and "?" or (depth > 0 and ns.LiveShape(value, depth - 1, 8)) or (Secret(value) and "hidden" or type(value))
        parts[#parts + 1] = tostring(k) .. ": " .. shape
    end
    return "{ " .. table.concat(parts, ", ") .. " }"
end
-- The shapes of a call's results: "number, boolean" (or "nothing").
function ns.LiveShapes(...)
    local n = select("#", ...)
    if n == 0 then return "nothing" end
    local out = {}
    for i = 1, math.min(n, 6) do out[i] = ns.LiveShape((select(i, ...)), 1, 12) end
    return table.concat(out, ", ")
end

-- Events seen this session (counts only, and the types of START_TIMER's values) -----------------------------
ns.SELFTEST_LIVE_EVENTS = { "PLAYER_CAMPING", "PLAYER_QUITING", "LOGOUT_CANCEL", "GROUP_JOINED", "LFG_PROPOSAL_SHOW",
    "START_TIMER", "PLAYER_DEAD", "READY_CHECK", "AUCTION_HOUSE_SHOW", "OWNED_AUCTIONS_UPDATED", "PET_UI_UPDATE",
    "GAME_PAD_CONNECTED", "GAME_PAD_ACTIVE_CHANGED", "ADDON_ACTION_BLOCKED" }
ns.liveEvents = { counts = {}, args = {}, registered = {}, pads = {} }
function ns.NoteLiveEvent(event, ...)
    local L = ns.liveEvents
    if type(event) ~= "string" or not L.registered[event] then return end
    L.counts[event] = (L.counts[event] or 0) + 1
    if event == "START_TIMER" and not L.args[event] then L.args[event] = ns.LiveShapes(...) end
end
-- The settings' game pad buttons as the client names them (14.5 controller: PAD1 / PAD2 were from the dump).
function ns.NotePadButton(button)
    if type(button) == "string" and not Secret(button) and #button <= 24 then ns.liveEvents.pads[button] = true end
end
do
    local f = CreateFrame("Frame")
    for _, e in ipairs(ns.SELFTEST_LIVE_EVENTS) do
        if pcall(f.RegisterEvent, f, e) then ns.liveEvents.registered[e] = true end
    end
    f:SetScript("OnEvent", function(_, event, ...) pcall(ns.NoteLiveEvent, event, ...) end)
end

-- The probes ---------------------------------------------------------------------------------------------------
-- Each: { name, feature, fn } where fn() gives state ("ok", "missing", "wait") and what was found.
local function Exists(path)
    local v = ns.LiveLookup(path)
    if v == nil then return "missing", "not in this client" end
    return "ok", type(v)
end
local function Pack(...) return { n = select("#", ...), ... } end
local function CallShape(path, ...)
    local fn = ns.LiveLookup(path)
    if type(fn) ~= "function" then return "missing", "not in this client" end
    local res = Pack(pcall(fn, ...))
    if not res[1] then return "wait", "there; the sample call failed: " .. tostring(res[2]):gsub("^[^:]*:%d+: ", ""):sub(1, 80) end
    return "ok", "returns " .. ns.LiveShapes(unpack(res, 2, res.n))
end
local function EventLine(event)
    local L = ns.liveEvents
    if not L.registered[event] then return "missing", "this client does not know the event" end
    local n = L.counts[event] or 0
    if n == 0 then return "wait", "not seen yet this session" end
    return "ok", format("seen %d %s", n, n == 1 and "time" or "times") .. (L.args[event] and ("; values: " .. L.args[event]) or "")
end

function ns.SelfTestLiveProbes()
    local P = {}
    local function add(name, feature, fn) P[#P + 1] = { name = name, feature = feature, fn = fn } end
    add("Reforged folder builds", "Installation", function()
        local D = ns.releaseDiagnostics
        if not D or not D.builds then return "wait", "build diagnostic unavailable" end
        local bad, unknown = {}, {}
        for name, row in pairs(D.builds()) do
            if row.status == "mismatch" then bad[#bad + 1] = name
            elseif (row.loaded == true or name == "FantasyGlassUI") and row.status == "unverified" then unknown[#unknown + 1] = name end
        end
        table.sort(bad); table.sort(unknown)
        if #bad > 0 then return "missing", "mismatched installed folders: " .. table.concat(bad, ", ") end
        if #unknown > 0 then return "wait", "unverified loaded folders: " .. table.concat(unknown, ", ") end
        return "ok", "no mismatched installed folder builds reported"
    end)
    -- Fights (14.5 death recap, pull bars, nameplates)
    add("C_DeathRecap.GetRecapEvents", "Death recap", function()
        local get = ns.LiveLookup("C_DeathRecap.GetRecapEvents")
        if type(get) ~= "function" then return "missing", "not in this client: /fgui death uses its own log" end
        local has = ns.LiveLookup("C_DeathRecap.HasRecapEvents")
        local okH, any = true, true
        if type(has) == "function" then okH, any = pcall(has) end
        if okH and not Secret(any) and any == false then return "wait", "there; no death to recap yet this session" end
        local ok, events = pcall(get)
        if not ok then return "wait", "there; the call failed: " .. tostring(events):gsub("^[^:]*:%d+: ", ""):sub(1, 80) end
        return "ok", "returns " .. ns.LiveShape(events, 2)
    end)
    add("Enum.StartTimerType", "Pull and break bars", function()
        local E = ns.LiveLookup("Enum.StartTimerType")
        if type(E) ~= "table" then return "missing", "not in this client: the pull bar never shows" end
        local names = {}
        pcall(function() for k in pairs(E) do if type(k) == "string" then names[#names + 1] = k end end end)
        table.sort(names)
        local state = (E.PlayerCountdown ~= nil) and "ok" or "missing"
        return state, (state == "ok" and "" or "no PlayerCountdown; ") .. "names: " .. table.concat(names, ", ")
    end)
    add("START_TIMER", "Pull and break bars", function() return EventLine("START_TIMER") end)
    add("C_Spell.IsSpellImportant", "Nameplate casts: important only", function() return CallShape("C_Spell.IsSpellImportant", 6603) end)
    add("issecretvalue", "Hidden values in fights", function() return Exists("issecretvalue") end)
    -- Pet care (14.6)
    add("C_PetInfo.CanPetEatItem", "Pet care", function() return CallShape("C_PetInfo.CanPetEatItem", 769) end)
    add("C_PetInfo.GetPetLoyalty", "Pet care", function() return CallShape("C_PetInfo.GetPetLoyalty") end)
    add("C_PetInfo.GetPetTrainingPoints", "Pet care", function() return CallShape("C_PetInfo.GetPetTrainingPoints") end)
    add("PET_UI_UPDATE", "Pet care", function() return EventLine("PET_UI_UPDATE") end)
    -- Auction house (14.6 undercut panel, posting helper)
    add("C_AuctionHouse.GetOwnedAuctions", "Undercut by", function()
        local fn = ns.LiveLookup("C_AuctionHouse.GetOwnedAuctions")
        if type(fn) ~= "function" then return "missing", "not in this client" end
        local ok, list = pcall(fn)
        if not ok or type(list) ~= "table" then return "wait", "there; " .. (ok and ("returns " .. ns.LiveShape(list)) or "the call failed") end
        if #list == 0 then return "wait", "there; no auctions of yours listed (open your Auctions tab, then try again)" end
        local first = list[1]
        local has = type(first) == "table" and not Secret(first) and first.buyoutAmount ~= nil
        return has and "ok" or "missing", (has and "" or "no buyoutAmount; ") .. "entries: " .. ns.LiveShape(first, 2)
    end)
    add("C_AuctionHouse.GetItemCommodityStatus", "Undercut by", function() return Exists("C_AuctionHouse.GetItemCommodityStatus") end)
    add("OWNED_AUCTIONS_UPDATED", "Undercut by", function() return EventLine("OWNED_AUCTIONS_UPDATED") end)
    -- Groups, queues and logging out (14.6 repair forecast, records, route planner)
    add("GROUP_JOINED", "Repair forecast", function() return EventLine("GROUP_JOINED") end)
    add("LFG_PROPOSAL_SHOW", "Repair forecast", function() return EventLine("LFG_PROPOSAL_SHOW") end)
    add("READY_CHECK", "Ready check summary", function() return EventLine("READY_CHECK") end)
    add("PLAYER_CAMPING", "Records and route timing", function() return EventLine("PLAYER_CAMPING") end)
    add("LOGOUT_CANCEL", "Records and route timing", function() return EventLine("LOGOUT_CANCEL") end)
    -- Settings read aloud and the game pad (14.5)
    add("C_VoiceChat.GetTtsVoices", "Settings read aloud", function() return CallShape("C_VoiceChat.GetTtsVoices") end)
    add("Game pad in the settings", "Settings with a game pad", function()
        local probe = ns.configFrame or UIParent
        local can = probe and type(probe.EnableGamePadButton) == "function"
        local enabled = ns.LiveLookup("C_GamePad.IsEnabled")
        local okE, on = false, nil
        if type(enabled) == "function" then okE, on = pcall(enabled) end
        local pads = {}
        for b in pairs(ns.liveEvents.pads) do pads[#pads + 1] = b end
        table.sort(pads)
        local detail = format("frames take pad buttons: %s; pad on: %s", can and "yes" or "no",
            (okE and not Secret(on)) and tostring(on) or "?")
        if #pads > 0 then return "ok", detail .. "; buttons seen: " .. table.concat(pads, ", ") end
        return can and "wait" or "missing", detail .. "; no button pressed in the settings yet"
    end)
    add("C_ChatInfo.InChatMessagingLockdown", "Typing dots, shared goals", function() return CallShape("C_ChatInfo.InChatMessagingLockdown") end)
    -- (15.5) Questie's data contract, which the route planner checks before it reads Questie (12.19 moved to 6)
    add("X-QuestieDB-Contract", "Route planner", function()
        local okM, meta = pcall(C_AddOns.GetAddOnMetadata, "Questie", "X-QuestieDB-Contract")
        if not okM or type(meta) ~= "string" or ns:IsSecret(meta) then return "wait", "Questie is not running" end
        local known = ns.PLANNER_CONTRACTS
        if type(known) ~= "table" then return "ok", "contract " .. meta .. " (open the planner once to check it)" end
        if known[meta] then return "ok", "contract " .. meta .. ": the planner reads it" end
        return "missing", "contract " .. meta .. ": not one the planner knows, so it uses your quest log"
    end)
    -- Questie's fields (14.6 reputation goals)
    add("Questie", "Reputation goals", function()
        local Q, L = rawget(_G, "Questie"), rawget(_G, "QuestieLoader")
        if type(Q) ~= "table" or type(L) ~= "table" then return "wait", "Questie is not running" end
        if not (type(Q.API) == "table" and Q.API.isReady == true) then return "wait", "Questie is still starting" end
        local okD, db = pcall(L.ImportModule, L, "QuestieDB")
        if not (okD and type(db) == "table" and type(db.QueryQuestSingle) == "function" and type(db.QuestPointers) == "table") then
            return "missing", "QuestieDB.QueryQuestSingle or QuestPointers not found"
        end
        local id = next(db.QuestPointers)
        if id == nil then return "wait", "no quests in Questie's list" end
        local out, missing = {}, {}
        for _, field in ipairs({ "reputationReward", "objectives", "requiredRaces", "requiredClasses", "specialFlags" }) do
            local ok, v = pcall(db.QueryQuestSingle, id, field)
            if not ok then missing[#missing + 1] = field else out[#out + 1] = field .. ": " .. ns.LiveShape(v, 1, 6) end
        end
        return #missing == 0 and "ok" or "missing", (#missing > 0 and ("not readable: " .. table.concat(missing, ", ") .. "; ") or "") .. table.concat(out, "; ")
    end)
    return P
end

-- Run every probe: { { name, feature, state, detail } }, or nil in a fight.
function ns.SelfTestLiveRun()
    if InCombatLockdown and InCombatLockdown() then return nil end
    local out = {}
    for _, p in ipairs(ns.SelfTestLiveProbes()) do
        local ok, state, detail = pcall(p.fn)
        if not ok then state, detail = "missing", "the probe failed: " .. tostring(state):gsub("^[^:]*:%d+: ", "") end
        if state ~= "ok" and state ~= "wait" then state = "missing" end
        out[#out + 1] = { name = p.name, feature = p.feature, state = state, detail = tostring(detail or "") }
    end
    ns.selfTestLiveResults = out
    return out
end
-- Counts: ok, wait, missing.
function ns.SelfTestLiveCounts(results)
    local c = { ok = 0, wait = 0, missing = 0 }
    for _, r in ipairs(results or {}) do c[r.state] = (c[r.state] or 0) + 1 end
    return c
end
-- The results as plain lines (for Report a problem and the code).
function ns.SelfTestLiveLines(results)
    local out = {}
    for _, r in ipairs(results or {}) do
        out[#out + 1] = format("  %-7s %-38s %s", r.state:upper(), r.name, r.detail)
    end
    return out
end
-- The results as one code to paste in a report.
function ns.SelfTestLiveCode(results)
    local okB, _, build = pcall(GetBuildInfo)
    local rows = {}
    for i, r in ipairs(results or {}) do rows[i] = { r.name, r.state, r.detail } end
    local ok, code = pcall(ns.ShareEncode, { v = tostring(ns.version or "?"), b = (okB and not Secret(build)) and tostring(build) or "?", r = rows })
    if not ok or type(code) ~= "string" then return nil end
    return ns.SELFTEST_LIVE_CODE .. code
end

function ns:SelfTestLive()
    local results = ns.SelfTestLiveRun()
    if not results then ns:Print("Not during a fight."); return nil end
    local c = ns.SelfTestLiveCounts(results)
    local tones = { ok = "good", wait = "warn", missing = "bad" }
    local words = { ok = "found", wait = "wait", missing = "MISSING" }
    local lines = {}
    local code = ns.SelfTestLiveCode(results)
    if code and ns.ShowCopyBox then
        lines[#lines + 1] = { left = ns:Tr("Copy the results as a code"), action = true,
            click = function() ns:ShowCopyBox(code, ns:Tr("The live self-test: Ctrl+C to copy it and send it on.")) end }
    end
    local order = { missing = 1, wait = 2, ok = 3 }
    local sorted = {}
    for i, r in ipairs(results) do sorted[i] = r end
    table.sort(sorted, function(a, b)
        if order[a.state] ~= order[b.state] then return order[a.state] < order[b.state] end
        return a.feature < b.feature
    end)
    for _, r in ipairs(sorted) do
        lines[#lines + 1] = { left = ns:SignalHex(tones[r.state]) .. ns:Tr(words[r.state]) .. "|r  " .. r.name .. "  |cff9aa4b4" .. ns:Tr(r.feature) .. "|r",
            right = r.detail, tip = { r.name, ns:Tr(r.feature), r.detail } }
    end
    local title = format(ns:Tr("Live self-test: %d found, %d to wait for, %d missing"), c.ok, c.wait, c.missing)
    ns:ShowList("SelfTestLive", title, lines, "What this game client offers the newest features. Point at a line for all of it; \"wait\" needs a moment in the game (a death, the auction house, a group).", 640, 440, { rawTitle = true })
    return results
end
function ns:SelfTestCommand(text)
    local word = ns.Trim and ns.Trim(text or ""):lower() or ""
    if word == "live" then return ns:SelfTestLive() end
    if word == "cost" then                                          -- (17.0 speed) the Cost report (Check.lua)
        if ns.LoadOptions and ns:LoadOptions() and ns.SelfTestCost then return ns:SelfTestCost() end
        return
    end
    return ns:SelfTest()
end

------------------------------------------------------------------------------------------
-- Live acceptance (172): ticks saved per character, in ns.root.liveAcceptance[character][id] = true.
------------------------------------------------------------------------------------------
function ns.LiveAcceptanceTicks(create)
    local root = ns.root
    if type(root) ~= "table" then return nil end
    local all = root.liveAcceptance
    if type(all) ~= "table" then
        if not create then return nil end
        all = {}; root.liveAcceptance = all
    end
    local me = ns.CharKey and ns:CharKey() or "?"
    local ticks = all[me]
    if type(ticks) ~= "table" then
        if not create then return nil end
        ticks = {}; all[me] = ticks
    end
    return ticks
end
-- How many steps of `items` are ticked in `ticks`, and how many there are.
function ns.LiveAcceptanceProgress(items, ticks)
    local n, m = 0, 0
    for _, it in ipairs(items or {}) do
        m = m + 1
        if type(ticks) == "table" and ticks[it.id] == true then n = n + 1 end
    end
    return n, m
end
function ns.LiveAcceptanceToggle(id)
    if type(id) ~= "string" then return nil end
    local known = false
    for _, it in ipairs(ns.LIVE_ACCEPTANCE or {}) do if it.id == id then known = true; break end end
    if not known then return nil end
    local ticks = ns.LiveAcceptanceTicks(true)
    if not ticks then return nil end
    if ticks[id] then ticks[id] = nil else ticks[id] = true end
    return ticks[id] == true
end
function ns.LiveAcceptanceTitle()
    local n, m = ns.LiveAcceptanceProgress(ns.LIVE_ACCEPTANCE, ns.LiveAcceptanceTicks(false))
    return format(ns:Tr("Live acceptance: %d of %d checked"), n, m), n, m
end
function ns:ShowLiveAcceptance()
    local items = ns.LIVE_ACCEPTANCE or {}
    local w
    local function Lines()
        local ticks = ns.LiveAcceptanceTicks(false) or {}
        local lines, section = {}, nil
        for _, it in ipairs(items) do
            if it.section ~= section then
                section = it.section
                lines[#lines + 1] = { left = ns:AccentHex() .. section .. "|r" }
            end
            local done = ticks[it.id] == true
            local box = done and (ns:SignalHex("good") .. "[x]|r ") or "|cff9aa4b4[  ]|r "
            local id = it.id
            lines[#lines + 1] = { left = box .. (done and ("|cff9aa4b4" .. it.text .. "|r") or it.text), wrap = true, indent = 6,
                tip = { section, it.text },
                click = function()
                    ns.LiveAcceptanceToggle(id)
                    if w and w.SetLines then w:SetLines(Lines()); if w.title then w.title:SetText((ns.LiveAcceptanceTitle())) end end
                end }
        end
        if ns.LiveAcceptanceProgress(items, ticks) > 0 and ns.ConfirmLine then
            lines[#lines + 1] = ns.ConfirmLine(ns:Tr("Clear every tick on this character"), ns:Tr("Click again to clear them"), function()
                local current = ns.LiveAcceptanceTicks(false)
                if current then for _, it in ipairs(items) do current[it.id] = nil end end
            end, function() if w and w.SetLines then w:SetLines(Lines()); if w.title then w.title:SetText((ns.LiveAcceptanceTitle())) end end end)
        end
        return lines
    end
    w = ns:ShowList("LiveAcceptance", (ns.LiveAcceptanceTitle()), Lines(),
        "The release checks to do in the real game. Click a step to tick it; the ticks are kept for this character.", 640, 480, { rawTitle = true })
    return w
end

------------------------------------------------------------------------------------------
-- Report a problem (173): the last self-test, the probes and the acceptance progress. The error groups and the
-- changed settings are already in the report (the self-check and its own settings section). Names and types only.
------------------------------------------------------------------------------------------
function ns.SelfTestReportLines()
    local out = { "SELF-TEST (15.0)" }
    local r = ns.selfTestResults
    if type(r) == "table" and #r > 0 then
        local failed = {}
        for _, s in ipairs(r) do if not s.ok then failed[#failed + 1] = tostring(s.name) .. (s.err and (": " .. tostring(s.err):sub(1, 120)) or "") end end
        out[#out + 1] = format("  /fgui selftest: %d steps, %d failed%s", #r, #failed, ns.selfTestStop == "combat" and " (stopped by a fight)" or "")
        for i, f in ipairs(failed) do if i > 12 then out[#out + 1] = "    ..."; break end out[#out + 1] = "    " .. f end
    else
        out[#out + 1] = "  /fgui selftest: not run this session"
    end
    local live = ns.SelfTestLiveRun() or ns.selfTestLiveResults
    if live then
        local c = ns.SelfTestLiveCounts(live)
        out[#out + 1] = format("  /fgui selftest live: %d found, %d to wait for, %d missing", c.ok, c.wait, c.missing)
        for _, l in ipairs(ns.SelfTestLiveLines(live)) do out[#out + 1] = "  " .. l end
        local code = ns.SelfTestLiveCode(live)
        if code then out[#out + 1] = "  " .. code end
    else
        out[#out + 1] = "  /fgui selftest live: not run during a fight"
    end
    local n, m = ns.LiveAcceptanceProgress(ns.LIVE_ACCEPTANCE, ns.LiveAcceptanceTicks(false))
    out[#out + 1] = format("  Live acceptance on this character: %d of %d checked", n, m)
    if ns.StartupReportLine then local ok, line = pcall(ns.StartupReportLine); if ok and line then out[#out + 1] = "  " .. line end end
    return out
end
if ns.AddReportSection then ns.AddReportSection("selftest15", ns.SelfTestReportLines) end
