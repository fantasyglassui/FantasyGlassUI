local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end
local SC = ns.MEDIA .. "starcut\\"

------------------------------------------------------------------------------------------
-- (14.0) Starcut on buffs, debuffs and the signs on frames (Starcut ideas 141-160).
--
--   Buffs and debuffs   cut-corner squares with a fine rim (a debuff's in the color of what removes it, your
--                       own in the accent), the time left on a small plate on the lower edge, the stack count
--                       in a diamond on the upper corner, a boss's debuff larger and crowned, and on an enemy
--                       the debuffs that are not yours a little darker. ns.db.starcutAuras.
--   Signs on frames     role, assistant, ready check, summon, resurrection, another phase, dead and offline as
--                       small diamonds on party frames and raid cells, "AFK" and "DND" on a small plate, an
--                       offline player's bar gray, threat and "you can remove this" on the bar's rim, and party
--                       frames fading out of range. ns.db.frameBadges.
--
-- Everything the game says about a unit or an aura may be hidden in a fight: each value is looked at only
-- through ns.Is, ns.Yes or ns:IsSecret, and a hidden one simply shows nothing.
------------------------------------------------------------------------------------------

-- The sheet of signs (tools/starcut_badges.py): 8 columns by 2 rows.
ns.BADGE_FILE = SC .. "badges"
ns.BADGE_CELLS = { tank = 1, healer = 2, damage = 3, leader = 4, assist = 5, ready = 6, notready = 7, waiting = 8,
                   summon = 9, resurrect = 10, phase = 11, dead = 12, offline = 13, quest = 14, crown = 15, focus = 16 }
function ns.BadgeCoords(name)
    local i = ns.BADGE_CELLS[name]
    if not i then return nil end
    local col, row = (i - 1) % 8, math.floor((i - 1) / 8)
    return col / 8, (col + 1) / 8, row / 2, (row + 1) / 2
end
-- A sign's color. The shape says the same thing, so it reads without color too.
function ns.BadgeColor(name)
    if name == "tank" then return 0.35, 0.62, 1 end
    if name == "healer" or name == "ready" then return ns:Signal("good") end
    if name == "damage" or name == "notready" then return ns:Signal("bad") end
    if name == "waiting" then return ns:Signal("warn") end
    if name == "leader" or name == "quest" or name == "crown" then return ns.StarcutTone("gold") end
    if name == "assist" then return ns.StarcutTone("silver") end
    if name == "summon" then return 0.70, 0.52, 1 end
    if name == "resurrect" then return 0.60, 1, 0.75 end
    if name == "offline" or name == "phase" then return 0.62, 0.64, 0.70 end
    return 0.92, 0.92, 0.95
end

-- A texture showing one sign.
function ns.BadgeGlyph(tex, name)
    local l, r, t, b = ns.BadgeCoords(name)
    if not l or type(tex) ~= "table" then return false end
    tex:SetTexture(ns.BADGE_FILE)
    tex:SetTexCoord(l, r, t, b)
    tex:SetVertexColor(ns.BadgeColor(name))
    return true
end

------------------------------------------------------------------------------------------
-- Buffs and debuffs
------------------------------------------------------------------------------------------
-- `frames`: an icon on a unit frame, a raid cell or a nameplate (it keeps the cut with "Starcut on frames only").
function ns.StarcutAurasOn(frames)
    if not ns.db or ns.db.starcutAuras == false then return false end
    if frames then return ns.StarcutFrames() end
    return ns.StarcutOn()
end

function ns.AuraIsBoss(a) return type(a) == "table" and ns.Is(a.isBossAura, true) end
function ns.AuraIsMine(a) return type(a) == "table" and ns.Is(a.isFromPlayerOrPlayerPet, true) end
function ns.AuraIsOthers(a) return type(a) == "table" and ns.Is(a.isFromPlayerOrPlayerPet, false) end
-- Is its time running, as far as can be told? (true, false, or nil when the game hides it)
function ns.AuraTimed(a)
    local d = type(a) == "table" and a.duration
    if d == nil or Secret(d) or type(d) ~= "number" then return nil end
    return d > 0
end
-- How much larger than the rest of its row an icon is drawn: a boss's debuff stands out.
-- (14.0, idea 147) and an important one a little larger: one the game itself marks to show on every nameplate
-- (stuns, fears and other crowd control, and the debuffs an encounter wants seen)
function ns.AuraIsImportant(a) return type(a) == "table" and ns.Is(a.nameplateShowAll, true) end
function ns.AuraScale(a, debuff, frames)
    if debuff and ns.StarcutAurasOn(frames ~= false) then
        if ns.AuraIsBoss(a) then return 1.3 end
        if ns.AuraIsImportant(a) then return 1.15 end
    end
    return 1
end

-- Where each icon of a row sits when the row wraps: `sizes[1..n]` are the icons' sizes, `width` the room
-- (nil or too small: one long row). Rows grow away from the frame: down for a row below it, up otherwise.
-- Fills xs[i] and ys[i] (offsets from the row's corner) and returns the corner and how many rows there are.
function ns.AuraGrid(sizes, n, width, grow, side, lead, xs, ys)
    xs, ys = xs or {}, ys or {}
    local left, down = grow == "left", side == "below"
    local x, y, tall, rows = 0, 0, 0, (n > 0) and 1 or 0
    local wrap = type(width) == "number" and not Secret(width) and width > 0
    for i = 1, n do
        local s = sizes[i] or 0
        if wrap and x > 0 and x + s > width + 0.5 then
            y = y + tall + 3 + (lead or 0)
            x, tall, rows = 0, 0, rows + 1
        end
        xs[i] = left and -x or x
        ys[i] = down and -y or y
        x = x + s + 3
        if s > tall then tall = s end
    end
    return left and "BOTTOMRIGHT" or "BOTTOMLEFT", rows, xs, ys
end
-- Room between two rows of icons for what hangs off an icon's edges (the time plate, the count's diamond).
local function AuraFontScale()
    local v=ns.fontScale
    if Secret(v) or type(v)~="number" or v~=v then return 1 end
    return math.max(0.7,math.min(2,v))
end
function ns.AuraLead(frames) return ns.StarcutAurasOn(frames ~= false) and math.ceil(6 * math.max(1,AuraFontScale())) or 0 end

