-- (17.0 in Fantasy Glass UI: nameplate extras) FantasyGlassUI/PlatesPlus.lua: threat colours by the role you play now
-- (plateThreat16), who an enemy's cast is aimed at (plateCastTarget16), a glow on the casts to interrupt
-- (plateImportant16) and your interrupt's ready mark on interruptible casts (plateInterrupt16, or 17.0's interruptMark).
-- All off by default. Information only; a secret answer is never compared, only handed to SetText or skipped.
unpack = unpack or table.unpack
local loadstring = loadstring or load
local n = 0
local function test(name, fn) fn(); n = n + 1; print('PASS platesplus17: ' .. name) end

-- A secret: any comparison, sum, join, index or conversion of it is an error, as in the game.
local smt = {}
local function boom() error('secret value used', 2) end
for _, k in ipairs({ '__lt', '__le', '__add', '__sub', '__mul', '__div', '__concat', '__len', '__tostring', '__call', '__unm', '__index' }) do smt[k] = boom end
local function secret(v) return setmetatable({ v }, smt) end
local function isSecret(v) return getmetatable(v) == smt end

local saved = {}
for _, k in ipairs({ 'InCombatLockdown', 'CreateFrame', 'UnitThreatSituation', 'UnitDetailedThreatSituation', 'UnitAffectingCombat',
                     'UnitName', 'UnitIsUnit', 'UnitIsPlayer', 'UnitClass', 'UnitClassification', 'UnitLevel', 'UnitGroupRolesAssigned',
                     'IsInGroup', 'IsInRaid', 'GetNumGroupMembers', 'C_Spell', 'C_SpellBook', 'GetTime', 'CastSpellByName',
                     'CastSpellByID', 'SetCVar', 'RAID_CLASS_COLORS', 'UnitCanAttack' }) do saved[k] = _G[k] end
local fighting = false
_G.InCombatLockdown = function() return fighting end
local clock = 100
_G.GetTime = function() return clock end
_G.CastSpellByName = function() error('nothing is cast for the player') end
_G.CastSpellByID = function() error('nothing is cast for the player') end
_G.SetCVar = function() error('no game setting changes') end
_G.RAID_CLASS_COLORS = { MAGE = { r = 0.25, g = 0.78, b = 0.92 }, WARRIOR = { r = 0.78, g = 0.61, b = 0.43 } }

-- The game's frames refuse any change: this file must never touch them.
local gameTouches = 0
local function GameFrame(t)
    return setmetatable(t, { __index = function(_, k)
        if k == 'IsForbidden' then return nil end
        return function() gameTouches = gameTouches + 1 end
    end })
end

local regions = 0
local function Region(kind)
    regions = regions + 1
    local t = { shown = true, kind = kind }
    function t:SetTexture(f) self.file = f; return true end
    function t:SetShown(v) self.shown = v and true or false end
    function t:Show() self.shown = true end
    function t:Hide() self.shown = false end
    function t:IsShown() return self.shown end
    function t:SetAlpha(a) self.alpha = a end
    function t:SetVertexColor(r, g, b, a) self.color = { r, g, b, a } end
    function t:SetTextColor(r, g, b) self.color = { r, g, b } end
    function t:SetText(s) self.text = s end
    function t:SetDesaturated(d) self.desat = d end
    function t:SetBlendMode(m) self.blend = m end
    for _, k in ipairs({ 'SetPoint', 'ClearAllPoints', 'SetAllPoints', 'SetSize', 'SetTexCoord', 'SetJustifyH', 'SetWordWrap', 'SetDrawLayer' }) do
        t[k] = function() end
    end
    return t
end
local function OwnFrame()
    local f = { shown = true, events = {} }
    function f:CreateTexture() return Region('texture') end
    function f:CreateFontString() return Region('font') end
    function f:GetHeight() return 8 end
    function f:GetFrameLevel() return 3 end
    function f:RegisterEvent(e) self.events[e] = true end
    function f:RegisterUnitEvent(e) self.events[e] = true end
    function f:UnregisterAllEvents() self.events = {} end
    function f:SetScript(k, fn) self[k] = fn end
    for _, k in ipairs({ 'SetPoint', 'ClearAllPoints', 'SetAllPoints', 'SetSize', 'Show', 'Hide' }) do f[k] = function() end end
    return f
