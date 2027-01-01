local _, ns = ...
------------------------------------------------------------------------------------------
-- (17.0) Nameplates in 17.0's look, while following (the 17.0 build loaded and follow17 on), like the other 16.x
-- pieces (Look17.lua, Look17Art.lua). On 16.x's own bar on each plate (Nameplates.lua ns.PlateOwnBar):
--   the health bar: 17.0's health surface (its design family's bar, Media\bar_<family>, tinted by the bar's colour so
--     hostile, neutral, friendly and threat still read; flat on a Solid surface or a Clean look) on the design's backing;
--   the trim where 16.x draws its rim: a Menu\Rule along the top in the accent and the design's ornament under the bar
--     (no ornament on a Clean look or a Minimal finish);
--   a player's bar in 17.0's class colours (the game's own, RAID_CLASS_COLORS, not 16.x's custom ones or its theme
--     lean), and a group member's role in the design's role art, left of the level;
--   the target: the design's bar glow behind its bar, in the accent (16.x's own target rim is already in the accent);
--   the cast bar: 17.0's cast track (CastTracks\<design>), or the accent without rims.
-- Only our own bars, frames and textures: nothing of the game's plates is sized, moved, shown or hidden, in a fight
-- or out, and no health amount passes through here. A plate the game hands out is dressed when its unit is added
-- (Nameplates.lua calls ns.PlateDress17); a design change or the switch restyles every plate out of a fight. Not
-- following, or with 16.x's nameplates not running (another nameplate add-on in charge: ns:ConflictFor), nothing is
-- drawn, and what was drawn comes off, 16.x's own look put back as it was.
------------------------------------------------------------------------------------------
local type, pairs, pcall, tostring, table, setmetatable, rawget, next = type, pairs, pcall, tostring, table, setmetatable, rawget, next

local ROOT = "Interface\\AddOns\\FantasyGlassUI\\"
local MENU = ROOT .. "Menu\\"
local ROLES = { TANK = "tank", HEALER = "healer", DAMAGER = "damager" }
local FAMILIES = { Glass = true, Fantasy = true, Celestial = true }

local function Fighting() return InCombatLockdown and InCombatLockdown() and true or false end
local function Folder(design) return (design:lower():gsub(" ", "_")) end
local function Secret(v) return ns.IsSecret and ns:IsSecret(v) or false end

-- 17.0's look for nameplates now, or nil: not following, or 16.x's nameplates not running (stood aside for another
-- nameplate add-on, switched off, or never started). Worked out once per drawn frame at most (a crowd of plates
-- recolouring in a fight asks many times in the same moment).
local Work
local cacheAt, cached = nil, nil
function ns.Plate17Spec()
    local now = GetTime and GetTime()
    if now and now == cacheAt then return cached end
    cached, cacheAt = Work(), now
    return cached
end
Work = function()
    if not (type(ns.loaded) == "table" and ns.loaded.nameplates and type(ns.PlateEach17) == "function") then return nil end
    if ns.ConflictFor and ns:ConflictFor("nameplates") then return nil end
    local art = ns.Art17Spec and ns.Art17Spec()
    if type(art) ~= "table" then return nil end
    local F = ns.Remastered17 and ns.Remastered17()
    local v = type(F) == "table" and type(F.current) == "table" and F.current or {}
    local d = type(F) == "table" and type(F.style) == "table" and type(F.style.designs) == "table" and F.style.designs[art.design]
    if type(d) ~= "table" then return nil end
    local folder = Folder(art.design)
    local clean = v.contrast or v.plain or v.material == "Clean" or v.quality == "Static" or v.quality == "Performance"
    local family = FAMILIES[d[1]] and d[1] or "Glass"
    local spec = { design = art.design, accent = art.accent, bg = art.bg, light = art.light, rims = art.rims }
    spec.health = (clean or v.healthSurface == "Solid") and (ns.FLAT or "Interface\\Buttons\\WHITE8x8")
        or (ROOT .. "Media\\bar_" .. family:lower())
    spec.track = art.rims and (ROOT .. "CastTracks\\" .. folder) or nil
    spec.ornament = art.rims and ns.Ornament17Path and ns.Ornament17Path(art.design) or nil
    spec.roles = art.rims and (ROOT .. "Roles\\" .. folder .. "_") or nil
    spec.glow = art.path .. "bar_glow"
    return spec
