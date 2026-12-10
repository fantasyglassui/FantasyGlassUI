local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (14.5) Gear plan (/fgui gearplan): for each slot, what you wear and the next upgrades you know of, with the
-- boss and the place each drops in. It reads the loot browser (what dropped where while you played, on any of
-- your characters), the game's dungeon journal where it has one, and your wishlist. "Upgrade" is the same plain
-- item-level comparison as the green arrows: worth a look, not a verdict on stats. Click an item to star it on
-- the wishlist, so it is called out when it drops or its boss is your target.
------------------------------------------------------------------------------------------

local SLOTS = { { 1, "INVTYPE_HEAD" }, { 2, "INVTYPE_NECK" }, { 3, "INVTYPE_SHOULDER" }, { 15, "INVTYPE_CLOAK" }, { 5, "INVTYPE_CHEST" },
    { 9, "INVTYPE_WRIST" }, { 10, "INVTYPE_HAND" }, { 6, "INVTYPE_WAIST" }, { 7, "INVTYPE_LEGS" }, { 8, "INVTYPE_FEET" },
    { 11, "INVTYPE_FINGER" }, { 12, "INVTYPE_FINGER" }, { 13, "INVTYPE_TRINKET" }, { 14, "INVTYPE_TRINKET" },
    { 16, "INVTYPE_WEAPONMAINHAND" }, { 17, "INVTYPE_WEAPONOFFHAND" }, { 18, "INVTYPE_RANGED" } }
local SLOT_WORDS = { [1] = "Head", [2] = "Neck", [3] = "Shoulder", [5] = "Chest", [6] = "Waist", [7] = "Legs", [8] = "Feet", [9] = "Wrist",
    [10] = "Hands", [11] = "Finger", [12] = "Finger", [13] = "Trinket", [14] = "Trinket", [15] = "Back", [16] = "Main Hand", [17] = "Off Hand", [18] = "Ranged" }

local function ItemID(link)
    if type(link) ~= "string" or Secret(link) then return nil end
    return tonumber(link:match("|Hitem:(%d+)"))
end
local function ItemLevel(link)
    if type(link) ~= "string" or Secret(link) or not (C_Item and C_Item.GetDetailedItemLevelInfo) then return nil end
    local ok, v = pcall(C_Item.GetDetailedItemLevelInfo, link)
    if ok and type(v) == "number" and not Secret(v) then return v end
end
local function EquipLoc(link)
    local ok, _, _, _, loc = pcall(C_Item.GetItemInfoInstant, link)
    return ok and type(loc) == "string" and loc or nil
end

