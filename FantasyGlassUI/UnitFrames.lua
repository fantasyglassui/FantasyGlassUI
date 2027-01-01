local _, ns = ...
-- "Offline" and "Dead" on a frame: the game's own word in its language, or ours.
function ns.OfflineWord() return (type(_G.PLAYER_OFFLINE) == "string" and _G.PLAYER_OFFLINE ~= "") and _G.PLAYER_OFFLINE or ns:Tr("Offline") end
function ns.DeadWord() return (type(_G.DEAD) == "string" and _G.DEAD ~= "") and _G.DEAD or ns:Tr("Dead") end

-- Fantasy Glass UI unit frames: player, target, target-of-target, focus, pet, party.
-- Written for the modern engine: frames are secure (click to target, right-click menu),
-- and health / power / cast values are handed straight to the bars, because the client
-- may hide ("secret") those numbers from addons during combat.

local frames = {}
local Secret = function(v) return ns:IsSecret(v) end
-- (14.5) A name or word from the game, or `fallback` when there is none. A hidden one is handed back as it is
-- (SetText takes it): "name or fallback" tests it, and testing a hidden value is an error in an encounter.
function ns.NameOr(v, fallback)
    if Secret(v) then return v end
    if v == nil then return fallback end
    return v
end

-- A debuff's frame color: the game's color for what can remove it (magic, curse, poison, disease),
-- red for the rest and whenever the game keeps the kind to itself.
-- (14.5) With color-blind safe colors on, the four kinds take colors that kind of color vision tells apart (the
-- game's green poison and brown disease look alike to many), and with no color at all, four steps of brightness.
ns.DISPEL_VISION = {
    redgreen   = { Magic = { 0.34, 0.71, 0.91 }, Curse = { 0.80, 0.47, 0.65 }, Poison = { 0.94, 0.89, 0.26 }, Disease = { 0.84, 0.37, 0.00 } },
    blueyellow = { Magic = { 0.10, 0.75, 0.75 }, Curse = { 0.90, 0.20, 0.25 }, Poison = { 1.00, 0.70, 0.80 }, Disease = { 0.70, 0.70, 0.70 } },
    none       = { Magic = { 1.00, 1.00, 1.00 }, Curse = { 0.72, 0.72, 0.72 }, Poison = { 0.48, 0.48, 0.48 }, Disease = { 0.30, 0.30, 0.30 } },
}
function ns.DispelVisionColor(kind, vision)
    local set = type(vision) == "string" and ns.DISPEL_VISION[vision]
    if not set or Secret(kind) or type(kind) ~= "string" then return nil end
    local c = set[kind]
    if c then return c[1], c[2], c[3] end
    return nil
end
function ns:DebuffColor(kind)
    local vision = ns.ColorVision and ns:ColorVision()
    if vision then
        local r, g, b = ns.DispelVisionColor(kind, vision)
        if r then return r, g, b, 1 end
        r, g, b = ns:Signal("bad")
        return r, g, b, 1
    end
    local okT, info = pcall(AuraUtil.GetDebuffDisplayInfoTable)
    local d = (not Secret(kind)) and type(kind) == "string" and okT and type(info) == "table" and info[kind]
    local c = type(d) == "table" and d.color
    if kind ~= "None" and type(c) == "table" and type(c.r) == "number" then return c.r, c.g, c.b, 1 end
    return 0.85, 0.18, 0.18, 1
end

------------------------------------------------------------------------------------------
-- Small helpers
------------------------------------------------------------------------------------------
local function SetPct(fs, unit)
    local hp, max = UnitHealth(unit), UnitHealthMax(unit)
    if not Secret(hp) and not Secret(max) then
        if hp and max and max > 0 then fs:SetText(floor(hp / max * 100) .. "%") else fs:SetText("") end
        return
    end
    if UnitHealthPercent and CurveConstants and CurveConstants.ScaleTo100 then
        if pcall(function() fs:SetFormattedText("%.0f%%", UnitHealthPercent(unit, true, CurveConstants.ScaleTo100)) end) then return end
    end
    fs:SetText("")
end

-- 950 -> "950", 12400 -> "12.4k", 1250000 -> "1.25m"
local function Short(n)
    if n >= 1000000 then return format("%.2fm", n / 1000000) end
    if n >= 10000 then return format("%.1fk", n / 1000) end
    return format("%d", n)
end
ns.ShortNumber = Short

-- The health text on a frame: a percentage (as it has always been) or the amount itself, by the
-- "Health as numbers" option. In combat this client hides the amount from add-ons, but the game will
-- still write a hidden number into a label when asked the right way; each way is tried in turn, and
-- if none is allowed the percentage is shown, so the label is never left empty.
local function SetHealthText(fs, unit)
    if not ns.db.healthNumbers then return SetPct(fs, unit) end
    local hp = UnitHealth(unit)
    if not Secret(hp) then
        if type(hp) == "number" then fs:SetText(Short(hp)) else fs:SetText("") end
        return "number"
    end
    if AbbreviateNumbers and pcall(function() fs:SetText(AbbreviateNumbers(hp)) end) then return "hidden, shortened by the game" end
    if pcall(function() fs:SetFormattedText("%d", hp) end) then return "hidden, written in full" end
    SetPct(fs, unit)
    return "percentage instead (the game would not write the hidden amount)"
end

local function UnitColor(unit)
    local r, g, b = ns:ClassColor(unit)
    if r then return r, g, b end
    local ok, rr, gg, bb = pcall(function()
        if UnitIsTapDenied and ns.Yes(UnitIsTapDenied(unit)) then return 0.55, 0.55, 0.55 end
        local reaction = UnitReaction(unit, "player")
        if Secret(reaction) or reaction == nil then return 0.35, 0.75, 0.35 end
        if reaction >= 5 then return 0.30, 0.80, 0.35 end
        if reaction == 4 then return 0.95, 0.80, 0.25 end
        return 0.90, 0.30, 0.25
    end)
    if ok and rr then return rr, gg, bb end
    return 0.35, 0.75, 0.35
end

local function NewBar(parent)
    return ns:NewStatusBar(parent, nil, nil, 1)
end

local function Text(parent, size, justify)
    return ns:NewText(parent, size, justify)
end

------------------------------------------------------------------------------------------
-- Starcut (11.12): the frame style that leaves the plain box behind. Bars are cut to points at both
-- ends and glow in their own color, with no panel around them; the portrait is a diamond with a
-- soft halo, and on the player and target small stars sit on its points, a fine line runs from it
-- past the end of the bars to a star, and the name sits above the bars. The raid mark takes the
-- diamond's top point, the leader's crown its bottom point, and combat or resting its outer point.
--
-- Only the look changes: the same bars, texts and updates are used, so hidden combat values work
-- exactly as before. Every shape is a mask on the game's own textures. "Classic" (ns.db.ufStyle) is
-- the box the frames had before; the two can be swapped at any time out of a fight.
------------------------------------------------------------------------------------------
local SC = ns.MEDIA .. "starcut\\"
-- (the bar shape itself is shared with the other bars of the add-on: Skin.lua)
local ScMask, ScMasked, ScBar, ScGlowFit, ScTint = ns.StarcutMask, ns.StarcutMasked, ns.StarcutBar, ns.StarcutGlowFit, ns.StarcutTint

local function ScTex(host, layer, sub, file, role, alpha)
    local t = host:CreateTexture(nil, layer, nil, sub)
    t:SetTexture(file)
    if role then ns:Paint(t, "SetVertexColor", role, alpha or 1) end
    return t
end

-- The diamond portrait and, on the player and target, its stars, the line and the end star.
local function ScParts(f)
    if f.scParts then return f.scParts end
    local s = {}
    local p = f.portrait
    if p then
        s.halo = ScTex(p, "BACKGROUND", -8, SC .. "halo", "@accent", 0.30)
        s.fill = ScTex(p, "BACKGROUND", -4, SC .. "diamond", "bg", 0.95)     -- (14.0: above the collar and the constellation)
        -- (14.0) the ring in the theme's Starcut color; inside it an inner shadow and the family's highlight
        -- (frost on Glass, a metal bevel on Fantasy, starlight on Celestial); outside it a second ring, for an elite
        s.ring = ScTex(p, "OVERLAY", 5, SC .. "ring", "@scRing", 1)
        s.shade = ScTex(p, "OVERLAY", 3, SC .. "ring_shade", "@scShade", 1)
        s.shine = ScTex(p, "OVERLAY", 4, nil, "@scShine", 1)
        s.ring2 = ScTex(p, "OVERLAY", 5, SC .. "ring", "@scRing", 1)
        s.ring2:Hide()
        s.ring:SetAllPoints(p)
        s.shade:SetAllPoints(p)
        s.shine:SetAllPoints(p)
        s.fill:SetAllPoints(p)
        s.mask = ScMask(p, "diamond", p, -2)
    end
    if f.opt.stars then
        s.line = ScTex(f, "BACKGROUND", -8, ns.FLAT, "@border", 0.55)
        s.line:SetHeight(1)
        -- (14.0) the gems: the theme's own shape (ns.GemArt), swapped by Skin.lua when the theme changes
        s.endStar = ScTex(f, "ARTWORK", 0, nil, "@accent", 1)
        s.endStar:SetSize(16, 16)
        local layer = f.textLayer
        s.top = ScTex(layer, "OVERLAY", 1, nil, "@scRing", 1)
        s.bottom = ScTex(layer, "OVERLAY", 1, nil, "@scRing", 1)
        s.outer = ScTex(layer, "OVERLAY", 1, nil, "@scRing", 1)
        for _, t in ipairs({ s.endStar, s.top, s.bottom, s.outer }) do ns.SetGem(t, true) end
        for _, t in ipairs({ s.top, s.bottom, s.outer }) do t:SetSize(13, 13) end
        if f.opt.status then                                  -- combat swords or resting, on the outer point
            s.state = layer:CreateTexture(nil, "OVERLAY", nil, 2)
            s.state:SetTexture("Interface\\CharacterFrame\\UI-StateIcon")
            s.state:SetSize(20, 20)
            s.state:Hide()
        end
    end
    f.scParts = s
    return s
end
local function ScShow(s, on)
    for _, k in ipairs({ "halo", "fill", "ring", "shade", "shine", "line", "endStar", "top", "bottom", "outer" }) do
        if s[k] then s[k]:SetShown(on) end
    end
    if s.state and not on then s.state:Hide() end
    if s.ring2 and not on then s.ring2:Hide() end             -- (shown by ScMark, for an elite)
    if not on then                                            -- (shown by ScDress, by the theme)
        for _, k in ipairs({ "collar", "collarLine", "runesCut", "runes", "const",
                             "shadow", "crown", "threat", "plate", "plateRim", "lvl", "pvpBack", "pvpRing", "pvp" }) do   -- (14.0: and what ScExtras shows)
            if s[k] then s[k]:Hide() end
        end
        if s.grey then s.grey:SetAlpha(0); s.greyOn = nil end  -- (14.0: the grey of a dead unit, and the loops)
        for _, L in pairs(s.lights or {}) do
            if L.looping and L.group and L.group.Stop then pcall(L.group.Stop, L.group); L.tex:SetAlpha(0) end
        end
    end
end

-- (14.0, ideas 116 and 118) What the diamond wears round it by its theme: on a Fantasy theme of runes, stone or
-- metal a collar with small marks engraved in it (the marks in the ring's color, their shadow up and to the
-- left, as light from the top left cuts them), and on a Celestial theme its own constellation round its outer
-- side. Pieces are made the first time they are needed (`make`: not while fighting) and only shown, hidden and
-- sized after that; all of them are textures of our own. A small diamond (a party frame's) wears neither.
local function ScDress(f, make)
    local s, p = f.scParts, f.portrait
    local S = p and p.scSize
    if not (s and s.ring and S) then return end
    local art = ns.STARCUT_ART
    local shown = ns.StarcutFrames(f) and p:IsShown() and S >= art.min
    -- Small-group readability: the restrained collections omit nonessential portrait collars.
    local quiet = ns.StarcutKind(f) == "party" and ns.StarcutQuietGroup and ns.StarcutQuietGroup("party")
    local restrained = ns.SignatureQuiet and ns.SignatureQuiet("portraits")
    local runes = shown and not quiet and (not restrained or ns.db.starcutOrnaments) and ns.StarcutRunes() or false
    if runes and make and not s.collar then
        s.collar = ScTex(p, "BACKGROUND", -7, SC .. "collar", "bg", 0.96)
        s.collarLine = ScTex(p, "BACKGROUND", -6, SC .. "collar_line", "@scRing", 0.8)
        s.runesCut = ScTex(p, "BACKGROUND", -6, SC .. "collar_runes", nil)
        s.runesCut:SetVertexColor(0, 0, 0, 0.75)
        s.runes = ScTex(p, "BACKGROUND", -5, SC .. "collar_runes", "@scRing", 0.85)
    end
    if s.collar then
        local size = S * art.collar
        for _, k in ipairs({ "collar", "collarLine", "runesCut", "runes" }) do
            local t = s[k]
            t:ClearAllPoints()
            t:SetPoint("CENTER", p, "CENTER", k == "runesCut" and -1 or 0, k == "runesCut" and 1 or 0)
            t:SetSize(size, size)
            t:SetShown(runes)
        end
    end
    f.scCollar = (runes and s.collar) and true or false
    local second = f.scCollar and (S * art.collar + 2) or (S + 10)       -- (an elite's second ring goes round the collar)
    s.ring2:SetSize(second, second)
    local cell = shown and not quiet and not restrained and ns.StarcutConstellation() or nil
    if cell and make and not s.const then
        s.const = ScTex(p, "BACKGROUND", -6, SC .. "const_ring", "@scRing", 1)
    end
    if s.const then
        if cell then
            s.const:SetTexCoord(ns.StarcutConstellationCoords(cell, p.scMirror))
            s.const:ClearAllPoints()
            s.const:SetPoint("CENTER", p, "CENTER", 0, 0)
            s.const:SetSize(S * art.const, S * art.const)
        end
        s.const:SetShown(cell ~= nil)
    end
    f.scConst = (cell and s.const) and cell or nil
end
ns.ufStarcutDress = ScDress

-- (14.0, ideas 117, 121, 123, 126 and 135) The diamond's short animations (which, and when: ns.StarcutAnimFor
-- in Skin.lua). Each is the game's own animation on a texture of our own, made the first time it plays and
-- kept; the textures sit on the frame's text layer, above the 3D portrait, and rest at no strength at all.
local function ScGroup(tex, build)       -- an animation group on `tex`, or nil where the game has none
    if not (tex and tex.CreateAnimationGroup) then return nil end
    local ok, g = pcall(tex.CreateAnimationGroup, tex)
    if not ok or not g then return nil end
    if not pcall(build, g) then return nil end
    return g
end
local function ScLightTex(f, file, sub)
    local t = f.textLayer:CreateTexture(nil, "OVERLAY", nil, sub or 3)
    t:SetTexture(SC .. file)
    if t.SetBlendMode then t:SetBlendMode("ADD") end
    t:SetAlpha(0)
    return t
end
local function ScReplay(g)
    if not (g and g.Play) then return false end
    if g.Stop then pcall(g.Stop, g) end
    return (pcall(g.Play, g))
end
-- a light slid across the diamond from the upper left to the lower right, cut by a mask that stays in place:
-- the whole diamond's (Glass's band) or the rim's (Fantasy's gleam)
local function ScSweep(f, kind)
    local s, p = f.scParts, f.portrait
    local S, A = p.scSize, ns.STARCUT_ANIM[kind]
    s.lights = s.lights or {}
    local L = s.lights[kind]
    if not L then
        L = { tex = ScLightTex(f, kind) }
        L.mask = ScMask(f.textLayer, kind == "sweep" and "diamond" or "rim_mask", p, kind == "sweep" and -2 or 0)
        ScMasked(L.tex, L.mask, true)
        L.group = ScGroup(L.tex, function(g)
            L.fadeIn = g:CreateAnimation("Alpha"); L.fadeIn:SetFromAlpha(0); L.fadeIn:SetToAlpha(1); L.fadeIn:SetDuration(A.fadeIn)
            L.move = g:CreateAnimation("Translation"); L.move:SetDuration(A.time)
            if L.move.SetSmoothing then L.move:SetSmoothing("IN_OUT") end
            L.fadeOut = g:CreateAnimation("Alpha"); L.fadeOut:SetFromAlpha(1); L.fadeOut:SetToAlpha(0); L.fadeOut:SetDuration(A.fadeOut)
            if L.fadeOut.SetStartDelay then L.fadeOut:SetStartDelay(A.time - A.fadeOut) end
        end)
        s.lights[kind] = L
    end
    if not (L.group and L.move and L.mask) then return false end     -- (no mask: the light would spill out of the diamond)
    local k = A.reach * S
    L.tex:ClearAllPoints()
    L.tex:SetPoint("CENTER", p, "CENTER", -k, k)
    L.tex:SetSize(S, S)
    local c = ns.StarcutLive().shine
    L.tex:SetVertexColor(c[1], c[2], c[3], A.alpha)
    if not pcall(L.move.SetOffset, L.move, 2 * k, -2 * k) then return false end
    pcall(function()                                         -- (14.0: at the chosen speed)
        local T = ns.StarcutTime
        L.fadeIn:SetDuration(T(A.fadeIn)); L.move:SetDuration(T(A.time)); L.fadeOut:SetDuration(T(A.fadeOut))
        if L.fadeOut.SetStartDelay then L.fadeOut:SetStartDelay(T(A.time - A.fadeOut)) end
    end)
    return ScReplay(L.group)
