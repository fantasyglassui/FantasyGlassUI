local ns = _G.FantasyGlassUI
if type(ns) ~= "table" or type(ns.providers) == "table" then return end      -- (16.2.2) a 17.0 core (it has providers; 16.x never does): stay quiet

------------------------------------------------------------------------------------------
-- 13.5: the averages of the times players shared (Share my times), made by the maintainer's script in tools/.
-- Empty until codes come in. (Read through ns.PlannerSharedTime, PlannerShare.lua.)
------------------------------------------------------------------------------------------
ns.PLANNER_SHARED_TIMES = { made = "", codes = 0, quests = {}, levels = {}, flights = {}, crossings = {} }
ns.FolderFileDone("planner", "PlannerSharedTimes.lua")
