local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (14.5) The gold window, more. Gold.lua calls in here through five small seams:
--   ns.GoldMoreFilter(ideas)    the time you have (idea 81): one-offs that take longer are left out
--   ns.GoldMoreOrder(list)      ideas that need something first go to the end of the list (94)
--   ns.GoldMoreWords(idea, t)   "Needs ..." first (94), then how sure the estimate is, in one word (84)
--   ns.GoldMoreBuild(f)         the time button, Favorites, all your characters' gold (85), a height
--                               you drag and keep (93)
--   ns.GoldMoreDraw(f)          that gold, and the scan reminder in the footer (80)
-- And one source, "gathernext": the next gathering zones, with the skill they need (94).
------------------------------------------------------------------------------------------
local floor, min = math.floor, math.min

local function Num(v)
    if Secret(v) or type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return nil end
    return v
end
local function Ask(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, ...)
    if ok and not Secret(v) then return v end
    return nil
end

------------------------------------------------------------------------------------------
-- The window's own choices, kept for the account: ns.root.goldWindowPrefs = { time = minutes }
------------------------------------------------------------------------------------------
ns.GOLD_TIMES = { 0, 15, 30, 60, 120 }               -- minutes you have (0: any)
local function Prefs(create)
    if type(ns.root) ~= "table" then return nil end
    local p = ns.root.goldWindowPrefs
    if type(p) ~= "table" then
        if not create then return nil end
        p = {}
        ns.root.goldWindowPrefs = p
    end
    return p
end
function ns.GoldTimeAvailable()
    local p = Prefs(false)
    local t = p and Num(p.time)
    for _, v in ipairs(ns.GOLD_TIMES) do if v == t then return t end end
    return 0
end
function ns.GoldSetTimeAvailable(minutes)
    minutes = Num(minutes)
    local ok = false
    for _, v in ipairs(ns.GOLD_TIMES) do if v == minutes then ok = true end end
    local p = ok and Prefs(true)
    if not p then return false end
    p.time = (minutes > 0) and minutes or nil
    return true
end
function ns.GoldTimeLabel(minutes)
    minutes = Num(minutes) or 0
    if minutes <= 0 then return ns:Tr("Time: any") end
    return format(ns:Tr("Time: %s"), ns.GoldTimeText(minutes))
end

