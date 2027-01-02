local _, ns = ...

-- Right-click hands an item over (11.10), as the game's own bags do: while a vendor, the bank, the
-- guild bank, a trade or the auction house is open, right-clicking sells it, stores it or puts it in.
-- The bag window's secure "use" buttons would equip gear instead (the game's own rule for using an
-- equippable item), so while one of those windows is open they leave the right button alone. (Not
-- the mailbox: with its inbox showing, a right-click uses the item, which only the secure button may.)
local handing, handListeners = {}, {}
local HAND_EVENTS = {
    MERCHANT_SHOW = { "merchant", true }, MERCHANT_CLOSED = { "merchant", false },
    BANKFRAME_OPENED = { "bank", true }, BANKFRAME_CLOSED = { "bank", false },
    GUILDBANKFRAME_OPENED = { "guildbank", true }, GUILDBANKFRAME_CLOSED = { "guildbank", false },
    TRADE_SHOW = { "trade", true }, TRADE_CLOSED = { "trade", false },
    AUCTION_HOUSE_SHOW = { "auction", true }, AUCTION_HOUSE_CLOSED = { "auction", false },
}
function ns.BagHandOver() return next(handing) ~= nil end
do
    local ev = CreateFrame("Frame")
    for e in pairs(HAND_EVENTS) do pcall(ev.RegisterEvent, ev, e) end
    pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_ENABLED")
    ev:SetScript("OnEvent", ns:Guard("BagWindow events", function(_, event)
        local h = HAND_EVENTS[event]
        if h then handing[h[1]] = h[2] or nil end
        for _, fn in ipairs(handListeners) do pcall(fn) end             -- (after a fight too: what had to wait)
    end))
end


-- One window per container set: the bags, and the bank. Categories or plain grid, search, sort,
-- quality borders. Blizzard's own frames stay the "source of truth" for open/closed (so B, vendors,
-- the banker and the bag button all keep working); they are made invisible and ours mirror them.

-- a spell is waiting for an item to be clicked (Disenchant, an enchant, a sharpening stone...)
local function SpellWantsItem()
    return (SpellCanTargetItem and SpellCanTargetItem()) or (SpellCanTargetItemID and SpellCanTargetItemID()) or false
end

local SIZE, COLS = 36, 10
-- (17.0) The bag and bank windows' inner spacing: 16.x's numbers, on 17.0's grid while following (Look17.lua
-- ns.Inset17). Slot and button sizes never change; the 16.x pad and slot gap are 17.0's too, so the grid keeps
-- its 10 columns at the same width.
local SPACE16 = {
    pad = { "pad", 12 }, slotGap = { "gap", 4 }, title = { "title", 12 }, freeGap = { "space", 10 },
    money = { "foot", 10 }, row = { "row", 36 }, head = { "head", 66 }, noteGap = { "gap", 4 }, slots = { "head", 64 },
    strip = { "strip", 42 }, close = { "edge", 8 }, buttonGap = { "gap", 6 }, searchGap = { "space", 8 },
    rowGap = { "gap", 4 }, extraX = { "edge", 8 }, extraY = { "foot", 6 }, section = { "space", 6 },
    header = { "header", 16 }, footer = { "footer", 30 },
}
ns.SPACING16 = rawget(ns, "SPACING16") or {}
ns.SPACING16.bags = SPACE16
local function Sp(name) local e = SPACE16[name]; return ns.Inset17 and ns.Inset17(e[1], e[2]) or e[2] end
function ns.BagGridWidth() return Sp("pad") * 2 + COLS * SIZE + (COLS - 1) * Sp("slotGap") end
function ns.BagGridColumns(width)
    width = tonumber(width) or 0
    return math.floor((width - 2 * Sp("pad") + Sp("slotGap")) / (SIZE + Sp("slotGap")))
end
local ORDER = { "Equipment", "Consumables", "Quest", "Trade Goods", "Other", "Keys", "Junk" }     -- (15.5: Keys, with bagKeyring)

local function BagIndex(name, fallback)
    local E = Enum and Enum.BagIndex
    local v = type(E) == "table" and E[name]
    if type(v) == "number" then return v end
    return fallback
end

