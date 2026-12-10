local _, ns = ...
local Secret = function(v) return ns:IsSecret(v) end

------------------------------------------------------------------------------------------
-- First-week coach (15.0, idea 156): over a new player's first five sessions, a small card now and
-- then with one tip about something they have not used yet. Never in a fight, at most three a
-- session, each tip once, and "No more tips" turns it off. On for a new install only: saved data
-- that was already there when 15.0 first ran is an existing player's, and the coach stays off.
-- Kept per account in ns.root.firstWeekCoach = { born, sessions, shown = {}, used = {}, done }.
------------------------------------------------------------------------------------------
ns.COACH_SESSIONS = 5           -- play sessions the coach works in
ns.COACH_DAYS = 14              -- ...and no longer than this after the install
ns.COACH_PER_SESSION = 3        -- tips at most in one session
ns.COACH_FIRST = 120            -- seconds after logging in before the first one
ns.COACH_GAP = 600              -- seconds between two tips
ns.COACH_HOLD = 25              -- seconds a card stays

-- The tips, in the order they are offered. `frames`: a window of ours that, once seen open, means
-- it was used; `hook`: a function of ours whose call means it was used; `cmd`: what "Show me" types
-- after /fgui; `available`: false while the feature is off.
ns.COACH_TIPS = {
    { key = "settings", title = "Every setting in one place", cmd = "", frames = { "FantasyGlassUIConfig" },
      text = "Type /fgui for the settings. Right-click a setting to keep its explanation open." },
    { key = "bags", title = "Your bags in one window", frames = { "FantasyGlassUIBags" },
      available = function(db) return db.bagWindow ~= false end,
      text = "Press B: one bag window that sorts, searches and marks what is new." },
    { key = "planner", title = "Plan your route", cmd = "plan", frames = { "FantasyGlassUIPlanner" },
      text = "The route planner plans your levelling around your character. Type /fgui plan." },
    { key = "gold", title = "Where your gold goes", cmd = "gold", frames = { "FantasyGlassUIGold" },
      text = "Type /fgui gold for ways to make gold and where yours went." },
    { key = "ask", title = "Ask the way", cmd = "ask where is the nearest innkeeper", hook = "AskPlace",
      text = "Type /fgui ask where is the nearest innkeeper (or flight master, trainer, repairs, mailbox)." },
    { key = "move", title = "Move anything", hook = "ToggleMove",
      text = "Type /fgui move to drag any panel where you like it, and again to lock them." },
    { key = "starcut", title = "Starcut", cmd = "starcut", hook = "StarcutCommand",
      text = "Starcut gives the frames a cut-gem look. Type /fgui starcut for its presets." },
    { key = "report", title = "Something wrong?", hook = "ProblemReport",
      text = "Type /fgui report: what is needed to report a problem, as text to copy." },
}

-- The coach's record, made the first time it is asked for. `fresh`: nothing was saved before this
-- session (ns.freshInstall); `reset`: there was saved data, too old to read (an existing player).
-- Returns the record and true when the coach is to be switched on (a new install).
function ns.CoachStart(root, fresh, reset, now)
    if type(root) ~= "table" then return nil, false end
    local st = root.firstWeekCoach
    if type(st) == "table" then
        if type(st.shown) ~= "table" then st.shown = {} end
        if type(st.used) ~= "table" then st.used = {} end
        return st, false
    end
    local new = fresh == true and not reset
    st = { born = new and (tonumber(now) or 0) or 0, sessions = 0, shown = {}, used = {}, done = not new or nil, wasOn = new or nil }
    root.firstWeekCoach = st
    return st, new
end
-- Is the coach still at work? (switched on, within five sessions and two weeks of the install)
function ns.CoachActive(st, on, now)
    if not on or type(st) ~= "table" or st.done then return false end
    if (tonumber(st.sessions) or 0) > ns.COACH_SESSIONS then return false end
    local born, t = tonumber(st.born) or 0, tonumber(now)
    if born <= 0 or (t and t - born > ns.COACH_DAYS * 86400) then return false end
    return true
end
-- The next tip: the first not shown yet, whose feature is on and has not been used.
function ns.CoachPick(st, tips, db)
    if type(st) ~= "table" then return nil end
    db = type(db) == "table" and db or {}
    for _, tip in ipairs(tips or ns.COACH_TIPS) do
        local ok = not st.shown[tip.key] and not st.used[tip.key]
        if ok and tip.available then
            local okA, yes = pcall(tip.available, db)
            ok = okA and yes ~= false
        end
        if ok then return tip end
    end
    return nil
