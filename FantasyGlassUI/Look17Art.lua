local _, ns = ...
------------------------------------------------------------------------------------------
-- (17.0) 17.0's art on the 16.x pieces that took only its colours (after Look17.lua, while following):
--   action buttons (our own bars and the game's bars we skin): 17.0's action trim, the design's action ring and,
--     on Starcut, its star notch (17.0's "Action trim", wellStyle; none on Clean, a Minimal finish or Clean material);
--   tooltips: 17.0's panel (Menu\Enamel, a Menu\Inset header band, Menu\Corner, a Menu\Rule along the top) and the
--     design's ornament as the header rule;
--   the minimap: its buttons wear the design's action ring, the zone's name a 17.0 plate (Menu\Inset and a
--     Menu\Rule); the slim ring stays as it is (no compass art);
--   the debuff row: 17.0's aura border (auraTrim), the design's aura ring.
--   icons that match: the buff and debuff rows, the action buttons and the nameplate debuffs cropped as 17.0 crops its
--     own (.08-.92), the aura ring on each aura, their timers in 17.0's timer text, a debuff's border and ring in its
--     meaning colour (F.style.meaning: 17.0's colour vision); 16.x's own crop, text and colours back when not following.
-- Each piece is our own texture, made and shown out of a fight only, never a secure attribute; all of it shows
-- only while following (the 17.0 build loaded and follow17 on) and is hidden again, with what it covered put back,
-- when not.
------------------------------------------------------------------------------------------
local type, pairs, ipairs, pcall, tostring, math, setmetatable, rawget, unpack = type, pairs, ipairs, pcall, tostring, math, setmetatable, rawget, unpack

local ROOT = "Interface\\AddOns\\FantasyGlassUI\\"
local MENU = ROOT .. "Menu\\"
local SIGNATURE = ROOT .. "Media\\starcut\\signature\\"

local function Fighting() return InCombatLockdown and InCombatLockdown() and true or false end
local function Mix(a, b, t) return { a[1] * (1 - t) + b[1] * t, a[2] * (1 - t) + b[2] * t, a[3] * (1 - t) + b[3] * t } end
local function Folder(design) return (design:lower():gsub(" ", "_")) end

-- 17.0's look now, as the pieces here need it, or nil when not following. 17.0's own reading of its settings
-- (F.style.forView) when it answers; otherwise the same rules read here (Artwork.lua's describe).
function ns.Art17Spec()
    if not (ns.Follow17On and ns.Follow17On()) then return nil end
    local F = ns.Remastered17 and ns.Remastered17()
    if type(F) ~= "table" or type(F.style) ~= "table" or type(F.style.designs) ~= "table" then return nil end
    local v = type(F.current) == "table" and F.current or {}
    local design = v.design
    if not (type(design) == "string" and F.style.designs[design]) then design = ns.follow17Design end
    local d = type(design) == "string" and F.style.designs[design]
    if type(d) ~= "table" then return nil end
    local s
    if type(F.style.forView) == "function" then
        local ok, got = pcall(F.style.forView, v, design)
        if ok and type(got) == "table" then s = got end
    end
    local spec = { design = design, well = v.wellStyle or "Family", auraTrim = v.auraTrim ~= false }
    if s then
        spec.path, spec.rims = s.path, s.rims and true or false
        spec.accent, spec.bg, spec.light = s.accent, s.bg, s.light
    else
        local clean = v.contrast or v.plain or v.material == "Clean" or v.quality == "Static" or v.quality == "Performance"
        spec.path = SIGNATURE .. Folder(design) .. "\\"
        spec.rims = not clean and v.finish ~= "Minimal"
    end
    spec.accent = type(spec.accent) == "table" and spec.accent or d[2]
    spec.bg = type(spec.bg) == "table" and spec.bg or d[3]
    spec.light = type(spec.light) == "table" and spec.light or Mix(spec.accent, { 1, 1, 1 }, 0.4)
    if type(spec.path) ~= "string" then spec.path = SIGNATURE .. Folder(design) .. "\\" end
    return spec
end

-- The action trim 17.0 draws on a well (Encounter.lua styleSlot): the ring, and the star notch on Starcut.
function ns.WellArt17(spec)
    if type(spec) ~= "table" or not spec.rims or spec.well == "Clean" then return nil, nil end
    return spec.path .. "action_ring", (spec.well == "Starcut") and (spec.path .. "star") or nil
end
-- The aura border 17.0 draws on an aura (Readouts.lua): the design's aura ring, with auraTrim on.
function ns.AuraArt17(spec)
    if type(spec) ~= "table" or not spec.rims or not spec.auraTrim then return nil end
    return spec.path .. "aura_ring"
end
-- The key the pieces were last drawn for: drawn again when it changes.
function ns.Art17Key(spec)
    if type(spec) ~= "table" then return "off" end
    return table.concat({ spec.design, tostring(spec.rims), tostring(spec.well), tostring(spec.auraTrim), spec.path }, "|")
end

local made = setmetatable({}, { __mode = "k" })     -- frame -> our pieces on it
ns.art17Made = made

local function Tex(frame, layer, sub, file)
    local t = frame:CreateTexture(nil, layer, nil, sub)
    if file then t:SetTexture(file) end
    t.sui, t.ignoreInLayout = true, true
    return t
end
local function Put(t, file, shown)
    if not t then return end
    if shown and file then t:SetTexture(file) end
    t:SetShown(shown and file ~= nil)
end

-- (17.0: icons that match) An icon's picture cropped as 17.0 crops its own (.08-.92), and its timer in 17.0's timer
-- text (Controls.lua U.font at 12, as the aura rows' times). What 16.x had is kept on the texture or the text the
-- first time and put back when not following.
local CROP = { 0.08, 0.08, 0.08, 0.92, 0.92, 0.08, 0.92, 0.92 }
function ns.Crop17(icon, on)
    if type(icon) ~= "table" or type(icon.SetTexCoord) ~= "function" then return false end
    local keep = rawget(icon, "sui17Crop")
    if on then
        if not keep then
            local got = { pcall(icon.GetTexCoord, icon) }
            if not got[1] or type(got[2]) ~= "number" then got = { true, 0, 0, 0, 1, 1, 0, 1, 1 } end
            table.remove(got, 1)
            rawset(icon, "sui17Crop", got)
        end
        icon:SetTexCoord(unpack(CROP))
        return true
    elseif keep then
        rawset(icon, "sui17Crop", nil)
        icon:SetTexCoord(unpack(keep))
    end
    return false
end
local function CountdownText(cd)
    if type(cd) ~= "table" or type(cd.GetCountdownFontString) ~= "function" then return nil end
    local ok, fs = pcall(cd.GetCountdownFontString, cd)
    if ok and type(fs) == "table" and type(fs.SetFont) == "function" then return fs end
end
function ns.Timer17Font(fs, on)
    if type(fs) ~= "table" or type(fs.SetFont) ~= "function" then return false end
    local keep = rawget(fs, "sui17Font")
    if on then
        local F = ns.Remastered17 and ns.Remastered17()
        local font = type(F) == "table" and type(F.ui) == "table" and F.ui.font
        if type(font) ~= "function" then return false end
        if not keep then
            local ok, path, size, flags = pcall(fs.GetFont, fs)
            if not ok or type(path) ~= "string" then return false end
            rawset(fs, "sui17Font", { path, size, flags })
        end
        return (pcall(font, fs, ns.PANEL17 and ns.PANEL17.timer or 12))
    elseif keep then
        rawset(fs, "sui17Font", nil)
        pcall(fs.SetFont, fs, keep[1], keep[2], keep[3] or "")
    end
    return false
end
-- The icon, its cooldown's numbers and its own time text (a weapon enchant's) in 17.0's look, or back.
local function Face(icon, cd, time, on)
    ns.Crop17(icon, on)
    ns.Timer17Font(CountdownText(cd), on)
    ns.Timer17Font(time, on)
end
local function Protected(f)
    if type(f) ~= "table" or type(f.IsProtected) ~= "function" then return false end
    local ok, yes = pcall(f.IsProtected, f)
    return ok and yes and true or false
end

-- An action button (16.x's skin, a record in ns.buttonLooks): the ring over the whole well, the notch top right.
local function DressWell(btn, spec, rec)
    if type(rec) == "table" then Face(rec.icon, rec.cd, nil, spec ~= nil) end     -- (the icon cropped, its cooldown's numbers)
    local ring, notch = ns.WellArt17(spec)
    local p = made[btn]
    if not p then
        if not ring then return false end
        p = { kind = "well" }
        p.ring = Tex(btn, "OVERLAY", 3)
        p.ring:SetAllPoints(btn)
        p.ring:SetAlpha(0.88)
        p.notch = Tex(btn, "OVERLAY", 5)
        p.notch:SetSize(12, 12)
        p.notch:SetPoint("TOPRIGHT", btn, "TOPRIGHT", 0, 0)
        p.notch:SetAlpha(0.96)
        made[btn] = p
    end
    Put(p.ring, ring, ring ~= nil)
    Put(p.notch, notch, notch ~= nil)
    return ring ~= nil
end

-- A buff or debuff on 16.x's rows (or a nameplate's): the aura ring just outside the icon, the icon cropped, its
-- timer in 17.0's text; a debuff's border (and ring) in its meaning colour (ns.Icon17Aura).
local function DressAura(b, spec)
    Face(rawget(b, "icon"), rawget(b, "cd"), rawget(b, "time"), spec ~= nil)
    local art = ns.AuraArt17(spec)
    local p = made[b]
    if not p then
        if not art then return false end
        p = { kind = "aura" }
        p.ring = Tex(b, "OVERLAY", 3)
        p.ring:SetPoint("TOPLEFT", b, "TOPLEFT", -3, 3)
        p.ring:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 3, -3)
        p.ring:SetAlpha(0.92)
        made[b] = p
    end
    Put(p.ring, art, art ~= nil)
    return art ~= nil
end

-- A debuff's colour while following: 17.0's meaning colour for its kind (F.style.meaning, so 17.0's colour vision),
-- from 16.x's own colour for it (ns:DebuffColor, which reads the kind only when it is a plain string).
function ns.Debuff17Color(kind)
    local r, g, b = 0.85, 0.18, 0.18
    if ns.DebuffColor then
        local ok, cr, cg, cb = pcall(ns.DebuffColor, ns, kind)
        if ok and type(cr) == "number" then r, g, b = cr, cg, cb end
    end
    if type(kind) ~= "string" or (ns.IsSecret and ns:IsSecret(kind)) then return r, g, b end
    local F = ns.Remastered17 and ns.Remastered17()
    local meaning = type(F) == "table" and type(F.style) == "table" and F.style.meaning
    if type(meaning) ~= "function" then return r, g, b end
    local ok, c = pcall(meaning, "debuff", kind, nil, { r, g, b })
    if ok and type(c) == "table" and type(c[1]) == "number" then return c[1], c[2], c[3] end
    return r, g, b
end
-- 17.0's look for one aura icon as it is drawn (Auras.lua's rows: where "row"; Nameplates.lua: "plate"), in a fight
-- too on our own frames (never on a protected one then). Not following: nothing, 16.x's own colours stand. Returns
-- whether the icon wears 17.0's look.
local icons = setmetatable({}, { __mode = "k" })           -- icon -> where it lives ("row" or "plate")
ns.icons17 = icons
local specAt, specNow
local function SpecNow()                                    -- (a crowd of plates asks many times in the same moment)
    local now = GetTime and GetTime()
    if now and now == specAt then return specNow end
    specNow, specAt = ns.Art17Spec(), now
    return specNow
end
function ns.Icon17Aura(b, kind, harmful, where)
    if type(b) ~= "table" or not b.CreateTexture then return false end
    icons[b] = where or "row"
    local spec = SpecNow()
    if not spec then return false end
    if not made[b] and Fighting() and Protected(b) then return false end
    DressAura(b, spec)
    local p = made[b]
    local r, g, bl = 1, 1, 1
    if harmful then r, g, bl = ns.Debuff17Color(kind) end
    local border = rawget(b, "suiBorder")
    if harmful and type(border) == "table" and border.SetBackdropBorderColor then border:SetBackdropBorderColor(r, g, bl, 1) end
    if p and p.ring then
        if harmful then p.ring:SetVertexColor(r, g, bl, 1) else p.ring:SetVertexColor(1, 1, 1, 1) end
    end
    return true
end
-- Not following any more: each icon as 16.x draws it (the rows draw themselves again, a plate's rim is the theme's).
local function IconsBack()
    for b, where in pairs(icons) do
        if where == "plate" then
            local border = rawget(b, "suiBorder")
            if type(border) == "table" and ns.Paint then ns:Paint(border, "SetBackdropBorderColor", "@border", 1) end
        end
    end
    for _, key in ipairs({ "FantasyGlassUIBuffs", "FantasyGlassUIDebuffs" }) do
        local row = rawget(_G, key)
        if type(row) == "table" and type(row.Update) == "function" then pcall(row.Update) end
    end
end

-- A tooltip: the enamel over 16.x's fill (under the words), a header band behind the first line, 17.0's corners,
-- a rule along the top and the design's ornament on it. Narrow tips keep the panel without corners or ornament.
local TIP_CORNERS = { { "TOPLEFT", 0, 1, 0, 1 }, { "TOPRIGHT", 1, 0, 0, 1 }, { "BOTTOMLEFT", 0, 1, 1, 0 }, { "BOTTOMRIGHT", 1, 0, 1, 0 } }
function ns.TipFit17(w, h)
    w, h = tonumber(w) or 0, tonumber(h) or 0
    local grid = ns.Grid17 or function(v) return math.floor(math.max(0, v) / 4) * 4 end   -- (17.0's 4 px grid, Look17.lua)
    local corner = grid(math.min(ns.PANEL17 and ns.PANEL17.tipCorner or 16, w / 5, h / 5))
    return { corner = corner >= 12 and corner or 0, ornament = w >= 120 and grid(math.min(160, w * 0.6)) or 0 }
end
local function FitTip(tip)
    local p = made[tip]
    if not p or Fighting() then return end
    local on = p.on
    local w, h = 0, 0
    local okW, vw = pcall(tip.GetWidth, tip)
    local okH, vh = pcall(tip.GetHeight, tip)
    if okW and type(vw) == "number" and not (ns.IsSecret and ns:IsSecret(vw)) then w = vw end
    if okH and type(vh) == "number" and not (ns.IsSecret and ns:IsSecret(vh)) then h = vh end
    local fit = ns.TipFit17(w, h)
    for _, c in ipairs(p.corners) do
        c:SetSize(fit.corner, fit.corner)
        c:SetShown(on and fit.corner > 0)
    end
    p.ornament:SetSize(fit.ornament > 0 and fit.ornament or 1, 12)
    p.ornament:SetShown(on and p.art ~= nil and fit.ornament > 0)
end
local function DressTip(tip, spec)
    local p = made[tip]
    if not p then
        if not spec then return false end
        p = { kind = "tip", corners = {} }
        p.enamel = Tex(tip, "BACKGROUND", 7, MENU .. "Enamel")
        p.enamel:SetPoint("TOPLEFT", tip, "TOPLEFT", 1, -1)
        p.enamel:SetPoint("BOTTOMRIGHT", tip, "BOTTOMRIGHT", -1, 1)
        p.band = Tex(tip, "BORDER", 6, MENU .. "Inset")
        local base = ns.SafeName and ns.SafeName(tip)
        local first = type(base) == "string" and rawget(_G, base .. "TextLeft1")
        if type(first) == "table" then
            p.band:SetPoint("BOTTOMLEFT", first, "BOTTOMLEFT", -8, -4)
        else
            p.band:SetPoint("BOTTOMLEFT", tip, "TOPLEFT", 4, -24)
        end
        p.band:SetPoint("TOPRIGHT", tip, "TOPRIGHT", -4, -4)
        p.rule = Tex(tip, "BORDER", 7, MENU .. "Rule")
        p.rule:SetPoint("TOPLEFT", tip, "TOPLEFT", 8, -1)
        p.rule:SetPoint("TOPRIGHT", tip, "TOPRIGHT", -8, -1)
        p.rule:SetHeight(4)
        for i, c in ipairs(TIP_CORNERS) do
            local t = Tex(tip, "OVERLAY", 6, MENU .. "Corner")
            t:SetTexCoord(c[2], c[3], c[4], c[5])
            t:SetPoint(c[1], tip, c[1], (c[2] == 0) and 1 or -1, (c[4] == 0) and -1 or 1)
            p.corners[i] = t
        end
        p.ornament = Tex(tip, "OVERLAY", 5)
        p.ornament:SetPoint("CENTER", tip, "TOP", 0, 0)
        made[tip] = p
        if ns.HookScriptOn then
            ns:HookScriptOn("17.0 look", tip, "OnSizeChanged", FitTip)
            ns:HookScriptOn("17.0 look", tip, "OnShow", FitTip)
        end
    end
    local on = spec ~= nil
    p.on = on
    p.art = on and ns.Ornament17Path and ns.Ornament17Path(spec.design) or nil
    if on then
        local bg, accent, light = spec.bg, spec.accent, spec.light
        p.enamel:SetVertexColor(bg[1] * 0.7 + 0.024, bg[2] * 0.7 + 0.036, bg[3] * 0.7 + 0.06, 0.94)
        local band = Mix(bg, light, 0.21)
        p.band:SetVertexColor(band[1], band[2], band[3], 0.55)
        p.rule:SetVertexColor(accent[1], accent[2], accent[3], 0.5)
        local r, g, b = 1, 1, 1
        if ns.Trim17Color then r, g, b = ns.Trim17Color(accent) end
        for _, c in ipairs(p.corners) do c:SetVertexColor(r, g, b, 0.94) end
        if p.art then p.ornament:SetTexture(p.art) end
    end
    p.enamel:SetShown(on); p.band:SetShown(on); p.rule:SetShown(on)
    local old = rawget(tip, "suiCorners")                   -- (16.x's own corner brackets give way to 17.0's)
    if type(old) == "table" then for _, c in ipairs(old) do if c.SetAlpha then c:SetAlpha(on and 0 or 1) end end end
    FitTip(tip)
    return on
end

-- The zone's name on the minimap panel: a 17.0 plate behind it and a rule under it. It rides with the words
-- (the slim ring moves them under the map) and stays when a round map hides the square panel.
local function DressZone(box, spec)
    local zone = type(box) == "table" and rawget(box, "suiZone")
    if type(zone) ~= "table" then return false end
    local p = made[box]
    if not p then
        if not spec then return false end
        p = { kind = "zone" }
        p.plate = Tex(box, "BORDER", 6, MENU .. "Inset")
        p.plate:SetPoint("TOPLEFT", zone, "TOPLEFT", -8, 4)
        p.plate:SetPoint("BOTTOMRIGHT", zone, "BOTTOMRIGHT", 8, -4)
        p.rule = Tex(box, "BORDER", 7, MENU .. "Rule")
        p.rule:SetPoint("TOPLEFT", zone, "BOTTOMLEFT", 8, -4)
        p.rule:SetPoint("TOPRIGHT", zone, "BOTTOMRIGHT", -8, -4)
        p.rule:SetHeight(4)
        rawset(p.plate, "sui17Own", true); rawset(p.rule, "sui17Own", true)   -- (the round map's panel fade leaves them)
        made[box] = p
    end
    local on = spec ~= nil
    if on then
        local c = Mix(spec.bg, spec.light, 0.21)
        p.plate:SetVertexColor(c[1], c[2], c[3], 0.8)
        p.rule:SetVertexColor(spec.accent[1], spec.accent[2], spec.accent[3], 0.6)
    end
    p.plate:SetShown(on); p.rule:SetShown(on)
    return on
end

local TIPS = { "GameTooltip", "ShoppingTooltip1", "ShoppingTooltip2", "ItemRefTooltip", "ItemRefShoppingTooltip1", "ItemRefShoppingTooltip2" }
local MAP_BUTTONS = { "FantasyGlassUILauncher", "FantasyGlassUIPlannerButton", "FantasyGlassUIGoldButton" }

-- Every piece drawn for 17.0's look now (or hidden: not following). Out of a fight only; returns how many pieces
-- show, or false in a fight.
function ns:ApplyArt17()
    if Fighting() then return false end
    local spec = ns.Art17Spec()
    local n = 0
    local function count(ok, yes) if ok and yes then n = n + 1 end end
    for btn, rec in pairs(ns.buttonLooks or {}) do
        if type(btn) == "table" and btn.CreateTexture then count(pcall(DressWell, btn, spec, rec)) end
    end
    local row = rawget(_G, "FantasyGlassUIDebuffs")
    if type(row) == "table" and type(row.buttons) == "table" then
        for _, b in ipairs(row.buttons) do count(pcall(DressAura, b, spec)) end
    end
    local buffs = rawget(_G, "FantasyGlassUIBuffs")                -- (17.0: icons that match; the buff row's too)
    if type(buffs) == "table" and type(buffs.buttons) == "table" then
        for _, b in ipairs(buffs.buttons) do icons[b] = icons[b] or "row"; pcall(DressAura, b, spec) end
    end
    for b, where in pairs(icons) do
        if where == "plate" then pcall(DressAura, b, spec) end
    end
    local was = ns.icons17Worn
    ns.icons17Worn = spec ~= nil
    if was and not spec then pcall(IconsBack) end
    if spec and not was then                                        -- (the rows' debuffs in their meaning colour at once)
        for _, key in ipairs({ "FantasyGlassUIBuffs", "FantasyGlassUIDebuffs" }) do
            local r = rawget(_G, key)
            if type(r) == "table" and type(r.Update) == "function" then pcall(r.Update) end
        end
    end
    for _, name in ipairs(TIPS) do                        -- (the tips 16.x's skin has painted: its tooltips are on)
        local tip = rawget(_G, name)
        if type(tip) == "table" and tip.CreateTexture and (made[tip] or rawget(tip, "suiPanel") == true) then count(pcall(DressTip, tip, spec)) end
    end
    count(pcall(DressZone, ns.minimapBox, spec))
    local wellSpec = spec and { rims = spec.rims, well = spec.well == "Clean" and "Clean" or "Family", path = spec.path } or nil   -- (the map's buttons: the ring only)
    for _, name in ipairs(MAP_BUTTONS) do
        local b = rawget(_G, name)
        if type(b) == "table" and b.CreateTexture then count(pcall(DressWell, b, wellSpec)) end
    end
    ns.art17Key = ns.Art17Key(spec)
    return n
end

-- Drawn again after Look17's pass (a design, the switch, the end of a fight), and whenever 17.0's art settings or
-- the set of buttons and debuffs change (checked every two seconds, out of a fight).
do
    local apply = ns.ApplyFollow17
    if type(apply) == "function" then
        function ns:ApplyFollow17(...)
            local r = apply(self, ...)
            if r then pcall(ns.ApplyArt17, ns) end
            return r
        end
    end
end
local function Count(t) local n = 0; for _ in pairs(t or {}) do n = n + 1 end; return n end
local function Painted()
    local n = 0
    for _, name in ipairs(TIPS) do local tip = rawget(_G, name); if type(tip) == "table" and rawget(tip, "suiPanel") == true then n = n + 1 end end
    return n
end
function ns.Art17Watch()
    if Fighting() or type(ns.db) ~= "table" then return false end
    local row = rawget(_G, "FantasyGlassUIDebuffs")
    local key = ns.Art17Key(ns.Art17Spec()) .. "|" .. Count(ns.buttonLooks) .. "|" ..
        ((type(row) == "table" and type(row.buttons) == "table") and #row.buttons or 0) .. "|" .. Painted()
    if key == ns.art17Seen then return false end
    ns.art17Seen = key
    pcall(ns.ApplyArt17, ns)
    return true
end
if CreateFrame and ns.Every then
    local watch = CreateFrame("Frame")
    watch:RegisterEvent("PLAYER_LOGIN")
    watch:SetScript("OnEvent", function()
        if ns.After then ns:After(3, function() ns:Every(2, "17.0 art", ns.Art17Watch) end) end
    end)
end
