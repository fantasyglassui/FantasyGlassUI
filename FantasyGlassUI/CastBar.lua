local _, ns = ...

-- (14.0) An interrupted cast's fill: the theme's "bad" color, deepened, so the bar reads as stopped rather than as a
-- flash of light, and the white "Interrupted" over it stays readable (a pale "bad", as on light themes, glared).
function ns.CastInterruptColor()
    local r, g, b = ns:Signal("bad")
    if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then r, g, b = 1, 0.25, 0.25 end
    return r * 0.55 + 0.04, g * 0.55 + 0.03, b * 0.55 + 0.03
end
local Secret = function(v) return ns:IsSecret(v) end
local SC = ns.MEDIA .. "starcut\\"
-- Keep cast fills readable even with a white theme accent. Limit peak channel rather than
-- replacing the hue; neutral accents stay neutral. The role resolver also uses this on repaint.
function ns.CastReadableColor(r, g, b)
    if Secret(r) or Secret(g) or Secret(b) or type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number"
        or r ~= r or g ~= g or b ~= b then return 0.25, 0.55, 0.75 end
    r, g, b = math.max(0, math.min(1,r)), math.max(0, math.min(1,g)), math.max(0, math.min(1,b))
    local scale = math.min(1, 0.76 / math.max(0.001,r,g,b))
    return r*scale, g*scale, b*scale
end

-- (14.0) Channel ticks as small notches. How many equal parts a channelled spell is dealt in, by spell: the
-- length changes with haste, the number of parts does not. A spell not listed gets no notches (better none
-- than wrong ones). ns.channelParts can be added to.
ns.channelParts = {
    [15407] = 6,                                              -- Mind Flay
    [234153] = 5, [198590] = 5,                               -- Drain Life, Drain Soul
    [5143] = 5,                                               -- Arcane Missiles
    [205021] = 5,                                             -- Ray of Frost
    [113656] = 4, [117952] = 4, [115175] = 8,                 -- Fists of Fury, Crackling Jade Lightning, Soothing Mist
    [356995] = 3,                                             -- Disintegrate
}
function ns.ChannelParts(spellID)
    if ns:IsSecret(spellID) or type(spellID) ~= "number" then return nil end
    local n = ns.channelParts[spellID]
    if type(n) == "number" and n >= 2 and n <= 20 then return math.floor(n) end
    return nil
end
-- Where the notches sit on a bar `width` wide dealt in `parts`: one between each two parts.
function ns.ChannelNotches(parts, width)
    local out = {}
    if type(parts) ~= "number" or type(width) ~= "number" or Secret(parts) or Secret(width)
        or not (parts >= 2 and parts <= 20 and parts == math.floor(parts) and width > 0 and width < math.huge) then return out end
    for i = 1, parts - 1 do out[i] = math.floor(width * i / parts + 0.5) end
    return out
end
-- The spark at the end of the fill: the theme's own highlight (Starcut's shine), bright on any ground.
function ns.CastSparkColor()
    local c = ns.StarcutLive and ns.StarcutLive().shine
    if type(c) ~= "table" then return 1, 1, 1, 0.9 end
    return c[1], c[2], c[3], 0.95
end

-- (14.0, Starcut ideas 131 and 132) Under Starcut a cast that finishes flashes once in the theme's highlight, and
-- one that is interrupted breaks: the bar's fill in pieces (Media\starcut\bar_shards, tools/starcut_shatter.py),
-- thrown out and falling. Each is the game's own animation on a few textures, and plays only when Starcut's motion
-- may (Reduce motion, Starcut animations, the detail setting, "No Starcut animations in fights", Classic frames)
-- and Starcut's budget of animations starting at once allows. The numbers are seconds, pixels and degrees;
-- STARCUT_SHARDS holds each piece's middle along the bar, in 256ths (as tools/starcut_shatter.py cuts them).
ns.STARCUT_CAST = { flash = { rise = 0.06, fall = 0.32, alpha = 0.75 }, shatter = { time = 0.55, spread = 26, drop = 16, turn = 16 } }
ns.STARCUT_SHARDS = { 22, 66, 108, 149, 191, 234 }
-- Did the cast end whole? A cast: the game said it succeeded. A channel: its time ran out (not when that time is
-- hidden from add-ons: then it is not known, and nothing flashes).
function ns.CastEndedWhole(channel, raw, left, succeeded)
    if Secret(channel) or Secret(raw) or Secret(succeeded) then return false end
    if channel then return not raw and type(left) == "number" and not Secret(left) and left > -math.huge and left <= 0.25 end
    return succeeded == true