end
-- May a tip be shown now? `sess`: this session's { started, count, last }.
function ns.CoachReady(sess, now, fight)
    if fight or type(sess) ~= "table" or type(now) ~= "number" then return false end
    if (sess.count or 0) >= ns.COACH_PER_SESSION then return false end
    if now - (sess.started or now) < ns.COACH_FIRST then return false end
    if sess.last and now - sess.last < ns.COACH_GAP then return false end
    return true
end
-- A tip is being shown: noted at once, so it is never shown twice.
function ns.CoachNoteShown(st, sess, tip, now)
    if type(st) ~= "table" or type(tip) ~= "table" then return end
    st.shown[tip.key] = true
    if type(sess) == "table" then sess.count = (sess.count or 0) + 1; sess.last = now end
end
-- The switch as it is now: switched on by hand (an existing player, or after "No more tips"), the coach
-- starts its five sessions from here; switched off, it rests.
function ns.CoachSwitch(st, on, now)
    if type(st) ~= "table" then return end
    on = on and true or false
    if on and not st.wasOn then
        st.done = nil
        local born = tonumber(st.born) or 0
        if born <= 0 or (tonumber(now) and now - born > ns.COACH_DAYS * 86400) or (tonumber(st.sessions) or 0) > ns.COACH_SESSIONS then
            st.born, st.sessions = tonumber(now) or 0, 1
        end
    end
    st.wasOn = on
end
-- "No more tips": the switch off, for good.
function ns.CoachStop(db, st)
    if type(db) == "table" then db.coach = false end
    if type(st) == "table" then st.done = true end
end

-- The card ---------------------------------------------------------------------------------------
local card, sess, current
local function Fight()
    local R = ns.nextRuntime
    if R and R.inCombat then return R.inCombat() end
    if type(InCombatLockdown) ~= "function" then return false end
    local ok, v = pcall(InCombatLockdown)
    return not ok or Secret(v) or v ~= false
end
local function State() return ns.root and ns.root.firstWeekCoach end
local function Hide()
    if card then card:Hide() end                                     -- (our own plain frame: fine in a fight too)
    current = nil
end
local function Card()
    if card then return card end
    local W, H = 340, 92
    card = CreateFrame("Frame", "FantasyGlassUICoachTip", UIParent, ns.template)
    card:SetSize(W, H)
    card:SetPoint("TOP", UIParent, "TOP", 0, -350)                   -- (under the notifications' place)
    card:SetFrameStrata("DIALOG")
    card:SetClampedToScreen(true)
    if card.SetBackdrop then
        card:SetBackdrop(ns.BACKDROP)
        ns:Paint(card, "SetBackdropColor", "window", 0.94)
        ns:Paint(card, "SetBackdropBorderColor", "@border", 1)
    end
    if ns.Dress then pcall(ns.Dress, ns, card, true) end
    card.plate = card:CreateTexture(nil, "ARTWORK")
    card.plate:SetSize(26, 26)
    card.plate:SetPoint("TOPLEFT", 10, -10)
    card.plate:SetTexture(ns.FLAT)
    ns:Paint(card.plate, "SetVertexColor", "@accent", 0.85)
    card.badge = ns:NewText(card, 15, "CENTER", true)
    card.badge:SetPoint("CENTER", card.plate, "CENTER", 0, 0)
    card.badge:SetTextColor(0.05, 0.05, 0.06)
    card.badge:SetText("?")
    card.title = ns:NewText(card, 12, "LEFT", true)
    card.title:SetPoint("TOPLEFT", 44, -10)
    card.title:SetPoint("RIGHT", -10, 0)
    ns:Paint(card.title, "SetTextColor", "@accent")
    card.text = ns:NewText(card, 11, "LEFT")
    card.text:SetPoint("TOPLEFT", 44, -27)
    card.text:SetPoint("RIGHT", -10, 0)
    if card.text.SetWordWrap then card.text:SetWordWrap(true) end
    ns:Paint(card.text, "SetTextColor", "text")
    card.stop = ns:CreateButton(card, "No more tips", 110, 20, function()
        ns.CoachStop(ns.db, State())
        Hide()
        ns:Print("No more tips. \"First-week tips\" in the settings turns them on again.")
    end)
    card.stop:SetPoint("BOTTOMRIGHT", -8, 8)
    card.ok = ns:CreateButton(card, "Got it", 70, 20, Hide)
    card.ok:SetPoint("RIGHT", card.stop, "LEFT", -6, 0)
    card.show = ns:CreateButton(card, "Show me", 80, 20, function()
        local tip = current
        Hide()
        local run = SlashCmdList and SlashCmdList.FANTASYGLASSUI
        if tip and tip.cmd and type(run) == "function" and not Fight() then pcall(run, tip.cmd) end
    end)
    card.show:SetPoint("RIGHT", card.ok, "LEFT", -6, 0)
    card:EnableMouse(true)
    card:SetScript("OnUpdate", function(self)
        local left = (self.holdUntil or 0) - GetTime()
        if left <= 0 then self:Hide(); current = nil; return end
        self:SetAlpha((ns:Motion() and left < 0.5) and math.max(0, left / 0.5) or 1)
    end)
    card:Hide()
    return card
end
-- (15.5, idea 15) The card at a larger text size: wider (to 160%), its buttons as tall and wide as their words, and
-- tall enough for the tip's lines (their height as the game measures them; a guess when it can't be read).
-- -> width, height, button height, { show, ok, stop } button widths. At 100% it is the card as it always was.
function ns.CoachCardDims(scale, textH)
    scale = math.max(1, tonumber(scale) or 1)
    local function Z(v) return math.floor(v * scale + 0.5) end
    local bh = Z(20)
    local h = tonumber(textH)
    if not h or Secret(h) or h ~= h or h < 0 or h > 2000 then h = 26 * scale end
    return math.floor(340 * math.min(scale, 1.6) + 0.5), math.floor(math.max(92, 27 + h + bh + 16) + 0.5), bh,
        { show = Z(80), ok = Z(70), stop = Z(110) }
