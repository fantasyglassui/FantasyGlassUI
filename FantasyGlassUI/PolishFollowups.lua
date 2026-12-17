local _, ns = ...

------------------------------------------------------------------------------------------
-- (14.5) Polish follow-ups from 14.0's looks (the 14.5 plan, group H). Each part says its idea.
-- The settings window's parts are in FantasyGlassUI_Options; these are the helpers and the pieces
-- that run in the game.
------------------------------------------------------------------------------------------

------------------------------------------------------------------------------------------
-- (14.5, idea 181) A chat bubble's name tab fits a short bubble. The bubble is the game's frame and
-- keeps its size; the tab gives way instead: first the grey extras after the name ("Mage 60",
-- <guild>, "speaks Orcish") go, then the name itself is cut short ("..."). bubbleW: the bubble's
-- width; fullW: the tab's words with the extras; nameW: the name alone; inset: from the bubble's left
-- edge to the name. Returns "full", "name", or the width to cut the name to.
------------------------------------------------------------------------------------------
ns.BUBBLE_TAB_RIGHT = 11                                     -- (the tab's own room past the name, and a little of the bubble's corner)
function ns.BubbleTabFit(bubbleW, fullW, nameW, inset)
    local function width(v)
        if ns:IsSecret(v) then return nil end
        local n = tonumber(v)
        if n and n == n and n >= 0 and n < math.huge then return n end
    end
    bubbleW, fullW, nameW, inset = width(bubbleW), width(fullW), width(nameW), width(inset) or 28
    if not bubbleW or not fullW or bubbleW <= 0 then return "full" end
    local room = bubbleW - inset - ns.BUBBLE_TAB_RIGHT
    if fullW <= room then return "full" end
    if nameW and not ns:IsSecret(nameW) and nameW <= room then return "name" end
    return math.max(36, math.floor(room))
end