end
-- May an effect play on the cast bar now (and it is counted)?
function ns.CastFxWanted(now)
    if not (ns.StarcutMotion and ns.StarcutMotion()) then return false end
    if ns.StarcutBudget and not ns.StarcutBudget(now) then return false end
    return true
end
-- Where piece `i` of a bar `width` across is thrown: its move (x, y) and its turn in degrees. The pieces fly apart
-- from the middle and fall, the outer ones farther; they turn away from the middle.
function ns.CastShardMove(i, width)
    local S, at = ns.STARCUT_CAST.shatter, ns.STARCUT_SHARDS[i]
    if not at then return 0, 0, 0 end
    width = (type(width) == "number" and width > 0) and width or 260
    local side = (at - 128) / 128                              -- (-1 at the left point, 1 at the right)
    local dx = side * S.spread + side * width * 0.06
    local dy = -(S.drop + math.abs(side) * S.drop * 0.6)
    return dx, dy, -side * S.turn, (at / 256 - 0.5) * width
end

-- (15.0, idea 98) Latency marker (castLatency): the end of a cast the length of your latency is shaded, from where
-- the game would already take your next spell; you can start the next cast there. The width is your world latency,
-- at least the game's spell queue window, at most the whole cast. A cast whose times are hidden gets none.
function ns.CastLatencyShare(castSeconds, latencyMS, queueMS)
    if type(castSeconds) ~= "number" or Secret(castSeconds) or castSeconds <= 0 then return nil end
    local ms = (type(latencyMS) == "number" and not Secret(latencyMS) and latencyMS >= 0) and latencyMS or nil
    local q = (type(queueMS) == "number" and not Secret(queueMS) and queueMS > 0) and queueMS or nil
    if not ms and not q then return nil end
    ms = math.max(ms or 0, q or 0)
    return math.min(1, ms / 1000 / castSeconds)
end
local function LatencyMS()
    if type(GetNetStats) ~= "function" then return nil end
    local ok, _, _, home, world = pcall(GetNetStats)
    if not ok then return nil end
    if type(world) == "number" and not Secret(world) and world > 0 then return world end
    if type(home) == "number" and not Secret(home) then return home end
end
local function QueueMS()
    local get = (C_CVar and C_CVar.GetCVar) or GetCVar
    if type(get) ~= "function" then return nil end
    local ok, v = pcall(get, "SpellQueueWindow")
    return ok and not Secret(v) and tonumber(v) or nil
end

