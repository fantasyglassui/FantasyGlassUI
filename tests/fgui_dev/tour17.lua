-- (17.0 in Fantasy Glass UI: the "What changed" tour) A short guided tour the first time a player who used 16.2 opens
-- 17.0 (FantasyGlassUI_Remastered/Presentation/Tour.lua): shown once for a character with a 16.2 profile, never for a
-- new player (who gets the guided setup); Skip and the last step set an account flag in 17.0's saved data; /fgui tour
-- replays it; Back and Next walk the steps in order; a fight or Escape closes it and /fgui tour picks up the same step;
-- it never opens over the guided setup, the studio's Review or Move; one greeting only; every word translated.
unpack = unpack or table.unpack
local n = 0
local function test(name, fn) fn(); n = n + 1; print('PASS tour17: ' .. name) end
local function read(p) local f = assert(io.open(p)); local s = f:read('*a'); f:close(); return s end
local saved = { F17 = _G.FantasyGlassUI17, DB = _G.FantasyGlassUIDB, DB27 = _G.FantasyGlassUIRemastered27DB,
    UIParent = _G.UIParent, CreateFrame = _G.CreateFrame, Launcher = _G.FantasyGlassUILauncher }

-- Stand-in widgets: every method a no-op unless given here.
local function Widget(kind)
    local w = { kind = kind, shown = false, scripts = {} }
    local m = {}
    function m.Show(self) self.shown = true end
    function m.Hide(self)
        local was = self.shown
        self.shown = false
        if was and self.scripts.OnHide then self.scripts.OnHide(self) end
    end
    function m.IsShown(self) return self.shown end
    function m.IsVisible(self) return self.shown end
    function m.SetText(self, s) self.text = s end
    function m.GetText(self) return self.text end
    function m.SetScript(self, k, fn) self.scripts[k] = fn end
    function m.GetScript(self, k) return self.scripts[k] end
    function m.GetWidth() return 400 end
    function m.GetHeight() return 200 end
    function m.SetPropagateKeyboardInput(self, on) self.propagate = on end
    function m.EnableKeyboard(self, on) self.keyboard = on end
    function m.CreateTexture() return Widget('Texture') end
    function m.CreateFontString() return Widget('FontString') end
    return setmetatable(w, { __index = function(_, k) return m[k] or (type(k) == 'string' and k:match('^%u') and function() end) or nil end })
end

