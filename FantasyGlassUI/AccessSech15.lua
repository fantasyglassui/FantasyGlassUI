local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- Accessibility (15.0, ideas 142 to 155): sounds of their own for low health, aggro and a cast to
-- interrupt; boss notes read aloud on the pull; high-contrast Starcut; color vision on the nameplates'
-- colors; a key of its own to move through a window and another to press; a tooltip's words kept a
-- moment after it goes; a reading ruler in the list windows; more space between lines; captions for
-- more sounds; one choice of motion for every animation; and a quest's text in short steps.
-- (Larger text to 200% is in Access.lua, Lists.lua and Guide.lua; sharing these settings in Access.lua.)
------------------------------------------------------------------------------------------
local function On(key) return type(ns.db) == "table" and ns.db[key] == true end
local function Now() return GetTime and GetTime() or 0 end
local function Plain(text)
    if type(text) ~= "string" or Secret(text) then return nil end
    text = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|H.-|h(.-)|h", "%1"):gsub("|n", "\n")
    return text
end
local function Trim(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end

-- Combat cues (idea 142) ------------------------------------------------------------------------
-- Three sounds made for this (tools/sound_pack.py), each its own shape: low health, aggro (a monster turns on
-- you in a group; for a tank, one slips away) and a cast your target or focus begins that you can interrupt.
-- Played on the master volume, at most once a second each. Health the game hides in a boss fight is not read.
ns.COMBAT_CUE_FILES = { low = "cue_lowhealth", aggro = "cue_aggro", kick = "cue_kick" }
ns.CUE_LOW, ns.CUE_SAFE = 0.35, 0.5
local cueAt = {}
function ns.PlayCombatCue(kind, force)
    local name = ns.COMBAT_CUE_FILES[kind]
    if not name or type(PlaySoundFile) ~= "function" then return false end
    local t = Now()
    if not force and cueAt[kind] and t - cueAt[kind] < 1 then return false end
    cueAt[kind] = t
    local ok, played = pcall(PlaySoundFile, ns.MEDIA .. "sounds\\" .. name .. ".ogg", "Master")
    return ok and played ~= false
end
-- One look at your health's share: does the sound play, and is it armed for next time (it plays once as health
-- falls below CUE_LOW, and again only after it has come back over CUE_SAFE)?
function ns.CueLowHealthStep(share, armed)
    if type(share) ~= "number" or share ~= share or share <= 0 then return false, armed end
    if armed ~= false and share <= ns.CUE_LOW then return true, false end
    if armed == false and share >= ns.CUE_SAFE then return false, true end
    return false, armed
end
-- The threat state went from `before` to `now` (0 to 3): aggro for anyone but a tank, lost for a tank.
function ns.CueAggroStep(before, now, tank)
    if type(now) ~= "number" then return false end
    before = type(before) == "number" and before or 0
    if tank then return before >= 2 and now <= 1 end
    return before < 2 and now >= 2
