-- (16.0.1) The class sigils in each family's cut (tools/art16/make_emblems16.py): every class has all three sheets,
-- each the same size as the hand-drawn one, so the sixteen frames line up.
local function test(n, f) f(); print('PASS E16 sigils: ' .. n) end
local function size(p)
    local f = io.open(p, 'rb')
    if not f then                                   -- (17.0) the .blp twin (tools/art_blp.py): BLP2 width/height at 13-20
        f = io.open((p:gsub('%.tga$', '.blp')), 'rb'); if not f then return nil end
        local h = f:read(20); f:close()
        assert(h:sub(1, 4) == 'BLP2', p)
        return h:byte(13) + h:byte(14) * 256, h:byte(17) + h:byte(18) * 256
    end
    local h = f:read(18); f:close()
    return h:byte(13) + h:byte(14) * 256, h:byte(15) + h:byte(16) * 256
end
test('every class has a Glass, Fantasy and Celestial sheet the size of its own', function()
    for _, c in ipairs({ 'DEATHKNIGHT', 'DEMONHUNTER', 'DRUID', 'EVOKER', 'HUNTER', 'MAGE', 'MONK', 'PALADIN', 'PRIEST', 'ROGUE',
                         'SHAMAN', 'WARLOCK', 'WARRIOR' }) do
        local w, h = size('FantasyGlassUI/Media/emblem/' .. c .. '.tga')
        assert(w == 256 and h == 256, c .. ': the hand-drawn sheet')
        for _, fam in ipairs({ 'glass', 'fantasy', 'celestial' }) do
            local fw, fh = size('FantasyGlassUI/Media/emblem/' .. c .. '_' .. fam .. '.tga')
            assert(fw == w and fh == h, c .. '_' .. fam .. ' missing or the wrong size')
        end
    end
end)