local function Build(o)
    o = o or {}
    local F = { character = 'Mira-Realm', writable = o.writable ~= false, safe = false, said = {}, commands = {} }
    local combat = false
    F.T = function(s) return s end
    F.say = function(s) F.said[#F.said + 1] = s end
    F.try = function(_, _, fn, ...) return pcall(fn, ...) end
    F.copy = function(t) return t end
    F.finite = function(v) return type(v) == 'number' and v == v and v > -math.huge and v < math.huge end
    F.layout = { place = function() end }
    F.client = { locked = function() return combat end, legacyProfile = function(root) return root.chars[F.character] end,
        character = function() return F.character end }
    function F.clean(s, max) return type(s) == 'string' and #s > 0 and #s <= (max or 64) end
    _G.FantasyGlassUI17 = F
    assert(loadfile('FantasyGlassUI_Remastered/Configuration/Legacy.lua'))('FantasyGlassUI_Remastered', F)
    _G.FantasyGlassUIDB = o.legacy ~= false and { chars = { ['Mira-Realm'] = 'Main' }, profiles = { Main = { theme = 'SIG_AURORA' } } } or nil
    local root = o.root or { schema = 27, characters = {} }
    _G.FantasyGlassUIRemastered27DB = o.published ~= false and root or nil
    F.store = { root = root, published = _G.FantasyGlassUIRemastered27DB,
        validRoot = function(db) return type(db) == 'table' and db.schema == 27 and type(db.characters) == 'table' end }
    F.current = {}
    F.style = { forView = function() return { bg = { 0, 0, 0 }, accent = { 1, 1, 1 }, title = { 1, 1, 1 }, light = { 1, 1, 1 },
        button = { 0, 0, 0 }, selection = { 0, 0, 0 } } end }
    F.finishUI = setmetatable({}, { __index = function() return function() end end })
    local buttons = {}
    F.ui = setmetatable({
        panel = function() local p = Widget('Frame'); p.buttons = {}; p.fill = Widget('Texture'); p.line = Widget('Texture'); return p end,
        label = function() return Widget('FontString') end,
        rect = function() local t = Widget('Texture'); t.shown = true; return t end,
        button = function(p, _, _, _, _, label, fn)
            local b = Widget('Button'); b.label, b.fn, b.shown = label, fn, true
            b.caption = Widget('FontString'); b.caption.text = label
            function b.available(self, on) self.inactive = not on end
            buttons[#buttons + 1] = b
            if p and p.buttons then p.buttons[#p.buttons + 1] = b end
            return b
        end,
    }, { __index = function() return function() end end })
    F.ui.previewButton = F.ui.button
    _G.UIParent = Widget('Frame')
    _G.CreateFrame = function(kind) return Widget(kind) end
    _G.FantasyGlassUILauncher = o.launcher and (function() local b = Widget('Button'); b.shown = true; return b end)() or nil
    -- the studio and its guided setup, as the Options pack leaves them (FantasyGlassUI_Remastered_Options)
    local hub = { page = 'Home', panel = Widget('Frame') }
    F.setup = { panel = Widget('Frame') }
    F.workspace = {}
    F.providers = { providers = o.noStudio and {} or { Options = hub } }
    F.command = function(cmd, args) F.commands[#F.commands + 1] = cmd .. (args ~= '' and ' ' .. args or '') end
    assert(loadfile('FantasyGlassUI_Remastered/Presentation/Tour.lua'))('FantasyGlassUI_Remastered', F)
    local function find(label)
        for i = #buttons, 1, -1 do local b = buttons[i]; if b.label == label then return b end end
    end
    local function press(label) local b = assert(find(label), label); assert(b.shown and not b.inactive, label .. ' is not available'); b.fn(b) end
    return F, {
        hub = hub, press = press, find = find,
        fight = function(on) combat = on; if on then F.tour.pause('combat') end end,
        key = function(key) local k = F.tour.keyFrame; k.scripts.OnKeyDown(k, key) end,
    }
end
local function title(F) return F.tour.panel.title.text end

test('a character with a 16.2 profile sees the tour once, a few seconds after login, with no chat line of its own', function()
    local F = Build()
    assert(F.tour.due())
    F.tour.login()
    assert(not F.tour.shown(), 'not at once: after the greeting')
    F.tour.tick(1); assert(not F.tour.shown())
    F.tour.tick(5)
    assert(F.tour.shown() and F.tour.step == 1 and title(F) == F.tour.steps[1].title)
    assert(#F.said == 0, 'the greeting already named it')
end)

test('a new player (no 16.2 profile) does not: the guided setup is theirs', function()
    local F = Build({ legacy = false })
    assert(not F.tour.due())
    F.tour.login(); F.tour.tick(10)
    assert(not F.tour.shown())
end)

test('Next and Back walk the steps in order; step dots are textures, one lit per step', function()
    local F, G = Build()
    local steps = F.tour.steps
    assert(#steps >= 5 and #steps <= 7, 'five to seven steps')
    F.tour.open()
    local back = G.find('Back')
    assert(F.tour.step == 1 and (not back.shown or back.inactive), 'no Back on the first step')
    for i = 2, #steps do G.press('Next'); assert(F.tour.step == i and title(F) == steps[i].title, 'step ' .. i) end
    for i = #steps - 1, 1, -1 do G.press('Back'); assert(F.tour.step == i and title(F) == steps[i].title, 'back to ' .. i) end
    local dots = F.tour.panel.dots
    assert(#dots == #steps)
    for _, d in ipairs(dots) do assert(d.kind == 'Texture', 'a dot is a texture, not a glyph') end
    F.tour.go(3)
    assert(dots[3].lit and not dots[1].lit and not dots[2].lit)
    for _, s in ipairs(steps) do
        assert(not (s.title .. s.text):find('[\226\194]'), 'no characters the game font cannot draw: ' .. s.title)
    end
end)

test('Skip sets the flag in 17.0\'s saved data; it is not shown again', function()
    local F, G = Build()
    F.tour.open(); G.press('Next'); G.press('Skip tour')
    assert(not F.tour.shown() and _G.FantasyGlassUIRemastered27DB.tour == 'skipped')
    assert(not F.tour.due())
    F.tour.login(); F.tour.tick(10)
    assert(not F.tour.shown())
end)

test('the last step finishes it (flag set) and offers "Bring your 16.2 settings", which opens its review', function()
    local F, G = Build()
    F.tour.open()
    for _ = 2, #F.tour.steps do G.press('Next') end
    assert(F.tour.step == #F.tour.steps and not G.find('Next').shown)
    local bring = G.find('Bring your 16.2 settings')
    assert(bring and bring.shown, 'the 16.2 step is offered on the last card')
    G.press('Bring your 16.2 settings')
    assert(_G.FantasyGlassUIRemastered27DB.tour == 'done' and not F.tour.shown())
    assert(F.commands[#F.commands] == 'legacyreview')
    local F2, G2 = Build()
    F2.tour.open(); for _ = 2, #F2.tour.steps do G2.press('Next') end
    G2.press('Done')
    assert(_G.FantasyGlassUIRemastered27DB.tour == 'done' and not F2.tour.due())
end)

test('an unpublished 17.0 database is published with the flag; a database that changed under us is left alone', function()
    local F, G = Build({ published = false })
    assert(_G.FantasyGlassUIRemastered27DB == nil)
    F.tour.open(); G.press('Skip tour')
    assert(_G.FantasyGlassUIRemastered27DB == F.store.root and F.store.published == F.store.root and F.store.root.tour == 'skipped')
    local F2, G2 = Build()
    local other = { schema = 27, characters = {} }
    _G.FantasyGlassUIRemastered27DB = other
    F2.tour.open(); G2.press('Skip tour')
    assert(other.tour == nil and F2.store.root.tour == nil, 'not written over another table')
    assert(not F2.tour.due(), 'still not shown again this session')
    local F3, G3 = Build({ writable = false })
    F3.tour.open(); G3.press('Skip tour')
    assert(F3.store.root.tour == nil and not F3.tour.due())
end)

test('/fgui tour replays it after it was finished, from the start; with no 16.2 profile too', function()
    local F, G = Build({ root = { schema = 27, characters = {}, tour = 'done' } })
    assert(not F.tour.due())
    assert(F.tour.command('') == nil and F.tour.shown() and F.tour.step == 1)
    G.press('Next'); G.press('Skip tour')
    assert(F.tour.command('') == nil and F.tour.step == 1)
    local F2 = Build({ legacy = false })
    assert(F2.tour.command('') == nil and F2.tour.shown())
end)

test('a fight closes it at once; it does not open in one; /fgui tour picks up the same step', function()
    local F, G = Build()
    F.tour.open(); G.press('Next'); G.press('Next')
    G.fight(true)
    assert(not F.tour.shown() and F.tour.step == 3)
    assert(#F.said == 1, 'says once where to pick it up')
    assert(F.tour.command('') ~= nil and not F.tour.shown(), 'not in a fight')
    G.fight(false)
    assert(F.tour.command('') == nil and F.tour.shown() and F.tour.step == 3)
    assert(_G.FantasyGlassUIRemastered27DB.tour == nil, 'a fight is not a skip')
    -- the login wait: a fight then keeps it waiting, it opens after
    local F2, G2 = Build()
    F2.tour.login(); G2.fight(true); F2.tour.tick(10)
    assert(not F2.tour.shown())
    G2.fight(false); F2.tour.tick(1)
    assert(F2.tour.shown())
end)

test('Escape closes it (the key goes no further), keeping the step; other keys go on to the game', function()
    local F, G = Build()
    F.tour.open(); G.press('Next')
    G.key('W')
    assert(F.tour.shown() and F.tour.keyFrame.propagate == true)
    G.key('ESCAPE')
    assert(not F.tour.shown() and F.tour.keyFrame.propagate == false and F.tour.step == 2)
    assert(_G.FantasyGlassUIRemastered27DB.tour == nil, 'Escape is not a skip')
    assert(F.tour.command('') == nil and F.tour.step == 2)
end)

test('it never opens over the guided setup, the studio\'s Review or Move, and steps aside when they open', function()
    local F, G = Build()
    F.workspace.active = F.setup; F.setup.panel.shown = true
    assert(F.tour.command('') ~= nil and not F.tour.shown())
    F.tour.login(); F.tour.tick(10); assert(not F.tour.shown())
    F.workspace.active = nil; F.setup.panel.shown = false
    G.hub.page = 'Review'; G.hub.panel.shown = true
    assert(F.tour.command('') ~= nil and not F.tour.shown())
    G.hub.panel.shown = false
    G.hub.page = 'Home'; G.hub.moving = true
    assert(F.tour.command('') ~= nil and not F.tour.shown())
    G.hub.moving = nil
    assert(F.tour.command('') == nil and F.tour.shown())
    G.press('Next')
    G.hub.page = 'Review'; G.hub.panel.shown = true
    F.tour.tick(.5)
    assert(not F.tour.shown() and F.tour.step == 2, 'steps aside, keeping its place')
    -- the studio's other pages are fine
    local F2 = Build()
    F2.providers.providers.Options.panel.shown = true
    assert(F2.tour.command('') == nil and F2.tour.shown())
end)

test('the studio step points at the minimap button while it is shown', function()
    local F, G = Build({ launcher = true })
    F.tour.open()
    local mark = F.tour.mark
    local at
    for i, s in ipairs(F.tour.steps) do if s.point == 'launcher' then at = i end end
    assert(at, 'a step points at the studio button')
    assert(not (mark and mark.shown))
    for _ = 2, at do G.press('Next') end
    assert(F.tour.mark.shown, 'highlighted on its step')
    G.press('Next')
    assert(not F.tour.mark.shown)
    G.press('Back'); assert(F.tour.mark.shown)
    G.key('ESCAPE'); assert(not F.tour.mark.shown, 'every exit clears the highlight')
    local F2, G2 = Build()
    F2.tour.open(); for _ = 2, at do G2.press('Next') end
    assert(not (F2.tour.mark and F2.tour.mark.shown), 'no button, no mark')
end)

test('one greeting: the first line offers the tour next to the guided setup, in place of the 16.2 step', function()
    local s = read('FantasyGlassUI_Remastered/Bootstrap/Launch.lua')
    assert(s:find('F.T("Take the tour").."  /fgui tour"', 1, true), 'the greeting names the tour')
    assert(s:find('local legacy=not D.row and (tour or', 1, true), 'the tour takes the place of the 16.2 step')
    assert(s:find('F.tour.login()', 1, true) and s:find('if cmd=="tour" then return F.extras.tour(args) end', 1, true))   -- (17.0: through the extras loader)
    assert(s:find('if F.tour then F.tour.pause("combat") end', 1, true), 'the fight closes it with the editors')
    local core = read('FantasyGlassUI/Core.lua')
    assert(core:find('if not (ns.Remastered17 and ns.Remastered17()) then', 1, true), '16.x stays quiet while 17.0 greets')
    local r = read('FantasyGlassUI/Remaster17.lua')
    assert(r:find('tour = "bare"', 1, true) and r:find(' tour ', 1, true), 'the core passes /fgui tour to 17.0, /fgui tour windows stays')
    assert(r:find('{ "/fgui tour", ', 1, true))
    assert(read('FantasyGlassUI/README.md'):find('| `/fgui tour` | What changed in 17.0', 1, true))
    assert(read('FantasyGlassUI_Remastered_Extras/FantasyGlassUI_Remastered_Extras.toc'):find('Presentation\\Tour.lua', 1, true))
end)

test('every step and button is translated in all eight languages, 16.x help line too', function()
    local F = Build()
    local want = { 'Take the tour', 'Skip tour', 'Back', 'Next', 'Done', 'What changed in 17.0',
        'The tour waits. /fgui tour picks it up again.', 'The tour waits until the fight is over.',
        'Close the guided setup, Review or Move first, then type /fgui tour.' }
    for _, s in ipairs(F.tour.steps) do want[#want + 1] = s.title; want[#want + 1] = s.text end
    local got
    _G.FantasyGlassUI17 = { api = 1, version = 'test', providers = { register = function(_, _, l) got = l end } }
    assert(loadfile('FantasyGlassUI_Remastered_Locales/Languages.lua'))()
    for _, code in ipairs({ 'deDE', 'frFR', 'esES', 'itIT', 'ptBR', 'ruRU', 'koKR', 'zhCN' }) do
        for _, k in ipairs(want) do
            assert(type(got[code][k]) == 'string' and got[code][k] ~= '' and got[code][k] ~= k, code .. ': ' .. k)
        end
    end
    local src = read('FantasyGlassUI_Locales/Locales17.lua')
    assert(src:find('"what changed in 17.0: a short tour', 1, true))
end)

_G.FantasyGlassUI17, _G.FantasyGlassUIDB, _G.FantasyGlassUIRemastered27DB = saved.F17, saved.DB, saved.DB27
_G.UIParent, _G.CreateFrame, _G.FantasyGlassUILauncher = saved.UIParent, saved.CreateFrame, saved.Launcher
assert(n == 13)
