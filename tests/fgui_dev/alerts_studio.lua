-- (14.0) Alerts and the Studio: the shared sources, the sentence builder's checks, delivery, the layout check
-- and motion, in a small mock client. Run with tests/fgui_dev/run.py.
local ns = { root = {}, db = {}, api = {}, toolCommands = {}, PrintRaw = function() end }
local now, combat, money, fps = 100, false, 12345, 60
function GetTime() return now end
function time() return 1700000000 + now end
function InCombatLockdown() return combat end
function GetFramerate() return fps end
function GetMoney() return money end
function debugprofilestop() return os.clock() * 1000 end
C_Container = { GetContainerNumFreeSlots = function() return 2 end }
local Methods = {}
for _, k in ipairs({ "SetScript", "RegisterEvent", "UnregisterEvent" }) do Methods[k] = function() end end
function CreateFrame(kind) return setmetatable({ kind = kind }, { __index = Methods }) end
local A = ns.api
function A.RegisterCommand(k, v) ns.toolCommands[k] = v end
function A.RegisterToolWindow() end
function A.RegisterInfoPiece() end
function A.Style() end
function A.StyleText() end
function A.Toast() end
local function load(n) assert(loadfile("FantasyGlassUI/" .. n .. ".lua"))("FantasyGlassUI", ns) end
for _, n in ipairs({ "NextRuntime", "NextGathering", "NextEconomy", "NextAPI", "RoadmapCore", "RoadmapWorld", "RoadmapMarket", "RoadmapGather", "RoadmapCombat",
                     "RoadmapPlanner", "RoadmapUI", "FantasySentinel", "FantasyRuleStudio", "FantasyWorldAtlas", "FantasyMarketIntelligence",
                     "FantasyCombatCoach", "FantasyInventory", "FantasyIntelligence", "FantasyNexus", "FantasyUIStudio", "StudioWorkbench" }) do load(n) end
local S, H = ns.fantasy15, ns.roadmap
local Q, Wb = S.rules, S.workbench
local n = 0
local function test(name, fn) fn(); n = n + 1; print("PASS alerts: " .. name) end

