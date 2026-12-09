local _, ns = ...

------------------------------------------------------------------------------------------
-- (14.5) Lockout planner (/fgui lockouts open): which raids and dungeons are still open this week, for each of
-- your characters. Every instance any of your characters has been saved to is remembered (with the lowest level
-- that went in); a character of that level or more who is not saved to it now has it open. /fgui lockouts alone
-- still lists where each character is saved.
------------------------------------------------------------------------------------------

local function Known()
    if type(ns.root) ~= "table" then return {} end
    if type(ns.root.goals14Instances) ~= "table" then ns.root.goals14Instances = {} end
    return ns.root.goals14Instances
end

-- Remember the instances in the characters' lockouts (pure: known and alts are tables).
function ns.Goals14NoteInstances(known, alts)
    for _, c in pairs(type(alts) == "table" and alts or {}) do
        for _, l in ipairs(type(c) == "table" and type(c.lockouts) == "table" and c.lockouts or {}) do
            if type(l) == "table" and type(l.name) == "string" and l.name ~= "" then
                local k = type(known[l.name]) == "table" and known[l.name] or { raid = l.raid and true or false }
                known[l.name] = k
                local lvl = tonumber(c.level)
                if lvl and (not k.level or lvl < k.level) then k.level = lvl end
                k.bosses = math.max(tonumber(k.bosses) or 0, tonumber(l.bosses) or 0)
            end
        end
    end
    return known
end

-- What each character still has open (pure): { { key, name, class, open = { names, raids first } } }, those with
-- something open only, the highest level first.
function ns.Goals14OpenLockouts(known, alts, now)
    local out = {}
    for key, c in pairs(type(alts) == "table" and alts or {}) do
        if type(c) == "table" then
            local saved = {}
            for _, l in ipairs(type(c.lockouts) == "table" and c.lockouts or {}) do
                if type(l) == "table" and type(l.name) == "string" and (tonumber(l.ends) or 0) > now then saved[l.name] = true end
            end
            local open = {}
            local lvl = tonumber(c.level) or 0
            for name, k in pairs(known) do
                if type(name) == "string" and type(k) == "table" and not saved[name] and lvl >= (tonumber(k.level) or 0) then open[#open + 1] = { name = name, raid = k.raid == true } end
            end
            table.sort(open, function(a, b) if a.raid ~= b.raid then return a.raid end return a.name < b.name end)
            if #open > 0 then out[#out + 1] = { key = key, name = c.name or key, class = c.class, level = lvl, open = open } end
        end
    end
    table.sort(out, function(a, b) if a.level ~= b.level then return a.level > b.level end return tostring(a.name) < tostring(b.name) end)
    return out
end

-- /fgui lockouts open (anything else: false, and the usual list shows).
function ns:Goals14Lockouts(text)
    if ns.Trim(text or ""):lower() == "calendar" and ns.ShowLockoutCalendar15 then ns:ShowLockoutCalendar15(); return true end     -- (15.0)
    if ns.Trim(text or ""):lower() ~= "open" then return false end
    if RequestRaidInfo then pcall(RequestRaidInfo) end
    if ns.RecordLockouts then pcall(ns.RecordLockouts, ns) end
    local alts = type(ns.root) == "table" and type(ns.root.alts) == "table" and ns.root.alts or {}
    local known = ns.Goals14NoteInstances(Known(), alts)
    local lines = {}
    local dim = ns:ToneHex("dim")
    for _, c in ipairs(ns.Goals14OpenLockouts(known, alts, time and time() or 0)) do
        local color = c.class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[c.class]
        local hex = (type(color) == "table" and color.colorStr) and ("|c" .. color.colorStr) or ns:AccentHex()
        lines[#lines + 1] = { left = hex .. tostring(c.name) .. "|r", right = dim .. format(ns:Tr("level %d"), c.level) .. "|r" }
        for _, o in ipairs(c.open) do
            lines[#lines + 1] = { left = "    " .. o.name, right = o.raid and ns:Tr("raid") or ns:Tr("dungeon") }
        end
    end
    if #lines == 0 then
        lines[1] = { left = ns:Tr("Nothing known yet: each instance is remembered the first time one of your characters is saved to it."), wrap = true }
    end
    ns:ShowList("LockoutsOpen", "Open this week", lines, "Instances your characters have been saved to before, and who is free to go in this week.", 440, 380)
    return true
end

ns:NewModule("goalsPanel", function()
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "UPDATE_INSTANCE_INFO")
    ev:SetScript("OnEvent", ns:Guard("Lockout planner", function()
        if type(ns.root) == "table" and type(ns.root.alts) == "table" then ns.Goals14NoteInstances(Known(), ns.root.alts) end
    end))
end)
