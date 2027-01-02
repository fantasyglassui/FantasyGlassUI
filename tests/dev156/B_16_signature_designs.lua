-- (16.0, batch B) The further Signature designs, their day and high-contrast versions and mixed designs
-- (FantasyGlassUI/SignatureThemes16.lua). Plain Lua: loads the two files on a stub table and checks them.
local function test(n, f) f(); print('PASS B16 designs: ' .. n) end
-- (17.0) art ships as .blp (tools/art_blp.py) or stays .tga: either file is the picture
local function exists(p) local f = io.open(p, 'rb') or io.open((p:gsub('%.tga$', '.blp')), 'rb'); if f then f:close(); return true end return false end
local ns = { themes = {}, themeOrder = { 'SMOKE', 'FOREST' }, db = { theme = 'SIG_GLACIER', signatureArtMode = 'BALANCED' }, MEDIA = 'Media/' }
ns.themes.SMOKE = { name = 'Glass: Smoke', style = 'GLASS', accent = 'AZURE', bg = { .1, .1, .1 }, border = { .5, .5, .5 }, text = { 1, 1, 1 } }
ns.themes.FOREST = { name = 'Fantasy: Forest', style = 'FANTASY', accent = 'EMERALD', bg = { .1, .2, .1 }, border = { .4, .6, .4 }, text = { 1, 1, 1 } }
ns.accents = { AZURE = { .3, .6, 1 } }
function ns:IsSecret() return false end
assert(loadfile('FantasyGlassUI/SignatureThemes.lua'))('FantasyGlassUI', ns)
assert(loadfile('FantasyGlassUI/SignatureThemes16.lua'))('FantasyGlassUI', ns)
local C = ns.SignatureColor
local function contrast(a, b)
    local x, y = C.luminance(a), C.luminance(b)
    if x < y then x, y = y, x end
    return (x + .05) / (y + .05)
end