-- One row of a unit frame: its first n icons placed, wrapping at the frame's width. row.sizes holds each
-- icon's size (UnitFrames.lua fills it as it goes).
function ns.AuraRowPlace(row, n, grow, side)
    local sizes = rawget(row, "sizes")
    if type(sizes) ~= "table" or type(row.buttons) ~= "table" then return false end
    local okW, w = pcall(row.GetWidth, row)
    if not okW or type(w) ~= "number" or Secret(w) then w = nil end
    local sig = n .. ":" .. tostring(w) .. ":" .. tostring(grow) .. ":" .. tostring(side) .. ":" .. ns.AuraLead(true)
    for i = 1, n do sig = sig .. ":" .. tostring(sizes[i]) end
    if rawget(row, "gridSig") == sig then return false end
    row.gridSig = sig
    row.gridX, row.gridY = rawget(row, "gridX") or {}, rawget(row, "gridY") or {}
    local point, rows = ns.AuraGrid(sizes, n, w, grow, side, ns.AuraLead(true), row.gridX, row.gridY)
    for i = 1, n do
        local b = row.buttons[i]
        if b then
            b:SetSize(sizes[i], sizes[i])
            b:ClearAllPoints()
            b:SetPoint(point, row, point, row.gridX[i], row.gridY[i])
        end
    end
    row.gridRows = rows
    return true
end

-- The icons that wear the look: button -> { icon = texture, cooldown = frame, count = font string,
-- frames = on a frame or a nameplate, numbers = it showed the game's countdown before, noTimer = too small
-- for a time, gameEdge = the game's own dispel-colored edge (it is cut instead of our rim),
-- borderOff = its inner border was already put away, noRim = too small for a rim }.
local auraButtons = setmetatable({}, { __mode = "k" })
local function RimPaint(s, p)
    if not s.rim then return end
    if type(p.rim) == "string" then
        ns:Paint(s.rim, "SetVertexColor", p.rim, 1)
    elseif type(p.rim) == "table" then
        ns:Unpaint(s.rim, "SetVertexColor")
        s.rim:SetVertexColor(p.rim[1], p.rim[2], p.rim[3], 1)
    end
end
local function AuraParts(b, p)
    local s = rawget(b, "scAura")
    if s then return s end
    s = {}
    b.scAura = s
    s.mask = ns.StarcutMask(b, "facet", b, 0)
    local layer = CreateFrame("Frame", nil, b)               -- (over the cooldown's sweep)
    layer:SetAllPoints()
    layer:SetFrameLevel((b.GetFrameLevel and b:GetFrameLevel() or 1) + 4)
    s.layer = layer
    if p.gameEdge then
        s.edgeMask = ns.StarcutMask(b, "facet", b, 1)
    elseif not p.noRim then
        s.rim = layer:CreateTexture(nil, "BORDER")
        s.rim:SetTexture(SC .. "facet_ring")
        s.artFile = "facet_ring"
        s.rim:SetPoint("TOPLEFT", b, "TOPLEFT", -1, 1)
        s.rim:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 1, -1)
        p.rim = p.rim or "@scRim"
        RimPaint(s, p)
    end
    local cd = p.cooldown
    if type(cd) == "table" and cd.CreateTexture and not p.noTimer then      -- the time's plate: under the number, over the sweep
        s.plate = cd:CreateTexture(nil, "ARTWORK")
        s.plate:SetTexture(SC .. "bar_mask")
        s.plate:SetHeight(9)
        s.plate:SetPoint("LEFT", b, "BOTTOMLEFT", 2, 0)
        s.plate:SetPoint("RIGHT", b, "BOTTOMRIGHT", -2, 0)
        s.plate:SetVertexColor(0.03, 0.03, 0.05, 0.88)
        s.plate:Hide()
    end
    local count = p.count
    local host = type(count) == "table" and count.GetParent and count:GetParent() or nil
    if type(host) == "table" and host.CreateTexture then    -- the count's diamond: under the number
        s.stack = host:CreateTexture(nil, "ARTWORK", nil, 7)
        s.stack:SetTexture(SC .. "diamond")
        s.stack:SetSize(13, 13)
        s.stack:SetPoint("CENTER", b, "TOPRIGHT", -3, -3)
        s.stack:SetVertexColor(0.03, 0.03, 0.05, 0.92)
        s.stack:Hide()
    end
    s.crown = layer:CreateTexture(nil, "OVERLAY")             -- a boss's debuff: a crown on its upper edge
    ns.BadgeGlyph(s.crown, "crown")
    s.crown:SetSize(12, 8)
    s.crown:SetPoint("BOTTOM", b, "TOP", 0, -2)
    s.crown:Hide()
    return s
