local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- (16.0, batch E) The ways in to the planner's and gold folder's 16.0 pages, and their two small recorders. They
-- answer before a folder is loaded: each command loads its folder (never in a fight), and the folder's file does
-- the work (FantasyGlassUI_Gold/Gold16.lua, FantasyGlassUI_Planner/Planner16.lua).
--   /fgui goldplan [hours], bankworth, farmspots [note <text>|clear], craftcost [name], markettime,
--   goldby <gold> <date|days>, priceage [days|on|off], vendorfinds; /fgui guide groupcode, skips, planvs, nextlevel, comparezones (Folders.lua).
--   * Level-up preview (ns.db.plannerNextTrain, off as it comes): your class trainer's list as you open it, kept per
--     character (ns.root.trainList16), and at each level up one line with what the trainer now teaches you.
--   * Check materials before crafting (ns.db.goldReagentCheck, off as it comes): one line as a profession window
--     opens when some of its recipes cost more in materials than they sell for.
-- Nothing here learns, buys or crafts for you.
------------------------------------------------------------------------------------------
local floor = math.floor

local function Num(v)
    if Secret(v) or type(v) ~= "number" or v ~= v or v == math.huge or v == -math.huge then return nil end
    return v
end
local function Str(v)
    if Secret(v) or type(v) ~= "string" or v == "" then return nil end
    return v
end
local function Fighting()
    local ok, v = pcall(InCombatLockdown)
    return ok and ns.Yes(v)
end

------------------------------------------------------------------------------------------
-- The gold commands
------------------------------------------------------------------------------------------
local function Gold(fn)
    return function(t)
        if Fighting() then ns:Print("Not during a fight: try again when it is over."); return false end
        if not (ns:LoadGold() and type(ns[fn]) == "function") then return false end
        return ns[fn](ns, t)
    end
