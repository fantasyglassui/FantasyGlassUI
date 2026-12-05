local _, ns = ...

------------------------------------------------------------------------------------------
-- (14.5) Bags, bank, mail and vendors (ideas 141-155). The bag windows (BagWindow.lua) and the
-- Storage window call the helpers here: sections dragged into your own order, recent searches, a new
-- item's one glow, bind marks, how full each bag is, profession bags with their profession's icon,
-- Shift to compare, the bag windows' place kept for each character, and the bank's + pointing at the
-- game's own Purchase button. Then: junk sold after a look at the list (once a visit), a search on the
-- vendor's window, one line saying what the game's Open All took from the mail, and what your mail
-- rules would send, in the button's tooltip.
-- Nothing here takes an action only the game's own interface may: buying a bank tab stays the game's
-- Purchase button, and selling, mailing and taking mail are the same calls the add-on already makes.
------------------------------------------------------------------------------------------
local function Secret(v) return ns:IsSecret(v) end
local function Num(v) return (type(v) == "number" and not Secret(v)) and v or nil end
local function Str(v) return (type(v) == "string" and not Secret(v)) and v or nil end
local function LinkName(link)
    link = Str(link)
    return link and link:match("%[(.-)%]") or nil
end
ns.BagLinkName = LinkName

-- Bag sections in your order (142) -------------------------------------------------------------------
-- The sections you placed keep your order among the places they hold in the usual order; a section you
-- never moved (a new one) stays where the usual order puts it.
function ns.BagSectionApplyOrder(order, saved)
    if type(order) ~= "table" or type(saved) ~= "table" or #saved == 0 then return order end
    local rank = {}
    for i, name in ipairs(saved) do if type(name) == "string" and rank[name] == nil then rank[name] = i end end
    local placed, spots = {}, {}
    for i, name in ipairs(order) do
        if rank[name] then placed[#placed + 1] = name; spots[#spots + 1] = i end
    end
    table.sort(placed, function(a, b) return rank[a] < rank[b] end)
    local out = {}
    for i, name in ipairs(order) do out[i] = name end
    for n, i in ipairs(spots) do out[i] = placed[n] end
    return out
end
-- Section `from` dropped on section `to`: it takes that one's place (above it when moved up, below it when
-- moved down). Returns the order to keep: the whole order shown now, then the kept names not shown now.
local ORDER_MAX = 60
function ns.BagSectionMove(shown, saved, from, to)
    if type(shown) ~= "table" or from == nil or to == nil or from == to then return saved end
    local list, fromAt, toAt = {}, nil, nil
    for i, name in ipairs(shown) do
        list[i] = name
        if name == from then fromAt = i end
        if name == to then toAt = i end
    end
    if not fromAt or not toAt then return saved end
    table.remove(list, fromAt)
    table.insert(list, toAt, from)
    local seen = {}
    for _, name in ipairs(list) do seen[name] = true end
    for _, name in ipairs(type(saved) == "table" and saved or {}) do
        if type(name) == "string" and not seen[name] and #list < ORDER_MAX then seen[name] = true; list[#list + 1] = name end
    end
    return list
end

-- A heading of the bag window you can drag onto another (BagWindow.lua's Header). `owner`: { shown = the
-- order on show now, redraw = fn }. Right-click puts the usual order back.
function ns:BagSectionHeader(parent, owner)
    local h = CreateFrame("Button", nil, parent)
    h:SetSize(240, 14)
    h.text = ns:NewText(h, 11, "LEFT")
    h.text:SetPoint("LEFT", 0, 0)
    ns:Paint(h.text, "SetTextColor", "@second")                -- (14.0: a section heading, in the second accent with that switch)
    h.line = h:CreateTexture(nil, "OVERLAY")                    -- where a dragged section would land
    h.line:SetTexture(ns.FLAT)
    h.line:SetHeight(2)
    h.line:SetPoint("BOTTOMLEFT", 0, -1)
    h.line:SetPoint("BOTTOMRIGHT", 0, -1)
    ns:Paint(h.line, "SetVertexColor", "@accent", 0.9)
    h.line:Hide()
    h:RegisterForClicks("RightButtonUp")
    h:RegisterForDrag("LeftButton")
    local function Target(self)
        for _, o in ipairs(owner.headers or {}) do
            if o ~= self and rawget(o, "section") and o:IsShown() and o:IsMouseOver() then return o end
        end
        return nil
    end
    h:SetScript("OnDragStart", function(self)
        if not rawget(self, "section") then return end
        owner.dragging = self.section
        self.text:SetAlpha(0.45)
        self:SetScript("OnUpdate", function(me)
            local t = Target(me)
            for _, o in ipairs(owner.headers or {}) do if o.line then o.line:SetShown(o == t) end end
        end)
    end)
    h:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
        self.text:SetAlpha(1)
        for _, o in ipairs(owner.headers or {}) do if o.line then o.line:Hide() end end
        local from = owner.dragging
        owner.dragging = nil
        local t = Target(self)
        if not (from and t and ns.db) then return end
        ns.db.bagSectionOrder = ns.BagSectionMove(owner.shown or {}, ns.db.bagSectionOrder, from, t.section)
        if owner.redraw then owner.redraw() end
    end)
    h:SetScript("OnClick", function(self, button)
        if button ~= "RightButton" or not rawget(self, "section") or not ns.db then return end
        ns.db.bagSectionOrder = nil
        if owner.redraw then owner.redraw() end
    end)
    h:SetScript("OnEnter", function(self)
        if not rawget(self, "section") then return end
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(ns:Tr("Drag this heading onto another to move the section there."), 1, 1, 1, 1, true)
        GameTooltip:AddLine(ns:Tr("Right-click: back to the usual order."), 0.75, 0.75, 0.75, true)
        GameTooltip:Show()
    end)
    h:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return h
end

-- Recent searches (145) ------------------------------------------------------------------------------
function ns.BagRememberSearch(list, text, max)
    list = type(list) == "table" and list or {}
    text = Str(text)
    if not text then return list end
    text = ns.Trim and ns.Trim(text) or text
    if #text < 2 then return list end
    local out, low = { text }, text:lower()
    for _, old in ipairs(list) do
        if type(old) == "string" and old:lower() ~= low and #out < (max or 6) then out[#out + 1] = old end
    end
    return out
