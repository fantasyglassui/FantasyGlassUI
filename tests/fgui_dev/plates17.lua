-- (17.0) Nameplates wear 17.0's design while following (FantasyGlassUI/Plates17.lua): the design's health surface and
-- backing, its cast track, its trim and ornament, 17.0's class colours and role art, the target's glow in the accent.
-- Not following, or another nameplate add-on in charge: 16.x's look, untouched. Nothing of the game's plates is ever
-- moved or sized, and a secret health amount never passes through this file.
unpack = unpack or table.unpack
local loadstring = loadstring or load
local n = 0
local function test(name, fn) fn(); n = n + 1; print('PASS plates17: ' .. name) end

-- A secret: any comparison, sum, join or conversion of it is an error, as in the game.
local smt = {}
local function boom() error('secret value used', 2) end
for _, k in ipairs({ '__lt', '__le', '__add', '__sub', '__mul', '__div', '__concat', '__len', '__tostring', '__call', '__unm' }) do smt[k] = boom end
local function secret(v) return setmetatable({ v }, smt) end
local function isSecret(v) return getmetatable(v) == smt end

local saved = {}
for _, k in ipairs({ 'InCombatLockdown', 'CreateFrame', 'UnitIsPlayer', 'UnitClass', 'UnitGroupRolesAssigned', 'RAID_CLASS_COLORS',
                     'C_NamePlate', 'C_AddOns' }) do saved[k] = _G[k] end
local fighting = false
_G.InCombatLockdown = function() return fighting end

-- The game's frames (plate, unit frame, the game's health bar) refuse any change of size, place or parent here: they
-- are protected (a plate in a fight), and this file must never touch them at all.
local gameTouches = 0
local LAYOUT = { SetPoint = true, ClearAllPoints = true, SetAllPoints = true, SetSize = true, SetWidth = true, SetHeight = true,
                 SetScale = true, SetParent = true, Show = true, Hide = true, SetShown = true, SetFrameLevel = true, SetAttribute = true }
local function GameFrame(t)
    return setmetatable(t, { __index = function(_, k)
        if LAYOUT[k] then return function() gameTouches = gameTouches + 1 end end
        return nil
    end })
end

local function Region(layer, sub)
    local t = { shown = true, layer = layer, sub = sub }
    function t:SetTexture(f) self.file = f; return true end
    function t:GetTexture() return self.file end
    function t:SetShown(v) self.shown = v and true or false end
    function t:Show() self.shown = true end
    function t:Hide() self.shown = false end
    function t:IsShown() return self.shown end
    function t:SetAlpha(a) self.alpha = a end
    function t:SetVertexColor(r, g, b, a) self.color = { r, g, b, a } end
    function t:GetVertexColor() local c = self.color or { 1, 1, 1, 1 }; return c[1], c[2], c[3], c[4] end
    function t:SetPoint() end
    function t:ClearAllPoints() end
    function t:SetAllPoints() end
    function t:SetSize(w, h) self.w, self.h = w, h end
    function t:SetHeight(h) self.h = h end
    function t:SetBlendMode(m) self.blend = m end
    function t:SetTexCoord() end
    return t
