local _, ns = ...

-- (14.0, bubble ideas 131-138, 142, 150) Speech notes: small bubbles the add-on makes itself, in the
-- theme's look (the pane, rim, corners, material and tail of ChatBubbles.lua), stacked at one spot you
-- can move. One switch, ns.db.speechNotes (off unless switched on), read each time: no reload.
--
--   who said it     a /roll nearby, a loot roll won, an achievement in your group or guild, a party
--                   member's new level, and at the mailbox how many letters are new
--   the guide mark  the quest guide's lines, the planner's reminders and the riding gold line, as notes
--                   that come from a small mark under the stack. What they say is not changed.
--
-- At most three show at once (Calm mode: one, held longer, a click puts it away). They are away in Quiet
-- mode and in screenshot mode, Streamer mode takes the names out, and in a fight they never show over
-- the middle of the screen. The game's own sentences are read through its own format strings, so every
-- language works. Nothing is sent and nobody is asked anything.
--
-- The notifications of Toasts.lua keep their own stack: those rows are one fixed size at the top of the
-- screen and belong to a module that can be off, so the notes have their own short queue with the same
-- rules (hold, fade, Calm mode).
local type, ipairs, pairs, tostring, tonumber, format, pcall = type, ipairs, pairs, tostring, tonumber, format, pcall

local W, PAD, GAP, MAX, FOOT = 236, 11, 13, 3, 24
local HOLD, FADE_IN, FADE_OUT = 5, 0.2, 0.5
local QUEUE_MAX = 8
local STALE_PEOPLE, STALE_GUIDE = 30, 120                -- seconds a waiting note is still worth showing

local function On() return type(ns.db) == "table" and ns.db.speechNotes == true end
ns.SpeechNotesOn = On
-- (14.0, bubble ideas 8, 30 and 36) notes with a switch of their own (BubbleNotesExtra.lua): they show with that
-- switch on even while speechNotes is off.
local OWN_SWITCHES = { "bubbleGroupNotes", "bubbleWhisperPeek", "bubbleMyEmotes" }
local function Live()
    if On() then return true end
    if type(ns.db) ~= "table" then return false end
    for _, k in ipairs(OWN_SWITCHES) do if ns.db[k] == true then return true end end
    return false
end
ns.SpeechNotesLive = Live
local function Allowed(note)
    if type(note) ~= "table" or ns:IsSecret(note) then return false end
    if ns:IsSecret(note.kind) or ns:IsSecret(note.switch) then return false end
    if type(note.text) ~= "string" or ns:IsSecret(note.text) then return false end
    if note.kind == "whisper" or note.switch == "bubbleWhisperPeek" then
        if not ns.Streaming or ns.Streaming() or type(ns.db) ~= "table" or ns.db.bubbleWhisperPeek ~= true or ns.db.chatBubbles == false then return false end
    end
    if note.switch ~= nil then
        if type(ns.db) ~= "table" or ns.db.chatBubbles == false then return false end
        for _, k in ipairs(OWN_SWITCHES) do if note.switch == k then return ns.db[k] == true end end
        return false
    end
    return On()
end
-- (142) away altogether: Quiet mode and screenshot mode
local function Away() return ns.quietOn == true or ns.showcasing == true end
ns.SpeechNotesAway = Away
local function Calm() return type(ns.db) == "table" and ns.db.calmMode and true or false end
local function Hold() return Calm() and 15 or HOLD end
local function Room() return Calm() and 1 or MAX end
local function Now()
    if type(GetTime) ~= "function" then return 0 end
    local ok, t = pcall(GetTime)
    return (ok and type(t) == "number" and not ns:IsSecret(t)) and t or 0
end
function ns.SpeechShortName(name) return (name:gsub("%-.*$", "")) end
local Short = ns.SpeechShortName