test('fifteen more designs, five a family, listed after the first fifteen and before every older theme', function()
    assert(#ns.SIGNATURE_ORDER == 15 and #ns.SIGNATURE_ORDER16 == 15)
    local fam = {}
    for i, k in ipairs(ns.SIGNATURE_ORDER16) do
        local t, m = ns.themes[k], ns.SIGNATURE_THEMES[k]
        assert(t and m and t.signature and m.added16, k)
        fam[m.family] = (fam[m.family] or 0) + 1
        assert(ns.themeOrder[15 + i] == k, k)
        assert(type(m.description) == 'string' and m.description ~= '' and ns.SIGNATURE_WORDS16[k], k)
    end
    assert(fam.GLASS == 5 and fam.FANTASY == 5 and fam.CELESTIAL == 5)
    assert(ns.themeOrder[31] == 'SMOKE' and ns.themeOrder[32] == 'FOREST')
end)

test('every new design has its own art folder, and every path it gives is a shipped picture', function()
    local n = 0
    for _, k in ipairs(ns.SIGNATURE_ORDER16) do
        local m = ns.SIGNATURE_THEMES[k]
        local folder = ns.SignatureFolder(m)
        assert(folder == k:sub(5):lower(), k .. ' has its own folder (16.0.1)')
        ns.db.theme = k
        for _, role in ipairs({ 'ring', 'ring_shine', 'facet_ring', 'aura_ring', 'round_ring', 'gem_ring', 'map_cut_ring', 'star', 'bar_edge', 'bar_glow',
                                'corner', 'panel', 'pane', 'sky_feature', 'constellation', 'action_ring', 'slot_ring', 'control_ring', 'divider' }) do
            local p = ns.SignatureTexturePath(k, role, 'windows')
            if p then
                assert(p:find('signature\\' .. folder .. '\\', 1, true), p)
                assert(exists('FantasyGlassUI/Media/starcut/' .. p:gsub('\\', '/') .. '.tga'), p)
                n = n + 1
            end
        end
        if m.material then assert(exists('FantasyGlassUI/Media/panel_' .. m.material .. '.tga')) end
        if m.corner then assert(exists('FantasyGlassUI/Media/corner_' .. m.corner .. '.tga')) end
    end
    assert(n > 200)
end)

test('day versions: light panels, dark words at 7:1 on panel, plate and header band, quieter words 4.5:1, a rim you can see', function()
    local all = ns.SignatureDesignList16()
    assert(#all == 30)
    for _, k in ipairs(all) do
        local v = ns.themes[ns.SIGNATURE_VARIANTS16[k].DAY]
        assert(v and v.variant16 == 'DAY' and v.variantOf16 == k and v.style == ns.themes[k].style)
        assert(C.luminance(v.bg) > .18, k .. ' day panel is light')
        local band = C.mix(v.bg, v.text, .08)
        for _, g in ipairs({ v.bg, v.plate, band }) do assert(contrast(v.text, g) >= 7, k .. ' day words') end
        assert(contrast(v.dim, v.bg) >= 4.5 and contrast(v.dim, v.plate) >= 4.5, k .. ' day dim words')
        assert(contrast(v.border, v.bg) >= 2.5, k .. ' day rim')
        -- the game's windows keep a dark panel on a light theme (LightPanels.lua): white and gold must read on it
        local ink = { .035 + v.border[1] * .13, .035 + v.border[2] * .13, .035 + v.border[3] * .13 }
        assert(contrast({ 1, 1, 1 }, ink) >= 7 and contrast({ 1, .82, 0 }, ink) >= 7, k .. ' game windows on the day version')
    end
end)

test('high-contrast versions: the same family and artwork, near-black panels, white words, a bright rim', function()
    for _, k in ipairs(ns.SignatureDesignList16()) do
        local key = ns.SIGNATURE_VARIANTS16[k].HC
        local v, m = ns.themes[key], ns.SIGNATURE_THEMES[key]
        assert(v.style == ns.themes[k].style and m.family == ns.SIGNATURE_THEMES[k].family)
        assert(contrast(v.text, v.bg) >= 15 and contrast(v.text, v.plate) >= 12, k)
        assert(contrast(v.dim, v.bg) >= 12 and contrast(v.border, v.bg) >= 5, k)
        assert(ns.SignatureFolder(m) == ns.SignatureFolder(ns.SIGNATURE_THEMES[k]))
        ns.db.theme = key
        assert(ns.SignatureTexturePath(key, 'ring', 'portraits'))
        assert(ns.SignatureBase16(key) == k and ns.SignatureBase16(k) == k)
    end
    for _, k in ipairs(ns.themeOrder) do assert(not ns.themes[k].variant16, 'versions are never listed in the picker') end
end)

test('mixed designs: kept by name, listed with your own themes, each part from its own design; bad ones dropped', function()
    ns.db = { theme = 'SMOKE', sigMixes16 = {
        Mine = { rims = 'SIG_GLACIER', bars = 'SIG_DRAGONFIRE', corners = 'SIG_ROYAL_SOVEREIGN', colors = 'SIG_NEBULA' },
        Bad = { rims = 'SIG_NOPE', bars = 'SIG_GLACIER', corners = 'SIG_GLACIER', colors = 'SMOKE' },
        Own = { rims = 'SIG_GLACIER', bars = 'SIG_GLACIER', corners = 'SIG_GLACIER', colors = 'U:Mine' } } }
    ns:RegisterSignatureMixes16()
    local t = ns.themes['M16:Mine']
    assert(t and t.mix16 and not ns.themes['M16:Bad'] and not ns.themes['M16:Own'])
    assert(ns.SignaturePickerGroup(t) == 'MINE')
    assert(t.style == 'CELESTIAL' and t.accent == ns.themes.SIG_NEBULA.accent and t.bg ~= ns.themes.SIG_NEBULA.bg and t.bg[1] == ns.themes.SIG_NEBULA.bg[1])
    local listed = 0
    for _, k in ipairs(ns.themeOrder) do if k == 'M16:Mine' then listed = listed + 1 end end
    assert(listed == 1)
    ns.db.theme = 'M16:Mine'
    assert(ns.SignatureTexturePath('M16:Mine', 'ring', 'portraits'):find('glacier', 1, true))
    assert(ns.SignatureTexturePath('M16:Mine', 'bar_glow', 'bars'):find('dragonfire', 1, true))
    assert(ns.SignatureTexturePath('M16:Mine', 'corner', 'windows'):find('royal_sovereign', 1, true))
    assert(ns.SignatureArtDesign('M16:Mine', 'portraits') == ns.SIGNATURE_THEMES.SIG_GLACIER.art)
    ns:RegisterSignatureMixes16()
    listed = 0
    for _, k in ipairs(ns.themeOrder) do if k == 'M16:Mine' then listed = listed + 1 end end
    assert(listed == 1, 'registered twice is listed once')
    assert(ns:SaveSignatureMix16('  Two  ', { rims = 'SIG_JADE', bars = 'SIG_JADE', corners = 'SIG_SUNFORGED', colors = 'SIG_JADE' }) == 'M16:Two')
    assert(not ns:SaveSignatureMix16('', { rims = 'SIG_JADE', bars = 'SIG_JADE', corners = 'SIG_JADE', colors = 'SIG_JADE' }))
    assert(not ns:SaveSignatureMix16('Three', { rims = 'SIG_JADE', bars = 'SIG_JADE', corners = 'SIG_JADE_DAY16', colors = 'SIG_JADE' }), 'a version is not a design')
    assert(ns:DeleteSignatureMix16('Mine') and not ns.themes['M16:Mine'] and not ns.SIGNATURE_THEMES['M16:Mine'])
    for _, k in ipairs(ns.themeOrder) do assert(k ~= 'M16:Mine') end
    assert(ns.db.theme ~= 'M16:Mine', 'the deleted mix is no longer worn')
end)

test('16.0.1: every Signature design has a crest and splash art, and their paths name the design\'s own folder', function()
    local n = 0
    for _, list in ipairs({ ns.SIGNATURE_ORDER or {}, ns.SIGNATURE_ORDER16 or {} }) do
        for _, k in ipairs(list) do
            local folder = ns.SignatureFolder(ns.SIGNATURE_THEMES[k])
            assert(exists('FantasyGlassUI/Media/starcut/signature/' .. folder .. '/crest.tga'), k .. ': no crest')
            assert(exists('FantasyGlassUI/Media/starcut/signature/' .. folder .. '/splash.tga'), k .. ': no splash art')
            if ns.SignatureSplashPath16 then local sp = ns.SignatureSplashPath16(k); assert(sp and sp:find('signature\\' .. folder .. '\\splash', 1, true) and not sp:find('%.tga$'), tostring(sp)) end
            if ns.SignatureCrestPath16 then
                local p = ns.SignatureCrestPath16(k)
                assert(p and p:find('signature\\' .. folder .. '\\crest', 1, true) and not p:find('%.tga$'), tostring(p))
            end
            n = n + 1
        end
    end
    assert(n == 30, 'expected 30 designs, got ' .. n)
end)