------------------------------------------------------------------------------------------
-- (14.5, idea 182) Typing dots. With "Typing dots for your party" on (bubbleTyping, off as it comes:
-- the choice parked in 14.0 is the owner's), while you type a line to your party, party members who
-- use Fantasy Glass UI with it on see three dots by your frame on their party frames, and you see
-- theirs. Only that you are typing is sent, as a hidden add-on message ("T:1", then "T:0"), never the
-- words, at most once every few seconds, and never during the game's chat lockdown. Not in a raid.
------------------------------------------------------------------------------------------
local TYPING_PREFIX = "FGUI"
local TYPING_CHATS = { PARTY = true, PARTY_LEADER = true, INSTANCE_CHAT = true, INSTANCE_CHAT_LEADER = true }
ns.TYPING_EVERY, ns.TYPING_HOLD = 4, 6                       -- seconds between "still typing", and how long dots stay after the last
-- What an edit box's state sends: "T:1" (typing to the party), "T:0" (stopped, after "T:1"), or nil.
-- A command ("/...") is not a line to the party.
function ns.TypingMessage(chatType, text, sent)
    local typing = type(chatType) == "string" and not ns:IsSecret(chatType) and TYPING_CHATS[chatType] == true and type(text) == "string" and not ns:IsSecret(text)
        and text:find("%S") ~= nil and text:sub(1, 1) ~= "/"
    if typing then return "T:1", true end
    if sent then return "T:0", false end
    return nil, false
end
-- What a heard message says: true typing, false stopped, nil not one of these.
function ns.TypingHeard(text)
    if type(text) ~= "string" or ns:IsSecret(text) then return nil end
    if text == "T:1" then return true elseif text == "T:0" then return false end
    return nil
end
-- The party unit a sender is ("party2"), from roster entries { unit, name, realm }; nil when none.
function ns.TypingUnitFor(sender, roster)
    if type(sender) ~= "string" or ns:IsSecret(sender) or type(roster) ~= "table" then return nil end
    local bare = sender:match("^([^%-]+)") or sender
    for _, e in ipairs(roster) do
        if type(e) == "table" and type(e.name) == "string" and not ns:IsSecret(e.name) and not ns:IsSecret(e.realm) then
            local full = (type(e.realm) == "string" and e.realm ~= "") and (e.name .. "-" .. e.realm) or e.name
            if sender == full or ((e.realm == nil or e.realm == "") and bare == e.name) then return e.unit end
        end
    end
    return nil
end
local function TypingRoster()
    local out = {}
    for i = 1, 4 do
        local unit = "party" .. i
        local ok, name, realm = pcall(UnitName, unit)
        if ok and type(name) == "string" and not ns:IsSecret(name) and not ns:IsSecret(realm) then
            out[#out + 1] = { unit = unit, name = name, realm = type(realm) == "string" and realm or nil }
        end
    end
    return out
end
ns:NewModule("bubbleTyping", function()
    local chat = C_ChatInfo
    if type(chat) ~= "table" or not chat.SendAddonMessage or not chat.RegisterAddonMessagePrefix then return end
    pcall(chat.RegisterAddonMessagePrefix, TYPING_PREFIX)
    local function Channel()
        if ns.Yes(IsInRaid and IsInRaid()) then return nil end
        if ns.Yes(IsInGroup and IsInGroup(LE_PARTY_CATEGORY_INSTANCE or 2)) then return "INSTANCE_CHAT" end
        if ns.Yes(IsInGroup and IsInGroup()) then return "PARTY" end
        return nil
    end
    local sent, lastAt = false, 0
    local function Say(msg)
        local channel = Channel()
        if InCombatLockdown() or not channel or ns:MessagingLocked() then return false end
        return pcall(chat.SendAddonMessage, TYPING_PREFIX, msg, channel)
    end
    local function Look(box)
        local okT, text = pcall(box.GetText, box)
        local okC, kind = pcall(box.GetAttribute, box, "chatType")
        local msg, now = ns.TypingMessage(okC and kind or nil, okT and text or nil, sent)
        if msg == "T:1" then
            local t = GetTime()
            if sent and t - lastAt < ns.TYPING_EVERY then return end
            if Say(msg) then sent, lastAt = true, t end
        elseif msg == "T:0" then
            Say(msg)
            sent = now
        end
    end
    local function Stop() if sent then Say("T:0"); sent = false end end
    for i = 1, 10 do  -- (the game keeps ten chat windows)
        local box = _G["ChatFrame" .. i .. "EditBox"]
        if type(box) == "table" and box.HookScript then
            pcall(box.HookScript, box, "OnTextChanged", ns:Guard("Typing dots", function(self) Look(self) end))
            pcall(box.HookScript, box, "OnHide", ns:Guard("Typing dots", Stop))
        end
    end

    -- the dots: a small rounded chip by a party frame, its three dots rising in turn (still with Reduce motion)
    local chips, until_ = {}, {}
    local function Chip(i)
        if InCombatLockdown() then return nil end
        local pf = _G["FantasyGlassUI_Party" .. i]
        if not ns:Usable(pf) or not pf.IsVisible then return nil end
        local ok, visible = pcall(pf.IsVisible, pf)
        if not ok or not ns.Yes(visible) then return nil end
        if chips[i] then
            local existing = chips[i]
            if existing.pf ~= pf then
                existing:ClearAllPoints()
                existing:SetPoint("BOTTOMLEFT", pf, "TOPRIGHT", -14, -6)
                existing.pf = pf
            end
            return existing
        end
        local f = CreateFrame("Frame", nil, UIParent)
        f:SetSize(34, 16)
        f:SetPoint("BOTTOMLEFT", pf, "TOPRIGHT", -14, -6)
        f:SetFrameStrata("MEDIUM")
        local back = f:CreateTexture(nil, "BACKGROUND")
        back:SetAllPoints()
        ns:SliceTexture(back, "round.tga")
        ns:Paint(back, "SetVertexColor", "window", 0.92)
        local rim = f:CreateTexture(nil, "BORDER")
        rim:SetAllPoints()
        ns:SliceTexture(rim, "round_edge.tga")
        ns:Paint(rim, "SetVertexColor", "@border", 1)
        f.dots = {}
        for k = 1, 3 do
            local d = f:CreateTexture(nil, "OVERLAY")
            d:SetTexture(ns.MEDIA .. "dot.tga")
            d:SetSize(5, 5)
            d:SetPoint("CENTER", f, "CENTER", (k - 2) * 8, 0)
            ns:Paint(d, "SetVertexColor", "@accent", 1)
            f.dots[k] = d
        end
        f.pf = pf
        local t = 0
        f:SetScript("OnUpdate", function(self, elapsed)
            t = t + (tonumber(elapsed) or 0)
            if InCombatLockdown() or not ns:Usable(self.pf) or GetTime() > (until_[i] or 0) then self:Hide(); return end
            local ok, visible = pcall(self.pf.IsVisible, self.pf)
            if not ok or not ns.Yes(visible) then self:Hide(); return end
            for k, d in ipairs(self.dots) do
                d:SetAlpha(ns:Motion() and (0.35 + 0.65 * math.max(0, math.sin(t * 4 - k * 0.9))) or 0.9)
            end
        end)
        f:Hide()
        chips[i] = f
        return f
    end
    ns.typingChips = chips
    local ev = CreateFrame("Frame")
    pcall(ev.RegisterEvent, ev, "CHAT_MSG_ADDON")
    pcall(ev.RegisterEvent, ev, "GROUP_ROSTER_UPDATE")
    pcall(ev.RegisterEvent, ev, "PLAYER_REGEN_DISABLED")
    ev:SetScript("OnEvent", ns:Guard("Typing dots", function(_, event, prefix, text, _, sender)
        if event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_REGEN_DISABLED" then   -- (14.5 polish: and gone as a fight starts)
            for i, f in pairs(chips) do until_[i] = 0; f:Hide() end
            return
        end
        if not ns.Is(prefix, TYPING_PREFIX) then return end           -- (14.5: a hidden prefix is not ours)
        local typing = ns.TypingHeard(text)
        if typing == nil then return end
        -- Both protocol messages are ignored during lockdown. The combat-start event already hides existing chips.
        if InCombatLockdown() then return end
        if not Channel() then return end
        local unit = ns.TypingUnitFor(sender, TypingRoster())
        local i = unit and tonumber(unit:match("(%d+)$"))
        if not i then return end
        -- Stopping never creates or reanchors anything, even outside combat.
        if not typing then
            until_[i] = 0
            if chips[i] then chips[i]:Hide() end
            return
        end
        local f = Chip(i)
        if not f then return end
        until_[i] = GetTime() + ns.TYPING_HOLD
        f:Show()
    end))
end)

------------------------------------------------------------------------------------------
-- (14.5, idea 184) The minimap's Celestial sun and moon, by the game's clock, can be switched off
-- (minimapSky): on the square map's top edge and on the round map's ring alike.
------------------------------------------------------------------------------------------
function ns.MinimapSkyOn() return not ns.db or ns.db.minimapSky ~= false end
function ns:ApplyMinimapSky()
    local edge = ns.minimapRunes
    if edge and edge.Place then pcall(edge.Place) end
    if ns.CelestialRoundTick then pcall(ns.CelestialRoundTick, ns) end
end

------------------------------------------------------------------------------------------
-- (14.5, idea 185) Under a round or diamond map the square panel goes, and with it Starcut's three
-- status gems. With minimapGemsRow on, the gems stay as a small row under the map (where they sit on
-- the square panel: between the coordinates and the clock). Only the first row; only with Starcut.
------------------------------------------------------------------------------------------
function ns.StatusGemsRowOn() return ns.db and ns.db.minimapGemsRow == true or false end
function ns:ApplyStatusGemsRow()
    local gems, box = ns.statusGems, ns.minimapBox
    if type(gems) ~= "table" or type(box) ~= "table" or not rawget(box, "suiPanelHidden") then return false end
    local want = ns.StatusGemsRowOn() and rawget(gems, "suiOn") == true
    if want then
        gems.suiPanelHid = nil
        gems:Show()
        if ns.StatusGemsTick then pcall(ns.StatusGemsTick, ns) end
    elseif ns.Yes(gems:IsShown()) then
        gems.suiPanelHid = true                              -- (shown again with the square panel)
        gems:Hide()
    end
    return want
end

------------------------------------------------------------------------------------------
-- (14.5, idea 194) Starcut detail "Automatic": High, Medium or Lite picked from the frame rate. Read
-- every five seconds out of a fight; it steps down after two slow readings in a row and up after three
-- fast ones, one step at a time, with a gap between the two marks so it does not swing back and forth.
-- A reading at the game's background cap (the window is behind another) is passed over.
------------------------------------------------------------------------------------------
ns.STARCUT_AUTO = { down3 = 40, down2 = 25, up1 = 45, up2 = 60, slow = 2, fast = 3 }
-- The level one reading points to, from `level` (3 High, 2 Medium, 1 Lite).
function ns.StarcutAutoNext(level, fps)
    local A = ns.STARCUT_AUTO
    level = tonumber(level) or 3
    fps = tonumber(fps)
    if not fps or ns:IsSecret(fps) or fps <= 0 then return level end
    if level >= 3 then return fps < A.down3 and 2 or 3 end
    if level == 2 then
        if fps < A.down2 then return 1 end
        if fps >= A.up2 then return 3 end
        return 2
    end
    return fps >= A.up1 and 2 or 1
end
local auto = { level = 3, slow = 0, fast = 0 }
ns.starcutAuto = auto
function ns.StarcutAutoLevel() return auto.level end
-- One reading; returns the level now and whether it changed.
function ns:StarcutAutoRead(fps, cap)
    fps, cap = tonumber(fps), tonumber(cap)
    if not fps or ns:IsSecret(fps) then return auto.level, false end
    if cap and cap > 0 and math.abs(fps - cap) < 1.5 then return auto.level, false end    -- (in the background)
    local want = ns.StarcutAutoNext(auto.level, fps)
    if want < auto.level then auto.slow, auto.fast = auto.slow + 1, 0
    elseif want > auto.level then auto.fast, auto.slow = auto.fast + 1, 0
    else auto.slow, auto.fast = 0, 0 end
    local A = ns.STARCUT_AUTO
    if auto.slow >= A.slow or auto.fast >= A.fast then
        auto.level = auto.level + (want < auto.level and -1 or 1)
        auto.slow, auto.fast = 0, 0
        return auto.level, true
    end
    return auto.level, false
end
ns:Every(5, "Starcut automatic detail", function()
    if not (ns.db and ns.db.starcutQuality == "AUTO") or ns.Yes(InCombatLockdown()) then return end
    local okF, fps = pcall(GetFramerate)
    local okC, cap = pcall(GetCVar, "maxFPSBk")
    local _, changed = ns:StarcutAutoRead(okF and fps, okC and cap)
    if changed and ns.ApplyStarcut then pcall(ns.ApplyStarcut, ns) end
end)

------------------------------------------------------------------------------------------
-- (14.5, idea 195) The cast bar's Starcut flash and shatter on a pale accent. The flash is light added
-- over the fill: on a pale fill it whited the bar out. Its strength now falls as the accent gets paler,
-- and the shards start a little see-through there.
------------------------------------------------------------------------------------------
local function Lum(c)
    if type(c) ~= "table" or type(c[1]) ~= "number" or type(c[2]) ~= "number" or type(c[3]) ~= "number" then return 0.3 end
    return c[1] * 0.299 + c[2] * 0.587 + c[3] * 0.114
end
function ns.CastFlashAlpha(base, color)
    base = tonumber(base) or 0.75
    local l = Lum(color or (ns.theme and ns.theme.accent))
    if l <= 0.45 then return base end
    return base * math.max(0.35, 1 - (l - 0.45) * 1.3)
end
function ns.CastShardAlpha(color)
    local l = Lum(color or (ns.theme and ns.theme.accent))
    return l > 0.6 and 0.8 or 1
end

------------------------------------------------------------------------------------------
-- (14.5, idea 196) The tooltip's header plate as wide as the name on its first line (and its padding),
-- not the whole tooltip. textW: the first line's width; tipW: the tooltip's. nil: the whole width (a long
-- name, or a size the game keeps hidden in a fight).
------------------------------------------------------------------------------------------
function ns.TipHeadWidth(textW, tipW)
    textW, tipW = tonumber(textW), tonumber(tipW)
    if not textW or not tipW or ns:IsSecret(textW) or ns:IsSecret(tipW) or textW <= 0 or tipW <= 0 then return nil end
    local w = math.floor(textW + 22 + 0.5)
    if w >= tipW - 20 then return nil end
    return w
end

------------------------------------------------------------------------------------------
-- (14.5, idea 197) The quest tracker by zone, each zone folding on its own (trackerZones), and a
-- compact mode (trackerCompact): one line a quest with its count of objectives done, the objectives
-- shown only for the quest you follow.
------------------------------------------------------------------------------------------
-- The zone heading a quest sits under in the quest log (the header before it), or nil.
function ns.QuestZoneOf(logIndex)
    local QL = C_QuestLog
    if type(logIndex) ~= "number" or not (QL and QL.GetInfo) then return nil end
    for i = logIndex, math.max(1, logIndex - 60), -1 do
        local ok, info = pcall(QL.GetInfo, i)
        if ok and type(info) == "table" and info.isHeader then
            local t = info.title
            if type(t) == "string" and not ns:IsSecret(t) and t ~= "" then return t end
            return nil
        end
    end
    return nil
end
-- entries { { id = , zone = } } in the tracker's order -> groups { { zone = , ids = { ... } } } in the order
-- each zone is first met; quests with no zone together at the end under "Other".
function ns.TrackerGroups(entries)
    local groups, at, other = {}, {}, nil
    for _, e in ipairs(type(entries) == "table" and entries or {}) do
        local z = e.zone
        if type(z) == "string" and z ~= "" then
            if not at[z] then at[z] = { zone = z, ids = {} }; groups[#groups + 1] = at[z] end
            table.insert(at[z].ids, e.id)
        else
            other = other or { zone = false, ids = {} }
            table.insert(other.ids, e.id)
        end
    end
    if other then groups[#groups + 1] = other end
    return groups
end
-- How many of a quest's objectives are done, of how many (those with words).
function ns.TrackerProgress(objs)
    local done, total = 0, 0
    for _, o in ipairs(type(objs) == "table" and objs or {}) do
        if type(o) == "table" and type(o.text) == "string" and o.text ~= "" then
            total = total + 1
            if o.finished then done = done + 1 end
        end
    end
    return done, total
end
function ns.TrackerZoneClosed(zone)
    local t = ns.db and ns.db.trackerZonesClosed
    return type(t) == "table" and type(zone) == "string" and t[zone] == true or false
end
function ns:TrackerToggleZone(zone)
    if type(zone) ~= "string" then return nil end
    if type(ns.db.trackerZonesClosed) ~= "table" then ns.db.trackerZonesClosed = {} end
    local closed = not ns.TrackerZoneClosed(zone)
    ns.db.trackerZonesClosed[zone] = closed or nil
    return closed
end

------------------------------------------------------------------------------------------
-- (14.5, idea 201) The theme's sounds on a sound channel of their own choosing (soundPackChannel): the
-- game plays an add-on's sound at the volume of a channel, with no volume of its own, so the pack can
-- leave Sound effects for Ambience or Dialog, and that channel's slider in the game's sound settings is
-- the pack's volume.
------------------------------------------------------------------------------------------
ns.SOUND_CHANNELS = { "SFX", "Ambience", "Dialog", "Master" }
function ns.SoundPackChannel()
    local c = ns.db and ns.db.soundPackChannel
    for _, ok in ipairs(ns.SOUND_CHANNELS) do if c == ok then return c end end
    return "SFX"
end

------------------------------------------------------------------------------------------
-- (14.5, idea 202) The add-on's own windows snap to each other's edges as one is let go after a drag
-- (snapWindows; hold Shift to place freely), as the panels do in move mode (ns.SnapToPanels). A
-- window is given this with ns:SnapWindow(win); its own code saves its place after StopMovingOrSizing,
-- which by then is the snapped one.
------------------------------------------------------------------------------------------
ns.snapWindows = setmetatable({}, { __mode = "k" })
local function Rect(f)
    local ok, l, b, w, h, fs, us = pcall(function()
        return f:GetLeft(), f:GetBottom(), f:GetWidth(), f:GetHeight(), f:GetEffectiveScale(), UIParent:GetEffectiveScale()
    end)
    if not ok then return nil end
    for _, v in ipairs({ l or false, b or false, w or false, h or false, fs or false, us or false }) do
        if type(v) ~= "number" or ns:IsSecret(v) then return nil end
    end
    if us <= 0 or fs <= 0 then return nil end
    local k = fs / us
    return { l * k, (l + w) * k, (b + h) * k, b * k }, fs, us
end
-- How far (in the window's own units) the window must move to meet the nearest edge, or 0, 0.
function ns:SnapWindowNow(win)
    if not (ns.db and ns.db.snapWindows ~= false) or ns.Yes(IsShiftKeyDown and IsShiftKeyDown()) or not ns.SnapToPanels then return 0, 0 end
    if ns.Yes(InCombatLockdown()) then                         -- (a window holding secure buttons can't move in a fight)
        local okP, prot = pcall(win.IsProtected, win)
        if not okP or ns.Yes(prot) then return 0, 0 end
    end
    local mine, fs, us = Rect(win)
    if not mine then return 0, 0 end
    local others = {}
    for other in pairs(ns.snapWindows) do
        if other ~= win and ns.Yes(other:IsVisible()) then
            local r = Rect(other)
            if r then others[#others + 1] = r end
        end
    end
    local ax, ay = ns.SnapToPanels(mine, others, 10)
    if ax == 0 and ay == 0 then return 0, 0 end
    local point, rel, relPoint, x, y = ns.SafePoint(win, 1)          -- (14.5: nil when hidden)
    local ok = point ~= nil
    if not ok or type(point) ~= "string" or type(x) ~= "number" or type(y) ~= "number" then return 0, 0 end
    local dx, dy = ax * us / fs, ay * us / fs
    win:ClearAllPoints()
    win:SetPoint(point, rel or UIParent, relPoint or point, x + dx, y + dy)
    return dx, dy
end
function ns:SnapWindow(win)
    if type(win) ~= "table" or not win.StopMovingOrSizing or ns.snapWindows[win] ~= nil then return false end
    ns.snapWindows[win] = true
    pcall(hooksecurefunc, win, "StartMoving", function(self) self.suiSnapMoving = true end)
    pcall(hooksecurefunc, win, "StopMovingOrSizing", function(self)
        if not rawget(self, "suiSnapMoving") then return end              -- (a resize is not a move)
        self.suiSnapMoving = nil
        pcall(ns.SnapWindowNow, ns, self)
    end)
    return true
end

------------------------------------------------------------------------------------------
-- (14.5, idea 203) Window and panel places kept for each screen size (posPerScreen). The places in use
-- are ns.db.pos (panels) and ns.db.windowPos (the game's windows); a copy is kept for the screen size they
-- were made on (ns.db.posSets["2560x1440"]). Back on a size seen before, its places return; on a new one,
-- the places carry over as before and become that size's own.
------------------------------------------------------------------------------------------
local function Copy(t)
    local out = {}
    for k, v in pairs(type(t) == "table" and t or {}) do
        if type(v) == "table" then local c = {}; for i, x in pairs(v) do c[i] = x end; out[k] = c else out[k] = v end
    end
    return out
end
-- For db going to screen `key`: keep the places in use for the size before, then take the new size's
-- own when there are any. Returns true when the places changed.
function ns.SwapScreenPlaces(db, key)
    if type(db) ~= "table" or type(key) ~= "string" then return false end
    if type(db.posSets) ~= "table" then db.posSets = {} end
    local was = db.posScreen
    if was == key then return false end
    if type(was) == "string" and was ~= "" then db.posSets[was] = { pos = Copy(db.pos), windowPos = Copy(db.windowPos) } end
    db.posScreen = key
    local set = db.posSets[key]
    if type(set) ~= "table" then return false end
    db.pos, db.windowPos = Copy(set.pos), Copy(set.windowPos)
    return true
end
local function NowScreen()
    local ok, w, h = pcall(GetPhysicalScreenSize)
    return ok and not ns:IsSecret(w) and not ns:IsSecret(h) and w ~= nil and h ~= nil and ns.ScreenKey(w, h) or nil
end
-- every panel put where the places in use say (or where it began), out of a fight
local function Replace()
    if ns.Yes(InCombatLockdown()) then ns.screenReplace = true; return false end
    ns.screenReplace = nil
    for _, entry in ipairs(ns.movables or {}) do
        local f, p = entry.frame, ns.db.pos[entry.key]
        p = (type(p) == "table" and type(p[1]) == "string" and type(p[3]) == "number" and type(p[4]) == "number") and p or entry.home
        if type(f) == "table" and type(p) == "table" then
            pcall(function() f:ClearAllPoints(); f:SetPoint(p[1], UIParent, p[2] or p[1], p[3], p[4]) end)
        end
    end
    return true
end
ns.ScreenPlacesReplace = Replace
do
    local function AtLogin()                                 -- (before the panels are made: they are made where the places say)
        if ns.db and ns.db.posPerScreen ~= false then
            local key = NowScreen()
            if key then pcall(ns.SwapScreenPlaces, ns.db, key) end
        end
    end
    if type(ns.InitDB) == "function" then hooksecurefunc(ns, "InitDB", AtLogin) end
    local ev = CreateFrame("Frame")
    for _, e in ipairs({ "DISPLAY_SIZE_CHANGED", "PLAYER_REGEN_ENABLED", "PLAYER_LOGOUT" }) do pcall(ev.RegisterEvent, ev, e) end
    ev:SetScript("OnEvent", ns:Guard("Places for each screen", function(_, event)
        if not (ns.db and ns.db.posPerScreen ~= false) then return end
        if event == "PLAYER_REGEN_ENABLED" then if ns.screenReplace then Replace() end return end
        local key = NowScreen()
        if not key then return end
        if event == "PLAYER_LOGOUT" then                     -- (this size's places kept as they are now)
            if type(ns.db.posSets) ~= "table" then ns.db.posSets = {} end
            ns.db.posSets[key] = { pos = Copy(ns.db.pos), windowPos = Copy(ns.db.windowPos) }
            ns.db.posScreen = key
            return
        end
        if ns.SwapScreenPlaces(ns.db, key) then Replace() end
    end))
end

------------------------------------------------------------------------------------------
-- (14.5, idea 190) A retired theme's name typed in the theme picker's search finds its twin. Returns
-- { { old = key, new = key, name = "Celestial: Quiet" } } for every retired theme whose name (in your
-- language or English, or its key) holds all the typed words.
------------------------------------------------------------------------------------------
function ns.RetiredTwins(query)
    local words = {}
    for w in tostring(query or ""):lower():gmatch("%S+") do words[#words + 1] = w end
    local out = {}
    if #words == 0 or type(ns.RETIRED_THEME_NAMES) ~= "table" then return out end
    local keys = {}
    for old in pairs(ns.RETIRED_THEME_NAMES) do keys[#keys + 1] = old end
    table.sort(keys)
    for _, old in ipairs(keys) do
        local name = ns.RETIRED_THEME_NAMES[old]
        local hay = (tostring(name) .. "\n" .. (ns.Tr and ns:Tr(name) or "") .. "\n" .. old):lower()
        local all = true
        for _, w in ipairs(words) do if not hay:find(w, 1, true) then all = false; break end end
        local new = ns.RETIRED_THEMES and ns.RETIRED_THEMES[old]
        if all and new and ns.themes and ns.themes[new] then out[#out + 1] = { old = old, new = new, name = name } end
    end
    return out
end

------------------------------------------------------------------------------------------
-- (14.5, idea 188) The theme picker remembers its last view (ns.db.pickerView): the family shown, By
-- color or By mood, the order and Light or dark. The quiz and a search are not kept.
------------------------------------------------------------------------------------------
local VIEW_FAMILIES = { GLASS = true, FANTASY = true, CELESTIAL = true, LEGACY = true, FAVORITE = true, RECENT = true, MOSTUSED = true,
                        FORCLASS = true, SEASON = true, MINE = true, HIDDEN = true }
function ns.PickerViewSave(p)
    if type(p) ~= "table" then return nil end
    return { family = VIEW_FAMILIES[p.family] and p.family or nil, byColor = p.byColor == true or nil, byMood = p.byMood == true or nil,
             sort = (p.sort == "name" or p.sort == "new") and p.sort or nil, shade = (p.shade == "dark" or p.shade == "light") and p.shade or nil }
end
-- What a saved view gives back, checked: { family, byColor, byMood, sort, shade } (nil family: the theme in use's).
function ns.PickerViewLoad(v)
    if type(v) ~= "table" then return { sort = "usual", shade = "any" } end
    local byColor = v.byColor == true
    return { family = VIEW_FAMILIES[v.family] and v.family or nil, byColor = byColor, byMood = (not byColor) and v.byMood == true,
             sort = (v.sort == "name" or v.sort == "new") and v.sort or "usual", shade = (v.shade == "dark" or v.shade == "light") and v.shade or "any" }
end
