local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (14.5) Collector's planner: the mounts, pets and toys you can still get, and where; the rares you have seen
-- where you are, in the order to visit them; and how far your collections and titles have come.
--   /fgui collect                 everything, what you can get where you stand first
--   /fgui collect mounts|pets|toys|here     one kind, or only what is here
--   /fgui collect <word>          those whose name or source has that word (a zone, a boss, "vendor")
-- Click a mount, pet or toy to make it a goal on the goals panel; click a rare to set the arrow on it.
-- The game's own journals say where each comes from; toys have no source an add-on can read, so only their names.
-- The pet journal's and the toy box's own filters decide which of those are listed.
------------------------------------------------------------------------------------------

-- A source text from the game ("|cFFFFD200Drop:|r Boss|n|cFFFFD200Zone:|r Place") as plain parts:
-- { kind = "Drop", text = "Drop: Boss, Zone: Place", parts = { { key, value } } }.
function ns.CollectSourceParts(text)
    if type(text) ~= "string" or Secret(text) or text == "" then return nil end
    local plain = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|H.-|h(.-)|h", "%1")
    local out = { parts = {} }
    local shown = {}
    for raw in (plain:gsub("|n", "\n") .. "\n"):gmatch("(.-)\n") do
        local line = ns.Trim(raw)
        if line ~= "" then
            local key, value = line:match("^([^:]+):%s*(.*)$")
            if key and #key <= 24 then
                out.parts[#out.parts + 1] = { ns.Trim(key), ns.Trim(value) }
                if not out.kind then out.kind = ns.Trim(key) end
            else
                out.parts[#out.parts + 1] = { "", line }
            end
            shown[#shown + 1] = line
        end
    end
    if #shown == 0 then return nil end
    out.text = table.concat(shown, ", ")
    out.kind = out.kind or ns:Tr("Other")
    return out
end

-- Does a source name this place (or contain this word)?
function ns.CollectMatches(entry, word)
    if type(word) ~= "string" or word == "" then return true end
    word = word:lower()
    if type(entry.name) == "string" and entry.name:lower():find(word, 1, true) then return true end
    local src = entry.source
    return type(src) == "table" and type(src.text) == "string" and src.text:lower():find(word, 1, true) ~= nil
end

-- The mounts you do not have: { { kind = "mount", id, name, source } }, and collected, total.
local function Mounts()
    local M = C_MountJournal
    local out, have, all = {}, 0, 0
    if not (type(M) == "table" and M.GetMountIDs and M.GetMountInfoByID) then return nil end
    local okI, ids = pcall(M.GetMountIDs)
    for _, id in ipairs(okI and type(ids) == "table" and ids or {}) do
        local ok, name, _, _, _, _, _, _, _, _, hide, collected = pcall(M.GetMountInfoByID, id)
        if ok and type(name) == "string" and not Secret(name) and not ns.Yes(hide) then
            all = all + 1
            if ns.Yes(collected) then have = have + 1
            else
                local e = { kind = "mount", id = id, name = name }
                if M.GetMountInfoExtraByID then
                    local okE, _, _, source = pcall(M.GetMountInfoExtraByID, id)
                    if okE then e.source = ns.CollectSourceParts(source) end
                end
                out[#out + 1] = e
            end
        end
    end
    return out, have, all
end
-- The pets (by kind) you do not have, as the pet journal lists them.
local function Pets()
    local P = C_PetJournal
    if not (type(P) == "table" and P.GetNumPets and P.GetPetInfoByIndex) then return nil end
    local out, seen = {}, {}
    local okN, total, owned = pcall(P.GetNumPets)
    for i = 1, math.min(3000, (okN and tonumber(total)) or 0) do
        local ok, _, species, isOwned, _, _, _, _, name, _, _, _, source = pcall(P.GetPetInfoByIndex, i)
        if ok and type(species) == "number" and not seen[species] and type(name) == "string" and not Secret(name) then
            seen[species] = true
            if not ns.Yes(isOwned) then out[#out + 1] = { kind = "pet", id = species, name = name, source = ns.CollectSourceParts(source) } end
        end
    end
    return out, okN and tonumber(owned) or nil, okN and tonumber(total) or nil
end
-- The toys you do not have, as the toy box lists them (no source: the game gives none).
local function Toys()
    local T = C_ToyBox
    if not (type(T) == "table" and T.GetNumFilteredToys and T.GetToyFromIndex and T.GetToyInfo) then return nil end
    local out = {}
    local okN, n = pcall(T.GetNumFilteredToys)
    for i = 1, math.min(3000, (okN and tonumber(n)) or 0) do
        local okI, item = pcall(T.GetToyFromIndex, i)
        if okI and type(item) == "number" and item > 0 then
            local has = ns.Goals14HasToy and ns.Goals14HasToy(item)
            if has == false then
                local ok, _, name = pcall(T.GetToyInfo, item)
                if ok and type(name) == "string" and not Secret(name) then out[#out + 1] = { kind = "toy", id = item, name = name } end
            end
        end
    end
    local have, all
    if T.GetNumLearnedDisplayedToys and T.GetNumTotalDisplayedToys then
        local ok1, a = pcall(T.GetNumLearnedDisplayedToys)
        local ok2, b = pcall(T.GetNumTotalDisplayedToys)
        have, all = ok1 and tonumber(a) or nil, ok2 and tonumber(b) or nil
    end
    return out, have, all
end
-- Titles: known, all (nil where the game does not say).
local function Titles()
    if type(GetNumTitles) ~= "function" or type(IsTitleKnown) ~= "function" then return nil end
    local okN, n = pcall(GetNumTitles)
    local known, all = 0, 0
    for i = 1, math.min(1000, (okN and tonumber(n)) or 0) do
        local okName, name = pcall(GetTitleName, i)
        if okName and type(name) == "string" and name ~= "" then
            all = all + 1
            local ok, v = pcall(IsTitleKnown, i)
            if ok and ns.Yes(v) then known = known + 1 end
        end
    end
    return known, all
end

-- The order to visit points in, nearest first from `from` (pure; points have x, y from 0 to 1).
function ns.CollectRoute(points, from)
    local left, out = {}, {}
    for _, p in ipairs(points or {}) do left[#left + 1] = p end
    local x, y = from and from.x, from and from.y
    while #left > 0 do
        local best, bestD = 1, nil
        for i, p in ipairs(left) do
            local d = (x and y) and ((p.x - x) ^ 2 + (p.y - y) ^ 2) or i
            if not bestD or d < bestD then best, bestD = i, d end
        end
        local p = table.remove(left, best)
        out[#out + 1] = p
        x, y = p.x, p.y
    end
    return out
end

local function Here()
    local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    if type(map) ~= "number" or Secret(map) then map = nil end
    local zone = type(GetRealZoneText) == "function" and GetRealZoneText() or nil
    if type(zone) ~= "string" or Secret(zone) or zone == "" then zone = nil end
    local pos
    if map and C_Map.GetPlayerMapPosition then
        local ok, p = pcall(C_Map.GetPlayerMapPosition, map, "player")
        if ok and type(p) == "table" then
            local okXY, x, y = pcall(p.GetXY, p)
            if okXY and type(x) == "number" and not Secret(x) and type(y) == "number" and not Secret(y) then pos = { x = x, y = y } end
        end
    end
    return map, zone, pos
end

local function AddGoal(e)
    if not ns.GoalCommand then return end
    local goals = type(ns.db.goals) == "table" and ns.db.goals or {}
    ns.db.goals = goals
    for _, g in ipairs(goals) do if g.kind == e.kind and g.id == e.id then ns:Print("Already a goal: %s.", e.name); return end end
    goals[#goals + 1] = { kind = e.kind, id = e.id, name = e.name }
    ns:Print("Goal added: %s.", e.name)
    if ns.goalsTest then pcall(ns.goalsTest.Update) end
end

local KIND_WORDS = { mounts = "mount", mount = "mount", pets = "pet", pet = "pet", toys = "toy", toy = "toy" }
function ns:ShowCollector(text)
    text = ns.Trim(text or ""):lower()
    local only = KIND_WORDS[text]
    local hereOnly = text == "here"
    local word = (not only and not hereOnly) and text or ""
    local dim = ns:ToneHex("dim")
    local lines = {}
    local map, zone, pos = Here()
    local mounts, mHave, mAll = Mounts()
    local pets, pHave, pAll = Pets()
    local toys, tHave, tAll = Toys()
    local titles, titleAll = Titles()
    if text == "" then
        local function Count(label, have, all, missing)
            if have == nil and missing == nil then return end
            local right = (have and all) and format("%d / %d", have, all) or format(ns:Tr("%d to get"), #missing)
            lines[#lines + 1] = { left = ns:Tr(label), right = right, bar = (have and all and all > 0) and have / all or nil }
        end
        Count("Mounts", mHave, mAll, mounts)
        Count("Pets", pHave, pAll, pets)
        Count("Toys", tHave, tAll, toys)
        if titles and titleAll and titleAll > 0 then Count("Titles", titles, titleAll) end
        if not (mounts or pets or toys) then lines[#lines + 1] = { left = dim .. ns:Tr("This game client has no collections an add-on can read.") .. "|r" } end
    end
    local all = {}
    for _, list in ipairs({ (not only or only == "mount") and mounts or {}, (not only or only == "pet") and pets or {}, (not only or only == "toy") and toys or {} }) do
        for _, e in ipairs(list) do if ns.CollectMatches(e, word) then all[#all + 1] = e end end
    end
    local KIND_LABEL = { mount = ns:Tr("Mount"), pet = ns:Tr("Pet"), toy = ns:Tr("Toy") }
    local function Line(e)
        return { left = "    " .. e.name .. dim .. "  " .. KIND_LABEL[e.kind] .. "|r", right = e.source and (dim .. e.source.text .. "|r") or "",
            tip = { e.name, e.source and e.source.text or ns:Tr("The game does not say where it comes from."), ns:Tr("Click: make it a goal.") },
            click = function() AddGoal(e) end }
    end
    -- what you can get here, and the rares you have seen here, nearest first
    local here = {}
    if zone then for _, e in ipairs(all) do if ns.CollectMatches({ source = e.source }, zone) then here[#here + 1] = e end end end
    local spots = map and type(ns.root) == "table" and type(ns.root.rareSpots) == "table" and ns.root.rareSpots[map] or nil
    if zone and (#here > 0 or (type(spots) == "table" and #spots > 0)) and not only then
        lines[#lines + 1] = { left = ns:AccentHex() .. format(ns:Tr("Here in %s"), zone) .. "|r" }
        for _, e in ipairs(here) do lines[#lines + 1] = Line(e) end
        local route = ns.CollectRoute(type(spots) == "table" and spots or {}, pos)
        for i, s in ipairs(route) do
            if i > 15 then break end
            lines[#lines + 1] = { left = "    " .. i .. ". " .. tostring(s.name) .. dim .. "  " .. ns:Tr("rare you have seen") .. "|r",
                right = format("%.1f, %.1f", s.x * 100, s.y * 100), action = true,
                tip = { tostring(s.name), format(ns:TrN(tonumber(s.seen) or 1, "Seen once. Click: the arrow points to it.", "Seen %d times. Click: the arrow points to it."), tonumber(s.seen) or 1) },
                click = function() if ns.SetWaypoint then ns:SetWaypoint(s.x * 100, s.y * 100, s.name) end end }
        end
    end
    if not hereOnly then
        -- the rest, by where it comes from (Drop, Vendor, Quest...), the biggest group first
        local groups, order = {}, {}
        for _, e in ipairs(all) do
            local k = e.source and e.source.kind or ns:Tr("Other")
            if not groups[k] then groups[k] = {}; order[#order + 1] = k end
            table.insert(groups[k], e)
        end
        table.sort(order, function(a, b) if #groups[a] ~= #groups[b] then return #groups[a] > #groups[b] end return a < b end)
        for _, k in ipairs(order) do
            local list = groups[k]
            table.sort(list, function(a, b) return a.name < b.name end)
            lines[#lines + 1] = { left = ns:AccentHex() .. k .. "|r", right = dim .. format(ns:Tr("%d to get"), #list) .. "|r" }
            for i, e in ipairs(list) do
                if i > 40 then lines[#lines + 1] = { left = dim .. "    " .. format(ns:Tr("and %d more: /fgui collect <word> narrows the list"), #list - 40) .. "|r" }; break end
                lines[#lines + 1] = Line(e)
            end
        end
    end
    return ns:ShowList("Collector", "Collector's planner", lines,
        "Click one to make it a goal; a rare to point the arrow at it. /fgui collect here, mounts, pets, toys or a word.", 560, 440)
end
