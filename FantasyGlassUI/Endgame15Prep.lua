local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (15.0) Getting ready for dungeons and raids:
--   /fgui preraid             the best gear for you from dungeons (not raids) by slot, for your role, and where it drops
--   /fgui raidcons            a raid night's flasks, food and potions: what you have, what is left to get, the cheapest
--                             source (an auction, a vendor or one of your characters' recipes) and the cost.
--                             add <item> [n], remove <item>, reset.
--   /fgui resist              your fire, nature, frost, shadow and arcane resistance against each raid's aim, with the
--                             resistance gear in your bags; /fgui resist <raid> <school> <n> sets your own aim.
--   /fgui cdsheet             the group's key cooldowns by player (from group members with the add-on)
--   /fgui lockouts calendar   every character's lockouts on one calendar, by the day each resets
--   /fgui raidkeys            the keys and quest items each of your characters holds
-- /fgui ready me also says whether this character carries the raid consumables planned.
------------------------------------------------------------------------------------------
local function Str(v) if type(v) == "string" and not Secret(v) and v ~= "" then return v end end
local function Num(v) if type(v) == "number" and not Secret(v) and v == v and v ~= math.huge and v ~= -math.huge then return v end end
local function ItemID(link)
    if type(link) == "number" then return link end
    if type(link) ~= "string" or Secret(link) then return nil end
    return tonumber(link:match("item:(%d+)")) or tonumber(link:match("^%s*(%d+)%s*$"))
end
local function ItemName(id)
    local ok, n, link = pcall(ns.GetItemInfo, ns, id)
    return ok and (Str(link) or Str(n)) or (ns:Tr("Item") .. " " .. tostring(id))
end
local function MyClass() local ok, _, c = pcall(UnitClass, "player"); return ok and Str(c) or nil end
local CASTERS = { MAGE = true, WARLOCK = true, PRIEST = true }
-- Which kit: "tank", "healer", "caster" or "physical".
function ns.Endgame15Kit(role, class)
    if role == "TANK" then return "tank" end
    if role == "HEALER" then return "healer" end
    if CASTERS[class] then return "caster" end
    return "physical"
end
local function MyKit() return ns.Endgame15Kit(type(ns.db) == "table" and ns.db.role, MyClass()) end

------------------------------------------------------------------------------------------
-- (26) Raid consumables. The plan per character: root.raidCons15[char] = { { id, n } }; until changed, the kit's.
------------------------------------------------------------------------------------------
ns.RAIDCONS15_KITS = {
    -- Major Healing Potion, Major Mana Potion, Heavy Runecloth Bandage, Free Action Potion
    common = { { 13446, 5 }, { 14530, 10 }, { 5634, 1 } },
    tank = { { 13510, 1 }, { 3825, 4 }, { 21023, 4 }, { 12404, 4 } },                 -- Titans, Fortitude, Chimaerok Chops, Dense Sharpening Stone
    healer = { { 13511, 1 }, { 20007, 4 }, { 13931, 4 }, { 20748, 2 }, { 13444, 5 } }, -- Distilled Wisdom, Mageblood, Nightfin Soup, Brilliant Mana Oil, Major Mana
    caster = { { 13512, 1 }, { 13454, 4 }, { 18254, 4 }, { 20749, 2 }, { 13444, 5 } }, -- Supreme Power, Greater Arcane, Runn Tum, Brilliant Wizard Oil, Major Mana
    physical = { { 13452, 4 }, { 9206, 4 }, { 13928, 4 }, { 12404, 4 } },               -- Mongoose, Giants, Grilled Squid, Dense Sharpening Stone
}
function ns.RaidCons15Default(kit)
    local out = {}
    for _, e in ipairs(ns.RAIDCONS15_KITS[kit] or {}) do out[#out + 1] = { id = e[1], n = e[2] } end
    for _, e in ipairs(ns.RAIDCONS15_KITS.common) do out[#out + 1] = { id = e[1], n = e[2] } end
    return out
end
local function Plan(create)
    local key = ns:CharKey()
    local root = type(ns.root) == "table" and ns.root or nil
    local p = root and type(root.raidCons15) == "table" and root.raidCons15[key]
    if type(p) == "table" then return p end
    p = ns.RaidCons15Default(MyKit())
    if create and root then
        root.raidCons15 = type(root.raidCons15) == "table" and root.raidCons15 or {}
        root.raidCons15[key] = p
    end
    return p
end
-- Change a plan (pure): "add" (to n, or one more) or "remove". Returns the plan.
function ns.RaidCons15Change(plan, how, id, n)
    if type(plan) ~= "table" or type(id) ~= "number" then return plan end
    for i, e in ipairs(plan) do
        if e.id == id then
            if how == "remove" then table.remove(plan, i) else e.n = n or (e.n + 1) end
            return plan
        end
    end
    if how == "add" then plan[#plan + 1] = { id = id, n = n or 1 } end
    return plan
end
-- The rows (pure): have = { [id] = { mine, alts } }; source(id) -> { price, from, ... } or nil.
-- Returns rows { id, n, mine, alts, short, each, cost, source } and the total to spend on what is short.
function ns.RaidCons15Rows(plan, have, source)
    local rows, total, unknown = {}, 0, 0
    for _, e in ipairs(type(plan) == "table" and plan or {}) do
        local h = type(have) == "table" and have[e.id] or nil
        local mine, alts = h and h.mine or 0, h and h.alts or 0
        local short = math.max(0, (tonumber(e.n) or 0) - mine)
        local s = (short > 0 and type(source) == "function") and source(e.id) or nil
        local each = s and tonumber(s.price) or nil
        local cost = each and each * math.max(0, short - alts) or nil
        if cost then total = total + cost elseif short > alts then unknown = unknown + 1 end
        rows[#rows + 1] = { id = e.id, n = e.n, mine = mine, alts = alts, short = short, each = each, cost = cost, source = s }
    end
    return rows, total, unknown
end
local function Have(plan)
    local out = {}
    for _, e in ipairs(plan) do
        local mine, alts = 0, 0
        local owners, me = nil, nil
        if ns.ItemOwners then
            local ok, o, m = pcall(ns.ItemOwners, ns, e.id)
            if ok then owners, me = o, m end
        end
        for who, c in pairs(type(owners) == "table" and owners or {}) do
            local n = (tonumber(c.bags) or 0) + (tonumber(c.bank) or 0)
            if who == me then mine = mine + n elseif type(who) == "string" and who:sub(1, 6) ~= "guild:" then alts = alts + n end
        end
        if not owners then
            local ok, n = pcall(C_Item.GetItemCount, e.id, true)
            mine = (ok and Num(n)) or 0
        end
        out[e.id] = { mine = mine, alts = alts }
    end
    return out
end
-- For /fgui ready me: what this character still lacks in its bags. { short = n, text }.
function ns.RaidCons15Short()
    local plan = Plan(false)
    if #plan == 0 then return nil end
    local short = 0
    for _, e in ipairs(plan) do
        local ok, n = pcall(C_Item.GetItemCount, e.id)
        n = ok and Num(n) or 0
        if n < (tonumber(e.n) or 0) then short = short + 1 end
    end
    return { short = short, text = short == 0 and format(ns:Tr("all %d"), #plan) or format(ns:Tr("%d of %d short"), short, #plan) }
end
function ns:RaidCons15(text)
    text = ns.Trim(text or "")
    local word, rest = text:match("^(%S+)%s*(.*)$")
    word = word and word:lower() or ""
    if word == "reset" then
        if type(ns.root) == "table" and type(ns.root.raidCons15) == "table" then ns.root.raidCons15[ns:CharKey()] = nil end
        ns:Print("Raid consumables: back to the usual for your role.")
    elseif word == "add" or word == "remove" then
        local n = tonumber(rest:match("%s(%d+)%s*$"))
        local id = ItemID(n and rest:gsub("%s%d+%s*$", "") or rest)
        if not id then ns:Print("Which item? Shift-click it into the line, or give its number: /fgui raidcons add <item> 4"); return false end
        ns.RaidCons15Change(Plan(true), word, id, n)
    end
    local plan = Plan(false)
    local rows, total, unknown = ns.RaidCons15Rows(plan, Have(plan), function(id)
        local ok, s = pcall(ns.MaterialSource or function() return nil end, id)
        return ok and s or nil
    end)
    local dim = ns:ToneHex("dim")
    local lines = {}
    lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("To buy or make") .. "|r",
        right = (total > 0 and ns:Coins(total) or ns:SignalHex("good") .. ns:Tr("nothing") .. "|r") .. (unknown > 0 and (dim .. "  " .. format(ns:TrN(unknown, "%d with no price seen", "%d with no price seen"), unknown) .. "|r") or "") }
    for _, r in ipairs(rows) do
        local status = r.short == 0 and (ns:SignalHex("good") .. format("%d/%d", r.mine, r.n) .. "|r") or (ns:SignalHex("bad") .. format("%d/%d", r.mine, r.n) .. "|r")
        local alts = (r.short > 0 and r.alts > 0) and (dim .. "  " .. format(ns:Tr("%d on other characters"), r.alts) .. "|r") or ""
        local okI, _, link = pcall(ns.GetItemInfo, ns, r.id)
        lines[#lines + 1] = { left = ItemName(r.id), link = okI and Str(link) or nil, right = status .. alts,
            tip = { ItemName(r.id), ns:Tr("Click to take it off the plan.") }, click = function() ns:RaidCons15("remove " .. r.id) end }
        if r.short > r.alts and ns.ShoppingSourceLine then
            local ok, line = pcall(ns.ShoppingSourceLine, r.id, r.short - r.alts)
            if ok and type(line) == "table" then lines[#lines + 1] = line end
        end
    end
    if #rows == 0 then lines[#lines + 1] = { left = ns:Tr("Nothing planned: /fgui raidcons add <item> <how many>."), wrap = true } end
    lines[#lines + 1] = { left = dim .. ns:Tr("Back to the usual for my role") .. "|r", action = true, click = function() ns:RaidCons15("reset") end }
    return ns:ShowList("RaidCons15", "Raid consumables", lines,
        "In your bags and bank / planned. /fgui raidcons add <item> <n> adds one; click a line to take it off.", 520, 420)
end

------------------------------------------------------------------------------------------
-- (27) Resistances. Schools by the game's number: 2 fire, 3 nature, 4 frost, 5 shadow, 6 arcane. The aims are a
-- common starting point for the whole raid (a tank for some bosses wants more); /fgui resist <raid> <school> <n>
-- sets your own (root.resist15[raid][school]).
------------------------------------------------------------------------------------------
ns.RESIST15_SCHOOLS = { { 2, "fire" }, { 3, "nature" }, { 4, "frost" }, { 5, "shadow" }, { 6, "arcane" } }
ns.RESIST15_AIMS = {
    { raid = "Molten Core", school = 2, aim = 120 },
    { raid = "Ahn'Qiraj Temple", school = 3, aim = 200 },
    { raid = "Naxxramas", school = 4, aim = 200 },
}
function ns.Resist15School(word)
    word = tostring(word or ""):lower()
    for _, s in ipairs(ns.RESIST15_SCHOOLS) do if s[2] == word or ns:Tr(s[2]):lower() == word then return s[1] end end
end
-- The aims in force (pure): the defaults with yours over them. { { raid, school, aim, own } } by raid then school.
function ns.Resist15Aims(own)
    local by = {}
    for _, a in ipairs(ns.RESIST15_AIMS) do by[a.raid .. ":" .. a.school] = { raid = a.raid, school = a.school, aim = a.aim } end
    for raid, schools in pairs(type(own) == "table" and own or {}) do
        for school, aim in pairs(type(schools) == "table" and schools or {}) do
            local k = raid .. ":" .. school
            if tonumber(aim) and tonumber(aim) > 0 then by[k] = { raid = raid, school = tonumber(school), aim = tonumber(aim), own = true } else by[k] = nil end
        end
    end
    local out = {}
    for _, a in pairs(by) do out[#out + 1] = a end
    table.sort(out, function(a, b) if a.raid ~= b.raid then return a.raid < b.raid end return a.school < b.school end)
    return out
end
local function MyResist(school)
    local ok, _, total = pcall(UnitResistance, "player", school)
    return ok and Num(total) or nil
end
-- How much of `school` an item gives (its stats), or 0.
local function ItemResist(link, school)
    if not (C_Item and C_Item.GetItemStats) then return 0 end
    local ok, stats = pcall(C_Item.GetItemStats, link)
    if not ok or type(stats) ~= "table" then return 0 end
    local n = 0
    for k, v in pairs(stats) do
        if type(k) == "string" and type(v) == "number" and (k == "RESISTANCE" .. school .. "_NAME" or k:find("RESISTANCE" .. school, 1, true)) then n = n + v end
    end
    return n
end
function ns:Resist15(text)
    text = ns.Trim(text or "")
    if text ~= "" then
        local raid, word, n = text:match("^(.-)%s+(%a+)%s+(%d+)$")
        local school = raid and ns.Resist15School(word)
        if not (raid and school and raid ~= "") or type(ns.root) ~= "table" then ns:Print("Like this: /fgui resist Molten Core fire 120 (0 takes the aim away)."); return false end
        ns.root.resist15 = type(ns.root.resist15) == "table" and ns.root.resist15 or {}
        ns.root.resist15[raid] = type(ns.root.resist15[raid]) == "table" and ns.root.resist15[raid] or {}
        ns.root.resist15[raid][school] = tonumber(n)
    end
    local dim = ns:ToneHex("dim")
    local lines = {}
    local names = {}
    for _, s in ipairs(ns.RESIST15_SCHOOLS) do names[s[1]] = ns:Tr(s[2]) end
    local mine = {}
    local parts = {}
    for _, s in ipairs(ns.RESIST15_SCHOOLS) do mine[s[1]] = MyResist(s[1]); parts[#parts + 1] = names[s[1]] .. " " .. tostring(mine[s[1]] or "?") end
    lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("You now") .. "|r", right = table.concat(parts, "  ") }
    local want = {}
    for _, a in ipairs(ns.Resist15Aims(type(ns.root) == "table" and ns.root.resist15 or nil)) do
        local have = mine[a.school]
        local ok = have and have >= a.aim
        want[a.school] = true
        lines[#lines + 1] = { left = a.raid .. dim .. "  " .. names[a.school] .. (a.own and ("  " .. ns:Tr("(yours)")) or "") .. "|r",
            right = (have and ((ok and ns:SignalHex("good") or ns:SignalHex("bad")) .. format("%d / %d", have, a.aim) .. "|r") or (dim .. format("? / %d", a.aim) .. "|r")),
            bar = have and math.min(1, have / a.aim) or nil }
    end
    -- resistance gear in your bags (this character's, as the storage last saw them)
    local inv = type(ns.root) == "table" and type(ns.root.inventory) == "table" and type(ns.root.inventory.chars) == "table" and ns.root.inventory.chars[ns:CharKey()]
    local gear = {}
    for _, list in ipairs({ type(inv) == "table" and inv.bags or {}, type(inv) == "table" and inv.bank or {} }) do
        for _, it in ipairs(type(list) == "table" and list or {}) do
            local link = type(it) == "table" and Str(it[1])
            if link then
                for school in pairs(want) do
                    local n = ItemResist(link, school)
                    if n > 0 then gear[#gear + 1] = { link = link, school = school, n = n } end
                end
            end
        end
    end
    if #gear > 0 then
        table.sort(gear, function(a, b) if a.school ~= b.school then return a.school < b.school end return a.n > b.n end)
        lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("Resistance gear in your bags and bank") .. "|r" }
        for i, g in ipairs(gear) do
            if i > 20 then break end
            lines[#lines + 1] = { left = "    " .. g.link, link = g.link, right = "+" .. g.n .. " " .. names[g.school] }
        end
    end
    return ns:ShowList("Resist15", "Resistances", lines,
        "A common aim for each raid; a tank for some bosses wants more. /fgui resist <raid> <school> <n> sets your own.", 520, 380)
end

------------------------------------------------------------------------------------------
-- (25) Pre-raid gear: the gear plan's upgrades, from dungeons only, and only what suits your role.
------------------------------------------------------------------------------------------
local WANT = {
    tank = { "STAMINA", "DEFENSE", "DODGE", "PARRY", "BLOCK", "STRENGTH", "AGILITY", "RESISTANCE0" },
    healer = { "INTELLECT", "SPIRIT", "HEALING", "SPELL_POWER", "MANA_REGENERATION", "POWER_REGEN" },
    caster = { "INTELLECT", "SPELL_POWER", "SPELL_DAMAGE", "SPELL_CRIT", "SPELL_HIT", "HIT_SPELL", "CRIT_SPELL" },
    physical = { "STRENGTH", "AGILITY", "ATTACK_POWER", "CRIT_RATING", "HIT_RATING", "CRIT_MELEE", "HIT_MELEE", "CRIT_RANGED", "HIT_RANGED" },
}
local AGAINST = {
    tank = { "INTELLECT", "SPELL_POWER", "HEALING" },
    healer = { "STRENGTH", "AGILITY", "ATTACK_POWER" },
    caster = { "STRENGTH", "AGILITY", "ATTACK_POWER", "DEFENSE" },
    physical = { "INTELLECT", "SPELL_POWER", "HEALING", "SPIRIT" },
}
-- Does an item suit the kit (pure)? stats: the game's stat table (keys like ITEM_MOD_INTELLECT_SHORT).
-- It suits when it has a stat the role wants, or nothing the role has no use for.
function ns.PreRaid15Suits(stats, kit)
    local want, against = 0, 0
    for k, v in pairs(type(stats) == "table" and stats or {}) do
        if type(k) == "string" and type(v) == "number" and v > 0 then
            for _, w in ipairs(WANT[kit] or {}) do if k:find(w, 1, true) then want = want + 1; break end end
            for _, w in ipairs(AGAINST[kit] or {}) do if k:find(w, 1, true) then against = against + 1; break end end
        end
    end
    return want > 0 or against == 0
end
local KIT_WORDS = { tank = "tank", healer = "healer", caster = "spell damage", physical = "melee or ranged damage" }
local function Raids()
    local out = {}
    for name, k in pairs(type(ns.root) == "table" and type(ns.root.goals14Instances) == "table" and ns.root.goals14Instances or {}) do
        if type(k) == "table" and k.raid then out[name] = true end
    end
    for name, kind in pairs(type(ns.root) == "table" and type(ns.root.placeKinds15) == "table" and ns.root.placeKinds15 or {}) do
        if kind == "raid" then out[name] = true end
    end
    return out
end
local function ItemLevel(link)
    if not (C_Item and C_Item.GetDetailedItemLevelInfo) then return nil end
    local ok, v = pcall(C_Item.GetDetailedItemLevelInfo, link)
    return ok and Num(v) or nil
end
function ns:PreRaid15()
    local raids, kit = Raids(), MyKit()
    local known = {}
    local function Note(link, boss, inst)
        local id = ItemID(link)
        if not id or raids[inst] then return end
        local e = known[id] or { link = link, from = {} }
        known[id] = e
        if #e.from < 2 then e.from[#e.from + 1] = format("%s (%s)", boss, inst) end
    end
    local book = type(ns.root) == "table" and type(ns.root.lootBook) == "table" and ns.root.lootBook or {}
    for inst, bosses in pairs(book) do
        for boss, rec in pairs(type(bosses) == "table" and bosses or {}) do
            for _, it in pairs(type(rec) == "table" and type(rec.items) == "table" and rec.items or {}) do if type(it) == "table" then Note(it.link, boss, inst) end end
        end
    end
    local okJ, journal = pcall(ns.LootJournal or function() return nil end)
    for inst, bosses in pairs(okJ and type(journal) == "table" and journal or {}) do
        for boss, links in pairs(bosses) do for _, l in ipairs(links) do Note(l, boss, inst) end end
    end
    local items = {}
    for id, e in pairs(known) do
        local lvl = ItemLevel(e.link)
        local okL, _, _, _, loc = pcall(C_Item.GetItemInfoInstant, e.link)
        local okU, up = false, false
        if lvl and okL and loc then okU, up = pcall(ns.IsUpgrade, ns, e.link, lvl) end
        if okU and up == true then
            local okS, stats = pcall(C_Item.GetItemStats, e.link)
            if ns.PreRaid15Suits(okS and stats or nil, kit) then items[#items + 1] = { id = id, link = e.link, ilvl = lvl, loc = loc, from = e.from } end
        end
    end
    local worn = {}
    for slot = 1, 18 do
        local link = GetInventoryItemLink and GetInventoryItemLink("player", slot)
        worn[slot] = (type(link) == "string" and ItemLevel(link)) or 0
    end
    local dim = ns:ToneHex("dim")
    local lines, any = {}, 0
    for _, row in ipairs(ns.Goals14GearPlan and ns.Goals14GearPlan(items, worn) or {}) do
        if #row.picks > 0 then
            local label = _G[row.loc]
            if type(label) ~= "string" or Secret(label) then label = row.loc end
            lines[#lines + 1] = { left = ns:AccentHex() .. label .. "|r", right = dim .. format(ns:Tr("wearing item level %d"), row.worn or 0) .. "|r" }
            for _, p in ipairs(row.picks) do
                any = any + 1
                local star = (ns.LootWished and ns.LootWished(p.id)) and ((ns.LOOT_STAR or "*") .. " ") or ""
                lines[#lines + 1] = { left = "    " .. star .. tostring(p.link), link = p.link,
                    right = ns:SignalHex("good") .. "+" .. p.by .. "|r" .. ((p.from and p.from[1]) and (dim .. "  " .. p.from[1] .. "|r") or ""),
                    click = function() if ns.LootWishToggle then ns.LootWishToggle(p.link); ns:PreRaid15() end end }
            end
        end
    end
    if any == 0 then lines[1] = { left = ns:Tr("No dungeon upgrades for your role known yet: the list fills in as bosses die around you (and from the dungeon journal, where the game has one)."), wrap = true } end
    return ns:ShowList("PreRaid15", "Pre-raid gear", lines,
        format(ns:Tr("Dungeon drops that beat what you wear and suit your role (%s). Click one to star it on your wishlist."), ns:Tr(KIT_WORDS[kit] or kit)), 540, 440, { rawNote = true })
end

------------------------------------------------------------------------------------------
-- (28) The cooldown sheet: the group cooldowns (Group.lua) by player.
------------------------------------------------------------------------------------------
-- Rows (pure): roster[name] = { class, spells = { [id] = endsAt } }; inGroup: a set of names, or nil for all.
-- Returns { { name, class, spells = { { id, left } } } } by name, each player's spells ready first.
function ns.CDSheet15Rows(roster, inGroup, now)
    local out = {}
    for name, r in pairs(type(roster) == "table" and roster or {}) do
        if type(r) == "table" and (not inGroup or inGroup[name]) then
            local spells = {}
            for id, ends in pairs(type(r.spells) == "table" and r.spells or {}) do spells[#spells + 1] = { id = id, left = math.max(0, (tonumber(ends) or 0) - now) } end
            table.sort(spells, function(a, b) if a.left ~= b.left then return a.left < b.left end return a.id < b.id end)
            out[#out + 1] = { name = name, class = r.class, spells = spells }
        end
    end
    table.sort(out, function(a, b) return a.name < b.name end)
    return out
end
function ns:CDSheet15()
    local inGroup, members = {}, {}
    local me = UnitName and UnitName("player")
    if Str(me) then inGroup[me] = true end
    for _, m in ipairs(ns:GroupMembers()) do
        local s = ns.GroupShortName and ns.GroupShortName(m.name) or m.name
        if s then inGroup[s] = true; members[#members + 1] = { name = s, class = m.class } end
    end
    local rows = ns.CDSheet15Rows(ns.groupCDRoster, inGroup, GetTime and GetTime() or 0)
    local seen, lines = {}, {}
    local dim = ns:ToneHex("dim")
    for _, row in ipairs(rows) do
        seen[row.name] = true
        local r, g, b = ns:ClassRGB(row.class)
        local ready = 0
        for _, s in ipairs(row.spells) do if s.left <= 0 then ready = ready + 1 end end
        lines[#lines + 1] = { left = row.name, color = r and { r, g, b } or nil, right = dim .. format(ns:Tr("%d of %d ready"), ready, #row.spells) .. "|r" }
        for _, s in ipairs(row.spells) do
            local okN, n = pcall(C_Spell and C_Spell.GetSpellName, s.id)
            lines[#lines + 1] = { left = "    " .. ((okN and Str(n)) or ("#" .. s.id)),
                right = s.left > 0 and (ns:SignalHex("bad") .. ns.Clock(s.left) .. "|r") or (ns:SignalHex("good") .. ns:Tr("ready") .. "|r") }
        end
    end
    for _, m in ipairs(members) do
        if not seen[m.name] then lines[#lines + 1] = { left = dim .. m.name .. "|r", right = dim .. ns:Tr("no add-on: not known") .. "|r" } end
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("Nobody with the add-on in your group yet."), wrap = true } end
    return ns:ShowList("CDSheet15", "Cooldown sheet", lines, "Battle resurrections, interrupts, defensives and raid cooldowns, by player, from group members with the add-on.", 460, 420)
end

------------------------------------------------------------------------------------------
-- (32) The lockout calendar: every character's lockouts by the day they reset.
------------------------------------------------------------------------------------------
-- Days (pure): { { at (the first reset that day), day = "Tue 15 Dec", entries = { { who, class, name, difficulty } } } }.
function ns.LockoutCalendar15(alts, now, dayOf)
    dayOf = dayOf or function(t) local ok, d = pcall(date, "%a %d %b", t); return ok and d or tostring(t) end
    local by, order = {}, {}
    for key, c in pairs(type(alts) == "table" and alts or {}) do
        for _, l in ipairs(type(c) == "table" and type(c.lockouts) == "table" and c.lockouts or {}) do
            local ends = type(l) == "table" and tonumber(l.ends)
            if ends and ends > now and type(l.name) == "string" then
                local day = dayOf(ends)
                if not by[day] then by[day] = { at = ends, day = day, entries = {} }; order[#order + 1] = by[day] end
                if ends < by[day].at then by[day].at = ends end
                table.insert(by[day].entries, { who = c.name or key, class = c.class, name = l.name, difficulty = l.difficulty, ends = ends })
            end
        end
    end
    table.sort(order, function(a, b) return a.at < b.at end)
    for _, d in ipairs(order) do
        table.sort(d.entries, function(a, b) if a.name ~= b.name then return a.name < b.name end return tostring(a.who) < tostring(b.who) end)
    end
    return order
end
function ns:ShowLockoutCalendar15()
    if RequestRaidInfo then pcall(RequestRaidInfo) end
    if ns.RecordLockouts then pcall(ns.RecordLockouts, ns) end
    local now = time and time() or 0
    local lines = {}
    local dim = ns:ToneHex("dim")
    for _, d in ipairs(ns.LockoutCalendar15(type(ns.root) == "table" and ns.root.alts or {}, now)) do
        lines[#lines + 1] = { left = ns:AccentHex() .. d.day .. "|r", right = dim .. ns.TimeLeft(d.at - now) .. "|r" }
        for _, e in ipairs(d.entries) do
            local r, g, b = ns:ClassRGB(e.class)
            local hex = r and format("|cff%02x%02x%02x", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5)) or ""
            lines[#lines + 1] = { left = "    " .. e.name .. (((e.difficulty or "") ~= "") and (dim .. "  " .. e.difficulty .. "|r") or ""), right = hex .. tostring(e.who) .. (hex ~= "" and "|r" or "") }
        end
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("None of your characters is saved to anything.") } end
    return ns:ShowList("LockoutCal15", "Lockout calendar", lines, "Each character's lockouts by the day they reset. A character's lockouts are read when you log in with it.", 460, 400)
end

------------------------------------------------------------------------------------------
-- (36) Keys and quest items by character, from what the storage last saw in their bags and banks.
------------------------------------------------------------------------------------------
-- (pure) chars: root.inventory.chars; kindOf(link) -> "key" | "quest" | nil. { { key, class, items = { { link, n, kind, where } } } }
function ns.RaidKeys15List(chars, kindOf)
    local out = {}
    for key, c in pairs(type(chars) == "table" and chars or {}) do
        if type(c) == "table" then
            local items, at = {}, {}
            for _, part in ipairs({ { c.bags, "bags" }, { c.bank, "bank" } }) do
                for _, it in ipairs(type(part[1]) == "table" and part[1] or {}) do
                    local link = type(it) == "table" and it[1]
                    local kind = type(link) == "string" and kindOf(link)
                    if kind then
                        local id = ItemID(link) or link
                        local e = at[id]
                        if not e then e = { link = link, n = 0, kind = kind, where = part[2] }; at[id] = e; items[#items + 1] = e end
                        e.n = e.n + (tonumber(it[2]) or 1)
                    end
                end
            end
            if #items > 0 then
                table.sort(items, function(a, b) if a.kind ~= b.kind then return a.kind == "key" end return tostring(a.link) < tostring(b.link) end)
                out[#out + 1] = { key = key, class = c.class, items = items }
            end
        end
    end
    table.sort(out, function(a, b) return tostring(a.key) < tostring(b.key) end)
    return out
end
-- Keys that the game files as something else (an amulet, a quest reward): Drakefire Amulet, Seal of Ascension,
-- Shadowforge Key, Crescent Key, Aqual Quintessence and Eternal Quintessence.
ns.RAIDKEYS15_EXTRA = { [16309] = true, [12344] = true, [11000] = true, [18249] = true, [17333] = true, [22754] = true }
local function KindOf(link)
    local id = ItemID(link)
    if id and ns.RAIDKEYS15_EXTRA[id] then return "key" end
    local ok, _, _, _, _, _, classID = pcall(C_Item.GetItemInfoInstant, link)
    classID = ok and Num(classID) or nil
    if classID == 13 then return "key" end
    if classID == 12 then return "quest" end
end
function ns:RaidKeys15()
    local chars = type(ns.root) == "table" and type(ns.root.inventory) == "table" and ns.root.inventory.chars or {}
    local lines = {}
    local dim = ns:ToneHex("dim")
    for _, c in ipairs(ns.RaidKeys15List(chars, KindOf)) do
        local r, g, b = ns:ClassRGB(c.class)
        local label = ns.StorageLabel and ns.StorageLabel(c.key) or c.key
        lines[#lines + 1] = { left = tostring(label), color = r and { r, g, b } or nil }
        for _, it in ipairs(c.items) do
            lines[#lines + 1] = { left = "    " .. tostring(it.link) .. (it.n > 1 and (" x" .. it.n) or ""), link = it.link,
                right = dim .. ns:Tr(it.kind == "key" and "key" or "quest item") .. (it.where == "bank" and ("  " .. ns:Tr("bank")) or "") .. "|r" }
        end
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("No keys or quest items seen yet: each character's bags are read when you play it, its bank when you open it."), wrap = true } end
    return ns:ShowList("RaidKeys15", "Keys and quest items", lines, "What each of your characters holds, as last seen.", 480, 420)
end