end
-- the gems on the diamond's points sparkle one after another (Celestial's twinkle, and a new level)
local function ScSparkle(f, kind)
    local s, p = f.scParts, f.portrait
    if not s.top then return false end
    local S, A = p.scSize, ns.STARCUT_ANIM[kind]
    if not s.sparks then
        s.sparks = {}
        for i, gem in ipairs({ s.top, s.bottom, s.outer }) do
            local sp = { tex = ScLightTex(f, "sparkle", 4) }
            sp.tex:SetPoint("CENTER", gem, "CENTER", 0, 0)
            sp.group = ScGroup(sp.tex, function(g)
                sp.rise = g:CreateAnimation("Alpha"); sp.rise:SetFromAlpha(0); sp.rise:SetToAlpha(1); sp.rise:SetOrder(1)
                sp.grow = g:CreateAnimation("Scale"); sp.grow:SetOrder(1)
                if sp.grow.SetScaleFrom then sp.grow:SetScaleFrom(0.35, 0.35); sp.grow:SetScaleTo(1, 1) end
                sp.fall = g:CreateAnimation("Alpha"); sp.fall:SetFromAlpha(1); sp.fall:SetToAlpha(0); sp.fall:SetOrder(2)
                sp.turn = g:CreateAnimation("Rotation"); sp.turn:SetOrder(2)
                sp.shrink = g:CreateAnimation("Scale"); sp.shrink:SetOrder(2)
                if sp.shrink.SetScaleFrom then sp.shrink:SetScaleFrom(1, 1); sp.shrink:SetScaleTo(0.7, 0.7) end
            end)
            s.sparks[i] = sp
        end
    end
    local size = math.max(10, math.min(kind == "levelup" and 22 or 18, S * A.size))   -- (15.6: no bigger than a little over a gem)
    local c = ns.StarcutLive().shine
    local played = false
    for i, sp in ipairs(s.sparks) do
        if sp.group and sp.shrink then
            sp.tex:SetSize(size, size)
            sp.tex:SetVertexColor(c[1], c[2], c[3], 1)
            local ok = pcall(function()
                local T = ns.StarcutTime                     -- (14.0: at the chosen speed)
                local wait = T((i - 1) * A.step)             -- (each a little after the one before)
                sp.rise:SetDuration(T(A.rise)); sp.grow:SetDuration(T(A.rise))
                if sp.rise.SetStartDelay then sp.rise:SetStartDelay(wait); sp.grow:SetStartDelay(wait) end
                sp.fall:SetDuration(T(A.fall)); sp.turn:SetDuration(T(A.fall)); sp.shrink:SetDuration(T(A.fall))
                sp.turn:SetDegrees(-A.turn)
            end)
            if ok and ScReplay(sp.group) then played = true end
        end
    end
    return played
