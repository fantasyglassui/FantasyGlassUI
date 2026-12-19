-- (16.0, batch C) Ideas 1, 2 and 14: numbers over fills white with a black outline, one combat number size, and the
-- contrast of every such number against the fill and the track. Plain Lua with stubs; errors on failure.
local function read(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local function block(s, a, b) local i = assert(s:find(a, 1, true), a); local j = assert(s:find(b, i + #a, true), b); return s:sub(i, j - 1) end
local function test(name, fn) fn(); print("PASS 16.0 C readability: " .. name) end

local function frame()
    local f = {}
    function f.RegisterEvent() end
    function f.UnregisterAllEvents() end
    function f.SetScript(self, _, fn) self.script = fn end
    return f
end
_G.CreateFrame = function() return frame() end
local themeHooks = {}
local ns = { db = {} }
function ns:IsSecret(v) return type(v) == "table" and v.secret == true end
function ns:Guard(_, fn) return fn end
function ns:OnTheme(fn) themeHooks[#themeHooks + 1] = fn end
function ns:After(_, fn) fn() end
function ns:Unpaint(obj, method) obj.unpainted = method end
local refonts = 0
function ns.Refont(fs) refonts = refonts + 1; fs.font[2] = 10 * (fs.suiCombatNum and ns.CombatNumScale() or 1) end
-- the real WCAG helpers (AccessMore145.lua over ThemeLooks.lua's luminance)
local looks = read("FantasyGlassUI/ThemeLooks.lua")
assert(load("local ns=...\n" .. block(looks, "local function Clamp(x)", "ns.ThemeLooksContrast") .. "\n"))(ns)
local access = read("FantasyGlassUI/AccessMore145.lua")
assert(load("local ns=...\nlocal Secret=function(v) return ns:IsSecret(v) end\n" .. block(access, "local function ValidColor(v)", "-- What the words on a fill should be")))(ns)
assert(loadfile("FantasyGlassUI/Readable16C.lua"))("FantasyGlassUI", ns)

local function fs()
    local s = { font = { "Fonts\\FRIZQT__.TTF", 10, "" }, color = { 0.1, 0.1, 0.1 }, shadow = { 1, 1, 1, 0.3 } }
    function s.SetFont(self, p, size, flags) self.font = { p, size, flags } end
    function s.GetFont(self) return self.font[1], self.font[2], self.font[3] end
    function s.SetTextColor(self, r, g, b) self.color = { r, g, b } end
    function s.SetShadowColor(self, r, g, b, a) self.shadow = { r, g, b, a } end
    function s.SetShadowOffset() end
    return s
end

test("a number over a fill is white, with a black shadow and an OUTLINE that survives a refont", function()
    local s = fs()
    assert(ns.HaloNumber(s) == true)
    assert(rawget(s, "suiHalo") and rawget(s, "suiHaloFixed") and rawget(s, "suiCombatNum"))
    assert(s.color[1] == 1 and s.color[2] == 1 and s.color[3] == 1)
    assert(s.shadow[1] == 0 and s.shadow[4] == 1)
    assert(s.font[3]:find("OUTLINE", 1, true))
    assert(s.unpainted == "SetTextColor", "a theme repaint must not turn it back")
    s.color = { 0.2, 0.2, 0.2 }
    for _, h in ipairs(themeHooks) do h() end
    assert(s.color[1] == 1, "a theme change paints it white again")
end)

test("sizeOnly takes the combat size without recoloring; the switch off keeps the old look", function()
    local s = fs()
    ns.HaloNumber(s, true)
    assert(rawget(s, "suiCombatNum") and not rawget(s, "suiHalo") and s.color[1] == 0.1)
    ns.db.numberHalo16 = false
    local t = fs()
    ns.HaloNumber(t)
    assert(not rawget(t, "suiHalo") and t.color[1] == 0.1)
    ns.db.numberHalo16 = nil
    assert(ns.HaloNumber(nil) == false and ns.HaloNumber({}) == false)
end)

test("combat number size: clamped 70 to 200, hidden or bad values are 100, and the slider redraws every number", function()
    ns.db.combatNumSize16 = 150; assert(ns.CombatNumScale() == 1.5)
    ns.db.combatNumSize16 = 10; assert(ns.CombatNumScale() == 0.7)
    ns.db.combatNumSize16 = 999; assert(ns.CombatNumScale() == 2)
    ns.db.combatNumSize16 = { secret = true }; assert(ns.CombatNumScale() == 1)
    ns.db.combatNumSize16 = "x"; assert(ns.CombatNumScale() == 1)
    ns.db.combatNumSize16 = 0 / 0; assert(ns.CombatNumScale() == 1)
    ns.db.combatNumSize16 = 120
    local s = fs(); ns.HaloNumber(s)
    local before = refonts
    assert(ns:ApplyCombatNumbers16() >= 1 and refonts > before)
    assert(math.abs(s.font[2] - 12) < 1e-9, "the size follows the slider")
    local skin = read("FantasyGlassUI/Skin.lua")
    assert(skin:find('rawget(fs, "suiCombatNum") and ns.CombatNumScale', 1, true), "ns:Font multiplies by the combat number size")
end)

test("the fill check leaves a fixed halo alone", function()
    local paint = block(access, "function ns.FillWordsPaint(e, r, g, b, onFill)", "-- Keep the words on")
    local f = assert(load("local ns=...\n" .. paint .. "\nreturn ns.FillWordsPaint"))(ns)
    local s = fs(); rawset(s, "suiHaloFixed", true)
    assert(f({ fs = s }, 1, 1, 1, false) == "halo")
    assert(s.color[1] == 0.1, "untouched")
end)

test("every number over a fill is handed to ns.HaloNumber where it is made", function()
    local want = {
        { "FantasyGlassUI/DamageMeter.lua", "ns.HaloNumber(bar.value)", 2 },
        { "FantasyGlassUI/ThreatMeter.lua", "ns.HaloNumber(bar.pct)", 1 },
        { "FantasyGlassUI/Nameplates.lua", "ns.HaloNumber(h.text)", 1 },
        { "FantasyGlassUI/RaidFrames.lua", "ns.HaloNumber(b.status)", 1 },
        { "FantasyGlassUI/UnitFrames.lua", "ns.HaloNumber(f.pct)", 1 },
        { "FantasyGlassUI/MirrorBars.lua", "ns.HaloNumber(bar.time)", 1 },
        { "FantasyGlassUI/Timers.lua", "ns.HaloNumber(bar.time)", 1 },
        { "FantasyGlassUI/SwingTimer.lua", "ns.HaloNumber(b.time)", 1 },
    }
    for _, w in ipairs(want) do
        local text, n = read(w[1]), 0
        local at = 1
        while true do
            local i = text:find(w[2], at, true)
            if not i then break end
            n, at = n + 1, i + 1
        end
        assert(n == w[3], w[1] .. ": " .. w[2] .. " x" .. n)
    end
    local totems = read("FantasyGlassUI/Readable16C.lua")
    assert(totems:find("ns.HaloCooldownText(b.cd)", 1, true) and totems:find("ns.HaloNumber(words[2], true)", 1, true))
end)

-- Idea 14: 4.5:1 against the fill AND the track, for every fill and track the add-on draws a number on.
local function themes()
    local core = read("FantasyGlassUI/Core.lua")
    local t = {}
    local i = assert(core:find("ns.themes = {", 1, true)); local j = assert(core:find("\n}", i, true))
    assert(load("local ns=...\n" .. core:sub(i, j + 1)))(t)
    i = assert(core:find("ns.accents = {", 1, true)); j = assert(core:find("\n}", i, true))
    assert(load("local ns=...\n" .. core:sub(i, j + 1)))(t)
    return t
end
test("4.5:1 against both fill and track: every theme's tracks and accents, class colors and a full color grid", function()
    local t = themes()
    local tracks, fills = {}, {}
    local nThemes = 0
    for _, th in pairs(t.themes) do
        if type(th) == "table" then nThemes = nThemes + 1 end
        for _, k in ipairs({ "bg", "plate", "border" }) do if type(th) == "table" and type(th[k]) == "table" and type(th[k][1]) == "number" then tracks[#tracks + 1] = th[k] end end
    end
    for _, c in pairs(t.accents) do if type(c) == "table" and type(c[1]) == "number" then fills[#fills + 1] = c end end
    for _, c in ipairs({ { 0.78, 0.61, 0.43 }, { 0.96, 0.55, 0.73 }, { 0.67, 0.83, 0.45 }, { 1, 0.96, 0.41 }, { 1, 1, 1 },
                         { 0, 0.44, 0.87 }, { 0.41, 0.8, 0.94 }, { 0.58, 0.51, 0.79 }, { 1, 0.49, 0.04 },     -- class colors
                         { 0, 0, 1 }, { 1, 0, 0 }, { 1, 1, 0 }, { 0.3, 0.9, 0.4 }, { 1, 0.25, 0.25 }, { 1, 0.85, 0.2 } }) do     -- power and signal colors
        fills[#fills + 1] = c; tracks[#tracks + 1] = c
    end
    for r = 0, 10 do for g = 0, 10 do for b = 0, 10 do fills[#fills + 1] = { r / 10, g / 10, b / 10 } end end end
    assert(nThemes > 150 and #tracks > 400 and #fills > 1331)
    local worst, n = math.huge, 0
    for _, f in ipairs(fills) do
        for k = 1, #tracks, 7 do                               -- (every seventh track against every fill, and every track below)
            local ok, c = ns.HaloReadable(f, tracks[k])
            assert(ok, string.format("fill %.2f %.2f %.2f, track %.2f %.2f %.2f: %.2f", f[1], f[2], f[3], tracks[k][1], tracks[k][2], tracks[k][3], c or -1))
            if c < worst then worst = c end
            n = n + 1
        end
    end
    for _, tr in ipairs(tracks) do
        local ok = ns.HaloReadable({ 0.5, 0.5, 0.5 }, tr); assert(ok)
    end
    assert(worst >= 4.5, worst)
    print(string.format("  %d fill and track pairs, worst %.3f to 1", n, worst))
    assert(ns.HaloContrast(nil, {}) == nil and ns.HaloContrast({ { secret = true }, 0, 0 }, { 0, 0, 0 }) == nil)
end)
