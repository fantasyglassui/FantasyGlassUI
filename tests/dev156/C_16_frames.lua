-- (16.0, batch C) Ideas 4, 5, 6, 7 and 12: the target's target line, out-of-range fade, the range dot's place,
-- auras by role, class rims, the role corner and raid frames by class. Plain Lua with stubs; errors on failure.
local function read(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local function test(name, fn) fn(); print("PASS 16.0 C frames: " .. name) end

local clock = 100
_G.GetTime = function() return clock end
local function region()
    local r = { shown = false, points = {}, alpha = 1 }
    function r.SetTexture() end
    function r.SetVertexColor(self, a, b, c, d) self.color = { a, b, c, d } end
    function r.SetHeight() end
    function r.SetWidth() end
    function r.SetPoint(self, ...) self.points[#self.points + 1] = { ... } end
    function r.ClearAllPoints(self) self.points = {} end
    function r.Show(self) self.shown = true end
    function r.Hide(self) self.shown = false end
    function r.IsShown(self) return self.shown end
    function r.SetAlpha(self, a) self.alpha = a end
    function r.SetJustifyH(self, j) self.justify = j end
    function r.GetPoint(self) local p = self.points[1]; if p then return p[1], p[2], p[3], p[4], p[5] end end
    function r.CreateTexture() return region() end
    function r.RegisterEvent() end
    function r.UnregisterAllEvents() end
    function r.SetScript(self, _, fn) self.script = fn end
    return r
end
_G.CreateFrame = function() return region() end
_G.UIParent = region()
local modules = {}
local ns = { db = {}, raidSorts = { group = {}, role = {}, name = {} } }
function ns:IsSecret(v) return type(v) == "table" and v.secret == true end
function ns:Guard(_, fn) return fn end
function ns:NewModule(key, fn, req) modules[key] = { fn = fn, req = req } end
function ns:After(_, fn) fn() end
function ns:Every() end
function ns:Tr(s) return s end
function ns:Print(fmt, ...) ns.printed = string.format(fmt, ...) end
function ns.Yes(v) return v == true end
function ns.Is(v, w) return v == w end
local unitClass = { party1 = "MAGE", raid1 = "PRIEST" }
function ns:ClassColor(unit) if unitClass[unit] then return 0.4, 0.6, 0.8 end end
_G.UnitExists = function(u) return unitClass[u] ~= nil end
local baseFirst = 0
ns.RaidFirstVisibleDebuff = function() baseFirst = baseFirst + 1; return "plain" end
assert(loadfile("FantasyGlassUI/Frames16C.lua"))("FantasyGlassUI", ns)

test("modules are registered, switches default off, with the right needs", function()
    assert(modules.totCompact16 and modules.totCompact16.req[1] == "unitFrames" and modules.rangeFade16)
    local core = read("FantasyGlassUI/Core.lua")
    for _, k in ipairs({ "totCompact16", "rangeFade16", "auraRole16", "raidClassRim16" }) do
        assert(core:find("\n    " .. k .. " +=%s*false,"), k .. " must default off")
    end
    assert(core:find('rangeDotPlace16  = "MOVE"', 1, true) and core:find('roleCorner16     = "TOPLEFT"', 1, true))
end)

test("the target's target line: name and percent, 'You' for you, nothing for a hidden or missing name", function()
    assert(ns.ToTLineText("Hogger", 84.6, false) == "> Hogger  85%")
    assert(ns.ToTLineText("Hogger", nil, false) == "> Hogger")
    assert(ns.ToTLineText("Hogger", 150, false) == "> Hogger")
    assert(ns.ToTLineText("Me", 50, true) == "> You  50%")
    assert(ns.ToTLineText({ secret = true }, 50) == nil and ns.ToTLineText("", 1) == nil and ns.ToTLineText(nil) == nil)
    assert(ns.ToTLineText("Hogger", { secret = true }) == "> Hogger")
end)

test("range fade: the raid frames' old 45% when off, its own strength when on, clamped; the test fades all", function()
    assert(ns.RangeFadeAlpha() == 0.45)
    ns.db.rangeFade16 = true
    ns.db.rangeFadeAlpha16 = 30; assert(ns.RangeFadeAlpha() == 0.3)
    ns.db.rangeFadeAlpha16 = 2; assert(ns.RangeFadeAlpha() == 0.1)
    ns.db.rangeFadeAlpha16 = 200; assert(ns.RangeFadeAlpha() == 0.9)
    ns.db.rangeFadeAlpha16 = { secret = true }; assert(ns.RangeFadeAlpha() == 0.45)
    ns.db.rangeFadeAlpha16 = 30
    assert(ns.RangeFadeWant(false, true, false, 0.3) == 0.3)
    assert(ns.RangeFadeWant(true, true, false, 0.3) == 1)
    assert(ns.RangeFadeWant(false, false, false, 0.3) == 1, "not checked: not faded")
    assert(ns.RangeFadeWant(true, true, true, 0.3) == 0.3, "the test fades even those in range")
    assert(not ns.RangeFadeTesting())
    ns:RangeFadeTest16()
    assert(ns.RangeFadeTesting() and ns.printed:find("4 seconds", 1, true))
    clock = clock + 5
    assert(not ns.RangeFadeTesting())
    local raid = read("FantasyGlassUI/RaidFrames.lua")
    assert(raid:find("ns.RangeFadeAlpha and ns.RangeFadeAlpha() or 0.45", 1, true) and raid:find("ns.RangeFadeTesting()", 1, true))
end)

test("the range dot's place: four choices, unknown is MOVE, hidden keeps it working but unseen", function()
    assert(ns.RangeDotPlaceNow() == "MOVE")
    ns.db.rangeDotPlace16 = "NOWHERE"; assert(ns.RangeDotPlaceNow() == "MOVE")
    local dot = region(); dot:SetPoint("CENTER", UIParent, "CENTER", 250, -140)
    _G.FantasyGlassUIRangeDot = dot
    _G.FantasyGlassUI_Target = region()
    ns.db.rangeDotPlace16 = "HIDDEN"; assert(ns:ApplyRangeDotPlace16() == "HIDDEN" and dot.alpha == 0)
    ns.db.rangeDotPlace16 = "TARGET"; assert(ns:ApplyRangeDotPlace16() == "TARGET" and dot.alpha == 1 and dot.points[1][2] == _G.FantasyGlassUI_Target)
    ns.db.rangeDotPlace16 = "CENTER"; ns:ApplyRangeDotPlace16(); assert(dot.points[1][1] == "CENTER" and dot.points[1][5] == -70)
    ns.db.rangeDotPlace16 = "MOVE"; ns:ApplyRangeDotPlace16(); assert(dot.points[1][4] == 250 and dot.points[1][5] == -140, "back where it was")
end)

local function aura(name, id, extra)
    local a = { name = name, spellId = id, icon = 1 }
    for k, v in pairs(extra or {}) do a[k] = v end
    return a
end
test("auras by role: a healer's removable debuffs first, a tank's defensive buffs first, the game's order kept within", function()
    local debuffs = { aura("Rend", 1, { auraInstanceID = 11 }), aura("Curse", 2, { auraInstanceID = 12 }), aura("Poison", 3, { auraInstanceID = 13 }) }
    local removable = { aura("Curse", 2, { auraInstanceID = 12 }), aura("Poison", 3, { auraInstanceID = 13 }) }
    local get = function(_, i, filter) if filter == "HARMFUL|RAID" then return removable[i] end return debuffs[i] end
    local function list(src) local l = {}; for i, a in ipairs(src) do l[#l + 1] = { i, a } end; return l end
    local l = ns.AuraRoleSort(list(debuffs), true, "party1", get)
    assert(l[1][2].name == "Rend", "switch off: the game's order")
    ns.db.auraRole16, ns.db.role = true, "HEALER"
    l = ns.AuraRoleSort(list(debuffs), true, "party1", get)
    assert(l[1][2].name == "Curse" and l[2][2].name == "Poison" and l[3][2].name == "Rend")
    l = ns.AuraRoleSort(list(debuffs), false, "party1", get)
    assert(l[1][2].name == "Rend", "a healer's buffs keep the game's order")
    _G.C_Spell = { GetSpellName = function(id) if id == 871 then return "Shield Wall" end end }
    ns.db.role = "TANK"
    local buffs = { aura("Battle Shout", 6673), aura("Shield Wall", 99999), aura("Mark of the Wild", 1126), aura("Barkskin", 22812) }
    l = ns.AuraRoleSort(list(buffs), false, "player", get)
    assert(l[1][2].name == "Shield Wall" and l[2][2].name == "Barkskin" and l[3][2].name == "Battle Shout", "by name (every rank) and by id")
    local hidden = { aura({ secret = true }, { secret = true }), aura("Barkskin", 22812) }
    l = ns.AuraRoleSort(list(hidden), false, "player", get)
    assert(l[1][2].name == "Barkskin" and #l == 2, "a hidden aura stays, after")
    ns.db.role = "DAMAGER"
    l = ns.AuraRoleSort(list(buffs), false, "player", get)
    assert(l[1][2].name == "Battle Shout")
    local uf = read("FantasyGlassUI/UnitFrames.lua")
    assert(uf:find("ns.AuraRoleSort(list, debuff, f.unit, get)", 1, true))
end)

test("the raid frames' debuff icon: a healer sees one they can remove first", function()
    local removable = { aura("Curse", 2) }
    local get = function(_, i, filter) if filter == "HARMFUL|RAID" then return removable[i] end end
    ns.db.role = "HEALER"
    assert(ns.RaidFirstVisibleDebuff("raid1", get).name == "Curse" and baseFirst == 0)
    ns.AuraBlocked = function(n) return n == "Curse" end
    assert(ns.RaidFirstVisibleDebuff("raid1", get) == "plain" and baseFirst == 1, "a hidden one goes to the plain order")
    ns.AuraBlocked = nil
    ns.db.role = "TANK"
    assert(ns.RaidFirstVisibleDebuff("raid1", get) == "plain")
    ns.db.auraRole16 = false
end)

test("class rims and the role corner on party and raid frames; none for a pet or a hidden class", function()
    assert(ns.ClassRimColor("party1") == 0.4 and ns.ClassRimColor("pet") == nil and ns.ClassRimColor({ secret = true }) == nil)
    local p, x, y = ns.RoleCornerPoint("BOTTOMRIGHT"); assert(p == "BOTTOMRIGHT" and x < 0 and y > 0)
    local party = region(); party.unit = "party1"; _G.FantasyGlassUI_Party1 = party
    local cell = region(); cell.unit = "raid1"; cell.suiStyled = true; cell.role = region()
    local petCell = region(); petCell.unit = "raidpet1"; petCell.suiStyled = true; petCell.role = region()
    ns.raidHeader = { GetChildren = function() return cell, petCell end }
    ns.db.raidClassRim16 = true; ns.db.roleCorner16 = "TOPRIGHT"
    assert(ns:ApplyGroupRims16() == 3)
    for _, t in ipairs(party.suiClassRim16) do assert(t.shown and t.color[1] == 0.4) end
    for _, t in ipairs(cell.suiClassRim16) do assert(t.shown) end
    assert(petCell.suiClassRim16 == nil, "no class: no rim made")
    assert(cell.role.points[1][1] == "TOPRIGHT" and cell.role.justify == "RIGHT")
    ns.db.raidClassRim16 = false
    ns:ApplyGroupRims16()
    for _, t in ipairs(cell.suiClassRim16) do assert(not t.shown, "switched off: the rim goes") end
end)

test("raid frames by class: a fourth order, offered in the settings and the designer", function()
    assert(ns.raidSorts.class.groupBy == "CLASS" and ns.raidSorts.class.groupingOrder:find("WARRIOR", 1, true) and ns.raidSorts.class.sortMethod == "NAME")
    assert(read("FantasyGlassUI_Options/Categories.lua"):find('R.raidSort.choices = { "group", "role", "name", "class" }', 1, true))
    assert(read("FantasyGlassUI_Options/Designer.lua"):find('{ "group", "role", "name", "class" }', 1, true))
end)

test("in a fight: no rim layer is made and no role letter moves; out of it they are", function()
    _G.InCombatLockdown = function() return true end
    local cell = region(); cell.unit = "raid1"; cell.suiStyled = true; cell.role = region()
    ns.raidHeader = { GetChildren = function() return cell end }
    ns.db.raidClassRim16, ns.db.roleCorner16 = true, "BOTTOMLEFT"
    ns:ApplyGroupRims16()
    assert(cell.suiClassRim16 == nil and #cell.role.points == 0)
    _G.InCombatLockdown = function() return false end
    ns:ApplyGroupRims16()
    assert(cell.suiClassRim16 and cell.role.points[1][1] == "BOTTOMLEFT")
    _G.InCombatLockdown = nil
    ns.db.raidClassRim16, ns.db.roleCorner16 = false, nil
end)