end
-- the ring's echo (into a fight) and the flash of the whole diamond (a ready check); (14.0) and the ring spinning
-- in, a big hit's flash, the echo coming back as a fight ends, a warm glow on coming back to life, and the two
-- that go on over and over: the halo breathing while resting and the ring's heartbeat at low health. Each
-- length of time is kept as it is in ns.STARCUT_ANIM and set again at every play, at the chosen speed.
local function Fade(g, from, to, order, L, time, delay)
    local a = g:CreateAnimation("Alpha"); a:SetFromAlpha(from); a:SetToAlpha(to); a:SetOrder(order or 1)
    L.timed[#L.timed + 1] = { a, time, delay }
    return a
end
local function Grow(g, from, to, order, L, time, smooth)
    local a = g:CreateAnimation("Scale"); a:SetOrder(order or 1)
    if a.SetScaleFrom then a:SetScaleFrom(from, from); a:SetScaleTo(to, to) end
    if smooth and a.SetSmoothing then a:SetSmoothing(smooth) end
    L.timed[#L.timed + 1] = { a, time }
    return a
end
local SC_PULSE = {
    combat = { file = "ring", build = function(g, A, L)
        Fade(g, A.alpha, 0, 1, L, A.time); Grow(g, 1, A.scale, 1, L, A.time, "OUT") end },
    ready = { file = "diamond", tint = "accent", build = function(g, A, L)
        Fade(g, 0, A.alpha, 1, L, A.rise); Fade(g, A.alpha, 0, 2, L, A.fall) end },
    spin = { file = "ring", build = function(g, A, L)
        Fade(g, A.alpha, 0, 1, L, A.time); Grow(g, A.scale, 1, 1, L, A.time, "OUT")
        local turn = g:CreateAnimation("Rotation"); turn:SetDegrees(-A.turn); if turn.SetSmoothing then turn:SetSmoothing("OUT") end
        L.timed[#L.timed + 1] = { turn, A.time } end },
    hit = { file = "ring", tint = "bad", build = function(g, A, L)
        Fade(g, 0, A.alpha, 1, L, A.rise); Fade(g, A.alpha, 0, 2, L, A.fall) end },
    leave = { file = "ring", build = function(g, A, L)
        Fade(g, 0, A.alpha, 1, L, A.time * 0.45); Grow(g, A.scale, 1, 1, L, A.time * 0.45, "IN")
        Fade(g, A.alpha, 0, 2, L, A.time * 0.55) end },
    rez = { file = "halo", tint = "warm", sub = 1, build = function(g, A, L)
        Fade(g, 0, A.alpha, 1, L, A.rise); Grow(g, 1, A.scale, 1, L, A.rise, "OUT")
        Fade(g, A.alpha, 0, 2, L, A.fall) end },
    rest = { file = "halo", tint = "accent", sub = 1, loop = "BOUNCE", build = function(g, A, L)
        Fade(g, A.low, A.high, 1, L, A.time / 2) end },
    heartbeat = { file = "ring", tint = "bad", loop = "REPEAT", build = function(g, A, L)
        Fade(g, 0, A.alpha, 1, L, A.beat); Fade(g, A.alpha, 0.15, 2, L, A.beat)
        Fade(g, 0.15, A.alpha, 3, L, A.beat, A.gap - A.beat); Fade(g, A.alpha, 0, 4, L, A.beat)
        Fade(g, 0, 0, 5, L, A.rest) end },
}
local SC_WARM = { 1.00, 0.86, 0.55 }
local function ScPulse(f, kind)
    local s, p = f.scParts, f.portrait
    local A, P = ns.STARCUT_ANIM[kind], SC_PULSE[kind]
    if not (A and P) then return false end
    s.lights = s.lights or {}
    local L = s.lights[kind]
    if not L then
        L = { tex = ScLightTex(f, P.file, P.sub or 2), timed = {} }
        if P.file == "halo" then
            L.tex:SetPoint("CENTER", p, "CENTER", 0, 0)
        else
            L.tex:SetAllPoints(p)
        end
        L.group = ScGroup(L.tex, function(g)
            P.build(g, A, L)
            if P.loop then
                g:SetLooping(P.loop)
                -- (a loop stops by itself once motion is turned off, as it comes round)
                g:SetScript("OnLoop", function(self) if not ns.StarcutMotion() then self:Stop(); L.tex:SetAlpha(0) end end)
            end
        end)
        s.lights[kind] = L
    end
    if not L.group then return false end
    if P.file == "halo" then L.tex:SetSize(p.scSize * 1.35, p.scSize * 1.35) end
    local r, g, b
    if P.tint == "accent" then local a = ns.theme.accent; r, g, b = a[1], a[2], a[3]
    elseif P.tint == "bad" then r, g, b = ns:Signal("bad")
    elseif P.tint == "warm" then r, g, b = SC_WARM[1], SC_WARM[2], SC_WARM[3]
    else r, g, b = ns.StarcutTone("theme") end
    L.tex:SetVertexColor(r, g, b, 1)
    local ok = pcall(function()
        for _, t in ipairs(L.timed) do
            t[1]:SetDuration(ns.StarcutTime(t[2]))
            if t[3] and t[1].SetStartDelay then t[1]:SetStartDelay(ns.StarcutTime(t[3])) end
        end
    end)
    if not ok then return false end
    L.looping = P.loop and true or nil
    return ScReplay(L.group)
end
-- (14.0) a loop that is playing (resting, low health) is stopped, and its texture rests unseen again
local function ScStop(f, kind)
    local L = f.scParts and f.scParts.lights and f.scParts.lights[kind]
    if not (L and L.group) then return false end
    if L.group.Stop then pcall(L.group.Stop, L.group) end
    L.tex:SetAlpha(0)
    return true
end
local SC_PLAY = { sweep = ScSweep, gleam = ScSweep, twinkle = ScSparkle, levelup = ScSparkle }
for kind in pairs(SC_PULSE) do SC_PLAY[kind] = ScPulse end
-- Plays what belongs to `what` ("target", "levelup", "combat", "ready"; (14.0) "appear", "hit", "rest",
-- "leave", "low", "rez") on one frame's diamond; the kind played, or nil when there is nothing to play it on,
-- motion is off, it comes too soon, or the budget is spent.
local function ScPlay(f, what)
    local s, p = f.scParts, f.portrait
    if not (s and s.ring and p and p.scSize and f.textLayer) or f.showcase == true then return nil end
    if not (f:IsShown() and p:IsShown()) then return nil end
    local kind = ns.StarcutAnimFor(what, GetTime())
    local play = kind and SC_PLAY[kind]
    if not play then return nil end
    local ok, done = pcall(play, f, kind)
    f.scPlayed = (ok and done) and kind or nil
    if f.scPlayed then f.scPlayedAt = GetTime() end
    return f.scPlayed
end
ns.ufStarcutPlay = ScPlay
ns.ufStarcutStop = ScStop

-- (14.0, ideas 124, 125, 130, 133 and 134) What the diamond does as its unit's health and state change: it
-- greys while its unit is dead (shown with motion off too; it fades in with motion on), a warm glow rises as
-- the unit comes back, and on your own diamond the ring flashes on a big hit and beats like a heart while
-- your health is low. While you rest in an inn or a city, your halo breathes. ns.StarcutVitals (Skin.lua)
-- reads the health; a unit that changes (a new target) starts afresh, with nothing played.
local function ScGrey(f, dead)
    local s, p = f.scParts, f.portrait
    if not (s and s.ring and p and f.textLayer) then return end
    dead = dead and ns.StarcutFrames(f) and true or false
    if dead and not s.grey then
        s.grey = f.textLayer:CreateTexture(nil, "OVERLAY", nil, 0)
        s.grey:SetTexture(SC .. "diamond")
        s.grey:SetAllPoints(p)
        s.grey:SetVertexColor(0.16, 0.16, 0.18, 1)
        s.grey:SetAlpha(0)
        s.greyIn = ScGroup(s.grey, function(g)
            s.greyFade = g:CreateAnimation("Alpha"); s.greyFade:SetFromAlpha(0); s.greyFade:SetToAlpha(1)
        end)
    end
    if not s.grey then return end
    local A = ns.STARCUT_ANIM.dead
    if dead and not s.greyOn then
        s.grey:SetAlpha(A.alpha)
        if s.greyIn and s.greyFade and ns.StarcutAnimFor("dead", GetTime()) then
            pcall(s.greyFade.SetToAlpha, s.greyFade, 1); pcall(s.greyFade.SetDuration, s.greyFade, ns.StarcutTime(A.time))
            ScReplay(s.greyIn)
        end
    elseif not dead and s.greyOn then
        if s.greyIn and s.greyIn.Stop then pcall(s.greyIn.Stop, s.greyIn) end
        s.grey:SetAlpha(0)
    end
    s.greyOn = dead or nil
end
local function ScVitalsKey(u)
    if u == "player" then return "player" end
    local ok, g = pcall(UnitGUID, u)
    if ok and type(g) == "string" and not ns:IsSecret(g) then return g end
    return nil
end
local function ScVitals(f)
    local s, u = f.scParts, f.unit
    if not (s and s.ring and u) or f.showcase == true then return end
    local key = ScVitalsKey(u)
    local last = (key and f.scVitalsKey == key) and f.scVitals or nil
    local okC, cur = pcall(UnitHealth, u)
    local okM, max = pcall(UnitHealthMax, u)
    local okD, dead = pcall(UnitIsDeadOrGhost, u)
    local now, what, turned = ns.StarcutVitals(last, okC and cur or nil, okM and max or nil, okD and ns.Yes(dead))
    f.scVitals, f.scVitalsKey = now, key
    ScGrey(f, now.dead)
    if what == "rez" then ScPlay(f, "rez")
    elseif what == "hit" and u == "player" then ScPlay(f, "hit") end
    if u == "player" then
        if turned == "low" then ScPlay(f, "low") elseif turned == "safe" then ScStop(f, "heartbeat") end
    end
end
ns.ufStarcutVitals, ns.ufStarcutGrey = ScVitals, ScGrey
-- (your halo breathing while you rest, and only then: not in a fight, not with motion off)
local function ScRest(f)
    if not (f and f.scParts and f.scParts.ring) then return end
    local ok, resting = pcall(IsResting)
    local want = ok and ns.Yes(resting) and not InCombatLockdown()
    local L = f.scParts.lights and f.scParts.lights.rest
    local playing = L and L.group and L.group.IsPlaying and L.group:IsPlaying()
    if want and not playing then ScPlay(f, "rest")
    elseif not want and L then ScStop(f, "rest") end
end
ns.ufStarcutRest = ScRest

-- (14.0) What the diamond says about its unit. An elite wears a second ring outside the first; a rare's
-- ring is silver, a rare elite's silver with a gold one outside, a boss's both gold; and the halo of whoever
-- is your target glows brighter. Only textures of our own are touched, so this is the same in a fight; a
-- hidden answer from the game counts as "an ordinary unit" and "not my target".
local function ScRingPaint(tex, tone)
    if tone == "theme" then ns:Paint(tex, "SetVertexColor", "@scRing", 1) return end
    ns:Unpaint(tex, "SetVertexColor")
    local r, g, b = ns.StarcutTone(tone)
    tex:SetVertexColor(r, g, b, 1)
end
local SC_KINDS = { "elite", "rare", "rareelite", "worldboss" }
local function ScMark(f)
    local s, p = f.scParts, f.portrait
    if not (s and s.ring and p and p.scSize and ns.StarcutFrames(f)) then return end
    local u = f.unit
    local class = UnitClassification and UnitClassification(u)
    local kind
    for _, k in ipairs(SC_KINDS) do if ns.Is(class, k) then kind = k end end
    local ring, second = ns.StarcutRingLook(kind)
    ScRingPaint(s.ring, ring)
    if second then ScRingPaint(s.ring2, second) end
    s.ring2:SetShown(second and p:IsShown() and true or false)
    local mine = ns.Yes(UnitExists(u)) and ns.Yes(UnitIsUnit(u, "target"))
    ns:Paint(s.halo, "SetVertexColor", "@accent", ns.StarcutHalo(mine))
    f.scMarked = (kind or "plain") .. (mine and "+target" or "")
end
-- (how bright the halo is: your target's, and everyone else's)
function ns.StarcutHalo(isTarget) return isTarget and 0.62 or 0.30 end
ns.ufStarcutMark = ScMark

-- (14.0, Starcut ideas 25, 28, 31, 39, 40 and 150) More on the diamond, all from one sheet (diamond_more.tga,
-- tools/starcut_diamond_more.py): a soft shadow under it, down and to the right; a boss's crown on its top point;
-- the level on a small plate on its lower outer edge and crossed swords on its upper outer edge for a unit
-- flagged for PvP (both with "Level and PvP badges on the diamonds", starcutBadges); a light round its edge in
-- the warning color while the unit has aggro (starcutThreatRing); and a head and shoulders in the theme for a
-- unit the game has no picture of. Hidden values from the game show nothing.
ns.STARCUT_MORE = { crown = 1, shadow = 2, plate = 3, rim = 4, swords = 5, bust = 6, glow = 7 }
function ns.StarcutMoreCoords(name, band)                   -- a cell's part of the sheet (band: its middle rows, the plate's)
    local i = ns.STARCUT_MORE[name]
    if not i then return nil end
    local col, row = (i - 1) % 4, math.floor((i - 1) / 4)
    local t, b = row / 2, (row + 1) / 2
    if band then t, b = t + 0.125, t + 0.375 end
    return col / 4, (col + 1) / 4, t, b
end
function ns.StarcutWearsCrown(kind, bossMob) return kind == "worldboss" or bossMob == true end
-- the danger a threat status says: "bad" holding aggro, "warn" about to, nil for none or a hidden one
function ns.StarcutThreatTone(status)
    if type(status) ~= "number" or ns:IsSecret(status) then return nil end
    if status >= 3 then return "bad" elseif status == 2 then return "warn" end
    return nil
end
-- (idea 27) the same unit going from out of a fight into one: its ring echoes
function ns.StarcutCombatTurn(lastKey, lastFight, key, fight)
    return key ~= nil and key == lastKey and lastFight == false and fight == true
end
-- the level as the badge shows it ("60", "60+" for an elite, "??" when the game won't say)
function ns.StarcutLevelText(lvl, class)
    if type(lvl) ~= "number" or ns:IsSecret(lvl) then return nil end
    if lvl <= 0 then return "??" end
    local elite = ns.Is(class, "elite") or ns.Is(class, "rareelite") or ns.Is(class, "worldboss")
    return lvl .. (elite and "+" or "")
end
local SC_MORE = SC .. "diamond_more"
local PVP_TONE = { Alliance = { 0.35, 0.60, 1.00 }, Horde = { 1.00, 0.32, 0.25 } }
local function ScMoreTex(host, layer, sub, name, band)
    local t = host:CreateTexture(nil, layer, nil, sub)
    t:SetTexture(SC_MORE)
    t:SetTexCoord(ns.StarcutMoreCoords(name, band))
    t:Hide()
    return t
end
-- made once, at layout; placed for a diamond S across (`mirror`: on the right of its bars)
local function ScMorePlace(f, S, mirror)
    local s, p = f.scParts, f.portrait
    if not s.crown then
        s.shadow = ScMoreTex(f, "BACKGROUND", -7, "shadow")
        s.crown = ScMoreTex(f.textLayer, "OVERLAY", 2, "crown")
        s.threat = ScMoreTex(p, "BACKGROUND", -5, "glow")
        if s.threat.SetBlendMode then s.threat:SetBlendMode("ADD") end
        s.plate = ScMoreTex(f.textLayer, "OVERLAY", 2, "plate", true)
        s.plateRim = ScMoreTex(f.textLayer, "OVERLAY", 3, "rim", true)
        s.lvl = Text(f.textLayer, 9, "CENTER")
        s.lvl:Hide()
        s.pvpBack = ScTex(f.textLayer, "OVERLAY", 2, SC .. "diamond", "bg", 0.95)
        s.pvpRing = ScTex(f.textLayer, "OVERLAY", 3, SC .. "ring", "@scRing", 1)
        s.pvp = ScMoreTex(f.textLayer, "OVERLAY", 4, "swords")
        s.pvpBack:Hide(); s.pvpRing:Hide()
        -- (14.5) the crown, the level plate and the swords start hidden: before the first look at the unit (or with
        -- the badges off) an empty plate showed behind the frame's own level, like a shield
        for _, t in ipairs({ s.crown, s.plate, s.plateRim, s.pvp }) do t:Hide() end
    end
    local out = mirror and 1 or -1
    local big = f.scCollar and (S * ns.STARCUT_ART.collar) or S
    s.shadow:ClearAllPoints(); s.shadow:SetPoint("CENTER", p, "CENTER", big * 0.05, -big * 0.07)
    s.shadow:SetSize(big * 4 / 3, big * 4 / 3)
    local sr, sg, sb = 0, 0, 0
    if ns.ShadowTint then sr, sg, sb = ns.ShadowTint() end   -- (the theme's own dark, not plain black)
    s.shadow:SetVertexColor(sr, sg, sb, 0.6)
    s.shadow:SetShown(ns.StarcutQuality() >= 2)                -- (lite: no shadow, as no glows)
    s.threat:ClearAllPoints(); s.threat:SetPoint("CENTER", p, "CENTER", 0, 0); s.threat:SetSize(S * 4 / 3, S * 4 / 3)
    local c = math.floor(S * 0.56 + 0.5)
    s.crown:SetSize(c, c)
    s.crownLift = c * (92 - 64) / 128 - 2                       -- (the crown's notch on the diamond's top point)
    local w = math.floor(math.max(24, S * 0.46) + 0.5)
    for _, t in ipairs({ s.plate, s.plateRim }) do
        t:ClearAllPoints(); t:SetPoint("CENTER", p, "CENTER", out * S * 0.30, -S * 0.30); t:SetSize(w, w / 2)
    end
    ns:Paint(s.plate, "SetVertexColor", "bg", 0.95)
    ns:Paint(s.plateRim, "SetVertexColor", "@scRing", 1)
    s.lvl:ClearAllPoints(); s.lvl:SetPoint("CENTER", s.plate, "CENTER", 0, 0)
    ns:Font(s.lvl, math.max(8, math.min(11, math.floor(w / 3))))
    local g = math.floor(math.max(14, S * 0.28) + 0.5)
    for _, t in ipairs({ s.pvpBack, s.pvpRing }) do
        t:ClearAllPoints(); t:SetPoint("CENTER", p, "CENTER", out * S * 0.30, S * 0.30); t:SetSize(g, g)
    end
    s.pvp:ClearAllPoints(); s.pvp:SetPoint("CENTER", s.pvpBack, "CENTER", 0, 0); s.pvp:SetSize(g * 0.62, g * 0.62)
end
-- (idea 150) the light round the edge while the unit has aggro: an enemy's threat is yours on it, a friend's its own
local function ScThreat(f)
    local s, p = f.scParts, f.portrait
    if not (s and s.threat and p and p.scSize) then return end
    local u, status = f.unit, nil
    if ns.db.starcutThreatRing and ns.StarcutFrames(f) and p:IsShown() and ns.Yes(UnitExists(u)) and f.showcase ~= true then
        local ok, v
        if ns.Yes(UnitCanAttack("player", u)) then ok, v = pcall(UnitThreatSituation, "player", u) else ok, v = pcall(UnitThreatSituation, u) end
        if ok then status = v end
    end
    local tone = ns.StarcutThreatTone(status)
    if tone then
        local r, g, b = ns:Signal(tone)
        s.threat:SetVertexColor(r, g, b, 0.9)
    end
    s.threat:SetShown(tone ~= nil)
    f.scThreat = tone
end
-- (idea 27) a unit other than you coming into a fight: its ring echoes, as yours does
local function ScCombat(f)
    local s = f.scParts
    if not (s and s.ring) or f.realUnit == "player" or f.showcase == true then return end
    local key = ScVitalsKey(f.unit)
    local ok, v = pcall(UnitAffectingCombat, f.unit)
    local fight = ok and ns.Yes(v) or false
    if ns.StarcutCombatTurn(f.scFightKey, f.scFight, key, fight) then ScPlay(f, "combat") end
    f.scFightKey, f.scFight = key, fight
end
-- the crown, the level and the PvP badge: looked at again with the rest of what the frame says
local function ScExtras(f)
    local s, p = f.scParts, f.portrait
    if not (s and s.crown and p and p.scSize) then
        if s and s.crown then                                    -- (14.5) nothing to show: nothing left showing
            for _, t in ipairs({ s.crown, s.plate, s.plateRim, s.lvl, s.pvpBack, s.pvpRing, s.pvp }) do t:Hide() end
        end
        return
    end
    local u = f.unit
    local on = ns.StarcutFrames(f) and p:IsShown() and f.showcase ~= true and ns.Yes(UnitExists(u))
    local class = on and UnitClassification and UnitClassification(u)
    local kind = ns.Is(class, "worldboss") and "worldboss" or nil
    local crown = on and ns.StarcutWearsCrown(kind, UnitIsBossMob and ns.Yes(UnitIsBossMob(u)) or false)
    s.crown:ClearAllPoints()
    s.crown:SetPoint("CENTER", p, "TOP", 0, s.crownLift + ((f.raidIcon and f.raidIcon:IsShown()) and 9 or 0))
    s.crown:SetVertexColor(ns.StarcutTone("gold"))
    s.crown:SetShown(crown and true or false)
    local badges = on and ns.db.starcutBadges and p.scSize >= 26
    local lvl = badges and UnitLevel(u)
    local text = badges and ns.StarcutLevelText(lvl, class) or nil
    if text then
        s.lvl:SetText(text)
        local dc = (GetCreatureDifficultyColor and ns.Yes(UnitCanAttack("player", u)) and lvl > 0) and GetCreatureDifficultyColor(lvl)
        if dc then s.lvl:SetTextColor(dc.r, dc.g, dc.b) else ns.PlainText(s.lvl, true) end
    end
    for _, t in ipairs({ s.plate, s.plateRim, s.lvl }) do t:SetShown(text ~= nil) end
    if f.level then f.level:SetAlpha(text and 0 or 1) end   -- (the level moves onto the badge)
    local tone
    if badges then
        if ns.Yes(UnitIsPVPFreeForAll and UnitIsPVPFreeForAll(u)) then tone = { ns.StarcutTone("gold") }
        elseif ns.Yes(UnitIsPVP and UnitIsPVP(u)) then
            local faction = UnitFactionGroup(u)
            tone = (ns.Is(faction, "Alliance") and PVP_TONE.Alliance) or (ns.Is(faction, "Horde") and PVP_TONE.Horde) or { ns.StarcutTone("gold") }
        end
    end
    if tone then s.pvp:SetVertexColor(tone[1], tone[2], tone[3], 1) end
    for _, t in ipairs({ s.pvpBack, s.pvpRing, s.pvp }) do t:SetShown(tone ~= nil) end
    f.scExtras = (crown and "crown" or "") .. (text and "+level" or "") .. (tone and "+pvp" or "")
    ScThreat(f)
end
ns.ufStarcutExtras, ns.ufStarcutThreat, ns.ufStarcutCombat = ScExtras, ScThreat, ScCombat

-- The class emblem stands in for the portrait: under Starcut it fills the whole diamond and is cut to
-- it, in Classic it fills the box. Called whenever the emblem shows and whenever the frame is laid out.
-- The medallion is a plain frame of our own, so this is the same in a fight as out of one.
local function EmblemFill(f)
    local p = f.portrait
    local m = p and p.emblem
    if not m then return end
    local squared = f.scBezel and (ns.db.portraitShape17 or "DIAMOND") ~= "DIAMOND"      -- (17.0: a square bezel's opening is near square)
    if ns.StarcutFrames(f) and p.scSize and not squared then m:FillShape(p, "diamond", p.scSize) else m:FillShape(nil, nil, nil, squared and 2 or 1) end
end
-- (made before it is needed, at layout, so it is already the right size and shape when it first shows)
local function EmblemMake(f)
    local p = f.portrait
    if p and not p.emblem then p.emblem = ns:CreateEmblem(p, 1); p.emblem:Hide() end
    EmblemFill(f)
    return p and p.emblem
end

-- (17.0) The design's bezel round the portrait (Remaster17.lua), in the shape chosen. It takes the place of the
-- ring and everything round it: those are faded to nothing rather than hidden, so the code that shows them
-- keeps working and they come back the moment the bezel goes. The bezel sits on the text layer, above the 3D
-- model; the picture is cut to the bezel's opening by that shape's own mask. Returns the model's inset, or nil.
local BEZEL_HIDES = { "halo", "ring", "ring2", "shade", "shine", "collar", "collarLine", "runesCut", "runes", "const", "top", "bottom", "outer" }
local function ScBezel(f, S)
    local p, s = f.portrait, f.scParts
    local art = ns.BezelFor17 and ns.BezelFor17(f) or nil
    if not art and not s.bezel then return nil end
    if art and not s.bezel then
        s.bezel = f.textLayer:CreateTexture(nil, "OVERLAY", nil, 0)
        s.bezelMasks = {}
    end
    local on = art ~= nil
    for _, k in ipairs(BEZEL_HIDES) do if s[k] then s[k]:SetAlpha(on and 0 or 1) end end
    if not on then
        if s.bezelMask then ScMasked(p.tex, s.bezelMask, false); s.bezelMask = nil end
        s.bezel:Hide()
        ScMasked(p.tex, s.mask, true)
        s.fill:SetTexture(SC .. "diamond"); s.fill:ClearAllPoints(); s.fill:SetAllPoints(p)
        f.scBezel = nil
        return nil
    end
    local size, maskFile, inset = ns.BezelGeometry17(ns.db.portraitShape17, S)
    local out = (size - S) / 2
    s.bezel:SetTexture(art)
    s.bezel:ClearAllPoints(); s.bezel:SetPoint("CENTER", p, "CENTER", 0, 0); s.bezel:SetSize(size, size)
    s.bezel:Show()
    local m = s.bezelMasks[maskFile]
    if not m then m = ScMask(p, maskFile, p, out); s.bezelMasks[maskFile] = m end
    if m then
        m:ClearAllPoints()
        m:SetPoint("TOPLEFT", p, "TOPLEFT", -out, out); m:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", out, -out)
        if s.bezelMask and s.bezelMask ~= m then ScMasked(p.tex, s.bezelMask, false) end
        ScMasked(p.tex, s.mask, false)
        ScMasked(p.tex, m, true)
        s.bezelMask = m
    end
    s.fill:SetTexture(SC .. maskFile)                          -- (the dark behind the picture, in the opening's shape)
    s.fill:ClearAllPoints(); s.fill:SetPoint("CENTER", p, "CENTER", 0, 0); s.fill:SetSize(size, size)
    f.scBezel = art
    return inset
end
ns.ufStarcutBezel = ScBezel

-- the diamond is S across; the line and stars hang off it; `mirror` puts it on the right
local function ScPortrait(f, S, mirror)
    local p, s = f.portrait, ScParts(f)
    if not p then return end
    p:ClearAllPoints()
    p:SetSize(S, S)
    p.scSize, p.scMirror = S, mirror and true or false
    if mirror then p:SetPoint("CENTER", f, "RIGHT", S / 2 + 6, 0) else p:SetPoint("CENTER", f, "LEFT", -(S / 2 + 6), 0) end
    if p.bg then p.bg:Hide() end
    if p.sep then p.sep:Hide() end
    s.halo:ClearAllPoints()
    s.halo:SetPoint("CENTER", p, "CENTER", 0, 0)
    s.halo:SetSize(S * 1.35, S * 1.35)
    -- (14.0) the second ring a little outside the first; the highlight is the theme family's
    s.ring2:ClearAllPoints()
    s.ring2:SetPoint("CENTER", p, "CENTER", 0, 0)
    ScDress(f, true)                                          -- (the collar or the constellation, and the second ring's size)
    ScMorePlace(f, S, mirror)                                 -- (14.0: the shadow, crown, badges and threat light)
    local component = ns.StarcutKind(f) == "party" and "groups" or "portraits"
    local ringArt = ns.StarcutArt("ring", nil, nil, component)
    if s.ringArt ~= ringArt then
        s.ring:SetTexture(SC .. ringArt); s.ring2:SetTexture(SC .. ringArt); s.ringArt = ringArt
    end
    local file = ns.StarcutArt("ring_shine", ns.StarcutLive().file, nil, component)
    if s.shineFile ~= file then
        s.shineFile = file
        s.shine:SetTexture(SC .. file)
        if s.shine.SetBlendMode then s.shine:SetBlendMode((file == "ring_stars" or file == "renaissance\\celestial\\ring_shine") and "ADD" or "BLEND") end   -- (starlight is light)
    end
    -- the picture fills the diamond; the 3D model, which can't be cut to shape, sits in the square inside it
    p.tex:ClearAllPoints()
    p.tex:SetPoint("TOPLEFT", p, "TOPLEFT", 2, -2); p.tex:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -2, 2)
    ScMasked(p.tex, s.mask, true)
    p.model:ClearAllPoints()
    -- the largest square inside the diamond is half its width across (its corners touch the diamond's sides), so
    -- S/4 in from each edge. (13.5.19 used S/sqrt(2), the diamond's own side: the model's corners stuck out of it.)
    local inset = ScBezel(f, S) or (S / 4 + 1)                -- (17.0: in a square bezel the model fills the opening)
    p.model:SetPoint("TOPLEFT", p, "TOPLEFT", inset, -inset); p.model:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -inset, inset)
    if ((ns.PortraitStyleFor and ns.PortraitStyleFor(f)) or ns.db.ufPortrait or "3D") == "CLASS" then EmblemMake(f) else EmblemFill(f) end   -- the emblem fills the whole diamond (16.0: this frame's own style)
    if s.top then
        local side = mirror and "RIGHT" or "LEFT"
        local gem = math.max(11, math.min(16, math.floor(S * 0.16 + 0.5)))     -- (14.0: the gems keep step with the diamond)
        for _, t in ipairs({ s.top, s.bottom, s.outer }) do t:SetSize(gem, gem) end
        s.top:ClearAllPoints(); s.top:SetPoint("CENTER", p, "TOP", 0, 2)
        s.bottom:ClearAllPoints(); s.bottom:SetPoint("CENTER", p, "BOTTOM", 0, -2)
        s.outer:ClearAllPoints(); s.outer:SetPoint("CENTER", p, side, mirror and 2 or -2, 0)
        if s.state then s.state:ClearAllPoints(); s.state:SetPoint("CENTER", p, side, mirror and 4 or -4, 0) end
    end
    -- the raid mark on the top point, the leader's crown on the bottom one
    if f.raidIcon then f.raidIcon:ClearAllPoints(); f.raidIcon:SetPoint("CENTER", p, "TOP", 0, 1); f.raidIcon:SetSize(18, 18) end
    if f.leader then f.leader:ClearAllPoints(); f.leader:SetPoint("CENTER", p, "BOTTOM", 0, -1); f.leader:SetSize(13, 13) end
end
-- (back to the box: the pieces Starcut moved go home)
local function ClassicPortrait(f)
    local p, s = f.portrait, f.scParts
    if p then
        if p.bg then p.bg:Show() end
        if p.sep then p.sep:Show() end
        p.tex:ClearAllPoints(); p.tex:SetPoint("TOPLEFT", 1, -1); p.tex:SetPoint("BOTTOMRIGHT", -1, 1)
        p.model:ClearAllPoints(); p.model:SetPoint("TOPLEFT", 1, -1); p.model:SetPoint("BOTTOMRIGHT", -1, 1)
        p.scSize = nil
        EmblemFill(f)
        if f.level then f.level:SetAlpha(1) end               -- (14.0: the level back from the diamond's badge)
        if s then ScMasked(p.tex, s.mask, false) end
    end
    if s then ScShow(s, false) end
    if f.raidIcon then f.raidIcon:ClearAllPoints(); f.raidIcon:SetPoint("CENTER", f, "TOP", 0, 0); f.raidIcon:SetSize(16, 16) end
    if f.leader then f.leader:ClearAllPoints(); f.leader:SetPoint("CENTER", f, "TOPLEFT", 8, 0); f.leader:SetSize(12, 12) end
end

-- The point stars give way to what stands on their point (a raid mark, the crown, combat or rest).
local function ScPoints(f)
    local s = f.scParts
    if not (s and s.top and ns.StarcutFrames(f)) then return end
    s.top:SetShown(not (f.raidIcon and f.raidIcon:IsShown()) and not (s.crown and s.crown:IsShown()))   -- (14.0: or a boss's crown)
    s.bottom:SetShown(not (f.leader and f.leader:IsShown()))
    s.outer:SetShown(not (s.state and s.state:IsShown()))
end

-- name (and level) above the bars, on the player and target; it is cut short with "..." before it
-- reaches the far end
local function ScName(f, mirror, d)
    if not (f.name and f.opt.stars) then return end
    local where = d and d.name
    f.name:SetAlpha(where == "OFF" and 0 or 1)
    f.name:ClearAllPoints()
    f.name:SetJustifyH(mirror and "RIGHT" or "LEFT")
    if mirror then f.name:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", -14, 5) else f.name:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 14, 5) end
    f.name.suiOverWorld = true; ns.PlainText(f.name)          -- (14.0) over the world, not a panel: white on a light theme too
    if f.level then f.level.suiOverWorld = true end
    f.scNameMax = math.max(60, (f:GetWidth() or 200) - 70)
    if f.level then
        f.level:ClearAllPoints()
        if mirror then f.level:SetPoint("RIGHT", f.name, "LEFT", -8, 0) else f.level:SetPoint("LEFT", f.name, "RIGHT", 8, 0) end
    end
end
-- (the name's width follows its text, up to the room there is; set after each new name)
local function ScNameFit(f)
    if not f.scNameMax or not ns.StarcutFrames(f) or not f.opt.stars then return end
    local ok, w = pcall(function() return (f.name.GetUnboundedStringWidth and f.name:GetUnboundedStringWidth()) or f.name:GetStringWidth() end)
    if ok and type(w) == "number" and not Secret(w) then f.name:SetWidth(math.min(w + 2, f.scNameMax)) else f.name:SetWidth(f.scNameMax) end
end

local function ScLayout(f)
    local o = f.opt
    local mirror = o.portrait == "RIGHT"
    local W, H = f:GetWidth(), f:GetHeight()
    ScName(f, mirror, f.designKey and ns.FrameDesign(f.designKey) or {})
    local style = ns.db.ufPortrait or "3D"
    if f.bg then f.bg:Hide() end
    if f.suiBorder then f.suiBorder:Hide(); if f.suiBorder.outer then f.suiBorder.outer:Hide() end end
    for _, t in ipairs(f.corners or {}) do t:Hide() end
    -- bars: health on top, power under it, set in from the points
    local ph = o.power or 0
    if ph > 0 and o.stars then ph = math.max(ph, 12) end
    local gap = ph > 0 and 5 or 0
    f.health:ClearAllPoints()
    f.health:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
    f.health:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, ph + gap)
    if f.health.SetReverseFill then f.health:SetReverseFill(mirror) end
    ScBar(f.health, true)
    if f.health.sc and f.health.sc.glow and f.health.sc.glow:IsShown() then ScGlowFit(f.health, W, H - ph - gap) end
    if f.power then
        f.power:SetShown(ph > 0)
        if ph > 0 then
            f.power:ClearAllPoints()
            f.power:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 16, 0)
            f.power:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -16, 0)
            f.power:SetHeight(ph)
            if f.power.SetReverseFill then f.power:SetReverseFill(mirror) end
            ScBar(f.power, true)
            if f.power.sc and f.power.sc.glow and f.power.sc.glow:IsShown() then ScGlowFit(f.power, W - 32, ph) end
        end
        -- a power bar tall enough carries its own text, at the same end as the health text
        if f.ppct and ph >= 10 then
            f.ppct:ClearAllPoints()
            if mirror then f.ppct:SetPoint("LEFT", f.power, "LEFT", 12, 0); f.ppct:SetJustifyH("LEFT")
            else f.ppct:SetPoint("RIGHT", f.power, "RIGHT", -12, 0); f.ppct:SetJustifyH("RIGHT") end
            ns.PlainText(f.ppct)                                  -- (14.0: white, or the theme's dark words on a light theme)
            f.ppctInline = false
        end
    end
    -- the portrait diamond
    local s = ScParts(f)
    if f.portrait then
        if style == "OFF" or f.portraitOff then
            f.portrait:Hide()
            ScShow(s, false)
        else
            f.portrait:Show()
            ScShow(s, true)
            -- (smaller off the player and target: party frames sit close; (14.0) times the Starcut diamond size setting)
            ScPortrait(f, math.floor(H * (o.stars and 1.7 or 1.3) * ns.StarcutDiamondShare() + 0.5), mirror)
        end
    end
    -- the line from the diamond past the bars to a star
    if s.line then
        local hy = -(H - ph - gap) / 2
        s.line:ClearAllPoints(); s.endStar:ClearAllPoints()
        if mirror then
            s.line:SetPoint("LEFT", f, "TOPLEFT", -16, hy); s.line:SetPoint("RIGHT", f, "TOPRIGHT", 6, hy)
            s.endStar:SetPoint("CENTER", f, "TOPLEFT", -20, hy)
        else
            s.line:SetPoint("LEFT", f, "TOPLEFT", -6, hy); s.line:SetPoint("RIGHT", f, "TOPRIGHT", 16, hy)
            s.endStar:SetPoint("CENTER", f, "TOPRIGHT", 20, hy)
        end
        s.line:SetShown(true); s.endStar:SetShown(true)
    end
    if f.level and not o.stars and f.textLayer then         -- (inside the bar: clear of its point)
        f.level:ClearAllPoints(); f.level:SetPoint("LEFT", f.textLayer, "LEFT", 14, 0)
    end
    if f.combo then ScBar(f.combo, true, false) end           -- combo points: the same cut, no glow
    if f.combat then f.combat:Hide() end                      -- (the red line over the box: the swords take its place)
    if f.rest then f.rest:Hide() end
    -- the cast bar under the frame, cut to points, its icon a small diamond
    local bar = f.cast
    if bar then
        bar:ClearAllPoints()
        bar:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 26, -8)
        bar:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", -16, -8)
        bar:SetHeight(14)
        ScBar(bar, true)
        ScGlowFit(bar, W - 42, 14)
        if bar.suiBorder then bar.suiBorder:Hide(); if bar.suiBorder.outer then bar.suiBorder.outer:Hide() end end
        if not bar.scIconMask then bar.scIconMask = ScMask(bar, "diamond", bar.icon, 0) end
        ScMasked(bar.icon, bar.scIconMask, true)
        bar.icon:SetSize(20, 20)
        bar.icon:ClearAllPoints(); bar.icon:SetPoint("RIGHT", bar, "LEFT", -4, 0)
    end
    -- clicks reach the diamond and the name too
    if not InCombatLockdown() and f.SetHitRectInsets then
        local reach = (f.portrait and f.portrait:IsShown()) and -(f.portrait:GetWidth() + 8) or 0   -- (plain: our own frame)
        local top = o.stars and -20 or 0
        if mirror then pcall(f.SetHitRectInsets, f, 0, reach, top, 0) else pcall(f.SetHitRectInsets, f, reach, 0, top, 0) end
    end
end

-- back to the box
local function ClassicRestore(f)
    if not f.scLaidOut then return end
    f.scLaidOut = nil
    if f.bg then f.bg:Show() end
    if f.suiBorder then f.suiBorder:Show(); if f.suiBorder.outer then f.suiBorder.outer:Show() end end
    for _, t in ipairs(f.corners or {}) do t:Show() end
    ScBar(f.health, false); ScBar(f.power, false); ScBar(f.combo, false)
    if f.health.SetReverseFill then f.health:SetReverseFill(false) end
    if f.power and f.power.SetReverseFill then f.power:SetReverseFill(false) end
    ClassicPortrait(f)
    if f.ppct then
        f.ppct:ClearAllPoints()
        if f.ppctInlineBase then
            f.ppct:SetPoint("RIGHT", f.pct, "LEFT", -6, 0)
        else
            f.ppct:SetPoint("RIGHT", f.power, "RIGHT", -4, 0)
            ns.PlainText(f.ppct)                                  -- (14.0: white, or the theme's dark words on a light theme)
        end
        f.ppct:SetJustifyH("RIGHT")
        f.ppctInline = f.ppctInlineBase
    end
    if f.level and f.textLayer then
        f.level:ClearAllPoints(); f.level:SetPoint("LEFT", f.textLayer, "LEFT", 6, 0)
    end
    if f.name then f.name:SetWidth(0); f.scNameMax = nil end
    local bar = f.cast
    if bar then
        ScBar(bar, false)
        if bar.scIconMask then ScMasked(bar.icon, bar.scIconMask, false) end
        if bar.suiBorder then bar.suiBorder:Show(); if bar.suiBorder.outer then bar.suiBorder.outer:Show() end end
        bar:ClearAllPoints()
        bar:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 16, -5)
        bar:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", 0, -5)
        bar:SetHeight(14)
        bar.icon:SetSize(14, 14)
        bar.icon:ClearAllPoints(); bar.icon:SetPoint("RIGHT", bar, "LEFT", -2, 0)
    end
    if not InCombatLockdown() and f.SetHitRectInsets then pcall(f.SetHitRectInsets, f, 0, 0, 0, 0) end
end

------------------------------------------------------------------------------------------
-- Portrait: live 3D model, 2D picture, class icon, or off
------------------------------------------------------------------------------------------
-- Our own class emblems (Media\emblem): a medallion in the theme, tinted in the class color (see ns:CreateEmblem).
local OUR_CLASSES = { WARRIOR = 1, PALADIN = 1, HUNTER = 1, ROGUE = 1, PRIEST = 1, SHAMAN = 1, MAGE = 1, WARLOCK = 1,
                      DRUID = 1, DEATHKNIGHT = 1, MONK = 1, DEMONHUNTER = 1, EVOKER = 1 }

local function UpdatePortrait(f)
    local p = f.portrait
    if not p or not p:IsShown() or f.showcase == true then return end           -- (screenshot mode keeps its sample)
    local unit, style = f.unit, (ns.PortraitStyleFor and ns.PortraitStyleFor(f)) or ns.db.ufPortrait or "3D"     -- (16.0: a style per frame)
    p.model:Hide()
    p.tex:Hide()
    if p.emblem then p.emblem:Hide() end
    if not UnitExists(unit) then return end

    -- (13.5.12) with class emblems, a unit with no class of ours (a mob, an NPC) shows its 3D model, not the flat picture
    local classless = style == "CLASS" and not ns.Yes(UnitIsPlayer(unit))
    -- (13.5.21) in Starcut's diamond (p.scSize) the picture stands in for the 3D model: a model can't be cut to the
    -- diamond and sat in it as a square; the picture, cut to it, fills it
    if (style == "3D" or classless) and not p.scSize and ns.Yes(UnitIsVisible(unit)) then
        p.model:Show()
        p.model:ClearModel()
        p.model:SetUnit(unit)
        p.model:SetPortraitZoom(1)
        p.model:SetCamDistanceScale(1)
        p.model:SetPosition(0, 0, 0)
        return
    end
    -- (16.0, batch B idea 10) the design's emblem: its star in the accent, for any unit
    if style == "SIGNATURE" and ns.PortraitSignatureArt16 then
        p.tex:SetTexture(ns.PortraitSignatureArt16())
        p.tex:SetTexCoord(0, 1, 0, 1)
        local r, g, b = ns:Role("@accent")
        p.tex:SetVertexColor(r, g, b, 1)
        p.tex:Show()
        p.scPicture = "signature"
        return
    end
    if style == "CLASS" and ns.Yes(UnitIsPlayer(unit)) then
        local _, class = UnitClass(unit)
        if type(class) == "string" and not ns:IsSecret(class) and OUR_CLASSES[class] then
            local r, g, b = ns:ClassColor(unit)
            EmblemMake(f)                                    -- (its full size and shape, every time it shows: in a fight too)
            p.emblem:SetClass(class, r, g, b)
            p.emblem:Show()
            return
        end
    end
    -- (14.0, Starcut ideas 30, 31 and 32) in the diamond: a player's race art (starcutRaceArt), a head and shoulders
    -- in the theme for a unit the game has no picture of (out of sight, or the game gives none), and the picture
    -- zoomed in as far as the Starcut setting says with the face kept in the middle
    if p.scSize then
        p.scPicture = nil
        if ns.db.starcutRaceArt and ns.Yes(UnitIsPlayer(unit)) then
            local _, race = UnitRace(unit)
            local atlas = ns.StarcutRaceAtlas(race, UnitSex and UnitSex(unit))
            if atlas and p.tex.SetAtlas and pcall(p.tex.SetAtlas, p.tex, atlas) then
                p.tex:SetVertexColor(1, 1, 1, 1)
                p.tex:Show()
                p.scPicture = "race"
                return
            end
        end
        local visible = ns.Yes(UnitIsVisible(unit))
        local drawn = visible and pcall(SetPortraitTexture, p.tex, unit)
        if ns.StarcutFallbackWanted(visible, drawn) then
            p.tex:SetTexture(SC .. "diamond_more")
            p.tex:SetTexCoord(ns.StarcutMoreCoords("bust"))
            local r, g, b = ns.StarcutTone("theme")
            p.tex:SetVertexColor(r, g, b, 0.6)
            p.scPicture = "fallback"
        else
            p.tex:SetTexCoord(ns.StarcutPictureCoords(ns.StarcutZoom()))
            p.tex:SetVertexColor(1, 1, 1, 1)
            p.scPicture = "picture"
        end
        p.tex:Show()
        return
    end
    SetPortraitTexture(p.tex, unit)
    p.tex:SetTexCoord(0.15, 0.85, 0.15, 0.85)
    p.tex:SetVertexColor(1, 1, 1, 1)
    p.tex:Show()
end
ns.ufPortraitTest = UpdatePortrait

------------------------------------------------------------------------------------------
-- Updates
------------------------------------------------------------------------------------------
-- (14.0, idea 175) Low health: the health bar takes a red wash as it runs low, stronger as it falls (from a third
-- left), and none on a dead unit. The game works the color out from the hidden health itself when asked with a
-- color curve, so this holds in a fight; where it cannot, the readable numbers are used. Off with ufLowHealth = false.
ns.LOW_HEALTH = { { 0, 0.42 }, { 0.20, 0.30 }, { 0.35, 0 }, { 1, 0 } }    -- (share of health, strength of the wash)
-- (14.5) Tuned by role: a tank takes big hits at once, so the wash starts sooner (from a half) and is strong by a
-- quarter; healers and damage keep the third. The role is the unit's in the group, or yours (the Role HUD's) alone.
ns.LOW_HEALTH_ROLE = { TANK = { { 0, 0.45 }, { 0.25, 0.32 }, { 0.50, 0 }, { 1, 0 } } }
function ns.LowHealthPoints(role)
    return (type(role) == "string" and ns.LOW_HEALTH_ROLE[role]) or ns.LOW_HEALTH
end
function ns.LowHealthRole(unit)
    local ok, role = pcall(UnitGroupRolesAssigned, unit)
    if ok and not Secret(role) and (role == "TANK" or role == "HEALER" or role == "DAMAGER") then return role end
    if ns.Is(unit, "player") and ns.db and ns.db.role == "TANK" then return "TANK" end
    return nil
end
function ns.LowHealthTint(share, role)
    if type(share) ~= "number" then return 0 end
    local pts = ns.LowHealthPoints(role)
    if share <= pts[1][1] then return pts[1][2] end
    for i = 2, #pts do
        local a, b = pts[i - 1], pts[i]
        if share <= b[1] then return a[2] + (b[2] - a[2]) * (share - a[1]) / (b[1] - a[1]) end
    end
    return pts[#pts][2]
end
local lowCurves = {}                                         -- (14.5: one curve for each set of points)
local function LowCurve(role)
    local pts = ns.LowHealthPoints(role)
    if lowCurves[pts] == nil then
        lowCurves[pts] = false
        pcall(function()
            local c = C_CurveUtil.CreateColorCurve()
            if c.SetType and Enum and Enum.LuaCurveType and Enum.LuaCurveType.Linear then c:SetType(Enum.LuaCurveType.Linear) end
            for _, p in ipairs(pts) do c:AddPoint(p[1], CreateColor(1, 0.12, 0.08, p[2])) end
            lowCurves[pts] = c
        end)
    end
    return lowCurves[pts] or nil
end
-- (14.0, Starcut idea 48) and under Starcut the same red rises in the glow round the bar's cut edge: a second
-- glow over the bar's own, colored by the same curve (so it holds in a fight as well)
local function LowGlow(f)
    local sc = rawget(f.health, "sc")
    local want = type(sc) == "table" and sc.glow and sc.glow:IsShown() and ns.StarcutFrames(f) and true or false
    local g = rawget(f, "lowGlow")
    if want and not g then
        g = f.health:CreateTexture(nil, "BACKGROUND", nil, -7)
        g:SetTexture(SC .. "bar_glow")
        if g.SetBlendMode then g:SetBlendMode("ADD") end
        g:SetAllPoints(sc.glow)
        f.lowGlow = g
    end
    if g and not want then g:Hide() end
    return want and g or nil
end
local function UpdateLowHealth(f)
    local t = rawget(f, "lowTint")
    if not t then return end
    local u = f.unit
    local function Off() t:Hide(); if rawget(f, "lowGlow") then f.lowGlow:Hide() end end
    if ns.db.ufLowHealth == false or ns.Yes(UnitIsDeadOrGhost(u)) or ns.Is(UnitIsConnected(u), false) then Off(); return end
    local role = ns.LowHealthRole(u)
    local curve = UnitHealthPercent and LowCurve(role)
    local g = LowGlow(f)
    if curve and pcall(function()
        local c = UnitHealthPercent(u, true, curve)
        t:SetVertexColor(c:GetRGBA())
        if g then g:SetVertexColor(c:GetRGBA()) end
    end) then t:Show(); if g then g:Show() end; return end
    local hp, max = UnitHealth(u), UnitHealthMax(u)
    if ns:IsSecret(hp) or ns:IsSecret(max) or type(hp) ~= "number" or type(max) ~= "number" or max <= 0 then Off(); return end
    local a = ns.LowHealthTint(hp / max, role)
    t:SetVertexColor(1, 0.12, 0.08, a)
    t:Show()
    if g then g:SetVertexColor(1, 0.12, 0.08, a); g:Show() end
end
ns.ufUpdateLowHealth = UpdateLowHealth

local function UpdateHealth(f)
    if f.showcase == true then return end
    local u = f.unit
    pcall(function()
        f.health:SetMinMaxValues(0, UnitHealthMax(u))
        ns:SetBar(f.health, UnitHealth(u))
    end)
    pcall(UpdateLowHealth, f)
    if f.scParts then pcall(ScVitals, f) end                  -- (14.0: the diamond greys, glows, flashes or beats)
    if not f.pct then return end
    local ok, state = pcall(function()
        if ns.Is(UnitIsConnected(u), false) then return ns.OfflineWord() end
        if ns.Yes(UnitIsDeadOrGhost(u)) then return ns.DeadWord() end
    end)
    if ok and state then f.pct:SetText(state) else ns.healthTextMode = SetHealthText(f.pct, u) or ns.healthTextMode end
end

-- (the option was just changed: rewrite the text on every frame that is showing)
local UpdatePower                                           -- (made below; named here so this can reach it)
function ns:RefreshHealthText()
    for _, f in ipairs(frames) do
        if f.pct and f:IsShown() then pcall(UpdateHealth, f) end
        if f.ppct and f:IsShown() then pcall(UpdatePower, f) end
    end
    if ns.RefreshPlateHealth then ns:RefreshPlateHealth() end               -- nameplates follow the same choice
    if ns.RefreshRoleHUD then pcall(ns.RefreshRoleHUD) end                  -- and the role HUD
end
ns.SetHealthText = SetHealthText

-- Mana, rage, energy and the rest, written as text: a percentage, or the amount itself with the
-- "Mana & resources as numbers" option.
--
-- When the amounts can be read, this is simple arithmetic. On some clients they are hidden from
-- add-ons, in combat or all the time, and then the game has to do the writing:
--   * an amount can be handed to the game to shorten and write (the same way hidden health is shown);
--   * a percentage has to come from the game's UnitPowerPercent. An add-on cannot look up exactly how
--     that function wants to be called. If a real percentage has ever been readable, each likely way
--     is tried once and the one that agrees is kept. If nothing has ever been readable, the likeliest
--     way is used unchecked. And if a way was tested and none agreed, the amount is shown instead:
--     a number that is right beats a percentage that might not be.
local powerCall                                             -- nil: never checked.  false: checked, none agreed.  else: the call that agreed
local powerGuess                                            -- when unchecked: the first call the game accepted
local POWER_CALLS = {
    function(u, curve) return UnitPowerPercent(u, nil, false, curve) end,
    function(u, curve) return UnitPowerPercent(u, nil, curve) end,
    function(u, curve) return UnitPowerPercent(u, false, curve) end,
    function(u, curve) return UnitPowerPercent(u, curve) end,
}
local function LearnPowerCall(unit, truth)
    local curve = CurveConstants and CurveConstants.ScaleTo100
    if not UnitPowerPercent or not curve then powerCall = false; return end
    for _, call in ipairs(POWER_CALLS) do
        local ok, v = pcall(call, unit, curve)
        if ok and type(v) == "number" and not Secret(v) and math.abs(v - truth) <= 1.5 then powerCall = call; return end
    end
    powerCall = false
end
local function WriteHiddenAmount(fs, p)
    if AbbreviateNumbers and pcall(function() fs:SetText(AbbreviateNumbers(p)) end) then return "hidden amount, shortened by the game" end
    if pcall(function() fs:SetFormattedText("%d", p) end) then return "hidden amount, written in full" end
end
local function SetPowerText(fs, unit)
    local p, max = UnitPower(unit), UnitPowerMax(unit)
    if not Secret(p) and not Secret(max) then
        if type(p) ~= "number" or type(max) ~= "number" or max <= 0 then
            fs:SetText("")
            return "nothing (this unit has no resource)"
        end
        local pct = p / max * 100
        if powerCall == nil and pct >= 5 then LearnPowerCall(unit, pct) end         -- (at 0% every answer looks right)
        if ns.db.powerNumbers then fs:SetText(Short(p)); return "amount" end
        fs:SetText(floor(pct + 0.5) .. "%")
        return "percentage, worked out"
    end
    -- hidden from add-ons
    if ns.db.powerNumbers then
        local how = WriteHiddenAmount(fs, p)
        if how then return how end
    end
    local curve = CurveConstants and CurveConstants.ScaleTo100
    if UnitPowerPercent and curve and powerCall ~= false then
        if powerCall then
            if pcall(function() fs:SetFormattedText("%.0f%%", powerCall(unit, curve)) end) then return "percentage, written by the game" end
        else
            for i = powerGuess or 1, #POWER_CALLS do                                -- unchecked: the first the game accepts
                if pcall(function() fs:SetFormattedText("%.0f%%", POWER_CALLS[i](unit, curve)) end) then
                    powerGuess = i
                    return "percentage, written by the game (way " .. i .. ", unchecked: the amounts have never been readable)"
                end
            end
        end
    end
    local how = WriteHiddenAmount(fs, p)                     -- no percentage to be had: the amount instead
    if how then return how .. " (no percentage available)" end
    fs:SetText("")
    return "nothing (the game would not write it)"
end
ns.SetPowerPct = SetPowerText                               -- (the name nameplates and older code use)
ns.SetPowerText = SetPowerText
function ns:PowerTextState()
    if not ns.db.powerText then return "off" end
    return (ns.db.powerNumbers and "amounts" or "percentages") .. "; on your frame: " .. tostring(ns.powerTextMode or "not drawn yet")
end
-- For the self-check: what the game's percentage function answers on this client, each way of calling it.
function ns:PowerPercentProbe()
    local curve = CurveConstants and CurveConstants.ScaleTo100
    if not UnitPowerPercent then return "this client has no UnitPowerPercent" end
    if not curve then return "this client has no ScaleTo100 curve" end
    local parts = {}
    for i, call in ipairs(POWER_CALLS) do
        local ok, v = pcall(call, "player", curve)
        parts[i] = i .. "=" .. ((not ok) and "refused" or Secret(v) and "hidden" or (type(v) == "number" and format("%.2f", v)) or type(v))
    end
    local kept = powerCall and "one agreed with a real percentage" or (powerCall == false and "none agreed with a real percentage") or "never checked against a real percentage"
    return table.concat(parts, "  ") .. "  (" .. kept .. ")"
end
function ns:ForgetPowerCall() powerCall, powerGuess = nil, nil end       -- (for tests)

UpdatePower = function(f)
    if f.showcase == true then return end
    if not f.power then return end
    local u = f.unit
    local ptype, token = UnitPowerType(u)
    local c = PowerBarColor and (PowerBarColor[token] or PowerBarColor[ptype])
    if c and c.r then f.power:SetStatusBarColor(ns.ThemeBar(c.r, c.g, c.b)) else f.power:SetStatusBarColor(ns.ThemeBar(0.25, 0.5, 1)) end
    if f.power.sc then ScTint(f.power, 0.6) end
    pcall(function()
        f.power:SetMinMaxValues(0, UnitPowerMax(u))
        ns:SetBar(f.power, UnitPower(u))
    end)
    if f.ppct then
        if ns.db.powerText then
            local ok, how = pcall(SetPowerText, f.ppct, u)
            if f.realUnit == "player" and u == "player" then ns.powerTextMode = ok and how or ("an error: " .. tostring(how)) end
        else
            f.ppct:SetText("")
        end
        if f.ppctInline then                                 -- the resource's color, lightened so it reads on a dark frame
            local r, g, b = 0.25, 0.5, 1
            if c and c.r then r, g, b = c.r, c.g, c.b end
            if ns.themeLight then f.ppct:SetTextColor(r * 0.5, g * 0.5, b * 0.5)          -- (14.0) and darkened on a light one
            else f.ppct:SetTextColor(r + (1 - r) * 0.45, g + (1 - g) * 0.45, b + (1 - b) * 0.45) end
            local light = ns.themeLight and true or false
            if rawget(f, "ppctShadeLight") ~= light then f.ppctShadeLight = light; ns.PlainShadow(f.ppct) end    -- (14.0: the shadow for its new color, once per switch)
        end
    end
end
-- The same lightened resource color, for anything else that writes a resource percentage (nameplates).
function ns:PowerTextColor(unit)
    local r, g, b = 0.25, 0.5, 1
    local ok, ptype, token = pcall(UnitPowerType, unit)
    local c = ok and PowerBarColor and (PowerBarColor[token] or PowerBarColor[ptype])
    if type(c) == "table" and c.r then r, g, b = c.r, c.g, c.b end
    return r + (1 - r) * 0.45, g + (1 - g) * 0.45, b + (1 - b) * 0.45
end

local function UpdateInfo(f)
    if f.showcase == true then return end
    local u = f.unit
    f.health:SetStatusBarColor(ns.ThemeBar(UnitColor(u)))
    local name = ns.SafeUnitName(u, ns.NameOr(UnitName(u), ""))     -- (14.5: a hidden name is never tested with "or")
    local shown = f.name:GetText()
    if Secret(name) or Secret(shown) or name ~= shown then f.name:SetText(name) end      -- (14.0: "You" in streamer mode)
    if f.level then
        local lvl = UnitLevel(u)
        if Secret(lvl) then
            f.level:SetText(lvl)
        else
            local class = UnitClassification and UnitClassification(u)
            local tag = (ns.Is(class, "elite") or ns.Is(class, "rareelite") or ns.Is(class, "worldboss")) and "+" or ""
            f.level:SetText((lvl and lvl > 0) and (lvl .. tag) or "??")
            local c = (lvl and lvl > 0 and GetCreatureDifficultyColor) and GetCreatureDifficultyColor(lvl)
            if c and UnitCanAttack("player", u) then f.level:SetTextColor(c.r, c.g, c.b) else ns.PlainText(f.level, true) end
        end
    end
    if f.raidIcon then
        local idx = GetRaidTargetIndex and GetRaidTargetIndex(u)
        if not Secret(idx) and idx and SetRaidTargetIconTexture then
            SetRaidTargetIconTexture(f.raidIcon, idx)
            f.raidIcon:Show()
        else
            f.raidIcon:Hide()
        end
    end
    if f.leader then
        if UnitIsGroupLeader and UnitIsGroupLeader(u) then f.leader:Show() else f.leader:Hide() end
    end
    if ns.FrameBadgeTint then ns.FrameBadgeTint(f) end        -- (14.0: an offline party member's bar stays gray)
    if f.health.sc then ScTint(f.health, 0.5) end
    if f.scNameMax then ScNameFit(f) end
    if f.scParts then pcall(ScMark, f); pcall(ScExtras, f); pcall(ScCombat, f); ScPoints(f) end   -- (14.0: crown and badges, then the points)
end

local function UpdateStatus(f)   -- player only: combat edge + resting mark
    local state = f.scParts and f.scParts.state
    if state and ns.StarcutFrames(f) then                          -- Starcut: crossed swords or a resting sign on the outer point
        local fighting, resting = UnitAffectingCombat("player"), IsResting and IsResting()
        if ns.Yes(fighting) then state:SetTexCoord(0.5, 1, 0, 0.484375); state:Show()
        elseif ns.Yes(resting) then state:SetTexCoord(0, 0.5, 0, 0.421875); state:Show()
        else state:Hide() end
        ScPoints(f)
        return
    end
    if f.combat then
        if UnitAffectingCombat("player") then f.combat:Show() else f.combat:Hide() end
    end
    if f.rest then
        if IsResting and IsResting() then f.rest:Show() else f.rest:Hide() end
    end
end

-- Buffs / debuffs on the target, focus and player frames --------------------------------------
-- Aura designer (11.3, Bars and frames tab, Auras): for each frame what shows (buffs and debuffs,
-- debuffs, buffs, nothing), only your own debuffs or all, how many, how big, above or below the
-- frame, and growing right or left. ns.db.auraDesign[kind]; anything not set is as it came.
ns.AURA_DEFAULT = {
    target = { show = "both", mine = false, max = 10, size = 22, side = "above", grow = "right" },
    focus  = { show = "none", mine = true,  max = 6,  size = 20, side = "above", grow = "right" },
    player = { show = "none", mine = false, max = 8,  size = 22, side = "above", grow = "right" },
    raid   = { hots = 3, debuff = true, dispel = true },
}
function ns.AuraDesign(kind)
    local base = ns.AURA_DEFAULT[kind] or ns.AURA_DEFAULT.target
    local all = ns.db and ns.db.auraDesign
    local saved = type(all) == "table" and not Secret(all) and all[kind] or nil
    saved = type(saved) == "table" and not Secret(saved) and saved or {}
    local out = {}
    for k, v in pairs(base) do if saved[k] == nil then out[k] = v else out[k] = saved[k] end end
    if base.max then out.max = ns.LayoutNumber(out.max, 0, 16, base.max, "floor") end
    if base.size then out.size = ns.LayoutNumber(out.size, 14, 36, base.size, "floor") end
    if base.hots then out.hots = ns.LayoutNumber(out.hots, 0, 3, base.hots, "floor") end
    if base.show and (Secret(out.show) or not ({ both = true, debuffs = true, buffs = true, none = true })[out.show]) then out.show = base.show end
    if kind == "target" and saved.mine == nil and ns.db and ns.db.myDebuffsOnly then out.mine = true end      -- (the old Combat tab switch)
    return out
end
-- Auras you never want on a frame (the "Hidden on frames" list on the Tools tab): names in lower case.
local blockSet, blockAt
function ns.AuraBlocked(name)
    if type(name) ~= "string" or ns:IsSecret(name) then return false end
    local list = ns.db and ns.db.auraBlock
    if type(list) ~= "table" or #list == 0 then return false end
    if blockAt ~= list or (blockSet and blockSet.n ~= #list) then
        blockSet = { n = #list }
        for _, v in ipairs(list) do if type(v) == "string" then blockSet[v:lower()] = true end end
        blockAt = list
    end
    return blockSet[name:lower()] == true
end
-- Where each icon of a row sits: x for the i-th icon, the anchor point on the row.
function ns.AuraSlot(i, size, grow)
    local step = (i - 1) * (size + 3)
    if grow == "left" then return "BOTTOMRIGHT", -step end
    return "BOTTOMLEFT", step
end
-- In a fight on a client that hides auras from add-ons (WoW: Forever), our row can't read a single aura,
-- so it would be empty just when your damage over time matters. The game offers add-ons its own aura
-- container (CustomAuraContainerTemplate): it reads the unit's auras in its own secure code and fills
-- buttons we dress. So in a fight the row's icons come from that container, and out of combat from our
-- own row as before (with its tooltips, hidden names and own-debuff rim). One or the other, never both.
-- The container is made and set out of combat only; in a fight it is only shown, hidden or asked to look again.
local auraFight = false                                    -- between the game's "combat starts" and "combat ends"
local DISPEL_LETTERS = { Magic = "M", Curse = "C", Poison = "P", Disease = "D" }
local function DressGameAura(row, debuff, b)               -- our look on one of the container's buttons, as it is made
    local size = row.size or 22
    b:SetSize(size, size)
    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    b:SetIcon(icon)
    local ok, cd = pcall(CreateFrame, "Cooldown", nil, b, "CooldownFrameTemplate")
    if ok and cd then
        cd:SetAllPoints()
        if cd.SetReverse then cd:SetReverse(true) end
        if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(true) end
        b:SetDurationCooldown(cd)
    end
    local count = Text(b, 10, "RIGHT")
    ns:NumberFont(count)                                     -- (14.0: themeNumbers)
    count:SetPoint("BOTTOMRIGHT", 1, 0)
    b:SetApplicationCount(count)
    ns:AddBorder(b, 0, 0, 0, 1)
    local styles = debuff and Enum and Enum.CustomAuraButtonDispelTypeTextureStyle
    if styles and styles.PreserveAsset then
        -- a debuff's edge in the color of what removes it (red for the rest), as the game colors it
        local edge = b:CreateTexture(nil, "BACKGROUND")
        edge:SetPoint("TOPLEFT", b, "TOPLEFT", -1, 1)
        edge:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 1, -1)
        edge:SetColorTexture(1, 1, 1, 1)
        b:AddDispelTypeTexture(edge, { style = styles.PreserveAsset, showWithoutDispelType = true })
        b.suiDispelEdge = edge
        b.suiBorder:Hide()                             -- (the outer dark line stays)
        if ns.db.colorblind then                       -- color-blind aid: M / C / P / D
            local letter = Text(b, 9, "LEFT")
            letter:SetPoint("TOPLEFT", 1, -1)
            b:SetDispelTypeText(letter, { customDispelTextMap = DISPEL_LETTERS })
        end
    end
    if b.SetTooltipAnchorPoint then b:SetTooltipAnchorPoint("ANCHOR_BOTTOMRIGHT") end
    -- (14.0) Starcut: cut corners, the time on its plate; a debuff's own colored edge is cut to match
    if ns.StarcutAura then
        ns:StarcutAura(b, { icon = icon, cooldown = (ok and cd) or nil, count = count, frames = true, gameEdge = rawget(b, "suiDispelEdge"),
                            borderOff = rawget(b, "suiDispelEdge") ~= nil })
    end
end
local function GameAuraButton(row, debuff)
    return function(b) pcall(DressGameAura, row, debuff, b) end           -- (the game is making its button: never break that)
end
-- The row's game container, made the first time it is needed (out of combat, locked clients only).
local function GameAuras(row)
    if row.suiGame ~= nil then return row.suiGame or nil end
    if not ns.aurasLocked or InCombatLockdown() then return nil end
    row.suiGame = false
    local ok, c = pcall(CreateFrame, "AuraContainer", nil, row, "CustomAuraContainerTemplate")
    if not ok or type(c) ~= "table" or not c.AddAuraGroup then return nil end
    c:Hide()
    local made = pcall(function()
        c:SetUnit(row.unitFrame.realUnit or row.unitFrame.unit)
        c:AddAuraGroup("debuffs", "HARMFUL", { initializeFrame = GameAuraButton(row, true) })
        c:AddAuraGroup("buffs", "HELPFUL", { initializeFrame = GameAuraButton(row, false) })
    end)
    if not made then return nil end
    row.suiGame = c
    return c
end
-- The aura designer's settings on the container: what shows, only yours, how many, how big, which way.
local function GameAurasLayout(row, d, side)
    if not ns.aurasLocked then return end
    if InCombatLockdown() then row.suiGamePending = true return end
    row.suiGamePending = nil
    if d.show == "none" and row.suiGame == nil then return end           -- (made only once the frame shows auras)
    local c = GameAuras(row)
    if not c then return end
    pcall(function()
        local dirs = AnchorUtil and AnchorUtil.FlowDirection
        local left, down = d.grow == "left", side == "below"
        local corner = (down and "TOP" or "BOTTOM") .. (left and "RIGHT" or "LEFT")
        c:ClearAllPoints()
        c:SetPoint(corner, row, corner, 0, 0)
        c:SetFlowLayoutAnchorPoint(corner)
        if dirs then c:SetFlowLayoutGrowthDirection(left and dirs.Left or dirs.Right, down and dirs.Down or dirs.Up) end
        local w = ns.SafeWidth(row)                         -- (14.5)
        if type(w) == "number" and w > d.size then c:SetFlowLayoutMaximumLineSize(w) end      -- (a long row wraps, away from the frame)
        local max = (d.show == "none") and 0 or d.max
        c:SetAuraGroupFilterString("debuffs", d.mine and "HARMFUL|PLAYER" or "HARMFUL")
        for key, on in pairs({ debuffs = d.show == "both" or d.show == "debuffs", buffs = d.show == "both" or d.show == "buffs" }) do
            c:SetAuraGroupLayout(key, { elementSpacing = 3, lineSpacing = 3, groupSpacing = 3, elementWidth = d.size, elementHeight = d.size })
            c:SetAuraGroupMaxFrameCount(key, max)
            c:SetAuraGroupEnabled(key, on)
            for i = 1, c:GetAuraGroupFrameCount(key) do        -- buttons made before: the new size
                local b = c:GetAuraGroupFrame(key, i)
                if b then b:SetSize(d.size, d.size) end
            end
        end
    end)
end

local function AuraRowLayout(row)
    local f = row.unitFrame
    local d = ns.AuraDesign(row.kind)
    row.size, row.max = d.size, (d.show == "none") and 0 or d.max
    row:ClearAllPoints()
    row:SetHeight(d.size)
    local pad = 6
    local side = d.side
    local sc = ns.StarcutFrames(f)
    if sc then
        local saved = type(ns.db.auraDesign) == "table" and type(ns.db.auraDesign[row.kind]) == "table" and ns.db.auraDesign[row.kind].side
        if not saved then side = "below" end                         -- (no side chosen yet)
        if side == "above" and f.opt.stars then pad = pad + 20 end     -- (above the name)
        if side == "below" and f.cast then pad = pad + 6 end           -- (Starcut's cast bar sits a little lower)
    end
    if side == "below" then
        row:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 0, -(pad + ((row.kind ~= "player" and f.cast) and 22 or 0)))
        row:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", 0, -(pad + ((row.kind ~= "player" and f.cast) and 22 or 0)))
    else
        row:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 0, pad)
        row:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", 0, pad)
    end
    for i, b in ipairs(row.buttons) do
        local point, x = ns.AuraSlot(i, d.size, d.grow)
        b:SetSize(d.size, d.size)
        b:ClearAllPoints()
        b:SetPoint(point, row, point, x, 0)
    end
    row.grow, row.side, row.gridSig = d.grow, side, nil      -- (14.0: the icons are placed again, wrapping, as they fill)
    GameAurasLayout(row, d, side)
end
local function AuraButton(row, i)
    local b = CreateFrame("Frame", nil, row)
    local d = ns.AuraDesign(row.kind)
    local point, x = ns.AuraSlot(i, d.size, d.grow)
    b:SetSize(d.size, d.size)
    b:SetPoint(point, row, point, x, 0)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints()
    b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local ok, cd = pcall(CreateFrame, "Cooldown", nil, b, "CooldownFrameTemplate")
    if ok and cd then
        cd:SetAllPoints()
        -- a buff or debuff starts in full color and darkens as it runs out (the other way round is
        -- for an ability coming off cooldown)
        if cd.SetReverse then cd:SetReverse(true) end
        if cd.SetHideCountdownNumbers then cd:SetHideCountdownNumbers(true) end
        b.cd = cd
    end
    b.count = Text(b, 10, "RIGHT")
    ns:NumberFont(b.count)                                   -- (14.0: themeNumbers)
    b.count:SetPoint("BOTTOMRIGHT", 1, 0)
    b.kind = Text(b, 9, "LEFT")                       -- color-blind aid: M / C / P / D for the debuff type
    b.kind:SetPoint("TOPLEFT", 1, -1)
    ns:AddBorder(b, 0, 0, 0, 1)
    b:EnableMouse(true)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT")
        if not pcall(GameTooltip.SetUnitAura, GameTooltip, row.unitFrame.unit, self.index, self.filter) then GameTooltip:Hide() return end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    row.buttons[i] = b
    if ns.StarcutAura then ns:StarcutAura(b, { icon = b.icon, cooldown = b.cd, count = b.count, frames = true }) end     -- (14.0)
    return b
end

local function UpdateAuras(f, newUnit)
    local row = f.auras
    if not row then return end
    local game = row.suiGame
    if game and (auraFight or InCombatLockdown()) then     -- a fight on a locked client: the game's container shows them
        for i = 1, #row.buttons do row.buttons[i]:Hide() end
        if not row.suiGameOn then row.suiGameOn = true; game:Show() end
        if newUnit then pcall(game.UpdateAllAuras, game) end      -- (a new target: it doesn't notice by itself)
        return
    elseif game and row.suiGameOn then
        row.suiGameOn = nil
        game:Hide()
    end
    local n = 0
    local get = ns.GetAura
    local sizes = rawget(row, "sizes") or {}
    row.sizes = sizes
    local foe = ns.Yes(UnitCanAttack("player", f.unit))
    local function add(filter, debuff)
        local list = {}                                      -- (16.0) gathered first, so they can be ordered by role (auraRole16, Frames16C.lua)
        local cap = ns.db.auraRole16 and 40 or (row.max - n)   -- (not ordered: no more asked for than the row shows, as before)
        for i = 1, 40 do
            if #list >= cap then break end
            local a = get(f.unit, i, filter)
            if not a then break end
            if not ns.AuraBlocked(a.name) then list[#list + 1] = { i, a } end
        end
        if ns.AuraRoleSort then ns.AuraRoleSort(list, debuff, f.unit, get) end
        for _, e in ipairs(list) do
            if n >= row.max then return end
            local i, a = e[1], e[2]
            do
            n = n + 1
            local b = row.buttons[n] or AuraButton(row, n)
            b.index, b.filter = i, filter
            pcall(b.icon.SetTexture, b.icon, a.icon)
            if b.cd then ns.UpdateAuraCooldown(b.cd, a.expirationTime, a.duration) end
            local apps = a.applications
            if not Secret(apps) and type(apps) == "number" and apps > 1 then b.count:SetText(apps) else b.count:SetText("") end
            b.kind:SetText((debuff and ns.db.colorblind) and ns:DispelLetter(a.dispelName) or "")
            local mine = debuff and ns.db.auraFilter and f.unit ~= "player" and ns.Is(a.isFromPlayerOrPlayerPet, true)
            if mine then
                ns:Paint(b.suiBorder, "SetBackdropBorderColor", "@accent", 1)          -- your own debuff: rimmed in the accent color
            else
                ns:Unpaint(b.suiBorder, "SetBackdropBorderColor")
                if debuff then b.suiBorder:SetBackdropBorderColor(ns:DebuffColor(a.dispelName))
                else b.suiBorder:SetBackdropBorderColor(0, 0, 0, 1) end
            end
            -- (14.0) Starcut: the cut rim in the same color, the time's plate, the count's diamond; a boss's debuff larger and crowned
            sizes[n] = math.floor((row.size or 22) * (ns.AuraScale and ns.AuraScale(a, debuff, true) or 1) + 0.5)
            if ns.StarcutAuraLook then ns.StarcutAuraLook(b, a, debuff, mine, foe) end
            b:Show()
            end
        end
    end
    local d = ns.AuraDesign(row.kind)
    row.max = (d.show == "none") and 0 or d.max
    if get and UnitExists(f.unit) and row.max > 0 then
        if d.show == "both" or d.show == "debuffs" then add(d.mine and "HARMFUL|PLAYER" or "HARMFUL", true) end
        if d.show == "both" or d.show == "buffs" then add("HELPFUL", false) end
    end
    for i = n + 1, #row.buttons do row.buttons[i]:Hide() end
    if ns.AuraRowPlace then ns.AuraRowPlace(row, n, rawget(row, "grow") or d.grow, rawget(row, "side") or d.side) end     -- (14.0: a long row wraps)
end

-- Cast bar (target / focus) -----------------------------------------------------------------
-- (14.5) Whether a cast can be interrupted, marked on the bar: one you cannot is washed gray, one you can has a
-- bright line under it. The game may hide the answer in a fight; then it sets the two alphas itself.
function ns.CastLockAlphas(locked)
    if Secret(locked) then return nil end
    if locked then return 0.75, 0 end
    return 0, 1
end
local function CastLockMarks(bar, locked)
    local wash, line = rawget(bar, "lockWash"), rawget(bar, "kickLine")
    if not wash then
        wash = bar:CreateTexture(nil, "ARTWORK", nil, 4)
        wash:SetAllPoints(); wash:SetTexture(ns.FLAT); wash:SetVertexColor(0.42, 0.42, 0.47, 1); wash:SetAlpha(0)
        line = bar:CreateTexture(nil, "OVERLAY", nil, 5)
        line:SetTexture(ns.FLAT); line:SetHeight(2); line:SetAlpha(0)
        line:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, -1); line:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", 0, -1)
        bar.lockWash, bar.kickLine = wash, line
        if type(bar.scAlso) == "table" then table.insert(bar.scAlso, wash) end
    end
    line:SetVertexColor(ns:Signal("good"))
    local a, b = ns.CastLockAlphas(locked)
    if a then wash:SetAlpha(a); line:SetAlpha(b); return end
    if not (wash.SetAlphaFromBoolean and pcall(wash.SetAlphaFromBoolean, wash, locked, 0.75, 0)) then wash:SetAlpha(0) end
    if not (line.SetAlphaFromBoolean and pcall(line.SetAlphaFromBoolean, line, locked, 0, 1)) then line:SetAlpha(0) end
end
local function CastCheck(f)
    if f.cast and f.cast.showcase == true then return end
    local bar = f.cast
    if not bar or bar.preview then return end
    local unit = f.unit
    local name, _, texture, startMS, endMS, _, _, locked = UnitCastingInfo(unit)
    local channel = false
    if not Secret(name) and name == nil then
        name, _, texture, startMS, endMS, _, locked = UnitChannelInfo(unit)
        channel = true
    end
    if not Secret(name) and name == nil then
        bar.active = false
        bar:Hide()
        return
    end
    if unit ~= "player" then pcall(CastLockMarks, bar, locked) end
    pcall(function() bar:SetMinMaxValues(startMS, endMS) end)
    bar.text:SetText(name)
    pcall(bar.icon.SetTexture, bar.icon, texture)
    local a = ns.theme.accent
    local a2 = ns.theme.accent2 or { 0.35, 0.85, 0.45 }                -- (14.0) a channel in the accent's partner
    if channel then bar:SetStatusBarColor(a2[1], a2[2], a2[3]) else bar:SetStatusBarColor(a[1], a[2], a[3]) end
    if bar.sc then ScTint(bar, 0.55) end
    -- remember the end time only when the client lets us read it (used as a safety net)
    bar.endsAt = (not Secret(endMS) and endMS) and (endMS / 1000) or nil
    bar.active = true
    bar:Show()
end

-- Screenshot mode (/fgui showcase): a frame shows made-up data and stops listening to its unit until
-- the mode ends. d = { name, level, levelColor, class (for color and picture), color {r,g,b},
-- hp, pp, powerColor {r,g,b}, cast = { name, icon, done } }.
local CLASS_FALLBACK = { WARRIOR = { 0.78, 0.61, 0.43 }, PALADIN = { 0.96, 0.55, 0.73 }, HUNTER = { 0.67, 0.83, 0.45 }, ROGUE = { 1, 0.96, 0.41 },
                         PRIEST = { 1, 1, 1 }, SHAMAN = { 0, 0.44, 0.87 }, MAGE = { 0.25, 0.78, 0.92 }, WARLOCK = { 0.53, 0.53, 0.93 }, DRUID = { 1, 0.49, 0.04 } }
function ns.UnitFrameSample(f, d)
    if not d then
        f.showcase = nil
        if f.cast and f.cast.showcase == true then f.cast.showcase = nil; f.cast.active = false; f.cast:Hide() end
        return
    end
    f.showcase = true
    local c = d.color
    if not c and d.class then
        local rc = RAID_CLASS_COLORS and RAID_CLASS_COLORS[d.class]
        c = rc and { rc.r, rc.g, rc.b } or CLASS_FALLBACK[d.class] or { 0.2, 0.6, 1 }
    end
    c = c or { 0.2, 0.6, 1 }
    f.health:SetMinMaxValues(0, 100); f.health:SetValue(d.hp or 100)
    f.health:SetStatusBarColor(ns.ThemeBar(c[1], c[2], c[3]))
    if f.health.sc then ScTint(f.health, 0.5) end
    if f.pct then f.pct:SetText((d.hp or 100) .. "%") end
    if f.power then
        local pc = d.powerColor or { 0.25, 0.5, 1 }
        f.power:SetMinMaxValues(0, 100); f.power:SetValue(d.pp or 0)
        f.power:SetStatusBarColor(ns.ThemeBar(pc[1], pc[2], pc[3]))
        if f.power.sc then ScTint(f.power, 0.6) end
        if f.ppct then f.ppct:SetText(d.pp and (d.pp .. "%") or "") end
    end
    if f.name then f.name:SetText(d.name or ""); ns.PlainText(f.name) end
    if f.level then
        f.level:SetText(d.level or "")
        local lc = d.levelColor or { 1, 0.82, 0 }
        f.level:SetTextColor(lc[1], lc[2], lc[3])
    end
    if f.scNameMax then ScNameFit(f) end
    local p = f.portrait
    if p and p:IsShown() then                                      -- a class picture, or the one given
        p.model:Hide(); if p.emblem then p.emblem:Hide() end
        if d.class and CLASS_ICON_TCOORDS and CLASS_ICON_TCOORDS[d.class] then
            p.tex:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
            local t = CLASS_ICON_TCOORDS[d.class]
            p.tex:SetTexCoord(t[1], t[2], t[3], t[4])
        elseif d.icon then
            p.tex:SetTexture(d.icon); p.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        end
        p.tex:SetVertexColor(1, 1, 1); p.tex:Show()
    end
    if f.cast then
        if d.cast then
            f.cast.showcase = true; f.cast.preview = true
            f.cast:SetMinMaxValues(0, 100); f.cast:SetValue(d.cast.done or 60)
            f.cast.text:SetText(d.cast.name); f.cast.icon:SetTexture(d.cast.icon or 136243)
            f.cast:SetStatusBarColor(0.95, 0.55, 0.2)
            f.cast:Show()
        else
            f.cast.showcase = nil; f.cast:Hide()
        end
    end
end

local UpdateAll
function UpdateAll(f)
    if f.showcase == true or not UnitExists(f.unit) then return end
    -- each step on its own: if the client refuses one read, the rest still update
    pcall(UpdateHealth, f)
    pcall(UpdatePower, f)
    pcall(UpdateInfo, f)
    pcall(UpdatePortrait, f)
    pcall(UpdateAuras, f, true)
    pcall(UpdateStatus, f)
    pcall(CastCheck, f)
end
ns.UnitFrameUpdate = UpdateAll                                 -- (screenshot mode hands a frame back to its unit)

------------------------------------------------------------------------------------------
-- Layout (portrait side / hidden)
------------------------------------------------------------------------------------------
local function Layout(f)
    local want = ns.StarcutFrames(f)
    local switched = f.scStyleWas ~= nil and f.scStyleWas ~= want
    f.scStyleWas = want
    if want then
        if switched then pcall(ns.ApplyDesign, f) end         -- (the name moves above the bars, the target's text to its left)
        f.scLaidOut = true
        return ScLayout(f)
    end
    ClassicRestore(f)
    if switched then pcall(ns.ApplyDesign, f) end
    local o = f.opt
    local style = ns.db.ufPortrait or "3D"
    local h = f:GetHeight()   -- (plain: our own unit frame)
    local left, right = 1, -1
    if f.portrait then
        f.portrait:SetSize(h, h)
        if style == "OFF" or f.portraitOff or o.scPortraitOnly then          -- (14.0: a small frame's diamond is Starcut's only)
            f.portrait:Hide()
        else
            f.portrait:Show()
            f.portrait:ClearAllPoints()
            if o.portrait == "RIGHT" then
                f.portrait:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
                right = -(h + 1)
            else
                f.portrait:SetPoint("TOPLEFT", f, "TOPLEFT", 0, 0)
                left = h + 1
            end
        end
    end
    local ph = o.power or 0
    f.health:ClearAllPoints()
    f.health:SetPoint("TOPLEFT", f, "TOPLEFT", left, -1)
    f.health:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", right, 1 + (ph > 0 and (ph + 1) or 0))
    if f.power and ph <= 0 then f.power:Hide() elseif f.power then f.power:Show() end
    if f.power and ph > 0 then
        f.power:ClearAllPoints()
        f.power:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", left, 1)
        f.power:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", right, 1)
        f.power:SetHeight(ph)
    end
end

------------------------------------------------------------------------------------------
-- Building one frame
------------------------------------------------------------------------------------------
local UNIT_EVENTS = {
    "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_POWER_UPDATE", "UNIT_MAXPOWER", "UNIT_DISPLAYPOWER",
    "UNIT_NAME_UPDATE", "UNIT_LEVEL", "UNIT_FACTION", "UNIT_CONNECTION",
    "UNIT_PORTRAIT_UPDATE", "UNIT_MODEL_CHANGED", "UNIT_AURA",
    "UNIT_THREAT_SITUATION_UPDATE", "UNIT_THREAT_LIST_UPDATE", "UNIT_FLAGS",    -- (14.0: the diamond's threat light and combat echo)
}
local CAST_EVENTS = {
    "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED",
    "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP", "UNIT_SPELLCAST_CHANNEL_UPDATE",
    "UNIT_SPELLCAST_INTERRUPTIBLE", "UNIT_SPELLCAST_NOT_INTERRUPTIBLE",     -- (14.5: the cast's interruptible mark)
}

local function OnEvent(self, event, _, ...)
    if event == "UNIT_HEALTH" or event == "UNIT_MAXHEALTH" or event == "UNIT_CONNECTION" then
        UpdateHealth(self)
    elseif event == "UNIT_POWER_UPDATE" or event == "UNIT_MAXPOWER" or event == "UNIT_DISPLAYPOWER" then
        UpdatePower(self)
        if self.combo then self.combo.Update() end
    elseif event == "UNIT_AURA" then
        UpdateAuras(self)
    elseif event == "UNIT_COMBAT" then
        if self.flash and ns.db.hitFlash then self.flash(...) end
    elseif event == "UNIT_PORTRAIT_UPDATE" or event == "UNIT_MODEL_CHANGED" then
        UpdatePortrait(self)
    elseif event:find("^UNIT_SPELLCAST") then
        CastCheck(self)
    elseif event == "UNIT_THREAT_SITUATION_UPDATE" or event == "UNIT_THREAT_LIST_UPDATE" then
        if self.scParts then ScThreat(self) end
    elseif event == "UNIT_FLAGS" then
        if self.scParts then ScCombat(self) end
    elseif event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" or event == "PLAYER_UPDATE_RESTING" then
        UpdateStatus(self)
    elseif event == "RAID_TARGET_UPDATE" or event == "PARTY_LEADER_CHANGED" or event == "UNIT_NAME_UPDATE"
        or event == "UNIT_LEVEL" or event == "UNIT_FACTION" then
        UpdateInfo(self)
    else
        UpdateAll(self)       -- target / focus / pet / roster changed, entering world
    end
end

------------------------------------------------------------------------------------------
-- Frame designer (11.0): each frame's own size, power bar height, portrait side, text size, and
-- where its name and health text sit, from the Bars and frames tab. Saved as ns.db.ufDesign[key];
-- anything not set there stays as the frame was made.
------------------------------------------------------------------------------------------
ns.DESIGN_FRAMES = {
    { key = "Player", label = "Player frame" }, { key = "Target", label = "Target frame" },
    { key = "TargetTarget", label = "Target's target" }, { key = "Focus", label = "Focus frame" },
    { key = "FocusTarget", label = "Focus's target frame" }, { key = "Pet", label = "Pet frame" },
}
function ns.FrameDesign(key)
    local all = ns.db and ns.db.ufDesign
    local d = type(all) == "table" and all[key]
    return type(d) == "table" and d or {}
end
function ns.ApplyDesign(f)
    if type(f) ~= "table" or not f.designKey or not f.baseOpt then return false end
    local d, o, base = ns.FrameDesign(f.designKey), f.opt, f.baseOpt
    if not InCombatLockdown() and (d.w or d.h) then f:SetSize(d.w or f:GetWidth(), d.h or f:GetHeight()) end
    if f.power then o.power = (d.power ~= nil) and math.max(0, math.min(20, tonumber(d.power) or 0)) or base.power end
    if f.portrait then
        f.portraitOff = (d.portrait == "OFF")
        o.portrait = (d.portrait == "LEFT" or d.portrait == "RIGHT") and d.portrait or base.portrait
    end
    local size = math.max(8, math.min(22, tonumber(d.font) or base.font))
    local layer = f.textLayer
    if f.name and layer and ns.StarcutFrames(f) and f.opt.stars then
        ns:Font(f.name, size)
        ScName(f, f.opt.portrait == "RIGHT", d)
    elseif f.name and layer then
        ns:Font(f.name, size)
        f.name.suiOverWorld = nil; ns.PlainText(f.name)          -- (14.0) back on the bar: dark on a light theme
        if f.level then f.level.suiOverWorld = nil end
        f.name:ClearAllPoints()
        local where = d.name or "LEFT"
        f.name:SetAlpha(where == "OFF" and 0 or 1)
        if where == "CENTER" then
            f.name:SetPoint("CENTER", layer, "CENTER", 0, 0)
            f.name:SetWidth(math.max(40, (f:GetWidth() or 120) - 70))
            f.name:SetJustifyH("CENTER")
        else
            f.name:SetJustifyH("LEFT")
            local edge = ns.StarcutFrames(f) and 14 or 6              -- (Starcut: clear of the bar's points)
            if f.level then f.name:SetPoint("LEFT", f.level, "RIGHT", 4, 0) else f.name:SetPoint("LEFT", layer, "LEFT", edge, 0) end
            local right = (d.health or "RIGHT") == "RIGHT" and (f.ppctInline and f.ppct or f.pct) or nil
            if right then f.name:SetPoint("RIGHT", right, "LEFT", -6, 0) else f.name:SetPoint("RIGHT", layer, "RIGHT", -edge, 0) end
        end
    end
    if f.pct and layer then
        ns:Font(f.pct, size)
        f.pct:ClearAllPoints()
        local where = d.health or ((ns.StarcutFrames(f) and f.opt.portrait == "RIGHT") and "LEFT") or "RIGHT"
        f.pct:SetAlpha(where == "OFF" and 0 or 1)
        local inset = ns.StarcutFrames(f) and 16 or 6                 -- (Starcut: clear of the bar's points)
        if where == "CENTER" then f.pct:SetPoint("CENTER", layer, "CENTER", 0, 0); f.pct:SetJustifyH("CENTER")
        elseif where == "LEFT" then f.pct:SetPoint("LEFT", layer, "LEFT", inset, 0); f.pct:SetJustifyH("LEFT")
        else f.pct:SetPoint("RIGHT", layer, "RIGHT", -inset, 0); f.pct:SetJustifyH("RIGHT") end
    end
    return true
end

local function CreateUnit(key, unit, w, h, opt)
    local th = ns.theme
    local f = CreateFrame("Button", "FantasyGlassUI_" .. key, UIParent, "SecureUnitButtonTemplate")
    f:SetSize(w, h)
    f.unit, f.realUnit, f.opt = unit, unit, opt
    f.suiFontPart = "frames"                                  -- (15.0, idea 126) the unit frames' own lettering (ns.FontPartFace)
    f:SetAttribute("unit", unit)
    f:SetAttribute("*type1", "target")
    f:SetAttribute("*type2", "togglemenu")
    f:RegisterForClicks("AnyUp")

    f.bg = f:CreateTexture(nil, "BACKGROUND")
    f.bg:SetAllPoints()
    f.bg:SetTexture(ns.FLAT)
    ns:Paint(f.bg, "SetVertexColor", "bg4", 0.92)
    ns:AddBorder(f, 0, 0, 0, 1)

    f.health = NewBar(f)
    if (opt.power or 0) > 0 then f.power = NewBar(f) end
    f.health.scKind = ns.StarcutKind and ns.StarcutKind(f) or nil   -- (14.0: its bars follow the frame's own Starcut switch)
    if f.power then f.power.scKind = f.health.scKind end
    do                                                       -- (14.0) the low-health wash, cut with the bar under Starcut
        local t = f.health:CreateTexture(nil, "ARTWORK", nil, 3)
        t:SetAllPoints(); t:SetTexture(ns.FLAT); t:Hide()
        f.lowTint = t
        f.health.scAlso = rawget(f.health, "scAlso") or {}
        table.insert(f.health.scAlso, t)
    end

    if opt.portrait then
        local p = CreateFrame("Frame", nil, f)
        p:SetSize(h, h)
        p.bg = p:CreateTexture(nil, "BACKGROUND")
        p.bg:SetAllPoints()
        p.bg:SetTexture(ns.FLAT)
        ns:Paint(p.bg, "SetVertexColor", "bg", 1)
        p.tex = p:CreateTexture(nil, "ARTWORK")
        p.tex:SetPoint("TOPLEFT", 1, -1)
        p.tex:SetPoint("BOTTOMRIGHT", -1, 1)
        p.model = CreateFrame("PlayerModel", nil, p)
        p.model:SetPoint("TOPLEFT", 1, -1)
        p.model:SetPoint("BOTTOMRIGHT", -1, 1)
        -- hairline between portrait and bars, in the accent color
        local sep = p:CreateTexture(nil, "OVERLAY")
        sep:SetTexture(ns.FLAT)
        ns:Paint(sep, "SetVertexColor", "@accent", 0.9)
        sep:SetWidth(1)
        if opt.portrait == "RIGHT" then
            sep:SetPoint("TOPLEFT", p, "TOPLEFT", 0, 0); sep:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", 0, 0)
        else
            sep:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, 0); sep:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", 0, 0)
        end
        p.sep = sep
        f.portrait = p
    end

    -- text sits on its own layer above bars and model
    local layer = CreateFrame("Frame", nil, f)
    f.textLayer = layer
    layer:SetAllPoints(f.health)
    layer:SetFrameLevel(f:GetFrameLevel() + 6)
    if opt.ornate then f.corners = ns:Corners(layer, f, opt.ornate, -3) end     -- gold filigree hugging the frame's corners
    local fs = opt.font or 12
    f.pct = Text(layer, fs, "RIGHT")
    ns.PlainText(f.pct)                                      -- (14.0) the words over the bars: dark on a light theme
    ns:NumberFont(f.pct)                                     -- (14.0: themeNumbers, the theme's number face)
    f.pct:SetPoint("RIGHT", layer, "RIGHT", -6, 0)
    if f.power then
        if (opt.power or 0) >= 8 then                        -- a power bar tall enough to carry the text itself
            f.ppct = Text(layer, 9, "RIGHT")
            ns:NumberFont(f.ppct)
            f.ppct:SetPoint("RIGHT", f.power, "RIGHT", -4, 0)
            ns.PlainText(f.ppct)                                  -- (14.0: white, or the theme's dark words on a light theme)
        else                                                 -- a thin bar: the text sits left of the health text instead,
            f.ppct = Text(layer, math.max(9, fs - 2), "RIGHT")   -- in the resource's own color so the two can be told apart
            ns:NumberFont(f.ppct)
            f.ppct:SetPoint("RIGHT", f.pct, "LEFT", -6, 0)
            f.ppctInline = true
        end
        f.ppctInlineBase = f.ppctInline
        ns.PlainShadow(f.ppct)                               -- readable on any color (14.0: a light theme's pale one, and it follows a theme switch)
    end
    local anchor, ax = layer, 6
    if opt.level then
        f.level = Text(layer, fs - 1, "LEFT")
        f.level:SetPoint("LEFT", layer, "LEFT", 6, 0)
        ns.PlainText(f.level, true)                          -- (14.0) gold, deepened on a light theme
        anchor, ax = f.level, 4
    end
    f.name = Text(layer, fs, "LEFT")
    ns.PlainText(f.name)
    if anchor == layer then f.name:SetPoint("LEFT", layer, "LEFT", ax, 0) else f.name:SetPoint("LEFT", anchor, "RIGHT", ax, 0) end
    f.name:SetPoint("RIGHT", f.ppctInline and f.ppct or f.pct, "LEFT", -6, 0)      -- the name gives way to whatever is at its right
    if ns.FillWords then                                     -- (14.5) the words read on any bar color: a pale class or energy bar too (AccessMore145.lua)
        ns.FillWords(f.health, { f.pct, { fs = f.name, skip = function() return rawget(f.name, "suiOverWorld") end } })
        if f.power and f.ppct then ns.FillWords(f.power, { { fs = f.ppct, firm = true, skip = function() return f.ppctInline end } }) end
    end
    if ns.HaloNumber then                                    -- (16.0) numbers over the bars: white with an outline, the combat number size
        ns.HaloNumber(f.pct)
        if f.ppct then ns.HaloNumber(f.ppct, f.ppctInline and true or false) end
    end

    f.raidIcon = layer:CreateTexture(nil, "OVERLAY")
    f.raidIcon:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
    f.raidIcon:SetSize(16, 16)
    f.raidIcon:SetPoint("CENTER", f, "TOP", 0, 0)
    f.raidIcon:Hide()

    if opt.leader then
        f.leader = layer:CreateTexture(nil, "OVERLAY")
        f.leader:SetTexture("Interface\\GroupFrame\\UI-Group-LeaderIcon")
        f.leader:SetSize(12, 12)
        f.leader:SetPoint("CENTER", f, "TOPLEFT", 8, 0)
        f.leader:Hide()
    end

    if opt.status then
        f.combat = layer:CreateTexture(nil, "OVERLAY")
        f.combat:SetTexture(ns.FLAT)
        f.combat:SetVertexColor(1, 0.2, 0.2, 1)
        f.combat:SetHeight(2)
        f.combat:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 0, 1)
        f.combat:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", 0, 1)
        f.combat:Hide()
        f.rest = Text(layer, 10, "RIGHT")
        f.rest:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", -2, 3)
        f.rest:SetText("|cffffd100" .. ns:Tr("Resting") .. "|r")
        f.rest:Hide()
    end

    if opt.cast then
        local bar = NewBar(f)
        bar:SetHeight(14)
        bar:SetPoint("TOPLEFT", f, "BOTTOMLEFT", 16, -5)
        bar:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", 0, -5)
        ns:AddBorder(bar, 0, 0, 0, 1)
        bar.icon = bar:CreateTexture(nil, "ARTWORK")
        bar.icon:SetSize(14, 14)
        bar.icon:SetPoint("RIGHT", bar, "LEFT", -2, 0)
        bar.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        bar.text = Text(bar, 10, "LEFT")
        ns.PlainText(bar.text)
        bar.text:SetPoint("LEFT", 4, 0)
        bar.text:SetPoint("RIGHT", -4, 0)
        if ns.FillWords then ns.FillWords(bar, { bar.text }) end      -- (14.5) readable on an orange or pale accent cast
        bar:Hide()
        bar:SetScript("OnUpdate", ns:Guard("Cast bars", function(self)
            if self.preview then                       -- sample cast that loops while previewing
                self:SetMinMaxValues(0, 2.5)
                self:SetValue(GetTime() % 2.5)
                return
            end
            if not self.active then return end
            local now = GetTime()
            self:SetValue(now * 1000)
            if self.endsAt and now > self.endsAt + 0.3 then self.active = false; self:Hide() end
        end))
        f.cast = bar
    end

    if opt.auraKind then
        local row = CreateFrame("Frame", nil, f)
        row.kind, row.buttons, row.unitFrame = opt.auraKind, {}, f
        row:SetSize(w, 22)
        f.auras = row
        AuraRowLayout(row)
    end

    f:SetScript("OnEnter", function(self)
        if GameTooltip_SetDefaultAnchor then GameTooltip_SetDefaultAnchor(GameTooltip, self)
        else GameTooltip:SetOwner(self, "ANCHOR_BOTTOMRIGHT") end
        GameTooltip:SetUnit(self.unit)
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function() GameTooltip:Hide() end)

    for _, e in ipairs(UNIT_EVENTS) do pcall(f.RegisterUnitEvent, f, e, unit) end
    if opt.flash then
        local flash = ns:Flasher(f.health)
        f.flash = function(action, descriptor)            -- red on a critical hit taken, green on a critical heal
            pcall(function()
                if descriptor ~= "CRITICAL" and descriptor ~= "CRUSHING" then return end
                if not ns:Motion() then return end
                if action == "WOUND" then flash(ns:Signal("bad")) elseif action == "HEAL" then flash(ns:Signal("good")) end
            end)
        end
        pcall(f.RegisterUnitEvent, f, "UNIT_COMBAT", unit)
    end
    if opt.cast then
        for _, e in ipairs(CAST_EVENTS) do pcall(f.RegisterUnitEvent, f, e, unit) end
    end
    f:RegisterEvent("PLAYER_ENTERING_WORLD")
    f:RegisterEvent("RAID_TARGET_UPDATE")
    for _, e in ipairs(opt.events or {}) do pcall(f.RegisterEvent, f, e) end
    f:SetScript("OnEvent", ns:Guard("Unit frames", OnEvent))
    f:SetScript("OnShow", ns:Guard("Unit frames", UpdateAll))

    f.designKey = key
    f.baseOpt = { power = opt.power or 0, portrait = opt.portrait, font = opt.font or 12, w = w, h = h }
    pcall(ns.ApplyDesign, f)
    Layout(f)
    frames[#frames + 1] = f
    if ns.RegisterClickCast then ns:RegisterClickCast(f) end
    return f
end

-- (14.0) Where the target's target sits when it has never been moved: right of the target, clear of the target's
-- diamond and its halo (Starcut puts an S-wide diamond 6 past the target's right edge), with a little gap.
function ns.ToTHomeX()
    local w, h = tonumber(ns.db.ufW) or 240, tonumber(ns.db.ufH) or 48
    local share = ns.StarcutDiamondShare and ns.StarcutDiamondShare() or 1
    local S = math.floor(h * 1.7 * (tonumber(share) or 1) + 0.5)
    local reach = 6 + S / 2 + S * 1.35 / 2                  -- (the halo is 1.35 times the diamond, around its centre)
    return 250 + w / 2 + reach + 12 + 60                   -- (the target's centre, its half width, the reach, a gap, half the ToT)
end

------------------------------------------------------------------------------------------
-- Module
------------------------------------------------------------------------------------------
ns:NewModule("unitFrames", function()
    local th = ns.theme

    local player = CreateUnit("Player", "player", ns.db.ufW, ns.db.ufH,
        { portrait = "LEFT", power = 8, font = 13, level = true, leader = true, status = true, ornate = 16, flash = true, auraKind = "player", stars = true,
          events = { "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_UPDATE_RESTING", "PARTY_LEADER_CHANGED" } })
    player:SetPoint("CENTER", UIParent, "CENTER", -250, -180)

    local target = CreateUnit("Target", "target", ns.db.ufW, ns.db.ufH,
        { portrait = "RIGHT", power = 8, font = 13, level = true, cast = true, auraKind = "target", ornate = 16, flash = true, stars = true,
          events = { "PLAYER_TARGET_CHANGED" } })
    target:SetPoint("CENTER", UIParent, "CENTER", 250, -180)
    player.sizeKey, target.sizeKey = "main", "main"
    ns.ufStarcutMain = { player = player, target = target }   -- (14.0: the facet light and gem moments, StarcutLight.lua)

    -- (14.0, Starcut ideas 35, 36 and 151) the target's target, the focus's target and the pet wear a small diamond
    -- too (under Starcut only: Classic keeps their plain bars); the frame designer can take each one off
    local tot = CreateUnit("TargetTarget", "targettarget", 120, 24, { font = 11, portrait = "RIGHT", scPortraitOnly = true })
    tot:SetPoint("CENTER", UIParent, "CENTER", ns.ToTHomeX(), -168)

    local focus = CreateUnit("Focus", "focus", 180, 34,
        { portrait = "LEFT", power = 5, font = 12, cast = true, ornate = 13, auraKind = "focus", events = { "PLAYER_FOCUS_CHANGED" } })
    focus:SetPoint("CENTER", UIParent, "CENTER", -430, -60)

    -- what your focus is targeting: a small frame like the target's target, under the focus frame
    local focusTarget
    if ns.db.ufFocusTarget then
        focusTarget = CreateUnit("FocusTarget", "focustarget", 120, 24, { font = 11, portrait = "RIGHT", scPortraitOnly = true })
        focusTarget:SetPoint("CENTER", UIParent, "CENTER", -400, -98)
    end
    ns.focusTargetFrame = focusTarget

    local pet = CreateUnit("Pet", "pet", 140, 26, { power = 4, font = 11, portrait = "LEFT", scPortraitOnly = true })
    pet:SetPoint("CENTER", UIParent, "CENTER", -200, -230)
    pcall(pet.RegisterUnitEvent, pet, "UNIT_PET", "player")

    for _, f in ipairs({ target, tot, focus, pet }) do RegisterUnitWatch(f) end
    if focusTarget then RegisterUnitWatch(focusTarget) end

    -- target-of-target (and the focus's target) get no events of their own: refresh them a few times a second
    local polled = { tot, focusTarget or false }
    ns:Every(0.25, "Target-of-target refresh", function()
        local started = ns.VisualProfileBegin and ns.VisualProfileBegin()
        for _, f in ipairs(polled) do
            if f and f:IsShown() then
                UpdateInfo(f); UpdateHealth(f)
                local key = ScVitalsKey(f.unit)                -- (14.0: a new unit there: its picture in the diamond)
                if key ~= f.scPictureKey then f.scPictureKey = key; pcall(UpdatePortrait, f) end
            end
        end
        if started and ns.VisualProfileEnd then ns.VisualProfileEnd("Target-of-target refresh", started) end
    end)

    -- Combo points: a five-segment bar that takes the raw value
    local _, class = UnitClass("player")
    if class == "ROGUE" or class == "DRUID" then
        local combo = NewBar(player)
        combo:SetHeight(6)
        combo:SetPoint("TOPLEFT", player, "BOTTOMLEFT", 0, -4)
        combo:SetPoint("TOPRIGHT", player, "BOTTOMRIGHT", 0, -4)
        combo:SetStatusBarColor(1, 0.75, 0.2)
        ns:AddBorder(combo, 0, 0, 0, 1)
        local ticks = {}
        for i = 1, 4 do
            local tick = combo:CreateTexture(nil, "OVERLAY")
            tick:SetTexture(ns.FLAT)
            tick:SetVertexColor(0, 0, 0, 1)
            tick:SetWidth(1)
            ticks[i] = tick
        end
        function combo.Ticks(w)                    -- re-space the dividers when the frame is resized
            for i, tick in ipairs(ticks) do
                tick:ClearAllPoints()
                tick:SetPoint("TOP", combo, "TOPLEFT", w * i / 5, 0)
                tick:SetPoint("BOTTOM", combo, "BOTTOMLEFT", w * i / 5, 0)
            end
        end
        combo.Ticks(ns.db.ufW)
        combo.Update = function()
            pcall(function()
                combo:SetMinMaxValues(0, 5)
                combo:SetValue(UnitPower("player", 4))
            end)
            if UnitPowerType("player") == 3 then combo:Show() else combo:Hide() end   -- energy users only
        end
        player.combo = combo
        combo.Update()
        Layout(player)                                        -- (so the combo bar takes the frame style too)
    end

    -- Party ------------------------------------------------------------------------------------
    local party = {}
    if ns.db.ufParty then
        for i = 1, 4 do
            local f = CreateUnit("Party" .. i, "party" .. i, ns.db.partyW, ns.db.partyH,
                { portrait = "LEFT", power = 5, font = 12, leader = true,
                  events = { "GROUP_ROSTER_UPDATE", "PARTY_LEADER_CHANGED" } })
            f:SetPoint("LEFT", UIParent, "LEFT", 30, 140 - (i - 1) * 56)
            -- shown for party members, hidden in raids (the raid frames take over there)
            f.sizeKey = "party"
            f.visDriver = "[group:raid] hide; [@party" .. i .. ",exists] show; hide"
            RegisterStateDriver(f, "visibility", f.visDriver)
            party[i] = f
            if ns.FrameBadgeSetup then ns.FrameBadgeSetup(f, "party", UpdateInfo) end     -- (14.0: role, ready check and the rest in diamonds)
        end
    end
    -- (15.5, idea 106) Party pets (ufPartyPets): a small frame for each party member's pet, beside their frame, shown
    -- while that pet is out (and not in a raid). Made with the party frames, so never in a fight.
    local partyPets = {}
    if ns.db.ufParty and ns.db.ufPartyPets then
        for i = 1, 4 do
            local f = CreateUnit("PartyPet" .. i, "partypet" .. i, 100, 20,
                { font = 10, events = { "UNIT_PET", "GROUP_ROSTER_UPDATE" } })
            f:SetPoint("LEFT", party[i], "RIGHT", 10, 0)
            f.visDriver = "[group:raid] hide; [@partypet" .. i .. ",exists] show; hide"
            RegisterStateDriver(f, "visibility", f.visDriver)
            partyPets[i] = f
        end
    end
    ns.partyPetFrames = partyPets

    -- Bosses -----------------------------------------------------------------------------------
    -- Up to five, stacked down the right side. Each appears when the game says that boss exists and
    -- goes when it doesn't, like the target frame; click one to target it.
    local boss = {}
    -- (15.0, idea 91) Compact (ufBossCompact): for fights with several bosses, slim frames (no power bar, a smaller
    -- name) closer together, so five fit where three did. Set as the frames are made, never in a fight.
    local compact = ns.db.ufBossCompact and true or false
    local bw, bh, bstep = 190, 30, 58
    if compact then bw, bh, bstep = 160, 20, 46 end
    if ns.db.ufBoss then
        for i = 1, 5 do
            local f = CreateUnit("Boss" .. i, "boss" .. i, bw, bh,
                { power = compact and 0 or 4, font = compact and 11 or 12, cast = true, level = not compact,
                  events = { "INSTANCE_ENCOUNTER_ENGAGE_UNIT", "UNIT_TARGETABLE_CHANGED", "UNIT_NAME_UPDATE" } })
            f:SetPoint("RIGHT", UIParent, "RIGHT", -110, 150 - (i - 1) * bstep)
            RegisterUnitWatch(f)
            boss[i] = f
        end
    end
    ns.bossFrames = boss

    -- Arena enemies (11.6) -----------------------------------------------------------------------
    -- Up to five, down the right side like the bosses: each appears while that enemy exists in the
    -- arena. Left-click targets, right-click sets focus. Their trinket, interrupt and dispel
    -- cooldowns are drawn beside them by Arena.lua.
    local arena = {}
    if ns.db.ufArena then
        for i = 1, 5 do
            local f = CreateUnit("Arena" .. i, "arena" .. i, 190, 34,
                { power = 4, font = 12, cast = true,
                  events = { "ARENA_OPPONENT_UPDATE", "UNIT_NAME_UPDATE", "PLAYER_ENTERING_WORLD" } })
            f:SetAttribute("*type2", "focus")
            f:SetPoint("RIGHT", UIParent, "RIGHT", -110, 230 - (i - 1) * 62)
            RegisterUnitWatch(f)
            arena[i] = f
        end
    end
    ns.arenaFrames = arena

    -- Put Blizzard's unit frames away (out of combat only; nothing is hooked) -------------------
    local function Park(frame, keepEvents)
        if type(frame) ~= "table" or not frame.SetParent then return end
        if not keepEvents and frame.UnregisterAllEvents then frame:UnregisterAllEvents() end
        frame:SetParent(ns.hidden)
    end
    local function ParkAll()
        Park(_G.PlayerFrame, true)      -- keeps its events so vehicle / class logic stays quiet but alive
        Park(_G.TargetFrame)
        Park(_G.FocusFrame)
        Park(_G.PetFrame)
        if ns.db.ufParty then
            local pf = _G.PartyFrame
            if type(pf) == "table" then
                for i = 1, 4 do Park(pf["MemberFrame" .. i]) end
                Park(pf)
            end
        end
        if ns.db.ufBoss then                              -- the game's boss frames, now that ours stand in for them
            for i = 1, 8 do Park(_G["Boss" .. i .. "TargetFrame"]) end
            Park(_G.BossTargetFrameContainer)
        end
        if ns.db.ufArena then                             -- the game's arena frames, now that ours stand in for them
            Park(_G.ArenaEnemyFramesContainer)
        end
        -- shaman totems live on Blizzard's player frame: bring them to ours
        local totems = _G.TotemFrame
        if type(totems) == "table" and totems.SetParent then
            pcall(function()
                totems:SetParent(player)
                totems:ClearAllPoints()
                totems:SetPoint("TOPLEFT", player, "BOTTOMLEFT", 0, -6)
            end)
        end
    end
    if InCombatLockdown() then
        local w = CreateFrame("Frame")
        w:RegisterEvent("PLAYER_REGEN_ENABLED")
        w:SetScript("OnEvent", ns:Guard("UnitFrames events", function(self) self:UnregisterAllEvents(); pcall(ParkAll) end))
    else
        ParkAll()
    end

    -- Movers -------------------------------------------------------------------------------------
    ns:RegisterMovable(player, "ufPlayer", "Player")
    ns:RegisterMovable(target, "ufTarget", "Target")
    ns:RegisterMovable(tot, "ufToT", "Target's target")
    ns:RegisterMovable(focus, "ufFocus", "Focus")
    if focusTarget then ns:RegisterMovable(focusTarget, "ufFocusTarget", "Focus's target") end
    ns:RegisterMovable(pet, "ufPet", "Pet")
    for i, f in ipairs(party) do ns:RegisterMovable(f, "ufParty" .. i, format(ns:Tr("Party %d"), i)) end
    for i, f in ipairs(boss) do ns:RegisterMovable(f, "ufBoss" .. i, format(ns:Tr("Boss %d"), i)) end
    for i, f in ipairs(arena) do ns:RegisterMovable(f, "ufArena" .. i, format(ns:Tr("Arena enemy %d"), i)) end

    -- Live refresh (portrait style changed in options)
    function ns:RefreshUnitFrames()
        if InCombatLockdown() then
            ns:Print("Portrait style will apply after combat or a /reload.")
            return
        end
        for _, f in ipairs(frames) do
            Layout(f)
            if f:IsShown() then UpdateAll(f) end
        end
    end

    -- Idle fade: with nothing targeted, out of combat and at full health, the player and pet frames dim
    local idleFrames = { player, pet }
    ns:Every(0.2, "Idle fade", function()
        local want = 1
        if ns.db.idleFade and not ns.previewing and not ns.moving and not InCombatLockdown() and not UnitExists("target") then
            local hp, max = UnitHealth("player"), UnitHealthMax("player")
            local casting = UnitCastingInfo("player")
            if not Secret(hp) and not Secret(max) and hp == max and not Secret(casting) and casting == nil then want = 0.4 end
        end
        for _, f in ipairs(idleFrames) do
            local cur = f:GetAlpha()
            if type(cur) == "number" and math.abs(cur - want) > 0.01 then
                f:SetAlpha(ns:Motion() and (cur + (want - cur) * 0.3) or want)      -- (Reduce motion: no slow dimming)
            end
        end
    end)

    -- the frame designer's changes, at once (sizes wait for the end of a fight)
    function ns:ApplyFrameDesign()
        local n = 0
        for _, f in ipairs(frames) do
            if f.designKey then
                pcall(ns.ApplyDesign, f)
                Layout(f)
                if not InCombatLockdown() then
                    if f.auras then f.auras:SetWidth(f:GetWidth()) end
                    if f.combo then f.combo.Ticks(f:GetWidth()) end      -- (the combo point dividers follow a new width)
                end
                if f:IsShown() then pcall(UpdateAll, f) end
                n = n + 1
            end
        end
        if InCombatLockdown() then ns.designPending = true end
        return n
    end
    ns.unitFrameList = frames
    -- the aura designer's changes, at once
    function ns:ApplyAuraDesign()
        local n = 0
        for _, f in ipairs(frames) do
            if f.auras then
                pcall(AuraRowLayout, f.auras)
                if f:IsShown() then pcall(UpdateAuras, f) end
                n = n + 1
            end
        end
        if ns.RefreshRaidAuras then pcall(ns.RefreshRaidAuras, ns) end
        if ns.RefreshPlateAuras then pcall(ns.RefreshPlateAuras, ns) end
        return n
    end
    -- A fight on a client that hides auras: the aura rows hand over to the game's containers, and take back
    -- at its end (with any designer change that had to wait).
    do
        local fight = CreateFrame("Frame")
        fight:RegisterEvent("PLAYER_REGEN_DISABLED")
        fight:RegisterEvent("PLAYER_REGEN_ENABLED")
        fight:SetScript("OnEvent", ns:Guard("Unit frames", function(_, event)
            auraFight = (event == "PLAYER_REGEN_DISABLED")
            if not ns.aurasLocked then return end
            for _, f in ipairs(frames) do
                if f.auras then
                    if not auraFight and f.auras.suiGamePending then pcall(AuraRowLayout, f.auras) end
                    pcall(UpdateAuras, f, auraFight)
                end
            end
        end))
    end
    do
        local later = CreateFrame("Frame")
        later:RegisterEvent("PLAYER_REGEN_ENABLED")
        later:SetScript("OnEvent", ns:Guard("UnitFrames events", function()
            if ns.designPending then ns.designPending = nil; ns:ApplyFrameDesign() end
            if ns.unitResizePending then ns:ResizeUnitFrames() end
            if ns.RunFrameStyleHooks then ns:RunFrameStyleHooks() end
        end))
    end
    -- Live resize (size sliders in /fgui layout)
    function ns:ResizeUnitFrames()
        if InCombatLockdown() then
            ns.unitResizePending = true
            ns:Print("Frame sizes will apply after combat or a /reload.")
            return false
        end
        ns.unitResizePending = nil
        for _, f in ipairs(frames) do
            local w, h
            if f.sizeKey == "main" then w, h = ns.db.ufW, ns.db.ufH
            elseif f.sizeKey == "party" then w, h = ns.db.partyW, ns.db.partyH end
            local d = f.designKey and ns.FrameDesign(f.designKey) or {}
            if d.w or d.h then w, h = d.w or w or f:GetWidth(), d.h or h or f:GetHeight() end
            if w then
                f:SetSize(w, h)
                if f.auras then f.auras:SetWidth(w) end
                if f.combo then f.combo.Ticks(w) end
                Layout(f)
                if f:IsShown() then UpdateAll(f) end
            end
        end
        return true
    end

    -- Preview (/fgui test): every frame shows you, with a sample cast, so it can be placed and sized
    ns:RegisterPreview(function(on)
        for _, f in ipairs(frames) do
            if f.realUnit ~= "player" then
                if on then
                    if f.visDriver then UnregisterStateDriver(f, "visibility") else UnregisterUnitWatch(f) end
                    f:SetAttribute("unit", "player")
                    f.unit = "player"
                    f:Show()
                    UpdateAll(f)
                    if f.cast then
                        f.cast.preview = true
                        f.cast.text:SetText(ns:Tr("Sample Spell"))
                        f.cast.icon:SetTexture(136243)
                        ns:Paint(f.cast, "SetStatusBarColor", "@accent")
                        f.cast:Show()
                    end
                else
                    if f.cast then f.cast.preview = nil; f.cast.active = false; f.cast:Hide() end
                    f:SetAttribute("unit", f.realUnit)
                    f.unit = f.realUnit
                    if f.visDriver then RegisterStateDriver(f, "visibility", f.visDriver) else RegisterUnitWatch(f) end
                    if UnitExists(f.unit) then UpdateAll(f) end
                end
            end
        end
    end)

    ns:OnTheme(function()
        if not InCombatLockdown() then ns:RefreshUnitFrames() return end
        for _, f in ipairs(frames) do pcall(ScDress, f, false) end     -- (14.0, in a fight: what is already made follows the theme)
    end)
    -- (14.0) the diamond of whoever is your target glows: looked at again whenever your target changes
    local mark = CreateFrame("Frame")
    mark:RegisterEvent("PLAYER_TARGET_CHANGED")
    mark:SetScript("OnEvent", ns:Guard("Starcut target glow", function()
        for _, f in ipairs(frames) do
            if f.scParts and f.showcase ~= true and f:IsShown() then pcall(ScMark, f) end
        end
    end))
    -- (14.0) Starcut's animations: a light across the target's diamond when your target changes, and on your own
    -- a sparkle on a new level, the ring's echo on entering a fight and a flash on a ready check
    local SC_WHAT = { PLAYER_TARGET_CHANGED = "target", PLAYER_LEVEL_UP = "levelup", PLAYER_REGEN_DISABLED = "combat", READY_CHECK = "ready" }
    local lights = CreateFrame("Frame")
    for e in pairs(SC_WHAT) do pcall(lights.RegisterEvent, lights, e) end
    lights:SetScript("OnEvent", ns:Guard("Starcut animations", function(_, event)
        local what = SC_WHAT[event]
        if not what or not ns.StarcutMotion() then return end
        local on = (what == "target") and target or player
        if what == "target" and not ns.Yes(UnitExists("target")) then return end
        if what == "target" and GetTime() - (target.scAppearAt or 0) < 0.3 then return end   -- (14.0: it has just spun in)
        local played = ScPlay(on, what)
        if played and what == "target" and ns.StarcutTrail then pcall(ns.StarcutTrail, on) end   -- (14.0, ideas 269 to 272: the trail along its line)
    end))
    -- (14.0, ideas 122, 125 and 127) a frame coming into sight spins its ring in (not your own, which is always
    -- there, and not in the first seconds after a loading screen, when everything appears at once); your halo
    -- breathes while you rest; the ring's echo comes back in as a fight ends. The vitals (UpdateHealth) also
    -- look again when you die, come back, or a loading screen ends.
    local settleUntil = 0
    for _, f in ipairs(frames) do
        if f ~= player then
            f:HookScript("OnShow", function(self)
                if GetTime() < settleUntil or not ns.StarcutMotion() then return end
                if GetTime() - (self.scPlayedAt or 0) < 0.3 then return end          -- (a light has just played)
                if ScPlay(self, "appear") then self.scAppearAt = GetTime() end
            end)
        end
    end
    local calm = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_UPDATE_RESTING", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED", "PLAYER_ENTERING_WORLD", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST" }) do
        pcall(calm.RegisterEvent, calm, e)
    end
    calm:SetScript("OnEvent", ns:Guard("Starcut animations", function(_, event)
        if event == "PLAYER_ENTERING_WORLD" then settleUntil = GetTime() + 4 end
        if event == "PLAYER_REGEN_ENABLED" then
            ScPlay(player, "leave")
            if player.scVitals and player.scVitals.low then ScPlay(player, "low") end   -- (still low: the heartbeat again)
        end
        if event == "PLAYER_DEAD" or event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST" or event == "PLAYER_ENTERING_WORLD" then
            pcall(ScVitals, player)
        end
        if event == "PLAYER_REGEN_DISABLED" and ns.db.starcutCalmFights then        -- (no motion in fights: the loops stop now)
            ScStop(player, "heartbeat")
        end
        ScRest(player)
    end))
    ns:OnAurasBack(function() ns:RefreshUnitFrames() end)

    UpdateAll(player)
end)
