local _, ns = ...

------------------------------------------------------------------------------------------
-- (14.0) Starcut on the add-on's own controls, the minimap and the item slots.
--
-- Under Starcut a button wears a small gem on each side, a switch's knob, a slider's thumb and a scroll
-- bar's thumb are cut gems, a close button sits in a diamond, bullets and finished objectives are gems,
-- the square minimap has its corners cut, its zone and clock sit on pointed plates, and three small gems
-- under the map say how far through the level you are (blue while rested), whether mail is waiting and
-- how worn your gear is. Nothing here changes where a control is or how large its click area is: every
-- piece is a picture on top. With "Starcut on frames only", with the Classic frame style, or with the
-- two switches below off, each control is the box it was.
--   starcutControls  buttons, switches, sliders, scroll bars, close buttons, bullets, the resize grip
--   starcutMinimap   the minimap's cut corners, plates, icon diamonds and status gems
------------------------------------------------------------------------------------------
local SC = ns.MEDIA .. "starcut\\"

function ns.StarcutControlsOn() return ns.StarcutOn() and not (ns.db and ns.db.starcutControls == false) end
function ns.StarcutMinimapOn() return ns.StarcutOn() and not (ns.db and ns.db.starcutMinimap == false) end
local SCOPE = { controls = ns.StarcutControlsOn, minimap = ns.StarcutMinimapOn, all = function() return ns.StarcutOn() end }

-- Everything that follows the look: `fn(obj, on)` is called now and whenever the look is switched.
-- scope: "controls" (the usual), "minimap", or "all" (plain Starcut, as bag slots follow it).
local followers = setmetatable({}, { __mode = "k" })
local lastState = {}
function ns:StarcutFollow(obj, fn, scope)
    if type(obj) ~= "table" or type(fn) ~= "function" then return false end
    scope = SCOPE[scope] and scope or "controls"
    followers[obj] = { fn, scope }
    pcall(fn, obj, SCOPE[scope]() and true or false)
    return true
end
-- (a switch was flipped, or the frame style changed: everything follows, once)
function ns:ApplyStarcutControls(force)
    local changed = force and true or false
    for scope, fn in pairs(SCOPE) do
        local now = fn() and true or false
        if lastState[scope] ~= now then lastState[scope] = now; changed = true end
    end
    if not changed then return 0 end
    local n = 0
    for obj, e in pairs(followers) do
        n = n + 1
        pcall(e[1], obj, lastState[e[2]])
    end
    return n
end
for scope, fn in pairs(SCOPE) do lastState[scope] = fn() and true or false end

local function Piece(host, layer, sub, file, size)
    local t = host:CreateTexture(nil, layer, nil, sub or 0)
    t:SetTexture(SC .. file)
    if size then t:SetSize(size, size) end
    t.sui = true
    return t
end

