-- (17.0) The first-run offer of a 16.2 profile: guided setup's "Bring your 16.2 settings" step and the first greeting
-- open the legacy review (Profiles > Legacy); nothing is applied before it (Legacy.lua B.offer, Setup.lua, Launch.lua).
local n = 0
local function test(name, fn) fn(); n = n + 1; print('PASS legacy_offer17: ' .. name) end
local function read(p) local f = assert(io.open(p)); local s = f:read('*a'); f:close(); return s end
local saved = { F17 = _G.FantasyGlassUI17, DB = _G.FantasyGlassUIDB, UIParent = _G.UIParent }
unpack = unpack or table.unpack

local function Core()
    local F = { settings = {}, store = {}, layout = {}, character = 'Mira-Realm' }
    F.client = { legacyProfile = function(root) return root.chars[F.character] end, character = function() return F.character end }
    function F.clean(s, max) return type(s) == 'string' and #s > 0 and #s <= (max or 64) end
    _G.FantasyGlassUI17 = F
    assert(loadfile('FantasyGlassUI_Remastered/Configuration/Legacy.lua'))('FantasyGlassUI_Remastered', F)
    return F
end

test('a 16.2 profile linked to this character is offered; no link, no profile or no database is not', function()
    local F = Core()
    _G.FantasyGlassUIDB = { chars = { ['Mira-Realm'] = 'Main' }, profiles = { Main = { theme = 'SIG_AURORA' } } }
    assert(F.legacy.offer() == 'Main')
    _G.FantasyGlassUIDB = { chars = { ['Other-Realm'] = 'Main' }, profiles = { Main = {} } }
    assert(F.legacy.offer() == nil)
    _G.FantasyGlassUIDB = { chars = { ['Mira-Realm'] = 'Gone' }, profiles = { Main = {} } }
    assert(F.legacy.offer() == nil)
    _G.FantasyGlassUIDB = nil
    assert(F.legacy.offer() == nil)
    _G.FantasyGlassUIDB = { chars = { ['Mira-Realm'] = 'Main' }, profiles = setmetatable({ Main = {} }, {}) }
    assert(F.legacy.offer() == nil, 'a table with a metatable is not a plain saved profile')
end)

test('the offer only reads: the 16.2 database is left exactly as it was', function()
    local F = Core()
    local prof = { theme = 'SIG_AURORA', fontScale = 120 }
    _G.FantasyGlassUIDB = { chars = { ['Mira-Realm'] = 'Main' }, profiles = { Main = prof } }
    F.legacy.offer()
    local k = 0
    for _ in pairs(prof) do k = k + 1 end
    assert(k == 2 and prof.theme == 'SIG_AURORA' and prof.fontScale == 120)
end)

-- Guided setup, with stand-in widgets.
local function Widget()
    local w = { shown = true }
    w.caption = setmetatable({}, { __index = function() return function() end end })
    function w:Show() self.shown = true end
    function w:Hide() self.shown = false end
    return setmetatable(w, { __index = function() return function() end end })
