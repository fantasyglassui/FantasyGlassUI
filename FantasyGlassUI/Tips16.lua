local _, ns = ...

------------------------------------------------------------------------------------------
-- (16.0, batch D) Tooltips:
--   * tipPlace16      where the game's own tooltips go: as the game has it, at the mouse, in a fixed corner of
--                     the screen (tipCorner16), or beside the frame you point at
--   * tipCompact16    a smaller tooltip, for a busy screen
--   * tipStatDiff16   an item's tooltip says what would change if you wore it in place of what you wear there:
--                     "+12 Stamina" in the good color, "-3 Agility" in the bad (color-vision safe)
-- Placement waits out a fight, as "Tooltips follow the mouse" does; the game decides the rest.
------------------------------------------------------------------------------------------

-- Placement -------------------------------------------------------------------------------------
ns.TIP_CORNERS16 = { BOTTOMRIGHT = { -24, 96 }, BOTTOMLEFT = { 24, 96 }, TOPRIGHT = { -24, -96 }, TOPLEFT = { 24, -96 } }
-- How a tooltip is to be placed: nil (the game's way), or (anchor, point, x, y) for SetOwner / SetPoint.
function ns.TipPlacement16(mode, corner)
    if mode == "cursor" then return "ANCHOR_CURSOR_RIGHT", nil, 16, 8 end
    if mode == "beside" then return "ANCHOR_RIGHT", nil, 4, 0 end
    if mode == "corner" then
        local at = ns.TIP_CORNERS16[corner] and corner or "BOTTOMRIGHT"
        local off = ns.TIP_CORNERS16[at]
        return "ANCHOR_NONE", at, off[1], off[2]
    end
    return nil
end
local function Place(tooltip, parent)
    if type(ns.db) ~= "table" or InCombatLockdown() then return end
    if type(tooltip) ~= "table" or not tooltip.SetOwner then return end
    local anchor, point, x, y = ns.TipPlacement16(ns.db.tipPlace16, ns.db.tipCorner16)
    if not anchor then return end
    if anchor == "ANCHOR_RIGHT" then
        -- beside the frame pointed at: only when there is one (not the world)
        local owner = parent
        if type(owner) ~= "table" or owner == UIParent or owner == WorldFrame then anchor, x, y = "ANCHOR_CURSOR_RIGHT", 16, 8 end
        pcall(tooltip.SetOwner, tooltip, parent or UIParent, anchor, x, y)
        return
    end
    pcall(tooltip.SetOwner, tooltip, parent or UIParent, anchor, (anchor ~= "ANCHOR_NONE") and x or nil, (anchor ~= "ANCHOR_NONE") and y or nil)
    if point then
        pcall(tooltip.ClearAllPoints, tooltip)
        pcall(tooltip.SetPoint, tooltip, point, UIParent, point, x, y)
    end
end
do
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_LOGIN")
    f:SetScript("OnEvent", ns:Guard("Tooltip placement", function(self)
        self:UnregisterAllEvents()
        if type(GameTooltip_SetDefaultAnchor) ~= "function" then return end
        ns:SecureHook("Tooltip placement", nil, "GameTooltip_SetDefaultAnchor", function(tooltip, parent) pcall(Place, tooltip, parent) end)
    end))
end

-- Compact tooltips --------------------------------------------------------------------------------
ns.TIP_COMPACT16 = 0.85
function ns:ApplyTipCompact16()
    local scale = (type(ns.db) == "table" and ns.db.tipCompact16 == true) and ns.TIP_COMPACT16 or 1
    local n = 0
    for _, name in ipairs({ "GameTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "ItemRefTooltip" }) do
        local tip = _G[name]
        if type(tip) == "table" and tip.SetScale and (rawget(tip, "sui16Scale") or 1) ~= scale then
            if pcall(tip.SetScale, tip, scale) then rawset(tip, "sui16Scale", scale); n = n + 1 end
        end
    end
    return n
end
ns:NewModule("tipCompact16", function() ns:ApplyTipCompact16() end)

-- What would change -------------------------------------------------------------------------------
ns.EQUIP_SLOTS16 = {
    INVTYPE_HEAD = 1, INVTYPE_NECK = 2, INVTYPE_SHOULDER = 3, INVTYPE_BODY = 4, INVTYPE_CHEST = 5, INVTYPE_ROBE = 5,
    INVTYPE_WAIST = 6, INVTYPE_LEGS = 7, INVTYPE_FEET = 8, INVTYPE_WRIST = 9, INVTYPE_HAND = 10, INVTYPE_FINGER = 11,
    INVTYPE_TRINKET = 13, INVTYPE_CLOAK = 15, INVTYPE_WEAPON = 16, INVTYPE_2HWEAPON = 16, INVTYPE_WEAPONMAINHAND = 16,
    INVTYPE_WEAPONOFFHAND = 17, INVTYPE_SHIELD = 17, INVTYPE_HOLDABLE = 17, INVTYPE_RANGED = 18, INVTYPE_RANGEDRIGHT = 18,
    INVTYPE_THROWN = 18, INVTYPE_RELIC = 18,
}
-- The changes, sorted by size: { { label, delta }, ... }. `names` turns a stat's key into words (the game's strings).
function ns.StatDiff16(new, old, names)
    if type(new) ~= "table" then return {} end
    old = type(old) == "table" and old or {}
    names = names or _G
    local keys, out = {}, {}
    for k, v in pairs(new) do if type(v) == "number" then keys[k] = true end end
    for k, v in pairs(old) do if type(v) == "number" then keys[k] = true end end
    for k in pairs(keys) do
        local d = (tonumber(new[k]) or 0) - (tonumber(old[k]) or 0)
        local label = type(k) == "string" and names[k]
        if d ~= 0 and type(label) == "string" and label ~= "" and not k:find("^EMPTY_SOCKET") then
            out[#out + 1] = { label, d }
        end
    end
    table.sort(out, function(a, b)
        if math.abs(a[2]) ~= math.abs(b[2]) then return math.abs(a[2]) > math.abs(b[2]) end
        return a[1] < b[1]
    end)
    return out
end
function ns.StatDiffLine16(label, delta)
    local d = (math.floor(delta) == delta) and format("%+d", delta) or format("%+.1f", delta)
    return d .. " " .. label
end
local function Stats(link)
    local get = C_Item and C_Item.GetItemStats
    if type(get) ~= "function" then return nil end
    local ok, t = pcall(get, link)
    if ok and type(t) == "table" then return t end
    return nil
end
local function OnItem(tip)
    if type(ns.db) ~= "table" or ns.db.tipStatDiff16 ~= true then return end
    if tip ~= GameTooltip or not tip.GetItem then return end
    local ok, _, link = pcall(tip.GetItem, tip)
    if not ok or type(link) ~= "string" or ns:IsSecret(link) then return end
    local instant = C_Item and C_Item.GetItemInfoInstant
    if type(instant) ~= "function" then return end
    local okI, _, _, _, loc = pcall(instant, link)
    local slot = okI and type(loc) == "string" and ns.EQUIP_SLOTS16[loc]
    if not slot then return end
    local okW, worn = pcall(GetInventoryItemLink, "player", slot)
    if not okW or ns:IsSecret(worn) then return end
    if worn == link then return end                            -- (this is what you wear)
    local diff = ns.StatDiff16(Stats(link), type(worn) == "string" and Stats(worn) or {})
    if #diff == 0 then return end
    tip:AddLine(ns:Tr("If you wear this instead:"), 0.72, 0.74, 0.80)
    local gr, gg, gb = ns:Signal("good")
    local br, bg, bb = ns:Signal("bad")
    for i = 1, math.min(8, #diff) do
        local d = diff[i]
        if d[2] > 0 then tip:AddLine("  " .. ns.StatDiffLine16(d[1], d[2]), gr, gg, gb)
        else tip:AddLine("  " .. ns.StatDiffLine16(d[1], d[2]), br, bg, bb) end
    end
end
ns:NewModule("tipStatDiff16", function()
    local fn = ns:Guard("Stat changes", OnItem)
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, fn)
    elseif GameTooltip then
        ns:HookScriptOn("Stat changes", GameTooltip, "OnTooltipSetItem", fn)
    end
end)
