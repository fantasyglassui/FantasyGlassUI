-- (14.0) Suggestions (/fgui tools advisor) from what is already recorded: a plan, bag space, a slow frame
-- rate, deaths on this map. Advice only.
local _, ns = ...
local H, R, S = ns.roadmap, ns.nextRuntime, ns.fantasy15
local A = {}
S.advisor = A
function A.recommend(minutes, goal)
    local out = {}
    local p = H.planner.recommend(minutes, goal)
    if p and #p.activities > 0 then
        out[#out + 1] = {
            title = "Activity plan",
            reason = "Based on observed gathering rates and available time",
            data = p,
        }
    end
    local b = S.inventory.summary()
    if b and b.free < 5 then
        out[#out + 1] = {
            title = "Free bag space",
            reason = "Last inventory snapshot has fewer than five free slots",
            data = { free = b.free },
        }
    end
    local m = R.number(R.ask(GetFramerate))
    if m and m < 30 then
        out[#out + 1] = { title = "Consider lightweight mode", reason = "Observed FPS below 30", data = { fps = m } }
    end
    local map = R.position()
    if map then
        local d = S.atlas.list(map, "death")
        if #d > 0 then
            out[#out + 1] = {
                title = "Review recorded hazards",
                reason = "Deaths have been recorded on this map",
                data = { observations = #d },
            }
        end
    end
    return out
end
