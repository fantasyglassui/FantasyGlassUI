local _, ns = ...

-- Chat bubbles in the theme's own style, built from the same parts as the add-on's panels.
--
--   Glass themes     a see-through pane (rounded where the client allows) with a soft shadow, a
--                    thin rim and a bar of the accent color down its left side (no sheen: 13.0.2).
--   Fantasy themes   a solid panel with grain, a dark outer line, a rim in the theme's metal and
--                    small corner brackets in the accent color.
--   Celestial themes a small piece of night sky with a few stars, one fine line with a soft glow
--                    inside it, and a small star at the top.
--
-- (14.0) Each family has a shape of its own too (bubbleShapes): rolled scroll ends on Fantasy, small stars along
-- the edges on Celestial, frost inside the rim on Glass; a soft shadow in the theme's color; a holiday theme's
-- small mark on a corner. A boss's line stands in a barbed frame, an emote has three dots for a tail and a small
-- picture, your target's bubble a glint. The art is drawn by tools/bubble_art.py (Media/bubble).
--
-- Both have a tail that is part of the outline, and the speaker's name on a small tab above, in
-- their class color with their class's mark (an NPC's in gold).
--
-- (13.5.23) The words are the theme's own light text, easy to read on any pane; what kind of speech it
-- is (say, yell, party, raid, an NPC) is in the bubble's rim, tail and glow, in that channel's color
-- (a plain say keeps the theme's own). Under Starcut, small cut-gem marks sit on its corners and a
-- glint on the tab; on Fantasy, a seal where the tail joins. A new bubble pops in, and a yell gives a
-- small shake (bubbleMotion). Letters the game's fonts can't draw (emoji and the like) are taken out,
-- so no empty boxes show.
--
-- The game creates and recycles the bubble frames itself. We look them up a few times a second and
-- dress each one once; nothing is hooked. Inside dungeons and raids the game locks bubbles away from
-- add-ons, so there they keep Blizzard's look.
-- (14.0, bubble idea 18) the last lines said nearby, newest last, for /fgui heard (kept while you play, not saved)
ns.bubbleHistory = ns.bubbleHistory or {}
local HISTORY = 20
function ns.BubbleHeardLine(name, text, kind)
    if type(name) ~= "string" or type(text) ~= "string" or ns:IsSecret(text) or ns:IsSecret(name) then return end
    if ns:IsSecret(kind) then return end
    if ns.Streaming and ns.Streaming() and type(kind) == "string" and kind:find("WHISPER", 1, true) then return end
    local h = ns.bubbleHistory
    local okT, stamp = pcall(date, "%H:%M")
    h[#h + 1] = { name = name, text = text, kind = kind, time = okT and stamp or "" }
    while #h > HISTORY do table.remove(h, 1) end
end
-- (14.0, bubble ideas 140 and 141) the history's lines, newest last: only those with the word in the speaker's
-- name or the line (any case) when one is given; plain (no colors) for the copy window. In streamer mode the
-- speakers' names are left out.
function ns.BubbleHeardLines(word, plain)
    local out = {}
    local want = type(word) == "string" and not ns:IsSecret(word) and word ~= "" and word:lower() or nil
    local stream = ns.Streaming and ns.Streaming()
    for _, e in ipairs(ns.bubbleHistory) do
        local private = type(e.kind) == "string" and e.kind:find("WHISPER", 1, true) ~= nil
        if not (stream and private) and (not want or e.text:lower():find(want, 1, true) or (not stream and e.name:lower():find(want, 1, true))) then
            local name = stream and ns:Tr("hidden") or e.name
            local yells = (e.kind == "YELL" or e.kind == "MONSTER_YELL") and ns:Tr("yells") or nil
            if plain then
                out[#out + 1] = format("%s %s%s: %s", e.time, yells and (yells .. " ") or "", name, e.text)
            else
                out[#out + 1] = format("|cff9a9a9a%s|r %s%s: %s", e.time, yells and ("|cffff6060" .. yells .. "|r ") or "", name, e.text)
            end
        end
    end
    return out
end
-- /fgui heard: all of it. /fgui heard <word>: the lines with that word. /fgui heard copy: in a window to copy from.
function ns:ShowHeard(arg)
    local word = type(arg) == "string" and arg:gsub("^%s+", ""):gsub("%s+$", "") or ""
    if #ns.bubbleHistory == 0 then ns:Print("Nothing said nearby yet.") return end
    if word:lower() == "copy" and ns.ShowTextWindow then
        return ns:ShowTextWindow("Said nearby", table.concat(ns.BubbleHeardLines(nil, true), "\n"))
    end
    local lines = ns.BubbleHeardLines(word)
    if #lines == 0 then ns:Print("Nothing said nearby has \"%s\" in it.", word) return end
    if word ~= "" then ns:Print("Said nearby with \"%s\" (newest last):", word) else ns:Print("Said nearby (newest last):") end
    for _, line in ipairs(lines) do ns:PrintRaw(line) end
end

-- (14.0, bubble idea 143) /fgui bubbles: every bubble hidden until you type it again (not kept after you log out)
function ns:ToggleBubbles()
    ns.bubblesHidden = not ns.bubblesHidden
    if ns.BubbleWake then ns.BubbleWake() end
    ns:Print(ns.bubblesHidden and "Chat bubbles hidden until you type /fgui bubbles again." or "Chat bubbles are back.")
    return ns.bubblesHidden
end
-- (14.0, bubble idea 122) three presets that set the bubble switches in one go. Normal is the add-on's defaults.
-- The hide switches and the text size are yours and stay as they are.
local PRESET_KEYS = { "bubbleMotion", "bubbleNameGlow", "bubbleQuietRepeats", "bubbleBossBig", "bubbleCombatQuiet", "bubbleKeywords",
                      "bubbleCalls", "bubbleFriends", "bubbleLanguage", "bubbleOwnBar", "bubbleRepeatCount", "bubbleEmoteSoft", "bubbleAlpha",
                      "bubbleMood", "bubbleThreads" }
local PRESETS = {
    subtle = { label = "Subtle", bubbleMotion = false, bubbleNameGlow = true, bubbleQuietRepeats = true, bubbleBossBig = false, bubbleCombatQuiet = true,
               bubbleKeywords = false, bubbleCalls = false, bubbleFriends = false, bubbleLanguage = false, bubbleOwnBar = false,
               bubbleRepeatCount = false, bubbleEmoteSoft = true, bubbleAlpha = 70, bubbleMood = false, bubbleThreads = false },
    normal = { label = "Normal" },
    loud   = { label = "Loud", bubbleMotion = true, bubbleNameGlow = true, bubbleQuietRepeats = false, bubbleBossBig = true, bubbleCombatQuiet = false,
               bubbleKeywords = true, bubbleCalls = true, bubbleFriends = true, bubbleLanguage = true, bubbleOwnBar = true,
               bubbleRepeatCount = true, bubbleEmoteSoft = false, bubbleAlpha = 100, bubbleMood = true, bubbleThreads = true },
}
ns.BUBBLE_PRESETS = PRESETS                                  -- (14.0) the Look presets (Calm, Showcase) take their bubble values from these
function ns:BubblePreset(which)
    local p = PRESETS[type(which) == "string" and which:lower() or ""]
    if not p then return false end
    for _, k in ipairs(PRESET_KEYS) do
        local v = p[k]
        if v == nil then v = ns.defaults[k] end
        ns.db[k] = v
    end
    if ns.BubbleWake then ns.BubbleWake() end
    ns:Print("Chat bubbles: the %s preset.", ns:Tr(p.label))
    return true
end
function ns:BubblesCommand(arg)
    local word = type(arg) == "string" and arg:gsub("^%s+", ""):gsub("%s+$", ""):lower() or ""
    if word == "" then return ns:ToggleBubbles() end
    if word == "why" or word == "check" then return ns:BubblesWhy() end
    if not ns:BubblePreset(word) then ns:Print("Type /fgui bubbles to hide or show them, /fgui bubbles subtle, normal or loud for a preset, or /fgui bubbles why to see what the skin sees.") end
end
-- (14.0, bubble idea 38) quiet places: no bubbles in the zones and places on this list (an auction house, a bank).
-- /fgui bubblezone: the place you stand in, on or off the list. /fgui bubblezone <name>: that place. "list": the list.
local function PlaceName(fn)
    if type(fn) ~= "function" then return nil end
    local ok, z = pcall(fn)
    if ok and type(z) == "string" and not ns:IsSecret(z) and z ~= "" then return z end
    return nil
end
function ns.BubbleZoneQuiet()
    local list = ns:SavedList("bubbleZones")
    if #list == 0 then return false end
    local here = {}
    for _, fn in ipairs({ GetSubZoneText, GetRealZoneText, GetMinimapZoneText }) do
        local z = PlaceName(fn)
        if z then here[z:lower()] = true end
    end
    for _, z in ipairs(list) do
        if here[tostring(z):lower()] then return true end
    end
    return false
end
function ns:BubbleZoneCommand(arg)
    local word = type(arg) == "string" and arg:gsub("^%s+", ""):gsub("%s+$", "") or ""
    if word:lower() == "list" then
        word = ""
    elseif word == "" then
        word = PlaceName(GetSubZoneText) or PlaceName(GetRealZoneText) or ""
    end
    local did = ns:ListCommand("bubbleZones", word, "Quiet bubble places")
    if ns.BubbleWake then ns.BubbleWake() end
    return did
end
-- (16.0.2) What the bubble skin has seen since login, for /fgui bubbles why.
ns.bubbleStats = { polls = 0, listFailed = 0, open = 0, total = 0, lockedSeen = 0, styled = 0, errors = 0, started = false }
local function CountBubbles(locked)              -- (only when asked: the look itself asks the game once per pass)
    local CB = C_ChatBubbles
    if not (type(CB) == "table" and CB.GetAllChatBubbles) then return 0 end
    local ok, list = pcall(CB.GetAllChatBubbles, locked)
    local n = 0
    if ok and type(list) == "table" and not ns:IsSecret(list) then for _ in pairs(list) do n = n + 1 end end
    return n
end
function ns:BubblesWhy()
    local st, P = ns.bubbleStats, function(...) ns:Print(...) end
    local api = type(C_ChatBubbles) == "table" and C_ChatBubbles.GetAllChatBubbles ~= nil
    st.total = CountBubbles(true)
    local open = CountBubbles(false)
    if st.total > open then st.lockedSeen = st.lockedSeen + (st.total - open) end
    if st.total > 0 then st.seenAny = true end
    st.open = open
    local okCV, cv = pcall(GetCVarBool or function() return nil end, "chatBubbles")
    P("Chat bubbles: the skin is %s; this game %s chat bubbles to add-ons; the game's bubbles are %s.",
      (ns.db.chatBubbles and st.started) and ns:Tr("on") or ns:Tr("off"), api and ns:Tr("gives") or ns:Tr("does not give"),
      (okCV and cv == false) and ns:Tr("off") or ns:Tr("on"))
    P("Since login: %d looks, %d bubbles on screen (%d of them locked by the game), %d restyled, %d errors.",
      st.polls, st.total, math.max(0, st.total - open), st.styled, st.errors)
    if st.lastError then P("Last error: %s", st.lastError) end
    if not api then P("This game client keeps its chat bubbles to itself, so they keep the game's look.")
    elseif st.seenAny and st.styled == 0 and st.lockedSeen > 0 then P("The game locks its bubbles here, so add-ons cannot restyle them. Dungeons, raids and some places do this.")
    elseif st.polls == 0 then P("Nothing has been said near you yet: type /say hello and ask again.") end
end
ns:NewModule("chatBubbles", function()
    local CB = C_ChatBubbles
    if not (type(CB) == "table" and CB.GetAllChatBubbles) then return end
    ns.bubbleStats.started = true

    -- who said what, so a bubble can be given its speaker's name
    local recent = {}
    local recentWrites = 0
    local function Remember(text, who)
        recent[text] = who
        if not who then return end
        recentWrites = recentWrites + 1
        if recentWrites < 128 then return end
        recentWrites = 0
        local keys = {}
        for k in pairs(recent) do keys[#keys + 1] = k end
        if #keys <= 512 then return end
        table.sort(keys, function(a,b) return recent[a].at > recent[b].at end)
        for i = 513, #keys do recent[keys[i]] = nil end
    end
    local said, saidN = {}, 0                               -- (14.0) when each speaker last said each line
    local count = {}                                        -- (14.0, bubble idea 98) and how many times in a row
    local ev = CreateFrame("Frame")
    -- (14.0, bubble ideas 60 to 65, 126) emotes, and the lines that come from afar (guild, officer, instance and
    -- battleground chat, raid warnings, whispers), so a bubble showing one takes that channel's color. A far line
    -- never takes the place of one just said nearby in the same words, and is not kept for /fgui heard.
    local EVENTS = { "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID",
                     "CHAT_MSG_RAID_LEADER", "CHAT_MSG_MONSTER_SAY", "CHAT_MSG_MONSTER_YELL", "CHAT_MSG_MONSTER_PARTY",
                     "CHAT_MSG_EMOTE", "CHAT_MSG_TEXT_EMOTE", "CHAT_MSG_MONSTER_EMOTE",
                     "CHAT_MSG_GUILD", "CHAT_MSG_OFFICER", "CHAT_MSG_INSTANCE_CHAT", "CHAT_MSG_INSTANCE_CHAT_LEADER",
                     "CHAT_MSG_RAID_WARNING",
                     "CHAT_MSG_WHISPER", "CHAT_MSG_MONSTER_WHISPER" }
    local FAR = { GUILD = true, OFFICER = true, INSTANCE_CHAT = true, INSTANCE_CHAT_LEADER = true, BATTLEGROUND = true,
                  BATTLEGROUND_LEADER = true, RAID_WARNING = true, WHISPER = true, MONSTER_WHISPER = true }
    local EMOTE = { EMOTE = true, TEXT_EMOTE = true, MONSTER_EMOTE = true }
    local GROUP = { MONSTER_YELL = true, PARTY = true, PARTY_LEADER = true, RAID = true, RAID_LEADER = true, MONSTER_PARTY = true,
                    INSTANCE_CHAT = true, INSTANCE_CHAT_LEADER = true, BATTLEGROUND = true, BATTLEGROUND_LEADER = true, RAID_WARNING = true }
    function ns.BubbleKindFar(kind) return FAR[kind] == true end
    function ns.BubbleIsEmote(kind) return EMOTE[kind] == true end
    function ns.BubbleIsWhisper(kind) return kind == "WHISPER" or kind == "MONSTER_WHISPER" end
    for _, e in ipairs(EVENTS) do pcall(ev.RegisterEvent, ev, e) end
    -- (14.0, bubble idea 72) on your ignore list (the game's own): by who they are, else by name
    local function Ignored(guid, name)
        local F = C_FriendList
        if type(F) ~= "table" then return false end
        if type(guid) == "string" and not ns:IsSecret(guid) and F.IsIgnoredByGuid then
            local ok, yes = pcall(F.IsIgnoredByGuid, guid)
            if ok and ns.Yes(yes) then return true end
        end
        if type(name) == "string" and not ns:IsSecret(name) and F.IsIgnored then
            local ok, yes = pcall(F.IsIgnored, name)
            if ok and ns.Yes(yes) then return true end
        end
        return false
    end
    ns.BubbleIgnored = Ignored
    -- May a line just heard take this text's place? A far line never replaces a nearby one under 20 seconds old.
    local function MayNote(old, kind, now)
        return not (FAR[kind] and type(old) == "table" and not FAR[old.kind] and now - (old.at or 0) < 20)
    end
    ns.BubbleMayNote = MayNote
    -- (14.0, bubble idea 13) the languages you speak, so a line in one you don't (the other faction's) is named
    local known, knownCount
    local function Knows(lang)
        local okN, n = pcall(GetNumLanguages)
        n = okN and not ns:IsSecret(n) and tonumber(n) or 0
        if not known or n ~= knownCount then                    -- (15.7: read again when the number of languages changes)
            known, knownCount = {}, n
            for i = 1, n do
                local okL, name = pcall(GetLanguageByIndex, i)
                if okL and type(name) == "string" then known[name] = true end
            end
        end
        return known[lang] == true
    end
    ns.BubbleKnowsLanguage = Knows
    -- (14.0, bubble idea 14) players whose bubbles you muted (/fgui bubblemute Name); their chat lines stay
    function ns.BubbleMuted(name)
        if type(name) ~= "string" or ns:IsSecret(name) or name == "" then return false end
        local short = name:gsub("%-.*$", ""):lower()
        for _, m in ipairs(ns:SavedList("bubbleMute")) do
            if tostring(m):gsub("%-.*$", ""):lower() == short then return true end
        end
        return false
    end
    ev:SetScript("OnEvent", ns:Guard("Chat bubbles", function(_, event, text, sender, lang, _, _, _, _, _, _, _, _, guid)
        if type(text) ~= "string" or ns:IsSecret(text) or type(sender) ~= "string" or ns:IsSecret(sender) then return end
        local class
        if type(guid) == "string" and GetPlayerInfoByGUID then
            local ok, _, token = pcall(GetPlayerInfoByGUID, guid)
            if ok and type(token) == "string" then class = token end
        end
        local kind = type(event) == "string" and event:gsub("^CHAT_MSG_", "") or nil
        local now = GetTime()
        local key = sender .. "\1" .. text                   -- (14.0) the same line from the same speaker again soon:
        local again = said[key] and (now - said[key] < 60) or false   -- a repeat within a minute, shown quietly
        said[key] = now
        count[key] = again and (count[key] or 1) + 1 or 1       -- (14.0, bubble idea 98) the second time, the third...
        saidN = saidN + 1
        if saidN > 200 then
            local kept = {}
            for k, at in pairs(said) do
                if now - at > 60 then said[k], count[k] = nil, nil
                else kept[#kept + 1] = k end
            end
            if #kept > 512 then
                table.sort(kept, function(a,b) return said[a] > said[b] end)
                for i = 513, #kept do said[kept[i]], count[kept[i]] = nil, nil end
            end
            saidN = 0
        end
        local friend                                          -- (14.0, bubble idea 3) a friend or a guildmate
        if type(guid) == "string" and not ns:IsSecret(guid) then
            local okF, f = pcall(function() return C_FriendList and C_FriendList.IsFriend and C_FriendList.IsFriend(guid) end)
            local okG, g = pcall(function() return IsGuildMember and IsGuildMember(guid) end)
            friend = (okF and ns.Yes(f)) and "friend" or (okG and ns.Yes(g)) and "guild" or nil
        end
        local foreign = type(lang) == "string" and not ns:IsSecret(lang) and lang ~= "" and not (kind and kind:find("^MONSTER")) and not Knows(lang) and lang or nil
        if not MayNote(recent[text], kind, now) then return end
        local ignored = not (kind and kind:find("^MONSTER")) and Ignored(guid, sender)
        Remember(text, { name = (sender:gsub("%-.*$", "")), class = class, at = now, kind = kind, again = again, friend = friend, foreign = foreign,
                         count = count[key], ignored = ignored, emote = ns.BubbleEmoteIcon and ns.BubbleEmoteIcon(text, kind) or nil })
        if not FAR[kind] and not ignored then ns.BubbleHeardLine(sender:gsub("%-.*$", ""), text, kind) end
        if (kind == "PARTY" or kind == "PARTY_LEADER") and ns.db.bubbleParty == true and not ignored and not ns.BubbleMuted(sender)
           and ns.BubblePartyLine and ns.BubblePartyIndex then                  -- (14.0, bubble idea 43)
            local i = ns.BubblePartyIndex(sender)
            if i then ns.BubblePartyLine(i, text) end
        end
    end))
    -- Bubbles only appear when someone speaks, so the look below runs for a while after a line is
    -- heard and sleeps the rest of the time. (Any chat line wakes it, even one the add-on can't read.)
    local awakeUntil = 0
    local wake = CreateFrame("Frame")
    for _, e in ipairs(EVENTS) do pcall(wake.RegisterEvent, wake, e) end
    function ns.BubbleWake() awakeUntil = GetTime() + 12 end     -- (14.0) a command or a preset: look again now
    wake:SetScript("OnEvent", function(_, event)
        if type(event) == "string" and event:find("^CHAT_MSG_") then awakeUntil = GetTime() + 12 end
    end)

    local function FindString(frame)
        if type(frame.String) == "table" and frame.String.SetFont then return frame.String end
        for _, r in ipairs({ frame:GetRegions() }) do
            if type(r) == "table" and r.GetObjectType and r:GetObjectType() == "FontString" then return r end
        end
    end

    -- (13.5.23) Letters no font of the game's can draw: emoji (four bytes in UTF-8), the joiner and
    -- variation selector that build them, and the symbol and dingbat blocks (U+2600-27BF, U+2B00-2BFF).
    local function Drawable(text)
        if type(text) ~= "string" then return text end
        local out = text:gsub("[\240-\244][\128-\191][\128-\191][\128-\191]", "")
        out = out:gsub("\239\184\143", ""):gsub("\226\128\141", "")
        out = out:gsub("\226[\152-\158][\128-\191]", ""):gsub("\226\172[\128-\191]", ""):gsub("\226\173[\128-\191]", "")
        out = out:gsub("%s%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
        return out
    end
    ns.BubbleDrawable = Drawable

    -- (14.0, bubble idea 1) Your name said nearby: lit in your accent in the words (whole words only, any case),
    -- and the bubble's glow pulses in the accent. Off with bubbleNameGlow = false.
    local function LightName(text)
        if ns.db.bubbleNameGlow == false or type(text) ~= "string" then return text, false end
        local me = UnitName and UnitName("player")
        if type(me) ~= "string" or ns:IsSecret(me) or me == "" then return text, false end
        local a = ns.theme and ns.theme.accent or { 1, 0.82, 0.4 }
        local hex = string.format("ff%02x%02x%02x", math.floor(a[1] * 255 + 0.5), math.floor(a[2] * 255 + 0.5), math.floor(a[3] * 255 + 0.5))
        local lower, lme = text:lower(), me:lower()
        local out, pos, found = {}, 1, false
        while true do
            local s1, e1 = lower:find(lme, pos, true)
            if not s1 then break end
            local before, after = s1 > 1 and lower:sub(s1 - 1, s1 - 1) or "", lower:sub(e1 + 1, e1 + 1)
            if not before:find("[%w\128-\255]") and not after:find("[%w\128-\255]") then
                out[#out + 1] = text:sub(pos, s1 - 1)
                out[#out + 1] = "|c" .. hex .. text:sub(s1, e1) .. "|r"
                found = true
            else
                out[#out + 1] = text:sub(pos, e1)
            end
            pos = e1 + 1
        end
        if not found then return text, false end
        out[#out + 1] = text:sub(pos)
        return table.concat(out), true
    end
    ns.BubbleLightName = LightName

    -- (14.0, bubble idea 2) A line said again within a minute (ads repeat slower than the chat filter's 10 s) shrinks to its first words
    -- and "...", a little see-through. Cut on a whole letter (UTF-8). Off with bubbleQuietRepeats = false.
    local QUIET_LEN = 32
    local function Quiet(text)
        if type(text) ~= "string" or #text <= QUIET_LEN + 4 then return text end
        local cut = QUIET_LEN
        while cut > 1 and text:byte(cut + 1) and text:byte(cut + 1) >= 128 and text:byte(cut + 1) < 192 do cut = cut - 1 end
        local head = text:sub(1, cut):gsub("%s+%S*$", "")
        if head == "" then head = text:sub(1, cut) end
        return head .. "\226\128\166"
    end
    ns.BubbleQuiet = Quiet

    -- (14.0, bubble idea 48) A battleground call: in a battleground, a line that is a short call for help
    -- ("inc", "help", "flag", "efc", "def"...) is urgent: an orange-red glow and a shake.
    local CALLS = { "inc", "incoming", "help", "flag", "efc", "fc", "def", "defend", "push", "regroup" }
    local function IsCall(text)
        if type(text) ~= "string" or #text > 40 then return false end
        local lower = " " .. text:lower():gsub("[%p]", " ") .. " "
        for _, w in ipairs(CALLS) do if lower:find(" " .. w .. " ", 1, true) then return true end end
        return false
    end
    ns.BubbleIsCall = IsCall

    -- (14.0, bubble idea 27) The alphabet a line is in: "cjk" for Korean, Chinese or Japanese, "cyrillic" for
    -- Russian and the like, nil for Latin. Those lines use the game's own font family, which has every alphabet,
    -- when the chosen lettering can't draw them (none of ours has CJK; a "wide" one has Cyrillic).
    local function Alphabet(text)
        if type(text) ~= "string" then return nil end
        if text:find("[\227-\237][\128-\191][\128-\191]") then return "cjk" end
        if text:find("[\208-\211][\128-\191]") then return "cyrillic" end
        return nil
    end
    ns.BubbleAlphabet = Alphabet

    -- (14.0, bubble idea 4) raid markers written in a line ({skull}, {rt1}...) drawn as their icons
    local MARKS = { star = 1, circle = 2, coin = 2, diamond = 3, triangle = 4, moon = 5, square = 6, cross = 7, x = 7, skull = 8 }
    local function Markers(text)
        if type(text) ~= "string" or not text:find("{", 1, true) then return text end
        return (text:gsub("{(%w+)}", function(word)
            local w = word:lower()
            local n = tonumber(w:match("^rt(%d)$")) or MARKS[w]
            if not n or n < 1 or n > 8 then return nil end
            return "|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_" .. n .. ":0|t"
        end))
    end
    ns.BubbleMarkers = Markers
    local function NeedsFamily(text)
        if ns.db.bubbleLetters == false then return false end
        local a = Alphabet(text)
        if a == "cjk" then return true end
        if a == "cyrillic" then
            local style = ns.fontStyles and ns.fontStyles[ns.db.fontStyle or "GLASS"]
            return not (style and (style.wide or not style.body))      -- (the game's own face has Cyrillic)
        end
        return false
    end
    ns.BubbleNeedsFamily = NeedsFamily
    local function InBattleground()
        local ok, inside, kind = pcall(IsInInstance)
        return ok and ns.Yes(inside) and kind == "pvp"
    end

    -- (14.0, bubble idea 98) "x3" after a line said three times in a row within a minute
    local function RepeatMark(text, n)
        n = tonumber(n)
        if type(text) ~= "string" or not n or n < 2 then return text end
        return text .. " |cff9a9a9ax" .. math.floor(n) .. "|r"
    end
    ns.BubbleRepeatMark = RepeatMark
    -- (14.0, bubble ideas 80 to 82, 128, 143) why every bubble is hidden right now, or nil: the /fgui bubbles
    -- command, quiet mode, or one of the three switches (in a fight, in a raid group, in a city or inn).
    -- Bubbles the game locks away from add-ons (inside dungeons and raids) cannot be hidden.
    local function Flag(fn, ...)
        if type(fn) ~= "function" then return false end
        local ok, v = pcall(fn, ...)
        return ok and ns.Yes(v)
    end
    local function HideReason()
        if ns.bubblesHidden then return "command" end
        if ns.quietOn then return "quiet" end
        local db = ns.db
        if db.bubbleHideCombat and Flag(UnitAffectingCombat, "player") then return "combat" end
        if db.bubbleHideRaid and Flag(IsInRaid) then return "raid" end
        if db.bubbleHideCity and Flag(IsResting) then return "city" end
        if ns.BubbleZoneQuiet() then return "zone" end               -- (14.0, bubble idea 38) a quiet place of yours
        return nil
    end
    ns.BubbleHideReason = HideReason
    -- Is this one speaker's bubble hidden? Muted by you, on your ignore list, or a whisper in streamer mode (126).
    local function Hidden(who)
        if type(who) ~= "table" then return false end
        if ns.BubbleMuted(who.name) then return true end
        if who.ignored and ns.db.bubbleIgnored ~= false then return true end
        if ns.BubbleIsWhisper(who.kind) and ns.Streaming and ns.Streaming() then return true end
        return false
    end
    ns.BubbleHidden = Hidden
    -- (14.0, bubble idea 127) the speaker's name on the tab: never in streamer mode
    function ns.BubbleShowsName(who)
        return ns.db.bubbleNames and type(who) == "table" and not (ns.Streaming and ns.Streaming()) or false
    end
    -- (14.0, bubble idea 109) the speaker's class in words ("Mage"), from the class the chat line came with
    -- (14.0, bubble idea 109) and their level after it when they are in view ("Mage 60")
    function ns.BubbleClassWord(token, level)
        if ns.db.bubbleClassName ~= true then return nil end
        local names = type(LOCALIZED_CLASS_NAMES_MALE) == "table" and LOCALIZED_CLASS_NAMES_MALE or nil
        local word = names and type(token) == "string" and not ns:IsSecret(token) and names[token]
        word = type(word) == "string" and not ns:IsSecret(word) and word ~= "" and word or nil
        level = tonumber(level)
        if level and level > 0 then return word and (word .. " " .. math.floor(level)) or tostring(math.floor(level)) end
        return word
    end
    -- (14.0, bubble idea 95) how solid the pane behind the words is: 20 to 100 percent, as a fraction
    function ns.BubbleBackAlpha()
        local pct = tonumber(ns.db.bubbleAlpha) or 100
        return math.max(20, math.min(100, pct)) / 100
    end
    -- (14.0, bubble idea 60) an emote's words: halfway between the theme's text and the game's emote color
    function ns.BubbleEmoteRGB(tr, tg, tb, er, eg, eb)
        if type(er) ~= "number" then return tr, tg, tb end
        return (tr + er) / 2, (tg + eg) / 2, (tb + eb) / 2
    end

    -- (14.0, bubble ideas 54 to 57) the pane's own shape by theme family: a scroll with rolled ends (Fantasy), small
    -- stars along the edges (Celestial), frost inside the rim (Glass). nil with bubbleShapes off.
    function ns.BubbleShape()
        if ns.db.bubbleShapes == false then return nil end
        local fam = ns.BubbleStyle()
        return (fam == "GLASS" and "frost") or (fam == "CELESTIAL" and "starry") or "scroll"
    end
    -- (14.0, bubble idea 58) a holiday theme's mark on the bubble's corner: its place in Media/bubble/season.tga
    local SEASONS = { LOVE = 1, DARKMOON = 2, HALLOW = 3, WINTERVEIL = 4, BREWFEST = 5, LUNAR = 6, MIDSUMMER = 7 }
    function ns.BubbleSeason()
        if ns.db.bubbleShapes == false then return nil end
        local t = type(ns.themes) == "table" and ns.themes[ns.db.theme] or nil
        return type(t) == "table" and SEASONS[t.season] or nil
    end
    -- (14.0, bubble idea 91) the commonest emotes, known by a word of the emote's line: its place in
    -- Media/bubble/emotes.tga, or nil. Only for emotes, never for speech. English words count on every client, the
    -- other words only on their own client (GetLocale), so Italian "ride" (laughs) is not an English ride. Chinese
    -- has no spaces between words, so its words are also found inside the line.
    local EMOTE_WORDS = {
        enUS = {
            { "wave", "waves" },
            { "laugh", "laughs", "giggle", "giggles", "lol", "rofl" },
            { "cheer", "cheers", "applaud", "applauds", "clap", "claps" },
            { "dance", "dances" },
            { "cry", "cries", "weep", "weeps", "sob", "sobs" },
            { "kiss", "kisses", "love", "loves", "hug", "hugs" },
            { "sleep", "sleeps", "asleep", "yawn", "yawns" },
            { "angry", "angrily", "glare", "glares", "growl", "growls", "rude" },
        },
        deDE = {
            { "winkt" },
            { "lacht", "kichert" },
            { "jubelt", "applaudiert", "klatscht" },
            { "tanzt" },
            { "weint" },
            { "k\195\188sst", "kusshand", "liebt", "umarmt" },
            { "schl\195\164ft", "g\195\164hnt" },
            { "w\195\188tend", "knurrt" },
        },
        frFR = {
            { "salue" },
            { "rit", "rigole" },
            { "acclame", "applaudit" },
            { "danse" },
            { "pleure" },
            { "embrasse", "baiser" },
            { "endort", "b\195\162ille" },
            { "col\195\168re", "grogne" },
        },
        esES = {
            { "saluda" },
            { "r\195\173e" },
            { "vitorea", "aplaude" },
            { "baila" },
            { "llora" },
            { "besa", "beso", "abraza" },
            { "duerme", "bosteza" },
            { "gru\195\177e" },
        },
        ruRU = {
            { "\208\188\208\176\209\136\208\181\209\130" },
            { "\209\129\208\188\208\181\209\145\209\130\209\129\209\143", "\209\129\208\188\208\181\208\181\209\130\209\129\209\143", "\209\133\208\184\209\133\208\184\208\186\208\176\208\181\209\130" },
            { "\208\187\208\184\208\186\209\131\208\181\209\130", "\208\176\208\191\208\187\208\190\208\180\208\184\209\128\209\131\208\181\209\130", "\209\133\208\187\208\190\208\191\208\176\208\181\209\130" },
            { "\209\130\208\176\208\189\209\134\209\131\208\181\209\130" },
            { "\208\191\208\187\208\176\209\135\208\181\209\130", "\209\128\209\139\208\180\208\176\208\181\209\130" },
            { "\209\134\208\181\208\187\209\131\208\181\209\130", "\208\190\208\177\208\189\208\184\208\188\208\176\208\181\209\130", "\208\191\208\190\209\134\208\181\208\187\209\131\208\185", "\208\187\209\142\208\177\208\184\209\130" },
            { "\209\129\208\191\208\184\209\130", "\208\183\208\176\209\129\209\139\208\191\208\176\208\181\209\130", "\208\183\208\181\208\178\208\176\208\181\209\130" },
            { "\208\183\208\187\208\184\209\130\209\129\209\143", "\209\129\208\181\209\128\208\180\208\184\209\130\209\129\209\143", "\209\129\208\181\209\128\208\180\208\184\209\130\208\190", "\209\128\209\139\209\135\208\184\209\130" },
        },
        ptBR = {
            { "acena" },
            { "ri", "gargalha" },
            { "comemora", "vibra", "aplaude" },
            { "dan\195\167a" },
            { "chora" },
            { "beija", "abra\195\167a", "beijo", "ama" },
            { "dorme", "boceja", "adormece" },
            { "zangado", "zangada", "rosna", "irritado", "irritada" },
        },
        itIT = {
            { "saluta" },
            { "ride", "ridacchia" },
            { "esulta", "applaude", "acclama" },
            { "balla", "danza" },
            { "piange" },
            { "bacia", "abbraccia", "bacio", "ama" },
            { "dorme", "sbadiglia", "addormenta" },
            { "arrabbiato", "arrabbiata", "arrabbia", "ringhia" },
        },
        koKR = {
            { "\237\157\148\235\147\173\235\139\136\235\139\164" },
            { "\236\155\131\236\138\181\235\139\136\235\139\164", "\237\130\165\237\130\165\234\177\176\235\166\189\235\139\136\235\139\164" },
            { "\237\153\152\237\152\184\237\149\169\235\139\136\235\139\164", "\235\176\149\236\136\152\235\165\188" },
            { "\236\182\164\236\157\132", "\236\182\165\235\139\136\235\139\164" },
            { "\236\155\129\235\139\136\235\139\164", "\237\157\144\235\138\144\235\130\141\235\139\136\235\139\164" },
            { "\237\130\164\236\138\164\235\165\188", "\237\143\172\236\152\185\237\149\169\235\139\136\235\139\164", "\234\187\180\236\149\136\236\138\181\235\139\136\235\139\164" },
            { "\236\158\160\235\147\173\235\139\136\235\139\164", "\237\149\152\237\146\136\237\149\169\235\139\136\235\139\164", "\237\149\152\237\146\136\236\157\132" },
            { "\237\153\148\235\165\188", "\236\156\188\235\165\180\235\160\129\234\177\176\235\166\189\235\139\136\235\139\164", "\235\133\184\235\160\164\235\180\133\235\139\136\235\139\164" },
        },
        zhCN = {
            { "\230\140\165\230\137\139" },
            { "\229\164\167\231\172\145", "\231\172\145" },
            { "\230\172\162\229\145\188", "\233\188\147\230\142\140" },
            { "\232\183\179\232\136\158" },
            { "\229\147\173\230\179\163", "\229\147\173" },
            { "\228\186\178\229\144\187", "\230\139\165\230\138\177", "\233\163\158\229\144\187" },
            { "\231\157\161\232\167\137", "\230\137\147\229\147\136\230\172\160" },
            { "\231\148\159\230\176\148", "\230\132\164\230\128\146", "\230\128\146\232\167\134" },
        },
    }
    local EMOTE_LOCALE = { enGB = "enUS", esMX = "esES", ptPT = "ptBR", zhTW = "zhCN" }
    local EMOTE_INSIDE = { zhCN = true }
    local emoteOf = {}                                       -- per client language: word -> place, made once
    local function EmoteLocale()
        local ok, loc = pcall(GetLocale)
        loc = ok and type(loc) == "string" and loc or "enUS"
        return EMOTE_LOCALE[loc] or loc
    end
    local function EmoteWords(loc)
        if not emoteOf[loc] then
            local map = {}
            for _, l in ipairs({ "enUS", loc }) do
                for i, words in ipairs(EMOTE_WORDS[l] or {}) do
                    for _, w in ipairs(words) do map[w] = map[w] or i end
                end
            end
            emoteOf[loc] = map
        end
        return emoteOf[loc]
    end
    function ns.BubbleEmoteIcon(text, kind)
        if not EMOTE[kind] or type(text) ~= "string" or ns:IsSecret(text) then return nil end
        local loc = EmoteLocale()
        local map = EmoteWords(loc)
        for word in text:lower():gmatch("[%a\128-\255]+") do
            if map[word] then return map[word] end
        end
        if EMOTE_INSIDE[loc] then
            for i, words in ipairs(EMOTE_WORDS[loc]) do
                for _, w in ipairs(words) do
                    if text:find(w, 1, true) then return i end
                end
            end
        end
        return nil
    end
    -- (14.0, bubble ideas 70 and 71) before a name on the tab: a small heart for a friend (in your accent), a small
    -- crest for a guildmate (in the guild chat color)
    function ns.BubbleFriendMark(friend)
        if ns.db.bubbleFriends == false or (friend ~= "friend" and friend ~= "guild") then return "" end
        local r, g, b
        if friend == "friend" then
            local a = ns.theme and ns.theme.accent or { 1, 0.82, 0.4 }
            r, g, b = a[1], a[2], a[3]
        else
            local info = type(ChatTypeInfo) == "table" and ChatTypeInfo.GUILD
            if type(info) == "table" and type(info.r) == "number" then r, g, b = info.r, info.g, info.b else r, g, b = 0.25, 1, 0.25 end
        end
        return format("|T%sbubble\\%s.tga:12:12:0:0:32:32:0:32:0:32:%d:%d:%d|t ", ns.MEDIA, friend == "friend" and "heart" or "crest",
            math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
    end
    -- (14.0, bubble idea 106) is the speaker the one you have targeted? By name; never from a hidden value.
    function ns.BubbleIsTarget(name)
        if type(name) ~= "string" or ns:IsSecret(name) or name == "" or not UnitName then return false end
        local ok, target = pcall(UnitName, "target")
        if not ok or type(target) ~= "string" or ns:IsSecret(target) then return false end
        return target == name
    end
    -- (14.0, bubble idea 118) high-contrast bubbles: with a high-contrast theme, or the color-blind setting. The
    -- pane is solid whatever the slider says, a second rim line is drawn, nothing fades below easy reading, and
    -- the warning glows take the color-blind safe colors.
    function ns.BubbleHighContrast()
        return (ns.IsHighContrast and ns:IsHighContrast() or (ns.db and ns.db.colorblind)) and true or false
    end
    function ns.BubbleSignalRGB(kind, r, g, b)
        if ns.ColorVision and ns:ColorVision() and ns.Signal then return ns:Signal(kind) end
        return r, g, b
    end
    -- (14.0, bubble idea 116) the shadow under a bubble: a dark shade of the theme's accent (black in high contrast)
    function ns.BubbleShadowRGB()
        if ns.BubbleHighContrast() then return 0, 0, 0, 0.6 end
        local a, bg = ns.theme.accent, ns.theme.bg
        return a[1] * 0.24 + bg[1] * 0.2, a[2] * 0.24 + bg[2] * 0.2, a[3] * 0.24 + bg[3] * 0.2, 0.5
    end
    -- (14.5) The corner gems and the wax seal on the bubble's ground (r, g, b the mark's color, gr, gg, gb the pane's):
    -- on a pale pane (a light theme, a quest-giver's parchment) a darker tone of the mark, 3:1 against the pane; and a
    -- dark edge round it on a pale pane or when the mark itself is near white (C_MOON), since it sits half over the
    -- world. Returns r, g, b and the edge's alpha (0: none).
    local markCache = {} -- most recent exact input; constant space, no string keys or rounded colors
    local function MarkChannel(v)
        return type(v) == "number" and not ns:IsSecret(v) and v >= 0 and v <= 1
    end
    function ns.BubbleMarkLook(r, g, b, gr, gg, gb)
        local Lum, Contrast, Pale = ns.ThemeLuminance, ns.ThemeLooksContrast, ns.IsPalePanel
        if not (MarkChannel(r) and MarkChannel(g) and MarkChannel(b)
            and MarkChannel(gr) and MarkChannel(gg) and MarkChannel(gb)) then return nil, nil, nil, 0 end
        if not (Lum and Contrast) then return r, g, b, 0 end
        local m = markCache
        if m.r == r and m.g == g and m.b == b and m.gr == gr and m.gg == gg and m.gb == gb
            and m.lum == Lum and m.contrast == Contrast and m.pale == Pale then
            return m[1], m[2], m[3], m[4]
        end
        local c, ground = { r, g, b }, { gr, gg, gb }
        local pale = Pale and Pale(ground) or Lum(ground) > 0.18
        if pale then
            for _ = 1, 30 do
                if Contrast(c, ground) >= 3 then break end
                c[1], c[2], c[3] = c[1] * 0.88, c[2] * 0.88, c[3] * 0.88
            end
        end
        local edge = (pale or Lum(c) > 0.55) and 0.7 or 0
        m.r, m.g, m.b, m.gr, m.gg, m.gb = r, g, b, gr, gg, gb
        m.lum, m.contrast, m.pale = Lum, Contrast, Pale
        m[1], m[2], m[3], m[4] = c[1], c[2], c[3], edge
        return c[1], c[2], c[3], edge
    end
    -- (14.0, bubble ideas 129 and 130) with the sound pack on, a yell or a boss's line in a bubble plays the theme
    -- family's soft "yell" sound: one in 3 seconds at most. Off with bubbleSound = false.
    local SOUND_GAP, soundAt = 3, nil
    function ns.BubbleSoundDue(kind, now)
        if kind ~= "YELL" and kind ~= "MONSTER_YELL" then return false end
        if not (ns.db.soundPack and ns.db.bubbleSound ~= false) then return false end
        now = tonumber(now) or GetTime()
        if soundAt and now - soundAt < SOUND_GAP and now >= soundAt then return false end
        soundAt = now
        return true
    end
    local function Moves() return ns.db.bubbleMotion ~= false and ns:Motion() end

    -- (14.0, bubble idea 50) a bubble look of its own: the family the bubbles are drawn in (Glass, Fantasy or
    -- Celestial), or the UI theme's ("theme"). Their colors stay the theme's.
    local FAMILIES = { GLASS = true, FANTASY = true, CELESTIAL = true }
    function ns.BubbleStyle()
        local want = type(ns.db) == "table" and ns.db.bubbleStyle or nil
        if FAMILIES[want] then return want end
        return FAMILIES[ns.style] and ns.style or "GLASS"
    end
    -- (14.0, bubble idea 35) night by the game's clock (8 in the evening to 6 in the morning): Celestial stars brighter
    function ns.BubbleNight(hour)
        if hour == nil and type(GetGameTime) == "function" then
            local ok, h = pcall(GetGameTime)
            if ok and not ns:IsSecret(h) then hour = h end
        end
        hour = tonumber(hour)
        if not hour then return true end
        return hour >= 20 or hour < 6
    end

    -- (14.0, bubble ideas 33, 46 and 97) A web address becomes "[link]" (always in streamer mode), and a wall of
    -- text stops after about 140 letters with "... (more in chat)": on a whole word, never inside a link or a color.
    local FOLD_AT = 140
    -- The line cut after about `limit` letters that show, or nil when it is shorter. Links count their words,
    -- a picture one letter, colors nothing.
    function ns.BubbleFoldCut(text, limit)
        if type(text) ~= "string" then return nil end
        limit = tonumber(limit) or FOLD_AT
        local i, n, shown, open = 1, #text, 0, false
        local spaceAt, spaceOpen, stopAt, stopOpen
        while i <= n do
            local c = text:byte(i)
            if c == 124 then                                 -- "|": an escape
                local nx, e = text:sub(i + 1, i + 1), nil
                if nx == "c" then
                    e = select(2, text:find("^|c%x%x%x%x%x%x%x%x", i)) or select(2, text:find("^|cn[^:|]*:", i))
                    if e then open = true end
                elseif nx == "r" then
                    e, open = i + 1, false
                elseif nx == "H" then
                    local _, le, words = text:find("^|H.-|h(.-)|h", i)
                    if le then
                        local len = #(words:gsub("[\128-\191]", ""))
                        if shown + len > limit then stopAt, stopOpen = i, open; break end
                        shown, e = shown + len, le
                    end
                elseif nx == "T" or nx == "A" then
                    e = select(2, text:find("^|[TA].-|[ta]", i))
                    if e then shown = shown + 1 end
                elseif nx == "|" then
                    e, shown = i + 1, shown + 1
                end
                i = (e or (i + 1)) + 1
            else
                if c == 32 then spaceAt, spaceOpen = i, open end
                if c < 128 or c >= 192 then
                    shown = shown + 1
                    if shown > limit then stopAt, stopOpen = i, open; break end
                end
                i = i + 1
            end
        end
        if not stopAt then return nil end
        local at, o = stopAt, stopOpen
        if spaceAt and spaceAt > stopAt / 2 then at, o = spaceAt, spaceOpen end
        local head = text:sub(1, at - 1):gsub("%s+$", "")
        return head .. (o and "|r" or "")
    end
    local URLS = { "https?://[^%s|]+", "www%.[^%s|]+", "discord%.gg/[^%s|]+" }
    function ns.BubbleFold(text)
        if type(text) ~= "string" or ns:IsSecret(text) then return text end
        local on, stream = ns.db.bubbleFold ~= false, (ns.Streaming and ns.Streaming()) and true or false
        if not on and not stream then return text end
        local link = ns:Tr("[link]"):gsub("%%", "%%%%")
        for _, p in ipairs(URLS) do text = text:gsub(p, link) end
        if not on then return text end
        local head = ns.BubbleFoldCut(text, FOLD_AT)
        if head then text = head .. " \226\128\166 |cff9a9a9a" .. ns:Tr("(more in chat)") .. "|r" end
        return text
    end
    -- A line without its codes: links as their words, no colors or pictures (for the copy window and the tests).
    function ns.BubblePlainText(text)
        if type(text) ~= "string" then return "" end
        local out = text:gsub("|H.-|h(.-)|h", "%1"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|cn[^:|]*:", ""):gsub("|r", "")
        out = out:gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("||", "|")
        return out
    end

    -- (14.0, bubble idea 22) a line's mood from how it is written: "loud" (ends with "!"), "ask" (ends with "?"),
    -- "laugh" (lol, haha, hehe, rofl...), or nil. Off with bubbleMood = false.
    local LAUGH = { lol = true, lmao = true, rofl = true, xd = true, lul = true }
    function ns.BubbleMood(text)
        if ns.db.bubbleMood == false or type(text) ~= "string" or ns:IsSecret(text) then return nil end
        local plain = ns.BubblePlainText(text)
        for w in plain:lower():gmatch("%a+") do
            if LAUGH[w] or w:find("^h[ae]h[aeh]+$") then return "laugh" end
        end
        if plain:find("!%s*$") then return "loud" end
        if plain:find("%?%s*$") then return "ask" end
        return nil
    end
    -- (14.0, bubble idea 40) an epic or legendary item linked in the line: its quality (4 or 5) and color, or nil
    local TREASURE = { ffa335ee = 4, ["nIQ4:"] = 4, ffff8000 = 5, ["nIQ5:"] = 5 }
    function ns.BubbleTreasure(text)
        if ns.db.bubbleMood == false or type(text) ~= "string" or ns:IsSecret(text) or not text:find("|H", 1, true) then return nil end
        local best
        for color, kind in text:gmatch("|c([^|]-)|H(%a+):") do
            local q = TREASURE[color] or TREASURE[color:lower()]
            if kind == "item" and q and (not best or q > best) then best = q end
        end
        if not best then return nil end
        local c = type(ITEM_QUALITY_COLORS) == "table" and ITEM_QUALITY_COLORS[best]
        if type(c) == "table" and type(c.r) == "number" then return best, c.r, c.g, c.b end
        if best == 5 then return 5, 1, 0.5, 0 end
        return 4, 0.64, 0.21, 0.93
    end

    -- (14.0, bubble idea 44) shorthand explained for newer players: "(WTS: want to sell)" after the line, two at most.
    -- Off unless bubbleShorthand is switched on.
    local SHORTHAND = { { "lfm", "looking for more" }, { "lfg", "looking for a group" }, { "wts", "want to sell" },
                        { "wtb", "want to buy" }, { "wtt", "want to trade" }, { "brb", "be right back" },
                        { "oom", "out of mana" }, { "afk", "away from keyboard" }, { "omw", "on my way" },
                        { "pst", "please send a whisper" } }
    function ns.BubbleShorthand(text)
        if ns.db.bubbleShorthand ~= true or type(text) ~= "string" or ns:IsSecret(text) then return nil end
        local lower = " " .. ns.BubblePlainText(text):lower():gsub("%p", " ") .. " "
        local hints = {}
        for _, s in ipairs(SHORTHAND) do
            if #hints < 2 and lower:find(" " .. s[1] .. " ", 1, true) then
                hints[#hints + 1] = s[1]:upper() .. ": " .. ns:Tr(s[2])
            end
        end
        if #hints == 0 then return nil end
        return "|cff9a9a9a(" .. table.concat(hints, "; ") .. ")|r"
    end

    -- (14.0, bubble idea 47) the holiday NPCs, by their English names: the mark of their holiday on the bubble
    -- (its place in Media/bubble/season.tga). Other languages wait for the translations.
    local HOLIDAY_NPCS = { ["greatfather winter"] = 4, ["great-father winter"] = 4, ["headless horseman"] = 3,
                           ["coren direbrew"] = 5, ["ahune"] = 7, ["lord ahune"] = 7, ["apothecary hummel"] = 1,
                           ["silas darkmoon"] = 2, ["sayge"] = 2, ["omen"] = 6 }
    function ns.BubbleHolidayNPC(name, kind)
        if ns.db.bubbleShapes == false or type(name) ~= "string" or type(kind) ~= "string" or not kind:find("^MONSTER") then return nil end
        return HOLIDAY_NPCS[name:lower()]
    end

    -- (14.0, bubble idea 15) an NPC whose name is in one of your quests (its title or objectives): that quest, so
    -- the bubble takes the quest tracker's color for it. The log is read again only after it changed.
    local questTexts, questDirty = {}, true
    local function QuestTexts()
        if not questDirty then return questTexts end
        questDirty = false
        questTexts = {}
        local QL = C_QuestLog
        if type(QL) ~= "table" or type(QL.GetNumQuestLogEntries) ~= "function" or type(QL.GetInfo) ~= "function" then return questTexts end
        local ok, n = pcall(QL.GetNumQuestLogEntries)
        if not ok or ns:IsSecret(n) then return questTexts end
        for i = 1, math.min(tonumber(n) or 0, 80) do
            local okI, info = pcall(QL.GetInfo, i)
            if okI and type(info) == "table" and not ns.Yes(info.isHeader) and type(info.questID) == "number" then
                local parts = { type(info.title) == "string" and not ns:IsSecret(info.title) and info.title or "" }
                if type(QL.GetQuestObjectives) == "function" then
                    local okO, list = pcall(QL.GetQuestObjectives, info.questID)
                    if okO and type(list) == "table" then
                        for _, o in ipairs(list) do
                            if type(o) == "table" and type(o.text) == "string" and not ns:IsSecret(o.text) then parts[#parts + 1] = o.text end
                        end
                    end
                end
                local level = info.level or info.questLevel
                questTexts[#questTexts + 1] = { text = table.concat(parts, "\n"):lower(), level = not ns:IsSecret(level) and tonumber(level) or nil,
                                                done = ns.Yes(info.isComplete) }
            end
        end
        return questTexts
    end
    function ns.BubbleQuestDirty() questDirty = true end
    local qev = CreateFrame("Frame")
    for _, e in ipairs({ "QUEST_LOG_UPDATE", "QUEST_ACCEPTED", "QUEST_REMOVED" }) do pcall(qev.RegisterEvent, qev, e) end
    qev:SetScript("OnEvent", function() questDirty = true end)
    function ns.BubbleQuestFor(name)
        if ns.db.bubbleQuest == false or type(name) ~= "string" or #name < 3 or ns:IsSecret(name) then return nil end
        local want = name:lower()
        for _, q in ipairs(QuestTexts()) do
            if q.text:find(want, 1, true) then return q end
        end
        return nil
    end
    -- (14.0, bubble idea 68) the words on a quest-giver's parchment: a dark brown ink (black in high contrast)
    function ns.BubbleParchmentInk()
        if ns.BubbleHighContrast() then return 0, 0, 0 end
        return 0.24, 0.15, 0.06
    end
    function ns.BubbleQuestRGB(q)
        if type(q) ~= "table" then return nil end
        if q.done and ns.Signal then return ns:Signal("good") end
        if type(GetQuestDifficultyColor) == "function" and q.level then
            local ok, c = pcall(GetQuestDifficultyColor, q.level)
            if ok and type(c) == "table" and type(c.r) == "number" then return c.r, c.g, c.b end
        end
        return 1, 0.82, 0
    end

    -- (14.0, bubble ideas 26, 39, 109 to 113) A speaker in view: the unit they are (target, focus, the mouse, your
    -- group, a boss, a nameplate), found by name, never from a hidden value. Then their level, guild and faction.
    local NameOf = ns.ReadUnitName
    local NEAR = { "target", "focus", "mouseover", "player", "party1", "party2", "party3", "party4", "boss1", "boss2", "boss3", "boss4", "boss5" }
    function ns.BubbleUnitFor(name)
        if type(name) ~= "string" or ns:IsSecret(name) or name == "" then return nil end
        for _, u in ipairs(NEAR) do if NameOf(u) == name then return u end end
        if Flag(IsInRaid) then
            for i = 1, 40 do if NameOf("raid" .. i) == name then return "raid" .. i end end
        end
        local NP = C_NamePlate
        if type(NP) == "table" and type(NP.GetNamePlates) == "function" then
            local ok, plates = pcall(NP.GetNamePlates)
            if ok and type(plates) == "table" then
                for _, plate in ipairs(plates) do
                    local okU, unit = pcall(function()
                        local u = plate.namePlateUnitToken
                        if type(u) ~= "string" and type(plate.UnitFrame) == "table" then u = plate.UnitFrame.unit end
                        return u
                    end)
                    if okU and type(unit) == "string" and not ns:IsSecret(unit) and NameOf(unit) == name then return unit end
                end
            end
        end
        return nil
    end
    function ns.BubbleSpeakerInfo(unit)
        local out = {}
        if type(unit) ~= "string" then return out end
        if type(UnitLevel) == "function" then
            local ok, lvl = pcall(UnitLevel, unit)
            if ok and type(lvl) == "number" and not ns:IsSecret(lvl) and lvl > 0 then out.level = lvl end
        end
        if type(GetGuildInfo) == "function" then
            local ok, g = pcall(GetGuildInfo, unit)
            if ok and type(g) == "string" and not ns:IsSecret(g) and g ~= "" then out.guild = g end
        end
        if type(UnitFactionGroup) == "function" then
            local ok, f = pcall(UnitFactionGroup, unit)
            if ok and not ns:IsSecret(f) and (f == "Alliance" or f == "Horde") then out.faction = f end
        end
        out.grouped = unit:find("^party") ~= nil or unit:find("^raid") ~= nil or unit == "player"
        return out
    end
    -- (14.0, bubble ideas 39 and 113) the other faction: an edge on the name tab in its color, for people outside
    -- your group and guild (in a battleground, for everyone of the other side). With bubbleLanguage.
    function ns.BubbleFactionEdge(who)
        if ns.db.bubbleLanguage == false or type(who) ~= "table" or (who.faction ~= "Alliance" and who.faction ~= "Horde") then return nil end
        if who.friend or who.grouped then return nil end
        local ok, mine = false, nil
        if type(UnitFactionGroup) == "function" then ok, mine = pcall(UnitFactionGroup, "player") end
        if not ok or mine == who.faction or ns:IsSecret(mine) then return nil end
        if who.faction == "Alliance" then return 0.25, 0.55, 1 end
        return 0.95, 0.22, 0.15
    end

    -- (14.0, bubble idea 79) Is a bubble over the middle of the screen? (Positions as fractions of the screen.)
    local function Nums(...)                                 -- (every value a plain number; a nil counts too)
        for i = 1, select("#", ...) do
            local v = select(i, ...)
            if type(v) ~= "number" or ns:IsSecret(v) then return false end
        end
        return true
    end
    function ns.BubbleInMiddle(cx, cy, sw, sh)
        if not Nums(cx, cy, sw, sh) then return false end
        if sw <= 0 or sh <= 0 then return false end
        return cx > sw * 0.35 and cx < sw * 0.65 and cy > sh * 0.3 and cy < sh * 0.7
    end
    local function OverMiddle(holder)
        local W = WorldFrame
        if type(W) ~= "table" or not holder.GetCenter then return false end
        local ok, cx, cy = pcall(holder.GetCenter, holder)
        local okS, s = pcall(holder.GetEffectiveScale, holder)
        local okW, ww = pcall(W.GetWidth, W)
        local okH, wh = pcall(W.GetHeight, W)
        local okE, ws = pcall(W.GetEffectiveScale, W)
        if not (ok and okS and okW and okH and okE) then return false end
        if not Nums(cx, cy, s, ww, wh, ws) then return false end
        return ns.BubbleInMiddle(cx * s, cy * s, ww * ws, wh * ws)      -- (plain: Nums checked each with IsSecret)
    end

    -- (14.0, bubble idea 76) at most this many bubbles at once (0: no limit): the newest stay. Takes the holders
    -- with the time each line was first seen (suiSeenAt) and returns a set of the ones to hide.
    function ns.BubbleOverLimit(holders, max)
        local over = {}
        max = tonumber(max) or 0
        if max <= 0 or type(holders) ~= "table" or #holders <= max then return over end
        local list = {}
        for _, h in ipairs(holders) do list[#list + 1] = h end
        table.sort(list, function(a, b) return (tonumber(rawget(a, "suiSeenAt")) or 0) > (tonumber(rawget(b, "suiSeenAt")) or 0) end)
        for i = max + 1, #list do over[list[i]] = true end
        return over
    end

    -- (14.0, bubble idea 19) Conversations: a line that names someone whose bubble is up answers them. Takes
    -- { name, words (the line in lower case), seen } per bubble on screen; returns { from, to } index pairs, three
    -- at most, the newest answers first.
    local function WholeWord(hay, needle)
        local pos = 1
        while true do
            local s1, e1 = hay:find(needle, pos, true)
            if not s1 then return false end
            local before, after = s1 > 1 and hay:sub(s1 - 1, s1 - 1) or "", hay:sub(e1 + 1, e1 + 1)
            if not before:find("[%w\128-\255]") and not after:find("[%w\128-\255]") then return true end
            pos = e1 + 1
        end
    end
    function ns.BubbleThreadPairs(items)
        local out = {}
        if ns.db.bubbleThreads == false or type(items) ~= "table" then return out end
        local order = {}
        for i = 1, #items do order[i] = i end
        table.sort(order, function(a, b) return (items[a].seen or 0) > (items[b].seen or 0) end)
        for _, bi in ipairs(order) do
            local b = items[bi]
            for ai, a in ipairs(items) do
                if #out >= 3 then return out end
                if ai ~= bi and type(a.name) == "string" and #a.name >= 2 and a.name ~= b.name and (b.seen or 0) > (a.seen or 0)
                   and (b.seen or 0) - (a.seen or 0) < 30 and type(b.words) == "string" and WholeWord(b.words, a.name:lower()) then
                    out[#out + 1] = { ai, bi }
                    break
                end
            end
        end
        return out
    end

    -- (14.0, bubble ideas 10, 85 to 89) Hold Alt over a bubble: a click whispers the speaker, a Shift-click shows
    -- the line in a window to copy, and a link in it shows its tooltip and opens as it would in chat. Only while
    -- Alt is held do bubbles take the mouse, so the world under them stays clickable. (Targeting from a bubble
    -- is not possible: the game keeps that for its own buttons.) Off unless bubbleClicks is switched on.
    function ns.BubbleClickAction(button, shift, speaker, npc)
        if button ~= "LeftButton" then return nil end
        if shift then return "copy" end
        if type(speaker) == "string" and not ns:IsSecret(speaker) and speaker ~= "" and not npc then return "whisper" end
        return nil
    end
    local altDown = false
    local function ClickScripts(holder)
        if rawget(holder, "suiClicks") == true then return end
        holder.suiClicks = true
        pcall(holder.SetScript, holder, "OnMouseUp", function(self, button)
            if GetTime() - (tonumber(rawget(self, "suiLinkAt")) or 0) < 0.3 then return end
            local shift = type(IsShiftKeyDown) == "function" and ns.Yes(IsShiftKeyDown())
            local act = ns.BubbleClickAction(button, shift, rawget(self, "suiSpeaker"), rawget(self, "suiNpc"))
            if act == "copy" and ns.ShowTextWindow then
                ns:ShowTextWindow(ns:Tr("Said nearby"), ns.BubblePlainText(rawget(self, "suiRaw") or ""))
            elseif act == "whisper" and type(ChatFrameUtil) == "table" and type(ChatFrameUtil.SendTell) == "function" then
                pcall(ChatFrameUtil.SendTell, self.suiSpeaker)
            end
        end)
        pcall(holder.SetScript, holder, "OnHyperlinkClick", function(self, link, text, button)
            self.suiLinkAt = GetTime()
            if type(SetItemRef) == "function" then pcall(SetItemRef, link, text, button, self) end
        end)
        pcall(holder.SetScript, holder, "OnHyperlinkEnter", function(self, link)
            if type(GameTooltip) ~= "table" or type(link) ~= "string" then return end
            pcall(GameTooltip.SetOwner, GameTooltip, self, "ANCHOR_CURSOR")
            if pcall(GameTooltip.SetHyperlink, GameTooltip, link) then pcall(GameTooltip.Show, GameTooltip) end
        end)
        pcall(holder.SetScript, holder, "OnHyperlinkLeave", function()
            if type(GameTooltip) == "table" then pcall(GameTooltip.Hide, GameTooltip) end
        end)
    end
    local function SetClickable(holder, on)
        if (rawget(holder, "suiClickOn") == true) == on then return end
        if on then ClickScripts(holder) end
        holder.suiClickOn = on
        pcall(holder.EnableMouse, holder, on)
        if holder.SetHyperlinksEnabled then pcall(holder.SetHyperlinksEnabled, holder, on) end
    end
    ns.BubbleSetClickable = SetClickable

    -- (13.5.23) The channel's own color (the game's chat colors), for every kind but a plain say,
    -- which keeps the theme's colors; an NPC's say is the theme's too, with its name in gold.
    local function KindColor(kind)
        if type(kind) ~= "string" or kind == "SAY" or kind == "MONSTER_SAY" then return nil end
        local info = type(ChatTypeInfo) == "table" and ChatTypeInfo[kind]
        if kind == "MONSTER_YELL" then info = info or (ChatTypeInfo and ChatTypeInfo.YELL) end
        if kind == "MONSTER_PARTY" then info = info or (ChatTypeInfo and ChatTypeInfo.PARTY) end
        if kind == "MONSTER_EMOTE" or kind == "TEXT_EMOTE" then info = info or (ChatTypeInfo and ChatTypeInfo.EMOTE) end   -- (14.0)
        if kind == "MONSTER_WHISPER" then info = info or (ChatTypeInfo and ChatTypeInfo.WHISPER) end
        if kind == "BATTLEGROUND" or kind == "BATTLEGROUND_LEADER" then info = info or (ChatTypeInfo and ChatTypeInfo.INSTANCE_CHAT) end
        if type(info) == "table" and type(info.r) == "number" then return info.r, info.g, info.b end
        return nil
    end
    local function RoleRGB(role)
        local ok, r, g, b = pcall(ns.Role, ns, role)
        if ok and type(r) == "number" then return r, g, b end
        return 1, 1, 1
    end
    local themeGen = 0
    ns:OnTheme(function() themeGen = themeGen + 1 end)

    local grains = setmetatable({}, { __mode = "k" })      -- fantasy grain takes the theme's tint
    ns:OnTheme(function()
        local g = ns.theme.grain
        for tex in pairs(grains) do
            if ns.SetMaterial then pcall(ns.SetMaterial, tex) end
            pcall(tex.SetVertexColor, tex, g[1], g[2], g[3], g[4] or 0.13)
        end
    end)

    -- Everything is drawn as textures on the bubble's own frame, in its background layer, so the
    -- game's text always stays on top. Each piece is tagged (.sui) so it survives the strip of
    -- Blizzard's art, and named (.part) so it can be told apart.
    local RESET = { "suiTabShown", "suiOwnShown", "suiKind", "suiGen", "suiBackAlpha", "suiBossShown", "suiThinkShown", "suiEmoteShown",
                    "suiTargetShown", "suiHCShown", "suiMineShown", "suiAlphaWant", "suiStars", "suiNight", "suiRim2Shown", "suiMoodShown",
                    "suiSeasonShown", "suiFactionShown", "suiPortraitText", "suiFontSize", "suiParchShown" }
    local function Dress(holder, str)
        if holder.suiParts then                              -- (14.0) dressed before in another family's look: those pieces go
            for _, t in ipairs(holder.suiParts) do pcall(t.Hide, t) end
            if holder.suiName then pcall(holder.suiName.Hide, holder.suiName) end
            if holder.suiNamePulse then pcall(holder.suiNamePulse.Stop, holder.suiNamePulse) end
            for _, k in ipairs(RESET) do holder[k] = nil end
        end
        local parts = {}
        holder.suiParts, holder.suiShadow = parts, nil
        holder.suiBubble = true
        local chan = {}                                      -- (13.5.23) the parts that take the channel's color
        local function Chan(t, role, a, edge) chan[#chan + 1] = { t = t, role = role, a = a, edge = edge }; return t end   -- (14.5: edge = a mark's dark edge, BubbleMarkLook)
        local fam = ns.BubbleStyle()                         -- (14.0, bubble idea 50) the bubbles' own family, or the theme's
        local glass = (fam == "GLASS")
        local round = ns:CanRound()
        local alpha = glass and 0.92 or 0.97
        local function tex(part, sub, layer)
            local t = holder:CreateTexture(nil, layer or "BACKGROUND", nil, sub)
            t.sui, t.part = true, part
            parts[#parts + 1] = t
            return t
        end
        local function flat(part, sub, layer)
            local t = tex(part, sub, layer)
            t:SetTexture(ns.FLAT)
            return t
        end
        -- four one-pixel lines round a region; inset below zero puts them outside it
        local function Lines(part, anchor, inset, sub, role, a, keep)
            for _, def in ipairs({ { "TOPLEFT", "TOPRIGHT", false }, { "BOTTOMLEFT", "BOTTOMRIGHT", false },
                                   { "TOPLEFT", "BOTTOMLEFT", true }, { "TOPRIGHT", "BOTTOMRIGHT", true } }) do
                local t = flat(part, sub)
                local function at(point)
                    local dx = point:find("LEFT") and inset or -inset
                    local dy = point:find("TOP") and -inset or inset
                    t:SetPoint(point, anchor, point, dx, dy)
                end
                at(def[1]); at(def[2])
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

        -- the pane hugs the words, whatever size the game made the bubble
        local fill = tex("fill", -6)
        holder.suiFillTex = fill                                  -- (14.5, idea 181: the name tab is kept within it)
        fill:SetPoint("TOPLEFT", str, "TOPLEFT", glass and -15 or -13, 9)
        fill:SetPoint("BOTTOMRIGHT", str, "BOTTOMRIGHT", glass and 12 or 13, -9)
        if round then ns:SliceTexture(fill, "round.tga") else fill:SetTexture(ns.FLAT) end
        ns:Paint(fill, "SetVertexColor", "window", alpha)
        local back = { fill }                                -- (14.0, bubble idea 95) what the background slider fades
        holder.suiBack = back
        local lt = ns.theme.light
        -- (14.0, bubble idea 68) a quest-giver's line on parchment (Media/bubble/parchment.tga, tools/bubble_parchment.py)
        local parch = tex("parchment", -4)
        parch:SetPoint("TOPLEFT", fill, "TOPLEFT", 1, -1)
        parch:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", -1, 1)
        ns:SliceTexture(parch, "bubble\\parchment.tga")
        parch:Hide()
        back[#back + 1] = parch
        holder.suiParchment = parch

        if glass then
            local shadow = tex("shadow", -8)                 -- the same shape in shadow, a little lower and wider
            shadow:SetPoint("TOPLEFT", fill, "TOPLEFT", -2, 0)
            shadow:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", 2, -4)
            if round then ns:SliceTexture(shadow, "round.tga") else shadow:SetTexture(ns.FLAT) end
            shadow:SetVertexColor(0, 0, 0, 0.34)
            back[#back + 1] = shadow
            holder.suiShadow = ns.BubbleShape() and shadow or nil   -- (14.0) with the shapes on, in the theme's color
            -- (13.0.2) No sheen and no lit top edge on a bubble: both were set in from the rounded
            -- corners, so they drew a lighter box inside the pane and the words looked boxed in. The
            -- pane, its rim, the accent bar, the tail and the name tab are the whole bubble.
            if round then
                local rim = tex("rim", -4)
                rim:SetAllPoints(fill)
                ns:SliceTexture(rim, "round_edge.tga")
                ns:Paint(rim, "SetVertexColor", "@border", 1)
                Chan(rim, "@border", 1)
            else
                local keep = {}
                Lines("rim", fill, 0, -4, "@border", 1, keep)
                for _, t in ipairs(keep) do Chan(t, "@border", 1) end
            end
            local bar = flat("accent", -3)                   -- a bar of the accent color, like a quoted line
            bar:SetWidth(2)
            bar:SetPoint("TOPLEFT", fill, "TOPLEFT", 6, -7)
            bar:SetPoint("BOTTOMLEFT", fill, "BOTTOMLEFT", 6, 7)
            ns:Paint(bar, "SetVertexColor", "@accent", 0.95)
            Chan(bar, "@accent", 0.95)
        elseif fam == "CELESTIAL" then
            -- a small piece of night sky: deeper toward the top, lit along its foot, a scatter of stars,
            -- one fine line with a soft glow inside it, and the small star at the top every Celestial window has
            local a, bg = ns.theme.accent, ns.theme.bg
            local sky = flat("sky", -5)
            sky:SetPoint("TOPLEFT", fill, "TOPLEFT", 1, -1)
            sky:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", -1, 1)
            Gradient(sky, math.min(1, bg[1] * 1.6 + a[1] * 0.05), math.min(1, bg[2] * 1.6 + a[2] * 0.05), math.min(1, bg[3] * 1.6 + a[3] * 0.05 + 0.012), 0, 0.9, 0.3)
            local horizon = tex("horizon", -4)
            horizon:SetTexture(ns.MEDIA .. "glow_up.tga")
            horizon:SetPoint("BOTTOMLEFT", fill, "BOTTOMLEFT", 1, 1)
            horizon:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", -1, 1)
            horizon:SetHeight(10)
            ns:Paint(horizon, "SetVertexColor", "@accent", 0.16)
            local stars = tex("stars", -4)
            stars:SetTexture(ns.MEDIA .. "stars.tga")
            stars:SetPoint("TOPLEFT", fill, "TOPLEFT", 1, -1)
            stars:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", -1, 1)
            stars:SetTexCoord(0.1, 0.45, 0.2, 0.32)           -- (a strip of the sky: the stars keep their size)
            ns:Paint(stars, "SetVertexColor", "@light", 0.35)
            holder.suiStars, holder.suiNight = stars, nil     -- (14.0, bubble idea 35) brighter at night
            back[#back + 1] = sky; back[#back + 1] = horizon
            Lines("outline", fill, -1, -7, "bg", 0.8)
            local keep = {}
            Lines("rim", fill, 0, -3, "@border", 1, keep)
            for _, t in ipairs(keep) do Chan(t, "@border", 1) end
            keep = {}
            Lines("glow", fill, 1, -3, "@accent", 0.10, keep)
            for _, t in ipairs(keep) do Chan(t, "@accent", 0.10) end
            local star = tex("star", 4, "BORDER")
            star:SetTexture(ns.MEDIA .. "sparkle.tga")
            star:SetSize(12, 12)
            star:SetPoint("CENTER", fill, "TOP", 0, 0)
            if star.SetBlendMode then star:SetBlendMode("ADD") end
            ns:Paint(star, "SetVertexColor", "@accent", 1)
        else
            Lines("outline", fill, -1, -7, "@rim", 0.95)     -- the dark line just outside the rim
            local grain = tex("grain", -5)
            grain:SetPoint("TOPLEFT", fill, "TOPLEFT", 1, -1)
            grain:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", -1, 1)
            if ns.SetMaterial then ns.SetMaterial(grain)        -- (14.0) the theme's own material
            elseif not pcall(grain.SetTexture, grain, ns.MEDIA .. "panel.tga", "REPEAT", "REPEAT") then
                grain:SetTexture(ns.MEDIA .. "panel.tga")
            end
            if grain.SetHorizTile then grain:SetHorizTile(true); grain:SetVertTile(true) end
            local g = ns.theme.grain
            grain:SetVertexColor(g[1], g[2], g[3], g[4] or 0.13)
            grains[grain] = true
            local light = flat("light", -4)                  -- lit from above
            light:SetPoint("TOPLEFT", fill, "TOPLEFT", 1, -1)
            light:SetPoint("TOPRIGHT", fill, "TOPRIGHT", -1, -1)
            light:SetHeight(12)
            Gradient(light, lt[1], lt[2], lt[3], 0, 0.14, 0.05)
            local shade = flat("shade", -4)                  -- and deeper toward the bottom
            shade:SetPoint("TOPLEFT", fill, "TOPLEFT", 1, -1)
            shade:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", -1, 1)
            Gradient(shade, 0, 0, 0, 0.30, 0, 0.08)
            back[#back + 1] = grain; back[#back + 1] = light; back[#back + 1] = shade
            local keep = {}
            Lines("rim", fill, 0, -3, "@border", 1, keep)
            for _, t in ipairs(keep) do Chan(t, "@border", 1) end
            for point, c in pairs({ TOPLEFT = { 0, 1, 0, 1, 1, -1 }, TOPRIGHT = { 1, 0, 0, 1, -1, -1 },
                                    BOTTOMLEFT = { 0, 1, 1, 0, 1, 1 }, BOTTOMRIGHT = { 1, 0, 1, 0, -1, 1 } }) do
                local t = tex("corner", 1, "BORDER")         -- the small brackets our fantasy panels wear
                t:SetTexture((ns.CornerArt and ns.CornerArt()) or (ns.MEDIA .. "corner.tga"))   -- (14.0: the theme's own corner piece)
                t:SetTexCoord(c[1], c[2], c[3], c[4])
                t:SetSize(9, 9)
                t:SetPoint(point, fill, point, c[5], c[6])
                ns:Paint(t, "SetVertexColor", "@accent", 1)
                Chan(t, "@accent", 1)
            end
        end

        -- (14.0, bubble ideas 54 to 57, 116) the family's own shape, and a soft shadow in the theme's color
        local shape = ns.BubbleShape()
        if shape and not glass then
            local sh = tex("themeShadow", -8)
            if ns.roundOK and sh.SetTextureSliceMargins then
                sh:SetTexture(ns.MEDIA .. "bubble\\shadow.tga")
                sh:SetTextureSliceMargins(20, 20, 20, 20)
                if sh.SetTextureSliceMode and Enum and Enum.UITextureSliceMode then sh:SetTextureSliceMode(Enum.UITextureSliceMode.Stretched) end
                sh:SetPoint("TOPLEFT", fill, "TOPLEFT", -13, 9)
                sh:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", 13, -17)
            else
                sh:SetTexture(ns.MEDIA .. "starcut\\halo.tga")      -- (a client that can't slice: a soft patch under the pane)
                sh:SetPoint("TOPLEFT", fill, "TOPLEFT", -12, 4)
                sh:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", 12, -14)
            end
            back[#back + 1] = sh
            holder.suiShadow = sh
        end
        if shape == "frost" and round then
            -- frost inside the rounded rim, brighter along the top. It follows the pane's own shape to the pixel
            -- (the art is cut from round.tga), so it draws no box round the words (see 13.0.2 above).
            local frost = tex("frost", -5)
            frost:SetAllPoints(fill)
            ns:SliceTexture(frost, "bubble\\frost.tga")
            ns:Paint(frost, "SetVertexColor", "@light", 0.22)
            back[#back + 1] = frost
        elseif shape == "starry" then
            for i = 1, 2 do                                  -- small stars along the top and the bottom edge
                local row = tex("starry", 2, "BORDER")
                if row.SetHorizTile and pcall(row.SetTexture, row, ns.MEDIA .. "bubble\\starry.tga", "REPEAT", "CLAMP") then
                    row:SetHorizTile(true)
                    row:SetHeight(8)
                    local edge = i == 1 and "TOP" or "BOTTOM"
                    row:SetPoint("LEFT", fill, edge .. "LEFT", i == 1 and 4 or 22, 0)
                    row:SetPoint("RIGHT", fill, edge .. "RIGHT", -4, 0)
                    if row.SetBlendMode then row:SetBlendMode("ADD") end
                    ns:Paint(row, "SetVertexColor", "@accent", 0.9)
                    Chan(row, "@accent", 0.9)
                else
                    row:Hide()
                end
            end
        elseif shape == "scroll" then
            -- a scroll: a rolled end at either side, each a top knob, a roll that stretches, and a bottom knob
            for side = 1, 2 do
                local u0, u1 = side == 1 and 0 or 1, side == 1 and 1 or 0
                local near, far = side == 1 and "LEFT" or "RIGHT", side == 1 and "RIGHT" or "LEFT"
                local dx = side == 1 and 1 or -1
                for layer, file in ipairs({ "scroll_fill.tga", "scroll.tga" }) do
                    local top, body, foot = tex("scroll", layer - 1), tex("scroll", layer - 1), tex("scroll", layer - 1)
                    for _, t in ipairs({ top, body, foot }) do t:SetTexture(ns.MEDIA .. "bubble\\" .. file) end
                    top:SetTexCoord(u0, u1, 0, 0.25); body:SetTexCoord(u0, u1, 0.25, 0.75); foot:SetTexCoord(u0, u1, 0.75, 1)
                    top:SetSize(9, 8); foot:SetSize(9, 8)
                    top:SetPoint("TOP" .. far, fill, "TOP" .. near, dx, 3)
                    foot:SetPoint("BOTTOM" .. far, fill, "BOTTOM" .. near, dx, -3)
                    body:SetPoint("TOPLEFT", top, "BOTTOMLEFT", 0, 0)
                    body:SetPoint("BOTTOMRIGHT", foot, "TOPRIGHT", 0, 0)
                    for _, t in ipairs({ top, body, foot }) do
                        if layer == 1 then ns:Paint(t, "SetVertexColor", "window", 1); back[#back + 1] = t
                        else ns:Paint(t, "SetVertexColor", "@border", 1); Chan(t, "@border", 1) end
                    end
                end
            end
        end
        -- (14.0, bubble idea 118) high contrast: a second rim line inside the first
        local hcRim = {}
        Lines("rim2", fill, glass and 3 or 2, -3, "@border", 1, hcRim)
        for _, t in ipairs(hcRim) do Chan(t, "@border", 1); t:Hide() end
        holder.suiHC = hcRim
        -- (14.0, bubble ideas 66 and 67) a boss's line or a raid warning: an outer line and a barbed piece on each corner
        local bossParts = {}
        Lines("bossLine", fill, -4, -7, "@border", 0.9, bossParts)
        for _, t in ipairs(bossParts) do Chan(t, "@border", 0.9) end
        for point, c in pairs({ TOPLEFT = { 0, 1, 0, 1, -8, 8 }, TOPRIGHT = { 1, 0, 0, 1, 8, 8 },
                                BOTTOMLEFT = { 0, 1, 1, 0, -8, -8 }, BOTTOMRIGHT = { 1, 0, 1, 0, 8, -8 } }) do
            local t = tex("bossCorner", 3, "BORDER")
            t:SetTexture(ns.MEDIA .. "bubble\\boss.tga")
            t:SetTexCoord(c[1], c[2], c[3], c[4])
            t:SetSize(20, 20)
            t:SetPoint(point, fill, point, c[5], c[6])
            ns:Paint(t, "SetVertexColor", "@accent", 1)
            Chan(t, "@accent", 1)
            bossParts[#bossParts + 1] = t
        end
        for _, t in ipairs(bossParts) do t:Hide() end
        holder.suiBossParts = bossParts
        -- small marks on the corners, each on a round patch of the pane's color so the rim does not cut through it:
        -- an emote's picture (top right, idea 91), a holiday theme's mark (bottom right, idea 58)
        local function Badge(part, file, point, x, y, chanToo)
            local patch = tex(part .. "Back", 6, "BORDER")
            patch:SetTexture(ns.MEDIA .. "dot.tga")
            patch:SetSize(18, 18)
            patch:SetPoint("CENTER", fill, point, x, y)
            ns:Paint(patch, "SetVertexColor", "window", 1)
            local pic = tex(part, 7, "BORDER")
            pic:SetTexture(ns.MEDIA .. "bubble\\" .. file)
            pic:SetSize(14, 14)
            pic:SetPoint("CENTER", patch, "CENTER", 0, 0)
            ns:Paint(pic, "SetVertexColor", "@accent", 1)
            if chanToo then Chan(pic, "@accent", 1) end
            pic:Hide(); patch:Hide()
            return { pic, patch }
        end
        holder.suiEmote = Badge("emoteIcon", "emotes.tga", "TOPRIGHT", -3, 1, true)
        holder.suiSeason = Badge("seasonMark", "season.tga", "BOTTOMRIGHT", -3, 1, false)
        -- (14.0, bubble idea 106) a glint on the bubble of the one you have targeted
        local tg = tex("targetGlint", 7, "BORDER")
        tg:SetTexture(ns.MEDIA .. "sparkle.tga")
        tg:SetSize(20, 20)
        tg:SetPoint("CENTER", fill, "TOPLEFT", 1, -1)
        if tg.SetBlendMode then tg:SetBlendMode("ADD") end
        ns:Paint(tg, "SetVertexColor", "@accent", 1)
        tg:Hide()
        holder.suiTarget, holder.suiTargetPulse = tg, nil
        if tg.CreateAnimationGroup then
            local ok, pulse = pcall(tg.CreateAnimationGroup, tg)
            if ok and pulse then
                local a = pulse:CreateAnimation("Alpha"); a:SetFromAlpha(1); a:SetToAlpha(0.4); a:SetDuration(0.9)
                if a.SetSmoothing then a:SetSmoothing("IN_OUT") end
                if pulse.SetLooping then pulse:SetLooping("BOUNCE") end
                holder.suiTargetPulse = pulse
            end
        end

        -- (14.0, bubble ideas 22 and 40) a question: a small glint on the lower corner; an epic or legendary item: a
        -- sparkle on the rim in its quality color
        local ask = tex("askGlint", 7, "BORDER")
        ask:SetTexture(ns.MEDIA .. "sparkle.tga")
        ask:SetSize(16, 16)
        ask:SetPoint("CENTER", fill, "BOTTOMLEFT", 2, 2)
        if ask.SetBlendMode then ask:SetBlendMode("ADD") end
        ns:Paint(ask, "SetVertexColor", "@accent", 0.9)
        ask:Hide()
        local gem = tex("treasure", 7, "BORDER")
        gem:SetTexture(ns.MEDIA .. "sparkle.tga")
        gem:SetSize(22, 22)
        gem:SetPoint("CENTER", fill, "RIGHT", 0, 0)
        if gem.SetBlendMode then gem:SetBlendMode("ADD") end
        gem:Hide()
        holder.suiAsk, holder.suiTreasure = ask, gem

        -- (13.5.23) a soft glow round the pane, in the channel's color (none for a plain say)
        local halo = tex("halo", -8)
        halo:SetTexture(ns.MEDIA .. "starcut\\halo.tga")
        halo:SetPoint("TOPLEFT", fill, "TOPLEFT", -10, 10)
        halo:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", 10, -10)
        if halo.SetBlendMode then halo:SetBlendMode("ADD") end
        halo:Hide()
        holder.suiHalo = halo
        local ownBar = tex("ownBar", 4, "BORDER")                 -- (14.0) your own bubble: a bar in the accent on its right
        ownBar:SetTexture(ns.FLAT)
        ownBar:SetPoint("TOPRIGHT", fill, "TOPRIGHT", -1, -3)
        ownBar:SetPoint("BOTTOMRIGHT", fill, "BOTTOMRIGHT", -1, 3)
        ownBar:SetWidth(3)
        ns:Paint(ownBar, "SetVertexColor", "@accent", 0.9)
        ownBar:Hide()
        holder.suiOwnBar = ownBar
        if halo.CreateAnimationGroup then                     -- (14.0) the pulse when your name is said
            local ok, pulse = pcall(halo.CreateAnimationGroup, halo)
            if ok and pulse then
                local a = pulse:CreateAnimation("Alpha"); a:SetFromAlpha(1); a:SetToAlpha(0.35); a:SetDuration(0.7)
                if a.SetSmoothing then a:SetSmoothing("IN_OUT") end
                if pulse.SetLooping then pulse:SetLooping("BOUNCE") end
                holder.suiNamePulse = pulse
            end
        end

        -- (13.5.23) under Starcut, a small cut gem on each corner
        local gems = {}
        for _, point in ipairs({ "TOPLEFT", "TOPRIGHT", "BOTTOMLEFT", "BOTTOMRIGHT" }) do
            local ge = tex("gemEdge", 4, "BORDER")             -- (14.5) a dark edge under it, on a pale pane or a near-white gem
            ge:SetTexture(ns.MEDIA .. "starcut\\gem.tga")
            ge:SetSize(10, 10)
            ge:SetPoint("CENTER", fill, point, 0, 0)
            ge:SetVertexColor(0.06, 0.05, 0.05, 0)
            local g = tex("gem", 5, "BORDER")
            g:SetTexture(ns.MEDIA .. "starcut\\gem.tga")       -- (14.0: a cut gem with its facets, smaller; a flat diamond read as a blob)
            g:SetSize(7, 7)
            g:SetPoint("CENTER", fill, point, 0, 0)
            ns:Paint(g, "SetVertexColor", "@accent", 1)
            Chan(g, "@accent", 1, ge)
            gems[#gems + 1] = g
            gems[#gems + 1] = ge
        end
        holder.suiGems = gems

        -- The tail. A short strip in the pane's color hides the rim where the tail joins, so the
        -- outline runs round the pane and the tail as one shape.
        local drop = glass and 0 or -1
        local joint = flat("joint", -2)
        joint:SetSize(12, glass and 2 or 3)
        joint:SetPoint("BOTTOM", fill, "BOTTOM", 0, drop)
        ns:Paint(joint, "SetVertexColor", "window", 1)
        local tail = tex("tail", -2)
        tail:SetTexture(ns.MEDIA .. "tail.tga")
        tail:SetSize(14, 8)
        tail:SetPoint("TOP", fill, "BOTTOM", 0, drop)
        ns:Paint(tail, "SetVertexColor", "window", alpha)
        back[#back + 1] = joint; back[#back + 1] = tail
        local tailEdge = tex("tailEdge", -1)
        tailEdge:SetTexture(ns.MEDIA .. "tail_edge.tga")
        tailEdge:SetAllPoints(tail)
        ns:Paint(tailEdge, "SetVertexColor", "@border", 1)
        Chan(tailEdge, "@border", 1)
        local tailParts = { joint, tail, tailEdge }
        holder.suiTail = tailParts
        -- (14.0, bubble idea 59) an emote: three dots in place of the tail, as on a thought
        local think = tex("think", -2)
        think:SetTexture(ns.MEDIA .. "bubble\\think.tga")
        think:SetSize(18, 18)
        think:SetPoint("TOP", fill, "BOTTOM", -2, -2)
        ns:Paint(think, "SetVertexColor", "window", alpha)
        back[#back + 1] = think
        local thinkEdge = tex("thinkEdge", -1)
        thinkEdge:SetTexture(ns.MEDIA .. "bubble\\think_edge.tga")
        thinkEdge:SetAllPoints(think)
        ns:Paint(thinkEdge, "SetVertexColor", "@border", 1)
        Chan(thinkEdge, "@border", 1)
        think:Hide(); thinkEdge:Hide()
        holder.suiThink = { think, thinkEdge }
        if not glass and fam ~= "CELESTIAL" then                  -- (13.5.23) Fantasy: a seal where the tail joins
            local sealEdge = tex("sealEdge", 5, "BORDER")      -- (14.5) a dark edge under it, as the gems have
            sealEdge:SetTexture(ns.MEDIA .. "wax_seal.tga")
            sealEdge:SetSize(15, 15)
            sealEdge:SetPoint("CENTER", fill, "BOTTOM", 0, drop - 1)
            sealEdge:SetVertexColor(0.06, 0.05, 0.05, 0)
            local seal = tex("seal", 6, "BORDER")
            seal:SetTexture(ns.MEDIA .. "wax_seal.tga")          -- (14.0: a wax seal, not a flat dot)
            seal:SetSize(12, 12)
            seal:SetPoint("CENTER", fill, "BOTTOM", 0, drop - 1)
            ns:Paint(seal, "SetVertexColor", "@accent", 1)
            Chan(seal, "@accent", 1, sealEdge)
            tailParts[#tailParts + 1] = sealEdge
            tailParts[#tailParts + 1] = seal
        end

        -- The speaker's name, on a tab of its own: a floating chip on glass, attached on fantasy.
        local name = holder:CreateFontString(nil, "OVERLAY")
        ns:Font(name, 11, true)
        name:SetPoint("BOTTOMLEFT", fill, "TOPLEFT", (glass and 13 or 11) + 15, glass and 7 or 4)
        if name.SetWordWrap then name:SetWordWrap(false) end     -- (14.5, idea 181: cut short with "...", never a second line)
        holder.suiNameInset, holder.suiTabKey = (glass and 13 or 11) + 15, nil
        local mark = holder:CreateTexture(nil, "OVERLAY")       -- (13.5.23) the speaker's class
        mark.sui, mark.part = true, "mark"
        parts[#parts + 1] = mark
        mark:SetSize(13, 13)
        mark:SetPoint("RIGHT", name, "LEFT", -3, 0)
        holder.suiMark = mark
        local tabParts = {}
        local tab = tex("tab", 2)
        tab:SetPoint("TOPLEFT", mark, "TOPLEFT", -6, 3)
        tab:SetPoint("BOTTOM", name, "BOTTOM", 0, -3)
        tab:SetPoint("RIGHT", name, "RIGHT", 7, 0)
        if round then ns:SliceTexture(tab, "round.tga") else tab:SetTexture(ns.FLAT) end
        ns:Paint(tab, "SetVertexColor", "window", alpha)
        tabParts[1] = tab
        back[#back + 1] = tab
        if round then
            local tabRim = tex("tabRim", 3)
            tabRim:SetAllPoints(tab)
            ns:SliceTexture(tabRim, "round_edge.tga")
            ns:Paint(tabRim, "SetVertexColor", "@border", 1)
            tabParts[#tabParts + 1] = tabRim
            Chan(tabRim, "@border", 1)
        else
            if not glass then Lines("tabOutline", tab, -1, 1, "@rim", 0.95, tabParts) end
            local keep = {}
            Lines("tabRim", tab, 0, 3, "@border", 1, keep)
            for _, t in ipairs(keep) do tabParts[#tabParts + 1] = t; Chan(t, "@border", 1) end
        end
        local glint = tex("glint", 6, "BORDER")                    -- (13.5.23) Starcut: a glint on the tab
        glint:SetTexture(ns.MEDIA .. "sparkle.tga")
        glint:SetSize(11, 11)
        glint:SetPoint("CENTER", tab, "TOPRIGHT", -2, -1)
        if glint.SetBlendMode then glint:SetBlendMode("ADD") end
        ns:Paint(glint, "SetVertexColor", "@accent", 1)
        holder.suiGlint = glint
        holder.suiName, holder.suiTab, holder.suiString, holder.suiChan = name, tabParts, str, chan
        local edge = flat("factionEdge", 5, "BORDER")                 -- (14.0, bubble ideas 39 and 113) the other faction
        edge:SetHeight(2)
        edge:SetPoint("BOTTOMLEFT", tab, "BOTTOMLEFT", 3, 1)
        edge:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -3, 1)
        edge:Hide()
        holder.suiFaction = edge

        -- (13.5.23) a new bubble pops in; a yell gives a small shake
        if holder.CreateAnimationGroup and not holder.suiPop then    -- (once: these stay when the look is drawn again)
            local ok, pop = pcall(holder.CreateAnimationGroup, holder)
            if ok and pop then
                local a = pop:CreateAnimation("Alpha"); a:SetFromAlpha(0); a:SetToAlpha(1); a:SetDuration(0.16)
                local sc = pop:CreateAnimation("Scale")
                if sc.SetScaleFrom then sc:SetScaleFrom(0.9, 0.9); sc:SetScaleTo(1, 1) else sc:SetScale(1.1, 1.1) end
                sc:SetOrigin("BOTTOM", 0, 0); sc:SetDuration(0.16); if sc.SetSmoothing then sc:SetSmoothing("OUT") end
                holder.suiPop = pop
            end
            local ok2, shake = pcall(holder.CreateAnimationGroup, holder)
            if ok2 and shake then
                for i, dx in ipairs({ 3, -6, 5, -4, 2 }) do
                    local t = shake:CreateAnimation("Translation")
                    t:SetOffset(dx, 0); t:SetDuration(0.045); t:SetOrder(i)
                end
                holder.suiShake = shake
            end
            local ok3, hop = pcall(holder.CreateAnimationGroup, holder)    -- (14.0, bubble idea 22) a laugh: a small bounce
            if ok3 and hop then
                for i, dy in ipairs({ 4, -4, 3, -3 }) do
                    local t = hop:CreateAnimation("Translation")
                    t:SetOffset(0, dy); t:SetDuration(0.09); t:SetOrder(i)
                    if t.SetSmoothing then t:SetSmoothing(dy > 0 and "OUT" or "IN") end
                end
                holder.suiHop = hop
            end
        end
    end

    local anyHidden = false                                 -- (14.0) a bubble on screen is hidden by us right now
    local function Style(bubble, resolvedHolder)
        if type(bubble) ~= "table" or (bubble.IsForbidden and bubble:IsForbidden()) then return end
        local holder = resolvedHolder or (bubble.GetChildren and bubble:GetChildren())        -- newer clients keep the art on a child frame
        if type(holder) ~= "table" or not holder.GetRegions then holder = bubble end
        if holder.IsForbidden and holder:IsForbidden() then return end
        local str = holder.suiString or FindString(holder)
        if not str then return end

        -- (14.0) dressed once, and again only when the theme's family, the rounding or the shapes switch changed
        local shapes, canRound = ns.BubbleShape() or false, ns:CanRound()
        local fam = ns.BubbleStyle()
        if not holder.suiBubble or holder.suiStyle ~= fam or holder.suiRoundOn ~= canRound or holder.suiShapes ~= shapes then
            Dress(holder, str)
            holder.suiStyle, holder.suiRoundOn, holder.suiShapes = fam, canRound, shapes
        end
        local preview = holder.suiPreview == true            -- (14.0) the settings window's own bubble: never hidden or faded
        ns:StripArt(holder)                                 -- Blizzard's bubble and tail (ours are tagged and kept)
        local size = tonumber(ns.db.bubbleFont) or 13
        local okT, said = pcall(str.GetText, str)
        local heard = okT and type(said) == "string" and not ns:IsSecret(said) and recent[said] or nil
        local boss = heard and heard.kind == "MONSTER_YELL" and ns.db.bubbleBossBig ~= false or false
        local yell = heard and heard.kind == "YELL" and ns.db.bubbleBossBig ~= false or false   -- (14.0, bubble idea 11) a yell: a size up
        local family = okT and type(said) == "string" and not ns:IsSecret(said) and NeedsFamily(said) or false
        local outline = ns.db.bubbleOutline == true                 -- (14.0, bubble idea 94) an outline round the letters
        local story = heard and EMOTE[heard.kind] == true and ns.BubbleRoleplayOn and ns.BubbleRoleplayOn() or false   -- (14.0, idea 21) narration
        if holder.suiFontSize ~= size or holder.suiFontScale ~= ns.fontScale or holder.suiBoss ~= boss or holder.suiFamilyOn ~= family or holder.suiYell ~= yell
           or holder.suiOutline ~= outline or holder.suiStory ~= story or holder.suiFontGen ~= themeGen then    -- (only when it changed: this runs ten times a second)
            holder.suiFontSize, holder.suiFontScale, holder.suiBoss, holder.suiFamilyOn, holder.suiYell = size, ns.fontScale, boss, family, yell
            holder.suiOutline, holder.suiStory, holder.suiFontGen = outline, story, themeGen
            holder.suiParchShown = nil                                  -- (the parchment's dark words and pale shadow are set again)
            if holder.suiName then ns:Font(holder.suiName, math.max(11, size - 2), true) end   -- (14.0, bubble idea 37) the tab grows with the words
            if family then
                ns:Font(str, size)
                ns:LanguageFont(str, "koKR")                    -- (any code with its own face: the family is used, every alphabet in it)
            else
                if rawget(str, "suiFamily") or rawget(str, "suiFixedFont") then ns:LanguageFont(str, nil) end
                if boss then ns:Font(str, size + 3, true)          -- (14.0) a boss's yell: bigger, in the heading face
                elseif yell then ns:Font(str, size + 2)
                elseif story then ns:Font(str, size, true)        -- (14.0, idea 21) roleplay: an emote told in the heading face
                else ns:Font(str, size) end
            end
            if outline and str.GetFont then
                local okF, face, fsize = pcall(str.GetFont, str)
                if okF and type(face) == "string" and type(fsize) == "number" then
                    pcall(str.SetFont, str, face, fsize, ns.db.textOutline == "thick" and "THICKOUTLINE" or "OUTLINE")
                end
            end
        end

        -- (13.5.23) what is said: a new line pops in (a yell shakes); letters the fonts can't draw go
        local ok, text = pcall(str.GetText, str)
        local who, newLine
        if ok and type(text) == "string" and not ns:IsSecret(text) then
            who = recent[text]
            if text ~= holder.suiText then                   -- (a new line, or the game reused the bubble)
                local clean = Drawable(text)
                local quiet = who and who.again and ns.db.bubbleQuietRepeats ~= false
                if quiet then clean = Quiet(clean ~= "" and clean or text) end
                holder.suiQuiet = quiet
                clean = ns.BubbleFold(clean ~= "" and clean or text)          -- (14.0, bubble ideas 33, 46, 97) links and walls of text
                if ns.db.bubbleMarkers ~= false then clean = Markers(clean ~= "" and clean or text) end
                holder.suiOOC = false
                if ns.BubbleRoleplayOn and ns.BubbleRoleplayOn() then   -- (14.0, bubble idea 21) roleplay: OOC in (( )) dimmed
                    local rp, all = ns.BubbleRoleplayText(clean ~= "" and clean or text)
                    clean, holder.suiOOC = rp, all
                end
                local base = clean ~= "" and clean or text       -- (14.0) what the bubble says, before any coloring
                local lit, mine = LightName(clean ~= "" and clean or text)
                if mine then clean = lit end
                -- (14.0, bubble idea 45) your chat keyword alerts light the words and the glow
                local hit = 0
                if ns.db.chatKeywords and ns.db.bubbleKeywords ~= false and ns.SavedList and ns.HighlightWords then
                    local words = ns:SavedList("keywords")
                    if #words > 0 then
                        local out, n = ns.HighlightWords(clean ~= "" and clean or text, words)
                        if n > 0 then clean, hit = out, n end
                    end
                end
                holder.suiKeyword = hit > 0
                holder.suiCall = ns.db.bubbleCalls ~= false and IsCall(Drawable(text)) and InBattleground() or false
                if holder.suiCall and holder.suiShake and Moves() then pcall(holder.suiShake.Play, holder.suiShake) end
                local hint = ns.BubbleShorthand(base)                -- (14.0, bubble idea 44) "(WTS: want to sell)"
                if hint then clean = (clean ~= "" and clean or base) .. " " .. hint end
                holder.suiMood = ns.BubbleMood(base)                 -- (14.0, bubble ideas 22 and 40) mood and treasure
                local tq, tr, tg, tb = ns.BubbleTreasure(text)
                holder.suiTreasureRGB = tq and { tr, tg, tb } or nil
                holder.suiRaw, holder.suiSeenAt, holder.suiWords = text, GetTime(), ns.BubblePlainText(base):lower()
                holder.suiSpeaker = who and who.name or nil
                holder.suiNpc = who and type(who.kind) == "string" and who.kind:find("^MONSTER") ~= nil or false
                if who and who.again and ns.db.bubbleRepeatCount ~= false then   -- (14.0, bubble idea 98) "x3"
                    clean = RepeatMark(clean ~= "" and clean or base, who.count)
                end
                if clean ~= text and clean ~= "" then
                    if who then Remember(clean, who) end
                    pcall(str.SetText, str, clean)
                    text = clean
                end
                holder.suiMine = mine
                holder.suiText = text
                newLine = true
                if who and not preview and not holder.suiQuiet and not holder.suiOOC and ns.BubbleSpeakLine and not HideReason() and not Hidden(who) then
                    ns.BubbleSpeakLine(who.name, base, who.kind)       -- (14.0, bubble idea 119) read aloud, with spoken alerts on
                end
                if who and not who.looked and not preview then      -- (14.0, bubble ideas 26, 39, 109-113) the speaker in view
                    who.looked = true
                    if ns.db.bubblePortraits == true or ns.db.bubbleClassName == true or ns.db.bubbleLanguage ~= false then
                        local unit = ns.BubbleUnitFor(who.name)
                        if unit then
                            local info = ns.BubbleSpeakerInfo(unit)
                            who.unit, who.level, who.guild, who.faction, who.grouped = unit, info.level, info.guild, info.faction, info.grouped
                        end
                    end
                end
                if who and holder.suiNpc and who.quest == nil then who.quest = ns.BubbleQuestFor(who.name) or false end   -- (14.0, idea 15)
                holder.suiPortraitText = nil
                if who and who.unit and ns.db.bubblePortraits == true and holder.suiMark and type(SetPortraitTexture) == "function" then
                    ns:Unpaint(holder.suiMark, "SetVertexColor")
                    if pcall(SetPortraitTexture, holder.suiMark, who.unit) then
                        pcall(holder.suiMark.SetTexCoord, holder.suiMark, 0.15, 0.85, 0.15, 0.85)
                        pcall(holder.suiMark.SetVertexColor, holder.suiMark, 1, 1, 1)
                        holder.suiPortraitText = text
                    end
                end
                if holder.suiMood == "laugh" and holder.suiHop and Moves() then pcall(holder.suiHop.Play, holder.suiHop) end
                holder.suiGen = nil                               -- (the game may have colored the words again)
                if Moves() then                                  -- (14.0, bubble idea 107: the reduce-motion setting too)
                    if holder.suiPop then pcall(holder.suiPop.Play, holder.suiPop) end
                    local k = who and who.kind
                    if holder.suiShake and (k == "YELL" or k == "MONSTER_YELL") then pcall(holder.suiShake.Play, holder.suiShake) end
                end
            end
            if who and GetTime() - who.at >= 20 then who = nil end
        end

        -- (14.0, bubble idea 16) in a fight, all but boss yells and your group's lines step back
        local k = who and who.kind
        local keep = GROUP[k] == true
        local fight = not preview and ns.db.bubbleCombatQuiet ~= false and not keep and ns.Yes(UnitAffectingCombat and UnitAffectingCombat("player"))
        -- (14.0) hidden altogether: the command, quiet mode, a hide switch, muted, ignored, a whisper while streaming
        local goneOwn = not preview and (HideReason() ~= nil or Hidden(who))
        holder.suiGoneOwn = goneOwn
        local gone = goneOwn or (not preview and rawget(holder, "suiOver") == true)   -- (14.0, bubble idea 76) over the limit
        local middle = fight and OverMiddle(holder)                   -- (14.0, bubble idea 79) in a fight, the middle stays clear
        local soft = EMOTE[k] == true and ns.db.bubbleEmoteSoft ~= false       -- (14.0, bubble idea 60) an emote: softer
        -- (14.0, bubble ideas 61, 69 and 21) dimmed: a whisper, a merchant you have opened, a line wholly out of character
        if who and who.vendor == nil then who.vendor = (k == "MONSTER_SAY" or k == "MONSTER_YELL") and ns.BubbleIsVendor and ns.BubbleIsVendor(who.name) or false end
        local vendor = who and who.vendor and ns.db.bubbleVendorQuiet ~= false or false
        local dim = (vendor and 0.55) or (holder.suiOOC and 0.6) or (ns.BubbleIsWhisper(k) and 0.7) or nil
        local want = (gone and 0) or (middle and 0.15) or (fight and 0.4) or (holder.suiQuiet and 0.6) or dim or (soft and 0.85) or 1
        local hc = ns.BubbleHighContrast()                    -- (14.0, bubble idea 118) high contrast: nothing fades far, the pane is solid
        if hc and not gone then want = math.max(want, 0.85) end
        if gone then anyHidden = true end
        -- (14.0, bubble ideas 129 and 130) a yell or a boss's line that just appeared: the sound pack's soft call
        if newLine and not gone and not holder.suiQuiet and ns.BubbleSoundDue(k) and ns.PlayPackSound then ns.PlayPackSound("yell") end
        local backA = hc and 1 or ns.BubbleBackAlpha()        -- (14.0, bubble idea 95) the pane as solid as you set it
        if holder.suiBackAlpha ~= backA then
            holder.suiBackAlpha = backA
            for _, t in ipairs(holder.suiBack or {}) do pcall(t.SetAlpha, t, backA) end
        end
        -- (14.0, bubble idea 5) your own bubbles: an accent bar along the right side
        local me = UnitName and UnitName("player")
        local own = ns.db.bubbleOwnBar ~= false and who and type(me) == "string" and not ns:IsSecret(me) and who.name == me or false
        if holder.suiOwnBar and holder.suiOwnShown ~= own then holder.suiOwnShown = own; holder.suiOwnBar:SetShown(own) end
        if holder.suiAlphaWant ~= want then holder.suiAlphaWant = want; pcall(holder.SetAlpha, holder, want) end
        SetClickable(holder, altDown and ns.db.bubbleClicks == true and not preview and want > 0)   -- (14.0, bubble ideas 10, 85-89)
        -- (14.0, bubble ideas 66 and 67) a boss's line, or a raid warning: the barbed frame
        local grand = boss or (k == "RAID_WARNING" and ns.db.bubbleBossBig ~= false)
        if holder.suiBossShown ~= grand then
            holder.suiBossShown = grand
            for _, t in ipairs(holder.suiBossParts or {}) do t:SetShown(grand) end
        end
        -- (14.0, bubble ideas 59 and 91) an emote: dots for a tail, and its small picture
        local icons = ns.db.bubbleEmoteIcons ~= false
        local thought = icons and EMOTE[k] == true
        if holder.suiThinkShown ~= thought then
            holder.suiThinkShown = thought
            for _, t in ipairs(holder.suiThink or {}) do t:SetShown(thought) end
            for _, t in ipairs(holder.suiTail or {}) do t:SetShown(not thought) end
        end
        local pic = icons and who and tonumber(who.emote) or false
        if holder.suiEmoteShown ~= pic then
            holder.suiEmoteShown = pic
            local e = holder.suiEmote
            if e then
                if pic then pcall(e[1].SetTexCoord, e[1], (pic - 1) / 8, pic / 8, 0, 1) end
                for _, t in ipairs(e) do t:SetShown(pic and true or false) end
            end
        end
        -- (14.0, bubble idea 106) the one you have targeted: a glint on the corner
        local aimed = ns.db.bubbleTarget ~= false and who and (who.target == true or ns.BubbleIsTarget(who.name)) or false
        if holder.suiTargetShown ~= aimed then
            holder.suiTargetShown = aimed
            if holder.suiTarget then holder.suiTarget:SetShown(aimed) end
            local pulse = holder.suiTargetPulse
            if pulse then
                if aimed and Moves() then pcall(pulse.Play, pulse) else pcall(pulse.Stop, pulse) end
            end
        end
        if holder.suiHCShown ~= hc then
            holder.suiHCShown = hc
            holder.suiGen = nil                                  -- (the glows' colors follow)
        end
        local rim2 = hc or holder.suiMood == "loud"              -- (14.0, bubble idea 22) "!": the bolder rim as well
        if holder.suiRim2Shown ~= rim2 then
            holder.suiRim2Shown = rim2
            for _, t in ipairs(holder.suiHC or {}) do t:SetShown(rim2) end
        end
        local mood, tq = holder.suiMood or false, holder.suiTreasureRGB or false
        if holder.suiMoodShown ~= mood or holder.suiTreasureShown ~= tq then
            holder.suiMoodShown, holder.suiTreasureShown = mood, tq
            if holder.suiAsk then holder.suiAsk:SetShown(mood == "ask") end
            local g = holder.suiTreasure
            if g then
                if tq then g:SetVertexColor(tq[1], tq[2], tq[3], 1); g:Show() else g:Hide() end
            end
        end
        if holder.suiStars then                                  -- (14.0, bubble idea 35) Celestial: brighter at night
            local night = ns.BubbleNight()
            if holder.suiNight ~= night then holder.suiNight = night; pcall(holder.suiStars.SetAlpha, holder.suiStars, night and 1 or 0.6) end
        end

        -- (14.0, bubble idea 34) a boss yell that names you: a red flash and the raid warning sound, once
        if holder.suiMine and k == "MONSTER_YELL" and holder.suiWarned ~= holder.suiText then
            holder.suiWarned = holder.suiText
            holder.suiBossNamed = true
            if PlaySound then pcall(PlaySound, (SOUNDKIT and SOUNDKIT.RAID_WARNING) or 8959, "Master") end
        elseif not holder.suiMine then
            holder.suiBossNamed = nil
        end

        -- the words in the theme's light text; the kind of speech in the rim, tail and glow
        local kind = who and who.kind or nil
        local mineLook = holder.suiMine and (holder.suiBossNamed and "boss" or "me")
            or (holder.suiCall and "call") or (holder.suiKeyword and "keyword") or nil
        local questOn = who and who.quest and not vendor and ns.db.bubbleQuest ~= false and true or false       -- (14.0, bubble idea 15) an NPC of one of your quests
        local seasonWant = (who and ns.BubbleHolidayNPC(who.name, who.kind)) or ns.BubbleSeason() or false   -- (14.0, ideas 47 and 58)
        if holder.suiKind ~= kind or holder.suiGen ~= themeGen or holder.suiStarcut ~= ns.StarcutOn() or holder.suiMineShown ~= mineLook or holder.suiSoft ~= soft
           or holder.suiQuestShown ~= questOn or holder.suiSeasonShown ~= seasonWant or holder.suiVendorShown ~= vendor or holder.suiParchShown ~= questOn then
            holder.suiVendorShown = vendor
            holder.suiKind, holder.suiGen, holder.suiStarcut, holder.suiMineShown, holder.suiSoft = kind, themeGen, ns.StarcutOn(), mineLook, soft
            holder.suiQuestShown, holder.suiSeasonShown = questOn, seasonWant
            local tr, tg, tb = RoleRGB("text")
            local cr, cg, cb = KindColor(kind)
            if questOn and (kind == "MONSTER_SAY" or not cr) then cr, cg, cb = ns.BubbleQuestRGB(who.quest) end
            if soft then tr, tg, tb = ns.BubbleEmoteRGB(tr, tg, tb, cr, cg, cb) end   -- (14.0) an emote's words lean to its color
            if vendor then cr, cg, cb = nil, nil, nil end         -- (14.0, bubble idea 69) a merchant: no glow, the plain rim
            -- (14.0, bubble idea 68) a quest-giver: parchment, tinted from the theme's light toward old paper, dark words on it
            local parch = holder.suiParchment
            holder.suiParchShown = questOn
            if parch then
                if questOn then
                    local l = ns.theme.light or { 1, 1, 1 }
                    parch:SetVertexColor(0.93 * 0.8 + l[1] * 0.2, 0.86 * 0.8 + l[2] * 0.2, 0.68 * 0.8 + l[3] * 0.2, 0.95)
                    parch:Show()
                    tr, tg, tb = ns.BubbleParchmentInk()
                    pcall(str.SetShadowColor, str, 1, 0.96, 0.85, 0.35)
                    holder.suiParchInk = true
                else
                    parch:Hide()
                    if holder.suiParchInk then holder.suiParchInk = nil; holder.suiFontSize = nil end   -- (the usual shadow comes back with the font)
                end
            end
            pcall(str.SetTextColor, str, tr, tg, tb)
            local gr, gg, gb = RoleRGB("window")                -- (14.5) the pane the gems and the seal sit on
            if parch and questOn then
                local l = ns.theme.light or { 1, 1, 1 }
                gr, gg, gb = 0.93 * 0.8 + l[1] * 0.2, 0.86 * 0.8 + l[2] * 0.2, 0.68 * 0.8 + l[3] * 0.2
            end
            for _, c in ipairs(holder.suiChan or {}) do
                local r, g, b = cr, cg, cb
                if not r then r, g, b = RoleRGB(c.role) end
                if c.edge then
                    local ea
                    r, g, b, ea = ns.BubbleMarkLook(r, g, b, gr, gg, gb)
                    pcall(c.edge.SetVertexColor, c.edge, 0.06, 0.05, 0.05, ea or 0)
                end
                if not c.edge or r ~= nil then pcall(c.t.SetVertexColor, c.t, r, g, b, c.a) end
            end
            local halo = holder.suiHalo
            if halo then
                if holder.suiMine then                         -- (14.0) your name: the glow in your accent, pulsing (red when a boss says it)
                    local a = holder.suiBossNamed and { ns.BubbleSignalRGB("bad", 1, 0.15, 0.1) } or ns.theme.accent
                    halo:SetVertexColor(a[1], a[2], a[3], holder.suiBossNamed and 0.9 or 0.7); halo:Show()
                    if holder.suiNamePulse and Moves() then pcall(holder.suiNamePulse.Play, holder.suiNamePulse) end
                elseif mineLook == "call" or mineLook == "keyword" then   -- (14.0) a battleground call, or one of your keywords
                    local hr, hg, hb = ns.BubbleSignalRGB(mineLook == "call" and "warn" or "good", mineLook == "call" and 1 or 0.4, mineLook == "call" and 0.35 or 1, mineLook == "call" and 0.1 or 0.6)
                    halo:SetVertexColor(hr, hg, hb, mineLook == "call" and 0.85 or 0.6)
                    halo:Show()
                    if holder.suiNamePulse and Moves() then pcall(holder.suiNamePulse.Play, holder.suiNamePulse) end
                else
                    if holder.suiNamePulse then pcall(holder.suiNamePulse.Stop, holder.suiNamePulse) end
                    local warn = kind == "RAID_WARNING"            -- (14.0, bubble idea 105) a raid warning: a stronger glow that pulses
                    if cr then halo:SetVertexColor(cr, cg, cb, warn and 0.75 or 0.35); halo:Show() else halo:Hide() end
                    if warn and cr and holder.suiNamePulse and Moves() then pcall(holder.suiNamePulse.Play, holder.suiNamePulse) end
                end
            end
            if holder.suiShadow and holder.suiShapes then         -- (14.0, bubble idea 116) the shadow in the theme's color
                pcall(holder.suiShadow.SetVertexColor, holder.suiShadow, ns.BubbleShadowRGB())
            end
            local season, sm = seasonWant or nil, holder.suiSeason   -- (14.0, bubble ideas 47 and 58) a holiday's mark
            if sm then
                if season then pcall(sm[1].SetTexCoord, sm[1], (season - 1) / 8, season / 8, 0, 1) end
                for _, t in ipairs(sm) do t:SetShown(season ~= nil) end
            end
            local cut = ns.StarcutOn()
            for _, g in ipairs(holder.suiGems or {}) do g:SetShown(cut) end
            if holder.suiGlint then holder.suiGlint:SetShown(cut) end
        end

        -- speaker's name, when we saw the line that this bubble is showing
        local label = holder.suiName
        local shown = false
        local rp = ns.BubbleRoleplayOn and ns.BubbleRoleplayOn() or false
        if ns.BubbleShowsName(who) and not (rp and EMOTE[who.kind]) then     -- (14.0, idea 21) roleplay: an emote is narration, no tab
            local star = ns.BubbleFriendMark(who.friend)        -- (14.0, bubble ideas 70 and 71) a heart for a friend, a crest for a guildmate
            local tongue = (who.foreign and ns.db.bubbleLanguage ~= false) and ("  |cff9a9a9a" .. format(ns:Tr("speaks %s"), who.foreign) .. "|r") or ""
            local npc = type(who.kind) == "string" and who.kind:find("^MONSTER") ~= nil
            local word = not npc and not rp and ns.BubbleClassWord(who.class, who.level)   -- (14.0, bubble idea 109) "Mage 60", when switched on (not in roleplay)
            local class = word and ("  |cff9a9a9a" .. word .. "|r") or ""
            local guild = (not npc and not rp and ns.db.bubbleClassName == true and type(who.guild) == "string") and ("  |cff9a9a9a<" .. who.guild .. ">|r") or ""   -- (110)
            label:SetText(star .. who.name .. class .. guild .. tongue)       -- (14.0) "speaks Orcish" for the other faction
            -- (14.5, idea 181) a short bubble: the tab keeps within it, its grey extras going first, then the name cut short
            local fillTex = rawget(holder, "suiFillTex")
            if fillTex and ns.BubbleTabFit then
                local fullText, nameText = star .. who.name .. class .. guild .. tongue, star .. who.name
                local okB, bw = pcall(fillTex.GetWidth, fillTex)
                bw = (okB and type(bw) == "number" and not ns:IsSecret(bw)) and math.floor(bw + 0.5) or nil
                local key = fullText .. "|" .. tostring(bw)
                if holder.suiTabKey ~= key then
                    holder.suiTabKey = key
                    pcall(label.SetWidth, label, 0)
                    local function Wide(t) label:SetText(t); local ok, w = pcall(label.GetStringWidth, label); return ok and w or nil end
                    local fw = Wide(fullText)
                    local nw = (fullText ~= nameText) and Wide(nameText) or fw
                    local how = ns.BubbleTabFit(bw, fw, nw, holder.suiNameInset)
                    label:SetText(how == "full" and fullText or nameText)
                    if type(how) == "number" then pcall(label.SetWidth, label, how) end
                    holder.suiTabFit = how
                elseif holder.suiTabFit ~= "full" then
                    label:SetText(nameText)
                    if type(holder.suiTabFit) == "number" then pcall(label.SetWidth, label, holder.suiTabFit) end
                end
            end
            local fe = holder.suiFaction                                  -- (14.0, bubble ideas 39 and 113) the other faction's edge
            if fe then
                local fr, fg, fb = ns.BubbleFactionEdge(who)
                if fr then fe:SetVertexColor(fr, fg, fb, 1); fe:Show() else fe:Hide() end
            end
            local r, g, b = ns:ClassRGB(who.class)
            if npc then ns:Unpaint(label, "SetTextColor"); label:SetTextColor(1, 0.82, 0.25)
            elseif r then ns:Unpaint(label, "SetTextColor"); label:SetTextColor(r, g, b)
            else ns:Paint(label, "SetTextColor", "dim") end
            local mark = holder.suiMark
            local tc = (not npc) and who.class and type(CLASS_ICON_TCOORDS) == "table" and CLASS_ICON_TCOORDS[who.class]
            local portrait = holder.suiPortraitText ~= nil and holder.suiPortraitText == holder.suiText   -- (14.0, ideas 26, 111, 112)
            if mark and not portrait then
                if tc then
                    mark:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
                    ns:Unpaint(mark, "SetVertexColor")
                    mark:SetTexCoord(tc[1], tc[2], tc[3], tc[4]); mark:SetVertexColor(1, 1, 1); mark:SetAlpha(1)
                else
                    mark:SetTexture(ns.MEDIA .. "starcut\\diamond.tga")                   -- (an NPC, or a class we don't know)
                    mark:SetTexCoord(0, 1, 0, 1)
                    if npc then ns:Unpaint(mark, "SetVertexColor"); mark:SetVertexColor(1, 0.82, 0.25) else ns:Paint(mark, "SetVertexColor", "@accent", 1) end
                end
            end
            shown = true
        end
        if holder.suiTabShown ~= shown then                 -- the tab comes and goes with the name
            holder.suiTabShown = shown
            if shown then label:Show() else label:Hide() end
            if holder.suiMark then holder.suiMark:SetShown(shown) end
            for _, part in ipairs(holder.suiTab or {}) do
                if shown then part:Show() else part:Hide() end
            end
            if holder.suiGlint then holder.suiGlint:SetShown(shown and ns.StarcutOn()) end
            if not shown and holder.suiFaction then holder.suiFaction:Hide() end
        end
    end
    ns.StyleBubble = Style
    -- (for tests) note a line as heard from someone; with no name, forget it
    function ns:BubbleHeard(text, name, class, kind, more)
        local who = name and { name = name, class = class, at = GetTime(), kind = kind } or nil
        if who and type(more) == "table" then for k, v in pairs(more) do who[k] = v end end
        Remember(text, who)
        return who
    end

    -- (14.0, bubble ideas 120 and 121) A bubble of the add-on's own for the settings window: a plain frame with a
    -- line of text, dressed and styled by the very code that dresses the game's bubbles, so what you switch shows
    -- at once. "Test bubble" walks through the kinds of line below. Nothing is said in chat.
    local SAMPLES = {
        { label = "Say", kind = "SAY", text = "Well met, traveler!", name = "Lyra", class = "MAGE" },
        { label = "Yell", kind = "YELL", text = "To arms! To arms!", name = "Borin", class = "WARRIOR" },
        { label = "Party", kind = "PARTY", text = "Ready when you are.", name = "Sela", class = "PRIEST" },
        { label = "Emote", kind = "TEXT_EMOTE", text = "Lyra waves at you.", name = "Lyra", class = "MAGE", emote = 1 },
        { label = "Boss yell", kind = "MONSTER_YELL", text = "None of you will leave this place!", name = "Boss", npc = true },
        { label = "Raid warning", kind = "RAID_WARNING", text = "Move out of the fire!", name = "Borin", class = "WARRIOR" },
        { label = "A friend", kind = "SAY", text = "Good to see you again!", name = "Mira", class = "DRUID", friend = "friend" },
        { label = "A guildmate", kind = "SAY", text = "Guild run tonight?", name = "Tarn", class = "HUNTER", friend = "guild" },
        { label = "Your target", kind = "SAY", text = "Were you looking for me?", name = "Vex", class = "ROGUE", target = true },
        { label = "A laugh", kind = "SAY", text = "Haha, that was close!", name = "Sela", class = "PRIEST" },        -- (14.0, bubble idea 22)
        { label = "A question", kind = "PARTY", text = "Anyone up for a dungeon?", name = "Tarn", class = "HUNTER" },
        { label = "A quest giver", kind = "MONSTER_SAY", text = "Have you brought the supplies?", name = "Quartermaster", npc = true,   -- (14.0, idea 68)
          quest = { level = 10 } },
    }
    ns.BUBBLE_SAMPLES = SAMPLES
    function ns:BubblePreview(parent)
        local f = CreateFrame("Frame", nil, parent)
        f:SetSize(260, 64)
        local str = f:CreateFontString(nil, "OVERLAY")
        ns:Font(str, tonumber(ns.db.bubbleFont) or 13)
        str:SetPoint("CENTER", 0, 0)
        f.String = str
        f.suiPreview = true
        return f
    end
    -- Show sample i (the next one with no number) on a preview bubble; returns the kind's name and its number.
    function ns:BubbleTest(f, i)
        if type(f) ~= "table" or not f.String then return nil end
        local n = #SAMPLES
        i = tonumber(i) or ((tonumber(f.suiSample) or 0) % n + 1)
        i = math.max(1, math.min(n, math.floor(i)))
        local s = SAMPLES[i]
        local text = ns:Tr(s.text)
        if f.suiWhoText and f.suiWhoText ~= text then recent[f.suiWhoText] = nil end
        f.suiSample, f.suiWhoText = i, text
        f.suiWho = ns:BubbleHeard(text, s.npc and ns:Tr(s.name) or s.name, s.class, s.kind, { friend = s.friend, emote = s.emote, target = s.target, quest = s.quest })
        pcall(f.String.SetText, f.String, text)
        pcall(Style, f)
        return ns:Tr(s.label), i
    end
    -- Keep a preview bubble's line fresh (a heard line is forgotten after 20 seconds) and style it again.
    function ns:BubbleKeep(f)
        if type(f) ~= "table" or type(f.suiWho) ~= "table" then return end
        f.suiWho.at = GetTime()
        pcall(Style, f)
    end

    local function HolderOf(bubble)
        if type(bubble) ~= "table" then return nil end
        local okF, forbidden = pcall(function() return bubble.IsForbidden and bubble:IsForbidden() end)
        if not okF or ns:IsSecret(forbidden) or forbidden == true then return nil end
        local ok, holder = pcall(function() return bubble.GetChildren and bubble:GetChildren() end)
        if not ok or type(holder) ~= "table" or not holder.GetRegions then holder = bubble end
        return holder
    end

    -- (14.0, bubble idea 19) the faint threads between a line and the one it answers, drawn from tail to tail
    local threadHost, threads, threadsUp = nil, {}, false
    local function ThreadLine(i)
        if threads[i] then return threads[i] end
        if not threadHost then
            threadHost = CreateFrame("Frame", nil, WorldFrame or UIParent)
            threadHost:SetAllPoints()
            if threadHost.SetFrameStrata then threadHost:SetFrameStrata("BACKGROUND") end
        end
        if not threadHost.CreateLine then return nil end
        local okL, line = pcall(threadHost.CreateLine, threadHost, nil, "BACKGROUND")
        if not okL or not line then return nil end
        line:SetThickness(2)
        line:SetTexture(ns.FLAT)
        ns:Paint(line, "SetVertexColor", "@accent", 0.4)
        threads[i] = line
        return line
    end
    local function DrawThreads(items)
        local pairsOf = (#items > 1) and ns.BubbleThreadPairs(items) or {}
        for i = 1, math.max(#pairsOf, #threads) do
            local p = pairsOf[i]
            local line = p and ThreadLine(i) or threads[i]
            if line then
                if p then
                    line:ClearAllPoints()
                    pcall(line.SetStartPoint, line, "BOTTOM", items[p[1]].holder, 0, -4)
                    pcall(line.SetEndPoint, line, "BOTTOM", items[p[2]].holder, 0, -4)
                    line:Show()
                else
                    line:Hide()
                end
            end
        end
        threadsUp = #pairsOf > 0
    end

    local held, items, holders = {}, {}, {}
    local function Poll()
        if GetTime() > awakeUntil and not anyHidden and not threadsUp then return end  -- (14.0: awake while a bubble on screen is hidden, to bring it back)
        local started = ns.VisualProfileBegin and ns.VisualProfileBegin()
        anyHidden = false
        local ok, list = pcall(CB.GetAllChatBubbles, false)          -- false: skip the ones the game has locked
        local st = ns.bubbleStats                                   -- (16.0.2) for /fgui bubbles why
        st.polls, st.lastPoll = st.polls + 1, GetTime()
        if not ok or type(list) ~= "table" or ns:IsSecret(list) then st.listFailed = st.listFailed + 1; return end
        local open = 0
        for _ in pairs(list) do open = open + 1 end
        st.open = open
        if open > 0 then st.seenAny = true end
        -- (14.0, bubble idea 76) at most bubbleMax at once: the older ones are hidden
        local max = tonumber(ns.db.bubbleMax) or 0
        for k in pairs(held) do held[k] = nil end
        for k in pairs(items) do items[k] = nil end
        for k in pairs(holders) do holders[k] = nil end
        for _, bubble in pairs(list) do
            local h = HolderOf(bubble)
            if h then holders[bubble] = h end
            if h then
                local okS, shown = pcall(h.IsVisible, h)
                if max > 0 and rawget(h, "suiSeenAt") and rawget(h, "suiGoneOwn") ~= true and okS and ns.Yes(shown) then held[#held + 1] = h end
                if max <= 0 and rawget(h, "suiOver") then h.suiOver = nil end
            end
        end
        if max > 0 then
            local over = ns.BubbleOverLimit(held, max)
            for _, h in ipairs(held) do h.suiOver = over[h] or nil end
        end
        for bubble, h in pairs(holders) do
            local okS, err = pcall(Style, bubble, h)
            if okS then st.styled = st.styled + (rawget(h, "suiBubble") and 1 or 0)
            else st.errors = st.errors + 1; st.lastError = tostring(err) end
        end
        -- (14.0, bubble idea 19) who answers whom, among the bubbles that show
        if ns.db.bubbleThreads ~= false then
            for _, h in pairs(holders) do
                local okS, shown = false, false
                if h then okS, shown = pcall(h.IsVisible, h) end
                if h and okS and ns.Yes(shown) and (tonumber(rawget(h, "suiAlphaWant")) or 0) > 0.3 and type(rawget(h, "suiSpeaker")) == "string" then
                    items[#items + 1] = { holder = h, name = h.suiSpeaker, words = rawget(h, "suiWords"), seen = rawget(h, "suiSeenAt") }
                end
            end
        end
        if #items > 64 then
            table.sort(items, function(a,b) return (a.seen or 0) > (b.seen or 0) end)
            for i = #items, 65, -1 do items[i] = nil end
        end
        if #items > 1 or threadsUp then DrawThreads(items) end
        for k in pairs(held) do held[k] = nil end
        for k in pairs(items) do items[k] = nil end
        for k in pairs(holders) do holders[k] = nil end
        if started and ns.VisualProfileEnd then ns.VisualProfileEnd("Chat bubbles", started) end
    end
    ns.BubblePoll = Poll
    ns:Every(0.1, "Chat bubbles", Poll)

    -- (14.0, bubble ideas 10, 85-89) Alt held or let go: the bubbles take the mouse, or give it back, at once
    local mev = CreateFrame("Frame")
    pcall(mev.RegisterEvent, mev, "MODIFIER_STATE_CHANGED")
    mev:SetScript("OnEvent", function()
        local down = ns.db.bubbleClicks == true and type(IsAltKeyDown) == "function" and ns.Yes(IsAltKeyDown()) or false
        if down == altDown then return end
        altDown = down
        awakeUntil = math.max(awakeUntil, GetTime() + 1)
        pcall(Poll)
    end)

    -- (14.0, bubble idea 43) a party member's line beside their party frame for a few seconds (the add-on's own
    -- party frames). Off unless bubbleParty is switched on; away whenever bubbles are hidden.
    local partyRows, PARTY_HOLD = {}, 6
    function ns.BubblePartyIndex(name)
        if type(name) ~= "string" or ns:IsSecret(name) or name == "" then return nil end
        local short = name:gsub("%-.*$", "")
        for i = 1, 4 do if NameOf("party" .. i) == short then return i end end
        return nil
    end
    local function PartyRow(i)
        if partyRows[i] then return partyRows[i] end
        local row = CreateFrame("Frame", nil, UIParent)
        if row.SetFrameStrata then row:SetFrameStrata("MEDIUM") end
        local bg = row:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetTexture(ns.FLAT)
        ns:Paint(bg, "SetVertexColor", "window", 0.9)
        local bar = row:CreateTexture(nil, "BORDER")
        bar:SetTexture(ns.FLAT)
        bar:SetWidth(2)
        bar:SetPoint("TOPLEFT", 0, 0); bar:SetPoint("BOTTOMLEFT", 0, 0)
        ns:Paint(bar, "SetVertexColor", "@accent", 0.95)
        local fs = row:CreateFontString(nil, "OVERLAY")
        ns:Font(fs, 11)
        fs:SetPoint("TOPLEFT", 8, -5)
        fs:SetWidth(200)
        if fs.SetJustifyH then fs:SetJustifyH("LEFT") end
        ns:Paint(fs, "SetTextColor", "text")
        row.fs = fs
        row:Hide()
        partyRows[i] = row
        return row
    end
    function ns.BubblePartyLine(i, text)
        if ns.db.bubbleParty ~= true or type(text) ~= "string" or ns:IsSecret(text) or HideReason() then return false end
        local pf = _G["FantasyGlassUI_Party" .. tostring(i)]
        if type(pf) ~= "table" or not pf.IsVisible then return false end
        local okV, vis = pcall(pf.IsVisible, pf)
        if not okV or not vis then return false end
        local row = PartyRow(i)
        row:ClearAllPoints()
        if not pcall(row.SetPoint, row, "LEFT", pf, "RIGHT", 8, 0) then return false end
        local words = ns.BubbleFold(Markers(Drawable(text)))
        row.fs:SetText(words)
        local okH, h = pcall(row.fs.GetStringHeight, row.fs)
        row:SetSize(216, math.max(22, ((okH and tonumber(h)) or 12) + 10))
        row.untilAt = GetTime() + PARTY_HOLD
        row:SetAlpha(1)
        row:Show()
        return true
    end
    ns:Every(0.1, "Chat bubbles", function()
        local now
        for _, row in pairs(partyRows) do
            if rawget(row, "untilAt") then
                now = now or GetTime()
                local left = row.untilAt - now
                if left <= 0 or HideReason() then row.untilAt = nil; row:Hide()
                elseif left < 0.5 and ns:Motion() then row:SetAlpha(left / 0.5) end
            end
        end
    end)

    -- forget old lines so the table never grows
    ns:Every(30, "Chat bubbles", function()
        local now = GetTime()
        for text, who in pairs(recent) do
            if now - who.at > 30 then recent[text] = nil end
        end
    end)
end)
