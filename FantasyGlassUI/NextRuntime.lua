-- (14.0) The extension runtime the newer modules share: values read only when the game lets them be read
-- (never a hidden one), timers and events with their own error counts that pause a part after three
-- errors in a row, jobs held back in a fight, and (at the end) the add-on's own widgets for their windows.
local _, ns = ...
local R = {}
ns.nextRuntime = R
local jobs, events, states = {}, {}, {}
local stateCount, dropped = 0, 0
local eventKinds, subscriptions = 0, 0
local eventHits = {}
local totals = { calls = 0, ms = 0, errors = 0 }
local refs = {}
local refreshDue
local function retain(key) refs[key] = (refs[key] or 0) + 1 end
local function release(key)
    refs[key] = (refs[key] or 1) - 1
    if refs[key] <= 0 then
        refs[key] = nil
        if states[key] then
            states[key] = nil
            stateCount = stateCount - 1
        end
    end
end
local frame = CreateFrame("Frame")
local unpack = unpack or rawget(table, "unpack")  -- (WoW is Lua 5.1: a global there; the tests run a newer Lua)
-- Only public, readable values cross extension boundaries. Never stringify a secret.
local function secret(v)
    if type(issecretvalue) == "function" then
        local ok, answer = pcall(issecretvalue, v)
        if not ok or answer ~= false then return true end
    end
    if type(v) == "table" and type(issecrettable) == "function" then
        local ok, answer = pcall(issecrettable, v)
        if not ok or answer ~= false then return true end
    end
    return false
end
function R.readable(v) return not secret(v) end
function R.field(t, k)
    if secret(t) or secret(k) or type(t) ~= "table" then return nil end
    local ok, v = pcall(function() return t[k] end)
    if ok and not secret(v) then return v end
end
function R.boolean(v)
    if not secret(v) and type(v) == "boolean" then return v end
end
local function public(v)
    if not secret(v) then return v end
end
function R.number(v)
    if secret(v) or type(v) ~= "number" or v ~= v or math.abs(v) == math.huge then return nil end
    return v
end
function R.string(v)
    if secret(v) or type(v) ~= "string" then return nil end
    return v
