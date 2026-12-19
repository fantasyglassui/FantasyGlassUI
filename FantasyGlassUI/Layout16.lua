local _, ns = ...

------------------------------------------------------------------------------------------
-- (16.0, batch D) Move mode and the layout:
--   * moveGrid16    the snap grid's size, 4 to 64 (8 as before); its lines show only while panels are moved
--   * moveGuides16  while a panel is dragged, lines in your accent where its edges or middle line up with
--                   another panel's or the screen's middle
--   * edgeDock16    a panel left against an edge of the screen slides out of the way, a sliver showing, and
--                   comes back as you point at it; never in a fight, never in move mode, never a protected frame
-- Layouts as one line to share were already there (/fgui layout, Profiles.lua): no theme in them.
------------------------------------------------------------------------------------------

-- Grid size ---------------------------------------------------------------------------------------
function ns.MoveGridSize16(v)
    if v == nil and type(ns.db) == "table" then v = ns.db.moveGrid16 end
    v = tonumber(v)
    if not v or v ~= v then return 8 end
    return math.max(4, math.min(64, math.floor(v + 0.5)))
end
-- The grid's lines: a multiple of the snap size near 64 apart, so they are never a wall of lines.
function ns.MoveGridLines16(size)
    size = ns.MoveGridSize16(size)
    return size * math.max(1, math.floor(64 / size))
end