-- Every item the add-on knows a source for: { [id] = { link, from = { "Boss (Place)" } } }.
local function Known()
    local out = {}
    local function Note(link, boss, inst)
        local id = ItemID(link)
        if not id then return end
        local e = out[id] or { link = link, from = {} }
        out[id] = e
        if boss and #e.from < 3 then
            local where = inst and format("%s (%s)", boss, inst) or boss
            local dup = false
            for _, f in ipairs(e.from) do if f == where then dup = true end end
            if not dup then e.from[#e.from + 1] = where end
        end
    end
    local book = type(ns.root) == "table" and type(ns.root.lootBook) == "table" and ns.root.lootBook or {}
    for inst, bosses in pairs(book) do
        for boss, rec in pairs(type(bosses) == "table" and bosses or {}) do
            for _, it in pairs(type(rec) == "table" and type(rec.items) == "table" and rec.items or {}) do
                if type(it) == "table" then Note(it.link, boss, inst) end
            end
        end
    end
    local okJ, journal = pcall(ns.LootJournal or function() return nil end)
    for inst, bosses in pairs(okJ and type(journal) == "table" and journal or {}) do
        for boss, links in pairs(bosses) do for _, l in ipairs(links) do Note(l, boss, inst) end end
    end
    local wish = type(ns.root) == "table" and type(ns.root.lootWish) == "table" and ns.root.lootWish or {}
    for _, w in pairs(wish) do if type(w) == "table" then Note(w.link) end end
    return out
end

-- The plan (pure): items = { { id, link, ilvl, loc, by, from } } that are upgrades; worn = { [slot] = ilvl }.
-- Returns { { slot, loc, worn, picks = { best first, three at most } } } in the slots' order. A ring or trinket goes
-- to the weaker of the two you wear only (so it is not listed twice).
function ns.Goals14GearPlan(items, worn)
    local bySlot = {}
    for _, it in ipairs(items or {}) do
        local slots = ns.EQUIP_SLOTS and ns.EQUIP_SLOTS[it.loc]
        if slots then
            local pick
            for _, s in ipairs(slots) do if not pick or (worn[s] or 0) < (worn[pick] or 0) then pick = s end end
            local gain = (tonumber(it.ilvl) or 0) - (worn[pick] or 0)
            if gain > 0 then
                bySlot[pick] = bySlot[pick] or {}
                table.insert(bySlot[pick], { id = it.id, link = it.link, ilvl = it.ilvl, by = gain, from = it.from })
            end
        end
    end
    local out = {}
    for _, s in ipairs(SLOTS) do
        local picks = bySlot[s[1]] or {}
        table.sort(picks, function(a, b) if a.by ~= b.by then return a.by > b.by end return a.id < b.id end)
        while #picks > 3 do table.remove(picks) end
        out[#out + 1] = { slot = s[1], loc = s[2], worn = worn[s[1]], picks = picks }
    end
    return out
end

-- (15.5) The gear score by slot against the plan (pure): rows from Goals14GearPlan. Each slot's aim is its best pick
-- (what you wear when nothing better is known); score = worn / aim, in %. Returns { [slot] = pct }, the whole (the
-- worn item levels against the aims, all slots together) and how many slots are already at their aim.
function ns.GearPlanScore155(rows)
    local by, worn, aim, done = {}, 0, 0, 0
    for _, row in ipairs(type(rows) == "table" and rows or {}) do
        local w = tonumber(row.worn) or 0
        local best = w
        for _, p in ipairs(type(row.picks) == "table" and row.picks or {}) do best = math.max(best, tonumber(p.ilvl) or 0) end
        if best > 0 then
            by[row.slot] = math.floor(w * 100 / best + 0.5)
            worn, aim = worn + w, aim + best
            if w >= best then done = done + 1 end
        end
    end
    return by, aim > 0 and math.floor(worn * 100 / aim + 0.5) or nil, done
end

function ns:ShowGearPlan()
    local worn = {}
    for _, s in ipairs(SLOTS) do
        local link = GetInventoryItemLink and GetInventoryItemLink("player", s[1])
        worn[s[1]] = ItemLevel(link) or 0
    end
    local items = {}
    for id, e in pairs(Known()) do
        local lvl, loc = ItemLevel(e.link), EquipLoc(e.link)
        local ok, up = false, false
        if lvl and loc and ns.IsUpgrade then ok, up = pcall(ns.IsUpgrade, ns, e.link, lvl) end    -- (it also leaves out what your class can't wear)
        if ok and up == true then items[#items + 1] = { id = id, link = e.link, ilvl = lvl, loc = loc, from = e.from } end
    end
    local dim = ns:ToneHex("dim")
    local lines = {}
    local any = 0
    local rows = ns.Goals14GearPlan(items, worn)
    local score, whole, done = ns.GearPlanScore155(rows)                    -- (15.5) the gear score against the plan
    if whole then
        lines[#lines + 1] = { left = ns:AccentHex() .. format(ns:Tr("Gear score against the plan: %d%%"), whole) .. "|r",
            right = dim .. format(ns:Tr("%d of %d slots at their aim"), done, #rows) .. "|r" }
    end
    for _, row in ipairs(rows) do
        local label = _G[row.loc]
        if type(label) ~= "string" or Secret(label) or row.slot == 16 or row.slot == 17 then label = ns:Tr(SLOT_WORDS[row.slot]) end
        local pct = score[row.slot]
        local pctText = pct and ("  " .. (pct >= 100 and ns:SignalHex("good") or "") .. pct .. "%" .. (pct >= 100 and "|r" or "")) or ""
        lines[#lines + 1] = { left = ns:AccentHex() .. label .. "|r", right = dim .. format(ns:Tr("wearing item level %d"), row.worn or 0) .. "|r" .. pctText }
        if #row.picks == 0 then
            lines[#lines + 1] = { left = dim .. "    " .. ns:Tr("no upgrade known yet") .. "|r" }
        end
        for _, p in ipairs(row.picks) do
            any = any + 1
            local star = (ns.LootWished and ns.LootWished(p.id)) and ((ns.LOOT_STAR or "*") .. " ") or ""
            lines[#lines + 1] = { left = "    " .. star .. (p.link or ""), link = p.link,
                right = ns:SignalHex("good") .. "+" .. p.by .. "|r" .. ((p.from and p.from[1]) and (dim .. "  " .. p.from[1] .. "|r") or ""),
                click = function() if ns.LootWishToggle then ns.LootWishToggle(p.link); ns:ShowGearPlan() end end }
        end
    end
    if any == 0 then table.insert(lines, 1, { left = dim .. ns:Tr("No upgrades known yet: the plan fills in as bosses die around you and as you star items in /fgui drops.") .. "|r", wrap = true }) end
    return ns:ShowList("GearPlan", "Gear plan", lines,
        "By item level, from the loot browser and your wishlist. Click an item to star it on the wishlist.", 540, 440)
end
