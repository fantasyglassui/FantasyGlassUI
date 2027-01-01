local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (15.5) Gold, professions and the auction house (section D), the lists in the gold folder. What they read is
-- recorded in the main add-on (GoldRecorders.lua, ProfTrade15.lua, ProfLevelRecords.lua, Alts.lua, More.lua).
--   /fgui profdash       every profession on every character, with recipes, what to learn and crafts ready (61)
--   /fgui skillcolors    where each recipe you know turns yellow, green and grey (62)
--   /fgui matsource <item>  where a material dropped, was gathered or fished, and who sells it (64)
--   /fgui posttime       the hours your posts sold fastest, from your own posts and sales (67)
--   /fgui gatherruns     each gathering run: nodes, items, value and value an hour (74)
--   /fgui bankalt [name] what to mail to your bank character, and what to keep (75)
--   /fgui profquests     quests that ask for one of your professions, from Questie (79)
-- Nothing here buys, sells, posts, mails or crafts: each list is advice, and every click in the game is yours.
------------------------------------------------------------------------------------------
local floor, max, huge = math.floor, math.max, math.huge
local format = string.format

local function Num(v)
    if Secret(v) or type(v) ~= "number" or v ~= v or v == huge or v == -huge then return nil end
    return v
end
local function Str(v)
    if Secret(v) or type(v) ~= "string" or v == "" then return nil end
    return v
