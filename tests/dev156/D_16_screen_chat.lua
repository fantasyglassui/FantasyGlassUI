-- 16.0 batch D: Screen16.lua (durability, error lines, the reading ruler) and Chat16.lua.
local function read(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local function eq(a, b, what) assert(a == b, (what or "") .. ": " .. tostring(a) .. " != " .. tostring(b)) end
format = string.format
local combat = false
function InCombatLockdown() return combat end
function CreateFrame() return { RegisterEvent = function() end, UnregisterAllEvents = function() end, SetScript = function() end } end
local modules = {}
local SECRET = {}
local ns = { db = {}, MEDIA = "Media\\" }
function ns:NewModule(key, fn, req) modules[key] = { fn = fn, req = req } end
function ns:Tr(s) return (s == "No mana") and "Kein Mana" or s end
function ns:IsSecret(v) return v == SECRET end
function ns.Yes(v) return v and true or false end
function ns:ClassRGB(class) if class == "MAGE" then return 0.25, 0.78, 0.92 end end
local printed = {}
function ns:Print(m) printed[#printed + 1] = m end
assert(loadfile("FantasyGlassUI/Screen16.lua"))("FantasyGlassUI", ns)
assert(loadfile("FantasyGlassUI/Chat16.lua"))("FantasyGlassUI", ns)
for _, k in ipairs({ "durabilityLow16", "errorsShort16", "errorsMove16", "readingRulerGame16", "chatTabCounts16" }) do assert(modules[k], k .. " is a module") end
eq(modules.chatTabCounts16.req[1], "chat")

eq(ns.DurabilityShow16(100), nil, "nothing low"); eq(ns.DurabilityShow16(30), nil, "30 is not under 30")
local t, role = ns.DurabilityShow16(29.4); eq(t, "29%"); eq(role, "warn")
t, role = ns.DurabilityShow16(4); eq(t, "4%"); eq(role, "bad")
eq(ns.DurabilityShow16(nil), nil)
print("PASS D16 screen: the durability diamond shows only under 30%, red under 10%")

local strings = { ERR_OUT_OF_MANA = "Not enough mana", ERR_OUT_OF_RANGE = "Out of range." }
eq(ns.ShortError16("Not enough mana", strings), "Not enough mana", "off: as the game wrote it")
ns.db.errorsShort16 = true
eq(ns.ShortError16("Not enough mana", strings), "Kein Mana", "shortened and translated")
eq(ns.ShortError16("Out of range.", strings), "Too far")
eq(ns.ShortError16("Something else", strings), "Something else", "others untouched")
eq(ns.ShortError16(SECRET, strings), SECRET, "a hidden line is passed on untouched")
assert(read("FantasyGlassUI/Helpers.lua"):find("message = ns.ShortError16(message)", 1, true), "the quieter error line shortens too")
local short = read("FantasyGlassUI/Screen16.lua")
assert(short:find('if ns.db.quietErrors then return end', 1, true), "never two listeners for the same error line")
print("PASS D16 screen: shorter error lines, only the game's own texts, secret-safe")

eq(ns.RulerSpot16(0, 100, 200, 0, 50, 100), 100)
eq(ns.RulerSpot16(0, 100, 200, 0, 150, 100), nil, "outside")
eq(ns.RulerSpot16(0, 100, 200, 0, 50, 199), 191, "kept inside the window")
eq(ns.RulerSpot16(0, 100, 200, 0, SECRET, 1), nil)
_G.QuestMapFrame = { DetailsFrame = { name = "details" } }
eq(ns.RulerResolve16("QuestMapFrame.DetailsFrame").name, "details"); eq(ns.RulerResolve16("Nope.Frame"), nil)
print("PASS D16 screen: the reading ruler follows the pointer inside quest and book windows")

eq(ns.TrackerFraction16({ numFulfilled = 4, numRequired = 10 }), 0.4)
eq(ns.TrackerFraction16({ numFulfilled = 0, numRequired = 1 }), nil, "a single thing to do: no bar")
eq(ns.TrackerFraction16({ type = "progressbar" }, 55), 0.55); eq(ns.TrackerFraction16({ type = "progressbar" }, SECRET), nil)
eq(ns.TrackerFraction16({ numFulfilled = SECRET, numRequired = 10 }), nil)
local made = 0
function ns:NewStatusBar() made = made + 1; local b = {}; for _, m in ipairs({ "ClearAllPoints", "SetPoint", "SetSize", "SetValue", "Show", "Hide", "SetStatusBarColor" }) do b[m] = function() end end; return b end
function ns:Paint() end; function ns:Unpaint() end; function ns:Signal() return 0, 1, 0 end
local tracker = {}
eq(ns.TrackerBar16(tracker, { numFulfilled = 1, numRequired = 4 }, 1, 0, -50, 100), -50, "off: no bar, no room taken")
ns.db.trackerBars16 = true
eq(ns.TrackerBar16(tracker, { numFulfilled = 1, numRequired = 4 }, 1, 0, -50, 100), -57); eq(made, 1)
eq(ns.TrackerBar16(tracker, { text = "Talk to Bob" }, 1, 0, -60, 100), -60, "nothing to count")
ns.TrackerBarsReset16(tracker); ns.TrackerBar16(tracker, { numFulfilled = 2, numRequired = 4 }, 1, 0, -50, 100); eq(made, 1, "bars are reused")
local tr = read("FantasyGlassUI/Tracker.lua")
assert(tr:find("ns.TrackerBarsReset16(tracker)", 1, true) and tr:find("y = ns.TrackerBar16(tracker, o, id", 1, true), "the tracker asks for the bars")
print("PASS D16 screen: quest tracker progress bars, reused, only for objectives that count")

eq(ns.ChatUnreadText16(0), nil); eq(ns.ChatUnreadText16(7), "7"); eq(ns.ChatUnreadText16(250), "99+")
eq(ns.AgoShort16(30), "now"); eq(ns.AgoShort16(300), "5m"); eq(ns.AgoShort16(7300), "2h"); eq(ns.AgoShort16(200000), "2d"); eq(ns.AgoShort16(-1), nil)
local c = { lines = { { at = 1000 } } }
eq(ns.WhisperTabText16(c, "Ann", 1300), "Ann", "off: as before")
ns.db.whisperDetails16 = true
function GetPlayerInfoByGUID(g) if g == "Player-1" then return "Mage", "MAGE" end end
ns.WhisperNote16(c, "Player-1"); eq(c.class, "MAGE")
ns.WhisperNote16(c, SECRET); eq(c.class, "MAGE", "a hidden GUID changes nothing")
eq(ns.WhisperTabText16(c, "Ann", 1300), "|cff40c7ebAnn|r |cff8a909a5m|r")
local cm = read("FantasyGlassUI/ChatMore.lua")
assert(cm:find("ns.WhisperTabText16(c, label", 1, true) and cm:find("ns.WhisperNote16, c, (select(10, ...))", 1, true), "the whisper window asks for both")
print("PASS D16 chat: unread counts, whisper tabs with class and last time")

local cvar = "none"
GetCVar = function() return cvar end
SetCVar = function(_, v) cvar = v end
ns.db.chatStamps16 = "game"; eq(ns:ApplyChatStamps16(), false, "game: left alone"); eq(cvar, "none")
ns.db.chatStamps16 = "short"; eq(ns:ApplyChatStamps16(), true); eq(cvar, "|cff8a909a%H:%M|r "); eq(#printed, 1, "says to /reload")
eq(ns:ApplyChatStamps16(), true); eq(#printed, 1, "not written twice")
ns.db.chatStamps16 = "full"; combat = true; eq(ns:ApplyChatStamps16(), false, "waits out a fight"); eq(cvar, "|cff8a909a%H:%M|r ")
combat = false; ns:ApplyChatStamps16(); eq(cvar, "|cff8a909a%H:%M:%S|r ")
ns.db.chatStamps16 = "off"; ns:ApplyChatStamps16(); eq(cvar, "none")
print("PASS D16 chat: timestamps off, short or full in a faint color; the game's own when asked")