end
function ns.Plate17Key(spec)
    if type(spec) ~= "table" then return "off" end
    local a, b = spec.accent, spec.bg
    return table.concat({ spec.design, spec.health, tostring(spec.track), tostring(spec.ornament), tostring(spec.roles), spec.glow,
                          tostring(a[1]), tostring(a[2]), tostring(a[3]), tostring(b[1]), tostring(b[2]), tostring(b[3]) }, "|")
end

-- 17.0's class colour for a player's plate (the game's own class colours, as 17.0's medallions use), or nil: not
-- following, not a player, or a class the game keeps hidden.
function ns.PlateClass17(unit)
    if type(unit) ~= "string" or Secret(unit) or not ns.Plate17Spec() then return nil end
    local okP, isPlayer = pcall(UnitIsPlayer, unit)
    if not okP or Secret(isPlayer) or isPlayer ~= true then return nil end
    local okC, _, class = pcall(UnitClass, unit)
    if not okC or type(class) ~= "string" or Secret(class) then return nil end
    local colours = rawget(_G, "RAID_CLASS_COLORS")
    local c = type(colours) == "table" and colours[class]
    if type(c) ~= "table" or type(c.r) ~= "number" or type(c.g) ~= "number" or type(c.b) ~= "number" then return nil end
    return c.r, c.g, c.b
end

local made = setmetatable({}, { __mode = "k" })       -- our bar -> its 17.0 pieces and what they covered
local casts = setmetatable({}, { __mode = "k" })      -- a cast bar -> the picture it had
local lit = setmetatable({}, { __mode = "k" })        -- our bar -> it is the target's
ns.plates17Made, ns.plates17Casts = made, casts

local function Tex(frame, layer, sub, file)
    local t = frame:CreateTexture(nil, layer, nil, sub)
    if file then t:SetTexture(file) end
    t.sui = true
    return t
end
local function OwnOf(uf)
    if type(uf) ~= "table" or (uf.IsForbidden and uf:IsForbidden()) then return nil end
    local hb = uf.healthBar or uf.healthbar or (type(uf.HealthBarsContainer) == "table" and uf.HealthBarsContainer.healthBar)
    local own = type(hb) == "table" and rawget(hb, "suiOwn")
    return type(own) == "table" and own.CreateTexture and own or nil
end

local function Glow(own, p, spec)
    local on = spec ~= nil and lit[own] == true
    if on then
        p.glow:SetTexture(spec.glow)
        p.glow:SetVertexColor(spec.accent[1], spec.accent[2], spec.accent[3], 0.6)
    end
    p.glow:SetShown(on)
end
-- The role in the design's role art, on a friendly player's plate only (never a secret answer tested).
local function Role(p, uf, unit, spec)
    local file
    if spec and spec.roles and type(unit) == "string" and not Secret(unit) and not (type(uf) == "table" and rawget(uf, "suiFoe") == true)
        and UnitGroupRolesAssigned then
        local ok, role = pcall(UnitGroupRolesAssigned, unit)
        if ok and type(role) == "string" and not Secret(role) and ROLES[role] then file = spec.roles .. ROLES[role] end
    end
    if file then p.role:SetTexture(file) end
    p.role:SetShown(file ~= nil)
end

