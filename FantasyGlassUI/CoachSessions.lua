-- Read only explicitly identified local-player rows from supported native damage-meter sessions.
local _, ns = ...
local H, R, S, A = ns.roadmap, ns.nextRuntime, ns.fantasy15, ns.api
local C = {}
S.sessions = C
local function T(s) return ns.Tr and ns:Tr(s) or s end
local function tbl(v) return R.readable(v) and type(v) == "table" and v or nil end
local field = R.field
local function rows(t)
    local a = tbl(t)
    if not a then return 0 end
    local ok, n = pcall(function() return #a end)
    return ok and H.num(n, 0, 100000) or 0
end
function C.available()
    if R.inCombat() then return {} end
    local dm = C_DamageMeter
    local data = R.ask(dm and dm.GetAvailableCombatSessions)
    local out = {}
    for i = 1, math.min(rows(data), 100) do
        local row = field(data, i)
        local id = H.id(field(row, "sessionID")) or H.id(field(row, "combatSessionID")) or H.id(field(row, "id"))
        if id then
            out[#out + 1] = { id = id, name = R.string(field(row, "name")) or R.string(field(row, "sessionName")) }
        end
    end
    return out
end
local types = {
    damage = "DamageDone",
    healing = "HealingDone",
    taken = "DamageTaken",
    interrupts = "Interrupts",
    dispels = "Dispels",
    deaths = "Deaths",
}
function C.capture(id)
    if R.inCombat() then return nil, "Outside combat only" end
    if not H.id(id) then return nil, "Unavailable" end
    local found = false
    for _, s in ipairs(C.available()) do
        if s.id == id then found = true end
    end
    if not found then return nil, "Unavailable" end
    local dm = C_DamageMeter
    local enums = Enum and Enum.DamageMeterType
    if not dm or not enums or type(dm.GetCombatSessionFromID) ~= "function" then return nil, "Unavailable" end
    local out = { id = id, metrics = {}, abilities = {}, source = "native session; local player only" }
    for key, typ in pairs(types) do
        local e = field(enums, typ)
        if e ~= nil then
            local data = R.ask(dm.GetCombatSessionFromID, id, e)
            local list = field(data, "combatSources")
            for i = 1, math.min(rows(list), 200) do
                local row = field(list, i)
                if field(row, "isLocalPlayer") == true then
                    local total = H.num(field(row, "totalAmount"), 0)
                    local rate = H.num(field(row, "amountPerSecond"), 0)
                    local duration = H.num(field(data, "durationSeconds"), 0.001) or H.num(field(data, "duration"), 0.001)
                    if total ~= nil or rate ~= nil then
                        out.metrics[key] = { total = total, rate = rate or (total and duration and total / duration), seconds = duration }
                    end
                    if key == "damage" or key == "healing" then
                        local guid = R.string(field(row, "sourceGUID"))
                        local creature = H.num(field(row, "sourceCreatureID"), 0)
                        if guid and creature ~= nil then
                            local detail = R.ask(dm.GetCombatSessionSourceFromID, id, e, guid, creature)
                            local spells = field(detail, "combatSpells") or field(detail, "spells") or field(detail, "combatSpellDetails")
                            local a = {}
                            for j = 1, math.min(rows(spells), 100) do
                                local sp = field(spells, j)
                                local sid = H.id(field(sp, "spellID")) or H.id(field(sp, "spellId"))
                                local amt = H.num(field(sp, "totalAmount"), 0)
                                if sid and amt ~= nil then a[#a + 1] = { spell = sid, total = amt } end
                            end
                            out.abilities[key] = a
                        end
                    end
                    break
                end
            end
        end
    end
    if next(out.metrics) == nil then return nil, "No readable player statistics" end
    return out
end
function C.compare(a, b)
    if type(a) ~= "table" or type(b) ~= "table" or type(a.metrics) ~= "table" or type(b.metrics) ~= "table" then
        return nil
    end
    local out = {}
    for k in pairs(types) do
        local x, y = a.metrics[k], b.metrics[k]
        if x and y and H.num(x.rate) and H.num(y.rate) then out[k] = y.rate - x.rate end
    end
    return out
end
local panel, output, current, previous
function C.show()
    if R.inCombat() then return end
    if not panel then
        panel = CreateFrame("Frame", nil, UIParent, ns.template)
        panel:SetSize(500, 340)
        panel:SetPoint("CENTER")
        panel:SetFrameStrata("DIALOG")
        A.Style(panel)
        local title = panel:CreateFontString(nil, "OVERLAY")
        A.StyleText(title, 16, true)
        title:SetPoint("TOPLEFT", 12, -12)
        title:SetText(T("Combat session coach"))
        local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT")
        local input = CreateFrame("EditBox", nil, panel, "InputBoxTemplate")
        input:SetSize(100, 24)
        input:SetPoint("TOPLEFT", 16, -45)
        input:SetAutoFocus(false)
        input:SetNumeric(true)
        output = panel:CreateFontString(nil, "OVERLAY")
        A.StyleText(output, 12)
        output:SetPoint("TOPLEFT", 16, -90)
        output:SetPoint("BOTTOMRIGHT", -16, 16)
        output:SetJustifyH("LEFT")
        output:SetJustifyV("TOP")
        output:SetWordWrap(true)
        local function button(txt, x, fn)
            local b = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
            b:SetSize(110, 24)
            b:SetPoint("TOPLEFT", x, -45)
            b:SetText(T(txt))
            b:SetScript("OnClick", function()
                if not R.inCombat() then fn() end
            end)
        end
        local labels = {
            damage = "Damage done",
            healing = "Healing done",
            taken = "Damage taken",
            interrupts = "Interrupts",
            dispels = "Dispels",
            deaths = "Deaths",
        }
        button("Sessions", 130, function()
            local a = { T("Enter a session ID") }
            for _, v in ipairs(C.available()) do
                if #a >= 15 then break end
                a[#a + 1] = tostring(v.id) .. "  " .. (v.name or "")
            end
            output:SetText(table.concat(a, "\n"))
        end)
        button("Analyze", 250, function()
            local v, e = C.capture(tonumber(input:GetText()))
            if not v then
                output:SetText(T(e or "Unavailable"))
                return
            end
            previous = current
            current = v
            local a = { T("Readable native statistics") }
            for _, k in ipairs({ "damage", "healing", "taken", "interrupts", "dispels", "deaths" }) do
                local m = v.metrics[k]
                if m then
                    a[#a + 1] = T(labels[k]) .. ": " .. (m.total and ("%.0f"):format(m.total) or T("Unavailable")) .. (m.rate and (" / %.1f"):format(m.rate) or "")
                end
            end
            local best = {}
            for _, sp in ipairs(v.abilities.damage or {}) do best[#best + 1] = sp end
            table.sort(best, function(a, b) return a.total > b.total end)
            if #best > 0 then
                a[#a + 1] = T("Top abilities")
                for i = 1, math.min(3, #best) do
                    local sp = best[i]
                    local name = R.string(R.ask(C_Spell and C_Spell.GetSpellName, sp.spell)) or tostring(sp.spell)
                    a[#a + 1] = name .. ": " .. ("%.0f"):format(sp.total)
                end
            end
            a[#a + 1] = T("Missing data is not zero")
            output:SetText(table.concat(a, "\n"))
        end)
        button("Compare", 370, function()
            local a = { T("Rate change between selected sessions") }
            local comparison = C.compare(previous, current) or {}
            if not next(comparison) then a[#a + 1] = T("No comparable data") end
            for k, v in pairs(comparison) do a[#a + 1] = T(labels[k]) .. ": " .. ("%+.1f"):format(v) end
            a[#a + 1] = T("Context may differ")
            output:SetText(table.concat(a, "\n"))
        end)
    end
    output:SetText(T("Enter a session ID"))
    panel:Show()
end
A.RegisterCommand("coach", C.show, "Combat session coach")
A.RegisterToolWindow("Combat session coach", C.show, { id = "fgui:coach", category = "Groups and raids" })