end
_G.CreateFrame = function() return OwnFrame() end

-- The world: units, threat, spells
local U = {}
local function Reset()
    U = { nameplate1 = { threat = 3, combat = true, class = 'elite', level = 60, target = 'party1' },
          nameplate2 = { threat = 1, combat = true, class = 'normal', level = 58, target = 'player' },
          nameplate1target = { name = 'Brannig', player = true, klass = 'WARRIOR' },
          nameplate2target = { name = 'Me', player = true, klass = 'MAGE', me = true },
          party1 = { pct = 20 }, player = { role = 'NONE', klass = 'MAGE' } }
end
Reset()
_G.UnitThreatSituation = function(_, unit) return U[unit] and U[unit].threat end
_G.UnitDetailedThreatSituation = function(who, unit)
    local w = U[who]; if not (w and U[unit]) then return nil end
    return false, 0, w.pct, w.pct, 100
end
_G.UnitAffectingCombat = function(unit) return U[unit] and U[unit].combat end
_G.UnitCanAttack = function() return true end
_G.UnitName = function(unit) return U[unit] and U[unit].name end
_G.UnitIsUnit = function(a, b) return b == 'player' and U[a] and U[a].me or false end
_G.UnitIsPlayer = function(unit) return U[unit] and U[unit].player end
_G.UnitClass = function(unit) local c = U[unit] and U[unit].klass; return c, c end
_G.UnitClassification = function(unit) return U[unit] and U[unit].class end
_G.UnitLevel = function(unit) return U[unit] and U[unit].level end
_G.UnitGroupRolesAssigned = function(unit) return U[unit] and U[unit].role or 'NONE' end
_G.IsInGroup = function() return true end
_G.IsInRaid = function() return false end
_G.GetNumGroupMembers = function() return 2 end
local known, cooling = { [2139] = true }, false
_G.C_SpellBook = { IsSpellKnown = function(id) return known[id] == true end }
_G.C_Spell = { GetSpellCooldown = function() return cooling and { startTime = 90, duration = 24, isEnabled = true } or { startTime = 0, duration = 0, isEnabled = true } end,
               GetSpellTexture = function(id) return 'icon' .. id end }
local F17
local function Load(db)
    local ns = { db = db or {}, MEDIA = 'Interface\\AddOns\\FantasyGlassUI\\Media\\', FLAT = 'Interface\\Buttons\\WHITE8x8' }
    function ns:IsSecret(v) return isSecret(v) end
    function ns.Is(v, want) if isSecret(v) or isSecret(want) then return false end return v == want end
    function ns.Yes(v) if isSecret(v) then return false end return v and true or false end
    function ns:Signal(kind) if kind == 'good' then return 0.3, 0.9, 0.4 elseif kind == 'bad' then return 1, 0.25, 0.25 end return 1, 0.85, 0.2 end
    function ns:Tr(s) return s == 'You' and 'Du' or s end
    function ns:NewText(parent) return parent:CreateFontString() end
    function ns:Font() end
    function ns:ClassColor(unit)
        local u = U[unit]
        if not (u and u.player) then return end
        local c = _G.RAID_CLASS_COLORS[u.klass]; return c.r, c.g, c.b
    end
    function ns:Guard(_, fn) return fn end
    function ns:OnTheme() end
    ns.Remastered17 = function() return F17 end
    ns.Follow17On = function() return F17 ~= nil end
    _G.FantasyGlassUI = ns                                   -- (17.0: the extras folder's files read the core's global)
    ns.FolderFileDone = ns.FolderFileDone or function() end
    assert(loadfile('FantasyGlassUI_Extras/PlatesPlus.lua'))('FantasyGlassUI_Extras', {})
    return ns
end
local function Extra(unit)
    local x = OwnFrame(); x.unit = unit
    local bar = OwnFrame(); bar.text = Region('font'); bar.icon = Region('texture'); bar.lock = Region('texture')
    x.cast = bar; bar.active = true
    return x, bar
end

