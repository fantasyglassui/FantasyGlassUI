-- (14.0) World map overlays (/fgui world): small pins for your marks on the map's own canvas (never the map
-- window), reused, frozen in a fight. A window of switches turns the layers on and off.
local _, ns = ...
local H, R, S, A = ns.roadmap, ns.nextRuntime, ns.fantasy15, ns.api
local O = {}
S.overlay = O
local colors = {
    death = { 1, 0.2, 0.2 },
    enemy = { 1, 0.5, 0.2 },
    competition = { 1, 0.8, 0.2 },
    discovery = { 0.3, 0.8, 1 },
    bookmark = { 0.8, 0.5, 1 },
    hazard = { 1, 0.35, 0.1 },
    resource = { 0.25, 0.9, 0.4 },
}
function O.points(map, filter)
    local list = {}
    if not H.id(map) then return list end
    for _, p in ipairs(S.atlas.list(map)) do
        if colors[p.kind] and H.num(p.x, 0, 1) and H.num(p.y, 0, 1) and (not filter or filter[p.kind]) then
            list[#list + 1] = p
        end
    end
    if not filter or filter.resource then
        local g = ns.nextGathering.gatherMap(map)
        for cell, n in pairs(g and g.nodes or {}) do
            local x, y = cell:match("^(%d+):(%d+)$")
            x, y = tonumber(x), tonumber(y)
            if x and y and x < 20 and y < 20 and H.num(n, 1) then
                list[#list + 1] = { kind = "resource", map = map, x = (x + 0.5) / 20, y = (y + 0.5) / 20, count = n }
            end
        end
    end
    local kinds = {
        rare = "enemy",
        treasure = "discovery",
        herb = "resource",
        ore = "resource",
        fish = "resource",
        event = "discovery",
        explore = "discovery",
    }
    for _, p in ipairs(H.world.list(map)) do
        local kind = kinds[p.kind]
        if kind and (not filter or filter[kind]) and H.num(p.x, 0, 1) and H.num(p.y, 0, 1) then
            list[#list + 1] = { kind = kind, map = map, x = p.x, y = p.y }
        end
    end
    local out = {}
    for i = math.max(1, #list - 199), #list do out[#out + 1] = list[i] end
    return out
end
local function settings()
    local t = S.store("overlay")
    if not t then return nil end
    if type(t.layers) ~= "table" then
        t.layers = {}
        for k in pairs(colors) do t.layers[k] = true end
    end
    return t
end
local parent, pins, last = nil, {}, nil
local pools = setmetatable({}, { __mode = "k" })
local function clear()
    last = nil
    if not parent or not R.frameWritable(WorldMapFrame) or not R.frameWritable(parent) then return end
    for _, p in ipairs(pins) do p:Hide() end
end
function O.refresh(force)
    local s = settings()
    local map = WorldMapFrame
    if R.inCombat() then
        last = nil
        return
    end
    if not s or not s.enabled or not R.frameWritable(map) or R.boolean(R.frameRead(map, "IsShown")) ~= true then
        clear()
        return
    end
    local canvas = R.frameRead(map, "GetCanvas")
    if not R.frameWritable(canvas) or type(R.field(canvas, "CreateTexture")) ~= "function" then
        clear()
        return
    end
    local id = H.id(R.frameRead(map, "GetMapID"))
    local w, h = R.number(R.frameRead(canvas, "GetWidth")), R.number(R.frameRead(canvas, "GetHeight"))
    if not id or not w or not h or w <= 0 or h <= 0 then
        clear()
        return
    end
    if canvas ~= parent then
        clear()
        parent = canvas
        pools[canvas] = pools[canvas] or {}
        pins = pools[canvas]
    end
    local pts = O.points(id, s.layers)
    local sig = { id, w, h }
    for _, p in ipairs(pts) do sig[#sig + 1] = p.kind .. ":" .. p.x .. ":" .. p.y end
    sig = table.concat(sig, ";")
    if not force and sig == last then return end
    last = sig
    for i, p in ipairs(pts) do
        local tex = pins[i]
        if not tex then
            tex = canvas:CreateTexture(nil, "OVERLAY")
            tex:SetSize(7, 7)
            pins[i] = tex
        end
        local c = colors[p.kind]
        if ns.StarcutPin then
            ns.StarcutPin(tex, c[1], c[2], c[3], 0.85)
        else
            tex:SetColorTexture(c[1], c[2], c[3], 0.85)
        end
        tex:ClearAllPoints()
        tex:SetPoint("CENTER", canvas, "TOPLEFT", p.x * w, -p.y * h)
        tex:Show()
    end
    for i = #pts + 1, #pins do pins[i]:Hide() end
end
local cancel
function O.enable(on)
    if R.inCombat() then return nil, "Outside combat only" end
    local s = settings()
    if not s then return nil, "Unavailable" end
    s.enabled = on == true
    if s.enabled then
        if not cancel then cancel = R.every("atlas:overlay", 1, function() O.refresh(false) end, true) end
        O.refresh(true)
    else
        if cancel then
            cancel()
            cancel = nil
        end
        clear()
    end
    return true
end
function O.layer(kind, on)
    if R.inCombat() or not colors[kind] then return nil, "Unavailable" end
    local s = settings()
    if not s then return nil, "Unavailable" end
    s.layers[kind] = on == true
    O.refresh(true)
    return true
end
local panel
function O.show()
    if R.inCombat() then return end
    if not panel then
        local K = R.kit
        panel = K.window("WorldMapOverlays", 310, 310, "World map overlays")   -- (14.0) the add-on's own window and switches
        panel.checks = {}
        -- Each switch shows what is saved after its change: a refused change (a fight began) springs back.
        local function sync()
            local s = settings()
            if not s then return end
            panel.checks.enabled:SetChecked(s.enabled == true)
            for k in pairs(colors) do panel.checks[k]:SetChecked(s.layers[k] == true) end
        end
        local function check(key, label, y, fn)
            local c = K.switch(panel, label, false, function(on)
                if not R.inCombat() then fn(on) end
                sync()
            end)
            c:SetPoint("TOPLEFT", 30, y)
            local dot = colors[key] and panel:CreateTexture(nil, "ARTWORK")       -- (the layer's pin color, as on the map)
            if dot then
                dot:SetSize(8, 8)
                dot:SetPoint("RIGHT", c, "LEFT", -8, 0)
                local col = colors[key]
                dot:SetColorTexture(col[1], col[2], col[3], 0.85)
            end
            panel.checks[key] = c
        end
        check("enabled", "Enable overlays", -44, O.enable)
        local labels = {
            death = "Deaths",
            enemy = "Enemies",
            competition = "Competition",
            discovery = "Discoveries",
            bookmark = "Bookmarks",
            hazard = "Hazards",
            resource = "Resources",
        }
        for i, k in ipairs({ "death", "enemy", "competition", "discovery", "bookmark", "hazard", "resource" }) do
            local kind = k
            check(k, labels[k], -50 - i * 30, function(v) O.layer(kind, v) end)
        end
    end
    local s = settings()
    if not s then return end
    panel.checks.enabled:SetChecked(s.enabled == true)
    for k in pairs(colors) do panel.checks[k]:SetChecked(s.layers[k] == true) end
    panel:Show()
end
R.subscribe("atlas:combat", "PLAYER_REGEN_DISABLED", function() last = nil end)
R.subscribe("atlas:regen", "PLAYER_REGEN_ENABLED", function() O.refresh(true) end)
R.subscribe("atlas:login", "PLAYER_ENTERING_WORLD", function()
    local s = settings()
    if s and s.enabled and not R.inCombat() then O.enable(true) end
end)
A.RegisterCommand("atlaslayers", O.show, "World map overlays")
A.RegisterToolWindow("World map overlays", O.show, { id = "fgui:atlas", category = "The world" })
