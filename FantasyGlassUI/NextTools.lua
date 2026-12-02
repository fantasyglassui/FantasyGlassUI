-- Opt-in slash commands and a lightweight, themed, read-only dashboard.
local _, ns = ...
local R, G, E = ns.nextRuntime, ns.nextGathering, ns.nextEconomy
local API = ns.api
local panel, body
local function tr(s) return ns.Tr and ns:Tr(s) or s end
local function coins(n) return ns.Coins and ns:Coins(math.floor(math.max(0, n))) or tostring(math.floor(n)) end
local function signed(n) return (n < 0 and "-" or "") .. coins(math.abs(n)) end
local function say(s)
    if ns.PrintRaw then ns:PrintRaw(s) end
end
local function lines()
    local out = { tr("Fishing (observed loot windows, not confirmed inventory gains)") }
    local s = G.session()
    if s then
        local v = E.value(s.items)
        out[#out + 1] = string.format("%d windows | %.1f/hour | %s estimated", s.windows, s.windowsPerHour, coins(v.estimatedCopper))
    else
        out[#out + 1] = tr("No active fishing session. /fgui fishstats start")
    end
    out[#out + 1] = ""
    out[#out + 1] = tr("Gathering: estimated value/hour at currently recorded prices")
    local rank = E.gatherRanking()
    for i = 1, math.min(8, #rank) do
        local g = rank[i]
        out[#out + 1] = string.format("Map %d: %s/h (%d observations, %d unpriced units)", g.map, coins(g.copperPerHour), g.observations, g.unpricedUnits)
    end
    local S = ns.fantasy15
    if S then
        local I = S.inventory
        local M = S.market
        local raw = ns.root and ns.root.roadmap14
        raw = R.field(raw, "fantasy15")
        if I and R.field(raw, "inventory") then
            local v = R.ask(I.summary)
            if v then
                out[#out + 1] = tr("Estimated inventory value") .. ": " .. coins(v.estimatedValue) .. " (" .. tostring(v.unpricedUnits) .. " " .. tr("Unpriced units") .. ")"
            end
        end
        if M and R.field(raw, "ledger") then
            local v = R.ask(M.statement)
            if v then out[#out + 1] = tr("Manual ledger cash flow") .. ": " .. signed(v.cashFlow) end
        end
    end
    out[#out + 1] = ""
    out[#out + 1] = tr("Extension callbacks (session totals)")
    local stats = R.stats()
    local rows = {}
    for k, v in pairs(stats) do rows[#rows + 1] = { key = k, v = v } end
    table.sort(rows, function(a, b) return a.v.ms > b.v.ms end)
    for i = 1, math.min(8, #rows) do
        local row = rows[i]
        local v = row.v
        out[#out + 1] = string.format("%s: %.2f ms / %d calls / %d errors%s", row.key, v.ms, v.calls, v.errors, v.disabled and " [paused]" or "")
    end
    return table.concat(out, "\n")
end
local function show()
    if R.inCombat() then
        say(tr("Open the analytics window outside combat."))
        return
    end
    if not panel then
        panel = CreateFrame("Frame", nil, UIParent, ns.template)
        panel:SetSize(590, 430)
        panel:SetPoint("CENTER")
        panel:SetFrameStrata("DIALOG")
        panel:SetClampedToScreen(true)
        API.Style(panel)
        panel:EnableMouse(true)
        panel:SetMovable(true)
        panel:RegisterForDrag("LeftButton")
        panel:SetScript("OnDragStart", function(self)
            if R.frameWritable(self) then self:StartMoving() end
        end)
        panel:SetScript("OnDragStop", function(self)
            if R.frameWritable(self, true) then self:StopMovingOrSizing() end
        end)
        local title = panel:CreateFontString(nil, "OVERLAY")
        title:SetPoint("TOPLEFT", 16, -16)
        API.StyleText(title, 16, true)
        title:SetText(tr("Fantasy Glass Analytics"))
        local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT")
        local refresh = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        refresh:SetSize(90, 22)
        refresh:SetPoint("BOTTOMRIGHT", -15, 12)
        refresh:SetText(tr("Refresh"))
        local scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
        scroll:SetPoint("TOPLEFT", 15, -47)
        scroll:SetPoint("BOTTOMRIGHT", -35, 45)
        local content = CreateFrame("Frame", nil, scroll)
        content:SetSize(520, 1)
        scroll:SetScrollChild(content)
        body = content:CreateFontString(nil, "OVERLAY")
        body:SetPoint("TOPLEFT")
        body:SetWidth(510)
        body:SetJustifyH("LEFT")
        API.StyleText(body, 12)
        local function update()
            if not R.frameWritable(panel) or not R.frameWritable(content) then return end
            body:SetText(lines())
            local h = R.number(R.frameRead(body, "GetStringHeight"))
            if h then content:SetHeight(math.max(1, h + 10)) end
        end
        panel:SetScript("OnShow", update)
        refresh:SetScript("OnClick", update)
        API.OnThemeChanged(function()
            API.Style(panel)
            API.StyleText(title, 16, true)
            API.StyleText(body, 12)
        end)
        panel:Hide()
        panel:Show()
    elseif R.frameWritable(panel) then
        panel:Hide()
        panel:Show()
    end
end
API.RegisterCommand("fishstats", function(arg)
    arg = (arg or ""):match("^%s*(%S*)")
    if arg == "start" then
        local ok, why = G.enable()
        if ok then ok, why = G.start() end
        say(ok and tr("Fishing session started.") or tostring(why))
    elseif arg == "stop" then
        local s = G.stop()
        say(s and string.format("Fishing: %d observed loot windows in %.1f min.", s.windows, s.seconds / 60) or tr("No active session."))
    elseif arg == "off" then
        G.disable()
        say(tr("Fishing recorder disabled."))
    else
        show()
    end
end, "Start/stop fishing analytics: start, stop, off")
API.RegisterCommand("marketstats", function(arg)
    local id = tonumber(arg)
    local p, why = E.price(id)
    if not p then
        say(tostring(why) .. " (/fgui marketstats itemID)")
        return
    end
    say(string.format("Item %d | Latest %s | Median %s | Samples %d | Age %s days | Change %s", id, p.latest and coins(p.latest) or "?", p.median and coins(p.median) or "?", p.samples, tostring(p.ageDays or "?"), p.changePct and string.format("%.1f%%", p.changePct) or "?"))
    for _, r in ipairs(p.history) do say(tostring(r.day) .. ": " .. coins(r.price)) end
end, "Price history and volatility: itemID")
API.RegisterCommand("nextperf", function(arg)
    local key = (arg or ""):match("^reset%s+(.+)$")
    if key then
        say(R.reset(key) and tr("Callback reset.") or tr("Unknown callback."))
    else
        show()
    end
end, "Extension diagnostics; reset CALLBACK")
API.RegisterCommand("nextanalytics", show, "Fishing, gathering and extension diagnostics")
API.RegisterToolWindow("Advanced analytics", show, { id = "fgui:analytics", category = "Bags, gear and trade" })
API.RegisterInfoPiece("next:fishing", "Fishing session", function()
    local s = G.session()
    if s then return string.format("Fish: %d (%.0f/h)", s.windows, s.windowsPerHour) end
end, { defaultOff = true })

API.RegisterCommand("fgsafety", function()
    say(tr("Read-only safety diagnostics"))
    say("Combat or unavailable: " .. (R.inCombat() and "yes" or "no"))
    local status = R.taintStatus()
    local keys = { "UIParent", "WorldMapFrame", "CreateFrame", "InCombatLockdown", "hooksecurefunc" }
    for _, k in ipairs(keys) do say(k .. ": " .. status[k]) end
    say("Insecure status alone does not identify the responsible addon.")
    if ns.BlockedLines then
        for _, line in ipairs(ns:BlockedLines(10)) do say(line) end
    end
end, "Report read-only secure-variable status and blocked actions")
