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
--   starcutGemsMore  (14.0) a second row of status gems: profession, honor level, guild online (off at first)
------------------------------------------------------------------------------------------
local SC = ns.MEDIA .. "starcut\\"

function ns.StarcutControlsOn() return ns.StarcutOn() and not (ns.db and ns.db.starcutControls == false) end
function ns.StarcutMinimapOn() return ns.StarcutOn() and not (ns.db and ns.db.starcutMinimap == false) end
local SCOPE = { controls = ns.StarcutControlsOn, minimap = ns.StarcutMinimapOn, all = function() return ns.StarcutOn() end }

-- Everything that follows the look: `fn(obj, on)` is called now and whenever the look is switched.
-- scope: "controls" (the usual), "minimap", or "all" (plain Starcut, as bag slots follow it).
local followers = setmetatable({}, { __mode = "k" })
local lastState = {}
local lastControlArt
function ns:StarcutFollow(obj, fn, scope)
    if type(obj) ~= "table" or type(fn) ~= "function" then return false end
    scope = SCOPE[scope] and scope or "controls"
    followers[obj] = { fn, scope }
    pcall(fn, obj, SCOPE[scope]() and true or false)
    return true
end
-- (a switch was flipped, or the frame style changed: everything follows, once)
function ns:ApplyStarcutControls(force)
    local art = ns.SignatureControlArt and ns.SignatureControlArt() or "gem_ring"
    local changed = force and true or lastControlArt ~= art
    lastControlArt = art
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
-- (14.0, Starcut idea 297) how many pieces follow the look (the memory check)
function ns.StarcutFollowCount() local n = 0; for _ in pairs(followers) do n = n + 1 end return n end

local function ControlArt()
    return ns.SignatureControlArt and ns.SignatureControlArt() or "gem_ring"
end
local function ControlRing(t)
    local art = ControlArt()
    if t.scControlArt ~= art then t:SetTexture(SC .. art); t.scControlArt = art end
