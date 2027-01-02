-- (16.0, batch F) The Workbench pack's crafting extras: the crafting plan, the shopping list, the recipe finder, craft
-- requests, profession milestones and the gatherer's route.
local count = 0
local function test(name, fn) fn(); count = count + 1; print("PASS workbench16: " .. name) end
format = string.format
date = os.date
time = os.time
GetTime = function() return 1000 end
local frames = {}
CreateFrame = function()
    local f = { events = {} }
    function f.RegisterEvent(self, e) self.events[e] = true end
    function f.SetScript(self, k, fn) self[k] = fn end
    frames[#frames + 1] = f
    return f
end
InCombatLockdown = function() return false end
local printed, shown, copied = {}, {}, {}
local ns = { modules = {}, db = {}, root = {} }
_G.FantasyGlassUI = ns
function ns:IsSecret(v) return type(v) == "table" and v.secret == true end
function ns:Tr(t) return t end
function ns:TrN(n, one, many) return n == 1 and one or many end
function ns:NewModule(key, fn) self.modules[#self.modules + 1] = { key = key, fn = fn } end
function ns:Guard(_, fn) return fn end
function ns:Coins(c) return tostring(c) .. "c" end
function ns:SignalHex() return "|cff00ff00" end
function ns:ToneHex() return "|cff888888" end
function ns:AccentHex() return "|cff3399ff" end
local me = "Ilsa - Realm"
function ns:CharKey() return me end
function ns:Print(msg, ...) printed[#printed + 1] = select("#", ...) > 0 and format(msg, ...) or msg end
function ns:ShowList(key, title, lines) shown[#shown + 1] = { key = key, title = title, lines = lines }; return {} end
function ns:ShowCopyBox(text) copied[#copied + 1] = text end
function ns:Every() end
function ns.Trim(s) return (tostring(s or ""):gsub("^%s+", ""):gsub("%s+$", "")) end
function ns.Yes(v) return v == true end
function ns.ConfirmLine(label, _, fn) return { left = label, click = fn } end
local names = { [2589] = "Linen Cloth", [2996] = "Bolt of Linen Cloth", [2320] = "Coarse Thread", [2575] = "Brown Linen Shirt" }
function ns:GetItemInfo(id) return names[id] end
ns.toolCommands = {}
for _, f in ipairs({ "Crafting16.lua", "Gathering16.lua" }) do assert(loadfile("FantasyGlassUI_Workbench/" .. f))() end
local function Module(key) for _, m in ipairs(ns.modules) do if m.key == key then return m end end end

test("the switches are off in Core, listed as the Workbench's, and the pack says it is loaded", function()
    local core = io.open("FantasyGlassUI/Core.lua"):read("*a")
    for _, key in ipairs({ "craftPlan16", "shopList16", "recipeFinder16", "gatherRoute16", "craftRequests16", "profMilestones16" }) do
        assert(core:find("\n    " .. key .. "%s*= false,"), key)
        assert(core:find(key .. " = true", 1, true), key .. " in workbenchKeys16")
    end
    assert(ns.workbenchReady16 == true and Module("craftRequests16") and Module("gatherRoute16"))
    local toc = io.open("FantasyGlassUI_Workbench/FantasyGlassUI_Workbench.toc"):read("*a")
    assert(toc:find("Crafting16.lua\nGathering16.lua\n$"), "Gathering16.lua is the pack's last file")
    for _, w in ipairs({ "craftplan", "shoplist", "findrecipe", "request", "requests", "profnext", "gatherroute" }) do assert(ns.toolCommands[w], w) end
end)

local root = {
    goldChars = {
        ["Ilsa - Realm"] = { craftQueue = { { recipe = 3915, n = 2, name = "Brown Linen Shirt" } },
            recipes = { [3915] = { name = "Brown Linen Shirt", out = 2575, nMin = 1, reagents = { { id = 2996, need = 3 }, { id = 2320, need = 1 } } } } },
        ["Bram - Realm"] = { profLevel = { Tailoring = { recipes = { [2963] = { name = "Bolt of Linen Cloth", out = 2996, known = true, reagents = { { id = 2589, need = 2 } } },
            [9999] = { name = "Unknown Robe", out = 1, known = false } },
            trainer = { ["Heavy Linen Gloves"] = { learn = 35, cost = 100 }, ["Linen Belt"] = { learn = 15, cost = 50 } } } } },
    },
    crafts = { ["Bram - Realm"] = { Tailoring = { [2963] = { n = "Bolt of Linen Cloth", i = 2996 } } } },
    alts = { ["Bram - Realm"] = { name = "Bram" }, ["Ilsa - Realm"] = { name = "Ilsa" } },
}
local held = { [2996] = { ["Ilsa - Realm"] = 1 }, [2589] = { ["Bram - Realm"] = 12 } }
local function Holders(id)
    local by, sum = {}, 0
    for k, n in pairs(held[id] or {}) do by[k] = n; sum = sum + n end
    return by, sum
end

test("every recipe, from the three records, once each", function()
    local list = ns.CraftRecipes16(root)
    assert(#list == 2, #list)
    local bolt = ns.CraftMakers16(list, 2996)[1]
    assert(bolt.char == "Bram - Realm" and bolt.prof == "Tailoring" and bolt.reagents[1].id == 2589)
    assert(#ns.CraftMakers16(list, 1) == 0)                -- (a recipe not learned is not one)
end)

test("the plan makes what a later step needs first, takes what is held, and buys the rest", function()
    local plan = ns.CraftPlan16(ns.CraftQueues16(root), ns.CraftRecipes16(root), Holders)
    assert(#plan.steps == 2)
    local sub, shirt = plan.steps[1], plan.steps[2]
    assert(sub.sub and sub.char == "Bram - Realm" and sub.n == 5 and sub.needs[1].need == 10 and sub.needs[1].held[1].n == 10)
    assert(shirt.char == "Ilsa - Realm" and shirt.n == 2)
    local bolts = shirt.needs[1]
    assert(bolts.need == 6 and bolts.held[1].char == "Ilsa - Realm" and bolts.held[1].n == 1 and bolts.step == 1)
    assert(shirt.needs[2].buy == 2 and plan.buy[2320] == 2 and #plan.order == 1)
    local lines = ns.CraftPlanLines16(plan, function(k) return k:match("^(%S+)") end)
    assert(lines[1].left:find("Bram: make 5", 1, true), lines[1].left)
    assert(ns.ShopListText16(plan, function(id) return names[id] end) == "Shopping list: 2 Coarse Thread")
    -- nothing queued
    assert(#ns.CraftPlan16({}, {}, Holders).steps == 0)
end)

test("the shopping list and the plan need their switches", function()
    ns.root = root
    assert(ns:ShowCraftPlan16() == false and printed[#printed]:find("Crafting plan for all my characters", 1, true))
    ns.db.craftPlan16, ns.db.shopList16 = true, true
    assert(ns:ShowCraftPlan16() == true and shown[#shown].key == "CraftPlan16")
    assert(ns:ShowShopList16() == true and shown[#shown].key == "ShopList16")
    local copyLine
    for _, l in ipairs(shown[#shown].lines) do if l.click then copyLine = l end end
    copyLine.click()
    assert(copied[#copied]:find("Coarse Thread", 1, true))
end)

test("the recipe finder: who can make it, else where to learn it", function()
    assert(select(1, ns.RecipeQuery16("|cff1eff00|Hitem:2996::::|h[Bolt of Linen Cloth]|h|r")) == 2996)
    assert(select(2, ns.RecipeQuery16("Linen Belt")) == "linen belt")
    assert(ns.RecipeQuery16("  ") == nil)
    local r = { profTrainers = { ["Jane@1429"] = { name = "Jane", map = 1429, x = 40, y = 50, services = { { n = "Linen Belt", r = 15, c = 50 } } } },
                goldVendor = { items = { [6270] = { name = "Pattern: Blue Linen Vest", buy = 200, at = { name = "Drake", map = 1436, x = 1, y = 2 } } } },
                goldChars = root.goldChars }
    local where = ns.RecipeWhere16(r, "linen belt")
    assert(#where == 2 and where[1].kind == "trainer" and where[2].kind == "record", where[1] and where[1].kind)
    local vest = ns.RecipeWhere16(r, "blue linen vest")
    assert(#vest == 1 and vest[1].kind == "vendor" and vest[1].who == "Drake")
    local lines = ns.RecipeFinderLines16(ns.CraftRecipes16(root), 2996, nil, r)
    assert(lines[1].left:find("can make it", 1, true) and lines[2].right:find("Bram", 1, true))
    local none = ns.RecipeFinderLines16({}, nil, "linen belt", r)
    assert(none[1].left:find("None of your characters", 1, true) and #none >= 4)
end)

test("craft requests: parse, merge, and who sees them", function()
    local q, n, to = ns.RequestArgs16("Bolt of Linen Cloth 4 for Bram")
    assert(q == "Bolt of Linen Cloth" and n == 4 and to == "bram")
    q, n, to = ns.RequestArgs16("Bolt of Linen Cloth")
    assert(q == "Bolt of Linen Cloth" and n == 1 and to == nil)
    local list = {}
    assert(ns.RequestAdd16(list, { item = 2996, n = 2, from = "A", to = "B" }))
    assert(ns.RequestAdd16(list, { item = 2996, n = 3, from = "A", to = "B" }) and #list == 1 and list[1].n == 5)
    ns.RequestAdd16(list, { item = 1, n = 1, from = "C" })
    ns.RequestAdd16(list, { item = 2, n = 1, from = "B", to = "A" })
    local forB = ns.RequestsFor16(list, "B", function(item) return item == 1 end)
    assert(#forB == 2 and forB[1].r.item == 2996 and forB[2].r.item == 1)
    assert(#ns.RequestsFor16(list, "B", function() return false end) == 1)
    -- an alt asks; the crafter is told at the bank
    ns.db.craftRequests16 = true
    ns.root = root
    root.craftRequests16 = nil
    assert(ns:RequestCommand16("|Hitem:2996::|h[Bolt of Linen Cloth]|h 4") == true)
    assert(root.craftRequests16[1].to == "Bram - Realm" and root.craftRequests16[1].n == 4)
    Module("craftRequests16").fn()
    local f = frames[#frames]
    me = "Bram - Realm"
    f.OnEvent(f, "BANKFRAME_OPENED")
    assert(printed[#printed]:find("Craft requests for you", 1, true), printed[#printed])
    me = "Ilsa - Realm"
end)

test("profession milestones: the next rank and the recipes ahead", function()
    local r = ns.ProfNextRank16(42, 75, 12)
    assert(r.name == "Journeyman" and r.left == 8 and r.cap == 150 and r.levelOk)
    assert(ns.ProfNextRank16(130, 150, 15).name == "Expert" and ns.ProfNextRank16(130, 150, 15).levelOk == false)
    assert(ns.ProfNextRank16(300, 300, 60) == nil)
    local ahead = ns.ProfAhead16(root.goldChars["Bram - Realm"].profLevel.Tailoring.trainer, 10, 5)
    assert(#ahead == 2 and ahead[1].name == "Linen Belt")
    local lines = ns.ProfMilestoneLines16({ { name = "Tailoring", skill = 10, max = 75 } }, root.goldChars["Bram - Realm"].profLevel, 5)
    assert(#lines >= 5)
end)

test("the gatherer's route: only what your skill gathers, and a loop without crossings", function()
    local nodes = { { name = "Peacebloom", x = 10, y = 10, skill = 182 }, { name = "Peacebloom", x = 10.2, y = 10.1, skill = 182 },
                    { name = "Briarthorn", x = 20, y = 20, skill = 182 }, { name = "Copper Vein", x = 30, y = 30, skill = 186 },
                    { name = "Strange Herb", x = 40, y = 40, skill = 182 } }
    local spots = ns.GatherSpots16(nodes, { [182] = 50 })
    assert(#spots == 2 and spots[1].name == "Peacebloom" and spots[2].name == "Strange Herb" and spots[2].need == nil)
    local square = { { x = 0, y = 0 }, { x = 10, y = 10 }, { x = 10, y = 0 }, { x = 0, y = 10 } }
    local order, length = ns.GatherLoop16(square, { x = 0, y = 1 })
    assert(order[1] == 1 and math.abs(length - 40) < 1e-6, length)
    local pts = {}
    for k = 1, 12 do pts[k] = { x = math.cos(k * 2.4) * 30 + 50, y = math.sin(k * 2.4) * 30 + 50 } end
    local o2 = ns.GatherLoop16(pts)
    local seen = {}
    for _, k in ipairs(o2) do assert(not seen[k]); seen[k] = true end
    assert(#o2 == 12)
    assert(#ns.GatherLoop16({}) == 0)
    assert(ns:GatherRoute16("") == false)                    -- (off as it comes)
end)

test("every player-facing string of the Workbench extras is translated", function()
    FantasyGlassUI = { locales = {} }
    for l in io.lines("FantasyGlassUI_Locales/FantasyGlassUI_Locales.toc") do
        local f = l:gsub("%s+$", "")
        if f:match("%.lua$") then assert(loadfile((("FantasyGlassUI_Locales/" .. f):gsub("\\", "/"))))() end
    end
    local L = FantasyGlassUI.locales
    FantasyGlassUI = ns
    local missing = {}
    for _, file in ipairs({ "FantasyGlassUI_Workbench/Crafting16.lua", "FantasyGlassUI_Workbench/Gathering16.lua" }) do
        local text = io.open(file):read("*a"):gsub("%-%-[^\n]*", "")
        for _, pat in ipairs({ 'ns:Tr%("(.-)"%)', 'ns:Print%("(.-)"[,%)]', 'ns:TrN%([^,]+, "(.-)", "', 'ns:TrN%([^,]+, ".-", "(.-)"%)', 'Need%("%w+", "(.-)"%)' }) do
            for raw in text:gmatch(pat) do
                local key = raw:gsub('\\"', '"')
                for _, lang in ipairs({ "deDE", "frFR", "esES", "ruRU", "ptBR", "itIT", "koKR", "zhCN" }) do
                    if type(L[lang][key]) ~= "string" or L[lang][key] == "" then missing[#missing + 1] = lang .. ": " .. key end
                end
            end
        end
    end
    assert(#missing == 0, table.concat(missing, "\n", 1, math.min(#missing, 10)))
end)
print(("workbench 16.0 extras: %d passed"):format(count))
