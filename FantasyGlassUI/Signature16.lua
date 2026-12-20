local _, ns = ...
------------------------------------------------------------------------------------------
-- (16.0) The look and the Signature designs, batch B. The designs themselves, their day and high-contrast
-- versions and the mixed designs are in SignatureThemes16.lua; this file wears them:
--   1  Signature pieces on the game's own windows and tooltips (sigEverywhere16)
--   2  the design mixer (/fgui theme mix)
--   4  the minimap's ring and compass marks in the design's colours (sigMinimap16)
--   5  the day version by the game's clock (sigDayNight16)
--   6  zone moods: a slight tint by the kind of place, every panel's lightness kept (zoneMood16)
--   8  why this looks off: the parts still in the game's own look, and the switch for each (/fgui theme lookoff)
--   9  an account default theme for characters that have none of their own (themeAccountDefault16)
--   10 a portrait style per frame (portraitPlayer16, portraitTarget16, portraitFocus16, portraitParty16)
--   11 quiet Signature designs: shapes kept, glow and sparkle low and still (sigQuiet16)
--   12 a theme card to share (/fgui theme card)
--   13 the login splash, AFK screen and screenshot frame in the design, and a quiet level-up moment
--   14 combat text sizes (combatTextSize16) and quiet sounds per design (sigSounds16)
--   15 the high-contrast version of the design you wear (sigHighContrast16)
-- Every one is off until switched on. Nothing here moves, sizes, shows or hides a protected frame: only our own
-- textures and frames, and colours. Redraws wait for the end of a fight.
------------------------------------------------------------------------------------------
local type, pairs, ipairs, pcall, math, tostring, format = type, pairs, ipairs, pcall, math, tostring, string.format
local function Fighting() return ns.Yes(InCombatLockdown and InCombatLockdown()) end
local function On(k) return (ns.db and ns.db[k]) and true or false end
local function Key() return ns.db and ns.db.theme end
local function Sig(key) return ns.SignatureTheme and ns.SignatureTheme(key or Key()) or nil end
local function Art(role, part)
    local a = ns.SignatureTexturePath and ns.SignatureTexturePath(Key(), role, part or "windows")
    return a and (ns.MEDIA .. "starcut\\" .. a .. ".tga") or nil
end
ns.SignatureArt16 = Art
local C = ns.SignatureColor or {}
local Lum, Mix = C.luminance, C.mix

-- A redraw of everything, now or once the fight is over.
local pendingRetheme = false
local function Retheme()
    if Fighting() then pendingRetheme = true; return false end
    pendingRetheme = false
    if ns.Retheme then pcall(ns.Retheme, ns) end
    return true
end

------------------------------------------------------------------------------------------
-- 3: the new designs' words and stories in the picker, and the NEW mark the first fifteen have.
------------------------------------------------------------------------------------------
for _, key in ipairs(ns.SIGNATURE_ORDER16 or {}) do
    local meta = ns.SIGNATURE_THEMES[key]
    if ns.THEME_WORDS and ns.SIGNATURE_WORDS16 and ns.THEME_WORDS[key] == nil then ns.THEME_WORDS[key] = ns.SIGNATURE_WORDS16[key] end
    if ns.THEME_STORY and meta and ns.THEME_STORY[key] == nil then ns.THEME_STORY[key] = meta.description end
    if ns.NEW_THEMES then ns.NEW_THEMES[key] = true end
end

------------------------------------------------------------------------------------------
-- 5 and 15: the colours worn. The design you chose stays chosen (db.theme); its day or high-contrast version
-- lends its colours while the palette is worked out. High contrast comes first.
------------------------------------------------------------------------------------------
function ns.DayHour16()
    if ns.DayHour then return ns.DayHour() end
    return tonumber(date("%H")) or 12
end
function ns.IsDayHour16(hour)
    hour = tonumber(hour)
    return hour ~= nil and hour >= 6 and hour < 18
end
function ns.SignatureWorn16(key, hour)
    local vars = ns.SIGNATURE_VARIANTS16 and type(key) == "string" and ns.SIGNATURE_VARIANTS16[key]
    if not vars then return key end
    if On("sigHighContrast16") and vars.HC then return vars.HC end
    if On("sigDayNight16") and vars.DAY and ns.IsDayHour16(hour or ns.DayHour16()) then return vars.DAY end
    return key
end
do
    local build = ns.BuildPalette
    if type(build) == "function" then
        function ns:BuildPalette(...)
            local base = ns.db and (ns.CelestialFor and ns.CelestialFor(ns.db.theme) or ns.db.theme)
            local worn = base and ns.SignatureWorn16(base)
            ns.sigWorn16 = (worn and worn ~= base and ns.themes[worn]) and worn or nil
            if not ns.sigWorn16 then return build(self, ...) end
            local keep = ns.themes[base]
            ns.themes[base] = ns.themes[worn]
            local ok, err = pcall(build, self, ...)
            ns.themes[base] = keep
            if not ok then error(err, 0) end
        end
    end
end
-- (the extra colours this file paints with, worked out with the palette)
local function ExtraColors()
    local colors, meta = ns.colors, Sig()
    if type(colors) ~= "table" or not Mix then return end
    local th = ns.theme or {}
    local accent = th.accent or colors.text or { 1, 1, 1 }
    local second = (meta and meta.secondary and ns.accents and ns.accents[meta.secondary]) or accent
    local border = th.border or colors.border or accent
    local light = th.light or { 1, 1, 1 }
    colors.sig16Ring = Mix(second, border, 0.45)
    colors.sig16Mark = Mix(light, accent, 0.35)
end
do
    local accent = ns.ApplyAccent                            -- (after the palette and the accent are both worked out)
    if type(accent) == "function" then
        function ns:ApplyAccent(...)
            local r = accent(self, ...)
            pcall(ExtraColors)
            return r
        end
    end
end
-- 5 and 15: looked at once a minute (and when a switch changes); a different version is drawn out of a fight.
local function DayNightTick()
    if not ns.db then return end
    local base = ns.CelestialFor and ns.CelestialFor(ns.db.theme) or ns.db.theme
    local want = ns.SignatureWorn16(base)
    local now = ns.sigWorn16 or base
    if want ~= now then Retheme() end
end
ns.SignatureDayTick16 = DayNightTick

