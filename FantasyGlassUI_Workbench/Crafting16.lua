local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" or type(ns.NewModule) ~= "function" then return end      -- (a test fixture without the module system: nothing to add)
local Secret = function(v) return ns:IsSecret(v) end
local floor, max, min, ceil = math.floor, math.max, math.min, math.ceil
local function Num(v)
    if Secret(v) or type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return nil end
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
local function Trim(s) return ns.Trim and ns.Trim(s or "") or (s or "") end
local function On(key) return type(ns.db) == "table" and ns.db[key] == true end
local function Short(key) return type(key) == "string" and (key:match("^(.-) %- ") or key) or "?" end
local function Root() return type(ns.root) == "table" and ns.root or nil end
local function ItemName(id, fallback)
    local ok, name = pcall(ns.GetItemInfo, ns, id)
    return (ok and Str(name)) or Str(fallback) or format(ns:Tr("item %d"), tonumber(id) or 0)
end
local function Need(key, label)
    if On(key) then return true end
    ns:Print("Switch on \"%s\" in Bags and items first.", ns:Tr(label))
    return false
end

------------------------------------------------------------------------------------------
-- (16.0) Crafting for your own characters, in the Workbench pack. Each part has its own switch and starts off.
--   craftPlan16      /fgui craftplan: every character's crafting queue (/fgui craftqueue) as steps in order, with
--                    the parts one of your characters can make first, and what each step needs and who holds it
--   shopList16       /fgui shoplist: what the queues still need after your bags, banks and mailboxes (every
--                    character's, as last seen), each from its cheapest source, with a box to copy the list
--   recipeFinder16   /fgui findrecipe <item>: which of your characters can make it; if none can, where to learn it
--                    (trainers and vendors you have seen)
--   craftRequests16  /fgui request <item> [n] [for <name>]: an alt asks a main for a craft; the main sees it at the
--                    bank or the mailbox. Only saved notes: nothing is mailed or made for you.
--   profMilestones16 /fgui profnext: the next rank of each profession, what it opens, and the recipes just ahead
-- The gatherer's route is in Gathering16.lua. Nothing here buys, crafts, mails or learns: every click is yours.
------------------------------------------------------------------------------------------
ns.CRAFT16 = { depth = 3, steps = 60 }

-- Every recipe your characters know: { { char, prof, recipe, name, out, nMin, reagents = { { id, need } } } }. From the
-- gold advisor's record (goldChars[char].recipes), the levelling records (goldChars[char].profLevel) and the crafts
-- list (crafts[char][prof], which has no materials).
function ns.CraftRecipes16(root)
    local out, seen = {}, {}
    root = type(root) == "table" and root or {}
    local function Add(char, prof, recipe, r)
        if type(r) ~= "table" or not Num(recipe) then return end
        local key = tostring(char) .. ":" .. recipe
        local e = seen[key]
        if not e then
            e = { char = char, recipe = recipe }
            seen[key] = e
            out[#out + 1] = e
        end
        e.prof = e.prof or Str(prof) or Str(r.prof)
        e.name = e.name or Str(r.name) or Str(r.n)
        e.out = e.out or Num(r.out) or Num(r.i)
        e.nMin = e.nMin or Num(r.nMin)
        if not e.reagents and type(r.reagents) == "table" and #r.reagents > 0 then
            local list = {}
            for _, g in ipairs(r.reagents) do
                if type(g) == "table" and Num(g.id) and Num(g.need) and g.need > 0 then list[#list + 1] = { id = g.id, need = g.need } end
            end
            if #list > 0 then e.reagents = list end
        end
    end
    for char, rec in pairs(type(root.goldChars) == "table" and root.goldChars or {}) do
        if type(rec) == "table" then
            for id, r in pairs(type(rec.recipes) == "table" and rec.recipes or {}) do Add(char, nil, id, r) end
            for prof, p in pairs(type(rec.profLevel) == "table" and rec.profLevel or {}) do
                for id, r in pairs(type(p) == "table" and type(p.recipes) == "table" and p.recipes or {}) do
                    if type(r) == "table" and r.known == true then Add(char, prof, id, r) end
                end
            end
        end
    end
    for char, profs in pairs(type(root.crafts) == "table" and root.crafts or {}) do
        for prof, list in pairs(type(profs) == "table" and profs or {}) do
            for id, r in pairs(type(list) == "table" and list or {}) do Add(char, prof, id, r) end
        end
    end
    table.sort(out, function(a, b) if a.char ~= b.char then return tostring(a.char) < tostring(b.char) end return a.recipe < b.recipe end)
    return out
end
-- Who can make item `id`: the recipes, those of `prefer` first.
function ns.CraftMakers16(recipes, id, prefer)
    local out = {}
    for _, r in ipairs(type(recipes) == "table" and recipes or {}) do if r.out == id then out[#out + 1] = r end end
    table.sort(out, function(a, b)
        if (a.char == prefer) ~= (b.char == prefer) then return a.char == prefer end
        if (a.reagents ~= nil) ~= (b.reagents ~= nil) then return a.reagents ~= nil end
        return tostring(a.char) < tostring(b.char)
    end)
    return out
end
-- What each character holds of an item, bags, bank and mailbox together: { [charKey] = n }, and the sum.
local function Holders(id)
    local by, sum = {}, 0
    if ns.ItemOwners then
        local ok, owners = pcall(ns.ItemOwners, ns, id)
        for owner, o in pairs(ok and type(owners) == "table" and owners or {}) do
            if type(o) == "table" and not tostring(owner):find("^guild:") then
                local n = (Num(o.bags) or 0) + (Num(o.bank) or 0) + (Num(o.mail) or 0)
                if n > 0 then by[owner] = n; sum = sum + n end
            end
        end
    end
    local me = ns:CharKey()
    local live = Num((Ask(C_Item and C_Item.GetItemCount, id, true)))           -- (this character's, now: Storage may be off)
    if live and live > (by[me] or 0) then sum = sum + live - (by[me] or 0); by[me] = live end
    return by, sum
end
ns.CraftHolders16 = Holders

-- The plan. queues = { { char, list = { { recipe, n, name, out, reagents } } } }; recipes = ns.CraftRecipes16(...);
-- holders(id) -> { [char] = n }, sum. Returns { steps = { { char, recipe, name, out, n, sub, needs = { { id, need,
-- held = { { char, n } }, step, buy } } } }, buy = { [id] = n }, order = { id, ... } }.
function ns.CraftPlan16(queues, recipes, holders)
    local plan = { steps = {}, buy = {}, order = {} }
    local pool, owners = {}, {}
    local function Pool(id)
        if pool[id] == nil then
            local by, sum = holders(id)
            pool[id], owners[id] = Num(sum) or 0, type(by) == "table" and by or {}
        end
        return pool[id]
    end
    local made = {}                                          -- (what earlier steps make: [id] = { n, step })
    local function Take(id, qty, char, depth, parentNeeds)
        local need = { id = id, need = qty, held = {}, buy = 0 }
        parentNeeds[#parentNeeds + 1] = need
        local m = made[id]
        if m and m.n > 0 then
            local use = min(m.n, qty)
            m.n, qty = m.n - use, qty - use
            need.step = m.step
        end
        if qty <= 0 then return end
        local have = Pool(id)
        local use = min(have, qty)
        if use > 0 then
            pool[id] = have - use
            local rest = use
            local list = {}
            for who, n in pairs(owners[id]) do list[#list + 1] = { char = who, n = n } end
            table.sort(list, function(a, b) if (a.char == char) ~= (b.char == char) then return a.char == char end return a.n > b.n end)
            for _, h in ipairs(list) do
                if rest <= 0 then break end
                local take = min(rest, h.n)
                if take > 0 then need.held[#need.held + 1] = { char = h.char, n = take }; owners[id][h.char] = h.n - take; rest = rest - take end
            end
            qty = qty - use
        end
        if qty <= 0 then return end
        local maker = depth < ns.CRAFT16.depth and ns.CraftMakers16(recipes, id, char)[1]
        if maker and maker.reagents and #plan.steps < ns.CRAFT16.steps then
            local each = max(1, maker.nMin or 1)
            local crafts = ceil(qty / each)
            local step = { char = maker.char, recipe = maker.recipe, name = maker.name, out = id, n = crafts, sub = true, needs = {} }
            for _, g in ipairs(maker.reagents) do Take(g.id, g.need * crafts, maker.char, depth + 1, step.needs) end
            plan.steps[#plan.steps + 1] = step
            step.index = #plan.steps
            need.step = step.index
            local extra = crafts * each - qty
            if extra > 0 then made[id] = { n = (made[id] and made[id].n or 0) + extra, step = step.index } end
            return
        end
        need.buy = qty
        if not plan.buy[id] then plan.order[#plan.order + 1] = id end
        plan.buy[id] = (plan.buy[id] or 0) + qty
    end
    for _, qu in ipairs(type(queues) == "table" and queues or {}) do
        for _, q in ipairs(type(qu.list) == "table" and qu.list or {}) do
            if type(q) == "table" and Num(q.recipe) and Num(q.n) and q.n > 0 and #plan.steps < ns.CRAFT16.steps then
                local known
                for _, r in ipairs(recipes or {}) do if r.char == qu.char and r.recipe == q.recipe then known = r; break end end
                local reagents = (known and known.reagents) or q.reagents
                local step = { char = qu.char, recipe = q.recipe, name = (known and known.name) or Str(q.name), out = (known and known.out) or Num(q.out), n = q.n, needs = {} }
                for _, g in ipairs(type(reagents) == "table" and reagents or {}) do
                    if type(g) == "table" and Num(g.id) and Num(g.need) then Take(g.id, g.need * q.n, qu.char, 1, step.needs) end
                end
                plan.steps[#plan.steps + 1] = step
                step.index = #plan.steps
            end
        end
    end
    return plan
end
-- Every character's queue, the one you play first.
local function Queues(root)
    local out, me = {}, ns:CharKey()
    for char, rec in pairs(type(root) == "table" and type(root.goldChars) == "table" and root.goldChars or {}) do
        if type(rec) == "table" and type(rec.craftQueue) == "table" and #rec.craftQueue > 0 then out[#out + 1] = { char = char, list = rec.craftQueue } end
    end
    table.sort(out, function(a, b) if (a.char == me) ~= (b.char == me) then return a.char == me end return tostring(a.char) < tostring(b.char) end)
    return out
end
ns.CraftQueues16 = Queues
local function NameOf(key)
    local root = Root()
    local c = root and type(root.alts) == "table" and root.alts[key]
    return type(c) == "table" and Str(c.name) or Short(key)
end
function ns.CraftPlanLines16(plan, nameOf)
    nameOf = nameOf or NameOf
    local lines, dim, me = {}, ns:ToneHex("dim"), ns:CharKey()
    if #plan.steps == 0 then
        return { { left = ns:Tr("Nothing queued on any character. Select a recipe and type /fgui craftqueue add 5, on each character that crafts."), wrap = true } }
    end
    for k, s in ipairs(plan.steps) do
        local who = s.char == me and ns:Tr("you") or tostring(nameOf(s.char))
        lines[#lines + 1] = { left = ns:AccentHex() .. format("%d.", k) .. "|r " .. format(ns:Tr("%s: make %d × %s"), who, s.n, s.name or ItemName(s.out, ns:Tr("Recipe"))),
                              right = s.sub and (dim .. ns:Tr("for a later step") .. "|r") or nil }
        for _, n in ipairs(s.needs) do
            local parts = {}
            if n.step then parts[#parts + 1] = format(ns:Tr("from step %d"), n.step) end
            for _, h in ipairs(n.held) do
                parts[#parts + 1] = h.char == s.char and format(ns:Tr("%d held"), h.n) or format(ns:Tr("%d from %s"), h.n, tostring(nameOf(h.char)))
            end
            if (n.buy or 0) > 0 then parts[#parts + 1] = ns:SignalHex("warn") .. format(ns:Tr("%d to buy"), n.buy) .. "|r" end
            lines[#lines + 1] = { left = "    " .. format("%d × %s", n.need, ItemName(n.id)), right = dim .. table.concat(parts, ", ") .. "|r" }
        end
    end
    local buys = 0
    for _ in pairs(plan.buy) do buys = buys + 1 end
    lines[#lines + 1] = { left = " " }
    if buys > 0 then lines[#lines + 1] = { left = format(ns:TrN(buys, "%d material to buy: /fgui shoplist lists it.", "%d materials to buy: /fgui shoplist lists them."), buys) }
    else lines[#lines + 1] = { left = ns:SignalHex("good") .. ns:Tr("Your characters hold all of it.") .. "|r" } end
    return lines
end
local function PlanNow()
    return ns.CraftPlan16(Queues(Root()), ns.CraftRecipes16(Root()), Holders)
end
function ns:ShowCraftPlan16()
    if not Need("craftPlan16", "Crafting plan for all my characters") then return false end
    ns:ShowList("CraftPlan16", "Crafting plan", ns.CraftPlanLines16(PlanNow()),
        "Every character's crafting queue, in order. Bags, banks and mail as each character last saw them.", 540, 440)
    return true
end

------------------------------------------------------------------------------------------
-- The shopping list
------------------------------------------------------------------------------------------
-- The list as plain text for the copy box: "Shopping list: 6 Silk Cloth, 2 Fine Thread".
function ns.ShopListText16(plan, nameOf)
    local parts = {}
    for _, id in ipairs(plan.order) do parts[#parts + 1] = format("%d %s", plan.buy[id], nameOf(id)) end
    if #parts == 0 then return nil end
    return ns:Tr("Shopping list:") .. " " .. table.concat(parts, ", ")
end
function ns:ShowShopList16()
    if not Need("shopList16", "Shopping list for my crafting queues") then return false end
    if ns.LoadGold and not ns.MaterialSource and not ns.Yes((Ask(InCombatLockdown))) then pcall(ns.LoadGold, ns, true) end   -- (the cheapest source, when the gold pack is there)
    local plan = PlanNow()
    local lines, dim, total, unpriced = {}, ns:ToneHex("dim"), 0, 0
    for _, id in ipairs(plan.order) do
        local src = ns.MaterialSource and (select(2, pcall(ns.MaterialSource, id))) or nil
        local right
        if type(src) == "table" and Num(src.price) and src.price > 0 then
            total = total + src.price * plan.buy[id]
            right = ns:Coins(src.price * plan.buy[id]) .. "  " .. dim .. (ns.MaterialSourceText and ns.MaterialSourceText(src) or "") .. "|r"
        else
            unpriced = unpriced + 1
            right = dim .. ns:Tr("no price seen") .. "|r"
        end
        lines[#lines + 1] = { left = format("%d × %s", plan.buy[id], ItemName(id)), right = right }
    end
    if #lines == 0 then
        lines[1] = { left = #plan.steps == 0 and ns:Tr("Nothing queued on any character.") or (ns:SignalHex("good") .. ns:Tr("Nothing to buy: your characters hold all of it.") .. "|r"), wrap = true }
    else
        table.insert(lines, 1, { left = ns:AccentHex() .. ns:Tr("To buy") .. "|r", right = total > 0 and ns:Coins(total) or nil })
        if unpriced > 0 then lines[#lines + 1] = { left = dim .. ns:Tr("Search the auction house or visit a vendor for those with no price.") .. "|r", wrap = true } end
        lines[#lines + 1] = { left = " " }
        local text = ns.ShopListText16(plan, function(id) return ItemName(id) end)
        lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("Copy the list as text") .. "|r", click = function() ns:ShowCopyBox(text, ns:Tr("Copy with Ctrl+C, then paste it where you like.")) end }
    end
    ns:ShowList("ShopList16", "Shopping list", lines, "What all your crafting queues still need after every character's bags, bank and mail.", 500, 400)
    return true
end

------------------------------------------------------------------------------------------
-- The recipe finder
------------------------------------------------------------------------------------------
ns.RECIPE16_WORDS = { "Pattern", "Recipe", "Plans", "Formula", "Schematic", "Manual", "Design" }
-- What the player typed: an item id and a name to search with.
function ns.RecipeQuery16(text)
    text = Trim(text)
    if text == "" then return nil end
    local id = tonumber(text:match("item:(%d+)") or "")
    local name = text:match("|h%[(.-)%]|h") or (not id and text) or nil
    return id, name and name:lower() or nil
end
-- Where to learn it: trainers and vendors you have seen. Returns { { kind = "trainer"|"vendor"|"record", who, map, x, y, skill, cost } }.
function ns.RecipeWhere16(root, want)
    local out = {}
    if not want then return out end
    root = type(root) == "table" and root or {}
    for _, t in pairs(type(root.profTrainers) == "table" and root.profTrainers or {}) do
        for _, s in ipairs(type(t) == "table" and type(t.services) == "table" and t.services or {}) do
            if type(s) == "table" and Str(s.n) and s.n:lower():find(want, 1, true) then
                out[#out + 1] = { kind = "trainer", what = s.n, who = t.name, map = t.map, x = t.x, y = t.y, skill = Num(s.r), cost = Num(s.c) }
            end
        end
    end
    for _, rec in pairs(type(root.goldChars) == "table" and root.goldChars or {}) do
        for prof, p in pairs(type(rec) == "table" and type(rec.profLevel) == "table" and rec.profLevel or {}) do
            for name, t in pairs(type(p) == "table" and type(p.trainer) == "table" and p.trainer or {}) do
                if type(name) == "string" and name:lower():find(want, 1, true) and type(t) == "table" then
                    out[#out + 1] = { kind = "record", what = name, prof = prof, skill = Num(t.learn), cost = Num(t.cost) }
                end
            end
        end
    end
    local items = type(root.goldVendor) == "table" and type(root.goldVendor.items) == "table" and root.goldVendor.items or {}
    for id, e in pairs(items) do
        local n = type(e) == "table" and Str(e.name)
        if n then
            local low = n:lower()
            for _, w in ipairs(ns.RECIPE16_WORDS) do
                local word = ns:Tr(w):lower()
                if (low:find(word, 1, true) or low:find(w:lower(), 1, true)) and low:find(want, 1, true) then
                    local at = type(e.at) == "table" and e.at or {}
                    out[#out + 1] = { kind = "vendor", what = n, id = id, who = Str(at.name), map = Num(at.map), x = Num(at.x), y = Num(at.y), cost = Num(e.buy) }
                    break
                end
            end
        end
    end
    local seen, unique = {}, {}
    for _, w in ipairs(out) do
        local key = w.kind .. ":" .. tostring(w.who) .. ":" .. tostring(w.what)
        if not seen[key] then seen[key] = true; unique[#unique + 1] = w end
    end
    table.sort(unique, function(a, b) if a.kind ~= b.kind then return a.kind > b.kind end return (a.skill or 0) < (b.skill or 0) end)
    return unique
end
local function MapName(map)
    local info = Num(map) and C_Map and C_Map.GetMapInfo and Ask(C_Map.GetMapInfo, map)
    return type(info) == "table" and Str(info.name) or (Num(map) and tostring(map)) or "?"
end
function ns.RecipeFinderLines16(recipes, id, want, root)
    local lines, dim = {}, ns:ToneHex("dim")
    local makers = {}
    for _, r in ipairs(recipes) do
        if (id and r.out == id) or (want and r.name and r.name:lower():find(want, 1, true)) then makers[#makers + 1] = r end
    end
    if #makers > 0 then
        lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("Your characters who can make it") .. "|r" }
        for k, r in ipairs(makers) do
            if k > 20 then break end
            lines[#lines + 1] = { left = "  " .. tostring(r.name or ItemName(r.out)), right = tostring(NameOf(r.char)) .. (r.prof and (dim .. "  " .. r.prof .. "|r") or "") }
        end
        return lines
    end
    lines[#lines + 1] = { left = ns:Tr("None of your characters can make it yet."), wrap = true }
    local search = want or (id and ItemName(id):lower()) or nil
    local where = ns.RecipeWhere16(root, search)
    if #where == 0 then
        lines[#lines + 1] = { left = dim .. ns:Tr("Not seen at a trainer or a vendor yet: it may drop from monsters, come from a quest, or be sold at the auction house.") .. "|r", wrap = true }
        return lines
    end
    lines[#lines + 1] = { left = " " }
    lines[#lines + 1] = { left = ns:AccentHex() .. ns:Tr("Where to learn it") .. "|r" }
    for k, w in ipairs(where) do
        if k > 15 then break end
        local cost = w.cost and ("  " .. ns:Coins(w.cost)) or ""
        local skill = w.skill and ("  " .. dim .. format(ns:Tr("skill %d"), w.skill) .. "|r") or ""
        if w.kind == "trainer" then
            lines[#lines + 1] = { left = "  " .. format(ns:Tr("%s, a trainer in %s"), tostring(w.who), MapName(w.map)) .. ((Num(w.x) and Num(w.y)) and format(" (%.0f, %.0f)", w.x, w.y) or ""), right = tostring(w.what) .. skill .. cost }
        elseif w.kind == "vendor" then
            lines[#lines + 1] = { left = "  " .. format(ns:Tr("%s, a vendor in %s"), tostring(w.who or "?"), MapName(w.map)) .. ((Num(w.x) and Num(w.y)) and format(" (%.0f, %.0f)", w.x, w.y) or ""), right = tostring(w.what) .. cost }
        else
            lines[#lines + 1] = { left = "  " .. format(ns:Tr("A %s trainer teaches it"), tostring(w.prof)), right = tostring(w.what) .. skill .. cost }
        end
    end
    return lines
end
function ns:FindRecipe16(text)
    if not Need("recipeFinder16", "Recipe finder") then return false end
    local id, want = ns.RecipeQuery16(text)
    if not (id or want) then ns:Print("Name the item, or shift-click it: /fgui findrecipe Bolt of Silk Cloth."); return false end
    local lines = ns.RecipeFinderLines16(ns.CraftRecipes16(Root()), id, want, Root())
    ns:ShowList("RecipeFinder16", "Recipe finder", lines, "From each character's profession windows, and the trainers and vendors you have visited.", 520, 360)
    return true
end

------------------------------------------------------------------------------------------
-- Craft requests: ns.root.craftRequests16 = { { item, name, n, from, to (nil: whoever can), at } }, at most 40.
------------------------------------------------------------------------------------------
ns.REQUEST16 = { keep = 40 }
-- "Bolt of Silk Cloth 4 for Ilsa" -> query text, n, name asked (lower case) or nil.
function ns.RequestArgs16(text)
    text = Trim(text)
    local rest, to = text:match("^(.-)%s+for%s+(%S+)$")
    if not rest then rest = text end
    local q, n = rest:match("^(.-)%s+(%d+)$")
    if not q then q, n = rest, nil end
    return Trim(q), tonumber(n) or 1, to and to:lower() or nil
end
function ns.RequestAdd16(list, req)
    if type(list) ~= "table" or type(req) ~= "table" then return false end
    for _, r in ipairs(list) do
        if r.item == req.item and r.from == req.from and r.to == req.to then r.n = min(999, (Num(r.n) or 0) + req.n); return true end
    end
    if #list >= ns.REQUEST16.keep then return false end
    list[#list + 1] = req
    return true
end
-- The requests for `me`: those to me, and those to anyone that I can make (canMake(item) -> true).
function ns.RequestsFor16(list, me, canMake)
    local out = {}
    for k, r in ipairs(type(list) == "table" and list or {}) do
        if type(r) == "table" and r.from ~= me and (r.to == me or (r.to == nil and canMake(r.item))) then out[#out + 1] = { k = k, r = r } end
    end
    return out
end
local function Requests(create)
    local root = Root()
    if not root then return nil end
    if type(root.craftRequests16) ~= "table" then
        if not create then return nil end
        root.craftRequests16 = {}
    end
    return root.craftRequests16
end
local function CharByName(name)
    local root = Root()
    for key, c in pairs(root and type(root.alts) == "table" and root.alts or {}) do
        if type(c) == "table" and Str(c.name) and c.name:lower() == name then return key end
    end
end
local function ItemFrom(text)
    local id, want = ns.RecipeQuery16(text)
    if id then return id end
    if want and C_Item and C_Item.GetItemInfoInstant then
        local got = Num((Ask(C_Item.GetItemInfoInstant, text)))
        if got then return got end
    end
    for _, r in ipairs(ns.CraftRecipes16(Root())) do
        if want and r.out and r.name and r.name:lower() == want then return r.out end
    end
end
function ns:RequestCommand16(text)
    if not Need("craftRequests16", "Craft requests between my characters") then return false end
    local q, n, toName = ns.RequestArgs16(text)
    if q == "" then return ns:ShowRequests16() end
    local item = ItemFrom(q)
    if not item then ns:Print("Not an item the game knows yet: shift-click it into the line instead."); return false end
    local to
    if toName then
        to = CharByName(toName)
        if not to then ns:Print("No character of yours by that name: /fgui alts lists them."); return false end
    else
        local maker = ns.CraftMakers16(ns.CraftRecipes16(Root()), item)[1]
        to = maker and maker.char or nil
    end
    local req = { item = item, name = ItemName(item), n = max(1, min(999, floor(n))), from = ns:CharKey(), to = to, at = time and time() or 0 }
    if not ns.RequestAdd16(Requests(true), req) then ns:Print("The request list is full: mark some done in /fgui requests."); return false end
    ns:Print("Asked: %d × %s, for %s. They see it at their bank or mailbox.", req.n, req.name, to and NameOf(to) or ns:Tr("whoever can make it"))
    return true
end
local function CanMake(item)
    local me = ns:CharKey()
    for _, r in ipairs(ns.CraftMakers16(ns.CraftRecipes16(Root()), item, me)) do if r.char == me then return true end end
    return false
end
function ns:ShowRequests16()
    if not Need("craftRequests16", "Craft requests between my characters") then return false end
    local list = Requests(false) or {}
    local me, dim = ns:CharKey(), ns:ToneHex("dim")
    local function Draw()
        local lines = {}
        for k, r in ipairs(list) do
            local text = format("%d × %s", Num(r.n) or 1, tostring(r.name or ItemName(r.item)))
            local who = format(ns:Tr("%s asks %s"), r.from == me and ns:Tr("you") or tostring(NameOf(r.from)), r.to == me and ns:Tr("you") or (r.to and tostring(NameOf(r.to)) or ns:Tr("whoever can make it")))
            local line = ns.ConfirmLine(text .. "  " .. dim .. who .. "|r", ns:AccentHex() .. ns:Tr("Click again to mark it done") .. "|r",
                function() table.remove(list, k) end, Draw)
            lines[#lines + 1] = line
        end
        if #lines == 0 then lines[1] = { left = ns:Tr("No requests. On an alt, /fgui request Bolt of Silk Cloth 4 for Ilsa asks your crafter."), wrap = true } end
        ns:ShowList("CraftRequests16", "Craft requests", lines, "Notes between your characters: nothing is mailed or made for you. Click a request twice when it is done.", 500, 340)
    end
    Draw()
    return true
end
ns:NewModule("craftRequests16", function()
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "BANKFRAME_OPENED", "MAIL_SHOW" }) do pcall(ev.RegisterEvent, ev, e) end
    local toldAt = 0
    ev:SetScript("OnEvent", ns:Guard("Craft requests", function()
        local list = Requests(false)
        if not list or #list == 0 then return end
        local now = (Num((Ask(GetTime))) or 0)
        if now - toldAt < 300 then return end                  -- (once in five minutes, however many visits)
        local mine = ns.RequestsFor16(list, ns:CharKey(), CanMake)
        if #mine == 0 then return end
        toldAt = now
        local parts = {}
        for k, m in ipairs(mine) do
            if k > 4 then parts[#parts + 1] = "..."; break end
            parts[#parts + 1] = format(ns:Tr("%d × %s for %s"), Num(m.r.n) or 1, tostring(m.r.name or ItemName(m.r.item)), tostring(NameOf(m.r.from)))
        end
        ns:Print("Craft requests for you: %s. /fgui requests lists them.", table.concat(parts, ", "))
    end))
end)

------------------------------------------------------------------------------------------
-- Profession milestones
------------------------------------------------------------------------------------------
ns.PROF16_RANKS = {
    { name = "Journeyman", need = 50, level = 10, cap = 150 },
    { name = "Expert", need = 125, level = 20, cap = 225 },
    { name = "Artisan", need = 200, level = 35, cap = 300 },
}
-- The next rank for a skill and its cap: the rank, how far, and whether the level is there. nil: at the top.
function ns.ProfNextRank16(skill, cap, level)
    skill, cap = Num(skill) or 0, Num(cap) or 75
    for _, r in ipairs(ns.PROF16_RANKS) do
        if r.cap > cap then
            return { name = r.name, need = r.need, cap = r.cap, left = max(0, r.need - skill), level = r.level, levelOk = (Num(level) or 0) >= r.level }
        end
    end
    return nil
end
-- The recipes ahead from a trainer's list (ProfLevelRecords: trainer[name] = { learn, cost, out }): the next `most` by skill.
function ns.ProfAhead16(trainer, skill, most)
    local out = {}
    for name, t in pairs(type(trainer) == "table" and trainer or {}) do
        if type(name) == "string" and type(t) == "table" and Num(t.learn) and t.learn > (Num(skill) or 0) then out[#out + 1] = { name = name, learn = t.learn, cost = Num(t.cost) } end
    end
    table.sort(out, function(a, b) if a.learn ~= b.learn then return a.learn < b.learn end return a.name < b.name end)
    for k = (most or 5) + 1, #out do out[k] = nil end
    return out
end
local function MyProfessions()
    local out = {}
    if type(GetProfessions) == "function" and type(GetProfessionInfo) == "function" then
        local list = { pcall(GetProfessions) }
        if list[1] then
            for k = 2, 6 do
                local index = Num(list[k])
                if index then
                    local name, _, rank, maxRank = Ask(GetProfessionInfo, index)
                    if Str(name) and Num(rank) then out[#out + 1] = { name = name, skill = rank, max = Num(maxRank) or 75 } end
                end
            end
        end
    end
    if #out == 0 then
        local root = Root()
        local me = root and type(root.alts) == "table" and root.alts[ns:CharKey()]
        for _, p in ipairs(type(me) == "table" and type(me.professions) == "table" and me.professions or {}) do
            if type(p) == "table" and Str(p.name) and Num(p.skill) then out[#out + 1] = { name = p.name, skill = p.skill, max = Num(p.max) or 75 } end
        end
    end
    return out
end
function ns.ProfMilestoneLines16(profs, records, level)
    local lines, dim = {}, ns:ToneHex("dim")
    if #profs == 0 then return { { left = ns:Tr("No profession on this character yet."), wrap = true } } end
    for _, p in ipairs(profs) do
        lines[#lines + 1] = { left = ns:AccentHex() .. p.name .. "|r", right = format("%d / %d", p.skill, p.max) }
        local nextRank = ns.ProfNextRank16(p.skill, p.max, level)
        local rec = type(records) == "table" and records[p.name] or nil
        if nextRank then
            local cost
            for _, r in ipairs(type(rec) == "table" and type(rec.ranks) == "table" and rec.ranks or {}) do
                if type(r) == "table" and Str(r.name) and r.name:lower():find(ns:Tr(nextRank.name):lower(), 1, true) then cost = Num(r.cost) end
            end
            local text
            if nextRank.left > 0 then text = format(ns:Tr("%s at skill %d: %d to go. It raises your limit to %d."), ns:Tr(nextRank.name), nextRank.need, nextRank.left, nextRank.cap)
            else text = format(ns:Tr("%s is ready to learn at a trainer. It raises your limit to %d."), ns:Tr(nextRank.name), nextRank.cap) end
            lines[#lines + 1] = { left = "  " .. text, right = cost and ns:Coins(cost) or nil, wrap = true }
            if not nextRank.levelOk then lines[#lines + 1] = { left = "  " .. ns:SignalHex("warn") .. format(ns:Tr("It needs character level %d."), nextRank.level) .. "|r" } end
        elseif p.skill >= p.max then
            lines[#lines + 1] = { left = "  " .. ns:SignalHex("good") .. ns:Tr("At the top: nothing more to learn.") .. "|r" }
        end
        local ahead = ns.ProfAhead16(type(rec) == "table" and rec.trainer, p.skill, 5)
        if #ahead > 0 then
            lines[#lines + 1] = { left = "  " .. ns:Tr("Next recipes from a trainer:") }
            for _, a in ipairs(ahead) do lines[#lines + 1] = { left = "    " .. a.name, right = format(ns:Tr("skill %d"), a.learn) .. (a.cost and ("  " .. ns:Coins(a.cost)) or "") } end
        elseif rec == nil then
            lines[#lines + 1] = { left = "  " .. dim .. ns:Tr("Open this profession and visit its trainer once to see the recipes ahead.") .. "|r", wrap = true }
        end
        lines[#lines + 1] = { left = " " }
    end
    lines[#lines + 1] = { left = dim .. ns:Tr("First Aid, Cooking and Fishing: the higher ranks may come from a book or a quest instead.") .. "|r", wrap = true }
    return lines
end
function ns:ShowProfMilestones16()
    if not Need("profMilestones16", "Profession milestones") then return false end
    local records = ns.ProfLevelStore and ns.ProfLevelStore(false) or nil
    local lines = ns.ProfMilestoneLines16(MyProfessions(), records, Num((Ask(UnitLevel, "player"))))
    ns:ShowList("ProfMilestones16", "Profession milestones", lines, "Your next rank and what it opens, from the trainers you have visited.", 500, 400)
    return true
end

if type(ns.toolCommands) == "table" then
    local cmds = ns.toolCommands
    if cmds.craftplan == nil then cmds.craftplan = function() return ns:ShowCraftPlan16() end end
    if cmds.shoplist == nil then cmds.shoplist = function() return ns:ShowShopList16() end end
    if cmds.findrecipe == nil then cmds.findrecipe = function(t) return ns:FindRecipe16(t) end end
    if cmds.request == nil then cmds.request = function(t) return ns:RequestCommand16(t) end end
    if cmds.requests == nil then cmds.requests = function() return ns:ShowRequests16() end end
    if cmds.profnext == nil then cmds.profnext = function() return ns:ShowProfMilestones16() end end
end