test('off by default: no setting of ours is on, and nothing is drawn on a cast', function()
    local core = io.open('FantasyGlassUI/Core.lua'):read('*a')
    for _, k in ipairs({ 'plateThreat16', 'plateCastTarget16', 'plateImportant16', 'plateInterrupt16' }) do
        assert(core:find('\n    ' .. k .. ' +%= false,'), 'Core.lua default off: ' .. k)
    end
    F17 = nil
    local ns = Load({})
    assert(not ns.PlateThreatOn16() and not ns.PlateInterruptOn16())
    local x, bar = Extra('nameplate1')
    ns.PlateCastExtras16(x, 2060, false)
    assert(rawget(bar, 'suiTarget') == nil and rawget(bar, 'suiImportant') == nil and rawget(bar, 'suiKick') == nil, 'no region made')
end)

test('tank: holding it green, slipping (status 2, or someone close) yellow, lost red; not in combat with it: nothing', function()
    F17 = nil; Reset()
    local ns = Load({ plateThreat16 = true, role = 'TANK' })
    assert(ns.PlateRole16() == 'TANK', 'the 16.x role when the group and spec say nothing')
    assert(ns.PlateThreatLevel16(3, true) == 'good' and ns.PlateThreatLevel16(3, true, true) == 'warn')
    assert(ns.PlateThreatLevel16(2, true) == 'warn' and ns.PlateThreatLevel16(1, true) == 'bad' and ns.PlateThreatLevel16(0, true) == 'bad')
    assert(ns.PlateThreat16('nameplate1') == 'good')
    U.party1.pct = 95
    assert(ns.PlateThreat16('nameplate1') == 'warn', 'a group member is close to pulling it')
    U.party1.pct = secret(95)
    assert(ns.PlateThreat16('nameplate1') == 'good', 'a secret percentage is not compared')
    assert(ns.PlateThreat16('nameplate2') == 'bad', 'lost')
    U.nameplate2.combat = false
    assert(ns.PlateThreat16('nameplate2') == nil, 'not fighting you: no colour')
    U.nameplate1.threat = nil
    assert(ns.PlateThreat16('nameplate1') == nil)
end)

test('non-tank: pulling it (status 1-2) yellow, on you (3) red, nothing otherwise; the group role wins over 16.x\'s', function()
    F17 = nil; Reset()
    local ns = Load({ plateThreat16 = true, role = 'TANK' })
    U.player.role = 'DAMAGER'; ns.PlateRoleReset16()
    assert(ns.PlateRole16() == 'DAMAGER', 'the group role')
    assert(ns.PlateThreatLevel16(3, false) == 'bad' and ns.PlateThreatLevel16(2, false) == 'warn')
    assert(ns.PlateThreatLevel16(1, false) == 'warn' and ns.PlateThreatLevel16(0, false) == nil)
    assert(ns.PlateThreat16('nameplate1') == 'bad' and ns.PlateThreat16('nameplate2') == 'warn')
    -- 17.0's reading (role profiles: spec, then group role) when the 17.0 build is loaded
    F17 = { current = {}, roleProfiles = { spec = function() return 2 end, role = function(i) return i == 2 and 'TANK' or nil end } }
    ns.PlateRoleReset16()
    assert(ns.PlateRole16() == 'TANK' and ns.PlateThreat16('nameplate1') == 'good')
    F17 = nil
end)

test('secret threat is skipped, never compared', function()
    F17 = nil; Reset()
    local ns = Load({ plateThreat16 = true, role = 'TANK' })
    U.nameplate1.threat = secret(3)
    assert(ns.PlateThreat16('nameplate1') == nil)
    U.nameplate1.threat = 0; U.nameplate1.combat = secret(true)
    assert(ns.PlateThreat16('nameplate1') == nil, 'a secret combat flag: skipped')
    U.player.role = secret('TANK'); ns.PlateRoleReset16()
    assert(ns.PlateRole16() == 'TANK', 'a secret group role falls back to 16.x\'s')
end)

test('cast target: the name under the cast in its class colour, "You" for the player, secret names straight to SetText', function()
    F17 = nil; Reset()
    local ns = Load({ plateCastTarget16 = true })
    local x, bar = Extra('nameplate1')
    ns.PlateCastExtras16(x, 133, false)
    local t = bar.suiTarget
    assert(t and t.shown and t.text == 'Brannig', tostring(t and t.text))
    assert(t.color[1] == 0.78, 'warrior colour')
    local x2, bar2 = Extra('nameplate2')
    ns.PlateCastExtras16(x2, 133, false)
    assert(bar2.suiTarget.text == 'Du', 'You, translated')
    -- UNIT_TARGET: the caster changes target mid-cast
    U.nameplate1target = { name = secret('Hidden') }
    ns.PlateCastTarget16(x)
    assert(isSecret(t.text) and t.shown, 'a secret name goes straight to SetText')
    U.nameplate1target = nil
    ns.PlateCastTarget16(x)
    assert(not t.shown, 'no target: nothing')
    bar.active = false; U.nameplate1target = { name = 'Brannig', player = true, klass = 'WARRIOR' }
    ns.PlateCastTarget16(x)
    assert(not t.shown, 'only while casting')
end)

