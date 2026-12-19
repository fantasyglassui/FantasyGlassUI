-- (16.0, batch B) FantasyGlassUI/Signature16.lua on stubs: which colours are worn, zone moods keep every
-- panel's lightness, the look check, portraits per frame, sounds, the account theme, quiet strength, the
-- theme command's new words, the theme card and the pieces on the game's windows.
local function test(n, f) f(); print('PASS B16 runtime: ' .. n) end
local function frame()
    local f = { shown = false, regions = {} }
    local mt = { __index = function(t, k)
        if k == 'CreateTexture' then
            return function(self) local tx = frame(); self.regions[#self.regions + 1] = tx; return tx end
        end
        if k == 'IsShown' then return function(self) return self.shown end end
        if k == 'SetShown' then return function(self, v) self.shown = v and true or false end end
        if k == 'Show' then return function(self) self.shown = true end end
        if k == 'Hide' then return function(self) self.shown = false end end
        if k == 'SetTexture' then return function(self, p) self.path = p end end
        return function() end
    end }
    return setmetatable(f, mt)
end
_G.CreateFrame = function() return frame() end
_G.UIParent = frame()
_G.InCombatLockdown = function() return false end
_G.date = os.date
local inside, kind, resting = false, 'none', false
_G.IsInInstance = function() return inside, kind end
_G.IsResting = function() return resting end
_G.SOUNDKIT = { IG_CHARACTER_INFO_OPEN = 839, IG_CHARACTER_INFO_CLOSE = 840, U_CHAT_SCROLL_BUTTON = 1115, IG_SPELLBOOK_OPEN = 829 }
local played = {}
_G.PlaySound = function(id, ch) played[#played + 1] = { id, ch } end

local ns = { themes = {}, themeOrder = {}, db = { theme = 'SIG_GLACIER', signatureArtMode = 'BALANCED', ufPortrait = '3D' }, MEDIA = 'Media/', root = {} }
ns.accents = { AZURE = { .3, .6, 1 }, ICE = { .7, .9, 1 }, FROST = { .6, .8, 1 } }
function ns:IsSecret() return false end
function ns.Yes(v) return v == true end
function ns:Guard(_, fn) return fn end
function ns:OnTheme(fn) self.themeFns = self.themeFns or {}; self.themeFns[#self.themeFns + 1] = fn end
function ns:After(_, fn) fn() end
function ns:Tr(s) return s end
function ns:Print(...) self.printed = select('#', ...) > 0 and string.format(...) or '' end
function ns:Motion() return true end
function ns:Paint(obj, method, role) local list = rawget(obj, 'painted') or {}; rawset(obj, 'painted', list); list[method] = role end
function ns:NewText() return frame() end
function ns:ThemeName(key) return tostring(key) end
function ns.CelestialFor(k) return k end
assert(loadfile('FantasyGlassUI/SignatureThemes.lua'))('FantasyGlassUI', ns)
assert(loadfile('FantasyGlassUI/SignatureThemes16.lua'))('FantasyGlassUI', ns)
-- what the file wraps
local seen
function ns:BuildPalette() seen = self.themes[self.db.theme] end
function ns:ApplyAccent() end
function ns.DayLightAdjust(parts, colors) return parts, colors end
function ns:PaintPanel(f) if rawget(f, "suiPainted") then return nil end rawset(f, "suiPainted", true); return frame() end
function ns.StarcutStrength() return 1.2 end
local uiKits = {}
function ns.UISound(kit) uiKits[#uiKits + 1] = kit end
local logins = 0
function ns.CharThemeLogin() logins = logins + 1 end
local commands = {}
function ns:ThemeCommand(t) commands[#commands + 1] = t end
function ns:ApplyShotFrame() end
function ns:CharKey() return 'Me - Realm' end
assert(loadfile('FantasyGlassUI/Signature16.lua'))('FantasyGlassUI', ns)
local C = ns.SignatureColor

test('the design stays chosen; its high-contrast or day version lends its colours, high contrast first', function()
    ns.db.theme = 'SIG_GLACIER'
    assert(ns.SignatureWorn16('SIG_GLACIER', 12) == 'SIG_GLACIER')
    ns.db.sigDayNight16 = true
    assert(ns.SignatureWorn16('SIG_GLACIER', 12) == 'SIG_GLACIER_DAY16')
    assert(ns.SignatureWorn16('SIG_GLACIER', 22) == 'SIG_GLACIER' and ns.SignatureWorn16('SIG_GLACIER', 5) == 'SIG_GLACIER')
    ns.db.sigHighContrast16 = true
    assert(ns.SignatureWorn16('SIG_GLACIER', 12) == 'SIG_GLACIER_HC16')
    assert(ns.SignatureWorn16('SMOKE', 12) == 'SMOKE', 'only Signature designs have versions')
    local own = ns.themes.SIG_GLACIER
    ns:BuildPalette()
    assert(seen == ns.themes.SIG_GLACIER_HC16 and ns.themes.SIG_GLACIER == own and ns.db.theme == 'SIG_GLACIER')
    assert(ns.sigWorn16 == 'SIG_GLACIER_HC16')
    ns.db.sigHighContrast16, ns.db.sigDayNight16 = false, false
    ns:BuildPalette()
    assert(seen == own and ns.sigWorn16 == nil)
end)

test('zone moods: panels turn toward the place, keep their lightness, so every word keeps its contrast', function()
    local text = { .95, .95, .95 }
    for _, mood in pairs(ns.ZONE_MOODS16) do
        for _, c in ipairs({ { .07, .08, .10 }, { .20, .16, .30 }, { .80, .85, .90 }, { .5, .5, .5 } }) do
            local v = ns.MoodShift16(c, mood)
            assert(math.abs(C.luminance(v) - C.luminance(c)) <= .002)
            local a, b = ns.SignatureContrast16(text, c), ns.SignatureContrast16(text, v)
            assert(math.abs(a - b) / a < .01)
        end
    end
    local colors = { bg = { .1, .1, .12 }, window = { .1, .1, .12 }, text = text }
    local parts = { bg = { .1, .1, .12 } }
    local bgBefore = parts.bg
    ns.db.zoneMood16 = true
    inside, kind = true, 'raid'
    local p2, c2 = ns.DayLightAdjust(parts, colors)
    assert(c2 ~= colors and c2.window ~= colors.window and c2.text == text and colors.window[3] == .12, 'a new table; words untouched')
    assert(c2.window[3] > c2.window[2], 'raids lean violet')
    inside, kind, resting = false, 'none', false
    local _, c3 = ns.DayLightAdjust({ bg = { .1, .1, .1 } }, colors)
    assert(c3 == colors, 'out in the world: as it was')
    ns.db.zoneMood16 = false
    assert(p2.bg ~= bgBefore and bgBefore[3] == .12, 'the panel colour is a new table too')
end)

test('why this looks off: parts in the game look and what keeps the artwork away, each with its switch', function()
    local list = ns.LookOffList16({ unitFrames = false, minimap = true, themeDetails = false }, { signature = true, mode = 'MANUAL', highContrast = true, starcut = false })
    local by = {}
    for _, e in ipairs(list) do by[e.switch] = e end
    assert(by.unitFrames and by.signatureArtMode and by.sigHighContrast16 and by.themeDetails and by.sigEverywhere16 and by.starcutWindows)
    assert(not by.minimap)
    assert(#ns.LookOffList16({}, {}) == 0)
end)

test('a portrait style per frame; the general setting where none is chosen, and None always wins', function()
    ns.db.ufPortrait, ns.db.portraitTarget16, ns.db.portraitParty16 = '3D', 'SIGNATURE', '2D'
    assert(ns.PortraitStyleFor({ unit = 'target' }) == 'SIGNATURE' and ns.PortraitStyleFor({ unit = 'targettarget' }) == 'SIGNATURE')
    assert(ns.PortraitStyleFor({ unit = 'party3' }) == '2D' and ns.PortraitStyleFor({ unit = 'boss1' }) == '2D')
    assert(ns.PortraitStyleFor({ unit = 'player' }) == '3D')
    ns.db.portraitPlayer16 = 'BOGUS'
    assert(ns.PortraitStyleFor({ unit = 'player' }) == '3D')
    ns.db.ufPortrait = 'OFF'
    assert(ns.PortraitStyleFor({ unit = 'target' }) == 'OFF')
    ns.db.ufPortrait = '3D'
    ns.db.theme = 'SIG_GLACIER'
    assert(ns.PortraitSignatureArt16():find('glacier', 1, true))
end)

test('quiet sounds per design from the game kits, only when switched on, the usual sound otherwise', function()
    ns.db.theme = 'SIG_OBSIDIAN'
    assert(ns.SignatureSound16('IG_MAINMENU_OPEN') == nil)
    ns.db.sigSounds16 = true
    assert(ns.SignatureSound16('IG_MAINMENU_OPEN') == 839 and ns.SignatureSound16('IG_MAINMENU_CLOSE') == 840)
    assert(ns.SignatureSound16('SOMETHING_ELSE') == nil)
    ns.db.theme = 'SIG_GLACIER'
    assert(ns.SignatureSound16('IG_MAINMENU_OPEN') == 829, 'another design, another set')
    ns.UISound('IG_MAINMENU_OPEN')
    assert(#played == 1 and played[1][1] == 829 and #uiKits == 0)
    ns.db.sigSounds16 = false
    ns.UISound('IG_MAINMENU_OPEN')
    assert(#played == 1 and uiKits[1] == 'IG_MAINMENU_OPEN')
end)

test('the account theme: kept once, given to a character with none at its first login, never over its own', function()
    ns.db.theme, ns.db.accent = 'SIG_JADE', 'MINT'
    assert(ns:SetAccountTheme16() == 'SIG_JADE' and ns.root.accountTheme16[1] == 'SIG_JADE')
    assert(not ns.SeedAccountTheme16(), 'off: nothing given')
    ns.db.themeAccountDefault16 = true
    ns.CharThemeLogin()
    assert(logins == 1 and ns.root.charThemes['Me - Realm'][1] == 'SIG_JADE')
    ns.root.charThemes['Me - Realm'] = nil
    assert(not ns.SeedAccountTheme16(), 'a character seen once is not given it again')
    ns.root.accountSeen16 = nil
    ns.root.charThemes['Me - Realm'] = { 'SIG_RUBY' }
    assert(not ns.SeedAccountTheme16() and ns.root.charThemes['Me - Realm'][1] == 'SIG_RUBY', 'its own theme stays')
    ns.db.themeAccountDefault16 = false
end)

test('quiet designs: one low strength whatever the slider, only on a Signature design', function()
    ns.db.sigQuiet16, ns.db.theme = true, 'SIG_GLACIER'
    assert(ns.StarcutStrength() == ns.SIG_QUIET_STRENGTH16)
    ns.db.theme = 'SMOKE'
    assert(ns.StarcutStrength() == 1.2)
    ns.db.sigQuiet16, ns.db.theme = false, 'SIG_GLACIER'
    assert(ns.StarcutStrength() == 1.2)
end)

test('/fgui theme: mix, card, lookoff and account are new words; everything else as before', function()
    local opened = {}
    ns.ShowMixer16 = function() opened.mix = true end
    ns.ShowLookOff16 = function() opened.lookoff = true end
    ns.ShowThemeCard16 = function(_, key) opened.card = key or 'current' end
    ns:ThemeCommand('mix'); ns:ThemeCommand(' LOOKOFF '); ns:ThemeCommand('card')
    ns:ThemeCommand('char'); ns:ThemeCommand('Signature Glacier')
    assert(opened.mix and opened.lookoff and opened.card == 'current')
    assert(commands[1] == 'char' and commands[2] == 'Signature Glacier' and #commands == 2)
end)

test('the theme card: name, colours with their codes (the second accent for a design), a share code', function()
    function ns:ThemeColors(key) local t = self.themes[key]; return t and { style = t.style, bg = t.bg, border = t.border, text = t.text, plate = t.plate, accent = { 1, 0, 0 } } end
    ns.ThemeCode = function(def) return 'SUIT1!' .. def.name end
    local d = ns.ThemeCardData16('SIG_GLACIER')
    assert(d.code == 'SUIT1!SIG_GLACIER' and d.family == 'Glass' and #d.swatches == 6)
    assert(ns.ColorHex16({ 1, 0, .5 }) == 'FF0080' and ns.ColorHex16({ 2, -1, 0 }) == 'FF0000')
    assert(ns.ThemeCardData16('NOPE') == nil)
end)

test('the mixer steps through its choices both ways and wraps round', function()
    local list = { 'A', 'B', 'C' }
    assert(ns.NextMixChoice16(list, 'A', 1) == 'B' and ns.NextMixChoice16(list, 'C', 1) == 'A' and ns.NextMixChoice16(list, 'A', -1) == 'C')
    assert(ns.NextMixChoice16(list, 'Z', 1) == 'A' and ns.NextMixChoice16({}, 'A', 1) == nil)
    ns.db.theme = 'SIG_JADE'
    local c = ns.MixChoices16('colors')
    assert(#c == 30 and c[1] == 'SIG_OBSIDIAN', 'a design is offered once, not twice')
end)

test("the game's windows: pieces only with the switch and a Signature design, hidden again when either goes", function()
    local win, tip = frame(), frame()
    ns.db.theme, ns.db.sigEverywhere16 = 'SIG_ROYAL_SOVEREIGN', false
    assert(ns:PaintPanel(win, .97, false) and ns:PaintPanel(tip, .94, true))
    assert(rawget(win, 'sui16Sig') == nil, 'off: nothing made')
    ns.db.sigEverywhere16 = true
    ns:ApplySignatureEverywhere16()
    local p = rawget(win, 'sui16Sig')
    assert(p and #p.corners == 4 and #p.lines == 2 and #rawget(tip, 'sui16Sig').lines == 0)
    assert(p.corners[1].shown and p.corners[1].path:find('royal_sovereign', 1, true) and p.lines[1].shown)
    ns.db.theme = 'SMOKE'
    ns:ApplySignatureEverywhere16()
    assert(not p.corners[1].shown and not p.lines[1].shown)
    ns.db.theme, ns.db.signatureArtMode = 'SIG_GLACIER', 'MANUAL'
    ns:ApplySignatureEverywhere16()
    assert(not p.corners[1].shown, 'Manual: no Signature artwork')
    ns.db.signatureArtMode, ns.db.sigEverywhere16 = 'BALANCED', false
    ns:ApplySignatureEverywhere16()
    assert(not p.lines[1].shown)
end)

test('the level-up card shows only with its switch, with the design star', function()
    ns.db.sigLevelUp16 = false
    assert(ns:ShowLevelMoment16(20) == nil)
    ns.db.sigLevelUp16, ns.db.theme = true, 'SIG_ASTRAL'
    local card = ns:ShowLevelMoment16(20)
    assert(card and card.shown and card.star.path:find('astral', 1, true))
    ns.db.sigLevelUp16 = false
end)
