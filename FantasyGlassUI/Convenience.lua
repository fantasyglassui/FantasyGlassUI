local _, ns = ...

------------------------------------------------------------------------------------------
-- Quick keybind mode (/fgui bind): hover an action button, press a key, done.
-- Backspace or Delete clears that button's keys; Escape finishes. Not available in combat (the game
-- doesn't allow key changes then), and it ends by itself if a fight starts.
------------------------------------------------------------------------------------------
do
    local COMMANDS = {
        ActionButton = "ACTIONBUTTON",
        MultiBarBottomLeftButton = "MULTIACTIONBAR1BUTTON", MultiBarBottomRightButton = "MULTIACTIONBAR2BUTTON",
        MultiBarRightButton = "MULTIACTIONBAR3BUTTON", MultiBarLeftButton = "MULTIACTIONBAR4BUTTON",
        MultiBar5Button = "MULTIACTIONBAR5BUTTON", MultiBar6Button = "MULTIACTIONBAR6BUTTON", MultiBar7Button = "MULTIACTIONBAR7BUTTON",
        PetActionButton = "BONUSACTIONBUTTON", StanceButton = "SHAPESHIFTBUTTON",
    }
    local IGNORE = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true, LMETA = true, RMETA = true,
                     UNKNOWN = true, PRINTSCREEN = true }

    -- What to call a button: the game's own name for its key binding ("Action Button 3", in your
    -- language) where it has one, otherwise the frame's name.
    local function Label(command, name)
        local text = type(command) == "string" and _G["BINDING_NAME_" .. command]
        if type(text) == "string" and text ~= "" then return text end
        return tostring(name or command or "?")
    end
    -- The binding command behind whatever the mouse is over, e.g. "ACTIONBUTTON3", and a label for it.
    local function Target()
        local f
        if GetMouseFoci then
            local list = GetMouseFoci()
            f = type(list) == "table" and list[1] or nil
        end
        for _ = 1, 4 do                                        -- the button itself, or a piece sitting on it
            if not ns:Usable(f) then return nil end
            local name = ns.SafeName(f)                     -- (14.5)
            if type(f.suiCommand) == "string" then return f.suiCommand, Label(f.suiCommand, name) end      -- one of the add-on's own bar buttons
            if type(name) == "string" then
                local prefix, n = name:match("^(.-)(%d+)$")
                if prefix and COMMANDS[prefix] then return COMMANDS[prefix] .. n, Label(COMMANDS[prefix] .. n, name) end
            end
            f = f.GetParent and f:GetParent()
        end
    end

    local binder, panel, status
    local active, changed = false, false

    local function Keys(command)
        local keys = { GetBindingKey(command) }
        return #keys > 0 and table.concat(keys, ", ") or ns:Tr("no key")
    end

    local function Stop(reason)
        if not active then return end
        active = false
        ns.keybinding = nil
        binder:Hide()
        panel:Hide()
        if changed and SaveBindings and GetCurrentBindingSet then pcall(function() SaveBindings(GetCurrentBindingSet()) end) end
        ns:Print(reason or (changed and "Keybind mode finished. Your keys are saved." or "Keybind mode finished."))
    end

    local function Build()
        binder = CreateFrame("Frame", "FantasyGlassUIBinder", UIParent)
        binder:SetFrameStrata("DIALOG")
        binder:EnableKeyboard(true)
        if binder.SetPropagateKeyboardInput then binder:SetPropagateKeyboardInput(true) end

        panel = CreateFrame("Frame", nil, UIParent, ns.template)
        panel:SetSize(520, 70)
        panel:SetPoint("TOP", UIParent, "TOP", 0, -60)
        panel:SetFrameStrata("DIALOG")
        panel:SetBackdrop(ns.BACKDROP)
        ns:Paint(panel, "SetBackdropColor", "window", 0.95)
        ns:Paint(panel, "SetBackdropBorderColor", "@accent", 1)
        ns:Dress(panel, true)
        local head = ns:NewText(panel, 13, "CENTER", true)
        head:SetPoint("TOP", 0, -8)
        head:SetWidth(500)                                    -- (two lines at most, inside the panel, in any language)
        head:SetWordWrap(true)
        if head.SetMaxLines then head:SetMaxLines(2) end
        head:SetText(ns:Tr("Keybind mode: hover an action button and press a key. Backspace clears, Esc finishes."))
        status = ns:NewText(panel, 12, "CENTER")
        status:SetPoint("BOTTOM", 0, 9)
        status:SetWidth(500)

        binder:SetScript("OnKeyDown", function(self, key)
            local command, name = Target()
            local consume = (key == "ESCAPE") or (command ~= nil and not IGNORE[key])
            if self.SetPropagateKeyboardInput then self:SetPropagateKeyboardInput(not consume) end
            if not consume then return end
            if key == "ESCAPE" then Stop() return end
            if InCombatLockdown() then Stop("Keybind mode stopped: keys can't be changed in combat.") return end
            if key == "BACKSPACE" or key == "DELETE" then
                for _, k in ipairs({ GetBindingKey(command) }) do pcall(SetBinding, k) end
                changed = true
                status:SetText(format(ns:Tr("%s: keys cleared"), name))
                return
            end
            local full = (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "") .. (IsShiftKeyDown() and "SHIFT-" or "") .. key
            local before = GetBindingAction and select(2, pcall(GetBindingAction, full))     -- (what the key did until now)
            local ok, done = pcall(SetBinding, full, command)
            if ok and done ~= false then
                changed = true
                if type(before) == "string" and before ~= "" and before ~= command then
                    local was = _G["BINDING_NAME_" .. before] or before
                    status:SetText(format(ns:SignalHex("good") .. ns:Tr("%s is now on %s (it was on %s)") .. "|r", name, full, tostring(was)))
                else
                    status:SetText(format(ns:SignalHex("good") .. ns:Tr("%s is now on %s") .. "|r", name, full))
                end
            else
                status:SetText(ns:SignalHex("bad") .. format(ns:Tr("The game refused %s for that button."), full) .. "|r")
            end
        end)

        local acc, last = 0, nil
        binder:SetScript("OnUpdate", function(_, e)
            acc = acc + e
            if acc < 0.08 then return end
            acc = 0
            local command, name = Target()
            if command ~= last then
                last = command
                if command then status:SetText(format("%s  -  %s", name, Keys(command)))
                else status:SetText("|cff999999" .. ns:Tr("(not over an action button)") .. "|r") end
            end
        end)

        local ev = CreateFrame("Frame")
        ev:RegisterEvent("PLAYER_REGEN_DISABLED")
        ev:SetScript("OnEvent", ns:Guard("Convenience events", function() Stop("Keybind mode stopped: keys can't be changed in combat.") end))
    end

    function ns:ToggleKeybindMode()
        if active then Stop() return end
        if InCombatLockdown() then ns:Print("Keys can't be changed in combat.") return end
        if not (SetBinding and GetBindingKey) then ns:Print("This client doesn't let add-ons set keys.") return end
        if not binder then Build() end
        active, changed = true, false
        ns.keybinding = true                                 -- (fading action bars stay visible while you set keys)
        status:SetText("")
        binder:Show()
        panel:Show()
    end
    function ns:KeybindCommandFor(name)            -- for tests: "ActionButton3" -> "ACTIONBUTTON3"
        local prefix, n = tostring(name):match("^(.-)(%d+)$")
        return prefix and COMMANDS[prefix] and (COMMANDS[prefix] .. n) or nil
    end
