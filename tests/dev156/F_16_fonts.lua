-- (16.0.1) Lettering polish: the measured font data (FantasyGlassUI/FontMetrics.lua, tools/fonts/measure_fonts.py),
-- the optical sizes and the Russian stand-in faces. Plain Lua on a stub table.
local function test(n, f) f(); print('PASS F16 fonts: ' .. n) end
local function exists(p) local f = io.open(p, 'rb'); if f then f:close(); return true end return false end
local ns = {}
_G.FantasyGlassUI = ns
assert(loadfile('FantasyGlassUI/FontMetrics.lua'))('FantasyGlassUI', ns)
local core = assert(io.open('FantasyGlassUI/Core.lua', 'rb')):read('*a')

test('every font the lettering styles name is shipped and measured', function()
    local n = 0
    for file in core:gmatch('"([%w%-]+%.ttf)"') do
        assert(exists('FantasyGlassUI/Media/' .. file), file .. ' is not in Media')
        assert(type(ns.FONT_XHEIGHT[file]) == 'number', file .. ' was not measured')
        n = n + 1
    end
    assert(n > 40, 'expected the style table, found ' .. n .. ' faces')
end)

test('optical sizes only ever make a face larger, never by more than 15%, and leave the default alone', function()
    for file, k in pairs(ns.FONT_OPTICAL) do assert(k >= 1 and k <= 1.15, file .. ' ' .. k) end
    assert(ns.FONT_OPTICAL['Exo2-Medium.ttf'] == nil and ns.FONT_OPTICAL['Exo2-SemiBold.ttf'] == nil)
    assert(ns.FONT_OPTICAL['Forum-Regular.ttf'] and ns.FONT_OPTICAL['Spectral-Medium.ttf'], 'the small-lettered faces are enlarged')
    assert(ns.FONT_OPTICAL['PirataOne-Regular.ttf'] == nil, 'a big-lettered heading face is not made smaller')
end)

test('the Russian stand-in faces all have Cyrillic', function()
    for _, file in ipairs({ 'Exo2-Medium.ttf', 'Exo2-SemiBold.ttf', 'RussoOne-Regular.ttf', 'Spectral-Medium.ttf', 'Spectral-SemiBold.ttf',
                            'AlegreyaSans-Medium.ttf', 'Play-Regular.ttf' }) do
        assert(ns.FONT_CYRILLIC[file], file .. ' lacks Cyrillic')
    end
    assert(not ns.FONT_CYRILLIC['Barlow-Medium.ttf'], 'Barlow has no Cyrillic: it needs its stand-in')
    for file in core:gmatch('ru[BT][oi][dt][yl]e?,? ?[^"\n]-"([%w%-]+%.ttf)"') do
        assert(ns.FONT_CYRILLIC[file], 'stand-in ' .. file .. ' lacks Cyrillic')
    end
end)
