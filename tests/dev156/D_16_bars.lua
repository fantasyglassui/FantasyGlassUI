-- 16.0 batch D: action bars (Bars16.lua) and the small edits it leans on in ActionBars.lua.
local function read(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local function eq(a, b, what) assert(a == b, (what or "") .. ": " .. tostring(a) .. " != " .. tostring(b)) end
format = string.format
local combat = false
function InCombatLockdown() return combat end
function CreateFrame() return { RegisterEvent = function() end, UnregisterAllEvents = function() end, SetScript = function() end } end
local modules = {}
local ns = { db = {}, modules = modules }
function ns:NewModule(key, fn, req) modules[key] = { fn = fn, req = req } end
function ns:Tr(s) return s end
function ns:IsSecret() return false end
function ns.Yes(v) return v and true or false end
function ns:AccentHex() return "|cffabcdef" end
local fonts = {}
function ns:Font(f, size, title) fonts[#fonts + 1] = { f, size, title, rawget(f, "suiHalo") } end
assert(loadfile("FantasyGlassUI/Bars16.lua"))("FantasyGlassUI", ns)
assert(modules.barCdStyle16 and modules.barCdStyle16.req[1] == "actionBars", "the cooldown style needs the action bars")

eq(ns.CooldownSize16(nil), 15, "size default"); eq(ns.CooldownSize16(40), 24, "size max"); eq(ns.CooldownSize16(3), 10, "size min"); eq(ns.CooldownSize16(0/0), 15, "nan")
eq(ns.CooldownMinMs16(0), 0); eq(ns.CooldownMinMs16(2.5), 2500); eq(ns.CooldownMinMs16(99), 30000); eq(ns.CooldownMinMs16("x"), 0)
print("PASS D16 bars: cooldown size and minimum are clamped")

-- the countdown font and every button's cooldown follow the switch, and wait out a fight
local font = { SetFont = function() end }
_G.FantasyGlassUICooldownFont = font
local set = {}
local function cd() local c = {}; c.SetMinimumCountdownDuration = function(self, ms) set[self] = ms end; return c end
local a, b = cd(), cd()
ns.buttonLooks = { [1] = { cd = a }, [2] = { cd = b }, [3] = {} }
ns.db.barCdStyle16, ns.db.barCdSize16, ns.db.barCdMin16 = true, 20, 3
eq(ns:ApplyCooldownStyle16(), 2, "both cooldowns set")
eq(set[a], 3000); eq(fonts[#fonts][2], 20); eq(fonts[#fonts][4], true, "outlined")
eq(ns:ApplyCooldownStyle16(), 0, "nothing written twice")
ns.db.barCdStyle16 = false
combat = true
eq(ns:ApplyCooldownStyle16(), 0, "in a fight: waits"); eq(set[a], 3000, "untouched in a fight"); eq(fonts[#fonts][2], 15, "the font goes back at once")
combat = false
eq(ns:ApplyCooldownStyle16(), 2); eq(set[b], 0, "off: every cooldown shows numbers again"); eq(fonts[#fonts][4], nil, "outline gone")
print("PASS D16 bars: cooldown numbers restyle, restore, and never touch buttons in combat")

-- dimming out of a fight
local info = {}
eq(ns.BarIdleFactor16(info, false, false), 1, "off")
ns.db.barIdleFade16, ns.db.barIdleAlpha16 = true, 30
eq(ns.BarIdleFactor16(info, false, false), 0.3, "idle")
eq(ns.BarIdleFactor16(info, true, false), 1, "pointed at")
eq(ns.BarIdleFactor16(info, false, true), 1, "in a fight")
ns.moving = true; eq(ns.BarIdleFactor16(info, false, false), 1, "move mode"); ns.moving = nil
function GetCursorInfo() return "spell" end
eq(ns.BarIdleFactor16(info, false, false), 1, "dragging a spell"); GetCursorInfo = nil
local over = { IsMouseOver = function() return true end }
eq(ns.BarIdleFactor16({ holder = over }, nil, false), 1, "asks the bar itself")
eq(ns.BarIdleAlpha16(2), 0.05); eq(ns.BarIdleAlpha16(nil), 0.4)
local ab = read("FantasyGlassUI/ActionBars.lua")
assert(ab:find("target = target * ns.BarIdleFactor16(info)", 1, true), "the fade tick multiplies by the idle factor")
assert(ab:find(':gsub("Spacebar", "Sp")', 1, true), "more key short forms")
print("PASS D16 bars: bars dim only out of a fight and come back on hover, drag, move mode")

-- what each page holds
local function tex(slot) if slot == 1 or slot == 2 or slot == 73 then return 136000 + slot end end
local lines = ns.BarPageLines16("WARRIOR", 1, 0, tex)
eq(#lines, 12 + 1 + 6, "six pages, a heading, three stances")
eq(lines[1].left, "|cffabcdefPage 1|r  (now)"); eq(lines[1].right, "2 of 12 slots used")
eq(lines[4].tone, "dim", "an empty page is dimmed")
eq(lines[14].left, "Form page 1", "no spell names here: numbered"); eq(lines[14].right, "1 of 12 slots used")
eq(#ns.BarPageLines16("MAGE", 2, 0, tex), 12, "no form pages for a mage")
local _, used = ns.BarPageLine16(1, tex); eq(used, 2)
print("PASS D16 bars: bar paging preview lists pages, the current one, and the class's form pages")
