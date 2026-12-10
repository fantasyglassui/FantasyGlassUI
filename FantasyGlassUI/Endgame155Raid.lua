local ADDON, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (15.5) Raid tools, for any raid (no raid guides here):
--   /fgui raidplan          who's coming, with their roles; who in the group is on the plan; and the class buffs the
--                           plan and the group cover and miss (with how many are missing each now, out of a fight).
--                           add <name> [tank|healer|dps] [class], remove <name>, group (adds the group), clear.
--   /fgui groupcons         the potions, flasks, elixirs and food each group member with the add-on carries. Only
--                           with "Share my consumables with my group" (shareCons155, off as it comes) does your own
--                           add-on send yours, at a ready check and when you open the list; nothing is sent without it.
--   /fgui softres           paste a soft-reserve list; a loot roll or loot window then says who reserved the item,
--                           and so does the item's tooltip. list, clear.
--   Lockout gem             (lockoutGem155, Starcut's status gems) a gem under the minimap counting down to the reset of
--                           your raid lockouts; its tooltip lists them.
--   /fgui worldboss [name]  note a world boss you see (your target, or the name), with where and when; alone: the list.
--   /fgui repgear           gear that needs a reputation (seen at merchants, or on your wishlist), by faction, with
--                           what you still need; click a faction to make it a reputation goal.
------------------------------------------------------------------------------------------
local function Str(v) if type(v) == "string" and not Secret(v) and v ~= "" then return v end end
local function Num(v) if type(v) == "number" and not Secret(v) and v == v and v ~= math.huge and v ~= -math.huge then return v end end
local function Now() return time and time() or 0 end
local function Store(key)
    if type(ns.root) ~= "table" then return {} end
    if type(ns.root[key]) ~= "table" then ns.root[key] = {} end
    return ns.root[key]
end
local function ShortName(n) n = Str(n); return n and (n:match("^([^%-]+)") or n) or nil end
local function ItemID(link)
    if type(link) ~= "string" or Secret(link) then return nil end
    return tonumber(link:match("|Hitem:(%d+)"))
end
local function ClassHex(class)
    local r, g, b = ns:ClassRGB(class)
    if not r then return "" end
    return format("|cff%02x%02x%02x", math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
end

------------------------------------------------------------------------------------------
-- (50, 51) The raid plan: root.raidPlan155 = { { name, role, class } }; the class buffs.
------------------------------------------------------------------------------------------
ns.RAID_BUFFS155 = {
    { class = "PRIEST", id = 1243, label = "Power Word: Fortitude" },
    { class = "PRIEST", id = 976, label = "Shadow Protection" },
    { class = "PRIEST", id = 14752, label = "Divine Spirit", talent = true },
    { class = "MAGE", id = 1459, label = "Arcane Intellect" },
    { class = "DRUID", id = 1126, label = "Mark of the Wild" },
    { class = "PALADIN", id = 19740, label = "Blessing of Might" },
    { class = "PALADIN", id = 19742, label = "Blessing of Wisdom" },
    { class = "PALADIN", id = 1038, label = "Blessing of Salvation" },
    { class = "PALADIN", id = 20217, label = "Blessing of Kings", talent = true },
    { class = "WARRIOR", id = 6673, label = "Battle Shout" },
    { class = "SHAMAN", id = 8075, label = "Strength of Earth Totem" },
    { class = "SHAMAN", id = 5675, label = "Mana Spring Totem" },
    { class = "SHAMAN", id = 8512, label = "Windfury Totem" },
    { class = "WARLOCK", id = 6307, label = "Blood Pact" },
    { class = "HUNTER", id = 19506, label = "Trueshot Aura", talent = true },
}
local ROLE_WORDS = { tank = "TANK", tanks = "TANK", healer = "HEALER", healers = "HEALER", heal = "HEALER", heals = "HEALER",
    dps = "DAMAGER", damage = "DAMAGER", damager = "DAMAGER", dd = "DAMAGER" }
-- A role from a word ("tank", "heal", "dps", or the game's own word), or nil.
function ns.RaidPlanRole155(word)
    if type(word) ~= "string" then return nil end
    local low = word:lower()
    if ROLE_WORDS[low] then return ROLE_WORDS[low] end
    for _, r in ipairs({ "TANK", "HEALER", "DAMAGER" }) do
        local g = _G[r]
        if type(g) == "string" and not Secret(g) and g:lower() == low then return r end
    end
end
-- A class from a word ("priest", or the game's own name for it), or nil.
function ns.RaidPlanClass155(word)
    if type(word) ~= "string" then return nil end
    local up, low = word:upper(), word:lower()
    for _, b in ipairs(ns.RAID_BUFFS155) do if b.class == up then return up end end
    if up == "ROGUE" then return up end
    for _, t in ipairs({ LOCALIZED_CLASS_NAMES_MALE, LOCALIZED_CLASS_NAMES_FEMALE }) do
        for token, name in pairs(type(t) == "table" and t or {}) do
            if type(name) == "string" and not Secret(name) and name:lower() == low then return token end
        end
    end
end
-- Change the plan (pure): "add" (or change), "remove". Returns what happened: "added", "changed", "removed", "missing".
function ns.RaidPlanChange155(plan, how, name, role, class)
    name = Str(name)
    if type(plan) ~= "table" or not name then return nil end
    local low = name:lower()
    for i, e in ipairs(plan) do
        if type(e) == "table" and tostring(e.name):lower() == low then
            if how == "remove" then table.remove(plan, i); return "removed" end
            e.role = role or e.role
            e.class = class or e.class
            return "changed"
        end
    end
    if how == "remove" then return "missing" end
    if #plan >= 40 then return "full" end
    plan[#plan + 1] = { name = name, role = role, class = class }
    return "added"
end
-- Which buffs the classes cover (pure): classes = { [token] = true }. Returns covered, missing (lists of RAID_BUFFS155 rows).
function ns.BuffCoverage155(classes)
    local covered, missing = {}, {}
    for _, b in ipairs(ns.RAID_BUFFS155) do
        if type(classes) == "table" and classes[b.class] then covered[#covered + 1] = b else missing[#missing + 1] = b end
    end
    return covered, missing
end
-- The plan against the group (pure). group = { { name, class, role } } (you included). Returns
-- { counts = { TANK, HEALER, DAMAGER, none }, here = { [lower name] = true }, extra = { group rows not on the plan }, classes }.
function ns.RaidPlanSummary155(plan, group)
    local out = { counts = { TANK = 0, HEALER = 0, DAMAGER = 0, none = 0 }, here = {}, extra = {}, classes = {} }
    local planned = {}
    for _, e in ipairs(type(plan) == "table" and plan or {}) do
        if type(e) == "table" and type(e.name) == "string" then
            planned[e.name:lower()] = true
            local k = out.counts[e.role] and e.role or "none"
            out.counts[k] = out.counts[k] + 1
            if e.class then out.classes[e.class] = true end
        end
    end
    for _, m in ipairs(type(group) == "table" and group or {}) do
        local n = type(m) == "table" and ShortName(m.name)
        if n then
            if m.class then out.classes[m.class] = true end
            if planned[n:lower()] then out.here[n:lower()] = true else out.extra[#out.extra + 1] = m end
        end
    end
    return out
end
local function Plan() return Store("raidPlan155") end
local function GroupNow()
    local out = {}
    local okN, me = pcall(UnitName, "player")
    local _, myClass = UnitClass("player")
    local okR, myRole = pcall(UnitGroupRolesAssigned, "player")
    if okN and Str(me) then out[1] = { name = me, class = Str(myClass), unit = "player", role = okR and Str(myRole) or nil } end
    for _, m in ipairs(ns:GroupMembers()) do
        local ok, r = pcall(UnitGroupRolesAssigned, m.unit)
        out[#out + 1] = { name = m.name, class = m.class, unit = m.unit, role = ok and Str(r) or nil }
    end
    return out
end
local function BuffName(b)
    local ok, n = pcall(C_Spell and C_Spell.GetSpellName, b.id)
    return (ok and Str(n)) or ns:Tr(b.label)
end
-- How many in the group lack this buff now (nil when it cannot be told: in a fight, or hidden).
local function MissingNow(b, group)
    if ns.Yes(InCombatLockdown and InCombatLockdown()) or not ns.MissingBuff then return nil end
    local name = BuffName(b)
    local n, told = 0, false
    for _, m in ipairs(group) do
        local miss = ns.MissingBuff(m.unit, { name })
        if miss ~= nil then told = true end
        if miss then n = n + 1 end
    end
    return told and n or nil
end
local ROLE_LABEL = { TANK = "Tank", HEALER = "Healer", DAMAGER = "Damage" }
local function ClassName(class)
    local n = type(LOCALIZED_CLASS_NAMES_MALE) == "table" and LOCALIZED_CLASS_NAMES_MALE[class] or nil
    return Str(n) or tostring(class)
end
function ns:RaidPlan155(text)
    text = ns.Trim(text or "")
    local word, rest = text:match("^(%S*)%s*(.-)$")
    word = (word or ""):lower()
    local plan = Plan()
    if word == "add" and rest ~= "" then
        local name, a, b = rest:match("^(%S+)%s*(%S*)%s*(%S*)$")
        local role = ns.RaidPlanRole155(a) or ns.RaidPlanRole155(b)
        local class = ns.RaidPlanClass155(a) or ns.RaidPlanClass155(b)
        local did = ns.RaidPlanChange155(plan, "add", name, role, class)
        if did == "full" then ns:Print("The raid plan is full (40).") else ns:Print("Raid plan: %s %s.", name or rest, ns:Tr(did == "changed" and "changed" or "added")) end
    elseif word == "remove" and rest ~= "" then
        local did = ns.RaidPlanChange155(plan, "remove", rest)
        ns:Print(did == "removed" and "Raid plan: %s taken off." or "Raid plan: %s is not on it.", rest)
    elseif word == "clear" then
        for i = #plan, 1, -1 do plan[i] = nil end
        ns:Print("Raid plan cleared.")
    elseif word == "group" then
        local n = 0
        for _, m in ipairs(GroupNow()) do
            if ns.RaidPlanChange155(plan, "add", ShortName(m.name), m.role ~= "NONE" and m.role or nil, m.class) == "added" then n = n + 1 end
        end
        ns:Print("Raid plan: %d added from your group.", n)
    end
    local group = (IsInGroup and ns.Yes(IsInGroup())) and GroupNow() or {}
    local sum = ns.RaidPlanSummary155(plan, group)
    local dim = ns:ToneHex("dim")
    local lines = {}
    local c = sum.counts
    lines[#lines + 1] = { left = ns:AccentHex() .. format(ns:Tr("Coming: %d"), #plan) .. "|r",
        right = format(ns:Tr("%d tanks, %d healers, %d damage"), c.TANK, c.HEALER, c.DAMAGER) .. (c.none > 0 and (dim .. "  " .. format(ns:Tr("%d without a role"), c.none) .. "|r") or "") }
    local sorted = {}
    for _, e in ipairs(plan) do sorted[#sorted + 1] = e end
    local ORDER = { TANK = 1, HEALER = 2, DAMAGER = 3 }
    table.sort(sorted, function(a, b)
        if (ORDER[a.role] or 4) ~= (ORDER[b.role] or 4) then return (ORDER[a.role] or 4) < (ORDER[b.role] or 4) end
        return tostring(a.name) < tostring(b.name)
    end)
    for _, e in ipairs(sorted) do
        local hex = ClassHex(e.class)
        local inGroup = #group > 0 and (sum.here[tostring(e.name):lower()] and (ns:SignalHex("good") .. ns:Tr("in the group") .. "|r") or (dim .. ns:Tr("not here yet") .. "|r")) or ""
        lines[#lines + 1] = { left = "    " .. hex .. tostring(e.name) .. (hex ~= "" and "|r" or ""), right = dim .. ns:Tr(ROLE_LABEL[e.role] or "no role") .. "|r  " .. inGroup,
            tip = { tostring(e.name), ns:Tr("Right-click: take off the plan.") },
            click = function(button) if button == "RightButton" then ns:RaidPlan155("remove " .. tostring(e.name)) end end }
    end
    if #sum.extra > 0 then
        lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("In the group, not on the plan") .. "|r", right = tostring(#sum.extra) }
        for _, m in ipairs(sum.extra) do
            local hex = ClassHex(m.class)
            lines[#lines + 1] = { left = "    " .. hex .. tostring(ShortName(m.name)) .. (hex ~= "" and "|r" or ""), right = dim .. ns:Tr("click to add") .. "|r",
                click = function() ns:RaidPlan155("add " .. tostring(ShortName(m.name)) .. " " .. tostring(m.role and m.role ~= "NONE" and m.role:lower() or "") .. " " .. tostring(m.class or "")) end }
        end
    end
    local covered, missing = ns.BuffCoverage155(sum.classes)
    lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("Class buffs") .. "|r", right = format(ns:Tr("%d of %d covered"), #covered, #ns.RAID_BUFFS155) }
    for _, b in ipairs(covered) do
        local now = #group > 1 and MissingNow(b, group) or nil
        local right = ClassHex(b.class) .. ClassName(b.class) .. "|r"
        if b.talent then right = right .. dim .. " " .. ns:Tr("(talent)") .. "|r" end
        if now and now > 0 then right = right .. "  " .. ns:SignalHex("bad") .. format(ns:Tr("%d without it now"), now) .. "|r" end
        lines[#lines + 1] = { left = "    " .. ns:SignalHex("good") .. BuffName(b) .. "|r", right = right }
    end
    for _, b in ipairs(missing) do
        lines[#lines + 1] = { left = "    " .. dim .. BuffName(b) .. "|r", right = ns:SignalHex("bad") .. format(ns:Tr("no %s"), ClassName(b.class)) .. "|r" }
    end
    return ns:ShowList("RaidPlan155", "Raid plan", lines, "/fgui raidplan add <name> tank|healer|dps [class], remove <name>, group (adds your group), clear. Buffs from the classes on the plan and in the group.", 500, 460)
end

------------------------------------------------------------------------------------------
-- (52) Consumables per player. Message (prefix "FGUI", the group's channel): CON1:<potions>:<flasks>:<elixirs>:<food>:<short>:<planned>
-- and CONQ ("tell me yours"). Sent only with shareCons155 on; what is heard is checked (plain numbers, 0-999).
------------------------------------------------------------------------------------------
local PREFIX, TAG, ASK = "FGUI", "CON1:", "CONQ"
ns.groupCons155 = ns.groupCons155 or {}
local function Clamp(v) v = math.floor(tonumber(v) or 0); return math.max(0, math.min(999, v)) end
function ns.GroupConsMessage155(c)
    if type(c) ~= "table" then return nil end
    return TAG .. table.concat({ Clamp(c.potions), Clamp(c.flasks), Clamp(c.elixirs), Clamp(c.food), Clamp(c.short), Clamp(c.planned) }, ":")
end
function ns.GroupConsParse155(text)
    if type(text) ~= "string" or Secret(text) or #text > 40 then return nil end
    local a, b, c, d, e, f = text:match("^CON1:(%d%d?%d?):(%d%d?%d?):(%d%d?%d?):(%d%d?%d?):(%d%d?%d?):(%d%d?%d?)$")
    if not a then return nil end
    return { potions = tonumber(a), flasks = tonumber(b), elixirs = tonumber(c), food = tonumber(d), short = tonumber(e), planned = tonumber(f) }
end
-- What you carry (from the bags): potions, flasks, elixirs, food and drink; and your raid consumables plan.
function ns:MyCons155()
    local out = { potions = 0, flasks = 0, elixirs = 0, food = 0, short = 0, planned = 0 }
    local KIND = { [1] = "potions", [3] = "flasks", [2] = "elixirs", [5] = "food" }
    local okB, list = pcall(ns.BagConsumables or function() return {} end, ns)
    for _, e in ipairs(okB and type(list) == "table" and list or {}) do
        local k = KIND[e.sub]
        if k and type(e.id) == "number" then
            local ok, n = pcall(C_Item.GetItemCount, e.id)
            out[k] = out[k] + ((ok and Num(n)) or 0)
        end
    end
    if ns.RaidCons15Short then
        local ok, c = pcall(ns.RaidCons15Short)
        if ok and type(c) == "table" then out.short = tonumber(c.short) or 0 end
    end
    local okP, plan = pcall(function() return type(ns.root) == "table" and type(ns.root.raidCons15) == "table" and ns.root.raidCons15[ns:CharKey()] end)
    out.planned = (okP and type(plan) == "table") and #plan or 0
    return out
end
local sentAt, askedAt = -100, -100
local function Channel()
    if not ns.Yes(IsInGroup and IsInGroup()) then return nil end
    return ns.Yes(IsInRaid and IsInRaid()) and "RAID" or "PARTY"
end
local function CanSend()
    return ns.db and ns.db.shareCons155 == true and C_ChatInfo and C_ChatInfo.SendAddonMessage and Channel()
        and not ns.Yes(InCombatLockdown and InCombatLockdown()) and not ns:MessagingLocked()
end
function ns.GroupConsSend155()
    if not CanSend() then return false end
    local now = GetTime and GetTime() or 0
    if now - sentAt < 10 then return false end
    local msg = ns.GroupConsMessage155(ns:MyCons155())
    if not msg then return false end
    local ok, result = pcall(C_ChatInfo.SendAddonMessage, PREFIX, msg, Channel())
    if ok and result ~= false then sentAt = now; return true end
    return false
end
local function Ask()
    if not CanSend() then return false end
    local now = GetTime and GetTime() or 0
    if now - askedAt < 30 then return false end
    local ok, result = pcall(C_ChatInfo.SendAddonMessage, PREFIX, ASK, Channel())
    if ok and result ~= false then askedAt = now; return true end
    return false
end
function ns.GroupConsHeard155(text, sender)
    local who = ShortName(sender)
    if not who then return false end
    if text == ASK then ns:After(math.random and (1 + math.random() * 2) or 2, function() pcall(ns.GroupConsSend155) end); return "ask" end
    local c = ns.GroupConsParse155(text)
    if not c then return false end
    c.at = Now()
    ns.groupCons155[who] = c
    return true
end
function ns:GroupCons155()
    local sharing = ns.db and ns.db.shareCons155 == true
    if sharing then ns.GroupConsSend155(); Ask() end
    local dim = ns:ToneHex("dim")
    local function Row(c)
        local bits = { format(ns:Tr("potions %d"), c.potions), format(ns:Tr("flasks %d"), c.flasks), format(ns:Tr("elixirs %d"), c.elixirs), format(ns:Tr("food %d"), c.food) }
        local right = table.concat(bits, ", ")
        if (c.planned or 0) > 0 then
            right = right .. "  " .. ((c.short or 0) == 0 and (ns:SignalHex("good") .. ns:Tr("plan: all") .. "|r") or (ns:SignalHex("bad") .. format(ns:Tr("plan: %d short"), c.short) .. "|r"))
        end
        return right
    end
    local lines = {}
    local okMe, me = pcall(UnitName, "player")
    lines[#lines + 1] = { left = (okMe and Str(me)) or ns:Tr("You"), right = Row(ns:MyCons155()) }
    if not sharing then lines[#lines + 1] = { left = dim .. ns:Tr("Yours is not sent: switch on \"Share my consumables with my group\" to send it.") .. "|r", wrap = true } end
    local now = Now()
    for _, m in ipairs(ns:GroupMembers()) do
        local s = ShortName(m.name)
        local c = s and ns.groupCons155[s]
        local hex = ClassHex(m.class)
        if type(c) == "table" and now - (c.at or 0) < 3600 then
            lines[#lines + 1] = { left = hex .. s .. (hex ~= "" and "|r" or ""), right = Row(c) }
        else
            lines[#lines + 1] = { left = hex .. tostring(s) .. (hex ~= "" and "|r" or ""), right = dim .. ns:Tr("not shared") .. "|r" }
        end
    end
    return ns:ShowList("GroupCons155", "Consumables in the group", lines, "From group members whose add-on shares them (at a ready check, or when someone opens this list). Open it again in a moment for the answers.", 520, 420)
end
do
    local ev = CreateFrame("Frame")
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX) end
    for _, e in ipairs({ "CHAT_MSG_ADDON", "READY_CHECK" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Group consumables", function(_, event, prefix, text, channel, sender)
        if event == "READY_CHECK" then ns:After(1, function() pcall(ns.GroupConsSend155) end) return end
        if Secret(prefix) or prefix ~= PREFIX or Secret(text) or type(text) ~= "string" or Secret(sender) then return end
        if text:sub(1, #TAG) ~= TAG and text ~= ASK then return end
        local okMe, me = pcall(UnitName, "player")
        if okMe and ShortName(sender) == Str(me) then return end
        ns.GroupConsHeard155(text, sender)
    end))
end

------------------------------------------------------------------------------------------
-- (54) Soft reserves: root.softRes155 = { list = { { who, id, name } }, at }. A pasted list is read a line at a time:
-- a soft-reserve site's CSV (with its header line), "Name: item, item", or a line with one name and item ids or links.
------------------------------------------------------------------------------------------
local HEAD_NAME = { name = true, player = true, character = true, ["from player"] = true }
local HEAD_ITEM = { itemid = true, ["item id"] = true, id = true }
local function Fields(line)
    local out = {}
    for f in (line .. ","):gmatch("([^,;\t]*)[,;\t]") do out[#out + 1] = ns.Trim(f:gsub('^"(.*)"$', "%1")) end
    return out
end
local function Word(s) return type(s) == "string" and s:match("^[%a\128-\255][%a\128-\255'%-]*$") ~= nil end
function ns.SoftResParse155(text)
    local out = {}
    if type(text) ~= "string" then return out end
    local nameCol, idCol
    for raw in (text .. "\n"):gmatch("([^\r\n]*)[\r\n]") do
        local line = ns.Trim(raw)
        if line ~= "" and #out < 400 then
            local fields = Fields(line)
            local lowered = {}
            for i, f in ipairs(fields) do lowered[i] = f:lower() end
            local hn, hi
            for i, f in ipairs(lowered) do if HEAD_NAME[f] then hn = hn or i end; if HEAD_ITEM[f] then hi = hi or i end end
            if hn and hi then
                nameCol, idCol = hn, hi                                 -- (a header line: the columns from here on)
            elseif nameCol and idCol and fields[nameCol] and tonumber(fields[idCol]) then
                local who = fields[nameCol]
                if Word(who) then out[#out + 1] = { who = who, id = tonumber(fields[idCol]) } end
            else
                local who, rest = line:match("^([%a\128-\255][%a\128-\255'%-]*)%s*[:%-]%s*(.+)$")
                local items = {}
                if who then
                    for id in rest:gmatch("|Hitem:(%d+)") do items[#items + 1] = { id = tonumber(id) } end
                    if #items == 0 then
                        for raw in (rest .. ","):gmatch("([^,;]*)[,;]") do
                            local part = ns.Trim(raw)
                            if tonumber(part) then items[#items + 1] = { id = tonumber(part) }
                            elseif part ~= "" then items[#items + 1] = { name = part:gsub("^%[", ""):gsub("%]$", "") } end
                        end
                    end
                else                                                    -- (one name and ids or links, in any order)
                    local stripped = line:gsub("|c%x+|Hitem:(%d+)[^|]*|h.-|h|r", " %1 ")
                    local names = {}
                    for tok in stripped:gmatch("%S+") do
                        if tonumber(tok) then items[#items + 1] = { id = tonumber(tok) } elseif Word(tok) then names[#names + 1] = tok end
                    end
                    if #names == 1 then who = names[1] end
                end
                if who then for _, it in ipairs(items) do it.who = who; out[#out + 1] = it end end
            end
        end
    end
    return out
end
-- Who reserved an item (pure): list from SoftResParse155; id and name of the item. A list of names, in order.
function ns.SoftResWho155(list, id, name)
    local out, seen = {}, {}
    local low = type(name) == "string" and not Secret(name) and name:lower() or nil
    for _, e in ipairs(type(list) == "table" and list or {}) do
        local hit = (id and e.id == id) or (low and type(e.name) == "string" and e.name:lower() == low)
        if hit and not seen[e.who] then seen[e.who] = true; out[#out + 1] = e.who end
    end
    return out
end
local function SoftRes() return Store("softRes155") end
local function WhoFor(link)
    local list = SoftRes().list
    if type(list) ~= "table" or #list == 0 then return {} end
    local id = ItemID(link)
    local name = type(link) == "string" and not Secret(link) and link:match("|h%[(.-)%]|h") or nil
    return ns.SoftResWho155(list, id, name)
end
ns.SoftResWhoFor155 = WhoFor
function ns:SoftResTake155(text)
    local list = ns.SoftResParse155(text)
    if #list == 0 then ns:Print("Nothing read: paste lines like \"Name: item id, item id\", or the soft-reserve site's CSV with its first line."); return false end
    local sr = SoftRes()
    sr.list, sr.at = list, Now()
    local who = {}
    for _, e in ipairs(list) do who[e.who] = true end
    local n = 0
    for _ in pairs(who) do n = n + 1 end
    ns:Print("Soft reserves: %d items from %d players.", #list, n)
    return true
end
local pasteBox
local function ShowPaste()
    if not pasteBox then
        pasteBox = CreateFrame("Frame", "FantasyGlassUISoftResPaste", UIParent, ns.template)
        pasteBox:SetSize(480, 260)
        pasteBox:SetPoint("CENTER", 0, 100)
        pasteBox:SetFrameStrata("DIALOG")
        pasteBox:SetBackdrop(ns.BACKDROP)
        ns:Paint(pasteBox, "SetBackdropColor", "window", 0.97)
        ns:Paint(pasteBox, "SetBackdropBorderColor", "@border", 1)
        ns:Dress(pasteBox)
        local label = pasteBox:CreateFontString(nil, "OVERLAY")
        ns:Font(label, 11)
        label:SetPoint("TOPLEFT", 12, -10)
        label:SetWidth(456)
        label:SetJustifyH("LEFT")
        ns:Paint(label, "SetTextColor", "dim")
        label:SetText(ns:Tr("Paste the soft-reserve list (Ctrl+V), then press Use it."))
        local sf = CreateFrame("ScrollFrame", nil, pasteBox)
        sf:SetPoint("TOPLEFT", 12, -32)
        sf:SetPoint("BOTTOMRIGHT", -12, 42)
        local eb = ns:CreateEditBox(sf, 456, 180)
        eb:SetMultiLine(true)
        eb:SetMaxLetters(20000)
        sf:SetScrollChild(eb)
        sf:EnableMouseWheel(true)
        sf:SetScript("OnMouseWheel", function(self, d)
            local okR, range = pcall(self.GetVerticalScrollRange, self)
            local okS, at = pcall(self.GetVerticalScroll, self)
            if okR and okS and type(range) == "number" and type(at) == "number" then self:SetVerticalScroll(math.max(0, math.min(range, at - d * 30))) end
        end)
        eb:SetScript("OnEscapePressed", function() pasteBox:Hide() end)
        eb:SetScript("OnEnterPressed", nil)
        local use = ns:CreateButton(pasteBox, "Use it", 120, 22, function()
            if ns:SoftResTake155(eb:GetText()) then pasteBox:Hide() end
        end)
        use:SetPoint("BOTTOMRIGHT", -12, 10)
        local close = ns:CreateButton(pasteBox, "Close", 80, 22, function() pasteBox:Hide() end)
        close:SetPoint("RIGHT", use, "LEFT", -8, 0)
        pasteBox.eb = eb
        ns.GameInsert(UISpecialFrames, "UISpecialFrames", "FantasyGlassUISoftResPaste")
    end
    pasteBox.eb:SetText("")
    pasteBox:Show()
    pasteBox.eb:SetFocus()
    return pasteBox
end
function ns:SoftRes155(text)
    text = ns.Trim(text or "")
    local word, rest = text:match("^(%S*)%s*(.-)$")
    word = (word or ""):lower()
    if word == "clear" then
        local sr = SoftRes()
        sr.list, sr.at = nil, nil
        ns:Print("Soft reserves cleared.")
        return true
    elseif word == "paste" or word == "" and #(SoftRes().list or {}) == 0 then
        if rest ~= "" then return ns:SoftResTake155(rest) end
        return ShowPaste()
    elseif word ~= "list" and word ~= "" then
        return ns:SoftResTake155(text)                                    -- (a one-line list typed in)
    end
    local list = SoftRes().list or {}
    local by, order = {}, {}
    for _, e in ipairs(list) do
        local key = e.id and ("#" .. e.id) or ("n:" .. tostring(e.name):lower())
        if not by[key] then by[key] = { e = e, who = {} }; order[#order + 1] = key end
        table.insert(by[key].who, e.who)
    end
    local lines = { { left = ns:AccentHex() .. ns:Tr("Paste a new list") .. "|r", action = true, click = function() ShowPaste() end } }
    local dim = ns:ToneHex("dim")
    for _, key in ipairs(order) do
        local x = by[key]
        local label = x.e.name
        if x.e.id then local _, link = ns:GetItemInfo(x.e.id); label = Str(link) or ("#" .. x.e.id) end
        lines[#lines + 1] = { left = tostring(label), link = x.e.id and Str(select(2, ns:GetItemInfo(x.e.id))) or nil, right = dim .. table.concat(x.who, ", ") .. "|r" }
    end
    return ns:ShowList("SoftRes155", "Soft reserves", lines, "Who reserved what. A loot roll or loot window says who reserved the item, and so does its tooltip. /fgui softres clear forgets the list.", 480, 420)
end
do
    local said = {}
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "START_LOOT_ROLL", "LOOT_OPENED" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Soft reserves", function(_, event, a)
        local sr = type(ns.root) == "table" and type(ns.root.softRes155) == "table" and ns.root.softRes155 or nil
        if not (sr and type(sr.list) == "table" and #sr.list > 0) then return end
        local links = {}
        if event == "START_LOOT_ROLL" then
            local ok, link = pcall(GetLootRollItemLink, a)
            if ok then links[1] = link end
        else
            local okN, n = pcall(GetNumLootItems)
            for slot = 1, (okN and Num(n)) or 0 do local ok, l = pcall(GetLootSlotLink, slot); if ok then links[#links + 1] = l end end
        end
        local now = GetTime and GetTime() or 0
        for _, link in ipairs(links) do
            if Str(link) then
                local who = WhoFor(link)
                local key = ItemID(link)
                if #who > 0 and key and not (said[key] and now - said[key] < 20) then
                    said[key] = now
                    ns:Print("Soft-reserved: %s by %s", link, table.concat(who, ", "))
                end
            end
        end
    end))
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
        pcall(TooltipDataProcessor.AddTooltipPostCall, Enum.TooltipDataType.Item, ns:Guard("Soft reserve tooltip", function(tip)
            if (tip ~= GameTooltip and tip ~= _G.ItemRefTooltip) or not tip.GetItem then return end
            local sr = type(ns.root) == "table" and type(ns.root.softRes155) == "table" and ns.root.softRes155 or nil
            if not (sr and type(sr.list) == "table" and #sr.list > 0) then return end
            local ok, _, link = pcall(tip.GetItem, tip)
            if not ok or not Str(link) then return end
            local who = WhoFor(link)
            if #who > 0 then local r, g, b = ns:Signal("warn"); tip:AddLine(format(ns:Tr("Soft-reserved by %s"), table.concat(who, ", ")), r, g, b) end
        end))
    end
end

------------------------------------------------------------------------------------------
-- (56) The lockout gem: Starcut's status gems (StarcutControls.lua) get one more, after the weekly gold gem when it
-- shows. Filled as the week runs down to the reset; its tooltip lists this character's lockouts.
------------------------------------------------------------------------------------------
-- (pure) lockouts = { { name, difficulty, ends, done, bosses, raid } }; weekly = seconds to the weekly reset.
-- Returns { fill, saved, soonest, rows = { { name, left, done, bosses } } }.
function ns.LockoutGem155(lockouts, now, weekly)
    local rows, soonest = {}, nil
    for _, l in ipairs(type(lockouts) == "table" and lockouts or {}) do
        local ends = type(l) == "table" and tonumber(l.ends)
        if ends and ends > now and type(l.name) == "string" then
            rows[#rows + 1] = { name = l.name, difficulty = l.difficulty, left = ends - now, done = tonumber(l.done) or 0, bosses = tonumber(l.bosses) or 0, raid = l.raid }
            if not soonest or ends - now < soonest then soonest = ends - now end
        end
    end
    table.sort(rows, function(a, b) if a.left ~= b.left then return a.left < b.left end return a.name < b.name end)
    local left = soonest or tonumber(weekly)
    local fill = left and math.max(0, math.min(1, left / (7 * 86400))) or 0
    return { fill = fill, saved = #rows > 0, soonest = left, rows = rows }
end
do
    local GEM = 13
    local function Width(n) return GEM * n + 4 * (n - 1) end
    -- The gems row's width, for however many extra gems show (the weekly gold gem calls this too).
    function ns.StatusGemsWidth155(host)
        if type(host) ~= "table" then return end
        local n = 3
        local gold, lock = rawget(host, "goldweek"), rawget(host, "lockout155")
        local goldOn = type(gold) == "table" and ns.Yes(gold:IsShown())
        if goldOn then n = n + 1 end
        if type(lock) == "table" and ns.Yes(lock:IsShown()) then
            n = n + 1
            lock:ClearAllPoints()
            lock:SetPoint("LEFT", host, "LEFT", (goldOn and 4 or 3) * (GEM + 4), 0)
        end
        pcall(host.SetWidth, host, Width(n))
    end
    function ns.LockoutGemTick155()
        local host = ns.statusGems
        if type(host) ~= "table" or not ns.StatusGemFrame or not ns.StatusGemShow then return nil end
        local gem = rawget(host, "lockout155")
        if not (ns.db and ns.db.lockoutGem155) then
            if gem and ns.Yes(gem:IsShown()) then gem:Hide(); ns.StatusGemsWidth155(host) end
            return nil
        end
        local me = type(ns.root) == "table" and type(ns.root.alts) == "table" and ns.root.alts[ns:CharKey()] or nil
        local weekly
        local D = C_DateAndTime
        if D and D.GetSecondsUntilWeeklyReset then local ok, v = pcall(D.GetSecondsUntilWeeklyReset); if ok then weekly = Num(v) end end
        local g = ns.LockoutGem155(type(me) == "table" and me.lockouts or nil, Now(), weekly)
        if not gem then gem = ns.StatusGemFrame(host, 4, "lockout155") end
        gem:Show()
        ns.StatusGemsWidth155(host)
        local r, gg, b = 0.55, 0.6, 0.7
        if g.saved then r, gg, b = ns:Signal("warn") end
        ns.StatusGemShow(gem, { fill = math.max(0.1, g.fill), color = { r, gg, b } })
        gem.tip = g.soonest and format(ns:Tr("Lockouts reset in %s"), ns.TimeLeft(g.soonest)) or ns:Tr("Raid lockouts")
        local rows = {}
        for i, l in ipairs(g.rows) do
            if i > 8 then break end
            rows[#rows + 1] = format("%s  %d/%d  %s", l.name, l.done, l.bosses, ns.TimeLeft(l.left))
        end
        gem.tip2 = #rows > 0 and table.concat(rows, "\n") or ns:Tr("Not saved to anything.")
        return g
    end
    ns:Every(10, "Lockout gem", function() if ns.statusGems then pcall(ns.LockoutGemTick155) end end)
end

------------------------------------------------------------------------------------------
-- (57) World boss sightings you note yourself: root.worldBoss155 = { { name, zone, map, x, y, at, by } } (100 at most).
------------------------------------------------------------------------------------------
-- (pure) By boss: { { name, n, last (the newest sighting), gap (average seconds between sightings) } }, newest first.
function ns.WorldBossSummary155(list)
    local by = {}
    for _, s in ipairs(type(list) == "table" and list or {}) do
        if type(s) == "table" and type(s.name) == "string" and tonumber(s.at) then
            local e = by[s.name:lower()] or { name = s.name, n = 0, times = {} }
            e.n = e.n + 1
            e.times[#e.times + 1] = tonumber(s.at)
            if not e.last or s.at > e.last.at then e.last = s end
            by[s.name:lower()] = e
        end
    end
    local out = {}
    for _, e in pairs(by) do
        table.sort(e.times)
        if #e.times >= 2 then e.gap = (e.times[#e.times] - e.times[1]) / (#e.times - 1) end
        e.times = nil
        out[#out + 1] = e
    end
    table.sort(out, function(a, b) return a.last.at > b.last.at end)
    return out
end
function ns.WorldBossNote155(list, s)
    if type(list) ~= "table" or type(s) ~= "table" or not Str(s.name) then return false end
    for _, o in ipairs(list) do                               -- (the same boss within ten minutes: one sighting)
        if type(o) == "table" and type(o.name) == "string" and o.name:lower() == s.name:lower() and math.abs((tonumber(o.at) or 0) - (tonumber(s.at) or 0)) < 600 then return false end
    end
    list[#list + 1] = s
    while #list > 100 do table.remove(list, 1) end
    return true
end
function ns:WorldBoss155(text)
    text = ns.Trim(text or "")
    local low = text:lower()
    local list = Store("worldBoss155")
    if low == "clear" then
        for i = #list, 1, -1 do list[i] = nil end
        ns:Print("World boss sightings cleared.")
        return true
    end
    if low ~= "" and low ~= "list" then
        local name = text
        if low == "target" or low == "here" then name = nil end
        if not name then
            local okE, exists = pcall(UnitExists, "target")
            local okP, isPlayer = pcall(UnitIsPlayer, "target")
            local okN, n = pcall(UnitName, "target")
            if okE and ns.Is(exists, true) and okP and not ns.Is(isPlayer, true) and okN then name = Str(n) end
        end
        if not name then ns:Print("Target the world boss, or give its name: /fgui worldboss <name>."); return false end
        local okM, map = pcall(C_Map.GetBestMapForUnit, "player")
        map = okM and Num(map) or nil
        local x, y
        if map and ns.MapPosition then x, y = ns.MapPosition(map, "player") end
        local okZ, zone = pcall(GetRealZoneText)
        local s = { name = name, zone = okZ and Str(zone) or nil, map = map, x = x and math.floor(x * 1000 + 0.5) / 10 or nil,
            y = y and math.floor(y * 1000 + 0.5) / 10 or nil, at = Now(), by = ns:CharKey() }
        if ns.WorldBossNote155(list, s) then ns:Print("Sighting of %s noted.", name) else ns:Print("%s was already noted here a moment ago.", name) end
        return true
    end
    local dim = ns:ToneHex("dim")
    local lines = {}
    for _, e in ipairs(ns.WorldBossSummary155(list)) do
        local s = e.last
        local okD, day = pcall(date, "%a %d %b, %H:%M", s.at)
        lines[#lines + 1] = { left = ns:AccentHex() .. e.name .. "|r", right = dim .. format(ns:TrN(e.n, "%d sighting", "%d sightings"), e.n) .. "|r" }
        local where = (s.zone or "?") .. ((s.x and s.y) and format("  %.1f, %.1f", s.x, s.y) or "")
        lines[#lines + 1] = { left = "    " .. where, right = (okD and day or "") .. "  " .. dim .. (ns.Ago and ns.Ago(Now() - s.at) or "") .. "|r",
            click = (s.x and s.y and s.map) and function() ns:SetWaypoint(s.x / 100, s.y / 100, e.name, s.map) end or nil }
        if e.gap then lines[#lines + 1] = { left = "    " .. dim .. format(ns:Tr("seen about every %s"), ns.TimeLeft(e.gap)) .. "|r" } end
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("No sightings yet: target a world boss and type /fgui worldboss (or /fgui worldboss <name>)."), wrap = true } end
    return ns:ShowList("WorldBoss155", "World boss sightings", lines, "Only what you noted yourself, with where and when. Click a place for the arrow.", 480, 400)
end

------------------------------------------------------------------------------------------
-- (58) Reputation gear: root.repGear155[id] = { link, faction, standing (a word), from, at }, noted at merchants that
-- sell gear needing a reputation, and read from your wishlist's tooltips.
------------------------------------------------------------------------------------------
-- The game's "Requires %s - %s" as a pattern with two captures.
function ns.RepReqPattern155(template)
    if type(template) ~= "string" or Secret(template) then return nil end
    template = template:gsub("%%%d%$s", "%%s")      -- (15.5) a numbered "%1$s" (German and others) counts as "%s" before the check
    if not template:find("%s", 1, true) then return nil end
    local p = template:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%s", "(.+)")
    return "^" .. p .. "$"
end
-- (pure) The faction and standing word in tooltip lines ({ leftText }), or nil.
function ns.RepRequirement155(lines, pattern)
    if not pattern then return nil end
    if type(lines) ~= "table" then return nil end
    for i = 1, math.min(#lines, 40) do
        local l = lines[i]
        local t = type(l) == "table" and l.leftText or l
        if type(t) == "string" and not Secret(t) then
            local f, s = t:match(pattern)
            if f and s then return ns.Trim(f), ns.Trim(s) end
        end
    end
end
local function RepPattern() return ns.RepReqPattern155(ITEM_REQ_REPUTATION or "Requires %s - %s") end
local function NoteRepGear(link, lines, from)
    local id = ItemID(link)
    if not id then return false end
    local okI, _, _, _, loc = pcall(C_Item.GetItemInfoInstant, link)
    if not (okI and type(loc) == "string" and loc ~= "" and ns.EQUIP_SLOTS and ns.EQUIP_SLOTS[loc]) then return false end
    local faction, standing = ns.RepRequirement155(lines, RepPattern())
    if not faction then return false end
    local store = Store("repGear155")
    local n = 0
    for _ in pairs(store) do n = n + 1 end
    if not store[id] and n >= 300 then return false end
    store[id] = { link = link, faction = faction, standing = standing, from = from, at = Now() }
    return true
end
-- (pure) By faction: { { faction, items = { { id, link, standing (number or nil), want } }, want } }, the most wanted first.
-- want(id, link) -> true for an item you want (an upgrade or on your wishlist).
function ns.RepGearByFaction155(store, want, standingOf)
    local by = {}
    for id, e in pairs(type(store) == "table" and store or {}) do
        if type(e) == "table" and type(e.faction) == "string" then
            local f = by[e.faction] or { faction = e.faction, items = {}, want = 0 }
            local w = want and want(id, e.link) or false
            if w then f.want = f.want + 1 end
            f.items[#f.items + 1] = { id = id, link = e.link, standing = standingOf and standingOf(e.standing) or nil, word = e.standing, want = w, from = e.from }
            by[e.faction] = f
        end
    end
    local out = {}
    for _, f in pairs(by) do
        table.sort(f.items, function(a, b) if a.want ~= b.want then return a.want end return (a.standing or 9) < (b.standing or 9) end)
        out[#out + 1] = f
    end
    table.sort(out, function(a, b) if a.want ~= b.want then return a.want > b.want end return a.faction < b.faction end)
    return out
end
function ns:RepGear155()
    local wish = type(ns.root) == "table" and type(ns.root.lootWish) == "table" and ns.root.lootWish or {}
    if C_TooltipInfo and C_TooltipInfo.GetHyperlink then                    -- (your wishlist, read again each time)
        for _, w in pairs(wish) do
            if type(w) == "table" and Str(w.link) then
                local ok, data = pcall(C_TooltipInfo.GetHyperlink, w.link)
                if ok and type(data) == "table" then NoteRepGear(w.link, data.lines, nil) end
            end
        end
    end
    local function Want(id, link)
        if ns.LootWished and ns.LootWished(id) then return true end
        local up = ns.UpgradeAmount and Str(link) and ns.UpgradeAmount(link)
        return (type(up) == "number" and up > 0) and true or false
    end
    local list = ns.RepGearByFaction155(Store("repGear155"), Want, ns.Goals14StandingFromWord)
    local dim = ns:ToneHex("dim")
    local lines = {}
    for _, f in ipairs(list) do
        local fid, fname = nil, f.faction
        if ns.Goals14FindFaction then fid, fname = ns.Goals14FindFaction(f.faction); fname = fname or f.faction end
        local d = fid and ns.Goals14FactionData and ns.Goals14FactionData(fid) or nil
        local mine = d and Num(d.reaction) or nil
        local top
        for _, it in ipairs(f.items) do if it.want and it.standing and (not top or it.standing > top) then top = it.standing end end
        local left = (top and d and ns.Goals14RepLeft) and ns.Goals14RepLeft(d, top) or nil
        local right = (mine and ns.Goals14StandingName) and ns.Goals14StandingName(mine) or ""
        if left and left > 0 then right = right .. dim .. "  " .. format(ns:Tr("%s to %s"), ns.Goals14Number and ns.Goals14Number(left) or tostring(left), ns.Goals14StandingName(top)) .. "|r" end
        lines[#lines + 1] = { left = ns:AccentHex() .. fname .. "|r" .. (f.want > 0 and (dim .. "  " .. format(ns:TrN(f.want, "%d piece you want", "%d pieces you want"), f.want) .. "|r") or ""), right = right,
            click = (fid and top and ns.Goals14AddRepGoal) and function() ns:Goals14AddRepGoal(fid, fname, top); ns:Print("Reputation goal: %s, %s.", fname, ns.Goals14StandingName(top)) end or nil,
            tip = (fid and top) and { fname, ns:Tr("Click: make it a reputation goal.") } or nil }
        for i, it in ipairs(f.items) do
            if i > 8 then lines[#lines + 1] = { left = "    " .. dim .. format(ns:Tr("and %d more"), #f.items - 8) .. "|r" }; break end
            local has = mine and it.standing and mine >= it.standing
            local need = it.word and ((has and ns:SignalHex("good") or ns:SignalHex("bad")) .. it.word .. "|r") or ""
            local up = ns.UpgradeAmount and Str(it.link) and ns.UpgradeAmount(it.link)
            local star = (ns.LootWished and ns.LootWished(it.id)) and ((ns.LOOT_STAR or "*") .. " ") or ""
            lines[#lines + 1] = { left = "    " .. star .. (it.want and "" or dim) .. tostring(it.link) .. (it.want and "" or "|r"), link = it.link,
                right = ((type(up) == "number" and up > 0) and (ns:SignalHex("good") .. "+" .. up .. "|r  ") or "") .. need .. (it.from and (dim .. "  " .. it.from .. "|r") or "") }
        end
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("No reputation gear known yet: it is noted when you open a merchant that sells some, and from your wishlist."), wrap = true } end
    return ns:ShowList("RepGear155", "Reputation gear", lines, "Gear that needs a reputation, by faction: the pieces you want (upgrades and your wishlist) first. Click a faction to make it a reputation goal.", 540, 440)
end
do
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "MERCHANT_SHOW")
    ev:SetScript("OnEvent", ns:Guard("Reputation gear", function()
        ns:After(0.5, function()
            if not (C_TooltipInfo and C_TooltipInfo.GetMerchantItem) then return end
            local okN, n = pcall(GetMerchantNumItems)
            local okV, vendor = pcall(UnitName, "npc")
            vendor = okV and Str(vendor) or nil
            for i = 1, math.min(150, (okN and Num(n)) or 0) do
                local okL, link = pcall(GetMerchantItemLink, i)
                if okL and Str(link) then
                    local ok, data = pcall(C_TooltipInfo.GetMerchantItem, i)
                    if ok and type(data) == "table" then pcall(NoteRepGear, link, data.lines, vendor) end
                end
            end
        end)
    end))
end
