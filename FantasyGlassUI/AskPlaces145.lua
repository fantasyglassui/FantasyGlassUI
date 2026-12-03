local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (14.5, idea 124) /fgui ask, answered from the guide's and the planner's own data: "where is the
-- nearest innkeeper", "where do I train", "nearest flight master", "where is the mining trainer".
-- /fgui ask stays the settings search (FantasyGlassUI_Options/Tools.lua, ns:GuidePrint); a question
-- with a "where" word and a kind of place is answered here instead, with the nearest few on your
-- continent and the arrow on the nearest. Innkeepers, trainers, vendors and mailboxes come from the
-- planner folder's places (Questie's, and the ones you have visited), which is loaded for it as its
-- other ways in do (Folders.lua); flight points from the ones the planner has seen (PlannerTravel.lua).
------------------------------------------------------------------------------------------
local format, floor, sqrt = string.format, math.floor, math.sqrt
local ipairs, type, tonumber, tostring = ipairs, type, tonumber, tostring

ns.ASK_PLACE_SHOWN = 3
-- The kinds of place, the planner's name for each, and the words that ask for it (English; the place's own
-- translated name works too).
ns.ASK_PLACE_KINDS = {
    { kind = "innkeeper", label = "Innkeeper", words = { "inn", "innkeeper", "innkeepers", "hearth", "hearthstone", "tavern" } },
    { kind = "flight", label = "Flight master", words = { "flight", "flights", "flightmaster", "fly", "taxi", "gryphon", "wyvern", "hippogryph" } },
    { kind = "repair", label = "Repairs", words = { "repair", "repairs", "armorer", "fix" } },
    { kind = "mailbox", label = "Mailbox", words = { "mail", "mailbox", "post" } },
    { kind = "classTrainer", label = "Class trainer", words = { "train", "trainer", "trainers", "training" } },
    { kind = "anyVendor", label = "Vendor", words = { "vendor", "vendors", "merchant", "merchants", "shop" } },
}
-- Profession trainers, by the game's skill line (Questie's lists are kept by it).
ns.ASK_PLACE_PROFESSIONS = {
    alchemy = 171, blacksmithing = 164, enchanting = 333, engineering = 202, herbalism = 182, leatherworking = 165,
    mining = 186, skinning = 393, tailoring = 197, cooking = 185, aid = 129, fishing = 356, riding = 762,
}
local WHERE = { where = true, nearest = true, closest = true, find = true, near = true, nearby = true, wheres = true }
-- (a question about a setting, a bar or a window is the settings search's)
local NOT_PLACE = { setting = true, settings = true, switch = true, option = true, options = true, turn = true,
    hide = true, move = true, bar = true, bars = true, button = true, buttons = true, frame = true, frames = true, window = true, panel = true }

local function Words(text)
    local out, set = {}, {}
    for w in tostring(text or ""):lower():gmatch("[%a\128-\255]+") do out[#out + 1] = w; set[w] = true end
    return out, set
end

-- What a question asks for: { kind, arg, label }, or nil when it is no question about a place.
function ns.AskPlaceQuery(text)
    if type(text) ~= "string" or Secret(text) then return nil end
    local words, set = Words(text)
    if #words == 0 then return nil end
    for w in pairs(NOT_PLACE) do if set[w] then return nil end end
    local where = false
    for _, w in ipairs(words) do if WHERE[w] then where = true end end
    local low = " " .. text:lower() .. " "
    -- a profession's trainer: "where is the mining trainer"
    if where and (set.trainer or set.train or set.trainers or set.training) then
        for _, w in ipairs(words) do
            local line = ns.ASK_PLACE_PROFESSIONS[w]
            if line then
                local name = (w == "aid") and "First Aid" or (w:sub(1, 1):upper() .. w:sub(2))
                return { kind = "professionTrainer", arg = line, label = format(ns:Tr("%s trainer"), ns:Tr(name)) }
            end
        end
    end
    for _, k in ipairs(ns.ASK_PLACE_KINDS) do
        local shown = ns:Tr(k.label)
        -- (the place's name in your language, where it is not English: "Gastwirt", with or without a "where")
        if shown ~= k.label and low:find(" " .. shown:lower() .. " ", 1, true) then return { kind = k.kind, label = shown } end
        if where then
            for _, w in ipairs(k.words) do
                if set[w] then return { kind = k.kind, label = shown } end
            end
        end
    end
    return nil
end

-- The places of that kind: { { name, map, x, y } }, or nil and why ("fight": the planner folder can't load in a fight).
function ns.AskPlaceList(q)
    if q.kind == "flight" then
        local all, known = ns.PlannerFlightPoints and ns.PlannerFlightPoints() or {}, {}
        for _, f in ipairs(all) do if f.known then known[#known + 1] = f end end
        return #known > 0 and known or all              -- (none learned yet: every one seen, so it can be found)
    end
    if not ns.PlannerPlaces then
        if ns.Yes(InCombatLockdown()) then return nil, "fight" end
        if not (ns.LoadFolder and ns:LoadFolder("planner", true)) or not ns.PlannerPlaces then return nil, "folder" end
    end
    local src = ns.PlannerSource and ns.PlannerSource() or nil
    if not src and ns.PlannerLogSource then src = ns.PlannerLogSource() end      -- (no Questie, or not ready: the places you have visited)
    if not src then return {} end
    local ok, list = pcall(ns.PlannerPlaces, { source = src }, q.kind, q.arg)
    return ok and type(list) == "table" and list or {}
end

-- The nearest of `list` to where you stand, on your continent: { { place, yards } }, closest first, at most `most`.
-- nil when where you are can't be placed on the world map.
function ns.AskPlaceNearest(list, here, most)
    if type(here) ~= "table" or not ns.PlannerWorldPos then return nil end
    local c, x, y = ns.PlannerWorldPos(here.map, here.x, here.y)
    if not c then return nil end
    local out = {}
    for _, p in ipairs(list or {}) do
        if type(p) == "table" then
            local pc, px, py = ns.PlannerWorldPos(p.map, p.x, p.y)
            if pc == c then out[#out + 1] = { place = p, yards = sqrt((px - x) ^ 2 + (py - y) ^ 2) } end
        end
    end
    table.sort(out, function(a, b) return a.yards < b.yards end)
    for i = #out, (most or ns.ASK_PLACE_SHOWN) + 1, -1 do out[i] = nil end
    return out
end

local function ZoneName(map)
    if not (C_Map and C_Map.GetMapInfo) then return nil end
    local ok, info = pcall(C_Map.GetMapInfo, map)
    local name = ok and type(info) == "table" and info.name
    if type(name) == "string" and not Secret(name) and name ~= "" then return name end
end
local function Line(e)
    local p = e.place
    local name = (type(p.name) == "string" and not Secret(p.name)) and p.name or "?"
    local where = format("%s %.1f, %.1f", ZoneName(p.map) or "", tonumber(p.x) or 0, tonumber(p.y) or 0)
    return format(ns:Tr("%s, %s (about %d yards)"), name, ns.Trim(where), floor(e.yards / 10 + 0.5) * 10)
end

-- /fgui ask where is the nearest innkeeper: true when the question was about a place (answered here).
function ns:AskPlace(text)
    local q = ns.AskPlaceQuery(text)
    if not q then return false end
    local list, why = ns.AskPlaceList(q)
    if why == "fight" then ns:Print("Not during a fight."); return true end
    if why == "folder" then return false end                    -- (the planner folder is off: the settings search answers)
    local map, x, y
    if ns.GuideHere then map, x, y = ns.GuideHere() end
    local near = ns.AskPlaceNearest(list, map and x and { map = map, x = x, y = y } or nil)
    if near == nil then ns:Print("Where you are can't be placed on the map here, so nothing can be called near."); return true end
    if #near == 0 then
        ns:Print("No %s known on this continent yet: the add-on knows the places Questie has, and the ones you have visited.", q.label)
        return true
    end
    ns:PrintRaw(ns:AccentHex() .. format(ns:Tr("Nearest %s"), q.label) .. ":|r " .. Line(near[1]))
    for i = 2, #near do ns:PrintRaw("  " .. Line(near[i])) end
    local p = near[1].place
    if ns.SetWaypoint and ns:SetWaypoint(tonumber(p.x) or 0, tonumber(p.y) or 0, type(p.name) == "string" and p.name or q.label, tonumber(p.map), true) then
        ns:Print("The arrow points the way.")
    end
    return true
end
