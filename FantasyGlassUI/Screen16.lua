local _, ns = ...

------------------------------------------------------------------------------------------
-- (16.0, batch D) Small things on the screen:
--   * durabilityLow16     a diamond with your lowest durability, only while something is under 30%
--   * errorsMove16        the game's red error line can be moved in move mode (/fgui move)
--   * errorsShort16       the commonest error lines in a few words ("No mana", "Too far")
--   * readingRulerGame16  the reading ruler (a band in your accent under the line you point at) over the
--                         quest log, a quest's text and books and letters
--   * trackerBars16       a slim bar in the design's bar shape under each quest objective that counts
-- Everything here is the add-on's own drawing, or the game's error line only moved: nothing protected is touched.
------------------------------------------------------------------------------------------

-- Durability ------------------------------------------------------------------------------------
ns.DURABILITY_LOW16 = 30
-- What the diamond says: nil while nothing is low; otherwise the percent and the signal role for its color.
function ns.DurabilityShow16(pct)
    pct = tonumber(pct)
    if not pct or pct ~= pct or pct >= ns.DURABILITY_LOW16 then return nil end
    pct = math.max(0, math.floor(pct + 0.5))
    return format("%d%%", pct), (pct < 10) and "bad" or "warn"
end
ns:NewModule("durabilityLow16", function()
    local SC = ns.MEDIA .. "starcut\\"
    local f = CreateFrame("Frame", "FantasyGlassUIDurability16", UIParent)
    f:SetSize(46, 46)
    f:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", -230, -210)
    f:EnableMouse(false)
    local back = f:CreateTexture(nil, "BACKGROUND")
    back:SetAllPoints(); back:SetTexture(SC .. "diamond")
    ns:Paint(back, "SetVertexColor", "bg", 0.85)
    local ring = f:CreateTexture(nil, "BORDER")
    ring:SetAllPoints(); ring:SetTexture(SC .. "ring")
    local text = f:CreateFontString(nil, "OVERLAY")
    ns:Font(text, 12, true)
    rawset(text, "suiHalo", true)
    text:SetPoint("CENTER", 0, 0)
    local word = f:CreateFontString(nil, "OVERLAY")
    ns:Font(word, 9)
    word:SetPoint("TOP", f, "BOTTOM", 0, -1)
    word:SetText(ns:Tr("Repair"))
    ns:RegisterMovable(f, "durability16", "Durability")
    local function Update()
        local ok, low = pcall(ns.LowestDurability, ns)
        local shown, role = ns.DurabilityShow16(ok and low or nil)
        if not shown and not ns.moving then f:Hide(); return end
        text:SetText(shown or "29%")
        local r, g, b = ns:Signal(role or "warn")
        ring:SetVertexColor(r, g, b, 1)
        text:SetTextColor(r, g, b)
        f:Show()
    end
    ns.durability16Update = Update
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "UPDATE_INVENTORY_DURABILITY", "PLAYER_ENTERING_WORLD", "PLAYER_EQUIPMENT_CHANGED" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Durability figure", Update))
    ns:OnTheme(Update)
    ns:Every(5, "Durability figure", Update)                    -- (and so it shows while panels are being moved)
    Update()
end)