end
local function Ask(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b, c, d, e, f, g = pcall(fn, ...)
    if not ok or Secret(a) then return nil end
    return a, b, c, d, e, f, g
end
local function Root() return type(ns.root) == "table" and ns.root or nil end
local function Short(key) return type(key) == "string" and (key:match("^(.-) %- ") or key) or "?" end
local function ItemName(id)
    local ok, name = pcall(ns.GetItemInfo, ns, id)
    return (ok and Str(name)) or format(ns:Tr("item %d"), tonumber(id) or 0)
end
local function ZoneName(map)
    local info = Num(map) and Ask(C_Map and C_Map.GetMapInfo, map)
    return type(info) == "table" and Str(info.name) or format(ns:Tr("map %d"), tonumber(map) or 0)
end
local function Go(title, text, at)
    if type(at) ~= "table" or not Num(at.map) or not ns.GoldGo then return end
    ns.GoldGo({ title = title, steps = { { text = text, map = at.map, x = Num(at.x), y = Num(at.y) } } })
end
local function Worth(id) return ns.GoldItemValue and Num((ns.GoldItemValue(id))) or 0 end
local function Sorted(t, less) table.sort(t, less); return t end

------------------------------------------------------------------------------------------
-- Profession dashboard (61)
------------------------------------------------------------------------------------------
-- alts = ns.root.alts, crafts = ns.root.crafts (recipes noted per character and profession), cds = ns.root.profCD,
-- now = time(), me = this character, learnable(char, prof, skill, level) -> how many to learn now (or nil).
-- Returns { { key, level, current, profs = { { name, skill, max, recipes, learn, capped } }, ready = { names },
-- next = { name, left } } }, this character first, then by name.
function ns.ProfDashRows(alts, crafts, cds, now, me, learnable)
    alts, crafts, cds = type(alts) == "table" and alts or {}, type(crafts) == "table" and crafts or {}, type(cds) == "table" and cds or {}
    now = Num(now) or 0
    local keys, seen = {}, {}
    for _, t in ipairs({ alts, crafts, cds }) do
        for k in pairs(t) do if type(k) == "string" and not seen[k] then seen[k] = true; keys[#keys + 1] = k end end
    end
    local out = {}
    for _, key in ipairs(keys) do
        local a = type(alts[key]) == "table" and alts[key] or {}
        local c = type(crafts[key]) == "table" and crafts[key] or {}
        local row = { key = key, level = Num(a.level), current = key == me, profs = {}, ready = {} }
        local named = {}
        for _, p in ipairs(type(a.professions) == "table" and a.professions or {}) do
            local name = type(p) == "table" and Str(p.name)
            if name and not named[name] then
                named[name] = true
                row.profs[#row.profs + 1] = { name = name, skill = Num(p.skill), max = Num(p.max) }
            end
        end
        for name in pairs(c) do
            if Str(name) and not named[name] then named[name] = true; row.profs[#row.profs + 1] = { name = name } end
        end
        for _, p in ipairs(row.profs) do
            local n = 0
            for _ in pairs(type(c[p.name]) == "table" and c[p.name] or {}) do n = n + 1 end
            p.recipes = n
            p.capped = p.skill and p.max and p.max > 0 and p.skill >= p.max and p.max < 300 or nil
            if learnable and p.skill then p.learn = learnable(key, p.name, p.skill, row.level or 1) end
        end
        Sorted(row.profs, function(x, y) return x.name < y.name end)
        for _, s in pairs(type(cds[key]) == "table" and cds[key] or {}) do
            local at = type(s) == "table" and Num(s.readyAt)
            if at then
                local name = Str(s.name) or "?"
                if at <= now then row.ready[#row.ready + 1] = name
                elseif not row.next or at - now < row.next.left then row.next = { name = name, left = at - now } end
            end
        end
        table.sort(row.ready)
        if #row.profs > 0 or #row.ready > 0 or row.next then out[#out + 1] = row end
    end
    return Sorted(out, function(x, y)
        if x.current ~= y.current then return x.current end
        return x.key < y.key
    end)
end
-- The recipe names a character knows in a profession, lower case.
local function KnownNames(char, prof)
    local crafts = Root() and Root().crafts
    local list = type(crafts) == "table" and type(crafts[char]) == "table" and crafts[char][prof]
    local out = {}
    for _, r in pairs(type(list) == "table" and list or {}) do if type(r) == "table" and Str(r.n) then out[r.n:lower()] = true end end
    return out
end
function ns:ShowProfDash()
    if ns.RecordCharacter then pcall(ns.RecordCharacter, ns) end
    local root = Root() or {}
    local rows = ns.ProfDashRows(root.alts, root.crafts, root.profCD, time(), ns:CharKey(), function(char, prof, skill, level)
        if not ns.RecipeLearnable then return nil end
        local now = ns.RecipeLearnable(root.profTrainers, prof, skill, level, KnownNames(char, prof), char)
        return #now
    end)
    local lines = {}
    for _, r in ipairs(rows) do
        if #lines > 0 then lines[#lines + 1] = { left = "" } end
        lines[#lines + 1] = { left = Short(r.key) .. (r.current and "  *" or ""), right = r.level and format(ns:Tr("level %d"), r.level) or "", tone = "@accent" }
        for _, p in ipairs(r.profs) do
            local left = "    " .. p.name
            if p.skill then left = left .. format("  %d/%d", p.skill, p.max or p.skill) end
            if p.capped then left = left .. "  " .. ns:SignalHex("bad") .. ns:Tr("at its cap: train") .. "|r" end
            local right = format(ns:TrN(p.recipes, "%d recipe", "%d recipes"), p.recipes)
            if p.learn and p.learn > 0 then right = right .. "  " .. ns:SignalHex("good") .. format(ns:Tr("%d to learn now"), p.learn) .. "|r" end
            lines[#lines + 1] = { left = left, right = right }
        end
        if #r.ready > 0 then
            lines[#lines + 1] = { left = "    " .. ns:SignalHex("good") .. ns:Tr("Ready to craft") .. "|r: " .. table.concat(r.ready, ", "), wrap = true }
        elseif r.next then
            lines[#lines + 1] = { left = "    " .. ns:ToneHex("dim") .. format(ns:Tr("Next craft ready: %s in %s"), r.next.name, ns.TimeLeft(r.next.left)) .. "|r" }
        end
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("No professions noted yet: log in on each character and open each profession's window once."), tone = "dim", wrap = true } end
    return ns:ShowList("ProfDash155", "Professions on every character", lines,
        "From each character's last login and profession windows. /fgui recipes, /fgui skillcolors and /fgui profcd say more.", 500, 460)
end

------------------------------------------------------------------------------------------
-- Skill-up colours (62)
------------------------------------------------------------------------------------------
ns.SKILL_COLOUR_HEX = { [0] = "|cffff8040", [1] = "|cffffff00", [2] = "|cff40bf40", [3] = "|cff808080" }
ns.SKILL_COLOUR_NAME = { [0] = "orange", [1] = "yellow", [2] = "green", [3] = "grey" }
-- The known recipes of one profession record (ProfLevelRecords.lua), at `skill`: { { id, name, t = { yellow, green,
-- grey }, sure, colour (now: 0-3) } }, the soonest grey first. Needs GoldProfPlan.lua's thresholds.
function ns.SkillColourRows(p, skill)
    local out = {}
    if type(p) ~= "table" or not ns.GoldProfThresholds then return out end
    skill = Num(skill) or Num(p.skill) or 0
    local trainer = type(p.trainer) == "table" and p.trainer or {}
    for id, r in pairs(type(p.recipes) == "table" and p.recipes or {}) do
        if type(r) == "table" and r.known and Str(r.name) then
            local tr = trainer[r.name]
            local t, sure = ns.GoldProfThresholds(r, type(tr) == "table" and Num(tr.learn) or nil)
            out[#out + 1] = { id = id, name = r.name, t = t, sure = sure, colour = ns.GoldProfColour(t, skill) }
        end
    end
    return Sorted(out, function(a, b)
        if a.t[3] ~= b.t[3] then return a.t[3] < b.t[3] end
        return a.name < b.name
    end)
end
function ns:ShowSkillColours(text)
    local want = ns.Trim(text or ""):lower()
    local store = ns.ProfLevelStore and ns.ProfLevelStore(false) or nil
    local profs = {}
    for name, p in pairs(type(store) == "table" and store or {}) do
        if type(p) == "table" and Str(name) and (want == "" or name:lower():find(want, 1, true) == 1) then profs[#profs + 1] = name end
    end
    table.sort(profs)
    local lines = {}
    for _, name in ipairs(profs) do
        local p = store[name]
        local skill = Num(p.skill) or 0
        local rows = ns.SkillColourRows(p, skill)
        if #rows > 0 then
            if #lines > 0 then lines[#lines + 1] = { left = "" } end
            lines[#lines + 1] = { left = format("%s  %d/%d", name, skill, Num(p.max) or skill), tone = "@accent" }
            local grey, shown = 0, 0
            for _, r in ipairs(rows) do
                if r.colour == 3 then grey = grey + 1
                elseif shown < 40 then
                    shown = shown + 1
                    local at = format(ns:Tr("yellow %d, green %d, grey %d"), r.t[1], r.t[2], r.t[3])
                    if not r.sure then at = ns:ToneHex("dim") .. format(ns:Tr("about: %s"), at) .. "|r" end
                    lines[#lines + 1] = { left = "    " .. ns.SKILL_COLOUR_HEX[r.colour] .. r.name .. "|r", right = at,
                        tip = { r.name, format(ns:Tr("Now: %s, at skill %d."), ns:Tr(ns.SKILL_COLOUR_NAME[r.colour]), skill),
                            r.sure and ns:Tr("Seen in your profession window.") or ns:Tr("Estimated until the game has shown you each colour; it sharpens as you level.") } }
                end
            end
            if grey > 0 then lines[#lines + 1] = { left = "    " .. format(ns:TrN(grey, "%d recipe is grey: no more points from it", "%d recipes are grey: no more points from them"), grey), tone = "dim" } end
        end
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("No recipes noted yet: open a profession's window once, and its trainer for the skill each recipe needs."), tone = "dim", wrap = true } end
    return ns:ShowList("SkillColours155", "When recipes change colour", lines,
        "Orange always gives a point, yellow usually, green sometimes, grey never. /fgui profplan plans the cheapest way up.", 520, 460)
end

------------------------------------------------------------------------------------------
-- Material sources (64)
------------------------------------------------------------------------------------------
-- Where item `id` came from in your records (root = ns.root). Returns { mobs = { { name, zone, map, x, y, per,
-- loots } }, nodes = { { name, per, n } }, maps = { { map, n, perHour } }, fish = { { map, per, n } } }, each best first.
function ns.MaterialSourceRows(id, root)
    local out = { mobs = {}, nodes = {}, maps = {}, fish = {} }
    if not Num(id) or type(root) ~= "table" then return out end
    for _, rec in pairs(type(root.goldMobs) == "table" and root.goldMobs or {}) do
        local n = type(rec) == "table" and type(rec.items) == "table" and Num(rec.items[id])
        local loots = n and Num(rec.loots)
        if n and loots and loots > 0 and n > 0 then
            out.mobs[#out.mobs + 1] = { name = Str(rec.name) or "?", zone = Str(rec.zone), map = Num(rec.map), x = Num(rec.x), y = Num(rec.y),
                per = n / loots, loots = loots, instance = rec.instance == true or nil }
        end
    end
    for name, e in pairs(type(root.goldNodeItems) == "table" and root.goldNodeItems or {}) do
        local n = type(e) == "table" and type(e.items) == "table" and Num(e.items[id])
        local nodes = n and Num(e.n)
        if n and nodes and nodes > 0 and n > 0 then out.nodes[#out.nodes + 1] = { name = tostring(name), per = n / nodes, n = nodes } end
    end
    for map, m in pairs(type(root.goldGather) == "table" and root.goldGather or {}) do
        local n = type(m) == "table" and type(m.items) == "table" and Num(m.items[id])
        if Num(map) and n and n > 0 then
            local secs = Num(m.secs) or 0
            out.maps[#out.maps + 1] = { map = map, n = n, perHour = secs >= 600 and floor(n * 3600 / secs + 0.5) or nil }
        end
    end
    for map, m in pairs(type(root.fishBook) == "table" and root.fishBook or {}) do
        local n = type(m) == "table" and type(m.items) == "table" and Num(m.items[id])
        local catches = n and Num(m.n)
        if Num(map) and n and catches and catches > 0 and n > 0 then out.fish[#out.fish + 1] = { map = map, per = n / catches, n = catches } end
    end
    Sorted(out.mobs, function(a, b) if a.per ~= b.per then return a.per > b.per end return a.name < b.name end)
    Sorted(out.nodes, function(a, b) if a.per ~= b.per then return a.per > b.per end return a.name < b.name end)
    Sorted(out.maps, function(a, b) local x, y = a.perHour or -1, b.perHour or -1; if x ~= y then return x > y end; if a.n ~= b.n then return a.n > b.n end return a.map < b.map end)
    Sorted(out.fish, function(a, b) if a.per ~= b.per then return a.per > b.per end return a.map < b.map end)
    return out
end
local function Per(v) return v >= 10 and format("%d", floor(v + 0.5)) or format("%.1f", v) end
function ns:ShowMaterialSource(text)
    text = ns.Trim(text or "")
    local id = ns:ItemIDOf(text) or tonumber(text)
    if not id and text ~= "" and C_Item and C_Item.GetItemInfoInstant then id = Num((Ask(C_Item.GetItemInfoInstant, text))) end
    if not Num(id) then ns:Print("Shift-click a material into the chat line after /fgui matsource."); return nil end
    local name = ItemName(id)
    local src = ns.MaterialSourceRows(id, Root())
    local lines = {}
    local function Head(t) if #lines > 0 then lines[#lines + 1] = { left = "" } end; lines[#lines + 1] = { left = ns:Tr(t), tone = "@accent" } end
    if #src.mobs > 0 then
        Head("Dropped by")
        for i, m in ipairs(src.mobs) do
            if i > 8 then break end
            local where = m.zone or (m.map and ZoneName(m.map)) or "?"
            lines[#lines + 1] = { left = "    " .. m.name .. "  " .. ns:ToneHex("dim") .. where .. (m.instance and (" · " .. ns:Tr("dungeon")) or "") .. "|r",
                right = format(ns:Tr("%s a kill (%d looted)"), Per(m.per), m.loots),
                tip = { m.name, where, m.map and ns:Tr("Click: the way there.") or nil },
                click = m.map and function() Go(m.name, format(ns:Tr("Kill %s for %s"), m.name, name), m) end or nil }
        end
    end
    if #src.nodes > 0 then
        Head("Gathered from")
        for i, n in ipairs(src.nodes) do
            if i > 6 then break end
            lines[#lines + 1] = { left = "    " .. n.name, right = format(ns:Tr("%s a node (%d gathered)"), Per(n.per), n.n) }
        end
    end
    if #src.maps > 0 then
        Head("Gathered in")
        for i, m in ipairs(src.maps) do
            if i > 6 then break end
            lines[#lines + 1] = { left = "    " .. ZoneName(m.map), right = m.perHour and format(ns:Tr("%d an hour"), m.perHour) or format(ns:Tr("%d in all"), m.n) }
        end
    end
    if #src.fish > 0 then
        Head("Fished in")
        for i, f in ipairs(src.fish) do
            if i > 6 then break end
            lines[#lines + 1] = { left = "    " .. ZoneName(f.map), right = format(ns:Tr("%s a catch (%d catches)"), Per(f.per), f.n) }
        end
    end
    local sellers = ns.MerchantsSelling and ns.MerchantsSelling(id) or {}
    if #sellers > 0 then
        Head("Sold by")
        local price = ns.GoldVendorBuy and Num((ns.GoldVendorBuy(id)))
        for i, m in ipairs(sellers) do
            if i > 6 then break end
            lines[#lines + 1] = { left = "    " .. tostring(m.name) .. "  " .. ns:ToneHex("dim") .. ZoneName(m.map) .. "|r", right = price and ns:Coins(price) or "",
                tip = { tostring(m.name), ns:Tr("Click: the way there.") },
                click = function() Go(m.name, format(ns:Tr("Buy %s from %s"), name, tostring(m.name)), m) end }
        end
    end
    local makers = ns.WhoMakes and ns.WhoMakes(Root() and type(Root().crafts) == "table" and Root().crafts or {}, id) or {}
    if #makers > 0 then
        Head("Made by")
        lines[#lines + 1] = { left = "    " .. table.concat(makers, ", "), wrap = true }
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("Not noted yet: what you loot, gather and fish is noted as you play, and what merchants sell as you visit them."), tone = "dim", wrap = true } end
    return ns:ShowList("MatSource155", format("%s: %s", ns:Tr("Where it comes from"), name), lines,
        "From your own loot, gathering, fishing and the merchants you have seen. Click a monster or a merchant for the way there.", 500, 420, { rawTitle = true })
end

------------------------------------------------------------------------------------------
-- Best time to post (67)
------------------------------------------------------------------------------------------
local BLOCK = 3                         -- hours in a block of the day
local SELL_WINDOW = 49 * 3600           -- a sale this long after a post is not that post's
-- posts = { { id, at, qty } } (the post log), sales = this house's auction history ({ k = "s", item, at }),
-- nameOf(id) -> the item's name, hourOf(at) -> 0-23 (local time). Returns blocks (1..8, from 0:00 in BLOCK hours):
-- { from, posted, sold, mid (the middle time to sell, hours), sales (sales that came in those hours) }, the best
-- block's index (nil when none is clear), and how many sales were matched to a post.
function ns.PostTimeRows(posts, sales, nameOf, hourOf)
    local blocks = {}
    for i = 1, 24 / BLOCK do blocks[i] = { from = (i - 1) * BLOCK, posted = 0, sold = 0, waits = {}, sales = 0 } end
    local function Block(at)
        local h = Num(at) and Num(hourOf(at))
        return h and blocks[floor(h / BLOCK) + 1] or nil
    end
    local byName = {}
    for _, p in ipairs(type(posts) == "table" and posts or {}) do
        if type(p) == "table" and Num(p.id) and Num(p.at) then
            local b = Block(p.at)
            if b then b.posted = b.posted + 1 end
            local name = Str(nameOf(p.id))
            if name then
                name = name:lower()
                byName[name] = byName[name] or {}
                local list = byName[name]
                list[#list + 1] = { at = p.at, left = max(1, Num(p.qty) or 1), block = b }
            end
        end
    end
    for _, list in pairs(byName) do table.sort(list, function(a, b) return a.at < b.at end) end
    local matched = 0
    local sorted = {}
    for _, s in ipairs(type(sales) == "table" and sales or {}) do
        if type(s) == "table" and s.k == "s" and Num(s.at) and Str(s.item) then sorted[#sorted + 1] = s end
    end
    table.sort(sorted, function(a, b) return a.at < b.at end)
    for _, s in ipairs(sorted) do
        local b = Block(s.at)
        if b then b.sales = b.sales + 1 end
        local list = byName[s.item:lower()]
        if list then
            for i = #list, 1, -1 do                                 -- (the latest post before the sale that still has some left)
                local p = list[i]
                if p.at <= s.at and s.at - p.at <= SELL_WINDOW and p.left > 0 then
                    p.left = p.left - max(1, Num(s.count) or 1)
                    if p.block then
                        p.block.sold = p.block.sold + 1
                        p.block.waits[#p.block.waits + 1] = (s.at - p.at) / 3600
                    end
                    matched = matched + 1
                    break
                end
            end
        end
    end
    local best, bestScore
    for i, b in ipairs(blocks) do
        if #b.waits > 0 then
            table.sort(b.waits)
            local m = floor((#b.waits + 1) / 2)
            b.mid = (#b.waits % 2 == 1) and b.waits[m] or (b.waits[m] + b.waits[m + 1]) / 2
        end
        if b.posted >= 3 and b.sold > 0 and b.mid then
            local score = (b.sold / b.posted) / (1 + b.mid / 12)       -- (more of them sold, and sooner)
            if not bestScore or score > bestScore then best, bestScore = i, score end
        end
        b.waits = nil
    end
    return blocks, best, matched
end
function ns:ShowPostTime()
    local posts = ns.GoldPostLog and ns.GoldPostLog(false) or {}
    local sales = ns.AuctionHistoryList and ns.AuctionHistoryList(false) or {}
    local blocks, best, matched = ns.PostTimeRows(posts, sales, ItemName, function(at)
        local ok, t = pcall(date, "*t", at)
        return ok and type(t) == "table" and t.hour or nil
    end)
    local lines = {}
    for i, b in ipairs(blocks) do
        if b.posted > 0 or b.sales > 0 then
            local left = format("%02d:00 - %02d:00", b.from, (b.from + BLOCK) % 24)
            if i == best then left = left .. "  " .. ns:SignalHex("good") .. ns:Tr("best") .. "|r" end
            local right = {}
            if b.posted > 0 then right[#right + 1] = format(ns:Tr("posted %d, sold %d"), b.posted, b.sold) end
            if b.mid then right[#right + 1] = format(ns:Tr("in about %s"), ns.TimeLeft(b.mid * 3600)) end
            if b.sales > 0 then right[#right + 1] = ns:ToneHex("dim") .. format(ns:TrN(b.sales, "%d sale came in", "%d sales came in"), b.sales) .. "|r" end
            lines[#lines + 1] = { left = left, right = table.concat(right, " · "),
                tip = { left, ns:Tr("Posted: your posts made in these hours, and how many of them sold."),
                    ns:Tr("Sales came in: the hours buyers bought from you, whenever you posted.") } }
        end
    end
    if #lines == 0 then
        lines[1] = { left = ns:Tr("Nothing noted yet: post through the auction house with the posting helper on, and open your mailbox when sales come in."), tone = "dim", wrap = true }
    elseif not best then
        table.insert(lines, 1, { left = ns:Tr("Too few posts yet to name a best time: three in one block of hours, with a sale, is the least."), tone = "dim", wrap = true })
    end
    return ns:ShowList("PostTime155", "When your posts sell", lines,
        format(ns:Tr("At this auction house, in your local time. %d sales matched to a post."), matched), 480, 380, { rawNote = true })
end

------------------------------------------------------------------------------------------
-- Gathering runs (74)
------------------------------------------------------------------------------------------
-- runs = ns.root.gatherRuns, current = the run under way (finished for the list, or nil), worth(id) -> copper.
-- Returns { { start, secs, nodes, skins, value, perHour, items = { { id, n, worth } }, maps = { map ids, most first }, now } },
-- the newest first.
function ns.GatherRunRows(runs, current, worth)
    local out = {}
    local function Row(r, now)
        if type(r) ~= "table" then return end
        local items, value = {}, 0
        for id, n in pairs(type(r.items) == "table" and r.items or {}) do
            if Num(id) and Num(n) then
                local w = Num(worth(id)) or 0
                value = value + w * n
                items[#items + 1] = { id = id, n = n, worth = w }
            end
        end
        Sorted(items, function(a, b) if a.worth * a.n ~= b.worth * b.n then return a.worth * a.n > b.worth * b.n end return a.id < b.id end)
        local maps = {}
        for map, n in pairs(type(r.maps) == "table" and r.maps or {}) do if Num(map) then maps[#maps + 1] = { map = map, n = Num(n) or 0 } end end
        Sorted(maps, function(a, b) if a.n ~= b.n then return a.n > b.n end return a.map < b.map end)
        for i, m in ipairs(maps) do maps[i] = m.map end
        local secs = max(60, Num(r.secs) or 60)
        out[#out + 1] = { start = Num(r.start) or 0, secs = secs, nodes = Num(r.nodes) or 0, skins = Num(r.skins) or 0, value = value,
            perHour = floor(value * 3600 / secs), items = items, maps = maps, now = now or nil }
    end
    for _, r in ipairs(type(runs) == "table" and runs or {}) do Row(r) end
    Row(current, true)
    return Sorted(out, function(a, b) return a.start > b.start end)
end
function ns:ShowGatherRuns()
    local current
    if type(ns.gatherRun) == "table" then
        local r = ns.gatherRun
        current = { start = r.start, secs = (Num(r.last) or 0) - (Num(r.first) or 0) + 30, nodes = r.nodes, skins = r.skins, items = r.items, maps = r.maps }
    end
    local rows = ns.GatherRunRows(Root() and Root().gatherRuns, current, Worth)
    local lines = {}
    for i, r in ipairs(rows) do
        if i > 30 then break end
        local ok, when = pcall(date, "%d %b %H:%M", r.start)
        local zones = {}
        for j, map in ipairs(r.maps) do if j <= 2 then zones[#zones + 1] = ZoneName(map) end end
        local left = (ok and type(when) == "string" and when or "?") .. "  " .. table.concat(zones, ", ")
        if r.now then left = left .. "  " .. ns:SignalHex("good") .. ns:Tr("now") .. "|r" end
        local counted = {}
        if r.nodes > 0 then counted[#counted + 1] = format(ns:TrN(r.nodes, "%d node", "%d nodes"), r.nodes) end
        if r.skins > 0 then counted[#counted + 1] = format(ns:TrN(r.skins, "%d skinned", "%d skinned"), r.skins) end
        local tip = { left, format(ns:Tr("%s of gathering, worth %s (%s an hour)."), ns.TimeLeft(r.secs), ns:Coins(r.value), ns:Coins(r.perHour)) }
        for j, it in ipairs(r.items) do
            if j > 6 then break end
            tip[#tip + 1] = format("%d × %s  %s", it.n, ItemName(it.id), ns:Coins(it.worth * it.n))
        end
        lines[#lines + 1] = { left = left, right = table.concat(counted, ", ") .. "  " .. ns:Coins(r.value) .. "  " .. ns:ToneHex("dim") .. format(ns:Tr("%s an hour"), ns:Coins(r.perHour)) .. "|r", tip = tip }
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("No gathering runs yet: a run is your herbs, ore and skins with no pause of ten minutes or more between them."), tone = "dim", wrap = true } end
    return ns:ShowList("GatherRuns155", "Gathering runs", lines,
        "Each run's nodes, what they gave and its worth now (the better of the auction house and a vendor). /fgui nodevalues: by zone.", 520, 400)
end

------------------------------------------------------------------------------------------
-- Bank character helper (75)
------------------------------------------------------------------------------------------
-- Never mailed: the hearthstone, profession tools and fishing poles (the bag space planner's list), when it is there.
local function KeepIds() return ns.BAG_SPACE_KEEP or {} end
-- items = { { id, count, bound, class, quality } }, uses = { [id] = true } (this character's recipes use it),
-- keep = { [id] = true } (always kept). Returns mail = { { id, count, why } }, keep = { { id, count, why } }.
function ns.BankAltSort(items, uses, keep)
    uses, keep = type(uses) == "table" and uses or {}, type(keep) == "table" and keep or {}
    local mail, stay = {}, {}
    for _, it in ipairs(type(items) == "table" and items or {}) do
        local id, class = type(it) == "table" and Num(it.id), type(it) == "table" and Num(it.class)
        if id then
            local why, send
            if keep[id] then why = "a tool you use"
            elseif it.bound then why = "bound to you"
            elseif Num(it.quality) == 0 then why = "grey: sell it to a vendor"
            elseif class == 12 then why = "a quest item"
            elseif class == 5 or class == 6 or class == 11 then why = "reagents and ammunition"
            elseif class == 0 then why = "food, drink or a potion"
            elseif uses[id] then why = "your own recipes use it"
            elseif class == 7 or class == 3 then send, why = true, "a material"
            elseif class == 9 then send, why = true, "a recipe"
            elseif class == 2 or class == 4 then send, why = true, "gear to sell or pass on"
            else why = "not a trade item" end
            local row = { id = id, count = Num(it.count) or 1, why = why }
            if send then mail[#mail + 1] = row else stay[#stay + 1] = row end
        end
    end
    local function Less(a, b) if a.why ~= b.why then return a.why < b.why end return a.id < b.id end
    return Sorted(mail, Less), Sorted(stay, Less)
end
-- What a character's recipes and enchants use: { [itemID] = true }.
local function UsesOf(char)
    local out = {}
    local rec = Root() and type(Root().goldChars) == "table" and Root().goldChars[char]
    local lists = { type(rec) == "table" and rec.recipes or nil }
    for _, p in pairs(type(rec) == "table" and type(rec.profLevel) == "table" and rec.profLevel or {}) do
        if type(p) == "table" and type(p.recipes) == "table" then
            local known = {}
            for k, r in pairs(p.recipes) do if type(r) == "table" and r.known then known[k] = r end end
            lists[#lists + 1] = known
        end
    end
    for _, list in ipairs(lists) do
        for _, r in pairs(type(list) == "table" and list or {}) do
            for _, g in ipairs(type(r) == "table" and type(r.reagents) == "table" and r.reagents or {}) do
                local id = type(g) == "table" and Num(g.id)
                if id then out[id] = true end
            end
        end
    end
    return out
end
local function ClassOf(id)
    if C_Item and C_Item.GetItemInfoInstant then
        local _, _, _, _, _, class = Ask(C_Item.GetItemInfoInstant, id)
        if Num(class) then return class end
    end
    local ok, _, _, _, _, _, _, _, _, _, _, _, class = pcall(ns.GetItemInfo, ns, id)
    return ok and Num(class) or nil
end
-- This character's bags now, one row an item: { { id, count, bound, class, quality } }.
local function BagItems()
    local out, at = {}, {}
    local C = C_Container
    if type(C) ~= "table" then return out end
    for _, bag in ipairs(ns.BagList or { 0, 1, 2, 3, 4 }) do
        local n = Num((Ask(C.GetContainerNumSlots, bag))) or 0
        for slot = 1, n do
            local info = Ask(C.GetContainerItemInfo, bag, slot)
            local id = type(info) == "table" and Num(info.itemID)
            if id then
                local row = at[id]
                if not row then
                    row = { id = id, count = 0, class = ClassOf(id), quality = Num(info.quality) }
                    at[id] = row
                    out[#out + 1] = row
                end
                row.count = row.count + (Num(info.stackCount) or 1)
                if ns.Is(info.isBound, true) then row.bound = true end
            end
        end
    end
    return out
end
-- The bank character: the one named (part of its name), else the first of your characters marked bank.
function ns.BankAltPick(text, alts, typeOf, me)
    local want = ns.Trim(text or ""):lower()
    local keys = {}
    for key in pairs(type(alts) == "table" and alts or {}) do if type(key) == "string" then keys[#keys + 1] = key end end
    table.sort(keys)
    for _, key in ipairs(keys) do
        if want ~= "" and Short(key):lower():find(want, 1, true) == 1 then return key end
    end
    if want ~= "" then return nil end
    for _, key in ipairs(keys) do if typeOf(key) == "BANK" then return key end end
    return nil
end
function ns:ShowBankAlt(text)
    local me = ns:CharKey()
    local root = Root() or {}
    local bank = ns.BankAltPick(text, root.alts, function(key) return ns.CharTypeOf and ns:CharTypeOf(key) or nil end, me)
    local lines = {}
    if not bank then
        lines[#lines + 1] = { left = ns:Tr("No bank character chosen: type /fgui chartype bank on it once, or name it: /fgui bankalt <name>."), tone = "dim", wrap = true }
    end
    if bank and bank == me then
        -- on the bank character: what the others hold that belongs here
        local inv = root.inventory
        local keys = {}
        for key in pairs(type(inv) == "table" and type(inv.chars) == "table" and inv.chars or {}) do if key ~= me then keys[#keys + 1] = key end end
        table.sort(keys)
        for _, key in ipairs(keys) do
            local items, seen = {}, {}
            for _, slot in ipairs(type(inv.chars[key]) == "table" and type(inv.chars[key].bags) == "table" and inv.chars[key].bags or {}) do
                local id = type(slot) == "table" and ns:ItemIDOf(slot[1])
                if id then
                    if not seen[id] then seen[id] = { id = id, count = 0, class = ClassOf(id), quality = Num(slot[3]) }; items[#items + 1] = seen[id] end
                    seen[id].count = seen[id].count + (Num(slot[2]) or 1)
                end
            end
            local mail = ns.BankAltSort(items, UsesOf(key), KeepIds())
            if #mail > 0 then
                local total = 0
                for _, m in ipairs(mail) do total = total + Worth(m.id) * m.count end
                lines[#lines + 1] = { left = format(ns:Tr("From %s"), Short(key)), right = ns:Coins(total), tone = "@accent" }
                for i, m in ipairs(mail) do
                    if i > 8 then lines[#lines + 1] = { left = "    " .. format(ns:Tr("and %d more"), #mail - 8), tone = "dim" }; break end
                    lines[#lines + 1] = { left = format("    %d × %s", m.count, ItemName(m.id)), right = ns:ToneHex("dim") .. ns:Tr(m.why) .. "|r" }
                end
            end
        end
        if #lines == 0 then lines[1] = { left = ns:Tr("Your other characters carry nothing to send here, as their bags were last seen."), tone = "dim", wrap = true } end
        return ns:ShowList("BankAlt155", "What your characters could send here", lines, "From each character's bags as last seen; you do the mailing.", 480, 420)
    end
    local mail, keep = ns.BankAltSort(BagItems(), UsesOf(me), KeepIds())
    local total = 0
    for _, m in ipairs(mail) do total = total + Worth(m.id) * m.count end
    lines[#lines + 1] = { left = bank and format(ns:Tr("Mail to %s"), Short(bank)) or ns:Tr("Mail to your bank character"), right = ns:Coins(total), tone = "@accent" }
    for _, m in ipairs(mail) do
        lines[#lines + 1] = { left = format("    %d × %s", m.count, ItemName(m.id)), right = ns:ToneHex("dim") .. ns:Tr(m.why) .. "|r" }
    end
    if #mail == 0 then lines[#lines + 1] = { left = "    " .. ns:Tr("Nothing to mail."), tone = "dim" } end
    lines[#lines + 1] = { left = "" }
    lines[#lines + 1] = { left = ns:Tr("Keep"), tone = "@accent" }
    for _, k in ipairs(keep) do
        lines[#lines + 1] = { left = format("    %d × %s", k.count, ItemName(k.id)), right = ns:ToneHex("dim") .. ns:Tr(k.why) .. "|r" }
    end
    return ns:ShowList("BankAlt155", "Bank character: mail or keep", lines,
        "From your bags now. Materials your own recipes use stay; you do the mailing.", 480, 440)
end

------------------------------------------------------------------------------------------
-- Profession quests (79)
------------------------------------------------------------------------------------------
-- Questie's quests that ask for a profession skill, read a little at a time once Questie is ready:
-- ns.profQuestIndex = { state = "none"|"scanning"|"done", list = { { id, skill (the skill line), value } } }.
local index = { state = "none", list = {} }
ns.profQuestIndex = index
local function QuestieDB()
    local L = _G.QuestieLoader
    if not (type(L) == "table" and L.ImportModule) then return nil end
    local ok, db = pcall(L.ImportModule, L, "QuestieDB")
    if ok and type(db) == "table" and type(db.QueryQuestSingle) == "function" and type(db.QuestPointers) == "table" then return db end
end
local function QuestieReady()
    local Q = _G.Questie
    return type(Q) == "table" and type(Q.API) == "table" and Q.API.isReady == true
end
local function Field(db, id, key)
    local ok, v = pcall(db.QueryQuestSingle, id, key)
    if ok and not Secret(v) then return v end
end
-- One quest into the index (pure: db is anything with QueryQuestSingle). True when it asks for a skill.
function ns.ProfQuestIndexOne(idx, db, id)
    local rs = Field(db, id, "requiredSkill")
    local skill, value = type(rs) == "table" and tonumber(rs[1]), type(rs) == "table" and tonumber(rs[2])
    if not skill or skill <= 0 then return false end
    idx.list[#idx.list + 1] = { id = id, skill = skill, value = value or 0 }
    return true
end
local scanner, wantShow
local function StartScan()
    if index.state == "scanning" or index.state == "done" then return index.state end
    local db = QuestieReady() and QuestieDB()
    if not db then index.state = "none"; return "none" end
    index.state, index.list = "scanning", {}
    local t, key = db.QuestPointers, nil
    scanner = scanner or CreateFrame("Frame")
    scanner:SetScript("OnUpdate", ns:Guard("Profession quests", function(self)
        if InCombatLockdown() then return end
        local clock = type(debugprofilestop) == "function" and debugprofilestop or nil
        local t0, steps = clock and clock() or 0, 0
        while true do
            local ok, k = pcall(next, t, key)
            if not ok or k == nil or db.QuestPointers ~= t then
                index.state = (ok and k == nil) and "done" or "none"
                self:SetScript("OnUpdate", nil)
                if index.state == "done" and wantShow then wantShow = nil; ns:ShowProfQuests() end
                return
            end
            key = k
            if type(k) == "number" then ns.ProfQuestIndexOne(index, db, k) end
            steps = steps + 1
            if (clock and clock() - t0 >= 3) or (not clock and steps >= 100) then return end
        end
    end))
    return "scanning"
end
-- This character's professions by skill line: { [skillLine] = { name, rank } }.
local function MyProfessions()
    local out = {}
    if type(GetProfessions) ~= "function" or type(GetProfessionInfo) ~= "function" then return out end
    local list = { pcall(GetProfessions) }
    if not list[1] then return out end
    for i = 2, 7 do
        local slot = Num(list[i])
        if slot then
            local name, _, rank, _, _, _, line = Ask(GetProfessionInfo, slot)
            if Str(name) and Num(line) then out[line] = { name = name, rank = Num(rank) or 0 } end
        end
    end
    return out
end
-- list = the index's quests, mine = MyProfessions(), facts(id) -> { name, level, zone, done, notForYou }.
-- Returns { { prof, rank, quests = { { id, name, value, level, zone, ready } }, done (how many done) } }, by name.
function ns.ProfQuestRows(list, mine, facts)
    local by = {}
    for _, q in ipairs(type(list) == "table" and list or {}) do
        local p = type(mine) == "table" and mine[q.skill]
        if p then
            local f = facts(q.id) or {}
            if not f.notForYou then
                local g = by[q.skill]
                if not g then g = { prof = p.name, rank = p.rank, quests = {}, done = 0 }; by[q.skill] = g end
                if f.done then g.done = g.done + 1
                else g.quests[#g.quests + 1] = { id = q.id, name = Str(f.name) or format(ns:Tr("Quest %d"), q.id), value = q.value,
                    level = Num(f.level), zone = Str(f.zone), ready = p.rank >= q.value } end
            end
        end
    end
    local out = {}
    for _, g in pairs(by) do
        Sorted(g.quests, function(a, b) if a.value ~= b.value then return a.value < b.value end return a.name < b.name end)
        out[#out + 1] = g
    end
    return Sorted(out, function(a, b) return a.prof < b.prof end)
end
local function QuestFacts(db, id)
    local f = { name = Field(db, id, "name"), level = tonumber(Field(db, id, "questLevel")) }
    local area = tonumber(Field(db, id, "zoneOrSort"))
    if area and area > 0 then
        local L = _G.QuestieLoader
        local okZ, zones = pcall(L.ImportModule, L, "ZoneDB")
        if okZ and type(zones) == "table" and type(zones.GetUiMapIdByAreaId) == "function" then
            local okM, map = pcall(zones.GetUiMapIdByAreaId, zones, area)
            if okM and Num(map) then f.zone = ZoneName(map) end
        end
    end
    local QL = C_QuestLog
    if QL and QL.IsQuestFlaggedCompleted then f.done = Ask(QL.IsQuestFlaggedCompleted, id) == true end
    local races = tonumber(Field(db, id, "requiredRaces"))
    local band = bit and bit.band
    if band and races and races > 0 and type(UnitRace) == "function" then
        local _, _, raceID = Ask(UnitRace, "player")
        if Num(raceID) and band(races, 2 ^ (raceID - 1)) == 0 then f.notForYou = true end
    end
    return f
end
function ns:ShowProfQuests()
    local db = QuestieReady() and QuestieDB()
    if not db then
        return ns:ShowList("ProfQuests155", "Profession quests", { { left = ns:Tr("Needs Questie: its quest data says which quests ask for a profession."), tone = "dim", wrap = true } }, nil, 440, 200)
    end
    if index.state ~= "done" then
        local state = StartScan()
        if state == "scanning" then wantShow = true; ns:Print("Reading Questie's quests for your professions: the list opens in a moment."); return nil end
    end
    local groups = ns.ProfQuestRows(index.list, MyProfessions(), function(id) return QuestFacts(db, id) end)
    local lines = {}
    for _, g in ipairs(groups) do
        if #lines > 0 then lines[#lines + 1] = { left = "" } end
        lines[#lines + 1] = { left = format("%s  %d", g.prof, g.rank), right = g.done > 0 and format(ns:TrN(g.done, "%d done", "%d done"), g.done) or "", tone = "@accent" }
        for i, q in ipairs(g.quests) do
            if i > 30 then break end
            local right = q.ready and (ns:SignalHex("good") .. ns:Tr("you can take it") .. "|r") or format(ns:Tr("at skill %d"), q.value)
            lines[#lines + 1] = { left = "    " .. q.name .. (q.zone and ("  " .. ns:ToneHex("dim") .. q.zone .. "|r") or ""), right = right,
                tip = { q.name, format(ns:Tr("Asks for skill %d."), q.value), q.level and format(ns:Tr("Quest level %d."), q.level) or nil } }
        end
        if #g.quests == 0 then lines[#lines + 1] = { left = "    " .. ns:Tr("All done."), tone = "dim" } end
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("Questie lists no quest that asks for one of your professions."), tone = "dim", wrap = true } end
    return ns:ShowList("ProfQuests155", "Profession quests", lines,
        "Quests that ask for a profession skill, from Questie's data: many teach a recipe or give skill. Those for the other faction are left out.", 500, 420)
end

ns.FolderFileDone("gold", "GoldDesk155.lua")