end
-- Under a bag window's search box: what you searched for lately, while the box is empty and has the cursor.
function ns:BagSearchMemory(search)
    if type(search) ~= "table" or rawget(search, "suiRecent") then return end
    local menu = CreateFrame("Frame", nil, search, ns.template)
    menu:SetFrameStrata("DIALOG")
    menu:SetBackdrop(ns.BACKDROP)
    ns:Paint(menu, "SetBackdropColor", "window", 0.98)
    ns:Paint(menu, "SetBackdropBorderColor", "@border", 1)
    menu:SetPoint("TOPLEFT", search, "BOTTOMLEFT", 0, -2)
    menu:Hide()
    menu.rows = {}
    search.suiRecent = menu
    local function Save()
        local ok, t = pcall(search.GetText, search)
        if ok and ns.db then ns.db.bagRecentSearches = ns.BagRememberSearch(ns.db.bagRecentSearches, t) end
    end
    function menu.Fill()
        local list = ns.db and ns.db.bagRecentSearches
        local n = 0
        for i, text in ipairs(type(list) == "table" and list or {}) do
            if type(text) == "string" then
                n = n + 1
                local r = menu.rows[n]
                if not r then
                    r = ns:CreateButton(menu, "", 150, 18, function(self)
                        search:SetText(self.query or "")
                        menu:Hide()
                    end)
                    r:SetPoint("TOPLEFT", 4, -4 - (n - 1) * 20)
                    r.text:ClearAllPoints()
                    r.text:SetPoint("LEFT", 6, 0)
                    r.text:SetJustifyH("LEFT")
                    menu.rows[n] = r
                end
                r.query = text
                r.text:SetText(text)
                r:Show()
            end
            if i >= 6 then break end
        end
        for i = n + 1, #menu.rows do menu.rows[i]:Hide() end
        menu:SetSize(158, 8 + n * 20)
        return n
    end
    search:HookScript("OnEnterPressed", function(self) Save(); self:ClearFocus() end)
    search:HookScript("OnEditFocusGained", function(self)
        local ok, t = pcall(self.GetText, self)
        if ok and (t == nil or t == "") and menu.Fill() > 0 then menu:Show() end
    end)
    search:HookScript("OnEditFocusLost", function()
        Save()
        ns:After(0.2, function() menu:Hide() end)            -- (after a click on a row has landed)
    end)
    search:HookScript("OnTextChanged", function(self)
        local ok, t = pcall(self.GetText, self)
        if ok and t ~= nil and t ~= "" then menu:Hide() end
    end)
end

-- A new item glows once, then calms to its dot (144) --------------------------------------------------
-- seen[slot] = the item that glowed there; an item glows when it is new and not the one that glowed already.
function ns.BagNewGlowWanted(seen, slotKey, itemID, isNew)
    if type(seen) ~= "table" then return false end
    if not isNew or itemID == nil then seen[slotKey] = nil; return false end
    if seen[slotKey] == itemID then return false end
    seen[slotKey] = itemID
    return true
end
local glowSeen = {}
ns.bagGlowSeen = glowSeen
function ns:BagNewGlow(b, isNew, info)
    if type(b) ~= "table" then return end
    local key = tostring(b.bag) .. ":" .. tostring(b.slot)
    local id = type(info) == "table" and Num(info.itemID) or nil
    if not ns.BagNewGlowWanted(glowSeen, key, id, isNew) then return end
    b.suiGlowed = (rawget(b, "suiGlowed") or 0) + 1
    if not ns:Flashy() then return end                       -- (Reduce motion, Safe flashing: the dot alone)
    local g = rawget(b, "suiNewGlow")
    if not g then
        g = b:CreateTexture(nil, "OVERLAY", nil, 6)
        g:SetTexture(ns.FLAT)
        g:SetPoint("TOPLEFT", 1, -1)
        g:SetPoint("BOTTOMRIGHT", -1, 1)
        pcall(g.SetBlendMode, g, "ADD")
        ns:Paint(g, "SetVertexColor", "@accent", 0.5)
        g:Hide()
        b.suiNewGlow = g
        local okA, ag = pcall(g.CreateAnimationGroup, g)
        if okA and type(ag) == "table" then
            local function Step(from, to, dur, order)
                local a = ag:CreateAnimation("Alpha")
                a:SetFromAlpha(from); a:SetToAlpha(to); a:SetDuration(dur); a:SetOrder(order)
            end
            pcall(function()
                Step(0, 1, 0.4, 1); Step(1, 0.2, 0.6, 2); Step(0.2, 1, 0.4, 3); Step(1, 0, 0.9, 4)
                ag:SetScript("OnFinished", function() g:Hide() end)
            end)
            b.suiNewGlowAnim = ag
        end
    end
    g:Show()
    local ag = rawget(b, "suiNewGlowAnim")
    if ag then pcall(ag.Stop, ag); pcall(ag.Play, ag) else ns:After(1.5, function() g:Hide() end) end
end

-- Account-bound and soulbound marks (151) --------------------------------------------------------------
local function BindNum(name, fallback)
    local E = Enum and Enum.ItemBind
    local v = type(E) == "table" and E[name]
    return type(v) == "number" and v or fallback
end
-- "account" (stays on your account), "warbound" (account-wide until you wear it), "soul" (bound to you:
-- gear only, to stay quiet), or nil.
function ns.BagBindKind(bindType, bound, classID)
    bindType = Num(bindType)
    if bindType == BindNum("ToWoWAccount", 7) or bindType == BindNum("ToBnetAccount", 8) then return "account" end
    if bindType == BindNum("ToBnetAccountUntilEquipped", 9) and not bound then return "warbound" end
    if bound and (classID == 2 or classID == 4) then return "soul" end
    return nil
