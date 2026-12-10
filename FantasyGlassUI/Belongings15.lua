local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (15.0) Bags, mail, vendors and characters (ideas 62-77). It only reads and suggests: nothing here takes,
-- sells, mails, moves or destroys an item. Saved per character under root.inventory.chars[key] (so forgetting
-- a character forgets these too), item notes account-wide under root.itemNotes.
--   /fgui find <word>     one search over every character's bags, bank, mail and guild bank (62)
--   /fgui banktabs        a suggested bank tab for reagents, gear sets, quest items... (63)
--   /fgui itemage         what has sat unchanged longest in your bags and bank (64)
--   /fgui clutter         soulbound gear no gear set uses, old or long unused (65)
--   /fgui setshared       items two or more gear sets share (66; also said in the item's tooltip)
--   /fgui mailcal         when the mail on each character leaves, day by day (68)
--   /fgui itemnote        your own note on an item, in its tooltip and at a vendor who sells it (69)
--   /fgui alttasks        what each character should do next (72)
--   /fgui ilvl            each character's item level over time (74)
--   /fgui questclean      quest items no quest in your log needs any more (76)
-- and: repairs by week under /fgui repair (70), more on each line of /fgui alts (71), /fgui recap played (73),
-- reagent and ammo bars (reagentBars, 75), and a quality tint in the bag window (bagQualityTint, 77).
------------------------------------------------------------------------------------------
local floor, min, max = math.floor, math.min, math.max
local DAY = 86400

local function Num(v)
    if Secret(v) or type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return nil end
    return v
end
local function Str(v) if type(v) == "string" and not Secret(v) then return v end end
local function Now() local ok, t = pcall(time); return (ok and Num(t)) or 0 end
local function ItemID(link)
    if type(link) == "number" then return link end
    link = Str(link)
    return link and tonumber(link:match("item:(%d+)")) or nil
end
local function LinkName(link)
    link = Str(link)
    return link and link:match("%[(.-)%]") or nil
end
local function Days(seconds) return max(0, floor((tonumber(seconds) or 0) / DAY)) end

-- The saved records: root.inventory, and this character's part of it (made when asked to).
local function Inv()
    local root = ns.root
    if type(root) ~= "table" then return nil end
    if type(root.inventory) ~= "table" then root.inventory = {} end
    if type(root.inventory.chars) ~= "table" then root.inventory.chars = {} end
    if type(root.inventory.guilds) ~= "table" then root.inventory.guilds = {} end
    return root.inventory
end
local function Mine()
    local inv = Inv()
    if not inv then return nil end
    local key = ns:CharKey()
    if type(inv.chars[key]) ~= "table" then inv.chars[key] = {} end
    return inv.chars[key], key
end
ns.Belong15Mine = Mine

-- What a stored character is called: the name, without the realm.
local function NameOf(key)
    if type(key) ~= "string" then return tostring(key) end
    if ns.StorageLabel then local ok, n = pcall(ns.StorageLabel, key); if ok and type(n) == "string" then return n end end
    return key:match("^(.-) %- .+$") or key
end

-- An item's kind from the game: class id, subclass id, equip slot (nil when the game can't say).
local function Kind(item)
    local fn = C_Item and C_Item.GetItemInfoInstant
    if type(fn) ~= "function" or item == nil then return nil end
    local ok, _, _, equipLoc, _, _, classID, subID = pcall(fn, item)
    if not ok then return nil end
    return Num(classID), Num(subID), Str(equipLoc)
end

-- Every slot of these bags: fn(bag, slot, info) for each item.
local function EachSlot(bags, fn)
    local C = C_Container
    if not (C and C.GetContainerNumSlots and C.GetContainerItemInfo) then return end
    for _, bag in ipairs(bags) do
        local okN, n = pcall(C.GetContainerNumSlots, bag)
        for slot = 1, (okN and Num(n)) or 0 do
            local ok, info = pcall(C.GetContainerItemInfo, bag, slot)
            if ok and type(info) == "table" and Str(info.hyperlink) then fn(bag, slot, info) end
        end
    end
end
local function BagList() return ns.BagList or { 0, 1, 2, 3, 4 } end
local function BankOpen()
    local bank = _G.BankFrame
    return type(bank) == "table" and bank.IsShown and ns.Yes(bank:IsShown()) or false
end
local function BankList() return BankOpen() and ns.BankBagList and ns.BankBagList() or {} end

