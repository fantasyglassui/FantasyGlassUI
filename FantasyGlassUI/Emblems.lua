local _, ns = ...
-- (15.7) The class emblems, moved out of Skin.lua as it was. It loads right after Skin.lua (FantasyGlassUI.toc).

-- Class emblems ---------------------------------------------------------------------------------------
-- Fantasy Glass UI's own medallion for each class (Media/emblem): a glass disc, the class's animated
-- sigil in the class color (a loop of sixteen frames drawn for each class: swords meeting, a bow
-- drawn and loosed, a lightning bolt crackling, the warlock's flame) over a glow that breathes, a
-- ring in the accent color that turns slowly (clean in the Glass themes, runes in the Fantasy ones)
-- and motes of light circling it.
-- The medallion's movement is done by the game's own animation system; a check once a second
-- restarts any loop the game has stopped (a frame that was hidden and shown again, a loading
-- screen). The sigil's frames follow the clock (see EmblemStep), so they can never fall behind.
-- "Reduce motion" or the animation switch off: the medallion holds still.
local emblemWidgets = {}                                     -- every medallion made (portraits last the whole session)
local EMBLEM_COLS, EMBLEM_FRAMES, EMBLEM_CELL, EMBLEM_SHEET = 4, 16, 64, 256
local EMBLEM_FPS = { MONK = 8, PRIEST = 10, PALADIN = 9, EVOKER = 9, DRUID = 10, DEATHKNIGHT = 10, HUNTER = 11, WARLOCK = 11 }   -- the rest: 12
function ns:EmblemCoords(frame)                              -- half a texel in from each edge, so neighbours never bleed in
    local col, row = frame % EMBLEM_COLS, math.floor(frame / EMBLEM_COLS)
    return (col * EMBLEM_CELL + 0.5) / EMBLEM_SHEET, ((col + 1) * EMBLEM_CELL - 0.5) / EMBLEM_SHEET,
           (row * EMBLEM_CELL + 0.5) / EMBLEM_SHEET, ((row + 1) * EMBLEM_CELL - 0.5) / EMBLEM_SHEET
end
local E = function(name) return ns.MEDIA .. "emblem\\" .. name .. ".tga" end
-- (16.0.1) The sigil in the family's own cut (tools/art16/make_emblems16.py): cut crystal in Glass, struck metal in
-- Fantasy, a constellation in Celestial. A class without its own sheet keeps the plain one.
local FAMILY_SIGIL = { GLASS = "_glass", FANTASY = "_fantasy", CELESTIAL = "_celestial" }
local SIGIL_CLASSES = { DEATHKNIGHT = true, DEMONHUNTER = true, DRUID = true, EVOKER = true, HUNTER = true, MAGE = true, MONK = true,
                        PALADIN = true, PRIEST = true, ROGUE = true, SHAMAN = true, WARLOCK = true, WARRIOR = true }
function ns.SigilFile(class, style)
    if type(class) ~= "string" then return nil end
    local suffix = SIGIL_CLASSES[class] and FAMILY_SIGIL[style or ns.style or "FANTASY"] or ""
    return E(class .. suffix)
end
local function EmblemMoves() return ns:Motion() and not (ns.db and ns.db.emblemAnim == false) end
ns.EmblemMoves = EmblemMoves

local function Loop(region, build)
    if not (region and region.CreateAnimationGroup) then return nil end
    local g = region:CreateAnimationGroup()
    if g.SetLooping then g:SetLooping(build.bounce and "BOUNCE" or "REPEAT") end
    local a = g:CreateAnimation(build.kind)
    build.set(a)
    if a.SetDuration then a:SetDuration(build.time) end
    if build.delay and a.SetStartDelay then a:SetStartDelay(build.delay) end
    if build.smooth and a.SetSmoothing then a:SetSmoothing(build.smooth) end
    return g
end

function ns:CreateEmblem(parent, inset)
    local m = CreateFrame("Frame", nil, parent)
    inset = inset or 0
    m:SetPoint("TOPLEFT", inset, -inset)
    m:SetPoint("BOTTOMRIGHT", -inset, inset)
    local function Layer(layer, sub, file, pad)
        local t = m:CreateTexture(nil, layer, nil, sub)
        t:SetTexture(E(file))
        t:SetPoint("TOPLEFT", pad or 0, -(pad or 0))
        t:SetPoint("BOTTOMRIGHT", -(pad or 0), pad or 0)
        return t
    end
    m.disc = Layer("BACKGROUND", 1, "disc")
    ns:Paint(m.disc, "SetVertexColor", "@bg", 1)
    m.glow = Layer("BORDER", 0, "glow")
    if m.glow.SetBlendMode then m.glow:SetBlendMode("ADD") end
    m.sigil = m:CreateTexture(nil, "ARTWORK", nil, 1)
    m.sigil:SetPoint("CENTER")
    m.ring = Layer("OVERLAY", 1, "ring_glass")
    m.sparks = Layer("OVERLAY", 2, "sparks")
    if m.sparks.SetBlendMode then m.sparks:SetBlendMode("ADD") end
    -- the loops
    m.loops = {}
    local function Add(g) if g then m.loops[#m.loops + 1] = g end; return g end
    m.ringSpin = Add(Loop(m.ring, { kind = "Rotation", time = 24, set = function(a) a:SetDegrees(-360) end }))
    m.sparkSpin = Add(Loop(m.sparks, { kind = "Rotation", time = 7, set = function(a) a:SetDegrees(360) end }))
    m.breath = Add(Loop(m.glow, { kind = "Alpha", time = 1.6, bounce = true, smooth = "IN_OUT",
        set = function(a) a:SetFromAlpha(0.35); a:SetToAlpha(ns.EMBLEM_BREATH_MAX or 0.95) end }))
    m.pulse = Add(Loop(m.sigil, { kind = "Scale", time = 2.4, bounce = true, smooth = "IN_OUT",
        set = function(a)
            if a.SetScaleFrom then a:SetScaleFrom(1, 1); a:SetScaleTo(1.07, 1.07) else a:SetScale(1.07, 1.07) end
            if a.SetOrigin then a:SetOrigin("CENTER", 0, 0) end
        end }))

    local function Good(w) return type(w) == "number" and not ns:IsSecret(w) and w > 0 end
    local function Pad(t, pad)
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", pad, -pad)
        t:SetPoint("BOTTOMRIGHT", -pad, pad)
    end
    -- Sizes that follow the medallion's own size. `w` is the size when the caller knows it (OnSizeChanged
    -- hands the new width; a shape hands its own); otherwise the size the shape was given, then the width.
    -- Every piece here is a plain texture, so this works in a fight as well as out of one.
    function m:Fit(w)
        if not Good(w) then w = self.shapeSize end
        if not Good(w) then w = self:GetWidth() end
        if not Good(w) then w = 40 end
        self.sigil:SetSize(w * 0.74, w * 0.74)
        if self.shape then
            -- in a shape (Starcut's diamond portrait): the disc and glow reach past the shape's points so
            -- the cut leaves the whole shape filled, the glow fading out at its points. (13.0.2) No ring and
            -- no circling motes in a shape: on the circle that fits inside the diamond they drew a round
            -- disc with a ring in it, plain to see on the big player and target diamonds. Their alpha is
            -- 0 (not hidden), so their turning goes on and the check of moving emblems stays true.
            Pad(self.disc, -w * 0.1); Pad(self.glow, -w * 0.3)
            Pad(self.ring, w * 0.146); Pad(self.sparks, w * 0.146)
            self.ring:SetAlpha(0); self.sparks:SetAlpha(0)
            self.padded = true
        elseif self.padded then
            for _, t in ipairs({ self.disc, self.glow, self.ring, self.sparks }) do Pad(t, 0) end
            self.ring:SetAlpha(1); self.sparks:SetAlpha(1)
            self.padded = nil
        end
        self.size = w
        self:GlowTone()
    end
    -- The medallion takes `region`'s whole size and is cut to its shape (`file`: a Starcut mask, such as
    -- "diamond"), so it stands in for the portrait instead of sitting inside it as a small disc. `size`
    -- is the region's size when known. No region: back to the round medallion, `inset` inside its parent.
    -- Only this frame's own anchors and textures change, never the region's, so a fight makes no difference.
    function m:FillShape(region, file, size, inset)
        self:ClearAllPoints()
        if region then
            self:SetAllPoints(region)
            if not self.shapeMask and ns.StarcutMask then self.shapeMask = ns.StarcutMask(self, file or "diamond", region, -2) end
            self.shape, self.shapeSize = file or "diamond", Good(size) and size or nil
        else
            inset = inset or 0
            self:SetPoint("TOPLEFT", inset, -inset)
            self:SetPoint("BOTTOMRIGHT", -inset, inset)
            self.shape, self.shapeSize = nil, nil
        end
        if self.shapeMask and ns.StarcutMasked then
            for _, t in ipairs({ self.disc, self.glow, self.sigil, self.ring, self.sparks }) do ns.StarcutMasked(t, self.shapeMask, region ~= nil) end
        end
        self:Fit(self.shapeSize)
    end
    function m:Restyle()                                     -- the ring of this theme's family
        local rune = (ns.style ~= "GLASS")
        local sky = (ns.style == "CELESTIAL")                -- an orbit ring with star points round a night disc
        self.ring:SetTexture(E(sky and "ring_celestial" or rune and "ring_rune" or "ring_glass"))
        self.disc:SetTexture(E(sky and "disc_celestial" or "disc"))
        if self.ring.SetBlendMode then self.ring:SetBlendMode(sky and "ADD" or "BLEND") end
        ns:Paint(self.ring, "SetVertexColor", "@accent", rune and 0.95 or 0.85)
        ns:Paint(self.sparks, "SetVertexColor", "@accent", 0.9)
        if self.class then self.sigil:SetTexture(ns.SigilFile(self.class)) end      -- (16.0.1) the family's own cut
        self.style = ns.style
    end
    function m:SetClass(class, r, g, b)
        r, g, b = r or 1, g or 1, b or 1
        self.class = class
        self.sigil:SetTexture(ns.SigilFile(class) or E(class))   -- (a sheet of sixteen frames; EmblemStep shows one at a time)
        self.fps = EMBLEM_FPS[class] or 12
        self.frame = nil
        ns.EmblemStep(self)
        -- a touch lighter than the class color, so a dark one (Shaman, Death Knight) still reads on the glass
        self.sigil:SetVertexColor(r * 0.75 + 0.25, g * 0.75 + 0.25, b * 0.75 + 0.25)
        self.glowRGB = { r, g, b }
        self:GlowTone()
        if self.style ~= ns.style then self:Restyle() end
        self:Fit()
        self:Animate()
    end
    -- (15.6) In Starcut's diamond the glow reaches past the points and fills the whole shape, so at full
    -- strength a pale class colour (Priest's white) blew out to a white ball over the sigil. In a shape it is
    -- dimmed, and a pale colour more so; the round medallion keeps its full glow.
    function m:GlowTone()
        local c = rawget(self, "glowRGB")
        if type(c) ~= "table" or type(c[1]) ~= "number" then return end
        local k = 1
        if self.shape and ns.EmblemShapeGlow then k = ns.EmblemShapeGlow(c[1], c[2], c[3]) end   -- (StarcutLight.lua: the light budget)
        self.glow:SetVertexColor(c[1] * k, c[2] * k, c[3] * k)
        self.glowK = k
    end
    function m:Animate()
        local move = EmblemMoves()
        for _, g in ipairs(self.loops) do
            if move then
                if not (g.IsPlaying and g:IsPlaying()) then pcall(g.Play, g) end
            else
                pcall(g.Stop, g)
            end
        end
        if not move then self.glow:SetAlpha(0.7) end
    end
    m:SetScript("OnShow", function(self) self:Fit(); self:Animate() end)
    m:SetScript("OnSizeChanged", function(self) self:Fit() end)
    m:Restyle()
    emblemWidgets[#emblemWidgets + 1] = m
    return m
end

-- Once a second: any medallion on screen whose loops the game has stopped is started again.
-- Returns how many are on screen and how many of those are moving, for /fgui check.
function ns:EmblemTick()
    local shown, moving = 0, 0
    for _, m in ipairs(emblemWidgets) do
        local okV, vis = pcall(m.IsVisible, m)
        if m.class and okV and ns.Yes(vis) then
            shown = shown + 1
            if m.style ~= ns.style then m:Restyle() end
            local ok, err = pcall(m.Animate, m)
            if not ok then ns.emblemError = tostring(err) end
            local playing = true
            for _, g in ipairs(m.loops) do if g.IsPlaying and g:IsPlaying() == false then playing = false end end
            if playing and EmblemMoves() and #m.loops > 0 then moving = moving + 1 end
        end
    end
    ns.emblemCount, ns.emblemMoving = shown, moving
    return shown, moving
end
ns:Every(1, "Class emblems", function() ns:EmblemTick() end)

-- The sigil's frame for this moment: every medallion of a class shows the same frame, worked out from
-- the clock, so a loop never stalls or drifts. Held on the first frame when it should hold still.
function ns.EmblemFrameAt(t, fps, moving)
    if not moving then return 0 end
    return math.floor((tonumber(t) or 0) * (fps or 12)) % EMBLEM_FRAMES
end
function ns.EmblemStep(m, now, moves)
    if moves == nil then moves = EmblemMoves() end
    local frame = ns.EmblemFrameAt(now or GetTime(), m.fps, moves)
    if frame ~= m.frame then
        m.sigil:SetTexCoord(ns:EmblemCoords(frame))
        m.frame = frame
    end
    return frame
end
ns:Every(0.04, "Class emblem frames", function()
    local moves, now = EmblemMoves(), GetTime()
    for _, m in ipairs(emblemWidgets) do
        -- (only the ones on screen: the rest catch up as they show; still ones already on their
        -- first frame need nothing, so a still emblem costs nothing at all)
        if m.class and (moves or m.frame ~= 0) and m:IsVisible() then
            local ok, err = pcall(ns.EmblemStep, m, now, moves)
            if not ok then ns.emblemError = tostring(err) end
        end
    end
end)

-- Demo: the preview (sample frames, bars, raid, loot roll ...) plus a run of sample notifications
-- and a banner, so the whole interface can be seen at a glance - for a first look, or screenshots.
-- It ends when asked, or by itself when a fight starts.
local demoBanner
local DEMO_TOASTS = {
    { nil, "Level 11", "You gained a level.", "11" },
    { nil, "|cff0070dd[Stormforged Blade]|r", "You received", "+" },
    { nil, "New mail", "There is mail waiting for you.", "@" },
    { nil, "Whisper from Thrall", "Lok'tar! Are you coming to the raid tonight?", "T" },
    { nil, "|cffa335ee[Mantle of the Tempest]|r", "You received", "+" },
}
local demoStep = 0
function ns:ToggleDemo(forceOff)
    local want = not ns.demo
    if forceOff then want = false end
    if want == (ns.demo and true or false) then return end
    if want and InCombatLockdown() then
        ns:Print("The demo can't start in combat.")
        return
    end
    ns.demo = want or nil
    if want then
        if not ns.previewing then ns:TogglePreview() end
        if not demoBanner then
            demoBanner = CreateFrame("Frame", "FantasyGlassUIDemoBanner", UIParent, ns.template)
            demoBanner:SetSize(420, 30)
            demoBanner:SetPoint("TOP", UIParent, "TOP", 0, -60)
            demoBanner:SetFrameStrata("DIALOG")
            demoBanner:SetBackdrop(ns.BACKDROP)
            ns:Paint(demoBanner, "SetBackdropColor", "window", 0.92)
            ns:Paint(demoBanner, "SetBackdropBorderColor", "@accent", 1)
            demoBanner.text = ns:NewText(demoBanner, 12, "CENTER", true)
            demoBanner.text:SetPoint("CENTER")
        end
        demoBanner.text:SetText(ns:Tr("Fantasy Glass UI demo: these are samples. /fgui demo to end."))
        local w = demoBanner.text.GetStringWidth and demoBanner.text:GetStringWidth()       -- (as wide as its text needs)
        if type(w) == "number" and not ns:IsSecret(w) then demoBanner:SetWidth(math.max(420, w + 32)) end
        demoBanner:Show()
        demoStep = 0
        ns:Print("Demo ON - sample frames and notifications are showing. |cffffff00/fgui demo|r again to end.")
    else
        if ns.previewing then ns:TogglePreview(true) end
        if demoBanner then demoBanner:Hide() end
        if not forceOff then ns:Print("Demo OFF.") end
    end
end
function ns:DemoTick()                                      -- one sample notification at a time, round and round
    if not ns.demo then return false end
    if InCombatLockdown() then ns:ToggleDemo(true) return false end
    demoStep = demoStep % #DEMO_TOASTS + 1
    local t = DEMO_TOASTS[demoStep]
    if ns.Toast then ns:Toast(t[1], ns:Tr(t[2]), ns:Tr(t[3]), t[4]) end
    return true
end

function ns:RegisterPreview(fn)
    return ns:TrackFeatureHook(ns.previews, fn)
end

-- mode "showcase": screenshot mode, where the busier samples (notifications, warnings, loot rolls)
-- stay away; quiet: nothing said in chat
function ns:TogglePreview(forceOff, mode, quiet)
    local want = not ns.previewing
    if forceOff then want = false end
    if want == ns.previewing then return end
    if want and InCombatLockdown() then
        ns:Print("Preview can't start in combat.")
        return
    end
    ns.previewing = want
    for _, fn in ipairs(ns.previews) do pcall(fn, want, want and mode or nil) end
    if not forceOff and not quiet then
        ns:Print(want and "Preview ON - sample frames are showing. |cffffff00/fgui test|r again to end."
                      or "Preview OFF.")
    end
end

do  -- a fight ends the preview (this event fires just before the game locks secure frames)
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_REGEN_DISABLED")
    f:SetScript("OnEvent", ns:Guard("Skin events", function()
        if ns.previewing then
            ns:TogglePreview(true)
            ns:Print("Preview ended: you entered combat.")
        end
    end))
end