end
local function AuraApply(b)
    local p = auraButtons[b]
    if not p then return end
    local on = ns.StarcutAurasOn(p.frames) and true or false
    if not on and not rawget(b, "scAura") then return end      -- (never worn: nothing to take off)
    local s = AuraParts(b, p)
    if on and s.rim then
        local file = ns.StarcutArt("aura_ring", "facet_ring")
        if s.artFile ~= file then s.rim:SetTexture(SC .. file); s.artFile = file end
    end
    -- Native countdown font strings may be created after the first aura update.
    -- Retry discovery on a later safe repaint without reapplying masks or borders.
    local retryTimer = on and not p.noTimer and not s.timeText and type(p.cooldown) == "table"
        and p.cooldown.GetCountdownFontString and not InCombatLockdown()
    -- Match the timer plate to the font scale without touching native cooldown state.
    if on and s.plate then
        local height = math.max(9, math.ceil((p.timeSize or 9) * AuraFontScale()))
        if s.plateHeight ~= height then s.plate:SetHeight(height); s.plateHeight = height end
    end
    if s.on == on and not retryTimer then return end
    local changed = s.on ~= on
    s.on = on
    if changed then
        ns.StarcutMasked(p.icon, s.mask, on)
        if p.gameEdge then ns.StarcutMasked(p.gameEdge, s.edgeMask, on) end
        if s.rim then s.rim:SetShown(on) end
        local bd = rawget(b, "suiBorder")
        if type(bd) == "table" then
            if not p.borderOff and bd.SetShown then bd:SetShown(not on) end
            if type(bd.outer) == "table" and bd.outer.SetShown then bd.outer:SetShown(not on) end
        end
    end
    local cd = p.cooldown
    if type(cd) == "table" then
        if changed and cd.SetSwipeTexture then pcall(cd.SetSwipeTexture, cd, on and (SC .. "facet") or ns.FLAT) end
        if not p.noTimer then
            if changed and cd.SetHideCountdownNumbers then pcall(cd.SetHideCountdownNumbers, cd, not (on or p.numbers == true)) end
            local fs = s.timeText
            if not fs and on and cd.GetCountdownFontString then
                local ok, got = pcall(cd.GetCountdownFontString, cd)
                fs = ok and type(got) == "table" and got.SetPoint and got or false
                s.timeText = fs
                if fs and fs.GetFont then
                    local okF, font, size, flags = pcall(fs.GetFont, fs)
                    if okF and type(font) == "string" and type(size) == "number" then s.timeFont = { font, size, flags } end
                end
            end
            if fs then                                         -- the game's own countdown, moved onto the plate
                pcall(fs.ClearAllPoints, fs)
                if on then
                    ns:Font(fs, p.timeSize or 9)
                    pcall(fs.SetPoint, fs, "CENTER", b, "BOTTOM", 0, 0)
                    if s.plate then s.plate:SetShown(s.timed == true) end
                else
                    if s.timeFont then pcall(fs.SetFont, fs, s.timeFont[1], s.timeFont[2], s.timeFont[3]) end
                    pcall(fs.SetPoint, fs, "CENTER", cd, "CENTER", 0, 0)
                end
            end
        end
    end
    if not changed then return end
    local count = p.count
    if type(count) == "table" and count.SetPoint then
        count:ClearAllPoints()
        if on then
            count:SetPoint("CENTER", b, "TOPRIGHT", -3, -3)
            count:SetJustifyH("CENTER")
        else
            count:SetPoint("BOTTOMRIGHT", 1, 0)
            count:SetJustifyH("RIGHT")
        end
    end
    if not on then
        if s.plate then s.plate:Hide() end
        if s.stack then s.stack:Hide() end
        s.crown:Hide()
        if type(p.icon) == "table" and p.icon.SetVertexColor and not p.gameIcon then p.icon:SetVertexColor(1, 1, 1) end
        s.dimValue, s.dimIcon = nil, nil
    end
end
function ns:StarcutAura(b, parts)
    if type(b) ~= "table" or not b.CreateTexture or type(parts) ~= "table" then return end
    auraButtons[b] = parts
    pcall(AuraApply, b)
end
-- The rim's color: a role ("@scRim", "@accent") or r, g, b.
function ns.StarcutAuraRim(b, r, g, bl)
    local p = auraButtons[b]
    if not p then return end
    if type(r) == "string" then
        p.rim = r
    elseif type(r) == "number" and type(g) == "number" and type(bl) == "number" then
        local c = type(p.rimRGB) == "table" and p.rimRGB or {}
        c[1], c[2], c[3] = r, g, bl
        p.rimRGB, p.rim = c, c
    else
        return
    end
    local s = rawget(b, "scAura")
    if s then RimPaint(s, p) end
