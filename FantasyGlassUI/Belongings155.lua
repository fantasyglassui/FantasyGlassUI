local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (15.5) Bags, mail, characters and alts (ideas 81-100). Like Belongings15.lua it only reads and suggests:
-- nothing here sells, buys, mails, moves or destroys an item. Account-wide records, by character key:
--   root.charNotes[key]       your note on a character, said at its login (91)
--   root.altGoals155[key]     a level you want that character at (94)
--   root.shopList155[id]      how many of an item you want, counted over every character (95)
--   root.mailLog155           letters you sent and took, newest last (87, with mailHistory on)
--   /fgui altboard            every character on one board: level, gold, rested, lockouts, next task, goal (81)
--   /fgui charnote <text>     a note on this character, said when you log in on it (91)
--   /fgui altgoal [name] 40   a level goal for a character, with a forecast from its own pace (94)
--   /fgui spaceplan           free slots in bags and bank on every character, and how to free more (85)
--   /fgui mailhistory [word]  what you sent and took from the mail, and when (87)
--   /fgui shop add [item] 20  a shopping list shared by every character (95)
-- and: the usual receiver of an item at the mailbox (86), mail about to leave in the login briefing (88),
-- missing pieces of a gear set (90), time by activity in /fgui recap played (93), quest items to clear after a
-- turn-in (97), what bound gear is worth in /fgui clutter (98), and the week of every character in /fgui gold (100).
------------------------------------------------------------------------------------------
local floor, min, max, ceil = math.floor, math.min, math.max, math.ceil
local DAY = 86400

local function Num(v)
    if Secret(v) or type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return nil end
    return v
end
local function Str(v) if type(v) == "string" and not Secret(v) and v ~= "" then return v end end
local function Now() local ok, t = pcall(time); return (ok and Num(t)) or 0 end
local function Root() return type(ns.root) == "table" and ns.root or nil end
local function Store(name)
    local root = Root()
    if not root then return {} end
    if type(root[name]) ~= "table" then root[name] = {} end
    return root[name]
end
local function ItemID(link)
    if type(link) == "number" then return link end
    link = Str(link)
    return link and tonumber(link:match("item:(%d+)")) or nil
end
local function Chars()
    local root = Root()
    local inv = root and type(root.inventory) == "table" and root.inventory
    return inv and type(inv.chars) == "table" and inv.chars or {}
end
local function NameOf(key)
    if type(key) ~= "string" then return tostring(key) end
    if ns.StorageLabel then local ok, n = pcall(ns.StorageLabel, key); if ok and type(n) == "string" then return n end end
    return key:match("^(.-) %- .+$") or key
end
local function ItemName(id)
    local ok, name = pcall(ns.GetItemInfo, ns, id)
    return (ok and Str(name)) or ("item:" .. tostring(id))
end
local function Span(secs)
    secs = floor(tonumber(secs) or 0)
    local h, m = floor(secs / 3600), floor(secs % 3600 / 60)
    if h > 0 then return format(ns:Tr("%d h %d min"), h, m) end
    return format(ns:Tr("%d min"), m)
end
local function ClassHex(class)
    local ok, r, g, b = pcall(ns.ClassRGB, ns, class)
    if ok and Num(r) and Num(g) and Num(b) then return format("|cff%02x%02x%02x", floor(r * 255 + 0.5), floor(g * 255 + 0.5), floor(b * 255 + 0.5)) end
    return ns:ToneHex("text")
end

------------------------------------------------------------------------------------------
-- (91) Character notes
------------------------------------------------------------------------------------------
-- notes[key] = text: set, or cleared by "" / "clear". Returns "set", "cleared" or nil (nothing to do).
function ns.CharNoteSet155(notes, key, text)
    if type(notes) ~= "table" or type(key) ~= "string" then return nil end
    text = ns.Trim((Str(text) or ""):gsub("|", "")):sub(1, 120)
    if text == "" or text:lower() == "clear" or text:lower() == "off" then
        if notes[key] == nil then return nil end
        notes[key] = nil
        return "cleared"
    end
    notes[key] = text
    return "set"
end
function ns.CharNote155(key)
    local root = Root()
    local n = root and type(root.charNotes) == "table" and root.charNotes[key]
    return Str(n)