end
local function OwnFrame(parent)
    local f = { kids = {}, shown = true, level = (parent and parent.level or 1) + 1, parent = parent }
    function f:CreateTexture(_, layer, _, sub) local t = Region(layer, sub); self.kids[#self.kids + 1] = t; return t end
    function f:SetAllPoints() end
    function f:SetPoint() end
    function f:ClearAllPoints() end
    function f:SetFrameLevel(l) self.level = l end
    function f:GetFrameLevel() return self.level end
    function f:Show() self.shown = true end
    function f:Hide() self.shown = false end
    function f:SetShown(v) self.shown = v and true or false end
    function f:IsShown() return self.shown end
    function f:RegisterEvent() end
    function f:SetScript() end
    return f
end
local made = 0
local function NewCreateFrame() return function(_, _, parent) made = made + 1; return OwnFrame(parent) end end

-- Our own bar on a plate (16.x's ns.PlateOwnBar): a StatusBar with a backing and a fill, whose value and colour the
-- game's bar hands on (hidden values included). This file may change its fill's picture and the colours only.
local valueReads = 0
local function OwnBar()
    local own = OwnFrame(nil)
    own.fill = Region('ARTWORK'); own.fill.file = 'Interface\\AddOns\\FantasyGlassUI\\Media\\bar_smooth'
    own.bg = Region('BACKGROUND'); own.bg.color = { 0.04, 0.04, 0.05, 0.9 }
    function own:GetStatusBarTexture() return self.fill end
    function own:SetStatusBarColor(r, g, b) self.colour = { r, g, b } end
    function own:GetValue() valueReads = valueReads + 1; return self.value end
    function own:GetMinMaxValues() valueReads = valueReads + 1; return 0, 1 end
    function own:SetValue(v) self.value = v end
    function own:SetMinMaxValues() end
    own.suiThemed = true
    return own
end
local function Plate(unit, foe)
    local own = OwnBar()
    local hb = GameFrame({ suiOwn = own })
    local uf = GameFrame({ healthBar = hb, unit = unit, suiFoe = foe or nil })
    local plate = GameFrame({ UnitFrame = uf })
    local cast = OwnBar(); cast.fill.file = 'Interface\\AddOns\\FantasyGlassUI\\Media\\bar_smooth'
    return plate, uf, own, cast
end

local F = { current = { design = 'Aurora', finish = 'Balanced', healthSurface = 'Family' },
            style = { designs = { Aurora = { 'Celestial', { .39, .98, .85 }, { .035, .11, .16 }, { .80, .54, .98 } },
                                  Dragonfire = { 'Fantasy', { 1, .45, .2 }, { .12, .04, .03 }, { 1, .8, .3 } } } } }
local F17, plateAddon
local units = { nameplate1 = { player = false }, nameplate2 = { player = true, class = 'MAGE', role = 'HEALER' } }
_G.RAID_CLASS_COLORS = { MAGE = { r = 0.25, g = 0.78, b = 0.92 } }
_G.UnitIsPlayer = function(u) return units[u] and units[u].player end
_G.UnitClass = function(u) local c = units[u] and units[u].class; return c, c end
_G.UnitGroupRolesAssigned = function(u) return units[u] and units[u].role or 'NONE' end

local list = {}
local painted = {}
local current
local function Load()
    _G.CreateFrame = nil
    local ns = { db = {}, themes = {}, MEDIA = 'Interface\\AddOns\\FantasyGlassUI\\Media\\', FLAT = 'Interface\\Buttons\\WHITE8x8',
                 loaded = { nameplates = true }, theme = { accent = { 1, 1, 1 } } }
    function ns.SafeName() return nil end
    function ns:IsSecret(v) return isSecret(v) end
    function ns:HookScriptOn() return true end
    function ns:Paint(obj, method, role) painted[obj] = role; obj[method](obj, 0.5, 0.5, 0.5) end
    function ns:Unpaint(obj) painted[obj] = nil end
    function ns:ConflictFor(key) return key == 'nameplates' and plateAddon or nil end
    function ns.PlateLevelSlot() return 20 end
    ns.Remastered17 = function() return F17 end
    -- what Nameplates.lua hands this file when its module runs
    ns.plateExtras17 = {}
    ns.PlateEach17 = function(fn)
        local k = 0
        for _, p in ipairs(list) do pcall(fn, p.plate, p.plate.UnitFrame, p.plate.UnitFrame.unit); k = k + 1 end
        return k
    end
    ns.recoloured = 0
    ns.PlateColor17 = function() ns.recoloured = ns.recoloured + 1 end
    assert(loadfile('FantasyGlassUI/Look17.lua'))('FantasyGlassUI', ns)
    assert(loadfile('FantasyGlassUI/Look17Art.lua'))('FantasyGlassUI', ns)
    assert(loadfile('FantasyGlassUI/Plates17.lua'))('FantasyGlassUI', ns)
    _G.CreateFrame = NewCreateFrame()
    list = {}
    current = ns
    return ns
end
local function Add(ns, unit, foe)
    local plate, uf, own, cast = Plate(unit, foe)
    ns.plateExtras17[plate] = { cast = cast }
    list[#list + 1] = { plate = plate, own = own, cast = cast }
    ns.PlateDress17(plate, uf, unit)
    return plate, uf, own, cast
end
local function ShownFiles(f)
    local out = {}
    local p = current.plates17Made[f]
    for _, t in ipairs(f.kids) do if t.shown and t.file then out[#out + 1] = t.file end end
    if p and p.trim and p.trim.shown then
        for _, t in ipairs(p.trim.kids) do if t.shown and t.file then out[#out + 1] = t.file end end
    end
    return table.concat(out, ',')
end
local function Trim(own) return current.plates17Made[own] end

test('not following: a new plate keeps 16.x\'s look exactly (no 17.0 build, or follow17 off)', function()
    F17 = nil
    local ns = Load()
    assert(ns.Plate17Spec() == nil)
    local _, _, own, cast = Add(ns, 'nameplate1', true)
    assert(own.fill.file == 'Interface\\AddOns\\FantasyGlassUI\\Media\\bar_smooth' and own.bg.color[1] == 0.04)
    assert(#own.kids == 0 and made == 0, 'nothing made')
    assert(ns.PlateCast17(cast, false) == false and cast.fill.file:find('bar_smooth', 1, true))
    assert(ns.PlateClass17('nameplate2') == nil)
    F17 = F; ns.db.follow17 = false
    Add(ns, 'nameplate1', true)
    assert(ns.Plate17Spec() == nil and made == 0)
    ns.db.follow17 = nil
end)

test('following: a new plate wears the design\'s health surface, backing, trim, ornament and cast track', function()
    F17 = F
    local ns = Load()
    local spec = ns.Plate17Spec()
    assert(spec and spec.design == 'Aurora')
    local _, _, own, cast = Add(ns, 'nameplate1', true)
    assert(own.fill.file == 'Interface\\AddOns\\FantasyGlassUI\\Media\\bar_celestial', own.fill.file)
    assert(own.bg.color[3] > 0.1, 'the design\'s backing')
    local files = ShownFiles(own)
    assert(files:find('Menu\\Rule', 1, true) and files:find('Ornaments\\aurora.tga', 1, true), files)
    assert(ns.PlateCast17(cast, false) == true)
    assert(cast.fill.file == 'Interface\\AddOns\\FantasyGlassUI\\CastTracks\\aurora', cast.fill.file)
    assert(cast.colour[1] == 1 and cast.colour[2] == 1, 'the track in its own colours')
    assert(painted[cast] == nil, 'the 16.x cast colour no longer repainted over it')
    assert(gameTouches == 0)
end)

test('following: 17.0\'s class colours (the game\'s own) and the design\'s role art on a group member\'s plate', function()
    F17 = F
    local ns = Load()
    local r, g, b = ns.PlateClass17('nameplate2')
    assert(r == 0.25 and g == 0.78 and b == 0.92)
    assert(ns.PlateClass17('nameplate1') == nil, 'an NPC keeps 16.x\'s colours')
    local _, _, own = Add(ns, 'nameplate2', false)
    assert(ShownFiles(own):find('Roles\\aurora_healer', 1, true), ShownFiles(own))
    local _, _, foeOwn = Add(ns, 'nameplate1', true)
    assert(not ShownFiles(foeOwn):find('Roles\\', 1, true))
    -- a class that can't be read (a secret) gives no colour, never an error
    units.nameplate3 = { player = true, class = secret('MAGE') }
    assert(ns.PlateClass17('nameplate3') == nil)
end)

test('the target plate glows in the design\'s accent; another plate does not', function()
    F17 = F
    local ns = Load()
    local _, _, own = Add(ns, 'nameplate1', true)
    ns.PlateEdge17(own, true)
    local t = Trim(own)
    assert(t and t.glow.shown and t.glow.file:find('aurora\\bar_glow', 1, true))
    assert(math.abs(t.glow.color[1] - .39) < 1e-6 and math.abs(t.glow.color[2] - .98) < 1e-6)
    ns.PlateEdge17(own, false)
    assert(not t.glow.shown)
end)

test('a design change restyles every plate on screen', function()
    F17 = F
    local ns = Load()
    local _, _, own, cast = Add(ns, 'nameplate1', true)
    ns.PlateCast17(cast, false)
    F.current.design = 'Dragonfire'
    assert(ns.Plates17Watch() == true)
    assert(own.fill.file:find('bar_fantasy', 1, true), own.fill.file)
    assert(ShownFiles(own):find('Ornaments\\dragonfire.tga', 1, true))
    assert(cast.fill.file:find('CastTracks\\dragonfire', 1, true))
    assert(ns.recoloured > 0, 'colours worked out again')
    assert(ns.Plates17Watch() == false, 'nothing changed: not again')
    F.current.design = 'Aurora'
    F.current.healthSurface = 'Solid'
    ns:ApplyPlates17()
    assert(own.fill.file == ns.FLAT, 'a Solid surface is flat')
    F.current.healthSurface = 'Family'
end)

test('a recycled plate is restyled for its new unit', function()
    F17 = F
    local ns = Load()
    local plate, uf, own = Add(ns, 'nameplate2', false)
    assert(ShownFiles(own):find('Roles\\', 1, true))
    uf.unit = 'nameplate1'; uf.suiFoe = true                 -- the game puts an enemy on the same plate
    ns.PlateDress17(plate, uf, 'nameplate1')
    assert(not ShownFiles(own):find('Roles\\', 1, true), 'the old unit\'s role goes')
    assert(own.fill.file:find('bar_celestial', 1, true))
    local kids = #own.kids
    ns.PlateDress17(plate, uf, 'nameplate1')
    assert(#own.kids == kids, 'pieces made once per bar')
end)

test('follow17 off (or 17.0 unloaded) puts 16.x\'s look back exactly', function()
    F17 = F
    local ns = Load()
    local _, _, own, cast = Add(ns, 'nameplate2', false)
    ns.PlateCast17(cast, true)
    cast.channel = true
    ns.PlateEdge17(own, true)
    ns.db.follow17 = false
    ns:ApplyPlates17()
    assert(own.fill.file == 'Interface\\AddOns\\FantasyGlassUI\\Media\\bar_smooth')
    assert(own.bg.color[1] == 0.04 and own.bg.color[2] == 0.04 and own.bg.color[3] == 0.05 and own.bg.color[4] == 0.9)
    assert(ShownFiles(own) == '', ShownFiles(own))
    assert(cast.fill.file:find('bar_smooth', 1, true))
    assert(painted[cast] == '@castAccent2', 'the 16.x cast colour painted back')
    ns.db.follow17 = nil
    ns:ApplyPlates17()
    assert(own.fill.file:find('bar_celestial', 1, true))
    F17 = nil
    ns:ApplyPlates17()
    assert(own.fill.file:find('bar_smooth', 1, true) and ShownFiles(own) == '')
end)

test('another nameplate add-on (Plater) in charge, or 16.x\'s nameplates not running: nothing at all', function()
    F17 = F
    plateAddon = 'Plater'
    local ns = Load()
    assert(ns.Plate17Spec() == nil)
    local _, _, own, cast = Add(ns, 'nameplate1', true)
    assert(#own.kids == 0 and ns.PlateCast17(cast, false) == false)
    plateAddon = nil
    ns.loaded.nameplates = nil
    assert(ns.Plate17Spec() == nil)
end)

test('nothing protected changes in a fight; a design change waits for the end of it', function()
    F17 = F
    local ns = Load()
    gameTouches = 0
    fighting = true
    local _, _, own = Add(ns, 'nameplate1', true)           -- a plate in a fight: our own regions only
    assert(own.fill.file:find('bar_celestial', 1, true))
    F.current.design = 'Dragonfire'
    assert(ns.Plates17Watch() == false and ns:ApplyPlates17() == false)
    assert(own.fill.file:find('bar_celestial', 1, true), 'unchanged until the fight ends')
    fighting = false
    assert(ns.Plates17Watch() == true and own.fill.file:find('bar_fantasy', 1, true))
    F.current.design = 'Aurora'
    assert(gameTouches == 0, 'the game\'s plate, unit frame and bar never touched')
end)

test('secret health goes to the StatusBar only: this file never reads or writes a health amount', function()
    F17 = F
    local ns = Load()
    valueReads = 0
    local _, _, own, cast = Add(ns, 'nameplate1', true)
    own.value = secret(12345)
    ns.PlateDress17(list[1].plate, list[1].plate.UnitFrame, 'nameplate1')
    ns.PlateEdge17(own, true); ns.PlateCast17(cast, false); ns:ApplyPlates17()
    assert(valueReads == 0 and isSecret(own.value))
    local src = io.open('FantasyGlassUI/Plates17.lua'):read('*a')
    for _, bad in ipairs({ 'UnitHealth', 'GetValue', 'SetValue', 'GetMinMaxValues', 'SetMinMaxValues' }) do
        assert(not src:find(bad, 1, true), 'Plates17.lua uses ' .. bad)
    end
    -- and 16.x's own bar still hands the game's health straight to our StatusBar
    local np = io.open('FantasyGlassUI/Nameplates.lua'):read('*a')
    assert(np:find('hooksecurefunc(bar, "SetValue", function(_, x) pcall(own.SetValue, own, x) end)', 1, true))
end)

test('16.x\'s nameplates hand this file its hooks, no new direct game hooks; loads after Look17Art.lua', function()
    local np = io.open('FantasyGlassUI/Nameplates.lua'):read('*a')
    for _, want in ipairs({ 'ns.PlateDress17', 'ns.PlateCast17', 'ns.PlateEdge17', 'ns.PlateClass17', 'ns.PlateEach17 = ',
                            'ns.plateExtras17 = ', 'ns.PlateColor17 = ' }) do
        assert(np:find(want, 1, true), 'Nameplates.lua: ' .. want)
    end
    local src = io.open('FantasyGlassUI/Plates17.lua'):read('*a')
    assert(not src:find('hooksecurefunc', 1, true) and not src:find(':HookScript(', 1, true))
    local toc = io.open('FantasyGlassUI/FantasyGlassUI.toc'):read('*a')
    local a, b = toc:find('\nLook17Art.lua', 1, true), toc:find('\nPlates17.lua', 1, true)
    assert(a and b and b > a)
end)

for k, v in pairs(saved) do _G[k] = v end
assert(n == 11, n)
