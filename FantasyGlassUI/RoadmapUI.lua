-- Opt-in dashboard, plugin SDK and slash commands. Load after RoadmapPlanner.lua.
local _, ns = ...
local H, R, A = ns.roadmap, ns.nextRuntime, ns.api
local U = {}
H.ui = U
local widgets = {}
local panel, rows
local drag
local function keys()
    local s = H.store("settings")
    if not s then return {} end
    if type(s.widgets) ~= "table" then
        s.widgets = { "performance", "market", "fishing", "world", "combat", "planner" }
    end
    return s.widgets
end
function U.widget(id, label, fn)
    if not H.key(id) or not H.str(label, 80) or type(fn) ~= "function" or widgets[id] or H.count(widgets) >= 64 then
        return nil, "invalid widget"
    end
    widgets[id] = { label = label, fn = fn }
    return function()
        if widgets[id] then
            widgets[id] = nil
            if R.forget then R.forget("roadmap:widget:" .. id) end
            return true
        end
    end
end
function U.layout(list)
    if type(list) ~= "table" or #list > 16 then return nil, "invalid layout" end
    local a, seen = {}, {}
    for _, id in ipairs(list) do
        if not widgets[id] or seen[id] then return nil, "unknown or duplicate widget" end
        a[#a + 1] = id
        seen[id] = true
    end
    local s = H.store("settings")
    if not s then return nil, "storage unavailable" end
    s.widgets = a
    return true
end
function U.move(from, to)
    local a = R.copy(keys())
    if not H.id(from) or not H.id(to) or not a[from] or not a[to] then return nil, "invalid positions" end
    table.insert(a, to, table.remove(a, from))
    return U.layout(a)
end
function U.export() return table.concat(keys(), ",") end
function U.import(text)
    text = H.str(text, 1024)
    if not text then return nil, "invalid layout text" end
    local a = {}
    for id in (text .. ","):gmatch("(.-),") do a[#a + 1] = id end
    return U.layout(a)
end
function U.snapshot()
    local out = {}
    for _, id in ipairs(keys()) do
        local w = widgets[id]
        if w then
            local ok, v = R.invoke("roadmap:widget:" .. id, w.fn)
            out[#out + 1] = {
                id = id,
                label = w.label,
                text = ok and (R.string(v) or "No data") or "Widget paused or unavailable",
            }
        end
    end
    return out
end
local function refresh()
    if not panel or R.inCombat() then return end
    local data = U.snapshot()
    for i, row in ipairs(rows) do
        local v = data[i]
        if v then
            row.index = i
            row.text:SetText(v.label .. ": " .. v.text)
            row:Show()
        else
            row:Hide()
        end
    end
end
function U.show()
    if R.inCombat() then return nil, "outside combat only" end
    if not panel then
        panel = CreateFrame("Frame", nil, UIParent, ns.template)
        panel:SetSize(620, 565)
        panel:SetPoint("CENTER")
        panel:SetFrameStrata("DIALOG")
        panel:SetClampedToScreen(true)
        panel:EnableMouse(true)
        panel:SetMovable(true)
        A.Style(panel)
        local header = panel:CreateFontString(nil, "OVERLAY")
        header:SetPoint("TOPLEFT", 14, -12)
        A.StyleText(header, 16, true)
        header:SetText(ns.Tr and ns:Tr("Fantasy Glass 14.x Dashboard") or "Fantasy Glass 14.x Dashboard")
        local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT")
        local move = CreateFrame("Button", nil, panel)
        move:SetPoint("TOPLEFT", 10, -4)
        move:SetSize(400, 28)
        move:RegisterForDrag("LeftButton")
        move:SetScript("OnDragStart", function()
            if R.frameWritable(panel) then panel:StartMoving() end
        end)
        move:SetScript("OnDragStop", function()
            if R.frameWritable(panel, true) then panel:StopMovingOrSizing() end
        end)
        rows = {}
        for i = 1, 16 do
            local row = CreateFrame("Button", nil, panel)
            row:SetPoint("TOPLEFT", 12, -38 - (i - 1) * 29)
            row:SetSize(596, 28)
            row:RegisterForDrag("LeftButton")
            row.text = row:CreateFontString(nil, "OVERLAY")
            row.text:SetPoint("LEFT", 4, 0)
            row.text:SetWidth(585)
            row.text:SetJustifyH("LEFT")
            A.StyleText(row.text, 12)
            row:SetScript("OnDragStart", function(self)
                if not R.inCombat() then drag = self.index end
            end)
            row:SetScript("OnDragStop", function()
                if drag and not R.inCombat() then
                    for j, r in ipairs(rows) do
                        if R.boolean(R.frameRead(r, "IsShown")) == true and R.boolean(R.frameRead(r, "IsMouseOver")) == true then
                            U.move(drag, j)
                            break
                        end
                    end
                end
                drag = nil
                refresh()
            end)
            rows[i] = row
        end
        local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        b:SetPoint("BOTTOMRIGHT", -12, 12)
        b:SetSize(100, 22)
        b:SetText(ns.Tr and ns:Tr("Refresh") or "Refresh")
        b:SetScript("OnClick", refresh)
        A.OnThemeChanged(function()
            A.Style(panel)
            A.StyleText(header, 16, true)
            for _, row in ipairs(rows) do A.StyleText(row.text, 12) end
        end)
        panel:SetScript("OnShow", refresh)
        panel:Hide()
    end
    panel:Show()
    refresh()
    return true
end
U.widget("performance", "Performance", function()
    local p = H.performance()
    return string.format("%s | FPS %.0f | interval x%d", p.mode, p.fps or 0, p.factor)
end)
U.widget("market", "Market", function() return "Use /fgui fg14 watch ITEM LOW HIGH or trend ITEM DAYS" end)
U.widget("fishing", "Fishing", function()
    local a = H.gather.rank()
    if not a[1] then return "No recorded fishing loot" end
    return string.format("Map %d: %.0f copper/window (%d windows)", a[1].map, a[1].copperPerWindow, a[1].windows)
end)
U.widget("world", "World", function() return #H.world.list() .. " recorded locations" end)
U.widget("combat", "Combat", function() return #H.combat.history() .. " retained encounters" end)
U.widget("planner", "Planner", function()
    local p = H.planner.recommend(30, "gold")
    return p and string.format("%d minutes | %.0f estimated copper", p.minutes, p.gold) or "No recommendations"
end)
-- Event notifications are opt-in, no protected actions. User supplies formatter and event.
function H.notify(key, event, formatter, cooldown)
    if not H.key(key) or type(formatter) ~= "function" or not H.num(cooldown, 5, 86400) then
        return nil, "invalid notification"
    end
    local last = -math.huge
    return R.subscribe("roadmap:notify:" .. key, event, function(...)
        if R.now() - last < cooldown then return end
        local message = H.str(formatter(R.pluginArgs(...)), 200)
        if message then
            last = R.now()
            H.alert("Fantasy Glass", message)
        end
    end)
end
-- Versioned SDK, read-only snapshots and explicit registration; not a security sandbox.
local SDK = { version = 1 }
A.Roadmap = SDK
SDK.Capabilities = R.capabilities
SDK.Modules = H.modules
SDK.Diagnostics = function() return H.performance() end
SDK.Conflicts = H.conflicts
SDK.Memory = H.memory
SDK.CheckCompatibility = function()
    local c = R.capabilities()
    return {
        apiVersion = A.version,
        extensionVersion = A.Extensions.version,
        roadmapVersion = SDK.version,
        capabilities = c,
        conflicts = H.conflicts(),
    }
end
SDK.RegisterProvider = H.provider
SDK.Read = H.read
SDK.Providers = H.providers
SDK.RegisterWidget = U.widget
SDK.RegisterNotification = H.notify
SDK.RegisterModule = H.register
SDK.RegisterPlugin = A.Extensions.RegisterPlugin
SDK.World = H.world
SDK.Market = H.market
SDK.Gathering = H.gather
SDK.Combat = H.combat
SDK.Planner = H.planner
H.provider("performance", function() return H.performance() end)
H.provider("world", H.world.list)
H.provider("fishing", H.gather.rank)
H.provider("encounters", H.combat.history)
H.provider("recommend", H.planner.recommend)
local function report(ok, err)
    if ok == nil or ok == false then
        H.say(err or "Operation unavailable")
    else
        H.say("OK")
    end
end
local function dump(v, depth)
    depth = depth or 0
    if type(v) ~= "table" then
        H.say(tostring(v))
        return
    end
    local n = 0
    for k, x in pairs(v) do
        n = n + 1
        if n > 20 then
            H.say("… more entries")
            break
        end
        if type(x) == "table" and depth < 2 then
            H.say(tostring(k) .. ":")
            dump(x, depth + 1)
        elseif type(x) ~= "table" then
            H.say(tostring(k) .. ": " .. tostring(x))
        end
    end
end
local function command(arg)
    if R.inCombat() then
        H.say("Roadmap commands are available outside combat.")
        return
    end
    local cmd, rest = (arg or ""):match("^%s*(%S*)%s*(.-)%s*$")
    local a = {}
    for s in rest:gmatch("%S+") do a[#a + 1] = s end
    if cmd == "" or cmd == "dashboard" then
        report(U.show())
    elseif cmd == "start" then
        report(H.start())
        report(H.enable("market"))
        report(H.enable("combat"))
    elseif cmd == "stop" then
        report(H.disable("combat"))
        report(H.disable("market"))
        H.stop()
    elseif cmd == "mode" then
        local v, e = H.performance(a[1])
        if v then
            dump({ mode = v.mode, factor = v.factor })
        else
            report(nil, e)
        end
    elseif cmd == "enable" then
        report(H.enable(a[1]))
    elseif cmd == "disable" then
        report(H.disable(a[1]))
    elseif cmd == "recover" then
        report(H.recover(a[1]))
    elseif cmd == "backup" then
        report(H.backup())
    elseif cmd == "restore" then
        report(H.restore())
    elseif cmd == "status" then
        dump(H.modules())
    elseif cmd == "perf" then
        dump(H.performance())
    elseif cmd == "memory" then
        local v, e = H.memory()
        if v then
            dump(v)
        else
            report(nil, e)
        end
    elseif cmd == "conflicts" then
        dump(H.conflicts())
    elseif cmd == "heal" then
        H.say("Automatic one-time recovery: " .. tostring(H.recovery(a[1] == "on")))
    elseif cmd == "compat" then
        dump(SDK.CheckCompatibility())
    elseif cmd == "observe" then
        local kind, id, label = rest:match("^(%w+)%s+(%d+)%s+(.+)$")
        report(H.world.here(kind, tonumber(id), label))
    elseif cmd == "world" then
        dump(H.world.list(tonumber(a[1]), a[2]))
    elseif cmd == "routeimport" then
        report(H.world.import(rest))
    elseif cmd == "routeexport" then
        local v, e = H.world.export(a[1])
        H.say(v or e)
    elseif cmd == "watch" then
        report(H.market.watch(tonumber(a[1]), tonumber(a[2]), tonumber(a[3])))
    elseif cmd == "unwatch" then
        report(H.market.unwatch(tonumber(a[1])))
    elseif cmd == "trend" then
        local v, e = H.market.trend(tonumber(a[1]), tonumber(a[2]) or 7)
        if v then
            dump(v)
        else
            report(nil, e)
        end
    elseif cmd == "chart" then
        local v, e = H.market.chart(tonumber(a[1]))
        if v then
            H.say(v.label)
            for _, row in ipairs(v.rows) do H.say(row) end
        else
            report(nil, e)
        end
    elseif cmd == "supply" then
        local v, e = H.market.supply(tonumber(a[1]))
        if v then
            dump(v)
        else
            report(nil, e)
        end
    elseif cmd == "fishadd" then
        local map, item, skill, season, lure = rest:match("^(%d+)%s+(%d+)%s+(%d+)%s+(%S+)%s+(.+)$")
        report(H.gather.catalog(tonumber(map), tonumber(item), tonumber(skill), season, lure))
    elseif cmd == "fish" then
        dump(H.gather.rank())
    elseif cmd == "fishguide" then
        local v, e = H.gather.guide(tonumber(a[1]), tonumber(a[2]))
        if v then
            dump(v)
        else
            report(nil, e)
        end
    elseif cmd == "combat" then
        dump(H.combat.history())
    elseif cmd == "chance" then
        local v, e = H.combat.lootChance(tonumber(a[1]), tonumber(a[2]))
        if v then
            dump(v)
        else
            report(nil, e)
        end
    elseif cmd == "plan" then
        local v, e = H.planner.recommend(tonumber(a[1]) or 30, a[2] or "gold")
        if v then
            dump(v)
        else
            report(nil, e)
        end
    elseif cmd == "search" then
        dump(H.planner.search(rest))
    elseif cmd == "layout" then
        if rest == "" then
            H.say(U.export())
        else
            report(U.import(rest))
        end
    elseif cmd == "api" then
        H.say("FantasyGlassUI_API.Roadmap v1: Modules, Diagnostics, RegisterModule, RegisterProvider, Read, RegisterWidget, RegisterNotification, World, Market, Gathering, Combat, Planner")
        H.say(table.concat(H.providers(), ", "))
    else
        H.say("fg14: dashboard, start, stop, mode, enable, disable, recover, backup, restore, status, perf, memory, conflicts, heal, compat, observe, world, routeimport, routeexport, watch, unwatch, trend, chart, supply, fishadd, fish, fishguide, combat, chance, plan, search, layout, api")
    end
end
A.RegisterCommand("fg14", command, "14.x opt-in developer dashboard and analytics; /fgui fg14 help")
A.RegisterToolWindow("Developer tools", U.show, { id = "fgui:analytics14", category = "The add-on itself" })
