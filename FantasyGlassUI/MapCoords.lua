local _, ns = ...

-- Coordinates on the world map: where you are, and where the mouse is pointing, in the bottom left
-- corner of the map. Both are for the map being looked at, so if you are viewing another zone
-- there is no "you" to show.
function ns.MapCoordsText(px, py, cx, cy)
    local parts = {}
    local function coordinate(v) return type(v) == "number" and not ns:IsSecret(v) and v >= 0 and v <= 1 end
    if coordinate(px) and coordinate(py) then
        parts[#parts + 1] = ns:Tr("You") .. "  " .. format("%.1f, %.1f", px * 100, py * 100)
    end
    if coordinate(cx) and coordinate(cy) then
        parts[#parts + 1] = ns:Tr("Cursor") .. "  " .. format("%.1f, %.1f", cx * 100, cy * 100)
    end
    return table.concat(parts, "      ")
end

ns:NewModule("mapCoords", function()
    local map = _G.WorldMapFrame
    if type(map) ~= "table" or not ns:Usable(map) or not (C_Map and C_Map.GetPlayerMapPosition) then return end
    local canvas = (type(map.ScrollContainer) == "table" and ns:Usable(map.ScrollContainer)) and map.ScrollContainer or map

    local f = CreateFrame("Frame", "FantasyGlassUIMapCoords", map)
    f:SetSize(300, 18)
    f:SetPoint("BOTTOMLEFT", canvas, "BOTTOMLEFT", 8, 6)
    f:SetFrameLevel((canvas:GetFrameLevel() or 1) + 30)
    f.text = ns:NewText(f, 12, "LEFT")
    f.text:SetPoint("LEFT", 0, 0)
    f.text:SetTextColor(1, 1, 1)
    if f.text.SetShadowOffset then f.text:SetShadowOffset(1, -1); f.text:SetShadowColor(0, 0, 0, 1) end

    local function Player()
        local id = ns.SafeNumber(map, "GetMapID")
        if not id or not (id > 0 and id < math.huge and id == math.floor(id)) then return end
        local ok, pos = pcall(C_Map.GetPlayerMapPosition, id, "player")
        if not ok or type(pos) ~= "table" or ns:IsSecret(pos) or type(pos.GetXY) ~= "function" then return end
        local read, x, y = pcall(pos.GetXY, pos)
        if not read or ns:IsSecret(x) or ns:IsSecret(y) then return end
        return x, y
    end
    local function Cursor()
        if canvas == map or not canvas.GetNormalizedCursorPosition then return end
        local okO, over = pcall(canvas.IsMouseOver, canvas)
        if not okO or ns:IsSecret(over) or over ~= true then return end
        local ok, x, y = pcall(canvas.GetNormalizedCursorPosition, canvas)
        if ok and not ns:IsSecret(x) and not ns:IsSecret(y) then return x, y end
    end
    local last
    f:SetScript("OnUpdate", ns:Throttle("Map coordinates", 0.1, function()
        local px, py = Player()
        local cx, cy = Cursor()
        local text = ns.MapCoordsText(px, py, cx, cy)
        if text ~= last then f.text:SetText(text); last = text end
    end))
end)