-- Buttons ------------------------------------------------------------------------------------------
-- Which dress a button takes: "close" (a small X: a diamond round it), "studs" (a gem on each side),
-- or "plain" (too small for studs, a tall tile, or inside the settings window's flat look).
function ns.StarcutButtonKind(text, w, h, inLook)
    w, h = tonumber(w) or 100, tonumber(h) or 24
    if text == "X" and w <= 30 then return "close" end
    if inLook or w < 44 or h < 16 or h > 34 then return "plain" end
    return "studs"
end
local function ButtonApply(b, on)
    local kind = rawget(b, "scKind")
    if on and not rawget(b, "scGems") then
        local g = {}
        if kind == "close" then
            local size = math.max(tonumber(rawget(b, "suiW")) or 22, 18) + 4      -- (its points reach just past the plate)
            g[1] = Piece(b, "ARTWORK", 1, "gem_ring", size)
            g[1]:SetPoint("CENTER")
            ns:Paint(g[1], "SetVertexColor", "@scRim", 1)
            g[2] = Piece(b, "HIGHLIGHT", 0, "gem_ring", size)                     -- (red under the mouse, as a close button is)
            g[2]:SetPoint("CENTER")
            g[2]:SetVertexColor(0.90, 0.22, 0.18, 1)
        else
            for i, side in ipairs({ "LEFT", "RIGHT" }) do
                local x = (i == 1) and 1 or -1                                     -- (a touch inside: buttons side by side keep their gems apart)
                local base = Piece(b, "OVERLAY", 2, "gem", 6)
                base:SetPoint("CENTER", b, side, x, 0)
                ns:Paint(base, "SetVertexColor", "@scRim", 1)
                local lit = Piece(b, "HIGHLIGHT", 0, "gem", 6)                    -- (lit in the accent under the mouse)
                lit:SetPoint("CENTER", b, side, x, 0)
                ns:Paint(lit, "SetVertexColor", "@accent", 1)
                g[#g + 1] = base; g[#g + 1] = lit
            end
        end
        b.scGems = g
    end
    local g = rawget(b, "scGems")
    if g then for _, t in ipairs(g) do t:SetShown(on) end end
    b.scGemsOn = on and true or false
end
function ns:StarcutButton(b, text, w, h)
    if type(b) ~= "table" or not b.CreateTexture then return end
    b.scKind = ns.StarcutButtonKind(text, w, h, rawget(b, "suiInLook") == true)
    if b.scKind ~= "plain" then ns:StarcutFollow(b, ButtonApply) end
    return b.scKind
end

-- Switches, sliders, scroll bars, the resize grip, the ring round the pointer -----------------------------
-- The knob's size as a gem: a little larger than the square or dot it replaces, still inside its track.
function ns.StarcutKnobSize(big, on) return (big and 16 or 10) + (on and 3 or 0) end
local function SwitchApply(c, on)
    local tick = c.tick
    if type(tick) ~= "table" then return end
    local big = rawget(c, "suiSwitch") == true
    local size = ns.StarcutKnobSize(big, on)
    if on then tick:SetTexture(SC .. "gem")
    else tick:SetTexture(rawget(c, "fill") and (ns.MEDIA .. "dot.tga") or ns.FLAT) end
    tick:SetSize(size, size)
    c.scKnob = on and true or false
end
function ns:StarcutSwitch(c) return ns:StarcutFollow(c, SwitchApply) end

local function SliderApply(c, on)
    local thumb = rawget(c, "scThumb")
    if type(thumb) ~= "table" then return end
    if on then thumb:SetTexture(SC .. "gem"); thumb:SetSize(16, 16)
    else thumb:SetTexture(ns.FLAT); thumb:SetSize(10, 16) end
    c.scThumbOn = on and true or false
end
function ns:StarcutSlider(c, thumb)
    if type(c) ~= "table" then return end
    c.scThumb = thumb
    return ns:StarcutFollow(c, SliderApply)
end

-- A scroll bar's thumb carries a gem in its middle. `thumb` is a texture that is shown and hidden as the
-- list needs it (the gem goes with it), or a frame of its own (`host` nil: the gem is drawn on it).
local function ThumbApply(thumb, on)
    local gem = rawget(thumb, "scGem")
    if not gem then return end
    thumb.scGemOn = on and true or false
    local shown = true
    if rawget(thumb, "scGemFollows") then shown = ns.Yes(thumb:IsShown()) end
    gem:SetShown(on and shown and true or false)
end
function ns:StarcutThumb(thumb, host, size)
    if type(thumb) ~= "table" or rawget(thumb, "scGem") then return end
    local owner = host or thumb
    if type(owner) ~= "table" or not owner.CreateTexture then return end
    local gem = Piece(owner, "OVERLAY", 3, "gem", size or 9)
    gem:SetPoint("CENTER", thumb, "CENTER", 0, 0)
    ns:Paint(gem, "SetVertexColor", "@accent", 1)
    gem:Hide()
    thumb.scGem = gem
    if host and hooksecurefunc then                          -- (a texture: the gem is shown and hidden with it)
        thumb.scGemFollows = true
        pcall(hooksecurefunc, thumb, "Show", function(self) if rawget(self, "scGemOn") == true then gem:Show() end end)
        pcall(hooksecurefunc, thumb, "Hide", function() gem:Hide() end)
    end
    return ns:StarcutFollow(thumb, ThumbApply)
end

local GRIP_GAME = "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up"
local function GripApply(tex, on)
    if on then
        tex:SetTexture(SC .. "grip")
        ns:Paint(tex, "SetVertexColor", "@scRim", 1)
    else
        ns:Unpaint(tex, "SetVertexColor")
        tex:SetTexture(GRIP_GAME)
        tex:SetVertexColor(1, 1, 1, 1)
    end
    tex.scGripOn = on and true or false
end
function ns:StarcutGrip(tex) return ns:StarcutFollow(tex, GripApply) end

local function CursorApply(tex, on)
    tex:SetTexture(on and (SC .. "ring") or (ns.MEDIA .. "ring.tga"))
    tex.scDiamond = on and true or false
end
function ns:StarcutCursor(tex) return ns:StarcutFollow(tex, CursorApply) end

-- Small marks -------------------------------------------------------------------------------------------
-- A gem written into a line of text, in a color (0..1): a bullet, a finished objective.
function ns.GemEscape(file, r, g, b)
    local function byte(v) return math.floor(math.max(0, math.min(1, tonumber(v) or 1)) * 255 + 0.5) end
    return format("|T%s%s:0:0:0:0:32:32:0:32:0:32:%d:%d:%d|t", SC, file, byte(r), byte(g), byte(b))
end
-- The bullet before a line of the patch notes: a gem in the accent, or the plain dot.
function ns.GemBullet()
    if not ns.StarcutControlsOn() then return "\226\128\162" end
    local a = ns.theme and ns.theme.accent or { 1, 0.82, 0.3 }
    return ns.GemEscape("gem", a[1], a[2], a[3])
end
-- The tick after a finished objective: a gem with a tick in it, or `plain` (the game's own tick).
function ns.GemTick(plain)
    if not ns.StarcutControlsOn() then return plain end
    local r, g, b = 0.30, 0.90, 0.40
    if ns.Signal then r, g, b = ns:Signal("good") end
    return ns.GemEscape("gem_check", r, g, b)
end
-- A step of the setup: its bar gets a gem in its middle, colored as the bar is.
function ns:StarcutStep(dot, current)
    if type(dot) ~= "table" then return end
    local on = ns.StarcutControlsOn()
    local gem = rawget(dot, "scGem")
    if on and not gem then
        local host = dot.GetParent and dot:GetParent()
        if type(host) ~= "table" or not host.CreateTexture then return end
        gem = Piece(host, "OVERLAY", 1, "gem", 11)
        gem:SetPoint("CENTER", dot, "CENTER", 0, 0)
        dot.scGem = gem
    end
    if not gem then return end
    gem:SetShown(on)
    if current then ns:Paint(gem, "SetVertexColor", "@accent", 1) else ns:Paint(gem, "SetVertexColor", "faint", 0.9) end
    return gem
end
-- The page you are on in the settings' list: a small gem in the accent at its left edge.
function ns:StarcutPick(row, picked)
    if type(row) ~= "table" or not row.CreateTexture then return end
    local on = picked and ns.StarcutControlsOn() and true or false
    local gem = rawget(row, "scPick")
    if on and not gem then
        gem = Piece(row, "OVERLAY", 1, "gem", 7)
        gem:SetPoint("CENTER", row, "LEFT", 5, 0)
        ns:Paint(gem, "SetVertexColor", "@accent", 1)
        row.scPick = gem
    end
    if gem then gem:SetShown(on) end
    return on
end

-- A pointed plate under a piece of text (the zone's name, the clock, your money), drawn on `host` below
-- its text. `place(texture, out)` anchors a texture `out` pixels larger than the plate all round.
function ns:StarcutPlate(host, scope, place)
    if type(host) ~= "table" or not host.CreateTexture or type(place) ~= "function" then return end
    local p = {}
    p.edge = host:CreateTexture(nil, "ARTWORK", nil, -4)
    p.edge:SetTexture(ns.FLAT)
    place(p.edge, 1)
    ns:Paint(p.edge, "SetVertexColor", "@scRim", 0.8)
    p.fill = host:CreateTexture(nil, "ARTWORK", nil, -3)
    p.fill:SetTexture(ns.FLAT)
    place(p.fill, 0)
    ns:Paint(p.fill, "SetVertexColor", "@bg", 1)
    p.edge.sui, p.fill.sui = true, true
    if host.CreateMaskTexture and ns.StarcutMask then
        ns.StarcutMasked(p.edge, ns.StarcutMask(host, "bar_mask", p.edge, 0), true)
        ns.StarcutMasked(p.fill, ns.StarcutMask(host, "bar_mask", p.fill, 0), true)
    end
    ns:StarcutFollow(p, function(self, on) self.edge:SetShown(on); self.fill:SetShown(on); self.on = on and true or false end, scope)
    return p
end

-- Item slots ---------------------------------------------------------------------------------------------
-- An item's square in a window (a vendor's goods, mail, the character sheet, the storage list): cut like
-- the bag slots, its cut rim in the item's quality color (ns.StarcutSlotRim), or the theme's rim.
local slots = setmetatable({}, { __mode = "k" })
function ns.StarcutSlotRim(btn, r, g, b, a)
    if type(btn) ~= "table" then return end
    if type(r) == "number" and not ns:IsSecret(r) then btn.scRimColor = { r, g, b, a or 1 } else btn.scRimColor = nil end
    local rim = rawget(btn, "scFacetRim")
    if not rim then return end
    local c = btn.scRimColor
    if c then
        ns:Unpaint(rim, "SetVertexColor")
        rim:SetVertexColor(c[1], c[2], c[3], c[4])
    else
        ns:Paint(rim, "SetVertexColor", "@scRim", 1)
    end
end
function ns:StarcutSlot(btn, icon, also)
    if type(btn) ~= "table" or not btn.CreateTexture or slots[btn] then return end
    slots[btn] = true
    ns:StarcutFacet(btn, { icon = icon, also = also, ownRim = true })
    ns.StarcutSlotRim(btn, nil)
end
-- How strong the cut rim of a bag slot is: junk (what "Sell junk" would sell, and gray items) is dimmed.
function ns.StarcutRimAlpha(junk) return junk and 0.45 or 1 end
-- The mark on an item you just picked up: a star in the accent under Starcut, the small square otherwise.
local function NewMarkApply(t, on)
    if on then
        t:SetTexture(SC .. "star"); t:SetSize(14, 14)
        if t.SetBlendMode then t:SetBlendMode("ADD") end
    else
        t:SetTexture(ns.FLAT); t:SetSize(7, 7)
        if t.SetBlendMode then t:SetBlendMode("BLEND") end
    end
    t.scStar = on and true or false
end
function ns:StarcutNewMark(t) return ns:StarcutFollow(t, NewMarkApply, "all") end

-- What a gem says -------------------------------------------------------------------------------------
local QUALITY = { [0] = { 0.62, 0.62, 0.62 }, { 1, 1, 1 }, { 0.12, 1, 0 }, { 0, 0.44, 0.87 }, { 0.64, 0.21, 0.93 }, { 1, 0.5, 0 }, { 0.9, 0.8, 0.5 }, { 0, 0.8, 1 } }
local STANDING = { { 0.8, 0.13, 0.13 }, { 0.8, 0.13, 0.13 }, { 0.75, 0.27, 0 }, { 0.9, 0.7, 0 }, { 0, 0.6, 0.1 }, { 0, 0.6, 0.1 }, { 0, 0.6, 0.1 }, { 0, 0.7, 0.7 } }
-- A gem's color for what it stands for:
--   "quality"     an item's quality (0 poor .. 7)
--   "reputation"  a standing (1 hated .. 8 exalted)
--   "difficulty"  a quest's level minus yours (`range`: how far below you it stays green, 8 if not given)
--   "durability"  percent left of your most worn piece
--   "xp"          true while rested
--   "mail"        true when mail is waiting
function ns.GemColor(kind, value, range)
    if kind == "quality" then
        local c = QUALITY[tonumber(value) or 1] or QUALITY[1]
        return c[1], c[2], c[3]
    elseif kind == "reputation" then
        local c = STANDING[math.max(1, math.min(8, math.floor(tonumber(value) or 4)))]
        return c[1], c[2], c[3]
    elseif kind == "difficulty" then
        local d = tonumber(value) or 0
        if d >= 5 then return 1, 0.1, 0.1 elseif d >= 3 then return 1, 0.5, 0.25 elseif d >= -2 then return 1, 0.82, 0
        elseif d >= -(tonumber(range) or 8) then return 0.25, 0.75, 0.25 end
        return 0.5, 0.5, 0.5
    elseif kind == "durability" then
        local p = tonumber(value) or 100
        if not ns.Signal then return 1, 1, 1 end
        return ns:Signal(p > 50 and "good" or (p > 20 and "warn" or "bad"))
    elseif kind == "xp" then
        if value then return 0.25, 0.55, 1 end
        local a = ns.theme and ns.theme.accent or { 1, 0.82, 0.3 }
        return a[1], a[2], a[3]
    elseif kind == "mail" then
        if value then return 1, 0.82, 0.1 end
        return 0.45, 0.45, 0.45
    end
    return 1, 1, 1
end
-- How full a gem is, 0..1 (nothing readable: empty).
function ns.GemFill(cur, max)
    if type(cur) ~= "number" or type(max) ~= "number" or ns:IsSecret(cur) or ns:IsSecret(max) or max <= 0 then return 0 end
    return math.max(0, math.min(1, cur / max))
end
-- The three status gems under the minimap, from what the game says (`s`: xp, xpMax, rested, level,
-- maxLevel, standing, repCur, repMax, mail, durability). Each: fill 0..1, color, and for the gear gem
-- whether it is cracked (20% or less left). At the top level the first gem is the faction you watch.
function ns.StatusGems(s)
    s = type(s) == "table" and s or {}
    local out = {}
    local top = type(s.level) == "number" and type(s.maxLevel) == "number" and s.level >= s.maxLevel
    if top and type(s.standing) == "number" then
        out.xp = { kind = "reputation", fill = ns.GemFill(s.repCur, s.repMax), color = { ns.GemColor("reputation", s.standing) } }
    elseif top then
        out.xp = { kind = "top", fill = 1, color = { ns.GemColor("xp", false) } }
    else
        local rested = type(s.rested) == "number" and s.rested > 0
        out.xp = { kind = rested and "rested" or "xp", fill = ns.GemFill(s.xp, s.xpMax), color = { ns.GemColor("xp", rested) } }
    end
    local mail = s.mail and true or false
    out.mail = { lit = mail, fill = mail and 1 or 0, color = { ns.GemColor("mail", mail) } }
    local d = type(s.durability) == "number" and math.max(0, math.min(100, s.durability)) or 100
    out.gear = { percent = d, fill = 1, cracked = d <= 20, color = { ns.GemColor("durability", d) } }
    return out
end

local function Readable(fn, ...)
    if type(fn) ~= "function" then return nil end
    local ok, a, b = pcall(fn, ...)
    if not ok or ns:IsSecret(a) then return nil end
    return a, b
end
local function ReadStatus()
    local s = {}
    s.xp, s.xpMax = Readable(UnitXP, "player"), Readable(UnitXPMax, "player")
    s.rested = Readable(GetXPExhaustion)
    s.level, s.maxLevel = Readable(UnitLevel, "player"), Readable(GetMaxPlayerLevel)
    local d = C_Reputation and Readable(C_Reputation.GetWatchedFactionData)
    if type(d) == "table" and type(d.reaction) == "number" and type(d.currentStanding) == "number"
        and type(d.currentReactionThreshold) == "number" and type(d.nextReactionThreshold) == "number" then
        s.standing, s.repName = d.reaction, d.name
        s.repCur, s.repMax = d.currentStanding - d.currentReactionThreshold, d.nextReactionThreshold - d.currentReactionThreshold
    end
    s.mail = ns.Yes(Readable(HasNewMail))
    local okD, low = pcall(ns.LowestDurability, ns)
    s.durability = (okD and type(low) == "number" and not ns:IsSecret(low)) and low or 100
    return s
end

-- The minimap ------------------------------------------------------------------------------------------
-- Is the square minimap cut at its corners? Not while it is round or a diamond, and not on Celestial,
-- whose star chart runs its degree marks along the square's edges.
function ns.StarcutMinimapCut()
    if not ns.minimapParts or not ns.StarcutMinimapOn() then return false end
    if ns.db and (ns.db.minimapRound or ns.db.minimapDiamond) then return false end
    return ns.style ~= "CELESTIAL"
end
function ns.StarcutMinimapMask() return SC .. "map_cut" end
local cutRim
function ns:StarcutMinimapRim(on)
    if on and not cutRim and type(Minimap) == "table" then
        cutRim = CreateFrame("Frame", nil, Minimap)
        cutRim:SetAllPoints()
        cutRim:SetFrameLevel((Minimap:GetFrameLevel() or 1) + 3)
        local t = Piece(cutRim, "OVERLAY", 0, "map_cut_ring")
        t:SetAllPoints()
        ns:Paint(t, "SetVertexColor", "@scRing", 1)
    end
    if cutRim then cutRim:SetShown(on and true or false) end
    ns.minimapCut = on and true or false
end

local GEM = 13
local function GemFrame(host, i, n)
    local f = CreateFrame("Frame", nil, host)
    f:SetSize(GEM, GEM)
    f:SetPoint("LEFT", host, "LEFT", (i - 1) * (GEM + 4), 0)
    f.fill = Piece(f, "ARTWORK", 0, "gem")
    f.fill:SetPoint("BOTTOM")
    f.fill:SetSize(GEM, GEM)
    f.crack = Piece(f, "OVERLAY", 0, "gem_crack")
    f.crack:SetAllPoints()
    f.crack:SetVertexColor(0, 0, 0, 0.9)
    f.crack:Hide()
    f.ring = Piece(f, "OVERLAY", 1, "gem_ring")
    f.ring:SetAllPoints()
    ns:Paint(f.ring, "SetVertexColor", "@scRing", 1)
    f:EnableMouse(true)
    f:SetScript("OnEnter", function(self)
        if not GameTooltip or type(self.tip) ~= "string" then return end
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:SetText(self.tip, 1, 1, 1)
        if self.tip2 then GameTooltip:AddLine(self.tip2, 0.8, 0.8, 0.8) end
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
    host[n] = f
    return f
end
local function GemShow(f, g)
    local fill = math.max(0, math.min(1, g.fill or 0))
    if fill < 0.04 then f.fill:Hide()
    else
        f.fill:SetHeight(GEM * fill)
        f.fill:SetTexCoord(0, 1, 1 - fill, 1)                -- (filled from the bottom point up)
        f.fill:SetVertexColor(g.color[1], g.color[2], g.color[3], 1)
        f.fill:Show()
    end
    f.crack:SetShown(g.cracked and true or false)
    f.state = g
end
function ns:StatusGemsTick()
    local host = ns.statusGems
    if not host or not ns.Yes(host:IsShown()) then return end
    local s = ReadStatus()
    local g = ns.StatusGems(s)
    GemShow(host.xp, g.xp); GemShow(host.mail, g.mail); GemShow(host.gear, g.gear)
    if g.xp.kind == "reputation" then
        host.xp.tip = (type(s.repName) == "string" and not ns:IsSecret(s.repName)) and s.repName or ns:Tr("Reputation")
        host.xp.tip2 = format("%d%%", math.floor(g.xp.fill * 100 + 0.5))
    else
        host.xp.tip = format("%s: %d%%", ns:Tr("Experience"), math.floor(g.xp.fill * 100 + 0.5))
        host.xp.tip2 = g.xp.kind == "rested" and ns:Tr("Rested") or nil
    end
    host.mail.tip = ns:Tr(g.mail.lit and "Mail waiting" or "No new mail")
    host.gear.tip = format("%s: %d%%", ns:Tr("Durability"), math.floor(g.gear.percent + 0.5))
    return g
end

-- Called by the minimap panel once it is built. parts: box, zone, clock, strip, items (the game's small
-- buttons moved under the panel).
function ns:StarcutMinimapDress(parts)
    if type(parts) ~= "table" or type(parts.box) ~= "table" or ns.minimapParts then return end
    ns.minimapParts = parts
    local box, clock = parts.box, parts.clock
    -- the zone's name and the clock on pointed plates
    ns:StarcutPlate(box, "minimap", function(t, out)
        t:SetPoint("TOPLEFT", box, "TOPLEFT", 8 - out, -3 + out)
        t:SetPoint("BOTTOMRIGHT", box, "TOPRIGHT", -8 + out, -21 - out)
    end)
    if type(clock) == "table" then
        ns:StarcutPlate(box, "minimap", function(t, out)
            t:SetPoint("TOPLEFT", clock, "TOPLEFT", -10 - out, 3 + out)
            t:SetPoint("BOTTOMRIGHT", clock, "BOTTOMRIGHT", 4 + out, -3 - out)
        end)
    end
    -- a diamond behind each of the game's small buttons under the map (mail, tracking, the calendar)
    local strip = parts.strip
    local rings = {}
    if type(strip) == "table" and strip.CreateTexture then
        for _, f in pairs(parts.items or {}) do
            if type(f) == "table" and f.IsShown then
                local ring = Piece(strip, "BACKGROUND", 0, "ring", 28)
                local ok = pcall(ring.SetPoint, ring, "CENTER", f, "CENTER", 0, 0)
                ns:Paint(ring, "SetVertexColor", "@scRing", 1)
                ring:Hide()
                if ok then rings[#rings + 1] = { ring, f } end
            end
        end
    end
    local ringsOn = false
    local function Rings()
        for _, e in ipairs(rings) do
            local ok, shown = pcall(e[2].IsShown, e[2])
            e[1]:SetShown(ringsOn and ok and ns.Yes(shown) or false)
        end
    end
    -- three status gems between the coordinates and the clock
    local gems = CreateFrame("Frame", nil, box)
    gems:SetSize(GEM * 3 + 8, GEM)
    gems:SetPoint("BOTTOM", box, "BOTTOM", 0, 5)
    GemFrame(gems, 1, "xp"); GemFrame(gems, 2, "mail"); GemFrame(gems, 3, "gear")
    gems:Hide()
    ns.statusGems = gems
    ns:StarcutFollow(gems, function(self, on)
        ringsOn = on and true or false
        Rings()
        self:SetShown(on)
        if on then pcall(ns.StatusGemsTick, ns) end
    end, "minimap")
    ns:Every(2, "Minimap gems", function()
        if not ringsOn then return end
        Rings()
        pcall(ns.StatusGemsTick, ns)
    end)
    if ns.ApplyMinimapShape then ns:After(0, function() pcall(ns.ApplyMinimapShape, ns) end) end
end

-- A pin of the atlas on the world map (a rare, a treasure, a node, a note of yours): a small gem in its
-- kind's color under Starcut, the plain square otherwise.
function ns.StarcutPin(tex, r, g, b, a)
    if ns.StarcutControlsOn() then
        tex:SetTexture(SC .. "gem"); tex:SetVertexColor(r, g, b, a or 1); tex:SetSize(10, 10)
        return true
    end
    tex:SetColorTexture(r, g, b, a or 1); tex:SetVertexColor(1, 1, 1, 1); tex:SetSize(7, 7)
    return false
end

-- The waypoint arrow sits in a diamond (not with the high-contrast arrow, which has its own outline).
local function ArrowApply(self, on)
    self.scGem:SetShown(on and not (ns.db and ns.db.contrastArrow) and true or false)
    self.scGemOn = on and true or false
end
function ns:StarcutArrow(arrow)
    if type(arrow) ~= "table" or not arrow.CreateTexture or rawget(arrow, "scGem") then return end
    local ring = Piece(arrow, "BACKGROUND", 1, "ring", 50)
    ring:SetPoint("CENTER", arrow.tex, "CENTER", 0, 0)
    ns:Paint(ring, "SetVertexColor", "@scRing", 1)
    arrow.scGem = ring
    ns:StarcutFollow(arrow, ArrowApply)
end
function ns.StarcutArrowLook(arrow) if type(arrow) == "table" and rawget(arrow, "scGem") then ArrowApply(arrow, ns.StarcutControlsOn()) end end

-- The frame style changed (or "Starcut on frames only"): the controls follow, and the minimap's shape.
ns:OnFrameStyle(function()
    ns:ApplyStarcutControls()
    for btn in pairs(slots) do                             -- (a rim made just now takes its color)
        local c = btn.scRimColor
        if c then ns.StarcutSlotRim(btn, c[1], c[2], c[3], c[4]) else ns.StarcutSlotRim(btn) end
    end
    if ns.minimapParts and ns.ApplyMinimapShape then pcall(ns.ApplyMinimapShape, ns) end
end)