end
local function Setup(offer, locked)
    local F = Core()
    _G.FantasyGlassUIDB = offer and { chars = { ['Mira-Realm'] = 'Main' }, profiles = { Main = {} } } or nil
    local buttons, opened, paused = {}, {}, 0
    F.T = function(s) return s end
    F.copy = function(t) local c = {}; for k, v in pairs(t) do c[k] = type(v) == 'table' and F.copy(v) or v end; return c end
    F.revision = 1
    local function U_button(_, _, _, _, _, label, fn) local b = Widget(); b.label, b.fn = label, fn; buttons[#buttons + 1] = b; return b end
    F.ui = setmetatable({ button = U_button, previewButton = U_button,
        panel = function() return Widget() end, label = function() return Widget() end, rect = function() return Widget() end },
        { __index = function() return function() end end })
    F.workspace = { move = function() end, back = function() end, open = function(_, child, section) opened[#opened + 1] = { child, section } end }
    F.profileDesk = { name = 'desk' }
    F.settings = { ordered = {}, fields = { experience = { choices = {} }, design = { choices = {} }, layout = { choices = {} } },
        effective = function(v) return v end, display = function() return '' end, changed = function() return {} end }
    F.style = { forView = function() return { family = 'Celestial', light = { 1, 1, 1 }, bg = { 0, 0, 0 } } end, designs = {} }
    F.art = setmetatable({}, { __index = function() return function() end end })
    F.finishUI = setmetatable({ edge = function() return {} end }, { __index = function() return function() end end })
    F.units = setmetatable({ card = function() return Widget() end }, { __index = function() return function() end end })
    -- (previews show you) the studio's preview helpers (Preview.lua): samples as they are
    F.preview = setmetatable({ self = function(m) return m end, target = function(m) return m end, member = function(_, m) return m end },
        { __index = function() return function() end end })
    F.layout = { simulate = function() return { warnings = {} } end }
    F.library = { comfort = {} }
    F.client.locked = function() return locked and true or false end
    _G.UIParent = { GetWidth = function() return 1920 end, GetHeight = function() return 1080 end }
    assert(loadfile('FantasyGlassUI_Remastered_Options/Setup.lua'))()
    local values = { font = 100, motion = 'Full', quality = 'High', hud = true, design = 'Aurora', experience = 'Custom', layout = 'Centred' }
    local hub = { draft = { values = values, character = 'Mira-Realm', revision = 1 } }
    F.workspace.hub = hub
    F.setup.open(hub)
    F.workspace.active = F.setup
    local real = F.setup.pauseForNavigation
    F.setup.pauseForNavigation = function() paused = paused + 1; return real() end
    local step
    for _, b in ipairs(buttons) do if b.label == 'Bring your 16.2 settings' then step = b end end
    return F, step, opened, function() return paused end
end

test('guided setup shows the step when a 16.2 profile exists, and it opens Profiles > Legacy after pausing the draft', function()
    local _, step, opened, paused = Setup(true)
    assert(step and step.shown, 'the step is shown')
    step.fn()
    assert(#opened == 1 and opened[1][1].name == 'desk' and opened[1][2] == 'Legacy')
    assert(paused() == 1)
end)

test('no 16.2 profile: the step is hidden and does nothing', function()
    local _, step, opened = Setup(false)
    assert(step and not step.shown)
    step.fn()
    assert(#opened == 0)
end)

test('in a fight the step opens nothing', function()
    local _, step, opened = Setup(true, true)
    step.fn()
    assert(#opened == 0)
end)

test('the first greeting names the step and its command for a new 17.0 character with a 16.2 profile', function()
    local s = read('FantasyGlassUI_Remastered/Bootstrap/Launch.lua')
    assert(s:find('F.legacy.offer()', 1, true) and s:find('F.T("Bring your 16.2 settings").."  /fgui legacyreview"', 1, true))
    assert(s:find('"  /fgui setup"..legacy)', 1, true))
    assert(s:find('if cmd=="legacyreview" then return P.open("ProfileDesk",nil,"Legacy") end', 1, true))
    assert(read('FantasyGlassUI/Remaster17.lua'):find(' legacyreview ', 1, true), 'the core passes the word to 17.0')
end)

test('the new words are in 17.0\'s translations, in all eight languages', function()
    local got
    local F = { api = 1, version = 'test', providers = { register = function(_, _, l) got = l end } }
    _G.FantasyGlassUI17 = F
    assert(loadfile('FantasyGlassUI_Remastered_Locales/Languages.lua'))()
    for _, code in ipairs({ 'deDE', 'frFR', 'esES', 'itIT', 'ptBR', 'ruRU', 'koKR', 'zhCN' }) do
        for _, k in ipairs({ 'Bring your 16.2 settings', 'Review your 16.2 profile for this character. Nothing changes until you apply it.' }) do
            assert(type(got[code][k]) == 'string' and got[code][k] ~= '' and got[code][k] ~= k, code .. ': ' .. k)
        end
    end
end)

_G.FantasyGlassUI17, _G.FantasyGlassUIDB, _G.UIParent = saved.F17, saved.DB, saved.UIParent
assert(n == 7)