------------------------------------------------------------------------------------------
-- 6: zone moods. Cities and inns warm, dungeons cool, raids violet, battlegrounds and arenas a touch of red.
-- Each panel colour is turned toward the mood and brought back to its own lightness, so every word keeps its
-- contrast to the panel under it.
------------------------------------------------------------------------------------------
ns.ZONE_MOODS16 = { rest = { 0.020, 0.008, -0.014 }, party = { -0.012, 0.006, 0.020 }, raid = { 0.012, -0.012, 0.022 },
                    pvp = { 0.022, -0.010, -0.010 }, arena = { 0.022, -0.010, -0.010 } }
local MOOD_ROLES = { "bg", "bg2", "bg3", "bg4", "window", "inset", "field", "trough", "plate", "plate2" }
local function Clamp(x) return math.max(0, math.min(1, x)) end
-- `c` turned by `s`, at the lightness it had (the contrast of anything on it is unchanged).
function ns.MoodShift16(c, s)
    if type(c) ~= "table" or type(s) ~= "table" or not Lum then return c end
    local L = Lum(c)
    local v = { Clamp((c[1] or 0) + s[1]), Clamp((c[2] or 0) + s[2]), Clamp((c[3] or 0) + s[3]) }
    for _ = 1, 8 do
        local L2 = Lum(v)
        if L2 <= 0 or math.abs(L2 - L) < 1e-6 then break end
        local f = (L / L2) ^ (1 / 2.4)
        v[1], v[2], v[3] = Clamp(v[1] * f), Clamp(v[2] * f), Clamp(v[3] * f)
    end
    if math.abs(Lum(v) - L) > 0.002 then return c end       -- (a colour that cannot keep its lightness stays as it is)
    v[4] = c[4]
    return v
end
function ns.ZoneMood16()
    if type(IsInInstance) == "function" then
        local ok, inside, kind = pcall(IsInInstance)
        if ok and not ns:IsSecret(inside) and not ns:IsSecret(kind) and inside and ns.ZONE_MOODS16[kind] then return kind end
    end
    if type(IsResting) == "function" then
        local ok, resting = pcall(IsResting)
        if ok and ns.Yes(resting) then return "rest" end
    end
    return nil
end
local moodWorn
do
    local adjust = ns.DayLightAdjust
    function ns.DayLightAdjust(parts, colors, ...)
        if adjust then parts, colors = adjust(parts, colors, ...) end
        moodWorn = nil
        if not On("zoneMood16") then return parts, colors end
        local mood = ns.ZoneMood16()
        local s = mood and ns.ZONE_MOODS16[mood]
        moodWorn = mood
        if not s then return parts, colors end
        if type(parts) == "table" and parts.bg then parts.bg = ns.MoodShift16(parts.bg, s) end
        if type(colors) == "table" then
            local out = {}
            for k, v in pairs(colors) do out[k] = v end           -- (a new table: the palette's own may be the theme's)
            for _, r in ipairs(MOOD_ROLES) do if out[r] then out[r] = ns.MoodShift16(out[r], s) end end
            colors = out
        end
        return parts, colors
    end
end
local function MoodCheck()
    local want = On("zoneMood16") and ns.ZoneMood16() or nil
    if want ~= moodWorn then Retheme() end
end