end

------------------------------------------------------------------------------------------
-- AFK screen: while you are away the interface fades out, the camera drifts around your character
-- and a small panel shows how long you have been gone. It ends the moment you come back or a fight
-- starts. The interface is faded, never hidden, so it can always be brought back, even in combat.
------------------------------------------------------------------------------------------
ns:NewModule("afkScreen", function()
    if not UnitIsAFK then return end
    -- (16.0.1) A calmer, cinema-like away screen. Two layouts (afkStyle):
    --   "PANEL" (the default): soft letterbox bars with the time and date in the top bar, the right side of the
    --           world shaded, and a tall card on the right (who you are, where, how long you've been gone, this
    --           session's figures), so the character the camera circles stays in view.
    --   "CLOCK": the world dimmed, a large clock and date in the middle, one line of who is away and for how long,
    --           and a short line of figures.
    -- Everything here is drawn on WorldFrame, never under UIParent, so it stays while the interface is faded.
    local ROWS, ROW_H, W = 7, 22, 340
    local function Style() return ns.db.afkStyle == "CLOCK" and "CLOCK" or "PANEL" end
    local screen = CreateFrame("Frame", "FantasyGlassUIAFKScreen", WorldFrame)
    screen:SetAllPoints(WorldFrame)
    screen:SetFrameStrata("FULLSCREEN")
    if screen.SetFrameLevel then screen:SetFrameLevel(1) end
    if screen.EnableMouse then screen:EnableMouse(false) end
    local vignette = screen:CreateTexture(nil, "BACKGROUND")
    vignette:SetTexture(ns.MEDIA .. "afk_vignette")
    vignette:SetAllPoints(screen)
    vignette:SetAlpha(0.85)
    local dim = screen:CreateTexture(nil, "BACKGROUND", nil, -1)          -- (the clock layout: the whole world dimmed)
    dim:SetTexture(ns.FLAT)
    dim:SetVertexColor(0, 0, 0, 0.45)
    dim:SetAllPoints(screen)
    local side = screen:CreateTexture(nil, "BACKGROUND", nil, 1)          -- (the panel layout: the right side shaded)
    side:SetTexture(ns.MEDIA .. "afk_side")
    side:SetPoint("TOPRIGHT"); side:SetPoint("BOTTOMRIGHT")
    side:SetAlpha(0.8)
    local function Bar(top)
        local bar = screen:CreateTexture(nil, "BORDER")
        bar:SetTexture(ns.FLAT)
        bar:SetVertexColor(0, 0, 0, 0.92)
        bar:SetPoint(top and "TOPLEFT" or "BOTTOMLEFT")
        bar:SetPoint(top and "TOPRIGHT" or "BOTTOMRIGHT")
        local fade = screen:CreateTexture(nil, "BORDER")
        fade:SetTexture(ns.MEDIA .. "afk_fade")
        if not top then fade:SetTexCoord(0, 1, 1, 0) end
        fade:SetVertexColor(1, 1, 1, 0.92)
        fade:SetHeight(48)
        fade:SetPoint(top and "TOPLEFT" or "BOTTOMLEFT", bar, top and "BOTTOMLEFT" or "TOPLEFT")
        fade:SetPoint(top and "TOPRIGHT" or "BOTTOMRIGHT", bar, top and "BOTTOMRIGHT" or "TOPRIGHT")
        local edge = screen:CreateTexture(nil, "ARTWORK")
        edge:SetTexture(ns.FLAT)
        edge:SetHeight(1)
        edge:SetPoint(top and "BOTTOMLEFT" or "TOPLEFT", bar, top and "BOTTOMLEFT" or "TOPLEFT", 0, 0)
        edge:SetPoint(top and "BOTTOMRIGHT" or "TOPRIGHT", bar, top and "BOTTOMRIGHT" or "TOPRIGHT", 0, 0)
        ns:Paint(edge, "SetVertexColor", "@accent", 0.35)
        return { bar, fade, edge }
    end
    local topBar, bottomBar = Bar(true), Bar(false)
    local clock = ns:NewText(screen, 30, "CENTER", true)
    clock:SetPoint("CENTER", topBar[1], "CENTER", 0, 6)
    local day = ns:NewText(screen, 12, "CENTER")
    day:SetPoint("TOP", clock, "BOTTOM", 0, -2)
    ns:Paint(day, "SetTextColor", "dim")
    -- the clock layout's pieces
    local bigClock = ns:NewText(screen, 96, "CENTER", true)
    bigClock:SetPoint("TOP", screen, "TOP", 0, -70)
    local bigDay = ns:NewText(screen, 15, "CENTER")
    bigDay:SetPoint("TOP", bigClock, "BOTTOM", 0, -6)
    ns:Paint(bigDay, "SetTextColor", "dim")
    local bigLine = screen:CreateTexture(nil, "ARTWORK")
    bigLine:SetTexture(ns.FLAT)
    bigLine:SetSize(260, 1)
    bigLine:SetPoint("TOP", bigDay, "BOTTOM", 0, -22)
    ns:Paint(bigLine, "SetVertexColor", "@accent", 0.55)
    local bigAway = ns:NewText(screen, 20, "CENTER")
    bigAway:SetPoint("TOP", bigLine, "BOTTOM", 0, -20)
    local bigFigures = ns:NewText(screen, 13, "CENTER")
    bigFigures:SetPoint("TOP", bigAway, "BOTTOM", 0, -24)
    ns:Paint(bigFigures, "SetTextColor", "dim")
    local bigHint = ns:NewText(screen, 11, "CENTER")
    bigHint:SetPoint("BOTTOM", screen, "BOTTOM", 0, 60)
    ns:Paint(bigHint, "SetTextColor", "dim")
    bigHint:SetText(ns:Tr("Away  -  move to return"))
    local panelParts = { clock, day, side }
    for _, t in ipairs(topBar) do panelParts[#panelParts + 1] = t end
    for _, t in ipairs(bottomBar) do panelParts[#panelParts + 1] = t end
    local clockParts = { dim, bigClock, bigDay, bigLine, bigAway, bigFigures, bigHint }
    screen:Hide()

    local panel = CreateFrame("Frame", "FantasyGlassUIAFK", WorldFrame, ns.template)      -- not under UIParent: it stays when the UI fades
    panel:SetSize(W, 216 + ROWS * ROW_H)
    panel:SetPoint("RIGHT", WorldFrame, "RIGHT", -60, 0)
    panel:SetFrameStrata("FULLSCREEN")
    if panel.SetFrameLevel then panel:SetFrameLevel(10) end
    panel:SetBackdrop(ns.BACKDROP)
    ns:Paint(panel, "SetBackdropColor", "window", 0.88)
    ns:Paint(panel, "SetBackdropBorderColor", "@accent", 1)
    local glow = panel:CreateTexture(nil, "BORDER")
    glow:SetTexture(ns.FLAT)
    glow:SetHeight(2)
    glow:SetPoint("TOPLEFT", 1, -1)
    glow:SetPoint("TOPRIGHT", -1, -1)
    ns:Paint(glow, "SetVertexColor", "@accent", 0.9)
    -- (the design's crest, when there is one, sits in the top right corner: the words leave room for it)
    local name = ns:NewText(panel, 22, "LEFT", true)
    name:SetPoint("TOPLEFT", 24, -22)
    name:SetWidth(W - 112)
    local who = ns:NewText(panel, 12, "LEFT")
    who:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -4)
    who:SetWidth(W - 112)
    ns:Paint(who, "SetTextColor", "dim")
    local where = ns:NewText(panel, 12, "LEFT")
    where:SetPoint("TOPLEFT", who, "BOTTOMLEFT", 0, -2)
    where:SetWidth(W - 112)
    ns:Paint(where, "SetTextColor", "dim")
    local function Line(y)
        local line = panel:CreateTexture(nil, "ARTWORK")
        line:SetTexture(ns.FLAT)
        line:SetHeight(1)
        line:SetPoint("TOPLEFT", 24, y)
        line:SetPoint("TOPRIGHT", -24, y)
        ns:Paint(line, "SetVertexColor", "@border", 1)
    end
    Line(-100)
    local timer = ns:NewText(panel, 40, "LEFT", true)
    timer:SetPoint("TOPLEFT", 24, -112)
    ns:Paint(timer, "SetTextColor", "@accent")
    local hint = ns:NewText(panel, 11, "LEFT")
    hint:SetPoint("TOPLEFT", timer, "BOTTOMLEFT", 2, -2)
    ns:Paint(hint, "SetTextColor", "dim")
    hint:SetText(ns:Tr("Away  -  move to return"))
    Line(-186)
    -- session figures: label on the left, value on the right
    local rows = {}
    for i = 1, ROWS do
        local label = ns:NewText(panel, 12, "LEFT")
        label:SetPoint("TOPLEFT", 24, -198 - (i - 1) * ROW_H)
        ns:Paint(label, "SetTextColor", "dim")
        local value = ns:NewText(panel, 13, "RIGHT")
        value:SetPoint("TOPRIGHT", -24, -198 - (i - 1) * ROW_H)
        rows[i] = { label = label, value = value }
    end
    local function FillStats()
        local stats = ns.SessionStats and ns:SessionStats() or {}
        for i, row in ipairs(rows) do
            local s = stats[i]
            row.label:SetText(s and s[1] or "")
            row.value:SetText(s and s[2] or "")
        end
        panel:SetHeight(216 + math.max(1, math.min(#stats, ROWS)) * ROW_H)
        local bits = {}
        for i = 1, math.min(4, #stats) do bits[#bits + 1] = format("%s %s", stats[i][1], stats[i][2]) end
        bigFigures:SetText(table.concat(bits, "     "))
    end
    local classColor
    local function Who()
        local parts = {}
        local level = UnitLevel and UnitLevel("player")
        if type(level) == "number" and level > 0 then parts[#parts + 1] = format("%s %d", ns:Tr("Level"), level) end
        local race = UnitRace and UnitRace("player")
        if type(race) == "string" then parts[#parts + 1] = race end
        local class, file
        if UnitClass then class, file = UnitClass("player") end
        if type(class) == "string" then parts[#parts + 1] = class end
        who:SetText(table.concat(parts, " "))
        local zone = GetZoneText and GetZoneText()
        where:SetText(type(zone) == "string" and zone or "")
        local col = type(file) == "string" and RAID_CLASS_COLORS and RAID_CLASS_COLORS[file]
        classColor = type(col) == "table" and type(col.r) == "number" and col or nil
        if classColor then name:SetTextColor(classColor.r, classColor.g, classColor.b) else ns:Paint(name, "SetTextColor", "text") end
    end
    local function Clock()
        local ok, text = pcall(ns.ClockText, ns)
        text = ok and type(text) == "string" and text or ""
        clock:SetText(text); bigClock:SetText(text)
        local t = date("*t")
        local line = ""
        if type(t) == "table" and t.wday then
            local wd = CALENDAR_WEEKDAY_NAMES and CALENDAR_WEEKDAY_NAMES[t.wday]
            local mo = CALENDAR_FULLDATE_MONTH_NAMES and CALENDAR_FULLDATE_MONTH_NAMES[t.month]
            line = wd and mo and format("%s  %d %s", wd, t.day, mo) or format("%d-%02d-%02d", t.year, t.month, t.day)
        end
        day:SetText(line); bigDay:SetText(line)
    end
    local function AwayText(s)
        return s >= 3600 and format("%d:%02d:%02d", math.floor(s / 3600), math.floor(s / 60) % 60, s % 60)
            or format("%d:%02d", math.floor(s / 60), s % 60)
    end
    local function ShowAway(s)
        local t = AwayText(s)
        timer:SetText(t)
        local hex = classColor and format("|cff%02x%02x%02x", classColor.r * 255, classColor.g * 255, classColor.b * 255) or ""
        bigAway:SetText(format(ns:Tr("%s is away  -  %s"), hex .. (UnitName("player") or "") .. (hex ~= "" and "|r" or ""), t))
    end
    local function Layout()
        local w, h = ns.SafeSize(WorldFrame)
        topBar[1]:SetHeight(h and h > 0 and math.floor(h * 0.09) or 70)
        bottomBar[1]:SetHeight(h and h > 0 and math.floor(h * 0.09) or 70)
        side:SetWidth(w and w > 0 and math.floor(w * 0.45) or 600)
        bigClock:ClearAllPoints()                               -- (the clock layout's words stay in the top third, clear of the character)
        bigClock:SetPoint("TOP", screen, "TOP", 0, -(h and h > 0 and math.floor(h * 0.08) or 70))
        local clockStyle = Style() == "CLOCK"
        for _, t in ipairs(panelParts) do t:SetShown(not clockStyle) end
        for _, t in ipairs(clockParts) do t:SetShown(clockStyle) end
    end
    ns.AFKStyleForTests = Style
    local fadeAt
    local function FadeIn()
        if not ns:Motion() then screen:SetAlpha(1); panel:SetAlpha(1) return end
        fadeAt = GetTime()
        screen:SetAlpha(0); panel:SetAlpha(0)
        screen:SetScript("OnUpdate", function()
            local k = math.min(1, (GetTime() - fadeAt) / 0.8)
            screen:SetAlpha(k); panel:SetAlpha(k)
            if k >= 1 then screen:SetScript("OnUpdate", nil) end
        end)
    end
    panel:Hide()

    local away, since = false, 0
    local function Leave()
        if not away then return end
        away = false
        pcall(UIParent.SetAlpha, UIParent, 1)
        if MoveViewLeftStop then pcall(MoveViewLeftStop) end
        screen:SetScript("OnUpdate", nil)
        panel:Hide()
        screen:Hide()
    end
    local function Enter()
        if away or InCombatLockdown() then return end
        away, since = true, GetTime()
        local scale = UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()
        if type(scale) == "number" and scale > 0 then panel:SetScale(scale); screen:SetScale(1) end
        name:SetText(UnitName("player") or "")
        pcall(Who); pcall(Clock); pcall(Layout)
        pcall(UIParent.SetAlpha, UIParent, 0)
        if MoveViewLeftStart and ns:Motion() then pcall(MoveViewLeftStart, 0.04) end
        pcall(FillStats); pcall(ShowAway, 0)
        screen:Show()
        panel:SetShown(Style() ~= "CLOCK")
        pcall(FadeIn)
    end
    -- When to show it. By default: when the game marks you away (its own timer, about five minutes,
    -- which add-ons cannot change). With "afkDelay" set, Fantasy Glass UI keeps its own idle clock instead and
    -- shows the screen after that many minutes without you moving, casting, targeting or moving the
    -- mouse. Optionally it also marks the character away at that moment (the same as typing /afk);
    -- that can only make "away" come sooner, never later than the game's own timer.
    local lastActive, lastX, lastY = GetTime(), 0, 0
    local function Active() lastActive = GetTime() end
    ns.AFKActive = Active
    local function Delay() return math.max(0, math.min(60, tonumber(ns.db.afkDelay) or 0)) * 60 end

    local function Check()
        if not ns.db.afkScreen or InCombatLockdown() then Leave() return end
        local delay = Delay()
        if delay > 0 then                                    -- our own clock
            if GetTime() - lastActive >= delay then
                if not away and ns.db.afkFlag then
                    local ok, afk = pcall(UnitIsAFK, "player")
                    if ok and ns.Is(afk, false) then pcall(C_ChatInfo.SendChatMessage, "", "AFK") end
                end
                Enter()
            else
                Leave()
            end
            return
        end
        -- (the game can hide even whether you yourself are away, around the start of a fight: then you are not)
        local ok, afk = pcall(UnitIsAFK, "player")
        if ok and ns.Yes(afk) then Enter() else Leave() end
    end

    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "PLAYER_FLAGS_CHANGED", "PLAYER_REGEN_DISABLED", "PLAYER_ENTERING_WORLD", "PLAYER_LEAVING_WORLD" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    for _, e in ipairs({ "PLAYER_STARTED_MOVING", "PLAYER_STOPPED_MOVING", "PLAYER_TARGET_CHANGED", "UNIT_SPELLCAST_START",
                         "UNIT_SPELLCAST_SUCCEEDED", "PLAYER_STARTED_TURNING", "PLAYER_STOPPED_TURNING", "LOOT_OPENED", "MERCHANT_SHOW",
                         "CHAT_MSG_WHISPER_INFORM" }) do
        pcall(ev.RegisterEvent, ev, e)
    end
    ev:SetScript("OnEvent", ns:Guard("Convenience events", function(_, event, unit)
        if event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_LEAVING_WORLD" then Active(); Leave() return end
        if event == "PLAYER_FLAGS_CHANGED" or event == "PLAYER_ENTERING_WORLD" then Check() return end
        if event:sub(1, 15) == "UNIT_SPELLCAST_" and unit ~= "player" then return end
        Active()
        if Delay() > 0 then Check() end
    end))
    -- a safety net: whatever happens, the interface is never left faded while you are not away
    ns:Every(1, "AFK screen", function()
        if GetCursorPosition then                           -- the mouse moving counts as you being here
            local ok, x, y = pcall(GetCursorPosition)
            if ok and type(x) == "number" and type(y) == "number" and (x ~= lastX or y ~= lastY) then
                lastX, lastY = x, y
                Active()
            end
        end
        if away then
            local s = math.floor(GetTime() - since)
            pcall(ShowAway, s)
            pcall(FillStats); pcall(Clock); pcall(Layout)
            if panel:IsShown() == (Style() == "CLOCK") then panel:SetShown(Style() ~= "CLOCK") end
        end
        Check()
    end)
    ns.LeaveAFKScreen = Leave
end)

------------------------------------------------------------------------------------------
-- A screenshot each time you gain a level.
------------------------------------------------------------------------------------------
ns:NewModule("levelShot", function()
    if not Screenshot then return end
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("PLAYER_LEVEL_UP")
    ev:SetScript("OnEvent", ns:Guard("Convenience events", function()
        ns:After(1.5, function() pcall(Screenshot) end)        -- after the level-up banner has appeared
    end))
end)
