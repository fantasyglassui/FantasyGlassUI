local _, ns = ...
-- (15.7) Move mode: panels you drag and scale, undo, snapping, finding a setting, moving the game's own frames and the panel settings, moved out of Skin.lua as it was. It loads right after Skin.lua (FantasyGlassUI.toc).

-- Movable, scalable panels (/fgui move) ----------------------------------------------
ns.movables = {}
ns.moving = false

local function ValidPos(pos)
    return type(pos) == "table" and type(pos[1]) == "string" and type(pos[2]) == "string"
       and type(pos[3]) == "number" and type(pos[4]) == "number"
end

local function ClampScale(v)
    v = tonumber(v)
    if not v then return nil end
    return math.max(0.5, math.min(3, v))                  -- (17.0: up to 3, for a 4K screen)
end

-- Undo ---------------------------------------------------------------------------------------------------------
-- Every change to where a panel sits or how big it is (a drag, a nudge, Center, Reset, a scale
-- slider, a role layout) first notes how things were. Undo puts the most recent change back. The
-- notes are kept for the session, thirty deep.
--   * a run of nudges on one panel, or one drag of a scale slider, counts as a single step
--   * a step may cover several panels at once (a role layout moves many)
ns.undoStack = {}
local function CopyPos(pos) return ValidPos(pos) and { pos[1], pos[2], pos[3], pos[4] } or false end
function ns:PushUndo(keys, what, label)
    if type(keys) ~= "table" then keys = { keys } end
    local top, now = ns.undoStack[#ns.undoStack], GetTime()
    if what and top and top.what == what and top.first == keys[1] and now - top.at < 2 then
        top.at = now                                         -- still the same nudge-nudge-nudge, or the same slider drag
        return top
    end
    local step = { what = what, label = label, at = now, first = keys[1], panels = {} }
    for _, key in ipairs(keys) do
        step.panels[#step.panels + 1] = {
            key = key, pos = CopyPos(ns.db.pos[key]), scale = ns.db.scale[key] or false,
            show = (type(ns.db.panelShow) == "table" and ns.db.panelShow[key]) or false,
        }
    end
    ns.undoStack[#ns.undoStack + 1] = step
    while #ns.undoStack > 30 do table.remove(ns.undoStack, 1) end
    if ns.RefreshMoveBar then ns:RefreshMoveBar() end
    return step
end
local FindMovable                                            -- (defined further down)
function ns:Undo()
    local step = ns.undoStack[#ns.undoStack]
    if not step then ns:Print("Nothing to undo."); return false end
    if InCombatLockdown() then ns:Print("Panels can't be moved in combat."); return false end
    ns.undoStack[#ns.undoStack] = nil
    ns:PutPanels(step.panels)
    ns:Print("Undone: %s.", ns:Tr(tostring(step.label or "the last change")))
    return true
end
-- Puts each panel in the list ({ key, pos, scale, show }, false for "none saved") where it says, on screen too.
function ns:PutPanels(list)
    if type(ns.db.pos) ~= "table" then ns.db.pos = {} end
    if type(ns.db.scale) ~= "table" then ns.db.scale = {} end
    for _, was in ipairs(list) do
        ns.db.pos[was.key] = was.pos or nil
        ns.db.scale[was.key] = was.scale or nil
        if type(ns.db.panelShow) ~= "table" then ns.db.panelShow = {} end
        ns.db.panelShow[was.key] = was.show or nil
        local m = FindMovable(was.key)
        if m then
            m.frame:SetScale(ClampScale(was.scale) or 1)
            if was.pos then
                m.frame:ClearAllPoints()
                m.frame:SetPoint(was.pos[1], UIParent, was.pos[2], was.pos[3], was.pos[4])
                if m.onMoved then pcall(m.onMoved) end
            elseif m.onReset then
                pcall(m.onReset)                             -- it had never been moved: back to the game's own place
            elseif m.home then
                m.frame:ClearAllPoints()
                m.frame:SetPoint(m.home[1], UIParent, m.home[2], m.home[3], m.home[4])
            end
        end
    end
    ns:PanelShowTick()
    if ns.RefreshMoveBar then ns:RefreshMoveBar() end
    if ns.RefreshPanelMenu then ns:RefreshPanelMenu() end
end

-- Snapping to other panels ---------------------------------------------------------------------------------
-- rect and each of others: { left, right, top, bottom } in screen units. Returns how far to shift
-- rect, across and up, so that one of its edges meets an edge of another panel: its left against
-- their left or right, its top against their top or bottom, and so on. Only the nearest edge on
-- each axis counts, and only within `reach`; a panel has to overlap or nearly overlap the other on
-- the opposite axis, so that things on far sides of the screen do not pull on each other.
function ns.SnapToPanels(rect, others, reach)
    reach = reach or 10
    local bestX, bestY
    local function near(a1, a2, b1, b2) return a1 <= b2 + 40 and b1 <= a2 + 40 end
    for _, o in ipairs(others) do
        if near(rect[4], rect[3], o[4], o[3]) then           -- level with it: line up left and right edges
            for _, mine in ipairs({ rect[1], rect[2] }) do
                for _, theirs in ipairs({ o[1], o[2] }) do
                    local d = theirs - mine
                    if math.abs(d) <= reach and (not bestX or math.abs(d) < math.abs(bestX)) then bestX = d end
                end
            end
        end
        if near(rect[1], rect[2], o[1], o[2]) then           -- above or below it: line up top and bottom edges
            for _, mine in ipairs({ rect[3], rect[4] }) do
                for _, theirs in ipairs({ o[3], o[4] }) do
                    local d = theirs - mine
                    if math.abs(d) <= reach and (not bestY or math.abs(d) < math.abs(bestY)) then bestY = d end
                end
            end
        end
    end
    return bestX or 0, bestY or 0
end
-- A frame's edges in screen units, or nil if it has no place yet.
local function ScreenRect(frame)
    local l, b, w, h = frame:GetLeft(), frame:GetBottom(), frame:GetWidth(), frame:GetHeight()
    local fs, us = frame:GetEffectiveScale(), UIParent:GetEffectiveScale()
    if type(l) ~= "number" or type(b) ~= "number" or type(w) ~= "number" or type(h) ~= "number" or type(fs) ~= "number" or type(us) ~= "number" or us <= 0 then return nil end
    local k = fs / us
    return { l * k, (l + w) * k, (b + h) * k, b * k }
end

-- (14.0) Under Starcut, move mode marks the point each panel is held by with a small diamond (and the
-- grid's centre with a bigger one). The point is the panel's own first anchor: "CENTER" once it was dragged.
local VALID_POINTS = { TOPLEFT = true, TOP = true, TOPRIGHT = true, LEFT = true, CENTER = true, RIGHT = true, BOTTOMLEFT = true, BOTTOM = true, BOTTOMRIGHT = true }
function ns.MoveAnchorPoint(frame)
    local ok, point = pcall(function() return frame:GetPoint(1) end)
    if ok and type(point) == "string" and VALID_POINTS[point] then return point end
    return "CENTER"
end
function ns.MoveAnchorsOn() return ns.StarcutFrames() and true or false end
local function MoveDiamond(parent, size, layer)
    local back = parent:CreateTexture(nil, layer or "OVERLAY", nil, 6)
    back:SetTexture(ns.MEDIA .. "starcut\\diamond")
    back:SetSize(size + 4, size + 4)
    ns:Paint(back, "SetVertexColor", "@bg", 0.95)
    local gem = parent:CreateTexture(nil, layer or "OVERLAY", nil, 7)
    gem:SetTexture(ns.MEDIA .. "starcut\\diamond")
    gem:SetSize(size, size)
    gem:SetPoint("CENTER", back, "CENTER", 0, 0)
    ns:Paint(gem, "SetVertexColor", "@accent", 1)
    return back, gem
end
function ns:PlaceMoveAnchor(m)
    local ov = m and m.overlay
    if not ov then return false end
    local on = ns.MoveAnchorsOn()
    if on and not ov.scAnchor then ov.scAnchor, ov.scAnchorGem = MoveDiamond(ov, 10) end
    local d = ov.scAnchor
    if not d then return false end
    if on then
        d:ClearAllPoints()
        d:SetPoint("CENTER", ov, ns.MoveAnchorPoint(m.frame), 0, 0)
    end
    d:SetShown(on); ov.scAnchorGem:SetShown(on)
    return on
end
function ns:PlaceMoveAnchors()
    local n = 0
    for _, m in ipairs(ns.movables or {}) do if ns:PlaceMoveAnchor(m) then n = n + 1 end end
    local g = ns.grid
    if g then
        local on = ns.MoveAnchorsOn()
        if on and not g.scCentre then g.scCentre, g.scCentreGem = MoveDiamond(g, 14, "ARTWORK"); g.scCentre:SetPoint("CENTER", g, "CENTER", 0, 0) end
        if g.scCentre then g.scCentre:SetShown(on); g.scCentreGem:SetShown(on) end
    end
    return n
end

function ns:RegisterMovable(frame, key, label)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    local home                                           -- where the panel sits when it has never been moved
    do
        local ok, point, _, relPoint, x, y = pcall(frame.GetPoint, frame, 1)
        if ok and type(point) == "string" and type(x) == "number" then home = { point, relPoint or point, x, y } end
    end
    local pos = ns.db.pos[key]
    if ValidPos(pos) then
        frame:ClearAllPoints()
        frame:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
    end
    local scale = ClampScale(ns.db.scale[key])
    if scale then frame:SetScale(scale) end

    local entry = { frame = frame, key = key, label = label or key, home = home, feature = ns.startingModule }
    local ov = CreateFrame("Frame", nil, UIParent, ns.template)
    ov:SetAllPoints(frame)
    ov:SetFrameStrata("DIALOG")
    ov:SetBackdrop(ns.BACKDROP)
    ov:SetBackdropColor(0.75, 0.55, 0.15, 0.45)
    ov:SetBackdropBorderColor(1, 0.82, 0.4, 1)
    ov:EnableMouse(true)
    ov:RegisterForDrag("LeftButton")
    local t = ov:CreateFontString(nil, "OVERLAY")
    ns:Font(t, 12)
    t:SetPoint("CENTER")
    t:SetText(ns:Tr(label or key))                            -- (the panel's name in your language)
    ov:SetScript("OnDragStart", function()
        ns:PushUndo(key, nil, format(ns:Tr("moved %s"), ns:Tr(tostring(label or key))))
        frame:StartMoving()
        if ns.MoveGuidesStart16 then pcall(ns.MoveGuidesStart16, frame) end     -- (16.0: alignment guides, Layout16.lua)
    end)
    ov:SetScript("OnDragStop", function()
        frame:StopMovingOrSizing()
        if ns.MoveGuidesStop16 then pcall(ns.MoveGuidesStop16) end
        -- snap to an 8-unit grid, and to the screen's centre lines when close (hold Shift to place freely)
        local cx, cy = frame:GetCenter()
        local ux, uy = UIParent:GetCenter()
        if not IsShiftKeyDown() and type(cx) == "number" and type(ux) == "number" then
            local fs, us = frame:GetEffectiveScale(), UIParent:GetEffectiveScale()
            local dx, dy = (cx * fs - ux * us) / us, (cy * fs - uy * us) / us       -- offset from centre, in screen units
            local size = ns.MoveGridSize16 and ns.MoveGridSize16() or 8       -- (16.0: the grid's size is a setting)
            local function snap(v)
                if math.abs(v) < 12 then return 0 end
                return math.floor(v / size + 0.5) * size
            end
            local scale = frame:GetScale()
            if type(scale) ~= "number" or scale <= 0 then scale = 1 end
            local sx, sy = snap(dx), snap(dy)
            -- then to the edges of other panels, when one is close (this wins over the grid)
            if ns.db.snapPanels ~= false then
                local w, h = frame:GetWidth(), frame:GetHeight()
                if type(w) == "number" and type(h) == "number" then
                    local hw, hh = w * fs / us / 2, h * fs / us / 2
                    local mine = { ux + sx - hw, ux + sx + hw, uy + sy + hh, uy + sy - hh }
                    local others = {}
                    for _, other in ipairs(ns.movables) do
                        if other.frame ~= frame and not other.ruleHidden then
                            local okS, shown = pcall(other.frame.IsShown, other.frame)
                            local r = okS and shown and ScreenRect(other.frame)
                            if r then others[#others + 1] = r end
                        end
                    end
                    local ax, ay = ns.SnapToPanels(mine, others, 10)
                    sx, sy = sx + ax, sy + ay
                end
            end
            frame:ClearAllPoints()
            frame:SetPoint("CENTER", UIParent, "CENTER", sx / scale, sy / scale)
        end
        local point, _, relPoint, x, y = frame:GetPoint()
        ns.db.pos[key] = { point, relPoint, x, y }
        if entry.onMoved then pcall(entry.onMoved) end      -- (action bars follow their handle)
        pcall(ns.PlaceMoveAnchor, ns, entry)                -- (14.0)
    end)
    ov:SetScript("OnMouseUp", function(self, button)
        if button == "RightButton" then ns:OpenPanelMenu(key) end      -- this panel's own settings
    end)
    ov:Hide()
    entry.overlay = ov
    table.insert(ns.movables, entry)
    return entry
end

-- "BoE" for an item in a bag that binds when equipped and is not bound yet (so it can still be sold
-- or traded). info is what the game says about that bag slot. Anything unknown or hidden: no tag.
function ns:BindTag(info)
    if not ns.db.bagBoE or type(info) ~= "table" then return "" end
    local link, bound = info.hyperlink, info.isBound
    if type(link) ~= "string" or ns:IsSecret(link) or ns:IsSecret(bound) or bound then return "" end
    local ok, bindType = pcall(function() return (select(14, ns:GetItemInfo(link))) end)
    if ok and not ns:IsSecret(bindType) and bindType == 2 then return "BoE" end
    return ""
end

-- Finding a setting --------------------------------------------------------------------------------------------
-- While the options window is being built, every labelled control notes itself here with the tab it
-- is on. ns:SearchOptions then finds settings on any tab by a word from their label (or, for the
-- switches on the Features tab, from their description).
ns.optionIndex = {}
function ns:IndexOption(label, frame, words)
    if not ns.indexingTab or type(label) ~= "string" or #label < 3 then return end
    ns.optionIndex[#ns.optionIndex + 1] = { tab = ns.indexingTab, label = label, frame = frame, words = words, head = ns.indexingHead }
end
function ns:SearchOptions(query, limit)
    local out = {}
    if type(query) ~= "string" then return out end
    query = strlower((query:gsub("^%s+", ""):gsub("%s+$", ""):gsub("%s+", " ")))
    if #query < 2 then return out end
    limit = math.max(0, math.floor(tonumber(limit) or 10))
    if limit==0 then return out end
    if ns.optUI and ns.optUI.IndexHosts then ns.optUI.IndexHosts() end
    local tokens = {}
    for word in query:gmatch("%S+") do tokens[#tokens+1]=word end
    local buckets, best, order = {{},{},{},{},{}}, {}, {}
    local function AllWords(text)
        if #tokens < 2 then return false end
        for _, word in ipairs(tokens) do if not text:find(word, 1, true) then return false end end
        return true
    end
    for _, entry in ipairs(ns.optionIndex) do
        local shown = ns:Tr(entry.label)
        local text = strlower(shown)
        local feature = type(entry.frame) == "table" and rawget(entry.frame, "key")
        local id = type(feature)=="string" and ("key:" .. feature) or (entry.tab .. "|" .. text .. "|" .. tostring(entry.head or ""))
        if not (feature and ns.FeatureHidden and ns:FeatureHidden(feature)) then
            local at = text:find(query, 1, true)
            local rank
            if text == query then rank = 1
            elseif at == 1 then rank = 2
            elseif at then rank = 3
            else
                local english = strlower(entry.label)
                local words = type(entry.words) == "string" and entry.words or ""
                local frameWords = type(entry.frame) == "table" and type(entry.frame.words)=="string" and entry.frame.words or ""
                local combined = text .. " " .. english .. " " .. strlower(words .. " " .. frameWords)
                if english == query then rank=1
                elseif english:find(query,1,true)==1 then rank=2
                elseif english:find(query,1,true) or AllWords(text .. " " .. english) then rank=4
                elseif combined:find(query,1,true) or AllWords(combined) then rank=5 end
            end
            if rank and (not best[id] or rank < best[id].rank) then
                if not best[id] then order[#order+1] = id end
                best[id] = {rank=rank, tab=entry.tab, label=shown, frame=entry.frame, head=entry.head}
            end
        end
    end
    -- Resolve aliases before limiting results: an early description hit must not hide a later exact name.
    for _, id in ipairs(order) do
        local hit = best[id]
        local list = buckets[hit.rank]
        if #list < limit then list[#list+1] = hit end
    end
    for _,list in ipairs(buckets) do
        for _,hit in ipairs(list) do
            if #out>=limit then return out end
            out[#out+1]=hit
        end
    end
    return out
end

-- The clock -------------------------------------------------------------------------------------------------
-- One function for every clock the add-on shows (info bar, minimap): 24-hour or 12-hour, and your
-- computer's time or the game server's.
function ns.FormatClock(hour, minute, twelve)
    hour, minute = math.floor(tonumber(hour) or 0) % 24, math.floor(tonumber(minute) or 0) % 60
    if not twelve then return format("%02d:%02d", hour, minute) end
    local h = hour % 12
    return format("%d:%02d%s", h == 0 and 12 or h, minute, hour >= 12 and "pm" or "am")
end
function ns:ClockText()
    local hour, minute
    if ns.db.clockServer and type(GetGameTime) == "function" then
        local ok, h, m = pcall(GetGameTime)
        if ok and type(h) == "number" and type(m) == "number" then hour, minute = h, m end
    end
    if not hour then
        local now = date("*t")
        hour, minute = now.hour, now.min
    end
    return ns.FormatClock(hour, minute, ns.db.clock12)
end

-- Safe mode ---------------------------------------------------------------------------------------------------
-- A way back for someone whose screen has gone wrong: the interface reloads with every feature left
-- unstarted. The choice is kept until it is undone, so it survives further reloads and relogging.
function ns:SetSafeMode(on)
    if not ns.root then return false end
    on = on and true or false
    if (ns.root.safeMode and true or false) == on then return false end
    ns.root.safeMode = on or nil
    return true
end
function ns:ShowSafeBanner()
    if ns.safeBanner then ns.safeBanner:Show(); return ns.safeBanner end
    local f = CreateFrame("Frame", "FantasyGlassUISafeMode", UIParent, ns.template)
    f:SetSize(560, 74)
    f:SetPoint("TOP", UIParent, "TOP", 0, -90)
    f:SetFrameStrata("DIALOG")
    f:SetBackdrop(ns.BACKDROP)
    ns:Paint(f, "SetBackdropColor", "@bg", 1)
    ns:Paint(f, "SetBackdropBorderColor", "@accent", 1)
    local title = ns:NewText(f, 14, "LEFT", true)
    title:SetPoint("TOPLEFT", 14, -10)
    title:SetText("Fantasy Glass UI: " .. ns:Tr("safe mode"))
    ns:Paint(title, "SetTextColor", "@accent")
    local body = f:CreateFontString(nil, "OVERLAY")
    ns:Font(body, 11)
    body:SetPoint("TOPLEFT", 14, -32)
    body:SetWidth(330)
    body:SetJustifyH("LEFT")
    body:SetWordWrap(true)
    body:SetText(ns:Tr("Every feature is off. Switch off whatever was causing trouble in the options, then leave safe mode."))
    ns:Paint(body, "SetTextColor", "text")
    local leave = ns:CreateButton(f, "Leave safe mode", 130, 24)
    ns:ReloadButton(leave, function() ns:SetSafeMode(false) end)      -- (already off: reloading still finishes it)
    leave:SetPoint("BOTTOMRIGHT", -12, 12)
    ns:ButtonTip(leave, "Turn your features back on and reload.")
    local options = ns:CreateButton(f, "Options", 70, 24, function() ns:ToggleConfig() end)
    options:SetPoint("RIGHT", leave, "LEFT", -6, 0)
    ns.safeBanner = f
    return f
end

-- A scrolling area ------------------------------------------------------------------------------------------
-- For a page or a picker that holds more than fits. Returns the area (place it like any frame) and
-- the sheet inside it (build on it exactly as on a page). Roll the mouse wheel to scroll; a thin
-- bar at the right shows where you are, and is there only when there is something to scroll to.
--   area:SetContentHeight(h)   how tall the sheet's contents are
--   area:ScrollTo(y)           put that distance from the top of the sheet at the top of the area
--   area:ScrollToShow(top, h)  scroll just far enough that a piece at `top`, `h` tall, is in view
function ns:ScrollArea(parent, width, height)
    local area = CreateFrame("ScrollFrame", nil, parent)
    if width and height then area:SetSize(width, height) end
    local sheet = CreateFrame("Frame", nil, area)
    sheet:SetSize(width or 100, height or 100)
    area:SetScrollChild(sheet)

    local track = parent:CreateTexture(nil, "ARTWORK")
    track:SetTexture(ns.FLAT)
    track:SetWidth(3)
    track:SetPoint("TOPLEFT", area, "TOPRIGHT", 5, 0)
    track:SetPoint("BOTTOMLEFT", area, "BOTTOMRIGHT", 5, 0)
    ns:Paint(track, "SetVertexColor", "trough", 0.9)
    local thumb = parent:CreateTexture(nil, "OVERLAY")
    thumb:SetTexture(ns.FLAT)
    thumb:SetWidth(3)
    ns:Paint(thumb, "SetVertexColor", "@accent", 0.9)
    if ns.StarcutThumb then ns:StarcutThumb(thumb, parent) end          -- (14.0, Starcut: a gem on the thumb)
    local shade = ns.ChromeScrollShadow and ns.ChromeScrollShadow(area)   -- (14.0) shadows where there is more (WindowChrome.lua)

    local offset, content = 0, 0
    local band                                                -- { top, height }: only this slice of the sheet is reachable
    local function View()
        local h = ns.SafeHeight(area)                       -- (14.5)
        return (type(h) == "number" and h > 0) and h or (height or 100)
    end
    local function Apply()
        local view = View()
        local least = band and band.top or 0
        local total = band and (band.top + band.height) or content
        local most = math.max(least, total - view)
        offset = math.max(least, math.min(most, offset))
        area:SetVerticalScroll(offset)
        if most <= least then
            track:Hide(); thumb:Hide()
        else
            local size = math.max(16, view * view / math.max(1, total - least))
            thumb:SetHeight(size)
            thumb:ClearAllPoints()
            thumb:SetPoint("TOPLEFT", area, "TOPRIGHT", 5, -((offset - least) / (most - least)) * (view - size))
            track:Show(); thumb:Show()
        end
        area.offset, area.most, area.least = offset, most, least
        if shade then pcall(shade, offset, least, most) end
        if area.OnViewportChanged then area.OnViewportChanged() end
    end
    area:EnableMouseWheel(true)
    area:SetScript("OnMouseWheel", function(_, delta) offset = offset - (tonumber(delta) or 0) * 42; Apply() end)
    area:HookScript("OnShow", Apply)
    area:HookScript("OnSizeChanged", function(_, w)
        if type(w) == "number" and w > 0 then sheet:SetWidth(w) end
        Apply()
    end)
    function area:SetContentHeight(h)
        content = tonumber(h) or 0
        sheet:SetHeight(math.max(1, content))
        Apply()
    end
    function area:ScrollTo(y) offset = tonumber(y) or 0; Apply() end
    function area:ScrollToShow(top, h)
        local view = View()
        top, h = tonumber(top) or 0, tonumber(h) or 0
        if top < offset then offset = top elseif top + h > offset + view then offset = top + h - view end
        Apply()
    end
    function area:Scroll(delta) offset = offset + (tonumber(delta) or 0); Apply() end
    -- Show one slice of the sheet and nothing else: from `top` down, `height` tall (nil, nil: all of it).
    -- Make the area itself no taller than the slice, or what follows the slice shows under it.
    function area:SetBand(top, h)
        if top == nil then band = nil else band = { top = math.max(0, tonumber(top) or 0), height = math.max(1, tonumber(h) or 1) } end
        offset = band and band.top or 0
        area.band = band
        Apply()
    end
    sheet.area = area
    Apply()
    return area, sheet
end

-- Moving one of the game's own frames ---------------------------------------------------------------------
-- Action bars, the buff frame and the like belong to the game, and the game places them. Such a frame
-- is "adopted": it gets a handle of ours that simply sits on top of it. Nothing changes until the
-- handle is dragged in move mode. From then on the frame is pinned to its handle, and put back there
-- whenever the game places it again. "Reset" in the handle's right-click menu hands it back to the
-- game. These frames often can't be re-placed during combat, so a change the game makes mid-fight
-- is corrected as the fight ends.
--   note    shown in the handle's menu in place of a scale slider (these are sized elsewhere)
--   corner  true: pin the frame by the corner the game anchors it with, so a frame that grows and
--           shrinks (buffs coming and going) keeps that corner still. Otherwise it is pinned by its centre.
ns.adopted = {}
-- Holding a protected frame where you put it, through a fight.
--
-- The game re-lays its action bars whenever one of them changes: a stance or aura bar appearing, a pet
-- bar, a vehicle. Out of combat the add-on simply puts an adopted bar back. In combat it cannot: an
-- add-on may not move an action bar during a fight, so the bar sat in the game's default place until
-- the fight ended.
--
-- What can be done is to set, beforehand, the frame's "keep on screen" rule. Every frame has one, with
-- a margin on each side. With the margins chosen so that the kept-on-screen box is exactly the size
-- of the screen when the frame is in its assigned spot, that spot is the only place the game's own
-- layout engine will let the frame be - whoever tries to move it, and whenever.
function ns.PinInsets(left, right, top, bottom, screenW, screenH)
    return -left, screenW - right, screenH - top, -bottom
end
local function AdoptUnpin(info)
    if not info.pinned or InCombatLockdown() then return false end
    local frame, was = info.bar, info.clampWas or { clamped = false, 0, 0, 0, 0 }
    pcall(frame.SetClampRectInsets, frame, was[1] or 0, was[2] or 0, was[3] or 0, was[4] or 0)
    pcall(frame.SetClampedToScreen, frame, was.clamped and true or false)
    info.pinned, info.pinRect = nil, nil
    return true
end
local function AdoptPin(info)
    local frame = info.bar
    if InCombatLockdown() or ns.moving or not info.attached then return false end
    if not (frame.SetClampedToScreen and frame.SetClampRectInsets and frame.IsProtected and frame.GetLeft) then return false end
    local okP, protected = pcall(frame.IsProtected, frame)
    if not (okP and protected) then return false end          -- (anything else is put back the moment the game moves it)
    local function num(fn, obj)
        local ok, v = pcall(fn, obj)
        if ok and type(v) == "number" and not ns:IsSecret(v) then return v end
    end
    local left, right, top, bottom = num(frame.GetLeft, frame), num(frame.GetRight, frame), num(frame.GetTop, frame), num(frame.GetBottom, frame)
    local scale, ui = num(frame.GetEffectiveScale, frame), num(UIParent.GetEffectiveScale, UIParent)
    local w, h = num(UIParent.GetWidth, UIParent), num(UIParent.GetHeight, UIParent)
    if not (left and right and top and bottom and scale and ui and w and h) or scale <= 0 then return false end
    if not info.clampWas then                                -- how the game had it, for "Reset"
        local was = { clamped = false, 0, 0, 0, 0 }
        local okC, clamped = pcall(frame.IsClampedToScreen, frame)
        was.clamped = okC and clamped == true
        if frame.GetClampRectInsets then
            local ok, a, b, c, d = pcall(frame.GetClampRectInsets, frame)
            if ok and type(a) == "number" and type(b) == "number" and type(c) == "number" and type(d) == "number" then was[1], was[2], was[3], was[4] = a, b, c, d end
        end
        info.clampWas = was
    end
    local l, r, t, b = ns.PinInsets(left, right, top, bottom, w * ui / scale, h * ui / scale)
    if not (pcall(frame.SetClampRectInsets, frame, l, r, t, b) and pcall(frame.SetClampedToScreen, frame, true)) then return false end
    info.pinned = true
    info.pinRect = { left, bottom }
    return true
end
-- Did a pinned frame stay put? (Looked at a moment after the game has tried to move it in a fight.)
local function AdoptCheckPin(info)
    if not info.pinned or not info.pinRect then return end
    local frame = info.bar
    local okL, left = pcall(frame.GetLeft, frame)
    local okB, bottom = pcall(frame.GetBottom, frame)
    if not (okL and okB and type(left) == "number" and type(bottom) == "number") or ns:IsSecret(left) or ns:IsSecret(bottom) then return end
    if math.abs(left - info.pinRect[1]) > 2 or math.abs(bottom - info.pinRect[2]) > 2 then
        info.pinSlipped = (info.pinSlipped or 0) + 1
    else
        info.pinHeld = (info.pinHeld or 0) + 1
    end
end
-- For the self-check: each frame moved off its default place, and how it fared in fights.
function ns:AdoptedReport()
    local out = {}
    for _, info in ipairs(ns.adopted) do
        if info.attached then
            local line = info.key .. ": " .. (info.pinned and "held in place through fights" or "put back after a fight (not a frame the game locks, or it could not be measured)")
            if info.movedInCombat then
                line = line .. format("; the game moved it %d times during fights", info.movedInCombat)
                if info.pinned or info.pinHeld or info.pinSlipped then
                    line = line .. format(" - it stayed put %d times, slipped %d times", info.pinHeld or 0, info.pinSlipped or 0)
                end
            end
            out[#out + 1] = line
        end
    end
    return out
end
-- The game's Edit Mode frames (its bars, buff rows and others) have their own SetPoint and
-- ClearAllPoints, written in Lua, that note things about the frame as they move it. Called from an
-- add-on, those notes are left "touched by an add-on", and in a fight the game's own layout, reading
-- them, is refused when it moves or shows those frames ("Interface action failed"). Such frames also
-- keep the plain versions as SetPointBase and ClearAllPointsBase: the add-on moves them with those.
local function Raw(frame, name)
    local f = frame[name .. "Base"]
    if type(f) == "function" then return f end
    return frame[name]
end
ns.RawFrameCall = Raw
local function AdoptAttach(info)
    if not ns.db.pos[info.key] then return end
    if InCombatLockdown() then info.pending = true; return end
    info.pending = nil
    AdoptUnpin(info)                                         -- (measured and pinned afresh below)
    local frame, holder = info.bar, info.holder
    if not info.original then                                -- remember where the game had it, for "Reset"
        info.original = {}
        local count = frame.GetNumPoints and frame:GetNumPoints() or 0
        for i = 1, (type(count) == "number" and count or 0) do info.original[i] = { frame:GetPoint(i) } end
    end
    if not info.attached then                                -- first time: the handle stops following the frame
        local pos = ns.db.pos[info.key]
        holder:ClearAllPoints()
        holder:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
    end
    local w, h, scale = frame:GetWidth(), frame:GetHeight(), frame:GetScale()
    if type(w) == "number" and type(h) == "number" and w > 0 and h > 0 then
        if type(scale) ~= "number" or scale <= 0 then scale = 1 end
        holder:SetSize(w * scale, h * scale)
    end
    local pin = "CENTER"
    if info.corner and info.original[1] and type(info.original[1][1]) == "string" then pin = info.original[1][1] end
    info.busy = true
    Raw(frame, "ClearAllPoints")(frame)
    Raw(frame, "SetPoint")(frame, pin, holder, pin, 0, 0)
    info.busy = nil
    info.attached = true
    AdoptPin(info)
end
local function AdoptRelease(info)
    if not info.attached then return end
    if InCombatLockdown() then info.releasePending = true; return end
    AdoptUnpin(info)
    info.attached, info.releasePending = nil, nil
    local frame, holder = info.bar, info.holder
    info.busy = true
    Raw(frame, "ClearAllPoints")(frame)
    for _, p in ipairs(info.original or {}) do pcall(Raw(frame, "SetPoint"), frame, p[1], p[2], p[3], p[4], p[5]) end
    info.busy = nil
    holder:ClearAllPoints()
    holder:SetAllPoints(frame)                               -- the handle follows the frame again
end
local adoptWatcher
function ns:AdoptGameFrame(frame, key, label, note, corner)
    if type(frame) ~= "table" or not frame.SetPoint or not frame.GetCenter or not ns:Usable(frame) then return nil end
    for _, known in ipairs(ns.adopted) do if known.key == key then return known, known.entry end end
    local holder = CreateFrame("Frame", "FantasyGlassUIHandle_" .. key, UIParent)
    holder:SetSize(200, 40)
    holder:SetAllPoints(frame)
    local saved = ns.db.pos[key]
    local entry = ns:RegisterMovable(holder, key, label)
    if not saved then                                        -- registering must not pull the handle off an unmoved frame
        holder:ClearAllPoints()
        holder:SetAllPoints(frame)
    end
    local info = { key = key, bar = frame, holder = holder, entry = entry, corner = corner and true or false }
    entry.adopted = true                                     -- (its handle is ours, the frame is the game's)
    entry.noScale = note or "This belongs to the game, which sets its size."
    entry.onMoved = function() AdoptAttach(info) end
    entry.onReset = function() AdoptRelease(info) end
    if hooksecurefunc then
        pcall(hooksecurefunc, frame, "SetPoint", function()
            if not info.attached or info.busy then return end
            if InCombatLockdown() then
                info.pending = true
                info.movedInCombat = (info.movedInCombat or 0) + 1
                ns:After(0.3, function() pcall(AdoptCheckPin, info) end)
            else
                ns:After(0.05, function() AdoptAttach(info) end)
            end
        end)
    end
    ns.adopted[#ns.adopted + 1] = info
    info.Pin, info.Unpin = function() return AdoptPin(info) end, function() return AdoptUnpin(info) end
    if not adoptWatcher then
        adoptWatcher = CreateFrame("Frame")
        for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "EDIT_MODE_LAYOUTS_UPDATED", "UI_SCALE_CHANGED", "DISPLAY_SIZE_CHANGED" }) do
            pcall(adoptWatcher.RegisterEvent, adoptWatcher, e)
        end
        adoptWatcher:SetScript("OnEvent", ns:Guard("Skin events", function(_, event)
            ns:After(event == "PLAYER_REGEN_ENABLED" and 0.1 or 1, function()
                for _, known in ipairs(ns.adopted) do
                    if known.releasePending then pcall(AdoptRelease, known)
                    elseif ns.db.pos[known.key] and (event ~= "PLAYER_REGEN_ENABLED" or known.pending) then pcall(AdoptAttach, known) end
                end
            end)
        end))
    end
    if saved then ns:After(1, function() pcall(AdoptAttach, info) end) end      -- a place saved earlier: take it up
    return info, entry
end

-- Panel settings (right-click a panel in move mode) ---------------------------------------------------
-- Scale, fine nudging, centring, back to where it started, and switching its feature off: the things
-- you want while arranging, without going back to the options window.
local PANEL_FEATURE = {                                  -- which feature switch a panel belongs to
    minimap = "minimap", infobar = "infobar", tracker = "questTracker", roleHUD = "roleHUD", raid = "raidFrames",
    playerCast = "playerCast", swing = "swingTimer", alerts = "buffAlerts", totems = "totems",
    imbue = "imbueReminder", aggro = "aggroWarn", Buffs = "auraBars", Debuffs = "auraBars", xpBar = "xpBar",
    raidTools = "raidTools", lootRoll = "lootRoll", bags = "bagWindow", bank = "bankWindow", menu = "actionBars",
    meter = "damageMeter", combatAlert = "combatAlert", consumables = "consumeBar", cooldownPulse = "cooldownPulse", missingBuffs = "buffMissing", questGuide = "questGuide", lossOfControl = "locAlert", bossTimer = "bossTimer",
    openAll = "openAll", travel = "travelBar", flight = "flightTimer", talkingHead = "talkingHeadMove", buttonBag = "buttonBag", toasts = "toasts", brokers = "infobarPlugins", mirror = "mirrorBars",
    gameBuffs = "auraBars", gameDebuffs = "auraBars", combatTimer = "combatTimer",
}
local function PanelGroup(key)                           -- the four party frames are sized and switched as one
    if key:find("^ufParty") then return { "ufParty1", "ufParty2", "ufParty3", "ufParty4" }, "ufParty" end
    if key:find("^ufBoss") then return { "ufBoss1", "ufBoss2", "ufBoss3", "ufBoss4", "ufBoss5" }, "ufBoss" end
    if key:find("^ufArena") then return { "ufArena1", "ufArena2", "ufArena3", "ufArena4", "ufArena5" }, "ufArena" end
    return { key }, PANEL_FEATURE[key] or (key:find("^uf") and "unitFrames") or (key:find("^bar_") and "actionBars") or nil
end
FindMovable = function(key)
    for _, m in ipairs(ns.movables) do if m.key == key then return m end end
end
function ns:FindMovable(key) return FindMovable(key) end

-- The actions, usable without the menu (and by tests).
function ns:NudgePanel(key, dx, dy)
    local m = FindMovable(key)
    if not m or InCombatLockdown() then return false end
    local point, _, relPoint, x, y = ns.SafePoint(m.frame, 1)   -- (14.5)
    if type(point) ~= "string" or type(x) ~= "number" then return false end
    ns:PushUndo(key, "nudge", format(ns:Tr("nudged %s"), ns:Tr(tostring(m.label))))
    m.frame:ClearAllPoints()
    m.frame:SetPoint(point, UIParent, relPoint or point, x + dx, y + dy)
    ns.db.pos[key] = { point, relPoint or point, x + dx, y + dy }
    if m.onMoved then pcall(m.onMoved) end
    return true
end
function ns:CenterPanel(key)                             -- centered left to right, keeping its height on screen
    local m = FindMovable(key)
    if not m or InCombatLockdown() then return false end
    local _, cy = m.frame:GetCenter()
    local _, uy = UIParent:GetCenter()
    if type(cy) ~= "number" or type(uy) ~= "number" then return false end
    local fs, us = m.frame:GetEffectiveScale(), UIParent:GetEffectiveScale()
    local scale = m.frame:GetScale()
    if type(scale) ~= "number" or scale <= 0 then scale = 1 end
    local y = ((cy * fs - uy * us) / us) / scale
    ns:PushUndo(key, nil, format(ns:Tr("centered %s"), ns:Tr(tostring(m.label))))
    m.frame:ClearAllPoints()
    m.frame:SetPoint("CENTER", UIParent, "CENTER", 0, y)
    ns.db.pos[key] = { "CENTER", "CENTER", 0, y }
    if m.onMoved then pcall(m.onMoved) end
    return true
end
function ns:ResetPanel(key)                              -- back to where it sits by default, at normal size
    local m = FindMovable(key)
    if not m or InCombatLockdown() then return false end
    ns:PushUndo(key, nil, format(ns:Tr("reset %s"), ns:Tr(tostring(m.label))))
    ns.db.pos[key], ns.db.scale[key] = nil, nil
    if type(ns.db.panelShow) == "table" then ns.db.panelShow[key] = nil end      -- and back to showing always
    m.frame:SetScale(1)
    if m.onReset then
        pcall(m.onReset)                                     -- it knows how to go home itself
    elseif m.home then
        m.frame:ClearAllPoints()
        m.frame:SetPoint(m.home[1], UIParent, m.home[2], m.home[3], m.home[4])
    end
    return true
end

-- When a panel shows ---------------------------------------------------------------------------------------
-- Each panel can be set to show always (as it comes), only in combat, only out of combat, or only
-- while you have a target. The choice is in the panel's right-click menu in move mode.
--   * Where the game allows it the panel is really hidden, so it takes no clicks.
--   * A panel the game protects (the unit frames) cannot be hidden by an add-on during combat, so it
--     is made see-through instead. It is still there: clicking where it was still works.
--   * While you are moving panels, or previewing, everything shows.
-- A panel whose own feature has nothing to display stays as empty as it was; this only ever takes
-- away, never forces something onto the screen.
ns.showRules = { "ALWAYS", "COMBAT", "NOCOMBAT", "TARGET" }
ns.showRuleNames = { ALWAYS = "Show: always", COMBAT = "Show: only in combat", NOCOMBAT = "Show: only out of combat", TARGET = "Show: only with a target" }
function ns:PanelShowRule(key)
    local rule = type(ns.db.panelShow) == "table" and ns.db.panelShow[key]
    return ns.showRuleNames[rule] and rule or "ALWAYS"
end
function ns:SetPanelShow(keys, rule)
    if type(ns.db.panelShow) ~= "table" then ns.db.panelShow = {} end
    if not ns.showRuleNames[rule] then rule = "ALWAYS" end
    for _, key in ipairs(type(keys) == "table" and keys or { keys }) do
        ns.db.panelShow[key] = (rule ~= "ALWAYS") and rule or nil
    end
    ns:PanelShowTick()
end
local function RuleWants(rule, combat, target)
    if rule == "COMBAT" then return combat end
    if rule == "NOCOMBAT" then return not combat end
    if rule == "TARGET" then return target end
    return true
end
ns.RuleWants = RuleWants
function ns:PanelShowTick()
    local rules = ns.db and ns.db.panelShow
    if type(rules) ~= "table" then rules = {} end
    if ns.PanelRulesNow16 then rules = ns.PanelRulesNow16(rules) end      -- (16.0) and a clean screen in fights (combatClean16, Combat16C.lua)
    if not next(rules) and not ns.panelRulesApplied then return end
    ns.panelRulesApplied = next(rules) ~= nil
    local arranging = ns.moving or ns.previewing
    local combat, target = false, false
    if not arranging and next(rules) then
        combat = InCombatLockdown() and true or false
        if not combat and UnitAffectingCombat then
            local ok, v = pcall(UnitAffectingCombat, "player")
            combat = ok and ns.Is(v, true)
        end
        local ok, v = pcall(UnitExists, "target")
        target = ok and (v == true or ns:IsSecret(v))        -- (if the game will not say, assume there is one)
    end
    for _, m in ipairs(ns.movables) do
        if not m.adopted then
            local rule = rules[m.key]
            local want = arranging or not rule or RuleWants(rule, combat, target)
            local f = m.frame
            if want then
                if m.ruleHidden == "hide" then
                    if not ns:Locked(f) then f:Show(); m.ruleHidden = nil else ns.panelRulesApplied = true end      -- (locked for this fight: as soon as it ends)
                elseif m.ruleHidden == "alpha" then
                    f:SetAlpha(1)
                    m.ruleHidden = nil
                end
            elseif not m.ruleHidden then
                local ok, protected = pcall(f.IsProtected, f)
                if ok and protected then
                    f:SetAlpha(0); m.ruleHidden = "alpha"
                else
                    f:Hide(); m.ruleHidden = "hide"
                end
            elseif m.ruleHidden == "alpha" then
                f:SetAlpha(0)                                -- (its own feature may have raised it again)
            else
                local ok, shown = pcall(f.IsShown, f)
                if ok and shown and not ns:Locked(f) then f:Hide() end      -- (likewise)
            end
        end
    end
end
ns:Every(0.2, "When panels show", function() ns:PanelShowTick() end)

local panelMenu
function ns:OpenPanelMenu(key)
    local m = FindMovable(key)
    if not m then return end
    local keys, feature = PanelGroup(key)
    if not panelMenu then
        local f = CreateFrame("Frame", "FantasyGlassUIPanelMenu", UIParent, ns.template)
        f:SetSize(236, 234)
        f:SetFrameStrata("FULLSCREEN_DIALOG")
        f:SetBackdrop(ns.BACKDROP)
        ns:Paint(f, "SetBackdropColor", "window", 0.98)
        ns:Paint(f, "SetBackdropBorderColor", "@accent", 1)
        ns:Dress(f, true)
        f:EnableMouse(true)
        f:SetClampedToScreen(true)
        ns.GameInsert(UISpecialFrames, "UISpecialFrames", "FantasyGlassUIPanelMenu")
        f.title = ns:NewText(f, 13, "LEFT", true)
        f.title:SetPoint("TOPLEFT", 12, -10)
        local close = ns:CreateButton(f, "X", 20, 20, function() f:Hide() end)
        close:SetPoint("TOPRIGHT", -6, -6)
        f.scale = ns:CreateSlider(f, "Scale", 0.6, 1.6, 0.05, 1, "%.2f", function(v)
            if f.keys then ns:SetPanelScale(f.keys, v) end
        end, 210)
        f.scale:SetPoint("TOPLEFT", 12, -36)
        local hint = ns:NewText(f, 10, "LEFT")
        hint:SetPoint("TOPLEFT", 12, -80)
        hint:SetText(ns:Tr("Nudge"))
        ns:Paint(hint, "SetTextColor", "faint")
        local prevArrow
        for _, d in ipairs({ { "<", -1, 0 }, { "^", 0, 1 }, { "v", 0, -1 }, { ">", 1, 0 } }) do
            local b = ns:CreateButton(f, d[1], 30, 22, function()
                local step = IsShiftKeyDown() and 10 or 1
                for _, k in ipairs(f.keys or {}) do ns:NudgePanel(k, d[2] * step, d[3] * step) end
            end)
            if prevArrow then b:SetPoint("LEFT", prevArrow, "RIGHT", 4, 0)
            else b:SetPoint("LEFT", hint, "RIGHT", 10, 0) end   -- (after the word, however long it is in your language)
            prevArrow = b
        end
        local center = ns:CreateButton(f, "Center", 102, 22, function()
            for _, k in ipairs(f.keys or {}) do ns:CenterPanel(k) end
        end)
        center:SetPoint("TOPLEFT", 12, -108)
        local reset = ns:CreateButton(f, "Reset", 102, 22, function()
            for _, k in ipairs(f.keys or {}) do ns:ResetPanel(k) end
            f.scale:SetValue(1)
        end)
        reset:SetPoint("LEFT", center, "RIGHT", 6, 0)
        ns:ButtonTip(center, "Center this panel left to right, keeping its height.")
        ns:ButtonTip(reset, "Put this panel back where it started, at its first size. /fgui undo puts it back again.")
        f.show = ns:CreateButton(f, "", 210, 22, function()  -- each click moves on to the next choice
            if not f.keys then return end
            local now, nextRule = ns:PanelShowRule(f.keys[1]), ns.showRules[1]
            for i, rule in ipairs(ns.showRules) do if rule == now then nextRule = ns.showRules[i % #ns.showRules + 1] end end
            ns:SetPanelShow(f.keys, nextRule)
            f.Refresh()
        end)
        f.show:HookScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(ns:Tr("When this panel shows"))
            GameTooltip:AddLine(ns:Tr("Click to change: always, only in combat, only out of combat, or only while you have a target. While you are moving panels everything shows, so the change is seen once you leave move mode."), 1, 1, 1, true)
            GameTooltip:Show()
        end)
        f.show:HookScript("OnLeave", function() GameTooltip:Hide() end)
        f.off = ns:CreateButton(f, "", 210, 22, function(self)
            if not f.feature then return end
            ns.db[f.feature] = not ns.db[f.feature]
            f.Refresh()
            f.note:SetText(ns:Tr("Takes effect after a /reload."))
        end)
        f.note = ns:NewText(f, 10, "LEFT")
        f.note:SetWidth(212)
        f.note:SetWordWrap(true)                             -- a sentence, not a label: it may take two lines
        if f.note.SetJustifyV then f.note:SetJustifyV("TOP") end
        ns:Paint(f.note, "SetTextColor", "faint")
        f.fade = ns:CreateCheckbox(f, "Fade when not in use", false, function(v)
            if f.fadeKey and ns.SetBarFade then ns:SetBarFade(f.fadeKey, v) end
        end)
        f.fade:SetWidth(212)
        f.fade:SetPoint("TOPLEFT", 12, -40)
        f.fade:HookScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:SetText(ns:Tr("Fade when not in use"))
            GameTooltip:AddLine(ns:Tr("Out of combat this bar is invisible until you point at it. It returns in combat, and while you drag a spell or item."), 1, 1, 1, true)
            GameTooltip:Show()
        end)
        f.fade:HookScript("OnLeave", function() GameTooltip:Hide() end)
        function f.Refresh()
            -- the lower rows close up when one of them is not offered for this panel
            local y = -138
            if f.canShowRule then
                f.show.text:SetText(ns:Tr(ns.showRuleNames[ns:PanelShowRule(f.keys[1])]))
                f.show:ClearAllPoints(); f.show:SetPoint("TOPLEFT", 12, y); f.show:Show()
                y = y - 28
            else
                f.show:Hide()
            end
            f.off:ClearAllPoints(); f.off:SetPoint("TOPLEFT", 12, y)
            if f.feature then y = y - 28 end
            f.note:ClearAllPoints(); f.note:SetPoint("TOPLEFT", 12, y - 2)
            f:SetHeight(-y + 40)
            if f.fadeKey then
                f.fade:SetChecked(ns.db.barFade and ns.db.barFade[f.fadeKey] and true or false)
                f.fade:Show()
            else
                f.fade:Hide()
            end
            if f.feature then
                f.off.text:SetText(ns:Tr(ns.db[f.feature] and "Turn this feature off" or "Turn this feature back on"))
                f.off:Show()
            else
                f.off:Hide()
            end
        end
        panelMenu = f
    end
    local f = panelMenu
    f.keys, f.feature, f.fadeKey = keys, feature, m.fadeKey
    function ns:RefreshPanelMenu() if f:IsShown() and f.Refresh then pcall(f.Refresh) end end
    f.canShowRule = not m.adopted                            -- (the game's own frames come and go by the game's rules)
    f.title:SetText(ns:Tr(m.label))
    if m.noScale then                                        -- sized elsewhere (action bars: the Layout tab)
        f.scale:Hide()
        f.note:SetText(ns:Tr(m.noScale))
    else
        f.scale:Show()
        f.scale:SetValue(ClampScale(ns.db.scale[key]) or 1)
        f.note:SetText(ns:Tr("Shift-click a nudge arrow to move ten at a time."))
    end
    f.Refresh()
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", m.overlay, "TOPRIGHT", 8, 0)
    f:Show()
end

function ns:ToggleMove(quiet)
    if not ns.moving and InCombatLockdown() then
        if not quiet then ns:Print("Panels can't be moved in combat.") end
        return
    end
    ns.moving = not ns.moving
    if not ns.moving and ns.NoteSettingChanges then ns:After(0.5, function() pcall(ns.NoteSettingChanges, ns) end) end     -- (Safety.lua)
    -- frames held in place for fights are let go while you arrange things, and held again afterwards
    for _, info in ipairs(ns.adopted) do
        if ns.moving then pcall(info.Unpin)
        elseif info.attached then
            if InCombatLockdown() then info.pending = true else pcall(info.Pin) end
        end
    end
    for _, m in ipairs(ns.movables) do
        if ns.moving then m.overlay:Show() else m.overlay:Hide() end
    end
    -- alignment grid with the two centre lines picked out
    local gridStep = ns.MoveGridLines16 and ns.MoveGridLines16() or 64      -- (16.0: lines as far apart as the grid's size asks)
    if ns.moving and ns.grid and rawget(ns.grid, "suiStep") ~= gridStep then ns.grid:Hide(); ns.grid = nil end
    if ns.moving and not ns.grid then
        local g = CreateFrame("Frame", nil, UIParent)
        g:SetAllPoints(UIParent)
        g:SetFrameStrata("BACKGROUND")
        local a = ns.theme.accent
        local w, h = UIParent:GetWidth(), UIParent:GetHeight()
        w, h = type(w) == "number" and w or 1920, type(h) == "number" and h or 1080
        local function line(vertical, offset, centre)
            local t = g:CreateTexture(nil, "BACKGROUND")
            t:SetTexture(ns.FLAT)
            if centre then ns:Paint(t, "SetVertexColor", "@accent", 0.75) else t:SetVertexColor(1, 1, 1, 0.10) end
            if vertical then
                t:SetWidth(centre and 2 or 1)
                t:SetPoint("TOP", g, "TOP", offset, 0)
                t:SetPoint("BOTTOM", g, "BOTTOM", offset, 0)
            else
                t:SetHeight(centre and 2 or 1)
                t:SetPoint("LEFT", g, "LEFT", 0, offset)
                t:SetPoint("RIGHT", g, "RIGHT", 0, offset)
            end
        end
        for x = gridStep, w / 2, gridStep do line(true, x); line(true, -x) end
        for y = gridStep, h / 2, gridStep do line(false, y); line(false, -y) end
        line(true, 0, true); line(false, 0, true)
        g.suiStep = gridStep
        ns.grid = g
    end
    if ns.grid then
        if ns.moving then ns.grid:Show() else ns.grid:Hide() end
    end
    if ns.moving then pcall(ns.PlaceMoveAnchors, ns) end   -- (14.0: the anchors as diamonds, under Starcut)
    if not ns.moving and panelMenu then panelMenu:Hide() end
    -- a small bar at the top while panels are being moved: Undo, and a way out
    if ns.moving and not ns.moveBar then
        local bar = CreateFrame("Frame", "FantasyGlassUIMoveBar", UIParent, ns.template)
        bar:SetSize(430, 40)
        bar:SetPoint("TOP", UIParent, "TOP", 0, -40)
        bar:SetFrameStrata("FULLSCREEN_DIALOG")
        bar:SetBackdrop(ns.BACKDROP)
        ns:Paint(bar, "SetBackdropColor", "@bg", 0.95)
        ns:Paint(bar, "SetBackdropBorderColor", "@accent", 1)
        local label = ns:NewText(bar, 12, "LEFT")
        label:SetPoint("LEFT", 12, 0)
        label:SetText(ns:Tr("Moving panels"))
        ns:Paint(label, "SetTextColor", "@accent")
        bar.done = ns:CreateButton(bar, "Done", 70, 24, function() if ns.moving then ns:ToggleMove() end end)
        bar.done:SetPoint("RIGHT", -8, 0)
        bar.undo = ns:CreateButton(bar, "Undo", 150, 24, function() ns:Undo() end)
        bar.undo:SetPoint("RIGHT", bar.done, "LEFT", -6, 0)
        bar.undo:HookScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
            GameTooltip:SetText(ns:Tr("Undo the last change"))
            GameTooltip:AddLine(ns:Tr("Puts back the last move, nudge, resize or reset. Ctrl+Z does the same while you are moving panels."), 1, 1, 1, true)
            GameTooltip:Show()
        end)
        bar.undo:HookScript("OnLeave", function() GameTooltip:Hide() end)
        -- Ctrl+Z
        if bar.EnableKeyboard and bar.SetPropagateKeyboardInput then
            bar:EnableKeyboard(true)
            pcall(bar.SetPropagateKeyboardInput, bar, true)       -- every other key goes on to the game as usual
            bar:SetScript("OnKeyDown", function(_, key)
                if key == "Z" and IsControlKeyDown and IsControlKeyDown() then ns:Undo() end
            end)
        end
        ns.moveBar = bar
    end
    function ns:RefreshMoveBar()
        local bar = ns.moveBar
        if not bar then return end
        local n = #ns.undoStack
        bar.undo.text:SetText(n > 0 and (ns:Tr("Undo") .. "  (" .. n .. ")") or ns:Tr("Undo"))
        bar.undo:SetAlpha(n > 0 and 1 or 0.45)
        if ns.moving then pcall(ns.PlaceMoveAnchors, ns) end   -- (14.0: after an undo or a nudge)
    end
    if ns.moveBar then
        if ns.moving then ns.moveBar:Show(); ns:RefreshMoveBar() else ns.moveBar:Hide() end
    end
    if quiet then return end
    if ns.moving then
        ns:Print("Move mode ON - drag the panels (they snap to the grid; hold Shift to place freely), right-click one for its own settings, then |cffffff00/fgui move|r again to lock.")
    else
        ns:Print("Move mode OFF - positions saved.")
    end
end

-- (17.0 in Fantasy Glass UI: one Move for everything) 17.0's Move mode (FantasyGlassUI_Options/Remastered/Move.lua)
-- opens these panel movers with it and closes them with it (on: true / false), without the chat lines; its Frames /
-- Panels / All chips show or hide them while it is open (ShowMovePanels17). The panels' own bar stands under 17.0's.
-- A panel placed here is saved as it always was (this bar's Undo, Ctrl+Z, puts it back).
local function PlaceBar17(under)
    local bar = ns.moveBar
    if not bar then return end
    bar:ClearAllPoints()
    bar:SetPoint("TOP", UIParent, "TOP", 0, under and -120 or -40)
end
function ns:MovePanels17(on)
    if on then
        if not ns.moving then
            if InCombatLockdown() then return false end
            ns:ToggleMove(true)
        end
        ns.moving17 = ns.moving == true
        PlaceBar17(true)
        return ns.moving == true
    end
    ns.moving17 = nil
    if ns.moving then ns:ToggleMove(true) end
    PlaceBar17(false)
    return true
end
function ns:ShowMovePanels17(show)
    if not ns.moving then return false end
    for _, m in ipairs(ns.movables) do
        if show then m.overlay:Show() else m.overlay:Hide() end
    end
    if ns.grid then if show then ns.grid:Show() else ns.grid:Hide() end end
    if ns.moveBar then if show then ns.moveBar:Show() else ns.moveBar:Hide() end end
    return true
end

-- (17.0 in Fantasy Glass UI: one Move, finished) One Discard and one Undo for the whole Move. 17.0's Move
-- (FantasyGlassUI_Options/Remastered/Move.lua) notes every panel's saved place, size and show rule when it opens
-- (PanelPlaces17); its Discard, the studio's Discard, and /fgui undo after a Move was applied (17.0's
-- Foundation/Storage.lua) put them back (RestorePanels17). Putting them back is one step on this bar's own undo, so
-- Ctrl+Z brings the moves back again. Nothing moves in a fight: it waits for the fight to end.
function ns:PanelPlaces17()
    local db = ns.db or {}
    local snap = { pos = {}, scale = {}, show = {} }
    for key, pos in pairs(type(db.pos) == "table" and db.pos or {}) do
        if type(key) == "string" and ValidPos(pos) then snap.pos[key] = CopyPos(pos) end
    end
    for key, v in pairs(type(db.scale) == "table" and db.scale or {}) do
        if type(key) == "string" and type(v) == "number" then snap.scale[key] = v end
    end
    for key, v in pairs(type(db.panelShow) == "table" and db.panelShow or {}) do
        if type(key) == "string" and type(v) == "string" then snap.show[key] = v end
    end
    return snap
end
local function SnapOK(snap)
    return type(snap) == "table" and type(snap.pos) == "table" and type(snap.scale) == "table" and type(snap.show) == "table"
end
local function SamePos(a, b)
    if not a or not b then return not a and not b end
    return a[1] == b[1] and a[2] == b[2] and a[3] == b[3] and a[4] == b[4]
end
-- The panels whose place, size or show rule now differs from the snapshot, each as the snapshot has it.
local function PanelsAway(snap)
    local now, keys, list = ns:PanelPlaces17(), {}, {}
    local seen = {}
    local function look(key)
        if seen[key] then return end
        seen[key] = true
        local pos = ValidPos(snap.pos[key]) and snap.pos[key] or nil
        local scale = type(snap.scale[key]) == "number" and snap.scale[key] or nil
        local show = type(snap.show[key]) == "string" and snap.show[key] or nil
        if not SamePos(pos, now.pos[key]) or scale ~= now.scale[key] or show ~= now.show[key] then
            keys[#keys + 1] = key
            list[#list + 1] = { key = key, pos = pos and CopyPos(pos) or false, scale = scale or false, show = show or false }
        end
    end
    for _, t in ipairs({ snap.pos, snap.scale, snap.show, now.pos, now.scale, now.show }) do
        for key in pairs(t) do if type(key) == "string" then look(key) end end
    end
    table.sort(keys)
    return keys, list
end
function ns:SamePanelPlaces17(snap)
    if not SnapOK(snap) then return true end
    return #(PanelsAway(snap)) == 0
end
local restoreWaiting, restoreWatcher
function ns:RestorePanels17(snap, label)
    if not SnapOK(snap) then return false end
    if InCombatLockdown() then
        restoreWaiting = { snap = snap, label = label }
        if not restoreWatcher then
            restoreWatcher = CreateFrame("Frame")
            restoreWatcher:SetScript("OnEvent", function(self)
                self:UnregisterEvent("PLAYER_REGEN_ENABLED")
                local waiting = restoreWaiting
                restoreWaiting = nil
                if waiting then ns:RestorePanels17(waiting.snap, waiting.label) end
            end)
        end
        restoreWatcher:RegisterEvent("PLAYER_REGEN_ENABLED")
        ns:Print("The panels go back when the fight ends.")
        return "waiting"
    end
    restoreWaiting = nil
    local keys, list = PanelsAway(snap)
    if #keys == 0 then return true end
    ns:PushUndo(keys, nil, label or "putting the panels back")
    ns:PutPanels(list)
    return true
end

-- Scale one or several panels (keys is a list). Returns false when it has to wait for combat to end.
function ns:SetPanelScale(keys, value)
    if InCombatLockdown() then
        ns:Print("Sizes can't be changed in combat.")
        return false
    end
    value = ClampScale(value) or 1
    local first = FindMovable(keys[1])
    ns:PushUndo(keys, "scale", format(ns:Tr("resized %s"), ns:Tr(tostring(first and first.label or keys[1]))))
    for _, m in ipairs(ns.movables) do
        for _, key in ipairs(keys) do
            if m.key == key then
                ns.db.scale[key] = value
                m.frame:SetScale(value)
            end
        end
    end
    return true
end

-- Every panel back where it came. It shows after a reload, which the button that asks for this does
-- itself (ns:ReloadButton: the game refuses a reload called from here).
function ns:ResetPositions()
    ns.db.pos, ns.db.scale = {}, {}
    return true
end
