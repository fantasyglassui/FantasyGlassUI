-- Alerts (14.0; the owner's Rule Studio): declarative, allowlisted, data-only notification rules. A rule is
-- "when this number is below/at most/above/at least/exactly that, tell me this, at most every N seconds".
-- No executable imports or gameplay actions; nothing is checked in a fight; nothing runs until the player
-- switches Alerts on. The page that builds them is FantasyGlassUI_Options/AlertsPage.lua.
local _, ns = ...
local H, R, S = ns.roadmap, ns.nextRuntime, ns.fantasy15
local Q = {}
S.rules = Q
local function T(s) return ns.Tr and ns:Tr(s) or s end

local last = {}
local comparisons = {
    lt = function(a, b) return a < b end,
    le = function(a, b) return a <= b end,
    gt = function(a, b) return a > b end,
    ge = function(a, b) return a >= b end,
    eq = function(a, b) return a == b end,
}
-- (14.0) the words for each, in the order the page steps through them
Q.OPS = { { "lt", "below" }, { "le", "at most" }, { "gt", "above" }, { "ge", "at least" }, { "eq", "exactly" } }
Q.COOLDOWNS = { 5, 10, 30, 60, 300, 900, 3600 }

-- Another add-on's number for alerts (it joins the one list of sources in FantasySentinel.lua).
function Q.provider(key, fn)
    if type(fn) ~= "function" then return nil, "invalid provider" end
    return S.source(key, { read = fn })
end
function Q.sources()
    local a = S.sourceList()
    table.sort(a)
    return a
end

function Q.save(id, def)
    if not R.readable(def) then return nil, "invalid rule" end
    if type(def) ~= "table" then return nil, "invalid rule" end
    local ok, enabled = pcall(function() return def.enabled end)
    if not ok or not R.readable(enabled) or (enabled ~= nil and type(enabled) ~= "boolean") then return nil, "invalid rule" end
    def = R.copy(def)
    if not H.key(id) or not R.readable(def) or type(def) ~= "table" or not H.key(R.field(def, "source")) or not H.key(R.field(def, "op"))
        or not S.sourceInfo(def.source) or not comparisons[def.op] or not R.number(def.threshold) or not H.str(def.message, 160)
        or not H.num(def.cooldown, 5, 3600) then
        return nil, "invalid rule"
    end
    local saved, e = S.put("rules", id, { source = def.source, op = def.op, threshold = def.threshold, message = def.message,
                                          cooldown = def.cooldown, enabled = def.enabled ~= false }, 64)
    if saved then last[id] = nil end
    return saved, e
end
function Q.list() return R.copy(S.store("rules") or {}) end
function Q.remove(id)
    local t = S.store("rules")
    if t and H.key(id) then
        t[id] = nil
        last[id] = nil
        return true
    end
end

-- (14.0) Where an alert is said: a notification if the player has them on, else a speech note if those are
-- on, else a line in chat. (Outside the game's settings, as in the developer tests, the API's notice.)
function Q.deliver(message)
    local title = T("Alerts")
    local db = type(ns.db) == "table" and ns.db or nil
    if not db then
        H.alert(title, message)
        return "toast"
    end
    if db.toasts and ns.Toast then
        pcall(ns.Toast, ns, nil, title, message, "!")
        return "toast"
    end
    if ns.SpeechNotePush and ns.SpeechNotePush({ kind = "alert", name = title, text = message }) then return "note" end
    if ns.Print then ns:Print("Alert: %s", message) else H.say(title .. ": " .. message) end
    return "chat"
end

function Q.evaluate(now)
    if not S.flag("rules") or R.inCombat() then return 0 end      -- (14.0: never in a fight, even when asked directly)
    now = R.number(now) or R.now()
    local values = {}
    local n = 0
    for id, d in pairs(Q.list()) do
        if type(d) == "table" and d.enabled == true and S.sourceInfo(d.source) and comparisons[d.op] and R.number(d.threshold)
            and H.num(d.cooldown, 5, 3600) and H.str(d.message, 160) then
            if values[d.source] == nil then values[d.source] = S.read(d.source) or false end
            local v = values[d.source]
            if v ~= false and comparisons[d.op](v, d.threshold) and (not last[id] or now - last[id] >= d.cooldown) then
                last[id] = now
                Q.deliver(d.message)
                n = n + 1
            end
        end
    end
    return n
end
H.register("fg15rules", { start = function(own)
    local cancel = H.job("fg15rules", 2, Q.evaluate, false)
    if not cancel then return false end
    own(cancel)
    return true
end })

-- (14.0) Watching: the switch at the top of the Alerts page and /fgui fg15 enable|disable rules.
function Q.watching() return S.flag("rules") == true end
function Q.watch(on) return S.switch("rules", on == true) end
-- After a reload, Alerts the player switched on watch again (once out of a fight).
local stopLogin, stopCalm
local function resume()
    if R.inCombat() then return end
    S.resume("rules")
    if stopLogin then stopLogin(); stopLogin = nil end
    if stopCalm then stopCalm(); stopCalm = nil end
end
stopLogin = R.subscribe("fg15rules:resume", "PLAYER_ENTERING_WORLD", resume)
stopCalm = R.subscribe("fg15rules:resume", "PLAYER_REGEN_ENABLED", resume)

-- (14.0) The page's helpers. A draft is a rule as the player types it: the number in the source's own unit
-- (gold, not copper). Each turns into a saved rule through Q.save, which checks everything again.
function Q.opName(op)
    for _, o in ipairs(Q.OPS) do if o[1] == op then return o[2] end end
    return op
end
function Q.cooldownName(s)
    s = R.number(s) or 0
    if s >= 3600 and s % 3600 == 0 then return (T("%d h")):format(s / 3600) end
    if s >= 60 and s % 60 == 0 then return (T("%d min")):format(s / 60) end
    return (T("%d s")):format(s)
end
function Q.newId()
    local have = Q.list()
    local i = 1
    while have["alert" .. i] do i = i + 1 end
    return "alert" .. i
end
-- A draft as a rule to save; or nil and what to put right, in the player's words.
function Q.fromDraft(d)
    if type(d) ~= "table" then return nil, "Unavailable" end
    local src = S.sourceInfo(d.source)
    if not src then return nil, "Choose what to watch." end
    if not comparisons[d.op] then return nil, "Choose below, at most, above, at least or exactly." end
    local number = R.number(tonumber(d.number))
    if not number then return nil, "Type a number." end
    local message = R.string(d.message) and d.message:gsub("^%s+", ""):gsub("%s+$", "") or ""
    if message == "" then return nil, "Type what to tell you." end
    if #message > 160 then return nil, "The message is too long (160 letters at most)." end
    if message:find("[%c|]") then return nil, "The message can't have a vertical bar or a line break." end
    if not H.num(d.cooldown, 5, 3600) then return nil, "Choose how often at most." end
    return { source = d.source, op = d.op, threshold = number * src.scale, message = message, cooldown = d.cooldown, enabled = d.enabled ~= false }
end
-- A saved rule as a draft for the page.
function Q.toDraft(rule)
    local src = type(rule) == "table" and S.sourceInfo(rule.source)
    if not src then return nil end
    local number = R.number(rule.threshold)
    return { source = rule.source, op = rule.op, number = number and ("%g"):format(number / src.scale) or "", message = rule.message,
             cooldown = rule.cooldown, enabled = rule.enabled ~= false }
end
-- Would it fire right now? true or false, and the value now; nil when the game does not say.
function Q.wouldFire(rule)
    if type(rule) ~= "table" or not comparisons[rule.op] or not R.number(rule.threshold) then return nil end
    local v = S.read(rule.source)
    if not v then return nil end
    return comparisons[rule.op](v, rule.threshold), v
end
-- The line under the builder: what the number is now and whether this would fire.
function Q.nowLine(rule)
    local src = type(rule) == "table" and S.sourceInfo(rule.source)
    if not src then return T("Would this fire right now? Choose what to watch first.") end
    local fire, v = Q.wouldFire(rule)
    if fire == nil then return (T("Would this fire right now? %s can't be read right now.")):format(T(src.label)) end
    local unit = src.unit and (" " .. T(src.unit)) or ""
    local key = fire and "Would this fire right now? Yes: %s is %s%s." or "Would this fire right now? No: %s is %s%s."
    return (T(key)):format(T(src.label), S.showValue(rule.source, v) or "?", unit)
end
-- One saved rule as a sentence, for the list.
function Q.sentence(rule)
    local src = type(rule) == "table" and S.sourceInfo(rule.source)
    if not src then return T("Unavailable") end
    local d = Q.toDraft(rule)
    local unit = src.unit and (" " .. T(src.unit)) or ""
    return (T("When %s is %s %s%s: \"%s\" (at most every %s)")):format(T(src.label), T(Q.opName(rule.op)), d.number, unit, rule.message,
                                                                       Q.cooldownName(rule.cooldown))
end
-- On or off, one alert: saved again through the same checks.
function Q.setEnabled(id, on)
    local rule = Q.list()[id]
    if type(rule) ~= "table" then return nil, "invalid rule" end
    rule.enabled = on == true
    return Q.save(id, rule)
end
-- Ready-made alerts to start from (filled into the builder; saved only when the player adds them).
Q.STARTERS = {
    { name = "Bags nearly full", source = "bags", op = "le", number = "3", message = "Your bags are nearly full", cooldown = 300 },
    { name = "Low frame rate", source = "fps", op = "lt", number = "20", message = "Your frame rate is low", cooldown = 60 },
    { name = "Gold goal reached", source = "gold", op = "ge", number = "1000", message = "You reached your gold goal", cooldown = 3600 },
}
