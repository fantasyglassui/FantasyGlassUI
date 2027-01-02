-- (16.0, batch C) Ideas 8, 9, 10, 11 and 14: spell school colors, nameplate stacking by place, the clean screen,
-- the low health edge and the game's sound cues; and the settings, feature list and translations for batch C.
-- Plain Lua with stubs; errors on failure.
local function read(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local function test(name, fn) fn(); print("PASS 16.0 C combat: " .. name) end

local clock = 50
_G.GetTime = function() return clock end
local function frame()
    local f = {}
    function f.RegisterEvent() end
    function f.UnregisterAllEvents() end
    function f.SetScript(self, _, fn) self.script = fn end
    return f
end
_G.CreateFrame = function() return frame() end
local modules = {}
local ns = { db = {}, root = {} }
function ns:IsSecret(v) return type(v) == "table" and v.secret == true end
function ns:Guard(_, fn) return fn end
function ns:NewModule(key, fn, req) modules[key] = { fn = fn, req = req } end
function ns:After(_, fn) fn() end
function ns.CastReadableColor(r, g, b) local s = math.min(1, 0.76 / math.max(r, g, b)); return r * s, g * s, b * s end
_G.C_Spell = { GetSpellName = function(id) return ({ [133] = "Fireball", [116] = "Frostbolt", [585] = "Smite" })[id] end }
assert(loadfile("FantasyGlassUI/Combat16C.lua"))("FantasyGlassUI", ns)

test("spell schools: by id and by name (every rank), unknown or hidden keeps the theme's color, colors kept readable", function()
    assert(ns.SpellSchool16(133) == "fire" and ns.SpellSchool16("Fireball") == "fire")
    assert(ns.SpellSchool16("Frostbolt") == "frost" and ns.SpellSchool16(585) == "holy")
    assert(ns.SpellSchool16(24275) == "holy", "Hammer of Wrath is holy, not fire")
    assert(ns.SpellSchool16("Hearthstone") == nil and ns.SpellSchool16({ secret = true }) == nil and ns.SpellSchool16(nil) == nil)
    local r, g, b = ns.SchoolColor16("fire")
    assert(r and math.max(r, g, b) <= 0.76 + 1e-9, "no channel past the cast bar's readable peak")
    assert(ns.SchoolColor16(nil) == nil and ns.SchoolColor16("plasma") == nil)
    assert(modules.castSchool16 and modules.castSchool16.req[1] == "playerCast")
    local src = read("FantasyGlassUI/Combat16C.lua")
    assert(not src:find("COMBAT_LOG_EVENT", 1, true), "the combat log is kept from add-ons on this game")
end)

test("nameplate stacking: the place's kind, its choice, and the game's settings set only out of a fight and put back", function()
    assert(ns.PlateStackPlace("none") == "world" and ns.PlateStackPlace(nil) == "world" and ns.PlateStackPlace("arena") == "pvp" and ns.PlateStackPlace("raid") == "raid")
    assert(ns.PlateStackMode("party") == "GAME")
    ns.db.plateStackDungeon16 = "SPREAD"; assert(ns.PlateStackMode("party") == "SPREAD")
    ns.db.plateStackDungeon16 = "BOGUS"; assert(ns.PlateStackMode("party") == "GAME")
    local cvars = { nameplateMotion = "0", nameplateOverlapV = "1.1" }
    local sets = 0
    _G.C_CVar = { GetCVar = function(n) return cvars[n] end, SetCVar = function(n, v) cvars[n] = v; sets = sets + 1 end }
    local inside = "party"
    _G.IsInInstance = function() return inside ~= "none", inside end
    local fight = true
    _G.InCombatLockdown = function() return fight end
    ns.db.plateStack16 = true; ns.db.plateStackDungeon16 = "SPREAD"
    assert(ns:ApplyPlateStack16() == false and sets == 0, "never in a fight")
    fight = false
    assert(ns:ApplyPlateStack16() == "SPREAD" and cvars.nameplateMotion == "1" and cvars.nameplateOverlapV == "1.6")
    assert(ns.root.plateStackBefore16.motion == "0" and ns.root.plateStackBefore16.overlapV == "1.1")
    inside = "raid"; ns.db.plateStackRaid16 = "OVERLAP"
    assert(ns:ApplyPlateStack16() == "OVERLAP" and cvars.nameplateMotion == "0")
    assert(ns.root.plateStackBefore16.motion == "0", "the first value before is the one kept")
    inside = "none"; ns.db.plateStackWorld16 = "GAME"
    local n = sets; assert(ns:ApplyPlateStack16() == "GAME" and sets == n, "GAME leaves the settings alone")
    inside = "party"; ns:ApplyPlateStack16()
    ns.db.plateStack16 = false
    assert(ns:ApplyPlateStack16() == "off" and cvars.nameplateMotion == "0" and cvars.nameplateOverlapV == "1.1")
    assert(ns.root.plateStackBefore16.motion == nil)
end)

test("clean screen: the chosen panels go in a fight, a panel's own rule wins, nothing changes when off", function()
    local own = { tracker = "ALWAYS", minimap = "COMBAT" }
    assert(ns.PanelRulesNow16(own) == own)
    ns.db.combatClean16 = true
    local m = ns.PanelRulesNow16(own)
    assert(m ~= own and m.infobar == "NOCOMBAT" and m.xpBar == "NOCOMBAT" and m.tracker == "ALWAYS" and m.minimap == "COMBAT")
    assert(own.infobar == nil, "your saved rules are never changed")
    assert(ns.PanelRulesNow16(own) == m, "made again only once a second")
    clock = clock + 2
    assert(ns.PanelRulesNow16(own) ~= m)
    assert(read("FantasyGlassUI/MoveMode.lua"):find("rules = ns.PanelRulesNow16(rules)", 1, true), "move mode's own rule does the hiding")
    ns.db.combatClean16 = false
end)

test("low health edge: nothing at 30% and over, then stronger in twentieths, never for hidden health", function()
    assert(ns.LowEdgeAlpha(0.5) == 0 and ns.LowEdgeAlpha(0.30) == 0 and ns.LowEdgeAlpha(0) == 0)
    local a, b = ns.LowEdgeAlpha(0.29), ns.LowEdgeAlpha(0.05)
    assert(a >= 0.35 and b > a and b <= 0.85)
    assert(math.abs(a * 20 - math.floor(a * 20 + 0.5)) < 1e-9, "in steps: no shimmer")
    assert(ns.LowEdgeAlpha({ secret = true }) == 0 and ns.LowEdgeAlpha(0 / 0) == 0 and ns.LowEdgeAlpha(nil) == 0)
    local src = read("FantasyGlassUI/Combat16C.lua")
    local edge = src:sub(assert(src:find("lowHealthEdge16", 1, true)), assert(src:find("-- 14. Sound cues", 1, true)))
    assert(not edge:find("CreateAnimationGroup", 1, true) and not edge:find("OnUpdate", 1, true), "no flashing")
    assert(edge:find('ns:Signal("bad")', 1, true), "the color vision modes' color")
end)

test("sound cues: your interrupt by class, ready only from cooling and only in a fight; a throttle a second", function()
    local known = { [1766] = true, [72] = true }
    assert(ns.MyInterrupt16("ROGUE", function(id) return known[id] end) == 1766)
    assert(ns.MyInterrupt16("WARRIOR", function(id) return known[id] end) == 72, "Shield Bash when Pummel is not known")
    assert(ns.MyInterrupt16("PALADIN", function() return true end) == nil and ns.MyInterrupt16(nil, function() return true end) == nil)
    assert(ns.KickReadyStep(true, false, true) == true)
    assert(ns.KickReadyStep(true, false, false) == false, "not out of a fight")
    assert(ns.KickReadyStep(false, false, true) == false and ns.KickReadyStep(nil, false, true) == false)
    local fire, was = ns.KickReadyStep(true, nil, true); assert(fire == false and was == true, "a hidden answer changes nothing")
    local played = {}
    _G.PlaySound = function(kit, ch) played[#played + 1] = { kit, ch } end
    _G.SOUNDKIT = { RAID_WARNING = 8959 }
    assert(ns.PlaySoundCue16("low") and played[1][1] == 8959 and played[1][2] == "Master")
    assert(not ns.PlaySoundCue16("low"), "once a second at most")
    assert(ns.PlaySoundCue16("kick") and played[2][1] == 3175, "the kit's number where the name is missing")
    assert(ns.PlaySoundCue16("low", true))
    assert(not ns.PlaySoundCue16("nothing"))
    local src = read("FantasyGlassUI/Combat16C.lua")
    assert(src:find('if not On("cueLowHealth16") or On("combatCues")', 1, true) and src:find('if not On("cueAggro16") or On("combatCues")', 1, true))
end)

-- The settings, the feature list and the words of batch C.
local KEYS = { "numberHalo16", "totCompact16", "rangeFade16", "auraRole16", "castSchool16", "plateStack16", "combatClean16",
               "lowHealthEdge16", "raidClassRim16", "cueLowHealth16", "cueAggro16", "cueKickReady16" }
local ROWS = { "combatNumSize16", "rangeFadeAlpha16", "rangeFadeTest16", "rangeDotPlace16", "roleCorner16", "plateStackWorld16",
               "plateStackDungeon16", "plateStackRaid16", "plateStackPvP16", "soundCuesHear16" }
test("every switch has a default (off but the restyle), a label, a line of help and a section; every row is placed", function()
    local core, list, cats = read("FantasyGlassUI/Core.lua"), read("FantasyGlassUI_Options/FeatureList.lua"), read("FantasyGlassUI_Options/Categories.lua")
    for _, k in ipairs(KEYS) do
        local d = core:match("\n    " .. k .. " +=%s*(%a+),")
        assert(d, k .. ": no default")
        assert(d == (k == "numberHalo16" and "true" or "false"), k .. " defaults " .. d)
        assert(list:find('{ "' .. k .. '", +"', 1) and list:find("DESC%." .. k .. " = "), k .. ": label or help")
        assert(cats:find('"' .. k .. '"', 1, true), k .. ": not in a section")
    end
    for _, r in ipairs(ROWS) do
        assert(cats:find("R%." .. r .. " = "), r .. ": no row")
        assert(select(2, cats:gsub('"' .. r .. '"', "")) >= 1, r .. ": not placed")
    end
end)

test("every word batch C shows is in all eight languages", function()
    _G.FantasyGlassUI = { locales = {} }
    for l in io.lines("FantasyGlassUI_Locales/FantasyGlassUI_Locales.toc") do
        local f = l:gsub("%s+$", "")
        if f:match("%.lua$") then assert(loadfile((("FantasyGlassUI_Locales/" .. f):gsub("\\", "/"))))() end
    end
    local L = _G.FantasyGlassUI.locales
    local words = {}
    local function take(text, pattern) for w in text:gmatch(pattern) do words[w] = true end end
    local list = read("FantasyGlassUI_Options/FeatureList.lua")
    local mine = list:sub((assert(list:find("-- (16.0, batch C)", 1, true))))
    take(mine, '{ "[%w]+16", +"([^"]+)" }'); take(mine, 'DESC%.[%w]+ = "([^"]+)"')
    local cats = read("FantasyGlassUI_Options/Categories.lua")
    local rows = cats:sub(assert(cats:find("-- (16.0, batch C) frames", 1, true)), assert(cats:find("    if R.raidSort and type(R.raidSort.choices)", 1, true)))
    take(rows, 'label = "([^"]+)"'); take(rows, 'desc = "([^"]+)"'); take(rows, '= "([^"]+)",? ?'); take(rows, 'Stack%("([^"]+)", "([^"]+)"%)')
    for _, f in ipairs({ "FantasyGlassUI/Readable16C.lua", "FantasyGlassUI/Frames16C.lua", "FantasyGlassUI/Combat16C.lua" }) do
        local src = read(f)
        take(src, 'ns:Tr%("([^"]+)"%)'); take(src, 'ns:Print%("([^"]+)"')
    end
    for w in pairs(words) do
        if w == "slider" or w == "button" or w == "cycle" or w == "check" or w:match("^%u+$") or w:match("^[%w]+16$") or w:match("^Apply") or w:match("^[%u_]+$") then words[w] = nil end      -- (choice values, keys, function names)
    end
    local n = 0
    for w in pairs(words) do
        n = n + 1
        for _, lang in ipairs({ "deDE", "frFR", "esES", "ruRU", "ptBR", "itIT", "koKR", "zhCN" }) do
            assert(type(L[lang][w]) == "string" and L[lang][w] ~= "", lang .. " lacks: " .. w)
        end
    end
    assert(n >= 45, n)
    print("  " .. n .. " strings in 8 languages")
end)