------------------------------------------------------------------------------------------
-- The game's sentences ("%s rolls %d (%d-%d)", "%1$s won: %2$s") as patterns, in any language.
------------------------------------------------------------------------------------------
-- A format string as a pattern, and which value each capture is (some languages number them: "%2$s").
function ns.SpeechNotePattern(template)
    if type(template) ~= "string" or ns:IsSecret(template) or template == "" then return nil end
    local out, order, i, plain = { "^" }, {}, 1, 0
    while i <= #template do
        local c = template:sub(i, i)
        if c == "%" then
            local pos, kind, stop = template:match("^%%(%d+)%$([sd])()", i)
            if not pos then kind, stop = template:match("^%%([sd])()", i) end
            if kind then
                plain = plain + 1
                order[#order + 1] = tonumber(pos) or plain
                out[#out + 1] = kind == "d" and "(%d+)" or "(.+)"
                i = stop
            else                                             -- ("%%", or a stray percent sign)
                out[#out + 1] = "%%"
                i = i + ((template:sub(i + 1, i + 1) == "%") and 2 or 1)
            end
        else
            out[#out + 1] = (c:gsub("[%^%$%(%)%.%[%]%*%+%-%?]", "%%%0"))
            i = i + 1
        end
    end
    if #order == 0 then return nil end
    out[#out + 1] = "$"
    return table.concat(out), order
end
-- The values of a line that fits: { [1] = first value, ... } in the sentence's own numbering, or nil.
function ns.SpeechNoteMatch(message, pattern, order)
    if type(message) ~= "string" or ns:IsSecret(message) or type(pattern) ~= "string" or ns:IsSecret(pattern) or type(order) ~= "table" then return nil end
    local caps = { message:match(pattern) }
    if #caps == 0 then return nil end
    local args = {}
    for k, v in ipairs(caps) do args[order[k] or k] = v end
    return args
end
local formats
local function Formats()
    if formats then return formats end
    formats = {}
    for key, name in pairs({ roll = "RANDOM_ROLL_RESULT", youWon = "LOOT_ROLL_YOU_WON", won = "LOOT_ROLL_WON" }) do
        local pattern, order = ns.SpeechNotePattern(_G[name])
        if pattern then formats[key] = { pattern, order } end
    end
    return formats
end
function ns.SpeechNoteForget() formats = nil end             -- (the tests: the sentences are read again)

-- What a chat line is worth, as a note: { kind, name, text } or nil. `inGroup`: the speaker is in your group.
function ns.SpeechNoteParse(event, a, b, inGroup)
    if type(a) ~= "string" or ns:IsSecret(a) then return nil end
    local f = Formats()
    if event == "CHAT_MSG_SYSTEM" then                       -- (131) a /roll
        local r = f.roll and ns.SpeechNoteMatch(a, f.roll[1], f.roll[2])
        if not (r and type(r[1]) == "string" and tonumber(r[2])) then return nil end
        return { kind = "roll", name = Short(r[1]), text = format(ns:Tr("Rolled %s (%s-%s)"), tostring(r[2]), tostring(r[3] or "?"), tostring(r[4] or "?")) }
    elseif event == "CHAT_MSG_LOOT" then                     -- (132) a loot roll won ("You won" is tried first)
        local mine = f.youWon and ns.SpeechNoteMatch(a, f.youWon[1], f.youWon[2])
        if mine and type(mine[1]) == "string" then return { kind = "loot", you = true, text = format(ns:Tr("Won %s"), mine[1]) } end
        local r = f.won and ns.SpeechNoteMatch(a, f.won[1], f.won[2])
        if not (r and type(r[1]) == "string" and type(r[2]) == "string") then return nil end
        return { kind = "loot", name = Short(r[1]), text = format(ns:Tr("Won %s"), r[2]) }
    elseif event == "CHAT_MSG_ACHIEVEMENT" or event == "CHAT_MSG_GUILD_ACHIEVEMENT" then   -- (133) group or guild only
        if type(b) ~= "string" or ns:IsSecret(b) or b == "" then return nil end
        if event == "CHAT_MSG_ACHIEVEMENT" and not inGroup then return nil end
        local link = a:match("(|c%x+|Hachievement:.-|h.-|h|r)") or a:match("(|Hachievement:.-|h.-|h)")
        if not link then return nil end
        return { kind = "achievement", name = Short(b), text = format(ns:Tr("Earned %s"), link), sparkle = true, over = Short(b) }   -- (14.0, idea 31)
    end
    return nil
end

-- (134) a party member's level: true when it went up since we last saw it (the first sight only remembers it)
local levels = {}
function ns.SpeechNoteLevel(name, level)
    if type(name) ~= "string" or ns:IsSecret(name) or type(level) ~= "number" or ns:IsSecret(level) or level <= 0 then return false end
    local old = levels[name]
    levels[name] = level
    return type(old) == "number" and level > old
end

-- (135) the mailbox: how many letters are unread and who sent them, from the inbox list alone (no letter is opened)
function ns.SpeechNoteMail()
    if type(GetInboxNumItems) ~= "function" or type(GetInboxHeaderInfo) ~= "function" then return nil end
    local ok, count = pcall(GetInboxNumItems)
    if not ok or type(count) ~= "number" or ns:IsSecret(count) then return nil end
    local unread, senders, seen = 0, {}, {}
    for i = 1, math.min(count, 100) do
        local okH, _, _, sender, _, _, _, _, _, wasRead = pcall(GetInboxHeaderInfo, i)
        if okH and not ns:IsSecret(wasRead) and not ns.Yes(wasRead) then
            unread = unread + 1
            if type(sender) == "string" and not ns:IsSecret(sender) and sender ~= "" and not seen[sender] and #senders < 3 then
                seen[sender] = true
                senders[#senders + 1] = sender
            end
        end
    end
    return unread, senders, count
end
function ns.SpeechNoteMailNote(unread, senders)
    if type(unread) ~= "number" or ns:IsSecret(unread) or unread < 1 then return nil end
    local note = { kind = "mail", text = unread == 1 and ns:Tr("1 new letter") or format(ns:Tr("%d new letters"), unread) }
    if type(senders) == "table" and #senders > 0 then
        note.more = format(ns:Tr("From %s"), table.concat(senders, ", "))     -- (left out in Streamer mode)
        note.names = senders
    end
    return note
end

------------------------------------------------------------------------------------------
-- What a note shows
------------------------------------------------------------------------------------------
local KIND_LABEL = { roll = "Roll", loot = "Loot", achievement = "Achievement", level = "Level up", mail = "Mail",
                     guide = "Guide", planner = "Planner", gold = "Gold", pet = "Pet",
                     party = "Party", guild = "Guild", emote = "Emote", whisper = "Whisper" }      -- (14.0, bubble ideas 8, 30, 36)
-- The small tab above a note: who said it; in Streamer mode, and for the guide mark's notes, what it is.
function ns.SpeechNoteTab(note)
    if type(note) ~= "table" or ns:IsSecret(note) then return "" end
    local streaming = ns.Streaming and ns.Streaming() or false
    if not note.guide and not streaming and type(note.name) == "string" and not ns:IsSecret(note.name) and note.name ~= "" then return note.name end
    return ns:Tr(KIND_LABEL[note.kind] or "Guide")
end
-- Names taken out of a line (Streamer mode): each one becomes "...".
function ns.SpeechNoteSafe(text, names)
    if type(text) ~= "string" or ns:IsSecret(text) then return "" end
    for _, name in ipairs(type(names) == "table" and names or {}) do
        if type(name) == "string" and not ns:IsSecret(name) and #name >= 2 then
            text = text:gsub((name:gsub("%p", "%%%0")), "...")
        end
    end
    return text
end
local function UnitNameOf(unit)
    if type(UnitName) ~= "function" then return nil end
    local ok, name = pcall(UnitName, unit)
    return (ok and type(name) == "string" and not ns:IsSecret(name) and name ~= "") and name or nil
end
-- One roster snapshot for both speech-note producers. Invalidate on roster/world/combat changes.
-- Never reuse a previously readable identity while combat may restrict it.
local roster, rosterAt
function ns.SpeechRosterInvalidate() roster, rosterAt = nil, nil end
local function Roster()
    local now = Now()
    local fight = ns.Yes(InCombatLockdown())
    if not fight and roster and now >= rosterAt and now - rosterAt < 5 then return roster end
    local result = { names = {}, members = {}, player = UnitNameOf("player") }
    local seen = {}
    local function Add(name, member)
        if not name then return end
        if not seen[name] then seen[name] = true; result.names[#result.names + 1] = name end
        if member then result.members[Short(name)] = true end
    end
    Add(result.player, false)
    for i = 1, 4 do Add(UnitNameOf("party" .. i), true) end
    for i = 1, 40 do Add(UnitNameOf("raid" .. i), true) end
    if not fight then roster, rosterAt = result, now end
    return result
end
function ns.SpeechRosterContains(name)
    if type(name) ~= "string" or ns:IsSecret(name) or name == "" then return false end
    local r = Roster()
    return r ~= nil and r.members[Short(name)] == true
end
local function GroupNames()
    local r = Roster()
    return r and r.names or {}
end
local InGroup = ns.SpeechRosterContains
-- The words of a note as drawn now.
function ns.SpeechNoteText(note, names)
    if type(note) ~= "table" or ns:IsSecret(note) then return "" end
    if type(note.text) ~= "string" or ns:IsSecret(note.text) then return "" end
    local text = note.text
    if (note.kind == "whisper" or note.switch == "bubbleWhisperPeek") and (not ns.Streaming or ns.Streaming()) then return "" end
    if not (ns.Streaming and ns.Streaming()) then
        if type(note.more) == "string" and not ns:IsSecret(note.more) then text = text .. "\n" .. note.more end
        return text
    end
    local all = {}
    for _, n in ipairs(type(names) == "table" and names or {}) do all[#all + 1] = n end
    for _, n in ipairs(type(note.names) == "table" and note.names or {}) do all[#all + 1] = n end
    if type(note.name) == "string" then all[#all + 1] = note.name end
    return ns.SpeechNoteSafe(text, all)
end

-- Is this box (left, bottom, width, height) over the middle of a screen of that size? The middle is the
-- two fifths around the centre, each way.
function ns.SpeechNoteInMiddle(left, bottom, w, h, screenW, screenH)
    local all = { left, bottom, w, h, screenW, screenH }
    for i = 1, 6 do if type(all[i]) ~= "number" then return false end end      -- (not ipairs: it stops at the first nil)
    if screenW <= 0 or screenH <= 0 then return false end
    local l, r, b, t = screenW * 0.3, screenW * 0.7, screenH * 0.3, screenH * 0.7
    return left < r and left + w > l and bottom < t and bottom + h > b
end
-- The order on screen, from the mark upward: the guide mark's notes first, each group oldest first.
function ns.SpeechNoteOrder(list)
    local out = {}
    for _, n in ipairs(list or {}) do out[#out + 1] = n end
    table.sort(out, function(a, b)
        if (a.guide and 1 or 0) ~= (b.guide and 1 or 0) then return a.guide and true or false end
        if a.started ~= b.started then return (a.started or 0) < (b.started or 0) end
        return (a.seq or 0) < (b.seq or 0)
    end)
    return out
end

------------------------------------------------------------------------------------------
-- The queue and what shows (data only; Draw puts it on screen)
------------------------------------------------------------------------------------------
local queue, shown, seq = {}, {}, 0
local anchor, mark
local Wake, cancelTick
local function Sleep()
    if cancelTick then cancelTick(); cancelTick = nil end
    if mark then mark:Hide() end
end
function ns.SpeechNoteQueue() return queue end
function ns.SpeechNoteShown() return shown end
local function Release(note)
    local row = note.row
    note.row = nil
    if type(row) == "table" then
        row.note = nil
        pcall(row.Hide, row)
        if row.text then pcall(row.text.SetText, row.text, "") end
        if row.name then pcall(row.name.SetText, row.name, "") end
    end
end
function ns.SpeechNoteClear()
    for i = #shown, 1, -1 do Release(shown[i]); shown[i] = nil end
    for i = #queue, 1, -1 do queue[i] = nil end
    Sleep()
end
-- Remove ineligible notes even if the stack is blocked or full. Privacy changes also clear
-- existing rendered non-whisper notes, whose text may have been formatted before the switch.
local lastStreaming
function ns.SpeechNoteRevalidate()
    local streaming = ns.Streaming and ns.Streaming() or false
    local changed = streaming ~= lastStreaming
    lastStreaming = streaming
    if not Live() or Away() then ns.SpeechNoteClear(); return end
    for i = #queue, 1, -1 do
        if not Allowed(queue[i]) then table.remove(queue, i) end
    end
    for i = #shown, 1, -1 do
        if not Allowed(shown[i]) or (changed and streaming) then
            Release(shown[i]); table.remove(shown, i)
        end
    end
    if #queue == 0 and #shown == 0 then Sleep() end
end
-- A new note. False when the switch is off or the notes are away (the caller then says it its usual way).
function ns.SpeechNotePush(note)
    if type(note) ~= "table" or ns:IsSecret(note) or type(note.text) ~= "string" or ns:IsSecret(note.text) or note.text == "" then return false end
    if not Allowed(note) or Away() then return false end
    ns.SpeechNoteRevalidate()
    seq = seq + 1
    note.at, note.seq = Now(), seq
    queue[#queue + 1] = note
    while #queue > QUEUE_MAX do table.remove(queue, 1) end   -- (a flood keeps only the latest)
    if Wake then Wake() end
    return true
end
-- One step: the ones whose time is over go, and waiting ones come while there is room. `blocked`: in a
-- fight over the middle of the screen, where nothing new comes. Returns how many show.
function ns.SpeechNoteStep(now, blocked)
    ns.SpeechNoteRevalidate()
    if not Live() or Away() then return 0 end
    local life = FADE_IN + Hold() + FADE_OUT
    for i = #queue, 1, -1 do
        local n = queue[i]
        if now - (n.at or now) > (n.guide and STALE_GUIDE or STALE_PEOPLE) then table.remove(queue, i) end
    end
    for i = #shown, 1, -1 do
        if now - (shown[i].started or 0) >= life then Release(shown[i]); table.remove(shown, i) end
    end
    while not blocked and #queue > 0 and #shown < Room() do
        local n = table.remove(queue, 1)
        if now - (n.at or now) <= (n.guide and STALE_GUIDE or STALE_PEOPLE) then
            n.started = now
            shown[#shown + 1] = n
        end
    end
    return #shown
end

------------------------------------------------------------------------------------------
-- Drawing: the theme's bubble, built once per row and family (Glass, Fantasy, Celestial)
------------------------------------------------------------------------------------------
local rows = {}
local skins = setmetatable({}, { __mode = "k" })

local function LevelOf(frame)
    local ok, level = pcall(frame.GetFrameLevel, frame)
    return (ok and type(level) == "number") and level or 1
end
local function BuildSkin(row, style)
    local s = CreateFrame("Frame", nil, row)
    s:SetAllPoints(row)
    s:SetFrameLevel(LevelOf(row) + 1)
    local glass, celestial = style == "GLASS", style == "CELESTIAL"
    local round = glass and ns:CanRound() and true or false
    local alpha = glass and 0.92 or 0.97
    local retint = {}
    local function tex(sub, layer) return s:CreateTexture(nil, layer or "BACKGROUND", nil, sub) end
    local function flat(sub, layer)
        local t = tex(sub, layer)
        t:SetTexture(ns.FLAT)
        return t
    end
    local function Lines(target, inset, sub, role, a, keep)  -- four one-pixel lines round a region
        for _, def in ipairs({ { "TOPLEFT", "TOPRIGHT", false }, { "BOTTOMLEFT", "BOTTOMRIGHT", false },
                               { "TOPLEFT", "BOTTOMLEFT", true }, { "TOPRIGHT", "BOTTOMRIGHT", true } }) do
            local t = flat(sub)
            for k = 1, 2 do
                local point = def[k]
                t:SetPoint(point, target, point, point:find("LEFT") and inset or -inset, point:find("TOP") and -inset or inset)
            end
            if def[3] then t:SetWidth(1) else t:SetHeight(1) end
            ns:Paint(t, "SetVertexColor", role, a)
            if keep then keep[#keep + 1] = t end
        end
    end
    local function Gradient(t, r, g, b, bottomAlpha, topAlpha, fallback)
        if t.SetGradient and CreateColor then
            t:SetGradient("VERTICAL", CreateColor(r, g, b, bottomAlpha), CreateColor(r, g, b, topAlpha))
        else
            t:SetVertexColor(r, g, b, fallback)
        end
    end

    local fill = tex(-6)
    fill:SetAllPoints(s)
    if round then ns:SliceTexture(fill, "round.tga") else fill:SetTexture(ns.FLAT) end
    ns:Paint(fill, "SetVertexColor", "window", alpha)

    if glass then
        local shadow = tex(-8)
        shadow:SetPoint("TOPLEFT", fill, "TOPLEFT", -2, 0)
        shadow:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", 2, -4)
        if round then ns:SliceTexture(shadow, "round.tga") else shadow:SetTexture(ns.FLAT) end
        shadow:SetVertexColor(0, 0, 0, 0.34)
        if round then
            local rim = tex(-4)
            rim:SetAllPoints(fill)
            ns:SliceTexture(rim, "round_edge.tga")
            ns:Paint(rim, "SetVertexColor", "@border", 1)
        else
            Lines(fill, 0, -4, "@border", 1)
        end
        local bar = flat(-3)                                 -- the accent bar of a glass bubble
        bar:SetWidth(2)
        bar:SetPoint("TOPLEFT", fill, "TOPLEFT", 6, -7)
        bar:SetPoint("BOTTOMLEFT", fill, "BOTTOMLEFT", 6, 7)
        ns:Paint(bar, "SetVertexColor", "@accent", 0.95)
    elseif celestial then
        local sky = flat(-5)
        sky:SetPoint("TOPLEFT", fill, "TOPLEFT", 1, -1)
        sky:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", -1, 1)
        retint[#retint + 1] = function()
            local a, bg = ns.theme.accent, ns.theme.bg
            Gradient(sky, math.min(1, bg[1] * 1.6 + a[1] * 0.05), math.min(1, bg[2] * 1.6 + a[2] * 0.05), math.min(1, bg[3] * 1.6 + a[3] * 0.05 + 0.012), 0, 0.9, 0.3)
        end
        local horizon = tex(-4)
        horizon:SetTexture(ns.MEDIA .. "glow_up.tga")
        horizon:SetPoint("BOTTOMLEFT", fill, "BOTTOMLEFT", 1, 1)
        horizon:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", -1, 1)
        horizon:SetHeight(10)
        ns:Paint(horizon, "SetVertexColor", "@accent", 0.16)
        local stars = tex(-4)
        stars:SetTexture(ns.MEDIA .. "stars.tga")
        stars:SetPoint("TOPLEFT", fill, "TOPLEFT", 1, -1)
        stars:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", -1, 1)
        stars:SetTexCoord(0.1, 0.45, 0.2, 0.32)
        ns:Paint(stars, "SetVertexColor", "@light", 0.35)
        Lines(fill, -1, -7, "bg", 0.8)
        Lines(fill, 0, -3, "@border", 1)
        Lines(fill, 1, -3, "@accent", 0.10)
        local star = tex(4, "BORDER")
        star:SetTexture(ns.MEDIA .. "sparkle.tga")
        star:SetSize(12, 12)
        star:SetPoint("CENTER", fill, "TOP", 0, 0)
        if star.SetBlendMode then star:SetBlendMode("ADD") end
        ns:Paint(star, "SetVertexColor", "@accent", 1)
    else
        Lines(fill, -1, -7, "@rim", 0.95)                    -- the dark line just outside the rim
        local grain = tex(-5)
        grain:SetPoint("TOPLEFT", fill, "TOPLEFT", 1, -1)
        grain:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", -1, 1)
        if grain.SetHorizTile then grain:SetHorizTile(true); grain:SetVertTile(true) end
        local light = flat(-4)
        light:SetPoint("TOPLEFT", fill, "TOPLEFT", 1, -1)
        light:SetPoint("TOPRIGHT", fill, "TOPRIGHT", -1, -1)
        light:SetHeight(12)
        local shade = flat(-4)
        shade:SetPoint("TOPLEFT", fill, "TOPLEFT", 1, -1)
        shade:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", -1, 1)
        Gradient(shade, 0, 0, 0, 0.30, 0, 0.08)
        Lines(fill, 0, -3, "@border", 1)
        local corners = {}
        for point, c in pairs({ TOPLEFT = { 0, 1, 0, 1, 1, -1 }, TOPRIGHT = { 1, 0, 0, 1, -1, -1 },
                                BOTTOMLEFT = { 0, 1, 1, 0, 1, 1 }, BOTTOMRIGHT = { 1, 0, 1, 0, -1, 1 } }) do
            local t = tex(1, "BORDER")
            t:SetTexCoord(c[1], c[2], c[3], c[4])
            t:SetSize(9, 9)
            t:SetPoint(point, fill, point, c[5], c[6])
            ns:Paint(t, "SetVertexColor", "@accent", 1)
            corners[#corners + 1] = t
        end
        retint[#retint + 1] = function()                     -- the theme's own material, corner piece and light
            if ns.SetMaterial then pcall(ns.SetMaterial, grain) else grain:SetTexture(ns.MEDIA .. "panel.tga") end
            local g, lt = ns.theme.grain, ns.theme.light
            if type(g) == "table" then grain:SetVertexColor(g[1], g[2], g[3], g[4] or 0.13) end
            if type(lt) == "table" then Gradient(light, lt[1], lt[2], lt[3], 0, 0.14, 0.05) end
            local art = (ns.CornerArt and ns.CornerArt()) or (ns.MEDIA .. "corner.tga")
            for _, t in ipairs(corners) do t:SetTexture(art) end
        end
    end

    -- under Starcut, a small cut gem on each corner
    local gems = {}
    for _, point in ipairs({ "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }) do
        local g = tex(5, "BORDER")
        g:SetTexture(ns.MEDIA .. "starcut\\diamond.tga")
        g:SetSize(9, 9)
        g:SetPoint("CENTER", fill, point, 0, 0)
        ns:Paint(g, "SetVertexColor", "@accent", 1)
        gems[#gems + 1] = g
    end
    retint[#retint + 1] = function()
        local cut = ns.StarcutOn and ns.StarcutOn() and true or false
        for _, g in ipairs(gems) do g:SetShown(cut) end
    end

    -- the tail, low on the left: it points at the guide mark. A strip in the pane's color hides the rim where it joins.
    local drop = glass and 0 or -1
    local joint = flat(-2)
    joint:SetSize(12, glass and 2 or 3)
    joint:SetPoint("BOTTOMLEFT", fill, "BOTTOMLEFT", 19, drop)
    ns:Paint(joint, "SetVertexColor", "window", 1)
    local tail = tex(-2)
    tail:SetTexture(ns.MEDIA .. "tail.tga")
    tail:SetSize(14, 8)
    tail:SetPoint("TOPLEFT", fill, "BOTTOMLEFT", 18, drop)
    ns:Paint(tail, "SetVertexColor", "window", alpha)
    local tailEdge = tex(-1)
    tailEdge:SetTexture(ns.MEDIA .. "tail_edge.tga")
    tailEdge:SetAllPoints(tail)
    ns:Paint(tailEdge, "SetVertexColor", "@border", 1)
    if not glass and not celestial then                      -- Fantasy: a seal where the tail joins
        local seal = tex(6, "BORDER")
        seal:SetTexture(ns.MEDIA .. "dot.tga")
        seal:SetSize(9, 9)
        seal:SetPoint("CENTER", fill, "BOTTOMLEFT", 25, drop - 1)
        ns:Paint(seal, "SetVertexColor", "@accent", 1)
    end

    -- the tab behind the name
    local tab = tex(2)
    tab:SetPoint("TOPLEFT", row.name, "TOPLEFT", -7, 3)
    tab:SetPoint("BOTTOMRIGHT", row.name, "BOTTOMRIGHT", 7, -3)
    if round then ns:SliceTexture(tab, "round.tga") else tab:SetTexture(ns.FLAT) end
    ns:Paint(tab, "SetVertexColor", "window", alpha)
    local tabParts = { tab }                                 -- (14.0) a note with no tab (an emote) hides these
    if round then
        local tabRim = tex(3)
        tabRim:SetAllPoints(tab)
        ns:SliceTexture(tabRim, "round_edge.tga")
        ns:Paint(tabRim, "SetVertexColor", "@border", 1)
        tabParts[#tabParts + 1] = tabRim
    else
        if not glass then Lines(tab, -1, 1, "@rim", 0.95, tabParts) end
        Lines(tab, 0, 3, "@border", 1, tabParts)
    end

    local skin = { frame = s, glass = glass, tabParts = tabParts }
    function skin.Retint() for _, fn in ipairs(retint) do pcall(fn) end end
    skin.Retint()
    return skin
end
-- The row wears the look of the theme's family now.
local function Wear(row)
    local style = ns.style or "GLASS"
    local set = skins[row]
    if not set then set = {}; skins[row] = set end
    if not set[style] then set[style] = BuildSkin(row, style) end
    for key, skin in pairs(set) do skin.frame:SetShown(key == style) end
    row.skin = set[style]
end
local function Row(i)
    if rows[i] then return rows[i] end
    local r = CreateFrame("Frame", nil, anchor)
    r:SetSize(W, 34)
    r.top = CreateFrame("Frame", nil, r)                     -- (the words, above the pane's own frame)
    r.top:SetAllPoints(r)
    r.top:SetFrameLevel(LevelOf(r) + 4)
    r.text = ns:NewText(r.top, 13, "LEFT")
    r.text:SetWordWrap(true)
    if r.text.SetMaxLines then r.text:SetMaxLines(4) end
    if r.text.SetJustifyV then r.text:SetJustifyV("TOP") end
    r.text:SetPoint("TOPLEFT", r, "TOPLEFT", PAD + 4, -9)
    r.text:SetWidth(W - 2 * PAD - 4)
    ns:Paint(r.text, "SetTextColor", "text")
    r.name = ns:NewText(r.top, 11, "LEFT", true)
    r.name:SetPoint("BOTTOMLEFT", r, "TOPLEFT", 18, 4)
    r.sparkle = r.top:CreateTexture(nil, "OVERLAY")          -- (14.0, bubble idea 31) a shout-out's sparkle
    r.sparkle:SetTexture(ns.MEDIA .. "sparkle.tga")
    r.sparkle:SetSize(22, 22)
    r.sparkle:SetPoint("CENTER", r, "TOPRIGHT", -4, -2)
    if r.sparkle.SetBlendMode then r.sparkle:SetBlendMode("ADD") end
    ns:Paint(r.sparkle, "SetVertexColor", "@accent", 1)
    r.sparkle:Hide()
    r:EnableMouse(true)
    r:SetScript("OnMouseUp", function(self)                  -- (a click: it goes now)
        local n = rawget(self, "note")
        if type(n) == "table" then n.started = Now() - FADE_IN - Hold() end
    end)
    r:Hide()
    rows[i] = r
    return r
end
local function Anchor()
    if anchor then return anchor end
    anchor = CreateFrame("Frame", "FantasyGlassUISpeechNotes", UIParent)
    anchor:SetSize(W, 150)
    anchor:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", 24, 330)
    -- the guide mark: where the guide's, the planner's and the gold notes come from
    mark = CreateFrame("Frame", nil, anchor)
    mark:SetSize(16, 16)
    mark:SetPoint("CENTER", anchor, "BOTTOMLEFT", 25, 9)
    local glow = mark:CreateTexture(nil, "BACKGROUND")
    glow:SetTexture(ns.MEDIA .. "starcut\\halo.tga")
    glow:SetPoint("CENTER")
    glow:SetSize(30, 30)
    if glow.SetBlendMode then glow:SetBlendMode("ADD") end
    ns:Paint(glow, "SetVertexColor", "@accent", 0.45)
    mark.dot = mark:CreateTexture(nil, "ARTWORK")
    mark.dot:SetAllPoints(mark)
    ns:Paint(mark.dot, "SetVertexColor", "@accent", 1)
    mark.core = mark:CreateTexture(nil, "OVERLAY")
    mark.core:SetTexture(ns.MEDIA .. "dot.tga")
    mark.core:SetSize(6, 6)
    mark.core:SetPoint("CENTER")
    ns:Paint(mark.core, "SetVertexColor", "bg", 0.9)
    mark:Hide()
    if ns.RegisterMovable and type(ns.db) == "table" and type(ns.db.pos) == "table" then
        pcall(ns.RegisterMovable, ns, anchor, "speechNotes", "Speech notes")
    end
    return anchor
end
local function MarkArt()
    if not mark then return end
    local cut = ns.StarcutOn and ns.StarcutOn()
    mark.dot:SetTexture(ns.MEDIA .. (cut and "starcut\\diamond.tga" or "dot.tga"))
end
ns:OnTheme(function()
    for _, set in pairs(skins) do
        for _, skin in pairs(set) do skin.Retint() end
    end
    for _, r in pairs(rows) do if rawget(r, "note") then Wear(r) end end
    MarkArt()
end)

local function Fill(row, note)
    Wear(row)
    ns:Font(row.text, math.max(10, math.min(18, tonumber(ns.db.bubbleFont) or 13)))
    local streaming = ns.Streaming and ns.Streaming() or false
    row.text:SetText(ns.SpeechNoteText(note, streaming and GroupNames() or nil))
    local tabOn = not note.noTab                             -- (14.0, bubble ideas 8 and 36) an emote: no tab
    row.name:SetText(tabOn and ns.SpeechNoteTab(note) or "")
    for _, t in ipairs(row.skin and row.skin.tabParts or {}) do t:SetShown(tabOn) end
    if note.guide then ns:Paint(row.name, "SetTextColor", "@accent") else ns:Paint(row.name, "SetTextColor", "text") end
    ns:Paint(row.text, "SetTextColor", "text")
    if type(note.rgb) == "table" then                        -- (14.0) the channel's color: on the tab, or on an emote's words
        local target = tabOn and row.name or row.text
        ns:Unpaint(target, "SetTextColor")
        pcall(target.SetTextColor, target, note.rgb[1], note.rgb[2], note.rgb[3])
    end
    row.sparkle:SetShown(note.sparkle == true)
    local h = row.text.GetStringHeight and row.text:GetStringHeight()
    if type(h) ~= "number" or ns:IsSecret(h) or h < 10 then h = 14 end
    row.h = math.floor(h + 19.5)
    row:SetHeight(row.h)
    row.note, note.row = note, row
    row:SetAlpha(ns:Motion() and 0 or 1)
    row:Show()
end
-- In a fight, with the stack over the middle of the screen?
local function Blocked()
    if not anchor or not ns.Yes(InCombatLockdown()) then return false end
    local ok, left, bottom, sw, sh, scale = pcall(function()
        return anchor:GetLeft(), anchor:GetBottom(), UIParent:GetWidth(), UIParent:GetHeight(), anchor:GetScale()
    end)
    if not ok then return false end
    local all = { left, bottom, sw, sh }
    for i = 1, 4 do local v = all[i]; if type(v) ~= "number" or ns:IsSecret(v) then return false end end   -- (not ipairs: nil ends it)
    scale = (type(scale) == "number" and not ns:IsSecret(scale) and scale > 0) and scale or 1
    local tall = FOOT
    for _, n in ipairs(shown) do tall = tall + ((type(n.row) == "table" and tonumber(rawget(n.row, "h"))) or 40) + GAP end
    return ns.SpeechNoteInMiddle(left * scale, bottom * scale, W * scale, math.max(tall, 80) * scale, sw, sh)
end
-- (14.0, bubble ideas 8, 30, 31 and 36) A note about someone near you stands over their nameplate while it shows
-- (never one the game keeps from add-ons); otherwise it waits in the stack. Your own emote stands over your own
-- nameplate, or a little above the middle of the screen, where your character is.
local function PlateUsable(p)
    if type(p) ~= "table" or ns:IsSecret(p) or not ns:Usable(p) then return false end
    local ok, vis = pcall(p.IsVisible, p)
    return ok and ns.Yes(vis)
end
function ns.SpeechNotePlateFor(name, scan)
    local NP = C_NamePlate
    if type(name) ~= "string" or ns:IsSecret(name) or name == "" or type(NP) ~= "table" then return nil end
    if name == UnitNameOf("player") then
        if type(NP.GetNamePlateForUnit) ~= "function" then return nil end
        local ok, p = pcall(NP.GetNamePlateForUnit, "player")
        return (ok and PlateUsable(p)) and p or nil
    end
    if type(NP.GetNamePlates) ~= "function" then return nil end
    if scan and not scan.done then
        scan.done = true
        local ok, plates = pcall(NP.GetNamePlates)
        if ok and type(plates) == "table" and not ns:IsSecret(plates) then scan.plates = plates end
    end
    local ok, plates
    if scan then ok, plates = true, scan.plates else ok, plates = pcall(NP.GetNamePlates) end
    if not ok or type(plates) ~= "table" or ns:IsSecret(plates) then return nil end
    for _, p in ipairs(plates) do
        local okU, unit = pcall(function()
            local u = p.namePlateUnitToken
            if type(u) ~= "string" and type(p.UnitFrame) == "table" then u = p.UnitFrame.unit end
            return u
        end)
        if okU and type(unit) == "string" and not ns:IsSecret(unit) and UnitNameOf(unit) == name and PlateUsable(p) then return p end
    end
    return nil
end
-- Anchor only to UIParent, not to a potentially protected or recycled nameplate.
-- The readable geometry is converted into UIParent's coordinate scale; no game frame is changed.
function ns.SpeechNotePlatePosition(p, root)
    if not PlateUsable(p) or not root then return nil end
    local ok, x, y, scale, parentScale = pcall(function()
        local cx = p:GetCenter()
        return cx, p:GetTop(), p:GetEffectiveScale(), root:GetEffectiveScale()
    end)
    if not ok then return nil end
    local values = {x, y, scale, parentScale}
    for i = 1, 4 do
        local v = values[i]
        if type(v) ~= "number" or ns:IsSecret(v) or v ~= v or math.abs(v) == math.huge then return nil end
    end
    if scale <= 0 or parentScale <= 0 then return nil end
    return x * scale / parentScale, y * scale / parentScale
end
local function PlateOf(note, now, scan)                            -- (looked for again four times a second: plates are reused)
    if type(note.over) ~= "string" or ns:IsSecret(note.over) then return nil end
    if not note.plateAt or now - note.plateAt >= 0.25 or now < note.plateAt then
        note.plateAt, note.plate = now, ns.SpeechNotePlateFor(note.over, scan)
    end
    if note.plate and not PlateUsable(note.plate) then note.plate = nil end
    return note.plate
end
local function Draw(now, blocked)
    Anchor()
    local list = ns.SpeechNoteOrder(shown)
    local y, life = FOOT, FADE_IN + Hold()
    local fight = ns.Yes(InCombatLockdown())
    local first, scan = nil, {}
    for _, n in ipairs(list) do
        if not n.row then
            for i = 1, MAX do
                local r = Row(i)
                if not rawget(r, "note") then Fill(r, n); break end
            end
        end
        local r = n.row
        if r then
            r:ClearAllPoints()
            local plate = not fight and PlateOf(n, now, scan)
            local px, py
            if plate then px, py = ns.SpeechNotePlatePosition(plate, UIParent) end
            local placed = px ~= nil and pcall(r.SetPoint, r, "BOTTOM", UIParent, "BOTTOMLEFT", px, py + 10)
            if not placed and n.overMe then placed = pcall(r.SetPoint, r, "BOTTOM", UIParent, "CENTER", 0, 150) end
            if not placed then
                r:ClearAllPoints()
                r:SetPoint("BOTTOMLEFT", anchor, "BOTTOMLEFT", 0, y)
                y = y + (tonumber(rawget(r, "h")) or 34) + GAP + 12        -- (room for the next one's tab)
                first = first or n
            end
            local a = 1
            if ns:Motion() then
                local age = now - (n.started or now)
                if age < FADE_IN then a = age / FADE_IN elseif age > life then a = 1 - (age - life) / FADE_OUT end
            end
            if n.dim then a = a * 0.75 end                   -- (14.0, bubble idea 61) a whisper: dimmed
            if n.sparkle then                                -- (14.0, bubble idea 31) the sparkle glints (still with Reduce motion)
                r.sparkle:SetAlpha(ns:Motion() and (0.55 + 0.45 * math.abs(math.sin(now * 2.5))) or 1)
            end
            local hide = (fight and (placed or n.over ~= nil)) or (not placed and blocked)   -- (in a fight, nothing over the middle)
            r:SetAlpha(hide and 0 or math.max(0, math.min(1, a)))
        end
    end
    mark:SetShown(not blocked and first ~= nil and first.guide == true)
    if first and first.guide then MarkArt() end
end
local function Tick()
    -- Only registered while notes are queued or visible; no idle polling.
    if #queue == 0 and #shown == 0 then Sleep(); return end
    if not Live() or Away() or type(ns.db) ~= "table" then ns.SpeechNoteClear(); return end
    local now = Now()
    local started = ns.VisualProfileBegin and ns.VisualProfileBegin()
    local fight = ns.Yes(InCombatLockdown())
    local blocked = Blocked()
    ns.SpeechNoteStep(now, blocked or fight)
    if fight then
        -- Do not reanchor rows that may still be attached to a protected nameplate.
        for _, n in ipairs(shown) do
            if n.row and (blocked or n.over or n.overMe) then n.row:SetAlpha(0) end
        end
        if mark then mark:Hide() end
    elseif #shown > 0 then Draw(now, blocked) elseif mark then mark:Hide() end
    if #queue == 0 and #shown == 0 then Sleep() end
    if started and ns.VisualProfileEnd then ns.VisualProfileEnd("Speech notes", started) end
end
Wake = function()
    if not cancelTick then cancelTick = ns:Every(0.05, "Speech notes", Tick) end
end

-- (14.0, bubble idea 25) your pet or demon: a short line when a new one comes to your side (tamed or summoned;
-- the one you log in with only remembered), and its new level. Seen only by you, as notes.
local petGuid
function ns.SpeechNotePet(guid, name)
    if type(guid) ~= "string" or ns:IsSecret(guid) or type(name) ~= "string" or ns:IsSecret(name) or name == "" then
        if not ns:IsSecret(guid) and guid == nil then petGuid = nil end
        return nil
    end
    if guid == petGuid then return nil end
    petGuid = guid
    return { kind = "pet", name = name, text = ns:Tr("At your side.") }
end
function ns.SpeechNotePetPrime(guid) petGuid = (type(guid) == "string" and not ns:IsSecret(guid)) and guid or nil end
local function PetGuid()
    if type(UnitGUID) ~= "function" then return nil end
    local ok, g = pcall(UnitGUID, "pet")
    return ok and g or nil
end

------------------------------------------------------------------------------------------
-- What sets them off
------------------------------------------------------------------------------------------
local mailWaiting = false
local ev = CreateFrame("Frame")
for _, e in ipairs({ "CHAT_MSG_SYSTEM", "CHAT_MSG_LOOT", "CHAT_MSG_ACHIEVEMENT", "CHAT_MSG_GUILD_ACHIEVEMENT", "UNIT_LEVEL",
                     "MAIL_SHOW", "MAIL_INBOX_UPDATE", "MAIL_CLOSED", "PLAYER_LOGIN", "UNIT_PET",
                     "GROUP_ROSTER_UPDATE", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED" }) do
    pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", ns:Guard("Speech notes", function(_, event, a, b)
    if event == "GROUP_ROSTER_UPDATE" or event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
        ns.SpeechRosterInvalidate()
        return
    end
    if not On() then return end
    if event == "PLAYER_LOGIN" then                          -- (the stack is there to move from the start)
        if not ns.safeMode then Anchor() end
        ns.SpeechNotePetPrime(PetGuid())                     -- (the pet you log in with says nothing)
    elseif event == "UNIT_PET" then                          -- (14.0, bubble idea 25) a new pet or demon
        if ns:IsSecret(a) or a ~= "player" then return end
        local note = ns.SpeechNotePet(PetGuid(), UnitNameOf("pet"))
        if note then ns.SpeechNotePush(note) end
    elseif event == "UNIT_LEVEL" and not ns:IsSecret(a) and a == "pet" then         -- (14.0, bubble idea 25) your pet's new level
        local name = UnitNameOf("pet")
        local ok, level = pcall(UnitLevel, "pet")
        if not name or not ok or type(level) ~= "number" or ns:IsSecret(level) then return end
        if ns.SpeechNoteLevel("pet\1" .. name, level) then
            ns.SpeechNotePush({ kind = "pet", name = name, text = format(ns:Tr("Level %s"), tostring(level)) })
        end
    elseif event == "UNIT_LEVEL" then                        -- (134) party members only
        if type(a) ~= "string" or ns:IsSecret(a) or not a:match("^party%d$") then return end
        local name = UnitNameOf(a)
        local ok, level = pcall(UnitLevel, a)
        if not name or not ok or type(level) ~= "number" or ns:IsSecret(level) then return end
        if ns.SpeechNoteLevel(name, level) then
            ns.SpeechNotePush({ kind = "level", name = name, text = format(ns:Tr("Level %s"), tostring(level)), sparkle = true, over = name })   -- (14.0, idea 31)
        end
    elseif event == "MAIL_SHOW" then
        mailWaiting = true
    elseif event == "MAIL_CLOSED" then
        mailWaiting = false
    elseif event == "MAIL_INBOX_UPDATE" then                 -- (135) once per visit, when the list has come
        if not mailWaiting then return end
        local unread, senders, count = ns.SpeechNoteMail()
        if type(count) ~= "number" or count == 0 then return end       -- (the list is not here yet, or the box is empty)
        mailWaiting = false
        local note = ns.SpeechNoteMailNote(unread, senders)
        if note then ns.SpeechNotePush(note) end
    else
        local group = event == "CHAT_MSG_ACHIEVEMENT" and type(b) == "string" and not ns:IsSecret(b) and InGroup(b) or false
        local note = ns.SpeechNoteParse(event, a, b, group)
        if not note then return end
        if note.you then note.name = UnitNameOf("player") end
        ns.SpeechNotePush(note)
    end
end))

------------------------------------------------------------------------------------------
-- (136-138) The guide mark's notes. The quest guide's panel hands its lines over each time it is drawn
-- (Guide.lua's draw: the one place they are made), and ns:Print hands over the planner's three spoken
-- reminders (Core.lua). A line becomes a note when it is new; what it says is not touched.
--   guide     the guide's own lines (skipped, talents, reputation, moved, class quest)
--   planner   the planner's advice and the lines it adds to the panel; its break, rested and class quest reminders
--   gold      the riding line ("Riding: ... to go")
-- The gold window and the auction house panel draw their ideas inside the gold folder and hand nothing
-- to the main add-on, so those stay where they are.
------------------------------------------------------------------------------------------
local LINE_SOURCE = { skipped = "guide", talent = "guide", rep = "guide", moved = "guide", classq = "guide",
                      advice = "planner", extra = "planner", riding = "gold" }
local LINE_ORDER = { "skipped", "talent", "rep", "moved", "classq", "advice", "extra", "riding" }
local AGAIN, APART = 600, 60          -- a line counts as new again after ten minutes away; one note a minute from each source
local seenLines, seenCount, primed, lastBy = {}, 0, false, {}
-- Is this line new for that source? Numbers do not count ("12 min away" and "11 min away" are one line).
function ns.SpeechNoteFresh(source, line, now)
    if type(source) ~= "string" or ns:IsSecret(source) or type(line) ~= "string" or ns:IsSecret(line) or type(now) ~= "number" or ns:IsSecret(now) then return false end
    local key = source .. "\1" .. (line:gsub("%d+", "#"))
    local at = seenLines[key]
    if at == nil then seenCount = seenCount + 1 end
    seenLines[key] = now
    return not (at and now - at < AGAIN)
end
function ns.SpeechNoteGuideForget() seenLines, seenCount, primed, lastBy = {}, 0, false, {} end
function ns.SpeechNoteGuide(texts, now)
    if not On() then primed = false; return 0 end
    if type(texts) ~= "table" then return 0 end
    now = type(now) == "number" and now or Now()
    local first = not primed                                 -- (the first look only remembers what is there)
    primed = true
    local pushed = 0
    for _, key in ipairs(LINE_ORDER) do
        local t, source = texts[key], LINE_SOURCE[key]
        if type(t) == "string" and not ns:IsSecret(t) and t ~= "" then
            for line in t:gmatch("[^\n]+") do
                local fresh = ns.SpeechNoteFresh(source, line, now)
                if fresh and not first and not (lastBy[source] and now - lastBy[source] < APART) then
                    if ns.SpeechNotePush({ kind = source, guide = true, text = line }) then
                        lastBy[source] = now
                        pushed = pushed + 1
                    end
                end
            end
        end
    end
    if seenCount > 200 then                                  -- (old lines are forgotten)
        for k, at in pairs(seenLines) do
            if now - at >= AGAIN then seenLines[k] = nil; seenCount = seenCount - 1 end
        end
    end
    return pushed
end
-- The planner's reminders that are said in chat: with the notes on, each is a note instead. (The English line
-- is the key ns:Print was called with; tests/test_addon.py checks the planner still says each one.)
ns.SPEECH_NOTE_PRINTS = {
    ["You've been playing %s; this is a good place to stop"] = true,
    ["Log out at %s for rested experience (about %d min away)"] = true,
    ["Your level %d class quest is coming: it starts in %s."] = true,
}
function ns.SpeechNotePrint(key, text)
    if type(key) ~= "string" or not ns.SPEECH_NOTE_PRINTS[key] or type(text) ~= "string" then return false end
    return ns.SpeechNotePush({ kind = "planner", guide = true, text = text })
end

------------------------------------------------------------------------------------------
-- (150) Report a problem: the bubble settings, in one short section (in English, for the maintainer;
-- a list such as the muted players is given as a count, never by name).
------------------------------------------------------------------------------------------
function ns.SpeechNoteReportLines()
    local db, defaults = type(ns.db) == "table" and ns.db or {}, type(ns.defaults) == "table" and ns.defaults or {}
    local keys, has = {}, {}
    local function Add(k)
        if type(k) == "string" and not has[k] then has[k] = true; keys[#keys + 1] = k end
    end
    for k in pairs(defaults) do if type(k) == "string" and k:find("^bubble") then Add(k) end end
    for k in pairs(db) do if type(k) == "string" and k:find("^bubble") then Add(k) end end
    table.sort(keys)
    table.insert(keys, 1, "chatBubbles")
    keys[#keys + 1] = "speechNotes"
    local parts = {}
    for _, k in ipairs(keys) do
        local v = db[k]
        local shown
        if type(v) == "boolean" then shown = v and "on" or "off"
        elseif type(v) == "number" then shown = tostring(v)
        elseif type(v) == "table" then
            local n = 0
            for _ in pairs(v) do n = n + 1 end
            shown = tostring(n)
        else shown = "-" end
        parts[#parts + 1] = (k:gsub("^bubble", "")) .. " " .. shown
    end
    local lines, line = { "CHAT BUBBLES" }, "  "
    for i, p in ipairs(parts) do
        local piece = p .. (i < #parts and ", " or "")
        if #line + #piece > 110 then lines[#lines + 1] = line; line = "  " end
        line = line .. piece
    end
    if line ~= "  " then lines[#lines + 1] = line end
    if ns.bubblesHidden then lines[#lines + 1] = "  hidden by /fgui bubbles" end
    return lines
end
if ns.AddReportSection then ns.AddReportSection("bubbles", ns.SpeechNoteReportLines) end

-- /fgui test: a sample of each sort (not in screenshot mode, which keeps the screen clear)
ns:RegisterPreview(function(on, mode)
    if not on or mode == "showcase" or not On() then return end
    ns.SpeechNotePush({ kind = "roll", name = UnitNameOf("player") or "", text = format(ns:Tr("Rolled %s (%s-%s)"), "87", "1", "100") })
    ns.SpeechNotePush({ kind = "guide", guide = true, text = ns:Tr("Speech notes appear here.") })
end)
