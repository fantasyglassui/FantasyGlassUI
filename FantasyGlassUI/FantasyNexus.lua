-- (14.0) The community library's list (/fgui nexus library): names, versions and reviews only.
local _, ns = ...
local H, R, S = ns.roadmap, ns.nextRuntime, ns.fantasy15
local N = {}
S.nexus = N
local kinds = { route = true, guide = true, theme = true, widget = true, observation = true, layout = true }
-- Registry is metadata only: no execution, automatic download, or trust claims.
function N.publish(id, kind, version, title, payload)
    if not H.key(id) or not kinds[kind] or not H.id(version) or not H.str(title, 100) then
        return nil, "invalid content metadata"
    end
    local v, e = S.clean(payload)
    if e then return nil, e end
    local a = S.store("library")
    if not a then return nil, "no storage" end
    if a[id] and a[id].revision >= version then return nil, "revision must increase" end
    return S.put("library", id, { kind = kind, revision = version, title = title, payload = v, status = "unreviewed" }, 100)
end
function N.list(kind)
    local a = {}
    for id, v in pairs(S.store("library") or {}) do
        if not kind or v.kind == kind then
            a[#a + 1] = { id = id, kind = v.kind, title = v.title, revision = v.revision, status = v.status }
        end
    end
    table.sort(a, function(x, y) return x.id < y.id end)
    return a
end
function N.review(id, status)
    local a = S.store("library")
    if not a or not a[id] or (status ~= "reviewed" and status ~= "flagged") then return nil, "invalid review" end
    a[id].status = status
    return true
end
function N.export(id)
    local a = S.store("library")
    return a and R.copy(a[id])
end
local plugins = {}
function N.negotiate(id, version, permissions)
    if not H.key(id) or version ~= 1 or type(permissions) ~= "table" or #permissions > 4 or plugins[id] or H.count(plugins) >= 32 then
        return nil, "incompatible registration"
    end
    local allow = { analytics = true, alerts = true, widgets = true, metadata = true }
    local p = {}
    for _, k in ipairs(permissions) do
        if not allow[k] then return nil, "unknown permission" end
        p[k] = true
    end
    plugins[id] = p
    -- Declarations are contractual, not a security sandbox for other Lua addons.
    return { version = 1, permissions = R.copy(p), dispose = function() plugins[id] = nil end }
end