-- The time you have (81): a one-off that takes longer than that is left out; ideas by the hour stay.
function ns.GoldMoreFilter(ideas, minutes)
    if type(ideas) ~= "table" then return ideas end
    minutes = minutes or ns.GoldTimeAvailable()
    ns.goldMoreHidden = 0
    if not Num(minutes) or minutes <= 0 then return ideas end
    local out = {}
    for _, idea in ipairs(ideas) do
        if type(idea) == "table" and idea.oneOff == true and (Num(idea.minutes) or 0) > minutes then ns.goldMoreHidden = ns.goldMoreHidden + 1
        else out[#out + 1] = idea end
    end
    return out
end

------------------------------------------------------------------------------------------
-- What an idea needs first (94): idea.needs = { { text = "Herbalism 125", met = false } }, shown first in
-- its line while not met; such ideas go to the end of the list (they are for later).
------------------------------------------------------------------------------------------
local function Unmet(idea)
    local out = {}
    for _, n in ipairs(type(idea) == "table" and type(idea.needs) == "table" and idea.needs or {}) do
        if type(n) == "table" and type(n.text) == "string" and n.met ~= true then out[#out + 1] = n.text end
    end
    return out
end
ns.GoldNeedsUnmet = Unmet
function ns.GoldMoreOrder(list)
    if type(list) ~= "table" then return list end
    local now, later = {}, {}
    for _, idea in ipairs(list) do
        if #Unmet(idea) > 0 then later[#later + 1] = idea else now[#now + 1] = idea end
    end
    if #later == 0 then return list end
    for _, idea in ipairs(later) do now[#now + 1] = idea end
    return now
end

-- How sure the estimate is, in one word (84): "sure", "likely" or "guess".
--   guess   a guess (or a default for its level), or prices more than a week old
--   sure    measured or from prices no more than a day old (or vendor prices), and safe (75 and up)
--   likely  the rest
function ns.GoldConfidence(idea, today)
    if type(idea) ~= "table" then return "guess" end
    if idea.basis == "guess" or idea.builtIn then return "guess" end
    local age = 0
    if Num(idea.priceDay) then age = ns.DaysBetween(idea.priceDay, today or ns.Today()) end
    if age > 7 then return "guess" end
    local safe = Num(idea.safetyNow) or Num(idea.safety) or 0
    if age <= 1 and safe >= 75 then return "sure" end
    return "likely"
end
local CONFIDENCE = { sure = "Estimate: sure", likely = "Estimate: likely", guess = "Estimate: a guess" }
function ns.GoldMoreWords(idea, text, today)
    text = type(text) == "string" and text or ""
    local out = ns:Tr(CONFIDENCE[ns.GoldConfidence(idea, today)]) .. " · " .. text
    local need = Unmet(idea)
    if #need > 0 then out = format(ns:Tr("Needs %s"), table.concat(need, ", ")) .. " · " .. out end
    return out
end

------------------------------------------------------------------------------------------
-- Gathering further on (94): for each gathering skill you have, the zones of the next band your skill
-- is not yet up to, valued as the built-in guess values them (the middle of what grows there that the
-- band's first skill can gather, at your prices), with the skill they need.
------------------------------------------------------------------------------------------
local HERBALISM, MINING = 182, 186
local function Bands()
    local bands = {}
    for map, b in pairs(type(ns.GOLD_GATHER_ZONES) == "table" and ns.GOLD_GATHER_ZONES or {}) do
        if Num(map) and type(b) == "table" and Num(b[1]) and Num(b[2]) then
            local key = b[1] .. ":" .. b[2]
            local band = bands[key]
            if not band then band = { lo = b[1], hi = b[2], maps = {} }; bands[key] = band end
            band.maps[#band.maps + 1] = map
        end
    end
    local list = {}
    for _, band in pairs(bands) do table.sort(band.maps); list[#list + 1] = band end
    table.sort(list, function(a, b) if a.lo ~= b.lo then return a.lo < b.lo end return a.hi < b.hi end)
    return list
end
-- The next band above `level` for a skill: the band whose lowest skill is the least above it.
function ns.GoldNextBand(level)
    level = Num(level)
    if not level then return nil end
    for _, band in ipairs(Bands()) do if band.lo > level then return band end end
    return nil
end
-- skills = { [182|186] = level }; names = { [182|186] = the profession's name }. worth(id) -> copper, day.
function ns.GoldNextGatherIdeas(ctx, add, skills, names, worth)
    if type(add) ~= "function" then return end
    for _, skill in ipairs({ HERBALISM, MINING }) do
        local level = Num(type(skills) == "table" and skills[skill])
        local band = level and level > 0 and ns.GoldNextBand(level)
        local items = type(ns.GOLD_GATHER_ITEMS) == "table" and ns.GOLD_GATHER_ITEMS[skill]
        if band and type(items) == "table" then
            local values, oldest = {}, nil
            for id, need in pairs(items) do
                if Num(id) and Num(need) and need <= band.lo + 25 and need >= band.lo - 50 and not (ns.GOLD_GATHER_RARE or {})[id] then
                    local v, day = worth(id)
                    if Num(v) and v > 0 then
                        values[#values + 1] = v
                        if Num(day) and (not oldest or day < oldest) then oldest = day end
                    end
                end
            end
            table.sort(values)
            if #values > 0 then
                local mid = values[floor((#values + 1) / 2)]
                local perHour = floor(30 * mid * ((skill == HERBALISM) and 1.5 or 2))
                local name = type(names) == "table" and type(names[skill]) == "string" and names[skill] or ns:Tr(skill == HERBALISM and "Herbalism" or "Mining")
                local zones = {}
                for _, map in ipairs(band.maps) do
                    local info = Ask(C_Map and C_Map.GetMapInfo, map)
                    local zn = type(info) == "table" and not Secret(info.name) and type(info.name) == "string" and info.name or nil
                    if zn then zones[#zones + 1] = zn end
                end
                local need = format("%s %d", name, band.lo)
                if perHour >= 100 then
                    add({
                        id = "gathernext:" .. skill, kind = "gather", oneOff = false, perHour = perHour,
                        title = format(ns:Tr("At %s: gather in %s"), need, zones[1] or ns:Tr("the next zones")),
                        ease = 40, safety = (ns.GOLD_SAFETY and ns.GOLD_SAFETY.gather and ns.GOLD_SAFETY.gather.guess) or 45,
                        basis = "guess", priceDay = oldest, where = "window", map = band.maps[1],
                        needs = { { text = need, met = false } },
                        detail = {
                            { left = format(ns:Tr("Needs %s: you have %d."), need, level) },
                            { left = ns:Tr("Zones for that skill:") .. " " .. table.concat(zones, ", ") },
                            { left = ns:Tr("A guess from what grows there, at your prices.") },
                        },
                    })
                end
            end
        end
        ns.GoldYield()
    end
end
local function Skills()
    local levels, names = {}, {}
    if type(GetProfessions) ~= "function" or type(GetProfessionInfo) ~= "function" then return levels, names end
    local ok, p1, p2 = pcall(GetProfessions)
    if not ok then return levels, names end
    for _, index in ipairs({ Num(p1) or false, Num(p2) or false }) do
        if index then
            local ok2, name, _, level, _, _, _, line = pcall(GetProfessionInfo, index)
            level, line = ok2 and Num(level), ok2 and Num(line)
            if level and (line == HERBALISM or line == MINING) then
                levels[line] = level
                if not Secret(name) and type(name) == "string" and name ~= "" then names[line] = name end
            end
        end
    end
    return levels, names
end
ns.GoldRegister("gathernext", function(ctx, add)
    local levels, names = Skills()
    ns.GoldNextGatherIdeas(ctx, add, levels, names, function(id)
        local v, _, day = ns.GoldItemValue(id, ctx.today)
        return v, day
    end)
end)

------------------------------------------------------------------------------------------
-- All your characters' gold (85): what Storage last saw on each, this one as it is now.
------------------------------------------------------------------------------------------
function ns.GoldAllChars(me, live)
    local inv = type(ns.root) == "table" and ns.root.inventory
    local chars = type(inv) == "table" and type(inv.chars) == "table" and inv.chars or {}
    local total, n = 0, 0
    for key, c in pairs(chars) do
        local m = (key == me and Num(live)) or (type(c) == "table" and Num(c.money)) or nil
        if m then total, n = total + m, n + 1 end
    end
    if me and Num(live) and not chars[me] then total, n = total + live, n + 1 end
    return total, n
end

------------------------------------------------------------------------------------------
-- The window's extras
------------------------------------------------------------------------------------------
local function CycleTime(f)
    local cur, nextOne = ns.GoldTimeAvailable(), 0
    for i, v in ipairs(ns.GOLD_TIMES) do if v == cur then nextOne = ns.GOLD_TIMES[i % #ns.GOLD_TIMES + 1] end end
    ns.GoldSetTimeAvailable(nextOne)
    if f.moreTime then f.moreTime.text:SetText(ns.GoldTimeLabel(nextOne)) end
    ns:GoldRefresh()
end
function ns.GoldMoreBuild(f)
    if type(f) ~= "table" or f.suiGoldMore then return end
    f.suiGoldMore = true
    -- the time you have, and the favorites, at the foot of the window
    f.moreTime = ns:CreateButton(f, ns.GoldTimeLabel(ns.GoldTimeAvailable()), 110, 20, function() CycleTime(f) end)
    f.moreTime:SetPoint("BOTTOMRIGHT", -26, 10)
    ns:ButtonTip(f.moreTime, function() return ns:Tr("The time you have: one-off ideas that take longer are left out.") end)
    f.moreFav = ns:CreateButton(f, "Favorites", 90, 20, function() if ns.GoldFavShow then ns:GoldFavShow() end end)
    f.moreFav:SetPoint("RIGHT", f.moreTime, "LEFT", -6, 0)
    ns:ButtonTip(f.moreFav, function() return ns:Tr("Your auction favorites with the last scan's prices (/fgui goldfav).") end)
    -- all your characters' gold, under the goal
    f.moreTotal = ns:NewText(f, 10, "LEFT")
    ns:Paint(f.moreTotal, "SetTextColor", "faint")
    f.moreTotal:SetPoint("TOPLEFT", 18, -264)
    f.moreTotal:SetWidth(310)
    if f.footer and f.footer.SetWidth then f.footer:SetWidth(340) end     -- (clear of the two buttons)
    if f.footer and f.footer.SetWordWrap then                                -- (14.5 polish: two lines at Larger text, not cut short)
        f.footer:SetWordWrap(true)
        if f.footer.SetMaxLines then f.footer:SetMaxLines(2) end
    end
    -- a height you drag, kept (the width stays: the rows are laid out for it)
    if f.area and f.area.SetPoint then f.area:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -26, 40) end
    if ns.KeepSize then
        local _, h = ns:KeepSize(f, "GoldWindow", 600, 640, 600, 1100)
        if h then f:SetSize(600, min(1100, h)) end
    end
    if ns.AddSizeGrip then ns:AddSizeGrip(f, "GoldWindow", 600, 640, 600, 1100) end
end
-- Text for the window's extras; returns { total, footer } for the tests.
function ns.GoldMoreDraw(f)
    if type(f) ~= "table" then return nil end
    local drawn = {}
    local me = ns:CharKey()
    local total, n = ns.GoldAllChars(me, Ask(GetMoney))
    if n >= 2 then
        drawn.total = format(ns:Tr("All your characters: %s (%d)"), ns:SafeCoins(total), n)
    end
    if f.moreTotal then f.moreTotal:SetText(drawn.total or "") end
    local now = Ask(time)
    local footer = ns.PriceFreshText(ns.PriceHouse(), now)
    if ns.PriceScanStale and ns.PriceScanStale(ns.PriceHouse(), now) then footer = footer .. " · " .. ns:Tr("time for a new scan at the auction house") end
    if (ns.goldMoreHidden or 0) > 0 then footer = footer .. " · " .. format(ns:Tr("%d left out for time"), ns.goldMoreHidden) end
    if f.footer then f.footer:SetText(footer) end
    drawn.footer = footer
    -- (14.5 polish) the list stops above the footer however many lines (up to two) it takes
    if f.footer and f.area and f.area.SetPoint and f.footer.GetStringHeight then
        local ok, fh = pcall(f.footer.GetStringHeight, f.footer)
        fh = (ok and type(fh) == "number" and not ns:IsSecret(fh)) and fh or 0
        pcall(f.area.SetPoint, f.area, "BOTTOMRIGHT", f, "BOTTOMRIGHT", -26, math.max(40, math.ceil(14 + fh + 8)))
    end
    if f.moreTime then f.moreTime.text:SetText(ns.GoldTimeLabel(ns.GoldTimeAvailable())) end
    ns.goldMoreDrawn = drawn
    return drawn
end

ns.FolderFileDone("gold", "GoldMoreWindow.lua")