end
-- What the icon holds now: is its time running (the plate), has it a count (the diamond), is it a boss's
-- (the crown), should it be darker (somebody else's debuff on an enemy).
function ns.StarcutAuraSet(b, timed, stack, boss, dim)
    local p = auraButtons[b]
    local s = p and rawget(b, "scAura")
    if not s then return end
    local on = s.on == true
    s.timed = timed == true
    local function shown(t, want)
        if t and t:IsShown() ~= want then t:SetShown(want) end
    end
    shown(s.plate, on and s.timed and s.timeText ~= nil and s.timeText ~= false)
    shown(s.stack, on and stack == true)
    shown(s.crown, on and boss == true)
    if type(p.icon) == "table" and p.icon.SetVertexColor then
        local v = (on and dim == true) and 0.6 or 1
        if p.gameIcon or s.dimValue ~= v or s.dimIcon ~= p.icon then
            p.icon:SetVertexColor(v, v, v); s.dimValue, s.dimIcon = v, p.icon
        end
    end
end
-- Both at once, from the aura itself. `mine`: rimmed as your own; `foe`: on a unit you can attack.
function ns.StarcutAuraLook(b, a, debuff, mine, foe)
    if not auraButtons[b] or type(a) ~= "table" then return end
    if mine then ns.StarcutAuraRim(b, "@accent")
    elseif debuff then ns.StarcutAuraRim(b, ns:DebuffColor(a.dispelName))
    else ns.StarcutAuraRim(b, "@scRim") end
    local apps = a.applications
    local stack = not Secret(apps) and type(apps) == "number" and apps > 1
    ns.StarcutAuraSet(b, ns.AuraTimed(a), stack, debuff and ns.AuraIsBoss(a), debuff and foe and ns.AuraIsOthers(a))
end
local aurasWere
function ns:ApplyStarcutAuras()
    local now = ns.StarcutAurasOn(true) and 2 or (ns.db and ns.db.starcutAuras ~= false and 1 or 0)
    if aurasWere == now then return 0 end                    -- (asked after every switch: only a change is drawn)
    local first = aurasWere == nil
    aurasWere = now
    local n = 0
    for b in pairs(auraButtons) do pcall(AuraApply, b); n = n + 1 end
    if not first and ns.ApplyAuraDesign and not InCombatLockdown() then pcall(ns.ApplyAuraDesign, ns) end     -- (rows: the room between them)
    return n
end
ns:OnFrameStyle(function() for b in pairs(auraButtons) do pcall(AuraApply, b) end end)
function ns.StarcutAuraCount() local n = 0; for _ in pairs(auraButtons) do n = n + 1 end return n end   -- (14.0: the memory check)

-- (14.0, Starcut ideas 128 and 129) Your own buffs and debuffs (the rows of Auras.lua) under Starcut:
--   a new one pops   a soft light the shape of the cut icon grows out of it and fades, once (the game's animation)
--   one running out  its cut rim turns to the warning color in its last ns.STARCUT_AURA_TIME.warn seconds, and
--                    blinks while motion is allowed (not with "Safe flashing"; steady otherwise)
-- The time left may be hidden from add-ons in a fight. It is never worked out then: the game itself turns its own
-- clock for that aura into the rim's strength through a curve (C_UnitAuras.GetAuraDuration and
-- EvaluateRemainingDuration), and only for an aura already known to run out (its length was readable before);
-- where the game cannot, the rim stays as it is. The pop keeps to Starcut's motion and its budget of animations
-- starting at once; nothing new is seen in the first moment a row is shown, or just after a loading screen.
ns.STARCUT_AURA_TIME = { warn = 5, blink = 0.25, pop = 0.40, popScale = 1.55, popAlpha = 0.85 }
-- Which auras are new: each row's auras of the round before, by the game's own number for each (auraInstanceID).
local auraRound = {}
function ns.StarcutAuraRound(group)
    local g = auraRound[group]
    if not g then auraRound[group] = { cur = {} }; return false end
    g.prev, g.cur = g.cur, {}
    return true
end
function ns.StarcutAuraNew(group, a)
    local g = auraRound[group]
    local id = type(a) == "table" and a.auraInstanceID
    if not g or type(id) ~= "number" or Secret(id) then return false end
    g.cur[id] = true
    return g.prev ~= nil and not g.prev[id]
end
function ns.StarcutAuraForget(group) auraRound[group] = nil end
-- How long the aura has, as far as can be told without a hidden value: seconds, or nil.
function ns.StarcutAuraLeft(a, now)
    if type(a) ~= "table" or type(now) ~= "number" then return nil end
    local e, d = a.expirationTime, a.duration
    if Secret(e) or Secret(d) or type(e) ~= "number" or type(d) ~= "number" or d <= 0 or e <= 0 then return nil end
    return math.max(0, e - now)
end
-- The rim's strength for `left` seconds (nil: not known), in a blink's `lit` half or not: 1 warning, 0 none.
function ns.StarcutAuraWarn(left, lit, blinks)
    if type(left) ~= "number" or left > ns.STARCUT_AURA_TIME.warn then return 0 end
    if blinks and not lit then return 0 end
    return 1
end
local function PopFx(b, s)
    if s.pop == nil then
        s.pop = false
        local t = s.layer:CreateTexture(nil, "OVERLAY", nil, 3)
        t:SetTexture(SC .. "facet_glow")
        t:SetAllPoints(b)
        if t.SetBlendMode then t:SetBlendMode("ADD") end
        t:SetAlpha(0)
        if not t.CreateAnimationGroup then return nil end
        local ok, g = pcall(t.CreateAnimationGroup, t)
        if not ok or not g then return nil end
        local A = ns.STARCUT_AURA_TIME
        local fade, grow
        if not pcall(function()
            fade = g:CreateAnimation("Alpha"); fade:SetFromAlpha(A.popAlpha); fade:SetToAlpha(0)
            grow = g:CreateAnimation("Scale")
            grow:SetScaleFrom(0.8, 0.8); grow:SetScaleTo(A.popScale, A.popScale)   -- (the names WoW Forever has)
            if grow.SetSmoothing then grow:SetSmoothing("OUT") end
        end) then return nil end
        s.pop = { tex = t, group = g, parts = { fade, grow } }
    end
    return s.pop or nil
end
-- A new aura on button `b`: it pops, when it may. True when it played.
function ns.StarcutAuraPop(b, now)
    local p = auraButtons[b]
    local s = p and rawget(b, "scAura")
    if not (s and s.on and s.layer) then return false end
    if not (ns.StarcutMotion and ns.StarcutMotion()) then return false end
    if ns.StarcutBudget and not ns.StarcutBudget(now or GetTime()) then return false end
    local fx = PopFx(b, s)
    if not fx then return false end
    local r, g, bl
    if type(p.rim) == "table" then r, g, bl = p.rim[1], p.rim[2], p.rim[3]
    else r, g, bl = ns:Role(type(p.rim) == "string" and p.rim or "@accent") end
    fx.tex:SetVertexColor(r, g, bl, 1)
    local T = ns.StarcutTime and ns.StarcutTime(ns.STARCUT_AURA_TIME.pop) or ns.STARCUT_AURA_TIME.pop
    for _, a in ipairs(fx.parts) do a:SetDuration(T) end
    pcall(fx.group.Stop, fx.group)
    local ok = pcall(fx.group.Play, fx.group)
    b.scPopped = ok
    return ok
end
-- The game's clock for an aura, turned by the game into 1 in its last seconds and 0 before.
local warnCurve
local function WarnCurve()
    if warnCurve == nil then
        warnCurve = false
        pcall(function()
            local c = C_CurveUtil.CreateCurve()
            if c.SetType and Enum and Enum.LuaCurveType and Enum.LuaCurveType.Step then c:SetType(Enum.LuaCurveType.Step) end
            c:AddPoint(0, 1); c:AddPoint(ns.STARCUT_AURA_TIME.warn, 0)
            warnCurve = c
        end)
    end
    return warnCurve or nil
end
-- What button `b` holds now (its unit and aura), for the warning rim. `a` nil: nothing to watch.
local timedIDs, timedCount = {}, 0                           -- auraInstanceID -> true once its length was readable
local watched = setmetatable({}, { __mode = "k" })
local warnTicker
local function WarnTex(b, s)
    if not s.warn then
        s.warn = s.layer:CreateTexture(nil, "BORDER", nil, 1)
        s.warn:SetTexture(SC .. "facet_ring")
        s.warn:SetPoint("TOPLEFT", b, "TOPLEFT", -1, 1)
        s.warn:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 1, -1)
        s.warn:SetAlpha(0)
    end
    return s.warn
end
local blinkLit = true
local function WarnOne(b, w, now)
    local s = rawget(b, "scAura")
    if not (s and s.on and s.layer and b.IsShown and ns.Yes(b:IsShown())) then if s and s.warn then s.warn:SetAlpha(0) end; return end
    local t = WarnTex(b, s)
    t:SetVertexColor(ns:Signal("warn"))
    local blinks = ns.StarcutMotion and ns.StarcutMotion() and ns:Flashy()
    local left = ns.StarcutAuraLeft(w.aura, now)
    if left then t:SetAlpha(ns.StarcutAuraWarn(left, blinkLit, blinks)); return end
    if not w.timed or (blinks and not blinkLit) then t:SetAlpha(0); return end
    -- hidden: the game's own clock through the curve (never looked at here), or nothing
    local curve = WarnCurve()
    local fn = C_UnitAuras and C_UnitAuras.GetAuraDuration
    if not (curve and type(fn) == "function" and type(w.id) == "number") or not pcall(function()
        local d = fn(w.unit, w.id)
        t:SetAlpha(d:EvaluateRemainingDuration(curve))
    end) then t:SetAlpha(0) end