test("one list of sources for Alerts and the dashboard", function()
    for _, k in ipairs({ "fps", "bags", "gold", "clock" }) do assert(S.sourceInfo(k).panel and Wb.widgets[k] == S.sourceInfo(k).label, k) end
    assert(S.read("bags") == 10 and S.read("gold") == 12345 and S.showValue("gold", 12345) == "1.23")
    local stop = assert(Q.provider("custom", function() return 7 end))
    assert(not Q.provider("custom", function() return 1 end))
    assert(not Wb.widgets.custom and Q.save("c", { source = "custom", op = "eq", threshold = 7, message = "seven", cooldown = 5 }))
    Q.remove("c"); stop(); assert(not S.sourceInfo("custom"))
end)
test("the sentence builder's checks and its words", function()
    local def = assert(Q.fromDraft({ source = "gold", op = "ge", number = "2", message = " Rich ", cooldown = 60 }))
    assert(def.threshold == 20000 and def.message == "Rich")
    assert(Q.toDraft(def).number == "2")
    assert(not Q.fromDraft({ source = "gold", op = "ge", number = "x", message = "a", cooldown = 60 }))
    assert(not Q.fromDraft({ source = "gold", op = "ge", number = "1", message = "a|b", cooldown = 60 }))
    assert(not Q.fromDraft({ source = "gold", op = "ge", number = "1", message = "a", cooldown = 4000 }))
    for _, s in ipairs(Q.STARTERS) do assert(Q.fromDraft({ source = s.source, op = s.op, number = s.number, message = s.message, cooldown = s.cooldown }), s.name) end
    assert(Q.wouldFire(def) == false); money = 30000; assert(Q.wouldFire(def) == true); money = 12345
    assert(Q.nowLine(def):find("No", 1, true) and Q.sentence(def):find("at least 2 gold", 1, true))
    assert(Q.cooldownName(5) == "5 s" and Q.cooldownName(300) == "5 min" and Q.cooldownName(3600) == "1 h")
end)
test("old saved rules still load, on and off per alert, nothing in a fight", function()
    assert(Q.save("bags-low", { source = "bags", op = "lt", threshold = 5, message = "Bag space is low", cooldown = 30 }))
    assert(Q.list()["bags-low"].enabled == true and Q.newId() == "alert1")
    assert(Q.setEnabled("bags-low", false) and Q.list()["bags-low"].enabled == false)
    assert(Q.setEnabled("bags-low", true))
    assert(S.flag("rules", true)); C_Container.GetContainerNumFreeSlots = function() return 0 end
    combat = true; assert(Q.evaluate(200) == 0); combat = false
    assert(Q.evaluate(200) == 1 and Q.evaluate(201) == 0)
    C_Container.GetContainerNumFreeSlots = function() return 2 end; Q.remove("bags-low"); S.flag("rules", false)
end)
test("an alert is said as a notification, a speech note or in chat", function()
    local said = {}
    ns.Toast = function(_, _, _, text) said[#said + 1] = "toast:" .. text end
    ns.SpeechNotePush = function(note) if ns.db.speechNotes then said[#said + 1] = "note:" .. note.text; return true end; return false end
    ns.Print = function(_, _, text) said[#said + 1] = "chat:" .. text end
    ns.db.toasts, ns.db.speechNotes = true, true; assert(Q.deliver("a") == "toast")
    ns.db.toasts = false; assert(Q.deliver("b") == "note")
    ns.db.speechNotes = false; assert(Q.deliver("c") == "chat")
    assert(table.concat(said, ",") == "toast:a,note:b,chat:c")
    ns.Toast, ns.SpeechNotePush, ns.Print = nil, nil, nil
end)
test("watching: out of a fight only, and back after a reload", function()
    combat = true; assert(not Q.watch(true)); combat = false
    assert(Q.watch(true) and Q.watching() and H.modules().fg15rules.state == "on")
    assert(Q.watch(false) and not Q.watching() and H.modules().fg15rules.state == "off")
    assert(not S.resume("rules")); S.flag("rules", true); assert(S.resume("rules") and H.modules().fg15rules.state == "on")
    assert(Q.watch(false)); assert(not S.switch("nope", true))
end)
test("one layout check, and calm motion", function()
    assert(S.layoutCheck({}) and not S.layoutCheck({}, { fewest = 1 }))
    assert(not Wb.validate({ { id = "a", kind = "fps", x = 0, y = 0, w = 0.05, h = 0.5 } }))
    assert(S.studio.layout("x", { { id = "a", x = 0, y = 0, w = 0.05, h = 0.5 } }))
    assert(Wb.motionPlan({ mode = "glow", duration = 1, opacity = 0.5 }).loop == true and not Wb.motionPlan({ mode = "none", duration = 1, opacity = 0.5 }))
    ns.db.reduceMotion = true; assert(not Wb.motionPlan({ mode = "fade", duration = 1, opacity = 0.5 }) and Wb.stillReason()); ns.db.reduceMotion = nil
    ns.db.safeFlash = true; assert(not Wb.motionPlan({ mode = "fade", duration = 1, opacity = 0.5 })); ns.db.safeFlash = nil
    ns.StarcutFrames = function() return true end; ns.StarcutMotion = function() return false end; ns.StarcutTime = function(t) return t / 2 end
    assert(not Wb.motionPlan({ mode = "fade", duration = 1, opacity = 0.5 }))
    ns.StarcutMotion = function() return true end; assert(Wb.motionPlan({ mode = "fade", duration = 1, opacity = 0.5 }).duration == 0.5)
    ns.StarcutFrames, ns.StarcutMotion, ns.StarcutTime = nil, nil, nil
    combat = true; assert(not Wb.motionPlan({ mode = "fade", duration = 1, opacity = 0.5 })); combat = false
    ns.db.snapPanels = nil; assert(Wb.snap(0.123) == 0.12); ns.db.snapPanels = false; assert(Wb.snap(0.123) == 0.123); ns.db.snapPanels = nil
end)
print(n .. " alerts and studio tests passed")