end
local BIND_MARK = { account = "|cff33ccffBoA|r", warbound = "|cff33ccffWuE|r", soul = "|cff9a9a9aSB|r" }
function ns:BagBindMark(info)
    if type(info) ~= "table" or not ns.db then return "" end
    local wantAccount, wantSoul = ns.db.bagBindMarks ~= false, ns.db.bagSoulboundMark and true or false
    if not (wantAccount or wantSoul) then return "" end
    local link, bound = Str(info.hyperlink), info.isBound
    if not link or Secret(bound) then return "" end
    local ok, bindType = pcall(function() return (select(14, ns:GetItemInfo(link))) end)
    if not ok then return "" end
    local classID
    if info.itemID and C_Item and C_Item.GetItemInfoInstant then
        local okI, _, _, _, _, _, c = pcall(C_Item.GetItemInfoInstant, info.itemID)
        if okI then classID = Num(c) end
    end
    local kind = ns.BagBindKind(bindType, bound and true or false, classID)
    if not kind or (kind == "soul" and not wantSoul) or (kind ~= "soul" and not wantAccount) then return "" end
    return BIND_MARK[kind]
end

-- Quest items and crafting reagents into their sections (143) --------------------------------------------
-- An item the bag window would call "Other": the game's quest flag puts it with Quest, a crafting reagent with
-- Trade Goods. nil: leave it.
function ns.BagAutoSection(questInfo, isReagent)
    if type(questInfo) == "table" and not Secret(questInfo) then
        if ns.Is(questInfo.isQuestItem, true) or Num(questInfo.questID) then return "Quest" end
    end
    if ns.Is(isReagent, true) then return "Trade Goods" end
    return nil
end
function ns:BagAutoSectionFor(bag, slot, info)
    local C = C_Container
    local quest
    if C and C.GetContainerItemQuestInfo then
        local ok, q = pcall(C.GetContainerItemQuestInfo, bag, slot)
        if ok then quest = q end
    end
    local reagent
    local link = type(info) == "table" and Str(info.hyperlink)
    if link then
        local ok, v = pcall(function() return (select(17, ns:GetItemInfo(link))) end)
        if ok then reagent = v end
    end
    return ns.BagAutoSection(quest, reagent)
end

-- How full each bag is, and profession bags (150, 154) ---------------------------------------------------
-- fraction used, and "none" / "ok" / "high" / "full"
function ns.BagFill(total, free)
    total, free = tonumber(total) or 0, tonumber(free) or 0
    if total <= 0 then return 0, "none" end
    local used = math.max(0, math.min(total, total - free))
    local f = used / total
    return f, (free <= 0 and "full") or (f >= 0.85 and "high") or "ok"