-- Our bar on one plate: dressed in the design, or (spec nil) put back as 16.x had it.
local function DressBar(own, uf, unit, spec)
    local p = made[own]
    if not p then
        if not spec then return false end
        local fill = own.GetStatusBarTexture and own:GetStatusBarTexture()
        if type(fill) ~= "table" or not fill.SetTexture then return false end
        p = { fill = fill, file0 = fill.GetTexture and fill:GetTexture() or nil }
        if type(own.bg) == "table" and own.bg.GetVertexColor then p.bg0 = { own.bg:GetVertexColor() } end
        local trim = CreateFrame("Frame", nil, own)
        trim:SetAllPoints(own)
        trim:SetFrameLevel(((own.GetFrameLevel and own:GetFrameLevel()) or 1) + 3)
        p.trim = trim
        p.rule = Tex(trim, "OVERLAY", 6, MENU .. "Rule")
        p.rule:SetPoint("TOPLEFT", own, "TOPLEFT", 2, 0)
        p.rule:SetPoint("TOPRIGHT", own, "TOPRIGHT", -2, 0)
        p.rule:SetHeight(2)
        p.ornament = Tex(trim, "OVERLAY", 7)
        p.ornament:SetPoint("CENTER", own, "BOTTOM", 0, 0)
        p.ornament:SetSize(48, 6)
        p.role = Tex(trim, "OVERLAY", 7)
        p.role:SetSize(12, 12)
        p.role:SetPoint("RIGHT", own, "LEFT", -((ns.PlateLevelSlot and ns.PlateLevelSlot() or 16) + 2), 0)
        p.glow = Tex(own, "BACKGROUND", -8)
        p.glow:SetPoint("TOPLEFT", own, "TOPLEFT", -6, 6)
        p.glow:SetPoint("BOTTOMRIGHT", own, "BOTTOMRIGHT", 6, -6)
        if p.glow.SetBlendMode then p.glow:SetBlendMode("ADD") end
        made[own] = p
    end
    local on = spec ~= nil
    if on then
        p.fill:SetTexture(spec.health)
        if type(own.bg) == "table" and own.bg.SetVertexColor then
            local bg = spec.bg
            own.bg:SetVertexColor(bg[1] * 0.7 + 0.024, bg[2] * 0.7 + 0.036, bg[3] * 0.7 + 0.06, 0.9)
        end
        local a = spec.accent
        p.rule:SetVertexColor(a[1], a[2], a[3], 0.55)
        if spec.ornament then p.ornament:SetTexture(spec.ornament); p.ornament:SetVertexColor(1, 1, 1, 0.95) end
        p.ornament:SetShown(spec.ornament ~= nil)
        p.rule:Show()
        p.on = true
    elseif p.on then                                        -- 16.x's own look back, exactly as it was
        p.fill:SetTexture(p.file0 or ns.BAR or ns.FLAT)
        if p.bg0 and type(own.bg) == "table" then own.bg:SetVertexColor(p.bg0[1], p.bg0[2], p.bg0[3], p.bg0[4]) end
        p.on = nil
    end
    p.trim:SetShown(on)
    if uf ~= nil or not on then Role(p, uf, unit, spec) end
    Glow(own, p, spec)
    return on
end

-- The plate's cast bar: 17.0's cast track in its own colours (a channel a little lighter), or the accent without
-- rims; spec nil: its picture and 16.x's cast colour back.
local function DressCast(bar, spec, channel)
    if type(bar) ~= "table" then return false end
    local c = casts[bar]
    if not spec then
        if not (c and c.on) then return false end
        c.fill:SetTexture(c.file0 or ns.BAR or ns.FLAT)
        c.on = nil
        if ns.Paint then ns:Paint(bar, "SetStatusBarColor", rawget(bar, "channel") and "@castAccent2" or "@castAccent") end
        return false
    end
    if not c then
        local fill = bar.GetStatusBarTexture and bar:GetStatusBarTexture()
        if type(fill) ~= "table" or not fill.SetTexture then return false end
        c = { fill = fill, file0 = fill.GetTexture and fill:GetTexture() or nil }
        casts[bar] = c
    end
    if channel == nil then channel = rawget(bar, "channel") end
    if ns.Unpaint then ns:Unpaint(bar, "SetStatusBarColor") end
    c.fill:SetTexture(spec.track or c.file0 or ns.BAR or ns.FLAT)
    local tint = spec.track and (channel and spec.light or { 1, 1, 1 }) or (channel and spec.light or spec.accent)
    bar:SetStatusBarColor(tint[1], tint[2], tint[3])
    c.on = true
    return true