test('important casts: a glow in the warning colour only on interruptible casts that are listed or from an elite or boss', function()
    F17 = nil; Reset()
    local ns = Load({ plateImportant16 = true })
    assert(type(next(ns.PLATE_IMPORTANT16)) == 'number', 'a data-only list of spell IDs')
    local count = 0; for _ in pairs(ns.PLATE_IMPORTANT16) do count = count + 1 end
    assert(count <= 30, 'the list is short')
    local x, bar = Extra('nameplate2')                   -- a normal monster
    ns.PlateCastExtras16(x, 133, false)
    assert(not (bar.suiImportant and bar.suiImportant.shown), 'a normal monster, a spell not on the list')
    ns.PlateCastExtras16(x, 2060, false)                 -- Greater Heal: listed
    assert(bar.suiImportant.shown and bar.suiImportant.color[2] == 0.85, 'glow in the warning colour')
    ns.PlateCastExtras16(x, 2060, true)
    assert(not bar.suiImportant.shown, 'not interruptible: no glow')
    ns.PlateCastExtras16(x, 2060, secret(false))
    assert(not bar.suiImportant.shown, 'unreadable interruptible flag: skipped')
    ns.PlateCastExtras16(x, secret(2060), false)
    assert(not bar.suiImportant.shown, 'a secret spell ID is not looked up')
    local e, ebar = Extra('nameplate1')                  -- an elite: any interruptible cast
    ns.PlateCastExtras16(e, 133, false)
    assert(ebar.suiImportant.shown)
    U.nameplate2.level = -1                              -- a boss
    ns.PlateCastExtras16(x, 133, false)
    assert(bar.suiImportant.shown)
    U.nameplate2.level = 58; U.nameplate2.class = secret('elite')
    ns.PlateCastExtras16(x, 133, false)
    assert(not bar.suiImportant.shown, 'secret classification skipped')
    -- 17.0's watched spells count too
    F17 = { current = { watchMode = 'First', watchSpells = '133,999' } }
    ns.PlateCastExtras16(x, 133, false)
    assert(bar.suiImportant.shown, '17.0 watched spell')
    F17 = nil
end)

test('interrupt mark: bright when ready, grey while cooling, hidden when unknown or not interruptible; 17.0 readiness reused', function()
    F17 = nil; Reset(); cooling = false
    local ns = Load({ plateInterrupt16 = true })
    U.player.klass = 'MAGE'
    local x, bar = Extra('nameplate2')
    ns.PlateCastExtras16(x, 133, false)
    local k = bar.suiKick
    assert(k and k.shown and k.file == 'icon2139' and k.desat == false and k.alpha == 1, 'ready')
    cooling = true
    ns.PlateKickRefresh16()
    assert(k.shown and k.desat == true and k.alpha < 1, 'cooling')
    ns.PlateCastExtras16(x, 133, true)
    assert(not k.shown, 'not interruptible')
    ns.PlateCastExtras16(x, 133, secret(false))
    assert(not k.shown, 'unreadable')
    known[2139] = nil; ns.PlateKickReset16()
    ns.PlateCastExtras16(x, 133, false)
    assert(not k.shown, 'no interrupt known')
    known[2139] = true; ns.PlateKickReset16(); cooling = false
    -- 17.0 loaded: its E.interrupts readiness, and its interruptMark switch turns ours on
    local asked = 0
    F17 = { current = { interruptMark = true }, encounter = { interrupts = {}, myInterrupt = function() return 1766 end,
           interruptReady = function(id) asked = asked + 1; return id == 1766 and false end } }
    local ns2 = Load({})
    assert(ns2.PlateInterruptOn16(), 'follows 17.0\'s interruptMark')
    local y, ybar = Extra('nameplate2')
    ns2.PlateCastExtras16(y, 133, false)
    assert(asked > 0 and ybar.suiKick.shown and ybar.suiKick.file == 'icon1766' and ybar.suiKick.desat == true)
    F17 = nil
    assert(ns.PLATE_KICKS16.MAGE[1] == 2139 and ns.PLATE_KICKS16.ROGUE[1] == 1766, 'the 16.x copy of the same table')
end)