-- Our own player cast bar. Replaces Blizzard's (which is silenced, not hooked).
ns:NewModule("playerCast", function()
    local th = ns.theme
    local H = 20

    local bar = ns:NewStatusBar(UIParent, true, true)
    bar:SetSize(260, H)
    bar.scNoGlow = true
    if bar.sheen then bar.sheen:Hide() end
    ns:Unpaint(bar.bg, "SetVertexColor")
    bar.bg:SetVertexColor(0.045, 0.055, 0.075, 0.96)
    bar:SetPoint("BOTTOM", UIParent, "BOTTOM", 11, 210)
    bar:SetFrameStrata("MEDIUM")
    bar:Hide()

    local iconBox = CreateFrame("Frame", nil, bar)
    iconBox:SetSize(H, H)
    iconBox:SetPoint("RIGHT", bar, "LEFT", -3, 0)
    ns:AddBorder(iconBox, 0, 0, 0, 1)
    local icon = iconBox:CreateTexture(nil, "ARTWORK")
    icon:SetAllPoints()
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    -- bright edge that rides the end of the fill (anchored to the fill, so it works with hidden values)
    local spark = bar:CreateTexture(nil, "OVERLAY")
    spark:SetTexture(ns.FLAT)
    spark:SetVertexColor(ns.CastSparkColor())                 -- (14.0: tinted to the theme and your accent)
    ns:OnTheme(function() spark:SetVertexColor(ns.CastSparkColor()) end)
    spark:SetSize(2, H)
    spark:SetPoint("CENTER", bar:GetStatusBarTexture(), "RIGHT", 0, 0)

    local lag = bar:CreateTexture(nil, "ARTWORK", nil, 3)      -- (15.0) the latency marker
    lag:SetTexture(ns.FLAT)
    lag:SetPoint("TOPRIGHT", bar, "TOPRIGHT", 0, 0)
    lag:SetPoint("BOTTOMRIGHT", bar, "BOTTOMRIGHT", 0, 0)
    lag:SetVertexColor(0, 0, 0, 0.45)
    lag:Hide()
    local name = ns:NewText(bar, 12, "LEFT")
    name:SetPoint("LEFT", 6, 0)
    local timer = ns:NewText(bar, 12, "RIGHT")
    timer:SetPoint("RIGHT", -6, 0)
    name:SetPoint("RIGHT", timer, "LEFT", -6, 0)
    -- Both filled and unfilled regions must remain readable. Keep the existing font registry's
    -- halo flag so changing font/scale/style cannot remove the outline on a later repaint.
    name.suiHalo, timer.suiHalo = true, true
    local function Outline(fs)
        if not (fs.GetFont and fs.SetFont) then return end
        local ok, path, size, flags = pcall(fs.GetFont, fs)
        if not ok or type(path) ~= "string" or ns:IsSecret(size) or type(size) ~= "number" then return end
        flags = type(flags) == "string" and flags or ""
        if not flags:find("OUTLINE", 1, true) then
            pcall(fs.SetFont, fs, path, size, (flags ~= "" and (flags .. ",") or "") .. "OUTLINE")
        end
    end
    local function FitText()
        for _, fs in ipairs({ name, timer }) do
            pcall(fs.SetTextColor, fs, 1, 1, 1)
            if fs.SetShadowColor then pcall(fs.SetShadowColor, fs, 0, 0, 0, 1) end
            if fs.SetShadowOffset then pcall(fs.SetShadowOffset, fs, 1, -1) end
            Outline(fs)
        end
    end
    ns.CastFitText = FitText
    ns.castBarWords = { name, timer }                       -- (15.7: for the tests)
    FitText()
    if ns.OnTheme then ns:OnTheme(function() ns:After(0, FitText) end) end

    -- (14.0) notches between a channel's ticks
    local notches, notchWidth, notchParts, notchCount = {}, nil, nil, 0
    local function Notches(parts)
        local w = ns.SafeWidth(bar)                         -- (14.5: nil when hidden)
        w = (type(w) == "number" and w > 0) and w or 260
        if notchWidth == w and notchParts == parts then return notchCount end
        notchWidth, notchParts = w, parts
        local at = ns.ChannelNotches(parts, w)
        for i = 1, math.max(#at, #notches) do
            local t = notches[i]
            if at[i] and not t then
                t = bar:CreateTexture(nil, "OVERLAY", nil, -1)
                t:SetTexture(ns.FLAT)
                t:SetVertexColor(0, 0, 0, 0.55)
                t:SetSize(1, H - 6)
                notches[i] = t
            end
            if t then
                if at[i] then t:ClearAllPoints(); t:SetPoint("CENTER", bar, "LEFT", at[i], 0); t:Show() else t:Hide() end
            end
        end
        notchCount = #at
        return notchCount
    end
    ns.castNotches = Notches

    -- the frame style: Starcut cuts the bar to points, its icon to a small diamond, and steps the text in
    local iconMask
    bar.scAlso = { spark }
    bar.scOnStyle = function(_, on)
        if on and not iconMask then iconMask = ns.StarcutMask(iconBox, "diamond", iconBox, 0) end
        ns.StarcutMasked(icon, iconMask, on)
        local b = iconBox.suiBorder
        if b then b:SetShown(not on); if b.outer then b.outer:SetShown(not on) end end
        iconBox:ClearAllPoints()
        iconBox:SetPoint("RIGHT", bar, "LEFT", on and -6 or -3, 0)
        local h = tonumber(rawget(bar, "suiCastH")) or H                -- (15.0, idea 135: the cast bar style's height)
        iconBox:SetSize(on and h + 4 or h, on and h + 4 or h)
        local inset = ns.StarcutInset(on, 6)
        ns:AlignBarLabels(name, timer, inset, 6)
    end
    bar.suiCastParts = { name = name, timer = timer, spark = spark }      -- (15.0, idea 135) for the cast bar styles
    ns.playerCastBar = bar
    if ns.db and (ns.db.castStyle or "AUTO") ~= "AUTO" and ns.ApplyCastStyle then pcall(ns.ApplyCastStyle, ns) end
    ns:StarcutStyleBar(bar, false)

    -- (14.0, Starcut ideas 131 and 132) the flash and the shatter: made when first played, resting unseen
    local fx = {}
    local function FxBar()
        local sc = rawget(bar, "sc")
        if type(sc) ~= "table" or not sc.edge or not ns.Yes(sc.edge:IsShown()) then return nil end    -- (the bar wears Starcut now)
        return sc
    end
    local function Group(tex, build)
        if not (tex and tex.CreateAnimationGroup) then return nil end
        local ok, g = pcall(tex.CreateAnimationGroup, tex)
        if not ok or not g or not pcall(build, g) then return nil end
        return g
    end
    local function T(t) return ns.StarcutTime and ns.StarcutTime(t) or t end
    local function Flash()
        local sc = FxBar()
        if not sc or not ns.CastFxWanted(GetTime()) then return false end
        local A = ns.STARCUT_CAST.flash
        if not fx.flash then
            local fill = bar:CreateTexture(nil, "ARTWORK", nil, 1)
            fill:SetTexture(ns.FLAT)
            fill:SetAllPoints()
            if fill.SetBlendMode then fill:SetBlendMode("BLEND") end
            fill:SetAlpha(0)
            ns.StarcutMasked(fill, sc.mask, true)
            local glow = bar:CreateTexture(nil, "BACKGROUND", nil, -8)
            glow:SetTexture(SC .. "bar_glow")
            glow:SetAllPoints(sc.edge)
            if glow.SetBlendMode then glow:SetBlendMode("BLEND") end
            glow:SetAlpha(0)
            fx.flash = { fill = fill, glow = glow, groups = {} }
            for _, t in ipairs({ fill, glow }) do
                local parts = {}
                local g = Group(t, function(gr)
                    parts[1] = gr:CreateAnimation("Alpha"); parts[1]:SetFromAlpha(0); parts[1]:SetToAlpha(A.alpha); parts[1]:SetOrder(1)
                    parts[2] = gr:CreateAnimation("Alpha"); parts[2]:SetFromAlpha(A.alpha); parts[2]:SetToAlpha(0); parts[2]:SetOrder(2)
                end)
                if g then fx.flash.groups[#fx.flash.groups + 1] = { g, parts } end
            end
        end
        local r, g, b = ns.CastSparkColor()
        local played = false
        local peak = math.min(0.18, ns.CastFlashAlpha and ns.CastFlashAlpha(A.alpha) or A.alpha)      -- (14.5, idea 195: softer on a pale accent)
        for _, t in ipairs({ fx.flash.fill, fx.flash.glow }) do t:SetVertexColor(r, g, b, 1) end
        for _, e in ipairs(fx.flash.groups) do
            e[2][1]:SetToAlpha(peak); e[2][2]:SetFromAlpha(peak)
            e[2][1]:SetDuration(T(A.rise)); e[2][2]:SetDuration(T(A.fall))
            pcall(e[1].Stop, e[1])
            if pcall(e[1].Play, e[1]) then played = true end
        end
        bar.scFlashed = played
        return played
    end
    local function Shatter()
        local sc = FxBar()
        if not sc or not ns.CastFxWanted(GetTime()) then return false end
        local A = ns.STARCUT_CAST.shatter
        if not fx.shards then
            fx.shards = {}
            for i in ipairs(ns.STARCUT_SHARDS) do
                local t = bar:CreateTexture(nil, "OVERLAY", nil, 1)
                t:SetTexture(SC .. "bar_shards")
                t:SetTexCoord(0, 1, (i - 1) / 8, i / 8)       -- (piece i: row i of the sheet, laid over the whole bar)
                t:SetAllPoints()
                t:SetAlpha(0)
                local one = { tex = t }
                one.group = Group(t, function(gr)
                    one.fade = gr:CreateAnimation("Alpha"); one.fade:SetFromAlpha(1); one.fade:SetToAlpha(0)
                    if one.fade.SetSmoothing then one.fade:SetSmoothing("IN") end
                    one.move = gr:CreateAnimation("Translation")
                    if one.move.SetSmoothing then one.move:SetSmoothing("OUT") end
                    one.turn = gr:CreateAnimation("Rotation")
                end)
                fx.shards[i] = one
            end
        end
        local w = bar:GetWidth()
        w = (type(w) == "number" and not ns:IsSecret(w) and w > 0) and w or 260
        local r, g, b = ns.CastInterruptColor()
        local played = false
        local from = ns.CastShardAlpha and ns.CastShardAlpha() or 1       -- (14.5, idea 195)
        for i, one in ipairs(fx.shards) do
            if one.group and one.move and one.turn then
                one.fade:SetFromAlpha(from)
                local dx, dy, deg, ox = ns.CastShardMove(i, w)
                one.tex:SetVertexColor(r, g, b, 1)
                for _, a in ipairs({ one.fade, one.move, one.turn }) do a:SetDuration(T(A.time)) end
                local ok = pcall(one.move.SetOffset, one.move, dx, dy) and pcall(one.turn.SetDegrees, one.turn, deg)
                if one.turn.SetOrigin then pcall(one.turn.SetOrigin, one.turn, "CENTER", ox, 0) end
                pcall(one.group.Stop, one.group)
                if ok and pcall(one.group.Play, one.group) then played = true end
            end
        end
        if played then pcall(function() bar:GetStatusBarTexture():SetAlpha(0) end) end   -- (the fill is the pieces now; back with the next cast)
        bar.scShattered = played
        return played
    end
    local function Whole()
        if fx.flash then
            for _, e in ipairs(fx.flash.groups) do pcall(e[1].Stop, e[1]) end
            fx.flash.fill:SetAlpha(0); fx.flash.glow:SetAlpha(0)
        end
        for _, one in ipairs(fx.shards or {}) do
            if one.group then pcall(one.group.Stop, one.group) end
            one.tex:SetAlpha(0)
        end
        bar.scFlashed, bar.scShattered = nil, nil
        pcall(function() bar:GetStatusBarTexture():SetAlpha(1) end)
    end
    ns.castFx = { Flash = Flash, Shatter = Shatter }

    -- State ---------------------------------------------------------------------------
    local active, channel, raw = false, false, false
    local castDone = false                                  -- (14.0: the game said this cast succeeded)
    local startS, endS = nil, nil
    local holdUntil, fadeStart, lastTenth = nil, nil, nil

    local function Begin(isChannel)
        local spell, _, texture, startMS, endMS, isTradeSkill, spellID
        local channelID
        if isChannel then spell, _, texture, startMS, endMS, _, _, channelID = UnitChannelInfo("player")
        else spell, _, texture, startMS, endMS, isTradeSkill, _, _, spellID = UnitCastingInfo("player") end
        if not Secret(spell) and spell == nil then return false end
        -- crafting: the profession's icon (the game gives crafts a placeholder picture)
        if not isChannel and ns.CraftIcon then texture = ns:CraftIcon(isTradeSkill, texture, spellID) end

        channel = isChannel
        if Secret(startMS) or Secret(endMS) or not startMS or not endMS then
            -- hidden times: give the bar the raw range and feed it the clock
            raw = true
            startS, endS = nil, nil
            pcall(function() bar:SetMinMaxValues(startMS, endMS) end)
        else
            raw = false
            startS, endS = startMS / 1000, endMS / 1000
            bar:SetMinMaxValues(0, math.max(endS - startS, 0.01))
        end
        lag:Hide()                                           -- (15.0) casts only, with times the game shows
        local share = (not raw and not isChannel and ns.db.castLatency ~= false) and ns.CastLatencyShare(endS - startS, LatencyMS(), QueueMS()) or nil
        local w = share and ns.SafeWidth(bar)
        if w and w > 0 then lag:SetWidth(math.max(1, w * share)); lag:Show() end
        name:SetText(spell)
        pcall(icon.SetTexture, icon, texture)
        if isChannel then ns:Paint(bar, "SetStatusBarColor", "@castAccent2")      -- (14.0) a channel in the accent's partner
        else ns:Paint(bar, "SetStatusBarColor", "@castAccent") end
        spark:Show()
        Notches(isChannel and ns.ChannelParts(channelID) or nil)
        active, holdUntil, fadeStart = true, nil, nil
        castDone = false
        lastTenth = nil; timer:SetText("")
        Whole()
        bar:SetAlpha(1)
        bar:Show()
        return true
    end

    local function Finish()
        lag:Hide()
        local left = (not raw and endS) and (endS - GetTime()) or nil
        local whole = active and ns.CastEndedWhole(channel, raw, left, castDone)
        active = false
        spark:Hide()
        Notches(nil)
        fadeStart = GetTime()
        if whole then pcall(Flash) end                       -- (14.0, Starcut idea 131)
    end

    local function Interrupted()
        lag:Hide()
        active = false
        spark:Hide()
        Notches(nil)
        bar:SetMinMaxValues(0, 1)
        bar:SetValue(1)
        ns:Unpaint(bar, "SetStatusBarColor")
        Whole()
        bar:SetStatusBarColor(ns.CastInterruptColor())
        name:SetText(ns:Tr("Interrupted"))
        timer:SetText("")
        bar:SetAlpha(1)
        holdUntil, fadeStart = GetTime() + 0.7, nil
        pcall(Shatter)                                       -- (14.0, Starcut idea 132)
    end

    local preview = false
    local function DisplayTime(left)
        local tenth = math.floor(math.max(left, 0)*10 + 0.5)
        if lastTenth ~= tenth then lastTenth = tenth; timer:SetFormattedText("%.1f", tenth/10) end
    end
    bar:SetScript("OnUpdate", ns:Guard("Cast bar", function(self)
        local now = GetTime()
        if preview then                               -- looping sample cast
            local t = now % 2.5
            self:SetValue(t)
            DisplayTime(2.5 - t)
            return
        end
        if active and ns.craftCovering then               -- the crafting bar in the profession window is showing this one
            active = false
            Whole(); self:Hide()
            return
        end
        if active then
            if raw then
                self:SetValue(now * 1000)
                if lastTenth ~= nil then timer:SetText(""); lastTenth = nil end
            else
                local left = endS - now
                if channel then self:SetValue(math.max(left, 0)) else self:SetValue(now - startS) end
                DisplayTime(left)
                if left < -0.3 then Finish() end      -- safety net if the stop event never arrives
            end
        elseif holdUntil then
            if now >= holdUntil then holdUntil, fadeStart = nil, now end
        elseif fadeStart then
            local a = 1 - (now - fadeStart) / 0.3
            if a <= 0 then fadeStart = nil; Whole(); self:Hide() else self:SetAlpha(a) end
        else
            self:Hide()
        end
    end))

    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_STOP", "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED", "UNIT_SPELLCAST_SUCCEEDED",
                         "UNIT_SPELLCAST_DELAYED", "UNIT_SPELLCAST_CHANNEL_START", "UNIT_SPELLCAST_CHANNEL_STOP",
                         "UNIT_SPELLCAST_CHANNEL_UPDATE" }) do
        pcall(ev.RegisterUnitEvent, ev, e, "player")
    end
    ev:RegisterEvent("PLAYER_ENTERING_WORLD")
    ev:SetScript("OnEvent", ns:Guard("Cast bar", function(_, event)
        if event == "UNIT_SPELLCAST_INTERRUPTED" then
            if active then Interrupted() end
            return
        end
        if event == "UNIT_SPELLCAST_SUCCEEDED" then          -- (14.0: a cast, not a channel, that went off: it flashes as it ends)
            if active and not channel then castDone = true end
            return
        end
        -- any other event: ask the game what we are casting right now
        if Begin(false) or Begin(true) then return end
        if active then Finish() end
    end))

    -- Silence Blizzard's player cast bar
    local blizz = _G.PlayerCastingBarFrame
    if type(blizz) == "table" then
        local function Quiet() if blizz.UnregisterAllEvents then blizz:UnregisterAllEvents() end end
        Quiet()
        ns:Kill(blizz, true)
        local q = CreateFrame("Frame")
        q:RegisterEvent("PLAYER_ENTERING_WORLD")
        pcall(q.RegisterUnitEvent, q, "UNIT_ENTERED_VEHICLE", "player")
        pcall(q.RegisterUnitEvent, q, "UNIT_EXITED_VEHICLE", "player")
        q:SetScript("OnEvent", ns:Guard("CastBar events", function() ns:After(0.1, Quiet) end))
    end

    ns:RegisterMovable(bar, "playerCast", "Cast bar")
    ns.castBarFrame = bar

    ns:RegisterPreview(function(on)
        preview = on
        lastTenth = nil; timer:SetText("")
        active, holdUntil, fadeStart = false, nil, nil
        if on then
            Whole()
            bar:SetMinMaxValues(0, 2.5)
            ns:Paint(bar, "SetStatusBarColor", "@castAccent")
            name:SetText(ns:Tr("Sample Spell"))
            icon:SetTexture(136243)
            spark:Show()
            bar:SetAlpha(1)
            bar:Show()
        else
            Whole(); bar:Hide()
        end
    end)
end)