end
function ns.CoachCardSize(c)
    local W, _, bh, bw = ns.CoachCardDims(ns.fontScale)
    c:SetWidth(W)
    local ok, h = pcall(c.text.GetStringHeight, c.text)
    local _, H = ns.CoachCardDims(ns.fontScale, ok and h or nil)
    c:SetHeight(H)
    c.show:SetSize(bw.show, bh); c.ok:SetSize(bw.ok, bh); c.stop:SetSize(bw.stop, bh)
end
function ns.CoachShow(tip)
    if type(tip) ~= "table" or Fight() then return false end
    local c = Card()
    current = tip
    c.title:SetText(ns:Tr(tip.title))
    c.text:SetText(ns:Tr(tip.text))
    if tip.cmd then c.show:Show() else c.show:Hide() end
    if ns.CoachCardSize then pcall(ns.CoachCardSize, c) end         -- (15.5) larger text: the card grows with its words
    c.holdUntil = GetTime() + ((ns.db and ns.db.calmMode) and ns.COACH_HOLD * 2 or ns.COACH_HOLD)
    c:SetAlpha(1)
    c:Show()
    if ns.ScreenReaderSpeak then ns.ScreenReaderSpeak(ns:Tr(tip.title) .. ". " .. ns:Tr(tip.text)) end
    return true
end

-- Noticing what has been used: a window of ours seen open, or one of our commands called.
local hookedFn = {}
local function Watch(st)
    for _, tip in ipairs(ns.COACH_TIPS) do
        if not st.used[tip.key] then
            for _, name in ipairs(tip.frames or {}) do
                local f = _G[name]
                if not Secret(f) and type(f) == "table" and f.IsShown then
                    local ok, shown = pcall(f.IsShown, f)
                    if ok and not Secret(shown) and shown == true then st.used[tip.key] = true end
                end
            end
            local fn = tip.hook
            if fn and not hookedFn[fn] and type(ns[fn]) == "function" and hooksecurefunc then
                hookedFn[fn] = pcall(hooksecurefunc, ns, fn, function()
                    local s = State()
                    if type(s) == "table" and type(s.used) == "table" then s.used[tip.key] = true end
                end)
            end
        end
    end
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("PLAYER_REGEN_DISABLED")
ev:SetScript("OnEvent", ns:Guard("First-week tips", function(_, event, initial)
    if event == "PLAYER_REGEN_DISABLED" then                           -- (a fight: the card goes at once)
        if card and card:IsShown() then card:Hide(); current = nil end
        return
    end
    if sess or not (ns.db and ns.root) then return end
    local now = time and time() or 0
    local st, new = ns.CoachStart(ns.root, ns.freshInstall, ns.settingsReset, now)
    if not st then return end
    if new then ns.db.coach = true end
    if not Secret(initial) and initial == true then st.sessions = (tonumber(st.sessions) or 0) + 1 end     -- (a /reload is the same session)
    sess = { started = GetTime(), count = 0 }
    ns:Every(5, "First-week tips", function()
        local s = State()
        ns.CoachSwitch(s, ns.db and ns.db.coach, time and time() or 0)
        if not ns.CoachActive(s, ns.db and ns.db.coach, time and time() or 0) then return end
        if Fight() then return end
        Watch(s)
        if current or not ns.CoachReady(sess, GetTime(), false) then return end
        local tip = ns.CoachPick(s, ns.COACH_TIPS, ns.db)
        if not tip then s.done = true; return end
        ns.CoachNoteShown(s, sess, tip, GetTime())
        ns.CoachShow(tip)
    end)
end))
