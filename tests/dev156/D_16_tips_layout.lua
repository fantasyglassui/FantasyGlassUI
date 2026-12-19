-- 16.0 batch D: Tips16.lua (placement, compact, stat changes), Layout16.lua (grid, guides, docking) and the
-- larger hit areas (AccessMore145.lua).
local function read(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local function block(s, a, b) local i = assert(s:find(a, 1, true), a); local j = assert(s:find(b, i + #a, true), b); return s:sub(i, j - 1) end
local function eq(a, b, what) assert(a == b, (what or "") .. ": " .. tostring(a) .. " != " .. tostring(b)) end
format = string.format
function InCombatLockdown() return false end
function CreateFrame() return { RegisterEvent = function() end, UnregisterAllEvents = function() end, SetScript = function() end } end
local modules = {}
local ns = { db = {} }
function ns:NewModule(key, fn, req) modules[key] = { fn = fn, req = req } end
function ns:Tr(s) return s end
function ns:IsSecret() return false end
function ns.Yes(v) return v and true or false end
function ns:Guard(_, fn) return fn end
assert(loadfile("FantasyGlassUI/Tips16.lua"))("FantasyGlassUI", ns)
assert(loadfile("FantasyGlassUI/Layout16.lua"))("FantasyGlassUI", ns)
for _, k in ipairs({ "tipCompact16", "tipStatDiff16", "edgeDock16" }) do assert(modules[k], k) end

eq(ns.TipPlacement16("game"), nil, "the game's own way")
local a, p, x, y = ns.TipPlacement16("cursor"); eq(a, "ANCHOR_CURSOR_RIGHT")
a, p, x, y = ns.TipPlacement16("corner", "TOPLEFT"); eq(a, "ANCHOR_NONE"); eq(p, "TOPLEFT"); eq(x, 24); eq(y, -96)
a, p = ns.TipPlacement16("corner", "nonsense"); eq(p, "BOTTOMRIGHT", "an unknown corner")
a = ns.TipPlacement16("beside"); eq(a, "ANCHOR_RIGHT")
assert(read("FantasyGlassUI/Tips16.lua"):find('if type(ns.db) ~= "table" or InCombatLockdown() then return end', 1, true), "placement waits out a fight")
print("PASS D16 tips: placement modes")

local scales = {}
local function tip(name) local t = { SetScale = function(self, s) scales[name] = s end }; _G[name] = t; return t end
tip("GameTooltip"); tip("ShoppingTooltip1"); tip("ShoppingTooltip2"); tip("ItemRefTooltip")
ns.db.tipCompact16 = true; eq(ns:ApplyTipCompact16(), 4); eq(scales.GameTooltip, 0.85)
eq(ns:ApplyTipCompact16(), 0, "not again"); ns.db.tipCompact16 = false; ns:ApplyTipCompact16(); eq(scales.ItemRefTooltip, 1)
print("PASS D16 tips: compact tooltips and back")

local names = { ITEM_MOD_STAMINA_SHORT = "Stamina", ITEM_MOD_AGILITY_SHORT = "Agility", ITEM_MOD_INTELLECT_SHORT = "Intellect" }
local d = ns.StatDiff16({ ITEM_MOD_STAMINA_SHORT = 12, ITEM_MOD_AGILITY_SHORT = 2, EMPTY_SOCKET_RED = 1 },
                        { ITEM_MOD_AGILITY_SHORT = 5, ITEM_MOD_INTELLECT_SHORT = 2, UNKNOWN_STAT = 4 }, names)
eq(#d, 3, "three named changes"); eq(d[1][1], "Stamina"); eq(d[1][2], 12); eq(d[2][1], "Agility"); eq(d[2][2], -3); eq(d[3][2], -2)
eq(#ns.StatDiff16({ ITEM_MOD_STAMINA_SHORT = 3 }, { ITEM_MOD_STAMINA_SHORT = 3 }, names), 0, "nothing changes")
eq(#ns.StatDiff16(nil, {}, names), 0)
eq(ns.StatDiffLine16("Stamina", 12), "+12 Stamina"); eq(ns.StatDiffLine16("Agility", -3), "-3 Agility"); eq(ns.StatDiffLine16("Hit", 0.5), "+0.5 Hit")
eq(ns.EQUIP_SLOTS16.INVTYPE_ROBE, 5); eq(ns.EQUIP_SLOTS16.INVTYPE_2HWEAPON, 16)
print("PASS D16 tips: stat changes against what you wear, sorted, unnamed stats left out")

ns.db.moveGrid16 = nil; eq(ns.MoveGridSize16(), 8, "as before")
eq(ns.MoveGridSize16(100), 64); eq(ns.MoveGridSize16(1), 4)
eq(ns.MoveGridLines16(8), 64); eq(ns.MoveGridLines16(24), 48); eq(ns.MoveGridLines16(48), 48); eq(ns.MoveGridLines16(64), 64)
local mm = read("FantasyGlassUI/MoveMode.lua")
assert(mm:find("math.floor(v / size + 0.5) * size", 1, true), "the snap uses the chosen size")
assert(mm:find("ns.MoveGuidesStart16, frame", 1, true) and mm:find("ns.MoveGuidesStop16", 1, true), "drag starts and stops the guides")
assert(mm:find('rawget(ns.grid, "suiStep") ~= gridStep', 1, true), "a new size draws a new grid")
print("PASS D16 layout: snap grid size and its lines")

local xs, ys = ns.AlignGuides16({ 100, 200, 300, 250 }, { { 102, 400, 500, 400 }, { 0, 50, 251, 100 } }, 3, 150, 600)
eq(#xs, 2, "left edge and the screen's middle"); eq(xs[1], 102); eq(xs[2], 150); eq(#ys, 1); eq(ys[1], 251)
xs, ys = ns.AlignGuides16({ 0, 10, 10, 0 }, {}, 3); eq(#xs + #ys, 0)
eq(ns.MoveGuidesStart16({}), false, "off: no guides")
print("PASS D16 layout: alignment guides find edges and middles")

eq(ns.DockSide16({ 0, 100, 500, 400 }, 1920, 1080), "LEFT"); eq(ns.DockSide16({ 1820, 1920, 500, 400 }, 1920, 1080), "RIGHT")
eq(ns.DockSide16({ 500, 600, 1080, 1000 }, 1920, 1080), "TOP"); eq(ns.DockSide16({ 500, 600, 100, 1 }, 1920, 1080), "BOTTOM")
eq(ns.DockSide16({ 500, 600, 700, 600 }, 1920, 1080), nil)
local dx, dy = ns.DockShift16("LEFT", { 0, 100, 500, 400 }); eq(dx, -94); eq(dy, 0)
dx, dy = ns.DockShift16("TOP", { 0, 100, 500, 400 }); eq(dx, 0); eq(dy, 94)
local dock = read("FantasyGlassUI/Layout16.lua")
assert(dock:find("InCombatLockdown() or ns.moving", 1, true) and dock:find("not Protected(f)", 1, true), "never in a fight, move mode or on a protected frame")
print("PASS D16 layout: edge docking sides and slide distances")

local hit = assert(load("local ns = ...\n" .. block(read("FantasyGlassUI/AccessMore145.lua"), "ns.HIT_AREA = 28", "local small =")))
local h = { db = {} }; hit(h)
x, y = h.HitPad(100, 24, true); eq(x, 0); eq(y, 2, "as before")
h.db.hitAreas32 = true
x, y = h.HitPad(100, 24, true); eq(y, 4, "32 across"); x, y = h.HitPad(4, 4, true); eq(x, 10, "up to 10 a side")
x, y = h.HitPad(4, 4, false); eq(x + y, 0)
print("PASS D16 access: even bigger hit areas reach 32")