------------------------------------------------------------------------------------------
-- 1: Signature pieces on the game's own windows and tooltips: the design's corners (or its star, on Glass and
-- Celestial, whose own corners carry none) and a divider along the top and bottom rim of a window. Only on
-- windows the add-on already dresses (ns:PaintPanel); only textures, painted in the accent.
------------------------------------------------------------------------------------------
local gameFrames = setmetatable({}, { __mode = "k" })
local CORNERS = { TOPLEFT = { 0, 1, 0, 1, 1, -1 }, TOPRIGHT = { 1, 0, 0, 1, -1, -1 }, BOTTOMLEFT = { 0, 1, 1, 0, 1, 1 }, BOTTOMRIGHT = { 1, 0, 1, 0, -1, 1 } }
-- The pieces on `host`: { corners = {4}, lines = {top, bottom} }, made once.
local function Pieces(host, size, lines)
    local p = rawget(host, "sui16Sig")
    if p then return p end
    p = { corners = {}, lines = {}, size = size }
    for point, c in pairs(CORNERS) do
        local t = host:CreateTexture(nil, "OVERLAY", nil, 6)
        t:SetTexCoord(c[1], c[2], c[3], c[4])
        t:SetSize(size, size)
        t:SetPoint(point, host, point, c[5] * 2, c[6] * 2)
        t.sui, t.ignoreInLayout, t.suiPoint = true, true, point
        t:Hide()
        p.corners[#p.corners + 1] = t
    end
    if lines then
        for i, side in ipairs({ "TOP", "BOTTOM" }) do
            local t = host:CreateTexture(nil, "OVERLAY", nil, 5)
            t:SetHeight(6)
            t:SetPoint(side .. "LEFT", host, side .. "LEFT", size, i == 1 and -1 or 1)
            t:SetPoint(side .. "RIGHT", host, side .. "RIGHT", -size, i == 1 and -1 or 1)
            if i == 2 then t:SetTexCoord(0, 1, 1, 0) end
            t.sui, t.ignoreInLayout = true, true
            t:Hide()
            p.lines[#p.lines + 1] = t
        end
    end
    rawset(host, "sui16Sig", p)
    return p
end
-- Shows the pieces in the design worn now, or hides them (`on` false, no design, or no artwork in this mode).
local function DressPieces(p, on, alpha, skipCorners)
    local corner = on and (Art("corner") or Art("star", "portraits")) or nil
    local line = on and Art("divider") or nil
    for _, t in ipairs(p.corners) do
        local show = corner ~= nil and not skipCorners
        if show then
            if t.sui16Art ~= corner then t:SetTexture(corner); t.sui16Art = corner end
            ns:Paint(t, "SetVertexColor", "@accent", alpha)
        end
        t:SetShown(show)
    end
    for _, t in ipairs(p.lines) do
        if line then
            if t.sui16Art ~= line then t:SetTexture(line); t.sui16Art = line end
            ns:Paint(t, "SetVertexColor", "@accent", alpha * 0.8)
        end
        t:SetShown(line ~= nil)
    end
end
ns.SignaturePieces16, ns.SignatureDressPieces16 = Pieces, DressPieces
local function DressGame(frame, kind)
    local on = On("sigEverywhere16") and Sig() ~= nil
    local p = rawget(frame, "sui16Sig")
    if not p then
        if not on then return end
        p = Pieces(frame, kind == "tip" and 9 or 16, kind ~= "tip")
    end
    -- (a Fantasy window already wears the design's corners: ns:Corners)
    DressPieces(p, on, kind == "tip" and 0.55 or 0.75, rawget(frame, "suiCorners") ~= nil)
end
function ns:ApplySignatureEverywhere16()
    local n = 0
    for frame, kind in pairs(gameFrames) do
        if pcall(DressGame, frame, kind) then n = n + 1 end
    end
    return n
end
do
    local paint = ns.PaintPanel
    if type(paint) == "function" then
        function ns:PaintPanel(frame, alpha, plain, ...)
            local fill = paint(self, frame, alpha, plain, ...)
            if fill and type(frame) == "table" and frame.CreateTexture then
                gameFrames[frame] = plain and "tip" or "window"
                if On("sigEverywhere16") then pcall(DressGame, frame, gameFrames[frame]) end
            end
            return fill
        end
    end
end
ns.signatureGameFrames16 = gameFrames

------------------------------------------------------------------------------------------
-- 4: the minimap's ring and its compass marks (the diamond's four stars, the Celestial orbit) in the design's
-- colours: the ring in its second accent and rim, the marks in its highlight.
------------------------------------------------------------------------------------------
local mapTinted = false
function ns:ApplySigMinimap16()
    local round, diamond = nil, nil
    if ns.MinimapRings16 then round, diamond = ns.MinimapRings16() end
    local on = On("sigMinimap16") and Sig() ~= nil
    if not on and not mapTinted then return false end
    mapTinted = on
    local sky = ns.style == "CELESTIAL"
    if round and round.tex then ns:Paint(round.tex, "SetVertexColor", on and "sig16Ring" or (sky and "@accent" or "@border"), sky and 0.95 or 1) end
    if round and round.orbit then ns:Paint(round.orbit, "SetVertexColor", on and "sig16Mark" or "@accent", 0.8) end
    if diamond and diamond.rim then ns:Paint(diamond.rim, "SetVertexColor", on and "sig16Ring" or "@scRing", 1) end
    for _, s in ipairs(diamond and diamond.stars or {}) do ns:Paint(s, "SetVertexColor", on and "sig16Mark" or "@accent", 1) end
    return on
end

------------------------------------------------------------------------------------------
-- 11: quiet Signature designs. The shapes stay; rims and glows sit at one low strength whatever the Starcut
-- slider says, and the breathing stars and sparkles hold still at a low glow.
------------------------------------------------------------------------------------------
ns.SIG_QUIET_STRENGTH16 = 0.55
function ns.SignatureQuietOn16() return On("sigQuiet16") and Sig() ~= nil end
do
    local strength = ns.StarcutStrength
    if type(strength) == "function" then
        function ns.StarcutStrength(...)
            if ns.SignatureQuietOn16() then return ns.SIG_QUIET_STRENGTH16 end
            return strength(...)
        end
    end
end
local stilled = false
-- fromTheme: called while a theme change is drawn (the strength is taken then already, no second redraw).
function ns:ApplySigQuiet16(fromTheme)
    local quiet = ns.SignatureQuietOn16()
    if not quiet and not stilled then return false end
    local changed = quiet ~= stilled
    stilled = quiet
    if changed and not fromTheme then Retheme() end          -- (a switch changed: the rims and glows take the new strength)
    for _, loop in ipairs(ns.skyLoops or {}) do
        if quiet then
            pcall(loop.Stop, loop)
            local region = loop.GetParent and select(2, pcall(loop.GetParent, loop))
            if type(region) == "table" and region.SetAlpha then pcall(region.SetAlpha, region, 0.35) end
        elseif ns.SkyMoves and ns.SkyMoves() and not Fighting() then
            pcall(loop.Play, loop)
        end
    end
    return quiet
end

------------------------------------------------------------------------------------------
-- 13: the login splash, the AFK screen and the screenshot frame wear the design's corners and divider (and say
-- which design it is); a quiet card when you gain a level, still with Reduce motion.
------------------------------------------------------------------------------------------
local shotFrame
local function DesignLine()
    local meta = Sig()
    if not meta then return "" end
    local name = ns:ThemeName(Key(), "short")
    local about = meta.description and ns:Tr(meta.description) or ""
    return name .. ((about ~= "") and ("  -  " .. about) or "")
end
local function DressOverlay(host, size, lines, alpha)
    if type(host) ~= "table" or not host.CreateTexture then return nil end
    local on = On("sigSplash16") and Sig() ~= nil
    local p = rawget(host, "sui16Sig")
    if not p and not on then return nil end
    p = p or Pieces(host, size, lines)
    DressPieces(p, on, alpha or 0.9)
    return p
end
-- (16.0.1) Each design's crest (its rim, its star and two dividers, drawn by tools/art16/make_art16.py), on the
-- login splash and the AFK screen. A mixed design shows the crest of the design its rims come from.
function ns.SignatureCrestPath16(key)
    local meta = Sig(key)
    if not meta then return nil end
    if type(meta.parts) == "table" then meta = Sig(meta.parts.rims) or meta end
    local folder = ns.SignatureFolder and ns.SignatureFolder(meta)
    if type(folder) ~= "string" then return nil end
    return ns.MEDIA .. "starcut\\signature\\" .. folder .. "\\crest.tga"
end
local function Crest(host, size, point, rel, relPoint, x, y)
    if type(host) ~= "table" or not host.CreateTexture then return end
    local on = On("sigSplash16") and Sig() ~= nil
    local tex = rawget(host, "sui16Crest")
    if not tex then
        if not on then return end
        tex = host:CreateTexture(nil, "ARTWORK", nil, 2)
        tex:SetSize(size, size)
        tex:SetPoint(point, rel or host, relPoint or point, x or 0, y or 0)
        rawset(host, "sui16Crest", tex)
    end
    local path = on and ns.SignatureCrestPath16()
    if path then
        tex:SetTexture(path)
        ns:Paint(tex, "SetVertexColor", "sig16Ring", 0.95)
    end
    tex:SetShown(path and true or false)
end
ns.SignatureCrest16 = Crest              -- (for the tests)
-- (16.0.1) Each design's splash art (a soft glow, a field of its star and the arc of its rim), faint behind the
-- splash and AFK cards' words. Same switch and same mixed-design rule as the crest.
function ns.SignatureSplashPath16(key)
    local crest = ns.SignatureCrestPath16(key)
    return crest and (crest:gsub("crest%.tga$", "splash.tga")) or nil
end
local function SplashArt(host)
    if type(host) ~= "table" or not host.CreateTexture then return end
    local on = On("sigSplash16") and Sig() ~= nil
    local tex = rawget(host, "sui16SplashArt")
    if not tex then
        if not on then return end
        tex = host:CreateTexture(nil, "BACKGROUND", nil, 6)
        tex:SetPoint("TOPLEFT", host, "TOPLEFT", 6, -6)
        tex:SetPoint("BOTTOMRIGHT", host, "BOTTOMRIGHT", -6, 6)
        rawset(host, "sui16SplashArt", tex)
    end
    local path = on and ns.SignatureSplashPath16()
    if path then
        tex:SetTexture(path)
        ns:Paint(tex, "SetVertexColor", "sig16Ring", 0.55)
    end
    tex:SetShown(path and true or false)
end
ns.SignatureSplashArt16 = SplashArt      -- (for the tests)
function ns:ApplySigScreens16()
    local splash = _G.FantasyGlassUISplash
    if type(splash) == "table" then
        local card = rawget(splash, "suiCard") or splash
        DressOverlay(card, 28, true, 0.9)
        local on = On("sigSplash16") and Sig() ~= nil
        local top = rawget(splash, "suiCardTop") or splash
        if on and not rawget(splash, "sui16Design") and top.CreateFontString then
            local fs = ns:NewText(top, 12, "CENTER")
            if splash.place then fs:SetPoint("TOP", splash.place, "BOTTOM", 0, -8) else fs:SetPoint("CENTER", 0, -80) end
            ns:Paint(fs, "SetTextColor", "dim")
            rawset(splash, "sui16Design", fs)
        end
        local fs = rawget(splash, "sui16Design")
        if fs then fs:SetText(on and DesignLine() or ""); fs:SetShown(on) end
        Crest(top, 96, "BOTTOM", card, "TOP", 0, -12)            -- (a medallion over the card's top edge)
        SplashArt(card)
    end
    DressOverlay(_G.FantasyGlassUIAFK, 22, true, 0.9)
    Crest(_G.FantasyGlassUIAFK, 72, "TOPRIGHT", nil, "TOPRIGHT", -16, -16)
    SplashArt(_G.FantasyGlassUIAFK)
    local want = On("sigSplash16") and Sig() ~= nil and ns.ShotFrameWanted and ns.ShotFrameWanted()
    if want and not shotFrame then
        shotFrame = CreateFrame("Frame", nil, UIParent)
        shotFrame:SetAllPoints(UIParent)
        shotFrame:SetFrameStrata("FULLSCREEN_DIALOG")
        if shotFrame.EnableMouse then shotFrame:EnableMouse(false) end
        Pieces(shotFrame, 72, true)
    end
    if shotFrame then
        DressPieces(rawget(shotFrame, "sui16Sig"), want and true or false, 0.95)
        shotFrame:SetShown(want and true or false)
    end
    return true
end
do
    local shot = ns.ApplyShotFrame
    if type(shot) == "function" then
        function ns:ApplyShotFrame(...)
            local r = shot(self, ...)
            pcall(ns.ApplySigScreens16, ns)
            return r
        end
    end
end
-- The level-up moment: the design's star over a short line, for four seconds, then gone. No sound.
local levelCard
function ns:ShowLevelMoment16(level)
    if not On("sigLevelUp16") then return nil end
    if not levelCard then
        levelCard = CreateFrame("Frame", "FantasyGlassUILevelMoment16", UIParent, ns.template)
        levelCard:SetSize(260, 92)
        levelCard:SetPoint("TOP", UIParent, "TOP", 0, -150)
        levelCard:SetFrameStrata("HIGH")
        if levelCard.EnableMouse then levelCard:EnableMouse(false) end
        if levelCard.SetBackdrop and ns.BACKDROP then levelCard:SetBackdrop(ns.BACKDROP) end
        ns:Paint(levelCard, "SetBackdropColor", "window", 0.92)
        ns:Paint(levelCard, "SetBackdropBorderColor", "@accent", 1)
        levelCard.star = levelCard:CreateTexture(nil, "ARTWORK")
        levelCard.star:SetSize(40, 40)
        levelCard.star:SetPoint("TOP", 0, -8)
        ns:Paint(levelCard.star, "SetVertexColor", "@accent", 1)
        levelCard.title = ns:NewText(levelCard, 18, "CENTER", true)
        levelCard.title:SetPoint("TOP", levelCard.star, "BOTTOM", 0, -2)
        levelCard.sub = ns:NewText(levelCard, 11, "CENTER")
        levelCard.sub:SetPoint("TOP", levelCard.title, "BOTTOM", 0, -3)
        ns:Paint(levelCard.sub, "SetTextColor", "dim")
        Pieces(levelCard, 14, false)
        levelCard:Hide()
        levelCard:SetScript("OnUpdate", function(self, e)
            self.left = (self.left or 0) - (tonumber(e) or 0)
            if self.left <= 0 then self:Hide(); return end
            if ns:Motion() then
                local shown = 4 - self.left
                self:SetAlpha(math.min(1, shown / 0.4, self.left / 0.8))
            else
                self:SetAlpha(1)
            end
        end)
    end
    local star = Art("star", "portraits") or (ns.MEDIA .. "sparkle.tga")
    levelCard.star:SetTexture(star)
    levelCard.title:SetText(format(ns:Tr("Level %d"), tonumber(level) or 0))
    levelCard.sub:SetText(Sig() and ns:ThemeName(Key(), "short") or ns:Tr("Well done."))
    DressPieces(rawget(levelCard, "sui16Sig"), Sig() ~= nil, 0.8)
    levelCard.left = 4
    levelCard:SetAlpha(ns:Motion() and 0 or 1)
    levelCard:Show()
    return levelCard
end

------------------------------------------------------------------------------------------
-- 14: quiet sounds per design (the game's own sound kits, nothing of ours) and the size of the scrolling
-- combat text.
------------------------------------------------------------------------------------------
ns.SIG_SOUND_SETS16 = {
    { open = "IG_CHARACTER_INFO_OPEN", close = "IG_CHARACTER_INFO_CLOSE", click = "U_CHAT_SCROLL_BUTTON" },
    { open = "IG_SPELLBOOK_OPEN", close = "IG_SPELLBOOK_CLOSE", click = "IG_ABILITY_PAGE_TURN" },
    { open = "IG_QUEST_LOG_OPEN", close = "IG_QUEST_LOG_CLOSE", click = "IG_MAINMENU_OPTION_CHECKBOX_ON" },
    { open = "IG_BACKPACK_OPEN", close = "IG_BACKPACK_CLOSE", click = "U_CHAT_SCROLL_BUTTON" },
    { open = "IG_MAINMENU_OPEN", close = "IG_MAINMENU_CLOSE", click = "IG_MAINMENU_OPTION_CHECKBOX_OFF" },
}
local SOUND_KIND = { IG_MAINMENU_OPEN = "open", IG_MAINMENU_CLOSE = "close", IG_MAINMENU_OPTION = "click" }
-- The design's sound kit id for one of our sounds, or nil (switch off, no design, or the kit is not in this game).
function ns.SignatureSound16(kit, key)
    if not On("sigSounds16") then return nil end
    local kind = SOUND_KIND[kit]
    key = ns.SignatureBase16 and ns.SignatureBase16(key or Key()) or nil
    if not (kind and key) then return nil end
    local list = ns.SignatureDesignList16 and ns.SignatureDesignList16() or {}
    local at = 1
    for i, k in ipairs(list) do if k == key then at = i end end
    local set = ns.SIG_SOUND_SETS16[(at - 1) % #ns.SIG_SOUND_SETS16 + 1]
    local id = type(SOUNDKIT) == "table" and SOUNDKIT[set[kind]]
    return type(id) == "number" and id or nil
end
do
    local ui = ns.UISound
    if type(ui) == "function" then
        function ns.UISound(kit, ...)
            local id = ns.SignatureSound16(kit)
            if id and PlaySound then
                local ok = pcall(PlaySound, id, ns.SoundPackChannel and ns.SoundPackChannel() or "SFX")
                if ok then return end
            end
            return ui(kit, ...)
        end
    end
end
ns.COMBAT_TEXT_SIZES16 = { GAME = nil, SMALL = 18, MEDIUM = 24, LARGE = 32 }
function ns:ApplyCombatTextSize16()
    local size = ns.COMBAT_TEXT_SIZES16[ns.db and ns.db.combatTextSize16 or "GAME"]
    local font = _G.CombatTextFont
    if not (size and type(font) == "table" and font.GetFont and font.SetFont) then return false end
    local ok, file, _, flags = pcall(font.GetFont, font)
    if not ok or ns:IsSecret(file) or type(file) ~= "string" then return false end
    return pcall(font.SetFont, font, file, size, flags or "")
end

------------------------------------------------------------------------------------------
-- 9: an account default. "Make this the account's theme" keeps the theme in use for the whole account; with
-- themeAccountDefault16 on, a character with no theme of its own starts in it at login and keeps it as its own
-- from then on (ThemeLooks.lua's theme for one character), so each character can still pick another.
------------------------------------------------------------------------------------------
function ns:SetAccountTheme16()
    if type(ns.root) ~= "table" or not ns.db then return nil end
    local key, accent = ns.db.theme, ns.db.accent
    if ns.OwnThemePair then key, accent = ns.OwnThemePair(ns.db) end
    if type(key) ~= "string" or not ns.themes[key] then return nil end
    ns.root.accountTheme16 = { key, accent }
    ns:Print("%s is now the account's theme. Characters with no theme of their own start in it when \"Account theme for new characters\" is on.", ns:ThemeName(key, "plain"))
    return key
end
function ns.AccountTheme16()
    local a = type(ns.root) == "table" and ns.root.accountTheme16
    if type(a) == "table" and type(a[1]) == "string" and ns.themes[a[1]] then return a end
    return nil
end
-- Before this character's own theme is put on at login: one with none, and never seen before, takes the account's.
function ns.SeedAccountTheme16()
    local root, acct = ns.root, ns.AccountTheme16()
    if not (On("themeAccountDefault16") and acct and type(root) == "table" and ns.CharKey) then return false end
    local me = ns:CharKey()
    if type(me) ~= "string" then return false end
    if type(root.charThemes) ~= "table" then root.charThemes = {} end
    if type(root.accountSeen16) ~= "table" then root.accountSeen16 = {} end
    if root.charThemes[me] ~= nil or root.accountSeen16[me] then return false end
    root.accountSeen16[me] = true
    root.charThemes[me] = { acct[1], type(acct[2]) == "string" and acct[2] or nil }
    return true
end
do
    local login = ns.CharThemeLogin
    if type(login) == "function" then
        function ns.CharThemeLogin(...)
            pcall(ns.SeedAccountTheme16)
            return login(...)
        end
    end
end

------------------------------------------------------------------------------------------
-- 10: a portrait style for each frame: as the general setting, a 3D model, a 2D picture, the class emblem or the
-- design's emblem (its star, in the accent). UnitFrames.lua asks ns.PortraitStyleFor.
------------------------------------------------------------------------------------------
ns.PORTRAIT_CHOICES16 = { "AUTO", "3D", "2D", "CLASS", "SIGNATURE" }
local PORTRAIT_ROW = { player = "portraitPlayer16", pet = "portraitPlayer16", target = "portraitTarget16", targettarget = "portraitTarget16",
                       focus = "portraitFocus16", focustarget = "portraitFocus16" }
function ns.PortraitRowFor16(unit)
    if type(unit) ~= "string" or ns:IsSecret(unit) then return nil end
    if PORTRAIT_ROW[unit] then return PORTRAIT_ROW[unit] end
    if unit:match("^party%d") or unit:match("^boss%d") or unit:match("^arena%d") then return "portraitParty16" end
    return nil
end
function ns.PortraitStyleFor(f)
    local general = (ns.db and ns.db.ufPortrait) or "3D"
    if general == "OFF" or type(f) ~= "table" then return general end
    local row = ns.PortraitRowFor16(rawget(f, "unit"))
    local v = row and ns.db and ns.db[row]
    if v == "3D" or v == "2D" or v == "CLASS" or v == "SIGNATURE" then return v end
    return general
end
function ns.PortraitSignatureArt16()
    return Art("star", "portraits") or (ns.MEDIA .. "starcut\\star")
end

------------------------------------------------------------------------------------------
-- 8: why this looks off. The parts still in the game's own look, each with the switch that styles it, and
-- what keeps the Signature artwork away when it is.
------------------------------------------------------------------------------------------
ns.LOOK_PARTS16 = {
    { "unitFrames", "Unit frames" }, { "ufParty", "Party frames" }, { "raidFrames", "Raid frames" }, { "actionBars", "Action bars" },
    { "minimap", "Minimap" }, { "chatSkin", "Chat" }, { "chatBubbles", "Chat bubbles" }, { "tooltip", "Tooltips" },
    { "nameplates", "Nameplates" }, { "windows", "The game's windows" }, { "spellbook", "Spellbook" },
    { "characterWindow", "Character window" }, { "questLog", "Quest log" }, { "questTracker", "Quest tracker" },
    { "bagWindow", "Bags" }, { "bankWindow", "Bank" }, { "playerCast", "Cast bar" }, { "xpBar", "Experience bar" },
    { "mirrorBars", "Breath and fatigue bars" }, { "auraBars", "Buffs and debuffs" }, { "lootRoll", "Loot rolls" },
    { "mailTools", "Mail" }, { "infobar", "Info bar" },
}
-- { { part, switch, why } }: pure on db and the few checks it is given.
function ns.LookOffList16(db, checks)
    db, checks = db or ns.db or {}, checks or {}
    local out = {}
    for _, p in ipairs(ns.LOOK_PARTS16) do
        if db[p[1]] == false then out[#out + 1] = { part = p[2], switch = p[1], why = "Still in the game's own look." } end
    end
    if checks.signature then
        if checks.mode == "MANUAL" then out[#out + 1] = { part = "Signature artwork", switch = "signatureArtMode", why = "Signature artwork is set to Manual: your Starcut choices are shown instead." } end
        if checks.mode == "MINIMAL" then out[#out + 1] = { part = "Signature artwork", switch = "signatureArtMode", why = "Signature artwork is set to Minimal: only the plainest pieces show." } end
        if checks.highContrast then out[#out + 1] = { part = "Signature artwork", switch = "sigHighContrast16", why = "The high-contrast theme hides the design's artwork. Turn on the design's own high-contrast version." } end
        if checks.colorVision then out[#out + 1] = { part = "Signature artwork", switch = "colorVision", why = "Color vision colors are on: the design's artwork steps aside." } end
        if checks.strong then out[#out + 1] = { part = "Signature artwork", switch = "starcutContrast", why = "High-contrast Starcut is on: the design's artwork steps aside." } end
        if db.themeDetails == false then out[#out + 1] = { part = "Panes and dividers", switch = "themeDetails", why = "Theme details are off: no panes, dividers or sky pieces." } end
        if not db.sigEverywhere16 then out[#out + 1] = { part = "The game's windows", switch = "sigEverywhere16", why = "The game's windows and tooltips do not wear the design's pieces." } end
    end
    if checks.starcut == false then out[#out + 1] = { part = "Starcut", switch = "starcutWindows", why = "Starcut is off, so windows and frames keep square corners." } end
    return out
end
function ns:ShowLookOff16()
    local checks = { signature = Sig() ~= nil, mode = ns.SignatureMode and ns.SignatureMode() or nil,
                     highContrast = ns.IsHighContrast and ns:IsHighContrast() or false,
                     colorVision = (ns.ColorVision and ns:ColorVision()) and true or false,
                     strong = (ns.StarcutStrong and ns.StarcutStrong()) and true or false,
                     starcut = ns.StarcutOn and ns.StarcutOn() and true or false }
    local list = ns.LookOffList16(ns.db, checks)
    local lines = {}
    for _, e in ipairs(list) do
        lines[#lines + 1] = { left = ns:Tr(e.part), right = ns.SettingRowName and ns.SettingRowName(e.switch) or e.switch, indent = 4,
                              tip = { ns:Tr(e.part), ns:Tr(e.why), ns:Tr("Click: open the setting that styles it.") },
                              click = function() if ns.OpenSettingRow then ns:OpenSettingRow(e.switch) end end }
    end
    if #lines == 0 then lines[1] = { left = ns:Tr("Everything wears the theme."), tone = "dim" } end
    return ns:ShowList("LookOff16", "Why this looks off", lines, "Parts still in the game's own look, and the switch that styles each.", 420, 360)
end

------------------------------------------------------------------------------------------
-- 12: a theme card to share. The theme you wear (or one named) on a card of its own colours: its name, family,
-- its colours with their codes, and its share code to copy. Made to be screenshotted.
------------------------------------------------------------------------------------------
local FAMILY = { GLASS = "Glass", FANTASY = "Fantasy", CELESTIAL = "Celestial" }
local function Byte(x) return math.floor(Clamp(tonumber(x) or 0) * 255 + 0.5) end
local function Hex(c) return format("%02X%02X%02X", Byte(c[1]), Byte(c[2]), Byte(c[3])) end
ns.ColorHex16 = Hex
-- The card's words and colours for a theme: { name, family, about, swatches = { { label, color } }, code }, or nil.
function ns.ThemeCardData16(key)
    local c = ns.ThemeColors and ns:ThemeColors(key)
    if not c then return nil end
    local t = ns.themes[key] or {}
    local meta = Sig(key)
    local second = meta and meta.secondary and ns.accents and ns.accents[meta.secondary]
    local sw = { { "Panel", c.bg }, { "Plate", c.plate }, { "Rim", c.border }, { "Accent", c.accent }, { "Words", c.text } }
    if second then table.insert(sw, 5, { "Second accent", second }) end
    local name = ns:ThemeName(key, "plain")
    local words, story = nil, nil
    if ns.ThemeAbout then words, story = ns.ThemeAbout(key) end
    local code = ns.ThemeCode and ns.ThemeCode({ name = name, panel = c.bg, rim = c.border, accent = c.accent, style = c.style or t.style }) or nil
    return { name = name, family = FAMILY[c.style] or "Glass", about = story or words or "", swatches = sw, code = code,
             accent = c.accent, bg = c.bg, border = c.border, text = c.text }
end
local shareCard
function ns:ShowThemeCard16(key)
    key = key or Key()
    local d = ns.ThemeCardData16(key)
    if not d then return nil end
    if not shareCard then
        local f = CreateFrame("Frame", "FantasyGlassUIThemeShareCard16", UIParent, ns.template)
        f:SetSize(360, 270)
        f:SetPoint("CENTER", 0, 40)
        f:SetFrameStrata("DIALOG")
        f:SetClampedToScreen(true)
        f:EnableMouse(true)
        f:SetMovable(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", function(self) if not Fighting() then self:StartMoving() end end)
        f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
        if f.SetBackdrop and ns.BACKDROP then f:SetBackdrop(ns.BACKDROP) end
        f.title = ns:NewText(f, 18, "LEFT", true); f.title:SetPoint("TOPLEFT", 18, -18); f.title:SetPoint("RIGHT", -40, 0)
        f.family = ns:NewText(f, 11, "LEFT"); f.family:SetPoint("TOPLEFT", f.title, "BOTTOMLEFT", 0, -4)
        f.about = ns:NewText(f, 12, "LEFT"); f.about:SetPoint("TOPLEFT", f.family, "BOTTOMLEFT", 0, -8); f.about:SetPoint("RIGHT", -18, 0)
        if f.about.SetWordWrap then f.about:SetWordWrap(true) end
        f.swatches = {}
        for i = 1, 6 do
            local s = f:CreateTexture(nil, "ARTWORK")
            s:SetTexture(ns.FLAT); s:SetSize(44, 30)
            s:SetPoint("TOPLEFT", 18 + (i - 1) * 54, -104)
            local label = ns:NewText(f, 9, "CENTER"); label:SetPoint("TOP", s, "BOTTOM", 0, -3); label:SetWidth(52)
            local hex = ns:NewText(f, 9, "CENTER"); hex:SetPoint("TOP", label, "BOTTOM", 0, -1)
            f.swatches[i] = { tex = s, label = label, hex = hex }
        end
        f.codeLabel = ns:NewText(f, 10, "LEFT"); f.codeLabel:SetPoint("TOPLEFT", 18, -178)
        f.code = ns:NewText(f, 10, "LEFT"); f.code:SetPoint("TOPLEFT", f.codeLabel, "BOTTOMLEFT", 0, -3); f.code:SetPoint("RIGHT", -18, 0)
        f.copy = ns:CreateButton(f, ns:Tr("Copy code"), 120, 24, function()
            if f.data and f.data.code and ns.ShowCopyBox then ns:ShowCopyBox(f.data.code, ns:Tr("The theme's code: paste it on Discord, or into Import on the Look tab.")) end
        end)
        f.copy:SetPoint("BOTTOMRIGHT", -14, 12)
        f.hint = ns:NewText(f, 10, "LEFT"); f.hint:SetPoint("BOTTOMLEFT", 18, 18)
        local close = ns:CreateButton(f, "X", 22, 20, function() f:Hide() end)
        close:SetPoint("TOPRIGHT", -8, -8)
        Pieces(f, 20, true)
        if ns.GameInsert then ns.GameInsert(UISpecialFrames, "UISpecialFrames", "FantasyGlassUIThemeShareCard16") end
        shareCard = f
    end
    local f = shareCard
    f.data = d
    local bg, rim, a, tc = d.bg, d.border, d.accent, d.text
    f:SetBackdropColor(bg[1], bg[2], bg[3], 0.98)
    f:SetBackdropBorderColor(rim[1], rim[2], rim[3], 1)
    f.title:SetText(d.name); f.title:SetTextColor(a[1], a[2], a[3])
    f.family:SetText(ns:Tr(d.family)); f.family:SetTextColor(tc[1], tc[2], tc[3], 0.8)
    f.about:SetText(d.about or ""); f.about:SetTextColor(tc[1], tc[2], tc[3])
    for i, s in ipairs(f.swatches) do
        local e = d.swatches[i]
        s.tex:SetShown(e ~= nil); s.label:SetShown(e ~= nil); s.hex:SetShown(e ~= nil)
        if e then
            s.tex:SetVertexColor(e[2][1], e[2][2], e[2][3], 1)
            s.label:SetText(ns:Tr(e[1])); s.label:SetTextColor(tc[1], tc[2], tc[3], 0.85)
            s.hex:SetText("#" .. Hex(e[2])); s.hex:SetTextColor(tc[1], tc[2], tc[3], 0.85)
        end
    end
    f.codeLabel:SetText(ns:Tr("Share code")); f.codeLabel:SetTextColor(tc[1], tc[2], tc[3], 0.8)
    local code = d.code or ""
    f.code:SetText(#code > 52 and (code:sub(1, 49) .. "...") or code); f.code:SetTextColor(tc[1], tc[2], tc[3], 0.7)
    f.hint:SetText(ns:Tr("Fantasy Glass UI")); f.hint:SetTextColor(a[1], a[2], a[3], 0.8)
    local p = rawget(f, "sui16Sig")
    if p then
        local corner = key == Key() and (Art("corner") or Art("star", "portraits")) or nil
        local line = key == Key() and Art("divider") or nil
        for _, t in ipairs(p.corners) do if corner then t:SetTexture(corner); t:SetVertexColor(a[1], a[2], a[3], 0.9) end; t:SetShown(corner ~= nil) end
        for _, t in ipairs(p.lines) do if line then t:SetTexture(line); t:SetVertexColor(a[1], a[2], a[3], 0.7) end; t:SetShown(line ~= nil) end
    end
    f:Show()
    return f
end

------------------------------------------------------------------------------------------
-- 2: the design mixer window. Rims, bars and corners each from any Signature design; the colours of the theme
-- you wear or of any Signature design. Saved under a name, it is listed with your own themes.
------------------------------------------------------------------------------------------
local mixer
local function MixChoices(part)
    local out = {}
    if part == "colors" then
        local cur = Key()
        local base = ns.SignatureBase16 and ns.SignatureBase16(cur)
        if cur and ns.CleanMix16 and ns.CleanMix16({ rims = "SIG_OBSIDIAN", bars = "SIG_OBSIDIAN", corners = "SIG_OBSIDIAN", colors = cur }) and not base then out[1] = cur end
    end
    for _, k in ipairs(ns.SignatureDesignList16 and ns.SignatureDesignList16() or {}) do out[#out + 1] = k end
    return out
end
ns.MixChoices16 = MixChoices
-- The next choice for a part (step 1 or -1), from `current`.
function ns.NextMixChoice16(list, current, step)
    if #list == 0 then return nil end
    local at = 0
    for i, k in ipairs(list) do if k == current then at = i end end
    if at == 0 then return list[1] end
    return list[(at - 1 + (step or 1)) % #list + 1]
end
function ns:ShowMixer16()
    if not mixer then
        local f = CreateFrame("Frame", "FantasyGlassUIDesignMixer16", UIParent, ns.template)
        f:SetSize(380, 268)
        f:SetPoint("CENTER", 0, 60)
        f:SetFrameStrata("DIALOG")
        f:SetClampedToScreen(true)
        f:EnableMouse(true)
        f:SetMovable(true)
        f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart", function(self) if not Fighting() then self:StartMoving() end end)
        f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
        if f.SetBackdrop and ns.BACKDROP then f:SetBackdrop(ns.BACKDROP) end
        ns:Paint(f, "SetBackdropColor", "window", 0.97)
        ns:Paint(f, "SetBackdropBorderColor", "@accent", 1)
        f.title = ns:NewText(f, 16, "LEFT", true); f.title:SetPoint("TOPLEFT", 16, -14)
        f.title:SetText(ns:Tr("Design mixer"))
        ns:Paint(f.title, "SetTextColor", "@accent")
        f.note = ns:NewText(f, 11, "LEFT"); f.note:SetPoint("TOPLEFT", f.title, "BOTTOMLEFT", 0, -4); f.note:SetPoint("RIGHT", -16, 0)
        f.note:SetText(ns:Tr("Click to change a part, right-click to go back."))
        ns:Paint(f.note, "SetTextColor", "dim")
        f.pick = {}
        f.rows = {}
        for i, def in ipairs({ { "rims", "Rims" }, { "bars", "Bars" }, { "corners", "Corners" }, { "colors", "Colours" } }) do
            local part = def[1]
            local label = ns:NewText(f, 12, "LEFT"); label:SetPoint("TOPLEFT", 16, -56 - (i - 1) * 32)
            label:SetText(ns:Tr(def[2]))
            ns:Paint(label, "SetTextColor", "dim")
            local b = ns:CreateButton(f, "", 250, 24, function(_, button)
                f.pick[part] = ns.NextMixChoice16(MixChoices(part), f.pick[part], button == "RightButton" and -1 or 1)
                f.Draw()
            end)
            b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
            b:SetPoint("TOPLEFT", 112, -52 - (i - 1) * 32)
            f.rows[part] = b
        end
        f.name = ns:CreateEditBox(f, 170, 22, ns:Tr("Name"))
        f.name:SetPoint("TOPLEFT", 16, -190)
        f.save = ns:CreateButton(f, ns:Tr("Save and wear"), 170, 24, function()
            if Fighting() then ns:Print("Not during a fight."); return end
            local name = ns.CleanMixName16(f.name:GetText())
            if not name then ns:Print("Give the design a name first (up to 32 letters)."); return end
            local key = ns:SaveSignatureMix16(name, f.pick)
            if not key then ns:Print("That mix cannot be kept: choose a design for each part."); return end
            ns:Print("%s is kept with your own themes.", name)
            ns:UseTheme(key)
        end)
        f.save:SetPoint("LEFT", f.name, "RIGHT", 8, 0)
        f.delete = ns:CreateButton(f, ns:Tr("Delete this name"), 170, 24, function()
            local name = ns.CleanMixName16(f.name:GetText())
            if name and ns:DeleteSignatureMix16(name) then ns:Print("%s is gone.", name); if ns.Retheme then pcall(ns.Retheme, ns) end end
        end)
        f.delete:SetPoint("TOPLEFT", f.name, "BOTTOMLEFT", 0, -8)
        local close = ns:CreateButton(f, "X", 22, 20, function() f:Hide() end)
        close:SetPoint("TOPRIGHT", -8, -8)
        function f.Draw()
            for part, b in pairs(f.rows) do
                local k = f.pick[part]
                local name = k and ns:ThemeName(k, part == "colors" and "plain" or "short") or "-"
                b.text:SetText(name)
            end
        end
        if ns.Dress then pcall(ns.Dress, ns, f) end
        if ns.GameInsert then ns.GameInsert(UISpecialFrames, "UISpecialFrames", "FantasyGlassUIDesignMixer16") end
        mixer = f
    end
    -- start from the design you wear (a mix: its own parts)
    local cur = Key()
    local meta = Sig(cur)
    local base = meta and (meta.variantOf16 or meta.key)
    for _, part in ipairs(ns.MIX_PARTS16) do
        mixer.pick[part] = (meta and meta.parts and meta.parts[part]) or (base and not (meta and meta.parts) and base) or "SIG_OBSIDIAN"
    end
    local colours = MixChoices("colors")
    mixer.pick.colors = (meta and meta.parts and ns.db.sigMixes16 and ns.db.sigMixes16[meta.name] and ns.db.sigMixes16[meta.name].colors) or base or colours[1]
    if meta and meta.parts then mixer.name:SetText(meta.name or "") end
    mixer.Draw()
    mixer:Show()
    return mixer
end

------------------------------------------------------------------------------------------
-- /fgui theme mix | card [theme] | lookoff | account
------------------------------------------------------------------------------------------
do
    local command = ns.ThemeCommand
    if type(command) == "function" then
        function ns:ThemeCommand(text, ...)
            local w, rest = tostring(text or ""):match("^%s*(%S+)%s*(.-)%s*$")
            w = w and w:lower()
            if w == "mix" then return ns:ShowMixer16() end
            if w == "lookoff" then return ns:ShowLookOff16() end
            if w == "account" then return ns:SetAccountTheme16() end
            if w == "card" then
                local key = (rest and rest ~= "" and ns.ThemeByName) and ns:ThemeByName(rest) or nil
                if rest and rest ~= "" and not key then ns:Print("No theme by that name.") return nil end
                return ns:ShowThemeCard16(key)
            end
            return command(self, text, ...)
        end
    end
end

------------------------------------------------------------------------------------------
-- Settings changed (the options' instant switches call this: FeatureList.lua), a theme change, and the events.
------------------------------------------------------------------------------------------
function ns:ApplySignature16()
    pcall(ns.ApplySignatureEverywhere16, ns)
    pcall(ns.ApplySigMinimap16, ns)
    pcall(ns.ApplySigQuiet16, ns)
    pcall(ns.ApplySigScreens16, ns)
    pcall(DayNightTick)
    pcall(MoodCheck)
    return true
end
if ns.OnTheme then
    ns:OnTheme(function()
        pcall(ns.ApplySignatureEverywhere16, ns)
        pcall(ns.ApplySigMinimap16, ns)
        pcall(ns.ApplySigQuiet16, ns, true)
        pcall(ns.ApplySigScreens16, ns)
    end)
end
do
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED_NEW_AREA", "PLAYER_UPDATE_RESTING", "PLAYER_REGEN_ENABLED",
                         "PLAYER_LEVEL_UP" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Signature 16.0", function(_, event, arg1)
        if not ns.db then return end
        if event == "PLAYER_LEVEL_UP" then pcall(ns.ShowLevelMoment16, ns, arg1); return end
        if event == "PLAYER_REGEN_ENABLED" then
            if pendingRetheme then Retheme() end
            ns:After(2.5, function() pcall(ns.ApplySigQuiet16, ns, true) end)    -- (after the sky's own loops start again)
            return
        end
        if event == "PLAYER_LOGIN" then
            if ns.Every then ns:Every(60, "Signature day and night", function() DayNightTick(); pcall(ns.ApplySigQuiet16, ns, true) end) end
            pcall(ns.ApplyCombatTextSize16, ns)
        end
        if event == "PLAYER_ENTERING_WORLD" then ns:After(0.2, function() pcall(ns.ApplySignature16, ns) end); return end
        pcall(MoodCheck)
    end))
end