------------------------------------------------------------------------------------------
-- (62) Item search across characters
------------------------------------------------------------------------------------------
ns.FIND15_PLACES = { { "bags", "bags" }, { "bank", "bank" }, { "mailItems", "mail" } }
-- Every item whose name holds `query`, across inv.chars (bags, bank, mail) and inv.guilds. Returns
-- { { id, name, link, total, places = { { owner, where, n } } } }, by name, and the number found in all.
function ns.Find15(inv, query, myKey)
    local out, byID = {}, {}
    query = type(query) == "string" and ns.Trim(query):lower() or ""
    if query == "" or type(inv) ~= "table" then return out, 0 end
    local function add(owner, where, it)
        if type(it) ~= "table" then return end
        local name = LinkName(it[1])
        if not name or not name:lower():find(query, 1, true) then return end
        local id = ItemID(it[1]) or name
        local e = byID[id]
        if not e then e = { id = id, name = name, link = it[1], total = 0, places = {}, at = {} }; byID[id] = e; out[#out + 1] = e end
        local n = tonumber(it[2]) or 1
        e.total = e.total + n
        local k = owner .. "\1" .. where
        if e.at[k] then e.at[k].n = e.at[k].n + n
        else e.at[k] = { owner = owner, where = where, n = n }; e.places[#e.places + 1] = e.at[k] end
    end
    for key, c in pairs(type(inv.chars) == "table" and inv.chars or {}) do
        if type(c) == "table" then
            for _, p in ipairs(ns.FIND15_PLACES) do
                for _, it in ipairs(type(c[p[1]]) == "table" and c[p[1]] or {}) do add(key, p[2], it) end
            end
        end
    end
    for gkey, g in pairs(type(inv.guilds) == "table" and inv.guilds or {}) do
        for _, tab in pairs(type(g) == "table" and type(g.tabs) == "table" and g.tabs or {}) do
            for _, it in ipairs(type(tab) == "table" and type(tab.items) == "table" and tab.items or {}) do add("guild:" .. gkey, "guild bank", it) end
        end
    end
    local found = 0
    for _, e in ipairs(out) do
        e.at = nil
        found = found + e.total
        table.sort(e.places, function(a, b)
            if (a.owner == myKey) ~= (b.owner == myKey) then return a.owner == myKey end
            if a.owner ~= b.owner then return a.owner < b.owner end
            return a.where < b.where
        end)
    end
    table.sort(out, function(a, b) if a.name ~= b.name then return a.name < b.name end return tostring(a.id) < tostring(b.id) end)
    return out, found
end

-- The list window's lines for those results (at most `cap` items).
function ns.Find15Lines(results, cap)
    local lines = {}
    for i, e in ipairs(results or {}) do
        if i > (cap or 60) then
            lines[#lines + 1] = { left = format(ns:Tr("%d more: search for a longer word."), #results - i + 1), tone = "dim" }
            break
        end
        lines[#lines + 1] = { left = e.link or e.name, right = tostring(e.total), link = e.link }
        for _, p in ipairs(e.places) do
            local who = p.owner:find("^guild:") and p.owner:gsub("^guild:", ""):gsub(" %- .*$", "") or NameOf(p.owner)
            lines[#lines + 1] = { left = who .. "  |cff9aa4b4" .. ns:Tr(p.where) .. "|r", right = tostring(p.n), indent = 16, tone = "dim" }
        end
    end
    return lines
end

local findQuery = ""
function ns:ShowFind15(text, fromBox)
    local inv = Inv()
    findQuery = ns.Trim(text or "")
    local results = ns.Find15(inv, findQuery, ns:CharKey())
    local lines = ns.Find15Lines(results, 60)
    if findQuery == "" then lines = { { left = ns:Tr("Type part of an item's name in the box above, then Enter."), tone = "dim" } }
    elseif #lines == 0 then lines = { { left = format(ns:Tr("Nothing called \"%s\" on any of your characters."), findQuery), tone = "dim" } } end
    local w = ns:ShowList("FindItem15", "Find an item", lines, "Bags, bank, mail and guild bank of every character, as last recorded.", 460, 420)
    if w and not rawget(w, "suiFind15") and ns.CreateEditBox then
        local box = ns:CreateEditBox(w, 150, 20, "Search")
        box:SetPoint("TOPRIGHT", w, "TOPRIGHT", -36, -9)
        w.title:SetPoint("RIGHT", box, "LEFT", -8, 0)
        box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
        box:SetScript("OnEnterPressed", function(self)                 -- (Enter searches; the box keeps the cursor)
            local t = Str(self:GetText()) or ""
            if ns.Trim(t) ~= findQuery then ns:ShowFind15(t, true) end
        end)
        w.suiFind15 = box
    end
    local box = w and rawget(w, "suiFind15")
    if box and not fromBox and Str(box:GetText()) ~= findQuery then box:SetText(findQuery) end
    if box and not fromBox and findQuery == "" and box.SetFocus then pcall(box.SetFocus, box) end
    return w, results
end

------------------------------------------------------------------------------------------
-- (62, 68) The mailbox, recorded at each visit: its items (for the search and the tooltip counts) and its
-- letters with the day each leaves (for the calendar).
------------------------------------------------------------------------------------------
-- letters: ns.MailRead's; attach(i) -> { { link, count, quality, icon } }. Returns items, kept letters.
function ns.MailRecord15(letters, attach, now, patterns)
    local items, kept = {}, {}
    for _, l in ipairs(type(letters) == "table" and letters or {}) do
        if type(l) == "table" then
            local kind, item = "other", nil
            if ns.MailKind then kind, item = ns.MailKind(l, patterns) end
            local list = (l.hasItem and attach) and attach(l.index) or {}
            for _, it in ipairs(list) do items[#items + 1] = it end
            local days = Num(l.daysLeft)
            if days and #kept < 100 then
                kept[#kept + 1] = { exp = floor(now + days * DAY), kind = kind, what = item or (kind == "player" or kind == "cod") and Str(l.sender) or Str(l.subject),
                    money = Num(l.money) or 0, cod = Num(l.cod) or 0, items = #list }
            end
        end
    end
    return items, kept
end

local function ReadAttachments(index)
    local out = {}
    if type(GetInboxItem) ~= "function" or type(index) ~= "number" then return out end
    for a = 1, tonumber(ATTACHMENTS_MAX_RECEIVE) or 16 do
        local ok, name, itemID, icon, count, quality = pcall(GetInboxItem, index, a)
        if ok and Str(name) then
            local link
            if type(GetInboxItemLink) == "function" then
                local okL, l = pcall(GetInboxItemLink, index, a)
                link = okL and Str(l) or nil
            end
            if not link and Num(itemID) then link = "|cffffffff|Hitem:" .. format("%d", itemID) .. "|h[" .. name .. "]|h|r" end
            if link then out[#out + 1] = { link, Num(count) or 1, Num(quality) or 1, Num(icon) or Str(icon) } end
        end
    end
    return out
end

function ns:MailSnapshot15()
    local me = Mine()
    if not me or not ns.MailRead then return nil end
    local now = Now()
    me.mailItems, me.letters = ns.MailRecord15(ns.MailRead(), ReadAttachments, now, ns.MailPatterns and ns.MailPatterns() or {})
    me.mailTime = now
    if ns.StorageDirty then pcall(ns.StorageDirty) end            -- (the tooltip counts take the mail in)
    return me
end

------------------------------------------------------------------------------------------
-- (68) Mail expiry calendar
------------------------------------------------------------------------------------------
-- Every recorded letter still waiting, by character and day: { { key, day (days from now), letters, money, soonest } }
-- soonest first. A letter already gone (its day passed) is left out.
function ns.MailCalendar15(chars, now)
    local out, at = {}, {}
    for key, c in pairs(type(chars) == "table" and chars or {}) do
        for _, l in ipairs(type(c) == "table" and type(c.letters) == "table" and c.letters or {}) do
            local exp = type(l) == "table" and Num(l.exp)
            if exp and exp > now then
                local day = floor((exp - now) / DAY)
                local k = key .. "\1" .. day
                local e = at[k]
                if not e then e = { key = key, day = day, letters = {}, money = 0, soonest = exp }; at[k] = e; out[#out + 1] = e end
                e.letters[#e.letters + 1] = l
                e.money = e.money + (Num(l.money) or 0)
                if exp < e.soonest then e.soonest = exp end
            end
        end
    end
    table.sort(out, function(a, b) if a.soonest ~= b.soonest then return a.soonest < b.soonest end return a.key < b.key end)
    return out
end

local function InDays(d)
    if d < 1 then return ns:Tr("under a day") end
    return format(ns:TrN(d, "%d day", "%d days"), d)
end
function ns:ShowMailCalendar15()
    local inv = Inv()
    local now = Now()
    local lines = {}
    for _, e in ipairs(ns.MailCalendar15(inv and inv.chars, now)) do
        local tip = { NameOf(e.key) }
        for _, l in ipairs(e.letters) do
            local kind = ns.MAIL_KIND_NAMES and ns.MAIL_KIND_NAMES[l.kind] or "Other mail"
            tip[#tip + 1] = ns:Tr(kind) .. (l.what and (": " .. l.what) or "") .. (((Num(l.money) or 0) > 0) and ("  " .. ns:Coins(l.money)) or "")
                .. (((Num(l.items) or 0) > 0) and ("  " .. format(ns:TrN(l.items, "%d item", "%d items"), l.items)) or "")
        end
        lines[#lines + 1] = {
            left = NameOf(e.key) .. "  " .. format(ns:TrN(#e.letters, "%d letter", "%d letters"), #e.letters) .. (e.money > 0 and ("  " .. ns:Coins(e.money)) or ""),
            right = InDays(e.day), tone = e.day < 3 and "bad" or nil, tip = tip }
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("No mail recorded. Open the mailbox once on each character."), tone = "dim" } end
    return ns:ShowList("MailCal15", "When your mail leaves", lines, "From each character's last visit to a mailbox. Letters are returned or deleted on their day.", 440, min(420, 90 + #lines * 22))
end

------------------------------------------------------------------------------------------
-- (64) Item age: how long each item has sat with the same count in your bags (or bank). A count that
-- changes (used, sold, added to) starts the clock again. ages[id] = { at, n, link }.
------------------------------------------------------------------------------------------
function ns.ItemAgeUpdate15(ages, seen, now)
    if type(ages) ~= "table" or type(seen) ~= "table" then return 0 end
    local changed = 0
    for id, s in pairs(seen) do
        local a = ages[id]
        if type(a) ~= "table" then ages[id] = { at = now, n = s.n, link = s.link }; changed = changed + 1
        elseif a.n ~= s.n then a.at, a.n, a.link = now, s.n, s.link or a.link; changed = changed + 1 end
    end
    for id in pairs(ages) do if seen[id] == nil then ages[id] = nil; changed = changed + 1 end end
    return changed
end
local function ScanCounts(bags)
    local seen = {}
    EachSlot(bags, function(_, _, info)
        local id = Num(info.itemID) or ItemID(info.hyperlink)
        if id then
            local s = seen[id]
            if not s then s = { n = 0, link = info.hyperlink }; seen[id] = s end
            s.n = s.n + (Num(info.stackCount) or 1)
        end
    end)
    return seen
end
function ns:ItemAgeScan15()
    local me = Mine()
    if not me then return end
    local now = Now()
    if type(me.ageBags) ~= "table" then me.ageBags = {} end
    ns.ItemAgeUpdate15(me.ageBags, ScanCounts(BagList()), now)
    if BankOpen() then
        if type(me.ageBank) ~= "table" then me.ageBank = {} end
        ns.ItemAgeUpdate15(me.ageBank, ScanCounts(BankList()), now)
    end
end
-- The oldest first: { { id, link, days, where } } from this character's records.
function ns.ItemAgeList15(me, now)
    local out = {}
    for _, p in ipairs({ { "ageBags", "bags" }, { "ageBank", "bank" } }) do
        for id, a in pairs(type(me) == "table" and type(me[p[1]]) == "table" and me[p[1]] or {}) do
            if type(a) == "table" and Num(a.at) then out[#out + 1] = { id = id, link = a.link, days = Days(now - a.at), where = p[2], at = a.at } end
        end
    end
    table.sort(out, function(a, b) if a.at ~= b.at then return a.at < b.at end return tostring(a.id) < tostring(b.id) end)
    return out
end
function ns:ShowItemAge15()
    pcall(ns.ItemAgeScan15, ns)
    local list = ns.ItemAgeList15(Mine(), Now())
    local lines = {}
    for i, a in ipairs(list) do
        if i > 40 then break end
        lines[#lines + 1] = { left = Str(a.link) or ("item:" .. tostring(a.id)), link = Str(a.link), right = InDays(a.days) .. "  |cff9aa4b4" .. ns:Tr(a.where) .. "|r" }
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("Nothing recorded yet."), tone = "dim" } end
    return ns:ShowList("ItemAge15", "Unused the longest", lines, "How long each item has kept the same count, since the add-on first saw it. The bank counts from your last visit.", 460, 420)
end

------------------------------------------------------------------------------------------
-- (66) Gear set conflicts: an item two or more saved gear sets use.
------------------------------------------------------------------------------------------
-- sets = { { name, ids = { [slot] = itemID } } } -> { [itemID] = { names, A to Z } } for items in two or more.
function ns.SetShared15(sets)
    local by = {}
    for _, s in ipairs(type(sets) == "table" and sets or {}) do
        if type(s) == "table" and type(s.name) == "string" then
            local once = {}
            for _, id in pairs(type(s.ids) == "table" and s.ids or {}) do
                if type(id) == "number" and id > 1 and not once[id] then
                    once[id] = true
                    by[id] = by[id] or {}
                    table.insert(by[id], s.name)
                end
            end
        end
    end
    for id, names in pairs(by) do
        if #names < 2 then by[id] = nil else table.sort(names) end
    end
    return by
end
local sharedCache
function ns:SetSharedNow15()
    if sharedCache then return sharedCache end
    local sets = {}
    local E = C_EquipmentSet
    if type(E) == "table" and type(E.GetEquipmentSetIDs) == "function" and type(E.GetItemIDs) == "function" and type(E.GetEquipmentSetInfo) == "function" then
        local ok, ids = pcall(E.GetEquipmentSetIDs)
        for _, setID in ipairs((ok and type(ids) == "table") and ids or {}) do
            local okN, name = pcall(E.GetEquipmentSetInfo, setID)
            local okI, items = pcall(E.GetItemIDs, setID)
            if okN and Str(name) and okI and type(items) == "table" then sets[#sets + 1] = { name = name, ids = items } end
        end
    end
    sharedCache = ns.SetShared15(sets)
    return sharedCache
end
function ns:ShowSetShared15()
    local lines = {}
    local list = {}
    for id, names in pairs(ns:SetSharedNow15()) do list[#list + 1] = { id = id, names = names } end
    table.sort(list, function(a, b) return a.id < b.id end)
    for _, e in ipairs(list) do
        local okL, _, link = pcall(ns.GetItemInfo, ns, e.id)
        link = okL and Str(link) or nil
        lines[#lines + 1] = { left = link or ("item:" .. e.id), link = link, right = table.concat(e.names, ", ") }
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("No item is in two of your gear sets."), tone = "dim" } end
    return ns:ShowList("SetShared15", "Items your gear sets share", lines, "Bank one of these and every set that uses it is short. The item's tooltip says so too.", 460, min(400, 90 + #lines * 22))
end

------------------------------------------------------------------------------------------
-- (65) Soulbound clutter: gear bound to you that no gear set uses, well below what you wear or long unused.
------------------------------------------------------------------------------------------
local KEEP_SLOTS = { INVTYPE_TABARD = true, INVTYPE_BODY = true, INVTYPE_NON_EQUIP = true, INVTYPE_NON_EQUIP_IGNORE = true,
    INVTYPE_PROFESSION_TOOL = true, INVTYPE_PROFESSION_GEAR = true, INVTYPE_BAG = true, INVTYPE_QUIVER = true, [""] = true }
-- c = { classID, subID, equipLoc, bound, inSet, keep, upgrade, ilvl, ageDays }; worn = your average item level.
-- Returns the reason it looks like clutter, or nil.
function ns.ClutterWhy15(c, worn)
    if type(c) ~= "table" or not (c.classID == 2 or c.classID == 4) or not c.bound or c.inSet or c.keep or c.upgrade then return nil end
    if KEEP_SLOTS[c.equipLoc or ""] then return nil end
    if c.classID == 2 and c.subID == 20 then return nil end                     -- (a fishing pole)
    if type(worn) == "number" and type(c.ilvl) == "number" and c.ilvl <= worn - 10 then
        return format(ns:Tr("item level %d, you wear %d"), c.ilvl, floor(worn + 0.5))
    end
    if type(c.ageDays) == "number" and c.ageDays >= 30 then return format(ns:Tr("unused for %d days"), c.ageDays) end
    return nil
end
function ns:Clutter15()
    local out = {}
    local me = Mine()
    local worn
    if GetAverageItemLevel then local ok, _, w = pcall(GetAverageItemLevel); worn = ok and Num(w) or nil end
    local now = Now()
    local function look(bags, where)
        EachSlot(bags, function(_, _, info)
            local link = info.hyperlink
            local classID, subID, equipLoc = Kind(link)
            if not ((classID == 2 or classID == 4) and ns.Is(info.isBound, true)) then return end
            local id = Num(info.itemID) or ItemID(link)
            local ilvl
            if C_Item and C_Item.GetDetailedItemLevelInfo then local ok, l = pcall(C_Item.GetDetailedItemLevelInfo, link); ilvl = ok and Num(l) or nil end
            local age = me and type(me[where == "bank" and "ageBank" or "ageBags"]) == "table" and me[where == "bank" and "ageBank" or "ageBags"][id]
            local upgrade = false
            if ns.IsUpgrade then local ok, u = pcall(ns.IsUpgrade, ns, link, ilvl); upgrade = ok and u and true or false end
            local why = ns.ClutterWhy15({ classID = classID, subID = subID, equipLoc = equipLoc, bound = ns.Is(info.isBound, true), ilvl = ilvl, upgrade = upgrade,
                inSet = ns.InGearSet and ns:InGearSet(id) or false, keep = ns:ItemListState(id) == "keep",
                ageDays = type(age) == "table" and Num(age.at) and Days(now - age.at) or nil }, worn)
            if why then
                local price = select(11, ns:GetItemInfo(link))
                out[#out + 1] = { link = link, why = why, where = where, price = Num(price) or 0 }
            end
        end)
    end
    look(BagList(), "bags")
    if BankOpen() then look(BankList(), "bank") end
    return out
end
function ns:ShowClutter15()
    local lines = {}
    for _, c in ipairs(ns:Clutter15()) do
        lines[#lines + 1] = { left = c.link, link = c.link, right = (c.price > 0 and ns:Coins(c.price) or ns:Tr("no vendor price")) }
        lines[#lines + 1] = { left = c.why .. "  |cff9aa4b4(" .. ns:Tr(c.where) .. ")|r", indent = 16, tone = "dim" }
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("No old soulbound gear found. Open the bank to look there too."), tone = "dim" } end
    if ns.SoulboundSummaryLines155 then                       -- (15.5, idea 98) what all your bound gear is worth, first
        local okS, top = pcall(ns.SoulboundSummaryLines155, ns)
        for i, l in ipairs(okS and top or {}) do table.insert(lines, i, l) end
    end
    return ns:ShowList("Clutter15", "Soulbound gear to clear out", lines, "Bound gear in no gear set, well below what you wear or unused for a month. Sell, disenchant or keep it: your choice.", 460, 420)
end

------------------------------------------------------------------------------------------
-- (63) Bank tabs by purpose: where each kind of item could live.
------------------------------------------------------------------------------------------
ns.BANK_PURPOSES15 = { "Reagents", "Gear sets", "Other gear", "Consumables", "Quest items", "Recipes", "Other" }
local PURPOSE_WORDS = {
    ["Reagents"] = { "reag", "mat", "trade", "craft", "cloth", "herb", "ore" }, ["Gear sets"] = { "set", "gear", "spec" },
    ["Other gear"] = { "gear", "armor", "armour", "weapon", "old" }, ["Consumables"] = { "consum", "potion", "food", "flask", "elixir" },
    ["Quest items"] = { "quest" }, ["Recipes"] = { "recipe", "pattern", "plan" }, ["Other"] = { "misc", "other", "junk" },
}
-- The game's own tab settings: the bag flag that means each purpose (when this client has them).
local function PurposeFlag(purpose)
    local F = Enum and Enum.BagSlotFlags
    if type(F) ~= "table" then return nil end
    local name = ({ ["Reagents"] = "ClassProfessionGoods", ["Gear sets"] = "ClassEquipment", ["Other gear"] = "ClassEquipment",
        ["Consumables"] = "ClassConsumables", ["Quest items"] = "ClassQuestItems", ["Recipes"] = "ClassReagents" })[purpose]
    return name and Num(F[name]) or nil
end
-- What an item is for, from its class and whether a gear set uses it.
function ns.BankPurpose15(classID, inSet, isReagent)
    if classID == 2 or classID == 4 then return inSet and "Gear sets" or "Other gear" end
    if classID == 7 or isReagent then return "Reagents" end
    if classID == 0 then return "Consumables" end
    if classID == 12 then return "Quest items" end
    if classID == 9 then return "Recipes" end
    return "Other"
end
-- items = { { purpose, tab (number or nil) } }; tabs = { { name, flags } } in order. Returns
-- { { purpose, count, home (tab number or nil), why = "flag"|"name"|"most", away (stacks elsewhere) } }.
function ns.BankTabPlan15(items, tabs)
    local by = {}
    for _, it in ipairs(type(items) == "table" and items or {}) do
        local p = it.purpose or "Other"
        local e = by[p]
        if not e then e = { purpose = p, count = 0, inTab = {} }; by[p] = e end
        e.count = e.count + 1
        if type(it.tab) == "number" then e.inTab[it.tab] = (e.inTab[it.tab] or 0) + 1 end
    end
    local out = {}
    for _, p in ipairs(ns.BANK_PURPOSES15) do
        local e = by[p]
        if e then
            local home, why
            for i, t in ipairs(type(tabs) == "table" and tabs or {}) do
                local flag = PurposeFlag(p)
                if not home and flag and type(t.flags) == "number" and bit and bit.band and bit.band(t.flags, flag) ~= 0 then home, why = i, "flag" end
            end
            for i, t in ipairs(type(tabs) == "table" and tabs or {}) do
                local name = type(t.name) == "string" and t.name:lower() or ""
                for _, w in ipairs(PURPOSE_WORDS[p] or {}) do
                    if not home and name ~= "" and name:find(w, 1, true) then home, why = i, "name" end
                end
            end
            if not home then
                local best, n = nil, 0
                for tab, c in pairs(e.inTab) do if c > n or (c == n and best and tab < best) then best, n = tab, c end end
                if best then home, why = best, "most" end
            end
            local away = 0
            for tab, c in pairs(e.inTab) do if tab ~= home then away = away + c end end
            out[#out + 1] = { purpose = p, count = e.count, home = home, why = why, away = away }
        end
    end
    return out
end
local function BankTabs()
    local tabs = {}
    local B, E = C_Bank, Enum and Enum.BankType
    if type(B) == "table" and type(B.FetchPurchasedBankTabData) == "function" and type(E) == "table" and E.Character ~= nil then
        local ok, data = pcall(B.FetchPurchasedBankTabData, E.Character)
        for _, t in ipairs((ok and type(data) == "table") and data or {}) do
            if type(t) == "table" then tabs[#tabs + 1] = { name = Str(t.name), flags = Num(t.depositFlags) } end
        end
    end
    return tabs
end
function ns:ShowBankTabs15()
    local me = Mine()
    local items = {}
    local open = BankOpen()
    if open then
        local list = ns.BankBagList and ns.BankBagList() or {}
        for tab, bag in ipairs(list) do
            EachSlot({ bag }, function(_, _, info)
                local classID = Kind(info.hyperlink)
                local id = Num(info.itemID) or ItemID(info.hyperlink)
                items[#items + 1] = { purpose = ns.BankPurpose15(classID, ns.InGearSet and ns:InGearSet(id), nil), tab = tab }
            end)
        end
        if me then me.bankTabs = BankTabs() end
    else
        for _, it in ipairs(me and type(me.bank) == "table" and me.bank or {}) do
            local classID = Kind(it[1])
            items[#items + 1] = { purpose = ns.BankPurpose15(classID, ns.InGearSet and ns:InGearSet(ItemID(it[1])), nil) }
        end
    end
    local tabs = open and BankTabs() or (me and type(me.bankTabs) == "table" and me.bankTabs) or {}
    local lines = {}
    for _, e in ipairs(ns.BankTabPlan15(items, tabs)) do
        local where
        if e.home then
            local t = tabs[e.home]
            where = format(ns:Tr("tab %d"), e.home) .. ((t and t.name) and (" \"" .. t.name .. "\"") or "")
        else
            where = ns:Tr("a tab of their own")
        end
        local tip = { ns:Tr(e.purpose) }
        if e.why == "flag" then tip[#tip + 1] = ns:Tr("The game's own settings for that tab take this kind.")
        elseif e.why == "name" then tip[#tip + 1] = ns:Tr("That tab's name says so.")
        elseif e.why == "most" then tip[#tip + 1] = ns:Tr("Most of them are there already.") end
        if e.away > 0 then tip[#tip + 1] = format(ns:TrN(e.away, "%d stack is in another tab.", "%d stacks are in other tabs."), e.away) end
        tip[#tip + 1] = ns:Tr("Right-click a bank tab to set what the game's deposit puts in it.")
        lines[#lines + 1] = { left = ns:Tr(e.purpose) .. "  |cff9aa4b4" .. format(ns:TrN(e.count, "%d stack", "%d stacks"), e.count) .. "|r", right = where,
            tone = e.away > 0 and "warn" or nil, tip = tip }
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("This character's bank hasn't been recorded. Visit a banker on it once."), tone = "dim" } end
    return ns:ShowList("BankTabs15", "A home for everything in the bank", lines,
        open and "Suggestions only: you move the items." or "From your last visit to the bank. Open it for the tabs.", 460, min(380, 90 + #lines * 22))
end

------------------------------------------------------------------------------------------
-- (69) Item notes: your own note on an item ("buy for the mage"), in its tooltip, and said at a vendor who sells it.
------------------------------------------------------------------------------------------
-- "/fgui itemnote <item> <note>": the item (a link, "item:123" or a number) and the note ("" takes it off).
function ns.ItemNoteParse15(text)
    text = type(text) == "string" and ns.Trim(text) or ""
    local id = tonumber(text:match("^|c%x%x%x%x%x%x%x%x|Hitem:(%d+)")) or tonumber(text:match("^|Hitem:(%d+)"))
    local rest
    if id then rest = text:gsub("^|c%x%x%x%x%x%x%x%x|Hitem:.-|h.-|h|r", "", 1):gsub("^|Hitem:.-|h.-|h", "", 1)
    else
        id, rest = text:match("^item:(%d+)%s*(.*)$")
        if not id then id, rest = text:match("^(%d+)%s*(.*)$") end
        id = tonumber(id)
    end
    if not id then return nil end
    rest = ns.Trim((rest or ""):gsub("|", "")):sub(1, 120)
    return id, rest
end
local function Notes()
    if type(ns.root) ~= "table" then return {} end
    if type(ns.root.itemNotes) ~= "table" then ns.root.itemNotes = {} end
    return ns.root.itemNotes
end
function ns:ItemNote15(item)
    local id = ItemID(item)
    local n = id and type(ns.root) == "table" and type(ns.root.itemNotes) == "table" and ns.root.itemNotes[id]
    return type(n) == "string" and n ~= "" and n or nil
end
function ns:ItemNoteCommand15(text)
    local id, note = ns.ItemNoteParse15(text)
    local notes = Notes()
    if not id then
        local lines = {}
        for nid, n in pairs(notes) do
            local okL, _, link = pcall(ns.GetItemInfo, ns, nid)
            link = okL and Str(link) or nil
            lines[#lines + 1] = { left = link or ("item:" .. nid), link = link, right = n, sort = LinkName(link) or tostring(nid) }
        end
        table.sort(lines, function(a, b) return a.sort < b.sort end)
        if #lines == 0 then lines[1] = { left = ns:Tr("No item notes yet: /fgui itemnote, shift-click the item, then your note."), tone = "dim" } end
        return ns:ShowList("ItemNotes15", "Your item notes", lines, "Shown in the item's tooltip, and said when a vendor who sells it opens.", 460, min(380, 90 + #lines * 22))
    end
    if note == "" then
        local had = notes[id] ~= nil
        notes[id] = nil
        ns:Print(had and "Item note removed." or "That item has no note.")
        return false
    end
    notes[id] = note
    ns:Print("Item note kept: %s", note)
    return true
end
-- The notes on what this merchant sells: { { id, note } } (pure: ids from the merchant's list).
function ns.MerchantNotes15(ids, notes)
    local out = {}
    for _, id in ipairs(type(ids) == "table" and ids or {}) do
        local n = type(notes) == "table" and notes[id]
        if type(n) == "string" and n ~= "" then out[#out + 1] = { id = id, note = n } end
    end
    return out
end

------------------------------------------------------------------------------------------
-- (76) Quest item cleaner
------------------------------------------------------------------------------------------
-- q = { classID, isQuestItem, questID (the quest the item starts), isActive, questDone, needed (named in a quest
-- in your log) }. Returns why it looks left over, or nil.
function ns.QuestLeftover15(q)
    if type(q) ~= "table" or q.needed then return nil end
    if type(q.questID) == "number" then
        if q.questDone then return ns:Tr("the quest it starts is done") end
        return nil                                                         -- (it starts a quest you have not done)
    end
    if q.classID == 12 or q.isQuestItem then return ns:Tr("no quest in your log needs it now") end
    return nil
end
-- The words of every objective in your quest log, lower case, to look item names up in.
local function ObjectiveText()
    local QL = C_QuestLog
    local parts = {}
    if type(QL) ~= "table" or not (QL.GetNumQuestLogEntries and QL.GetInfo and QL.GetQuestObjectives) then return nil end
    local ok, n = pcall(QL.GetNumQuestLogEntries)
    for i = 1, (ok and Num(n)) or 0 do
        local okI, info = pcall(QL.GetInfo, i)
        if okI and type(info) == "table" and not info.isHeader and Num(info.questID) then
            local okO, objectives = pcall(QL.GetQuestObjectives, info.questID)
            for _, o in ipairs((okO and type(objectives) == "table") and objectives or {}) do
                if type(o) == "table" and Str(o.text) then parts[#parts + 1] = o.text:lower() end
            end
        end
    end
    return table.concat(parts, "\n")
end
function ns:QuestLeftovers15()
    local out = {}
    local C = C_Container
    local text = ObjectiveText()
    if not text then return out end
    local QL = C_QuestLog
    EachSlot(BagList(), function(bag, slot, info)
        local link = info.hyperlink
        local classID = Kind(link)
        local q = { classID = classID }
        if C and C.GetContainerItemQuestInfo then
            local ok, qi = pcall(C.GetContainerItemQuestInfo, bag, slot)
            if ok and type(qi) == "table" and not Secret(qi) then
                q.isQuestItem, q.questID, q.isActive = ns.Is(qi.isQuestItem, true), Num(qi.questID), ns.Is(qi.isActive, true)
            end
        end
        if not (q.classID == 12 or q.isQuestItem or q.questID) then return end
        if q.questID and QL and QL.IsQuestFlaggedCompleted then
            local okD, done = pcall(QL.IsQuestFlaggedCompleted, q.questID)
            q.questDone = okD and ns.Is(done, true)
        end
        local name = LinkName(link)
        q.needed = (name and text:find(name:lower(), 1, true)) and true or (q.isActive or false)
        local why = ns.QuestLeftover15(q)
        if why then
            local price = Num(select(11, ns:GetItemInfo(link))) or 0
            out[#out + 1] = { link = link, why = why, price = price }
        end
    end)
    return out
end
function ns:ShowQuestClean15()
    local lines = {}
    for _, q in ipairs(ns:QuestLeftovers15()) do
        lines[#lines + 1] = { left = q.link, link = q.link, right = q.price > 0 and ns:Coins(q.price) or ns:Tr("destroy") }
        lines[#lines + 1] = { left = q.why, indent = 16, tone = "dim" }
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("No leftover quest items in your bags."), tone = "dim" } end
    return ns:ShowList("QuestClean15", "Quest items left over", lines, "Sell what a vendor takes; the rest you can destroy yourself. Nothing is removed for you.", 440, min(400, 90 + #lines * 22))
end

------------------------------------------------------------------------------------------
-- (72) Alt task list
------------------------------------------------------------------------------------------
-- c: the character's record (root.alts entry plus .key); s: its storage record (inventory.chars). Returns
-- { "Train: ..." ... } in the order to do them.
function ns.AltTasks15(c, s, now)
    local out = {}
    if type(c) ~= "table" then return out end
    s = type(s) == "table" and s or {}
    local level = Num(c.level)
    local due = level and (level - level % 2)                          -- (new spells come at even levels)
    if due and due >= 2 and Num(c.trainedAt) and c.trainedAt < due then
        out[#out + 1] = format(ns:Tr("Train: new spells at level %d"), due)
    end
    for _, p in ipairs(type(c.professions) == "table" and c.professions or {}) do
        if type(p) == "table" and Num(p.skill) and Num(p.max) and p.max > 0 and p.skill >= p.max and p.max < 300 then
            out[#out + 1] = format(ns:Tr("Train: %s is at its cap (%d)"), tostring(p.name), p.max)
        end
    end
    local soon, waiting = 0, 0
    for _, l in ipairs(type(s.letters) == "table" and s.letters or {}) do
        local exp = type(l) == "table" and Num(l.exp)
        if exp and exp > (now or 0) then waiting = waiting + 1; if exp - (now or 0) < 3 * DAY then soon = soon + 1 end end
    end
    if soon > 0 then out[#out + 1] = format(ns:TrN(soon, "Mail: %d letter leaves within 3 days", "Mail: %d letters leave within 3 days"), soon)
    elseif c.mail or waiting > 0 then out[#out + 1] = ns:Tr("Mail: collect what is waiting") end
    local junk = 0
    for _, it in ipairs(type(s.bags) == "table" and s.bags or {}) do if type(it) == "table" and it[3] == 0 then junk = junk + 1 end end
    if junk > 0 then out[#out + 1] = format(ns:TrN(junk, "Sell: %d grey item", "Sell: %d grey items"), junk) end
    local free = Num(s.freeSlots)
    if free and free <= 4 then out[#out + 1] = format(ns:TrN(free, "Bank: only %d bag slot free", "Bank: only %d bag slots free"), free) end
    if Num(c.rested) and c.rested >= 145 then out[#out + 1] = ns:Tr("Play: rested experience is full") end
    return out
end
function ns:ShowAltTasks15()
    if ns.RecordCharacter then pcall(ns.RecordCharacter, ns) end
    local inv = Inv()
    local lines = {}
    local list = ns.Characters and ns:Characters() or {}
    table.sort(list, function(a, b) if a.current ~= b.current then return a.current end return (a.name or "") < (b.name or "") end)
    local now = Now()
    for _, c in ipairs(list) do
        local alt = type(ns.root) == "table" and type(ns.root.alts) == "table" and ns.root.alts[c.key] or c
        local tasks = ns.AltTasks15(alt, inv and inv.chars[c.key], now)
        if #tasks > 0 then
            lines[#lines + 1] = { left = c.name .. (c.current and "  *" or ""), right = c.level and tostring(c.level) or "", tone = "@accent" }
            for _, t in ipairs(tasks) do lines[#lines + 1] = { left = t, indent = 16 } end
        end
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("Nothing to do on any character. Log in on each once so the add-on knows them."), tone = "dim" } end
    return ns:ShowList("AltTasks15", "What each character should do next", lines, "From each character's last login: trainers, professions, mail, bags and rest.", 460, min(420, 90 + #lines * 22))
end

------------------------------------------------------------------------------------------
-- (74) Item level over time: one point a day when it changed, the last 60.
------------------------------------------------------------------------------------------
function ns.IlvlLogAdd15(log, day, ilvl)
    if type(log) ~= "table" or type(day) ~= "number" or type(ilvl) ~= "number" then return false end
    local last = log[#log]
    if type(last) == "table" and last.ilvl == ilvl then return false end
    if type(last) == "table" and last.day == day then last.ilvl = ilvl
    else log[#log + 1] = { day = day, ilvl = ilvl } end
    while #log > 60 do table.remove(log, 1) end
    return true
end
function ns:IlvlNote15()
    if type(ns.root) ~= "table" or type(ns.root.alts) ~= "table" or not GetAverageItemLevel then return false end
    local e = ns.root.alts[ns:CharKey()]
    if type(e) ~= "table" then return false end
    local ok, _, worn = pcall(GetAverageItemLevel)
    worn = ok and Num(worn)
    if not worn or worn < 1 then return false end
    if type(e.ilvlLog) ~= "table" then e.ilvlLog = {} end
    return ns.IlvlLogAdd15(e.ilvlLog, ns.Today(), floor(worn + 0.5))
end
local function DayText(d)
    d = tonumber(d) or 0
    return format("%04d-%02d-%02d", floor(d / 10000), floor(d / 100) % 100, d % 100)
end
function ns:ShowIlvl15()
    pcall(ns.IlvlNote15, ns)
    local lines, best = {}, 1
    local list = ns.Characters and ns:Characters() or {}
    for _, c in ipairs(list) do best = max(best, tonumber(c.ilvl) or 0) end
    table.sort(list, function(a, b) return (tonumber(a.ilvl) or 0) > (tonumber(b.ilvl) or 0) end)
    for _, c in ipairs(list) do
        local e = type(ns.root) == "table" and type(ns.root.alts) == "table" and ns.root.alts[c.key]
        local log = type(e) == "table" and type(e.ilvlLog) == "table" and e.ilvlLog or {}
        local first, last = log[1], log[#log]
        local right = c.ilvl and tostring(c.ilvl) or "—"
        if type(first) == "table" and type(last) == "table" and first ~= last then
            local d = last.ilvl - first.ilvl
            right = format("%d > %d  (%s%d %s)", first.ilvl, last.ilvl, d >= 0 and "+" or "", d, format(ns:Tr("since %s"), DayText(first.day)))
        end
        local tip = { c.name }
        for i = #log, max(1, #log - 14), -1 do tip[#tip + 1] = DayText(log[i].day) .. "   " .. log[i].ilvl end
        lines[#lines + 1] = { left = c.name, right = right, bar = (tonumber(c.ilvl) or 0) / best, tip = tip }
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("Nothing recorded yet."), tone = "dim" } end
    return ns:ShowList("Ilvl15", "Item level over time", lines, "A point on each day it changed, for every character. Point at a line for its days.", 460, min(400, 90 + #lines * 22))
end

------------------------------------------------------------------------------------------
-- (73) Played time per character per week, from the weekly recap's records (Recap.lua).
------------------------------------------------------------------------------------------
-- weeks: root.weeks. Returns the week keys newest first (at most n) and { [char] = { seconds per week, same order } }.
function ns.PlayedWeeks15(weeks, n)
    local keys = {}
    for k, w in pairs(type(weeks) == "table" and weeks or {}) do if type(w) == "table" then keys[#keys + 1] = k end end
    table.sort(keys, function(a, b) return (tonumber(weeks[a].at) or 0) > (tonumber(weeks[b].at) or 0) end)
    while #keys > (n or 8) do table.remove(keys) end
    local by = {}
    for i, k in ipairs(keys) do
        for char, e in pairs(type(weeks[k].chars) == "table" and weeks[k].chars or {}) do
            by[char] = by[char] or {}
            for j = 1, #keys do by[char][j] = by[char][j] or 0 end
            by[char][i] = (type(e) == "table" and tonumber(e.played)) or 0
        end
    end
    return keys, by
end
local function Hours(s)
    s = tonumber(s) or 0
    if s <= 0 then return "—" end
    if s < 3600 then return format("%dm", floor(s / 60)) end
    return format("%.1fh", s / 3600)
end
function ns:ShowPlayedWeeks15()
    local weeks = type(ns.root) == "table" and type(ns.root.weeks) == "table" and ns.root.weeks or {}
    local keys, by = ns.PlayedWeeks15(weeks, 8)
    local lines = {}
    local names = {}
    for char in pairs(by) do names[#names + 1] = char end
    table.sort(names, function(a, b) return (by[a][1] or 0) > (by[b][1] or 0) or ((by[a][1] or 0) == (by[b][1] or 0) and a < b) end)
    for _, char in ipairs(names) do
        local cells, tip = {}, { NameOf(char) }
        for i = 1, min(5, #keys) do cells[#cells + 1] = Hours(by[char][i]) end
        for i, k in ipairs(keys) do
            local at = tonumber(weeks[k].at)
            local label = at and (select(2, pcall(date, "%Y-%m-%d", at))) or k
            tip[#tip + 1] = format(ns:Tr("Week from %s"), tostring(label)) .. "   " .. Hours(by[char][i])
        end
        local acts = ns.PlayedActivityTip155 and ns.PlayedActivityTip155(char)     -- (15.5, idea 93) and by activity
        if acts then tip[#tip + 1] = acts end
        lines[#lines + 1] = { left = NameOf(char), right = table.concat(cells, "   "), tip = tip }
        if acts then lines[#lines + 1] = { left = acts, indent = 16, tone = "dim", tip = tip } end
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("Nothing yet: each character's week is noted as you play it."), tone = "dim" } end
    return ns:ShowList("PlayedWeeks15", "Time played, week by week", lines, "This week first, then the weeks before (the last eight are kept). Point at a line for each week.", 460, min(400, 90 + #lines * 22))
end

------------------------------------------------------------------------------------------
-- (70) Repairs by week, for /fgui repair: this character's repair bills from the gold ledger.
------------------------------------------------------------------------------------------
-- days: the ledger's days (EconomyLedger.lua); today: 20261209-style. Returns { spent per week, 1 = the last 7 days }.
function ns.RepairWeeks15(days, today, n)
    local weeks = {}
    for i = 1, (n or 8) do weeks[i] = 0 end
    for day, d in pairs(type(days) == "table" and days or {}) do
        local r = type(day) == "number" and type(d) == "table" and type(d["Repairs"]) == "table" and d["Repairs"]
        if r and ns.DaysBetween then
            local ago = ns.DaysBetween(day, today)
            local w = ago >= 0 and floor(ago / 7) + 1
            if w and weeks[w] then weeks[w] = weeks[w] + (tonumber(r.s) or 0) end
        end
    end
    return weeks
end
-- A week that cost twice what the others did on average (and something at all) was a hard one.
function ns.RepairHardWeek15(weeks, i)
    local sum, n = 0, 0
    for j, v in ipairs(weeks) do if j ~= i and v > 0 then sum, n = sum + v, n + 1 end end
    return n > 0 and (weeks[i] or 0) > 2 * (sum / n)
end
function ns.RepairWeekLines15(weeks)
    local lines = {}
    local any = false
    for _, v in ipairs(weeks) do if v > 0 then any = true end end
    if not any then return lines end
    lines[#lines + 1] = { left = ns:Tr("Repairs by week"), tone = "@accent" }
    for i, v in ipairs(weeks) do
        local label = i == 1 and ns:Tr("The last 7 days") or format(ns:TrN(i - 1, "%d week before", "%d weeks before"), i - 1)
        local hard = v > 0 and ns.RepairHardWeek15(weeks, i)
        lines[#lines + 1] = { left = label .. (hard and ("  " .. ns:Tr("(a hard week)")) or ""), right = v > 0 and ns:Coins(v) or "—", indent = 16, tone = hard and "bad" or nil }
    end
    return lines
end
function ns:RepairWeekLinesNow15()
    local days = ns.LedgerDays and ns.LedgerDays(false)
    return ns.RepairWeekLines15(ns.RepairWeeks15(days, ns.Today(), 8))
end

------------------------------------------------------------------------------------------
-- (71) More on each line of /fgui alts: gold, time played and lockouts (Alts.lua's ns.AltTip calls this).
------------------------------------------------------------------------------------------
function ns.AltCardLines15(c, now, played)
    local lines = {}
    if type(c) ~= "table" then return lines end
    if Num(c.gold) and c.gold > 0 then lines[#lines + 1] = ns:Tr("Gold") .. ": " .. ns:Coins(c.gold) end
    if Num(played) and played > 0 then lines[#lines + 1] = format(ns:Tr("Time played: %s"), Hours(played)) end
    local open = {}
    for _, l in ipairs(type(c.lockouts) == "table" and c.lockouts or {}) do
        if type(l) == "table" and type(l.name) == "string" and (not Num(l.ends) or l.ends > (now or 0)) then open[#open + 1] = l.name end
    end
    if #open > 0 then lines[#lines + 1] = format(ns:Tr("Saved to: %s"), table.concat(open, ", ")) end
    return lines
end

------------------------------------------------------------------------------------------
-- The tooltip's lines (Tooltip.lua): your note, the gear sets sharing it, and how long it has sat unused.
------------------------------------------------------------------------------------------
function ns:ItemTip15(tip, link)
    if type(tip) ~= "table" or not tip.AddLine then return end
    local id = ItemID(link)
    if not id then return end
    local note = ns:ItemNote15(id)
    if note then
        local a = ns.theme and type(ns.theme.accent) == "table" and ns.theme.accent or { 1, 0.82, 0.2 }
        tip:AddLine(ns:Tr("Your note") .. ": " .. note, a[1], a[2], a[3], true)
    end
    if not (ns.db and ns.db.tooltipExtras) then return end
    local shared = ns:SetSharedNow15()[id]
    if shared then
        local text = format(ns:Tr("In %d gear sets: %s"), #shared, table.concat(shared, ", "))
        if BankOpen() then tip:AddLine(text .. " " .. ns:Tr("Banking it leaves each of them short."), 1, 0.55, 0.3, true)
        else tip:AddLine(text, 0.4, 0.8, 1, true) end
    end
    local me = type(ns.root) == "table" and type(ns.root.inventory) == "table" and type(ns.root.inventory.chars) == "table" and ns.root.inventory.chars[ns:CharKey()]
    local a = type(me) == "table" and type(me.ageBags) == "table" and me.ageBags[id]
    if type(a) == "table" and Num(a.at) then
        local d = Days(Now() - a.at)
        if d >= 14 then tip:AddLine(format(ns:Tr("Unchanged in your bags for %d days"), d), 0.6, 0.64, 0.7) end
    end
end

------------------------------------------------------------------------------------------
-- (77) Bag color by quality: a wash of the item's quality color from the foot of its slot (bagQualityTint).
------------------------------------------------------------------------------------------
function ns.BagQualityTint15(tex, quality, r, g, b)
    if type(tex) ~= "table" or not tex.SetVertexColor then return false end
    local on = ns.db and ns.db.bagQualityTint and type(quality) == "number" and not Secret(quality) and quality >= 2 and type(r) == "number"
    if not on then tex:Hide(); return false end
    if tex.SetGradient and CreateColor then
        tex:SetVertexColor(1, 1, 1, 1)
        tex:SetGradient("VERTICAL", CreateColor(r, g, b, 0.42), CreateColor(r, g, b, 0))
    else
        tex:SetVertexColor(r, g, b, 0.22)
    end
    tex:Show()
    return true
end

------------------------------------------------------------------------------------------
-- (75) Ammo and reagent bars (reagentBars): a small bar for each kind of arrow or bullet you carry, your soul
-- shards and your class reagents, full at a good supply and in the warning color when low.
------------------------------------------------------------------------------------------
-- class: "WARLOCK"...; counts = { [id] = n } of everything carried; ammo = { [id] = n } of arrows and bullets.
-- Returns { { id, n, full, low } }: ammo first (most first), then the class reagents in their order.
function ns.ReagentBarRows15(class, counts, ammo)
    local rows = {}
    local list = {}
    for id, n in pairs(type(ammo) == "table" and ammo or {}) do if n > 0 then list[#list + 1] = { id = id, n = n } end end
    table.sort(list, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.id < b.id end)
    for _, a in ipairs(list) do rows[#rows + 1] = { id = a.id, n = a.n, full = 1000, low = 200, ammo = true } end
    local restock = ns.GOALS14_RESTOCK or {}
    for _, id in ipairs(ns.CLASS_REAGENTS and ns.CLASS_REAGENTS[class] or {}) do
        local n = type(counts) == "table" and counts[id] or 0
        local low = restock[id] or 5
        if n > 0 or id == (ns.CLASS_REAGENTS[class] or {})[1] then rows[#rows + 1] = { id = id, n = n, full = low * 4, low = low } end
    end
    return rows
end

ns:NewModule("reagentBars", function()
    local _, class = UnitClass("player")
    local f = CreateFrame("Frame", "FantasyGlassUIReagentBars", UIParent)
    f:SetSize(150, 14)
    f:SetPoint("CENTER", UIParent, "CENTER", 260, -150)
    f:SetFrameStrata("LOW")
    f.rows = {}
    local function Row(i)
        local r = f.rows[i]
        if r then return r end
        r = CreateFrame("Frame", nil, f)
        r:SetSize(150, 14)
        r:SetPoint("TOPLEFT", 0, -(i - 1) * 17)
        r.icon = r:CreateTexture(nil, "ARTWORK")
        r.icon:SetSize(14, 14)
        r.icon:SetPoint("LEFT", 0, 0)
        r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        r.bar = ns:NewStatusBar(r, true)
        r.bar:SetPoint("TOPLEFT", r.icon, "TOPRIGHT", 3, -1)
        r.bar:SetPoint("BOTTOMRIGHT", r, "BOTTOMRIGHT", 0, 1)
        if ns.StarcutStyleBar then ns:StarcutStyleBar(r.bar, false) end
        r.text = ns:NewText(r.bar, 10, "RIGHT")
        r.text:SetPoint("RIGHT", -3, 0)
        r:EnableMouse(true)
        r:SetScript("OnEnter", function(self)
            if not self.id or not GameTooltip then return end
            GameTooltip:SetOwner(self, "ANCHOR_LEFT")
            if pcall(GameTooltip.SetItemByID, GameTooltip, self.id) then GameTooltip:Show() end
        end)
        r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
        f.rows[i] = r
        return r
    end
    local function Paint(r, low)
        if low then ns:Unpaint(r.bar, "SetStatusBarColor"); r.bar:SetStatusBarColor(ns:Signal("warn"))
        else ns:Paint(r.bar, "SetStatusBarColor", "@accent", 1) end
    end
    local function Update()
        local counts, ammo = {}, {}
        EachSlot(BagList(), function(_, _, info)
            local id = Num(info.itemID) or ItemID(info.hyperlink)
            if id then
                local n = Num(info.stackCount) or 1
                counts[id] = (counts[id] or 0) + n
                if Kind(id) == 6 then ammo[id] = (ammo[id] or 0) + n end    -- (class 6: arrows and bullets)
            end
        end)
        local rows = ns.ReagentBarRows15(class, counts, ammo)
        for i, d in ipairs(rows) do
            local r = Row(i)
            r.id = d.id
            local okI, icon = pcall(function() return (select(5, C_Item.GetItemInfoInstant(d.id))) end)
            r.icon:SetTexture(okI and icon or 134400)
            r.bar:SetMinMaxValues(0, d.full)
            r.bar:SetValue(min(d.n, d.full))
            r.text:SetText(tostring(d.n))
            Paint(r, d.n <= d.low)
            r:Show()
        end
        for i = #rows + 1, #f.rows do f.rows[i]:Hide() end
        f:SetHeight(max(14, #rows * 17))
        f:SetShown(#rows > 0)
    end
    ns.reagentBarsTest = { Update = Update, frame = f }
    local entry = ns:RegisterMovable(f, "reagentBars", "Ammo and reagents")
    if type(entry) == "table" then entry.offPage = true end        -- (15.0) a small tool: scaled from its own right-click menu in move mode
    local pending = false
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "BAG_UPDATE_DELAYED", "PLAYER_ENTERING_WORLD" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Reagent bars", function()
        if pending then return end
        pending = true
        ns:After(0.5, function() pending = false; Update() end)
    end))
    Update()
end)

------------------------------------------------------------------------------------------
-- Recording: bag ages and free slots, the bank's ages, the mailbox, item level, and the last trainer visit.
-- Only with Storage on (they are the storage records' neighbours), except item level and trainers (characters).
------------------------------------------------------------------------------------------
do
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_LOGIN", "BAG_UPDATE_DELAYED", "BANKFRAME_OPENED", "PLAYERBANKSLOTS_CHANGED", "MAIL_SHOW", "MAIL_INBOX_UPDATE",
        "PLAYER_EQUIPMENT_CHANGED", "PLAYER_LEVEL_UP", "TRAINER_SHOW", "EQUIPMENT_SETS_CHANGED", "MERCHANT_SHOW" }) do pcall(ev.RegisterEvent, ev, e) end
    local due = {}
    local function Soon(what, delay, fn)
        if due[what] then return end
        due[what] = true
        ns:After(delay, function() due[what] = nil; pcall(fn) end)
    end
    local function FreeSlots()
        local me = Mine()
        local C = C_Container
        if not me or not (C and C.GetContainerNumFreeSlots) then return end
        local free = 0
        for _, bag in ipairs(BagList()) do
            local ok, n = pcall(C.GetContainerNumFreeSlots, bag)
            if ok and Num(n) then free = free + n end
        end
        me.freeSlots = free
    end
    local function MerchantNotes()
        if type(GetMerchantNumItems) ~= "function" or type(GetMerchantItemID) ~= "function" then return end
        local notes = type(ns.root) == "table" and ns.root.itemNotes
        if type(notes) ~= "table" or next(notes) == nil then return end
        local ids = {}
        local ok, n = pcall(GetMerchantNumItems)
        for i = 1, (ok and Num(n)) or 0 do
            local okI, id = pcall(GetMerchantItemID, i)
            if okI and Num(id) then ids[#ids + 1] = id end
        end
        for _, e in ipairs(ns.MerchantNotes15(ids, notes)) do
            local okL, name = pcall(ns.GetItemInfo, ns, e.id)
            ns:Print("This merchant sells %s. Your note: %s", (okL and Str(name)) or ("item:" .. e.id), e.note)
        end
    end
    ev:SetScript("OnEvent", ns:Guard("Belongings", function(_, event)
        local storage = ns.db and ns.db.storage
        if event == "EQUIPMENT_SETS_CHANGED" then sharedCache = nil
        elseif event == "TRAINER_SHOW" then
            local e = type(ns.root) == "table" and type(ns.root.alts) == "table" and ns.root.alts[ns:CharKey()]
            local okL, level = pcall(UnitLevel, "player")
            if type(e) == "table" and okL and Num(level) then e.trainedAt = level end
        elseif event == "MERCHANT_SHOW" then Soon("merchant", 0.4, MerchantNotes)
        elseif event == "PLAYER_EQUIPMENT_CHANGED" or event == "PLAYER_LEVEL_UP" or event == "PLAYER_LOGIN" then
            Soon("ilvl", event == "PLAYER_LOGIN" and 6 or 2, function() ns:IlvlNote15() end)
            if event == "PLAYER_LOGIN" then sharedCache = nil; if storage then Soon("bags", 5, function() ns:ItemAgeScan15(); FreeSlots() end) end end
        elseif not storage then return
        elseif event == "MAIL_SHOW" or event == "MAIL_INBOX_UPDATE" then Soon("mail", 0.6, function() ns:MailSnapshot15() end)
        else Soon("bags", 2, function() ns:ItemAgeScan15(); FreeSlots() end) end
    end))
end