end
function ns.StarcutAuraWarnTick(now)
    blinkLit = not blinkLit
    now = now or GetTime()
    local n = 0
    for b, w in pairs(watched) do pcall(WarnOne, b, w, now); n = n + 1 end
    return n
end
function ns.StarcutAuraWatch(b, unit, a)
    if not auraButtons[b] then return end
    if type(a) ~= "table" then
        watched[b] = nil
        local s = rawget(b, "scAura")
        if s and s.warn then s.warn:SetAlpha(0) end
        return
    end
    local id = a.auraInstanceID
    if Secret(id) or type(id) ~= "number" then id = nil end
    local timed = ns.AuraTimed(a)
    if id and timed ~= nil and (timedIDs[id] or nil) ~= (timed or nil) then  -- (known now: kept for when it is hidden)
        if timed and timedCount >= 300 then timedIDs, timedCount = {}, 0 end   -- (a long session: begun again)
        if timed then timedCount = timedCount + 1 end
        timedIDs[id] = timed or nil
    end
    local w = watched[b] or {}
    w.unit, w.aura, w.id = unit, a, id
    w.timed = (timed == true) or (timed == nil and id ~= nil and timedIDs[id] == true)
    watched[b] = w
    if not warnTicker and ns.Every then
        warnTicker = true
        ns:Every(ns.STARCUT_AURA_TIME.blink, "Starcut aura warning", function() if next(watched) then ns.StarcutAuraWarnTick() end end)
    end
    return w.timed
end

-- One of the game's own buff buttons (Frames.lua restyles them): its icon cut at the corners, and where it
-- had our box (`want`: it holds something, and is not one of the debuff slots the game shows and hides out
-- of our sight) a cut rim instead. The box is only made see-through, so Frames.lua's own care of it goes on.
function ns.StarcutAuraGame(btn, noBox, want)
    if type(btn) ~= "table" then return end
    local on = ns.StarcutAurasOn(false) and true or false
    local g = rawget(btn, "scGame")
    if not g then
        if not on then return end
        g = {}
        btn.scGame = g
    end
    local show = (on and not noBox and want) and true or false
    if g.on == on and g.show == show then return end
    g.on, g.show = on, show
    local icon = btn.Icon or btn.icon
    if type(icon) ~= "table" or not btn.CreateTexture then return end
    if on and not g.mask then g.mask = ns.StarcutMask(btn, "facet", icon, 0) end
    if g.mask then ns.StarcutMasked(icon, g.mask, on) end
    if noBox then return end
    if show and not g.rim then
        g.rim = btn:CreateTexture(nil, "OVERLAY", nil, 5)
        g.rim:SetTexture(SC .. "facet_ring")
        g.rim:SetPoint("TOPLEFT", icon, "TOPLEFT", -1, 1)
        g.rim:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 1, -1)
        ns:Paint(g.rim, "SetVertexColor", "@scRim", 1)
    end
    if g.rim then g.rim:SetShown(show) end
    local bd = rawget(btn, "suiBorder")
    if type(bd) == "table" and bd.SetAlpha then
        pcall(bd.SetAlpha, bd, on and 0 or 1)
        if type(bd.outer) == "table" and bd.outer.SetAlpha then pcall(bd.outer.SetAlpha, bd.outer, on and 0 or 1) end
    end
end

------------------------------------------------------------------------------------------
-- The rim of a frame's health bar says more than one thing: something on them you can remove comes first,
-- then threat. `why` is "dispel" or "threat"; no color takes that reason off again.
------------------------------------------------------------------------------------------
local RIM_ORDER = { "dispel", "threat" }
function ns.FrameRimTop(reasons)
    if type(reasons) ~= "table" then return nil end
    for _, why in ipairs(RIM_ORDER) do if reasons[why] then return why, reasons[why] end end
    return nil
end
-- The warning glow is separate from decorative bar glows. Fit only when its size changes.
local function GlowFit(glow, bar)
    local okW, w = pcall(bar.GetWidth, bar)
    local okH, h = pcall(bar.GetHeight, bar)
    if not (okW and okH) or Secret(w) or Secret(h) or type(w) ~= "number" or type(h) ~= "number"
        or w ~= w or h ~= h or w <= 0 or h <= 0 or w == math.huge or h == math.huge then return false end
    if glow.scW == w and glow.scH == h then return true end
    local x, y = w * 24 / 208, h * 16 / 32
    glow:ClearAllPoints()
    glow:SetPoint("TOPLEFT", bar, "TOPLEFT", -x, y)
    glow:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", x, -y)
    glow.scW, glow.scH = w, h
    return true
end
local function SameColor(a, c)
    return a and c and a[1] == c[1] and a[2] == c[2] and a[3] == c[3]