end
function R.ask(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d = pcall(fn, ...)
    if ok then return public(a), public(b), public(c), public(d) end
end
function R.now() return R.number(R.ask(GetTime)) or 0 end
local function millis() return R.number(R.ask(debugprofilestop)) or R.now() * 1000 end
function R.inCombat()
    if type(InCombatLockdown) ~= "function" then return true end
    local ok, v = pcall(InCombatLockdown)
    return not ok or R.boolean(v) ~= false
end
-- A mutation is allowed only on a readable, non-forbidden, explicitly unprotected frame.
-- Combat cleanup may use this only for addon-owned, nonsecure objects; not Blizzard frames.
function R.frameWritable(f, ownedCleanup)
    if (R.inCombat() and not ownedCleanup) or secret(f) or type(f) ~= "table" then return false end
    local forbidden = R.boolean(R.ask(R.field(f, "IsForbidden"), f))
    if forbidden ~= false then return false end
    local protected = R.boolean(R.ask(R.field(f, "IsProtected"), f))
    return protected == false
end
function R.frameRead(f, method) return R.ask(R.field(f, method), f) end
-- Plugin event arguments are scalar only; preserve nil slots and omit opaque objects.
function R.pluginArgs(...)
    local args = {}
    local n = math.min(select("#", ...), 32)
    for i = 1, n do
        local v = select(i, ...)
        if not secret(v) then
            local t = type(v)
            if t == "string" or t == "boolean" then
                args[i] = v
            elseif t == "number" then
                args[i] = R.number(v)
            end
        end
    end
    return unpack(args, 1, n)
end
-- Observation only: a tainted global is not proof of which addon caused it.
-- Do not try to overwrite, resecure, or otherwise repair Blizzard's globals.
function R.taintStatus()
    local out = {}
    for _, name in ipairs({ "UIParent", "WorldMapFrame", "CreateFrame", "InCombatLockdown", "hooksecurefunc" }) do
        local b = R.boolean(R.ask(issecurevariable, name))
        out[name] = b == true and "secure" or b == false and "insecure" or "unavailable"
    end
    return out
end
function R.capabilities()
    return {
        fishingLoot = type(IsFishingLoot) == "function",
        map = type(C_Map) == "table" and type(C_Map.GetBestMapForUnit) == "function" and type(C_Map.GetPlayerMapPosition) == "function",
        profiler = type(debugprofilestop) == "function",
        combat = type(InCombatLockdown) == "function",
        price = type(ns.PriceEntry) == "function",
    }
end
function R.position()
    local m = R.number(R.ask(C_Map and C_Map.GetBestMapForUnit, "player"))
    if not m or m <= 0 then return nil end
    local p = R.ask(C_Map and C_Map.GetPlayerMapPosition, m, "player")
    if secret(p) or type(p) ~= "table" then return m end
    local x, y
    local xy = R.field(p, "GetXY")
    if type(xy) == "function" then
        x, y = R.ask(xy, p)
    else
        x, y = R.field(p, "x"), R.field(p, "y")
    end
    x, y = R.number(x), R.number(y)
    if not x or not y or x < 0 or y < 0 or x > 1 or y > 1 or (x == 0 and y == 0) then return m end
    return m, x, y
end
function R.copy(v, depth, seen)
    if secret(v) then return nil end
    local t = type(v)
    if t == "number" then return R.number(v) end
    if t == "string" or t == "boolean" then return v end
    if t ~= "table" or (depth or 0) >= 8 then return nil end
    seen = seen or {}
    if seen[v] then return nil end
    seen[v] = true
    local out = {}
    local n = 0
    -- Raw iteration avoids __pairs callbacks supplied by third-party tables.
    -- Discard the entire table if iteration is denied; never retain a partial restricted table.
    local key
    while n < 10000 do
        local ok, k, x = pcall(next, v, key)
        if not ok then
            seen[v] = nil
            return nil
        end
        if secret(k) then
            seen[v] = nil
            return nil
        end
        if k == nil then break end
        key = k
        n = n + 1
        if type(k) == "string" or R.number(k) then out[k] = R.copy(x, (depth or 0) + 1, seen) end
    end
    if n == 10000 then
        local ok, k = pcall(next, v, key)
        if not ok or secret(k) or k ~= nil then seen[v] = nil; return nil end
    end
    seen[v] = nil
    return out
end
local function state(key)
    if not states[key] then
        if stateCount >= 4096 then
            dropped = dropped + 1
            return nil
        end
        states[key] = { calls = 0, ms = 0, worst = 0, errors = 0, streak = 0 }
        stateCount = stateCount + 1
    end
    return states[key]
end
function R.invoke(key, fn, ...)
    if not R.string(key) or #key > 256 then return false, "invalid callback key" end
    local s = state(key)
    if not s then return false, "callback diagnostic capacity" end
    if s.disabled then return false, "circuit open" end
    local t = millis()
    local ok, a, b, c = pcall(fn, ...)
    local ms = math.max(0, millis() - t)
    totals.calls = totals.calls + 1
    totals.ms = totals.ms + ms
    s.calls = s.calls + 1
    s.ms = s.ms + ms
    s.worst = math.max(s.worst, ms)
    if ns.perfOn and ns.PerfAdd then pcall(ns.PerfAdd, ns, "Next: " .. key, ms) end
    if ok then
        s.streak = 0
        return true, a, b, c
    end
    totals.errors = totals.errors + 1
    s.errors = s.errors + 1
    s.streak = s.streak + 1
    s.lastError = R.string(a) or "callback failed"
    if s.streak >= 3 then
        s.disabled = true
        if ns.PrintRaw then pcall(ns.PrintRaw, ns, "Extension paused: " .. key) end
    end
    return false, s.lastError
end
function R.forget(key)
    if R.string(key) and not refs[key] and states[key] then
        states[key] = nil
        stateCount = stateCount - 1
        return true
    end
end
function R.eventCounts() return R.copy(eventHits) end
function R.reset(key)
    if R.string(key) and states[key] then
        states[key].disabled = nil
        states[key].streak = 0
        if refreshDue then refreshDue() end
        return true
    end
end
function R.stats() return R.copy(states) end
function R.lifecycle()
    local subscriptions, eventCount = 0, 0
    for _, list in pairs(events) do
        eventCount = eventCount + 1
        subscriptions = subscriptions + #list
    end
    return {
        jobs = #jobs,
        events = eventCount,
        subscriptions = subscriptions,
        callbackRecords = stateCount,
        capacityDenials = dropped,
        calls = totals.calls,
        ms = totals.ms,
        errors = totals.errors,
    }
end

local cursor, nextDue = 0, math.huge
refreshDue = function()
    nextDue = math.huge
    for _, j in ipairs(jobs) do
        if not (states[j.key] and states[j.key].disabled) and j.due < nextDue then nextDue = j.due end
    end
end
-- Arm before publishing the first job. If registration fails there is no
-- orphan job or retained diagnostic key for the caller to clean up.
local function arm()
    local ok, accepted = pcall(frame.SetScript, frame, "OnUpdate", R.tick)
    if not ok or secret(accepted) or accepted == false then error("extension timer driver unavailable") end
end
function R.tick()
    local now = R.now()
    if now < nextDue then return end
    local start = millis()
    local visited, ran = 0, 0
    local cap = #jobs
    while #jobs > 0 and visited < cap and visited < 32 and (visited == 0 or millis() - start < 2) do
        cursor = cursor % #jobs + 1
        local j = jobs[cursor]
        visited = visited + 1
        if now >= j.due and not (states[j.key] and states[j.key].disabled) and (not j.outOfCombat or not R.inCombat()) then
            j.due = now + j.interval
            ran = ran + 1
            R.invoke(j.key, j.fn, now)
        end
    end
    -- A saturated pass is likely to have more work immediately. Avoid a second scan
    -- on the hot path; the next unsaturated pass establishes the idle deadline.
    if visited > 0 and ran == visited and #jobs > 0 then nextDue = now else refreshDue() end
end
function R.every(key, seconds, fn, outOfCombat)
    assert(R.string(key) and #key <= 256 and type(fn) == "function" and R.number(seconds) and seconds >= 0.05, "invalid job")
    assert(#jobs < 128, "job limit")
    local owner = ns.startingModule
    local j = { key = key, interval = seconds, fn = fn, due = R.now() + seconds, outOfCombat = outOfCombat }
    if owner then j.fn = function(...) if not (ns.featureStopped and ns.featureStopped[owner]) then return fn(...) end end end
    if #jobs == 0 then arm() end
    jobs[#jobs + 1] = j
    if j.due < nextDue then nextDue = j.due end
    retain(key)
    local function cancel()
        for i, v in ipairs(jobs) do
            if v == j then
                table.remove(jobs, i)
                release(key)
                if i <= cursor then cursor = math.max(0, cursor - 1) end
                refreshDue()
                if #jobs == 0 then pcall(frame.SetScript, frame, "OnUpdate", nil) end
                return true
            end
        end
        return false
    end
    if ns.TrackStartupResource and key:sub(1, 7) ~= "plugin:" then ns:TrackStartupResource(function() cancel(); return true end) end
    return cancel
end
-- Restricted events in the repository's Forever 1.60.1 API snapshot.
local restrictedEvents = {
    COMBAT_LOG_APPLY_FILTER_SETTINGS = true,
    COMBAT_LOG_EVENT = true,
    COMBAT_LOG_EVENT_UNFILTERED = true,
    COMBAT_LOG_REFILTER_ENTRIES = true,
    UNIT_PING_PIN_ADDED = true,
    UNIT_PING_PIN_REMOVED = true,
}
function R.subscribe(key, event, fn)
    assert(R.string(key) and #key <= 256 and R.string(event) and event:match("^[A-Z0-9_]+$") and type(fn) == "function", "invalid event")
    if restrictedEvents[event] then return nil, "event restricted by Forever" end
    local list = events[event]
    if subscriptions >= 512 then return nil, "total subscription limit" end
    if not list then
        if eventKinds >= 128 then return nil, "event kind limit" end
        local ok, accepted = pcall(frame.RegisterEvent, frame, event)
        if not ok or secret(accepted) or accepted == false then return nil, "unsupported event" end
        list = {}
        events[event] = list
        eventKinds = eventKinds + 1
        eventHits[event] = 0
    end
    if #list >= 64 then return nil, "subscriber limit" end
    local owner = ns.startingModule
    local e = { key = key, fn = fn, active = true }
    if owner then e.fn = function(...) if not (ns.featureStopped and ns.featureStopped[owner]) then return fn(...) end end end
    list[#list + 1] = e
    subscriptions = subscriptions + 1
    retain(key)
    -- Revoke the callback immediately, even when the client refuses to unregister.
    -- Keep an empty registration as a retryable tombstone; a later subscriber can
    -- reuse it without issuing another RegisterEvent call.
    local pendingRemoval = false
    local function detach()
        if events[event] ~= list or #list > 0 then pendingRemoval = false; return true end
        local ok, removed = pcall(frame.UnregisterEvent, frame, event)
        if not ok or secret(removed) or removed == false then pendingRemoval = true; return false end
        events[event] = nil
        eventKinds = eventKinds - 1
        eventHits[event] = nil
        pendingRemoval = false
        return true
    end
    local function cancel()
        if not e.active then
            if pendingRemoval then return detach() end
            return false
        end
        e.active = false
        subscriptions = subscriptions - 1
        release(key)
        for i, v in ipairs(list) do
            if v == e then table.remove(list, i); break end
        end
        if #list == 0 then return detach() end
        return true
    end
    if ns.TrackStartupResource and key:sub(1, 7) ~= "plugin:" then
        ns:TrackStartupResource(function()
            if not e.active and not pendingRemoval then return true end
            return cancel()
        end)
    end
    return cancel
end
frame:SetScript("OnEvent", function(_, event, ...)
    local list = events[event]
    if not list or #list == 0 then return end
    eventHits[event] = math.min(1e12, (eventHits[event] or 0) + 1)
    local snapshot = { unpack(list) }
    for _, e in ipairs(snapshot) do
        if e.active then R.invoke(e.key, e.fn, event, ...) end
    end
end)

-- (14.0) The add-on's own widgets for the windows of these modules: its button plates, text boxes,
-- switches and scroll track, a dressed window with the title in the accent on its title plate and an X.
-- So the theme and its family, Starcut, Larger text, high contrast and Reduce motion reach them as they
-- reach the list windows. Where the kit is missing (the dev checks' bare client) a plain frame stands in.
local K = {}
R.kit = K
local function kit(name) return type(ns[name]) == "function" end
function K.text(parent, size, title)
    local fs
    if kit("NewText") then
        fs = ns:NewText(parent, size, "LEFT", title)
    else
        fs = parent:CreateFontString(nil, "OVERLAY")
    end
    return fs
end
-- A plate with `label` on it (translated by the kit); onClick(self, mouseButton).
function K.button(parent, label, w, h, onClick)
    if kit("CreateButton") then return ns:CreateButton(parent, label, w, h, onClick) end
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(w, h)
    if b.SetText then b:SetText(label) end
    if onClick then b:SetScript("OnClick", onClick) end
    return b
end
function K.edit(parent, w, h, hint)
    local eb
    if kit("CreateEditBox") then
        eb = ns:CreateEditBox(parent, w, h, hint)
    else
        eb = CreateFrame("EditBox", nil, parent)
        eb:SetSize(w, h)
        eb:SetAutoFocus(false)
    end
    return eb
end
-- A text box's own script added to the kit's (which shows and hides the hint), not put in its place.
function K.onEdit(eb, script, fn)
    if eb.HookScript then eb:HookScript(script, fn) else eb:SetScript(script, fn) end
end
-- An on/off switch; onChange(on) after a click.
function K.switch(parent, label, checked, onChange)
    if kit("CreateCheckbox") then return ns:CreateCheckbox(parent, label, checked, onChange) end
    local c = CreateFrame("CheckButton", nil, parent)
    c:SetChecked(checked)
    c:SetScript("OnClick", function(self)
        local on = R.boolean(R.frameRead(self, "GetChecked"))
        if on ~= nil and onChange then onChange(on) end
    end)
    return c
end
-- A row's glow under the mouse, in the accent.
function K.highlight(row)
    if not kit("Paint") or not ns.FLAT then return end
    local hl = row:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetTexture(ns.FLAT)
    ns:Paint(hl, "SetVertexColor", "@accent", 0.14)
end
-- A scrolling sheet: the area, the sheet to fill, and area:SetContentHeight(h).
function K.scroll(parent, w, h)
    if kit("ScrollArea") then return ns:ScrollArea(parent, w, h) end
    local area = CreateFrame("ScrollFrame", nil, parent)
    area:SetSize(w, h)
    local sheet = CreateFrame("Frame", nil, area)
    sheet:SetSize(w, 1)
    area:SetScrollChild(sheet)
    function area:SetContentHeight(v) sheet:SetHeight(math.max(1, v)) end
    return area, sheet
end
-- A window of ours: dressed, on the dialog layer, kept on the screen, dragged by any free part (never
-- while a fight could make it unsafe), closed with its X or Escape. `key` names it (a global name is
-- needed for Escape); title is translated here.
function K.window(key, w, h, title)
    local started = ns.VisualProfileBegin and ns.VisualProfileBegin()
    local name = "FantasyGlassUIPanel" .. key
    local f = CreateFrame("Frame", name, UIParent, ns.template)
    f:SetSize(w, h)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true)
    if ns.api and ns.api.Style then ns.api.Style(f) end
    if kit("TitlePlate") then ns:TitlePlate(f, 34) end
    f:EnableMouse(true)
    f:SetMovable(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", function(self) if R.frameWritable(self) then self:StartMoving() end end)
    local function stopDrag(self) if R.frameWritable(self, true) then self:StopMovingOrSizing() end end
    f:SetScript("OnDragStop", stopDrag)
    if f.HookScript then f:HookScript("OnHide", stopDrag) end
    if kit("KeepPlace") then ns:KeepPlace(f, "Panel:" .. key) end
    if type(UISpecialFrames) == "table" then
        local found = false
        for _, existing in ipairs(UISpecialFrames) do if existing == name then found = true; break end end
        if not found then ns.GameInsert(UISpecialFrames, "UISpecialFrames", name) end
    end
    local t = K.text(f, 14, true)
    t:SetPoint("TOPLEFT", 14, -12)
    if kit("Paint") then ns:Paint(t, "SetTextColor", "@accent") end
    t:SetText(ns.Tr and ns:Tr(title) or title)
    local x = K.button(f, "X", 22, 20, function()
        if not R.frameWritable(f, true) then return end
        if kit("FadeClose") and not R.inCombat() then ns:FadeClose(f) else f:Hide() end
    end)
    x:SetPoint("TOPRIGHT", -8, -8)
    if kit("ButtonTip") then ns:ButtonTip(x, ns.Tr and ns:Tr("Close") or "Close") end
    if t.SetWordWrap then t:SetWordWrap(false) end
    if t.SetMaxLines then t:SetMaxLines(1) end
    t:SetPoint("TOPRIGHT", x, "TOPLEFT", -8, -4)
    x.suiNavLabel = ns.Tr and ns:Tr("Close") or "Close"
    f.title, f.close = t, x
    if ns.RegisterOwnedKeyWindow then ns.RegisterOwnedKeyWindow(f) end
    if started and ns.VisualProfileEnd then ns.VisualProfileEnd("Tool window construction", started) end
    return f
end