end
-- A cast begun (`casting`: there is one) that can be interrupted (`locked` the game's "not interruptible").
function ns.CueInterruptible(casting, locked)
    if not casting or Secret(locked) then return false end
    return locked == false
end
function ns:HearCombatCues()
    ns.PlayCombatCue("low", true)
    ns:After(1.4, function() ns.PlayCombatCue("aggro", true) end)
    ns:After(2.6, function() ns.PlayCombatCue("kick", true) end)
end
do
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterUnitEvent, ev, "UNIT_HEALTH", "player")
    pcall(ev.RegisterUnitEvent, ev, "UNIT_THREAT_SITUATION_UPDATE", "player")
    pcall(ev.RegisterUnitEvent, ev, "UNIT_SPELLCAST_START", "target", "focus")
    pcall(ev.RegisterUnitEvent, ev, "UNIT_SPELLCAST_CHANNEL_START", "target", "focus")
    pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_ENABLED")
    local armed, threatWas = true, 0
    local function Cast(event, unit)
        return pcall(function()
            if event == "UNIT_SPELLCAST_START" then
                local name, _, _, _, _, _, _, locked = UnitCastingInfo(unit)
                return Secret(name) or name ~= nil, locked
            end
            local name, _, _, _, _, _, locked = UnitChannelInfo(unit)
            return Secret(name) or name ~= nil, locked
        end)
    end
    ev:SetScript("OnEvent", ns:Guard("Combat cues", function(_, event, unit)
        if not On("combatCues") then return end
        if event == "UNIT_HEALTH" then
            if ns.Yes(UnitIsDeadOrGhost("player")) then armed = true; return end
            local hp, max = UnitHealth("player"), UnitHealthMax("player")
            if Secret(hp) or Secret(max) or type(hp) ~= "number" or type(max) ~= "number" or max <= 0 then return end
            local fire
            fire, armed = ns.CueLowHealthStep(hp / max, armed)
            if fire then ns.PlayCombatCue("low") end
        elseif event == "UNIT_THREAT_SITUATION_UPDATE" then
            local ok, s = pcall(UnitThreatSituation, "player")
            if not ok or Secret(s) then return end
            s = tonumber(s) or 0
            if ns.Yes(IsInGroup and IsInGroup()) and InCombatLockdown() and ns.CueAggroStep(threatWas, s, ns.db.role == "TANK") then
                ns.PlayCombatCue("aggro")
            end
            threatWas = s
        elseif event == "PLAYER_REGEN_ENABLED" then
            threatWas = 0
        elseif event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_CHANNEL_START" then
            if Secret(unit) or (unit ~= "target" and unit ~= "focus") then return end
            if not ns.Yes(UnitCanAttack("player", unit)) then return end
            local ok, casting, locked = Cast(event, unit)
            if ok and ns.CueInterruptible(casting, locked) then ns.PlayCombatCue("kick") end
        end
    end))
end