end
ns.PACKS16E_GOLD = {
    { "goldplan", "ShowGoldPlan16", "/fgui goldplan [hours]", "this week's three best gold activities for your professions, prices and play time" },
    { "bankworth", "ShowBankWorth16", "/fgui bankworth", "every character's bank by worth, with Sell now, Hold or Vendor it" },
    { "farmspots", "ShowFarmSpots16", "/fgui farmspots [note <text>|clear]", "your farming and gathering spots by gold an hour, with your notes" },
    { "craftcost", "ShowCraftCost16", "/fgui craftcost [name]", "what each recipe's materials cost against what it sells for" },
    { "markettime", "ShowMarketTiming16", "/fgui markettime", "the weekdays prices ran highest, from your own scans" },
    { "goldby", "GoldByCommand", "/fgui goldby <gold> <date|days>", "a gold goal with a date, and what to put aside each week (clear: away)" },
    { "priceage", "PriceAgeCommand16", "/fgui priceage [days|on|off]", "how old this auction house's prices are; days: leave out gold ideas from prices older than that" },
    { "vendorfinds", "ShowVendorFinds16", "/fgui vendorfinds", "vendor items in limited supply worth reselling at the auction house" },
}
ns.PACKS16E_GUIDE = {
    { "/fgui guide groupcode [add <code>|clear]", "a short code of your quests to share by hand; friends' codes plan a route you can all do" },
    { "/fgui guide skips", "the quests you skipped, with the reason you chose for each" },
    { "/fgui guide planvs [today]", "the pace your plans expected against the pace you made, and where time went" },
    { "/fgui guide nextlevel", "what your class trainer teaches at your next level, and the trainer on your route" },
    { "/fgui guide comparezones [zone] / [zone]", "two zones side by side: quests, travel and your experience an hour" },
}
function ns.Packs16EAddCommands(cmds, help, reserved)
    local added = 0
    if type(cmds) ~= "table" then return added end
    for _, c in ipairs(ns.PACKS16E_GOLD) do
        if cmds[c[1]] == nil and not (reserved and reserved(c[1])) then
            cmds[c[1]] = Gold(c[2])
            added = added + 1
            if type(help) == "table" then help[#help + 1] = { c[3], c[4] } end
        end
    end
    if type(help) == "table" then for _, h in ipairs(ns.PACKS16E_GUIDE) do help[#help + 1] = { h[1], h[2] } end end
    return added
end
if type(ns.toolCommands) == "table" then
    local C = ns.commandRegistry
    ns.Packs16EAddCommands(ns.toolCommands, ns.helpLines,
        C and C.reservedWord and function(w) return C.reservedWord(w) and true or false end)
    if C and C.changed then pcall(C.changed) end
end

------------------------------------------------------------------------------------------
-- Level-up preview: the class trainer's list (ns.db.plannerNextTrain)
------------------------------------------------------------------------------------------
local CATEGORY = { available = true, unavailable = true, used = true }
-- One trainer line read the way either client gives it: name, rank, category.
function ns.TrainerLine16(name, a, b)
    name = Str(name)
    if not name then return nil end
    if CATEGORY[a] then return name, nil, a end                       -- (name, category)
    return name, Str(a), CATEGORY[b] and b or nil                     -- (name, rank, category)
end
-- The trainer window's list: { { n, r, l, c } }, or nil (a profession trainer, or nothing readable).
function ns.ReadTrainer16()
    if type(GetNumTrainerServices) ~= "function" or type(GetTrainerServiceInfo) ~= "function" then return nil end
    if type(IsTradeskillTrainer) == "function" then
        local ok, trade = pcall(IsTradeskillTrainer)
        if not ok or ns.Yes(trade) then return nil end
    end
    local okN, n = pcall(GetNumTrainerServices)
    n = okN and Num(n) or 0
    local list = {}
    for i = 1, math.min(n, 300) do
        local ok, name, a, b = pcall(GetTrainerServiceInfo, i)
        if ok then
            local nm, rank, cat = ns.TrainerLine16(name, a, b)
            local level
            if nm and type(GetTrainerServiceLevelReq) == "function" then
                local okL, l = pcall(GetTrainerServiceLevelReq, i)
                level = okL and Num(l) or nil
            end
            if nm and level then list[#list + 1] = { n = nm:sub(1, 80), r = rank and rank:sub(1, 40) or nil, l = floor(level), c = cat } end
        end
    end
    return #list > 0 and list or nil
end
-- What the trainer teaches at `level`, as names (the highest rank of each).
function ns.TrainerNamesAt16(list, level)
    local seen, out = {}, {}
    for _, s in ipairs(type(list) == "table" and list or {}) do
        if type(s) == "table" and s.l == level and Str(s.n) and not seen[s.n] then seen[s.n] = true; out[#out + 1] = s.n end
    end
    table.sort(out)
    return out
end
ns:NewModule("plannerNextTrain", function()
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "TRAINER_SHOW")
    pcall(ev.RegisterEvent, ev, "TRAINER_UPDATE")
    pcall(ev.RegisterEvent, ev, "PLAYER_LEVEL_UP")
    local pending = false
    ev:SetScript("OnEvent", ns:Guard("Level-up preview", function(_, event, level)
        if event == "PLAYER_LEVEL_UP" then
            local store = type(ns.root) == "table" and type(ns.root.trainList16) == "table" and ns.root.trainList16[ns:CharKey()] or nil
            level = Num(level)
            if not (level and type(store) == "table") then return end
            local names = ns.TrainerNamesAt16(store.list, level)
            if #names > 0 then ns:Print("Level %d: your class trainer now teaches %s.", level, table.concat(names, ", ")) end
            return
        end
        if pending then return end
        pending = true
        ns:After(0.5, function()
            pending = false
            if Fighting() then return end
            local list = ns.ReadTrainer16()
            if not list or type(ns.root) ~= "table" then return end
            ns.root.trainList16 = type(ns.root.trainList16) == "table" and ns.root.trainList16 or {}
            local okL, lv = pcall(UnitLevel, "player")
            ns.root.trainList16[ns:CharKey()] = { at = time(), level = okL and Num(lv) or nil, list = list }
        end)
    end))
end)

------------------------------------------------------------------------------------------
-- Check materials before crafting (ns.db.goldReagentCheck)
------------------------------------------------------------------------------------------
ns:NewModule("goldReagentCheck", function()
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "TRADE_SKILL_SHOW")
    pcall(ev.RegisterEvent, ev, "CRAFT_SHOW")                        -- (Enchanting's window in Classic)
    local lastSaid = 0
    ev:SetScript("OnEvent", ns:Guard("Check materials before crafting", function()
        if not (ns.db and ns.db.goldReagentCheck) then return end          -- (switched off since: nothing, the gold pack not loaded)
        ns:After(1, function()
            if Fighting() or not (ns.db and ns.db.goldReagentCheck) then return end
            local okT, now = pcall(GetTime)
            now = okT and Num(now) or 0
            if now - lastSaid < 300 then return end                    -- (once in five minutes at most)
            if not (ns:LoadGold(true) and ns.CraftCostLine16) then return end
            local line = ns.CraftCostLine16()
            if line then lastSaid = now; ns:Print(line) end
        end)
    end))
end)