end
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
    if g then for _, t in ipairs(g) do if kind == "close" then ControlRing(t) end; t:SetShown(on) end end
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
    if ns.SignatureBindArt then ns:SignatureBindArt(p.edge, "bar_edge", scope == "minimap" and "minimap" or "windows", ns.FLAT) end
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
    ns:StarcutFacet(btn, { icon = icon, also = also, ownRim = true, slot = true })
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
--   "profession"  how far up its ranks your best profession is (0..1)
--   "honor"       your honor level
--   "guild"       how many others of your guild are online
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
    elseif kind == "profession" then                       -- (14.0) how far up its ranks, 0..1: white, green, blue, purple, orange at the top
        local f = tonumber(value) or 0
        local c = QUALITY[f >= 1 and 5 or (f >= 0.75 and 4 or (f >= 0.5 and 3 or (f >= 0.25 and 2 or 1)))]
        return c[1], c[2], c[3]
    elseif kind == "honor" then                            -- (14.0) an honor level, in the same steps
        local l = tonumber(value) or 0
        local c = QUALITY[l >= 200 and 5 or (l >= 100 and 4 or (l >= 50 and 3 or (l >= 10 and 2 or 1)))]
        return c[1], c[2], c[3]
    elseif kind == "guild" then                            -- (14.0) how many others of your guild are online
        if (tonumber(value) or 0) > 0 and ns.Signal then return ns:Signal("good") end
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
-- maxLevel, standing, repCur, repMax, mail, durability; with `more`, also profRank, profMax, honorLevel,
-- honor, honorMax, guildOnline, guildTotal for the second row). Each: fill 0..1, color, and for the gear gem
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
    if s.more then                                         -- (14.0) the second row: profession, honor, guild
        local f = (type(s.profRank) == "number" and type(s.profMax) == "number") and ns.GemFill(s.profRank, s.profMax) or nil
        out.prof = { fill = f or 0, none = f == nil, color = { ns.GemColor("profession", f or 0) } }
        local hl = (type(s.honorLevel) == "number" and not ns:IsSecret(s.honorLevel)) and s.honorLevel or 0
        out.honor = { level = hl, fill = ns.GemFill(s.honor, s.honorMax), color = { ns.GemColor("honor", hl) } }
        local on, total = tonumber(s.guildOnline), tonumber(s.guildTotal)
        local others = on and math.max(0, on - 1) or 0
        local fill = 0
        if others > 0 then fill = math.max(0.3, ns.GemFill(others, math.max(1, (total or 1) - 1))) end
        out.guild = { inGuild = s.guildOnline ~= nil, online = others, total = total or 0, fill = fill, color = { ns.GemColor("guild", others) } }
    end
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
    if ns.StarcutGemsMoreOn() then                         -- (14.0) the second row, read only while it is shown
        s.more = true
        s.profs = {}
        if type(GetProfessions) == "function" and type(GetProfessionInfo) == "function" then
            local ok, p1, p2 = pcall(GetProfessions)
            if ok then
                for _, index in pairs({ p1, p2 }) do
                    if type(index) == "number" and not ns:IsSecret(index) then
                        local okI, name, _, rank, maxRank = pcall(GetProfessionInfo, index)
                        if okI and type(rank) == "number" and type(maxRank) == "number" and not ns:IsSecret(rank) and not ns:IsSecret(maxRank) and maxRank > 0 then
                            s.profs[#s.profs + 1] = { name = (type(name) == "string" and not ns:IsSecret(name)) and name or "?", rank = rank, max = maxRank }
                            if not s.profMax or rank / maxRank > s.profRank / s.profMax then s.profRank, s.profMax = rank, maxRank end
                        end
                    end
                end
            end
        end
        s.honorLevel, s.honor, s.honorMax = Readable(UnitHonorLevel, "player"), Readable(UnitHonor, "player"), Readable(UnitHonorMax, "player")
        if ns.Yes(Readable(IsInGuild)) and type(GetNumGuildMembers) == "function" then
            local ok, total, online = pcall(GetNumGuildMembers)       -- (the roster the game already has: nothing is asked of the server)
            if ok and type(total) == "number" and type(online) == "number" and not ns:IsSecret(total) and not ns:IsSecret(online) then
                s.guildTotal, s.guildOnline = total, online
            end
        end
    end
    return s
end
-- (14.0, ideas 254, 255 and 260) "More status gems": a second row under the minimap.
function ns.StarcutGemsMoreOn() return ns.db ~= nil and ns.db.starcutGemsMore == true end

-- The minimap ------------------------------------------------------------------------------------------
-- Is the square minimap cut at its corners? Not while it is round or a diamond, and not on Celestial,
-- whose star chart runs its degree marks along the square's edges.
function ns.StarcutMinimapCut()
    if not ns.minimapParts or not ns.StarcutMinimapOn() then return false end
    if ns.db and (ns.db.minimapRound or ns.db.minimapDiamond or (ns.db.minimapCut or "NONE") ~= "NONE") then return false end      -- (15.0: or a hexagon or shield)
    return ns.style ~= "CELESTIAL"
end
function ns.StarcutMinimapMask() return SC .. "map_cut" end
local cutRim, cutArt, cutFile
function ns:StarcutMinimapRim(on)
    if on and not cutRim and type(Minimap) == "table" then
        cutRim = CreateFrame("Frame", nil, Minimap)
        cutRim:SetAllPoints()
        cutRim:SetFrameLevel((Minimap:GetFrameLevel() or 1) + 3)
        local t = Piece(cutRim, "OVERLAY", 0, "map_cut_ring")
        cutArt, cutFile = t, "map_cut_ring"
        t:SetAllPoints()
        ns:Paint(t, "SetVertexColor", "@scRing", 1)
    end
    if on and cutArt then
        local file = ns.StarcutArt("map_cut_ring")
        if cutFile ~= file then cutArt:SetTexture(SC .. file); cutFile = file end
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
    f.scArtFile = "gem_ring"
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
    local file = ns.StarcutArt("gem_ring")
    if f.ring and f.scArtFile ~= file then f.ring:SetTexture(SC .. file); f.scArtFile = file end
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
ns.StatusGemFrame, ns.StatusGemShow = GemFrame, GemShow     -- (14.5) for the weekly gold gem (EconomyActivity.lua)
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
    local more = ns.statusGemsMore
    if g.prof and more and ns.Yes(more:IsShown()) then     -- (14.0) the second row
        GemShow(more.prof, g.prof); GemShow(more.honor, g.honor); GemShow(more.guild, g.guild)
        local lines = {}
        for _, p in ipairs(s.profs or {}) do lines[#lines + 1] = format("%s %d / %d", p.name, p.rank, p.max) end
        more.prof.tip = ns:Tr(g.prof.none and "No profession" or "Professions")
        more.prof.tip2 = #lines > 0 and table.concat(lines, "\n") or nil
        more.honor.tip = format(ns:Tr("Honor level %d"), g.honor.level)
        more.honor.tip2 = format("%d%%", math.floor(g.honor.fill * 100 + 0.5))
        if g.guild.inGuild then
            more.guild.tip = format(ns:Tr("Guild: %d online"), g.guild.online)
            more.guild.tip2 = format(ns:Tr("%d members"), g.guild.total)
        else
            more.guild.tip, more.guild.tip2 = ns:Tr("Not in a guild"), nil
        end
    end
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
    -- (14.0, ideas 254, 255 and 260) with "More status gems", a second row above them: your best profession (how
    -- far up its ranks), your honor level and your guild (how many others are online). The panel grows by one row
    -- for it, out of a fight only (the panel holds the minimap); the next look after a fight catches up.
    local more = CreateFrame("Frame", nil, box)
    more:SetSize(GEM * 3 + 8, GEM)
    more:SetPoint("BOTTOM", box, "BOTTOM", 0, 5 + GEM + 4)
    GemFrame(more, 1, "prof"); GemFrame(more, 2, "honor"); GemFrame(more, 3, "guild")
    more:Hide()
    more.want = false
    ns.statusGemsMore = more
    local baseH
    local function MoreFit()
        local want = (ringsOn and ns.StarcutGemsMoreOn()) and true or false
        if want == rawget(more, "want") then return want end
        if InCombatLockdown and InCombatLockdown() then return rawget(more, "want") end
        local okH, h = pcall(box.GetHeight, box)
        if not baseH and okH and type(h) == "number" and not ns:IsSecret(h) then baseH = h end
        if baseH then pcall(box.SetHeight, box, baseH + (want and (GEM + 4) or 0)) end
        more.want = want
        more:SetShown(want and not rawget(box, "suiPanelHidden"))
        return want
    end
    ns.StatusGemsMoreFit = MoreFit
    ns:StarcutFollow(gems, function(self, on)
        ringsOn = on and true or false
        Rings()
        self.suiOn = on and true or false                             -- (14.5, idea 185: a row under a round or diamond map, if chosen)
        self:SetShown(on and (not rawget(box, "suiPanelHidden") or (ns.StatusGemsRowOn and ns.StatusGemsRowOn())) or false)     -- (14.0: none under a round or diamond map)
        MoreFit()
        if on then pcall(ns.StatusGemsTick, ns) end
    end, "minimap")
    ns:Every(2, "Minimap gems", function()
        MoreFit()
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

------------------------------------------------------------------------------------------
-- (14.0, Starcut ideas 80, 87, 231, 233, 236, 237, 242, 243, 245, 251, 253) More of the game and the add-on in
-- diamonds: the quest item's button, the numbered stops on the map (the guide's and the planner's), the gold
-- advisor's prices, the tabs and the tick boxes and radio buttons of the game's windows, the gathered add-on
-- buttons, the game's bag bar, and a gem in an item's quality or a quest's difficulty color in a line of text.
-- Every piece is a picture: nothing is moved, sized or made clickable, and a secure button only gets pictures.
------------------------------------------------------------------------------------------

-- A gem in a line of text, in the color of an item's quality (0 poor .. 7), or of a quest's difficulty (its
-- level minus yours; `done`: a finished quest's ticked gem). "" without Starcut on the controls.
function ns.GemQuality(q)
    if not ns.StarcutControlsOn() or type(q) ~= "number" or ns:IsSecret(q) then return "" end
    return ns.GemEscape("gem", ns.GemColor("quality", q)) .. " "
end
function ns.GemDifficulty(diff, done)
    if not ns.StarcutControlsOn() then return "" end
    if done then return ns.GemTick("") .. " " end
    if type(diff) ~= "number" or ns:IsSecret(diff) then return "" end
    return ns.GemEscape("gem", ns.GemColor("difficulty", diff)) .. " "
end

-- The quest item's button in the tracker as a diamond: its icon cut to a diamond, a diamond rim round it (the
-- square's border set aside). The button is secure; only its pictures change (masks and shown or hidden).
local function QuestItemApply(b, on)
    local d = rawget(b, "scDiamond")
    if not d then return end
    ns.StarcutMasked(d.icon, d.mask, on)
    d.ring:SetShown(on)
    local border = rawget(b, "suiBorder")
    if type(border) == "table" and border.SetShown then
        border:SetShown(not on)
        local outer = rawget(border, "outer")
        if type(outer) == "table" and outer.SetShown then outer:SetShown(not on) end
    end
    b.scDiamondOn = on and true or false
end
function ns:StarcutQuestItem(b, icon)
    if type(b) ~= "table" or not b.CreateTexture or type(icon) ~= "table" or rawget(b, "scDiamond") then return end
    if not ns.StarcutMask then return end
    local mask = ns.StarcutMask(b, "diamond", b, 0)
    if not mask then return end
    local ring = Piece(b, "OVERLAY", 5, "ring")
    ring:SetPoint("TOPLEFT", b, "TOPLEFT", -2, 2)
    ring:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 2, -2)
    ns:Paint(ring, "SetVertexColor", "@scRim", 1)
    ring:Hide()
    b.scDiamond = { mask = mask, icon = icon, ring = ring }
    return ns:StarcutFollow(b, QuestItemApply)
end

-- A numbered dot on the world map (the guide's next stops, the planner's route) as a diamond: a little larger
-- than the dot, so its number still fits inside, with a dark line round it. `tex` fills its pin.
local function BadgeApply(tex, on)
    local host = rawget(tex, "scHost")
    if type(host) ~= "table" then return end
    tex:ClearAllPoints()
    if on then
        tex:SetTexture(SC .. "diamond")
        tex:SetPoint("TOPLEFT", host, "TOPLEFT", -4, 4)
        tex:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", 4, -4)
    else
        tex:SetTexture(ns.MEDIA .. "dot.tga")
        tex:SetAllPoints(host)
    end
    rawget(tex, "scRing"):SetShown(on)
    tex.scBadge = on and true or false
    local kind = rawget(tex, "scStopKind")                 -- (14.0: a planner stop's kind color, which only Starcut wears)
    if kind ~= nil then ns.StarcutStopPaint(tex, kind or nil) end
end
function ns:StarcutBadge(tex)
    if type(tex) ~= "table" or not tex.GetParent or rawget(tex, "scHost") then return end
    local host = tex:GetParent()
    if type(host) ~= "table" or not host.CreateTexture then return end
    tex.scHost = host
    local ring = Piece(host, "ARTWORK", 1, "ring")
    ring:SetPoint("TOPLEFT", host, "TOPLEFT", -5, 5)
    ring:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", 5, -5)
    ring:SetVertexColor(0, 0, 0, 0.75)
    ring:Hide()
    tex.scRing = ring
    return ns:StarcutFollow(tex, BadgeApply)
end

-- A price in the gold advisor on a pointed plate as wide as the amount: a badge. `fs` is the amount (its text
-- set to the right); ns.StarcutPriceFit(fs) after each new amount.
function ns.StarcutPriceFit(fs)
    local p = type(fs) == "table" and rawget(fs, "scPrice")
    if not p then return end
    local ok, w = pcall(fs.GetStringWidth, fs)
    w = (ok and type(w) == "number" and not ns:IsSecret(w)) and w or 0
    p.w = w
    p.edge:SetWidth(w + 18); p.fill:SetWidth(w + 16)
    local show = p.on and w > 0
    p.edge:SetShown(show); p.fill:SetShown(show)
    return show
end
function ns:StarcutPrice(row, fs)
    if type(row) ~= "table" or not row.CreateTexture or type(fs) ~= "table" or rawget(fs, "scPrice") then return end
    local p = { fs = fs, on = false, w = 0 }
    p.edge = row:CreateTexture(nil, "BACKGROUND", nil, 2)
    p.edge:SetTexture(ns.FLAT)
    p.edge:SetPoint("RIGHT", fs, "RIGHT", 9, 0)
    p.edge:SetHeight(18)
    ns:Paint(p.edge, "SetVertexColor", "@scRim", 0.8)
    p.fill = row:CreateTexture(nil, "BACKGROUND", nil, 3)
    p.fill:SetTexture(ns.FLAT)
    p.fill:SetPoint("RIGHT", fs, "RIGHT", 8, 0)
    p.fill:SetHeight(16)
    ns:Paint(p.fill, "SetVertexColor", "@bg", 1)
    p.edge.sui, p.fill.sui = true, true
    p.edge:Hide(); p.fill:Hide()
    if row.CreateMaskTexture and ns.StarcutMask then
        ns.StarcutMasked(p.edge, ns.StarcutMask(row, "bar_mask", p.edge, 0), true)
        ns.StarcutMasked(p.fill, ns.StarcutMask(row, "bar_mask", p.fill, 0), true)
    end
    fs.scPrice = p
    return ns:StarcutFollow(p, function(self, on) self.on = on and true or false; ns.StarcutPriceFit(self.fs) end)
end

-- A tab of the game's windows wears a small diamond at its foot: an outline, filled in the accent on the tab that
-- is open (Skin.lua reads which one that is).
local function TabApply(tab, on)
    local g = rawget(tab, "scTab")
    if on and not g then
        g = Piece(tab, "OVERLAY", 2, "gem", 9)
        g:SetPoint("CENTER", tab, "BOTTOM", 0, 6)
        tab.scTab = g
    end
    if not g then return end
    local sel = rawget(tab, "scTabSel") == true
    g:SetTexture(SC .. (sel and "gem" or ControlArt()))
    if sel then ns:Paint(g, "SetVertexColor", "@accent", 1) else ns:Paint(g, "SetVertexColor", "@scRim", 0.8) end
    g:SetShown(on and true or false)
end
function ns:StarcutTab(tab, selected)
    if type(tab) ~= "table" or not tab.CreateTexture then return end
    tab.scTabSel = selected and true or false
    if rawget(tab, "scTabFollow") then return TabApply(tab, ns.StarcutControlsOn()) end
    tab.scTabFollow = true
    return ns:StarcutFollow(tab, TabApply)
end

-- The game's own tick boxes and radio buttons: the box becomes a diamond outline in the rim's color, the tick a
-- diamond with a tick in it (a radio button's dot a solid diamond), in the accent the tick is already painted.
-- The game still shows and hides the tick; with Starcut off its own pictures come back.
local function Lower(v) return type(v) == "string" and v:lower() or "" end
local function TexName(t)
    if type(t) ~= "table" then return "" end
    local ok, a = pcall(function() return t.GetAtlas and t:GetAtlas() end)
    if ok and type(a) == "string" and a ~= "" then return Lower(a) end
    local okP, path = pcall(function() return t.GetTextureFilePath and t:GetTextureFilePath() end)
    if okP and type(path) == "string" then return Lower(path) end
    local okT, file = pcall(function() return t.GetTexture and t:GetTexture() end)
    return okT and Lower(file) or ""
end
function ns.TickIsRadio(f, checked, normal)
    local name = ns.SafeName(f)                                 -- (14.5: nil when hidden)
    local okN = name ~= nil
    if okN and Lower(name):find("radio", 1, true) then return true end
    return TexName(checked):find("radio", 1, true) ~= nil or TexName(normal):find("radio", 1, true) ~= nil
end
local function Saved(t)
    local okA, a = pcall(function() return t.GetAtlas and t:GetAtlas() end)
    local okT, file = pcall(t.GetTexture, t)
    local coords = { pcall(t.GetTexCoord, t) }
    local okC = table.remove(coords, 1)
    return { tex = t, atlas = (okA and type(a) == "string" and a ~= "") and a or nil, file = okT and file or nil, coords = (okC and #coords >= 8) and coords or nil }
end
local function TickApply(f, on)
    local c = rawget(f, "scTick")
    if not c then return end
    if on and not c.ring then
        c.ring = Piece(f, "ARTWORK", 5, "gem_ring")
        c.ring:SetAllPoints(c.ticks[1] and c.ticks[1].tex or f)
        ns:Paint(c.ring, "SetVertexColor", "@scRim", 1)
    end
    if c.ring then ControlRing(c.ring); c.ring:SetShown(on) end
    for _, r in ipairs(c.box) do pcall(r.SetAlpha, r, on and 0 or 1) end
    for _, k in ipairs(c.ticks) do
        local t = k.tex
        if on then
            pcall(t.SetTexture, t, SC .. (c.radio and "gem" or "gem_check"))
            pcall(t.SetTexCoord, t, 0, 1, 0, 1)
        elseif k.atlas then
            pcall(t.SetAtlas, t, k.atlas)
        elseif k.file then
            pcall(t.SetTexture, t, k.file)
            if k.coords then pcall(t.SetTexCoord, t, unpack(k.coords)) end
        end
    end
    f.scTickOn = on and true or false
end
-- `checked`, `disabledChecked`: the tick's textures; `box`: the rest of the box's art (not its highlight).
function ns:StarcutTickBox(f, checked, disabledChecked, box)
    if type(f) ~= "table" or not f.CreateTexture or rawget(f, "scTick") then return end
    local c = { box = {}, ticks = {} }
    for _, r in ipairs(box or {}) do if type(r) == "table" and r.SetAlpha then c.box[#c.box + 1] = r end end
    for _, t in ipairs({ checked, disabledChecked }) do
        if type(t) == "table" and t.SetTexture then c.ticks[#c.ticks + 1] = Saved(t) end
    end
    c.radio = ns.TickIsRadio(f, checked, c.box[1])
    f.scTick = c
    return ns:StarcutFollow(f, TickApply)
end

-- The tray of other add-ons' minimap buttons: a diamond behind each place. `spots`: each place's top left
-- ({ x, y } from the panel's top left), `size` its side.
local function TrayApply(panel, on)
    local t = rawget(panel, "scTray")
    if not t then return end
    for i, ring in ipairs(t.rings) do ring:SetShown(on and i <= t.n or false) end
end
function ns.StarcutTrayGap(gap) return ns.StarcutMinimapOn() and math.max(tonumber(gap) or 4, 16) or (tonumber(gap) or 4) end
function ns:StarcutTray(panel, spots, size)
    if type(panel) ~= "table" or not panel.CreateTexture or type(spots) ~= "table" then return end
    local t = rawget(panel, "scTray")
    if not t then t = { rings = {}, n = 0 }; panel.scTray = t end
    size = tonumber(size) or 32
    for i, sp in ipairs(spots) do
        local ring = t.rings[i]
        if not ring then
            ring = Piece(panel, "ARTWORK", 1, "ring", size + 14)   -- (its sides just clear a round button; its points stay inside the panel)
            ns:Paint(ring, "SetVertexColor", "@scRing", 1)
            t.rings[i] = ring
        end
        ring:ClearAllPoints()
        ring:SetPoint("CENTER", panel, "TOPLEFT", sp[1] + size / 2, sp[2] - size / 2)
    end
    t.n = #spots
    if rawget(panel, "scTrayFollow") then return TrayApply(panel, ns.StarcutMinimapOn()) end
    panel.scTrayFollow = true
    return ns:StarcutFollow(panel, TrayApply, "minimap")
end

-- The game's bag bar, when it is shown ("Game menu & bag bar" not hidden): each bag's button cut like a bag
-- slot, its frame art and round mask set aside while Starcut is on. A protected button is left as it is.
ns.STARCUT_BAG_BUTTONS = { "MainMenuBarBackpackButton", "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot", "CharacterReagentBag0Slot" }
local function BagBarApply(b, on)
    local d = rawget(b, "scBagBar")
    if not d then return end
    on = on and ns.StarcutPart("starcutButtons") and true or false
    for _, t in ipairs(d.art) do pcall(t.SetAlpha, t, on and 0 or 1) end
    for _, m in ipairs(d.masks) do
        if on then pcall(d.icon.RemoveMaskTexture, d.icon, m) else pcall(d.icon.AddMaskTexture, d.icon, m) end
    end
    b.scBagBarOn = on
end
function ns:StarcutBagBar()
    local n = 0
    for _, name in ipairs(ns.STARCUT_BAG_BUTTONS) do
        local b = _G[name]
        local okP, prot = pcall(function() return b.IsProtected and b:IsProtected() end)
        if type(b) == "table" and b.CreateTexture and not rawget(b, "scBagBar") and okP and prot ~= true then
            local icon = rawget(b, "icon") or rawget(b, "Icon") or _G[name .. "IconTexture"]
            if type(icon) == "table" and icon.SetTexture then
                local d = { icon = icon, art = {}, masks = {} }
                local okN, normal = pcall(function() return b.GetNormalTexture and b:GetNormalTexture() end)
                for _, t in ipairs({ okN and normal or nil, rawget(b, "IconBorder") }) do
                    if type(t) == "table" and t.SetAlpha then d.art[#d.art + 1] = t end
                end
                for _, key in ipairs({ "CircleMask", "IconMask", "Mask" }) do
                    local m = rawget(b, key)
                    if type(m) == "table" then d.masks[#d.masks + 1] = m end
                end
                b.scBagBar = d
                ns:StarcutSlot(b, icon)
                ns:StarcutFollow(b, BagBarApply, "all")
                n = n + 1
            end
        end
    end
    return n
end

------------------------------------------------------------------------------------------
-- (14.0, Starcut ideas 16, 17, 79, 234, 235 and 241) More pointed plates and diamonds: the chat tabs and the quest
-- tracker's header on pointed plates (the open chat tab's rim in the accent), the game's own menu buttons in
-- diamonds when that menu is shown, the settings' category icons in diamonds, and the planner's stops on the map that
-- are a flight, a trainer or a vendor in their own colors. Pictures only, as everything above.
------------------------------------------------------------------------------------------

-- A chat tab: a pointed plate behind its name (`text`), its rim in the accent while its window is the one open.
local function ChatTabPaint(p)
    if p.picked then ns:Paint(p.edge, "SetVertexColor", "@accent", 0.95) else ns:Paint(p.edge, "SetVertexColor", "@scRim", 0.8) end
end
function ns:StarcutChatTab(tab, text)
    if type(tab) ~= "table" or not tab.CreateTexture or rawget(tab, "scPlate") then return end
    local anchor = (type(text) == "table" and text.GetStringWidth) and text or tab
    local p = ns:StarcutPlate(tab, "controls", function(t, out)
        if anchor == tab then
            t:SetPoint("TOPLEFT", tab, "TOPLEFT", 4 - out, -6 + out)
            t:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -4 + out, 4 - out)
        else
            t:SetPoint("LEFT", anchor, "LEFT", -11 - out, 0)
            t:SetPoint("RIGHT", anchor, "RIGHT", 11 + out, 0)
            t:SetHeight(18 + 2 * out)
        end
    end)
    if not p then return end
    tab.scPlate = p
    ChatTabPaint(p)
    return p
end
-- Which tab is open (the game says, as it colors its tabs).
function ns.StarcutChatTabPick(tab, picked)
    local p = type(tab) == "table" and rawget(tab, "scPlate")
    if not p then return nil end
    p.picked = picked and true or false
    ChatTabPaint(p)
    return p.picked
end

-- The quest tracker's header on a pointed plate, the width of the tracker, above its line.
function ns:StarcutTrackerHeader(header)
    if type(header) ~= "table" or not header.CreateTexture or rawget(header, "scPlate") then return end
    header.scPlate = ns:StarcutPlate(header, "controls", function(t, out)
        t:SetPoint("TOPLEFT", header, "TOPLEFT", 3 - out, -2 + out)
        t:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", -3 + out, 5 - out)
    end)
    -- (14.0) the words clear of the plate's points (they ran into the cut at the left), and level with its middle
    if header.text and header.text.ClearAllPoints then header.text:ClearAllPoints(); header.text:SetPoint("LEFT", 16, 1) end
    if header.fold and header.fold.ClearAllPoints then header.fold:ClearAllPoints(); header.fold:SetPoint("RIGHT", -15, 1) end
    return header.scPlate
end

-- The game's own menu buttons (character, spellbook, talents ...), when that menu is shown (Game menu & bag bar
-- not hidden): each button's square plate set aside for a diamond plate with a cut rim, its alert glow cut to the
-- diamond. The icon itself is a picture of its own on these buttons and stays as it is. Only the plates' pictures
-- are told apart, by the game's own names for them; a button that is protected, or whose plate is not found, is
-- left as it is.
local function MicroPlate(t)
    local ok, a = pcall(function() return t.GetAtlas and t:GetAtlas() end)
    a = (ok and type(a) == "string") and a:lower() or ""
    if a:find("micromenu%-buttonbg") then return "plate" end
    if a:find("micromenu%-highlightalert") then return "alert" end
    return nil
end
ns.StarcutMicroPart = MicroPlate
local function MicroApply(b, on)
    local d = rawget(b, "scMicro")
    if not d then return end
    on = on and ns.StarcutPart("starcutButtons") and true or false
    for _, t in ipairs(d.plates) do pcall(t.SetAlpha, t, on and 0 or 1) end
    for _, t in ipairs(d.alerts) do ns.StarcutMasked(t, d.mask, on) end
    d.fill:SetShown(on); d.ring:SetShown(on)
    b.scMicroOn = on
end
function ns:StarcutMicroMenu(micro)
    if type(micro) ~= "table" or not micro.GetChildren then return 0 end
    local n = 0
    for _, b in ipairs({ micro:GetChildren() }) do
        local okP, prot = pcall(function() return b.IsProtected and b:IsProtected() end)
        if type(b) == "table" and b.CreateTexture and b.GetRegions and not rawget(b, "scMicro") and okP and prot ~= true then
            local d = { plates = {}, alerts = {} }
            for _, r in ipairs({ b:GetRegions() }) do
                local kind = type(r) == "table" and MicroPlate(r)
                if kind == "plate" then d.plates[#d.plates + 1] = r elseif kind == "alert" then d.alerts[#d.alerts + 1] = r end
            end
            if #d.plates > 0 and ns.StarcutMask then
                local okW, w = pcall(b.GetWidth, b)
                w = (okW and type(w) == "number" and not ns:IsSecret(w) and w > 0) and w or 32
                local size = math.floor(w + 2)
                d.fill = Piece(b, "BACKGROUND", 1, "diamond", size)
                d.fill:SetPoint("CENTER")
                ns:Paint(d.fill, "SetVertexColor", "@bg", 0.92)
                d.ring = Piece(b, "BACKGROUND", 2, "ring", size + 2)
                d.ring:SetPoint("CENTER")
                ns:Paint(d.ring, "SetVertexColor", "@scRim", 1)
                d.mask = ns.StarcutMask(b, "diamond", d.fill, 0)
                d.fill:Hide(); d.ring:Hide()
                b.scMicro = d
                ns:StarcutFollow(b, MicroApply)
                n = n + 1
            end
        end
    end
    return n
end

-- A category's icon in the settings' list: in a diamond, its rim in the accent on the page you are on.
local function CatIconApply(b, on)
    local icon, d = rawget(b, "scIcon"), rawget(b, "scIconRing")
    if type(icon) ~= "table" then return end
    local shown = ns.Yes(icon:IsShown())
    on = on and shown and true or false
    if on and not d then
        d = Piece(b, "ARTWORK", -1, "gem_ring", 24)
        d:SetPoint("CENTER", icon, "CENTER", 0, 0)
        b.scIconRing = d
    end
    icon:SetSize(on and 13 or 16, on and 13 or 16)
    if not d then return end
    if rawget(b, "picked") == true then ns:Paint(d, "SetVertexColor", "@accent", 1) else ns:Paint(d, "SetVertexColor", "@scRim", 0.9) end
    ControlRing(d)
    d:SetShown(on)
    b.scIconOn = on
end
function ns:StarcutCatIcon(b, icon)
    if type(b) ~= "table" or not b.CreateTexture or type(icon) ~= "table" then return end
    b.scIcon = icon
    if rawget(b, "scIconFollow") then return CatIconApply(b, ns.StarcutControlsOn()) end
    b.scIconFollow = true
    return ns:StarcutFollow(b, CatIconApply)
end

-- A stop of the planner's route on the map: a flight (or a boat) in the theme's light, a trainer or a vendor in the
-- accent's partner, the rest in the accent. Only under Starcut, where the stops are diamonds; the high-contrast route
-- keeps its own yellow.
ns.STARCUT_STOP_ROLE = { fly = "@light", learnflight = "@light", sail = "@light", train = "@accent2", vendor = "@accent2" }
function ns.StarcutStopRole(kind)
    if not ns.StarcutControlsOn() then return "@accent" end
    return ns.STARCUT_STOP_ROLE[kind or ""] or "@accent"
end
function ns.StarcutStopPaint(tex, kind)
    if type(tex) ~= "table" then return nil end
    tex.scStopKind = kind or false
    if ns.db and ns.db.contrastArrow then return nil end
    local role = ns.StarcutStopRole(kind)
    ns:Paint(tex, "SetVertexColor", role, 1)
    return role
end

-- The frame style changed (or "Starcut on frames only"): the controls follow, and the minimap's shape.
ns:OnFrameStyle(function()
    ns:ApplyStarcutControls()
    for btn in pairs(slots) do                             -- (a rim made just now takes its color)
        local c = btn.scRimColor
        if c then ns.StarcutSlotRim(btn, c[1], c[2], c[3], c[4]) else ns.StarcutSlotRim(btn) end
    end
    if ns.minimapParts and ns.ApplyMinimapShape then pcall(ns.ApplyMinimapShape, ns) end
    if ns.statusGems then pcall(ns.StatusGemsTick, ns) end
end)