end
function ns:CharNoteCommand155(text)
    text = ns.Trim(text or "")
    if text == "" or text:lower() == "list" then
        local lines = {}
        for key, n in pairs(Store("charNotes")) do
            if Str(n) then lines[#lines + 1] = { left = NameOf(key), right = n, tip = { NameOf(key), n } } end
        end
        table.sort(lines, function(a, b) return a.left < b.left end)
        if #lines == 0 then lines[1] = { left = ns:Tr("No character notes yet: /fgui charnote, then your note, on the character it is for."), tone = "dim", wrap = true } end
        return ns:ShowList("CharNotes155", "Character notes", lines, "Each note is said when you log in on that character. /fgui charnote clear takes this one's away.", 460, min(380, 90 + #lines * 22))
    end
    local did = ns.CharNoteSet155(Store("charNotes"), ns:CharKey(), text)
    if did == "set" then ns:Print("Character note kept: %s", ns.CharNote155(ns:CharKey()))
    elseif did == "cleared" then ns:Print("Character note removed.")
    else ns:Print("This character has no note.") end
    return did
end

------------------------------------------------------------------------------------------
-- (94) Level goals for each character, with a forecast from its own pace
------------------------------------------------------------------------------------------
-- The usual time a level took (seconds) around `level`: the character's own whole levels within six of it (the
-- five nearest), else every character's. levels = root.plannerLevels (by key). nil with nothing recorded.
function ns.LevelPace155(levels, key, level)
    level = Num(level) or 1
    local function From(list)
        local near = {}
        for l, e in pairs(type(list) == "table" and list or {}) do
            local s = type(l) == "number" and type(e) == "table" and not e.partial and Num(e.s)
            if s and s > 0 and math.abs(l - level) <= 6 then near[#near + 1] = { l = l, s = s } end
        end
        table.sort(near, function(a, b)
            local da, db = math.abs(a.l - level), math.abs(b.l - level)
            if da ~= db then return da < db end
            return a.l > b.l
        end)
        local sum, n = 0, 0
        for i = 1, min(5, #near) do sum, n = sum + near[i].s, n + 1 end
        return n > 0 and sum / n or nil
    end
    levels = type(levels) == "table" and levels or {}
    local own = From(levels[key])
    if own then return own, "own" end
    local sum, n = 0, 0
    for k, list in pairs(levels) do
        if k ~= key then local s = From(list); if s then sum, n = sum + s, n + 1 end end
    end
    if n > 0 then return sum / n, "account" end
    return nil
end
-- c = { level, xpPct }; pace = seconds a level; perWeek = seconds played in a usual week. Returns
-- { done = true } or { left (levels), secs, weeks } (secs and weeks nil when unknown).
function ns.AltGoalForecast155(c, goal, pace, perWeek)
    local level, want = type(c) == "table" and Num(c.level), Num(goal)
    if not (level and want) then return nil end
    if level >= want then return { done = true } end
    local left = max(0, want - level - (Num(c.xpPct) or 0) / 100)
    local out = { left = left }
    if Num(pace) and pace > 0 then
        out.secs = floor(left * pace + 0.5)
        if Num(perWeek) and perWeek >= 600 then out.weeks = max(1, ceil(out.secs / perWeek)) end
    end
    return out
end
-- A usual week's play of one character: the average of its weeks with time in them (root.weeks).
function ns.UsualWeek155(weeks, key)
    if not ns.PlayedWeeks15 then return nil end
    local _, by = ns.PlayedWeeks15(weeks, 8)
    local sum, n = 0, 0
    for _, s in ipairs(type(by) == "table" and by[key] or {}) do if Num(s) and s > 0 then sum, n = sum + s, n + 1 end end
    return n > 0 and sum / n or nil
end
function ns.AltGoalText155(goal, f)
    if type(f) ~= "table" then return nil end
    if f.done then return format(ns:Tr("Level %d goal reached"), goal) end
    if not f.secs then return format(ns:Tr("Level %d goal: no pace recorded yet"), goal) end
    local text = format(ns:Tr("Level %d goal: about %s of play"), goal, Span(f.secs))
    if f.weeks then text = text .. ", " .. format(ns:TrN(f.weeks, "about %d week at your usual time", "about %d weeks at your usual time"), f.weeks) end
    return text
end
-- The forecast line for one character record (root.alts entry with .key), or nil without a goal.
function ns.AltGoalLine155(c)
    local root = Root()
    local key = type(c) == "table" and c.key
    local goal = key and root and type(root.altGoals155) == "table" and Num(root.altGoals155[key])
    if not goal then return nil end
    local pace = ns.LevelPace155(root.plannerLevels, key, c.level)
    local f = ns.AltGoalForecast155(c, goal, pace, ns.UsualWeek155(root.weeks, key))
    return ns.AltGoalText155(goal, f), f
end
-- "/fgui altgoal 40", "/fgui altgoal Jaina 40", "/fgui altgoal Jaina off"; alone: every goal.
function ns.AltGoalParse155(text)
    text = ns.Trim(Str(text) or "")
    local who, rest = text:match("^(%S+)%s+(%S+)$")
    if not who then rest = text end
    local lower = (rest or ""):lower()
    if lower == "off" or lower == "clear" then return who, false end
    local n = tonumber(rest)
    if n and n >= 2 and n <= 200 then return who, floor(n) end
    return nil
end
function ns:AltGoalCommand155(text)
    if ns.Trim(text or "") == "" then return ns:ShowAltBoard155() end
    local who, level = ns.AltGoalParse155(text)
    if level == nil then ns:Print("Type /fgui altgoal 40 for this character, or /fgui altgoal <name> 40 (off to remove it)."); return nil end
    local key = ns:CharKey()
    if who then
        key = nil
        for _, c in ipairs(ns.Characters and ns:Characters() or {}) do
            if type(c.name) == "string" and c.name:lower() == who:lower() then key = c.key end
        end
        if not key then ns:Print("No character called %s is known yet: log in on it once.", who); return nil end
    end
    local goals = Store("altGoals155")
    goals[key] = level or nil
    if level then ns:Print("Level goal for %s: %d.", NameOf(key), level) else ns:Print("Level goal for %s removed.", NameOf(key)) end
    return key
end

------------------------------------------------------------------------------------------
-- (81) The alt board: every character on one list, with what /fgui alts, /fgui alttasks and the goals know.
------------------------------------------------------------------------------------------
-- c: a ns:Characters() row (with key); alt: its root.alts record; s: its storage record; note, goal: texts or nil.
-- Returns { left, right, detail = { lines } }.
function ns.AltBoardRow155(c, alt, s, now, note, goal)
    if type(c) ~= "table" then return nil end
    alt = type(alt) == "table" and alt or c
    local left = ClassHex(c.class) .. tostring(c.name or "?") .. "|r" .. (c.current and "  *" or "")
    if Num(c.level) then left = left .. "  " .. ns:ToneHex("dim") .. format(ns:Tr("Level %d"), c.level) .. ((Num(alt.xpPct) and alt.xpPct > 0) and (" (" .. alt.xpPct .. "%)") or "") .. "|r" end
    local detail = {}
    local facts = {}
    if Num(c.rested) and c.rested > 0 then facts[#facts + 1] = format(ns:Tr("Rested: %d%% of a level"), c.rested) end
    local saved = {}
    for _, l in ipairs(type(c.lockouts) == "table" and c.lockouts or {}) do
        if type(l) == "table" and Str(l.name) and (not Num(l.ends) or l.ends > (now or 0)) then saved[#saved + 1] = l.name end
    end
    if #saved > 0 then facts[#facts + 1] = format(ns:Tr("Saved to: %s"), table.concat(saved, ", ")) end
    if #facts > 0 then detail[#detail + 1] = table.concat(facts, "   ") end
    local tasks = ns.AltTasks15 and ns.AltTasks15(alt, s, now) or {}
    if tasks[1] then detail[#detail + 1] = format(ns:Tr("Next: %s"), tasks[1]) end
    if goal then detail[#detail + 1] = goal end
    if note then detail[#detail + 1] = format(ns:Tr("Note: %s"), note) end
    return { left = left, right = ns:Coins(Num(c.gold) or 0), detail = detail }
end
function ns:ShowAltBoard155()
    if ns.RecordCharacter then pcall(ns.RecordCharacter, ns) end
    local root = Root() or {}
    local list, total = {}, 0
    if ns.Characters then list, total = ns:Characters() end
    table.sort(list, function(a, b)
        if a.current ~= b.current then return a.current end
        if (a.level or 0) ~= (b.level or 0) then return (a.level or 0) > (b.level or 0) end
        return (a.name or "") < (b.name or "")
    end)
    local now = Now()
    local lines = {}
    for _, c in ipairs(list) do
        local alt = type(root.alts) == "table" and type(root.alts[c.key]) == "table" and root.alts[c.key] or c
        local goal = ns.AltGoalLine155({ key = c.key, level = c.level, xpPct = alt.xpPct })
        local row = ns.AltBoardRow155(c, alt, Chars()[c.key], now, ns.CharNote155(c.key), goal)
        if row then
            local tip = ns.AltTip and ns.AltTip(c, now) or nil
            lines[#lines + 1] = { left = row.left, right = row.right, tip = tip }
            for _, d in ipairs(row.detail) do lines[#lines + 1] = { left = d, indent = 16, tone = "dim", tip = tip } end
        end
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("No characters known yet: log in on each once."), tone = "dim" }
    else
        lines[#lines + 1] = { left = "" }
        lines[#lines + 1] = { left = ns:Tr("Total"), right = ns:Coins(total), tone = "@accent" }
    end
    return ns:ShowList("AltBoard155", "All your characters", lines,
        "From each character's last login. /fgui altgoal <name> 40 sets a level goal, /fgui charnote a note.", 600, min(480, 90 + #lines * 22))
end
-- Extra lines for a character's tooltip in /fgui alts: its note and its goal (Alts.lua's ns.AltTip).
function ns.AltTipMore155(c)
    local out = {}
    if type(c) ~= "table" or type(c.key) ~= "string" then return out end
    local note = ns.CharNote155(c.key)
    if note then out[#out + 1] = format(ns:Tr("Note: %s"), note) end
    local goal = ns.AltGoalLine155(c)
    if goal then out[#out + 1] = goal end
    return out
end

------------------------------------------------------------------------------------------
-- (88) Mail about to leave, on any character (Briefing.lua says it at login, with briefMailExpiry on)
------------------------------------------------------------------------------------------
-- chars: inv.chars (each with .letters from the mailbox visits). Returns { { key, n, soonest } }, soonest first.
function ns.MailLeavingSoon155(chars, now, days)
    local out = {}
    now = Num(now) or 0
    local limit = now + (Num(days) or 3) * DAY
    for key, c in pairs(type(chars) == "table" and chars or {}) do
        local n, soonest = 0, nil
        for _, l in ipairs(type(c) == "table" and type(c.letters) == "table" and c.letters or {}) do
            local exp = type(l) == "table" and Num(l.exp)
            if exp and exp > now and exp <= limit then
                n = n + 1
                if not soonest or exp < soonest then soonest = exp end
            end
        end
        if n > 0 then out[#out + 1] = { key = key, n = n, soonest = soonest } end
    end
    table.sort(out, function(a, b) if a.soonest ~= b.soonest then return a.soonest < b.soonest end return a.key < b.key end)
    return out
end
-- The briefing's words for those: "Jaina (2 letters, under a day)".
function ns.MailLeavingText155(list, now)
    local parts = {}
    for _, e in ipairs(type(list) == "table" and list or {}) do
        local d = floor(max(0, e.soonest - now) / DAY)
        local when = d < 1 and ns:Tr("under a day") or format(ns:TrN(d, "%d day", "%d days"), d)
        parts[#parts + 1] = format("%s (%s, %s)", NameOf(e.key), format(ns:TrN(e.n, "%d letter", "%d letters"), e.n), when)
    end
    return table.concat(parts, ", ")
end

------------------------------------------------------------------------------------------
-- (85) Bank space planner: free slots on every character, stacks to join, and items kept on several
------------------------------------------------------------------------------------------
-- chars: inv.chars (bags/bank lists of { link, count }, freeSlots, bagSlots155, bankFree155, bankSlots155);
-- maxStack(id) -> how many one stack holds. Returns rows { key, bagFree, bagTotal, bankFree, bankTotal, bankAt },
-- join { { key, place, id, link, stacks, after, frees } } and spread { { id, link, holders = { { key, n } }, frees } },
-- each the most slots freed first.
function ns.SpacePlan155(chars, maxStack)
    local rows, join, spread, by = {}, {}, {}, {}
    for key, c in pairs(type(chars) == "table" and chars or {}) do
        if type(c) == "table" then
            rows[#rows + 1] = { key = key, bagFree = Num(c.freeSlots), bagTotal = Num(c.bagSlots155), bankFree = Num(c.bankFree155),
                bankTotal = Num(c.bankSlots155), bankAt = Num(c.bankTime) }
            for _, place in ipairs({ "bags", "bank" }) do
                local here = {}
                for _, it in ipairs(type(c[place]) == "table" and c[place] or {}) do
                    local id = type(it) == "table" and ItemID(it[1])
                    if id then
                        local e = here[id]
                        if not e then e = { n = 0, stacks = 0, link = it[1] }; here[id] = e end
                        e.n, e.stacks = e.n + (Num(it[2]) or 1), e.stacks + 1
                    end
                end
                for id, e in pairs(here) do
                    local size = Num(maxStack and maxStack(id))
                    if size and size > 1 then
                        local need = ceil(e.n / size)
                        if e.stacks > need then join[#join + 1] = { key = key, place = place, id = id, link = e.link, stacks = e.stacks, after = need, frees = e.stacks - need } end
                        local s = by[id]
                        if not s then s = { id = id, link = e.link, size = size, n = 0, stacks = 0, holders = {}, at = {} }; by[id] = s end
                        s.n, s.stacks = s.n + e.n, s.stacks + e.stacks
                        local h = s.at[key]
                        if not h then h = { key = key, n = 0 }; s.at[key] = h; s.holders[#s.holders + 1] = h end
                        h.n = h.n + e.n
                    end
                end
            end
        end
    end
    for _, s in pairs(by) do
        if #s.holders >= 2 then
            local frees = s.stacks - ceil(s.n / s.size)
            if frees > 0 then
                table.sort(s.holders, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.key < b.key end)
                spread[#spread + 1] = { id = s.id, link = s.link, holders = s.holders, frees = frees }
            end
        end
    end
    table.sort(rows, function(a, b) return a.key < b.key end)
    local function ByFrees(a, b) if a.frees ~= b.frees then return a.frees > b.frees end return a.id < b.id end
    table.sort(join, ByFrees)
    table.sort(spread, ByFrees)
    return rows, join, spread
end
local function MaxStack(id)
    local ok, _, _, _, _, _, _, _, size = pcall(ns.GetItemInfo, ns, id)
    return ok and Num(size) or nil
end
function ns:ShowSpacePlan155()
    local rows, join, spread = ns.SpacePlan155(Chars(), MaxStack)
    local lines = { { left = ns:Tr("Free slots"), tone = "@accent" } }
    local now = Now()
    for _, r in ipairs(rows) do
        local bags = r.bagFree and (r.bagTotal and format("%d / %d", r.bagFree, r.bagTotal) or tostring(r.bagFree)) or "?"
        local bank = r.bankFree and (r.bankTotal and format("%d / %d", r.bankFree, r.bankTotal) or tostring(r.bankFree)) or ns:Tr("not seen")
        local tip = { NameOf(r.key) }
        if r.bankAt then tip[#tip + 1] = format(ns:Tr("Bank recorded %s"), ns.Ago(now - r.bankAt)) end
        lines[#lines + 1] = { left = NameOf(r.key), right = format(ns:Tr("bags %s   bank %s"), bags, bank), indent = 16, tip = tip }
    end
    if #join > 0 then
        lines[#lines + 1] = { left = "" }
        lines[#lines + 1] = { left = ns:Tr("Stacks to join"), tone = "@accent" }
        for i = 1, min(12, #join) do
            local j = join[i]
            lines[#lines + 1] = { left = format("%s  %s", tostring(j.link), ns:ToneHex("dim") .. format(ns:Tr("%s, %s: %d stacks into %d"), NameOf(j.key), ns:Tr(j.place), j.stacks, j.after) .. "|r"),
                right = format(ns:TrN(j.frees, "frees %d slot", "frees %d slots"), j.frees), link = j.link, indent = 16 }
        end
    end
    if #spread > 0 then
        lines[#lines + 1] = { left = "" }
        lines[#lines + 1] = { left = ns:Tr("Kept on several characters: mail them to one"), tone = "@accent" }
        for i = 1, min(12, #spread) do
            local s = spread[i]
            local who = {}
            for _, h in ipairs(s.holders) do who[#who + 1] = NameOf(h.key) .. " " .. h.n end
            lines[#lines + 1] = { left = format("%s  %s", tostring(s.link), ns:ToneHex("dim") .. table.concat(who, ", ") .. "|r"),
                right = format(ns:TrN(s.frees, "frees %d slot", "frees %d slots"), s.frees), link = s.link, indent = 16 }
        end
    end
    if #join == 0 and #spread == 0 and #rows > 0 then lines[#lines + 1] = { left = ns:Tr("No stacks to join and nothing kept twice."), tone = "dim" } end
    if #rows == 0 then lines = { { left = ns:Tr("Nothing recorded yet: switch on Remember bags & bank, and open each character's bank once."), tone = "dim", wrap = true } } end
    return ns:ShowList("SpacePlan155", "Space in bags and bank", lines, "From each character's last login and bank visit. You do the moving: nothing is moved for you.", 560, min(460, 90 + #lines * 22))
end

------------------------------------------------------------------------------------------
-- (95) A shopping list shared by every character: root.shopList155[id] = how many you want in all.
------------------------------------------------------------------------------------------
-- list: { [id] = want }; count(id) -> mine, { { key, n } } (the others). Rows { id, want, have, short, others }, the
-- ones still short first.
function ns.ShopListRows155(list, count)
    local rows = {}
    for id, rawWant in pairs(type(list) == "table" and list or {}) do
        local want = Num(rawWant)
        if Num(id) and want and want > 0 then
            local mine, others = 0, {}
            if count then mine, others = count(id) end
            local have = Num(mine) or 0
            for _, o in ipairs(type(others) == "table" and others or {}) do have = have + (Num(o.n) or 0) end
            rows[#rows + 1] = { id = id, want = want, have = have, short = max(0, want - have), others = others or {} }
        end
    end
    table.sort(rows, function(a, b)
        if (a.short > 0) ~= (b.short > 0) then return a.short > 0 end
        return a.id < b.id
    end)
    return rows
end
local function CountAll(id)
    local mine = 0
    if C_Item and C_Item.GetItemCount then local ok, n = pcall(C_Item.GetItemCount, id, true); mine = ok and Num(n) or 0 end
    local others = {}
    if ns.ItemOwners then
        local ok, owners, me = pcall(ns.ItemOwners, ns, "item:" .. tostring(id))
        for key, o in pairs((ok and type(owners) == "table") and owners or {}) do
            if key ~= me and type(o) == "table" and not tostring(key):find("^guild:") then
                local n = (Num(o.bags) or 0) + (Num(o.bank) or 0) + (Num(o.mail) or 0)
                if n > 0 then others[#others + 1] = { key = key, n = n } end
            end
        end
    end
    table.sort(others, function(a, b) return a.n > b.n end)
    return mine, others
end
function ns:ShowShopList155()
    local lines = {}
    for _, r in ipairs(ns.ShopListRows155(Store("shopList155"), CountAll)) do
        local where = {}
        for _, o in ipairs(r.others) do where[#where + 1] = NameOf(o.key) .. " " .. o.n end
        local right = r.short > 0 and (ns:SignalHex("bad") .. format(ns:Tr("%d short"), r.short) .. "|r") or (ns:SignalHex("good") .. ns:Tr("enough") .. "|r")
        local okL, _, link = pcall(ns.GetItemInfo, ns, r.id)
        lines[#lines + 1] = { left = format("%d / %d  %s", min(r.have, r.want), r.want, ItemName(r.id)), right = right, link = okL and Str(link) or nil }
        if #where > 0 then lines[#lines + 1] = { left = format(ns:Tr("On other characters: %s"), table.concat(where, ", ")), indent = 16, tone = "dim" } end
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("Nothing on the list: /fgui shop add, shift-click the item, then how many."), tone = "dim", wrap = true } end
    return ns:ShowList("ShopList155", "Shopping list", lines, "Counted over every character's bags, bank and mail. A vendor who sells one is named when you visit; nothing is bought for you.", 500, min(420, 90 + #lines * 22))
end
-- "add [item] 20", "remove [item]", "clear", "list". Returns what it did.
function ns:ShopListCommand155(text)
    text = ns.Trim(text or "")
    local word, rest = text:match("^(%S+)%s*(.*)$")
    word = (word or ""):lower()
    local list = Store("shopList155")
    if word == "clear" then for k in pairs(list) do list[k] = nil end; ns:Print("Shopping list cleared."); return "clear" end
    if word == "add" or word == "remove" then
        local id = ns:ItemIDOf(rest)
        if not id then ns:Print("Shift-click an item in: /fgui shop add [item] 20, or /fgui shop remove [item]."); return nil end
        if word == "remove" then list[id] = nil; ns:Print("%s is off the shopping list.", ItemName(id)); return "remove" end
        local after = rest:gsub("|c%x%x%x%x%x%x%x%x|Hitem:.-|h.-|h|r", ""):gsub("|Hitem:.-|h.-|h", ""):gsub("item:[%d:]+", "")
        local n = tonumber(after:match("(%d+)%s*$")) or 1
        list[id] = max(1, min(10000, floor(n)))
        ns:Print("Shopping list: %d of %s.", list[id], ItemName(id))
        return "add"
    end
    ns:ShowShopList155()
    return "list"
end
-- What this merchant sells from the list that is still short: { { id, short } } (ids from the merchant's list).
function ns.ShopListAtMerchant155(ids, rows)
    local short, out = {}, {}
    for _, r in ipairs(type(rows) == "table" and rows or {}) do if r.short > 0 then short[r.id] = r.short end end
    local seen = {}
    for _, id in ipairs(type(ids) == "table" and ids or {}) do
        if short[id] and not seen[id] then seen[id] = true; out[#out + 1] = { id = id, short = short[id] } end
    end
    return out
end
do                                                      -- ProfTrade15.lua's /fgui shop guide stays: the other words go to the list
    local prevShop = ns.ShowShopping
    function ns:ShowShopping(text)
        local word = (ns.Trim(text or ""):match("^(%S+)") or ""):lower()
        if word == "add" or word == "remove" or word == "clear" or word == "list" then return ns:ShopListCommand155(text) end
        return prevShop(self, text)
    end
end

------------------------------------------------------------------------------------------
-- (87, 86) Mail history and the usual receiver (mailHistory). Your letters only: what you sent (as the game takes
-- it) and what you took out of the mailbox. root.mailLog155 = { { t, dir = "sent"|"got", who, char, items, money } }.
------------------------------------------------------------------------------------------
local LOG_KEEP = 300
function ns.MailLogAdd155(log, e)
    if type(log) ~= "table" or type(e) ~= "table" or not Str(e.who) then return false end
    local last = log[#log]
    -- more taken from the same letter a moment later: the same entry
    if e.dir == "got" and type(last) == "table" and last.dir == "got" and last.who == e.who and last.char == e.char and last.index == e.index
        and Num(e.t) and Num(last.t) and e.t >= last.t and e.t - last.t <= 60
        and type(last.items) == "table" and type(e.items) == "table" and Num(last.money or 0) and Num(e.money or 0) then
        for _, it in ipairs(e.items or {}) do if #last.items < 16 then last.items[#last.items + 1] = it end end
        last.money = (last.money or 0) + (e.money or 0)
        return true
    end
    if type(e.items) ~= "table" then return false end
    if e.money ~= nil and not Num(e.money) then return false end
    log[#log + 1] = e
    while #log > LOG_KEEP do table.remove(log, 1) end
    return true
end
-- Who you usually mail this item to (at least twice), not counting yourself: the name as you last typed it.
function ns.MailUsualTo155(log, id, me)
    local count, spelled = {}, {}
    me = type(me) == "string" and me:lower() or nil
    for _, e in ipairs(type(log) == "table" and log or {}) do
        if type(e) == "table" and e.dir == "sent" and Str(e.who) then
            local who = e.who:lower():gsub("%-.*$", "")
            if who ~= me then
                for _, it in ipairs(type(e.items) == "table" and e.items or {}) do
                    if type(it) == "table" and ItemID(it[1]) == id then
                        count[who] = (count[who] or 0) + 1
                        spelled[who] = e.who
                        break
                    end
                end
            end
        end
    end
    local best, n = nil, 1
    for who, c in pairs(count) do if c > n or (c == n and best and who < best) then best, n = who, c end end
    return best and spelled[best] or nil, best and n or 0
end
-- The history's lines, newest first; `word` keeps those whose name or items hold it.
function ns.MailLogLines155(log, word)
    local lines = {}
    word = Str(word) and word:lower() or nil
    for i = #(type(log) == "table" and log or {}), 1, -1 do
        local e = log[i]
        if type(e) == "table" and Str(e.who) then
            local parts = {}
            for _, it in ipairs(type(e.items) == "table" and e.items or {}) do
                if type(it) == "table" and Str(it[1]) then parts[#parts + 1] = ((Num(it[2]) or 1) > 1 and (it[2] .. " x ") or "") .. it[1] end
            end
            if (Num(e.money) or 0) > 0 then parts[#parts + 1] = ns:Coins(e.money) end
            local what = #parts > 0 and table.concat(parts, ", ") or ns:Tr("a letter")
            local hay = (e.who .. " " .. what .. " " .. tostring(e.char or "")):lower()
            if not word or hay:find(word, 1, true) then
                local okD, day = pcall(date, "%m-%d %H:%M", Num(e.t) or 0)
                local head = e.dir == "sent" and format(ns:Tr("To %s"), e.who) or format(ns:Tr("From %s"), e.who)
                lines[#lines + 1] = { left = head .. ": " .. what, right = (okD and day or "") .. (e.char and ("  " .. NameOf(e.char)) or ""),
                    tone = e.dir == "sent" and nil or "dim", tip = { head, what, NameOf(e.char) } }
                if #lines >= 200 then break end
            end
        end
    end
    return lines
end
function ns:ShowMailHistory155(word)
    word = ns.Trim(word or "")
    local lines = ns.MailLogLines155(Store("mailLog155"), word ~= "" and word or nil)
    if #lines == 0 then
        lines[1] = { left = ns.db and ns.db.mailHistory and ns:Tr("Nothing recorded yet: letters are noted as you send and take them.")
            or ns:Tr("Mail history is switched off: see Bags and items › Mail."), tone = "dim", wrap = true }
    end
    return ns:ShowList("MailHistory155", "Mail history", lines, "Your own letters, newest first (the last 300). /fgui mailhistory <word> finds a name or an item.", 600, 420)
end
do
    local pending                                       -- a letter on its way: kept once the game says it went
    local function Attachments(get, link, maxN)
        local items = {}
        for i = 1, maxN do
            local okL, l = pcall(link, i)
            local count
            if type(get) == "function" then
                local ok, _, _, _, n = pcall(get, i)                -- (name, item id, icon, count)
                if ok then count = Num(n) end
            end
            if okL and Str(l) then items[#items + 1] = { l, count or 1 } end
        end
        return items
    end
    local function OnSend(recipient)
        if not (ns.db and ns.db.mailHistory) or not Str(recipient) then return end
        local items = {}
        if type(GetSendMailItemLink) == "function" then
            items = Attachments(GetSendMailItem, GetSendMailItemLink, tonumber(ATTACHMENTS_MAX_SEND) or 12)
        end
        local okM, money = pcall(GetSendMailMoney)
        pending = { t = Now(), dir = "sent", who = ns.Trim(recipient):sub(1, 40), char = ns:CharKey(), items = items, money = okM and Num(money) or 0 }
    end
    local function Header(index)
        local ok, _, _, sender = pcall(GetInboxHeaderInfo, index)
        return ok and Str(sender) or nil
    end
    local function Taken(index, attach, takeMoney)
        if not (ns.db and ns.db.mailHistory) or not Num(index) or type(GetInboxHeaderInfo) ~= "function" then return end
        local who = Header(index)
        if not who then return end
        local items, money = {}, 0
        local function One(a)
            local okL, l = pcall(GetInboxItemLink, index, a)
            local okI, _, _, _, count = pcall(GetInboxItem, index, a)
            if okL and Str(l) then items[#items + 1] = { l, (okI and Num(count)) or 1 } end
        end
        if attach then One(attach) elseif attach == false then
            for a = 1, tonumber(ATTACHMENTS_MAX_RECEIVE) or 16 do One(a) end
        end
        if takeMoney then local ok, _, _, _, _, m = pcall(GetInboxHeaderInfo, index); money = ok and Num(m) or 0 end
        if #items == 0 and money == 0 then return end
        ns.MailLogAdd155(Store("mailLog155"), { t = Now(), dir = "got", who = who, char = ns:CharKey(), items = items, money = money, index = index })
    end
    if ns.SecureHook then                               -- (after the game's own call: nothing is changed, only noted)
        if type(SendMail) == "function" then ns:SecureHook("Mail history", nil, "SendMail", function(recipient) pcall(OnSend, recipient) end) end
        if type(TakeInboxItem) == "function" then ns:SecureHook("Mail history", nil, "TakeInboxItem", function(index, attach) pcall(Taken, index, attach, false) end) end
        if type(TakeInboxMoney) == "function" then ns:SecureHook("Mail history", nil, "TakeInboxMoney", function(index) pcall(Taken, index, nil, true) end) end
        if type(AutoLootMailItem) == "function" then ns:SecureHook("Mail history", nil, "AutoLootMailItem", function(index) pcall(Taken, index, false, true) end) end
    end
    -- (86) The usual receiver: a small button beside the send window fills in the name, when it is empty.
    local hint
    local function NameBox() return _G.SendMailNameEditBox end
    local function UpdateHint()
        if hint then hint:Hide() end
        if not (ns.db and ns.db.mailHistory) or InCombatLockdown() then return end
        local frame, box = _G.SendMailFrame, NameBox()
        if type(frame) ~= "table" or type(box) ~= "table" or not ns.Yes(frame:IsShown()) then return end
        local okT, typed = pcall(box.GetText, box)
        if not okT or Secret(typed) or (type(typed) == "string" and ns.Trim(typed) ~= "") then return end
        local id
        if type(GetSendMailItemLink) == "function" then
            for i = 1, tonumber(ATTACHMENTS_MAX_SEND) or 12 do
                local ok, l = pcall(GetSendMailItemLink, i)
                id = ok and ItemID(l) or nil
                if id then break end
            end
        end
        if not id then return end
        local me = UnitName and UnitName("player")
        local who = ns.MailUsualTo155(Store("mailLog155"), id, Str(me))
        if not who then return end
        if not hint then
            hint = ns:CreateButton(frame, "", 150, 22, function(self)
                local b = NameBox()
                if self.who and type(b) == "table" and not InCombatLockdown() then pcall(b.SetText, b, self.who) end
                self:Hide()
            end)
            hint.ignoreInLayout = true                          -- (ours, on the game's window: never part of its layout)
            hint:SetPoint("TOPLEFT", frame, "TOPRIGHT", 6, -70)
            ns:ButtonTip(hint, function() return ns:Tr("The one you usually mail this item to. Click to fill in the name; you still press Send.") end)
        end
        hint.who = who
        if hint.text then hint.text:SetText(format(ns:Tr("To %s?"), who)) end
        hint:Show()
    end
    ns.MailHintUpdate155 = UpdateHint
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "MAIL_SEND_SUCCESS", "MAIL_FAILED", "MAIL_SEND_INFO_UPDATE", "MAIL_SHOW", "MAIL_CLOSED" }) do pcall(ev.RegisterEvent, ev, e) end
    local hooked = false
    ev:SetScript("OnEvent", ns:Guard("Mail history", function(_, event)
        if event == "MAIL_SEND_SUCCESS" then
            if pending then ns.MailLogAdd155(Store("mailLog155"), pending); pending = nil end
        elseif event == "MAIL_FAILED" then pending = nil
        elseif event == "MAIL_CLOSED" then if hint then hint:Hide() end
        else
            local box = NameBox()
            if not hooked and type(box) == "table" and ns.HookScriptOn then
                hooked = ns:HookScriptOn("Mail history", box, "OnTextChanged", function() pcall(UpdateHint) end)
            end
            ns:After(0.1, function() pcall(UpdateHint) end)
        end
    end))
end

------------------------------------------------------------------------------------------
-- (90) Gear set checker: which pieces of a set are missing, and where they are (Sets.lua's tooltip and WearSet).
------------------------------------------------------------------------------------------
-- ids: { [slot] = itemID } (the game's GetItemIDs; 0 or -1 for a slot the set leaves alone); have(id) -> true when
-- in your bags or worn; where(id) -> words or nil. Returns { { slot, id, where } }.
function ns.SetMissing155(ids, have, where)
    local out = {}
    local slots = {}
    for slot in pairs(type(ids) == "table" and ids or {}) do if type(slot) == "number" then slots[#slots + 1] = slot end end
    table.sort(slots)
    for _, slot in ipairs(slots) do
        local id = Num(ids[slot])
        if id and id > 0 and not (have and have(id)) then out[#out + 1] = { slot = slot, id = id, where = where and where(id) or nil } end
    end
    return out
end
local function SetHave(id)
    if not (C_Item and C_Item.GetItemCount) then return true end
    local ok, n = pcall(C_Item.GetItemCount, id, false)
    if not ok or not Num(n) then return true end                -- (unreadable: not called missing)
    return n > 0
end
local function SetWhere(id)
    if not ns.ItemOwners then return nil end
    local ok, owners, me = pcall(ns.ItemOwners, ns, "item:" .. tostring(id))
    if not ok or type(owners) ~= "table" then return nil end
    local o = me and owners[me]
    if type(o) == "table" and (Num(o.bank) or 0) > 0 then return ns:Tr("in your bank") end
    if type(o) == "table" and (Num(o.mail) or 0) > 0 then return ns:Tr("in your mail") end
    for key, other in pairs(owners) do
        if key ~= me and type(other) == "table" and not tostring(key):find("^guild:") then return format(ns:Tr("on %s"), NameOf(key)) end
    end
    return nil
end
function ns.SetMissingNow155(set)
    local E = C_EquipmentSet
    if type(set) ~= "table" or set.id == nil or type(E) ~= "table" or type(E.GetItemIDs) ~= "function" then return {} end
    local ok, ids = pcall(E.GetItemIDs, set.id)
    if not ok or type(ids) ~= "table" then return {} end
    return ns.SetMissing155(ids, SetHave, SetWhere)
end
function ns.SetMissingLines155(missing)
    local lines = {}
    for _, m in ipairs(type(missing) == "table" and missing or {}) do
        lines[#lines + 1] = "  " .. ItemName(m.id) .. "  " .. ns:ToneHex("dim") .. "(" .. (m.where or ns:Tr("not found")) .. ")|r"
    end
    return lines
end

------------------------------------------------------------------------------------------
-- (93) Time by activity: Gold by activity (EconomyActivity.lua) keeps each character's time questing, farming,
-- gathering, crafting and in dungeons; /fgui recap played shows it beside the weeks.
------------------------------------------------------------------------------------------
-- store: root.goldActivity[key]; week: its week number. Returns { { act, secs } }, the most first.
function ns.PlayedByActivity155(store, week)
    local out = {}
    local w = type(store) == "table" and store[week]
    for _, act in ipairs(ns.ACTIVITIES or {}) do
        local a = type(w) == "table" and w[act]
        local s = type(a) == "table" and Num(a.secs)
        if s and s >= 60 then out[#out + 1] = { act = act, secs = s } end
    end
    table.sort(out, function(a, b) if a.secs ~= b.secs then return a.secs > b.secs end return a.act < b.act end)
    return out
end
function ns.PlayedActivityText155(list)
    local parts = {}
    for _, e in ipairs(type(list) == "table" and list or {}) do
        parts[#parts + 1] = ns:Tr(ns.ACTIVITY_NAMES and ns.ACTIVITY_NAMES[e.act] or e.act) .. " " .. Span(e.secs)
    end
    return table.concat(parts, ", ")
end
-- The tooltip line for one character this week, or nil with nothing recorded.
function ns.PlayedActivityTip155(key)
    local root = Root()
    local store = root and type(root.goldActivity) == "table" and root.goldActivity[key]
    if type(store) ~= "table" or not ns.WeekNumber then return nil end
    local text = ns.PlayedActivityText155(ns.PlayedByActivity155(store, ns.WeekNumber()))
    return text ~= "" and (ns:Tr("This week by activity:") .. " " .. text) or nil
end

------------------------------------------------------------------------------------------
-- (97) Quest items to clear after a turn-in (questCleanAfter): one line naming the quest items no quest needs now.
------------------------------------------------------------------------------------------
-- leftovers: ns:QuestLeftovers15(); told: { [link] = true } already said this session. Returns the new links.
function ns.QuestCleanNew155(leftovers, told)
    local out = {}
    for _, q in ipairs(type(leftovers) == "table" and leftovers or {}) do
        local link = type(q) == "table" and Str(q.link)
        if link and not (told and told[link]) then
            out[#out + 1] = link
            if told then told[link] = true end
        end
    end
    return out
end
do
    local told = {}
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "QUEST_TURNED_IN")
    local due = false
    ev:SetScript("OnEvent", ns:Guard("Quest clean-up", function()
        if not (ns.db and ns.db.questCleanAfter) or due or not ns.QuestLeftovers15 then return end
        due = true
        ns:After(2, function()
            due = false
            if InCombatLockdown() then return end
            local ok, list = pcall(ns.QuestLeftovers15, ns)
            local new = ns.QuestCleanNew155(ok and list or {}, told)
            if #new > 0 then ns:Print("Quest items no quest needs now: %s. /fgui questclean lists them; you sell or destroy them.", table.concat(new, ", ")) end
        end)
    end))
end

------------------------------------------------------------------------------------------
-- (98) What bound gear is worth: at a vendor, and disenchanted (at your prices), for the top of /fgui clutter.
------------------------------------------------------------------------------------------
-- rows: { { vendor (each), count, de (or nil) } }. Returns { n, vendor, de, deKnown, deBetter }.
function ns.SoulboundSummary155(rows)
    local s = { n = 0, vendor = 0, de = 0, deKnown = 0, deBetter = 0 }
    for _, r in ipairs(type(rows) == "table" and rows or {}) do
        if type(r) == "table" then
            local n = Num(r.count) or 1
            s.n = s.n + n
            local v = (Num(r.vendor) or 0) * n
            s.vendor = s.vendor + v
            if Num(r.de) then
                s.de, s.deKnown = s.de + r.de * n, s.deKnown + n
                if r.de * n > v then s.deBetter = s.deBetter + n end
            end
        end
    end
    return s
end
function ns:SoulboundRows155()
    local rows = {}
    local C = C_Container
    if not (C and C.GetContainerNumSlots and C.GetContainerItemInfo) then return rows end
    local bags = {}
    for _, b in ipairs(ns.BagList or { 0, 1, 2, 3, 4 }) do bags[#bags + 1] = b end
    local bank = _G.BankFrame
    if type(bank) == "table" and bank.IsShown and ns.Yes(bank:IsShown()) and ns.BankBagList then for _, b in ipairs(ns.BankBagList()) do bags[#bags + 1] = b end end
    for _, bag in ipairs(bags) do
        local okN, n = pcall(C.GetContainerNumSlots, bag)
        for slot = 1, (okN and Num(n)) or 0 do
            local ok, info = pcall(C.GetContainerItemInfo, bag, slot)
            if ok and type(info) == "table" and ns.Is(info.isBound, true) and Num(info.itemID) then
                local okI, _, _, quality, ilvl, _, _, _, _, _, _, vendor, classID = pcall(ns.GetItemInfo, ns, info.itemID)
                if okI and (classID == 2 or classID == 4) then
                    local de = ns.DisenchantValue and ns.GoldItemValue and ns.DisenchantValue(quality, ilvl, classID, function(id) return (ns.GoldItemValue(id)) end) or nil
                    rows[#rows + 1] = { vendor = Num(vendor) or 0, count = Num(info.stackCount) or 1, de = de }
                end
            end
        end
    end
    return rows
end
function ns:SoulboundSummaryLines155()
    local s = ns.SoulboundSummary155(ns:SoulboundRows155())
    if s.n == 0 then return {} end
    local lines = { { left = format(ns:TrN(s.n, "%d piece of bound gear", "%d pieces of bound gear"), s.n), right = format(ns:Tr("vendor %s"), ns:Coins(s.vendor)), tone = "@accent" } }
    if s.deKnown > 0 then
        lines[#lines + 1] = { left = format(ns:Tr("Disenchanted, about %s (%d priced)"), ns:Coins(s.de), s.deKnown), indent = 16,
            right = s.deBetter > 0 and format(ns:TrN(s.deBetter, "%d worth more disenchanted", "%d worth more disenchanted"), s.deBetter) or nil }
    end
    lines[#lines + 1] = { left = "" }
    return lines
end

------------------------------------------------------------------------------------------
-- (100) The week of every character, for the gold window (/fgui gold): levels, gold and time played, from the
-- weekly recap's records (Recap.lua). Click: the whole recap.
------------------------------------------------------------------------------------------
-- week: root.weeks[k]; names: { [key] = { name } }. Returns lines (a heading, then one a character, most played first).
function ns.GoldWeekLines155(week, names)
    local lines = {}
    local chars = type(week) == "table" and type(week.chars) == "table" and week.chars or {}
    local keys = {}
    for k, e in pairs(chars) do if type(e) == "table" and ((Num(e.played) or 0) >= 60 or (Num(e.goldEnd) or 0) ~= (Num(e.goldStart) or 0)) then keys[#keys + 1] = k end end
    if #keys == 0 then return lines end
    table.sort(keys, function(a, b)
        local pa, pb = Num(chars[a].played) or 0, Num(chars[b].played) or 0
        if pa ~= pb then return pa > pb end
        return tostring(a) < tostring(b)
    end)
    local open = function() if ns.ShowRecap then ns:ShowRecap("this") end end
    lines[#lines + 1] = { left = ns:Tr("This week, every character"), tone = "@accent", click = open, action = true }
    for _, k in ipairs(keys) do
        local e = chars[k]
        local gold = (Num(e.goldEnd) or 0) - (Num(e.goldStart) or 0)
        local parts = {}
        local a, b = Num(e.levelStart), Num(e.levelEnd)
        if a and b then parts[#parts + 1] = (b > a) and format(ns:Tr("levels %d to %d"), a, b) or format(ns:Tr("Level %d"), b) end
        parts[#parts + 1] = Span(e.played)
        local signed = gold == 0 and ns:Coins(0) or ((gold > 0 and (ns:SignalHex("good") .. "+") or (ns:SignalHex("bad") .. "-")) .. ns:Coins(math.abs(gold)) .. "|r")
        local who = type(names) == "table" and type(names[k]) == "table" and names[k].name or NameOf(k)
        lines[#lines + 1] = { left = tostring(who) .. "  " .. ns:ToneHex("dim") .. table.concat(parts, ", ") .. "|r", right = signed, indent = 16, click = open }
    end
    return lines
end
function ns:GoldWeekLinesNow155()
    local root = Root()
    if not (root and type(root.weeks) == "table" and ns.RecapPrune) then return {} end
    local keys = ns.RecapPrune(root.weeks)
    local names = {}
    for key, c in pairs(type(root.alts) == "table" and root.alts or {}) do if type(c) == "table" then names[key] = { name = c.name } end end
    return keys[1] and ns.GoldWeekLines155(root.weeks[keys[1]], names) or {}
end

------------------------------------------------------------------------------------------
-- (82) Bag layout presets (bagLayout15): "sections" (your rules and the ready-made sections, then by kind, as
-- before), "type" (by kind only; your own Alt-click categories still win) or "age" (by when it came into your bags,
-- or its count last changed: Today, This week, This month, Older; from the item ages Belongings15.lua keeps).
------------------------------------------------------------------------------------------
ns.BAG_AGE_ORDER155 = { "Today", "This week", "This month", "Older" }
-- The age section of an item: info = the game's container info; ages = { [id] = { at } }. nil: leave it to the
-- usual sections (junk, or no ages recorded at all).
function ns.BagAgeSection155(info, ages, now)
    if type(info) ~= "table" or type(ages) ~= "table" or next(ages) == nil then return nil end
    if info.quality == 0 then return nil end
    local id = Num(info.itemID) or ItemID(info.hyperlink)
    local a = id and ages[id]
    local at = type(a) == "table" and Num(a.at)
    if not at then return "Today" end                   -- (not dated yet: it came in since the last look)
    local days = (Num(now) or 0) - at
    if days < DAY then return "Today" end
    if days < 7 * DAY then return "This week" end
    if days < 30 * DAY then return "This month" end
    return "Older"
end
function ns.BagAgeSectionNow155(info)
    local me = ns.Belong15Mine and ns.Belong15Mine()
    return ns.BagAgeSection155(info, type(me) == "table" and me.ageBags or nil, Now())
end
-- The order of the sections for a layout: with "age", the age sections first, in time order.
function ns.BagLayoutOrder155(order, layout)
    if layout ~= "age" then return order end
    local out, seen = {}, {}
    for _, k in ipairs(ns.BAG_AGE_ORDER155) do out[#out + 1] = k; seen[k] = true end
    for _, k in ipairs(type(order) == "table" and order or {}) do if not seen[k] then out[#out + 1] = k end end
    return out
end

------------------------------------------------------------------------------------------
-- Recording: free and total slots in the bags and the bank (85), with Storage on; and what a merchant sells
-- from the shopping list (95).
------------------------------------------------------------------------------------------
-- bags: { bag ids }; numSlots(bag), numFree(bag) -> numbers. Returns free, total.
function ns.SlotCount155(bags, numSlots, numFree)
    local free, total = 0, 0
    for _, bag in ipairs(type(bags) == "table" and bags or {}) do
        local okN, n = pcall(numSlots, bag)
        local okF, f = pcall(numFree, bag)
        n, f = okN and Num(n), okF and Num(f)
        if n and n > 0 then total, free = total + n, free + (f or 0) end
    end
    return free, total
end
do
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "BAG_UPDATE_DELAYED", "BANKFRAME_OPENED", "PLAYERBANKSLOTS_CHANGED", "PLAYER_ENTERING_WORLD", "MERCHANT_SHOW" }) do pcall(ev.RegisterEvent, ev, e) end
    local due = {}
    local function Soon(what, delay, fn)
        if due[what] then return end
        due[what] = true
        ns:After(delay, function() due[what] = nil; pcall(fn) end)
    end
    local function Slots()
        local C = C_Container
        local me = ns.Belong15Mine and ns.Belong15Mine()
        if not (me and C and C.GetContainerNumSlots and C.GetContainerNumFreeSlots) then return end
        local _, total = ns.SlotCount155(ns.BagList or { 0, 1, 2, 3, 4 }, C.GetContainerNumSlots, C.GetContainerNumFreeSlots)
        if total > 0 then me.bagSlots155 = total end
        local bank = _G.BankFrame
        if type(bank) == "table" and bank.IsShown and ns.Yes(bank:IsShown()) and ns.BankBagList then
            local free, all = ns.SlotCount155(ns.BankBagList(), C.GetContainerNumSlots, C.GetContainerNumFreeSlots)
            me.bankFree155, me.bankSlots155 = free, all
        end
    end
    local function Merchant()
        local list = Store("shopList155")
        if next(list) == nil or type(GetMerchantNumItems) ~= "function" or type(GetMerchantItemID) ~= "function" then return end
        local ids = {}
        local ok, n = pcall(GetMerchantNumItems)
        for i = 1, (ok and Num(n)) or 0 do
            local okI, id = pcall(GetMerchantItemID, i)
            if okI and Num(id) then ids[#ids + 1] = id end
        end
        for _, e in ipairs(ns.ShopListAtMerchant155(ids, ns.ShopListRows155(list, CountAll))) do
            ns:Print("This merchant sells %s from your shopping list (%d still to get).", ItemName(e.id), e.short)
        end
    end
    ev:SetScript("OnEvent", ns:Guard("Bags and alts", function(_, event)
        if event == "MERCHANT_SHOW" then Soon("merchant", 0.5, Merchant)
        elseif ns.db and ns.db.storage then Soon("slots", 2, Slots) end
    end))
end