-- This client's bank is a row of purchasable tabs; each tab holds a bag, and each of those is a container.
local function BankBags()
    local list = {}
    local E = Enum and Enum.BagIndex
    if type(E) == "table" then
        for i = 1, 12 do
            local id = E["CharacterBankTab_" .. i]
            if type(id) == "number" then list[#list + 1] = id end
        end
        if #list == 0 and type(E.BankBag_1) == "number" then          -- older bank layout
            if type(E.Bank) == "number" then list[#list + 1] = E.Bank end
            for i = 1, 7 do
                local id = E["BankBag_" .. i]
                if type(id) == "number" then list[#list + 1] = id end
            end
        end
    end
    if #list == 0 then for i = 1, 9 do list[i] = 5 + i end end
    return list
end

ns.BankBagList = BankBags

local function NewWindow(cfg)
    local C = C_Container
    local th = ns.theme
    local BAGS = cfg.bags
    local GetInstant = C_Item.GetItemInfoInstant

    local win = CreateFrame("Frame", cfg.name, UIParent, ns.template)
    if ns.WindowThemeMark then ns.WindowThemeMark(win, cfg.key) end     -- (14.0) a theme lent to this window (/fgui windowtheme)
    win:SetSize(ns.BagGridWidth(), 200)
    win:SetPoint(cfg.point[1], UIParent, cfg.point[1], cfg.point[2], cfg.point[3])
    win:SetFrameStrata("HIGH")
    win:SetBackdrop(ns.BACKDROP)
    ns:Paint(win, "SetBackdropColor", "window", 0.96)
    ns:Paint(win, "SetBackdropBorderColor", "@border", 1)
    ns:Dress(win)
    win:EnableMouse(true)
    win:SetMovable(true)
    win:SetClampedToScreen(true)
    win:RegisterForDrag("LeftButton")
    if ns.SnapWindow then ns:SnapWindow(win) end           -- (14.5, idea 202: snaps to the add-on's other windows; before the scripts take its methods)
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        local point, _, relPoint, x, y = self:GetPoint()
        ns.db.pos[cfg.key] = { point, relPoint, x, y }
        if ns.BagPlaceSave then ns:BagPlaceSave(self, cfg.key) end          -- (14.5) and for this character
    end)
    win:Hide()
    ns.GameInsert(UISpecialFrames, "UISpecialFrames", cfg.name)

    local title = ns:NewText(win, 18, "LEFT", true)
    title:SetText(ns:Tr(cfg.title))
    ns:Paint(title, "SetTextColor", "@accent")             -- (follows a change of theme)
    local freeText = ns:NewText(win, 11, "LEFT")
    ns:Paint(freeText, "SetTextColor", "dim")
    local money = ns:NewText(win, 12, "LEFT")
    if ns.StarcutPlate then                                  -- (14.0, Starcut: your money on a pointed plate)
        ns:StarcutPlate(win, "all", function(t, out)
            t:SetPoint("TOPLEFT", money, "TOPLEFT", -8 - out, 4 + out)
            t:SetPoint("BOTTOMRIGHT", money, "BOTTOMRIGHT", 10 + out, -4 - out)
        end)
    end
    local note = ns:NewText(win, 12, "LEFT")
    note:SetWordWrap(true)
    ns:Paint(note, "SetTextColor", "text")
    note:Hide()

    local dirty = true
    local query = ""
    -- The row of equipped bags (the bank's tabs), shown unless the Slots button hid it: the choice is
    -- the profile's (bagSlotsShown / bankSlotsShown, on by default since 13.0.1), so it is kept.
    local slotsKey = cfg.slotsKey
    local function SlotsShown() return not (slotsKey and ns.db[slotsKey] == false) end
    local gridKey = cfg.key .. "Grid"

    local close = ns:CreateButton(win, "X", 22, 22, function() win:Hide() end)
    local sortBtn = ns:CreateButton(win, "Sort", 54, 22, function() pcall(cfg.sort) end)
    ns:ButtonTip(sortBtn, "Sort these bags. In the bag window the order follows your bag sections.")
    local viewBtn
    viewBtn = ns:CreateButton(win, "", 92, 22, function()
        ns.db[gridKey] = not ns.db[gridKey]
        viewBtn.text:SetText(ns:Tr(ns.db[gridKey] and "Grid" or "Categories"))
        dirty = true
    end)
    viewBtn.text:SetText(ns:Tr(ns.db[gridKey] and "Grid" or "Categories"))
    ns:ButtonTip(viewBtn, "Sections (Equipment, Consumables and the rest) or one plain grid. Click to switch.")
    local extraBtn
    if cfg.extra then
        extraBtn = ns:CreateButton(win, cfg.extra[1], 100, 22, cfg.extra[2])
        if cfg.extraTip then ns:ButtonTip(extraBtn, cfg.extraTip) end
    end

    local search = ns:CreateEditBox(win, 180, 22, "Search")
    search:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
    if ns.BagSearchMemory then ns:BagSearchMemory(search) end            -- (14.5) your recent searches under the box

    -- extra buttons beside the search box (Slots / Bank / Guild / Chars on the bag window)
    -- The search box takes what the buttons leave of the row, so the row always ends inside the window.
    local rowButtons = {}
    for _, d in ipairs(cfg.buttons or {}) do
        local b = ns:CreateButton(win, d[1], d[2], 22, d[3])
        if d[4] then ns:ButtonTip(b, d[4]) end
        ns:Font(b.text, 11)
        rowButtons[#rowButtons + 1] = { b, d[2] }
    end
    win.suiRow = { search = search, used = 0 }           -- (for the self-test: the row fits the window)

    -- (17.0) Where the window's own pieces go: 16.x's spacing, or 17.0's grid while following. Placed now, and
    -- again by the layout (only when it may move things: never while a fight freezes it).
    local slotRow
    local function PlaceChrome()
        local pad = Sp("pad")
        win:SetWidth(ns.BagGridWidth())
        title:ClearAllPoints(); title:SetPoint("TOPLEFT", pad, -Sp("title"))
        freeText:ClearAllPoints(); freeText:SetPoint("LEFT", title, "RIGHT", Sp("freeGap"), 0)
        money:ClearAllPoints(); money:SetPoint("BOTTOMLEFT", pad, Sp("money"))
        note:ClearAllPoints(); note:SetPoint("TOPLEFT", pad, -Sp("head") - Sp("noteGap"))
        note:SetWidth(win:GetWidth() - pad * 2)   -- (plain: our own window)
        close:ClearAllPoints(); close:SetPoint("TOPRIGHT", -Sp("close"), -Sp("close"))
        sortBtn:ClearAllPoints(); sortBtn:SetPoint("RIGHT", close, "LEFT", -Sp("buttonGap"), 0)
        viewBtn:ClearAllPoints(); viewBtn:SetPoint("RIGHT", sortBtn, "LEFT", -Sp("buttonGap"), 0)
        if extraBtn then extraBtn:ClearAllPoints(); extraBtn:SetPoint("BOTTOMRIGHT", -Sp("extraX"), Sp("extraY")) end
        search:ClearAllPoints(); search:SetPoint("TOPLEFT", pad, -Sp("row"))
        local prev, used = nil, 0
        for _, r in ipairs(rowButtons) do
            local b, gap = r[1], prev and Sp("rowGap") or Sp("searchGap")
            b:ClearAllPoints()
            b:SetPoint("LEFT", prev or search, "RIGHT", gap, 0)
            used = used + r[2] + gap
            prev = b
        end
        if prev then search:SetWidth(math.max(80, math.min(180, win:GetWidth() - pad * 2 - used))) end   -- (plain: our own window)
        win.suiRow.used = used
        if slotRow then slotRow:ClearAllPoints(); slotRow:SetPoint("TOPLEFT", pad, -Sp("slots")) end
    end
    PlaceChrome()

    -- Slots ---------------------------------------------------------------------------------
    local slots, headers, overlay = {}, {}, nil

    local function ShowTip(b)
        GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
        GameTooltip:SetBagItem(b.bag, b.slot)
        GameTooltip:Show()
        if ns.TipCompare then ns:TipCompare(b) end            -- (14.5) Shift compares it with what you wear, as the game's bags do
    end

    local OpenPicker                 -- defined further down: the "put this item in a category" list

    -- Using an item. The game lets add-ons do this only through a secure button, so one such button
    -- ("overlay") is kept on top of whichever slot the mouse is over, and it does the using. It can
    -- only be moved outside combat. A right-click that lands on a plain slot instead - the overlay
    -- was elsewhere, or a fight is on - must never try to use the item itself: for anything with a
    -- "Use:" effect the game refuses and shows its "blocked from an action" box.
    local Attach, RightClick, MakeUse, SlotEnter, SlotLeave
    local lastWarned = -100
    local function HasUseEffect(b)
        local link = b.info and b.info.hyperlink
        if not link then return false end
        local get = C_Item.GetItemSpell
        if type(get) ~= "function" then return true end      -- can't tell: treat it as protected, which is always safe
        local ok, spell = pcall(get, link)
        return (not ok) or spell ~= nil
    end
    -- The roaming button must not stay fixed to a slot it is not being used on: whatever a secure
    -- button is anchored to, and whatever that is anchored to in turn (the slot, then this whole
    -- window), the game will not let an add-on show, hide or move during combat. Left attached, it
    -- would stop the bags opening and closing in a fight. So it lets go whenever it steps aside.
    -- Giving an item to a waiting spell (Disenchant...) is something the game only lets a secure button do.
    -- Just before a left-click, while such a spell waits, the slot's secure button gets a "/use bag slot"
    -- macro, the game's own way to hand the item over; at any other time it has no left-click action, so
    -- an ordinary click still picks the item up. (Not the secure "item" action: that would equip gear.)
    -- Attributes can't change in a fight, so in combat this stays as it was (spells like this aren't cast then).
    local function SpellPreClick(self, button, down)
        if button ~= "LeftButton" or InCombatLockdown() then return end
        local want = SpellWantsItem() and self.target and true or false
        if want then self.suiSpell = true end
        local kind = want and "macro" or nil
        if self:GetAttribute("type1") ~= kind then self:SetAttribute("type1", kind) end
        local text = want and ("/use " .. self.target.bag .. " " .. self.target.slot) or nil
        if self:GetAttribute("macrotext1") ~= text then self:SetAttribute("macrotext1", text) end
    end
    local function SpellPostClick(self, button, down)            -- true: this click went to the waiting spell
        if button ~= "LeftButton" or not self.suiSpell then return false end
        if not down then self.suiSpell = nil end
        return true
    end

    local function LetGo()
        if not overlay or InCombatLockdown() then return false end
        overlay:Hide()
        overlay:ClearAllPoints()
        overlay.target = nil
        return true
    end
    Attach = function(b)
        if b.suiUse then                                        -- this slot has a secure button of its own
            LetGo()
            return true
        end
        if not overlay or InCombatLockdown() then return false end
        if overlay.target == b and overlay:IsShown() then return true end
        overlay.target = b
        overlay:SetAttribute("item", b.bag .. " " .. b.slot)
        overlay:SetAttribute("macrotext2", "/use " .. b.bag .. " " .. b.slot)   -- (13.5.22: the right-click, see below)
        overlay:ClearAllPoints()
        overlay:SetAllPoints(b)
        overlay:Show()
        return true
    end
    RightClick = function(b)
        if ns.BagHandOver() then                                -- a vendor, the bank, mail...: sell it, store it, put it in
            C.UseContainerItem(b.bag, b.slot)
            return "handed"
        end
        if b.suiUse then return "secure" end                    -- (its own secure button takes the click, not this)
        if not HasUseEffect(b) then                          -- equip, sell, move to the bank: nothing protected about these
            C.UseContainerItem(b.bag, b.slot)
            return "used"
        end
        if InCombatLockdown() then
            if GetTime() - lastWarned > 30 then
                lastWarned = GetTime()
                ns:Print("The game doesn't let an add-on's bag window use an item during combat. Put it on an action bar, or use it before the fight.")
            end
            return "combat"
        end
        Attach(b)                                            -- the secure button is on this slot now: the next click uses the item
        return "attached"
    end
    ns.bagTest = ns.bagTest or {}
    ns.bagTest[cfg.name] = { RightClick = function(b) return RightClick(b) end, Attach = function(b) return Attach(b) end,
                             overlay = function() return overlay end, LetGo = function() return LetGo() end }
    ns.bagTest[cfg.name].SpellPreClick, ns.bagTest[cfg.name].SpellPostClick = SpellPreClick, SpellPostClick

    local function LeftClick(b)
        local info = b.info
        local link = info and info.hyperlink
        -- a spell waiting for an item (Disenchant, an enchant, a sharpening stone, Pick Lock...): the slot's
        -- secure button gives it the item (see SpellPreClick); an add-on may not do that itself, and
        -- picking the item up instead would be wrong, so a plain click does nothing here
        if SpellWantsItem() then return end
        if info and info.itemID and IsAltKeyDown and IsAltKeyDown() then       -- Alt-click: choose a category for this item
            OpenPicker(b)
            return
        end
        if link and IsModifiedClick and IsModifiedClick() and HandleModifiedItemClick and HandleModifiedItemClick(link) then return end
        -- shift-click a stack to split it: the game's own split box opens, and the split-off part lands on the cursor
        local n = info and info.stackCount
        if n and n > 1 and not info.isLocked and IsModifiedClick and IsModifiedClick("SPLITSTACK") and C.SplitContainerItem then
            b.SplitStack = function(_, amount) C.SplitContainerItem(b.bag, b.slot, amount) end
            if StackSplitFrame and StackSplitFrame.OpenStackSplitFrame then
                StackSplitFrame:OpenStackSplitFrame(n, b, "BOTTOMLEFT", "TOPLEFT")
                return
            end
        end
        C.PickupContainerItem(b.bag, b.slot)
    end
    ns.bagTest[cfg.name].LeftClick = LeftClick

    local function Matches(b)
        if query == "" then return true end
        local info = b.info
        if not info then return false end
        local name = type(info.hyperlink) == "string" and info.hyperlink:match("%[(.-)%]") or ""
        if name:lower():find(query, 1, true) then return true end
        if GetInstant and info.itemID then
            local _, itype, isub = GetInstant(info.itemID)
            if type(itype) == "string" and itype:lower():find(query, 1, true) then return true end
            if type(isub) == "string" and isub:lower():find(query, 1, true) then return true end
        end
        return false
    end

    SlotEnter = function(b)
        ShowTip(b)
        b.hl:Show()
        if b.isNew and C_NewItems and C_NewItems.RemoveNewItem then           -- looked at: no longer new
            pcall(C_NewItems.RemoveNewItem, b.bag, b.slot)
            b.isNew = false
            b.newDot:Hide()
        end
        Attach(b)                                            -- the roaming "use" button moves onto this slot
    end
    SlotLeave = function(b) GameTooltip:Hide(); b.hl:Hide() end

    -- Using items in combat (an option, off unless chosen) --------------------------------------------------
    -- The roaming button above cannot be moved during a fight, so in combat a slot has no way to use
    -- its item. With this option each slot instead carries a secure button of its own, fixed to it
    -- when the slot is made and never moved again, so it is there in combat too.
    --
    -- The price: the game does not let an add-on move, show or hide anything a secure button is fixed
    -- to during combat. So while you are fighting the bag window's arrangement is frozen: icons and
    -- counts keep up, but nothing changes place, and the window re-sorts itself when the fight ends.
    --
    -- And one check: on some clients, having secure buttons inside a window stops an add-on opening
    -- or closing that window in combat, which would be worse than what this fixes. If the game says
    -- the window has become protected, the buttons are taken off again and the roaming one is used.
    local secure, pendingLayout, abandoned = 0, false, nil
    local function CombatUse() return cfg.combatUse and ns.db.bagCombatUse and not abandoned and true or false end
    local function EachSlot(fn)
        for _, list in pairs(slots) do
            for _, b in pairs(list) do fn(b) end
        end
    end
    -- the secure buttons step aside for the right button while something is open to hand items to
    -- (attributes can only change outside a fight: in one, it waits for the end)
    local function RightToGame()
        if InCombatLockdown() then return end
        local value = (not ns.BagHandOver()) and "macro" or nil
        EachSlot(function(b) if b.suiUse and b.suiUse:GetAttribute("type2") ~= value then b.suiUse:SetAttribute("type2", value) end end)
        if overlay and overlay:GetAttribute("type2") ~= value then overlay:SetAttribute("type2", value) end
    end
    handListeners[#handListeners + 1] = RightToGame
    ns.bagTest[cfg.name].RightToGame = RightToGame
    local function TakeOff(reason)                           -- out of combat only
        if InCombatLockdown() then return false end
        EachSlot(function(b)
            if b.suiUse then
                pcall(function() b.suiUse:Hide(); b.suiUse:ClearAllPoints(); b.suiUse:SetParent(ns.hidden or UIParent) end)
                b.suiUse = nil
            end
            b.suiNeedUse = nil
        end)
        secure = 0
        if reason then abandoned = reason end
        return true
    end
    MakeUse = function(b)
        if b.suiUse or not CombatUse() then return end
        if InCombatLockdown() then b.suiNeedUse = true; return end           -- made in a fight: gets its button afterwards
        local ok, u = pcall(CreateFrame, "Button", nil, b, "SecureActionButtonTemplate")
        if not ok or type(u) ~= "table" then abandoned = "this client would not make a secure button"; return end
        u:SetAllPoints(b)
        u:SetFrameLevel((b:GetFrameLevel() or 1) + 3)
        u:RegisterForClicks("AnyUp", "AnyDown")
        u:RegisterForDrag("LeftButton")
        -- (13.5.22) the right-click is "/use bag slot", not the game's secure "item" action: that one hands an empty
        -- slot on with no name, and C_Item.IsEquippableItem(nil) is an error on WoW Forever. /use equips gear the same.
        u:SetAttribute("type2", "macro")
        u:SetAttribute("macrotext2", "/use " .. tostring(b.bag) .. " " .. tostring(b.slot))
        u:SetAttribute("item", tostring(b.bag) .. " " .. tostring(b.slot))      -- "bag slot": which item this button uses
        u.target = b
        if ns.BagHandOver() then u:SetAttribute("type2", nil) end
        u:SetScript("PreClick", SpellPreClick)
        u:SetScript("PostClick", function(self, button, down)
            if SpellPostClick(self, button, down) then return end
            if down then return end
            if button == "RightButton" then
                if self:GetAttribute("type2") == nil and ns.BagHandOver() then C.UseContainerItem(self.target.bag, self.target.slot) end
                return
            end
            if button ~= "LeftButton" then return end
            LeftClick(self.target)
        end)
        local function drag(self) C.PickupContainerItem(self.target.bag, self.target.slot) end
        u:SetScript("OnDragStart", drag)
        u:SetScript("OnReceiveDrag", drag)
        u:SetScript("OnEnter", function(self) SlotEnter(self.target) end)
        u:SetScript("OnLeave", function(self) SlotLeave(self.target) end)
        b.suiUse, b.suiNeedUse = u, nil
        secure = secure + 1
        if secure == 1 then                                  -- the check described above, once
            local okp, protected = pcall(win.IsProtected, win)
            if okp and protected then
                TakeOff("on this client a window holding secure buttons cannot be opened in combat, so the roaming button is used instead")
            end
        end
    end
    local function BagUseState()
        if not cfg.combatUse then return nil end
        if abandoned then return "not possible (" .. abandoned .. ")" end
        if not ns.db.bagCombatUse then return "off (switch on \"Bags: use items in combat\" in Bags and items › Bags and bank to try it)" end
        return secure > 0 and ("on: " .. secure .. " slots each have their own secure button") or "on, waiting for the bags to be drawn"
    end
    if cfg.combatUse then ns.BagUseState = BagUseState end
    ns.bagTest[cfg.name].win = win
    ns.bagTest[cfg.name].secure = function() return secure end
    ns.bagTest[cfg.name].slots = function() return slots end

    local function GetSlot(bag, slot)
        slots[bag] = slots[bag] or {}
        local b = slots[bag][slot]
        if b then return b end
        b = CreateFrame("Button", nil, win)
        b:SetSize(SIZE, SIZE)
        b.bag, b.slot = bag, slot
        b.bg = b:CreateTexture(nil, "BACKGROUND")
        b.bg:SetAllPoints()
        b.bg:SetTexture(ns.FLAT)
        ns:Paint(b.bg, "SetVertexColor", "bg3", 0.9)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetPoint("TOPLEFT", 1, -1)
        b.icon:SetPoint("BOTTOMRIGHT", -1, 1)
        b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        b.hl = b:CreateTexture(nil, "OVERLAY")
        b.hl:SetAllPoints()
        b.hl:SetTexture(ns.FLAT)
        b.hl:SetVertexColor(1, 1, 1, 0.2)
        b.hl:Hide()
        b.qualityTint = b:CreateTexture(nil, "ARTWORK", nil, 2)  -- (15.0) bagQualityTint: the quality colour washing up from the foot
        b.qualityTint:SetPoint("TOPLEFT", b.icon, "TOPLEFT")
        b.qualityTint:SetPoint("BOTTOMRIGHT", b.icon, "BOTTOMRIGHT")
        b.qualityTint:SetTexture(ns.FLAT)
        b.qualityTint:Hide()
        local ok, cd = pcall(CreateFrame, "Cooldown", nil, b, "CooldownFrameTemplate")
        if ok and cd then cd:SetAllPoints(b.icon); b.cd = cd end
        local layer = CreateFrame("Frame", nil, b)
        layer:SetAllPoints()
        layer:SetFrameLevel(b:GetFrameLevel() + 4)
        b.count = ns:NewText(layer, 11, "RIGHT")
        b.count:SetPoint("BOTTOMRIGHT", -2, 2)
        b.ilvl = ns:NewText(layer, 10, "LEFT")
        b.ilvl:SetPoint("TOPLEFT", 2, -2)
        b.ilvl:SetTextColor(1, 0.82, 0)
        b.bind = ns:NewText(layer, 9, "RIGHT")               -- "BoE": gear that will bind when worn, and has not yet
        b.bind:SetPoint("TOPRIGHT", -2, -2)                  -- (top right: the other three corners are taken)
        b.listLine = b:CreateTexture(nil, "OVERLAY")         -- a line along the bottom: gold = always sold, green = never sold
        b.listLine:SetTexture(ns.FLAT)
        b.listLine:SetHeight(2)
        b.listLine:SetPoint("BOTTOMLEFT", 1, 1)
        b.listLine:SetPoint("BOTTOMRIGHT", -1, 1)
        b.listLine:Hide()
        b.junk = layer:CreateTexture(nil, "OVERLAY")         -- a coin: "sell junk" would sell this
        b.junk:SetSize(12, 12)
        b.junk:SetPoint("TOPLEFT", 1, -1)
        b.junk:SetTexture("Interface\\Icons\\INV_Misc_Coin_01")
        b.junk:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        b.junk:Hide()
        b.sellHint = layer:CreateTexture(nil, "OVERLAY")     -- Sell now / Hold / Vendor it (SellHints.lua), as a small square
        b.sellHint:SetSize(10, 10)
        b.sellHint:SetPoint("BOTTOMLEFT", 2, 2)
        b.sellHint:Hide()
        b.bind:SetTextColor(0.45, 0.95, 0.55)
        if b.bind.SetShadowOffset then b.bind:SetShadowOffset(1, -1); b.bind:SetShadowColor(0, 0, 0, 1) end
        b.upgrade = ns:NewText(layer, 13, "LEFT")                            -- a green arrow on gear better than what you wear
        b.upgrade:SetPoint("BOTTOMLEFT", 1, 1)
        b.upgrade:SetText("|cff33ff55^|r")
        b.upgrade:Hide()
        b.newDot = layer:CreateTexture(nil, "OVERLAY")                      -- marks an item you just picked up
        b.newDot:SetSize(7, 7)
        b.newDot:SetPoint("TOP", 0, -2)                                       -- (top middle: "BoE" or "Set" may be in the right corner)
        b.newDot:SetTexture(ns.FLAT)
        ns:Paint(b.newDot, "SetVertexColor", "@accent", 1)
        b.newDot:Hide()
        if ns.StarcutNewMark then ns:StarcutNewMark(b.newDot) end           -- (14.0, Starcut: a star in the accent)
        ns:AddBorder(b, 0, 0, 0, 1, 0)
        ns:StarcutFacet(b, { icon = b.icon, also = { b.bg, b.hl, b.qualityTint }, cooldown = b.cd, ownRim = true, bag = true })   -- (Starcut: cut like a gem; 15.5: the bag slot skin)
        if ns.BagSkinSlot then ns.BagSkinSlot(b) end                        -- (15.5, idea 150) a family's edge with that skin

        b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        b:RegisterForDrag("LeftButton")
        b:SetScript("OnClick", function(self, button)
            if button == "LeftButton" then LeftClick(self) else RightClick(self) end
        end)
        b:SetScript("OnDragStart", function(self) C.PickupContainerItem(self.bag, self.slot) end)
        b:SetScript("OnReceiveDrag", function(self) C.PickupContainerItem(self.bag, self.slot) end)
        b:SetScript("OnEnter", SlotEnter)
        b:SetScript("OnLeave", SlotLeave)
        slots[bag][slot] = b
        MakeUse(b)                                           -- (only when "use items in combat" is on)
        return b
    end

    pcall(function()
        overlay = CreateFrame("Button", cfg.name .. "Use", UIParent, "SecureActionButtonTemplate")
        overlay:SetFrameStrata("HIGH")
        overlay:SetFrameLevel(win:GetFrameLevel() + 30)
        overlay:RegisterForClicks("AnyUp", "AnyDown")
        overlay:RegisterForDrag("LeftButton")
        overlay:SetAttribute("type2", "macro")
        overlay:Hide()
        overlay:SetScript("PreClick", SpellPreClick)
        overlay:SetScript("PostClick", function(self, button, down)
            if SpellPostClick(self, button, down) then return end
            if down or not self.target then return end
            if button == "RightButton" then
                if self:GetAttribute("type2") == nil and ns.BagHandOver() then C.UseContainerItem(self.target.bag, self.target.slot) end
                return
            end
            if button ~= "LeftButton" then return end
            LeftClick(self.target)
        end)
        local function drag(self) if self.target then C.PickupContainerItem(self.target.bag, self.target.slot) end end
        overlay:SetScript("OnDragStart", drag)
        overlay:SetScript("OnReceiveDrag", drag)
        overlay:SetScript("OnEnter", function(self) if self.target then ShowTip(self.target); self.target.hl:Show() end end)
        overlay:SetScript("OnLeave", function(self) GameTooltip:Hide(); if self.target then self.target.hl:Hide() end end)
    end)

    -- Row of bag slots. On the bag window these are your equipped bags; on the bank window they are the
    -- bank tabs (each tab holds one bag), with a "+" to buy the next tab. Hover one to light up its
    -- slots, click to pick the bag up, drop a bag on it to place or swap.
    local slotBtns, buyBtn = {}, nil                  -- (slotRow: declared with PlaceChrome)
    local sock = cfg.sockets                          -- bank only: { container = id of the "tab sockets" container }
    local function InvID(bag)
        if bag == 0 or not C.ContainerIDToInventoryID then return nil end
        local ok, id = pcall(C.ContainerIDToInventoryID, bag)
        return ok and id or nil
    end
    local function BankType() return Enum and Enum.BankType and Enum.BankType.Character end
    local function Purchased()
        if C_Bank and C_Bank.FetchNumPurchasedBankTabs and BankType() ~= nil then
            local ok, n = pcall(C_Bank.FetchNumPurchasedBankTabs, BankType())
            if ok and type(n) == "number" then return n end
        end
        return #BAGS
    end
    local function BuildSlotRow()
        slotRow = CreateFrame("Frame", nil, win)
        slotRow:SetSize((#BAGS + 1) * 38, 36)
        slotRow:SetPoint("TOPLEFT", Sp("pad"), -Sp("slots"))
        for i, bag in ipairs(BAGS) do
            local sb = CreateFrame("Button", nil, slotRow)
            sb:SetSize(34, 34)
            sb:SetPoint("LEFT", (i - 1) * 38, 0)
            sb.bag, sb.index = bag, i
            sb.bg = sb:CreateTexture(nil, "BACKGROUND")
            sb.bg:SetAllPoints()
            sb.bg:SetTexture(ns.FLAT)
            ns:Paint(sb.bg, "SetVertexColor", "bg3", 0.9)
            sb.icon = sb:CreateTexture(nil, "ARTWORK")
            sb.icon:SetPoint("TOPLEFT", 1, -1)
            sb.icon:SetPoint("BOTTOMRIGHT", -1, 1)
            sb.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            sb.count = ns:NewText(sb, 10, "RIGHT")
            sb.count:SetPoint("BOTTOMRIGHT", -2, 2)
            ns:AddBorder(sb, th.accent[1], th.accent[2], th.accent[3], 0.8, 0)
            local function swap(self)
                if sock then
                    pcall(C.PickupContainerItem, sock.container, self.index)      -- picks the tab's bag up, or places the bag you hold
                    dirty = true
                    return
                end
                local inv = InvID(self.bag)
                if not inv then return end
                if CursorHasItem and CursorHasItem() then
                    if PutItemInBag then PutItemInBag(inv) end
                elseif PickupBagFromSlot then
                    PickupBagFromSlot(inv)
                end
            end
            sb:SetScript("OnClick", swap)
            sb:SetScript("OnReceiveDrag", swap)
            sb:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                if sock then
                    if not (self.filled and pcall(GameTooltip.SetBagItem, GameTooltip, sock.container, self.index)) then
                        GameTooltip:SetText(format(ns:Tr(self.filled and "Bank tab %d" or "Bank tab %d (empty: drop a bag here)"), self.index))
                    end
                elseif self.bag == 0 then
                    GameTooltip:SetText(type(BACKPACK_TOOLTIP) == "string" and BACKPACK_TOOLTIP or "Backpack")
                else
                    local inv = InvID(self.bag)
                    if not (inv and pcall(GameTooltip.SetInventoryItem, GameTooltip, "player", inv)) or not self.filled then
                        GameTooltip:SetText(ns:Tr(self.bag == cfg.reagent and "Reagent bag slot (empty)" or "Bag slot (empty)"))
                    end
                end
                if ns.BagSlotTipLine then ns:BagSlotTipLine(GameTooltip, self) end      -- (14.5) how full it is
                GameTooltip:Show()
                for _, bagSlots in pairs(slots) do
                    for _, b in pairs(bagSlots) do b:SetAlpha(b.bag == self.bag and 1 or 0.2) end
                end
            end)
            sb:SetScript("OnLeave", function()
                GameTooltip:Hide()
                for _, bagSlots in pairs(slots) do
                    for _, b in pairs(bagSlots) do b:SetAlpha(Matches(b) and 1 or 0.2) end
                end
            end)
            slotBtns[i] = sb
        end
        if sock and C_Bank and C_Bank.PurchaseBankTab and BankType() ~= nil then
            -- (14.0.1) Buying a tab is the game's own action (C_Bank.PurchaseBankTab is kept from add-ons: calling it was
            -- blocked, with the game's "only available to the Blizzard UI" message). + shows the game's own bank window
            -- beside ours, where its Purchase button buys it.
            buyBtn = ns:CreateButton(slotRow, "+", 34, 34, function()
                if InCombatLockdown() then ns:Print("Not during a fight."); return end
                if ns.ShowGameBank then ns.ShowGameBank() end
                ns:Print("Buy the tab with the Purchase button in the game's bank window.")
                -- (14.5) a ring of ours round that button, once the game's window has drawn it
                if ns.BankPointAtPurchase then ns:After(0.2, function() ns:BankPointAtPurchase(Purchased()) end) end
            end)
            buyBtn:HookScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetText(ns:Tr("Buy another bank tab"))
                GameTooltip:AddLine(ns:Tr("Each tab holds one bag."), 1, 1, 1)
                local cost = ns.BankTabCost and ns.BankTabCost()            -- (14.5) what it costs
                if cost and cost > 0 then GameTooltip:AddLine(format(ns:Tr("Costs %s."), ns:Coins(cost)), 1, 1, 1) end
                GameTooltip:Show()
            end)
            buyBtn:HookScript("OnLeave", function() GameTooltip:Hide() end)
        end
    end
    local function RefreshSlotRow()
        if not slotRow then BuildSlotRow() end
        local owned = sock and Purchased() or #slotBtns
        for i, sb in ipairs(slotBtns) do
            if i > owned then
                sb:Hide()
            else
                local tex
                if sock then
                    local ok, info = pcall(C.GetContainerItemInfo, sock.container, i)
                    tex = ok and type(info) == "table" and info.iconFileID or nil
                elseif sb.bag == 0 then
                    tex = "Interface\\Buttons\\Button-Backpack-Up"
                else
                    local inv = InvID(sb.bag)
                    tex = inv and GetInventoryItemTexture and GetInventoryItemTexture("player", inv)
                end
                local n = tonumber(C.GetContainerNumSlots(sb.bag)) or 0
                sb.filled = (tex or n > 0) and true or false
                if tex then sb.icon:SetTexture(tex); sb.icon:Show() else sb.icon:Hide() end
                sb.count:SetText(n > 0 and n or "")
                if ns.BagSlotFill then                                   -- (14.5) a bar as full as the bag; a profession bag's trade icon
                    local free, family = ns.BagFreeAndFamily(sb.bag)
                    ns:BagSlotFill(sb, n, free, family)
                end
                sb:Show()
            end
        end
        if buyBtn then
            local can = true
            if C_Bank.CanPurchaseBankTab then
                local ok, v = pcall(C_Bank.CanPurchaseBankTab, BankType())
                can = ok and v and true or false
            end
            if can and owned < #slotBtns then
                buyBtn:ClearAllPoints()
                buyBtn:SetPoint("LEFT", slotRow, "LEFT", owned * 38, 0)
                buyBtn:Show()
            else
                buyBtn:Hide()
            end
        end
        slotRow:Show()
    end
    function win.ToggleSlots()
        local show = not SlotsShown()
        if slotsKey then ns.db[slotsKey] = show end
        if not show and slotRow then slotRow:Hide() end
        dirty = true
    end
    ns.bagTest[cfg.name].slotsShown = SlotsShown
    ns.bagTest[cfg.name].slotRow = function() return slotRow end

    local function Refresh(b)
        local info = C.GetContainerItemInfo(b.bag, b.slot)
        b.info = info
        b.ilvl:SetText("")
        local tag = ns:BindTag(info)
        if tag == "" and info and ns.BagBindMark then tag = ns:BagBindMark(info) end      -- (14.5) account-bound, soulbound
        b.bind:SetText(tag)
        if info and ns.db.bagSetMark and ns.InGearSet and ns:InGearSet(info.itemID or info.hyperlink) then b.bind:SetText("|cff66ccff" .. ns:Tr("Set") .. "|r") end
        local listed = info and ns:ItemListState(info.itemID or info.hyperlink)
        if listed == "sell" then b.listLine:SetVertexColor(1, 0.82, 0.2, 1); b.listLine:Show()
        elseif listed == "keep" then b.listLine:SetVertexColor(0.35, 0.9, 0.45, 1); b.listLine:Show()
        else b.listLine:Hide() end
        local upgrade = false
        local r, g, bl = ns:T("border")
        ns:QualityPips(b, nil)                                   -- (an emptied slot loses its dots)
        if info then
            b.icon:SetTexture(info.iconFileID)
            b.icon:Show()
            if b.icon.SetDesaturated then b.icon:SetDesaturated(info.isLocked and true or false) end
            local n = info.stackCount
            b.count:SetText((n and n > 1) and n or "")
            local q = info.quality
            local c = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
            if c and q > 1 then r, g, bl = ns.ThemeQuality(c.r, c.g, c.b) elseif q == 0 then r, g, bl = 0.45, 0.45, 0.45 end
            ns:QualityPips(b, q)
            if GetInstant and info.itemID then
                local _, _, _, _, _, classID = GetInstant(info.itemID)
                if (classID == 2 or classID == 4) and C_Item and C_Item.GetDetailedItemLevelInfo and info.hyperlink then
                    local lvl = C_Item.GetDetailedItemLevelInfo(info.hyperlink)
                    if lvl and lvl > 1 then b.ilvl:SetText(lvl) end
                    upgrade = ns.IsUpgrade and ns:IsUpgrade(info.hyperlink, lvl) or false
                end
            end
            if b.cd and C.GetContainerItemCooldown then
                local start, dur = C.GetContainerItemCooldown(b.bag, b.slot)
                pcall(b.cd.SetCooldown, b.cd, start, dur)
            end
        else
            b.icon:Hide()
            b.count:SetText("")
            if b.cd then b.cd:Hide() end
        end
        local junk = false
        if info and ns.db.bagJunkIcon and type(info.hyperlink) == "string" and not info.hasNoValue then
            local okJ, price = pcall(function() return (select(11, ns:GetItemInfo(info.hyperlink))) end)
            junk = okJ and ns:ShouldSell(info.hyperlink, info.quality, price) or false
        end
        if junk then
            b.junk:Show()
            b.ilvl:SetText("")                               -- (the coin takes that corner; the level of junk is no loss)
        else
            b.junk:Hide()
        end
        b.suiBorder:SetBackdropBorderColor(r, g, bl, 1)
        if b.qualityTint and ns.BagQualityTint15 then ns.BagQualityTint15(b.qualityTint, info and info.quality, r, g, bl) end   -- (15.0)
        if b.scFacetRim then                                 -- (Starcut: the cut rim takes the quality color; junk and gray items dimmed, 14.0)
            b.scFacetRim:SetVertexColor(r, g, bl, ns.StarcutRimAlpha and ns.StarcutRimAlpha(junk or (info and info.quality == 0)) or 1)
        end
        if upgrade then b.upgrade:Show() else b.upgrade:Hide() end
        local hint                                           -- (the tooltip says it in words; never over the coin or the arrow)
        if info and ns.db.sellHints and not junk and not upgrade and ns.SellHintFor and type(info.itemID) == "number" then
            local okH, kind = pcall(ns.SellHintFor, info.itemID, info.isBound)
            hint = okH and ns.SELL_HINT_COLOR[kind or ""]
        end
        if hint then b.sellHint:SetColorTexture(hint[1], hint[2], hint[3], 1); b.sellHint:Show() else b.sellHint:Hide() end
        b:SetAlpha(Matches(b) and 1 or 0.2)
        local isNew = false
        if info and C_NewItems and C_NewItems.IsNewItem then
            local ok, v = pcall(C_NewItems.IsNewItem, b.bag, b.slot)
            isNew = ok and v and true or false
        end
        b.isNew = isNew
        if isNew then b.newDot:Show() else b.newDot:Hide() end
        if ns.BagNewGlow then ns:BagNewGlow(b, isNew, info) end       -- (14.5) a new item glows once, then keeps its dot
        if rawget(b, "suiFamMark") then b.suiFamMark:Hide() end         -- (a free slot's profession mark: set again by the layout)
    end

    local function Category(info, bag, slot)
        local custom = info.itemID and ns.db.bagAssign[info.itemID]
        if type(custom) == "string" and custom ~= "" then return custom, true end      -- your own category wins
        local layout = ns.db.bagLayout15                                                -- (15.5, idea 82) the layout preset
        if layout == "age" and ns.BagAgeSectionNow155 then
            local okA, age = pcall(ns.BagAgeSectionNow155, info)
            if okA and type(age) == "string" then return age end
        end
        if layout ~= "type" and ns.BagRuleFor then
            local okR, ruled = pcall(ns.BagRuleFor, ns, info)                            -- then your bag rules
            if okR and type(ruled) == "string" and ruled ~= "" then return ruled, true end
        end
        if info.quality == 0 then return "Junk" end
        local classID
        if GetInstant and info.itemID then classID = select(6, GetInstant(info.itemID)) end
        if classID == 2 or classID == 4 then return "Equipment" end
        if classID == 0 then return "Consumables" end
        if classID == 12 then return "Quest" end
        if classID == 7 or classID == 5 or classID == 3 or classID == 9 or classID == 8 then return "Trade Goods" end
        if bag and ns.BagAutoSectionFor then                          -- (14.5) the game's quest flag, a crafting reagent
            local auto = ns:BagAutoSectionFor(bag, slot, info)
            if auto then return auto end
        end
        return "Other"
    end

    -- (14.5) A heading is a button: drag it onto another to move its section there (BagShopMail.lua).
    local headOrder = { headers = headers, redraw = function() dirty = true end }
    local function Header(i, text, y, section)
        local h = headers[i]
        if not h then
            h = ns:BagSectionHeader(win, headOrder)
            headers[i] = h
        end
        h.section = section
        h:EnableMouse(section ~= nil)                         -- (the Free heading lets a drag move the window)
        h:ClearAllPoints()
        h:SetPoint("TOPLEFT", win, "TOPLEFT", Sp("pad"), y)
        h:SetWidth(win:GetWidth() - Sp("pad") * 2)   -- (plain: our own window)
        h.text:SetText(text)
        h:Show()
        return y - Sp("header")
    end
    ns.bagTest[cfg.name].order = headOrder

    local function Place(list, y)
        local pad, step = Sp("pad"), SIZE + Sp("slotGap")
        for i, b in ipairs(list) do
            local col, row = (i - 1) % COLS, math.floor((i - 1) / COLS)
            b:ClearAllPoints()
            b:SetPoint("TOPLEFT", win, "TOPLEFT", pad + col * step, y - row * step)
            b:Show()
        end
        return y - math.ceil(#list / COLS) * step - Sp("section")
    end

    local function Layout()
        if InCombatLockdown() and (secure > 0 or ns:Locked(win)) then   -- frozen: keep what each slot shows up to date, move nothing
            pendingLayout = true
            EachSlot(function(b) if b:IsShown() then Refresh(b) end end)
            if cfg.money then money:SetText(ns:SafeCoins(GetMoney())) end
            return
        end
        if secure > 0 and not CombatUse() then TakeOff() end                 -- the option was switched off
        PlaceChrome()                                                        -- (17.0: 16.x's spacing or 17.0's grid)
        local groups, all = {}, {}
        local customNames, customSeen = {}, {}
        for _, k in ipairs(ORDER) do groups[k] = {} end
        local total, used = 0, 0
        local freeN, freeR, firstN, firstR = 0, 0, nil, nil
        local famFree, famOrder = {}, {}                     -- (14.5) a profession bag's free slots apart: { family = { n, first } }

        -- (15.5, idea 99) the keyring too, as its own section (bagKeyring); its empty slots are neither shown nor counted
        local keyBag = cfg.keyring and ns.db.bagKeyring and cfg.keyring or nil
        local bagsNow = BAGS
        if keyBag then
            bagsNow = {}
            for i, v in ipairs(BAGS) do bagsNow[i] = v end
            bagsNow[#bagsNow + 1] = keyBag
        elseif cfg.keyring and slots[cfg.keyring] then
            for _, b in pairs(slots[cfg.keyring]) do b:Hide() end
        end
        for _, bag in ipairs(bagsNow) do
            local n
            if bag == keyBag then local okK, k = pcall(C.GetContainerNumSlots, bag); n = okK and tonumber(k) or 0
            else n = tonumber(C.GetContainerNumSlots(bag)) or 0 end
            local family = 0
            if bag ~= 0 and bag ~= cfg.reagent and bag ~= keyBag and ns.BagFreeAndFamily then
                local _, fam = ns.BagFreeAndFamily(bag)
                if fam and fam > 0 and ns.BagFamilyIcon(fam) then family = fam end
            end
            for slot = 1, n do
                local b = GetSlot(bag, slot)
                if not b.suiUse then MakeUse(b) end             -- (a slot made during a fight, or the option just switched on)
                Refresh(b)
                b:Hide()
                if bag == keyBag and not b.info then
                    -- (an empty key slot)
                elseif bag == keyBag then
                    all[#all + 1] = b
                    table.insert(groups["Keys"], b)
                else
                total = total + 1
                all[#all + 1] = b
                if b.info then
                    used = used + 1
                    local name, isCustom = Category(b.info, b.bag, b.slot)
                    if not groups[name] then groups[name] = {} end
                    if isCustom and not customSeen[name] then customSeen[name] = true; customNames[#customNames + 1] = name end
                    table.insert(groups[name], b)
                elseif bag == cfg.reagent then
                    freeR = freeR + 1; firstR = firstR or b
                elseif family > 0 then
                    local f = famFree[family]
                    if not f then f = { 0, b }; famFree[family] = f; famOrder[#famOrder + 1] = family end
                    f[1] = f[1] + 1
                else
                    freeN = freeN + 1; firstN = firstN or b
                end
                end
            end
            if slots[bag] then                      -- a bag was removed or swapped for a smaller one
                for s = n + 1, #slots[bag] do slots[bag][s]:Hide() end
            end
        end

        for _, h in ipairs(headers) do h:Hide() end
        local showSlots = SlotsShown()
        if showSlots then RefreshSlotRow() elseif slotRow then slotRow:Hide() end
        local y, hi = -Sp("head") - (showSlots and Sp("strip") or 0), 0
        if total == 0 and cfg.emptyNote then
            note:SetText(ns:Tr(cfg.emptyNote))
            note:Show()
            y = y - 44
        else
            note:Hide()
            if ns.db[gridKey] then
                y = Place(all, y)
            else
                table.sort(customNames, function(a, b)
                    local ra, rb = ns.BagRuleRank and ns.BagRuleRank(a) or 1000, ns.BagRuleRank and ns.BagRuleRank(b) or 1000
                    if ra ~= rb then return ra < rb end
                    return a < b
                end)
                local order = {}
                for _, k in ipairs(customNames) do order[#order + 1] = k end       -- your categories first: your rules' order, then A to Z
                for _, k in ipairs(ORDER) do
                    if not customSeen[k] then order[#order + 1] = k end
                end
                order = ns.BagSectionApplyOrder(order, ns.db.bagSectionOrder)       -- (14.5) the order you dragged them into
                if ns.BagLayoutOrder155 then order = ns.BagLayoutOrder155(order, ns.db.bagLayout15) end   -- (15.5) by age: the age sections first
                local shown = {}
                for _, k in ipairs(order) do
                    local list = groups[k] or {}
                    if #list > 0 then
                        table.sort(list, function(a, b)
                            local wl = ns.BagWorthLess and ns.BagWorthLess(a.info, b.info)     -- (14.5) dearest first, when bagSortBy says so (EconomyMarket.lua)
                            if wl ~= nil then return wl end
                            local qa, qb = a.info.quality or 0, b.info.quality or 0
                            if qa ~= qb then return qa > qb end
                            local ia, ib = a.info.itemID or 0, b.info.itemID or 0
                            if ia ~= ib then return ia < ib end
                            if a.bag ~= b.bag then return a.bag < b.bag end
                            return a.slot < b.slot
                        end)
                        hi = hi + 1
                        shown[#shown + 1] = k
                        y = Header(hi, ns:Tr(k) .. "  |cff9c8c6c" .. #list .. "|r", y, k)
                        y = Place(list, y)
                    end
                end
                headOrder.shown = shown
                -- free space: one drop slot per bag type, showing how many are left
                local freeList = {}
                if firstN then firstN.count:SetText(freeN); freeList[#freeList + 1] = firstN end
                if firstR then firstR.count:SetText(freeR); freeList[#freeList + 1] = firstR end
                local freeF = 0
                for _, fam in ipairs(famOrder) do                    -- (14.5) one per profession bag kind, with its trade's icon
                    local f = famFree[fam]
                    f[2].count:SetText(f[1])
                    ns:BagFreeFamilyMark(f[2], fam)
                    freeList[#freeList + 1] = f[2]
                    freeF = freeF + f[1]
                end
                if #freeList > 0 then
                    hi = hi + 1
                    y = Header(hi, ns:Tr("Free") .. "  |cff9c8c6c" .. (freeN + freeR + freeF) .. "|r", y)
                    y = Place(freeList, y)
                end
            end
        end
        win:SetHeight(-y + Sp("footer"))
        freeText:SetText(used .. " / " .. total)
        if extraBtn and cfg.extra.visible then                    -- e.g. "Sell junk" only while a vendor is open
            if cfg.extra.visible() then extraBtn:Show() else extraBtn:Hide() end
        end
        if cfg.money then
            money:SetText(ns:SafeCoins(GetMoney()))
        end
    end

    search:HookScript("OnTextChanged", function(self)
        local t = self:GetText()
        query = type(t) == "string" and t:lower() or ""
        for _, bagSlots in pairs(slots) do
            for _, b in pairs(bagSlots) do b:SetAlpha(Matches(b) and 1 or 0.2) end
        end
    end)

    -- Category picker (Alt-click an item) ---------------------------------------------------------
    local picker
    OpenPicker = function(b)
        if not picker then
            picker = CreateFrame("Frame", nil, UIParent, ns.template)
            picker:SetFrameStrata("DIALOG")
            picker:SetBackdrop(ns.BACKDROP)
            ns:Paint(picker, "SetBackdropColor", "window", 0.97)
            ns:Paint(picker, "SetBackdropBorderColor", "@border", 1)
            ns:Dress(picker, true)
            picker:EnableMouse(true)
            picker.title = ns:NewText(picker, 11, "LEFT")
            picker.title:SetPoint("TOPLEFT", 8, -8)
            picker.title:SetWidth(184)
            ns:Paint(picker.title, "SetTextColor", "dim")
            picker.input = ns:CreateEditBox(picker, 184, 22, "New category name, then Enter")
            picker.input:SetPoint("TOPLEFT", 8, -26)
            picker.input:SetScript("OnEnterPressed", function(self)
                local name = self:GetText()
                name = type(name) == "string" and strtrim(name) or ""
                if name ~= "" and picker.itemID then
                    ns.db.bagAssign[picker.itemID] = name:sub(1, 24)
                    dirty = true
                end
                self:SetText("")
                picker:Hide()
            end)
            picker.input:SetScript("OnEscapePressed", function() picker:Hide() end)
            -- the two lists that correct "sell junk": each button switches this item on or off its list
            local function ListButton(kind, text, tip)
                local btn = ns:CreateButton(picker, text, 90, 20, function()
                    if not picker.itemID then return end
                    ns:SetItemList(picker.itemID, (ns:ItemListState(picker.itemID) ~= kind) and kind or nil)
                    picker.MarkLists()
                    dirty = true
                end)
                btn:HookScript("OnEnter", function(self)
                    GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
                    GameTooltip:SetText(ns:Tr(text))
                    GameTooltip:AddLine(ns:Tr(tip), 1, 1, 1, true)
                    GameTooltip:Show()
                end)
                btn:HookScript("OnLeave", function() GameTooltip:Hide(); picker.MarkLists() end)
                return btn
            end
            picker.sell = ListButton("sell", "Always sell", "Sold whenever junk is sold, whatever its color. Click again to take it off the list.")
            picker.keep = ListButton("keep", "Never sell", "Never sold automatically, even if it is gray. Click again to take it off the list.")
            picker.sell:SetPoint("BOTTOMLEFT", 8, 8)
            picker.keep:SetPoint("BOTTOMRIGHT", -8, 8)
            function picker.MarkLists()
                local state = picker.itemID and ns:ItemListState(picker.itemID)
                ns:Paint(picker.sell, "SetBackdropBorderColor", state == "sell" and "@accent" or "@border", 1)
                ns:Paint(picker.keep, "SetBackdropBorderColor", state == "keep" and "@accent" or "@border", 1)
            end
            picker.rows = {}
        end
        picker.itemID = b.info.itemID
        local label = type(b.info.hyperlink) == "string" and b.info.hyperlink:match("%[(.-)%]") or ns:Tr("this item")
        picker.title:SetText(format(ns:Tr("Category for %s"), label))

        local names, seen = {}, {}
        for _, name in pairs(ns.db.bagAssign) do
            if type(name) == "string" and not seen[name] then seen[name] = true; names[#names + 1] = name end
        end
        table.sort(names)
        names[#names + 1] = false                         -- last row: back to automatic sorting
        for i, name in ipairs(names) do
            local r = picker.rows[i]
            if not r then
                r = ns:CreateButton(picker, "", 184, 20, function(self)
                    ns.db.bagAssign[picker.itemID] = self.category or nil
                    dirty = true
                    picker:Hide()
                end)
                r:SetPoint("TOPLEFT", 8, -54 - (i - 1) * 22)
                picker.rows[i] = r
            end
            r.category = name or nil
            r.text:SetText(name or ns:Tr("Automatic"))
            r:Show()
        end
        for i = #names + 1, #picker.rows do picker.rows[i]:Hide() end
        picker:SetSize(200, 60 + #names * 22 + 30)
        picker.MarkLists()
        picker:ClearAllPoints()
        picker:SetPoint("TOPLEFT", b, "TOPRIGHT", 6, 0)
        picker:Show()
    end

    -- The slot under the mouse can change without the mouse moving (the bags re-sort after an item is
    -- used up, a fight ends), so look a few times a second rather than only when the mouse enters.
    local startUsePoll, stopUsePoll = ns:ScopedEvery(0.15, cfg.name .. " use button", function()
        if not overlay or InCombatLockdown() or not win:IsShown() then return end
        local ok, list = pcall(GetMouseFoci)
        local focus = ok and type(list) == "table" and list[1] or nil
        if not ns:Usable(focus) then return end
        if focus == overlay then
            local target = overlay.target
            if target and not (target:IsVisible() and target:IsMouseOver()) then LetGo() end      -- its slot moved away: step aside
        elseif focus.bag and focus.slot and slots[focus.bag] and slots[focus.bag][focus.slot] == focus then
            Attach(focus)
        end
    end)

    win:SetScript("OnShow", function()
        startUsePoll()
        if cfg.onShow then cfg.onShow() end
    end)
    win:SetScript("OnHide", function()
        stopUsePoll()
        if picker then picker:Hide() end
        LetGo()
        if cfg.onHide then cfg.onHide() end
        if cfg.isOpen() then pcall(cfg.close) end
    end)

    ns.bagTest[cfg.name].Layout = Layout
    ns.bagRefreshers = ns.bagRefreshers or {}
    ns.bagRefreshers[#ns.bagRefreshers + 1] = function() dirty = true end
    if ns.OnSpacing17 then ns.OnSpacing17("bag window: " .. tostring(cfg.name), function() dirty = true end) end   -- (laid out again, out of a fight)

    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "BAG_UPDATE_DELAYED", "ITEM_LOCK_CHANGED", "BAG_UPDATE_COOLDOWN", "PLAYER_MONEY", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    for _, e in ipairs(cfg.events or {}) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("BagWindow events", function(_, event)
        if event == "PLAYER_REGEN_DISABLED" then
            -- The roaming button can't follow the mouse in combat, and must not be left fixed to a slot
            -- (see LetGo). This event arrives just before the game's combat rules begin, so it is still allowed.
            if overlay then overlay:Hide(); overlay:ClearAllPoints(); overlay.target = nil end
            -- With a secure button on every slot, nothing may move once the fight starts: so arrange the
            -- window now, while that is still allowed, whether or not it is open.
            if CombatUse() and not InCombatLockdown() then pcall(Layout) end
        elseif event == "PLAYER_REGEN_ENABLED" then
            if pendingLayout or secure > 0 then pendingLayout = false; dirty = true end
        else
            dirty = true
        end
    end))

    local acc = 0
    ev:SetScript("OnUpdate", ns:Throttle(cfg.title .. " window", 0.05, function(_, e)
        local want = cfg.isOpen() and true or false
        if want ~= (win:IsShown() and true or false) and not ns:Locked(win) then      -- (if the game has it locked for this fight: afterwards)
            if want then dirty = true; win:Show() else win:Hide() end
        end
        acc = acc + e
        if acc < 0.1 then return end
        acc = 0
        if dirty and win:IsShown() then
            dirty = false
            Layout()
        end
    end))

    ns:RegisterMovable(win, cfg.key, cfg.title)
    if ns.BagPlaceRestore then                               -- (14.5) where this character last had it, and its size
        ns:BagPlaceRestore(win, cfg.key)
        ns:BagPlaceWatch(win, cfg.key)
    end
    return win
end

function ns:RefreshBagWindow()
    for _, f in ipairs(ns.bagRefreshers or {}) do f() end
end

local function HaveAPI()
    local C = C_Container
    return C and C.GetContainerNumSlots and C.GetContainerItemInfo and C.PickupContainerItem and C.UseContainerItem
end

ns:NewModule("bagWindow", function()
    if not HaveAPI() then
        ns:Print("Bag window: this client lacks the C_Container API, keeping Blizzard's bags.")
        return
    end
    local reagent = BagIndex("ReagentBag", 5)
    local bags = { 0, 1, 2, 3, 4 }
    if reagent then bags[#bags + 1] = reagent end

    ns.BagList = bags

    local function BlizzOpen()
        local combined = _G.ContainerFrameCombinedBags
        if type(combined) == "table" and combined.IsShown and combined:IsShown() then return true end
        if IsBagOpen then
            for _, bag in ipairs(bags) do if IsBagOpen(bag) then return true end end
        end
        return false
    end

    local function Storage(view)
        if ns.OpenStorage then ns:OpenStorage(view)
        else ns:Print("Turn on \"Remember bags & bank\" in /fgui to view storage from anywhere.") end
    end
    local win
    win = NewWindow({
        name = "FantasyGlassUIBags", title = "Bags", key = "bags", slotsKey = "bagSlotsShown", bags = bags, reagent = reagent, money = true, combatUse = true,
        keyring = BagIndex("Keyring", -2),                               -- (15.5, idea 99: shown with bagKeyring on)
        buttons = {
            { "Slots", 50, function() win.ToggleSlots() end, "Show or hide your bag slots, to swap or buy bags." },
            { "Bank",  48, function() Storage("bank") end, "Your bank, as it was when you last opened it." },
            { "Guild", 50, function() Storage("guild") end, "The guild bank, as it was when you last opened it." },
            { "Chars", 52, function() Storage("bags") end, "What your other characters carry." },
            { "Equip best", 76, function() if ns.EquipBest then ns:EquipBest() end end, "Put on every piece in your bags with a higher item level than what you wear. Only gear already bound to you." },
        },
        point = { "BOTTOMRIGHT", -40, 120 },
        isOpen = BlizzOpen,
        close = function() if CloseAllBags then CloseAllBags() end end,
        sort = function() C_Container.SortBags() end,
        events = { "MERCHANT_SHOW", "MERCHANT_CLOSED" },
        extraTip = "Sell every gray item and everything on your always-sell list, less your never-sell list.",
        extra = { "Sell junk", function()
                      if ns.JunkReviewOn and ns.JunkReviewOn() then ns:ReviewJunk(true) else ns:SellJunk(true) end    -- (14.5) a look first, with junkReview
                  end,
                  visible = function()
                      local m = _G.MerchantFrame
                      return type(m) == "table" and m.IsShown and m:IsShown() and true or false
                  end },
    })

    -- (15.0) Free space: what to sell, bank or destroy to free bag slots (the gold folder's GoldBagSpace.lua)
    local spaceBtn = ns:CreateButton(win, "Free space", 84, 22, function() if ns:LoadGold() and ns.GoldBagSpaceCommand then ns:GoldBagSpaceCommand("") end end)
    local function PlaceSpace()                              -- (beside Sell junk, 100 wide; 17.0's grid while following)
        spaceBtn:ClearAllPoints()
        spaceBtn:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -(Sp("extraX") + 100 + Sp("buttonGap")), Sp("extraY"))
    end
    PlaceSpace()
    if ns.OnSpacing17 then ns.OnSpacing17("bag window: free space", PlaceSpace) end
    ns:ButtonTip(spaceBtn, "What to sell, bank or destroy to free bag slots, what you give up least first. Nothing is sold for you.")

    local blizz = { _G.ContainerFrameCombinedBags }
    for i = 1, 6 do blizz[#blizz + 1] = _G["ContainerFrame" .. i] end
    for _, f in pairs(blizz) do ns:Silence(f) end
end, nil, { "storage" })

ns:NewModule("bankWindow", function()
    if not HaveAPI() then return end
    local bank = _G.BankFrame
    if type(bank) ~= "table" or not bank.IsShown then
        ns:Print("Bank window: no BankFrame on this client, keeping Blizzard's bank.")
        return
    end

    local managing = false       -- true while Blizzard's own bank window is shown as well
    local win
    win = NewWindow({
        name = "FantasyGlassUIBank", title = "Bank", key = "bank", slotsKey = "bankSlotsShown", bags = BankBags(),
        sockets = { container = BagIndex("Characterbanktab", -2) },
        buttons = { { "Tabs", 50, function() win.ToggleSlots() end, "Show or hide your bank tabs: buy a tab with +, then drop a bag onto it." },
                    { "Deposit", 64, function() if ns.DepositMaterials then ns:DepositMaterials() end end, "Put every crafting material in your bags into the bank." } },
        point = { "TOPLEFT", 60, -120 },
        isOpen = function() return bank:IsShown() end,
        close = function() if HideUIPanel then HideUIPanel(bank) else bank:Hide() end end,
        sort = function() if C_Container.SortBankBags then C_Container.SortBankBags() end end,
        events = { "PLAYERBANKSLOTS_CHANGED", "BANKFRAME_OPENED", "BANK_TABS_CHANGED", "BANK_TAB_SETTINGS_UPDATED" },
        emptyNote = "No bank space yet. Click \"Tabs\" above: buy a tab with +, then drop a bag onto it.",
        extraTip = "Show the game's own bank window as well, for what this one cannot do (such as its tab settings). Click again to hide it.",
        extra = { "Blizzard bank", function()
            managing = not managing
            if managing then ns:Unsilence(bank) else ns:Silence(bank) end
        end },
        onShow = function() if not managing then ns:Silence(bank) end end,
        onHide = function() managing = false end,
    })
    ns:Silence(bank)
    -- (14.0.1) the game's own bank window beside ours (for buying a tab: only it may)
    function ns.ShowGameBank()
        if managing then return end
        managing = true
        ns:Unsilence(bank)
    end
    -- (14.5) and out of the way again, once the tab is bought (BagShopMail.lua)
    function ns.HideGameBank()
        if not managing then return end
        managing = false
        ns:Silence(bank)
    end
end)

-- With Baganator showing the bags, this add-on's bag window steps aside (CONFLICTS in Core.lua). The first
-- time that happens on an account, one line says where the bag slots are now (13.0.1). The mark is
-- account-wide (ns.root.baganatorTip); never during a fight: then it waits for the fight to end.
-- Baganator's own settings are never touched.
local tipWait
local function BaganatorAside()
    local aside = ns.steppedAside or {}
    return aside.bagWindow == "Baganator" or aside.bankWindow == "Baganator"
end
function ns:BaganatorTip()
    local root = ns.root
    if type(root) ~= "table" or root.baganatorTip or not BaganatorAside() then return end
    if InCombatLockdown() then
        if not tipWait then
            tipWait = CreateFrame("Frame")
            tipWait:SetScript("OnEvent", ns:Guard("Baganator tip", function(self, event)
                if event ~= "PLAYER_REGEN_ENABLED" or InCombatLockdown() then return end
                self:UnregisterEvent("PLAYER_REGEN_ENABLED")
                ns:BaganatorTip()
            end))
        end
        tipWait:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    root.baganatorTip = true
    ns:Print("Baganator is showing your bags, so Fantasy Glass UI's bag window steps aside. To see your bag slots, use the buttons at the top of Baganator's window or its settings (type /bgr).")
end
