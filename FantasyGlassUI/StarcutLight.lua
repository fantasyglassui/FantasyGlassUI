local _, ns = ...

------------------------------------------------------------------------------------------
-- (14.0, Starcut ideas 261 to 272) Light and gem moments on the Starcut diamonds of your own frame and your
-- target's:
--   facet light    a soft light lies on both diamonds where the sun stands by the game's clock (from the left in
--                  the morning, overhead at noon, to the right in the evening; a dimmer, cooler moon at night), and
--                  with motion on it leans toward the mouse pointer while the pointer is near ("Starcut facet
--                  light", ns.db.starcutFacetLight, off at first)
--   gem moments    on your own diamond ("Starcut gem moments", ns.db.starcutGems): its gems shine when a rare is
--                  near (a rare's nameplate shows), and in the item's color on rare loot, with a chime of the theme
--                  family's own with the sound pack on; a new quest drops a gem onto its top point; a finished
--                  quest breaks that gem into shards; three small gems circle it while you fight; and money you get
--                  counts up beside the gem at the end of its line (not in Streamer mode)
--   trails         when the light crosses your new target's diamond, a trail runs along its line, the family's
--                  own: stars on Celestial, embers on Fantasy, frost on Glass, and on a seasonal theme its gem with
--                  a glow behind it
-- Everything that moves keeps to Starcut's animations: none with "Reduce motion", with "Starcut animations" off, or
-- in Classic frames. Only textures of our own are made and touched (in a fight as well), each the first time it is
-- needed and then kept; the art is tools/starcut_lights.py, the previews tools/starcut_preview_lights.py.
------------------------------------------------------------------------------------------
local SC = ns.MEDIA .. "starcut\\"
local LIGHT_SCALE_OF                        -- (set below, with the designs' light scales)

-- The numbers: seconds, shares of the diamond's width (or of the line's length), degrees and strengths.
ns.STARCUT_LIGHT = {
    facet   = { size = 0.90, alpha = 0.36, night = 0.18, reach = 0.30, near = 3.0, ease = 8 },
    trail   = { time = 0.70, fadeIn = 0.08, fadeOut = 0.25, alpha = 0.85, length = 0.55, height = 16 },
    drop    = { time = 0.45, fall = 0.60, flash = 0.35 },
    shatter = { time = 0.60, reach = 0.45, turn = 120, flash = 1.6 },
    orbit   = { lap = 10.0, alpha = 0.55, size = 0.75, radius = 0.66 },
    shine   = { rise = 0.12, fall = 0.40, step = 0.10, size = 0.22, times = 2 },   -- (15.6: sparkles a little bigger than the gems, not half the diamond)
    count   = { time = 0.90, hold = 1.40, fade = 0.40 },
}
-- (15.7) The light budget of a diamond portrait's middle: the peak of every additive layer that can sit there,
-- added up, stays under ns.STARCUT_CENTRE_LIGHT, or the picture washes out (15.6: a Priest's emblem glow, white at
-- 95%, filled the diamond). tests/dev156/light_budget.lua adds it up for every class color.
ns.EMBLEM_BREATH_MAX = 0.95                       -- the class emblem's glow breathes up to this
ns.EMBLEM_SHAPE_GLOW, ns.EMBLEM_PALE_DIM = 0.55, 0.25   -- in a shape: its strength, and how much less for a pale class color
ns.STARCUT_CENTRE_LIGHT = 0.75
local function Lum(r, g, b) return 0.2126 * r + 0.7152 * g + 0.0722 * b end
function ns.EmblemShapeGlow(r, g, b)
    return ns.EMBLEM_SHAPE_GLOW - ns.EMBLEM_PALE_DIM * math.max(0, Lum(r, g, b) - 0.5) * 2
end
-- `class`: the emblem's class color {r, g, b}, or nil with no emblem; `facet`: the facet light is on; `design`:
-- the Signature design (its light scale), nil for the original.
function ns.StarcutCentreLight(class, facet, design)
    local sum = 0
    if class then
        local k = ns.EmblemShapeGlow(class[1], class[2], class[3])
        sum = sum + ns.EMBLEM_BREATH_MAX * Lum(class[1] * k, class[2] * k, class[3] * k)
    end
    if facet then sum = sum + ns.STARCUT_LIGHT.facet.alpha * (design and LIGHT_SCALE_OF(design) or 1) end
    return sum
end
ns.STARCUT_RARE_GAP = 30                     -- seconds between two shines for rares near
ns.STARCUT_CHIME_GAP = 2                     -- and between two for rare loot
ns.STARCUT_TRAIL_ROW = { star = 0, ember = 1, frost = 2, gem = 3 }   -- (rows of 32 in trails.tga)
-- New collections tune decoration only; Legacy and accessibility fallback retain the original.
local LIGHT_SCALE = { MINIMAL=0.65, ROYAL=0.9, CELESTIAL=1.0, OBSIDIAN=0.75, FROST=0.8, COMPETITIVE=0.5 }
local DESIGN_TRAIL = { MINIMAL="frost", ROYAL="ember", CELESTIAL="star", OBSIDIAN="ember", FROST="frost", COMPETITIVE="frost" }
local function LightDesign()
    if (ns.IsHighContrast and ns:IsHighContrast()) or (ns.StarcutStrong and ns.StarcutStrong())
        or (ns.ColorVision and ns:ColorVision()) then return "LEGACY" end
    return ns.StarcutDesignNow and ns.StarcutDesignNow() or "LEGACY"
end
function ns.StarcutLightScale() return LIGHT_SCALE[LightDesign()] or 1 end
LIGHT_SCALE_OF = function(design) return LIGHT_SCALE[design] or 1 end
local MOON = { 0.70, 0.80, 1.00 }
-- (may anything move: Starcut's animations, and the Starcut detail setting where the add-on has it)
local function Animated()
    if not ns.StarcutMotion() then return false end
    if ns.StarcutAnimated and not ns.StarcutAnimated() then return false end
    return true
end
ns.StarcutLightAnimated = Animated
-- (a length of time at the Starcut animation speed, where the add-on has that setting)
local function T(t) return ns.StarcutTime and ns.StarcutTime(t) or t end

------------------------------------------------------------------------------------------
-- What to do: small helpers with no frames in them (the tests ask these)
------------------------------------------------------------------------------------------
-- Where the light falls by the game's clock, `h` hours (with minutes as a fraction): dx, dy as shares of the
-- diamond's width (y up), its strength, and true at night (the moon).
function ns.StarcutSunSpot(h)
    local F = ns.STARCUT_LIGHT.facet
    h = (tonumber(h) or 12) % 24
    local day = h >= 6 and h < 18
    local u = (day and (h - 6) or ((h - 18) % 24)) / 12
    local a = math.pi * u
    local alpha = (day and F.alpha or F.night) * (0.6 + 0.4 * math.sin(a))
    return -math.cos(a) * F.reach, math.sin(a) * F.reach * 0.9, alpha, not day
end
-- The light's lean toward the mouse: `dx`, `dy` from the diamond's middle to the pointer, `S` the diamond's width.
-- nil when the pointer is too far away to matter; at full reach once it is past the diamond's edge.
function ns.StarcutCursorSpot(dx, dy, S)
    local F = ns.STARCUT_LIGHT.facet
    if type(dx) ~= "number" or type(dy) ~= "number" or type(S) ~= "number" or S <= 0 then return nil end
    local d = math.sqrt(dx * dx + dy * dy)
    if d > F.near * S then return nil end
    if d < 0.5 then return 0, 0 end
    local pull = F.reach * math.min(1, d / (S * 0.5))
    return dx / d * pull, dy / d * pull
end
function ns.StarcutFacetOn()
    if ns.StarcutQuality and ns.StarcutQuality() < 3 then return false end   -- (a highlight: only with Starcut's full detail)
    return ns.db and ns.db.starcutFacetLight == true and ns.StarcutFrames() or false
end

-- The trail of a theme (the one in use for nil): "star", "ember", "frost", or "gem" and the gem's shape for a
-- seasonal theme.
local SEASONAL = { heart = true, faire = true, pumpkin = true, snow = true, stein = true, lantern = true, flame = true }
local TRAIL = { CELESTIAL = "star", FANTASY = "ember", GLASS = "frost" }
function ns.StarcutTrailKind(key)
    local _, shape = ns.GemArt(key)
    if SEASONAL[shape] then return "gem", shape end
    if not key then
        local kind = DESIGN_TRAIL[LightDesign()]
        if kind then return kind end
    end
    local t = key and ns.themes and ns.themes[key]
    local style = type(t) == "table" and t.style or (not key and ns.style) or "FANTASY"
    return TRAIL[style] or "ember"
end

-- An item link's quality, from its color (nil when it has none).
local QUALITY_HEX = { ["9d9d9d"] = 0, ffffff = 1, ["1eff00"] = 2, ["0070dd"] = 3, a335ee = 4, ff8000 = 5, e6cc80 = 6, ["00ccff"] = 7 }
function ns.StarcutLootQuality(link)
    if type(link) ~= "string" or ns:IsSecret(link) then return nil end
    local q = link:match("|cnIQ(%d):")
    if q then return tonumber(q) end
    local hex = link:match("|c%x%x(%x%x%x%x%x%x)")
    return hex and QUALITY_HEX[hex:lower()] or nil
end

-- The money shown `t` seconds into a count from `from` to `to` (it slows as it nears the end).
function ns.StarcutCountAt(from, to, t, dur)
    from, to = tonumber(from) or 0, tonumber(to) or 0
    if type(t) ~= "number" or type(dur) ~= "number" or dur <= 0 or t >= dur then return to end
    if t <= 0 then return from end
    local u = 1 - (1 - t / dur) ^ 3
    return math.floor(from + (to - from) * u + 0.5)
end

-- Which gem moment belongs to what happened ("rare", "loot", "gold", "quest", "done", "fight") at `now`, or nil:
-- "shine", "drop", "shatter", "orbit", "count", or "still" (rare loot's chime alone, or money shown without
-- counting, when motion is off). Rares and rare loot are held to one in a while, counted only when shown.
local gemAt = {}
local function Due(what, now, gap)
    if type(now) ~= "number" then return false end
    local last = gemAt[what]
    if last and now >= last and now - last < gap then return false end
    gemAt[what] = now
    return true
end
function ns.StarcutGemReset() gemAt = {} end
function ns.StarcutGemFor(what, now)
    if not (ns.db and ns.db.starcutGems ~= false and ns.StarcutFrames()) then return nil end
    local motion = Animated()
    -- (what moves keeps to Starcut's budget: so many starts a second at most)
    if motion and what ~= "gold" and what ~= "loot" and ns.StarcutBudget and not ns.StarcutBudget(now, true) then return nil end
    if what == "rare" then
        if not motion or not Due("rare", now, ns.STARCUT_RARE_GAP) then return nil end
        return "shine"
    elseif what == "loot" then
        if not (motion or ns.StarcutChimeFile()) then return nil end
        if not Due("loot", now, ns.STARCUT_CHIME_GAP) then return nil end
        return motion and "shine" or "still"
    elseif what == "gold" then
        if ns.Streaming and ns.Streaming() then return nil end        -- (Streamer mode hides your gold)
        return motion and "count" or "still"
    elseif what == "quest" then return motion and "drop" or nil
    elseif what == "done" then return motion and "shatter" or nil
    elseif what == "fight" then return motion and "orbit" or nil
    end
    return nil
end
-- Rare loot's chime: the theme family's own, with the sound pack on (Media/sounds/<family>_chime.ogg).
local CHIME = { GLASS = "glass", FANTASY = "fantasy", CELESTIAL = "celestial" }
function ns.StarcutChimeFile()
    if not (ns.db and ns.db.soundPack) then return nil end
    return ns.MEDIA .. "sounds\\" .. (CHIME[ns.style] or "glass") .. "_chime.ogg"
end

------------------------------------------------------------------------------------------
-- The pieces (on the frame's text layer, above the 3D portrait; every one rests unseen)
------------------------------------------------------------------------------------------
local timings = setmetatable({}, { __mode = "k" })
local groups = setmetatable({}, { __mode = "k" })
local groupSpeed = setmetatable({}, { __mode = "k" })
local function Duration(a, dur)
    local t = timings[a] or {}; timings[a] = t; t.duration = dur
    a:SetDuration(T(dur))
end
local function Delay(a, dur)
    local t = timings[a] or {}; timings[a] = t; t.delay = dur
    a:SetStartDelay(T(dur))
end
local function Group(tex, build)
    if not (tex and tex.CreateAnimationGroup) then return nil end
    local ok, g = pcall(tex.CreateAnimationGroup, tex)
    if not ok or not g then return nil end
    if not pcall(build, g) then return nil end
    groups[g], groupSpeed[g] = tex, T(1)
    return g
end
local function Tex(f, sub, add)
    local t = f.textLayer:CreateTexture(nil, "OVERLAY", nil, sub or 2)
    if add and t.SetBlendMode then t:SetBlendMode("ADD") end
    t:SetAlpha(0)
    return t
end
local function Replay(g)
    if not (g and g.Play) then return false end
    if g.Stop then pcall(g.Stop, g) end
    local speed = T(1)
    if groupSpeed[g] ~= speed and g.GetAnimations then
        for _, a in ipairs({g:GetAnimations()}) do
            local t = timings[a]
            if t then
                if t.duration then a:SetDuration(T(t.duration)) end
                if t.delay then a:SetStartDelay(T(t.delay)) end
            end
        end
        groupSpeed[g] = speed
    end
    return (pcall(g.Play, g))
end
local function Fade(g, from, to, dur, order, delay)
    local a = g:CreateAnimation("Alpha")
    a:SetFromAlpha(from); a:SetToAlpha(to); Duration(a, dur)
    if order and a.SetOrder then a:SetOrder(order) end
    if delay and a.SetStartDelay then Delay(a, delay) end
    return a
end
-- a diamond that can show a moment: shown, laid out, not the settings window's sample
local function Ready(f, needGems)
    local s, p = f and f.scParts, f and f.portrait
    if not (s and s.ring and p and p.scSize and f.textLayer) or f.showcase == true then return nil end
    if not (f:IsShown() and p:IsShown()) then return nil end
    if f.IsVisible and not ns.Yes(f:IsVisible()) then return nil end
    if needGems and not s.top then return nil end
    return s, p, p.scSize
end
local function GemSize(S)
    local g = math.max(11, math.min(16, math.floor(S * 0.16 + 0.5)))
    if ns.StarcutGem then                                    -- (the Starcut gem size setting, where the add-on has it)
        local ok, v = pcall(ns.StarcutGem, g)
        if ok and type(v) == "number" and v > 0 then g = v end
    end
    return g
end
local function Color(c, a) return c[1], c[2], c[3], a or 1 end

-- (263, 264) the gems on the diamond's points shine, one after another, twice
local function Shine(f, s, p, S, rgb)
    local A = ns.STARCUT_LIGHT.shine
    local m = f.scMoments
    if not m.shine then
        m.shine = {}
        for i, gem in ipairs({ s.top, s.bottom, s.outer }) do
            local sp = { tex = Tex(f, 4, true) }
            sp.tex:SetTexture(SC .. "sparkle")
            sp.tex:SetPoint("CENTER", gem, "CENTER", 0, 0)
            sp.group = Group(sp.tex, function(g)
                for k = 1, A.times do
                    Fade(g, 0, 1, A.rise, 2 * k - 1, (k == 1) and (i - 1) * A.step or nil)
                    Fade(g, 1, 0, A.fall, 2 * k)
                end
            end)
            m.shine[i] = sp
        end
    end
    local size = math.max(10, math.min(18, S * A.size))
    local played = false
    for _, sp in ipairs(m.shine) do
        sp.tex:SetSize(size, size)
        sp.tex:SetVertexColor(rgb[1], rgb[2], rgb[3], 1)
        if Replay(sp.group) then played = true end
    end
    return played
end
-- (266) a gem drops onto the diamond's top point, a soft streak above it, and a glint where it lands
local function Drop(f, s, p, S)
    local A = ns.STARCUT_LIGHT.drop
    local m, g = f.scMoments, GemSize(S)
    local fall = A.fall * S
    if not m.drop then
        local d = { gem = Tex(f, 4), streak = Tex(f, 3, true), glint = Tex(f, 5, true) }
        ns.GemOnto(d.streak, "drop")
        d.glint:SetTexture(SC .. "sparkle")
        local function falling(tex, alpha)
            return Group(tex, function(gr)
                Fade(gr, 0, alpha, 0.08, 1)
                local mv = gr:CreateAnimation("Translation"); Duration(mv, A.time); mv:SetOrder(1)
                if mv.SetSmoothing then mv:SetSmoothing("IN") end
                tex.scMove = mv
                Fade(gr, alpha, 0, 0.12, 2)
            end)
        end
        d.gemGroup, d.streakGroup = falling(d.gem, 1), falling(d.streak, 0.6)
        d.glintGroup = Group(d.glint, function(gr)
            Fade(gr, 0, 1, 0.06, 1, A.time)
            Fade(gr, 1, 0, A.flash, 2)
        end)
        m.drop = d
    end
    local d = m.drop
    if not (d.gemGroup and d.gem.scMove and d.streakGroup and d.streak.scMove) then return false end
    ns.GemOnto(d.gem)
    local r, gg, b = Color(ns.theme.accent)
    d.gem:SetVertexColor(r, gg, b, 1); d.streak:SetVertexColor(r, gg, b, 1)
    local c = ns.StarcutLive().shine
    d.glint:SetVertexColor(c[1], c[2], c[3], 1)
    d.gem:SetSize(g, g); d.streak:SetSize(g * 1.4, g * 1.4); d.glint:SetSize(g * 1.2, g * 1.2)
    d.gem:ClearAllPoints(); d.gem:SetPoint("CENTER", s.top, "CENTER", 0, fall)
    d.streak:ClearAllPoints(); d.streak:SetPoint("CENTER", s.top, "CENTER", 0, fall + g * 0.7)
    d.glint:ClearAllPoints(); d.glint:SetPoint("CENTER", s.top, "CENTER", 0, 0)
    if not (pcall(d.gem.scMove.SetOffset, d.gem.scMove, 0, -fall) and pcall(d.streak.scMove.SetOffset, d.streak.scMove, 0, -fall)) then return false end
    Replay(d.streakGroup); Replay(d.glintGroup)
    return Replay(d.gemGroup)
end
-- (267) the top gem breaks: a flash of it growing and fading, and its shards thrown out, turning
local SHARDS = { { "shard1", 135 }, { "shard2", 90 }, { "shard3", 45 }, { "shard1", 200 }, { "shard2", -20 } }
local function Shatter(f, s, p, S)
    local A = ns.STARCUT_LIGHT.shatter
    local m, g = f.scMoments, GemSize(S)
    if not m.shatter then
        local sh = { flash = Tex(f, 5, true), shards = {} }
        sh.flashGroup = Group(sh.flash, function(gr)
            Fade(gr, 1, 0, A.time)
            local grow = gr:CreateAnimation("Scale"); Duration(grow, A.time)
            if grow.SetScaleFrom then grow:SetScaleFrom(1, 1); grow:SetScaleTo(A.flash, A.flash) end
            if grow.SetSmoothing then grow:SetSmoothing("OUT") end
        end)
        for i, def in ipairs(SHARDS) do
            local t = Tex(f, 4)
            ns.GemOnto(t, def[1])
            local one = { tex = t, angle = math.rad(def[2]) }
            one.group = Group(t, function(gr)
                Fade(gr, 1, 0, A.time)
                one.move = gr:CreateAnimation("Translation"); Duration(one.move, A.time)
                if one.move.SetSmoothing then one.move:SetSmoothing("OUT") end
                local turn = gr:CreateAnimation("Rotation"); Duration(turn, A.time)
                turn:SetDegrees((i % 2 == 0) and A.turn or -A.turn)
            end)
            sh.shards[i] = one
        end
        m.shatter = sh
    end
    local sh = m.shatter
    if not sh.flashGroup then return false end
    ns.GemOnto(sh.flash)
    local c, ring = ns.StarcutLive().shine, ns.StarcutLive().ring
    sh.flash:SetVertexColor(c[1], c[2], c[3], 1)
    sh.flash:SetSize(g, g); sh.flash:ClearAllPoints(); sh.flash:SetPoint("CENTER", s.top, "CENTER", 0, 0)
    local played = Replay(sh.flashGroup)
    for _, one in ipairs(sh.shards) do
        if one.group and one.move then
            one.tex:SetVertexColor(ring[1], ring[2], ring[3], 1)
            one.tex:SetSize(g * 0.8, g * 0.8)
            one.tex:ClearAllPoints(); one.tex:SetPoint("CENTER", s.top, "CENTER", 0, 0)
            local d = A.reach * S
            if pcall(one.move.SetOffset, one.move, math.cos(one.angle) * d, math.sin(one.angle) * d) and Replay(one.group) then played = true end
        end
    end
    return played
end
-- (268) three small gems circle the diamond while you fight (stopped by ns.StarcutOrbitStop)
local function Orbit(f, s, p, S)
    local A = ns.STARCUT_LIGHT.orbit
    local m, g = f.scMoments, GemSize(S)
    local r = A.radius * S
    if not m.orbit then
        m.orbit = {}
        for i = 1, 3 do
            local one = { tex = Tex(f, 1), angle = math.rad(90 + (i - 1) * 120) }
            one.group = Group(one.tex, function(gr)
                one.turn = gr:CreateAnimation("Rotation"); Duration(one.turn, A.lap); one.turn:SetDegrees(-360)
                if gr.SetLooping then gr:SetLooping("REPEAT") end
            end)
            m.orbit[i] = one
        end
    end
    local ring = ns.StarcutLive().ring
    local played = false
    for _, one in ipairs(m.orbit) do
        if one.group and one.turn and one.turn.SetOrigin then
            ns.GemOnto(one.tex)
            one.tex:SetSize(g * A.size, g * A.size)
            one.tex:SetVertexColor(ring[1], ring[2], ring[3], 1)
            local x, y = math.cos(one.angle) * r, math.sin(one.angle) * r
            one.tex:ClearAllPoints(); one.tex:SetPoint("CENTER", p, "CENTER", x, y)
            if pcall(one.turn.SetOrigin, one.turn, "CENTER", -x, -y) and Replay(one.group) then   -- (turning round the diamond's middle)
                one.tex:SetAlpha(A.alpha)
                played = true
            end
        end
    end
    f.scOrbiting = played or nil
    return played
end
function ns.StarcutOrbitStop(f)
    local o = f and f.scMoments and f.scMoments.orbit
    if not o then return end
    for _, one in ipairs(o) do
        if one.group and one.group.Stop then pcall(one.group.Stop, one.group) end
        one.tex:SetAlpha(0)
    end
    f.scOrbiting = nil
end
-- (265) money you got counts up beside the gem at the end of the diamond's line, then fades
local counter = { from = 0, to = 0, t = 0 }
local countDriver
local function CountStep(_, elapsed)
    local C, fs = ns.STARCUT_LIGHT.count, counter.fs
    if not fs then return end
    if (ns.Streaming and ns.Streaming()) or (counter.owner and counter.owner.IsVisible and not ns.Yes(counter.owner:IsVisible())) then
        fs:SetAlpha(0); fs:Hide(); counter.from,counter.to,counter.running=0,0,nil
        if countDriver then countDriver:SetScript("OnUpdate", nil) end
        return
    end
    counter.t = counter.t + (elapsed or 0)
    local t = counter.t
    local still = counter.still or not Animated()
    local dur, fade = T(C.time), T(C.fade)
    local value = still and counter.to or ns.StarcutCountAt(counter.from, counter.to, t, dur)
    if value ~= counter.shown then counter.shown = value; fs:SetText("+" .. ns:Coins(value)) end
    local hold = (still and 0 or dur) + C.hold
    if t <= hold then fs:SetAlpha(1)
    elseif t <= hold + fade and not still then fs:SetAlpha(1 - (t - hold) / fade)
    else
        fs:SetAlpha(0); fs:Hide()
        counter.from, counter.to, counter.running = 0, 0, nil
        countDriver:SetScript("OnUpdate", nil)
    end
end
local function Count(f, s, p, S, amount, still)
    if not (s.endStar and amount and amount > 0) then return false end
    if not counter.fs or counter.owner ~= f then
        if not counter.fs then
            counter.fs = f.textLayer:CreateFontString(nil, "OVERLAY")
            ns:Font(counter.fs, 11)
        end
        counter.owner = f
        counter.fs:ClearAllPoints()
        counter.fs:SetPoint("BOTTOM", s.endStar, "TOP", 0, 2)
    end
    countDriver = countDriver or CreateFrame("Frame")
    -- a second sum while one is still showing: on from what is shown now
    counter.from = counter.running and (counter.shown or counter.to) or 0
    counter.to = (counter.running and counter.to or 0) + amount
    counter.t, counter.still, counter.running, counter.shown = 0, still and true or nil, true, nil
    counter.fs:SetTextColor(1, 1, 1)
    counter.fs:Show()
    CountStep(nil, 0)
    countDriver:SetScript("OnUpdate", CountStep)
    return true
end
ns.StarcutCounter = counter                                  -- (for tests)

local MOMENT = { shine = Shine, drop = Drop, shatter = Shatter, orbit = Orbit, count = Count, still = Count }
-- Plays the moment for `what` on frame `f` (`extra`: the color of a shine, the money of a count); the kind played,
-- or nil.
function ns.StarcutMoment(f, what, extra, now)
    local kind = ns.StarcutGemFor(what, now or GetTime())
    if not kind then return nil end
    if kind == "still" and what == "loot" then return kind end     -- (the chime alone)
    local s, p, S = Ready(f, true)
    if not s then return nil end
    f.scMoments = f.scMoments or {}
    if kind ~= "still" and kind ~= "count" and ns.StarcutBudget then ns.StarcutBudget(now or GetTime()) end   -- (counted as it starts)
    local fn = MOMENT[kind]
    local ok, done
    if kind == "shine" then ok, done = pcall(fn, f, s, p, S, extra or ns.StarcutLive().shine)
    elseif kind == "count" or kind == "still" then ok, done = pcall(fn, f, s, p, S, extra, kind == "still")
    else ok, done = pcall(fn, f, s, p, S) end
    return (ok and done) and kind or nil
end

-- (269 to 272) the trail along a target's line, from its diamond to the gem at the line's far end
function ns.StarcutTrail(f)
    if not Animated() then return nil end
    local s, p = Ready(f, false)
    if not (s and s.line and s.endStar) then return nil end
    local A = ns.STARCUT_LIGHT.trail
    local kind, shape = ns.StarcutTrailKind()
    f.scMoments = f.scMoments or {}
    local tr = f.scMoments.trail
    if not tr then
        tr = { tex = Tex(f, 1, true), head = Tex(f, 2) }
        tr.tex:SetTexture(SC .. "trails")
        local function along(tex)
            local mv
            local g = Group(tex, function(gr)
                Fade(gr, 0, 1, A.fadeIn)
                mv = gr:CreateAnimation("Translation"); Duration(mv, A.time)
                if mv.SetSmoothing then mv:SetSmoothing("IN_OUT") end
                local out = Fade(gr, 1, 0, A.fadeOut)
                if out.SetStartDelay then Delay(out, A.time - A.fadeOut) end
            end)
            return g, mv
        end
        tr.group, tr.move = along(tr.tex)
        tr.headGroup, tr.headMove = along(tr.head)
        f.scMoments.trail = tr
    end
    if not (tr.group and tr.move) then return nil end
    local mirror = p.scMirror and true or false              -- (the diamond on the right: the trail runs left)
    local lineW = ns.SafeWidth(s.line)                          -- (14.5)
    if type(lineW) ~= "number" or lineW <= 0 then lineW = (f:GetWidth() or 0) + 22 end
    local len = lineW * A.length
    local row = ns.STARCUT_TRAIL_ROW[kind] or 0
    local top, bottom = row * 0.25, (row + 1) * 0.25
    local headIn = len * 20 / 256                             -- (the head sits 20 of 256 from the picture's end)
    tr.tex:SetSize(len, A.height)
    tr.tex:ClearAllPoints(); tr.head:ClearAllPoints()
    if mirror then
        tr.tex:SetTexCoord(1, 0, top, bottom)
        tr.tex:SetPoint("LEFT", s.line, "RIGHT", -headIn, 0)
        tr.head:SetPoint("CENTER", s.line, "RIGHT", 0, 0)
    else
        tr.tex:SetTexCoord(0, 1, top, bottom)
        tr.tex:SetPoint("RIGHT", s.line, "LEFT", headIn, 0)
        tr.head:SetPoint("CENTER", s.line, "LEFT", 0, 0)
    end
    local live, a = ns.StarcutLive(), ns.theme.accent
    local r, g, b
    if kind == "star" then r, g, b = live.shine[1], live.shine[2], live.shine[3]
    elseif kind == "ember" then r, g, b = (a[1] + 1) / 2, (a[2] + 0.55) / 2, (a[3] + 0.22) / 2
    elseif kind == "frost" then r, g, b = (live.shine[1] + 0.78) / 2, (live.shine[2] + 0.92) / 2, (live.shine[3] + 1) / 2
    else r, g, b = a[1], a[2], a[3] end
    tr.tex:SetVertexColor(r, g, b, A.alpha)
    local dist = mirror and -lineW or lineW
    if not pcall(tr.move.SetOffset, tr.move, dist, 0) then return nil end
    local played = Replay(tr.group)
    if shape and tr.headGroup and tr.headMove then          -- (a seasonal theme: its gem rides at the head)
        ns.GemOnto(tr.head, shape)
        tr.head:SetSize(14, 14)
        tr.head:SetVertexColor(a[1], a[2], a[3], 1)
        if pcall(tr.headMove.SetOffset, tr.headMove, dist, 0) then Replay(tr.headGroup) end
    end
    f.scTrail = played and kind or nil
    return f.scTrail
end

------------------------------------------------------------------------------------------
-- (261, 262) The facet light
------------------------------------------------------------------------------------------
local function GameHour()
    if not GetGameTime then return 12 end
    local ok, h, m = pcall(GetGameTime)
    if not ok or type(h) ~= "number" or ns:IsSecret(h) or ns:IsSecret(m) then return 12 end
    return h + (tonumber(m) or 0) / 60
end
local function FacetPiece(f, p)
    local L = f.scFacet
    if L then return L end
    L = { tex = Tex(f, 0, true), x = 0, y = 0 }
    L.tex:SetTexture(SC .. "facet_light")
    L.mask = ns.StarcutMask(f.textLayer, "diamond", p, -2)
    if not L.mask then f.scFacet = false; return false end   -- (no mask: the light would spill out of the diamond)
    ns.StarcutMasked(L.tex, L.mask, true)
    f.scFacet = L
    return L
end
-- One diamond's light: where it should be (`cdx`, `cdy`: from the diamond's middle to the pointer, or nil) and
-- how far it has eased toward that (`step`, 0 to 1; 1 jumps there). False when it is not shown.
function ns.StarcutFacetPlace(f, hour, cdx, cdy, step)
    local s, p, S = Ready(f, false)
    local L = f and f.scFacet
    if not (s and ns.StarcutFacetOn()) then
        if L and L.alpha ~= 0 then L.tex:SetAlpha(0); L.alpha = 0 end
        return false
    end
    L = L == nil and FacetPiece(f, p) or L
    if not L then return false end
    local F = ns.STARCUT_LIGHT.facet
    local x, y, alpha, night = ns.StarcutSunSpot(hour)
    if cdx and Animated() then
        local cx, cy = ns.StarcutCursorSpot(cdx, cdy, S)
        if cx then x, y, alpha = cx, cy, math.max(alpha, F.alpha * 0.85) end
    end
    step = step or 1
    L.x, L.y = L.x + (x - L.x) * step, L.y + (y - L.y) * step
    local size = S * F.size
    if L.size ~= size then L.tex:SetSize(size, size); L.size = size end
    local ox, oy = L.x * S, L.y * S
    if L.anchor ~= p or not L.ox or math.abs(ox - L.ox) >= 0.1 or math.abs(oy - L.oy) >= 0.1 then
        L.tex:ClearAllPoints(); L.tex:SetPoint("CENTER", p, "CENTER", ox, oy)
        L.anchor, L.ox, L.oy = p, ox, oy
    end
    local c = night and MOON or ns.StarcutLive().shine
    if L.r ~= c[1] or L.g ~= c[2] or L.b ~= c[3] then
        L.tex:SetVertexColor(c[1], c[2], c[3], 1); L.r, L.g, L.b = c[1], c[2], c[3]
    end
    alpha = alpha * ns.StarcutLightScale()
    if L.alpha ~= alpha then L.tex:SetAlpha(alpha); L.alpha = alpha end
    L.night = night
    return true
end

------------------------------------------------------------------------------------------
-- Wiring
------------------------------------------------------------------------------------------
local function Main() return ns.ufStarcutMain end            -- (UnitFrames.lua: { player = ..., target = ... })
local follow, followClock, following = nil, 0, false
local nextInterval, hour, hourAge = 0.033, 12, 60
local lastSpeed = nil
local function Follow(_, elapsed)
    followClock = followClock + (elapsed or 0)
    hourAge = hourAge + (elapsed or 0)
    if followClock < nextInterval then return end
    local step = math.min(1, followClock * ns.STARCUT_LIGHT.facet.ease / T(1))
    followClock = 0
    local main = Main()
    if not main then
        if follow then follow:SetScript("OnUpdate", nil) end
        following = false
        return
    end
    local started = ns.VisualProfileBegin and ns.VisualProfileBegin()
    if hourAge >= 1 then hour, hourAge = GameHour(), 0 end
    local ok, mx, my = pcall(GetCursorPosition)
    local active = false
    for _, f in pairs(main) do
        local p = f.portrait
        local cdx, cdy
        if Ready(f, false) and ok and type(mx) == "number" and type(my) == "number" and not ns:IsSecret(mx) and not ns:IsSecret(my) and p and p.GetCenter then
            local px, py = p:GetCenter()
            local sc = p:GetEffectiveScale()
            if type(px) == "number" and type(py) == "number" and type(sc) == "number" and not ns:IsSecret(px) and not ns:IsSecret(py) and not ns:IsSecret(sc) and sc > 0 then
                cdx, cdy = mx / sc - px, my / sc - py
                if ns.StarcutCursorSpot(cdx, cdy, p.scSize) then active = true end
            end
        end
        ns.StarcutFacetPlace(f, hour, cdx, cdy, step)
        local l = f.scFacet
        if l and l.alpha and l.alpha > 0 then
            local x,y = ns.StarcutSunSpot(hour)
            if math.abs(l.x-x) > 0.002 or math.abs(l.y-y) > 0.002 then active = true end
        end
    end
    local factor = ns.VisualUpdateFactor and ns.VisualUpdateFactor() or 1
    nextInterval = active and (0.033 * factor) or 0.2
    if started and ns.VisualProfileEnd then ns.VisualProfileEnd("Starcut follow", started) end
end
-- Keep one driver for the session. Idle checks still notice a pointer entering range promptly.
local function FacetTick()
    local main = Main()
    if not main then return end
    local started = ns.VisualProfileBegin and ns.VisualProfileBegin()
    local moving = Animated()
    local any = false
    hour, hourAge = GameHour(), 0
    for _, f in pairs(main) do
        if following and moving and ns.StarcutFacetOn() then
            if Ready(f, false) then any = true else ns.StarcutFacetPlace(f, hour, nil, nil, 1) end
        elseif ns.StarcutFacetPlace(f, hour, nil, nil, 1) then any = true end
        if f.scOrbiting and not (moving and Ready(f, false)) then ns.StarcutOrbitStop(f) end
    end
    local speed = T(1)
    if moving and lastSpeed and speed ~= lastSpeed then
        for _, f in pairs(main) do
            if f.scOrbiting then
                local s, p, size = Ready(f, true)
                if s then Orbit(f, s, p, size) end
            end
        end
    end
    lastSpeed = speed
    local want = any and moving
    if want and not following then
        follow = follow or CreateFrame("Frame")
        followClock, nextInterval = 0, 0.033
        follow:SetScript("OnUpdate", Follow)
        following = true
    elseif not want and following then
        follow:SetScript("OnUpdate", nil)
        following = false
    end
    for g, tex in pairs(groups) do
        if g.IsPlaying and g:IsPlaying() and (not moving or (tex.IsVisible and not ns.Yes(tex:IsVisible()))) then
            g:Stop(); tex:SetAlpha(0)
        end
    end
    if not moving then
        if counter.running and not counter.still then
            counter.still = true; counter.t = 0; CountStep(nil, 0)
        end
    end
    if started and ns.VisualProfileEnd then ns.VisualProfileEnd("Starcut tick", started) end
end
ns.StarcutFacetTick = FacetTick
if ns.OnTheme then ns:OnTheme(FacetTick) end

local lootPatterns
local function OwnLoot(msg)
    if type(msg) ~= "string" or ns:IsSecret(msg) or not (ns.LootPatterns and ns.ParseLoot) then return nil end
    lootPatterns = lootPatterns or ns.LootPatterns({ LOOT_ITEM_SELF_MULTIPLE or "You receive loot: %sx%d.", LOOT_ITEM_SELF or "You receive loot: %s.",
                                                     LOOT_ITEM_PUSHED_SELF_MULTIPLE, LOOT_ITEM_PUSHED_SELF })
    return (ns.ParseLoot(msg, lootPatterns))
end
local function QualityColor(q)
    local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
    if type(c) == "table" and type(c.r) == "number" then return { c.r, c.g, c.b } end
    return q >= 4 and { 0.64, 0.21, 0.93 } or { 0.0, 0.44, 0.87 }
end
local lastMoney
local EVENTS = { "PLAYER_ENTERING_WORLD", "PLAYER_MONEY", "QUEST_ACCEPTED", "QUEST_TURNED_IN", "PLAYER_REGEN_DISABLED",
                 "PLAYER_REGEN_ENABLED", "NAME_PLATE_UNIT_ADDED", "CHAT_MSG_LOOT" }
local function OnEvent(_, event, a)
    local main = Main()
    local me = main and main.player
    if event == "PLAYER_ENTERING_WORLD" then local value = GetMoney and GetMoney(); lastMoney = type(value) == "number" and not ns:IsSecret(value) and value or nil; return end
    if not me then return end
    if event == "PLAYER_MONEY" then
        local now = GetMoney and GetMoney()
        if type(now) ~= "number" or ns:IsSecret(now) then return end
        local gain = lastMoney and now - lastMoney or 0
        lastMoney = now
        if gain > 0 then ns.StarcutMoment(me, "gold", gain) end
    elseif event == "QUEST_ACCEPTED" then ns.StarcutMoment(me, "quest")
    elseif event == "QUEST_TURNED_IN" then ns.StarcutMoment(me, "done")
    elseif event == "PLAYER_REGEN_DISABLED" then ns.StarcutMoment(me, "fight")
    elseif event == "PLAYER_REGEN_ENABLED" then ns.StarcutOrbitStop(me)
    elseif event == "NAME_PLATE_UNIT_ADDED" then
        if type(a) ~= "string" or not UnitClassification then return end
        local class = UnitClassification(a)
        if not (ns.Is(class, "rare") or ns.Is(class, "rareelite")) then return end
        if ns.Yes(UnitIsPlayer(a)) or ns.Yes(UnitIsDead(a)) then return end
        ns.StarcutMoment(me, "rare")
    elseif event == "CHAT_MSG_LOOT" then
        local link = OwnLoot(a)
        local q = link and ns.StarcutLootQuality(link)
        if not (q and q >= 3) then return end
        local kind = ns.StarcutMoment(me, "loot", QualityColor(q))
        local file = kind and ns.StarcutChimeFile()
        if file and PlaySoundFile then pcall(PlaySoundFile, file, "SFX") end
    end
end

local ev = CreateFrame("Frame")
for _, e in ipairs(EVENTS) do pcall(ev.RegisterEvent, ev, e) end
ev:SetScript("OnEvent", ns:Guard("Starcut gem moments", OnEvent))
ns:Every(1, "Starcut facet light", FacetTick)