-- Error messages --------------------------------------------------------------------------------
-- The short words for the game's own error texts, by the name of the game's string.
ns.SHORT_ERRORS16 = {
    ERR_OUT_OF_MANA = "No mana", ERR_OUT_OF_RAGE = "No rage", ERR_OUT_OF_ENERGY = "No energy", ERR_OUT_OF_FOCUS = "No focus",
    ERR_ABILITY_COOLDOWN = "Not ready", ERR_SPELL_COOLDOWN = "Not ready", ERR_ITEM_COOLDOWN = "Not ready", SPELL_FAILED_NOT_READY = "Not ready",
    ERR_OUT_OF_RANGE = "Too far", SPELL_FAILED_OUT_OF_RANGE = "Too far", ERR_SPELL_OUT_OF_RANGE = "Too far", ERR_USE_TOO_FAR = "Too far",
    SPELL_FAILED_TOO_CLOSE = "Too close",
    ERR_BADATTACKFACING = "Face the target", SPELL_FAILED_UNIT_NOT_INFRONT = "Face the target", SPELL_FAILED_NOT_INFRONT = "Face the target",
    SPELL_FAILED_NOT_BEHIND = "Get behind it",
    ERR_GENERIC_NO_TARGET = "No target", ERR_NO_ATTACK_TARGET = "No target",
    ERR_INVALID_ATTACK_TARGET = "Can't attack that", SPELL_FAILED_BAD_TARGETS = "Wrong target",
    SPELL_FAILED_NO_COMBO_POINTS = "No combo points",
    SPELL_FAILED_MOVING = "Stand still", ERR_NOT_WHILE_MOVING = "Stand still",
    SPELL_FAILED_SPELL_IN_PROGRESS = "Still casting", ERR_SPELL_FAILED_ANOTHER_IN_PROGRESS = "Still casting",
    ERR_INV_FULL = "Bags full", ERR_BAG_FULL = "Bags full",
}
local shortByText
-- The short form of one of the game's error lines, or the line itself. `strings` can be handed in (the tests).
function ns.ShortError16(message, strings)
    if type(message) ~= "string" or ns:IsSecret(message) or message == "" then return message end
    if type(ns.db) ~= "table" or ns.db.errorsShort16 ~= true then return message end
    local map = shortByText
    if strings or not map then
        map = {}
        local from = strings or _G
        for name, short in pairs(ns.SHORT_ERRORS16) do
            local text = from[name]
            if type(text) == "string" and text ~= "" then map[text] = short end
        end
        if not strings then shortByText = map end
    end
    local short = map[message]
    return short and ns:Tr(short) or message
end
ns:NewModule("errorsShort16", function()
    if ns.db.quietErrors then return end                       -- (the quieter error line passes its lines through ShortError16)
    local frame = _G.UIErrorsFrame
    if type(frame) ~= "table" or not frame.UnregisterEvent or not frame.AddMessage or not ns:Usable(frame) then return end
    frame:UnregisterEvent("UI_ERROR_MESSAGE")                  -- (as the quieter error line does: we listen and pass on)
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("UI_ERROR_MESSAGE")
    ev:SetScript("OnEvent", ns:Guard("Short errors", function(_, _, a, b)
        local message = (type(b) == "string") and b or a
        if ns:IsSecret(message) then pcall(frame.AddMessage, frame, message, 1, 0.1, 0.1, 1); return end
        if type(message) ~= "string" then return end
        frame:AddMessage(ns.ShortError16(message), 1, 0.1, 0.1, 1)
    end))
end)
ns:NewModule("errorsMove16", function()
    local frame = _G.UIErrorsFrame
    if type(frame) ~= "table" or not frame.SetPoint or not ns:Usable(frame) then return end
    if frame.IsProtected then
        local ok, prot = pcall(frame.IsProtected, frame)
        if ok and ns.Yes(prot) then return end
    end
    ns:RegisterMovable(frame, "errors16", "Error messages")
end)

-- Reading ruler over the game's reading windows ---------------------------------------------------
-- The windows by their names; a dotted name is a part of a window ("QuestMapFrame.DetailsFrame").
ns.RULER_WINDOWS16 = { "QuestMapFrame.DetailsFrame", "QuestLogPopupDetailFrame", "QuestFrame", "ItemTextFrame", "GossipFrame" }
local function Resolve(path)
    local f
    for part in tostring(path):gmatch("[^%.]+") do
        if f == nil then f = _G[part] elseif type(f) == "table" then f = rawget(f, part) or nil else return nil end
        if f == nil then return nil end
    end
    return type(f) == "table" and f or nil
end
ns.RulerResolve16 = Resolve
-- Where the band goes: the y of the pointer inside the window, or nil when the pointer is not over it.
function ns.RulerSpot16(left, right, top, bottom, x, y)
    for _, v in ipairs({ left, right, top, bottom, x, y }) do
        if type(v) ~= "number" or ns:IsSecret(v) then return nil end
    end
    if x < left or x > right or y > top or y < bottom then return nil end
    return math.max(bottom + 9, math.min(top - 9, y))
