-- (17.0) One grid, one corner style, and icons that match, while following 17.0 (FantasyGlassUI/Look17.lua,
-- Look17Art.lua, the follow17 branches in WindowChrome.lua and ThemeLooks.lua; 17.0's aura rows and boss icons):
--   the 16.x panels (windows, options, bags, quest log, minimap, tracker, chat, tooltips) take 17.0's square corner
--   art, its 1 px border, its padding on a 4 px grid and its ornament rule under a title; follow17 off puts 16.x back;
--   the buff, debuff, cooldown and nameplate icons are cropped, wear the design's aura ring and 17.0's timer text,
--   a debuff's border in its meaning colour (colour vision); nothing protected changes in a fight.
unpack = unpack or table.unpack
local n = 0
local function test(name, fn) fn(); n = n + 1; print('PASS panels17: ' .. name) end

local saved = {}
for _, k in ipairs({ 'InCombatLockdown', 'CreateFrame', 'FantasyGlassUIDebuffs', 'FantasyGlassUIBuffs', 'GameTooltip',
                     'GameTooltipTextLeft1', 'ChatFrame1', 'hooksecurefunc', 'FantasyGlassUI17', 'C_UnitAuras',
                     'UnitExists', 'GetTime', 'UIParent', 'STANDARD_TEXT_FONT', 'issecretvalue' }) do saved[k] = _G[k] end

local fighting = false
_G.InCombatLockdown = function() return fighting end
_G.CreateFrame = function() return setmetatable({}, { __index = function() return function() end end }) end

-- Regions and frames. A protected frame (IsProtected) counts every size, place or show change made on it in a fight.
local protectedWrites = 0
local function Region(kind)
    local t = { shown = true, points = {}, kind = kind or 'Texture', coords = { 0, 0, 0, 1, 1, 0, 1, 1 } }
    function t:SetTexture(f) self.file = f end
    function t:SetShown(v) self.shown = v and true or false end
    function t:Show() self.shown = true end
    function t:Hide() self.shown = false end
    function t:IsShown() return self.shown end
    function t:SetAlpha(a) self.alpha = a end
    function t:SetVertexColor(r, g, b, a) self.color = { r, g, b, a } end
    function t:SetPoint(...) self.points[#self.points + 1] = { ... } end
    function t:ClearAllPoints() self.points = {} end
    function t:SetAllPoints() self.all = true end
    function t:SetSize(w, h) self.w, self.h = w, h end
    function t:SetWidth(w) self.w = w end
    function t:SetHeight(h) self.h = h end
    function t:GetWidth() return self.w or 0 end
    function t:GetHeight() return self.h or 0 end
    function t:SetTexCoord(...) self.coords = { ... } end
    function t:GetTexCoord() return unpack(self.coords) end
    function t:SetBlendMode(m) self.blend = m end
    function t:GetBlendMode() return self.blend or 'BLEND' end
    function t:GetObjectType() return self.kind end
    function t:SetFont(path, size, flags) self.font = { path, size, flags } end
    function t:GetFont() return unpack(self.font or { 'Fonts\\16x.ttf', 10, 'OUTLINE' }) end
    function t:GetText() return self.text end
    return t
end
local function Frame(name, w, h, protected)
    local f = { kids = {}, w = w or 36, h = h or 36, name = name, hooks = {}, protected = protected }
    function f:CreateTexture(_, layer, _, sub)
        local t = Region(); t.layer, t.sub = layer, sub
        self.kids[#self.kids + 1] = t
        return t
    end
    function f:GetWidth() return self.w end
    function f:GetHeight() return self.h end
    function f:GetName() return self.name end
    function f:IsProtected() return self.protected and true or false end
    function f:GetObjectType() return 'Frame' end
    function f:HookScript(s, fn) self.hooks[s] = fn end
    for _, m in ipairs({ 'SetSize', 'SetWidth', 'SetHeight', 'SetPoint', 'ClearAllPoints', 'Show', 'Hide', 'SetShown', 'SetAttribute' }) do
        f[m] = function(self) if self.protected and fighting then protectedWrites = protectedWrites + 1 end end
    end
    return f
end
local function Ours(f) local out = {} for _, t in ipairs(f.kids) do if t.shown then out[#out + 1] = t end end return out end
local function Files(f)
    local out = {}
    for _, t in ipairs(f.kids) do if t.shown and t.file then out[#out + 1] = t.file end end
    return table.concat(out, ',')
end
local function With(f, file) local out = {} for _, t in ipairs(f.kids) do if t.file and t.file:find(file, 1, true) then out[#out + 1] = t end end return out end
local function Lines(f) local out = {} for _, t in ipairs(f.kids) do if t.edge17 then out[#out + 1] = t end end return out end
local function Near(a, b) return math.abs(a - b) < 1e-6 end

-- 17.0, as the 16.x side reads it.
local uiFonts = {}
local F = { dispatch = function() end, current = { design = 'Aurora', wellStyle = 'Family', auraTrim = true, finish = 'Balanced' },
            style = { designs = { Aurora = { 'Celestial', { .39, .98, .85 }, { .035, .11, .16 }, { .80, .54, .98 } } } },
            ui = { font = function(fs, size) uiFonts[#uiFonts + 1] = size; fs:SetFont('Fonts\\17.ttf', size, '') end } }
local secretAsked = false
F.style.meaning = function(kind, key, _, typical)
    if type(key) == 'table' then secretAsked = true end
    if kind == 'debuff' and key == 'Magic' then return { .1, .2, .3 } end
    return typical
end
local F17

-- 16.x, with the files that hold the branches (ThemeLooks, WindowChrome) and the 17.0 look (Look17, Look17Art).
local windowChromeRuns, rows
local function Load()
    windowChromeRuns = 0
    local noop = function() end
    local ns = setmetatable({ db = { theme = 'IRON' }, style = 'FANTASY', MEDIA = 'Interface\\AddOns\\FantasyGlassUI\\Media\\',
        FLAT = 'flat',
        themes = { IRON = { style = 'FANTASY' }, GLASSY = { style = 'GLASS' } } },
        { __index = function(_, k) if type(k) == 'string' and k:match('^%u') then return noop end end })
    function ns.SafeName(f) return f.name end
    function ns.SafeWidth(f) return f:GetWidth() end
    function ns:IsSecret(v) return type(v) == 'table' and v.secret == true end
    function ns:HookScriptOn(_, frame, script, fn) frame:HookScript(script, fn); return true end
    function ns:OnTheme() end
    function ns.MaterialArt() return nil, 'metal' end
    function ns.CelestialFor(k) return k end
    function ns:DebuffColor(kind) if kind == 'Magic' then return .2, .6, 1, 1 end return .85, .18, .18, 1 end
    ns.painted = {}
    function ns:Paint(obj, method, role, a) ns.painted[obj] = role; if obj[method] then obj[method](obj, .5, .5, .5, a) end end
    ns.Remastered17 = function() return F17 end
    for _, f in ipairs({ 'ThemeLooks', 'WindowChrome', 'Look17', 'Look17Art' }) do
        assert(loadfile('FantasyGlassUI/' .. f .. '.lua'))('FantasyGlassUI', ns)
    end
    local apply = ns.ApplyWindowChrome
    function ns:ApplyWindowChrome(...) windowChromeRuns = windowChromeRuns + 1; return apply(self, ...) end
    ns.Retheme = function() ns:ApplyWindowChrome() end
    rows = {}
    for _, key in ipairs({ 'Buffs', 'Debuffs' }) do
        local holder = { buttons = {}, updates = 0 }
        function holder.Update() holder.updates = holder.updates + 1 end
        _G['FantasyGlassUI' .. key] = holder
        rows[key] = holder
    end
    return ns
end
-- A 16.x window as ns:Dress leaves it: its corner brackets, a metal bevel, a heavy rim and a title.
local function Window(name, w, h)
    local f = Frame(name, w, h)
    f.suiCorners = { Region(), Region() }
    f.suiMetal = { Region(), Region() }
    f.suiHeavyRim = { Region(), Region() }
    f.title = Region('FontString')
    return f
end

local baseRadius, baseSpacing, baseWeight
test('not following: 16.x\'s radius, spacing, border weight and panels are as they are', function()
    F17 = nil
    local ns = Load()
    baseRadius, baseSpacing, baseWeight = ns.ThemeRadius(), ns.ChromeSpacing(), ns.ThemeEdgeWeight()
    assert(baseWeight == 2, 'an iron theme wears the heavy rim')
    assert(baseSpacing.pad == 18 and baseSpacing.top == 44, 'the Fantasy list spacing')
    local w = Window('FantasyGlassUIBags', 400, 300)
    ns.ChromeDress(w, false)
    for _, t in ipairs(w.kids) do
        if t.file and (t.file:find('Menu\\', 1, true) or t.edge17) then assert(not t.shown, 'nothing of 17.0 shows') end
    end
    assert(w.suiCorners[1].alpha == 1 or w.suiCorners[1].alpha == nil)
end)

local PANELS = { 'FantasyGlassUIBags', 'FantasyGlassUIBank', 'FantasyGlassUIQuestLog', 'FantasyGlassUIMinimap',
                 'FantasyGlassUISetup', 'CharacterFrame', 'SpellBookFrame' }
local ns, wins, body, chat, fill, glassRadius
test('following: every listed panel wears 17.0\'s corner art, 1 px border, 4 px grid and ornament rule', function()
    F17 = F
    ns = Load()
    assert(ns.PANEL17 and ns.Grid17, 'the 17.0 panel metrics')
    assert(ns.ThemeRadius() == 0, '17.0 is square: its corner art carries the shape')
    glassRadius = ns.ThemeRadius('GLASSY', 'GLASS')
    assert(glassRadius > 0, 'a named theme (a preview) keeps its own radius')
    ns.db.theme = 'GLASSY'
    assert(ns.ThemeRadius() == 0, 'a Glass theme too')
    ns.db.theme = 'IRON'
    local sp = ns.ChromeSpacing()
    for _, k in ipairs({ 'pad', 'top', 'titleY', 'note' }) do assert(type(sp[k]) == 'number' and sp[k] % 4 == 0, k .. ' on the grid') end
    assert(sp.pad == 12 and sp.top == 44)
    assert(ns.ThemeEdgeWeight() == 1, '17.0\'s single line, not the heavy rim')
    assert(ns.Grid17(30) == 28 and ns.Grid17(11) == 8 and ns.Grid17(-3) == 0)
    wins = {}
    for i, name in ipairs(PANELS) do
        wins[i] = Window(name, 420, 320)
        ns.ChromeDress(wins[i], false)
    end
    body = Frame('FantasyGlassUITrackerBody', 240, 300)
    body.sui17Panel = 'lite'
    ns.ChromeDress(body, true)
    chat = Frame('ChatFrame1', 430, 180)
    fill = Region(); fill.w, fill.h = 440, 196
    chat.suiChatFill = fill
    _G.ChatFrame1 = chat
    local tip = Frame('GameTooltip', 220, 90)
    tip.suiPanel = true
    tip.suiCorners = { Region() }
    _G.GameTooltip, _G.GameTooltipTextLeft1 = tip, Region('FontString')
    assert(ns:ApplyFollow17() == true)
    for _, w in ipairs(wins) do
        local corners = With(w, 'Menu\\Corner')
        assert(#corners == 4, w.name .. ': four corners')
        for _, c in ipairs(corners) do
            assert(c.shown and c.w % 4 == 0 and c.w <= 28 and c.w >= 12, w.name .. ' corner ' .. tostring(c.w))
        end
        local lines = Lines(w)
        assert(#lines == 4, w.name .. ': 17.0\'s inner edge')
        for _, l in ipairs(lines) do
            assert(l.shown and (l.w == 1 or l.h == 1), 'one pixel')
            local p = l.points[1]
            assert(math.abs(p[4]) % 4 == 0 and math.abs(p[5]) % 4 == 0 and (math.abs(p[4]) == 4 or math.abs(p[5]) == 4), 'inset on the grid')
        end
        assert(w.suiCorners[1].alpha == 0, '16.x\'s corner brackets give way')
        assert(w.suiMetal[1].alpha == 0, 'the metal bevel gives way to one line')
        assert(not w.suiHeavyRim[1].shown, 'no heavy rim')
        local rule = w.title17
        assert(rule and rule.shown and rule.file:find('Ornaments\\aurora', 1, true), w.name .. ': the ornament rule under its title')
        assert(rule.points[1][2] == w.title and rule.points[1][3] == 'BOTTOM' and rule.points[1][5] % 4 == 0)
    end
    -- the tracker and chat: the corners and the edge, over their own see-through backing (no enamel)
    assert(#With(body, 'Menu\\Corner') == 4 and #Lines(body) == 4 and #With(body, 'Menu\\Enamel') == 0)
    for _, c in ipairs(With(body, 'Menu\\Corner')) do assert(c.shown and c.w % 4 == 0) end
    local cc = With(chat, 'Menu\\Corner')
    assert(#cc == 4 and #Lines(chat) == 4 and #With(chat, 'Menu\\Enamel') == 0, 'chat: corners and edge')
    for _, c in ipairs(cc) do assert(c.shown and c.points[1][2] == fill, 'on the chat\'s own backing') end
    -- tooltips: the same corner art, on the grid
    local fit = ns.TipFit17(300, 120)
    assert(fit.corner % 4 == 0 and fit.corner >= 12)
    local tc = With(tip, 'Menu\\Corner')
    assert(#tc == 4 and tc[1].shown and tc[1].w % 4 == 0)
    for _, t in ipairs(tip.kids) do
        for _, p in ipairs(t.points) do
            if type(p[4]) == 'number' then assert(p[4] % 4 == 0 or math.abs(p[4]) == 1, 'tooltip inset on the grid ' .. p[4]) end
        end
    end
    assert(windowChromeRuns >= 1, 'the rounded pieces and list windows laid out again')
end)

test('follow17 off: 16.x\'s corners, radius, spacing, bevel and rim come back exactly', function()
    local runs = windowChromeRuns
    ns.db.follow17 = false
    assert(ns:ApplyFollow17() == true)
    local sp = ns.ChromeSpacing()
    assert(ns.ThemeRadius() == baseRadius and ns.ThemeEdgeWeight() == baseWeight)
    assert(sp.pad == baseSpacing.pad and sp.top == baseSpacing.top and sp.titleY == baseSpacing.titleY and sp.note == nil, '16.x\'s own spacing')
    for _, w in ipairs(wins) do
        for _, t in ipairs(w.kids) do assert(not t.shown, w.name .. ': nothing of 17.0 left') end
        assert(w.title17 and not w.title17.shown)
        assert(w.suiCorners[1].alpha == 1 and w.suiMetal[1].alpha == 1)
        assert(w.suiHeavyRim[1].shown, 'the heavy rim is back')
    end
    ns.db.theme = 'GLASSY'
    assert(ns.ThemeRadius() == glassRadius, 'Glass rounds again')
    ns.db.theme = 'IRON'
    assert(#Ours(body) == 0 and #Ours(chat) == 0)
    assert(windowChromeRuns > runs, 'laid out again for 16.x')
    ns.db.follow17 = nil
    assert(ns:ApplyFollow17() == true)
    assert(#With(wins[1], 'Menu\\Corner') == 4 and With(wins[1], 'Menu\\Corner')[1].shown)
end)

test('in a fight nothing is made, moved or sized; the end of it draws', function()
    F17 = F
    local ns2 = Load()
    fighting = true
    protectedWrites = 0
    local w = Window('CharacterFrame', 400, 400)
    w.protected = true
    ns2.ChromeDress(w, false)
    assert(#w.kids == 0, 'waits for the fight to end')
    assert(ns2:ApplyFollow17() == false)
    assert(protectedWrites == 0)
    fighting = false
    assert(ns2:ApplyFollow17() == true)
    assert(#With(w, 'Menu\\Corner') == 4)
    fighting = true
    w.hooks.OnSizeChanged(w)
    assert(protectedWrites == 0, 'nothing protected changed: ' .. protectedWrites)
    fighting = false
end)

-- Icons: 16.x's buff and debuff rows, action buttons and nameplate debuffs.
local function Icon(name, protected)
    local b = Frame(name, 30, 30, protected)
    b.icon = Region(); b.icon.coords = { 0, 0, 0, 1, 1, 0, 1, 1 }
    local cdText = Region('FontString')
    b.cd = { GetCountdownFontString = function() return cdText end, text = cdText }
    b.time = Region('FontString')
    b.suiBorder = { SetBackdropBorderColor = function(self, r, g, bb, a) self.color = { r, g, bb, a } end }
    return b
end
local function Ring(b) for _, t in ipairs(b.kids) do if t.shown and t.file and t.file:find('aura_ring', 1, true) then return t end end end
local function Cropped(t) local c = t.coords return Near(c[1], .08) and Near(c[2], .08) and Near(c[7], .92) and Near(c[8], .92) end

test('following: buff, debuff, cooldown and nameplate icons are cropped, ringed and in 17.0\'s timer text', function()
    F17 = F
    local ns3 = Load()
    local buff, debuff = Icon('buff'), Icon('debuff')
    rows.Buffs.buttons[1], rows.Debuffs.buttons[1] = buff, debuff
    local btn = Icon('FantasyGlassUIBar1Button1', true)
    ns3.buttonLooks = { [btn] = { btn = btn, icon = btn.icon, cd = btn.cd } }
    local plate = Icon('plate')
    uiFonts = {}
    ns3:ApplyArt17()
    assert(ns3.Icon17Aura(plate, 'Magic', true, 'plate') == true, 'a nameplate debuff is dressed as it is drawn')
    for _, b in ipairs({ buff, debuff, plate }) do
        assert(Cropped(b.icon), b.name .. ' cropped')
        assert(Ring(b), b.name .. ' wears the aura ring')
        assert(b.cd.text.font[2] == 12 and b.cd.text.font[1] == 'Fonts\\17.ttf', b.name .. ': 17.0\'s timer text')
    end
    assert(Cropped(btn.icon) and Files(btn):find('action_ring', 1, true), 'the action button: cropped, its ring')
    assert(btn.cd.text.font[2] == 12, 'the action cooldown in 17.0\'s timer text')
    assert(buff.time.font[2] == 12, 'a weapon enchant\'s time too')
    -- a debuff's border in its meaning colour (17.0's colour vision), the ring with it
    ns3.Icon17Aura(debuff, 'Magic', true, 'row')
    assert(debuff.suiBorder.color[1] == .1 and debuff.suiBorder.color[3] == .3, 'the meaning colour')
    assert(Ring(debuff).color[1] == .1, 'the ring in it too')
    ns3.Icon17Aura(debuff, { secret = true }, true, 'row')
    assert(debuff.suiBorder.color[1] == .85 and not secretAsked, 'a secret kind: 16.x\'s own colour; never handed on')
    ns3.Icon17Aura(debuff, 'Curse', true, 'row')
    assert(debuff.suiBorder.color[1] == .85, 'no meaning for it: the typical colour')
    ns3.Icon17Aura(buff, nil, false, 'row')
    assert(Ring(buff).color == nil or Ring(buff).color[1] == 1, 'a buff\'s ring stays white')
    -- off: the rings go, the text and crop come back, the rows draw their 16.x colours again
    ns3.db.follow17 = false
    ns3:ApplyArt17()
    for _, b in ipairs({ buff, debuff, plate }) do
        assert(not Ring(b), b.name .. ': no ring')
        assert(b.cd.text.font[1] == 'Fonts\\16x.ttf' and b.cd.text.font[2] == 10, b.name .. ': 16.x\'s text back')
        assert(b.icon.coords[1] == 0 and b.icon.coords[8] == 1, b.name .. ': 16.x\'s own crop back')
    end
    assert(btn.cd.text.font[2] == 10 and btn.icon.coords[1] == 0)
    assert(rows.Debuffs.updates > 0, 'the debuff row redrawn in 16.x\'s colours')
    assert(ns3.painted[plate.suiBorder] == '@border', 'the plate\'s border back to 16.x\'s')
    assert(ns3.Icon17Aura(Icon('later'), 'Magic', true, 'plate') == false, 'not following: nothing dressed')
end)

test('icons in a fight: our own nameplate icons dress, protected buttons wait', function()
    F17 = F
    local ns4 = Load()
    fighting = true
    protectedWrites = 0
    local plate = Icon('plate')
    assert(ns4.Icon17Aura(plate, 'Magic', true, 'plate') == true and Ring(plate))
    local guarded = Icon('guarded', true)
    assert(ns4.Icon17Aura(guarded, 'Magic', true, 'plate') == false and #guarded.kids == 0)
    assert(ns4:ApplyArt17() == false)
    assert(protectedWrites == 0)
    fighting = false
end)

test('16.x\'s rows and nameplates hand each debuff to the 17.0 look; Panels use the same art paths', function()
    local auras = io.open('FantasyGlassUI/Auras.lua'):read('*a')
    local plates = io.open('FantasyGlassUI/Nameplates.lua'):read('*a')
    assert(auras:find('ns.Icon17Aura(b, a.dispelName, filter == "HARMFUL", "row")', 1, true))
    assert(plates:find('ns.Icon17Aura(b, a.dispelName, true, "plate")', 1, true))
    local tracker = io.open('FantasyGlassUI/Tracker.lua'):read('*a')
    assert(tracker:find('body.sui17Panel = "lite"', 1, true))
end)

------------------------------------------------------------------------------------------
-- 17.0's own icons: the aura rows (Readouts.lua) and the boss and arena debuffs (BossAuras.lua).
------------------------------------------------------------------------------------------
local methods = {}
local function widget(kind, parent)
    local t = { kind = kind, parent = parent, shown = true, w = 1, h = 1, coords = { 0, 1, 0, 1 }, level = 1 }
    return setmetatable(t, { __index = function(_, k) return methods[k] or (type(k) == 'string' and k:match('^%u') and function() end) or nil end })
end
function methods.Show(t) t.shown = true end
function methods.Hide(t) t.shown = false end
function methods.IsShown(t) return t.shown end
function methods.SetShown(t, v) t.shown = v and true or false end
function methods.SetSize(t, w, h) t.w, t.h = w, h end
function methods.SetWidth(t, w) t.w = w end
function methods.SetHeight(t, h) t.h = h end
function methods.GetWidth(t) return t.w end
function methods.GetHeight(t) return t.h end
function methods.SetPoint(t, p, rel, rp, x, y) t.x, t.y = x, y end
function methods.SetTexCoord(t, ...) t.coords = { ... } end
function methods.SetTexture(t, f) t.file = f return true end
function methods.SetColorTexture(t, r, g, b, a) t.colour = { r, g, b, a } end
function methods.SetVertexColor(t, r, g, b, a) t.colour = { r, g, b, a } end
function methods.SetAlpha(t, a) t.alpha = a end
function methods.SetFont(t, p, s, f) t.font = { p, s, f } end
function methods.GetFont() return 'Fonts\\FRIZQT__.TTF', 12, '' end
function methods.SetText(t, s) t.text = s end
function methods.GetText(t) return t.text end
function methods.CreateTexture(t) return widget('Texture', t) end
function methods.CreateFontString(t) return widget('FontString', t) end
function methods.GetFrameLevel(t) return t.level end
function methods.GetCountdownFontString(t) t.cdText = t.cdText or widget('FontString', t) return t.cdText end
_G.CreateFrame = function(kind, _, parent) return widget(kind, parent) end
_G.UIParent = widget('Frame')
_G.GetTime = function() return 100 end
_G.STANDARD_TEXT_FONT = 'Fonts\\FRIZQT__.TTF'
_G.UnitExists = function() return true end
local auraList = {}
_G.C_UnitAuras = { GetAuraDataByIndex = function(unit, i) local a = auraList[unit] and auraList[unit][i] return a end }
local R = {}
F = { text = {}, current = {}, health = { missing = {}, ready = {} } }
_G.FantasyGlassUI17 = F
function F.T(k) return k end
function F.finite(v) return type(v) == 'number' and v == v and v > -math.huge and v < math.huge end
function F.clean(s, max) return type(s) == 'string' and #s > 0 and #s <= (max or 64) end
function F.copy(t) if type(t) ~= 'table' then return t end local c = {} for k, v in pairs(t) do c[k] = F.copy(v) end return c end
F.runtime = { owners = {}, register = function(name, spec) local o = { name = name, spec = spec } F.runtime.owners[name] = o return o end,
              on = function() return true end, schedule = function(_, _, _, fn) fn() return true end, cancel = function() end, emit = function() end }
F.art = { layer = function(p, key, file, x, y, w, h, alpha)
    local t = p[key]
    if not file then if t then t:Hide() end return end
    if not t then t = p:CreateTexture() p[key] = t end
    t:SetTexture(file) t:SetSize(w, h) t.x, t.y, t.alpha = x, y, alpha t:Show()
    return t
end }
F.style = { meaning = function(kind, key, _, typical) if kind == 'debuff' and key == 'Magic' then return { .1, .2, .3 } end return typical end }
for _, file in ipairs({ 'Client/Capabilities.lua', 'Configuration/Settings.lua', 'Presentation/Type.lua', 'Presentation/Controls.lua', 'Presentation/Layout.lua',
                        'Gameplay/Readouts.lua' }) do
    assert(loadfile('FantasyGlassUI_Remastered/' .. file))('FantasyGlassUI_Remastered', F)
end
F.current = F.settings.resolve({})
F.vitality = { class = function() return 'WARRIOR' end }
F.units = { root = widget('Frame'), effectInk = { Magic = { .35, .7, 1 }, Curse = { .78, .45, 1 } } }
local S = { rims = true, path = 'p\\', accent = { .3, .8, .9 }, bg = { 0, 0, 0 }, light = { 1, 1, 1 } }
local M = F.readouts
local plan = { px = 0, tx = 300, buffY = 0, debuffY = 60, resourceY = 0, span = 300 }

test('17.0\'s aura rows: cropped icons, the aura ring (or a thin design edge), a debuff\'s ring in its meaning colour', function()
    F.current.resources = false
    auraList.target = { { icon = 'i1', applications = 1, expirationTime = 0, sourceUnit = 'player', spellId = 5, dispelName = 'Magic' },
                        { icon = 'i2', applications = 1, expirationTime = 0, sourceUnit = 'player', spellId = 6, dispelName = { hidden = true } } }
    auraList.player = { { icon = 'i3', applications = 1, expirationTime = 0, sourceUnit = 'player', spellId = 7 } }
    M.arrange(plan, S)
    local target, player = M.rows.target, M.rows.player
    assert(target and player)
    for _, row in ipairs({ target, player }) do
        for _, cell in ipairs(row.cells) do
            assert(Near(cell.icon.coords[1], .08) and Near(cell.icon.coords[2], .92), 'cropped')
            assert(cell.trim and cell.trim.shown and cell.trim.file == 'p\\aura_ring', 'the aura ring')
        end
    end
    local c1, c2 = target.cells[1], target.cells[2]
    assert(c1.trim.colour[1] == .1 and c1.trim.colour[3] == .3, 'a Magic debuff: its meaning colour')
    assert(c2.trim.colour[1] == 1, 'an unreadable kind: the ring as it is')
    assert(player.cells[1].trim.colour[1] == 1, 'a buff: the ring as it is')
    S.rims = false
    M.arrange(plan, S)
    assert(not c1.trim.shown, 'no rims: no ring')
    assert(c1.edge17 and #c1.edge17 == 4 and c1.edge17[1].shown, 'a thin design edge instead')
    assert(c1.edge17[1].colour[1] == .1, 'in the debuff\'s meaning colour')
    assert(player.cells[1].edge17[1].colour[1] == .3, 'a buff: the design\'s accent')
    S.rims = true
    M.arrange(plan, S)
    assert(c1.trim.shown and not c1.edge17[1].shown)
end)

test('BossAuras.lua: each boss and arena icon is cropped, ringed, in its meaning colour and 17.0\'s timer text', function()
    _G.issecretvalue = function(v) return type(v) == 'table' and v.hidden == true end
    F.opponents = { tokens = {}, auraMode = function() return 'Off' end }
    assert(loadfile('FantasyGlassUI_Remastered/Gameplay/BossAuras.lua'))('FantasyGlassUI_Remastered', F)
    local B = F.bossAuras
    local slot = B.slot(widget('Frame'))
    assert(Near(slot.icon.coords[1], .08) and Near(slot.icon.coords[2], .92), 'cropped')
    B.dress(slot, S, { auraTrim = true }, 24)
    assert(slot.trim and slot.trim.shown and slot.trim.file == 'p\\aura_ring', 'the design\'s aura ring')
    assert(slot.trim.w == 28, 'just outside the icon')
    assert(slot.cd.cdText.font[2] == 12, '17.0\'s timer text: ' .. tostring(slot.cd.cdText.font[2]))
    B.ink(slot, { dispelName = 'Magic' })
    assert(slot.trim.colour[1] == .1 and slot.trim.colour[3] == .3, 'a Magic debuff: its meaning colour')
    B.ink(slot, { dispelName = { hidden = true } })
    assert(slot.trim.colour[1] == 1, 'a secret kind: the ring as it is')
    B.ink(slot, { dispelName = 'Curse' })
    assert(Near(slot.trim.colour[1], .78), 'no other colour for it: the typical ink')
    B.dress(slot, { rims = false, accent = { .3, .8, .9 } }, { auraTrim = true }, 16)
    assert(not slot.trim.shown and slot.base.colour[1] == .3, 'no rims: a thin edge in the design\'s accent')
    B.ink(slot, { dispelName = 'Magic' })
    assert(slot.base.colour[1] == .1, 'in the debuff\'s meaning colour')
    assert(slot.cd.cdText.font[2] == 10, 'a small icon: smaller numbers')
    _G.issecretvalue = nil
end)

for k, v in pairs(saved) do _G[k] = v end
print(n .. ' panels17 checks passed')
assert(n == 9)