test('recycled plates: everything comes off and the same regions are used again; no new regions per cast', function()
    F17 = nil; Reset(); cooling = false
    local ns = Load({ plateCastTarget16 = true, plateImportant16 = true, plateInterrupt16 = true })
    local x, bar = Extra('nameplate1')
    ns.PlateCastExtras16(x, 2060, false)
    local before = regions
    assert(bar.suiTarget.shown and bar.suiImportant.shown and bar.suiKick.shown)
    ns.PlateCastClear16(x)
    assert(not bar.suiTarget.shown and not bar.suiImportant.shown and not bar.suiKick.shown)
    x.unit = 'nameplate2'
    for _ = 1, 50 do ns.PlateCastExtras16(x, 2060, false); ns.PlateKickRefresh16() end
    assert(regions == before, 'regions reused')
    assert(bar.suiTarget.text == 'Du', 'the new unit\'s target, not the old one\'s')
end)

test('in a fight: only our own regions change, nothing is cast, no game setting or game frame touched', function()
    F17 = nil; Reset(); fighting = true; gameTouches = 0
    local ns = Load({ plateThreat16 = true, plateCastTarget16 = true, plateImportant16 = true, plateInterrupt16 = true, role = 'TANK' })
    local x = Extra('nameplate1')
    x.plate = GameFrame({}); x.uf = GameFrame({})
    ns.PlateCastExtras16(x, 2060, false); ns.PlateCastTarget16(x); ns.PlateKickRefresh16(); ns.PlateCastClear16(x)
    ns.PlateThreat16('nameplate1')
    assert(gameTouches == 0)
    fighting = false
    local src = io.open('FantasyGlassUI/PlatesPlus.lua'):read('*a')
    for _, bad in ipairs({ 'CastSpell', 'SetCVar', 'SetAttribute', 'hooksecurefunc', 'HookScript', 'ReloadUI', 'SecureActionButton' }) do
        assert(not src:find(bad, 1, true), 'PlatesPlus.lua uses ' .. bad)
    end
end)

test('wired: Nameplates.lua calls this file, options list the four switches, the file loads after Nameplates.lua', function()
    local np = io.open('FantasyGlassUI/Nameplates.lua'):read('*a')
    for _, want in ipairs({ 'ns.PlateThreat16', 'ns.PlateCastExtras16', 'ns.PlateCastClear16', 'ns.PlateCastTarget16', '"UNIT_TARGET"',
                            'ns.PlateKickTick16' }) do
        assert(np:find(want, 1, true), 'Nameplates.lua: ' .. want)
    end
    -- (17.0: extras on demand) Nameplates.lua is the core's; this file is in the extras folder, which loads after the core
    local toc = io.open('FantasyGlassUI/FantasyGlassUI.toc'):read('*a')
    local ex = io.open('FantasyGlassUI_Extras/FantasyGlassUI_Extras.toc'):read('*a')
    assert(toc:find('\nNameplates.lua', 1, true) and not toc:find('\nPlatesPlus.lua', 1, true), 'core toc')
    assert(ex:find('\nPlatesPlus.lua', 1, true) and ex:find('## RequiredDeps: FantasyGlassUI', 1, true), 'extras toc')
    local fl = io.open('FantasyGlassUI_Options/FeatureList.lua'):read('*a')
    local cat = io.open('FantasyGlassUI_Options/Categories.lua'):read('*a')
    for _, k in ipairs({ 'plateThreat16', 'plateCastTarget16', 'plateImportant16', 'plateInterrupt16' }) do
        assert(fl:find('{ "' .. k .. '"', 1, true) and fl:find('DESC.' .. k .. ' = ', 1, true), 'FeatureList: ' .. k)
        assert(cat:find('"' .. k .. '"', 1, true), 'Categories: ' .. k)
    end
end)

for k, v in pairs(saved) do _G[k] = v end
assert(n == 10, n)
