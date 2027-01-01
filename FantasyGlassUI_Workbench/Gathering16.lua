local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" or type(ns.NewModule) ~= "function" then return end      -- (a test fixture without the module system: nothing to add)
local Secret = function(v) return ns:IsSecret(v) end
local floor, sqrt = math.floor, math.sqrt
local function Num(v)
    if Secret(v) or type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return nil end
    return v
end
local function Str(v)
    if Secret(v) or type(v) ~= "string" or v == "" then return nil end
    return v
end
local function Ask(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d, e, f, g = pcall(fn, ...)
    if not ok or Secret(a) then return nil end
    return a, b, c, d, e, f, g
end
local function Trim(s) return ns.Trim and ns.Trim(s or "") or (s or "") end
local function On(key) return type(ns.db) == "table" and ns.db[key] == true end

------------------------------------------------------------------------------------------
-- (16.0) The gatherer's route (gatherRoute16, in the Workbench pack, off as it comes). /fgui gatherroute [herbs|ore]
-- makes a loop through the herb and ore spots you have gathered in this zone (the planner's node memory) that your
-- skill can gather now, starting at the one nearest to you, and draws it on the world map: a line from spot to spot
-- and a dot at each. /fgui gatherroute off takes it away. It only draws: it never moves you or sets anything.
------------------------------------------------------------------------------------------
local HERBALISM, MINING = 182, 186
ns.GATHER16 = { most = 60, near = 1.0, passes = 4 }
-- The skill each node needs, by its name (the game's English names; a node by another name is shown, marked unknown).
ns.GATHER16_NEED = {
    ["Peacebloom"] = 1, ["Silverleaf"] = 1, ["Earthroot"] = 15, ["Mageroyal"] = 50, ["Briarthorn"] = 70, ["Stranglekelp"] = 85,
    ["Bruiseweed"] = 100, ["Wild Steelbloom"] = 115, ["Grave Moss"] = 120, ["Kingsblood"] = 125, ["Liferoot"] = 150,
    ["Fadeleaf"] = 160, ["Goldthorn"] = 170, ["Khadgar's Whisker"] = 185, ["Wintersbite"] = 195, ["Firebloom"] = 205,
    ["Purple Lotus"] = 210, ["Arthas' Tears"] = 220, ["Sungrass"] = 230, ["Blindweed"] = 235, ["Ghost Mushroom"] = 245,
    ["Gromsblood"] = 250, ["Golden Sansam"] = 260, ["Dreamfoil"] = 270, ["Mountain Silversage"] = 280, ["Plaguebloom"] = 285,
    ["Icecap"] = 290, ["Black Lotus"] = 300,
    ["Copper Vein"] = 1, ["Tin Vein"] = 65, ["Incendicite Mineral Vein"] = 65, ["Silver Vein"] = 75, ["Ooze Covered Silver Vein"] = 75,
    ["Lesser Bloodstone Deposit"] = 75, ["Iron Deposit"] = 125, ["Indurium Mineral Vein"] = 150, ["Gold Vein"] = 155,
    ["Ooze Covered Gold Vein"] = 155, ["Mithril Deposit"] = 175, ["Ooze Covered Mithril Deposit"] = 175,
    ["Truesilver Deposit"] = 230, ["Ooze Covered Truesilver Deposit"] = 230, ["Dark Iron Deposit"] = 230,
    ["Small Thorium Vein"] = 245, ["Ooze Covered Thorium Vein"] = 245, ["Rich Thorium Vein"] = 275, ["Ooze Covered Rich Thorium Vein"] = 275,
}
-- The spots that fit: nodes = { { name, x, y, skill (182|186) } }; kinds = { [182] = your herbalism, [186] = your mining }.
-- Spots closer than GATHER16.near (map percent) to one kept are left out. Returns { { name, x, y, kind, need } }.
function ns.GatherSpots16(nodes, kinds)
    local out = {}
    for _, n in ipairs(type(nodes) == "table" and nodes or {}) do
        local kind = type(n) == "table" and n.skill
        local skill = kinds and Num(kinds[kind])
        local x, y = type(n) == "table" and Num(n.x), type(n) == "table" and Num(n.y)
        if skill and x and y and Str(n.name) then
            local need = ns.GATHER16_NEED[n.name]
            if need == nil or need <= skill then
                local close = false
                for _, o in ipairs(out) do
                    if sqrt((o.x - x) ^ 2 + (o.y - y) ^ 2) < ns.GATHER16.near then close = true; break end
                end
                if not close and #out < ns.GATHER16.most then out[#out + 1] = { name = n.name, x = x, y = y, kind = kind, need = need } end
            end
        end
    end
    return out
end
-- A loop through the spots: the nearest one to `from` ({ x, y }) first, then the nearest each time, then shortened by
-- swapping crossed legs (2-opt). dist(a, b) gives the distance. Returns the order (indices) and the loop's length.
function ns.GatherLoop16(spots, from, dist)
    local n = type(spots) == "table" and #spots or 0
    if n == 0 then return {}, 0 end
    dist = dist or function(a, b) return sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) end
    local first, best = 1, math.huge
    if type(from) == "table" and Num(from.x) and Num(from.y) then
        for i, s in ipairs(spots) do local d = dist(from, s); if d < best then first, best = i, d end end
    end
    local used, order = { [first] = true }, { first }
    for _ = 2, n do
        local at, pick, d0 = order[#order], nil, math.huge
        for j = 1, n do
            if not used[j] then local d = dist(spots[at], spots[j]); if d < d0 then pick, d0 = j, d end end
        end
        used[pick] = true
        order[#order + 1] = pick
    end
    local function D(i, j) return dist(spots[order[i]], spots[order[(j - 1) % n + 1]]) end
    for _ = 1, ns.GATHER16.passes do
        local better = false
        for i = 1, n - 2 do
            for j = i + 2, n do
                if not (i == 1 and j == n) then
                    if D(i, i + 1) + D(j, j + 1) > D(i, j) + D(i + 1, j + 1) + 1e-9 then
                        local a, b = i + 1, j                     -- (the legs between turn round)
                        while a < b do order[a], order[b] = order[b], order[a]; a, b = a + 1, b - 1 end
                        better = true
                    end
                end
            end
        end
        if not better then break end
    end
    local length = 0
    for i = 1, n do length = length + D(i, i + 1) end
    return order, length
end
-- Your gathering skills now: { [182] = skill, [186] = skill }.
local function Kinds()
    local out = {}
    if type(GetProfessions) ~= "function" or type(GetProfessionInfo) ~= "function" then return out end
    local list = { pcall(GetProfessions) }
    if not list[1] then return out end
    for k = 2, 3 do
        local index = Num(list[k])
        if index then
            local _, _, rank, _, _, _, line = Ask(GetProfessionInfo, index)
            if Num(line) and Num(rank) and (line == HERBALISM or line == MINING) then out[line] = rank end
        end
    end
    return out
end
local route                                                  -- { map, spots, order, yards } while one is drawn
local function World(map, s)
    if type(ns.PlannerWorldPos) ~= "function" then return nil end
    local c, x, y = ns.PlannerWorldPos(map, s.x, s.y)
    if c and Num(x) and Num(y) then return x, y end
end
function ns:GatherRoute16(text)
    if not On("gatherRoute16") then ns:Print("Switch on \"Gatherer's route on the map\" in Bags and items first."); return false end
    local word = Trim(text):lower()
    if word == "off" or word == "clear" then route = nil; if ns.GatherDraw16 then ns.GatherDraw16() end; ns:Print("Gatherer's route: taken off the map."); return true end
    local kinds = Kinds()
    if word:find("^herb") then kinds[MINING] = nil elseif word:find("^ore") or word:find("^min") then kinds[HERBALISM] = nil end
    if not (kinds[HERBALISM] or kinds[MINING]) then ns:Print("Gatherer's route: this character has no herbalism or mining to gather with."); return false end
    local map, px, py
    if ns.GuideHere then map, px, py = ns.GuideHere() end
    map = Num(map)
    if not map then ns:Print("Gatherer's route: the game can't say where you are just now."); return false end
    local nodes = {}
    local root = type(ns.root) == "table" and ns.root or {}
    for _, store in ipairs({ root.plannerNodesSeen, root.goldNodesSeen }) do
        for _, n in ipairs(type(store) == "table" and type(store[map]) == "table" and store[map] or {}) do nodes[#nodes + 1] = n end
    end
    local spots = ns.GatherSpots16(nodes, kinds)
    if #spots < 3 then ns:Print("Gatherer's route: fewer than three spots you can gather are known in this zone. Gather a few more first."); return false end
    local worldOk = true
    for _, s in ipairs(spots) do s.wx, s.wy = World(map, s); if not s.wx then worldOk = false end end
    local here = { x = Num(px) or 50, y = Num(py) or 50 }
    here.wx, here.wy = World(map, here)
    local function Dist(a, b)
        if worldOk and a.wx and b.wx then return sqrt((a.wx - b.wx) ^ 2 + (a.wy - b.wy) ^ 2) end
        return sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) * 10
    end
    local order, length = ns.GatherLoop16(spots, here, Dist)
    route = { map = map, spots = spots, order = order }
    local lines, dim = {}, ns:ToneHex("dim")
    lines[#lines + 1] = { left = format(ns:TrN(#spots, "%d spot, a loop of about %d yards", "%d spots, a loop of about %d yards"), #spots, floor(length + 0.5)), wrap = true }
    for i, k in ipairs(order) do
        local s = spots[k]
        local nextSpot = spots[order[i % #order + 1]]
        local need = s.need and format(ns:Tr("skill %d"), s.need) or ns:Tr("skill not known")
        lines[#lines + 1] = { left = format("%d. %s  %s(%.0f, %.0f)|r", i, s.name, dim, s.x, s.y), right = dim .. need .. "   " .. format(ns:Tr("%d yd to the next"), floor(Dist(s, nextSpot) + 0.5)) .. "|r" }
    end
    if ns.GatherDraw16 then ns.GatherDraw16() end
    ns:ShowList("GatherRoute16", "Gatherer's route", lines, "Drawn on the world map of this zone. /fgui gatherroute off takes it away.", 460, 400)
    return true
end
ns.gatherRoute16 = function() return route end

-- The drawing: a holder on the world map's canvas, lines between the spots in order, a dot at each.
local holder, holderCanvas, lines, dots = nil, nil, {}, {}
local function Canvas()
    local map = _G.WorldMapFrame
    local canvas = type(map) == "table" and ((map.ScrollContainer and map.ScrollContainer.Child) or (map.GetCanvas and map:GetCanvas()))
    if type(canvas) ~= "table" or not canvas.GetWidth then return nil end
    return canvas, map
end
local function Holder(canvas)
    if holder and holderCanvas == canvas then return holder end
    if holder then holder:Hide() end
    holder, holderCanvas, lines, dots = CreateFrame("Frame", nil, canvas), canvas, {}, {}
    holder:SetSize(1, 1)
    holder:SetPoint("TOPLEFT", canvas, "TOPLEFT", 0, 0)
    holder:SetFrameLevel((tonumber(canvas:GetFrameLevel()) or 1) + 15)
    return holder
end
local function Line(i)
    if not lines[i] then
        if not holder.CreateLine then return nil end
        local l = holder:CreateLine(nil, "OVERLAY")
        l:SetThickness(2)
        l:SetTexture(ns.FLAT)
        ns:Paint(l, "SetVertexColor", "@accent", 0.7)
        lines[i] = l
    end
    return lines[i]
end
local function Dot(i)
    if not dots[i] then
        local d = holder:CreateTexture(nil, "OVERLAY")
        d:SetTexture(ns.MEDIA .. "dot.tga")
        ns:Paint(d, "SetVertexColor", "@light", 0.95)
        dots[i] = d
    end
    return dots[i]
end
function ns.GatherDraw16()
    local nl, nd = 0, 0
    local canvas, map = Canvas()
    local id = map and map.GetMapID and Num((Ask(map.GetMapID, map)))
    if canvas and route and id == route.map and not ns.Yes((Ask(InCombatLockdown))) then
        local w, h = Num((Ask(canvas.GetWidth, canvas))), Num((Ask(canvas.GetHeight, canvas)))
        if w and h and w > 0 and h > 0 then
            Holder(canvas)
            local scale = Num((Ask(canvas.GetScale, canvas))) or 1
            local size = scale > 0 and (1 / scale) or 1
            holder:SetScale(size)
            holder:Show()
            local function At(x, y) return ns.MapDotOffset(x / 100, y / 100, w, h, size) end
            local order, spots = route.order, route.spots
            for i, k in ipairs(order) do
                local a, b = spots[k], spots[order[i % #order + 1]]
                local l = Line(i)
                if l then
                    local ax, ay = At(a.x, a.y)
                    local bx, by = At(b.x, b.y)
                    l:SetStartPoint("TOPLEFT", holder, ax, ay)
                    l:SetEndPoint("TOPLEFT", holder, bx, by)
                    l:Show()
                    nl = i
                end
                local d = Dot(i)
                d:SetSize(i == 1 and 14 or 10, i == 1 and 14 or 10)
                d:ClearAllPoints()
                d:SetPoint("CENTER", holder, "TOPLEFT", At(a.x, a.y))
                d:Show()
                nd = i
            end
        end
    end
    for i = nl + 1, #lines do lines[i]:Hide() end
    for i = nd + 1, #dots do dots[i]:Hide() end
    return nl, nd
end
ns:NewModule("gatherRoute16", function()
    local lastKey
    ns:Every(0.5, "Gatherer's route", function()
        if not route and not lastKey then return end
        local canvas, map = Canvas()
        if not (canvas and map.IsShown and ns.Yes(map:IsShown())) then lastKey = nil; return end
        local key = tostring(map.GetMapID and Num((Ask(map.GetMapID, map)))) .. ":" .. tostring(Num((Ask(canvas.GetScale, canvas)))) .. ":" .. tostring(route and route.map)
        if key ~= lastKey then lastKey = key; ns.GatherDraw16() end
    end)
end)

if type(ns.toolCommands) == "table" and ns.toolCommands.gatherroute == nil then
    ns.toolCommands.gatherroute = function(t) return ns:GatherRoute16(t) end
end
-- (the Workbench's own 16.0 switches are shown and started only while this pack is loaded: Core.lua)
ns.workbenchReady16 = true
