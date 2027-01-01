local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet
-- The final marker is only trusted if all expected modules registered.
local registered = {}
for _, m in ipairs(ns.modules or {}) do registered[m.key] = true end
for key in pairs(ns.reforgedAnalyticsKeys or {}) do
    if key ~= "milestones" and not registered[key] then return end
end
if type(ns.ShowFightLog) ~= "function" or type(ns.FightDetailsAttach) ~= "function" or type(ns.DummyCommand) ~= "function" then return end
if type(ns.ShowActivities) ~= "function" or type(ns.ShowGoldCSV) ~= "function" then return end
ns.reforgedAnalyticsReady = true