end

-- Called by Nameplates.lua: a unit was put on a plate (a new plate or one the game recycled).
function ns.PlateDress17(plate, uf, unit)
    local spec = ns.Plate17Spec()
    local own = OwnOf(uf)
    if own then pcall(DressBar, own, uf, unit, spec) end
    local x = type(ns.plateExtras17) == "table" and plate and ns.plateExtras17[plate]
    if type(x) == "table" and x.cast then pcall(DressCast, x.cast, spec) end
    return spec ~= nil
end
-- Called by Nameplates.lua as a cast starts: true when the colour is ours (16.x then paints none).
function ns.PlateCast17(bar, channel)
    local spec = ns.Plate17Spec()
    local ok, yes = pcall(DressCast, bar, spec, channel and true or false)
    return ok and yes or false
end
-- Called by Nameplates.lua (ns.PlateEdge) whenever a plate's target state is drawn.
function ns.PlateEdge17(own, selected)
    if type(own) ~= "table" then return end
    lit[own] = selected and true or nil
    local p = made[own]
    if p then pcall(Glow, own, p, p.on and ns.Plate17Spec() or nil) end
end

-- Every plate again (out of a fight): the design changed, or the switch. Returns how many bars wear 17.0's look.
function ns:ApplyPlates17()
    if Fighting() then return false end
    cacheAt = nil                                           -- (the look may have changed this very moment)
    local spec = ns.Plate17Spec()
    local seen, count = {}, 0
    if type(ns.PlateEach17) == "function" then
        pcall(ns.PlateEach17, function(plate, uf, unit)
            local own = OwnOf(uf)
            if own then seen[own] = true end
            ns.PlateDress17(plate, uf, unit)
            if ns.PlateColor17 then pcall(ns.PlateColor17, uf) end     -- (17.0's class colours on, or 16.x's back)
        end)
    end
    for own in pairs(made) do
        if not seen[own] then pcall(DressBar, own, nil, nil, spec) end
        if made[own].on then count = count + 1 end
    end
    for bar in pairs(casts) do pcall(DressCast, bar, spec) end
    ns.plates17Key = ns.Plate17Key(spec)
    return count
end
function ns.Plates17Watch()
    if Fighting() or type(ns.db) ~= "table" then return false end
    cacheAt = nil
    local key = ns.Plate17Key(ns.Plate17Spec())
    if key == ns.plates17Seen then return false end
    ns.plates17Seen = key
    pcall(ns.ApplyPlates17, ns)
    return true
end

-- Drawn again after Look17's pass (a design, the switch, the end of a fight), after a theme repaint (which paints
-- 16.x's backing back), when the group's roles change, and whenever 17.0's look changes (checked every two seconds).
do
    local apply = ns.ApplyFollow17
    if type(apply) == "function" then
        function ns:ApplyFollow17(...)
            local r = apply(self, ...)
            if r then pcall(ns.ApplyPlates17, ns) end
            return r
        end
    end
end
if ns.OnTheme then ns:OnTheme(function() if next(made) then pcall(ns.ApplyPlates17, ns) end end) end
if CreateFrame and ns.Every then
    local watch = CreateFrame("Frame")
    watch:RegisterEvent("PLAYER_LOGIN")
    watch:RegisterEvent("GROUP_ROSTER_UPDATE")
    watch:RegisterEvent("PLAYER_ROLES_ASSIGNED")
    watch:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_LOGIN" then
            if ns.After then ns:After(3, function() ns:Every(2, "17.0 nameplates", ns.Plates17Watch) end) end
        elseif next(made) and type(ns.PlateEach17) == "function" then
            local spec = ns.Plate17Spec()
            pcall(ns.PlateEach17, function(_, uf, unit)
                local own = OwnOf(uf)
                local p = own and made[own]
                if p then pcall(Role, p, uf, unit, spec and p.on and spec or nil) end
            end)
        end
    end)
end