end
-- Re-evaluate the presentation even when the warning itself has not changed. Design/style switches,
-- resize and accessibility changes can change how the same warning must be drawn.
function ns.RefreshFrameRim(owner, bar)
    local reasons = type(bar) == "table" and rawget(bar, "scRimWhy")
    if not reasons then return end
    local top, c = ns.FrameRimTop(reasons)
    bar.scRimShown = top or "plain"
    local cut = ns.StarcutFrames(bar) and true or false
    local kind = ns.StarcutKind and ns.StarcutKind(bar) or rawget(bar, "scKind")
    local group = kind == "party" or kind == "raid"
    local design = group and ns.StarcutComponentDesign and ns.StarcutComponentDesign("groups") or "LEGACY"
    local renaissance = group and ns.StarcutArt and ns.StarcutArt("ring", "ring", design) ~= "ring"
    local quiet = renaissance and (kind == "raid" or design == "MINIMAL" or design == "COMPETITIVE")
    local edge = bar.sc and bar.sc.edge
    local bd = type(owner) == "table" and rawget(owner, "suiBorder")
    local raidBox = kind == "raid" and type(owner) == "table" and rawget(owner, "dispel")
    local borderColor = c
    if raidBox and top == "dispel" then borderColor = reasons.threat end
    local state = bar.scRimPainted
    if not state or state.edge ~= edge or state.border ~= bd or state.cut ~= cut or state.reason ~= top
        or state.design ~= design or state.renaissance ~= renaissance or (c and not SameColor(state.color,c))
        or (borderColor and not SameColor(state.borderColor,borderColor)) or (not borderColor and state.borderColor) then
        if type(edge) == "table" and edge.SetVertexColor then
            if c then ns:Unpaint(edge, "SetVertexColor"); edge:SetVertexColor(c[1], c[2], c[3], 1)
            else ns:Paint(edge, "SetVertexColor", "@scRim", 0.8) end
        end
        if type(bd) == "table" and bd.SetBackdropBorderColor then
            if borderColor then bd:SetBackdropBorderColor(borderColor[1], borderColor[2], borderColor[3], 1) else bd:SetBackdropBorderColor(0, 0, 0, 1) end
        end
        state = {edge=edge, border=bd, cut=cut, reason=top, design=design, renaissance=renaissance,
            color=c and {c[1],c[2],c[3]} or nil,
            borderColor=borderColor and {borderColor[1],borderColor[2],borderColor[3]} or nil}
        bar.scRimPainted = state
    end
    -- Classic raid cells use the separate outline. Retain the semantic state across design switches.
    if type(raidBox) == "table" then
        local dispel = reasons.dispel
        local show = not cut and dispel ~= nil
        if show and not SameColor(raidBox.scColor, dispel) then
            raidBox:SetBackdropBorderColor(dispel[1],dispel[2],dispel[3],1)
            raidBox.scColor={dispel[1],dispel[2],dispel[3]}
        end
        if raidBox:IsShown() ~= show then raidBox:SetShown(show) end
    end
    -- A semantic warning on a Renaissance group bar is solid, not modulated by decorative artwork.
    if edge and bar.sc and renaissance and kind == "party" then
        local file = c and "" or ns.StarcutArt("bar_edge", "", nil, "groups")
        if bar.sc.edgeArt ~= file then edge:SetTexture(file == "" and ns.FLAT or (SC .. file)); bar.sc.edgeArt = file end
    end
    local glow = rawget(bar, "scDispelGlow")
    local lit = top == "dispel" and cut and not quiet and bar.CreateTexture
    if lit and not glow then
        glow = bar:CreateTexture(nil, "BACKGROUND", nil, -8)
        glow:SetTexture(SC .. "bar_glow")
        if glow.SetBlendMode then glow:SetBlendMode("ADD") end
        bar.scDispelGlow = glow
        -- Compact raid bars no longer have a decorative glow resize hook; the semantic glow
        -- still needs to follow geometry when Legacy is active.
        if bar.HookScript and not bar.scRimSizeHook and not (bar.sc and bar.sc.glowHook) then
            bar.scRimSizeHook = true
            bar:HookScript("OnSizeChanged", function(self)
                if self.scRimOwner then ns.RefreshFrameRim(self.scRimOwner, self) end
            end)
        end
    end
    if glow then
        if lit and GlowFit(glow, bar) then
            if not SameColor(glow.scColor,c) then glow:SetVertexColor(c[1], c[2], c[3], 0.8); glow.scColor={c[1],c[2],c[3]} end
            if not glow:IsShown() then glow:Show() end
        elseif glow:IsShown() then glow:Hide() end
    end