end
-- A bag's family (the game's bit flags) to its trade's icon: a bag that only holds one kind of thing.
ns.BAG_FAMILY_ICONS = {
    { 0x0001, "Interface\\Icons\\INV_Misc_Quiver_02" },              -- quiver
    { 0x0002, "Interface\\Icons\\INV_Misc_Ammo_Bullet_01" },         -- ammo pouch
    { 0x0004, "Interface\\Icons\\INV_Misc_Gem_Amethyst_02" },        -- soul bag
    { 0x0008, "Interface\\Icons\\Trade_LeatherWorking" },
    { 0x0010, "Interface\\Icons\\INV_Inscription_Tradeskill01" },
    { 0x0020, "Interface\\Icons\\Trade_Herbalism" },
    { 0x0040, "Interface\\Icons\\Trade_Engraving" },                 -- enchanting
    { 0x0080, "Interface\\Icons\\Trade_Engineering" },
    { 0x0100, "Interface\\Icons\\INV_Misc_Key_14" },                 -- keyring
    { 0x0200, "Interface\\Icons\\INV_Misc_Gem_01" },                 -- gems
    { 0x0400, "Interface\\Icons\\Trade_Mining" },
    { 0x8000, "Interface\\Icons\\Trade_Fishing" },                   -- tackle box
    { 0x10000, "Interface\\Icons\\INV_Misc_Food_15" },               -- cooking
}
function ns.BagFamilyIcon(family)
    family = Num(family)
    if not family or family <= 0 or family ~= math.floor(family) or family > 0xFFFFFFFF then return nil end
    for _, e in ipairs(ns.BAG_FAMILY_ICONS) do
        if family % (e[1] * 2) >= e[1] then return e[2] end     -- (the flag's bit, by plain arithmetic: no library needed)
    end
    return nil
end
-- free slots and family of a bag (nil, 0 when the game won't say)
function ns.BagFreeAndFamily(bag)
    local C = C_Container
    if not (C and C.GetContainerNumFreeSlots) then return nil, 0 end
    local ok, free, family = pcall(C.GetContainerNumFreeSlots, bag)
    if not ok then return nil, 0 end
    return Num(free), Num(family) or 0
end
local function FamilyMark(parent, size, point)
    local t = rawget(parent, "suiFamMark")
    if not t then
        t = parent:CreateTexture(nil, "OVERLAY", nil, 7)
        t:SetSize(size, size)
        t:SetPoint(point, point == "TOPLEFT" and 1 or -1, -1)
        t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        t.ignoreInLayout = true
        t:Hide()
        parent.suiFamMark = t
    end
    return t
end
-- A bag on the bag window's row of bags (or a bank tab): a bar along its foot, as full as the bag, the
-- warning color nearly full and the alarm color full; a profession bag's trade icon in its corner.
function ns:BagSlotFill(sb, total, free, family)
    if type(sb) ~= "table" then return end
    local track, bar = rawget(sb, "suiFillTrack"), rawget(sb, "suiFill")
    if not bar then
        track = sb:CreateTexture(nil, "OVERLAY", nil, 5)
        track:SetTexture(ns.FLAT)
        track:SetHeight(3)
        track:SetPoint("BOTTOMLEFT", 1, 1)
        track:SetPoint("BOTTOMRIGHT", -1, 1)
        track:SetVertexColor(0, 0, 0, 0.55)
        bar = sb:CreateTexture(nil, "OVERLAY", nil, 6)
        bar:SetTexture(ns.FLAT)
        bar:SetHeight(3)
        bar:SetPoint("BOTTOMLEFT", 1, 1)
        track.ignoreInLayout, bar.ignoreInLayout = true, true      -- (on the game's bag bar too: never counted in its layout)
        sb.suiFillTrack, sb.suiFill = track, bar
    end
    local f, state = ns.BagFill(total, free)
    sb.suiFillState, sb.suiUsed, sb.suiTotal = state, (tonumber(total) or 0) - (tonumber(free) or 0), tonumber(total) or 0
    if state == "none" or free == nil then
        track:Hide(); bar:Hide()
    else
        bar:SetWidth(math.max(1, 32 * f))
        if state == "ok" then
            ns:Paint(bar, "SetVertexColor", "@accent", 0.95)
        else
            ns:Unpaint(bar, "SetVertexColor")
            local r, g, b = ns:Signal(state == "full" and "bad" or "warn")
            bar:SetVertexColor(r, g, b, 1)
        end
        track:Show(); bar:Show()
    end
    local icon = ns.BagFamilyIcon(family)
    local mark = FamilyMark(sb, 14, "TOPLEFT")
    if icon then mark:SetTexture(icon); mark:Show() else mark:Hide() end
    sb.suiFamily = icon and family or nil
end
-- the tooltip's line for such a bag
function ns:BagSlotTipLine(tip, sb)
    if type(sb) ~= "table" or not tip then return end
    local total = rawget(sb, "suiTotal")
    if type(total) ~= "number" or total <= 0 or rawget(sb, "suiFillState") == "none" then return end
    tip:AddLine(format(ns:Tr("%d of %d slots used"), math.max(0, rawget(sb, "suiUsed") or 0), total), 0.8, 0.8, 0.8)
    if rawget(sb, "suiFamily") then tip:AddLine(ns:Tr("A profession bag: it holds only that trade's goods."), 0.8, 0.8, 0.8, true) end
end
-- A free slot in a profession bag, in the bag window's Free section: the trade's icon on it (nil takes it off).
function ns:BagFreeFamilyMark(b, family)
    local icon = ns.BagFamilyIcon(family)
    local mark = rawget(b, "suiFamMark")
    if not icon then if mark then mark:Hide() end; return end
    mark = FamilyMark(b, 16, "TOPLEFT")
    mark:SetTexture(icon)
    mark:Show()
end

-- The game's own bag bar, when it is shown: the same bar on each bag (150).
ns.BAG_BAR_BUTTONS = { { "MainMenuBarBackpackButton", 0 }, { "CharacterBag0Slot", 1 }, { "CharacterBag1Slot", 2 },
                       { "CharacterBag2Slot", 3 }, { "CharacterBag3Slot", 4 }, { "CharacterReagentBag0Slot", 5 } }
function ns:BagBarFill()
    local n = 0
    for _, d in ipairs(ns.BAG_BAR_BUTTONS) do
        local b = _G[d[1]]
        if type(b) == "table" and b.CreateTexture and ns:Usable(b) then
            local okP, prot = pcall(function() return b.IsProtected and b:IsProtected() end)
            if okP and prot ~= true then
                local total = 0
                if C_Container and C_Container.GetContainerNumSlots then
                    local okN, n = pcall(C_Container.GetContainerNumSlots, d[2])
                    total = okN and Num(n) or 0
                end
                local free, family = ns.BagFreeAndFamily(d[2])
                ns:BagSlotFill(b, total, free, family)          -- (textures on the button: no frame of ours in the game's layout)
                n = n + 1
            end
        end
    end
    return n
end
ns:NewModule("bagWindow", function()
    if (ns.db.microMode or "HIDE") == "HIDE" then return end           -- (the game's bag bar is hidden: nothing to mark)
    local dirty = true
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "BAG_UPDATE_DELAYED")
    pcall(ev.RegisterEvent, ev, "PLAYER_ENTERING_WORLD")
    ev:SetScript("OnEvent", ns:Guard("Bag bar fill", function() dirty = true end))
    ns:Every(0.5, "Bag bar fill", function()
        if not dirty then return end
        dirty = false
        ns:BagBarFill()
    end)
end)

-- Shift to compare, in our bag, bank and Storage windows (152) -------------------------------------------
-- The game's own bags compare on Shift (or always, with its "always compare items" setting); a window of
-- ours shows the item the same way, so it asks the game's tooltip to compare too, every slot alike (both
-- rings and both trinkets are the game's own comparison).
local compareOwner
function ns.CompareWanted()
    if IsModifiedClick then
        local ok, v = pcall(IsModifiedClick, "COMPAREITEMS")
        if ok and v == true then return true end
    end
    if GetCVarBool then
        local ok, v = pcall(GetCVarBool, "alwaysCompareItems")
        if ok and v == true then return true end
    end
    return false
end
function ns:TipCompareNow(tip)
    tip = tip or GameTooltip
    if not (compareOwner and type(tip) == "table" and tip.IsShown and tip:IsShown()) then return "none" end
    local okO, owned = pcall(tip.IsOwned, tip, compareOwner)
    if not okO or owned ~= true then compareOwner = nil; return "none" end
    if ns.CompareWanted() then
        if type(GameTooltip_ShowCompareItem) == "function" then pcall(GameTooltip_ShowCompareItem, tip) end
        return "compare"
    end
    if type(GameTooltip_HideShoppingTooltips) == "function" then pcall(GameTooltip_HideShoppingTooltips, tip) end
    return "plain"
end
function ns:TipCompare(owner, tip)
    compareOwner = owner
    return ns:TipCompareNow(tip)
end
do
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "MODIFIER_STATE_CHANGED")
    ev:SetScript("OnEvent", ns:Guard("Compare on Shift", function()
        if compareOwner then ns:TipCompareNow() end
    end))
end

-- The bag windows' place, for each character (155) ------------------------------------------------------
-- Settings are a profile's, and characters often share one; where the bags sit (and their size) is kept for
-- each character as well, account-wide: root.bagPlaces["Name - Realm"][window] = { point, relPoint, x, y, scale }.
function ns.BagPlaceValid(p)
    if type(p) ~= "table" or type(p[1]) ~= "string" or type(p[2]) ~= "string" or type(p[3]) ~= "number" or type(p[4]) ~= "number" then return false end
    if p[5] ~= nil and (type(p[5]) ~= "number" or p[5] < 0.5 or p[5] > 2) then return false end
    return true
end
local function Places(create)
    local root = ns.root
    if type(root) ~= "table" then return nil end
    if type(root.bagPlaces) ~= "table" then
        if not create then return nil end
        root.bagPlaces = {}
    end
    local key = ns:CharKey()
    if type(root.bagPlaces[key]) ~= "table" then
        if not create then return nil end
        root.bagPlaces[key] = {}
    end
    return root.bagPlaces[key]
end
function ns:BagPlaceSave(win, key)
    if not ns.db or ns.db.bagPlacePerChar == false or type(win) ~= "table" then return false end
    local ok, point, _, relPoint, x, y = pcall(win.GetPoint, win, 1)
    if not ok or type(point) ~= "string" or Secret(x) or Secret(y) or type(x) ~= "number" or type(y) ~= "number" then return false end
    local okS, s = pcall(win.GetScale, win)
    s = okS and Num(s) or nil
    if s and (s < 0.5 or s > 2) then s = nil end
    local places = Places(true)
    if not places then return false end
    places[key] = { point, type(relPoint) == "string" and relPoint or point, x, y, s }
    return true
end
function ns:BagPlaceRestore(win, key)
    if not ns.db or ns.db.bagPlacePerChar == false or type(win) ~= "table" then return false end
    local places = Places(false)
    local p = places and places[key]
    if not ns.BagPlaceValid(p) or InCombatLockdown() then return false end
    local ok = pcall(function()
        win:ClearAllPoints()
        win:SetPoint(p[1], UIParent, p[2], p[3], p[4])
        if p[5] then win:SetScale(p[5]) end
    end)
    return ok
end
do
    local wins = {}
    function ns:BagPlaceWatch(win, key) wins[key] = win end
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "PLAYER_LOGOUT")
    ev:SetScript("OnEvent", function()                         -- (moved or resized in the layout mode too)
        for key, win in pairs(wins) do pcall(ns.BagPlaceSave, ns, win, key) end
    end)
end

-- The bank's + (141) --------------------------------------------------------------------------------------
-- Buying a tab is the game's own Purchase button (only it may). The + shows the game's bank window, and a
-- ring of ours points at that button; once the tab is bought the game's window steps aside again.
function ns.BankTabCost()
    local B = C_Bank
    local E = Enum and Enum.BankType
    if not (type(B) == "table" and B.FetchNextPurchasableBankTabData and type(E) == "table" and E.Character ~= nil) then return nil end
    local ok, data = pcall(B.FetchNextPurchasableBankTabData, E.Character)
    if not ok or type(data) ~= "table" then return nil end
    return Num(data.tabCost)
end
-- The game's button that buys the next tab, where it is showing: the prompt's button when no tab is bought
-- yet, else the "+" tab at the end of its tabs. nil when it is not showing.
function ns.GameBankBuyButton()
    local panel = _G.BankPanel
    local list = {}
    if type(panel) == "table" then
        local prompt = rawget(panel, "PurchasePrompt")
        if type(prompt) == "table" then
            local cost = rawget(prompt, "TabCostFrame")
            list[#list + 1] = type(cost) == "table" and rawget(cost, "PurchaseButton") or nil
            list[#list + 1] = prompt
        end
        list[#list + 1] = rawget(panel, "PurchaseTab")
    end
    list[#list + 1] = _G.BankFramePurchaseButton                          -- (an older bank)
    for _, f in ipairs(list) do
        if type(f) == "table" and ns:Usable(f) and f.IsVisible then
            local ok, v = pcall(f.IsVisible, f)
            if ok and v == true then return f end
        end
    end
    return nil
end
local pointer, pointerUntil, tabsBefore
local startPointerPoll, stopPointerPoll
local function PointerHide()
    if stopPointerPoll then stopPointerPoll() end
    pointerUntil, tabsBefore = nil, nil
    if pointer then
        if pointer.anim then pcall(pointer.anim.Stop, pointer.anim) end
        pointer:Hide(); pointer:ClearAllPoints()
    end
end
local function PointerPoll()
    if not (pointer and pointer:IsShown()) or not ns.GameBankBuyButton() or GetTime() > (pointerUntil or 0) then PointerHide() end
end
function ns:BankPointAtPurchase(count)
    if InCombatLockdown() then return false end                 -- (14.5 polish: never anchored to the game's button in a fight)
    local target = ns.GameBankBuyButton()
    if not target then PointerHide(); return false end
    if not startPointerPoll then startPointerPoll, stopPointerPoll = ns:ScopedEvery(0.5, "Bank tab pointer", PointerPoll) end
    if not startPointerPoll() then PointerHide(); return false end
    tabsBefore = count
    if not pointer then
        pointer = CreateFrame("Frame", nil, UIParent, ns.template)
        pointer:SetFrameStrata("FULLSCREEN_DIALOG")
        pointer:SetBackdrop({ edgeFile = ns.FLAT, edgeSize = 2 })
        ns:Paint(pointer, "SetBackdropBorderColor", "@accent", 1)
        pointer:EnableMouse(false)
        pointer.glow = pointer:CreateTexture(nil, "BACKGROUND")
        pointer.glow:SetAllPoints()
        pointer.glow:SetTexture(ns.FLAT)
        pcall(pointer.glow.SetBlendMode, pointer.glow, "ADD")
        ns:Paint(pointer.glow, "SetVertexColor", "@accent", 0.18)
        local okA, ag = pcall(pointer.CreateAnimationGroup, pointer)
        if okA and type(ag) == "table" then
            pcall(function()
                local a = ag:CreateAnimation("Alpha")
                a:SetFromAlpha(1); a:SetToAlpha(0.35); a:SetDuration(0.7)
                ag:SetLooping("BOUNCE")
            end)
            pointer.anim = ag
        end
        pointer:Hide()
    end
    pointer:ClearAllPoints()
    pointer:SetPoint("TOPLEFT", target, "TOPLEFT", -5, 5)
    pointer:SetPoint("BOTTOMRIGHT", target, "BOTTOMRIGHT", 5, -5)
    pointer:Show()
    if pointer.anim then if ns:Motion() then pcall(pointer.anim.Play, pointer.anim) else pcall(pointer.anim.Stop, pointer.anim) end end
    pointerUntil = GetTime() + 20
    return true
end
do
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "BANK_TABS_CHANGED", "BANKFRAME_CLOSED", "PLAYER_REGEN_DISABLED" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Bank tab pointer", function(_, event)
        if event ~= "BANK_TABS_CHANGED" then PointerHide(); tabsBefore = nil; return end
        if tabsBefore == nil then return end
        local B, E = C_Bank, Enum and Enum.BankType
        local now
        if type(B) == "table" and B.FetchNumPurchasedBankTabs and type(E) == "table" then
            local ok, n = pcall(B.FetchNumPurchasedBankTabs, E.Character)
            now = ok and Num(n) or nil
        end
        if now and now > tabsBefore then
            PointerHide()
            tabsBefore = nil
            if ns.HideGameBank then ns.HideGameBank() end
            ns:Print("Bank tab %d bought. Drop a bag onto it in the bank window's row of tabs.", now)
        end
    end))
end

-- "Sell junk" after a look at the list, once a vendor visit (153) -----------------------------------------
-- With junkReview on, opening a vendor (and the bag window's Sell junk button) shows what would be sold
-- instead of selling it: click a line to keep that item this time, right-click it to never sell it.
local skipThisVisit, askedThisVisit, reviewWin = {}, false, nil
local function ReviewHide() if reviewWin and reviewWin.Hide then reviewWin:Hide() end end
function ns.JunkScan()
    local out = {}
    local C = C_Container
    if not (C and C.GetContainerNumSlots and C.GetContainerItemInfo) then return out end
    for bag = 0, 5 do
        for slot = 1, (tonumber(ns:NumSlots(bag)) or 0) do
            local ok, info = pcall(C.GetContainerItemInfo, bag, slot)
            local link = ok and type(info) == "table" and Str(info.hyperlink)
            if link and not info.hasNoValue then
                local okP, price = pcall(function() return (select(11, ns:GetItemInfo(link))) end)
                price = okP and Num(price) or nil
                local q = Num(info.quality)
                if price and ns:ShouldSell(link, q, price) then
                    out[#out + 1] = { bag = bag, slot = slot, link = link, id = Num(info.itemID), count = Num(info.stackCount) or 1, price = price }
                end
            end
        end
    end
    return out
end
-- What selling these brings in, leaving out what is kept this visit: copper, how many stacks.
function ns.JunkTotal(items, skip)
    local total, n = 0, 0
    for _, it in ipairs(items or {}) do
        if not (skip and it.id and skip[it.id]) then total, n = total + (it.price or 0) * (it.count or 1), n + 1 end
    end
    return total, n
end
local function MerchantOpen()
    local m = _G.MerchantFrame
    return type(m) == "table" and m.IsShown and m:IsShown() and true or false
end
function ns:JunkReviewSell(items)
    if InCombatLockdown() then ns:Print("Not during a fight."); return 0 end
    if not MerchantOpen() then ns:Print("Talk to a vendor first."); return 0 end
    local total, sold = 0, 0
    local C = C_Container
    for _, it in ipairs(items or {}) do
        if not (it.id and skipThisVisit[it.id]) then
            local ok, info = pcall(C.GetContainerItemInfo, it.bag, it.slot)
            if ok and type(info) == "table" and Str(info.hyperlink) == it.link then      -- (still the same item in that slot)
                ns:UseBagItem(it.bag, it.slot)
                total, sold = total + (it.price or 0) * (it.count or 1), sold + 1
            end
        end
    end
    if sold > 0 then ns:Print("Sold junk for %s.", ns:Coins(total)) end
    return total
end
function ns:ReviewJunk(fromButton)
    if not MerchantOpen() then return nil end
    local items = ns.JunkScan()
    if #items == 0 then
        if fromButton then ns:Print("No junk to sell.") end
        return nil
    end
    local lines
    local function Draw()
        lines = {}
        local total, n = ns.JunkTotal(items, skipThisVisit)
        lines[1] = { left = format(ns:Tr("Sell %d for %s"), n, ns:Coins(total)), action = true, click = function()
            ns:JunkReviewSell(items)
            ReviewHide()
        end }
        lines[2] = { left = ns:Tr("Not now"), tone = "dim", click = ReviewHide }
        for _, it in ipairs(items) do
            local kept = it.id and skipThisVisit[it.id]
            lines[#lines + 1] = { left = (kept and ns:ToneHex("dim") or "") .. (LinkName(it.link) or it.link) .. ((it.count or 1) > 1 and (" x" .. it.count) or "") .. (kept and "|r" or ""),
                right = kept and ns:Tr("kept") or ns:Coins((it.price or 0) * (it.count or 1)), link = it.link,
                tip = { ns:Tr("Click: keep it this time."), ns:Tr("Right-click: never sell it (your never-sell list).") },
                click = function(button)
                    if not it.id then return end
                    if button == "RightButton" then
                        ns:SetItemList(it.id, "keep")
                        for i = #items, 1, -1 do if items[i].id == it.id then table.remove(items, i) end end
                        if ns.RefreshBagWindow then ns:RefreshBagWindow() end
                    else
                        skipThisVisit[it.id] = (not skipThisVisit[it.id]) or nil
                    end
                    Draw()
                end }
        end
        reviewWin = ns:ShowList("JunkReview", "Sell junk?", lines, "Click a line to keep that item this time; right-click to never sell it.", 400, 360)
    end
    Draw()
    return lines
end
function ns.JunkReviewOn() return ns.db and ns.db.junkReview and true or false end
do
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "MERCHANT_SHOW")
    pcall(ev.RegisterEvent, ev, "MERCHANT_CLOSED")
    ev:SetScript("OnEvent", ns:Guard("Junk review", function(_, event)
        if event == "MERCHANT_CLOSED" then
            skipThisVisit, askedThisVisit = {}, false
            ReviewHide()
            return
        end
        if not ns.JunkReviewOn() or askedThisVisit then return end
        askedThisVisit = true
        ns:After(0.3, function() if MerchantOpen() then ns:ReviewJunk(false) end end)
    end))
end

-- A search on the vendor's window (148) -------------------------------------------------------------------
-- Dims what does not match on the page showing (for sale, or buy back), and says how many more matches the
-- other pages hold. The game's own buttons are only dimmed (their alpha), never moved or resized.
function ns.MerchantMatches(name, query)
    if type(query) ~= "string" or query == "" then return true end
    return type(name) == "string" and name:lower():find(query:lower(), 1, true) ~= nil
end
ns:NewModule("merchantSearch", function()
    local m = _G.MerchantFrame
    if type(m) ~= "table" or not ns:Usable(m) then return end
    local holder = CreateFrame("Frame", "FantasyGlassUIMerchantSearch", UIParent)
    holder:SetSize(200, 24)
    holder:SetPoint("BOTTOMRIGHT", m, "TOPRIGHT", 0, 2)
    holder:SetFrameStrata("HIGH")
    holder:Hide()
    local box = ns:CreateEditBox(holder, 140, 22, "Search")
    box:SetPoint("RIGHT", 0, 0)                                 -- (14.5 polish: the box on the right, its note growing left over
    box:SetScript("OnEscapePressed", function(self) self:SetText(""); self:ClearFocus() end)
    local more = ns:NewText(holder, 11, "RIGHT")                --  the merchant window, never past its edge at Larger text)
    more:SetPoint("RIGHT", box, "LEFT", -6, 0)
    ns:Paint(more, "SetTextColor", "dim")
    local query, lastKey, dimmed = "", nil, false
    local function NameAt(i, buyback)
        local link
        if buyback then
            if GetBuybackItemLink then local ok, l = pcall(GetBuybackItemLink, i); link = ok and l or nil end
        elseif GetMerchantItemLink then
            local ok, l = pcall(GetMerchantItemLink, i); link = ok and l or nil
        end
        return LinkName(link)
    end
    local function Apply()
        local buyback = ns.Is(m.selectedTab, 2)
        local per = buyback and 12 or (Num(_G.MERCHANT_ITEMS_PER_PAGE) or 10)
        local page = Num(m.page) or 1
        local shownHits = 0
        for i = 1, 12 do
            local row = _G["MerchantItem" .. i]
            if type(row) == "table" and ns:Usable(row) and row.SetAlpha then
                local index = buyback and i or ((page - 1) * per + i)
                local hit = query == "" or ns.MerchantMatches(NameAt(index, buyback), query)
                if hit and query ~= "" and i <= per then shownHits = shownHits + 1 end
                pcall(row.SetAlpha, row, hit and 1 or 0.25)
            end
        end
        dimmed = query ~= ""
        local elsewhere = 0
        if query ~= "" and not buyback and GetMerchantNumItems then
            local ok, n = pcall(GetMerchantNumItems)
            for i = 1, (ok and Num(n)) or 0 do
                local onPage = i > (page - 1) * per and i <= page * per
                if not onPage and ns.MerchantMatches(NameAt(i, false), query) then elsewhere = elsewhere + 1 end
            end
        end
        more:SetText(elsewhere > 0 and format(ns:Tr("%d more on other pages"), elsewhere) or "")
        return shownHits, elsewhere
    end
    local function Undim()
        if not dimmed then return end
        for i = 1, 12 do
            local row = _G["MerchantItem" .. i]
            if type(row) == "table" and row.SetAlpha then pcall(row.SetAlpha, row, 1) end
        end
        dimmed = false
    end
    ns.merchantSearchTest = { Apply = Apply, box = box, holder = holder, Set = function(q) query = q or ""; lastKey = nil end }
    box:HookScript("OnTextChanged", function(self)
        local ok, t = pcall(self.GetText, self)
        query = (ok and type(t) == "string") and t or ""
        lastKey = nil
    end)
    local cancel
    local function Stop()
        if cancel then cancel(); cancel = nil end
        if holder:IsShown() then holder:Hide(); box:SetText(""); query = ""; Undim(); more:SetText("") end
        lastKey = nil
    end
    local function Refresh()
        if not ns.Yes(m:IsShown()) then Stop(); return end
        if not holder:IsShown() then holder:Show() end
        local page, tab = Num(m.page), Num(m.selectedTab)
        local key = tostring(page) .. ":" .. tostring(tab) .. ":" .. query
        if key == lastKey then return end
        lastKey = key
        if query == "" then Undim(); more:SetText("") else Apply() end
    end
    local guarded = ns:Guard("Vendor search refresh", Refresh)
    local function Start()
        if not cancel then cancel = ns:Every(0.25, "Vendor search", guarded) end
        guarded()
    end
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("MERCHANT_SHOW")
    ev:RegisterEvent("MERCHANT_CLOSED")
    ev:RegisterEvent("MERCHANT_UPDATE")
    ev:SetScript("OnEvent", ns:Guard("Vendor search", function(_, event)
        if event == "MERCHANT_CLOSED" then Stop()
        else lastKey = nil; Start() end
    end))
    if ns.Yes(m:IsShown()) then Start() end
end)

-- One line for what the game's Open All took from the mail (147) ------------------------------------------
-- (The add-on's own "Open all", on clients without one, already says it.) Counted from your money and bags
-- before and after.
function ns.BagCounts()
    local out, names = {}, {}
    local C = C_Container
    if not (C and C.GetContainerNumSlots and C.GetContainerItemInfo) then return out, names end
    for bag = 0, 5 do
        local okN, n = pcall(C.GetContainerNumSlots, bag)
        for slot = 1, (okN and Num(n)) or 0 do
            local ok, info = pcall(C.GetContainerItemInfo, bag, slot)
            local id = ok and type(info) == "table" and Num(info.itemID)
            if id then
                out[id] = (out[id] or 0) + (Num(info.stackCount) or 1)
                names[id] = names[id] or LinkName(info.hyperlink)
            end
        end
    end
    return out, names
end
-- "12g 3s; Linen Cloth x20, Copper Ore x10 and 2 more", or nil when nothing came.
function ns.MailCollectSummary(moneyBefore, moneyAfter, before, after, names, most)
    local gold = (tonumber(moneyAfter) or 0) - (tonumber(moneyBefore) or 0)
    local gained = {}
    for id, n in pairs(after or {}) do
        local d = n - ((before or {})[id] or 0)
        if d > 0 then gained[#gained + 1] = { id = id, n = d, name = (names or {})[id] or ("item " .. tostring(id)) } end
    end
    table.sort(gained, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.name < b.name end)
    if gold <= 0 and #gained == 0 then return nil end
    most = most or 4
    local parts = {}
    for i = 1, math.min(most, #gained) do parts[i] = gained[i].name .. (gained[i].n > 1 and (" x" .. gained[i].n) or "") end
    local items = table.concat(parts, ", ")
    if #gained > most then items = items .. " " .. format(ns:Tr("and %d more"), #gained - most) end
    if gold > 0 and items ~= "" then return ns:Coins(gold) .. "; " .. items end
    return gold > 0 and ns:Coins(gold) or items
end
ns:NewModule("mailTools", function()
    local button = _G.OpenAllMail
    if type(button) ~= "table" or not ns:Usable(button) or not button.HookScript then return end
    local watching, moneyBefore, before, quietFor = false, 0, nil, 0
    local startPoll, stopPoll
    local function Finish()
        watching = false
        stopPoll()
        local after, names = ns.BagCounts()
        local line = ns.MailCollectSummary(moneyBefore, GetMoney(), before, after, names)
        if line then ns:PrintRaw(ns:Tr("Collected from the mail:") .. " " .. line) end
    end
    startPoll, stopPoll = ns:ScopedEvery(0.5, "Mail collect summary", function()
        if not watching then return end
        local mail = _G.MailFrame
        local open = type(mail) == "table" and mail.IsShown and mail:IsShown()
        local okE, enabled = pcall(button.IsEnabled, button)
        -- the game's button is greyed out while it works; done when it is back (a moment's grace) or the mailbox closed
        if not open then return Finish() end
        if okE and enabled == true then
            quietFor = quietFor + 1
            if quietFor >= 3 then Finish() end
        else
            quietFor = 0
        end
    end)
    button:HookScript("OnClick", ns:Guard("Mail collect start", function()
        if watching then return end
        local money, counts = GetMoney(), ns.BagCounts()
        if not Num(money) then return end
        if not startPoll() then return end
        watching, moneyBefore, before, quietFor = true, money, counts, 0
    end))
end)

-- What your mail rules would send, in the "Send by my rules" button's tooltip (146) -----------------------
-- { { to, items = { { name, count } ... }, letters } ... }
function ns.MailRulesPreview(jobs, itemsFor, describe)
    local out = {}
    for _, job in ipairs(jobs or {}) do
        local counts, order, slots = {}, {}, 0
        for _, what in ipairs(job.whats or {}) do
            for _, it in ipairs(itemsFor({ what = what }) or {}) do
                slots = slots + 1
                local name, n = describe(it[1], it[2])
                if name then
                    if not counts[name] then counts[name] = 0; order[#order + 1] = name end
                    counts[name] = counts[name] + (n or 1)
                end
            end
        end
        if slots > 0 then
            local items = {}
            for _, name in ipairs(order) do items[#items + 1] = { name, counts[name] } end
            out[#out + 1] = { to = job.to, items = items, letters = math.ceil(slots / 12) }
        end
    end
    return out
end
function ns:MailRulesPreviewTip()
    if not (ns.MailRuleJobs and ns.MailRuleItems) then return nil end
    local C = C_Container
    local preview = ns.MailRulesPreview(ns.MailRuleJobs(), ns.MailRuleItems, function(bag, slot)
        local ok, info = pcall(C.GetContainerItemInfo, bag, slot)
        if not ok or type(info) ~= "table" then return nil end
        return LinkName(info.hyperlink), Num(info.stackCount) or 1
    end)
    local text = ns:Tr("Send the items your mail rules name to the characters they name. /fgui mailrules to change them.")
    if #preview == 0 then return text .. "\n\n" .. ns:Tr("Nothing in your bags to send now.") end
    for _, p in ipairs(preview) do
        local parts = {}
        for i, it in ipairs(p.items) do
            if i > 5 then parts[#parts + 1] = format(ns:Tr("and %d more"), #p.items - 5); break end
            parts[#parts + 1] = it[1] .. (it[2] > 1 and (" x" .. it[2]) or "")
        end
        text = text .. "\n\n" .. ns:AccentHex() .. tostring(p.to) .. "|r ("
            .. format(ns:TrN(p.letters, "%d letter", "%d letters"), p.letters) .. "): " .. table.concat(parts, ", ")
    end
    return text
end

-- Every character's bags or bank in the Storage window at once (149) --------------------------------------
-- Sections for the Storage window when "Every character" is picked: one per character (you first), each
-- titled by `title(key)`; for the guild view, one per guild bank tab.
function ns.StorageEveryone(chars, guilds, view, me, title)
    local sections = {}
    if view == "guild" then
        local keys = {}
        for gkey in pairs(guilds or {}) do keys[#keys + 1] = gkey end
        table.sort(keys)
        for _, gkey in ipairs(keys) do
            local g = guilds[gkey]
            local idx = {}
            for tab in pairs(type(g) == "table" and type(g.tabs) == "table" and g.tabs or {}) do idx[#idx + 1] = tab end
            table.sort(idx)
            for _, tab in ipairs(idx) do
                local t = g.tabs[tab]
                sections[#sections + 1] = { title = tostring(gkey):gsub(" %- .*$", "") .. ": " .. tostring(type(t) == "table" and t.name or tab),
                                            items = type(t) == "table" and t.items or nil }
            end
        end
        return sections
    end
    local keys = {}
    for key in pairs(chars or {}) do keys[#keys + 1] = key end
    table.sort(keys, function(a, b)
        if a == me then return true end
        if b == me then return false end
        return tostring(a) < tostring(b)
    end)
    for _, key in ipairs(keys) do
        local c = chars[key]
        if type(c) == "table" and type(c[view]) == "table" and #c[view] > 0 then
            sections[#sections + 1] = { title = title and title(key) or tostring(key), items = c[view] }
        end
    end
    return sections
end