-- Alignment guides ------------------------------------------------------------------------------
-- rect = { left, right, top, bottom }. Returns the x's and y's (at most two each) where `mine` lines up with
-- one of `others` (or the screen's middle, cx and cy) within `tol`.
function ns.AlignGuides16(mine, others, tol, cx, cy)
    tol = tol or 3
    local xs, ys, seenX, seenY = {}, {}, {}, {}
    local function add(list, seen, v)
        local key = math.floor(v + 0.5)
        if not seen[key] and #list < 2 then seen[key] = true; list[#list + 1] = v end
    end
    if type(mine) ~= "table" then return xs, ys end
    local mx = { mine[1], mine[2], (mine[1] + mine[2]) / 2 }
    local my = { mine[3], mine[4], (mine[3] + mine[4]) / 2 }
    local function match(axisMine, axisOther, list, seen)
        for _, a in ipairs(axisMine) do
            for _, b in ipairs(axisOther) do
                if math.abs(a - b) <= tol then add(list, seen, b) end
            end
        end
    end
    for _, o in ipairs(others or {}) do
        if type(o) == "table" then
            match(mx, { o[1], o[2], (o[1] + o[2]) / 2 }, xs, seenX)
            match(my, { o[3], o[4], (o[3] + o[4]) / 2 }, ys, seenY)
        end
    end
    if type(cx) == "number" then match({ mx[3] }, { cx }, xs, seenX) end
    if type(cy) == "number" then match({ my[3] }, { cy }, ys, seenY) end
    return xs, ys
end
local function Rect(frame)
    local ok, l, b, w, h = pcall(function() return frame:GetLeft(), frame:GetBottom(), frame:GetWidth(), frame:GetHeight() end)
    if not ok then return nil end
    local fs, us = frame:GetEffectiveScale(), UIParent:GetEffectiveScale()
    for _, v in ipairs({ l, b, w, h, fs, us }) do if type(v) ~= "number" or ns:IsSecret(v) then return nil end end
    if us <= 0 then return nil end
    local k = fs / us
    return { l * k, (l + w) * k, (b + h) * k, b * k }
end
ns.MoveRect16 = Rect
local guides
local function GuideFrame()
    if guides then return guides end
    guides = CreateFrame("Frame", nil, UIParent)
    guides:SetAllPoints(UIParent)
    guides:SetFrameStrata("TOOLTIP")
    guides:EnableMouse(false)
    guides.v, guides.h = {}, {}
    for i = 1, 2 do
        local v = guides:CreateTexture(nil, "OVERLAY"); v:SetTexture(ns.FLAT); v:SetWidth(1)
        ns:Paint(v, "SetVertexColor", "@accent", 0.9); v:Hide(); guides.v[i] = v
        local h = guides:CreateTexture(nil, "OVERLAY"); h:SetTexture(ns.FLAT); h:SetHeight(1)
        ns:Paint(h, "SetVertexColor", "@accent", 0.9); h:Hide(); guides.h[i] = h
    end
    guides:Hide()
    return guides
end
function ns.MoveGuidesStart16(frame)
    if type(ns.db) ~= "table" or ns.db.moveGuides16 ~= true or type(frame) ~= "table" then return false end
    local g = GuideFrame()
    local acc = 0
    g:SetScript("OnUpdate", function(_, e)
        acc = acc + (e or 0)
        if acc < 0.03 then return end
        acc = 0
        local mine = Rect(frame)
        local others = {}
        for _, m in ipairs(ns.movables or {}) do
            if m.frame ~= frame and not m.ruleHidden and ns.Yes(m.frame:IsShown()) then
                local r = Rect(m.frame)
                if r then others[#others + 1] = r end
            end
        end
        local w, h = UIParent:GetWidth(), UIParent:GetHeight()
        local xs, ys = ns.AlignGuides16(mine, others, 3, (type(w) == "number") and w / 2 or nil, (type(h) == "number") and h / 2 or nil)
        for i = 1, 2 do
            local v, hz = g.v[i], g.h[i]
            if xs[i] then
                v:ClearAllPoints(); v:SetPoint("TOP", UIParent, "TOPLEFT", xs[i], 0); v:SetPoint("BOTTOM", UIParent, "BOTTOMLEFT", xs[i], 0); v:Show()
            else v:Hide() end
            if ys[i] then
                hz:ClearAllPoints(); hz:SetPoint("LEFT", UIParent, "BOTTOMLEFT", 0, ys[i]); hz:SetPoint("RIGHT", UIParent, "BOTTOMRIGHT", 0, ys[i]); hz:Show()
            else hz:Hide() end
        end
    end)
    g:Show()
    return true
end
function ns.MoveGuidesStop16()
    if not guides then return end
    guides:SetScript("OnUpdate", nil)
    guides:Hide()
end

-- Edge docking ----------------------------------------------------------------------------------
ns.DOCK_SLIVER16 = 6
-- Which edge a panel is left against (rect in screen units, the screen w x h), or nil.
function ns.DockSide16(rect, w, h, tol)
    if type(rect) ~= "table" or type(w) ~= "number" or type(h) ~= "number" then return nil end
    tol = tol or 2
    if rect[1] <= tol then return "LEFT" end
    if rect[2] >= w - tol then return "RIGHT" end
    if rect[3] >= h - tol then return "TOP" end
    if rect[4] <= tol then return "BOTTOM" end
    return nil
end
-- How far (screen units) a docked panel moves to leave only a sliver showing.
function ns.DockShift16(side, rect, sliver)
    sliver = sliver or ns.DOCK_SLIVER16
    if type(rect) ~= "table" then return 0, 0 end
    local pw, ph = rect[2] - rect[1], rect[3] - rect[4]
    if side == "LEFT" then return -(pw - sliver), 0 end
    if side == "RIGHT" then return pw - sliver, 0 end
    if side == "TOP" then return 0, ph - sliver end
    if side == "BOTTOM" then return 0, -(ph - sliver) end
    return 0, 0
end
ns:NewModule("edgeDock16", function()
    local docked = {}                                          -- [entry] = { side, dx, dy, cur }
    local function Protected(f)
        if not f.IsProtected then return false end
        local ok, p = pcall(f.IsProtected, f)
        return not ok or ns:IsSecret(p) or (p and true or false)
    end
    local function Put(m, k)
        local pos = ns.db.pos and ns.db.pos[m.key]
        local d = docked[m]
        if type(pos) ~= "table" or not d then return end
        local scale = m.frame:GetEffectiveScale() / UIParent:GetEffectiveScale()
        if type(scale) ~= "number" or scale <= 0 then scale = 1 end
        pcall(m.frame.ClearAllPoints, m.frame)
        pcall(m.frame.SetPoint, m.frame, pos[1], UIParent, pos[2], pos[3] + d.dx * k / scale, pos[4] + d.dy * k / scale)
    end
    local function Release(m)
        local d = docked[m]
        if not d then return end
        Put(m, 0)
        if m.frame.SetClampedToScreen then pcall(m.frame.SetClampedToScreen, m.frame, true) end
        docked[m] = nil
    end
    local function ReleaseAll() for m in pairs(docked) do Release(m) end end
    ns.EdgeDockRelease16 = ReleaseAll
    local function Scan()
        if InCombatLockdown() or ns.moving or ns.db.edgeDock16 ~= true then ReleaseAll(); return end
        local w, h = UIParent:GetWidth(), UIParent:GetHeight()
        for m, d in pairs(docked) do                           -- (moved or laid out since: let go, looked at again)
            local pos = ns.db.pos and ns.db.pos[m.key]
            if type(pos) ~= "table" or pos[1] ~= d.pos[1] or pos[3] ~= d.pos[3] or pos[4] ~= d.pos[4] then Release(m) end
        end
        for _, m in ipairs(ns.movables or {}) do
            local f = m.frame
            if not docked[m] and type(f) == "table" and not Protected(f) and ns.Yes(f:IsShown()) and type(ns.db.pos) == "table" and type(ns.db.pos[m.key]) == "table" then
                local r = Rect(f)
                local side = ns.DockSide16(r, w, h)
                if side then
                    local dx, dy = ns.DockShift16(side, r)
                    local pos = ns.db.pos[m.key]
                    docked[m] = { side = side, dx = dx, dy = dy, cur = 0, pos = { pos[1], pos[2], pos[3], pos[4] } }
                    if f.SetClampedToScreen then pcall(f.SetClampedToScreen, f, false) end
                end
            end
        end
    end
    local function Tick()
        if InCombatLockdown() or ns.moving then if next(docked) then ReleaseAll() end return end
        for m, d in pairs(docked) do
            local ok, over = pcall(m.frame.IsMouseOver, m.frame, 8, -8, -8, 8)
            local want = (ok and ns.Yes(over)) and 0 or 1
            if d.cur ~= want then
                if ns:Motion() then d.cur = (want > d.cur) and math.min(want, d.cur + 0.25) or math.max(want, d.cur - 0.35)
                else d.cur = want end
                Put(m, d.cur)
            end
        end
    end
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_REGEN_DISABLED")
    ev:SetScript("OnEvent", function() ReleaseAll() end)       -- (not protected frames, so this is allowed even now)
    ns:Every(1, "Edge docking", Scan)
    ns:Every(0.05, "Edge docking slide", Tick)
end)