end
function ns.FrameRim(owner, bar, why, r, g, b)
    if type(bar) ~= "table" or Secret(r) or Secret(g) or Secret(b) then return end
    if r ~= nil and (type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number") then return end
    local reasons = rawget(bar, "scRimWhy")
    if not reasons then
        if r == nil then return end
        reasons = {}
        bar.scRimWhy = reasons
    end
    if r ~= nil then
        local c = reasons[why] or {}
        if reasons[why] and c[1] == r and c[2] == g and c[3] == b and bar.scRimOwner == owner and bar.scRimPainted then return end
        c[1], c[2], c[3] = r, g, b
        reasons[why] = c
    else
        if not reasons[why] then return end
        reasons[why] = nil
    end
    bar.scRimOwner = owner
    ns.RefreshFrameRim(owner, bar)
end
-- The color of "you can remove this": that of what removes it (magic, curse, poison, disease) when the game
-- says which, the theme's accent when it does not.
function ns.DispelRimColor(kind)
    if not Secret(kind) and type(kind) == "string" and kind ~= "" and kind ~= "None" then
        local r, g, b = ns:DebuffColor(kind)
        return r, g, b
    end
    local a = ns.theme.accent
    return a[1], a[2], a[3]
end
-- A raid cell with something on it you can remove (RaidFrames.lua): under Starcut the cell's cut edge and a
-- glow take the color, and its square outline stays away; under Classic the outline takes it.
function ns.RaidDispelLook(b, aura)
    if type(b) ~= "table" or type(b.health) ~= "table" then return end
    if aura then ns.FrameRim(b, b.health, "dispel", ns.DispelRimColor(aura.dispelName))
    else ns.FrameRim(b, b.health, "dispel") end
end

------------------------------------------------------------------------------------------
-- Signs on party frames and raid cells
------------------------------------------------------------------------------------------
function ns.FrameBadgesOn() return ns.db and ns.db.frameBadges ~= false or false end

-- "AFK" and "DND": the game's own short words where it has them.
function ns.AwayWord(kind)
    local own = (kind == "afk") and _G.AFK or _G.DND
    if type(own) == "string" and own ~= "" and #own <= 6 then return own end
    return ns:Tr(kind == "afk" and "AFK" or "DND")
end

-- What the game says about a group member, into `s`. Every answer may be hidden: hidden is "no".
local function Ask(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, v = pcall(fn, ...)
    if not ok or Secret(v) then return nil end
    return v
end
ns.badgeReadyHold = 0                                      -- (a finished ready check stays up until then)
function ns.UnitBadgeState(unit, s)
    s = s or {}
    local role = Ask(UnitGroupRolesAssigned, unit)
    s.role = (role == "TANK" and "tank") or (role == "HEALER" and "healer") or (role == "DAMAGER" and "damage") or nil
    s.leader = Ask(UnitIsGroupLeader, unit) and true or false
    s.assist = not s.leader and Ask(UnitIsGroupAssistant, unit) and true or false
    local ready = Ask(GetReadyCheckStatus, unit)
    if ready == "ready" or ready == "notready" or ready == "waiting" then
        s.ready = ready
    elseif s.ready and (ns.badgeReadyHold or 0) > GetTime() then
        if s.ready == "waiting" then s.ready = "notready" end       -- (no answer by the end counts as not ready)
    else
        s.ready = nil
    end
    local sum = type(C_IncomingSummon) == "table" and Ask(C_IncomingSummon.HasIncomingSummon, unit)
    if sum then
        local status = Ask(C_IncomingSummon.IncomingSummonStatus, unit)
        sum = status == nil or status == 1                         -- (1: waiting for an answer)
    end
    s.summon = sum and true or false
    s.res = Ask(UnitHasIncomingResurrection, unit) and true or false
    s.offline = Ask(UnitIsConnected, unit) == false
    s.dead = not s.offline and Ask(UnitIsDeadOrGhost, unit) and true or false
    s.phased = not s.offline and Ask(UnitPhaseReason, unit) ~= nil
    s.afk = not s.offline and Ask(UnitIsAFK, unit) and true or false
    s.dnd = not s.offline and not s.afk and Ask(UnitIsDND, unit) and true or false
    local threat = Ask(UnitThreatSituation, unit)
    s.threat = (type(threat) == "number" and threat >= 2) and threat or nil
    return s
end
-- Which signs a frame shows, most pressing first, at most `max`. `skip`: signs this frame shows another way.
function ns.BadgeList(s, max, skip, out)
    out = out or {}
    local n = 0
    local function add(name)
        if n < (max or 4) and not (skip and skip[name]) then n = n + 1; out[n] = name end
    end
    if s.ready then add(s.ready) end
    if s.res then add("resurrect") end
    if s.summon then add("summon") end
    if s.offline then add("offline") elseif s.dead then add("dead") end
    if s.phased then add("phase") end
    if s.role then add(s.role) end
    if s.leader then add("leader") elseif s.assist then add("assist") end
    for i = n + 1, #out do out[i] = nil end
    return out, n
end

local badged = {}                                          -- every frame that carries signs
local dirty, ticking = true, false
local function Slot(st, i)
    local sl = st.slots[i]
    if sl then return sl end
    local o, layer = st.opt, st.layer
    sl = {}
    local size = o.size
    sl.bg = layer:CreateTexture(nil, "BACKGROUND")
    sl.bg:SetTexture(SC .. "diamond")
    sl.bg:SetSize(size, size)
    sl.bg:SetPoint("CENTER", st.owner, o.point, o.x + (i - 1) * o.step, o.y)
    sl.bg:SetVertexColor(0.04, 0.04, 0.06, 0.94)
    sl.ring = layer:CreateTexture(nil, "BORDER")
    sl.ring:SetTexture(SC .. "ring")
    sl.art = "ring"
    sl.ring:SetSize(size + 2, size + 2)
    sl.ring:SetPoint("CENTER", sl.bg, "CENTER", 0, 0)
    ns:Paint(sl.ring, "SetVertexColor", "@scRing", 1)
    sl.glyph = layer:CreateTexture(nil, "ARTWORK")
    local gs = math.max(8, math.floor(size * 0.62 + 0.5))
    sl.glyph:SetSize(gs, gs)
    sl.glyph:SetPoint("CENTER", sl.bg, "CENTER", 0, 0)
    st.slots[i] = sl
    return sl
end
local function SlotShow(sl, name, diamond, art, repaint)
    if name and (repaint or sl.name ~= name) then ns.BadgeGlyph(sl.glyph, name) end
    sl.name = name
    if name and diamond and sl.art ~= art then sl.ring:SetTexture(SC .. art); sl.art = art end
    sl.glyph:SetShown(name ~= nil)
    sl.bg:SetShown(name ~= nil and diamond)
    sl.ring:SetShown(name ~= nil and diamond)
end
-- An offline player's bar is gray (called again by the frame whenever it colors its bar).
function ns.FrameBadgeTint(f)
    local st = type(f) == "table" and rawget(f, "suiBadges")
    if not st or st.offline ~= true or type(f.health) ~= "table" then return false end
    f.health:SetStatusBarColor(0.42, 0.43, 0.46)
    return true
end
local function Refresh(f)
    local st = rawget(f, "suiBadges")
    if not st then return end
    local on = ns.FrameBadgesOn()
    local unit = f.unit
    if Secret(unit) then unit = nil end
    local live = on and type(unit) == "string" and rawget(f, "showcase") ~= true and rawget(f, "suiSample") ~= true
    if live then
        local okE, there = pcall(UnitExists, unit)
        live = okE and ns.Yes(there)
    end
    local s = st.state
    if st.unit ~= unit then
        for k in pairs(s) do s[k] = nil end
        st.unit = unit
    end
    if live then
        ns.UnitBadgeState(unit, s)
    else
        for k in pairs(s) do s[k] = nil end
    end
    local list, n = ns.BadgeList(s, st.opt.max, st.opt.skip, st.list)
    local away = (s.afk and "afk") or (s.dnd and "dnd") or nil
    local diamond = ns.StarcutFrames(f) and true or false
    local art = ns.StarcutArt and ns.StarcutArt("ring", "ring", nil, "groups") or "ring"
    local sig = table.concat(list, ",") .. "|" .. tostring(away) .. "|" .. tostring(diamond) .. "|" .. art
    if st.sig ~= sig or st.repaint then
        st.sig = sig
        for i = 1, math.max(n, #st.slots) do
            if i <= n then SlotShow(Slot(st, i), list[i], diamond, art, st.repaint) elseif st.slots[i] then SlotShow(st.slots[i], nil, diamond, art) end
        end
        st.repaint = nil
        if away and not st.plate then                        -- "AFK" / "DND" on a small plate
            local o = st.opt
            st.plate = st.layer:CreateTexture(nil, "BACKGROUND")
            st.plate:SetTexture(SC .. "bar_mask")
            st.plate:SetSize(34, 11)
            st.plate:SetPoint("CENTER", st.owner, o.platePoint, o.plateX, o.plateY)
            st.plate:SetVertexColor(0.04, 0.04, 0.06, 0.92)
            st.away = ns:NewText(st.layer, 8, "CENTER")
            st.away:SetPoint("CENTER", st.plate, "CENTER", 0, 0)
            st.away:SetTextColor(ns:Signal("warn"))
        end
        if st.plate then
            st.plate:SetShown(away ~= nil)
            st.away:SetText(away and ns.AwayWord(away) or "")
        end
        st.shown = n
    end
    -- the signs a raid cell showed its own way stay away while ours are up
    if st.opt.raid and live then
        if type(f.role) == "table" and f.role.SetText then f.role:SetText("") end
        if type(f.leader) == "table" and f.leader.Hide then f.leader:Hide() end
        if type(f.ready) == "table" and f.ready.Hide then f.ready:Hide() end
    end
    -- offline: the bar gray (and back to its own color when they return)
    local was = st.offline
    st.offline = live and s.offline or false
    if st.offline then ns.FrameBadgeTint(f)
    elseif was and st.opt.recolor then pcall(st.opt.recolor, f) end
    -- threat on the rim
    if live and s.threat and type(f.health) == "table" then
        local r, g, b = ns:Signal(s.threat >= 3 and "bad" or "warn")
        ns.FrameRim(f, f.health, "threat", r, g, b)
    elseif type(f.health) == "table" then
        ns.FrameRim(f, f.health, "threat")
    end
    -- a party member with something on them you can remove (a raid cell's own code sees to its own)
    if st.opt.dispel and type(f.health) == "table" then
        local readable = not (ns.aurasLocked and InCombatLockdown())      -- (a client that hides auras in a fight: not asked then)
        local a = live and readable and ns.GetAura and ns.GetAura(unit, 1, "HARMFUL|RAID") or nil
        if a then ns.FrameRim(f, f.health, "dispel", ns.DispelRimColor(a.dispelName)) else ns.FrameRim(f, f.health, "dispel") end
    end
end
ns.FrameBadgeRefresh = Refresh
-- Out of range: a party frame fades, as a raid cell does. (An offline player's frame is left alone.)
function ns.RangeAlpha(inRange, checked)
    if Secret(inRange) or Secret(checked) then return nil end
    return (checked and not inRange) and 0.45 or 1
end
local function Range(f)
    local st = rawget(f, "suiBadges")
    if not (st and st.opt.range) then return end
    local unit = f.unit
    if not ns.FrameBadgesOn() or type(unit) ~= "string" or rawget(f, "showcase") == true or ns.previewing then
        if st.faded then st.faded = nil; f:SetAlpha(1) end
        st.rangeAlpha = nil
        if ns.RangeWash then pcall(ns.RangeWash, f, f.health, nil, nil, true) end
        return
    end
    local ok, inRange, checked = pcall(UnitInRange, unit)
    if not ok then return end
    if ns.RangeWash then pcall(ns.RangeWash, f, f.health, inRange, checked) end
    local a = ns.RangeAlpha(inRange, checked)
    if a then
        if a ~= st.rangeAlpha and (a ~= 1 or st.faded) then f:SetAlpha(a) end
        st.rangeAlpha, st.faded = a, a ~= 1 or nil
    elseif f.SetAlphaFromBoolean then
        st.rangeAlpha = nil -- a restricted value cannot be cached or compared
        if pcall(f.SetAlphaFromBoolean, f, inRange, 1, 0.45) then st.faded = true end
    end
end
local EVENTS = { "GROUP_ROSTER_UPDATE", "PLAYER_ROLES_ASSIGNED", "PARTY_LEADER_CHANGED", "READY_CHECK", "READY_CHECK_CONFIRM",
                 "READY_CHECK_FINISHED", "INCOMING_SUMMON_CHANGED", "INCOMING_RESURRECT_CHANGED", "UNIT_PHASE", "PLAYER_FLAGS_CHANGED",
                 "UNIT_CONNECTION", "UNIT_THREAT_SITUATION_UPDATE", "UNIT_FLAGS", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED" }
local function Ticker()
    if ticking then return end
    ticking = true
    local ev = CreateFrame("Frame")
    for _, e in ipairs(EVENTS) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Signs on frames", function(_, event)
        if event == "READY_CHECK_FINISHED" then ns.badgeReadyHold = GetTime() + 6 end
        dirty = true
    end))
    local slow = 0
    ns:Every(0.5, "Signs on frames", function()
        slow = slow + 1
        local all = dirty or slow >= 4                      -- (every two seconds as well: what has no event of its own)
        if all then dirty, slow = false, 0 end
        for _, f in ipairs(badged) do
            local okS, shown = pcall(f.IsVisible or f.IsShown, f)
            if okS and not Secret(shown) and shown then
                if all then pcall(Refresh, f) end
                pcall(Range, f)
            end
        end
    end)
end
-- `kind`: "party" (a party frame) or "raid" (one of our raid cells).
local KINDS = {
    party = { size = 16, max = 4, point = "TOPRIGHT", x = -14, y = 0, step = -17, platePoint = "BOTTOMRIGHT", plateX = -30, plateY = 1,
              skip = { leader = true }, range = true, dispel = true },
    raid  = { size = 14, max = 3, point = "TOPLEFT", x = 8, y = -8, step = 13, platePoint = "BOTTOM", plateX = 0, plateY = 4, raid = true },
}
function ns.FrameBadgeSetup(f, kind, recolor)
    if type(f) ~= "table" or not f.CreateTexture or rawget(f, "suiBadges") then return end
    local base = KINDS[kind] or KINDS.party
    local o = {}
    for k, v in pairs(base) do o[k] = v end
    o.recolor = recolor
    local layer = CreateFrame("Frame", nil, f)
    layer:SetAllPoints()
    layer:SetFrameLevel((f.GetFrameLevel and f:GetFrameLevel() or 1) + 9)
    f.suiBadges = { owner = f, opt = o, layer = layer, slots = {}, state = {}, list = {} }
    badged[#badged + 1] = f
    Ticker()
    dirty = true
    return f.suiBadges
end
function ns:ApplyFrameBadges()                              -- the switch, the frame style or the theme changed
    for _, f in ipairs(badged) do
        local st = rawget(f, "suiBadges")
        if st then st.sig = nil end
        if type(f.health) == "table" and f.health.scRimWhy then pcall(ns.RefreshFrameRim, f, f.health) end
        pcall(Refresh, f)
        pcall(Range, f)
    end
    if not ns.FrameBadgesOn() and ns.RefreshRaidSigns then pcall(ns.RefreshRaidSigns) end     -- (a raid cell's own signs come back)
    return #badged
end
ns:OnFrameStyle(function() ns:ApplyFrameBadges() end)
ns:OnTheme(function()
    dirty = true
    for _, f in ipairs(badged) do
        local st = rawget(f, "suiBadges")
        if st then st.repaint = true end
        if type(f.health) == "table" and f.health.scRimWhy then f.health.scRimPainted = nil end
    end
end)
