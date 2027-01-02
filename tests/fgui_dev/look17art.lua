-- (17.0) 17.0's art on the 16.x action buttons, tooltips, minimap and debuff row, while following
-- (FantasyGlassUI/Look17Art.lua): on with the 17.0 build and follow17, off cleanly without; out of a fight only.
local n = 0
local function test(name, fn) fn(); n = n + 1; print('PASS look17art: ' .. name) end

local fighting = false
local saved = {}
for _, k in ipairs({ 'InCombatLockdown', 'CreateFrame', 'FantasyGlassUIDebuffs', 'GameTooltip', 'GameTooltipTextLeft1',
                     'FantasyGlassUILauncher', 'FantasyGlassUIPlannerButton', 'FantasyGlassUIGoldButton' }) do saved[k] = _G[k] end
_G.InCombatLockdown = function() return fighting end
_G.CreateFrame = nil

local secureWrites = 0
local function Region()
    local t = { shown = true, points = {} }
    function t:SetTexture(f) self.file = f end
    function t:SetShown(v) self.shown = v and true or false end
    function t:Show() self.shown = true end
    function t:Hide() self.shown = false end
    function t:IsShown() return self.shown end
    function t:SetAlpha(a) self.alpha = a end
    function t:SetVertexColor(r, g, b, a) self.color = { r, g, b, a } end
    function t:SetPoint(...) self.points[#self.points + 1] = { ... } end
    function t:SetAllPoints() self.all = true end
    function t:SetSize(w, h) self.w, self.h = w, h end
    function t:SetHeight(h) self.h = h end
    function t:SetTexCoord() end
    return t
end
local function Frame(name, w, h)
    local f = { kids = {}, w = w or 36, h = h or 36, name = name, hooks = {} }
    function f:CreateTexture(_, layer, _, sub)
        local t = Region(); t.layer, t.sub = layer, sub
        self.kids[#self.kids + 1] = t
        return t
    end
    function f:GetWidth() return self.w end
    function f:GetHeight() return self.h end
    function f:GetName() return self.name end
    function f:SetAttribute() secureWrites = secureWrites + 1 end
    function f:HookScript(s, fn) self.hooks[s] = fn end
    return f
end
local function Shown(f)
    local k = 0
    for _, t in ipairs(f.kids) do if t.shown then k = k + 1 end end
    return k
end
local function Files(f)
    local out = {}
    for _, t in ipairs(f.kids) do if t.shown and t.file then out[#out + 1] = t.file end end
    return table.concat(out, ',')
end

local F = { dispatch = function() end, current = { design = 'Aurora', wellStyle = 'Family', auraTrim = true, finish = 'Balanced' },
            style = { designs = { Aurora = { 'Celestial', { .39, .98, .85 }, { .035, .11, .16 }, { .80, .54, .98 } } } } }
local F17
local btn, debuff, tip, box, launcher
local function Load()
    local ns = { db = {}, themes = {}, MEDIA = 'Interface\\AddOns\\FantasyGlassUI\\Media\\' }
    function ns.SafeName(f) return f.name end
    function ns:IsSecret() return false end
    function ns:HookScriptOn(_, frame, script, fn) frame:HookScript(script, fn); return true end
    ns.Remastered17 = function() return F17 end
    assert(loadfile('FantasyGlassUI/Look17.lua'))('FantasyGlassUI', ns)
    assert(loadfile('FantasyGlassUI/Look17Art.lua'))('FantasyGlassUI', ns)
    btn = Frame('FantasyGlassUIBar1Button1')
    ns.buttonLooks = { [btn] = { btn = btn } }
    debuff = Frame(nil)
    _G.FantasyGlassUIDebuffs = { buttons = { debuff } }
    tip = Frame('GameTooltip', 200, 80)
    tip.suiPanel = true
    tip.suiCorners = { Region(), Region() }
    _G.GameTooltip = tip
    _G.GameTooltipTextLeft1 = Region()
    box = Frame('FantasyGlassUIMinimap', 188, 228)
    box.suiZone = Region()
    ns.minimapBox = box
    launcher = Frame('FantasyGlassUILauncher', 22, 22)
    _G.FantasyGlassUILauncher = launcher
    return ns
end

test('not following (no 17.0 build): nothing is drawn', function()
    F17 = nil
    local ns = Load()
    assert(ns.Art17Spec() == nil)
    assert(ns:ApplyArt17() == 0)
    assert(#btn.kids == 0 and #debuff.kids == 0 and #tip.kids == 0 and #box.kids == 0 and #launcher.kids == 0)
    assert(ns.Art17Key(nil) == 'off')
end)

test('following: the action trim, the aura ring, the tooltip panel and ornament, the zone plate and map ring', function()
    F17 = F
    local ns = Load()
    local spec = ns.Art17Spec()
    assert(spec and spec.design == 'Aurora' and spec.rims == true)
    local shown = ns:ApplyArt17()
    assert(shown == 5, shown)
    assert(Files(btn) == 'Interface\\AddOns\\FantasyGlassUI\\Media\\starcut\\signature\\aurora\\action_ring', Files(btn))
    assert(Files(debuff):find('aurora\\aura_ring', 1, true))
    local tf = Files(tip)
    assert(tf:find('Menu\\Enamel', 1, true) and tf:find('Menu\\Inset', 1, true) and tf:find('Menu\\Corner', 1, true)
        and tf:find('Menu\\Rule', 1, true) and tf:find('Ornaments\\aurora.tga', 1, true), tf)
    assert(tip.suiCorners[1].alpha == 0, '16.x corners give way')
    assert(tip.hooks.OnSizeChanged and tip.hooks.OnShow)
    local zf = Files(box)
    assert(zf:find('Menu\\Inset', 1, true) and zf:find('Menu\\Rule', 1, true))
    for _, t in ipairs(box.kids) do assert(rawget(t, 'sui17Own'), 'the round panel fade leaves the plate') end
    assert(Files(launcher):find('action_ring', 1, true) and not Files(launcher):find('aurora\\star', 1, true))
    assert(secureWrites == 0)
end)

test('17.0\'s Starcut action trim adds the star notch; Clean draws none; a Minimal finish draws no rims', function()
    F17 = F
    local ns = Load()
    F.current.wellStyle = 'Starcut'
    ns:ApplyArt17()
    assert(Files(btn):find('aurora\\star', 1, true))
    F.current.wellStyle = 'Clean'
    ns:ApplyArt17()
    assert(Shown(btn) == 0 and Shown(launcher) == 0)
    assert(Files(debuff):find('aura_ring', 1, true))
    F.current.wellStyle, F.current.finish = 'Family', 'Minimal'
    ns:ApplyArt17()
    assert(Shown(btn) == 0 and Shown(debuff) == 0)
    assert(Files(tip):find('Menu\\Enamel', 1, true), 'the panel is not a rim: it stays')
    F.current.finish = 'Balanced'
end)

test('17.0\'s aura border off: the debuff row loses its ring only', function()
    F17 = F
    local ns = Load()
    F.current.auraTrim = false
    ns:ApplyArt17()
    assert(Shown(debuff) == 0 and Files(btn):find('action_ring', 1, true))
    F.current.auraTrim = true
end)

test('follow17 off (or the 17.0 build gone): every piece comes off and 16.x\'s corners come back', function()
    F17 = F
    local ns = Load()
    ns:ApplyArt17()
    assert(Shown(btn) > 0 and Shown(tip) > 0 and Shown(box) > 0)
    ns.db.follow17 = false
    ns:ApplyArt17()
    assert(Shown(btn) == 0 and Shown(debuff) == 0 and Shown(tip) == 0 and Shown(box) == 0 and Shown(launcher) == 0)
    assert(tip.suiCorners[1].alpha == 1)
    ns.db.follow17 = nil
    ns:ApplyArt17()
    assert(Shown(btn) > 0)
    F17 = nil
    ns:ApplyArt17()
    assert(Shown(btn) == 0 and Shown(tip) == 0)
end)

test('in a fight nothing is made or changed; the end of it draws', function()
    F17 = F
    local ns = Load()
    fighting = true
    assert(ns:ApplyArt17() == false and ns.Art17Watch() == false)
    assert(#btn.kids == 0 and #tip.kids == 0)
    fighting = false
    assert(ns.Art17Watch() == true and Shown(btn) > 0)
    assert(ns.Art17Watch() == false, 'nothing changed: not drawn again')
    F.current.wellStyle = 'Starcut'
    assert(ns.Art17Watch() == true)
    F.current.wellStyle = 'Family'
    -- a tooltip resized in a fight keeps its pieces as they are
    ns:ApplyArt17()
    local before = Shown(tip)
    fighting = true
    tip.w = 60
    tip.hooks.OnSizeChanged(tip)
    assert(Shown(tip) == before)
    fighting = false
    tip.hooks.OnSizeChanged(tip)
    assert(Shown(tip) < before, 'a narrow tip: no corners, no ornament')
end)

test('a narrow tooltip keeps the panel without corners or ornament', function()
    F17 = F
    local ns = Load()
    local a, b = ns.TipFit17(300, 120), ns.TipFit17(70, 20)
    assert(a.corner == 16 and a.ornament == 160, 'on the 4 px grid')
    assert(b.corner == 0 and b.ornament == 0)
end)

test('Look17Art.lua loads after Look17.lua in the toc', function()
    local toc = io.open('FantasyGlassUI/FantasyGlassUI.toc'):read('*a')
    local a, b = toc:find('\nLook17.lua', 1, true), toc:find('\nLook17Art.lua', 1, true)
    assert(a and b and b > a)
end)

for k, v in pairs(saved) do _G[k] = v end
assert(n == 8)
