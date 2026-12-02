local _, ns = ...
-- Main palette calculation, separated from Core's theme selection and live frame painting.
-- Cache one brightness-adjusted input/output pair; cache hits return independent arrays.
-- The cheap default path keeps the original theme-table references.
local roles = { "bg", "border", "rim", "grain", "light", "plate", "text", "dim", "faint", "btn" }
local nightKeys = { "border", "text", "light", "btn" }
local cached, hits, misses, bypasses = nil, 0, 0, 0
local function cloneColor(c) return { c[1], c[2], c[3], c[4] } end
local function cloneMap(t)
    local out, seen = {}, {}
    for k, c in pairs(t) do
        if not seen[c] then seen[c] = cloneColor(c) end
        out[k] = seen[c]
    end
    return out
end
local function same(a, b)
    for i = 1, 4 do if a[i] ~= b[i] then return false end end
    return true
end
local function matches(t, style, f, night)
    if not cached or cached.style ~= style or cached.f ~= f or cached.night ~= night then return false end
    for _, k in ipairs(roles) do if not same(cached.input[k], t[k]) then return false end end
    if night then for _, k in ipairs(nightKeys) do if cached.nightFactors[k] ~= ns.NIGHT[k] then return false end end end
    return true
end
function ns.MainPaletteStats() return { hits = hits, misses = misses, bypasses = bypasses, entries = cached and 1 or 0 } end
local function calculate(t, style, f, night)
    local function scaled(c, k) return { math.min(1, c[1]*k), math.min(1, c[2]*k), math.min(1, c[3]*k) } end
    local th = { bg = cloneColor(t.bg), border = cloneColor(t.border), rim = cloneColor(t.rim),
                 grain = t.grain, light = t.light, btn = t.btn }
    local C = { bg = t.bg, bg2 = scaled(t.bg, .80), bg3 = scaled(t.bg, .67), bg4 = scaled(t.bg, .53),
                window = t.bg, inset = scaled(t.bg, .55), field = scaled(t.bg, 1.45), trough = scaled(t.bg, 1.30),
                plate = t.plate, plate2 = scaled(t.plate, .82), border = t.border, text = t.text, dim = t.dim, faint = t.faint }
    local edge = style == "CELESTIAL" and cloneColor(t.border) or nil
    edge = ns.AdjustPaletteValues(th, C, edge, f, night)
    return th, C, edge
end
function ns.BuildBasePalette(t, f, night)
    local style = t.style or "FANTASY"
    -- A microbenchmark showed cloning the cache costs more than the simple default
    -- calculation. Only cache brightness-adjusted palettes; retain the fast original path otherwise.
    if f == 1 then bypasses = bypasses + 1; return calculate(t, style, f, night) end
    if matches(t, style, f, night) then
        hits = hits + 1
    else
        misses = misses + 1
        local th, C, edge = calculate(t, style, f, night)
        local input = {}
        for _, k in ipairs(roles) do input[k] = cloneColor(t[k]) end
        local factors = {}
        if night then for _, k in ipairs(nightKeys) do factors[k] = ns.NIGHT[k] end end
        cached = { style = style, f = f, night = night, nightFactors = factors, input = input, theme = cloneMap(th), colors = cloneMap(C), edge = edge }
    end
    return cloneMap(cached.theme), cloneMap(cached.colors), cached.edge and cloneColor(cached.edge)
end
