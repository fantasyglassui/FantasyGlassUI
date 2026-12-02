-- (14.0) Fishing places: your own catalog (/fgui fishing catalog), where your observed catches came from,
-- and which map paid best per loot window.
local _, ns = ...
local H, R, G, E = ns.roadmap, ns.nextRuntime, ns.nextGathering, ns.nextEconomy
local F = {}
H.gather = F
-- User-maintained fishing catalog, no assumed Forever loot tables or seasons.
function F.catalog(map, item, minSkill, season, lure)
    map, item = H.id(map), H.id(item)
    minSkill = H.num(minSkill, 0, 2000)
    season, lure = H.str(season, 80), H.str(lure, 80)
    if not (map and item and minSkill and season and lure) then return nil, "invalid fishing catalog entry" end
    local s = H.store("fishcatalog")
    if not s then return nil, "storage unavailable" end
    local key = map .. ":" .. item
    if not s[key] and H.count(s) >= 1000 then return nil, "catalog limit" end
    s[key] = {
        map = map,
        item = item,
        minSkill = minSkill,
        season = season,
        lure = lure,
        source = "user supplied",
    }
    return true
end
function F.guide(skill, map)
    skill = H.num(skill, 0, 2000)
    if not skill then return nil, "invalid skill" end
    local s = H.store("fishcatalog")
    local out = {}
    for _, e in pairs(s or {}) do
        if (not map or e.map == map) then
            local row = R.copy(e)
            row.eligible = skill >= e.minSkill
            out[#out + 1] = row
        end
    end
    table.sort(out, function(a, b)
        if a.eligible ~= b.eligible then return a.eligible end
        return a.minSkill < b.minSkill
    end)
    return out
end
function F.catchShare(map)
    local maps = G.fishingMaps()
    local m = maps[map]
    if not m then return {} end
    local total = 0
    for _, n in pairs(m.items or {}) do total = total + n end
    local out = {}
    for id, n in pairs(m.items or {}) do
        out[#out + 1] = { item = id, units = n, share = total > 0 and n / total or 0 }
    end
    table.sort(out, function(a, b) return a.units > b.units end)
    return {
        items = out,
        totalUnits = total,
        windows = m.windows,
        label = "share of observed loot units; not catch probability",
    }
end
function F.rank()
    local maps = G.fishingMaps()
    local out = {}
    for map, m in pairs(maps) do
        if m.windows and m.windows > 0 then
            local value = E.value(m.items)
            out[#out + 1] = {
                map = map,
                windows = m.windows,
                copperPerWindow = value.estimatedCopper / m.windows,
                unpricedUnits = value.unpricedUnits,
            }
        end
    end
    table.sort(out, function(a, b) return a.copperPerWindow > b.copperPerWindow end)
    return out
end
function F.density(map)
    local g = G.gatherMap(map)
    local out = {}
    for key, n in pairs(g and g.nodes or {}) do out[#out + 1] = { cell = key, observations = n } end
    table.sort(out, function(a, b) return a.observations > b.observations end)
    return out
end
function F.efficiency(seconds, observations, value)
    seconds, observations, value = H.num(seconds, 1), H.num(observations), H.num(value)
    if not (seconds and observations and value) then return nil, "invalid session" end
    return {
        observationsPerHour = observations * 3600 / seconds,
        estimatedCopperPerHour = value * 3600 / seconds,
    }
end
