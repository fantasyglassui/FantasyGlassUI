local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
local Secret = function(v) return ns:IsSecret(v) end
local function Num(v)
    if Secret(v) or type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return nil end
    return v
end
-- CSV: a field in quotes when it holds a comma, a quote or a line break.
local function Field(v)
    v = tostring(v == nil and "" or v)
    if v:find('[",\r\n]') then v = '"' .. v:gsub('"', '""') .. '"' end
    return v
end
local function DateText(d) local s = tostring(d); return s:sub(1, 4) .. "-" .. s:sub(5, 6) .. "-" .. s:sub(7, 8) end
-- The gold history as CSV text: every character's gold each day, then the ledger (EconomyLedger.lua: each day's
-- gold in and out by kind, every character), then this session by category.
function ns.GoldCSV(root, session)
    root = root or ns.root
    session = session or ns.sessionMoney
    local lines = { "character,date,gold_copper,change_copper" }
    local all = type(root) == "table" and type(root.goldDays) == "table" and root.goldDays or {}
    local chars = {}
    for key in pairs(all) do if type(key) == "string" then chars[#chars + 1] = key end end
    table.sort(chars)
    for _, key in ipairs(chars) do
        local days = all[key]
        local list = {}
        for d, g in pairs(type(days) == "table" and days or {}) do if Num(d) and Num(g) then list[#list + 1] = d end end
        table.sort(list)
        local prev
        for _, d in ipairs(list) do
            local s = tostring(d)
            local g = days[d]
            lines[#lines + 1] = table.concat({ Field(key), DateText(s), tostring(g), prev and tostring(g - prev) or "" }, ",")
            prev = g
        end
    end
    local ledger = type(root) == "table" and type(root.goldLedger) == "table" and root.goldLedger or {}
    local rows = {}
    for key, days in pairs(ledger) do
        if type(key) == "string" and type(days) == "table" then
            for d, kinds in pairs(days) do
                if Num(d) and type(kinds) == "table" then
                    for kind, t in pairs(kinds) do
                        if type(kind) == "string" and type(t) == "table" then
                            rows[#rows + 1] = { key, d, kind, Num(t.e) or 0, Num(t.s) or 0 }
                        end
                    end
                end
            end
        end
    end
    if #rows > 0 then
        table.sort(rows, function(a, b)
            if a[1] ~= b[1] then return a[1] < b[1] end
            if a[2] ~= b[2] then return a[2] < b[2] end
            return a[3] < b[3]
        end)
        lines[#lines + 1] = ""
        lines[#lines + 1] = "ledger_character,date,kind,earned_copper,spent_copper"
        for _, r in ipairs(rows) do
            lines[#lines + 1] = table.concat({ Field(r[1]), DateText(r[2]), Field(ns.GoldCategoryName(r[3])), tostring(r[4]), tostring(r[5]) }, ",")
        end
    end
    local cats = {}
    for c in pairs(type(session) == "table" and session or {}) do cats[#cats + 1] = c end
    table.sort(cats)
    if #cats > 0 then
        lines[#lines + 1] = ""
        lines[#lines + 1] = "session_category,earned_copper,spent_copper"
        for _, c in ipairs(cats) do
            local s = session[c]
            if type(s) == "table" then
                lines[#lines + 1] = table.concat({ Field(ns.GoldCategoryName(c)), tostring(Num(s.earned) or 0), tostring(Num(s.spent) or 0) }, ",")
            end
        end
    end
    return table.concat(lines, "\n")
end
function ns:ShowGoldCSV()
    if ns.RecordGold then pcall(ns.RecordGold) end
    return ns:ShowTextWindow(ns:Tr("Gold history as CSV"), ns.GoldCSV())
end