-- Boss notes read aloud (idea 143) ------------------------------------------------------------------
-- On the pull (the fight starts, or a pull timer begins) your note for the boss, and one the leader sent you, are
-- said with the game's reading voice. Once a minute at most for each boss.
ns.BOSS_SPEECH_MAX = 400
function ns.BossNoteSpeech(mine, sent)
    local parts = {}
    local a = type(mine) == "table" and Plain(mine.text)
    if a and Trim(a) ~= "" then parts[#parts + 1] = Trim(a:gsub("%s+", " ")) end
    local b = type(sent) == "table" and Plain(sent.text)
    if b and Trim(b) ~= "" then
        local from = (type(sent.from) == "string" and not Secret(sent.from)) and sent.from or "?"
        parts[#parts + 1] = format(ns:Tr("From %s:"), from) .. " " .. Trim(b:gsub("%s+", " "))
    end
    if #parts == 0 then return nil end
    local text = table.concat(parts, ". ")
    if #text > ns.BOSS_SPEECH_MAX then text = text:sub(1, ns.BOSS_SPEECH_MAX):gsub("%s+%S*$", "") .. "..." end
    return text
end
local spokenAt = {}
function ns:SpeakBossNote(name)
    if not On("bossNoteSpeak") or not ns.BossNote or not ns.BossKey then return false end
    local key = ns.BossKey(name)
    if not key then return false end
    if spokenAt[key] and Now() - spokenAt[key] < 60 then return false end
    local text = ns.BossNoteSpeech(ns:BossNote(name))
    if not text then return false end
    spokenAt[key] = Now()
    if ns.StopReading then pcall(ns.StopReading, ns) end
    return ns:Speak(text, "bossnote")
end
do
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "ENCOUNTER_START")
    ev:SetScript("OnEvent", ns:Guard("Boss notes aloud", function(_, event, _, name)
        if event == "ENCOUNTER_START" and On("bossNoteSpeak") and On("bossNotes") and type(name) == "string" and not Secret(name) then ns:SpeakBossNote(name) end
    end))
end

-- High-contrast Starcut (idea 145) ------------------------------------------------------------------
-- Read by Skin.lua: the rim at its thickest (3) and full strength, kept well apart from the panel, the dark edge solid.
function ns.StarcutStrong() return On("starcutContrast") end

-- Color vision on the nameplates (idea 146) ---------------------------------------------------------
-- Threat already takes the color vision mode's colors (Nameplates.lua). A plate's own color by how the unit stands
-- with you (red hostile, yellow neutral, green friendly) does too now: bad, caution and good in the mode chosen.
-- A unit nobody can tap stays grey.
function ns.VisionReactionKind(reaction)
    if type(reaction) ~= "number" or Secret(reaction) then return nil end
    if reaction <= 3 then return "bad" end
    if reaction == 4 then return "warn" end
    return "good"
end
function ns.PlateVisionColor(unit)
    if not (ns.ColorVision and ns:ColorVision()) or type(unit) ~= "string" then return nil end
    local okT, tapped = pcall(UnitIsTapDenied, unit)
    if okT and ns.Yes(tapped) then return nil end
    local ok, reaction = pcall(UnitReaction, unit, "player")
    local kind = ok and ns.VisionReactionKind(reaction)
    if not kind then return nil end
    return ns:Signal(kind)
end

-- One key to move, one to press (idea 147) ------------------------------------------------------------
-- Two key bindings of their own (Key Bindings > AddOns > Fantasy Glass UI): "next choice" and "press the choice",
-- for the game's windows and the add-on's lists, as Tab and Enter do with "Move through the game's windows with the
-- keyboard". Any key, a mouse button or a switch can take them, and they work with that switch off too.
function ns.OneKeyNav(press)
    if not ns.WindowKeysPress then return false end
    return ns.WindowKeysPress(press and "ENTER" or "DOWN", true)
end

-- A tooltip's words kept a moment (idea 148) --------------------------------------------------------
-- With tooltipLinger above 0 a tooltip's words stay where it was for that long after it goes (the wait before one
-- shows is tooltipDelay, Access.lua). Only words the game lets us read are kept: a tooltip with a hidden line is not.
ns.LINGER_MAX_LINES = 30
-- From the lines read ({ text, right, r, g, b }): those to show, or nil when there is nothing, or a hidden word.
function ns.TooltipLingerKeep(raw)
    if type(raw) ~= "table" then return nil end
    local out = {}
    for i = 1, math.min(#raw, ns.LINGER_MAX_LINES) do
        local l = raw[i]
        if type(l) ~= "table" or Secret(l.text) or Secret(l.right) then return nil end
        if type(l.text) == "string" and l.text ~= "" then
            out[#out + 1] = { text = l.text, right = (type(l.right) == "string" and l.right ~= "") and l.right or nil,
                              r = tonumber(l.r) or 1, g = tonumber(l.g) or 1, b = tonumber(l.b) or 1 }
        end
    end
    return #out > 0 and out or nil
end
do
    local ghost, snap
    local function Read(tip)
        local okN, n = pcall(tip.NumLines, tip)
        if not okN or Secret(n) or type(n) ~= "number" or n < 1 then return nil end
        local raw = {}
        for i = 1, math.min(n, ns.LINGER_MAX_LINES) do
            local left, right = _G["GameTooltipTextLeft" .. i], _G["GameTooltipTextRight" .. i]
            local okL, text = pcall(function() return left and left:GetText() end)
            local okR, rtext = pcall(function() return right and right:IsShown() and right:GetText() end)
            if not okL or not okR then return nil end
            local r, g, b
            if ns.SafeColor and left then r, g, b = ns.SafeColor(left, "GetTextColor") end
            raw[#raw + 1] = { text = text, right = rtext or nil, r = r, g = g, b = b }
        end
        return ns.TooltipLingerKeep(raw)
    end
    local function Ghost()
        if ghost then return ghost end
        ghost = CreateFrame("Frame", "FantasyGlassUITooltipLinger", UIParent, ns.template)
        ghost:SetFrameStrata("TOOLTIP")
        ghost:SetBackdrop(ns.BACKDROP)
        ns:Paint(ghost, "SetBackdropColor", "window", 0.95)
        ns:Paint(ghost, "SetBackdropBorderColor", "@border", 1)
        ghost:EnableMouse(false)
        ghost.lines = {}
        ghost:Hide()
        ghost:SetScript("OnUpdate", function(self)
            local left = (self.until_ or 0) - Now()
            if left <= 0 then self:Hide(); return end
            if left < 0.3 and ns:Motion() then self:SetAlpha(left / 0.3) end
        end)
        return ghost
    end
    local function Show(lines, x, y)
        local g = Ghost()
        local w, h = 0, 10
        for i, l in ipairs(lines) do
            local row = g.lines[i]
            if not row then
                row = { left = ns:NewText(g, 12, "LEFT"), right = ns:NewText(g, 12, "RIGHT") }
                g.lines[i] = row
            end
            row.left:SetText(l.text)
            ns:Unpaint(row.left, "SetTextColor")
            row.left:SetTextColor(l.r, l.g, l.b)
            row.right:SetText(l.right or "")
            row.left:ClearAllPoints()
            row.left:SetPoint("TOPLEFT", g, "TOPLEFT", 10, -h)
            row.right:ClearAllPoints()
            row.right:SetPoint("TOPRIGHT", g, "TOPRIGHT", -10, -h)
            row.left:Show(); row.right:Show()
            local okW, lw = pcall(row.left.GetStringWidth, row.left)
            local okR, rw = pcall(row.right.GetStringWidth, row.right)
            lw = (okW and type(lw) == "number" and not Secret(lw)) and lw or 200
            rw = (okR and type(rw) == "number" and not Secret(rw)) and rw or 0
            w = math.max(w, lw + (rw > 0 and rw + 16 or 0))
            h = h + math.ceil(14 * (tonumber(ns.fontScale) or 1)) + 2
        end
        for i = #lines + 1, #g.lines do g.lines[i].left:Hide(); g.lines[i].right:Hide() end
        g:SetSize(math.min(420, math.max(80, w + 20)), h + 8)
        g:ClearAllPoints()
        g:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
        g.until_ = Now() + (tonumber(ns.db.tooltipLinger) or 0) / 1000
        g:SetAlpha(1)
        g:Show()
    end
    local function Wanted() return type(ns.db) == "table" and (tonumber(ns.db.tooltipLinger) or 0) > 0 end
    local function Where(tip)
        local ok, left, top, s1, s2 = pcall(function()
            return tip:GetLeft(), tip:GetTop(), tip:GetEffectiveScale(), UIParent:GetEffectiveScale()
        end)
        if not ok then return nil end
        for _, v in ipairs({ left, top, s1, s2 }) do if type(v) ~= "number" or Secret(v) or v ~= v then return nil end end
        if s2 <= 0 then return nil end
        return left * s1 / s2, top * s1 / s2
    end
    local f, hooked = CreateFrame("Frame"), false
    f:RegisterEvent("PLAYER_LOGIN")
    f:SetScript("OnEvent", function(_, event)
        local tip = GameTooltip
        if event ~= "PLAYER_LOGIN" or hooked or type(tip) ~= "table" then return end
        hooked = true
        ns:HookScriptOn("accessibility", tip, "OnShow", function() snap = nil; if ghost then ghost:Hide() end end)
        ns:HookScriptOn("accessibility", tip, "OnHide", function(self)
            if not Wanted() then return end
            local lines = Read(self) or (snap and snap.lines)
            local x, y = Where(self)
            if not x and snap then x, y = snap.x, snap.y end
            snap = nil
            if lines and x then pcall(Show, lines, x, y) end
        end)
        ns:Every(0.1, "Tooltip linger", function()               -- (the words as they are while it shows: some are added after it opens)
            if not Wanted() or not (tip.IsShown and tip:IsShown()) then return end
            local lines = Read(tip)
            if lines then
                local x, y = Where(tip)
                snap = { lines = lines, x = x or (snap and snap.x), y = y or (snap and snap.y) }
            end
        end)
    end)
end

-- Reading ruler (idea 149) ----------------------------------------------------------------------------
-- In the add-on's list windows: a line in the accent under the line being read and a soft band behind it. It goes
-- where the mouse or the keyboard reaches and stays on that line (through scrolling) until another is reached.
local function Ruler(w)
    local r = rawget(w, "suiRuler")
    if r then return r end
    r = {}
    r.band = w.sheet:CreateTexture(nil, "BACKGROUND", nil, 1)
    r.band:SetTexture(ns.FLAT)
    ns:Paint(r.band, "SetVertexColor", "@accent", 0.10)
    r.line = w.sheet:CreateTexture(nil, "ARTWORK", nil, 7)
    r.line:SetTexture(ns.FLAT)
    r.line:SetHeight(2)
    ns:Paint(r.line, "SetVertexColor", "@accent", 0.9)
    rawset(w, "suiRuler", r)
    return r
end
local function RulerHide(w)
    local r = type(w) == "table" and rawget(w, "suiRuler")
    if r then r.band:Hide(); r.line:Hide(); r.row = nil end
end
function ns.ReadingRuler(w, row)
    if type(w) ~= "table" or type(row) ~= "table" or type(w.sheet) ~= "table" then return false end
    if not On("readingRuler") then RulerHide(w); return false end
    local r = Ruler(w)
    r.band:ClearAllPoints()
    r.band:SetPoint("TOPLEFT", row, "TOPLEFT", -2, 0)
    r.band:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", 2, 0)
    r.line:ClearAllPoints()
    r.line:SetPoint("TOPLEFT", row, "BOTTOMLEFT", 0, 1)
    r.line:SetPoint("TOPRIGHT", row, "BOTTOMRIGHT", 0, 1)
    r.band:Show(); r.line:Show()
    r.row = row
    rawset(w, "suiRulerLine", rawget(row, "line"))
    return true
end
function ns.ReadingRulerSync(w)
    local r = type(w) == "table" and rawget(w, "suiRuler")
    if not r then return end
    local want = rawget(w, "suiRulerLine")
    if not On("readingRuler") or want == nil then RulerHide(w); return end
    if r.row and rawget(r.row, "line") == want then return end
    for _, row in ipairs(w.rows or {}) do
        if rawget(row, "line") == want then ns.ReadingRuler(w, row); return end
    end
    RulerHide(w)                                               -- (its line is scrolled out of sight)
end

-- More space between lines (idea 150) ----------------------------------------------------------------
-- Read by ns:Font (Skin.lua): with dyslexiaSpacing on, the space between lines is two fifths of the letters' height.
-- (The game's lettering has no spacing between letters to set: the Dyslexia-friendly lettering has wider letters.)
ns.LINE_GAP_SHARE = 0.4
function ns.LineGapShare() return On("dyslexiaSpacing") and ns.LINE_GAP_SHARE or 0 end
function ns.LineGap(size)
    if not On("dyslexiaSpacing") then return nil end
    return math.floor((tonumber(size) or 12) * (tonumber(ns.fontScale) or 1) * ns.LINE_GAP_SHARE + 0.5)
end
-- High-contrast Starcut and the line spacing are drawn again when either changes (from the settings).
local drawnWith
function ns:ApplyAccessSech15()
    local now = tostring(On("starcutContrast")) .. tostring(On("dyslexiaSpacing"))
    if drawnWith == nil or drawnWith == now then drawnWith = now; return false end
    drawnWith = now
    if ns.Retheme then pcall(ns.Retheme, ns) end
    if ns.ApplyStarcut then pcall(ns.ApplyStarcut, ns) end
    if ns.RefreshListFontLayouts then pcall(ns.RefreshListFontLayouts) end
    return true
end
do
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_LOGIN")
    f:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_LOGIN" then drawnWith = tostring(On("starcutContrast")) .. tostring(On("dyslexiaSpacing")) end
    end)
end

-- Captions for more sounds (idea 151) ------------------------------------------------------------------
-- With captions on (and captionsMore, on unless switched off): going into and out of stealth, a boss beginning a
-- cast, a quest taken, an objective done or a quest ready (when the quest sounds play them, Inspect.lua) and a quest
-- handed in. ns.CaptionMore(kind, text, ...) takes the English line and its values.
ns.CAPTION_KINDS = ns.CAPTION_KINDS or {}
ns.CAPTION_KINDS.stealth = { mark = "~", label = "Stealth" }
ns.CAPTION_KINDS.spell = { mark = "*", label = "Boss spell" }
ns.CAPTION_KINDS.quest = { mark = "#", label = "Quest" }
function ns.CaptionMore(kind, text, ...)
    if not On("captions") or (ns.db and ns.db.captionsMore == false) or not ns.Caption then return false end
    if select("#", ...) > 0 then return ns:Caption(kind, format(ns:Tr(text), ...)) end
    return ns:Caption(kind, ns:Tr(text))
end
local function QuestTitle(id)
    id = tonumber(id)
    if not id or not (C_QuestLog and C_QuestLog.GetTitleForQuestID) then return nil end
    local ok, title = pcall(C_QuestLog.GetTitleForQuestID, id)
    return (ok and type(title) == "string" and not Secret(title) and title ~= "") and title or nil
end
do
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "UPDATE_STEALTH", "UNIT_SPELLCAST_START", "UNIT_SPELLCAST_CHANNEL_START", "QUEST_ACCEPTED", "QUEST_TURNED_IN" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    local stealthed, castSaid = nil, {}
    ev:SetScript("OnEvent", ns:Guard("More captions", function(_, event, a1, a2)
        if not On("captions") or (ns.db and ns.db.captionsMore == false) then return end
        if event == "UPDATE_STEALTH" then
            local ok, now = pcall(IsStealthed)
            if not ok or Secret(now) then return end
            now = now and true or false
            if stealthed ~= nil and now ~= stealthed then
                ns.CaptionMore("stealth", now and "You are in stealth" or "You are out of stealth")
            end
            stealthed = now
        elseif event == "QUEST_ACCEPTED" then
            local title = QuestTitle(a2) or QuestTitle(a1)
            if title then ns.CaptionMore("quest", "Quest taken: %s", title) else ns.CaptionMore("quest", "Quest taken") end
        elseif event == "QUEST_TURNED_IN" then
            local title = QuestTitle(a1)
            if title then ns.CaptionMore("quest", "Quest handed in: %s", title) else ns.CaptionMore("quest", "Quest handed in") end
        elseif event == "UNIT_SPELLCAST_START" or event == "UNIT_SPELLCAST_CHANNEL_START" then
            if Secret(a1) or type(a1) ~= "string" or not a1:find("^boss%d$") then return end
            local ok, name = pcall(function()
                if event == "UNIT_SPELLCAST_START" then return (UnitCastingInfo(a1)) end
                return (UnitChannelInfo(a1))
            end)
            if not ok then return end
            if type(name) == "string" and not Secret(name) then
                if castSaid[name] and Now() - castSaid[name] < 3 then return end
                castSaid[name] = Now()
                ns.CaptionMore("spell", "The boss begins %s", name)
            elseif Secret(name) then
                if castSaid[a1] and Now() - castSaid[a1] < 3 then return end
                castSaid[a1] = Now()
                ns.CaptionMore("spell", "The boss begins a cast")
            end
        end
    end))
end

-- Motion presets (idea 152) ----------------------------------------------------------------------------
-- One choice for every animation. Each preset sets the switches that make things move (the Calm screen button
-- still wears "none" and puts back what was there; this choice just sets them).
ns.MOTION_PRESETS = {
    FULL   = { reduceMotion = false, safeFlash = false, stillSky = false, emblemAnim = true, themeMotion = true,
               starcutMotion = true, starcutMotionSpeed = 100, bubbleMotion = true, starcutCalmFights = false },
    GENTLE = { reduceMotion = false, safeFlash = true, stillSky = true, emblemAnim = true, themeMotion = false,
               starcutMotion = true, starcutMotionSpeed = 50, bubbleMotion = false, starcutCalmFights = true, barReadyFlash = false },
    NONE   = { reduceMotion = true, safeFlash = true, stillSky = true, emblemAnim = false, themeMotion = false,
               starcutMotion = false, starcutMotionSpeed = 100, bubbleMotion = false, starcutCalmFights = true, barReadyFlash = false },
}
-- Set a preset's switches in `db`. Returns the keys that changed (sorted), or nil for no such preset.
function ns.MotionPresetSet(db, which)
    local values = ns.MOTION_PRESETS[which]
    if type(db) ~= "table" or not values then return nil end
    local changed = {}
    for key, v in pairs(values) do
        local was = db[key]
        if was == nil and ns.defaults then was = ns.defaults[key] end
        if was ~= v then db[key] = v; changed[#changed + 1] = key end
    end
    table.sort(changed)
    return changed
end
-- Which preset the switches match now, or nil (your own mix).
function ns.MotionPresetNow(db)
    if type(db) ~= "table" then return nil end
    for _, which in ipairs({ "FULL", "GENTLE", "NONE" }) do
        local same = true
        for key, v in pairs(ns.MOTION_PRESETS[which]) do
            local now = db[key]
            if now == nil and ns.defaults then now = ns.defaults[key] end
            if now ~= v then same = false; break end
        end
        if same then return which end
    end
    return nil
end
function ns:ApplyMotionPreset()
    local changed = ns.MotionPresetSet(ns.db, ns.db.motionPreset)
    if not changed or #changed == 0 then return changed end
    for _, fn in ipairs({ "Retheme", "ApplyInstant", "ApplyStarcut", "ApplyStarcutWindows", "ApplySafeFlash", "StarcutFacetTick" }) do
        if ns[fn] then pcall(ns[fn], ns) end
    end
    if ns.BubbleWake then pcall(ns.BubbleWake) end
    return changed
end

-- A quest in short steps (idea 153) --------------------------------------------------------------------
-- A quest's text split into its sentences, a long one at a comma or "and then" near its middle, each a numbered
-- step; numbers, names and places and what to do (kill, bring, speak to...) are picked out in the accent.
ns.QUEST_STEP_MAX = 90
local function Shorten(s, out)
    if #s <= ns.QUEST_STEP_MAX then out[#out + 1] = s; return out end
    local best, bestD
    local mid = #s / 2
    for _, pat in ipairs({ ", and then ", ", then ", "; ", ", and ", ", but ", ", " }) do
        local from = 1
        while true do
            local a, b = s:find(pat, from, true)
            if not a then break end
            if a > 20 and #s - b > 20 and (not bestD or math.abs(a - mid) < bestD) then best, bestD = { a, b, pat }, math.abs(a - mid) end
            from = b + 1
        end
        if best then break end
    end
    if not best then out[#out + 1] = s; return out end
    local first = Trim(s:sub(1, best[1] - 1)) .. ((best[3] == "; ") and ";" or ",")
    local rest = Trim(s:sub(best[2] + 1))
    if best[3]:find("then", 1, true) then rest = "Then " .. rest elseif best[3]:find("and", 1, true) then rest = "And " .. rest elseif best[3]:find("but", 1, true) then rest = "But " .. rest end
    Shorten(first, out)
    return Shorten(rest, out)
end
function ns.QuestSteps(text)
    local steps = {}
    text = Plain(text)
    if not text then return steps end
    text = text:gsub("\r", "")
    for para in (text .. "\n"):gmatch("(.-)\n") do
        local rest = Trim(para)
        while rest ~= "" do
            local _, e = rest:find("[%.!%?]+[\"']?%s+")
            local sentence
            if e then sentence, rest = rest:sub(1, e), rest:sub(e + 1) else sentence, rest = rest, "" end
            sentence = Trim(sentence:gsub("%s+", " "))
            if sentence ~= "" then Shorten(sentence, steps) end
        end
    end
    return steps
end
ns.QUEST_VERBS = { kill = true, slay = true, collect = true, bring = true, gather = true, speak = true, talk = true, ["return"] = true,
                   find = true, deliver = true, escort = true, use = true, destroy = true, defeat = true, recover = true, obtain = true,
                   travel = true, retrieve = true, protect = true, take = true, hunt = true, investigate = true, search = true, meet = true,
                   report = true, loot = true, free = true, rescue = true, burn = true, gain = true }
-- One step with its key words wrapped in `open`..`close`. `english`: names and verbs are picked out too (other
-- languages capitalise differently, so there only the numbers are).
function ns.QuestKeyWords(step, english, open, close)
    if type(step) ~= "string" or Secret(step) then return "" end
    open, close = open or "|cffffd100", close or "|r"
    local out, first = {}, true
    for space, word in step:gmatch("(%s*)(%S+)") do
        local lead, core, trail = word:match("^([%p]*)(.-)([%p]*)$")
        local key = core ~= "" and (core:find("^%d") ~= nil
            or (english and ns.QUEST_VERBS[core:lower()] == true)
            or (english and not first and core:find("^%u%l") ~= nil))
        out[#out + 1] = space .. (key and (lead .. open .. core .. close .. trail) or word)
        first = false
    end
    local s = table.concat(out)
    local function Merge(x) return (x:gsub(close:gsub("%p", "%%%0") .. "(%s+)" .. open:gsub("%p", "%%%0"), "%1")) end
    return Merge(s)
end
do
    local function English() local ok, l = pcall(GetLocale); return not ok or type(l) ~= "string" or l:find("^en") ~= nil end
    local function Read(fn)
        local f = _G[fn]
        if type(f) ~= "function" then return nil end
        local ok, v = pcall(f)
        return (ok and type(v) == "string" and not Secret(v) and v ~= "") and v or nil
    end
    -- The lines of the window for what the quest giver shows now (`event`).
    function ns.QuestStepLines(title, objective, body, english, accent)
        local lines = {}
        if type(title) == "string" and not Secret(title) then lines[#lines + 1] = { left = title, tone = "@accent" } end
        local n = 0
        local function Add(text, heading)
            local steps = ns.QuestSteps(text)
            if #steps == 0 then return end
            lines[#lines + 1] = { left = ns:Tr(heading), tone = "dim" }
            for _, s in ipairs(steps) do
                n = n + 1
                lines[#lines + 1] = { left = n .. ".  " .. ns.QuestKeyWords(s, english, accent), wrap = true, tip = { ns:Tr("Step") .. " " .. n, s } }
            end
        end
        Add(objective, "To do")
        Add(body, "The story")
        return lines, n
    end
    local function ShowSteps(event)
        local title = Read("GetTitleText")
        local objective, body
        if event == "QUEST_DETAIL" then objective, body = Read("GetObjectiveText"), Read("GetQuestText")
        elseif event == "QUEST_PROGRESS" then body = Read("GetProgressText")
        else body = Read("GetRewardText") end
        local lines, n = ns.QuestStepLines(title, objective, body, English(), ns:AccentHex())
        if n == 0 then return end
        local w = ns:ListWindow("QuestSteps", "Quest in steps", "The numbers, names and places and what to do are picked out.", 400, 380)
        ns.questStepsWindow = w
        w:SetLines(lines)
        w:Show()
    end
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE", "QUEST_FINISHED" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Quest steps", function(_, event)
        if event == "QUEST_FINISHED" then
            local w = ns.questStepsWindow
            if w and w:IsShown() then w:Hide() end
            return
        end
        if (event == "QUEST_DETAIL" or event == "QUEST_PROGRESS" or event == "QUEST_COMPLETE") and On("questSteps") then ShowSteps(event) end
    end))
end
