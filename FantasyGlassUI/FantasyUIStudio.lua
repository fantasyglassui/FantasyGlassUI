-- The 15.x tools' command (/fgui fg15 ...) and their API, and the stored layouts and display mode of the Studio.
-- (14.0) The old floating Rule Studio form is now the Alerts page of the settings window.
local _, ns = ...
local H, R, S, A = ns.roadmap, ns.nextRuntime, ns.fantasy15, ns.api
local U = {}
S.studio = U

function U.layout(id, panels)
    if not H.key(id) or type(panels) ~= "table" or #panels > 16 then return nil, "invalid layout" end
    local out, e = S.layoutCheck(panels, { least = 0.01 })          -- (14.0: the one layout check, FantasySentinel.lua)
    if not out then return nil, e end
    return S.put("layouts", id, out, 24)
end
function U.collisions(id)
    local t = S.store("layouts")
    local a = t and t[id]
    if not a then return nil, "unknown layout" end
    return S.overlaps(a)
end
function U.mode(mode)
    if mode ~= "normal" and mode ~= "streamer" and mode ~= "cinematic" then return nil, "invalid mode" end
    return S.put("studio", "mode", mode, 8)
end

local function printResult(v, e)
    if not v then
        H.say(e or "Unavailable")
        return
    end
    local n = 0
    local function visit(x, k, d)
        if n >= 40 then return end
        if type(x) == "table" and d < 3 then
            for key, val in pairs(x) do visit(val, k .. "." .. tostring(key), d + 1) end
        elseif type(x) ~= "table" then
            n = n + 1
            H.say(k .. ": " .. tostring(x))
        end
    end
    visit(v, "fg15", 0)
    if v == true then H.say("OK") end
end
-- (14.0) Alerts: the page in the settings window (Look and themes > Alerts), never in a fight.
U.ALERTS_PAGE = "look:Alerts"
function U.show()
    if R.inCombat() then return nil, "outside combat only" end
    if not ns.ToggleConfig then return nil, "Unavailable" end
    ns:ToggleConfig(U.ALERTS_PAGE)
    return true
end

local function command(arg)
    local cmd, rest = (arg or ""):match("^%s*(%S*)%s*(.-)%s*$")
    local a = {}
    for x in rest:gmatch("%S+") do a[#a + 1] = x end
    if cmd == "" or cmd == "rules" then
        printResult(U.show())
    elseif cmd == "enable" or cmd == "disable" then
        printResult(S.switch(a[1], cmd == "enable"))               -- (rules or atlas; out of a fight only)
    elseif cmd == "report" then
        if ns.PrintSafetyStatus then pcall(ns.PrintSafetyStatus, ns) end      -- (14.5) error-free sessions, errors, writes, windows
        printResult(S.report())
    elseif cmd == "list" then
        printResult(S.rules.list())
    elseif cmd == "remove" then
        printResult(S.rules.remove(a[1]))
    elseif cmd == "observe" then
        local k, label = rest:match("^(%S+)%s+(.+)$")
        printResult(S.atlas.here(k, label))
    elseif cmd == "atlas" then
        printResult(S.atlas.list(tonumber(a[1]), a[2]))
    elseif cmd == "inventory" then
        local ok, e = S.inventory.scan()
        if ok then printResult(S.inventory.summary()) else printResult(ok, e) end
    elseif cmd == "ledger" then
        if not S.market then return printResult(nil, "Unavailable") end
        printResult(S.market.statement())
    elseif cmd == "record" then
        if not S.market then return printResult(nil, "Unavailable") end
        printResult(S.market.record(a[1], tonumber(a[2]), tonumber(a[3]), tonumber(a[4])))
    elseif cmd == "coach" then
        printResult(S.coach.review(tonumber(a[1])))
    elseif cmd == "advisor" then
        printResult(S.advisor.recommend(tonumber(a[1]) or 30, a[2] or "gold"))
    elseif cmd == "library" then
        printResult(S.nexus.list(a[1]))
    elseif cmd == "backup" then
        printResult(S.backup(a[1]))
    elseif cmd == "restore" then
        printResult(S.restore(a[1]))
    else
        H.say("fg15: rules, enable rules|atlas, disable rules|atlas, list, remove ID, report, observe KIND LABEL, atlas MAP KIND, inventory, record KIND COPPER ITEM QTY, ledger, coach INDEX, advisor MINUTES GOAL, library, backup SECTION, restore SECTION")
    end
end
-- (the command lines keep single quotes: tests/fgui_dev/command_registry.lua reads them)
A.RegisterCommand('fg15', command, "15.x advisory tools; /fgui fg15 help")
A.RegisterToolWindow("Alerts", U.show, { id = "fgui:rules", category = "The add-on itself" })
A.Fantasy15 = {
    version = 1,
    Report = S.report,
    Recommend = S.advisor.recommend,
    Rules = { Save = S.rules.save, List = S.rules.list, Remove = S.rules.remove },
    Atlas = { Observe = S.atlas.observe, List = S.atlas.list, Grid = S.atlas.grid },
    Market = S.market and { Statement = S.market.statement, BreakEven = S.market.breakEven } or nil,
    Coach = { Review = S.coach.review },
    Inventory = { Summary = S.inventory.summary },
    Studio = { Layout = U.layout, Collisions = U.collisions },
    Nexus = { Register = S.nexus.negotiate, Publish = S.nexus.publish, List = S.nexus.list, Export = S.nexus.export },
}