end
ns:NewModule("readingRulerGame16", function()
    local ruler = CreateFrame("Frame", nil, UIParent)
    ruler:SetFrameStrata("DIALOG")
    ruler:EnableMouse(false)
    ruler:SetHeight(18)
    local band = ruler:CreateTexture(nil, "BACKGROUND")
    band:SetAllPoints(); band:SetTexture(ns.FLAT)
    ns:Paint(band, "SetVertexColor", "@accent", 0.12)
    local line = ruler:CreateTexture(nil, "ARTWORK")
    line:SetTexture(ns.FLAT); line:SetHeight(2)
    line:SetPoint("BOTTOMLEFT"); line:SetPoint("BOTTOMRIGHT")
    ns:Paint(line, "SetVertexColor", "@accent", 0.85)
    ruler:Hide()
    local function Tick()
        local scale = UIParent:GetEffectiveScale()
        local cx, cy = GetCursorPosition()
        if type(scale) ~= "number" or scale <= 0 or type(cx) ~= "number" then ruler:Hide(); return end
        cx, cy = cx / scale, cy / scale
        for _, path in ipairs(ns.RULER_WINDOWS16) do
            local w = Resolve(path)
            if w and w.IsVisible and ns.Yes(w:IsVisible()) then
                local ok, l, r, t, b = pcall(function() return w:GetLeft(), w:GetRight(), w:GetTop(), w:GetBottom() end)
                local k = ok and w.GetEffectiveScale and (w:GetEffectiveScale() / scale) or 1
                if ok and type(l) == "number" and type(k) == "number" and not ns:IsSecret(l) then
                    l, r, t, b = l * k, (r or 0) * k, (t or 0) * k, (b or 0) * k
                    local y = ns.RulerSpot16(l, r, t, b, cx, cy)
                    if y then
                        ruler:ClearAllPoints()
                        ruler:SetPoint("LEFT", UIParent, "BOTTOMLEFT", l + 8, y)
                        ruler:SetWidth(math.max(20, r - l - 16))
                        ruler:Show()
                        return
                    end
                end
            end
        end
        ruler:Hide()
    end
    ns:Every(0.05, "Reading ruler in game windows", function() pcall(Tick) end)
end)

-- Progress bars in the quest tracker ------------------------------------------------------------
-- (trackerBars16) under each objective with a count or a progress bar, a slim bar in the design's bar shape.
-- How full an objective is (0 to 1), or nil when it has nothing to count. `pct` is the quest's progress bar percent.
function ns.TrackerFraction16(o, pct)
    if type(o) ~= "table" then return nil end
    if o.type == "progressbar" then
        pct = tonumber(pct)
        if not pct or ns:IsSecret(pct) then return nil end
        return math.max(0, math.min(1, pct / 100))
    end
    local have, need = o.numFulfilled, o.numRequired
    if ns:IsSecret(have) or ns:IsSecret(need) or type(have) ~= "number" or type(need) ~= "number" or need <= 1 then return nil end
    return math.max(0, math.min(1, have / need))
end
local trackerBars = setmetatable({}, { __mode = "k" })            -- [tracker] = { used = n, bars }
function ns.TrackerBarsReset16(tracker)
    local pool = trackerBars[tracker]
    if not pool then return end
    for _, b in ipairs(pool) do b:Hide() end
    pool.used = 0
end
function ns.TrackerBar16(tracker, o, questID, x, y, w)
    if type(ns.db) ~= "table" or ns.db.trackerBars16 ~= true or type(tracker) ~= "table" then return y end
    local pct
    if type(o) == "table" and o.type == "progressbar" and type(GetQuestProgressBarPercent) == "function" then
        local ok, v = pcall(GetQuestProgressBarPercent, questID)
        if ok then pct = v end
    end
    local frac = ns.TrackerFraction16(o, pct)
    if not frac then return y end
    local pool = trackerBars[tracker]
    if not pool then pool = { used = 0 }; trackerBars[tracker] = pool end
    pool.used = pool.used + 1
    local bar = pool[pool.used]
    if not bar then
        bar = ns:NewStatusBar(tracker, true)
        if ns.StarcutStyleBar then pcall(ns.StarcutStyleBar, ns, bar) end
        pool[pool.used] = bar
    end
    bar:ClearAllPoints()
    bar:SetPoint("TOPLEFT", tracker, "TOPLEFT", x, y - 1)
    bar:SetSize(math.max(20, tonumber(w) or 120), 4)
    bar:SetValue(frac)
    if frac >= 1 or o.finished then
        if ns.Unpaint then ns:Unpaint(bar, "SetStatusBarColor") end
        bar:SetStatusBarColor(ns:Signal("good"))
    else
        ns:Paint(bar, "SetStatusBarColor", "@accent")
    end
    bar:Show()
    return y - 7
end
