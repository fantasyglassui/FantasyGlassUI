local _, ns = ...

-- Our own loot-roll frames: item, Need / Greed / Pass, and a bar counting down.
-- (This game has no Disenchant roll, so there is no button for one.)
-- Blizzard's roll windows are told not to open (the two roll events are unregistered from UIParent).
--
-- 11.16: roll advice. The button to press lights up, with why beside the item's name: Need for an
-- item on your wishlist or an upgrade for you, Pass for gear you can't use, Greed for the rest.
-- Nothing is ever rolled for you.

-- The advice for an item: "need", "greed" or "pass", and the reason. (canNeed: the game's word.)
function ns.RollAdvice(link, canNeed)
    if type(link) ~= "string" or ns:IsSecret(link) then return nil end
    local id = tonumber(link:match("item:(%d+)"))
    local need = not ns.Is(canNeed, false)
    if need and id and ns.LootWished and ns.LootWished(id) then return "need", ns:Tr("on your wishlist") end
    local up = ns.UpgradeAmount and ns.UpgradeAmount(link)
    if need and up then return "need", format(ns:Tr("upgrade +%d"), math.floor(up + 0.5)) end
    local GetInstant = C_Item.GetItemInfoInstant
    local okI, _, _, _, equipLoc = pcall(GetInstant or error, link)
    local gear = okI and ns.EQUIP_SLOTS and ns.EQUIP_SLOTS[equipLoc]
    if gear then
        local IsUsable = C_Item.IsUsableItem
        local okU, usable = pcall(IsUsable or error, link)
        if okU and ns.Is(usable, false) then return "pass", ns:Tr("you can't use it") end
    end
    return "greed", nil
end

ns:NewModule("lootRoll", function()
    if not (GetLootRollItemInfo and RollOnLoot and GetLootRollTimeLeft) then return end
    local th = ns.theme
    local W, H, MAX = 310, 46, 4

    local anchor = CreateFrame("Frame", "FantasyGlassUILootRolls", UIParent)
    anchor:SetSize(W, MAX * (H + 6))
    anchor:SetPoint("TOP", UIParent, "TOP", 0, -190)
    local rows = {}

    local function Row(i)
        if rows[i] then return rows[i] end
        local r = CreateFrame("Frame", nil, anchor, ns.template)
        r:SetSize(W, H)
        r:SetPoint("TOP", anchor, "TOP", 0, -(i - 1) * (H + 6))
        r:SetBackdrop(ns.BACKDROP)
        ns:Paint(r, "SetBackdropColor", "window", 0.92)
        ns:Paint(r, "SetBackdropBorderColor", "@border", 1)
        ns:Dress(r, true)
        r.iconBox = CreateFrame("Button", nil, r)
        r.iconBox:SetSize(34, 34)
        r.iconBox:SetPoint("LEFT", 6, 2)
        r.icon = r.iconBox:CreateTexture(nil, "ARTWORK")
        r.icon:SetAllPoints()
        r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        ns:AddBorder(r.iconBox, 0, 0, 0, 1)
        if ns.StarcutSlot then ns:StarcutSlot(r.iconBox, r.icon) end        -- (14.0, Starcut: cut like a bag slot)
        r.upgrade = ns:NewText(r.iconBox, 14, "LEFT")           -- a green arrow on gear better than what you wear
        r.upgrade:SetPoint("BOTTOMLEFT", 1, 1)
        r.upgrade:SetText("|cff33ff55^|r")
        r.upgrade:Hide()
        r.iconBox:SetScript("OnEnter", function(self)
            if not r.rollID or r.sample then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            if pcall(GameTooltip.SetLootRollItem, GameTooltip, r.rollID) then GameTooltip:Show() else GameTooltip:Hide() end
        end)
        r.iconBox:SetScript("OnLeave", function() GameTooltip:Hide() end)
        r.advice = ns:NewText(r, 10, "RIGHT")                   -- (11.16) why the lit button
        r.advice:SetPoint("TOPRIGHT", -8, -7)
        r.name = ns:NewText(r, 12, "LEFT")
        r.name:SetPoint("TOPLEFT", 48, -6)
        r.name:SetPoint("RIGHT", r.advice, "LEFT", -6, 0)
        if r.name.SetWordWrap then r.name:SetWordWrap(false) end
        r.buttons = {}
        for k, d in ipairs({ { "Need", 1 }, { "Greed", 2 }, { "Pass", 0 } }) do
            local b = ns:CreateButton(r, d[1], 78, 18, function()
                if r.rollID and not r.sample then pcall(RollOnLoot, r.rollID, d[2]) end
                r:Hide()
                r.rollID = nil
            end)
            ns:Font(b.text, 10)
            b:SetPoint("BOTTOMLEFT", 48 + (k - 1) * 84, 7)
            b.lit = b:CreateTexture(nil, "OVERLAY")               -- the advice: a glow round the button to press
            b.lit:SetPoint("TOPLEFT", -3, 3); b.lit:SetPoint("BOTTOMRIGHT", 3, -3)
            b.lit:SetTexture(ns.MEDIA .. "starcut\\facet_ring")
            if b.lit.SetBlendMode then b.lit:SetBlendMode("ADD") end
            b.lit:Hide()
            r.buttons[d[2]] = b
        end
        r.timer = ns:NewStatusBar(r)
        r.timer:SetHeight(3)
        r.timer:SetPoint("BOTTOMLEFT", 1, 1)
        r.timer:SetPoint("BOTTOMRIGHT", -1, 1)
        ns:Paint(r.timer, "SetStatusBarColor", "@accent")
        r:Hide()
        rows[i] = r
        return r
    end

    local function Free()
        for i = 1, MAX do
            local r = Row(i)
            if not r:IsShown() then return r end
        end
    end

    local function Open(rollID, rollTime)
        local texture, name, count, quality, _, canNeed, canGreed = GetLootRollItemInfo(rollID)
        if not name then return end
        local r = Free()
        if not r then return end
        r.rollID, r.sample = rollID, nil
        r.icon:SetTexture(texture)
        local gem = ns.GemQuality and ns.GemQuality(quality) or ""       -- (14.0, Starcut idea 251: a gem in the item's quality color)
        r.name:SetText(gem .. ((type(count) == "number" and count > 1) and (count .. "x ") or "") .. tostring(name))
        local c = type(quality) == "number" and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
        if c then r.name:SetTextColor(ns.ReadableRGB(c.r, c.g, c.b, r.name)) else ns.PlainText(r.name) end
        ns:QualityPips(r.iconBox, quality)
        local link = GetLootRollItemLink and select(2, pcall(GetLootRollItemLink, rollID))
        if ns.db.upgradeArrows and ns.UpgradeAmount and type(link) == "string" and ns.UpgradeAmount(link) then r.upgrade:Show() else r.upgrade:Hide() end
        local function able(btn, ok) if ns.Is(ok, false) then btn:Hide() else btn:Show() end end
        able(r.buttons[1], canNeed); able(r.buttons[2], canGreed)
        -- the advice
        for _, b in pairs(r.buttons) do b.lit:Hide() end
        r.advice:SetText("")
        r.adviceKind = nil
        if ns.db.rollAdvice ~= false then
            local okA, kind, why = pcall(ns.RollAdvice, link, canNeed)
            if okA and kind then
                local b = r.buttons[kind == "need" and 1 or kind == "greed" and 2 or 0]
                if kind == "greed" and not b:IsShown() then b = r.buttons[0] end
                local role = kind == "need" and "good" or kind == "pass" and "bad" or nil
                if role then ns:Unpaint(b.lit, "SetVertexColor"); b.lit:SetVertexColor(ns:Signal(role)) else ns:Paint(b.lit, "SetVertexColor", "@accent", 1) end
                b.lit:Show()
                r.adviceKind = kind
                if why then r.advice:SetText((role and ns:SignalHex(role) or ns:AccentHex()) .. why .. "|r") end
            end
        end
        r.total = (type(rollTime) == "number" and rollTime > 0) and rollTime or 60000
        r.timer:SetMinMaxValues(0, r.total)
        r.timer:SetValue(r.total)
        r:Show()
    end

    local QuietTheGames
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("START_LOOT_ROLL")
    ev:RegisterEvent("CANCEL_LOOT_ROLL")
    ev:SetScript("OnEvent", ns:Guard("Loot rolls", function(_, event, rollID, rollTime)
        if event == "START_LOOT_ROLL" then
            QuietTheGames()                                  -- (a roll frame the game has only just made)
            Open(rollID, rollTime)
        else
            for _, r in ipairs(rows) do
                if ns.Is(r.rollID, rollID) and not r.sample then r:Hide(); r.rollID = nil end
            end
        end
    end))

    ns:Every(0.1, "Loot rolls", function()
        for _, r in ipairs(rows) do
            if r:IsShown() and r.rollID and not r.sample then
                local left = GetLootRollTimeLeft(r.rollID)
                if type(left) == "number" then
                    r.timer:SetValue(left)
                    if left <= 0 then r:Hide(); r.rollID = nil end
                end
            end
        end
    end)

    -- The game's own roll windows stay out of the way. On older clients it is enough to stop the
    -- interface hearing about rolls. On newer ones the roll frames listen for themselves, so they are
    -- also made invisible and unclickable. They are never hidden or hooked: the game goes on running
    -- them exactly as it wants to (its timers, its tidying up), it just can't be seen or clicked.
    pcall(UIParent.UnregisterEvent, UIParent, "START_LOOT_ROLL")
    pcall(UIParent.UnregisterEvent, UIParent, "CANCEL_LOOT_ROLL")
    QuietTheGames = function()
        local names = { "GroupLootContainer" }
        for i = 1, 8 do names[#names + 1] = "GroupLootFrame" .. i end
        local n = 0
        for _, name in ipairs(names) do
            local f = _G[name]
            if type(f) == "table" and f.SetAlpha and not (f.IsForbidden and f:IsForbidden()) then
                if not f.suiKilled then
                    ns:Kill(f, true)                         -- kept clear every frame, so it never flashes up
                    ns:Silence(f)                            -- and nothing inside it can take a click
                end
                n = n + 1
            end
        end
        return n
    end
    ns.QuietGameRolls = QuietTheGames
    QuietTheGames()

    ns:RegisterPreview(function(on, mode)
        if on and mode == "showcase" then return end           -- (screenshot mode keeps the screen clear)
        local r = Row(1)
        if on and not r:IsShown() then
            r.sample, r.rollID = true, 0
            r.icon:SetTexture(135349)
            r.name:SetText(ns:Tr("Sample Sword of Testing"))
            r.name:SetTextColor(0.64, 0.21, 0.93)
            if ns.db.upgradeArrows then r.upgrade:Show() end
            for _, b in pairs(r.buttons) do b:Show() end
            r.timer:SetMinMaxValues(0, 1)
            r.timer:SetValue(0.6)
            r:Show()
        elseif not on and r.sample then
            r.sample, r.rollID = nil, nil
            r:Hide()
        end
    end)
    ns:RegisterMovable(anchor, "lootRoll", "Loot rolls")
end)
